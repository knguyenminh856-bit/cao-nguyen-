@tool
extends "res://hd2d/core/gen.gd"
## Quạt Treo Tường Đen Cánh Cam Đỏ (SENKO) — Model Bước 2 (tĩnh, chưa tạo hoạt ảnh).
## Tỉ lệ chuẩn: 1 u = 1 m = 32 texels, tương thích 100% gl_compatibility / WebGL2.
## - Origin (0, 0, 0) đặt tại điểm thấp nhất (đầu dưới khuy giọt nước dây giật ở y = 0.0).
## - Tâm lồng quạt tại y ≈ 0.64 u, lưng đế ốp tường phía -Z (z = -0.095), mặt quạt thổi ra +Z chúc xuống tilt_deg (18°).
## - Ghi chú lắp đặt phòng học: const CLASSROOM_BRACKET_Y := 1.85.
## - Node con BladeRotor chứa 3 cánh cam đỏ + chụp khóa trục, đặt đúng trục nghiêng trong FanHead để Bước 4 xoay mượt.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0
const CLASSROOM_BRACKET_Y := 1.85

const WALL_BACK_Z := -0.095
const CAGE_CENTER := Vector3(0.0, 0.64, 0.21)

@export var cage_diameter: float = 0.44:
	set(v):
		cage_diameter = clampf(v, 0.28, 0.72)
		_queue()

@export var tilt_deg: float = 18.0:
	set(v):
		tilt_deg = clampf(v, 0.0, 40.0)
		_queue()

@export var cord_drop: float = 0.42:
	set(v):
		cord_drop = clampf(v, 0.16, 0.75)
		_queue()

var _mat_cache: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_cage: float = cage_diameter * 0.5
	var tilt_rad: float = deg_to_rad(tilt_deg)
	var front_z: float = CAGE_CENTER.z + maxf(0.080 * cos(tilt_rad), r_cage * sin(tilt_rad)) + 0.015
	var local_rect := Rect2(-r_cage - 0.01, WALL_BACK_Z, cage_diameter + 0.02, front_z - WALL_BACK_Z)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return local_rect


func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _materials() -> Dictionary:
	if not _mat_cache.is_empty():
		return _mat_cache

	var senko_tex: ImageTexture = _make_senko_badge_texture()
	var senko_mat := StandardMaterial3D.new()
	senko_mat.albedo_texture = senko_tex
	senko_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	senko_mat.roughness = 0.26
	senko_mat.metallic = 0.0
	senko_mat.metallic_specular = 0.55
	senko_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	senko_mat.alpha_scissor_threshold = 0.5

	var sticker_tex: ImageTexture = _make_motor_sticker_texture()
	var sticker_mat := StandardMaterial3D.new()
	sticker_mat.albedo_texture = sticker_tex
	sticker_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sticker_mat.roughness = 0.44
	sticker_mat.metallic = 0.0
	sticker_mat.metallic_specular = 0.30
	sticker_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sticker_mat.alpha_scissor_threshold = 0.5

	var blade_tex: ImageTexture = _make_blade_orange_texture()
	var blade_mat := StandardMaterial3D.new()
	blade_mat.albedo_texture = blade_tex
	blade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	blade_mat.roughness = 0.35
	blade_mat.metallic = 0.0
	blade_mat.metallic_specular = 0.42
	blade_mat.vertex_color_use_as_albedo = false

	_mat_cache = {
		"nhua_den": _smat(11, ["#07080a", "#0d0f14", "#141820", "#212632"], {"rough": 0.36, "spec": 0.38, "bump": 0.02}),
		"nan_long_den": _smat(11, ["#050608", "#0a0c10", "#101319", "#1a1f28"], {"rough": 0.44, "spec": 0.30, "bump": 0.01}),
		"day_giat_den": _smat(11, ["#060709", "#0b0d11", "#11141a", "#1b1f28"], {"rough": 0.58, "spec": 0.22, "bump": 0.01}),
		"canh_cam_do": blade_mat,
		"vit_kim_loai": _smat(11, ["#626975", "#868e9c", "#aeb6c2", "#d8dde6"], {"rough": 0.28, "spec": 0.80, "bump": 0.02}),
		"tem_senko": senko_mat,
		"tem_thong_so": sticker_mat,
	}
	return _mat_cache


func _make_blade_orange_texture() -> ImageTexture:
	# 4-tone cam đỏ Senko (#7c220c -> #ad3312 -> #d9491a -> #f2682c)
	# UV: u = dọc bán kính (0 gốc -> 1 mép cánh), v = ngang bản cánh (0 mép sau -> 1 mép đón gió)
	var w := 32
	var h := 32
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c0 := Color.html("#7c220c")
	var c1 := Color.html("#ad3312")
	var c2 := Color.html("#d9491a")
	var c3 := Color.html("#f2682c")

	for y in h:
		var v := (float(y) + 0.5) / float(h)
		for x in w:
			var u := (float(x) + 0.5) / float(w)
			var col := c2
			if u < 0.14:
				col = c0 if u < 0.06 else c1
			elif u > 0.88 and v > 0.25 and v < 0.85:
				col = c3
			elif v > 0.82 and u > 0.22:
				col = c3
			elif v < 0.16 and u > 0.20:
				col = c1
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_senko_badge_texture() -> ImageTexture:
	# Mặt đĩa bầu dục đen bóng có viền ngoài ĐEN (không viền vàng ngoài!), chữ vàng "SENKO" & 1 vạch cong vàng phía dưới giống IMG_5206.jpg
	var w := 64
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var cx := 31.5
	var cy := 23.5
	var rx := 29.5
	var ry := 21.5

	var bg_black := Color.html("#0a0c10")
	var bg_mid := Color.html("#131720")
	var bg_sheen := Color.html("#222936")
	var gold_dark := Color.html("#9e5d14")
	var gold_mid := Color.html("#dc9624")
	var gold_hi := Color.html("#f6c54a")

	for y in h:
		for x in w:
			var dx := (float(x) + 0.5 - cx) / rx
			var dy := (float(y) + 0.5 - cy) / ry
			var d := sqrt(dx * dx + dy * dy)
			if d > 1.0:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var col := bg_black
			if d > 0.82:
				# Mép ngoài đen bóng, chỉ lóe nhẹ ánh xám phía trên
				col = bg_mid if dy < -0.25 else bg_black
			else:
				if dy < -0.25 and absf(dx) < 0.72:
					col = bg_sheen if (y >= 6 and y <= 9) else bg_mid
				elif dy < 0.05:
					col = bg_mid
				# Vạch cong vàng cam mảnh phía dưới chữ SENKO giống hệt IMG_5206
				var arc_y := 0.34 - dx * dx * 0.18
				if absf(dy - arc_y) < 0.055 and absf(dx) < 0.66:
					col = gold_hi if dy < arc_y else gold_mid
			img.set_pixel(x, y, col)

	# Chữ pixel-art "SENKO" (5 chữ 6x7 px, khoảng cách 2 px => tổng 38 px rộng, căn giữa x=13)
	var glyphs: Dictionary = {
		"S": [
			" 1111 ",
			"11  11",
			"11    ",
			" 1111 ",
			"    11",
			"11  11",
			" 1111 ",
		],
		"E": [
			"111111",
			"11    ",
			"11    ",
			"11111 ",
			"11    ",
			"11    ",
			"111111",
		],
		"N": [
			"11  11",
			"111 11",
			"111111",
			"11 111",
			"11  11",
			"11  11",
			"11  11",
		],
		"K": [
			"11  11",
			"11 11 ",
			"1111  ",
			"111   ",
			"1111  ",
			"11 11 ",
			"11  11",
		],
		"O": [
			" 1111 ",
			"11  11",
			"11  11",
			"11  11",
			"11  11",
			"11  11",
			" 1111 ",
		],
	}
	var word := ["S", "E", "N", "K", "O"]
	var ox := 13
	var oy := 15
	for idx in word.size():
		var rows: Array = glyphs[word[idx]]
		for ry_i in rows.size():
			var row_str: String = rows[ry_i]
			for rx_i in row_str.length():
				if row_str[rx_i] == "1":
					var px := ox + idx * 8 + rx_i
					var py := oy + ry_i
					var tc := gold_hi if ry_i <= 1 else (gold_mid if ry_i <= 4 else gold_dark)
					img.set_pixel(px, py, tc)

	return ImageTexture.create_from_image(img)


func _make_motor_sticker_texture() -> ImageTexture:
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var cx := 15.5
	var cy := 15.5
	var r_outer := 14.5
	var white := Color.html("#efede6")
	var white_dim := Color.html("#d6d3ca")
	var rim := Color.html("#15181e")
	var red := Color.html("#b53724")
	var green := Color.html("#317244")
	var dark_txt := Color.html("#282c34")

	for y in s:
		for x in s:
			var dx := float(x) + 0.5 - cx
			var dy := float(y) + 0.5 - cy
			var d := sqrt(dx * dx + dy * dy)
			if d > r_outer:
				img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var col := white if dy < 3.0 else white_dim
			if d > 13.0:
				col = rim
			elif d > 11.2 and dy < -2.0:
				col = green if dx < 0.0 else red
			elif absf(dy + 2.0) < 1.8 and absf(dx) < 6.0:
				col = dark_txt
			elif dy > 4.0 and dy < 7.0 and absf(dx) < 6.5:
				col = dark_txt if ((x + y) % 2 == 0) else white_dim
			img.set_pixel(x, y, col)

	return ImageTexture.create_from_image(img)


func _build(root: Node3D) -> void:
	var mats: Dictionary = _materials()

	# 1. Cụm đế ốp tường, hộp công tắc, cổ gật gù và 2 dây giật (tĩnh)
	var b_mount := Builder.new()
	b_mount.mats = mats
	_build_wall_bracket_and_neck(b_mount)
	_build_pull_cords(b_mount)
	root.add_child(b_mount.commit("WallMountAndCords"))

	# 2. Cụm đầu quạt FanHead đặt tại tâm lồng y=0.64, nghiêng xuống tilt_deg quanh +X
	var fan_head := Node3D.new()
	fan_head.name = "FanHead"
	fan_head.position = CAGE_CENTER
	fan_head.rotation = Vector3(deg_to_rad(tilt_deg), 0.0, 0.0)
	root.add_child(fan_head)

	var b_head := Builder.new()
	b_head.mats = mats
	_build_motor_housing(b_head)
	_build_guard_cage(b_head)
	_build_senko_center_badge(b_head)
	fan_head.add_child(b_head.commit("MotorAndCage"))

	# 3. Node con BladeRotor (3 cánh cam đỏ + chụp khóa trục) đúng trục nghiêng để Bước 4 xoay mượt quanh Z
	var rotor := Node3D.new()
	rotor.name = "BladeRotor"
	rotor.position = Vector3.ZERO
	rotor.rotation = Vector3.ZERO
	fan_head.add_child(rotor)

	var b_rotor := Builder.new()
	b_rotor.mats = mats
	_build_blade_rotor(b_rotor)
	rotor.add_child(b_rotor.commit("BladeRotorMesh"))


func _add_segment_box(
	b: Builder,
	key: String,
	pa: Vector3,
	pb: Vector3,
	width_u: float,
	height_v: float,
	lo: Color = Color.WHITE,
	hi: Color = Color.WHITE
) -> void:
	var d: Vector3 = pb - pa
	var seg_len: float = d.length()
	if seg_len < 0.0004:
		return
	var z_ax: Vector3 = d / seg_len
	var ref_up: Vector3 = Vector3.UP if absf(z_ax.y) < 0.96 else Vector3.BACK
	var x_ax: Vector3 = ref_up.cross(z_ax).normalized()
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), (pa + pb) * 0.5)
	b.box(key, xf, Vector3(width_u, height_v, seg_len), lo, hi, true)


func _add_x_cylinder(
	b: Builder,
	key: String,
	center: Vector3,
	radius: float,
	length_x: float,
	sides: int,
	lo: Color,
	hi: Color
) -> void:
	var bas := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
	var xf := Transform3D(bas, center - Vector3(length_x * 0.5, 0.0, 0.0))
	b.prism(key, xf, sides, radius, radius, length_x, lo, hi, true)
	var cap_n := Vector3.LEFT
	var cx: float = center.x - length_x * 0.5
	var c0 := Vector3(cx, center.y, center.z)
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := Vector3(cx, center.y + sin(a0) * radius, center.z + cos(a0) * radius)
		var p1 := Vector3(cx, center.y + sin(a1) * radius, center.z + cos(a1) * radius)
		b.tri(key, [c0, p1, p0], [cap_n, cap_n, cap_n], Builder.NO_UV, [lo, lo, lo])


func _build_wall_bracket_and_neck(b: Builder) -> void:
	var lo := Color(0.84, 0.85, 0.90)
	var hi := Color.WHITE

	# Tấm đế phẳng ốp tường bo gọn (z = -0.095 .. -0.083)
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.0, 0.488, -0.089)), Vector3(0.112, 0.128, 0.012), lo, hi, true)

	# 4 đệm vít nằm gọn bên trong 4 góc mặt đế ốp tường + đầu vít kim loại nhỏ
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var tx: float = sx * 0.044
			var ty: float = 0.488 + sy * 0.050
			b.box("nhua_den", Transform3D(Basis(), Vector3(tx, ty, -0.083)), Vector3(0.016, 0.016, 0.008), lo, hi, true)
			b.box("vit_kim_loai", Transform3D(Basis(), Vector3(tx, ty, -0.078)), Vector3(0.007, 0.007, 0.004), lo, hi, true)

	# Hộp công tắc chính (đáy phẳng nằm tại y = 0.420 để 2 dây giật buông từ mặt đáy)
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.0, 0.468, -0.038)), Vector3(0.072, 0.096, 0.090), lo, hi, true)
	# Mặt trước hộp công tắc
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.0, 0.488, 0.010)), Vector3(0.058, 0.056, 0.010), lo, hi, true)

	# Ngàm chữ U gọn ôm khớp cổ dưới ở mặt trước hộp công tắc (y = 0.506, z = 0.024)
	var lower_pivot := Vector3(0.0, 0.506, 0.024)
	for side_x in [-0.018, 0.018]:
		b.box("nhua_den", Transform3D(Basis(), Vector3(side_x, 0.506, 0.016)), Vector3(0.006, 0.032, 0.028), lo, hi, true)

	# 2 khuy lỗ dẫn dây nhỏ ở đáy hộp công tắc
	b.box("nhua_den", Transform3D(Basis(), Vector3(-0.007, 0.418, -0.012)), Vector3(0.009, 0.005, 0.009), lo, hi, true)
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.008, 0.418, 0.004)), Vector3(0.009, 0.005, 0.009), lo, hi, true)

	# Chốt trục ngang dưới & núm vặn khóa cổ bên hông trái (-X) giống ảnh IMG_5207
	_add_x_cylinder(b, "nhua_den", lower_pivot, 0.014, 0.044, 10, lo, hi)
	_add_x_cylinder(b, "nhua_den", lower_pivot + Vector3(-0.026, 0.0, 0.0), 0.012, 0.010, 8, lo, hi)

	# Điểm khớp bụng bầu mô-tơ sau khi quay FanHead(0, 0.64, 0.21) theo tilt_deg quanh +X
	var tilt_rad: float = deg_to_rad(tilt_deg)
	var motor_belly_local := Vector3(0.0, -0.054, -0.112)
	var upper_pivot: Vector3 = CAGE_CENTER + Basis(Vector3.RIGHT, tilt_rad) * motor_belly_local

	# Thanh cổ gật gù thanh thoát (0.026 x 0.024) lọt gọn giữa 2 má ngàm chữ U tới khớp bụng mô-tơ
	_add_segment_box(b, "nhua_den", lower_pivot, upper_pivot, 0.026, 0.024, lo, hi)
	_add_segment_box(b, "nhua_den", lower_pivot + Vector3(0.0, 0.008, -0.006), upper_pivot + Vector3(0.0, 0.006, -0.005), 0.016, 0.016, lo, hi)
	# Khớp gật gù trên dưới bụng bầu mô-tơ
	_add_x_cylinder(b, "nhua_den", upper_pivot, 0.019, 0.038, 10, lo, hi)
	_add_x_cylinder(b, "vit_kim_loai", upper_pivot, 0.006, 0.042, 8, lo, hi)


func _build_pull_cords(b: Builder) -> void:
	var lo := Color(0.86, 0.87, 0.92)
	var hi := Color.WHITE

	var cord_top_y := 0.420
	var cord_bottom_y := cord_top_y - cord_drop

	# Dây 1 (sau-trái): đầu khuy chạm đúng y = 0.0 tại mặc định cord_drop = 0.42
	_add_single_cord_and_teardrop(
		b,
		Vector3(-0.007, cord_top_y, -0.012),
		cord_bottom_y,
		deg_to_rad(14.0),
		0.0,
		lo,
		hi
	)

	# Dây 2 (trước-phải): hơi cao hơn ~9 mm và xoay góc nhẹ đúng ảnh IMG_5207
	_add_single_cord_and_teardrop(
		b,
		Vector3(0.008, cord_top_y, 0.004),
		cord_bottom_y + 0.009,
		deg_to_rad(-28.0),
		deg_to_rad(4.0),
		lo,
		hi
	)


func _add_single_cord_and_teardrop(
	b: Builder,
	top_pos: Vector3,
	bottom_tip_y: float,
	yaw_rad: float,
	tilt_z_rad: float,
	lo: Color,
	hi: Color
) -> void:
	var loop_h := 0.031
	var ring_xf := Transform3D(Basis(Vector3.UP, yaw_rad) * Basis(Vector3.FORWARD, tilt_z_rad), Vector3(top_pos.x, bottom_tip_y, top_pos.z))
	var knot_center: Vector3 = ring_xf * Vector3(0.0, loop_h + 0.0025, 0.0)
	var cord_end := Vector3(knot_center.x, knot_center.y + 0.002, knot_center.z)

	# Sợi dây mảnh 0.0028 u nối khít vào tâm cổ thắt nút
	_add_segment_box(b, "day_giat_den", top_pos, cord_end, 0.0028, 0.0028, lo, hi)

	# Cổ thắt nút nhựa trên đỉnh khuyên giọt nước
	b.box("day_giat_den", Transform3D(ring_xf.basis, knot_center), Vector3(0.0072, 0.0070, 0.0056), lo, hi, true)

	# Vòng khuyên giọt nước rỗng 14 đoạn khép kín (nhìn xuyên lỗ ở giữa)
	var segs := 14
	var pts: Array[Vector3] = []
	for i in segs:
		var t := TAU * float(i) / float(segs)
		var s := 0.5 - 0.5 * cos(t)
		var lx: float = sin(t) * (0.0098 * pow(maxf(0.04, 1.0 - s * 0.62), 0.72))
		var ly: float = 0.0020 + s * (loop_h - 0.0020)
		pts.append(ring_xf * Vector3(lx, ly, 0.0))

	for i in segs:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[(i + 1) % segs]
		_add_segment_box(b, "day_giat_den", p0, p1, 0.0034, 0.0036, lo, hi)


func _build_motor_housing(b: Builder) -> void:
	var lo := Color(0.84, 0.85, 0.90)
	var hi := Color.WHITE

	# Trục mô-tơ nằm dọc theo Z_local trong FanHead (từ -0.205 đến -0.040)
	var sides := 16
	var profile := [
		Vector2(-0.040, 0.034),
		Vector2(-0.046, 0.056),
		Vector2(-0.058, 0.059),
		Vector2(-0.120, 0.059),
		Vector2(-0.172, 0.057),
		Vector2(-0.190, 0.047),
		Vector2(-0.200, 0.030),
		Vector2(-0.205, 0.000),
	]

	for s_i in profile.size() - 1:
		var z0: float = profile[s_i].x
		var r0: float = profile[s_i].y
		var z1: float = profile[s_i + 1].x
		var r1: float = profile[s_i + 1].y
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p00 := Vector3(cos(a0) * r0, sin(a0) * r0, z0)
			var p01 := Vector3(cos(a1) * r0, sin(a1) * r0, z0)
			var p11 := Vector3(cos(a1) * r1, sin(a1) * r1, z1)
			var p10 := Vector3(cos(a0) * r1, sin(a0) * r1, z1)
			var am := (a0 + a1) * 0.5
			var dz := z1 - z0
			var dr := r1 - r0
			var n_rad := Vector3(cos(am), sin(am), 0.0)
			var n := Vector3(n_rad.x * (-dz), n_rad.y * (-dz), dr).normalized()
			if n.dot(n_rad) < 0.0 and absf(dz) > 0.001:
				n = -n
			if r1 <= 0.0005:
				b.tri("nhua_den", [p00, p01, p10], [n, n, n], Builder.NO_UV, [lo, lo, hi])
			else:
				b.quad("nhua_den", p00, p01, p11, p10, n, lo, hi)

	var center_front := Vector3(0.0, 0.0, -0.040)
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := Vector3(cos(a0) * 0.034, sin(a0) * 0.034, -0.040)
		var p1 := Vector3(cos(a1) * 0.034, sin(a1) * 0.034, -0.040)
		b.tri("nhua_den", [center_front, p0, p1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [hi, hi, hi])

	# Cổ nối nhỏ phía dưới bụng mô-tơ để gắn chặt với khớp gật gù
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.0, -0.056, -0.112)), Vector3(0.034, 0.018, 0.038), lo, hi, true)

	# Tem thông số tròn trắng nhỏ bên sườn trái (-X chếch xuống một chút) giống IMG_5206 & IMG_5207
	var r_st := 0.0600
	var a_min := deg_to_rad(180.0)
	var a_max := deg_to_rad(215.0)
	var z_min := -0.130
	var z_max := -0.098
	var grid_n := 4
	for iz in grid_n:
		var vz0 := float(iz) / float(grid_n)
		var vz1 := float(iz + 1) / float(grid_n)
		var zz0 := lerpf(z_min, z_max, vz0)
		var zz1 := lerpf(z_min, z_max, vz1)
		for ia in grid_n:
			var ua0 := float(ia) / float(grid_n)
			var ua1 := float(ia + 1) / float(grid_n)
			var aa0 := lerpf(a_min, a_max, ua0)
			var aa1 := lerpf(a_min, a_max, ua1)
			var q00 := Vector3(cos(aa0) * r_st, sin(aa0) * r_st, zz0)
			var q01 := Vector3(cos(aa1) * r_st, sin(aa1) * r_st, zz0)
			var q11 := Vector3(cos(aa1) * r_st, sin(aa1) * r_st, zz1)
			var q10 := Vector3(cos(aa0) * r_st, sin(aa0) * r_st, zz1)
			var qn := Vector3(cos((aa0 + aa1) * 0.5), sin((aa0 + aa1) * 0.5), 0.0).normalized()
			var uv00 := Vector2(vz0, ua0)
			var uv01 := Vector2(vz0, ua1)
			var uv11 := Vector2(vz1, ua1)
			var uv10 := Vector2(vz1, ua0)
			b.tri("tem_thong_so", [q00, q01, q11], [qn, qn, qn], [uv00, uv01, uv11], [Color.WHITE, Color.WHITE, Color.WHITE])
			b.tri("tem_thong_so", [q00, q11, q10], [qn, qn, qn], [uv00, uv11, uv10], [Color.WHITE, Color.WHITE, Color.WHITE])


func _front_cage_z(r: float, r_outer: float) -> float:
	var t := clampf((r - 0.050) / maxf(0.001, r_outer - 0.050), 0.0, 1.0)
	return 0.005 + 0.063 * pow(maxf(0.0, 1.0 - pow(t, 2.25)), 0.68)


func _rear_cage_z(r: float, r_outer: float) -> float:
	var t := clampf((r - 0.056) / maxf(0.001, r_outer - 0.056), 0.0, 1.0)
	return -0.048 + 0.042 * pow(t, 0.78)


func _add_cage_ring(b: Builder, radius: float, z_pos: float, thickness: float, segs: int, lo: Color, hi: Color) -> void:
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := Vector3(cos(a0) * radius, sin(a0) * radius, z_pos)
		var p1 := Vector3(cos(a1) * radius, sin(a1) * radius, z_pos)
		_add_segment_box(b, "nan_long_den", p0, p1, thickness, thickness, lo, hi)


func _build_guard_cage(b: Builder) -> void:
	var lo := Color(0.84, 0.85, 0.90)
	var hi := Color.WHITE
	var r_outer := cage_diameter * 0.5
	var rim_segs := 20

	# 1. Vành đai tròn khóa lồng ghép đa giác 20 đoạn ở z_local = 0.0 (mảnh gọn hơn)
	for i in rim_segs:
		var a0 := TAU * float(i) / float(rim_segs)
		var a1 := TAU * float(i + 1) / float(rim_segs)
		var p0 := Vector3(cos(a0) * r_outer, sin(a0) * r_outer, 0.0)
		var p1 := Vector3(cos(a1) * r_outer, sin(a1) * r_outer, 0.0)
		_add_segment_box(b, "nhua_den", p0, p1, 0.0055, 0.0115, lo, hi)
	# Khuy kẹp khóa lồng nhỏ ở mép dưới vành đai (6 giờ)
	b.box("nhua_den", Transform3D(Basis(), Vector3(0.0, -r_outer - 0.0015, 0.0)), Vector3(0.018, 0.009, 0.015), lo, hi, true)

	# 2. Lồng trước khum cầu: 20 nan hướng tâm mảnh + 7 vòng đồng tâm mảnh
	var front_ribs := 20
	var rib_steps := 5
	for i in front_ribs:
		var ang := TAU * float(i) / float(front_ribs)
		var c := cos(ang)
		var s := sin(ang)
		for k in rib_steps:
			var r0 := lerpf(0.050, r_outer - 0.002, float(k) / float(rib_steps))
			var r1 := lerpf(0.050, r_outer - 0.002, float(k + 1) / float(rib_steps))
			var p0 := Vector3(c * r0, s * r0, _front_cage_z(r0, r_outer))
			var p1 := Vector3(c * r1, s * r1, _front_cage_z(r1, r_outer))
			_add_segment_box(b, "nan_long_den", p0, p1, 0.0024, 0.0024, lo, hi)

	for frac in [0.16, 0.32, 0.48, 0.64, 0.78, 0.89, 0.96]:
		var rr := lerpf(0.050, r_outer - 0.002, frac)
		_add_cage_ring(b, rr, _front_cage_z(rr, r_outer), 0.0023, rim_segs, lo, hi)

	# 3. Lồng sau khum cầu: 16 nan hướng tâm mảnh + 5 vòng đồng tâm mảnh
	var rear_ribs := 16
	var rear_steps := 4
	for i in rear_ribs:
		var ang := TAU * float(i) / float(rear_ribs)
		var c := cos(ang)
		var s := sin(ang)
		for k in rear_steps:
			var r0 := lerpf(0.056, r_outer - 0.002, float(k) / float(rear_steps))
			var r1 := lerpf(0.056, r_outer - 0.002, float(k + 1) / float(rear_steps))
			var p0 := Vector3(c * r0, s * r0, _rear_cage_z(r0, r_outer))
			var p1 := Vector3(c * r1, s * r1, _rear_cage_z(r1, r_outer))
			_add_segment_box(b, "nan_long_den", p0, p1, 0.0024, 0.0024, lo, hi)

	for frac in [0.22, 0.44, 0.66, 0.84, 0.95]:
		var rr := lerpf(0.056, r_outer - 0.002, frac)
		_add_cage_ring(b, rr, _rear_cage_z(rr, r_outer), 0.0023, rim_segs, lo, hi)


func _build_senko_center_badge(b: Builder) -> void:
	var lo := Color(0.86, 0.87, 0.92)
	var hi := Color.WHITE

	# Vành đế tròn đen ở chính tâm lồng trước nơi các nan hội tụ (chống hở màu cam sau đĩa bầu dục)
	var collar_segs := 20
	var r_col := 0.052
	for i in collar_segs:
		var a0 := TAU * float(i) / float(collar_segs)
		var a1 := TAU * float(i + 1) / float(collar_segs)
		var p0 := Vector3(cos(a0) * r_col, sin(a0) * r_col, 0.064)
		var p1 := Vector3(cos(a1) * r_col, sin(a1) * r_col, 0.064)
		var p0f := Vector3(cos(a0) * (r_col * 0.94), sin(a0) * (r_col * 0.94), 0.069)
		var p1f := Vector3(cos(a1) * (r_col * 0.94), sin(a1) * (r_col * 0.94), 0.069)
		var am := (a0 + a1) * 0.5
		b.quad("nhua_den", p0, p1, p1f, p0f, Vector3(cos(am), sin(am), 0.3).normalized(), lo, hi)
		b.tri("nhua_den", [Vector3(0.0, 0.0, 0.064), p1, p0], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Builder.NO_UV, [lo, lo, lo])
		b.tri("nhua_den", [Vector3(0.0, 0.0, 0.069), p0f, p1f], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [hi, hi, hi])

	# Đĩa bầu dục nhựa đen bóng nổi phía trước có tem "SENKO" viền vàng cong phía dưới
	var segs := 20
	var rx := 0.053
	var ry := 0.042
	var z_back := 0.067
	var z_front := 0.077
	var z_face := 0.0785

	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var b0 := Vector3(cos(a0) * rx, sin(a0) * ry, z_back)
		var b1 := Vector3(cos(a1) * rx, sin(a1) * ry, z_back)
		var f0 := Vector3(cos(a0) * (rx * 0.94), sin(a0) * (ry * 0.94), z_front)
		var f1 := Vector3(cos(a1) * (rx * 0.94), sin(a1) * (ry * 0.94), z_front)
		var am := (a0 + a1) * 0.5
		var n_side := Vector3(cos(am), sin(am), 0.25).normalized()
		b.quad("nhua_den", b0, b1, f1, f0, n_side, lo, hi)

		var c_front := Vector3(0.0, 0.0, z_face)
		var p0 := Vector3(cos(a0) * (rx * 0.94), sin(a0) * (ry * 0.94), z_front)
		var p1 := Vector3(cos(a1) * (rx * 0.94), sin(a1) * (ry * 0.94), z_front)
		var uv_c := Vector2(0.5, 0.5)
		var uv0 := Vector2(0.5 + 0.455 * cos(a0), 0.5 - 0.455 * sin(a0))
		var uv1 := Vector2(0.5 + 0.455 * cos(a1), 0.5 - 0.455 * sin(a1))
		b.tri("tem_senko", [c_front, p0, p1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [uv_c, uv0, uv1], [Color.WHITE, Color.WHITE, Color.WHITE])


func _build_blade_rotor(b: Builder) -> void:
	var lo := Color(0.86, 0.84, 0.86)
	var hi := Color.WHITE

	# 1. Trụ tâm cánh màu cam đỏ lùi nhẹ về sau để không ló viền hồng qua sau đĩa SENKO (z_local = -0.026 .. +0.018)
	var sides := 16
	var hub_profile := [
		Vector2(-0.026, 0.056),
		Vector2(-0.002, 0.053),
		Vector2(0.018, 0.045),
		Vector2(0.018, 0.028),
	]
	for s_i in hub_profile.size() - 1:
		var z0: float = hub_profile[s_i].x
		var r0: float = hub_profile[s_i].y
		var z1: float = hub_profile[s_i + 1].x
		var r1: float = hub_profile[s_i + 1].y
		var u0: float = float(s_i) / float(hub_profile.size() - 1)
		var u1: float = float(s_i + 1) / float(hub_profile.size() - 1)
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p00 := Vector3(cos(a0) * r0, sin(a0) * r0, z0)
			var p01 := Vector3(cos(a1) * r0, sin(a1) * r0, z0)
			var p11 := Vector3(cos(a1) * r1, sin(a1) * r1, z1)
			var p10 := Vector3(cos(a0) * r1, sin(a0) * r1, z1)
			var am := (a0 + a1) * 0.5
			var n := Vector3(cos(am), sin(am), 0.2).normalized() if absf(z1 - z0) > 0.001 else Vector3.BACK
			var uv00 := Vector2(u0, 0.45)
			var uv01 := Vector2(u0, 0.65)
			var uv11 := Vector2(u1, 0.65)
			var uv10 := Vector2(u1, 0.45)
			b.tri("canh_cam_do", [p00, p01, p11], [n, n, n], [uv00, uv01, uv11], [Color.WHITE, Color.WHITE, Color.WHITE])
			b.tri("canh_cam_do", [p00, p11, p10], [n, n, n], [uv00, uv11, uv10], [Color.WHITE, Color.WHITE, Color.WHITE])

	# Đóng đáy trụ tâm cam phía sau (-Z)
	var c_rear := Vector3(0.0, 0.0, -0.026)
	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var p0 := Vector3(cos(a0) * 0.056, sin(a0) * 0.056, -0.026)
		var p1 := Vector3(cos(a1) * 0.056, sin(a1) * 0.056, -0.026)
		b.tri("canh_cam_do", [c_rear, p1, p0], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], [Vector2(0.05, 0.2), Vector2(0.15, 0.2), Vector2(0.15, 0.3)], [Color.WHITE, Color.WHITE, Color.WHITE])

	# 2. Chụp khóa cánh & hốc tâm màu đen ở chính tâm mặt trước trụ cam (giống IMG_5206)
	var cap_sides := 14
	var cap_z0 := 0.012
	var cap_z1 := 0.028
	var cap_r0 := 0.028
	var cap_r1 := 0.022
	for i in cap_sides:
		var a0 := TAU * float(i) / float(cap_sides)
		var a1 := TAU * float(i + 1) / float(cap_sides)
		var p00 := Vector3(cos(a0) * cap_r0, sin(a0) * cap_r0, cap_z0)
		var p01 := Vector3(cos(a1) * cap_r0, sin(a1) * cap_r0, cap_z0)
		var p11 := Vector3(cos(a1) * cap_r1, sin(a1) * cap_r1, cap_z1)
		var p10 := Vector3(cos(a0) * cap_r1, sin(a0) * cap_r1, cap_z1)
		var am := (a0 + a1) * 0.5
		var n := Vector3(cos(am), sin(am), 0.35).normalized()
		b.quad("nhua_den", p00, p01, p11, p10, n, lo, hi)
		b.tri("nhua_den", [Vector3(0.0, 0.0, cap_z1), p10, p11], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [hi, hi, hi])

	# 3. 3 Cánh tai voi bản rộng màu cam đỏ (góc lệch ban đầu 26°, 146°, 266°)
	var r_tip := cage_diameter * 0.5 - 0.025
	for b_idx in 3:
		var base_ang := deg_to_rad(26.0 + float(b_idx) * 120.0)
		_build_elephant_ear_blade(b, base_ang, 0.044, r_tip)


func _blade_point(r0: float, r1: float, u: float, v: float) -> Vector3:
	var r := lerpf(r0, r1, u)
	var envelope := sin(PI * pow(u, 0.72))
	var half_chord := 0.020 + 0.070 * pow(maxf(0.0, envelope), 0.78)
	var sweep := 0.020 * sin(PI * u) + 0.010 * u * u
	var tang := sweep + v * half_chord
	var pitch := deg_to_rad(lerpf(27.0, 19.0, u))
	var camber := 0.0055 * (1.0 - v * v) * envelope
	var axial := -0.006 + tang * sin(pitch) + camber
	var tang_proj := tang * cos(pitch)
	return Vector3(r, tang_proj, axial)


func _build_elephant_ear_blade(
	b: Builder,
	angle_rad: float,
	r0: float,
	r1: float
) -> void:
	var nu := 12
	var nv := 8
	var thickness := 0.0042
	var rot := Basis(Vector3.BACK, angle_rad)

	var front_grid := []
	var back_grid := []
	var uv_grid := []
	for iu in nu + 1:
		var u := float(iu) / float(nu)
		var f_row: Array[Vector3] = []
		var b_row: Array[Vector3] = []
		var uv_row: Array[Vector2] = []
		for iv in nv + 1:
			var vf := float(iv) / float(nv)
			var v := lerpf(-1.0, 1.0, vf)
			var p := _blade_point(r0, r1, u, v)
			var eps := 0.015
			var pu := _blade_point(r0, r1, minf(1.0, u + eps), v) - _blade_point(r0, r1, maxf(0.0, u - eps), v)
			var pv := _blade_point(r0, r1, u, minf(1.0, v + eps)) - _blade_point(r0, r1, u, maxf(-1.0, v - eps))
			var n_loc := pu.cross(pv).normalized()
			if n_loc.z < 0.0:
				n_loc = -n_loc
			var half_t := thickness * 0.5 * (0.45 + 0.55 * (1.0 - u * 0.35))
			f_row.append(rot * (p + n_loc * half_t))
			b_row.append(rot * (p - n_loc * half_t))
			uv_row.append(Vector2(u, vf))
		front_grid.append(f_row)
		back_grid.append(b_row)
		uv_grid.append(uv_row)

	for iu in nu:
		for iv in nv:
			var f00: Vector3 = front_grid[iu][iv]
			var f10: Vector3 = front_grid[iu + 1][iv]
			var f11: Vector3 = front_grid[iu + 1][iv + 1]
			var f01: Vector3 = front_grid[iu][iv + 1]
			var u00: Vector2 = uv_grid[iu][iv]
			var u10: Vector2 = uv_grid[iu + 1][iv]
			var u11: Vector2 = uv_grid[iu + 1][iv + 1]
			var u01: Vector2 = uv_grid[iu][iv + 1]
			var nf: Vector3 = (f10 - f00).cross(f01 - f00).normalized()
			if nf.dot(rot * Vector3.BACK) < 0.0:
				nf = -nf
			b.tri("canh_cam_do", [f00, f10, f11], [nf, nf, nf], [u00, u10, u11], [Color.WHITE, Color.WHITE, Color.WHITE])
			b.tri("canh_cam_do", [f00, f11, f01], [nf, nf, nf], [u00, u11, u01], [Color.WHITE, Color.WHITE, Color.WHITE])

			var bk00: Vector3 = back_grid[iu][iv]
			var bk10: Vector3 = back_grid[iu + 1][iv]
			var bk11: Vector3 = back_grid[iu + 1][iv + 1]
			var bk01: Vector3 = back_grid[iu][iv + 1]
			var nb: Vector3 = -nf
			b.tri("canh_cam_do", [bk00, bk11, bk10], [nb, nb, nb], [u00, u11, u10], [Color.WHITE, Color.WHITE, Color.WHITE])
			b.tri("canh_cam_do", [bk00, bk01, bk11], [nb, nb, nb], [u00, u01, u11], [Color.WHITE, Color.WHITE, Color.WHITE])

	# Khâu viền dày xung quanh cạnh cánh với UV chuẩn để không sọc trắng
	for iu in nu:
		for iv in [0, nv]:
			var fp0: Vector3 = front_grid[iu][iv]
			var fp1: Vector3 = front_grid[iu + 1][iv]
			var bp0: Vector3 = back_grid[iu][iv]
			var bp1: Vector3 = back_grid[iu + 1][iv]
			var u0: Vector2 = uv_grid[iu][iv]
			var u1: Vector2 = uv_grid[iu + 1][iv]
			var sign_n := -1.0 if iv == 0 else 1.0
			var ne: Vector3 = rot * Vector3(0.0, sign_n, 0.0)
			b.tri("canh_cam_do", [bp0, bp1, fp1], [ne, ne, ne], [u0, u1, u1], [Color.WHITE, Color.WHITE, Color.WHITE])
			b.tri("canh_cam_do", [bp0, fp1, fp0], [ne, ne, ne], [u0, u1, u0], [Color.WHITE, Color.WHITE, Color.WHITE])

	for iv in nv:
		var fp0: Vector3 = front_grid[nu][iv]
		var fp1: Vector3 = front_grid[nu][iv + 1]
		var bp0: Vector3 = back_grid[nu][iv]
		var bp1: Vector3 = back_grid[nu][iv + 1]
		var u0: Vector2 = uv_grid[nu][iv]
		var u1: Vector2 = uv_grid[nu][iv + 1]
		var ne_tip: Vector3 = rot * Vector3(1.0, 0.0, 0.0)
		b.tri("canh_cam_do", [bp0, bp1, fp1], [ne_tip, ne_tip, ne_tip], [u0, u1, u1], [Color.WHITE, Color.WHITE, Color.WHITE])
		b.tri("canh_cam_do", [bp0, fp1, fp0], [ne_tip, ne_tip, ne_tip], [u0, u1, u0], [Color.WHITE, Color.WHITE, Color.WHITE])
