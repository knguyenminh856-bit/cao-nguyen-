#!/usr/bin/env python3
"""Post-process Godot 4 Web export into 5x-smaller .gzbin / .br / .gz assets."""

from __future__ import annotations

import gzip
import hashlib
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path


def compress_brotli(data: bytes) -> bytes | None:
    """Compress bytes using Brotli level 11 in memory via Python package or CLI stdin/stdout."""
    try:
        import brotli  # type: ignore

        return brotli.compress(data, quality=11)
    except ImportError:
        pass

    cli = shutil.which("brotli")
    if cli:
        proc = subprocess.run(
            [cli, "-c", "-q", "11"],
            input=data,
            capture_output=True,
            check=True,
        )
        return proc.stdout
    return None


def fmt_mb(num_bytes: int) -> str:
    return f"{num_bytes / (1024.0 * 1024.0):.2f} MB"


def main() -> int:
    web_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "dist/web").resolve()
    if not web_dir.is_dir():
        print(f"[ERROR] Web export directory not found: {web_dir}", file=sys.stderr)
        return 1

    binary_targets = sorted(
        p for p in web_dir.iterdir()
        if p.is_file() and p.suffix.lower() in {".wasm", ".pck"}
    )
    if not binary_targets:
        print(f"[ERROR] No .wasm or .pck files found in {web_dir}", file=sys.stderr)
        return 1

    gzbin_manifest: dict[str, int] = {}
    hash_manifest: dict[str, str] = {}
    rows: list[dict[str, object]] = []

    for path in binary_targets:
        raw = path.read_bytes()
        raw_size = len(raw)
        hash_manifest[path.name] = hashlib.sha256(raw).hexdigest()[:12]

        gz_data = gzip.compress(raw, compresslevel=9, mtime=0)
        gzbin_path = Path(f"{path}.gzbin")
        gz_path = Path(f"{path}.gz")
        gzbin_path.write_bytes(gz_data)
        gz_path.write_bytes(gz_data)
        gz_size = len(gz_data)
        gzbin_manifest[path.name] = gz_size

        br_data = compress_brotli(raw)
        br_path = Path(f"{path}.br")
        if br_data is not None:
            br_path.write_bytes(br_data)
            br_size = len(br_data)
        else:
            br_size = 0

        ratio = (raw_size / gz_size) if gz_size > 0 else 1.0
        rows.append(
            {
                "file": path.name,
                "raw_bytes": raw_size,
                "gzbin_bytes": gz_size,
                "br_bytes": br_size,
                "ratio": round(ratio, 2),
            }
        )

    # Also generate .gz and .br sidecars for static JS/HTML/CSS assets.
    for path in sorted(web_dir.iterdir()):
        if path.is_file() and path.suffix.lower() in {".js", ".html", ".css"}:
            data = path.read_bytes()
            Path(f"{path}.gz").write_bytes(gzip.compress(data, compresslevel=9, mtime=0))
            br_data = compress_brotli(data)
            if br_data is not None:
                Path(f"{path}.br").write_bytes(br_data)

    # Inject exact .gzbin sizes & SHA-256 hashes into index.html (and recompress index.html sidecars).
    index_html = web_dir / "index.html"
    if index_html.is_file():
        html_text = index_html.read_text(encoding="utf-8")
        placeholder = "/*__ULTRA_GZIP_MANIFEST__*/{}"
        hash_placeholder = "/*__ULTRA_HASH_MANIFEST__*/{}"
        manifest_js = json.dumps(gzbin_manifest, separators=(",", ":"))
        hash_js = json.dumps(hash_manifest, separators=(",", ":"))
        changed = False
        if placeholder in html_text:
            html_text = html_text.replace(placeholder, manifest_js, 1)
            changed = True
        if hash_placeholder in html_text:
            html_text = html_text.replace(hash_placeholder, hash_js, 1)
            changed = True
        if changed:
            index_html.write_text(html_text, encoding="utf-8")
            html_bytes = html_text.encode("utf-8")
            Path(f"{index_html}.gz").write_bytes(
                gzip.compress(html_bytes, compresslevel=9, mtime=0)
            )
            br_html = compress_brotli(html_bytes)
            if br_html is not None:
                Path(f"{index_html}.br").write_bytes(br_html)
        if "DecompressionStream" not in html_text:
            print("[WARN] index.html does not contain DecompressionStream loader!", file=sys.stderr)

    total_raw = sum(int(r["raw_bytes"]) for r in rows)
    total_gz = sum(int(r["gzbin_bytes"]) for r in rows)
    total_br = sum(int(r["br_bytes"]) for r in rows)
    total_ratio = (total_raw / total_gz) if total_gz > 0 else 1.0

    report = {
        "files": rows,
        "total_raw_bytes": total_raw,
        "total_gzbin_bytes": total_gz,
        "total_br_bytes": total_br,
        "total_gzip_ratio": round(total_ratio, 2),
    }
    (web_dir / "ultra_compression_report.json").write_text(
        json.dumps(report, indent=2), encoding="utf-8"
    )

    md_lines = [
        "### Web Ultra Network Payload Reduction",
        "",
        "| File | Raw Size | `.gzbin` (`gzip -9`) | `.br` (`brotli -11`) | Network Reduction |",
        "| :--- | ---: | ---: | ---: | ---: |",
    ]
    for r in rows:
        br_str = fmt_mb(int(r["br_bytes"])) if int(r["br_bytes"]) > 0 else "N/A"
        md_lines.append(
            f"| `{r['file']}` | {fmt_mb(int(r['raw_bytes']))} | "
            f"**{fmt_mb(int(r['gzbin_bytes']))}** | {br_str} | **{r['ratio']}x** |"
        )
    total_br_str = fmt_mb(total_br) if total_br > 0 else "N/A"
    md_lines.append(
        f"| **TOTAL** | **{fmt_mb(total_raw)}** | **{fmt_mb(total_gz)}** | "
        f"{total_br_str} | **{total_ratio:.2f}x** |"
    )

    md_text = "\n".join(md_lines)
    print(md_text)

    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as sf:
            sf.write("\n" + md_text + "\n")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
