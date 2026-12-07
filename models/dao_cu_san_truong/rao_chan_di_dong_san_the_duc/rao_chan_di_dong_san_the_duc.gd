@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (TĨNH 100%, 0 hoạt ảnh) — Rào Chắn Khung Ống Thép Di Động Chân Chữ A/T & Cọc Tiêu Phản Quang Đỏ Trắng Sân Thể Dục.
## Tham chiếu thực địa: IMG_5249.jpg, IMG_5253.jpg, IMG_5254.jpg (2.40 × 0.48 × 1.05 m, chuẩn 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy chân đế rào chắn & cọc tiêu (min_y = 0.000), mặt lưới chắn hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.40, 2.80, 0.02) var barrier_width: float = 2.00:
	set(v):
		barrier_width = clampf(v, 1.40, 2.80)
		_queue()

@export_range(0.85, 1.35, 0.01) var barrier_height: float = 1.05:
	set(v):
		barrier_height = clampf(v, 0.85, 1.35)
		_queue()

@export_range(0.36, 0.68, 0.01) var foot_depth: float = 0.48:
	set(v):
		foot_depth = clampf(v, 0.36, 0.68)
		_queue()

@export var show_bollard: bool = true:
	set(v):
		show_bollard = v
		_queue()

@export_range(0.75, 1.15, 0.01) var bollard_height: float = 0.92:
	set(v):
		bollard_height = clampf(v, 0.75, 1.15)
		_queue()

@export_range(0.06, 0.35, 0.01) var bollard_gap: float = 0.12:
	set(v):
		bollard_gap = clampf(v, 0.06, 0.35)
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


static func clear_caches() -> void:
	pass


func _total_width_x() -> float:
	if show_bollard:
		return barrier_width + bollard_gap + 0.28
	return barrier_width


func footprint_world() -> Rect2:
	var tw: float = _total_width_x()
	var local_rect := Rect2(-tw * 0.5, -foot_depth * 0.5, tw, foot_depth)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _tune_shader_mat(base_mat: Material, hex_cols: Array, rough: float, spec: float, bump: float) -> ShaderMaterial:
	var mt: ShaderMaterial = (base_mat.duplicate() as ShaderMaterial)
	for i: int in range(4):
		mt.set_shader_parameter("c%d" % i, Color.html(String(hex_cols[i])))
	mt.set_shader_parameter("rough", rough)
	mt.set_shader_parameter("spec", spec)
	mt.set_shader_parameter("bump", bump)
	return mt


func _build_materials() -> Dictionary:
	var mats: Dictionary = FloraPalette.materials()
	# Chỉnh ramp 4-tone công nghiệp bám ảnh IMG_5253 / IMG_5254, chống cháy trắng mặt -Z dưới nắng studio
	mats["galvanized_steel"] = _tune_shader_mat(
		mats["galvanized_steel"],
		["#363d47", "#4f5866", "#6c7685", "#8c96a4"],
		0.56,
		0.34,
		0.04
	)
	mats["galvanized_wire"] = _tune_shader_mat(
		mats["galvanized_steel"],
		["#2b313a", "#414955", "#5a6371", "#76808f"],
		0.54,
		0.30,
		0.02
	)
	mats["inox_chrome"] = _tune_shader_mat(
		mats["inox_bright"],
		["#333d4b", "#505c6d", "#748296", "#9ba9bc"],
		0.38,
		0.48,
		0.00
	)
	mats["pccc_red_paint"] = _tune_shader_mat(
		mats["pccc_red_paint"],
		["#4b1016", "#7a1920", "#ad2529", "#d43c36"],
		0.50,
		0.28,
		0.02
	)
	mats["sign_white_board"] = _tune_shader_mat(
		mats["sign_white_board"],
		["#646b76", "#838a96", "#a4abb5", "#c8cdd4"],
		0.64,
		0.16,
		0.02
	)
	mats["rubber_hose_black"] = _tune_shader_mat(
		mats["rubber_hose_black"],
		["#0d0f14", "#171a22", "#252933", "#373c48"],
		0.84,
		0.14,
		0.04
	)
	return mats


func _add_cylinder_x(
	b: Builder,
	mat_key: String,
	center: Vector3,
	radius: float,
	half_len_x: float,
	sides: int,
	lo: Color,
	hi: Color
) -> void:
	var n_sides: int = maxi(6, sides)
	var x0: float = center.x - half_len_x
	var x1: float = center.x + half_len_x
	var c_left := Vector3(x0, center.y, center.z)
	var c_right := Vector3(x1, center.y, center.z)

	for s: int in range(n_sides):
		# Bắt đầu từ -PI/2 để đỉnh thấp nhất nằm chính xác tại y = center.y - radius (0.000m)
		var a0: float = -PI * 0.5 + TAU * float(s) / float(n_sides)
		var a1: float = -PI * 0.5 + TAU * float(s + 1) / float(n_sides)
		var s0: float = sin(a0)
		var c0: float = cos(a0)
		var s1: float = sin(a1)
		var c1: float = cos(a1)

		var p00 := Vector3(x0, center.y + s0 * radius, center.z + c0 * radius)
		var p10 := Vector3(x1, center.y + s0 * radius, center.z + c0 * radius)
		var p11 := Vector3(x1, center.y + s1 * radius, center.z + c1 * radius)
		var p01 := Vector3(x0, center.y + s1 * radius, center.z + c1 * radius)

		var n0 := Vector3(0.0, s0, c0).normalized()
		var n1 := Vector3(0.0, s1, c1).normalized()
		var col0: Color = lo.lerp(hi, clampf(s0 * 0.5 + 0.5, 0.0, 1.0))
		var col1: Color = lo.lerp(hi, clampf(s1 * 0.5 + 0.5, 0.0, 1.0))

		b.tri(mat_key, [p00, p10, p11], [n0, n0, n1], Builder.NO_UV, [col0, col0, col1])
		b.tri(mat_key, [p00, p11, p01], [n0, n1, n1], Builder.NO_UV, [col0, col1, col1])

		var col_mid: Color = lo.lerp(hi, 0.55)
		b.tri(mat_key, [c_left, p01, p00], [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], Builder.NO_UV, [col_mid, col1, col0])
		b.tri(mat_key, [c_right, p10, p11], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], Builder.NO_UV, [col_mid, col0, col1])


func _add_caster_wheel(b: Builder, pos_x: float, pos_z: float, wheel_r: float) -> void:
	var lo_rub := Color(0.72, 0.74, 0.78)
	var hi_rub := Color(0.92, 0.93, 0.96)
	var lo_st := Color(0.70, 0.73, 0.78)
	var hi_st := Color(0.92, 0.94, 0.96)

	# 1. Bánh xe cao su đen chạm khít y = 0.000m (tâm tại y = wheel_r)
	var wheel_c := Vector3(pos_x, wheel_r, pos_z)
	_add_cylinder_x(b, "rubber_hose_black", wheel_c, wheel_r, 0.0095, 14, lo_rub, hi_rub)
	# Moay-ơ trục thép sáng ở tâm bánh
	_add_cylinder_x(b, "inox_chrome", wheel_c, wheel_r * 0.44, 0.011, 10, lo_st, hi_st)
	_add_cylinder_x(b, "inox_chrome", wheel_c, 0.0042, 0.0175, 8, lo_st, hi_st)

	# 2. Càng thép chữ U ôm 2 bên bánh xe + cầu vòm càng (bật bottom = true)
	var fork_bot: float = wheel_r - 0.005
	var fork_top: float = wheel_r * 2.0 + 0.007
	var fork_h: float = fork_top - fork_bot
	var fork_cy: float = fork_bot + fork_h * 0.5
	for side_x: float in [-1.0, 1.0]:
		var plate_xf := Transform3D(Basis.IDENTITY, Vector3(pos_x + side_x * 0.0132, fork_cy, pos_z))
		b.box("galvanized_steel", plate_xf, Vector3(0.0042, fork_h, 0.028), lo_st, hi_st, true)
	b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(pos_x, fork_top + 0.002, pos_z)), Vector3(0.030, 0.004, 0.028), lo_st, hi_st, true)

	# 3. Cổ xoay bi trụ tròn + mặt bích bắt vít lên mặt dưới thanh chân đế chữ T
	var stem_prof: Array[Vector2] = [
		Vector2(0.013, fork_top + 0.003),
		Vector2(0.013, fork_top + 0.009),
		Vector2(0.010, fork_top + 0.011),
	]
	FloraPalette.add_revolved_profile(b, "inox_chrome", Vector3(pos_x, 0.0, pos_z), stem_prof, 10, true, true, lo_st, hi_st)
	var plate_y: float = fork_top + 0.013
	b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(pos_x, plate_y, pos_z)), Vector3(0.036, 0.006, 0.040), lo_st, hi_st, true)


func _add_ring_loop(
	b: Builder,
	mat_key: String,
	center: Vector3,
	axis_plane_normal: Vector3,
	ring_r: float,
	tube_r: float,
	segs: int,
	lo: Color,
	hi: Color
) -> void:
	var n_axis: Vector3 = axis_plane_normal.normalized()
	var u_ax: Vector3 = Vector3.UP if absf(n_axis.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	u_ax = (u_ax - n_axis * u_ax.dot(n_axis)).normalized()
	var v_ax: Vector3 = n_axis.cross(u_ax).normalized()
	var pts: Array = []
	var rads: Array = []
	for i: int in range(segs + 1):
		var a: float = TAU * float(i) / float(segs)
		pts.append(center + (u_ax * cos(a) + v_ax * sin(a)) * ring_r)
		rads.append(tube_r)
	FloraPalette.add_branch_chain(b, mat_key, pts, rads, 6, lo, hi, false, false)


func _build_barrier(b: Builder, barrier_cx: float) -> void:
	var lo_st := Color(0.74, 0.76, 0.81)
	var mid_st := Color(0.84, 0.86, 0.89)
	var hi_st := Color(0.93, 0.94, 0.96)
	var lo_wire := Color(0.76, 0.78, 0.82)
	var hi_wire := Color(0.90, 0.91, 0.94)
	var lo_rub := Color(0.72, 0.74, 0.78)
	var hi_rub := Color(0.90, 0.92, 0.95)

	var pipe_r: float = 0.020
	var half_w: float = barrier_width * 0.5
	# Khóa mép ngoài khung & chân đế nằm chính xác trong [barrier_cx - half_w .. barrier_cx + half_w]
	var x_l: float = barrier_cx - half_w + pipe_r
	var x_r: float = barrier_cx + half_w - pipe_r
	var y_top: float = barrier_height - pipe_r
	var bend_r: float = 0.095

	# Chiều cao thanh chân đế chữ T trên 4 bánh xe đẩy nhỏ (bánh xe chạm chính xác y = 0.000m)
	var wheel_r: float = 0.022
	var foot_bot_y: float = wheel_r * 2.0 + 0.021 # 0.065m
	var foot_h: float = 0.032
	var foot_cy: float = foot_bot_y + foot_h * 0.5 # 0.081m
	var foot_top_y: float = foot_bot_y + foot_h # 0.097m
	var cap_t: float = 0.007
	var bar_len_z: float = foot_depth - cap_t * 2.0
	var wheel_z_off: float = maxf(0.08, foot_depth * 0.5 - 0.048)

	# 1. Hai chân đế ngang chữ A/T (bề rộng <= 0.040m khớp chính xác đường kính ống trụ)
	for post_x: float in [x_l, x_r]:
		# Thanh thép hộp chữ T chạy dọc trục Z (0.038 x 0.032m, bật bottom = true)
		b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(post_x, foot_cy, 0.0)), Vector3(0.038, foot_h, bar_len_z), lo_st, hi_st, true)

		# Nút cao su đen bịt gọn 2 đầu thanh chân đế (0.040 x 0.033m, chạm đúng ±foot_depth * 0.5)
		for sz: float in [-1.0, 1.0]:
			var cap_z: float = sz * (foot_depth * 0.5 - cap_t * 0.5)
			b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, Vector3(post_x, foot_cy, cap_z)), Vector3(0.040, foot_h + 0.001, cap_t), lo_rub, hi_rub, true)
			_add_caster_wheel(b, post_x, sz * wheel_z_off, wheel_r)

			# Cặp thanh chống chéo chữ A từ trụ đứng xuống thanh chân đế chữ T
			var brace_top := Vector3(post_x, 0.300, sz * 0.014)
			var brace_bot := Vector3(post_x, foot_top_y - 0.005, sz * (foot_depth * 0.5 - 0.062))
			FloraPalette.add_branch_chain(
				b,
				"galvanized_steel",
				[brace_bot, brace_top],
				[0.012, 0.012],
				8,
				lo_st,
				mid_st,
				true,
				true
			)
			# Bản mã tăng cứng chân thanh chống chéo
			b.box(
				"galvanized_steel",
				Transform3D(Basis.IDENTITY, Vector3(post_x, foot_top_y + 0.006, sz * (foot_depth * 0.5 - 0.068))),
				Vector3(0.028, 0.012, 0.030),
				lo_st,
				mid_st,
				true
			)

		# Cổ bích hàn chắc chắn tại chân trụ đứng trên thanh chữ T (rộng 0.040m giữ chặt biên X)
		b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(post_x, foot_top_y + 0.010, 0.0)), Vector3(0.040, 0.020, 0.056), lo_st, mid_st, true)

	# 2. Khung ống thép mạ kẽm chữ U ngược liền mạch bo tròn 2 góc trên (y_top + pipe_r == barrier_height)
	var frame_pts: Array = []
	var frame_rads: Array = []
	frame_pts.append(Vector3(x_l, foot_top_y - 0.004, 0.0))
	frame_rads.append(pipe_r)
	frame_pts.append(Vector3(x_l, y_top - bend_r, 0.0))
	frame_rads.append(pipe_r)

	var arc_segs: int = 7
	var lc_x: float = x_l + bend_r
	var lc_y: float = y_top - bend_r
	for i: int in range(1, arc_segs + 1):
		var t: float = float(i) / float(arc_segs)
		var ang: float = lerpf(PI, PI * 0.5, t)
		frame_pts.append(Vector3(lc_x + cos(ang) * bend_r, lc_y + sin(ang) * bend_r, 0.0))
		frame_rads.append(pipe_r)

	var rc_x: float = x_r - bend_r
	var rc_y: float = y_top - bend_r
	for i: int in range(0, arc_segs + 1):
		var t: float = float(i) / float(arc_segs)
		var ang: float = lerpf(PI * 0.5, 0.0, t)
		frame_pts.append(Vector3(rc_x + cos(ang) * bend_r, rc_y + sin(ang) * bend_r, 0.0))
		frame_rads.append(pipe_r)

	frame_pts.append(Vector3(x_r, foot_top_y - 0.004, 0.0))
	frame_rads.append(pipe_r)

	FloraPalette.add_branch_chain(b, "galvanized_steel", frame_pts, frame_rads, 12, lo_st, hi_st, true, true)

	# 3. Thanh ngang đáy, thanh đứng chia khoang giữa & thanh giằng ngang giữa thanh mảnh
	var y_bot_rail: float = 0.172
	var bot_r: float = 0.0165
	FloraPalette.add_branch_chain(
		b,
		"galvanized_steel",
		[Vector3(x_l, y_bot_rail, 0.0), Vector3(x_r, y_bot_rail, 0.0)],
		[bot_r, bot_r],
		10,
		lo_st,
		mid_st,
		true,
		true
	)

	# Thanh đứng giữa chia 2 khoang đều
	FloraPalette.add_branch_chain(
		b,
		"galvanized_steel",
		[Vector3(barrier_cx, y_bot_rail, 0.0), Vector3(barrier_cx, y_top, 0.0)],
		[0.012, 0.012],
		10,
		lo_st,
		hi_st,
		true,
		true
	)

	# Thanh giằng ngang giữa mảnh hơn khung chính để tôn đường nét lưới hàn
	var y_mid_rail: float = lerpf(y_bot_rail, y_top, 0.50)
	FloraPalette.add_branch_chain(
		b,
		"galvanized_steel",
		[Vector3(x_l, y_mid_rail, 0.0), Vector3(x_r, y_mid_rail, 0.0)],
		[0.0095, 0.0095],
		8,
		lo_st,
		mid_st,
		true,
		true
	)

	# Hai móc nối C-hook liên kết khung rào (gắn bên phải hướng +X vào khe hở 12cm, không nở AABB ngoài)
	for hook_y: float in [0.34, 0.78]:
		var hook_pts: Array = [
			Vector3(x_r + 0.014, hook_y, 0.0),
			Vector3(x_r + 0.036, hook_y, 0.0),
			Vector3(x_r + 0.042, hook_y - 0.008, 0.0),
			Vector3(x_r + 0.042, hook_y - 0.026, 0.0),
		]
		FloraPalette.add_branch_chain(b, "galvanized_steel", hook_pts, [0.0055, 0.0055, 0.0055, 0.0050], 6, lo_st, hi_st, true, true)
		# Tai hàn giữ lưới gọn 2 bên trụ trái/phải
		b.box("galvanized_wire", Transform3D(Basis.IDENTITY, Vector3(x_l + 0.020, hook_y, 0.0)), Vector3(0.014, 0.018, 0.012), lo_wire, hi_wire, true)
		b.box("galvanized_wire", Transform3D(Basis.IDENTITY, Vector3(x_r - 0.020, hook_y, 0.0)), Vector3(0.014, 0.018, 0.012), lo_wire, hi_wire, true)

	# 4. Lưới thép hàn ô vuông mảnh 3D (~6.2cm mắt lưới, dây 4.8mm sắc nét, tách trục Z 0.003m chống Z-fighting)
	var mesh_x0: float = x_l + pipe_r * 0.72
	var mesh_x1: float = x_r - pipe_r * 0.72
	var mesh_y0: float = y_bot_rail + bot_r * 0.65
	var mesh_y1: float = y_top - pipe_r * 0.68
	var inner_arc_r: float = maxf(0.02, bend_r - pipe_r * 0.72)
	var wire_t: float = 0.0048

	var span_x: float = mesh_x1 - mesh_x0
	var span_y: float = mesh_y1 - mesh_y0
	var v_count: int = maxi(18, int(roundf(span_x / 0.062)))
	var h_count: int = maxi(10, int(roundf(span_y / 0.064)))

	# Các nan lưới đứng (z = -0.002m)
	for vi: int in range(1, v_count):
		var wx: float = lerpf(mesh_x0, mesh_x1, float(vi) / float(v_count))
		if absf(wx - barrier_cx) < 0.015:
			continue
		var top_clip: float = mesh_y1
		if wx < lc_x:
			var dx_l: float = lc_x - wx
			if dx_l >= inner_arc_r:
				top_clip = lc_y
			else:
				top_clip = lc_y + sqrt(inner_arc_r * inner_arc_r - dx_l * dx_l)
		elif wx > rc_x:
			var dx_r: float = wx - rc_x
			if dx_r >= inner_arc_r:
				top_clip = rc_y
			else:
				top_clip = rc_y + sqrt(inner_arc_r * inner_arc_r - dx_r * dx_r)
		var wh: float = top_clip - mesh_y0
		if wh > 0.03:
			b.box(
				"galvanized_wire",
				Transform3D(Basis.IDENTITY, Vector3(wx, mesh_y0 + wh * 0.5, -0.002)),
				Vector3(wire_t, wh, wire_t),
				lo_wire,
				hi_wire,
				true
			)

	# Các nan lưới ngang (z = +0.003m, hàn áp mặt trước nan đứng chuẩn lưới thép hàn thật)
	for hi_idx: int in range(1, h_count):
		var wy: float = lerpf(mesh_y0, mesh_y1, float(hi_idx) / float(h_count))
		if absf(wy - y_mid_rail) < 0.013:
			continue
		var lx_clip: float = mesh_x0
		var rx_clip: float = mesh_x1
		if wy > lc_y:
			var dy_c: float = wy - lc_y
			if dy_c >= inner_arc_r:
				lx_clip = lc_x
				rx_clip = rc_x
			else:
				var arc_dx: float = sqrt(inner_arc_r * inner_arc_r - dy_c * dy_c)
				lx_clip = lc_x - arc_dx
				rx_clip = rc_x + arc_dx
		var ww: float = rx_clip - lx_clip
		if ww > 0.04:
			b.box(
				"galvanized_wire",
				Transform3D(Basis.IDENTITY, Vector3((lx_clip + rx_clip) * 0.5, wy, 0.003)),
				Vector3(ww, wire_t, wire_t),
				lo_wire,
				hi_wire,
				true
			)


func _add_chrome_sphere(b: Builder, mat_key: String, center: Vector3, radius: float, sides: int, rings: int) -> void:
	# Quét cầu inox 3D mượt có dải phản xạ chân trời (chrome horizon shading) chống cháy trắng trên mọi góc
	var n_s: int = maxi(12, sides)
	var n_r: int = maxi(8, rings)
	var a_min: float = -PI * 0.44
	var a_max: float = PI * 0.50

	for r_i: int in range(n_r):
		var t0: float = float(r_i) / float(n_r)
		var t1: float = float(r_i + 1) / float(n_r)
		var lat0: float = lerpf(a_min, a_max, t0)
		var lat1: float = lerpf(a_min, a_max, t1)
		var r0: float = maxf(0.0, cos(lat0) * radius)
		var y0: float = center.y + sin(lat0) * radius
		var r1: float = maxf(0.0, cos(lat1) * radius)
		var y1: float = center.y + sin(lat1) * radius

		# Dải sáng-tối kim loại đặc trưng của cầu inox ngoài trời: chân tối -> viền chân trời sắc -> đỉnh ánh bầu trời
		var shade0: float = 0.62 + 0.16 * sin(t0 * PI) + 0.14 * t0
		if absf(lat0) < 0.22:
			shade0 -= 0.10
		var shade1: float = 0.62 + 0.16 * sin(t1 * PI) + 0.14 * t1
		if absf(lat1) < 0.22:
			shade1 -= 0.10
		var col0 := Color(shade0 * 0.96, shade0 * 0.98, shade0 * 1.03)
		var col1 := Color(shade1 * 0.96, shade1 * 0.98, shade1 * 1.03)

		for s: int in range(n_s):
			var ang0: float = TAU * float(s) / float(n_s)
			var ang1: float = TAU * float(s + 1) / float(n_s)
			var ca0: float = cos(ang0)
			var sa0: float = sin(ang0)
			var ca1: float = cos(ang1)
			var sa1: float = sin(ang1)

			var p00 := Vector3(center.x + ca0 * r0, y0, center.z + sa0 * r0)
			var p10 := Vector3(center.x + ca1 * r0, y0, center.z + sa1 * r0)
			var p11 := Vector3(center.x + ca1 * r1, y1, center.z + sa1 * r1)
			var p01 := Vector3(center.x + ca0 * r1, y1, center.z + sa0 * r1)

			var n00: Vector3 = (p00 - center).normalized()
			var n10: Vector3 = (p10 - center).normalized()
			var n11: Vector3 = (p11 - center).normalized() if r1 > 1e-5 else Vector3.UP
			var n01: Vector3 = (p01 - center).normalized() if r1 > 1e-5 else Vector3.UP

			if r0 > 1e-5:
				b.tri(mat_key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [col0, col0, col1])
			if r1 > 1e-5:
				b.tri(mat_key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [col0, col1, col1])

	# Đáy kín tại lat = a_min
	var r_bot: float = cos(a_min) * radius
	var y_bot: float = center.y + sin(a_min) * radius
	var bc := Vector3(center.x, y_bot, center.z)
	var col_b := Color(0.58, 0.60, 0.65)
	for s: int in range(n_s):
		var a0: float = TAU * float(s) / float(n_s)
		var a1: float = TAU * float(s + 1) / float(n_s)
		var pb0 := Vector3(center.x + cos(a0) * r_bot, y_bot, center.z + sin(a0) * r_bot)
		var pb1 := Vector3(center.x + cos(a1) * r_bot, y_bot, center.z + sin(a1) * r_bot)
		b.tri(mat_key, [bc, pb1, pb0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [col_b, col_b, col_b])


func _build_bollard(b: Builder, bollard_x: float, bollard_z: float) -> void:
	var origin := Vector3(bollard_x, 0.0, bollard_z)
	var lo_rub := Color(0.72, 0.74, 0.78)
	var hi_rub := Color(0.92, 0.93, 0.96)
	var lo_col := Color(0.78, 0.80, 0.84)
	var hi_col := Color(0.94, 0.95, 0.96)
	var lo_inox := Color(0.70, 0.73, 0.79)
	var hi_inox := Color(0.92, 0.94, 0.98)

	# 1. Đế cao su đen chịu lực vát bậc tiếp đất tại y = 0.000m (Ø 0.28m, kín mặt đáy cap_bottom = true)
	var base_prof: Array[Vector2] = [
		Vector2(0.140, 0.000),
		Vector2(0.140, 0.015),
		Vector2(0.130, 0.025),
		Vector2(0.088, 0.036),
		Vector2(0.058, 0.042),
		Vector2(0.054, 0.052),
		Vector2(0.040, 0.052),
	]
	FloraPalette.add_revolved_profile(b, "rubber_hose_black", origin, base_prof, 18, true, true, lo_rub, hi_rub)

	# 4 bu-lông neo kèm long-đen trên bậc đế cao su
	for bi: int in range(4):
		var bang: float = PI * 0.25 + float(bi) * PI * 0.5
		var bx: float = bollard_x + cos(bang) * 0.106
		var bz: float = bollard_z + sin(bang) * 0.106
		b.box("galvanized_steel", Transform3D(Basis(Vector3.UP, bang), Vector3(bx, 0.032, bz)), Vector3(0.020, 0.005, 0.020), lo_inox, hi_inox, true)
		b.box("inox_chrome", Transform3D(Basis(Vector3.UP, bang), Vector3(bx, 0.037, bz)), Vector3(0.013, 0.007, 0.013), lo_inox, hi_inox, true)

	# 2. Thân cọc tiêu tròn 7 băng sọc phản quang Đỏ - Trắng xen kẽ (đúng IMG_5253 & IMG_5254)
	var post_r: float = 0.039
	var ball_r: float = 0.047
	var collar_h: float = 0.022
	var y_post_bot: float = 0.050
	var y_post_top: float = maxf(y_post_bot + 0.35, bollard_height - ball_r * 2.0 - collar_h + 0.006)
	var band_count: int = 7

	for idx: int in range(band_count):
		var t0: float = float(idx) / float(band_count)
		var t1: float = float(idx + 1) / float(band_count)
		var y0: float = lerpf(y_post_bot, y_post_top, t0)
		var y1: float = lerpf(y_post_bot, y_post_top, t1)
		var mat_band: String = "pccc_red_paint" if (idx % 2 == 0) else "sign_white_board"
		var band_prof: Array[Vector2] = [
			Vector2(post_r, y0),
			Vector2(post_r, y1),
		]
		FloraPalette.add_revolved_profile(b, mat_band, origin, band_prof, 18, idx == 0, idx == band_count - 1, lo_col, hi_col)

	# 3. Cổ vòng inox giật cấp + 2 khoen tròn móc xích rỗng 2 bên + Quả cầu inox bóng trên đỉnh
	var y_collar_top: float = y_post_top + collar_h
	var collar_prof: Array[Vector2] = [
		Vector2(post_r + 0.001, y_post_top - 0.002),
		Vector2(post_r + 0.005, y_post_top + 0.005),
		Vector2(post_r + 0.005, y_post_top + 0.014),
		Vector2(0.024, y_collar_top),
	]
	FloraPalette.add_revolved_profile(b, "inox_chrome", origin, collar_prof, 18, true, true, lo_inox, hi_inox)

	# 2 khoen tròn inox móc xích rỗng 2 bên cổ cọc (đúng chi tiết cọc xích sân thể dục IMG_5254)
	var ring_y: float = y_post_top + 0.010
	for sx: float in [-1.0, 1.0]:
		var rc := Vector3(bollard_x + sx * (post_r + 0.015), ring_y, bollard_z)
		_add_ring_loop(b, "inox_chrome", rc, Vector3.BACK, 0.012, 0.0032, 10, lo_inox, hi_inox)

	# Quả cầu inox bóng đỉnh cọc (tâm tại bollard_height - ball_r -> đỉnh chạm chính xác bollard_height)
	var ball_cy: float = bollard_height - ball_r
	_add_chrome_sphere(b, "inox_chrome", Vector3(bollard_x, ball_cy, bollard_z), ball_r, 20, 12)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = _build_materials()

	var total_w: float = _total_width_x()
	var x_left_edge: float = -total_w * 0.5
	var barrier_cx: float = x_left_edge + barrier_width * 0.5

	_build_barrier(b, barrier_cx)

	if show_bollard:
		var bollard_x: float = x_left_edge + barrier_width + bollard_gap + 0.14
		var bollard_z: float = 0.04
		_build_bollard(b, bollard_x, bollard_z)

	root.add_child(b.commit("RaoChanDiDongSanTheDucMesh", true))
