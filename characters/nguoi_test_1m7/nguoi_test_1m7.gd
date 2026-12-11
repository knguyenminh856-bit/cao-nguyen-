@tool
extends "res://hd2d/core/gen.gd"
## Nhân vật kiêm bộ điều khiển đi bộ nhập vai 1.70 m (1 u = 1 m = 32 texels, Origin đáy chân (0,0,0), mặt trước +Z).
## Hỗ trợ: Toàn cảnh (0), Góc nhìn thứ nhất 1m7 (1), Góc nhìn thứ ba 1m7 (2), leo cầu thang 3 lầu & cầu nối JS WebGL2.


var _side_bed_bounds: Dictionary = {}
const SideBeds := preload("res://models/san_bai/khung_bon_cay/khung_bon_cay.gd")
const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const LEVELS_U_FLOOR: Array[float] = [0.45, 3.85, 7.25]
const LEVELS_U_LANDING: Array[float] = [0.45, 2.15, 5.55]
var _west_ground: Node
var _planter_ground: Node
var _left_class_block: Node

@export var body_height := 1.70:
	set(v):
		body_height = clampf(v, 1.20, 2.20)
		_queue()
@export var eye_height := 1.59:
	set(v):
		eye_height = clampf(v, 1.00, 2.10)
		_queue()
@export_enum("ToanCanh:0", "GocNhin1_1m7:1", "GocNhin3_1m7:2") var walk_mode := 0:
	set(v):
		walk_mode = clampi(v, 0, 2)
		_on_walk_mode_changed()
@export var auto_enter_on_map := true
@export var walk_speed := 4.8
@export var run_speed := 9.2

var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D

var _in_map := false
var _in_classroom := false
var _rig: Node
var _orig_fov := 21.0
var _orig_dof := true
var _has_orig_rig := false

var _look_yaw := 0.0
var _look_pitch := 0.03
var _vel_y := 0.0
var _on_ground := true
var _walk_phase := 0.0
var _gen_yaw := 0.0

var _frames_ready := 0
var _auto_done := false
var _mouse_dragging := false
var _is_web := false
var _shot_blocked := false
var _pad_mx := 0.0
var _pad_mz := 0.0
var _pad_timer := 0.0
var _status_timer := 0.0
var _prev_walk_mode := 0


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-0.28, -0.22, 0.56, 0.44))


func _char_materials() -> Dictionary:
	var pal: Dictionary = Palette.materials()
	var m: Dictionary = {}
	m["da"] = Palette._smat(26, ["#b88368", "#d49f80", "#ecc0a2", "#fae0c8"], {"rough": 0.78, "spec": 0.14, "bump": 0.015})
	m["toc"] = Palette._smat(26, ["#12141a", "#1e222b", "#2c313d", "#3d4454"], {"rough": 0.72, "spec": 0.18, "bump": 0.02})
	m["ao"] = Palette._smat(26, ["#cbc6ba", "#dedad0", "#efece2", "#faf8f2"], {"rough": 0.84, "spec": 0.12, "bump": 0.015})
	m["co_ao"] = Palette._smat(26, ["#b8b3a8", "#d0cbc0", "#e6e2d8", "#f4f2eb"], {"rough": 0.82, "spec": 0.14, "bump": 0.015})
	m["quan"] = Palette._smat(26, ["#141c2c", "#1e2940", "#2a3854", "#3a4b6e"], {"rough": 0.82, "spec": 0.14, "bump": 0.02})
	m["giay"] = Palette._smat(26, ["#16161a", "#222329", "#30323a", "#444752"], {"rough": 0.60, "spec": 0.26, "bump": 0.015})
	m["de_giay"] = Palette._smat(26, ["#2b2a2d", "#3d3c40", "#525056", "#6b6970"], {"rough": 0.78, "spec": 0.16, "bump": 0.02})
	m["balo"] = Palette._smat(26, ["#253642", "#344b5c", "#466278", "#5b7c94"], {"rough": 0.76, "spec": 0.16, "bump": 0.02})
	m["mat"] = Palette._smat(26, ["#0c0e14", "#161a24", "#242a38", "#384052"], {"rough": 0.35, "spec": 0.45, "bump": 0.005})
	if pal.has("cot_trang"):
		m["vien_giay"] = pal["cot_trang"]
	return m


func _build(root: Node3D) -> void:
	_leg_l = null
	_leg_r = null
	_arm_l = null
	_arm_r = null

	var mats: Dictionary = _char_materials()
	var sc := body_height / 1.70
	var lo := Color(0.84, 0.85, 0.90)
	var mid := Color(0.92, 0.93, 0.96)
	var hi := Color.WHITE

	var b := Builder.new()
	b.mats = mats
	# Áo sơ mi trắng kem (y = 0.82 .. 1.35)
	b.box("ao", Transform3D(Basis(), Vector3(0.0, 1.085 * sc, 0.0)), Vector3(0.38, 0.53 * sc, 0.21), lo, hi, true)
	# Cổ áo & nẹp nút trước (+Z)
	b.boxp("co_ao", Vector3(0.0, 1.335 * sc, 0.015), Vector3(0.18, 0.045 * sc, 0.17), mid, hi)
	b.boxp("co_ao", Vector3(0.0, 1.09 * sc, 0.106), Vector3(0.026, 0.46 * sc, 0.014), mid, hi)
	# Thắt lưng tối (y = 0.82 .. 0.86)
	b.boxp("giay", Vector3(0.0, 0.84 * sc, 0.0), Vector3(0.385, 0.045 * sc, 0.215), lo, mid)
	# Balo nhỏ sau lưng (-Z, y = 0.94 .. 1.28) + 2 quai vai
	b.box("balo", Transform3D(Basis(), Vector3(0.0, 1.11 * sc, -0.17)), Vector3(0.27, 0.34 * sc, 0.13), lo, hi, true)
	b.boxp("balo", Vector3(0.0, 1.03 * sc, -0.238), Vector3(0.21, 0.14 * sc, 0.028), lo, mid)
	b.boxp("balo", Vector3(-0.115, 1.15 * sc, 0.105), Vector3(0.038, 0.32 * sc, 0.018), lo, mid)
	b.boxp("balo", Vector3(0.115, 1.15 * sc, 0.105), Vector3(0.038, 0.32 * sc, 0.018), lo, mid)
	b.boxp("balo", Vector3(-0.115, 1.345 * sc, -0.015), Vector3(0.040, 0.032 * sc, 0.22), mid, hi)
	b.boxp("balo", Vector3(0.115, 1.345 * sc, -0.015), Vector3(0.040, 0.032 * sc, 0.22), mid, hi)
	# Cổ (y = 1.35 .. 1.42)
	b.boxp("da", Vector3(0.0, 1.385 * sc, 0.0), Vector3(0.105, 0.075 * sc, 0.105), lo, mid)
	# Đầu & mặt (y = 1.42 .. 1.65)
	b.box("da", Transform3D(Basis(), Vector3(0.0, 1.535 * sc, 0.005)), Vector3(0.21, 0.23 * sc, 0.20), lo, hi, true)
	# Mắt, lông mày, mũi ở +Z
	b.boxp("mat", Vector3(-0.048, 1.545 * sc, 0.106), Vector3(0.030, 0.028 * sc, 0.014), lo, hi)
	b.boxp("mat", Vector3(0.048, 1.545 * sc, 0.106), Vector3(0.030, 0.028 * sc, 0.014), lo, hi)
	b.boxp("toc", Vector3(-0.048, 1.572 * sc, 0.106), Vector3(0.042, 0.012 * sc, 0.014), lo, mid)
	b.boxp("toc", Vector3(0.048, 1.572 * sc, 0.106), Vector3(0.042, 0.012 * sc, 0.014), lo, mid)
	b.boxp("da", Vector3(0.0, 1.515 * sc, 0.112), Vector3(0.024, 0.034 * sc, 0.020), lo, mid)
	# Mái tóc đen gọn (1.56 .. 1.70, chóp tóc chính xác = body_height)
	b.box("toc", Transform3D(Basis(), Vector3(0.0, 1.645 * sc, -0.010)), Vector3(0.225, 0.11 * sc, 0.225), lo, hi, true)
	b.box("toc", Transform3D(Basis(), Vector3(0.0, 1.575 * sc, -0.095)), Vector3(0.215, 0.12 * sc, 0.055), lo, mid, true)
	b.box("toc", Transform3D(Basis(), Vector3(0.0, 1.622 * sc, 0.088)), Vector3(0.215, 0.065 * sc, 0.055), lo, hi, true)
	root.add_child(b.commit("BodyMesh", true))

	for side in [-1, 1]:
		var sx: float = float(side)
		var leg := Node3D.new()
		leg.name = "LegL" if side < 0 else "LegR"
		leg.position = Vector3(sx * 0.105, 0.82 * sc, 0.0)
		root.add_child(leg)
		if side < 0:
			_leg_l = leg
		else:
			_leg_r = leg

		var bl := Builder.new()
		bl.mats = mats
		bl.boxp("quan", Vector3(0.0, -0.36 * sc, 0.0), Vector3(0.145, 0.72 * sc, 0.155), lo, hi)
		bl.box("giay", Transform3D(Basis(), Vector3(0.0, -0.755 * sc, 0.020)), Vector3(0.145, 0.07 * sc, 0.22), lo, hi, true)
		bl.box("de_giay", Transform3D(Basis(), Vector3(0.0, -0.805 * sc, 0.025)), Vector3(0.150, 0.03 * sc, 0.235), lo, mid, true)
		bl.box("giay", Transform3D(Basis(), Vector3(0.0, -0.785 * sc, 0.125)), Vector3(0.135, 0.05 * sc, 0.055), lo, hi, true)
		leg.add_child(bl.commit("LegMesh", true))

		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0 else "ArmR"
		arm.position = Vector3(sx * 0.255, 1.32 * sc, 0.0)
		root.add_child(arm)
		if side < 0:
			_arm_l = arm
		else:
			_arm_r = arm

		var ba := Builder.new()
		ba.mats = mats
		ba.box("ao", Transform3D(Basis(), Vector3(0.0, -0.10 * sc, 0.0)), Vector3(0.115, 0.28 * sc, 0.125), lo, hi, true)
		ba.box("da", Transform3D(Basis(), Vector3(0.0, -0.38 * sc, 0.0)), Vector3(0.095, 0.28 * sc, 0.10), lo, mid, true)
		arm.add_child(ba.commit("ArmMesh", true))

	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	var pm := PlaneMesh.new()
	pm.size = Vector2(0.76, 0.56)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_texture = gt
	sm.albedo_color = Color(0.05, 0.04, 0.08, 0.56)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.mesh = pm
	shadow.material_override = sm
	shadow.position = Vector3(0.0, 0.02, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.layers = 2
	root.add_child(shadow)


func _ready() -> void:
	super()
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--shot="):
			walk_mode = 0
			visible = false
			_shot_blocked = true
			set_process(false)
			set_process_unhandled_input(false)
			return

	if Engine.is_editor_hint():
		return

	process_priority = 100
	set_process(true)
	set_process_unhandled_input(true)
	_is_web = OS.has_feature("web")

	var p := get_parent()
	_in_map = (p != null and (p.name == "TruongCaoNguyen" or p.get_node_or_null("CongTrinh") != null))
	_in_classroom = (p != null and (p.name == "LopHocMau" or p.get_node_or_null("KhuBucGiang") != null))

	_find_rig()
	_prev_walk_mode = walk_mode
	_gen_yaw = _look_yaw + PI

	if _is_web:
		JavaScriptBridge.eval(
			"window.__cnWalkQueue = window.__cnWalkQueue || [];" +
			"window.__cnPopWalk = function(){ return window.__cnWalkQueue.length ? window.__cnWalkQueue.shift() : ''; };" +
			"window.__cnInputState = window.__cnInputState || { active: false, mx: 0, mz: 0, run: false, dyaw: 0, dpitch: 0, jump: false };" +
			"window.__cnConsumeInput = function(){ var s = window.__cnInputState; var out = JSON.stringify(s); s.dyaw = 0; s.dpitch = 0; s.jump = false; return out; };",
			true
		)


func _find_rig() -> void:
	if _has_orig_rig and _rig != null and is_instance_valid(_rig):
		return
	var n: Node = self
	while n != null:
		if n.get("_has_cam_pose") != null:
			_rig = n
			break
		n = n.get_parent()
	if _rig != null:
		var fv: Variant = _rig.get("fov")
		if fv != null and float(fv) > 1.0:
			_orig_fov = float(fv)
		var tilt: Variant = _rig.get("tilt")
		if tilt != null and tilt.get("dof_enabled") != null:
			_orig_dof = bool(tilt.get("dof_enabled"))
		_has_orig_rig = true


func _get_rig_cam() -> Camera3D:
	if _rig != null and is_instance_valid(_rig) and _rig.get("cam") != null:
		return _rig.get("cam") as Camera3D
	return get_viewport().get_camera_3d()


func _on_walk_mode_changed() -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	_find_rig()
	if walk_mode == 0:
		_restore_rig_camera()
	else:
		_gen_yaw = _look_yaw + PI
		if _gen != null:
			_gen.visible = (walk_mode == 2)
			if walk_mode == 2:
				_gen.rotation.y = _gen_yaw
	_prev_walk_mode = walk_mode


func _restore_rig_camera() -> void:
	if _rig != null and is_instance_valid(_rig) and _has_orig_rig:
		_rig.set("_has_cam_pose", false)
		_rig.set("fov", _orig_fov)
		var tilt: Variant = _rig.get("tilt")
		if tilt != null and tilt.get("dof_enabled") != null:
			tilt.set("dof_enabled", _orig_dof)
	var cam := _get_rig_cam()
	if cam != null:
		cam.fov = _orig_fov
		cam.near = 0.5
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _gen != null:
		_gen.visible = true
		_gen.rotation.y = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if Engine.is_editor_hint() or _shot_blocked:
		return

	if (_in_map or _in_classroom) and e is InputEventKey:
		var kv := e as InputEventKey
		if kv.pressed and not kv.echo:
			if kv.keycode == KEY_F:
				walk_mode = 0 if walk_mode == 1 else 1
				get_viewport().set_input_as_handled()
				return
			if kv.keycode == KEY_V:
				walk_mode = (walk_mode + 1) % 3
				get_viewport().set_input_as_handled()
				return

	if walk_mode == 0:
		return

	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_dragging = mb.pressed
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and mb.double_click:
				Input.mouse_mode = (
					Input.MOUSE_MODE_VISIBLE
					if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
					else Input.MOUSE_MODE_CAPTURED
				)
			get_viewport().set_input_as_handled()
			return

	if e is InputEventMouseMotion:
		var mm := e as InputEventMouseMotion
		if _mouse_dragging or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look_yaw -= mm.relative.x * 0.0045
			_look_pitch = clampf(_look_pitch - mm.relative.y * 0.0045, -1.28, 1.28)
			get_viewport().set_input_as_handled()
		return

	if e is InputEventScreenDrag:
		var sd := e as InputEventScreenDrag
		_look_yaw -= sd.relative.x * 0.005
		_look_pitch = clampf(_look_pitch - sd.relative.y * 0.005, -1.28, 1.28)
		get_viewport().set_input_as_handled()
		return

	if e is InputEventKey:
		var k := e as InputEventKey
		if k.pressed and not k.echo:
			match k.keycode:
				KEY_L:
					Input.mouse_mode = (
						Input.MOUSE_MODE_VISIBLE
						if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
						else Input.MOUSE_MODE_CAPTURED
					)
					get_viewport().set_input_as_handled()
					return
				KEY_ESCAPE:
					Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
					get_viewport().set_input_as_handled()
					return
				KEY_PAGEUP:
					_step_floor(1)
					get_viewport().set_input_as_handled()
					return
				KEY_PAGEDOWN:
					_step_floor(-1)
					get_viewport().set_input_as_handled()
					return
				KEY_SPACE:
					if _on_ground:
						_vel_y = 4.2
						_on_ground = false
					get_viewport().set_input_as_handled()
					return
		if k.keycode in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_Q, KEY_E, KEY_Z, KEY_X]:
			get_viewport().set_input_as_handled()


func _step_floor(dir: int) -> void:
	var in_u_body := (global_position.x >= 7.5 and global_position.x <= 59.4 and global_position.z >= -26.2 and global_position.z <= 3.3)
	var in_u_hole := (global_position.x > 17.0 and global_position.x < 50.0 and global_position.z > -15.2 and global_position.z <= 3.5)
	var in_left_bldg := (global_position.x >= -15.70 and global_position.x <= -6.58 and global_position.z >= -26.03 and global_position.z <= 2.93)
	var is_inside := (in_u_body and not in_u_hole) or in_left_bldg

	if dir > 0 and not is_inside:
		global_position = Vector3(33.45, 3.85, -16.4)
		_look_yaw = PI
		_look_pitch = 0.02
		_vel_y = 0.0
		_on_ground = true
		_gen_yaw = _look_yaw + PI
		return

	var levels: Array[float] = [0.45, 3.85, 7.25]
	var best := 0
	var best_d := 1e20
	for i in levels.size():
		var d: float = absf(global_position.y - levels[i])
		if d < best_d:
			best_d = d
			best = i
	best = clampi(best + dir, 0, levels.size() - 1)
	global_position.y = levels[best]
	_vel_y = 0.0
	_on_ground = true


func _teleport_preset(preset: String) -> void:
	var pos := global_position
	match preset:
		"gate":
			pos = Vector3(33.45, 0.028, 41.5)
			_look_yaw = 0.0
		"courtyard":
			pos = Vector3(33.45, 0.055, 8.5)
			_look_yaw = 0.0
		"u_f2":
			pos = Vector3(33.45, 3.85, -16.4)
			_look_yaw = PI
		"u_f3":
			pos = Vector3(33.45, 7.25, -16.4)
			_look_yaw = PI
		"left_alley":
			pos = Vector3(-1.0, 0.028, 10.0)
			_look_yaw = 0.25
		"sports":
			pos = Vector3(-58.0, 0.18, 0.0)
			_look_yaw = 0.0
		"shed":
			pos = Vector3(65.5, 0.028, -2.0)
			_look_yaw = 0.0
		"u_stair_center":
			pos = Vector3(33.45, 0.45, -18.8)
			_look_yaw = 0.0
		"u_stair_se":
			pos = Vector3(53.0, 0.45, 0.9)
			_look_yaw = -PI * 0.5
		"u_stair_sw":
			pos = Vector3(14.0, 0.45, 0.9)
			_look_yaw = PI * 0.5
		"classroom_front":
			pos = Vector3(0.0, 0.27, -3.15)
			_look_yaw = PI
		"classroom_back":
			pos = Vector3(0.0, 0.10, 3.45)
			_look_yaw = 0.0
		_:
			return
	global_position = pos
	_look_pitch = 0.02
	_vel_y = 0.0
	_on_ground = true
	_gen_yaw = _look_yaw + PI


func _nearest_level(candidates: Array[float], cur_y: float) -> float:
	if candidates.is_empty():
		return cur_y
	var best: float = candidates[0]
	var best_d: float = absf(best - cur_y)
	for i in range(1, candidates.size()):
		var h: float = candidates[i]
		var d: float = absf(h - cur_y)
		if d < best_d:
			best_d = d
			best = h
	return best


# Local footprint and dimensions belong to the building prefab. The inexpensive
# campus broad-phase avoids querying it anywhere outside the straight building.
func _sample_straight_east_strip(xz: Vector2) -> float:
	if xz.x < -6.65 or xz.x > -5.75 or xz.y < -26.45 or xz.y > 3.35:
		return NAN
	if not is_instance_valid(_left_class_block) and is_inside_tree():
		_left_class_block = get_node_or_null(^"../CongTrinh/KhungToaThangTrai")
	if is_instance_valid(_left_class_block) and _left_class_block.has_method("sample_east_apron_y"):
		return _left_class_block.call("sample_east_apron_y", xz)
	return NAN


func _sample_campus_floor_y(xz: Vector2, cur_y: float) -> float:
	var x := xz.x
	var z := xz.y

	# Bồn tròn trung tâm
	if xz.distance_to(Vector2(33.45, 17.55)) <= 2.45:
		return 0.34

	# 9 Bồn cỏ G1..G9 (0.16)
	if x >= 2.6 and x <= 6.2 and z >= -23.5 and z <= 3.3:
		return 0.16
	if x >= 2.6 and x <= 16.3 and z >= 5.7 and z <= 10.0:
		return 0.16
	if x >= 49.7 and x <= 63.0 and z >= 5.7 and z <= 10.0:
		return 0.16
	if SideBeds.side_bed_mask(x, z, _side_bed_bounds):
		return 0.16
	if x >= 24.0 and x <= 32.75 and z >= 13.9 and z <= 21.2 and xz.distance_to(Vector2(33.45, 17.55)) > 3.30:
		return 0.16
	if x >= 34.15 and x <= 42.2 and z >= 13.9 and z <= 21.2 and xz.distance_to(Vector2(33.45, 17.55)) > 3.30:
		if x >= 40.50 and z >= 19.50:
			if not is_instance_valid(_planter_ground) and is_inside_tree():
				_planter_ground = get_node_or_null(^"../CongTrinh/KhungBonCay")
			if is_instance_valid(_planter_ground) and _planter_ground.has_method("sample_g6_corner_y"):
				var height: float = _planter_ground.call("sample_g6_corner_y", xz)
				if is_finite(height):
					return height
		return 0.16
	if x >= 1.3 and x <= 20.15 and z >= 30.4 and z <= 35.55:
		return 0.16
	if x >= 38.45 and x <= 62.50 and z >= 30.4 and z <= 35.55:
		return 0.16

	# Bồn cây sát Tây nhà xe Đông
	if x >= 62.20 and x <= 64.65 and z >= -19.49 and z <= 1.80:
		return 0.14

	# Sảnh chính nhô trung tâm Tòa chữ U & bậc tam cấp trước sảnh (chỉ áp dụng ở tầng 1, tránh rơi xuyên tầng 2/3)
	var in_portico := (x >= 30.40 and x <= 36.50 and z > -15.19 and z <= -10.80)
	if cur_y < 1.8 and in_portico:
		if z >= -11.50:
			var t_port := clampf((-10.80 - z) / 0.70, 0.0, 1.0)
			return lerpf(0.055, 0.45, t_port)
		return 0.45

	# Bậc tam cấp mép hành lang lòng chữ U (0.055 -> 0.45) & bậc đầu hành lang Nam / cửa buồng thang ngoài tầng 1
	if cur_y < 1.8:
		if x > 17.00 and x < 50.00 and z > -15.19 and z <= 3.30:
			var t_step := 0.0
			# The west wing has a longitudinal rail, not a stair ramp across the pavers.
			if x >= 49.52 and (z <= -0.59 or (z >= -0.28 and z <= 2.82)):
				t_step = maxf(t_step, clampf((x - 49.52) / 0.48, 0.0, 1.0))
			# IMG_5524: the bench-front band from X=21.50 to the portico is flat paving, not stairs.
			if z <= -14.72 and (x < 21.50 or x > 36.50):
				t_step = maxf(t_step, clampf((-14.72 - z) / 0.48, 0.0, 1.0))
			if t_step > 0.0:
				return lerpf(0.055, 0.45, t_step)
		if z > 3.30 and z <= 3.75 and ((x >= 14.50 and x <= 17.00) or (x >= 50.00 and x <= 52.50)):
			return lerpf(0.028, 0.45, clampf((3.75 - z) / 0.45, 0.0, 1.0))
		if z >= -0.59 and z <= 2.59:
			if x >= 6.89 and x < 7.50:
				return lerpf(0.028, 0.45, clampf((x - 6.89) / 0.61, 0.0, 1.0))
			if x > 59.40 and x <= 60.01:
				return lerpf(0.028, 0.45, clampf((60.01 - x) / 0.61, 0.0, 1.0))
		if x >= -6.58 and x <= -6.10 and ((z >= -25.63 and z <= -22.39) or (z >= -13.54 and z <= -9.56) or (z >= -0.71 and z <= 2.53)):
			var step_y := lerpf(0.028, 0.45, clampf((-6.10 - x) / 0.48, 0.0, 1.0))
			var strip_y := _sample_straight_east_strip(xz)
			return maxf(step_y, strip_y) if is_finite(strip_y) else step_y
		if x >= -8.62 and x <= -7.02:
			if z >= -26.49 and z < -26.03:
				return lerpf(0.028, 0.45, clampf((z + 26.49) / 0.46, 0.0, 1.0))
			if z > 2.93 and z <= 3.39:
				return lerpf(0.028, 0.45, clampf((3.39 - z) / 0.46, 0.0, 1.0))
		if x >= -15.88 and x < -14.85 and z >= -13.03 and z <= -10.07:
			return lerpf(0.118, 0.45, clampf((x + 15.88) / 1.03, 0.0, 1.0))

	# Tòa chữ U & hệ 3 cầu thang 3D (1 cầu thang chính giữa chữ Y + 2 cầu thang đầu hồi SW & SE)
	var in_u_body := (x >= 7.50 and x <= 59.40 and z >= -26.20 and z <= 3.30)
	var in_u_hole := (x > 17.00 and x < 50.00 and z > -15.19 and z <= 3.50)
	if in_u_body and not in_u_hole:
		# 1. Cầu thang chính giữa chữ Y: world X in [30.27 .. 36.63], world Z in [-25.87 .. -18.00]
		if x >= 30.27 and x <= 36.63 and z >= -25.87 and z <= -18.00:
			if z > -18.60:
				return _nearest_level(LEVELS_U_FLOOR, cur_y)
			if z < -23.70:
				return _nearest_level(LEVELS_U_LANDING, cur_y)
			var t_north := clampf((-18.60 - z) / 5.10, 0.0, 1.0)
			if x >= 32.04 and x <= 34.86:
				var c_mid: Array[float] = [lerpf(0.45, 2.15, t_north), lerpf(3.85, 5.55, t_north)]
				return _nearest_level(c_mid, cur_y)
			if x < 31.88 or x > 35.02:
				var c_side: Array[float] = [0.45, lerpf(3.85, 2.15, t_north), lerpf(7.25, 5.55, t_north)]
				return _nearest_level(c_side, cur_y)
			var c_gap: Array[float] = [
				0.45,
				lerpf(0.45, 2.15, t_north),
				lerpf(3.85, 2.15, t_north),
				lerpf(3.85, 5.55, t_north),
				lerpf(7.25, 5.55, t_north),
			]
			return _nearest_level(c_gap, cur_y)

		# 2. Hai cầu thang đầu hồi ngoài cùng đối xứng (SW & SE): world Z in [-0.77 .. +2.90]
		var in_sw_stair := (x >= 7.50 and x <= 14.50)
		var in_se_stair := (x >= 52.50 and x <= 59.40)
		if z >= -0.77 and z <= 2.90 and (in_sw_stair or in_se_stair):
			var t_out := clampf((12.95 - x) / 3.25, 0.0, 1.0) if in_sw_stair else clampf((x - 53.95) / 3.25, 0.0, 1.0)
			if t_out <= 0.0:
				return _nearest_level(LEVELS_U_FLOOR, cur_y)
			if t_out >= 1.0:
				return _nearest_level(LEVELS_U_LANDING, cur_y)
			if z < 0.83:
				var c_out1: Array[float] = [lerpf(0.45, 2.15, t_out), lerpf(3.85, 5.55, t_out)]
				if t_out >= 0.72:
					c_out1.append(0.45)
				return _nearest_level(c_out1, cur_y)
			if z > 1.30:
				var c_out2: Array[float] = [0.45, lerpf(3.85, 2.15, t_out), lerpf(7.25, 5.55, t_out)]
				return _nearest_level(c_out2, cur_y)
			var c_out_gap: Array[float] = [
				lerpf(0.45, 2.15, t_out),
				lerpf(3.85, 2.15, t_out),
				lerpf(3.85, 5.55, t_out),
				lerpf(7.25, 5.55, t_out),
			]
			if t_out >= 0.72:
				c_out_gap.append(0.45)
			return _nearest_level(c_out_gap, cur_y)

		return _nearest_level(LEVELS_U_FLOOR, cur_y)

	# Tòa thẳng trái & 2 cầu thang U-switchback (hốc thang x in [-12.75 .. -9.95], chiếu nghỉ Tây [-12.75 .. -11.67])
	if x >= -15.70 and x <= -6.58 and z >= -26.03 and z <= 2.93:
		var north_stair := (z >= -21.75 and z <= -18.30)
		var south_stair := (z >= -0.90 and z <= 2.55)
		if x >= -12.75 and x <= -9.95 and (north_stair or south_stair):
			var z_mid := -20.025 if north_stair else 0.825
			var t_west := clampf((-9.95 - x) / 1.72, 0.0, 1.0)
			if t_west <= 0.0:
				return _nearest_level(LEVELS_U_FLOOR, cur_y)
			if t_west >= 1.0:
				return _nearest_level(LEVELS_U_LANDING, cur_y)
			if z < z_mid - 0.07:
				var c_l1: Array[float] = [lerpf(0.45, 2.15, t_west), lerpf(3.85, 5.55, t_west)]
				if t_west >= 0.72:
					c_l1.append(0.45)
				return _nearest_level(c_l1, cur_y)
			if z > z_mid + 0.07:
				var c_l2: Array[float] = [0.45, lerpf(3.85, 2.15, t_west), lerpf(7.25, 5.55, t_west)]
				return _nearest_level(c_l2, cur_y)
			var c_lgap: Array[float] = [
				lerpf(0.45, 2.15, t_west),
				lerpf(3.85, 2.15, t_west),
				lerpf(3.85, 5.55, t_west),
				lerpf(7.25, 5.55, t_west),
			]
			if t_west >= 0.72:
				c_lgap.append(0.45)
			return _nearest_level(c_lgap, cur_y)
		return _nearest_level(LEVELS_U_FLOOR, cur_y)

	# Thềm bê tông & mương đan phẳng chạy dọc sau lưng Tây Tòa thẳng trái (0.118)
	if x >= -16.83 and x < -15.70 and z >= -26.15 and z <= 3.05:
		return 0.118

	# Other building levels and staircases above remain authoritative.
	if cur_y < 1.8:
		if x >= 59.45 and x <= 61.95 and z >= -26.26 and z < -0.59:
			if not is_instance_valid(_west_ground) and is_inside_tree():
				_west_ground = get_node_or_null(^"../CongTrinh/KhungSanDuong")
			if is_instance_valid(_west_ground) and _west_ground.has_method("sample_u_east_dirt_y"):
				var east_y: float = _west_ground.call("sample_u_east_dirt_y", xz)
				if is_finite(east_y):
					return east_y
		var apron_y := _sample_straight_east_strip(xz)
		if is_finite(apron_y):
			return apron_y

	# The western outdoor ground is the generated surface itself. Keep building and
	# stair cases above this point authoritative; do not create a second route model.
	if x >= -83.80 and x <= -6.10 and z >= -35.80 and z <= 35.70:
		if not is_instance_valid(_west_ground) and is_inside_tree():
			_west_ground = get_node_or_null(^"../CongTrinh/KhungSanDuong")
		if is_instance_valid(_west_ground) and _west_ground.has_method("sample_west_surface_y"):
			var height: float = _west_ground.call("sample_west_surface_y", xz)
			if is_finite(height):
				return height
		# Standalone preview or before the prefab's deferred build: safe flat fallback.
		if (x >= -66.20 and x <= -46.40 and z >= -29.30 and z <= -9.20) or (x >= -80.00 and x <= -46.40 and z >= -9.20 and z <= 14.70):
			return 0.18

	# Thềm bê tông Nhà bảo vệ (0.055)
	if x >= 20.46 and x <= 26.74 and z >= 31.65 and z <= 36.24:
		return 0.055

	# Sân gạch đỏ lòng chữ U + mương đan phẳng liền mạch (0.055)
	if (x >= 17.0 and x <= 50.0 and z >= -15.2 and z <= 3.3) or (x >= 18.0 and x <= 48.65 and z > 3.3 and z <= 13.9):
		if cur_y < 1.8:
			if not is_instance_valid(_west_ground) and is_inside_tree():
				_west_ground = get_node_or_null(^"../CongTrinh/KhungSanDuong")
			if is_instance_valid(_west_ground) and _west_ground.has_method("sample_u_tree_well_y"):
				var well_y: float = _west_ground.call("sample_u_tree_well_y", xz)
				if is_finite(well_y):
					return well_y
		return 0.055

	# Vỉa hè lát gạch đỏ & bó vỉa ngoài hàng rào Nam hai bên cổng chính (0.038)
	if ((x >= -33.20 and x <= 20.20) or (x >= 38.50 and x <= 62.50)) and z >= 35.95 and z <= 37.50:
		return 0.038

	# Đường xi măng nội bộ, lối xe vào cổng chính & cổng phụ Đông (0.028)
	if x >= -85.0 and x <= 85.0 and z >= -36.1 and z <= 45.0:
		return 0.028
	return 0.0


# West ground-floor railing, world coordinates: mesh centered x=16.81,
# seat half-depth .215, radius allowance .18; terminal white columns cap each end.
# Use the segment intersection, not just its end, so fast diagonal steps cannot tunnel.
func _slide_west_u_rail(prev: Vector2, next: Vector2) -> Vector2:
	var lo := Vector2(16.415,-15.57)
	var hi := Vector2(17.205,3.29)
	return _slide_local_barrier(prev,next,lo,hi)

func _slide_local_barrier(prev: Vector2,next: Vector2,lo: Vector2,hi: Vector2) -> Vector2:
	var move := next - prev
	var out := next
	if absf(move.x) > 0.000001:
		var test_x := lo.x if move.x > 0 else hi.x
		var tx := (test_x-prev.x)/move.x
		if tx >= 0.0 and tx <= 1.0:
			var cross_z := prev.y+tx*move.y
			if cross_z >= lo.y and cross_z <= hi.y:
				out.x = test_x
	if absf(move.y) > 0.000001:
		var test_z := lo.y if move.y > 0 else hi.y
		var tz := (test_z-prev.y)/move.y
		if tz >= 0.0 and tz <= 1.0:
			var cross_x := prev.x+tz*move.x
			if cross_x >= lo.x and cross_x <= hi.x:
				out.y = test_z
	return out


# Only the three registered pieces by the west L planter. Derive the contacts
# from the instances' actual poses and sizes; keep the paving/drain traversable.
func _slide_l_table_set(prev: Vector2, target: Vector2) -> Vector2:
	if not is_inside_tree():
		return target
	var result := target
	for prop: Node in get_tree().get_nodes_in_group("courtyard_l_table_furniture"):
		if not prop is Node3D:
			continue
		var f := prop as Node3D
		if f.get_meta("round_top",false):
			var center := Vector2(f.global_position.x,f.global_position.z)
			var r := float(f.get("table_length"))*0.5+0.18
			var delta := result-prev
			var q := prev-center
			var aa := delta.length_squared()
			var bb := q.dot(delta)
			var disc := bb*bb-aa*(q.length_squared()-r*r)
			if aa>0.000001 and bb<0 and disc>=0:
				var hit_t := (-bb-sqrt(disc))/aa
				if hit_t >= -0.0001 and hit_t<=1.0:
					var hit := prev+clampf(hit_t,0,1)*delta
					var n := (hit-center).normalized()
					result=hit+(result-hit).slide(n)
		else:
			var pp := f.to_local(Vector3(prev.x,f.global_position.y,prev.y))
			var np := f.to_local(Vector3(result.x,f.global_position.y,result.y))
			var hw := float(f.get("bench_length"))*0.5+0.18/f.global_basis.x.length()
			var hd := 0.26+0.18/f.global_basis.z.length()
			var p := _slide_local_barrier(Vector2(pp.x,pp.z),Vector2(np.x,np.z),Vector2(-hw,-hd),Vector2(hw,hd))
			var w := f.to_global(Vector3(p.x,0.0,p.y))
			result=Vector2(w.x,w.z)
	return result

func _clamp_campus_walk_xz(prev_xz: Vector2, next_xz: Vector2, cur_y: float) -> Vector2:
	var res := _slide_west_u_rail(prev_xz,next_xz) if cur_y < 1.8 else next_xz
	# Recessed east court gate (x=50.93), right half of the portal only.
	if cur_y < 1.8 and maxf(prev_xz.x,res.x) >= 50.70 and minf(prev_xz.x,res.x) <= 51.16:
		res=_slide_local_barrier(prev_xz,res,Vector2(50.70,0.53),Vector2(51.16,3.06))
	if cur_y<1.15 and maxf(res.x,prev_xz.x)>19.8 and minf(res.x,prev_xz.x)<22.9 and maxf(res.y,prev_xz.y)>-4.4 and minf(res.y,prev_xz.y)<-1.8:
		res=_slide_l_table_set(prev_xz,res)
	var in_u_prev := (prev_xz.x >= 7.50 and prev_xz.x <= 59.40 and prev_xz.y >= -26.20 and prev_xz.y <= 3.30)
	if cur_y > 1.8 and in_u_prev:
		# Tường bao ngoài Tòa chữ U trên tầng 2 & 3 (giữ người chơi bên trong khối nhà)
		res.x = clampf(res.x, 7.65, 59.25)
		res.y = clampf(res.y, -25.65, 3.10)

		# Lan can hành lang Bắc & 2 cánh Đông/Tây quanh giếng trời lòng chữ U
		if res.x > 17.20 and res.x < 49.70 and res.y > -15.42 and res.y <= 3.30:
			if prev_xz.y <= -15.42:
				res.y = -15.42
			elif prev_xz.x <= 17.20:
				res.x = 17.20
			elif prev_xz.x >= 49.70:
				res.x = 49.70
			else:
				var d_n := absf(res.y - (-15.42))
				var d_w := absf(res.x - 17.20)
				var d_e := absf(49.70 - res.x)
				if d_n <= d_w and d_n <= d_e:
					res.y = -15.42
				elif d_w <= d_e:
					res.x = 17.20
				else:
					res.x = 49.70

	# Chặn rơi ngang mép hở giữa vế giữa & 2 vế bên trong giếng dốc cầu thang trung tâm (Z trong (-23.55..-18.75))
	if cur_y > 0.85 and res.y > -23.55 and res.y < -18.75:
		if prev_xz.x >= 30.27 and prev_xz.x <= 36.63:
			var t_north := clampf((-18.60 - res.y) / 5.10, 0.0, 1.0)
			var y_c1 := lerpf(0.45, 2.15, t_north)
			var y_c2 := lerpf(3.85, 5.55, t_north)
			var y_s1 := lerpf(3.85, 2.15, t_north)
			var y_s2 := lerpf(7.25, 5.55, t_north)
			var on_center_h := absf(cur_y - y_c1) < 0.75 or absf(cur_y - y_c2) < 0.75
			var on_side_h := cur_y > 1.8 and (absf(cur_y - y_s1) < 0.75 or absf(cur_y - y_s2) < 0.75)
			if prev_xz.x >= 32.00 and prev_xz.x <= 34.90:
				if on_center_h:
					res.x = clampf(res.x, 32.12, 34.78)
			elif prev_xz.x < 31.88:
				if on_side_h:
					res.x = clampf(res.x, 30.35, 31.74)
			elif prev_xz.x > 35.02:
				if on_side_h:
					res.x = clampf(res.x, 35.16, 36.55)
			elif prev_xz.x < 33.45:
				if on_side_h:
					res.x = minf(res.x, 31.74)
				elif on_center_h:
					res.x = maxf(res.x, 32.12)
			else:
				if on_side_h:
					res.x = maxf(res.x, 35.16)
				elif on_center_h:
					res.x = minf(res.x, 34.78)
		elif cur_y > 1.8 and in_u_prev and res.x >= 30.27 and res.x <= 36.63:
			if prev_xz.x < 30.27:
				res.x = 30.25
			elif prev_xz.x > 36.63:
				res.x = 36.65

	return res


func _sample_classroom_floor_y(xz: Vector2) -> float:
	if xz.x >= -3.38 and xz.x <= 1.66 and xz.y <= -2.88:
		return 0.27
	return 0.10


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _shot_blocked:
		return

	_find_rig()

	# Tự động vào góc nhìn 1 sau 3 frame khi chạy trên Map TruongCaoNguyen hoặc LopHocMau
	if not _auto_done:
		if (_in_map or _in_classroom) and auto_enter_on_map:
			_frames_ready += 1
			if _frames_ready >= 3:
				_auto_done = true
				_look_yaw = 0.0
				_look_pitch = 0.03
				if walk_mode == 0:
					walk_mode = 1
		else:
			_auto_done = true

	# Cầu nối JS từ Web Inspector
	var web_mx := 0.0
	var web_mz := 0.0
	var web_run := false
	if _is_web:
		for _i in range(8):
			var raw: Variant = JavaScriptBridge.eval("window.__cnPopWalk ? window.__cnPopWalk() : ''", true)
			if not (raw is String) or String(raw) == "":
				break
			var parsed: Variant = JSON.parse_string(String(raw))
			if parsed is Dictionary:
				var cmd: Dictionary = parsed
				var op := String(cmd.get("op", ""))
				match op:
					"mode":
						walk_mode = clampi(int(cmd.get("mode", 0)), 0, 2)
					"teleport":
						_teleport_preset(String(cmd.get("preset", "")))
					"teleport_xyz":
						global_position = Vector3(float(cmd.get("x", 0.0)), float(cmd.get("y", 0.45)), float(cmd.get("z", 0.0)))
						_look_yaw = float(cmd.get("yaw", _look_yaw))
						_look_pitch = clampf(float(cmd.get("pitch", 0.0)), -1.25, 1.25)
						_vel_y = 0.0
						_on_ground = true
						_gen_yaw = _look_yaw + PI
						if walk_mode == 0:
							walk_mode = 1
					"power_save":
						Engine.max_fps = 4 if bool(cmd.get("paused", false)) else 60
					"floor_step":
						_step_floor(1 if int(cmd.get("dir", 1)) >= 0 else -1)
					"jump":
						if _on_ground:
							_vel_y = 4.2
							_on_ground = false
					"move_pad":
						_pad_mx = clampf(float(cmd.get("mx", 0.0)), -1.0, 1.0)
						_pad_mz = clampf(float(cmd.get("mz", 0.0)), -1.0, 1.0)
						_look_yaw -= float(cmd.get("yaw_step", cmd.get("yaw_Step", 0.0)))
						_pad_timer = 0.25
		var raw_inp: Variant = JavaScriptBridge.eval("window.__cnConsumeInput ? window.__cnConsumeInput() : ''", true)
		if raw_inp is String and String(raw_inp) != "":
			var parsed_inp: Variant = JSON.parse_string(String(raw_inp))
			if parsed_inp is Dictionary:
				var inp_s: Dictionary = parsed_inp
				if walk_mode != 0:
					_look_yaw -= float(inp_s.get("dyaw", 0.0))
					_look_pitch = clampf(_look_pitch - float(inp_s.get("dpitch", 0.0)), -1.28, 1.28)
					if bool(inp_s.get("jump", false)) and _on_ground:
						_vel_y = 4.2
						_on_ground = false
					if bool(inp_s.get("active", false)):
						web_mx = clampf(float(inp_s.get("mx", 0.0)), -1.0, 1.0)
						web_mz = clampf(float(inp_s.get("mz", 0.0)), -1.0, 1.0)
						web_run = bool(inp_s.get("run", false))

	var moving := false
	if walk_mode != 0:
		var turn_key := float(int(Input.is_key_pressed(KEY_Q)) - int(Input.is_key_pressed(KEY_E)))
		if absf(turn_key) > 0.01:
			_look_yaw += turn_key * delta * 1.9
		var tilt_key := float(int(Input.is_key_pressed(KEY_Z)) - int(Input.is_key_pressed(KEY_X)))
		if absf(tilt_key) > 0.01:
			_look_pitch = clampf(_look_pitch + tilt_key * delta * 1.4, -1.28, 1.28)

		var ix := float(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
		var iz := float(int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)))

		if _pad_timer > 0.0:
			_pad_timer -= delta
			ix += _pad_mx
			iz += _pad_mz
			if _pad_timer <= 0.0:
				_pad_mx = 0.0
				_pad_mz = 0.0

		ix += web_mx
		iz += web_mz

		var inp := Vector2(ix, iz)
		if inp.length() > 1.0:
			inp = inp.normalized()

		var use_run := Input.is_key_pressed(KEY_SHIFT) or web_run
		var spd: float = run_speed if use_run else walk_speed
		var fwd_flat := Vector3(-sin(_look_yaw), 0.0, -cos(_look_yaw))
		var right_flat := Vector3(cos(_look_yaw), 0.0, -sin(_look_yaw))
		var move_vec := fwd_flat * inp.y + right_flat * inp.x
		moving = move_vec.length_squared() > 0.001

		if moving:
			var step := move_vec.normalized() * spd * delta
			if _in_classroom:
				global_position.x = clampf(global_position.x + step.x, -3.15, 3.15)
				global_position.z = clampf(global_position.z + step.z, -3.15, 3.85)
			else:
				var prev_xz := Vector2(global_position.x, global_position.z)
				var raw_next_xz := Vector2(
					clampf(global_position.x + step.x, -92.0, 92.0),
					clampf(global_position.z + step.z, -44.0, 48.0)
				)
				var clamped_xz := _clamp_campus_walk_xz(prev_xz, raw_next_xz, global_position.y)
				global_position.x = clamped_xz.x
				global_position.z = clamped_xz.y
			_walk_phase += delta * (10.0 if use_run else 6.8)
			_gen_yaw = lerp_angle(_gen_yaw, atan2(move_vec.x, move_vec.z), clampf(delta * 12.0, 0.0, 1.0))
		else:
			_walk_phase = move_toward(_walk_phase, roundf(_walk_phase / PI) * PI, delta * 8.0)

		var target_y := _sample_classroom_floor_y(Vector2(global_position.x, global_position.z)) if _in_classroom else _sample_campus_floor_y(Vector2(global_position.x, global_position.z), global_position.y)
		if _vel_y <= 0.0 and absf(target_y - global_position.y) <= 1.15:
			global_position.y = move_toward(global_position.y, target_y, delta * 26.0)
			_vel_y = 0.0
			_on_ground = true
		else:
			_vel_y -= 12.5 * delta
			global_position.y += _vel_y * delta
			if global_position.y <= target_y:
				global_position.y = target_y
				_vel_y = 0.0
				_on_ground = true
			else:
				_on_ground = false

		var swing_amp := (0.62 if use_run else 0.44) if (moving and _on_ground) else 0.0
		var swing := sin(_walk_phase) * swing_amp
		if _leg_l != null:
			_leg_l.rotation.x = move_toward(_leg_l.rotation.x, swing, delta * 12.0) if swing_amp == 0.0 else swing
		if _leg_r != null:
			_leg_r.rotation.x = move_toward(_leg_r.rotation.x, -swing, delta * 12.0) if swing_amp == 0.0 else -swing
		if _arm_l != null:
			_arm_l.rotation.x = move_toward(_arm_l.rotation.x, -swing * 0.78, delta * 12.0) if swing_amp == 0.0 else -swing * 0.78
		if _arm_r != null:
			_arm_r.rotation.x = move_toward(_arm_r.rotation.x, swing * 0.78, delta * 12.0) if swing_amp == 0.0 else swing * 0.78

		# Cập nhật Camera cuối _process (sau rig.gd và StageLoader)
		var cam := _get_rig_cam()
		if _rig != null and is_instance_valid(_rig):
			_rig.set("_has_cam_pose", true)
			var tilt: Variant = _rig.get("tilt")
			if tilt != null and tilt.get("dof_enabled") != null:
				tilt.set("dof_enabled", false)
		if walk_mode == 1:
			if _gen != null:
				_gen.visible = false
			var bob_y := absf(sin(_walk_phase)) * 0.032 if (moving and _on_ground) else 0.0
			var eye_pos := global_position + Vector3(0.0, eye_height + bob_y, 0.0)
			var fwd := Vector3(-sin(_look_yaw) * cos(_look_pitch), sin(_look_pitch), -cos(_look_yaw) * cos(_look_pitch))
			var look_pt := eye_pos + fwd * 10.0
			if _rig != null and is_instance_valid(_rig):
				_rig.set("fov", 68.0)
				_rig.set("_cam_pose_pos", eye_pos)
				_rig.set("_cam_pose_look", look_pt)
				var tilt1: Variant = _rig.get("tilt")
				if tilt1 != null:
					tilt1.set("focus_distance", 10.0)
			if cam != null:
				cam.fov = 68.0
				cam.near = 0.08
				cam.global_position = eye_pos
				cam.look_at(look_pt, Vector3.UP)
		else:
			if _gen != null:
				_gen.visible = true
				_gen.rotation.y = _gen_yaw
			var fwd_flat2 := Vector3(-sin(_look_yaw), 0.0, -cos(_look_yaw))
			var cam_pos := global_position + Vector3(0.0, 2.05, 0.0) - fwd_flat2 * 3.4 + Vector3(0.0, -sin(_look_pitch) * 1.4, 0.0)
			cam_pos.y = maxf(cam_pos.y, global_position.y + 0.35)
			var look_pt2 := global_position + Vector3(0.0, 1.38, 0.0) + fwd_flat2 * 1.8 + Vector3(0.0, sin(_look_pitch) * 1.5, 0.0)
			if _rig != null and is_instance_valid(_rig):
				_rig.set("fov", 58.0)
				_rig.set("_cam_pose_pos", cam_pos)
				_rig.set("_cam_pose_look", look_pt2)
				var tilt2: Variant = _rig.get("tilt")
				if tilt2 != null:
					tilt2.set("focus_distance", maxf(0.8, (look_pt2 - cam_pos).length()))
			if cam != null:
				cam.fov = 58.0
				cam.near = 0.08
				cam.global_position = cam_pos
				cam.look_at(look_pt2, Vector3.UP)
	elif _prev_walk_mode != 0:
		_restore_rig_camera()

	_prev_walk_mode = walk_mode

	if _is_web:
		_status_timer -= delta
		if _status_timer <= 0.0:
			_status_timer = 0.25
			var payload := {
				"type": "walk_status",
				"mode": walk_mode,
				"in_classroom": _in_classroom,
				"height": body_height,
				"eye": eye_height,
				"x": snappedf(global_position.x, 0.1),
				"y": snappedf(global_position.y, 0.05),
				"z": snappedf(global_position.z, 0.1),
			}
			var js_arg := JSON.stringify(JSON.stringify(payload))
			JavaScriptBridge.eval("window.__cnPushEvent && window.__cnPushEvent(" + js_arg + ")", true)
