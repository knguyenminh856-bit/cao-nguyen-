@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Tủ Máy Lọc Nước Tinh Khiết & Bồn Rửa Nhỏ Hành Lang (TĨNH 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5232.jpg, IMG_5231.jpg, IMG_5233.jpg, IMG_5234.jpg & SPEC_ITEMS.json.
## Kích thước chuẩn: 0.880 x 0.380 x 1.180 m (1 unit = 1 m = 32 texels, Nearest).
## Origin (0, 0, 0) tại tâm mặt đáy tiếp sàn hành lang (min_y = 0.0), lưng áp tường -Z, mặt chính +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

const AO_DEEP := Color(0.50, 0.54, 0.62)
const AO_DARK := Color(0.64, 0.67, 0.73)
const AO_MID := Color(0.76, 0.78, 0.82)
const AO_HI := Color(0.86, 0.87, 0.89)
const AO_CREAM_LO := Color(0.70, 0.68, 0.67)
const AO_CREAM_HI := Color(0.90, 0.89, 0.87)
const AO_TOP_GLASS := Color(0.52, 0.55, 0.62)

@export var show_sink_unit: bool = true:
	set(v):
		show_sink_unit = v
		_queue()

@export var show_bucket: bool = true:
	set(v):
		show_bucket = v
		_queue()

@export var mirror_layout: bool = false:
	set(v):
		mirror_layout = v
		_queue()

@export var show_out_of_order_note: bool = false:
	set(v):
		show_out_of_order_note = v
		_queue()

@export var dark_side_body: bool = false:
	set(v):
		dark_side_body = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var local_rect: Rect2 = Rect2(-0.44, -0.19, 0.88, 0.38)
	if not show_sink_unit:
		if mirror_layout:
			local_rect = Rect2(0.01, -0.19, 0.43, 0.36)
		else:
			local_rect = Rect2(-0.44, -0.19, 0.43, 0.36)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in range(4):
		var c: Vector2 = local_rect.position + local_rect.size * Vector2(float(i & 1), float(i >> 1))
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _draw_ring(img: Image, cx: float, cy: float, r: float, thickness: float, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r_in: float = maxf(0.0, r - thickness * 0.5)
	var r_out: float = r + thickness * 0.5
	var r_in2: float = r_in * r_in
	var r_out2: float = r_out * r_out
	for y: int in range(maxi(1, int(floorf(cy - r_out - 1.0))), mini(h - 1, int(ceilf(cy + r_out + 1.0)))):
		for x: int in range(maxi(1, int(floorf(cx - r_out - 1.0))), mini(w - 1, int(ceilf(cx + r_out + 1.0)))):
			var dx: float = float(x) + 0.5 - cx
			var dy: float = float(y) + 0.5 - cy
			var d2: float = dx * dx + dy * dy
			if d2 >= r_in2 and d2 <= r_out2:
				img.set_pixel(x, y, col)


func _draw_disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: float = r * r
	for y: int in range(maxi(0, int(floorf(cy - r - 1.0))), mini(h, int(ceilf(cy + r + 1.0)))):
		for x: int in range(maxi(0, int(floorf(cx - r - 1.0))), mini(w, int(ceilf(cx + r + 1.0)))):
			var dx: float = float(x) + 0.5 - cx
			var dy: float = float(y) + 0.5 - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


func _draw_text_5px(img: Image, text: String, ox: int, oy: int, col: Color) -> void:
	var glyphs: Dictionary = {
		"A": ["0110", "1001", "1111", "1001", "1001"],
		"E": ["111", "100", "110", "100", "111"],
		"G": ["0111", "1000", "1011", "1001", "0111"],
		"H": ["1001", "1001", "1111", "1001", "1001"],
		"I": ["111", "010", "010", "010", "111"],
		"L": ["100", "100", "100", "100", "111"],
		"M": ["10001", "11011", "10101", "10001", "10001"],
		"N": ["1001", "1101", "1111", "1011", "1001"],
		"O": ["0110", "1001", "1001", "1001", "0110"],
		"P": ["1110", "1001", "1110", "1000", "1000"],
		"R": ["1110", "1001", "1110", "1010", "1001"],
		"S": ["0111", "1000", "0110", "0001", "1110"],
		"T": ["111", "010", "010", "010", "010"],
		"U": ["1001", "1001", "1001", "1001", "0110"],
		"Y": ["101", "101", "010", "010", "010"],
		" ": ["00", "00", "00", "00", "00"],
	}
	var cx: int = ox
	for i: int in range(text.length()):
		var ch: String = text[i]
		if not glyphs.has(ch):
			cx += 2
			continue
		var rows: Array = glyphs[ch]
		var gw: int = String(rows[0]).length()
		for ry: int in range(rows.size()):
			var row_s: String = String(rows[ry])
			for rx: int in range(gw):
				if row_s[rx] == "1":
					_set_px(img, cx + rx, oy + ry, col)
		cx += gw + 1


## Mặt kính cường lực đen-xanh đậm 64x176px sắc nét (IMG_5232 họa tiết vòng tròn mờ + IMG_5233 logo SUNHOUSE & tem vàng tách rõ).
func _make_front_glass_image() -> Image:
	var w: int = 64
	var h: int = 176
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg0 := Color.html("#0a0e16")
	var bg1 := Color.html("#101724")
	var bg2 := Color.html("#172133")
	var bg3 := Color.html("#22324a")
	var ring_dim := Color.html("#28405c")
	var ring_mid := Color.html("#3a5d82")
	var ring_hi := Color.html("#527da8")
	var silver := Color.html("#bcc6d4")
	var silver_dim := Color.html("#6a798f")
	var gold_dark := Color.html("#9c6d1b")
	var gold_mid := Color.html("#cc992b")
	var gold_hi := Color.html("#ebd05e")

	for y: int in range(h):
		for x: int in range(w):
			var c: Color = bg0 if y > 118 else (bg1 if y > 46 else bg2)
			var diag: int = x * 2 + y
			if (diag >= 52 and diag <= 62) or (diag >= 142 and diag <= 148):
				c = bg3 if y < 96 else bg2
			if x == 0 or x == w - 1 or y == 0 or y == h - 1:
				c = bg3
			img.set_pixel(x, y, c)

	for x: int in range(5, w - 5):
		img.set_pixel(x, 28, ring_mid)
		img.set_pixel(x, 29, bg0)

	# Chữ "SUNHOUSE" font 4px phân biệt rõ N/U/H/O/S/E, cách gọn tem vàng góc phải
	_draw_text_5px(img, "SUNHOUSE", 5, 13, silver)

	# Tem bảo hành tròn ánh vàng góc phải trên (IMG_5233 & IMG_5234)
	_draw_disc(img, 54.0, 15.0, 4.8, gold_dark)
	_draw_disc(img, 54.0, 15.0, 3.4, gold_mid)
	_draw_disc(img, 52.8, 13.8, 1.6, gold_hi)

	# Cụm 3 chấm đèn báo trạng thái có viền tối
	for idx: int in range(3):
		var lx: float = 18.0 + float(idx) * 14.0
		_draw_disc(img, lx, 38.0, 2.4, bg0)
		var led_col: Color = Color.html("#cf3b36") if idx == 0 else (Color.html("#42b356") if idx == 1 else Color.html("#3791db"))
		_draw_disc(img, lx, 38.0, 1.5, led_col)

	# Bảng 5 vạch lõi lọc bên trái (IMG_5233)
	for row_i: int in range(5):
		var ly: int = 52 + row_i * 6
		_set_px(img, 7, ly, ring_hi)
		_set_px(img, 8, ly, ring_hi)
		for lx: int in range(11, 23):
			if lx % 2 == 1:
				_set_px(img, lx, ly, silver_dim)

	# Họa tiết vòng tròn nước khắc chìm tinh tế trên mặt kính đen (IMG_5232)
	_draw_ring(img, 36.0, 108.0, 20.5, 1.1, ring_dim)
	_draw_ring(img, 36.0, 108.0, 15.0, 1.0, ring_mid)
	_draw_ring(img, 23.0, 128.0, 13.0, 1.1, ring_hi)
	_draw_ring(img, 23.0, 128.0, 9.0, 1.0, ring_dim)
	_draw_ring(img, 43.0, 141.0, 8.5, 1.0, ring_mid)
	_draw_ring(img, 42.0, 82.0, 6.5, 1.0, ring_hi)

	for x: int in range(6, w - 6):
		img.set_pixel(x, 156, ring_dim)
	_draw_text_5px(img, "ULTRAPURE", 11, 162, silver_dim)
	return img


## Tem kỹ thuật & cảnh báo điện màu vàng-trắng nhỏ dán hông tủ máy lọc (như IMG_5232).
func _make_side_sticker_image() -> Image:
	var w: int = 24
	var h: int = 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var white := Color.html("#dcd9ce")
	var border := Color.html("#5f6775")
	var yellow := Color.html("#d4a42c")
	var dark := Color.html("#1e2530")
	var blue := Color.html("#22508a")

	img.fill(white)
	for x: int in range(w):
		img.set_pixel(x, 0, border)
		img.set_pixel(x, h - 1, border)
	for y: int in range(h):
		img.set_pixel(0, y, border)
		img.set_pixel(w - 1, y, border)
	for y: int in range(3, 14):
		var span: int = int(floorf(float(y - 3) * 0.44))
		for x: int in range(6 - span, 7 + span):
			_set_px(img, x, y, yellow)
	_set_px(img, 6, 7, dark)
	_set_px(img, 6, 8, dark)
	_set_px(img, 6, 11, dark)
	for y: int in range(4, 15, 3):
		for x: int in range(13, 21):
			_set_px(img, x, y, blue if y == 4 else dark)
	return img


## Tờ giấy thông báo "MÁY HỎNG" tùy chọn (mặc định tắt, bật qua export giống IMG_5232).
func _make_out_of_order_image() -> Image:
	var w: int = 48
	var h: int = 30
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var paper := Color.html("#dedfd9")
	var edge := Color.html("#9da3ab")
	var ink := Color.html("#1a1f28")
	var tape := Color.html("#bec5cc")
	img.fill(paper)
	for x: int in range(w):
		img.set_pixel(x, 0, edge)
		img.set_pixel(x, h - 1, edge)
	for y: int in range(h):
		img.set_pixel(0, y, edge)
		img.set_pixel(w - 1, y, edge)
	for x: int in range(18, 30):
		img.set_pixel(x, 1, tape)
		img.set_pixel(x, 2, tape)
	_draw_text_5px(img, "MAY HONG", 6, 12, ink)
	return img


func _add_textured_quad_z(
	b: Variant,
	mat_key: String,
	center: Vector3,
	half_w: float,
	half_h: float,
	facing_pos_z: bool = true
) -> void:
	var n: Vector3 = Vector3.BACK if facing_pos_z else Vector3.FORWARD
	var x_dir: float = 1.0 if facing_pos_z else -1.0
	var p_tl: Vector3 = center + Vector3(-half_w * x_dir, half_h, 0.0)
	var p_tr: Vector3 = center + Vector3(half_w * x_dir, half_h, 0.0)
	var p_br: Vector3 = center + Vector3(half_w * x_dir, -half_h, 0.0)
	var p_bl: Vector3 = center + Vector3(-half_w * x_dir, -half_h, 0.0)
	var tint := Color(0.92, 0.93, 0.95)
	b.tri(mat_key, [p_tl, p_tr, p_br], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [tint, tint, tint])
	b.tri(mat_key, [p_tl, p_br, p_bl], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [tint, tint, tint])


func _add_textured_quad_x(
	b: Variant,
	mat_key: String,
	center: Vector3,
	half_z: float,
	half_h: float,
	facing_pos_x: bool = true
) -> void:
	var n: Vector3 = Vector3.RIGHT if facing_pos_x else Vector3.LEFT
	var z_dir: float = -1.0 if facing_pos_x else 1.0
	var p_tl: Vector3 = center + Vector3(0.0, half_h, -half_z * z_dir)
	var p_tr: Vector3 = center + Vector3(0.0, half_h, half_z * z_dir)
	var p_br: Vector3 = center + Vector3(0.0, -half_h, half_z * z_dir)
	var p_bl: Vector3 = center + Vector3(0.0, -half_h, -half_z * z_dir)
	var tint := Color(0.92, 0.92, 0.92)
	b.tri(mat_key, [p_tl, p_tr, p_br], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [tint, tint, tint])
	b.tri(mat_key, [p_tl, p_br, p_bl], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [tint, tint, tint])


## Quạt tản nhiệt tròn có nan đồng tâm hông tủ lọc nước (đúng dáng tròn IMG_5232).
func _add_side_round_fan_grille(b: Variant, face_x: float, cy: float, cz: float, dir_x: float, radius: float) -> void:
	var segs: int = 12
	var n_out := Vector3(dir_x, 0.0, 0.0)
	var x_bg: float = face_x + dir_x * 0.0012
	var x_ring: float = face_x + dir_x * 0.0024

	var center_pt := Vector3(x_bg, cy, cz)
	for i: int in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := Vector3(x_bg, cy + sin(a0) * radius, cz + cos(a0) * radius)
		var p1 := Vector3(x_bg, cy + sin(a1) * radius, cz + cos(a1) * radius)
		b.tri("drain_dark", [center_pt, p0, p1], [n_out, n_out, n_out], Builder.NO_UV, [AO_DEEP, AO_DEEP, AO_DEEP])

	for r_loop: float in [radius, radius * 0.56]:
		var pts: Array[Vector3] = []
		var rads: Array[float] = []
		for i: int in range(segs + 1):
			var ang: float = TAU * float(i) / float(segs)
			pts.append(Vector3(x_ring, cy + sin(ang) * r_loop, cz + cos(ang) * r_loop))
			rads.append(0.0030)
		FloraPalette.add_branch_chain(b, "galvanized_steel", pts, rads, 5, AO_DARK, AO_MID, false, false)

	for sp_i: int in range(4):
		var ang_s: float = PI * float(sp_i) / 4.0
		var d_yz := Vector3(0.0, sin(ang_s) * radius, cos(ang_s) * radius)
		FloraPalette.add_branch_chain(
			b,
			"galvanized_steel",
			[Vector3(x_ring, cy, cz) - d_yz, Vector3(x_ring, cy, cz) + d_yz],
			[0.0030, 0.0030],
			4,
			AO_DARK,
			AO_MID,
			true,
			true
		)
	var hub_c := Vector3(x_ring + dir_x * 0.0012, cy, cz)
	for i: int in range(8):
		var a0: float = TAU * float(i) / 8.0
		var a1: float = TAU * float(i + 1) / 8.0
		var p0 := Vector3(hub_c.x, cy + sin(a0) * 0.011, cz + cos(a0) * 0.011)
		var p1 := Vector3(hub_c.x, cy + sin(a1) * 0.011, cz + cos(a1) * 0.011)
		b.tri("rubber_hose_black", [hub_c, p0, p1], [n_out, n_out, n_out], Builder.NO_UV, [AO_DEEP, AO_DEEP, AO_DEEP])


func _add_gooseneck_faucet(
	b: Variant,
	base_pos: Vector3,
	arch_top_y: float,
	reach_dir: Vector3,
	reach_len: float,
	tip_drop: float,
	tube_r: float,
	collar_mat: String,
	lever_side: float
) -> void:
	var base_prof: Array[Vector2] = [
		Vector2(tube_r * 2.35, 0.0),
		Vector2(tube_r * 2.20, 0.008),
		Vector2(tube_r * 1.65, 0.015),
		Vector2(tube_r * 1.55, 0.030),
		Vector2(tube_r * 1.15, 0.034),
	]
	FloraPalette.add_revolved_profile(b, "chrome_faucet", base_pos, base_prof, 12, true, true, AO_DARK, AO_HI)

	if collar_mat != "":
		var ring_prof: Array[Vector2] = [
			Vector2(tube_r * 1.72, 0.017),
			Vector2(tube_r * 1.72, 0.025),
		]
		FloraPalette.add_revolved_profile(b, collar_mat, base_pos, ring_prof, 12, true, true, AO_MID, AO_HI)

	var side_vec: Vector3 = Vector3.UP.cross(reach_dir).normalized() * lever_side
	var lever_start: Vector3 = base_pos + Vector3(0.0, 0.023, 0.0) + side_vec * (tube_r * 1.35)
	var lever_end: Vector3 = lever_start + side_vec * 0.036 + Vector3(0.0, 0.008, 0.0)
	FloraPalette.add_branch_chain(
		b,
		"chrome_faucet",
		[lever_start, lever_end],
		[tube_r * 0.52, tube_r * 0.42],
		6,
		AO_DARK,
		AO_HI,
		true,
		true
	)
	if collar_mat != "":
		var cap_end: Vector3 = lever_end + side_vec * 0.009 + Vector3(0.0, 0.002, 0.0)
		FloraPalette.add_branch_chain(b, collar_mat, [lever_end, cap_end], [tube_r * 0.56, tube_r * 0.50], 6, AO_MID, AO_HI, true, true)

	var arch_c_y: float = arch_top_y - tube_r
	var stem_y: float = base_pos.y + 0.032
	var curve_pts: Array[Vector3] = []
	var curve_rads: Array[float] = []

	curve_pts.append(Vector3(base_pos.x, stem_y - 0.004, base_pos.z))
	curve_rads.append(tube_r)
	var bend_start_y: float = arch_c_y - reach_len * 0.55
	if bend_start_y > stem_y + 0.02:
		curve_pts.append(Vector3(base_pos.x, lerpf(stem_y, bend_start_y, 0.55), base_pos.z))
		curve_rads.append(tube_r)
		curve_pts.append(Vector3(base_pos.x, bend_start_y, base_pos.z))
		curve_rads.append(tube_r)

	var r_arch: float = reach_len * 0.5
	var arch_center: Vector3 = Vector3(base_pos.x, bend_start_y, base_pos.z) + reach_dir * r_arch
	var arch_h_scale: float = (arch_c_y - bend_start_y) / maxf(0.005, r_arch)
	var steps: int = 8
	for i: int in range(1, steps + 1):
		var a: float = PI * float(i) / float(steps)
		var pt: Vector3 = arch_center - reach_dir * (cos(a) * r_arch) + Vector3(0.0, sin(a) * r_arch * arch_h_scale, 0.0)
		curve_pts.append(pt)
		curve_rads.append(tube_r)

	var tip_base: Vector3 = arch_center + reach_dir * r_arch - Vector3(0.0, maxf(0.012, tip_drop), 0.0)
	curve_pts.append(tip_base)
	curve_rads.append(tube_r * 0.94)
	curve_pts.append(tip_base - Vector3(0.0, 0.012, 0.0))
	curve_rads.append(tube_r * 1.18)

	FloraPalette.add_branch_chain(b, "chrome_faucet", curve_pts, curve_rads, 8, AO_MID, AO_HI, true, true)


func _build_purifier_cabinet(b: Variant, sx: float) -> void:
	# Khóa chặt biên ngoài tủ trong X ∈ [-0.440, -0.014], Z ∈ [-0.190, +0.165] (chuẩn tuyệt đối 0.880 × 0.380 m)
	var cab_cx: float = -0.226 * sx
	var cab_w: float = 0.422
	var cab_d: float = 0.336
	var cab_cz: float = -0.015
	var z_front: float = cab_cz + cab_d * 0.5 # +0.153
	var z_back: float = cab_cz - cab_d * 0.5  # -0.183

	# 1. Bốn chân đế cao su đen tiếp sàn chính xác tại y = 0.000 (bật bottom = true)
	var foot_h: float = 0.022
	var fx_off: float = cab_w * 0.5 - 0.042
	var fz_off: float = cab_d * 0.5 - 0.040
	for ix: float in [-1.0, 1.0]:
		for iz: float in [-1.0, 1.0]:
			var fp := Vector3(cab_cx + ix * fx_off, foot_h * 0.5, cab_cz + iz * fz_off)
			b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, fp), Vector3(0.048, foot_h, 0.048), AO_DEEP, AO_DARK, true)

	b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.016, cab_cz)), Vector3(cab_w - 0.024, 0.020, cab_d - 0.024), AO_DEEP, AO_DARK, true)

	# 2. Thân vỏ kim loại sơn kem ngà ấm (y = 0.024 .. 0.946), đáy kín 100%
	var body_y0: float = 0.024
	var body_y1: float = 0.946
	var body_h: float = body_y1 - body_y0
	var body_cy: float = (body_y0 + body_y1) * 0.5
	# dark_side_body: hông/lưng/nóc chuyển sang sơn tĩnh điện đen than; body_cream giữ nguyên cho ống RO + cốc siphon
	var body_mat: String = "body_dark" if dark_side_body else "body_cream"
	var back_mat: String = "body_dark" if dark_side_body else "back_steel"
	var body_ao_lo: Color = AO_DARK if dark_side_body else AO_CREAM_LO
	var body_ao_hi: Color = AO_MID if dark_side_body else AO_CREAM_HI
	b.box(body_mat, Transform3D(Basis.IDENTITY, Vector3(cab_cx, body_cy, cab_cz)), Vector3(cab_w, body_h, cab_d), body_ao_lo, body_ao_hi, true)

	# Hai nẹp viền dọc mặt trước trái/phải sơn kem ngà nổi nhẹ 4mm
	var pillar_w: float = 0.062
	var glass_w: float = cab_w - pillar_w * 2.0
	for side: float in [-1.0, 1.0]:
		var px: float = cab_cx + side * (cab_w * 0.5 - pillar_w * 0.5)
		b.box(body_mat, Transform3D(Basis.IDENTITY, Vector3(px, body_cy, z_front + 0.002)), Vector3(pillar_w, body_h - 0.004, 0.004), body_ao_lo, body_ao_hi, true)

	# Viền inox tối bao quanh tấm kính đen mặt trước
	var glass_h: float = body_h - 0.036
	var glass_cy: float = body_cy - 0.004
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(cab_cx, glass_cy, z_front + 0.0025)), Vector3(glass_w + 0.012, glass_h + 0.012, 0.005), AO_DARK, AO_MID, true)

	# Tấm kính cường lực đen-xanh bóng
	b.box("glass_black", Transform3D(Basis.IDENTITY, Vector3(cab_cx, glass_cy, z_front + 0.0055)), Vector3(glass_w, glass_h, 0.006), AO_MID, AO_HI, true)

	# Mặt đồ họa kính cường lực pixel-art 64x176 (+2mm trước bề mặt kính -> 0 Z-fighting)
	_add_textured_quad_z(b, "front_glass_plate", Vector3(cab_cx, glass_cy, z_front + 0.0102), glass_w * 0.486, glass_h * 0.488, true)

	if show_out_of_order_note:
		_add_textured_quad_z(b, "out_of_order_plate", Vector3(cab_cx, 0.785, z_front + 0.0125), 0.135, 0.088, true)

	# 3. Mặt kính đen cường lực trên nóc tủ sâu màu đen bóng nổi bật (khử lóa trắng mặt ngang 100% đúng IMG_5232)
	b.box(body_mat, Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.952, cab_cz)), Vector3(cab_w + 0.004, 0.012, cab_d + 0.004), body_ao_lo, body_ao_hi, true)
	b.box("top_glass_black", Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.960, cab_cz)), Vector3(cab_w - 0.016, 0.008, cab_d - 0.016), AO_TOP_GLASS, AO_TOP_GLASS, true)

	# 4. Khay hứng nước inox gọn, thấp, tương phản rõ trên nền kính đen mặt nóc (y = 0.964 .. 0.973)
	var tray_w: float = 0.256
	var tray_d: float = 0.096
	var tray_cz: float = z_front - 0.088
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.9675, tray_cz)), Vector3(tray_w, 0.007, tray_d), AO_DARK, AO_HI, true)
	b.box("drain_dark", Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.9702, tray_cz)), Vector3(tray_w - 0.020, 0.003, tray_d - 0.018), AO_DEEP, AO_DARK, true)
	for bar_i: int in range(5):
		var tz: float = tray_cz - (tray_d * 0.5 - 0.018) + float(bar_i) * ((tray_d - 0.036) / 4.0)
		b.box("chrome_faucet", Transform3D(Basis.IDENTITY, Vector3(cab_cx, 0.9722, tz)), Vector3(tray_w - 0.024, 0.003, 0.005), AO_DARK, AO_HI, true)

	# 5. Hai vòi cổ ngỗng inox Nóng (Đỏ) & Lạnh (Xanh lam) cao đúng y = 1.180 m
	var faucet_z: float = cab_cz - 0.068
	var f_left_x: float = cab_cx - 0.092
	var f_right_x: float = cab_cx + 0.092
	_add_gooseneck_faucet(b, Vector3(f_left_x, 0.964, faucet_z), 1.180, Vector3.BACK, 0.122, 0.016, 0.0085, "pccc_red_paint", -1.0)
	_add_gooseneck_faucet(b, Vector3(f_right_x, 0.964, faucet_z), 1.180, Vector3.BACK, 0.122, 0.016, 0.0085, "sign_blue_paint", 1.0)

	# Hai núm van vặn nhỏ cạnh chân vòi
	for kx: float in [cab_cx - 0.034, cab_cx + 0.034]:
		var knob_prof: Array[Vector2] = [
			Vector2(0.014, 0.0),
			Vector2(0.013, 0.015),
			Vector2(0.010, 0.020),
		]
		FloraPalette.add_revolved_profile(b, "chrome_faucet", Vector3(kx, 0.964, faucet_z + 0.024), knob_prof, 10, true, true, AO_DARK, AO_HI)

	# 6. Chi tiết hai mặt hông tủ (cửa chớp ngang trên + quạt tròn 12 cạnh + tem vàng)
	var inner_side_dir: float = sx
	var inner_face_x: float = cab_cx + inner_side_dir * (cab_w * 0.5)
	var outer_face_x: float = cab_cx - inner_side_dir * (cab_w * 0.5)

	for s_dir: float in [-1.0, 1.0]:
		var fx: float = cab_cx + s_dir * (cab_w * 0.5)
		b.box("drain_dark", Transform3D(Basis.IDENTITY, Vector3(fx + s_dir * 0.0005, 0.835, cab_cz - 0.02)), Vector3(0.0025, 0.086, 0.118), AO_DEEP, AO_DARK, true)
		for slat: int in range(6):
			var sy: float = 0.799 + float(slat) * 0.0145
			b.box(body_mat, Transform3D(Basis.IDENTITY, Vector3(fx + s_dir * 0.0016, sy, cab_cz - 0.02)), Vector3(0.0024, 0.0055, 0.112), body_ao_lo, body_ao_hi, true)

	_add_side_round_fan_grille(b, inner_face_x, 0.340, cab_cz - 0.032, inner_side_dir, 0.048)

	_add_textured_quad_x(b, "side_warning_sticker", Vector3(inner_face_x + inner_side_dir * 0.0018, 0.840, z_front - 0.056), 0.032, 0.025, inner_side_dir > 0.0)
	b.box("drain_dark", Transform3D(Basis.IDENTITY, Vector3(outer_face_x - inner_side_dir * 0.0005, 0.620, cab_cz)), Vector3(0.0025, 0.032, 0.082), AO_DEEP, AO_DARK, true)

	# 7. Mặt lưng tủ (view_back.png): tấm lưng tôn xám + 2 cửa gió + cút đấu nước sau + hộp cầu đấu dây nguồn (giữ gọn >= -0.190)
	b.box(back_mat, Transform3D(Basis.IDENTITY, Vector3(cab_cx, body_cy, z_back - 0.0015)), Vector3(cab_w - 0.032, body_h - 0.040, 0.003), AO_DARK, AO_MID, true)
	for vy: float in [0.78, 0.24]:
		b.box("drain_dark", Transform3D(Basis.IDENTITY, Vector3(cab_cx, vy, z_back - 0.0032)), Vector3(0.24, 0.068, 0.003), AO_DEEP, AO_DARK, true)
		for sl: int in range(4):
			b.box(back_mat, Transform3D(Basis.IDENTITY, Vector3(cab_cx, vy - 0.022 + float(sl) * 0.015, z_back - 0.0046)), Vector3(0.23, 0.005, 0.0022), AO_DARK, AO_MID, true)
	# Hai thanh đệm tường chạm chính xác biên z = -0.190
	for py_b: float in [0.14, 0.88]:
		b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, Vector3(cab_cx, py_b, -0.1865)), Vector3(0.32, 0.020, 0.007), AO_DEEP, AO_DARK, true)
	# Cụm 2 cút đấu nhanh cấp/xả nước RO + hộp công tắc nguồn nhỏ trên lưng sau
	b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, Vector3(cab_cx - 0.11 * sx, 0.56, -0.1865)), Vector3(0.044, 0.056, 0.007), AO_DEEP, AO_DARK, true)
	b.box("pccc_red_paint", Transform3D(Basis.IDENTITY, Vector3(cab_cx - 0.11 * sx, 0.57, -0.1885)), Vector3(0.016, 0.018, 0.003), AO_MID, AO_HI, true)
	for fx_n: float in [cab_cx + 0.08 * sx, cab_cx + 0.13 * sx]:
		b.box("chrome_faucet", Transform3D(Basis.IDENTITY, Vector3(fx_n, 0.42, -0.1865)), Vector3(0.018, 0.018, 0.007), AO_DARK, AO_HI, true)


func _build_sink_and_plumbing(b: Variant, sx: float) -> void:
	var sink_cx: float = 0.230 * sx
	var sink_w: float = 0.420 # X từ 0.020 đến 0.440 (khi sx = 1)
	var rim_y: float = 0.780
	var rim_t: float = 0.015
	var bowl_bot_y: float = 0.692
	var wall_t: float = 0.014

	var z_back: float = -0.190
	var z_front: float = 0.190
	var x_inner: float = sink_cx - 0.210 * sx
	var x_outer: float = sink_cx + 0.210 * sx
	var x_min: float = minf(x_inner, x_outer)
	var x_max: float = maxf(x_inner, x_outer)

	# 1. Chậu rửa inox mảnh áp tường có gờ chắn nước sau & lòng chậu lõm thụt vào dưới vành mép
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, 0.797, z_back + 0.006)), Vector3(sink_w, 0.034, 0.012), AO_DARK, AO_HI, true)

	var ledge_d: float = 0.092
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, rim_y - rim_t * 0.5, z_back + ledge_d * 0.5)), Vector3(sink_w, rim_t, ledge_d), AO_DARK, AO_HI, true)

	var front_lip_d: float = 0.036
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, rim_y - rim_t * 0.5, z_front - front_lip_d * 0.5)), Vector3(sink_w, rim_t, front_lip_d), AO_DARK, AO_HI, true)

	var bowl_z0: float = z_back + ledge_d      # -0.098
	var bowl_z1: float = z_front - front_lip_d # +0.154
	var bowl_d: float = bowl_z1 - bowl_z0      # 0.252
	var bowl_cz: float = (bowl_z0 + bowl_z1) * 0.5
	var side_rim_w: float = 0.042
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(x_min + side_rim_w * 0.5, rim_y - rim_t * 0.5, bowl_cz)), Vector3(side_rim_w, rim_t, bowl_d), AO_DARK, AO_HI, true)
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(x_max - side_rim_w * 0.5, rim_y - rim_t * 0.5, bowl_cz)), Vector3(side_rim_w, rim_t, bowl_d), AO_DARK, AO_HI, true)

	var bowl_x0: float = x_min + side_rim_w
	var bowl_x1: float = x_max - side_rim_w
	var bowl_w: float = bowl_x1 - bowl_x0
	var wall_h: float = (rim_y - rim_t) - bowl_bot_y
	var wall_cy: float = bowl_bot_y + wall_h * 0.5

	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, wall_cy, bowl_z0 - wall_t * 0.5)), Vector3(bowl_w + wall_t * 2.0, wall_h, wall_t), AO_DEEP, AO_MID, true)
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, wall_cy, bowl_z1 + wall_t * 0.5)), Vector3(bowl_w + wall_t * 2.0, wall_h, wall_t), AO_DEEP, AO_MID, true)
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(bowl_x0 - wall_t * 0.5, wall_cy, bowl_cz)), Vector3(wall_t, wall_h, bowl_d), AO_DEEP, AO_MID, true)
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(bowl_x1 + wall_t * 0.5, wall_cy, bowl_cz)), Vector3(wall_t, wall_h, bowl_d), AO_DEEP, AO_MID, true)
	b.box("sink_inox", Transform3D(Basis.IDENTITY, Vector3(sink_cx, bowl_bot_y - 0.007, bowl_cz)), Vector3(bowl_w + wall_t * 2.0, 0.014, bowl_d + wall_t * 2.0), AO_DEEP, AO_MID, true)

	var drain_pos := Vector3(sink_cx, bowl_bot_y, bowl_cz)
	var strainer_prof: Array[Vector2] = [
		Vector2(0.038, 0.0),
		Vector2(0.038, 0.005),
		Vector2(0.026, 0.005),
		Vector2(0.024, 0.002),
	]
	FloraPalette.add_revolved_profile(b, "chrome_faucet", drain_pos, strainer_prof, 14, true, true, AO_DARK, AO_HI)
	FloraPalette.add_revolved_profile(b, "drain_dark", drain_pos + Vector3(0.0, 0.001, 0.0), [Vector2(0.024, 0.0), Vector2(0.024, 0.003)], 12, true, true, AO_DEEP, AO_DARK)

	# 2. Vòi nước cổ ngỗng inox gắn thành sau chậu rửa
	var sf_x: float = sink_cx + 0.115 * sx
	var sf_z: float = z_back + 0.048
	var reach_vec: Vector3 = Vector3(-0.34 * sx, 0.0, 0.94).normalized()
	_add_gooseneck_faucet(b, Vector3(sf_x, rim_y, sf_z), 1.045, reach_vec, 0.145, 0.022, 0.0095, "", sx)

	# 3. Khung ke thép chữ L đỡ gầm vành chậu thụt gọn bên trong mép vành 3.2cm
	b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(sink_cx, 0.742, z_back + 0.010)), Vector3(sink_w - 0.048, 0.034, 0.018), AO_DEEP, AO_MID, true)
	for br_side: float in [-1.0, 1.0]:
		var bx: float = sink_cx + br_side * (sink_w * 0.5 - 0.032)
		b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(bx, 0.754, -0.012)), Vector3(0.016, 0.018, 0.340), AO_DEEP, AO_MID, true)
		b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3(bx, 0.686, z_back + 0.010)), Vector3(0.016, 0.150, 0.018), AO_DEEP, AO_MID, true)
		var brace_a := Vector3(bx, 0.620, z_back + 0.016)
		var brace_b := Vector3(bx, 0.750, 0.105)
		FloraPalette.add_branch_chain(b, "galvanized_steel", [brace_a, brace_b], [0.008, 0.008], 6, AO_DEEP, AO_MID, true, true)

	# 4. Cặp ống đứng cấp & thoát nước sát tường chạm sàn y = 0.000
	var pipe_z: float = z_back + 0.040 # -0.150
	var drain_pipe_x: float = sink_cx - 0.042 * sx
	var supply_pipe_x: float = sink_cx - 0.095 * sx

	var drain_flange: Array[Vector2] = [Vector2(0.034, 0.0), Vector2(0.034, 0.014), Vector2(0.024, 0.018)]
	FloraPalette.add_revolved_profile(b, "pvc_pipe_grey", Vector3(drain_pipe_x, 0.0, pipe_z), drain_flange, 12, true, true, AO_DEEP, AO_MID)
	FloraPalette.add_branch_chain(
		b,
		"pvc_pipe_grey",
		[Vector3(drain_pipe_x, 0.0, pipe_z), Vector3(drain_pipe_x, 0.565, pipe_z)],
		[0.021, 0.021],
		10,
		AO_DARK,
		AO_HI,
		true,
		true
	)

	var sup_flange: Array[Vector2] = [Vector2(0.025, 0.0), Vector2(0.025, 0.012), Vector2(0.014, 0.016)]
	FloraPalette.add_revolved_profile(b, "galvanized_steel", Vector3(supply_pipe_x, 0.0, pipe_z), sup_flange, 10, true, true, AO_DEEP, AO_MID)
	FloraPalette.add_branch_chain(
		b,
		"galvanized_steel",
		[Vector3(supply_pipe_x, 0.0, pipe_z), Vector3(supply_pipe_x, 0.630, pipe_z)],
		[0.012, 0.012],
		8,
		AO_DARK,
		AO_HI,
		true,
		true
	)

	for cy_cl: float in [0.220, 0.480]:
		b.box("galvanized_steel", Transform3D(Basis.IDENTITY, Vector3((drain_pipe_x + supply_pipe_x) * 0.5, cy_cl, z_back + 0.024)), Vector3(0.116, 0.016, 0.046), AO_DEEP, AO_MID, true)

	var valve_pos := Vector3(supply_pipe_x, 0.545, pipe_z + 0.016)
	b.box("chrome_faucet", Transform3D(Basis.IDENTITY, valve_pos), Vector3(0.028, 0.030, 0.034), AO_DARK, AO_HI, true)
	b.box("sign_blue_paint", Transform3D(Basis.IDENTITY, valve_pos + Vector3(-0.022 * sx, 0.004, 0.014)), Vector3(0.042, 0.011, 0.014), AO_MID, AO_HI, true)

	# 5. Bộ xi-phông nhựa xám chữ P nối từ đáy chậu sang ống thoát đứng
	var cup_prof: Array[Vector2] = [
		Vector2(0.025, 0.0),
		Vector2(0.028, 0.016),
		Vector2(0.021, 0.020),
		Vector2(0.021, 0.088),
		Vector2(0.034, 0.094),
		Vector2(0.034, 0.112),
	]
	FloraPalette.add_revolved_profile(b, "body_cream", Vector3(sink_cx, bowl_bot_y - 0.118, bowl_cz), cup_prof, 12, true, true, AO_CREAM_LO, AO_CREAM_HI)

	var siphon_pts: Array[Vector3] = [
		Vector3(sink_cx, bowl_bot_y - 0.114, bowl_cz),
		Vector3(sink_cx, 0.505, bowl_cz),
		Vector3(sink_cx - 0.010 * sx, 0.462, bowl_cz - 0.032),
		Vector3(lerpf(sink_cx, drain_pipe_x, 0.55), 0.468, bowl_cz - 0.086),
		Vector3(drain_pipe_x, 0.515, pipe_z + 0.042),
		Vector3(drain_pipe_x, 0.525, pipe_z),
	]
	var siphon_rads: Array[float] = [0.020, 0.019, 0.019, 0.019, 0.019, 0.022]
	FloraPalette.add_branch_chain(b, "pvc_pipe_grey", siphon_pts, siphon_rads, 10, AO_DARK, AO_HI, true, true)
	FloraPalette.add_revolved_profile(b, "pvc_pipe_grey", Vector3(drain_pipe_x, 0.496, pipe_z), [Vector2(0.027, 0.0), Vector2(0.027, 0.056)], 10, true, true, AO_DEEP, AO_MID)

	# 6. Dây cấp nước mềm & đường ống dây nước RO trắng gắn liền mạch (0 chi tiết lơ lửng!)
	var flex_supply: Array[Vector3] = [
		Vector3(supply_pipe_x, 0.620, pipe_z),
		Vector3(lerpf(supply_pipe_x, sf_x, 0.35), 0.585, pipe_z + 0.048),
		Vector3(lerpf(supply_pipe_x, sf_x, 0.72), 0.610, sf_z + 0.042),
		Vector3(sf_x, 0.675, sf_z + 0.016),
		Vector3(sf_x, rim_y - 0.015, sf_z),
	]
	FloraPalette.add_branch_chain(b, "rubber_hose_black", flex_supply, [0.0065, 0.006, 0.006, 0.006, 0.0065], 6, AO_DEEP, AO_MID, true, true)

	var cab_side_x: float = -0.015 * sx
	var ro_tube: Array[Vector3] = [
		Vector3(cab_side_x, 0.560, -0.105),
		Vector3(lerpf(cab_side_x, supply_pipe_x, 0.28), 0.515, -0.120),
		Vector3(lerpf(cab_side_x, supply_pipe_x, 0.58), 0.495, -0.132),
		Vector3(lerpf(cab_side_x, supply_pipe_x, 0.84), 0.512, -0.140),
		Vector3(supply_pipe_x, 0.542, pipe_z + 0.010),
	]
	FloraPalette.add_branch_chain(b, "body_cream", ro_tube, [0.0055, 0.0052, 0.0052, 0.0052, 0.0055], 6, AO_CREAM_LO, AO_CREAM_HI, true, true)

	# Cuộn 2 vòng dây RO trắng buộc chặt trực tiếp vào ống thoát đứng (có dây rút đen + đầu nối vào van khóa -> 0 lơ lửng!)
	var coil_r: float = 0.056
	var coil_cx: float = drain_pipe_x + (0.020 + coil_r) * sx
	var coil_cy: float = 0.375
	var coil_cz: float = pipe_z + 0.004
	var coil_pts: Array[Vector3] = []
	var coil_rads: Array[float] = []
	# Đuôi dẫn từ van khóa xuống mép trái cuộn dây (nối liền 100%)
	coil_pts.append(Vector3(supply_pipe_x, 0.530, pipe_z + 0.006))
	coil_rads.append(0.0050)
	coil_pts.append(Vector3(drain_pipe_x + 0.016 * sx, 0.460, pipe_z + 0.008))
	coil_rads.append(0.0050)
	# 2 vòng xoắn ốc sát nhau buộc vào ống thoát đứng tại mép trong
	var a_start: float = PI if sx > 0.0 else 0.0
	var c_segs: int = 28
	for i: int in range(c_segs + 1):
		var t: float = float(i) / float(c_segs)
		var a: float = a_start + t * TAU * 1.92 * sx
		var r_cur: float = coil_r - t * 0.005
		var z_off: float = (t - 0.5) * 0.010
		coil_pts.append(Vector3(coil_cx + cos(a) * r_cur, coil_cy + sin(a) * r_cur, coil_cz + z_off))
		coil_rads.append(0.0050)
	FloraPalette.add_branch_chain(b, "body_cream", coil_pts, coil_rads, 5, AO_CREAM_LO, AO_CREAM_HI, true, true)
	# Đai dây rút đen buộc cố định cuộn dây RO vào ống thoát đứng
	b.box("rubber_hose_black", Transform3D(Basis.IDENTITY, Vector3(drain_pipe_x + 0.014 * sx, coil_cy, pipe_z + 0.004)), Vector3(0.044, 0.012, 0.044), AO_DEEP, AO_DARK, true)


func _build_lime_bucket(b: Variant, sx: float) -> void:
	# Xô nhựa tròn màu xanh lá non đặt dưới gầm bồn rửa (Ø miệng 0.26 m, cao 0.26 m, tiếp sàn y = 0.000)
	var b_pos := Vector3(0.295 * sx, 0.0, 0.032)
	var r_bot: float = 0.096
	var r_top: float = 0.130
	var h: float = 0.260
	var wall_t: float = 0.007

	var prof: Array[Vector2] = [
		Vector2(r_bot, 0.0),
		Vector2(r_bot + 0.004, 0.012),
		Vector2(lerpf(r_bot, r_top, 0.50), h * 0.50),
		Vector2(r_top - 0.003, h - 0.024),
		Vector2(r_top + 0.004, h - 0.018),
		Vector2(r_top + 0.004, h - 0.012),
		Vector2(r_top + 0.001, h - 0.009),
		Vector2(r_top + 0.005, h - 0.004),
		Vector2(r_top + 0.005, h),
		Vector2(r_top - wall_t, h),
		Vector2(r_top - wall_t, h - 0.022),
		Vector2(r_bot - wall_t, 0.012),
		Vector2(0.002, 0.012),
	]
	FloraPalette.add_revolved_profile(b, "bucket_lime", b_pos, prof, 18, true, false, AO_DARK, AO_HI)

	for side: float in [-1.0, 1.0]:
		var lug_pos := b_pos + Vector3(side * (r_top + 0.006), h - 0.024, 0.0)
		b.box("bucket_lime", Transform3D(Basis.IDENTITY, lug_pos), Vector3(0.014, 0.022, 0.022), AO_DARK, AO_HI, true)

	var handle_pts: Array[Vector3] = []
	var handle_rads: Array[float] = []
	var h_segs: int = 10
	for i: int in range(h_segs + 1):
		var t: float = float(i) / float(h_segs)
		var ang: float = lerpf(PI, 0.0, t)
		var hx: float = cos(ang) * (r_top + 0.011)
		var hz: float = sin(ang) * (r_top + 0.015)
		var hy: float = h - 0.024 - sin(ang) * 0.072
		handle_pts.append(b_pos + Vector3(hx, hy, hz))
		handle_rads.append(0.0045 if (i < 3 or i > h_segs - 3) else 0.0060)
	FloraPalette.add_branch_chain(b, "bucket_handle_dark", handle_pts, handle_rads, 6, AO_DEEP, AO_MID, true, true)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Bảng vật liệu 4-tone hoàn thiện V2: tách ấm/lạnh rõ giữa vỏ tủ kem ngà - kính đen sâu - chậu/vòi inox - xô xanh lá non (0 static var)
	mats["body_cream"] = FloraPalette._smat(11, ["#7a746b", "#9e978b", "#c2baa9", "#e2dac9"], {"rough": 0.62, "spec": 0.18, "bump": 0.02})
	mats["body_dark"] = FloraPalette._smat(11, ["#161c26", "#1e2634", "#283142", "#323c4e"], {"rough": 0.42, "spec": 0.34, "bump": 0.02})
	mats["glass_black"] = FloraPalette._smat(11, ["#070a10", "#0e1420", "#172133", "#23324a"], {"rough": 0.30, "spec": 0.38, "bump": 0.01})
	mats["top_glass_black"] = FloraPalette._smat(11, ["#030508", "#070b12", "#0c121d", "#141e2e"], {"rough": 0.48, "spec": 0.16, "bump": 0.01})
	mats["bucket_lime"] = FloraPalette._smat(11, ["#18421b", "#276625", "#3b8c32", "#59b043"], {"rough": 0.52, "spec": 0.28, "bump": 0.02})
	mats["bucket_handle_dark"] = FloraPalette._smat(11, ["#241b15", "#3d2f24", "#594536", "#785f4b"], {"rough": 0.66, "spec": 0.24, "bump": 0.03})
	mats["sink_inox"] = FloraPalette._smat(11, ["#3c444f", "#586270", "#798595", "#9eaab9"], {"rough": 0.36, "spec": 0.52, "bump": 0.02})
	mats["chrome_faucet"] = FloraPalette._smat(11, ["#323944", "#505b6a", "#758294", "#a0adbe"], {"rough": 0.28, "spec": 0.62, "bump": 0.01})
	mats["back_steel"] = FloraPalette._smat(11, ["#434a54", "#5d6673", "#7a8492", "#97a1b0"], {"rough": 0.56, "spec": 0.26, "bump": 0.03})
	mats["galvanized_steel"] = FloraPalette._smat(11, ["#3c434f", "#565f6d", "#747f8e", "#95a0af"], {"rough": 0.48, "spec": 0.36, "bump": 0.03})
	mats["pvc_pipe_grey"] = FloraPalette._smat(11, ["#3e4652", "#586270", "#768291", "#96a2b1"], {"rough": 0.54, "spec": 0.28, "bump": 0.02})
	mats["drain_dark"] = FloraPalette._smat(11, ["#12161e", "#1e2430", "#2f3847", "#455063"], {"rough": 0.72, "spec": 0.22, "bump": 0.04})

	mats["front_glass_plate"] = FloraPalette.make_sign_plate_material(_make_front_glass_image(), false)
	mats["side_warning_sticker"] = FloraPalette.make_sign_plate_material(_make_side_sticker_image(), false)
	if show_out_of_order_note:
		mats["out_of_order_plate"] = FloraPalette.make_sign_plate_material(_make_out_of_order_image(), false)

	b.mats = mats

	var sx: float = -1.0 if mirror_layout else 1.0
	_build_purifier_cabinet(b, sx)
	if show_sink_unit:
		_build_sink_and_plumbing(b, sx)
		if show_bucket:
			_build_lime_bucket(b, sx)

	root.add_child(b.commit("MayLocNuocHanhLangMesh", true))
