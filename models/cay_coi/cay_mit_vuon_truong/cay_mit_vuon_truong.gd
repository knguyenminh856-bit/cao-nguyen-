@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Mít Vườn Trường Đeo Quả Xanh (Artocarpus heterophyllus).
## Tĩnh 100% (0 hoạt ảnh, 0 wind sway), chuẩn 1 u = 1 m = 32 texels, lọc Nearest.
## Tham chiếu thực địa: IMG_5361.jpg, IMG_5362.jpg, IMG_5363.jpg, IMG_5365.jpg, IMG_5378.jpg, IMG_5381.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.000), mặt đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(3.0, 6.5, 0.05) var tree_height: float = 4.50:
	set(v):
		tree_height = clampf(v, 3.0, 6.5)
		_queue()

@export_range(1.1, 2.6, 0.05) var canopy_radius: float = 1.75:
	set(v):
		canopy_radius = clampf(v, 1.1, 2.6)
		_queue()

@export_range(0.06, 0.18, 0.005) var trunk_radius: float = 0.095:
	set(v):
		trunk_radius = clampf(v, 0.06, 0.18)
		_queue()

@export var show_jackfruits: bool = true:
	set(v):
		show_jackfruits = v
		_queue()

@export var seed_val: int = 5361:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_f: float = maxf(0.425, trunk_radius * 4.45)
	var local_rect := Rect2(-half_f, -half_f, half_f * 2.0, half_f * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _trunk_center_at(y: float, h_scale: float) -> Vector3:
	var t: float = clampf(y / maxf(0.01, 3.65 * h_scale), 0.0, 1.0)
	var ox: float = sin(t * PI * 1.15) * 0.042 - t * 0.018
	var oz: float = sin(t * PI * 0.85) * 0.028
	return Vector3(ox, y, oz)


func _trunk_radius_at(y: float, h_scale: float) -> float:
	var t: float = clampf(y / maxf(0.01, 3.65 * h_scale), 0.0, 1.0)
	var flare: float = 0.18 * pow(1.0 - clampf(y / (0.36 * h_scale), 0.0, 1.0), 2.0)
	return trunk_radius * (lerpf(1.0, 0.19, pow(t, 0.92)) + flare)


## Dựng quả mít xanh gai hình bầu dục có độ nghiêng tự nhiên treo sát thân + cuống gỗ ngắn ăn sâu vào thân chính.
func _add_jackfruit(
	b: Variant,
	attach_y: float,
	fruit_center_y: float,
	azimuth_deg: float,
	fruit_diam: float,
	fruit_height: float,
	tilt_out_deg: float,
	h_scale: float,
	rng: RandomNumberGenerator
) -> void:
	var az: float = deg_to_rad(azimuth_deg)
	var dir_xz := Vector3(sin(az), 0.0, cos(az)).normalized()
	var side_xz := Vector3(cos(az), 0.0, -sin(az)).normalized()

	var trunk_attach: Vector3 = _trunk_center_at(attach_y, h_scale)
	var trunk_at_fruit: Vector3 = _trunk_center_at(fruit_center_y, h_scale)
	var r_trunk: float = _trunk_radius_at(fruit_center_y, h_scale)
	var max_r: float = fruit_diam * 0.5
	var half_h: float = fruit_height * 0.5

	# Tâm quả mít đặt sát thân chính, chừa khe thoáng ~2.8cm cho cuống gỗ ngắn tự nhiên (IMG_5361)
	var rad_offset: float = r_trunk + max_r + 0.028
	var fruit_center: Vector3 = Vector3(
		trunk_at_fruit.x + dir_xz.x * rad_offset,
		fruit_center_y,
		trunk_at_fruit.z + dir_xz.z * rad_offset
	)

	# Trục quả hơi nghiêng nhẹ hướng đáy ra ngoài theo trọng lực bám thân (giống IMG_5361)
	var tilt_rad: float = deg_to_rad(tilt_out_deg)
	var axis_up: Vector3 = (Vector3.UP * cos(tilt_rad) - dir_xz * sin(tilt_rad)).normalized()
	var axis_out: Vector3 = side_xz.cross(axis_up).normalized()
	var axis_side: Vector3 = axis_up.cross(axis_out).normalized()

	var top_pt: Vector3 = fruit_center + axis_up * (half_h * 0.94)

	# 1. Cuống mít gỗ ngắn mập ăn sâu vào lõi thân chính -> uốn cong vào đỉnh quả (0 hở, 0 lơ lửng)
	var stalk_start: Vector3 = trunk_attach - dir_xz * (r_trunk * 0.25)
	var stalk_mid1: Vector3 = trunk_attach + dir_xz * (r_trunk * 0.95) + Vector3(0.0, 0.015, 0.0)
	var stalk_mid2: Vector3 = Vector3(
		lerpf(stalk_mid1.x, top_pt.x, 0.65),
		maxf(stalk_mid1.y, top_pt.y + 0.035),
		lerpf(stalk_mid1.z, top_pt.z, 0.65)
	)
	var stalk_end: Vector3 = top_pt - axis_up * 0.025
	FloraPalette.add_branch_chain(
		b,
		"bark_rough_grey",
		[stalk_start, stalk_mid1, stalk_mid2, stalk_end],
		[0.020, 0.017, 0.016, 0.022],
		7,
		Color(0.58, 0.55, 0.58),
		Color(0.86, 0.84, 0.80),
		false,
		true
	)

	# Đế đài nhỏ màu xanh đậm nơi cuống gắn vào đầu quả mít
	var calyx_top: Vector3 = top_pt + axis_up * 0.018
	var calyx_bot: Vector3 = top_pt - axis_up * 0.018
	FloraPalette.add_branch_chain(
		b,
		"jackfruit_skin",
		[calyx_bot, calyx_top],
		[0.038, 0.024],
		8,
		Color(0.54, 0.60, 0.50),
		Color(0.74, 0.78, 0.68),
		true,
		true
	)

	# 2. Thân quả mít bầu dục gai sần kín hai đầu (`jackfruit_skin`, pattern 33 lục giác sần)
	# Profile chuẩn bầu dục hơi phình phần bụng giữa-dưới đặc trưng quả mít Artocarpus
	var prof_v: Array[Vector2] = [
		Vector2(0.000, -1.00),
		Vector2(0.460, -0.92),
		Vector2(0.760, -0.74),
		Vector2(0.945, -0.46),
		Vector2(1.000, -0.14),
		Vector2(0.975, 0.20),
		Vector2(0.870, 0.54),
		Vector2(0.640, 0.80),
		Vector2(0.320, 0.94),
		Vector2(0.000, 1.00),
	]

	var sides: int = 12
	var n_prof: int = prof_v.size()
	var rings_p: Array = []
	var rings_n: Array = []
	var rings_c: Array = []
	var lo_fruit := Color(0.60, 0.65, 0.58)
	var hi_fruit := Color(0.98, 1.00, 0.94)
	var phase_wob: float = rng.randf() * TAU

	for i: int in range(n_prof):
		var pv: Vector2 = prof_v[i]
		var r_cur: float = pv.x * max_r
		var y_local: float = pv.y * half_h

		# Tính tiếp tuyến kinh tuyến để dựng pháp tuyến mượt hướng ra ngoài
		var i_prev: int = maxi(0, i - 1)
		var i_next: int = mini(n_prof - 1, i + 1)
		var p_prev: Vector2 = prof_v[i_prev]
		var p_next: Vector2 = prof_v[i_next]
		var dr: float = (p_next.x - p_prev.x) * max_r
		var dy: float = (p_next.y - p_prev.y) * half_h
		var nr_rad: float = dy
		var ny_up: float = -dr

		var ring_p: Array[Vector3] = []
		var ring_n: Array[Vector3] = []
		ring_p.resize(sides)
		ring_n.resize(sides)

		var t_h: float = clampf((pv.y + 1.0) * 0.5, 0.0, 1.0)
		var c_ring: Color = lo_fruit.lerp(hi_fruit, pow(t_h, 0.85))
		rings_c.append(c_ring)

		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			# Biến dạng hữu cơ cực nhẹ (3.5%) tạo dáng quả mít tự nhiên không cứng như khối tiện
			var bump_f: float = 1.0 + 0.035 * sin(ang * 3.0 + phase_wob) * sin(t_h * PI)
			var rr: float = r_cur * bump_f
			var rad_vec: Vector3 = axis_out * ca + axis_side * sa
			ring_p[s] = fruit_center + axis_up * y_local + rad_vec * rr

			var raw_n: Vector3 = rad_vec * nr_rad + axis_up * ny_up
			if i == 0:
				raw_n = -axis_up
			elif i == n_prof - 1:
				raw_n = axis_up
			ring_n[s] = raw_n.normalized() if raw_n.length_squared() > 1e-8 else axis_up

		rings_p.append(ring_p)
		rings_n.append(ring_n)

	for i: int in range(n_prof - 1):
		var rp0: Array = rings_p[i]
		var rp1: Array = rings_p[i + 1]
		var rn0: Array = rings_n[i]
		var rn1: Array = rings_n[i + 1]
		var col0: Color = rings_c[i]
		var col1: Color = rings_c[i + 1]
		var r0_flag: float = (prof_v[i] as Vector2).x
		var r1_flag: float = (prof_v[i + 1] as Vector2).x

		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = rp0[s]
			var p10: Vector3 = rp0[sn]
			var p11: Vector3 = rp1[sn]
			var p01: Vector3 = rp1[s]
			var n00: Vector3 = rn0[s]
			var n10: Vector3 = rn0[sn]
			var n11: Vector3 = rn1[sn]
			var n01: Vector3 = rn1[s]

			# Kiểm tra chiều quấn hướng ra ngoài so với pháp tuyến trung bình
			if r0_flag > 1e-4:
				var e1: Vector3 = p10 - p00
				var e2: Vector3 = p11 - p00
				var n_avg: Vector3 = (n00 + n10 + n11)
				if e1.cross(e2).dot(n_avg) >= 0.0:
					b.tri("jackfruit_skin", [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [col0, col0, col1])
				else:
					b.tri("jackfruit_skin", [p00, p11, p10], [n00, n11, n10], Builder.NO_UV, [col0, col1, col0])
			if r1_flag > 1e-4:
				var e3: Vector3 = p11 - p00
				var e4: Vector3 = p01 - p00
				var n_avg2: Vector3 = (n00 + n11 + n01)
				if e3.cross(e4).dot(n_avg2) >= 0.0:
					b.tri("jackfruit_skin", [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [col0, col1, col1])
				else:
					b.tri("jackfruit_skin", [p00, p01, p11], [n00, n01, n11], Builder.NO_UV, [col0, col1, col1])


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["jackfruit_glossy"])
	var fol_mat: ShaderMaterial = b.mats["jackfruit_glossy"]
	fol_mat.set_shader_parameter("tint", Color(0.82, 0.89, 0.80))
	fol_mat.set_shader_parameter("translucent", Color(0.20, 0.34, 0.11))
	fol_mat.set_shader_parameter("rough", 0.68)
	fol_mat.set_shader_parameter("spec", 0.18)

	var h_scale: float = tree_height / 4.50
	var r_scale: float = canopy_radius / 1.75
	var lo_bark := Color(0.76, 0.72, 0.74)
	var hi_bark := Color(0.98, 0.96, 0.92)

	# 1. Bộ rễ cổ thấp gọn ôm đất tại y = 0.0 (kín đáy Vector3.DOWN, phù hợp cây mít vườn cỏ IMG_5361)
	FloraPalette.add_buttress_roots(
		b,
		"bark_rough_grey",
		Vector3.ZERO,
		trunk_radius * 0.95,
		5,
		trunk_radius * 1.45,
		0.17 * h_scale,
		rng,
		Color(0.72, 0.68, 0.70),
		Color(0.92, 0.90, 0.86)
	)

	# 2. Thân chính thẳng thanh mảnh xuyên tâm lên tán (y = 0.0 .. 3.65m * h_scale)
	var trunk_ys: Array[float] = [
		0.00,
		0.35 * h_scale,
		0.80 * h_scale,
		1.18 * h_scale,
		1.65 * h_scale,
		2.20 * h_scale,
		2.78 * h_scale,
		3.28 * h_scale,
		3.68 * h_scale,
	]
	var trunk_pts: Array = []
	var trunk_rads: Array = []
	for ty: float in trunk_ys:
		trunk_pts.append(_trunk_center_at(ty, h_scale))
		trunk_rads.append(_trunk_radius_at(ty, h_scale))

	FloraPalette.add_branch_chain(
		b,
		"bark_rough_grey",
		trunk_pts,
		trunk_rads,
		10,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# 3. Hai quả mít xanh gai đặc trưng (`0.24 x 0.36 m`) treo cuống ngắn sát thân tại y = 1.05m & y = 1.48m
	if show_jackfruits:
		# Quả 1 (thấp hơn, quả biểu trưng IMG_5361): phía trước-phải (+X, +Z), y = 1.05m
		_add_jackfruit(
			b,
			1.27 * h_scale,
			1.05 * h_scale,
			38.0,
			0.24,
			0.36,
			14.0,
			h_scale,
			rng
		)
		# Quả 2 (cao hơn): phía trước-trái (-X, +Z), y = 1.48m, thấy rõ cả từ mặt trước, iso34, mặt sau và góc thấp
		_add_jackfruit(
			b,
			1.70 * h_scale,
			1.48 * h_scale,
			-52.0,
			0.23,
			0.35,
			13.0,
			h_scale,
			rng
		)

	# 4. Hệ thống cành phân tầng từ y = 1.05m lên đỉnh tạo khung tán tháp bầu dục không đối xứng (IMG_5361..5381)
	# Cấu trúc: [attach_y_base, az_deg, reach_m, rise_m, base_r_mult, lobe_rx, lobe_ry, lobe_rz, clusters, card_sz, split_sub]
	var branch_specs: Array = [
		# --- Tầng 1 (Cành thấp y = 1.25 .. 1.62m): nâng cao hơn chút để lộ rõ 2 quả mít ở +38° và -72° ---
		[1.24, -128.0, 0.92, 0.48, 0.40, 0.50, 0.36, 0.48, 10, 0.66, true],
		[1.32, 114.0,  1.00, 0.52, 0.42, 0.54, 0.38, 0.52, 11, 0.68, true],
		[1.42, -12.0,  0.88, 0.58, 0.38, 0.48, 0.36, 0.46, 10, 0.66, false],
		[1.50, 168.0,  0.94, 0.58, 0.39, 0.52, 0.38, 0.50, 10, 0.68, true],

		# --- Tầng 2 (Cành chính thân giữa y = 1.75 .. 2.30m): phần bụng rộng nhất của tán tháp bầu dục ---
		[1.75, 42.0,   1.08, 0.74, 0.46, 0.58, 0.46, 0.56, 14, 0.74, true],
		[1.88, -58.0,  1.04, 0.76, 0.44, 0.56, 0.44, 0.54, 13, 0.72, true],
		[2.02, 138.0,  1.10, 0.78, 0.45, 0.58, 0.46, 0.56, 14, 0.74, true],
		[2.14, -148.0, 1.04, 0.80, 0.43, 0.56, 0.44, 0.54, 13, 0.72, true],
		[2.28, 88.0,   1.00, 0.82, 0.41, 0.54, 0.44, 0.52, 12, 0.72, true],

		# --- Tầng 3 (Cành trên vươn chéo lên y = 2.52 .. 3.08m): thuôn dần về chóp ---
		[2.52, -16.0,  0.84, 0.82, 0.36, 0.52, 0.44, 0.50, 12, 0.70, true],
		[2.68, 105.0,  0.80, 0.84, 0.35, 0.50, 0.42, 0.48, 11, 0.68, false],
		[2.82, -118.0, 0.78, 0.84, 0.34, 0.50, 0.42, 0.48, 11, 0.68, false],
		[2.98, 18.0,   0.68, 0.80, 0.30, 0.46, 0.40, 0.44, 10, 0.66, false],
		[3.10, -172.0, 0.64, 0.76, 0.28, 0.44, 0.38, 0.42, 10, 0.66, false],
	]

	for b_idx: int in range(branch_specs.size()):
		var spec: Array = branch_specs[b_idx]
		var att_y: float = float(spec[0]) * h_scale
		var az_deg: float = float(spec[1]) + rng.randf_range(-5.0, 5.0)
		var reach: float = float(spec[2]) * r_scale
		var rise: float = float(spec[3]) * h_scale
		var br_r0: float = trunk_radius * float(spec[4])
		var l_rx: float = float(spec[5]) * r_scale
		var l_ry: float = float(spec[6]) * h_scale
		var l_rz: float = float(spec[7]) * r_scale
		var cl_n: int = int(spec[8])
		var card_sz: float = float(spec[9]) * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35)
		var do_sub: bool = bool(spec[10])

		var az_r: float = deg_to_rad(az_deg)
		var dir_xz := Vector3(sin(az_r), 0.0, cos(az_r)).normalized()
		var side_xz := Vector3(cos(az_r), 0.0, -sin(az_r)).normalized()

		var p0: Vector3 = _trunk_center_at(att_y, h_scale)
		var bend_s: float = rng.randf_range(-0.08, 0.08) * r_scale
		var p1: Vector3 = p0 + dir_xz * (reach * 0.46) + side_xz * bend_s + Vector3(0.0, rise * 0.42, 0.0)
		var p2: Vector3 = p0 + dir_xz * reach + side_xz * (bend_s * 0.6) + Vector3(0.0, rise, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p0, p1, p2],
			[br_r0, br_r0 * 0.62, maxf(0.011, br_r0 * 0.28)],
			7,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Đám tán lá chính ở đầu cành
		var lobe_c: Vector3 = p2 + Vector3(0.0, 0.10 * h_scale, 0.0)
		FloraPalette.add_foliage_cloud(
			b,
			"jackfruit_glossy",
			lobe_c,
			Vector3(l_rx, l_ry, l_rz),
			cl_n,
			card_sz,
			rng,
			0.42
		)

		# Nhánh phụ chẻ chữ V nâng cụm lá thứ cấp làm dày khối tán 3D & tự nhiên theo IMG_5361/5378
		if do_sub:
			var sub_sign: float = 1.0 if (b_idx % 2 == 0) else -1.0
			var sub_az: float = az_r + sub_sign * deg_to_rad(32.0)
			var sub_dir := Vector3(sin(sub_az), 0.0, cos(sub_az)).normalized()
			var sub_tip: Vector3 = p1 + sub_dir * (reach * 0.56) + Vector3(0.0, rise * 0.58, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[p1, sub_tip],
				[br_r0 * 0.42, maxf(0.009, br_r0 * 0.18)],
				6,
				lo_bark,
				hi_bark,
				false,
				true
			)
			FloraPalette.add_foliage_cloud(
				b,
				"jackfruit_glossy",
				sub_tip + Vector3(0.0, 0.08 * h_scale, 0.0),
				Vector3(l_rx * 0.78, l_ry * 0.82, l_rz * 0.78),
				maxi(7, cl_n - 4),
				card_sz * 0.92,
				rng,
				0.44
			)

	# 5. Búp ngọn trên cùng (y = 3.45 .. 4.50m): 2 chồi ngọn chéo nhẹ + thùy đỉnh tháp bầu dục không đối xứng
	var leader_top: Vector3 = _trunk_center_at(3.52 * h_scale, h_scale)
	var apex_shoots: Array = [
		[Vector3(0.12 * r_scale, 0.30 * h_scale, 0.08 * r_scale), Vector3(0.42 * r_scale, 0.34 * h_scale, 0.40 * r_scale), 11, 0.62],
		[Vector3(-0.15 * r_scale, 0.26 * h_scale, -0.08 * r_scale), Vector3(0.38 * r_scale, 0.30 * h_scale, 0.38 * r_scale), 10, 0.60],
	]
	for s_idx: int in range(apex_shoots.size()):
		var sh: Array = apex_shoots[s_idx]
		var off_v: Vector3 = sh[0]
		var sh_rad: Vector3 = sh[1]
		var sh_cl: int = int(sh[2])
		var sh_card: float = float(sh[3]) * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35)
		var tip_s: Vector3 = leader_top + off_v
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[leader_top - Vector3(0.0, 0.14 * h_scale, 0.0), tip_s],
			[trunk_radius * 0.22, maxf(0.009, trunk_radius * 0.10)],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)
		FloraPalette.add_foliage_cloud(b, "jackfruit_glossy", tip_s, sh_rad, sh_cl, sh_card, rng, 0.42)

	# Thùy chóp đỉnh hoàn thiện chiều cao mục tiêu ~4.50m (không cụt phẳng)
	var crown_apex_c: Vector3 = leader_top + Vector3(0.03 * r_scale, 0.26 * h_scale, -0.02 * r_scale)
	var crown_apex_r := Vector3(0.38 * r_scale, 0.26 * h_scale, 0.36 * r_scale)
	FloraPalette.add_foliage_cloud(
		b,
		"jackfruit_glossy",
		crown_apex_c,
		crown_apex_r,
		10,
		0.56 * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35),
		rng,
		0.40
	)

	# 6. Cụm lá lõi trung tâm phía trên (y = 2.45 .. 3.15m) khóa kín khối tán 3D 360° mà vẫn giữ thoáng phần gốc đeo 2 quả mít
	var core_c: Vector3 = _trunk_center_at(2.68 * h_scale, h_scale)
	FloraPalette.add_foliage_cloud(
		b,
		"jackfruit_glossy",
		core_c,
		Vector3(0.68 * r_scale, 0.62 * h_scale, 0.66 * r_scale),
		14,
		0.78 * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35),
		rng,
		0.36
	)

	root.add_child(b.commit("CayMitVuonTruongMesh", true))
