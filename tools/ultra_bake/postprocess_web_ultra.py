#!/usr/bin/env python3
"""Post-process a Godot 4 Web export into a lean Web Ultra package (V2).

Pipeline:
  1. gzip -9 ``index.wasm`` -> ``index.wasm.gzbin`` and ``index.pck`` -> ``index.pck.gzbin``.
  2. Inject exact ``.gzbin`` sizes (``__ULTRA_GZIP_SIZES__``) and SHA-256 prefixes
     (``__ULTRA_ASSET_HASHES__``) into ``index.html``.
  3. DELETE every heavy duplicate that the custom shell never downloads: raw ``.wasm`` / ``.pck``
     and all ``.gz`` / ``.br`` sidecars. ``web_shell_ultra.html`` fetches ``*.gzbin`` and inflates it
     with ``DecompressionStream('gzip')`` on every modern WebGL2 browser.
  4. Keep only: index.html, index.js, *.gzbin, *.png icons, .nojekyll, compression_report.json
     (plus Godot's tiny runtime helpers such as *.audio.worklet.js / *.service.worker.js if present).
  5. Print a Markdown summary: Raw Web Export MB vs Final Web Ultra Package MB and reduction Nx.
"""

from __future__ import annotations

import gzip
import hashlib
import json
import os
import sys
from pathlib import Path

GZBIN_SOURCES = {".wasm", ".pck"}
# Godot runtime helpers that index.js may still request (small, harmless to keep).
KEEP_SUFFIXES = (".gzbin", ".png", ".audio.worklet.js", ".audio.position.worklet.js")
KEEP_NAMES = {"index.html", "index.js", ".nojekyll", "compression_report.json"}


def fmt_mb(num_bytes: int) -> str:
    return f"{num_bytes / (1024.0 * 1024.0):.2f} MB"


def dir_size(root: Path) -> int:
    return sum(p.stat().st_size for p in root.rglob("*") if p.is_file())


def should_keep(path: Path) -> bool:
    name = path.name
    if name in KEEP_NAMES:
        return True
    lower = name.lower()
    if lower.endswith((".gz", ".br")):
        return False
    return lower.endswith(KEEP_SUFFIXES)


def main() -> int:
    web_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "dist/web").resolve()
    if not web_dir.is_dir():
        print(f"[ERROR] Web export directory not found: {web_dir}", file=sys.stderr)
        return 1

    raw_export_bytes = dir_size(web_dir)

    binary_targets = sorted(
        p for p in web_dir.iterdir() if p.is_file() and p.suffix.lower() in GZBIN_SOURCES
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
        del raw
        gzbin_path = path.with_name(path.name + ".gzbin")
        gzbin_path.write_bytes(gz_data)
        gz_size = len(gz_data)
        gzbin_manifest[path.name] = gz_size
        rows.append(
            {
                "file": path.name,
                "raw_bytes": raw_size,
                "gzbin_bytes": gz_size,
                "ratio": round(raw_size / gz_size, 2) if gz_size else 1.0,
            }
        )

    # Inject exact .gzbin sizes & SHA-256 hashes into index.html.
    index_html = web_dir / "index.html"
    if not index_html.is_file():
        print(f"[ERROR] index.html missing in {web_dir}", file=sys.stderr)
        return 1
    html_text = index_html.read_text(encoding="utf-8")
    placeholder = "/*__ULTRA_GZIP_MANIFEST__*/{}"
    hash_placeholder = "/*__ULTRA_HASH_MANIFEST__*/{}"
    if placeholder in html_text:
        html_text = html_text.replace(
            placeholder, json.dumps(gzbin_manifest, separators=(",", ":")), 1
        )
    else:
        print("[WARN] __ULTRA_GZIP_SIZES__ placeholder not found in index.html", file=sys.stderr)
    if hash_placeholder in html_text:
        html_text = html_text.replace(
            hash_placeholder, json.dumps(hash_manifest, separators=(",", ":")), 1
        )
    else:
        print("[WARN] __ULTRA_ASSET_HASHES__ placeholder not found in index.html", file=sys.stderr)
    index_html.write_text(html_text, encoding="utf-8")
    if "DecompressionStream" not in html_text:
        print("[ERROR] index.html has no DecompressionStream loader; refusing to delete raw assets.",
              file=sys.stderr)
        return 1

    # Remove heavy duplicates the Ultra shell never downloads (raw .wasm/.pck, .gz/.br sidecars, ...).
    removed: list[dict[str, object]] = []
    for path in sorted(web_dir.iterdir()):
        if path.is_file() and not should_keep(path):
            removed.append({"file": path.name, "bytes": path.stat().st_size})
            path.unlink()

    (web_dir / ".nojekyll").touch(exist_ok=True)

    total_raw = sum(int(r["raw_bytes"]) for r in rows)
    total_gz = sum(int(r["gzbin_bytes"]) for r in rows)
    total_ratio = (total_raw / total_gz) if total_gz else 1.0

    report: dict[str, object] = {
        "files": rows,
        "removed_duplicates": removed,
        "total_raw_bytes": total_raw,
        "total_gzbin_bytes": total_gz,
        "total_gzip_ratio": round(total_ratio, 2),
        "raw_web_export_bytes": raw_export_bytes,
    }
    report_path = web_dir / "compression_report.json"
    report_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    # Final size measured after the report exists; re-write once so the number is exact.
    final_bytes = dir_size(web_dir)
    report["final_web_ultra_package_bytes"] = final_bytes
    report["package_size_reduction_x"] = round(raw_export_bytes / final_bytes, 2) if final_bytes else 1.0
    report_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    final_bytes = dir_size(web_dir)
    reduction = raw_export_bytes / final_bytes if final_bytes else 1.0

    md_lines = [
        "### Web Ultra Package (V2): gzip `.gzbin` + 0 bản sao trùng lặp",
        "",
        "| File | Raw Size | `.gzbin` (`gzip -9`) | Network Reduction |",
        "| :--- | ---: | ---: | ---: |",
    ]
    for r in rows:
        md_lines.append(
            f"| `{r['file']}` | {fmt_mb(int(r['raw_bytes']))} | "
            f"**{fmt_mb(int(r['gzbin_bytes']))}** | **{r['ratio']}x** |"
        )
    md_lines.append(
        f"| **TOTAL** | **{fmt_mb(total_raw)}** | **{fmt_mb(total_gz)}** | **{total_ratio:.2f}x** |"
    )
    md_lines += [
        "",
        "| Package metric | Value |",
        "| :--- | ---: |",
        f"| `Raw Web Export MB` | {fmt_mb(raw_export_bytes)} |",
        f"| `Final Web Ultra Package MB` | **{fmt_mb(final_bytes)}** |",
        f"| `Package Size Reduction Nx` | **{reduction:.2f}x** |",
        f"| Removed duplicates | {len(removed)} files ({fmt_mb(sum(int(d['bytes']) for d in removed))}) |",
        "",
        "Final `dist/web/`: " + ", ".join(f"`{p.name}`" for p in sorted(web_dir.iterdir()) if p.is_file()),
    ]

    md_text = "\n".join(md_lines)
    print(md_text)

    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as sf:
            sf.write("\n" + md_text + "\n")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
