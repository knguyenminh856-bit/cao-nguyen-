@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Trắc Bách Diệp Cắt Tỉa Hình Chóp Búp (Platycladus orientalis).
## TĨNH 100% (0 hoạt ảnh, 0 _process, 0 wind sway), chuẩn 1 u = 1 m = 32 texels, Nearest.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0, nắp đáy kín), mặt đẹp nhất hướng +Z.
## Tham chiếu thực địa: IMG_5394.jpg, IMG_5395.jpg, IMG_5390.jpg, IMG_5391.jpg, IMG_5396.jpg.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.30, 3.20, 0.05) var tree_height: float = 2.10:
	set(v):
		tree_height = clampf(v, 1.30, 3.20)
		_queue()

@export_range(0.50, 1.35, 0.02) var canopy_radius: float = 0.88:
	set(v):
		canopy_radius = clampf(v, 0.50, 1.35)
		_queue()

@export_range(0.035, 0.120, 0.005) var trunk_radius: float = 0.065:
	set(v):
		trunk_radius = clampf(v, 0.035, 0.120)
		_queue()

@export var seed_val: int = 5394:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 2.5, canopy_radius * 0.6534)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


## Biên dạng bán kính chuẩn dáng chóp búp sen (lotus-bud cone) của Trắc Bách Diệp cắt tỉa:
## t = 0.0 tại mép dưới tán (y ~ 0.25m) -> phình bầu nhất ở t ~ 0.32 (y ~ 0.85m) -> thuôn lồi nhọn búp ở t = 1.0 (y = 2.10m).
func _bud_profile_radius(t: float) -> float:
	var tc: float = clampf(t, 0.0, 1.0)
	if tc < 0.28:
		var u: float = tc / 0.28
		return lerpf(0.48, 1.00, sin(u * PI * 0.5))
	var v: float = (tc - 0.28) / 0.72
	return pow(maxf(0.0, 1.0 - pow(v, 1.28)), 0.84)


## Thêm 1 cụm phiến lá vảy phẳng thẳng đứng đặc trưng họ Trắc Bách Diệp (2 tấm đứng đan chéo + 1 tấm nghiêng khoá góc trên/dưới).
func _add_thuja_fan_cluster(
	b: Variant,
	pos: Vector3,
	out_n: Vector3,
	card_w: float,
	card_h: float,
	rng: RandomNumberGenerator,
	ao_mul: float,
	min_leaf_y: float,
	max_leaf_y: float,
	max_horiz_r: float,
	radial_yaw: float,
	add_cap_plane: bool
) -> void:
	var key_dir := Vector3(-0.36, 0.85, -0.38).normalized()
	var kd: float = out_n.dot(key_dir)
	var mass_v: float = 0.86 if kd > 0.34 else (0.78 if kd > -0.18 else 0.68)

	# Hai phiến lá phẳng hướng thẳng đứng rẽ quạt chữ V (một tấm hướng tiếp tuyến, một tấm hướng xuyên tâm)
	# giúp lộ rõ đặc trưng phiến vảy dựng đứng của Platycladus ở mọi góc xoay 360°
	var plane_specs: Array = [
		Vector2(radial_yaw + rng.randf_range(-0.22, 0.22), deg_to_rad(8.0 + rng.randf_range(-5.0, 6.0))),
		Vector2(radial_yaw + PI * 0.5 + rng.randf_range(-0.22, 0.22), deg_to_rad(10.0 + rng.randf_range(-5.0, 6.0))),
	]
	if add_cap_plane:
		plane_specs.append(Vector2(radial_yaw + PI * 0.25, deg_to_rad(38.0 + rng.randf_range(-6.0, 8.0))))

	var hw: float = card_w * 0.5
	var hh: float = card_h * 0.5

	for p_idx: int in range(plane_specs.size()):
		var spec: Vector2 = plane_specs[p_idx]
		var yaw: float = spec.x
		var pitch: float = spec.y
		var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
		var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
		var up_ax: Vector3 = fwd.cross(right_ax).normalized()
		var bas := Basis(right_ax, up_ax, fwd)

		var lw: float = hw * (0.88 if p_idx == 2 else 1.0)
		var lh: float = hh * (0.84 if p_idx == 2 else 1.0)

		var cell: int = rng.randi_range(0, 7)
		var u0: float = float(cell) / 8.0
		var u1: float = float(cell + 1) / 8.0
		var flip_u: bool = rng.randf() < 0.5
		var ua: float = u1 if flip_u else u0
		var ub: float = u0 if flip_u else u1

		var corners: Array[Vector3] = [
			Vector3(-lw, -lh, 0.0),
			Vector3(lw, -lh, 0.0),
			Vector3(lw, lh, 0.0),
			Vector3(-lw, lh, 0.0),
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
			q.y = clampf(q.y, min_leaf_y, max_leaf_y)
			var xz_len: float = Vector2(q.x, q.z).length()
			if xz_len > max_horiz_r and xz_len > 1e-5:
				var sc: float = max_horiz_r / xz_len
				q.x *= sc
				q.z *= sc
			pts.append(q)

			var rel_n := Vector3(q.x, (q.y - tree_height * 0.44) * 0.65, q.z)
			var sph_n: Vector3 = rel_n.normalized() if rel_n.length_squared() > 1e-6 else Vector3.UP
			var vn: Vector3 = (out_n * 0.78 + sph_n * 0.22).normalized()
			nrms.append(vn)

			var top_boost: float = 0.08 if (k == 2 or k == 3) else -0.06
			var ao: float = clampf((0.66 + 0.20 * vn.y + top_boost) * mass_v * ao_mul, 0.36, 0.94)
			cols.append(Color(ao, ao, ao))

		b.tri("thuja_cypress", [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
		b.tri("thuja_cypress", [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["thuja_cypress"])

	var scale_h: float = tree_height / 2.10
	var scale_r: float = canopy_radius / 0.88

	# Bảng sắc độ đỉnh cho vỏ nâu đỏ Trắc Bách Diệp (tránh cháy sáng mặt sau -Z)
	var lo_bark := Color(0.50, 0.44, 0.46)
	var hi_bark := Color(0.80, 0.73, 0.71)
	var lo_twig := Color(0.44, 0.39, 0.42)
	var hi_twig := Color(0.72, 0.66, 0.64)

	# -------------------------------------------------------------------------
	# 1. CỔ RỄ BẠNH THẤP CHẠM KHÍT MẶT ĐẤT y = 0.0 (kín đáy 100%)
	# -------------------------------------------------------------------------
	FloraPalette.add_buttress_roots(
		b,
		"bark_thuja_redbrown",
		Vector3.ZERO,
		trunk_radius,
		5,
		trunk_radius * 1.95,
		0.11 * scale_h,
		rng,
		lo_bark,
		hi_bark
	)

	# -------------------------------------------------------------------------
	# 2. TRỤC THÂN CHÍNH & THÂN PHỤ ĐÔI SÁT GỐC (IMG_5394, IMG_5395)
	# -------------------------------------------------------------------------
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.008 * scale_r, 0.24 * scale_h, 0.006 * scale_r),
		Vector3(0.014 * scale_r, 0.56 * scale_h, 0.004 * scale_r),
		Vector3(0.006 * scale_r, 1.02 * scale_h, -0.005 * scale_r),
		Vector3(-0.004 * scale_r, 1.46 * scale_h, 0.002 * scale_r),
		Vector3(0.0, 1.76 * scale_h, 0.0),
	]
	var trunk_rads: Array = [
		trunk_radius * 1.15,
		trunk_radius * 0.96,
		trunk_radius * 0.78,
		trunk_radius * 0.54,
		trunk_radius * 0.30,
		maxf(0.008, trunk_radius * 0.14),
	]
	FloraPalette.add_branch_chain(
		b,
		"bark_thuja_redbrown",
		trunk_pts,
		trunk_rads,
		10,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Thân phụ song sinh mọc chẽ nhẹ bên trái gốc (đặc trưng thấy rõ ở IMG_5394 & IMG_5395)
	var twin_pts: Array = [
		Vector3(-trunk_radius * 0.55, 0.0, 0.012 * scale_r),
		Vector3(-0.095 * scale_r, 0.28 * scale_h, 0.036 * scale_r),
		Vector3(-0.175 * scale_r, 0.64 * scale_h, 0.052 * scale_r),
		Vector3(-0.185 * scale_r, 1.06 * scale_h, 0.044 * scale_r),
		Vector3(-0.130 * scale_r, 1.38 * scale_h, 0.025 * scale_r),
	]
	var twin_rads: Array = [
		trunk_radius * 0.64,
		trunk_radius * 0.52,
		trunk_radius * 0.38,
		trunk_radius * 0.24,
		maxf(0.007, trunk_radius * 0.13),
	]
	FloraPalette.add_branch_chain(
		b,
		"bark_thuja_redbrown",
		twin_pts,
		twin_rads,
		8,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# -------------------------------------------------------------------------
	# 3. HỆ CÀNH PHỤ MẢNH RẺ QUẠT CONG VÚT LÊN ĐỠ KHỐI TÁN (LỘ THOÁNG Ở CHÂN y=0.14..0.58m)
	# -------------------------------------------------------------------------
	var lower_tip_anchors: Array[Vector3] = []
	var lower_tip_yaws: Array[float] = []

	# Tầng cành đáy (9 cành chính + nhánh phụ uốn cong hình rổ hứng tán ở y = 0.14..0.68m)
	var low_n: int = 9
	for i: int in range(low_n):
		var ang: float = TAU * float(i) / float(low_n) + 0.18 + rng.randf_range(-0.14, 0.14)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var y0: float = lerpf(0.14, 0.34, float(i % 3) / 2.0) * scale_h + rng.randf_range(-0.02, 0.02)
		var reach: float = canopy_radius * rng.randf_range(0.62, 0.76)
		var y_end: float = rng.randf_range(0.54, 0.78) * scale_h

		var p0 := Vector3(0.0, y0, 0.0)
		var p1: Vector3 = p0 + dir_xz * (reach * 0.42) + Vector3(0.0, (y_end - y0) * 0.18, 0.0)
		var p2: Vector3 = p0 + dir_xz * (reach * 0.78) + Vector3(0.0, (y_end - y0) * 0.55, 0.0)
		var p3: Vector3 = p0 + dir_xz * reach + Vector3(0.0, y_end - y0, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			[p0, p1, p2, p3],
			[trunk_radius * 0.30, trunk_radius * 0.22, trunk_radius * 0.15, maxf(0.006, trunk_radius * 0.10)],
			6,
			lo_twig,
			hi_twig,
			false,
			true
		)
		lower_tip_anchors.append(p3)
		lower_tip_yaws.append(ang)

		# Nhánh phụ chẽ xiên lên trên từ đoạn giữa cành đáy tạo mạng cành dày thực địa
		for side_s: float in [-1.0, 1.0]:
			if side_s < 0.0 and (i % 2 == 1):
				continue
			var s_ang: float = ang + side_s * rng.randf_range(0.28, 0.46)
			var s_dir := Vector3(cos(s_ang), 0.0, sin(s_ang))
			var s_len: float = reach * rng.randf_range(0.36, 0.50)
			var sp_mid: Vector3 = p1 + s_dir * (s_len * 0.55) + Vector3(0.0, 0.10 * scale_h, 0.0)
			var sp_tip: Vector3 = p1 + s_dir * s_len + Vector3(0.0, rng.randf_range(0.22, 0.36) * scale_h, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_thuja_redbrown",
				[p1, sp_mid, sp_tip],
				[trunk_radius * 0.17, trunk_radius * 0.12, maxf(0.005, trunk_radius * 0.08)],
				5,
				lo_twig,
				hi_twig,
				false,
				true
			)
			lower_tip_anchors.append(sp_tip)
			lower_tip_yaws.append(s_ang)

	# Tầng cành giữa (8 cành hướng xiên 40° nâng bụng tán ở y = 0.40..1.25m)
	var mid_n: int = 8
	for i: int in range(mid_n):
		var ang: float = TAU * float(i) / float(mid_n) + 0.52 + rng.randf_range(-0.15, 0.15)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var y0: float = lerpf(0.42, 0.78, float(i) / float(mid_n)) * scale_h
		var reach: float = canopy_radius * rng.randf_range(0.56, 0.72)
		var y_end: float = y0 + rng.randf_range(0.38, 0.56) * scale_h

		var p0 := Vector3(0.0, y0, 0.0)
		var p1: Vector3 = p0 + dir_xz * (reach * 0.52) + Vector3(0.0, (y_end - y0) * 0.42, 0.0)
		var p2: Vector3 = p0 + dir_xz * reach + Vector3(0.0, y_end - y0, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			[p0, p1, p2],
			[trunk_radius * 0.24, trunk_radius * 0.16, maxf(0.005, trunk_radius * 0.08)],
			6,
			lo_twig,
			hi_twig,
			false,
			true
		)

	# Tầng cành trên (6 cành ngắn hướng lên nâng chóp búp ở y = 0.88..1.72m)
	var top_n: int = 6
	for i: int in range(top_n):
		var ang: float = TAU * float(i) / float(top_n) + 0.24 + rng.randf_range(-0.16, 0.16)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var y0: float = lerpf(0.88, 1.38, float(i) / float(top_n)) * scale_h
		var t_h: float = clampf((y0 - 0.25 * scale_h) / (1.85 * scale_h), 0.0, 1.0)
		var reach: float = canopy_radius * _bud_profile_radius(t_h) * rng.randf_range(0.55, 0.74)
		var y_end: float = minf(tree_height - 0.22 * scale_h, y0 + rng.randf_range(0.28, 0.44) * scale_h)

		var p0 := Vector3(0.0, y0, 0.0)
		var p1: Vector3 = p0 + dir_xz * reach + Vector3(0.0, y_end - y0, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			[p0, p1],
			[trunk_radius * 0.16, maxf(0.005, trunk_radius * 0.07)],
			5,
			lo_twig,
			hi_twig,
			false,
			true
		)

	# -------------------------------------------------------------------------
	# 4. KHỐI TÁN LÁ VẢY PHẲNG ĐỨNG `thuja_cypress` DÁNG CHÓP BÚP SEN (y = 0.25..2.10m)
	# -------------------------------------------------------------------------
	var y_skirt: float = 0.30 * scale_h
	var y_top: float = tree_height
	var canopy_span: float = maxf(0.40, y_top - y_skirt)

	# 4A. Lõi tán cắt tỉa chuẩn `FloraPalette.add_trimmed_bush_mass` ("cone") nằm gọn bên trong
	# giúp khóa kín ánh sáng xuyên lõi và tạo chiều sâu 3D dày đặc
	var core_center := Vector3(0.0, y_skirt + canopy_span * 0.52, 0.0)
	var core_extents := Vector3(canopy_radius * 0.56, canopy_span * 0.36, canopy_radius * 0.56)
	FloraPalette.add_trimmed_bush_mass(
		b,
		"thuja_cypress",
		core_center,
		core_extents,
		"cone",
		58,
		0.30 * minf(scale_h, scale_r),
		rng
	)

	# 4B. Lớp viền chân tán bám trực tiếp trên đầu các cành rổ dưới (y = 0.26..0.64m)
	# để mép ngoài phủ lá dày nhưng phần trung tâm quanh gốc y = 0..0.38m vẫn thoáng lộ thân & cành!
	for idx_a: int in range(lower_tip_anchors.size()):
		var anc: Vector3 = lower_tip_anchors[idx_a]
		var a_yaw: float = lower_tip_yaws[idx_a]
		var dir_out := Vector3(cos(a_yaw), 0.0, sin(a_yaw))
		var pos_fringe: Vector3 = anc + dir_out * (0.06 * scale_r) + Vector3(0.0, -0.04 * scale_h, 0.0)
		var n_fringe: Vector3 = (dir_out * 0.90 + Vector3.DOWN * 0.12 + Vector3.UP * 0.25).normalized()
		var cw: float = rng.randf_range(0.28, 0.35) * scale_r
		var ch: float = rng.randf_range(0.30, 0.38) * scale_h
		_add_thuja_fan_cluster(
			b,
			pos_fringe,
			n_fringe,
			cw,
			ch,
			rng,
			0.82,
			y_skirt,
			y_top,
			canopy_radius,
			a_yaw,
			true
		)

	# 4C. Lớp vỏ ngoài điêu khắc dáng chóp búp sen bầu bĩnh nhọn đỉnh (10 vòng tầng phiến vảy dựng đứng 360°)
	var ring_count: int = 10
	for r_i: int in range(ring_count):
		var t_ring: float = lerpf(0.14, 0.92, float(r_i) / float(ring_count - 1))
		var ring_y: float = y_skirt + canopy_span * t_ring
		var prof_r: float = _bud_profile_radius(t_ring)
		var target_r: float = canopy_radius * prof_r

		# Kích thước tấm lá giảm dần từ bụng tán lên ngọn búp để ngọn vuốt nhọn mượt mà
		var cw_base: float = lerpf(0.36, 0.21, pow(t_ring, 0.85)) * scale_r
		var ch_base: float = lerpf(0.38, 0.24, pow(t_ring, 0.80)) * scale_h
		var radial_inset: float = cw_base * 0.24
		var ring_rad: float = maxf(0.04, target_r - radial_inset)

		var clusters_in_ring: int = maxi(5, int(roundf(lerpf(18.0, 6.0, pow(t_ring, 1.15)))))
		var yaw_off: float = float(r_i) * 1.18
		for c_i: int in range(clusters_in_ring):
			var ang: float = yaw_off + TAU * float(c_i) / float(clusters_in_ring) + rng.randf_range(-0.14, 0.14)
			var shell_jitter: float = rng.randf_range(0.84, 1.03)
			var y_jit: float = rng.randf_range(-0.045, 0.045) * scale_h
			var cur_r: float = ring_rad * shell_jitter
			var c_pos := Vector3(cos(ang) * cur_r, ring_y + y_jit, sin(ang) * cur_r)

			# Pháp tuyến vồng cầu theo dáng búp sen (nghiêng hướng lên dần khi tiến gần đỉnh)
			var up_slope: float = lerpf(0.18, 0.72, t_ring)
			var c_nrm := Vector3(cos(ang), up_slope, sin(ang)).normalized()

			# Độ sáng AO tăng nhẹ từ bụng dưới lên tầng trên bắt nắng, giữ sâu mát không cháy bạc
			var ao_ring: float = lerpf(0.78, 0.90, t_ring) * rng.randf_range(0.92, 1.02)
			var cw: float = cw_base * rng.randf_range(0.90, 1.10)
			var ch: float = ch_base * rng.randf_range(0.92, 1.12)
			var need_cap: bool = (r_i <= 2) or (r_i >= ring_count - 3) or (c_i % 2 == 0)

			_add_thuja_fan_cluster(
				b,
				c_pos,
				c_nrm,
				cw,
				ch,
				rng,
				ao_ring,
				y_skirt,
				y_top,
				canopy_radius,
				ang,
				need_cap
			)

	# 4D. Lớp lá đệm trung gian tối hơn một nấc (r ~ 55..75% vỏ ngoài) khóa hoàn toàn khoảng rỗng
	# khi nhìn nghiêng ngang hoặc ngước từ góc thấp -8° (vẫn giữ thoáng dưới y = 0.55m quanh thân!)
	var inner_n: int = 40
	for j: int in range(inner_n):
		var fj: float = (float(j) + 0.5) / float(inner_n)
		var t_in: float = lerpf(0.28, 0.82, fj)
		var ang_in: float = float(j) * 2.39996323 + rng.randf_range(-0.20, 0.20)
		var r_in: float = canopy_radius * _bud_profile_radius(t_in) * rng.randf_range(0.46, 0.70)
		var y_in: float = y_skirt + canopy_span * t_in + rng.randf_range(-0.04, 0.04) * scale_h
		var pos_in := Vector3(cos(ang_in) * r_in, y_in, sin(ang_in) * r_in)
		var nrm_in := Vector3(cos(ang_in) * 0.75, lerpf(0.10, 0.55, t_in), sin(ang_in) * 0.75).normalized()
		var s_in: float = lerpf(0.32, 0.22, t_in) * minf(scale_h, scale_r)
		_add_thuja_fan_cluster(
			b,
			pos_in,
			nrm_in,
			s_in,
			s_in * 1.05,
			rng,
			0.66,
			0.48 * scale_h,
			y_top,
			canopy_radius * 0.88,
			ang_in,
			true
		)

	# 4E. Cụm búp ngọn nhọn mềm khóa đỉnh chính xác tại y = tree_height (2.10m)
	var apex_y: float = y_top - 0.14 * scale_h
	for a_i: int in range(3):
		var a_ang: float = TAU * float(a_i) / 3.0 + 0.40
		var a_off := Vector3(cos(a_ang) * 0.045 * scale_r, -0.02 * float(a_i) * scale_h, sin(a_ang) * 0.045 * scale_r)
		var a_nrm := Vector3(cos(a_ang) * 0.35, 0.94, sin(a_ang) * 0.35).normalized()
		_add_thuja_fan_cluster(
			b,
			Vector3(0.0, apex_y, 0.0) + a_off,
			a_nrm,
			0.22 * scale_r,
			0.28 * scale_h,
			rng,
			0.96,
			y_skirt,
			y_top,
			canopy_radius * 0.35,
			a_ang,
			true
		)

	# Chóp ngọn chính giữa vươn chạm đúng y_top = 2.10m
	_add_thuja_fan_cluster(
		b,
		Vector3(0.0, y_top - 0.13 * scale_h, 0.0),
		Vector3.UP,
		0.15 * scale_r,
		0.26 * scale_h,
		rng,
		0.90,
		y_skirt,
		y_top,
		canopy_radius * 0.18,
		0.35,
		false
	)

	root.add_child(b.commit("CayTracBachDiepChopMesh", true))
