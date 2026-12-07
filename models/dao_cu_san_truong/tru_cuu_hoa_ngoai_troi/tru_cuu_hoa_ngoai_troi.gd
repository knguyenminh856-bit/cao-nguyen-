@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Trụ Nước Cứu Hỏa Gang Đỏ Ngoài Trời Bồn Cây (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5398.jpg, IMG_5288.jpg, IMG_5289.jpg & SPEC_ITEMS.json (`0.36 x 0.30 x 0.74 m`).
## Origin (0, 0, 0) tại tâm mặt bích đế trụ tiếp đất (min_y = 0.0), cửa lấy nước chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.55, 0.95, 0.01) var hydrant_height: float = 0.74:
	set(v):
		hydrant_height = clampf(v, 0.55, 0.95)
		_queue()

@export_range(0.065, 0.105, 0.005) var barrel_radius: float = 0.080:
	set(v):
		barrel_radius = clampf(v, 0.065, 0.105)
		_queue()

@export_range(0.10, 0.16, 0.005) var base_flange_radius: float = 0.125:
	set(v):
		base_flange_radius = clampf(v, 0.10, 0.16)
		_queue()

@export var show_chains: bool = true:
	set(v):
		show_chains = v
		_queue()

@export var show_front_outlet: bool = true:
	set(v):
		show_front_outlet = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_x: float = maxf(base_flange_radius, barrel_radius + 0.10)
	var z_back: float = base_flange_radius
	var z_front: float = barrel_radius + 0.095 if show_front_outlet else base_flange_radius
	var local_rect := Rect2(-half_x, -z_back, half_x * 2.0, z_back + z_front)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _apply_ramp(mat: ShaderMaterial, cols: Array, rough_v: float, spec_v: float, bump_v: float) -> void:
	for i: int in range(4):
		mat.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	mat.set_shader_parameter("rough", rough_v)
	mat.set_shader_parameter("spec", spec_v)
	mat.set_shader_parameter("bump", bump_v)


## Sinh tấm bảng đúc nổi pixel-art 'PCCC / DN100' tinh tế (Nearest, 0 file ngoài, tông trầm hòa thân gang đỏ).
func _make_cast_badge_image() -> Image:
	var w: int = 27
	var h: int = 15
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color.html("#69171e")
	var border_hi := Color.html("#9c2a2c")
	var border_lo := Color.html("#3a0d13")
	var relief_hi := Color.html("#b4b8bf")
	var relief_sh := Color.html("#3c0e14")
	img.fill(bg)

	for x: int in range(w):
		img.set_pixel(x, 0, border_hi)
		img.set_pixel(x, h - 1, border_lo)
	for y: int in range(h):
		img.set_pixel(0, y, border_hi)
		img.set_pixel(w - 1, y, border_lo)

	# Font pixel 3x5 tối giản: hàng trên "PCCC", hàng dưới "DN100"
	var glyphs: Dictionary = {
		"P": ["111", "101", "111", "100", "100"],
		"C": ["111", "100", "100", "100", "111"],
		"D": ["110", "101", "101", "101", "110"],
		"N": ["101", "111", "111", "101", "101"],
		"1": ["010", "110", "010", "010", "111"],
		"0": ["111", "101", "101", "101", "111"],
	}
	var draw_word := func(word: String, ox: int, oy: int) -> void:
		for ci: int in range(word.length()):
			var ch: String = word.substr(ci, 1)
			if not glyphs.has(ch):
				continue
			var rows: Array = glyphs[ch]
			for ry: int in range(rows.size()):
				var row_str: String = String(rows[ry])
				for rx: int in range(row_str.length()):
					if row_str.substr(rx, 1) == "1":
						var px: int = ox + ci * 4 + rx
						var py: int = oy + ry
						if px > 0 and px < w - 1 and py > 0 and py < h - 1:
							if py + 1 < h - 1:
								img.set_pixel(px, py + 1, relief_sh)
							img.set_pixel(px, py, relief_hi)

	draw_word.call("PCCC", 6, 2)
	draw_word.call("DN100", 4, 8)
	return img


## Quét tròn xoay theo trục bất kỳ `axis_dir` (hỗ trợ facet phẳng sắc cạnh cho lục giác / ngũ giác, kín 2 đầu).
func _add_axis_revolved(
	b: Variant,
	mat_key: String,
	origin: Vector3,
	axis_dir: Vector3,
	profile_rd: Array,
	sides: int,
	cap_start: bool,
	cap_end: bool,
	lo: Color,
	hi: Color,
	flat_shaded: bool = false,
	phase_rad: float = 0.0
) -> void:
	var n_prof: int = profile_rd.size()
	if n_prof < 2 or sides < 3:
		return

	var fwd: Vector3 = axis_dir.normalized()
	var is_vertical: bool = absf(fwd.dot(Vector3.UP)) >= 0.90
	var ref_up: Vector3 = Vector3.RIGHT if is_vertical else Vector3.UP
	var side_u: Vector3 = ref_up.cross(fwd).normalized()
	var side_v: Vector3 = fwd.cross(side_u).normalized()

	var max_r: float = 0.005
	var d_min: float = (profile_rd[0] as Vector2).y
	var d_max: float = (profile_rd[n_prof - 1] as Vector2).y
	for i: int in range(n_prof):
		var v_p: Vector2 = profile_rd[i]
		max_r = maxf(max_r, v_p.x)
		d_min = minf(d_min, v_p.y)
		d_max = maxf(d_max, v_p.y)
	var d_span: float = maxf(0.005, d_max - d_min)

	for i: int in range(n_prof - 1):
		var a: Vector2 = profile_rd[i]
		var c: Vector2 = profile_rd[i + 1]
		var r0: float = maxf(0.0, a.x)
		var d0: float = a.y
		var r1: float = maxf(0.0, c.x)
		var d1: float = c.y
		var dr: float = r1 - r0
		var dd: float = d1 - d0
		if absf(dr) < 1e-6 and absf(dd) < 1e-6:
			continue

		var nr_rad: float = dd
		var nd_ax: float = -dr

		for s: int in range(sides):
			var ang0: float = phase_rad + TAU * float(s) / float(sides)
			var ang1: float = phase_rad + TAU * float(s + 1) / float(sides)
			var ang_m: float = (ang0 + ang1) * 0.5
			var rad0: Vector3 = side_u * cos(ang0) + side_v * sin(ang0)
			var rad1: Vector3 = side_u * cos(ang1) + side_v * sin(ang1)
			var rad_m: Vector3 = (side_u * cos(ang_m) + side_v * sin(ang_m)).normalized()

			var p00: Vector3 = origin + fwd * d0 + rad0 * r0
			var p10: Vector3 = origin + fwd * d0 + rad1 * r0
			var p11: Vector3 = origin + fwd * d1 + rad1 * r1
			var p01: Vector3 = origin + fwd * d1 + rad0 * r1

			var n0: Vector3
			var n1: Vector3
			if flat_shaded:
				var nf: Vector3 = (rad_m * nr_rad + fwd * nd_ax).normalized()
				n0 = nf
				n1 = nf
			else:
				n0 = (rad0 * nr_rad + fwd * nd_ax).normalized()
				n1 = (rad1 * nr_rad + fwd * nd_ax).normalized()

			var c00: Color
			var c10: Color
			var c11: Color
			var c01: Color
			if is_vertical:
				var t0: float = clampf((d0 - d_min) / d_span, 0.0, 1.0)
				var t1: float = clampf((d1 - d_min) / d_span, 0.0, 1.0)
				c00 = lo.lerp(hi, t0)
				c10 = c00
				c11 = lo.lerp(hi, t1)
				c01 = c11
			else:
				var y_lo: float = origin.y - max_r
				var y_span: float = maxf(0.01, max_r * 2.0)
				c00 = lo.lerp(hi, clampf((p00.y - y_lo) / y_span, 0.0, 1.0))
				c10 = lo.lerp(hi, clampf((p10.y - y_lo) / y_span, 0.0, 1.0))
				c11 = lo.lerp(hi, clampf((p11.y - y_lo) / y_span, 0.0, 1.0))
				c01 = lo.lerp(hi, clampf((p01.y - y_lo) / y_span, 0.0, 1.0))

			if r0 > 1e-5:
				b.tri(mat_key, [p00, p10, p11], [n0, n1, n1], Builder.NO_UV, [c00, c10, c11])
			if r1 > 1e-5:
				b.tri(mat_key, [p00, p11, p01], [n0, n1, n0], Builder.NO_UV, [c00, c11, c01])

	if cap_start:
		var first_pt: Vector2 = profile_rd[0]
		if first_pt.x > 1e-5:
			var sc: Vector3 = origin + fwd * first_pt.y
			var sn: Vector3 = -fwd
			var cm: Color = lo.lerp(hi, 0.40)
			for s: int in range(sides):
				var a0: float = phase_rad + TAU * float(s) / float(sides)
				var a1: float = phase_rad + TAU * float(s + 1) / float(sides)
				var ps0: Vector3 = sc + (side_u * cos(a0) + side_v * sin(a0)) * first_pt.x
				var ps1: Vector3 = sc + (side_u * cos(a1) + side_v * sin(a1)) * first_pt.x
				b.tri(mat_key, [sc, ps1, ps0], [sn, sn, sn], Builder.NO_UV, [cm, cm, cm])

	if cap_end:
		var last_pt: Vector2 = profile_rd[n_prof - 1]
		if last_pt.x > 1e-5:
			var ec: Vector3 = origin + fwd * last_pt.y
			var en: Vector3 = fwd
			var ce: Color = lo.lerp(hi, 0.78)
			for s: int in range(sides):
				var a0: float = phase_rad + TAU * float(s) / float(sides)
				var a1: float = phase_rad + TAU * float(s + 1) / float(sides)
				var pe0: Vector3 = ec + (side_u * cos(a0) + side_v * sin(a0)) * last_pt.x
				var pe1: Vector3 = ec + (side_u * cos(a1) + side_v * sin(a1)) * last_pt.x
				b.tri(mat_key, [ec, pe0, pe1], [en, en, en], Builder.NO_UV, [ce, ce, ce])


## Dựng cụm bu-lông lục giác đứng (vòng đệm + thân đai ốc 6 cạnh + đầu ren).
func _add_vertical_bolt(
	b: Variant,
	mat_key: String,
	pos: Vector3,
	nut_r: float,
	nut_h: float,
	with_stud: bool,
	lo: Color,
	hi: Color
) -> void:
	var washer_prof: Array[Vector2] = [
		Vector2(nut_r * 1.26, 0.0),
		Vector2(nut_r * 1.26, 0.0032),
	]
	FloraPalette.add_revolved_profile(b, mat_key, pos, washer_prof, 6, true, true, lo, hi)
	var nut_prof: Array[Vector2] = [
		Vector2(nut_r, 0.0032),
		Vector2(nut_r, 0.0032 + nut_h * 0.84),
		Vector2(nut_r * 0.82, 0.0032 + nut_h),
	]
	_add_axis_revolved(b, mat_key, pos, Vector3.UP, nut_prof, 6, true, true, lo, hi, true, 0.0)
	if with_stud:
		var stud_prof: Array[Vector2] = [
			Vector2(nut_r * 0.54, 0.0032 + nut_h),
			Vector2(nut_r * 0.54, 0.0032 + nut_h + 0.0042),
			Vector2(nut_r * 0.40, 0.0032 + nut_h + 0.0056),
		]
		FloraPalette.add_revolved_profile(b, mat_key, pos, stud_prof, 6, false, true, lo, hi)


## Dựng 1 họng chờ nối vòi cứu hỏa (cổ gang đỏ + gioăng đen + ngàm Storz kim loại + nắp lục giác + tai xích gầm nắp).
func _add_outlet_nozzle(
	b: Variant,
	origin: Vector3,
	axis_dir: Vector3,
	boss_r: float,
	total_reach: float,
	ear_angle_deg: float,
	lo_red: Color,
	hi_red: Color,
	lo_iron: Color,
	hi_iron: Color,
	lo_coup: Color,
	hi_coup: Color
) -> void:
	var fwd: Vector3 = axis_dir.normalized()
	var d_embed: float = maxf(0.030, barrel_radius - 0.025)
	var d_boss_end: float = total_reach - 0.070
	var d_gasket_end: float = d_boss_end + 0.005
	var d_coup_end: float = d_gasket_end + 0.026
	var d_gap_end: float = d_coup_end + 0.003
	var d_cap_end: float = total_reach - 0.016

	# 1. Cổ họng gang đúc sơn đỏ gắn liền thân trụ
	var boss_prof: Array[Vector2] = [
		Vector2(boss_r * 1.14, d_embed),
		Vector2(boss_r * 1.04, d_embed + 0.022),
		Vector2(boss_r * 0.94, d_boss_end - 0.012),
		Vector2(boss_r * 1.01, d_boss_end - 0.006),
		Vector2(boss_r * 0.92, d_boss_end),
	]
	_add_axis_revolved(b, "hydrant_red", origin, fwd, boss_prof, 12, false, true, lo_red, hi_red, false)

	# 2. Vòng gioăng cao su đen
	var gasket_prof: Array[Vector2] = [
		Vector2(boss_r * 0.94, d_boss_end),
		Vector2(boss_r * 0.94, d_gasket_end),
	]
	_add_axis_revolved(b, "gasket_black", origin, fwd, gasket_prof, 12, true, true, Color(0.72, 0.72, 0.76), Color(0.92, 0.92, 0.95), false)

	# 3. Khớp nối nhanh Storz kim loại xước (tách gờ bậc sắc nét, dịu ánh kim chống lóa nắng sau)
	var coup_prof: Array[Vector2] = [
		Vector2(boss_r * 0.96, d_gasket_end),
		Vector2(boss_r * 1.06, d_gasket_end + 0.004),
		Vector2(boss_r * 1.08, d_gasket_end + 0.010),
		Vector2(boss_r * 1.02, d_gasket_end + 0.015),
		Vector2(boss_r * 1.07, d_coup_end - 0.005),
		Vector2(boss_r * 0.95, d_coup_end),
	]
	_add_axis_revolved(b, "coupling_metal", origin, fwd, coup_prof, 12, true, true, lo_coup, hi_coup, false)

	# Hai tai ngàm Storz xoay theo góc `ear_angle_deg` để tạo khoảng thoáng hoàn toàn cho dây xích (bottom = true)
	var side_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
	var up_ax: Vector3 = fwd.cross(side_ax).normalized()
	var lug_d: float = (d_gasket_end + d_coup_end) * 0.5
	for s_dir: float in [0.0, 180.0]:
		var ang_l: float = deg_to_rad(ear_angle_deg + s_dir)
		var radial_l: Vector3 = (side_ax * cos(ang_l) + up_ax * sin(ang_l)).normalized()
		var tang_l: Vector3 = fwd.cross(radial_l).normalized()
		var lug_pos: Vector3 = origin + fwd * lug_d + radial_l * (boss_r * 1.07)
		var lug_bas := Basis(radial_l, tang_l, fwd)
		b.box("coupling_metal", Transform3D(lug_bas, lug_pos), Vector3(0.013, 0.013, 0.013), lo_coup, hi_coup, true)

	# Rãnh gioăng tối ngăn cách khớp nối kim loại và nắp lục giác đỏ
	var gap_prof: Array[Vector2] = [
		Vector2(boss_r * 0.88, d_coup_end),
		Vector2(boss_r * 0.88, d_gap_end),
	]
	_add_axis_revolved(b, "gasket_black", origin, fwd, gap_prof, 12, true, true, Color(0.68, 0.68, 0.72), Color(0.88, 0.88, 0.90), false)

	# 4. Nắp đậy lục giác gang đỏ có mặt phẳng sắc nét
	var cap_prof: Array[Vector2] = [
		Vector2(boss_r * 0.93, d_gap_end - 0.001),
		Vector2(boss_r * 0.97, d_gap_end + 0.003),
		Vector2(boss_r * 0.95, d_cap_end - 0.003),
		Vector2(boss_r * 0.83, d_cap_end),
	]
	_add_axis_revolved(b, "hydrant_red", origin, fwd, cap_prof, 6, true, true, lo_red, hi_red, true, PI / 6.0)

	# 5. Đai ốc lục giác mở nắp bằng gang sắt xám đậm ở chính tâm nắp
	var lug_prof: Array[Vector2] = [
		Vector2(boss_r * 0.44, d_cap_end - 0.001),
		Vector2(boss_r * 0.42, total_reach - 0.003),
		Vector2(boss_r * 0.34, total_reach),
	]
	_add_axis_revolved(b, "flange_iron", origin, fwd, lug_prof, 6, false, true, lo_iron, hi_iron, true, 0.0)

	# Vòng khoen xoay + tai móc xích đặt dưới gầm thân nắp lục giác (d = d_cap_end - 0.008) để xích không đè lên mặt trước nắp
	var eye_d: float = d_cap_end - 0.008
	var eye_pos: Vector3 = origin + fwd * eye_d - up_ax * (boss_r * 0.90)
	var eye_bas := Basis(side_ax, up_ax, fwd)
	b.box("flange_iron", Transform3D(eye_bas, eye_pos), Vector3(0.011, 0.013, 0.010), lo_iron, hi_iron, true)


## Dựng dây xích sắt rủ tự nhiên theo trọng lực (Bezier bậc 3 tiếp tuyến đứng ở móc trên, vòng mượt lên móc đáy nắp).
func _add_hanging_chain_cubic(
	b: Variant,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	lo_iron: Color,
	hi_iron: Color
) -> void:
	var segs: int = 11
	var pts: Array = []
	var rads: Array = []
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var omt: float = 1.0 - t
		var pt: Vector3 = (
			p0 * (omt * omt * omt)
			+ p1 * (3.0 * omt * omt * t)
			+ p2 * (3.0 * omt * t * t)
			+ p3 * (t * t * t)
		)
		pts.append(pt)
		rads.append(0.0019)

	FloraPalette.add_branch_chain(b, "flange_iron", pts, rads, 4, lo_iron, hi_iron, true, true)

	for i: int in range(segs):
		var a: Vector3 = pts[i]
		var c: Vector3 = pts[i + 1]
		var mid: Vector3 = (a + c) * 0.5
		var tang: Vector3 = c - a
		var seg_len: float = tang.length()
		if seg_len < 1e-4:
			continue
		tang = tang / seg_len
		var ref_v: Vector3 = Vector3.UP if absf(tang.dot(Vector3.UP)) < 0.88 else Vector3.RIGHT
		var ax_a: Vector3 = ref_v.cross(tang).normalized()
		var ax_b: Vector3 = tang.cross(ax_a).normalized()
		var bas: Basis = Basis(ax_a, ax_b, tang) if (i % 2 == 0) else Basis(ax_b, -ax_a, tang)
		b.box(
			"flange_iron",
			Transform3D(bas, mid),
			Vector3(0.0084, 0.0044, maxf(0.0095, seg_len * 0.94)),
			lo_iron,
			hi_iron,
			true
		)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Bảng vật liệu 4-tone chuẩn SPEC_ITEMS.json cân bằng cả góc bóng (+Z) lẫn góc nắng trực diện (-Z)
	var m_red: ShaderMaterial = mats["pccc_red_paint"]
	_apply_ramp(m_red, ["#3d0d14", "#66151c", "#922125", "#b8312e"], 0.56, 0.28, 0.18)
	mats["hydrant_red"] = m_red

	var m_red_base: ShaderMaterial = mats["ribbon_red"]
	_apply_ramp(m_red_base, ["#330c12", "#52151b", "#751e22", "#962a2b"], 0.66, 0.20, 0.22)
	mats["hydrant_red_base"] = m_red_base

	var m_iron: ShaderMaterial = mats["cast_iron_dark"]
	_apply_ramp(m_iron, ["#1c1d24", "#30323b", "#474953", "#646771"], 0.54, 0.38, 0.16)
	mats["flange_iron"] = m_iron

	var m_coup: ShaderMaterial = mats["galvanized_steel"]
	_apply_ramp(m_coup, ["#363d48", "#4f5866", "#6b7685", "#8a95a3"], 0.52, 0.36, 0.10)
	mats["coupling_metal"] = m_coup

	var m_gasket: ShaderMaterial = mats["rubber_hose_black"]
	m_gasket.set_shader_parameter("rough", 0.84)
	m_gasket.set_shader_parameter("spec", 0.12)
	mats["gasket_black"] = m_gasket

	mats["cast_badge"] = FloraPalette.make_sign_plate_material(_make_cast_badge_image(), false)
	b.mats = mats

	var s_h: float = hydrant_height / 0.74
	var lo_base := Color(0.60, 0.58, 0.62)
	var hi_base := Color(0.84, 0.82, 0.84)
	var lo_red := Color(0.60, 0.58, 0.64)
	var hi_red := Color(0.86, 0.85, 0.86)
	var lo_iron := Color(0.64, 0.65, 0.70)
	var hi_iron := Color(0.85, 0.86, 0.89)
	var lo_coup := Color(0.62, 0.64, 0.70)
	var hi_coup := Color(0.84, 0.86, 0.89)

	# =========================================================================
	# 1. MẶT BÍCH ĐẾ TRÒN TIẾP ĐẤT (y = 0.000 .. 0.068) + ĐỆM GANG ĐÁY, 8 BU-LÔNG & 4 GÂN BO CONG
	# =========================================================================
	var ground_lip_prof: Array[Vector2] = [
		Vector2(base_flange_radius, 0.000),
		Vector2(base_flange_radius, 0.005 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "flange_iron", Vector3.ZERO, ground_lip_prof, 16, true, false, lo_iron, hi_iron)

	var base_prof: Array[Vector2] = [
		Vector2(base_flange_radius, 0.005 * s_h),
		Vector2(base_flange_radius, 0.025 * s_h),
		Vector2(base_flange_radius - 0.005, 0.031 * s_h),
		Vector2(barrel_radius + 0.024, 0.032 * s_h),
		Vector2(barrel_radius + 0.017, 0.050 * s_h),
		Vector2(barrel_radius + 0.004, 0.068 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "hydrant_red_base", Vector3.ZERO, base_prof, 16, false, false, lo_base, hi_base)

	var base_bolt_r: float = maxf(barrel_radius + 0.024, base_flange_radius - 0.017)
	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0 + PI / 8.0
		var bp := Vector3(cos(ang) * base_bolt_r, 0.031 * s_h, sin(ang) * base_bolt_r)
		_add_vertical_bolt(b, "flange_iron", bp, 0.0095, 0.011 * s_h, true, lo_iron, hi_iron)

	# 4 gân bo cong mềm ôm sát thân trụ xuống bích đế
	for i: int in range(4):
		var ang: float = TAU * float(i) / 4.0 + PI / 4.0
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var g_pts: Array = [
			dir_xz * (base_flange_radius - 0.028) + Vector3(0.0, 0.031 * s_h, 0.0),
			dir_xz * (barrel_radius + 0.012) + Vector3(0.0, 0.052 * s_h, 0.0),
			dir_xz * (barrel_radius - 0.002) + Vector3(0.0, 0.082 * s_h, 0.0),
		]
		var g_rads: Array = [0.0095, 0.0080, 0.0050]
		FloraPalette.add_branch_chain(b, "hydrant_red_base", g_pts, g_rads, 6, lo_base, hi_base, true, true)

	# =========================================================================
	# 2. THÂN TRỤ GANG ĐỨNG (Ø 0.16m, y = 0.065 .. 0.505) + 8 GÂN DỌC MỊN & TẤM ĐÚC NỔI PCCC DN100
	# =========================================================================
	var barrel_prof: Array[Vector2] = [
		Vector2(barrel_radius + 0.004, 0.065 * s_h),
		Vector2(barrel_radius + 0.005, 0.080 * s_h),
		Vector2(barrel_radius, 0.088 * s_h),
		Vector2(barrel_radius, 0.252 * s_h),
		Vector2(barrel_radius + 0.008, 0.260 * s_h),
		Vector2(barrel_radius + 0.009, 0.272 * s_h),
		Vector2(barrel_radius + 0.008, 0.284 * s_h),
		Vector2(barrel_radius + 0.003, 0.292 * s_h),
		Vector2(barrel_radius + 0.004, 0.488 * s_h),
		Vector2(barrel_radius + 0.014, 0.505 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "hydrant_red", Vector3.ZERO, barrel_prof, 16, false, false, Color(0.58, 0.55, 0.61), hi_red)

	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0 + PI / 8.0
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var r_bead: float = barrel_radius - 0.0005
		var fl_pts: Array = [
			dir_xz * r_bead + Vector3(0.0, 0.088 * s_h, 0.0),
			dir_xz * (r_bead + 0.0015) + Vector3(0.0, 0.115 * s_h, 0.0),
			dir_xz * (r_bead + 0.0015) + Vector3(0.0, 0.230 * s_h, 0.0),
			dir_xz * r_bead + Vector3(0.0, 0.254 * s_h, 0.0),
		]
		var fl_rads: Array = [0.0032, 0.0045, 0.0045, 0.0032]
		FloraPalette.add_branch_chain(b, "hydrant_red", fl_pts, fl_rads, 5, Color(0.58, 0.55, 0.61), hi_red, true, true)

	# Tấm nhãn đúc nổi 'PCCC / DN100' pixel-art (Nearest) gắn mặt trước (+Z) thân dưới (0 Z-fighting)
	var plate_z: float = barrel_radius + 0.0012
	var plate_y: float = 0.174 * s_h
	var plate_w: float = 0.056
	var plate_h: float = 0.032 * s_h
	b.box("hydrant_red", Transform3D(Basis.IDENTITY, Vector3(0.0, plate_y, plate_z)), Vector3(plate_w, plate_h, 0.006), lo_red, hi_red, true)
	var bz: float = plate_z + 0.0038
	var bhw: float = plate_w * 0.46
	var bhh: float = plate_h * 0.45
	var p_bl := Vector3(-bhw, plate_y - bhh, bz)
	var p_br := Vector3(bhw, plate_y - bhh, bz)
	var p_tr := Vector3(bhw, plate_y + bhh, bz)
	var p_tl := Vector3(-bhw, plate_y + bhh, bz)
	var bc := Color(0.86, 0.85, 0.86)
	b.tri("cast_badge", [p_tl, p_tr, p_br], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1)], [bc, bc, bc])
	b.tri("cast_badge", [p_tl, p_br, p_bl], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)], [bc, bc, bc])

	# =========================================================================
	# 3. CỔ BÍCH LOE BẮT BU-LÔNG TẠI y = 0.52m (y = 0.503 .. 0.554)
	# =========================================================================
	var collar_r: float = barrel_radius + 0.036
	var lower_flange_prof: Array[Vector2] = [
		Vector2(barrel_radius + 0.012, 0.503 * s_h),
		Vector2(collar_r - 0.004, 0.505 * s_h),
		Vector2(collar_r, 0.510 * s_h),
		Vector2(collar_r, 0.524 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "hydrant_red", Vector3.ZERO, lower_flange_prof, 16, true, true, lo_red, hi_red)

	var mid_gasket_prof: Array[Vector2] = [
		Vector2(collar_r - 0.004, 0.524 * s_h),
		Vector2(collar_r - 0.004, 0.530 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "gasket_black", Vector3.ZERO, mid_gasket_prof, 16, true, true, Color(0.68, 0.68, 0.72), Color(0.90, 0.90, 0.92))

	var upper_flange_prof: Array[Vector2] = [
		Vector2(collar_r, 0.530 * s_h),
		Vector2(collar_r, 0.546 * s_h),
		Vector2(collar_r - 0.005, 0.552 * s_h),
		Vector2(barrel_radius + 0.015, 0.554 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "hydrant_red", Vector3.ZERO, upper_flange_prof, 16, true, true, lo_red, hi_red)

	# 8 cặp bu-lông + đai ốc xuyên cổ bích (đủ mũ bu-lông mặt dưới)
	var collar_bolt_r: float = collar_r - 0.014
	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0 + PI / 8.0
		var cx: float = cos(ang) * collar_bolt_r
		var cz: float = sin(ang) * collar_bolt_r
		_add_vertical_bolt(b, "flange_iron", Vector3(cx, 0.551 * s_h, cz), 0.0085, 0.010 * s_h, true, lo_iron, hi_iron)
		var head_prof: Array[Vector2] = [
			Vector2(0.0080, 0.0),
			Vector2(0.0085, 0.009 * s_h),
		]
		_add_axis_revolved(b, "flange_iron", Vector3(cx, 0.495 * s_h, cz), Vector3.UP, head_prof, 6, true, true, lo_iron, hi_iron, true, 0.0)

	# Vòng cổ móc xích ngay dưới mặt bích y = 0.493
	var anchor_ring_prof: Array[Vector2] = [
		Vector2(barrel_radius + 0.013, 0.491 * s_h),
		Vector2(barrel_radius + 0.013, 0.502 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "flange_iron", Vector3.ZERO, anchor_ring_prof, 16, true, true, lo_iron, hi_iron)

	# =========================================================================
	# 4. HAI HỌNG CHỜ NỐI VÒI HAI BÊN HÔNG (±X) & CỬA CHÍNH PHÍA TRƯỚC (+Z)
	# =========================================================================
	var side_reach: float = barrel_radius + 0.100  # 0.180m -> tổng X = 0.360m
	var side_y: float = 0.398 * s_h
	for s_x: float in [-1.0, 1.0]:
		var dir_x := Vector3(s_x, 0.0, 0.0)
		# Xoay tai Storz góc 52° (trên-sau & dưới-trước) để xích buông qua mặt trước khớp nối hoàn toàn thoáng sạch
		_add_outlet_nozzle(b, Vector3(0.0, side_y, 0.0), dir_x, 0.044, side_reach, 52.0, lo_red, hi_red, lo_iron, hi_iron, lo_coup, hi_coup)

		if show_chains:
			var lug_top := Vector3(s_x * (barrel_radius + 0.012), 0.495 * s_h, 0.032)
			b.box("flange_iron", Transform3D(Basis.IDENTITY, lug_top), Vector3(0.011, 0.010, 0.010), lo_iron, hi_iron, true)
			# Dây xích buông gần đứng xuống sát hông cổ nối rồi uốn mềm lên khoen gầm nắp lục giác
			var p1 := Vector3(s_x * (barrel_radius + 0.028), 0.372 * s_h, 0.056)
			var p2 := Vector3(s_x * (side_reach - 0.022), 0.300 * s_h, 0.034)
			var cap_hook := Vector3(s_x * (side_reach - 0.024), side_y - 0.041, 0.0)
			_add_hanging_chain_cubic(b, lug_top, p1, p2, cap_hook, lo_iron, hi_iron)

	if show_front_outlet:
		var front_reach: float = barrel_radius + 0.095  # +0.175m (sau -0.125m -> tổng Z = 0.300m)
		var front_y: float = 0.392 * s_h
		# Xoay tai Storz góc -55° (trên-trái & dưới-phải) để phía phải khớp nối cực thoáng cho dây xích rủ tự nhiên
		_add_outlet_nozzle(b, Vector3(0.0, front_y, 0.0), Vector3.BACK, 0.054, front_reach, -55.0, lo_red, hi_red, lo_iron, hi_iron, lo_coup, hi_coup)

		if show_chains:
			var f_lug_top := Vector3(0.052, 0.495 * s_h, barrel_radius + 0.004)
			b.box("flange_iron", Transform3D(Basis.IDENTITY, f_lug_top), Vector3(0.010, 0.010, 0.011), lo_iron, hi_iron, true)
			var fp1 := Vector3(0.068, 0.374 * s_h, 0.114)
			var fp2 := Vector3(0.044, 0.288 * s_h, 0.148)
			var f_cap_hook := Vector3(0.0, front_y - 0.050, front_reach - 0.024)
			_add_hanging_chain_cubic(b, f_lug_top, fp1, fp2, f_cap_hook, lo_iron, hi_iron)

	# =========================================================================
	# 5. ĐỈNH MŨ CHÓP VÒM GANG ÔM 6 GÂN CONG MƯỢT + ĐAI ỐC NGŨ GIÁC MỞ VAN TẠI y = 0.74m
	# =========================================================================
	var dome_prof: Array[Vector2] = [
		Vector2(barrel_radius + 0.016, 0.552 * s_h),
		Vector2(barrel_radius + 0.013, 0.576 * s_h),
		Vector2(barrel_radius + 0.005, 0.606 * s_h),
		Vector2(barrel_radius - 0.009, 0.635 * s_h),
		Vector2(barrel_radius - 0.025, 0.658 * s_h),
		Vector2(0.042, 0.669 * s_h),
		Vector2(0.042, 0.680 * s_h),
		Vector2(0.035, 0.684 * s_h),
	]
	FloraPalette.add_revolved_profile(b, "hydrant_red", Vector3.ZERO, dome_prof, 16, false, true, lo_red, hi_red)

	for i: int in range(6):
		var ang: float = TAU * float(i) / 6.0
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var rib_pts: Array = [
			dir_xz * (barrel_radius + 0.015) + Vector3(0.0, 0.555 * s_h, 0.0),
			dir_xz * (barrel_radius + 0.012) + Vector3(0.0, 0.578 * s_h, 0.0),
			dir_xz * (barrel_radius + 0.004) + Vector3(0.0, 0.607 * s_h, 0.0),
			dir_xz * (barrel_radius - 0.010) + Vector3(0.0, 0.636 * s_h, 0.0),
			dir_xz * 0.044 + Vector3(0.0, 0.666 * s_h, 0.0),
		]
		var rib_rads: Array = [0.0055, 0.0052, 0.0046, 0.0038, 0.0028]
		FloraPalette.add_branch_chain(b, "hydrant_red", rib_pts, rib_rads, 5, lo_red, hi_red, true, true)

	# Đai ốc giữ trục lục giác (packing gland) trên đỉnh mũ vòm
	var gland_prof: Array[Vector2] = [
		Vector2(0.035, 0.683 * s_h),
		Vector2(0.034, 0.696 * s_h),
		Vector2(0.029, 0.701 * s_h),
	]
	_add_axis_revolved(b, "flange_iron", Vector3.ZERO, Vector3.UP, gland_prof, 6, true, true, lo_iron, hi_iron, true, 0.0)

	# Đai ốc NGŨ GIÁC (5 cạnh sắc nét) mở van chính đỉnh trụ tại y = 0.740m + vát mép kim loại sáng đỉnh
	var pent_nut_prof: Array[Vector2] = [
		Vector2(0.027, 0.700 * s_h),
		Vector2(0.025, 0.731 * s_h),
		Vector2(0.021, 0.737 * s_h),
	]
	_add_axis_revolved(b, "flange_iron", Vector3.ZERO, Vector3.UP, pent_nut_prof, 5, true, true, lo_iron, hi_iron, true, PI / 10.0)

	var nut_top_prof: Array[Vector2] = [
		Vector2(0.019, 0.737 * s_h),
		Vector2(0.014, 0.740 * s_h),
	]
	_add_axis_revolved(b, "coupling_metal", Vector3.ZERO, Vector3.UP, nut_top_prof, 5, false, true, lo_coup, hi_coup, true, PI / 10.0)

	root.add_child(b.commit("TruCuuHoaNgoaiTroiMesh", true))
