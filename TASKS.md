# Dự Án Cao Nguyên HD-2D — Tiến Độ Công Việc (`TASKS.md`)

Quy ước trạng thái chuẩn theo `AGENTS.md`:
- `[ ]` Chưa làm (kèm tự chụp ảnh & tự sửa `>= 1` lần)
- `[⏳]` Đã xong bản chính thức (đã qua tự chụp & tự sửa `>= 1` lần) — Chờ lệnh `"bắt đầu kiểm tra"`
- `[x]` Đã kiểm tra xong (Verified 100% qua vòng lặp QA video & tương tác)

---

## Bảng Theo Dõi Hạng Mục

| Mã | Hạng mục công việc | Trạng thái | Ghi chú kỹ thuật |
| :--- | :--- | :---: | :--- |
| F0 | Hiến pháp dự án (`AGENTS.md`), 6 thư mục chuẩn & kho ảnh thực địa chuẩn (`kho_anh_thuc_dia_chuan/` + `INDEX_ANH_THUC_DIA` SHA-256) | `[⏳]` | Đã chuẩn hóa kho ảnh vĩnh viễn (`00_anh_goc_nguyen_ban/dot_01_2026-12-08/`, `01_phan_loai_theo_khu_vuc/{01..05}`), chốt tỉ lệ `1:1,100` (`0.22 u/px`, `1 u = 1 m`) |
| F1 | Live Web Inspector + Camera tự do (`rig.gd`) + Tunnel ĐT | `[⏳]` | Giữ nguyên hạ tầng Zero-Repack (`engine.pck ~232 KB`) |
| F2 | Bản Vẽ Khối 2.5D/3D (`blueprint_editor.js`) | `[⏳]` | Giữ nguyên khung công cụ CAD trên Web Inspector |
| S1 | Bước 1 — Dựng khung khối sát tỉ lệ `1:1,100` & cấu trúc cơ bản 3 lầu + Hệ 3 cầu thang Tòa chữ U + Nhà xe nối liền + Tinh chỉnh Loop 3 từ video LiDAR 30 góc (`goc_01..30`) | `[⏳]` | Đã xong bản chính thức Loop 3 (`9.35–9.4/10` Vision & Astra, `0` lỗi Walker, `0` vạch trắng sân đỏ, nhà xe nối liền, đã dọn `static var` leak `StageLoader = 0`) — Chờ lệnh `"bắt đầu kiểm tra"` |
| S2 | Bước 2 — Tạo model chi tiết tĩnh từng item riêng nhiều folder (`16` nội thất lớp học + `1` kit `flora_palette.gd` + `20` cây cối `models/cay_coi/` + `19` đạo cụ `models/dao_cu_san_truong/`) | `[⏳]` | **Đã xong 55/55 item Bước 2 (100% tĩnh, 0 hoạt ảnh, `Self-Fix >= 2`, `STAGE_LOADER_ERRORS = 0`, 64/64 primary scenes)**: `16/16` nội thất lớp học, `20/20` cây cối (`cay_mit_vuon_truong` V2 3 quả mít sát thân), `19/19` đạo cụ (`tru_bong_ro` khung trắng, `cot_luoi_bong_chuyen` cột mảnh, thêm `mo_neo_cap_dien_be_tong`) — Chờ kiểm tra |
| S3a | Bước 3a — Ghép bản demo tĩnh Lớp Học Mẫu (`maps/lop_hoc_mau/`) từ 16 item nội thất | `[⏳]` | Đã xong bản chính thức V2 (`9.4/10` Vision & Astra, nội thất + diorama 4 góc sạch lỗi, `STAGE_LOADER_ERRORS = 0`) — Chờ kiểm tra |
| S3b | Bước 3b — Tổng thể `truong_cao_nguyen.tscn` (Đợt 1 + Đợt 2: Opus 5.5 Deep Audit + Kho ảnh chuẩn 33 file + Khu Tây/Map Mới U11 Self-Fix V3) | `[⏳]` | Đã xong bản chính thức Đợt 1 & Đợt 2 (`64/64` scenes, `STAGE_LOADER_ERRORS = 0`, `WALKER_FAILURES = 0`) — Chờ lệnh kiểm tra |
| S4 | Bước 4 — Tăng cực nhiều chi tiết nhỏ & hoạt ảnh sống động | `[ ]` | Chờ chốt Bước 3b |

### Bảng Theo Dõi Tiến Độ Đợt 1 (Opus 5.5 Deep Audit + Kho Ảnh Chuẩn + Sonnet 5.5 Rebuild + Self-Fix V2)

| Nhóm / Mã | Hạng mục cập nhật Đợt 1 | Trạng thái | Ghi chú ngắn |
| :--- | :--- | :---: | :--- |
| `D1-KHO` | Kho ảnh thực địa chuẩn `tu_lieu_thuc_te/kho_anh_thuc_dia_chuan/` (`00_anh_goc_nguyen_ban/dot_01_2026-12-08/`, `01_phan_loai_theo_khu_vuc/{01..05}`, `INDEX_ANH_THUC_DIA.json/.md`, SHA-256) | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-AUDIT` | Thẩm định sâu Đợt 1 (**Claude Opus 5.5 Deep Audit**) đối chiếu 18 ảnh thực địa & khóa thông số | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-U` | `KhungToaChuU` — Thang Y `15` bậc (`Z:-7.15..-12.25`, `2.90 m`/`1.584 m`, khe `0.14 m`), 100% lan can inox song đứng, cửa xếp T1 `2.04 m`, sảnh kín T2 (`13×5` bông gió + 2 cửa sổ `3×2`), cầu nối T3 kính `6×3` + 2 cột cờ + 8 cờ đuôi nheo, cửa sổ Bắc `2.5` `6×4` & dầm chữ T | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-T` | `KhungToaThangTrai` — Bố cục 7 nhịp bất đối xứng (`bi=1` thang Bắc `Z=-20.025`, `bi=2..5` 4 phòng học băng ghế liền mạch, `bi=6` thang Nam `Z=+0.825`), hốc thang `3.85 m`, mái đón `1.62 m` 3 lớp rêu phong | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-NX` | `KhungNhaXe` — Mở thoáng biên Đông, mái 2 dốc (`y_eave=2.52, y_ridge=3.12`), cột trục giữa `X=67.35`, biển `"NHÀ XE"`, bục soát vé `Z=-3.85`, góc bảo vệ (bạt xanh/bàn gỗ/băng rôn), bồn cây ĐB + vườn lá khô TB & rào gạch ngói bò đỏ lưới B40 tối | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-SAN` | `KhungBonCay`, `truong_cao_nguyen.tscn` & `NguoiTest1m7` — Lối sỏi rửa Bắc/Nam `1.48 m` + vành `R=2.98 m` + vòi nước, cây hoa `show_pot=false`, xóa 4 thùng rác 240L thay bằng máy lọc nước (`dark_side_body`), `NguoiTest1m7` leo đủ 5 cầu thang | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D1-UI` | `photo_requests_36.json` & `app.js` — Trạng thái 16 góc phủ Đợt 1 (`g01, g02, g04, g06–g09, g14–g17, g21–g22, g33–g35`), huy hiệu `Đợt 1` & lọc `"Chưa chụp (20)"` | `[⏳]` | Đã xong bản chính thức (đã qua Opus 5.5 & Sonnet 5.5 Self-Fix) — Chờ lệnh kiểm tra |
| `D2-PACK50` | Bộ `shots/50_goc_chup_full_truong_1m7.zip` (`17.30 MB`, 52 file offline không qua game: `00_BAN_DO_TONG_50_DIEM_CHUP.jpg`, `00_DANH_SACH_50_GOC_CHUP.txt`, `01..50` đốt sẵn chữ chỉ dẫn + minimap ở tầm mắt `1.70 m`, phủ 100% kể cả 12 khu ít chi tiết) | `[⏳]` | Đã xong bản chính thức (đã qua QA độc lập & `Self-Fix Pass`) — Đã nhận Đợt 2 (`12/50` góc Khu 2–3), còn `36` số |
| `D2-KHO` | Kho ảnh thực địa chuẩn Đợt 2 (`00_anh_goc_nguyen_ban/dot_02_2026-12-09/`, `06_san_the_duc_va_khu_phia_tay/`, `INDEX_ANH_THUC_DIA.json/.md` 33 file SHA-256 & `DOT2_OPUS_AUDIT_SPEC.json/.md`) | `[⏳]` | Đã xong bản chính thức (đánh số `15` file: `11` đạt + `1` Map Mới + `3` trùng/lệch) — Chờ lệnh kiểm tra |
| `D2-SAN` | `KhungSanDuong` — Đường màu xám chữ L (`U11`) chuyển thành **đường mòn đồng màu phẳng sạch (`0` lát gạch/chia ô, `0` bó vỉa)**, cắt bê-tông khu Tây tại `X >= -6.85`; gộp nền Tây thành 1 mặt shader hòa mép mượt (`WEST_GROUND_BLEND_SHADER_CODE`); đường gạch xám-nâu (`Z=-7.0` chữ T + lối phụ `Z=+1.18`); sân Tây xanh dương, sân rổ & sân Bắc bê-tông xám trần | `[⏳]` | Đã xong bản chính thức (đã qua `Self-Fix V4–V5` & kiểm định Top-Down/1.70m) — Chờ lệnh kiểm tra |
| `D2-TRAI` | `KhungToaThangTrai` — Mái hắt đỏ-cam T1/L2 ôm vòng hồi Bắc; nửa Đông hồi Bắc gạch thẻ đỏ trần ~45% tới đỉnh mái + ống PVC + 3 bàn gỗ cũ; nửa Tây hồi Bắc 6 ô cửa vuông chỉ nổi trắng; 100% cửa sổ Tây chỉ nổi trắng; cửa sắt xếp + 2 bục gạch đỏ khoang Nam `bi=6`; bể nước viền đỏ + AC L2 | `[⏳]` | Đã xong bản chính thức (đã qua `Self-Fix V1–V3` & kiểm định 3 cột) — Chờ lệnh kiểm tra |
| `D2-PROPS` | `tru_bong_ro` khung trắng + đối trọng, `cot_luoi_bong_chuyen` cột mảnh xoay ngang Đông-Tây (`rot_y=0`), `cay_mit_vuon_truong` 3 quả sát thân, tạo mới `mo_neo_cap_dien_be_tong` (cáp `55°` lên trụ điện `15.05 m`), rào Tây bê-tông xám song sắt rêu + 3 đèn cầu trắng + 62 cây/bụi khu Tây (đã xóa 3 ghế đá thừa ven sân rổ) | `[⏳]` | Đã xong bản chính thức (`64/64` primary scenes, `STAGE_LOADER_ERRORS = 0`) — Chờ lệnh kiểm tra |
| `D3-UCORNER` | Cập nhật `10–11/12` — 2 ô cây sanh sân đỏ, bồn L hành lang Tây + bàn đá tròn + 5 ghế đá Đông + vách bông gió tam giác cánh Đông U + dải đất hạ cốt Đông U + khóa sổ `85` cây & lấy mẫu cao độ `NguoiTest1m7` | `[⏳]` | Đã đồng bộ vào nhánh `main` — Chờ kiểm tra |
| `CLOUD-ULTRA` | Hệ thống Đóng Gói Tối Ưu Cực Đại 7 Tầng trên GitHub Actions (`tools/ultra_bake/` + `.github/workflows/ultra_optimize_package.yml`, `0%` CPU máy local, đã qua kiểm toán tĩnh `Claude Opus 5.5`) | `[⏳]` | Đã xong mã nguồn & workflow — Chờ link repo GitHub trống để đẩy chạy Cloud Bake + Benchmark Trước/Sau |
