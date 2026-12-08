# HIẾN PHÁP & QUY TẮC LÀM VIỆC DÀI HẠN — DỰ ÁN CAO NGUYÊN

Tài liệu này là **luật bắt buộc (Always-On Workspace Rules)** cho Agent Chính và toàn bộ Subagent làm việc trong `d:\cao nguyen`. Mọi tác vụ phải tuân thủ tuyệt đối không ngoại lệ.

---

## 1. Quy Tắc Bắt Buộc Tự Chụp Ảnh & Tự Sửa Ít Nhất 1 Lần Cho Mọi Task

1. **Cấm bàn giao mù & Cấm tự ý tuyên bố "Hoàn thành xong luôn":**
   - Không bao giờ được giao một tính năng/tài nguyên khi chưa nhìn ảnh render thực tế, và không tự đánh dấu là đã hoàn tất dứt điểm (`[x] Verified Done`) trước khi người dùng xác nhận.
2. **Giai đoạn 1 — Tự Chụp Ảnh & Tự Sửa Bắt Buộc Ngay Trong Mỗi Task (`Self-Fix Pass >= 1`):**
   Mọi task tạo mới hoặc chỉnh sửa model, texture, hoạt ảnh, nhân vật, lớp cảnh hay bản đồ đều **BẮT BUỘC** phải hoàn tất vòng lặp tự kiểm tra trực quan sau trước khi bàn giao cho người dùng:
   - **Bước 1.1 (Dựng bản nháp):** Hoàn thiện mã nguồn/tài nguyên chạy sạch lỗi kỹ thuật trên Godot headless & Live Stage.
   - **Bước 1.2 (Tự chụp ảnh thực tế đa góc độ):** Chạy `Godot_v4.7.2-stable_win64_console.exe --rendering-driver opengl3` với `--shot=<scratch_path>.png` chụp ít nhất 2–4 góc nhìn thực tế (chính diện, góc nghiêng 3/4, mặt sau, cận cảnh chi tiết). Lưu ảnh tạm vào `scratch/` của phiên (tuyệt đối không để ảnh rác trong 6 thư mục dự án, và xóa `.godot` nếu phát sinh).
   - **Bước 1.3 (Tự đọc ảnh & Bắt lỗi nghiêm khắc):** Dùng `read_file` đọc trực tiếp từng ảnh PNG vừa chụp để soi lỗi hiển thị, sai tỉ lệ/bố cục sơ đồ, hở mặt đáy/mái, lệch vị trí khớp nối, sai chất liệu thật, màu loang bẩn hoặc chi tiết tự bịa sai thực tế.
   - **Bước 1.4 (Bắt buộc tự sửa ít nhất 1 lần):** Giao subagent thực hiện **ít nhất 1 lượt tự sửa (`Self-Fix Pass`)** để khắc phục toàn bộ lỗi/điểm chưa sát vừa soi được, sau đó **chụp lại ảnh mới và đọc lại (`read_file`)** xác nhận đã đạt mới được phép bàn giao Bản Chính Thức ở trạng thái **`[⏳ Đã xong bản chính thức (đã qua tự chụp & sửa) — Chờ lệnh kiểm tra]`**.
3. **Giai đoạn 2 — Vòng Lặp Kiểm Tra Tương Tác & Video Chuyên Sâu (Khi người dùng nói `"bắt đầu kiểm tra"`):**
   - Khi có lệnh **`"bắt đầu kiểm tra"`**, mở thực tế trên Web Inspector / trình duyệt, quay video chuyển động, kiểm tra xoay 360°, cảm ứng, từng hoạt ảnh và chế độ sáng (Golden / Night / Rain). Nếu phát hiện lỗi -> giao subagent mới sửa -> chụp/quay kiểm tra lặp lại cho đến khi đạt chuẩn 100% mới chuyển sang `[x] Đã kiểm tra xong`.

---

## 2. Quy Tắc Web Inspector Đọc Trực Tiếp File Gốc Từ Máy & Cây Thư Mục Chuẩn

1. **Xem trực tiếp từ ổ đĩa (`Zero-Repack` & `Zero-Duplicate`):**
   - Toàn bộ tài nguyên của dự án phải kiểm tra độc lập được trên **Web Inspector (`http://127.0.0.1:8420`)** bằng cách chiết xuất và đọc **trực tiếp từ file trên máy (`d:\cao nguyen\...`)**.
   - **Cấm đóng gói lại (`.pck`):** Không bao giờ nhét tài nguyên nội dung (`maps/`, `characters/`, `animations/`, `models/`, `textures/`, `layers/`) vào gói `.pck` tĩnh mỗi khi thêm/sửa file. Nhân WebGL2 chỉ đóng vai trò trình chạy engine, đọc thẳng file sống từ ổ cứng qua local server.
   - **Cấm tạo lại / làm giả:** Không được dựng lại bản sao giả lập bằng HTML/Canvas/Three.js tách biệt khỏi file thật của dự án; Web Inspector phải hiển thị trực tiếp chính file `.tscn`, `.gd`, `.png`, `.gdshader`, `.anim.json` trên máy.
2. **Kiểm tra độc lập từng thành phần:**
   - Phải xem riêng lẻ được từng model nhỏ, từng chi tiết, từng texture, từng lớp cảnh, từng hoạt ảnh (có tua từng frame, chỉnh FPS, play/pause), từng nhân vật và từng bản đồ.
3. **Phân chia 6 thư mục nội dung chuẩn (Click-to-View, không cần sắp xếp lại):**
   - `maps/` — Các bản đồ và địa hình (`*.tscn`, `*_recipe.gd`, `*.res`)
   - `characters/` — Nhân vật (`*.tscn`, `*.gd`, sprite `*.png`)
   - `animations/` — Hoạt ảnh độc lập (`*.anim.json`, sprite sheets `*.png`, script chuyển động `*.gd` / `*.tscn`)
   - `models/` — Từng model 3D nhỏ, kiến trúc, nội thất, đạo cụ, cây cối (`models/<nhóm>/<tên_model>/`)
   - `textures/` — Hình ảnh pixel art, bảng màu 4-tone ramp, chất liệu bề mặt (`*.png`, `*.gd`)
   - `layers/` — Các lớp cảnh/khí quyển độc lập: tiền cảnh T0, hậu cảnh T4, bầu trời, mặt nước, sương mù, ánh sáng, thời tiết (`*.tscn`, `*.gd`, `*.gdshader`)

---

## 3. Quy Tắc Phân Quyền Agent & Tạo Mới Nguyên Bản 100%

1. **Agent Chính (Main Coordinator) — CHỈ Xác Nhận & Điều Phối:**
   - Agent chính **tuyệt đối không** trực tiếp tham gia viết code, không trực tiếp dựng model/mesh, không trực tiếp vẽ hình/texture hay làm shader.
   - Agent chính chỉ đảm nhận nhiệm vụ: phân tích yêu cầu, chia nhỏ tác vụ, khởi tạo subagent, **xác nhận thông tin** (đọc kiểm tra kết quả, rà soát tính tương thích), cập nhật trạng thái quản trị (`ARCHITECTURE.md`, `TASKS.md`), và đảm bảo mọi bộ phận kết nối thông suốt.
2. **Mỗi Chi Tiết Nhỏ = 1 Subagent Mới Tinh (`Fresh Subagent`) & Làm Mới Hoàn Toàn:**
   - Mỗi model nhỏ, mỗi hình ảnh, mỗi texture, mỗi hoạt ảnh, mỗi lớp (`layer`) bắt buộc phải do **một subagent được gọi mới hoàn toàn (`invoke_subagent`)** thực hiện độc lập từ đầu.
   - Cấm tái sử dụng tài nguyên demo cũ hoặc gộp nhiều tài nguyên không liên quan vào chung một ngữ cảnh subagent đã dài.

---

## 4. Quy Tắc Bám Sát Skill Tuyệt Đối

Mọi Subagent trước khi bắt tay vào làm bắt buộc phải đọc `SKILL.md` và tài liệu `references/` của skill liên quan:
- **`godot-hd2d`**:
  - Tỉ lệ chuẩn duy nhất: **`1 unit = 32 texels`**, lọc `Nearest` (không mipmap), tỉ lệ nguyên (`integer scale`), pixel luôn thẳng trục.
  - Vật liệu kiến trúc/đồ vật dùng **4-tone hue-shifted ramps** (tối ngả xanh tím lạnh, sáng ngả kem ấm), mặt nghiêng/mái đua nhìn từ góc thấp phải bật `bottom = true`.
  - Tương thích 100% **`gl_compatibility` / WebGL2** (cấm dùng `GPUParticles3D`, `Decal`, `FogVolume`, `instance uniform`; nhánh chuẩn NDC depth `[-1, 1]` trên Compatibility).
- **`motion-design`**: Mọi hoạt ảnh nhân vật, vật thể và chuyển động camera phải tuân thủ nguyên lý timing, easing, anticipation và secondary motion có chủ đích.
- **`notebooklm-context-sync`**: Đồng bộ kiến trúc và tiến độ qua `ARCHITECTURE.md` và `TASKS.md`.

---

## 5. Quy Tắc Hợp Đồng Khớp Nối & Bền Vững Dài Hạn (Long-Term Hygiene)

1. **Hệ quy chiếu thống nhất (để ghép các phần độc lập không bị lệch):**
   - Gốc tọa độ `Origin (0, 0, 0)` của mọi model/nhân vật đặt tại **tâm mặt đáy tiếp đất (`bottom-center`)**, mặt trước hướng về **`+Z`**.
   - Quy chuẩn kích thước thực: nhân vật cao `~64 px = 2.0 u`, cửa đi cao `~1.9 u`, bàn cao `~0.75 u`, ghế cao `~0.45 u`.
   - Mọi prefab kế thừa `res://hd2d/core/gen.gd` phải có `@export` rõ ràng và hàm `footprint_world() -> Rect2` nếu chiếm diện tích mặt đất.
2. **Chống trôi ngữ cảnh (Context-Rot Prevention):**
   - Ghi nhận trạng thái ngắn gọn dạng bảng trong `TASKS.md` với 3 mức: `[ ] Chưa làm`, `[⏳] Chờ kiểm tra`, `[x] Đã kiểm tra xong`.
   - Khuyến nghị `/compact` hoặc tạo phiên mới khi cuộc trò chuyện kéo dài, lấy `AGENTS.md`, `ARCHITECTURE.md`, `TASKS.md` làm nguồn sự thật duy nhất.

---

## 6. Quy Tắc Chỉ Làm Trong Vùng Chỉ Định (`Designated-Zone Scope Rule`)

1. **Tôn trọng tuyệt đối phạm vi khoanh vùng của người dùng:**
   - Khi người dùng khoanh vùng và xuất yêu cầu sửa từ **Bản Vẽ Khối 2.5D/3D (`inspector/edit_requests/latest_request.json` & `latest_request.md`)** hoặc chỉ định phân khu sửa trong lời nhắc, Agent Chính và mọi Subagent **CHỈ ĐƯỢC PHÉP** thay đổi tài nguyên/tọa độ nằm trong đúng `scope_zones` và danh sách mục được chỉ định.
2. **Cấm sửa tràn ra ngoài vùng chỉ định:**
   - Nghiêm cấm tự ý xê dịch, đổi kích thước, đổi cao độ, đổi màu vật liệu hoặc chỉnh sửa các công trình, lớp cảnh hay địa hình nằm ngoài vùng chỉ định. Nếu phát hiện ràng buộc khớp nối liên vùng cần mở rộng phạm vi, phải báo cáo rõ cho người dùng xác nhận trước khi sửa.

---

## 7. Quy Tắc Quy Trình Xây Dựng 4 Bước Bắt Buộc (`4-Step Staged Production Pipeline`)

Mọi bản đồ và cụm cảnh mới phải triển khai tuần tự theo đúng **4 bước** dưới đây; nghiêm cấm đốt cháy giai đoạn (không nhồi chi tiết vụn hay hoạt ảnh phức tạp khi bước trước chưa chốt, và mỗi bước đều phải qua vòng tự chụp & tự sửa `Self-Fix Pass >= 1` ở Mục 1):

1. **Bước 1 — Dựng Khung Khối Sát Với Tỉ Lệ (`Scale-Accurate Blockout`):**
   - Dựng mặt bằng địa hình nền và khung khối thô (blockout/massing) bám sát kích thước, cao độ, khoảng cách và tỉ lệ thực tế (`1 unit = 32 texels`, nhân vật `~2.0 u`, cửa `~1.9 u`, gốc đáy `(0, 0, 0)`, hướng `+Z`).
   - Chưa làm chi tiết nhỏ hay hoạt ảnh; mục tiêu duy nhất là khóa chuẩn bố cục không gian và tỉ lệ tổng thể.
2. **Bước 2 — Tạo Model Chi Tiết Cho Từng Item Riêng Thành Nhiều Folder (`Modular Per-Item Models`):**
   - Bám theo kích thước khung đã chốt ở Bước 1, tách riêng từng công trình và từng item/đạo cụ thành các model chi tiết độc lập, tổ chức thành **nhiều thư mục riêng biệt** (`models/<nhóm>/<tên_item>/`).
   - Mỗi item do 1 `Fresh Subagent` tạo mới độc lập và kiểm tra riêng lẻ được trực tiếp trên Web Inspector.
3. **Bước 3 — Ghép Bản Demo Cơ Bản Ít Hoạt Họa (`Minimal-Animation Base Demo`):**
   - Đưa các model riêng lẻ từ Bước 2 ghép vào bản đồ (`maps/<tên_map>/`) đúng tọa độ khung Bước 1 để ra bản demo cơ bản hoàn chỉnh, **tĩnh hoặc rất ít hoạt họa**.
   - Tập trung rà soát độ khít khớp nối, mặt đất, lối đi, ánh sáng tổng thể, góc camera và hiệu năng nền trên Godot / WebGL2.
4. **Bước 4 — Tăng Cực Nhiều Chi Tiết Nhỏ & Hoạt Ảnh Sống Động (`Maximum Details & Rich Animations`):**
   - Khi bản demo cơ bản ở Bước 3 đã chuẩn, đẩy độ hoàn thiện lên tối đa: bổ sung hàng loạt chi tiết nhỏ (micro-details, đạo cụ phụ, biển bảng, cây cỏ, lớp khí quyển `layers/`...) và thêm cực nhiều hoạt ảnh (`animations/`, `characters/`, chuyển động lá cây, cờ, đèn, nước, thời tiết, nhân vật sinh hoạt...) theo chuẩn `motion-design`.

---

## 8. Quy Tắc Điều Phối Swarm 6 Mũi Nhọn, Git Siêu Nhẹ (`< 2 MB`) & Hội Đồng Giám Khảo Đa Tầng

1. **Nền Tảng Git Siêu Nhẹ (`< 2 MB`) Trước Khi Phân Nhánh Worker (`workspace: "share"` / `"branch"`):**
   - `.gitignore` bắt buộc loại trừ: `.godot/`, `*.uid`, `build/`, `shots/`, `scratch/`, `tu_lieu_thuc_te/`, `file 360 độ/`, `inspector/web_engine/`, `inspector/.tunnel*`, `*.avi`, `*.mp4` (tuyệt đối **không xóa** các thư mục tư liệu/engine này trên ổ đĩa; mọi worker truy cập tư liệu qua đường dẫn tuyệt đối `d:\cao nguyen\tu_lieu_thuc_te\...` và `d:\cao nguyen\file 360 độ\...`).
   - Sau mỗi đợt kiểm định đạt `STAGE_LOADER_ERRORS == 0` và dọn sạch `.godot` + `*.uid`, tạo commit checkpoint sạch trên nhánh `main` (nghiêm cấm `git push` lên remote khi chưa có lệnh trực tiếp của người dùng).
2. **Phân Vai Chuẩn 6 Mũi Nhọn (4 Model Antigravity Ultra + Claude 20M Pool + Codex Business):**
   - **Gemini Carbon (`gemini-4-carbon-high`)**: Coordinator điều phối & **Lane Mắt Quét Tư Liệu** (quét toàn bộ frame video LiDAR, ảnh thực địa `.HEIC`/`.jpg`, trích xuất tọa độ và bảng đặc tả `d:\cao nguyen\tu_lieu_thuc_te\SPEC_ITEMS.json`).
   - **Claude Opus Native (`claude-opus-5-5-high`)**: **Lane Kiến Trúc, Shader & Model Phức Tạp** (tòa nhà 3 tầng, cầu thang chữ Y/đầu hồi, nhà bảo vệ vòm chữ A, dàn kèo nhà xe, shader HD-2D phức tạp, các item cơ khí/nhiều khớp nối, bộ khung guideline vật liệu lá/vỏ cây `godot-hd2d`, và lắp ghép bản đồ tĩnh như `maps/lop_hoc_mau/`).
   - **Neon (`gemini-4-neon-high` / `gemini-4-neon-xhigh`)**: **Lane Sản Xuất Hàng Loạt Model Cơ Bản & Lặp Lại** (tách mỗi item = 1 worker Neon mới tinh qua `tasks=[...]`: toàn bộ cây cối `models/cay_coi/<ten_cay>/` và đạo cụ sân trường lặp lại `models/dao_cu_san_truong/<ten_item>/`; **tĩnh 100%, 0 hoạt ảnh** ở Bước 2–3).
   - **Astra 6.2 / Hydrogen XHigh (`gemini-4-hydrogen-xhigh`)**: **Lane Toán Hình Học 3D & Giám Khảo Khắt Khe (Adversarial QA)** (giải khớp miter, quy đổi depth LiDAR ra mét thực, rà pháp tuyến/z-fighting/`bottom = true`, chấm điểm độc lập sau mỗi vòng chụp).
   - **Gói 20M Claude Pool (`claude-opus-5-5` qua `claude-pool` MCP & `scratch/claude_pool_vision.py`)**: Xả tối đa cho đồng thiết kế/review GDScript & GLSL WebGL2 (`ask_claude`, `review_code_with_claude`, `max_tokens=8192`) và chấm điểm hình ảnh trực tiếp cặp `[Ảnh Thực Địa + Ảnh Render OpenGL3]` qua endpoint multimodal `https://api.xpiki.com/v1/chat/completions`.
   - **Codex Business (`gpt-6.2-sol` High)**: Gọi qua `cmd /c ""C:\Users\minhkhoi\AppData\Local\Programs\OpenAI\Codex\bin\codex.exe" exec -c model_reasoning_effort="high" -c approval_policy="never" -s workspace-write "<nhiệm_vụ>" < NUL"` (luôn có `< NUL` chống treo `stdin` trên Windows) và `codex exec review < NUL` trên nhánh riêng để đo kích thước 3D từ LiDAR RGB-D, chạy test tự động `StageLoader` / cầu thang `1.70m`, và kiểm toán `git diff` trước khi merge.
3. **Kỷ Luật Chống Xung Đột & Cổng Chất Lượng Bắt Buộc:**
   - **1 File/Folder = 1 Builder Độc Quyền**: Tuyệt đối không để 2 worker ghi chung vào 1 file.
   - **1 Cổng Chụp Godot (`render-gate`)**: Không chạy chồng nhiều tiến trình Godot lên cùng `d:\cao nguyen\.godot`; chỉ xóa `.godot` khi khóa sổ kiểm định trước commit.
   - **Cổng Nghiệm Thu Đa Vòng**: Kiến trúc 30 góc bắt buộc qua **`>= 3` vòng đánh giá**; mọi model Bước 2 (cả Claude lẫn Neon) bắt buộc chụp 4 góc OpenGL3 -> Hội đồng Giám khảo (Claude 20M Vision + Adversarial QA) bắt lỗi -> **`Self-Fix >= 2` vòng** và đạt `STAGE_LOADER_ERRORS == 0` mới được nghiệm thu.
4. **Mũi Nhọn DeepSeek / TokenHarbor Pool (`:4000`, 20 Deployments Miễn Phí) & Quy Tắc `0-Token Python CLI`**:
   - **Bật Proxy Cổng 4000**: Kiểm tra `http://127.0.0.1:4000/v1/models`; nếu chưa chạy thì khởi chạy daemon: `powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\minhkhoi\Desktop\llm-pool\start-proxy.ps1" -Config "config.generated.yaml" -EnvFile "keys.generated.env" -Port 4000` (bắt buộc truyền đúng `-Config "config.generated.yaml" -EnvFile "keys.generated.env"`), xác nhận qua MCP `tokenharbor-pool -> get_pool_status`.
   - **Phối hợp "Mắt Antigravity + Tay DeepSeek"**: Khi `claude-pool` gặp 402 hoặc `codex.exe` hết credit, dùng DeepSeek / MiMo (`ask_deepseek`, `review_code_with_deepseek` hoặc HTTP `http://127.0.0.1:4000/v1/chat/completions` với key trong `C:\Users\minhkhoi\Desktop\llm-pool\.env`) làm chủ lực viết/sửa hàng trăm dòng `.gd` (V0 / Self-Fix V1-V2, strict typing GDScript 4.7, rà WebGL2, `clear_caches()`, `bottom = true`, tối ưu đỉnh `verts`), giải toán tọa độ lắp ghép & chống chồng lấn `footprint_world()` ở Bước 3, và sinh dữ liệu `*.anim.json` / đường đi nhân vật ở Bước 4; Giám khảo Antigravity chỉ đọc ảnh lưới 4 góc để chốt danh sách lỗi ngắn gọn.
   - **Tối Ưu Quota Antigravity (`0-Token Python CLI`)**: Các vai thuần chạy lệnh CLI / gác cổng (`render-gate`, `monitor`) chạy trên `claude-sonnet-5-5-low` (bể Claude riêng) hoặc script Python tự động quét hàng đợi gọi `render_batch_4views.gd` / `ci_verify_all.py` (tốn 0 token AI), và `kill` ngay mọi worker đã báo `[done]` để giải phóng RAM/luồng.

---

## 9. Quy Tắc Tiết Kiệm Token Đọc (`Token-Lean Reading Protocol`)

1. **Đọc Ảnh Siêu Gọn (Giảm 80% Token Vision):**
   - Cấm `read_file` lẻ nhiều ảnh Full HD: trước khi đọc ảnh kiểm tra, dùng script Python (`PIL`) thu gọn và ghép 4–6 góc chụp thành **1 tấm ảnh lưới duy nhất (`contact sheet` ~`1280×720`)** để chỉ đọc 1 lần; chỉ mở ảnh gốc độ phân giải cao ở đúng góc nghi ngờ có lỗi nhỏ.
   - Agent Điều Phối Chính (Coordinator) tuyệt đối không tự đọc hàng loạt ảnh vào ngữ cảnh dài hạn: phải giao tấm ảnh lưới cho 1 subagent ngắn hạn (`Model="flash"` hoặc worker chấm ảnh dùng xong tắt ngay) đọc và chỉ nhận về báo cáo chữ ngắn gọn (`<= 10` dòng liệt kê lỗi).
2. **Cấm Đọc Trọn File Code Dài (`Slice-Only Reading`):**
   - Với mọi file `> 150` dòng, bắt buộc dùng lệnh tìm kiếm (`Python`/`grep`) lấy chính xác số dòng của hàm/biến trước, sau đó chỉ gọi `read_file` đúng lát cắt `StartLine..EndLine` (tối đa `60–100` dòng quanh vùng cần sửa). Cấm đọc lại file/đoạn dòng đã đọc trước đó.
3. **Chống Đọc Trùng Khi Chạy Nhiều Subagent / Swarm:**
   - Trước khi gọi hàng loạt subagent/worker song song, tạo sẵn bảng tóm tắt chữ ký hàm dùng chung & quy tắc cốt lõi (`<= 50` dòng) đưa thẳng vào `brief`. Cấm các worker tự mở đọc lặp lại toàn bộ file thư viện lớn hoặc toàn bộ thư mục `references/` trừ khi gặp lỗi biên dịch cụ thể.
4. **Đẩy Việc Quét & Đọc File Nặng Sang `0-Token Python` & `DeepSeek (:4000)`:**
   - Mọi bước kiểm tra hàng loạt (cú pháp, quy chuẩn code, tọa độ, va chạm, log lỗi) phải chạy bằng script Python tự động và chỉ in ra đúng `tên_file:dòng_lỗi` (tốn 0 token đọc cho các file đã PASS).
   - Khi bắt buộc phải đọc/phân tích hoặc viết lại nguyên file code dài, ưu tiên đẩy qua MCP `tokenharbor-pool` (DeepSeek/MiMo `:4000` miễn phí) xử lý thay vì nạp toàn bộ file vào ngữ cảnh chính, và tắt daemon `:4000` khi xong việc để giải phóng RAM.
5. **Chặn Cộng Dồn Ngữ Cảnh (`Anti-Snowball`):**
   - Tắt (`kill`) ngay worker vừa hoàn tất nhiệm vụ; cấm nhồi thêm việc mới vào worker cũ đã chứa nhiều lịch sử đọc file/ảnh.
   - Sau mỗi cột mốc lớn đã cập nhật xong vào `ARCHITECTURE.md` và `TASKS.md`, chủ động nhắc người dùng chạy `/compact` hoặc mở phiên mới để làm sạch bộ nhớ đệm.
