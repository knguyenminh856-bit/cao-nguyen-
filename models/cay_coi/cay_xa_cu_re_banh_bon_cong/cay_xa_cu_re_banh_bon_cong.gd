@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Xà Cừ / Sấu Cổ Thụ Rễ Bạnh Sao Bồn Cổng Chính (TĨNH 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5328.jpg, IMG_5329.jpg, IMG_5330.jpg, IMG_5331.jpg, IMG_5396.jpg.
## Chuẩn: 1 u = 1 m = 32 texels, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(6.0, 14.0, 0.1) var tree_height: float = 9.6:
	set(v):
		tree_height = clampf(v, 6.0, 14.0)
		_queue()

@export_range(2.2, 6.0, 0.1) var canopy_radius: float = 4.1:
	set(v):
		canopy_radius = clampf(v, 2.2, 6.0)
		_queue()

@export_range(0.18, 0.55, 0.01) var trunk_radius: float = 0.28:
	set(v):
		trunk_radius = clampf(v, 0.18, 0.55)
		_queue()

@export var seed_val: int = 5329:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 5.0, 1.40)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _bark_tint_at_y(y: float, max_y: float, lo: Color, hi: Color) -> Color:
	var t: float = clampf(y / maxf(0.1, max_y), 0.0, 1.0)
	return lo.lerp(hi, t)


## Dựng 1 nhánh rễ bạnh nổi ngoằn ngoèo mặt cắt vát tròn bò xa trên mặt đất y = 0.0 (đáy kín 100% Vector3.DOWN).
func _add_sinuous_surface_root(
	b: Variant,
	mat_key: String,
	start_xz: Vector2,
	base_ang: float,
	length: float,
	start_h: float,
	start_hw: float,
	curve_amp: float,
	bend: float,
	lo: Color,
	hi: Color
) -> void:
	var segs: int = 9
	var prev_gl := Vector3.ZERO
	var prev_sl := Vector3.ZERO
	var prev_top := Vector3.ZERO
	var prev_sr := Vector3.ZERO
	var prev_gr := Vector3.ZERO

	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * t * t
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)

		var dist: float = length * t
		var wiggle: float = sin(t * PI * 2.05) * curve_amp * (0.20 + 0.80 * t)
		var cx: float = start_xz.x + dir2.x * dist + perp2.x * wiggle
		var cz: float = start_xz.y + dir2.y * dist + perp2.y * wiggle

		# Giữ gân rễ tròn mập bò dài nổi rõ đến 75% chiều dài rồi mới thuôn chìm xuống mặt đất y = 0.0
		var hw: float = lerpf(start_hw, 0.020, pow(t, 0.78))
		var sh_w: float = hw * 0.70
		var ridge_profile: float = pow(1.0 - t, 1.55) * 0.76 + (1.0 - t * t) * 0.24 * (1.0 - t)
		var crest_y: float = start_h * ridge_profile
		var sh_y: float = crest_y * 0.70

		var cur_gl := Vector3(cx - perp2.x * hw, 0.0, cz - perp2.y * hw)
		var cur_sl := Vector3(cx - perp2.x * sh_w, sh_y, cz - perp2.y * sh_w)
		var cur_top := Vector3(cx, crest_y, cz)
		var cur_sr := Vector3(cx + perp2.x * sh_w, sh_y, cz + perp2.y * sh_w)
		var cur_gr := Vector3(cx + perp2.x * hw, 0.0, cz + perp2.y * hw)

		if s > 0:
			var c_mid: Color = lo.lerp(hi, 0.20 + 0.30 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.32 + 0.36 * (1.0 - t))

			var n_fl := Vector3(-perp2.x, 0.32, -perp2.y).normalized()
			var n_ul := Vector3(-perp2.x * 0.48, 0.88, -perp2.y * 0.48).normalized()
			var n_ur := Vector3(perp2.x * 0.48, 0.88, perp2.y * 0.48).normalized()
			var n_fr := Vector3(perp2.x, 0.32, perp2.y).normalized()

			b.quad(mat_key, prev_gl, cur_gl, cur_sl, prev_sl, n_fl, lo, c_mid)
			b.quad(mat_key, prev_sl, cur_sl, cur_top, prev_top, n_ul, c_mid, c_top)
			b.quad(mat_key, prev_top, cur_top, cur_sr, prev_sr, n_ur, c_top, c_mid)
			b.quad(mat_key, prev_sr, cur_sr, cur_gr, prev_gr, n_fr, c_mid, lo)
			# Mặt đáy tiếp đất phẳng kín hoàn toàn tại y = 0.0
			b.quad(mat_key, prev_gl, prev_gr, cur_gr, cur_gl, Vector3.DOWN, lo, lo)

			if s == 1:
				var n_back := Vector3(-dir2.x, 0.20, -dir2.y).normalized()
				b.tri(mat_key, [prev_gl, prev_sl, prev_top], [n_back, n_back, n_back], Builder.NO_UV, [lo, c_mid, c_top])
				b.tri(mat_key, [prev_gl, prev_top, prev_sr], [n_back, n_back, n_back], Builder.NO_UV, [lo, c_top, c_mid])
				b.tri(mat_key, [prev_gl, prev_sr, prev_gr], [n_back, n_back, n_back], Builder.NO_UV, [lo, c_mid, lo])

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.32, dir2.y).normalized()
				b.tri(mat_key, [cur_gl, cur_gr, cur_top], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_top])

		prev_gl = cur_gl
		prev_sl = cur_sl
		prev_top = cur_top
		prev_sr = cur_sr
		prev_gr = cur_gr


## Nội suy tâm trục thân chính liên tục theo cao độ y để cành nhánh luôn cắm khít không hở.
func _trunk_center_at(y: float, h_scale: float) -> Vector3:
	var t: float = clampf(y / (4.35 * h_scale), 0.0, 1.0)
	var x_off: float = sin(t * PI * 0.95) * 0.065
	var z_off: float = sin(t * PI * 1.10) * 0.025 - t * 0.03
	return Vector3(x_off, y, z_off)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["shade_canopy_dense", "shade_canopy_bright"])

	# Hiệu chỉnh đúng bảng màu 4-tone thực địa SPEC_ITEMS.json cho vỏ cây loang địa y & tán xanh rừng sâu
	var mat_bark: ShaderMaterial = b.mats["bark_smooth_pale"]
	mat_bark.set_shader_parameter("c0", Color.html("#343136"))
	mat_bark.set_shader_parameter("c1", Color.html("#534f52"))
	mat_bark.set_shader_parameter("c2", Color.html("#787372"))
	mat_bark.set_shader_parameter("c3", Color.html("#a39d96"))
	mat_bark.set_shader_parameter("bump", 0.36)
	mat_bark.set_shader_parameter("moss", 0.08)

	var mat_dense: ShaderMaterial = b.mats["shade_canopy_dense"]
	mat_dense.set_shader_parameter("tint", Color(0.72, 0.80, 0.70))
	mat_dense.set_shader_parameter("translucent", Color(0.18, 0.30, 0.10))
	mat_dense.set_shader_parameter("rough", 0.78)
	mat_dense.set_shader_parameter("spec", 0.16)

	var mat_bright: ShaderMaterial = b.mats["shade_canopy_bright"]
	mat_bright.set_shader_parameter("tint", Color(0.78, 0.86, 0.74))
	mat_bright.set_shader_parameter("translucent", Color(0.22, 0.34, 0.12))
	mat_bright.set_shader_parameter("rough", 0.76)
	mat_bright.set_shader_parameter("spec", 0.16)

	var h_scale: float = tree_height / 9.6
	var r_scale: float = canopy_radius / 4.1
	var bark_mat: String = "bark_smooth_pale"
	var lo_bark := Color(0.72, 0.70, 0.75)
	var hi_bark := Color(0.95, 0.94, 0.92)
	var bark_grad_top: float = 7.4 * h_scale

	# =========================================================================
	# 1. BỘ RỄ BẠNH SAO 8 CÁNH LỰC LƯỠNG BÒ DÀI NGOẰN NGOÈO (r ~ 1.45-1.55m, min_y = 0.000)
	# =========================================================================
	# 1a. 8 múi rễ bạnh đứng ôm mượt cổ thân (flare_h ~ 0.95m, tỏa chuyển tiếp mượt)
	var flare_spread: float = maxf(trunk_radius * 2.95, 0.84)
	var flare_h: float = clampf(0.95 * h_scale, 0.60, 1.28)
	FloraPalette.add_buttress_roots(
		b,
		bark_mat,
		Vector3.ZERO,
		trunk_radius,
		8,
		flare_spread,
		flare_h,
		rng,
		lo_bark,
		_bark_tint_at_y(1.25 * h_scale, bark_grad_top, lo_bark, hi_bark)
	)

	# 1b. 8 nhánh rễ bò nổi vát tròn tỏa rộng hình sao r ~ 1.48m + 6 nhánh phân chạc chữ Y (IMG_5329/5396)
	var root_count: int = 8
	for idx_r: int in range(root_count):
		var ang_main: float = TAU * float(idx_r) / float(root_count) + 0.16 + rng.randf_range(-0.14, 0.14)
		var start_r: float = trunk_radius * 0.40
		var start_xz := Vector2(cos(ang_main) * start_r, sin(ang_main) * start_r)
		var seg_len: float = rng.randf_range(1.26, 1.54)
		var start_h: float = rng.randf_range(0.38, 0.52) * clampf(h_scale, 0.75, 1.25)
		var start_hw: float = trunk_radius * rng.randf_range(0.40, 0.50)
		var curve_amp: float = rng.randf_range(-0.16, 0.16)
		var bend_val: float = rng.randf_range(-0.34, 0.34)
		_add_sinuous_surface_root(
			b, bark_mat, start_xz, ang_main, seg_len, start_h, start_hw, curve_amp, bend_val, lo_bark, hi_bark
		)

		# 6 nhánh rễ phụ chẻ chữ Y ngoằn ngoèo bò ra ngoài r ~ 1.50m
		if idx_r != 2 and idx_r != 6:
			var split_t: float = rng.randf_range(0.34, 0.46)
			var mid_ang: float = ang_main + bend_val * split_t * split_t
			var mid_dir := Vector2(cos(mid_ang), sin(mid_ang))
			var mid_perp := Vector2(-mid_dir.y, mid_dir.x)
			var mid_wig: float = sin(split_t * PI * 2.05) * curve_amp * (0.20 + 0.80 * split_t)
			var sub_start := start_xz + mid_dir * (seg_len * split_t) + mid_perp * mid_wig
			var sub_side: float = 1.0 if (idx_r % 2 == 0) else -1.0
			var sub_ang: float = mid_ang + sub_side * rng.randf_range(0.36, 0.54)
			var parent_ridge: float = pow(1.0 - split_t, 1.55) * 0.76 + (1.0 - split_t * split_t) * 0.24 * (1.0 - split_t)
			_add_sinuous_surface_root(
				b,
				bark_mat,
				sub_start,
				sub_ang,
				rng.randf_range(0.62, 0.90),
				start_h * parent_ridge * 0.92,
				start_hw * 0.68,
				rng.randf_range(-0.09, 0.09),
				sub_side * 0.22,
				lo_bark,
				hi_bark
			)

	# =========================================================================
	# 2. THÂN CHÍNH & TRỤC DẪN LIỀN MẠCH KHÔNG GỜ CẮT (y = 0.000 -> y = 4.35m)
	# =========================================================================
	# 2 điểm đầu thẳng đứng (0, 0, 0) -> (0, 0.34, 0) khóa tuyệt đối mặt đáy cap_start tại y = 0.000!
	var trunk_heights: Array[float] = [0.0, 0.34, 0.90, 1.55, 2.15, 2.75, 3.35, 3.90, 4.35]
	var trunk_rfactors: Array[float] = [1.48, 1.22, 1.03, 0.96, 0.91, 0.80, 0.70, 0.56, 0.44]
	var trunk_pts: Array = []
	var trunk_rads: Array = []
	for ti: int in range(trunk_heights.size()):
		var ty: float = trunk_heights[ti] * h_scale
		if ti <= 1:
			trunk_pts.append(Vector3(0.0, ty, 0.0))
		else:
			trunk_pts.append(_trunk_center_at(ty, h_scale))
		trunk_rads.append(trunk_radius * trunk_rfactors[ti])

	FloraPalette.add_branch_chain(
		b,
		bark_mat,
		trunk_pts,
		trunk_rads,
		12,
		lo_bark,
		_bark_tint_at_y(4.35 * h_scale, bark_grad_top, lo_bark, hi_bark),
		true,
		true
	)

	# =========================================================================
	# 3. HỆ CÀNH KHUNG VƯƠN RỘNG MỞ GÓC TỰ NHIÊN TÁCH TỪ y = 2.08m (CHẠC BA/TƯ LỚN)
	# =========================================================================
	# 6 đại cành vòng ngoài tách so le từ y = 2.08..3.05m; hai đại cành trái/phải mở góc vươn ngang mạnh đúng IMG_5329/5331
	# [azimuth_deg, start_y_m, reach_m, end_y_m, arch_lift_m, lat_curve_m, sub_spread_deg, r_factor]
	var outer_boughs: Array = [
		[192.0, 2.08, 2.66, 4.95, 0.32, 0.28, 30.0, 0.60],  # Đại cành trái vươn ngang rộng rõ nét (IMG_5329/5331)
		[-16.0, 2.22, 2.62, 5.20, 0.36, -0.26, -28.0, 0.58], # Đại cành phải mở rộng chéo cao
		[122.0, 2.40, 2.56, 5.45, 0.38, 0.22, 24.0, 0.52],  # Đại cành sau-trái
		[48.0,  2.54, 2.54, 5.55, 0.40, -0.22, -24.0, 0.52], # Đại cành sau-phải
		[84.0,  2.90, 2.44, 5.75, 0.36, 0.18, 22.0, 0.46],  # Cành trước (+Z) lệch nhẹ
		[266.0, 3.00, 2.48, 5.70, 0.38, -0.18, -22.0, 0.46], # Cành sau (-Z) lệch nhẹ
	]

	var outer_lobe_centers: Array[Vector3] = []

	for bi: int in range(outer_boughs.size()):
		var cfg: Array = outer_boughs[bi]
		var az: float = deg_to_rad(float(cfg[0]) + rng.randf_range(-4.0, 4.0))
		var sy: float = float(cfg[1]) * h_scale
		var reach: float = float(cfg[2]) * r_scale
		var end_y: float = float(cfg[3]) * h_scale
		var lift: float = float(cfg[4]) * h_scale
		var lat_c: float = float(cfg[5]) * r_scale
		var sub_deg: float = float(cfg[6])
		var rf: float = float(cfg[7])

		var dir_xz := Vector3(cos(az), 0.0, sin(az))
		var side_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
		var b_start: Vector3 = _trunk_center_at(sy, h_scale) - dir_xz * 0.03
		var dy: float = end_y - sy

		# 5 điểm uốn vòm mở rộng tự nhiên (đoạn gốc hơi ngửa rộng ra rồi uốn vòm nâng đầu cành)
		var p1: Vector3 = b_start + dir_xz * (reach * 0.25) + side_xz * (lat_c * 0.30) + Vector3(0.0, dy * 0.26 + lift * 0.22, 0.0)
		var p2: Vector3 = b_start + dir_xz * (reach * 0.52) + side_xz * (lat_c * 0.78) + Vector3(0.0, dy * 0.58 + lift * 0.65, 0.0)
		var p3: Vector3 = b_start + dir_xz * (reach * 0.78) + side_xz * (lat_c * 0.94) + Vector3(0.0, dy * 0.86 + lift * 0.38, 0.0)
		var p4: Vector3 = b_start + dir_xz * reach + side_xz * (lat_c * 0.62) + Vector3(0.0, dy, 0.0)

		var c_lo: Color = _bark_tint_at_y(sy, bark_grad_top, lo_bark, hi_bark)
		var c_hi: Color = _bark_tint_at_y(end_y, bark_grad_top, lo_bark, hi_bark)

		FloraPalette.add_branch_chain(
			b,
			bark_mat,
			[b_start, p1, p2, p3, p4],
			[
				trunk_radius * rf,
				trunk_radius * rf * 0.78,
				trunk_radius * rf * 0.56,
				trunk_radius * rf * 0.36,
				trunk_radius * rf * 0.20,
			],
			8,
			c_lo,
			c_hi,
			false,
			true
		)
		outer_lobe_centers.append(p4 + Vector3(0.0, 0.32 * h_scale, 0.0))

		# Nhánh cấp 2 chẽ Y ra mép ngoài tán (uốn mềm)
		var sub_az1: float = az + deg_to_rad(sub_deg)
		var sub_dir1 := Vector3(cos(sub_az1), 0.0, sin(sub_az1))
		var s1_mid: Vector3 = p2 + sub_dir1 * (0.56 * r_scale) + Vector3(0.0, 0.52 * h_scale, 0.0)
		var s1_tip: Vector3 = p2 + sub_dir1 * (1.10 * r_scale) + Vector3(0.0, 0.88 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_mat,
			[p2 - dir_xz * 0.04, s1_mid, s1_tip],
			[trunk_radius * rf * 0.44, trunk_radius * rf * 0.26, trunk_radius * rf * 0.13],
			6,
			_bark_tint_at_y(p2.y, bark_grad_top, lo_bark, hi_bark),
			_bark_tint_at_y(s1_tip.y, bark_grad_top, lo_bark, hi_bark),
			false,
			true
		)

		# Nhánh cấp 2 vươn dốc lên đỡ tầng vai vòm tán (trên 4 đại cành chính)
		if bi < 4:
			var sub_az2: float = az - deg_to_rad(sub_deg * 0.72)
			var sub_dir2 := Vector3(cos(sub_az2), 0.0, sin(sub_az2))
			var s2_mid: Vector3 = p1 + sub_dir2 * (0.48 * r_scale) + Vector3(0.0, 1.38 * h_scale, 0.0)
			var s2_tip: Vector3 = p1 + sub_dir2 * (1.02 * r_scale) + Vector3(0.0, 2.58 * h_scale, 0.0)
			FloraPalette.add_branch_chain(
				b,
				bark_mat,
				[p1 - dir_xz * 0.03, s2_mid, s2_tip],
				[trunk_radius * rf * 0.46, trunk_radius * rf * 0.28, trunk_radius * rf * 0.14],
				6,
				_bark_tint_at_y(p1.y, bark_grad_top, lo_bark, hi_bark),
				_bark_tint_at_y(s2_tip.y, bark_grad_top, lo_bark, hi_bark),
				false,
				true
			)

	# 5 cành tầng vai trên tách so le từ y = 3.65..4.30m vươn cong tạo vòm bán cầu đều 360°
	var upper_boughs: Array = [
		[14.0,  3.70, 1.76, 7.20],
		[88.0,  3.88, 1.72, 7.35],
		[158.0, 4.02, 1.76, 7.25],
		[232.0, 4.16, 1.74, 7.30],
		[304.0, 4.28, 1.70, 7.25],
	]
	var shoulder_lobe_centers: Array[Vector3] = []
	for ui: int in range(upper_boughs.size()):
		var ucfg: Array = upper_boughs[ui]
		var u_az: float = deg_to_rad(float(ucfg[0]) + rng.randf_range(-5.0, 5.0))
		var u_sy: float = float(ucfg[1]) * h_scale
		var u_reach: float = float(ucfg[2]) * r_scale
		var u_endy: float = float(ucfg[3]) * h_scale
		var u_dir := Vector3(cos(u_az), 0.0, sin(u_az))
		var u_side := Vector3(-u_dir.z, 0.0, u_dir.x)
		var u_start: Vector3 = _trunk_center_at(u_sy, h_scale)
		var u_dy: float = u_endy - u_sy

		var u_p1: Vector3 = u_start + u_dir * (u_reach * 0.34) + u_side * 0.10 + Vector3(0.0, u_dy * 0.42, 0.0)
		var u_p2: Vector3 = u_start + u_dir * (u_reach * 0.70) + u_side * 0.14 + Vector3(0.0, u_dy * 0.78, 0.0)
		var u_tip: Vector3 = u_start + u_dir * u_reach + Vector3(0.0, u_dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			bark_mat,
			[u_start, u_p1, u_p2, u_tip],
			[trunk_radius * 0.40, trunk_radius * 0.30, trunk_radius * 0.20, trunk_radius * 0.12],
			7,
			_bark_tint_at_y(u_sy, bark_grad_top, lo_bark, hi_bark),
			_bark_tint_at_y(u_endy, bark_grad_top, lo_bark, hi_bark),
			false,
			true
		)
		shoulder_lobe_centers.append(u_tip)

		# Nhánh ngọn hướng vào tâm khóa vòm đỉnh
		var apex_twig: Vector3 = u_p1 + u_dir * (0.28 * r_scale) + Vector3(0.0, 2.35 * h_scale, 0.0)
		FloraPalette.add_branch_chain(
			b,
			bark_mat,
			[u_p1, u_p1.lerp(apex_twig, 0.52) + u_side * 0.08, apex_twig],
			[trunk_radius * 0.22, trunk_radius * 0.14, trunk_radius * 0.08],
			5,
			_bark_tint_at_y(u_p1.y, bark_grad_top, lo_bark, hi_bark),
			hi_bark,
			false,
			true
		)

	# =========================================================================
	# 4. VÒM TÁN BÁN CẦU LỚN RẬM RẠP (`shade_canopy_dense`, Ø ~ 8.20m, CAO 9.60m)
	# =========================================================================
	# 4a. 6 thùy tán vòng ngoài ôm đầu 6 đại cành (cân chuẩn Ø ~ 8.20m theo BK tán 4.10m)
	for li: int in range(outer_lobe_centers.size()):
		var l_center: Vector3 = outer_lobe_centers[li]
		var l_rad := Vector3(1.16 * r_scale, 0.96 * h_scale, 1.16 * r_scale)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", l_center, l_rad, 17, 1.26 * r_scale, rng, 0.46)

	# 4b. Cụm lá chồi non nhỏ sát chạc giữa như ảnh thực địa IMG_5329
	var inner_sprout_c := Vector3(-0.46 * r_scale, 4.42 * h_scale, 0.24 * r_scale)
	var inner_sprout_r := Vector3(0.60 * r_scale, 0.46 * h_scale, 0.60 * r_scale)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_bright", inner_sprout_c, inner_sprout_r, 6, 0.78 * r_scale, rng, 0.44)

	# 4c. 5 thùy vai vòm tầng trên nối kín hình bán cầu mượt 360°
	for si: int in range(shoulder_lobe_centers.size()):
		var s_center: Vector3 = shoulder_lobe_centers[si]
		var s_rad := Vector3(1.38 * r_scale, 1.06 * h_scale, 1.38 * r_scale)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", s_center, s_rad, 19, 1.32 * r_scale, rng, 0.44)

	# 4d. Thùy vòm nóc trung tâm khóa đỉnh đúng chiều cao 9.60m
	var crown_c := Vector3(0.02, 8.04 * h_scale, -0.02)
	var crown_r := Vector3(1.72 * r_scale, 1.08 * h_scale, 1.72 * r_scale)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", crown_c, crown_r, 26, 1.34 * r_scale, rng, 0.42)

	# 4e. Lớp chóp vòm phụ giữ độ dày đọt đỉnh (cùng shade_canopy_dense xanh rừng sâu)
	var apex_cap_c := Vector3(-0.14 * r_scale, 8.22 * h_scale, 0.10 * r_scale)
	var apex_cap_r := Vector3(1.16 * r_scale, 0.84 * h_scale, 1.16 * r_scale)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", apex_cap_c, apex_cap_r, 12, 1.18 * r_scale, rng, 0.48)

	root.add_child(b.commit("CayXaCuReBanhBonCongMesh", true))
