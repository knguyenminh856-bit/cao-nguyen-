@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (Tĩnh 100%, 0 hoạt ảnh) — Bảng Thông Báo Đứng Hai Mặt Khung Thép Xám/Inox Có Chân Đế Chữ T Cổng Chính.
## Tham chiếu thực địa: IMG_5325.jpg, IMG_5330.jpg, IMG_5222.jpg (1.35 × 0.50 × 1.85 m, 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy 2 thanh chân đế chữ T tiếp đất (min_y = 0.0), mặt bảng hướng +Z/-Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

const AO_UNDER := Color(0.56, 0.59, 0.66)
const AO_BOT := Color(0.68, 0.71, 0.78)
const AO_MID := Color(0.80, 0.82, 0.87)
const AO_HI := Color(0.91, 0.92, 0.94)

@export_range(1.00, 1.80, 0.01) var total_width: float = 1.35:
	set(v):
		total_width = clampf(v, 1.00, 1.80)
		_queue()

@export_range(0.38, 0.70, 0.01) var base_depth: float = 0.50:
	set(v):
		base_depth = clampf(v, 0.38, 0.70)
		_queue()

@export_range(1.55, 2.20, 0.01) var total_height: float = 1.85:
	set(v):
		total_height = clampf(v, 1.55, 2.20)
		_queue()

@export_range(0.45, 0.72, 0.01) var board_bottom_y: float = 0.58:
	set(v):
		board_bottom_y = clampf(v, 0.45, 0.72)
		_queue()

@export_range(0.85, 1.35, 0.01) var board_height: float = 1.15:
	set(v):
		board_height = clampf(v, 0.85, 1.35)
		_queue()

@export var show_rear_cross_brace: bool = true:
	set(v):
		show_rear_cross_brace = v
		_queue()

@export var show_notice_sheets: bool = false:
	set(v):
		show_notice_sheets = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var hw: float = total_width * 0.5
	var hd: float = base_depth * 0.5
	var local_rect := Rect2(-hw, -hd, total_width, base_depth)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in range(4):
		var c: Vector2 = local_rect.position + local_rect.size * Vector2(float(i & 1), float(i >> 1))
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		if i == 0:
			out = Rect2(p.x, p.z, 0.0, 0.0)
		else:
			out = out.expand(Vector2(p.x, p.z))
	return out


func _tune_smat(mat: ShaderMaterial, cols: Array, rough: float, spec: float, bump: float) -> void:
	for i: int in range(4):
		mat.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	mat.set_shader_parameter("rough", rough)
	mat.set_shader_parameter("spec", spec)
	mat.set_shader_parameter("bump", bump)


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_BOT, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz: Vector3 = pmax - pmin
	if sz.x <= 0.0004 or sz.y <= 0.0004 or sz.z <= 0.0004:
		return
	b.box(key, Transform3D(Basis.IDENTITY, (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _add_uv_quad(b: Builder, key: String, bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, col_bot: Color, col_top: Color) -> void:
	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)
	b.tri(key, [tl, tr, br], [n, n, n], [uv_tl, uv_tr, uv_br], [col_top, col_top, col_bot])
	b.tri(key, [tl, br, bl], [n, n, n], [uv_tl, uv_br, uv_bl], [col_top, col_bot, col_bot])


func _add_gusset_prism(
	b: Builder,
	key: String,
	x_center: float,
	half_t: float,
	y_bot: float,
	y_top: float,
	z_post: float,
	z_tip: float,
	lo: Color,
	hi: Color
) -> void:
	# Bản mã tam giác vát cạnh tăng cứng mối hàn chân trụ với thanh đế chữ T (kín toàn bộ 5 mặt kể cả đáy)
	var z_sign: float = 1.0 if z_tip >= z_post else -1.0
	var x0: float = x_center - half_t
	var x1: float = x_center + half_t

	var l_bl := Vector3(x0, y_bot, z_post)
	var l_br := Vector3(x0, y_bot, z_tip)
	var l_top := Vector3(x0, y_top, z_post)

	var r_bl := Vector3(x1, y_bot, z_post)
	var r_br := Vector3(x1, y_bot, z_tip)
	var r_top := Vector3(x1, y_top, z_post)

	# Hai mặt hông trái (-X) và phải (+X)
	b.tri(key, [l_bl, l_br, l_top], [Vector3.LEFT, Vector3.LEFT, Vector3.LEFT], Builder.NO_UV, [lo, lo, hi])
	b.tri(key, [r_bl, r_top, r_br], [Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], Builder.NO_UV, [lo, hi, lo])

	# Mặt vát chéo ngoài
	var slope_v: Vector3 = l_br - l_top
	var n_slope: Vector3 = Vector3.RIGHT.cross(slope_v).normalized()
	if n_slope.y < 0.0:
		n_slope = -n_slope
	b.quad(key, l_br, r_br, r_top, l_top, n_slope, lo, hi)

	# Mặt đáy kín (bottom = true)
	b.quad(key, l_bl, r_bl, r_br, l_br, Vector3.DOWN, lo, lo)

	# Mặt lưng áp thân trụ
	var n_back := Vector3(0.0, 0.0, -z_sign)
	b.quad(key, l_bl, r_bl, r_top, l_top, n_back, lo, hi)


func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ax0: int = maxi(0, x0)
	var ay0: int = maxi(0, y0)
	var ax1: int = mini(w, x0 + rw)
	var ay1: int = mini(h, y0 + rh)
	for y: int in range(ay0, ay1):
		for x: int in range(ax0, ax1):
			img.set_pixel(x, y, col)


func _paint_panel_face_image(is_front: bool) -> Image:
	# Tấm hợp kim nhôm-composite phẳng mịn màu xám bạc mát chuẩn IMG_5325 / IMG_5330 / IMG_5222.
	# Calibrate tông xám bạc trung tính chống tuyệt đối cháy trắng ACES trên góc nắng gắt -Z (64 texels/u, Nearest).
	var w: int = 76
	var h: int = 72
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var c_edge := Color.html("#4d5563")
	var c_ao := Color.html("#6b7483")
	var c_mid := Color.html("#848e9c")
	var c_base := Color.html("#949fab")
	var c_hi := Color.html("#a2acb8")

	var mid_x: int = w / 2
	var mid_y: int = h / 2

	for y: int in range(h):
		for x: int in range(w):
			var col: Color = c_base
			# 1. Rãnh bóng âm sắc nét 2px chạy sát viền trong khung nhôm bao quanh
			if y == 0 or x == 0 or x == w - 1 or y == h - 1:
				col = c_edge
			elif y == 1 or x == 1 or x == w - 2 or y == h - 2:
				col = c_ao
			# 2. Bóng đổ nhẹ 1px dưới thanh khung trên & bên cạnh đố nhôm đứng giữa
			elif y == 2 or abs(x - mid_x) <= 2:
				col = c_ao
			elif y == 3 or abs(x - mid_x) == 3:
				col = c_mid
			# 3. Bóng nhẹ 1px dọc thanh giằng ngang mặt sau (-Z)
			elif (not is_front) and show_rear_cross_brace and abs(y - mid_y) <= 2:
				col = c_ao
			elif (not is_front) and show_rear_cross_brace and abs(y - mid_y) == 3:
				col = c_mid
			else:
				# Bề mặt tấm nhôm-composite mịn sạch, chỉ chuyển sáng dịu rất nhẹ từ trên xuống (0 nhiễu đốm!)
				if y >= 5 and y <= 18:
					col = c_hi
				elif y >= h - 7:
					col = c_mid
				elif y == 19 and (x % 2 == 0):
					col = c_hi
				elif y == h - 8 and (x % 2 == 1):
					col = c_mid
			img.set_pixel(x, y, col)

	# Đinh tán cơ khí gọn sạch ở 4 góc + giữa cạnh đứng của mỗi ô bảng (2 ô mặt trước / 4 ô mặt sau)
	var rivet_pts: Array = [
		Vector2i(4, 4), Vector2i(mid_x - 4, 4),
		Vector2i(mid_x + 4, 4), Vector2i(w - 5, 4),
		Vector2i(4, h - 5), Vector2i(mid_x - 4, h - 5),
		Vector2i(mid_x + 4, h - 5), Vector2i(w - 5, h - 5),
		Vector2i(4, mid_y), Vector2i(w - 5, mid_y),
	]
	if (not is_front) and show_rear_cross_brace:
		rivet_pts.append(Vector2i(4, mid_y - 4))
		rivet_pts.append(Vector2i(w - 5, mid_y - 4))
		rivet_pts.append(Vector2i(4, mid_y + 4))
		rivet_pts.append(Vector2i(w - 5, mid_y + 4))
		rivet_pts.append(Vector2i(mid_x - 4, mid_y - 4))
		rivet_pts.append(Vector2i(mid_x + 4, mid_y - 4))
		rivet_pts.append(Vector2i(mid_x - 4, mid_y + 4))
		rivet_pts.append(Vector2i(mid_x + 4, mid_y + 4))

	for idx: int in range(rivet_pts.size()):
		var rp: Vector2i = rivet_pts[idx]
		img.set_pixel(rp.x, rp.y, c_edge)
		if rp.y + 1 < h - 2:
			img.set_pixel(rp.x, rp.y + 1, c_hi)

	# Tùy chọn dán các tờ thông báo trường học khi bật show_notice_sheets = true
	if show_notice_sheets:
		var paper_bg := Color.html("#cfd5dc")
		var paper_sh := Color.html("#697383")
		var hdr_blue := Color.html("#1e477d")
		var hdr_red := Color.html("#9c2a2e")
		var ink := Color.html("#424d5e")

		if is_front:
			_fill_rect(img, 8, 9, 22, 26, paper_sh)
			_fill_rect(img, 7, 8, 22, 26, paper_bg)
			_fill_rect(img, 8, 9, 20, 4, hdr_blue)
			for r: int in range(6):
				_fill_rect(img, 9, 15 + r * 3, 17 - (r % 2) * 3, 1, ink)

			_fill_rect(img, 8, 40, 22, 22, paper_sh)
			_fill_rect(img, 7, 39, 22, 22, paper_bg)
			_fill_rect(img, 8, 40, 20, 3, hdr_red)
			for r: int in range(5):
				_fill_rect(img, 9, 45 + r * 3, 16 - (r % 3) * 2, 1, ink)

			_fill_rect(img, 46, 10, 23, 29, paper_sh)
			_fill_rect(img, 45, 9, 23, 29, paper_bg)
			_fill_rect(img, 46, 10, 21, 5, hdr_blue)
			for r: int in range(7):
				_fill_rect(img, 47, 17 + r * 3, 18 - (r % 2) * 4, 1, ink)

			_fill_rect(img, 48, 44, 19, 18, paper_sh)
			_fill_rect(img, 47, 43, 19, 18, Color.html("#c8bf9e"))
			for r: int in range(4):
				_fill_rect(img, 49, 47 + r * 3, 14, 1, ink)
		else:
			_fill_rect(img, 9, 10, 21, 21, paper_sh)
			_fill_rect(img, 8, 9, 21, 21, paper_bg)
			_fill_rect(img, 9, 10, 19, 3, hdr_blue)
			for r: int in range(5):
				_fill_rect(img, 10, 15 + r * 3, 15 - (r % 2) * 3, 1, ink)

	return img


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Hiệu chỉnh bảng màu 4-tone thép hộp xám bạc trung tính & khung đậm chống cháy trắng ACES trên cả 4 góc
	var mat_post: ShaderMaterial = mats["galvanized_steel"]
	_tune_smat(mat_post, ["#323740", "#4d545f", "#6c7480", "#8e96a1"], 0.50, 0.34, 0.05)

	var mat_frame_dark: ShaderMaterial = mats["pvc_pipe_grey"]
	_tune_smat(mat_frame_dark, ["#21262f", "#343c48", "#4b5564", "#667282"], 0.54, 0.30, 0.05)

	var mat_alu: ShaderMaterial = mats["inox_bright"]
	_tune_smat(mat_alu, ["#464f5c", "#636e7d", "#838f9f", "#a3aebc"], 0.44, 0.36, 0.03)

	var mat_core: ShaderMaterial = mats["sign_white_board"]
	_tune_smat(mat_core, ["#58616e", "#737d8c", "#919ba8", "#aeb7c2"], 0.78, 0.12, 0.02)

	var front_mat: StandardMaterial3D = FloraPalette.make_sign_plate_material(_paint_panel_face_image(true), false)
	front_mat.texture_repeat = false
	front_mat.vertex_color_use_as_albedo = true
	front_mat.roughness = 0.84
	front_mat.metallic_specular = 0.08
	mats["panel_front"] = front_mat

	var back_mat: StandardMaterial3D = FloraPalette.make_sign_plate_material(_paint_panel_face_image(false), false)
	back_mat.texture_repeat = false
	back_mat.vertex_color_use_as_albedo = true
	back_mat.roughness = 0.86
	back_mat.metallic_specular = 0.08
	mats["panel_back"] = back_mat

	b.mats = mats

	# Kích thước chuẩn hóa khớp tuyệt đối 1.35 × 0.50 × 1.85 m từ SPEC_ITEMS.json
	var half_w: float = total_width * 0.5
	var half_d: float = base_depth * 0.5
	var post_w: float = 0.044
	var post_d: float = 0.044
	var half_pw: float = post_w * 0.5
	var half_pd: float = post_d * 0.5
	var cap_overhang: float = 0.006
	var post_x: float = half_w - cap_overhang - half_pw # 0.647 m -> mép ngoài mũ trụ/đế đạt đúng ±0.675 m

	var inner_post_x: float = post_x - half_pw # 0.625 m
	var side_gap: float = 0.015
	var board_half_w: float = maxf(0.32, inner_post_x - side_gap) # 0.610 m -> board_w = 1.220 m!

	var foot_pad_h: float = 0.014
	var base_bar_h: float = 0.040
	var base_top_y: float = foot_pad_h + base_bar_h # 0.054 m
	var cap_h: float = 0.012
	var post_top_y: float = total_height - cap_h # 1.838 m

	# Thanh giằng ngang đỉnh ôm gọn sát mép trên bảng (khe hở gọn 2.2 cm khớp IMG_5325 / IMG_5222),
	# 2 đầu trụ vươn gọn ~4.8 cm phía trên thanh giằng chạm đúng đỉnh 1.850 m!
	var y_board_bot: float = clampf(board_bottom_y, base_top_y + 0.16, post_top_y - 0.52)
	var y_board_top: float = minf(y_board_bot + board_height, post_top_y - 0.072)
	# Mặc định: y_board_bot = 0.580 m, y_board_top = 1.730 m (cao đúng 1.150 m)
	var top_rail_h: float = 0.036
	var top_rail_y0: float = y_board_top + 0.022 # 1.752 m
	var top_rail_y1: float = top_rail_y0 + top_rail_h # 1.788 m

	# 1. Hai cụm chân đế chữ T chống lật (y = 0.000 .. 0.054 m, z = -0.250 .. +0.250 m) + 2 trụ đứng
	_build_t_bases_and_posts(b, post_x, half_pw, half_pd, cap_overhang, half_d, foot_pad_h, base_top_y, post_top_y, total_height)

	# 2. Thanh giằng ngang đỉnh + tai nối gọn trên/trái/phải + bản mã góc dưới
	_build_top_crossbar_and_brackets(b, inner_post_x, post_x, half_pw, half_pd, board_half_w, y_board_bot, y_board_top, top_rail_y0, top_rail_y1)

	# 3. Khung bảng hai mặt 1.22 × 1.15 m, mặt tấm xám bạc mịn, đố nhôm đứng giữa & khung chữ thập sau (-Z)
	_build_double_sided_board(b, board_half_w, y_board_bot, y_board_top)

	var mi: MeshInstance3D = b.commit("BangThongBaoKhungInoxMesh", true)
	root.add_child(mi)


func _build_t_bases_and_posts(
	b: Builder,
	post_x: float,
	half_pw: float,
	half_pd: float,
	cap_overhang: float,
	half_d: float,
	foot_pad_h: float,
	base_top_y: float,
	post_top_y: float,
	top_y: float
) -> void:
	var plug_len: float = 0.009
	var bar_half_z: float = half_d - plug_len # 0.241 m
	var pad_half_w: float = half_pw + cap_overhang # 0.028 m -> tổng rộng 1.350 m

	for side: float in [-1.0, 1.0]:
		var px: float = side * post_x

		# Đệm cao su chống trượt đầu trước & sau dưới thanh chữ T (chạm phẳng y = 0.000, bottom = true)
		for sz: float in [-1.0, 1.0]:
			var pz_near: float = sz * (bar_half_z - 0.076)
			var pz_far: float = sz * (bar_half_z - 0.004)
			_box_mm(
				b, "rubber_hose_black",
				Vector3(px - pad_half_w, 0.0, minf(pz_near, pz_far)),
				Vector3(px + pad_half_w, foot_pad_h, maxf(pz_near, pz_far)),
				AO_UNDER, AO_MID, true
			)

		# Thanh ngang chân đế chữ T thép hộp xám bạc (y = 0.014 .. 0.054 m, bottom = true)
		_box_mm(
			b, "galvanized_steel",
			Vector3(px - half_pw, foot_pad_h, -bar_half_z),
			Vector3(px + half_pw, base_top_y, bar_half_z),
			AO_BOT, AO_HI, true
		)

		# Hai nút bịt đầu ống thép tối màu ở mũi trước/sau thanh đế (z = ±0.241 .. ±0.250 -> tổng sâu 0.500 m)
		for sz: float in [-1.0, 1.0]:
			var z0: float = sz * bar_half_z
			var z1: float = sz * half_d
			_box_mm(
				b, "cast_iron_dark",
				Vector3(px - half_pw - 0.001, foot_pad_h + 0.001, minf(z0, z1)),
				Vector3(px + half_pw + 0.001, base_top_y - 0.001, maxf(z0, z1)),
				AO_UNDER, AO_MID, true
			)

		# Bản mã hàn chân trụ + 2 gân tam giác dày 14mm tăng cứng chống lật theo trục Z
		_box_mm(
			b, "pvc_pipe_grey",
			Vector3(px - half_pw - 0.005, base_top_y, -half_pd - 0.005),
			Vector3(px + half_pw + 0.005, base_top_y + 0.014, half_pd + 0.005),
			AO_BOT, AO_MID, true
		)
		_add_gusset_prism(b, "pvc_pipe_grey", px, 0.007, base_top_y, base_top_y + 0.122, half_pd, minf(bar_half_z - 0.032, 0.155), AO_BOT, AO_HI)
		_add_gusset_prism(b, "pvc_pipe_grey", px, 0.007, base_top_y, base_top_y + 0.122, -half_pd, -minf(bar_half_z - 0.032, 0.155), AO_BOT, AO_HI)

		# Đầu bu-lông neo giữ thanh đế phía trước & sau bản mã
		for sz: float in [-1.0, 1.0]:
			var bz: float = sz * (bar_half_z - 0.042)
			_box_mm(
				b, "cast_iron_dark",
				Vector3(px - 0.007, base_top_y, bz - 0.007),
				Vector3(px + 0.007, base_top_y + 0.007, bz + 0.007),
				AO_BOT, AO_MID, true
			)

		# Trụ đứng chính ống thép hộp vuông 0.044 × 0.044 m (y = 0.054 .. 1.838 m)
		_box_mm(
			b, "galvanized_steel",
			Vector3(px - half_pw, base_top_y, -half_pd),
			Vector3(px + half_pw, post_top_y, half_pd),
			AO_BOT, AO_HI, true
		)

		# Mũ chụp đỉnh trụ giật cấp 2 bậc (vành inox satin + nắp đen trên đỉnh y = 1.850 m)
		_box_mm(
			b, "inox_bright",
			Vector3(px - half_pw - cap_overhang, post_top_y, -half_pd - cap_overhang),
			Vector3(px + half_pw + cap_overhang, post_top_y + 0.006, half_pd + cap_overhang),
			AO_MID, AO_HI, true
		)
		_box_mm(
			b, "cast_iron_dark",
			Vector3(px - half_pw - 0.001, post_top_y + 0.006, -half_pd - 0.001),
			Vector3(px + half_pw + 0.001, top_y, half_pd + 0.001),
			AO_MID, AO_HI, true
		)


func _build_top_crossbar_and_brackets(
	b: Builder,
	inner_post_x: float,
	post_x: float,
	half_pw: float,
	half_pd: float,
	board_half_w: float,
	y_board_bot: float,
	y_board_top: float,
	top_rail_y0: float,
	top_rail_y1: float
) -> void:
	# 1. Thanh giằng ngang thép hộp trên đỉnh nối 2 trụ đứng (ôm gọn sát mép trên bảng, bottom = true)
	var rail_half_z: float = 0.018
	_box_mm(
		b, "galvanized_steel",
		Vector3(-inner_post_x, top_rail_y0, -rail_half_z),
		Vector3(inner_post_x, top_rail_y1, rail_half_z),
		AO_UNDER, AO_HI, true
	)
	# Hai cổ hàn nối thanh giằng đỉnh vào 2 trụ ngoài
	for side: float in [-1.0, 1.0]:
		var px: float = side * post_x
		_box_mm(
			b, "pvc_pipe_grey",
			Vector3(px - half_pw - 0.003, top_rail_y0 - 0.004, -half_pd - 0.003),
			Vector3(px + half_pw + 0.003, top_rail_y1 + 0.004, half_pd + 0.003),
			AO_BOT, AO_MID, true
		)

	# 2. Ba tai nối gọn (trái, giữa, phải) bắt thanh giằng đỉnh với mép trên khung bảng (khe 2.2 cm sắc nét)
	var hanger_xs: Array[float] = [-board_half_w * 0.66, 0.0, board_half_w * 0.66]
	for i: int in range(hanger_xs.size()):
		var hx: float = hanger_xs[i]
		_box_mm(
			b, "inox_bright",
			Vector3(hx - 0.013, y_board_top, -0.012),
			Vector3(hx + 0.013, top_rail_y0, 0.012),
			AO_UNDER, AO_HI, true
		)
		_box_mm(
			b, "pvc_pipe_grey",
			Vector3(hx - 0.019, top_rail_y0 - 0.003, -rail_half_z - 0.003),
			Vector3(hx + 0.019, top_rail_y1 + 0.003, rail_half_z + 0.003),
			AO_BOT, AO_MID, true
		)

	# 3. Ba tai đỡ hông (dưới, giữa, trên) nối khung bảng với 2 trụ đứng qua khe 1.5 cm khớp IMG_5325 / IMG_5222
	var lug_ys: Array[float] = [
		y_board_bot + 0.042,
		(y_board_bot + y_board_top) * 0.5,
		y_board_top - 0.042,
	]
	for side: float in [-1.0, 1.0]:
		var x_a: float = side * board_half_w
		var x_b: float = side * inner_post_x
		var x_min: float = minf(x_a, x_b)
		var x_max: float = maxf(x_a, x_b)
		var px: float = side * post_x

		for j: int in range(lug_ys.size()):
			var ly: float = lug_ys[j]
			# Thanh nối ngang qua khe hở 1.5 cm
			_box_mm(
				b, "inox_bright",
				Vector3(x_min, ly - 0.014, -0.013),
				Vector3(x_max, ly + 0.014, 0.013),
				AO_UNDER, AO_HI, true
			)
			# Cổ kẹp thép đậm ôm trụ đứng + đầu bu-lông đen 2 mặt
			_box_mm(
				b, "pvc_pipe_grey",
				Vector3(px - half_pw - 0.003, ly - 0.019, -half_pd - 0.003),
				Vector3(px + half_pw + 0.003, ly + 0.019, half_pd + 0.003),
				AO_BOT, AO_MID, true
			)
			for sz: float in [-1.0, 1.0]:
				var bz0: float = sz * (half_pd + 0.003) - (0.004 if sz < 0.0 else 0.0)
				var bz1: float = sz * (half_pd + 0.003) + (0.004 if sz > 0.0 else 0.0)
				_box_mm(
					b, "cast_iron_dark",
					Vector3(px - 0.005, ly - 0.005, bz0),
					Vector3(px + 0.005, ly + 0.005, bz1),
					AO_UNDER, AO_MID, true
				)

		# Bản mã đỡ góc dưới khung bảng (y = y_board_bot - 0.020 .. y_board_bot) gia cường chịu tải + vít gầm
		var brace_x0: float = side * (board_half_w - 0.048)
		var brace_x1: float = side * inner_post_x
		var bmin_x: float = minf(brace_x0, brace_x1)
		var bmax_x: float = maxf(brace_x0, brace_x1)
		_box_mm(
			b, "pvc_pipe_grey",
			Vector3(bmin_x, y_board_bot - 0.020, -0.014),
			Vector3(bmax_x, y_board_bot, 0.014),
			AO_UNDER, AO_MID, true
		)
		var bolt_cx: float = (bmin_x + bmax_x) * 0.5
		_box_mm(
			b, "cast_iron_dark",
			Vector3(bolt_cx - 0.005, y_board_bot - 0.023, -0.005),
			Vector3(bolt_cx + 0.005, y_board_bot - 0.020, 0.005),
			AO_UNDER, AO_MID, true
		)


func _build_double_sided_board(
	b: Builder,
	board_half_w: float,
	y_bot: float,
	y_top: float
) -> void:
	var frame_t: float = 0.030 # bề rộng khung bao thép xám đậm 3.0 cm
	var frame_hz: float = 0.020 # độ dày khung bảng 4.0 cm
	var inner_hw: float = board_half_w - frame_t
	var inner_y0: float = y_bot + frame_t
	var inner_y1: float = y_top - frame_t
	var mid_y: float = (y_bot + y_top) * 0.5

	# 1. Khung bao 4 cạnh thép hộp xám đậm (tương phản rõ với mặt bảng sáng trên cả +Z và -Z, bật bottom = true)
	_box_mm(
		b, "pvc_pipe_grey",
		Vector3(-board_half_w, y_bot, -frame_hz),
		Vector3(board_half_w, inner_y0, frame_hz),
		AO_UNDER, AO_MID, true
	)
	_box_mm(
		b, "pvc_pipe_grey",
		Vector3(-board_half_w, inner_y1, -frame_hz),
		Vector3(board_half_w, y_top, frame_hz),
		AO_MID, AO_HI, true
	)
	_box_mm(
		b, "pvc_pipe_grey",
		Vector3(-board_half_w, inner_y0, -frame_hz),
		Vector3(-inner_hw, inner_y1, frame_hz),
		AO_BOT, AO_HI, true
	)
	_box_mm(
		b, "pvc_pipe_grey",
		Vector3(inner_hw, inner_y0, -frame_hz),
		Vector3(board_half_w, inner_y1, frame_hz),
		AO_BOT, AO_HI, true
	)

	# 2. Chỉ nẹp nhôm satin chạy viền trong 4 cạnh trên cả 2 mặt +Z và -Z
	var trim_w: float = 0.008
	var trim_hz: float = frame_hz + 0.0018
	_box_mm(b, "inox_bright", Vector3(-inner_hw, inner_y0 - trim_w, -trim_hz), Vector3(inner_hw, inner_y0, trim_hz), AO_MID, AO_HI, true)
	_box_mm(b, "inox_bright", Vector3(-inner_hw, inner_y1, -trim_hz), Vector3(inner_hw, inner_y1 + trim_w, trim_hz), AO_MID, AO_HI, true)
	_box_mm(b, "inox_bright", Vector3(-inner_hw - trim_w, inner_y0, -trim_hz), Vector3(-inner_hw, inner_y1, trim_hz), AO_MID, AO_HI, true)
	_box_mm(b, "inox_bright", Vector3(inner_hw, inner_y0, -trim_hz), Vector3(inner_hw + trim_w, inner_y1, trim_hz), AO_MID, AO_HI, true)

	# 4 ốp ke góc thép tăng cứng ở 4 góc khung bảng
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx: float = sx * (board_half_w - 0.016)
			var cy: float = y_bot + 0.016 if sy < 0.0 else y_top - 0.016
			_box_mm(
				b, "galvanized_steel",
				Vector3(cx - 0.018, cy - 0.018, -frame_hz - 0.0022),
				Vector3(cx + 0.018, cy + 0.018, frame_hz + 0.0022),
				AO_BOT, AO_HI, true
			)

	# 3. Lõi tấm bảng phẳng 2 mặt (dày 2.2 cm, z = -0.011 .. +0.011 m)
	_box_mm(
		b, "sign_white_board",
		Vector3(-inner_hw, inner_y0, -0.011),
		Vector3(inner_hw, inner_y1, 0.011),
		AO_BOT, AO_MID, true
	)

	# Hai mặt hiển thị pixel-art xám bạc mịn (cách lõi 2.0 mm chống Z-fighting, calibrated chống cháy ACES dưới nắng gắt -Z)
	var face_z: float = 0.0130
	_add_uv_quad(
		b, "panel_front",
		Vector3(-inner_hw, inner_y0, face_z),
		Vector3(inner_hw, inner_y0, face_z),
		Vector3(inner_hw, inner_y1, face_z),
		Vector3(-inner_hw, inner_y1, face_z),
		Vector3.BACK,
		Color(0.79, 0.81, 0.86),
		Color(0.86, 0.88, 0.91)
	)
	_add_uv_quad(
		b, "panel_back",
		Vector3(inner_hw, inner_y0, -face_z),
		Vector3(-inner_hw, inner_y0, -face_z),
		Vector3(-inner_hw, inner_y1, -face_z),
		Vector3(inner_hw, inner_y1, -face_z),
		Vector3.FORWARD,
		Color(0.76, 0.78, 0.83),
		Color(0.82, 0.84, 0.88)
	)

	# 4. Đố nhôm đứng chính giữa chia đôi bảng thành 2 ô đứng (2 tông: thân xám đậm + sống giữa inox satin nổi bật)
	var mullion_hw: float = 0.017
	_box_mm(
		b, "pvc_pipe_grey",
		Vector3(-mullion_hw, inner_y0, -frame_hz - 0.002),
		Vector3(mullion_hw, inner_y1, frame_hz + 0.002),
		AO_BOT, AO_HI, true
	)
	_box_mm(
		b, "inox_bright",
		Vector3(-0.008, inner_y0, -frame_hz - 0.0032),
		Vector3(0.008, inner_y1, frame_hz + 0.0032),
		AO_MID, AO_HI, true
	)

	# 5. Thanh giằng ngang thép xám đậm giữa mặt sau (-Z) tạo khung chữ thập (+) chuẩn IMG_5330.jpg & IMG_5222.jpg
	if show_rear_cross_brace:
		var hbar_hh: float = 0.016
		_box_mm(
			b, "pvc_pipe_grey",
			Vector3(-inner_hw, mid_y - hbar_hh, -frame_hz - 0.0025),
			Vector3(inner_hw, mid_y + hbar_hh, -0.0115),
			AO_UNDER, AO_MID, true
		)
		# Dải sống mảnh inox satin trên thanh ngang sau + bản mã chữ thập bắt 4 đinh tán ở tâm giao
		_box_mm(
			b, "inox_bright",
			Vector3(-inner_hw, mid_y - 0.005, -frame_hz - 0.0035),
			Vector3(inner_hw, mid_y + 0.005, -frame_hz - 0.0018),
			AO_BOT, AO_HI, true
		)
		_box_mm(
			b, "galvanized_steel",
			Vector3(-0.025, mid_y - 0.025, -frame_hz - 0.0045),
			Vector3(0.025, mid_y + 0.025, -frame_hz + 0.001),
			AO_BOT, AO_HI, true
		)
		for bx: float in [-0.014, 0.014]:
			for by: float in [-0.014, 0.014]:
				_box_mm(
					b, "cast_iron_dark",
					Vector3(bx - 0.003, mid_y + by - 0.003, -frame_hz - 0.006),
					Vector3(bx + 0.003, mid_y + by + 0.003, -frame_hz - 0.0042),
					AO_UNDER, AO_MID, true
				)
