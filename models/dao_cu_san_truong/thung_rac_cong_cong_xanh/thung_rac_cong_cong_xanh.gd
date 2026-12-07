@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Thùng Rác Nhựa Công Cộng HDPE 240L Màu Xanh Lá Đậm Có Nắp Đậy, Tay Cầm Sau & 2 Bánh Xe Đen.
## Tĩnh 100% (0 hoạt ảnh, 0 _process, 0 wind sway). Tương thích 100% gl_compatibility / WebGL2.
## Tham chiếu thực địa: 3a76705be9_s005_t007s_f00336.jpg, IMG_5398.jpg & SPEC_ITEMS.json (~0.58 x 0.72 x 1.04 m).
## Origin (0, 0, 0) tại tâm mặt phẳng tiếp đất của đế thùng & 2 bánh xe sau (min_y = 0.0), mặt trước in logo hướng +Z.

const BASE_HEIGHT := 1.04

const AO_DEEP := Color(0.52, 0.56, 0.63)
const AO_DARK := Color(0.66, 0.70, 0.75)
const AO_MID := Color(0.76, 0.79, 0.82)
const AO_HI := Color(0.83, 0.85, 0.87)
const AO_UNDER := Color(0.56, 0.60, 0.67)

@export_range(0.75, 1.35, 0.01) var bin_height: float = 1.04:
	set(v):
		bin_height = clampf(v, 0.75, 1.35)
		_queue()

@export_range(0.0, 105.0, 1.0) var lid_open_deg: float = 0.0:
	set(v):
		lid_open_deg = clampf(v, 0.0, 105.0)
		_queue()

@export var show_decal: bool = true:
	set(v):
		show_decal = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var s: float = bin_height / BASE_HEIGHT
	var r := Rect2(-0.290 * s, -0.358 * s, 0.580 * s, 0.716 * s)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in 4:
		var c: Vector2 = r.position + r.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _create_materials() -> Dictionary:
	var decal_tex: ImageTexture = _make_front_decal_texture()
	var decal_mat := StandardMaterial3D.new()
	decal_mat.albedo_texture = decal_tex
	decal_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	decal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	decal_mat.alpha_scissor_threshold = 0.5
	decal_mat.cull_mode = BaseMaterial3D.CULL_BACK
	decal_mat.roughness = 0.64
	decal_mat.metallic_specular = 0.14

	var mats: Dictionary = {
		"hdpe_green": Kit._smat(11, ["#0d291b", "#16452b", "#21673b", "#328a4f"], {"texel": 32.0, "rough": 0.66, "spec": 0.16, "bump": 0.04}),
		"hdpe_dark": Kit._smat(11, ["#071a11", "#0e2c1d", "#164028", "#205936"], {"texel": 32.0, "rough": 0.74, "spec": 0.12, "bump": 0.03}),
		"wheel_black": Kit._smat(10, ["#14161c", "#22252e", "#343844", "#4b505e"], {"texel": 32.0, "rough": 0.84, "spec": 0.10, "bump": 0.06}),
		"wheel_hub": Kit._smat(11, ["#1b1e26", "#2b2f3a", "#404654", "#586070"], {"texel": 32.0, "rough": 0.64, "spec": 0.18, "bump": 0.02}),
		"steel_axle": Kit._smat(11, ["#323842", "#4b5360", "#68717e", "#88919e"], {"texel": 32.0, "rough": 0.48, "spec": 0.36, "bump": 0.01}),
		"decal_white": decal_mat,
	}
	return mats


## Tạo tem/in lụa trắng pixel-art sắc nét mặt trước (+Z): biểu tượng người bỏ rác + "HÃY BỎ RÁC / VÀO THÙNG".
func _make_front_decal_texture() -> ImageTexture:
	var w: int = 72
	var h: int = 86
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_sh := Color.html("#85918d")
	var c_mid := Color.html("#adb8b4")
	var c_hi := Color.html("#cfd8d4")
	var c_top := Color.html("#e8edea")

	# 1. Khung viền bo góc mềm (bán kính 3px, nét 2px) bao quanh tem in lụa
	for y: int in range(h):
		for x: int in range(w):
			var dx_c: int = 0
			var dy_c: int = 0
			if x < 3:
				dx_c = 3 - x
			elif x > w - 4:
				dx_c = x - (w - 4)
			if y < 3:
				dy_c = 3 - y
			elif y > h - 4:
				dy_c = y - (h - 4)
			if dx_c > 0 and dy_c > 0:
				var dist2: int = dx_c * dx_c + dy_c * dy_c
				if dist2 > 10:
					continue
				if dist2 >= 4:
					img.set_pixel(x, y, c_top if y < 6 else (c_mid if y > h - 6 else c_hi))
				continue

			var on_border: bool = (
				x == 0 or x == 1 or x == w - 1 or x == w - 2
				or y == 0 or y == 1 or y == h - 1 or y == h - 2
			)
			if on_border:
				var bc: Color = c_top if y < 6 else (c_mid if y > h - 6 else c_hi)
				img.set_pixel(x, y, bc)

	# Đường kẻ mảnh chia vùng biểu tượng và vùng chữ
	for x: int in range(6, w - 6):
		img.set_pixel(x, 56, c_mid)
		img.set_pixel(x, 57, c_hi)

	# 2. Biểu tượng "Người bỏ rác vào thùng" (Tidy Man) màu trắng đậm rõ nét
	_paint_disc(img, 24.0, 14.0, 4.4, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(23.0, 20.0), Vector2(21.5, 34.0), 3.4, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(20.5, 34.0), Vector2(15.5, 50.5), 2.3, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(23.5, 34.0), Vector2(27.5, 50.5), 2.3, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(24.0, 22.0), Vector2(36.0, 23.0), 2.1, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(36.0, 23.0), Vector2(43.0, 26.0), 1.9, c_hi, c_top, c_mid)
	_paint_thick_seg(img, Vector2(20.0, 22.5), Vector2(14.5, 33.0), 1.8, c_hi, c_top, c_mid)

	# Mẩu rác rơi vào thùng
	_paint_disc(img, 45.5, 29.5, 1.8, c_top, c_top, c_mid)
	_paint_disc(img, 48.0, 32.8, 1.5, c_hi, c_top, c_mid)

	# Thùng rác nhỏ trong biểu tượng
	for py: int in range(36, 52):
		var t: float = float(py - 36) / 15.0
		var x0: int = int(round(lerpf(41.0, 43.0, t)))
		var x1: int = int(round(lerpf(56.0, 54.0, t)))
		for px: int in range(x0, x1 + 1):
			var is_slot: bool = (py >= 39 and py <= 49) and (px == 46 or px == 51)
			if is_slot:
				continue
			var col: Color = c_top if py <= 37 else (c_sh if py >= 50 else c_hi)
			img.set_pixel(px, py, col)
	for px: int in range(39, 58):
		img.set_pixel(px, 35, c_top)
		img.set_pixel(px, 36, c_hi)

	# 3. Hai dòng chữ pixel-art sắc nét: "HÃY BỎ RÁC" & "VÀO THÙNG"
	var glyphs: Dictionary = {
		"H": ["1001", "1001", "1111", "1001", "1001", "1001"],
		"A": ["0110", "1001", "1001", "1111", "1001", "1001"],
		"Y": ["1001", "1001", "0110", "0110", "0110", "0110"],
		"B": ["1110", "1001", "1110", "1001", "1001", "1110"],
		"O": ["0110", "1001", "1001", "1001", "1001", "0110"],
		"R": ["1110", "1001", "1110", "1010", "1001", "1001"],
		"C": ["0111", "1000", "1000", "1000", "1000", "0111"],
		"V": ["1001", "1001", "1001", "1001", "0110", "0110"],
		"T": ["1111", "0110", "0110", "0110", "0110", "0110"],
		"U": ["1001", "1001", "1001", "1001", "1001", "0110"],
		"N": ["1001", "1101", "1111", "1011", "1001", "1001"],
		"G": ["0111", "1000", "1011", "1001", "1001", "0111"],
		" ": ["00", "00", "00", "00", "00", "00"],
	}

	# Dòng 1: "HAY BO RAC" + dấu ngã (~) trên A, dấu hỏi (?) rõ nét trên O, dấu sắc (/) trên A
	var line1: String = "HAY BO RAC"
	var x_l1: int = 13
	var y_l1: int = 63
	_draw_pixel_text(img, glyphs, line1, x_l1, y_l1, c_top, c_hi, c_mid)
	# Dấu ~ trên A (x = 18..21)
	img.set_pixel(18, 61, c_top)
	img.set_pixel(19, 60, c_top)
	img.set_pixel(20, 61, c_top)
	img.set_pixel(21, 60, c_top)
	# Dấu hỏi cong rõ trên O (x = 36..39)
	img.set_pixel(36, 59, c_top)
	img.set_pixel(37, 59, c_top)
	img.set_pixel(38, 60, c_top)
	img.set_pixel(37, 61, c_hi)
	# Dấu sắc trên A (x = 49..52)
	img.set_pixel(51, 59, c_top)
	img.set_pixel(50, 60, c_top)
	img.set_pixel(49, 61, c_hi)

	# Dòng 2: "VAO THUNG" + dấu huyền (\) trên A và U
	var line2: String = "VAO THUNG"
	var x_l2: int = 15
	var y_l2: int = 75
	_draw_pixel_text(img, glyphs, line2, x_l2, y_l2, c_top, c_hi, c_mid)
	# Dấu huyền trên A (x = 20..23)
	img.set_pixel(20, 71, c_top)
	img.set_pixel(21, 72, c_top)
	img.set_pixel(22, 73, c_hi)
	# Dấu huyền trên U (x = 43..46)
	img.set_pixel(43, 71, c_top)
	img.set_pixel(44, 72, c_top)
	img.set_pixel(45, 73, c_hi)

	return ImageTexture.create_from_image(img)


func _paint_disc(img: Image, cx: float, cy: float, r: float, c_fill: Color, c_top: Color, c_bot: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: float = r * r
	for py: int in range(maxi(2, int(floor(cy - r - 1.0))), mini(h - 2, int(ceil(cy + r + 1.0)))):
		for px: int in range(maxi(2, int(floor(cx - r - 1.0))), mini(w - 2, int(ceil(cx + r + 1.0)))):
			var dx: float = float(px) - cx
			var dy: float = float(py) - cy
			if dx * dx + dy * dy <= r2:
				var col: Color = c_top if dy < -r * 0.35 else (c_bot if dy > r * 0.45 else c_fill)
				img.set_pixel(px, py, col)


func _paint_thick_seg(img: Image, a: Vector2, b: Vector2, rad: float, c_fill: Color, c_top: Color, c_bot: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ab: Vector2 = b - a
	var ab_len2: float = maxf(0.0001, ab.length_squared())
	var min_x: int = maxi(2, int(floor(minf(a.x, b.x) - rad - 1.0)))
	var max_x: int = mini(w - 2, int(ceil(maxf(a.x, b.x) + rad + 1.0)))
	var min_y: int = maxi(2, int(floor(minf(a.y, b.y) - rad - 1.0)))
	var max_y: int = mini(h - 2, int(ceil(maxf(a.y, b.y) + rad + 1.0)))
	var r2: float = rad * rad
	for py: int in range(min_y, max_y):
		for px: int in range(min_x, max_x):
			var p := Vector2(float(px), float(py))
			var t: float = clampf((p - a).dot(ab) / ab_len2, 0.0, 1.0)
			var proj: Vector2 = a + ab * t
			var d: Vector2 = p - proj
			if d.length_squared() <= r2:
				var col: Color = c_top if d.y < -rad * 0.35 else (c_bot if d.y > rad * 0.45 else c_fill)
				img.set_pixel(px, py, col)


func _draw_pixel_text(img: Image, glyphs: Dictionary, text: String, ox: int, oy: int, c_top: Color, c_hi: Color, c_mid: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var cx: int = ox
	for i: int in range(text.length()):
		var ch: String = text[i]
		if not glyphs.has(ch):
			cx += 3
			continue
		var rows: Array = glyphs[ch]
		var gw: int = String(rows[0]).length()
		for ry: int in range(rows.size()):
			var row_s: String = String(rows[ry])
			for rx: int in range(gw):
				if row_s[rx] == "1":
					var px: int = cx + rx
					var py: int = oy + ry
					if px >= 2 and px < w - 2 and py >= 2 and py < h - 2:
						var col: Color = c_top if ry == 0 else (c_mid if ry == rows.size() - 1 else c_hi)
						img.set_pixel(px, py, col)
		cx += gw + 1


## Sinh vòng điểm hình chữ nhật bo 4 góc bất đối xứng theo Z (z_min .. z_max) ở cao độ y.
func _rounded_rect_ring_asym(hx: float, z_min: float, z_max: float, r: float, y: float, corner_segs: int = 4) -> Array[Vector3]:
	var hz_half: float = (z_max - z_min) * 0.5
	var cr: float = clampf(r, 0.002, minf(hx, hz_half) - 0.004)
	var pts: Array[Vector3] = []

	var c_fr := Vector2(hx - cr, z_max - cr)
	for i: int in range(corner_segs + 1):
		var ang: float = (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_fr.x + cos(ang) * cr, y, c_fr.y + sin(ang) * cr))

	var c_fl := Vector2(-hx + cr, z_max - cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI * 0.5 + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_fl.x + cos(ang) * cr, y, c_fl.y + sin(ang) * cr))

	var c_bl := Vector2(-hx + cr, z_min + cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_bl.x + cos(ang) * cr, y, c_bl.y + sin(ang) * cr))

	var c_br := Vector2(hx - cr, z_min + cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI * 1.5 + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_br.x + cos(ang) * cr, y, c_br.y + sin(ang) * cr))

	return pts


func _xf_ring(ring: Array[Vector3], xf: Transform3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(ring.size())
	for i: int in range(ring.size()):
		out[i] = xf * ring[i]
	return out


func _loft_rings(
	b: Builder,
	key: String,
	ring_a: Array[Vector3],
	ring_b: Array[Vector3],
	lo: Color,
	hi: Color,
	outward: bool = true,
	y_dir: float = 0.0,
	center_ref: Vector3 = Vector3.ZERO,
	xf: Transform3D = Transform3D.IDENTITY,
	shade_downward_faces: bool = false
) -> void:
	var n: int = ring_a.size()
	if n == 0 or n != ring_b.size():
		return
	for i: int in range(n):
		var j: int = (i + 1) % n
		var a0: Vector3 = ring_a[i]
		var a1: Vector3 = ring_a[j]
		var b0: Vector3 = ring_b[i]
		var b1: Vector3 = ring_b[j]
		var e_h: Vector3 = a1 - a0
		var e_v: Vector3 = b0 - a0
		if e_h.length_squared() < 1e-10 and (b1 - b0).length_squared() < 1e-10:
			continue
		var ref_h: Vector3 = e_h if e_h.length_squared() >= 1e-10 else (b1 - b0)
		var ref_v: Vector3 = e_v if e_v.length_squared() >= 1e-10 else (b1 - a1)
		var fn: Vector3 = ref_h.cross(ref_v)
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		if absf(y_dir) > 0.5:
			if fn.y * y_dir < 0.0:
				fn = -fn
		else:
			var mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25 - center_ref
			var rad := Vector3(mid.x, 0.0, mid.z)
			if rad.length_squared() > 1e-8:
				var dot_out: float = fn.dot(rad)
				if (outward and dot_out < 0.0) or (not outward and dot_out > 0.0):
					fn = -fn
		var fn_w: Vector3 = (xf.basis * fn).normalized()
		var c_lo: Color = lo
		var c_hi: Color = hi
		if shade_downward_faces and fn.y < -0.25:
			c_lo = AO_UNDER
			c_hi = AO_DARK
		b.quad(key, xf * a0, xf * a1, xf * b1, xf * b0, fn_w, c_lo, c_hi)


func _cap_ring_fan(
	b: Builder,
	key: String,
	ring: Array[Vector3],
	center_pt: Vector3,
	normal_dir: Vector3,
	edge_col: Color,
	center_col: Color
) -> void:
	var n: int = ring.size()
	var n_norm: Vector3 = normal_dir.normalized()
	for i: int in range(n):
		var j: int = (i + 1) % n
		if ring[i].distance_squared_to(ring[j]) < 1e-10:
			continue
		b.tri(key, [ring[i], ring[j], center_pt], [n_norm, n_norm, n_norm], Builder.NO_UV, [edge_col, edge_col, center_col])


func _add_x_cylinder(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	y_c: float,
	z_c: float,
	r0: float,
	r1: float,
	sides: int,
	lo: Color,
	hi: Color,
	cap_left: bool = true,
	cap_right: bool = true,
	xf: Transform3D = Transform3D.IDENTITY
) -> void:
	var ring0: Array[Vector3] = []
	var ring1: Array[Vector3] = []
	for i: int in range(sides):
		var ang: float = TAU * float(i) / float(sides)
		var cy: float = sin(ang)
		var cz: float = cos(ang)
		ring0.append(Vector3(x0, y_c + cy * r0, z_c + cz * r0))
		ring1.append(Vector3(x1, y_c + cy * r1, z_c + cz * r1))

	for i: int in range(sides):
		var j: int = (i + 1) % sides
		var am: float = TAU * (float(i) + 0.5) / float(sides)
		var n_local := Vector3(0.0, sin(am), cos(am)).normalized()
		var n_w: Vector3 = (xf.basis * n_local).normalized()
		var v_col: Color = lo.lerp(hi, clampf((sin(am) + 1.0) * 0.5, 0.0, 1.0))
		b.quad(key, xf * ring0[i], xf * ring0[j], xf * ring1[j], xf * ring1[i], n_w, v_col, v_col)

	if cap_left:
		var nl: Vector3 = (xf.basis * Vector3.LEFT).normalized()
		_cap_ring_fan(b, key, _xf_ring(ring0, xf), xf * Vector3(x0, y_c, z_c), nl, lo, hi)
	if cap_right:
		var nr: Vector3 = (xf.basis * Vector3.RIGHT).normalized()
		_cap_ring_fan(b, key, _xf_ring(ring1, xf), xf * Vector3(x1, y_c, z_c), nr, lo, hi)


func _add_gusset_rib_front(
	b: Builder,
	key: String,
	cx: float,
	half_w: float,
	y_bot: float,
	y_top: float,
	z_wall_bot: float,
	z_wall_top: float,
	z_lip_top: float
) -> void:
	var z_lip_bot: float = z_wall_bot + (z_lip_top - z_wall_top) * 0.28
	var xl: float = cx - half_w
	var xr: float = cx + half_w

	var bl_w := Vector3(xl, y_bot, z_wall_bot - 0.004)
	var br_w := Vector3(xr, y_bot, z_wall_bot - 0.004)
	var tl_w := Vector3(xl, y_top, z_wall_top - 0.004)
	var tr_w := Vector3(xr, y_top, z_wall_top - 0.004)

	var bl_f := Vector3(xl, y_bot, z_lip_bot)
	var br_f := Vector3(xr, y_bot, z_lip_bot)
	var tl_f := Vector3(xl, y_top, z_lip_top)
	var tr_f := Vector3(xr, y_top, z_lip_top)

	var slope: Vector3 = (tl_f - bl_f).normalized()
	var nf: Vector3 = Vector3.RIGHT.cross(slope).normalized()
	if nf.z < 0.0:
		nf = -nf
	b.quad(key, bl_f, br_f, tr_f, tl_f, nf, AO_UNDER, AO_MID)
	b.quad(key, bl_w, br_w, br_f, bl_f, Vector3.DOWN, AO_UNDER, AO_UNDER)
	b.quad(key, bl_w, bl_f, tl_f, tl_w, Vector3.LEFT, AO_DARK, AO_MID)
	b.quad(key, br_f, br_w, tr_w, tr_f, Vector3.RIGHT, AO_DARK, AO_MID)
	b.quad(key, tl_w, tr_w, tr_f, tl_f, Vector3.UP, AO_MID, AO_MID)


func _add_gusset_rib_side(
	b: Builder,
	key: String,
	sx: float,
	cz: float,
	half_d: float,
	y_bot: float,
	y_top: float,
	x_wall_bot: float,
	x_wall_top: float,
	x_lip_top: float
) -> void:
	var x_lip_bot: float = x_wall_bot + (x_lip_top - x_wall_top) * 0.25
	var z0: float = cz - half_d
	var z1: float = cz + half_d

	var b0_w := Vector3(sx * (x_wall_bot - 0.004), y_bot, z0)
	var b1_w := Vector3(sx * (x_wall_bot - 0.004), y_bot, z1)
	var t0_w := Vector3(sx * (x_wall_top - 0.004), y_top, z0)
	var t1_w := Vector3(sx * (x_wall_top - 0.004), y_top, z1)

	var b0_o := Vector3(sx * x_lip_bot, y_bot, z0)
	var b1_o := Vector3(sx * x_lip_bot, y_bot, z1)
	var t0_o := Vector3(sx * x_lip_top, y_top, z0)
	var t1_o := Vector3(sx * x_lip_top, y_top, z1)

	var n_out := Vector3(sx, -0.25, 0.0).normalized()
	b.quad(key, b0_o, b1_o, t1_o, t0_o, n_out, AO_UNDER, AO_MID)
	b.quad(key, b0_w, b1_w, b1_o, b0_o, Vector3.DOWN, AO_UNDER, AO_UNDER)
	b.quad(key, b0_w, b0_o, t0_o, t0_w, Vector3.FORWARD, AO_DARK, AO_MID)
	b.quad(key, b1_o, b1_w, t1_w, t1_o, Vector3.BACK, AO_DARK, AO_MID)
	b.quad(key, t0_w, t1_w, t1_o, t0_o, Vector3.UP, AO_MID, AO_MID)


func _build(root: Node3D) -> void:
	var s: float = bin_height / BASE_HEIGHT
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	_build_body_and_base(b, s)
	_build_rim_and_ribs(b, s)
	_build_axle_and_wheels(b, s)
	_build_rear_handle_and_hinge(b, s)
	_build_lid(b, s)
	if show_decal:
		_build_front_decal(b, s)

	var mi: MeshInstance3D = b.commit("ThungRacCongCongXanhMesh", true)
	root.add_child(mi)


func _build_body_and_base(b: Builder, s: float) -> void:
	# 1. Thân thùng HDPE hình chóp cụt vuông bo 4 góc mềm, hốc khuyết bánh xe phía sau (-Z) ở y = 0.016..0.210
	var y_b0: float = 0.016 * s
	var y_w1: float = 0.145 * s
	var y_w2: float = 0.210 * s
	var y_mid: float = 0.550 * s
	var y_top: float = 0.895 * s

	var r_b0: Array[Vector3] = _rounded_rect_ring_asym(0.212 * s, -0.105 * s, 0.2200 * s, 0.036 * s, y_b0, 4)
	var r_w1: Array[Vector3] = _rounded_rect_ring_asym(0.220 * s, -0.112 * s, 0.2300 * s, 0.038 * s, y_w1, 4)
	var r_w2: Array[Vector3] = _rounded_rect_ring_asym(0.224 * s, -0.224 * s, 0.2350 * s, 0.040 * s, y_w2, 4)
	var r_mid: Array[Vector3] = _rounded_rect_ring_asym(0.242 * s, -0.238 * s, 0.2613 * s, 0.042 * s, y_mid, 4)
	var r_top: Array[Vector3] = _rounded_rect_ring_asym(0.260 * s, -0.252 * s, 0.2880 * s, 0.044 * s, y_top, 4)

	var c_bot := Vector3(0.0, 0.0, 0.055 * s)
	var c_mid := Vector3(0.0, 0.0, 0.018 * s)

	# Đáy thùng kín hoàn toàn nhìn từ góc thấp (bottom = true)
	_cap_ring_fan(b, "hdpe_green", r_b0, Vector3(0.0, y_b0, 0.055 * s), Vector3.DOWN, AO_UNDER, AO_DEEP)

	# Chuyển sắc AO mượt liền mạch trên mặt trước/hông (chỉ tối gầm hốc bánh xe phía sau)
	var col_b0: Color = AO_DARK
	var col_w1: Color = AO_DARK.lerp(AO_MID, 0.22)
	var col_w2: Color = AO_DARK.lerp(AO_MID, 0.34)
	var col_mid: Color = AO_MID.lerp(AO_HI, 0.45)
	var col_top: Color = AO_HI

	_loft_rings(b, "hdpe_green", r_b0, r_w1, col_b0, col_w1, true, 0.0, c_bot)
	_loft_rings(b, "hdpe_green", r_w1, r_w2, col_w1, col_w2, true, 0.0, c_mid, Transform3D.IDENTITY, true)
	_loft_rings(b, "hdpe_green", r_w2, r_mid, col_w2, col_mid, true, 0.0, c_mid)
	_loft_rings(b, "hdpe_green", r_mid, r_top, col_mid, col_top, true, 0.0, c_mid)

	# 2. Hai thanh đế trượt tiếp đất (wear pads) phía dưới đáy trước chạm đúng y = 0.000 (bottom = true)
	for sx: float in [-1.0, 1.0]:
		b.box(
			"hdpe_dark",
			Transform3D(Basis(), Vector3(sx * 0.135 * s, 0.008 * s, 0.062 * s)),
			Vector3(0.064 * s, 0.016 * s, 0.265 * s),
			AO_DEEP,
			AO_DARK,
			true
		)
	# Thanh giằng đáy trước chạm đất y = 0.000 kết nối 2 thanh trượt
	b.box(
		"hdpe_dark",
		Transform3D(Basis(), Vector3(0.0, 0.008 * s, 0.172 * s)),
		Vector3(0.320 * s, 0.016 * s, 0.048 * s),
		AO_DEEP,
		AO_DARK,
		true
	)

	# 3. Các gân dập nổi dọc thân 2 bên hông (±X) tăng cứng chuẩn thùng 240L HDPE
	for sx: float in [-1.0, 1.0]:
		for rz: float in [-0.075, 0.115]:
			var xb: float = sx * 0.228 * s
			var xt: float = sx * 0.256 * s
			var yb: float = 0.255 * s
			var yt: float = 0.855 * s
			var cx: float = (xb + xt) * 0.5
			var tilt_z: float = -sx * atan2(absf(xt - xb), yt - yb)
			var rib_len: float = Vector2(xt - xb, yt - yb).length()
			var xf_r := Transform3D(Basis(Vector3.BACK, tilt_z), Vector3(cx + sx * 0.004 * s, (yb + yt) * 0.5, rz * s))
			b.box("hdpe_green", xf_r, Vector3(0.012 * s, rib_len, 0.026 * s), AO_DARK, AO_HI, true)

	# 4. Hai gân tăng cứng dọc mặt lưng (-Z) thẳng hàng với ngàm bản lề & gối trục + bậc đạp nghiêng thùng
	var zb_rear: float = -0.226 * s
	var zt_rear: float = -0.250 * s
	var yb_rear: float = 0.240 * s
	var yt_rear: float = 0.875 * s
	var rear_tilt_x: float = atan2(zt_rear - zb_rear, yt_rear - yb_rear)
	var rear_rib_len: float = Vector2(zt_rear - zb_rear, yt_rear - yb_rear).length()
	var rear_cz: float = (zb_rear + zt_rear) * 0.5 - 0.005 * s
	var rear_cy: float = (yb_rear + yt_rear) * 0.5
	for sx: float in [-1.0, 1.0]:
		var xf_rr := Transform3D(Basis(Vector3.RIGHT, rear_tilt_x), Vector3(sx * 0.130 * s, rear_cy, rear_cz))
		b.box("hdpe_green", xf_rr, Vector3(0.028 * s, rear_rib_len, 0.014 * s), AO_DARK, AO_HI, true)

	# Bậc gờ đạp chân nghiêng thùng ngang lưng dưới trên trục bánh xe (bottom = true)
	b.box(
		"hdpe_green",
		Transform3D(Basis(), Vector3(0.0, 0.222 * s, -0.236 * s)),
		Vector3(0.285 * s, 0.026 * s, 0.032 * s),
		AO_UNDER,
		AO_MID,
		true
	)
	# Hai gân vát bo vòm hốc bánh xe ôm gọn phẳng theo hông thùng (không nhô cạnh vuông)
	for sx: float in [-1.0, 1.0]:
		var arch_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-18.0)), Vector3(sx * 0.200 * s, 0.214 * s, -0.210 * s))
		b.box(
			"hdpe_green",
			arch_xf,
			Vector3(0.036 * s, 0.020 * s, 0.068 * s),
			AO_UNDER,
			AO_MID,
			true
		)


func _build_rim_and_ribs(b: Builder, s: float) -> void:
	# Vành miệng thùng dày có môi kẹp xe ép rác nhô về trước (+Z) và gầm kín (bottom = true)
	var y_rim0: float = 0.895 * s
	var y_rim_step: float = 0.948 * s
	var y_rim1: float = 0.960 * s
	var y_in_bot: float = 0.220 * s

	var r_body_top: Array[Vector3] = _rounded_rect_ring_asym(0.260 * s, -0.252 * s, 0.2880 * s, 0.044 * s, y_rim0, 4)
	var r_rim_bot: Array[Vector3] = _rounded_rect_ring_asym(0.286 * s, -0.276 * s, 0.3400 * s, 0.034 * s, y_rim0, 4)
	var r_rim_mid: Array[Vector3] = _rounded_rect_ring_asym(0.286 * s, -0.276 * s, 0.3400 * s, 0.034 * s, y_rim_step, 4)
	var r_rim_top: Array[Vector3] = _rounded_rect_ring_asym(0.282 * s, -0.272 * s, 0.3350 * s, 0.032 * s, y_rim1, 4)
	var r_rim_in: Array[Vector3] = _rounded_rect_ring_asym(0.244 * s, -0.236 * s, 0.2740 * s, 0.036 * s, y_rim1, 4)
	var r_in_bot: Array[Vector3] = _rounded_rect_ring_asym(0.205 * s, -0.200 * s, 0.2150 * s, 0.032 * s, y_in_bot, 4)

	var c_rim := Vector3(0.0, 0.0, 0.030 * s)

	_loft_rings(b, "hdpe_green", r_body_top, r_rim_bot, AO_UNDER, AO_DARK, true, -1.0, c_rim)
	_loft_rings(b, "hdpe_green", r_rim_bot, r_rim_mid, AO_DARK, AO_HI, true, 0.0, c_rim)
	_loft_rings(b, "hdpe_green", r_rim_mid, r_rim_top, AO_MID, AO_HI, true, 0.0, c_rim)
	_loft_rings(b, "hdpe_green", r_rim_top, r_rim_in, AO_HI, AO_MID, true, 1.0, c_rim)
	_loft_rings(b, "hdpe_dark", r_in_bot, r_rim_in, AO_DEEP, AO_DARK, false, 0.0, c_rim)
	_cap_ring_fan(b, "hdpe_dark", r_in_bot, Vector3(0.0, y_in_bot, 0.008 * s), Vector3.UP, AO_DEEP, AO_DEEP)

	# 4 gân gia cường hình thang nổi rõ dưới gầm môi miệng mặt trước (+Z) như thực tế s005
	var y_rib_b: float = 0.805 * s
	var y_rib_t: float = y_rim0 + 0.002 * s
	var t_rib_b: float = (y_rib_b - 0.550 * s) / (0.895 * s - 0.550 * s)
	var z_w_b: float = lerpf(0.2613 * s, 0.2880 * s, t_rib_b)
	var z_w_t: float = 0.2880 * s
	var z_l_t: float = 0.3340 * s
	for rx_f: float in [-0.195, -0.065, 0.065, 0.195]:
		_add_gusset_rib_front(b, "hdpe_green", rx_f * s, 0.011 * s, y_rib_b, y_rib_t, z_w_b, z_w_t, z_l_t)

	# 3 gân gia cường mỗi bên hông (±X) dưới gầm vành miệng
	var y_srib_b: float = 0.830 * s
	var t_srib_b: float = (y_srib_b - 0.550 * s) / (0.895 * s - 0.550 * s)
	var x_w_b: float = lerpf(0.242 * s, 0.260 * s, t_srib_b)
	var x_w_t: float = 0.260 * s
	var x_l_t: float = 0.281 * s
	for sx: float in [-1.0, 1.0]:
		for rz_s: float in [-0.130, 0.025, 0.180]:
			_add_gusset_rib_side(b, "hdpe_green", sx, rz_s * s, 0.010 * s, y_srib_b, y_rib_t, x_w_b, x_w_t, x_l_t)

	# 2 gân đỡ góc sau (-Z) dưới tay đòn đẩy
	for sx: float in [-1.0, 1.0]:
		b.box(
			"hdpe_green",
			Transform3D(Basis(), Vector3(sx * 0.228 * s, 0.862 * s, -0.262 * s)),
			Vector3(0.026 * s, 0.072 * s, 0.028 * s),
			AO_UNDER,
			AO_MID,
			true
		)


func _build_axle_and_wheels(b: Builder, s: float) -> void:
	# Trục thép ngang phía sau (-Z) tại y = 0.100 * s, z = -0.222 * s & 2 bánh xe cao su đen Ø 0.20 m (chạm đất y = 0.000)
	var y_ax: float = 0.100 * s
	var z_ax: float = -0.222 * s
	var r_wheel: float = 0.100 * s

	# 2 gối đỡ trục nhựa HDPE dày dặn ôm sát mặt trong bánh xe (bottom = true)
	for sx: float in [-1.0, 1.0]:
		b.box(
			"hdpe_green",
			Transform3D(Basis(), Vector3(sx * 0.172 * s, 0.150 * s, z_ax + 0.020 * s)),
			Vector3(0.056 * s, 0.112 * s, 0.092 * s),
			AO_UNDER,
			AO_MID,
			true
		)
		# Vòng ốp ổ trục bọc quanh trục thép sát gối đỡ
		_add_x_cylinder(b, "hdpe_dark", sx * 0.172 * s - 0.030 * s, sx * 0.172 * s + 0.030 * s, y_ax, z_ax, 0.023 * s, 0.023 * s, 10, AO_DEEP, AO_DARK, true, true)

	# Thanh trục thép mạ kẽm chạy xuyên ngang 2 bánh xe
	_add_x_cylinder(b, "steel_axle", -0.268 * s, 0.268 * s, y_ax, z_ax, 0.011 * s, 0.011 * s, 12, AO_DARK, AO_MID, true, true)

	# 2 bánh xe cao su đặc màu đen ốp gọn sát hông sau (x = ±0.216..±0.264, r = 0.100 m -> đáy chạm y = 0.000)
	for sx: float in [-1.0, 1.0]:
		var x_in: float = sx * 0.216 * s
		var x_out: float = sx * 0.264 * s
		var x_lo: float = minf(x_in, x_out)
		var x_hi: float = maxf(x_in, x_out)
		var ch: float = 0.007 * s

		# Vai lốp vát bo 2 mép + mặt gai lốp ngoài (max radius = r_wheel = 0.100 * s)
		_add_x_cylinder(b, "wheel_black", x_lo, x_lo + ch, y_ax, z_ax, r_wheel * 0.91, r_wheel, 16, AO_DARK, AO_MID, true, false)
		_add_x_cylinder(b, "wheel_black", x_lo + ch, x_hi - ch, y_ax, z_ax, r_wheel, r_wheel, 16, AO_DARK, AO_HI, false, false)
		_add_x_cylinder(b, "wheel_black", x_hi - ch, x_hi, y_ax, z_ax, r_wheel, r_wheel * 0.91, 16, AO_DARK, AO_MID, false, true)

		# Mâm vành bánh nhựa xám đen nổi nhẹ mặt ngoài
		var hub_out_x0: float = x_out - sx * 0.002 * s
		var hub_out_x1: float = x_out + sx * 0.004 * s
		_add_x_cylinder(b, "wheel_hub", minf(hub_out_x0, hub_out_x1), maxf(hub_out_x0, hub_out_x1), y_ax, z_ax, r_wheel * 0.58, r_wheel * 0.54, 12, AO_DARK, AO_MID, true, true)

		# 5 nan hoa nổi trên mặt mâm ngoài của bánh xe
		for sp: int in range(5):
			var ang: float = TAU * float(sp) / 5.0
			var sp_xf := Transform3D(Basis(Vector3.RIGHT, ang), Vector3(x_out + sx * 0.0025 * s, y_ax, z_ax))
			b.box("wheel_black", sp_xf, Vector3(0.005 * s, r_wheel * 1.02, 0.011 * s), AO_DEEP, AO_DARK, true)

		# Nắp chụp trục thép chính giữa mặt ngoài bánh xe
		var cap_x0: float = x_out + sx * 0.002 * s
		var cap_x1: float = x_out + sx * 0.009 * s
		_add_x_cylinder(b, "steel_axle", minf(cap_x0, cap_x1), maxf(cap_x0, cap_x1), y_ax, z_ax, 0.016 * s, 0.013 * s, 10, AO_DARK, AO_HI, true, true)

		# Ống bạc đệm trục ngắn gọn giữa gối đỡ và mặt trong bánh xe
		var sp_in0: float = sx * 0.198 * s
		var sp_in1: float = x_in
		_add_x_cylinder(b, "wheel_hub", minf(sp_in0, sp_in1), maxf(sp_in0, sp_in1), y_ax, z_ax, 0.020 * s, 0.020 * s, 10, AO_DEEP, AO_DARK, true, true)


func _build_rear_handle_and_hinge(b: Builder, s: float) -> void:
	# Cụm tay đẩy ống tròn & ngàm bản lề sau (-Z) ở cao độ miệng thùng
	var y_handle: float = 0.942 * s
	var z_handle: float = -0.340 * s
	var y_hinge: float = 0.958 * s
	var z_hinge: float = -0.294 * s

	for sx: float in [-1.0, 1.0]:
		b.box(
			"hdpe_green",
			Transform3D(Basis(), Vector3(sx * 0.232 * s, 0.938 * s, -0.309 * s)),
			Vector3(0.032 * s, 0.044 * s, 0.082 * s),
			AO_UNDER,
			AO_HI,
			true
		)
		b.box(
			"hdpe_green",
			Transform3D(Basis(), Vector3(sx * 0.130 * s, 0.946 * s, -0.288 * s)),
			Vector3(0.026 * s, 0.042 * s, 0.040 * s),
			AO_UNDER,
			AO_HI,
			true
		)
		var p_lo: float = minf(sx * 0.106 * s, sx * 0.214 * s)
		var p_hi: float = maxf(sx * 0.106 * s, sx * 0.214 * s)
		_add_x_cylinder(b, "wheel_black", p_lo, p_hi, y_hinge, z_hinge, 0.011 * s, 0.011 * s, 10, AO_DARK, AO_MID, true, true)
		# Nút khóa đầu chốt bản lề
		_add_x_cylinder(b, "wheel_hub", sx * 0.212 * s - 0.004 * s, sx * 0.212 * s + 0.004 * s, y_hinge, z_hinge, 0.014 * s, 0.014 * s, 10, AO_DARK, AO_MID, true, true)

	# Ống tay đẩy ngang hình trụ tròn phía sau (-Z)
	_add_x_cylinder(b, "hdpe_green", -0.236 * s, 0.236 * s, y_handle, z_handle, 0.0165 * s, 0.0165 * s, 12, AO_DARK, AO_HI, true, true)

	# 7 vòng gân chống trượt nắm tay ở giữa ống tay đẩy
	for k: int in range(-3, 4):
		var gx: float = float(k) * 0.032 * s
		_add_x_cylinder(b, "hdpe_dark", gx - 0.005 * s, gx + 0.005 * s, y_handle, z_handle, 0.0185 * s, 0.0185 * s, 12, AO_DEEP, AO_MID, true, true)


func _build_lid(b: Builder, s: float) -> void:
	# Nắp đậy vòm phẳng có 2 tay nắm trước & khớp bản lề sau (đỉnh y = 1.040 * s)
	var hinge := Vector3(0.0, 0.958 * s, -0.294 * s)
	var rot := Basis(Vector3.RIGHT, -deg_to_rad(lid_open_deg))
	var lid_xf := Transform3D(rot, hinge - rot * hinge)

	var y_sk0: float = 0.954 * s
	var y_sk1: float = 0.990 * s
	var y_sh1: float = 1.022 * s
	var y_top: float = 1.036 * s
	var y_peak: float = 1.040 * s

	var r_sk_out0: Array[Vector3] = _rounded_rect_ring_asym(0.290 * s, -0.282 * s, 0.344 * s, 0.036 * s, y_sk0, 4)
	var r_sk_out1: Array[Vector3] = _rounded_rect_ring_asym(0.290 * s, -0.282 * s, 0.344 * s, 0.036 * s, y_sk1, 4)
	var r_sk_in0: Array[Vector3] = _rounded_rect_ring_asym(0.274 * s, -0.268 * s, 0.328 * s, 0.032 * s, y_sk0, 4)
	var r_sk_in1: Array[Vector3] = _rounded_rect_ring_asym(0.272 * s, -0.266 * s, 0.326 * s, 0.032 * s, y_sk1 - 0.003 * s, 4)

	var r_sh1: Array[Vector3] = _rounded_rect_ring_asym(0.242 * s, -0.242 * s, 0.294 * s, 0.032 * s, y_sh1, 4)
	var r_top: Array[Vector3] = _rounded_rect_ring_asym(0.194 * s, -0.196 * s, 0.240 * s, 0.026 * s, y_top, 4)

	var c_lid := Vector3(0.0, 0.0, 0.030 * s)
	var down_n: Vector3 = (lid_xf.basis * Vector3.DOWN).normalized()
	var up_n: Vector3 = (lid_xf.basis * Vector3.UP).normalized()

	_loft_rings(b, "hdpe_green", r_sk_out0, r_sk_out1, AO_DARK, AO_MID, true, 0.0, c_lid, lid_xf)
	_loft_rings(b, "hdpe_green", r_sk_in0, r_sk_out0, AO_UNDER, AO_DARK, true, -1.0, c_lid, lid_xf)
	_loft_rings(b, "hdpe_dark", r_sk_in0, r_sk_in1, AO_DEEP, AO_UNDER, false, 0.0, c_lid, lid_xf)
	_cap_ring_fan(b, "hdpe_dark", _xf_ring(r_sk_in1, lid_xf), lid_xf * Vector3(0.0, y_sk1 - 0.003 * s, 0.030 * s), down_n, AO_DEEP, AO_UNDER)

	_loft_rings(b, "hdpe_green", r_sk_out1, r_sh1, AO_MID, AO_HI, true, 0.0, c_lid, lid_xf)
	_loft_rings(b, "hdpe_green", r_sh1, r_top, AO_MID.lerp(AO_HI, 0.6), AO_HI, true, 0.0, c_lid, lid_xf)
	_cap_ring_fan(b, "hdpe_green", _xf_ring(r_top, lid_xf), lid_xf * Vector3(0.0, y_peak, 0.022 * s), up_n, AO_MID.lerp(AO_HI, 0.72), AO_HI)

	# 3 gân gờ thoát nước nổi nhẹ chạy dọc trên mặt phẳng đỉnh nắp + 2 gân khung ngang tạo ô chữ nhật công nghiệp
	for rx_lid: float in [-0.118, 0.0, 0.118]:
		b.box(
			"hdpe_green",
			lid_xf * Transform3D(Basis(), Vector3(rx_lid * s, 1.036 * s, 0.022 * s)),
			Vector3(0.020 * s, 0.007 * s, 0.330 * s),
			AO_DARK,
			AO_HI,
			false
		)
	for rz_lid: float in [-0.145, 0.188]:
		b.box(
			"hdpe_green",
			lid_xf * Transform3D(Basis(), Vector3(0.0, 1.0355 * s, rz_lid * s)),
			Vector3(0.256 * s, 0.006 * s, 0.018 * s),
			AO_DARK,
			AO_HI,
			false
		)

	# 2 tay nắm mở nắp nổi đúc liền mép trước (+Z) của nắp có hốc bóng luồn ngón tay (bottom = true, gọn trong z <= 0.360)
	for sx: float in [-1.0, 1.0]:
		var hx_c: float = sx * 0.150 * s
		b.box(
			"hdpe_dark",
			lid_xf * Transform3D(Basis(), Vector3(hx_c, 0.986 * s, 0.340 * s)),
			Vector3(0.092 * s, 0.020 * s, 0.010 * s),
			AO_DEEP,
			AO_DARK,
			true
		)
		for dx_p: float in [-0.056, 0.056]:
			b.box(
				"hdpe_green",
				lid_xf * Transform3D(Basis(), Vector3(hx_c + dx_p * s, 0.987 * s, 0.345 * s)),
				Vector3(0.024 * s, 0.028 * s, 0.024 * s),
				AO_UNDER,
				AO_HI,
				true
			)
		b.box(
			"hdpe_green",
			lid_xf * Transform3D(Basis(), Vector3(hx_c, 0.988 * s, 0.352 * s)),
			Vector3(0.136 * s, 0.026 * s, 0.016 * s),
			AO_UNDER,
			AO_HI,
			true
		)

	# 2 tai khớp bản lề sau của nắp ôm quanh chốt trục bản lề (bottom = true)
	for sx: float in [-1.0, 1.0]:
		b.box(
			"hdpe_green",
			lid_xf * Transform3D(Basis(), Vector3(sx * 0.174 * s, 0.966 * s, -0.290 * s)),
			Vector3(0.044 * s, 0.036 * s, 0.034 * s),
			AO_UNDER,
			AO_HI,
			true
		)


func _build_front_decal(b: Builder, s: float) -> void:
	# Dán/in lụa biểu tượng người bỏ rác & chữ "HÃY BỎ RÁC VÀO THÙNG" áp sát mặt vát trước (+Z)
	var y_ref0: float = 0.210 * s
	var y_ref1: float = 0.895 * s
	var z_ref0: float = 0.2350 * s
	var z_ref1: float = 0.2880 * s

	var y0: float = 0.340 * s
	var y1: float = 0.755 * s
	var t0: float = (y0 - y_ref0) / maxf(0.001, y_ref1 - y_ref0)
	var t1: float = (y1 - y_ref0) / maxf(0.001, y_ref1 - y_ref0)
	var z0: float = lerpf(z_ref0, z_ref1, t0)
	var z1: float = lerpf(z_ref0, z_ref1, t1)

	var slope_vec := Vector3(0.0, y1 - y0, z1 - z0)
	var n_front: Vector3 = Vector3.RIGHT.cross(slope_vec).normalized()
	if n_front.z < 0.0:
		n_front = -n_front

	var offset: Vector3 = n_front * (0.0032 * s)
	var hw: float = 0.172 * s

	var bl := Vector3(-hw, y0, z0) + offset
	var br := Vector3(hw, y0, z0) + offset
	var tr := Vector3(hw, y1, z1) + offset
	var tl := Vector3(-hw, y1, z1) + offset

	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)

	b.tri("decal_white", [tl, tr, br], [n_front, n_front, n_front], [uv_tl, uv_tr, uv_br], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("decal_white", [tl, br, bl], [n_front, n_front, n_front], [uv_tl, uv_br, uv_bl], [Color.WHITE, Color.WHITE, Color.WHITE])
