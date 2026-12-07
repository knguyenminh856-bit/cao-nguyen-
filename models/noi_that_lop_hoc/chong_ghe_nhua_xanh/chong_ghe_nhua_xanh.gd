@tool
extends "res://hd2d/core/gen.gd"
## Chồng Ghế Đẩu Nhựa Xanh Chào Cờ Góc Lớp (12A1) — Bước 2 (Tĩnh, 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy 4 chân chiếc ghế dưới cùng (min_y = 0.0), mặt trước hướng +Z.
## Điều chỉnh stack_count = 1 cho 1 chiếc ghế lẻ (cao 0.44 u) hoặc stack_count = 12 cho chồng ghế góc lớp (~1.045 u).

const SURF := preload("res://hd2d/shaders/surface.gdshader")

const SEAT_HEIGHT := 0.440
const RIM_THICK := 0.032
const Y_NECK := SEAT_HEIGHT - RIM_THICK # 0.408 u
const SEAT_UNDERSIDE_Y := 0.422
const WALL_T := 0.0032

const HALF_SEAT := 0.1450       # 0.290 × 0.290 u ở vành ngoài ghế
const HALF_TOP_BEVEL := 0.1365
const HALF_NECK := 0.1390       # thụt gọn 5 mm dưới gờ vành 0.1440 -> không hở khe/lồi mép; đường kính góc ~0.251 u (~0.26 u)
const HALF_SHOULDER := 0.1492   # tại y_local = 0.374 u giúp mép trong >= 0.1460 > 0.1450 vành ghế dưới
const Y_SHOULDER := 0.374
const HALF_FOOT := 0.1750       # 0.350 × 0.350 u tại mặt đáy tiếp đất

const FILLET_SEAT := 0.048
const FILLET_NECK := 0.046
const FILLET_FOOT := 0.022

const HOLE_RX := 0.017
const HOLE_RZ := 0.027
const HOLE_BEVEL := 0.0045

const STRETCHER_Y_MID := 0.145 # ~1/3 chiều cao từ đất lên
const STRETCHER_HALF_H := 0.009

@export_range(1, 18, 1) var stack_count: int = 12:
	set(v):
		stack_count = clampi(v, 1, 18)
		_queue()

@export_range(0.045, 0.075, 0.001) var step_y: float = 0.055:
	set(v):
		step_y = clampf(v, 0.045, 0.075)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-HALF_FOOT, -HALF_FOOT, HALF_FOOT * 2.0, HALF_FOOT * 2.0)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _make_plastic_mat() -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", 11)
	mt.set_shader_parameter("texel", 32.0)
	mt.set_shader_parameter("c0", Color.html("#3b488c"))
	mt.set_shader_parameter("c1", Color.html("#5364b4"))
	mt.set_shader_parameter("c2", Color.html("#6e81d6"))
	mt.set_shader_parameter("c3", Color.html("#8ea0f0"))
	mt.set_shader_parameter("rough", 0.52)
	mt.set_shader_parameter("spec", 0.28)
	mt.set_shader_parameter("bump", 0.05)
	mt.set_shader_parameter("moss", 0.0)
	return mt


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = {"plastic": _make_plastic_mat()}
	for i in stack_count:
		var y0: float = float(i) * step_y
		var ao_scale: float = 1.0 if i == stack_count - 1 else 0.93
		_emit_stool(b, y0, ao_scale)
	root.add_child(b.commit("ChongGheNhuaXanh", true))


## Tạo vòng 32 điểm bo góc phân bố đều cả cạnh thẳng và góc bo (CCW trên XZ).
func _rounded_loop(half_ext: float, fillet_r: float) -> Array:
	var r: float = clampf(fillet_r, 0.002, half_ext - 0.004)
	var c: float = half_ext - r
	var centers: Array = [
		Vector2(c, c),
		Vector2(-c, c),
		Vector2(-c, -c),
		Vector2(c, -c),
	]
	var edge_starts: Array = [
		Vector2(c, half_ext),
		Vector2(-half_ext, c),
		Vector2(-c, -half_ext),
		Vector2(half_ext, -c),
	]
	var edge_ends: Array = [
		Vector2(-c, half_ext),
		Vector2(-half_ext, -c),
		Vector2(c, -half_ext),
		Vector2(half_ext, c),
	]
	var pts: Array = []
	for q in 4:
		var cen: Vector2 = centers[q]
		var a0: float = float(q) * PI * 0.5
		for s in 5:
			var ang: float = a0 + (float(s) / 4.0) * (PI * 0.5)
			pts.append(cen + Vector2(cos(ang) * r, sin(ang) * r))
		var es: Vector2 = edge_starts[q]
		var ee: Vector2 = edge_ends[q]
		for e in range(1, 4):
			pts.append(es.lerp(ee, float(e) / 4.0))
	return pts


## Tạo vòng lỗ bầu dục 32 điểm theo góc chuẩn hóa khớp 1-1 với vòng ngoài.
func _hole_loop_matching(outer_pts: Array, rx: float, rz: float) -> Array:
	var pts: Array = []
	for p in outer_pts:
		var v: Vector2 = p
		var ang: float = atan2(v.y, v.x)
		pts.append(Vector2(cos(ang) * rx, sin(ang) * rz))
	return pts


func _smooth_quad(
	b: Builder,
	key: String,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3,
	c0: Color, c1: Color, c2: Color, c3: Color
) -> void:
	b.tri(key, [p0, p1, p2], [n0, n1, n2], Builder.NO_UV, [c0, c1, c2])
	b.tri(key, [p0, p2, p3], [n0, n2, n3], Builder.NO_UV, [c0, c2, c3])


func _emit_ring_strip(
	b: Builder,
	key: String,
	pts_a: Array, y_a: float, n_a: Array, col_a: Color,
	pts_b: Array, y_b: float, n_b: Array, col_b: Color
) -> void:
	var count: int = pts_a.size()
	for k in count:
		var kn: int = (k + 1) % count
		var pa0 := Vector3(pts_a[k].x, y_a, pts_a[k].y)
		var pa1 := Vector3(pts_a[kn].x, y_a, pts_a[kn].y)
		var pb1 := Vector3(pts_b[kn].x, y_b, pts_b[kn].y)
		var pb0 := Vector3(pts_b[k].x, y_b, pts_b[k].y)
		_smooth_quad(b, key, pa0, pa1, pb1, pb0, n_a[k], n_a[kn], n_b[kn], n_b[k], col_a, col_a, col_b, col_b)


func _ring_radial_normals(pts: Array, ny: float, inward: bool = false) -> Array:
	var nrms: Array = []
	var count: int = pts.size()
	for k in count:
		var prev_p: Vector2 = pts[(k - 1 + count) % count]
		var next_p: Vector2 = pts[(k + 1) % count]
		var tang: Vector2 = next_p - prev_p
		var out_xz := Vector2(tang.y, -tang.x)
		if out_xz.dot(pts[k]) < 0.0:
			out_xz = -out_xz
		if inward:
			out_xz = -out_xz
		if out_xz.length_squared() < 1e-8:
			out_xz = Vector2(1.0, 0.0)
		else:
			out_xz = out_xz.normalized()
		nrms.append(Vector3(out_xz.x, ny, out_xz.y).normalized())
	return nrms


func _leg_half(y_local: float) -> float:
	if y_local <= Y_SHOULDER:
		var t: float = clampf(y_local / Y_SHOULDER, 0.0, 1.0)
		return lerpf(HALF_FOOT, HALF_SHOULDER, t)
	var u: float = clampf((y_local - Y_SHOULDER) / (Y_NECK - Y_SHOULDER), 0.0, 1.0)
	return lerpf(HALF_SHOULDER, HALF_NECK, u * u)


func _leg_fillet(y_local: float) -> float:
	var t: float = clampf(y_local / Y_SHOULDER, 0.0, 1.0)
	return lerpf(FILLET_FOOT, FILLET_NECK, t)


func _leg_wing_start(y_local: float) -> float:
	var half_ext: float = _leg_half(y_local)
	var r: float = _leg_fillet(y_local)
	var c: float = half_ext - r
	var t_h: float = clampf(y_local / Y_NECK, 0.0, 1.0)
	var wing: float = lerpf(0.024, 0.036, t_h)
	return maxf(0.020, c - wing)


func _ao_col(v: float, ao_scale: float) -> Color:
	var f: float = clampf(v * ao_scale, 0.36, 1.0)
	return Color(f, f * 0.99, clampf(f * 1.03, 0.36, 1.0))


func _emit_stool(b: Builder, y0: float, ao_scale: float) -> void:
	_emit_seat_and_rim(b, y0, ao_scale)
	_emit_underseat_ribs(b, y0, ao_scale)
	_emit_legs(b, y0, ao_scale)
	_emit_arches(b, y0, ao_scale)
	_emit_stretchers(b, y0, ao_scale)


func _emit_seat_and_rim(b: Builder, y0: float, ao_scale: float) -> void:
	var key := "plastic"
	var y_top: float = y0 + SEAT_HEIGHT
	var y_bevel: float = y0 + SEAT_HEIGHT - 0.005
	var y_rim_mid1: float = y0 + SEAT_HEIGHT - 0.014
	var y_rim_mid2: float = y0 + SEAT_HEIGHT - 0.025
	var y_rim_bot: float = y0 + Y_NECK
	var y_under: float = y0 + SEAT_UNDERSIDE_Y
	var y_hole_lip: float = y_top - 0.004

	var loop_top_outer: Array = _rounded_loop(HALF_TOP_BEVEL, FILLET_SEAT - 0.004)
	var loop_bevel: Array = _rounded_loop(0.1420, FILLET_SEAT - 0.001)
	var loop_rim_mid1: Array = _rounded_loop(0.1448, FILLET_SEAT)
	var loop_rim_mid2: Array = _rounded_loop(HALF_SEAT, FILLET_SEAT)
	var loop_rim_bot: Array = _rounded_loop(0.1440, FILLET_SEAT)
	var loop_rim_in: Array = _rounded_loop(HALF_NECK - WALL_T - 0.001, FILLET_NECK - WALL_T)
	var loop_under_edge: Array = _rounded_loop(HALF_NECK - WALL_T - 0.002, FILLET_NECK - WALL_T)

	var loop_hole_chamfer: Array = _hole_loop_matching(loop_top_outer, HOLE_RX + HOLE_BEVEL, HOLE_RZ + HOLE_BEVEL)
	var loop_hole_top: Array = _hole_loop_matching(loop_top_outer, HOLE_RX, HOLE_RZ)
	var loop_hole_bot: Array = _hole_loop_matching(loop_top_outer, HOLE_RX, HOLE_RZ)

	var up_nrms: Array = []
	var dn_nrms: Array = []
	for _k in loop_top_outer.size():
		up_nrms.append(Vector3.UP)
		dn_nrms.append(Vector3.DOWN)

	var c_top := _ao_col(0.89, ao_scale)
	var c_bev := _ao_col(0.86, ao_scale)
	var c_mid := _ao_col(0.83, ao_scale)
	var c_bot := _ao_col(0.70, ao_scale)
	var c_lip := _ao_col(0.54, ao_scale)
	var c_und := _ao_col(0.50, ao_scale)
	var c_hole_top := _ao_col(0.78, ao_scale)
	var c_hole_bot := _ao_col(0.45, ao_scale)

	# 1. Mặt trên ghế từ mép vát lỗ nhấc tay ra mép vát ngoài
	_emit_ring_strip(b, key, loop_hole_chamfer, y_top, up_nrms, c_top, loop_top_outer, y_top, up_nrms, c_top)

	# 2. Vành rìa uốn cụp xuống dày 0.032 u (y_top -> y_rim_bot)
	var n_top_out: Array = _ring_radial_normals(loop_top_outer, 0.72, false)
	var n_bev: Array = _ring_radial_normals(loop_bevel, 0.36, false)
	var n_mid1: Array = _ring_radial_normals(loop_rim_mid1, 0.08, false)
	var n_mid2: Array = _ring_radial_normals(loop_rim_mid2, -0.04, false)
	var n_bot: Array = _ring_radial_normals(loop_rim_bot, -0.18, false)

	_emit_ring_strip(b, key, loop_top_outer, y_top, n_top_out, c_top, loop_bevel, y_bevel, n_bev, c_bev)
	_emit_ring_strip(b, key, loop_bevel, y_bevel, n_bev, c_bev, loop_rim_mid1, y_rim_mid1, n_mid1, c_mid)
	_emit_ring_strip(b, key, loop_rim_mid1, y_rim_mid1, n_mid1, c_mid, loop_rim_mid2, y_rim_mid2, n_mid2, c_mid)
	_emit_ring_strip(b, key, loop_rim_mid2, y_rim_mid2, n_mid2, c_mid, loop_rim_bot, y_rim_bot, n_bot, c_bot)

	# 3. Mặt đáy gờ vành & hốc lòng dưới mặt ghế (bottom = true) — phủ kín tới bên trong cổ chân
	_emit_ring_strip(b, key, loop_rim_bot, y_rim_bot, dn_nrms, c_bot, loop_rim_in, y_rim_bot, dn_nrms, c_lip)
	var n_cav_in: Array = _ring_radial_normals(loop_rim_in, 0.0, true)
	var n_und_in: Array = _ring_radial_normals(loop_under_edge, 0.0, true)
	_emit_ring_strip(b, key, loop_rim_in, y_rim_bot, n_cav_in, c_lip, loop_under_edge, y_under, n_und_in, c_und)
	_emit_ring_strip(b, key, loop_under_edge, y_under, dn_nrms, c_und, loop_hole_bot, y_under, dn_nrms, c_hole_bot)

	# 4. Thành lỗ bầu dục nhấc tay xuyên qua mặt ghế
	var n_hole_ch: Array = _ring_radial_normals(loop_hole_chamfer, 0.65, true)
	var n_hole_in: Array = _ring_radial_normals(loop_hole_top, 0.0, true)
	_emit_ring_strip(b, key, loop_hole_top, y_hole_lip, n_hole_in, c_hole_top, loop_hole_chamfer, y_top, n_hole_ch, c_top)
	_emit_ring_strip(b, key, loop_hole_bot, y_under, n_hole_in, c_hole_bot, loop_hole_top, y_hole_lip, n_hole_in, c_hole_top)


func _emit_underseat_ribs(b: Builder, y0: float, ao_scale: float) -> void:
	var key := "plastic"
	var y_rib_bot: float = y0 + Y_NECK + 0.004
	var y_rib_top: float = y0 + SEAT_UNDERSIDE_Y + 0.001
	var h_rib: float = y_rib_top - y_rib_bot
	var yc: float = (y_rib_bot + y_rib_top) * 0.5
	var c_lo := _ao_col(0.46, ao_scale)
	var c_hi := _ao_col(0.56, ao_scale)
	var r0: float = 0.036
	var r1: float = 0.120
	var r_len: float = r1 - r0
	var r_mid: float = (r0 + r1) * 0.5
	for q in 4:
		var sx: float = 1.0 if (q == 0 or q == 3) else -1.0
		var sz: float = 1.0 if (q < 2) else -1.0
		var dir := Vector3(sx, 0.0, sz).normalized()
		var side := Vector3(-dir.z, 0.0, dir.x)
		var bas := Basis(side, Vector3.UP, dir)
		var xf := Transform3D(bas, Vector3(dir.x * r_mid, yc, dir.z * r_mid))
		b.box(key, xf, Vector3(0.004, h_rib, r_len), c_lo, c_hi, true)


## Tạo profile tiết diện chữ L bo góc ngoài cho 1 chân ở cao độ y_local.
func _leg_corner_profiles(y_local: float, quadrant: int) -> Dictionary:
	var half_ext: float = _leg_half(y_local)
	var r: float = _leg_fillet(y_local)
	var c: float = half_ext - r
	var wing_start: float = _leg_wing_start(y_local)

	var out_base: Array = []
	out_base.append(Vector2(half_ext, wing_start))
	for s in 5:
		var ang: float = (float(s) / 4.0) * (PI * 0.5)
		out_base.append(Vector2(c + cos(ang) * r, c + sin(ang) * r))
	out_base.append(Vector2(wing_start, half_ext))

	var r_in: float = maxf(0.002, r - WALL_T)
	var half_in: float = half_ext - WALL_T
	var in_base: Array = []
	in_base.append(Vector2(half_in, wing_start))
	for s in 5:
		var ang: float = (float(s) / 4.0) * (PI * 0.5)
		in_base.append(Vector2(c + cos(ang) * r_in, c + sin(ang) * r_in))
	in_base.append(Vector2(wing_start, half_in))

	var sx: float = 1.0
	var sz: float = 1.0
	var flip: bool = false
	match quadrant:
		0:
			sx = 1.0; sz = 1.0; flip = false
		1:
			sx = -1.0; sz = 1.0; flip = true
		2:
			sx = -1.0; sz = -1.0; flip = false
		3:
			sx = 1.0; sz = -1.0; flip = true

	var out_pts: Array = []
	var in_pts: Array = []
	var out_nrms: Array = []
	var in_nrms: Array = []

	for idx in out_base.size():
		var src_i: int = (out_base.size() - 1 - idx) if flip else idx
		var op: Vector2 = out_base[src_i]
		var ip: Vector2 = in_base[src_i]
		out_pts.append(Vector2(op.x * sx, op.y * sz))
		in_pts.append(Vector2(ip.x * sx, ip.y * sz))

		var n2: Vector2
		if src_i == 0:
			n2 = Vector2(1.0, 0.0)
		elif src_i == out_base.size() - 1:
			n2 = Vector2(0.0, 1.0)
		else:
			var ang: float = (float(src_i - 1) / 4.0) * (PI * 0.5)
			n2 = Vector2(cos(ang), sin(ang))
		var nw := Vector3(n2.x * sx, 0.08, n2.y * sz).normalized()
		out_nrms.append(nw)
		in_nrms.append(Vector3(-nw.x, -0.08, -nw.z).normalized())

	return {"out": out_pts, "in": in_pts, "no": out_nrms, "ni": in_nrms}


func _emit_legs(b: Builder, y0: float, ao_scale: float) -> void:
	var key := "plastic"
	var y_slices: Array = [0.000, 0.014, 0.136, 0.154, 0.265, Y_SHOULDER, 0.391, Y_NECK]
	var ao_vals: Array = [0.68, 0.72, 0.79, 0.81, 0.85, 0.83, 0.68, 0.56]

	for q in 4:
		var profs: Array = []
		for ys in y_slices:
			profs.append(_leg_corner_profiles(float(ys), q))

		var cnt: int = profs[0]["out"].size()
		for si in y_slices.size() - 1:
			var ya: float = y0 + float(y_slices[si])
			var yb: float = y0 + float(y_slices[si + 1])
			var pa: Dictionary = profs[si]
			var pb: Dictionary = profs[si + 1]
			var ca: Color = _ao_col(float(ao_vals[si]), ao_scale)
			var cb: Color = _ao_col(float(ao_vals[si + 1]), ao_scale)

			for k in cnt - 1:
				var o0 := Vector3(pa["out"][k].x, ya, pa["out"][k].y)
				var o1 := Vector3(pa["out"][k + 1].x, ya, pa["out"][k + 1].y)
				var o2 := Vector3(pb["out"][k + 1].x, yb, pb["out"][k + 1].y)
				var o3 := Vector3(pb["out"][k].x, yb, pb["out"][k].y)
				_smooth_quad(b, key, o0, o1, o2, o3, pa["no"][k], pa["no"][k + 1], pb["no"][k + 1], pb["no"][k], ca, ca, cb, cb)

				var i0 := Vector3(pa["in"][k].x, ya, pa["in"][k].y)
				var i1 := Vector3(pa["in"][k + 1].x, ya, pa["in"][k + 1].y)
				var i2 := Vector3(pb["in"][k + 1].x, yb, pb["in"][k + 1].y)
				var i3 := Vector3(pb["in"][k].x, yb, pb["in"][k].y)
				_smooth_quad(b, key, i1, i0, i3, i2, pa["ni"][k + 1], pa["ni"][k], pb["ni"][k], pb["ni"][k + 1], ca, ca, cb, cb)

			# Chỉ đóng mép cạnh tại các đoạn không nối liền vòm hoặc thanh giằng (tránh thừa mặt trong)
			var y_mid_seg: float = (float(y_slices[si]) + float(y_slices[si + 1])) * 0.5
			if y_mid_seg < 0.265:
				var ea0 := Vector3(pa["out"][0].x, ya, pa["out"][0].y)
				var ea1 := Vector3(pa["in"][0].x, ya, pa["in"][0].y)
				var ea2 := Vector3(pb["in"][0].x, yb, pb["in"][0].y)
				var ea3 := Vector3(pb["out"][0].x, yb, pb["out"][0].y)
				var nea: Vector3 = (ea1 - ea0).cross(ea3 - ea0).normalized()
				if nea.dot(Vector3(pa["out"][0].x, 0.0, pa["out"][0].y) - Vector3(pa["out"][1].x, 0.0, pa["out"][1].y)) < 0.0:
					nea = -nea
				b.quad(key, ea0, ea1, ea2, ea3, nea, ca, cb)

				var last: int = cnt - 1
				var eb0 := Vector3(pa["out"][last].x, ya, pa["out"][last].y)
				var eb1 := Vector3(pa["in"][last].x, ya, pa["in"][last].y)
				var eb2 := Vector3(pb["in"][last].x, yb, pb["in"][last].y)
				var eb3 := Vector3(pb["out"][last].x, yb, pb["out"][last].y)
				var neb: Vector3 = (eb1 - eb0).cross(eb3 - eb0).normalized()
				if neb.dot(Vector3(pa["out"][last].x, 0.0, pa["out"][last].y) - Vector3(pa["out"][last - 1].x, 0.0, pa["out"][last - 1].y)) < 0.0:
					neb = -neb
				b.quad(key, eb0, eb1, eb2, eb3, neb, ca, cb)

		# Mặt đáy đế chân tiếp đất (bottom = true tại y_local = 0.0)
		var p_bot: Dictionary = profs[0]
		var y_bot: float = y0
		var c_bot: Color = _ao_col(float(ao_vals[0]) * 0.85, ao_scale)
		for k in cnt - 1:
			var bo0 := Vector3(p_bot["out"][k].x, y_bot, p_bot["out"][k].y)
			var bo1 := Vector3(p_bot["out"][k + 1].x, y_bot, p_bot["out"][k + 1].y)
			var bi1 := Vector3(p_bot["in"][k + 1].x, y_bot, p_bot["in"][k + 1].y)
			var bi0 := Vector3(p_bot["in"][k].x, y_bot, p_bot["in"][k].y)
			b.quad(key, bo0, bi0, bi1, bo1, Vector3.DOWN, c_bot, c_bot)


func _arch_bottom_y(u: float, u_end: float) -> float:
	var au: float = absf(u)
	var u_flat: float = 0.030
	if au <= u_flat:
		return 0.376
	var f: float = clampf((au - u_flat) / maxf(0.005, u_end - u_flat), 0.0, 1.0)
	var ease: float = pow(f, 1.75)
	return lerpf(0.376, 0.265, ease)


func _arch_ao(y_local: float, ao_scale: float) -> Color:
	var t: float = clampf((y_local - 0.265) / (Y_NECK - 0.265), 0.0, 1.0)
	var v: float = lerpf(0.84, 0.56, t * t)
	return _ao_col(v, ao_scale)


func _emit_arch_quad_clean(
	b: Builder,
	key: String,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	n: Vector3,
	c0: Color, c1: Color, c2: Color, c3: Color
) -> void:
	if (p1 - p0).cross(p2 - p0).length_squared() > 1e-12:
		b.tri(key, [p0, p1, p2], [n, n, n], Builder.NO_UV, [c0, c1, c2])
	if (p2 - p0).cross(p3 - p0).length_squared() > 1e-12:
		b.tri(key, [p0, p2, p3], [n, n, n], Builder.NO_UV, [c0, c2, c3])


func _emit_arches(b: Builder, y0: float, ao_scale: float) -> void:
	# 4 gân vòm uốn cong mượt tiếp tuyến vào chân (_leg_half), không tam giác suy biến, không Z-fighting
	var key := "plastic"
	var segs: int = 12
	var y_levels: Array = [0.265, Y_SHOULDER, 0.391, Y_NECK]

	var sides: Array = [
		{"n": Vector3.BACK,  "u_ax": Vector3.RIGHT},
		{"n": Vector3.FORWARD, "u_ax": Vector3.LEFT},
		{"n": Vector3.RIGHT, "u_ax": Vector3.FORWARD},
		{"n": Vector3.LEFT,  "u_ax": Vector3.BACK},
	]

	for s_info in sides:
		var n_out: Vector3 = s_info["n"]
		var u_ax: Vector3 = s_info["u_ax"]
		var n_in: Vector3 = -n_out
		var n_out_s: Vector3 = Vector3(n_out.x, 0.08, n_out.z).normalized()
		var n_in_s: Vector3 = -n_out_s

		for i in segs:
			var t0: float = float(i) / float(segs) * 2.0 - 1.0
			var t1: float = float(i + 1) / float(segs) * 2.0 - 1.0
			var u_ref_end: float = _leg_wing_start(0.32)
			var u0_approx: float = t0 * u_ref_end
			var u1_approx: float = t1 * u_ref_end
			var yb0_l: float = _arch_bottom_y(u0_approx, u_ref_end)
			var yb1_l: float = _arch_bottom_y(u1_approx, u_ref_end)

			var col_ys: Array = []
			col_ys.append(minf(yb0_l, yb1_l))
			for yl in y_levels:
				var yf: float = float(yl)
				if yf > col_ys[col_ys.size() - 1] + 0.002 and yf < Y_NECK - 0.002:
					col_ys.append(yf)
			col_ys.append(Y_NECK)

			for li in col_ys.size() - 1:
				var y_a: float = float(col_ys[li])
				var y_b: float = float(col_ys[li + 1])
				var ya0: float = maxf(y_a, yb0_l)
				var ya1: float = maxf(y_a, yb1_l)
				var yb0: float = maxf(y_b, yb0_l)
				var yb1: float = maxf(y_b, yb1_l)
				if yb0 <= ya0 + 0.0002 and yb1 <= ya1 + 0.0002:
					continue

				var ua0: float = t0 * _leg_wing_start(ya0)
				var ua1: float = t1 * _leg_wing_start(ya1)
				var ub0: float = t0 * _leg_wing_start(yb0)
				var ub1: float = t1 * _leg_wing_start(yb1)

				var ha0: float = _leg_half(ya0)
				var ha1: float = _leg_half(ya1)
				var hb0: float = _leg_half(yb0)
				var hb1: float = _leg_half(yb1)

				var p0 := u_ax * ua0 + n_out * ha0 + Vector3(0.0, y0 + ya0, 0.0)
				var p1 := u_ax * ua1 + n_out * ha1 + Vector3(0.0, y0 + ya1, 0.0)
				var p2 := u_ax * ub1 + n_out * hb1 + Vector3(0.0, y0 + yb1, 0.0)
				var p3 := u_ax * ub0 + n_out * hb0 + Vector3(0.0, y0 + yb0, 0.0)

				var pi0 := p0 - n_out * WALL_T
				var pi1 := p1 - n_out * WALL_T
				var pi2 := p2 - n_out * WALL_T
				var pi3 := p3 - n_out * WALL_T

				var ca0: Color = _arch_ao(ya0, ao_scale)
				var ca1: Color = _arch_ao(ya1, ao_scale)
				var cb1: Color = _arch_ao(yb1, ao_scale)
				var cb0: Color = _arch_ao(yb0, ao_scale)

				_emit_arch_quad_clean(b, key, p0, p1, p2, p3, n_out_s, ca0, ca1, cb1, cb0)
				_emit_arch_quad_clean(b, key, pi1, pi0, pi3, pi2, n_in_s, ca1, ca0, cb0, cb1)

			# Mặt dưới gờ đáy vòm (bottom = true)
			var u_b0: float = t0 * _leg_wing_start(yb0_l)
			var u_b1: float = t1 * _leg_wing_start(yb1_l)
			var pb0 := u_ax * u_b0 + n_out * _leg_half(yb0_l) + Vector3(0.0, y0 + yb0_l, 0.0)
			var pb1 := u_ax * u_b1 + n_out * _leg_half(yb1_l) + Vector3(0.0, y0 + yb1_l, 0.0)
			var pib0 := pb0 - n_out * WALL_T
			var pib1 := pb1 - n_out * WALL_T
			var d_tan: Vector3 = (pb1 - pb0).normalized()
			var n_arch_dn: Vector3 = n_out.cross(d_tan).normalized()
			if n_arch_dn.y > 0.0:
				n_arch_dn = -n_arch_dn
			var c_dn := _ao_col(0.54, ao_scale)
			b.quad(key, pb0, pib0, pib1, pb1, n_arch_dn, c_dn, c_dn)


func _emit_stretchers(b: Builder, y0: float, ao_scale: float) -> void:
	# 4 thanh giằng ngang thanh thoát nối 4 chân ở khoảng 1/3 chiều cao (y_local = 0.136 .. 0.154)
	var key := "plastic"
	var y_lo_l: float = STRETCHER_Y_MID - STRETCHER_HALF_H
	var y_hi_l: float = STRETCHER_Y_MID + STRETCHER_HALF_H
	var y_lo: float = y0 + y_lo_l
	var y_hi: float = y0 + y_hi_l

	var h_lo: float = _leg_half(y_lo_l)
	var h_hi: float = _leg_half(y_hi_l)
	var u_lo: float = _leg_wing_start(y_lo_l)
	var u_hi: float = _leg_wing_start(y_hi_l)

	var c_lo := _ao_col(0.68, ao_scale)
	var c_hi := _ao_col(0.88, ao_scale)
	var c_dn := _ao_col(0.52, ao_scale)

	var sides: Array = [
		{"n": Vector3.BACK,  "u_ax": Vector3.RIGHT},
		{"n": Vector3.FORWARD, "u_ax": Vector3.LEFT},
		{"n": Vector3.RIGHT, "u_ax": Vector3.FORWARD},
		{"n": Vector3.LEFT,  "u_ax": Vector3.BACK},
	]

	for s_info in sides:
		var n_out: Vector3 = s_info["n"]
		var u_ax: Vector3 = s_info["u_ax"]
		var n_in: Vector3 = -n_out
		var n_out_s: Vector3 = Vector3(n_out.x, 0.08, n_out.z).normalized()
		var n_in_s: Vector3 = -n_out_s

		var o_bl: Vector3 = -u_ax * u_lo + n_out * h_lo + Vector3(0.0, y_lo, 0.0)
		var o_br: Vector3 =  u_ax * u_lo + n_out * h_lo + Vector3(0.0, y_lo, 0.0)
		var o_tr: Vector3 =  u_ax * u_hi + n_out * h_hi + Vector3(0.0, y_hi, 0.0)
		var o_tl: Vector3 = -u_ax * u_hi + n_out * h_hi + Vector3(0.0, y_hi, 0.0)

		var i_bl: Vector3 = o_bl - n_out * WALL_T
		var i_br: Vector3 = o_br - n_out * WALL_T
		var i_tr: Vector3 = o_tr - n_out * WALL_T
		var i_tl: Vector3 = o_tl - n_out * WALL_T

		b.quad(key, o_bl, o_br, o_tr, o_tl, n_out, c_lo, c_hi)
		b.quad(key, i_br, i_bl, i_tl, i_tr, n_in, c_lo, c_hi)
		b.quad(key, o_tl, o_tr, i_tr, i_tl, Vector3.UP, c_hi, c_hi)
		b.quad(key, o_br, o_bl, i_bl, i_br, Vector3.DOWN, c_dn, c_dn)
