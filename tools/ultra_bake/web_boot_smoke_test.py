#!/usr/bin/env python3
"""Headless Chromium WebGL2 (SwiftShader) smoke test for Cao Nguyen Web Ultra.

Runs 100% on GitHub Actions Cloud (0% local Godot CPU):
1. Serves ``dist/web`` over a background ``http.server`` thread on port 8060.
2. Launches headless Chromium with SwiftShader WebGL2 enabled.
3. Probes WebGL2 ``MAX_VARYING_VECTORS``, ``MAX_TEXTURE_SIZE``, and renderer string.
4. Captures all ``console`` and ``pageerror`` events while booting ``index.html``.
5. Waits up to 300 s for ``[ULTRA_BOOT] READY`` or ``#status`` overlay removal.
6. Saves ``web_boot_proof.png`` (1280x720) and ``web_boot_report.json``.
7. Exits 0 if ``ok`` is True, otherwise 1.
"""

from __future__ import annotations

import argparse
import functools
import http.server
import json
import re
import socketserver
import sys
import threading
import time
from pathlib import Path
from typing import Any


ERR_KEYWORDS_STDERR = ("shader error", "link", "webgl", "uncaught", "runtimeerror")
ERR_REGEX_STDOUT = re.compile(
    r"(SHADER\s+ERROR|ERROR:\s*Shader|USER\s+SCRIPT\s+ERROR|SCRIPT\s+ERROR|"
    r"link\s+failed|failed\s+to\s+link|program\s+not\s+valid|"
    r"Uncaught|RuntimeError|webglcontextlost|CONTEXT_LOST_WEBGL|out\s+of\s+memory)",
    re.IGNORECASE,
)


class UltraWebHandler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".html": "text/html; charset=utf-8",
        ".js": "application/javascript",
        ".mjs": "application/javascript",
        ".wasm": "application/wasm",
        ".pck": "application/octet-stream",
        ".gzbin": "application/octet-stream",
        ".json": "application/json",
        ".png": "image/png",
    }

    def log_message(self, fmt: str, *args: Any) -> None:
        # Keep HTTP logs quiet so CI output stays clean and readable.
        return


class ReusableThreadingHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


def start_background_server(web_dir: Path, port: int) -> tuple[ReusableThreadingHTTPServer, int]:
    handler = functools.partial(UltraWebHandler, directory=str(web_dir))
    try:
        httpd = ReusableThreadingHTTPServer(("127.0.0.1", port), handler)
    except OSError:
        httpd = ReusableThreadingHTTPServer(("127.0.0.1", 0), handler)
    actual_port = int(httpd.server_address[1])
    thread = threading.Thread(target=httpd.serve_forever, name="ultra-web-smoke-httpd", daemon=True)
    thread.start()
    return httpd, actual_port


def is_error_console_line(msg_type: str, text: str) -> bool:
    if not text:
        return False
    low = text.lower()
    if "favicon.ico" in low and "404" in low:
        return False
    if msg_type == "error":
        return True
    if msg_type == "warning":
        return any(k in low for k in ERR_KEYWORDS_STDERR)
    return bool(ERR_REGEX_STDOUT.search(text))


def run_smoke_test(
    web_dir: Path,
    port: int,
    screenshot_path: Path,
    report_path: Path,
    timeout_sec: float,
) -> int:
    if not (web_dir / "index.html").is_file():
        print(f"[ERROR] Missing index.html in {web_dir}", file=sys.stderr)
        return 1

    from playwright.sync_api import sync_playwright

    httpd, bound_port = start_background_server(web_dir, port)
    url = f"http://127.0.0.1:{bound_port}/index.html"

    console_all: list[str] = []
    console_errors: list[str] = []
    ready_console_ts: float | None = None
    last_stage = "starting"
    ready_via = "timeout"
    boot_failed = False
    webgl_caps: dict[str, Any] = {
        "webgl2": False,
        "max_varying_vectors": 0,
        "max_texture_size": 0,
        "renderer": "unknown",
    }

    t0 = time.monotonic()

    try:
        with sync_playwright() as pw:
            browser = pw.chromium.launch(
                headless=True,
                args=[
                    "--use-angle=swiftshader",
                    "--enable-unsafe-swiftshader",
                    "--ignore-gpu-blocklist",
                    "--enable-webgl",
                    "--no-sandbox",
                    "--disable-dev-shm-usage",
                ],
            )
            context = browser.new_context(viewport={"width": 1280, "height": 720})
            page = context.new_page()

            # Probe WebGL2 limits on about:blank and immediately release the probe context.
            page.goto("about:blank")
            webgl_caps = page.evaluate(
                """() => {
                    const c = document.createElement('canvas');
                    c.width = 1;
                    c.height = 1;
                    const gl = c.getContext('webgl2');
                    if (!gl) {
                        return { webgl2: false, max_varying_vectors: 0, max_texture_size: 0, renderer: 'none' };
                    }
                    const dbg = gl.getExtension('WEBGL_debug_renderer_info');
                    const renderer = dbg
                        ? String(gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL) || gl.getParameter(gl.RENDERER))
                        : String(gl.getParameter(gl.RENDERER));
                    const maxVarying = Number(gl.getParameter(gl.MAX_VARYING_VECTORS) || 0);
                    const maxTex = Number(gl.getParameter(gl.MAX_TEXTURE_SIZE) || 0);
                    const lose = gl.getExtension('WEBGL_lose_context');
                    if (lose) lose.loseContext();
                    return {
                        webgl2: true,
                        max_varying_vectors: maxVarying,
                        max_texture_size: maxTex,
                        renderer: renderer,
                    };
                }"""
            )

            def on_console(msg: Any) -> None:
                nonlocal ready_console_ts, last_stage
                mtype = str(msg.type or "log")
                mtext = str(msg.text or "").strip()
                line = f"[{mtype}] {mtext}"
                console_all.append(line)
                if "[ULTRA_BOOT] READY" in mtext and ready_console_ts is None:
                    ready_console_ts = time.monotonic()
                    last_stage = mtext
                if is_error_console_line(mtype, mtext):
                    console_errors.append(line)

            def on_page_error(exc: Any) -> None:
                err_line = f"[pageerror] {exc}"
                console_all.append(err_line)
                console_errors.append(err_line)

            page.on("console", on_console)
            page.on("pageerror", on_page_error)

            t0 = time.monotonic()
            page.goto(url, wait_until="domcontentloaded", timeout=60000)

            ready_time_ms: float | None = None
            deadline = t0 + timeout_sec

            while time.monotonic() < deadline:
                state = page.evaluate(
                    """() => {
                        const overlay = document.getElementById('status');
                        const detail = document.getElementById('status-detail');
                        const notice = document.getElementById('status-notice');
                        const overlayVisible = !!(overlay && window.getComputedStyle(overlay).display !== 'none');
                        const noticeVisible = !!(notice && window.getComputedStyle(notice).display !== 'none');
                        return {
                            overlayVisible: overlayVisible,
                            detailText: detail ? String(detail.textContent || '').trim() : '',
                            noticeVisible: noticeVisible,
                            noticeText: notice ? String(notice.textContent || '').trim() : '',
                            bootReadyFlag: Boolean(window.__ultraBootReadyFlag),
                            bootFailed: Boolean(window.__ultraBootFailed),
                            jsStage: String(window.__ultraLastStage || ''),
                        };
                    }"""
                )

                if state.get("detailText"):
                    last_stage = str(state["detailText"])
                elif state.get("jsStage"):
                    last_stage = str(state["jsStage"])

                if state.get("bootFailed"):
                    boot_failed = True
                    ready_via = "fatal_notice"
                    if state.get("noticeText"):
                        notice_err = f"[overlay-notice] {state['noticeText']}"
                        if notice_err not in console_errors:
                            console_errors.append(notice_err)
                    break

                if ready_console_ts is not None:
                    ready_time_ms = round((ready_console_ts - t0) * 1000.0, 1)
                    ready_via = "console_ready"
                    break

                if state.get("bootReadyFlag") or not state.get("overlayVisible", True):
                    ready_time_ms = round((time.monotonic() - t0) * 1000.0, 1)
                    ready_via = "overlay_hidden"
                    break

                page.wait_for_timeout(500)

            # Give WebGL2 ~1.5s after READY so the rendered 3D campus frame settles on canvas.
            if ready_time_ms is not None and not boot_failed:
                page.wait_for_timeout(1500)

            screenshot_path.parent.mkdir(parents=True, exist_ok=True)
            page.screenshot(path=str(screenshot_path), full_page=False)
            context.close()
            browser.close()
    finally:
        httpd.shutdown()
        httpd.server_close()

    critical_err_re = re.compile(
        r"(SHADER\s+ERROR|ERROR:\s*Shader|link\s+failed|failed\s+to\s+link|"
        r"program\s+not\s+valid|Uncaught|RuntimeError|\[pageerror\]|\[overlay-notice\]|"
        r"webglcontextlost|CONTEXT_LOST_WEBGL)",
        re.IGNORECASE,
    )
    fatal_errors = [e for e in console_errors if critical_err_re.search(e)]

    ok = bool(
        webgl_caps.get("webgl2")
        and ready_time_ms is not None
        and not boot_failed
        and len(fatal_errors) == 0
    )

    report: dict[str, Any] = {
        "ok": ok,
        "time_to_ready_ms": ready_time_ms,
        "max_varying_vectors": int(webgl_caps.get("max_varying_vectors") or 0),
        "max_texture_size": int(webgl_caps.get("max_texture_size") or 0),
        "webgl_renderer": str(webgl_caps.get("renderer") or "unknown"),
        "ready_via": ready_via,
        "last_stage": last_stage,
        "console_errors": console_errors,
        "fatal_errors_count": len(fatal_errors),
        "console_tail": console_all[-40:],
    }

    report_path.parent.mkdir(parents=True, exist_ok=True)
    report_path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")

    ready_disp = f"{ready_time_ms:.0f}" if ready_time_ms is not None else "-1"
    print(
        f"WEB_BOOT_SMOKE ok={str(ok).lower()} "
        f"ready_ms={ready_disp} "
        f"max_varying={report['max_varying_vectors']} "
        f"errors={len(console_errors)}"
    )
    return 0 if ok else 1


def main() -> int:
    parser = argparse.ArgumentParser(description="Headless Chromium WebGL2 smoke test for Web Ultra.")
    parser.add_argument("--web-dir", default="dist/web", help="Directory containing built Web Ultra files.")
    parser.add_argument("--port", type=int, default=8060, help="Local HTTP server port (default: 8060).")
    parser.add_argument("--screenshot", default="web_boot_proof.png", help="Output 1280x720 PNG path.")
    parser.add_argument("--report", default="web_boot_report.json", help="Output JSON report path.")
    parser.add_argument("--timeout", type=float, default=300.0, help="Boot timeout in seconds (default: 300).")
    args = parser.parse_args()

    return run_smoke_test(
        web_dir=Path(args.web_dir).resolve(),
        port=args.port,
        screenshot_path=Path(args.screenshot).resolve(),
        report_path=Path(args.report).resolve(),
        timeout_sec=args.timeout,
    )


if __name__ == "__main__":
    sys.exit(main())
