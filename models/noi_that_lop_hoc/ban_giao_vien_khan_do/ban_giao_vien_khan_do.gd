@tool
extends "res://hd2d/core/gen.gd"
## Bàn Giáo Viên Phủ Khăn Nhung Đỏ Thẫm (1 u = 1 m = 32 texels, Bước 2 - mô hình tĩnh).
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt trước hướng +Z (phía học sinh),
## mặt sau hướng -Z (phía giáo viên ngồi). Tương thích 100% gl_compatibility / WebGL2.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

@export var desk_width: float = 1.20:
	set(v):
		desk_width = clampf(v, 0.80, 1.80)
		_queue()
@export var desk_depth: float = 0.64:
	set(v):
		desk_depth = clampf(v, 0.45, 0.90)
		_queue()
@export var desk_height: float = 0.75:
	set(v):
		desk_height = clampf(v, 0.60, 0.90)
		_queue()
@export var show_tabletop_props: bool = true:
	set(v):
		show_tabletop_props = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var pad := 0.06
	var r := Rect2(-desk_width * 0.5 - pad, -desk_depth * 0.5 - pad, desk_width + pad * 2.0, desk_depth + pad * 2.0)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i in 4:
		var c: Vector2 = r.position + r.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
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


func _make_materials() -> Dictionary:
	return {
		"velvet_red": _smat(11, ["#2c0914", "#4f0e1f", "#7a152b", "#a31f38"], {"rough": 0.90, "spec": 0.10, "bump": 0.08}),
		"wood_yellow": _smat(6, ["#734c26", "#956636", "#b68249", "#cfa064"], {"rough": 0.76, "spec": 0.16, "bump": 0.14}),
		"steel_grey": _smat(11, ["#8a909a", "#aeb4be", "#cfd5de", "#eceff4"], {"rough": 0.44, "spec": 0.42, "bump": 0.05}),
		"rubber_black": _smat(11, ["#121318", "#20222a", "#30343e", "#444854"], {"rough": 0.80, "spec": 0.12, "bump": 0.04}),
		"iron_bolt": _smat(11, ["#181920", "#292b34", "#3d404c", "#585c6a"], {"rough": 0.42, "spec": 0.65, "bump": 0.06}),
		"paper_white": _smat(11, ["#b4bac2", "#d2d7df", "#eaedf2", "#f9fafc"], {"rough": 0.88, "spec": 0.10, "bump": 0.04}),
		"book_blue": _smat(11, ["#142c54", "#1f427a", "#2e5da3", "#4278c4"], {"rough": 0.72, "spec": 0.18, "bump": 0.04}),
		"book_spine": _smat(11, ["#262c38", "#3d4555", "#566074", "#748096"], {"rough": 0.82, "spec": 0.14, "bump": 0.05}),
		"wicker_light": _smat(4, ["#846238", "#a8804a", "#c8a066", "#e4c48a"], {"rough": 0.84, "spec": 0.14, "bump": 0.42}),
		"wicker_dark": _smat(4, ["#5a3f21", "#78552d", "#966e3e", "#b28852"], {"rough": 0.90, "spec": 0.10, "bump": 0.46}),
		"cloth_navy": _smat(11, ["#070b16", "#0d1428", "#15203d", "#202f59"], {"rough": 0.92, "spec": 0.08, "bump": 0.10}),
		"chalk_white": _smat(11, ["#b8bcc4", "#d6d9e0", "#eceef2", "#fafbfc"], {"rough": 0.95, "spec": 0.05, "bump": 0.05}),
		"chalk_yellow": _smat(11, ["#a88424", "#cca434", "#ecc448", "#fae078"], {"rough": 0.95, "spec": 0.05, "bump": 0.05}),
		"chalk_blue": _smat(11, ["#2a688a", "#3c88b0", "#5aaad0", "#88ccf0"], {"rough": 0.95, "spec": 0.05, "bump": 0.05}),
		"chalk_pink": _smat(11, ["#8c2a2c", "#b83e3c", "#df5c54", "#f48678"], {"rough": 0.95, "spec": 0.05, "bump": 0.05}),
		"pen_dark": _smat(11, ["#162238", "#223658", "#325080", "#4a6fa6"], {"rough": 0.35, "spec": 0.55, "bump": 0.04}),
	}


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _make_materials()
	b.mats = mats

	_build_frame_and_aprons(b)
	_build_crimson_tablecloth(b)
	if show_tabletop_props:
		_build_tabletop_props(b)

	root.add_child(b.commit("BanGiaoVienKhanDoMesh"))


# =============================================================================
# 1. Khung sắt hộp sơn xám trắng, nút cao su đen, thanh giằng có đinh vít & yếm gỗ vàng
# =============================================================================
func _build_frame_and_aprons(b: Builder) -> void:
	var hw: float = desk_width * 0.5
	var hd: float = desk_depth * 0.5
	var leg_w: float = 0.030
	var foot_h: float = 0.022
	var top_thick: float = 0.025
	var top_bot_y: float = desk_height - top_thick

	# Chân sắt lùi nhẹ 1.5 cm vào trong mép mặt bàn
	var rim_inset: float = 0.015
	var lx: float = hw - rim_inset - leg_w * 0.5
	var lz: float = hd - rim_inset - leg_w * 0.5

	var c_steel_lo := Color(0.84, 0.85, 0.88)
	var c_steel_hi := Color(0.98, 0.98, 0.99)
	var c_rubber_lo := Color(0.75, 0.75, 0.78)
	var c_rubber_hi := Color(0.92, 0.92, 0.95)
	var c_wood_lo := Color(0.68, 0.64, 0.62)
	var c_wood_hi := Color(0.98, 0.96, 0.94)

	# 4 chân sắt vuông + nút cao su đen ở đế chân
	var leg_h: float = top_bot_y - foot_h
	var leg_cy: float = foot_h + leg_h * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var px: float = sx * lx
			var pz: float = sz * lz
			b.box("rubber_black", Transform3D(Basis(), Vector3(px, foot_h * 0.5, pz)),
				Vector3(leg_w + 0.004, foot_h, leg_w + 0.004), c_rubber_lo, c_rubber_hi, true)
			b.box("steel_grey", Transform3D(Basis(), Vector3(px, leg_cy, pz)),
				Vector3(leg_w, leg_h, leg_w), c_steel_lo, c_steel_hi, true)

	# Thanh giằng ngang ở 2 đầu hồi (±X, y = 0.14 u) + đinh vít chính giữa
	var brace_y: float = 0.140
	var brace_w: float = 0.024
	var side_span_z: float = lz * 2.0 - leg_w
	for sx in [-1.0, 1.0]:
		var px: float = sx * lx
		b.box("steel_grey", Transform3D(Basis(), Vector3(px, brace_y, 0.0)),
			Vector3(brace_w, brace_w, side_span_z), c_steel_lo, c_steel_hi, true)
		# Đầu đinh vít giữa thanh giằng đầu hồi (nhô ra ngoài mặt thanh giằng)
		var bolt_dir := Vector3(sx, 0.0, 0.0)
		var bolt_base := Vector3(px + sx * (brace_w * 0.5), brace_y, 0.0)
		var bz_ax: Vector3 = Vector3.UP.cross(bolt_dir).normalized()
		var bolt_basis := Basis(Vector3.UP, bolt_dir, bz_ax)
		b.prism("iron_bolt", Transform3D(bolt_basis, bolt_base), 8, 0.0065, 0.0055, 0.0045,
			Color(0.75, 0.75, 0.80), Color(1.0, 1.0, 1.0), true)

	# Thanh giằng ngang dưới yếm trước (+Z, y = 0.14 u) & khung đỡ dưới mặt bàn (4 cạnh)
	var front_span_x: float = lx * 2.0 - leg_w
	b.box("steel_grey", Transform3D(Basis(), Vector3(0.0, brace_y, lz)),
		Vector3(front_span_x, 0.022, 0.022), c_steel_lo, c_steel_hi, true)

	var rail_h: float = 0.022
	var rail_y: float = top_bot_y - rail_h * 0.5
	for sz in [-1.0, 1.0]:
		b.box("steel_grey", Transform3D(Basis(), Vector3(0.0, rail_y, sz * lz)),
			Vector3(front_span_x, rail_h, 0.022), c_steel_lo, c_steel_hi, true)
	for sx in [-1.0, 1.0]:
		b.box("steel_grey", Transform3D(Basis(), Vector3(sx * lx, rail_y, 0.0)),
			Vector3(0.022, rail_h, side_span_z), c_steel_lo, c_steel_hi, true)

	# Ván yếm gỗ màu vàng nâu ấm ở 2 đầu hồi (±X) và mặt trước (+Z)
	var apron_bot: float = brace_y + brace_w * 0.5
	var apron_top: float = top_bot_y - 0.004
	var apron_h: float = apron_top - apron_bot
	var apron_cy: float = apron_bot + apron_h * 0.5
	var apron_t: float = 0.018

	for sx in [-1.0, 1.0]:
		b.box("wood_yellow", Transform3D(Basis(), Vector3(sx * (lx - 0.002), apron_cy, 0.0)),
			Vector3(apron_t, apron_h, side_span_z), c_wood_lo, c_wood_hi, true)

	b.box("wood_yellow", Transform3D(Basis(), Vector3(0.0, apron_cy, lz - 0.002)),
		Vector3(front_span_x, apron_h, apron_t), c_wood_lo, c_wood_hi, true)

	# Ngăn bàn dưới mặt bàn (mở về phía -Z cho giáo viên dùng, đáy ở y = 0.56 u)
	var cubby_y: float = 0.560
	var cubby_t: float = 0.018
	var cubby_w: float = front_span_x - apron_t * 0.5
	var cubby_z0: float = -lz + 0.014
	var cubby_z1: float = lz - apron_t * 0.5 - 0.002
	var cubby_d: float = cubby_z1 - cubby_z0
	var cubby_cz: float = (cubby_z0 + cubby_z1) * 0.5
	b.box("wood_yellow", Transform3D(Basis(), Vector3(0.0, cubby_y + cubby_t * 0.5, cubby_cz)),
		Vector3(cubby_w, cubby_t, cubby_d), c_wood_lo, c_wood_hi, true)

	# Thanh nẹp thép mảnh đỡ đáy ngăn bàn ở 2 bên hông (±X)
	for sx in [-1.0, 1.0]:
		b.box("steel_grey", Transform3D(Basis(), Vector3(sx * (lx - 0.014), cubby_y - 0.008, cubby_cz)),
			Vector3(0.014, 0.016, cubby_d - 0.02), c_steel_lo, c_steel_hi, true)

	# Vách ngăn chia đôi nhẹ bên trong ngăn bàn (giúp gầm bàn có chiều sâu thực tế)
	var div_h: float = (top_bot_y - rail_h) - (cubby_y + cubby_t)
	if div_h > 0.02:
		b.box("wood_yellow", Transform3D(Basis(), Vector3(0.0, cubby_y + cubby_t + div_h * 0.5, cubby_cz)),
			Vector3(0.016, div_h, cubby_d - 0.01), c_wood_lo, c_wood_hi, true)

	# Mặt bàn gỗ cốt dày 0.025 u (lùi nhẹ 5 mm so với chu vi phủ khăn bo tròn để góc gỗ không lòi qua mép khăn, bottom = true)
	b.box("wood_yellow", Transform3D(Basis(), Vector3(0.0, desk_height - top_thick * 0.5, 0.0)),
		Vector3(desk_width - 0.010, top_thick, desk_depth - 0.010), c_wood_lo, c_wood_hi, true)


# =============================================================================
# 2. Khăn trải bàn nhung đỏ thẫm: mặt trên có nếp gấp, bo cạnh, 4 mặt rủ + 4 góc chữ V
# =============================================================================
func _cloth_top_y(x: float, z: float, hw: float, hd: float) -> float:
	var y: float = desk_height + 0.0022
	# Nếp gấp ủi nhẹ chạy dọc giữa mặt bàn (như cls_f0335.jpg)
	var d_crease: float = absf(z - 0.018)
	if d_crease < 0.030:
		var t: float = 1.0 - d_crease / 0.030
		y += 0.0022 * t * t
	# Gợn nhẹ tự nhiên theo chiều ngang
	var edge_mask: float = clampf((1.0 - absf(x) / hw) * 2.5, 0.0, 1.0) * clampf((1.0 - absf(z) / hd) * 2.5, 0.0, 1.0)
	y += 0.0008 * sin(x * 7.5 + z * 3.0) * edge_mask
	return y


func _cloth_perim_point(s_norm: float, hw: float, hd: float, r_c: float) -> Dictionary:
	# s_norm in [0, 1) đi theo chu vi chiều kim đồng hồ nhìn từ trên xuống (+Y):
	# Bắt đầu góc (+X, -Z) -> cạnh +X -> góc (+X, +Z) -> cạnh +Z -> góc (-X, +Z) -> cạnh -X -> góc (-X, -Z) -> cạnh -Z
	var sx_len: float = maxf(0.05, 2.0 * (hw - r_c))
	var sz_len: float = maxf(0.05, 2.0 * (hd - r_c))
	var arc_len: float = 0.5 * PI * r_c
	var total_len: float = 2.0 * sx_len + 2.0 * sz_len + 4.0 * arc_len
	var d: float = fmod(s_norm, 1.0) * total_len
	if d < 0.0:
		d += total_len

	# Mỗi góc trải ảnh hưởng thêm +/-0.072 u sang 2 cạnh bên để tạo nếp gấp chữ V rộng tự nhiên
	var corner_blend_dist: float = 0.072

	var p := Vector2.ZERO
	var n := Vector2.ZERO
	var corner_u: float = -1.0 # trong [0, 1] nếu thuộc vùng góc V-fold
	var side_id: int = 0
	var side_t: float = 0.0

	# Các đoạn theo thứ tự:
	# 0: cạnh +X (z từ -hd+r_c -> +hd-r_c)
	# 1: góc (+X, +Z)
	# 2: cạnh +Z (x từ +hw-r_c -> -hw+r_c)
	# 3: góc (-X, +Z)
	# 4: cạnh -X (z từ +hd-r_c -> -hd+r_c)
	# 5: góc (-X, -Z)
	# 6: cạnh -Z (x từ -hw+r_c -> +hw-r_c)
	# 7: góc (+X, -Z)
	var segs: Array[float] = [sz_len, arc_len, sx_len, arc_len, sz_len, arc_len, sx_len, arc_len]
	var acc: float = 0.0
	for k in 8:
		var L: float = segs[k]
		if d <= acc + L or k == 7:
			var loc: float = clampf((d - acc) / maxf(L, 1e-5), 0.0, 1.0)
			match k:
				0:
					p = Vector2(hw, -(hd - r_c) + loc * sz_len)
					n = Vector2(1.0, 0.0)
					side_id = 0
					side_t = loc
				1:
					var ang: float = loc * 0.5 * PI
					p = Vector2(hw - r_c, hd - r_c) + Vector2(cos(ang), sin(ang)) * r_c
					n = Vector2(cos(ang), sin(ang))
					side_id = 4
					corner_u = loc
				2:
					p = Vector2((hw - r_c) - loc * sx_len, hd)
					n = Vector2(0.0, 1.0)
					side_id = 1
					side_t = loc
				3:
					var ang: float = 0.5 * PI + loc * 0.5 * PI
					p = Vector2(-(hw - r_c), hd - r_c) + Vector2(cos(ang), sin(ang)) * r_c
					n = Vector2(cos(ang), sin(ang))
					side_id = 5
					corner_u = loc
				4:
					p = Vector2(-hw, (hd - r_c) - loc * sz_len)
					n = Vector2(-1.0, 0.0)
					side_id = 2
					side_t = loc
				5:
					var ang: float = PI + loc * 0.5 * PI
					p = Vector2(-(hw - r_c), -(hd - r_c)) + Vector2(cos(ang), sin(ang)) * r_c
					n = Vector2(cos(ang), sin(ang))
					side_id = 6
					corner_u = loc
				6:
					p = Vector2(-(hw - r_c) + loc * sx_len, -hd)
					n = Vector2(0.0, -1.0)
					side_id = 3
					side_t = loc
				7:
					var ang: float = 1.5 * PI + loc * 0.5 * PI
					p = Vector2(hw - r_c, -(hd - r_c)) + Vector2(cos(ang), sin(ang)) * r_c
					n = Vector2(cos(ang), sin(ang))
					side_id = 7
					corner_u = loc
			break
		acc += L

	# Khoảng cách tới tâm 4 góc theo chu vi d
	var c_centers: Array[float] = [
		sz_len + 0.5 * arc_len,
		sz_len + arc_len + sx_len + 0.5 * arc_len,
		2.0 * sz_len + 2.0 * arc_len + sx_len + 0.5 * arc_len,
		total_len - 0.5 * arc_len,
	]
	var min_cd: float = 1e9
	var c_signed: float = 0.0
	for cc in c_centers:
		var diff: float = d - cc
		if diff > total_len * 0.5:
			diff -= total_len
		elif diff < -total_len * 0.5:
			diff += total_len
		if absf(diff) < min_cd:
			min_cd = absf(diff)
			c_signed = diff

	var c_half_span: float = 0.5 * arc_len + corner_blend_dist
	if min_cd < c_half_span:
		corner_u = 0.5 + 0.5 * (c_signed / c_half_span)
	else:
		corner_u = -1.0

	return {
		"p": p,
		"n": n.normalized(),
		"corner_u": corner_u,
		"side_id": side_id,
		"side_t": side_t,
		"d": d,
		"total_len": total_len,
	}


func _sample_cloth_skirt(info: Dictionary, v: float, hw: float, hd: float) -> Dictionary:
	# v in [0.0, 1.0]:
	#   0.00 -> mép trên mặt bàn (desk_height + 0.0022)
	#   0.05 -> bo cong mép bàn (desk_height - 0.006)
	#   0.11 -> mép dưới ván mặt bàn (desk_height - 0.022)
	#   1.00 -> gấu khăn buông rủ (y = 0.425..0.445 cạnh thẳng; 0.365..0.375 ở 4 góc)
	var base_p: Vector2 = info["p"]
	var out_n: Vector2 = info["n"]
	var corner_u: float = info["corner_u"]
	var d: float = info["d"]
	var total_len: float = info["total_len"]

	var top_y: float = _cloth_top_y(base_p.x, base_p.y, hw, hd)
	var bevel_mid_y: float = desk_height - 0.006
	var bevel_end_y: float = desk_height - 0.022
	var side_hem_y: float = 0.432

	# Hệ số rủ tự do sau khi qua mép gỗ mặt bàn
	var drape_v: float = clampf((v - 0.11) / 0.89, 0.0, 1.0)
	var drape_ease: float = drape_v * drape_v * (3.0 - 2.0 * drape_v)

	# Độ loe nhẹ ra ngoài 2.2° dọc váy khăn
	var flare_out: float = 0.0
	var y_val: float = top_y
	if v <= 0.05:
		var t: float = v / 0.05
		flare_out = 0.005 * sin(t * 0.5 * PI)
		y_val = lerpf(top_y, bevel_mid_y, t)
	elif v <= 0.11:
		var t: float = (v - 0.05) / 0.06
		flare_out = lerpf(0.005, 0.0085, t)
		y_val = lerpf(bevel_mid_y, bevel_end_y, t)
	else:
		flare_out = 0.0085 + 0.0135 * drape_v
		y_val = lerpf(bevel_end_y, side_hem_y, drape_v)

	# Gợn sóng dọc rất nhẹ và phi tuần hoàn trên 4 cạnh thẳng (tập trung độ rủ ở 4 góc như IMG_5215.jpg)
	var corner_mask: float = 1.0
	if corner_u >= 0.0:
		corner_mask = clampf(1.0 - sin(clampf(corner_u, 0.0, 1.0) * PI), 0.0, 1.0)
	var u_perim: float = d / maxf(total_len, 1e-4)
	var wave_a: float = sin(u_perim * TAU * 5.3 + 0.7) * 0.65 + cos(u_perim * TAU * 11.7 + 1.9) * 0.35
	var side_wave: float = wave_a * 0.0042 * drape_ease * corner_mask
	var side_hem_wave: float = (sin(u_perim * TAU * 4.7 + 1.1) * 0.7 + cos(u_perim * TAU * 9.3) * 0.3) * 0.0045 * pow(drape_v, 1.4) * corner_mask

	# Nếp gấp xếp ly chữ V tại 4 góc bàn: sống mũi nhô ra + 2 rãnh gấp lõm + góc rủ dài hơn ~6.8 cm
	var corner_bulge: float = 0.0
	var corner_droop: float = 0.0
	var ao_fold: float = 0.0 # âm = tối trong rãnh, dương = sáng nhẹ trên sống nếp gấp
	if corner_u >= 0.0:
		var u: float = clampf(corner_u, 0.0, 1.0)
		var crest_shape: float = sin(PI * u)
		var valley_shape: float = pow(sin(2.0 * PI * u), 2.0)
		# Mũi góc nhô ~0.032 u, hai rãnh bên lõm ~-0.011 u
		var profile: float = 0.032 * crest_shape - 0.034 * valley_shape
		corner_bulge = profile * pow(drape_v, 0.85)
		# Góc khăn buông dài xuống y ~ 0.364 u (lượn chữ V nhọn tự nhiên)
		corner_droop = 0.068 * pow(crest_shape, 1.30) * pow(drape_v, 1.15)
		ao_fold = (0.09 * crest_shape - 0.36 * valley_shape) * drape_ease

	y_val += side_hem_wave - corner_droop

	# AO tổng theo chiều dọc (mềm dịu ở trên, tối ấm ở gấu) + bóng rãnh sóng nhẹ
	var wave_ao: float = wave_a * 0.04 * drape_ease * corner_mask
	var vert_ao: float = lerpf(1.00, 0.82, drape_v)
	var c_val: float = clampf(vert_ao + ao_fold + wave_ao, 0.42, 1.02)
	var col_out := Color(c_val, c_val * 0.96, c_val * 0.99)
	var col_in := Color(c_val * 0.56, c_val * 0.50, c_val * 0.58)

	var total_out: float = flare_out + side_wave + corner_bulge
	var p_xz: Vector2 = base_p + out_n * total_out
	var pos_out := Vector3(p_xz.x, y_val, p_xz.y)

	return {
		"pos": pos_out,
		"out_n": out_n,
		"col_out": col_out,
		"col_in": col_in,
	}


func _build_crimson_tablecloth(b: Builder) -> void:
	var hw: float = desk_width * 0.5
	var hd: float = desk_depth * 0.5
	var r_c: float = 0.012

	# A. Tấm mặt bàn trên (lưới 24 x 14 trong lõi [-hw+r_c, +hw-r_c] x [-hd+r_c, +hd-r_c])
	var nx: int = 24
	var nz: int = 14
	var in_hw: float = hw - r_c
	var in_hd: float = hd - r_c

	var top_pts: Array = []
	var top_cols: Array = []
	for j in range(nz + 1):
		var row_pts: Array = []
		var row_cols: Array = []
		var tz: float = float(j) / float(nz)
		var pz: float = lerpf(-in_hd, in_hd, tz)
		for i in range(nx + 1):
			var tx: float = float(i) / float(nx)
			var px: float = lerpf(-in_hw, in_hw, tx)
			var py: float = _cloth_top_y(px, pz, hw, hd)
			row_pts.append(Vector3(px, py, pz))
			# Sáng nhẹ vùng giữa mặt bàn, đậm ấm kiểu nhung đỏ thẫm
			var edge_ao: float = lerpf(0.86, 0.92, clampf(minf(minf(tx, 1.0 - tx), minf(tz, 1.0 - tz)) * 4.0, 0.0, 1.0))
			row_cols.append(Color(edge_ao, edge_ao * 0.96, edge_ao * 0.98))
		top_pts.append(row_pts)
		top_cols.append(row_cols)

	for j in range(nz):
		for i in range(nx):
			var p00: Vector3 = top_pts[j][i]
			var p10: Vector3 = top_pts[j][i + 1]
			var p11: Vector3 = top_pts[j + 1][i + 1]
			var p01: Vector3 = top_pts[j + 1][i]
			var c00: Color = top_cols[j][i]
			var c10: Color = top_cols[j][i + 1]
			var c11: Color = top_cols[j + 1][i + 1]
			var c01: Color = top_cols[j + 1][i]
			b.tri("velvet_red", [p00, p10, p11], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [c00, c10, c11])
			b.tri("velvet_red", [p00, p11, p01], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [c00, c11, c01])

	# B. Vòng chu vi khép kín cho váy khăn + 4 góc chữ V
	var perim_samples: Array = []
	var s_vals: Array[float] = []
	# Tạo phân bố mẫu mịn 160 điểm quanh chu vi để bo góc & nếp chữ V mượt
	var base_count: int = 160
	for k in base_count:
		var s: float = float(k) / float(base_count)
		s_vals.append(s)
		perim_samples.append(_cloth_perim_point(s, hw, hd, r_c))

	var n_p: int = perim_samples.size()
	var v_steps: Array[float] = [0.0, 0.05, 0.11, 0.25, 0.43, 0.62, 0.81, 1.0]
	var n_v: int = v_steps.size()

	# Nối viền ngoài của lưới top_pts vào vòng v=0 của chu vi (khít 100% không hở mép)
	for k in n_p:
		var kn: int = (k + 1) % n_p
		var p_a: Vector2 = perim_samples[k]["p"]
		var p_b: Vector2 = perim_samples[kn]["p"]
		var va := Vector3(p_a.x, _cloth_top_y(p_a.x, p_a.y, hw, hd), p_a.y)
		var vb := Vector3(p_b.x, _cloth_top_y(p_b.x, p_b.y, hw, hd), p_b.y)
		var ix_a: int = clampi(int(round((clampf(p_a.x, -in_hw, in_hw) + in_hw) / (2.0 * in_hw) * nx)), 0, nx)
		var iz_a: int = clampi(int(round((clampf(p_a.y, -in_hd, in_hd) + in_hd) / (2.0 * in_hd) * nz)), 0, nz)
		var ix_b: int = clampi(int(round((clampf(p_b.x, -in_hw, in_hw) + in_hw) / (2.0 * in_hw) * nx)), 0, nx)
		var iz_b: int = clampi(int(round((clampf(p_b.y, -in_hd, in_hd) + in_hd) / (2.0 * in_hd) * nz)), 0, nz)
		var ia: Vector3 = top_pts[iz_a][ix_a]
		var ib: Vector3 = top_pts[iz_b][ix_b]
		var na: Vector2 = perim_samples[k]["n"]
		var nb: Vector2 = perim_samples[kn]["n"]
		var n_va := Vector3(na.x * 0.18, 0.98, na.y * 0.18).normalized()
		var n_vb := Vector3(nb.x * 0.18, 0.98, nb.y * 0.18).normalized()
		var c_edge := Color(0.86, 0.83, 0.85)
		if ia.distance_squared_to(ib) < 1e-8:
			b.tri("velvet_red", [ia, va, vb], [Vector3.UP, n_va, n_vb], Builder.NO_UV, [c_edge, c_edge, c_edge])
		else:
			b.tri("velvet_red", [ia, va, vb], [Vector3.UP, n_va, n_vb], Builder.NO_UV, [c_edge, c_edge, c_edge])
			b.tri("velvet_red", [ia, vb, ib], [Vector3.UP, n_vb, Vector3.UP], Builder.NO_UV, [c_edge, c_edge, c_edge])

	# Sinh lưới đỉnh ngoài (out_grid) & trong (in_grid) + pháp tuyến mượt
	var out_pos: Array = []
	var out_col: Array = []
	var in_pos: Array = []
	var in_col: Array = []
	var cloth_thick: float = 0.0045

	for r in n_v:
		var row_op: Array = []
		var row_oc: Array = []
		var row_ip: Array = []
		var row_ic: Array = []
		var v: float = v_steps[r]
		for k in n_p:
			var sp: Dictionary = _sample_cloth_skirt(perim_samples[k], v, hw, hd)
			var p_o: Vector3 = sp["pos"]
			var on: Vector2 = sp["out_n"]
			var inset_factor: float = 0.0 if r == 0 else cloth_thick
			var p_i := Vector3(p_o.x - on.x * inset_factor, p_o.y, p_o.z - on.y * inset_factor)
			row_op.append(p_o)
			row_oc.append(sp["col_out"])
			row_ip.append(p_i)
			row_ic.append(sp["col_in"])
		out_pos.append(row_op)
		out_col.append(row_oc)
		in_pos.append(row_ip)
		in_col.append(row_ic)

	# Tính pháp tuyến mượt cho từng đỉnh mặt ngoài
	var out_nrm: Array = []
	for r in n_v:
		var row_n: Array = []
		var r_prev: int = maxi(0, r - 1)
		var r_next: int = mini(n_v - 1, r + 1)
		for k in n_p:
			var k_prev: int = (k - 1 + n_p) % n_p
			var k_next: int = (k + 1) % n_p
			var dp_u: Vector3 = out_pos[r][k_next] - out_pos[r][k_prev]
			var dp_v: Vector3 = out_pos[r_next][k] - out_pos[r_prev][k]
			var n_calc: Vector3 = dp_v.cross(dp_u)
			if n_calc.length_squared() < 1e-10:
				var ref_on: Vector2 = perim_samples[k]["n"]
				n_calc = Vector3(ref_on.x, 0.2 if r == 0 else 0.0, ref_on.y)
			var ref2: Vector2 = perim_samples[k]["n"]
			if n_calc.dot(Vector3(ref2.x, 0.0, ref2.y)) < 0.0:
				n_calc = -n_calc
			row_n.append(n_calc.normalized())
		out_nrm.append(row_n)

	# Xuất tam giác mặt ngoài (mượt) và mặt trong (từ r=2 xuống gấu, lùi vào 4.5 mm)
	for r in range(n_v - 1):
		for k in n_p:
			var kn: int = (k + 1) % n_p
			var p00: Vector3 = out_pos[r][k]
			var p10: Vector3 = out_pos[r][kn]
			var p11: Vector3 = out_pos[r + 1][kn]
			var p01: Vector3 = out_pos[r + 1][k]
			var n00: Vector3 = out_nrm[r][k]
			var n10: Vector3 = out_nrm[r][kn]
			var n11: Vector3 = out_nrm[r + 1][kn]
			var n01: Vector3 = out_nrm[r + 1][k]
			var c00: Color = out_col[r][k]
			var c10: Color = out_col[r][kn]
			var c11: Color = out_col[r + 1][kn]
			var c01: Color = out_col[r + 1][k]

			b.tri("velvet_red", [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c00, c10, c11])
			b.tri("velvet_red", [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c00, c11, c01])

			if r >= 2:
				var ip00: Vector3 = in_pos[r][k]
				var ip10: Vector3 = in_pos[r][kn]
				var ip11: Vector3 = in_pos[r + 1][kn]
				var ip01: Vector3 = in_pos[r + 1][k]
				var in00: Vector3 = -n00
				var in10: Vector3 = -n10
				var in11: Vector3 = -n11
				var in01: Vector3 = -n01
				var ic00: Color = in_col[r][k]
				var ic10: Color = in_col[r][kn]
				var ic11: Color = in_col[r + 1][kn]
				var ic01: Color = in_col[r + 1][k]
				b.tri("velvet_red", [ip00, ip11, ip10], [in00, in11, in10], Builder.NO_UV, [ic00, ic11, ic10])
				b.tri("velvet_red", [ip00, ip01, ip11], [in00, in01, in11], Builder.NO_UV, [ic00, ic01, ic11])

	# Đóng gấu đáy khăn nối mép ngoài <-> mép trong (nhìn từ dưới lên không bao giờ hở)
	var last_r: int = n_v - 1
	for k in n_p:
		var kn: int = (k + 1) % n_p
		var op_a: Vector3 = out_pos[last_r][k]
		var op_b: Vector3 = out_pos[last_r][kn]
		var ip_b: Vector3 = in_pos[last_r][kn]
		var ip_a: Vector3 = in_pos[last_r][k]
		var hc := Color(0.55, 0.48, 0.56)
		b.quad("velvet_red", op_a, op_b, ip_b, ip_a, Vector3.DOWN, hc, hc)

	# Đóng mặt dưới phần khăn nhô qua mép bàn ở r=2 (y = desk_height - 0.022)
	for k in n_p:
		var kn: int = (k + 1) % n_p
		var op_a: Vector3 = out_pos[2][k]
		var op_b: Vector3 = out_pos[2][kn]
		var ip_b: Vector3 = in_pos[2][kn]
		var ip_a: Vector3 = in_pos[2][k]
		var hc := Color(0.55, 0.48, 0.56)
		b.quad("velvet_red", op_a, op_b, ip_b, ip_a, Vector3.DOWN, hc, hc)


# =============================================================================
# 3. Đạo cụ nhỏ tĩnh trên mặt bàn (bám sát IMG_5215.jpg & cls_f0335.jpg)
# =============================================================================
func _build_tabletop_props(b: Builder) -> void:
	var surface_y: float = desk_height + 0.0024
	var hw: float = desk_width * 0.5
	var hd: float = desk_depth * 0.5

	# Tỉ lệ vị trí theo kích thước bàn (chuẩn 1.20 x 0.64)
	_build_logbook(b, Vector3(-hw * 0.56, surface_y, hd * 0.14), deg_to_rad(-5.0))
	_build_wicker_basket(b, Vector3(hw * 0.10, surface_y, hd * 0.28))
	_build_cloth_and_paper(b, Vector3(hw * 0.68, surface_y, hd * 0.55), Vector3(hw * 0.64, surface_y, hd * 0.08))


func _build_logbook(b: Builder, origin_p: Vector3, yaw: float) -> void:
	var rot := Basis(Vector3.UP, yaw)
	var xf := Transform3D(rot, origin_p)
	var bw: float = 0.24
	var bd: float = 0.30
	var bh: float = 0.013

	var c_paper_lo := Color(0.84, 0.84, 0.86)
	var c_paper_hi := Color(0.99, 0.99, 1.00)
	var c_blue := Color(0.95, 0.97, 1.00)

	# Bìa dưới mở hơi thò mép bên trái (-X) giống sổ mở phẳng trong IMG_5215.jpg
	b.box("paper_white", xf * Transform3D(Basis(), Vector3(-0.022, 0.002, 0.0)),
		Vector3(bw + 0.044, 0.004, bd), c_paper_lo, c_paper_hi, true)

	# Khối trang giấy chính + bìa trắng phía trên
	b.box("paper_white", xf * Transform3D(Basis(), Vector3(0.0, bh * 0.5 + 0.003, 0.0)),
		Vector3(bw, bh, bd), c_paper_lo, c_paper_hi, true)

	# Gáy sổ sẫm nằm tách biệt ở mép trái (-X), hoàn toàn không giao mặt trên của paper_white
	b.box("book_spine", xf * Transform3D(Basis(), Vector3(-bw * 0.5 - 0.005, bh * 0.5 + 0.003, 0.0)),
		Vector3(0.010, bh + 0.001, bd + 0.001), Color(0.82, 0.84, 0.88), Color(0.98, 0.98, 1.0), true)

	# Khung viền chữ nhật kép xanh mực đậm & các dòng tiêu đề/bảng mảnh trên bìa (nâng +0.0014 u tránh z-fighting)
	var top_y: float = bh + 0.0042
	var frame_w: float = bw - 0.042
	var frame_d: float = bd - 0.038
	var fx: float = 0.004
	var bar_t: float = 0.0010
	var line_w: float = 0.0038

	for pad_i in [0.0, 0.009]:
		var fw: float = frame_w - pad_i * 2.0
		var fd: float = frame_d - pad_i * 2.0
		var lw: float = line_w if pad_i == 0.0 else 0.0022
		b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, -fd * 0.5)),
			Vector3(fw, bar_t, lw), c_blue, c_blue, false)
		b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, fd * 0.5)),
			Vector3(fw, bar_t, lw), c_blue, c_blue, false)
		b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx - fw * 0.5, top_y, 0.0)),
			Vector3(lw, bar_t, fd), c_blue, c_blue, false)
		b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx + fw * 0.5, top_y, 0.0)),
			Vector3(lw, bar_t, fd), c_blue, c_blue, false)

	# Các dòng tiêu đề & chữ mảnh xanh trên bìa sổ đầu bài (giống cls_f0335.jpg)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, -0.076)),
		Vector3(frame_w * 0.56, bar_t, 0.0040), c_blue, c_blue, false)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, -0.056)),
		Vector3(frame_w * 0.42, bar_t, 0.0032), c_blue, c_blue, false)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, -0.012)),
		Vector3(frame_w * 0.68, bar_t, 0.0075), c_blue, c_blue, false)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, 0.044)),
		Vector3(frame_w * 0.58, bar_t, 0.0035), c_blue, c_blue, false)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, 0.068)),
		Vector3(frame_w * 0.48, bar_t, 0.0032), c_blue, c_blue, false)
	b.box("book_blue", xf * Transform3D(Basis(), Vector3(fx, top_y, 0.092)),
		Vector3(frame_w * 0.40, bar_t, 0.0030), c_blue, c_blue, false)


func _build_wicker_basket(b: Builder, origin_p: Vector3) -> void:
	var r_bot: float = 0.054
	var r_top: float = 0.085
	var h: float = 0.055
	var sides: int = 16
	var xf := Transform3D(Basis(), origin_p)

	# Đáy rổ phẳng
	b.prism("wicker_light", xf, sides, r_bot, r_bot + 0.003, 0.008,
		Color(0.75, 0.72, 0.70), Color(0.95, 0.92, 0.88), true)

	# Thành rổ đan bên trong (tông mây sẫm hơn để tạo chiều sâu mắt đan)
	var wall_h: float = h - 0.012
	if wall_h <= 0.0:
		return
	for i in sides:
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var am: float = 0.5 * (a0 + a1)
		var p0 := origin_p + Vector3(cos(a0) * (r_bot - 0.001), 0.007, sin(a0) * (r_bot - 0.001))
		var p1 := origin_p + Vector3(cos(a1) * (r_bot - 0.001), 0.007, sin(a1) * (r_bot - 0.001))
		var p2 := origin_p + Vector3(cos(a1) * (r_top - 0.004), h - 0.005, sin(a1) * (r_top - 0.004))
		var p3 := origin_p + Vector3(cos(a0) * (r_top - 0.004), h - 0.005, sin(a0) * (r_top - 0.004))
		var n_out := Vector3(cos(am), -0.35, sin(am)).normalized()
		var n_in := -n_out
		b.quad("wicker_dark", p0, p1, p2, p3, n_out, Color(0.74, 0.70, 0.68), Color(0.94, 0.90, 0.86))
		b.quad("wicker_dark", p0, p3, p2, p1, n_in, Color(0.58, 0.54, 0.50), Color(0.86, 0.82, 0.78))

	# 16 nan mây dọc nhô ra ngoài + 2 vành đai ngang + vành miệng rổ cuộn tròn màu sáng
	for i in sides:
		var a: float = TAU * float(i) / float(sides)
		var dir_xz := Vector3(cos(a), 0.0, sin(a))
		var tan_xz := Vector3(-sin(a), 0.0, cos(a))
		var p_lo: Vector3 = origin_p + dir_xz * (r_bot + 0.002) + Vector3(0.0, 0.008, 0.0)
		var p_hi: Vector3 = origin_p + dir_xz * (r_top - 0.001) + Vector3(0.0, h - 0.006, 0.0)
		var d_rib: Vector3 = p_hi - p_lo
		var rib_len: float = d_rib.length()
		var up_rib: Vector3 = d_rib / maxf(rib_len, 1e-4)
		var out_rib: Vector3 = tan_xz.cross(up_rib).normalized()
		var rib_xf := Transform3D(Basis(tan_xz, up_rib, out_rib), (p_lo + p_hi) * 0.5)
		b.box("wicker_light", rib_xf, Vector3(0.0065, rib_len, 0.0055),
			Color(0.86, 0.82, 0.78), Color(1.0, 0.98, 0.94), true)

	# 2 đai đan ngang + vành miệng rổ
	for ring_info in [
		[0.020, r_bot + 0.009, 0.0055],
		[0.036, lerpf(r_bot, r_top, 0.58) + 0.002, 0.0055],
		[h - 0.004, r_top, 0.0095],
	]:
		var ry: float = ring_info[0]
		var rr: float = ring_info[1]
		var rh: float = ring_info[2]
		for i in sides:
			var a0: float = TAU * float(i) / float(sides)
			var a1: float = TAU * float(i + 1) / float(sides)
			var pa := origin_p + Vector3(cos(a0) * rr, ry, sin(a0) * rr)
			var pb := origin_p + Vector3(cos(a1) * rr, ry, sin(a1) * rr)
			var seg: Vector3 = pb - pa
			var seg_len: float = seg.length()
			var x_ax: Vector3 = seg / maxf(seg_len, 1e-4)
			var z_ax: Vector3 = x_ax.cross(Vector3.UP).normalized()
			var rxf := Transform3D(Basis(x_ax, Vector3.UP, z_ax), (pa + pb) * 0.5)
			b.box("wicker_light", rxf, Vector3(seg_len + 0.0035, rh, 0.0075),
				Color(0.86, 0.84, 0.82), Color(1.0, 0.98, 0.96), true)

	# Phấn trắng, phấn màu (vàng, xanh, hồng cam) & bút đặt trong lòng rổ
	var chalks: Array = [
		["chalk_white", Vector3(-0.018, 0.015, -0.010), Vector3(0.10, 0.45, 0.06), 0.066],
		["chalk_white", Vector3(0.006, 0.016, 0.014), Vector3(-0.08, 1.15, 0.10), 0.062],
		["chalk_white", Vector3(0.018, 0.021, -0.005), Vector3(0.18, -0.55, -0.05), 0.056],
		["chalk_yellow", Vector3(-0.008, 0.022, 0.004), Vector3(-0.16, 2.10, 0.08), 0.054],
		["chalk_blue", Vector3(0.002, 0.015, -0.020), Vector3(0.05, 0.15, -0.06), 0.052],
		["chalk_pink", Vector3(-0.016, 0.018, 0.012), Vector3(-0.12, -0.85, 0.04), 0.052],
	]
	for ch in chalks:
		var ch_key: String = ch[0]
		var ch_pos: Vector3 = origin_p + ch[1]
		var rot_e: Vector3 = ch[2]
		var ch_len: float = ch[3]
		var ch_basis := Basis.from_euler(rot_e) * Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
		b.prism(ch_key, Transform3D(ch_basis, ch_pos), 6, 0.0046, 0.0042, ch_len,
			Color(0.85, 0.85, 0.88), Color(1.0, 1.0, 1.0), true)

	# 1 cây bút lông nghiêng tì lên vành rổ
	var p_start: Vector3 = origin_p + Vector3(-0.032, 0.016, -0.008)
	var p_end: Vector3 = origin_p + Vector3(0.064, h + 0.014, 0.020)
	var p_dir: Vector3 = (p_end - p_start).normalized()
	var px_ax: Vector3 = p_dir.cross(Vector3.UP).normalized()
	var pz_ax: Vector3 = px_ax.cross(p_dir).normalized()
	var pen_xf := Transform3D(Basis(px_ax, p_dir, pz_ax), p_start)
	b.prism("chalk_white", pen_xf, 8, 0.0052, 0.0052, 0.080, Color(0.88, 0.88, 0.90), Color(1.0, 1.0, 1.0), true)
	b.prism("pen_dark", Transform3D(Basis(px_ax, p_dir, pz_ax), p_start + p_dir * 0.080), 8, 0.0058, 0.0045, 0.034,
		Color(0.85, 0.88, 0.95), Color(1.0, 1.0, 1.0), true)


func _build_cloth_and_paper(b: Builder, cloth_pos: Vector3, paper_pos: Vector3) -> void:
	# Khăn lau bảng vải xanh tím than sẫm gấp 4 lớp mềm mại ở mép bàn (IMG_5215.jpg)
	var c_rot := Basis(Vector3.UP, deg_to_rad(7.0))
	var c_xf := Transform3D(c_rot, cloth_pos)
	b.box("cloth_navy", c_xf * Transform3D(Basis(), Vector3(0.0, 0.0030, 0.0)),
		Vector3(0.160, 0.006, 0.106), Color(0.76, 0.78, 0.85), Color(0.98, 0.98, 1.0), true)
	b.box("cloth_navy", c_xf * Transform3D(Basis(Vector3.UP, 0.025), Vector3(-0.003, 0.0085, -0.002)),
		Vector3(0.154, 0.005, 0.100), Color(0.82, 0.84, 0.90), Color(1.0, 1.0, 1.0), true)
	b.box("cloth_navy", c_xf * Transform3D(Basis(Vector3.UP, -0.02), Vector3(-0.006, 0.0132, 0.001)),
		Vector3(0.144, 0.0045, 0.094), Color(0.86, 0.88, 0.94), Color(1.0, 1.0, 1.0), true)
	b.box("cloth_navy", c_xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(2.5)), Vector3(-0.008, 0.0172, 0.0)),
		Vector3(0.130, 0.004, 0.088), Color(0.88, 0.90, 0.96), Color(1.0, 1.0, 1.0), true)

	# Mẩu giấy trắng gấp mềm ngay cạnh khăn xanh (IMG_5215.jpg & cls_f0335.jpg)
	var p_rot := Basis(Vector3.UP, deg_to_rad(-16.0))
	var p_xf := Transform3D(p_rot, paper_pos)
	b.box("paper_white", p_xf * Transform3D(Basis(), Vector3(0.0, 0.0018, 0.0)),
		Vector3(0.086, 0.0035, 0.062), Color(0.86, 0.86, 0.88), Color(1.0, 1.0, 1.0), true)
	b.box("paper_white", p_xf * Transform3D(Basis(Vector3.BACK, deg_to_rad(-9.0)), Vector3(0.014, 0.0062, 0.004)),
		Vector3(0.050, 0.0028, 0.056), Color(0.92, 0.92, 0.94), Color(1.0, 1.0, 1.0), true)
	b.box("paper_white", p_xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), Vector3(-0.018, 0.0052, -0.008)),
		Vector3(0.038, 0.0025, 0.040), Color(0.90, 0.90, 0.92), Color(1.0, 1.0, 1.0), true)
