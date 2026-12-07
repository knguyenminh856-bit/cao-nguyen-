@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Chậu Gốm Nâu Cây Bồ Đề Cảnh Gốc Bện Bồn Hành Lang (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5317.jpg, IMG_5318.jpg (đặt trong dải bồn hành lang tầng 1 trước Phòng 1.5).
## Origin (0, 0, 0) tại tâm mặt đáy chậu tiếp đất (min_y = 0.000, kín đáy 100%), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.10, 2.40, 0.02) var tree_height: float = 1.68:
	set(v):
		tree_height = clampf(v, 1.10, 2.40)
		_queue()

@export_range(0.50, 1.25, 0.02) var canopy_radius: float = 0.84:
	set(v):
		canopy_radius = clampf(v, 0.50, 1.25)
		_queue()

@export_range(0.05, 0.15, 0.005) var trunk_radius: float = 0.09:
	set(v):
		trunk_radius = clampf(v, 0.05, 0.15)
		_queue()

@export_range(0.20, 0.40, 0.01) var pot_height: float = 0.28:
	set(v):
		pot_height = clampf(v, 0.20, 0.40)
		_queue()

@export_range(0.22, 0.42, 0.01) var pot_radius: float = 0.30:
	set(v):
		pot_radius = clampf(v, 0.22, 0.42)
		_queue()

@export var seed_val: int = 5317:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(0.32, pot_radius + 0.02)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _set_px_safe(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _ramp_pick(cols: Array, v: float) -> Color:
	var idx: int = clampi(int(floorf(clampf(v, 0.0, 0.999) * float(cols.size()))), 0, cols.size() - 1)
	return Color.html(String(cols[idx]))


## Vẽ 1 lá Bồ Đề hình tim có đuôi nhọn dài đặc trưng (Ficus religiosa) ở hệ pixel sắc nét.
func _draw_heart_leaf(
	img: Image,
	ox: int,
	base_x: float,
	base_y: float,
	angle: float,
	leaf_len: float,
	leaf_w: float,
	cols: Array,
	curve_sign: float,
	shade_bias: float,
	stem_col: Color
) -> void:
	var ca: float = cos(angle)
	var sa: float = sin(angle)
	var nx: float = -sa
	var ny: float = ca

	# Cuống lá mảnh nối vào nhánh
	var pet_len: int = maxi(2, int(roundf(leaf_len * 0.24)))
	for p_i: int in range(1, pet_len + 1):
		var px_s: int = int(roundf(base_x - ca * float(p_i)))
		var py_s: int = int(roundf(base_y - sa * float(p_i)))
		if px_s >= 1 and px_s <= 62 and py_s >= 1 and py_s <= 62:
			_set_px_safe(img, ox + px_s, py_s, stem_col)

	var pad: int = int(ceilf(maxf(leaf_len, leaf_w))) + 3
	var x0: int = clampi(int(floorf(base_x)) - pad, 1, 62)
	var x1: int = clampi(int(ceilf(base_x)) + pad, 1, 62)
	var y0: int = clampi(int(floorf(base_y)) - pad, 1, 62)
	var y1: int = clampi(int(ceilf(base_y)) + pad, 1, 62)

	for py: int in range(y0, y1 + 1):
		for px: int in range(x0, x1 + 1):
			var dx: float = float(px) - base_x
			var dy: float = float(py) - base_y
			# u: dọc theo gân chính (-0.16..1.0), v: ngang bản lá (-0.5..+0.5)
			var u: float = (dx * ca + dy * sa) / maxf(leaf_len, 1.0)
			if u < -0.17 or u > 1.03:
				continue
			var v_raw: float = (dx * nx + dy * ny) / maxf(leaf_w, 1.0)
			# Đuôi lá cong duyên dáng ở 35% cuối
			var tip_t: float = maxf(0.0, (u - 0.56) / 0.44)
			var v: float = v_raw - 0.14 * tip_t * tip_t * curve_sign
			var av: float = absf(v)

			var inside: bool = false
			var edge_dist: float = 1.0

			if u < 0.08:
				# Hai thùy tim tròn gốc lá (cordate base) tách nhẹ tại cuống
				var lobe_c := Vector2(-0.01, 0.22)
				var d_lobe: float = Vector2((u - lobe_c.x) * 1.18, av - lobe_c.y).length()
				if d_lobe <= 0.24:
					inside = true
					edge_dist = 0.24 - d_lobe
			else:
				var half_w: float = 0.0
				if u <= 0.64:
					# Thân lá hình tim phình rộng ở 1/4 gốc rồi thuôn đều
					var s_t: float = clampf((u - 0.02) / 0.68, 0.0, 1.0)
					half_w = 0.49 * pow(sin(clampf(s_t * 0.78 + 0.22, 0.0, 1.0) * PI), 0.76)
				else:
					# Đuôi nhọn dài đặc trưng của lá Bồ Đề (drip tip)
					var d_t: float = clampf((u - 0.64) / 0.36, 0.0, 1.0)
					half_w = 0.16 * pow(1.0 - d_t, 1.65) + 0.032 * (1.0 - d_t)
				if av <= half_w:
					inside = true
					edge_dist = half_w - av

			if not inside:
				continue

			# Tạo khối gấp nếp dọc gân giữa + gân lá sáng nhẹ + viền tối tách từng lá sắc nét
			var side_lit: float = 0.12 if v < 0.0 else -0.09
			var vein_boost: float = 0.16 if (av < 0.055 and u > 0.02 and u < 0.76) else 0.0
			var lat_vein: float = 0.0
			if u > 0.12 and u < 0.66 and av > 0.06 and av < 0.38:
				var stripe: float = absf(fmod(u * 9.0 - av * 3.8 + 10.0, 1.0) - 0.5)
				if stripe < 0.07:
					lat_vein = 0.08
			var lit: float = 0.54 + shade_bias + side_lit + vein_boost + lat_vein - u * 0.12 - (float(py) / 64.0) * 0.20
			if edge_dist < 0.065:
				lit -= 0.28
			_set_px_safe(img, ox + px, py, _ramp_pick(cols, lit))


## Sinh atlas 512x64 (8 ô 64x64) cụm lá Bồ Đề hình tim đuôi nhọn (Ficus religiosa), lọc Nearest 100% tĩnh.
func _make_bodhi_heart_atlas(seed_: int, cols: Array, young_cols: Array, young_ratio: float) -> ImageTexture:
	var img := Image.create(512, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 733 + 5317
	var stem_col := _ramp_pick(cols, 0.18)

	for cell: int in range(8):
		var ox: int = cell * 64
		var leaf_count: int = 8 + (cell % 2)
		var base_ang: float = float(cell) * 0.78 + rng.randf_range(-0.25, 0.25)

		# Lớp lá nền tối hơn phía sau tạo độ sâu cụm lá
		for i: int in range(leaf_count):
			var is_front: bool = i >= (leaf_count / 2)
			var ang: float = base_ang + TAU * float(i) / float(leaf_count) + rng.randf_range(-0.34, 0.34)
			var rad_off: float = rng.randf_range(3.0, 11.5) if is_front else rng.randf_range(5.0, 14.5)
			var bx: float = 32.0 + cos(ang) * rad_off + rng.randf_range(-3.0, 3.0)
			var by: float = 31.0 + sin(ang) * rad_off + rng.randf_range(-3.0, 3.0)
			# Lá Bồ Đề thực tế hơi chúc đuôi xuống tự nhiên
			var leaf_ang: float = lerp_angle(ang, PI * 0.5, rng.randf_range(0.18, 0.42))
			var llen: float = rng.randf_range(16.0, 22.5) if is_front else rng.randf_range(14.5, 20.5)
			var lw: float = llen * rng.randf_range(0.66, 0.78)
			var csign: float = 1.0 if (i % 2 == 0) else -1.0
			var use_young: bool = is_front and (not young_cols.is_empty()) and (rng.randf() < young_ratio)
			var use_cols: Array = young_cols if use_young else cols
			var bias: float = (0.14 if is_front else -0.16) + rng.randf_range(-0.07, 0.08)
			_draw_heart_leaf(img, ox, bx, by, leaf_ang, llen, lw, use_cols, csign, bias, stem_col)

	return ImageTexture.create_from_image(img)


## Nâng cấp vật liệu lá cục bộ dùng shader tĩnh của FloraPalette + atlas lá tim Bồ Đề.
func _make_local_bodhi_mat(base_mat: ShaderMaterial, atlas_tex: ImageTexture, tint_col: Color, rough_v: float, spec_v: float) -> ShaderMaterial:
	var mt := base_mat.duplicate() as ShaderMaterial
	mt.set_shader_parameter("atlas", atlas_tex)
	mt.set_shader_parameter("tint", tint_col)
	mt.set_shader_parameter("rough", rough_v)
	mt.set_shader_parameter("spec", spec_v)
	mt.set_shader_parameter("translucent", Color(0.18, 0.30, 0.10))
	return mt


## Clone vật liệu bề mặt cục bộ từ FloraPalette với bảng màu 4-tone riêng (không dùng static var).
func _clone_surface_mat(base_mat: ShaderMaterial, hex4: Array, rough_v: float, spec_v: float, bump_v: float, moss_v: float = 0.0) -> ShaderMaterial:
	var mt := base_mat.duplicate() as ShaderMaterial
	for i: int in range(4):
		mt.set_shader_parameter("c%d" % i, Color.html(String(hex4[i])))
	mt.set_shader_parameter("rough", rough_v)
	mt.set_shader_parameter("spec", spec_v)
	mt.set_shader_parameter("bump", bump_v)
	mt.set_shader_parameter("moss", moss_v)
	return mt


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["bodhi_heart"])

	# 1. Vật liệu cục bộ khớp tuyệt đối bảng màu thực địa IMG_5317 / IMG_5318 & SPEC_ITEMS.json (ACES-safe)
	var base_pot: ShaderMaterial = b.mats["pot_terracotta"]
	b.mats["pot_glazed_brown"] = _clone_surface_mat(
		base_pot,
		["#3d291c", "#63442b", "#8c633e", "#b58657"],
		0.44,
		0.36,
		0.14,
		0.02
	)
	var base_cement: ShaderMaterial = b.mats["pot_cement_aged"]
	b.mats["pot_rim_cream"] = _clone_surface_mat(
		base_cement,
		["#504b45", "#6c665d", "#888175", "#a39b8d"],
		0.80,
		0.18,
		0.08,
		0.06
	)
	var base_bark: ShaderMaterial = b.mats["bark_smooth_pale"]
	b.mats["bodhi_bark"] = _clone_surface_mat(
		base_bark,
		["#3b3636", "#5c5552", "#807770", "#9e9489"],
		0.82,
		0.16,
		0.32,
		0.10
	)

	var mature_cols: Array = ["#183323", "#2b5c35", "#4a8c47", "#7bc25c"]
	var young_cols: Array = ["#224824", "#3d7630", "#68a83c", "#98cc4e"]
	var base_leaf: ShaderMaterial = b.mats["bodhi_heart"]
	var mature_atlas: ImageTexture = _make_bodhi_heart_atlas(seed_val, mature_cols, young_cols, 0.16)
	var young_atlas: ImageTexture = _make_bodhi_heart_atlas(seed_val + 97, mature_cols, young_cols, 0.58)
	b.mats["bodhi_heart"] = _make_local_bodhi_mat(base_leaf, mature_atlas, Color(0.78, 0.84, 0.76), 0.72, 0.16)
	b.mats["bodhi_young"] = _make_local_bodhi_mat(base_leaf, young_atlas, Color(0.76, 0.83, 0.72), 0.68, 0.18)

	# -------------------------------------------------------------------------
	# 2. CHẬU GỐM TRÒN THẤP THÂN NÂU ĐẤT VÀNG BÓNG + VÀNH MIỆNG LOE XÁM KEM (y=0.0..0.28m, Ø 0.60m)
	# -------------------------------------------------------------------------
	var pot_r: float = pot_radius
	var pot_h: float = pot_height
	var pot_sides: int = 20

	# Thân chậu gốm nâu đất vàng bo tròn, đáy phẳng tuyệt đối tại y = 0.000 (cap_bottom = true!)
	var body_prof: Array[Vector2] = [
		Vector2(pot_r * 0.52, 0.000),
		Vector2(pot_r * 0.58, pot_h * 0.06),
		Vector2(pot_r * 0.70, pot_h * 0.22),
		Vector2(pot_r * 0.80, pot_h * 0.45),
		Vector2(pot_r * 0.85, pot_h * 0.68),
		Vector2(pot_r * 0.87, pot_h * 0.82),
	]
	FloraPalette.add_revolved_profile(
		b,
		"pot_glazed_brown",
		Vector3.ZERO,
		body_prof,
		pot_sides,
		true,
		false,
		Color(0.68, 0.64, 0.62),
		Color(0.95, 0.92, 0.88)
	)

	# Vành miệng loe dày màu xám kem phong hóa nổi bật (IMG_5317), có mặt gầm vát kín dưới miệng chậu
	var rim_prof: Array[Vector2] = [
		Vector2(pot_r * 0.84, pot_h * 0.79),
		Vector2(pot_r * 0.96, pot_h * 0.84),
		Vector2(pot_r * 1.00, pot_h * 0.90),
		Vector2(pot_r * 0.99, pot_h * 0.97),
		Vector2(pot_r * 0.94, pot_h * 1.00),
		Vector2(pot_r * 0.85, pot_h * 0.98),
		Vector2(pot_r * 0.83, pot_h * 0.80),
	]
	FloraPalette.add_revolved_profile(
		b,
		"pot_rim_cream",
		Vector3.ZERO,
		rim_prof,
		pot_sides,
		false,
		false,
		Color(0.74, 0.72, 0.72),
		Color(0.94, 0.92, 0.89)
	)

	# Mặt đất mùn ẩm khum nhẹ trong lòng chậu (y = 0.235..0.264m)
	var soil_y: float = pot_h * 0.86
	var soil_r: float = pot_r * 0.845
	var soil_prof: Array[Vector2] = [
		Vector2(soil_r, soil_y - 0.010),
		Vector2(soil_r * 0.56, soil_y + 0.012),
		Vector2(0.001, soil_y + 0.022),
	]
	FloraPalette.add_revolved_profile(
		b,
		"soil_dark",
		Vector3.ZERO,
		soil_prof,
		pot_sides,
		false,
		true,
		Color(0.72, 0.68, 0.68),
		Color(0.94, 0.92, 0.90)
	)

	var root_base_y: float = pot_h * 0.87
	var fork_y: float = clampf(pot_h + (tree_height - pot_h) * 0.33, pot_h + 0.34, tree_height * 0.50)

	# -------------------------------------------------------------------------
	# 3. GỐC CÂY BỒ ĐỀ BỆN XOẮN NHIỀU RỄ NỔI XÁM SÁNG (y = 0.24..0.74m)
	# -------------------------------------------------------------------------
	var lo_bark := Color(0.66, 0.64, 0.66)
	var hi_bark := Color(0.94, 0.92, 0.89)
	var lo_root := Color(0.60, 0.58, 0.60)
	var hi_root := Color(0.90, 0.88, 0.85)

	# Lõi thân chính hơi uốn mềm theo thế cây trong IMG_5317
	var trunk_base := Vector3(0.0, root_base_y - 0.015, 0.0)
	var trunk_mid1 := Vector3(-0.018, lerpf(root_base_y, fork_y, 0.38), 0.010)
	var trunk_mid2 := Vector3(-0.028, lerpf(root_base_y, fork_y, 0.72), 0.008)
	var fork_pt := Vector3(-0.015, fork_y, 0.004)
	FloraPalette.add_branch_chain(
		b,
		"bodhi_bark",
		[trunk_base, trunk_mid1, trunk_mid2, fork_pt],
		[trunk_radius * 0.86, trunk_radius * 0.72, trunk_radius * 0.66, trunk_radius * 0.58],
		8,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Bộ rễ bện xoắn nổi gân guốc (10 sợi rễ ôm xoắn từ mặt đất chậu lên chạc cành y ~ 0.74m)
	FloraPalette.add_braided_aerial_roots(
		b,
		"bodhi_bark",
		Vector3(0.0, root_base_y - 0.010, 0.0),
		fork_y - root_base_y + 0.04,
		trunk_radius * 0.96,
		trunk_radius * 0.66,
		10,
		rng,
		lo_root,
		hi_root
	)

	# 7 rễ bạnh nổi (nebari) bám tỏa trên mặt đất lòng chậu (nằm gọn trong bán kính lòng chậu < 0.23m)
	for r_i: int in range(7):
		var a_r: float = TAU * float(r_i) / 7.0 + 0.22 + rng.randf_range(-0.14, 0.14)
		var dir_r := Vector3(cos(a_r), 0.0, sin(a_r))
		var perp_r := Vector3(-dir_r.z, 0.0, dir_r.x)
		var spread: float = minf(soil_r * 0.82, trunk_radius * rng.randf_range(1.75, 2.35))
		var p_top: Vector3 = Vector3(dir_r.x * trunk_radius * 0.62, root_base_y + rng.randf_range(0.16, 0.28), dir_r.z * trunk_radius * 0.62)
		var p_knee: Vector3 = Vector3(dir_r.x * (spread * 0.54), root_base_y + 0.055, dir_r.z * (spread * 0.54)) + perp_r * rng.randf_range(-0.025, 0.025)
		var p_toe: Vector3 = Vector3(dir_r.x * spread, root_base_y - 0.012, dir_r.z * spread)
		FloraPalette.add_branch_chain(
			b,
			"bodhi_bark",
			[p_top, p_knee, p_toe],
			[trunk_radius * 0.28, trunk_radius * 0.21, trunk_radius * 0.11],
			6,
			lo_root,
			hi_root,
			false,
			true
		)

	# 2 chồi con nhỏ xanh tươi mọc sát mặt đất lòng chậu (chi tiết thực tế IMG_5317)
	var sprout_angles: Array = [0.42, 2.58]
	for sp_i: int in range(sprout_angles.size()):
		var sa: float = float(sprout_angles[sp_i])
		var sp_dir := Vector3(cos(sa), 0.0, sin(sa))
		var sp_base: Vector3 = Vector3(sp_dir.x * (soil_r * 0.56), root_base_y - 0.006, sp_dir.z * (soil_r * 0.56))
		var sp_tip: Vector3 = sp_base + sp_dir * 0.055 + Vector3(0.0, 0.13 + float(sp_i) * 0.03, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bodhi_bark",
			[sp_base, sp_base.lerp(sp_tip, 0.55) + Vector3(0.0, 0.015, 0.0), sp_tip],
			[0.008, 0.006, 0.004],
			4,
			lo_root,
			hi_bark,
			false,
			true
		)
		FloraPalette.add_foliage_cloud(b, "bodhi_young", sp_tip + Vector3(0.0, 0.02, 0.0), Vector3(0.075, 0.055, 0.075), 3, 0.16, rng, 0.35)

	# -------------------------------------------------------------------------
	# 4. HỆ CÀNH XÒE RỘNG ĐẶC TRƯNG (~1.68m RỘNG × 1.68m CAO) & CỤM LÁ TIM BỒ ĐỀ
	# -------------------------------------------------------------------------
	var crown_span_y: float = tree_height - fork_y

	# 7 cành chính xòe ngang rộng tạo tán tròn thoáng tự nhiên (mặt đẹp hướng +Z theo IMG_5317)
	# Góc 0 = +X (phải), PI/2 = +Z (trước), PI = -X (trái), -PI/2 = -Z (sau)
	var bough_specs: Array = [
		{"ang": 0.12,  "reach": 0.60, "end_f": 0.42, "lobe_r": 0.22, "lobe_h": 0.15, "young": false, "droop_sub": true},
		{"ang": 0.96,  "reach": 0.56, "end_f": 0.36, "lobe_r": 0.21, "lobe_h": 0.15, "young": true,  "droop_sub": false},
		{"ang": 1.88,  "reach": 0.55, "end_f": 0.30, "lobe_r": 0.21, "lobe_h": 0.15, "young": true,  "droop_sub": true},
		{"ang": 2.86,  "reach": 0.61, "end_f": 0.44, "lobe_r": 0.22, "lobe_h": 0.15, "young": false, "droop_sub": true},
		{"ang": -2.42, "reach": 0.58, "end_f": 0.48, "lobe_r": 0.22, "lobe_h": 0.15, "young": false, "droop_sub": false},
		{"ang": -1.42, "reach": 0.56, "end_f": 0.46, "lobe_r": 0.21, "lobe_h": 0.15, "young": false, "droop_sub": false},
		{"ang": -0.58, "reach": 0.57, "end_f": 0.50, "lobe_r": 0.21, "lobe_h": 0.15, "young": true,  "droop_sub": false},
	]

	for i: int in range(bough_specs.size()):
		var spec: Dictionary = bough_specs[i]
		var ang: float = float(spec["ang"]) + rng.randf_range(-0.08, 0.08)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var perp_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
		var reach: float = canopy_radius * float(spec["reach"])
		var end_y: float = fork_y + crown_span_y * float(spec["end_f"])

		var p0: Vector3 = fork_pt + Vector3(dir_xz.x * 0.02, -0.04 + float(i % 3) * 0.025, dir_xz.z * 0.02)
		var p1: Vector3 = p0 + dir_xz * (reach * 0.36) + perp_xz * rng.randf_range(-0.04, 0.04) + Vector3(0.0, (end_y - p0.y) * 0.48, 0.0)
		var p2: Vector3 = p0 + dir_xz * (reach * 0.72) + perp_xz * rng.randf_range(-0.05, 0.05) + Vector3(0.0, (end_y - p0.y) * 0.86, 0.0)
		var p3: Vector3 = p0 + dir_xz * reach + Vector3(0.0, end_y - p0.y, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bodhi_bark",
			[p0, p1, p2, p3],
			[trunk_radius * 0.34, trunk_radius * 0.24, trunk_radius * 0.15, trunk_radius * 0.085],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# Nhánh phụ chữ V vươn lên và tỏa sang hai bên mang tầng tán giữa dày đẹp
		for sgn: float in [-1.0, 1.0]:
			var sub_ang: float = ang + sgn * rng.randf_range(0.32, 0.50)
			var sub_dir := Vector3(cos(sub_ang), 0.0, sin(sub_ang))
			var sb: Vector3 = p1.lerp(p2, 0.35 if sgn < 0.0 else 0.65)
			var slen: float = canopy_radius * rng.randf_range(0.22, 0.30)
			var srise: float = crown_span_y * rng.randf_range(0.16, 0.26)
			var smid: Vector3 = sb + sub_dir * (slen * 0.55) + Vector3(0.0, srise * 0.62, 0.0)
			var stip: Vector3 = sb + sub_dir * slen + Vector3(0.0, srise, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bodhi_bark",
				[sb, smid, stip],
				[trunk_radius * 0.15, trunk_radius * 0.10, trunk_radius * 0.055],
				5,
				lo_bark,
				hi_bark,
				false,
				true
			)
			var sub_key: String = "bodhi_young" if (bool(spec["young"]) and sgn > 0.0) else "bodhi_heart"
			FloraPalette.add_foliage_cloud(
				b,
				sub_key,
				stip + Vector3(0.0, 0.02, 0.0),
				Vector3(canopy_radius * 0.19, crown_span_y * 0.13, canopy_radius * 0.19),
				7,
				0.31,
				rng,
				0.34
			)

		# Nhánh rủ thấp nhẹ cho dáng mềm mại tự nhiên như IMG_5317 (vẫn hở gốc bện y = 0.26..0.58m)
		if bool(spec["droop_sub"]):
			var low_ang: float = ang + (0.22 if i % 2 == 0 else -0.22)
			var low_dir := Vector3(cos(low_ang), 0.0, sin(low_ang))
			var lb: Vector3 = p1
			var ltip: Vector3 = lb + low_dir * (canopy_radius * 0.26) + Vector3(0.0, -0.05, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bodhi_bark",
				[lb, lb.lerp(ltip, 0.55) + Vector3(0.0, 0.03, 0.0), ltip],
				[trunk_radius * 0.13, trunk_radius * 0.085, trunk_radius * 0.05],
				5,
				lo_bark,
				hi_bark,
				false,
				true
			)
			FloraPalette.add_foliage_cloud(
				b,
				"bodhi_heart",
				ltip + Vector3(0.0, 0.02, 0.0),
				Vector3(canopy_radius * 0.18, crown_span_y * 0.11, canopy_radius * 0.18),
				6,
				0.30,
				rng,
				0.38
			)

		# Cụm tán chính ngoài rìa đầu cành
		var main_key: String = "bodhi_young" if bool(spec["young"]) else "bodhi_heart"
		var lobe_rad_xz: float = canopy_radius * float(spec["lobe_r"])
		var lobe_rad_y: float = crown_span_y * float(spec["lobe_h"])
		FloraPalette.add_foliage_cloud(
			b,
			main_key,
			p3 + Vector3(0.0, 0.03, 0.0),
			Vector3(lobe_rad_xz, lobe_rad_y, lobe_rad_xz),
			9,
			0.34,
			rng,
			0.34
		)

	# -------------------------------------------------------------------------
	# 5. TRỤC TÁN ĐỈNH & NHÁNH VƯƠN NGỌN ĐẶC TRƯNG PHÍA TRÊN PHẢI (IMG_5317, CAO ~1.68m)
	# -------------------------------------------------------------------------
	var up_p1: Vector3 = fork_pt + Vector3(-0.02, crown_span_y * 0.26, -0.01)
	var up_p2: Vector3 = fork_pt + Vector3(0.02, crown_span_y * 0.52, 0.01)
	var up_top: Vector3 = fork_pt + Vector3(0.00, crown_span_y * 0.68, 0.00)
	FloraPalette.add_branch_chain(
		b,
		"bodhi_bark",
		[fork_pt - Vector3(0.0, 0.04, 0.0), up_p1, up_p2, up_top],
		[trunk_radius * 0.30, trunk_radius * 0.22, trunk_radius * 0.14, trunk_radius * 0.08],
		6,
		lo_bark,
		hi_bark,
		false,
		true
	)

	# 3 cụm tán tầng trên khép vòm tự nhiên (trái trên, sau trên, trung tâm)
	var upper_lobes: Array = [
		{"off": Vector3(-0.26, crown_span_y * 0.62, 0.06),  "r": Vector3(0.24, 0.16, 0.23), "n": 11, "s": 0.36, "k": "bodhi_heart"},
		{"off": Vector3(-0.04, crown_span_y * 0.66, -0.22), "r": Vector3(0.24, 0.16, 0.22), "n": 10, "s": 0.36, "k": "bodhi_heart"},
		{"off": Vector3(0.06,  crown_span_y * 0.68, 0.12),  "r": Vector3(0.25, 0.16, 0.24), "n": 11, "s": 0.36, "k": "bodhi_young"},
	]
	for u_i: int in range(upper_lobes.size()):
		var ul: Dictionary = upper_lobes[u_i]
		var u_off: Vector3 = ul["off"]
		var u_c: Vector3 = fork_pt + Vector3(u_off.x * (canopy_radius / 0.84), u_off.y, u_off.z * (canopy_radius / 0.84))
		var u_r: Vector3 = ul["r"]
		FloraPalette.add_branch_chain(
			b,
			"bodhi_bark",
			[up_p1, up_p1.lerp(u_c, 0.55) + Vector3(0.0, 0.04, 0.0), u_c - Vector3(0.0, 0.04, 0.0)],
			[trunk_radius * 0.14, trunk_radius * 0.095, trunk_radius * 0.055],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)
		FloraPalette.add_foliage_cloud(b, String(ul["k"]), u_c, u_r, int(ul["n"]), float(ul["s"]), rng, 0.38)

	# Chồi ngọn vươn xiên lên phía trên-phải (+X, +Y) rất đặc trưng của IMG_5317, chốt chiều cao ~1.68m
	var spire_base: Vector3 = up_p2
	var spire_mid: Vector3 = fork_pt + Vector3(canopy_radius * 0.18, crown_span_y * 0.68, 0.02)
	var spire_tip: Vector3 = fork_pt + Vector3(canopy_radius * 0.26, crown_span_y * 0.80, 0.03)
	FloraPalette.add_branch_chain(
		b,
		"bodhi_bark",
		[spire_base, spire_mid, spire_tip],
		[trunk_radius * 0.11, trunk_radius * 0.075, trunk_radius * 0.042],
		5,
		lo_bark,
		hi_bark,
		false,
		true
	)
	FloraPalette.add_foliage_cloud(
		b,
		"bodhi_young",
		spire_tip - Vector3(0.02, 0.03, 0.0),
		Vector3(0.14, 0.10, 0.13),
		7,
		0.26,
		rng,
		0.36
	)

	# Chùm lá xanh cốm rủ nhẹ phía trước thân giữa (y ~ 0.68..0.88m, +Z) đúng điệu IMG_5317
	var front_b: Vector3 = fork_pt + Vector3(0.02, -0.02, 0.03)
	var front_tip: Vector3 = front_b + Vector3(0.06, -0.08, 0.24)
	FloraPalette.add_branch_chain(
		b,
		"bodhi_bark",
		[front_b, front_b.lerp(front_tip, 0.5) + Vector3(0.0, 0.02, 0.0), front_tip],
		[trunk_radius * 0.12, trunk_radius * 0.08, trunk_radius * 0.045],
		5,
		lo_bark,
		hi_bark,
		false,
		true
	)
	FloraPalette.add_foliage_cloud(
		b,
		"bodhi_young",
		front_tip + Vector3(0.0, 0.04, 0.02),
		Vector3(0.16, 0.12, 0.14),
		6,
		0.28,
		rng,
		0.38
	)

	root.add_child(b.commit("ChauCayBoDeCanhMesh", true))
