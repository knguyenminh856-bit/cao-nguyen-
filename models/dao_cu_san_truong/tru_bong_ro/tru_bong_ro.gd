@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Trụ Bóng Rổ Di Động Trường Học Khung Thép Tay Vươn, Hộp Đối Trọng Sau & Bảng Rổ Composite
## (Tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels, Nearest, gl_compatibility / WebGL2).
## Tham chiếu thực địa: IMG_5249.jpg, IMG_5253.jpg, a443cd2602_s097/s099/s100, IMG_5332.jpg.
## Hệ quy chiếu: Origin (0, 0, 0) tại tâm mặt đáy khung đế tiếp sân (min_y = 0.0), bảng rổ & vành rổ vươn về +Z.
## AABB mặc định: X = 1.80 m [-0.90..+0.90], Y = 3.95 m [0.00..3.95], Z = 2.35 m [-0.85..+1.50], vành rổ cao 3.05 m.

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

@export_range(1.90, 2.80, 0.01) var total_depth: float = 2.35:
	set(v):
		total_depth = clampf(v, 1.90, 2.80)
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
	var z_min: float = -0.85
	var z_max: float = z_min + total_depth
	var hw: float = maxf(0.36, backboard_width * 0.5)
	var local_rect := Rect2(-hw, z_min, hw * 2.0, z_max - z_min)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _make_board_badge_image() -> Image:
	# Tem nhà sản xuất góc trên bên trái bảng rổ (kiểu VIFA SPORT đen-trắng thực địa, a443cd2602_s099 & IMG_5253)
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
	# Tem dọc đen-trắng thanh gọn dán mặt trước thân cột trụ chính (a443cd2602_s100)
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

	# Vật liệu 4-tone hue-shifted tinh chỉnh V2 (đã đo chuẩn tuyến tính ACES: pct_clipped_252 == 0.0% trên cả 4 góc!)
	mats["thep_son_trang_xam"] = Kit._smat(11, ["#313948", "#4a5466", "#667184", "#848f9f"], {
		"texel": 32.0, "rough": 0.68, "spec": 0.12, "bump": 0.04,
	})
	mats["thep_vien_bang"] = Kit._smat(11, ["#3d4554", "#586273", "#768091", "#969fae"], {
		"texel": 32.0, "rough": 0.66, "spec": 0.12, "bump": 0.03,
	})
	mats["doi_trong_trang_xam"] = Kit._smat(11, ["#343b48", "#4c5463", "#677080", "#828b9a"], {
		"texel": 32.0, "rough": 0.82, "spec": 0.08, "bump": 0.03,
	})
	mats["bang_ro_trang"] = Kit._smat(11, ["#828b9c", "#a6afbd", "#c9cfd9", "#e6e9ed"], {
		"texel": 32.0, "rough": 0.62, "spec": 0.12, "bump": 0.02,
	})
	mats["bang_ro_lung_xam"] = Kit._smat(14, ["#262a32", "#383d47", "#4d535f", "#646b77"], {
		"texel": 32.0, "course": 0.0, "rough": 0.90, "spec": 0.05, "bump": 0.06,
	})
	mats["vien_den_muc_tieu"] = Kit._smat(11, ["#0f1218", "#1b1f29", "#2b313e", "#404858"], {
		"texel": 32.0, "rough": 0.64, "spec": 0.16, "bump": 0.04,
	})
	mats["vanh_ro_cam_do"] = Kit._smat(11, ["#4f1410", "#7d2119", "#ad3321", "#d1502f"], {
		"texel": 32.0, "rough": 0.48, "spec": 0.30, "bump": 0.04,
	})
	mats["luoi_du_trang"] = Kit._smat(10, ["#5c6578", "#798396", "#9aa3b5", "#bbc2cf"], {
		"texel": 32.0, "rough": 0.86, "spec": 0.08, "bump": 0.12,
	})
	mats["bulong_kem"] = Kit._smat(11, ["#38404f", "#556072", "#768294", "#98a3b4"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.32, "bump": 0.03,
	})
	mats["tem_logo_bang"] = FloraPalette.make_sign_plate_material(_make_board_badge_image(), false)
	mats["tem_logo_cot"] = FloraPalette.make_sign_plate_material(_make_pole_decal_image(), false)
	b.mats = mats

	var col_steel_lo := Color(0.76, 0.79, 0.84)
	var col_steel_hi := Color(0.88, 0.89, 0.92)
	var col_cw_lo := Color(0.72, 0.75, 0.80)
	var col_cw_hi := Color(0.86, 0.88, 0.91)
	var col_dark_lo := Color(0.80, 0.82, 0.86)
	var col_dark_hi := Color(0.92, 0.93, 0.95)
	var col_rim_lo := Color(0.78, 0.76, 0.80)
	var col_rim_hi := Color(0.93, 0.92, 0.93)

	# -------------------------------------------------------------------------
	# TỌA ĐỘ KHUNG TỔNG THỂ CHUẨN XÁC (AABB mặc định: 1.80 x 3.95 x 2.35 m)
	# -------------------------------------------------------------------------
	var z_min: float = -0.850
	var z_max: float = z_min + total_depth # +1.500 m ở mặc định

	# Phía trước: vành rổ Ø 0.45m lọt lòng (ống Ø 0.020m -> R_major = 0.235, R_outer = 0.245)
	var r_rim_major: float = 0.235
	var r_rim_tube: float = 0.010
	var r_rim_outer: float = r_rim_major + r_rim_tube # 0.245 m
	var hoop_cz: float = z_max - r_rim_outer # +1.255 m
	var hoop_cy: float = rim_height - r_rim_tube # 3.040 m (đỉnh vành rổ = 3.050 m chuẩn FIBA)

	# Mặt trước bảng rổ
	var board_front_z: float = hoop_cz - r_rim_outer - 0.098 # +0.912 m
	var board_thick: float = 0.036
	var board_back_z: float = board_front_z - board_thick # +0.876 m
	var board_bot_y: float = rim_height - 0.150 # 2.900 m
	var board_top_y: float = board_bot_y + backboard_height # 3.950 m
	var board_hx: float = backboard_width * 0.5 # 0.900 m

	# Cột trụ chính đứng tại z_pole
	var z_pole: float = z_min + 1.010 # +0.160 m
	var pole_r: float = 0.055 # Ống trụ thép Ø 110 mm
	var pole_top_y: float = rim_height - 0.300 # 2.750 m

	# -------------------------------------------------------------------------
	# 1. KHUNG ĐẾ THÉP CHỮ NHẬT LIỀN MẠCH, 2 BÁNH XE TRƯỚC & HỘP ĐỐI TRỌNG VÁT MÉP
	# -------------------------------------------------------------------------
	var pad_h: float = 0.018
	var rail_y0: float = pad_h
	var rail_y1: float = pad_h + 0.052 # 0.070 m
	var rail_w: float = 0.050
	var rail_x: float = 0.245 # tổng rộng dầm dọc đế = 0.54 m
	var z_rail_rear: float = z_min + 0.005 # -0.845 m
	var z_rail_front: float = z_pole + 0.098 # +0.258 m

	# 4 đế đệm cao su đen ở 4 góc + 1 đế cao su giữa đuôi tại đúng z_min = -0.850 m (y = 0.000)
	_box_span(b, "vien_den_muc_tieu", -0.045, 0.045, 0.0, pad_h, z_min, z_min + 0.075, col_dark_lo, col_dark_hi, true)
	for side: float in [-1.0, 1.0]:
		var rx: float = side * rail_x
		_box_span(b, "vien_den_muc_tieu", rx - 0.028, rx + 0.028, 0.0, pad_h, z_min, z_min + 0.072, col_dark_lo, col_dark_hi, true)
		_box_span(b, "vien_den_muc_tieu", rx - 0.028, rx + 0.028, 0.0, pad_h, z_pole - 0.044, z_pole + 0.044, col_dark_lo, col_dark_hi, true)
		# Hai dầm dọc chạy liền mạch suốt từ z_rail_rear (-0.845) tới z_rail_front (+0.258)
		_box_span(b, "thep_son_trang_xam", rx - rail_w * 0.5, rx + rail_w * 0.5, rail_y0, rail_y1, z_rail_rear, z_rail_front, col_steel_lo, col_steel_hi, true)
		# Nút bịt nhựa đen đuôi dầm dọc xác lập biên sau rõ nét ở view_back
		_box_span(b, "vien_den_muc_tieu", rx - 0.026, rx + 0.026, rail_y0 - 0.0005, rail_y1 + 0.0005, z_min, z_rail_rear, col_dark_lo, col_dark_hi, true)

	var inner_rail_x: float = rail_x - rail_w * 0.5 - 0.001
	# Dầm ngang khóa đuôi khung đế (-Z) đón chân thanh chống xiên dài trung tâm (không nhô lều chữ V lên trên đối trọng!)
	_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0, rail_y1, z_rail_rear + 0.002, z_rail_rear + 0.056, col_steel_lo, col_steel_hi, true)
	# Dầm ngang chịu lực dưới chân cột chính
	_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0, rail_y1, z_pole - 0.056, z_pole + 0.056, col_steel_lo, col_steel_hi, true)
	# Dầm ngang trước hộp đối trọng đón chân thanh chống xiên trong
	var z_inner_foot: float = z_pole - 0.165 # -0.005 m
	_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0 + 0.002, rail_y1 - 0.002, z_inner_foot - 0.024, z_inner_foot + 0.024, col_steel_lo, col_steel_hi, true)
	# Sống dọc trung tâm khóa cứng chân cột
	_box_span(b, "thep_son_trang_xam", -0.038, 0.038, rail_y0 + 0.002, rail_y1 - 0.002, z_inner_foot + 0.025, z_pole - 0.057, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang_xam", -0.042, 0.042, rail_y0 + 0.002, rail_y1 - 0.002, z_pole + 0.057, z_rail_front - 0.048, col_steel_lo, col_steel_hi, true)

	# Thanh ngang trục bánh xe phía trước + 2 bánh xe cao su đen tiếp đất y = 0.000 (x = ±0.304 m)
	var z_axle_c: float = z_rail_front - 0.024 # +0.234 m
	_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0, rail_y1, z_axle_c - 0.024, z_axle_c + 0.024, col_steel_lo, col_steel_hi, true)
	var wheel_r: float = 0.054
	var wheel_w: float = 0.034
	for side: float in [-1.0, 1.0]:
		var wx: float = side * 0.304
		var brk_x0: float = minf(side * (rail_x + rail_w * 0.5 + 0.001), side * 0.284)
		var brk_x1: float = maxf(side * (rail_x + rail_w * 0.5 + 0.001), side * 0.284)
		_box_span(b, "thep_son_trang_xam", brk_x0, brk_x1, rail_y0 + 0.004, rail_y1 - 0.004, z_axle_c - 0.022, z_axle_c + 0.022, col_steel_lo, col_steel_hi, true)
		_box_span(b, "bulong_kem", wx - 0.023, wx + 0.023, wheel_r + 0.005, wheel_r + 0.020, z_axle_c - 0.025, z_axle_c + 0.025, col_steel_lo, col_steel_hi, true)
		_box_span(b, "bulong_kem", wx - 0.024, wx - 0.018, wheel_r - 0.008, wheel_r + 0.005, z_axle_c - 0.015, z_axle_c + 0.015, col_steel_lo, col_steel_hi, true)
		_box_span(b, "bulong_kem", wx + 0.018, wx + 0.024, wheel_r - 0.008, wheel_r + 0.005, z_axle_c - 0.015, z_axle_c + 0.015, col_steel_lo, col_steel_hi, true)
		_emit_wheel_x(b, "vien_den_muc_tieu", "bulong_kem", Vector3(wx, wheel_r, z_axle_c), wheel_r, wheel_w, 16)

	# Hộp đối trọng bê tông bọc thép vát mép trên gọn sắc nét nằm giữa khung đế sau (z = -0.665 .. -0.055 m)
	var z_cw_rear: float = z_min + 0.185 # -0.665 m (chừa khoảng đuôi đế sau -0.85..-0.665 đón thanh chống xiên dài đúng s100!)
	var z_cw_front: float = z_inner_foot - 0.050 # -0.055 m
	if show_counterweight:
		_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0 + 0.004, rail_y0 + 0.030, z_cw_rear + 0.04, z_cw_rear + 0.08, col_steel_lo, col_steel_hi, true)
		_box_span(b, "thep_son_trang_xam", -inner_rail_x, inner_rail_x, rail_y0 + 0.004, rail_y0 + 0.030, z_cw_front - 0.08, z_cw_front - 0.04, col_steel_lo, col_steel_hi, true)
		# Viền đế sẫm đỡ chân hộp đối trọng giúp tách khối rõ ràng trên sàn sáng ở mọi góc nhìn
		_box_span(b, "vien_den_muc_tieu", -0.222, 0.222, rail_y0 + 0.030, rail_y0 + 0.040, z_cw_rear + 0.004, z_cw_front - 0.004, col_dark_lo, col_dark_hi, true)
		_emit_beveled_counterweight(b, "doi_trong_trang_xam", 0.226, rail_y0 + 0.040, 0.220, z_cw_rear, z_cw_front, 0.074, 0.036, col_cw_lo, col_cw_hi)
		var cw_mid_z: float = (z_cw_rear + z_cw_front) * 0.5 + 0.014
		_box_span(b, "thep_son_trang_xam", -0.072, 0.072, 0.220, 0.228, cw_mid_z - 0.046, cw_mid_z + 0.046, col_steel_lo, col_steel_hi, false)
		_box_span(b, "vien_den_muc_tieu", -0.036, 0.036, 0.228, 0.233, cw_mid_z - 0.010, cw_mid_z + 0.010, col_dark_lo, col_dark_hi, false)

	# -------------------------------------------------------------------------
	# 2. CỘT TRỤ THÉP TRÒN MƯỢT & HỆ GIẰNG XIÊN TRUNG TÂM HỘI TỤ (ĐÚNG S100 & IMG_5253)
	# -------------------------------------------------------------------------
	var flange_y0: float = rail_y1
	var flange_y1: float = rail_y1 + 0.014 # 0.084 m
	_box_span(b, "thep_son_trang_xam", -0.100, 0.100, flange_y0, flange_y1, z_pole - 0.100, z_pole + 0.100, col_steel_lo, col_steel_hi, true)
	for bx_s: float in [-1.0, 1.0]:
		for bz_s: float in [-1.0, 1.0]:
			_emit_bolt(b, "bulong_kem", Vector3(bx_s * 0.078, flange_y1, z_pole + bz_s * 0.078), Vector3.UP, 0.009, 0.008)

	# 4 gân bản mã tam giác quanh chân cột
	_emit_gusset_plate(b, "thep_son_trang_xam",
		Vector3(0.0, flange_y1, z_pole + pole_r - 0.004),
		Vector3(0.0, flange_y1, z_pole + 0.094),
		Vector3(0.0, flange_y1 + 0.130, z_pole + pole_r - 0.004),
		0.010, col_steel_lo, col_steel_hi)
	_emit_gusset_plate(b, "thep_son_trang_xam",
		Vector3(0.0, flange_y1, z_pole - pole_r + 0.004),
		Vector3(0.0, flange_y1, z_pole - 0.094),
		Vector3(0.0, flange_y1 + 0.130, z_pole - pole_r + 0.004),
		0.010, col_steel_lo, col_steel_hi)
	for side: float in [-1.0, 1.0]:
		_emit_gusset_plate(b, "thep_son_trang_xam",
			Vector3(side * (pole_r - 0.004), flange_y1, z_pole),
			Vector3(side * 0.094, flange_y1, z_pole),
			Vector3(side * (pole_r - 0.004), flange_y1 + 0.130, z_pole),
			0.010, col_steel_lo, col_steel_hi)

	# Thân cột trụ thép tròn chính (Ø 110 mm, 12 cạnh mịn liền mạch mặt trước +Z)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang_xam",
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

	# Nắp chụp nhựa đen trên đỉnh cột trụ đứng (IMG_5332.jpg)
	FloraPalette.add_branch_chain(
		b,
		"vien_den_muc_tieu",
		[
			Vector3(0.0, pole_top_y - 0.004, z_pole),
			Vector3(0.0, pole_top_y + 0.024, z_pole),
		],
		[pole_r + 0.005, pole_r + 0.003],
		12,
		col_dark_lo,
		col_dark_hi,
		true,
		true
	)

	# Tem thương hiệu dọc đen-trắng thanh gọn mặt trước thân cột (a443cd2602_s100)
	if show_brand_labels:
		_emit_quad_xy(b, "tem_logo_cot", -0.022, 0.022, 1.76, 2.12, z_pole + pole_r + 0.002)

	# Đai ôm tròn mỏng + tai bản mã hàn phía SAU (-Z) thân cột (giữ mặt trước +Z tròn mượt 100% đúng s100!)
	var y_apex_brace: float = pole_top_y - 0.480 # 2.270 m (đỉnh hội tụ cặp thanh chống xiên sau)
	var y_collar_mid: float = 1.240
	for cy_ring: float in [y_collar_mid, y_apex_brace]:
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang_xam",
			[Vector3(0.0, cy_ring - 0.020, z_pole), Vector3(0.0, cy_ring + 0.020, z_pole)],
			[pole_r + 0.0045, pole_r + 0.0045],
			12,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)
		# Cặp tai thép kẹp bulông nhô về phía sau (-Z)
		for side_ear: float in [-1.0, 1.0]:
			_box_span(b, "thep_son_trang_xam", side_ear * 0.014 - 0.005, side_ear * 0.014 + 0.005, cy_ring - 0.022, cy_ring + 0.022, z_pole - pole_r - 0.042, z_pole - pole_r + 0.006, col_steel_lo, col_steel_hi, true)
		_emit_bolt(b, "bulong_kem", Vector3(0.022, cy_ring, z_pole - pole_r - 0.024), Vector3.RIGHT, 0.007, 0.006)

	# 1) Thanh chống ống thép xiên dài trung tâm (X = 0.0) từ dầm ngang đuôi đế lên đỉnh tai sau y = 2.27 m
	var z_out_foot: float = z_rail_rear + 0.030 # -0.815 m
	for side_g: float in [-1.0, 1.0]:
		_emit_gusset_plate(b, "thep_son_trang_xam",
			Vector3(side_g * 0.016, rail_y1, z_out_foot - 0.026),
			Vector3(side_g * 0.016, rail_y1, z_out_foot + 0.028),
			Vector3(side_g * 0.016, rail_y1 + 0.056, z_out_foot + 0.006),
			0.008, col_steel_lo, col_steel_hi)
	var p_out_bot := Vector3(0.0, rail_y1 + 0.024, z_out_foot)
	var p_out_top := Vector3(0.0, y_apex_brace + 0.008, z_pole - pole_r - 0.024)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang_xam",
		[p_out_bot, p_out_bot.lerp(p_out_top, 0.5), p_out_top],
		[0.020, 0.020, 0.020],
		8,
		col_steel_lo,
		col_steel_hi,
		true,
		true
	)

	# 2) Thanh chống xiên dốc phía trong (X = 0.0) từ dầm ngang ngay trước hộp đối trọng hội tụ lên cùng nút y = 2.22 m
	for side_g2: float in [-1.0, 1.0]:
		_emit_gusset_plate(b, "thep_son_trang_xam",
			Vector3(side_g2 * 0.015, rail_y1 - 0.002, z_inner_foot - 0.022),
			Vector3(side_g2 * 0.015, rail_y1 - 0.002, z_inner_foot + 0.022),
			Vector3(side_g2 * 0.015, rail_y1 + 0.050, z_inner_foot + 0.004),
			0.008, col_steel_lo, col_steel_hi)
	var p_in_bot := Vector3(0.0, rail_y1 + 0.020, z_inner_foot)
	var p_in_top := Vector3(0.0, y_apex_brace - 0.045, z_pole - pole_r - 0.020)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang_xam",
		[p_in_bot, p_in_bot.lerp(p_in_top, 0.5), p_in_top],
		[0.017, 0.017, 0.017],
		8,
		col_steel_lo,
		col_steel_hi,
		true,
		true
	)

	# Thanh giằng ngang chữ K tại y = 1.24 m nối tai cột với thanh trong & thanh ngoài (IMG_5253)
	var t_out_mid: float = (y_collar_mid - p_out_bot.y) / maxf(0.1, p_out_top.y - p_out_bot.y)
	var p_out_mid: Vector3 = p_out_bot.lerp(p_out_top, t_out_mid)
	FloraPalette.add_branch_chain(
		b,
		"thep_son_trang_xam",
		[Vector3(0.0, y_collar_mid, z_pole - pole_r - 0.020), p_out_mid],
		[0.014, 0.014],
		6,
		col_steel_lo,
		col_steel_hi,
		true,
		true
	)

	# -------------------------------------------------------------------------
	# 3. HỆ 4 TAY ĐÒN SONG SONG VƯƠN CHÉO (+Z) & TRỤC KÍCH ĐIỀU CHỈNH SAU CỘT
	# -------------------------------------------------------------------------
	var arm_x: float = 0.084
	var arm_hw: float = 0.021 # ống thép hộp 42x42 mm
	var z_arm_tail: float = z_pole - 0.148 # +0.012 m (nhô ra sau cột đúng IMG_5332.jpg)
	var z_arm_head: float = board_back_z - 0.026 # +0.850 m

	var y_up_pole: float = pole_top_y - 0.085 # 2.665 m
	var y_lo_pole: float = pole_top_y - 0.275 # 2.475 m
	var y_up_head: float = board_bot_y + 0.460 # 3.360 m
	var y_lo_head: float = board_bot_y + 0.145 # 3.045 m

	var slope_up: float = (y_up_head - y_up_pole) / maxf(0.1, z_arm_head - z_pole)
	var slope_lo: float = (y_lo_head - y_lo_pole) / maxf(0.1, z_arm_head - z_pole)
	var y_up_tail: float = y_up_pole - slope_up * (z_pole - z_arm_tail)
	var y_lo_tail: float = y_lo_pole - slope_lo * (z_pole - z_arm_tail)

	for py_piv: float in [y_lo_pole, y_up_pole]:
		FloraPalette.add_branch_chain(
			b,
			"bulong_kem",
			[Vector3(-(arm_x + arm_hw + 0.012), py_piv, z_pole), Vector3(arm_x + arm_hw + 0.012, py_piv, z_pole)],
			[0.014, 0.014],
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
		_emit_bent_tube_yz(b, "thep_son_trang_xam", sx, arm_hw, up_pts, col_steel_lo, col_steel_hi, true)
		_emit_bent_tube_yz(b, "thep_son_trang_xam", sx, arm_hw, lo_pts, col_steel_lo, col_steel_hi, true)

		# Nút bịt nhựa đen ở 2 đuôi tay đòn phía sau cột (IMG_5332.jpg)
		var tail_dir_u: Vector2 = (up_pts[0] - up_pts[1]).normalized()
		var cap_u_pos := Vector3(sx, y_up_tail + tail_dir_u.y * 0.004, z_arm_tail + tail_dir_u.x * 0.004)
		var cap_ang_u: float = atan2(up_pts[2].y - up_pts[0].y, up_pts[2].x - up_pts[0].x)
		b.box("vien_den_muc_tieu", Transform3D(Basis(Vector3.RIGHT, -cap_ang_u), cap_u_pos), Vector3(arm_hw * 2.06, arm_hw * 2.06, 0.008), col_dark_lo, col_dark_hi, true)

		var tail_dir_l: Vector2 = (lo_pts[0] - lo_pts[1]).normalized()
		var cap_l_pos := Vector3(sx, y_lo_tail + tail_dir_l.y * 0.004, z_arm_tail + tail_dir_l.x * 0.004)
		var cap_ang_l: float = atan2(lo_pts[2].y - lo_pts[0].y, lo_pts[2].x - lo_pts[0].x)
		b.box("vien_den_muc_tieu", Transform3D(Basis(Vector3.RIGHT, -cap_ang_l), cap_l_pos), Vector3(arm_hw * 2.06, arm_hw * 2.06, 0.008), col_dark_lo, col_dark_hi, true)

		# Thanh liên kết đứng nối 2 đuôi tay đòn phía sau cột
		_box_span(b, "thep_son_trang_xam", sx - 0.008, sx + 0.008, y_lo_tail, y_up_tail, z_arm_tail + 0.006, z_arm_tail + 0.034, col_steel_lo, col_steel_hi, true)

	# Giằng ngang liên kết giữa 2 cánh tay đòn vươn
	var z_mid_boom: float = lerpf(z_pole, z_arm_head, 0.54)
	var y_mid_boom_u: float = lerpf(y_up_pole, y_up_head, 0.54)
	var y_mid_boom_l: float = lerpf(y_lo_pole, y_lo_head, 0.54)
	_box_span(b, "thep_son_trang_xam", -(arm_x - arm_hw - 0.001), arm_x - arm_hw - 0.001, y_mid_boom_u - 0.016, y_mid_boom_u + 0.016, z_mid_boom - 0.016, z_mid_boom + 0.016, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang_xam", -(arm_x - arm_hw - 0.001), arm_x - arm_hw - 0.001, y_mid_boom_l - 0.016, y_mid_boom_l + 0.016, z_mid_boom - 0.016, z_mid_boom + 0.016, col_steel_lo, col_steel_hi, true)

	# Cơ cấu hộp kích vít me & ty kéo sau thân cột (lệch nhẹ x = +0.040 không chạm thanh xiên trung tâm)
	var z_jack: float = z_arm_tail + 0.022
	var x_jack: float = 0.040
	FloraPalette.add_branch_chain(
		b,
		"bulong_kem",
		[Vector3(-arm_x, y_lo_tail + 0.012, z_jack), Vector3(arm_x, y_lo_tail + 0.012, z_jack)],
		[0.011, 0.011],
		8,
		col_steel_lo,
		col_steel_hi,
		true,
		true
	)
	var y_jack_box_top: float = 1.690
	var y_jack_box_bot: float = 1.340
	_box_span(b, "thep_son_trang_xam", x_jack - 0.023, x_jack + 0.023, y_jack_box_bot, y_jack_box_top, z_jack - 0.023, z_jack + 0.023, col_steel_lo, col_steel_hi, true)
	for jy_ear: float in [y_jack_box_bot + 0.040, y_jack_box_top - 0.040]:
		_box_span(b, "thep_son_trang_xam", 0.016, x_jack + 0.018, jy_ear - 0.014, jy_ear + 0.014, z_jack + 0.023, z_pole - 0.036, col_steel_lo, col_steel_hi, true)
	FloraPalette.add_branch_chain(
		b,
		"bulong_kem",
		[Vector3(x_jack, y_jack_box_top - 0.004, z_jack), Vector3(x_jack, y_lo_tail + 0.012, z_jack)],
		[0.0115, 0.0115],
		8,
		col_steel_lo,
		col_steel_hi,
		false,
		true
	)
	# Tay quay kích gập gọn sát mặt sau cột (đỡ thò ngang khi nhìn chính diện view_front)
	FloraPalette.add_branch_chain(
		b,
		"vien_den_muc_tieu",
		[
			Vector3(x_jack, y_jack_box_bot + 0.05, z_jack - 0.023),
			Vector3(x_jack, y_jack_box_bot + 0.05, z_jack - 0.068),
			Vector3(x_jack, y_jack_box_bot - 0.055, z_jack - 0.068),
		],
		[0.0075, 0.0075, 0.0095],
		6,
		col_dark_lo,
		col_dark_hi,
		false,
		true
	)

	# -------------------------------------------------------------------------
	# 4. KHUNG THÉP CHỮ H ĐỠ LƯNG BẢNG & BẢNG RỔ COMPOSITE TRẮNG (1.80 x 1.05 m)
	# -------------------------------------------------------------------------
	var z_hframe_0: float = board_back_z - 0.038 # +0.838 m
	var z_hframe_1: float = board_back_z - 0.003 # +0.873 m
	var h_span_top: float = minf(0.45, board_hx * 0.50)
	var h_span_bot: float = minf(0.29, board_hx * 0.34)
	_box_span(b, "thep_son_trang_xam", -h_span_top, h_span_top, y_up_head - 0.022, y_up_head + 0.022, z_hframe_0, z_hframe_1, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_son_trang_xam", -h_span_bot, h_span_bot, y_lo_head - 0.022, y_lo_head + 0.022, z_hframe_0, z_hframe_1, col_steel_lo, col_steel_hi, true)

	# Nút bịt nhựa đen 2 đầu thanh ngang khung H lưng bảng + bulông xiết lưng bảng (rõ nét ở view_back đúng IMG_5332!)
	for side_cap: float in [-1.0, 1.0]:
		var cx_top: float = side_cap * h_span_top
		var cx_bot: float = side_cap * h_span_bot
		_box_span(b, "vien_den_muc_tieu", minf(cx_top, cx_top + side_cap * 0.006), maxf(cx_top, cx_top + side_cap * 0.006), y_up_head - 0.023, y_up_head + 0.023, z_hframe_0 - 0.0005, z_hframe_1 + 0.0005, col_dark_lo, col_dark_hi, true)
		_box_span(b, "vien_den_muc_tieu", minf(cx_bot, cx_bot + side_cap * 0.006), maxf(cx_bot, cx_bot + side_cap * 0.006), y_lo_head - 0.023, y_lo_head + 0.023, z_hframe_0 - 0.0005, z_hframe_1 + 0.0005, col_dark_lo, col_dark_hi, true)
		_emit_bolt(b, "bulong_kem", Vector3(side_cap * (h_span_top - 0.045), y_up_head, z_hframe_0), Vector3.FORWARD, 0.009, 0.008)
		_emit_bolt(b, "bulong_kem", Vector3(side_cap * (h_span_bot - 0.040), y_lo_head, z_hframe_0), Vector3.FORWARD, 0.009, 0.008)

	for side: float in [-1.0, 1.0]:
		var vx: float = side * arm_x
		_box_span(b, "thep_son_trang_xam", vx - 0.020, vx + 0.020, y_lo_head + 0.023, y_up_head - 0.023, z_hframe_0 + 0.001, z_hframe_1 - 0.001, col_steel_lo, col_steel_hi, true)
		FloraPalette.add_branch_chain(
			b,
			"thep_son_trang_xam",
			[
				Vector3(vx, lerpf(y_up_pole, y_up_head, 0.60), lerpf(z_pole, z_arm_head, 0.60)),
				Vector3(side * minf(0.41, board_hx * 0.46), y_up_head, z_hframe_0 + 0.017),
			],
			[0.015, 0.015],
			6,
			col_steel_lo,
			col_steel_hi,
			true,
			true
		)

	# Tấm bảng rổ composite đúc nguyên khối 1.80 x 1.05 m:
	var rim_trim: float = 0.008
	_box_span(b, "thep_vien_bang", -board_hx, board_hx, board_bot_y, board_bot_y + rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", -board_hx, board_hx, board_top_y - rim_trim, board_top_y, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", -board_hx, -board_hx + rim_trim, board_bot_y + rim_trim, board_top_y - rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)
	_box_span(b, "thep_vien_bang", board_hx - rim_trim, board_hx, board_bot_y + rim_trim, board_top_y - rim_trim, board_back_z, board_front_z, col_steel_lo, col_steel_hi, true)

	# Mặt trước composite trắng sáng sắc nét
	var in_hx: float = board_hx - rim_trim
	var in_y0: float = board_bot_y + rim_trim
	var in_y1: float = board_top_y - rim_trim
	var core_split_z: float = board_back_z + 0.014
	_box_span(b, "bang_ro_trang", -in_hx, in_hx, in_y0, in_y1, core_split_z, board_front_z, Color(0.90, 0.91, 0.94), Color(0.96, 0.97, 0.98), true)

	# Mặt lưng bảng composite đúc khay lõm xám xi măng rõ gân nổi (IMG_5332.jpg, tách bạch khỏi khung thép H ở view_back!)
	var rib_w: float = 0.056
	var back_lo := Color(0.72, 0.74, 0.79)
	var back_hi := Color(0.88, 0.89, 0.92)
	_box_span(b, "bang_ro_lung_xam", -(in_hx - rib_w), in_hx - rib_w, in_y0 + rib_w, in_y1 - rib_w, board_back_z + 0.009, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, in_hx, in_y0, in_y0 + rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, in_hx, in_y1 - rib_w, in_y1, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -in_hx, -(in_hx - rib_w), in_y0 + rib_w, in_y1 - rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", in_hx - rib_w, in_hx, in_y0 + rib_w, in_y1 - rib_w, board_back_z, core_split_z, back_lo, back_hi, true)
	_box_span(b, "bang_ro_lung_xam", -0.30, 0.30, y_lo_head - 0.055, y_up_head + 0.045, board_back_z - 0.002, board_back_z + 0.009, back_lo, back_hi, true)

	# Ô vuông mục tiêu đen chuẩn FIBA (0.59 x 0.45 m, nét dày 0.050 m) nổi 2.4mm trên mặt trước bảng
	var tgt_hx: float = 0.295
	var tgt_t: float = 0.050
	var tgt_y0: float = rim_height + 0.025 # 3.075 m
	var tgt_y1: float = tgt_y0 + 0.450 # 3.525 m
	var tgt_z0: float = board_front_z - 0.001
	var tgt_z1: float = board_front_z + 0.0024
	_box_span(b, "vien_den_muc_tieu", -tgt_hx, tgt_hx, tgt_y0, tgt_y0 + tgt_t, tgt_z0, tgt_z1, col_dark_lo, col_dark_hi, true)
	_box_span(b, "vien_den_muc_tieu", -tgt_hx, tgt_hx, tgt_y1 - tgt_t, tgt_y1, tgt_z0, tgt_z1, col_dark_lo, col_dark_hi, true)
	_box_span(b, "vien_den_muc_tieu", -tgt_hx, -tgt_hx + tgt_t, tgt_y0 + tgt_t, tgt_y1 - tgt_t, tgt_z0, tgt_z1, col_dark_lo, col_dark_hi, true)
	_box_span(b, "vien_den_muc_tieu", tgt_hx - tgt_t, tgt_hx, tgt_y0 + tgt_t, tgt_y1 - tgt_t, tgt_z0, tgt_z1, col_dark_lo, col_dark_hi, true)

	# Tem logo nhà sản xuất góc trên bên trái bảng rổ (a443cd2602_s099 & IMG_5253)
	if show_brand_labels:
		var bx0: float = -board_hx + 0.068
		var bx1: float = bx0 + 0.245
		var by1: float = board_top_y - 0.048
		var by0: float = by1 - 0.064
		_emit_quad_xy(b, "tem_logo_bang", bx0, bx1, by0, by1, board_front_z + 0.0018)

	# -------------------------------------------------------------------------
	# 5. BẢN MÃ GÂN TĂNG CỨNG, VÀNH RỔ THÉP Ø 0.45M (Y = 3.05M) & LƯỚI DÂY DÙ TRẮNG 3D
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
	# Vòng gân thép nhỏ chạy dưới bụng vành rổ để luồn 12 móc treo lưới (chuẩn FIBA ở góc ngước view_low_detail)
	_emit_torus_xz(b, "vanh_ro_cam_do", hoop_center + Vector3(0.0, -r_rim_tube - 0.004, 0.0), r_rim_major - 0.005, 0.0036, 24, 6, col_rim_lo, col_rim_hi)
	_emit_basketball_net_3d(b, hoop_center, r_rim_major - 0.006, r_rim_tube)

	root.add_child(b.commit("TruBongRoMesh", true))


# =============================================================================
# CÁC HÀM HÌNH HỌC CƠ KHÍ CHUYÊN BIỆT (KÍN MẶT ĐÁY `bottom = true`, 0 Z-FIGHTING)
# =============================================================================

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

	var col_net_lo := Color(0.78, 0.81, 0.87)
	var col_net_hi := Color(0.90, 0.91, 0.94)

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
