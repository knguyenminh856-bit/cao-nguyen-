@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Cau Cảnh Thân Mảnh Bồn Hành Lang (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5311.jpg, IMG_5309.jpg, IMG_5223.jpg, IMG_5235.jpg, IMG_5282.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy gốc thân tiếp đất (min_y = 0.0), mặt chính (chùm quả) hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(3.50, 9.00, 0.05) var tree_height: float = 6.20:
	set(v):
		tree_height = clampf(v, 3.50, 9.00)
		_queue()

@export_range(0.85, 2.40, 0.05) var canopy_radius: float = 1.45:
	set(v):
		canopy_radius = clampf(v, 0.85, 2.40)
		_queue()

@export_range(0.050, 0.160, 0.005) var trunk_radius: float = 0.085:
	set(v):
		trunk_radius = clampf(v, 0.050, 0.160)
		_queue()

@export var seed_val: int = 5311:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 3.25, 0.275)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _trunk_center_at(y: float, trunk_top_y: float, lean_x: float, lean_z: float) -> Vector3:
	if y <= 0.28:
		return Vector3(0.0, y, 0.0)
	var t: float = clampf((y - 0.28) / maxf(0.10, trunk_top_y - 0.28), 0.0, 1.0)
	var ease_t: float = t * t * (3.0 - 2.0 * t)
	var sway_mid: float = sin(t * PI) * 0.015
	return Vector3(lean_x * ease_t + sway_mid, y, lean_z * ease_t)


func _add_fruit_drupe(b: Variant, mat_key: String, pos: Vector3, r_max: float, h_len: float, lo: Color, hi: Color) -> void:
	var prof: Array[Vector2] = [
		Vector2(0.001, -h_len * 0.50),
		Vector2(r_max * 0.74, -h_len * 0.34),
		Vector2(r_max, -h_len * 0.04),
		Vector2(r_max * 0.88, h_len * 0.24),
		Vector2(r_max * 0.46, h_len * 0.44),
		Vector2(0.001, h_len * 0.50),
	]
	FloraPalette.add_revolved_profile(b, mat_key, pos, prof, 6, true, true, lo, hi)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["areca_frond", "palm_frond"])

	# Đồng nhất sắc xanh ngọc sâu hài hòa giữa 10 tàu ngoài `areca_frond` và 6 tàu đệm `palm_frond` (hết lệch tông nhạt/đậm)
	var areca_mat: ShaderMaterial = b.mats["areca_frond"]
	areca_mat.set_shader_parameter("tint", Color(0.84, 0.90, 0.80))
	var palm_mat: ShaderMaterial = b.mats["palm_frond"]
	palm_mat.set_shader_parameter("tint", Color(0.95, 0.98, 0.92))

	var h_scale: float = tree_height / 6.20
	var trunk_top_y: float = 4.55 * h_scale
	var crownshaft_top_y: float = 5.35 * h_scale
	var trunk_top_r: float = trunk_radius * 0.655  # ~0.056m ở mặc định 0.085m

	# Độ nghiêng thanh thoát tự nhiên rất nhẹ đặc trưng hàng cau bồn hành lang (IMG_5311 & IMG_5282)
	var lean_x: float = rng.randf_range(-0.022, 0.026) * h_scale
	var lean_z: float = rng.randf_range(0.024, 0.050) * h_scale

	# `bark_palm_dark` (vỏ cau cảnh đốt vòng sẫm màu chuẩn IMG_5311, cân bằng ánh sáng cả mặt trước +Z & lưng -Z)
	var lo_bark := Color(0.88, 0.85, 0.85)
	var join_bark := Color(0.86, 0.83, 0.83)
	var hi_bark := Color(0.96, 0.93, 0.89)

	# 1A. Cổ gốc loe mượt kín đáy phẳng tuyệt đối tại y = 0.000 (`add_revolved_profile` 12 cạnh, khớp bán kính không gờ bậc)
	var join_y: float = 0.28 * h_scale
	var r_join: float = trunk_radius * 0.990
	var collar_prof: Array[Vector2] = [
		Vector2(trunk_radius * 1.18, 0.0),
		Vector2(trunk_radius * 1.14, 0.045 * h_scale),
		Vector2(trunk_radius * 1.08, 0.115 * h_scale),
		Vector2(trunk_radius * 1.025, 0.200 * h_scale),
		Vector2(r_join, join_y + 0.004 * h_scale),
	]
	FloraPalette.add_revolved_profile(
		b,
		"bark_palm_dark",
		Vector3.ZERO,
		collar_prof,
		12,
		true,
		false,
		lo_bark,
		join_bark
	)

	# 1B. Thân cau mảnh đốt vòng ngang nối khít từ đúng y = join_y lên y = 4.55m (0 gờ bậc, 0 xoắn)
	var trunk_pts: Array[Vector3] = []
	var trunk_rads: Array[float] = []
	var seg_count: int = 18
	for i: int in range(seg_count + 1):
		var t: float = float(i) / float(seg_count)
		var y_cur: float = lerpf(join_y, trunk_top_y, t)
		var pt: Vector3 = _trunk_center_at(y_cur, trunk_top_y, lean_x, lean_z)
		var rad: float = lerpf(r_join, trunk_top_r, pow(t, 0.84))
		if i > 1 and i < seg_count:
			rad *= 1.0 + 0.018 * sin(float(i) * PI)
		trunk_pts.append(pt)
		trunk_rads.append(rad)

	FloraPalette.add_branch_chain(
		b,
		"bark_palm_dark",
		trunk_pts,
		trunk_rads,
		12,
		join_bark,
		hi_bark,
		false,
		true
	)

	var neck_pt: Vector3 = trunk_pts[trunk_pts.size() - 1]
	var neck_dir: Vector3 = (neck_pt - trunk_pts[trunk_pts.size() - 2]).normalized()
	var shaft_top_pt: Vector3 = neck_pt + neck_dir * (crownshaft_top_y - trunk_top_y)

	# 2. Cổ bẹ xanh lục bóng mượt (crownshaft, y = 4.55 .. 5.35m), lộ rõ cả 4 góc 360° đúng IMG_5311 & IMG_5223
	var shaft_lo := Color(0.64, 0.72, 0.60)
	var shaft_hi := Color(0.84, 0.90, 0.78)
	var shaft_pts: Array[Vector3] = [
		neck_pt - neck_dir * (0.03 * h_scale),
		neck_pt + neck_dir * (0.07 * h_scale),
		neck_pt + neck_dir * (0.34 * h_scale),
		neck_pt + neck_dir * (0.64 * h_scale),
		shaft_top_pt,
		shaft_top_pt + neck_dir * (0.09 * h_scale),
	]
	var shaft_rads: Array[float] = [
		trunk_top_r * 1.04,
		trunk_top_r * 1.15,
		trunk_top_r * 1.08,
		trunk_top_r * 1.02,
		trunk_top_r * 1.08,
		trunk_top_r * 0.60,
	]
	FloraPalette.add_branch_chain(
		b,
		"palm_crownshaft_green",
		shaft_pts,
		shaft_rads,
		12,
		shaft_lo,
		shaft_hi,
		true,
		true
	)

	# 3. Vòng mo khô mảnh ôm gọn giao điểm thân đốt & cổ bẹ xanh (y ≈ 4.53 .. 4.59m)
	var spathe_lo := Color(0.58, 0.52, 0.50)
	var spathe_hi := Color(0.84, 0.76, 0.68)
	var collar_pts: Array[Vector3] = [
		neck_pt - neck_dir * (0.025 * h_scale),
		neck_pt + neck_dir * (0.012 * h_scale),
		neck_pt + neck_dir * (0.048 * h_scale),
	]
	var collar_rads: Array[float] = [
		trunk_top_r * 1.06,
		trunk_top_r * 1.15,
		trunk_top_r * 1.09,
	]
	FloraPalette.add_branch_chain(b, "palm_spathe_dry", collar_pts, collar_rads, 10, spathe_lo, spathe_hi, true, true)

	# 4. Chùm quả cau cảnh đỏ cam / nâu cam dày mịn ôm gần thân dưới đáy bẹ xanh (+Z/+X chuẩn IMG_5235)
	var fruit_yaw: float = deg_to_rad(26.0) + rng.randf_range(-0.08, 0.08)
	var fruit_dir := Vector3(sin(fruit_yaw), 0.0, cos(fruit_yaw)).normalized()
	var fruit_side := Vector3(cos(fruit_yaw), 0.0, -sin(fruit_yaw)).normalized()
	var peduncle_base: Vector3 = neck_pt + Vector3(0.0, -0.005 * h_scale, 0.0)
	var peduncle_knee: Vector3 = peduncle_base + fruit_dir * (0.092 * h_scale) + Vector3(0.0, -0.022 * h_scale, 0.0)
	var peduncle_hub: Vector3 = peduncle_base + fruit_dir * (0.136 * h_scale) + Vector3(0.0, -0.070 * h_scale, 0.0)
	FloraPalette.add_branch_chain(
		b,
		"wood_stake_tan",
		[peduncle_base, peduncle_knee, peduncle_hub],
		[0.012 * h_scale, 0.009 * h_scale, 0.007 * h_scale],
		6,
		Color(0.60, 0.56, 0.44),
		Color(0.84, 0.78, 0.64),
		false,
		true
	)

	# 2 lá bắc mo khô uốn nhẹ ôm gốc cuống chùm quả (chi tiết cận cảnh thực tế)
	for br_side: float in [-1.0, 1.0]:
		var br_dir: Vector3 = (fruit_dir * 0.85 + fruit_side * (br_side * 0.42)).normalized()
		var br_mid: Vector3 = peduncle_base + br_dir * (0.070 * h_scale) + Vector3(0.0, 0.006 * h_scale, 0.0)
		var br_tip: Vector3 = peduncle_base + br_dir * (0.125 * h_scale) + Vector3(0.0, -0.045 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"palm_spathe_dry",
			[peduncle_base, br_mid, br_tip],
			[0.009 * h_scale, 0.007 * h_scale, 0.0025 * h_scale],
			5,
			spathe_lo,
			spathe_hi,
			false,
			true
		)

	# 6 cuống con tỏa ngắn mang 32 quả cau cảnh đỏ cam - nâu gạch nhỏ mịn (IMG_5235)
	var rachilla_count: int = 6
	for r_i: int in range(rachilla_count):
		var a_sub: float = TAU * float(r_i) / float(rachilla_count) + 0.35
		var rad_dir: Vector3 = (fruit_dir * (0.55 + 0.45 * cos(a_sub)) + fruit_side * (0.75 * sin(a_sub))).normalized()
		var r_mid: Vector3 = peduncle_hub + rad_dir * (0.048 * h_scale) + Vector3(0.0, -0.064 * h_scale, 0.0)
		var r_end: Vector3 = peduncle_hub + rad_dir * (0.056 * h_scale) + Vector3(0.0, -0.172 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"palm_spathe_dry",
			[peduncle_hub, r_mid, r_end],
			[0.0042 * h_scale, 0.0032 * h_scale, 0.0022 * h_scale],
			5,
			spathe_lo,
			spathe_hi,
			false,
			true
		)
		var berry_n: int = 6 if r_i < 2 else 5
		for f_i: int in range(berry_n):
			var ft: float = 0.12 + float(f_i) * (0.84 / float(maxi(1, berry_n - 1)))
			var swell: float = sin(ft * PI * 0.92 + 0.12)
			var f_pos: Vector3 = peduncle_hub.lerp(r_end, ft) + rad_dir * (0.013 * swell * h_scale) + Vector3(
				rng.randf_range(-0.011, 0.011) * h_scale,
				rng.randf_range(-0.007, 0.007) * h_scale,
				rng.randf_range(-0.011, 0.011) * h_scale
			)
			var pick: int = (r_i * 3 + f_i) % 3
			var f_mat: String = "pccc_red_paint" if pick == 0 else ("hoop_orange_paint" if pick == 1 else "pot_terracotta")
			var f_lo: Color = Color(0.62, 0.36, 0.32) if pick == 0 else Color(0.68, 0.44, 0.34)
			var f_hi: Color = Color(0.86, 0.50, 0.38) if pick == 0 else Color(0.92, 0.64, 0.44)
			_add_fruit_drupe(b, f_mat, f_pos, rng.randf_range(0.013, 0.017) * h_scale, rng.randf_range(0.028, 0.036) * h_scale, f_lo, f_hi)

	# Chùm mo hoa khô nhỏ bên phía đối diện (-Z/-X như IMG_5311 & IMG_5282)
	var dry_yaw: float = fruit_yaw + PI * 0.90
	var dry_dir := Vector3(sin(dry_yaw), 0.0, cos(dry_yaw)).normalized()
	var dry_side := Vector3(cos(dry_yaw), 0.0, -sin(dry_yaw)).normalized()
	var dry_hub: Vector3 = neck_pt + dry_dir * (0.086 * h_scale) + Vector3(0.0, -0.042 * h_scale, 0.0)
	FloraPalette.add_branch_chain(
		b,
		"palm_spathe_dry",
		[neck_pt, dry_hub],
		[0.010 * h_scale, 0.006 * h_scale],
		5,
		spathe_lo,
		spathe_hi,
		false,
		true
	)
	for d_i: int in range(4):
		var df: float = (float(d_i) - 1.5) / 1.5
		var d_end: Vector3 = dry_hub + dry_dir * (0.044 * h_scale) + dry_side * (df * 0.054 * h_scale) + Vector3(0.0, -0.195 * h_scale, 0.0)
		var d_mid: Vector3 = dry_hub.lerp(d_end, 0.48) + dry_dir * (0.018 * h_scale)
		FloraPalette.add_branch_chain(
			b,
			"palm_spathe_dry",
			[dry_hub, d_mid, d_end],
			[0.0042 * h_scale, 0.0032 * h_scale, 0.0020 * h_scale],
			5,
			spathe_lo,
			spathe_hi,
			false,
			true
		)

	# 5. Đọt lá non trung tâm + 2 lá đọt khép mềm + 8 gốc cuống lá xanh đỡ cổ tán từ góc nhìn thấp
	var spear_len: float = maxf(0.45, (tree_height - crownshaft_top_y) * 0.86)
	var spear_top: Vector3 = shaft_top_pt + Vector3(lean_x * 0.10, spear_len * 0.80, lean_z * 0.10)
	var spear_mid: Vector3 = shaft_top_pt.lerp(spear_top, 0.55) + Vector3(0.014, 0.0, 0.012)
	FloraPalette.add_branch_chain(
		b,
		"palm_crownshaft_green",
		[shaft_top_pt - Vector3(0.0, 0.04, 0.0), spear_mid, spear_top],
		[0.015 * h_scale, 0.009 * h_scale, 0.0035 * h_scale],
		6,
		Color(0.72, 0.82, 0.62),
		Color(0.90, 0.98, 0.74),
		false,
		true
	)
	for s_i: int in range(2):
		var syaw: float = float(s_i) * PI + 0.65
		FloraPalette.add_palm_frond(
			b,
			"areca_frond",
			shaft_top_pt + Vector3(0.0, 0.015 * h_scale, 0.0),
			syaw,
			canopy_radius * 0.52,
			canopy_radius * 0.24,
			tree_height * 0.128,
			tree_height * 0.024,
			46.0,
			8.0 if s_i == 0 else -8.0,
			5
		)

	for p_i: int in range(8):
		var pyaw: float = TAU * float(p_i) / 8.0 + 0.22
		var pdir := Vector3(sin(pyaw), 0.0, cos(pyaw))
		var p_start: Vector3 = shaft_top_pt - Vector3(0.0, 0.06 * h_scale, 0.0)
		var p_end: Vector3 = shaft_top_pt + pdir * (0.26 * canopy_radius / 1.45) + Vector3(0.0, 0.12 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"palm_crownshaft_green",
			[p_start, p_start.lerp(p_end, 0.55) + Vector3(0.0, 0.045 * h_scale, 0.0), p_end],
			[0.015 * h_scale, 0.010 * h_scale, 0.0055 * h_scale],
			5,
			shaft_lo,
			shaft_hi,
			false,
			true
		)

	# 6. Tán cau cảnh 2 lớp hòa sắc đồng nhất, BK tán chuẩn ~1.45m (đường kính ~2.90m), đỉnh ~6.20m:
	#    - Lớp ngoài chính: 10 tàu `areca_frond` cong vút thanh mảnh
	#    - Lớp lõi đệm bên trong: 6 tàu `palm_frond` nâng nhẹ góc rủ để bẹ cổ xanh luôn lộ rõ cả 4 góc 360°
	var crown_origin: Vector3 = shaft_top_pt - Vector3(0.0, 0.04 * h_scale, 0.0)
	var frond_len: float = canopy_radius * 1.13
	var frond_width: float = canopy_radius * 0.52
	var frond_rise: float = tree_height * 0.111
	var frond_droop: float = tree_height * 0.122
	FloraPalette.add_frond_crown(
		b,
		"areca_frond",
		crown_origin,
		10,
		frond_len,
		frond_width,
		frond_rise,
		frond_droop,
		rng,
		3,
		25.0
	)

	var inner_rng := RandomNumberGenerator.new()
	inner_rng.seed = seed_val + 91
	FloraPalette.add_frond_crown(
		b,
		"palm_frond",
		crown_origin + Vector3(0.0, -0.02 * h_scale, 0.0),
		6,
		frond_len * 0.86,
		frond_width * 0.90,
		frond_rise * 0.98,
		frond_droop * 0.86,
		inner_rng,
		2,
		28.0
	)

	root.add_child(b.commit("CayCauCanhHanhLangMesh", true))
