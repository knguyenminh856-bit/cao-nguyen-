@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bụi Nguyệt Quế / Mai Vạn Phúc Cắt Tỉa Vòm Tròn Bồn Cổng.
## TĨNH 100% (0 hoạt ảnh, 0 wind sway), 1 unit = 1 m = 32 texels, lọc Nearest.
## Tham chiếu thực địa: IMG_5323.jpg, IMG_5324.jpg, IMG_5325.jpg, IMG_5326.jpg, IMG_5327.jpg, IMG_5222.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy cụm gốc đa thân tiếp đất (min_y = 0.0), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.75, 2.10, 0.05) var bush_height: float = 1.35:
	set(v):
		bush_height = clampf(v, 0.75, 2.10)
		_queue()

@export_range(0.50, 1.45, 0.05) var canopy_radius: float = 0.95:
	set(v):
		canopy_radius = clampf(v, 0.50, 1.45)
		_queue()

@export_range(0.06, 0.24, 0.01) var trunk_radius: float = 0.12:
	set(v):
		trunk_radius = clampf(v, 0.06, 0.24)
		_queue()

@export var seed_val: int = 5323:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	# Khớp footprint_m = [1.45, 1.45] ở thông số mặc định (canopy_radius = 0.95)
	var r_foot: float = maxf(canopy_radius * 0.76316, trunk_radius * 2.8)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _dome_radius_at(u_y: float, theta: float) -> float:
	# Biên dạng vòm cầu dẹt (oblate cushion dome) đúng IMG_5323..5327:
	# - Đáy tán u_y = 0.0 (y ≈ 0.20*h): thu gọn ôm về cụm thân gỗ tạo rãnh râm gầm tự nhiên
	# - Bụng rộng nhất quanh u_y ≈ 0.42 (y ≈ 0.54*h): đạt 1.0 * canopy_radius
	# - Vòm đỉnh u_y -> 1.0 (y = 1.00*h): bo tròn mềm vai đầy đặn, không nhọn chóp
	var u: float = clampf(u_y, 0.0, 1.0)
	var base_r: float = 0.0
	if u < 0.42:
		var t_lo: float = u / 0.42
		base_r = lerpf(0.32, 1.00, sin(t_lo * PI * 0.5))
	else:
		var t_hi: float = (u - 0.42) / 0.58
		base_r = pow(maxf(0.0, 1.0 - pow(t_hi, 2.08)), 0.48)
	# Gợn cắt tỉa thủ công nhẹ ±3.2% để bụi tự nhiên như cây cắt kéo thật
	var micro_wave: float = 1.0 + 0.022 * sin(theta * 3.0 + 0.45) + 0.014 * cos(theta * 5.0 - u * 4.2)
	return base_r * micro_wave


func _add_foliage_cluster_3axis(
	b: Variant,
	foliage_key: String,
	pos: Vector3,
	dome_center: Vector3,
	dome_radii: Vector3,
	card_size: float,
	tint_col: Color,
	rng: RandomNumberGenerator,
	max_r: float,
	max_y: float,
	min_y: float,
	include_shelf: bool = true
) -> void:
	var inv_r2 := Vector3(
		1.0 / maxf(0.04, dome_radii.x * dome_radii.x),
		1.0 / maxf(0.04, dome_radii.y * dome_radii.y),
		1.0 / maxf(0.04, dome_radii.z * dome_radii.z)
	)
	var base_yaw: float = rng.randf() * TAU
	var planes: Array[Vector2] = [
		Vector2(base_yaw, deg_to_rad(14.0 + rng.randf_range(-6.0, 8.0))),
		Vector2(base_yaw + PI * 0.5, deg_to_rad(16.0 + rng.randf_range(-6.0, 8.0))),
	]
	if include_shelf:
		planes.append(Vector2(base_yaw + PI * 0.25, deg_to_rad(46.0 + rng.randf_range(-10.0, 12.0))))

	var p_count: int = planes.size()
	for p_idx: int in range(p_count):
		var yp: Vector2 = planes[p_idx]
		var yaw: float = yp.x
		var pitch: float = yp.y
		var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
		var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
		var up_ax: Vector3 = fwd.cross(right_ax).normalized()
		var bas := Basis(right_ax, up_ax, fwd)

		var hs: float = card_size * (0.46 if p_idx == 2 else 0.50)
		var cell: int = rng.randi_range(0, 7)
		var u0: float = float(cell) / 8.0
		var u1: float = float(cell + 1) / 8.0
		var flip_u: bool = rng.randf() < 0.5
		var ua: float = u1 if flip_u else u0
		var ub: float = u0 if flip_u else u1

		var corners: Array[Vector3] = [
			Vector3(-hs, -hs, 0.0),
			Vector3(hs, -hs, 0.0),
			Vector3(hs, hs, 0.0),
			Vector3(-hs, hs, 0.0),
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
			q.y = clampf(q.y, min_y, max_y)
			var q_xz_len: float = sqrt(q.x * q.x + q.z * q.z)
			if q_xz_len > max_r and q_xz_len > 1e-5:
				var sc: float = max_r / q_xz_len
				q.x *= sc
				q.z *= sc
			pts.append(q)

			var rel: Vector3 = q - dome_center
			var sph_n := Vector3(rel.x * inv_r2.x, rel.y * inv_r2.y, rel.z * inv_r2.z)
			if sph_n.length_squared() < 1e-6:
				sph_n = Vector3.UP
			else:
				sph_n = sph_n.normalized()
			var final_n: Vector3 = (sph_n * 0.90 + fwd * 0.10).normalized()
			nrms.append(final_n)

			var v_bias: float = clampf(0.92 + sph_n.y * 0.10, 0.78, 1.04)
			var vc := Color(
				clampf(tint_col.r * v_bias, 0.25, 1.08),
				clampf(tint_col.g * v_bias, 0.30, 1.12),
				clampf(tint_col.b * v_bias, 0.22, 0.92)
			)
			cols.append(vc)

		b.tri(foliage_key, [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
		b.tri(foliage_key, [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


func _add_root_toe(
	b: Variant,
	mat_key: String,
	start_xz: Vector2,
	ang: float,
	r_len: float,
	half_w0: float,
	flare_h: float,
	lo: Color,
	hi: Color
) -> void:
	var dir2 := Vector2(cos(ang), sin(ang))
	var perp2 := Vector2(-dir2.y, dir2.x)
	var segs: int = 4
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_top := Vector3.ZERO
	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var dist: float = r_len * t
		var hw: float = lerpf(half_w0, 0.009, pow(t, 0.80))
		var cy: float = maxf(0.006, flare_h * pow(1.0 - t, 1.65))
		var cx: float = start_xz.x + dir2.x * dist
		var cz: float = start_xz.y + dir2.y * dist
		var cur_l := Vector3(cx - perp2.x * hw, 0.0, cz - perp2.y * hw)
		var cur_r := Vector3(cx + perp2.x * hw, 0.0, cz + perp2.y * hw)
		var cur_top := Vector3(cx, cy, cz)
		if s > 0:
			var c_top: Color = lo.lerp(hi, 0.45 * (1.0 - t))
			var n_l: Vector3 = (cur_top - prev_top).cross(prev_l - prev_top).normalized()
			if n_l.dot(Vector3(-perp2.x, 0.5, -perp2.y)) < 0.0:
				n_l = -n_l
			var n_r: Vector3 = (prev_r - prev_top).cross(cur_top - prev_top).normalized()
			if n_r.dot(Vector3(perp2.x, 0.5, perp2.y)) < 0.0:
				n_r = -n_r
			b.quad(mat_key, prev_l, cur_l, cur_top, prev_top, n_l, lo, c_top)
			b.quad(mat_key, prev_r, prev_top, cur_top, cur_r, n_r, lo, c_top)
			# Kín đáy 100% tại y = 0.0 (Vector3.DOWN)
			b.quad(mat_key, prev_l, prev_r, cur_r, cur_l, Vector3.DOWN, lo, lo)
			if s == segs:
				var n_tip := Vector3(dir2.x, 0.3, dir2.y).normalized()
				b.tri(mat_key, [cur_l, cur_r, cur_top], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_top])
		prev_l = cur_l
		prev_r = cur_r
		prev_top = cur_top


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["shrub_trimmed"])

	# 1. Hiệu chỉnh cục bộ vật liệu vỏ bụi Nguyệt Quế khớp 4-tone SPEC_ITEMS (#292323 .. #82736a)
	var bark_mat: ShaderMaterial = b.mats["bark_rough_grey"]
	bark_mat.set_shader_parameter("c0", Color.html("#292323"))
	bark_mat.set_shader_parameter("c1", Color.html("#453b38"))
	bark_mat.set_shader_parameter("c2", Color.html("#635650"))
	bark_mat.set_shader_parameter("c3", Color.html("#82736a"))
	bark_mat.set_shader_parameter("rough", 0.88)
	bark_mat.set_shader_parameter("spec", 0.14)
	bark_mat.set_shader_parameter("bump", 0.78)
	bark_mat.set_shader_parameter("moss", 0.06)

	# Hiệu chỉnh cục bộ tán lá cắt tỉa `shrub_trimmed` (lá nhỏ bóng xanh đậm -> đọt xanh cốm, ACES-safe không cháy -Z)
	var leaf_mat: ShaderMaterial = b.mats["shrub_trimmed"]
	leaf_mat.set_shader_parameter("tint", Color(0.76, 0.84, 0.72))
	leaf_mat.set_shader_parameter("rough", 0.66)
	leaf_mat.set_shader_parameter("spec", 0.18)
	leaf_mat.set_shader_parameter("translucent", Color(0.15, 0.26, 0.08))

	var h: float = bush_height
	var cr: float = canopy_radius
	var tr: float = trunk_radius
	var lo_bark := Color(0.68, 0.64, 0.66)
	var hi_bark := Color(0.94, 0.90, 0.86)

	# 2. Cụm gốc đa thân sát đất (y = 0.0 .. 0.24*h) + cành chẻ hình bình hoa nâng đỡ vòm tán
	# Cổ gốc trung tâm hàn phẳng đáy y = 0.000 (cap_bottom = true)
	var collar_prof: Array[Vector2] = [
		Vector2(tr * 0.96, 0.0),
		Vector2(tr * 0.90, 0.045),
		Vector2(tr * 0.74, 0.105),
		Vector2(tr * 0.42, 0.155),
	]
	FloraPalette.add_revolved_profile(b, "bark_rough_grey", Vector3.ZERO, collar_prof, 10, true, true, lo_bark, hi_bark)

	# 5 rễ chân ngắn bám đất tại y = 0.000 (đáy kín Vector3.DOWN)
	for r_i: int in range(5):
		var r_ang: float = TAU * float(r_i) / 5.0 + 0.28 + rng.randf_range(-0.18, 0.18)
		_add_root_toe(
			b,
			"bark_rough_grey",
			Vector2(cos(r_ang), sin(r_ang)) * (tr * 0.48),
			r_ang,
			tr * rng.randf_range(0.85, 1.25),
			tr * 0.24,
			0.048,
			lo_bark,
			hi_bark
		)

	# 9 thân chính cụm bụi mọc chụm từ y = 0.000 (ground-locked cap_start = true) tỏa vòm chữ V nâng đỡ tán
	var stem_count: int = 9
	for s_i: int in range(stem_count):
		var is_center: bool = (s_i == 0)
		var ang: float = TAU * float(s_i - 1) / float(stem_count - 1) + 0.20 + rng.randf_range(-0.14, 0.14)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var base_r_off: float = 0.012 if is_center else (tr * rng.randf_range(0.45, 0.88))
		var stem_r0: float = tr * (0.28 if is_center else rng.randf_range(0.19, 0.27))
		var stem_reach: float = cr * (0.10 if is_center else rng.randf_range(0.34, 0.46))
		var stem_top_y: float = h * (0.58 if is_center else rng.randf_range(0.46, 0.56))

		var p0 := Vector3(dir_xz.x * base_r_off, 0.0, dir_xz.z * base_r_off)
		var p1 := Vector3(dir_xz.x * base_r_off, 0.048, dir_xz.z * base_r_off)
		var p2: Vector3 = p1 + dir_xz * (stem_reach * 0.30) + Vector3(0.0, stem_top_y * 0.30, 0.0)
		var p3: Vector3 = p1 + dir_xz * (stem_reach * 0.68) + Vector3(0.0, stem_top_y * 0.66, 0.0)
		var p4: Vector3 = p1 + dir_xz * stem_reach + Vector3(0.0, stem_top_y - 0.048, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p0, p1, p2, p3, p4],
			[stem_r0 * 1.12, stem_r0, stem_r0 * 0.78, stem_r0 * 0.54, maxf(0.008, stem_r0 * 0.30)],
			6,
			lo_bark,
			hi_bark,
			true,
			true
		)

		# Mỗi thân chẻ 2 nhánh phụ vươn vào lòng gầm tán (nhìn từ view_low_detail -8° cực thật)
		if not is_center:
			for sub_sign: float in [-1.0, 1.0]:
				var sub_ang: float = ang + sub_sign * rng.randf_range(0.32, 0.56)
				var sub_dir := Vector3(cos(sub_ang), 0.0, sin(sub_ang))
				var sub_len: float = cr * rng.randf_range(0.24, 0.36)
				var sub_rise: float = h * rng.randf_range(0.16, 0.28)
				var p_sub_start: Vector3 = p2.lerp(p3, 0.45)
				var p_sub_mid: Vector3 = p_sub_start + sub_dir * (sub_len * 0.52) + Vector3(0.0, sub_rise * 0.55, 0.0)
				var p_sub_end: Vector3 = p_sub_start + sub_dir * sub_len + Vector3(0.0, sub_rise, 0.0)
				FloraPalette.add_branch_chain(
					b,
					"bark_rough_grey",
					[p_sub_start, p_sub_mid, p_sub_end],
					[stem_r0 * 0.46, stem_r0 * 0.28, 0.007],
					5,
					lo_bark,
					hi_bark,
					false,
					true
				)

	# 3. Khối tán lá vòm cầu dẹt cắt tỉa mịn (`shrub_trimmed`, rộng ~1.90m, cao ~1.35m)
	var y_skirt: float = h * 0.185
	var y_span: float = h - y_skirt
	var dome_center := Vector3(0.0, y_skirt + y_span * 0.44, 0.0)
	var dome_radii := Vector3(cr, y_span * 0.56, cr)

	# 3A. Lõi tán đặc trung tâm bằng helper chuẩn FloraPalette.add_trimmed_bush_mass("dome")
	FloraPalette.add_trimmed_bush_mass(
		b,
		"shrub_trimmed",
		Vector3(0.0, y_skirt + y_span * 0.36, 0.0),
		Vector3(cr * 0.68, y_span * 0.50, cr * 0.68),
		"dome",
		44,
		minf(cr * 0.34, 0.33),
		rng
	)

	# 3B. Lớp gầm tán râm mát (underside belly skirt) kín kẽ tuyệt đối cho góc chụp -8° (`view_low_detail`)
	var under_count: int = 32
	for u_i: int in range(under_count):
		var fi: float = (float(u_i) + 0.5) / float(under_count)
		var theta: float = float(u_i) * 2.39996323 + rng.randf_range(-0.18, 0.18)
		var u_y: float = lerpf(0.02, 0.28, fi)
		var r_env: float = _dome_radius_at(u_y, theta) * cr
		var card_s: float = clampf(cr * rng.randf_range(0.28, 0.34), 0.20, 0.34)
		var shell_r: float = maxf(0.14, (r_env - card_s * 0.38) * rng.randf_range(0.68, 0.96))
		var py: float = y_skirt + u_y * y_span
		var pos := Vector3(cos(theta) * shell_r, py, sin(theta) * shell_r)
		# Xanh lục sẫm râm bóng ở bụng dưới
		var col_under := Color(0.50, 0.62, 0.54).lerp(Color(0.64, 0.78, 0.62), fi)
		_add_foliage_cluster_3axis(
			b,
			"shrub_trimmed",
			pos,
			dome_center,
			dome_radii,
			card_s,
			col_under,
			rng,
			cr * 0.985,
			h * 0.995,
			y_skirt * 0.78,
			true
		)

	# 3C. Lớp vỏ vòm chính (Fibonacci oblate dome shell) — chuyển sắc từ xanh đậm dưới -> xanh tươi giữa -> đọt cốm sáng trên đỉnh
	var shell_count: int = 136
	for s_idx: int in range(shell_count):
		var fi: float = (float(s_idx) + 0.5) / float(shell_count)
		var u_y: float = pow(fi, 0.88)
		var theta: float = float(s_idx) * 2.39996323 + rng.randf_range(-0.14, 0.14)
		var r_env: float = _dome_radius_at(u_y, theta) * cr
		var card_s: float = clampf(cr * lerpf(0.32, 0.25, u_y) * rng.randf_range(0.92, 1.06), 0.19, 0.34)
		var radial_margin: float = card_s * 0.36
		var r_place: float = maxf(0.0, r_env - radial_margin) * rng.randf_range(0.86, 1.00)
		var py: float = y_skirt + u_y * (y_span - card_s * 0.38)
		var pos := Vector3(cos(theta) * r_place, py, sin(theta) * r_place)

		# Gradient màu lá đặc trưng IMG_5323..5327:
		# dưới đậm xanh rêu (#153022..#255733) -> giữa xanh lục bóng (#438544) -> đỉnh đọt xanh cốm bắt nắng (#74b856)
		var col_dark := Color(0.50, 0.64, 0.52)
		var col_mid := Color(0.72, 0.86, 0.64)
		var col_lime := Color(0.86, 0.96, 0.56)
		var c_grad: Color = col_dark.lerp(col_mid, clampf(u_y / 0.55, 0.0, 1.0)) if u_y < 0.55 else col_mid.lerp(col_lime, clampf((u_y - 0.55) / 0.45, 0.0, 1.0))
		# Chênh sáng hướng nắng nhẹ theo hướng khóa (-X, +Y, -Z) nhưng kiểm soát chặt không cháy mặt sau
		var n_hint := Vector3(cos(theta) * 0.75, u_y * 0.95 - 0.15, sin(theta) * 0.75).normalized()
		var sun_w: float = clampf(n_hint.dot(Vector3(-0.28, 0.88, 0.38)) * 0.06 + 0.96, 0.88, 1.02)
		var c_final := Color(c_grad.r * sun_w, c_grad.g * sun_w, c_grad.b * sun_w)

		_add_foliage_cluster_3axis(
			b,
			"shrub_trimmed",
			pos,
			dome_center,
			dome_radii,
			card_s,
			c_final,
			rng,
			cr * 0.99,
			h,
			y_skirt * 0.82,
			true
		)

	# 3D. Lớp chồi đọt lá non xanh cốm trên vai & chóp vòm (tạo bề mặt lá nhỏ cắt tỉa rậm rạp bắt nắng như IMG_5326/5327)
	var shoot_count: int = 36
	for sh_i: int in range(shoot_count):
		var fi: float = (float(sh_i) + 0.5) / float(shoot_count)
		var u_y: float = lerpf(0.56, 0.99, pow(fi, 0.78))
		var theta: float = float(sh_i) * 2.39996323 + 1.15 + rng.randf_range(-0.16, 0.16)
		var r_env: float = _dome_radius_at(u_y, theta) * cr
		var card_s: float = clampf(cr * rng.randf_range(0.18, 0.23), 0.15, 0.23)
		var r_place: float = maxf(0.0, r_env - card_s * 0.40) * rng.randf_range(0.84, 0.96)
		var py: float = y_skirt + u_y * (y_span - card_s * 0.34)
		var pos := Vector3(cos(theta) * r_place, py, sin(theta) * r_place)
		var shoot_tint := Color(0.86, 0.98, 0.54).lerp(Color(0.92, 1.02, 0.58), rng.randf())
		_add_foliage_cluster_3axis(
			b,
			"shrub_trimmed",
			pos,
			dome_center,
			dome_radii,
			card_s,
			shoot_tint,
			rng,
			cr * 0.98,
			h,
			y_skirt,
			false
		)

	# 3E. Vài chồi lá gốc nhỏ ôm lác đác quanh chân bụi (y = 0.11..0.28m, chừa thoáng mặt +Z/-Z để đọc rõ cụm thân đa gốc đúng IMG_5323)
	var basal_angles: Array[float] = [0.52, 1.18, 2.25, 2.88, 3.82, 4.95, 5.72]
	for b_i: int in range(basal_angles.size()):
		var ang_b: float = basal_angles[b_i] + rng.randf_range(-0.12, 0.12)
		var r_b: float = tr * rng.randf_range(1.25, 2.20)
		var py_b: float = h * rng.randf_range(0.11, 0.20)
		var pos_b := Vector3(cos(ang_b) * r_b, py_b, sin(ang_b) * r_b)
		var card_b: float = clampf(cr * rng.randf_range(0.15, 0.19), 0.12, 0.19)
		_add_foliage_cluster_3axis(
			b,
			"shrub_trimmed",
			pos_b,
			dome_center,
			dome_radii,
			card_b,
			Color(0.52, 0.66, 0.52),
			rng,
			cr * 0.55,
			h * 0.40,
			0.045,
			false
		)

	root.add_child(b.commit("BuiNguyetQueCatTiaTronMesh", true))
