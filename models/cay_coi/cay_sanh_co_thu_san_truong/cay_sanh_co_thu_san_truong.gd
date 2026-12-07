@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cây Sanh / Si Cổ Thụ Bồn Vuông Sân Gạch Đỏ (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5309.jpg, IMG_5310.jpg, IMG_5312.jpg, IMG_5313.jpg, IMG_5271.jpg.
## Origin (0, 0, 0) tại tâm mặt đáy gốc rễ tiếp đất (min_y = 0.0, vừa lòng bồn vuông 2.0x2.0m), mặt đẹp nhất hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(6.0, 15.0, 0.1) var tree_height: float = 10.5:
	set(v):
		tree_height = clampf(v, 6.0, 15.0)
		_queue()

@export_range(2.2, 6.0, 0.1) var canopy_radius: float = 3.8:
	set(v):
		canopy_radius = clampf(v, 2.2, 6.0)
		_queue()

@export_range(0.24, 0.72, 0.01) var trunk_radius: float = 0.44:
	set(v):
		trunk_radius = clampf(v, 0.24, 0.72)
		_queue()

@export var seed_val: int = 5309:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(1.10, trunk_radius * 2.50)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["ficus_banyan"])

	# Tinh chỉnh cục bộ vật liệu lá Sanh xanh lục ngọc thẫm (SPEC_ITEMS: #132822..#56914c), khử lóa nắng gắt
	var leaf_mat: ShaderMaterial = b.mats["ficus_banyan"]
	leaf_mat.set_shader_parameter("tint", Color(0.57, 0.66, 0.55))
	leaf_mat.set_shader_parameter("rough", 0.80)
	leaf_mat.set_shader_parameter("spec", 0.12)
	leaf_mat.set_shader_parameter("translucent", Color(0.16, 0.28, 0.09))

	# Vỏ sanh xám kem ấm nổi gân (SPEC_ITEMS: #2e292b..#8f8273) & rễ khí sinh nâu đỏ (#342824..#967865)
	var lo_bark := Color(0.68, 0.65, 0.65)
	var hi_bark := Color(0.95, 0.91, 0.85)
	var lo_cord := Color(0.59, 0.56, 0.57)
	var hi_cord := Color(0.85, 0.80, 0.74)
	var lo_beard := Color(0.76, 0.58, 0.50)
	var hi_beard := Color(0.98, 0.80, 0.68)

	var fork_y: float = tree_height * 0.155
	var hub_y: float = tree_height * 0.225

	# -------------------------------------------------------------------------
	# 1. BỘ RỄ BẠNH GÂN GUỐC + 7 CUNG RỄ NỔI TRÒN BÒ TRÊN ĐẤT (y = 0.000, vừa bồn 2.0x2.0m)
	# -------------------------------------------------------------------------
	FloraPalette.add_buttress_roots(
		b,
		"bark_smooth_pale",
		Vector3.ZERO,
		trunk_radius * 0.96,
		9,
		trunk_radius * 1.24,
		1.12,
		rng,
		lo_bark,
		hi_bark
	)
	FloraPalette.add_buttress_roots(
		b,
		"bark_smooth_pale",
		Vector3.ZERO,
		trunk_radius * 0.90,
		7,
		trunk_radius * 0.84,
		0.66,
		rng,
		lo_cord,
		hi_cord
	)

	# 7 rễ bò nổi gân guốc uốn cong ôm bệ gốc (chân đầu thẳng đứng y=0.0->0.06 đảm bảo min_y = 0.000 tuyệt đối)
	for sr_i: int in range(7):
		var ra: float = TAU * float(sr_i) / 7.0 + 0.18 + rng.randf_range(-0.15, 0.15)
		var bend: float = rng.randf_range(-0.24, 0.24)
		var r_tip: float = trunk_radius * rng.randf_range(1.85, 2.22)
		var r_mid1: float = trunk_radius * rng.randf_range(1.42, 1.68)
		var r_mid2: float = trunk_radius * rng.randf_range(1.04, 1.22)
		var r_in: float = trunk_radius * 0.72
		var gx: float = cos(ra + bend) * r_tip
		var gz: float = sin(ra + bend) * r_tip
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[
				Vector3(gx, 0.0, gz),
				Vector3(gx, 0.06, gz),
				Vector3(cos(ra + bend * 0.55) * r_mid1, 0.14, sin(ra + bend * 0.55) * r_mid1),
				Vector3(cos(ra + bend * 0.20) * r_mid2, 0.36, sin(ra + bend * 0.20) * r_mid2),
				Vector3(cos(ra) * r_in, 0.88, sin(ra) * r_in),
			],
			[0.028, 0.042, 0.072, 0.095, 0.105],
			6,
			lo_cord,
			hi_bark,
			true,
			true
		)

	# -------------------------------------------------------------------------
	# 2. THÂN CHÍNH LOE GỐC ĐA RỄ BỆN XOẮN (Đoạn y=0..0.32 thẳng đứng -> nắp đáy phẳng 0.000)
	# -------------------------------------------------------------------------
	var fork_pt := Vector3(-0.04, fork_y, 0.02)
	var hub_pt := Vector3(-0.02, hub_y, 0.01)
	FloraPalette.add_branch_chain(
		b,
		"bark_smooth_pale",
		[
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.0, 0.32, 0.0),
			Vector3(-0.03, fork_y * 0.56, 0.02),
			fork_pt,
			hub_pt,
		],
		[
			trunk_radius * 1.22,
			trunk_radius * 1.04,
			trunk_radius * 0.88,
			trunk_radius * 0.80,
			trunk_radius * 0.58,
		],
		10,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Hệ thân bện đa rễ xoắn ôm lõi thân chính (base.y = 0.14 chống chìm âm y < 0)
	FloraPalette.add_braided_aerial_roots(
		b,
		"bark_smooth_pale",
		Vector3(0.0, 0.14, 0.0),
		hub_y + 0.52,
		trunk_radius * 0.96,
		trunk_radius * 0.78,
		12,
		rng,
		lo_cord,
		hi_cord
	)

	# 8 dây rễ cột già buông ôm thân cắm thẳng xuống mặt đất y = 0.000
	for r_idx: int in range(8):
		var a0: float = TAU * float(r_idx) / 8.0 + 0.24 + rng.randf_range(-0.14, 0.14)
		var r_ground: float = trunk_radius * rng.randf_range(0.88, 1.16)
		var gx: float = cos(a0) * r_ground
		var gz: float = sin(a0) * r_ground
		var twist: float = rng.randf_range(-0.55, 0.55)
		var top_h: float = hub_y + rng.randf_range(0.25, 0.92)
		var r_mid: float = trunk_radius * rng.randf_range(0.76, 0.94)
		var r_top: float = trunk_radius * rng.randf_range(0.56, 0.76)
		var a1: float = a0 + twist * 0.45
		var a2: float = a0 + twist
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[
				Vector3(gx, 0.0, gz),
				Vector3(gx, 0.24, gz),
				Vector3(cos(a1) * r_mid, top_h * 0.52, sin(a1) * r_mid),
				Vector3(cos(a2) * r_top, top_h, sin(a2) * r_top),
			],
			[
				trunk_radius * 0.22,
				trunk_radius * 0.19,
				trunk_radius * 0.14,
				trunk_radius * 0.09,
			],
			6,
			lo_cord,
			hi_cord,
			true,
			true
		)

	# Chồi non nhỏ ôm sát sườn trái thân gốc (đúng IMG_5312, gọn gàng không chìa rời)
	var sprout_base := Vector3(-trunk_radius * 0.76, 0.90, trunk_radius * 0.40)
	var sprout_tip := sprout_base + Vector3(-0.12, 0.30, 0.12)
	FloraPalette.add_branch_chain(
		b,
		"bark_smooth_pale",
		[sprout_base, sprout_base.lerp(sprout_tip, 0.55) + Vector3(0.0, 0.04, 0.0), sprout_tip],
		[0.028, 0.018, 0.011],
		5,
		lo_cord,
		hi_bark,
		false,
		true
	)
	FloraPalette.add_foliage_cloud(b, "ficus_banyan", sprout_tip + Vector3(-0.02, 0.05, 0.02), Vector3(0.16, 0.20, 0.15), 5, 0.36, rng, 0.42)

	# -------------------------------------------------------------------------
	# 3. SÁU NHÁNH CHÍNH VƯƠN CHÉO CHỮ V UỐN LƯỢN HỮU CƠ (Cân đối X/Z ~ 7.55m, cao 10.50m)
	# Nhánh 0 nối liền mạch từ thân phụ song hành bên phải mặt đất y = 0.0 (IMG_5312)
	# -------------------------------------------------------------------------
	var bough_specs: Array = [
		{"ang": 0.44,  "reach": 0.59, "end_y": 0.69, "lobe_s": 0.32, "lobe_h": 0.145, "bend": 0.18,  "sub_low": true},
		{"ang": 1.48,  "reach": 0.61, "end_y": 0.74, "lobe_s": 0.32, "lobe_h": 0.150, "bend": -0.20, "sub_low": false},
		{"ang": 2.48,  "reach": 0.60, "end_y": 0.68, "lobe_s": 0.32, "lobe_h": 0.145, "bend": 0.22,  "sub_low": true},
		{"ang": -2.72, "reach": 0.59, "end_y": 0.73, "lobe_s": 0.32, "lobe_h": 0.150, "bend": -0.18, "sub_low": false},
		{"ang": -1.62, "reach": 0.61, "end_y": 0.76, "lobe_s": 0.32, "lobe_h": 0.150, "bend": 0.16,  "sub_low": false},
		{"ang": -0.58, "reach": 0.59, "end_y": 0.67, "lobe_s": 0.32, "lobe_h": 0.145, "bend": -0.22, "sub_low": true},
	]

	var beard_anchors: Array[Vector3] = []

	for i: int in range(bough_specs.size()):
		var spec: Dictionary = bough_specs[i]
		var ang: float = float(spec["ang"]) + rng.randf_range(-0.07, 0.07)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var perp_xz := Vector3(-dir_xz.z, 0.0, dir_xz.x)
		var reach: float = canopy_radius * float(spec["reach"])
		var end_y: float = tree_height * float(spec["end_y"])
		var bend_s: float = float(spec["bend"])

		var start_y: float = fork_y + float(i % 3) * 0.22
		var dy: float = end_y - start_y
		var p0: Vector3 = Vector3(dir_xz.x * trunk_radius * 0.14, start_y, dir_xz.z * trunk_radius * 0.14)
		# Đường cong 5 điểm uốn chữ S mở khủy cành tự nhiên thay vì gậy thẳng đơ
		var p1: Vector3 = p0 + dir_xz * (reach * 0.28) + perp_xz * (bend_s * 0.55) + Vector3(0.0, dy * 0.26, 0.0)
		var p2: Vector3 = p0 + dir_xz * (reach * 0.58) + perp_xz * (bend_s * 1.15) + Vector3(0.0, dy * 0.54, 0.0)
		var p3: Vector3 = p0 + dir_xz * (reach * 0.84) + perp_xz * (bend_s * 0.65) + Vector3(0.0, dy * 0.80, 0.0)
		var p4: Vector3 = p0 + dir_xz * reach + Vector3(0.0, dy, 0.0)

		if i == 0:
			var twin_base := Vector3(dir_xz.x * trunk_radius * 0.58, 0.0, dir_xz.z * trunk_radius * 0.58)
			var twin_knees := Vector3(dir_xz.x * trunk_radius * 0.68, fork_y * 0.68, dir_xz.z * trunk_radius * 0.68)
			p0 = Vector3(dir_xz.x * trunk_radius * 0.74, start_y + 0.10, dir_xz.z * trunk_radius * 0.74)
			p1 = p0 + dir_xz * (reach * 0.26) + perp_xz * (bend_s * 0.50) + Vector3(0.0, dy * 0.26, 0.0)
			p2 = p0 + dir_xz * (reach * 0.56) + perp_xz * (bend_s * 1.05) + Vector3(0.0, dy * 0.54, 0.0)
			p3 = p0 + dir_xz * (reach * 0.80) + perp_xz * (bend_s * 0.55) + Vector3(0.0, dy * 0.80, 0.0)
			p4 = p0 + dir_xz * (reach * 0.94) + Vector3(0.0, dy, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_smooth_pale",
				[
					twin_base,
					Vector3(twin_base.x, 0.28, twin_base.z),
					twin_knees,
					p0,
					p1,
					p2,
					p3,
					p4,
				],
				[
					trunk_radius * 0.48,
					trunk_radius * 0.44,
					trunk_radius * 0.39,
					trunk_radius * 0.34,
					trunk_radius * 0.27,
					trunk_radius * 0.21,
					trunk_radius * 0.15,
					trunk_radius * 0.09,
				],
				8,
				lo_bark,
				hi_bark,
				true,
				true
			)
		else:
			FloraPalette.add_branch_chain(
				b,
				"bark_smooth_pale",
				[p0, p1, p2, p3, p4],
				[
					trunk_radius * 0.38,
					trunk_radius * 0.30,
					trunk_radius * 0.22,
					trunk_radius * 0.15,
					trunk_radius * 0.09,
				],
				8,
				lo_bark,
				hi_bark,
				false,
				true
			)

		# Lưu điểm treo rèm rễ khí sinh ngay MẶT NGOÀI nách chạc chữ V (y ~ 2.6..4.0m) để thấy rõ 360°!
		var anchor_a: Vector3 = p1 + dir_xz * 0.06
		var anchor_b: Vector3 = p1.lerp(p2, 0.35) + dir_xz * 0.04
		beard_anchors.append(anchor_a)
		beard_anchors.append(anchor_b)

		# Hai nhánh cấp 2 uốn cong vươn ôm trọn vào trong vòm tán (không chọc gậy trần ra ngoài lá)
		for side_sign: float in [-1.0, 1.0]:
			var sub_ang: float = ang + side_sign * rng.randf_range(0.34, 0.52)
			var sub_dir := Vector3(cos(sub_ang), 0.0, sin(sub_ang))
			var sub_perp := Vector3(-sub_dir.z, 0.0, sub_dir.x)
			var sub_base: Vector3 = p1.lerp(p2, 0.35) if side_sign < 0.0 else p2
			var sub_len: float = canopy_radius * rng.randf_range(0.22, 0.30)
			var sub_rise: float = tree_height * rng.randf_range(0.14, 0.19)
			var sub_m1: Vector3 = sub_base + sub_dir * (sub_len * 0.45) + sub_perp * (side_sign * 0.14) + Vector3(0.0, sub_rise * 0.42, 0.0)
			var sub_tip: Vector3 = sub_base + sub_dir * sub_len + Vector3(0.0, sub_rise, 0.0)

			FloraPalette.add_branch_chain(
				b,
				"bark_smooth_pale",
				[sub_base, sub_m1, sub_tip],
				[trunk_radius * 0.18, trunk_radius * 0.11, trunk_radius * 0.05],
				6,
				lo_bark,
				hi_bark,
				false,
				true
			)

			# Nhánh cấp 3 đan chéo đỡ lõi vòm lá
			var tw_ang: float = sub_ang - side_sign * 0.32
			var tw_tip: Vector3 = sub_m1 + Vector3(cos(tw_ang), 0.0, sin(tw_ang)) * (sub_len * 0.44) + Vector3(0.0, sub_rise * 0.45, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_smooth_pale",
				[sub_m1, tw_tip],
				[trunk_radius * 0.095, trunk_radius * 0.042],
				5,
				lo_bark,
				hi_bark,
				false,
				true
			)

		# Nhánh thấp nhẹ ôm dưới 3 phía tán tạo lớp vòm bậc thang phong phú
		if bool(spec["sub_low"]):
			var low_ang: float = ang + (0.26 if i % 2 == 0 else -0.26)
			var low_dir := Vector3(cos(low_ang), 0.0, sin(low_ang))
			var low_base: Vector3 = p1.lerp(p2, 0.28)
			var low_tip: Vector3 = low_base + low_dir * (canopy_radius * 0.28) + Vector3(0.0, tree_height * 0.10, 0.0)
			FloraPalette.add_branch_chain(
				b,
				"bark_smooth_pale",
				[low_base, low_base.lerp(low_tip, 0.52) + Vector3(0.0, 0.18, 0.0), low_tip],
				[trunk_radius * 0.15, trunk_radius * 0.095, trunk_radius * 0.048],
				6,
				lo_bark,
				hi_bark,
				false,
				true
			)
			var low_lobe_r := Vector3(canopy_radius * 0.25, tree_height * 0.09, canopy_radius * 0.25)
			FloraPalette.add_foliage_cloud(b, "ficus_banyan", low_tip + Vector3(0.0, 0.34, 0.0), low_lobe_r, 14, 1.08, rng, 0.42)

		# Cụm tán vòm chính đầu cành chữ V (6 cụm dày đặc bao trọn ngọn cành cấp 2-3)
		var lobe_rad_xz: float = canopy_radius * float(spec["lobe_s"])
		var lobe_rad_y: float = tree_height * float(spec["lobe_h"])
		var lobe_center: Vector3 = p4 + Vector3(0.0, 0.20, 0.0)
		FloraPalette.add_foliage_cloud(
			b,
			"ficus_banyan",
			lobe_center,
			Vector3(lobe_rad_xz, lobe_rad_y, lobe_rad_xz),
			23,
			1.22,
			rng,
			0.40
		)

	# -------------------------------------------------------------------------
	# 4. TRỤC NGỌN TRUNG TÂM & 3 VÒM TÁN TẦNG CAO CHỐT CHIỀU CAO 10.50m
	# -------------------------------------------------------------------------
	var leader_p1 := Vector3(0.06, tree_height * 0.42, -0.08)
	var leader_p2 := Vector3(-0.08, tree_height * 0.65, 0.06)
	var leader_top := Vector3(0.02, tree_height * 0.80, -0.02)
	FloraPalette.add_branch_chain(
		b,
		"bark_smooth_pale",
		[hub_pt - Vector3(0.0, 0.16, 0.0), leader_p1, leader_p2, leader_top],
		[trunk_radius * 0.34, trunk_radius * 0.25, trunk_radius * 0.16, trunk_radius * 0.085],
		8,
		lo_bark,
		hi_bark,
		false,
		true
	)

	# Hai nhánh vai trên vươn đỡ 2 vòm tán tầng 2 nối khít giữa 6 vòm ngoài và chóp đỉnh
	var shoulder_specs: Array = [
		{"dir": Vector3(0.84, 0.0, 0.54),   "t": 0.42, "rise": 0.18},
		{"dir": Vector3(-0.82, 0.0, -0.57), "t": 0.62, "rise": 0.17},
	]
	for s_i: int in range(shoulder_specs.size()):
		var sh: Dictionary = shoulder_specs[s_i]
		var sd: Vector3 = sh["dir"]
		var s_start: Vector3 = leader_p1.lerp(leader_p2, float(sh["t"]))
		var s_tip: Vector3 = s_start + sd * (canopy_radius * 0.35) + Vector3(0.0, tree_height * float(sh["rise"]), 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_smooth_pale",
			[s_start, s_start.lerp(s_tip, 0.5) + Vector3(0.0, 0.24, 0.0), s_tip],
			[trunk_radius * 0.18, trunk_radius * 0.12, trunk_radius * 0.06],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)
		var sh_r := Vector3(canopy_radius * 0.37, tree_height * 0.135, canopy_radius * 0.36)
		FloraPalette.add_foliage_cloud(b, "ficus_banyan", s_tip + Vector3(0.0, 0.20, 0.0), sh_r, 21, 1.24, rng, 0.40)

	# Vòm đỉnh trung tâm vươn tròn đầy đạt chuẩn chiều cao tree_height = 10.50m
	var crown_r := Vector3(canopy_radius * 0.44, tree_height * 0.142, canopy_radius * 0.44)
	var crown_c := Vector3(0.02, tree_height * 0.838, -0.02)
	FloraPalette.add_foliage_cloud(b, "ficus_banyan", crown_c, crown_r, 26, 1.26, rng, 0.38)

	# -------------------------------------------------------------------------
	# 5. CHÙM RÈM RỄ KHÍ SINH NÂU ĐỎ DÀY ĐẶC BUÔNG MẶT NGOÀI NÁCH CHẠC (IMG_5271 & IMG_5312)
	# Giữ r_xz >= trunk_radius * 1.12 để KHÔNG bị nuốt chìm vào trong lõi thân gỗ!
	# -------------------------------------------------------------------------
	for a_i: int in range(beard_anchors.size()):
		var anchor: Vector3 = beard_anchors[a_i]
		var out_xz := Vector3(anchor.x, 0.0, anchor.z)
		if out_xz.length_squared() < 1e-4:
			out_xz = Vector3.BACK
		else:
			out_xz = out_xz.normalized()
		var tang_xz := Vector3(-out_xz.z, 0.0, out_xz.x)

		var strands: int = 3 if (a_i % 2 == 0) else 2
		for k: int in range(strands):
			var spread_t: float = (float(k) - float(strands - 1) * 0.5) * 0.11
			var top_p: Vector3 = anchor + tang_xz * spread_t + out_xz * rng.randf_range(0.02, 0.09) + Vector3(0.0, rng.randf_range(-0.08, 0.08), 0.0)
			var drop_len: float = rng.randf_range(1.15, 2.25)
			var bot_y: float = maxf(0.85, top_p.y - drop_len)
			var cur_len: float = top_p.y - bot_y
			if cur_len < 0.45:
				continue

			# Rủ mềm sát bề mặt ngoài thân cây (min bán kính = trunk_radius * 1.14) tạo rèm rễ khí sinh rõ nét 360°
			var top_r: float = Vector2(top_p.x, top_p.z).length()
			var bot_r: float = maxf(trunk_radius * 1.14, top_r * rng.randf_range(0.76, 0.94))
			var mid_r: float = lerpf(top_r, bot_r, 0.52)
			var w1: float = rng.randf_range(-0.06, 0.06)
			var w2: float = rng.randf_range(-0.07, 0.07)

			var b_p1: Vector3 = out_xz * lerpf(top_r, mid_r, 0.55) + tang_xz * (spread_t + w1) + Vector3(0.0, top_p.y - cur_len * 0.34, 0.0)
			var b_p2: Vector3 = out_xz * mid_r + tang_xz * (spread_t + w2) + Vector3(0.0, top_p.y - cur_len * 0.68, 0.0)
			var b_p3: Vector3 = out_xz * bot_r + tang_xz * (spread_t + w1 * 0.6) + Vector3(0.0, bot_y, 0.0)

			FloraPalette.add_branch_chain(
				b,
				"palm_spathe_dry",
				[top_p, b_p1, b_p2, b_p3],
				[0.028, 0.021, 0.014, 0.008],
				5,
				lo_beard,
				hi_beard,
				true,
				true
			)

	root.add_child(b.commit("CaySanhCoThuSanTruongMesh", true))
