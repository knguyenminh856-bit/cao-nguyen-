@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Bóng Mát Đa Thân Dọc Đường Gạch Đỏ Khu Tây (tĩnh 100%, 0 hoạt ảnh).
## Tỉ lệ chuẩn: 1 unit = 1 m = 32 texels, lọc Nearest, 0 wind sway, tương thích WebGL2.
## Tham chiếu thực địa: IMG_5339.jpg, IMG_5340.jpg, IMG_5341.jpg, IMG_5376.jpg, IMG_5377.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy gốc chụm tiếp đất (min_y = 0.0), thế cây đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(4.0, 9.5, 0.1) var tree_height: float = 6.60:
	set(v):
		tree_height = clampf(v, 4.0, 9.5)
		_queue()

@export_range(1.4, 3.8, 0.05) var canopy_radius: float = 2.45:
	set(v):
		canopy_radius = clampf(v, 1.4, 3.8)
		_queue()

@export_range(0.14, 0.36, 0.01) var trunk_radius: float = 0.22:
	set(v):
		trunk_radius = clampf(v, 0.14, 0.36)
		_queue()

@export var seed_val: int = 5339:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 2.75, 0.60)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _add_compact_root_flare(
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
	# Rễ gốc gọn ôm sát mặt đất y = 0.0 (tiết diện vòm 5 điểm, đáy kín tuyệt đối Vector3.DOWN)
	var prev_ring: Array[Vector3] = []
	for s: int in range(segs + 1):
		var t: float = float(s) / float(segs)
		var ang: float = base_ang + bend * sin(t * PI * 0.85)
		var dir2 := Vector2(cos(ang), sin(ang))
		var perp2 := Vector2(-dir2.y, dir2.x)
		var dist: float = r_len * pow(t, 0.92)
		var half_w: float = lerpf(start_half_w, end_half_w, pow(t, 0.78))
		var crest_y: float = maxf(0.008, flare_h * pow(1.0 - t, 1.72) + (1.0 - t) * 0.018)
		var sh_y: float = crest_y * 0.64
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
			var c_mid: Color = lo.lerp(hi, 0.28 + 0.36 * (1.0 - t))
			var c_top: Color = lo.lerp(hi, 0.44 + 0.38 * (1.0 - t))
			var col_a: Array[Color] = [lo, c_mid, c_top, c_mid]
			var col_b: Array[Color] = [c_mid, c_top, c_mid, lo]
			var ref_dirs: Array[Vector3] = [
				Vector3(-perp2.x * 0.92, 0.38, -perp2.y * 0.92).normalized(),
				Vector3(-perp2.x * 0.46, 0.88, -perp2.y * 0.46).normalized(),
				Vector3(perp2.x * 0.46, 0.88, perp2.y * 0.46).normalized(),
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

			# Mặt đáy kín phẳng hoàn toàn tại y = 0.0
			b.quad(mat_key, prev_ring[0], prev_ring[4], cur_ring[4], cur_ring[0], Vector3.DOWN, lo, lo)

			if s == segs:
				var n_tip := Vector3(dir2.x, 0.34, dir2.y).normalized()
				var tip_c := Vector3(cx, crest_y * 0.28, cz)
				for k: int in range(4):
					b.tri(mat_key, [tip_c, cur_ring[k], cur_ring[k + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_mid])
				b.tri(mat_key, [tip_c, cur_ring[4], cur_ring[0]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, lo])

		prev_ring = cur_ring


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["shade_canopy_dense"])

	# Tinh chỉnh cục bộ vỏ nâu đỏ bazan pha xám đúng SPEC_ITEMS (#2c2021 .. #7d6258, rãnh vỏ dọc pattern 7)
	var bark_mat: ShaderMaterial = b.mats["bark_rough_grey"]
	bark_mat.set_shader_parameter("c0", Color.html("#281e1f"))
	bark_mat.set_shader_parameter("c1", Color.html("#433230"))
	bark_mat.set_shader_parameter("c2", Color.html("#5f4842"))
	bark_mat.set_shader_parameter("c3", Color.html("#7d6258"))
	bark_mat.set_shader_parameter("rough", 0.89)
	bark_mat.set_shader_parameter("spec", 0.12)
	bark_mat.set_shader_parameter("bump", 0.98)
	bark_mat.set_shader_parameter("moss", 0.11)

	# Tinh chỉnh cục bộ tán lá bầu dục xanh lục thẫm bóng sát IMG_5339..5341 (#122720 .. #538f4c), chống cháy bạc góc lưng -Z
	var leaf_mat: ShaderMaterial = b.mats["shade_canopy_dense"]
	leaf_mat.set_shader_parameter("tint", Color(0.56, 0.70, 0.62))
	leaf_mat.set_shader_parameter("rough", 0.82)
	leaf_mat.set_shader_parameter("spec", 0.10)
	leaf_mat.set_shader_parameter("translucent", Color(0.10, 0.20, 0.07))

	var lo_bark := Color(0.76, 0.68, 0.67)
	var hi_bark := Color(0.92, 0.90, 0.88)
	var h: float = tree_height
	var cr: float = canopy_radius
	var tr: float = trunk_radius

	# =========================================================================
	# 1. CỔ GỐC CHỤM SÁT ĐẤT (y = 0.0 .. 0.45m) & 5 RỄ GỐC GỌN ÔM ĐẤT BAZAN
	# =========================================================================
	for i: int in range(5):
		var r_ang: float = TAU * float(i) / 5.0 + 0.28 + rng.randf_range(-0.18, 0.18)
		var r_dir := Vector2(cos(r_ang), sin(r_ang))
		var r_len: float = tr * rng.randf_range(1.40, 1.80)
		var r_h: float = rng.randf_range(0.18, 0.27)
		_add_compact_root_flare(
			b,
			"bark_rough_grey",
			r_dir * (tr * 0.42),
			r_ang,
			r_len,
			tr * 0.44,
			0.018,
			r_h,
			rng.randf_range(-0.28, 0.28),
			5,
			lo_bark,
			hi_bark
		)

	# Lõi gốc chụm thẳng đứng tuyệt đối từ y = 0.0 -> 0.44m (khóa min_y == 0.000, đáy kín Vector3.DOWN)
	var collar_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.12, 0.0),
		Vector3(0.0, 0.26, 0.0),
		Vector3(0.01, 0.42, -0.01),
	]
	var collar_rads: Array = [
		tr * 1.06,
		tr * 0.96,
		tr * 0.84,
		tr * 0.56,
	]
	FloraPalette.add_branch_chain(b, "bark_rough_grey", collar_pts, collar_rads, 10, lo_bark, hi_bark, true, true)

	# =========================================================================
	# 2. CỤM 5 THÂN XIÊN MẢNH TÁCH TỪ y = 0.20..0.44m (r = 0.060..0.082m)
	# =========================================================================
	# Bố trí góc bất đối xứng tự nhiên để từ +Z (front), 3/4 và -Z đều đọc rõ 4-5 thân V-bundle thoáng khe như IMG_5339/5341/5376
	var stem_angles: Array[float] = [2.46, 0.62, 4.42, 5.56, 3.36]
	var stem_split_ys: Array[float] = [0.22, 0.26, 0.34, 0.24, 0.40]
	var stem_base_rs: Array[float] = [0.365, 0.350, 0.355, 0.315, 0.275] # nhân với tr (0.22m) -> 0.060..0.080m
	var stem_spread_mids: Array[float] = [0.245, 0.270, 0.145, 0.280, 0.305] # nhân với cr (2.45m)
	var stem_top_fracs: Array[float] = [0.765, 0.740, 0.815, 0.695, 0.650]

	var stem_mid_pts: Array[Vector3] = []
	var stem_top_pts: Array[Vector3] = []
	var stem_dirs: Array[Vector3] = []

	for i: int in range(5):
		var ang: float = stem_angles[i] + rng.randf_range(-0.06, 0.06)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var side_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
		var split_y: float = stem_split_ys[i]
		var r0: float = tr * stem_base_rs[i]
		var spread_r: float = cr * stem_spread_mids[i]
		var top_y: float = h * stem_top_fracs[i]
		var sway_sign: float = 1.0 if (i % 2 == 0) else -1.0

		# Điểm gốc cắm sâu vào trong cổ gốc chụm để mối tách liền khối 100% (không tách rời)
		var p_embed := Vector3(dir_xz.x * (tr * 0.22), maxf(0.08, split_y - 0.12), dir_xz.z * (tr * 0.22))
		var p_split := Vector3(dir_xz.x * (tr * 0.44), split_y, dir_xz.z * (tr * 0.44))
		var p_low := Vector3(
			dir_xz.x * (spread_r * 0.46) + side_xz.x * (0.04 * sway_sign),
			lerpf(split_y, h * 0.32, 0.50),
			dir_xz.z * (spread_r * 0.46) + side_xz.z * (0.04 * sway_sign)
		)
		var p_entry := Vector3(
			dir_xz.x * (spread_r * 0.92) + side_xz.x * (0.06 * sway_sign),
			h * (0.33 + float(i % 2) * 0.03),
			dir_xz.z * (spread_r * 0.92) + side_xz.z * (0.06 * sway_sign)
		)
		var p_mid := Vector3(
			dir_xz.x * (spread_r * 1.16) - side_xz.x * (0.04 * sway_sign),
			lerpf(p_entry.y, top_y, 0.48),
			dir_xz.z * (spread_r * 1.16) - side_xz.z * (0.04 * sway_sign)
		)
		var p_top := Vector3(
			dir_xz.x * (spread_r * 0.96),
			top_y,
			dir_xz.z * (spread_r * 0.96)
		)

		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[p_embed, p_split, p_low, p_entry, p_mid, p_top],
			[r0 * 1.14, r0, r0 * 0.88, r0 * 0.74, r0 * 0.50, r0 * 0.24],
			8,
			lo_bark,
			hi_bark,
			true,
			true
		)

		stem_mid_pts.append(p_entry)
		stem_top_pts.append(p_top)
		stem_dirs.append(dir_xz)

		# =====================================================================
		# 3. CÀNH NHÁNH CẤP 2 & CẤP 3 TỎA TỪ MỖI THÂN VÀO KHỐI TÁN TRỨNG ĐỨNG
		# =====================================================================
		# (a) Cành thấp ngoài nâng váy tán dưới (y ~ 2.05..3.15m) — nhìn thấy rõ từ dưới gầm như IMG_5341/5376
		var low_ang: float = ang + (0.28 if i % 2 == 0 else -0.26)
		var low_dir := Vector3(cos(low_ang), 0.0, sin(low_ang))
		var low_reach: float = cr * rng.randf_range(0.30, 0.37)
		var low_base: Vector3 = p_low.lerp(p_entry, 0.76)
		var low_mid: Vector3 = low_base + low_dir * (low_reach * 0.55) + Vector3(0.0, h * 0.075, 0.0)
		var low_tip: Vector3 = low_base + low_dir * low_reach + Vector3(0.0, h * 0.135, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[low_base, low_mid, low_tip],
			[r0 * 0.52, r0 * 0.34, r0 * 0.16],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ chẻ ngang tăng độ thật của khung cành dưới tán
		var twig_ang: float = low_ang + (-0.58 if i % 2 == 0 else 0.58)
		var twig_dir := Vector3(cos(twig_ang), 0.0, sin(twig_ang))
		var twig_tip: Vector3 = low_mid + twig_dir * (cr * 0.22) + Vector3(0.0, h * 0.06, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[low_mid, twig_tip],
			[r0 * 0.26, r0 * 0.11],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# (b) Cành giữa bụng vươn chéo lên nâng phần phình rộng nhất của tán trứng (y ~ 3.45..4.35m)
		var mid_ang: float = ang + (-0.42 if i % 2 == 0 else 0.44)
		var mid_dir := Vector3(cos(mid_ang), 0.0, sin(mid_ang))
		var mid_reach: float = cr * rng.randf_range(0.32, 0.40)
		var mid_base: Vector3 = p_entry.lerp(p_mid, 0.55)
		var mid_k1: Vector3 = mid_base + mid_dir * (mid_reach * 0.52) + Vector3(0.0, h * 0.10, 0.0)
		var mid_tip: Vector3 = mid_base + mid_dir * mid_reach + Vector3(0.0, h * 0.185, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[mid_base, mid_k1, mid_tip],
			[r0 * 0.44, r0 * 0.28, r0 * 0.13],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# (c) Cành vai trên vươn vào tầng chỏm trứng (y ~ 4.45..5.45m)
		var up_ang: float = ang + (0.34 if i % 2 == 0 else -0.34)
		var up_dir := Vector3(cos(up_ang), 0.0, sin(up_ang))
		var up_base: Vector3 = p_mid.lerp(p_top, 0.42)
		var up_tip: Vector3 = up_base + up_dir * (cr * 0.26) + Vector3(0.0, h * 0.16, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_rough_grey",
			[up_base, up_tip],
			[r0 * 0.32, r0 * 0.11],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# --- Tán lá Tầng 1 (váy tán dưới, y_center ~ 2.65..2.95m -> rìa lá hạ mềm xuống ~2.00m) ---
		# Giữ khe thoáng vừa đủ ở phía trước (+Z) cho Stem 0 & Stem 1 để đọc rõ chạc đa thân như IMG_5339
		var front_lift: float = 0.16 if (i == 0 or i == 1) else 0.02
		var low_lobe_c: Vector3 = low_tip + Vector3(0.0, 0.08 + front_lift, 0.0)
		var low_lobe_r := Vector3(cr * 0.30, h * 0.108, cr * 0.30)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", low_lobe_c, low_lobe_r, 15, 0.94, rng, 0.46)

		var sub_lobe_c: Vector3 = twig_tip + Vector3(0.0, 0.12 + front_lift * 0.5, 0.0)
		var sub_lobe_r := Vector3(cr * 0.24, h * 0.090, cr * 0.24)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", sub_lobe_c, sub_lobe_r, 10, 0.86, rng, 0.48)

	# =========================================================================
	# 4. KHỐI TÁN HÌNH TRỨNG ĐỨNG RẬM RẠP 360° (y = 2.00 .. 6.60m, BK ~ 2.45m)
	# =========================================================================
	# Tầng 2 — Vòng bụng rộng nhất của tán trứng (6 thùy lệch pha dày kín, hơi phình tự nhiên phía +X như IMG_5339)
	var mid_ring_angles: Array[float] = [0.18, 1.24, 2.28, 3.34, 4.38, 5.42]
	var mid_ring_r_mults: Array[float] = [0.51, 0.53, 0.52, 0.51, 0.53, 0.52]
	var mid_ring_y_fracs: Array[float] = [0.585, 0.560, 0.590, 0.565, 0.600, 0.570]
	for i: int in range(mid_ring_angles.size()):
		var ang: float = mid_ring_angles[i] + rng.randf_range(-0.07, 0.07)
		var rad_xz: float = cr * mid_ring_r_mults[i]
		var lobe_c := Vector3(cos(ang) * rad_xz, h * mid_ring_y_fracs[i], sin(ang) * rad_xz)
		var lobe_r := Vector3(cr * 0.30, h * 0.130, cr * 0.31)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", lobe_c, lobe_r, 16, 0.98, rng, 0.44)

	# Lõi tán trung tâm khoá đặc phần giữa-trên (y = 3.5..5.1m) để không lọt khe sáng rỗng giữa tán
	var core_c := Vector3(0.03, h * 0.61, -0.02)
	var core_r := Vector3(cr * 0.42, h * 0.175, cr * 0.42)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", core_c, core_r, 18, 1.00, rng, 0.36)

	# Tầng 3 — Vòng vai trên thuôn dần theo đường cong hình trứng đứng (5 thùy tại y ~ 4.65..5.05m)
	var sh_angles: Array[float] = [0.56, 1.82, 3.08, 4.34, 5.60]
	var sh_y_fracs: Array[float] = [0.735, 0.720, 0.745, 0.730, 0.750]
	for i: int in range(sh_angles.size()):
		var ang: float = sh_angles[i] + rng.randf_range(-0.08, 0.08)
		var rad_xz: float = cr * rng.randf_range(0.35, 0.41)
		var sh_c := Vector3(cos(ang) * rad_xz, h * sh_y_fracs[i], sin(ang) * rad_xz)
		var sh_r := Vector3(cr * 0.29, h * 0.116, cr * 0.29)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", sh_c, sh_r, 15, 0.94, rng, 0.44)

	# Tầng 4 — Vòm chóp trứng tròn bầu hữu cơ (3 chỏm vai đỉnh + 1 đỉnh trung tâm khóa chuẩn ~6.60m)
	var dome_angles: Array[float] = [0.78, 2.86, 4.92]
	var dome_y_fracs: Array[float] = [0.838, 0.822, 0.832]
	var dome_r_mults: Array[float] = [0.21, 0.23, 0.22]
	for k: int in range(dome_angles.size()):
		var ang_d: float = dome_angles[k] + rng.randf_range(-0.09, 0.09)
		var r_d: float = cr * dome_r_mults[k]
		var d_pos := Vector3(cos(ang_d) * r_d, h * dome_y_fracs[k], sin(ang_d) * r_d)
		var d_rad := Vector3(cr * 0.22, h * 0.082, cr * 0.22)
		FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", d_pos, d_rad, 13, 0.88, rng, 0.44)

	var apex_c := Vector3(0.04, h * 0.875, -0.02)
	var apex_r := Vector3(cr * 0.21, h * 0.076, cr * 0.21)
	FloraPalette.add_foliage_cloud(b, "shade_canopy_dense", apex_c, apex_r, 12, 0.86, rng, 0.44)

	root.add_child(b.commit("CayBongMatDaThanLoiDiMesh", true))
