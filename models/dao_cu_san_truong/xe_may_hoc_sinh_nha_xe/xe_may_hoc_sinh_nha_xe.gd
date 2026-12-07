@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (V1 — Self-Fix Pass 1) — Xe Máy Số Học Sinh / Giáo Viên Đậu Nhà Xe & Sân Trường (tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5235.jpg, IMG_5236.jpg, 3a76705be9_s039..s040 (dáng Wave / Espero 50cc đen-bạc-trắng).
## Quy chuẩn: 1 u = 1 m = 32 texels, Nearest, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), đầu xe hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.70, 2.10, 0.02) var bike_length: float = 1.90:
	set(v):
		bike_length = clampf(v, 1.70, 2.10)
		_queue()

@export_range(0.64, 0.80, 0.01) var handlebar_width: float = 0.72:
	set(v):
		handlebar_width = clampf(v, 0.64, 0.80)
		_queue()

@export_enum("Black Blue Silver:0", "Navy Blue White:1", "Crimson Red Black:2") var body_color_variant: int = 0:
	set(v):
		body_color_variant = clampi(v, 0, 2)
		_queue()

@export var show_center_baga: bool = true:
	set(v):
		show_center_baga = v
		_queue()

@export var show_license_plate: bool = true:
	set(v):
		show_license_plate = v
		_queue()

@export var show_helmet_on_hook: bool = false:
	set(v):
		show_helmet_on_hook = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var hw: float = handlebar_width * 0.5
	var hl: float = bike_length * 0.5
	var local_rect := Rect2(-hw, -hl, handlebar_width, bike_length)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# V1 Material Calibration: sơn đen-xanh obsidian sâu bóng, nhôm bạc không cháy trắng, da yên mịn sạch (bỏ camo pattern 10!)
	var body_ramp: Array = ["#0b0e15", "#151a26", "#232a3c", "#353f55"]
	if body_color_variant == 1:
		body_ramp = ["#0f1d38", "#1a315c", "#294b8a", "#416db5"]
	elif body_color_variant == 2:
		body_ramp = ["#3f0d14", "#6e161e", "#a12429", "#cc3f3e"]

	mats["body_main"] = Kit._smat(11, body_ramp, {"texel": 32.0, "rough": 0.34, "spec": 0.54, "bump": 0.02})
	mats["silver_metal"] = Kit._smat(11, ["#3e4552", "#596272", "#7a8496", "#9fa9ba"], {"texel": 32.0, "rough": 0.44, "spec": 0.46, "bump": 0.03})
	mats["trim_white"] = Kit._smat(11, ["#7c8390", "#a1a8b5", "#c7cdd8", "#eceef0"], {"texel": 32.0, "rough": 0.36, "spec": 0.46, "bump": 0.02})
	mats["chrome_inox"] = Kit._smat(11, ["#5a6473", "#828e9e", "#aebac9", "#dee6f0"], {"texel": 32.0, "rough": 0.22, "spec": 0.78, "bump": 0.02})
	mats["tire_rubber"] = Kit._smat(11, ["#0d0f14", "#161920", "#222630", "#303542"], {"texel": 32.0, "rough": 0.86, "spec": 0.14, "bump": 0.04})
	mats["seat_vinyl"] = Kit._smat(11, ["#090b10", "#11141c", "#1b202b", "#282e3d"], {"texel": 32.0, "rough": 0.68, "spec": 0.18, "bump": 0.03})
	mats["matte_plastic"] = Kit._smat(11, ["#10131a", "#1a1e28", "#272c38", "#373e4d"], {"texel": 32.0, "rough": 0.74, "spec": 0.18, "bump": 0.03})
	mats["exhaust_black"] = Kit._smat(11, ["#0d0f14", "#171a22", "#242833", "#343a47"], {"texel": 32.0, "rough": 0.56, "spec": 0.30, "bump": 0.03})
	mats["caliper_gold"] = Kit._smat(11, ["#573f18", "#805e24", "#ab8034", "#cf9f4a"], {"texel": 32.0, "rough": 0.38, "spec": 0.56, "bump": 0.03})
	mats["headlight_lens"] = Kit._smat(11, ["#6a768c", "#95a3ba", "#c6d1e2", "#f7f3e3"], {
		"texel": 32.0, "rough": 0.14, "spec": 0.88, "bump": 0.02, "emissive": 0.14, "emit_color": Color.html("#fff2d6")
	})
	mats["taillight_red"] = Kit._smat(11, ["#4a0c14", "#80151e", "#ba2329", "#e84340"], {
		"texel": 32.0, "rough": 0.20, "spec": 0.82, "bump": 0.02, "emissive": 0.10, "emit_color": Color.html("#ff3b30")
	})
	mats["blinker_amber"] = Kit._smat(11, ["#6b320e", "#a35016", "#d97620", "#fc9f35"], {"texel": 32.0, "rough": 0.22, "spec": 0.78, "bump": 0.02})
	mats["mirror_glass"] = Kit._smat(11, ["#526680", "#788fa8", "#a6bcd4", "#dae7f5"], {"texel": 32.0, "rough": 0.12, "spec": 0.90, "bump": 0.01})
	mats["decal_red"] = Kit._smat(11, ["#591017", "#8f1a21", "#c4292e", "#e84543"], {"texel": 32.0, "rough": 0.34, "spec": 0.52, "bump": 0.02})
	mats["plate_47ab"] = FloraPalette.make_sign_plate_material(_make_license_plate_image(), false)
	mats["speedo_dial"] = FloraPalette.make_sign_plate_material(_make_speedometer_image(), false)
	b.mats = mats

	var z_scale: float = bike_length / 1.90
	var hw_bar: float = handlebar_width * 0.5
	var wheel_r: float = 0.300
	var z_front: float = 0.650 * z_scale
	var z_rear: float = -0.595 * z_scale

	var col_lo := Color(0.74, 0.76, 0.82)
	var col_hi := Color(0.94, 0.95, 0.97)
	var col_dark_lo := Color(0.68, 0.70, 0.76)

	# -------------------------------------------------------------------------
	# 1. CẶP BÁNH XE Ø 0.60m (LỐP CAO SU ĐEN MỊN CHẠM Y = 0.000 + MÂM 5 CHẤU KÉP XÁM BẠC)
	# -------------------------------------------------------------------------
	_build_wheel(b, Vector3(0.0, wheel_r, z_front), wheel_r, 0.036, true)
	_build_wheel(b, Vector3(0.0, wheel_r, z_rear), wheel_r, 0.041, false)

	# -------------------------------------------------------------------------
	# 2. PHUỘC TRƯỚC ỐNG LỒNG, HEO DẦU PHANH ĐĨA & CHẮN BÙN TRƯỚC CONG KÍN GẦM
	# -------------------------------------------------------------------------
	var fork_x: float = 0.070
	var steer_top := Vector3(0.0, 0.760, 0.438 * z_scale)
	var steer_mid := Vector3(0.0, 0.605, 0.510 * z_scale)

	for side_f: float in [-1.0, 1.0]:
		var fx: float = side_f * fork_x
		var p_axle := Vector3(fx, wheel_r - 0.012, z_front + 0.004)
		var p_slider_top := Vector3(fx, 0.492, lerpf(z_front, steer_mid.z, 0.64))
		var p_tube_top := Vector3(fx, 0.630, steer_mid.z - 0.010 * z_scale)
		# Vỏ phuộc dưới sơn bạc + tai bắt trục
		FloraPalette.add_branch_chain(b, "silver_metal", [p_axle, p_slider_top], [0.021, 0.022], 10, col_lo, col_hi, true, true)
		_box_span(b, "silver_metal", fx - 0.016, fx + 0.016, wheel_r - 0.022, wheel_r + 0.022, z_front - 0.020, z_front + 0.020, col_lo, col_hi)
		# Ty phuộc trên mạ crom sáng bóng + phớt chắn bụi đen
		FloraPalette.add_branch_chain(
			b, "matte_plastic",
			[p_slider_top - Vector3(0.0, 0.004, -0.002), p_slider_top + Vector3(0.0, 0.016, -0.007)],
			[0.0225, 0.0175], 10, col_dark_lo, col_hi, false, true
		)
		FloraPalette.add_branch_chain(b, "chrome_inox", [p_slider_top, p_tube_top], [0.014, 0.014], 10, col_lo, col_hi, false, true)

	# Heo dầu phanh đĩa trước màu vàng đồng Nissin bên phải người lái (-X) + dây dầu phanh đen
	var cal_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(-fork_x + 0.015, wheel_r + 0.088, z_front - 0.052))
	_box_xf(b, "caliper_gold", cal_xf, Vector3(0.028, 0.064, 0.048), col_lo, col_hi)
	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[
			Vector3(-fork_x + 0.012, wheel_r + 0.118, z_front - 0.055),
			Vector3(-fork_x + 0.006, 0.560, 0.505 * z_scale),
			Vector3(-0.055, 0.750, 0.435 * z_scale),
		],
		[0.0045, 0.0045, 0.0045], 6, col_dark_lo, col_hi, true, true
	)

	# Chảng ba dưới & trụ cổ lái
	var yoke_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(0.0, 0.612, steer_mid.z))
	_box_xf(b, "matte_plastic", yoke_xf, Vector3(fork_x * 2.0 + 0.040, 0.030, 0.054), col_dark_lo, col_hi)
	FloraPalette.add_branch_chain(b, "matte_plastic", [steer_mid, steer_top + Vector3(0.0, 0.10, -0.045 * z_scale)], [0.023, 0.021], 10, col_dark_lo, col_hi, true, true)

	# Chắn bùn trước (dè trước) uốn cong dày đặc có lòng gầm kín 100%
	_build_front_fender(b, Vector3(0.0, wheel_r, z_front), wheel_r, z_scale)

	# -------------------------------------------------------------------------
	# 3. ĐỘNG CƠ NẰM NGANG, MỎ CÀY GẦM, HỘP XÍCH, PHUỘC SAU, ỐNG XẢ ĐEN-INOX & CHÂN CHỐNG
	# -------------------------------------------------------------------------
	_build_engine_and_drivetrain(b, z_rear, z_front, wheel_r, z_scale)
	_build_center_and_side_stands(b, z_scale)

	# -------------------------------------------------------------------------
	# 4. MẶT NẠ CHỮ V KHÍ ĐỘNG, YẾM TRƯỚC ĐEN-TRẮNG, BAGA GIỮA INOX & THÂN SƯỜN MƯỢT
	# -------------------------------------------------------------------------
	_build_bodywork_and_fairings(b, z_scale)
	if show_center_baga:
		_build_center_wire_baga(b, z_scale)
	if show_helmet_on_hook:
		_build_hanging_helmet(b, z_scale)

	# -------------------------------------------------------------------------
	# 5. YÊN DA ĐEN MỊN 2 TẦNG RÕ NÉT, TAY DẮT SAU, CỤM ĐÈN HẬU VUỐT & BIỂN SỐ 47-AB
	# -------------------------------------------------------------------------
	_build_two_tier_seat_and_tail(b, z_scale)

	# -------------------------------------------------------------------------
	# 6. ĐẦU ĐÈN PHA CÁNH ÉN, ĐỒNG HỒ LỘ RÕ, GHI-ĐÔNG & 2 GƯƠNG OVAL BO TRÒN (CAO 1.08m)
	# -------------------------------------------------------------------------
	_build_headlight_handlebars_and_mirrors(b, hw_bar, z_scale)

	root.add_child(b.commit("XeMayHocSinhNhaXeMesh", true))


# =============================================================================
# SUB-BUILDERS CHI TIẾT CƠ KHÍ & THÂN VỎ XE MÁY SỐ (V1 REFINED)
# =============================================================================

func _build_wheel(b: Builder, center: Vector3, r_outer: float, half_tire_w: float, is_front: bool) -> void:
	var r_rim_lip: float = r_outer * 0.740
	var r_rim_well: float = r_outer * 0.672
	var hw_rim: float = half_tire_w * 0.74
	var col_metal_hi := Color(0.93, 0.94, 0.96)

	# Lốp cao su đen khép kín quanh trục X (32 đoạn từ -PI/2 -> tiếp đất chính xác y = 0.0000!)
	var tire_prof: Array[Vector2] = [
		Vector2(-half_tire_w * 0.48, r_outer),
		Vector2(half_tire_w * 0.48, r_outer),
		Vector2(half_tire_w * 0.88, r_outer - 0.013),
		Vector2(half_tire_w, r_outer - 0.036),
		Vector2(hw_rim, r_rim_lip - 0.004),
		Vector2(-hw_rim, r_rim_lip - 0.004),
		Vector2(-half_tire_w, r_outer - 0.036),
		Vector2(-half_tire_w * 0.88, r_outer - 0.013),
	]
	_revolve_x_closed(b, "tire_rubber", center, tire_prof, 32, Color(0.70, 0.72, 0.76), Color(0.94, 0.95, 0.98))

	# Vành mâm hợp kim nhôm xám bạc + gờ chỉ sáng mép vành
	var rim_prof: Array[Vector2] = [
		Vector2(-hw_rim * 1.02, r_rim_lip),
		Vector2(hw_rim * 1.02, r_rim_lip),
		Vector2(hw_rim * 0.84, r_rim_well),
		Vector2(-hw_rim * 0.84, r_rim_well),
	]
	_revolve_x_closed(b, "silver_metal", center, rim_prof, 32, Color(0.74, 0.76, 0.82), col_metal_hi)

	# Đùm trung tâm (Hub) + trục bánh xe + ốc hãm trục
	var hub_r: float = 0.048 if is_front else 0.060
	var hub_hw: float = 0.040 if is_front else 0.050
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[center + Vector3(-hub_hw, 0.0, 0.0), center + Vector3(hub_hw, 0.0, 0.0)],
		[hub_r, hub_r], 14, Color(0.74, 0.76, 0.82), col_metal_hi, true, true
	)
	FloraPalette.add_branch_chain(
		b, "chrome_inox",
		[center + Vector3(-0.090, 0.0, 0.0), center + Vector3(0.090, 0.0, 0.0)],
		[0.010, 0.010], 8, Color(0.82, 0.85, 0.90), col_metal_hi, true, true
	)

	# Mâm đúc 5 chấu kép chữ Y thanh mảnh chuẩn Wave RSX / Sirius / Espero (thoáng hốc bánh xe)
	var spoke_len: float = (r_rim_well + 0.006) - (hub_r * 0.75)
	var spoke_mid_r: float = hub_r * 0.75 + spoke_len * 0.5
	for i: int in range(5):
		var ang: float = TAU * float(i) / 5.0 + 0.18
		var rad_dir := Vector3(0.0, sin(ang), cos(ang))
		var tan_dir := Vector3(0.0, cos(ang), -sin(ang))
		for split_s: float in [-1.0, 1.0]:
			var s_dir: Vector3 = (rad_dir + tan_dir * (0.125 * split_s)).normalized()
			var t_dir: Vector3 = Vector3.RIGHT.cross(s_dir).normalized()
			var bas := Basis(Vector3.RIGHT, s_dir, t_dir)
			var pos: Vector3 = center + rad_dir * spoke_mid_r + tan_dir * (0.014 * split_s)
			_box_xf(b, "silver_metal", Transform3D(bas, pos), Vector3(0.015, spoke_len, 0.012), Color(0.76, 0.78, 0.84), col_metal_hi)

	# Đĩa phanh trước 2 lòng (lòng trong sơn đen nhám + vành phanh ngoài inox sáng) bên phải người lái (-X)
	if is_front:
		var carrier_prof: Array[Vector2] = [
			Vector2(-0.048, 0.082),
			Vector2(-0.043, 0.082),
			Vector2(-0.043, 0.048),
			Vector2(-0.048, 0.048),
		]
		_revolve_x_closed(b, "matte_plastic", center, carrier_prof, 20, Color(0.70, 0.72, 0.78), col_metal_hi)
		var rotor_prof: Array[Vector2] = [
			Vector2(-0.0485, 0.116),
			Vector2(-0.0435, 0.116),
			Vector2(-0.0435, 0.080),
			Vector2(-0.0485, 0.080),
		]
		_revolve_x_closed(b, "chrome_inox", center, rotor_prof, 24, Color(0.82, 0.85, 0.90), Color.WHITE)


func _build_front_fender(b: Builder, wheel_c: Vector3, wheel_r: float, z_scale: float) -> void:
	var steps: int = 10
	var r_in: float = wheel_r + 0.018
	var r_out: float = wheel_r + 0.034
	var lo_f := Color(0.72, 0.75, 0.82)
	var hi_f := Color(0.95, 0.96, 0.98)

	var rings: Array = []
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var ang: float = lerpf(deg_to_rad(150.0), deg_to_rad(42.0), t)
		var sy: float = sin(ang)
		var cz: float = cos(ang)
		var rad_n := Vector3(0.0, sy, cz).normalized()

		var w_half: float = lerpf(0.056, 0.046, pow(absf(t - 0.45) * 1.4, 1.5))
		if t > 0.78:
			w_half = lerpf(w_half, 0.030, (t - 0.78) / 0.22)
		var skirt: float = 0.024 * sin(clampf(t * 1.12, 0.0, 1.0) * PI) + 0.006

		var p_out: Vector3 = wheel_c + Vector3(0.0, sy * r_out, cz * r_out * z_scale)
		var p_in: Vector3 = wheel_c + Vector3(0.0, sy * r_in, cz * r_in * z_scale)
		var sk_vec: Vector3 = -rad_n * skirt

		# Đuôi dè trước (t < 0.25) phối nhựa đen nhám chắn bùn, thân trên sơn bóng màu xe
		var ring: Array[Vector3] = [
			p_out + Vector3(-w_half * 0.56, 0.0, 0.0),
			p_out + Vector3(w_half * 0.56, 0.0, 0.0),
			p_out + Vector3(w_half, 0.0, 0.0) + sk_vec,
			p_in + Vector3(w_half * 0.86, 0.0, 0.0) + sk_vec,
			p_in + Vector3(w_half * 0.48, 0.0, 0.0),
			p_in + Vector3(-w_half * 0.48, 0.0, 0.0),
			p_in + Vector3(-w_half * 0.86, 0.0, 0.0) + sk_vec,
			p_out + Vector3(-w_half, 0.0, 0.0) + sk_vec,
		]
		rings.append(ring)

	for i: int in range(steps):
		var ra: Array = rings[i]
		var rb: Array = rings[i + 1]
		var c_a: Vector3 = (ra[0] + ra[1]) * 0.5
		var c_b: Vector3 = (rb[0] + rb[1]) * 0.5
		var tang: Vector3 = (c_b - c_a).normalized()
		var up_ref: Vector3 = ((c_a + c_b) * 0.5 - wheel_c).normalized()
		var e0: Vector3 = ((ra[1] - ra[0]) + (rb[1] - rb[0])) * 0.5
		var orient_s: float = -1.0 if tang.cross(e0).dot(up_ref) < 0.0 else 1.0
		var mat_f: String = "matte_plastic" if i < 2 else "body_main"

		for k: int in range(8):
			var kn: int = (k + 1) % 8
			var a: Vector3 = ra[k]
			var bp: Vector3 = ra[kn]
			var c: Vector3 = rb[kn]
			var d: Vector3 = rb[k]
			var edge_p: Vector3 = ((bp - a) + (c - d)) * 0.5
			var nw: Vector3 = (tang.cross(edge_p) * orient_s).normalized()
			if nw.length_squared() < 1e-6:
				continue
			var shade: float = clampf(0.34 + 0.66 * (nw.y * 0.5 + 0.5), 0.28, 1.0)
			var col_q: Color = lo_f.lerp(hi_f, shade)
			b.quad(mat_f, a, bp, c, d, nw, col_q, col_q)

	var cap_pairs: Array = [[7, 0, 5, 6], [0, 1, 4, 5], [1, 2, 3, 4]]
	var r_first: Array = rings[0]
	var n_first: Vector3 = ((r_first[0] + r_first[1]) * 0.5 - ((rings[1] as Array)[0] + (rings[1] as Array)[1]) * 0.5).normalized()
	var r_last: Array = rings[steps]
	var n_last: Vector3 = ((r_last[0] + r_last[1]) * 0.5 - ((rings[steps - 1] as Array)[0] + (rings[steps - 1] as Array)[1]) * 0.5).normalized()
	for cp_raw: Variant in cap_pairs:
		var cp: Array = cp_raw
		var i0: int = int(cp[0])
		var i1: int = int(cp[1])
		var i2: int = int(cp[2])
		var i3: int = int(cp[3])
		b.quad("matte_plastic", r_first[i0], r_first[i1], r_first[i2], r_first[i3], n_first, lo_f, hi_f)
		b.quad("body_main", r_last[i0], r_last[i1], r_last[i2], r_last[i3], n_last, lo_f, hi_f)


func _build_engine_and_drivetrain(b: Builder, z_rear: float, _z_front: float, wheel_r: float, z_scale: float) -> void:
	var lo_m := Color(0.70, 0.73, 0.80)
	var hi_m := Color(0.92, 0.93, 0.96)

	# Lốc máy trung tâm (Crankcase) + bưởng côn/mâm lửa tròn hai bên
	_box_span(b, "silver_metal", -0.086, 0.086, 0.178, 0.335, -0.10 * z_scale, 0.11 * z_scale, lo_m, hi_m)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[Vector3(-0.112, 0.245, 0.01 * z_scale), Vector3(0.112, 0.245, 0.01 * z_scale)],
		[0.072, 0.072], 14, lo_m, hi_m, true, true
	)
	# Nắp tròn nhỏ tâm bưởng máy tạo điểm nhấn cơ khí
	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[Vector3(-0.116, 0.245, 0.01 * z_scale), Vector3(0.116, 0.245, 0.01 * z_scale)],
		[0.032, 0.032], 12, lo_m, hi_m, true, true
	)

	# Xylanh & đầu bò nằm ngang có cánh tản nhiệt
	var cyl_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3(0.0, 0.275, 0.192 * z_scale))
	_box_xf(b, "silver_metal", cyl_xf, Vector3(0.114, 0.102, 0.185 * z_scale), lo_m, hi_m)
	for fin_i: int in range(4):
		var fz: float = (0.134 + float(fin_i) * 0.033) * z_scale
		var fin_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10.0)), Vector3(0.0, 0.275 + float(fin_i) * 0.005, fz))
		_box_xf(b, "matte_plastic", fin_xf, Vector3(0.128, 0.114, 0.011), lo_m, hi_m)

	# Mỏ cày ốp gầm động cơ (Lower Belly Cowl nhựa đen nhám nối chân yếm 2 bên ôm lấy đầu lốc máy)
	for side_bc: float in [-1.0, 1.0]:
		var bc_xf := Transform3D(
			Basis(Vector3.UP, side_bc * deg_to_rad(8.0)) * Basis(Vector3.RIGHT, deg_to_rad(-14.0)),
			Vector3(side_bc * 0.098, 0.238, 0.195 * z_scale)
		)
		_box_xf(b, "matte_plastic", bc_xf, Vector3(0.032, 0.096, 0.190 * z_scale), Color(0.68, 0.70, 0.76), hi_m)

	# Thanh gác chân trước + 2 đệm cao su để chân 2 bên
	_box_span(b, "matte_plastic", -0.172, 0.172, 0.168, 0.190, 0.046 * z_scale, 0.074 * z_scale, lo_m, hi_m)
	_box_span(b, "tire_rubber", -0.252, -0.170, 0.164, 0.196, 0.040 * z_scale, 0.080 * z_scale, lo_m, hi_m)
	_box_span(b, "tire_rubber", 0.170, 0.252, 0.164, 0.196, 0.040 * z_scale, 0.080 * z_scale, lo_m, hi_m)

	# Chân phanh sau & giò đạp nổ bên phải (-X); cần số bập bênh 2 đầu bên trái (+X)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[
			Vector3(-0.122, 0.205, -0.02 * z_scale),
			Vector3(-0.158, 0.195, 0.08 * z_scale),
			Vector3(-0.178, 0.224, 0.162 * z_scale),
		],
		[0.0085, 0.0085, 0.011], 8, lo_m, hi_m, true, true
	)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[
			Vector3(-0.114, 0.255, -0.04 * z_scale),
			Vector3(-0.146, 0.270, -0.14 * z_scale),
			Vector3(-0.176, 0.272, -0.14 * z_scale),
		],
		[0.0085, 0.008, 0.009], 8, lo_m, hi_m, true, true
	)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[
			Vector3(0.120, 0.235, 0.02 * z_scale),
			Vector3(0.158, 0.235, 0.132 * z_scale),
			Vector3(0.120, 0.235, 0.02 * z_scale),
			Vector3(0.156, 0.254, -0.092 * z_scale),
		],
		[0.008, 0.010, 0.008, 0.010], 8, lo_m, hi_m, true, true
	)

	# Gắp sau (Swingarm) 2 bên + Hộp bọc sên (xích) kín bên trái (+X)
	for side_sw: float in [-1.0, 1.0]:
		var sx: float = side_sw * 0.082
		var p0 := Vector3(sx, 0.258, -0.11 * z_scale)
		var p1 := Vector3(sx, wheel_r, z_rear - 0.022 * z_scale)
		var sw_dir: Vector3 = (p1 - p0).normalized()
		var sw_up: Vector3 = sw_dir.cross(Vector3.RIGHT).normalized()
		if sw_up.y < 0.0:
			sw_up = -sw_up
		var sw_bas := Basis(Vector3.RIGHT, sw_up, sw_dir)
		_box_xf(b, "silver_metal", Transform3D(sw_bas, (p0 + p1) * 0.5), Vector3(0.022, 0.042, p0.distance_to(p1)), lo_m, hi_m)

	var ch_p0 := Vector3(0.095, 0.258, -0.08 * z_scale)
	var ch_p1 := Vector3(0.095, wheel_r, z_rear)
	var ch_dir: Vector3 = (ch_p1 - ch_p0).normalized()
	var ch_up: Vector3 = ch_dir.cross(Vector3.RIGHT).normalized()
	if ch_up.y < 0.0:
		ch_up = -ch_up
	var ch_bas := Basis(Vector3.RIGHT, ch_up, ch_dir)
	_box_xf(b, "matte_plastic", Transform3D(ch_bas, (ch_p0 + ch_p1) * 0.5), Vector3(0.026, 0.102, ch_p0.distance_to(ch_p1)), lo_m, hi_m)
	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[Vector3(0.080, wheel_r, z_rear), Vector3(0.110, wheel_r, z_rear)],
		[0.064, 0.064], 14, lo_m, hi_m, true, true
	)

	# Cặp phuộc nhún lò xo sau (2 bên ±X) + càng nhôm tam giác gác chân sau
	for side_sh: float in [-1.0, 1.0]:
		var shx: float = side_sh * 0.096
		var sh_bot := Vector3(shx, wheel_r + 0.022, z_rear + 0.025 * z_scale)
		var sh_top := Vector3(shx, 0.565, z_rear + 0.135 * z_scale)
		FloraPalette.add_branch_chain(b, "chrome_inox", [sh_bot, sh_top], [0.012, 0.012], 8, lo_m, hi_m, true, true)
		var spring_rings: int = 7
		for sr_i: int in range(spring_rings):
			var st0: float = lerpf(0.16, 0.84, float(sr_i) / float(spring_rings))
			var st1: float = st0 + 0.052
			FloraPalette.add_branch_chain(
				b, "matte_plastic" if body_color_variant == 0 else "decal_red",
				[sh_bot.lerp(sh_top, st0), sh_bot.lerp(sh_top, st1)],
				[0.023, 0.023], 10, Color(0.72, 0.75, 0.82), hi_m, true, true
			)
		var peg_rear := Vector3(side_sh * 0.154, 0.315, -0.335 * z_scale)
		FloraPalette.add_branch_chain(
			b, "silver_metal",
			[Vector3(side_sh * 0.086, 0.395, -0.22 * z_scale), peg_rear, Vector3(side_sh * 0.086, 0.275, -0.18 * z_scale)],
			[0.013, 0.012, 0.013], 8, lo_m, hi_m, true, true
		)
		_box_span(
			b, "tire_rubber",
			minf(peg_rear.x, peg_rear.x + side_sh * 0.058),
			maxf(peg_rear.x, peg_rear.x + side_sh * 0.058),
			peg_rear.y - 0.012, peg_rear.y + 0.012,
			peg_rear.z - 0.017, peg_rear.z + 0.017,
			lo_m, hi_m
		)

	# Hệ thống ống xả (Pô xe) bên phải người lái (-X): bầu pô sơn đen nhám tương phản sắc nét với tấm ốp chống bỏng INOX sáng bóng!
	var muf_start := Vector3(-0.136, 0.205, -0.145 * z_scale)
	var muf_mid := Vector3(-0.156, 0.276, -0.440 * z_scale)
	var muf_end := Vector3(-0.162, 0.348, -0.730 * z_scale)
	var muf_tip := Vector3(-0.163, 0.360, -0.778 * z_scale)

	FloraPalette.add_branch_chain(
		b, "exhaust_black",
		[
			Vector3(-0.025, 0.230, 0.235 * z_scale),
			Vector3(-0.055, 0.148, 0.165 * z_scale),
			Vector3(-0.098, 0.152, 0.015 * z_scale),
			muf_start,
		],
		[0.0145, 0.0145, 0.0155, 0.019], 10, lo_m, hi_m, true, true
	)
	# Thân bầu pô đen tĩnh điện (nổi rõ hình khối đen trong IMG_5235!)
	FloraPalette.add_branch_chain(
		b, "exhaust_black",
		[muf_start, muf_start.lerp(muf_mid, 0.34), muf_mid, muf_end],
		[0.021, 0.043, 0.049, 0.046], 14, Color(0.68, 0.70, 0.76), Color(0.90, 0.92, 0.95), true, true
	)
	# Chụp đuôi pô mạ inox sáng + vòi xả nhỏ đen bên trong
	FloraPalette.add_branch_chain(
		b, "chrome_inox",
		[muf_end - (muf_tip - muf_end) * 0.14, muf_tip],
		[0.047, 0.034], 14, Color(0.84, 0.87, 0.92), Color.WHITE, false, true
	)
	FloraPalette.add_branch_chain(
		b, "exhaust_black",
		[muf_tip - (muf_tip - muf_end) * 0.04, muf_tip + (muf_tip - muf_end) * 0.22],
		[0.015, 0.014], 10, Color(0.55, 0.56, 0.60), Color(0.80, 0.82, 0.86), false, true
	)
	# Tấm ốp chống bỏng inox sáng bóng bên ngoài bầu pô đen + 2 ốc lục giác bắt ốp
	var sh_p0: Vector3 = muf_start.lerp(muf_end, 0.24) + Vector3(-0.049, 0.010, 0.0)
	var sh_p1: Vector3 = muf_start.lerp(muf_end, 0.84) + Vector3(-0.052, 0.010, 0.0)
	var sh_dir: Vector3 = (sh_p1 - sh_p0).normalized()
	var sh_up: Vector3 = Vector3.LEFT.cross(sh_dir).normalized()
	if sh_up.y < 0.0:
		sh_up = -sh_up
	var sh_bas := Basis(Vector3.LEFT, sh_up, sh_dir)
	_box_xf(b, "chrome_inox", Transform3D(sh_bas, (sh_p0 + sh_p1) * 0.5), Vector3(0.008, 0.054, sh_p0.distance_to(sh_p1)), Color(0.86, 0.89, 0.94), Color.WHITE)
	# Tay treo bầu pô nối lên cụm gác chân sau
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[muf_mid + Vector3(0.015, 0.040, -0.02 * z_scale), Vector3(-0.135, 0.315, -0.355 * z_scale)],
		[0.009, 0.009], 6, lo_m, hi_m, true, true
	)


func _build_center_and_side_stands(b: Builder, z_scale: float) -> void:
	var lo_s := Color(0.68, 0.70, 0.76)
	var hi_s := Color(0.92, 0.93, 0.96)
	var z_piv: float = -0.055 * z_scale
	var z_foot: float = -0.135 * z_scale

	_box_span(b, "matte_plastic", -0.095, 0.095, 0.158, 0.178, z_piv - 0.012, z_piv + 0.012, lo_s, hi_s)

	for side_st: float in [-1.0, 1.0]:
		var top_pt := Vector3(side_st * 0.078, 0.166, z_piv)
		var bot_pt := Vector3(side_st * 0.118, 0.014, z_foot)
		FloraPalette.add_branch_chain(b, "matte_plastic", [top_pt, bot_pt], [0.012, 0.011], 8, lo_s, hi_s, true, true)
		_box_span(
			b, "matte_plastic",
			side_st * 0.118 - 0.020, side_st * 0.118 + 0.020,
			0.000, 0.014,
			z_foot - 0.028, z_foot + 0.024,
			lo_s, hi_s
		)
	_box_span(b, "matte_plastic", -0.102, 0.102, 0.062, 0.078, lerpf(z_foot, z_piv, 0.36) - 0.009, lerpf(z_foot, z_piv, 0.36) + 0.009, lo_s, hi_s)
	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[Vector3(0.118, 0.015, z_foot), Vector3(0.164, 0.045, z_foot - 0.025 * z_scale)],
		[0.010, 0.011], 8, lo_s, hi_s, false, true
	)

	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[Vector3(0.115, 0.168, -0.08 * z_scale), Vector3(0.128, 0.132, -0.285 * z_scale)],
		[0.011, 0.010], 8, lo_s, hi_s, true, true
	)


func _build_bodywork_and_fairings(b: Builder, z_scale: float) -> void:
	var lo_b := Color(0.74, 0.76, 0.84)
	var hi_b := Color(0.95, 0.96, 0.98)

	# 1. Mặt nạ trước chữ V khí động học vuốt mượt (Front Nose Fairing)
	var nose_sections: Array = [
		_make_nose_v_ring(0.556 * z_scale, 0.578, 0.022, 0.016, 0.024, 0.012),
		_make_nose_v_ring(0.538 * z_scale, 0.648, 0.078, 0.032, 0.046, 0.016),
		_make_nose_v_ring(0.506 * z_scale, 0.728, 0.126, 0.040, 0.056, 0.018),
		_make_nose_v_ring(0.474 * z_scale, 0.795, 0.146, 0.038, 0.052, 0.014),
		_make_nose_v_ring(0.448 * z_scale, 0.840, 0.142, 0.028, 0.044, 0.010),
	]
	_loft_sections(b, "body_main", nose_sections, true, true, lo_b, hi_b)

	# Logo mạ crom nhỏ giữa mặt nạ chữ V + hốc gió đen dưới mũi mặt nạ
	var badge_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(0.0, 0.752, 0.514 * z_scale))
	_box_xf(b, "chrome_inox", badge_xf, Vector3(0.030, 0.024, 0.008), Color(0.88, 0.90, 0.96), Color.WHITE)
	var grille_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(0.0, 0.665, 0.542 * z_scale))
	_box_xf(b, "matte_plastic", grille_xf, Vector3(0.052, 0.068, 0.010), Color(0.60, 0.62, 0.68), hi_b)

	# Cặp dải viền trắng boomerang ôm sát má mặt nạ chữ V (dày nổi 4mm mượt mà, không gồ khối gạch!) + mắt xi-nhan vuốt chéo
	for side_n: float in [-1.0, 1.0]:
		var trim_pts: Array = [
			[0.036, 0.608, 0.550 * z_scale, 0.018],
			[0.072, 0.685, 0.526 * z_scale, 0.024],
			[0.112, 0.768, 0.494 * z_scale, 0.026],
			[0.132, 0.826, 0.465 * z_scale, 0.020],
		]
		var w_secs: Array = []
		for tp_raw: Variant in trim_pts:
			var tp: Array = tp_raw
			var tx: float = side_n * float(tp[0])
			var ty: float = float(tp[1])
			var tz: float = float(tp[2])
			var hw_t: float = float(tp[3])
			var xa: float = minf(tx - side_n * hw_t * 0.5, tx + side_n * hw_t * 0.5)
			var xb: float = maxf(tx - side_n * hw_t * 0.5, tx + side_n * hw_t * 0.5)
			w_secs.append([
				Vector3(xa, ty, tz + 0.006),
				Vector3(xb, ty, tz + 0.004),
				Vector3(xb, ty - 0.006, tz - 0.010),
				Vector3(xa, ty - 0.006, tz - 0.008),
			])
		_loft_sections(b, "trim_white", w_secs, true, true, lo_b, hi_b)

		# Đèn xi-nhan mắt cáo vuốt nhọn ôm phẳng theo sườn mặt nạ trước (nhô nhẹ +Z để nổi rõ từ chính diện)
		var blink_secs: Array = [
			[
				Vector3(minf(side_n * 0.062, side_n * 0.090), 0.708, 0.532 * z_scale),
				Vector3(maxf(side_n * 0.062, side_n * 0.090), 0.708, 0.526 * z_scale),
				Vector3(maxf(side_n * 0.062, side_n * 0.090), 0.700, 0.510 * z_scale),
				Vector3(minf(side_n * 0.062, side_n * 0.090), 0.700, 0.514 * z_scale),
			],
			[
				Vector3(minf(side_n * 0.094, side_n * 0.134), 0.785, 0.502 * z_scale),
				Vector3(maxf(side_n * 0.094, side_n * 0.134), 0.785, 0.492 * z_scale),
				Vector3(maxf(side_n * 0.094, side_n * 0.134), 0.774, 0.476 * z_scale),
				Vector3(minf(side_n * 0.094, side_n * 0.134), 0.774, 0.482 * z_scale),
			],
		]
		_loft_sections(b, "blinker_amber", blink_secs, true, true, Color(0.90, 0.88, 0.86), Color.WHITE)

	# 2. Yếm chắn gió hai bên (Dual Leg Shields) uốn cong khí động + viền chỉ trắng ôm mép ngoài tinh tế
	for side_y: float in [-1.0, 1.0]:
		var leg_sections: Array = []
		var y_stations: Array = [
			[0.245, 0.250 * z_scale, 0.086, 0.136, 0.088],
			[0.365, 0.332 * z_scale, 0.082, 0.174, 0.118],
			[0.505, 0.398 * z_scale, 0.078, 0.190, 0.128],
			[0.645, 0.436 * z_scale, 0.072, 0.178, 0.116],
			[0.765, 0.442 * z_scale, 0.068, 0.154, 0.096],
			[0.830, 0.432 * z_scale, 0.064, 0.132, 0.078],
		]
		for st_raw: Variant in y_stations:
			var st: Array = st_raw
			var cy: float = float(st[0])
			var cz: float = float(st[1])
			var x_in: float = float(st[2])
			var x_out: float = float(st[3])
			var dz: float = float(st[4])
			var xa: float = minf(side_y * x_in, side_y * x_out)
			var xb: float = maxf(side_y * x_in, side_y * x_out)
			leg_sections.append([
				Vector3(xa, cy, cz - dz * 0.50),
				Vector3(xb, cy, cz - dz * 0.26),
				Vector3(xb, cy, cz + dz * 0.48),
				Vector3(xa, cy, cz + dz * 0.36),
			])
		_loft_sections(b, "body_main", leg_sections, true, true, lo_b, hi_b)

		# Dải ốp trắng mỏng (5mm) chạy mượt theo mép cánh yếm ngoài (sát dáng Espero 50cc s040!)
		var side_trim_secs: Array = []
		var trim_y_pts: Array = [
			[0.345, 0.335 * z_scale, 0.164, 0.036],
			[0.495, 0.405 * z_scale, 0.188, 0.044],
			[0.650, 0.440 * z_scale, 0.176, 0.038],
		]
		for tp_y_raw: Variant in trim_y_pts:
			var tpy: Array = tp_y_raw
			var ty_c: float = float(tpy[0])
			var tz_c: float = float(tpy[1])
			var tx_o: float = float(tpy[2])
			var t_dz: float = float(tpy[3])
			var x0_t: float = minf(side_y * (tx_o - 0.004), side_y * (tx_o + 0.005))
			var x1_t: float = maxf(side_y * (tx_o - 0.004), side_y * (tx_o + 0.005))
			side_trim_secs.append([
				Vector3(x0_t, ty_c, tz_c - t_dz * 0.4),
				Vector3(x1_t, ty_c, tz_c - t_dz * 0.3),
				Vector3(x1_t, ty_c, tz_c + t_dz * 0.6),
				Vector3(x0_t, ty_c, tz_c + t_dz * 0.5),
			])
		_loft_sections(b, "trim_white", side_trim_secs, true, true, lo_b, hi_b)

	# Yếm trong nhựa đen nhám nối liền cột cổ xuống lườn giữa chữ U + gân sống giữa + ổ khóa tròn bạc + móc treo đồ
	var apron_sections: Array = [
		_make_rect_ring_y(0.340, 0.185 * z_scale, 0.084, 0.105 * z_scale),
		_make_rect_ring_y(0.450, 0.282 * z_scale, 0.094, 0.092 * z_scale),
		_make_rect_ring_y(0.610, 0.362 * z_scale, 0.114, 0.082 * z_scale),
		_make_rect_ring_y(0.775, 0.408 * z_scale, 0.122, 0.072 * z_scale),
		_make_rect_ring_y(0.842, 0.422 * z_scale, 0.104, 0.058 * z_scale),
	]
	_loft_sections(b, "matte_plastic", apron_sections, true, true, Color(0.70, 0.72, 0.78), hi_b)

	# Ổ khóa điện tròn viền bạc bên phải (-X) và móc treo cặp/mũ bảo hiểm ở giữa (nhìn rõ từ view_back như s040!)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[Vector3(-0.062, 0.715, 0.352 * z_scale), Vector3(-0.062, 0.718, 0.326 * z_scale)],
		[0.015, 0.015], 10, lo_b, hi_b, true, true
	)
	FloraPalette.add_branch_chain(
		b, "matte_plastic",
		[Vector3(0.0, 0.695, 0.345 * z_scale), Vector3(0.0, 0.695, 0.318 * z_scale), Vector3(0.0, 0.712, 0.316 * z_scale)],
		[0.008, 0.007, 0.007], 8, lo_b, hi_b, true, true
	)

	# 3. Ốp tam giác nhựa nhám dưới yên trước + Thân ốp sườn sau sơn bóng 10 trạm mượt chữ S (không gãy khúc!)
	var under_panel_secs: Array = [
		_make_body_hull_ring(0.240 * z_scale, 0.312, 0.452, 0.082, 0.090),
		_make_body_hull_ring(0.110 * z_scale, 0.318, 0.446, 0.086, 0.094),
		_make_body_hull_ring(-0.020 * z_scale, 0.342, 0.560, 0.098, 0.108),
		_make_body_hull_ring(-0.160 * z_scale, 0.398, 0.575, 0.102, 0.110),
		_make_body_hull_ring(-0.300 * z_scale, 0.485, 0.592, 0.096, 0.104),
	]
	_loft_sections(b, "matte_plastic", under_panel_secs, true, true, Color(0.70, 0.72, 0.78), hi_b)

	var tail_fairing_secs: Array = [
		_make_body_hull_ring(0.035 * z_scale, 0.535, 0.640, 0.094, 0.106),
		_make_body_hull_ring(-0.100 * z_scale, 0.545, 0.652, 0.108, 0.120),
		_make_body_hull_ring(-0.240 * z_scale, 0.565, 0.666, 0.114, 0.125),
		_make_body_hull_ring(-0.380 * z_scale, 0.596, 0.682, 0.110, 0.121),
		_make_body_hull_ring(-0.510 * z_scale, 0.625, 0.698, 0.102, 0.112),
		_make_body_hull_ring(-0.630 * z_scale, 0.636, 0.706, 0.090, 0.099),
		_make_body_hull_ring(-0.735 * z_scale, 0.642, 0.706, 0.076, 0.084),
		_make_body_hull_ring(-0.805 * z_scale, 0.646, 0.700, 0.060, 0.068),
	]
	_loft_sections(b, "body_main", tail_fairing_secs, true, true, lo_b, hi_b)

	# Bộ tem thể thao mỏng ôm sát sườn sau (nổi đúng 3.5mm theo độ thuôn của ốp sườn, không thò khối vuông!)
	for side_t: float in [-1.0, 1.0]:
		var decal_w_secs: Array = []
		var decal_r_secs: Array = []
		var d_stations: Array = [
			[-0.140 * z_scale, 0.602, 0.121, 0.016],
			[-0.360 * z_scale, 0.642, 0.121, 0.020],
			[-0.580 * z_scale, 0.674, 0.104, 0.015],
			[-0.715 * z_scale, 0.684, 0.086, 0.008],
		]
		for ds_raw: Variant in d_stations:
			var ds: Array = ds_raw
			var dz_s: float = float(ds[0])
			var dy_s: float = float(ds[1])
			var dx_s: float = float(ds[2])
			var dh_s: float = float(ds[3])
			var x_in_d: float = minf(side_t * (dx_s - 0.003), side_t * (dx_s + 0.0035))
			var x_out_d: float = maxf(side_t * (dx_s - 0.003), side_t * (dx_s + 0.0035))
			decal_w_secs.append([
				Vector3(x_in_d, dy_s + dh_s, dz_s),
				Vector3(x_out_d, dy_s + dh_s, dz_s),
				Vector3(x_out_d, dy_s - dh_s, dz_s),
				Vector3(x_in_d, dy_s - dh_s, dz_s),
			])
			var x_out_r: float = maxf(side_t * (dx_s - 0.002), side_t * (dx_s + 0.0045))
			var x_in_r: float = minf(side_t * (dx_s - 0.002), side_t * (dx_s + 0.0045))
			decal_r_secs.append([
				Vector3(x_in_r, dy_s + dh_s * 0.48, dz_s),
				Vector3(x_out_r, dy_s + dh_s * 0.48, dz_s),
				Vector3(x_out_r, dy_s + dh_s * 0.04, dz_s),
				Vector3(x_in_r, dy_s + dh_s * 0.04, dz_s),
			])
		_loft_sections(b, "trim_white", decal_w_secs, true, true, lo_b, hi_b)
		_loft_sections(b, "decal_red", decal_r_secs, true, true, lo_b, hi_b)


func _build_center_wire_baga(b: Builder, z_scale: float) -> void:
	# Baga giữa khung inox 4 nan uốn lượn theo hõm lườn chữ U (rất nổi bật trong ảnh thực địa 3a76705be9_s040!)
	var lo_i := Color(0.84, 0.87, 0.92)
	var hi_i := Color.WHITE
	var z0: float = 0.045 * z_scale
	var zm: float = 0.165 * z_scale
	var z1: float = 0.290 * z_scale
	var y0: float = 0.545
	var ym: float = 0.562
	var y1: float = 0.605
	var bx: float = 0.074

	var rim_pts: Array = [
		Vector3(-bx, y0 - 0.065, z0),
		Vector3(-bx, y0, z0),
		Vector3(-bx, ym, zm),
		Vector3(-bx * 0.92, y1, z1),
		Vector3(bx * 0.92, y1, z1),
		Vector3(bx, ym, zm),
		Vector3(bx, y0, z0),
		Vector3(bx, y0 - 0.065, z0),
	]
	FloraPalette.add_branch_chain(
		b, "chrome_inox", rim_pts,
		[0.006, 0.0065, 0.0065, 0.0065, 0.0065, 0.0065, 0.0065, 0.006],
		8, lo_i, hi_i, true, true
	)
	FloraPalette.add_branch_chain(b, "chrome_inox", [Vector3(-bx, y0, z0), Vector3(bx, y0, z0)], [0.006, 0.006], 8, lo_i, hi_i, true, true)
	FloraPalette.add_branch_chain(b, "chrome_inox", [Vector3(-bx, ym, zm), Vector3(bx, ym, zm)], [0.0055, 0.0055], 8, lo_i, hi_i, true, true)
	for rx: float in [-0.036, 0.0, 0.036]:
		FloraPalette.add_branch_chain(
			b, "chrome_inox",
			[Vector3(rx, y0, z0), Vector3(rx, ym, zm), Vector3(rx, y1, z1)],
			[0.005, 0.005, 0.005], 6, lo_i, hi_i, false, false
		)
	for side_leg: float in [-1.0, 1.0]:
		FloraPalette.add_branch_chain(
			b, "chrome_inox",
			[Vector3(side_leg * bx * 0.90, y1, z1 - 0.015 * z_scale), Vector3(side_leg * (bx + 0.014), 0.465, z1 - 0.005 * z_scale)],
			[0.006, 0.006], 6, lo_i, hi_i, true, true
		)


func _build_hanging_helmet(b: Builder, z_scale: float) -> void:
	var h_center := Vector3(-0.145, 0.725, 0.345 * z_scale)
	var prof: Array[Vector2] = [
		Vector2(0.001, 0.115),
		Vector2(0.058, 0.106),
		Vector2(0.098, 0.075),
		Vector2(0.114, 0.025),
		Vector2(0.114, 0.000),
		Vector2(0.098, 0.000),
		Vector2(0.088, 0.055),
		Vector2(0.001, 0.092),
	]
	FloraPalette.add_revolved_profile(b, "trim_white", h_center, prof, 14, true, true, Color(0.82, 0.84, 0.90), Color.WHITE)


func _build_two_tier_seat_and_tail(b: Builder, z_scale: float) -> void:
	var lo_s := Color(0.72, 0.74, 0.80)
	var hi_s := Color(0.95, 0.96, 0.98)

	# 1. Yên đôi bọc da đen mịn (seat_vinyl pattern 11 sạch đốm camo!) phân 2 tầng rõ nét (yên trước 0.724m -> bậc yên sau 0.770m)
	var seat_stations: Array = [
		[0.082 * z_scale, 0.625, 0.692, 0.064, 0.048],
		[-0.020 * z_scale, 0.634, 0.726, 0.108, 0.090],
		[-0.145 * z_scale, 0.644, 0.722, 0.126, 0.108],
		[-0.255 * z_scale, 0.654, 0.732, 0.126, 0.108],
		[-0.345 * z_scale, 0.668, 0.764, 0.122, 0.104],
		[-0.475 * z_scale, 0.682, 0.770, 0.118, 0.100],
		[-0.600 * z_scale, 0.694, 0.762, 0.098, 0.082],
		[-0.692 * z_scale, 0.702, 0.740, 0.068, 0.050],
	]
	var seat_sections: Array = []
	for st_raw: Variant in seat_stations:
		var st: Array = st_raw
		seat_sections.append(_make_cushion_ring(float(st[0]), float(st[1]), float(st[2]), float(st[3]), float(st[4])))
	_loft_sections(b, "seat_vinyl", seat_sections, true, true, lo_s, hi_s)

	# 2. Tay dắt sau / Baga sau chữ U sơn đen bóng ôm gọn đuôi yên (hạ thấp vừa tầm y=0.748m để không nhô cao giả quai đèn khi nhìn chính diện!)
	var grab_pts: Array = [
		Vector3(-0.102, 0.704, -0.565 * z_scale),
		Vector3(-0.106, 0.728, -0.680 * z_scale),
		Vector3(-0.072, 0.744, -0.768 * z_scale),
		Vector3(0.0, 0.748, -0.790 * z_scale),
		Vector3(0.072, 0.744, -0.768 * z_scale),
		Vector3(0.106, 0.728, -0.680 * z_scale),
		Vector3(0.102, 0.704, -0.565 * z_scale),
	]
	FloraPalette.add_branch_chain(
		b, "body_main", grab_pts,
		[0.013, 0.014, 0.014, 0.014, 0.014, 0.014, 0.013],
		10, Color(0.74, 0.76, 0.84), hi_s, true, true
	)

	# 3. Cụm đèn hậu đỏ vuốt nhọn đa diện + 2 xi-nhan vàng ôm vát đuôi xe (-Z)
	var tl_secs: Array = [
		_make_rect_ring_z(-0.785 * z_scale, 0.675, 0.054, 0.028, 0.026),
		_make_rect_ring_z(-0.818 * z_scale, 0.674, 0.044, 0.024, 0.022),
		_make_rect_ring_z(-0.830 * z_scale, 0.673, 0.026, 0.016, 0.015),
	]
	_loft_sections(b, "taillight_red", tl_secs, true, true, Color(0.88, 0.88, 0.90), Color.WHITE)

	for side_tl: float in [-1.0, 1.0]:
		var bl_xf := Transform3D(
			Basis(Vector3.UP, -side_tl * deg_to_rad(24.0)),
			Vector3(side_tl * 0.062, 0.674, -0.798 * z_scale)
		)
		_box_xf(b, "blinker_amber", bl_xf, Vector3(0.030, 0.040, 0.028), Color(0.88, 0.88, 0.90), Color.WHITE)

	# 4. Chắn bùn sau (dè sau nhựa đen nhám) + đèn phản quang đỏ + Biển số trắng '47-AB / 052.89'
	var rf_sections: Array = [
		_make_rect_ring_z(-0.755 * z_scale, 0.634, 0.074, 0.020, 0.014),
		_make_rect_ring_z(-0.825 * z_scale, 0.562, 0.076, 0.018, 0.014),
		_make_rect_ring_z(-0.892 * z_scale, 0.468, 0.072, 0.016, 0.012),
		_make_rect_ring_z(-0.940 * z_scale, 0.372, 0.058, 0.014, 0.010),
	]
	_loft_sections(b, "matte_plastic", rf_sections, true, true, Color(0.68, 0.70, 0.76), hi_s)

	var refl_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(22.0)), Vector3(0.0, 0.598, -0.824 * z_scale))
	_box_xf(b, "taillight_red", refl_xf, Vector3(0.054, 0.020, 0.012), Color(0.88, 0.88, 0.90), Color.WHITE)

	if show_license_plate:
		var plate_tilt := Basis(Vector3.RIGHT, deg_to_rad(22.0))
		var plate_c := Vector3(0.0, 0.495, -0.9175 * z_scale)
		var plate_w: float = 0.190
		var plate_h: float = 0.138
		var plate_t: float = 0.008
		_box_xf(b, "silver_metal", Transform3D(plate_tilt, plate_c), Vector3(plate_w + 0.008, plate_h + 0.008, plate_t), Color(0.80, 0.83, 0.88), Color.WHITE)

		var n_back: Vector3 = (plate_tilt * Vector3.FORWARD).normalized()
		var u_up: Vector3 = (plate_tilt * Vector3.UP).normalized()
		var face_c: Vector3 = plate_c + n_back * (plate_t * 0.5 + 0.0015)
		var phw: float = plate_w * 0.5
		var phh: float = plate_h * 0.5
		var p_tl: Vector3 = face_c + Vector3.RIGHT * phw + u_up * phh
		var p_tr: Vector3 = face_c - Vector3.RIGHT * phw + u_up * phh
		var p_br: Vector3 = face_c - Vector3.RIGHT * phw - u_up * phh
		var p_bl: Vector3 = face_c + Vector3.RIGHT * phw - u_up * phh
		b.tri("plate_47ab", [p_tl, p_tr, p_br], [n_back, n_back, n_back], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
		b.tri("plate_47ab", [p_tl, p_br, p_bl], [n_back, n_back, n_back], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])


func _build_headlight_handlebars_and_mirrors(b: Builder, hw_bar: float, z_scale: float) -> void:
	var lo_h := Color(0.74, 0.76, 0.84)
	var hi_h := Color(0.95, 0.96, 0.98)
	var z_head: float = 0.432 * z_scale
	var y_head: float = 0.896

	# 1. Cụm đầu đèn pha cánh én (Winged Handlebar Cowling): mào trên vồng cao che gọn, mặt sau vát lộ trọn vẹn đồng hồ công-tơ-mét!
	var cowl_front_sections: Array = [
		_make_rect_ring_z(z_head - 0.006 * z_scale, y_head + 0.008, 0.168, 0.058, 0.046),
		_make_rect_ring_z(z_head + 0.038 * z_scale, y_head + 0.004, 0.148, 0.052, 0.042),
		_make_rect_ring_z(z_head + 0.074 * z_scale, y_head - 0.004, 0.106, 0.042, 0.034),
	]
	_loft_sections(b, "body_main", cowl_front_sections, true, true, lo_h, hi_h)

	# Ốp bợ cổ sau nhựa đen nhám (lùi thấp mặt sau để KHÔNG che mặt đồng hồ công-tơ-mét!)
	var cowl_rear_sections: Array = [
		_make_rect_ring_z(z_head - 0.048 * z_scale, y_head - 0.008, 0.138, 0.036, 0.034),
		_make_rect_ring_z(z_head - 0.006 * z_scale, y_head + 0.006, 0.166, 0.054, 0.044),
	]
	_loft_sections(b, "matte_plastic", cowl_rear_sections, true, true, Color(0.68, 0.70, 0.76), hi_h)

	# Mào chắn gió đen bóng phía trên chóa đèn pha (Visor brow đặc trưng xe số Wave/Sirius)
	var visor_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)), Vector3(0.0, y_head + 0.054, z_head + 0.024 * z_scale))
	_box_xf(b, "body_main", visor_xf, Vector3(0.168, 0.018, 0.068), lo_h, hi_h)

	# Chóa kính đèn pha đa diện hướng +Z + 2 mắt đèn demi góc vát
	var hl_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(6.0)), Vector3(0.0, y_head - 0.004, z_head + 0.070 * z_scale))
	_box_xf(b, "headlight_lens", hl_xf, Vector3(0.148, 0.072, 0.018), Color(0.92, 0.94, 0.98), Color.WHITE)
	for side_hl: float in [-1.0, 1.0]:
		var corner_xf := Transform3D(
			Basis(Vector3.UP, side_hl * deg_to_rad(26.0)) * Basis(Vector3.RIGHT, deg_to_rad(6.0)),
			Vector3(side_hl * 0.106, y_head + 0.004, z_head + 0.052 * z_scale)
		)
		_box_xf(b, "headlight_lens", corner_xf, Vector3(0.054, 0.054, 0.016), Color(0.90, 0.92, 0.96), Color.WHITE)

	# Mặt đồng hồ công-tơ-mét đặt nổi hoàn toàn trên bợ cổ sau (+48° hướng về người lái -Z/+Y, nhìn cực rõ trong view_back.png!)
	var dial_tilt := Basis(Vector3.RIGHT, deg_to_rad(48.0))
	var dial_c := Vector3(0.0, y_head + 0.036, z_head - 0.034 * z_scale)
	_box_xf(b, "matte_plastic", Transform3D(dial_tilt, dial_c), Vector3(0.166, 0.086, 0.018), Color(0.68, 0.70, 0.76), hi_h)
	var n_dial: Vector3 = (dial_tilt * Vector3.FORWARD).normalized()
	var u_dial: Vector3 = (dial_tilt * Vector3.UP).normalized()
	var d_face: Vector3 = dial_c + n_dial * 0.0108
	var dhw: float = 0.076
	var dhh: float = 0.036
	var d_tl: Vector3 = d_face + Vector3.RIGHT * dhw + u_dial * dhh
	var d_tr: Vector3 = d_face - Vector3.RIGHT * dhw + u_dial * dhh
	var d_br: Vector3 = d_face - Vector3.RIGHT * dhw - u_dial * dhh
	var d_bl: Vector3 = d_face + Vector3.RIGHT * dhw - u_dial * dhh
	b.tri("speedo_dial", [d_tl, d_tr, d_br], [n_dial, n_dial, n_dial], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("speedo_dial", [d_tl, d_br, d_bl], [n_dial, n_dial, n_dial], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])

	# 2. Cánh ốp nhựa che cổ ghi-đông + cùm công tắc + bao tay cao su đen + gù inox (chuẩn handlebar_width = 0.72m)
	var grip_out_x: float = hw_bar - 0.015
	for side_g: float in [-1.0, 1.0]:
		var p_sw := Vector3(side_g * 0.156, y_head - 0.002, z_head - 0.016 * z_scale)
		var p_grip_in := Vector3(side_g * 0.222, y_head - 0.008, z_head - 0.034 * z_scale)
		var p_grip_out := Vector3(side_g * grip_out_x, y_head - 0.018, z_head - 0.064 * z_scale)
		var p_bar_end := Vector3(side_g * (hw_bar - 0.0038), y_head - 0.019, z_head - 0.067 * z_scale)

		# Cánh én ốp nối từ đầu đèn ra cùm công tắc (y hệt ảnh thực tế s040!)
		var shroud_secs: Array = [
			_make_rect_ring_x(side_g * 0.145, y_head + 0.002, z_head + 0.004 * z_scale, 0.038, 0.044),
			_make_rect_ring_x(side_g * 0.205, y_head - 0.005, z_head - 0.024 * z_scale, 0.026, 0.030),
		]
		_loft_sections(b, "matte_plastic", shroud_secs, true, true, Color(0.68, 0.70, 0.76), hi_h)

		var sw_xf := Transform3D(Basis(Vector3.UP, -side_g * deg_to_rad(13.0)), p_grip_in.lerp(p_sw, 0.22))
		_box_xf(b, "matte_plastic", sw_xf, Vector3(0.042, 0.050, 0.048), Color(0.66, 0.68, 0.74), hi_h)
		_box_xf(b, "decal_red", Transform3D(sw_xf.basis, sw_xf.origin + Vector3(0.0, -0.010, -0.025)), Vector3(0.013, 0.011, 0.007), Color.WHITE, Color.WHITE)

		FloraPalette.add_branch_chain(b, "tire_rubber", [p_grip_in, p_grip_out], [0.0175, 0.0165], 10, lo_h, hi_h, true, true)
		FloraPalette.add_branch_chain(b, "chrome_inox", [p_grip_out, p_bar_end], [0.0165, 0.0145], 10, Color(0.84, 0.87, 0.92), Color.WHITE, false, true)

	# Tay phanh trước hợp kim bạc bên phải người lái (-X)
	FloraPalette.add_branch_chain(
		b, "silver_metal",
		[
			Vector3(-0.215, y_head - 0.008, z_head - 0.010 * z_scale),
			Vector3(-0.265, y_head - 0.013, z_head + 0.003 * z_scale),
			Vector3(-minf(0.334, hw_bar - 0.024), y_head - 0.019, z_head - 0.021 * z_scale),
		],
		[0.0075, 0.0065, 0.0065], 8, Color(0.84, 0.86, 0.92), Color.WHITE, true, true
	)

	# 3. Cặp gương chiếu hậu chân sắt đen uốn cong + Bầu gương OVAL HÌNH GIỌT NƯỚC bo tròn 10 cạnh (đỉnh chạm đúng Y = 1.080m!)
	var mir_out_x: float = maxf(0.282, hw_bar - 0.058)
	for side_m: float in [-1.0, 1.0]:
		var stem_base := Vector3(side_m * 0.188, y_head + 0.024, z_head - 0.012 * z_scale)
		var stem_knee := Vector3(side_m * (mir_out_x - 0.038), 1.008, z_head - 0.022 * z_scale)
		var mir_center := Vector3(side_m * mir_out_x, 1.0471, z_head - 0.028 * z_scale)
		# Chụp cao su chân gương + thanh sắt đen uốn 2 khúc
		FloraPalette.add_branch_chain(
			b, "tire_rubber",
			[stem_base - Vector3(0.0, 0.006, 0.0), stem_base + Vector3(side_m * 0.008, 0.022, 0.0)],
			[0.012, 0.009], 8, lo_h, hi_h, true, true
		)
		FloraPalette.add_branch_chain(
			b, "matte_plastic",
			[stem_base, stem_knee, mir_center + Vector3(-side_m * 0.026, -0.008, 0.010)],
			[0.007, 0.006, 0.006], 8, Color(0.66, 0.68, 0.74), hi_h, true, true
		)
		_build_oval_mirror_head(b, mir_center, side_m)


func _build_oval_mirror_head(b: Builder, center: Vector3, side_m: float) -> void:
	# Bầu gương hình giọt nước bo tròn 10 cạnh (không còn vuông góc như V0!), mặt sau vồng khí động, mặt kính sáng phía -Z
	var bas := Basis(Vector3.UP, -side_m * deg_to_rad(13.0)) * Basis(Vector3.FORWARD, side_m * deg_to_rad(5.0))
	var xf := Transform3D(bas, center)
	var hw: float = 0.054
	var hh: float = 0.0345

	var ring_back: Array[Vector3] = []
	var ring_mid: Array[Vector3] = []
	var ring_bezel: Array[Vector3] = []
	var ring_glass: Array[Vector3] = []
	var segs: int = 10
	for i: int in range(segs):
		var a: float = TAU * float(i) / float(segs)
		var ca: float = cos(a)
		var sa: float = sin(a)
		# Dáng giọt nước: đầu trong (gần cọng gương) hơi thon, đầu ngoài bầu tròn
		var tear: float = 1.0 + 0.12 * (ca * side_m)
		var lx: float = ca * hw
		var ly: float = sa * hh * tear
		ring_back.append(xf * Vector3(lx * 0.52, ly * 0.52, 0.016))
		ring_mid.append(xf * Vector3(lx, ly, 0.003))
		ring_bezel.append(xf * Vector3(lx * 0.98, ly * 0.98, -0.008))
		ring_glass.append(xf * Vector3(lx * 0.86, ly * 0.86, -0.0092))

	_loft_sections(b, "matte_plastic", [ring_back, ring_mid, ring_bezel], true, true, Color(0.68, 0.70, 0.76), Color(0.92, 0.93, 0.96))

	# Mặt kính gương sáng phản chiếu phía -Z
	var n_glass: Vector3 = (bas * Vector3.FORWARD).normalized()
	var c_glass: Vector3 = xf * Vector3(0.0, 0.0, -0.0092)
	for i: int in range(segs):
		var j: int = (i + 1) % segs
		b.tri("mirror_glass", [c_glass, ring_glass[i], ring_glass[j]], [n_glass, n_glass, n_glass], Builder.NO_UV, [Color.WHITE, Color.WHITE, Color.WHITE])


# =============================================================================
# TEXTURE PIXEL-ART THỦ TỤC (BIỂN SỐ ĐẮK LẮK '47-AB' & ĐỒNG HỒ CÔNG-TƠ-MÉT)
# =============================================================================

func _make_license_plate_image() -> Image:
	var w: int = 32
	var h: int = 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_hi := Color.html("#f4f6f2")
	var bg_lo := Color.html("#dfe4ec")
	var border := Color.html("#1b2029")
	var ink := Color.html("#141821")
	var bolt := Color.html("#8b95a6")

	for y: int in range(h):
		var row_c: Color = bg_hi.lerp(bg_lo, float(y) / float(h - 1) * 0.42)
		for x: int in range(w):
			var is_edge: bool = (x == 0 or x == w - 1 or y == 0 or y == h - 1)
			var is_inner_b: bool = (x == 1 or x == w - 2 or y == 1 or y == h - 2)
			if is_edge:
				img.set_pixel(x, y, Color.html("#aeb6c4"))
			elif is_inner_b:
				img.set_pixel(x, y, border)
			else:
				img.set_pixel(x, y, row_c)

	img.set_pixel(5, 3, bolt)
	img.set_pixel(w - 6, 3, bolt)

	var glyphs: Dictionary = {
		"4": ["101", "101", "111", "001", "001"],
		"7": ["111", "001", "010", "010", "010"],
		"-": ["000", "000", "111", "000", "000"],
		"A": ["010", "101", "111", "101", "101"],
		"B": ["110", "101", "110", "101", "110"],
		"0": ["111", "101", "101", "101", "111"],
		"5": ["111", "100", "111", "001", "111"],
		"2": ["111", "001", "111", "100", "111"],
		"8": ["111", "101", "111", "101", "111"],
		"9": ["111", "101", "111", "001", "111"],
	}
	_draw_glyph_row(img, glyphs, ["4", "7", "-", "A", "B"], 5, 5, ink)
	_draw_glyph_row(img, glyphs, ["0", "5", "2"], 4, 14, ink)
	img.set_pixel(16, 18, ink)
	_draw_glyph_row(img, glyphs, ["8", "9"], 19, 14, ink)
	return img


func _draw_glyph_row(img: Image, glyphs: Dictionary, chars: Array, start_x: int, start_y: int, col: Color) -> void:
	var cx: int = start_x
	for ch_raw: Variant in chars:
		var ch: String = String(ch_raw)
		if glyphs.has(ch):
			var rows: Array = glyphs[ch]
			for ry: int in range(rows.size()):
				var line_s: String = String(rows[ry])
				for rx: int in range(line_s.length()):
					if line_s[rx] == "1":
						var px: int = cx + rx
						var py: int = start_y + ry
						if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
							img.set_pixel(px, py, col)
		cx += 4


func _make_speedometer_image() -> Image:
	var w: int = 32
	var h: int = 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bezel := Color.html("#222733")
	var rim_silver := Color.html("#98a3b5")
	var face := Color.html("#0d1118")
	var tick := Color.html("#eef3fa")
	var needle := Color.html("#ff5226")
	var green_n := Color.html("#3fe065")
	var amber := Color.html("#ffaa2b")

	img.fill(bezel)
	for y: int in range(1, h - 1):
		for x: int in range(2, w - 2):
			var dx: float = (float(x) - 15.5) / 13.0
			var dy: float = (float(y) - 8.0) / 6.6
			var d2: float = dx * dx + dy * dy
			if d2 <= 1.0 and d2 >= 0.80:
				img.set_pixel(x, y, rim_silver)
			elif d2 < 0.80:
				img.set_pixel(x, y, face)

	for ang_i: int in range(9):
		var a: float = lerpf(PI * 1.10, PI * 1.90, float(ang_i) / 8.0)
		var tx: int = clampi(int(roundf(15.5 + cos(a) * 8.2)), 3, w - 4)
		var ty: int = clampi(int(roundf(10.8 + sin(a) * 5.2)), 2, h - 3)
		img.set_pixel(tx, ty, tick)
	for r_n: int in range(6):
		img.set_pixel(15 - r_n / 2, 11 - r_n, needle)
	img.set_pixel(15, 11, tick)
	img.set_pixel(16, 11, tick)
	# Đèn xi-nhan trái cam + báo xăng trắng + đèn mo N xanh lá sáng rõ
	img.set_pixel(6, 8, amber)
	img.set_pixel(6, 9, amber)
	img.set_pixel(24, 8, green_n)
	img.set_pixel(25, 8, green_n)
	img.set_pixel(24, 9, green_n)
	return img


# =============================================================================
# PRIMITIVE HÌNH HỌC 3D KÍN ĐÁY 100% (KHÔNG LỖI NORMAL, KHÔNG HỞ GẦM)
# =============================================================================

func _box_span(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis.IDENTITY, ctr), Vector3(sx, sy, sz), lo, hi, true)


func _box_xf(b: Builder, key: String, xf: Transform3D, size: Vector3, lo: Color, hi: Color) -> void:
	if size.x < 1e-4 or size.y < 1e-4 or size.z < 1e-4:
		return
	b.box(key, xf, size, lo, hi, true)


func _make_nose_v_ring(z: float, cy: float, hx: float, hy_top: float, hy_bot: float, prow_dz: float) -> Array[Vector3]:
	return [
		Vector3(0.0, cy + hy_top, z + prow_dz),
		Vector3(hx * 0.80, cy + hy_top * 0.82, z + prow_dz * 0.35),
		Vector3(hx, cy, z - prow_dz * 0.25),
		Vector3(hx * 0.65, cy - hy_bot, z - prow_dz * 0.45),
		Vector3(0.0, cy - hy_bot * 1.05, z + prow_dz * 0.65),
		Vector3(-hx * 0.65, cy - hy_bot, z - prow_dz * 0.45),
		Vector3(-hx, cy, z - prow_dz * 0.25),
		Vector3(-hx * 0.80, cy + hy_top * 0.82, z + prow_dz * 0.35),
	]


func _make_rect_ring_z(z: float, cy: float, hx: float, hy_top: float, hy_bot: float) -> Array[Vector3]:
	return [
		Vector3(-hx * 0.78, cy + hy_top, z),
		Vector3(hx * 0.78, cy + hy_top, z),
		Vector3(hx, cy, z),
		Vector3(hx * 0.72, cy - hy_bot, z),
		Vector3(-hx * 0.72, cy - hy_bot, z),
		Vector3(-hx, cy, z),
	]


func _make_rect_ring_x(x: float, cy: float, cz: float, hy: float, hz: float) -> Array[Vector3]:
	return [
		Vector3(x, cy + hy, cz - hz * 0.7),
		Vector3(x, cy + hy, cz + hz * 0.7),
		Vector3(x, cy, cz + hz),
		Vector3(x, cy - hy, cz + hz * 0.65),
		Vector3(x, cy - hy, cz - hz * 0.65),
		Vector3(x, cy, cz - hz),
	]


func _make_rect_ring_y(y: float, cz: float, hx: float, hz: float) -> Array[Vector3]:
	return [
		Vector3(-hx, y, cz - hz),
		Vector3(hx, y, cz - hz),
		Vector3(hx, y, cz + hz),
		Vector3(-hx, y, cz + hz),
	]


func _make_body_hull_ring(z: float, y_bot: float, y_top: float, hx_top: float, hx_mid: float) -> Array[Vector3]:
	var y_mid: float = lerpf(y_bot, y_top, 0.56)
	var hx_bot: float = hx_mid * 0.70
	return [
		Vector3(-hx_top, y_top, z),
		Vector3(hx_top, y_top, z),
		Vector3(hx_mid, y_mid, z),
		Vector3(hx_bot, y_bot, z),
		Vector3(-hx_bot, y_bot, z),
		Vector3(-hx_mid, y_mid, z),
	]


func _make_cushion_ring(z: float, y_bot: float, y_top: float, hw_bot: float, hw_top: float) -> Array[Vector3]:
	var y_crown: float = lerpf(y_bot, y_top, 0.90)
	var y_sh: float = lerpf(y_bot, y_top, 0.68)
	return [
		Vector3(-hw_top * 0.42, y_top, z),
		Vector3(hw_top * 0.42, y_top, z),
		Vector3(hw_top * 0.86, y_crown, z),
		Vector3(hw_top, y_sh, z),
		Vector3(hw_bot, y_bot, z),
		Vector3(-hw_bot, y_bot, z),
		Vector3(-hw_top, y_sh, z),
		Vector3(-hw_top * 0.86, y_crown, z),
	]


func _revolve_x_closed(b: Builder, key: String, center: Vector3, profile_xr: Array[Vector2], segs: int, lo: Color, hi: Color) -> void:
	var m: int = profile_xr.size()
	if m < 3 or segs < 6:
		return

	var c2d := Vector2.ZERO
	var r_max: float = 0.001
	for p2: Vector2 in profile_xr:
		c2d += p2
		r_max = maxf(r_max, p2.y)
	c2d /= float(m)

	for k: int in range(m):
		var k_next: int = (k + 1) % m
		var p0: Vector2 = profile_xr[k]
		var p1: Vector2 = profile_xr[k_next]
		var edge: Vector2 = p1 - p0
		if edge.length_squared() < 1e-10:
			continue
		var mid2: Vector2 = (p0 + p1) * 0.5
		var n2 := Vector2(edge.y, -edge.x).normalized()
		if n2.dot(mid2 - c2d) < 0.0:
			n2 = -n2

		for s: int in range(segs):
			var a0: float = -PI * 0.5 + TAU * float(s) / float(segs)
			var a1: float = -PI * 0.5 + TAU * float(s + 1) / float(segs)
			var rd0 := Vector3(0.0, sin(a0), cos(a0))
			var rd1 := Vector3(0.0, sin(a1), cos(a1))
			var rdm := Vector3(0.0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5))

			var v00: Vector3 = center + Vector3(p0.x, 0.0, 0.0) + rd0 * p0.y
			var v10: Vector3 = center + Vector3(p0.x, 0.0, 0.0) + rd1 * p0.y
			var v11: Vector3 = center + Vector3(p1.x, 0.0, 0.0) + rd1 * p1.y
			var v01: Vector3 = center + Vector3(p1.x, 0.0, 0.0) + rd0 * p1.y

			var nw: Vector3 = (Vector3(n2.x, 0.0, 0.0) + rdm * n2.y).normalized()
			var shade_t: float = clampf(((v00.y + v11.y) * 0.5 - (center.y - r_max)) / (r_max * 2.0), 0.0, 1.0)
			var c_face: Color = lo.lerp(hi, 0.28 + 0.72 * shade_t)
			b.quad(key, v00, v10, v11, v01, nw, c_face, c_face)


func _loft_sections(b: Builder, key: String, sections: Array, cap_start: bool, cap_end: bool, lo: Color, hi: Color) -> void:
	var n_sec: int = sections.size()
	if n_sec < 2:
		return
	var ring0: Array = sections[0]
	var k_cnt: int = ring0.size()
	if k_cnt < 3:
		return

	var centers: Array[Vector3] = []
	centers.resize(n_sec)
	for i: int in range(n_sec):
		var ring: Array = sections[i]
		var acc := Vector3.ZERO
		for k: int in range(k_cnt):
			var pt: Vector3 = ring[k]
			acc += pt
		centers[i] = acc / float(k_cnt)

	for i: int in range(n_sec - 1):
		var r_a: Array = sections[i]
		var r_b: Array = sections[i + 1]
		var c_mid: Vector3 = (centers[i] + centers[i + 1]) * 0.5
		for k: int in range(k_cnt):
			var kn: int = (k + 1) % k_cnt
			var a: Vector3 = r_a[k]
			var b_pt: Vector3 = r_a[kn]
			var c: Vector3 = r_b[kn]
			var d: Vector3 = r_b[k]
			var f_mid: Vector3 = (a + b_pt + c + d) * 0.25
			var raw_n: Vector3 = (c - a).cross(d - b_pt)
			if raw_n.length_squared() < 1e-12:
				continue
			if raw_n.dot(f_mid - c_mid) < 0.0:
				raw_n = -raw_n
			var nw: Vector3 = raw_n.normalized()
			var c_quad: Color = lo.lerp(hi, clampf(0.35 + 0.65 * (nw.y * 0.5 + 0.5), 0.0, 1.0))
			b.quad(key, a, b_pt, c, d, nw, c_quad, c_quad)

	if cap_start:
		var dir_s: Vector3 = (centers[0] - centers[1]).normalized()
		if dir_s.length_squared() < 1e-6:
			dir_s = Vector3.BACK
		var cs: Vector3 = centers[0]
		for k: int in range(k_cnt):
			var kn: int = (k + 1) % k_cnt
			var p0: Vector3 = ring0[k]
			var p1: Vector3 = ring0[kn]
			b.tri(key, [cs, p0, p1], [dir_s, dir_s, dir_s], Builder.NO_UV, [lo, lo, lo])

	if cap_end:
		var last: int = n_sec - 1
		var ring_e: Array = sections[last]
		var dir_e: Vector3 = (centers[last] - centers[last - 1]).normalized()
		if dir_e.length_squared() < 1e-6:
			dir_e = Vector3.FORWARD
		var ce: Vector3 = centers[last]
		for k: int in range(k_cnt):
			var kn: int = (k + 1) % k_cnt
			var pe0: Vector3 = ring_e[k]
			var pe1: Vector3 = ring_e[kn]
			b.tri(key, [ce, pe0, pe1], [dir_e, dir_e, dir_e], Builder.NO_UV, [hi, hi, hi])
