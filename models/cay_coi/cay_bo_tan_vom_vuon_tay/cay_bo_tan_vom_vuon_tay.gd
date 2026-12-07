@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Bơ / Cây Ăn Quả Tán Vòm Thấp Vườn Tây (Persea americana).
## TĨNH 100% (0 hoạt ảnh, 0 wind sway), 1 unit = 1 m = 32 texels, lọc Nearest.
## Tham chiếu thực địa: IMG_5369.jpg, IMG_5370.jpg, IMG_5371.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt chính diện đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(2.6, 6.2, 0.1) var tree_height: float = 4.20:
	set(v):
		tree_height = clampf(v, 2.6, 6.2)
		_queue()

@export_range(1.3, 3.4, 0.1) var canopy_radius: float = 2.20:
	set(v):
		canopy_radius = clampf(v, 1.3, 3.4)
		_queue()

@export_range(0.09, 0.26, 0.01) var trunk_radius: float = 0.14:
	set(v):
		trunk_radius = clampf(v, 0.09, 0.26)
		_queue()

@export var seed_val: int = 5370:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 3.9, 0.55)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _add_root_flare_ridge(
	b: Variant,
	mat_key: String,
	base_ang: float,
	trunk_r: float,
	r_len: float,
	flare_h: float,
	bend: float,
	lo: Color,
	hi: Color
) -> void:
	# Múi rễ cổ gốc bo tròn tiếp đất kín đáy 100% tại y = 0.0 (Vector3.DOWN)
	var segs: int = 5
	var start_dir := Vector2(cos(base_ang), sin(base_ang))
	var start_xz: Vector2 = start_dir * (trunk_r * 0.42)
	var prev_ring: Array[Vector3] = []

	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * sin(t * PI * 0.85)
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)
		var dist: float = (r_len + trunk_r * 0.58) * pow(t, 0.92)
		var half_w: float = lerpf(trunk_r * 0.52, 0.016, pow(t, 0.78))
		var crest_y: float = maxf(0.008, flare_h * pow(1.0 - t, 1.75) + (1.0 - t) * 0.018)
		var sh_y: float = crest_y * 0.62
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
			var c_mid: Color = lo.lerp(hi, 0.28 + 0.40 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.48 + 0.36 * (1.0 - t))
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

			# Hàn kín đáy mặt tiếp đất tại y = 0.0
			b.quad(mat_key, prev_ring[0], prev_ring[4], cur_ring[4], cur_ring[0], Vector3.DOWN, lo, lo)

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.35, dir2.y).normalized()
				var tip_c := Vector3(cx, crest_y * 0.30, cz)
				for k: int in range(4):
					b.tri(mat_key, [tip_c, cur_ring[k], cur_ring[k + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_mid])
				b.tri(mat_key, [tip_c, cur_ring[4], cur_ring[0]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, lo])

		prev_ring = cur_ring


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["shade_canopy_dense"])

	# Tinh chỉnh cục bộ vỏ nâu sẫm sần chuẩn 4-tone SPEC_ITEMS (#241e20 .. #786760)
	var bark_mat: ShaderMaterial = b.mats["bark_rough_grey"]
	bark_mat.set_shader_parameter("c0", Color.html("#241e20"))
	bark_mat.set_shader_parameter("c1", Color.html("#3d3333"))
	bark_mat.set_shader_parameter("c2", Color.html("#594b48"))
	bark_mat.set_shader_parameter("c3", Color.html("#786760"))
	bark_mat.set_shader_parameter("rough", 0.88)
	bark_mat.set_shader_parameter("spec", 0.14)
	bark_mat.set_shader_parameter("bump", 0.96)
	bark_mat.set_shader_parameter("moss", 0.06)

	# Tinh chỉnh cục bộ tán lá Bơ xanh lục thẫm chuẩn IMG_5369..5371 (#132921 .. #56934d), chống cháy bạc góc lưng -Z
	var leaf_mat: ShaderMaterial = b.mats["shade_canopy_dense"]
	leaf_mat.set_shader_parameter("tint", Color(0.58, 0.72, 0.64))
	leaf_mat.set_shader_parameter("rough", 0.84)
	leaf_mat.set_shader_parameter("spec", 0.09)
	leaf_mat.set_shader_parameter("translucent", Color(0.11, 0.20, 0.08))

	var lo_bark := Color(0.74, 0.70, 0.71)
	var hi_bark := Color(0.95, 0.92, 0.88)
	var h: float = tree_height
	var cr: float = canopy_radius
	var tr: float = trunk_radius

	# 1. Cổ gốc loe nhẹ kèm 5 múi rễ thấp bám đất y = 0.0 (kín đáy hoàn toàn)
	var root_count: int = 5
	for ri: int in range(root_count):
		var r_ang: float = TAU * float(ri) / float(root_count) + 0.42 + rng.randf_range(-0.18, 0.18)
		var r_len: float = tr * rng.randf_range(1.65, 2.35)
		var r_h: float = clampf(h * 0.052, 0.16, 0.24) * rng.randf_range(0.86, 1.12)
		_add_root_flare_ridge(b, "bark_rough_grey", r_ang, tr, r_len, r_h, rng.randf_range(-0.24, 0.24), lo_bark, hi_bark)

	# 2. Thân gốc thấp chắc khỏe y = 0.0 .. 0.38m (thẳng đứng từ đáy -> AABB.position.y == 0.000)
	var fork_y: float = h * (0.38 / 4.20)
	var fork_pt := Vector3(0.0, fork_y, 0.0)
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, fork_y * 0.34, 0.0),
		Vector3(0.0, fork_y * 0.72, 0.0),
		Vector3(0.0, fork_y + 0.05, 0.0),
	]
	var trunk_rads: Array = [
		tr * 1.24,
		tr * 1.08,
		tr * 1.00,
		tr * 0.96,
	]
	FloraPalette.add_branch_chain(b, "bark_rough_grey", trunk_pts, trunk_rads, 10, lo_bark, hi_bark, true, true)

	# 3. Ba thân nhánh chữ V đặc trưng tách ngay tại y = 0.38m, mở rộng ~45° (nhìn từ +Z thấy rõ chữ V 3 nhánh như IMG_5370/5371)
	# Stem 0: Trái-Trước (-X, +Z nhẹ, góc nghiêng ~44°)
	# Stem 1: Phải-Trước (+X, +Z nhẹ, góc nghiêng ~46°)
	# Stem 2: Giữa-Sau (-Z, hơi chếch +X nhẹ, đứng hơn ~28° rồi xẻ đôi chống vòm đỉnh)
	var stem_cfgs: Array = [
		{
			"ang": deg_to_rad(158.0),
			"reach": cr * 0.56,
			"top_y": h * 0.62,
			"r0": tr * 0.68,
			"r1": tr * 0.44,
			"r2": tr * 0.24,
			"r3": tr * 0.13,
			"curve_side": 0.12,
			"is_center": false,
		},
		{
			"ang": deg_to_rad(20.0),
			"reach": cr * 0.58,
			"top_y": h * 0.60,
			"r0": tr * 0.66,
			"r1": tr * 0.42,
			"r2": tr * 0.23,
			"r3": tr * 0.12,
			"curve_side": -0.10,
			"is_center": false,
		},
		{
			"ang": deg_to_rad(-86.0),
			"reach": cr * 0.38,
			"top_y": h * 0.73,
			"r0": tr * 0.72,
			"r1": tr * 0.48,
			"r2": tr * 0.28,
			"r3": tr * 0.14,
			"curve_side": 0.08,
			"is_center": true,
		},
	]

	for si: int in range(stem_cfgs.size()):
		var cfg: Dictionary = stem_cfgs[si]
		var ang: float = float(cfg["ang"])
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var side_xz := Vector3(-sin(ang), 0.0, cos(ang))
		var reach: float = float(cfg["reach"])
		var top_y: float = float(cfg["top_y"])
		var dy: float = top_y - fork_y
		var c_side: float = float(cfg["curve_side"])
		var is_center: bool = bool(cfg["is_center"])

		# Cắm sâu điểm đầu thân nhánh vào lõi chạc y=0.32m để khớp nối mượt tuyệt đối không khe hở
		var p_s0: Vector3 = fork_pt - Vector3(0.0, 0.06, 0.0) + dir_xz * (tr * 0.18)
		var p_s1: Vector3 = fork_pt + dir_xz * (reach * 0.34) + side_xz * (c_side * 0.25) + Vector3(0.0, dy * 0.32, 0.0)
		var p_s2: Vector3 = fork_pt + dir_xz * (reach * 0.72) + side_xz * (c_side * 0.50) + Vector3(0.0, dy * 0.66, 0.0)
		var p_s3: Vector3 = fork_pt + dir_xz * reach + side_xz * (c_side * 0.35) + Vector3(0.0, dy, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_s0, p_s1, p_s2, p_s3],
			[float(cfg["r0"]), float(cfg["r1"]), float(cfg["r2"]), float(cfg["r3"])],
			8,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh cấp 2A: vươn xiên ngang nâng vành váy tán thấp (thu gọn nhẹ để không đâm lòi khỏi tán)
		var out_ang: float = ang + (0.48 if si == 0 else (-0.48 if si == 1 else 0.58))
		var out_dir := Vector3(cos(out_ang), 0.0, sin(out_ang))
		var out_reach: float = cr * (0.40 if not is_center else 0.44)
		var p_o1: Vector3 = p_s1 + out_dir * (out_reach * 0.48) + Vector3(0.0, h * 0.08, 0.0)
		var p_o2: Vector3 = p_s1 + out_dir * out_reach + Vector3(0.0, h * 0.16, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_s1 - dir_xz * 0.03, p_o1, p_o2],
			[tr * 0.32, tr * 0.19, tr * 0.09],
			7,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh cấp 2B: vươn ngược hướng vòng sang khe hở giữa 2 thân chính để khung cành tròn đều 360°
		var in_ang: float = ang - (0.58 if si == 0 else (-0.58 if si == 1 else 0.62))
		var in_dir := Vector3(cos(in_ang), 0.0, sin(in_ang))
		var in_reach: float = cr * (0.36 if not is_center else 0.40)
		var p_i1: Vector3 = p_s2 + in_dir * (in_reach * 0.45) + Vector3(0.0, h * 0.10, 0.0)
		var p_i2: Vector3 = p_s2 + in_dir * in_reach + Vector3(0.0, h * 0.19, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_s2 - dir_xz * 0.02, p_i1, p_i2],
			[tr * 0.26, tr * 0.16, tr * 0.08],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh cấp 2C: nhánh vươn thẳng lên đỡ vai vòm trên (thu gọn nằm gọn trong lõi tán)
		var up_ang: float = ang + (0.18 if si % 2 == 0 else -0.18)
		var up_dir := Vector3(cos(up_ang), 0.0, sin(up_ang))
		var p_u1: Vector3 = p_s2 + up_dir * (cr * 0.14) + Vector3(0.0, h * 0.14, 0.0)
		var p_u2: Vector3 = p_s2 + up_dir * (cr * 0.20) + Vector3(0.0, h * 0.24, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_s2, p_u1, p_u2],
			[tr * 0.22, tr * 0.13, tr * 0.07],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Thêm nhánh nhỏ đỡ vòm tán thấp phía trước của thân 0 & 1 cho góc nhìn gầm (view_low_detail)
		if not is_center:
			var tw_ang: float = ang + (-0.38 if si == 0 else 0.38)
			var tw_dir := Vector3(cos(tw_ang), 0.0, sin(tw_ang))
			var p_tw_tip: Vector3 = p_s1 + tw_dir * (cr * 0.34) + Vector3(0.0, h * 0.19, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_rough_grey",
				[p_s1, p_tw_tip],
				[tr * 0.20, tr * 0.08],
				5,
				lo_bark,
				hi_bark,
				false,
				true
			)

	# 4. Vòm tán bán cầu dày đặc từ y = 1.10 .. 4.20m, bán kính rộng ~2.20m
	# 4A. Vành váy tán dưới (6 thùy tròn đều 360°; thùy trước +Z hơi nâng nhẹ để lộ rõ chạc chữ V 3 nhánh ở y=0.38..1.25m)
	var skirt_angles: Array[float] = [
		deg_to_rad(18.0),
		deg_to_rad(86.0),
		deg_to_rad(154.0),
		deg_to_rad(214.0),
		deg_to_rad(272.0),
		deg_to_rad(326.0),
	]
	for k: int in range(skirt_angles.size()):
		var ang_s: float = skirt_angles[k] + rng.randf_range(-0.07, 0.07)
		var is_front_window: bool = (k == 1)
		var r_ring: float = cr * (0.53 if is_front_window else rng.randf_range(0.58, 0.64))
		var y_ring: float = h * (0.515 if is_front_window else rng.randf_range(0.425, 0.465))
		var c_pos := Vector3(cos(ang_s) * r_ring, y_ring, sin(ang_s) * r_ring)
		var lobe_r := Vector3(cr * 0.31, h * 0.115, cr * 0.31)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", c_pos, lobe_r, 15, 0.68, rng, 0.44)

	# 4B. Vành bụng giữa (6 thùy xen kẽ giữa khe váy dưới, bung tròn tối đa ở r = 2.20m)
	var mid_angles: Array[float] = [
		deg_to_rad(52.0),
		deg_to_rad(120.0),
		deg_to_rad(184.0),
		deg_to_rad(244.0),
		deg_to_rad(300.0),
		deg_to_rad(352.0),
	]
	for k: int in range(mid_angles.size()):
		var ang_m: float = mid_angles[k] + rng.randf_range(-0.08, 0.08)
		var r_ring: float = cr * rng.randf_range(0.46, 0.54)
		var y_ring: float = h * rng.randf_range(0.565, 0.620)
		var c_pos := Vector3(cos(ang_m) * r_ring, y_ring, sin(ang_m) * r_ring)
		var lobe_r := Vector3(cr * 0.30, h * 0.128, cr * 0.30)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", c_pos, lobe_r, 16, 0.68, rng, 0.42)

	# 4C. Lõi tán trung tâm cao (từ y ~ 1.75..3.05m để khóa kín xuyên sáng mà không che chạc chữ V dưới y=1.30m)
	var core_c := Vector3(0.02, h * 0.58, -0.04)
	var core_r := Vector3(cr * 0.38, h * 0.145, cr * 0.38)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", core_c, core_r, 18, 0.70, rng, 0.36)

	# 4D. Vành vai vòm trên (4 cụm chỏm hữu cơ mở rộng vai vòm bán cầu sát IMG_5370/5371)
	var upper_angles: Array[float] = [
		deg_to_rad(36.0),
		deg_to_rad(132.0),
		deg_to_rad(225.0),
		deg_to_rad(314.0),
	]
	var upper_ys: Array[float] = [0.755, 0.772, 0.748, 0.762]
	for k: int in range(upper_angles.size()):
		var ang_u: float = upper_angles[k] + rng.randf_range(-0.08, 0.08)
		var r_ring: float = cr * rng.randf_range(0.34, 0.40)
		var c_pos := Vector3(cos(ang_u) * r_ring, h * upper_ys[k], sin(ang_u) * r_ring)
		var lobe_r := Vector3(cr * 0.29, h * 0.118, cr * 0.29)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", c_pos, lobe_r, 15, 0.65, rng, 0.44)

	# 4E. Cụm đỉnh vòm bán cầu bo tròn (không nhọn chóp) khóa chuẩn cao độ ~4.20m
	var crest_a := Vector3(0.20, h * 0.835, -0.06)
	var crest_a_r := Vector3(cr * 0.25, h * 0.102, cr * 0.25)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", crest_a, crest_a_r, 14, 0.62, rng, 0.44)

	var crest_b := Vector3(-0.26, h * 0.822, 0.12)
	var crest_b_r := Vector3(cr * 0.24, h * 0.098, cr * 0.24)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", crest_b, crest_b_r, 12, 0.60, rng, 0.44)

	root.add_child(b.commit("CayBoTanVomVuonTayMesh", true))
