#!/usr/bin/env python3
"""
Cao Nguyen HD-2D — Combined Live-Disk Server + Cloudflared Public Tunnel Runner
Starts `inspector/server.py` (0.0.0.0:8420, gzip-enabled) AND `cloudflared` Quick Tunnel,
captures `https://<subdomain>.trycloudflare.com`, saves it to `inspector/.tunnel_url`,
and prints a prominent banner for instant 4G/5G/Wi-Fi mobile inspection.
"""

from __future__ import annotations

import argparse
import atexit
import os
from pathlib import Path
import re
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
import webbrowser


INSPECTOR_DIR: Path = Path(__file__).resolve().parent
SERVER_SCRIPT: Path = (INSPECTOR_DIR / "server.py").resolve()
TUNNEL_URL_FILE: Path = (INSPECTOR_DIR / ".tunnel_url").resolve()
TUNNEL_STATUS_FILE: Path = (INSPECTOR_DIR / ".tunnel_status.json").resolve()

TRYCLOUDFLARE_RE = re.compile(r"https://[a-z0-9-]+\.trycloudflare\.com", re.IGNORECASE)

CLOUDFLARED_CANDIDATES: tuple[str, ...] = (
    r"C:\Program Files (x86)\cloudflared\cloudflared.exe",
    r"C:\Program Files\cloudflared\cloudflared.exe",
)


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except Exception:
                pass


def find_cloudflared_binary() -> str | None:
    for cand in CLOUDFLARED_CANDIDATES:
        if Path(cand).is_file():
            return cand
    found = shutil.which("cloudflared")
    return found


def get_lan_urls(port: int) -> list[str]:
    ips: list[str] = []

    def _add(ip_str: str) -> None:
        c = ip_str.strip()
        if not c or c.startswith("127.") or c.startswith("0.") or c.startswith("169.254."):
            return
        if c not in ips:
            ips.append(c)

    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(0.25)
            s.connect(("8.8.8.8", 80))
            _add(s.getsockname()[0])
    except OSError:
        pass

    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            addr = info[4][0]
            if isinstance(addr, str):
                _add(addr)
    except OSError:
        pass

    return [f"http://{ip}:{port}" for ip in ips]


def remove_tunnel_url_file() -> None:
    for path in (TUNNEL_URL_FILE, TUNNEL_STATUS_FILE):
        try:
            if path.exists():
                path.unlink()
        except OSError:
            pass


def write_tunnel_status(status: str, public_url: str | None = None, last_error: str | None = None) -> None:
    import json
    payload = {
        "status": status,
        "public_url": public_url,
        "last_error": last_error,
    }
    try:
        TUNNEL_STATUS_FILE.write_text(json.dumps(payload, ensure_ascii=False), encoding="utf-8")
    except OSError:
        pass


def stop_processes_on_port(port: int) -> None:
    """Stop any stale processes currently LISTENING on `port` (Windows netstat/taskkill)."""
    if os.name != "nt":
        return

    my_pid = os.getpid()
    pids: list[int] = []
    suffix = f":{port}"

    try:
        res = subprocess.run(
            ["netstat", "-ano", "-p", "tcp"],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=5.0,
        )
        for line in res.stdout.splitlines():
            parts = line.split()
            if len(parts) < 5:
                continue
            if parts[0].upper() != "TCP":
                continue
            local_addr = parts[1]
            state = parts[3].upper()
            if state != "LISTENING":
                continue
            if not local_addr.endswith(suffix):
                continue
            try:
                pid = int(parts[4])
            except ValueError:
                continue
            if pid > 0 and pid != my_pid and pid not in pids:
                pids.append(pid)
    except Exception:
        return

    if not pids:
        return

    print(
        f"[Inspector] Phát hiện tiến trình cũ đang giữ cổng {port} (PID: {', '.join(map(str, pids))}) — đang dừng...",
        flush=True,
    )
    for pid in pids:
        killed = False
        try:
            tk = subprocess.run(
                ["taskkill", "/PID", str(pid), "/T", "/F"],
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=5.0,
            )
            killed = tk.returncode == 0
        except Exception:
            killed = False
        if not killed:
            try:
                os.kill(pid, signal.SIGTERM)
            except OSError:
                pass

    deadline = time.monotonic() + 2.5
    while time.monotonic() < deadline:
        try:
            with socket.create_connection(("127.0.0.1", port), timeout=0.2):
                time.sleep(0.15)
        except OSError:
            break


def wait_for_local_port(port: int, timeout_sec: float = 5.0) -> bool:
    deadline = time.monotonic() + timeout_sec
    while time.monotonic() < deadline:
        try:
            with socket.create_connection(("127.0.0.1", port), timeout=0.35):
                return True
        except OSError:
            time.sleep(0.15)
    return False


def terminate_proc(proc: subprocess.Popen[str] | None) -> None:
    if proc is None or proc.poll() is not None:
        return
    try:
        proc.terminate()
        proc.wait(timeout=3.0)
    except Exception:
        try:
            proc.kill()
        except Exception:
            pass


def print_tunnel_banner(public_url: str, port: int) -> None:
    lan_urls = get_lan_urls(port)
    border = "═" * 74
    lines = [
        "",
        f"╔{border}╗",
        f"║  📱 CAO NGUYÊN HD-2D — ĐƯỜNG HẦM ĐIỆN THOẠI 4G/5G ĐÃ SẴN SÀNG!{' ' * 10}║",
        f"╠{border}╣",
        f"║  🌍 Link Mạng Ngoài (4G / 5G / Wi-Fi bất kỳ):{' ' * 27}║",
        f"║     👉  {public_url:<64} ║",
    ]
    if lan_urls:
        lines.append(f"║  📶 Link Cùng Wi-Fi Nội Bộ (LAN):{' ' * 39}║")
        for lu in lan_urls[:2]:
            lines.append(f"║     •   {lu:<64} ║")
    lines.extend([
        f"║  💻 Máy Tính Này (Local): http://127.0.0.1:{port:<29} ║",
        f"║  ⚡ Gzip WebGL2 (~7.5 MB) + Zero-Repack Đọc Thẳng Ổ Đĩa Cứng!{' ' * 11}║",
        f"╚{border}╝",
        "",
    ])
    print("\n".join(lines), flush=True)


def main() -> int:
    configure_utf8_console()

    parser = argparse.ArgumentParser(description="Run Cao Nguyen Web Inspector with Cloudflared Tunnel")
    parser.add_argument("--host", default="0.0.0.0", help="Server bind host (default: 0.0.0.0)")
    parser.add_argument("--port", type=int, default=8420, help="Server bind port (default: 8420)")
    parser.add_argument("--no-tunnel", action="store_true", help="Run server only without cloudflared tunnel")
    parser.add_argument("--open", action="store_true", help="Open local Web Inspector URL in default browser when ready")
    args = parser.parse_args()

    stop_processes_on_port(args.port)
    remove_tunnel_url_file()

    server_proc: subprocess.Popen[str] | None = None
    tunnel_lock = threading.Lock()
    tunnel_proc_holder: dict[str, subprocess.Popen[str] | None] = {"proc": None}
    stop_event = threading.Event()
    cleaned_up = False

    def cleanup() -> None:
        nonlocal cleaned_up
        if cleaned_up:
            return
        cleaned_up = True
        stop_event.set()
        with tunnel_lock:
            t_proc = tunnel_proc_holder["proc"]
            tunnel_proc_holder["proc"] = None
        terminate_proc(t_proc)
        terminate_proc(server_proc)
        remove_tunnel_url_file()

    atexit.register(cleanup)

    def _handle_sig(_signum: int, _frame: object) -> None:
        cleanup()
        sys.exit(0)

    signal.signal(signal.SIGINT, _handle_sig)
    if hasattr(signal, "SIGTERM"):
        signal.signal(signal.SIGTERM, _handle_sig)

    # 1) Start `inspector/server.py`
    env = os.environ.copy()
    env["PYTHONIOENCODING"] = "utf-8"
    server_cmd = [sys.executable, "-u", str(SERVER_SCRIPT), "--host", args.host, "--port", str(args.port)]
    server_proc = subprocess.Popen(
        server_cmd,
        cwd=str(INSPECTOR_DIR.parent),
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        env=env,
    )

    def _pump_server_output() -> None:
        assert server_proc is not None and server_proc.stdout is not None
        for line in server_proc.stdout:
            sys.stdout.write(line)
            sys.stdout.flush()

    threading.Thread(target=_pump_server_output, daemon=True).start()
    local_ready = wait_for_local_port(args.port, timeout_sec=5.0)
    if local_ready and args.open:
        local_url = f"http://127.0.0.1:{args.port}"
        print(f"[Inspector] Đang mở trình duyệt: {local_url}", flush=True)
        try:
            webbrowser.open(local_url)
        except Exception as exc:
            print(f"[Inspector] Không thể tự mở trình duyệt: {exc}", flush=True)

    # 2) Start `cloudflared tunnel --url http://127.0.0.1:<port> --no-autoupdate`
    if not args.no_tunnel:
        cf_bin = find_cloudflared_binary()
        if cf_bin is None:
            msg = "Không tìm thấy cloudflared.exe — Máy chủ vẫn chạy qua LAN Wi-Fi bình thường."
            print(f"[Tunnel] ⚠️ {msg}", flush=True)
            write_tunnel_status("error", last_error=msg)
        else:
            def _run_tunnel_with_retries() -> None:
                tunnel_cmd = [cf_bin, "tunnel", "--url", f"http://127.0.0.1:{args.port}", "--no-autoupdate"]
                retry_delays = (5, 10, 15)  # Up to 3 retries on 429 / transient errors
                max_attempts = 1 + len(retry_delays)
                last_err = "Không thể mở đường hầm Cloudflare."

                for attempt in range(max_attempts):
                    if stop_event.is_set():
                        return

                    if attempt == 0:
                        print(f"[Tunnel] Đang mở đường hầm công khai Cloudflared -> http://127.0.0.1:{args.port} ...", flush=True)
                        write_tunnel_status("starting", last_error="Đang kết nối Cloudflare…")
                    else:
                        print(f"[Tunnel] Thử lại mở đường hầm Cloudflared (lần {attempt + 1}/{max_attempts})...", flush=True)

                    proc = subprocess.Popen(
                        tunnel_cmd,
                        cwd=str(INSPECTOR_DIR.parent),
                        stdout=subprocess.PIPE,
                        stderr=subprocess.STDOUT,
                        text=True,
                        encoding="utf-8",
                        errors="replace",
                    )
                    with tunnel_lock:
                        if stop_event.is_set():
                            terminate_proc(proc)
                            return
                        tunnel_proc_holder["proc"] = proc

                    captured_url: str | None = None
                    saw_429 = False
                    last_err_line = ""

                    if proc.stdout is not None:
                        for raw_line in proc.stdout:
                            if stop_event.is_set():
                                break
                            line_clean = raw_line.strip()
                            lower_line = line_clean.lower()
                            if "429" in line_clean or "too many requests" in lower_line:
                                saw_429 = True
                            if "ERR" in raw_line or "failed" in lower_line or "429" in line_clean:
                                last_err_line = line_clean
                                sys.stderr.write(f"[cloudflared] {raw_line}")
                                sys.stderr.flush()

                            m = TRYCLOUDFLARE_RE.search(raw_line)
                            if m and captured_url is None:
                                captured_url = m.group(0)
                                try:
                                    TUNNEL_URL_FILE.write_text(captured_url + "\n", encoding="utf-8")
                                except OSError as exc:
                                    print(f"[Tunnel] Không ghi được .tunnel_url: {exc}", flush=True)
                                write_tunnel_status("external", public_url=captured_url, last_error=None)
                                print_tunnel_banner(captured_url, args.port)

                    rc = proc.wait()
                    with tunnel_lock:
                        if tunnel_proc_holder["proc"] is proc:
                            tunnel_proc_holder["proc"] = None

                    if stop_event.is_set():
                        return

                    if captured_url is not None:
                        last_err = f"Đường hầm Cloudflare đã ngắt kết nối (mã {rc})."
                        write_tunnel_status("error", last_error=last_err)
                        print(f"[Tunnel] ⚠️ {last_err}", flush=True)
                        return

                    if saw_429:
                        last_err = (
                            "Cloudflare giới hạn tần suất (HTTP 429 Too Many Requests). "
                            "Vui lòng đợi một lát rồi thử lại."
                        )
                    elif last_err_line:
                        last_err = f"cloudflared lỗi: {last_err_line}"
                    else:
                        last_err = f"cloudflared thoát với mã {rc} trước khi nhận được link."

                    if attempt < len(retry_delays) and saw_429:
                        delay = retry_delays[attempt]
                        retry_msg = f"Cloudflare trả về 429 — tự thử lại lần {attempt + 1}/3 sau {delay}s…"
                        print(f"[Tunnel] ⚠️ {retry_msg}", flush=True)
                        write_tunnel_status("starting", last_error=retry_msg)
                        if stop_event.wait(timeout=float(delay)):
                            return
                        continue
                    break

                print(f"[Tunnel] ❌ {last_err}", flush=True)
                write_tunnel_status("error", last_error=last_err)

            threading.Thread(target=_run_tunnel_with_retries, daemon=True).start()

    # 3) Keep running until server exits or Ctrl+C
    try:
        while True:
            rc = server_proc.poll()
            if rc is not None:
                return int(rc)
            time.sleep(0.4)
    except KeyboardInterrupt:
        print("\n[Inspector] Đang đóng máy chủ & đường hầm...", flush=True)
        return 0
    finally:
        cleanup()


if __name__ == "__main__":
    raise SystemExit(main())
