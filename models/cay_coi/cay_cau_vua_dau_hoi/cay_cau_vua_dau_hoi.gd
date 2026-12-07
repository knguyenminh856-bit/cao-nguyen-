@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Cau Vua Thân Trụ Cao Đầu Hồi (Roystonea regia, tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa Trường Cao Nguyên: IMG_5398.jpg, IMG_5402.jpg, IMG_5404.jpg, IMG_5258.jpg, IMG_5278.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy gốc tiếp đất (min_y = 0.0, nắp đáy kín), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(7.0, 14.5, 0.1) var tree_height: float = 10.80:
	set(v):
		tree_height = clampf(v, 7.0, 14.5)
		_queue()

@export_range(1.5, 3.6, 0.05) var canopy_radius: float = 2.35:
	set(v):
		canopy_radius = clampf(v, 1.5, 3.6)
		_queue()

@export_range(0.14, 0.34, 0.005) var trunk_radius: float = 0.21:
	set(v):
		trunk_radius = clampf(v, 0.14, 0.34)
		_queue()

@export var seed_val: int = 5398:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(trunk_radius * 2.15, 0.45)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _tune_local_materials(mats: Dictionary) -> void:
	# Tinh chỉnh cục bộ 4-tone SPEC_ITEMS.json trên instance hiện tại (0 static var) để giữ khối sắc nét cả góc trước & nắng hậu view_back.
	if mats.has("bark_palm_ringed"):
		var m_trunk: ShaderMaterial = mats["bark_palm_ringed"]
		m_trunk.set_shader_parameter("c0", Color.html("#34343a"))
		m_trunk.set_shader_parameter("c1", Color.html("#525154"))
		m_trunk.set_shader_parameter("c2", Color.html("#72706d"))
		m_trunk.set_shader_parameter("c3", Color.html("#8f8c84"))
		m_trunk.set_shader_parameter("ring_step", 3.8)
		m_trunk.set_shader_parameter("rough", 0.93)
		m_trunk.set_shader_parameter("spec", 0.06)
		m_trunk.set_shader_parameter("bump", 0.34)
		m_trunk.set_shader_parameter("moss", 0.10)

	if mats.has("bark_lime_whitewash"):
		var m_lime: ShaderMaterial = mats["bark_lime_whitewash"]
		m_lime.set_shader_parameter("c0", Color.html("#706f6d"))
		m_lime.set_shader_parameter("c1", Color.html("#8e8d89"))
		m_lime.set_shader_parameter("c2", Color.html("#adaca6"))
		m_lime.set_shader_parameter("c3", Color.html("#cbc9c1"))
		m_lime.set_shader_parameter("ring_step", 3.8)
		m_lime.set_shader_parameter("rough", 0.94)
		m_lime.set_shader_parameter("spec", 0.05)
		m_lime.set_shader_parameter("bump", 0.28)

	if mats.has("palm_crownshaft_green"):
		var m_cs: ShaderMaterial = mats["palm_crownshaft_green"]
		m_cs.set_shader_parameter("c0", Color.html("#1b3825"))
		m_cs.set_shader_parameter("c1", Color.html("#2c5836"))
		m_cs.set_shader_parameter("c2", Color.html("#437c46"))
		m_cs.set_shader_parameter("c3", Color.html("#619955"))
		m_cs.set_shader_parameter("rough", 0.58)
		m_cs.set_shader_parameter("spec", 0.24)

	if mats.has("palm_spathe_dry"):
		var m_sp: ShaderMaterial = mats["palm_spathe_dry"]
		m_sp.set_shader_parameter("c0", Color.html("#221715"))
		m_sp.set_shader_parameter("c1", Color.html("#3b2820"))
		m_sp.set_shader_parameter("c2", Color.html("#583e2f"))
		m_sp.set_shader_parameter("c3", Color.html("#7a5a44"))
		m_sp.set_shader_parameter("rough", 0.92)
		m_sp.set_shader_parameter("spec", 0.08)

	if mats.has("palm_frond"):
		var m_fr: ShaderMaterial = mats["palm_frond"]
		m_fr.set_shader_parameter("tint", Color(0.90, 0.94, 0.88))
		m_fr.set_shader_parameter("rough", 0.70)
		m_fr.set_shader_parameter("spec", 0.18)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["palm_frond"])
	_tune_local_materials(b.mats)

	var h_scale: float = tree_height / 10.80
	var soil_collar_y: float = 0.38 * h_scale
	var lime_top_y: float = 1.10 * h_scale
	var trunk_top_y: float = 7.85 * h_scale
	var crownshaft_top_y: float = 9.20 * h_scale

	# 1A. Chân gốc tiếp đất phong hóa đất ẩm (y = 0.00 .. 0.38m): loe nhẹ r=0.245m, nắp đáy hàn kín y = 0.000
	var base_soil_profile: Array[Vector2] = [
		Vector2(trunk_radius * 1.17, 0.0),
		Vector2(trunk_radius * 1.11, 0.12 * h_scale),
		Vector2(trunk_radius * 1.04, soil_collar_y),
	]
	FloraPalette.add_revolved_profile(
		b,
		"bark_lime_whitewash",
		Vector3.ZERO,
		base_soil_profile,
		16,
		true,
		false,
		Color(0.52, 0.46, 0.43),
		Color(0.86, 0.85, 0.82)
	)

	# 1B. Đai gốc quét vôi trắng phong hóa (y = 0.38 .. 1.10m, phân tách sắc độ rõ với thân xám trên cả góc trước & góc sau)
	var lime_band_profile: Array[Vector2] = [
		Vector2(trunk_radius * 1.04, soil_collar_y),
		Vector2(trunk_radius * 1.01, 0.74 * h_scale),
		Vector2(trunk_radius * 1.00, lime_top_y),
	]
	FloraPalette.add_revolved_profile(
		b,
		"bark_lime_whitewash",
		Vector3.ZERO,
		lime_band_profile,
		16,
		false,
		false,
		Color(0.92, 0.91, 0.89),
		Color(0.86, 0.85, 0.84)
	)

	# 2. Thân trụ đốt vòng xám đặc trưng Roystonea regia (y = 1.10 .. 7.85m): phình bụng giữa nhẹ, cổ thu r=0.16m
	var trunk_profile: Array[Vector2] = [
		Vector2(trunk_radius * 1.00, lime_top_y),
		Vector2(trunk_radius * 0.99, 1.85 * h_scale),
		Vector2(trunk_radius * 1.05, 3.25 * h_scale),
		Vector2(trunk_radius * 1.03, 4.55 * h_scale),
		Vector2(trunk_radius * 0.94, 5.85 * h_scale),
		Vector2(trunk_radius * 0.84, 6.95 * h_scale),
		Vector2(trunk_radius * 0.76, trunk_top_y),
		Vector2(trunk_radius * 0.74, trunk_top_y + 0.16 * h_scale),
	]
	FloraPalette.add_revolved_profile(
		b,
		"bark_palm_ringed",
		Vector3.ZERO,
		trunk_profile,
		16,
		false,
		true,
		Color(0.72, 0.71, 0.75),
		Color(0.84, 0.83, 0.82)
	)

	# 3. Vòng bẹ xơ khô ôm sát cổ thân + 1 mo cau gỗ sáng hình thuyền & 2 dải xơ rủ sát thân (IMG_5398 & IMG_5278)
	var spathe_collar_profile: Array[Vector2] = [
		Vector2(trunk_radius * 0.78, trunk_top_y - 0.18 * h_scale),
		Vector2(trunk_radius * 0.93, trunk_top_y - 0.04 * h_scale),
		Vector2(trunk_radius * 1.03, trunk_top_y + 0.12 * h_scale),
		Vector2(trunk_radius * 0.97, trunk_top_y + 0.28 * h_scale),
		Vector2(trunk_radius * 0.84, trunk_top_y + 0.38 * h_scale),
	]
	FloraPalette.add_revolved_profile(
		b,
		"palm_spathe_dry",
		Vector3.ZERO,
		spathe_collar_profile,
		14,
		true,
		true,
		Color(0.52, 0.46, 0.45),
		Color(0.82, 0.76, 0.70)
	)

	# 3A. Mo cau gỗ hình thuyền rủ nổi bật phía trước-trái (sắc nâu vàng sáng tương phản nền xơ tối đúng IMG_5398 & IMG_5278)
	var pod_ang: float = deg_to_rad(-34.0)
	var pod_dir := Vector3(sin(pod_ang), 0.0, cos(pod_ang))
	var pod_y0: float = trunk_top_y + 0.24 * h_scale
	var pod_pts: Array[Vector3] = [
		pod_dir * (trunk_radius * 0.74) + Vector3(0.0, pod_y0, 0.0),
		pod_dir * (trunk_radius * 1.12) + Vector3(0.0, pod_y0 - 0.22 * h_scale, 0.0),
		pod_dir * (trunk_radius * 1.32) + Vector3(0.0, pod_y0 - 0.54 * h_scale, 0.0),
		pod_dir * (trunk_radius * 1.24) + Vector3(0.0, pod_y0 - 0.82 * h_scale, 0.0),
	]
	var pod_rads: Array[float] = [
		trunk_radius * 0.22,
		trunk_radius * 0.30,
		trunk_radius * 0.22,
		trunk_radius * 0.06,
	]
	FloraPalette.add_branch_chain(
		b,
		"palm_spathe_dry",
		pod_pts,
		pod_rads,
		8,
		Color(0.76, 0.68, 0.60),
		Color(1.0, 0.92, 0.82),
		true,
		true
	)

	# 3B. Hai dải bẹ xơ nâu rủ ôm sát thân (gọn gàng 360°)
	var skirt_angles: Array[float] = [deg_to_rad(52.0), deg_to_rad(165.0)]
	for k_i: int in range(skirt_angles.size()):
		var ang_k: float = skirt_angles[k_i]
		var dir_k := Vector3(sin(ang_k), 0.0, cos(ang_k))
		var y_k0: float = trunk_top_y + 0.22 * h_scale
		var k_drop: float = (0.74 if k_i == 0 else 0.64) * h_scale
		var pts_k: Array[Vector3] = [
			dir_k * (trunk_radius * 0.78) + Vector3(0.0, y_k0, 0.0),
			dir_k * (trunk_radius * 1.02) + Vector3(0.0, y_k0 - k_drop * 0.35, 0.0),
			dir_k * (trunk_radius * 1.05) + Vector3(0.0, y_k0 - k_drop * 0.72, 0.0),
			dir_k * (trunk_radius * 0.98) + Vector3(0.0, y_k0 - k_drop, 0.0),
		]
		var rads_k: Array[float] = [trunk_radius * 0.20, trunk_radius * 0.18, trunk_radius * 0.12, trunk_radius * 0.04]
		FloraPalette.add_branch_chain(
			b,
			"palm_spathe_dry",
			pts_k,
			rads_k,
			6,
			Color(0.52, 0.46, 0.44),
			Color(0.78, 0.72, 0.66),
			true,
			true
		)

	# 3C. Chùm hoa/cuống quả cau xanh nhỏ rủ sát dưới cổ bẹ (IMG_5278)
	var infl_ang: float = deg_to_rad(18.0)
	var infl_dir := Vector3(sin(infl_ang), 0.0, cos(infl_ang))
	var infl_y0: float = trunk_top_y + 0.14 * h_scale
	for st_i: int in range(3):
		var st_off: float = (float(st_i) - 1.0) * 0.14
		var s_dir := Vector3(sin(infl_ang + st_off), 0.0, cos(infl_ang + st_off))
		var st_len: float = (0.44 + float(st_i % 2) * 0.12) * h_scale
		var st_pts: Array[Vector3] = [
			infl_dir * (trunk_radius * 0.76) + Vector3(0.0, infl_y0, 0.0),
			s_dir * (trunk_radius * 1.04) + Vector3(0.0, infl_y0 - st_len * 0.45, 0.0),
			s_dir * (trunk_radius * 1.01) + Vector3(0.0, infl_y0 - st_len, 0.0),
		]
		FloraPalette.add_branch_chain(
			b,
			"palm_crownshaft_green",
			st_pts,
			[0.022, 0.018, 0.008],
			5,
			Color(0.58, 0.64, 0.50),
			Color(0.76, 0.80, 0.62),
			true,
			true
		)

	# 4. Cổ bẹ xanh lục bóng mượt (crownshaft, y = 7.85 .. 9.20m)
	var crownshaft_profile: Array[Vector2] = [
		Vector2(trunk_radius * 0.78, trunk_top_y + 0.04 * h_scale),
		Vector2(trunk_radius * 0.92, trunk_top_y + 0.28 * h_scale),
		Vector2(trunk_radius * 0.88, trunk_top_y + 0.58 * h_scale),
		Vector2(trunk_radius * 0.79, trunk_top_y + 0.94 * h_scale),
		Vector2(trunk_radius * 0.74, crownshaft_top_y - 0.14 * h_scale),
		Vector2(trunk_radius * 0.84, crownshaft_top_y),
		Vector2(trunk_radius * 0.64, crownshaft_top_y + 0.12 * h_scale),
	]
	FloraPalette.add_revolved_profile(
		b,
		"palm_crownshaft_green",
		Vector3.ZERO,
		crownshaft_profile,
		16,
		true,
		true,
		Color(0.70, 0.75, 0.72),
		Color(0.90, 0.92, 0.88)
	)

	# Đọt non thẳng đứng giữa tâm vòm tán (y = 9.20 .. 10.48m)
	var spear_pts: Array[Vector3] = [
		Vector3(0.0, crownshaft_top_y - 0.04 * h_scale, 0.0),
		Vector3(0.0, crownshaft_top_y + 0.64 * h_scale, 0.0),
		Vector3(0.0, crownshaft_top_y + 1.28 * h_scale, 0.0),
	]
	FloraPalette.add_branch_chain(
		b,
		"palm_crownshaft_green",
		spear_pts,
		[trunk_radius * 0.25, trunk_radius * 0.13, 0.012],
		7,
		Color(0.72, 0.78, 0.70),
		Color(0.90, 0.94, 0.86),
		true,
		true
	)

	# 10 cuống tàu lá xanh 3D vươn ra từ đỉnh cổ bẹ (liên kết rắn chắc từ góc nhìn ngước)
	var petiole_count: int = 10
	for p_i: int in range(petiole_count):
		var p_ang: float = TAU * float(p_i) / float(petiole_count) + 0.18
		var p_dir := Vector3(sin(p_ang), 0.0, cos(p_ang))
		var tier_p: int = p_i % 2
		var p_y0: float = crownshaft_top_y - 0.08 * h_scale + float(tier_p) * 0.10 * h_scale
		var p_lift: float = (0.14 if tier_p == 0 else 0.34) * h_scale
		var p_pts: Array[Vector3] = [
			Vector3(0.0, p_y0, 0.0),
			p_dir * (0.30 * h_scale) + Vector3(0.0, p_y0 + p_lift * 0.70, 0.0),
			p_dir * (0.64 * h_scale) + Vector3(0.0, p_y0 + p_lift, 0.0),
		]
		FloraPalette.add_branch_chain(
			b,
			"palm_crownshaft_green",
			p_pts,
			[0.044, 0.028, 0.012],
			6,
			Color(0.68, 0.74, 0.68),
			Color(0.88, 0.92, 0.84),
			true,
			true
		)

	# 5A. Vòm chính 15 tàu lá kép lông chim 3D xếp 3 tầng tỏa tròn 360° (add_frond_crown)
	# Hạ nhẹ main_rise để vai tán bo vòm cầu mềm mại tự nhiên, nhường đỉnh cao nhất cho chùm đọt phun đài ở 5D (hết dáng nắp bằng)
	var crown_origin := Vector3(0.0, crownshaft_top_y - 0.10 * h_scale, 0.0)
	var main_frond_len: float = canopy_radius * 1.09
	var main_frond_w: float = canopy_radius * 0.52
	var main_rise: float = 1.06 * h_scale
	var main_droop: float = 1.62 * h_scale
	FloraPalette.add_frond_crown(
		b,
		"palm_frond",
		crown_origin,
		15,
		main_frond_len,
		main_frond_w,
		main_rise,
		main_droop,
		rng,
		3,
		24.0
	)

	# 5B. Lớp 12 tàu lá plumose đảo chữ V (v_fold=-30° + roll 3D) phân bố cân tâm (0,0) tạo khối lá bông 3D dày mọi góc xoay
	var plumose_count: int = 12
	var plumose_yaw0: float = 0.26
	for pl_i: int in range(plumose_count):
		var pl_tier: int = pl_i % 3
		var pl_tf: float = float(pl_tier) / 2.0
		var pl_yaw: float = plumose_yaw0 + TAU * float(pl_i) / float(plumose_count) + float(pl_tier) * 0.24 + rng.randf_range(-0.06, 0.06)
		var pl_len: float = canopy_radius * lerpf(1.04, 0.82, pl_tf) * rng.randf_range(0.96, 1.04)
		var pl_w: float = canopy_radius * lerpf(0.46, 0.38, pl_tf)
		var pl_rise: float = lerpf(0.76, 1.38, pl_tf) * h_scale
		var pl_droop: float = lerpf(1.86, 0.62, pl_tf) * h_scale
		var pl_orig := Vector3(0.0, crownshaft_top_y - 0.08 * h_scale + pl_tf * 0.12 * h_scale, 0.0)
		var pl_roll: float = (26.0 if pl_i % 2 == 0 else -26.0) + rng.randf_range(-5.0, 5.0)
		FloraPalette.add_palm_frond(
			b,
			"palm_frond",
			pl_orig,
			pl_yaw,
			pl_len,
			pl_w,
			pl_rise,
			pl_droop,
			-30.0,
			pl_roll,
			6
		)

	# 5C. Váy 6 tàu lá tầng thấp rủ dài ôm nhẹ cổ bẹ (chừa khe thoáng đối xứng phía +Z & -Z để khoe cổ bẹ xanh ở cả 4 góc nhìn!)
	var skirt_frond_angles: Array[float] = [
		deg_to_rad(36.0),
		deg_to_rad(90.0),
		deg_to_rad(144.0),
		deg_to_rad(216.0),
		deg_to_rad(270.0),
		deg_to_rad(324.0),
	]
	for sf_i: int in range(skirt_frond_angles.size()):
		var sf_yaw: float = skirt_frond_angles[sf_i] + rng.randf_range(-0.05, 0.05)
		var sf_len: float = canopy_radius * rng.randf_range(0.96, 1.02)
		var sf_w: float = canopy_radius * 0.44
		var sf_rise: float = 0.50 * h_scale
		var sf_droop: float = rng.randf_range(1.96, 2.16) * h_scale
		var sf_orig := Vector3(0.0, crownshaft_top_y - 0.12 * h_scale, 0.0)
		FloraPalette.add_palm_frond(
			b,
			"palm_frond",
			sf_orig,
			sf_yaw,
			sf_len,
			sf_w,
			sf_rise,
			sf_droop,
			28.0,
			rng.randf_range(-10.0, 10.0),
			6
		)

	# 5D. 5 tàu lá non chỏm đỉnh vươn vút hình đài hoa (tạo chỏm vòm mềm mại tự nhiên & khóa chính xác tổng cao ~10.80m)
	var apex_count: int = 5
	for a_i: int in range(apex_count):
		var a_yaw: float = TAU * float(a_i) / float(apex_count) + 0.32 + rng.randf_range(-0.08, 0.08)
		var a_len: float = canopy_radius * rng.randf_range(0.58, 0.68)
		var a_w: float = canopy_radius * 0.34
		var a_rise: float = (1.66 if a_i % 2 == 0 else 1.54) * h_scale
		var a_droop: float = 0.18 * h_scale
		var a_orig := Vector3(0.0, crownshaft_top_y + 0.05 * h_scale, 0.0)
		FloraPalette.add_palm_frond(
			b,
			"palm_frond",
			a_orig,
			a_yaw,
			a_len,
			a_w,
			a_rise,
			a_droop,
			-22.0,
			rng.randf_range(-10.0, 10.0),
			6
		)

	root.add_child(b.commit("CayCauVuaDauHoiMesh", true))
