#!/usr/bin/env python3
"""
Cao Nguyen HD-2D — Live-Disk Web Inspector Server (Zero-Repack / Zero-Duplicate)
Runs on http://127.0.0.1:8420 using Python 3.12 standard library only.

Reads project assets directly from disk (`d:\\cao nguyen\\{maps,characters,animations,models,textures,layers}`)
on every request with `Cache-Control: no-store, no-cache, must-revalidate`.
"""

from __future__ import annotations

import argparse
import atexit
import base64
from collections import deque
from datetime import datetime
import gc
import gzip
import hashlib
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import math
import mimetypes
import os
from pathlib import Path
import re
import shutil
import socket
import struct
import subprocess
import sys
import threading
import time
from urllib.parse import parse_qs, unquote, urlparse


INSPECTOR_DIR: Path = Path(__file__).resolve().parent
ROOT_DIR: Path = INSPECTOR_DIR.parent.resolve()
UI_DIR: Path = (INSPECTOR_DIR / "ui").resolve()
WEB_ENGINE_DIR: Path = (INSPECTOR_DIR / "web_engine").resolve()
EDIT_REQUESTS_DIR: Path = (INSPECTOR_DIR / "edit_requests").resolve()
PHOTO_REQUESTS_SHOTS_DIR: Path = (ROOT_DIR / "shots" / "photo_requests").resolve()
TUNNEL_URL_FILE: Path = (INSPECTOR_DIR / ".tunnel_url").resolve()
TUNNEL_STATUS_FILE: Path = (INSPECTOR_DIR / ".tunnel_status.json").resolve()

TRYCLOUDFLARE_RE = re.compile(r"https://[a-z0-9-]+\.trycloudflare\.com", re.IGNORECASE)
CLOUDFLARED_CANDIDATES: tuple[str, ...] = (
    r"C:\Program Files (x86)\cloudflared\cloudflared.exe",
    r"C:\Program Files\cloudflared\cloudflared.exe",
)

_TUNNEL_LOCK = threading.Lock()
_TUNNEL_PROC: subprocess.Popen[str] | None = None
_TUNNEL_STATE: dict[str, object] = {
    "status": "idle",  # "idle" | "starting" | "ready" | "error" | "external"
    "last_error": None,
    "public_url": None,
}
_TUNNEL_WORKER_ACTIVE = False
_TUNNEL_GEN = 0

GZIP_ELIGIBLE_SUFFIXES: frozenset[str] = frozenset({
    ".wasm", ".js", ".mjs", ".pck", ".html", ".css", ".json", ".svg",
    ".tscn", ".tres", ".gd", ".gdshader", ".gdshaderinc", ".cfg", ".txt", ".md",
})

# RAM gzip cache ONLY for static engine shell files inside `inspector/web_engine/`
# Key: abs_path_str -> (mtime_ns, raw_size_bytes, gzipped_bytes)
_ENGINE_GZIP_LOCK = threading.Lock()
_ENGINE_GZIP_CACHE: dict[str, tuple[int, int, bytes]] = {}


def format_win_path(path: Path) -> str:
    """Format an absolute path cleanly, normalizing Windows drive letter to lowercase."""
    raw = str(path.resolve())
    if os.name == "nt" and len(raw) >= 2 and raw[1] == ":":
        return raw[0].lower() + raw[1:]
    return raw


DISPLAY_ROOT: str = format_win_path(ROOT_DIR)

CATEGORIES: list[dict[str, str]] = [
    {"id": "maps", "label": "Maps", "vi": "Bản đồ & Địa hình", "icon": "🗺️"},
    {"id": "characters", "label": "Characters", "vi": "Nhân vật", "icon": "🧍"},
    {"id": "animations", "label": "Animations", "vi": "Hoạt ảnh", "icon": "🎞️"},
    {"id": "models", "label": "Models", "vi": "Model 3D & Đạo cụ", "icon": "🧊"},
    {"id": "textures", "label": "Textures", "vi": "Pixel Art & Bảng màu", "icon": "🎨"},
    {"id": "layers", "label": "Layers", "vi": "Lớp cảnh & Khí quyển", "icon": "🌤️"},
]
CATEGORY_IDS: tuple[str, ...] = tuple(c["id"] for c in CATEGORIES)

IGNORED_DIR_NAMES: frozenset[str] = frozenset({".git", ".godot", ".import", "__pycache__", ".venv", "node_modules"})
IGNORED_SUFFIXES: tuple[str, ...] = (".uid", ".import", ".pyc", ".pyo", ".tmp", ".bak")
IGNORED_FILENAMES: frozenset[str] = frozenset({".gdignore", ".DS_Store", "Thumbs.db", "desktop.ini"})

TEXT_EXTENSIONS: frozenset[str] = frozenset({
    "tscn", "tres", "gd", "gdshader", "gdshaderinc", "json", "cfg", "md", "txt", "csv", "toml", "ini", "svg",
})
IMAGE_EXTENSIONS: frozenset[str] = frozenset({"png", "webp", "jpg", "jpeg", "bmp", "gif", "svg"})
ASSET_REF_SUFFIXES: tuple[str, ...] = (
    ".png", ".webp", ".jpg", ".jpeg", ".bmp", ".svg",
    ".tscn", ".tres", ".res", ".gd", ".gdshader", ".gdshaderinc", ".json",
)

MIME_MAP: dict[str, str] = {
    ".html": "text/html; charset=utf-8",
    ".css": "text/css; charset=utf-8",
    ".js": "application/javascript; charset=utf-8",
    ".mjs": "application/javascript; charset=utf-8",
    ".wasm": "application/wasm",
    ".pck": "application/octet-stream",
    ".res": "application/octet-stream",
    ".json": "application/json; charset=utf-8",
    ".tscn": "text/plain; charset=utf-8",
    ".tres": "text/plain; charset=utf-8",
    ".gd": "text/plain; charset=utf-8",
    ".gdshader": "text/plain; charset=utf-8",
    ".gdshaderinc": "text/plain; charset=utf-8",
    ".cfg": "text/plain; charset=utf-8",
    ".md": "text/plain; charset=utf-8",
    ".txt": "text/plain; charset=utf-8",
    ".png": "image/png",
    ".webp": "image/webp",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".gif": "image/gif",
    ".bmp": "image/bmp",
    ".svg": "image/svg+xml",
    ".ico": "image/x-icon",
    ".wav": "audio/wav",
    ".ogg": "audio/ogg",
    ".mp3": "audio/mpeg",
}

RES_PATH_RE = re.compile(r"res://([A-Za-z0-9_./-]+)")
QUOTED_PATH_PROP_RE = re.compile(r'\b(?:recipe_path|texture_path|data_path)\s*=\s*"([^"]+)"')
FILENAME_FRAMES_RE = re.compile(
    r"(?:^|[_.-])(?:f(\d{1,4})|(\d{1,4})f|frames?[_-]?(\d{1,4})|strip[_-]?(\d{1,4}))(?=[_.-]|$)",
    re.IGNORECASE,
)
FILENAME_FPS_RE = re.compile(r"(?:^|[_.-])(\d{1,3}(?:\.\d+)?)fps(?=[_.-]|$)", re.IGNORECASE)
SCRIPT_FRAMES_RE = re.compile(r"(?:@export\s+var\s+frames|^\s*frames)\s*(?::\s*int)?\s*[:=]\s*(\d{1,4})\b", re.MULTILINE)
SCRIPT_FPS_RE = re.compile(r"(?:@export\s+var\s+fps|^\s*fps)\s*(?::\s*float)?\s*[:=]\s*(\d{1,3}(?:\.\d+)?)\b", re.MULTILINE)

WAITING_ENGINE_HTML = """<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="utf-8" />
  <meta http-equiv="refresh" content="2" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Đang chờ nhân Godot WebGL2…</title>
  <style>
    :root { color-scheme: dark; }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      min-height: 100vh;
      display: grid;
      place-items: center;
      background: radial-gradient(circle at 50% 35%, #182030 0%, #0c1017 75%);
      color: #d8e1ee;
      font-family: "Inter", "Segoe UI", system-ui, sans-serif;
      padding: 24px;
    }
    .card {
      max-width: 460px;
      background: rgba(19, 25, 36, 0.92);
      border: 1px solid rgba(126, 162, 214, 0.22);
      border-radius: 12px;
      padding: 24px 26px;
      text-align: center;
      box-shadow: 0 18px 48px rgba(0, 0, 0, 0.45);
    }
    .spinner {
      width: 34px;
      height: 34px;
      margin: 0 auto 14px;
      border-radius: 50%;
      border: 3px solid rgba(125, 211, 252, 0.18);
      border-top-color: #38bdf8;
      animation: spin 0.9s linear infinite;
    }
    @keyframes spin { to { transform: rotate(360deg); } }
    h1 { font-size: 15px; font-weight: 600; margin-bottom: 8px; color: #f1f5f9; }
    p { font-size: 12.5px; line-height: 1.55; color: #94a3b8; }
    code {
      font-family: "JetBrains Mono", Consolas, monospace;
      font-size: 11.5px;
      color: #7dd3fc;
      background: rgba(15, 23, 42, 0.75);
      padding: 2px 6px;
      border-radius: 4px;
    }
    .badge {
      display: inline-block;
      margin-top: 14px;
      padding: 4px 10px;
      font-size: 11px;
      border-radius: 999px;
      background: rgba(56, 189, 248, 0.12);
      color: #7dd3fc;
      border: 1px solid rgba(56, 189, 248, 0.25);
    }
  </style>
</head>
<body>
  <div class="card">
    <div class="spinner" aria-hidden="true"></div>
    <h1>Đang chờ nhân Godot WebGL2 sẵn sàng…</h1>
    <p>
      Máy chủ đang theo dõi trực tiếp <code>inspector/web_engine/engine.html</code>.
      Trang sân khấu này sẽ tự động tải lại sau mỗi <strong>2 giây</strong> ngay khi bản xuất Web hoàn tất.
    </p>
    <span class="badge">Auto-reload: 2s · Chế độ 2D Loupe &amp; Mã nguồn vẫn hoạt động bình thường</span>
  </div>
  <script>
    try {
      window.parent.postMessage({ source: 'cao-nguyen-godot', event: 'engine_waiting' }, '*');
    } catch (_) {}
    setTimeout(() => window.location.reload(), 2000);
  </script>
</body>
</html>
"""


class PathSecurityError(ValueError):
    """Raised when a requested relative path attempts to escape ROOT_DIR."""


def guess_mime_type(path: Path) -> str:
    suffix = path.suffix.lower()
    if suffix in MIME_MAP:
        return MIME_MAP[suffix]
    guessed, _ = mimetypes.guess_type(str(path))
    return guessed or "application/octet-stream"


def should_ignore_file(name: str) -> bool:
    if not name or name.startswith(".") or name in IGNORED_FILENAMES or name.endswith("~"):
        return True
    lower = name.lower()
    return any(lower.endswith(sfx) for sfx in IGNORED_SUFFIXES)


def should_ignore_dir(name: str) -> bool:
    return not name or name.startswith(".") or name in IGNORED_DIR_NAMES


def split_stem_and_ext(filename: str) -> tuple[str, str, bool]:
    """Return (stem, ext_without_dot, is_anim_json)."""
    lower = filename.lower()
    if lower.endswith(".anim.json") and len(filename) > len(".anim.json"):
        return filename[:-len(".anim.json")], "json", True
    dot = filename.rfind(".")
    if dot > 0:
        return filename[:dot], filename[dot + 1:].lower(), False
    return filename, "", False


def resolve_safe_disk_path(raw_rel_path: str, base_dir: Path = ROOT_DIR) -> tuple[Path, str]:
    """
    Validate and resolve a relative path strictly inside `base_dir` (defaults to ROOT_DIR).
    Returns `(resolved_path, normalized_forward_slash_rel_path)`.
    Raises `PathSecurityError` on any traversal or invalid input.
    """
    if not raw_rel_path or "\x00" in raw_rel_path:
        raise PathSecurityError("Empty or invalid path parameter.")

    cleaned = raw_rel_path.strip()
    if cleaned.startswith("res://"):
        cleaned = cleaned[len("res://"):]

    cleaned = cleaned.replace("\\", "/")
    if cleaned.startswith("/") or (len(cleaned) >= 2 and cleaned[1] == ":"):
        raise PathSecurityError("Absolute paths and drive letters are forbidden.")

    parts = [p for p in cleaned.split("/") if p not in ("", ".")]
    if not parts or any(p == ".." for p in parts):
        raise PathSecurityError("Parent directory traversal ('..') is forbidden.")

    if any(p in IGNORED_DIR_NAMES or p == ".git" for p in parts[:-1]):
        raise PathSecurityError("Access to internal system directories is forbidden.")

    candidate = (base_dir / Path(*parts)).resolve()
    base_resolved = base_dir.resolve()
    if candidate == base_resolved or not candidate.is_relative_to(base_resolved):
        raise PathSecurityError("Resolved path escapes workspace root.")

    norm_rel = candidate.relative_to(base_resolved).as_posix()
    return candidate, norm_rel


def read_image_dimensions(path: Path) -> tuple[int, int] | None:
    """Extract (width, height) from PNG, WebP, or JPEG header using stdlib only."""
    ext = path.suffix.lower()
    try:
        with path.open("rb") as fh:
            head = fh.read(64)
        if ext == ".png" and len(head) >= 24 and head[:8] == b"\x89PNG\r\n\x1a\n":
            w, h = struct.unpack(">II", head[16:24])
            return (int(w), int(h)) if w > 0 and h > 0 else None
        if ext == ".webp" and len(head) >= 30 and head[:4] == b"RIFF" and head[8:12] == b"WEBP":
            chunk = head[12:16]
            if chunk == b"VP8X" and len(head) >= 30:
                w = 1 + int.from_bytes(head[24:27], "little")
                h = 1 + int.from_bytes(head[27:30], "little")
                return (w, h)
            if chunk == b"VP8L" and len(head) >= 25 and head[20] == 0x2F:
                bits = int.from_bytes(head[21:25], "little")
                w = (bits & 0x3FFF) + 1
                h = ((bits >> 14) & 0x3FFF) + 1
                return (w, h)
            if chunk == b"VP8 " and len(head) >= 30 and head[23:26] == b"\x9d\x01\x2a":
                w = int.from_bytes(head[26:28], "little") & 0x3FFF
                h = int.from_bytes(head[28:30], "little") & 0x3FFF
                return (w, h)
        if ext in (".jpg", ".jpeg"):
            with path.open("rb") as fh:
                if fh.read(2) != b"\xff\xd8":
                    return None
                while True:
                    marker_prefix = fh.read(1)
                    if not marker_prefix:
                        break
                    if marker_prefix != b"\xff":
                        continue
                    marker = fh.read(1)
                    while marker == b"\xff":
                        marker = fh.read(1)
                    if not marker:
                        break
                    code = marker[0]
                    if code in (0xD8, 0xD9):
                        continue
                    seg_len_bytes = fh.read(2)
                    if len(seg_len_bytes) < 2:
                        break
                    seg_len = struct.unpack(">H", seg_len_bytes)[0]
                    if code in (0xC0, 0xC1, 0xC2, 0xC3, 0xC5, 0xC6, 0xC7, 0xC9, 0xCA, 0xCB, 0xCD, 0xCE, 0xCF):
                        sof = fh.read(5)
                        if len(sof) == 5:
                            h, w = struct.unpack(">HH", sof[1:5])
                            return (int(w), int(h))
                        break
                    if seg_len < 2:
                        break
                    fh.seek(seg_len - 2, os.SEEK_CUR)
    except OSError:
        return None
    return None


def parse_filename_anim_hint(stem: str) -> dict[str, float | int]:
    """Detect `_f6`, `_6f`, `_frames6`, `_strip6`, and `_12fps` conventions in filenames."""
    hint: dict[str, float | int] = {}
    m_frames = FILENAME_FRAMES_RE.search(stem)
    if m_frames:
        for grp in m_frames.groups():
            if grp is not None:
                val = int(grp)
                if val >= 1:
                    hint["frames"] = val
                break
    m_fps = FILENAME_FPS_RE.search(stem)
    if m_fps:
        fps_val = float(m_fps.group(1))
        if fps_val > 0:
            hint["fps"] = fps_val
    return hint


def parse_anim_json_metadata(data: object) -> dict[str, object]:
    """Extract normalized animation metadata (`frames`, `fps`, `loop`, etc.) from parsed JSON."""
    result: dict[str, object] = {}
    if not isinstance(data, dict):
        return result

    frames_val: int | None = None
    raw_frames = data.get("frames")
    if isinstance(raw_frames, int) and not isinstance(raw_frames, bool) and raw_frames >= 1:
        frames_val = raw_frames
    elif isinstance(raw_frames, (list, dict)) and len(raw_frames) >= 1:
        frames_val = len(raw_frames)
    elif isinstance(data.get("frame_count"), int) and data["frame_count"] >= 1:
        frames_val = int(data["frame_count"])
    elif isinstance(data.get("hframes"), int) and data["hframes"] >= 1:
        vframes = int(data.get("vframes", 1)) if isinstance(data.get("vframes"), int) else 1
        frames_val = max(1, int(data["hframes"]) * max(1, vframes))

    if frames_val is not None:
        result["frames"] = frames_val

    for fps_key in ("fps", "frame_rate", "framerate", "speed"):
        raw_fps = data.get(fps_key)
        if isinstance(raw_fps, (int, float)) and not isinstance(raw_fps, bool) and raw_fps > 0:
            result["fps"] = float(raw_fps)
            break

    if isinstance(data.get("loop"), bool):
        result["loop"] = data["loop"]

    for opt_key in ("hframes", "vframes", "frame_width", "frame_height"):
        val = data.get(opt_key)
        if isinstance(val, int) and not isinstance(val, bool) and val >= 1:
            result[opt_key] = val

    return result


def build_folder_tree(items: list[dict[str, object]]) -> dict[str, object]:
    """Organize flat category file items into a nested folder hierarchy matching disk structure."""
    root_node: dict[str, object] = {"name": "", "path": "", "folders": {}, "files": []}
    for item in items:
        subfolder = str(item.get("subfolder") or "")
        cursor = root_node
        if subfolder:
            acc: list[str] = []
            for part in subfolder.split("/"):
                acc.append(part)
                folders_map: dict[str, dict[str, object]] = cursor["folders"]  # type: ignore[assignment]
                if part not in folders_map:
                    folders_map[part] = {
                        "name": part,
                        "path": "/".join(acc),
                        "folders": {},
                        "files": [],
                    }
                cursor = folders_map[part]
        files_list: list[dict[str, object]] = cursor["files"]  # type: ignore[assignment]
        files_list.append(item)

    def finalize(node: dict[str, object]) -> dict[str, object]:
        folders_map: dict[str, dict[str, object]] = node["folders"]  # type: ignore[assignment]
        sorted_folders = [finalize(folders_map[k]) for k in sorted(folders_map.keys(), key=str.lower)]
        files_list: list[dict[str, object]] = node["files"]  # type: ignore[assignment]
        return {
            "name": node["name"],
            "path": node["path"],
            "folders": sorted_folders,
            "files": files_list,
        }

    return finalize(root_node)


def scan_catalog() -> dict[str, object]:
    """
    Live-scan all 6 standard directories directly on disk (`d:\\cao nguyen\\...`).
    Computes `primary` grouping, sibling pairings (e.g. `desk.tscn` <-> `desk.gd`),
    nested folder trees, and a deterministic `workspace_fingerprint`.
    """
    hasher = hashlib.sha256()
    categories_out: dict[str, dict[str, object]] = {}
    all_items: list[dict[str, object]] = []
    total_files = 0
    total_primary = 0

    ext_display_rank = {
        "tscn": 0,
        "anim.json": 1,
        "png": 2,
        "webp": 3,
        "jpg": 4,
        "jpeg": 5,
        "gdshader": 6,
        "gd": 7,
        "tres": 8,
        "res": 9,
        "json": 10,
    }

    for cat_meta in CATEGORIES:
        cat_id = cat_meta["id"]
        cat_dir = ROOT_DIR / cat_id
        cat_exists = cat_dir.is_dir()
        hasher.update(f"cat:{cat_id}:{int(cat_exists)}\n".encode("utf-8"))

        raw_entries: list[dict[str, object]] = []
        if cat_exists:
            for dirpath, dirnames, filenames in os.walk(cat_dir):
                dirnames[:] = sorted([d for d in dirnames if not should_ignore_dir(d)], key=str.lower)
                cur_dir = Path(dirpath)
                rel_dir_to_cat = cur_dir.relative_to(cat_dir).as_posix()
                subfolder = "" if rel_dir_to_cat == "." else rel_dir_to_cat

                for fname in sorted(filenames, key=str.lower):
                    if should_ignore_file(fname):
                        continue
                    fpath = cur_dir / fname
                    try:
                        st = fpath.stat()
                    except OSError:
                        continue

                    rel_path = fpath.relative_to(ROOT_DIR).as_posix()
                    stem, ext, is_anim_json = split_stem_and_ext(fname)
                    badge_ext = "anim.json" if is_anim_json else ext

                    hasher.update(f"{rel_path}|{st.st_size}|{st.st_mtime_ns}\n".encode("utf-8"))

                    entry: dict[str, object] = {
                        "name": fname,
                        "stem": stem,
                        "ext": ext,
                        "badge_ext": badge_ext,
                        "is_anim_json": is_anim_json,
                        "category": cat_id,
                        "subfolder": subfolder,
                        "rel_path": rel_path,
                        "res_path": f"res://{rel_path}",
                        "disk_abs_path": format_win_path(fpath),
                        "size_bytes": int(st.st_size),
                        "mtime": round(st.st_mtime, 3),
                        "primary": True,
                        "companions": [],
                        "paired_with": None,
                    }

                    if ext in ("png", "webp", "jpg", "jpeg"):
                        dims = read_image_dimensions(fpath)
                        if dims:
                            entry["image_size"] = [dims[0], dims[1]]
                        hint = parse_filename_anim_hint(stem)
                        if "frames" in hint:
                            entry["frames_hint"] = int(hint["frames"])

                    raw_entries.append(entry)

        # Group by (subfolder, stem.lower()) to detect scene+script / anim+sheet companions
        groups: dict[tuple[str, str], list[dict[str, object]]] = {}
        for entry in raw_entries:
            key = (str(entry["subfolder"]), str(entry["stem"]).lower())
            groups.setdefault(key, []).append(entry)

        for _, group in groups.items():
            if len(group) <= 1:
                only = group[0]
                b_ext = str(only["badge_ext"])
                only["primary"] = b_ext in (
                    "tscn", "png", "webp", "jpg", "jpeg", "anim.json", "gdshader", "gd", "tres", "res", "json"
                )
                continue

            group.sort(key=lambda it: (ext_display_rank.get(str(it["badge_ext"]), 50), str(it["name"]).lower()))
            scene_item = next((it for it in group if it["badge_ext"] == "tscn"), None)
            anim_item = next((it for it in group if it["badge_ext"] == "anim.json"), None)

            for it in group:
                b_ext = str(it["badge_ext"])
                it["companions"] = [
                    {"rel_path": sib["rel_path"], "name": sib["name"], "badge_ext": sib["badge_ext"]}
                    for sib in group
                    if sib["rel_path"] != it["rel_path"]
                ]
                if b_ext in ("tscn", "png", "webp", "jpg", "jpeg", "anim.json", "gdshader"):
                    it["primary"] = True
                elif b_ext == "gd":
                    if scene_item is not None:
                        it["primary"] = False
                        it["paired_with"] = scene_item["rel_path"]
                    else:
                        it["primary"] = True
                else:
                    lead = scene_item or anim_item
                    if lead is not None and lead is not it:
                        it["primary"] = False
                        it["paired_with"] = lead["rel_path"]
                    else:
                        it["primary"] = True

        raw_entries.sort(
            key=lambda it: (
                str(it["subfolder"]).lower(),
                str(it["stem"]).lower(),
                ext_display_rank.get(str(it["badge_ext"]), 50),
                str(it["name"]).lower(),
            )
        )

        cat_primary_count = sum(1 for it in raw_entries if it["primary"])
        total_files += len(raw_entries)
        total_primary += cat_primary_count
        all_items.extend(raw_entries)

        categories_out[cat_id] = {
            "id": cat_id,
            "label": cat_meta["label"],
            "vi": cat_meta["vi"],
            "icon": cat_meta["icon"],
            "disk_abs_path": format_win_path(cat_dir),
            "exists": cat_exists,
            "count": len(raw_entries),
            "primary_count": cat_primary_count,
            "items": raw_entries,
            "tree": build_folder_tree(raw_entries),
        }

    fingerprint = f"{total_files}:{hasher.hexdigest()[:20]}"
    return {
        "ok": True,
        "root": DISPLAY_ROOT,
        "engine_ready": (WEB_ENGINE_DIR / "engine.wasm").is_file(),
        "workspace_fingerprint": fingerprint,
        "generated_at": round(time.time(), 3),
        "total_files": total_files,
        "primary_files": total_primary,
        "category_order": list(CATEGORY_IDS),
        "categories": categories_out,
        "items": all_items,
    }


def collect_json_relative_strings(obj: object, out: list[str]) -> None:
    """Recursively collect string values in parsed JSON that may be asset paths."""
    if isinstance(obj, str):
        s = obj.strip()
        if s:
            out.append(s)
    elif isinstance(obj, dict):
        for v in obj.values():
            collect_json_relative_strings(v, out)
    elif isinstance(obj, list):
        for item in obj:
            collect_json_relative_strings(item, out)


def is_core_skip_path(rel_path: str) -> bool:
    """Skip bundling `res://hd2d/...` and `res://inspector/...` which already live in the engine shell."""
    return rel_path.startswith("hd2d/") or rel_path.startswith("inspector/")


def ext_dependency_tier(ext: str) -> int:
    """
    Dependency load order required by the Godot bridge:
    images/binary (0) & shaders (1..2) -> json (3) -> tres (4) -> gd (5) -> tscn (6).
    The root `entry` is always placed at the very end after sorting.
    """
    if ext in ("png", "webp", "jpg", "jpeg", "bmp", "gif", "svg", "res", "wav", "ogg", "mp3"):
        return 0
    if ext == "gdshaderinc":
        return 1
    if ext == "gdshader":
        return 2
    if ext in ("json", "cfg", "txt"):
        return 3
    if ext == "tres":
        return 4
    if ext == "gd":
        return 5
    if ext == "tscn":
        return 6
    return 4


def topological_sort_files(
    file_rels: set[str],
    deps_map: dict[str, set[str]],
    entry_rel: str,
    ext_by_rel: dict[str, str],
) -> list[str]:
    """
    Sort bundle files so every dependency comes before its dependent, respecting extension tiers
    (`png/webp/jpg` & `gdshader/gdshaderinc` -> `json` -> `gd` -> `tscn`), with `entry_rel` strictly last.
    """
    others = [r for r in file_rels if r != entry_rel]
    others_set = set(others)

    # Initial tier-first deterministic order
    others.sort(key=lambda r: (ext_dependency_tier(ext_by_rel.get(r, "")), r.lower()))

    visited: set[str] = set()
    visiting: set[str] = set()
    ordered: list[str] = []

    def visit(node: str) -> None:
        if node in visited or node not in others_set:
            return
        if node in visiting:
            return
        visiting.add(node)
        children = sorted(
            (d for d in deps_map.get(node, set()) if d in others_set),
            key=lambda r: (ext_dependency_tier(ext_by_rel.get(r, "")), r.lower()),
        )
        for child in children:
            visit(child)
        visiting.remove(node)
        visited.add(node)
        ordered.append(node)

    # Group by extension tier so cross-tier rules hold while preserving intra-tier topological order
    for node in others:
        visit(node)

    # Stable bucket sort by tier only when there isn't a reverse dependency, keeping topological order within tiers
    ordered.sort(key=lambda r: ext_dependency_tier(ext_by_rel.get(r, "")))
    # Re-run intra-tier DFS per tier so `a.gd` comes before `b.gd` and `child.tscn` before `parent.tscn`
    final_others: list[str] = []
    tiers = sorted({ext_dependency_tier(ext_by_rel.get(r, "")) for r in others})
    for tier in tiers:
        tier_nodes = [r for r in others if ext_dependency_tier(ext_by_rel.get(r, "")) == tier]
        tier_set = set(tier_nodes)
        t_visited: set[str] = set()
        t_visiting: set[str] = set()

        def visit_tier(n: str) -> None:
            if n in t_visited:
                return
            if n in t_visiting:
                return
            t_visiting.add(n)
            for dep in sorted((d for d in deps_map.get(n, set()) if d in tier_set), key=str.lower):
                visit_tier(dep)
            t_visiting.remove(n)
            t_visited.add(n)
            final_others.append(n)

        for n in sorted(tier_nodes, key=str.lower):
            visit_tier(n)

    final_others.append(entry_rel)
    return final_others


def get_lan_urls(port: int) -> list[str]:
    """Discover real LAN IPv4 addresses of this machine for Wi-Fi mobile access."""
    ips: list[str] = []

    def _add_ip(candidate: str) -> None:
        c = candidate.strip()
        if not c or c.startswith("127.") or c.startswith("0.") or c.startswith("169.254."):
            return
        if c not in ips:
            ips.append(c)

    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(0.25)
            s.connect(("8.8.8.8", 80))
            _add_ip(s.getsockname()[0])
    except OSError:
        pass

    try:
        for info in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET):
            addr = info[4][0]
            if isinstance(addr, str):
                _add_ip(addr)
    except OSError:
        pass

    return [f"http://{ip}:{port}" for ip in ips]


def find_cloudflared_binary() -> str | None:
    """Locate cloudflared executable in standard Windows install paths or PATH."""
    for cand in CLOUDFLARED_CANDIDATES:
        if Path(cand).is_file():
            return cand
    return shutil.which("cloudflared")


def _remove_tunnel_files(remove_status: bool = False) -> None:
    for path in (TUNNEL_URL_FILE, TUNNEL_STATUS_FILE) if remove_status else (TUNNEL_URL_FILE,):
        try:
            if path.exists():
                path.unlink()
        except OSError:
            pass


def _terminate_proc(proc: subprocess.Popen[str] | None) -> None:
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


def _cleanup_tunnel_on_exit() -> None:
    global _TUNNEL_PROC, _TUNNEL_WORKER_ACTIVE, _TUNNEL_GEN
    with _TUNNEL_LOCK:
        _TUNNEL_GEN += 1
        proc = _TUNNEL_PROC
        _TUNNEL_PROC = None
        _TUNNEL_WORKER_ACTIVE = False
        had_proc = proc is not None
    _terminate_proc(proc)
    if had_proc:
        _remove_tunnel_files(remove_status=False)


atexit.register(_cleanup_tunnel_on_exit)


def _read_external_tunnel_status() -> dict[str, object] | None:
    if not TUNNEL_STATUS_FILE.is_file():
        return None
    try:
        data = json.loads(TUNNEL_STATUS_FILE.read_text(encoding="utf-8", errors="ignore"))
        return data if isinstance(data, dict) else None
    except (OSError, json.JSONDecodeError):
        return None


def _read_tunnel_url_file() -> str | None:
    if not TUNNEL_URL_FILE.is_file():
        return None
    try:
        raw_url = TUNNEL_URL_FILE.read_text(encoding="utf-8", errors="ignore").strip()
        if raw_url.startswith(("https://", "http://")):
            return raw_url
    except OSError:
        return None
    return None


def _build_tunnel_info_locked(port: int) -> dict[str, object]:
    global _TUNNEL_PROC
    file_url = _read_tunnel_url_file()
    proc = _TUNNEL_PROC
    proc_running = proc is not None and proc.poll() is None

    status = str(_TUNNEL_STATE.get("status") or "idle")
    last_error = _TUNNEL_STATE.get("last_error")
    state_url = _TUNNEL_STATE.get("public_url")

    # Detect unexpected exit of managed process when worker is no longer active
    if not _TUNNEL_WORKER_ACTIVE and proc is not None and not proc_running:
        rc = proc.returncode
        _TUNNEL_PROC = None
        if status in ("starting", "ready"):
            status = "error"
            state_url = None
            if not last_error:
                last_error = f"Tiến trình cloudflared đã tự thoát (mã {rc})."
            _TUNNEL_STATE["status"] = status
            _TUNNEL_STATE["public_url"] = None
            _TUNNEL_STATE["last_error"] = last_error

    public_url: str | None = None
    tunnel_running = False

    if status == "starting":
        tunnel_running = bool(_TUNNEL_WORKER_ACTIVE or proc_running)
        public_url = None
    elif status == "ready":
        public_url = str(state_url) if isinstance(state_url, str) and state_url else file_url
        tunnel_running = proc_running and bool(public_url)
    elif status == "error":
        tunnel_running = False
        public_url = None
    else:
        # "idle" or "external": check if external runner (run_with_tunnel.py) is active
        ext = _read_external_tunnel_status()
        if file_url:
            status = "external"
            public_url = file_url
            tunnel_running = True
            last_error = None
        elif ext is not None:
            ext_status = str(ext.get("status") or "idle")
            if ext_status in ("starting", "error", "external", "ready"):
                status = "external" if ext_status == "ready" else ext_status
                last_error = ext.get("last_error")
                tunnel_running = ext_status == "starting"
        else:
            status = "idle"
            tunnel_running = False

    return {
        "ok": True,
        "public_url": public_url,
        "lan_urls": get_lan_urls(port),
        "local_url": f"http://127.0.0.1:{port}",
        "tunnel_running": tunnel_running,
        "tunnel_status": status,
        "last_error": last_error if isinstance(last_error, str) and last_error else None,
    }


def read_tunnel_info(port: int) -> dict[str, object]:
    """Read live Cloudflared tunnel URL, process status, errors, and real LAN URLs."""
    with _TUNNEL_LOCK:
        return _build_tunnel_info_locked(port)


def _sleep_interruptible(seconds: float, expected_gen: int) -> bool:
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        with _TUNNEL_LOCK:
            if _TUNNEL_GEN != expected_gen:
                return False
        time.sleep(min(0.25, max(0.0, deadline - time.monotonic())))
    with _TUNNEL_LOCK:
        return _TUNNEL_GEN == expected_gen


def _tunnel_worker(port: int, cf_bin: str, gen: int, max_retries: int) -> None:
    global _TUNNEL_PROC, _TUNNEL_WORKER_ACTIVE
    tunnel_cmd = [cf_bin, "tunnel", "--url", f"http://127.0.0.1:{port}", "--no-autoupdate"]
    total_attempts = 1 + max(0, max_retries)
    final_error = "Không thể khởi động Cloudflare Tunnel."

    try:
        for attempt in range(total_attempts):
            with _TUNNEL_LOCK:
                if _TUNNEL_GEN != gen:
                    return

            creationflags = subprocess.CREATE_NO_WINDOW if os.name == "nt" and hasattr(subprocess, "CREATE_NO_WINDOW") else 0
            try:
                proc = subprocess.Popen(
                    tunnel_cmd,
                    cwd=str(ROOT_DIR),
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    encoding="utf-8",
                    errors="replace",
                    creationflags=creationflags,
                )
            except OSError as exc:
                final_error = f"Không thể chạy cloudflared: {exc}"
                break

            with _TUNNEL_LOCK:
                if _TUNNEL_GEN != gen:
                    _terminate_proc(proc)
                    return
                _TUNNEL_PROC = proc

            captured_url: str | None = None
            saw_429 = False
            recent_errors: deque[str] = deque(maxlen=6)

            if proc.stdout is not None:
                for raw_line in proc.stdout:
                    with _TUNNEL_LOCK:
                        if _TUNNEL_GEN != gen:
                            _terminate_proc(proc)
                            return

                    line_clean = raw_line.strip()
                    lower_line = line_clean.lower()
                    if "429" in line_clean or "too many requests" in lower_line:
                        saw_429 = True
                    if "err" in line_clean or "failed" in lower_line or "429" in line_clean:
                        recent_errors.append(line_clean)

                    m = TRYCLOUDFLARE_RE.search(raw_line)
                    if m and captured_url is None:
                        captured_url = m.group(0)
                        try:
                            TUNNEL_URL_FILE.write_text(captured_url + "\n", encoding="utf-8")
                        except OSError as exc:
                            recent_errors.append(f"Không ghi được .tunnel_url: {exc}")
                        with _TUNNEL_LOCK:
                            if _TUNNEL_GEN != gen:
                                _terminate_proc(proc)
                                return
                            _TUNNEL_STATE["status"] = "ready"
                            _TUNNEL_STATE["public_url"] = captured_url
                            _TUNNEL_STATE["last_error"] = None

            rc = proc.wait()
            with _TUNNEL_LOCK:
                if _TUNNEL_GEN != gen:
                    return
                if _TUNNEL_PROC is proc:
                    _TUNNEL_PROC = None

            if captured_url is not None:
                # Tunnel was live and later exited
                _remove_tunnel_files(remove_status=False)
                with _TUNNEL_LOCK:
                    if _TUNNEL_GEN == gen:
                        _TUNNEL_STATE["status"] = "error"
                        _TUNNEL_STATE["public_url"] = None
                        _TUNNEL_STATE["last_error"] = f"Đường hầm Cloudflare đã ngắt kết nối (mã {rc})."
                return

            if saw_429:
                final_error = (
                    "Cloudflare giới hạn tần suất (HTTP 429 Too Many Requests). "
                    "Vui lòng đợi vài chục giây rồi bấm thử lại."
                )
            elif recent_errors:
                final_error = f"cloudflared lỗi: {recent_errors[-1]}"
            else:
                final_error = f"cloudflared thoát sớm với mã {rc} trước khi cấp link."

            if attempt < total_attempts - 1 and (saw_429 or rc != 0):
                with _TUNNEL_LOCK:
                    if _TUNNEL_GEN != gen:
                        return
                    _TUNNEL_STATE["status"] = "starting"
                    _TUNNEL_STATE["last_error"] = (
                        f"Gặp giới hạn tạm thời (lần {attempt + 1}/{total_attempts}), đang thử lại sau 4 giây…"
                        if saw_429
                        else f"Kết nối chưa thành công (lần {attempt + 1}/{total_attempts}), đang thử lại…"
                    )
                if not _sleep_interruptible(4.0, gen):
                    return
                continue
            break

        with _TUNNEL_LOCK:
            if _TUNNEL_GEN == gen:
                _TUNNEL_STATE["status"] = "error"
                _TUNNEL_STATE["public_url"] = None
                _TUNNEL_STATE["last_error"] = final_error
    finally:
        with _TUNNEL_LOCK:
            if _TUNNEL_GEN == gen:
                _TUNNEL_WORKER_ACTIVE = False


def start_managed_tunnel(port: int, restart: bool = True, max_retries: int = 2) -> dict[str, object]:
    """Start (or restart) managed cloudflared Quick Tunnel in a background thread."""
    global _TUNNEL_PROC, _TUNNEL_WORKER_ACTIVE, _TUNNEL_GEN

    clamped_retries = max(0, min(int(max_retries), 5))
    old_proc: subprocess.Popen[str] | None = None

    with _TUNNEL_LOCK:
        cur_status = str(_TUNNEL_STATE.get("status") or "idle")
        cur_proc_alive = _TUNNEL_PROC is not None and _TUNNEL_PROC.poll() is None

        if not restart:
            if cur_status == "starting" and _TUNNEL_WORKER_ACTIVE:
                return _build_tunnel_info_locked(port)
            if cur_status == "ready" and cur_proc_alive and _TUNNEL_STATE.get("public_url"):
                return _build_tunnel_info_locked(port)

        _TUNNEL_GEN += 1
        gen = _TUNNEL_GEN
        old_proc = _TUNNEL_PROC
        _TUNNEL_PROC = None
        _TUNNEL_WORKER_ACTIVE = False

    if old_proc is not None:
        _terminate_proc(old_proc)

    _remove_tunnel_files(remove_status=True)

    cf_bin = find_cloudflared_binary()
    if cf_bin is None:
        with _TUNNEL_LOCK:
            if _TUNNEL_GEN == gen:
                _TUNNEL_STATE["status"] = "error"
                _TUNNEL_STATE["public_url"] = None
                _TUNNEL_STATE["last_error"] = (
                    "Không tìm thấy cloudflared.exe trên máy "
                    "(đã kiểm tra Program Files và PATH)."
                )
            return _build_tunnel_info_locked(port)

    with _TUNNEL_LOCK:
        if _TUNNEL_GEN == gen:
            _TUNNEL_STATE["status"] = "starting"
            _TUNNEL_STATE["public_url"] = None
            _TUNNEL_STATE["last_error"] = None
            _TUNNEL_WORKER_ACTIVE = True
            t = threading.Thread(
                target=_tunnel_worker,
                args=(port, cf_bin, gen, clamped_retries),
                name=f"cloudflared-tunnel-{gen}",
                daemon=True,
            )
            t.start()
        return _build_tunnel_info_locked(port)


def _is_terrain_recipe_gd(path: Path) -> bool:
    if not path.is_file() or path.suffix.lower() != ".gd":
        return False
    try:
        txt = path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return False
    return "BOUNDS" in txt and "func height" in txt


def find_companion_terrain_recipe(res_abs: Path) -> Path | None:
    """Locate a lightweight procedural `.gd` terrain recipe matching a baked `.res` terrain file."""
    stem = res_abs.stem
    base_stem = re.sub(r"(?:_ground|_mesh|_terrain|_data)$", "", stem, flags=re.IGNORECASE)
    search_dirs: list[Path] = []
    for d in (res_abs.parent, res_abs.parent.parent, ROOT_DIR / "maps"):
        try:
            dr = d.resolve()
            if dr.is_dir() and dr.is_relative_to(ROOT_DIR) and dr not in search_dirs:
                search_dirs.append(dr)
        except OSError:
            continue

    candidate_names: list[str] = []
    for nm in (f"{stem}_recipe.gd", f"{base_stem}_recipe.gd", f"{base_stem}.gd", "recipe.gd", "school_recipe.gd"):
        if nm not in candidate_names:
            candidate_names.append(nm)

    for d in search_dirs:
        for nm in candidate_names:
            cand = d / nm
            if _is_terrain_recipe_gd(cand):
                return cand.resolve()

    for d in search_dirs:
        try:
            for child in sorted(d.glob("*recipe*.gd")):
                if _is_terrain_recipe_gd(child):
                    return child.resolve()
        except OSError:
            continue
    return None


def build_bundle(raw_rel_path: str) -> dict[str, object]:
    """
    Build a live `load_bundle` payload directly from disk for `<raw_rel_path>`,
    recursively resolving all non-`hd2d/` dependencies and animation metadata.
    Automatically skips heavy baked `.res` terrain meshes over 4G/5G in favor of ~3KB `.gd` recipes!
    """
    entry_abs, entry_rel = resolve_safe_disk_path(raw_rel_path, ROOT_DIR)
    if not entry_abs.is_file():
        raise FileNotFoundError(f"File not found on disk: {entry_rel}")

    entry_stat = entry_abs.stat()
    parts = entry_rel.split("/")
    category = parts[0] if len(parts) > 1 and parts[0] in CATEGORY_IDS else (parts[0] if len(parts) > 1 else "root")

    queue: deque[str] = deque([entry_rel])
    discovered: dict[str, Path] = {entry_rel: entry_abs}
    deps_map: dict[str, set[str]] = {entry_rel: set()}
    core_refs: set[str] = set()
    skipped_baked_res: set[str] = set()
    text_cache: dict[str, str] = {}
    parsed_json_cache: dict[str, object] = {}

    def add_dependency(parent_rel: str, dep_abs: Path) -> None:
        try:
            dep_rel = dep_abs.resolve().relative_to(ROOT_DIR).as_posix()
        except ValueError:
            return
        if should_ignore_file(dep_abs.name):
            return
        if is_core_skip_path(dep_rel):
            core_refs.add(f"res://{dep_rel}")
            return
        if not dep_abs.is_file():
            return

        # Mobile 4G/5G optimization: skip multi-MB baked `.res` dependencies in favor of live `.gd` recipe
        if dep_abs.suffix.lower() == ".res" and dep_rel != entry_rel:
            skipped_baked_res.add(f"res://{dep_rel}")
            comp_recipe = find_companion_terrain_recipe(dep_abs)
            if comp_recipe is not None:
                add_dependency(parent_rel, comp_recipe)
            return

        deps_map.setdefault(parent_rel, set()).add(dep_rel)
        if dep_rel not in discovered:
            discovered[dep_rel] = dep_abs.resolve()
            deps_map.setdefault(dep_rel, set())
            queue.append(dep_rel)

    # If user clicked a `.res` file directly in `maps/`, auto-include its companion `.gd` recipe
    if entry_abs.suffix.lower() == ".res":
        direct_recipe = find_companion_terrain_recipe(entry_abs)
        if direct_recipe is not None:
            add_dependency(entry_rel, direct_recipe)

    while queue:
        cur_rel = queue.popleft()
        cur_abs = discovered[cur_rel]
        cur_stem, cur_ext, cur_is_anim_json = split_stem_and_ext(cur_abs.name)

        if cur_ext in TEXT_EXTENSIONS:
            try:
                txt = cur_abs.read_text(encoding="utf-8", errors="replace")
            except OSError:
                txt = ""
            text_cache[cur_rel] = txt

            # 1) Scan `res://...` references in text assets
            for match in RES_PATH_RE.finditer(txt):
                raw_target = match.group(1)
                candidates = [raw_target]
                if raw_target.endswith("."):
                    candidates.append(raw_target.rstrip("."))
                for cand in candidates:
                    try:
                        cand_abs, cand_rel = resolve_safe_disk_path(cand, ROOT_DIR)
                    except PathSecurityError:
                        continue
                    if is_core_skip_path(cand_rel):
                        core_refs.add(f"res://{cand_rel}")
                        break
                    if cand_abs.is_file():
                        add_dependency(cur_rel, cand_abs)
                        break

            # 1b) Also scan explicit `recipe_path = "..."` / `texture_path = "..."` even if `res://` was omitted
            for qmatch in QUOTED_PATH_PROP_RE.finditer(txt):
                qval = qmatch.group(1).strip()
                if not qval or qval.startswith("res://"):
                    continue
                for qcand in (qval, (cur_abs.parent / qval).as_posix()):
                    try:
                        q_abs, q_rel = resolve_safe_disk_path(qcand, ROOT_DIR)
                    except PathSecurityError:
                        continue
                    if not is_core_skip_path(q_rel) and q_abs.is_file():
                        add_dependency(cur_rel, q_abs)
                        break

            # 2) For JSON / `.anim.json`, also resolve relative paths in the same directory
            if cur_ext == "json":
                try:
                    parsed = json.loads(txt)
                    parsed_json_cache[cur_rel] = parsed
                except json.JSONDecodeError:
                    parsed = None

                if parsed is not None:
                    str_vals: list[str] = []
                    collect_json_relative_strings(parsed, str_vals)
                    for sval in str_vals:
                        if sval.startswith("res://"):
                            continue
                        if "://" in sval or "\x00" in sval:
                            continue
                        lower_s = sval.lower()
                        if any(lower_s.endswith(sfx) for sfx in ASSET_REF_SUFFIXES):
                            cand_local = (cur_abs.parent / sval).resolve()
                            if cand_local.is_relative_to(ROOT_DIR) and cand_local.is_file():
                                add_dependency(cur_rel, cand_local)

                # If `<stem>.anim.json` sits next to `<stem>.png`, include `<stem>.png` automatically
                if cur_is_anim_json:
                    for img_ext in ("png", "webp", "jpg"):
                        sibling_img = cur_abs.parent / f"{cur_stem}.{img_ext}"
                        if sibling_img.is_file():
                            add_dependency(cur_rel, sibling_img)
                            break

        # 3) If an image has a companion `<stem>.anim.json` beside it, pull in metadata (and companion file)
        if cur_ext in ("png", "webp", "jpg", "jpeg"):
            sibling_anim = cur_abs.parent / f"{cur_stem}.anim.json"
            if sibling_anim.is_file():
                add_dependency(cur_rel, sibling_anim)

    # Determine `anim_meta` from `.anim.json`, filename suffixes (`_f6.png` / `_6f.png`), or script/scene exports
    anim_meta: dict[str, object] = {"frames": 1, "fps": 8.0, "loop": True}
    entry_stem, entry_ext, entry_is_anim_json = split_stem_and_ext(entry_abs.name)

    # Priority A: Entry or sibling `.anim.json`
    anim_json_rels: list[str] = []
    if entry_is_anim_json:
        anim_json_rels.append(entry_rel)
    sibling_anim_rel = (entry_abs.parent / f"{entry_stem}.anim.json").resolve()
    if sibling_anim_rel.is_relative_to(ROOT_DIR):
        sib_rel_str = sibling_anim_rel.relative_to(ROOT_DIR).as_posix()
        if sib_rel_str in parsed_json_cache and sib_rel_str not in anim_json_rels:
            anim_json_rels.append(sib_rel_str)
    for r in sorted(parsed_json_cache.keys()):
        if r.lower().endswith(".anim.json") and r not in anim_json_rels:
            anim_json_rels.append(r)

    # Priority B: Filename convention on entry or referenced images
    for img_rel in [entry_rel] + [r for r in discovered if r != entry_rel]:
        img_path = discovered[img_rel]
        s_stem, s_ext, _ = split_stem_and_ext(img_path.name)
        if s_ext in ("png", "webp", "jpg", "jpeg"):
            fn_hint = parse_filename_anim_hint(s_stem)
            if "frames" in fn_hint and anim_meta["frames"] == 1:
                anim_meta["frames"] = int(fn_hint["frames"])
            if "fps" in fn_hint:
                anim_meta["fps"] = float(fn_hint["fps"])

    # Priority C: `.tscn` or `.gd` explicit `frames = N` / `fps = N`
    if entry_rel in text_cache and entry_ext in ("tscn", "gd"):
        entry_txt = text_cache[entry_rel]
        m_fr = SCRIPT_FRAMES_RE.search(entry_txt)
        if m_fr and int(m_fr.group(1)) >= 1:
            anim_meta["frames"] = int(m_fr.group(1))
        m_fp = SCRIPT_FPS_RE.search(entry_txt)
        if m_fp and float(m_fp.group(1)) > 0:
            anim_meta["fps"] = float(m_fp.group(1))

    # Apply `.anim.json` metadata highest priority if present
    if anim_json_rels:
        primary_anim_data = parsed_json_cache.get(anim_json_rels[0])
        extracted = parse_anim_json_metadata(primary_anim_data)
        anim_meta.update(extracted)

    # Attach primary sprite dimensions & sprite `rel_path` when available (helpful for 2D Loupe & Stage)
    primary_image_rel: str | None = None
    if entry_ext in ("png", "webp", "jpg", "jpeg"):
        primary_image_rel = entry_rel
    else:
        img_candidates = [
            r for r in discovered
            if split_stem_and_ext(discovered[r].name)[1] in ("png", "webp", "jpg", "jpeg")
        ]
        if len(img_candidates) == 1:
            primary_image_rel = img_candidates[0]
        elif img_candidates:
            same_stem = [r for r in img_candidates if split_stem_and_ext(discovered[r].name)[0] == entry_stem]
            primary_image_rel = same_stem[0] if same_stem else img_candidates[0]

    if primary_image_rel:
        dims = read_image_dimensions(discovered[primary_image_rel])
        if dims:
            anim_meta["width_px"] = dims[0]
            anim_meta["height_px"] = dims[1]
        anim_meta["sprite_rel_path"] = primary_image_rel

    ext_by_rel = {r: split_stem_and_ext(p.name)[1] for r, p in discovered.items()}
    sorted_rels = topological_sort_files(set(discovered.keys()), deps_map, entry_rel, ext_by_rel)

    has_recipe_gd = any(split_stem_and_ext(p.name)[1] == "gd" and _is_terrain_recipe_gd(p) for p in discovered.values())
    files_payload: list[dict[str, object]] = []
    for rel in sorted_rels:
        fpath = discovered[rel]
        _, fext, _ = split_stem_and_ext(fpath.name)
        fstat = fpath.stat()
        if fext in TEXT_EXTENSIONS:
            txt_content = text_cache.get(rel)
            if txt_content is None:
                txt_content = fpath.read_text(encoding="utf-8", errors="replace")
            files_payload.append({
                "res_path": f"res://{rel}",
                "rel_path": rel,
                "kind": "text",
                "ext": fext,
                "text": txt_content,
                "size_bytes": int(fstat.st_size),
            })
        elif fext == "res" and (has_recipe_gd or fstat.st_size > 65536):
            # Omit multi-MB baked `.res` base64 payload over mobile networks
            skipped_baked_res.add(f"res://{rel}")
            files_payload.append({
                "res_path": f"res://{rel}",
                "rel_path": rel,
                "kind": "skipped_res",
                "ext": fext,
                "base64": "",
                "size_bytes": int(fstat.st_size),
            })
        else:
            raw_bytes = fpath.read_bytes()
            b64_content = base64.b64encode(raw_bytes).decode("ascii")
            files_payload.append({
                "res_path": f"res://{rel}",
                "rel_path": rel,
                "kind": "base64",
                "ext": fext,
                "base64": b64_content,
                "size_bytes": int(fstat.st_size),
            })

    return {
        "op": "load_bundle",
        "entry": f"res://{entry_rel}",
        "rel_path": entry_rel,
        "category": category,
        "disk_abs_path": format_win_path(entry_abs),
        "mtime": round(entry_stat.st_mtime, 3),
        "size_bytes": int(entry_stat.st_size),
        "anim_meta": anim_meta,
        "core_refs": sorted(core_refs),
        "skipped_baked_res": sorted(skipped_baked_res),
        "files": files_payload,
    }


# =============================================================================
# F2 — Live Blueprint Extraction (Truong Cao Nguyen 2.5D/3D) & Scope Export
# =============================================================================

_TSCN_NODE_RE = re.compile(
    r'\[node\s+name="([^"]+)"([^\]]*)\](.*?)(?=\n\[|\Z)',
    re.DOTALL,
)
_TSCN_EXT_RES_RE = re.compile(
    r'\[ext_resource\s+[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"'
)
_TSCN_VEC3_RE = re.compile(
    r'position\s*=\s*Vector3\(\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*\)'
)
_GD_CONST_NUM_RE = re.compile(
    r'(?:const|@export(?:_range\([^)]*\))?\s+var)\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::\s*(?:int|float))?\s*:?=\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)(?=\s|$|#)'
)
_GD_LOCAL_NUM_RE = re.compile(
    r'\bvar\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?::\s*(?:int|float))?\s*:?=\s*([-+]?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?)(?=\s|$|#)'
)
_RECIPE_BOUNDS_RE = re.compile(
    r'const\s+BOUNDS\s*:?=\s*Rect2\(\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*\)'
)
_IN_RECT_LINE_RE = re.compile(
    r'_in_rect\(\s*x\s*,\s*z\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*,\s*([-+0-9.eE]+)\s*\)(?:[^\n#]*#\s*(.+))?'
)


def _read_text_safe(rel_path: str) -> str:
    fpath, _ = resolve_safe_disk_path(rel_path, ROOT_DIR)
    if not fpath.is_file():
        return ""
    return fpath.read_text(encoding="utf-8", errors="replace")


def _camel_to_snake(name: str) -> str:
    s1 = re.sub(r'(.)([A-Z][a-z]+)', r'\1_\2', name)
    return re.sub(r'([a-z0-9])([A-Z])', r'\1_\2', s1).lower()


def _parse_tscn_positions(tscn_text: str) -> dict[str, tuple[float, float, float]]:
    positions: dict[str, tuple[float, float, float]] = {}
    for m in _TSCN_NODE_RE.finditer(tscn_text):
        node_name = m.group(1)
        body = m.group(3)
        vm = _TSCN_VEC3_RE.search(body)
        if vm:
            positions[node_name] = (float(vm.group(1)), float(vm.group(2)), float(vm.group(3)))
        else:
            positions[node_name] = (0.0, 0.0, 0.0)
    return positions


def _parse_tscn_nodes(tscn_text: str) -> tuple[dict[str, str], list[dict[str, object]]]:
    ext_by_path: dict[str, str] = {}
    for em in _TSCN_EXT_RES_RE.finditer(tscn_text):
        ext_by_path[em.group(1)] = em.group(2)

    nodes: list[dict[str, object]] = []
    for m in _TSCN_NODE_RE.finditer(tscn_text):
        name = m.group(1)
        header = m.group(2)
        body = m.group(3)
        inst_m = re.search(r'instance=ExtResource\("([^"]+)"\)', header)
        vm = _TSCN_VEC3_RE.search(body)
        pos = (float(vm.group(1)), float(vm.group(2)), float(vm.group(3))) if vm else (0.0, 0.0, 0.0)
        nodes.append({
            "name": name,
            "instance_id": inst_m.group(1) if inst_m else "",
            "pos": pos,
            "body": body,
        })
    return ext_by_path, nodes


def _parse_gd_numbers(gd_text: str, include_locals: bool = False) -> dict[str, float]:
    nums: dict[str, float] = {}
    for m in _GD_CONST_NUM_RE.finditer(gd_text):
        nums[m.group(1)] = float(m.group(2))
    if include_locals:
        for m in _GD_LOCAL_NUM_RE.finditer(gd_text):
            nums.setdefault(m.group(1), float(m.group(2)))
    return nums


def _make_block(
    block_id: str,
    *,
    x: float,
    z: float,
    w: float,
    d: float,
    y_base: float = 0.0,
    height: float = 1.0,
    floors: int = 0,
    rot_deg: float = 0.0,
    category: str,
    color: str,
    shape: str = "box",
    label: str,
    source_path: str,
    group_id: str = "",
    hollow: bool = False,
    note: str = "",
    layer: str = "",
) -> dict[str, object]:
    blk: dict[str, object] = {
        "id": block_id,
        "x": round(float(x), 3),
        "z": round(float(z), 3),
        "w": round(max(0.1, float(w)), 3),
        "d": round(max(0.1, float(d)), 3),
        "y_base": round(float(y_base), 3),
        "height": round(max(0.01, float(height)), 3),
        "floors": int(max(0, floors)),
        "rot_deg": round(float(rot_deg), 2),
        "category": category,
        "color": color,
        "shape": shape,
        "label": label,
        "source_path": source_path,
        "group_id": group_id,
        "hollow": bool(hollow),
        "note": note,
    }
    if layer:
        blk["layer"] = layer
    return blk


def _rect_to_block(
    block_id: str,
    x0: float,
    z0: float,
    x1: float,
    z1: float,
    **kwargs: object,
) -> dict[str, object]:
    xa, xb = min(x0, x1), max(x0, x1)
    za, zb = min(z0, z1), max(z0, z1)
    return _make_block(
        block_id,
        x=(xa + xb) * 0.5,
        z=(za + zb) * 0.5,
        w=xb - xa,
        d=zb - za,
        **kwargs,  # type: ignore[arg-type]
    )


def extract_live_blueprint() -> dict[str, object]:
    """
    Read directly from `maps/truong_cao_nguyen/*`, `models/*`, and `layers/*` on disk
    to extract normalized 3D massing blocks of Trường Cao Nguyên.
    """
    tscn_rel = "maps/truong_cao_nguyen/truong_cao_nguyen.tscn"
    recipe_rel = "maps/truong_cao_nguyen/truong_cao_nguyen_recipe.gd"
    u_rel = "models/kien_truc/toa_trung_tam_chu_u/toa_trung_tam_chu_u.gd"
    phu_rel = "models/kien_truc/toa_phu_ben_trai/toa_phu_ben_trai.gd"
    xe_rel = "models/kien_truc/nha_xe_mai_che/nha_xe_mai_che.gd"
    xe_tscn_rel = "models/kien_truc/nha_xe_mai_che/nha_xe_mai_che.tscn"
    sport_rel = "models/san_bai/san_be_tong_the_thao/san_be_tong_the_thao.gd"
    san_gach_rel = "models/san_bai/san_gach_do_cau_long/san_gach_do_cau_long.gd"
    dao_co_rel = "models/san_bai/dao_co_san_truoc/dao_co_san_truoc.gd"
    bon_rel = "models/san_bai/bon_hoa_tron/bon_hoa_tron.gd"
    rao_rel = "models/kien_truc/hang_rao_truong/hang_rao_truong.gd"
    cong_rel = "models/kien_truc/cong_truong_chinh/cong_truong_chinh.gd"
    vp_rel = "layers/vat_pham_nho/vat_pham_nho_truong.gd"

    tscn_txt = _read_text_safe(tscn_rel)
    recipe_txt = _read_text_safe(recipe_rel)
    u_txt = _read_text_safe(u_rel)
    phu_txt = _read_text_safe(phu_rel)
    xe_txt = _read_text_safe(xe_rel)
    xe_tscn_txt = _read_text_safe(xe_tscn_rel)
    sport_txt = _read_text_safe(sport_rel)
    san_gach_txt = _read_text_safe(san_gach_rel)
    bon_txt = _read_text_safe(bon_rel)
    rao_txt = _read_text_safe(rao_rel)
    cong_txt = _read_text_safe(cong_rel)

    pos_map = _parse_tscn_positions(tscn_txt)
    ext_by_path, tscn_nodes = _parse_tscn_nodes(tscn_txt)
    node_by_name: dict[str, dict[str, object]] = {str(n["name"]): n for n in tscn_nodes}

    # Bounds from recipe
    bounds = {"x_min": -54.0, "z_min": -30.0, "x_max": 54.0, "z_max": 26.0, "w": 108.0, "d": 56.0}
    bm = _RECIPE_BOUNDS_RE.search(recipe_txt)
    if bm:
        bx, bz, bw, bd = float(bm.group(1)), float(bm.group(2)), float(bm.group(3)), float(bm.group(4))
        bounds = {
            "x_min": round(bx, 3),
            "z_min": round(bz, 3),
            "x_max": round(bx + bw, 3),
            "z_max": round(bz + bd, 3),
            "w": round(bw, 3),
            "d": round(bd, 3),
        }

    blocks: list[dict[str, object]] = []

    # ------------------------------------------------------------------
    # 1. Extract _in_rect(...) sections 1 (paved) & 2 (road) from recipe.gd
    #    (Never scan section 3 natural red basalt soil/grass!)
    # ------------------------------------------------------------------
    paint_idx = recipe_txt.find("func paint(")
    paint_txt = recipe_txt[paint_idx:] if paint_idx >= 0 else recipe_txt

    sec1_start = paint_txt.find("# 1.")
    sec2_start = paint_txt.find("# 2.")
    sec3_start = paint_txt.find("# 3.")

    if sec1_start >= 0 and sec2_start > sec1_start:
        sec1_txt = paint_txt[sec1_start:sec2_start]
        paved_idx = 0
        for m in _IN_RECT_LINE_RE.finditer(sec1_txt):
            x0, z0, x1, z1 = float(m.group(1)), float(m.group(2)), float(m.group(3)), float(m.group(4))
            comment = (m.group(5) or "").strip()
            # Skip hidden base pads directly beneath buildings/sheds/sports slab
            if comment.lower().startswith("nền "):
                continue
            paved_idx += 1
            short_lbl = comment.split("kéo khít")[0].split("tới Z")[0].strip() if comment else f"Mảng sân lát #{paved_idx}"
            if len(short_lbl) > 42:
                short_lbl = short_lbl[:40].rstrip() + "…"
            blocks.append(
                _rect_to_block(
                    f"paved_{paved_idx}",
                    x0, z0, x1, z1,
                    y_base=0.0,
                    height=0.03,
                    floors=0,
                    category="paved",
                    color="#c2cbd4",
                    shape="box",
                    label=short_lbl,
                    source_path=recipe_rel,
                    group_id="grp_san_lat",
                )
            )

    if sec2_start >= 0 and sec3_start > sec2_start:
        sec2_txt = paint_txt[sec2_start:sec3_start]
        road_idx = 0
        for m in _IN_RECT_LINE_RE.finditer(sec2_txt):
            x0, z0, x1, z1 = float(m.group(1)), float(m.group(2)), float(m.group(3)), float(m.group(4))
            comment = (m.group(5) or "").strip()
            road_idx += 1
            short_lbl = comment.split("ngay sát")[0].strip() if comment else f"Đường nhựa #{road_idx}"
            blocks.append(
                _rect_to_block(
                    f"road_{road_idx}",
                    x0, z0, x1, z1,
                    y_base=0.0,
                    height=0.02,
                    floors=0,
                    category="road",
                    color="#64748b",
                    shape="box",
                    label=short_lbl,
                    source_path=recipe_rel,
                    group_id="grp_duong_nhua",
                )
            )

    # ------------------------------------------------------------------
    # 1B. Sân gạch đỏ cầu lông (SanGachDoCauLong)
    # ------------------------------------------------------------------
    sgx, sgy, sgz = pos_map.get("SanGachDoCauLong", (22.4, 0.0, 0.0))
    sg_nums = _parse_gd_numbers(san_gach_txt)
    sg_hw = sg_nums.get("FRONT_HALF_W", 12.2)
    sg_z1 = sg_nums.get("FRONT_Z1", 7.6)
    sg_z0 = -13.4
    blocks.append(
        _rect_to_block(
            "san_gach_do",
            sgx - sg_hw, sgz + sg_z0, sgx + sg_hw, sgz + sg_z1,
            y_base=sgy,
            height=0.05,
            floors=0,
            category="paved",
            color="#e8a590",
            shape="box",
            label="Sân gạch đỏ",
            source_path=san_gach_rel,
            group_id="grp_san_lat",
        )
    )

    # ------------------------------------------------------------------
    # 2. Tòa trung tâm chữ U (4 khối gắn chung group_id="grp_toa_chu_u")
    # ------------------------------------------------------------------
    ux, uy, uz = pos_map.get("ToaTrungTamChuU", (22.4, 0.0, -10.8))
    u_nums = _parse_gd_numbers(u_txt)
    u_x_out = u_nums.get("X_OUT", 16.4)
    u_x_in = u_nums.get("X_IN", 10.6)
    u_z_back = u_nums.get("Z_BACK", -9.4)
    u_z_in = u_nums.get("Z_IN", -2.6)
    u_z_front = u_nums.get("Z_FRONT", 9.4)
    u_porch_hw = u_nums.get("PORCH_HALF_W", 3.8)
    u_porch_fz = u_nums.get("PORCH_FRONT_Z", -0.4)
    u_floors = int(u_nums.get("floors", 3))
    u_height = 11.2  # 0.30 plinth + 3*2.80 + 0.20 plate + ~2.30 roof

    blocks.append(
        _rect_to_block(
            "toa_u_day_bac",
            ux - u_x_out, uz + u_z_back, ux + u_x_out, uz + u_z_in,
            y_base=uy,
            height=u_height,
            floors=u_floors,
            category="building",
            color="#d95b43",
            label="Dãy ngang Bắc (Chữ U)",
            source_path=u_rel,
            group_id="grp_toa_chu_u",
        )
    )
    blocks.append(
        _rect_to_block(
            "toa_u_canh_trai",
            ux - u_x_out, uz + u_z_in, ux - u_x_in, uz + u_z_front,
            y_base=uy,
            height=u_height,
            floors=u_floors,
            category="building",
            color="#d95b43",
            label="Cánh trái chữ U",
            source_path=u_rel,
            group_id="grp_toa_chu_u",
        )
    )
    blocks.append(
        _rect_to_block(
            "toa_u_canh_phai",
            ux + u_x_in, uz + u_z_in, ux + u_x_out, uz + u_z_front,
            y_base=uy,
            height=u_height,
            floors=u_floors,
            category="building",
            color="#d95b43",
            label="Cánh phải chữ U",
            source_path=u_rel,
            group_id="grp_toa_chu_u",
        )
    )
    blocks.append(
        _rect_to_block(
            "toa_u_sanh_chinh",
            ux - u_porch_hw, uz + u_z_in, ux + u_porch_hw, uz + u_porch_fz,
            y_base=uy,
            height=u_height,
            floors=u_floors,
            category="building",
            color="#d95b43",
            label="Sảnh chính chữ U",
            source_path=u_rel,
            group_id="grp_toa_chu_u",
        )
    )

    # ------------------------------------------------------------------
    # 3. Tòa phụ bên trái (3 lầu)
    # ------------------------------------------------------------------
    px, py, pz = pos_map.get("ToaPhuBenTrai", (-5.6, 0.0, -9.8))
    p_nums = _parse_gd_numbers(phu_txt)
    p_x0 = p_nums.get("X_WEST", -3.4)
    p_x1 = p_nums.get("X_CORR_EAST", 3.4)
    p_z0 = p_nums.get("Z_NORTH", -10.4)
    p_z1 = p_nums.get("Z_SOUTH", 10.4)
    p_floors = int(p_nums.get("floors", 3))
    blocks.append(
        _rect_to_block(
            "toa_phu_ben_trai",
            px + p_x0, pz + p_z0, px + p_x1, pz + p_z1,
            y_base=py,
            height=11.2,
            floors=p_floors,
            category="building",
            color="#d95b43",
            label="Tòa phụ bên trái (3 lầu)",
            source_path=phu_rel,
            group_id="",
        )
    )

    # ------------------------------------------------------------------
    # 4. Nhà xe mái che (kiểm tra include_north_branch trong .tscn / .gd)
    # ------------------------------------------------------------------
    nx, ny, nz = pos_map.get("NhaXeMaiChe", (17.85, 0.0, -12.6))
    x_nums = _parse_gd_numbers(xe_txt)
    x_west = x_nums.get("X_WEST", -27.45)
    x_ein = x_nums.get("X_EAST_IN", 23.35)
    x_eout = x_nums.get("X_EAST_OUT", 30.35)
    z_nout = x_nums.get("Z_NORTH_OUT", -12.00)
    z_nin = x_nums.get("Z_NORTH_IN", -9.20)
    z_enorth = x_nums.get("Z_EAST_NORTH", -5.90)
    z_esouth = x_nums.get("Z_EAST_SOUTH", 22.10)

    include_north = True
    xe_tscn_body = str((node_by_name.get("NhaXeMaiChe") or {}).get("body", ""))
    inc_m = re.search(r'include_north_branch\s*=\s*(true|false)', xe_tscn_body, re.IGNORECASE)
    if not inc_m:
        inc_m = re.search(r'include_north_branch\s*=\s*(true|false)', xe_tscn_txt, re.IGNORECASE)
    if not inc_m:
        inc_m = re.search(r'var\s+include_north_branch(?:\s*:\s*bool)?\s*=\s*(true|false)', xe_txt, re.IGNORECASE)
    if inc_m:
        include_north = inc_m.group(1).lower() == "true"

    if include_north:
        blocks.append(
            _rect_to_block(
                "nha_xe_bac",
                nx + x_west, nz + z_nout, nx + x_eout, nz + z_nin,
                y_base=ny,
                height=3.2,
                floors=1,
                category="shed",
                color="#b94a48",
                label="Nhà xe nhánh Bắc",
                source_path=xe_rel,
                group_id="grp_nha_xe",
            )
        )
    east_z0 = z_nin if include_north else z_enorth
    blocks.append(
        _rect_to_block(
            "nha_xe_dong",
            nx + x_ein, nz + east_z0, nx + x_eout, nz + z_esouth,
            y_base=ny,
            height=3.2,
            floors=1,
            category="shed",
            color="#b94a48",
            label="Nhà xe nhánh Đông",
            source_path=xe_rel,
            group_id="grp_nha_xe",
        )
    )

    # ------------------------------------------------------------------
    # 5. Sàn bê tông thể thao + 2 Sân xanh Tây + Tường chắn sân sau (grp_san_sau)
    # ------------------------------------------------------------------
    sx, sy, sz = pos_map.get("SanBeTongTheThao", (-32.2, 0.0, -5.25))
    s_nums = _parse_gd_numbers(sport_txt)
    s_w = s_nums.get("width", 21.6)
    s_d = s_nums.get("depth", 28.1)
    s_h = s_nums.get("height", 0.38)
    blocks.append(
        _make_block(
            "san_be_tong_the_thao",
            x=sx,
            z=sz,
            w=s_w,
            d=s_d,
            y_base=sy,
            height=s_h,
            floors=0,
            category="sports",
            color="#cbd5e1",
            label="Sàn bê tông thể thao",
            source_path=sport_rel,
            group_id="grp_san_sau",
        )
    )
    blocks.append(
        _rect_to_block(
            "san_xanh_tay_1",
            sx - 9.90, sz - 12.00, sx - 3.70, sz - 1.40,
            y_base=sy + s_h,
            height=0.04,
            floors=0,
            category="sports",
            color="#38bdf8",
            label="Sân xanh Tây #1",
            source_path=sport_rel,
            group_id="grp_san_sau",
        )
    )
    blocks.append(
        _rect_to_block(
            "san_xanh_tay_2",
            sx - 9.90, sz + 1.40, sx - 3.70, sz + 12.00,
            y_base=sy + s_h,
            height=0.04,
            floors=0,
            category="sports",
            color="#38bdf8",
            label="Sân xanh Tây #2",
            source_path=sport_rel,
            group_id="grp_san_sau",
        )
    )
    blocks.append(
        _rect_to_block(
            "tuong_chan_san_sau",
            sx - 3.20, sz - 13.15, sx + 6.80, sz - 12.80,
            y_base=sy + s_h,
            height=2.8,
            floors=0,
            category="fence",
            color="#64748b",
            label="Tường chắn sân sau",
            source_path=sport_rel,
            group_id="grp_san_sau",
        )
    )

    # ------------------------------------------------------------------
    # 6. Cụm Bồn hoa tròn + 2 Bồn cỏ ôm sát vòng tròn + 4 Đảo/Bồn cỏ sân trước
    # ------------------------------------------------------------------
    bx, by, bz = pos_map.get("BonHoaTron", (22.4, 0.0, 10.8))
    b_nums = _parse_gd_numbers(bon_txt)
    round_r = b_nums.get("ROUND_R_OUTER", 2.0)
    bed_inner_x = b_nums.get("BED_INNER_X", 2.25)
    bed_outer_x = b_nums.get("BED_OUTER_X", 8.80)
    bed_z0 = b_nums.get("BED_Z0", -2.20)
    bed_z1 = b_nums.get("BED_Z1", 2.20)
    blocks.append(
        _make_block(
            "bon_hoa_tron",
            x=bx,
            z=bz,
            w=round_r * 2.0,
            d=round_r * 2.0,
            y_base=by,
            height=0.45,
            floors=0,
            category="garden",
            color="#4eb86b",
            shape="cylinder",
            label="Bồn hoa tròn trung tâm",
            source_path=bon_rel,
            group_id="grp_bon_hoa",
        )
    )
    blocks.append(
        _rect_to_block(
            "bon_co_trai",
            bx - bed_outer_x, bz + bed_z0, bx - bed_inner_x, bz + bed_z1,
            y_base=by,
            height=0.37,
            floors=0,
            category="garden",
            color="#4eb86b",
            label="Bồn cỏ đối xứng (Trái)",
            source_path=bon_rel,
            group_id="grp_bon_hoa",
        )
    )
    blocks.append(
        _rect_to_block(
            "bon_co_phai",
            bx + bed_inner_x, bz + bed_z0, bx + bed_outer_x, bz + bed_z1,
            y_base=by,
            height=0.37,
            floors=0,
            category="garden",
            color="#4eb86b",
            label="Bồn cỏ đối xứng (Phải)",
            source_path=bon_rel,
            group_id="grp_bon_hoa",
        )
    )

    dao_co_ext_id = ext_by_path.get("res://models/san_bai/dao_co_san_truoc/dao_co_san_truoc.tscn", "")
    for n in tscn_nodes:
        if dao_co_ext_id and n["instance_id"] != dao_co_ext_id:
            continue
        if not dao_co_ext_id and "dao_co" not in str(n["name"]).lower() and "bon_co_dau_hoi" not in _camel_to_snake(str(n["name"])):
            continue
        n_name = str(n["name"])
        dx, dy, dz = n["pos"]  # type: ignore[misc]
        body = str(n["body"])
        vm = re.search(r'variant\s*=\s*"([^"]+)"', body)
        variant = vm.group(1) if vm else "left_pentagon"
        cwm = re.search(r'custom_width\s*=\s*([-+0-9.eE]+)', body)
        custom_w = float(cwm.group(1)) if cwm else 0.0

        if variant == "right_trapezoid":
            dw, dd, dshape, dlabel = 7.2, 5.8, "trapezoid", "Đảo cỏ phải (thang)"
        elif variant == "gable_bed":
            dw = custom_w if custom_w > 0.5 else 4.1
            dd, dshape, dlabel = 2.2, "box", "Bồn cỏ đầu hồi"
        else:
            dw, dd, dshape, dlabel = 8.4, 7.6, "pentagon", "Đảo cỏ ngũ giác"

        blocks.append(
            _make_block(
                _camel_to_snake(n_name),
                x=dx,
                z=dz,
                w=dw,
                d=dd,
                y_base=dy,
                height=0.18,
                floors=0,
                category="garden",
                color="#4eb86b",
                shape=dshape,
                label=dlabel,
                source_path=dao_co_rel,
                group_id="grp_bon_hoa",
            )
        )

    # ------------------------------------------------------------------
    # 7. Hàng rào chu vi (hollow=true) + Cổng chính + Nhà bảo vệ A + Nhà phụ
    # ------------------------------------------------------------------
    fx, fy, fz = pos_map.get("HangRaoTruong", (0.0, 0.0, 0.0))
    r_nums = _parse_gd_numbers(rao_txt)
    r_xmin = r_nums.get("x_min", -50.0) + fx
    r_xmax = r_nums.get("x_max", 49.0) + fx
    r_zmin = r_nums.get("z_min", -25.0) + fz
    r_zmax = r_nums.get("z_max", 17.6) + fz
    r_h = r_nums.get("FENCE_TIP", 2.0)
    blocks.append(
        _rect_to_block(
            "hang_rao_chu_vi",
            r_xmin, r_zmin, r_xmax, r_zmax,
            y_base=fy,
            height=r_h,
            floors=0,
            category="fence",
            color="#64748b",
            label="Hàng rào chu vi trường",
            source_path=rao_rel,
            group_id="",
            hollow=True,
        )
    )

    cx, cy, cz = pos_map.get("CongTruongChinh", (22.4, 0.0, 17.6))
    c_nums = _parse_gd_numbers(cong_txt, include_locals=True)
    p_cx = c_nums.get("PILLAR_CX", 3.45)
    p_half = c_nums.get("PILLAR_HALF", 0.35)
    gate_w = (p_cx + p_half) * 2.0
    blocks.append(
        _make_block(
            "cong_chinh",
            x=cx,
            z=cz,
            w=gate_w,
            d=1.1,
            y_base=cy,
            height=6.1,
            floors=0,
            category="fence",
            color="#64748b",
            label="Cổng trường chính",
            source_path=cong_rel,
            group_id="grp_cong_truong",
        )
    )

    guard_x0 = c_nums.get("GUARD_X0", -8.20)
    guard_x1 = c_nums.get("GUARD_X1", -4.60)
    annex_x0 = c_nums.get("ANNEX_X0", -11.80)
    annex_x1 = c_nums.get("ANNEX_X1", -8.20)
    blocks.append(
        _rect_to_block(
            "nha_bao_ve_chu_a",
            cx + guard_x0, cz - 2.20, cx + guard_x1, cz + 0.10,
            y_base=cy,
            height=3.5,
            floors=1,
            category="building",
            color="#d95b43",
            label="Nhà bảo vệ chữ A",
            source_path=cong_rel,
            group_id="grp_cong_truong",
        )
    )
    blocks.append(
        _rect_to_block(
            "nha_phu_bao_ve",
            cx + annex_x0, cz - 2.20, cx + annex_x1, cz + 0.10,
            y_base=cy,
            height=2.66,
            floors=1,
            category="building",
            color="#d95b43",
            label="Nhà phụ bảo vệ (1 tầng)",
            source_path=cong_rel,
            group_id="grp_cong_truong",
        )
    )

    # ------------------------------------------------------------------
    # 8. Lớp Item nhỏ nổi bật (VatPhamNho)
    # ------------------------------------------------------------------
    blocks.append(
        _make_block(
            "may_ban_nuoc",
            x=38.0,
            z=-0.9,
            w=1.15,
            d=0.85,
            y_base=0.0,
            height=2.05,
            floors=0,
            category="prop",
            color="#2563eb",
            label="Máy bán nước",
            source_path=vp_rel,
            group_id="grp_vat_pham_nho",
            layer="items",
        )
    )
    blocks.append(
        _make_block(
            "tram_dien_ang_ten",
            x=-15.5,
            z=-22.2,
            w=3.4,
            d=2.6,
            y_base=0.0,
            height=16.0,
            floors=0,
            category="prop",
            color="#0d9488",
            label="Trạm điện & Ăng-ten",
            source_path=vp_rel,
            group_id="grp_vat_pham_nho",
            layer="items",
        )
    )

    return {
        "bounds": bounds,
        "blocks": blocks,
        "sources": [
            tscn_rel, recipe_rel, u_rel, phu_rel, xe_rel, xe_tscn_rel,
            sport_rel, san_gach_rel, dao_co_rel, bon_rel, rao_rel, cong_rel, vp_rel,
        ],
    }


def _block_aabb(blk: dict[str, object]) -> tuple[float, float, float, float]:
    """Compute world-space XZ AABB `(x0, z0, x1, z1)` accounting for `rot_deg`."""
    cx = float(blk.get("x", 0.0))
    cz = float(blk.get("z", 0.0))
    w = float(blk.get("w", 1.0))
    d = float(blk.get("d", 1.0))
    rad = math.radians(float(blk.get("rot_deg", 0.0)))
    c = abs(math.cos(rad))
    s = abs(math.sin(rad))
    hw = 0.5 * (w * c + d * s)
    hd = 0.5 * (w * s + d * c)
    return (cx - hw, cz - hd, cx + hw, cz + hd)


def _normalize_scope_zones(raw_zones: object) -> list[dict[str, object]]:
    out: list[dict[str, object]] = []
    if not isinstance(raw_zones, list):
        return out
    for idx, rz in enumerate(raw_zones, start=1):
        if not isinstance(rz, dict):
            continue
        if "x0" in rz and "x1" in rz and "z0" in rz and "z1" in rz:
            x0, x1 = float(rz["x0"]), float(rz["x1"])
            z0, z1 = float(rz["z0"]), float(rz["z1"])
        else:
            cx = float(rz.get("x", 0.0))
            cz = float(rz.get("z", 0.0))
            w = float(rz.get("w", 4.0))
            d = float(rz.get("d", 4.0))
            x0, x1 = cx - w * 0.5, cx + w * 0.5
            z0, z1 = cz - d * 0.5, cz + d * 0.5
        xa, xb = min(x0, x1), max(x0, x1)
        za, zb = min(z0, z1), max(z0, z1)
        out.append({
            "id": str(rz.get("id") or f"zone_{idx}"),
            "name": str(rz.get("name") or f"Vùng chỉ định #{idx}"),
            "x0": round(xa, 3),
            "z0": round(za, 3),
            "x1": round(xb, 3),
            "z1": round(zb, 3),
            "w": round(xb - xa, 3),
            "d": round(zb - za, 3),
            "note": str(rz.get("note") or "").strip(),
        })
    return out


def _aabb_intersects_any_zone(aabb: tuple[float, float, float, float], zones: list[dict[str, object]]) -> list[str]:
    if not zones:
        return ["ALL"]
    x0, z0, x1, z1 = aabb
    matched: list[str] = []
    eps = 0.01
    for z in zones:
        zx0, zz0, zx1, zz1 = float(z["x0"]), float(z["z0"]), float(z["x1"]), float(z["z1"])
        if x1 >= zx0 - eps and x0 <= zx1 + eps and z1 >= zz0 - eps and z0 <= zz1 + eps:
            matched.append(str(z["id"]))
    return matched


def compute_blueprint_diff(
    blocks: list[dict[str, object]],
    baseline_blocks: list[dict[str, object]],
    scope_zones: list[dict[str, object]],
) -> dict[str, object]:
    """Compare edited `blocks` against `baseline_blocks` and tag `in_scope` vs `scope_zones`."""
    base_by_id: dict[str, dict[str, object]] = {str(b["id"]): b for b in baseline_blocks if isinstance(b, dict) and b.get("id")}
    cur_by_id: dict[str, dict[str, object]] = {str(b["id"]): b for b in blocks if isinstance(b, dict) and b.get("id")}

    num_fields = ("x", "z", "w", "d", "y_base", "height", "rot_deg")
    exact_fields = ("floors", "category", "shape", "label", "group_id", "hollow")

    modified: list[dict[str, object]] = []
    added: list[dict[str, object]] = []
    deleted: list[dict[str, object]] = []
    grouped: list[dict[str, object]] = []

    for bid, cur in cur_by_id.items():
        cur_aabb = _block_aabb(cur)
        cur_zones = _aabb_intersects_any_zone(cur_aabb, scope_zones)

        if bid not in base_by_id:
            in_scope = len(cur_zones) > 0
            item = {
                "id": bid,
                "label": cur.get("label", bid),
                "category": cur.get("category", "building"),
                "after": cur,
                "in_scope": in_scope,
                "matched_zones": cur_zones,
                "merged_from": cur.get("merged_from"),
            }
            added.append(item)
            if cur.get("merged_from"):
                grouped.append({
                    "action": "merge",
                    "id": bid,
                    "label": cur.get("label", bid),
                    "merged_from": cur.get("merged_from"),
                    "in_scope": in_scope,
                })
            continue

        base = base_by_id[bid]
        base_aabb = _block_aabb(base)
        base_zones = _aabb_intersects_any_zone(base_aabb, scope_zones)
        matched_zones = sorted(set(cur_zones) | set(base_zones))
        in_scope = len(matched_zones) > 0

        changed_fields: list[str] = []
        for nf in num_fields:
            if abs(float(cur.get(nf, 0.0)) - float(base.get(nf, 0.0))) > 0.005:
                changed_fields.append(nf)
        for ef in exact_fields:
            if cur.get(ef) != base.get(ef):
                changed_fields.append(ef)
        cur_note = str(cur.get("note") or "").strip()
        if cur_note:
            changed_fields.append("note")

        if "group_id" in changed_fields:
            grouped.append({
                "action": "regroup" if cur.get("group_id") else "ungroup",
                "id": bid,
                "label": cur.get("label", bid),
                "from_group": base.get("group_id", ""),
                "to_group": cur.get("group_id", ""),
                "in_scope": in_scope,
            })

        if changed_fields:
            modified.append({
                "id": bid,
                "label": cur.get("label", bid),
                "category": cur.get("category", "building"),
                "source_path": cur.get("source_path", base.get("source_path", "")),
                "changed_fields": changed_fields,
                "before": base,
                "after": cur,
                "note": cur_note,
                "in_scope": in_scope,
                "matched_zones": matched_zones,
            })

    for bid, base in base_by_id.items():
        if bid not in cur_by_id:
            base_zones = _aabb_intersects_any_zone(_block_aabb(base), scope_zones)
            deleted.append({
                "id": bid,
                "label": base.get("label", bid),
                "category": base.get("category", "building"),
                "source_path": base.get("source_path", ""),
                "before": base,
                "in_scope": len(base_zones) > 0,
                "matched_zones": base_zones,
            })

    in_scope_count = (
        sum(1 for x in modified if x["in_scope"])
        + sum(1 for x in added if x["in_scope"])
        + sum(1 for x in deleted if x["in_scope"])
    )
    out_scope_count = (len(modified) + len(added) + len(deleted)) - in_scope_count

    return {
        "modified": modified,
        "added": added,
        "deleted": deleted,
        "grouped": grouped,
        "stats": {
            "total_blocks": len(blocks),
            "baseline_blocks": len(baseline_blocks),
            "modified": len(modified),
            "added": len(added),
            "deleted": len(deleted),
            "grouped": len(grouped),
            "scope_zones": len(scope_zones),
            "in_scope_changes": in_scope_count,
            "out_of_scope_changes": out_scope_count,
        },
    }


def build_export_markdown_and_prompt(
    payload: dict[str, object],
    diff_info: dict[str, object],
    scope_zones: list[dict[str, object]],
    ts_str: str,
) -> tuple[str, str]:
    global_note = str(payload.get("global_note") or "").strip()
    lock_outside = bool(payload.get("lock_outside_zones", True))
    stats: dict[str, object] = diff_info["stats"]  # type: ignore[assignment]
    modified: list[dict[str, object]] = diff_info["modified"]  # type: ignore[assignment]
    added: list[dict[str, object]] = diff_info["added"]  # type: ignore[assignment]
    deleted: list[dict[str, object]] = diff_info["deleted"]  # type: ignore[assignment]
    grouped: list[dict[str, object]] = diff_info["grouped"]  # type: ignore[assignment]

    lines: list[str] = [
        "# YÊU CẦU CHỈNH SỬA THEO VÙNG CHỈ ĐỊNH — TRƯỜNG CAO NGUYÊN",
        "",
        f"- **Thời gian xuất:** `{ts_str}`",
        f"- **Khóa ngoài vùng chỉ định (`lock_outside_zones`):** `{'BẬT' if lock_outside else 'TẮT'}`",
        f"- **Thống kê:** `{stats['in_scope_changes']}` thay đổi trong vùng · `{stats['modified']}` sửa · `{stats['added']}` thêm mới · `{stats['deleted']}` xóa · `{stats['scope_zones']}` vùng chỉ định",
        "",
        "> **CẢNH BÁO CỨNG — QUY TẮC VÙNG CHỈ ĐỊNH:** **CHỈ SỬA TRONG VÙNG CHỈ ĐỊNH NÀY.** Tuyệt đối cấm tự ý xê dịch, đổi kích thước, đổi cao độ, đổi màu hoặc sửa bất kỳ công trình, lớp cảnh hay địa hình nào nằm ngoài phạm vi chỉ định.",
        "",
    ]

    if global_note:
        lines.extend([
            "## Ghi chú tổng thể từ người dùng",
            f"{global_note}",
            "",
        ])

    lines.append("## 1. Danh sách Vùng Chỉ Định Sửa (Scope Zones)")
    if scope_zones:
        for z in scope_zones:
            note_txt = f" — *Lời dặn:* {z['note']}" if z["note"] else ""
            lines.append(
                f"- **{z['name']}** (`{z['id']}`): `X=[{z['x0']} .. {z['x1']}]`, `Z=[{z['z0']} .. {z['z1']}]` (`W×D = {z['w']} × {z['d']} u`){note_txt}"
            )
    else:
        lines.append("- *(Chưa khoanh vùng riêng — áp dụng trên toàn bộ danh sách mục đã chỉnh sửa bên dưới.)*")
    lines.append("")

    def _fmt_dims(b: dict[str, object]) -> str:
        return (
            f"X={b.get('x')}, Z={b.get('z')} · "
            f"W×D={b.get('w')}×{b.get('d')} · "
            f"Y={b.get('y_base')} · H={b.get('height')} · Tầng={b.get('floors')}"
            + (f" · Nhóm={b.get('group_id')}" if b.get("group_id") else "")
        )

    in_mod = [m for m in modified if m["in_scope"]]
    in_add = [a for a in added if a["in_scope"]]
    in_del = [d for d in deleted if d["in_scope"]]

    lines.append("## 2. Bảng Thay Đổi Chi Tiết Trong Vùng Chỉ Định (`in_scope = true`)")
    if not (in_mod or in_add or in_del):
        lines.append("- *(Không có thay đổi hình học nào so với bản đĩa gốc trong vùng chỉ định.)*")
    else:
        if in_mod:
            lines.extend([
                "",
                "### Khối điều chỉnh (`modified`)",
                "| Khối (`id`) | Trường đổi | Trước (Map gốc) | Sau (Yêu cầu mới) | Ghi chú |",
                "| :--- | :--- | :--- | :--- | :--- |",
            ])
            for m in in_mod:
                b0 = m["before"]
                b1 = m["after"]
                f_str = ", ".join(m["changed_fields"])  # type: ignore[arg-type]
                note_cell = str(m.get("note") or "—").replace("|", "\\|").replace("\n", " ")
                lines.append(
                    f"| **{m['label']}** (`{m['id']}`) | `{f_str}` | `{_fmt_dims(b0)}` | `{_fmt_dims(b1)}` | {note_cell} |"
                )
        if in_add:
            lines.extend(["", "### Khối thêm mới / hợp nhất (`added`)"])
            for a in in_add:
                b1 = a["after"]
                merged = f" (hợp nhất từ `{', '.join(a['merged_from'])}`)" if a.get("merged_from") else ""
                note_s = f" — Ghi chú: {b1.get('note')}" if b1.get("note") else ""
                lines.append(f"- **+ {a['label']}** (`{a['id']}`, `{a['category']}`){merged}: `{_fmt_dims(b1)}`{note_s}")
        if in_del:
            lines.extend(["", "### Khối đã xóa / tách thay thế (`deleted`)"])
            for d in in_del:
                lines.append(f"- **- {d['label']}** (`{d['id']}`, `{d['category']}`): trước là `{_fmt_dims(d['before'])}`")

    if grouped:
        lines.extend(["", "## 3. Thay đổi Nhóm / Gộp Khối"])
        for g in grouped:
            if g["action"] == "merge":
                lines.append(f"- Hợp nhất `{g.get('merged_from')}` → **{g['label']}** (`{g['id']}`)")
            else:
                lines.append(f"- `{g['id']}` ({g['label']}): `{g.get('from_group') or '(độc lập)'}` → `{g.get('to_group') or '(độc lập)'}`")

    out_mod = [m for m in modified if not m["in_scope"]]
    out_add = [a for a in added if not a["in_scope"]]
    out_del = [d for d in deleted if not d["in_scope"]]
    if out_mod or out_add or out_del:
        lines.extend([
            "",
            "## 4. Thay đổi ngoài vùng chỉ định (`in_scope = false` — BỎ QUA nếu khóa ngoài vùng)",
        ])
        for m in out_mod:
            lines.append(f"- *(Ngoài vùng)* `{m['id']}` ({m['label']}): `{', '.join(m['changed_fields'])}`")
        for a in out_add:
            lines.append(f"- *(Ngoài vùng)* + `{a['id']}` ({a['label']})")
        for d in out_del:
            lines.append(f"- *(Ngoài vùng)* - `{d['id']}` ({d['label']})")

    md_text = "\n".join(lines) + "\n"

    zone_desc = ", ".join(
        f"{z['name']} [X:{z['x0']}..{z['x1']}, Z:{z['z0']}..{z['z1']}]"
        for z in scope_zones
    ) if scope_zones else "các mục đã đánh dấu"
    prompt_snippet = (
        "Hãy cập nhật Map Trường Cao Nguyên theo đúng file "
        "`d:\\cao nguyen\\inspector\\edit_requests\\latest_request.json` và `latest_request.md`. "
        f"CHỈ SỬA TRONG VÙNG CHỈ ĐỊNH ({zone_desc}) gồm {stats['in_scope_changes']} mục thay đổi; "
        "tuyệt đối không xê dịch hoặc sửa các công trình ngoài vùng chỉ định."
    )
    if global_note:
        prompt_snippet += f" Yêu cầu thêm: {global_note}"

    return md_text, prompt_snippet


def handle_blueprint_get(source_mode: str) -> dict[str, object]:
    live_data = extract_live_blueprint()
    baseline_blocks = live_data["blocks"]
    bounds = live_data["bounds"]

    ws_file = EDIT_REQUESTS_DIR / "blueprint_workspace.json"
    latest_json_file = EDIT_REQUESTS_DIR / "latest_request.json"

    workspace_data: dict[str, object] | None = None
    if source_mode != "live" and ws_file.is_file():
        try:
            loaded = json.loads(ws_file.read_text(encoding="utf-8"))
            if isinstance(loaded, dict) and isinstance(loaded.get("blocks"), list):
                workspace_data = loaded
        except (OSError, json.JSONDecodeError):
            workspace_data = None

    latest_export: dict[str, object] | None = None
    if latest_json_file.is_file():
        try:
            le = json.loads(latest_json_file.read_text(encoding="utf-8"))
            if isinstance(le, dict):
                latest_export = {
                    "exported_at": le.get("exported_at"),
                    "stats": le.get("stats"),
                    "prompt_snippet": le.get("prompt_snippet"),
                }
        except (OSError, json.JSONDecodeError):
            latest_export = None

    active_blocks = workspace_data["blocks"] if workspace_data is not None else baseline_blocks
    return {
        "ok": True,
        "disk_root": DISPLAY_ROOT,
        "bounds": bounds,
        "sources": live_data["sources"],
        "baseline_blocks": baseline_blocks,
        "blocks": active_blocks,
        "workspace": workspace_data,
        "latest_export": latest_export,
    }


def handle_blueprint_write(payload: dict[str, object], do_export: bool) -> dict[str, object]:
    EDIT_REQUESTS_DIR.mkdir(parents=True, exist_ok=True)
    live_data = extract_live_blueprint()
    baseline_blocks: list[dict[str, object]] = live_data["blocks"]  # type: ignore[assignment]

    raw_blocks = payload.get("blocks")
    blocks: list[dict[str, object]] = [b for b in raw_blocks if isinstance(b, dict)] if isinstance(raw_blocks, list) else baseline_blocks
    groups = payload.get("groups") if isinstance(payload.get("groups"), (list, dict)) else []
    scope_zones = _normalize_scope_zones(payload.get("scope_zones"))
    global_note = str(payload.get("global_note") or "").strip()
    lock_outside = bool(payload.get("lock_outside_zones", True))

    diff_info = compute_blueprint_diff(blocks, baseline_blocks, scope_zones)
    now_dt = datetime.now()
    ts_iso = now_dt.isoformat(timespec="seconds")
    ts_slug = now_dt.strftime("%Y%m%d_%H%M%S")

    ws_payload = {
        "saved_at": ts_iso,
        "bounds": live_data["bounds"],
        "blocks": blocks,
        "groups": groups,
        "scope_zones": scope_zones,
        "global_note": global_note,
        "lock_outside_zones": lock_outside,
    }
    ws_path = EDIT_REQUESTS_DIR / "blueprint_workspace.json"
    ws_path.write_text(json.dumps(ws_payload, ensure_ascii=False, indent=2), encoding="utf-8")

    md_text, prompt_snippet = build_export_markdown_and_prompt(ws_payload, diff_info, scope_zones, ts_iso)

    result: dict[str, object] = {
        "ok": True,
        "saved_workspace_path": format_win_path(ws_path),
        "saved_json_path": format_win_path(ws_path),
        "saved_md_path": None,
        "summary_markdown": md_text,
        "prompt_snippet": prompt_snippet,
        "stats": diff_info["stats"],
    }

    if do_export:
        latest_json_path = EDIT_REQUESTS_DIR / "latest_request.json"
        latest_md_path = EDIT_REQUESTS_DIR / "latest_request.md"
        history_dir = EDIT_REQUESTS_DIR / "history"
        history_dir.mkdir(parents=True, exist_ok=True)
        hist_json_path = history_dir / f"request_{ts_slug}.json"
        hist_md_path = history_dir / f"request_{ts_slug}.md"

        export_doc = {
            "exported_at": ts_iso,
            "project": "Trường THPT Thực Hành Cao Nguyên",
            "rule": "CHỈ SỬA TRONG VÙNG CHỈ ĐỊNH (scope_zones). Cấm tự ý sửa/xê dịch ngoài vùng.",
            "lock_outside_zones": lock_outside,
            "global_note": global_note,
            "bounds": live_data["bounds"],
            "scope_zones": scope_zones,
            "stats": diff_info["stats"],
            "changes": {
                "modified": diff_info["modified"],
                "added": diff_info["added"],
                "deleted": diff_info["deleted"],
                "grouped": diff_info["grouped"],
            },
            "groups": groups,
            "blocks": blocks,
            "prompt_snippet": prompt_snippet,
        }
        export_json_str = json.dumps(export_doc, ensure_ascii=False, indent=2)
        latest_json_path.write_text(export_json_str, encoding="utf-8")
        latest_md_path.write_text(md_text, encoding="utf-8")
        hist_json_path.write_text(export_json_str, encoding="utf-8")
        hist_md_path.write_text(md_text, encoding="utf-8")

        result["saved_json_path"] = format_win_path(latest_json_path)
        result["saved_md_path"] = format_win_path(latest_md_path)
        result["history_json_path"] = format_win_path(hist_json_path)
        result["history_md_path"] = format_win_path(hist_md_path)

    return result


def _get_cached_engine_gzip(eng_file: Path) -> bytes:
    """Return gzip-compressed bytes for a static `web_engine/` file, cached in RAM by `(abs_path, mtime_ns, size)`."""
    st = eng_file.stat()
    cache_key = str(eng_file.resolve())
    mtime_ns = st.st_mtime_ns
    raw_size = st.st_size

    with _ENGINE_GZIP_LOCK:
        cached = _ENGINE_GZIP_CACHE.get(cache_key)
        if cached is not None and cached[0] == mtime_ns and cached[1] == raw_size:
            return cached[2]

    raw_bytes = eng_file.read_bytes()
    compressed = gzip.compress(raw_bytes, compresslevel=6)
    del raw_bytes
    gc.collect()

    with _ENGINE_GZIP_LOCK:
        _ENGINE_GZIP_CACHE[cache_key] = (mtime_ns, raw_size, compressed)
    return compressed


class InspectorRequestHandler(BaseHTTPRequestHandler):
    """HTTP handler serving live disk catalog, bundles, raw files, Web UI, and Godot WebGL2 shell."""

    server_version = "CaoNguyenInspector/1.1"

    def log_message(self, fmt: str, *args: object) -> None:
        # Keep console logs clean; skip noisy polling logs unless non-200
        if len(args) >= 2 and str(args[1]) == "200" and (
            str(args[0]).startswith("GET /api/catalog") or str(args[0]).startswith("GET /api/tunnel")
        ):
            return
        sys.stderr.write(f"[Inspector] {self.address_string()} - {fmt % args}\n")

    def _client_accepts_gzip(self) -> bool:
        ae = self.headers.get("Accept-Encoding", "")
        if not ae:
            return False
        for token in ae.split(","):
            parts = [p.strip().lower() for p in token.split(";")]
            if parts and parts[0] in ("gzip", "x-gzip"):
                for param in parts[1:]:
                    if param.startswith("q="):
                        try:
                            if float(param[2:]) <= 0.0:
                                return False
                        except ValueError:
                            pass
                return True
        return False

    def _send_common_headers(self, content_type: str, content_length: int, is_gzip: bool = False) -> None:
        self.send_header("Content-Type", content_type)
        if is_gzip:
            self.send_header("Content-Encoding", "gzip")
        self.send_header("Vary", "Accept-Encoding")
        self.send_header("Content-Length", str(content_length))
        self.send_header("Cache-Control", "no-store, no-cache, must-revalidate, max-age=0")
        self.send_header("Pragma", "no-cache")
        self.send_header("Expires", "0")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, HEAD, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")

    def _send_bytes(
        self,
        status: int,
        body: bytes,
        content_type: str,
        head_only: bool = False,
        allow_gzip: bool = True,
    ) -> None:
        use_gzip = allow_gzip and len(body) >= 256 and self._client_accepts_gzip()
        payload = gzip.compress(body, compresslevel=6) if use_gzip else body
        self.send_response(status)
        self._send_common_headers(content_type, len(payload), is_gzip=use_gzip)
        self.end_headers()
        if not head_only:
            self.wfile.write(payload)

    def _send_json(self, status: int, payload: dict[str, object], head_only: bool = False) -> None:
        encoded = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self._send_bytes(status, encoded, "application/json; charset=utf-8", head_only=head_only, allow_gzip=True)

    def _serve_disk_file(self, file_path: Path, head_only: bool = False) -> None:
        """Read directly from disk on EVERY request (Zero-Cache for project content & UI)."""
        try:
            data = file_path.read_bytes()
        except OSError as exc:
            self._send_json(HTTPStatus.INTERNAL_SERVER_ERROR, {"ok": False, "error": str(exc)}, head_only=head_only)
            return
        can_gzip = file_path.suffix.lower() in GZIP_ELIGIBLE_SUFFIXES
        self._send_bytes(
            HTTPStatus.OK,
            data,
            guess_mime_type(file_path),
            head_only=head_only,
            allow_gzip=can_gzip,
        )

    def _serve_engine_file(self, eng_file: Path, head_only: bool = False) -> None:
        """Serve `inspector/web_engine/*` with mtime-keyed RAM gzip cache for blazing-fast 4G loads."""
        suffix = eng_file.suffix.lower()
        content_type = guess_mime_type(eng_file)
        if suffix in GZIP_ELIGIBLE_SUFFIXES and self._client_accepts_gzip():
            try:
                gz_data = _get_cached_engine_gzip(eng_file)
            except OSError as exc:
                self._send_json(HTTPStatus.INTERNAL_SERVER_ERROR, {"ok": False, "error": str(exc)}, head_only=head_only)
                return
            self.send_response(HTTPStatus.OK)
            self._send_common_headers(content_type, len(gz_data), is_gzip=True)
            self.end_headers()
            if not head_only:
                self.wfile.write(gz_data)
            return

        self._serve_disk_file(eng_file, head_only=head_only)

    def do_OPTIONS(self) -> None:
        self.send_response(HTTPStatus.NO_CONTENT)
        self._send_common_headers("text/plain; charset=utf-8", 0)
        self.end_headers()

    def do_HEAD(self) -> None:
        self._handle_request(head_only=True)

    def do_GET(self) -> None:
        self._handle_request(head_only=False)

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        route = unquote(parsed.path)

        if route == "/api/tunnel/start":
            try:
                raw_len = int(self.headers.get("Content-Length", "0") or "0")
            except ValueError:
                self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "Invalid Content-Length header."})
                return

            if raw_len < 0 or raw_len > 1024 * 1024:
                self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "Request body exceeds 1 MB limit."})
                return

            payload: dict[str, object] = {}
            if raw_len > 0:
                body_bytes = self.rfile.read(raw_len)
                try:
                    decoded = json.loads(body_bytes.decode("utf-8"))
                except (UnicodeDecodeError, json.JSONDecodeError) as exc:
                    self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": f"Invalid JSON body: {exc}"})
                    return
                if not isinstance(decoded, dict):
                    self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "JSON payload must be an object."})
                    return
                payload = decoded

            restart_val = bool(payload.get("restart", False))
            raw_retries = payload.get("max_retries", 2)
            try:
                max_retries_val = int(raw_retries) if raw_retries is not None else 2
            except (TypeError, ValueError):
                max_retries_val = 2

            port = int(self.server.server_address[1])
            info = start_managed_tunnel(port, restart=restart_val, max_retries=max_retries_val)
            self._send_json(HTTPStatus.OK, info)
            return

        if route not in ("/api/blueprint/save", "/api/blueprint/export"):
            self._send_json(HTTPStatus.NOT_FOUND, {"ok": False, "error": f"Unknown POST route: {route}"})
            return

        try:
            raw_len = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "Invalid Content-Length header."})
            return

        if raw_len <= 0 or raw_len > 10 * 1024 * 1024:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "Request body empty or exceeds 10 MB limit."})
            return

        body_bytes = self.rfile.read(raw_len)
        try:
            payload = json.loads(body_bytes.decode("utf-8"))
        except (UnicodeDecodeError, json.JSONDecodeError) as exc:
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": f"Invalid JSON body: {exc}"})
            return

        if not isinstance(payload, dict):
            self._send_json(HTTPStatus.BAD_REQUEST, {"ok": False, "error": "JSON payload must be an object."})
            return

        do_export = route == "/api/blueprint/export"
        try:
            res = handle_blueprint_write(payload, do_export=do_export)
            self._send_json(HTTPStatus.OK, res)
        except Exception as exc:
            self._send_json(HTTPStatus.INTERNAL_SERVER_ERROR, {"ok": False, "error": f"Blueprint write failed: {exc}"})

    def _handle_request(self, head_only: bool) -> None:
        parsed = urlparse(self.path)
        route = unquote(parsed.path)
        query = parse_qs(parsed.query, keep_blank_values=True)

        # 1. Health check endpoint
        if route == "/api/health":
            engine_wasm = WEB_ENGINE_DIR / "engine.wasm"
            engine_html = WEB_ENGINE_DIR / "engine.html"
            self._send_json(
                HTTPStatus.OK,
                {
                    "ok": True,
                    "root": DISPLAY_ROOT,
                    "engine_ready": engine_wasm.is_file(),
                    "engine_html_exists": engine_html.is_file(),
                },
                head_only=head_only,
            )
            return

        # 1b. Mobile / Public Tunnel & LAN URLs endpoint
        if route == "/api/tunnel":
            port = int(self.server.server_address[1])
            self._send_json(HTTPStatus.OK, read_tunnel_info(port), head_only=head_only)
            return

        # 1c. Live Blueprint 2.5D/3D extractor endpoint (`?source=live|workspace`)
        if route == "/api/blueprint":
            source_mode = (query.get("source") or ["workspace"])[0].strip().lower()
            try:
                bp_data = handle_blueprint_get(source_mode)
                self._send_json(HTTPStatus.OK, bp_data, head_only=head_only)
            except Exception as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": f"Blueprint extraction failed: {exc}"},
                    head_only=head_only,
                )
            return

        # 1d. 36-shot real-world photo request checklist JSON (no-store)
        if route == "/api/photo_requests":
            photo_json_path = UI_DIR / "photo_requests_36.json"
            if not photo_json_path.is_file():
                self._send_json(
                    HTTPStatus.NOT_FOUND,
                    {"ok": False, "error": "photo_requests_36.json not found", "items": []},
                    head_only=head_only,
                )
                return
            try:
                raw_bytes = photo_json_path.read_bytes()
                json.loads(raw_bytes.decode("utf-8"))
            except (OSError, UnicodeDecodeError, json.JSONDecodeError) as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": f"Failed to read photo_requests_36.json: {exc}"},
                    head_only=head_only,
                )
                return
            self._send_bytes(
                HTTPStatus.OK,
                raw_bytes,
                "application/json; charset=utf-8",
                head_only=head_only,
                allow_gzip=True,
            )
            return

        # 1e. Safe JPEG thumbnail/shot server for `d:\cao nguyen\shots\photo_requests\<filename>.jpg`
        if route.startswith("/shots/photo_requests/"):
            rel_name = route[len("/shots/photo_requests/"):]
            if (
                not rel_name
                or "/" in rel_name
                or "\\" in rel_name
                or ".." in rel_name
                or "\x00" in rel_name
                or not rel_name.lower().endswith(".jpg")
            ):
                self._send_json(
                    HTTPStatus.FORBIDDEN,
                    {"ok": False, "error": "Invalid photo request filename."},
                    head_only=head_only,
                )
                return
            try:
                shot_file, _ = resolve_safe_disk_path(rel_name, PHOTO_REQUESTS_SHOTS_DIR)
            except PathSecurityError as exc:
                self._send_json(HTTPStatus.FORBIDDEN, {"ok": False, "error": str(exc)}, head_only=head_only)
                return
            if not shot_file.is_file():
                self._send_json(
                    HTTPStatus.NOT_FOUND,
                    {"ok": False, "error": f"Photo request shot not found: {rel_name}"},
                    head_only=head_only,
                )
                return
            try:
                img_bytes = shot_file.read_bytes()
            except OSError as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": str(exc)},
                    head_only=head_only,
                )
                return
            self.send_response(HTTPStatus.OK)
            self.send_header("Content-Type", "image/jpeg")
            self.send_header("Content-Length", str(len(img_bytes)))
            self.send_header("Cache-Control", "public, max-age=300")
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Methods", "GET, HEAD, POST, OPTIONS")
            self.send_header("Access-Control-Allow-Headers", "Content-Type")
            self.end_headers()
            if not head_only:
                self.wfile.write(img_bytes)
            return

        # 2. Live catalog scan of the 6 content folders
        if route == "/api/catalog":
            try:
                catalog = scan_catalog()
                self._send_json(HTTPStatus.OK, catalog, head_only=head_only)
            except Exception as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": f"Catalog scan failed: {exc}"},
                    head_only=head_only,
                )
            return

        # 3. Direct raw file reader inside `d:\cao nguyen`
        if route == "/api/raw":
            raw_param = (query.get("path") or [""])[0]
            try:
                disk_path, _ = resolve_safe_disk_path(raw_param, ROOT_DIR)
            except PathSecurityError as exc:
                self._send_json(HTTPStatus.FORBIDDEN, {"ok": False, "error": str(exc)}, head_only=head_only)
                return
            if not disk_path.is_file():
                self._send_json(
                    HTTPStatus.NOT_FOUND,
                    {"ok": False, "error": f"File not found: {raw_param}"},
                    head_only=head_only,
                )
                return
            self._serve_disk_file(disk_path, head_only=head_only)
            return

        # 4. Live dependency bundle builder for Godot WebGL2 Stage
        if route == "/api/bundle":
            raw_param = (query.get("path") or [""])[0]
            try:
                bundle = build_bundle(raw_param)
            except PathSecurityError as exc:
                self._send_json(HTTPStatus.FORBIDDEN, {"ok": False, "error": str(exc)}, head_only=head_only)
                return
            except FileNotFoundError as exc:
                self._send_json(HTTPStatus.NOT_FOUND, {"ok": False, "error": str(exc)}, head_only=head_only)
                return
            except Exception as exc:
                self._send_json(
                    HTTPStatus.INTERNAL_SERVER_ERROR,
                    {"ok": False, "error": f"Bundle error: {exc}"},
                    head_only=head_only,
                )
                return
            self._send_json(HTTPStatus.OK, bundle, head_only=head_only)
            return

        # 5. Godot WebGL2 engine shell (`/web_engine/<filename>`)
        if route == "/web_engine" or route.startswith("/web_engine/"):
            sub = route[len("/web_engine"):].lstrip("/") or "engine.html"
            try:
                eng_file, _ = resolve_safe_disk_path(sub, WEB_ENGINE_DIR)
            except PathSecurityError as exc:
                self._send_json(HTTPStatus.FORBIDDEN, {"ok": False, "error": str(exc)}, head_only=head_only)
                return

            if sub == "engine.html" and (not eng_file.is_file() or eng_file.stat().st_size == 0):
                self._send_bytes(
                    HTTPStatus.OK,
                    WAITING_ENGINE_HTML.encode("utf-8"),
                    "text/html; charset=utf-8",
                    head_only=head_only,
                )
                return

            if not eng_file.is_file():
                self._send_json(
                    HTTPStatus.NOT_FOUND,
                    {"ok": False, "error": f"Engine file not found: {sub}"},
                    head_only=head_only,
                )
                return

            self._serve_engine_file(eng_file, head_only=head_only)
            return

        # 6. Quietly satisfy browser `/favicon.ico` requests with an inline pixel-cube SVG
        if route == "/favicon.ico":
            svg_icon = (
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32">'
                '<rect width="32" height="32" rx="6" fill="#0f172a"/>'
                '<path d="M16 5L27 11V21L16 27L5 21V11L16 5Z" fill="#38bdf8" fill-opacity="0.25" stroke="#38bdf8" stroke-width="2"/>'
                '<path d="M16 5V16M16 16L27 11M16 16L5 11M16 16V27" stroke="#7dd3fc" stroke-width="1.6"/>'
                "</svg>"
            ).encode("utf-8")
            self._send_bytes(HTTPStatus.OK, svg_icon, "image/svg+xml", head_only=head_only)
            return

        # 7. Web Inspector static UI files from `d:\cao nguyen\inspector\ui\`
        ui_sub = "index.html" if route in ("", "/") else route.lstrip("/")
        try:
            ui_file, _ = resolve_safe_disk_path(ui_sub, UI_DIR)
        except PathSecurityError:
            self._send_json(HTTPStatus.FORBIDDEN, {"ok": False, "error": "Invalid UI path."}, head_only=head_only)
            return

        if ui_file.name.startswith(".") or not ui_file.is_file():
            self._send_json(
                HTTPStatus.NOT_FOUND,
                {"ok": False, "error": f"Not found: {route}"},
                head_only=head_only,
            )
            return

        self._serve_disk_file(ui_file, head_only=head_only)


class ReusableThreadingHTTPServer(ThreadingHTTPServer):
    allow_reuse_address = True
    daemon_threads = True


def main() -> None:
    parser = argparse.ArgumentParser(description="Cao Nguyen Live-Disk Web Inspector Server")
    parser.add_argument("--host", default="0.0.0.0", help="Bind host (default: 0.0.0.0 for LAN & Cloudflared)")
    parser.add_argument("--port", type=int, default=8420, help="Bind port (default: 8420)")
    args = parser.parse_args()

    for cat in CATEGORIES:
        (ROOT_DIR / cat["id"]).mkdir(parents=True, exist_ok=True)
    EDIT_REQUESTS_DIR.mkdir(parents=True, exist_ok=True)

    server = ReusableThreadingHTTPServer((args.host, args.port), InspectorRequestHandler)
    local_url = f"http://127.0.0.1:{args.port}"
    lan_urls = get_lan_urls(args.port)
    print("=" * 68, flush=True)
    print("  CAO NGUYÊN HD-2D — WEB INSPECTOR (LIVE DISK · GZIP · MOBILE)", flush=True)
    print(f"  Local PC  : {local_url}", flush=True)
    if lan_urls:
        print(f"  LAN Wi-Fi : {' · '.join(lan_urls)}", flush=True)
    print(f"  Bind Host : {args.host}:{args.port}", flush=True)
    print(f"  Disk Root : {DISPLAY_ROOT}", flush=True)
    print(f"  Folders   : {', '.join(CATEGORY_IDS)}", flush=True)
    print("=" * 68, flush=True)

    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[Inspector] Đang dừng máy chủ...", flush=True)
    finally:
        _cleanup_tunnel_on_exit()
        server.server_close()


if __name__ == "__main__":
    main()
