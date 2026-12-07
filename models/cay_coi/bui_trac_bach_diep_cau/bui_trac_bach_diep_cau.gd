@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bụi Trắc Bách Diệp Cắt Tỉa Hình Cầu Tròn (Platycladus orientalis — TĨNH 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5392.jpg, IMG_5393.jpg, IMG_5328.jpg (`SPEC_ITEMS.json`: cao 1.55m, BK tán 0.86m, BK gốc 0.060m).
## Hợp đồng: 1 u = 1 m = 32 texels, Nearest, Origin (0, 0, 0) tại tâm đáy gốc tiếp đất (min_y = 0.0), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.90, 2.40, 0.05) var bush_height: float = 1.55:
	set(v):
		bush_height = clampf(v, 0.90, 2.40)
		_queue()

@export_range(0.45, 1.35, 0.02) var canopy_radius: float = 0.86:
	set(v):
		canopy_radius = clampf(v, 0.45, 1.35)
		_queue()

@export_range(0.03, 0.12, 0.005) var trunk_radius: float = 0.06:
	set(v):
		trunk_radius = clampf(v, 0.03, 0.12)
		_queue()

@export var seed_val: int = 5392:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_f: float = maxf(0.55, canopy_radius * 0.64)
	var local_rect := Rect2(-half_f, -half_f, half_f * 2.0, half_f * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _add_thuja_spray_cluster(
	b: Variant,
	pos: Vector3,
	center: Vector3,
	inv_r2: Vector3,
	card_size: float,
	ao_scale: float,
	planes_count: int,
	rng: RandomNumberGenerator,
	max_y_clamp: float,
	max_r_clamp: float
) -> void:
	var rel_c: Vector3 = pos - center
	var base_n := Vector3(rel_c.x * inv_r2.x, rel_c.y * inv_r2.y, rel_c.z * inv_r2.z)
	if base_n.length_squared() < 1e-6:
		base_n = Vector3.UP
	else:
		base_n = base_n.normalized()

	var key_dir := Vector3(-0.36, 0.85, -0.38).normalized()
	var kd: float = base_n.dot(key_dir)
	var mass_v: float = 1.02 if kd > 0.34 else (0.90 if kd > -0.18 else 0.74)
	var base_yaw: float = rng.randf() * TAU

	for p_idx: int in range(planes_count):
		var yaw: float = base_yaw + float(p_idx) * (PI / float(maxi(1, planes_count)))
		var pitch_deg: float = 12.0 + rng.randf_range(-5.0, 6.0)
		if p_idx == 1:
			pitch_deg = 24.0 + rng.randf_range(-5.0, 6.0)
		elif p_idx >= 2:
			pitch_deg = 40.0 + rng.randf_range(-6.0, 8.0)
		var pitch: float = deg_to_rad(pitch_deg)
		var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
		var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
		var up_ax: Vector3 = fwd.cross(right_ax).normalized()
		var bas := Basis(right_ax, up_ax, fwd)

		var hs: float = card_size * (0.46 if p_idx >= 2 else 0.50)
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
			if q.y < 0.08:
				q.y = 0.08
			elif q.y > max_y_clamp:
				q.y = max_y_clamp
			var r_xz: float = Vector2(q.x, q.z).length()
			if r_xz > max_r_clamp and r_xz > 1e-5:
				var sc: float = max_r_clamp / r_xz
				q.x *= sc
				q.z *= sc
			pts.append(q)

			var rq: Vector3 = q - center
			var sph_n := Vector3(rq.x * inv_r2.x, rq.y * inv_r2.y, rq.z * inv_r2.z)
			if sph_n.length_squared() < 1e-6:
				sph_n = base_n
			else:
				sph_n = sph_n.normalized()
			var vn: Vector3 = (sph_n * 0.90 + fwd * 0.10).normalized()
			nrms.append(vn)

			var h_norm: float = clampf((q.y - 0.25) / maxf(0.25, max_y_clamp - 0.25), 0.0, 1.0)
			var ao: float = clampf((0.50 + 0.34 * h_norm + 0.16 * vn.y) * ao_scale * mass_v, 0.38, 0.98)
			cols.append(Color(ao, ao, ao))

		b.tri("thuja_cypress", [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
		b.tri("thuja_cypress", [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["thuja_cypress"])

	# Tinh chỉnh vật liệu Trắc bách diệp về đúng sắc xanh rêu ô-liu dịu thực địa IMG_5392..5393, chống lóa bạc góc lưng -Z
	var mat_thuja: ShaderMaterial = b.mats["thuja_cypress"]
	mat_thuja.set_shader_parameter("tint", Color(0.76, 0.78, 0.62))
	mat_thuja.set_shader_parameter("rough", 0.88)
	mat_thuja.set_shader_parameter("spec", 0.08)
	mat_thuja.set_shader_parameter("translucent", Color(0.10, 0.18, 0.08))

	var lo_bark := Color(0.60, 0.55, 0.58)
	var hi_bark := Color(0.92, 0.88, 0.86)
	var h: float = bush_height
	var r_can: float = canopy_radius
	var r_tr: float = trunk_radius

	# -------------------------------------------------------------------------
	# 1. GỐC THÂN CHÍNH & CỔ RỄ NGẮN TIẾP ĐẤT (y = 0.000, kín nắp đáy bottom=true)
	# -------------------------------------------------------------------------
	FloraPalette.add_buttress_roots(
		b,
		"bark_thuja_redbrown",
		Vector3.ZERO,
		r_tr * 0.95,
		4,
		r_tr * 1.45,
		0.11,
		rng,
		lo_bark,
		hi_bark
	)

	# Thân chính uốn nhẹ xuyên lên lõi bụi đỡ hệ cành trên (cắt kín nắp đáy y = 0.0)
	var trunk_pts: Array = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.008, h * 0.11, 0.006),
		Vector3(-0.006, h * 0.24, 0.010),
		Vector3(0.010, h * 0.44, -0.006),
		Vector3(0.004, h * 0.66, 0.004),
	]
	var trunk_rads: Array = [
		r_tr * 1.22,
		r_tr * 0.96,
		r_tr * 0.74,
		r_tr * 0.46,
		r_tr * 0.20,
	]
	FloraPalette.add_branch_chain(
		b,
		"bark_thuja_redbrown",
		trunk_pts,
		trunk_rads,
		9,
		lo_bark,
		hi_bark,
		true,
		true
	)

	# Thân phụ ôm sát gốc tạo dáng bụi cổ thụ thấp như IMG_5392
	for sub_i: int in range(2):
		var s_ang: float = 0.85 + float(sub_i) * 3.05 + rng.randf_range(-0.25, 0.25)
		var s_dir := Vector3(cos(s_ang), 0.0, sin(s_ang))
		var s_pts: Array = [
			Vector3(s_dir.x * r_tr * 0.42, 0.0, s_dir.z * r_tr * 0.42),
			Vector3(s_dir.x * r_tr * 0.95, h * 0.14, s_dir.z * r_tr * 0.95),
			Vector3(s_dir.x * (r_can * 0.24), h * 0.34, s_dir.z * (r_can * 0.24)),
			Vector3(s_dir.x * (r_can * 0.36), h * 0.58, s_dir.z * (r_can * 0.36)),
		]
		var s_rads: Array = [r_tr * 0.56, r_tr * 0.42, r_tr * 0.28, r_tr * 0.14]
		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			s_pts,
			s_rads,
			7,
			lo_bark,
			hi_bark,
			true,
			true
		)

	# -------------------------------------------------------------------------
	# 2. LỒNG 8 NHÁNH CÀNH MẢNH ĐAN CHÉO LỘ THOÁNG Ở CHÂN BỤI (y = 0.08..0.52m)
	#    Đặc trưng nhận diện trực tiếp từ IMG_5392.jpg & IMG_5393.jpg!
	# -------------------------------------------------------------------------
	var lower_branch_count: int = 8
	for i: int in range(lower_branch_count):
		var ang: float = TAU * float(i) / float(lower_branch_count) + 0.22 + rng.randf_range(-0.16, 0.16)
		var dir_xz := Vector3(cos(ang), 0.0, sin(ang))
		var side_xz := Vector3(-sin(ang), 0.0, cos(ang))
		var start_y: float = lerpf(h * 0.06, h * 0.22, float((i * 3) % lower_branch_count) / float(lower_branch_count - 1))
		var reach: float = r_can * rng.randf_range(0.58, 0.70)
		var curve_sway: float = rng.randf_range(-0.08, 0.08)

		var p0 := Vector3(0.0, start_y, 0.0)
		var p1: Vector3 = dir_xz * (reach * 0.36) + side_xz * (curve_sway * 0.5) + Vector3(0.0, start_y + h * 0.06, 0.0)
		var p2: Vector3 = dir_xz * (reach * 0.74) + side_xz * curve_sway + Vector3(0.0, h * rng.randf_range(0.21, 0.28), 0.0)
		var p3: Vector3 = dir_xz * reach + side_xz * (curve_sway * 0.7) + Vector3(0.0, h * rng.randf_range(0.39, 0.49), 0.0)

		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			[p0, p1, p2, p3],
			[r_tr * 0.34, r_tr * 0.26, r_tr * 0.18, r_tr * 0.11],
			6,
			lo_bark,
			hi_bark,
			false,
			true
		)

		# 2 cành nhánh phụ đan chéo vòng ôm gầm tán (tạo mạng cành mảnh cực giống ảnh thật)
		for twig_s: int in range(2):
			var sgn: float = -1.0 if twig_s == 0 else 1.0
			var fork_orig: Vector3 = p1.lerp(p2, 0.25 if twig_s == 0 else 0.72)
			var twig_ang: float = ang + sgn * rng.randf_range(0.42, 0.68)
			var t_dir := Vector3(cos(twig_ang), 0.0, sin(twig_ang))
			var t_len: float = r_can * rng.randf_range(0.26, 0.40)
			var t_mid: Vector3 = fork_orig + t_dir * (t_len * 0.52) + Vector3(0.0, h * 0.07, 0.0)
			var t_tip: Vector3 = fork_orig + t_dir * t_len + Vector3(0.0, h * rng.randf_range(0.19, 0.28), 0.0)
			# Kẹp đầu cành phụ nằm gọn trong bán kính tán để không chọc que ra ngoài mép lá
			var tip_r: float = Vector2(t_tip.x, t_tip.z).length()
			if tip_r > r_can * 0.68:
				var k_lim: float = (r_can * 0.68) / tip_r
				t_tip.x *= k_lim
				t_tip.z *= k_lim
			FloraPalette.add_branch_chain(
				b,
				"bark_thuja_redbrown",
				[fork_orig, t_mid, t_tip],
				[r_tr * 0.16, r_tr * 0.12, r_tr * 0.08],
				5,
				lo_bark,
				hi_bark,
				false,
				true
			)

	# 6 cành xương tầng trên bên trong lõi tán (đảm bảo góc nhìn thấp không thấy tán lơ lửng)
	var upper_branch_count: int = 6
	for u_i: int in range(upper_branch_count):
		var u_ang: float = TAU * float(u_i) / float(upper_branch_count) + 0.55 + rng.randf_range(-0.18, 0.18)
		var u_dir := Vector3(cos(u_ang), 0.0, sin(u_ang))
		var u_y0: float = lerpf(h * 0.28, h * 0.52, float(u_i) / float(upper_branch_count - 1))
		var u_reach: float = r_can * rng.randf_range(0.48, 0.68)
		var u_p0 := Vector3(0.0, u_y0, 0.0)
		var u_p1: Vector3 = u_dir * (u_reach * 0.52) + Vector3(0.0, u_y0 + h * 0.16, 0.0)
		var u_p2: Vector3 = u_dir * u_reach + Vector3(0.0, minf(h * 0.82, u_y0 + h * 0.34), 0.0)
		FloraPalette.add_branch_chain(
			b,
			"bark_thuja_redbrown",
			[u_p0, u_p1, u_p2],
			[r_tr * 0.26, r_tr * 0.17, r_tr * 0.09],
			5,
			lo_bark,
			hi_bark,
			false,
			true
		)

	# -------------------------------------------------------------------------
	# 3. KHỐI TÁN CẦU TRÒN DẸT TRẮC BÁCH DIỆP (y = 0.28..1.55m, BK tán = 0.86m)
	# -------------------------------------------------------------------------
	var canopy_center := Vector3(0.0, h * 0.62, 0.0)
	var env_rx: float = r_can
	var env_ry: float = h * 0.38
	var inv_r2 := Vector3(
		1.0 / (env_rx * env_rx),
		1.0 / (env_ry * env_ry),
		1.0 / (env_rx * env_rx)
	)

	# 3A. Lõi tán tối sâu bên trong (chặn ánh sáng xuyên thủng tâm bụi)
	var core_count: int = 24
	for c_i: int in range(core_count):
		var fi: float = (float(c_i) + 0.5) / float(core_count)
		var phi: float = acos(clampf(1.0 - 1.72 * fi, -0.74, 0.96))
		var theta: float = float(c_i) * 2.39996323 + rng.randf_range(-0.25, 0.25)
		var d := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
		var shell_c: float = rng.randf_range(0.24, 0.56)
		var c_pos: Vector3 = canopy_center + Vector3(d.x * r_can * 0.78, d.y * (h * 0.32), d.z * r_can * 0.78) * shell_c
		if c_pos.y < h * 0.36:
			c_pos.y = h * 0.36
		_add_thuja_spray_cluster(
			b,
			c_pos,
			canopy_center,
			inv_r2,
			0.36,
			0.68,
			2,
			rng,
			h,
			r_can
		)

	# 3B. Lớp vỏ cầu tròn dẹt chính (tán dày mịn 360°, dùng hàm chuẩn `add_trimmed_bush_mass` của FloraPalette)
	# Trừ bù nửa kích thước card (0.125m) để tổng kích thước AABB khớp chính xác 1.72 x 1.55 m!
	var shell_hx: float = maxf(0.18, r_can - 0.125)
	var shell_hy: float = maxf(0.18, h * 0.32)
	var shell_center := Vector3(0.0, h * 0.62, 0.0)
	FloraPalette.add_trimmed_bush_mass(
		b,
		"thuja_cypress",
		shell_center,
		Vector3(shell_hx, shell_hy, shell_hx),
		"sphere",
		72,
		0.31,
		rng
	)

	# 3C. Vành lá vảy mặt ngoài + chỏm vòm mềm (tạo độ lông xù đặc trưng Trắc bách diệp cắt tỉa tự nhiên)
	var outer_count: int = 44
	for o_i: int in range(outer_count):
		var fi: float = (float(o_i) + 0.5) / float(outer_count)
		# Tập trung từ vai dưới lên chỏm đỉnh (cos(phi) từ +0.98 xuống -0.60) để đáy tâm vẫn thoáng cành!
		var cos_phi: float = lerpf(0.97, -0.60, fi)
		var sin_phi: float = sqrt(maxf(0.0, 1.0 - cos_phi * cos_phi))
		var theta: float = float(o_i) * 2.39996323 + rng.randf_range(-0.22, 0.22)
		var d := Vector3(sin_phi * cos(theta), cos_phi, sin_phi * sin(theta))
		var rad_scale: float = rng.randf_range(0.84, 0.98)
		var pos_o: Vector3 = canopy_center + Vector3(
			d.x * (r_can - 0.12) * rad_scale,
			d.y * (h * 0.32) * rad_scale,
			d.z * (r_can - 0.12) * rad_scale
		)
		var card_s: float = rng.randf_range(0.24, 0.31)
		_add_thuja_spray_cluster(
			b,
			pos_o,
			canopy_center,
			inv_r2,
			card_s,
			0.96,
			3,
			rng,
			h,
			r_can
		)

	# 3D. Vành rèm lá mép ngoài thấp (r = 0.50..0.76m, y_mép = 0.28..0.44m) ôm đầu 8 nhánh cành dưới
	#     trong khi giữ rỗng thoáng vùng lõi gốc (r < 0.36m, y < 0.42m) lộ đẹp 8 nhánh cành nâu đỏ!
	var skirt_count: int = 20
	for sk_i: int in range(skirt_count):
		var sk_ang: float = TAU * float(sk_i) / float(skirt_count) + rng.randf_range(-0.14, 0.14)
		var sk_r: float = r_can * rng.randf_range(0.62, 0.84)
		var sk_y: float = h * rng.randf_range(0.27, 0.36)
		var sk_pos := Vector3(cos(sk_ang) * sk_r, sk_y, sin(sk_ang) * sk_r)
		_add_thuja_spray_cluster(
			b,
			sk_pos,
			canopy_center,
			inv_r2,
			rng.randf_range(0.22, 0.27),
			0.82,
			2,
			rng,
			h,
			r_can
		)

	# 3E. Khóa kín chỏm đỉnh vòm (xóa khe hở nhìn thấy trời trắng trên đỉnh ở view_front / view_back)
	for top_i: int in range(10):
		var t_ang: float = TAU * float(top_i) / 10.0 + rng.randf_range(-0.2, 0.2)
		var t_r: float = r_can * rng.randf_range(0.08, 0.34)
		var t_y: float = h * rng.randf_range(0.84, 0.93)
		var t_pos := Vector3(cos(t_ang) * t_r, t_y, sin(t_ang) * t_r)
		_add_thuja_spray_cluster(
			b,
			t_pos,
			canopy_center,
			inv_r2,
			rng.randf_range(0.25, 0.30),
			0.94,
			3,
			rng,
			h,
			r_can
		)

	root.add_child(b.commit("BuiTracBachDiepCauMesh", true))
