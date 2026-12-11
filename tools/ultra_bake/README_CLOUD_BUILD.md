# Đóng Gói & Benchmark Đám Mây — Cao Nguyên Ultra

1. **Chạy Build 0% CPU máy:** Vào GitHub -> tab **Actions** -> chọn **Ultra Optimize & Package** -> bấm **Run workflow** (hoặc tự chạy mỗi khi `push` lên `main`).
2. **Xem bảng đo tốc độ `5x–25x`:** Mở lần chạy vừa xong -> mục **Summary** xem trực tiếp bảng `BENCHMARK_REPORT.md` và bảng nén mạng Web (`~38 MB -> ~8 MB`).
3. **Tải ảnh đối chứng Before/After:** Kéo xuống **Artifacts** tải `CaoNguyen-Benchmark-Proof.zip` để xem `benchmark_visual_proof.png`.
4. **Tải bản Windows `.exe` siêu nhẹ:** Tải `CaoNguyen-Win64-Ultra.zip`, giải nén toàn bộ thư mục rồi chạy `CaoNguyen_Ultra_Win64.exe`.
5. **Tải bản Web offline/host riêng:** Tải `CaoNguyen-Web-Ultra.zip` (đã nén sẵn `.gzbin` + `.br` + `.gz`, hỗ trợ `DecompressionStream` & Cache API `< 0.3s`).
6. **Chơi trực tiếp trên GitHub Pages:** Bật **Settings -> Pages -> Source: GitHub Actions**, sau mỗi lần chạy xong mở `https://<username>.github.io/<ten-repo>/` trên cả máy tính lẫn điện thoại.
