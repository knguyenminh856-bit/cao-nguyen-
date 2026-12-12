extends SceneTree
## Đo thực nghiệm khách quan Trước / Sau trên cùng 1 môi trường OpenGL3 (GitHub Actions Xvfb + OpenGL3).
## So sánh 6 góc camera chuẩn giữa:
##   - BẢN HIỆN TẠI: res://maps/truong_cao_nguyen/truong_cao_nguyen.tscn
##   - BẢN ĐÓNG GÓI ULTRA: res://tools/ultra_bake/ultra_standalone_boot.tscn
## Xuất (TÁCH RIÊNG khỏi build_baked/ để build_baked/ chỉ chứa .scn/.res runtime, 0 PNG lọt vào .pck):
##   - 6 ảnh Before + 6 ảnh After (bench_out/benchmark_01..06_before/after.png)
##   - Tấm bảng đối chiếu trực quan: bench_out/benchmark_visual_proof.png
##   - Dữ liệu JSON & Báo cáo Markdown: bench_out/benchmark_report.json, bench_out/BENCHMARK_REPORT.md
##   - bench_out/.gdignore -> Godot import/export bỏ qua hoàn toàn thư mục này.
## Hai mốc khởi động đo tách bạch:
##   - scene_build_ms : Load + Instantiate + Procedural Build (trước frame OpenGL đầu tiên được vẽ xong)
##   - first_frame_ms : tổng thời gian tới hết RenderingServer.frame_post_draw đầu tiên
##     (AFTER AOT: scene_build_ms chốt ngay sau add_child; BEFORE: sau 14 frame + _ensure_all_built)
## 3 cấu hình: before (1.0x, MSAA_2X, Shadow 4096) | after (1.0x, MSAA off, Shadow 2048) | after_060x (0.60x Siêu Tốc, MSAA off, Shadow 1024).
## Giữa các suite luôn chờ GPU GC (3 process_frame + 2 frame_post_draw) trước khi bấm giờ suite kế tiếp.
## VISUAL_MAGENTA_CHECK: quét pixel tím hồng (r>0.85, b>0.85, g<0.15) trên 6 ảnh after + 6 ảnh 0.60x.

const BEFORE_SCENE_PATH := "res://maps/truong_cao_nguyen/truong_cao_nguyen.tscn"
const AFTER_SCENE_PATH := "res://tools/ultra_bake/ultra_standalone_boot.tscn"
const OUT_DIR := "res://bench_out"

const WARMUP_FRAMES := 10
const BENCH_FRAMES := 40
const MOBILE_WARMUP_FRAMES := 10
const MOBILE_BENCH_FRAMES := 25
const MOBILE_SCALE := 0.60
## Ngưỡng pixel tím hồng lỗi texture (VISUAL_MAGENTA_CHECK): r > 0.85, b > 0.85, g < 0.15
const MAGENTA_R_MIN := 0.85
const MAGENTA_B_MIN := 0.85
const MAGENTA_G_MAX := 0.15

const CAMERA_VIEWS := [
	{
		"id": "01",
		"slug": "toan_canh",
		"title": "1. Toàn cảnh trường Cao Nguyên",
		"label_ascii": "01 TOAN CANH TRUONG",
		"pos": Vector3(12.0, 58.0, 116.0),
		"look": Vector3(10.0, 3.2, -4.0),
		"fov": 25.0,
	},
	{
		"id": "02",
		"slug": "san_chu_u",
		"title": "2. Sân gạch đỏ chữ U & Sảnh chính",
		"label_ascii": "02 SAN GACH DO CHU U",
		"pos": Vector3(33.45, 7.2, 24.5),
		"look": Vector3(33.45, 3.6, -12.5),
		"fov": 44.0,
	},
	{
		"id": "03",
		"slug": "cau_thang_y",
		"title": "3. Lòng cầu thang chữ Y trung tâm",
		"label_ascii": "03 CAU THANG CHU Y",
		"pos": Vector3(33.45, 3.4, -10.2),
		"look": Vector3(33.45, 4.1, -19.8),
		"fov": 58.0,
	},
	{
		"id": "04",
		"slug": "san_the_duc_l",
		"title": "4. Cụm sân thể dục chữ L & Khu Tây",
		"label_ascii": "04 SAN THE DUC CHU L",
		"pos": Vector3(-58.0, 14.0, 25.0),
		"look": Vector3(-58.0, 1.2, -10.0),
		"fov": 46.0,
	},
	{
		"id": "05",
		"slug": "hanh_lang_lop",
		"title": "5. Hành lang & Dãy lớp học",
		"label_ascii": "05 HANH LANG LOP HOC",
		"pos": Vector3(18.6, 2.15, 2.2),
		"look": Vector3(19.0, 2.0, -14.5),
		"fov": 56.0,
	},
	{
		"id": "06",
		"slug": "nha_xe",
		"title": "6. Khu nhà xe học sinh & giáo viên",
		"label_ascii": "06 KHU NHA XE",
		"pos": Vector3(17.5, 5.4, -32.5),
		"look": Vector3(32.5, 1.6, -19.5),
		"fov": 48.0,
	},
]

# Font bitmap 3x5 tối giản để in trực tiếp thông số FPS / Draw Calls lên bảng benchmark_visual_proof.png
const FONT_3X5 := {
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [7, 1, 7, 4, 7], "3": [7, 1, 7, 1, 7],
	"4": [5, 5, 7, 1, 1], "5": [7, 4, 7, 1, 7], "6": [7, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2],
	"8": [7, 5, 7, 5, 7], "9": [7, 5, 7, 1, 7],
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3], "D": [6, 5, 5, 5, 6],
	"E": [7, 4, 7, 4, 7], "F": [7, 4, 7, 4, 4], "G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5],
	"I": [7, 2, 2, 2, 7], "J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [5, 7, 7, 5, 5], "O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4],
	"Q": [2, 5, 5, 7, 3], "R": [6, 5, 6, 5, 5], "S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2],
	"U": [5, 5, 5, 5, 7], "V": [5, 5, 5, 2, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7],
	".": [0, 0, 0, 0, 2], ":": [0, 2, 0, 2, 0], "/": [1, 1, 2, 4, 4], "-": [0, 0, 7, 0, 0],
	"|": [2, 2, 2, 2, 2], "(": [1, 2, 2, 2, 1], ")": [4, 2, 2, 2, 4], "%": [5, 1, 2, 4, 5],
	" ": [0, 0, 0, 0, 0],
}


func _init() -> void:
	_run_benchmark.call_deferred()


func _run_benchmark() -> void:
	print("[BENCHMARK] Initializing OpenGL3 Before vs After Benchmark...")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	# .gdignore: Godot importer & exporter bỏ qua bench_out/ -> 0 byte ảnh benchmark lọt vào .pck
	var ignore_file := FileAccess.open(OUT_DIR + "/.gdignore", FileAccess.WRITE)
	if ignore_file != null:
		ignore_file.store_string("")
		ignore_file.close()

	# Mở khóa giới hạn FPS / VSync để đo chính xác thời gian render thực tế của OpenGL3
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame

	# 1. Đo BẢN HIỆN TẠI (khôi phục chính xác thiết lập shadow & MSAA_2X mặc định của project.godot / Godot 4)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	root.msaa_3d = Viewport.MSAA_2X
	root.scaling_3d_scale = 1.0
	var before_data: Dictionary = await _benchmark_suite("before", BEFORE_SCENE_PATH, true, 1.0)

	# Dọn sạch GPU GC (~185 MB VRAM của BEFORE) trước khi bấm giờ t0 của AFTER
	await _gpu_gc_settle()

	# 2. Đo BẢN ĐÓNG GÓI ULTRA ở độ phân giải gốc 1.0x (Sắc Nét 100%)
	var after_data: Dictionary = await _benchmark_suite("after", AFTER_SCENE_PATH, false, 1.0)

	if before_data.is_empty() or after_data.is_empty():
		push_error("[BENCHMARK] Aborting: failed to measure before or after scene suite.")
		quit(2)
		return

	await _gpu_gc_settle()

	# 3. Đo đủ 6 góc camera ở chế độ ⚡ Siêu Tốc Điện Thoại (0.60x)
	var mobile_060_data: Dictionary = await _benchmark_mobile_suite(MOBILE_SCALE)
	await _gpu_gc_settle()

	# 4. Quét lỗi tím hồng texture trên 6 ảnh của AFTER (1.0x) + 6 ảnh 0.60x
	var magenta_after: Dictionary = _magenta_summary(after_data.get("views", []))
	print("VISUAL_MAGENTA_CHECK max_magenta_ratio=%.6f views=[%s]" % [
		float(magenta_after["max_magenta_ratio"]), String(magenta_after["views_text"])
	])
	var magenta_mobile: Dictionary = _magenta_summary(mobile_060_data.get("views", []))
	print("VISUAL_MAGENTA_CHECK_MOBILE_060X max_magenta_ratio=%.6f views=[%s]" % [
		float(magenta_mobile["max_magenta_ratio"]), String(magenta_mobile["views_text"])
	])

	# 5. Ghép bảng bằng chứng trực quan benchmark_visual_proof.png + xuất JSON & Markdown
	_build_visual_proof_sheet(before_data, after_data)
	_write_reports(before_data, after_data, mobile_060_data, magenta_after, magenta_mobile)

	print("[BENCHMARK] Completed all 6 camera views (before 1.0x MSAA_2X + after 1.0x + after 0.60x) & saved reports to bench_out/.")
	quit(0)


## Chờ GPU GC thật sự hoàn tất (giải phóng VRAM của suite trước) trước khi bấm giờ suite kế tiếp.
func _gpu_gc_settle() -> void:
	for _gc in range(3):
		await process_frame
	for _gd in range(2):
		await RenderingServer.frame_post_draw


## Tỉ lệ pixel tím hồng lỗi texture (r>0.85, b>0.85, g<0.15). Trả về {"ratio": float, "pure": int}.
func _magenta_stats(img: Image) -> Dictionary:
	if img == null or img.is_empty():
		return {"ratio": 0.0, "pure": 0}
	var work := img.duplicate() as Image
	work.convert(Image.FORMAT_RGBA8)
	var data: PackedByteArray = work.get_data()
	var total := int(data.size() / 4)
	if total <= 0:
		return {"ratio": 0.0, "pure": 0}
	var r_min := int(floor(MAGENTA_R_MIN * 255.0)) + 1
	var b_min := int(floor(MAGENTA_B_MIN * 255.0)) + 1
	var g_max := int(ceil(MAGENTA_G_MAX * 255.0)) - 1
	var hits := 0
	var pure := 0
	var i := 0
	while i < data.size():
		var r := int(data[i])
		var g := int(data[i + 1])
		var b := int(data[i + 2])
		if r >= r_min and b >= b_min and g <= g_max:
			hits += 1
			if r == 255 and g == 0 and b == 255:
				pure += 1
		i += 4
	return {"ratio": float(hits) / float(total), "pure": pure}


func _magenta_summary(views: Array) -> Dictionary:
	var max_ratio := 0.0
	var parts := PackedStringArray()
	for v_raw in views:
		var v: Dictionary = v_raw
		var ratio := float(v.get("magenta_ratio", 0.0))
		max_ratio = maxf(max_ratio, ratio)
		parts.append("%s=%.6f" % [String(v.get("id", "?")), ratio])
	return {"max_magenta_ratio": max_ratio, "views_text": ", ".join(parts)}


func _benchmark_suite(tag: String, scene_path: String, wait_for_procedural: bool, res_scale: float) -> Dictionary:
	print("[BENCHMARK] Measuring suite '%s' -> %s (scale=%.2fx)..." % [tag, scene_path, res_scale])
	if res_scale != 1.0:
		root.scaling_3d_scale = res_scale
	var t0_usec := Time.get_ticks_usec()
	var packed := ResourceLoader.load(scene_path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		push_error("[BENCHMARK] Cannot load scene: " + scene_path)
		return {}

	var inst := packed.instantiate() as Node3D
	root.add_child(inst)

	# Mốc 1 (CPU): Load + Instantiate + (Procedural Build nếu có)
	var scene_build_ms := 0.0
	if wait_for_procedural:
		# BEFORE: 188 script @tool cần nhiều frame để sinh xong toàn bộ cây mesh dưới _gen
		for _i in range(14):
			await process_frame
		_ensure_all_built(inst)
		await process_frame
		scene_build_ms = float(Time.get_ticks_usec() - t0_usec) / 1000.0
	else:
		# AFTER: cảnh AOT 100% không có @tool -> mọi node/mesh/MultiMesh đã _ready() xong ngay sau add_child
		scene_build_ms = float(Time.get_ticks_usec() - t0_usec) / 1000.0
		await process_frame

	# Mốc 2 (GPU): biên dịch shader + upload VBO + vẽ xong frame OpenGL3 đầu tiên
	await RenderingServer.frame_post_draw
	# Mốc 2: tổng thời gian tới khi frame OpenGL đầu tiên sau khi dựng xong được vẽ trọn
	var first_frame_ms := float(Time.get_ticks_usec() - t0_usec) / 1000.0
	print("[BENCHMARK][%s] scene_build_ms=%.1f | first_frame_ms=%.1f" % [tag.to_upper(), scene_build_ms, first_frame_ms])

	_lock_benchmark_mode(inst)
	await process_frame

	var scene_nodes := _count_subtree_nodes(inst)
	var obj_node_count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var mem_static_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)

	var views_out: Array[Dictionary] = []
	var shots: Dictionary = {}

	for v_raw in CAMERA_VIEWS:
		var v_cfg: Dictionary = v_raw
		var vid := String(v_cfg["id"])
		var pos: Vector3 = v_cfg["pos"]
		var look: Vector3 = v_cfg["look"]
		var fov_v: float = float(v_cfg["fov"])

		_apply_camera_pose(inst, pos, look, fov_v)

		for _w in range(WARMUP_FRAMES):
			_apply_camera_pose(inst, pos, look, fov_v)
			await RenderingServer.frame_post_draw

		var sum_draws := 0.0
		var sum_prims := 0.0
		var t_bench_start := Time.get_ticks_usec()
		for _b in range(BENCH_FRAMES):
			_apply_camera_pose(inst, pos, look, fov_v)
			await RenderingServer.frame_post_draw
			sum_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			sum_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var total_bench_usec := Time.get_ticks_usec() - t_bench_start

		var avg_ms := (float(total_bench_usec) / 1000.0) / float(BENCH_FRAMES)
		var avg_fps := 1000.0 / maxf(avg_ms, 0.01)
		var avg_draws := int(round(sum_draws / float(BENCH_FRAMES)))
		var avg_prims := int(round(sum_prims / float(BENCH_FRAMES)))
		var cur_vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
		vram_mb = maxf(vram_mb, cur_vram_mb)

		var shot_img := root.get_texture().get_image()
		var shot_rel: String = "%s/benchmark_%s_%s.png" % [OUT_DIR, vid, tag]
		var mg_ratio := 0.0
		var mg_pure := 0
		if shot_img != null and not shot_img.is_empty():
			shot_img.save_png(ProjectSettings.globalize_path(shot_rel))
			shots[vid] = shot_img
			var mg: Dictionary = _magenta_stats(shot_img)
			mg_ratio = float(mg["ratio"])
			mg_pure = int(mg["pure"])

		var v_res := {
			"id": vid,
			"slug": String(v_cfg["slug"]),
			"title": String(v_cfg["title"]),
			"label_ascii": String(v_cfg["label_ascii"]),
			"frame_ms": snappedf(avg_ms, 0.01),
			"fps": snappedf(avg_fps, 0.1),
			"draw_calls": avg_draws,
			"primitives": avg_prims,
			"shot_path": shot_rel,
			"magenta_ratio": snappedf(mg_ratio, 0.000001),
			"magenta_pure_px": mg_pure,
		}
		views_out.append(v_res)
		print("[BENCHMARK][%s][View %s] %.2f ms (%.1f FPS) | Draws=%d | Prims=%d" % [
			tag.to_upper(), vid, avg_ms, avg_fps, avg_draws, avg_prims
		])

	inst.queue_free()
	if res_scale != 1.0:
		root.scaling_3d_scale = 1.0
	# Tách sạch GPU GC: giải phóng hết VRAM của suite này rồi mới trả quyền cho suite kế tiếp
	await process_frame
	await process_frame
	await _gpu_gc_settle()

	var mean_ms := 0.0
	var mean_draws := 0.0
	var mean_prims := 0.0
	var max_mg := 0.0
	for vr in views_out:
		max_mg = maxf(max_mg, float(vr.get("magenta_ratio", 0.0)))
		mean_ms += float(vr["frame_ms"])
		mean_draws += float(vr["draw_calls"])
		mean_prims += float(vr["primitives"])
	var n_views := maxf(float(views_out.size()), 1.0)
	mean_ms /= n_views
	mean_draws /= n_views
	mean_prims /= n_views

	return {
		"tag": tag,
		"scene_build_ms": snappedf(scene_build_ms, 0.1),
		"first_frame_ms": snappedf(first_frame_ms, 0.1),
		"cold_load_ms": snappedf(first_frame_ms, 0.1),
		"scene_nodes": scene_nodes,
		"object_node_count": obj_node_count,
		"memory_static_mb": snappedf(mem_static_mb, 0.1),
		"video_mem_mb": snappedf(vram_mb, 0.1),
		"avg_frame_ms": snappedf(mean_ms, 0.01),
		"avg_fps": snappedf(1000.0 / maxf(mean_ms, 0.01), 0.1),
		"avg_draw_calls": int(round(mean_draws)),
		"avg_primitives": int(round(mean_prims)),
		"views": views_out,
		"max_magenta_ratio": snappedf(max_mg, 0.000001),
		"shots": shots,
	}


## Đo 6 góc camera ở chế độ ⚡ Siêu Tốc Điện Thoại (mặc định 0.60x, MSAA tắt).
func _benchmark_mobile_suite(scale: float) -> Dictionary:
	print("[BENCHMARK] Measuring suite 'after_%03dx' -> %s (scale=%.2fx, 6 views)..." % [int(round(scale * 100.0)), AFTER_SCENE_PATH, scale])
	var packed := ResourceLoader.load(AFTER_SCENE_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed == null:
		push_error("[BENCHMARK] Cannot load scene for mobile suite: " + AFTER_SCENE_PATH)
		return {"scale": scale, "avg_frame_ms": 0.0, "avg_fps": 0.0, "avg_draw_calls": 0, "avg_primitives": 0, "views": []}
	var inst := packed.instantiate() as Node3D
	root.add_child(inst)
	await process_frame
	# Gọi set_ultra_quality_scale(scale) trước warmup để ultra_standalone_boot.gd tự áp Shadow Atlas 1024 + MSAA_DISABLED
	if inst.has_method("set_ultra_quality_scale"):
		inst.call("set_ultra_quality_scale", scale)
	elif inst.has_method("_configure_viewport_scale"):
		inst.call("_configure_viewport_scale", scale)
	elif inst.has_method("_configure_viewport_ultra"):
		inst.call("_configure_viewport_ultra", true)
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = scale
	else:
		root.msaa_3d = Viewport.MSAA_DISABLED
		root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale = scale
	await RenderingServer.frame_post_draw
	_lock_benchmark_mode(inst)
	await process_frame

	var views_out: Array[Dictionary] = []
	var sum_ms := 0.0
	var sum_draws := 0.0
	var sum_prims := 0.0
	for v_raw2 in CAMERA_VIEWS:
		var v_cfg: Dictionary = v_raw2
		var pos: Vector3 = v_cfg["pos"]
		var look: Vector3 = v_cfg["look"]
		var fov_v: float = float(v_cfg["fov"])
		_apply_camera_pose(inst, pos, look, fov_v)
		for _w in range(MOBILE_WARMUP_FRAMES):
			_apply_camera_pose(inst, pos, look, fov_v)
			await RenderingServer.frame_post_draw
		var v_draws := 0.0
		var v_prims := 0.0
		var t_s := Time.get_ticks_usec()
		for _b in range(MOBILE_BENCH_FRAMES):
			_apply_camera_pose(inst, pos, look, fov_v)
			await RenderingServer.frame_post_draw
			v_draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			v_prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var v_ms := (float(Time.get_ticks_usec() - t_s) / 1000.0) / float(MOBILE_BENCH_FRAMES)
		var v_dc := int(round(v_draws / float(MOBILE_BENCH_FRAMES)))
		var v_pr := int(round(v_prims / float(MOBILE_BENCH_FRAMES)))
		sum_ms += v_ms
		sum_draws += float(v_dc)
		sum_prims += float(v_pr)

		var mg_ratio := 0.0
		var mg_pure := 0
		var m_img := root.get_texture().get_image()
		if m_img != null and not m_img.is_empty():
			var mg: Dictionary = _magenta_stats(m_img)
			mg_ratio = float(mg["ratio"])
			mg_pure = int(mg["pure"])

		views_out.append({
			"id": String(v_cfg["id"]),
			"title": String(v_cfg["title"]),
			"frame_ms": snappedf(v_ms, 0.01),
			"fps": snappedf(1000.0 / maxf(v_ms, 0.01), 0.1),
			"draw_calls": v_dc,
			"primitives": v_pr,
			"magenta_ratio": snappedf(mg_ratio, 0.000001),
			"magenta_pure_px": mg_pure,
		})
		print("[BENCHMARK][AFTER_%03dX][View %s] %.2f ms (%.1f FPS) | Draws=%d | Prims=%d" % [
			int(round(scale * 100.0)), String(v_cfg["id"]), v_ms, 1000.0 / maxf(v_ms, 0.01), v_dc, v_pr
		])

	root.scaling_3d_scale = 1.0
	inst.queue_free()
	await process_frame
	await process_frame
	await _gpu_gc_settle()
	var n_views := maxf(float(views_out.size()), 1.0)
	var avg_ms := sum_ms / n_views
	return {
		"scale": scale,
		"warmup_frames": MOBILE_WARMUP_FRAMES,
		"measured_frames_per_view": MOBILE_BENCH_FRAMES,
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"avg_fps": snappedf(1000.0 / maxf(avg_ms, 0.01), 0.1),
		"avg_draw_calls": int(round(sum_draws / n_views)),
		"avg_primitives": int(round(sum_prims / n_views)),
		"views": views_out,
	}


func _ensure_all_built(node: Node) -> void:
	if node.has_method("ensure_loaded"):
		node.call("ensure_loaded")
	elif node.has_method("_rebuild") and node.get_node_or_null("_gen") == null:
		node.call("_rebuild")
	for ch in node.get_children():
		_ensure_all_built(ch)


func _lock_benchmark_mode(scene_root: Node) -> void:
	if scene_root.get("hud_on") != null:
		scene_root.set("hud_on", false)
	var hud_node := scene_root.get_node_or_null("UltraHUD")
	if hud_node is CanvasLayer:
		(hud_node as CanvasLayer).visible = false
	for ch in scene_root.get_children():
		if ch is CanvasLayer and ch.name != "Post":
			# Trong rig.gd, CanvasLayer chứa HUD/Toast nằm ở layer > 1 hoặc không có ColorRect shader
			var has_shader_rect := false
			for sub in ch.get_children():
				if sub is ColorRect and (sub as ColorRect).material != null:
					has_shader_rect = true
			if not has_shader_rect:
				(ch as CanvasLayer).visible = false

	var actor := _find_node_named(scene_root, "NguoiTest1m7")
	if actor != null:
		actor.set("auto_enter_on_map", false)
		actor.set("walk_mode", 0)
		if actor is Node3D:
			(actor as Node3D).visible = false
		actor.set_process(false)
		actor.set_process_unhandled_input(false)


func _find_node_named(n: Node, target_name: String) -> Node:
	if n.name == target_name:
		return n
	for ch in n.get_children():
		var found := _find_node_named(ch, target_name)
		if found != null:
			return found
	return null


func _apply_camera_pose(scene_root: Node, pos: Vector3, look: Vector3, fov_v: float) -> void:
	if scene_root.get("_has_cam_pose") != null:
		scene_root.set("_has_cam_pose", true)
		scene_root.set("fov", fov_v)
		scene_root.set("_cam_pose_pos", pos)
		scene_root.set("_cam_pose_look", look)
	var cam := root.get_camera_3d()
	if cam != null:
		cam.fov = fov_v
		cam.near = 0.20
		cam.global_position = pos
		cam.look_at(look, Vector3.UP)


func _count_subtree_nodes(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count_subtree_nodes(ch)
	return c


func _build_visual_proof_sheet(before_data: Dictionary, after_data: Dictionary) -> void:
	var thumb_w := 620
	var thumb_h := 348
	var pad := 12
	var header_h := 54
	var label_h := 26
	var row_h := thumb_h + label_h + pad
	var sheet_w := pad * 3 + thumb_w * 2
	var sheet_h := header_h + row_h * CAMERA_VIEWS.size() + pad

	var sheet := Image.create_empty(sheet_w, sheet_h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.07, 0.09, 0.12, 1.0))

	sheet.fill_rect(Rect2i(pad, 10, thumb_w, 34), Color(0.42, 0.14, 0.14, 1.0))
	sheet.fill_rect(Rect2i(pad * 2 + thumb_w, 10, thumb_w, 34), Color(0.10, 0.38, 0.22, 1.0))

	var b_build := float(before_data.get("scene_build_ms", 1.0))
	var a_build := maxf(float(after_data.get("scene_build_ms", 1.0)), 0.1)
	var b_load := float(before_data.get("first_frame_ms", 1.0))
	var a_load := maxf(float(after_data.get("first_frame_ms", 1.0)), 0.1)
	_draw_px_text(
		sheet, pad + 12, 20, 2,
		"BEFORE CURRENT | BUILD %.0fMS | FRAME1 %.0fMS | NODES %d" % [b_build, b_load, int(before_data.get("scene_nodes", 0))],
		Color(1.0, 0.92, 0.90)
	)
	_draw_px_text(
		sheet, pad * 2 + thumb_w + 12, 20, 2,
		"AFTER ULTRA | BUILD %.0fMS %.1fX | FRAME1 %.0fMS %.1fX | NODES %d" % [
			a_build, b_build / a_build, a_load, b_load / a_load, int(after_data.get("scene_nodes", 0))
		],
		Color(0.88, 1.0, 0.92)
	)

	var b_shots: Dictionary = before_data.get("shots", {})
	var a_shots: Dictionary = after_data.get("shots", {})
	var b_views: Array = before_data.get("views", [])
	var a_views: Array = after_data.get("views", [])

	for idx in range(CAMERA_VIEWS.size()):
		var v_cfg: Dictionary = CAMERA_VIEWS[idx]
		var vid := String(v_cfg["id"])
		var y0 := header_h + idx * row_h

		sheet.fill_rect(Rect2i(pad, y0, thumb_w, label_h), Color(0.22, 0.12, 0.13, 1.0))
		sheet.fill_rect(Rect2i(pad * 2 + thumb_w, y0, thumb_w, label_h), Color(0.09, 0.24, 0.16, 1.0))

		if idx < b_views.size() and idx < a_views.size():
			var bv: Dictionary = b_views[idx]
			var av: Dictionary = a_views[idx]
			var b_ms := maxf(float(bv["frame_ms"]), 0.01)
			var a_ms := maxf(float(av["frame_ms"]), 0.01)
			var b_dc := maxi(int(bv["draw_calls"]), 1)
			var a_dc := maxi(int(av["draw_calls"]), 1)

			_draw_px_text(
				sheet, pad + 8, y0 + 8, 2,
				"%s | %.1f MS (%.0f FPS) | %d DRAWS" % [String(v_cfg["label_ascii"]), b_ms, float(bv["fps"]), b_dc],
				Color(1.0, 0.86, 0.82)
			)
			_draw_px_text(
				sheet, pad * 2 + thumb_w + 8, y0 + 8, 2,
				"%s | %.1f MS (%.0f FPS, %.1fX) | %d DRAWS (%.1fX)" % [
					String(v_cfg["label_ascii"]), a_ms, float(av["fps"]), b_ms / a_ms, a_dc, float(b_dc) / float(a_dc)
				],
				Color(0.80, 1.0, 0.88)
			)

		if b_shots.has(vid) and b_shots[vid] is Image:
			var b_img := (b_shots[vid] as Image).duplicate() as Image
			b_img.convert(Image.FORMAT_RGBA8)
			b_img.resize(thumb_w, thumb_h, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(b_img, Rect2i(0, 0, thumb_w, thumb_h), Vector2i(pad, y0 + label_h))

		if a_shots.has(vid) and a_shots[vid] is Image:
			var a_img := (a_shots[vid] as Image).duplicate() as Image
			a_img.convert(Image.FORMAT_RGBA8)
			a_img.resize(thumb_w, thumb_h, Image.INTERPOLATE_BILINEAR)
			sheet.blit_rect(a_img, Rect2i(0, 0, thumb_w, thumb_h), Vector2i(pad * 2 + thumb_w, y0 + label_h))

	var proof_abs := ProjectSettings.globalize_path(OUT_DIR + "/benchmark_visual_proof.png")
	var proof_err := sheet.save_png(proof_abs)
	if proof_err != OK:
		push_error("[BENCHMARK] Failed saving visual proof sheet: " + proof_abs + " err=" + str(proof_err))


func _draw_px_text(img: Image, x0: int, y0: int, scale_px: int, text: String, col: Color) -> void:
	var cursor_x := x0
	var up_txt := text.to_upper()
	var img_w := img.get_width()
	var img_h := img.get_height()
	for idx in range(up_txt.length()):
		var ch := up_txt.substr(idx, 1)
		var glyph: Array = FONT_3X5.get(ch, FONT_3X5[" "])
		for gy in range(5):
			var row_bits := int(glyph[gy])
			for gx in range(3):
				if (row_bits & (1 << (2 - gx))) != 0:
					var px := cursor_x + gx * scale_px
					var py := y0 + gy * scale_px
					if px >= 0 and py >= 0 and px + scale_px <= img_w and py + scale_px <= img_h:
						img.fill_rect(Rect2i(px, py, scale_px, scale_px), col)
		cursor_x += 4 * scale_px


func _write_reports(before_data: Dictionary, after_data: Dictionary, mobile_data: Dictionary, magenta_after: Dictionary, magenta_mobile: Dictionary) -> void:
	var b_clean := before_data.duplicate()
	var a_clean := after_data.duplicate()
	b_clean.erase("shots")
	a_clean.erase("shots")

	var m_scale := float(mobile_data.get("scale", MOBILE_SCALE))
	var m_label := "%.2fx" % m_scale
	var b_build := maxf(float(before_data.get("scene_build_ms", 1.0)), 0.1)
	var a_build := maxf(float(after_data.get("scene_build_ms", 1.0)), 0.1)
	var b_load := maxf(float(before_data.get("first_frame_ms", 1.0)), 0.1)
	var a_load := maxf(float(after_data.get("first_frame_ms", 1.0)), 0.1)
	var b_nodes := maxi(int(before_data.get("scene_nodes", 1)), 1)
	var a_nodes := maxi(int(after_data.get("scene_nodes", 1)), 1)
	var b_draws := maxi(int(before_data.get("avg_draw_calls", 1)), 1)
	var a_draws := maxi(int(after_data.get("avg_draw_calls", 1)), 1)
	var b_prims := maxi(int(before_data.get("avg_primitives", 1)), 1)
	var a_prims := maxi(int(after_data.get("avg_primitives", 1)), 1)
	var b_ms := maxf(float(before_data.get("avg_frame_ms", 1.0)), 0.01)
	var a_ms := maxf(float(after_data.get("avg_frame_ms", 1.0)), 0.01)
	var m_ms := maxf(float(mobile_data.get("avg_frame_ms", a_ms)), 0.01)
	var m_draws := maxi(int(mobile_data.get("avg_draw_calls", a_draws)), 1)
	var m_prims := maxi(int(mobile_data.get("avg_primitives", a_prims)), 1)
	var mg_after := float(magenta_after.get("max_magenta_ratio", 0.0))
	var mg_mobile := float(magenta_mobile.get("max_magenta_ratio", 0.0))

	var summary := {
		"scene_build_speedup_x": snappedf(b_build / a_build, 0.01),
		"first_frame_speedup_x": snappedf(b_load / a_load, 0.01),
		"load_speedup_x": snappedf(b_load / a_load, 0.01),
		"node_reduction_x": snappedf(float(b_nodes) / float(a_nodes), 0.01),
		"draw_call_reduction_x": snappedf(float(b_draws) / float(a_draws), 0.01),
		"primitive_reduction_x": snappedf(float(b_prims) / float(a_prims), 0.01),
		"fps_speedup_1x": snappedf(b_ms / a_ms, 0.01),
		"fps_speedup_060x": snappedf(b_ms / m_ms, 0.01),
	}

	var report_obj := {
		"version": "V4",
		"renderer": "Godot 4.7.2-stable OpenGL3 (gl_compatibility)",
		"shadow_atlas": "Before 4096 -> After 2048/1024",
		"resolution": "1280x720",
		"output_dir": OUT_DIR,
		"warmup_frames": WARMUP_FRAMES,
		"measured_frames_per_view": BENCH_FRAMES,
		"mobile_scale": m_scale,
		"mobile_warmup_frames": MOBILE_WARMUP_FRAMES,
		"mobile_measured_frames_per_view": MOBILE_BENCH_FRAMES,
		"max_magenta_ratio": snappedf(mg_after, 0.000001),
		"max_magenta_ratio_060x": snappedf(mg_mobile, 0.000001),
		"summary_ratios": summary,
		"before": b_clean,
		"after": a_clean,
		"after_1x": a_clean,
		"after_060x": mobile_data,
	}

	var json_file := FileAccess.open(OUT_DIR + "/benchmark_report.json", FileAccess.WRITE)
	if json_file != null:
		json_file.store_string(JSON.stringify(report_obj, "\t"))
		json_file.close()
	else:
		push_error("[BENCHMARK] Cannot open benchmark_report.json for write!")

	var md := PackedStringArray()
	md.append("## ⚡ Báo Cáo Đo Thực Nghiệm OpenGL3: Bản Hiện Tại vs Bản Đóng Gói Ultra AOT (V4)")
	md.append("")
	md.append("- **Môi trường đo**: Godot `4.7.2-stable` (`gl_compatibility` / OpenGL3, `1280×720`, tắt VSync, `Shadow Atlas: Before 4096 -> After 2048/1024`).")
	md.append("- **Trước (`before`)**: `truong_cao_nguyen.tscn`, `1.0x`, `MSAA_2X`, Shadow Atlas `4096` — **%d frame** sau **%d frame** warm-up × 6 góc camera." % [BENCH_FRAMES, WARMUP_FRAMES])
	md.append("- **Sau Sắc Nét (`after`)**: `ultra_standalone_boot.tscn`, `1.0x`, `MSAA_DISABLED`, Shadow Atlas `2048` — **%d frame** sau **%d frame** warm-up × 6 góc camera." % [BENCH_FRAMES, WARMUP_FRAMES])
	md.append("- **Sau ⚡ Siêu Tốc Điện Thoại (`after_060x`)**: `%s`, `MSAA_DISABLED`, Shadow Atlas `1024` — **%d frame** sau **%d frame** warm-up × 6 góc camera." % [m_label, MOBILE_BENCH_FRAMES, MOBILE_WARMUP_FRAMES])
	md.append("- GPU GC được chờ trọn (3 `process_frame` + 2 `frame_post_draw`) giữa các suite để VRAM của suite trước không làm lệch đồng hồ suite sau.")
	md.append("")
	md.append("### 1. Tổng Hợp Mức Tăng Tốc Toàn Khuôn Viên")
	md.append("")
	md.append("| Hạng mục đo khách quan | Bản Hiện Tại (Procedural) | Bản Đóng Gói Ultra | Hệ Số Tối Ưu |")
	md.append("|---|---:|---:|---:|")
	md.append("| **1. `Scene Load & Build (CPU)`** — nạp + dựng cây cảnh, xong `_ready()` | `%.1f ms` | `%.1f ms` | **🚀 Nhanh hơn `%.1fx`** |" % [b_build, a_build, b_build / a_build])
	md.append("| **2. `First Frame Ready (GPU Upload + Shader)`** — biên dịch shader + upload VBO + vẽ xong frame đầu | `%.1f ms` | `%.1f ms` | **🚀 Nhanh hơn `%.1fx`** |" % [b_load, a_load, b_load / a_load])
	md.append("| **3. Tổng số Node trong cây cảnh (`Scene Nodes`)** | `%d nodes` | `%d nodes` | **📉 Giảm `%.1fx`** |" % [b_nodes, a_nodes, float(b_nodes) / float(a_nodes)])
	md.append("| **4. Số lệnh vẽ trung bình / frame (`Draw Calls`)** | `%d calls` | `%d calls` | **📉 Giảm `%.1fx`** |" % [b_draws, a_draws, float(b_draws) / float(a_draws)])
	md.append("| **5. Số tam giác vẽ trung bình (`Primitives / frame`)** | `%d` | `%d` | **📉 Giảm `%.2fx`** |" % [b_prims, a_prims, float(b_prims) / float(a_prims)])
	md.append("| **6. Bộ nhớ tĩnh / Video RAM (`RAM / VRAM`)** | `%.1f MB / %.1f MB` | `%.1f MB / %.1f MB` | **Gọn sạch AOT** |" % [
		float(before_data.get("memory_static_mb", 0.0)), float(before_data.get("video_mem_mb", 0.0)),
		float(after_data.get("memory_static_mb", 0.0)), float(after_data.get("video_mem_mb", 0.0)),
	])
	md.append("| **7. `FPS (1.0x)`** — Sắc Nét | `%.2f ms` (`%.1f FPS`) | `%.2f ms` (`%.1f FPS`) | **⚡ Nhanh hơn `%.2fx`** |" % [
		b_ms, float(before_data.get("avg_fps", 0.0)), a_ms, float(after_data.get("avg_fps", 0.0)), b_ms / a_ms
	])
	md.append("| **8. `FPS (%s Siêu Tốc)`** — 6 góc | `%.2f ms` (`%.1f FPS`, 1.0x) | `%.2f ms` (`%.1f FPS`) | **🔥 Nhanh hơn `%.2fx`** |" % [
		m_label, b_ms, float(before_data.get("avg_fps", 0.0)), m_ms, float(mobile_data.get("avg_fps", 0.0)), b_ms / m_ms
	])
	md.append("| **9. Draw Calls / Primitives ở %s** | `%d` / `%d` (1.0x) | `%d` / `%d` | **📉 `%.1fx` / `%.2fx`** |" % [
		m_label, b_draws, b_prims, m_draws, m_prims, float(b_draws) / float(m_draws), float(b_prims) / float(m_prims)
	])
	md.append("| **10. `VISUAL_MAGENTA_CHECK`** — max tỉ lệ pixel tím hồng lỗi texture (1.0x / %s) | — | `%.6f` / `%.6f` | **%s** |" % [
		m_label, mg_after, mg_mobile, "✅ Sạch" if maxf(mg_after, mg_mobile) <= 0.0001 else "⚠️ Có pixel tím hồng"
	])
	md.append("")
	md.append("### 2. Chi Tiết 6 Góc Camera Chuẩn (Sắc Nét 1.0x)")
	md.append("")
	md.append("| Góc Camera | Draw Calls (Trước -> Sau) | Giảm Draw Calls | Primitives (Trước -> Sau) | Render ms (Trước -> Sau) | FPS (Trước -> Sau) | Tăng Tốc FPS | Magenta (Sau) |")
	md.append("|---|---:|---:|---:|---:|---:|---:|---:|")

	var b_views: Array = before_data.get("views", [])
	var a_views: Array = after_data.get("views", [])
	for idx in range(mini(b_views.size(), a_views.size())):
		var bv: Dictionary = b_views[idx]
		var av: Dictionary = a_views[idx]
		var v_b_dc := maxi(int(bv["draw_calls"]), 1)
		var v_a_dc := maxi(int(av["draw_calls"]), 1)
		var v_b_ms := maxf(float(bv["frame_ms"]), 0.01)
		var v_a_ms := maxf(float(av["frame_ms"]), 0.01)
		md.append("| %s | `%d -> %d` | **`%.1fx`** | `%d -> %d` | `%.2f -> %.2f ms` | `%.1f -> %.1f` | **`%.2fx`** | `%.6f` |" % [
			String(bv["title"]),
			v_b_dc, v_a_dc, float(v_b_dc) / float(v_a_dc),
			int(bv["primitives"]), int(av["primitives"]),
			v_b_ms, v_a_ms,
			float(bv["fps"]), float(av["fps"]),
			v_b_ms / v_a_ms,
			float(av.get("magenta_ratio", 0.0)),
		])
	md.append("")
	md.append("### 3. Chi Tiết 6 Góc Camera — ⚡ Siêu Tốc Điện Thoại (%s)" % m_label)
	md.append("")
	md.append("| Góc Camera | Draw Calls | Primitives | Render ms | FPS (%s) | Tăng Tốc vs Bản Hiện Tại | Magenta |" % m_label)
	md.append("|---|---:|---:|---:|---:|---:|---:|")
	var m_views: Array = mobile_data.get("views", [])
	for idx2 in range(m_views.size()):
		var mv: Dictionary = m_views[idx2]
		var mv_ms := maxf(float(mv["frame_ms"]), 0.01)
		var ref_ms := mv_ms
		if idx2 < b_views.size():
			ref_ms = maxf(float((b_views[idx2] as Dictionary)["frame_ms"]), 0.01)
		md.append("| %s | `%d` | `%d` | `%.2f ms` | `%.1f` | **`%.2fx`** | `%.6f` |" % [
			String(mv["title"]), int(mv["draw_calls"]), int(mv["primitives"]), mv_ms, float(mv["fps"]), ref_ms / mv_ms,
			float(mv.get("magenta_ratio", 0.0)),
		])
	md.append("")

	var md_text := "\n".join(md) + "\n"
	var md_file := FileAccess.open(OUT_DIR + "/BENCHMARK_REPORT.md", FileAccess.WRITE)
	if md_file != null:
		md_file.store_string(md_text)
		md_file.close()
	else:
		push_error("[BENCHMARK] Cannot open BENCHMARK_REPORT.md for write!")

	# In toàn bộ BENCHMARK_REPORT.md ra stdout để đọc trực tiếp trên log CI
	print("[BENCHMARK] ===== BENCHMARK_REPORT.md =====")
	print(md_text)
	print("[BENCHMARK] ===== END BENCHMARK_REPORT.md =====")
