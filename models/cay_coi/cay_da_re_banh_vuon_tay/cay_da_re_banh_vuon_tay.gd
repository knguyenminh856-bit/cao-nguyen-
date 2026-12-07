@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Đa / Si Cổ Thụ Rễ Bạnh Vườn Cỏ Khu Tây (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5359.jpg, IMG_5360.jpg (cao 11.60m, BK tán 4.40m, BK thân 0.52m, 5 múi rễ bạnh ~1.55m).
## Origin (0, 0, 0) tại tâm mặt đáy gốc rễ tiếp đất (AABB.position.y == 0.000), thế cây đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(6.0, 16.0, 0.1) var tree_height: float = 11.6:
	set(v):
		tree_height = clampf(v, 6.0, 16.0)
		_queue()

@export_range(2.2, 6.5, 0.1) var canopy_radius: float = 4.4:
	set(v):
		canopy_radius = clampf(v, 2.2, 6.5)
		_queue()

@export_range(0.24, 0.85, 0.01) var trunk_radius: float = 0.52:
	set(v):
		trunk_radius = clampf(v, 0.24, 0.85)
		_queue()

@export var seed_val: int = 5359:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 2.98, canopy_radius * 0.352)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


## Dựng 1 múi rễ bạnh nổi bò dài trên mặt đất y = 0.0 với mặt đáy phẳng hàn kín Vector3.DOWN (không chìm âm).
func _add_grounded_buttress_fin(
	b: Variant,
	mat_key: String,
	base_ang: float,
	trunk_r: float,
	total_reach: float,
	flare_h: float,
	bend: float,
	half_w_base: float,
	lo: Color,
	hi: Color
) -> Array[Vector3]:
	var segs: int = 7
	var spine_pts: Array[Vector3] = []
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_top := Vector3.ZERO

	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		# Đường cong chữ S tự nhiên dọc thân rễ bò trên mặt cỏ
		var ang: float = base_ang + bend * sin(t * PI * 0.85) * t
		var dir2 := Vector2(sin(ang), cos(ang))
		var perp2 := Vector2(dir2.y, -dir2.x)
		var dist: float = lerpf(trunk_r * 0.45, total_reach, t)
		var half_w: float = lerpf(half_w_base, 0.024, pow(t, 0.70))
		# Sống rễ vồng dày ở đoạn gốc rồi bò sát xuống mặt cỏ
		var crest_y: float = flare_h * pow(1.0 - t, 1.58) + 0.050 * (1.0 - t)

		var cur_l := Vector3(dir2.x * dist - perp2.x * half_w, 0.0, dir2.y * dist - perp2.y * half_w)
		var cur_r := Vector3(dir2.x * dist + perp2.x * half_w, 0.0, dir2.y * dist + perp2.y * half_w)
		var cur_top := Vector3(dir2.x * dist, crest_y, dir2.y * dist)
		spine_pts.append(cur_top)

		if s > 0:
			var c_seg: Color = lo.lerp(hi, 0.28 + 0.52 * (1.0 - t))
			var n_left: Vector3 = (cur_top - prev_top).cross(prev_l - prev_top).normalized()
			if n_left.dot(Vector3(-perp2.x, 0.48, -perp2.y)) < 0.0:
				n_left = -n_left
			var n_right: Vector3 = (prev_r - prev_top).cross(cur_top - prev_top).normalized()
			if n_right.dot(Vector3(perp2.x, 0.48, perp2.y)) < 0.0:
				n_right = -n_right
			b.quad(mat_key, prev_l, cur_l, cur_top, prev_top, n_left, lo, c_seg)
			b.quad(mat_key, prev_r, prev_top, cur_top, cur_r, n_right, lo, c_seg)
			# Hàn kín hoàn toàn mặt đáy dưới gầm rễ tại y = 0.0
			b.quad(mat_key, prev_l, prev_r, cur_r, cur_l, Vector3.DOWN, lo, lo)
			if s == segs:
				var n_tip := Vector3(dir2.x, 0.25, dir2.y).normalized()
				b.tri(mat_key, [cur_l, cur_r, cur_top], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_seg])

		prev_l = cur_l
		prev_r = cur_r
		prev_top = cur_top

	return spine_pts


## Tính độ lệch góc ngắn nhất trong [-PI, PI] giữa hai góc radian.
func _angle_diff(a: float, target: float) -> float:
	var d: float = fmod(target - a + PI, TAU)
	if d < 0.0:
		d += TAU
	return d - PI


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["ficus_banyan"])

	# Tỉ lệ khung kiến trúc bám sát SPEC_ITEMS.json & IMG_5359 / IMG_5360
	var fork_y: float = tree_height * 0.2414  # 2.80m tại tree_height = 11.60m
	var h_scale: float = tree_height / 11.6
	var r_scale: float = canopy_radius / 4.4

	# Bảng sắc vỏ đồng nhất 1 chất liệu bark_rough_grey (xám bạc - nâu lạnh, chuyển tông mượt không ngắt tầng)
	var lo_bark := Color(0.58, 0.58, 0.64)
	var hi_bark := Color(0.96, 0.95, 0.93)
	var lo_rib := Color(0.52, 0.52, 0.59)
	var hi_rib := Color(0.90, 0.89, 0.88)
	var lo_bough := Color(0.56, 0.55, 0.62)
	var hi_bough := Color(0.95, 0.94, 0.92)

	# Góc 5 cành lớn và 5 múi rễ bạnh đồng bộ lực đỡ tự nhiên, thế đẹp nhất mở vòm hướng +Z
	var bough_angles: Array[float] = [
		deg_to_rad(30.0),    # Trước-phải (+Z/+X)
		deg_to_rad(106.0),   # Phải-sau (+X/-Z)
		deg_to_rad(178.0),   # Sau (-Z)
		deg_to_rad(250.0),   # Trái-sau (-X/-Z)
		deg_to_rad(316.0),   # Trước-trái (-X/+Z)
	]

	# -------------------------------------------------------------------------
	# 1. NĂM MÚI RỄ BẠNH NỔI BÒ DÀI ~1.55m TRÊN MẶT CỎ + GÂN TRÒN BÒ LÊN THÂN
	# -------------------------------------------------------------------------
	var root_reach_base: float = maxf(trunk_radius * 2.98, 1.55 * r_scale)
	var root_flare_h: float = minf(1.42 * h_scale, fork_y * 0.51)

	for i: int in range(5):
		var r_ang: float = bough_angles[i] + rng.randf_range(-0.14, 0.14)
		var reach_i: float = root_reach_base * rng.randf_range(0.94, 1.06)
		var flare_i: float = root_flare_h * rng.randf_range(0.88, 1.12)
		var bend_i: float = rng.randf_range(-0.24, 0.24)
		var spine: Array[Vector3] = _add_grounded_buttress_fin(
			b,
			"bark_rough_grey",
			r_ang,
			trunk_radius,
			reach_i,
			flare_i,
			bend_i,
			trunk_radius * 0.46,
			lo_bark,
			hi_bark
		)

		# Ống gân rễ tròn gân guốc chạy dọc từ thân cao y=3.2m lượn mượt dọc sống lưng múi rễ bạnh tới gần chóp
		var dir_r := Vector3(sin(r_ang), 0.0, cos(r_ang))
		var r5_rad: float = trunk_radius * 0.068
		var r6_rad: float = trunk_radius * 0.036
		var sp5: Vector3 = spine[5]
		var sp6: Vector3 = spine[6]
		var pt5 := Vector3(sp5.x, maxf(sp5.y + 0.01 * h_scale, r5_rad + 0.02), sp5.z)
		var pt6 := Vector3(sp6.x, maxf(sp6.y + 0.005 * h_scale, r6_rad + 0.015), sp6.z)
		var ridge_pts: Array = [
			dir_r * (trunk_radius * 0.68) + Vector3(0.0, fork_y + 0.42 * h_scale, 0.0),
			dir_r * (trunk_radius * 0.78) + Vector3(0.0, fork_y * 0.68, 0.0),
			spine[1] + Vector3(0.0, 0.04 * h_scale, 0.0),
			spine[2] + Vector3(0.0, 0.025 * h_scale, 0.0),
			spine[4] + Vector3(0.0, 0.018 * h_scale, 0.0),
			pt5,
			pt6,
		]
		var ridge_rads: Array = [
			trunk_radius * 0.17,
			trunk_radius * 0.22,
			trunk_radius * 0.21,
			trunk_radius * 0.16,
			trunk_radius * 0.105,
			r5_rad,
			r6_rad,
		]
		FloraPalette.add_branch_chain(b, "bark_rough_grey", ridge_pts, ridge_rads, 7, lo_rib, hi_bark, true, true)

		# Múi rễ bạnh phụ ngắn nằm xen giữa 2 múi rễ chính tăng độ vững bề thế sát đất y = 0.0
		var mid_ang: float = r_ang + deg_to_rad(36.0) + rng.randf_range(-0.10, 0.10)
		_add_grounded_buttress_fin(
			b,
			"bark_rough_grey",
			mid_ang,
			trunk_radius * 0.92,
			trunk_radius * 1.90 * rng.randf_range(0.88, 1.10),
			root_flare_h * 0.60 * rng.randf_range(0.85, 1.12),
			rng.randf_range(-0.18, 0.18),
			trunk_radius * 0.30,
			lo_rib,
			hi_rib
		)

	# -------------------------------------------------------------------------
	# 2. LÕI THÂN TRỤ THẲNG CAO 2.80m (đáy tiếp đất phẳng tuyệt đối y = 0.000)
	# -------------------------------------------------------------------------
	var core_lean := Vector3(0.04 * r_scale, 0.0, 0.01 * r_scale)
	var core_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.18 * h_scale, 0.0),  # Đốt đầu thẳng đứng tuyệt đối -> đáy kín phẳng tại y = 0.000
		Vector3(core_lean.x * 0.28, fork_y * 0.42, core_lean.z * 0.28),
		Vector3(core_lean.x * 0.72, fork_y * 0.78, core_lean.z * 0.72),
		Vector3(core_lean.x, fork_y, core_lean.z),
		Vector3(core_lean.x * 1.10, fork_y + 0.78 * h_scale, core_lean.z * 1.10),
	]
	var core_rads: Array = [
		trunk_radius * 0.96,
		trunk_radius * 0.90,
		trunk_radius * 0.80,
		trunk_radius * 0.76,
		trunk_radius * 0.74,
		trunk_radius * 0.54,
	]
	FloraPalette.add_branch_chain(b, "bark_rough_grey", core_pts, core_rads, 12, lo_bark, hi_bark, true, true)

	# -------------------------------------------------------------------------
	# 3. HÀNG CHỤC RỄ PHỤ KHÍ SINH SONG SONG ÔM CHẶT THÂN & TÁCH MƯỢT LÊN 5 CÀNH
	# -------------------------------------------------------------------------
	# 22 dải rễ cột dọc nổi gân sâu chạy song song từ y = 0.0 và thuôn mượt ôm vào chạc 5 cành lớn (xóa gờ vai ngang)
	var rib_count: int = 22
	for i: int in range(rib_count):
		var a0: float = TAU * float(i) / float(rib_count) + rng.randf_range(-0.05, 0.05)

		# Tìm cành lớn gần góc a0 nhất để các gân rễ trên y=2.6m uốn chảy hòa vào thân cành lớn tự nhiên
		var nearest_ang: float = bough_angles[0]
		var best_abs: float = 999.0
		for bi: int in range(5):
			var d_ang: float = absf(_angle_diff(a0, bough_angles[bi]))
			if d_ang < best_abs:
				best_abs = d_ang
				nearest_ang = bough_angles[bi]
		var pull_to_bough: float = _angle_diff(a0, nearest_ang) * 0.55

		var rib_h: float = fork_y + rng.randf_range(0.55, 1.75) * h_scale
		var rib_r_base: float = trunk_radius * rng.randf_range(0.14, 0.21)
		var rib_r_top: float = rib_r_base * rng.randf_range(0.24, 0.38)  # Thuôn mảnh chìm êm vào vỏ cành, không tạo gờ cụt
		var base_ring: float = trunk_radius * rng.randf_range(0.84, 1.02)
		var mid_ring: float = trunk_radius * rng.randf_range(0.56, 0.68)
		var twist: float = rng.randf_range(-0.10, 0.10)

		var x0: float = sin(a0) * base_ring
		var z0: float = cos(a0) * base_ring
		var r_pts: Array = [
			Vector3(x0, 0.0, z0),
			Vector3(x0, 0.14 * h_scale, z0),  # Đốt đầu thẳng đứng tuyệt đối -> min_y == 0.000
		]
		var r_rads: Array = [rib_r_base * 1.12, rib_r_base]

		var segs: int = 7
		for s: int in range(1, segs + 1):
			var t: float = float(s) / float(segs)
			var y_cur: float = lerpf(0.14 * h_scale, rib_h, t)
			var upper_t: float = clampf((y_cur - fork_y * 0.85) / maxf(0.4, rib_h - fork_y * 0.85), 0.0, 1.0)
			var ang: float = a0 + twist * t + pull_to_bough * upper_t * upper_t + sin(t * PI * 2.0 + float(i) * 0.6) * 0.035
			var flare_extra: float = pow(maxf(0.0, 1.0 - t * 2.6), 2.0) * trunk_radius * 0.22
			# Trên cao > fork_y, gân rễ thu sát vào gốc cành (hoặc vươn nhẹ theo trục cành gần nhất)
			var cur_ring: float = lerpf(base_ring * 0.92, mid_ring, pow(t, 0.72)) + flare_extra
			var bough_follow: Vector3 = Vector3(sin(nearest_ang), 0.0, cos(nearest_ang)) * (upper_t * upper_t * 0.34 * r_scale)
			var cx: float = core_lean.x * t + sin(ang) * cur_ring * (1.0 - 0.24 * upper_t) + bough_follow.x
			var cz: float = core_lean.z * t + cos(ang) * cur_ring * (1.0 - 0.24 * upper_t) + bough_follow.z
			r_pts.append(Vector3(cx, y_cur, cz))
			r_rads.append(lerpf(rib_r_base, rib_r_top, pow(t, 0.85)))

		var shade_k: float = rng.randf_range(0.88, 1.04)
		var c_lo := Color(lo_rib.r * shade_k, lo_rib.g * shade_k, lo_rib.b * shade_k)
		var c_hi := Color(minf(1.0, hi_rib.r * shade_k), minf(1.0, hi_rib.g * shade_k), minf(1.0, hi_rib.b * shade_k))
		FloraPalette.add_branch_chain(b, "bark_rough_grey", r_pts, r_rads, 6, c_lo, c_hi, true, true)

	# 10 sợi rễ khí sinh đan chéo ôm chặt thân chính (bắt đầu y = 0.28m để bảo đảm không âm đáy)
	FloraPalette.add_braided_aerial_roots(
		b,
		"bark_rough_grey",
		Vector3(0.0, 0.28 * h_scale, 0.0),
		fork_y * 1.02,
		trunk_radius * 0.88,
		trunk_radius * 0.56,
		10,
		rng,
		lo_rib,
		hi_rib
	)

	# -------------------------------------------------------------------------
	# 4. NĂM CÀNH LỚN DỐC ĐỨNG UỐN GÂN GUỐC TỪ y = 2.80m & HỆ NHÁNH CẤP 2-3 DÀY ĐẸP
	# -------------------------------------------------------------------------
	var bough_start_offsets: Array[float] = [0.00, 0.28, 0.46, 0.16, 0.34]
	var bough_reaches: Array[float] = [0.62, 0.62, 0.56, 0.61, 0.62]
	var bough_end_fracs: Array[float] = [0.71, 0.74, 0.76, 0.73, 0.70]

	for i: int in range(5):
		var ang: float = bough_angles[i] + rng.randf_range(-0.06, 0.06)
		var dir_xz := Vector3(sin(ang), 0.0, cos(ang)).normalized()
		var side_xz := Vector3(cos(ang), 0.0, -sin(ang)).normalized()

		var start_y: float = fork_y + bough_start_offsets[i] * h_scale
		var start_pt := Vector3(core_lean.x, start_y - 0.14 * h_scale, core_lean.z) + dir_xz * (trunk_radius * 0.22)
		var reach: float = canopy_radius * bough_reaches[i] * rng.randf_range(0.97, 1.03)
		var end_y: float = tree_height * bough_end_fracs[i] * rng.randf_range(0.97, 1.03)
		var dy: float = end_y - start_y

		# Dáng cành đa cổ thụ có khúc khuỷu gân guốc tự nhiên: lên dốc đứng mạnh rồi bung vòm tỏa ngang
		var bend_s: float = (1.0 if i % 2 == 0 else -1.0) * rng.randf_range(0.18, 0.30) * r_scale
		var p1: Vector3 = start_pt + dir_xz * (reach * 0.21) + side_xz * (bend_s * 0.55) + Vector3(0.0, dy * 0.34, 0.0)
		var p2: Vector3 = start_pt + dir_xz * (reach * 0.47) - side_xz * (bend_s * 0.40) + Vector3(0.0, dy * 0.64, 0.0)
		var p3: Vector3 = start_pt + dir_xz * (reach * 0.76) + side_xz * (bend_s * 0.62) + Vector3(0.0, dy * 0.86, 0.0)
		var p4: Vector3 = start_pt + dir_xz * reach + Vector3(0.0, dy, 0.0)

		var r0: float = trunk_radius * rng.randf_range(0.43, 0.49)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[start_pt, p1, p2, p3, p4],
			[r0, r0 * 0.78, r0 * 0.58, r0 * 0.38, r0 * 0.21],
			8,
			lo_bough,
			hi_bough,
			false,
			true
		)

		# Dải gân rễ khí sinh ôm sát từ mặt dưới cành p1 chảy liền vào thân chính (không lơ lửng)
		var strap_pts: Array = [
			p1 - Vector3(0.0, r0 * 0.52, 0.0),
			start_pt.lerp(p1, 0.45) - Vector3(0.0, r0 * 0.42, 0.0),
			Vector3(core_lean.x, start_y - 0.65 * h_scale, core_lean.z) + dir_xz * (trunk_radius * 0.74),
			Vector3(core_lean.x * 0.4, 0.45 * h_scale, core_lean.z * 0.4) + dir_xz * (trunk_radius * 0.85),
		]
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			strap_pts,
			[r0 * 0.28, r0 * 0.26, r0 * 0.24, r0 * 0.18],
			6,
			lo_rib,
			hi_rib,
			true,
			true
		)

		# Râu rễ khí sinh mảnh buông ngắn đặc trưng họ Đa/Si ngay dưới nách cành p1..p2 (chỉ dài 0.75..1.05m)
		if i == 0 or i == 2 or i == 4:
			var beard_base: Vector3 = p1.lerp(p2, 0.25) - Vector3(0.0, r0 * 0.50, 0.0)
			var beard_len: float = rng.randf_range(0.75, 1.05) * h_scale
			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[
					beard_base,
					beard_base + Vector3(side_xz.x * 0.04, -beard_len * 0.52, side_xz.z * 0.04),
					beard_base + Vector3(-side_xz.x * 0.02, -beard_len, -side_xz.z * 0.02),
				],
				[0.024, 0.017, 0.010],
				5,
				lo_rib,
				hi_rib,
				true,
				true
			)

		# Nhánh rìa thấp thanh mảnh mọc từ đoạn p1..p2 (y ~ 5.0..6.4m) gợi nét cành thoáng IMG_5359
		if i == 0 or i == 1 or i == 3:
			var low_ang: float = ang + (0.62 if i % 2 == 0 else -0.62)
			var low_dir := Vector3(sin(low_ang), 0.0, cos(low_ang)).normalized()
			var low_base: Vector3 = p1.lerp(p2, 0.62)
			var low_mid: Vector3 = low_base + low_dir * (0.78 * r_scale) + Vector3(0.0, 0.42 * h_scale, 0.0)
			var low_tip: Vector3 = low_base + low_dir * (1.42 * r_scale) + Vector3(0.0, 0.72 * h_scale, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[low_base, low_mid, low_tip],
				[r0 * 0.24, r0 * 0.14, r0 * 0.06],
				5,
				lo_bough,
				hi_bough,
				false,
				true
			)
			# Cụm lá nhỏ thoáng trên nhánh rìa thấp
			FloraPalette.add_foliage_cloud(
				b,
				"ficus_banyan",
				low_tip + Vector3(0.0, 0.16 * h_scale, 0.0),
				Vector3(0.76 * r_scale, 0.42 * h_scale, 0.76 * r_scale),
				8,
				0.92 * maxf(r_scale, 0.75),
				rng,
				0.48
			)

		# 3 nhánh cấp 2 tỏa rộng từ mỗi cành lớn
		for sub_s: int in range(3):
			var sgn: float = -1.0 if sub_s == 0 else (1.0 if sub_s == 1 else (0.35 if i % 2 == 0 else -0.35))
			var sub_ang: float = ang + sgn * rng.randf_range(0.38, 0.56)
			var sub_dir := Vector3(sin(sub_ang), 0.0, cos(sub_ang)).normalized()
			var sub_base: Vector3 = p2 if sub_s == 0 else (p2.lerp(p3, 0.55) if sub_s == 1 else p3)
			var sub_len: float = canopy_radius * (rng.randf_range(0.28, 0.35) if sub_s < 2 else rng.randf_range(0.22, 0.28))
			var sub_rise: float = tree_height * (rng.randf_range(0.07, 0.11) if sub_s == 0 else rng.randf_range(0.11, 0.15))
			var sub_mid: Vector3 = sub_base + sub_dir * (sub_len * 0.52) + Vector3(0.0, sub_rise * 0.58, 0.0)
			var sub_tip: Vector3 = sub_base + sub_dir * sub_len + Vector3(0.0, sub_rise, 0.0)

			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[sub_base, sub_mid, sub_tip],
				[r0 * 0.35, r0 * 0.22, r0 * 0.10],
				6,
				lo_bough,
				hi_bough,
				false,
				true
			)

			# Nhánh cấp 3 vươn chéo nâng cụm lá rìa tán
			var twig_ang: float = sub_ang + (-0.34 if sub_s % 2 == 0 else 0.34)
			var twig_tip: Vector3 = sub_mid + Vector3(sin(twig_ang), 0.42, cos(twig_ang)).normalized() * (0.78 * r_scale)
			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[sub_mid, twig_tip],
				[r0 * 0.14, r0 * 0.055],
				5,
				lo_bough,
				hi_bough,
				false,
				true
			)

			if sub_s < 2:
				var sub_cloud_r := Vector3(1.04 * r_scale, 0.62 * h_scale, 1.04 * r_scale)
				FloraPalette.add_foliage_cloud(
					b,
					"ficus_banyan",
					sub_tip + Vector3(0.0, 0.16 * h_scale, 0.0),
					sub_cloud_r,
					12,
					1.12 * maxf(r_scale, 0.75),
					rng,
					0.46
				)

		# Thùy tán lớn chính ở đầu mỗi cành lớn
		var lobe_r := Vector3(1.24 * r_scale, 0.74 * h_scale, 1.24 * r_scale)
		FloraPalette.add_foliage_cloud(
			b,
			"ficus_banyan",
			p4 + Vector3(0.0, 0.26 * h_scale, 0.0),
			lobe_r,
			16,
			1.18 * maxf(r_scale, 0.75),
			rng,
			0.45
		)

		# Thùy cầu nối tầng trung (y = 8.4..9.4m) nối mượt các thùy rìa với chóp tán
		var bridge_pos: Vector3 = Vector3(dir_xz.x * canopy_radius * 0.38, tree_height * rng.randf_range(0.76, 0.81), dir_xz.z * canopy_radius * 0.38)
		var bridge_r := Vector3(1.18 * r_scale, 0.68 * h_scale, 1.18 * r_scale)
		FloraPalette.add_foliage_cloud(
			b,
			"ficus_banyan",
			bridge_pos,
			bridge_r,
			13,
			1.16 * maxf(r_scale, 0.75),
			rng,
			0.44
		)

	# -------------------------------------------------------------------------
	# 5. TRỤC CÀNH TRUNG TÂM UỐN TỰ NHIÊN & VÒM TÁN ĐỈNH CHUẨN 11.60m
	# -------------------------------------------------------------------------
	var leader_base := Vector3(core_lean.x, fork_y + 0.35 * h_scale, core_lean.z)
	var leader_p1 := Vector3(core_lean.x - 0.20 * r_scale, tree_height * 0.44, core_lean.z - 0.10 * r_scale)
	var leader_p2 := Vector3(core_lean.x + 0.15 * r_scale, tree_height * 0.64, core_lean.z + 0.04 * r_scale)
	var leader_top := Vector3(core_lean.x + 0.02 * r_scale, tree_height * 0.795, core_lean.z + 0.02 * r_scale)
	FloraPalette.add_branch_chain(
		b,
		"bark_rough_grey",
		[leader_base, leader_p1, leader_p2, leader_top],
		[trunk_radius * 0.42, trunk_radius * 0.31, trunk_radius * 0.22, trunk_radius * 0.12],
		8,
		lo_bough,
		hi_bough,
		false,
		true
	)

	# 3 nhánh tỏa tầng trên đỡ vòm trung tâm cao thoáng
	for k: int in range(3):
		var ka: float = deg_to_rad(10.0 + float(k) * 120.0) + rng.randf_range(-0.10, 0.10)
		var kdir := Vector3(sin(ka), 0.0, cos(ka)).normalized()
		var k_mid: Vector3 = leader_top + kdir * (canopy_radius * 0.18) + Vector3(0.0, tree_height * 0.05, 0.0)
		var k_tip: Vector3 = leader_top + kdir * (canopy_radius * 0.34) + Vector3(0.0, tree_height * 0.085, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[leader_p2.lerp(leader_top, 0.50), k_mid, k_tip],
			[trunk_radius * 0.20, trunk_radius * 0.13, trunk_radius * 0.065],
			6,
			lo_bough,
			hi_bough,
			false,
			true
		)
		var upper_r := Vector3(1.30 * r_scale, 0.72 * h_scale, 1.30 * r_scale)
		FloraPalette.add_foliage_cloud(
			b,
			"ficus_banyan",
			k_tip + Vector3(0.0, 0.16 * h_scale, 0.0),
			upper_r,
			15,
			1.18 * maxf(r_scale, 0.75),
			rng,
			0.44
		)

	# Cụm cầu nối mặt chính diện +Z (lấp nhẹ khe trời hở trên chạc chính diện trong view_front)
	FloraPalette.add_foliage_cloud(
		b,
		"ficus_banyan",
		Vector3(0.06 * r_scale, tree_height * 0.70, 1.48 * r_scale),
		Vector3(1.08 * r_scale, 0.58 * h_scale, 0.96 * r_scale),
		12,
		1.12 * maxf(r_scale, 0.75),
		rng,
		0.45
	)

	# Lõi tán bóng râm nội khu (tạo chiều sâu tối tự nhiên nhìn từ góc thấp view_low_detail)
	FloraPalette.add_foliage_cloud(
		b,
		"ficus_banyan",
		Vector3(0.0, tree_height * 0.735, 0.08 * r_scale),
		Vector3(1.45 * r_scale, 0.62 * h_scale, 1.45 * r_scale),
		12,
		1.15 * maxf(r_scale, 0.75),
		rng,
		0.32
	)

	# Khối vòm chóp đỉnh khóa chặt tổng chiều cao ~11.60m
	var crown_c := Vector3(0.02 * r_scale, tree_height * 0.878, 0.04 * r_scale)
	var crown_r := Vector3(1.58 * r_scale, 0.72 * h_scale, 1.54 * r_scale)
	FloraPalette.add_foliage_cloud(
		b,
		"ficus_banyan",
		crown_c,
		crown_r,
		20,
		1.16 * maxf(r_scale, 0.75),
		rng,
		0.44
	)

	root.add_child(b.commit("CayDaReBanhVuonTayMesh", true))
