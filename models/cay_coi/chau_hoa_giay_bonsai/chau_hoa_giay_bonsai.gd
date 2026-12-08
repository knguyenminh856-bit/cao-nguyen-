@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Chậu Xi Măng Hoa Giấy Tím Hồng Bonsai Góc Sân Gạch Đỏ (tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu: IMG_5285.jpg, IMG_5286.jpg, IMG_5291.jpg, IMG_5263.jpg.
## Quy chuẩn: 1 u = 1 m = 32 texels, Origin (0,0,0) tại tâm mặt đáy chậu tiếp đất (min_y = 0.0), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.10, 2.10, 0.02) var tree_height: float = 1.52:
	set(v):
		tree_height = clampf(v, 1.10, 2.10)
		_queue()

@export_range(0.45, 0.95, 0.02) var canopy_radius: float = 0.68:
	set(v):
		canopy_radius = clampf(v, 0.45, 0.95)
		_queue()

@export_range(0.04, 0.11, 0.005) var trunk_radius: float = 0.065:
	set(v):
		trunk_radius = clampf(v, 0.04, 0.11)
		_queue()

@export_range(0.32, 0.56, 0.01) var pot_height: float = 0.44:
	set(v):
		pot_height = clampf(v, 0.32, 0.56)
		_queue()

@export_range(0.24, 0.42, 0.01) var pot_radius: float = 0.31:
	set(v):
		pot_radius = clampf(v, 0.24, 0.42)
		_queue()

@export var show_pot: bool = true:
	set(v):
		show_pot = v
		_queue()

@export var seed_val: int = 5285:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(pot_radius + 0.02, 0.33)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _build_aged_pedestal_pot(b: Variant, rng: RandomNumberGenerator) -> float:
	var r: float = pot_radius
	var h: float = pot_height
	var wall_t: float = clampf(r * 0.135, 0.032, 0.048)
	var soil_y: float = h * 0.875

	# Biên dạng chậu xi măng đúc cổ điển có đôn chân đế xám rêu (IMG_5285 / IMG_5291)
	# Bắt đầu khít tại y = 0.0 với cap_bottom = true đảm bảo đáy kín 100% ở góc -8°
	var prof: Array[Vector2] = [
		Vector2(r * 0.65, 0.0),
		Vector2(r * 0.68, h * 0.055),
		Vector2(r * 0.67, h * 0.095),
		Vector2(r * 0.61, h * 0.155),
		Vector2(r * 0.63, h * 0.235),
		Vector2(r * 0.68, h * 0.285),
		Vector2(r * 0.59, h * 0.330),
		Vector2(r * 0.64, h * 0.375),
		Vector2(r * 0.78, h * 0.530),
		Vector2(r * 0.84, h * 0.615),
		Vector2(r * 0.86, h * 0.650),
		Vector2(r * 0.84, h * 0.685),
		Vector2(r * 0.89, h * 0.820),
		Vector2(r * 0.99, h * 0.880),
		Vector2(r * 1.00, h * 0.960),
		Vector2(r * 0.96, h * 1.000),
		Vector2(r - wall_t * 0.90, h * 1.000),
		Vector2(r - wall_t, h * 0.965),
		Vector2(r - wall_t, soil_y - 0.025),
	]
	var lo_pot := Color(0.42, 0.41, 0.44)
	var hi_pot := Color(0.62, 0.61, 0.60)
	FloraPalette.add_revolved_profile(b, "pot_cement_aged", Vector3.ZERO, prof, 20, true, false, lo_pot, hi_pot)

	# 4 chân đôn đúc nổi tạo rãnh bóng chân đế kiểu chậu cổ sân trường (IMG_5291)
	var foot_h: float = h * 0.285
	var foot_r: float = r * 0.625
	for i: int in range(4):
		var ang: float = TAU * float(i) / 4.0 + PI * 0.25
		var pos_f := Vector3(cos(ang) * foot_r, foot_h * 0.5, sin(ang) * foot_r)
		var bas_f := Basis(Vector3.UP, -ang)
		b.box(
			"pot_cement_aged",
			Transform3D(bas_f, pos_f),
			Vector3(0.052, foot_h, 0.082),
			Color(0.42, 0.41, 0.45),
			Color(0.64, 0.63, 0.62),
			true
		)

	# Lòng đất mùn nâu ẩm hơi khum ở giữa gốc cây (kín khít thành chậu, không khe hở)
	var soil_r: float = maxf(0.05, r - wall_t + 0.006)
	var soil_prof: Array[Vector2] = [
		Vector2(soil_r, soil_y - 0.015),
		Vector2(soil_r * 0.72, soil_y + 0.008),
		Vector2(soil_r * 0.34, soil_y + 0.022),
		Vector2(0.001, soil_y + 0.026),
	]
	FloraPalette.add_revolved_profile(b, "soil_dark", Vector3.ZERO, soil_prof, 18, false, true, Color(0.68, 0.65, 0.68), Color(0.90, 0.88, 0.87))

	# Vài cục đất/sỏi nhỏ tự nhiên trên mặt chậu
	for i: int in range(7):
		var a_p: float = rng.randf() * TAU
		var d_p: float = rng.randf_range(soil_r * 0.32, soil_r * 0.80)
		var py: float = soil_y + lerpf(0.018, 0.002, d_p / soil_r)
		var sz := Vector3(rng.randf_range(0.022, 0.040), rng.randf_range(0.012, 0.020), rng.randf_range(0.020, 0.036))
		var bas_p := Basis(Vector3.UP, rng.randf() * TAU)
		var mat_p: String = "pot_cement_aged" if (i % 3 == 0) else "soil_dark"
		b.box(mat_p, Transform3D(bas_p, Vector3(cos(a_p) * d_p, py, sin(a_p) * d_p)), sz, Color(0.56, 0.54, 0.56), Color(0.76, 0.74, 0.72), true)

	return soil_y + 0.018


func _build_bonsai_pad(
	b: Variant,
	center: Vector3,
	radii: Vector3,
	green_clusters: int,
	bloom_clusters: int,
	card_size: float,
	rng: RandomNumberGenerator
) -> void:
	# Tầng lá xanh lót đáy & lõi cành tạo độ sâu tự nhiên khi nhìn từ góc thấp -8°
	var base_c := center + Vector3(0.0, -radii.y * 0.24, 0.0)
	var base_r := Vector3(radii.x * 0.86, radii.y * 0.72, radii.z * 0.86)
	FloraPalette.add_foliage_cloud(b, "shrub_trimmed", base_c, base_r, green_clusters, card_size * 0.88, rng, 0.44)

	# Tầng chùm lá xen dày hoa giấy tím hồng phủ bề mặt trên và viền ngoài tán
	var bloom_c := center + Vector3(0.0, radii.y * 0.14, 0.0)
	FloraPalette.add_foliage_cloud(b, "bougainvillea_magenta", bloom_c, radii, bloom_clusters, card_size, rng, 0.50)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["bougainvillea_magenta", "shrub_trimmed"])
	(b.mats["bougainvillea_magenta"] as ShaderMaterial).set_shader_parameter("tint", Color(0.76, 0.72, 0.78))
	(b.mats["shrub_trimmed"] as ShaderMaterial).set_shader_parameter("tint", Color(0.82, 0.85, 0.80))

	# 1. Chậu xi măng đôn cổ điển xám rêu (y = 0.0 .. pot_height)
	# Khi show_pot == false: bỏ chậu + đất, hạ toàn bộ cây xuống mặt đất y = 0.0
	var soil_top: float = _build_aged_pedestal_pot(b, rng) if show_pot else 0.0
	var base_y: float = pot_height if show_pot else 0.0

	# Tỉ lệ quy đổi chiều cao phần thân/tán & bán kính tán theo @export
	var plant_h: float = maxf(0.70, tree_height - pot_height)
	var hs: float = plant_h / (1.52 - 0.44)
	var rs: float = canopy_radius / 0.68
	var tr: float = trunk_radius

	var lo_bark := Color(0.66, 0.64, 0.68)
	var hi_bark := Color(0.90, 0.88, 0.86)

	# 2. Bộ rễ nổi (nebari) bám gồ ghề vào mặt đất chậu
	var root_y0: float = soil_top - 0.012
	if not show_pot:
		# Đảm bảo đáy ống rễ (bán kính tr * 0.16 quanh r_pts[2]) >= 0.0
		root_y0 = maxf(root_y0, 0.014 + tr * 0.16)
	for i: int in range(5):
		var ang: float = TAU * float(i) / 5.0 + rng.randf_range(-0.22, 0.22)
		var r_dir := Vector3(cos(ang), 0.0, sin(ang))
		var r_len: float = tr * rng.randf_range(1.9, 2.5)
		var r_pts: Array = [
			Vector3(0.0, root_y0 + 0.065 * hs, 0.0),
			r_dir * (r_len * 0.48) + Vector3(0.0, root_y0 + 0.022 * hs, 0.0),
			r_dir * r_len + Vector3(0.0, root_y0 - 0.012, 0.0),
		]
		var r_rads: Array = [tr * 0.52, tr * 0.34, tr * 0.16]
		FloraPalette.add_branch_chain(b, "bark_thuja_redbrown", r_pts, r_rads, 6, lo_bark, hi_bark, false, true)

	# 3. Thân gỗ hoa giấy uốn cong chữ S nghệ thuật (IMG_5285: y = 0.40 .. 1.15m)
	var p_base_y: float = soil_top - 0.025
	if not show_pot:
		# Đáy nắp thân (bán kính tr * 1.12) không được chạm dưới 0.0
		p_base_y = maxf(0.022, tr * 0.45)
	var p_base := Vector3(0.0, p_base_y, 0.0)
	var p_t1 := Vector3(-0.015 * rs, base_y + 0.08 * hs, 0.010 * rs)
	var p_t2 := Vector3(-0.032 * rs, base_y + 0.18 * hs, 0.018 * rs)
	var p_t3 := Vector3(0.026 * rs, base_y + 0.30 * hs, -0.012 * rs)
	var p_t4 := Vector3(0.035 * rs, base_y + 0.39 * hs, -0.022 * rs)
	var p_t5 := Vector3(-0.075 * rs, base_y + 0.48 * hs, 0.015 * rs)
	var p_t6 := Vector3(-0.115 * rs, base_y + 0.58 * hs, 0.028 * rs)
	var p_t7 := Vector3(-0.045 * rs, base_y + 0.67 * hs, 0.010 * rs)
	var p_top := Vector3(0.005 * rs, base_y + 0.74 * hs, -0.005 * rs)

	var trunk_pts: Array = [p_base, p_t1, p_t2, p_t3, p_t4, p_t5, p_t6, p_t7, p_top]
	var trunk_rads: Array = [
		tr * 1.12,
		tr * 0.98,
		tr * 0.88,
		tr * 0.78,
		tr * 0.68,
		tr * 0.58,
		tr * 0.46,
		tr * 0.34,
		tr * 0.22,
	]
	FloraPalette.add_branch_chain(b, "bark_thuja_redbrown", trunk_pts, trunk_rads, 10, lo_bark, hi_bark, true, true)

	# 4. Bốn tay cành chính + chi cành phụ nâng 4 đĩa tán tầng bonsai (hở thân chữ S rõ nét)
	# Tay 1: Cành thấp bên trái-trước (-X, +Z) uốn là đà theo đúng IMG_5285
	var b1_mid := Vector3(-0.22 * rs, base_y + 0.21 * hs, 0.08 * rs)
	var b1_tip := Vector3(-0.42 * rs, base_y + 0.14 * hs, 0.14 * rs)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[p_t2, Vector3(-0.12 * rs, base_y + 0.22 * hs, 0.05 * rs), b1_mid, b1_tip],
		[tr * 0.44, tr * 0.34, tr * 0.25, tr * 0.14],
		7, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b1_mid, Vector3(-0.34 * rs, base_y + 0.23 * hs, 0.21 * rs)],
		[tr * 0.20, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b1_mid, Vector3(-0.45 * rs, base_y + 0.17 * hs, 0.02 * rs)],
		[tr * 0.19, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)

	# Tay 2: Cành vươn ngang xa bên phải (+X) lượn sóng mềm (đối trọng đặc trưng của IMG_5285)
	var b2_mid := Vector3(0.24 * rs, base_y + 0.31 * hs, -0.02 * rs)
	var b2_tip := Vector3(0.47 * rs, base_y + 0.33 * hs, 0.03 * rs)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[p_t3, Vector3(0.13 * rs, base_y + 0.33 * hs, -0.02 * rs), b2_mid, b2_tip],
		[tr * 0.46, tr * 0.36, tr * 0.26, tr * 0.14],
		7, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b2_mid, Vector3(0.38 * rs, base_y + 0.37 * hs, -0.14 * rs)],
		[tr * 0.21, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b2_mid, Vector3(0.41 * rs, base_y + 0.28 * hs, 0.14 * rs)],
		[tr * 0.19, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)

	# Tay 3: Cành tầng giữa bên trái (-X) uốn vươn rộng từ khúc cua S trên
	var b3_mid := Vector3(-0.26 * rs, base_y + 0.47 * hs, -0.05 * rs)
	var b3_tip := Vector3(-0.46 * rs, base_y + 0.46 * hs, -0.10 * rs)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[p_t5, Vector3(-0.16 * rs, base_y + 0.46 * hs, -0.01 * rs), b3_mid, b3_tip],
		[tr * 0.40, tr * 0.31, tr * 0.23, tr * 0.13],
		7, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b3_mid, Vector3(-0.37 * rs, base_y + 0.50 * hs, 0.09 * rs)],
		[tr * 0.19, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b3_mid, Vector3(-0.36 * rs, base_y + 0.49 * hs, -0.22 * rs)],
		[tr * 0.18, tr * 0.10],
		6, lo_bark, hi_bark, false, true
	)

	# Tay 4: Cành hậu tầng trên phía sau-phải (+X, -Z) tạo khối 3D tròn đều 360°
	var b4_mid := Vector3(0.14 * rs, base_y + 0.56 * hs, -0.18 * rs)
	var b4_tip := Vector3(0.28 * rs, base_y + 0.60 * hs, -0.32 * rs)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[p_t4, Vector3(0.08 * rs, base_y + 0.49 * hs, -0.09 * rs), b4_mid, b4_tip],
		[tr * 0.36, tr * 0.28, tr * 0.20, tr * 0.12],
		7, lo_bark, hi_bark, false, true
	)
	FloraPalette.add_branch_chain(
		b, "bark_thuja_redbrown",
		[b4_mid, Vector3(0.06 * rs, base_y + 0.62 * hs, -0.34 * rs)],
		[tr * 0.18, tr * 0.09],
		6, lo_bark, hi_bark, false, true
	)

	# 3 nhánh ngọn tỏa từ chóp thân chính đỡ vòm hoa giấy lớn trên đỉnh
	var crown_twigs: Array = [
		[p_t6, Vector3(-0.20 * rs, base_y + 0.72 * hs, 0.08 * rs)],
		[p_t7, Vector3(0.18 * rs, base_y + 0.76 * hs, 0.10 * rs)],
		[p_t7, Vector3(-0.04 * rs, base_y + 0.78 * hs, -0.16 * rs)],
	]
	for idx_c: int in range(crown_twigs.size()):
		var pair: Array = crown_twigs[idx_c]
		var c_start: Vector3 = pair[0]
		var c_end: Vector3 = pair[1]
		var c_mid: Vector3 = c_start.lerp(c_end, 0.5) + Vector3(0.0, 0.03 * hs, 0.0)
		FloraPalette.add_branch_chain(
			b, "bark_thuja_redbrown",
			[c_start, c_mid, c_end],
			[tr * 0.26, tr * 0.18, tr * 0.10],
			6, lo_bark, hi_bark, false, true
		)

	# 5. Bốn đĩa tán lá xanh + hoa giấy tím hồng trên 4 tay cành
	var pad_card: float = 0.28 * clampf((rs + hs) * 0.5, 0.75, 1.30)

	# Đĩa tán Tay 1 (trái-trước thấp)
	_build_bonsai_pad(
		b,
		Vector3(-0.40 * rs, base_y + 0.18 * hs, 0.12 * rs),
		Vector3(0.16 * rs, 0.09 * hs, 0.15 * rs),
		5, 8, pad_card * 0.94, rng
	)

	# Đĩa tán Tay 2 (phải vươn ngang)
	_build_bonsai_pad(
		b,
		Vector3(0.41 * rs, base_y + 0.34 * hs, 0.00 * rs),
		Vector3(0.17 * rs, 0.095 * hs, 0.16 * rs),
		6, 9, pad_card, rng
	)

	# Đĩa tán Tay 3 (trái tầng giữa)
	_build_bonsai_pad(
		b,
		Vector3(-0.40 * rs, base_y + 0.49 * hs, -0.07 * rs),
		Vector3(0.17 * rs, 0.095 * hs, 0.16 * rs),
		6, 10, pad_card, rng
	)

	# Đĩa tán Tay 4 (sau-phải tạo độ sâu 360°)
	_build_bonsai_pad(
		b,
		Vector3(0.20 * rs, base_y + 0.62 * hs, -0.28 * rs),
		Vector3(0.16 * rs, 0.095 * hs, 0.15 * rs),
		5, 9, pad_card * 0.96, rng
	)

	# 6. Vòm tán đỉnh hoa giấy tím hồng dày đặc rực rỡ (y ~ 1.05 .. 1.52 m, IMG_5285)
	var apex_card: float = 0.30 * clampf((rs + hs) * 0.5, 0.75, 1.30)

	# Thùy đỉnh chính lệch trái nhẹ chuẩn bố cục bonsai trong IMG_5285
	_build_bonsai_pad(
		b,
		Vector3(-0.08 * rs, base_y + 0.81 * hs, 0.04 * rs),
		Vector3(0.24 * rs, 0.12 * hs, 0.21 * rs),
		8, 15, apex_card, rng
	)
	# Thùy phụ đỉnh phải-trước nối liền khối vòm hoa
	_build_bonsai_pad(
		b,
		Vector3(0.15 * rs, base_y + 0.77 * hs, 0.09 * rs),
		Vector3(0.17 * rs, 0.10 * hs, 0.16 * rs),
		5, 10, apex_card * 0.94, rng
	)
	# Thùy phụ đỉnh sau khoá tròn tán khi nhìn mặt lưng -Z
	_build_bonsai_pad(
		b,
		Vector3(-0.04 * rs, base_y + 0.75 * hs, -0.14 * rs),
		Vector3(0.18 * rs, 0.10 * hs, 0.16 * rs),
		5, 10, apex_card * 0.94, rng
	)

	root.add_child(b.commit("ChauHoaGiayBonsaiMesh", true))
