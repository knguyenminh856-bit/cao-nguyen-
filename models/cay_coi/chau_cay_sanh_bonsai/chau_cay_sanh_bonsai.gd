@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Chậu Xi Măng Đôn Tròn Cây Sanh Bonsai 3 Tầng Hành Lang (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5314.jpg, IMG_5315.jpg, IMG_5316.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy chân đôn tiếp đất (min_y = 0.000), mặt chính diện hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.20, 2.40, 0.02) var tree_height: float = 1.72:
	set(v):
		tree_height = clampf(v, 1.20, 2.40)
		_queue()

@export_range(0.38, 0.90, 0.02) var canopy_radius: float = 0.58:
	set(v):
		canopy_radius = clampf(v, 0.38, 0.90)
		_queue()

@export_range(0.24, 0.46, 0.01) var pot_radius: float = 0.34:
	set(v):
		pot_radius = clampf(v, 0.24, 0.46)
		_queue()

@export_range(0.34, 0.64, 0.01) var pot_height: float = 0.48:
	set(v):
		pot_height = clampf(v, 0.34, 0.64)
		_queue()

@export_range(0.05, 0.14, 0.005) var trunk_radius: float = 0.08:
	set(v):
		trunk_radius = clampf(v, 0.05, 0.14)
		_queue()

@export var show_ribbons: bool = true:
	set(v):
		show_ribbons = v
		_queue()

@export var seed_val: int = 5316:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(0.36, pot_radius + 0.02)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["ficus_banyan"])

	# Tinh chỉnh cục bộ vật liệu chuẩn sắc độ thực địa IMG_5314..5316 & chống cháy sáng mặt lưng -Z
	var leaf_mat: ShaderMaterial = b.mats["ficus_banyan"]
	leaf_mat.set_shader_parameter("tint", Color(0.66, 0.74, 0.58))
	leaf_mat.set_shader_parameter("rough", 0.74)
	leaf_mat.set_shader_parameter("spec", 0.15)
	leaf_mat.set_shader_parameter("translucent", Color(0.18, 0.30, 0.10))

	var pot_mat: ShaderMaterial = b.mats["pot_cement_aged"]
	pot_mat.set_shader_parameter("c0", Color.html("#46423f"))
	pot_mat.set_shader_parameter("c1", Color.html("#68625b"))
	pot_mat.set_shader_parameter("c2", Color.html("#8a8378"))
	pot_mat.set_shader_parameter("c3", Color.html("#a89f92"))
	pot_mat.set_shader_parameter("rough", 0.88)
	pot_mat.set_shader_parameter("spec", 0.13)
	pot_mat.set_shader_parameter("moss", 0.12)

	var bark_mat: ShaderMaterial = b.mats["bark_smooth_pale"]
	bark_mat.set_shader_parameter("c0", Color.html("#322c2c"))
	bark_mat.set_shader_parameter("c1", Color.html("#504744"))
	bark_mat.set_shader_parameter("c2", Color.html("#70645d"))
	bark_mat.set_shader_parameter("c3", Color.html("#8f8176"))
	bark_mat.set_shader_parameter("rough", 0.86)
	bark_mat.set_shader_parameter("spec", 0.14)

	var ribbon_mat: ShaderMaterial = b.mats["ribbon_red"]
	ribbon_mat.set_shader_parameter("rough", 0.68)
	ribbon_mat.set_shader_parameter("spec", 0.18)

	# 1. Chân đôn xi măng tròn chạm nổi (y = 0.00..0.17m, Ø 0.50m) + Chậu xi măng đá mài xám loe miệng (y = 0.17..0.48m, Ø 0.68m)
	var ped_h: float = pot_height * (0.17 / 0.48)
	var ped_r: float = pot_radius * (0.25 / 0.34)
	var soil_y: float = _build_pedestal_and_pot(b, ped_h, ped_r)

	# 2. Thân sanh gốc bện gân guốc + bộ rễ bò nổi + hệ cành đỡ 3 tầng tán
	var crown_span: float = maxf(0.80, tree_height - pot_height)
	var t1_y: float = pot_height + crown_span * 0.246
	var t2_y: float = pot_height + crown_span * 0.565
	var t3_y: float = pot_height + crown_span * 0.871
	var trunk_pts: Dictionary = _build_bonsai_skeleton(b, soil_y, t1_y, t2_y, t3_y, rng)

	# 3. Ba tầng tán đĩa tròn xếp tháp rõ rệt (tầng 1 Ø 1.15m, tầng 2 Ø 0.92m, tầng đỉnh Ø 0.72m)
	var r1: float = canopy_radius * (0.575 / 0.58)
	var r2: float = canopy_radius * (0.460 / 0.58)
	var r3: float = canopy_radius * (0.360 / 0.58)

	var t1_center: Vector3 = trunk_pts["t1_center"]
	var t2_center: Vector3 = trunk_pts["t2_center"]
	var t3_center: Vector3 = trunk_pts["t3_center"]

	# Tầng 1: y = 0.62 .. 0.95m (Ø 1.15m)
	_add_bonsai_tier_pad(
		b,
		"ficus_banyan",
		t1_center,
		r1,
		0.32,
		0.25,
		6,
		10,
		rng,
		pot_height + 0.12,
		t1_center.y + 0.165,
		false
	)

	# Tầng 2: y = 1.02 .. 1.34m (Ø 0.92m)
	_add_bonsai_tier_pad(
		b,
		"ficus_banyan",
		t2_center,
		r2,
		0.30,
		0.24,
		5,
		9,
		rng,
		t2_center.y - 0.155,
		t2_center.y + 0.160,
		false
	)

	# Tầng 3 (Đỉnh tháp): y = 1.40 .. 1.72m (Ø 0.72m)
	_add_bonsai_tier_pad(
		b,
		"ficus_banyan",
		t3_center,
		r3,
		0.30,
		0.23,
		4,
		9,
		rng,
		t3_center.y - 0.155,
		tree_height,
		true
	)

	# 4. Hai dải ruy-băng đỏ nhỏ treo rủ tự nhiên từ dưới cành phải-trước (IMG_5314..5316)
	if show_ribbons:
		var rib_anchor_top := Vector3(r3 * 0.72, t3_center.y - 0.04, r3 * 0.34)
		var rib_anchor_mid := Vector3(r2 * 0.76, t2_center.y - 0.04, r2 * 0.32)
		_add_hanging_ribbon(b, "ribbon_red", rib_anchor_top, 0.18, 0.017, 0.004, 0.32, 1.0)
		_add_hanging_ribbon(b, "ribbon_red", rib_anchor_mid, 0.17, 0.018, 0.004, -0.22, -1.0)

	root.add_child(b.commit("ChauCaySanhBonsaiMesh", true))


func _build_pedestal_and_pot(b: Variant, ped_h: float, ped_r: float) -> float:
	var lo_ped := Color(0.56, 0.55, 0.58)
	var hi_ped := Color(0.84, 0.83, 0.80)
	var lo_dark := Color(0.38, 0.37, 0.40)
	var hi_dark := Color(0.56, 0.55, 0.57)
	var lo_pot := Color(0.58, 0.57, 0.60)
	var hi_pot := Color(0.88, 0.86, 0.83)

	# 1A. Lõi trụ chân đôn đặc 100% kín đáy tại y = 0.000 (bảo đảm góc nhìn gầm -8° không hở)
	var core_prof: Array[Vector2] = [
		Vector2(ped_r * 0.86, 0.0),
		Vector2(ped_r * 0.86, ped_h),
	]
	FloraPalette.add_revolved_profile(b, "pot_cement_aged", Vector3.ZERO, core_prof, 20, true, true, lo_dark, hi_dark)

	# 1B. Vỏ chân đôn xi măng tròn chạm nổi y = 0.000 .. ped_h (Ø 0.50m)
	var ped_prof: Array[Vector2] = [
		Vector2(ped_r * 0.99, 0.0),
		Vector2(ped_r * 1.00, ped_h * 0.14),
		Vector2(ped_r * 0.92, ped_h * 0.25),
		Vector2(ped_r * 0.93, ped_h * 0.72),
		Vector2(ped_r * 0.99, ped_h * 0.82),
		Vector2(ped_r * 0.97, ped_h * 0.93),
		Vector2(ped_r * 0.85, ped_h),
	]
	FloraPalette.add_revolved_profile(b, "pot_cement_aged", Vector3.ZERO, ped_prof, 24, true, true, lo_ped, hi_ped)

	# 1C. 6 chân đôn chạm nổi kiểu cổ + 6 hốc rãnh tối xen kẽ quanh chân đôn (IMG_5316)
	var foot_count: int = 6
	for i: int in range(foot_count):
		var ang: float = TAU * float(i) / float(foot_count) + 0.26
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var bas := Basis(Vector3.UP, -ang)
		# Chân trụ gờ nổi chạm mặt đất y = 0.000 (bottom = true)
		var foot_h: float = ped_h * 0.76
		var foot_pos := Vector3(dir_xz.x * ped_r * 0.94, foot_h * 0.5, dir_xz.z * ped_r * 0.94)
		b.box(
			"pot_cement_aged",
			Transform3D(bas, foot_pos),
			Vector3(0.036, foot_h, 0.068),
			lo_ped,
			hi_ped,
			true
		)
		# Khối uốn gờ trang trí vai đôn phía trên (mô phỏng đường chỉ chạm cuộn trên vai đôn IMG_5316)
		var scroll_ang: float = ang + PI / float(foot_count)
		var sc_dir := Vector3(cos(scroll_ang), 0.0, sin(scroll_ang))
		var sc_bas := Basis(Vector3.UP, -scroll_ang)
		var sc_pos := Vector3(sc_dir.x * ped_r * 0.97, ped_h * 0.84, sc_dir.z * ped_r * 0.97)
		b.box(
			"pot_cement_aged",
			Transform3D(sc_bas, sc_pos),
			Vector3(0.024, ped_h * 0.14, 0.095),
			Color(0.64, 0.62, 0.64),
			Color(0.90, 0.88, 0.85),
			true
		)
		# Mảng hốc âm chạm khắc nhỏ ở chân giữa các trụ chân đôn (tạo tương phản chân đôn cổ)
		var notch_h: float = ped_h * 0.30
		var notch_pos := Vector3(sc_dir.x * ped_r * 0.95, notch_h * 0.5, sc_dir.z * ped_r * 0.95)
		b.box(
			"pot_cement_aged",
			Transform3D(sc_bas, notch_pos),
			Vector3(0.014, notch_h, 0.052),
			Color(0.28, 0.27, 0.30),
			Color(0.38, 0.37, 0.40),
			true
		)

	# 2A. Thân chậu xi măng đá mài xám loe miệng cổ điển (y = ped_h .. pot_height, Ø miệng 0.68m)
	var bowl_h: float = maxf(0.18, pot_height - ped_h)
	var wall_t: float = clampf(pot_radius * 0.11, 0.028, 0.044)
	var soil_y: float = pot_height - 0.030

	var pot_prof: Array[Vector2] = [
		Vector2(pot_radius * 0.62, ped_h),
		Vector2(pot_radius * 0.66, ped_h + bowl_h * 0.075),
		Vector2(pot_radius * 0.64, ped_h + bowl_h * 0.125),
		Vector2(pot_radius * 0.75, ped_h + bowl_h * 0.240),
		Vector2(pot_radius * 0.86, ped_h + bowl_h * 0.420),
		Vector2(pot_radius * 0.92, ped_h + bowl_h * 0.630),
		Vector2(pot_radius * 0.945, ped_h + bowl_h * 0.735),
		Vector2(pot_radius * 0.920, ped_h + bowl_h * 0.785),
		Vector2(pot_radius * 0.955, ped_h + bowl_h * 0.835),
		Vector2(pot_radius * 0.935, ped_h + bowl_h * 0.880),
		Vector2(pot_radius * 0.995, ped_h + bowl_h * 0.925),
		Vector2(pot_radius * 1.000, ped_h + bowl_h * 0.975),
		Vector2(pot_radius * 0.986, pot_height),
		Vector2(pot_radius - wall_t, pot_height),
		Vector2(pot_radius - wall_t - 0.002, soil_y - 0.020),
	]
	FloraPalette.add_revolved_profile(b, "pot_cement_aged", Vector3.ZERO, pot_prof, 24, true, false, lo_pot, hi_pot)

	# 2B. Dải hoa văn sóng mây / cánh sen chạm nổi chạy vòng quanh bầu chậu (đặc trưng rõ trên IMG_5316)
	_add_pot_wave_relief_band(b, "pot_cement_aged", ped_h, bowl_h, pot_radius, 24)

	# 2C. Mặt đất mùn ẩm nâu đen trong lòng chậu (y ≈ 0.45m, khum nhẹ ôm gốc sanh)
	var soil_r: float = maxf(0.08, pot_radius - wall_t + 0.004)
	var soil_prof: Array[Vector2] = [
		Vector2(soil_r, soil_y - 0.008),
		Vector2(soil_r * 0.68, soil_y + 0.006),
		Vector2(soil_r * 0.34, soil_y + 0.018),
		Vector2(0.001, soil_y + 0.022),
	]
	FloraPalette.add_revolved_profile(b, "soil_dark", Vector3.ZERO, soil_prof, 20, false, true, Color(0.62, 0.58, 0.60), Color(0.86, 0.82, 0.80))

	return soil_y + 0.008


func _add_pot_wave_relief_band(
	b: Variant,
	mat_key: String,
	ped_h: float,
	bowl_h: float,
	r_rim: float,
	sides: int
) -> void:
	# Dải phù điêu sóng mây cổ điển uốn lượn 6 nhịp quanh bụng chậu, nhô nổi ~8mm & gờ bóng đổ tối phía trên
	var lobes: float = 6.0
	var y_lo: float = ped_h + bowl_h * 0.27
	var c_shadow := Color(0.42, 0.41, 0.44)
	var c_mid := Color(0.72, 0.70, 0.70)
	var c_hi := Color(0.88, 0.86, 0.83)

	for s: int in range(sides):
		var a0: float = TAU * float(s) / float(sides)
		var a1: float = TAU * float(s + 1) / float(sides)
		var ca0: float = cos(a0)
		var sa0: float = sin(a0)
		var ca1: float = cos(a1)
		var sa1: float = sin(a1)

		var w0: float = 0.5 + 0.5 * sin(a0 * lobes + 0.4)
		var w1: float = 0.5 + 0.5 * sin(a1 * lobes + 0.4)
		var y_hi0: float = ped_h + bowl_h * lerpf(0.46, 0.64, w0)
		var y_hi1: float = ped_h + bowl_h * lerpf(0.46, 0.64, w1)

		var r_lo_in: float = r_rim * 0.77
		var r_lo_out: float = r_lo_in + 0.009
		var r_hi0_in: float = r_rim * lerpf(0.87, 0.925, w0)
		var r_hi1_in: float = r_rim * lerpf(0.87, 0.925, w1)
		var r_hi0_out: float = r_hi0_in + 0.010
		var r_hi1_out: float = r_hi1_in + 0.010

		var n0 := Vector3(ca0, -0.14, sa0).normalized()
		var n1 := Vector3(ca1, -0.14, sa1).normalized()
		var n_top0 := Vector3(ca0 * 0.35, 0.94, sa0 * 0.35).normalized()
		var n_top1 := Vector3(ca1 * 0.35, 0.94, sa1 * 0.35).normalized()
		var n_bot := Vector3(0.0, -1.0, 0.0)

		var p_bl0 := Vector3(ca0 * r_lo_out, y_lo, sa0 * r_lo_out)
		var p_bl1 := Vector3(ca1 * r_lo_out, y_lo, sa1 * r_lo_out)
		var p_tl0 := Vector3(ca0 * r_hi0_out, y_hi0, sa0 * r_hi0_out)
		var p_tl1 := Vector3(ca1 * r_hi1_out, y_hi1, sa1 * r_hi1_out)

		var p_ti0 := Vector3(ca0 * r_hi0_in, y_hi0 + 0.006, sa0 * r_hi0_in)
		var p_ti1 := Vector3(ca1 * r_hi1_in, y_hi1 + 0.006, sa1 * r_hi1_in)
		var p_bi0 := Vector3(ca0 * r_lo_in, y_lo - 0.004, sa0 * r_lo_in)
		var p_bi1 := Vector3(ca1 * r_lo_in, y_lo - 0.004, sa1 * r_lo_in)

		# Mặt trước mảng sóng nổi
		b.tri(mat_key, [p_bl0, p_bl1, p_tl1], [n0, n1, n1], Builder.NO_UV, [c_mid, c_mid, c_hi])
		b.tri(mat_key, [p_bl0, p_tl1, p_tl0], [n0, n1, n0], Builder.NO_UV, [c_mid, c_hi, c_hi])
		# Gờ vát trên đậm tạo đường viền sóng nổi sắc nét (giống nét khứa trên IMG_5316)
		b.tri(mat_key, [p_tl0, p_tl1, p_ti1], [n_top0, n_top1, n_top1], Builder.NO_UV, [c_shadow, c_shadow, c_shadow])
		b.tri(mat_key, [p_tl0, p_ti1, p_ti0], [n_top0, n_top1, n_top0], Builder.NO_UV, [c_shadow, c_shadow, c_shadow])
		# Gờ vát đáy kín (bottom = true)
		b.tri(mat_key, [p_bi0, p_bi1, p_bl1], [n_bot, n_bot, n_bot], Builder.NO_UV, [c_shadow, c_shadow, c_mid])
		b.tri(mat_key, [p_bi0, p_bl1, p_bl0], [n_bot, n_bot, n_bot], Builder.NO_UV, [c_shadow, c_mid, c_mid])


func _build_bonsai_skeleton(
	b: Variant,
	soil_y: float,
	t1_y: float,
	t2_y: float,
	t3_y: float,
	rng: RandomNumberGenerator
) -> Dictionary:
	var lo_bark := Color(0.56, 0.53, 0.55)
	var hi_bark := Color(0.86, 0.83, 0.80)
	var lo_root := Color(0.48, 0.45, 0.48)
	var hi_root := Color(0.78, 0.75, 0.72)

	# Trục thân sanh uốn thế bonsai nhẹ tự nhiên (không thẳng đơ)
	var p_base := Vector3(0.0, soil_y - 0.022, 0.0)
	var p_collar := Vector3(-0.012, soil_y + 0.075, 0.010)
	var p_t1 := Vector3(-0.022, t1_y, 0.016)
	var p_mid12 := Vector3(0.012, lerpf(t1_y, t2_y, 0.52), -0.008)
	var p_t2 := Vector3(0.018, t2_y, -0.012)
	var p_mid23 := Vector3(-0.008, lerpf(t2_y, t3_y, 0.52), 0.006)
	var p_t3 := Vector3(0.004, t3_y - 0.03, 0.004)

	FloraPalette.add_branch_chain(
		b,
		"bark_smooth_pale",
		[p_base, p_collar, p_t1, p_mid12, p_t2, p_mid23, p_t3],
		[
			trunk_radius * 1.32,
			trunk_radius * 1.06,
			trunk_radius * 0.84,
			trunk_radius * 0.68,
			trunk_radius * 0.56,
			trunk_radius * 0.40,
			trunk_radius * 0.26,
		],
		10,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Hệ rễ bện gân guốc ôm thân từ mặt đất chậu lên tới cổ Tầng 1 (đặc trưng Sanh bonsai)
	FloraPalette.add_braided_aerial_roots(
		b,
		"bark_smooth_pale",
		Vector3(0.0, soil_y - 0.012, 0.0),
		(t1_y - soil_y) + 0.14,
		trunk_radius * 1.48,
		trunk_radius * 0.76,
		8,
		rng,
		lo_root,
		hi_root
	)

	# 6 rễ bạnh nổi (nebari) bò xoè bám chặt trên mặt đất nâu đen trong lòng chậu
	var max_root_r: float = maxf(0.14, pot_radius - 0.085)
	for i: int in range(6):
		var ang: float = TAU * float(i) / 6.0 + rng.randf_range(-0.20, 0.20)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var r_len: float = rng.randf_range(max_root_r * 0.68, max_root_r * 0.96)
		var r_pts: Array = [
			Vector3(dir_xz.x * trunk_radius * 0.65, soil_y + 0.085, dir_xz.z * trunk_radius * 0.65),
			Vector3(dir_xz.x * (r_len * 0.55), soil_y + 0.036, dir_xz.z * (r_len * 0.55)),
			Vector3(dir_xz.x * r_len, soil_y - 0.008, dir_xz.z * r_len),
		]
		var r_rads: Array = [trunk_radius * 0.34, trunk_radius * 0.22, trunk_radius * 0.10]
		FloraPalette.add_branch_chain(b, "bark_smooth_pale", r_pts, r_rads, 6, lo_root, hi_root, false, true)

	# 3 dây rễ khí sinh mảnh buông từ chạc cành Tầng 1 cắm xuống mặt đất chậu
	for k: int in range(3):
		var a_air: float = 0.55 + float(k) * 2.15
		var d_air := Vector3(cos(a_air), 0.0, sin(a_air))
		var r_start: float = trunk_radius * 1.45
		var r_end: float = trunk_radius * 1.85
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[
				Vector3(d_air.x * r_start, t1_y - 0.02, d_air.z * r_start),
				Vector3(d_air.x * ((r_start + r_end) * 0.52), lerpf(soil_y, t1_y, 0.48), d_air.z * ((r_start + r_end) * 0.52)),
				Vector3(d_air.x * r_end, soil_y - 0.01, d_air.z * r_end),
			],
			[0.011, 0.010, 0.012],
			5,
			lo_root,
			hi_root,
			false,
			true
		)

	# Cành đỡ Tầng 1 (6 cành uốn ngang xòe rộng đỡ đĩa tán dưới)
	var r1_arm: float = canopy_radius * 0.68
	for i: int in range(6):
		var ang: float = TAU * float(i) / 6.0 + 0.18 + rng.randf_range(-0.12, 0.12)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var side_xz := Vector3(-sin(ang), 0.0, cos(ang))
		var reach: float = r1_arm * rng.randf_range(0.88, 1.06)
		var orig: Vector3 = p_t1 + Vector3(0.0, rng.randf_range(-0.05, 0.02), 0.0)
		var mid: Vector3 = orig + dir_xz * (reach * 0.52) + side_xz * rng.randf_range(-0.03, 0.03) + Vector3(0.0, -0.025, 0.0)
		var tip: Vector3 = orig + dir_xz * reach + Vector3(0.0, 0.015, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[orig, mid, tip],
			[trunk_radius * 0.36, trunk_radius * 0.22, trunk_radius * 0.11],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)
		# Nhánh rẽ chữ Y đỡ rìa đĩa tán
		var sub_side: float = 1.0 if i % 2 == 0 else -1.0
		var sub_tip: Vector3 = mid + (dir_xz * 0.65 + side_xz * (0.62 * sub_side)).normalized() * (reach * 0.44) + Vector3(0.0, 0.02, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[mid, sub_tip],
			[trunk_radius * 0.18, trunk_radius * 0.08],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

	# Cành đỡ Tầng 2 (5 cành ngang nâng đĩa tán giữa)
	var r2_arm: float = canopy_radius * 0.52
	for i: int in range(5):
		var ang: float = TAU * float(i) / 5.0 + 0.52 + rng.randf_range(-0.14, 0.14)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var reach: float = r2_arm * rng.randf_range(0.88, 1.06)
		var orig: Vector3 = p_t2 + Vector3(0.0, rng.randf_range(-0.04, 0.02), 0.0)
		var mid: Vector3 = orig + dir_xz * (reach * 0.54) + Vector3(0.0, -0.015, 0.0)
		var tip: Vector3 = orig + dir_xz * reach + Vector3(0.0, 0.018, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[orig, mid, tip],
			[trunk_radius * 0.28, trunk_radius * 0.17, trunk_radius * 0.09],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

	# Cành đỡ Tầng 3 (4 cành ngắn nâng đĩa tán đỉnh)
	var r3_arm: float = canopy_radius * 0.34
	for i: int in range(4):
		var ang: float = TAU * float(i) / 4.0 + 0.35 + rng.randf_range(-0.15, 0.15)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var reach: float = r3_arm * rng.randf_range(0.86, 1.05)
		var orig: Vector3 = p_t3 + Vector3(0.0, -0.05 + rng.randf_range(-0.02, 0.02), 0.0)
		var tip: Vector3 = orig + dir_xz * reach + Vector3(0.0, 0.03, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[orig, tip],
			[trunk_radius * 0.20, trunk_radius * 0.08],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

	return {
		"t1_center": Vector3(p_t1.x * 0.5, t1_y, p_t1.z * 0.5),
		"t2_center": Vector3(p_t2.x * 0.5, t2_y, p_t2.z * 0.5),
		"t3_center": Vector3(0.0, t3_y, 0.0),
	}


func _add_bonsai_tier_pad(
	b: Variant,
	foliage_key: String,
	center: Vector3,
	outer_r: float,
	pad_height: float,
	card_size: float,
	lobe_count: int,
	clusters_per_lobe: int,
	rng: RandomNumberGenerator,
	min_y_limit: float,
	max_y_limit: float,
	is_apex: bool
) -> void:
	# Dựng 1 tầng tán đĩa tròn bonsai sắc nét: gồm vòng thùy rìa (scalloped cloud lobes) + nhân trung tâm + lớp lá gầm
	var half_card: float = card_size * 0.50
	var max_center_r: float = maxf(0.04, outer_r - half_card * 0.92)
	var half_h_core: float = maxf(0.022, (pad_height * 0.5) - half_card * 0.88)

	# 1. Vòng các thùy mây rìa quanh đĩa tạo viền tán bonsai hữu cơ mềm mại nhưng giữ rõ đĩa tròn
	for l_idx: int in range(lobe_count):
		var base_ang: float = TAU * float(l_idx) / float(lobe_count) + (0.28 if not is_apex else 0.62)
		var ang: float = base_ang + rng.randf_range(-0.14, 0.14)
		var lobe_dist: float = max_center_r * rng.randf_range(0.62, 0.84)
		var lobe_y_off: float = rng.randf_range(-0.022, 0.018)
		var lobe_c := Vector3(
			center.x + cos(ang) * lobe_dist,
			center.y + lobe_y_off,
			center.z + sin(ang) * lobe_dist
		)
		var lobe_r_xz: float = maxf(0.05, max_center_r - lobe_dist) * 0.95
		for c_i: int in range(clusters_per_lobe):
			var fi: float = (float(c_i) + 0.5) / float(clusters_per_lobe)
			var th: float = float(c_i) * 2.39996323 + float(l_idx) * 1.17 + rng.randf_range(-0.25, 0.25)
			var rad_t: float = sqrt(fi)
			var y_rel: float = rng.randf_range(-half_h_core, half_h_core * (0.95 if not is_apex else 0.72))
			var pos := Vector3(
				lobe_c.x + cos(th) * lobe_r_xz * rad_t,
				lobe_c.y + y_rel,
				lobe_c.z + sin(th) * lobe_r_xz * rad_t
			)
			# Kẹp bán kính tâm cụm lá để đỉnh card không vượt quá outer_r
			var dx: float = pos.x - center.x
			var dz: float = pos.z - center.z
			var d_xz: float = sqrt(dx * dx + dz * dz)
			if d_xz > max_center_r:
				var scl: float = max_center_r / d_xz
				pos.x = center.x + dx * scl
				pos.z = center.z + dz * scl
			_emit_bonsai_leaf_cluster(
				b,
				foliage_key,
				pos,
				center,
				outer_r,
				pad_height * 0.5,
				card_size * rng.randf_range(0.88, 1.04),
				rng,
				min_y_limit,
				max_y_limit
			)

	# 2. Lõi tán trung tâm + vòm đỉnh nhẹ (che kín lõi cành và làm chóp tầng 3 tròn đầy)
	var core_clusters: int = 19 if is_apex else 16
	for i: int in range(core_clusters):
		var fi: float = (float(i) + 0.5) / float(core_clusters)
		var th: float = float(i) * 2.39996323 + rng.randf_range(-0.25, 0.25)
		var r_frac: float = sqrt(fi) * (0.72 if is_apex else 0.58)
		var dome_boost: float = (1.0 - r_frac * r_frac) * (0.045 if is_apex else 0.024)
		var pos := Vector3(
			center.x + cos(th) * max_center_r * r_frac,
			center.y + rng.randf_range(-half_h_core * 0.85, half_h_core * 0.90) + dome_boost,
			center.z + sin(th) * max_center_r * r_frac
		)
		_emit_bonsai_leaf_cluster(
			b,
			foliage_key,
			pos,
			center,
			outer_r,
			pad_height * 0.5,
			card_size * rng.randf_range(0.90, 1.06),
			rng,
			min_y_limit,
			max_y_limit
		)


func _emit_bonsai_leaf_cluster(
	b: Variant,
	foliage_key: String,
	pos: Vector3,
	tier_center: Vector3,
	tier_r: float,
	tier_hy: float,
	card_size: float,
	rng: RandomNumberGenerator,
	min_y_limit: float,
	max_y_limit: float
) -> void:
	var inv_r2 := Vector3(
		1.0 / maxf(0.02, tier_r * tier_r),
		1.0 / maxf(0.006, tier_hy * tier_hy),
		1.0 / maxf(0.02, tier_r * tier_r)
	)
	var rel_c: Vector3 = pos - tier_center
	var out_dir := Vector3(rel_c.x * inv_r2.x, rel_c.y * inv_r2.y, rel_c.z * inv_r2.z)
	if out_dir.length_squared() < 1e-6:
		out_dir = Vector3.UP
	else:
		out_dir = out_dir.normalized()

	var radial_norm: float = clampf(Vector2(rel_c.x, rel_c.z).length() / maxf(0.05, tier_r), 0.0, 1.0)
	var base_yaw: float = rng.randf() * TAU

	# 3 tấm crossed-cards tĩnh 100%: 2 tấm đứng vuông góc + 1 tấm mái nghiêng khoá kín góc nhìn trên & gầm -8°
	var planes: Array = [
		Vector2(base_yaw, deg_to_rad(14.0 + rng.randf_range(-5.0, 6.0))),
		Vector2(base_yaw + PI * 0.5, deg_to_rad(16.0 + rng.randf_range(-5.0, 6.0))),
		Vector2(base_yaw + PI * 0.25, deg_to_rad(54.0 + rng.randf_range(-8.0, 10.0))),
	]

	for p_idx: int in range(planes.size()):
		var yp: Vector2 = planes[p_idx]
		var yaw: float = yp.x
		var pitch: float = yp.y
		var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
		var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
		var up_ax: Vector3 = fwd.cross(right_ax).normalized()
		var bas := Basis(right_ax, up_ax, fwd)

		var hs: float = card_size * (0.46 if p_idx == 2 else 0.50)
		var cell: int = rng.randi_range(0, 7)
		var u0: float = float(cell) / 8.0
		var u1: float = float(cell + 1) / 8.0
		var flip_u: bool = rng.randf() < 0.5
		var ua: float = u1 if flip_u else u0
		var ub: float = u0 if flip_u else u1

		var corners: Array[Vector3] = [
			Vector3(-hs, -hs, 0.0),
			Vector3(hs, -hs, 0.0),
			Vector3(hs, hs, 0.0),
			Vector3(-hs, hs, 0.0),
		]
		var uvs: Array[Vector2] = [
			Vector2(ua, 1.0),
			Vector2(ub, 1.0),
			Vector2(ub, 0.0),
			Vector2(ua, 0.0),
		]

		var pts: Array[Vector3] = []
		var nrms: Array[Vector3] = []
		var cols: Array[Color] = []
		for k: int in range(4):
			var q: Vector3 = pos + bas * corners[k]
			q.y = clampf(q.y, min_y_limit, max_y_limit)
			pts.append(q)

			var rel_q: Vector3 = q - tier_center
			var sph_n := Vector3(rel_q.x * inv_r2.x, rel_q.y * inv_r2.y, rel_q.z * inv_r2.z)
			if sph_n.length_squared() < 1e-6:
				sph_n = Vector3.UP
			else:
				sph_n = sph_n.normalized()
			var final_n: Vector3 = (sph_n * 0.88 + out_dir * 0.12).normalized()
			nrms.append(final_n)

			# AO tạo khối sâu giữa các tầng đĩa & không cháy sáng góc lưng -Z
			var top_lit: float = clampf(sph_n.y * 0.5 + 0.5, 0.0, 1.0)
			var ao: float = clampf(0.46 + 0.24 * radial_norm + 0.30 * top_lit, 0.40, 0.98)
			cols.append(Color(ao, ao, ao))

		b.tri(foliage_key, [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
		b.tri(foliage_key, [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


func _add_hanging_ribbon(
	b: Variant,
	mat_key: String,
	anchor: Vector3,
	length: float,
	width: float,
	thickness: float,
	yaw_rad: float,
	sway_sign: float
) -> void:
	# Nút buộc ruy-băng đỏ nhỏ trên cành + dải lụa đỏ 3D đóng kín 6 mặt rủ mềm mại (nhìn rõ từ mọi góc 360°)
	var bas0 := Basis(Vector3.UP, yaw_rad)
	var c_lo := Color(0.72, 0.68, 0.72)
	var c_hi := Color(0.96, 0.94, 0.92)

	# Nút thắt nhỏ trên cành
	b.box(mat_key, Transform3D(bas0, anchor), Vector3(width * 1.15, width * 0.95, width * 1.10), c_lo, c_hi, true)

	# Thân dải ruy-băng chia 6 đốt uốn cong chữ S nhẹ rủ thẳng xuống
	var segs: int = 6
	var seg_h: float = length / float(segs)
	for i: int in range(segs):
		var t: float = (float(i) + 0.5) / float(segs)
		var y_c: float = anchor.y - t * length
		var off_x: float = sin(t * PI * 1.35) * 0.014 * sway_sign
		var off_z: float = cos(t * PI * 0.85) * 0.008 - 0.008
		var twist_y: float = yaw_rad + t * 0.45 * sway_sign
		var tilt_z: float = -cos(t * PI * 1.35) * 0.09 * sway_sign
		var seg_bas := Basis(Vector3.UP, twist_y) * Basis(Vector3.FORWARD, tilt_z)
		var seg_w: float = width * lerpf(0.92, 1.12, t)
		if i == segs - 1:
			seg_w *= 0.80
		var seg_pos: Vector3 = anchor + Vector3(off_x, y_c - anchor.y, off_z)
		var seg_col: Color = c_hi.lerp(c_lo, t * 0.35)
		b.box(
			mat_key,
			Transform3D(seg_bas, seg_pos),
			Vector3(seg_w, seg_h + 0.003, thickness),
			seg_col * 0.88,
			seg_col,
			true
		)
