# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra (V6)

**Tải nhanh 1 chạm (không cần đăng nhập):** `https://github.com/<user>/<repo>/releases/tag/ultra-latest`
→ `CaoNguyen-Web-Ultra.zip` · `CaoNguyen-Win64-Ultra.zip` · `BENCHMARK_REPORT.md` · `benchmark_report.json` · `benchmark_visual_proof.png` · `web_boot_report.json` · `web_boot_proof.png`.

| Thành phần V6 | Vai trò |
|---|---|
| `build_baked/truong_cao_nguyen_ultra.scn` (`FLAG_COMPRESS`) | Cảnh AOT bake sẵn nén Zstd nội bộ trong `.pck` → bỏ 188 script `@tool` lúc chạy & giảm mạnh đỉnh RAM MEMFS WASM trên trình duyệt |
| `baked_surface.gdshader` V4 (`3 user vec4`) | Hạ varying tự khai từ `8` xuống `3 vec4` (`v_r5`, `v_r6` flat + `v_wpos_up`), `texelFetch` `r0..r3` trong fragment → an toàn tuyệt đối dưới trần WebGL2 `MAX_VARYING_VECTORS = 15` |
| `baked_west_ground.gdshader` (`1 user vec4`) | Bake sẵn albedo khu Tây + gộp `wpos.xyz` & `wnrm.y` vào duy nhất 1 `vec4` |
| `web_shell_ultra.html` V6 (Streaming + Watchdog) | Bỏ `decompressed.tee()` & `caches.put()` luồng thô 108 MB; bắt lỗi `error`/`unhandledrejection` trước `$GODOT_URL` + `webglcontextlost`; watchdog 45s/180s; chỉ cache nền gói nén `.gzbin` (~29 MB) sau khi game đã `READY` |
| `ultra_standalone_boot.gd` V6 (`_staged_web_boot`) | Giữ nạp đồng bộ trên Desktop/Benchmark; trên Web nạp bất đồng bộ `load_threaded_request` (5–45%) + bật dần `GeometryInstance3D` theo lô 6 node / `frame_post_draw` (45–98%) rồi gọi `window.__ultraBootReady()` |
| `web_boot_smoke_test.py` (Playwright WebGL2) | Kiểm định tự động bản Web Ultra trên Cloud bằng Chromium Headless + SwiftShader WebGL2 (`MAX_VARYING_VECTORS`, lỗi shader/link/WASM, thời gian vào trường, ảnh `web_boot_proof.png`) |
| `pat_super_atlas` / `foliage_super_atlas` / `prop_super_atlas` | 3 siêu atlas gộp vật liệu kiến trúc, lá cây alpha-scissor và đạo cụ lặp lại → tối thiểu hóa draw calls |
| `TreeShadowProxies` (`20-tri/tree`) & `MultiMesh` HLOD | Lưới đổ bóng tối giản 20 tam giác/cây + HLOD 2 tầng & lưới không gian `4x3` (`48m x 32m`) |
| `SHADOW_ORTHOGONAL` & Shadow Atlas `1024/1024/512` + `HARD` | Bóng mặt trời 1 cascade orthogonal, lọc `SHADOW_QUALITY_HARD` ngay từ `project.godot` lúc export (`1024`, filter `0`): `1024` (`1.0x`, `52 m`), `1024` (`0.75x`, `40 m`), `512` (`0.60x`, `32 m`) |
| 3 mức chất lượng | `1.0x` ✨ Sắc Nét (`1024`, fog + ambient Sky) · `0.75x` ⚡ Mượt (`1024`, tắt fog, ambient Color) · `0.60x` 🚀 Siêu Tốc (`512`, tắt fog, ambient Color, MSAA tắt, bilinear 3D scale) |
| `bench_out/` & `dist/web/` | `bench_out/` tách hẳn khỏi `build_baked/` (0 PNG lọt `.pck`); `dist/web/` chỉ gồm `index.html`, `index.js`, `*.gzbin`, icon `.png`, `.nojekyll`, `compression_report.json` |

1. **Chạy build 0% CPU máy:** GitHub → **Actions** → **Ultra Optimize & Package** → **Run workflow** (tự chạy khi `push` lên `main`). Tuyệt đối không chạy `Godot*.exe` trên máy cá nhân.
2. **Benchmark** (`tools/ultra_bake/benchmark_before_after.gd`, `1280×720`, VSync OFF, 6 góc camera, OpenGL3 Xvfb): 3 cấu hình
   - `before` — `truong_cao_nguyen.tscn`, `1.0x`, `MSAA_2X`, Shadow Atlas `4096`, 10 warm-up + 40 frame
   - `after` — `ultra_standalone_boot.tscn`, `1.0x`, `MSAA_DISABLED`, Shadow Atlas `1024` + `HARD`, 10 warm-up + 40 frame
   - `after_060x` — `ultra_standalone_boot.tscn`, `0.60x` Siêu Tốc, `MSAA_DISABLED`, Shadow Atlas `512` + `HARD`, 10 warm-up + 25 frame
3. **Cloud Web Boot Smoke Test** (`tools/ultra_bake/web_boot_smoke_test.py`):
   - Serve `dist/web` ở cổng `8060`, mở bằng Chromium Headless (`--use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist --enable-webgl`).
   - Xác nhận không có `SHADER ERROR` / lỗi link varying WebGL2 / `Uncaught RuntimeError`, đo `time_to_ready_ms` tới `[ULTRA_BOOT] READY`, xuất `web_boot_proof.png` & `web_boot_report.json` đính kèm vào Release `ultra-latest`.
4. **Cổng chất lượng hình ảnh:** `VISUAL_MAGENTA_CHECK` kiểm tra `max_magenta_ratio == 0.000000` trên cả 6 góc camera `1.0x` và `0.60x`.
5. **Release `ultra-latest` & GitHub Pages:** mỗi lần chạy trên `main` tự cập nhật tag `ultra-latest` và đẩy `dist/web` lên nhánh `gh-pages` (`https://<user>.github.io/<repo>/`).
