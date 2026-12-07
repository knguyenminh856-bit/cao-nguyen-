@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Sao Đen Bóng Mát Thân Thẳng Bồn Sân Trước (Hopea odorata).
## TĨNH 100% (0 hoạt ảnh, 0 wind sway), 1 unit = 1 m = 32 texels, lọc Nearest.
## Tham chiếu thực địa: IMG_5319.jpg, IMG_5320.jpg, IMG_5321.jpg, IMG_5322.jpg, IMG_5286.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt chính diện đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(5.0, 12.5, 0.1) var tree_height: float = 8.80:
	set(v):
		tree_height = clampf(v, 5.0, 12.5)
		_queue()

@export_range(1.8, 5.0, 0.1) var canopy_radius: float = 3.30:
	set(v):
		canopy_radius = clampf(v, 1.8, 5.0)
		_queue()

@export_range(0.12, 0.42, 0.01) var trunk_radius: float = 0.20:
	set(v):
		trunk_radius = clampf(v, 0.12, 0.42)
		_queue()

@export var seed_val: int = 5319:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 3.5, 0.70)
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
	# Giữ đoạn chân 0..0.48m thẳng đứng tuyệt đối để mặt đáy thân phẳng tại y = 0.000
	var y_val: float = height * t_h
	if y_val <= 0.48:
		return Vector3(0.0, y_val, 0.0)
	var k: float = clampf((y_val - 0.48) / maxf(0.1, height - 0.48), 0.0, 1.0)
	var sway_x: float = sin(k * PI * 1.15) * 0.040
	var sway_z: float = -sin(k * PI * 0.85) * 0.026
	return Vector3(sway_x, y_val, sway_z)


func _add_root_ribbon(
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
	# Rễ chân nơm tiết diện vòm 5 điểm (đáy phẳng y = 0.0 kín tuyệt đối Vector3.DOWN, thân rễ bo tròn tự nhiên)
	var prev_ring: Array[Vector3] = []
	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * sin(t * PI * 0.90)
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)
		var dist: float = r_len * pow(t, 0.94)
		var half_w: float = lerpf(start_half_w, end_half_w, pow(t, 0.76))
		var crest_y: float = maxf(0.008, flare_h * pow(1.0 - t, 1.65) + (1.0 - t) * 0.024)
		var sh_y: float = crest_y * 0.65
		var sh_w: float = half_w * 0.74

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
			var c_mid: Color = lo.lerp(hi, 0.30 + 0.42 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.50 + 0.40 * (1.0 - t))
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

			# Mặt đáy kín hoàn toàn tại y = 0.0 (Vector3.DOWN)
			b.quad(mat_key, prev_ring[0], prev_ring[4], cur_ring[4], cur_ring[0], Vector3.DOWN, lo, lo)

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.35, dir2.y).normalized()
				var tip_c := Vector3(cx, crest_y * 0.30, cz)
				for k: int in range(4):
					b.tri(mat_key, [tip_c, cur_ring[k], cur_ring[k + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_mid])
				b.tri(mat_key, [tip_c, cur_ring[4], cur_ring[0]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, lo])

		prev_ring = cur_ring


func _add_organic_buttress_roots(
	b: Variant,
	mat_key: String,
	trunk_r: float,
	root_count: int,
	spread_r: float,
	flare_h: float,
	rng: RandomNumberGenerator,
	lo: Color,
	hi: Color
) -> void:
	for i: int in range(root_count):
		var base_ang: float = TAU * float(i) / float(root_count) + 0.34 + rng.randf_range(-0.18, 0.18)
		var r_len: float = spread_r * rng.randf_range(0.84, 1.14)
		var r_h: float = flare_h * rng.randf_range(0.86, 1.12)
		var bend: float = rng.randf_range(-0.36, 0.36)
		var start_dir := Vector2(cos(base_ang), sin(base_ang))
		var start_xz: Vector2 = start_dir * (trunk_r * 0.38)
		_add_root_ribbon(
			b,
			mat_key,
			start_xz,
			base_ang,
			r_len + trunk_r * 0.62,
			trunk_r * 0.64,
			0.020,
			r_h,
			bend,
			6,
			lo,
			hi
		)

		# Nhánh rễ con chẻ nhẹ ở 2 rễ chính tạo gốc tự nhiên giống IMG_5321 / IMG_5322 (kín đáy y=0.0)
		if i == 0 or i == 2:
			var fork_ang: float = base_ang + (0.44 if i == 0 else -0.44)
			var mid_dist: float = (r_len + trunk_r * 0.62) * 0.42
			var mid_ang: float = base_ang + bend * sin(0.42 * PI * 0.90)
			var fork_start: Vector2 = start_xz + Vector2(cos(mid_ang), sin(mid_ang)) * mid_dist
			_add_root_ribbon(
				b,
				mat_key,
				fork_start,
				fork_ang,
				r_len * 0.46,
				trunk_r * 0.28,
				0.014,
				r_h * 0.30,
				rng.randf_range(-0.22, 0.22),
				4,
				lo,
				hi
			)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["shade_canopy_dense"])

	# Tinh chỉnh cục bộ vật liệu vỏ Sao Đen chuẩn 4-tone SPEC_ITEMS (#221d21 .. #756863)
	var bark_mat: ShaderMaterial = b.mats["bark_rough_grey"]
	bark_mat.set_shader_parameter("c0", Color.html("#221d21"))
	bark_mat.set_shader_parameter("c1", Color.html("#3a3234"))
	bark_mat.set_shader_parameter("c2", Color.html("#564b4a"))
	bark_mat.set_shader_parameter("c3", Color.html("#756863"))
	bark_mat.set_shader_parameter("bump", 1.08)
	bark_mat.set_shader_parameter("moss", 0.08)

	# Tinh chỉnh cục bộ tán lá Sao Đen xanh rừng đậm mịn sát IMG_5319..5322 (#132922..#599652), hết vàng chói góc lưng (-Z)
	var leaf_mat: ShaderMaterial = b.mats["shade_canopy_dense"]
	leaf_mat.set_shader_parameter("tint", Color(0.68, 0.78, 0.72))
	leaf_mat.set_shader_parameter("rough", 0.84)
	leaf_mat.set_shader_parameter("spec", 0.10)
	leaf_mat.set_shader_parameter("translucent", Color(0.14, 0.25, 0.09))

	var lo_bark := Color(0.76, 0.72, 0.73)
	var hi_bark := Color(0.96, 0.93, 0.90)
	var h: float = tree_height
	var cr: float = canopy_radius
	var tr: float = trunk_radius

	# 1. Bộ 5 rễ chân nơm bo tròn kèm 2 nhánh rễ con bám đất y = 0.0 .. 0.36m (kín đáy Vector3.DOWN)
	var root_flare_h: float = clampf(h * 0.041, 0.30, 0.38)
	var root_spread: float = clampf(tr * 2.50, 0.44, 0.60)
	_add_organic_buttress_roots(b, "bark_rough_grey", tr * 1.08, 5, root_spread, root_flare_h, rng, lo_bark, hi_bark)

	# 2. Thân chính thẳng đứng xuyên tâm (excurrent leader) từ y = 0.0 đến y = 0.79 * h (~6.95m)
	# Đoạn chân (y = 0.0 -> 0.46m) thẳng đứng tuyệt đối + cổ gốc loe mượt -> min_y == 0.000 chính xác
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.16, 0.0),
		Vector3(0.0, 0.46, 0.0),
		_trunk_point_at(0.13, h),
		_trunk_point_at(0.24, h),
		_trunk_point_at(0.37, h),
		_trunk_point_at(0.51, h),
		_trunk_point_at(0.65, h),
		_trunk_point_at(0.79, h),
	]
	var trunk_rads: Array = [
		tr * 1.46,
		tr * 1.24,
		tr * 1.06,
		tr * 0.98,
		tr * 0.91,
		tr * 0.75,
		tr * 0.57,
		tr * 0.39,
		tr * 0.21,
	]
	FloraPalette.add_branch_chain(b, "bark_rough_grey", trunk_pts, trunk_rads, 10, lo_bark, hi_bark, true, true)

	# 3. Tầng 1 — 5 cành chính dưới (xuất phát so le y = 2.10..2.65m), uốn cong tự nhiên nâng váy tán rộng
	# Góc cành bố trí chừa khe thoáng tự nhiên phía +Z (chính diện) để thấy rõ cổ thân & chạc chữ V như IMG_5319/5321
	var low_angles: Array[float] = [0.34, 1.54, 2.86, 4.12, 5.40]
	var low_start_ts: Array[float] = [0.240, 0.266, 0.248, 0.278, 0.256]
	for i: int in range(low_angles.size()):
		var ang: float = low_angles[i] + rng.randf_range(-0.07, 0.07)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var p_base: Vector3 = _trunk_point_at(low_start_ts[i], h)
		var reach: float = cr * rng.randf_range(0.57, 0.64)
		var end_y: float = h * rng.randf_range(0.415, 0.480)
		var dy: float = end_y - p_base.y
		var p_k1: Vector3 = p_base + dir_xz * (reach * 0.34) + Vector3(0.0, dy * 0.44, 0.0)
		var p_k2: Vector3 = p_base + dir_xz * (reach * 0.70) + Vector3(0.0, dy * 0.78, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.06, 0.0), p_k1, p_k2, p_tip],
			[tr * 0.48, tr * 0.34, tr * 0.21, tr * 0.11],
			7,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ chẻ ngang đỡ váy tán ngoài rủ mềm (chừa khoảng thoáng nhẹ phía trước +Z tại i == 1)
		var sub_sign: float = 1.0 if i % 2 == 0 else -1.0
		var sub_ang: float = ang + sub_sign * 0.52
		var sub_dir := Vector3(cos(sub_ang), 0.0, sin(sub_ang))
		var p_sub_mid: Vector3 = p_k1 + sub_dir * (reach * 0.28) + Vector3(0.0, dy * 0.18, 0.0)
		var p_sub_tip: Vector3 = p_k1 + sub_dir * (reach * 0.56) + Vector3(0.0, dy * 0.16, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_k1, p_sub_mid, p_sub_tip],
			[tr * 0.24, tr * 0.15, tr * 0.08],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ thứ hai phía đối diện tạo kết cấu cành sâu khi nhìn ngước gầm (view_low_detail)
		var sub2_ang: float = ang - sub_sign * 0.44
		var sub2_dir := Vector3(cos(sub2_ang), 0.0, sin(sub2_ang))
		var p_sub2_tip: Vector3 = p_k2 + sub2_dir * (reach * 0.32) + Vector3(0.0, dy * 0.22, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_k2, p_sub2_tip],
			[tr * 0.17, tr * 0.07],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		var front_lift: float = 0.20 if (i == 1) else 0.06
		var low_lobe_r := Vector3(cr * 0.30, h * 0.105, cr * 0.30)
		var low_c: Vector3 = p_tip + Vector3(0.0, front_lift, 0.0)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", low_c, low_lobe_r, 15, 1.18, rng, 0.45)

		var skirt_drop: float = 0.08 if (i == 1) else (-0.16 if (i % 2 == 0) else -0.04)
		var skirt_r := Vector3(cr * 0.24, h * 0.085, cr * 0.24)
		var skirt_c: Vector3 = p_sub_tip + Vector3(0.0, skirt_drop, 0.0)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", skirt_c, skirt_r, 11, 1.04, rng, 0.48)

	# 4. Tầng 2 — 5 cành bụng giữa xen kẽ chính giữa khe tầng 1 (triệt vết khuyết hông +X)
	var mid_angles: Array[float] = [0.94, 2.20, 3.49, 4.76, 6.02]
	for i: int in range(mid_angles.size()):
		var ang: float = mid_angles[i] + rng.randf_range(-0.07, 0.07)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var start_t: float = 0.375 + float(i % 3) * 0.028
		var p_base: Vector3 = _trunk_point_at(start_t, h)
		var reach: float = cr * rng.randf_range(0.50, 0.56)
		var end_y: float = h * rng.randf_range(0.555, 0.625)
		var dy: float = end_y - p_base.y
		var p_mid: Vector3 = p_base + dir_xz * (reach * 0.50) + Vector3(0.0, dy * 0.56, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.05, 0.0), p_mid, p_tip],
			[tr * 0.35, tr * 0.22, tr * 0.10],
			7,
			lo_bark,
			hi_bark,
			false,
			true
		)

		var mid_lobe_r := Vector3(cr * 0.31, h * 0.114, cr * 0.31)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", p_tip + Vector3(0.0, 0.10, 0.0), mid_lobe_r, 15, 1.20, rng, 0.44)

	# Lõi tán trung tâm khoá kín khối giữa (giữ thoáng vùng dưới y < 3.2m để đọc rõ chạc cành)
	var core_c: Vector3 = _trunk_point_at(0.56, h)
	var core_r := Vector3(cr * 0.40, h * 0.145, cr * 0.40)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", core_c, core_r, 16, 1.22, rng, 0.36)

	# 5. Tầng 3 — 5 cành vai trên nối tròn đều thân tháp bầu dục sang đỉnh vòm
	var sh_angles: Array[float] = [0.44, 1.70, 2.96, 4.22, 5.48]
	for i: int in range(sh_angles.size()):
		var ang: float = sh_angles[i] + rng.randf_range(-0.08, 0.08)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var start_t: float = 0.53 + float(i % 3) * 0.030
		var p_base: Vector3 = _trunk_point_at(start_t, h)
		var reach: float = cr * rng.randf_range(0.36, 0.43)
		var end_y: float = h * rng.randf_range(0.715, 0.775)
		var dy: float = end_y - p_base.y
		var p_mid: Vector3 = p_base + dir_xz * (reach * 0.52) + Vector3(0.0, dy * 0.58, 0.0)
		var p_tip: Vector3 = p_base + dir_xz * reach + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_base - Vector3(0.0, 0.04, 0.0), p_mid, p_tip],
			[tr * 0.25, tr * 0.16, tr * 0.075],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		var sh_lobe_r := Vector3(cr * 0.275, h * 0.104, cr * 0.275)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", p_tip + Vector3(0.0, 0.10, 0.0), sh_lobe_r, 14, 1.12, rng, 0.44)

	# 6. Tầng 4 — Đỉnh vòm tháp bầu dục đa chỏm hữu cơ sát IMG_5319/5321 (bỏ đỉnh nhọn tam giác, khóa chuẩn cao ~8.80m)
	var apex_base: Vector3 = _trunk_point_at(0.77, h)
	var apex_tip: Vector3 = apex_base + Vector3(0.02, h * 0.10, -0.02)
	FloraPalette.add_branch_chain(
		b,
		"bark_rough_grey",
		[apex_base - Vector3(0.0, 0.08, 0.0), apex_tip],
		[tr * 0.20, tr * 0.07],
		6,
		lo_bark,
		hi_bark,
		false,
		true
	)

	# 3 chỏm đỉnh hữu cơ xếp vòm tròn bầu (lệch độ cao ~0.22m tạo đỉnh tự nhiên như cây thật)
	var crown_angles: Array[float] = [0.65, 2.75, 4.82]
	var crown_ys: Array[float] = [0.878, 0.858, 0.870]
	var crown_rs: Array[float] = [0.21, 0.24, 0.22]
	for k: int in range(crown_angles.size()):
		var ang_c: float = crown_angles[k] + rng.randf_range(-0.10, 0.10)
		var r_c: float = cr * crown_rs[k]
		var c_pos := Vector3(cos(ang_c) * r_c, h * crown_ys[k], sin(ang_c) * r_c)
		var c_rad := Vector3(cr * 0.225, h * 0.070, cr * 0.225)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", c_pos, c_rad, 12, 0.94, rng, 0.45)

	# Chỏm trung tâm khoá kín đỉnh vòm tại cao độ chuẩn ~8.80m
	var peak_center := Vector3(-0.06, h * 0.888, 0.04)
	var peak_r := Vector3(cr * 0.19, h * 0.064, cr * 0.19)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", peak_center, peak_r, 11, 0.88, rng, 0.44)

	root.add_child(b.commit("CaySaoDenBongMatMesh", true))
