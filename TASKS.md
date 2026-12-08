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
| S3b | Bước 3b — Tổng thể `truong_cao_nguyen.tscn` (hiệu chỉnh thực địa Đợt 1 từ 18 ảnh, `36` góc `📷 Cần chụp`, tối ưu RAM) | `[⏳]` | Đã xong Đợt 1 (`KhungToaChuU`, `KhungToaThangTrai`, `KhungNhaXe`, `KhungBonCay`, `truong_cao_nguyen.tscn` `87` node tĩnh, `16/36` góc `Đợt 1` & lọc `"Chưa chụp (20)"`) — Chờ kiểm tra |
| S4 | Bước 4 — Tăng cực nhiều chi tiết nhỏ & hoạt ảnh sống động | `[ ]` | Chờ chốt Bước 3b |

### Bảng Theo Dõi Hiệu Chỉnh Thực Địa Đợt 1 (`Dot-1` — Chờ Kiểm Tra)

| Nhóm / Mã | Hạng mục cập nhật Đợt 1 | Trạng thái | Ghi chú ngắn |
| :--- | :--- | :---: | :--- |
| `D1-U` | `KhungToaChuU` — Cầu thang Y giữa, đóng kín bay window F2/F3 SW/SE, gạch be cánh bên | `[⏳]` | Chờ kiểm tra |
| `D1-T` | `KhungToaThangTrai` — Gạch xám F1 + viền đỏ `0.22 m`, cổng đồng, mái hiên ngói đỏ | `[⏳]` | Chờ kiểm tra |
| `D1-NX` | `KhungNhaXe` — Diềm đỏ sẫm, LED kèo không chóa, mép bê tông phẳng + rãnh thoát, rào B40/gạch & bồn đất nâu | `[⏳]` | Chờ kiểm tra |
| `D1-BC` | `KhungBonCay` — Cổ đá/sỏi xám-nâu trung tâm & viền đất mùn G5/G6 | `[⏳]` | Chờ kiểm tra |
| `D1-MAP` | `truong_cao_nguyen.tscn` — Cụm cây & đạo cụ tĩnh Đợt 1 (1 đèn 4 cầu, cây G2/G3 `1.95×`, ghế đá G5/G6, PCCC/bình nước/thùng rác, 14 xe nhà xe) | `[⏳]` | Chờ kiểm tra |
| `D1-UI` | `photo_requests_36.json` & `app.js` — Trạng thái 16 góc phủ Đợt 1 (`g01, g02, g04, g06–g09, g14–g17, g21–g22, g33–g35`), huy hiệu `Đợt 1` & lọc `"Chưa chụp (20)"` | `[⏳]` | Chờ kiểm tra |
