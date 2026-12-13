extends Node3D
## Scene khởi động siêu tốc cho bản đóng gói Cao Nguyên Ultra (.pck Web & Windows 64-bit).
## - Nạp trực tiếp res://build_baked/truong_cao_nguyen_ultra.scn (< 0.2 s, 0 chạy sinh mesh thủ tục).
## - Ánh sáng Golden Hour / Night + Environment ACES Filmic chuẩn HD-2D (khóa cố định tránh ANGLE recompile shader):
##   MSAA_DISABLED, Sky INCREMENTAL radiance 32, AMBIENT_SOURCE_COLOR, REFLECTION_SOURCE_DISABLED, Fog DEPTH cố định, Glow TẮT,
##   SHADOW_ORTHOGONAL 1-pass + Shadow Atlas 1024/512/512 + HARD (46 m @1.0x / 32 m @0.75x / 22 m @0.60x).
## - Tương thích 100% điều khiển đi bộ 1.70 m (NguoiTest1m7: WASD/chuột + cảm ứng điện thoại mượt gọn),
##   nút quay vòng 3 nấc ✨ Sắc Nét (1.0x) -> ⚡ Mượt (0.75x) -> 🚀 Siêu Tốc (0.60x) và bộ đếm FPS / Draw Calls / RAM trực tiếp.

const ULTRA_SCN_PATH := "res://build_baked/truong_cao_nguyen_ultra.scn"
const FALLBACK_SCN_PATH := "res://maps/truong_cao_nguyen/truong_cao_nguyen.tscn"
const SKY_SHADER := preload("res://hd2d/shaders/sky.gdshader")

@export var focus: Vector3 = Vector3(12.0, 2.5, -2.0)
@export var distance: float = 148.0
@export var fov: float = 21.0
@export var sun_golden: Vector2 = Vector2(-40.0, 27.0)
@export var moon: Vector2 = Vector2(-6.0, 20.0)

# Giao diện tương thích 100% với characters/nguoi_test_1m7/nguoi_test_1m7.gd và benchmark_before_after.gd
var cam: Camera3D
var tilt: Variant = null
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial

var _has_cam_pose: bool = false
var _cam_pose_pos: Vector3 = Vector3.ZERO
var _cam_pose_look: Vector3 = Vector3.ZERO
var hud_on: bool = true

var yaw_deg: float = -24.0
var pitch_deg: float = 22.0
var zoom: float = 0.0
var pan_offset: Vector3 = Vector3.ZERO

var night: float = 0.0
var night_target: float = 0.0
var ultra_fast_scale: bool = false
var scale_level: int = 0 # 0 = 1.0x, 1 = 0.75x, 2 = 0.60x

const SCALE_FACTORS: Array[float] = [1.0, 0.75, 0.60]
const SHADOW_DISTANCES: Array[float] = [46.0, 32.0, 22.0]
const CAM_FAR_LEVELS: Array[float] = [165.0, 128.0, 96.0]
const SCALE_LABELS: Array[String] = ["✨ Sắc Nét (1.0x)", "⚡ Mượt (0.75x)", "🚀 Siêu Tốc (0.60x)"]
const SCALE_TAGS: Array[String] = ["1.0x", "0.75x", "0.60x"]
var cold_load_ms: float = 0.0

var _campus_node: Node3D
var _actor: Node3D
var _hud_layer: CanvasLayer
var _perf_label: Label
var _btn_scale: Button
var _btn_mode: Button
var _btn_light: Button
var _touch_box: Control
var _joy_base: Panel
var _joy_knob: Panel

var _perf_timer: float = 0.0
var _orbit_dragging: bool = false
var _pan_dragging: bool = false
var _joy_touch_idx: int = -1
var _look_touch_idx: int = -1
var _joy_vec: Vector2 = Vector2.ZERO


func _ready() -> void:
	var t0: int = Time.get_ticks_usec()
	var force_sync_cli: bool = false
	for arg in OS.get_cmdline_user_args():
		var sa: String = String(arg)
		if sa == "--no-hud" or sa == "--bench" or sa.begins_with("--shot="):
			hud_on = false
			force_sync_cli = true
	for arg in OS.get_cmdline_args():
		var sa2: String = String(arg)
		if sa2 == "--no-hud" or sa2 == "--bench" or sa2.begins_with("--shot="):
			hud_on = false
			force_sync_cli = true

	RenderingServer.global_shader_parameter_set("wind_dir", Vector2(0.85, 0.52).normalized())
	RenderingServer.global_shader_parameter_set("water_level", -1000.0)

	if OS.has_feature("web") and not force_sync_cli:
		if DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios"):
			scale_level = 2
	_apply_scale_level(scale_level)
	_setup_environment()
	_setup_sun()
	_setup_camera()
	_apply_lighting(0.0)

	if not OS.has_feature("web") or force_sync_cli:
		_load_baked_campus()
		_setup_hud()
		cold_load_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		print("[ULTRA_BOOT] Loaded in %.2f ms (MSAA=OFF, Ortho 1-Pass Shadow %.0fm, Glow=OFF, Sky=INCREMENTAL)" % [cold_load_ms, SHADOW_DISTANCES[scale_level]])
	else:
		_setup_hud()
		_staged_web_boot(t0)


## Giữ nguyên chữ ký cũ cho benchmark_before_after.gd: true -> nấc 0.75x, false -> nấc 1.0x.
func _configure_viewport_ultra(use_fast_075: bool) -> void:
	_apply_scale_level(1 if use_fast_075 else 0)


func _configure_viewport_scale(target_scale: float) -> void:
	set_ultra_quality_scale(target_scale)


func set_ultra_quality_scale(target_scale: float) -> void:
	if target_scale <= 0.65:
		_apply_scale_level(2)
	elif target_scale <= 0.88:
		_apply_scale_level(1)
	else:
		_apply_scale_level(0)
	get_viewport().scaling_3d_scale = clampf(target_scale, 0.35, 1.0)


func _apply_scale_level(level: int) -> void:
	scale_level = clampi(level, 0, SCALE_FACTORS.size() - 1)
	ultra_fast_scale = scale_level > 0
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = false
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = SCALE_FACTORS[scale_level]
	var shadow_dist: float = SHADOW_DISTANCES[scale_level]
	if scale_level == 0:
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		shadow_dist = 46.0
	elif scale_level == 1:
		RenderingServer.directional_shadow_atlas_set_size(512, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		shadow_dist = 32.0
	else:
		RenderingServer.directional_shadow_atlas_set_size(512, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		shadow_dist = 22.0
	if sun != null:
		sun.directional_shadow_max_distance = shadow_dist
	if _btn_scale != null:
		_btn_scale.text = SCALE_LABELS[scale_level]


func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	# Glow TẮT mặc định: cắt trọn chuỗi blur mip toàn màn hình (~50 ms/frame trên GPU di động), giữ ảnh pixel sắc nét.
	env.glow_enabled = false
	env.glow_normalized = false
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 1.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var glow_levels: Array[float] = [0.0, 0.6, 1.0, 1.0, 0.8, 0.5, 0.3]
	for i in range(7):
		env.set_glow_level(i, glow_levels[i])
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.sdfgi_enabled = false
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 96.0
	env.fog_depth_end = 455.0
	env.fog_depth_curve = 1.35
	env.fog_aerial_perspective = 0.0
	env.fog_sky_affect = 0.15
	env.fog_sun_scatter = 0.0
	env.adjustment_enabled = false
	env.adjustment_brightness = 1.00
	env.adjustment_contrast = 1.01
	env.adjustment_saturation = 1.04

	var attrs := CameraAttributesPractical.new()
	var we := WorldEnvironment.new()
	we.name = "UltraWorldEnv"
	we.environment = env
	we.camera_attributes = attrs
	add_child(we)
	_apply_scale_level(scale_level)


func _setup_sun() -> void:
	sun = DirectionalLight3D.new()
	sun.name = "UltraSun"
	sun.shadow_enabled = true
	# 1 shadow pass duy nhất (Orthogonal) thay cho 2 split -> giảm một nửa số lần vẽ lại cảnh vào shadow map.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = SHADOW_DISTANCES[scale_level]
	sun.directional_shadow_blend_splits = false
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 0.9
	sun.shadow_bias = 0.032
	sun.shadow_normal_bias = 1.15
	add_child(sun)


func _setup_camera() -> void:
	cam = Camera3D.new()
	cam.name = "UltraCamera3D"
	cam.fov = fov
	cam.near = 0.25
	cam.far = 320.0
	cam.current = true
	add_child(cam)
	_update_orbit_camera()


func _load_baked_campus() -> void:
	var candidates: Array[String] = [ULTRA_SCN_PATH, FALLBACK_SCN_PATH]
	for scn_path in candidates:
		if not ResourceLoader.exists(scn_path):
			continue
		var packed := load(scn_path) as PackedScene
		if packed == null:
			push_error("[ULTRA_BOOT] Could not load scene resource: " + scn_path)
			continue
		var inst := packed.instantiate()
		if inst is Node3D:
			_campus_node = inst as Node3D
			add_child(_campus_node)
			_actor = _campus_node.get_node_or_null("NguoiTest1m7") as Node3D
			if _actor == null:
				_actor = _campus_node.find_child("NguoiTest1m7", true, false) as Node3D
			return
		if inst != null:
			inst.queue_free()
	push_error("[ULTRA_BOOT] Failed to load both ULTRA_SCN_PATH and FALLBACK_SCN_PATH!")


func _js_stage(text: String, pct: int) -> void:
	if not OS.has_feature("web"):
		return
	var clamped_pct: int = clampi(pct, 0, 100)
	var cmd: String = "window.__ultraBootStage && window.__ultraBootStage(%s, %d)" % [JSON.stringify(text), clamped_pct]
	JavaScriptBridge.eval(cmd, true)


func _js_ready() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.__ultraBootReady && window.__ultraBootReady()", true)


func _js_error(msg: String) -> void:
	if not OS.has_feature("web"):
		return
	var safe_msg: String = JSON.stringify(msg)
	var cmd: String = "window.__ultraBootError ? window.__ultraBootError(%s) : console.error(%s)" % [safe_msg, safe_msg]
	JavaScriptBridge.eval(cmd, true)


func _collect_geometry_nodes(node: Node, out_nodes: Array[GeometryInstance3D], out_vis: Array[bool]) -> void:
	if node is GeometryInstance3D:
		var gi: GeometryInstance3D = node as GeometryInstance3D
		out_nodes.append(gi)
		out_vis.append(gi.visible)
		gi.visible = false
	for child in node.get_children():
		_collect_geometry_nodes(child, out_nodes, out_vis)


func _staged_web_boot(t0_usec: int) -> void:
	_js_stage("Đang nạp khuôn viên 5%", 5)
	await get_tree().process_frame

	var target_path: String = ""
	var candidates: Array[String] = [ULTRA_SCN_PATH, FALLBACK_SCN_PATH]
	for scn_path in candidates:
		if ResourceLoader.exists(scn_path):
			target_path = scn_path
			break

	if target_path == "":
		var miss_err: String = "[ULTRA_BOOT] Không tìm thấy gói cảnh đã bake trong .pck!"
		push_error(miss_err)
		_js_error(miss_err)
		return

	var packed: PackedScene = null
	var req_err: Error = ResourceLoader.load_threaded_request(target_path, "PackedScene")
	if req_err == OK:
		var prog: Array = []
		var last_disp_pct: int = -1
		var last_ratio: float = -1.0
		var stalled_frames: int = 0
		while true:
			prog.clear()
			var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(target_path, prog)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				var ratio: float = clampf(float(prog[0]), 0.0, 1.0) if prog.size() > 0 else 0.0
				if absf(ratio - last_ratio) < 0.0001:
					stalled_frames += 1
				else:
					last_ratio = ratio
					stalled_frames = 0
				var disp_pct: int = 5 + int(round(ratio * 40.0))
				var load_pct_100: int = int(round(ratio * 100.0))
				if disp_pct != last_disp_pct:
					last_disp_pct = disp_pct
					_js_stage("Đang nạp khuôn viên %d%%" % load_pct_100, disp_pct)
				if stalled_frames >= 90:
					_js_stage("Đang hoàn tất nạp khuôn viên...", 42)
					await get_tree().process_frame
					var forced_res: Resource = ResourceLoader.load_threaded_get(target_path)
					packed = forced_res as PackedScene
					break
				await get_tree().process_frame
			elif st == ResourceLoader.THREAD_LOAD_LOADED:
				var loaded_res: Resource = ResourceLoader.load_threaded_get(target_path)
				packed = loaded_res as PackedScene
				break
			else:
				break

	if packed == null:
		_js_stage("Đang nạp khuôn viên...", 42)
		await get_tree().process_frame
		packed = load(target_path) as PackedScene

	if packed == null and target_path != FALLBACK_SCN_PATH and ResourceLoader.exists(FALLBACK_SCN_PATH):
		packed = load(FALLBACK_SCN_PATH) as PackedScene

	if packed == null:
		var load_err: String = "[ULTRA_BOOT] Không thể nạp PackedScene trên WebGL2: " + target_path
		push_error(load_err)
		_js_error(load_err)
		return

	_js_stage("Đang dựng cây cảnh 3D...", 45)
	await get_tree().process_frame

	var inst: Node = packed.instantiate()
	if not (inst is Node3D):
		if inst != null:
			inst.queue_free()
		var type_err: String = "[ULTRA_BOOT] Scene gốc không phải Node3D!"
		push_error(type_err)
		_js_error(type_err)
		return

	_campus_node = inst as Node3D
	var geo_nodes: Array[GeometryInstance3D] = []
	var geo_orig_vis: Array[bool] = []
	_collect_geometry_nodes(_campus_node, geo_nodes, geo_orig_vis)

	add_child(_campus_node)
	_actor = _campus_node.get_node_or_null("NguoiTest1m7") as Node3D
	if _actor == null:
		_actor = _campus_node.find_child("NguoiTest1m7", true, false) as Node3D
	if _actor != null:
		_actor.set_process(false)
		_actor.set_process_unhandled_input(false)

	await get_tree().process_frame

	var total_geo: int = geo_nodes.size()
	var batch_size: int = 24
	var idx: int = 0
	while idx < total_geo:
		var end_idx: int = mini(idx + batch_size, total_geo)
		while idx < end_idx:
			var gi: GeometryInstance3D = geo_nodes[idx]
			if is_instance_valid(gi):
				gi.visible = geo_orig_vis[idx]
			idx += 1
		var compile_pct: int = 45 + int(round((float(idx) / float(maxi(total_geo, 1))) * 53.0))
		_js_stage("Biên dịch shader %d/%d" % [idx, total_geo], compile_pct)
		await RenderingServer.frame_post_draw

	if _actor != null and is_instance_valid(_actor):
		_actor.set_process(true)
		_actor.set_process_unhandled_input(true)

	_js_stage("Hoàn tất vào trường...", 100)
	await get_tree().process_frame
	await get_tree().process_frame

	cold_load_ms = float(Time.get_ticks_usec() - t0_usec) / 1000.0
	print("[ULTRA_BOOT] READY staged_ms=%.0f" % cold_load_ms)
	_js_ready()


func _setup_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "UltraHUD"
	_hud_layer.layer = 10
	_hud_layer.visible = hud_on
	add_child(_hud_layer)

	# 1. Góc trái trên: Bộ đếm FPS / Draw Calls / Triangles / RAM
	var perf_panel := PanelContainer.new()
	perf_panel.position = Vector2(12, 10)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.11, 0.76)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	perf_panel.add_theme_stylebox_override("panel", sb)

	_perf_label = Label.new()
	_perf_label.add_theme_font_size_override("font_size", 13)
	_perf_label.add_theme_color_override("font_color", Color(0.76, 0.98, 0.82))
	_perf_label.text = "⚡ ULTRA READY..."
	perf_panel.add_child(_perf_label)
	_hud_layer.add_child(perf_panel)

	# 2. Góc phải trên: Thanh nút chuyển độ phân giải, góc nhìn & giờ sáng
	var bar := HBoxContainer.new()
	bar.anchor_left = 1.0
	bar.anchor_right = 1.0
	bar.offset_left = -520.0
	bar.offset_right = -12.0
	bar.offset_top = 10.0
	bar.offset_bottom = 46.0
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 8)
	_hud_layer.add_child(bar)

	_btn_scale = _make_hud_button(SCALE_LABELS[scale_level])
	_btn_scale.pressed.connect(_on_toggle_scale)
	bar.add_child(_btn_scale)

	_btn_mode = _make_hud_button("🚶 Đi Bộ 1.7m")
	_btn_mode.pressed.connect(_on_cycle_walk_mode)
	bar.add_child(_btn_mode)

	_btn_light = _make_hud_button("☀️ Hoàng Hôn")
	_btn_light.pressed.connect(_on_toggle_lighting)
	bar.add_child(_btn_light)

	# 3. Cụm cảm ứng điện thoại mượt gọn (Joystick trái + nút Nhảy phải)
	_touch_box = Control.new()
	_touch_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_touch_box)
	_touch_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_joy_base = Panel.new()
	_joy_base.size = Vector2(116, 116)
	_joy_base.anchor_top = 1.0
	_joy_base.anchor_bottom = 1.0
	_joy_base.offset_left = 26.0
	_joy_base.offset_right = 142.0
	_joy_base.offset_top = -144.0
	_joy_base.offset_bottom = -28.0
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jb_style := StyleBoxFlat.new()
	jb_style.bg_color = Color(0.10, 0.14, 0.18, 0.36)
	jb_style.border_color = Color(0.85, 0.92, 1.0, 0.42)
	jb_style.set_border_width_all(2)
	jb_style.set_corner_radius_all(58)
	_joy_base.add_theme_stylebox_override("panel", jb_style)
	_touch_box.add_child(_joy_base)

	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(46, 46)
	_joy_knob.position = Vector2(35, 35)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jk_style := StyleBoxFlat.new()
	jk_style.bg_color = Color(0.92, 0.96, 1.0, 0.68)
	jk_style.set_corner_radius_all(23)
	_joy_knob.add_theme_stylebox_override("panel", jk_style)
	_joy_base.add_child(_joy_knob)

	var btn_jump := _make_hud_button("⤴ Nhảy")
	btn_jump.anchor_left = 1.0
	btn_jump.anchor_right = 1.0
	btn_jump.anchor_top = 1.0
	btn_jump.anchor_bottom = 1.0
	btn_jump.offset_left = -112.0
	btn_jump.offset_right = -24.0
	btn_jump.offset_top = -92.0
	btn_jump.offset_bottom = -44.0
	btn_jump.pressed.connect(_on_jump_pressed)
	_touch_box.add_child(btn_jump)


func _make_hud_button(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.14, 0.20, 0.84)
	sb.border_color = Color(0.45, 0.72, 0.95, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	b.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.18, 0.26, 0.36, 0.92)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	return b


func _on_toggle_scale() -> void:
	_apply_scale_level((scale_level + 1) % SCALE_FACTORS.size())


func _on_cycle_walk_mode() -> void:
	if _actor == null:
		return
	var cur := int(_actor.get("walk_mode"))
	var nxt := (cur + 1) % 3
	_actor.set("walk_mode", nxt)
	_sync_mode_button_text(nxt)


func _sync_mode_button_text(m: int) -> void:
	if _btn_mode == null:
		return
	if m == 1:
		_btn_mode.text = "🚶 Góc 1 (1.7m)"
	elif m == 2:
		_btn_mode.text = "🏃 Góc 3 (1.7m)"
	else:
		_btn_mode.text = "🦅 Toàn Cảnh"


func _on_toggle_lighting() -> void:
	night_target = 1.0 if night_target < 0.5 else 0.0
	if _btn_light != null:
		_btn_light.text = "🌙 Ban Đêm" if night_target > 0.5 else "☀️ Hoàng Hôn"


func _on_jump_pressed() -> void:
	if _actor != null and bool(_actor.get("_on_ground")):
		_actor.set("_vel_y", 4.2)
		_actor.set("_on_ground", false)


func _sun_dir(az_deg: float, el_deg: float) -> Vector3:
	var az := deg_to_rad(az_deg)
	var el := deg_to_rad(el_deg)
	return Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az)).normalized()


func _lerp_hex(a: String, b: String, k: float) -> Color:
	return Color.html(a).lerp(Color.html(b), k)


func _apply_lighting(n: float) -> void:
	RenderingServer.global_shader_parameter_set("night", n)
	RenderingServer.global_shader_parameter_set("rain", 0.0)
	RenderingServer.global_shader_parameter_set("wetness", 0.0)
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0)
	RenderingServer.global_shader_parameter_set("wind_dir", Vector2(0.85, 0.52).normalized())
	RenderingServer.global_shader_parameter_set("water_level", -1000.0)

	var to_light := _sun_dir(sun_golden.x, sun_golden.y).slerp(_sun_dir(moon.x, moon.y), n)
	sun.transform = Transform3D(Basis.looking_at(-to_light, Vector3.UP), Vector3.ZERO)
	sun.light_color = _lerp_hex("#ffb46e", "#8fa8ff", n)
	sun.light_energy = lerpf(4.4 * 0.72 * 0.70, 0.65 * 0.72, n)

	env.ambient_light_energy = lerpf(0.92, 0.68, n)
	env.ambient_light_sky_contribution = 0.44
	env.ambient_light_color = _lerp_hex("#6f7fb8", "#2a3a78", n).lerp(Color(0.67, 0.67, 0.71), (1.0 - n) * 0.60)
	env.fog_light_color = _lerp_hex("#d8c2a8", "#1e2a50", n)
	env.glow_hdr_threshold = lerpf(1.0, 1.3, n)
	env.fog_density = lerpf(0.85, 0.95, n)
	env.tonemap_exposure = lerpf(1.0, 1.15, n)

	sky_mat.set_shader_parameter("zenith", _lerp_hex("#5f86c4", "#0a1430", n))
	sky_mat.set_shader_parameter("horizon", _lerp_hex("#ffc48c", "#30406e", n))
	sky_mat.set_shader_parameter("below", _lerp_hex("#9a8a7a", "#141a30", n))
	sky_mat.set_shader_parameter("sun_glow", _lerp_hex("#ff8a40", "#3a5aa0", n))
	sky_mat.set_shader_parameter("disc", lerpf(0.99955, 0.99925, n))


func _cam_fwd_from(y_deg: float, p_deg: float) -> Vector3:
	var yr := deg_to_rad(y_deg)
	var pr := deg_to_rad(p_deg)
	return Vector3(sin(yr) * cos(pr), -sin(pr), -cos(yr) * cos(pr)).normalized()


func _update_orbit_camera() -> void:
	if cam == null:
		return
	if not _has_cam_pose and _actor != null and int(_actor.get("walk_mode")) != 0:
		cam.far = CAM_FAR_LEVELS[scale_level]
	else:
		cam.far = 320.0
	if _has_cam_pose and not _cam_pose_pos.is_equal_approx(_cam_pose_look):
		cam.fov = fov
		cam.near = 0.10
		cam.global_position = _cam_pose_pos
		cam.look_at(_cam_pose_look, Vector3.UP)
		return
	var cur_dist := clampf(distance + zoom, 4.0, 260.0)
	var fwd := _cam_fwd_from(yaw_deg, pitch_deg)
	var target_pt := focus + pan_offset
	cam.fov = fov
	cam.near = 0.35 if cur_dist > 22.0 else 0.12
	cam.global_position = target_pt - fwd * cur_dist
	cam.look_at(target_pt, Vector3.UP)


func _unhandled_input(e: InputEvent) -> void:
	var in_walk := _actor != null and int(_actor.get("walk_mode")) != 0

	# Điều khiển cảm ứng đa điểm (Joystick di chuyển bên trái + Xoay mắt bên phải)
	if e is InputEventScreenTouch:
		var st := e as InputEventScreenTouch
		if st.pressed:
			var joy_center := _joy_base.global_position + _joy_base.size * 0.5 if _joy_base != null else Vector2(84, 600)
			if in_walk and _joy_touch_idx == -1 and st.position.distance_to(joy_center) <= 90.0:
				_joy_touch_idx = st.index
				_update_joystick(st.position, joy_center)
			elif _look_touch_idx == -1:
				_look_touch_idx = st.index
		else:
			if st.index == _joy_touch_idx:
				_joy_touch_idx = -1
				_joy_vec = Vector2.ZERO
				if _joy_knob != null:
					_joy_knob.position = Vector2(35, 35)
			elif st.index == _look_touch_idx:
				_look_touch_idx = -1
		return

	if e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		if sd.index == _joy_touch_idx and _joy_base != null:
			_update_joystick(sd.position, _joy_base.global_position + _joy_base.size * 0.5)
		elif sd.index == _look_touch_idx:
			var rel_x: float = clampf(sd.relative.x, -60.0, 60.0)
			var rel_y: float = clampf(sd.relative.y, -60.0, 60.0)
			if in_walk and _actor != null:
				_actor.set("_look_yaw", float(_actor.get("_look_yaw")) - rel_x * 0.0045)
				_actor.set("_look_pitch", clampf(float(_actor.get("_look_pitch")) - rel_y * 0.0038, -1.25, 1.25))
			else:
				yaw_deg += rel_x * 0.28
				pitch_deg = clampf(pitch_deg + rel_y * 0.22, 7.0, 85.0)
		return

	# Điều khiển chuột Toàn Cảnh khi walk_mode == 0
	if not in_walk:
		if e is InputEventMouseButton:
			var mb := e as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				_orbit_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE:
				_pan_dragging = mb.pressed
			elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				zoom = clampf(zoom - 8.0, -distance + 5.0, 120.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				zoom = clampf(zoom + 8.0, -distance + 5.0, 120.0)
		elif e is InputEventMouseMotion:
			var mm := e as InputEventMouseMotion
			if _orbit_dragging:
				yaw_deg += mm.relative.x * 0.26
				pitch_deg = clampf(pitch_deg + mm.relative.y * 0.20, 7.0, 85.0)
			elif _pan_dragging:
				var fwd_flat := _cam_fwd_from(yaw_deg, 0.0)
				var right_flat := fwd_flat.cross(Vector3.UP).normalized()
				var pan_scale := clampf((distance + zoom) * 0.0016, 0.02, 0.45)
				pan_offset -= (right_flat * mm.relative.x - fwd_flat * mm.relative.y) * pan_scale


func _update_joystick(pos: Vector2, center: Vector2) -> void:
	var delta := pos - center
	var max_r := 42.0
	if delta.length() > max_r:
		delta = delta.normalized() * max_r
	if _joy_knob != null:
		_joy_knob.position = Vector2(35, 35) + delta
	_joy_vec = Vector2(delta.x / max_r, -delta.y / max_r)


func _process(delta: float) -> void:
	if _hud_layer != null and _hud_layer.visible != hud_on:
		_hud_layer.visible = hud_on

	if absf(night - night_target) > 0.001:
		night = move_toward(night, night_target, delta * 0.65)
		_apply_lighting(night)

	var cur_mode := int(_actor.get("walk_mode")) if _actor != null else 0
	if cam != null:
		if not _has_cam_pose and _actor != null and cur_mode != 0:
			cam.far = CAM_FAR_LEVELS[scale_level]
		else:
			cam.far = 320.0
	if _touch_box != null:
		_touch_box.visible = hud_on and (cur_mode != 0)
	_sync_mode_button_text(cur_mode)

	if _joy_touch_idx != -1 and _actor != null and cur_mode != 0:
		_actor.set("_pad_mx", _joy_vec.x)
		_actor.set("_pad_mz", _joy_vec.y)
		_actor.set("_pad_timer", 0.15)

	if cur_mode == 0:
		var orbit_k := float(int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_Q)))
		if absf(orbit_k) > 0.01:
			yaw_deg += orbit_k * delta * 64.0
		var pitch_k := float(int(Input.is_key_pressed(KEY_Z)) - int(Input.is_key_pressed(KEY_X)))
		if absf(pitch_k) > 0.01:
			pitch_deg = clampf(pitch_deg + pitch_k * delta * 32.0, 7.0, 85.0)
		_update_orbit_camera()
	elif _has_cam_pose:
		_update_orbit_camera()

	if hud_on and _perf_label != null:
		_perf_timer -= delta
		if _perf_timer <= 0.0:
			_perf_timer = 0.35
			var fps := Engine.get_frames_per_second()
			var frame_ms := 1000.0 / maxf(fps, 1.0)
			var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			var ram_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / (1024.0 * 1024.0)
			var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
			var scale_tag: String = SCALE_TAGS[scale_level]
			_perf_label.text = "⚡ %d FPS (%.1f ms) | Draw Calls: %d | Tris: %dk | RAM: %.0f MB | VRAM: %.0f MB [%s]" % [
				int(round(fps)),
				frame_ms,
				draws,
				int(round(float(prims) / 1000.0)),
				ram_mb,
				vram_mb,
				scale_tag,
			]
