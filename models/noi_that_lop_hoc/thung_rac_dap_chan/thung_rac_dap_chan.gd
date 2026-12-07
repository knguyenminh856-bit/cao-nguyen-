@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Thùng Rác Nhựa Đạp Chân Lớp Học (`Dustbin` Xám Trắng - Xanh Dương, tĩnh, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5210.jpg & lidar e6c2372a64 (1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt trước (bàn đạp & tem Dustbin) hướng +Z.

const BASE_HEIGHT := 0.42

const AO_DARK := Color(0.64, 0.67, 0.77)
const AO_MID := Color(0.78, 0.80, 0.88)
const AO_HI := Color(0.89, 0.91, 0.95)
const AO_UNDER := Color(0.56, 0.60, 0.70)

@export_range(0.24, 0.80, 0.01) var bin_height: float = 0.42:
	set(v):
		bin_height = clampf(v, 0.24, 0.80)
		_queue()

@export_range(0.0, 85.0, 1.0) var lid_open_deg: float = 0.0:
	set(v):
		lid_open_deg = clampf(v, 0.0, 85.0)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-0.156, -0.146, 0.312, 0.308)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _create_materials() -> Dictionary:
	var label_tex: ImageTexture = _make_dustbin_label_texture()
	var label_mat := StandardMaterial3D.new()
	label_mat.albedo_texture = label_tex
	label_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	label_mat.alpha_scissor_threshold = 0.5
	label_mat.cull_mode = BaseMaterial3D.CULL_BACK
	label_mat.roughness = 0.52
	label_mat.metallic_specular = 0.22

	var mats: Dictionary = {
		"plastic_blue": Kit._smat(11, ["#28528a", "#3c72b8", "#5a96dc", "#7cb8f5"], {"texel": 32.0, "rough": 0.54, "spec": 0.24, "bump": 0.02}),
		"plastic_gray": Kit._smat(11, ["#9aa2b2", "#b6becd", "#d2d8e4", "#ebeef5"], {"texel": 32.0, "rough": 0.58, "spec": 0.20, "bump": 0.02}),
		"plastic_dark": Kit._smat(11, ["#101622", "#182030", "#222c40", "#2e3b54"], {"texel": 32.0, "rough": 0.78, "spec": 0.10, "bump": 0.01}),
		"rod_steel": Kit._smat(11, ["#505868", "#6d7788", "#8d98aa", "#b2bccb"], {"texel": 32.0, "rough": 0.40, "spec": 0.56, "bump": 0.01}),
		"dustbin_label": label_mat,
	}
	return mats


func _make_dustbin_label_texture() -> ImageTexture:
	var w: int = 38
	var h: int = 54
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_border := Color.html("#4a5366")
	var c_bg_top := Color.html("#e1e6ef")
	var c_bg_mid := Color.html("#cdd4df")
	var c_bg_low := Color.html("#b6becb")
	var c_navy_dk := Color.html("#13264e")
	var c_navy := Color.html("#1e3d78")
	var c_blue_icon := Color.html("#3c74bc")
	var c_sky_icon := Color.html("#6aa6eb")
	var c_txt_white := Color.html("#f0f4fa")
	var c_txt_muted := Color.html("#7c8596")

	for y: int in range(h):
		for x: int in range(w):
			if (x == 0 or x == w - 1) and (y <= 1 or y >= h - 2):
				continue
			if (x == 1 or x == w - 2) and (y == 0 or y == h - 1):
				continue
			var is_edge: bool = (x == 0 or x == w - 1 or y == 0 or y == h - 1)
			if not is_edge and (x == 1 or x == w - 2) and (y == 1 or y == h - 2):
				is_edge = true
			if is_edge:
				img.set_pixel(x, y, c_border)
				continue

			var col: Color = c_bg_top
			if y >= 2 and y <= 5:
				col = c_navy
			elif y >= 25 and y <= 32:
				col = c_navy_dk
			elif y >= 33 and y <= 42:
				col = c_bg_mid if y < 38 else c_bg_low
			elif y >= 43:
				var wave_y: float = 46.0 - 3.5 * clampf(float(x - 16) / 20.0, 0.0, 1.0)
				col = c_navy_dk if float(y) >= wave_y else c_bg_low
			img.set_pixel(x, y, col)

	for x: int in range(4, 15):
		if x % 2 == 0:
			img.set_pixel(x, 3, c_txt_white)
			img.set_pixel(x, 4, c_bg_mid)
	for dx: int in range(30, 34):
		img.set_pixel(dx, 3, c_txt_white)
		img.set_pixel(dx, 4, c_bg_mid)

	var icon_rows: Array[String] = [
		"..b...b..",
		".bsb.bsb.",
		"bbsbsbsbb",
		".bbsssbb.",
		"..bnnnb..",
		"...nnn...",
	]
	var icon_pal: Dictionary = {"b": c_blue_icon, "s": c_sky_icon, "n": c_navy}
	for iy: int in range(icon_rows.size()):
		var row: String = icon_rows[iy]
		for ix: int in range(row.length()):
			var ch: String = row[ix]
			if icon_pal.has(ch):
				img.set_pixel(15 + ix, 9 + iy, icon_pal[ch])

	var text_rows: Array[String] = [
		"wwww............w...w....ww.....",
		"wwwww...........w...w....ww.....",
		"ww..ww..........w...w...........",
		"ww..ww.w..w.www.www.www..ww.www.",
		"ww..ww.w..w.w...w...w..w.ww.w..w",
		"ww..ww.w..w.www.w...w..w.ww.w..w",
		"ww..ww.w..w...w.w...w..w.ww.w..w",
		"ww..ww.w..w...w.w...w..w.ww.w..w",
		"wwwww..wwww.www..ww.www..ww.w..w",
		"wwww....www.www..ww.www..ww.w..w",
	]
	var ox: int = 3
	var oy: int = 20
	for ty: int in range(text_rows.size()):
		var trow: String = text_rows[ty]
		for tx: int in range(trow.length()):
			if trow[tx] == "w":
				for dy: int in range(-1, 2):
					for dx: int in range(-1, 2):
						if dx == 0 and dy == 0:
							continue
						var px: int = ox + tx + dx
						var py: int = oy + ty + dy
						if px >= 2 and px < w - 2 and py >= 6 and py < h - 2:
							img.set_pixel(px, py, c_navy_dk)
	for ty: int in range(text_rows.size()):
		var trow: String = text_rows[ty]
		for tx: int in range(trow.length()):
			if trow[tx] == "w":
				img.set_pixel(ox + tx, oy + ty, c_txt_white)

	for x: int in range(5, 32):
		if x != 14 and x != 23:
			img.set_pixel(x, 35, c_txt_muted)
	for x: int in range(7, 29):
		if x != 18:
			img.set_pixel(x, 38, c_txt_muted)

	return ImageTexture.create_from_image(img)


## Sinh vòng điểm hình chữ nhật bo tròn 4 góc (có thể thêm gờ dập nổi nhẹ trên cạnh & độ phồng cạnh trước).
func _rounded_rect_ring(
	hx: float,
	hz: float,
	r: float,
	y: float,
	corner_segs: int = 4,
	panel_z: float = 0.0,
	panel_x: float = 0.0,
	z_offset: float = 0.0,
	front_lip_swell: float = 0.0,
	use_front_lip_pts: bool = false,
	use_panel_pts: bool = false
) -> Array[Vector3]:
	var cr: float = clampf(r, 0.002, minf(hx, hz) - 0.004)
	var pts: Array[Vector3] = []

	var sx_out: float = (hx - cr) * 0.86
	var sx_in: float = (hx - cr) * 0.74
	var sz_out: float = (hz - cr) * 0.84
	var sz_in: float = (hz - cr) * 0.72
	var has_panel_pts: bool = use_panel_pts or panel_z > 0.0002 or panel_x > 0.0002

	var c_fr := Vector2(hx - cr, hz - cr)
	for i: int in range(corner_segs + 1):
		var ang: float = (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_fr.x + cos(ang) * cr, y, z_offset + c_fr.y + sin(ang) * cr))

	if use_front_lip_pts or front_lip_swell > 0.0002:
		var steps_f: int = 6
		for k: int in range(1, steps_f):
			var t: float = float(k) / float(steps_f)
			var px: float = lerpf(hx - cr, -hx + cr, t)
			var u: float = clampf(absf(px) / maxf(0.01, (hx - cr) * 0.85), 0.0, 1.0)
			var swell: float = front_lip_swell * 0.5 * (1.0 + cos(PI * u))
			pts.append(Vector3(px, y, z_offset + hz + swell))
	elif has_panel_pts:
		pts.append(Vector3(sx_out, y, z_offset + hz))
		pts.append(Vector3(sx_in, y, z_offset + hz + panel_z))
		pts.append(Vector3(-sx_in, y, z_offset + hz + panel_z))
		pts.append(Vector3(-sx_out, y, z_offset + hz))

	var c_fl := Vector2(-hx + cr, hz - cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI * 0.5 + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_fl.x + cos(ang) * cr, y, z_offset + c_fl.y + sin(ang) * cr))

	if has_panel_pts:
		pts.append(Vector3(-hx, y, z_offset + sz_out))
		pts.append(Vector3(-hx - panel_x, y, z_offset + sz_in))
		pts.append(Vector3(-hx - panel_x, y, z_offset - sz_in))
		pts.append(Vector3(-hx, y, z_offset - sz_out))

	var c_bl := Vector2(-hx + cr, -hz + cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_bl.x + cos(ang) * cr, y, z_offset + c_bl.y + sin(ang) * cr))

	if has_panel_pts:
		pts.append(Vector3(-sx_out, y, z_offset - hz))
		pts.append(Vector3(-sx_in, y, z_offset - hz - panel_z * 0.6))
		pts.append(Vector3(sx_in, y, z_offset - hz - panel_z * 0.6))
		pts.append(Vector3(sx_out, y, z_offset - hz))

	var c_br := Vector2(hx - cr, -hz + cr)
	for i: int in range(corner_segs + 1):
		var ang: float = PI * 1.5 + (PI * 0.5) * (float(i) / float(corner_segs))
		pts.append(Vector3(c_br.x + cos(ang) * cr, y, z_offset + c_br.y + sin(ang) * cr))

	if has_panel_pts:
		pts.append(Vector3(hx, y, z_offset - sz_out))
		pts.append(Vector3(hx + panel_x, y, z_offset - sz_in))
		pts.append(Vector3(hx + panel_x, y, z_offset + sz_in))
		pts.append(Vector3(hx, y, z_offset + sz_out))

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
	xf: Transform3D = Transform3D.IDENTITY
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
		b.quad(key, xf * a0, xf * a1, xf * b1, xf * b0, fn_w, lo, hi)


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


func _build(root: Node3D) -> void:
	var s: float = bin_height / BASE_HEIGHT
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	_build_base_and_pedal(b, s)
	_build_body_and_rim(b, s)
	_build_dustbin_sticker(b, s)
	_build_rear_linkage_and_hinge(b, s)
	_build_lid(b, s)

	var mi: MeshInstance3D = b.commit("ThungRacDapChanMesh", true)
	root.add_child(mi)


func _build_base_and_pedal(b: Builder, s: float) -> void:
	# 1. Vành đế dưới bo tròn 4 góc nhô ra ở mặt trước (+Z) sát đất (y = 0.0 .. 0.014 * s)
	var foot_y0: float = 0.0
	var foot_y1: float = 0.014 * s
	var skirt_y1: float = 0.056 * s
	var foot_z_off: float = 0.014
	var r_foot := _rounded_rect_ring(0.142, 0.125, 0.025, foot_y0, 4, 0.0, 0.0, foot_z_off)
	var r_foot_top := _rounded_rect_ring(0.140, 0.123, 0.024, foot_y1, 4, 0.0, 0.0, foot_z_off)
	var r_skirt_bot := _rounded_rect_ring(0.133, 0.111, 0.023, foot_y1, 4, 0.0, 0.0, 0.004)
	var r_skirt_top := _rounded_rect_ring(0.130, 0.106, 0.023, skirt_y1, 4, 0.0, 0.0, 0.0)

	# Đáy tiếp đất kín hoàn toàn tại y = 0.0 (bottom = true)
	_cap_ring_fan(b, "plastic_blue", r_foot, Vector3(0.0, foot_y0, foot_z_off), Vector3.DOWN, AO_DARK, AO_DARK)
	_loft_rings(b, "plastic_blue", r_foot, r_foot_top, AO_DARK, AO_MID, true, 0.0, Vector3(0.0, 0.0, foot_z_off))
	_loft_rings(b, "plastic_blue", r_foot_top, r_skirt_bot, AO_MID, AO_HI, true, 1.0, Vector3(0.0, 0.0, foot_z_off))
	_loft_rings(b, "plastic_blue", r_skirt_bot, r_skirt_top, AO_DARK, AO_MID, true, 0.0, Vector3.ZERO)

	# 2. Hai má trụ xanh dương góc trước (+Z) bo vát góc ngoài khớp với đế & thân, tạo hốc bàn đạp ở giữa
	var cheek_y0: float = foot_y1 - 0.001 * s
	var cheek_y1: float = 0.064 * s
	for sx: float in [-1.0, 1.0]:
		var cx: float = sx * 0.106
		var cz: float = 0.112
		var r_ch_bot := _rounded_rect_ring(0.024, 0.021, 0.009, cheek_y0, 3, 0.0, 0.0, 0.0)
		var r_ch_mid := _rounded_rect_ring(0.024, 0.021, 0.009, cheek_y1 - 0.008 * s, 3, 0.0, 0.0, 0.0)
		var r_ch_top := _rounded_rect_ring(0.021, 0.017, 0.008, cheek_y1, 3, 0.0, 0.0, 0.0)
		var xf_ch := Transform3D(Basis(), Vector3(cx, 0.0, cz))
		_loft_rings(b, "plastic_blue", r_ch_bot, r_ch_mid, AO_DARK, AO_MID, true, 0.0, Vector3.ZERO, xf_ch)
		_loft_rings(b, "plastic_blue", r_ch_mid, r_ch_top, AO_MID, AO_HI, true, 0.0, Vector3.ZERO, xf_ch)
		_cap_ring_fan(b, "plastic_blue", _xf_ring(r_ch_top, xf_ch), xf_ch * Vector3(0.0, cheek_y1, 0.0), Vector3.UP, AO_HI, AO_HI)

	# Gờ viền vòm mỏng nối phía trên hốc bàn đạp (ôm khít đáy thân xám)
	b.box("plastic_blue", Transform3D(Basis(), Vector3(0.0, 0.056 * s, 0.105)), Vector3(0.172, 0.011 * s, 0.018), AO_DARK, AO_MID, true)

	# 3. Hốc tối sâu phía sau & dưới gầm bàn đạp
	b.box("plastic_dark", Transform3D(Basis(), Vector3(0.0, 0.033 * s, 0.097)), Vector3(0.172, 0.040 * s, 0.014), AO_DARK, AO_DARK, false)
	b.box("plastic_dark", Transform3D(Basis(), Vector3(0.0, 0.051 * s, 0.107)), Vector3(0.168, 0.004 * s, 0.018), AO_DARK, AO_DARK, true)

	# 4. Bàn đạp chân nhựa xanh dương bo tròn 2 góc trước (+Z), có khe bóng bên dưới & 5 gân chống trượt
	var ped_tilt := Basis(Vector3.RIGHT, deg_to_rad(4.0))
	var ped_xf := Transform3D(ped_tilt, Vector3(0.0, 0.034 * s, 0.123))
	var ped_hx: float = 0.074
	var ped_hz: float = 0.026
	var ped_h: float = 0.014 * s
	var r_ped_b := _rounded_rect_ring(ped_hx, ped_hz, 0.009, -ped_h * 0.5, 3, 0.0, 0.0, 0.0)
	var r_ped_t := _rounded_rect_ring(ped_hx - 0.002, ped_hz - 0.002, 0.008, ped_h * 0.5, 3, 0.0, 0.0, 0.0)
	_cap_ring_fan(b, "plastic_blue", _xf_ring(r_ped_b, ped_xf), ped_xf * Vector3(0.0, -ped_h * 0.5, 0.0), (ped_xf.basis * Vector3.DOWN).normalized(), AO_UNDER, AO_UNDER)
	_loft_rings(b, "plastic_blue", r_ped_b, r_ped_t, AO_UNDER, AO_HI, true, 0.0, Vector3.ZERO, ped_xf)
	_cap_ring_fan(b, "plastic_blue", _xf_ring(r_ped_t, ped_xf), ped_xf * Vector3(0.0, ped_h * 0.5, 0.0), (ped_xf.basis * Vector3.UP).normalized(), AO_MID, AO_HI)

	# Cần đòn nối bàn đạp đi vào hốc tối
	b.box("plastic_blue", Transform3D(Basis(), Vector3(0.0, 0.032 * s, 0.095)), Vector3(0.048, 0.012 * s, 0.024), AO_DARK, AO_MID, true)

	# 5 gân chống trượt chạy ngang mặt trên bàn đạp
	for k: int in range(5):
		var gz: float = -0.013 + float(k) * 0.0072
		var rib_xf := ped_xf * Transform3D(Basis(), Vector3(0.0, ped_h * 0.5 + 0.0018 * s, gz))
		b.box("plastic_blue", rib_xf, Vector3((ped_hx - 0.012) * 2.0, 0.0034 * s, 0.0034), AO_MID, AO_HI, false)


func _build_body_and_rim(b: Builder, s: float) -> void:
	# Thân thùng hình hộp chữ nhật hơi loe từ đáy lên miệng & bo tròn 4 góc dọc (y = 0.048 .. 0.366 * s)
	var y_bot: float = 0.048 * s
	var y_p0: float = 0.074 * s
	var y_mid: float = 0.215 * s
	var y_p1: float = 0.352 * s
	var y_top: float = 0.366 * s
	var y_rim_top: float = 0.384 * s
	var y_in_bot: float = 0.090 * s

	var r_bot := _rounded_rect_ring(0.128, 0.104, 0.023, y_bot, 4, 0.0012, 0.0010)
	var r_p0 := _rounded_rect_ring(0.1295, 0.1055, 0.0235, y_p0, 4, 0.0038, 0.0028)
	var r_mid := _rounded_rect_ring(0.137, 0.113, 0.0245, y_mid, 4, 0.0038, 0.0028)
	var r_p1 := _rounded_rect_ring(0.1442, 0.1202, 0.0255, y_p1, 4, 0.0038, 0.0028)
	var r_top := _rounded_rect_ring(0.145, 0.121, 0.026, y_top, 4, 0.0012, 0.0010)

	_loft_rings(b, "plastic_gray", r_bot, r_p0, AO_DARK, AO_MID, true)
	_loft_rings(b, "plastic_gray", r_p0, r_mid, AO_MID, AO_MID.lerp(AO_HI, 0.5), true)
	_loft_rings(b, "plastic_gray", r_mid, r_p1, AO_MID.lerp(AO_HI, 0.5), AO_HI, true)
	_loft_rings(b, "plastic_gray", r_p1, r_top, AO_HI, AO_HI, true)

	_cap_ring_fan(b, "plastic_gray", r_bot, Vector3(0.0, y_bot, 0.0), Vector3.DOWN, AO_DARK, AO_DARK)

	# Vành gờ miệng thùng dày dặn (y = 0.366 .. 0.384 * s, loe ra 0.298 x 0.248 u, bottom = true mặt gầm)
	var r_rim_under := _rounded_rect_ring(0.149, 0.124, 0.027, y_top, 4, 0.0, 0.0, 0.0, 0.0, false, true)
	var r_rim_out := _rounded_rect_ring(0.150, 0.125, 0.027, y_rim_top, 4, 0.0, 0.0, 0.0, 0.0, false, true)
	var r_rim_in := _rounded_rect_ring(0.138, 0.114, 0.024, y_rim_top, 4, 0.0, 0.0, 0.0, 0.0, false, true)
	var r_in_bot := _rounded_rect_ring(0.120, 0.097, 0.021, y_in_bot, 4, 0.0, 0.0, 0.0, 0.0, false, true)

	_loft_rings(b, "plastic_gray", r_top, r_rim_under, AO_UNDER, AO_MID, true, -1.0)
	_loft_rings(b, "plastic_gray", r_rim_under, r_rim_out, AO_MID, AO_HI, true)
	_loft_rings(b, "plastic_gray", r_rim_out, r_rim_in, AO_HI, AO_MID, true, 1.0)
	_loft_rings(b, "plastic_dark", r_in_bot, r_rim_in, AO_DARK, AO_MID, false)
	_cap_ring_fan(b, "plastic_dark", r_in_bot, Vector3(0.0, y_in_bot, 0.0), Vector3.UP, AO_DARK, AO_DARK)


func _build_dustbin_sticker(b: Builder, s: float) -> void:
	# Chính giữa mặt trước (+Z) dán tem nhãn đứng "Dustbin" khớp độ nghiêng loe nhẹ của thân thùng
	var y_bot_ref: float = 0.074 * s
	var y_top_ref: float = 0.352 * s
	var z_at_bot: float = 0.1055 + 0.0038
	var z_at_top: float = 0.1202 + 0.0038

	var y0: float = 0.148 * s
	var y1: float = 0.260 * s
	var t0: float = (y0 - y_bot_ref) / maxf(0.001, y_top_ref - y_bot_ref)
	var t1: float = (y1 - y_bot_ref) / maxf(0.001, y_top_ref - y_bot_ref)
	var z0: float = lerpf(z_at_bot, z_at_top, t0)
	var z1: float = lerpf(z_at_bot, z_at_top, t1)

	var slope_vec := Vector3(0.0, y1 - y0, z1 - z0)
	var n_front: Vector3 = Vector3.RIGHT.cross(slope_vec).normalized()
	if n_front.z < 0.0:
		n_front = -n_front

	var offset: Vector3 = n_front * 0.0028
	var hw: float = 0.039
	var bl := Vector3(-hw, y0, z0) + offset
	var br := Vector3(hw, y0, z0) + offset
	var tr := Vector3(hw, y1, z1) + offset
	var tl := Vector3(-hw, y1, z1) + offset

	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)

	b.tri("dustbin_label", [tl, tr, br], [n_front, n_front, n_front], [uv_tl, uv_tr, uv_br], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("dustbin_label", [tl, br, bl], [n_front, n_front, n_front], [uv_tl, uv_br, uv_bl], [Color.WHITE, Color.WHITE, Color.WHITE])


func _build_rear_linkage_and_hinge(b: Builder, s: float) -> void:
	# Thanh truyền lực dọc nhỏ sau lưng thùng (-Z) lùi gọn về z = -0.135 để không cắt vào chốt bản lề
	var rod_z: float = -0.134
	var rod_y0: float = 0.022 * s
	var rod_y1: float = 0.376 * s
	var rod_h: float = rod_y1 - rod_y0

	# Đòn bẩy xanh nhỏ dưới đáy lưng nối từ bàn đạp ra thanh đẩy
	b.box("plastic_blue", Transform3D(Basis(), Vector3(0.0, 0.018 * s, -0.119)), Vector3(0.036, 0.016 * s, 0.040), AO_DARK, AO_MID, true)
	# Thanh truyền lực dọc kết thúc gọn tại khớp đỡ dưới bản lề (y = 0.376 * s)
	b.box("rod_steel", Transform3D(Basis(), Vector3(0.0, (rod_y0 + rod_y1) * 0.5, rod_z)), Vector3(0.010, rod_h, 0.008), AO_DARK, AO_HI, false)

	# 2 pát kẹp dẫn hướng màu xanh gắn sau lưng thân thùng
	for ky: float in [0.13 * s, 0.26 * s]:
		var z_wall: float = -lerpf(0.1055, 0.1202, clampf((ky - 0.074 * s) / maxf(0.001, 0.278 * s), 0.0, 1.0))
		var z_mid: float = (z_wall + rod_z - 0.005) * 0.5
		var z_span: float = absf((rod_z - 0.005) - z_wall) + 0.004
		b.box("plastic_blue", Transform3D(Basis(), Vector3(0.0, ky, z_mid)), Vector3(0.022, 0.015 * s, z_span), AO_DARK, AO_HI, true)

	# Khối đế bản lề sau gắn vào mép sau vành miệng thùng (-Z, nằm ngoài diềm sau nắp z <= -0.129 -> z = -0.131 .. -0.142)
	var hinge_y: float = 0.386 * s
	var hinge_z: float = -0.135
	b.box("plastic_blue", Transform3D(Basis(), Vector3(0.0, 0.374 * s, -0.129)), Vector3(0.098, 0.015 * s, 0.018), AO_DARK, AO_MID, true)
	for sx: float in [-1.0, 1.0]:
		b.box("plastic_blue", Transform3D(Basis(), Vector3(sx * 0.041, hinge_y - 0.003 * s, hinge_z)), Vector3(0.014, 0.020 * s, 0.014), AO_DARK, AO_HI, true)
	b.box("rod_steel", Transform3D(Basis(), Vector3(0.0, hinge_y, hinge_z)), Vector3(0.098, 0.007 * s, 0.007), AO_MID, AO_HI, true)


func _build_lid(b: Builder, s: float) -> void:
	# Nắp đậy nhựa xanh dương (y = 0.376 .. 0.420 * s), xoay quanh trục bản lề sau (0, 0.386 * s, -0.135)
	var hinge := Vector3(0.0, 0.386 * s, -0.135)
	var rot := Basis(Vector3.RIGHT, -deg_to_rad(lid_open_deg))
	var lid_xf := Transform3D(rot, hinge - rot * hinge)

	var y_skirt0: float = 0.376 * s
	var y_skirt1: float = 0.397 * s
	var y_dome1: float = 0.409 * s
	var y_ridge: float = 0.418 * s
	var y_groove: float = 0.4152 * s
	var y_deck: float = 0.4185 * s
	var y_peak: float = 0.420 * s

	var lip_swell: float = 0.007

	var r_sk_out0 := _rounded_rect_ring(0.153, 0.129, 0.028, y_skirt0, 4, 0.0, 0.0, 0.0, lip_swell, true)
	var r_sk_out1 := _rounded_rect_ring(0.153, 0.129, 0.028, y_skirt1, 4, 0.0, 0.0, 0.0, lip_swell, true)
	var r_sk_in0 := _rounded_rect_ring(0.146, 0.122, 0.026, y_skirt0, 4, 0.0, 0.0, 0.0, lip_swell * 0.4, true)
	var r_sk_in1 := _rounded_rect_ring(0.144, 0.120, 0.025, y_skirt1 - 0.002 * s, 4, 0.0, 0.0, 0.0, 0.0, true)

	# Các vòng vát khum 4 cạnh + rãnh viền U-shape thực sự nổi rõ (không z-fighting, không chìm)
	var r_dm1 := _rounded_rect_ring(0.146, 0.122, 0.026, y_dome1, 4, 0.0, 0.0, 0.0, lip_swell * 0.35, true)
	var r_dm2 := _rounded_rect_ring(0.132, 0.109, 0.023, y_ridge, 4, 0.0, 0.0, 0.0, 0.0, true)
	var r_gr_out := _rounded_rect_ring(0.116, 0.095, 0.019, y_ridge, 4, 0.0, 0.0, 0.0, 0.0, true)
	var r_gr_b0 := _rounded_rect_ring(0.113, 0.092, 0.018, y_groove, 4, 0.0, 0.0, 0.0, 0.0, true)
	var r_gr_b1 := _rounded_rect_ring(0.107, 0.086, 0.017, y_groove, 4, 0.0, 0.0, 0.0, 0.0, true)
	var r_deck := _rounded_rect_ring(0.104, 0.083, 0.016, y_deck, 4, 0.0, 0.0, 0.0, 0.0, true)

	var down_n: Vector3 = (lid_xf.basis * Vector3.DOWN).normalized()
	var up_n: Vector3 = (lid_xf.basis * Vector3.UP).normalized()

	# Diềm nắp ngoài + mặt đáy gầm diềm nắp (bottom = true) + lòng nắp phía dưới
	_loft_rings(b, "plastic_blue", r_sk_out0, r_sk_out1, AO_DARK, AO_MID, true, 0.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_sk_in0, r_sk_out0, AO_UNDER, AO_DARK, true, -1.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_sk_in0, r_sk_in1, AO_DARK, AO_UNDER, false, 0.0, Vector3.ZERO, lid_xf)
	_cap_ring_fan(b, "plastic_blue", _xf_ring(r_sk_in1, lid_xf), lid_xf * Vector3(0.0, y_skirt1 - 0.001 * s, 0.0), down_n, AO_DARK, AO_UNDER)

	# Phần vát khum 4 cạnh + rãnh viền lõm liên tục quanh mặt nắp + đỉnh khum nhẹ
	_loft_rings(b, "plastic_blue", r_sk_out1, r_dm1, AO_MID, AO_HI, true, 0.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_dm1, r_dm2, AO_MID.lerp(AO_HI, 0.5), AO_HI, true, 0.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_dm2, r_gr_out, AO_HI, AO_HI, true, 1.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_gr_out, r_gr_b0, AO_MID, AO_DARK, false, 0.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_gr_b0, r_gr_b1, AO_DARK, AO_DARK, true, 1.0, Vector3.ZERO, lid_xf)
	_loft_rings(b, "plastic_blue", r_gr_b1, r_deck, AO_DARK, AO_HI, true, 0.0, Vector3.ZERO, lid_xf)
	_cap_ring_fan(b, "plastic_blue", _xf_ring(r_deck, lid_xf), lid_xf * Vector3(0.0, y_peak, 0.0), up_n, AO_MID.lerp(AO_HI, 0.7), AO_HI)

	# Mấu gờ tay mở bo gọn ở chính giữa cạnh trước (+Z) & gờ khấc tay mở cạnh rãnh trước
	b.box("plastic_blue", lid_xf * Transform3D(Basis(), Vector3(0.0, 0.4185 * s, 0.095)), Vector3(0.048, 0.0032 * s, 0.010), AO_MID, AO_HI, false)
	b.box("plastic_blue", lid_xf * Transform3D(Basis(), Vector3(0.0, 0.3965 * s, 0.1325)), Vector3(0.042, 0.0045 * s, 0.008), AO_MID, AO_HI, true)

	# Khớp bản lề giữa nắp (x in [-0.030 .. +0.030], khớp gọn giữa 2 tai bản lề ngoài & nối thanh đẩy)
	b.box("plastic_blue", lid_xf * Transform3D(Basis(), Vector3(0.0, 0.386 * s, -0.133)), Vector3(0.056, 0.018 * s, 0.016), AO_DARK, AO_HI, true)
