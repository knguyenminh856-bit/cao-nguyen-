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
| S1 | Bước 1 — Dựng khung khối sát tỉ lệ `1:1,100` & cấu trúc cơ bản 3 lầu + Hệ 3 cầu thang Tòa chữ U + Nhà xe nối liền dàn kèo chữ V + Đi bộ `1.70m` (`v8`) | `[⏳]` | Đã xong bản chính thức (`v8`): Nhà xe nối liền mạch 3 đoạn Bắc – Xiên ĐB – Đông kèm dàn kèo khung thép đôi chữ V & đế trụ vuông (vẫn tách khe thoáng `~1.17..1.80 m` khỏi Tòa chữ U); đường gạch đỏ tuyến hở nối Sân thể dục; 3 cầu thang 3D Tòa chữ U & người `1.70m` leo tầng — Chờ lệnh `"bắt đầu kiểm tra"` |
| S2 | Bước 2 — Tạo model chi tiết từng item riêng nhiều folder (`models/noi_that_lop_hoc/`, `models/dao_cu_san_truong/`, `models/cay_coi/`) từ video quét LiDAR/scanner & ảnh thực tế | `[⏳]` | **Đợt 1 (Nội thất lớp học — 16/16 item tĩnh đã xong bản chính thức, qua 16 Agent song song + tự chụp OpenGL3 & `Self-Fix Pass >= 1`)**: `bo_ban_ghe_hoc_sinh`, `ban_giao_vien_khan_do`, `ghe_go_giao_vien`, `buc_giang_lat_gach`, `bang_xanh_viet_phan`, `man_chieu_treo_tuong`, `quat_tran_3_canh`, `quat_treo_tuong_senko`, `bo_den_tuyp_led`, `tu_nhom_kinh_goc_lop`, `bang_noi_quy_co_thi_dua`, `thung_rac_dap_chan`, `ke_binh_nuoc_uong_inox`, `chong_ghe_nhua_xanh`, `cua_so_rem_xam`, `cua_chinh_lop_hoc` — Chờ kiểm tra / tiếp tục đợt Đạo cụ sân & Cây cối |
| S3 | Bước 3 — Ghép bản demo cơ bản ít hoạt họa | `[ ]` | Chờ chốt Bước 2 |
| S4 | Bước 4 — Tăng cực nhiều chi tiết nhỏ & hoạt ảnh sống động | `[ ]` | Chờ chốt Bước 3 |
