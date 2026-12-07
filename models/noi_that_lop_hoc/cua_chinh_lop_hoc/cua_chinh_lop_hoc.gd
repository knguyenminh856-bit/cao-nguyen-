@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bộ Cửa Chính Lớp Học 2 Cánh Sơn Xanh Xám + Ô Thoáng Kính Trên (Tĩnh, 0 hoạt ảnh).
## Tỉ lệ chuẩn: 1 unit = 1 m = 32 texels, tương thích 100% gl_compatibility / WebGL2 & StageLoader.
## Origin (0, 0, 0) tại tâm mặt đáy khuôn cửa tiếp sàn (min_y = 0.0), hành lang hướng +Z, lớp học hướng -Z.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

const TOTAL_W := 1.240
const HALF_W := 0.620
const TOTAL_H := 2.420
const FRAME_D := 0.120
const Z_FRAME_BACK := -0.060
const Z_FRAME_FRONT := 0.060

const JAMB_W := 0.056
const X_OPENING := 0.564
const STOP_W := 0.010
const Z_STOP_FRONT := 0.014

const Y_DOOR_CLEAR := 1.950
const Y_TRANSOM_TOP := 2.002
const Y_HEAD_BOT := 2.368

const LEAF_W := 0.562
const LEAF_Y0 := 0.015
const LEAF_Y1 := 1.945
const LEAF_D := 0.044
const Z_HINGE := 0.058
const X_HINGE := 0.564

const ARC_SEGS := 8

@export_range(0.0, 120.0, 1.0) var open_deg_left := 18.0:
	set(v):
		open_deg_left = clampf(v, 0.0, 120.0)
		_queue()

@export_range(0.0, 120.0, 1.0) var open_deg_right := 0.0:
	set(v):
		open_deg_right = clampf(v, 0.0, 120.0)
		_queue()

@export var show_bars := true:
	set(v):
		show_bars = v
		_queue()

@export var show_hardware := true:
	set(v):
		show_hardware = v
		_queue()

var _mats: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func _exit_tree() -> void:
	_mats.clear()


func footprint_world() -> Rect2:
	var min_x: float = -HALF_W - 0.02
	var max_x: float = HALF_W + 0.02
	var min_z: float = Z_FRAME_BACK - 0.02
	var max_z: float = Z_FRAME_FRONT + 0.02

	var rad_l: float = deg_to_rad(open_deg_left)
	var rad_r: float = deg_to_rad(open_deg_right)
	for lx: float in [0.0, LEAF_W]:
		for lz: float in [-LEAF_D, 0.0]:
			var p_l := _xf_leaf(-X_HINGE, -rad_l) * Vector3(lx, 0.0, lz)
			var p_r := _xf_leaf(X_HINGE, rad_r) * Vector3(-lx, 0.0, lz)
			min_x = minf(min_x, minf(p_l.x, p_r.x))
			max_x = maxf(max_x, maxf(p_l.x, p_r.x))
			min_z = minf(min_z, minf(p_l.z, p_r.z))
			max_z = maxf(max_z, maxf(p_l.z, p_r.z))

	var local_rect := Rect2(min_x, min_z, max_x - min_x, max_z - min_z)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	var xf: Transform3D = transform
	var out := Rect2()
	for i in 4:
		var c := local_rect.position + local_rect.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _get_materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.36, 0.52, 0.60, 0.36)
	glass_mat.roughness = 0.06
	glass_mat.metallic_specular = 0.90
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.cull_mode = BaseMaterial3D.CULL_BACK

	_mats = {
		"blue_paint": _smat(11, ["#404c58", "#566574", "#6e7e8e", "#8798a8"], {"rough": 0.56, "spec": 0.34, "bump": 0.06}),
		"blue_trim": _smat(11, ["#3b4752", "#505f6e", "#677787", "#8091a1"], {"rough": 0.54, "spec": 0.36, "bump": 0.05}),
		"bar_metal": _smat(11, ["#2a323b", "#3c4652", "#505d6b", "#667482"], {"rough": 0.42, "spec": 0.54, "bump": 0.04}),
		"metal_dark": _smat(11, ["#16191e", "#252a32", "#373e48", "#4d5562"], {"rough": 0.36, "spec": 0.72, "bump": 0.05}),
		"glass": glass_mat,
	}
	return _mats


func _build(root: Node3D) -> void:
	var mats: Dictionary = _get_materials()
	var b := Builder.new()
	b.mats = mats
	var bg := Builder.new()
	bg.mats = mats

	_build_frame_and_transom(b, bg)
	_build_door_leaf(b, bg, true, deg_to_rad(open_deg_left))
	_build_door_leaf(b, bg, false, deg_to_rad(open_deg_right))

	var opaque_mi: MeshInstance3D = b.commit("DoorMesh", true)
	root.add_child(opaque_mi)
	var glass_mi: MeshInstance3D = bg.commit("GlassMesh", false)
	root.add_child(glass_mi)


func _xf_leaf(hinge_x: float, yaw_rad: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw_rad), Vector3(hinge_x, 0.0, Z_HINGE))


func _box_bounds(b: Builder, key: String, xf: Transform3D, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color = Color.WHITE, hi: Color = Color.WHITE, bottom: bool = false) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-5 or sy < 1e-5 or sz < 1e-5:
		return
	var cx: float = (x0 + x1) * 0.5
	var cy: float = (y0 + y1) * 0.5
	var cz: float = (z0 + z1) * 0.5
	b.box(key, xf * Transform3D(Basis(), Vector3(cx, cy, cz)), Vector3(sx, sy, sz), lo, hi, bottom)


func _build_frame_and_transom(b: Builder, bg: Builder) -> void:
	var id := Transform3D.IDENTITY
	var c_lo := Color(0.84, 0.87, 0.91)
	var c_hi := Color(1.0, 1.0, 1.0)
	var c_recess_lo := Color(0.76, 0.80, 0.86)
	var c_recess_hi := Color(0.92, 0.95, 0.98)

	# 1. Hai thanh khuôn đứng ngoài (min_y = 0.0 -> max_y = 2.42) + phần hèm chặn cửa
	var x_jamb_outer_in: float = HALF_W - 0.044 # 0.576
	for sx in [-1.0, 1.0]:
		var xo0: float = minf(sx * HALF_W, sx * x_jamb_outer_in)
		var xo1: float = maxf(sx * HALF_W, sx * x_jamb_outer_in)
		_box_bounds(b, "blue_paint", id, xo0, xo1, 0.0, TOTAL_H, Z_FRAME_BACK, Z_FRAME_FRONT, c_lo, c_hi, false)

		# Phần hèm dọc phía trong để cửa đóng khít ở z = +0.014
		var xr0: float = minf(sx * x_jamb_outer_in, sx * X_OPENING)
		var xr1: float = maxf(sx * x_jamb_outer_in, sx * X_OPENING)
		_box_bounds(b, "blue_paint", id, xr0, xr1, 0.0, TOTAL_H, Z_FRAME_BACK, Z_STOP_FRONT, c_lo, c_hi, false)

		# Nẹp chỉ gờ hèm cửa phía trong (y = 0 .. 1.95)
		var xs0: float = minf(sx * X_OPENING, sx * (X_OPENING - STOP_W))
		var xs1: float = maxf(sx * X_OPENING, sx * (X_OPENING - STOP_W))
		_box_bounds(b, "blue_trim", id, xs0, xs1, 0.0, Y_DOOR_CLEAR, Z_FRAME_BACK + 0.010, Z_STOP_FRONT, c_recess_lo, c_recess_hi, false)

		# Đường chỉ phào viền ngoài khuôn (shadow step mặt ngoài +Z và -Z)
		var xm0: float = minf(sx * (HALF_W - 0.004), sx * (HALF_W - 0.022))
		var xm1: float = maxf(sx * (HALF_W - 0.004), sx * (HALF_W - 0.022))
		_box_bounds(b, "blue_trim", id, xm0, xm1, 0.0, TOTAL_H, Z_FRAME_FRONT, Z_FRAME_FRONT + 0.005, c_lo, c_hi, false)
		_box_bounds(b, "blue_trim", id, xm0, xm1, 0.0, TOTAL_H, Z_FRAME_BACK - 0.005, Z_FRAME_BACK, c_lo, c_hi, false)

		# Lá bản lề cố định gắn trên khuôn đứng (nối vào trục bản lề cánh, nhô nhẹ 2 mm tránh trùng mặt khuôn)
		if show_hardware:
			for hy: float in [0.19, 0.96, 1.74]:
				var hj0: float = minf(sx * X_OPENING, sx * (X_OPENING + 0.020))
				var hj1: float = maxf(sx * X_OPENING, sx * (X_OPENING + 0.020))
				_box_bounds(b, "metal_dark", id, hj0, hj1, hy - 0.038, hy + 0.038, Z_HINGE - 0.004, Z_FRAME_FRONT + 0.002, c_lo, c_hi, true)

	# 2. Đố ngang chính tại y = 1.95 .. 2.002 (bottom = true!) & Thanh khuôn ngang đỉnh (bottom = true!)
	_box_bounds(b, "blue_paint", id, -x_jamb_outer_in, x_jamb_outer_in, Y_DOOR_CLEAR, Y_TRANSOM_TOP, Z_FRAME_BACK, Z_FRAME_FRONT, c_lo, c_hi, true)
	# Gờ hèm chặn mép trên cánh cửa dưới đố ngang chính
	_box_bounds(b, "blue_trim", id, -(X_OPENING - STOP_W), X_OPENING - STOP_W, Y_DOOR_CLEAR - 0.006, Y_DOOR_CLEAR, Z_FRAME_BACK + 0.010, Z_STOP_FRONT, c_recess_lo, c_recess_hi, true)

	# Thanh khuôn đỉnh y = 2.368 .. 2.420 (bottom = true!)
	_box_bounds(b, "blue_paint", id, -x_jamb_outer_in, x_jamb_outer_in, Y_HEAD_BOT, TOTAL_H, Z_FRAME_BACK, Z_FRAME_FRONT, c_lo, c_hi, true)
	# Chỉ viền ngang đỉnh & trên đố chính ở 2 mặt
	_box_bounds(b, "blue_trim", id, -(HALF_W - 0.004), HALF_W - 0.004, Y_HEAD_BOT + 0.018, TOTAL_H - 0.006, Z_FRAME_FRONT, Z_FRAME_FRONT + 0.005, c_lo, c_hi, true)
	_box_bounds(b, "blue_trim", id, -(HALF_W - 0.004), HALF_W - 0.004, Y_HEAD_BOT + 0.018, TOTAL_H - 0.006, Z_FRAME_BACK - 0.005, Z_FRAME_BACK, c_lo, c_hi, true)

	# 3. Ô thoáng kính cố định phía trên (y = 2.002 .. 2.368) chia 4 ô kính đứng
	var ty0: float = Y_TRANSOM_TOP
	var ty1: float = Y_HEAD_BOT
	var tx_edge: float = X_OPENING
	var inner_rim := 0.022
	var tz0 := -0.036
	var tz1 := 0.038

	# Viền khung mảnh bên trong ô thoáng (4 cạnh tạo bậc âm giống IMG_5266)
	_box_bounds(b, "blue_trim", id, -tx_edge, tx_edge, ty0, ty0 + inner_rim, tz0, tz1, c_recess_lo, c_recess_hi, true)
	_box_bounds(b, "blue_trim", id, -tx_edge, tx_edge, ty1 - inner_rim, ty1, tz0, tz1, c_recess_lo, c_recess_hi, true)
	_box_bounds(b, "blue_trim", id, -tx_edge, -tx_edge + inner_rim, ty0 + inner_rim, ty1 - inner_rim, tz0, tz1, c_recess_lo, c_recess_hi, false)
	_box_bounds(b, "blue_trim", id, tx_edge - inner_rim, tx_edge, ty0 + inner_rim, ty1 - inner_rim, tz0, tz1, c_recess_lo, c_recess_hi, false)

	# Đố đứng chính ở giữa ô thoáng (x = 0) dày hơn + 2 đố đứng phụ chia thành 4 ô kính đứng
	var cen_hw := 0.021
	_box_bounds(b, "blue_paint", id, -cen_hw, cen_hw, ty0, ty1, -0.044, 0.046, c_lo, c_hi, false)
	var bay_in: float = tx_edge - inner_rim - cen_hw
	var mid_left_x: float = -(cen_hw + bay_in * 0.5)
	var mid_right_x: float = cen_hw + bay_in * 0.5
	var sub_hw := 0.011
	_box_bounds(b, "blue_trim", id, mid_left_x - sub_hw, mid_left_x + sub_hw, ty0 + inner_rim, ty1 - inner_rim, -0.024, 0.026, c_recess_lo, c_recess_hi, false)
	_box_bounds(b, "blue_trim", id, mid_right_x - sub_hw, mid_right_x + sub_hw, ty0 + inner_rim, ty1 - inner_rim, -0.024, 0.026, c_recess_lo, c_recess_hi, false)

	# 4 ô kính đứng ô thoáng (glass builder)
	var gy0: float = ty0 + inner_rim
	var gy1: float = ty1 - inner_rim
	var panes_x := [
		[-tx_edge + inner_rim, mid_left_x - sub_hw],
		[mid_left_x + sub_hw, -cen_hw],
		[cen_hw, mid_right_x - sub_hw],
		[mid_right_x + sub_hw, tx_edge - inner_rim],
	]
	for px in panes_x:
		_box_bounds(bg, "glass", id, px[0], px[1], gy0, gy1, 0.000, 0.005, Color.WHITE, Color.WHITE, false)

	# Song sắt bảo vệ mảnh bên trong ô thoáng (z = -0.026 .. -0.016)
	if show_bars:
		var bz0 := -0.026
		var bz1 := -0.016
		var bar_r := 0.0055
		# 2 thanh ngang xuyên qua 2 khoang lớn trái/phải
		for frac in [0.34, 0.67]:
			var by: float = lerpf(gy0, gy1, frac)
			_box_bounds(b, "bar_metal", id, -tx_edge + inner_rim, -cen_hw, by - bar_r, by + bar_r, bz0, bz1, c_lo, c_hi, true)
			_box_bounds(b, "bar_metal", id, cen_hw, tx_edge - inner_rim, by - bar_r, by + bar_r, bz0, bz1, c_lo, c_hi, true)
		# Các song đứng mảnh (1 thanh đứng ở giữa mỗi trong 4 ô kính = 4 thanh đứng mảnh thoáng mắt)
		for px in panes_x:
			var p0: float = px[0]
			var p1: float = px[1]
			var bx: float = (p0 + p1) * 0.5
			_box_bounds(b, "bar_metal", id, bx - bar_r * 0.95, bx + bar_r * 0.95, gy0, gy1, bz0, bz1, c_lo, c_hi, false)


func _build_door_leaf(b: Builder, bg: Builder, is_left: bool, open_deg_rad: float) -> void:
	var sx: float = 1.0 if is_left else -1.0
	var hinge_x: float = -X_HINGE if is_left else X_HINGE
	var yaw: float = -open_deg_rad if is_left else open_deg_rad
	var xf: Transform3D = _xf_leaf(hinge_x, yaw)

	# Trong hệ tọa độ cánh: u = 0 tại trục bản lề -> u = LEAF_W tại mép khóa giữa
	# Khi dựng bằng _u_box(u0, u1, ...), đổi ra x cục bộ bằng sx * u
	var u_stile := 0.066
	var u0_in: float = u_stile
	var u1_in: float = LEAF_W - u_stile

	var y_bot0: float = LEAF_Y0
	var y_bot1: float = 0.100
	var y_mid0: float = 0.832
	var y_mid1: float = 0.920
	var y_top0: float = 1.870
	var y_top1: float = LEAF_Y1

	var z_back := -LEAF_D # -0.044 (mặt trong lớp học)
	var z_front := 0.000   # +0.000 (mặt ngoài hành lang)

	var c_lo := Color(0.84, 0.87, 0.91)
	var c_hi := Color(1.0, 1.0, 1.0)

	# 1. Khung cánh: 2 đố đứng + 3 đố ngang (bottom = true trên các thanh ngang)
	_u_box(b, "blue_paint", xf, sx, 0.0, u_stile, y_bot0, y_top1, z_back, z_front, c_lo, c_hi, true)
	_u_box(b, "blue_paint", xf, sx, u1_in, LEAF_W, y_bot0, y_top1, z_back, z_front, c_lo, c_hi, true)
	_u_box(b, "blue_paint", xf, sx, u0_in, u1_in, y_bot0, y_bot1, z_back, z_front, c_lo, c_hi, true)
	_u_box(b, "blue_paint", xf, sx, u0_in, u1_in, y_mid0, y_mid1, z_back, z_front, c_lo, c_hi, true)
	_u_box(b, "blue_paint", xf, sx, u0_in, u1_in, y_top0, y_top1, z_back, z_front, c_lo, c_hi, true)

	# Nẹp che khe giữa (astragal) gắn bên mặt ngoài cánh trái (is_left) và nẹp hèm mặt trong cánh phải
	if is_left:
		_u_box(b, "blue_trim", xf, sx, LEAF_W - 0.010, LEAF_W + 0.012, y_bot0, y_top1, z_front, z_front + 0.008, c_lo, c_hi, true)
	else:
		_u_box(b, "blue_trim", xf, sx, LEAF_W - 0.012, LEAF_W + 0.008, y_bot0, y_top1, z_back - 0.007, z_back, c_lo, c_hi, true)

	# 2. NỬA DƯỚI: Panô đặc có huỳnh nổi giật cấp vát khuyết tròn 4 góc trên CẢ HAI MẶT (+Z & -Z)
	_build_lower_scalloped_panel(b, xf, sx, u0_in, u1_in, y_bot1, y_mid0, z_back, z_front)

	# 3. NỬA TRÊN: Ô kính lớn chia 2 cột × 3 hàng (6 ô kính nhỏ) + song sắt ngang mảnh
	_build_upper_glazed_sash(b, bg, xf, sx, u0_in, u1_in, y_mid1, y_top0, z_back, z_front)

	# 4. PHỤ KIỆN KIM LOẠI (3 bản lề lá, tay nắm/bát khóa, chốt cài chân & đỉnh)
	if show_hardware:
		_build_leaf_hardware(b, xf, sx, is_left, y_bot0, y_bot1, y_mid0, y_mid1, y_top0, y_top1, z_back, z_front)


func _u_box(b: Builder, key: String, xf: Transform3D, sx: float, u0: float, u1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color, bottom: bool) -> void:
	var x0: float = minf(sx * u0, sx * u1)
	var x1: float = maxf(sx * u0, sx * u1)
	_box_bounds(b, key, xf, x0, x1, y0, y1, z0, z1, lo, hi, bottom)


func _build_lower_scalloped_panel(b: Builder, xf: Transform3D, sx: float, u0: float, u1: float, v0: float, v1: float, z_back: float, z_front: float) -> void:
	var z_mid: float = (z_back + z_front) * 0.5
	var z_recess_f: float = z_front - 0.013
	var z_recess_b: float = z_back + 0.013

	# Lõi ván đặc nền lõm (nằm giữa 2 mặt lõm của panô)
	_u_box(b, "blue_paint", xf, sx, u0, u1, v0, v1, z_recess_b, z_recess_f, Color(0.75, 0.80, 0.86), Color(0.86, 0.90, 0.94), false)

	# Gờ vát khuôn chữ nhật bao quanh phần lõm trên cả 2 mặt
	var rim_w := 0.008
	var moat := 0.025
	var au0: float = u0 + moat
	var au1: float = u1 - moat
	var av0: float = v0 + moat
	var av1: float = v1 - moat
	var r_out := 0.056

	for sign_z in [1.0, -1.0]:
		var z_face: float = z_front if sign_z > 0.0 else z_back
		var z_rec: float = z_recess_f if sign_z > 0.0 else z_recess_b
		var z_step1: float = z_rec + sign_z * 0.0085
		var z_groove: float = z_rec + sign_z * 0.0028
		var z_step2: float = z_rec + sign_z * 0.0120

		# Mặt vát khung đố ngoài -> nền rãnh lõm (tạo bóng cạnh vuông sắc quanh panô)
		_emit_rect_frame_bevel(b, "blue_trim", xf, sx, u0, u1, v0, v1, u0 + rim_w, u1 - rim_w, v0 + rim_w, v1 - rim_w, z_face, z_rec, sign_z)

		# Mặt phẳng rãnh lõm chạy quanh biên gờ chỉ giật cấp
		# Chỉ cần nâng nhẹ gờ chỉ & huỳnh nổi trên z_rec (đều > 0.0028 u nên tuyệt đối không Z-fighting!).

		# Tầng 1: Mặt vát 45° từ nền lõm (d=0.0) lên gờ chỉ nổi ngoài (d1=0.008)
		var d1 := 0.008
		_emit_scalloped_bevel(b, "blue_trim", xf, sx, au0, au1, av0, av1, r_out, 0.0, d1, z_rec, z_step1, sign_z)

		# Mặt phẳng đỉnh gờ chỉ ngoài (d1=0.008 -> d2=0.023)
		var d2 := 0.023
		_emit_scalloped_ring(b, "blue_paint", xf, sx, au0, au1, av0, av1, r_out, d1, d2, z_step1, sign_z, Color(0.90, 0.92, 0.96))

		# Rãnh chỉ nhỏ âm giữa gờ ngoài & huỳnh trung tâm (d2=0.023 -> d3=0.028)
		var d3 := 0.028
		_emit_scalloped_bevel(b, "blue_trim", xf, sx, au0, au1, av0, av1, r_out, d2, d3, z_step1, z_groove, sign_z)

		# Tầng 2: Mặt vát 45° từ rãnh (d3=0.028) lên huỳnh nổi trung tâm (d4=0.038)
		var d4 := 0.038
		_emit_scalloped_bevel(b, "blue_trim", xf, sx, au0, au1, av0, av1, r_out, d3, d4, z_groove, z_step2, sign_z)

		# Mặt phẳng huỳnh nổi trung tâm đồng tông màu với đố khung cánh (y = 0.14..0.79 -> tint 0.85..0.92)
		_emit_scalloped_cap(b, "blue_paint", xf, sx, au0, au1, av0, av1, r_out, d4, z_step2, sign_z, Color(0.84, 0.87, 0.91), Color(0.92, 0.94, 0.97))

	# Tránh warning biến không dùng
	if z_mid > 999.0:
		pass


func _emit_rect_frame_bevel(b: Builder, key: String, xf: Transform3D, sx: float, ou0: float, ou1: float, ov0: float, ov1: float, iu0: float, iu1: float, iv0: float, iv1: float, z_out: float, z_in: float, sign_z: float) -> void:
	# 4 dải thang vát nối khung vuông ngoài xuống rãnh phẳng
	var p := func(u: float, v: float, z: float) -> Vector3:
		return xf * Vector3(sx * u, v, z)
	var tn := func(nx: float, ny: float, nz: float) -> Vector3:
		return (xf.basis * Vector3(sx * nx, ny, nz)).normalized()

	var n_bot: Vector3 = tn.call(0.0, 0.707, sign_z * 0.707)
	var n_top: Vector3 = tn.call(0.0, -0.707, sign_z * 0.707)
	var n_left: Vector3 = tn.call(0.707, 0.0, sign_z * 0.707)
	var n_right: Vector3 = tn.call(-0.707, 0.0, sign_z * 0.707)

	b.quad(key, p.call(ou0, ov0, z_out), p.call(ou1, ov0, z_out), p.call(iu1, iv0, z_in), p.call(iu0, iv0, z_in), n_bot, Color(0.86, 0.89, 0.94), Color(0.98, 0.99, 1.0))
	b.quad(key, p.call(iu0, iv1, z_in), p.call(iu1, iv1, z_in), p.call(ou1, ov1, z_out), p.call(ou0, ov1, z_out), n_top, Color(0.74, 0.78, 0.84), Color(0.84, 0.87, 0.92))
	b.quad(key, p.call(ou0, ov0, z_out), p.call(iu0, iv0, z_in), p.call(iu0, iv1, z_in), p.call(ou0, ov1, z_out), n_left, Color(0.82, 0.85, 0.90), Color(0.94, 0.96, 0.99))
	b.quad(key, p.call(iu1, iv0, z_in), p.call(ou1, ov0, z_out), p.call(ou1, ov1, z_out), p.call(iu1, iv1, z_in), n_right, Color(0.76, 0.80, 0.86), Color(0.88, 0.91, 0.95))


func _scallop_loop_pts(au0: float, au1: float, av0: float, av1: float, r_base: float, d: float) -> Dictionary:
	# Tính 4 cung góc & 4 đoạn thẳng biên theo phép bù song song chính xác:
	# r_d = r_base + d, S = sqrt(r_d^2 - d^2), theta_0 = asin(d / r_d)
	var rd: float = r_base + d
	var th0: float = asin(clampf(d / rd, 0.0, 0.95))
	var th1: float = PI * 0.5 - th0
	var s: float = sqrt(maxf(1e-6, rd * rd - d * d))

	# 4 góc theo chiều ngược kim đồng hồ: BL (0), BR (1), TR (2), TL (3)
	# Mỗi góc lưu: anchor (C), danh sách điểm cung [N+1] từ cạnh thứ nhất sang cạnh thứ hai
	var corners := []

	# Góc 0: BL (au0, av0) - từ cạnh đáy (góc th0) sang cạnh trái (góc th1)
	var bl_pts: Array = []
	for i in range(ARC_SEGS + 1):
		var a: float = lerpf(th0, th1, float(i) / float(ARC_SEGS))
		bl_pts.append(Vector2(au0 + rd * cos(a), av0 + rd * sin(a)))
	corners.append({"c": Vector2(au0 + s, av0 + s), "pts": bl_pts})

	# Góc 1: BR (au1, av0) - từ cạnh phải lên hay cạnh đáy sang phải? Đi ngược chiều KĐH: cạnh đáy -> BR -> cạnh phải
	# Điểm trên cạnh đáy là (au1 - s, av0 + d) -> a = PI - th0; điểm trên cạnh phải là (au1 - d, av0 + s) -> a = PI*0.5 + th0
	var br_pts: Array = []
	for i in range(ARC_SEGS + 1):
		var a: float = lerpf(PI - th0, PI * 0.5 + th0, float(i) / float(ARC_SEGS))
		br_pts.append(Vector2(au1 + rd * cos(a), av0 + rd * sin(a)))
	corners.append({"c": Vector2(au1 - s, av0 + s), "pts": br_pts})

	# Góc 2: TR (au1, av1) - từ cạnh phải (PI + th1 = 1.5*PI - th0? Không: x = au1 - d -> PI + th0; y = av1 - d -> 1.5*PI - th0)
	var tr_pts: Array = []
	for i in range(ARC_SEGS + 1):
		var a: float = lerpf(PI + th0, PI * 1.5 - th0, float(i) / float(ARC_SEGS))
		tr_pts.append(Vector2(au1 + rd * cos(a), av1 + rd * sin(a)))
	corners.append({"c": Vector2(au1 - s, av1 - s), "pts": tr_pts})

	# Góc 3: TL (au0, av1) - từ cạnh đỉnh (2*PI - th0? Không: y = av1 - d -> 1.5*PI + th0; x = au0 + d -> 2*PI - th0)
	var tl_pts: Array = []
	for i in range(ARC_SEGS + 1):
		var a: float = lerpf(PI * 1.5 + th0, TAU - th0, float(i) / float(ARC_SEGS))
		tl_pts.append(Vector2(au0 + rd * cos(a), av1 + rd * sin(a)))
	corners.append({"c": Vector2(au0 + s, av1 - s), "pts": tl_pts})

	# Xây dựng danh sách 4 đoạn biên + 4 cung góc liên tục theo chiều CCW:
	# BL[N]->BL[0] không, cẩn thận thứ tự góc BL: bl_pts[0]=(au0+s, av0+d) trên đáy, bl_pts[N]=(au0+d, av0+s) trên trái!
	# Kiểm tra BR: br_pts[0]=(au1-s, av0+d) trên đáy, br_pts[N]=(au1-d, av0+s) trên phải!
	# Kiểm tra TR: tr_pts[0]=(au1-d, av1-s) trên phải? Wait: cos(PI + th0) = -cos(th0) = -s/rd => au1 - s! sin(PI+th0) = -d/rd => av1 - d!
	# Vậy tr_pts[0] = (au1 - s, av1 - d) trên ĐỈNH, tr_pts[N] = (au1 - d, av1 - s) trên PHẢI!
	# Kiểm tra TL: cos(1.5*PI + th0) = +sin(th0) = +d/rd => au0 + d! sin(1.5*PI+th0) = -cos(th0) = -s/rd => av1 - s!
	# Vậy tl_pts[0] = (au0 + d, av1 - s) trên TRÁI, tl_pts[N] = (au0 + s, av1 - d) trên ĐỈNH!
	# Đặt lại thứ tự CCW chuẩn cho vòng lặp:
	# Đáy: BL.pts[0] -> BR.pts[0]
	# Cung BR: BR.pts[0 .. N] (từ đáy lên phải)
	# Phải: BR.pts[N] -> TR.pts[N]
	# Cung TR (đảo ngược): TR.pts[N .. 0] (từ phải lên đỉnh)
	# Đỉnh: TR.pts[0] -> TL.pts[N]
	# Cung TL (đảo ngược): TL.pts[N .. 0] (từ đỉnh xuống trái)
	# Trái: TL.pts[0] -> BL.pts[N]
	# Cung BL (đảo ngược): BL.pts[N .. 0] (từ trái xuống đáy)
	var loop: Array = []
	for i in range(ARC_SEGS + 1):
		loop.append(br_pts[i])
	for i in range(ARC_SEGS, -1, -1):
		loop.append(tr_pts[i])
	for i in range(ARC_SEGS, -1, -1):
		loop.append(tl_pts[i])
	for i in range(ARC_SEGS, -1, -1):
		loop.append(bl_pts[i])

	return {"s": s, "corners": corners, "loop": loop}


func _emit_scalloped_bevel(b: Builder, key: String, xf: Transform3D, sx: float, au0: float, au1: float, av0: float, av1: float, r_base: float, d_out: float, d_in: float, z_out: float, z_in: float, sign_z: float) -> void:
	var lo_data := _scallop_loop_pts(au0, au1, av0, av1, r_base, d_out)
	var hi_data := _scallop_loop_pts(au0, au1, av0, av1, r_base, d_in)
	var lp_out: Array = lo_data["loop"]
	var lp_in: Array = hi_data["loop"]
	var count: int = lp_out.size()

	for i in count:
		var j: int = (i + 1) % count
		var o0: Vector2 = lp_out[i]
		var o1: Vector2 = lp_out[j]
		var i0: Vector2 = lp_in[i]
		var i1: Vector2 = lp_in[j]
		if o0.distance_squared_to(o1) < 1e-10 and i0.distance_squared_to(i1) < 1e-10:
			continue
		var p0 := xf * Vector3(sx * o0.x, o0.y, z_out)
		var p1 := xf * Vector3(sx * o1.x, o1.y, z_out)
		var p2 := xf * Vector3(sx * i1.x, i1.y, z_in)
		var p3 := xf * Vector3(sx * i0.x, i0.y, z_in)

		# Tính pháp tuyến thực của mặt vát theo hướng ra phía sign_z
		var e1 := p1 - p0
		var e2 := p3 - p0
		var n := e1.cross(e2)
		if n.length_squared() < 1e-12:
			n = (p2 - p1).cross(p0 - p1)
		if n.length_squared() < 1e-12:
			continue
		n = n.normalized()
		var inv_n: Vector3 = xf.basis.inverse() * n
		if inv_n.z * sign_z < 0.0:
			n = -n
			inv_n = -inv_n

		# Độ sáng phân bậc theo hướng lên/xuống mặt vát (nhận ánh sáng tự nhiên cực nét!)
		var ny: float = inv_n.y
		var shade_lo: float = clampf(0.86 + ny * 0.14, 0.72, 1.0)
		var shade_hi: float = clampf(0.92 + ny * 0.10, 0.78, 1.0)
		b.quad(key, p0, p1, p2, p3, n, Color(shade_lo, shade_lo * 1.01, shade_lo * 1.04), Color(shade_hi, shade_hi * 1.01, shade_hi * 1.02))


func _emit_scalloped_ring(b: Builder, key: String, xf: Transform3D, sx: float, au0: float, au1: float, av0: float, av1: float, r_base: float, d_out: float, d_in: float, z: float, sign_z: float, tint: Color) -> void:
	# Dải phẳng nằm tại cùng độ cao z giữa 2 vòng lặp đồng dạng
	_emit_scalloped_bevel(b, key, xf, sx, au0, au1, av0, av1, r_base, d_out, d_in, z, z, sign_z)
	if tint.a < -1.0:
		pass


func _emit_scalloped_cap(b: Builder, key: String, xf: Transform3D, sx: float, au0: float, au1: float, av0: float, av1: float, r_base: float, d: float, z: float, sign_z: float, lo: Color, hi: Color) -> void:
	var data := _scallop_loop_pts(au0, au1, av0, av1, r_base, d)
	var s: float = data["s"]
	var corners: Array = data["corners"]
	var n := (xf.basis * Vector3(0.0, 0.0, sign_z)).normalized()
	var n_arr := [n, n, n]

	var x_in0: float = au0 + s
	var x_in1: float = au1 - s
	var y_in0: float = av0 + s
	var y_in1: float = av1 - s
	var mid_col := lo.lerp(hi, 0.5)

	var pt := func(u: float, v: float) -> Vector3:
		return xf * Vector3(sx * u, v, z)

	var v_col := func(v: float) -> Color:
		return lo.lerp(hi, clampf((v - av0) / maxf(1e-4, av1 - av0), 0.0, 1.0))

	# 1. Hình chữ nhật lõi trung tâm
	b.quad(key, pt.call(x_in0, y_in0), pt.call(x_in1, y_in0), pt.call(x_in1, y_in1), pt.call(x_in0, y_in1), n, v_col.call(y_in0), v_col.call(y_in1))

	# 2. 4 dải chữ nhật cạnh
	# Đáy & Đỉnh
	b.quad(key, pt.call(x_in0, av0 + d), pt.call(x_in1, av0 + d), pt.call(x_in1, y_in0), pt.call(x_in0, y_in0), n, lo, v_col.call(y_in0))
	b.quad(key, pt.call(x_in0, y_in1), pt.call(x_in1, y_in1), pt.call(x_in1, av1 - d), pt.call(x_in0, av1 - d), n, v_col.call(y_in1), hi)
	# Trái & Phải
	b.quad(key, pt.call(au0 + d, y_in0), pt.call(x_in0, y_in0), pt.call(x_in0, y_in1), pt.call(au0 + d, y_in1), n, v_col.call(y_in0), v_col.call(y_in1))
	b.quad(key, pt.call(x_in1, y_in0), pt.call(au1 - d, y_in0), pt.call(au1 - d, y_in1), pt.call(x_in1, y_in1), n, v_col.call(y_in0), v_col.call(y_in1))

	# 3. Quạt tam giác tại 4 góc từ đỉnh trong góc C ra cung tròn khuyết lõm
	for corner in corners:
		var c2: Vector2 = corner["c"]
		var pts: Array = corner["pts"]
		var pc: Vector3 = pt.call(c2.x, c2.y)
		var cc: Color = v_col.call(c2.y)
		for i in range(pts.size() - 1):
			var a2: Vector2 = pts[i]
			var b2: Vector2 = pts[i + 1]
			var pa: Vector3 = pt.call(a2.x, a2.y)
			var pb: Vector3 = pt.call(b2.x, b2.y)
			var ca: Color = v_col.call(a2.y)
			var cb: Color = v_col.call(b2.y)
			b.tri(key, [pc, pa, pb], n_arr, Builder.NO_UV, [cc, ca, cb])
	if mid_col.a < -1.0:
		pass


func _build_upper_glazed_sash(b: Builder, bg: Builder, xf: Transform3D, sx: float, u0: float, u1: float, v0: float, v1: float, z_back: float, z_front: float) -> void:
	var c_lo := Color(0.84, 0.87, 0.91)
	var c_hi := Color(1.0, 1.0, 1.0)
	var c_rec_lo := Color(0.78, 0.82, 0.88)
	var c_rec_hi := Color(0.94, 0.96, 0.99)

	# Gờ nẹp kính mảnh bao quanh ô kính lớn
	var bead := 0.008
	var zb0: float = z_back + 0.006
	var zb1: float = z_front - 0.006
	_u_box(b, "blue_trim", xf, sx, u0, u1, v0, v0 + bead, zb0, zb1, c_rec_lo, c_rec_hi, true)
	_u_box(b, "blue_trim", xf, sx, u0, u1, v1 - bead, v1, zb0, zb1, c_rec_lo, c_rec_hi, true)
	_u_box(b, "blue_trim", xf, sx, u0, u0 + bead, v0 + bead, v1 - bead, zb0, zb1, c_rec_lo, c_rec_hi, false)
	_u_box(b, "blue_trim", xf, sx, u1 - bead, u1, v0 + bead, v1 - bead, zb0, zb1, c_rec_lo, c_rec_hi, false)

	var gu0: float = u0 + bead
	var gu1: float = u1 - bead
	var gv0: float = v0 + bead
	var gv1: float = v1 - bead
	var u_mid: float = (gu0 + gu1) * 0.5
	var mun_hw := 0.011
	var zm0: float = z_back + 0.007
	var zm1: float = z_front - 0.007

	# 1 thanh đố dọc giữa chia 2 cột
	_u_box(b, "blue_paint", xf, sx, u_mid - mun_hw, u_mid + mun_hw, gv0, gv1, zm0, zm1, c_lo, c_hi, false)

	# 2 thanh đố ngang mảnh chia 3 hàng -> 2 cột × 3 hàng = 6 ô kính nhỏ mỗi cánh
	var row_h: float = (gv1 - gv0) / 3.0
	var yh1: float = gv0 + row_h
	var yh2: float = gv0 + row_h * 2.0
	_u_box(b, "blue_paint", xf, sx, gu0, gu1, yh1 - mun_hw, yh1 + mun_hw, zm0, zm1, c_lo, c_hi, true)
	_u_box(b, "blue_paint", xf, sx, gu0, gu1, yh2 - mun_hw, yh2 + mun_hw, zm0, zm1, c_lo, c_hi, true)

	# 6 tấm kính trong suốt (commit vào bg với shadows = false)
	var gz0: float = (z_back + z_front) * 0.5 - 0.002
	var gz1: float = gz0 + 0.004
	var cols_u := [[gu0, u_mid - mun_hw], [u_mid + mun_hw, gu1]]
	var rows_v := [[gv0, yh1 - mun_hw], [yh1 + mun_hw, yh2 - mun_hw], [yh2 + mun_hw, gv1]]
	for cu in cols_u:
		for rv in rows_v:
			_u_box(bg, "glass", xf, sx, cu[0], cu[1], rv[0], rv[1], gz0, gz1, Color.WHITE, Color.WHITE, false)

	# Song sắt ngang bảo vệ mảnh đặt phía trong lớp (-Z của kính)
	if show_bars:
		var bar_z0: float = z_back + 0.005
		var bar_z1: float = bar_z0 + 0.008
		var bar_hr := 0.005
		for rv in rows_v:
			var by: float = (rv[0] + rv[1]) * 0.5
			_u_box(b, "bar_metal", xf, sx, gu0, gu1, by - bar_hr, by + bar_hr, bar_z0, bar_z1, c_lo, c_hi, true)


func _build_leaf_hardware(b: Builder, xf: Transform3D, sx: float, is_left: bool, y_bot0: float, y_bot1: float, y_mid0: float, y_mid1: float, y_top0: float, y_top1: float, z_back: float, z_front: float) -> void:
	var c_lo := Color(0.85, 0.88, 0.92)
	var c_hi := Color(1.0, 1.0, 1.0)

	# 1. 3 Bản lề lá mỗi bên cánh (y = 0.19, 0.96, 1.74 u)
	for hy in [0.19, 0.96, 1.74]:
		# Trục trụ bản lề (knuckle pin) ở mép ngoài (u = 0, z = +0.002)
		var pin_xf := xf * Transform3D(Basis(), Vector3(0.0, hy - 0.042, z_front + 0.002))
		b.prism("metal_dark", pin_xf, 8, 0.0075, 0.0075, 0.084, c_lo, c_hi, true)
		# Lá bản lề ôm cạnh cánh & khuôn
		_u_box(b, "metal_dark", xf, sx, -0.004, 0.022, hy - 0.038, hy + 0.038, z_front - 0.005, z_front + 0.003, c_lo, c_hi, true)

	# 2. Tay nắm khóa, ốp khóa & khoen bát khóa móc ở tầm đố ngang giữa (y = 0.876)
	var lock_y: float = (y_mid0 + y_mid1) * 0.5
	var u_lock: float = LEAF_W - 0.044

	# Ốp khóa chữ nhật dọc mặt ngoài (+Z) và mặt trong (-Z)
	_u_box(b, "metal_dark", xf, sx, u_lock - 0.015, u_lock + 0.015, lock_y - 0.052, lock_y + 0.048, z_front, z_front + 0.005, c_lo, c_hi, true)
	_u_box(b, "metal_dark", xf, sx, u_lock - 0.015, u_lock + 0.015, lock_y - 0.052, lock_y + 0.048, z_back - 0.005, z_back, c_lo, c_hi, true)

	if is_left:
		# Cánh trái: Tay nắm kéo/khóa gạt & bát khoen khóa móc truyền thống gắn trên nẹp che (giống IMG_5266)
		var pull_u: float = LEAF_W - 0.048
		_u_box(b, "metal_dark", xf, sx, pull_u - 0.0045, pull_u + 0.0045, lock_y - 0.048, lock_y + 0.062, z_front + 0.027, z_front + 0.035, c_lo, c_hi, true)
		_u_box(b, "metal_dark", xf, sx, pull_u - 0.0045, pull_u + 0.0045, lock_y + 0.052, lock_y + 0.062, z_front + 0.005, z_front + 0.030, c_lo, c_hi, true)
		_u_box(b, "metal_dark", xf, sx, pull_u - 0.0045, pull_u + 0.0045, lock_y - 0.048, lock_y - 0.038, z_front + 0.005, z_front + 0.030, c_lo, c_hi, true)
		# Khoen bát khóa móc ở mép gặp nhau (vươn ra +Z phía trái khe cửa)
		_u_box(b, "metal_dark", xf, sx, LEAF_W - 0.002, LEAF_W + 0.006, lock_y - 0.011, lock_y + 0.011, z_front + 0.008, z_front + 0.030, c_lo, c_hi, true)
	else:
		# Cánh phải: Tay nắm tròn 3 tầng (đế hoa thị + cổ nhỏ + núm tròn) mặt trước & sau (giống IMG_5266 cánh phải!)
		for dir_z in [1.0, -1.0]:
			var z_base: float = (z_front + 0.004) if dir_z > 0.0 else (z_back - 0.004)
			var rot_x: float = PI * 0.5 if dir_z > 0.0 else -PI * 0.5
			var rose_xf := xf * Transform3D(Basis(Vector3.RIGHT, rot_x), Vector3(sx * u_lock, lock_y, z_base))
			b.prism("metal_dark", rose_xf, 10, 0.018, 0.014, 0.006, c_lo, c_hi, true)
			var neck_xf := xf * Transform3D(Basis(Vector3.RIGHT, rot_x), Vector3(sx * u_lock, lock_y, z_base + dir_z * 0.006))
			b.prism("metal_dark", neck_xf, 8, 0.008, 0.008, 0.014, c_lo, c_hi, true)
			var head_xf := xf * Transform3D(Basis(Vector3.RIGHT, rot_x), Vector3(sx * u_lock, lock_y, z_base + dir_z * 0.018))
			b.prism("metal_dark", head_xf, 10, 0.020, 0.015, 0.014, c_lo, c_hi, true)
		# Khoen đối xứng bát khóa móc (hớp song song cạnh khoen cánh trái khi đóng)
		_u_box(b, "metal_dark", xf, sx, LEAF_W - 0.012, LEAF_W - 0.004, lock_y - 0.011, lock_y + 0.011, z_front + 0.001, z_front + 0.030, c_lo, c_hi, true)

	# 3. Chốt cài chân cánh & chốt cài đỉnh cánh ở mặt trong (-Z) cánh phải cố định (giống IMG_5266 & kf_13)
	if not is_left:
		var bolt_u: float = LEAF_W - 0.024
		# Chốt cài chân cánh (gắn ở đáy đố đứng cạnh khóa, trượt xuống gần sàn)
		_u_box(b, "metal_dark", xf, sx, bolt_u - 0.012, bolt_u + 0.012, y_bot0 + 0.018, y_bot0 + 0.145, z_back - 0.005, z_back, c_lo, c_hi, true)
		var bot_rod_xf := xf * Transform3D(Basis(), Vector3(sx * bolt_u, y_bot0 + 0.004, z_back - 0.009))
		b.prism("metal_dark", bot_rod_xf, 6, 0.005, 0.005, 0.135, c_lo, c_hi, true)
		_u_box(b, "metal_dark", xf, sx, bolt_u - 0.018, bolt_u + 0.002, y_bot0 + 0.095, y_bot0 + 0.105, z_back - 0.022, z_back - 0.008, c_lo, c_hi, true)

		# Chốt cài đỉnh cánh (gắn ở đỉnh đố đứng cạnh khóa, trượt lên đố ngang chính)
		_u_box(b, "metal_dark", xf, sx, bolt_u - 0.012, bolt_u + 0.012, y_top1 - 0.145, y_top1 - 0.018, z_back - 0.005, z_back, c_lo, c_hi, true)
		var top_rod_xf := xf * Transform3D(Basis(), Vector3(sx * bolt_u, y_top1 - 0.140, z_back - 0.009))
		b.prism("metal_dark", top_rod_xf, 6, 0.005, 0.005, 0.140, c_lo, c_hi, true)
		_u_box(b, "metal_dark", xf, sx, bolt_u - 0.018, bolt_u + 0.002, y_top1 - 0.115, y_top1 - 0.105, z_back - 0.022, z_back - 0.008, c_lo, c_hi, true)

	if y_bot1 > 999.0 or y_top0 > 999.0:
		pass
