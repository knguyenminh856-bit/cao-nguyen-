extends Node3D
## HD-2D rig — GL Compatibility / Web (HTML5) + Desktop ready:
## Full 360° orbit yaw (Q/E or Right-Drag), adjustable pitch 6°..86° (Z/X or Right-Drag Y),
## 2D ground-plane pan (Left/Middle-Drag), deep zoom, quick 5-angle preset tour (Tab),
## sun/moon, depth fog, fragment tilt-shift DOF, and multi-floor / per-wing cutaway.

const Kit := preload("res://hd2d/core/kit.gd")
const Wind := preload("res://hd2d/core/wind.gd")
const Flora := preload("res://hd2d/core/flora.gd")
const SKY := preload("res://hd2d/shaders/sky.gdshader")
const POST := preload("res://hd2d/shaders/post.gdshader")
const TiltShift := preload("res://hd2d/core/tiltshift.gd")
const TEXEL := 32.0

const ANGLE_PRESETS := [
	{"name": "Front courtyard (0°)", "yaw": 0.0, "pitch": 17.0, "zoom": 0.0},
	{"name": "Isometric corner (-42°)", "yaw": -42.0, "pitch": 26.0, "zoom": 2.0},
	{"name": "Left outer 3-floor flank (-85°)", "yaw": -85.0, "pitch": 20.0, "zoom": 0.0},
	{"name": "Rear 3-floor facade (180°)", "yaw": 180.0, "pitch": 21.0, "zoom": 0.0},
	{"name": "Right outer 3-floor flank (85°)", "yaw": 85.0, "pitch": 20.0, "zoom": 0.0},
	{"name": "High overview (38° / 46° pitch)", "yaw": 38.0, "pitch": 46.0, "zoom": 6.0},
]

@export var focus := Vector3(0.0, 2.9, -2.0)
@export var distance := 40.0
@export var fov := 21.0
@export var sun_golden := Vector2(-40.0, 27.0)
@export var moon := Vector2(-6.0, 20.0)

var cam: Camera3D
var env: Environment
var refl_env: Environment
var attrs: CameraAttributesPractical
var tilt: MeshInstance3D
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var water: Node3D
var refl_vp: SubViewport
var refl_cam: Camera3D
var post_mat: ShaderMaterial
var hud: Label
var toast: Label
var rain_fx: CPUParticles3D
var rain_mat: StandardMaterial3D

var night := 0.0
var night_target := 0.0
var rain := 0.0
var rain_target := 0.0
var cutaway_floor := -1
var cutaway_wing := "all"
var _has_floor_arg := false
var _has_wing_arg := false
var _has_yaw_arg := false
var _has_pitch_arg := false
var _has_cam_pose := false
var _has_cam_pos := false
var _has_cam_look := false
var _cam_pose_pos := Vector3.ZERO
var _cam_pose_look := Vector3.ZERO

var yaw_deg := 0.0
var yaw_target := 0.0
var pitch_deg := Kit.CAM_PITCH
var pitch_target := Kit.CAM_PITCH
var pan_offset := Vector3.ZERO
var zoom := 0.0
var angle_idx := 0

var t := 0.0
var dragging := false
var orbiting := false
var _touches: Dictionary = {}
var touch_mode: String = "pan"
var _pinch_dist := 0.0
var _pinch_center := Vector2.ZERO
var hud_t := 0.0
var hud_on := true
var toast_t := 0.0
var fog_on := true
var dof_on := true
var bloom_on := true
var high_q := false
var shot_path := ""
var shot_delay := 4.0
var shot_taken := false
var bench := false
var fps_next := 10.0
var _focus_start := Vector3.ZERO
var _actor_start := Vector3.ZERO
var _actor_tracked := false


func _is_compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _parse_vec3_arg(s: String) -> Vector3:
	var parts := s.split(",")
	if parts.size() >= 3:
		return Vector3(parts[0].strip_edges().to_float(), parts[1].strip_edges().to_float(), parts[2].strip_edges().to_float())
	return Vector3.ZERO


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			shot_path = a.substr(7)
		elif a.begins_with("--shot-delay="):
			shot_delay = a.substr(13).to_float()
		elif a == "--preset=night":
			night = 1.0
			night_target = 1.0
		elif a == "--rain":
			rain = 1.0
			rain_target = 1.0
		elif a.begins_with("--floor="):
			cutaway_floor = a.substr(8).to_int()
			_has_floor_arg = true
		elif a.begins_with("--wing="):
			cutaway_wing = a.substr(7)
			_has_wing_arg = true
		elif a.begins_with("--yaw="):
			yaw_deg = a.substr(6).to_float()
			yaw_target = yaw_deg
			_has_yaw_arg = true
		elif a.begins_with("--pitch="):
			pitch_deg = clampf(a.substr(8).to_float(), 6.0, 86.0)
			pitch_target = pitch_deg
			_has_pitch_arg = true
		elif a.begins_with("--zoom="):
			zoom = a.substr(7).to_float()
		elif a.begins_with("--cam-pos="):
			var raw_pos := a.substr(10)
			if raw_pos.split(",").size() >= 3:
				_cam_pose_pos = _parse_vec3_arg(raw_pos)
				_has_cam_pos = true
		elif a.begins_with("--cam-look="):
			var raw_look := a.substr(11)
			if raw_look.split(",").size() >= 3:
				_cam_pose_look = _parse_vec3_arg(raw_look)
				_has_cam_look = true
		elif a.begins_with("--fov="):
			fov = clampf(a.substr(6).to_float(), 12.0, 100.0)
			if cam != null:
				cam.fov = fov
		elif a == "--high":
			high_q = true
		elif a == "--bench":
			bench = true
	_has_cam_pose = _has_cam_pos and _has_cam_look


func _cam_fwd_from(y_deg: float, p_deg: float) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(y_deg)) * (Basis(Vector3.RIGHT, deg_to_rad(-p_deg)) * Vector3.FORWARD)


func _ready() -> void:
	_parse_args()
	_focus_start = focus
	RenderingServer.global_shader_parameter_set("wind_dir", Wind.DIR)
	_environment()
	_camera()
	_sun()
	_rain()
	_post_and_hud()
	_late_setup.call_deferred()


func _exit_tree() -> void:
	Kit.clear_caches()
	Flora.clear_caches()


func _late_setup() -> void:
	water = get_tree().get_first_node_in_group("hd2d_water")
	RenderingServer.global_shader_parameter_set("water_level", water.global_position.y if water else -1000.0)
	if water:
		_reflection()
	var fn := get_tree().get_first_node_in_group("hd2d_focus") as Node3D
	if fn:
		_actor_start = fn.global_position
		_actor_tracked = true
	if (_has_floor_arg or _has_wing_arg) and not get_tree().get_nodes_in_group("hd2d_building").is_empty():
		if _has_wing_arg and not _has_floor_arg and cutaway_floor < 0:
			cutaway_floor = 0
		_apply_building_cutaway(cutaway_floor, cutaway_wing)
		if shot_path != "" and not _has_yaw_arg:
			yaw_deg = yaw_target
	_apply()
	if _has_cam_pose and not OS.get_cmdline_user_args().has("--dof"):
		dof_on = false
		if tilt:
			tilt.dof_enabled = false
	_set_quality(high_q)
	_refresh_hud_text()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scale="):
			get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			get_viewport().scaling_3d_scale = a.substr(8).to_float()
		elif a.begins_with("--hide="):
			for nm in a.substr(7).split(","):
				var n := find_child(nm, true, false) as Node3D
				if n:
					n.visible = false
				else:
					push_warning("--hide: no node named " + nm)
		elif a == "--nodof":
			dof_on = false
			tilt.dof_enabled = false
		elif a == "--novol" or a == "--nofog":
			fog_on = false
			env.fog_enabled = false


func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_AUTOMATIC
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 1.8
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7:
		env.set_glow_level(i, [0.0, 0.6, 1.0, 1.0, 0.8, 0.5, 0.3][i])
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 48.0
	env.fog_depth_end = 230.0
	env.fog_depth_curve = 1.35
	env.fog_aerial_perspective = 0.38
	env.fog_sky_affect = 0.2
	env.fog_sun_scatter = 0.25
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.1
	attrs = CameraAttributesPractical.new()
	var we := WorldEnvironment.new()
	we.environment = env
	we.camera_attributes = attrs
	add_child(we)


func _camera() -> void:
	cam = Camera3D.new()
	cam.fov = fov
	cam.near = 0.5
	cam.far = 700.0
	cam.cull_mask = 0xFFFFF
	add_child(cam)
	if _has_cam_pose and not _cam_pose_pos.is_equal_approx(_cam_pose_look):
		cam.near = 0.12
		cam.position = _cam_pose_pos
		cam.look_at(_cam_pose_look, Vector3.UP)
	else:
		cam.position = focus - _cam_fwd_from(yaw_deg, pitch_deg) * distance
		cam.look_at(focus)
	cam.current = true
	tilt = TiltShift.new()
	cam.add_child(tilt)


func _sun() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.0
	sun.shadow_blur = 1.2
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	add_child(sun)


func _rain() -> void:
	var rq := QuadMesh.new()
	rq.size = Vector2(1.0 / TEXEL, 0.55)
	rain_mat = StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.75, 0.8, 0.9, 0.0)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	rain_mat.roughness = 0.1
	rain_mat.backlight_enabled = true
	rain_mat.backlight = Color(0.5, 0.5, 0.5)
	rq.material = rain_mat
	rain_fx = CPUParticles3D.new()
	rain_fx.amount = 1800
	rain_fx.lifetime = 1.3
	rain_fx.mesh = rq
	rain_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_fx.emission_box_extents = Vector3(26, 0.5, 16)
	rain_fx.direction = Vector3(0.15, -1, 0.05)
	rain_fx.spread = 2.0
	rain_fx.initial_velocity_min = 16.0
	rain_fx.initial_velocity_max = 19.0
	rain_fx.gravity = Vector3(0, -4, 0)
	rain_fx.position = Vector3(focus.x, 16, focus.z)
	rain_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_fx.emitting = false
	add_child(rain_fx)


func _reflection() -> void:
	refl_vp = SubViewport.new()
	refl_vp.name = "Reflection"
	if not _is_compat():
		refl_vp.use_hdr_2d = true
	refl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	refl_vp.positional_shadow_atlas_size = 0
	add_child(refl_vp)
	refl_env = env.duplicate()
	refl_env.glow_enabled = false
	refl_env.adjustment_enabled = false
	refl_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	refl_env.fog_density = 0.012
	refl_cam = Camera3D.new()
	refl_cam.fov = fov
	refl_cam.near = 0.5
	refl_cam.far = 700.0
	refl_cam.cull_mask = 1 | 16
	refl_cam.environment = refl_env
	refl_cam.attributes = CameraAttributesPractical.new()
	refl_vp.add_child(refl_cam)
	refl_cam.current = true
	water.material.set_shader_parameter("reflection_tex", refl_vp.get_texture())
	_resize_reflection()
	get_viewport().size_changed.connect(_resize_reflection)


func _resize_reflection() -> void:
	if refl_vp == null:
		return
	var s := get_viewport().get_visible_rect().size
	var k := 0.5 if high_q else 0.45
	refl_vp.size = Vector2i(max(64, int(s.x * k)), max(64, int(s.y * k)))


func _refresh_hud_text() -> void:
	if hud == null:
		return
	var bldgs := get_tree().get_nodes_in_group("hd2d_building")
	var has_bldg := not bldgs.is_empty()
	if has_bldg and tilt:
		tilt.far_start = 16.0
	var b_hint := "  WASD walk  3 floor  4 wing" if has_bldg else ""
	hud.text = "%s    Q/E/RDrag 360°  Z/X pitch  Tab angles%s  0 reset  1/2/R time  G DOF  H HUD" % [ProjectSettings.get_setting("application/config/name"), b_hint]


func _post_and_hud() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 1
	add_child(cl)
	var cr := ColorRect.new()
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_mat = ShaderMaterial.new()
	post_mat.shader = POST
	cr.material = post_mat
	cl.add_child(cr)
	var hl := CanvasLayer.new()
	hl.layer = 2
	add_child(hl)
	hud = Label.new()
	_refresh_hud_text()
	hud.position = Vector2(22, 16)
	hud.add_theme_font_size_override("font_size", 15)
	hud.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	hud.add_theme_constant_override("shadow_offset_x", 1)
	hud.add_theme_constant_override("shadow_offset_y", 1)
	hl.add_child(hud)
	toast = Label.new()
	toast.position = Vector2(22, 46)
	toast.add_theme_font_size_override("font_size", 15)
	toast.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	toast.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	toast.modulate.a = 0.0
	hl.add_child(toast)
	if shot_path != "" or OS.get_cmdline_user_args().has("--nohud"):
		hl.visible = false


func _toast(s: String) -> void:
	toast.text = s
	toast_t = 2.4


func _sun_dir(az_deg: float, el_deg: float) -> Vector3:
	var az := deg_to_rad(az_deg)
	var el := deg_to_rad(el_deg)
	return Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))


func _c(a: String, b: String, k: float) -> Color:
	return Color.html(a).lerp(Color.html(b), k)


func _wing_yaw_target(w: String) -> float:
	match w:
		"left":
			return 16.0
		"right":
			return -16.0
	return 0.0


func _apply_building_cutaway(f: int, w: String) -> void:
	var bldgs := get_tree().get_nodes_in_group("hd2d_building")
	if bldgs.is_empty():
		return
	var max_f := 3
	for b in bldgs:
		if b.get("floors") != null:
			max_f = maxi(max_f, int(b.get("floors")))
	if f >= max_f:
		f = -1
	elif f < -1:
		f = max_f - 1
	cutaway_floor = f
	cutaway_wing = w
	if not _has_yaw_arg and (w == "left" or w == "right") and f >= 0:
		yaw_target = _wing_yaw_target(w)
	for b in bldgs:
		b.set("auto_cutaway", false)
		b.set("cutaway_wing", cutaway_wing)
		b.set("active_floor", cutaway_floor)
	if cutaway_floor < 0:
		_toast("Cutaway: Exterior (all 3 floors)")
	else:
		_toast("Cutaway: Floor %d (%s wing)" % [cutaway_floor + 1, cutaway_wing])


func _cycle_wing() -> void:
	var bldgs := get_tree().get_nodes_in_group("hd2d_building")
	if bldgs.is_empty():
		return
	var opts: Array[String] = ["all", "left", "center", "right"]
	if bldgs[0].has_method("available_wings"):
		opts = bldgs[0].call("available_wings")
	var idx := opts.find(cutaway_wing)
	var next_w := opts[(idx + 1) % opts.size()]
	var f := cutaway_floor if cutaway_floor >= 0 else 0
	_apply_building_cutaway(f, next_w)


func _cycle_angle_preset() -> void:
	angle_idx = (angle_idx + 1) % ANGLE_PRESETS.size()
	var pr: Dictionary = ANGLE_PRESETS[angle_idx]
	yaw_target = pr["yaw"]
	pitch_target = pr["pitch"]
	zoom = pr["zoom"]
	pan_offset = Vector3.ZERO
	_toast("Camera: " + String(pr["name"]))


func _apply() -> void:
	var n := night
	var r := rain
	RenderingServer.global_shader_parameter_set("night", n)
	RenderingServer.global_shader_parameter_set("rain", r)
	RenderingServer.global_shader_parameter_set("wetness", r)
	RenderingServer.global_shader_parameter_set("wind_strength", 1.0 + r * 0.7)
	var to_light := _sun_dir(sun_golden.x, sun_golden.y).slerp(_sun_dir(moon.x, moon.y), n)
	sun.transform = Transform3D(Basis.looking_at(-to_light, Vector3.UP), Vector3.ZERO)
	Kit.night = n
	Kit.rain = r
	Kit.sun_dir = to_light
	if water:
		var wm: ShaderMaterial = water.material
		wm.set_shader_parameter("sun_dir", to_light)
		wm.set_shader_parameter("sun_col", _c("#ffc890", "#b8c8ff", n))
		wm.set_shader_parameter("glint", lerp(16.0, 5.0, n) * (1.0 - r * 0.8))
		wm.set_shader_parameter("glint_lo", lerp(0.94, 0.995, n))
	var sun_scale := 0.72 if _is_compat() else 1.0
	sun.light_color = _c("#ffb46e", "#8fa8ff", n)
	sun.light_energy = lerp(4.4, 0.6, n) * (1.0 - r * 0.7) * sun_scale
	env.ambient_light_energy = lerp(0.68, 0.62, n)
	env.ambient_light_sky_contribution = 0.48
	env.ambient_light_color = _c("#6f7fb8", "#2a3a78", n)
	sky_mat.set_shader_parameter("zenith", _c("#5f86c4", "#0a1430", n).lerp(Color.html("#5a6478"), r * 0.6))
	sky_mat.set_shader_parameter("horizon", _c("#ffc48c", "#30406e", n).lerp(Color.html("#8a8e98"), r * 0.6))
	sky_mat.set_shader_parameter("below", _c("#9a8a7a", "#141a30", n))
	sky_mat.set_shader_parameter("sun_glow", _c("#ff8a40", "#3a5aa0", n) * (1.0 - r * 0.7))
	sky_mat.set_shader_parameter("disc", lerp(0.99955, 0.99925, n))
	env.fog_light_color = _c("#d8c2a8", "#1e2a50", n).lerp(Color.html("#7a808c"), r * 0.5)
	env.glow_hdr_threshold = lerp(1.0, 1.3, n)
	env.fog_density = lerp(0.85, 0.95, n) + r * 0.15
	env.tonemap_exposure = lerp(1.0, 1.15, n)
	var m := Kit.materials()
	m["glass"].set_shader_parameter("emissive", lerp(0.45, 0.8, n))
	m["lamp"].set_shader_parameter("emissive", lerp(2.2, 3.0, n))
	get_tree().call_group("hd2d_preset", "apply_preset", n, r)
	rain_mat.albedo_color = Color(0.78, 0.83, 0.92, 0.36 * r)
	rain_fx.emitting = r > 0.02
	post_mat.set_shader_parameter("shadow_tint", _c("#c8d8ff", "#c8d4ff", n))
	post_mat.set_shader_parameter("high_tint", _c("#fff0dc", "#ffe8cc", n))


func _set_quality(high: bool) -> void:
	high_q = high
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	if not _is_compat():
		env.ssao_enabled = high
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if high else Viewport.SCREEN_SPACE_AA_SMAA
	tilt.max_coc = 22.0 if high else 18.0
	tilt.taps = 36 if high else 24
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if high else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0 if high else 85.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if high else RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 1.0
	_resize_reflection()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1:
				night_target = 0.0
				_toast("Golden hour")
			KEY_2:
				night_target = 1.0
				_toast("Night")
			KEY_3, KEY_BRACKETRIGHT:
				_apply_building_cutaway(cutaway_floor + 1, cutaway_wing)
			KEY_BRACKETLEFT:
				_apply_building_cutaway(cutaway_floor - 1, cutaway_wing)
			KEY_4:
				_cycle_wing()
			KEY_TAB:
				_cycle_angle_preset()
			KEY_0:
				angle_idx = 0
				yaw_target = 0.0
				pitch_target = Kit.CAM_PITCH
				pan_offset = Vector3.ZERO
				zoom = 0.0
				for b in get_tree().get_nodes_in_group("hd2d_building"):
					b.set("auto_cutaway", true)
				cutaway_floor = -1
				cutaway_wing = "all"
				_toast("Camera & auto-cutaway reset")
			KEY_R:
				rain_target = 1.0 - rain_target
				_toast("Rain " + ("on" if rain_target > 0.5 else "off"))
			KEY_F:
				fog_on = not fog_on
				env.fog_enabled = fog_on
				_toast("Depth fog " + ("on" if fog_on else "off"))
			KEY_G:
				dof_on = not dof_on
				tilt.dof_enabled = dof_on
				_toast("Depth of field " + ("on" if dof_on else "off"))
			KEY_B:
				bloom_on = not bloom_on
				env.glow_enabled = bloom_on
				_toast("Bloom " + ("on" if bloom_on else "off"))
			KEY_V, KEY_F5:
				_set_quality(not high_q)
				_toast("Quality: " + ("high" if high_q else "balanced"))
			KEY_H:
				hud_on = not hud_on
			KEY_P:
				_save_shot()
			KEY_ESCAPE:
				get_tree().quit()
		hud_t = 0.0
	elif e is InputEventScreenTouch:
		if e.pressed:
			_touches[e.index] = e.position
		else:
			_touches.erase(e.index)
		if _touches.size() >= 2:
			var keys := _touches.keys()
			keys.sort()
			var p0: Vector2 = _touches[keys[0]]
			var p1: Vector2 = _touches[keys[1]]
			_pinch_dist = p0.distance_to(p1)
			_pinch_center = (p0 + p1) * 0.5
		else:
			_pinch_dist = 0.0
		hud_t = 0.0
	elif e is InputEventScreenDrag:
		if not _touches.has(e.index):
			_touches[e.index] = e.position - e.relative
		if _touches.size() == 1:
			_touches[e.index] = e.position
			if touch_mode == "orbit":
				yaw_target -= e.relative.x * 0.28
				pitch_target = clampf(pitch_target + e.relative.y * 0.20, 6.0, 86.0)
			else:
				var cf := _cam_fwd_from(yaw_deg, 0.0)
				var cr := cf.cross(Vector3.UP).normalized()
				var fwd_xz := Vector3(cf.x, 0.0, cf.z).normalized()
				var cur_dist_now := clampf(distance + zoom, 3.0, 260.0)
				var pan_scale := maxf(0.004, cur_dist_now * 0.0018)
				pan_offset += (-cr * e.relative.x + fwd_xz * e.relative.y) * pan_scale
				pan_offset.x = clampf(pan_offset.x, -180.0, 180.0)
				pan_offset.z = clampf(pan_offset.z, -180.0, 180.0)
		elif _touches.size() >= 2:
			var keys := _touches.keys()
			keys.sort()
			var k0: int = int(keys[0])
			var k1: int = int(keys[1])
			var p0_prev: Vector2 = _touches[k0]
			var p1_prev: Vector2 = _touches[k1]
			var d_prev := _pinch_dist if _pinch_dist > 0.0 else p0_prev.distance_to(p1_prev)
			var mid_prev := _pinch_center if _pinch_dist > 0.0 else (p0_prev + p1_prev) * 0.5
			_touches[e.index] = e.position
			if e.index == k0 or e.index == k1:
				var p0_now: Vector2 = _touches[k0]
				var p1_now: Vector2 = _touches[k1]
				var d_now := p0_now.distance_to(p1_now)
				var mid_now := (p0_now + p1_now) * 0.5
				var cur_dist_now := clampf(distance + zoom, 3.0, 260.0)
				if d_prev > 1.0 and d_now > 1.0:
					var next_dist := clampf(cur_dist_now * (d_prev / maxf(1.0, d_now)), 3.0, 260.0)
					zoom = next_dist - distance
					cur_dist_now = next_dist
				var mid_delta := mid_now - mid_prev
				var cf := _cam_fwd_from(yaw_deg, 0.0)
				var cr := cf.cross(Vector3.UP).normalized()
				var fwd_xz := Vector3(cf.x, 0.0, cf.z).normalized()
				var pan_scale := maxf(0.004, cur_dist_now * 0.0018)
				pan_offset += (-cr * mid_delta.x + fwd_xz * mid_delta.y) * pan_scale
				pan_offset.x = clampf(pan_offset.x, -180.0, 180.0)
				pan_offset.z = clampf(pan_offset.z, -180.0, 180.0)
				_pinch_dist = d_now
				_pinch_center = mid_now
		hud_t = 0.0
	elif e is InputEventMouseButton:
		if e.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.shift_pressed:
				orbiting = e.pressed
			else:
				dragging = e.pressed
		elif e.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = e.pressed
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			orbiting = e.pressed
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			var cur_dist_now := clampf(distance + zoom, 3.0, 260.0)
			var step := maxf(0.8, cur_dist_now * 0.12)
			zoom = clampf(zoom - step, 3.0 - distance, 260.0 - distance)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			var cur_dist_now := clampf(distance + zoom, 3.0, 260.0)
			var step := maxf(0.8, cur_dist_now * 0.12)
			zoom = clampf(zoom + step, 3.0 - distance, 260.0 - distance)
	elif e is InputEventMouseMotion:
		if e.device == InputEvent.DEVICE_ID_EMULATION or not _touches.is_empty():
			return
		if dragging:
			var cf := _cam_fwd_from(yaw_deg, 0.0)
			var cr := cf.cross(Vector3.UP).normalized()
			var fwd_xz := Vector3(cf.x, 0.0, cf.z).normalized()
			var cur_dist_now := clampf(distance + zoom, 3.0, 260.0)
			var pan_scale := maxf(0.004, cur_dist_now * 0.0018)
			pan_offset += (-cr * e.relative.x + fwd_xz * e.relative.y) * pan_scale
			pan_offset.x = clampf(pan_offset.x, -180.0, 180.0)
			pan_offset.z = clampf(pan_offset.z, -180.0, 180.0)
		elif orbiting:
			yaw_target -= e.relative.x * 0.28
			pitch_target = clampf(pitch_target + e.relative.y * 0.2, 6.0, 86.0)
		hud_t = 0.0


func _save_shot() -> void:
	var dir := ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(dir)
	var p := "%s/shot_%s.png" % [dir, Time.get_datetime_string_from_system().replace(":", "-")]
	get_viewport().get_texture().get_image().save_png(p)
	_toast("Saved " + p.get_file())
	print("screenshot: ", p)


var bench_t := 0.0
var bench_n := 0
func _bench(delta: float) -> void:
	if t < 6.0:
		return
	bench_t += delta
	bench_n += 1
	if t >= 16.0:
		print("BENCH %s: %.1f fps avg (%.2f ms)  draws %d  prims %d  at %s" % [" ".join(OS.get_cmdline_user_args()), bench_n / bench_t, bench_t * 1000.0 / bench_n,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), str(get_viewport().get_visible_rect().size)])
		get_tree().quit()


func _process(delta: float) -> void:
	t += delta
	if bench:
		_bench(delta)
	var nn := move_toward(night, night_target, delta * 0.4)
	var rr := move_toward(rain, rain_target, delta * 0.5)
	if nn != night or rr != rain:
		night = nn
		rain = rr
		_apply()

	# Continuous keyboard 360° orbit (Q / E) and pitch tilt (Z / X)
	var orbit_key := float(int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_Q)))
	if absf(orbit_key) > 0.01:
		yaw_target += orbit_key * delta * 68.0
		hud_t = 0.0
	var pitch_key := float(int(Input.is_key_pressed(KEY_Z)) - int(Input.is_key_pressed(KEY_X)))
	if absf(pitch_key) > 0.01:
		pitch_target = clampf(pitch_target + pitch_key * delta * 34.0, 6.0, 86.0)
		hud_t = 0.0

	var fn := get_tree().get_first_node_in_group("hd2d_focus") as Node3D
	var bldgs := get_tree().get_nodes_in_group("hd2d_building")
	var auto_yaw := 0.0
	if not bldgs.is_empty() and bldgs[0].get("auto_cutaway") == true:
		var af: int = bldgs[0].get("active_floor")
		var aw: String = bldgs[0].get("cutaway_wing")
		if af >= 0:
			auto_yaw = _wing_yaw_target(aw)

	var desired_yaw := yaw_target + auto_yaw
	if shot_path != "":
		yaw_deg = desired_yaw
		pitch_deg = pitch_target
	else:
		# Shortest-angle lerp across 360° wrap
		var diff := fposmod(desired_yaw - yaw_deg + 180.0, 360.0) - 180.0
		yaw_deg += diff * clampf(delta * 6.5, 0.0, 1.0)
		pitch_deg = lerpf(pitch_deg, pitch_target, clampf(delta * 6.5, 0.0, 1.0))

	var cur_fwd := _cam_fwd_from(yaw_deg, pitch_deg)
	var right := cur_fwd.cross(Vector3.UP).normalized()
	var cur_dist := clampf(distance + zoom, 3.0, 260.0)

	if not _actor_tracked:
		var move_x := float(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
		var move_z := float(int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)))
		if absf(move_x) > 0.01 or absf(move_z) > 0.01:
			var move_fwd := _cam_fwd_from(yaw_deg, 0.0)
			var move_right := move_fwd.cross(Vector3.UP).normalized()
			var move_vec := (move_right * move_x + move_fwd * move_z).normalized()
			var move_speed := maxf(6.0, cur_dist * 0.45)
			pan_offset += move_vec * move_speed * delta
			pan_offset.x = clampf(pan_offset.x, -180.0, 180.0)
			pan_offset.z = clampf(pan_offset.z, -180.0, 180.0)
			hud_t = 0.0

	var dyn_focus := _focus_start + pan_offset
	if fn and _actor_tracked:
		var delta_actor := fn.global_position - _actor_start
		if delta_actor.length_squared() > 0.01:
			dyn_focus += delta_actor * Vector3(0.65, 0.75, 0.65)
	focus = focus.lerp(dyn_focus, clampf(delta * 6.0, 0.0, 1.0)) if shot_path == "" else dyn_focus

	if _has_cam_pose:
		cam.fov = fov
		cam.near = 0.12
		cam.position = _cam_pose_pos
		cam.look_at(_cam_pose_look, Vector3.UP)
		if tilt:
			tilt.focus_distance = maxf(0.8, (_cam_pose_look - cam.global_position).length())
	else:
		var drift_k := clampf(cur_dist / 28.0, 0.03, 1.0)
		var drift := (right * sin(t * 0.11) * 0.45 + Vector3.UP * sin(t * 0.17) * 0.18) * drift_k if not orbiting and not dragging and _touches.is_empty() else Vector3.ZERO
		cam.near = 0.12 if cur_dist < 18.0 else 0.5
		cam.position = focus - cur_fwd * cur_dist + drift
		cam.look_at(focus)
		var fp: Vector3 = fn.focus_point() if fn and fn.has_method("focus_point") and absf(fposmod(yaw_deg + 180.0, 360.0) - 180.0) < 25.0 and pan_offset.length_squared() < 1.0 else focus
		var yaw_away := clampf(absf(fposmod(yaw_deg + 180.0, 360.0) - 180.0) / 38.0, 0.0, 1.0)
		tilt.near_start = lerpf(3.0, 17.5, yaw_away) # keep outer U-wings & rear facade crisp when orbiting 360°!
		tilt.focus_distance = maxf(0.8, (fp - cam.global_position).dot(-cam.global_basis.z))
	if water and refl_cam:
		var b := cam.global_basis
		var mirror := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
		var p := cam.global_position
		p.y = 2.0 * water.global_position.y - p.y
		refl_cam.global_transform = Transform3D(Basis(-mirror.call(b.x), mirror.call(b.y), mirror.call(b.z)), p)
		if high_q or Engine.get_process_frames() % 2 == 0:
			refl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	hud_t += delta
	hud.modulate.a = (clamp(1.0 - (hud_t - 7.5) / 1.5, 0.0, 1.0) if hud_on else 0.0)
	toast_t -= delta
	toast.modulate.a = clamp(toast_t, 0.0, 1.0)
	if shot_path != "" and not shot_taken and t >= shot_delay:
		shot_taken = true
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(shot_path)
		print("shot saved: ", shot_path, " ", img.get_size())
		get_tree().quit()
	if t >= fps_next:
		fps_next += 10.0
		print("FPS %d at %s (%s quality)" % [Engine.get_frames_per_second(), str(get_viewport().get_visible_rect().size), "high" if high_q else "balanced"])
