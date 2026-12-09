@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Mít Vườn Trường Đeo 3 Quả Xanh Gai To Trên Thân & Chạc Đôi Thấp (Artocarpus heterophyllus).
## Tĩnh 100% (0 hoạt ảnh, 0 wind sway), chuẩn 1 u = 1 m = 32 texels, lọc Nearest, gl_compatibility / WebGL2.
## Tham chiếu thực địa Đợt 2: dot02_p08_P19 (#19), 86b2d9e8 (U08), U15 (#21), IMG_5361..5381.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.000), mặt đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(3.0, 6.5, 0.05) var tree_height: float = 4.60:
	set(v):
		tree_height = clampf(v, 3.0, 6.5)
		_queue()

@export_range(1.1, 2.6, 0.05) var canopy_radius: float = 1.80:
	set(v):
		canopy_radius = clampf(v, 1.1, 2.6)
		_queue()

@export_range(0.06, 0.20, 0.005) var trunk_radius: float = 0.110:
	set(v):
		trunk_radius = clampf(v, 0.06, 0.20)
		_queue()

@export var show_jackfruits: bool = true:
	set(v):
		show_jackfruits = v
		_queue()

@export var seed_val: int = 5361:
	set(v):
		seed_val = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_f: float = maxf(0.45, trunk_radius * 4.45)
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
	var t: float = clampf(y / maxf(0.01, 3.68 * h_scale), 0.0, 1.0)
	# Thân gỗ hơi nghiêng tự nhiên về +X và uốn nhẹ hữu cơ
	var ox: float = t * 0.18 + sin(t * PI * 1.10) * 0.045
	var oz: float = sin(t * PI * 0.85) * 0.032 + t * 0.04
	return Vector3(ox, y, oz)


func _trunk_radius_at(y: float, h_scale: float) -> float:
	var t: float = clampf(y / maxf(0.01, 3.68 * h_scale), 0.0, 1.0)
	var flare: float = 0.20 * pow(1.0 - clampf(y / (0.38 * h_scale), 0.0, 1.0), 2.0)
	return trunk_radius * (lerpf(1.0, 0.22, pow(t, 0.90)) + flare)


func _fork_center_at(y: float, h_scale: float) -> Vector3:
	# Chạc đôi thấp tách từ y = 0.95 m * h_scale nghiêng về phía -X, +Z (như ảnh thực địa P19)
	var y_start: float = 0.95 * h_scale
	var base_pt: Vector3 = _trunk_center_at(y_start, h_scale)
	var t: float = clampf((y - y_start) / maxf(0.01, 1.75 * h_scale), 0.0, 1.0)
	return Vector3(
		base_pt.x - t * 0.56 - sin(t * PI) * 0.04,
		y,
		base_pt.z + t * 0.34
	)


func _fork_radius_at(y: float, h_scale: float) -> float:
	var y_start: float = 0.95 * h_scale
	var t: float = clampf((y - y_start) / maxf(0.01, 1.75 * h_scale), 0.0, 1.0)
	return trunk_radius * lerpf(0.64, 0.20, pow(t, 0.88))


## Dựng quả mít xanh gai to bầu dục (0.26..0.34 m x 0.38..0.48 m) có cuống cong gỗ nối khít vào thân hoặc chạc đôi.
func _add_jackfruit(
	b: Variant,
	on_fork: bool,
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

	var trunk_attach: Vector3 = _fork_center_at(attach_y, h_scale) if on_fork else _trunk_center_at(attach_y, h_scale)
	var trunk_at_fruit: Vector3 = _fork_center_at(fruit_center_y, h_scale) if on_fork else _trunk_center_at(fruit_center_y, h_scale)
	var r_trunk: float = _fork_radius_at(fruit_center_y, h_scale) if on_fork else _trunk_radius_at(fruit_center_y, h_scale)
	var max_r: float = fruit_diam * 0.5
	var half_h: float = fruit_height * 0.5

	# Đặt quả mít ôm sát ngay vào thân chính & hõm chạc cành chính (tâm quả cách bề mặt thân ~0.14 m)
	var rad_offset: float = r_trunk + max_r + 0.008
	var fruit_center: Vector3 = Vector3(
		trunk_at_fruit.x + dir_xz.x * rad_offset,
		fruit_center_y,
		trunk_at_fruit.z + dir_xz.z * rad_offset
	)

	var tilt_rad: float = deg_to_rad(tilt_out_deg)
	var axis_up: Vector3 = (Vector3.UP * cos(tilt_rad) - dir_xz * sin(tilt_rad)).normalized()
	var axis_out: Vector3 = side_xz.cross(axis_up).normalized()
	var axis_side: Vector3 = axis_up.cross(axis_out).normalized()

	var top_pt: Vector3 = fruit_center + axis_up * (half_h * 0.94)

	# 1. Cuống mít gỗ ngắn chắc ăn sâu vào lõi thân/chạc -> vồng nhẹ qua rồi rủ xuống đỉnh quả
	var stalk_start: Vector3 = trunk_attach - dir_xz * (r_trunk * 0.30)
	var stalk_mid1: Vector3 = trunk_attach + dir_xz * (r_trunk + 0.010) + Vector3(0.0, 0.014, 0.0)
	var stalk_mid2: Vector3 = Vector3(
		lerpf(stalk_mid1.x, top_pt.x, 0.56),
		maxf(stalk_mid1.y, top_pt.y + 0.028),
		lerpf(stalk_mid1.z, top_pt.z, 0.56)
	)
	var stalk_end: Vector3 = top_pt - axis_up * 0.022
	FloraPalette.add_branch_chain(
		b,
		"bark_mit_xam_nau",
		[stalk_start, stalk_mid1, stalk_mid2, stalk_end],
		[0.022, 0.018, 0.016, 0.023],
		7,
		Color(0.60, 0.56, 0.56),
		Color(0.88, 0.85, 0.80),
		false,
		true
	)

	# Đế đài xanh đậm nơi cuống gắn vào đầu quả mít
	var calyx_top: Vector3 = top_pt + axis_up * 0.020
	var calyx_bot: Vector3 = top_pt - axis_up * 0.020
	FloraPalette.add_branch_chain(
		b,
		"jackfruit_skin",
		[calyx_bot, calyx_top],
		[0.044, 0.028],
		8,
		Color(0.68, 0.72, 0.62),
		Color(0.88, 0.90, 0.80),
		true,
		true
	)

	# 2. Thân quả mít bầu dục gai sần 4-tone xanh vàng (#4A6128..#9AB858)
	var prof_v: Array[Vector2] = [
		Vector2(0.000, -1.00),
		Vector2(0.460, -0.92),
		Vector2(0.765, -0.74),
		Vector2(0.950, -0.46),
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
	var lo_fruit := Color(0.74, 0.78, 0.72)
	var hi_fruit := Color(0.96, 0.97, 0.93)
	var phase_wob: float = rng.randf() * TAU

	for i: int in range(n_prof):
		var pv: Vector2 = prof_v[i]
		var r_cur: float = pv.x * max_r
		var y_local: float = pv.y * half_h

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
		var c_ring: Color = lo_fruit.lerp(hi_fruit, pow(t_h, 0.80))
		rings_c.append(c_ring)

		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var bump_f: float = 1.0 + 0.040 * sin(ang * 3.0 + phase_wob) * sin(t_h * PI)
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

	# Vỏ mít gai 4-tone xanh lục ô-liu trầm tự nhiên (#35471C, #4A6128, #607B35, #779444)
	b.mats["jackfruit_skin"] = FloraPalette._smat(33, ["#35471C", "#4A6128", "#607B35", "#779444"], {
		"rough": 0.74, "spec": 0.20, "bump": 0.70,
	})
	# Thân gỗ xám-nâu tự nhiên
	b.mats["bark_mit_xam_nau"] = FloraPalette._smat(7, ["#2D2528", "#4B3E3B", "#6A5A52", "#8B796D"], {
		"rough": 0.86, "spec": 0.16, "bump": 0.84, "moss": 0.12,
	})

	var fol_mat: ShaderMaterial = b.mats["jackfruit_glossy"]
	fol_mat.set_shader_parameter("tint", Color(0.84, 0.91, 0.80))
	fol_mat.set_shader_parameter("translucent", Color(0.22, 0.36, 0.12))
	fol_mat.set_shader_parameter("rough", 0.64)
	fol_mat.set_shader_parameter("spec", 0.22)

	var h_scale: float = tree_height / 4.60
	var r_scale: float = canopy_radius / 1.80
	var lo_bark := Color(0.75, 0.70, 0.69)
	var hi_bark := Color(0.98, 0.95, 0.90)

	# 1. Bộ rễ cổ gọn bám đất tại y = 0.0 (kín đáy)
	FloraPalette.add_buttress_roots(
		b,
		"bark_mit_xam_nau",
		Vector3.ZERO,
		trunk_radius * 0.95,
		5,
		trunk_radius * 1.50,
		0.18 * h_scale,
		rng,
		Color(0.70, 0.66, 0.66),
		Color(0.92, 0.88, 0.84)
	)

	# 2. Thân chính xám-nâu hơi nghiêng tự nhiên (y = 0.0 .. 3.68m * h_scale)
	var trunk_ys: Array[float] = [
		0.00,
		0.36 * h_scale,
		0.95 * h_scale,
		1.42 * h_scale,
		1.95 * h_scale,
		2.48 * h_scale,
		3.05 * h_scale,
		3.68 * h_scale,
	]
	var trunk_pts: Array = []
	var trunk_rads: Array = []
	for ty: float in trunk_ys:
		trunk_pts.append(_trunk_center_at(ty, h_scale))
		trunk_rads.append(_trunk_radius_at(ty, h_scale))

	FloraPalette.add_branch_chain(
		b,
		"bark_mit_xam_nau",
		trunk_pts,
		trunk_rads,
		10,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Chạc đôi thấp tách từ y = 0.95 m * h_scale vươn chếch về phía (-X, +Z) giống ảnh thực địa P19
	var fork_ys: Array[float] = [
		0.95 * h_scale,
		1.35 * h_scale,
		1.82 * h_scale,
		2.28 * h_scale,
		2.70 * h_scale,
	]
	var fork_pts: Array = []
	var fork_rads: Array = []
	for fy: float in fork_ys:
		fork_pts.append(_fork_center_at(fy, h_scale))
		fork_rads.append(_fork_radius_at(fy, h_scale))

	FloraPalette.add_branch_chain(
		b,
		"bark_mit_xam_nau",
		fork_pts,
		fork_rads,
		9,
		lo_bark,
		hi_bark,
		false,
		true
	)

	# 3. Ba quả mít xanh ô-liu tỉ lệ thực tế tinh tế (Ø 0.23..0.28 m, dài 0.34..0.40 m) ôm sát thân & chạc đôi
	if show_jackfruits:
		# Quả 1 (thấp nhất, y = 1.15 m): trên thân chính ngay vùng hõm chạc đôi, hướng trước-phải (+X, +Z)
		_add_jackfruit(b, false, 1.36 * h_scale, 1.15 * h_scale, 36.0, 0.28, 0.40, 9.0, h_scale, rng)
		# Quả 2 (trung bình, y = 1.55 m): trên thân chạc đôi thấp, hướng trước-trái (-X, +Z)
		_add_jackfruit(b, true, 1.74 * h_scale, 1.55 * h_scale, -56.0, 0.25, 0.37, 8.0, h_scale, rng)
		# Quả 3 (cao hơn, y = 1.95 m): trên thân chính, hướng sau-phải (+X, -Z)
		_add_jackfruit(b, false, 2.13 * h_scale, 1.95 * h_scale, 145.0, 0.23, 0.34, 8.0, h_scale, rng)

	# 4. Hệ cành & các tầng lá mít xanh bóng đậm nhiều tầng (chừa khoảng thoáng dưới y = 1.95 m để lộ 3 quả mít)
	# [on_fork, attach_y, az_deg, reach_m, rise_m, base_r_mult, lobe_rx, lobe_ry, lobe_rz, clusters, card_sz, split_sub]
	var branch_specs: Array = [
		# Tầng tán phụ từ chạc đôi thấp (-X, +Z)
		[true,  1.95, -108.0, 0.88, 0.42, 0.36, 0.50, 0.36, 0.48, 11, 0.66, true],
		[true,  2.28, -42.0,  0.86, 0.48, 0.34, 0.48, 0.36, 0.46, 11, 0.66, true],
		[true,  2.65, -162.0, 0.78, 0.46, 0.30, 0.46, 0.34, 0.44, 10, 0.64, false],

		# Tầng giữa thân chính (y = 1.88 .. 2.45 m)
		[false, 1.88, 106.0,  0.98, 0.54, 0.42, 0.56, 0.40, 0.54, 12, 0.70, true],
		[false, 2.02, 24.0,   0.92, 0.64, 0.40, 0.54, 0.40, 0.52, 12, 0.70, true],
		[false, 2.22, -142.0, 0.96, 0.62, 0.40, 0.54, 0.42, 0.52, 12, 0.70, true],
		[false, 2.42, 166.0,  0.94, 0.64, 0.38, 0.52, 0.40, 0.50, 12, 0.70, true],

		# Tầng trên thân chính (y = 2.68 .. 3.22 m)
		[false, 2.68, -22.0,  0.84, 0.74, 0.36, 0.52, 0.42, 0.50, 12, 0.70, true],
		[false, 2.86, 86.0,   0.82, 0.76, 0.34, 0.50, 0.42, 0.48, 11, 0.68, false],
		[false, 3.04, -102.0, 0.76, 0.74, 0.32, 0.48, 0.40, 0.46, 11, 0.68, false],
		[false, 3.20, 12.0,   0.64, 0.70, 0.28, 0.44, 0.38, 0.44, 10, 0.66, false],
	]

	for b_idx: int in range(branch_specs.size()):
		var spec: Array = branch_specs[b_idx]
		var on_fork: bool = bool(spec[0])
		var att_y: float = float(spec[1]) * h_scale
		var az_deg: float = float(spec[2]) + rng.randf_range(-5.0, 5.0)
		var reach: float = float(spec[3]) * r_scale
		var rise: float = float(spec[4]) * h_scale
		var br_r0: float = trunk_radius * float(spec[5])
		var l_rx: float = float(spec[6]) * r_scale
		var l_ry: float = float(spec[7]) * h_scale
		var l_rz: float = float(spec[8]) * r_scale
		var cl_n: int = int(spec[9])
		var card_sz: float = float(spec[10]) * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35)
		var do_sub: bool = bool(spec[11])

		var az_r: float = deg_to_rad(az_deg)
		var dir_xz := Vector3(sin(az_r), 0.0, cos(az_r)).normalized()
		var side_xz := Vector3(cos(az_r), 0.0, -sin(az_r)).normalized()

		var p0: Vector3 = _fork_center_at(att_y, h_scale) if on_fork else _trunk_center_at(att_y, h_scale)
		var bend_s: float = rng.randf_range(-0.07, 0.07) * r_scale
		var p1: Vector3 = p0 + dir_xz * (reach * 0.46) + side_xz * bend_s + Vector3(0.0, rise * 0.42, 0.0)
		var p2: Vector3 = p0 + dir_xz * reach + side_xz * (bend_s * 0.6) + Vector3(0.0, rise, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_mit_xam_nau",
			[p0, p1, p2],
			[br_r0, br_r0 * 0.62, maxf(0.011, br_r0 * 0.28)],
			7,
			lo_bark,
			hi_bark,
			false,
			true
		)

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

		if do_sub:
			var sub_sign: float = 1.0 if (b_idx % 2 == 0) else -1.0
			var sub_az: float = az_r + sub_sign * deg_to_rad(30.0)
			var sub_dir := Vector3(sin(sub_az), 0.0, cos(sub_az)).normalized()
			var sub_tip: Vector3 = p1 + sub_dir * (reach * 0.56) + Vector3(0.0, rise * 0.58, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_mit_xam_nau",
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

	# 5. Chóp ngọn trên cùng (y = 3.55 .. 4.60 m)
	var leader_top: Vector3 = _trunk_center_at(3.58 * h_scale, h_scale)
	var apex_shoots: Array = [
		[Vector3(0.14 * r_scale, 0.34 * h_scale, 0.08 * r_scale), Vector3(0.44 * r_scale, 0.34 * h_scale, 0.42 * r_scale), 11, 0.64],
		[Vector3(-0.14 * r_scale, 0.28 * h_scale, -0.08 * r_scale), Vector3(0.40 * r_scale, 0.30 * h_scale, 0.38 * r_scale), 10, 0.62],
	]
	for sh: Array in apex_shoots:
		var off_v: Vector3 = sh[0]
		var sh_rad: Vector3 = sh[1]
		var sh_cl: int = int(sh[2])
		var sh_card: float = float(sh[3]) * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35)
		var tip_s: Vector3 = leader_top + off_v
		FloraPalette.add_branch_chain(
			b,
			"bark_mit_xam_nau",
			[leader_top - Vector3(0.0, 0.14 * h_scale, 0.0), tip_s],
			[trunk_radius * 0.22, maxf(0.009, trunk_radius * 0.10)],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)
		FloraPalette.add_foliage_cloud(b, "jackfruit_glossy", tip_s, sh_rad, sh_cl, sh_card, rng, 0.42)

	var crown_apex_c: Vector3 = leader_top + Vector3(0.02 * r_scale, 0.30 * h_scale, -0.02 * r_scale)
	FloraPalette.add_foliage_cloud(
		b,
		"jackfruit_glossy",
		crown_apex_c,
		Vector3(0.38 * r_scale, 0.28 * h_scale, 0.36 * r_scale),
		10,
		0.58 * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35),
		rng,
		0.40
	)

	# 6. Cụm lá lõi trung tâm phía trên (y = 2.65 .. 3.25 m) khóa kín tán 3D 360° nhưng giữ thoáng vùng đeo quả thấp
	var core_c: Vector3 = _trunk_center_at(2.85 * h_scale, h_scale)
	FloraPalette.add_foliage_cloud(
		b,
		"jackfruit_glossy",
		core_c,
		Vector3(0.66 * r_scale, 0.58 * h_scale, 0.64 * r_scale),
		14,
		0.76 * clampf((r_scale + h_scale) * 0.5, 0.75, 1.35),
		rng,
		0.36
	)

	root.add_child(b.commit("CayMitVuonTruongMesh", true))
