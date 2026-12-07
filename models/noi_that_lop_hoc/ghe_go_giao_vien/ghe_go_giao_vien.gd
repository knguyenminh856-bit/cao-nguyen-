@tool
extends "res://hd2d/core/gen.gd"
## Ghế Gỗ Tự Nhiên Lưng Cao Của Giáo Viên — Bước 2 (Tĩnh, 1 u = 1 m = 32 texels).
## Bám sát dáng thật trong IMG_5215.jpg & cls_f0180.jpg:
## - Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt trước hướng +Z.
## - Phối 2 tông gỗ sơn PU bóng: khung chân & lưng tựa gỗ gụ nâu đen sẫm (#1b1012..#613532),
##   tấm ván mặt ngồi lồng trong khung diềm bằng gỗ cánh gián/hổ phách ấm (#5a2d18..#cf7b44).
## - Lưng tựa cao uốn vòm dáng vương miện/sóng mềm, ngả sau ~7°, 1 bản tựa giữa rộng
##   tạo 2 khe thoáng bo tròn 4 góc, thanh ngang đỡ chân bản tựa tại y ≈ 0.52 u.

@export var seat_height: float = 0.45:
	set(v):
		seat_height = clampf(v, 0.32, 0.60)
		_queue()
@export var total_height: float = 0.96:
	set(v):
		total_height = clampf(v, 0.72, 1.25)
		_queue()
@export var seat_front_width: float = 0.45:
	set(v):
		seat_front_width = clampf(v, 0.34, 0.58)
		_queue()
@export var seat_back_width: float = 0.40:
	set(v):
		seat_back_width = clampf(v, 0.30, 0.54)
		_queue()
@export var seat_depth: float = 0.43:
	set(v):
		seat_depth = clampf(v, 0.32, 0.54)
		_queue()
@export var back_tilt_deg: float = 7.0:
	set(v):
		back_tilt_deg = clampf(v, 2.0, 14.0)
		_queue()
@export var splat_width: float = 0.110:
	set(v):
		splat_width = clampf(v, 0.06, 0.16)
		_queue()

static var _chair_mats: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var back_h: float = maxf(0.25, total_height - seat_height)
	var extra_back: float = back_h * tan(deg_to_rad(back_tilt_deg)) + 0.035
	var half_w: float = maxf(seat_front_width, seat_back_width) * 0.5 + 0.01
	var min_z: float = -seat_depth * 0.5 - extra_back
	var max_z: float = seat_depth * 0.5 + 0.01
	var r := Rect2(-half_w, min_z, half_w * 2.0, max_z - min_z)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i in 4:
		var c: Vector2 = r.position + r.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


static func _make_wood_mat(cols: Array, rough: float, spec: float, bump: float) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = Kit.SURF
	# pattern 11 giữ lớp sơn PU bóng mịn liền lạc (không loang đốm 4 màu thô trên thanh gỗ mảnh 0.03 u tại 32 texels/u)
	mt.set_shader_parameter("pattern", 11)
	mt.set_shader_parameter("texel", 32.0)
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	mt.set_shader_parameter("rough", rough)
	mt.set_shader_parameter("spec", spec)
	mt.set_shader_parameter("bump", bump)
	mt.set_shader_parameter("moss", 0.0)
	return mt


static func _materials() -> Dictionary:
	if not _chair_mats.is_empty():
		return _chair_mats
	_chair_mats = {
		"dark_mahogany": _make_wood_mat(["#1b1012", "#2d181a", "#452424", "#613532"], 0.42, 0.35, 0.22),
		"amber_seat": _make_wood_mat(["#5a2d18", "#824322", "#ad5e30", "#cf7b44"], 0.38, 0.38, 0.20),
	}
	return _chair_mats


func _map_y(base_y: float) -> float:
	if base_y <= 0.45:
		return base_y * (seat_height / 0.45)
	var back_span: float = maxf(0.25, total_height - seat_height)
	return seat_height + ((base_y - 0.45) / 0.51) * back_span


func _back_z(y: float, x: float) -> float:
	var z_anchor: float = -seat_depth * 0.5 + 0.024
	var dy: float = maxf(0.0, y - seat_height)
	var back_span: float = maxf(0.25, total_height - seat_height)
	var t: float = clampf(dy / back_span, 0.0, 1.0)
	var tilt_z: float = -dy * tan(deg_to_rad(back_tilt_deg))
	var lumbar_z: float = 0.006 * sin(PI * t)
	var edge_x: float = maxf(0.10, seat_back_width * 0.5 - 0.025)
	var ux: float = clampf(absf(x) / edge_x, 0.0, 1.0)
	var cup_z: float = -0.008 * (1.0 - ux * ux)
	return z_anchor + tilt_z + lumbar_z + cup_z


func _face_n(a: Vector3, b: Vector3, c: Vector3, fallback: Vector3) -> Vector3:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return fallback.normalized()
	n = n.normalized()
	if n.dot(fallback) < 0.0:
		n = -n
	return n


func _ring_rect(cx: float, y: float, cz: float, hx: float, hz: float) -> Array:
	return [
		Vector3(cx - hx, y, cz + hz),
		Vector3(cx + hx, y, cz + hz),
		Vector3(cx + hx, y, cz - hz),
		Vector3(cx - hx, y, cz - hz),
	]


func _emit_loft_rings(b: Builder, key: String, rings: Array, cols: Array, cap_bot: bool = true, cap_top: bool = true) -> void:
	var count: int = rings.size()
	if count < 2:
		return
	for i in count - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var c0: Color = cols[i]
		var c1: Color = cols[i + 1]
		var mid0: Vector3 = (r0[0] + r0[1] + r0[2] + r0[3]) * 0.25
		var mid1: Vector3 = (r1[0] + r1[1] + r1[2] + r1[3]) * 0.25
		var ctr: Vector3 = (mid0 + mid1) * 0.5
		for s in 4:
			var sn: int = (s + 1) % 4
			var a: Vector3 = r0[s]
			var bv: Vector3 = r0[sn]
			var cv: Vector3 = r1[sn]
			var d: Vector3 = r1[s]
			var f_mid: Vector3 = (a + bv + cv + d) * 0.25
			var out_hint: Vector3 = f_mid - ctr
			if out_hint.length_squared() < 1e-10:
				out_hint = Vector3.FORWARD
			var n: Vector3 = _face_n(a, bv, cv, out_hint)
			b.quad(key, a, bv, cv, d, n, c0, c1)
	if cap_bot:
		var rb: Array = rings[0]
		var nb: Vector3 = _face_n(rb[0], rb[3], rb[2], Vector3.DOWN)
		b.quad(key, rb[0], rb[3], rb[2], rb[1], nb, cols[0], cols[0])
	if cap_top:
		var rt: Array = rings[count - 1]
		var nt: Vector3 = _face_n(rt[0], rt[1], rt[2], Vector3.UP)
		b.quad(key, rt[0], rt[1], rt[2], rt[3], nt, cols[count - 1], cols[count - 1])


func _emit_beam(b: Builder, key: String, pa: Vector3, pb: Vector3, width_xz: float, height_y: float, c_lo: Color, c_hi: Color) -> void:
	var d: Vector3 = pb - pa
	var length: float = d.length()
	if length < 0.004:
		return
	var z_ax: Vector3 = d / length
	var ref_up: Vector3 = Vector3.UP if absf(z_ax.y) < 0.99 else Vector3.FORWARD
	var x_ax: Vector3 = ref_up.cross(z_ax).normalized()
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), (pa + pb) * 0.5)
	b.box(key, xf, Vector3(width_xz, height_y, length), c_lo, c_hi, true)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _materials()
	b.mats = mats

	# Giữ sắc gỗ gụ nâu đen sẫm bóng và ván ngồi cánh gián/hổ phách trầm ấm sâu như IMG_5215.jpg
	var c_dark_lo := Color(0.54, 0.50, 0.56)
	var c_dark_mid := Color(0.66, 0.62, 0.65)
	var c_dark_hi := Color(0.78, 0.74, 0.74)
	var c_seat_lo := Color(0.58, 0.50, 0.46)
	var c_seat_hi := Color(0.76, 0.69, 0.64)

	_build_seat(b, c_dark_lo, c_dark_mid, c_dark_hi, c_seat_lo, c_seat_hi)
	_build_front_legs_and_stretchers(b, c_dark_lo, c_dark_mid, c_dark_hi)
	_build_rear_legs_and_stiles(b, c_dark_lo, c_dark_mid, c_dark_hi)
	_build_backrest_detail(b, c_dark_lo, c_dark_mid, c_dark_hi)

	root.add_child(b.commit("GheGoGiaoVienMesh", true))


func _trap_corners(inset: float, y: float) -> Array:
	var hw_f: float = seat_front_width * 0.5 - inset
	var hw_b: float = seat_back_width * 0.5 - inset
	var zf: float = seat_depth * 0.5 - inset
	var zb: float = -seat_depth * 0.5 + inset
	return [
		Vector3(-hw_f, y, zf),
		Vector3(hw_f, y, zf),
		Vector3(hw_b, y, zb),
		Vector3(-hw_b, y, zb),
	]


func _build_seat(b: Builder, c_dark_lo: Color, c_dark_mid: Color, c_dark_hi: Color, c_seat_lo: Color, c_seat_hi: Color) -> void:
	var y_top: float = seat_height
	var y_frame_top: float = y_top - 0.001
	var y_chamfer_bot: float = y_top - 0.008
	var y_apron_bot: float = y_top - 0.055
	var rim_w: float = 0.022

	var out_bot: Array = _trap_corners(0.002, y_apron_bot)
	var out_mid: Array = _trap_corners(0.0, y_chamfer_bot)
	var out_top: Array = _trap_corners(0.004, y_frame_top)

	var in_bot: Array = _trap_corners(rim_w, y_apron_bot)
	var in_top: Array = _trap_corners(rim_w, y_frame_top)

	var side_hints := [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT]
	var inner_hints := [Vector3.FORWARD, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT]

	for i in 4:
		var j: int = (i + 1) % 4
		var n_out: Vector3 = _face_n(out_bot[i], out_bot[j], out_mid[j], side_hints[i])
		b.quad("dark_mahogany", out_bot[i], out_bot[j], out_mid[j], out_mid[i], n_out, c_dark_lo, c_dark_mid)
		var n_ch: Vector3 = _face_n(out_mid[i], out_mid[j], out_top[j], (side_hints[i] + Vector3.UP).normalized())
		b.quad("dark_mahogany", out_mid[i], out_mid[j], out_top[j], out_top[i], n_ch, c_dark_mid, c_dark_hi)
		b.quad("dark_mahogany", out_top[i], out_top[j], in_top[j], in_top[i], Vector3.UP, c_dark_hi, c_dark_hi)
		var n_in: Vector3 = _face_n(in_bot[j], in_bot[i], in_top[i], inner_hints[i])
		b.quad("dark_mahogany", in_bot[j], in_bot[i], in_top[i], in_top[j], n_in, c_dark_lo, c_dark_mid)
		b.quad("dark_mahogany", in_bot[i], in_bot[j], out_bot[j], out_bot[i], Vector3.DOWN, c_dark_lo, c_dark_lo)

	# Đáy kín tối màu dưới mặt ngồi (bottom = true)
	var pan_bot_y: float = y_top - 0.036
	var pan_top_y: float = y_top - 0.021
	var pan_b: Array = _trap_corners(rim_w - 0.002, pan_bot_y)
	var pan_t: Array = _trap_corners(rim_w - 0.002, pan_top_y)
	b.quad("dark_mahogany", pan_b[0], pan_b[3], pan_b[2], pan_b[1], Vector3.DOWN, c_dark_lo, c_dark_lo)
	b.quad("dark_mahogany", pan_t[0], pan_t[1], pan_t[2], pan_t[3], Vector3.UP, c_dark_lo, c_dark_mid)

	# Tấm ván mặt ngồi gỗ cánh gián/hổ phách lồng gọn trong khung diềm, mép vát nhẹ
	var seat_inset: float = rim_w + 0.002
	var sb_bot_y: float = y_top - 0.019
	var sb_bev_y: float = y_top - 0.006
	var sb_top_y: float = y_top

	var sb_b: Array = _trap_corners(seat_inset, sb_bot_y)
	var sb_m: Array = _trap_corners(seat_inset, sb_bev_y)
	var sb_t: Array = _trap_corners(seat_inset + 0.006, sb_top_y)

	for i in 4:
		var j: int = (i + 1) % 4
		var n_side: Vector3 = _face_n(sb_b[i], sb_b[j], sb_m[j], side_hints[i])
		b.quad("amber_seat", sb_b[i], sb_b[j], sb_m[j], sb_m[i], n_side, c_seat_lo, c_seat_lo)
		var n_bev: Vector3 = _face_n(sb_m[i], sb_m[j], sb_t[j], (side_hints[i] + Vector3.UP).normalized())
		b.quad("amber_seat", sb_m[i], sb_m[j], sb_t[j], sb_t[i], n_bev, c_seat_lo, c_seat_hi)
	b.quad("amber_seat", sb_b[0], sb_b[3], sb_b[2], sb_b[1], Vector3.DOWN, c_seat_lo, c_seat_lo)
	b.quad("amber_seat", sb_t[0], sb_t[1], sb_t[2], sb_t[3], Vector3.UP, c_seat_hi, c_seat_hi)


func _build_front_legs_and_stretchers(b: Builder, c_dark_lo: Color, c_dark_mid: Color, c_dark_hi: Color) -> void:
	var y_apron_bot: float = seat_height - 0.055
	var y_top: float = seat_height - 0.008
	# Chân trước đặt sát góc diềm (chỉ thụt nhẹ ~3.5 mm mép hoàn thiện như ghế thật)
	var fl_x_top: float = seat_front_width * 0.5 - 0.021
	var fl_z_top: float = seat_depth * 0.5 - 0.021
	var fl_x_bot: float = fl_x_top + 0.004
	var fl_z_bot: float = fl_z_top + 0.005

	var y_side_st: float = _map_y(0.168)
	var y_front_st: float = _map_y(0.198)
	var y_rear_st: float = _map_y(0.200)

	var rear_x: float = seat_back_width * 0.5 - 0.022
	var rear_z_side: float = -seat_depth * 0.5 + 0.014
	var rear_z_back: float = -seat_depth * 0.5 + 0.016

	for s in [-1.0, 1.0]:
		var t_side: float = y_side_st / maxf(0.1, y_apron_bot)
		var leg_x_mid: float = lerpf(fl_x_bot, fl_x_top, t_side)
		var leg_z_mid: float = lerpf(fl_z_bot, fl_z_top, t_side)
		var rings := [
			_ring_rect(s * fl_x_bot, 0.0, fl_z_bot, 0.0115, 0.0115),
			_ring_rect(s * leg_x_mid, y_side_st, leg_z_mid, 0.0140, 0.0140),
			_ring_rect(s * fl_x_top, y_apron_bot, fl_z_top, 0.0170, 0.0170),
			_ring_rect(s * fl_x_top, y_top, fl_z_top, 0.0170, 0.0170),
		]
		var cols := [c_dark_lo, c_dark_mid, c_dark_hi, c_dark_hi]
		_emit_loft_rings(b, "dark_mahogany", rings, cols, true, true)

		# Thanh giằng hông mảnh chắc chắn (y ≈ 0.17 u)
		var p_front := Vector3(s * leg_x_mid, y_side_st, leg_z_mid)
		var p_rear := Vector3(s * rear_x, y_side_st, rear_z_side)
		_emit_beam(b, "dark_mahogany", p_front, p_rear, 0.015, 0.020, c_dark_lo, c_dark_mid)

	# Thanh giằng sau (y ≈ 0.20 u)
	_emit_beam(b, "dark_mahogany",
		Vector3(-rear_x, y_rear_st, rear_z_back),
		Vector3(rear_x, y_rear_st, rear_z_back),
		0.015, 0.020, c_dark_lo, c_dark_mid)

	# Thanh giằng trước mảnh (lệch cao độ nhẹ so với giằng hông giống mộng thật)
	var t_front: float = y_front_st / maxf(0.1, y_apron_bot)
	var fx: float = lerpf(fl_x_bot, fl_x_top, t_front)
	var fz: float = lerpf(fl_z_bot, fl_z_top, t_front)
	_emit_beam(b, "dark_mahogany",
		Vector3(-fx, y_front_st, fz),
		Vector3(fx, y_front_st, fz),
		0.013, 0.017, c_dark_lo, c_dark_mid)


func _stile_x_at(y: float) -> float:
	var x_seat: float = seat_back_width * 0.5 - 0.022
	var x_top: float = x_seat - 0.008
	if y <= seat_height:
		return x_seat
	var t: float = clampf((y - seat_height) / maxf(0.2, total_height - seat_height), 0.0, 1.0)
	return lerpf(x_seat, x_top, t)


func _build_rear_legs_and_stiles(b: Builder, c_dark_lo: Color, c_dark_mid: Color, c_dark_hi: Color) -> void:
	var rear_x_seat: float = seat_back_width * 0.5 - 0.022
	var z_seat: float = -seat_depth * 0.5 + 0.024
	var z_foot: float = -seat_depth * 0.5 - 0.002
	var y_apron_bot: float = seat_height - 0.055
	var y_lower_mid: float = _map_y(0.200)

	var y_samples := [0.0, y_lower_mid, y_apron_bot, seat_height]
	var z_samples := [z_foot, lerpf(z_foot, z_seat, 0.52), z_seat, z_seat]
	var hx_samples := [0.013, 0.015, 0.0165, 0.0165]
	var hz_samples := [0.014, 0.0155, 0.0165, 0.0165]

	var n_back: int = 8
	var y_stile_top: float = _map_y(0.892)
	for k in range(1, n_back + 1):
		var frac: float = float(k) / float(n_back)
		var yy: float = lerpf(seat_height, y_stile_top, frac)
		y_samples.append(yy)
		var sx: float = _stile_x_at(yy)
		z_samples.append(_back_z(yy, sx))
		hx_samples.append(lerpf(0.0165, 0.0145, frac))
		hz_samples.append(lerpf(0.0165, 0.0142, frac))

	for s in [-1.0, 1.0]:
		var rings: Array = []
		var cols: Array = []
		for i in y_samples.size():
			var yy: float = y_samples[i]
			var cx: float = s * (rear_x_seat if yy <= seat_height else _stile_x_at(yy))
			rings.append(_ring_rect(cx, yy, z_samples[i], hx_samples[i], hz_samples[i]))
			var t_col: float = clampf(yy / maxf(0.1, total_height), 0.0, 1.0)
			cols.append(c_dark_lo.lerp(c_dark_hi, t_col))
		_emit_loft_rings(b, "dark_mahogany", rings, cols, true, true)


func _build_backrest_detail(b: Builder, c_dark_lo: Color, c_dark_mid: Color, c_dark_hi: Color) -> void:
	# 1. Thanh ngang đỡ chân bản tựa tại y ≈ 0.52 u (hở khe thoáng nhẹ phía trên mặt ngồi)
	var y_rail_bot: float = _map_y(0.490)
	var y_rail_top: float = _map_y(0.522)
	var rail_half_x: float = _stile_x_at(y_rail_top) + 0.002
	var rail_hz: float = 0.0095
	_build_curved_horizontal_strip(b, "dark_mahogany", -rail_half_x, rail_half_x, 8,
		func(_ax: float) -> Vector2: return Vector2(y_rail_bot, y_rail_top),
		rail_hz, c_dark_mid, c_dark_mid, false)

	# 2. Bản tựa dọc lớn chính giữa (rộng ~0.11 u, ôm lưng nhẹ)
	var y_sp_bot: float = y_rail_top - 0.002
	var y_sp_top: float = _map_y(0.880)
	var ny: int = 8
	var nx: int = 4
	var hz_sp: float = 0.009

	for iy in ny:
		var ty0: float = float(iy) / float(ny)
		var ty1: float = float(iy + 1) / float(ny)
		var y0: float = lerpf(y_sp_bot, y_sp_top, ty0)
		var y1: float = lerpf(y_sp_bot, y_sp_top, ty1)
		var hw0: float = splat_width * 0.5 * lerpf(0.96, 1.04, ty0)
		var hw1: float = splat_width * 0.5 * lerpf(0.96, 1.04, ty1)
		var c0: Color = c_dark_mid.lerp(c_dark_hi, ty0 * 0.85)
		var c1: Color = c_dark_mid.lerp(c_dark_hi, ty1 * 0.85)

		for ix in nx:
			var tx0: float = -1.0 + 2.0 * float(ix) / float(nx)
			var tx1: float = -1.0 + 2.0 * float(ix + 1) / float(nx)
			var x00: float = tx0 * hw0
			var x10: float = tx1 * hw0
			var x01: float = tx0 * hw1
			var x11: float = tx1 * hw1

			var z00: float = _back_z(y0, x00)
			var z10: float = _back_z(y0, x10)
			var z01: float = _back_z(y1, x01)
			var z11: float = _back_z(y1, x11)

			var f00 := Vector3(x00, y0, z00 + hz_sp)
			var f10 := Vector3(x10, y0, z10 + hz_sp)
			var f11 := Vector3(x11, y1, z11 + hz_sp)
			var f01 := Vector3(x01, y1, z01 + hz_sp)
			b.quad("dark_mahogany", f00, f10, f11, f01, _face_n(f00, f10, f11, Vector3.BACK), c0, c1)

			var r00 := Vector3(x00, y0, z00 - hz_sp)
			var r10 := Vector3(x10, y0, z10 - hz_sp)
			var r11 := Vector3(x11, y1, z11 - hz_sp)
			var r01 := Vector3(x01, y1, z01 - hz_sp)
			b.quad("dark_mahogany", r10, r00, r01, r11, _face_n(r10, r00, r01, Vector3.FORWARD), c0, c1)

			if ix == 0:
				b.quad("dark_mahogany", r00, f00, f01, r01, _face_n(r00, f00, f01, Vector3.LEFT), c0, c1)
			if ix == nx - 1:
				b.quad("dark_mahogany", f10, r10, r11, f11, _face_n(f10, r10, r11, Vector3.RIGHT), c0, c1)
			if iy == 0:
				b.quad("dark_mahogany", f00, r00, r10, f10, Vector3.DOWN, c0, c0)
			if iy == ny - 1:
				b.quad("dark_mahogany", f01, f11, r11, r01, Vector3.UP, c1, c1)

	# 3. Bo tròn góc dưới 2 khe thoáng đồng phẳng liền khít với thanh ngang & bản tựa
	var stile_in_bot: float = _stile_x_at(y_rail_top) - 0.0155
	var splat_out_bot: float = splat_width * 0.5 * 0.96
	for s in [-1.0, 1.0]:
		_emit_slot_bottom_fillet(b, s, splat_out_bot, 1.0, y_rail_top, 0.014, 0.0088, c_dark_mid)
		_emit_slot_bottom_fillet(b, s, stile_in_bot, -1.0, y_rail_top, 0.014, 0.0092, c_dark_mid)

	# 4. Thanh vai đỉnh dáng vương miện mềm nối khít liền mạch với mép ngoài 2 đố biên (0 khớp bậc)
	var crest_half_x: float = _stile_x_at(_map_y(0.892)) + 0.0145
	var crest_pts := 36
	_build_curved_horizontal_strip(b, "dark_mahogany", -crest_half_x, crest_half_x, crest_pts,
		func(ax: float) -> Vector2: return _crest_profile(ax, crest_half_x),
		0.0143, c_dark_mid, c_dark_hi, false)


func _emit_slot_bottom_fillet(b: Builder, side_sign: float, x_wall: float, dir_in_slot: float, y_base: float, rad: float, hz: float, col: Color) -> void:
	var segs := 6
	var prev_x: float = x_wall
	var prev_y: float = y_base + rad
	for i in range(1, segs + 1):
		var a: float = PI + (PI * 0.5) * (float(i) / float(segs))
		var cx: float = x_wall + dir_in_slot * rad * (1.0 + cos(a))
		var cy: float = y_base + rad * (1.0 + sin(a))

		var x0: float = side_sign * prev_x
		var x1: float = side_sign * cx
		var xb: float = side_sign * x_wall
		var z0: float = _back_z(prev_y, x0)
		var z1: float = _back_z(cy, x1)
		var zb: float = _back_z(y_base, xb)

		var fp0 := Vector3(x0, prev_y, z0 + hz)
		var fp1 := Vector3(x1, cy, z1 + hz)
		var fpb := Vector3(xb, y_base, zb + hz)
		b.tri("dark_mahogany", [fpb, fp0, fp1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [col, col, col])

		var rp0 := Vector3(x0, prev_y, z0 - hz)
		var rp1 := Vector3(x1, cy, z1 - hz)
		var rpb := Vector3(xb, y_base, zb - hz)
		b.tri("dark_mahogany", [rpb, rp1, rp0], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Builder.NO_UV, [col, col, col])

		var n_arc: Vector3 = _face_n(fp0, fp1, rp1, Vector3(side_sign * dir_in_slot, 1.0, 0.0).normalized())
		b.quad("dark_mahogany", fp0, fp1, rp1, rp0, n_arc, col, col)

		prev_x = cx
		prev_y = cy


const CREST_KS := [0.00, 0.16, 0.30, 0.43, 0.57, 0.72, 0.84, 0.94, 1.00]
const CREST_YT := [0.960, 0.957, 0.944, 0.930, 0.927, 0.936, 0.938, 0.927, 0.906]
const CREST_YB := [0.870, 0.870, 0.872, 0.888, 0.892, 0.884, 0.864, 0.872, 0.892]


func _crest_profile(ax: float, max_x: float) -> Vector2:
	var u: float = clampf(ax / maxf(0.10, max_x), 0.0, 1.0)
	var y_top_b: float = CREST_YT[CREST_YT.size() - 1]
	var y_bot_b: float = CREST_YB[CREST_YB.size() - 1]
	for i in CREST_KS.size() - 1:
		if u <= CREST_KS[i + 1]:
			var f: float = (u - CREST_KS[i]) / maxf(0.0001, CREST_KS[i + 1] - CREST_KS[i])
			var fs: float = f * f * (3.0 - 2.0 * f)
			y_top_b = lerpf(CREST_YT[i], CREST_YT[i + 1], fs)
			y_bot_b = lerpf(CREST_YB[i], CREST_YB[i + 1], fs)
			break
	return Vector2(minf(_map_y(y_bot_b), _map_y(y_top_b)), _map_y(y_top_b))


func _build_curved_horizontal_strip(b: Builder, key: String, x_start: float, x_end: float, segs: int, prof_fn: Callable, hz_base: float, c_lo: Color, c_hi: Color, taper_tips: bool) -> void:
	for i in segs:
		var f0: float = float(i) / float(segs)
		var f1: float = float(i + 1) / float(segs)
		var x0: float = lerpf(x_start, x_end, f0)
		var x1: float = lerpf(x_start, x_end, f1)
		var p0: Vector2 = prof_fn.call(absf(x0))
		var p1: Vector2 = prof_fn.call(absf(x1))

		var hz0: float = hz_base
		var hz1: float = hz_base
		if taper_tips:
			var tip0: float = clampf((absf(x0) - (absf(x_end) - 0.012)) / 0.012, 0.0, 1.0)
			var tip1: float = clampf((absf(x1) - (absf(x_end) - 0.012)) / 0.012, 0.0, 1.0)
			hz0 = hz_base * lerpf(1.0, 0.85, tip0)
			hz1 = hz_base * lerpf(1.0, 0.85, tip1)

		var z0_b: float = _back_z(p0.x, x0)
		var z0_t: float = _back_z(p0.y, x0)
		var z1_b: float = _back_z(p1.x, x1)
		var z1_t: float = _back_z(p1.y, x1)

		var fb0 := Vector3(x0, p0.x, z0_b + hz0)
		var fb1 := Vector3(x1, p1.x, z1_b + hz1)
		var ft1 := Vector3(x1, p1.y, z1_t + hz1)
		var ft0 := Vector3(x0, p0.y, z0_t + hz0)

		var rb0 := Vector3(x0, p0.x, z0_b - hz0)
		var rb1 := Vector3(x1, p1.x, z1_b - hz1)
		var rt1 := Vector3(x1, p1.y, z1_t - hz1)
		var rt0 := Vector3(x0, p0.y, z0_t - hz0)

		if absf(p0.y - p0.x) > 0.001 or absf(p1.y - p1.x) > 0.001:
			b.quad(key, fb0, fb1, ft1, ft0, _face_n(fb0, fb1, ft1, Vector3.BACK), c_lo, c_hi)
			b.quad(key, rb1, rb0, rt0, rt1, _face_n(rb1, rb0, rt0, Vector3.FORWARD), c_lo, c_hi)
			b.quad(key, ft0, ft1, rt1, rt0, _face_n(ft0, ft1, rt1, Vector3.UP), c_hi, c_hi)
			b.quad(key, rb0, rb1, fb1, fb0, _face_n(rb0, rb1, fb1, Vector3.DOWN), c_lo, c_lo)
		if i == 0 and absf(p0.y - p0.x) > 0.001:
			b.quad(key, rb0, fb0, ft0, rt0, Vector3.LEFT, c_lo, c_hi)
		if i == segs - 1 and absf(p1.y - p1.x) > 0.001:
			b.quad(key, fb1, rb1, rt1, ft1, Vector3.RIGHT, c_lo, c_hi)
