@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Trụ Bóng Rổ Di Động Khung Ống Thép Tròn Sơn Trắng Tĩnh Điện, Đối Trọng Bê-Tông & Bảng Rổ Trắng Đục
## (Tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels, Nearest, gl_compatibility / WebGL2).
## Tham chiếu thực địa Đợt 2: dot02_p07_P11, dot02_p05_P10, U04, U07, U09, U10.
## Hệ quy chiếu: Origin (0, 0, 0) tại tâm mặt đáy tiếp sân (min_y = 0.0), bảng rổ & vành rổ vươn về +Z.
## AABB mặc định: X = 1.80 m [-0.90..+0.90], Y = 3.95 m [0.00..3.95], Z = 2.70 m [-1.20..+1.50], vành rổ cao 3.05 m.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(1.20, 2.00, 0.02) var backboard_width: float = 1.80:
	set(v):
		backboard_width = clampf(v, 1.20, 2.00)
		_queue()

@export_range(0.80, 1.30, 0.01) var backboard_height: float = 1.05:
	set(v):
		backboard_height = clampf(v, 0.80, 1.30)
		_queue()

@export_range(2.30, 3.20, 0.01) var rim_height: float = 3.05:
	set(v):
		rim_height = clampf(v, 2.30, 3.20)
		_queue()

@export_range(2.20, 3.10, 0.01) var total_depth: float = 2.70:
	set(v):
		total_depth = clampf(v, 2.20, 3.10)
		_queue()

@export var show_counterweight: bool = true:
	set(v):
		show_counterweight = v
		_queue()

@export var show_brand_labels: bool = true:
	set(v):
		show_brand_labels = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var z_max: float = 1.50
	var z_min: float = z_max - total_depth
	var hw: float = maxf(0.42, backboard_width * 0.5)
	var local_rect := Rect2(-hw, z_min, hw * 2.0, total_depth)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _make_board_badge_image() -> Image:
	var w: int = 24
	var h: int = 7
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_dark := Color.html("#181c24")
	var bg_navy := Color.html("#1f3659")
	var ink_white := Color.html("#edf0f4")
	var border_grey := Color.html("#565e6d")
	img.fill(bg_dark)
	for x: int in range(w):
		img.set_pixel(x, 0, border_grey)
		img.set_pixel(x, h - 1, border_grey)
	for y: int in range(1, h - 1):
		img.set_pixel(0, y, border_grey)
		img.set_pixel(w - 1, y, border_grey)
		for x: int in range(1, 7):
			img.set_pixel(x, y, bg_navy)
	for x: int in [2, 4, 9, 10, 12, 14, 15, 17, 19, 21]:
		img.set_pixel(x, 2, ink_white)
		img.set_pixel(x, 4, ink_white)
	for x: int in [3, 5, 9, 12, 13, 17, 18, 21]:
		img.set_pixel(x, 3, ink_white)
	return img


func _make_pole_decal_image() -> Image:
	var w: int = 6
	var h: int = 26
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_black := Color.html("#181c24")
	var border_dark := Color.html("#3a4250")
	var ink_white := Color.html("#e4e8ee")
	img.fill(bg_black)
	for x: int in range(w):
		img.set_pixel(x, 0, border_dark)
		img.set_pixel(x, h - 1, border_dark)
	for y: int in range(3, h - 3):
		if y % 3 != 0:
			img.set_pixel(2, y, ink_white)
			img.set_pixel(3, y, ink_white)
		elif y % 6 == 0:
			img.set_pixel(2, y, ink_white)
	return img


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Vật liệu 4-tone chuẩn ảnh thực địa Đợt 2: khung ống thép sơn trắng tĩnh điện (#B8B8B0..#ECECE4)
	mats["thep_son_trang"] = Kit._smat(11, ["#b8b8b0", "#c8c8c0", "#dcdcd4", "#ecece4"], {
		"texel": 32.0, "rough": 0.56, "spec": 0.20, "bump": 0.03,
	})
	mats["thep_vien_bang"] = Kit._smat(11, ["#a8aba4", "#bebfb8", "#d4d5ce", "#e8e8e0"], {
		"texel": 32.0, "rough": 0.58, "spec": 0.18, "bump": 0.02,
	})
	mats["doi_trong_be_tong"] = Kit._smat(11, ["#84847e", "#9e9e98", "#b8b8b2", "#d4d4ce"], {
		"texel": 32.0, "rough": 0.86, "spec": 0.08, "bump": 0.05,
	})
	mats["bang_ro_trang"] = Kit._smat(11, ["#b8bcc2", "#cfd2d7", "#e4e6e8", "#f4f5f0"], {
		"texel": 32.0, "rough": 0.58, "spec": 0.14, "bump": 0.02,
	})
	mats["bang_ro_lung_xam"] = Kit._smat(14, ["#80848a", "#989ca2", "#b2b6bc", "#cacdd2"], {
		"texel": 32.0, "course": 0.0, "rough": 0.84, "spec": 0.08, "bump": 0.05,
	})
	mats["vien_den_muc_tieu"] = Kit._smat(11, ["#12141a", "#1e222b", "#2d3340", "#424958"], {
		"texel": 32.0, "rough": 0.62, "spec": 0.16, "bump": 0.03,
	})
	mats["vien_muc_tieu_bang"] = Kit._smat(11, ["#16181a", "#1e2022", "#26282c", "#303338"], {
		"texel": 32.0, "rough": 0.56, "spec": 0.14, "bump": 0.02,
	})
	mats["vanh_ro_cam_do"] = Kit._smat(11, ["#5e1612", "#8e231a", "#bc3422", "#df5130"], {
		"texel": 32.0, "rough": 0.44, "spec": 0.32, "bump": 0.04,
	})
	mats["luoi_du_trang"] = Kit._smat(10, ["#9499a2", "#b2b7bf", "#cfd3da", "#eceef0"], {
		"texel": 32.0, "rough": 0.82, "spec": 0.10, "bump": 0.12,
	})
	mats["bulong_kem"] = Kit._smat(11, ["#5a6270", "#76808e", "#949eac", "#b4beca"], {
		"texel": 32.0, "rough": 0.42, "spec": 0.36, "bump": 0.03,
	})
	mats["tem_logo_bang"] = FloraPalette.make_sign_plate_material(_make_board_badge_image(), false)
	mats["tem_logo_cot"] = FloraPalette.make_sign_plate_material(_make_pole_decal_image(), false)
	b.mats = mats

	var col_steel_lo := Color(0.84, 0.85, 0.87)
	var col_steel_hi := Color(0.98, 0.98, 0.99)
	var col_cw_lo := Color(0.80, 0.81, 0.83)
	var col_cw_hi := Color(0.95, 0.96, 0.97)
	var col_dark_lo := Color(0.80, 0.82, 0.86)
	var col_dark_hi := Color(0.92, 0.93, 0.95)
	var col_rim_lo := Color(0.78, 0.76, 0.80)
	var col_rim_hi := Color(0.94, 0.93, 0.94)

	# -------------------------------------------------------------------------
	# TỌA ĐỘ KHUNG TỔNG THỂ (AABB mặc định: 1.80 x 3.95 x 2.70 m)
	# -------------------------------------------------------------------------
	var z_max: float = 1.500
	var z_min: float = z_max - total_depth # -1.200 m ở mặc định

	# Phía trước: vành rổ Ø 0.45 m lọt lòng (ống Ø 0.020 m -> R_major = 0.235, R_outer = 0.245)
	var r_rim_major: float = 0.235
	var r_rim_tube: float = 0.010
	var r_rim_outer: float = r_rim_major + r_rim_tube # 0.245 m
	var hoop_cz: float = z_max - r_rim_outer # +1.255 m
	var hoop_cy: float = rim_height - r_rim_tube # 3.040 m (đỉnh vành rổ = 3.050 m chuẩn FIBA)

	# Bảng rổ chữ nhật trắng đục (1.80 x 1.05 x 0.04 m)
	var board_front_z: float = hoop_cz - r_rim_outer - 0.098 # +0.912 m
	var board_thick: float = 0.040
	var board_back_z: float = board_front_z - board_thick # +0.872 m
	var board_bot_y: float = rim_height - 0.150 # 2.900 m
	var board_top_y: float = board_bot_y + backboard_height # 3.950 m
	var board_hx: float = backboard_width * 0.5 # 0.900 m

	# Cột trụ chính ống tròn Ø0.10 m đứng tại z_pole; khung đế kéo lùi 1.35 m về phía sau (-Z)
	var z_pole: float = 0.160
	var pole_r: float = 0.050 # Ø 0.10 m
	var pole_top_y: float = rim_height - 0.220 # 2.830 m

	# -------------------------------------------------------------------------
	# 1. KHUNG ĐẾ THÉP TRẮNG KÉO LÙI 1.35 M, 4 TAI BÁNH XE & ĐỐI TRỌNG BÊ-TÔNG
	# -------------------------------------------------------------------------
	var pad_h: float = 0.018
	var rail_y0: float = pad_h
	var rail_y1: float = pad_h + 0.052 # 0.070 m
	var rail_w: float = 0.048
	var rail_x: float = 0.320 # hai dầm dọc kẹp ngoài khối đối trọng 0.52 m (tổng rộng khung đế = 0.688 m)
	var z_rail_rear: float = minf(z_pole - 1.350, z_min + 0.010) # -1.190 m (kéo lùi đúng 1.35 m sau trục cột)
	var z_rail_front: float = z_pole + 0.130 # +0.290 m

	# Đệm cao su tiếp đất y = 0.000 dưới 4 góc dầm + đuôi giữa
	_box_span(b, "vien_den_muc_tieu", -0.045, 0.045, 0.0, pad_h, z_rail_rear, z_rail_rear + 0.070, col_dark_lo, col_dark_hi, true)
	for side: float in [-1.0, 1.0]:
		var rx: float = side * rail_x
		_box_span(b, "vien_den_muc_tieu", rx - 0.028, rx + 0.028, 0.0, pad_h, z_rail_rear, z_rail_rear + 0.070, col_dark_lo, col_dark_hi, true)
		_box_span(b, "vien_den_muc_tieu", rx - 0.028, rx + 0.028, 0.0, pad_h, z_pole - 0.045, z_pole + 0.045, col_dark_lo, col_dark_hi, true)
		# Hai dầm dọc thép sơn trắng
		_box_span(b, "thep_son_trang", rx - rail_w * 0.5, rx + rail_w * 0.5, rail_y0, rail_y1, z_rail_rear, z_rail_front, col_steel_lo, col_steel_hi, true)
		# Nút bịt nhựa đen hai đầu dầm dọc
		_box_span(b, "vien_den_muc_tieu", rx - 0.025, rx + 0.025, rail_y0 - 0.0005, rail_y1 + 0.0005, z_rail_rear - 0.008, z_rail_rear, col_dark_lo, col_dark_hi, true)
		_box_span(b, "vien_den_muc_tieu", rx - 0.025, rx + 0.025, rail_y0 - 0.0005, rail_y1 + 0.0005, z_rail_front, z_rail_front + 0.008, col_dark_lo, col_dark_hi, true)

	# Các dầm ngang thép sơn trắng nối cứng 2 dầm dọc
	var z_cw_rear: float = z_rail_rear + 0.140 # -1.050 m
	var z_cw_front: float = z_cw_rear + 0.620 # -0.430 m (dài 0.62 m)
	var z_mid_tie: float = z_pole - 0.240 # -0.080 m

	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_rail_rear + 0.015, z_rail_rear + 0.065, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_cw_rear + 0.04, z_cw_rear + 0.09, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_cw_front - 0.09, z_cw_front - 0.04, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_mid_tie - 0.024, z_mid_tie + 0.024, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_pole - 0.055, z_pole + 0.055, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -rail_x + rail_w * 0.5, rail_x - rail_w * 0.5, rail_y0, rail_y1, z_rail_front - 0.048, z_rail_front, col_steel_lo, col_steel_hi, true)

	# Sống dọc trung tâm khóa chân cột
	_box_span(b, "thep_son_trang", -0.024, 0.024, rail_y0, rail_y1, z_rail_rear + 0.065, z_rail_front - 0.048, col_steel_lo, col_steel_hi, true)

	# 4 tai bánh xe nhỏ bên ngoài 4 góc khung đế (2 trước cạnh cột, 2 sau cạnh đối trọng) chạm đất y = 0.000
	var wheel_r: float = 0.038
	var wheel_z_list: Array[float] = [z_pole + 0.030, z_rail_rear + 0.160]
	for wz: float in wheel_z_list:
		for side: float in [-1.0, 1.0]:
			var ear_x0: float = minf(side * (rail_x + rail_w * 0.5), side * (rail_x + 0.088))
			var ear_x1: float = maxf(side * (rail_x + rail_w * 0.5), side * (rail_x + 0.088))
			_box_span(b, "thep_son_trang", ear_x0, ear_x1, rail_y1 - 0.014, rail_y1 + 0.004, wz - 0.028, wz + 0.028, col_steel_lo, col_steel_hi, true)
			_box_span(b, "thep_son_trang", side * (rail_x + 0.072) - 0.006, side * (rail_x + 0.072) + 0.006, wheel_r - 0.006, rail_y1, wz - 0.022, wz + 0.022, col_steel_lo, col_steel_hi, true)
			_emit_wheel_x(b, "vien_den_muc_tieu", "bulong_kem", Vector3(side * (rail_x + 0.048), wheel_r, wz), wheel_r, 0.030, 12)
			_emit_bolt(b, "bulong_kem", Vector3(side * (rail_x + 0.078), wheel_r, wz), Vector3(side, 0.0, 0.0), 0.008, 0.008)

	# Khối đối trọng bê-tông đúc xám trắng (0.62 x 0.52 x 0.34 m: rộng X = 0.52 m, dài Z = 0.62 m, cao Y = 0.34 m)
	if show_counterweight:
		var cw_y0: float = rail_y1
		var cw_y1: float = cw_y0 + 0.340
		_emit_beveled_counterweight(b, "doi_trong_be_tong", 0.260, cw_y0, cw_y1, z_cw_rear, z_cw_front, 0.032, 0.032, col_cw_lo, col_cw_hi)
		# Nẹp thép trắng kẹp giữ khối đối trọng trên đế
		for z_strap: float in [z_cw_rear + 0.08, z_cw_front - 0.08]:
			_box_span(b, "thep_son_trang", -0.266, 0.266, cw_y1 - 0.002, cw_y1 + 0.012, z_strap - 0.016, z_strap + 0.016, col_steel_lo, col_steel_hi, true)
			for side_s: float in [-1.0, 1.0]:
				_box_span(b, "thep_son_trang", side_s * 0.263 - 0.005, side_s * 0.263 + 0.005, cw_y0, cw_y1 + 0.012, z_strap - 0.014, z_strap + 0.014, col_steel_lo, col_steel_hi, true)

	# -------------------------------------------------------------------------
	# 2. CỘT TRỤ ỐNG THÉP TRÒN TRẮNG (Ø0.10 m) & 2 THANH GIẰNG CHÉO (Ø0.048 m)
	# -------------------------------------------------------------------------
	var flange_y0: float = rail_y1
	var flange_y1: float = rail_y1 + 0.014 # 0.084 m
	_box_span(b, "thep_son_trang", -0.100, 0.100, flange_y0, flange_y1, z_pole - 0.100, z_pole + 0.100, col_steel_lo, col_steel_hi, true)
	for bx_s: float in [-1.0, 1.0]:
		for bz_s: float in [-1.0, 1.0]:
			_emit_bolt(b, "bulong_kem", Vector3(bx_s * 0.076, flange_y1, z_pole + bz_s * 0.076), Vector3.UP, 0.009, 0.008)

	# 4 gân bản mã tam giác quanh chân cột
	_emit_gusset_plate(b, "thep_son_trang",
		Vector3(0.0, flange_y1, z_pole + pole_r - 0.004),
		Vector3(0.0, flange_y1, z_pole + 0.094),
		Vector3(0.0, flange_y1 + 0.130, z_pole + pole_r - 0.004),
		0.010, col_steel_lo, col_steel_hi)
	_emit_gusset_plate(b, "thep_son_trang",
		Vector3(0.0, flange_y1, z_pole - pole_r + 0.004),
		Vector3(0.0, flange_y1, z_pole - 0.094),
		Vector3(0.0, flange_y1 + 0.130, z_pole - pole_r + 0.004),
		0.010, col_steel_lo, col_steel_hi)
	for side: float in [-1.0, 1.0]:
		_emit_gusset_plate(b, "thep_son_trang",
			Vector3(side * (pole_r - 0.004), flange_y1, z_pole),
			Vector3(side * 0.094, flange_y1, z_pole),
			Vector3(side * (pole_r - 0.004), flange_y1 + 0.130, z_pole),
			0.010, col_steel_lo, col_steel_hi)

	# Thân cột trụ ống thép tròn trắng chính (Ø 0.10 m)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang",
		[
			Vector3(0.0, flange_y1 - 0.002, z_pole),
			Vector3(0.0, pole_top_y * 0.5, z_pole),
			Vector3(0.0, pole_top_y, z_pole),
		],
		[pole_r, pole_r, pole_r],
		12,
		col_steel_lo,
		col_steel_hi,
		false,
		true
	)

	# Nắp chụp nhựa đen trên đỉnh cột trụ
	FloraPalette.add_branch_chain(
		b,
		"vien_den_muc_tieu",
		[
			Vector3(0.0, pole_top_y - 0.004, z_pole),
			Vector3(0.0, pole_top_y + 0.022, z_pole),
		],
		[pole_r + 0.005, pole_r + 0.003],
		12,
		col_dark_lo,
		col_dark_hi,
		true,
		true
	)

	# Tem dọc đen-trắng mặt trước cột
	if show_brand_labels:
		_emit_quad_xy(b, "tem_logo_cot", -0.020, 0.020, 1.72, 2.08, z_pole + pole_r + 0.002)

	# Đai kẹp tròn ở y = 1.85 m và y = 2.28 m đón cặp thanh giằng chéo chữ A phía sau cột
	var y_brace_main: float = 1.850
	var y_brace_upper: float = 2.280
	for cy_ring: float in [y_brace_main, y_brace_upper]:
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang",
			[Vector3(0.0, cy_ring - 0.022, z_pole), Vector3(0.0, cy_ring + 0.022, z_pole)],
			[pole_r + 0.006, pole_r + 0.006],
			12,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)
		for side_ear: float in [-1.0, 1.0]:
			_box_span(b, "thep_son_trang", side_ear * 0.044 - 0.008, side_ear * 0.044 + 0.008, cy_ring - 0.024, cy_ring + 0.024, z_pole - pole_r - 0.036, z_pole - pole_r + 0.008, col_steel_lo, col_steel_hi, true)
		_emit_bolt(b, "bulong_kem", Vector3(0.056, cy_ring, z_pole - pole_r - 0.020), Vector3.RIGHT, 0.007, 0.006)

	# 2 thanh giằng chéo ống thép trắng chính (Ø0.048 m -> r = 0.024 m) từ thân cột (y = 1.85 m) chéo xuống 2 bên đuôi khung đế
	var z_rear_foot: float = z_rail_rear + 0.040 # -1.150 m
	var brace_r_main: float = 0.024 # Ø0.048 m
	var rear_l_bot := Vector3(-rail_x, rail_y1 + 0.018, z_rear_foot)
	var rear_r_bot := Vector3(rail_x, rail_y1 + 0.018, z_rear_foot)
	var rear_l_top := Vector3(-0.048, y_brace_main, z_pole - pole_r - 0.016)
	var rear_r_top := Vector3(0.048, y_brace_main, z_pole - pole_r - 0.016)
	for pair: Array in [[rear_l_bot, rear_l_top], [rear_r_bot, rear_r_top]]:
		var pb: Vector3 = pair[0]
		var pt: Vector3 = pair[1]
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang",
			[pb, pb.lerp(pt, 0.5), pt],
			[brace_r_main, brace_r_main, brace_r_main],
			8,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)

	# Cặp thanh giằng phụ mảnh hơn (Ø0.030 m) nối từ dầm giữa trước đối trọng lên đai y = 2.28 m (tạo dáng 2 tầng ống giằng như ảnh P11)
	var inner_l_bot := Vector3(-rail_x, rail_y1 + 0.016, z_mid_tie)
	var inner_r_bot := Vector3(rail_x, rail_y1 + 0.016, z_mid_tie)
	var inner_l_top := Vector3(-0.046, y_brace_upper, z_pole - pole_r - 0.014)
	var inner_r_top := Vector3(0.046, y_brace_upper, z_pole - pole_r - 0.014)
	for pair2: Array in [[inner_l_bot, inner_l_top], [inner_r_bot, inner_r_top]]:
		var pb2: Vector3 = pair2[0]
		var pt2: Vector3 = pair2[1]
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang",
			[pb2, pb2.lerp(pt2, 0.5), pt2],
			[0.015, 0.015, 0.015],
			8,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)

	# Thanh giằng ngang khóa giữa cặp giằng chéo chính tại y = 0.96 m
	var t_tie: float = (0.960 - rear_l_bot.y) / maxf(0.1, rear_l_top.y - rear_l_bot.y)
	var tie_l: Vector3 = rear_l_bot.lerp(rear_l_top, t_tie)
	var tie_r: Vector3 = rear_r_bot.lerp(rear_r_top, t_tie)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang",
		[tie_l, tie_r],
		[0.015, 0.015],
		6,
		col_steel_lo,
		col_steel_hi,
		true,
		true
	)

	# -------------------------------------------------------------------------
	# 3. HỆ TAY ĐÒN THÉP TRẮNG VƯƠN NGANG/CHÉO ĐỠ BẢNG RỔ (+Z)
	# -------------------------------------------------------------------------
	var arm_x: float = 0.084
	var arm_hw: float = 0.020
	var z_arm_tail: float = z_pole - 0.130
	var z_arm_head: float = board_back_z - 0.024

	var y_up_pole: float = pole_top_y - 0.080
	var y_lo_pole: float = pole_top_y - 0.270
	var y_up_head: float = board_bot_y + 0.460
	var y_lo_head: float = board_bot_y + 0.145

	var slope_up: float = (y_up_head - y_up_pole) / maxf(0.1, z_arm_head - z_pole)
	var slope_lo: float = (y_lo_head - y_lo_pole) / maxf(0.1, z_arm_head - z_pole)
	var y_up_tail: float = y_up_pole - slope_up * (z_pole - z_arm_tail)
	var y_lo_tail: float = y_lo_pole - slope_lo * (z_pole - z_arm_tail)

	for py_piv: float in [y_lo_pole, y_up_pole]:
		FloraPalette.add_branch_chain(
			b,
			"bulong_kem",
			[Vector3(-(arm_x + arm_hw + 0.012), py_piv, z_pole), Vector3(arm_x + arm_hw + 0.012, py_piv, z_pole)],
			[0.013, 0.013],
			8,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)

	for side: float in [-1.0, 1.0]:
		var sx: float = side * arm_x
		var up_pts: Array[Vector2] = [
			Vector2(z_arm_tail, y_up_tail),
			Vector2(z_pole, y_up_pole),
			Vector2(z_arm_head, y_up_head),
		]
		var lo_pts: Array[Vector2] = [
			Vector2(z_arm_tail, y_lo_tail),
			Vector2(z_pole, y_lo_pole),
			Vector2(z_arm_head, y_lo_head),
		]
		_emit_bent_tube_yz(b, "thep_son_trang", sx, arm_hw, up_pts, col_steel_lo, col_steel_hi, true)
		_emit_bent_tube_yz(b, "thep_son_trang", sx, arm_hw, lo_pts, col_steel_lo, col_steel_hi, true)

		# Thanh chống chéo phụ từ thân cột (y = 2.40 m) lên đỡ giữa tay vươn
		var z_arm_mid: float = lerpf(z_pole, z_arm_head, 0.56)
		var y_arm_mid: float = lerpf(y_lo_pole, y_lo_head, 0.56)
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang",
			[Vector3(sx, y_lo_pole - 0.28, z_pole + pole_r - 0.005), Vector3(sx, y_arm_mid, z_arm_mid)],
			[0.015, 0.015],
			8,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)

		var tail_dir_u: Vector2 = (up_pts[0] - up_pts[1]).normalized()
		var cap_u_pos := Vector3(sx, y_up_tail + tail_dir_u.y * 0.004, z_arm_tail + tail_dir_u.x * 0.004)
		var cap_ang_u: float = atan2(up_pts[2].y - up_pts[0].y, up_pts[2].x - up_pts[0].x)
		b.box("vien_den_muc_tieu", Transform3D(Basis(Vector3.RIGHT, -cap_ang_u), cap_u_pos), Vector3(arm_hw * 2.06, arm_hw * 2.06, 0.008), col_dark_lo, col_dark_hi, true)

		var tail_dir_l: Vector2 = (lo_pts[0] - lo_pts[1]).normalized()
		var cap_l_pos := Vector3(sx, y_lo_tail + tail_dir_l.y * 0.004, z_arm_tail + tail_dir_l.x * 0.004)
		var cap_ang_l: float = atan2(lo_pts[2].y - lo_pts[0].y, lo_pts[2].x - lo_pts[0].x)
		b.box("vien_den_muc_tieu", Transform3D(Basis(Vector3.RIGHT, -cap_ang_l), cap_l_pos), Vector3(arm_hw * 2.06, arm_hw * 2.06, 0.008), col_dark_lo, col_dark_hi, true)

		_box_span(b, "thep_son_trang", sx - 0.008, sx + 0.008, y_lo_tail, y_up_tail, z_arm_tail + 0.006, z_arm_tail + 0.032, col_steel_lo, col_steel_hi, true)

	var z_mid_boom: float = lerpf(z_pole, z_arm_head, 0.54)
	var y_mid_boom_u: float = lerpf(y_up_pole, y_up_head, 0.54)
	var y_mid_boom_l: float = lerpf(y_lo_pole, y_lo_head, 0.54)
	_box_span(b, "thep_son_trang", -(arm_x - arm_hw - 0.001), arm_x - arm_hw - 0.001, y_mid_boom_u - 0.015, y_mid_boom_u + 0.015, z_mid_boom - 0.015, z_mid_boom + 0.015, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", -(arm_x - arm_hw - 0.001), arm_x - arm_hw - 0.001, y_mid_boom_l - 0.015, y_mid_boom_l + 0.015, z_mid_boom - 0.015, z_mid_boom + 0.015, col_steel_lo, col_steel_hi, true)

	# -------------------------------------------------------------------------
	# 4. KHUNG CHỮ H ĐỠ LƯNG BẢNG & BẢNG RỔ TRẮNG ĐỤC (1.80 x 1.05 x 0.04 m)
	# -------------------------------------------------------------------------
	var h_frame_z0: float = board_back_z - 0.032
	var h_frame_z1: float = board_back_z
	var h_bar_t: float = 0.034
	var h_left_x: float = -0.340
	var h_right_x: float = 0.340
	_box_span(b, "thep_son_trang", h_left_x, h_right_x, y_up_head - h_bar_t * 0.5, y_up_head + h_bar_t * 0.5, h_frame_z0, h_frame_z1, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang", h_left_x, h_right_x, y_lo_head - h_bar_t * 0.5, y_lo_head + h_bar_t * 0.5, h_frame_z0, h_frame_z1, col_steel_lo, col_steel_hi, true)
	for hx_p: float in [-arm_x, arm_x, h_left_x + 0.02, h_right_x - 0.02]:
		_box_span(b, "thep_son_trang", hx_p - 0.016, hx_p + 0.016, y_lo_head - 0.02, y_up_head + 0.02, h_frame_z0 + 0.002, h_frame_z1, col_steel_lo, col_steel_hi, true)

	# Tấm bảng rổ composite trắng đục 1.80 x 1.05 x 0.04 m
	var rim_trim: float = 0.010
	_box_span(b, "thep_vien_bang", -board_hx, board_hx, board_bot_y, board_bot_y + rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", -board_hx, board_hx, board_top_y - rim_trim, board_top_y, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", -board_hx, -board_hx + rim_trim, board_bot_y + rim_trim, board_top_y - rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", board_hx - rim_trim, board_hx, board_bot_y + rim_trim, board_top_y - rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)

	var in_hx: float = board_hx - rim_trim
	var in_y0: float = board_bot_y + rim_trim
	var in_y1: float = board_top_y - rim_trim
	var core_split_z: float = board_back_z + 0.014
	_box_span(b, "bang_ro_trang", -in_hx, in_hx, in_y0, in_y1, core_split_z, board_front_z, Color(0.92, 0.93, 0.95), Color(0.99, 0.99, 0.99), true)

	# Mặt lưng bảng màu xám sáng có gân nổi
	var rib_w: float = 0.056
	var back_lo := Color(0.80, 0.82, 0.85)
	var back_hi := Color(0.93, 0.94, 0.96)
	_box_span(b, "bang_ro_lung_xam", -(in_hx - rib_w), in_hx - rib_w, in_y0 + rib_w, in_y1 - rib_w, board_back_z + 0.008, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, in_hx, in_y0, in_y0 + rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, in_hx, in_y1 - rib_w, in_y1, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, -(in_hx - rib_w), in_y0 + rib_w, in_y1 - rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", in_hx - rib_w, in_hx, in_y0 + rib_w, in_y1 - rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -0.30, 0.30, y_lo_head - 0.055, y_up_head + 0.045, board_back_z - 0.002, board_back_z + 0.008, back_lo, back_hi, true)

	# Viền khung ngoài bảng rổ (0.045 m) & Ô vuông ngắm ném bóng chuẩn FIBA (0.59 x 0.45 m, nét 0.045 m) nhô sạch +0.008 m
	var tgt_z0: float = board_front_z - 0.001
	var tgt_z1: float = board_front_z + 0.008
	var edge_t: float = 0.045
	var col_tgt_lo := Color(0.92, 0.93, 0.95)
	var col_tgt_hi := Color.WHITE
	_box_span(b, "vien_muc_tieu_bang", -in_hx + 0.006, in_hx - 0.006, in_y0 + 0.006, in_y0 + 0.006 + edge_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", -in_hx + 0.006, in_hx - 0.006, in_y1 - 0.006 - edge_t, in_y1 - 0.006, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", -in_hx + 0.006, -in_hx + 0.006 + edge_t, in_y0 + 0.006 + edge_t, in_y1 - 0.006 - edge_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", in_hx - 0.006 - edge_t, in_hx - 0.006, in_y0 + 0.006 + edge_t, in_y1 - 0.006 - edge_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)

	var tgt_hx: float = 0.295 # rộng 0.59 m
	var tgt_t: float = 0.045
	var tgt_y0: float = rim_height + 0.025 # 3.075 m
	var tgt_y1: float = tgt_y0 + 0.450 # cao 0.45 m
	_box_span(b, "vien_muc_tieu_bang", -tgt_hx, tgt_hx, tgt_y0, tgt_y0 + tgt_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", -tgt_hx, tgt_hx, tgt_y1 - tgt_t, tgt_y1, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", -tgt_hx, -tgt_hx + tgt_t, tgt_y0 + tgt_t, tgt_y1 - tgt_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)
	_box_span(b, "vien_muc_tieu_bang", tgt_hx - tgt_t, tgt_hx, tgt_y0 + tgt_t, tgt_y1 - tgt_t, tgt_z0, tgt_z1, col_tgt_lo, col_tgt_hi, true)

	if show_brand_labels:
		var bx0: float = -in_hx + 0.006 + edge_t + 0.014
		var bx1: float = bx0 + 0.245
		var by1: float = in_y1 - 0.006 - edge_t - 0.012
		var by0: float = by1 - 0.064
		_emit_quad_xy(b, "tem_logo_bang", bx0, bx1, by0, by1, board_front_z + 0.003)

	# -------------------------------------------------------------------------
	# 5. BẢN MÃ GÂN TĂNG CỨNG, VÀNH RỔ THÉP ĐỎ CAM Ø 0.45M (Y = 3.05M) & LƯỚI DÙ TRẮNG
	# -------------------------------------------------------------------------
	var brk_z0: float = board_front_z - 0.001
	var brk_z1: float = hoop_cz - r_rim_major + 0.005
	var brk_y_top: float = rim_height - 0.002 # 3.048 m
	var brk_y_bot: float = rim_height - 0.124 # 2.926 m

	_box_span(b, "vanh_ro_cam_do", -0.096, 0.096, brk_y_bot, brk_y_top + 0.006, brk_z0, brk_z0 + 0.013, col_rim_lo, col_rim_hi, true)
	for side_x: float in [-1.0, 1.0]:
		for side_y: float in [-1.0, 1.0]:
			var bolt_y: float = (brk_y_bot + brk_y_top) * 0.5 + side_y * 0.042
			_emit_bolt(b, "bulong_kem", Vector3(side_x * 0.072, bolt_y, brk_z0 + 0.013), Vector3.BACK, 0.008, 0.007)

	_box_span(b, "vanh_ro_cam_do", -0.086, 0.086, brk_y_top - 0.016, brk_y_top, brk_z0 + 0.013, brk_z1, col_rim_lo, col_rim_hi, true)
	_box_span(b, "vanh_ro_cam_do", -0.068, 0.068, brk_y_bot + 0.012, brk_y_top - 0.016, brk_z0 + 0.013, brk_z1 - 0.016, col_rim_lo, col_rim_hi, true)

	for side: float in [-1.0, 1.0]:
		_emit_gusset_plate(b, "vanh_ro_cam_do",
			Vector3(side * 0.078, brk_y_top - 0.016, brk_z0 + 0.015),
			Vector3(side * 0.078, brk_y_bot + 0.008, brk_z0 + 0.015),
			Vector3(side * 0.078, brk_y_top - 0.016, brk_z1 - 0.006),
			0.009, col_rim_lo, col_rim_hi)

		var ang_brace: float = -PI * 0.5 + side * deg_to_rad(54.0)
		var p_rim_under := Vector3(cos(ang_brace) * r_rim_major, hoop_cy - r_rim_tube * 0.85, hoop_cz + sin(ang_brace) * r_rim_major)
		var p_brk_low := Vector3(side * 0.064, brk_y_bot + 0.022, brk_z0 + 0.036)
		var p_brace_mid := Vector3(side * 0.145, (brk_y_bot + hoop_cy) * 0.5 - 0.01, lerpf(p_brk_low.z, p_rim_under.z, 0.55))
		FloraPalette.add_branch_chain(
			b,
			"vanh_ro_cam_do",
			[p_brk_low, p_brace_mid, p_rim_under],
			[0.0085, 0.0085, 0.0080],
			6,
			col_rim_lo,
			col_rim_hi,
			true,
			true
		)

	var hoop_center := Vector3(0.0, hoop_cy, hoop_cz)
	_emit_torus_xz(b, "vanh_ro_cam_do", hoop_center, r_rim_major, r_rim_tube, 28, 8, col_rim_lo, col_rim_hi)
	_emit_torus_xz(b, "vanh_ro_cam_do", hoop_center + Vector3(0.0, -r_rim_tube - 0.004, 0.0), r_rim_major - 0.005, 0.0036, 24, 6, col_rim_lo, col_rim_hi)
	_emit_basketball_net_3d(b, hoop_center, r_rim_major - 0.006, r_rim_tube)

	root.add_child(b.commit("TruBongRoMesh", true))


func _box_span(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color, bottom: bool) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis.IDENTITY, ctr), Vector3(sx, sy, sz), lo, hi, bottom)


func _emit_quad_xy(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z_pos: float) -> void:
	var p_bl := Vector3(x0, y0, z_pos)
	var p_br := Vector3(x1, y0, z_pos)
	var p_tr := Vector3(x1, y1, z_pos)
	var p_tl := Vector3(x0, y1, z_pos)
	var n := Vector3.BACK
	var cols: Array = [Color.WHITE, Color.WHITE, Color.WHITE]
	b.tri(key, [p_tl, p_tr, p_br], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], cols)
	b.tri(key, [p_tl, p_br, p_bl], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], cols)


func _emit_bolt(b: Builder, key: String, pos: Vector3, normal: Vector3, radius: float, height: float) -> void:
	var n: Vector3 = normal.normalized()
	var ref_z: Vector3 = Vector3.BACK if absf(n.y) > 0.9 else Vector3.UP
	var x_ax: Vector3 = ref_z.cross(n).normalized()
	var z_ax: Vector3 = x_ax.cross(n).normalized()
	var basis := Basis(x_ax, n, z_ax)
	b.prism(key, Transform3D(basis, pos - n * 0.0005), 6, radius, radius * 0.94, height, Color(0.78, 0.81, 0.86), Color(0.92, 0.93, 0.96), true)


func _emit_wheel_x(b: Builder, tire_key: String, hub_key: String, center: Vector3, radius: float, width: float, sides: int) -> void:
	var x0: float = center.x - width * 0.5
	var x1: float = center.x + width * 0.5
	var hub_r: float = radius * 0.46
	var hub_x0: float = x0 - 0.003
	var hub_x1: float = x1 + 0.003

	for s: int in range(sides):
		var a0: float = TAU * float(s) / float(sides) - PI * 0.5
		var a1: float = TAU * float(s + 1) / float(sides) - PI * 0.5
		var am: float = (a0 + a1) * 0.5

		var y0: float = center.y + sin(a0) * radius
		var z0: float = center.z + cos(a0) * radius
		var y1: float = center.y + sin(a1) * radius
		var z1: float = center.z + cos(a1) * radius
		var n_out := Vector3(0.0, sin(am), cos(am)).normalized()

		var p_l0 := Vector3(x0, y0, z0)
		var p_l1 := Vector3(x0, y1, z1)
		var p_r1 := Vector3(x1, y1, z1)
		var p_r0 := Vector3(x1, y0, z0)
		b.quad(tire_key, p_l0, p_r0, p_r1, p_l1, n_out, Color(0.78, 0.80, 0.84), Color(0.94, 0.94, 0.96))

		var hy0: float = center.y + sin(a0) * hub_r
		var hz0: float = center.z + cos(a0) * hub_r
		var hy1: float = center.y + sin(a1) * hub_r
		var hz1: float = center.z + cos(a1) * hub_r
		b.quad(tire_key, Vector3(x0, hy0, hz0), p_l0, p_l1, Vector3(x0, hy1, hz1), Vector3.LEFT, Color(0.78, 0.80, 0.84), Color(0.94, 0.94, 0.96))
		b.quad(tire_key, Vector3(x1, hy0, hz0), Vector3(x1, hy1, hz1), p_r1, p_r0, Vector3.RIGHT, Color(0.78, 0.80, 0.84), Color(0.94, 0.94, 0.96))

		var c_hub_l := Vector3(hub_x0, center.y, center.z)
		var c_hub_r := Vector3(hub_x1, center.y, center.z)
		var hl0 := Vector3(hub_x0, hy0, hz0)
		var hl1 := Vector3(hub_x0, hy1, hz1)
		var hr0 := Vector3(hub_x1, hy0, hz0)
		var hr1 := Vector3(hub_x1, hy1, hz1)
		var col_h := Color(0.90, 0.91, 0.94)
		b.tri(hub_key, [c_hub_l, hl0, hl1], [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], Builder.NO_UV, [col_h, col_h, col_h])
		b.tri(hub_key, [c_hub_r, hr1, hr0], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], Builder.NO_UV, [col_h, col_h, col_h])
		b.quad(hub_key, Vector3(x0, hy0, hz0), hl0, hl1, Vector3(x0, hy1, hz1), n_out, Color(0.78, 0.81, 0.86), col_h)
		b.quad(hub_key, Vector3(x1, hy0, hz0), Vector3(x1, hy1, hz1), hr1, hr0, n_out, Color(0.78, 0.81, 0.86), col_h)


func _emit_beveled_counterweight(
	b: Builder,
	key: String,
	half_x: float,
	y0: float,
	y1: float,
	z0: float,
	z1: float,
	bevel_rear: float,
	bevel_front: float,
	lo: Color,
	hi: Color
) -> void:
	var ym_r: float = y1 - bevel_rear * 0.72
	var ym_f: float = y1 - bevel_front * 0.72
	var zr_in: float = z0 + bevel_rear
	var zf_in: float = z1 - bevel_front

	var poly_yz: Array[Vector2] = [
		Vector2(z0, y0),
		Vector2(z1, y0),
		Vector2(z1, ym_f),
		Vector2(zf_in, y1),
		Vector2(zr_in, y1),
		Vector2(z0, ym_r),
	]
	var m: int = poly_yz.size()

	for i: int in range(m):
		var p0: Vector2 = poly_yz[i]
		var p1: Vector2 = poly_yz[(i + 1) % m]
		var dz: float = p1.x - p0.x
		var dy: float = p1.y - p0.y
		var n_yz := Vector3(0.0, -dz, dy).normalized()
		var test_mid := Vector3(0.0, (p0.y + p1.y) * 0.5 - (y0 + y1) * 0.5, (p0.x + p1.x) * 0.5 - (z0 + z1) * 0.5)
		if n_yz.dot(test_mid) < 0.0:
			n_yz = -n_yz
		var c0: Color = lo.lerp(hi, clampf((p0.y - y0) / maxf(0.01, y1 - y0), 0.0, 1.0))
		var c1: Color = lo.lerp(hi, clampf((p1.y - y0) / maxf(0.01, y1 - y0), 0.0, 1.0))
		b.quad(
			key,
			Vector3(-half_x, p0.y, p0.x),
			Vector3(half_x, p0.y, p0.x),
			Vector3(half_x, p1.y, p1.x),
			Vector3(-half_x, p1.y, p1.x),
			n_yz,
			c0,
			c1
		)

	var cy_mid: float = (y0 + y1) * 0.5
	var cz_mid: float = (z0 + z1) * 0.5
	for side: float in [-1.0, 1.0]:
		var sx: float = side * half_x
		var n_side := Vector3(side, 0.0, 0.0)
		var c_ctr := Vector3(sx, cy_mid, cz_mid)
		for i: int in range(m):
			var q0: Vector2 = poly_yz[i]
			var q1: Vector2 = poly_yz[(i + 1) % m]
			var v0 := Vector3(sx, q0.y, q0.x)
			var v1 := Vector3(sx, q1.y, q1.x)
			var col0: Color = lo.lerp(hi, clampf((q0.y - y0) / maxf(0.01, y1 - y0), 0.0, 1.0))
			var col1: Color = lo.lerp(hi, clampf((q1.y - y0) / maxf(0.01, y1 - y0), 0.0, 1.0))
			b.tri(key, [c_ctr, v0, v1], [n_side, n_side, n_side], Builder.NO_UV, [lo.lerp(hi, 0.5), col0, col1])


func _emit_gusset_plate(
	b: Builder,
	key: String,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	thickness: float,
	lo: Color,
	hi: Color
) -> void:
	var raw_n: Vector3 = (p1 - p0).cross(p2 - p0)
	if raw_n.length_squared() < 1e-10:
		return
	var n_side: Vector3 = raw_n.normalized()
	var off: Vector3 = n_side * (thickness * 0.5)

	var a0: Vector3 = p0 + off
	var a1: Vector3 = p1 + off
	var a2: Vector3 = p2 + off
	var b0: Vector3 = p0 - off
	var b1: Vector3 = p1 - off
	var b2: Vector3 = p2 - off

	b.tri(key, [a0, a1, a2], [n_side, n_side, n_side], Builder.NO_UV, [lo, lo, hi])
	b.tri(key, [b0, b2, b1], [-n_side, -n_side, -n_side], Builder.NO_UV, [lo, hi, lo])

	var ctr: Vector3 = (p0 + p1 + p2) / 3.0
	var edges: Array = [[0, 1], [1, 2], [2, 0]]
	var pts_a: Array[Vector3] = [a0, a1, a2]
	var pts_b: Array[Vector3] = [b0, b1, b2]
	var pts_m: Array[Vector3] = [p0, p1, p2]
	for e_idx: int in range(edges.size()):
		var pair: Array = edges[e_idx]
		var i0: int = int(pair[0])
		var i1: int = int(pair[1])
		var edge_dir: Vector3 = (pts_m[i1] - pts_m[i0]).normalized()
		var n_edge: Vector3 = edge_dir.cross(n_side).normalized()
		if n_edge.dot(((pts_m[i0] + pts_m[i1]) * 0.5) - ctr) < 0.0:
			n_edge = -n_edge
		b.quad(key, pts_b[i0], pts_b[i1], pts_a[i1], pts_a[i0], n_edge, lo, hi)


func _emit_bent_tube_yz(
	b: Builder,
	key: String,
	x_center: float,
	half_w: float,
	pts_yz: Array[Vector2],
	lo: Color,
	hi: Color,
	cap_ends: bool
) -> void:
	var n: int = pts_yz.size()
	if n < 2:
		return

	var top_pts: Array[Vector2] = []
	var bot_pts: Array[Vector2] = []
	top_pts.resize(n)
	bot_pts.resize(n)

	for i: int in range(n):
		var t_dir := Vector2.ZERO
		var n_perp := Vector2.ZERO
		var miter: float = 1.0
		if i == 0:
			t_dir = (pts_yz[1] - pts_yz[0]).normalized()
			n_perp = Vector2(-t_dir.y, t_dir.x)
		elif i == n - 1:
			t_dir = (pts_yz[n - 1] - pts_yz[n - 2]).normalized()
			n_perp = Vector2(-t_dir.y, t_dir.x)
		else:
			var t0: Vector2 = (pts_yz[i] - pts_yz[i - 1]).normalized()
			var t1: Vector2 = (pts_yz[i + 1] - pts_yz[i]).normalized()
			var n0 := Vector2(-t0.y, t0.x)
			var n1 := Vector2(-t1.y, t1.x)
			var n_sum: Vector2 = n0 + n1
			if n_sum.length_squared() < 1e-6:
				n_perp = n0
			else:
				n_perp = n_sum.normalized()
				miter = minf(1.65, 1.0 / maxf(0.55, n_perp.dot(n0)))
		var off: Vector2 = n_perp * (half_w * miter)
		top_pts[i] = pts_yz[i] + off
		bot_pts[i] = pts_yz[i] - off

	var x0: float = x_center - half_w
	var x1: float = x_center + half_w

	for i: int in range(n - 1):
		var t0: Vector2 = top_pts[i]
		var t1: Vector2 = top_pts[i + 1]
		var b0: Vector2 = bot_pts[i]
		var b1: Vector2 = bot_pts[i + 1]

		var seg: Vector2 = (pts_yz[i + 1] - pts_yz[i]).normalized()
		var n_out_top: Vector3 = Vector3(0.0, seg.x, -seg.y).normalized()
		if n_out_top.dot(Vector3(0.0, t0.y - b0.y, t0.x - b0.x)) < 0.0:
			n_out_top = -n_out_top
		var n_out_bot: Vector3 = -n_out_top

		var v_x0_b0 := Vector3(x0, b0.y, b0.x)
		var v_x1_b0 := Vector3(x1, b0.y, b0.x)
		var v_x0_b1 := Vector3(x0, b1.y, b1.x)
		var v_x1_b1 := Vector3(x1, b1.y, b1.x)

		var v_x0_t0 := Vector3(x0, t0.y, t0.x)
		var v_x1_t0 := Vector3(x1, t0.y, t0.x)
		var v_x0_t1 := Vector3(x0, t1.y, t1.x)
		var v_x1_t1 := Vector3(x1, t1.y, t1.x)

		b.quad(key, v_x0_b0, v_x0_b1, v_x0_t1, v_x0_t0, Vector3.LEFT, lo, hi)
		b.quad(key, v_x1_b0, v_x1_b1, v_x1_t1, v_x1_t0, Vector3.RIGHT, lo, hi)
		b.quad(key, v_x0_t0, v_x1_t0, v_x1_t1, v_x0_t1, n_out_top, hi, hi)
		b.quad(key, v_x0_b0, v_x1_b0, v_x1_b1, v_x0_b1, n_out_bot, lo, lo)

	if cap_ends:
		var s0: Vector2 = (pts_yz[1] - pts_yz[0]).normalized()
		var n_start: Vector3 = Vector3(0.0, -s0.y, -s0.x).normalized()
		b.quad(
			key,
			Vector3(x0, bot_pts[0].y, bot_pts[0].x),
			Vector3(x1, bot_pts[0].y, bot_pts[0].x),
			Vector3(x1, top_pts[0].y, top_pts[0].x),
			Vector3(x0, top_pts[0].y, top_pts[0].x),
			n_start,
			lo,
			hi
		)
		var last: int = n - 1
		var s1: Vector2 = (pts_yz[last] - pts_yz[last - 1]).normalized()
		var n_end: Vector3 = Vector3(0.0, s1.y, s1.x).normalized()
		b.quad(
			key,
			Vector3(x0, bot_pts[last].y, bot_pts[last].x),
			Vector3(x1, bot_pts[last].y, bot_pts[last].x),
			Vector3(x1, top_pts[last].y, top_pts[last].x),
			Vector3(x0, top_pts[last].y, top_pts[last].x),
			n_end,
			lo,
			hi
		)


func _emit_torus_xz(
	b: Builder,
	key: String,
	center: Vector3,
	r_major: float,
	r_minor: float,
	seg_major: int,
	seg_minor: int,
	lo: Color,
	hi: Color
) -> void:
	for i: int in range(seg_major):
		var u0: float = TAU * float(i) / float(seg_major)
		var u1: float = TAU * float(i + 1) / float(seg_major)
		var rad0 := Vector3(cos(u0), 0.0, sin(u0))
		var rad1 := Vector3(cos(u1), 0.0, sin(u1))

		for j: int in range(seg_minor):
			var v0: float = TAU * float(j) / float(seg_minor)
			var v1: float = TAU * float(j + 1) / float(seg_minor)

			var n00: Vector3 = (rad0 * cos(v0) + Vector3.UP * sin(v0)).normalized()
			var n10: Vector3 = (rad1 * cos(v0) + Vector3.UP * sin(v0)).normalized()
			var n11: Vector3 = (rad1 * cos(v1) + Vector3.UP * sin(v1)).normalized()
			var n01: Vector3 = (rad0 * cos(v1) + Vector3.UP * sin(v1)).normalized()

			var p00: Vector3 = center + rad0 * r_major + n00 * r_minor
			var p10: Vector3 = center + rad1 * r_major + n10 * r_minor
			var p11: Vector3 = center + rad1 * r_major + n11 * r_minor
			var p01: Vector3 = center + rad0 * r_major + n01 * r_minor

			var c0: Color = lo.lerp(hi, sin(v0) * 0.5 + 0.5)
			var c1: Color = lo.lerp(hi, sin(v1) * 0.5 + 0.5)
			b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
			b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])


func _emit_basketball_net_3d(b: Builder, hoop_center: Vector3, hook_r: float, rim_tube_r: float) -> void:
	var hooks: int = 12
	var y_hook: float = hoop_center.y - rim_tube_r * 0.96
	var tier_dy: Array[float] = [0.0, -0.084, -0.172, -0.256, -0.334, -0.406]
	var tier_r: Array[float] = [hook_r, hook_r * 0.83, hook_r * 0.68, hook_r * 0.57, hook_r * 0.54, hook_r * 0.56]
	var n_tiers: int = tier_dy.size()

	var col_net_lo := Color(0.84, 0.86, 0.89)
	var col_net_hi := Color(0.96, 0.97, 0.98)

	for k: int in range(hooks):
		var ang_h: float = TAU * float(k) / float(hooks)
		var dir_h := Vector3(cos(ang_h), 0.0, sin(ang_h))
		var tang_h := Vector3(-sin(ang_h), 0.0, cos(ang_h))
		var h_ctr: Vector3 = hoop_center + dir_h * hook_r
		FloraPalette.add_branch_chain(
			b,
			"vanh_ro_cam_do",
			[
				h_ctr + tang_h * 0.014 + Vector3(0.0, -rim_tube_r * 0.55, 0.0),
				h_ctr + Vector3(0.0, -rim_tube_r * 1.55, 0.0),
				h_ctr - tang_h * 0.014 + Vector3(0.0, -rim_tube_r * 0.55, 0.0),
			],
			[0.0042, 0.0042, 0.0042],
			5,
			Color(0.78, 0.76, 0.80),
			Color(0.95, 0.94, 0.95),
			false,
			false
		)

	var ring_nodes: Array = []
	for t_idx: int in range(n_tiers):
		var phase: float = (0.5 * TAU / float(hooks)) if (t_idx % 2 == 1) else 0.0
		var y_cur: float = y_hook + tier_dy[t_idx]
		var r_cur: float = tier_r[t_idx]
		var row_pts: Array[Vector3] = []
		for k: int in range(hooks):
			var ang: float = TAU * float(k) / float(hooks) + phase
			var pinch: float = 1.0 + 0.022 * cos(ang * 3.0) if t_idx >= 2 else 1.0
			row_pts.append(Vector3(hoop_center.x + cos(ang) * r_cur * pinch, y_cur, hoop_center.z + sin(ang) * r_cur * pinch))
		ring_nodes.append(row_pts)

	for t_idx: int in range(n_tiers - 1):
		var upper_row: Array = ring_nodes[t_idx]
		var lower_row: Array = ring_nodes[t_idx + 1]
		var cord_r: float = 0.0068 if t_idx < 3 else 0.0076
		var even_tier: bool = (t_idx % 2 == 0)

		for k: int in range(hooks):
			var p_top: Vector3 = upper_row[k]
			var idx_a: int = k if even_tier else ((k + hooks - 1) % hooks)
			var idx_b: int = ((k + 1) % hooks) if even_tier else k

			for target_idx: int in [idx_a, idx_b]:
				var p_bot: Vector3 = lower_row[target_idx]
				var p_mid: Vector3 = p_top.lerp(p_bot, 0.5)
				var rad_in := Vector3(p_mid.x - hoop_center.x, 0.0, p_mid.z - hoop_center.z)
				if rad_in.length_squared() > 1e-6:
					p_mid -= rad_in.normalized() * 0.004
				p_mid.y -= 0.005
				FloraPalette.add_branch_chain(
					b,
					"luoi_du_trang",
					[p_top, p_mid, p_bot],
					[cord_r, cord_r * 0.95, cord_r],
					5,
					col_net_lo,
					col_net_hi,
					true,
					true
				)

			if t_idx >= 1:
				FloraPalette.add_branch_chain(
					b,
					"luoi_du_trang",
					[p_top + Vector3(0.0, 0.010, 0.0), p_top - Vector3(0.0, 0.010, 0.0)],
					[0.0094, 0.0094],
					5,
					col_net_lo,
					col_net_hi,
					true,
					true
				)

	var bottom_row: Array = ring_nodes[n_tiers - 1]
	for k: int in range(hooks):
		var p0: Vector3 = bottom_row[k]
		var p1: Vector3 = bottom_row[(k + 1) % hooks]
		var pm: Vector3 = p0.lerp(p1, 0.5) + Vector3(0.0, -0.010, 0.0)
		FloraPalette.add_branch_chain(
			b,
			"luoi_du_trang",
			[p0, pm, p1],
			[0.0076, 0.0072, 0.0076],
			5,
			col_net_lo,
			col_net_hi,
			true,
			true
		)
		FloraPalette.add_branch_chain(
			b,
			"luoi_du_trang",
			[p0 + Vector3(0.0, 0.006, 0.0), p0 + Vector3(0.0, -0.042, 0.0)],
			[0.0088, 0.0064],
			5,
			col_net_lo,
			col_net_hi,
			true,
			true
		)
		FloraPalette.add_branch_chain(
			b,
			"luoi_du_trang",
			[pm, pm + Vector3(0.0, -0.032, 0.0)],
			[0.0074, 0.0056],
			5,
			col_net_lo,
			col_net_hi,
			true,
			true
		)
