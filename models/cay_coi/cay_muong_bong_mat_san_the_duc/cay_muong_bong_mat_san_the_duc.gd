@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Muồng Đen / Phượng Bóng Mát Tán Ô Sân Thể Dục (TĨNH 100%, 0 hoạt ảnh, 0 wind sway).
## Tham chiếu thực địa: IMG_5383.jpg, IMG_5384.jpg, IMG_5385.jpg, IMG_5244.jpg, IMG_5253.jpg.
## Chuẩn: 1 u = 1 m = 32 texels, lọc Nearest, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0),
## thế cây đẹp nhất (chạc chữ Y rộng ~50° + tán ô dẹt thoáng sáng) hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(6.0, 13.5, 0.1) var tree_height: float = 9.40:
	set(v):
		tree_height = clampf(v, 6.0, 13.5)
		_queue()

@export_range(2.2, 6.2, 0.1) var canopy_radius: float = 4.20:
	set(v):
		canopy_radius = clampf(v, 2.2, 6.2)
		_queue()

@export_range(0.14, 0.42, 0.01) var trunk_radius: float = 0.22:
	set(v):
		trunk_radius = clampf(v, 0.14, 0.42)
		_queue()

@export var seed_val: int = 5383:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 3.40, 0.75)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _bark_tint_at_y(y: float, max_y: float, lo: Color, hi: Color) -> Color:
	var t: float = clampf(y / maxf(0.1, max_y), 0.0, 1.0)
	return lo.lerp(hi, t)


## Nội suy trục thân chính thẳng đứng từ y=0..2.35m và trục dẫn giữa y=2.35..4.35m.
func _trunk_axis_at(y: float, h_scale: float) -> Vector3:
	if y <= 0.35 * h_scale:
		return Vector3(0.0, y, 0.0)
	var k: float = clampf((y - 0.35 * h_scale) / maxf(0.1, 4.05 * h_scale), 0.0, 1.0)
	var sx: float = sin(k * PI * 0.85) * 0.045 - k * 0.025
	var sz: float = -sin(k * PI * 0.75) * 0.032
	return Vector3(sx, y, sz)


## Rễ cổ gốc nổi nhẹ bám đất (tiết diện vòm 5 điểm, kín tuyệt đối mặt đáy y = 0.0 Vector3.DOWN).
func _add_root_toe(
	b: Variant,
	mat_key: String,
	start_xz: Vector2,
	base_ang: float,
	length: float,
	start_hw: float,
	flare_h: float,
	bend: float,
	lo: Color,
	hi: Color
) -> void:
	var segs: int = 5
	var prev_ring: Array[Vector3] = []
	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * sin(t * PI * 0.85)
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)
		var dist: float = length * t
		var hw: float = lerpf(start_hw, 0.018, pow(t, 0.72))
		var sh_w: float = hw * 0.72
		var crest_y: float = maxf(0.008, flare_h * pow(1.0 - t, 1.75) + (1.0 - t) * 0.018)
		var sh_y: float = crest_y * 0.64

		var cx: float = start_xz.x + dir2.x * dist
		var cz: float = start_xz.y + dir2.y * dist
		var cur_ring: Array[Vector3] = [
			Vector3(cx - perp2.x * hw, 0.0, cz - perp2.y * hw),
			Vector3(cx - perp2.x * sh_w, sh_y, cz - perp2.y * sh_w),
			Vector3(cx, crest_y, cz),
			Vector3(cx + perp2.x * sh_w, sh_y, cz + perp2.y * sh_w),
			Vector3(cx + perp2.x * hw, 0.0, cz + perp2.y * hw),
		]

		if s > 0:
			var c_mid: Color = lo.lerp(hi, 0.25 + 0.35 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.42 + 0.36 * (1.0 - t))
			var col_a: Array[Color] = [lo, c_mid, c_top, c_mid]
			var col_b: Array[Color] = [c_mid, c_top, c_mid, lo]
			var ref_dirs: Array[Vector3] = [
				Vector3(-perp2.x * 0.90, 0.42, -perp2.y * 0.90).normalized(),
				Vector3(-perp2.x * 0.45, 0.89, -perp2.y * 0.45).normalized(),
				Vector3(perp2.x * 0.45, 0.89, perp2.y * 0.45).normalized(),
				Vector3(perp2.x * 0.90, 0.42, perp2.y * 0.90).normalized(),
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

			# Mặt đáy phẳng tiếp đất kín hoàn toàn tại y = 0.0
			b.quad(mat_key, prev_ring[0], prev_ring[4], cur_ring[4], cur_ring[0], Vector3.DOWN, lo, lo)

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.35, dir2.y).normalized()
				var tip_c := Vector3(cx, crest_y * 0.28, cz)
				for k: int in range(4):
					b.tri(mat_key, [tip_c, cur_ring[k], cur_ring[k + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_mid])
				b.tri(mat_key, [tip_c, cur_ring[4], cur_ring[0]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, lo])

		prev_ring = cur_ring


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["flamboyant_feathery", "shade_canopy_bright"])

	# Tinh chỉnh cục bộ vỏ cây Muồng Đen / Phượng Bóng Mát (SPEC_ITEMS: #292529..#857c76, xám nâu nhẵn đốm địa y nhẹ)
	var bark_key: String = "bark_smooth_pale"
	var bark_mat: ShaderMaterial = b.mats[bark_key]
	bark_mat.set_shader_parameter("c0", Color.html("#322d31"))
	bark_mat.set_shader_parameter("c1", Color.html("#4c4547"))
	bark_mat.set_shader_parameter("c2", Color.html("#69605e"))
	bark_mat.set_shader_parameter("c3", Color.html("#8a807a"))
	bark_mat.set_shader_parameter("rough", 0.85)
	bark_mat.set_shader_parameter("spec", 0.14)
	bark_mat.set_shader_parameter("bump", 0.30)
	bark_mat.set_shader_parameter("moss", 0.06)

	# Tinh chỉnh cục bộ tán lá kép lông chim thoáng sáng (SPEC_ITEMS: #162c23..#66a156), dịu sắc xanh tự nhiên & chống cháy góc lưng -Z
	var mat_feathery: ShaderMaterial = b.mats["flamboyant_feathery"]
	mat_feathery.set_shader_parameter("tint", Color(0.65, 0.74, 0.63))
	mat_feathery.set_shader_parameter("rough", 0.82)
	mat_feathery.set_shader_parameter("spec", 0.10)
	mat_feathery.set_shader_parameter("translucent", Color(0.17, 0.28, 0.10))

	var mat_inner: ShaderMaterial = b.mats["shade_canopy_bright"]
	mat_inner.set_shader_parameter("tint", Color(0.58, 0.68, 0.58))
	mat_inner.set_shader_parameter("rough", 0.85)
	mat_inner.set_shader_parameter("spec", 0.08)
	mat_inner.set_shader_parameter("translucent", Color(0.13, 0.22, 0.08))

	var h_scale: float = tree_height / 9.40
	var r_scale: float = canopy_radius / 4.20
	var tr: float = trunk_radius

	var lo_bark := Color(0.76, 0.74, 0.77)
	var hi_bark := Color(0.92, 0.90, 0.88)
	var bark_top_y: float = 7.40 * h_scale

	# =========================================================================
	# 1. CỔ GỐC & 5 RỄ BÁM ĐẤT NHẸ (y = 0.000 kín đáy 100%, chuẩn IMG_5383..5385)
	# =========================================================================
	var root_count: int = 5
	for i_r: int in range(root_count):
		var ang_r: float = TAU * float(i_r) / float(root_count) + 0.42 + rng.randf_range(-0.18, 0.18)
		var start_xz := Vector2(cos(ang_r), sin(ang_r)) * (tr * 0.48)
		var r_len: float = tr * rng.randf_range(1.75, 2.35)
		var flare_h: float = clampf(0.24 * h_scale * rng.randf_range(0.85, 1.15), 0.16, 0.32)
		var bend_r: float = rng.randf_range(-0.24, 0.24)
		_add_root_toe(
			b,
			bark_key,
			start_xz,
			ang_r,
			r_len,
			tr * 0.56,
			flare_h,
			bend_r,
			lo_bark,
			_bark_tint_at_y(0.6 * h_scale, bark_top_y, lo_bark, hi_bark)
		)

	# =========================================================================
	# 2. THÂN ĐƠN TRÒN THẲNG (y = 0.0 -> 2.35m) & TRỤC DẪN GIỮA (y = 2.35 -> 4.35m)
	# =========================================================================
	# 2 điểm đầu thẳng đứng tuyệt đối (0,0,0) -> (0, 0.28*h_scale, 0) khóa ground_locked_start tại y = 0.000!
	var trunk_ys: Array[float] = [0.0, 0.28, 0.85, 1.55, 2.15, 2.35, 2.95, 3.65, 4.30]
	var trunk_rfs: Array[float] = [1.34, 1.12, 1.02, 0.96, 0.94, 0.98, 0.72, 0.58, 0.46]
	var trunk_pts: Array = []
	var trunk_rads: Array = []
	for ti: int in range(trunk_ys.size()):
		var ty: float = trunk_ys[ti] * h_scale
		trunk_pts.append(_trunk_axis_at(ty, h_scale))
		trunk_rads.append(tr * trunk_rfs[ti])

	FloraPalette.add_branch_chain(
		b,
		bark_key,
		trunk_pts,
		trunk_rads,
		12,
		lo_bark,
		_bark_tint_at_y(4.30 * h_scale, bark_top_y, lo_bark, hi_bark),
		true,
		true
	)

	# =========================================================================
	# 3. CHẠC CHỮ Y RỘNG ~50° TẠI y = 2.35m -> 4 ĐẠI CÀNH VƯƠN XIÊN ĐỠ VÒM TÁN Ô DẸT
	# =========================================================================
	# Cấu hình 4 đại cành chính tạo dáng chạc chữ Y rộng kinh điển (IMG_5383..5385) nhìn đẹp từ +Z và cân đối 360°:
	# [az_deg, start_y_m, reach_m, end_y_m, arch_lift_m, lat_bend_m, r_factor, sub_out_deg, sub_up_deg]
	var primary_boughs: Array = [
		[186.0, 2.32, 3.05, 5.75, 0.36, 0.26, 0.62,  32.0, -28.0],  # Đại cành trái (vế trái chữ Y nhìn từ +Z)
		[-8.0,  2.36, 3.10, 5.85, 0.42, -0.24, 0.60, -34.0, 26.0],  # Đại cành phải (vế phải chữ Y nhìn từ +Z)
		[266.0, 2.48, 2.95, 5.80, 0.38, 0.22, 0.54,  30.0, -26.0],  # Đại cành sau (-Z) giữ vòm tròn 360°
		[84.0,  2.62, 2.80, 5.95, 0.44, -0.20, 0.50, -30.0, 28.0],  # Đại cành trước (+Z, xuất phát cao hơn chút để lộ thoáng chạc Y)
	]

	var rim_lobe_centers: Array[Vector3] = []
	var sub_lobe_centers: Array[Vector3] = []
	var mid_spray_centers: Array[Vector3] = []

	for bi: int in range(primary_boughs.size()):
		var cfg: Array = primary_boughs[bi]
		var az: float = deg_to_rad(float(cfg[0]) + rng.randf_range(-3.0, 3.0))
		var sy: float = float(cfg[1]) * h_scale
		var reach: float = float(cfg[2]) * r_scale
		var end_y: float = float(cfg[3]) * h_scale
		var lift: float = float(cfg[4]) * h_scale
		var lat_b: float = float(cfg[5]) * r_scale
		var rf: float = float(cfg[6])
		var sub_out_deg: float = float(cfg[7])
		var sub_up_deg: float = float(cfg[8])

		var dir_xz := Vector3(cos(az), 0.0, sin(az))
		var side_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
		var b_start: Vector3 = _trunk_axis_at(sy, h_scale) - dir_xz * 0.04
		var dy: float = end_y - sy

		# Đường cong lyre/chữ Y duyên dáng: rời thân ở góc mở ~26-28° mỗi bên (tổng ~52-56°), rồi uốn mở rộng nâng tán ô
		var p1: Vector3 = b_start + dir_xz * (reach * 0.24) + side_xz * (lat_b * 0.20) + Vector3(0.0, dy * 0.36 + lift * 0.20, 0.0)
		var p2: Vector3 = b_start + dir_xz * (reach * 0.52) + side_xz * (lat_b * 0.65) + Vector3(0.0, dy * 0.68 + lift * 0.55, 0.0)
		var p3: Vector3 = b_start + dir_xz * (reach * 0.78) + side_xz * (lat_b * 0.90) + Vector3(0.0, dy * 0.90 + lift * 0.35, 0.0)
		var p4: Vector3 = b_start + dir_xz * reach + side_xz * (lat_b * 0.68) + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[b_start, p1, p2, p3, p4],
			[
				tr * rf,
				tr * rf * 0.78,
				tr * rf * 0.56,
				tr * rf * 0.35,
				tr * rf * 0.17,
			],
			8,
			_bark_tint_at_y(sy, bark_top_y, lo_bark, hi_bark),
			_bark_tint_at_y(end_y, bark_top_y, lo_bark, hi_bark),
			false,
			true
		)
		rim_lobe_centers.append(p4 + Vector3(0.0, 0.28 * h_scale, 0.0))

		# Nhánh cấp 2A: chẽ ngang xòe rộng ra vành ngoài tán ô (điền đầy khoảng góc 45° giữa các đại cành)
		var s1_az: float = az + deg_to_rad(sub_out_deg)
		var s1_dir := Vector3(cos(s1_az), 0.0, sin(s1_az))
		var s1_side := Vector3(-s1_dir.z, 0.0, s1_dir.x)
		var s1_len: float = 1.48 * r_scale
		var s1_p1: Vector3 = p2 + s1_dir * (s1_len * 0.48) + s1_side * (0.10 * r_scale) + Vector3(0.0, 0.58 * h_scale, 0.0)
		var s1_tip: Vector3 = p2 + s1_dir * s1_len + Vector3(0.0, 0.88 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[p2 - dir_xz * 0.03, s1_p1, s1_tip],
			[tr * rf * 0.44, tr * rf * 0.26, tr * rf * 0.12],
			6,
			_bark_tint_at_y(p2.y, bark_top_y, lo_bark, hi_bark),
			_bark_tint_at_y(s1_tip.y, bark_top_y, lo_bark, hi_bark),
			false,
			true
		)
		sub_lobe_centers.append(s1_tip + Vector3(0.0, 0.25 * h_scale, 0.0))

		# Nhánh cấp 2B: vươn xiên cao đỡ tầng vai tán ô (tạo dáng vòm ô dẹt nhiều lớp mảnh)
		var s2_az: float = az + deg_to_rad(sub_up_deg)
		var s2_dir := Vector3(cos(s2_az), 0.0, sin(s2_az))
		var s2_p1: Vector3 = p1 + s2_dir * (0.72 * r_scale) + Vector3(0.0, 1.48 * h_scale, 0.0)
		var s2_tip: Vector3 = p1 + s2_dir * (1.42 * r_scale) + Vector3(0.0, 2.75 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[p1 - dir_xz * 0.02, s2_p1, s2_tip],
			[tr * rf * 0.42, tr * rf * 0.24, tr * rf * 0.11],
			6,
			_bark_tint_at_y(p1.y, bark_top_y, lo_bark, hi_bark),
			_bark_tint_at_y(s2_tip.y, bark_top_y, lo_bark, hi_bark),
			false,
			true
		)

		# Nhánh cấp 3 mảnh vươn ra mép rìa cho bóng đổ khung cành chân thực khi nhìn ngước gầm (-8°)
		var twig_az: float = az - deg_to_rad(sub_out_deg * 0.55)
		var twig_dir := Vector3(cos(twig_az), 0.0, sin(twig_az))
		var twig_tip: Vector3 = p3 + twig_dir * (0.75 * r_scale) + Vector3(0.0, 0.45 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[p3, p3.lerp(twig_tip, 0.5) + Vector3(0.0, 0.12 * h_scale, 0.0), twig_tip],
			[tr * rf * 0.24, tr * rf * 0.14, tr * rf * 0.07],
			5,
			_bark_tint_at_y(p3.y, bark_top_y, lo_bark, hi_bark),
			hi_bark,
			false,
			true
		)

		if bi < 2:
			mid_spray_centers.append(p3 + Vector3(0.0, 0.10 * h_scale, 0.0))

	# Nhánh mảnh vắt ngang đặc trưng trong ảnh IMG_5383..5385 (mọc từ thân giữa y=3.75m vươn chếch sang phải-trên)
	var cross_start: Vector3 = _trunk_axis_at(3.75 * h_scale, h_scale)
	var cross_p1: Vector3 = cross_start + Vector3(0.82 * r_scale, 0.72 * h_scale, 0.24 * r_scale)
	var cross_p2: Vector3 = cross_start + Vector3(1.68 * r_scale, 1.55 * h_scale, 0.48 * r_scale)
	var cross_tip: Vector3 = cross_start + Vector3(2.35 * r_scale, 2.48 * h_scale, 0.62 * r_scale)
	FloraPalette.add_branch_chain(
		b,
		bark_key,
		[cross_start, cross_p1, cross_p2, cross_tip],
		[tr * 0.26, tr * 0.19, tr * 0.13, tr * 0.07],
		6,
		_bark_tint_at_y(3.75 * h_scale, bark_top_y, lo_bark, hi_bark),
		hi_bark,
		false,
		true
	)

	# =========================================================================
	# 4. 4 CÀNH VÒM ĐỈNH TÁCH TỪ TRỤC GIỮA (y = 4.00..4.30m -> y = 7.20..7.55m)
	# =========================================================================
	var upper_cfg: Array = [
		[38.0,  4.05, 1.88, 7.25],
		[132.0, 4.15, 1.92, 7.30],
		[224.0, 4.22, 1.86, 7.25],
		[316.0, 4.28, 1.90, 7.35],
	]
	var shoulder_lobe_centers: Array[Vector3] = []
	for ui: int in range(upper_cfg.size()):
		var uc: Array = upper_cfg[ui]
		var u_az: float = deg_to_rad(float(uc[0]) + rng.randf_range(-4.0, 4.0))
		var u_sy: float = float(uc[1]) * h_scale
		var u_reach: float = float(uc[2]) * r_scale
		var u_ey: float = float(uc[3]) * h_scale
		var u_dir := Vector3(cos(u_az), 0.0, sin(u_az))
		var u_side := Vector3(-u_dir.z, 0.0, u_dir.x)
		var u_start: Vector3 = _trunk_axis_at(u_sy, h_scale)
		var u_dy: float = u_ey - u_sy

		var u_p1: Vector3 = u_start + u_dir * (u_reach * 0.34) + u_side * (0.10 * r_scale) + Vector3(0.0, u_dy * 0.44, 0.0)
		var u_p2: Vector3 = u_start + u_dir * (u_reach * 0.72) + u_side * (0.14 * r_scale) + Vector3(0.0, u_dy * 0.80, 0.0)
		var u_tip: Vector3 = u_start + u_dir * u_reach + Vector3(0.0, u_dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[u_start, u_p1, u_p2, u_tip],
			[tr * 0.36, tr * 0.25, tr * 0.16, tr * 0.09],
			6,
			_bark_tint_at_y(u_sy, bark_top_y, lo_bark, hi_bark),
			hi_bark,
			false,
			true
		)
		shoulder_lobe_centers.append(u_tip)

		# Nhánh ngọn mảnh hướng tâm đỡ mái vòm tán ô đỉnh
		var crown_twig: Vector3 = u_p1 + u_dir * (0.45 * r_scale) + Vector3(0.0, 2.30 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_key,
			[u_p1, u_p1.lerp(crown_twig, 0.52) - u_side * (0.08 * r_scale), crown_twig],
			[tr * 0.18, tr * 0.11, tr * 0.06],
			5,
			_bark_tint_at_y(u_p1.y, bark_top_y, lo_bark, hi_bark),
			hi_bark,
			false,
			true
		)

	# =========================================================================
	# 5. VÒM TÁN HÌNH Ô DẸT TRẢI RỘNG (r = 4.20m -> Ø ~8.40m, cao 9.40m)
	#    Tán lá kép lông chim thoáng sáng (`flamboyant_feathery`) + lõi xanh dịu tạo chiều sâu
	# =========================================================================
	# 5a. Lõi tán bên trong vòm ô (dùng flamboyant_feathery để đồng bộ lá kép lông chim khi nhìn ngước gầm -8°)
	var inner_core_c := Vector3(0.0, 7.05 * h_scale, 0.0)
	var inner_core_r := Vector3(1.55 * r_scale, 0.50 * h_scale, 1.55 * r_scale)
	FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", inner_core_c, inner_core_r, 12, 1.12 * r_scale, rng, 0.38)

	# 5b. 4 thùy vành ô chính tại đầu 4 đại cành (dẹt ngang tạo dáng tán ô rộng chuẩn r=4.20m)
	for ri: int in range(rim_lobe_centers.size()):
		var rc: Vector3 = rim_lobe_centers[ri]
		# Đưa tâm thùy nhẹ về bán kính chuẩn ~2.45m để tổng bán kính cả thẻ lá dừng sát 4.20m
		var horiz := Vector2(rc.x, rc.z)
		var hlen: float = horiz.length()
		if hlen > 2.62 * r_scale:
			var sc: float = (2.62 * r_scale) / hlen
			rc.x *= sc
			rc.z *= sc
		var r_rad := Vector3(1.16 * r_scale, 0.68 * h_scale, 1.16 * r_scale)
		FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", rc, r_rad, 17, 1.28 * r_scale, rng, 0.44)

	# 5c. 4 thùy vành ô xen kẽ tại đầu 4 nhánh phụ ngang (lấp tròn vành ô 360° không hõm góc 45°)
	for si: int in range(sub_lobe_centers.size()):
		var sc_pos: Vector3 = sub_lobe_centers[si]
		var horiz_s := Vector2(sc_pos.x, sc_pos.z)
		var hlen_s: float = horiz_s.length()
		if hlen_s > 2.44 * r_scale:
			var ks: float = (2.44 * r_scale) / hlen_s
			sc_pos.x *= ks
			sc_pos.z *= ks
		var s_rad := Vector3(1.12 * r_scale, 0.66 * h_scale, 1.12 * r_scale)
		FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", sc_pos, s_rad, 15, 1.24 * r_scale, rng, 0.46)

	# 5d. 2 cụm lá rủ nhẹ dọc đại cành trái/phải (giống cành lá lưa thưa sườn dưới trong IMG_5385)
	for mi: int in range(mid_spray_centers.size()):
		var mc: Vector3 = mid_spray_centers[mi]
		var m_rad := Vector3(0.76 * r_scale, 0.46 * h_scale, 0.76 * r_scale)
		FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", mc, m_rad, 8, 0.96 * r_scale, rng, 0.48)

	# 5e. 4 thùy tầng vai trên tạo độ vồng phẳng nhẹ đặc trưng tán ô rộng (y ~ 7.35m)
	for shi: int in range(shoulder_lobe_centers.size()):
		var sh_c: Vector3 = shoulder_lobe_centers[shi]
		var sh_rad := Vector3(1.36 * r_scale, 0.74 * h_scale, 1.36 * r_scale)
		FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", sh_c, sh_rad, 18, 1.30 * r_scale, rng, 0.42)

	# 5f. Vòm nóc ô trung tâm (dẹt rộng để ra đúng dáng tán ô phẳng nhẹ, khóa chiều cao đỉnh ~9.40m)
	var dome_c := Vector3(0.02, 8.10 * h_scale, -0.02)
	var dome_r := Vector3(2.05 * r_scale, 0.68 * h_scale, 2.05 * r_scale)
	FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", dome_c, dome_r, 24, 1.32 * r_scale, rng, 0.42)

	# Chỏm nóc phụ lệch nhẹ tạo đường viền đỉnh hữu cơ không bị phẳng máy móc
	var apex_c := Vector3(-0.35 * r_scale, 8.26 * h_scale, 0.22 * r_scale)
	var apex_r := Vector3(1.18 * r_scale, 0.56 * h_scale, 1.18 * r_scale)
	FloraPalette.add_foliage_cloud(b, "flamboyant_feathery", apex_c, apex_r, 12, 1.18 * r_scale, rng, 0.46)

	root.add_child(b.commit("CayMuongBongMatSanTheDucMesh", true))
