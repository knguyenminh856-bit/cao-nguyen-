@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Tràm / Keo Cao Mảnh Dọc Hàng Rào Sân Thể Dục (Acacia / Melaleuca).
## TĨNH 100% (0 hoạt ảnh, 0 wind sway), 1 unit = 1 m = 32 texels, lọc Nearest.
## Tham chiếu thực địa: IMG_5386.jpg, IMG_5387.jpg, IMG_5249.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), thế cây đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(5.0, 12.0, 0.1) var tree_height: float = 8.20:
	set(v):
		tree_height = clampf(v, 5.0, 12.0)
		_queue()

@export_range(1.10, 3.20, 0.05) var canopy_radius: float = 1.85:
	set(v):
		canopy_radius = clampf(v, 1.10, 3.20)
		_queue()

@export_range(0.08, 0.28, 0.005) var trunk_radius: float = 0.130:
	set(v):
		trunk_radius = clampf(v, 0.08, 0.28)
		_queue()

@export_range(0.30, 0.48, 0.01) var clear_bole_ratio: float = 0.39:
	set(v):
		clear_bole_ratio = clampf(v, 0.30, 0.48)
		_queue()

@export var seed_val: int = 5386:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 3.45, 0.45)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _trunk_point_at(t_h: float, height: float) -> Vector3:
	# Đoạn gốc 0..0.44m giữ thẳng đứng tuyệt đối để nắp đáy phẳng chính xác tại y = 0.000
	var y_val: float = height * t_h
	if y_val <= 0.44:
		return Vector3(0.0, y_val, 0.0)
	var k: float = clampf((y_val - 0.44) / maxf(0.1, height - 0.44), 0.0, 1.0)
	# Thân đơn mảnh hơi uốn nhẹ chữ S thanh thoát tự nhiên như hàng cây Tràm/Keo dọc rào (IMG_5386/5387)
	var sway_x: float = sin(k * PI * 1.25) * 0.105 - sin(k * PI * 2.10) * 0.028
	var sway_z: float = sin(k * PI * 0.92 + 0.18) * 0.068 - 0.012 * k
	return Vector3(sway_x, y_val, sway_z)


func _add_root_collar_spur(
	b: Variant,
	mat_key: String,
	start_xz: Vector2,
	base_ang: float,
	r_len: float,
	start_half_w: float,
	end_half_w: float,
	flare_h: float,
	bend: float,
	segs: int,
	lo: Color,
	hi: Color
) -> void:
	# Cổ rễ bám đất tiết diện vòm 5 điểm kín đáy phẳng y = 0.0 (Vector3.DOWN), không hở gầm
	var prev_ring: Array[Vector3] = []
	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * sin(t * PI * 0.85)
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)
		var dist: float = r_len * pow(t, 0.92)
		var half_w: float = lerpf(start_half_w, end_half_w, pow(t, 0.78))
		var crest_y: float = maxf(0.007, flare_h * pow(1.0 - t, 1.75) + (1.0 - t) * 0.018)
		var sh_y: float = crest_y * 0.64
		var sh_w: float = half_w * 0.72

		var cx: float = start_xz.x + dir2.x * dist
		var cz: float = start_xz.y + dir2.y * dist
		var cur_ring: Array[Vector3] = [
			Vector3(cx - perp2.x * half_w, 0.0, cz - perp2.y * half_w),
			Vector3(cx - perp2.x * sh_w, sh_y, cz - perp2.y * sh_w),
			Vector3(cx, crest_y, cz),
			Vector3(cx + perp2.x * sh_w, sh_y, cz + perp2.y * sh_w),
			Vector3(cx + perp2.x * half_w, 0.0, cz + perp2.y * half_w),
		]

		if s > 0:
			var c_mid: Color = lo.lerp(hi, 0.28 + 0.42 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.48 + 0.38 * (1.0 - t))
			var col_a: Array[Color] = [lo, c_mid, c_top, c_mid]
			var col_b: Array[Color] = [c_mid, c_top, c_mid, lo]
			var ref_dirs: Array[Vector3] = [
				Vector3(-perp2.x * 0.92, 0.38, -perp2.y * 0.92).normalized(),
				Vector3(-perp2.x * 0.48, 0.88, -perp2.y * 0.48).normalized(),
				Vector3(perp2.x * 0.48, 0.88, perp2.y * 0.48).normalized(),
				Vector3(perp2.x * 0.92, 0.38, perp2.y * 0.92).normalized(),
			]
			for k: int in range(4):
				var p00: Vector3 = prev_ring[k]
				var p01: Vector3 = prev_ring[k + 1]
				var p10: Vector3 = cur_ring[k]
				var p11: Vector3 = cur_ring[k + 1]
				var fn: Vector3 = (p10 - p00).cross(p01 - p00)
				var nrm: Vector3 = fn.normalized() if fn.length_squared() > 1e-8 else ref_dirs[k]
				if nrm.dot(ref_dirs[k]) < 0.0:
					nrm = -nrm
				b.quad(mat_key, p00, p10, p11, p01, nrm, col_a[k], col_b[k])

			# Hàn kín mặt đáy tiếp đất tại y = 0.0
			b.quad(mat_key, prev_ring[0], prev_ring[4], cur_ring[4], cur_ring[0], Vector3.DOWN, lo, lo)

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.32, dir2.y).normalized()
				var tip_c := Vector3(cx, crest_y * 0.28, cz)
				for k: int in range(4):
					b.tri(mat_key, [tip_c, cur_ring[k], cur_ring[k + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_mid])
				b.tri(mat_key, [tip_c, cur_ring[4], cur_ring[0]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, lo])

		prev_ring = cur_ring


func _add_drooping_acacia_spray(
	b: Variant,
	foliage_key: String,
	anchor: Vector3,
	out_dir: Vector3,
	lobe_rx: float,
	lobe_ry: float,
	cluster_n: int,
	card_size: float,
	rng: RandomNumberGenerator
) -> void:
	# Chùm lá thuôn rủ mềm đặc trưng của Tràm / Keo: cụm trên đầy đặn + đuôi rủ nhẹ ra phía ngoài
	var main_r := Vector3(lobe_rx, lobe_ry, lobe_rx)
	FloraPalette.add_foliage_cloud(b, foliage_key, anchor, main_r, cluster_n, card_size, rng, 0.44)

	var droop_n: int = maxi(4, int(roundf(float(cluster_n) * 0.45)))
	var droop_c: Vector3 = anchor + out_dir * (lobe_rx * 0.34) - Vector3(0.0, lobe_ry * 0.54, 0.0)
	var droop_r := Vector3(lobe_rx * 0.68, lobe_ry * 0.82, lobe_rx * 0.68)
	FloraPalette.add_foliage_cloud(b, foliage_key, droop_c, droop_r, droop_n, card_size * 0.84, rng, 0.48)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["acacia_willow"])

	# Tinh chỉnh cục bộ vỏ cây Tràm / Keo đúng 4-tone SPEC_ITEMS (#282427 .. #827974)
	var bark_mat: ShaderMaterial = b.mats["bark_rough_grey"]
	bark_mat.set_shader_parameter("c0", Color.html("#282427"))
	bark_mat.set_shader_parameter("c1", Color.html("#413b3d"))
	bark_mat.set_shader_parameter("c2", Color.html("#5b5352"))
	bark_mat.set_shader_parameter("c3", Color.html("#6b625d"))
	bark_mat.set_shader_parameter("rough", 0.94)
	bark_mat.set_shader_parameter("spec", 0.06)
	bark_mat.set_shader_parameter("bump", 1.04)
	bark_mat.set_shader_parameter("moss", 0.09)

	# Tinh chỉnh cục bộ tán lá acacia_willow xanh dịu tự nhiên, không cháy bạc góc lưng (-Z)
	var leaf_mat: ShaderMaterial = b.mats["acacia_willow"]
	leaf_mat.set_shader_parameter("tint", Color(0.68, 0.78, 0.66))
	leaf_mat.set_shader_parameter("rough", 0.88)
	leaf_mat.set_shader_parameter("spec", 0.08)
	leaf_mat.set_shader_parameter("translucent", Color(0.14, 0.24, 0.09))

	var lo_bark := Color(0.74, 0.71, 0.73)
	var hi_bark := Color(0.90, 0.88, 0.85)
	var h: float = tree_height
	var cr: float = canopy_radius
	var tr: float = trunk_radius
	var bole_t: float = clampf(clear_bole_ratio, 0.30, 0.48)

	# 1. Cổ rễ bám đất gọn (5 múi rễ nổi thấp bo tròn ôm gốc sát đất như IMG_5386/5387, kín đáy y = 0.0)
	var root_count: int = 5
	var root_spread: float = clampf(tr * 2.15, 0.24, 0.36)
	var root_h: float = clampf(h * 0.036, 0.24, 0.34)
	for i: int in range(root_count):
		var r_ang: float = TAU * float(i) / float(root_count) + 0.42 + rng.randf_range(-0.20, 0.20)
		var r_dir := Vector2(cos(r_ang), sin(r_ang))
		var r_len: float = root_spread * rng.randf_range(0.84, 1.16)
		var r_hi: float = root_h * rng.randf_range(0.82, 1.15)
		var r_bend: float = rng.randf_range(-0.26, 0.26)
		_add_root_collar_spur(
			b,
			"bark_rough_grey",
			r_dir * (tr * 0.36),
			r_ang,
			r_len + tr * 0.60,
			tr * 0.62,
			0.015,
			r_hi,
			r_bend,
			5,
			lo_bark,
			hi_bark
		)

	# 2. Thân đơn mảnh cao vút hơi uốn nhẹ từ y = 0.0 lên tận trục ngọn y = 0.83 * h (~6.81m)
	# Thoát thân sạch sẽ hoàn toàn đến y = 3.20m (clear_bole_ratio * h) không có cành thấp!
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.16, 0.0),
		Vector3(0.0, 0.44, 0.0),
		_trunk_point_at(0.14, h),
		_trunk_point_at(0.26, h),
		_trunk_point_at(bole_t, h),
		_trunk_point_at(0.50, h),
		_trunk_point_at(0.61, h),
		_trunk_point_at(0.72, h),
		_trunk_point_at(0.83, h),
	]
	var trunk_rads: Array = [
		tr * 1.44,
		tr * 1.20,
		tr * 1.04,
		tr * 0.96,
		tr * 0.89,
		tr * 0.81,
		tr * 0.66,
		tr * 0.49,
		tr * 0.32,
		tr * 0.17,
	]
	FloraPalette.add_branch_chain(b, "bark_rough_grey", trunk_pts, trunk_rads, 10, lo_bark, hi_bark, true, true)

	# Hai mắt cành tỉa cũ rất nhỏ trên thân dưới (y ~ 2.35m và 2.85m) tăng độ thật của cây ven hàng rào
	var stub_ts: Array[float] = [0.285, 0.348]
	var stub_angs: Array[float] = [0.55, 3.65]
	for s_i: int in range(stub_ts.size()):
		var sb_p: Vector3 = _trunk_point_at(stub_ts[s_i], h)
		var sb_dir := Vector3(cos(stub_angs[s_i]), 0.45, sin(stub_angs[s_i])).normalized()
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[sb_p, sb_p + sb_dir * (tr * 0.92)],
			[tr * 0.24, tr * 0.13],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

	# 3. Tầng 1 — 5 nhánh chính dưới mảnh dựng đứng (xuất phát so le từ y = 3.20..3.68m)
	# Góc vươn dốc đứng đặc trưng Tràm/Keo, ngọn nhánh uốn cong nhẹ mang chùm lá thuôn rủ mềm
	var t1_angles: Array[float] = [0.36, 1.62, 2.88, 4.14, 5.38]
	var t1_starts: Array[float] = [bole_t, bole_t + 0.022, bole_t + 0.010, bole_t + 0.036, bole_t + 0.048]
	for i: int in range(t1_angles.size()):
		var ang: float = t1_angles[i] + rng.randf_range(-0.08, 0.08)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var p_base: Vector3 = _trunk_point_at(t1_starts[i], h)
		var reach: float = cr * rng.randf_range(0.52, 0.62)
		var end_y: float = h * rng.randf_range(0.560, 0.625)
		var dy: float = end_y - p_base.y
		var p_k1: Vector3 = p_base + dir_xz * (reach * 0.32) + Vector3(0.0, dy * 0.46, 0.0)
		var p_k2: Vector3 = p_base + dir_xz * (reach * 0.70) + Vector3(0.0, dy * 0.84, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.05, 0.0), p_k1, p_k2, p_tip],
			[tr * 0.40, tr * 0.28, tr * 0.17, tr * 0.09],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ mảnh uốn vòm rủ nhẹ ra ngoài đỡ váy lá thuôn rủ dọc biên tán
		var sub_sign: float = 1.0 if (i % 2 == 0) else -1.0
		var sub_ang: float = ang + sub_sign * 0.44
		var sub_dir := Vector3(cos(sub_ang), 0.0, sin(sub_ang))
		var p_sub_arc: Vector3 = p_k1 + sub_dir * (reach * 0.30) + Vector3(0.0, dy * 0.22, 0.0)
		var p_sub_tip: Vector3 = p_k1 + sub_dir * (reach * 0.56) + Vector3(0.0, dy * 0.04, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_k1, p_sub_arc, p_sub_tip],
			[tr * 0.20, tr * 0.12, tr * 0.065],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ mảnh hướng lên phía trong tạo lớp tán cao liền mạch
		var up_ang: float = ang - sub_sign * 0.34
		var up_dir := Vector3(cos(up_ang), 0.0, sin(up_ang))
		var p_up_tip: Vector3 = p_k2 + up_dir * (reach * 0.26) + Vector3(0.0, dy * 0.30, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_k2, p_up_tip],
			[tr * 0.14, tr * 0.06],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Chùm lá thuôn rủ mềm trên đầu nhánh chính và nhánh rủ ngoài
		_add_drooping_acacia_spray(
			b,
			"acacia_willow",
			p_tip + Vector3(0.0, 0.06, 0.0),
			dir_xz,
			cr * 0.255,
			h * 0.088,
			12,
			0.92,
			rng
		)
		_add_drooping_acacia_spray(
			b,
			"acacia_willow",
			p_sub_tip + Vector3(0.0, -0.04, 0.0),
			sub_dir,
			cr * 0.215,
			h * 0.076,
			9,
			0.82,
			rng
		)

	# 4. Tầng 2 — 5 nhánh giữa dựng đứng xen kẽ (xuất phát y = 4.18..4.68m -> vươn lên y = 5.60..6.22m)
	var t2_angles: Array[float] = [0.98, 2.24, 3.50, 4.76, 6.02]
	for i: int in range(t2_angles.size()):
		var ang: float = t2_angles[i] + rng.randf_range(-0.08, 0.08)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var start_t: float = 0.510 + float(i % 3) * 0.028
		var p_base: Vector3 = _trunk_point_at(start_t, h)
		var reach: float = cr * rng.randf_range(0.45, 0.53)
		var end_y: float = h * rng.randf_range(0.680, 0.745)
		var dy: float = end_y - p_base.y
		var p_mid: Vector3 = p_base + dir_xz * (reach * 0.44) + Vector3(0.0, dy * 0.56, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.04, 0.0), p_mid, p_tip],
			[tr * 0.30, tr * 0.19, tr * 0.085],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ mảnh chẻ ngang rủ nhẹ ngoài sườn giữa
		var s_ang: float = ang + (0.40 if i % 2 == 0 else -0.40)
		var s_dir := Vector3(cos(s_ang), 0.0, sin(s_ang))
		var p_s_tip: Vector3 = p_mid + s_dir * (reach * 0.46) + Vector3(0.0, dy * 0.14, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_mid, p_s_tip],
			[tr * 0.15, tr * 0.06],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		_add_drooping_acacia_spray(
			b,
			"acacia_willow",
			p_tip + Vector3(0.0, 0.05, 0.0),
			dir_xz,
			cr * 0.245,
			h * 0.086,
			12,
			0.90,
			rng
		)
		FloraPalette.add_foliage_cloud(
			b,
			"acacia_willow",
			p_s_tip - Vector3(0.0, 0.08, 0.0),
			Vector3(cr * 0.195, h * 0.068, cr * 0.195),
			8,
			0.78,
			rng,
			0.46
		)

	# Lõi tán trục trung tâm mảnh cao giúp thân tán dày tròn 360° nhưng vẫn thoáng khe sáng tự nhiên
	var core_low_c: Vector3 = _trunk_point_at(0.57, h)
	FloraPalette.add_foliage_cloud(
		b,
		"acacia_willow",
		core_low_c,
		Vector3(cr * 0.30, h * 0.115, cr * 0.30),
		10,
		0.86,
		rng,
		0.38
	)
	var core_hi_c: Vector3 = _trunk_point_at(0.73, h)
	FloraPalette.add_foliage_cloud(
		b,
		"acacia_willow",
		core_hi_c,
		Vector3(cr * 0.26, h * 0.105, cr * 0.26),
		9,
		0.82,
		rng,
		0.40
	)

	# 5. Tầng 3 — 5 nhánh vai trên dựng đứng mảnh (xuất phát y = 5.30..5.95m -> vươn lên y = 6.75..7.35m)
	var t3_angles: Array[float] = [0.46, 1.72, 2.98, 4.24, 5.50]
	for i: int in range(t3_angles.size()):
		var ang: float = t3_angles[i] + rng.randf_range(-0.09, 0.09)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var start_t: float = 0.650 + float(i % 3) * 0.032
		var p_base: Vector3 = _trunk_point_at(start_t, h)
		var reach: float = cr * rng.randf_range(0.35, 0.42)
		var end_y: float = h * rng.randf_range(0.815, 0.870)
		var dy: float = end_y - p_base.y
		var p_mid: Vector3 = p_base + dir_xz * (reach * 0.42) + Vector3(0.0, dy * 0.58, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.04, 0.0), p_mid, p_tip],
			[tr * 0.21, tr * 0.13, tr * 0.055],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		_add_drooping_acacia_spray(
			b,
			"acacia_willow",
			p_tip + Vector3(0.0, 0.04, 0.0),
			dir_xz,
			cr * 0.215,
			h * 0.075,
			10,
			0.82,
			rng
		)

	# 6. Tầng 4 — Ngọn vút thanh thoát nhiều chỏm mảnh đúng dáng hàng Tràm/Keo (IMG_5249), chốt cao chuẩn ~8.20m
	var apex_base: Vector3 = _trunk_point_at(0.81, h)
	var apex_mid: Vector3 = apex_base + Vector3(-0.02, h * 0.062, 0.02)
	var apex_tip: Vector3 = apex_base + Vector3(0.01, h * 0.118, -0.01)
	FloraPalette.add_branch_chain(
		b,
		"bark_rough_grey",
		[apex_base - Vector3(0.0, 0.06, 0.0), apex_mid, apex_tip],
		[tr * 0.17, tr * 0.10, tr * 0.045],
		5,
		lo_bark,
		hi_bark,
		false,
		true
	)

	# 3 nhánh ngọn mảnh vút cao ôm sát trục đỉnh
	var crown_angles: Array[float] = [0.78, 2.88, 4.96]
	var crown_ys: Array[float] = [0.905, 0.888, 0.898]
	var crown_rs: Array[float] = [0.16, 0.19, 0.17]
	for k: int in range(crown_angles.size()):
		var ang_c: float = crown_angles[k] + rng.randf_range(-0.10, 0.10)
		var dir_c := Vector3(cos(ang_c), 0.0, sin(ang_c))
		var c_pos := Vector3(apex_mid.x + dir_c.x * cr * crown_rs[k], h * crown_ys[k], apex_mid.z + dir_c.z * cr * crown_rs[k])
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[apex_mid, c_pos - Vector3(0.0, 0.10, 0.0)],
			[tr * 0.09, tr * 0.04],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)
		FloraPalette.add_foliage_cloud(
			b,
			"acacia_willow",
			c_pos,
			Vector3(cr * 0.175, h * 0.064, cr * 0.175),
			10,
			0.76,
			rng,
			0.44
		)

	# Chỏm ngọn cao nhất thuôn mềm tại ~8.20m
	var peak_c := Vector3(apex_tip.x, h * 0.914, apex_tip.z)
	FloraPalette.add_foliage_cloud(
		b,
		"acacia_willow",
		peak_c,
		Vector3(cr * 0.135, h * 0.054, cr * 0.135),
		9,
		0.66,
		rng,
		0.45
	)

	root.add_child(b.commit("CayTramKeoHangRaoMesh", true))
