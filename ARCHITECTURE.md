# Dự Án Cao Nguyên HD-2D — Kiến Trúc Hệ Thống (`ARCHITECTURE.md`)

## 1. Tổng Quan Kỹ Thuật
Dự án HD-2D xây dựng nguyên bản 100% trên **Godot 4.7.2 (`gl_compatibility` / WebGL2 + Desktop)** theo chuẩn `godot-hd2d`, kết hợp **Zero-Repack Live Web Inspector (`http://127.0.0.1:8420`)** đọc trực tiếp tài nguyên sống từ ổ đĩa `d:\cao nguyen\` mà không đóng gói lại `.pck`.

---

## 2. Lõi Engine (`godot-hd2d` Core)

| Đường dẫn | Vai trò | Hợp đồng / Nhóm (Groups) |
| :--- | :--- | :--- |
| `project.godot` | Cấu hình `gl_compatibility`, lọc `Nearest` (`default_texture_filter=0`), shader globals (`wind_dir`, `wind_strength`, `wetness`, `water_level`, `night`, `rain`) | Scene gốc: `res://inspector/stage/stage_root.tscn` |
| `export_presets.cfg` | Cấu hình xuất nhân WebGL2 đơn luồng (`thread_support=false`, `script_export_mode=0`), loại trừ 6 thư mục nội dung khỏi `.pck` | Đầu ra: `inspector/web_engine/engine.html` |
| `hd2d/rig.gd` | Camera diorama (`FOV 21°`, `pitch 17°`), xoay quỹ đạo 360°, ánh sáng mặt trời/trăng, sương mù chiều sâu, mưa, cắt tầng cutaway | Gốc sân khấu 3D |
| `hd2d/core/gen.gd` | Lớp cơ sở `@tool` cho mọi prefab 3D thủ tục; tự dựng mesh con dưới `_gen` khi thay đổi `@export` | `_build(root)`, `_queue()`, `_xz_bounds(r)` |
| `hd2d/core/kit.gd` & `builder.gd` | Bộ vật liệu **4-tone hue-shifted ramps**, dựng khối `box` (`bottom = true` cho mái/mặt nghiêng), `prism`, `sprite` 3D | `1 unit = 32 texels` |
| `hd2d/core/tiltshift.gd` & `shaders/` | Hậu kỳ Tilt-Shift Bokeh DOF, bầu trời, mặt nước phản xạ phẳng, lá cây, bề mặt tương thích WebGL2 (NDC depth `[-1, 1]`) | Cấm `GPUParticles3D`, `Decal`, `FogVolume`, `instance uniform` |
| `hd2d/prefabs/terrain.tscn` | Địa hình `ArrayMesh` thuần GDScript nạp từ `*_recipe.gd` sống hoặc `.res` | `hd2d_terrain` (`set_live_recipe`) |
| `hd2d/prefabs/sprite_actor.tscn` | Nhân vật / hoạt ảnh sprite 2D nhận sáng 3D, bóng đổ tiếp đất & bóng nắng, hỗ trợ di chuyển `WASD` | `hd2d_focus`, `hd2d_preset` (`set_live_image`) |

---

## 3. Cây 6 Thư Mục Nội Dung Chuẩn (Live-Disk Click-to-View)

| Thư mục gốc | Loại tài nguyên lưu trữ | Định dạng chuẩn |
| :--- | :--- | :--- |
| `maps/` | Bản đồ hoàn chỉnh, công thức địa hình và dữ liệu mặt đất | `*.tscn`, `*_recipe.gd`, `*.res` |
| `characters/` | Nhân vật độc lập (prefab, script điều khiển, sprite sheet) | `*.tscn`, `*.gd`, `*.png` |
| `animations/` | Hoạt ảnh độc lập (metadata cắt frame/clip, sprite sheet, cảnh hoạt ảnh) | `*.anim.json`, `*.png`, `*.gd`, `*.tscn` |
| `models/` | Từng model 3D nhỏ độc lập: kiến trúc, nội thất, đạo cụ, cây cối (`models/<nhóm>/<tên>/`) | `*.tscn`, `*.gd`, `*.png` |
| `textures/` | Hình ảnh pixel art gốc, bảng màu 4-tone ramp, chất liệu bề mặt | `*.png`, `*.gd`, `*.tres` |
| `layers/` | Các lớp cảnh & khí quyển độc lập (tiền cảnh T0, hậu cảnh T4, mây, nước, sương, ánh sáng) | `*.tscn`, `*.gd`, `*.gdshader` |

---

## 4. Kiến Trúc Zero-Repack Live Web Inspector (`http://127.0.0.1:8420`)

| Thành phần | Đường dẫn | Chức năng & Giao thức |
| :--- | :--- | :--- |
| Máy chủ Đĩa Trực Tiếp | `inspector/server.py` (`start_inspector.bat` / `.ps1`) | Quét nóng 6 thư mục (`Cache-Control: no-store`); API `/api/health`, `/api/catalog`, `/api/bundle?path=...`, `/api/raw?path=...`, `/api/blueprint`, `/api/blueprint/save`, `/api/blueprint/export`, `/web_engine/*` |
| Giao diện Studio 3 Cột | `inspector/ui/{index.html,styles.css,app.js,blueprint_editor.js}` | Cây 6 thư mục + Hot-Reload `1.5s`, 4 chế độ xem (`3D HD-2D Stage`, `📐 Bản Vẽ Khối 3D`, `2D Pixel Loupe`, `Mã Nguồn File Gốc`), thanh tua hoạt ảnh, chỉnh `@export` sống, chỉnh khối 2.5D/3D & xuất vùng chỉ định sửa vào `inspector/edit_requests/` |
| Trình Nạp Sân Khấu Sống | `inspector/stage/{stage_root.tscn,stage_loader.gd,live_tscn.gd}` | Nhận lệnh qua `window.__cnCmdQueue` (`load_bundle`, `clear_stage`, `set_env`, `set_helpers`, `set_camera`, `set_layers`, `set_cutaway`, `set_anim`, `set_export`), nạp thẳng đĩa kèm `take_over_path()`, tự căn khung `AABB` |
| Nhân WebGL2 Tĩnh | `inspector/web_engine/{engine.html,engine.js,engine.wasm,engine.pck,.gdignore}` | Trình chạy Godot 4.7.2 WebGL2 rỗng nội dung (`engine.pck ~232 KB`, loại trừ 100% 6 thư mục nội dung) |

---

## 5. Hợp Đồng Khớp Nối & Quy Chuẩn Tỉ Lệ

| Hạng mục | Quy ước bắt buộc |
| :--- | :--- |
| Mật độ điểm ảnh | **`1 unit = 32 texels`**, lọc `Nearest` (tắt mipmap), tỉ lệ nguyên (`1x`), trục pixel luôn thẳng đứng |
| Gốc tọa độ & Hướng | `Origin (0, 0, 0)` đặt tại **tâm mặt đáy tiếp đất (`bottom-center`)**, mặt trước hướng về **`+Z`** |
| Tỉ lệ kích thước thực | Nhân vật cao `~2.0 u` (`64 px`) · Cửa đi `~1.9 u` · Bàn `~0.75 u` · Ghế `~0.45 u` |
| Hợp đồng Prefab 3D | Kế thừa `res://hd2d/core/gen.gd`, khai báo `@export` tường minh, cài đặt `footprint_world() -> Rect2` (trên mặt phẳng XZ) cho vật thể chiếm diện tích đất |


---

## 6. Truy Cập Điện Thoại / Mạng Ngoài

| Thành phần | Chi tiết |
| :--- | :--- |
| Chế độ mặc định `/` & Studio | Mở `/` mặc định vào **Minimal Mobile Play Mode** (`body.minimal-play-mode`, toàn màn hình `100vw × 100dvh`, tự mở `TruongCaoNguyen`, bật đủ 4 lớp `Macro/Items/Trees/Details` + `Nắng chiều`), ẩn toàn bộ thanh Studio để dùng trực tiếp trên điện thoại; thêm `?studio=1` để mở lại toàn bộ **Web Inspector Studio & Bản Vẽ Khối 2.5D/3D** |
| Khởi chạy | `BAT_NHANH_WEB_DT.bat` (1-click tự dọn cổng `8420`, bật server + tunnel + tự mở trình duyệt) hoặc `start_inspector.bat` / `.ps1` → `inspector/run_with_tunnel.py` (server `0.0.0.0:8420` + `cloudflared tunnel` tự thử lại tối đa 3 lần khi gặp `429`) |
| Bật nhanh trên Web | Nút `⚡ Bật ĐT` trên thanh tiêu đề & `⚡ Bật nhanh ĐT` trong cửa sổ `📱 Link ĐT` gọi `POST /api/tunnel/start` kèm nút `🌐 Mở Link` |
| Link mạng ngoài | Ghi vào `inspector/.tunnel_url` & `.tunnel_status.json` (đổi mỗi lần khởi chạy), xem nhanh qua `/api/tunnel` hoặc nút `📱 Link ĐT` |
| Tối ưu 4G | Gzip RAM-cache cho `web_engine/*` (`engine.wasm` 38 MB → ~10 MB); nội dung 6 thư mục luôn đọc thẳng đĩa (`no-store`) |
| Cảm ứng & Camera tự do | `rig.gd`: mặc định 1 ngón pan mặt đất tự do (`touch_mode = "pan"` / đảo sang `"orbit"` để xoay 360°, sửa đúng chiều lướt trái/phải); 2 ngón pinch zoom sát `3 u .. 260 u` (`cam.near = 0.12` khi zoom sát); mở khóa `pan_offset` `±180 u` & nút `🔍+`/`🔍−`; `WASD` đi chuyển tự do khi không có nhân vật |
| Lịch sử & RAM | Dọn sạch tác vụ nền trên `/` (tắt `blueprint_editor.js`, `fetchCatalog()`, `setInterval` poller, `requestAnimationFrame` clock khi không ở `?studio=1`; `visibilitychange` gửi `power_save` giảm còn 4 FPS khi ẩn tab; `📷 Cần chụp (36)` giải phóng DOM `innerHTML` khi đóng). Chạy [TAT_CHAY_NGAM_GIAI_PHONG_RAM.bat](file:///d:/cao%20nguyen/TAT_CHAY_NGAM_GIAI_PHONG_RAM.bat) để tắt sạch tiến trình `:8420`, `cloudflared`, `:4000` khi xong việc |
| Lưu ý vận hành | Trước khi khởi chạy lại, tắt hẳn server cũ trên cổng `8420` (Windows cho phép 2 tiến trình cùng bind → lỗi "Remote end closed") |

---

## 7. Hợp Đồng Bước 1 — Khung Khối Sát Tỉ Lệ Thực `1:1,100` (`maps/truong_cao_nguyen/`)

> **Giai đoạn hiện tại: Bước 3b-Dot1 (`S3b` đã qua thẩm định sâu Claude Opus 5.5 Deep Audit, chuẩn hóa kho ảnh thực địa vĩnh viễn, tái cấu trúc bởi Claude Sonnet 5.5 & Self-Fix V2 trên `KhungToaChuU`, `KhungToaThangTrai`, `KhungNhaXe`, `KhungBonCay`, `truong_cao_nguyen.tscn`, `NguoiTest1m7`; giữ 0 hoạt ảnh Bước 4 — Chờ lệnh kiểm tra).**
> Tham chiếu gốc: Sơ đồ mặt bằng màu (`917 × 489 px`) + 18 ảnh thực địa trong `file 360 độ/` (đã khử trùng).
> Hệ quy chiếu chuẩn: gốc sơ đồ `(px_0 = 490.0, py_0 = 240.0)`, tỉ lệ **`0.22 u/px`** (**`1.0 u = 1.0 m = 32 texels`**, khớp tỉ lệ thực tế `1 : 1,000 .. 1 : 1,200`), `+X` Đông, `-X` Tây, `+Z` Nam (về cổng chính), `-Z` Bắc.

### 7.1 Bảng Tọa Độ Khung Chuẩn Bước 1 (`y_ground = 0.0`)

| Phân khu (Màu sơ đồ) | Đường dẫn thành phần | Tọa độ thế giới `X` (`u`) | Tọa độ thế giới `Z` (`u`) | Cao độ / Quy cách Bước 1 |
| :--- | :--- | :--- | :--- | :--- |
| **Địa hình nền** | `maps/truong_cao_nguyen/truong_cao_nguyen_recipe.gd` | `-96.0 .. +96.0` (`192 u`) | `-46.0 .. +50.0` (`96 u`) | Phẳng `y = 0.0`; nền cỏ trong rào, đường nhựa Nam `Z=[+36.8..+44.5]` & đường chéo Y Wang phía Đông ngoài rào |
| **Hàng rào đen & Cổng tím** | `models/kien_truc/khung_cong_hang_rao/` | Đa giác 5 đỉnh: `(-84.0,-36.1)` → `(+62.9,-36.1)` → `(+82.9,+2.6)` → `(+82.5,+35.9)` → `(-84.0,+35.9)` | `166.9 × 72.0 u` | Tường rào chân xây + khung sắt cao `2.0 u`; **Nhà bảo vệ chữ A trắng** `X=[+19.2..+26.4], Z=[+32.2..+35.9]` tách cách trụ cổng Tây `2.8 u` (có cổng phụ sắt ở giữa); **Cổng chính trụ gạch thẻ mảnh (`3.05 u`) + bảng xanh thanh mảnh (`0.68 u`)** `X=[+29.2..+37.4], Z=+35.9` (tâm `+33.3`); cổng phụ Đông |
| **Tòa chữ U ngược 3 lầu (Cam)** | `models/kien_truc/khung_toa_chu_u/` (gốc đặt tại `(+33.45, 0, -11.45)`) | `+7.5 .. +59.4` (`51.9 u`) | `-26.2 .. +3.3` (`29.5 u`) | **3 lầu tái cấu trúc theo Opus 5.5 / Sonnet 5.5**: cầu thang chữ Y trung tâm `15` bậc (`Z: -7.15..-12.25`, vế giữa `2.90 m`, 2 vế bên `1.584 m`, khe `0.14 m`), 100% lan can inox song đứng, cửa xếp T1 `2.04 m`, sảnh kín T2 (`13×5` bông gió trắng + 2 cửa sổ `3×2`), cầu nối T3 kính `6×3` + 2 cột cờ + 8 cờ đuôi nheo trên biển trường, cửa sổ Bắc `2.5` `6×4` & dầm chữ T, 2 cầu thang đầu hồi (`SW`/`SE`) |
| **Tòa thẳng bên trái 3 lầu (Cam)** | `models/kien_truc/khung_toa_thang_trai/` (gốc đặt tại `(-11.1, 0, -11.55)`) | `-15.8 .. -6.4` (`9.4 u`) | `-26.4 .. +3.3` (`29.7 u`) | **Bố cục 7 nhịp bất đối xứng**: `bi=1` buồng thang Bắc (`Z_world=-20.025`), `bi=2..5` 4 phòng học băng ghế liền mạch, `bi=6` thang Nam (`Z_world=+0.825`); hốc thang sâu `3.85 m`, mái đón sảnh đua `1.62 m` 3 lớp rêu phong, T1 gạch xám viền đỏ `0.22 m` & cửa đồng |
| **Nhà xe mái che nối liền mạch (Vùng hồng)** | `models/kien_truc/khung_nha_xe/` (gốc đặt tại `(+30.7, 0, -15.8)`) | Polyline 3 đoạn liền mạch: `(-7.90,-31.40)` → `(+61.86,-31.40)` → `(+67.35,-20.78)` → `(+67.35,+1.80)` | Rộng Bắc & Xiên `4.50 u`, Đông `5.40 u` | **Mở thoáng biên Đông (bỏ tường giả)**, mái 2 dốc đối xứng (`y_eave=2.52`, `y_ridge=3.12`), cột thép mảnh trục giữa `X=67.35`, biển `"NHÀ XE"`, bục soát vé xám `Z=-3.85`, góc bảo vệ (bạt xanh/bàn gỗ/băng rôn trắng), bồn cây ĐB + vườn lá khô TB & rào gạch thấp ngói bò đỏ lưới B40 tối |
| **Sân gạch đỏ, Đường gạch đỏ khu Tây tuyến hở, Đường bê tông & Sân thể dục chữ L** | `models/san_bai/khung_san_duong/` (gốc `(0, 0, 0)`) | Toàn khuôn viên | Toàn khuôn viên | **Sân thể dục chữ L (`+0.18 u`, `X_COURT_EAST=-46.40`)**: nhánh ĐB `[-66.20..-46.40]×[-29.30..-9.20]`, đế Nam `[-80.00..-46.40]×[-9.20..+14.70]`, nền viền xanh dương (`pattern 11`) bọc **2 sân bóng chuyền xám (`#1` ĐB, `#2` TN)** & **1 sân bóng rổ cam đất (`san_bong_ro_cam`, ĐN)** + dốc Nam `[-65.50..-57.25]` + Cửa 2 Đông `[11.90..13.50]`; đường gạch lục giác khu Tây 6 đỉnh + nhánh ngang nối chính giữa Tây Tòa trái tại `Z=-11.55` |
| **9 Bồn cây bó vỉa bo tròn (Xanh lá)** | `models/san_bai/khung_bon_cay/` (gốc đặt tại `(+32.15, 0, +6.0)`) | `+1.3 .. +63.0` | `-23.5 .. +35.55` | Toàn bộ **9 bồn `G1..G9`** bo tròn góc mềm + **đảo tròn trung tâm**: lối đi sỏi rửa Bắc/Nam `1.48 m` + vành sỏi rửa `R=2.98 m` + vòi nước tưới cây, viền đất mùn `G5/G6` |

### 7.2 Hợp Đồng Bảng Vật Liệu Bước 1 (`textures/cao_nguyen/blockout_palette.gd`)
- `@tool`, `extends RefCounted`, KHÔNG dùng `class_name` (nạp chéo bằng `const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")`).
- Cung cấp `static func materials() -> Dictionary`, `func get_materials() -> Dictionary`, `static func clear_caches() -> void` dùng `surface.gdshader` 4-tone hue-shifted ramps chuẩn `32 texels/unit`:
  - Kiến trúc 3 lầu: `tuong_kem`, `tuong_kem_dam`, `cot_trang`, `gach_op_cam`, `mai_ngoi_do`, `kinh_cua`, `cua_xanh_xam`, `lan_can_sat`, `bac_tam_cap`
  - Hạ tầng & mặt sân: `gach_do_san`, `gach_do_loi_di`, `xi_mang_xam`, `nhua_duong`, `san_the_thao_xanh`, `vien_trang_san`, `bo_via_da`, `co_bon_cay`, `mai_nha_xe_hong`, `khung_thep_xam`, `bang_cong_xanh`, `tuong_trang_cong`, `hang_rao_sat`.

---

## 8. Khung Chuẩn Bị Bước 2 — Tách Item Độc Lập Đa Thư Mục, Tiếp Nhận Quét LiDAR/Scanner & Nội Thất Lớp Học + Cây Cối

### 8.1 Quy Chuẩn Tiếp Nhận Video/Ảnh Quét LiDAR (Scanner) & Ảnh Thực Địa
1. **Trích xuất thông số thực tế**: Từ video/mesh quét bằng camera có LiDAR (dạng 3D scanner) và bộ ảnh chụp đa góc của người dùng, đo kích thước bao thực tế `Rộng (X) × Sâu (Z) × Cao (Y)` theo chuẩn **`1.0 u = 1.0 m = 32 texels`** và trích xuất bảng màu 4-tone hue-shifted ramp sát chất liệu thật.
2. **Phân quyền nguyên bản 100%**: **Mỗi 1 item / 1 loài cây = 1 thư mục riêng biệt = 1 `Fresh Subagent` mới tinh** tạo độc lập từ đầu, kiểm tra xoay 360° riêng lẻ trực tiếp trên Web Inspector (`http://127.0.0.1:8420`, Zero-Repack) kèm vòng tự chụp OpenGL3 & `Self-Fix Pass >= 1`.
3. **Hợp đồng đặt tâm**: Đồ đặt sàn có `Origin (0, 0, 0)` tại **tâm mặt đáy tiếp đất (`bottom-center`)**, mặt chính hướng **`+Z`**; đồ treo tường/trần đặt tâm tại mặt lưng/điểm treo và ghi rõ `@export var mount_height` chuẩn.

### 8.2 Danh Mục 16 Item Nội Thất Lớp Học Đã Dựng Xong Ở Bước 2 (`models/noi_that_lop_hoc/<ten_item>/`)
Toàn bộ 16 item tĩnh (0 hoạt ảnh, mỗi item 1 folder riêng xem xoay 360° trực tiếp trên `http://127.0.0.1:8420`, bám sát 99 ảnh thực tế & 4 gói LiDAR `tu_lieu_thuc_te/`):

| Nhóm không gian | Thư mục Model Bước 2 (`models/noi_that_lop_hoc/...`) | Quy cách & Kích thước thực tế từ LiDAR (`1 u = 1 m = 32 texels`) |
| :--- | :--- | :--- |
| **1. Khu Bục Giảng & Mảng Tường Trước** | `buc_giang_lat_gach/`, `bang_xanh_viet_phan/`, `man_chieu_treo_tuong/`, `ban_giao_vien_khan_do/`, `ghe_go_giao_vien/`, `bang_noi_quy_co_thi_dua/` | Bục giảng gạch `40×40 cm` cao `0.17 u` vát góc `45°` nẹp đồng; bảng từ xanh `3.60 × 1.25 u` khung nhôm + tai móc + máng phấn; hộp màn chiếu bát giác `DA-LITE` `1.85 u` + dây kéo; bàn GV `1.20 × 0.64 × 0.75 u` phủ khăn nhung đỏ thẫm + rổ mây & sổ đầu bài; ghế gỗ gụ lưng cao `0.96 u` mặt cánh gián; bảng Nội quy + Bảng tin Thanh niên treo 4 cờ thi đua đỏ/vàng tua rua |
| **2. Khu Bàn Ghế Học Sinh** | `bo_ban_ghe_hoc_sinh/`, `chong_ghe_nhua_xanh/` | Bộ bàn ghế 2 chỗ khung sắt hộp xám liền băng ghế (`1.20 × 0.88 × 0.80 u`, mặt bàn gỗ vàng cao `0.74 u` có vách ngăn giữa, ghế băng cao `0.43 u` + tựa lưng nghiêng `10°`); chồng 12 ghế đẩu nhựa xanh chào cờ (`stack_count = 1..18`, cao `1.045 u`) |
| **3. Khu Trần, Quạt & Chiếu Sáng** | `quat_tran_3_canh/`, `quat_treo_tuong_senko/`, `bo_den_tuyp_led/` | Quạt trần 3 cánh trắng sải `1.40 u` viền bầu đồng nâu (tách sẵn node `Rotor`); quạt treo tường `SENKO` lồng đen 3 cánh cam đỏ `Ø 0.44 u` + 2 dây giật (tách sẵn `BladeRotor`); bộ máng đèn tuýp `1.22 u` hỗ trợ gắn tường/treo trần |
| **4. Khu Cửa, Tủ Góc Lớp & Vệ Sinh** | `tu_nhom_kinh_goc_lop/`, `ke_binh_nuoc_uong_inox/`, `thung_rac_dap_chan/`, `cua_so_rem_xam/`, `cua_chinh_lop_hoc/` | Tủ nhôm kính 3 tầng `0.72 × 0.34 × 1.02 u` cánh mở hé + cúp vàng & bằng khen trên nóc; kệ inox tròn + bình nước `Đani` 20L vòi đỏ & 2 ca inox (`cao 0.884 u`); thùng rác đạp chân xám–xanh `Dustbin` (`cao 0.42 u`); cửa sổ kính + song sắt chữ nhật so le + rèm xám 9 sóng cúc trắng (`1.42 × 1.65 u`); cửa chính 2 cánh xanh xám panô huỳnh khuyết góc + ô thoáng kính (`1.24 × 2.42 u`) |

### 8.3 Cây Thư Mục Đạo Cụ Sân Trường & Cây Cối Thực Địa (`models/dao_cu_san_truong/` & `models/cay_coi/`)
- **Bộ Kit Chung (`textures/cao_nguyen/flora_palette.gd`)**: Chứa 40 bảng màu vật liệu solid 4-tone, 23 họ tán lá `Nearest` chuẩn `32 px/u` và 11 hàm dựng hình học tĩnh dùng chung cho toàn bộ cây cối & đạo cụ sân trường (cache 1-frame trên `SceneTree.root` qua `_get_frame_cache()` có ép kiểu tĩnh đầy đủ, `0` `static var`, `0` rò rỉ RID, 100% tĩnh — 0 hoạt ảnh, tương thích WebGL2).
- **18 Đạo cụ sân trường tĩnh (`models/dao_cu_san_truong/<ten_item>/`)**: `ban_da_granito_san_truong/`, `bang_thong_bao_khung_inox/`, `bang_tin_mai_ton_san_truong/`, `be_nuoc_ngam_nap_ton_do/`, `cot_co_inox_san_truong/`, `cot_den_chum_4_cau/`, `cot_den_san_vuon_1_cau/`, `cot_luoi_bong_chuyen/`, `ghe_da_granito_san_truong/`, `hop_pccc_binh_chua_chay/`, `may_ban_nuoc_tu_dong/`, `may_loc_nuoc_hanh_lang/`, `rao_chan_di_dong_san_the_duc/`, `thung_rac_cong_cong_xanh/`, `tru_bong_ro/`, `tru_cuu_hoa_ngoai_troi/`, `xe_dap_hoc_sinh_nha_xe/`, `xe_may_hoc_sinh_nha_xe/` (gốc đáy `(0,0,0)`, hướng `+Z`, `footprint_world() -> Rect2`, `static func clear_caches()`).
- **20 Cây cối & bồn hoa tĩnh (`models/cay_coi/<ten_cay>/`)**: `bui_nguyet_que_cat_tia_tron/`, `bui_trac_bach_diep_cau/`, `cay_bo_tan_vom_vuon_tay/`, `cay_bong_mat_da_than_loi_di/`, `cay_cau_canh_hanh_lang/`, `cay_cau_vua_dau_hoi/`, `cay_da_re_banh_vuon_tay/`, `cay_mit_vuon_truong/`, `cay_muong_bong_mat_san_the_duc/`, `cay_sanh_co_thu_san_truong/`, `cay_sao_den_bong_mat/`, `cay_thong_bach_tan/`, `cay_trac_bach_diep_chop/`, `cay_tram_keo_hang_rao/`, `cay_xa_cu_re_banh_bon_cong/`, `chau_cay_bo_de_canh/`, `chau_cay_sanh_bonsai/`, `chau_hoa_giay_bonsai/`, `chau_su_trang_cay_kim_tien/`, `vien_cay_chuoi_ngoc_bon_hoa/` (lá cây dựng mảng đa diện/cross-card `bottom = true` nhận sáng 3D HD-2D, tĩnh 100%).

### 8.4 Lớp Demo Tĩnh & Đồng Bộ Kiến Trúc Loop 2/3 (`maps/lop_hoc_mau/` & `maps/truong_cao_nguyen/`)
- **Phục hồi độ nét Loop 2 trên bề mặt sân (`khung_san_duong.gd`, `blockout_palette.gd`, `truong_cao_nguyen_recipe.gd`, `khung_bon_cay.gd`)**: Phục hồi mặt sân bê tông phong hóa Loop 2 (`#3c414a..#8d9090`, `bump=0.22`, ramp4 rời rạc), sân bóng chuyền xanh royal rực nét, rãnh gạch vỉa hè & gạch đỏ sân trường ấm rõ rãnh (`["#964b34", "#bc6345", "#d47956", "#e6926c"]`, vữa `["#66574f", "#7e6c62", "#968276"]`, `bump=0.45`), cỏ & tường sơn mịn đúng chất HD-2D sắc nét, giữ 0 vạch trắng sân đỏ, `KhungNhaXe` nối liền mạch, lối đi Tây 6 điểm mở thông.
- **Lớp học mẫu tĩnh + Nhân vật đi bộ (`maps/lop_hoc_mau/{lop_hoc_mau.tscn, lop_hoc_mau_shell.gd}`)**: Lắp ghép hoàn chỉnh 16/16 item nội thất từ `models/noi_that_lop_hoc/` cùng vỏ phòng `6.0 × 8.0 × 3.4 u` và nhân vật `NguoiTest1m7` tại `(0.0, 0.10, 3.45)` (`_in_classroom` khóa biên phòng `[-3.15,3.15]×[-3.15,3.85]`, hỗ trợ cao độ bục giảng `0.27 u` / nền `0.10 u`) ở trạng thái 100% tĩnh.

### 8.5 Giai Đoạn S3b — Bản Tổng Thể Sạch Đồ Chắc Chắn, 36 Góc Cần Chụp & Tối Ưu RAM (`maps/truong_cao_nguyen/truong_cao_nguyen.tscn`, `inspector/`)
- **Bản tổng thể `S3b` (sạch đồ ngẫu nhiên, chờ ảnh 36 góc thực địa)**: Loại bỏ toàn bộ cây cối/đạo cụ từng đặt ngẫu nhiên; chỉ giữ **16 item khóa chặt hình học/ảnh thật** (`2` trụ bóng rổ `TruBongRo_Bac/Nam`, `2` bộ cột lưới bóng chuyền `CotLuoiBongChuyen_DongBac/TayNam`, `CotCoInox_LeDaiTrungTam`, `2` bụi nguyệt quế `BuiNguyetQue_G8/G9`, `4` xe máy + `4` xe đạp trong khoang có mái che `KhungNhaXe`; `load_steps=16`, tĩnh 100%, `0` lỗi tải/WebGL2/cầu thang).
- **Sửa khu giữa Tòa U & Va chạm `NguoiTest1m7`**: Khóa kín vách sau sảnh Tầng 2 (`Z=-3.87..-3.65`), mở thông buồng thang Lầu 2–3 rộng đủ `[-3.174..+3.174]`, xóa vách chắn giả Lầu 3 (`-5.45`), dứt điểm Z-fighting trần Lầu 3 (`z_spans_ceil` tách né `-6.85..-6.55`, dùng `pattern 11` mịn), lan can inox 3 thanh ngang, và thêm `_clamp_campus_walk_xz` + `teleport_xyz` + `power_save` (`Engine.max_fps = 4/60`).
- **Tính năng `📷 Cần chụp (36)` & Chế độ `0-Background-RAM` (`inspector/`)**:
  - `inspector/ui/photo_requests_36.json` + `shots/photo_requests/g01..g36.jpg` (sinh 1 lần từ `scratch/render_36_photo_requests.gd`), phục vụ qua `GET /api/photo_requests` và `GET /shots/photo_requests/<file>`.
  - Trên `/` mặc định: không nạp `blueprint_editor.js`, không gọi `fetchCatalog()` / `setInterval` / `requestAnimationFrame` ngầm; bấm `☰ -> Tiện ích -> 📷 Cần chụp (36)` mở danh sách lazy-load có lọc 6 khu + nút **`📍 Tới góc này`** bay tới đúng góc trên sân khấu + đánh dấu `✅ Đã chụp`, đóng lại xóa rỗng DOM để giải phóng ngay RAM ảnh; kèm `TAT_CHAY_NGAM_GIAI_PHONG_RAM.bat` tắt hết tiến trình nền khi xong.
  - Bổ sung **`AGENTS.md` §9 (Quy Tắc Tiết Kiệm Token Đọc)**: ghép ảnh lưới `1280×720` cho subagent `flash` đọc, đọc code theo lát cắt `60–100` dòng, đẩy kiểm tra hàng loạt sang `0-Token Python`.

### 8.6 Kho Ảnh Thực Địa Chuẩn Vĩnh Viễn & Thông Số Sau Thẩm Định Đợt 1 (Opus 5.5 Deep Audit + Sonnet 5.5 Rebuild + Self-Fix V2)

#### A. Cấu Trúc Kho Ảnh Thực Địa Chuẩn (`tu_lieu_thuc_te/kho_anh_thuc_dia_chuan/`)

| Thành phần đường dẫn | Quy cách lưu trữ & kiểm chứng |
| :--- | :--- |
| `00_anh_goc_nguyen_ban/dot_01_2026-12-08/` | Lưu nguyên bản byte-for-byte **18 ảnh JPEG gốc** (`2048×1536`) của Đợt 1 (`2026-12-08`) |
| `01_phan_loai_theo_khu_vuc/{01..05}` | Phân loại theo 5 khu (`01_toa_chu_u_sanh_va_thang_giua`, `02_toa_chu_u_hanh_lang_hai_canh`, `03_toa_3_tang_ben_trai`, `04_san_truong_bon_hoa_ghe_da`, `05_nha_xe_lien_mach`) theo chuẩn `dot<NN>_p<MM>_<GXX>_<slug>.jpg` |
| `INDEX_ANH_THUC_DIA.json` & `INDEX_ANH_THUC_DIA.md` | Mục lục tra cứu đầy đủ: **kiểm chứng SHA-256**, độ phân giải, dung lượng, mã góc (`G01..G36`), vị trí đứng & hướng nhìn thực tế ở tầm mắt `1.70 m` |

#### B. Thông Số Kiến Trúc Chuẩn Đợt 1 (Sau Thẩm Định **Claude Opus 5.5** & Tái Cấu Trúc **Claude Sonnet 5.5** + Self-Fix V2)

| Phân khu / Tệp | Thông số chuẩn đã chốt (`1 u = 1 m = 32 texels`) | Trạng thái |
| :--- | :--- | :---: |
| **Tòa chữ U** (`models/kien_truc/khung_toa_chu_u/`) | Cầu thang chữ Y trung tâm `15` bậc (`Z: -7.15..-12.25`), vế giữa `2.90 m`, 2 vế bên `1.584 m`, khe giếng thang `0.14 m`, **100% lan can inox song đứng**; cửa xếp T1 mở giữa `2.04 m`; phòng sảnh kín tầng 2 trên mái Portico (**`13×5` bông gió trắng** + 2 cửa sổ `3×2`); cầu nối tầng 3 cửa kính **`6×3`** nhìn ra **2 cột cờ Đảng/Tổ quốc + 8 cờ đuôi nheo** trên biển trường; cửa sổ Bắc `2.5` **`6×4`** & dầm chữ T; đóng kín cửa sổ lồi SW/SE F2–F3, lát nền be 2 cánh | `[⏳]` |
| **Tòa 3 tầng trái** (`models/kien_truc/khung_toa_thang_trai/`) | **Bố cục 7 nhịp bất đối xứng**: `bi = 1` buồng thang Bắc tại `Z_world = -20.025`, `bi = 2..5` 4 phòng học băng ghế liền mạch, `bi = 6` thang Nam tại `Z_world = +0.825`; hốc thang sâu **`3.85 m`**, mái đón sảnh đua **`1.62 m` 3 lớp rêu phong**; T1 lát gạch xám viền đỏ `0.22 m`, cửa đồng & mái hiên ngói đỏ | `[⏳]` |
| **Nhà xe liên mạch** (`models/kien_truc/khung_nha_xe/`) | **Mở thoáng biên Đông (bỏ tường giả)**, mái 2 dốc đối xứng (`y_eave = 2.52`, `y_ridge = 3.12`), hàng cột thép mảnh trục giữa **`X = 67.35`** + biển **`"NHÀ XE"`** + bục soát vé xám lùi sâu **`Z = -3.85`** + góc trực bảo vệ (bạt xanh / bàn gỗ / băng rôn trắng bên trái) + bồn cây uốn lượn Đông-Bắc + vườn lá khô Tây-Bắc & rào gạch thấp ngói bò đỏ **lưới B40 tối** | `[⏳]` |
| **Sân trường, Đảo tròn & Nhân vật** (`khung_bon_cay.gd`, `truong_cao_nguyen.tscn`, `characters/`) | Lối đi sỏi rửa Bắc/Nam **`1.48 m`** + vành sỏi rửa **`R = 2.98 m`** + vòi nước tưới cây; cây hoa trồng trực tiếp không chậu gốm (**`show_pot = false`**); **xóa sạch 4 thùng rác xanh 240L đặt lộn**, thay bằng hệ máy lọc nước thực tế (**`dark_side_body`**); đồng bộ **`NguoiTest1m7` leo đủ 5 cầu thang** | `[⏳]` |
| **Web Inspector Đợt 1** (`photo_requests_36.json`, `app.js`) | Đánh dấu `captured_dot1: true` cho 16 góc phủ (`g01, g02, g04, g06–g09, g14–g17, g21–g22, g33–g35`), huy hiệu `Đợt 1` & lọc `"Chưa chụp (20)"` | `[⏳]` |

### 8.7 Thẩm Định & Tái Cấu Trúc Khu Phía Tây Đợt 2 (`dot_02_2026-12-09` — 14 Ảnh Thực Địa + `Map Mới` Canva `U11` + Self-Fix V3)

| Hạng mục / Tệp | Thông số chuẩn đã chốt từ Thực Địa Đợt 2 & Opus 5.5 (`1 u = 1 m = 32 texels`) | Trạng thái |
| :--- | :--- | :---: |
| **Kho ảnh Đợt 2** (`kho_anh_thuc_dia_chuan/`) | Sao lưu `00_anh_goc_nguyen_ban/dot_02_2026-12-09/` (`15` file SHA-256), phân loại vào `06_san_the_duc_va_khu_phia_tay/` & `03_toa_3_tang_ben_trai/`, xuất `DOT2_OPUS_AUDIT_SPEC.json/.md` (đánh số `#06..#21` trên bộ 50 góc) | `[⏳]` |
| **Sân thể dục & Đường gạch khu Tây** (`models/san_bai/khung_san_duong/`) | **Xóa 100% dốc bê-tông Nam, đoạn đường đỏ đỉnh Bắc & lát bê-tông chia ô khu Tây (`X < -6.85`)**; dựng **Con Đường Màu Xám Chữ L** (`[-70.30..-62.20]×[14.70..29.85]` + `[-70.30..-30.10]×[23.90..29.85]` + tai Nam & dải nối `-6.85`) thành **đường mòn đất nện đồng màu phẳng sạch (`0` lát gạch/chia ô, `0` bó vỉa)** tách dải cỏ `1.85 m` với đường gạch; gộp nền Tây thành 1 mặt shader hòa mép mượt (`WEST_GROUND_BLEND_SHADER_CODE`, xóa 44 đa giác rời rạc); sân Tây sơn xanh dương, sân bóng rổ & sân Bắc bê-tông xám trần vạch trắng `0.06 m` | `[⏳]` |
| **Mặt Tây & Hồi Bắc Tòa trái** (`models/kien_truc/khung_toa_thang_trai/`) | Mái hắt đỏ-cam liên tục T1/L2 ôm vòng sang nửa Tây hồi Bắc (`x_split=-0.45`); nửa Đông hồi Bắc ốp **gạch thẻ đỏ-nâu trần ~45% tới đỉnh mái** + ống PVC xám + 3 bàn gỗ cũ; nửa Tây hồi Bắc **6 ô cửa vuông viền chỉ nổi trắng**; 100% cửa sổ Tây bọc chỉ nổi trắng `0.12×0.065 m`; dời cửa sắt xếp + 2 bục gạch đỏ về khoang Nam `bi=6` (`Z_world=+1.18`); bể nước xây nổi nắp viền đỏ (`Z_world=-9.8..-7.9`) + cục nóng điều hòa L2 | `[⏳]` |
| **Đạo cụ & Cây xanh khu Tây** (`models/dao_cu_san_truong/`, `cay_coi/`, `truong_cao_nguyen.tscn`) | Nâng tổng số primary scenes lên **`64/64`**: tạo mới `mo_neo_cap_dien_be_tong/` (cáp chéo `55°` lên trụ điện `15.05 m`), nâng cấp `tru_bong_ro` khung ống thép trắng + đối trọng bê-tông, `cot_luoi_bong_chuyen` cột mảnh băng trắng căng ngang Đông-Tây (`rot_y=0`), `cay_mit_vuon_truong` 3 quả mít ô-liu sát thân, rào Tây trụ bê-tông xám song sắt xanh rêu, 3 đèn cầu trắng + 62 cây/bụi khu Tây (`0` ghế đá ven sân bóng rổ, `min_path_dist >= 2.20 m`) | `[⏳]` |

### 8.8 Cập Nhật Sân Chữ U (`10–11/12`) & Đóng Gói & Tối Ưu Đám Mây — Cloud Ultra V7 (`3d7e903`, Run `#49062140496`, `0%` CPU Máy Local)

| Hạng mục / Tệp | Quy cách kỹ thuật & Cơ chế tối ưu Cloud Ultra V7 (`3d7e903`, Run `#49062140496`) | Trạng thái |
| :--- | :--- | :---: |
| **Cập nhật Sân U & 85 Cây (`10–11/12`)** (`khung_toa_chu_u.gd`, `khung_san_duong.gd`, `khung_bon_cay.gd`, `truong_cao_nguyen.tscn`, `nguoi_test_1m7.gd`) | 2 ô gốc cây sanh sân gạch đỏ, bồn chữ L hành lang Tây + bàn đá tròn (`_build_scan_round_table`) + 5 ghế đá Đông + bảng tin `rose_center_panel` + 2 chậu sứ kim tiền, vách bông gió tam giác & cổng tháp nhịp cuối Đông U (`IMG_71711`), dải đất hạ cốt Đông U (`3a76705be9`), khóa sổ `85` cây lớn & lấy mẫu cao độ thật cho `NguoiTest1m7` | `[⏳]` |
| **Cloud AOT Baker 7 Tầng & Khôi phục Early-Z / `RGBA8` LUT** (`tools/ultra_bake/bake_ultra_campus.gd`, `baked_surface.gdshader`, `baked_west_ground.gdshader`, `ultra_height_proxy.gd`) | Nướng 100% trên GitHub Actions (`ubuntu-latest`): xóa `discard;` chết (`water_level = -1000.0`) khôi phục **Hardware Early-Z**, bỏ `cotangent()`/`dFdx`/`dFdy`, giữ đúng 3 user varyings (`flat v_r5`, `flat v_r6`, `v_wpos_up`); đổi `palette_lut.res` từ `512×7 RGBAF` sang **`512×8 RGBA8` (`17 KB`)** (`0%` float texture trên WebGL2); `_is_gate_mesh()` giữ tam giác `>= 0.005m` đẩy tier `"struct"` (`68m`) giữ nguyên nét chữ `TRƯỜNG THPT THỰC HÀNH CAO NGUYÊN`; HLOD `10m`, `KEEP_OF_9=1, GROW=1.62`, `TIER=68/22/10m`; `FLAG_COMPRESS` nén `index.pck = 21.41 MB` | `[⏳]` |
| **Runtime V7, Chặn DPR Tràn Pixel & Smoke Test CI** (`web_shell_ultra.html`, `ultra_standalone_boot.gd`, `web_boot_smoke_test.py`) | `ultra_standalone_boot.gd` khóa cố định `Environment` (`AMBIENT_SOURCE_COLOR`, `RADIANCE_SIZE_32`, `PROCESS_MODE_INCREMENTAL`) để chuyển `1.0x <-> 0.60x` không recompile shader; shadow `46/32/22m`, `cam.far` `165/128/96m` khi đi bộ (`320m` khi Toàn Cảnh/Benchmark); mobile mặc định `0.60x`; kẹp `InputEventScreenDrag` `[-60, 60]`; đóng băng `_actor` trong lúc bật `batch_size=24`; `web_shell_ultra.html` ép `devicePixelRatio = 1.0` (mobile) / `<= 1.25` (desktop) + CSS `image-rendering: pixelated; crisp-edges`. **Live Web (`https://knguyenminh856-bit.github.io/cao-nguyen-/`)**: đạt **`56 FPS (17.9 ms)`** ở `1.0x` (gấp **`2.07x`** V6 `27 FPS`), nạp lạnh `~28–30s` (từ `>60s`), `0` lỗi console/WebGL2. **Headless Chromium SwiftShader (`web_boot_report.json`)**: **`ok = true`, `7,948 ms`** (`staged_ms=6862`, nhanh hơn **`2.27x`** V6 `18,070 ms`), `0` lỗi | `[⏳]` |
| **Gói Phân Phối Release `ultra-latest`** (`postprocess_web_ultra.py`, `.github/workflows/ultra_optimize_package.yml`) | Tắt `MSAA`/`SubViewport` thừa/`TiltShift` screen-copy (`0` blit); xuất `CaoNguyen-Web-Ultra.zip = 30.03 MB` (`index.pck = 21.41 MB`) và `CaoNguyen-Win64-Ultra.zip = 56.45 MB` tại **Link Public 1-chạm**: `https://github.com/knguyenminh856-bit/cao-nguyen-/releases/tag/ultra-latest` | `[⏳]` |

#### Bảng Benchmark Cloud Ultra V7 (`3d7e903`, Run `#49062140496`, OpenGL3 `1280×720` & Live Web)

| Chỉ số đo kiểm (6 Camera OpenGL3 `1280×720` & WebGL2) | Trước tối ưu / V6 | Sau tối ưu Cloud V7 (`3d7e903`) | Hệ số cải thiện |
| :--- | :--- | :--- | :---: |
| `Live Web GitHub Pages (1.0x)` | V6: `27 FPS`, nạp lạnh `>60s` | **`56 FPS` (`17.9 ms`), nạp lạnh `~28–30s`** | **`2.07x` FPS** (`0` lỗi WebGL2) |
| `Headless Chromium SwiftShader Boot` | V6: `18,070 ms` (`staged_ms=16721`) | **`7,948 ms` (`ok = true`, `staged_ms=6862`)** | **`2.27x` nhanh hơn V6** |
| `Scene Load & Build (CPU)` | Before: `16,484.6 ms` | **`373.8 ms`** | **`44.1x` nhanh hơn** |
| `First Frame Ready` | Before: `~17,242 ms` | **`6,896.9 ms`** | **`2.5x`** |
| `Scene Nodes` | `598` | **`195`** | **`3.1x`** |
| `Draw Calls / frame` | `1,069` | **`145` (`0.60x`: `142`, Góc 06: `10.6x`)** | **`7.4x / 7.5x`** |
| `Primitives / frame` | `1,975,591` | **`411k` (`0.60x`: `401k`)** | **`4.80x / 4.93x`** |
| `FPS Cloud Runner (1.0x Sắc Nét)` | `447.2 ms` (`2.24 FPS`) | **`94.14 ms` (`10.62 FPS`)** | **`4.75x`** |
| `FPS Cloud Runner (0.60x Siêu Tốc)` | `447.2 ms` (`2.24 FPS`) | **`72.39 ms` (`13.81 FPS`)** | **`6.17x`** (Góc 04: **`7.46x`**) |
| `VISUAL_MAGENTA_CHECK` | `0.000000` | **`0.000000`** | **`0` shader/texture/script error** |
