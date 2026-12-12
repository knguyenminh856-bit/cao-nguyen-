# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra (V4)

**Tải nhanh 1 chạm (không cần đăng nhập):** `https://github.com/<user>/<repo>/releases/tag/ultra-latest`
→ `CaoNguyen-Web-Ultra.zip` · `CaoNguyen-Win64-Ultra.zip` · `BENCHMARK_REPORT.md` · `benchmark_report.json` · `benchmark_visual_proof.png`.

| Thành phần V4 | Vai trò |
|---|---|
| `build_baked/truong_cao_nguyen_ultra.scn` | Cảnh AOT bake sẵn, bỏ qua 188 script `@tool` lúc chạy |
| `terrain_albedo.res` & `west_ground_albedo.res` | Bake sẵn albedo `Terrain` & `Sports Court` (khu Tây), bỏ tính toán procedural trên fragment shader |
| `pat_super_atlas` | 1 siêu atlas pattern cho toàn bộ kiến trúc/mặt phẳng → gộp vật liệu, giảm draw calls |
| `foliage_super_atlas` | 1 siêu atlas lá/cỏ/cây (alpha-scissor) dùng chung cho mọi `MultiMesh` thực vật |
| `prop_super_atlas` | 1 siêu atlas đạo cụ sân trường → gom draw calls đạo cụ lặp lại |
| `TreeShadowProxies` (`20-tri/tree`) | Lưới đổ bóng tối giản 20 tam giác/cây thay tán lá chi tiết → giảm mạnh tải shadow pass |
| `palette_lut` (trong vertex) | Màu 4-tone ramp tra từ LUT ngay ở vertex (`COLOR`/UV2) → không cần 1 material/màu |
| `MultiMesh` HLOD 2 tầng | Cây/đạo cụ lặp lại vẽ theo lô: tầng gần (đủ chi tiết) + tầng xa (mesh rút gọn) |
| `SHADOW_ORTHOGONAL` & Shadow Atlas `2048/1024` | Bóng mặt trời 1 cascade orthogonal; khởi động nhẹ VRAM với `2048` (`1.0x`/`0.75x`) và `1024` (`0.60x`) |
| 3 mức chất lượng | `1.0x` Sắc Nét (`2048`) · `0.75x` Cân Bằng (`2048`) · `0.60x` ⚡ Siêu Tốc Điện Thoại (`1024`, MSAA tắt, bilinear 3D scale) |
| `bench_out/` | Ảnh & báo cáo benchmark — **tách khỏi** `build_baked/` (có `.gdignore`, 0 PNG lọt `.pck`) |
| `dist/web/` | Chỉ `index.html`, `index.js`, `*.gzbin`, icon `.png`, `.nojekyll`, `compression_report.json` |

1. **Chạy build 0% CPU máy:** GitHub → **Actions** → **Ultra Optimize & Package** → **Run workflow** (tự chạy khi `push` lên `main`). Tuyệt đối không chạy `Godot*.exe` trên máy cá nhân.
2. **Benchmark** (`tools/ultra_bake/benchmark_before_after.gd`, `1280×720`, VSync OFF, 6 góc camera, OpenGL3 Xvfb): 3 cấu hình
   - `before` — `truong_cao_nguyen.tscn`, `1.0x`, `MSAA_2X`, Shadow Atlas `4096` (mặc định `project.godot`/Godot 4), 10 warm-up + 40 frame
   - `after` — `ultra_standalone_boot.tscn`, `1.0x`, `MSAA_DISABLED`, Shadow Atlas `2048`, 10 warm-up + 40 frame
   - `after_060x` — `ultra_standalone_boot.tscn`, `0.60x` Siêu Tốc, `MSAA_DISABLED`, Shadow Atlas `1024`, 10 warm-up + 25 frame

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
