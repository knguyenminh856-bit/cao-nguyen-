# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra (V2)

**Tải nhanh 1 chạm (không cần đăng nhập):** `https://github.com/<user>/<repo>/releases/tag/ultra-latest`
→ `CaoNguyen-Web-Ultra.zip` · `CaoNguyen-Win64-Ultra.zip` · `BENCHMARK_REPORT.md` · `benchmark_visual_proof.png`.

| Thành phần V2 | Vai trò |
|---|---|
| `build_baked/truong_cao_nguyen_ultra.scn` | Cảnh AOT bake sẵn, bỏ qua 188 script `@tool` lúc chạy |
| `build_baked/pat_super_atlas.res` + `palette_lut` | 1 siêu atlas pattern + bảng màu LUT → gộp vật liệu, giảm draw calls |
| `MultiMesh` | Cây/đạo cụ lặp lại vẽ theo lô (instancing) |
| `bench_out/` | Ảnh & báo cáo benchmark — **tách khỏi** `build_baked/` (có `.gdignore`, 0 PNG lọt `.pck`) |
| `dist/web/` | Chỉ `index.html`, `index.js`, `*.gzbin`, icon `.png`, `.nojekyll`, `compression_report.json` (~11–13 MB) |

1. **Chạy build 0% CPU máy:** GitHub → **Actions** → **Ultra Optimize & Package** → **Run workflow** (tự chạy khi `push` lên `main`).
2. **Xem số đo:** mục **Summary** của lần chạy: `Scene Load + Build`, `First Frame Ready`, `Scene Nodes`, `Draw Calls`, `Primitives / frame`, `RAM / VRAM`, `FPS 1.0x` & `FPS 0.75x` (6 góc), bảng dung lượng `Raw Web Export MB → Final Web Ultra Package MB` và dung lượng `.zip`.
3. **Release `ultra-latest`:** mỗi lần chạy trên `main` tự cập nhật lại tag & file tải về.
4. **Windows:** giải nén `CaoNguyen-Win64-Ultra.zip` → chạy `CaoNguyen_Ultra_Win64.exe`.
5. **Web tự host:** giải nén `CaoNguyen-Web-Ultra.zip` lên server tĩnh bất kỳ; shell tải `*.gzbin` và tự giải nén bằng `DecompressionStream('gzip')` (WebGL2).
6. **Chơi trên GitHub Pages:** **Settings → Pages → Deploy from a branch → `gh-pages` / (root)** → mở `https://<user>.github.io/<repo>/` trên máy tính & điện thoại.
