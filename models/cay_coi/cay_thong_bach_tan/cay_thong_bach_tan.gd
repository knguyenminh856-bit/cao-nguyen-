@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Thông / Tùng Bách Tán Tháp Cao Đầu Hồi (Araucaria heterophylla).
## TĨNH 100% (0 hoạt ảnh, 0 wind sway, 0 _process), chuẩn 1 u = 1 m = 32 texels, Nearest.
## Tham chiếu thực địa: IMG_5334.jpg, IMG_5335.jpg, IMG_5390.jpg, IMG_5391.jpg, IMG_5259.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (AABB.position.y == 0.000), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(4.8, 12.0, 0.1) var tree_height: float = 8.4:
	set(v):
		tree_height = clampf(v, 4.8, 12.0)
		_queue()

@export_range(1.1, 3.4, 0.05) var canopy_radius: float = 2.1:
	set(v):
		canopy_radius = clampf(v, 1.1, 3.4)
		_queue()

@export_range(0.08, 0.28, 0.01) var trunk_radius: float = 0.14:
	set(v):
		trunk_radius = clampf(v, 0.08, 0.28)
		_queue()

@export var seed_val: int = 5335:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius + 0.55, canopy_radius * 0.43)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _add_tapered_needle_quad(
	b: Variant,
	pos: Vector3,
	ax_r: Vector3,
	ax_u: Vector3,
	half_w_lo: float,
	half_w_hi: float,
	half_h_lo: float,
	half_h_hi: float,
	out_n: Vector3,
	c_lo: Color,
	c_hi: Color,
	cell: int,
	flip_u: bool
) -> void:
	var u0: float = float(cell) / 8.0
	var u1: float = float(cell + 1) / 8.0
	var ua: float = u1 if flip_u else u0
	var ub: float = u0 if flip_u else u1

	var p0: Vector3 = pos - ax_r * half_w_lo - ax_u * half_h_lo
	var p1: Vector3 = pos + ax_r * half_w_lo - ax_u * half_h_lo
	var p2: Vector3 = pos + ax_r * half_w_hi + ax_u * half_h_hi
	var p3: Vector3 = pos - ax_r * half_w_hi + ax_u * half_h_hi

	var n_lo: Vector3 = out_n.normalized()
	var n_hi: Vector3 = (out_n + Vector3.UP * 0.34).normalized()
	b.tri(
		"araucaria_tier",
		[p0, p1, p2],
		[n_lo, n_lo, n_hi],
		[Vector2(ua, 1.0), Vector2(ub, 1.0), Vector2(ub, 0.0)],
		[c_lo, c_lo, c_hi]
	)
	b.tri(
		"araucaria_tier",
		[p0, p2, p3],
		[n_lo, n_hi, n_hi],
		[Vector2(ua, 1.0), Vector2(ub, 0.0), Vector2(ua, 0.0)],
		[c_lo, c_hi, c_hi]
	)


func _add_connected_sub_whorl(
	b: Variant,
	center: Vector3,
	sub_radius: float,
	branch_count: int,
	upsweep_h: float,
	branch_r: float,
	pad_size: float,
	tier_t: float,
	yaw_offset: float,
	rng: RandomNumberGenerator
) -> void:
	# Vòng cành thứ cấp mảnh nối liền trực tiếp vào lõi thân với chóp tán vút thon cong lên,
	# tạo độ dày 360° cân đối cả trục X/Z, giữ nhịp tầng ngang đặc trưng & xóa đầu cành vuông thô.
	var key_dir := Vector3(-0.36, 0.85, -0.38).normalized()
	var lo_wood := Color(0.62, 0.58, 0.62)
	var hi_wood := Color(0.88, 0.84, 0.82)

	for s_i: int in range(branch_count):
		var yaw: float = yaw_offset + TAU * float(s_i) / float(branch_count) + rng.randf_range(-0.08, 0.08)
		var dir_xz := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
		var side_xz := Vector3(cos(yaw), 0.0, -sin(yaw)).normalized()
		var b_len: float = sub_radius * rng.randf_range(0.94, 1.04)

		# Cành gỗ mảnh uốn võng nhẹ giữa thân rồi vút cong lên ở chóp giống IMG_5335
		var p_q1: Vector3 = center + dir_xz * (b_len * 0.38) + Vector3(0.0, -upsweep_h * 0.08, 0.0)
		var p_q2: Vector3 = center + dir_xz * (b_len * 0.72) + Vector3(0.0, upsweep_h * 0.34, 0.0)
		var p_tip: Vector3 = center + dir_xz * b_len + Vector3(0.0, upsweep_h, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_pine_brown",
			[center, p_q1, p_q2, p_tip],
			[branch_r, branch_r * 0.72, branch_r * 0.45, maxf(0.006, branch_r * 0.22)],
			5,
			lo_wood,
			hi_wood,
			false,
			true
		)

		var steps: int = maxi(2, int(roundf(b_len / maxf(0.24, pad_size * 0.54))))
		for st: int in range(steps):
			var ft: float = (float(st) + 0.42) / float(steps)
			var y_c: float = upsweep_h * (pow(ft, 1.55) - 0.08 * sin(ft * PI)) + 0.03
			var pos: Vector3 = center + dir_xz * (b_len * ft) + Vector3(0.0, y_c, 0.0)
			var local_s: float = pad_size * lerpf(0.96, 0.62, ft)
			var out_n: Vector3 = (dir_xz * 0.48 + Vector3.UP * 0.88).normalized()
			var kd: float = out_n.dot(key_dir)
			var light_mul: float = 0.98 if kd > 0.28 else (0.86 if kd > -0.20 else 0.72)
			var ao_base: float = clampf((0.58 + 0.24 * ft + 0.16 * tier_t) * light_mul, 0.44, 0.96)
			var c_lo := Color(ao_base * 0.72, ao_base * 0.76, ao_base * 0.80)
			var c_hi := Color(ao_base * 0.96, ao_base * 0.98, ao_base * 0.94)

			# Phiến 1: cánh ngang hơi nghiêng 32° thon dần ra ngoài, khóa kín góc nhìn trên/dưới
			var ax_u1: Vector3 = (dir_xz * 0.80 + Vector3.UP * 0.60).normalized()
			var tip_taper: float = 0.56 if st == steps - 1 else 0.84
			_add_tapered_needle_quad(
				b,
				pos,
				side_xz,
				ax_u1,
				local_s * 0.50,
				local_s * 0.50 * tip_taper,
				local_s * 0.30,
				local_s * 0.48,
				out_n,
				c_lo,
				c_hi,
				rng.randi_range(0, 7),
				rng.randf() < 0.5
			)
			# Phiến 2: phiến đứng chạy dọc cành làm dày sườn tán khi xoay 360°
			var ax_u2: Vector3 = (Vector3.UP * 0.92 + side_xz * 0.22).normalized()
			var ax_r2: Vector3 = (dir_xz - ax_u2 * dir_xz.dot(ax_u2)).normalized()
			_add_tapered_needle_quad(
				b,
				pos,
				ax_r2,
				ax_u2,
				local_s * 0.44,
				local_s * 0.34,
				local_s * 0.24,
				local_s * 0.44,
				out_n,
				c_lo,
				c_hi,
				rng.randi_range(0, 7),
				rng.randf() < 0.5
			)

		# Chồi ngọn đầu cành vút thon cong chếch lên 48° xóa nét vuông thô ở viền bóng tán (IMG_5335)
		var tip_dir: Vector3 = (dir_xz * 0.66 + Vector3.UP * 0.75).normalized()
		var tip_n: Vector3 = (dir_xz * 0.45 + Vector3.UP * 0.89).normalized()
		var tip_s: float = pad_size * 0.54
		var tip_pos: Vector3 = p_tip + tip_dir * (tip_s * 0.22)
		var kd_t: float = tip_n.dot(key_dir)
		var l_tip: float = 1.00 if kd_t > 0.25 else (0.88 if kd_t > -0.20 else 0.74)
		var c_t_lo := Color(0.70 * l_tip, 0.74 * l_tip, 0.76 * l_tip)
		var c_t_hi := Color(0.96 * l_tip, 0.98 * l_tip, 0.93 * l_tip)
		_add_tapered_needle_quad(
			b,
			tip_pos,
			side_xz,
			tip_dir,
			tip_s * 0.36,
			tip_s * 0.14,
			tip_s * 0.22,
			tip_s * 0.56,
			tip_n,
			c_t_lo,
			c_t_hi,
			rng.randi_range(0, 7),
			rng.randf() < 0.5
		)
		var side_up: Vector3 = side_xz.cross(tip_dir).normalized()
		_add_tapered_needle_quad(
			b,
			tip_pos,
			side_up,
			tip_dir,
			tip_s * 0.30,
			tip_s * 0.12,
			tip_s * 0.20,
			tip_s * 0.54,
			tip_n,
			c_t_lo,
			c_t_hi,
			rng.randi_range(0, 7),
			rng.randf() < 0.5
		)


func _add_crown_spire_finish(
	b: Variant,
	spire_start_y: float,
	apex_y: float,
	start_r: float,
	rng: RandomNumberGenerator
) -> void:
	# Chóp ngọn tháp nhọn vuốt thanh thoát ở 0.95m trên cùng (IMG_5334, IMG_5335):
	# 3 vòng chổi mầm thon dần + búp đỉnh add_conifer_apex thon nhọn chạm chính xác y = tree_height.
	var collar_tiers: int = 3
	for k: int in range(collar_tiers):
		var kf: float = float(k) / float(collar_tiers)
		var cy: float = lerpf(spire_start_y, apex_y - 0.34, kf)
		var cr: float = lerpf(start_r, 0.085, kf)
		var blades: int = 5 if k < 2 else 4
		var yaw0: float = float(k) * 0.78 + 0.18
		for j: int in range(blades):
			var yaw: float = yaw0 + TAU * float(j) / float(blades)
			var dir_xz := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
			var side_xz := Vector3(cos(yaw), 0.0, -sin(yaw)).normalized()
			var pos := Vector3(dir_xz.x * cr * 0.50, cy + 0.05, dir_xz.z * cr * 0.50)
			var ax_u: Vector3 = (Vector3.UP * 0.88 + dir_xz * 0.47).normalized()
			var out_n: Vector3 = (dir_xz * 0.50 + Vector3.UP * 0.86).normalized()
			var cw: float = lerpf(0.17, 0.09, kf)
			var ch: float = lerpf(0.22, 0.15, kf)
			_add_tapered_needle_quad(
				b,
				pos,
				side_xz,
				ax_u,
				cw,
				cw * 0.36,
				ch * 0.34,
				ch * 0.86,
				out_n,
				Color(0.68, 0.72, 0.74),
				Color(0.95, 0.97, 0.92),
				rng.randi_range(0, 7),
				rng.randf() < 0.5
			)

	# Búp đỉnh FloraPalette vuốt thon nhọn chạm chính xác y = apex_y (8.40m)
	var apex_h: float = clampf(tree_height * 0.060, 0.34, 0.54)
	var apex_base := Vector3(0.0, apex_y - apex_h, 0.0)
	var apex_r: float = clampf(start_r * 0.56, 0.12, 0.17)
	FloraPalette.add_conifer_apex(b, "araucaria_tier", apex_base, apex_h, apex_r, rng)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["araucaria_tier"])

	# Nâng nhẹ lo_bark để vân vỏ nâu đen sần bark_pine_brown đọc rõ nét trên đoạn thân trần (không bị bết đen)
	var lo_bark := Color(0.70, 0.66, 0.70)
	var hi_bark := Color(1.00, 0.96, 0.94)
	var h_scale: float = tree_height / 8.4

	# 1. Cổ gốc loe tròn mịn bám đất (y = 0.0 .. 0.42m, kín đáy cap_bottom = true)
	var collar_prof: Array = [
		Vector2(trunk_radius * 1.30, 0.0),
		Vector2(trunk_radius * 1.18, 0.10 * h_scale),
		Vector2(trunk_radius * 1.07, 0.24 * h_scale),
		Vector2(trunk_radius * 1.00, 0.42 * h_scale),
	]
	FloraPalette.add_revolved_profile(
		b,
		"bark_pine_brown",
		Vector3.ZERO,
		collar_prof,
		12,
		true,
		false,
		lo_bark,
		lo_bark.lerp(hi_bark, 0.28)
	)

	# 2. Thân trụ đơn thẳng tắp như cột buồm từ y = 0.0 xuyên tâm lên sát đỉnh ngọn
	# Có 2 ngấn vòng sẹo cành cũ rất nhẹ ở đoạn thân trần (y = 0.56m, 0.98m) đúng thân Araucaria thực tế
	var trunk_top_y: float = tree_height * 0.968
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.40 * h_scale, 0.0),
		Vector3(0.002, 0.56 * h_scale, 0.001),
		Vector3(0.003, 0.76 * h_scale, 0.002),
		Vector3(0.004, 0.98 * h_scale, 0.003),
		Vector3(0.005, 1.40 * h_scale, 0.004),
		Vector3(0.008, tree_height * 0.36, 0.006),
		Vector3(0.008, tree_height * 0.58, 0.004),
		Vector3(0.004, tree_height * 0.78, 0.002),
		Vector3(0.0, trunk_top_y, 0.0),
	]
	var trunk_rads: Array = [
		trunk_radius * 1.02,
		trunk_radius * 1.00,
		trunk_radius * 1.045,
		trunk_radius * 0.985,
		trunk_radius * 1.03,
		trunk_radius * 0.95,
		trunk_radius * 0.76,
		trunk_radius * 0.54,
		trunk_radius * 0.30,
		maxf(0.012, trunk_radius * 0.10),
	]
	FloraPalette.add_branch_chain(
		b,
		"bark_pine_brown",
		trunk_pts,
		trunk_rads,
		12,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# 3. 12 tầng cành mọc vòng đối xứng chính (add_conifer_whorl) từ y = 1.40m lên y = 7.66m
	# Tỉ lệ tán đáy chuẩn canopy_radius = 2.10m (đường kính ~4.20m đều cả X/Z), thuôn về 0.18m ở ngọn.
	var tier_count: int = 12
	var base_whorl_y: float = tree_height * (1.40 / 8.4)
	var top_whorl_y: float = tree_height * 0.912
	var max_wood_r: float = maxf(0.38, canopy_radius * 0.97)
	var top_wood_r: float = maxf(0.15, canopy_radius * (0.18 / 2.10))

	var tier_ys: Array[float] = []
	var tier_rs: Array[float] = []
	tier_ys.resize(tier_count)
	tier_rs.resize(tier_count)

	for i: int in range(tier_count):
		var t: float = float(i) / float(tier_count - 1)
		var y_t: float = pow(t, 0.93)
		var tier_y: float = lerpf(base_whorl_y, top_whorl_y, y_t)
		var tier_r: float = lerpf(max_wood_r, top_wood_r, pow(t, 0.92))
		if i == 0:
			tier_r *= 0.98
		tier_ys[i] = tier_y
		tier_rs[i] = tier_r

		var branch_n: int = 6 if i < 9 else 5
		var upsweep_h: float = (lerpf(0.34, 0.26, t) + 0.10 * sin(t * PI)) * h_scale
		var branch_r: float = lerpf(trunk_radius * 0.28, trunk_radius * 0.10, t)
		var pad_sz: float = lerpf(0.68, 0.30, pow(t, 0.82)) * clampf(canopy_radius / 2.1, 0.75, 1.35)

		var sway_x: float = 0.008 * sin(t * PI)
		var sway_z: float = 0.006 * sin(t * PI)
		var center := Vector3(sway_x, tier_y, sway_z)

		FloraPalette.add_conifer_whorl(
			b,
			"bark_pine_brown",
			"araucaria_tier",
			center,
			tier_r,
			branch_n,
			upsweep_h,
			branch_r,
			pad_sz,
			rng
		)

	# 4. Hệ cành thứ cấp xen tầng (nối liền trục thân) có chồi ngọn vút cong lên:
	# Tầng xen đáy khóa chuẩn góc yaw=0 (+Z/-Z) để AABB X và Z tròn đều ~4.10–4.25m & mặt chính +Z đẹp cân đối!
	for i: int in range(tier_count - 1):
		var t_mid: float = (float(i) + 0.5) / float(tier_count - 1)
		var mid_y: float = (tier_ys[i] + tier_ys[i + 1]) * 0.5
		var fill_ratio: float = lerpf(0.86 if i == 0 else 0.70, 0.88, smoothstep(0.30, 0.95, t_mid))
		var sub_r: float = ((tier_rs[i] + tier_rs[i + 1]) * 0.5) * fill_ratio
		var sub_n: int = 6 if i < 3 else (5 if i < 7 else 4)
		var sub_up: float = lerpf(0.26, 0.28, t_mid) * h_scale
		var sub_br: float = lerpf(trunk_radius * 0.16, trunk_radius * 0.075, t_mid)
		var sub_pad: float = lerpf(0.56, 0.28, pow(t_mid, 0.82)) * clampf(canopy_radius / 2.1, 0.75, 1.35)
		var sway_x: float = 0.008 * sin(t_mid * PI)
		var sway_z: float = 0.006 * sin(t_mid * PI)
		var yaw_off: float = 0.0 if i == 0 else (float(i) * 0.61 + 0.32)

		_add_connected_sub_whorl(
			b,
			Vector3(sway_x, mid_y, sway_z),
			sub_r,
			sub_n,
			sub_up,
			sub_br,
			sub_pad,
			t_mid,
			yaw_off,
			rng
		)

	# 5. Chóp ngọn tháp nhọn vuốt thanh thoát đạt chính xác tree_height (8.40m)
	_add_crown_spire_finish(b, top_whorl_y + 0.10 * h_scale, tree_height, top_wood_r * 1.12, rng)

	root.add_child(b.commit("CayThongBachTanMesh", true))
