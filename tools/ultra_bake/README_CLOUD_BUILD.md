# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra (V7)

**Tải nhanh 1 chạm (không cần đăng nhập):** `https://github.com/<user>/<repo>/releases/tag/ultra-latest`
→ `CaoNguyen-Web-Ultra.zip` · `CaoNguyen-Win64-Ultra.zip` · `BENCHMARK_REPORT.md` · `benchmark_report.json` · `benchmark_visual_proof.png` · `web_boot_report.json` · `web_boot_proof.png`.

| Thành phần V7 | Vai trò |
|---|---|
| `build_baked/truong_cao_nguyen_ultra.scn` (`FLAG_COMPRESS`, Bake V7) | Cảnh AOT bake sẵn nén Zstd nội bộ trong `.pck`; HLOD V7 (`HLOD_SWITCH_DIST=10m`, `LOD0/LOD1=0.032/0.26m`, `KEEP_OF_9=1`, `TIER_STRUCT/DETAIL/MICRO=68/22/10m`, `VatPhamNho=26/54m`) hạ mạnh tam giác Góc 1 (`622k -> ~220k`), đồng thời bảo toàn 100% nét chữ cổng trường (`KhungCongHangRao`/`CongTruong`: `min_edge_cut=0.005m`, giữ ở tier `struct` 68m) |
| `palette_lut.res` (`8-row RGBA8`, 0% `RGBAF`) & `baked_surface.gdshader` V7 | Đổi LUT từ `7x RGBAF` float32 sang `8x RGBA8` giải nén 16-bit ở `vertex()`; xóa 100% `discard;` và `cotangent`/`dFdx`/`dFdy` trong `fragment()` → bật lại toàn bộ Hardware Early-Z / Tile-Based HSR trên GPU di động & ANGLE WebGL2, giữ nguyên `3 user vec4` |
| `baked_west_ground.gdshader` V7 (`1 user vec4`, 0 `discard;`) | Xóa `discard;` dưới mặt nước → khôi phục Hardware Early-Z cho toàn bộ mặt sân & nền khu Tây |
| `web_shell_ultra.html` V7 (DPR Cap + Streaming + Watchdog) | CSS `#canvas` `image-rendering: pixelated; crisp-edges`; chặn tràn pixel `devicePixelRatio` trước `$GODOT_URL` (mobile `pointer: coarse` / Android / iOS ép `1.0`, desktop giới hạn `<= 1.25`); streaming `.gzbin` + watchdog + cache nền sau `READY` |
| `ultra_standalone_boot.gd` V7 (Locked Env + Fast Staged Boot) | Khóa cố định `Environment` (`RADIANCE_SIZE_32`, `PROCESS_MODE_INCREMENTAL`, `AMBIENT_SOURCE_COLOR`, `fog_enabled=true`, `glow=false`) không gán lại khi bấm `1.0x / 0.75x / 0.60x` (0 shader recompile trên ANGLE); mobile Web mặc định `0.60x Siêu Tốc`; tạm dừng `_actor` trong lúc bật lô `batch_size = 24`; kẹp `InputEventScreenDrag` `[-60, 60]` |
| `web_boot_smoke_test.py` (Playwright WebGL2) | Kiểm định tự động bản Web Ultra trên Cloud bằng Chromium Headless + SwiftShader WebGL2 (`MAX_VARYING_VECTORS`, lỗi shader/link/WASM, thời gian vào trường, ảnh `web_boot_proof.png`) |
| `pat_super_atlas` / `foliage_super_atlas` / `prop_super_atlas` | 3 siêu atlas `RGBA8` gộp vật liệu kiến trúc, lá cây alpha-scissor và đạo cụ lặp lại → tối thiểu hóa draw calls |
| `TreeShadowProxies` (`20-tri/tree`) & `MultiMesh` HLOD | Lưới đổ bóng tối giản 20 tam giác/cây + HLOD 2 tầng & lưới không gian `4x3` (`48m x 32m`) |
| `SHADOW_ORTHOGONAL` & Shadow Atlas `1024/512/512` + `HARD` | Bóng mặt trời 1 cascade orthogonal `SHADOW_QUALITY_HARD`: `1024` (`1.0x`, `46 m`), `512` (`0.75x`, `32 m`), `512` (`0.60x`, `22 m`); `cam.far` cắt `165/128/96 m` khi đi bộ 1.7m (`320 m` khi Toàn Cảnh / Benchmark) |
| 3 mức chất lượng (0 recompile) | `1.0x` ✨ Sắc Nét (`1024`, `46 m`, far `165 m`) · `0.75x` ⚡ Mượt (`512`, `32 m`, far `128 m`) · `0.60x` 🚀 Siêu Tốc (`512`, `22 m`, far `96 m`, mặc định cảm ứng/di động) |
| `bench_out/` & `dist/web/` | `bench_out/` tách hẳn khỏi `build_baked/` (0 PNG lọt `.pck`); `dist/web/` chỉ gồm `index.html`, `index.js`, `*.gzbin`, icon `.png`, `.nojekyll`, `compression_report.json` |

1. **Chạy build 0% CPU máy:** GitHub → **Actions** → **Ultra Optimize & Package** → **Run workflow** (tự chạy khi `push` lên `main`). Tuyệt đối không chạy `Godot*.exe` trên máy cá nhân.
2. **Benchmark** (`tools/ultra_bake/benchmark_before_after.gd`, `1280×720`, VSync OFF, 6 góc camera, OpenGL3 Xvfb): 3 cấu hình
   - `before` — `truong_cao_nguyen.tscn`, `1.0x`, `MSAA_2X`, Shadow Atlas `4096`, 10 warm-up + 40 frame
   - `after` — `ultra_standalone_boot.tscn`, `1.0x`, `MSAA_DISABLED`, Shadow Atlas `1024` + `HARD` (`46 m`), 10 warm-up + 40 frame
   - `after_060x` — `ultra_standalone_boot.tscn`, `0.60x` Siêu Tốc, `MSAA_DISABLED`, Shadow Atlas `512` + `HARD` (`22 m`), 10 warm-up + 25 frame
3. **Cloud Web Boot Smoke Test** (`tools/ultra_bake/web_boot_smoke_test.py`):
   - Serve `dist/web` ở cổng `8060`, mở bằng Chromium Headless (`--use-angle=swiftshader --enable-unsafe-swiftshader --ignore-gpu-blocklist --enable-webgl`).
   - Xác nhận không có `SHADER ERROR` / lỗi link varying WebGL2 / `Uncaught RuntimeError`, đo `time_to_ready_ms` tới `[ULTRA_BOOT] READY`, xuất `web_boot_proof.png` & `web_boot_report.json` đính kèm vào Release `ultra-latest`.
4. **Cổng chất lượng hình ảnh:** `VISUAL_MAGENTA_CHECK` kiểm tra `max_magenta_ratio == 0.000000` trên cả 6 góc camera `1.0x` và `0.60x`.
5. **Release `ultra-latest` & GitHub Pages:** mỗi lần chạy trên `main` tự cập nhật tag `ultra-latest` và đẩy `dist/web` lên nhánh `gh-pages` (`https://<user>.github.io/<repo>/`).
