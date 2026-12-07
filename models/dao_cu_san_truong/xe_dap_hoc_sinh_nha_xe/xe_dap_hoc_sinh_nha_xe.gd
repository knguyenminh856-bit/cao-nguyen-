@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Xe Đạp Học Sinh Có Giỏ Trước Đậu Sân & Nhà Xe (TĨNH 100%, 0 hoạt ảnh).
## Hệ quy chiếu chuẩn: 1 u = 1 m = 32 texels, lọc Nearest, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0).
## Giỏ xe, đèn cổ & bánh trước hướng về +Z; yên baga đệm sau & đèn phản quang đỏ hướng về -Z.
## Phía bên phải người lái (-X): đùi đĩa, xích khép kín, líp & hộp chắn xích liền khối. Phía bên trái (+X): chân chống đậu nhà xe.
## Tham chiếu thực địa: IMG_5256.jpg, IMG_5257.jpg, IMG_5258.jpg (~0.58 x 1.72 x 1.02 m).

@export_enum("TealGrey:0", "ClassicNavy:1", "MintGreen:2", "SilverFrame:3") var frame_color_preset: int = 0:
	set(v):
		frame_color_preset = clampi(v, 0, 3)
		_queue()

@export_range(0.58, 0.70, 0.01) var wheel_diameter: float = 0.65:
	set(v):
		wheel_diameter = clampf(v, 0.58, 0.70)
		_queue()

@export_range(0.96, 1.18, 0.01) var wheelbase: float = 1.06:
	set(v):
		wheelbase = clampf(v, 0.96, 1.18)
		_queue()

@export_range(0.50, 0.66, 0.01) var handlebar_width: float = 0.58:
	set(v):
		handlebar_width = clampf(v, 0.50, 0.66)
		_queue()

@export_range(0.94, 1.10, 0.01) var handlebar_height: float = 1.02:
	set(v):
		handlebar_height = clampf(v, 0.94, 1.10)
		_queue()

@export var show_front_basket: bool = true:
	set(v):
		show_front_basket = v
		_queue()

@export var show_rear_cushion: bool = true:
	set(v):
		show_rear_cushion = v
		_queue()

@export var show_chain_guard: bool = true:
	set(v):
		show_chain_guard = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var w: float = maxf(handlebar_width, 0.40)
	var r_w: float = wheel_diameter * 0.5
	var z_front: float = wheelbase * 0.5 + 0.005 + r_w
	var z_rear: float = -(wheelbase * 0.5 - 0.005 + r_w + 0.010)
	var local_rect := Rect2(-w * 0.5, z_rear, w, z_front - z_rear)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _frame_ramp() -> Array:
	match frame_color_preset:
		1:
			return ["#121c34", "#1e3157", "#304c7e", "#4b6fa8"]
		2:
			return ["#15302c", "#234d46", "#377064", "#569686"]
		3:
			return ["#3d4552", "#5a6475", "#7e899c", "#a6b1c2"]
		_:
			# Tinh chỉnh V1 chống cháy nắng ACES ở góc lưng view_back, giữ đúng sắc xanh xám thép SPEC_ITEMS
			return ["#17232d", "#283c4b", "#3e596c", "#5b7a90"]


func _make_materials() -> Dictionary:
	var mats: Dictionary = {}
	mats["frame_paint"] = Kit._smat(11, _frame_ramp(), {
		"texel": 32.0, "rough": 0.44, "spec": 0.34, "bump": 0.03,
	})
	mats["basket_brown"] = Kit._smat(11, ["#231614", "#3b2621", "#573a30", "#765244"], {
		"texel": 32.0, "rough": 0.56, "spec": 0.28, "bump": 0.04,
	})
	mats["chrome_rim"] = Kit._smat(11, ["#3a4250", "#596375", "#7f8a9c", "#a9b3c3"], {
		"texel": 32.0, "rough": 0.38, "spec": 0.42, "bump": 0.02,
	})
	mats["spoke_steel"] = Kit._smat(11, ["#363e4c", "#525d6e", "#748091", "#9ba7b8"], {
		"texel": 32.0, "rough": 0.36, "spec": 0.44, "bump": 0.02,
	})
	mats["tire_rubber"] = Kit._smat(10, ["#101217", "#1b1e26", "#292e38", "#3c4250"], {
		"texel": 32.0, "rough": 0.84, "spec": 0.14, "bump": 0.09,
	})
	mats["saddle_leather"] = Kit._smat(11, ["#161011", "#261b1a", "#3b2b27", "#523d36"], {
		"texel": 32.0, "rough": 0.64, "spec": 0.20, "bump": 0.04,
	})
	mats["cushion_black"] = Kit._smat(11, ["#101318", "#1b2028", "#29303b", "#3b4350"], {
		"texel": 32.0, "rough": 0.66, "spec": 0.18, "bump": 0.04,
	})
	mats["cushion_piping"] = Kit._smat(11, ["#163228", "#24503f", "#37735a", "#529678"], {
		"texel": 32.0, "rough": 0.54, "spec": 0.28, "bump": 0.03,
	})
	mats["dark_metal"] = Kit._smat(11, ["#151820", "#242934", "#383f4e", "#50596a"], {
		"texel": 32.0, "rough": 0.48, "spec": 0.40, "bump": 0.04,
	})
	mats["grip_red"] = Kit._smat(11, ["#521319", "#821d23", "#b32c2f", "#d94742"], {
		"texel": 32.0, "rough": 0.50, "spec": 0.34, "bump": 0.04,
	})
	mats["reflector_red"] = Kit._smat(9, ["#541016", "#87181e", "#bd2625", "#e84a3c"], {
		"texel": 32.0, "rough": 0.24, "spec": 0.68, "bump": 0.04, "emissive": 0.08, "emit_color": Color(0.92, 0.20, 0.14),
	})
	mats["reflector_amber"] = Kit._smat(9, ["#61320e", "#965115", "#c97820", "#eda638"], {
		"texel": 32.0, "rough": 0.26, "spec": 0.64, "bump": 0.04, "emissive": 0.06, "emit_color": Color(0.95, 0.58, 0.16),
	})
	mats["headlamp_lens"] = Kit._smat(9, ["#4f5b6b", "#768599", "#a3b2c4", "#d6e0ec"], {
		"texel": 32.0, "rough": 0.20, "spec": 0.72, "bump": 0.02, "emissive": 0.05, "emit_color": Color(0.92, 0.90, 0.82),
	})
	return mats


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _make_materials()
	b.mats = mats

	var r_wheel: float = wheel_diameter * 0.5
	# Đặt tâm 2 bánh cân chuẩn để mép trước lốp trước (+0.860m) và đuôi chắn bùn sau (-0.860m) đối xứng tâm Z = 0.000 (tổng dài 1.720m)
	var z_front: float = wheelbase * 0.5 + 0.005
	var z_rear: float = z_front - wheelbase
	var c_front := Vector3(0.0, r_wheel, z_front)
	var c_rear := Vector3(0.0, r_wheel, z_rear)

	# Tọa độ khung sườn chính (tỉ lệ theo r_wheel & wheelbase)
	var p_bb := Vector3(0.0, maxf(0.24, r_wheel - 0.050), z_rear + wheelbase * 0.425)
	var p_sc := Vector3(0.0, r_wheel + 0.330, p_bb.z - 0.118)
	var p_ht_bot := Vector3(0.0, r_wheel + 0.286, z_front - 0.095)
	var p_ht_top := Vector3(0.0, r_wheel + 0.436, z_front - 0.144)
	var steer_dir: Vector3 = (p_ht_top - p_ht_bot).normalized()

	# 1. Hai bánh xe Ø 0.65m (lốp cao su đen chạm khít y = 0.0000, vành nhôm bạc, may-ơ, 20 nan hoa/bánh)
	_build_wheel(b, c_front, r_wheel, true)
	_build_wheel(b, c_rear, r_wheel, false)

	# 2. Chắn bùn (vè xe) nhôm/inox bạc ôm bánh trước & sau (vỏ cong dày 4.5mm kín mặt gầm 100%, chuẩn biên Z = ±0.860m)
	_build_fender(b, c_front, r_wheel, deg_to_rad(56.0), deg_to_rad(196.0), true)
	_build_fender(b, c_rear, r_wheel, deg_to_rad(28.0), deg_to_rad(165.0), false)

	# 3. Khung sườn đôi uốn mềm thanh mảnh + phuộc trước + phanh càng cua
	_build_step_through_frame(b, p_bb, p_sc, p_ht_bot, p_ht_top, c_rear)
	_build_front_fork_and_headset(b, p_ht_bot, p_ht_top, steer_dir, c_front)

	# 4. Pô-tăng, hộp đèn bầu dục bo tròn trên cổ xe, ghi-đông chữ U, tay nắm đen viền đỏ, 2 tay phanh, chuông & dây phanh
	_build_handlebars_and_controls(b, p_ht_top, steer_dir, p_ht_bot)

	# 5. Giỏ xe lưới thép sơn nâu đen phía trước (+Z) khép kín góc bo, nhìn xuyên thấu + thanh đỡ cổ phuộc
	if show_front_basket:
		_build_front_wire_basket(b, p_ht_bot, p_ht_top, steer_dir)

	# 6. Cọc yên, 2 lò xo xoắn ốc 3D liên tục dưới yên & yên người lái nâu đen bo khối 3D
	_build_main_saddle(b, p_sc)

	# 7. Khung baga sau, cặp phuộc lò xo xoắn ốc 3D liên tục, đệm yên sau chở cặp & đèn phản quang đỏ (-Z)
	_build_rear_carrier_and_reflector(b, p_sc, c_rear, r_wheel)

	# 8. Hệ truyền động bên phải người lái (-X): đĩa xích, líp, vòng dây xích khép kín, hộp chắn xích bo cong liền mạch & 2 bàn đạp
	_build_drivetrain_and_pedals(b, p_bb, c_rear)

	# 9. Chân chống đậu nhà xe bên trái người lái (+X) có lò xo xoắn & đế cao su chạm khít y = 0.0000
	_build_kickstand(b, c_rear)

	root.add_child(b.commit("XeDapHocSinhMesh", true))


# =============================================================================
# 1. BÁNH XE Ø 0.65m (LỐP ĐEN CHẠM ĐẤT CHÍNH XÁC Y = 0.0000, VÀNH BẠC, NAN HOA)
# =============================================================================

func _build_wheel(b: Builder, center: Vector3, r_outer: float, is_front: bool) -> void:
	var lo_tire := Color(0.74, 0.76, 0.80)
	var hi_tire := Color(0.95, 0.96, 0.98)
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)

	# Lốp cao su đen: ring_segs = 36 (chia hết cho 4, điểm i=0 tại góc -PI/2 hướng thẳng xuống -Y -> min_y = 0.0000)
	var r_tire_tube: float = 0.0165
	var r_tire_lat: float = 0.0205
	var r_tire_mid: float = r_outer - r_tire_tube
	_add_wheel_torus_yz(b, "tire_rubber", center, r_tire_mid, r_tire_tube, r_tire_lat, 36, 10, lo_tire, hi_tire)

	# Vành nhôm bạc (rim) lồng sát mép trong lốp + má phanh bên hông vành
	var r_rim_mid: float = r_outer - 0.0325
	var r_rim_rad: float = 0.0088
	var r_rim_lat: float = 0.0148
	_add_wheel_torus_yz(b, "chrome_rim", center, r_rim_mid, r_rim_rad, r_rim_lat, 36, 8, lo_chr, hi_chr)

	# Chân van bơm hơi nhỏ hướng vào tâm
	var valve_ang: float = deg_to_rad(-40.0 if is_front else 140.0)
	var v_dir := Vector3(0.0, sin(valve_ang), cos(valve_ang))
	_add_rod(b, "dark_metal", center + v_dir * (r_rim_mid - 0.006), center + v_dir * (r_rim_mid - 0.028), 0.0032, 6, lo_tire, hi_tire, true, true)

	# Trục bánh xe (axle), ống may-ơ (hub barrel), 2 mặt bích bắt nan hoa & đai ốc đầu trục
	var hub_half_x: float = 0.032 if is_front else 0.036
	var axle_half_x: float = 0.062 if is_front else 0.068
	_add_rod(b, "dark_metal", center + Vector3(-axle_half_x, 0.0, 0.0), center + Vector3(axle_half_x, 0.0, 0.0), 0.0055, 8, lo_chr, hi_chr, true, true)
	_add_rod(b, "chrome_rim", center + Vector3(-hub_half_x, 0.0, 0.0), center + Vector3(hub_half_x, 0.0, 0.0), 0.0135, 12, lo_chr, hi_chr, true, true)

	for side: float in [-1.0, 1.0]:
		var fx: float = side * (hub_half_x - 0.004)
		_add_rod(b, "chrome_rim", center + Vector3(fx - 0.0025, 0.0, 0.0), center + Vector3(fx + 0.0025, 0.0, 0.0), 0.025, 14, lo_chr, hi_chr, true, true)
		var nut_x: float = side * (axle_half_x - 0.006)
		_add_rod(b, "chrome_rim", center + Vector3(nut_x - 0.006, 0.0, 0.0), center + Vector3(nut_x + 0.006, 0.0, 0.0), 0.0105, 6, lo_chr, hi_chr, true, true)

	# 20 nan hoa mảnh đan chéo tiếp tuyến (10 nan bên trái +X, 10 nan bên phải -X)
	var spoke_per_side: int = 10
	var r_flange: float = 0.021
	var r_spoke_end: float = r_rim_mid - r_rim_rad + 0.002
	for side_idx: int in range(2):
		var side_sign: float = -1.0 if side_idx == 0 else 1.0
		var flange_x: float = side_sign * (hub_half_x - 0.004)
		var phase: float = 0.0 if side_idx == 0 else (PI / float(spoke_per_side))
		for k: int in range(spoke_per_side):
			var a_rim: float = phase + TAU * float(k) / float(spoke_per_side)
			var cross_shift: float = 0.48 if (k % 2 == 0) else -0.48
			var a_hub: float = a_rim + cross_shift
			var p_hub := center + Vector3(flange_x, sin(a_hub) * r_flange, cos(a_hub) * r_flange)
			var p_rim := center + Vector3(side_sign * 0.003, sin(a_rim) * r_spoke_end, cos(a_rim) * r_spoke_end)
			_add_rod(b, "spoke_steel", p_hub, p_rim, 0.0019, 4, lo_chr, hi_chr, false, false)

	# Tấm phản quang cam nhỏ gắn giữa nan hoa
	var ref_ang: float = deg_to_rad(35.0 if is_front else -145.0)
	var ref_pos := center + Vector3(0.0, sin(ref_ang) * (r_spoke_end * 0.64), cos(ref_ang) * (r_spoke_end * 0.64))
	var ref_xf := Transform3D(Basis(Vector3.RIGHT, -ref_ang), ref_pos)
	b.box("reflector_amber", ref_xf, Vector3(0.008, 0.020, 0.044), Color(0.88, 0.88, 0.90), Color(0.96, 0.96, 0.96), true)


# =============================================================================
# 2. CHẮN BÙN INOX/NHÔM BẠC ÔM BÁNH (VỎ VÒM KÍN 2 MẶT TRÊN & GẦM DƯỚI)
# =============================================================================

func _build_fender(b: Builder, center: Vector3, r_wheel: float, ang_start: float, ang_end: float, is_front: bool) -> void:
	var segs: int = 20
	var prof_cols: int = 4
	var r_in: float = r_wheel + 0.010
	var thick: float = 0.0045
	var half_w: float = 0.0265
	var dome_h: float = 0.0075

	var lo_chr := Color(0.66, 0.70, 0.76)
	var hi_chr := Color(0.84, 0.86, 0.90)

	var outer_grid: Array = []
	var inner_grid: Array = []
	var rad_dirs: Array[Vector3] = []

	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		var th: float = lerpf(ang_start, ang_end, t)
		var u_rad := Vector3(0.0, sin(th), cos(th)).normalized()
		rad_dirs.append(u_rad)

		var row_out: Array[Vector3] = []
		var row_in: Array[Vector3] = []
		for j: int in range(prof_cols + 1):
			var u_x: float = lerpf(-1.0, 1.0, float(j) / float(prof_cols))
			var x_off: float = u_x * half_w
			var arch: float = (1.0 - u_x * u_x) * dome_h
			row_in.append(center + u_rad * (r_in + arch) + Vector3(x_off, 0.0, 0.0))
			row_out.append(center + u_rad * (r_in + arch + thick) + Vector3(x_off, 0.0, 0.0))
		outer_grid.append(row_out)
		inner_grid.append(row_in)

	for i: int in range(segs):
		var ro0: Array = outer_grid[i]
		var ro1: Array = outer_grid[i + 1]
		var ri0: Array = inner_grid[i]
		var ri1: Array = inner_grid[i + 1]
		var ur_mid: Vector3 = (rad_dirs[i] + rad_dirs[i + 1]).normalized()
		var c_seg: Color = lo_chr.lerp(hi_chr, clampf(ur_mid.y * 0.5 + 0.5, 0.0, 1.0))

		for j: int in range(prof_cols):
			var u_xm: float = lerpf(-1.0, 1.0, (float(j) + 0.5) / float(prof_cols))
			var n_out: Vector3 = (ur_mid + Vector3(u_xm * 0.38, 0.0, 0.0)).normalized()
			var n_in: Vector3 = -n_out
			b.quad("chrome_rim", ro0[j], ro0[j + 1], ro1[j + 1], ro1[j], n_out, c_seg, hi_chr)
			b.quad("chrome_rim", ri0[j], ri1[j], ri1[j + 1], ri0[j + 1], n_in, lo_chr, c_seg)

		b.quad("chrome_rim", ri0[0], ro0[0], ro1[0], ri1[0], Vector3.LEFT, lo_chr, c_seg)
		b.quad("chrome_rim", ri0[prof_cols], ri1[prof_cols], ro1[prof_cols], ro0[prof_cols], Vector3.RIGHT, lo_chr, c_seg)

	for end_idx: int in [0, segs]:
		var ro_e: Array = outer_grid[end_idx]
		var ri_e: Array = inner_grid[end_idx]
		var th_e: float = ang_start if end_idx == 0 else ang_end
		var tang_e := Vector3(0.0, cos(th_e), -sin(th_e)).normalized()
		var n_cap: Vector3 = -tang_e if end_idx == 0 else tang_e
		for j: int in range(prof_cols):
			b.quad("chrome_rim", ri_e[j], ri_e[j + 1], ro_e[j + 1], ro_e[j], n_cap, lo_chr, hi_chr)

	# Đũa sắt mạ bạc chống chắn bùn nối về hai bên trục bánh + đai ôm chắn bùn
	var stay_angles: Array[float] = [lerpf(ang_start, ang_end, 0.24), lerpf(ang_start, ang_end, 0.82)]
	var axle_x: float = 0.050 if is_front else 0.055
	for st_ang: float in stay_angles:
		var u_st := Vector3(0.0, sin(st_ang), cos(st_ang))
		for side: float in [-1.0, 1.0]:
			var p_axle := center + Vector3(side * axle_x, 0.0, 0.0)
			var p_edge := center + u_st * (r_in + thick + 0.002) + Vector3(side * (half_w + 0.002), 0.0, 0.0)
			_add_rod(b, "spoke_steel", p_axle, p_edge, 0.0025, 6, lo_chr, hi_chr, true, true)

	# Yếm chắn bùn cao su đen ở đuôi dưới chắn bùn trước & chắn bùn sau
	var u_tail := Vector3(0.0, sin(ang_end), cos(ang_end))
	var flap_top := center + u_tail * (r_in + 0.003)
	if is_front:
		var flap_xf := Transform3D(Basis(Vector3.RIGHT, 0.22), flap_top + Vector3(0.0, -0.025, -0.005))
		b.box("tire_rubber", flap_xf, Vector3(0.052, 0.050, 0.005), Color(0.76, 0.78, 0.82), Color(0.94, 0.94, 0.96), true)
	else:
		var r_flap_xf := Transform3D(Basis(Vector3.RIGHT, -0.14), flap_top + Vector3(0.0, -0.022, 0.003))
		b.box("tire_rubber", r_flap_xf, Vector3(0.052, 0.044, 0.005), Color(0.76, 0.78, 0.82), Color(0.94, 0.94, 0.96), true)


# =============================================================================
# 3. KHUNG SƯỜN ĐÔI UỐN MỀM THANH MẢNH & PHUỘC TRƯỚC
# =============================================================================

func _build_step_through_frame(b: Builder, p_bb: Vector3, p_sc: Vector3, p_ht_bot: Vector3, p_ht_top: Vector3, c_rear: Vector3) -> void:
	var lo_fr := Color(0.70, 0.74, 0.80)
	var hi_fr := Color(0.86, 0.89, 0.92)
	var lo_chr := Color(0.72, 0.76, 0.82)
	var hi_chr := Color(0.90, 0.91, 0.94)

	# Ổ trục giữa (Bottom Bracket Shell) dọc trục X
	_add_rod(b, "frame_paint", p_bb + Vector3(-0.036, 0.0, 0.0), p_bb + Vector3(0.036, 0.0, 0.0), 0.023, 12, lo_fr, hi_fr, true, true)

	# Ống đứng đỡ yên (Seat Tube) + khóa siết cốt yên
	_add_rod(b, "frame_paint", p_bb, p_sc, 0.0155, 10, lo_fr, hi_fr, false, true)
	var seat_axis: Vector3 = (p_sc - p_bb).normalized()
	_add_rod(b, "dark_metal", p_sc - seat_axis * 0.010, p_sc + seat_axis * 0.016, 0.0185, 10, lo_chr, hi_chr, true, true)
	_add_rod(b, "chrome_rim", p_sc + Vector3(0.016, 0.004, 0.0), p_sc + Vector3(0.034, 0.004, -0.022), 0.0038, 6, lo_chr, hi_chr, true, true)

	# Ống cổ phuộc trước (Head Tube)
	_add_rod(b, "frame_paint", p_ht_bot, p_ht_top, 0.0188, 12, lo_fr, hi_fr, true, true)

	# Ống sườn dưới uốn cong mềm (Lower Curved Step-Through Tube)
	var ht_axis: Vector3 = (p_ht_top - p_ht_bot).normalized()
	var p_low_start: Vector3 = p_ht_bot + ht_axis * 0.028
	var low_pts: Array[Vector3] = [
		p_low_start,
		p_low_start.lerp(p_bb, 0.22) + Vector3(0.0, -0.042, -0.008),
		p_low_start.lerp(p_bb, 0.48) + Vector3(0.0, -0.078, -0.012),
		p_low_start.lerp(p_bb, 0.75) + Vector3(0.0, -0.052, -0.007),
		p_bb + Vector3(0.0, 0.006, 0.008),
	]
	_add_tube_chain(b, "frame_paint", low_pts, 0.0140, 10, lo_fr, hi_fr, false, false)

	# Ống sườn trên song song thanh mảnh (Upper Twin Step-Through Tube)
	var p_up_start: Vector3 = p_ht_top - ht_axis * 0.032
	var p_up_end: Vector3 = p_bb.lerp(p_sc, 0.32)
	var up_pts: Array[Vector3] = [
		p_up_start,
		p_up_start.lerp(p_up_end, 0.24) + Vector3(0.0, -0.056, -0.006),
		p_up_start.lerp(p_up_end, 0.52) + Vector3(0.0, -0.092, -0.010),
		p_up_start.lerp(p_up_end, 0.78) + Vector3(0.0, -0.054, -0.005),
		p_up_end,
	]
	_add_tube_chain(b, "frame_paint", up_pts, 0.0118, 10, lo_fr, hi_fr, false, false)

	# 2 thanh giằng ngắn hàn nối giữa cặp ống sườn đôi
	for t_gusset: float in [0.28, 0.64]:
		var idx_f: float = t_gusset * float(low_pts.size() - 1)
		var i0: int = clampi(int(floorf(idx_f)), 0, low_pts.size() - 2)
		var frac: float = idx_f - float(i0)
		var g_a: Vector3 = low_pts[i0].lerp(low_pts[i0 + 1], frac)
		var g_b: Vector3 = up_pts[i0].lerp(up_pts[i0 + 1], frac)
		_add_rod(b, "frame_paint", g_a, g_b, 0.0085, 8, lo_fr, hi_fr, false, false)

	# Tam giác càng sau: Chainstays & Seatstays + bản mã trục bánh sau
	var p_sc_join: Vector3 = p_bb.lerp(p_sc, 0.92)
	for side: float in [-1.0, 1.0]:
		var drop_p := c_rear + Vector3(side * 0.048, 0.0, 0.004)
		var cs_pts: Array[Vector3] = [
			p_bb + Vector3(side * 0.026, -0.002, -0.010),
			p_bb.lerp(drop_p, 0.35) + Vector3(side * 0.012, 0.0, 0.0),
			drop_p + Vector3(0.0, -0.004, 0.016),
		]
		_add_tube_chain(b, "frame_paint", cs_pts, 0.0102, 8, lo_fr, hi_fr, false, true)

		var ss_pts: Array[Vector3] = [
			p_sc_join + Vector3(side * 0.014, 0.0, -0.006),
			p_sc_join.lerp(drop_p, 0.50) + Vector3(side * 0.005, 0.006, 0.0),
			drop_p + Vector3(0.0, 0.010, 0.012),
		]
		_add_tube_chain(b, "frame_paint", ss_pts, 0.0090, 8, lo_fr, hi_fr, false, true)

		b.box("frame_paint", Transform3D(Basis.IDENTITY, drop_p + Vector3(0.0, 0.003, 0.008)), Vector3(0.008, 0.030, 0.036), lo_fr, hi_fr, true)

	# Cầu giằng càng sau + ổ khóa càng tròn truyền thống
	var p_bridge_l := p_sc_join.lerp(c_rear + Vector3(0.048, 0.0, 0.0), 0.34)
	var p_bridge_r := p_sc_join.lerp(c_rear + Vector3(-0.048, 0.0, 0.0), 0.34)
	_add_rod(b, "frame_paint", p_bridge_r, p_bridge_l, 0.0075, 8, lo_fr, hi_fr, false, false)
	var lock_c: Vector3 = (p_bridge_l + p_bridge_r) * 0.5 + Vector3(0.0, -0.014, -0.006)
	b.box("dark_metal", Transform3D(Basis(Vector3.RIGHT, 0.48), lock_c), Vector3(0.082, 0.022, 0.018), lo_chr, hi_chr, true)


func _build_front_fork_and_headset(b: Builder, p_ht_bot: Vector3, p_ht_top: Vector3, steer_dir: Vector3, c_front: Vector3) -> void:
	var lo_fr := Color(0.70, 0.74, 0.80)
	var hi_fr := Color(0.86, 0.89, 0.92)
	var lo_chr := Color(0.72, 0.76, 0.82)
	var hi_chr := Color(0.90, 0.91, 0.94)

	_add_rod(b, "chrome_rim", p_ht_bot - steer_dir * 0.014, p_ht_bot + steer_dir * 0.004, 0.0215, 12, lo_chr, hi_chr, true, true)
	_add_rod(b, "chrome_rim", p_ht_top - steer_dir * 0.004, p_ht_top + steer_dir * 0.018, 0.0210, 12, lo_chr, hi_chr, true, true)

	var crown_c: Vector3 = p_ht_bot - steer_dir * 0.022
	var fork_x: float = 0.045
	_add_rod(b, "frame_paint", crown_c + Vector3(-fork_x, 0.0, 0.0), crown_c + Vector3(fork_x, 0.0, 0.0), 0.0145, 10, lo_fr, hi_fr, true, true)

	var steer_fwd: Vector3 = Vector3.BACK - steer_dir * Vector3.BACK.dot(steer_dir)
	if steer_fwd.length_squared() < 1e-6:
		steer_fwd = Vector3.BACK
	steer_fwd = steer_fwd.normalized()

	for side: float in [-1.0, 1.0]:
		var f_top := crown_c + Vector3(side * fork_x, -0.004, 0.0)
		var f_end := c_front + Vector3(side * 0.045, 0.0, 0.0)
		var f_pts: Array[Vector3] = [
			f_top,
			f_top.lerp(f_end, 0.36) - steer_fwd * 0.006,
			f_top.lerp(f_end, 0.72) + steer_fwd * 0.008,
			f_end,
		]
		var f_rads: Array[float] = [0.0130, 0.0118, 0.0102, 0.0086]
		_add_tapered_tube_chain(b, "frame_paint", f_pts, f_rads, 10, lo_fr, hi_fr, true, true)
		b.box("frame_paint", Transform3D(Basis.IDENTITY, f_end + Vector3(0.0, 0.002, -0.002)), Vector3(0.007, 0.024, 0.024), lo_fr, hi_fr, true)

	var cal_c: Vector3 = crown_c + Vector3(0.0, -0.018, 0.024)
	b.box("chrome_rim", Transform3D(Basis.IDENTITY, cal_c), Vector3(0.068, 0.020, 0.015), lo_chr, hi_chr, true)
	for side: float in [-1.0, 1.0]:
		b.box("tire_rubber", Transform3D(Basis.IDENTITY, cal_c + Vector3(side * 0.024, -0.022, -0.004)), Vector3(0.010, 0.014, 0.026), Color(0.76, 0.78, 0.82), Color(0.94, 0.94, 0.96), true)


# =============================================================================
# 4. PÔ-TĂNG, BẦU ĐÈN BO TRÒN TRÊN CỔ, GHI-ĐÔNG CHỮ U, TAY NẮM ĐEN VIỀN ĐỎ
# =============================================================================

func _build_handlebars_and_controls(b: Builder, p_ht_top: Vector3, steer_dir: Vector3, p_ht_bot: Vector3) -> void:
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)
	var lo_dk := Color(0.74, 0.76, 0.80)
	var hi_dk := Color(0.94, 0.95, 0.96)

	var hb_half_w: float = handlebar_width * 0.5
	var grip_r: float = 0.0155
	var y_top_grip: float = handlebar_height - grip_r

	# Trục pô-tăng inox (Quill Stem) nhô lên từ chén cổ trên
	var stem_h: float = maxf(0.09, (y_top_grip - 0.088) - p_ht_top.y)
	var p_stem_top: Vector3 = p_ht_top + steer_dir * (stem_h / maxf(0.7, steer_dir.y))
	_add_rod(b, "chrome_rim", p_ht_top + steer_dir * 0.010, p_stem_top, 0.0125, 10, lo_chr, hi_chr, false, true)

	# Đầu vươn pô-tăng chữ L hướng về +Z kẹp giữa ghi-đông
	var p_clamp: Vector3 = p_stem_top + Vector3(0.0, 0.008, 0.036)
	_add_rod(b, "chrome_rim", p_stem_top, p_clamp, 0.0140, 10, lo_chr, hi_chr, true, true)
	_add_rod(b, "chrome_rim", p_clamp + Vector3(-0.024, 0.0, 0.0), p_clamp + Vector3(0.024, 0.0, 0.0), 0.0155, 10, lo_chr, hi_chr, true, true)

	# Bầu cụm đèn/đồng hồ đen BO TRÒN MỀM MẠI gắn trên cổ pô-tăng đúng ảnh thực địa IMG_5256 (thay hộp gạch vuông V0)
	var pod_c: Vector3 = p_clamp + Vector3(0.0, 0.024, 0.006)
	var pod_tilt := Basis(Vector3.RIGHT, deg_to_rad(-18.0))
	var pod_xf := Transform3D(pod_tilt, pod_c)
	var pod_slices: Array = [
		[-0.036, 0.028, 0.032, 0.004],
		[-0.020, 0.041, 0.042, 0.000],
		[0.004, 0.044, 0.044, 0.000],
		[0.024, 0.040, 0.040, 0.002],
		[0.035, 0.032, 0.034, 0.006],
	]
	_build_lofted_cushion_xf(b, "dark_metal", pod_xf, pod_slices, lo_dk, hi_dk)
	# Kính đèn pha bo vát phía trước +Z
	b.box("headlamp_lens", Transform3D(pod_tilt, pod_c + (pod_tilt * Vector3(0.0, 0.020, 0.034))), Vector3(0.052, 0.020, 0.005), Color(0.88, 0.90, 0.94), Color.WHITE, true)
	# Chân pát sắt nối bầu đèn xuống kẹp pô-tăng
	b.box("dark_metal", Transform3D(pod_tilt, pod_c + (pod_tilt * Vector3(0.0, -0.004, -0.004))), Vector3(0.034, 0.014, 0.026), lo_dk, hi_dk, true)

	# Ghi-đông chữ U / cánh én mạ crôm đối xứng 2 bên + tay nắm cao su đen phối gờ đỏ (IMG_5256)
	var grip_len: float = 0.104
	for side: float in [-1.0, 1.0]:
		var p_grip_end := Vector3(side * (hb_half_w - 0.0145), y_top_grip - 0.007, p_clamp.z - 0.094)
		var p_grip_start := Vector3(side * (hb_half_w - 0.0775), y_top_grip - 0.001, p_clamp.z - 0.018)
		var hb_pts: Array[Vector3] = [
			p_clamp + Vector3(side * 0.018, 0.0, 0.0),
			p_clamp + Vector3(side * (hb_half_w * 0.28), 0.016, 0.010),
			p_clamp + Vector3(side * (hb_half_w * 0.48), 0.056, 0.018),
			Vector3(side * (hb_half_w - 0.098), y_top_grip - 0.003, p_clamp.z + 0.006),
			p_grip_start,
			p_grip_end,
		]
		_add_tube_chain(b, "chrome_rim", hb_pts, 0.0110, 10, lo_chr, hi_chr, false, true)

		var grip_dir: Vector3 = (p_grip_end - p_grip_start).normalized()
		var g0: Vector3 = p_grip_end - grip_dir * grip_len
		var g1: Vector3 = p_grip_end + grip_dir * 0.004
		_add_rod(b, "tire_rubber", g0, g1, grip_r, 10, lo_dk, hi_dk, true, true)
		_add_rod(b, "grip_red", g0, g0 + grip_dir * 0.014, grip_r + 0.0008, 10, lo_dk, hi_dk, true, true)
		_add_rod(b, "grip_red", g1 - grip_dir * 0.012, g1 - grip_dir * 0.002, grip_r + 0.0008, 10, lo_dk, hi_dk, true, true)

		# Cùm bắt tay phanh & cần phanh nhôm hướng ra phía trước tay nắm
		var p_brk_clamp: Vector3 = g0 - grip_dir * 0.012
		_add_rod(b, "dark_metal", p_brk_clamp - grip_dir * 0.008, p_brk_clamp + grip_dir * 0.008, 0.0150, 8, lo_dk, hi_dk, true, true)
		var lev_tip: Vector3 = p_grip_end + Vector3(side * -0.008, -0.022, 0.042)
		var lev_root: Vector3 = p_brk_clamp + Vector3(0.0, -0.008, 0.022)
		_add_rod(b, "chrome_rim", lev_root, lev_tip, 0.0040, 6, lo_chr, hi_chr, true, true)

		# Dây phanh đen uốn vòng tự nhiên từ cùm phanh xuống cổ phuộc
		var cab_pts: Array[Vector3] = [
			lev_root + Vector3(side * -0.010, -0.004, 0.010),
			p_clamp + Vector3(side * 0.082, -0.044, 0.048),
			p_ht_top + Vector3(side * 0.034, -0.024, 0.034),
			p_ht_bot + Vector3(side * 0.014, 0.012, 0.024),
		]
		_add_tube_chain(b, "tire_rubber", cab_pts, 0.0023, 5, lo_dk, hi_dk, true, true)

	# Chuông xe đạp tròn mạ bạc nhỏ bên tay trái (+X)
	var bell_pos: Vector3 = p_clamp + Vector3(hb_half_w * 0.34, 0.040, 0.012)
	_add_rod(b, "chrome_rim", bell_pos + Vector3(0.0, -0.004, 0.0), bell_pos + Vector3(0.0, 0.015, 0.0), 0.017, 10, lo_chr, hi_chr, true, true)


# =============================================================================
# 5. GIỎ XE ĐAN LƯỚI THÉP SƠN NÂU ĐEN KHÉP KÍN MƯỢT (0.32 x 0.24 x 0.24 m)
# =============================================================================

func _build_front_wire_basket(b: Builder, p_ht_bot: Vector3, p_ht_top: Vector3, steer_dir: Vector3) -> void:
	var lo_bsk := Color(0.72, 0.70, 0.72)
	var hi_bsk := Color(0.92, 0.90, 0.90)
	var lo_dk := Color(0.74, 0.76, 0.80)
	var hi_dk := Color(0.94, 0.95, 0.96)
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)

	var bsk_tilt := Basis(Vector3.RIGHT, deg_to_rad(-7.0))
	var bsk_base_origin: Vector3 = p_ht_bot + Vector3(0.0, 0.042, 0.142)
	var bsk_xf := Transform3D(bsk_tilt, bsk_base_origin)

	var h_bsk: float = 0.236
	var top_wx: float = 0.326
	var top_dz: float = 0.240
	var bot_wx: float = 0.246
	var bot_dz: float = 0.176
	var corner_r: float = 0.034

	# 5 vành thép ngang bo tròn 4 góc KHÉP KÍN 360° không vết nối (_add_tube_loop)
	var tier_fracs: Array[float] = [0.0, 0.25, 0.50, 0.75, 1.0]
	for t_idx: int in range(tier_fracs.size()):
		var tf: float = tier_fracs[t_idx]
		var wx: float = lerpf(bot_wx, top_wx, tf)
		var dz: float = lerpf(bot_dz, top_dz, tf)
		var y_loc: float = tf * h_bsk
		var wire_r: float = 0.0050 if t_idx == tier_fracs.size() - 1 else (0.0038 if t_idx == 0 else 0.0026)
		var ring_pts: Array[Vector3] = _rounded_rect_open_pts_3d(bsk_xf, wx, dz, y_loc, corner_r, 4)
		_add_tube_loop(b, "basket_brown", ring_pts, wire_r, 6, lo_bsk, hi_bsk)

	# 9 nan lưới đứng mặt trước-đáy-sau + 6 nan lưới mặt hông-đáy-hông tạo mắt lưới sắt mảnh chuẩn IMG_5256
	var n_front_bars: int = 9
	for k: int in range(n_front_bars):
		var u: float = lerpf(-0.41, 0.41, float(k) / float(n_front_bars - 1))
		var p_top_f: Vector3 = bsk_xf * Vector3(u * top_wx, h_bsk, top_dz * 0.5)
		var p_bot_f: Vector3 = bsk_xf * Vector3(u * bot_wx, 0.0, bot_dz * 0.5)
		var p_bot_b: Vector3 = bsk_xf * Vector3(u * bot_wx, 0.0, -bot_dz * 0.5)
		var p_top_b: Vector3 = bsk_xf * Vector3(u * top_wx, h_bsk, -top_dz * 0.5)
		var u_bar_pts: Array[Vector3] = [p_top_f, p_bot_f, p_bot_b, p_top_b]
		_add_tube_chain(b, "basket_brown", u_bar_pts, 0.0021, 5, lo_bsk, hi_bsk, true, true)

	var n_side_bars: int = 6
	for k: int in range(n_side_bars):
		var v: float = lerpf(-0.37, 0.37, float(k) / float(n_side_bars - 1))
		var p_top_l: Vector3 = bsk_xf * Vector3(top_wx * 0.5, h_bsk, v * top_dz)
		var p_bot_l: Vector3 = bsk_xf * Vector3(bot_wx * 0.5, 0.0, v * bot_dz)
		var p_bot_r: Vector3 = bsk_xf * Vector3(-bot_wx * 0.5, 0.0, v * bot_dz)
		var p_top_r: Vector3 = bsk_xf * Vector3(-top_wx * 0.5, h_bsk, v * top_dz)
		var side_bar_pts: Array[Vector3] = [p_top_l, p_bot_l, p_bot_r, p_top_r]
		_add_tube_chain(b, "basket_brown", side_bar_pts, 0.0021, 5, lo_bsk, hi_bsk, true, true)

	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var c_top: Vector3 = bsk_xf * Vector3(sx * (top_wx * 0.5 - 0.011), h_bsk, sz * (top_dz * 0.5 - 0.011))
			var c_bot: Vector3 = bsk_xf * Vector3(sx * (bot_wx * 0.5 - 0.009), 0.0, sz * (bot_dz * 0.5 - 0.009))
			_add_rod(b, "basket_brown", c_bot, c_top, 0.0028, 5, lo_bsk, hi_bsk, true, true)

	# Bát sắt đen kẹp lưng giỏ vào cổ pô-tăng (IMG_5256)
	var clamp_back: Vector3 = bsk_xf * Vector3(0.0, h_bsk * 0.62, -lerpf(bot_dz, top_dz, 0.62) * 0.5)
	var neck_target: Vector3 = p_ht_top + steer_dir * 0.018
	b.box("dark_metal", Transform3D(bsk_tilt, clamp_back), Vector3(0.058, 0.052, 0.010), lo_dk, hi_dk, true)
	for side: float in [-1.0, 1.0]:
		_add_rod(b, "dark_metal", clamp_back + Vector3(side * 0.018, 0.0, -0.004), neck_target + Vector3(side * 0.014, 0.0, 0.0), 0.0042, 6, lo_dk, hi_dk, true, true)

	# Thanh chống chữ V mạ bạc đỡ đáy giỏ từ vai phuộc trước
	var crown_anchor: Vector3 = p_ht_bot + Vector3(0.0, -0.014, 0.014)
	var bsk_floor_bar: Vector3 = bsk_xf * Vector3(0.0, -0.004, 0.015)
	b.box("dark_metal", Transform3D(bsk_tilt, bsk_floor_bar), Vector3(0.112, 0.007, 0.024), lo_dk, hi_dk, true)
	for side: float in [-1.0, 1.0]:
		var stay_pts: Array[Vector3] = [
			crown_anchor + Vector3(side * 0.018, 0.0, 0.0),
			crown_anchor.lerp(bsk_floor_bar, 0.55) + Vector3(side * 0.028, -0.014, 0.010),
			bsk_floor_bar + Vector3(side * 0.042, -0.002, 0.0),
		]
		_add_tube_chain(b, "chrome_rim", stay_pts, 0.0045, 6, lo_chr, hi_chr, true, true)


# =============================================================================
# 6. CỌC YÊN, CẶP LÒ XO XOẮN ỐC 3D LIÊN TỤC & YÊN XE NÂU ĐEN ERGONOMIC
# =============================================================================

func _build_main_saddle(b: Builder, p_sc: Vector3) -> void:
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)
	var lo_sad := Color(0.72, 0.70, 0.74)
	var hi_sad := Color(0.95, 0.94, 0.94)

	var p_post_top: Vector3 = p_sc + Vector3(0.0, 0.115, -0.032)
	_add_rod(b, "chrome_rim", p_sc - Vector3(0.0, 0.015, -0.004), p_post_top, 0.0128, 10, lo_chr, hi_chr, false, true)

	# Gọng thép đỡ yên + 2 lò xo xoắn ốc 3D LIÊN TỤC dưới đuôi yên (0 vòng lơ lửng)
	var p_rail_front: Vector3 = p_post_top + Vector3(0.0, 0.018, 0.072)
	for side: float in [-1.0, 1.0]:
		var sp_bot: Vector3 = p_post_top + Vector3(side * 0.046, -0.004, -0.036)
		var sp_top: Vector3 = sp_bot + Vector3(0.0, 0.038, 0.0)
		_add_rod(b, "dark_metal", p_post_top, sp_bot, 0.0042, 6, lo_chr, hi_chr, true, true)
		_add_rod(b, "dark_metal", sp_bot, p_rail_front, 0.0038, 6, lo_chr, hi_chr, true, true)
		_add_rod(b, "dark_metal", sp_bot, sp_top, 0.0045, 6, lo_chr, hi_chr, true, true)
		_add_helix_coil(b, "chrome_rim", sp_bot + Vector3(0.0, 0.003, 0.0), sp_top - Vector3(0.0, 0.003, 0.0), 0.0135, 0.0028, 4.5, 8, lo_chr, hi_chr)

	var sad_base_y: float = p_post_top.y + 0.028
	var sad_slices: Array = [
		[-0.088, 0.056, 0.034, 0.006],
		[-0.072, 0.088, 0.044, 0.002],
		[-0.042, 0.095, 0.046, 0.000],
		[-0.005, 0.068, 0.042, 0.003],
		[0.036, 0.038, 0.038, 0.006],
		[0.078, 0.024, 0.035, 0.009],
		[0.104, 0.015, 0.026, 0.012],
	]
	_build_lofted_cushion_xf(b, "saddle_leather", Transform3D(Basis.IDENTITY, Vector3(0.0, sad_base_y, p_post_top.z)), sad_slices, lo_sad, hi_sad)


# =============================================================================
# 7. BAGA CHỞ CẶP SAU, CẶP PHUỘC LÒ XO XOẮN ỐC LIÊN TỤC, ĐỆM YÊN SAU & ĐÈN ĐỎ
# =============================================================================

func _build_rear_carrier_and_reflector(b: Builder, p_sc: Vector3, c_rear: Vector3, r_wheel: float) -> void:
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)
	var lo_dk := Color(0.74, 0.76, 0.80)
	var hi_dk := Color(0.94, 0.95, 0.96)

	var rack_y: float = r_wheel + 0.372
	var z_rack_front: float = p_sc.z - 0.030
	var z_rack_rear: float = c_rear.z - 0.202
	var rack_hw: float = 0.072

	var rack_loop: Array[Vector3] = [
		Vector3(-0.022, p_sc.y - 0.012, p_sc.z - 0.006),
		Vector3(-rack_hw, rack_y, z_rack_front - 0.035),
		Vector3(-rack_hw, rack_y, z_rack_rear + 0.022),
		Vector3(-rack_hw * 0.72, rack_y + 0.010, z_rack_rear),
		Vector3(rack_hw * 0.72, rack_y + 0.010, z_rack_rear),
		Vector3(rack_hw, rack_y, z_rack_rear + 0.022),
		Vector3(rack_hw, rack_y, z_rack_front - 0.035),
		Vector3(0.022, p_sc.y - 0.012, p_sc.z - 0.006),
	]
	_add_tube_chain(b, "chrome_rim", rack_loop, 0.0065, 8, lo_chr, hi_chr, true, true)

	for z_cross_t: float in [0.18, 0.52, 0.86]:
		var zc: float = lerpf(z_rack_front - 0.035, z_rack_rear + 0.025, z_cross_t)
		_add_rod(b, "chrome_rim", Vector3(-rack_hw, rack_y, zc), Vector3(rack_hw, rack_y, zc), 0.0052, 6, lo_chr, hi_chr, false, false)

	# Hai trụ giảm xóc lò xo xoắn ốc 3D LIÊN TỤC nối baga xuống trục bánh sau (khử hoàn toàn 6 vòng tròn rời V0, chuẩn IMG_5256!)
	for side: float in [-1.0, 1.0]:
		var p_top_st := Vector3(side * (rack_hw - 0.004), rack_y - 0.004, c_rear.z - 0.032)
		var p_bot_st := c_rear + Vector3(side * 0.054, 0.012, -0.006)
		_add_rod(b, "chrome_rim", p_bot_st, p_top_st, 0.0062, 8, lo_chr, hi_chr, true, true)

		var p_coil_a: Vector3 = p_bot_st.lerp(p_top_st, 0.24)
		var p_coil_b: Vector3 = p_bot_st.lerp(p_top_st, 0.68)
		# Chén chặn lò xo dưới & ống ty phuộc trên
		_add_rod(b, "dark_metal", p_coil_a - (p_top_st - p_bot_st).normalized() * 0.010, p_coil_a + (p_top_st - p_bot_st).normalized() * 0.005, 0.0142, 10, lo_dk, hi_dk, true, true)
		_add_rod(b, "chrome_rim", p_coil_b - (p_top_st - p_bot_st).normalized() * 0.005, p_coil_b + (p_top_st - p_bot_st).normalized() * 0.016, 0.0145, 10, lo_chr, hi_chr, true, true)
		# Lò xo xoắn ốc 3D liên tục 6.5 vòng ôm ty phuộc
		_add_helix_coil(b, "dark_metal", p_coil_a, p_coil_b, 0.0128, 0.0033, 6.5, 8, lo_dk, hi_dk)

		# Gác chân nhỏ gấp gọn cho người ngồi sau
		_add_rod(b, "dark_metal", c_rear + Vector3(side * 0.056, -0.012, 0.025), c_rear + Vector3(side * 0.104, -0.012, 0.025), 0.0075, 8, lo_dk, hi_dk, true, true)

	# Đệm yên sau bọc da đen dày êm + đường chỉ viền xanh lục đậm khép kín 360° (IMG_5256)
	if show_rear_cushion:
		var cush_z_mid: float = (z_rack_front - 0.035 + z_rack_rear + 0.025) * 0.5
		var cush_len: float = absf((z_rack_front - 0.035) - (z_rack_rear + 0.025))
		var hl: float = cush_len * 0.5
		var cush_slices: Array = [
			[-hl, 0.058, 0.042, 0.004],
			[-hl + 0.024, 0.076, 0.050, 0.000],
			[0.0, 0.078, 0.052, 0.000],
			[hl - 0.024, 0.074, 0.048, 0.000],
			[hl, 0.056, 0.038, 0.004],
		]
		_build_lofted_cushion_xf(b, "cushion_black", Transform3D(Basis.IDENTITY, Vector3(0.0, rack_y + 0.004, cush_z_mid)), cush_slices, lo_dk, hi_dk)

		var pipe_xf := Transform3D(Basis.IDENTITY, Vector3(0.0, rack_y + 0.044, cush_z_mid))
		var pipe_pts: Array[Vector3] = _rounded_rect_open_pts_3d(pipe_xf, 0.154, cush_len - 0.014, 0.0, 0.024, 4)
		_add_tube_loop(b, "cushion_piping", pipe_pts, 0.0031, 6, Color(0.80, 0.86, 0.84), Color(0.94, 0.96, 0.95))

	# Đèn phản quang đỏ cam hình chữ nhật gắn pát sắt đen sau đuôi baga (-Z, IMG_5256)
	var ref_z: float = z_rack_rear - 0.008
	var ref_y: float = rack_y - 0.030
	b.box("dark_metal", Transform3D(Basis.IDENTITY, Vector3(0.0, ref_y + 0.016, ref_z + 0.008)), Vector3(0.050, 0.040, 0.010), lo_dk, hi_dk, true)
	b.box("dark_metal", Transform3D(Basis.IDENTITY, Vector3(0.0, ref_y, ref_z)), Vector3(0.082, 0.038, 0.010), lo_dk, hi_dk, true)
	b.box("reflector_red", Transform3D(Basis.IDENTITY, Vector3(0.0, ref_y, ref_z - 0.0055)), Vector3(0.074, 0.030, 0.005), Color(0.90, 0.88, 0.88), Color.WHITE, true)


# =============================================================================
# 8. ĐÙI ĐĨA, VÒNG XÍCH KHÉP KÍN, HỘP CHẮN XÍCH PISTOL LIỀN KHỐI (-X) & BÀN ĐẠP
# =============================================================================

func _build_drivetrain_and_pedals(b: Builder, p_bb: Vector3, c_rear: Vector3) -> void:
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)
	var lo_dk := Color(0.70, 0.72, 0.76)
	var hi_dk := Color(0.92, 0.93, 0.95)
	var lo_fr := Color(0.70, 0.74, 0.80)
	var hi_fr := Color(0.86, 0.89, 0.92)

	var chain_x: float = -0.044
	var r_ring: float = 0.076
	var r_cog: float = 0.033

	var c_ring := Vector3(chain_x, p_bb.y, p_bb.z)
	var c_cog := Vector3(chain_x, c_rear.y, c_rear.z)
	_add_wheel_torus_yz(b, "chrome_rim", c_ring, r_ring - 0.005, 0.005, 0.0026, 24, 6, lo_chr, hi_chr)
	for sp_k: int in range(5):
		var a_sp: float = TAU * float(sp_k) / 5.0
		var p_spoke_end := c_ring + Vector3(0.0, sin(a_sp) * (r_ring - 0.007), cos(a_sp) * (r_ring - 0.007))
		_add_rod(b, "chrome_rim", c_ring, p_spoke_end, 0.0046, 6, lo_chr, hi_chr, false, false)

	_add_rod(b, "dark_metal", c_cog + Vector3(-0.004, 0.0, 0.0), c_cog + Vector3(0.005, 0.0, 0.0), r_cog, 16, lo_dk, hi_dk, true, true)

	# Vòng dây xích KHÉP KÍN 360° ôm trọn nửa trước đĩa xích và nửa sau líp sau
	var chain_loop_pts: Array[Vector3] = []
	for i: int in range(9):
		var ang_f: float = lerpf(-PI * 0.52, PI * 0.52, float(i) / 8.0)
		chain_loop_pts.append(c_ring + Vector3(0.0, sin(ang_f) * (r_ring - 0.001), cos(ang_f) * (r_ring - 0.001)))
	for i: int in range(7):
		var ang_r: float = lerpf(PI * 0.52, PI * 1.48, float(i) / 6.0)
		chain_loop_pts.append(c_cog + Vector3(0.0, sin(ang_r) * (r_cog - 0.001), cos(ang_r) * (r_cog - 0.001)))
	_add_tube_loop(b, "dark_metal", chain_loop_pts, 0.0038, 6, lo_dk, hi_dk)

	# Hộp chắn xích dáng pistol (cánh chim) bo cong liền mạch kiểu xe đạp mini học sinh (0 bậc gãy vuông)
	if show_chain_guard:
		_build_sculpted_chain_guard(b, p_bb, c_rear, r_ring, r_cog, lo_fr, hi_fr)

	# Trục giò dĩa xuyên BB + 2 tay đùi đĩa mạ crôm + 2 bàn đạp nhựa đen có phản quang vàng
	_add_rod(b, "chrome_rim", p_bb + Vector3(-0.072, 0.0, 0.0), p_bb + Vector3(0.062, 0.0, 0.0), 0.0092, 8, lo_chr, hi_chr, true, true)

	var crank_len: float = 0.160
	var ang_right: float = deg_to_rad(-34.0) # Đùi phải (-X) hướng xiên xuống-trước để không che khuất hộp chắn xích!
	for side_idx: int in range(2):
		var is_right_drive: bool = (side_idx == 0)
		var cx: float = -0.070 if is_right_drive else 0.060
		var ang_c: float = ang_right if is_right_drive else (ang_right + PI)
		var c_start := Vector3(cx, p_bb.y, p_bb.z)
		var c_end := c_start + Vector3(0.0, sin(ang_c) * crank_len, cos(ang_c) * crank_len)
		_add_rod(b, "chrome_rim", c_start, c_end, 0.0076, 8, lo_chr, hi_chr, true, true)

		var out_sign: float = -1.0 if is_right_drive else 1.0
		var ped_in := c_end + Vector3(out_sign * 0.006, 0.0, 0.0)
		var ped_out := c_end + Vector3(out_sign * 0.096, 0.0, 0.0)
		_add_rod(b, "chrome_rim", c_end, ped_out, 0.0048, 6, lo_chr, hi_chr, true, true)
		var ped_center: Vector3 = (ped_in + ped_out) * 0.5
		b.box("tire_rubber", Transform3D(Basis.IDENTITY, ped_center), Vector3(0.086, 0.020, 0.066), lo_dk, hi_dk, true)
		b.box("reflector_amber", Transform3D(Basis.IDENTITY, ped_center + Vector3(0.0, 0.0, 0.0335)), Vector3(0.054, 0.008, 0.003), Color.WHITE, Color.WHITE, true)
		b.box("reflector_amber", Transform3D(Basis.IDENTITY, ped_center + Vector3(0.0, 0.0, -0.0335)), Vector3(0.054, 0.008, 0.003), Color.WHITE, Color.WHITE, true)


## Dựng hộp chắn xích bo cong liền mạch (đầu tròn ôm đĩa trước + đuôi thuôn mềm che dây xích trên tới sát líp sau, kín mặt trong & mặt gầm).
func _build_sculpted_chain_guard(b: Builder, p_bb: Vector3, c_rear: Vector3, r_ring: float, r_cog: float, lo_fr: Color, hi_fr: Color) -> void:
	var x_out: float = -0.060
	var x_in: float = -0.037
	var r_cov: float = r_ring + 0.015

	# Bề mặt đĩa tròn dập nổi che mặt ngoài đĩa trước (từ bán kính 0.016 tới r_cov, góc -80° .. +160°)
	var disc_segs: int = 16
	var r_boss: float = 0.018
	for i: int in range(disc_segs):
		var a0: float = lerpf(deg_to_rad(-82.0), deg_to_rad(158.0), float(i) / float(disc_segs))
		var a1: float = lerpf(deg_to_rad(-82.0), deg_to_rad(158.0), float(i + 1) / float(disc_segs))
		var u0 := Vector3(0.0, sin(a0), cos(a0))
		var u1 := Vector3(0.0, sin(a1), cos(a1))
		var o0 := Vector3(x_out, p_bb.y, p_bb.z) + u0 * r_cov
		var o1 := Vector3(x_out, p_bb.y, p_bb.z) + u1 * r_cov
		var b0 := Vector3(x_out - 0.002, p_bb.y, p_bb.z) + u0 * r_boss
		var b1 := Vector3(x_out - 0.002, p_bb.y, p_bb.z) + u1 * r_boss
		var lip0 := Vector3(x_in, p_bb.y, p_bb.z) + u0 * r_cov
		var lip1 := Vector3(x_in, p_bb.y, p_bb.z) + u1 * r_cov
		b.quad("frame_paint", b0, o0, o1, b1, Vector3.LEFT, lo_fr, hi_fr)
		b.quad("frame_paint", b0, b1, o1, o0, Vector3.RIGHT, lo_fr, hi_fr)
		var u_mid: Vector3 = (u0 + u1).normalized()
		b.quad("frame_paint", o0, lip0, lip1, o1, u_mid, lo_fr, hi_fr)
		b.quad("frame_paint", o0, o1, lip1, lip0, -u_mid, lo_fr, hi_fr)

	# Đuôi hộp chắn xích thuôn liền từ đỉnh vòm đĩa trước (p_bb) kéo mượt về phía trên líp sau (c_rear)
	var tail_steps: int = 7
	var top_out_pts: Array[Vector3] = []
	var bot_out_pts: Array[Vector3] = []
	var top_in_pts: Array[Vector3] = []
	var bot_in_pts: Array[Vector3] = []
	for i: int in range(tail_steps + 1):
		var t: float = float(i) / float(tail_steps)
		var z_t: float = lerpf(p_bb.z - 0.008, c_rear.z + 0.018, t)
		var y_top: float = lerpf(p_bb.y + r_cov, c_rear.y + r_cog + 0.016, pow(t, 0.92))
		var band_h: float = lerpf(0.068, 0.032, t)
		var y_bot: float = y_top - band_h
		top_out_pts.append(Vector3(x_out, y_top, z_t))
		bot_out_pts.append(Vector3(x_out, y_bot, z_t))
		top_in_pts.append(Vector3(x_in, y_top, z_t))
		bot_in_pts.append(Vector3(x_in, y_bot + 0.006, z_t))

	for i: int in range(tail_steps):
		b.quad("frame_paint", bot_out_pts[i], bot_out_pts[i + 1], top_out_pts[i + 1], top_out_pts[i], Vector3.LEFT, lo_fr, hi_fr)
		b.quad("frame_paint", bot_in_pts[i], top_in_pts[i], top_in_pts[i + 1], bot_in_pts[i + 1], Vector3.RIGHT, lo_fr, hi_fr)
		var seg_top: Vector3 = (top_out_pts[i + 1] - top_out_pts[i]).normalized()
		var n_top: Vector3 = Vector3.RIGHT.cross(seg_top).normalized()
		if n_top.y < 0.0:
			n_top = -n_top
		b.quad("frame_paint", top_out_pts[i], top_out_pts[i + 1], top_in_pts[i + 1], top_in_pts[i], n_top, hi_fr, hi_fr)
		b.quad("frame_paint", bot_out_pts[i], bot_in_pts[i], bot_in_pts[i + 1], bot_out_pts[i + 1], Vector3.DOWN, lo_fr, lo_fr)

	# Nắp bịt đuôi hộp chắn xích phía sau (-Z)
	b.quad("frame_paint", bot_out_pts[tail_steps], bot_in_pts[tail_steps], top_in_pts[tail_steps], top_out_pts[tail_steps], Vector3.FORWARD, lo_fr, hi_fr)


# =============================================================================
# 9. CHÂN CHỐNG ĐẬU NHÀ XE (+X BÊN TRÁI NGƯỜI LÁI, CHẠM ĐẤT KHÍT Y = 0.0000)
# =============================================================================

func _build_kickstand(b: Builder, c_rear: Vector3) -> void:
	var lo_dk := Color(0.72, 0.74, 0.78)
	var hi_dk := Color(0.92, 0.93, 0.95)
	var lo_chr := Color(0.70, 0.74, 0.80)
	var hi_chr := Color(0.90, 0.91, 0.94)

	var p_mount := Vector3(0.056, c_rear.y - 0.018, c_rear.z + 0.055)
	b.box("dark_metal", Transform3D(Basis.IDENTITY, p_mount), Vector3(0.016, 0.044, 0.048), lo_dk, hi_dk, true)

	var foot_x: float = 0.170
	var foot_z: float = c_rear.z + 0.115
	var foot_h: float = 0.016
	b.box("tire_rubber", Transform3D(Basis.IDENTITY, Vector3(foot_x, foot_h * 0.5, foot_z)), Vector3(0.032, foot_h, 0.042), lo_dk, hi_dk, true)

	var p_leg_end := Vector3(foot_x - 0.003, 0.013, foot_z - 0.002)
	_add_rod(b, "dark_metal", p_mount + Vector3(0.005, -0.010, 0.0), p_leg_end, 0.0082, 8, lo_dk, hi_dk, true, true)

	var p_sp_a := p_mount + Vector3(0.010, 0.014, -0.014)
	var p_sp_b := p_mount.lerp(p_leg_end, 0.30) + Vector3(0.012, 0.006, -0.012)
	_add_helix_coil(b, "chrome_rim", p_sp_a, p_sp_b, 0.0065, 0.0018, 5.0, 6, lo_chr, hi_chr)


# =============================================================================
# PRIMITIVE HELPERS (SMOOTH NORMALS, CLOSED MANIFOLDS, AUTO-CW QUA BUILDER)
# =============================================================================

func _add_wheel_torus_yz(
	b: Builder,
	key: String,
	center: Vector3,
	ring_r: float,
	tube_r_rad: float,
	tube_r_lat: float,
	ring_segs: int,
	tube_segs: int,
	lo: Color,
	hi: Color
) -> void:
	for i: int in range(ring_segs):
		var th0: float = -PI * 0.5 + TAU * float(i) / float(ring_segs)
		var th1: float = -PI * 0.5 + TAU * float(i + 1) / float(ring_segs)
		var ur0 := Vector3(0.0, sin(th0), cos(th0))
		var ur1 := Vector3(0.0, sin(th1), cos(th1))

		for j: int in range(tube_segs):
			var al0: float = TAU * float(j) / float(tube_segs)
			var al1: float = TAU * float(j + 1) / float(tube_segs)
			var ca0: float = cos(al0)
			var sa0: float = sin(al0)
			var ca1: float = cos(al1)
			var sa1: float = sin(al1)

			var p00: Vector3 = center + ur0 * (ring_r + ca0 * tube_r_rad) + Vector3.RIGHT * (sa0 * tube_r_lat)
			var p10: Vector3 = center + ur1 * (ring_r + ca0 * tube_r_rad) + Vector3.RIGHT * (sa0 * tube_r_lat)
			var p11: Vector3 = center + ur1 * (ring_r + ca1 * tube_r_rad) + Vector3.RIGHT * (sa1 * tube_r_lat)
			var p01: Vector3 = center + ur0 * (ring_r + ca1 * tube_r_rad) + Vector3.RIGHT * (sa1 * tube_r_lat)

			var n00: Vector3 = (ur0 * (ca0 / maxf(0.001, tube_r_rad)) + Vector3.RIGHT * (sa0 / maxf(0.001, tube_r_lat))).normalized()
			var n10: Vector3 = (ur1 * (ca0 / maxf(0.001, tube_r_rad)) + Vector3.RIGHT * (sa0 / maxf(0.001, tube_r_lat))).normalized()
			var n11: Vector3 = (ur1 * (ca1 / maxf(0.001, tube_r_rad)) + Vector3.RIGHT * (sa1 / maxf(0.001, tube_r_lat))).normalized()
			var n01: Vector3 = (ur0 * (ca1 / maxf(0.001, tube_r_rad)) + Vector3.RIGHT * (sa1 / maxf(0.001, tube_r_lat))).normalized()

			var c0: Color = lo.lerp(hi, clampf(n00.y * 0.45 + 0.55, 0.0, 1.0))
			var c1: Color = lo.lerp(hi, clampf(n11.y * 0.45 + 0.55, 0.0, 1.0))

			b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
			b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])


## Dựng lò xo xoắn ốc 3D liên tục quanh trục `a -> c_end` (không có khe hở lơ lửng giữa các vòng).
func _add_helix_coil(
	b: Builder,
	key: String,
	a: Vector3,
	c_end: Vector3,
	coil_r: float,
	wire_r: float,
	turns: float,
	segs_per_turn: int,
	lo: Color,
	hi: Color
) -> void:
	var axis_vec: Vector3 = c_end - a
	var len: float = axis_vec.length()
	if len < 1e-5:
		return
	var ax_dir: Vector3 = axis_vec / len
	var ref: Vector3 = Vector3.RIGHT if absf(ax_dir.dot(Vector3.RIGHT)) < 0.90 else Vector3.BACK
	var u_dir: Vector3 = ax_dir.cross(ref).normalized()
	var v_dir: Vector3 = u_dir.cross(ax_dir).normalized()

	var total_steps: int = maxi(8, int(roundf(turns * float(segs_per_turn))))
	var pts: Array[Vector3] = []
	for i: int in range(total_steps + 1):
		var t: float = float(i) / float(total_steps)
		var ang: float = t * turns * TAU
		var radial: Vector3 = u_dir * cos(ang) + v_dir * sin(ang)
		pts.append(a + ax_dir * (len * t) + radial * coil_r)
	_add_tube_chain(b, key, pts, wire_r, 5, lo, hi, true, true)


func _add_rod(
	b: Builder,
	key: String,
	a: Vector3,
	c_end: Vector3,
	radius: float,
	sides: int,
	lo: Color,
	hi: Color,
	cap_a: bool,
	cap_b: bool
) -> void:
	var diff: Vector3 = c_end - a
	if diff.length_squared() < 1e-10:
		return
	var tang: Vector3 = diff.normalized()
	var ref: Vector3 = Vector3.UP if absf(tang.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var ax_u: Vector3 = tang.cross(ref).normalized()
	var ax_v: Vector3 = ax_u.cross(tang).normalized()

	for i: int in range(sides):
		var ang0: float = TAU * float(i) / float(sides)
		var ang1: float = TAU * float(i + 1) / float(sides)
		var n0: Vector3 = (ax_u * cos(ang0) + ax_v * sin(ang0)).normalized()
		var n1: Vector3 = (ax_u * cos(ang1) + ax_v * sin(ang1)).normalized()

		var p00: Vector3 = a + n0 * radius
		var p01: Vector3 = a + n1 * radius
		var p10: Vector3 = c_end + n0 * radius
		var p11: Vector3 = c_end + n1 * radius

		var col0: Color = lo.lerp(hi, clampf(n0.y * 0.5 + 0.5, 0.0, 1.0))
		var col1: Color = lo.lerp(hi, clampf(n1.y * 0.5 + 0.5, 0.0, 1.0))

		b.tri(key, [p00, p01, p11], [n0, n1, n1], Builder.NO_UV, [col0, col1, col1])
		b.tri(key, [p00, p11, p10], [n0, n1, n0], Builder.NO_UV, [col0, col1, col0])

		if cap_a:
			b.tri(key, [a, p01, p00], [-tang, -tang, -tang], Builder.NO_UV, [col0, col1, col0])
		if cap_b:
			b.tri(key, [c_end, p10, p11], [tang, tang, tang], Builder.NO_UV, [col0, col0, col1])


func _add_tube_chain(
	b: Builder,
	key: String,
	pts: Array[Vector3],
	radius: float,
	sides: int,
	lo: Color,
	hi: Color,
	cap_start: bool,
	cap_end: bool
) -> void:
	var rads: Array[float] = []
	rads.resize(pts.size())
	for i: int in range(pts.size()):
		rads[i] = radius
	_add_tapered_tube_chain(b, key, pts, rads, sides, lo, hi, cap_start, cap_end)


## Quét ống tròn KHÉP KÍN VÒNG TRÒN 360° qua danh sách đỉnh mở `pts` (không lộ mối nối miter ở điểm đầu-cuối).
func _add_tube_loop(
	b: Builder,
	key: String,
	pts: Array[Vector3],
	radius: float,
	sides: int,
	lo: Color,
	hi: Color
) -> void:
	var clean_pts: Array[Vector3] = []
	for i: int in range(pts.size()):
		var p: Vector3 = pts[i]
		if clean_pts.is_empty() or clean_pts[clean_pts.size() - 1].distance_squared_to(p) > 1e-8:
			clean_pts.append(p)
	if clean_pts.size() >= 2 and clean_pts[0].distance_squared_to(clean_pts[clean_pts.size() - 1]) <= 1e-8:
		clean_pts.remove_at(clean_pts.size() - 1)

	var m: int = clean_pts.size()
	if m < 3 or sides < 3:
		return

	var tangs: Array[Vector3] = []
	tangs.resize(m)
	for i: int in range(m):
		var p_prev: Vector3 = clean_pts[(i + m - 1) % m]
		var p_cur: Vector3 = clean_pts[i]
		var p_next: Vector3 = clean_pts[(i + 1) % m]
		var t0: Vector3 = (p_cur - p_prev).normalized()
		var t1: Vector3 = (p_next - p_cur).normalized()
		var ts: Vector3 = t0 + t1
		tangs[i] = ts.normalized() if ts.length_squared() > 1e-6 else t1

	# Vòng nằm gần mặt phẳng ngang -> dùng trục chuẩn hướng lên cục bộ ổn định để đầu-cuối khớp 100% không xoắn seam
	var avg_center := Vector3.ZERO
	for i: int in range(m):
		avg_center += clean_pts[i]
	avg_center /= float(m)
	var loop_up: Vector3 = (clean_pts[0] - avg_center).cross(clean_pts[int(m / 4)] - avg_center)
	if loop_up.length_squared() < 1e-8:
		loop_up = Vector3.UP
	else:
		loop_up = loop_up.normalized()

	var rings_p: Array = []
	var rings_n: Array = []
	for i: int in range(m):
		var cur_t: Vector3 = tangs[i]
		var ref_u: Vector3 = loop_up if absf(cur_t.dot(loop_up)) < 0.92 else Vector3.RIGHT
		var ux: Vector3 = cur_t.cross(ref_u).normalized()
		var uz: Vector3 = ux.cross(cur_t).normalized()
		var rp: Array[Vector3] = []
		var rn: Array[Vector3] = []
		rp.resize(sides)
		rn.resize(sides)
		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var n_out: Vector3 = (ux * cos(ang) + uz * sin(ang)).normalized()
			rp[s] = clean_pts[i] + n_out * radius
			rn[s] = n_out
		rings_p.append(rp)
		rings_n.append(rn)

	for i: int in range(m):
		var inext: int = (i + 1) % m
		var rp0: Array = rings_p[i]
		var rp1: Array = rings_p[inext]
		var rn0: Array = rings_n[i]
		var rn1: Array = rings_n[inext]
		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = rp0[s]
			var p01: Vector3 = rp0[sn]
			var p10: Vector3 = rp1[s]
			var p11: Vector3 = rp1[sn]
			var nm00: Vector3 = rn0[s]
			var nm01: Vector3 = rn0[sn]
			var nm10: Vector3 = rn1[s]
			var nm11: Vector3 = rn1[sn]
			var c00: Color = lo.lerp(hi, clampf(nm00.y * 0.5 + 0.5, 0.0, 1.0))
			var c01: Color = lo.lerp(hi, clampf(nm01.y * 0.5 + 0.5, 0.0, 1.0))
			var c10: Color = lo.lerp(hi, clampf(nm10.y * 0.5 + 0.5, 0.0, 1.0))
			var c11: Color = lo.lerp(hi, clampf(nm11.y * 0.5 + 0.5, 0.0, 1.0))
			b.tri(key, [p00, p01, p11], [nm00, nm01, nm11], Builder.NO_UV, [c00, c01, c11])
			b.tri(key, [p00, p11, p10], [nm00, nm11, nm10], Builder.NO_UV, [c00, c11, c10])


func _add_tapered_tube_chain(
	b: Builder,
	key: String,
	pts: Array[Vector3],
	rads: Array[float],
	sides: int,
	lo: Color,
	hi: Color,
	cap_start: bool,
	cap_end: bool
) -> void:
	var n_in: int = mini(pts.size(), rads.size())
	if n_in < 2 or sides < 3:
		return

	var clean_pts: Array[Vector3] = []
	var clean_rads: Array[float] = []
	for i: int in range(n_in):
		var p: Vector3 = pts[i]
		var r: float = maxf(0.001, rads[i])
		if clean_pts.is_empty() or clean_pts[clean_pts.size() - 1].distance_squared_to(p) > 1e-9:
			clean_pts.append(p)
			clean_rads.append(r)

	var m: int = clean_pts.size()
	if m < 2:
		return

	var tangs: Array[Vector3] = []
	tangs.resize(m)
	for i: int in range(m):
		if i == 0:
			tangs[i] = (clean_pts[1] - clean_pts[0]).normalized()
		elif i == m - 1:
			tangs[i] = (clean_pts[m - 1] - clean_pts[m - 2]).normalized()
		else:
			var t0: Vector3 = (clean_pts[i] - clean_pts[i - 1]).normalized()
			var t1: Vector3 = (clean_pts[i + 1] - clean_pts[i]).normalized()
			var ts: Vector3 = t0 + t1
			tangs[i] = ts.normalized() if ts.length_squared() > 1e-6 else t0

	var ax_list: Array[Vector3] = []
	var az_list: Array[Vector3] = []
	ax_list.resize(m)
	az_list.resize(m)

	var ref0: Vector3 = Vector3.UP if absf(tangs[0].dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	ax_list[0] = tangs[0].cross(ref0).normalized()
	az_list[0] = ax_list[0].cross(tangs[0]).normalized()

	for i: int in range(1, m):
		var prev_x: Vector3 = ax_list[i - 1]
		var cur_t: Vector3 = tangs[i]
		var proj_x: Vector3 = prev_x - cur_t * prev_x.dot(cur_t)
		if proj_x.length_squared() < 1e-6:
			var ref_i: Vector3 = Vector3.UP if absf(cur_t.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
			proj_x = cur_t.cross(ref_i).normalized()
		else:
			proj_x = proj_x.normalized()
		ax_list[i] = proj_x
		az_list[i] = proj_x.cross(cur_t).normalized()

	var rings_p: Array = []
	var rings_n: Array = []
	for i: int in range(m):
		var rp: Array[Vector3] = []
		var rn: Array[Vector3] = []
		rp.resize(sides)
		rn.resize(sides)
		var cp: Vector3 = clean_pts[i]
		var cr: float = clean_rads[i]
		var ux: Vector3 = ax_list[i]
		var uz: Vector3 = az_list[i]
		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var n_out: Vector3 = (ux * cos(ang) + uz * sin(ang)).normalized()
			rp[s] = cp + n_out * cr
			rn[s] = n_out
		rings_p.append(rp)
		rings_n.append(rn)

	for i: int in range(m - 1):
		var rp0: Array = rings_p[i]
		var rp1: Array = rings_p[i + 1]
		var rn0: Array = rings_n[i]
		var rn1: Array = rings_n[i + 1]
		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = rp0[s]
			var p01: Vector3 = rp0[sn]
			var p10: Vector3 = rp1[s]
			var p11: Vector3 = rp1[sn]
			var nm00: Vector3 = rn0[s]
			var nm01: Vector3 = rn0[sn]
			var nm10: Vector3 = rn1[s]
			var nm11: Vector3 = rn1[sn]
			var c00: Color = lo.lerp(hi, clampf(nm00.y * 0.5 + 0.5, 0.0, 1.0))
			var c01: Color = lo.lerp(hi, clampf(nm01.y * 0.5 + 0.5, 0.0, 1.0))
			var c10: Color = lo.lerp(hi, clampf(nm10.y * 0.5 + 0.5, 0.0, 1.0))
			var c11: Color = lo.lerp(hi, clampf(nm11.y * 0.5 + 0.5, 0.0, 1.0))
			b.tri(key, [p00, p01, p11], [nm00, nm01, nm11], Builder.NO_UV, [c00, c01, c11])
			b.tri(key, [p00, p11, p10], [nm00, nm11, nm10], Builder.NO_UV, [c00, c11, c10])

	if cap_start:
		var rps: Array = rings_p[0]
		var cs: Vector3 = clean_pts[0]
		var ns: Vector3 = -tangs[0]
		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var ps0: Vector3 = rps[s]
			var ps1: Vector3 = rps[sn]
			b.tri(key, [cs, ps1, ps0], [ns, ns, ns], Builder.NO_UV, [lo, lo, lo])

	if cap_end:
		var rpe: Array = rings_p[m - 1]
		var ce: Vector3 = clean_pts[m - 1]
		var ne: Vector3 = tangs[m - 1]
		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var pe0: Vector3 = rpe[s]
			var pe1: Vector3 = rpe[sn]
			b.tri(key, [ce, pe0, pe1], [ne, ne, ne], Builder.NO_UV, [hi, hi, hi])


func _rounded_rect_open_pts_3d(xf: Transform3D, width_x: float, depth_z: float, local_y: float, radius: float, segs_per_corner: int) -> Array[Vector3]:
	var hx: float = width_x * 0.5
	var hz: float = depth_z * 0.5
	var r: float = clampf(radius, 0.004, minf(hx, hz) * 0.46)
	var corners: Array = [
		[Vector2(hx - r, hz - r), 0.0, PI * 0.5],
		[Vector2(-(hx - r), hz - r), PI * 0.5, PI],
		[Vector2(-(hx - r), -(hz - r)), PI, PI * 1.5],
		[Vector2(hx - r, -(hz - r)), PI * 1.5, TAU],
	]
	var out: Array[Vector3] = []
	for c_idx: int in range(corners.size()):
		var info: Array = corners[c_idx]
		var cc: Vector2 = info[0]
		var a0: float = float(info[1])
		var a1: float = float(info[2])
		for k: int in range(segs_per_corner + 1):
			var ang: float = lerpf(a0, a1, float(k) / float(segs_per_corner))
			var p2: Vector2 = cc + Vector2(cos(ang), sin(ang)) * r
			out.append(xf * Vector3(p2.x, local_y, p2.y))
	return out


## Dựng khối đệm yên / bầu đèn bo cong khép kín 100% qua Transform3D `xf` (kín gầm & 2 đầu).
func _build_lofted_cushion_xf(b: Builder, key: String, xf: Transform3D, slices: Array, lo: Color, hi: Color) -> void:
	var n_sl: int = slices.size()
	if n_sl < 2:
		return
	var ring_pts: Array = []
	var ring_nrms: Array = []
	var prof_segs: int = 8

	for i: int in range(n_sl):
		var sl: Array = slices[i]
		var z_off: float = float(sl[0])
		var hw: float = maxf(0.006, float(sl[1]))
		var top_h: float = float(sl[2])
		var bot_h: float = float(sl[3])
		var mid_y: float = (top_h + bot_h) * 0.5
		var half_y: float = maxf(0.004, (top_h - bot_h) * 0.5)

		var rp: Array[Vector3] = []
		var rn: Array[Vector3] = []
		for s: int in range(prof_segs):
			var ang: float = TAU * float(s) / float(prof_segs)
			var cx: float = cos(ang)
			var sy: float = sin(ang)
			var y_shape: float = signf(sy) * pow(absf(sy), 0.72)
			rp.append(xf * Vector3(cx * hw, mid_y + y_shape * half_y, z_off))
			rn.append((xf.basis * Vector3(cx / hw, sy / half_y, 0.0)).normalized())
		ring_pts.append(rp)
		ring_nrms.append(rn)

	for i: int in range(n_sl - 1):
		var rp0: Array = ring_pts[i]
		var rp1: Array = ring_pts[i + 1]
		var rn0: Array = ring_nrms[i]
		var rn1: Array = ring_nrms[i + 1]
		for s: int in range(prof_segs):
			var sn: int = (s + 1) % prof_segs
			var p00: Vector3 = rp0[s]
			var p01: Vector3 = rp0[sn]
			var p10: Vector3 = rp1[s]
			var p11: Vector3 = rp1[sn]
			var n00: Vector3 = rn0[s]
			var n01: Vector3 = rn0[sn]
			var n10: Vector3 = rn1[s]
			var n11: Vector3 = rn1[sn]
			var c00: Color = lo.lerp(hi, clampf(n00.y * 0.5 + 0.5, 0.0, 1.0))
			var c01: Color = lo.lerp(hi, clampf(n01.y * 0.5 + 0.5, 0.0, 1.0))
			var c10: Color = lo.lerp(hi, clampf(n10.y * 0.5 + 0.5, 0.0, 1.0))
			var c11: Color = lo.lerp(hi, clampf(n11.y * 0.5 + 0.5, 0.0, 1.0))
			b.tri(key, [p00, p01, p11], [n00, n01, n11], Builder.NO_UV, [c00, c01, c11])
			b.tri(key, [p00, p11, p10], [n00, n11, n10], Builder.NO_UV, [c00, c11, c10])

	for end_i: int in [0, n_sl - 1]:
		var rpe: Array = ring_pts[end_i]
		var ctr := Vector3.ZERO
		for s: int in range(prof_segs):
			var pe: Vector3 = rpe[s]
			ctr += pe
		ctr /= float(prof_segs)
		var ne: Vector3 = (xf.basis * (Vector3.FORWARD if end_i == 0 else Vector3.BACK)).normalized()
		var ce: Color = lo.lerp(hi, 0.65)
		for s: int in range(prof_segs):
			var sn: int = (s + 1) % prof_segs
			var p0: Vector3 = rpe[s]
			var p1: Vector3 = rpe[sn]
			b.tri(key, [ctr, p0, p1], [ne, ne, ne], Builder.NO_UV, [ce, ce, ce])
