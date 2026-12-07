@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (Tĩnh 100%, 0 hoạt ảnh) — Bể Nước Xây Gạch Trát Xi Măng Nổi Nắp Khung Tôn Đỏ & Hố Van Đan Bê Tông Sau Tòa Học.
## Tham chiếu thực địa: IMG_5366.jpg, IMG_5367.jpg, IMG_5368.jpg (`1.85 x 1.45 x 0.76 m`, 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.000), mặt chính có ổ khóa & hố van hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.50, 2.20, 0.01) var total_width: float = 1.85:
	set(v):
		total_width = clampf(v, 1.50, 2.20)
		_queue()

@export_range(1.15, 1.80, 0.01) var total_depth: float = 1.45:
	set(v):
		total_depth = clampf(v, 1.15, 1.80)
		_queue()

@export_range(0.60, 0.96, 0.01) var total_height: float = 0.76:
	set(v):
		total_height = clampf(v, 0.60, 0.96)
		_queue()

@export var pit_lid_ajar: bool = true:
	set(v):
		pit_lid_ajar = v
		_queue()

@export var show_padlock: bool = true:
	set(v):
		show_padlock = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var local_rect := Rect2(-total_width * 0.5, -total_depth * 0.5, total_width, total_depth)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _clone_ramp_mat(base_mat: ShaderMaterial, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt: ShaderMaterial = base_mat.duplicate() as ShaderMaterial
	for i: int in range(4):
		mt.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if (val is String) and String(val).begins_with("#"):
			mt.set_shader_parameter(String(k), Color.html(String(val)))
		else:
			mt.set_shader_parameter(String(k), val)
	return mt


func _build_materials() -> Dictionary:
	var mats: Dictionary = FloraPalette.materials()
	# Dùng pot_cement_aged (pattern 34 mịn tự nhiên, 0 mảng loang camo bò sữa) cho vữa xi măng & bê tông!
	var smooth_cement_base: ShaderMaterial = mats["pot_cement_aged"]
	var paint_base: ShaderMaterial = mats["cast_iron_dark"]
	var galv_base: ShaderMaterial = mats["galvanized_steel"]
	var granito_base: ShaderMaterial = mats["stone_granito_grey"]
	var glass_base: ShaderMaterial = mats["pccc_glass_clear"]

	# 1. Vữa xi măng xám ấm phong hóa mịn (thu hẹp biên độ 4-tone để 0 mảng ố tối to, không cháy kem mặt sau)
	mats["cement_weathered"] = _clone_ramp_mat(
		smooth_cement_base,
		["#5e5b55", "#6a6760", "#76736b", "#827e75"],
		{"rough": 0.94, "spec": 0.05, "bump": 0.14, "moss": 0.0}
	)
	# 2. Dải chuyển tiếp ẩm chân bể (y = 0.095 .. 0.165 m)
	mats["cement_damp_mid"] = _clone_ramp_mat(
		smooth_cement_base,
		["#3c3e3a", "#484a45", "#545650", "#62645d"],
		{"rough": 0.94, "spec": 0.05, "bump": 0.18, "moss": 0.0}
	)
	# 3. Vùng chân bể ẩm rêu than sát mặt đất (y = 0.000 .. 0.095 m) đặc trưng IMG_5366
	mats["cement_damp_base"] = _clone_ramp_mat(
		smooth_cement_base,
		["#1e201e", "#282b27", "#333631", "#40433c"],
		{"rough": 0.96, "spec": 0.04, "bump": 0.22, "moss": 0.0}
	)
	# 4. Thành bê tông hố van & gờ cổ bể phong hóa xám đậm
	mats["pit_concrete_aged"] = _clone_ramp_mat(
		smooth_cement_base,
		["#3b3c3d", "#484a4a", "#565857", "#656764"],
		{"rough": 0.94, "spec": 0.06, "bump": 0.20, "moss": 0.0}
	)
	# 5. Tôn đỏ nâu chống gỉ mờ sâu màu chuẩn IMG_5366 (dùng pattern 11 sạch không moiré, hết cháy hồng phấn!)
	mats["lid_red_oxide"] = _clone_ramp_mat(
		paint_base,
		["#2c1014", "#46191d", "#632426", "#803130"],
		{"rough": 0.74, "spec": 0.15, "bump": 0.08}
	)
	mats["lid_red_rib"] = _clone_ramp_mat(
		paint_base,
		["#331216", "#501c20", "#6f292a", "#8e3836"],
		{"rough": 0.70, "spec": 0.18, "bump": 0.06}
	)
	mats["lid_red_skirt"] = _clone_ramp_mat(
		paint_base,
		["#250d11", "#3c1518", "#551f21", "#702a29"],
		{"rough": 0.78, "spec": 0.14, "bump": 0.08}
	)
	# 6. Mặt gầm tôn mạ kẽm xám sẫm nhìn từ view_low_detail (không lóa bạc)
	mats["lid_under_galv"] = _clone_ramp_mat(
		galv_base,
		["#343a44", "#4d5561", "#69727f", "#88919e"],
		{"rough": 0.64, "spec": 0.26, "bump": 0.08}
	)
	# 7. Khung thép V, tay nắm, bản lề & bát khóa sắt đen phong hóa đậm (không bạc mặt sau)
	mats["iron_frame_dark"] = _clone_ramp_mat(
		paint_base,
		["#121418", "#1f2228", "#30343c", "#454a54"],
		{"rough": 0.64, "spec": 0.30, "bump": 0.10}
	)
	# 8. Ổ khóa móc đồng/sắt cổ trầm ấm sát thực tế IMG_5366
	mats["padlock_brass"] = _clone_ramp_mat(
		galv_base,
		["#382c1c", "#56442b", "#78603f", "#9c8057"],
		{"rough": 0.56, "spec": 0.34, "bump": 0.08}
	)
	# 9. Ống nhựa PVC xám Bình Minh đậm vừa (hạ sáng để không bạc dưới nắng sau)
	mats["pvc_pipe_real"] = _clone_ramp_mat(
		paint_base,
		["#242b33", "#36404b", "#4a5663", "#606e7d"],
		{"rough": 0.66, "spec": 0.18, "bump": 0.04}
	)
	# 10. Tay van khóa PVC xám xanh đậm thực tế IMG_5367
	mats["pvc_valve_handle"] = _clone_ramp_mat(
		paint_base,
		["#1b242e", "#2b3847", "#3f5063", "#586d82"],
		{"rough": 0.54, "spec": 0.28, "bump": 0.04}
	)
	# 11. Tấm đan bê tông đá rửa xám than đốm tiêu đậm đúng IMG_5367/5368 (hết cháy trắng tuyết!)
	mats["slab_washed_concrete"] = _clone_ramp_mat(
		granito_base,
		["#292b30", "#404348", "#595c61", "#75787c"],
		{"chip_light": "#9ea19e", "chip_dark": "#17191d", "rough": 0.88, "spec": 0.10, "bump": 0.28}
	)
	# 12. Mặt nước đọng tối sâu trong lòng hố van (IMG_5367)
	mats["pit_water_dark"] = _clone_ramp_mat(
		glass_base,
		["#090f16", "#111b26", "#1b2a38", "#283d50"],
		{"rough": 0.16, "spec": 0.78, "bump": 0.02}
	)
	return mats


## Dựng khối hộp dốc mái kín 6 mặt (bottom = true) với cao độ thay đổi tuyến tính từ z_back (-Z) xuống z_front (+Z).
func _add_sloped_slab(
	b: Variant,
	top_mat: String,
	side_mat: String,
	bottom_mat: String,
	x0: float,
	x1: float,
	z_back: float,
	z_front: float,
	y_bot_back: float,
	y_bot_front: float,
	y_top_back: float,
	y_top_front: float,
	col_top: Color,
	col_side_lo: Color,
	col_side_hi: Color,
	col_bot: Color
) -> void:
	var b_bl := Vector3(x0, y_bot_back, z_back)
	var b_br := Vector3(x1, y_bot_back, z_back)
	var b_fr := Vector3(x1, y_bot_front, z_front)
	var b_fl := Vector3(x0, y_bot_front, z_front)

	var t_bl := Vector3(x0, y_top_back, z_back)
	var t_br := Vector3(x1, y_top_back, z_back)
	var t_fr := Vector3(x1, y_top_front, z_front)
	var t_fl := Vector3(x0, y_top_front, z_front)

	var dz: float = maxf(0.001, z_front - z_back)
	var top_n: Vector3 = Vector3(0.0, dz, y_top_back - y_top_front).normalized()
	var bot_n: Vector3 = Vector3(0.0, -dz, -(y_bot_back - y_bot_front)).normalized()

	b.quad(top_mat, t_fl, t_fr, t_br, t_bl, top_n, col_top, col_top)
	b.quad(bottom_mat, b_bl, b_br, b_fr, b_fl, bot_n, col_bot, col_bot)
	b.quad(side_mat, b_fl, b_fr, t_fr, t_fl, Vector3.BACK, col_side_lo, col_side_hi)
	b.quad(side_mat, b_br, b_bl, t_bl, t_br, Vector3.FORWARD, col_side_lo, col_side_hi)
	b.quad(side_mat, b_bl, b_fl, t_fl, t_bl, Vector3.LEFT, col_side_lo, col_side_hi)
	b.quad(side_mat, b_fr, b_br, t_br, t_fr, Vector3.RIGHT, col_side_lo, col_side_hi)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = _build_materials()

	var half_w: float = total_width * 0.5
	var half_d: float = total_depth * 0.5

	# Tỉ lệ bố cục chính xác bám SPEC_ITEMS.json (1.85 x 1.45 x 0.76 m) & IMG_5366..5368:
	var pit_w: float = clampf(total_width * 0.26, 0.44, 0.55)
	var pit_d: float = clampf(total_depth * 0.345, 0.44, 0.55)
	var pit_h: float = 0.18

	var lid_overhang: float = 0.032
	var lid_x1: float = half_w - 0.004
	var tank_x1: float = lid_x1 - lid_overhang
	var pit_x0: float = -half_w
	var pit_x1: float = pit_x0 + pit_w
	var tank_x0: float = pit_x1 # Tiếp giáp sạch 0.000m giữa hố van và vách trái bể
	var lid_x0: float = tank_x0 - lid_overhang

	var lid_z0: float = -half_d + 0.004
	var tank_z0: float = lid_z0 + lid_overhang
	var pit_z1: float = half_d
	var pit_z0: float = pit_z1 - pit_d
	var tank_z1: float = lid_z0 + clampf(total_depth * 0.84, 1.05, 1.24)
	var lid_z1: float = tank_z1 + lid_overhang

	var tank_w: float = tank_x1 - tank_x0
	var tank_d: float = tank_z1 - tank_z0
	var tank_cx: float = (tank_x0 + tank_x1) * 0.5
	var tank_cz: float = (tank_z0 + tank_z1) * 0.5

	var wall_h: float = clampf(total_height - 0.135, 0.46, 0.72) # 0.625 m ở mặc định 0.76 m
	var damp_lo_h: float = minf(0.095, wall_h * 0.18)
	var damp_mid_h: float = minf(0.070, wall_h * 0.13)
	var coping_h: float = 0.024

	# =========================================================================
	# 1. THÀNH BỂ XÂY GẠCH TRÁT XI MĂNG NỔI (y = 0.000 .. 0.625 m, bottom = true)
	#    Chuyển sắc 3 tầng mượt tự nhiên: chân rêu ẩm đậm -> chuyển tiếp ẩm -> vữa xi măng xám ấm
	# =========================================================================
	# 1a. Chân bể ẩm rêu đậm tiếp mặt sân (y = 0.000 .. 0.095 m)
	b.box(
		"cement_damp_base",
		Transform3D(Basis.IDENTITY, Vector3(tank_cx, damp_lo_h * 0.5, tank_cz)),
		Vector3(tank_w, damp_lo_h, tank_d),
		Color(0.68, 0.70, 0.67),
		Color(0.88, 0.88, 0.85),
		true
	)
	# 1b. Dải chuyển tiếp ẩm (y = 0.095 .. 0.165 m, phẳng khít 0 bậc gãy)
	b.box(
		"cement_damp_mid",
		Transform3D(Basis.IDENTITY, Vector3(tank_cx, damp_lo_h + damp_mid_h * 0.5, tank_cz)),
		Vector3(tank_w, damp_mid_h, tank_d),
		Color(0.76, 0.77, 0.74),
		Color(0.92, 0.91, 0.88),
		true
	)
	# 1c. Thân tường vữa xi măng xám phong hóa mịn (y = 0.165 .. wall_h - coping_h)
	var upper_y0: float = damp_lo_h + damp_mid_h
	var upper_h: float = wall_h - upper_y0 - coping_h
	b.box(
		"cement_weathered",
		Transform3D(Basis.IDENTITY, Vector3(tank_cx, upper_y0 + upper_h * 0.5, tank_cz)),
		Vector3(tank_w, upper_h, tank_d),
		Color(0.78, 0.79, 0.77),
		Color(0.92, 0.91, 0.88),
		true
	)
	# 1d. Gờ cổ miệng bể đổ bê tông gọn trên đỉnh tường đỡ khung nắp
	b.box(
		"pit_concrete_aged",
		Transform3D(Basis.IDENTITY, Vector3(tank_cx, wall_h - coping_h * 0.5, tank_cz)),
		Vector3(tank_w + 0.008, coping_h, tank_d + 0.008),
		Color(0.74, 0.75, 0.74),
		Color(0.90, 0.89, 0.86),
		true
	)

	# =========================================================================
	# 2. KHUNG THÉP V & NẮP TÔN SÓNG ĐỎ NÂU CHỐNG GỈ DỐC NHẸ (y = 0.620 .. 0.760 m)
	# =========================================================================
	var lid_w: float = lid_x1 - lid_x0
	var lid_d: float = lid_z1 - lid_z0
	var frame_h: float = 0.024
	var frame_t: float = 0.028
	var frame_y0: float = wall_h - 0.004
	var frame_cy: float = frame_y0 + frame_h * 0.5

	var iron_lo := Color(0.68, 0.70, 0.74)
	var iron_hi := Color(0.92, 0.92, 0.90)

	# 2a. Bốn thanh thép V khung đế nắp tôn (bottom = true cho góc nhìn ngước view_low_detail)
	b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_cy, lid_z1 - frame_t * 0.5)), Vector3(lid_w, frame_h, frame_t), iron_lo, iron_hi, true)
	b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_cy, lid_z0 + frame_t * 0.5)), Vector3(lid_w, frame_h, frame_t), iron_lo, iron_hi, true)
	b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(lid_x0 + frame_t * 0.5, frame_cy, tank_cz)), Vector3(frame_t, frame_h, lid_d - frame_t * 2.0), iron_lo, iron_hi, true)
	b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(lid_x1 - frame_t * 0.5, frame_cy, tank_cz)), Vector3(frame_t, frame_h, lid_d - frame_t * 2.0), iron_lo, iron_hi, true)

	# 2b. Vách chêm hông & sau sơn đỏ nâu sẫm (bọc kín khoảng dốc dưới mái tôn, không hở hộp xám thô)
	var sheet_t: float = 0.016
	var y_top_front: float = frame_y0 + frame_h + 0.014
	var y_top_back: float = total_height - 0.014
	var y_bot_front: float = y_top_front - sheet_t
	var y_bot_back: float = y_top_back - sheet_t

	_add_sloped_slab(
		b,
		"lid_red_skirt",
		"lid_red_skirt",
		"lid_under_galv",
		lid_x0 + 0.004,
		lid_x1 - 0.004,
		lid_z0 + 0.004,
		lid_z1 - 0.004,
		frame_y0 + 0.002,
		frame_y0 + 0.002,
		y_bot_back + 0.002,
		y_bot_front + 0.002,
		Color(0.80, 0.78, 0.78),
		Color(0.66, 0.64, 0.66),
		Color(0.86, 0.84, 0.84),
		Color(0.68, 0.70, 0.74)
	)

	# 2c. Tấm tôn mái phẳng nền đỏ nâu sẫm (bottom = true, gầm mạ kẽm xám dịu)
	_add_sloped_slab(
		b,
		"lid_red_oxide",
		"lid_red_skirt",
		"lid_under_galv",
		lid_x0 - 0.004,
		lid_x1 + 0.004,
		lid_z0 - 0.004,
		lid_z1 + 0.004,
		y_bot_back,
		y_bot_front,
		y_top_back,
		y_top_front,
		Color(0.88, 0.86, 0.86),
		Color(0.68, 0.66, 0.68),
		Color(0.86, 0.84, 0.84),
		Color(0.68, 0.71, 0.76)
	)

	# 2d. 14 gân sóng tôn thấp thanh mảnh (cao 8.5 mm, không thô như thang gỗ, không thanh chắn lơ lửng)
	var rib_count: int = 14
	var rib_w: float = 0.024
	var rib_h: float = 0.0085
	for r_i: int in range(rib_count):
		var u: float = (float(r_i) + 0.5) / float(rib_count)
		var rx: float = lerpf(lid_x0 + 0.042, lid_x1 - 0.042, u)
		_add_sloped_slab(
			b,
			"lid_red_rib",
			"lid_red_skirt",
			"lid_red_skirt",
			rx - rib_w * 0.5,
			rx + rib_w * 0.5,
			lid_z0 + 0.010,
			lid_z1 - 0.010,
			y_top_back - 0.002,
			y_top_front - 0.002,
			y_top_back + rib_h,
			y_top_front + rib_h,
			Color(0.90, 0.88, 0.88),
			Color(0.64, 0.62, 0.64),
			Color(0.86, 0.84, 0.84),
			Color(0.60, 0.58, 0.60)
		)

	# 2e. Nẹp tôn gập úp mép đỉnh sau (-Z) & 2 diềm gập mép bên trái/phải gọn sát (đỉnh chính xác y = total_height)
	var ridge_h: float = total_height - y_top_back
	b.box(
		"lid_red_rib",
		Transform3D(Basis.IDENTITY, Vector3(tank_cx, y_top_back + ridge_h * 0.5, lid_z0 + 0.022)),
		Vector3(lid_w + 0.008, ridge_h, 0.052),
		Color(0.72, 0.70, 0.70),
		Color(0.88, 0.86, 0.86),
		true
	)
	for s_side: float in [-1.0, 1.0]:
		var sx0: float = (lid_x0 - 0.004) if s_side < 0.0 else (lid_x1 - 0.018)
		var sx1: float = (lid_x0 + 0.018) if s_side < 0.0 else (lid_x1 + 0.004)
		_add_sloped_slab(
			b,
			"lid_red_rib",
			"lid_red_skirt",
			"lid_red_skirt",
			sx0,
			sx1,
			lid_z0 - 0.004,
			lid_z1 + 0.004,
			y_top_back - 0.016,
			y_top_front - 0.016,
			y_top_back + rib_h + 0.002,
			y_top_front + rib_h + 0.002,
			Color(0.88, 0.86, 0.86),
			Color(0.66, 0.64, 0.66),
			Color(0.86, 0.84, 0.84),
			Color(0.60, 0.58, 0.60)
		)

	# =========================================================================
	# 3. PHỤ KIỆN CƠ KHÍ NẮP BỂ: Ổ KHÓA MÓC, TAY NẮM TRƯỚC, BẢN LỀ SAU & ỐNG PVC SAU
	# =========================================================================
	# 3a. Hai tay nắm sắt chữ U mảnh gắn sát mép khung trước (+Z) đúng IMG_5366
	for h_side: float in [-1.0, 1.0]:
		var hx: float = tank_cx + h_side * (tank_w * 0.27)
		var hz_base: float = lid_z1 + 0.010
		var hy: float = frame_y0 + 0.011
		b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(hx, hy, hz_base + 0.010)), Vector3(0.105, 0.010, 0.010), iron_lo, iron_hi, true)
		for p_side: float in [-1.0, 1.0]:
			b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(hx + p_side * 0.047, hy, hz_base - 0.002)), Vector3(0.010, 0.010, 0.024), iron_lo, iron_hi, true)

	# 3b. Bát khóa thép & ổ khóa móc đồng cổ trầm chính giữa mặt trước (+Z) — IMG_5366
	if show_padlock:
		var lz: float = tank_z1 + 0.014
		# Tấm bát khóa gập từ khung nắp xuống
		b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_y0 - 0.006, lz + 0.014)), Vector3(0.032, 0.062, 0.008), iron_lo, iron_hi, true)
		# Khoen thép nhô từ thành bể
		b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_y0 - 0.028, lz)), Vector3(0.016, 0.020, 0.030), iron_lo, iron_hi, true)
		# Quai cung thép ổ khóa
		b.box("lid_under_galv", Transform3D(Basis.IDENTITY, Vector3(tank_cx - 0.013, frame_y0 - 0.046, lz + 0.012)), Vector3(0.007, 0.028, 0.007), Color(0.76, 0.78, 0.82), Color(0.95, 0.95, 0.96), true)
		b.box("lid_under_galv", Transform3D(Basis.IDENTITY, Vector3(tank_cx + 0.013, frame_y0 - 0.046, lz + 0.012)), Vector3(0.007, 0.028, 0.007), Color(0.76, 0.78, 0.82), Color(0.95, 0.95, 0.96), true)
		b.box("lid_under_galv", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_y0 - 0.034, lz + 0.012)), Vector3(0.033, 0.007, 0.007), Color(0.76, 0.78, 0.82), Color(0.95, 0.95, 0.96), true)
		# Thân ổ khóa đồng/sắt cổ trầm
		b.box("padlock_brass", Transform3D(Basis.IDENTITY, Vector3(tank_cx, frame_y0 - 0.078, lz + 0.012)), Vector3(0.042, 0.048, 0.018), Color(0.74, 0.72, 0.70), Color(0.94, 0.92, 0.88), true)

	# 3c. Hai bản lề thép đậm mặt sau (-Z) nối khung nắp với thân bể
	for b_side: float in [-1.0, 1.0]:
		var bx: float = tank_cx + b_side * (tank_w * 0.34)
		var bz: float = tank_z0 - 0.012
		b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(bx, frame_y0 + 0.004, bz)), Vector3(0.068, 0.058, 0.016), iron_lo, iron_hi, true)
		FloraPalette.add_branch_chain(
			b,
			"iron_frame_dark",
			[Vector3(bx - 0.040, frame_y0 + 0.012, bz - 0.007), Vector3(bx + 0.040, frame_y0 + 0.012, bz - 0.007)],
			[0.010, 0.010],
			8,
			iron_lo,
			iron_hi,
			true,
			true
		)

	# 3d. Ống đứng PVC xám Bình Minh mặt sau (-Z) tách riêng thân thẳng + co 90° tròn đều (không bị bóp dẹt!)
	var rear_pipe_x: float = tank_x0 + 0.14
	var rear_pipe_z: float = tank_z0 - 0.016
	var pvc_lo := Color(0.72, 0.74, 0.78)
	var pvc_hi := Color(0.90, 0.91, 0.93)
	# Thân ống đứng thẳng tắp từ y = 0.000 lên y = 0.485 m
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[
			Vector3(rear_pipe_x, 0.0, rear_pipe_z),
			Vector3(rear_pipe_x, 0.485, rear_pipe_z),
		],
		[0.016, 0.016],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	# Co nối 90° phình khớp (r = 0.021 m) và đoạn ngang đâm vào tường sau
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[
			Vector3(rear_pipe_x, 0.468, rear_pipe_z),
			Vector3(rear_pipe_x, 0.506, rear_pipe_z),
		],
		[0.021, 0.021],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[
			Vector3(rear_pipe_x, 0.490, rear_pipe_z - 0.006),
			Vector3(rear_pipe_x, 0.490, tank_z0 + 0.016),
		],
		[0.018, 0.018],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	# Hai đai kẹp ống thép sẫm giữ chặt vào thành bể sau
	for clamp_y: float in [0.16, 0.36]:
		b.box("iron_frame_dark", Transform3D(Basis.IDENTITY, Vector3(rear_pipe_x, clamp_y, tank_z0 - 0.014)), Vector3(0.052, 0.018, 0.036), iron_lo, iron_hi, true)

	# =========================================================================
	# 4. HỐ VAN CẤP NƯỚC VUÔNG THẤP (0.48 x 0.50 x 0.18 m) GÓC TRƯỚC-TRÁI (-X, +Z)
	# =========================================================================
	var curb_t: float = 0.074
	var pit_cx: float = (pit_x0 + pit_x1) * 0.5
	var pit_cz: float = (pit_z0 + pit_z1) * 0.5
	var pit_lo := Color(0.64, 0.66, 0.63)
	var pit_hi := Color(0.90, 0.89, 0.86)

	# 4a. Bốn thành bê tông đúc bao quanh lòng hố vuông rỗng (y = 0.000 .. 0.180 m, bottom = true)
	b.box("pit_concrete_aged", Transform3D(Basis.IDENTITY, Vector3(pit_cx, pit_h * 0.5, pit_z1 - curb_t * 0.5)), Vector3(pit_w, pit_h, curb_t), pit_lo, pit_hi, true)
	b.box("pit_concrete_aged", Transform3D(Basis.IDENTITY, Vector3(pit_cx, pit_h * 0.5, pit_z0 + curb_t * 0.5)), Vector3(pit_w, pit_h, curb_t), pit_lo, pit_hi, true)
	var inner_d: float = pit_d - curb_t * 2.0
	b.box("pit_concrete_aged", Transform3D(Basis.IDENTITY, Vector3(pit_x0 + curb_t * 0.5, pit_h * 0.5, pit_cz)), Vector3(curb_t, pit_h, inner_d), pit_lo, pit_hi, true)
	b.box("pit_concrete_aged", Transform3D(Basis.IDENTITY, Vector3(pit_x1 - curb_t * 0.5, pit_h * 0.5, pit_cz)), Vector3(curb_t, pit_h, inner_d), pit_lo, pit_hi, true)

	# 4b. Đáy lòng hố tối & mặt nước đọng bóng sâu trong hố van (y = 0.000 .. 0.026 m) như IMG_5367
	var inner_w: float = pit_w - curb_t * 2.0
	b.box("soil_dark", Transform3D(Basis.IDENTITY, Vector3(pit_cx, 0.009, pit_cz)), Vector3(inner_w + 0.008, 0.018, inner_d + 0.008), Color(0.42, 0.44, 0.46), Color(0.58, 0.60, 0.62), true)
	b.box("pit_water_dark", Transform3D(Basis.IDENTITY, Vector3(pit_cx, 0.022, pit_cz)), Vector3(inner_w + 0.004, 0.008, inner_d + 0.004), Color(0.84, 0.88, 0.94), Color.WHITE, true)

	# 4c. Ống PVC xám, rắc-co van khóa & co 90° nổi rõ trong lòng hố van đúng IMG_5366..5368
	var pipe_y: float = 0.118
	var pipe_z: float = pit_cz + 0.075
	var pipe_x_wall: float = pit_x1 - curb_t + 0.008
	var pipe_x_elbow: float = pit_cx + 0.005
	# Đoạn ngang từ vách bể ra co 90° (tách 3 đoạn thẳng vuông góc + khớp co phình không bị bóp)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[Vector3(pipe_x_wall, pipe_y, pipe_z), Vector3(pipe_x_elbow, pipe_y, pipe_z)],
		[0.019, 0.019],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	# Khớp co 90° phình tròn & đoạn đi về sau/xuống đáy hố
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[Vector3(pipe_x_elbow + 0.014, pipe_y, pipe_z), Vector3(pipe_x_elbow - 0.014, pipe_y, pipe_z)],
		[0.024, 0.024],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[Vector3(pipe_x_elbow, pipe_y, pipe_z + 0.008), Vector3(pipe_x_elbow, pipe_y, pipe_z - 0.125)],
		[0.018, 0.018],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[Vector3(pipe_x_elbow, pipe_y + 0.006, pipe_z - 0.125), Vector3(pipe_x_elbow, 0.020, pipe_z - 0.125)],
		[0.018, 0.018],
		10,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	# Cụm rắc-co van khóa PVC xám & tay vặn van xám xanh đậm sát IMG_5367
	var valve_x: float = lerpf(pipe_x_wall, pipe_x_elbow, 0.44)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_real",
		[Vector3(valve_x + 0.030, pipe_y, pipe_z), Vector3(valve_x - 0.030, pipe_y, pipe_z)],
		[0.030, 0.030],
		8,
		pvc_lo,
		pvc_hi,
		true,
		true
	)
	b.box("pvc_valve_handle", Transform3D(Basis.IDENTITY, Vector3(valve_x, pipe_y + 0.030, pipe_z)), Vector3(0.056, 0.013, 0.020), Color(0.76, 0.80, 0.86), Color(0.94, 0.96, 0.98), true)

	# 4d. Tấm đan bê tông đá rửa xám than dày 5.2 cm đậy trên miệng hố van (+ 2 móc sắt chữ U đúng IMG_5367)
	var slab_w: float = minf(pit_w - 0.04, 0.42)
	var slab_d: float = minf(pit_d - 0.04, 0.42)
	var slab_t: float = 0.052
	var slab_y: float = pit_h + slab_t * 0.5

	var slab_pos := Vector3(pit_cx, slab_y, pit_cz)
	var slab_basis := Basis.IDENTITY
	if pit_lid_ajar:
		# Đẩy hé tấm đan lùi sau-trái trên mặt thành hố (cách sạch vách bể >1.6cm, nằm gọn trong AABB 1.85 x 1.45 m)
		# để lộ rõ khoang hố van, mặt nước tối & co ống/van PVC từ cả view_front lẫn view_iso34!
		slab_pos = Vector3(pit_cx - 0.004, slab_y, pit_cz - 0.165)
		slab_basis = Basis(Vector3.UP, deg_to_rad(5.0))

	var slab_xf := Transform3D(slab_basis, slab_pos)
	b.box(
		"slab_washed_concrete",
		slab_xf,
		Vector3(slab_w, slab_t, slab_d),
		Color(0.72, 0.73, 0.74),
		Color(0.86, 0.86, 0.85),
		true
	)
	# Hai quai móc sắt chữ U (phi 8) chôn âm đối xứng trên mặt tấm đan bê tông (IMG_5367)
	for m_side: float in [-1.0, 1.0]:
		var mz: float = m_side * (slab_d * 0.35)
		var bar_local := Vector3(0.0, slab_t * 0.5 + 0.015, mz)
		b.box("iron_frame_dark", Transform3D(slab_basis, slab_xf * bar_local), Vector3(0.056, 0.009, 0.009), iron_lo, iron_hi, true)
		for leg_side: float in [-1.0, 1.0]:
			var leg_local := Vector3(leg_side * 0.023, slab_t * 0.5 + 0.006, mz)
			b.box("iron_frame_dark", Transform3D(slab_basis, slab_xf * leg_local), Vector3(0.009, 0.018, 0.009), iron_lo, iron_hi, true)

	root.add_child(b.commit("BeNuocNgamNapTonDoMesh", true))
