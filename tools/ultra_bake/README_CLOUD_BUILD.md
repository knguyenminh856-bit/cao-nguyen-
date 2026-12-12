# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra (V5)

**Tải nhanh 1 chạm (không cần đăng nhập):** `https://github.com/<user>/<repo>/releases/tag/ultra-latest`
→ `CaoNguyen-Web-Ultra.zip` · `CaoNguyen-Win64-Ultra.zip` · `BENCHMARK_REPORT.md` · `benchmark_report.json` · `benchmark_visual_proof.png`.

| Thành phần V5 | Vai trò |
|---|---|
| `build_baked/truong_cao_nguyen_ultra.scn` | Cảnh AOT bake sẵn, bỏ qua 188 script `@tool` lúc chạy |
| `terrain_albedo.res` & `west_ground_albedo.res` | Bake sẵn albedo `Terrain` & `Sports Court` (khu Tây), bỏ tính toán procedural trên fragment shader |
| `pat_super_atlas` | 1 siêu atlas pattern cho toàn bộ kiến trúc/mặt phẳng → gộp vật liệu, giảm draw calls |
| `foliage_super_atlas` | 1 siêu atlas lá/cỏ/cây (alpha-scissor) dùng chung cho mọi `MultiMesh` thực vật |
| `prop_super_atlas` | 1 siêu atlas đạo cụ sân trường → gom draw calls đạo cụ lặp lại |
| `TreeShadowProxies` (`20-tri/tree`) | Lưới đổ bóng tối giản 20 tam giác/cây thay tán lá chi tiết → giảm mạnh tải shadow pass |
| `palette_lut` (trong vertex) | Màu 4-tone ramp tra từ LUT ngay ở vertex (`COLOR`/UV2) → không cần 1 material/màu |
| `MultiMesh` HLOD 2 tầng + Adaptive Clustering | Tầng gần (HLOD `14 m`) + tầng xa (mesh rút gọn); gom cụm thích ứng: `<= 8` node hoặc vùng `<= 48 m` → 1 cụm, `<= 24` node → lưới `2x2`, còn lại `3x2` (giảm `multimesh_nodes`) |
| Lưới không gian `4x3` (12 ô `48m x 32m`) | HLOD 4 tầng (macro `0.56`, struct `0.28 @85m`, detail `0.14 @26m`, micro `@12m`, bỏ bụi `< 0.025m`); lượng tử hóa `POS 1/512`, `NRM 1/64`, `UV 1/1024`; terrain albedo `1536x1024` |
| Ánh sáng khớp `layers/anh_sang_san_truong/anh_sang_san_truong.gd` | Sun Golden `2.2176` (`4.4*0.72*0.70`), ambient `#6f7fb8` pha xám trung tính + energy `0.92`; Sky radiance `32`, reflection TẮT, fog `96–455 m` |
| `SHADOW_ORTHOGONAL` & Shadow Atlas `1024/1024/512` + `HARD` | Bóng mặt trời 1 cascade orthogonal, lọc `SHADOW_QUALITY_HARD`: `1024` (`1.0x`, `52 m`), `1024` (`0.75x`, `40 m`), `512` (`0.60x`, `32 m`) |
| 3 mức chất lượng | `1.0x` ✨ Sắc Nét (`1024`, fog + ambient Sky) · `0.75x` ⚡ Mượt (`1024`, tắt fog, ambient Color) · `0.60x` 🚀 Siêu Tốc (`512`, tắt fog, ambient Color, MSAA tắt, bilinear 3D scale) |
| `bench_out/` | Ảnh & báo cáo benchmark — **tách khỏi** `build_baked/` (có `.gdignore`, 0 PNG lọt `.pck`) |
| `dist/web/` | Chỉ `index.html`, `index.js`, `*.gzbin`, icon `.png`, `.nojekyll`, `compression_report.json` |

1. **Chạy build 0% CPU máy:** GitHub → **Actions** → **Ultra Optimize & Package** → **Run workflow** (tự chạy khi `push` lên `main`). Tuyệt đối không chạy `Godot*.exe` trên máy cá nhân.
2. **Benchmark** (`tools/ultra_bake/benchmark_before_after.gd`, `1280×720`, VSync OFF, 6 góc camera, OpenGL3 Xvfb): 3 cấu hình
   - `before` — `truong_cao_nguyen.tscn`, `1.0x`, `MSAA_2X`, Shadow Atlas `4096` (mặc định `project.godot`/Godot 4), 10 warm-up + 40 frame
   - `after` — `ultra_standalone_boot.tscn`, `1.0x`, `MSAA_DISABLED`, Shadow Atlas `1024` + `HARD`, 10 warm-up + 40 frame
   - `after_060x` — `ultra_standalone_boot.tscn`, `0.60x` Siêu Tốc, `MSAA_DISABLED`, Shadow Atlas `512` + `HARD`, 10 warm-up + 25 frame

   Giữa các suite luôn chờ GPU GC xong (3 `process_frame` + 2 `frame_post_draw`) nên VRAM của `before` không làm lệch đồng hồ `after`.
3. **Xem số đo:** mục **Summary** của lần chạy (`BENCHMARK_REPORT.md`):
   - `Scene Load & Build (CPU)` — nạp + dựng cây cảnh; ở `after` chốt ngay sau `add_child` (AOT, không `@tool`).
   - `First Frame Ready (GPU Upload + Shader)` — biên dịch shader + upload VBO + vẽ xong frame OpenGL3 đầu tiên.
   - `Scene Nodes`, `Draw Calls`, `Primitives / frame`, `RAM / VRAM`, `FPS (1.0x)`, `FPS (0.60x Siêu Tốc)` (6 góc), bảng dung lượng `Raw Web Export MB → Final Web Ultra Package MB`.
4. **Cổng chất lượng hình ảnh:** log in `VISUAL_MAGENTA_CHECK max_magenta_ratio=<x> views=[...]` (pixel `r>0.85, b>0.85, g<0.15` trên 6 ảnh `after`; ngoài ra `VISUAL_MAGENTA_CHECK_MOBILE_060X` cho `0.60x`). `max_magenta_ratio` cũng nằm trong `benchmark_report.json` — mong đợi `0.000000` (không lỗi texture tím hồng).
5. **Release `ultra-latest`:** mỗi lần chạy trên `main` tự cập nhật lại tag & file tải về.
6. **Windows:** giải nén `CaoNguyen-Win64-Ultra.zip` → chạy `CaoNguyen_Ultra_Win64.exe`.
7. **Web tự host:** giải nén `CaoNguyen-Web-Ultra.zip` lên server tĩnh bất kỳ; shell tải `*.gzbin` và tự giải nén bằng `DecompressionStream('gzip')` (WebGL2).
8. **Chơi trên GitHub Pages:** **Settings → Pages → Deploy from a branch → `gh-pages` / (root)** → mở `https://<user>.github.io/<repo>/` trên máy tính & điện thoại.
