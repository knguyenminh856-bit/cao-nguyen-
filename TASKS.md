# Dự Án Cao Nguyên HD-2D — Tiến Độ Công Việc (`TASKS.md`)

Quy ước trạng thái chuẩn theo `AGENTS.md`:
- `[ ]` Chưa làm (kèm tự chụp ảnh & tự sửa `>= 1` lần)
- `[⏳]` Đã xong bản chính thức (đã qua tự chụp & tự sửa `>= 1` lần) — Chờ lệnh `"bắt đầu kiểm tra"`
- `[x]` Đã kiểm tra xong (Verified 100% qua vòng lặp QA video & tương tác)

---

## Bảng Theo Dõi Hạng Mục

| Mã | Hạng mục công việc | Trạng thái | Ghi chú kỹ thuật |
| :--- | :--- | :---: | :--- |
| F0 | Hiến pháp dự án (`AGENTS.md`), 6 thư mục chuẩn & kho `file 360 độ/` (18 ảnh khử trùng) | `[⏳]` | Đã gom & xóa bản trùng ảnh 360°, chốt tỉ lệ `1:1,100` (`0.22 u/px`, `1 u = 1 m`) |
| F1 | Live Web Inspector + Camera tự do (`rig.gd`) + Tunnel ĐT | `[⏳]` | Giữ nguyên hạ tầng Zero-Repack (`engine.pck ~232 KB`) |
| F2 | Bản Vẽ Khối 2.5D/3D (`blueprint_editor.js`) | `[⏳]` | Giữ nguyên khung công cụ CAD trên Web Inspector |
| S1 | Bước 1 — Dựng khung khối sát tỉ lệ `1:1,100` & cấu trúc cơ bản 3 lầu + Hệ 3 cầu thang Tòa chữ U + Nhà xe nối liền + Tinh chỉnh Loop 3 từ video LiDAR 30 góc (`goc_01..30`) | `[⏳]` | Đã xong bản chính thức Loop 3 (`9.35–9.4/10` Vision & Astra, `0` lỗi Walker, `0` vạch trắng sân đỏ, nhà xe nối liền, đã dọn `static var` leak `StageLoader = 0`) — Chờ lệnh `"bắt đầu kiểm tra"` |
| S2 | Bước 2 — Tạo model chi tiết tĩnh từng item riêng nhiều folder (`16` nội thất lớp học + `1` kit `flora_palette.gd` + `20` cây cối `models/cay_coi/` + `18` đạo cụ `models/dao_cu_san_truong/`) | `[⏳]` | **Đã xong 54/54 item Bước 2 (100% tĩnh, 0 hoạt ảnh, `Self-Fix >= 2`, `STAGE_LOADER_ERRORS = 0`, 4 đạo cụ đá/đèn đã nâng cấp V3 ACES)**: `16/16` nội thất lớp học (`models/noi_that_lop_hoc/`), `20/20` cây cối & bonsai (`models/cay_coi/`), `18/18` đạo cụ sân trường (`models/dao_cu_san_truong/`) + kit `textures/cao_nguyen/flora_palette.gd` — Chờ kiểm tra |
| S3a | Bước 3a — Ghép bản demo tĩnh Lớp Học Mẫu (`maps/lop_hoc_mau/`) từ 16 item nội thất | `[⏳]` | Đã xong bản chính thức V2 (`9.4/10` Vision & Astra, nội thất + diorama 4 góc sạch lỗi, `STAGE_LOADER_ERRORS = 0`) — Chờ kiểm tra |
| S3b | Bước 3b — Sửa khu giữa Tòa U Lầu 2–3 & cầu thang chữ Y, dựng sân TD chữ L đúng tỉ lệ (`1 cam + 2 xám`), dọn sạch đồ ngẫu nhiên (`16` item khóa ảnh), thêm `📷 Cần chụp (36)` & tối ưu RAM (`/` & `?studio=1`) | `[⏳]` | Đã xong bản chính thức `S3b-Fix`: sửa vách sau sảnh T2 + mở thông thang L2–3 + sạch Z-fighting trần L3, sân TD chữ L (`pattern 11`), `63/63` bundle, `STAGE_LOADER_ERRORS=0`, `WALKER_FAILURES=0`, mobile `390×844` PASS — Chờ ảnh 36 góc & lệnh `"bắt đầu kiểm tra"` |
| S4 | Bước 4 — Tăng cực nhiều chi tiết nhỏ & hoạt ảnh sống động | `[ ]` | Chờ chốt Bước 3b |
