@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Kệ Chân Inox + Bình Nước Uống Tinh Khiết 20L & 2 Ca Inox (tỉ lệ 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) đặt tại tâm mặt đáy 4 chân kệ tiếp đất (min_y = 0.0), vòi bấm hướng về +Z.
## Bám sát thực tế ảnh LiDAR kf_04_f00266.jpg, cls_f0255.jpg & cls_f0295.jpg:
## - Kệ inox tròn uốn cong (y = 0.0 .. 0.446 u): 4 chân ống inox choãi nhẹ có nút cao su đen chống trượt,
##   khay tầng dưới (y ≈ 0.14 u) gồm vành ngoài + 4 vòng dây đồng tâm + 2 thanh giằng, đặt 2 ca inox có quai
##   (1 ca ngửa rỗng lòng + 1 ca úp ngược), vòng đai đỡ đáy bình (y ≈ 0.358 u) + vành ôm thân bình (y ≈ 0.442 u).
## - Bình 20L nhựa xanh dương trong bóng cao (y = 0.360 .. 0.884 u, Ø ≈ 0.27 u), 3 nấc gân tăng cứng ngang,
##   vai thuôn lên cổ bình, màng co trắng + nắp niêm phong đỏ tươi trên đỉnh, tem nhãn Đani xanh đậm-trắng-đỏ
##   quanh giữa thân và vòi bấm lấy nước đỏ-trắng nhô ra phía +Z.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

@export var show_cups := true:
	set(v):
		show_cups = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-0.21, -0.21, 0.42, 0.42))


static func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _create_materials() -> Dictionary:
	var label_mat := StandardMaterial3D.new()
	label_mat.albedo_texture = _build_dani_label_texture()
	label_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	label_mat.texture_repeat = false
	label_mat.roughness = 0.34
	label_mat.metallic_specular = 0.45
	label_mat.cull_mode = BaseMaterial3D.CULL_BACK

	return {
		"inox": _smat(11, ["#7d8696", "#a8b2c2", "#d4dce8", "#f6f9ff"], {"rough": 0.25, "spec": 0.55, "bump": 0.02}),
		"cao_su_den": _smat(11, ["#12141a", "#1c2028", "#2a303b", "#3d4554"], {"rough": 0.85, "spec": 0.16, "bump": 0.04}),
		"nhua_xanh": _smat(11, ["#124e8c", "#1d74c4", "#3b9be8", "#7ccaff"], {"rough": 0.22, "spec": 0.52, "bump": 0.02}),
		"nap_do": _smat(11, ["#7a1418", "#b82228", "#e6393c", "#ff706a"], {"rough": 0.30, "spec": 0.46, "bump": 0.02}),
		"nhua_trang": _smat(11, ["#9aa2b0", "#c2cad6", "#e4eaf2", "#fcfdff"], {"rough": 0.36, "spec": 0.38, "bump": 0.02}),
		"tem_nhan": label_mat,
	}


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = _create_materials()

	_build_stainless_stand(b)
	if show_cups:
		_build_cups_on_tray(b)
	_build_water_jug(b)
	_build_jug_label(b)
	_build_water_tap(b)

	var mi := b.commit("KeBinhNuocUongInoxMesh", true)
	root.add_child(mi)


# =============================================================================
# 1. Kệ Inox Tròn Uốn Cong + Nút Cao Su Đen + Vỉ Vòng Đồng Tâm
# =============================================================================

func _build_stainless_stand(b: Builder) -> void:
	var leg_angles := [0.25 * PI, 0.75 * PI, 1.25 * PI, 1.75 * PI]

	# 4 chân ống inox uốn cong choãi nhẹ + vòng móc ôm vành trên y = 0.442 u (không tạo cục trụ thô)
	var leg_pts := [
		Vector2(0.188, 0.014),
		Vector2(0.187, 0.036),
		Vector2(0.176, 0.068),
		Vector2(0.160, 0.104),
		Vector2(0.152, 0.138),
		Vector2(0.151, 0.245),
		Vector2(0.149, 0.356),
		Vector2(0.157, 0.398),
		Vector2(0.159, 0.436),
		Vector2(0.154, 0.446),
		Vector2(0.149, 0.442),
	]
	for phi_raw in leg_angles:
		var phi := float(phi_raw)
		_sweep_planar_curve(
			b, "inox", phi, leg_pts, 0.0072, 8, false, true,
			Color(0.62, 0.67, 0.76), Color(0.90, 0.94, 0.99)
		)
		# Nút bọc cao su đen chống trượt bám khít nền y = 0.000 .. 0.030 u
		var fx: float = 0.188 * sin(phi)
		var fz: float = 0.188 * cos(phi)
		_lathe_profile(
			b, "cao_su_den", Vector3(fx, 0.0, fz),
			[
				[0.0, 0.0, Color(0.68, 0.72, 0.78), false],
				[0.0135, 0.0, Color(0.75, 0.78, 0.84), false],
				[0.0135, 0.007, Color(0.84, 0.86, 0.92), true],
				[0.0112, 0.025, Color(0.92, 0.94, 0.98), true],
				[0.0085, 0.030, Color(0.96, 0.98, 1.0), false],
				[0.0, 0.030, Color(0.96, 0.98, 1.0), false],
			],
			10
		)

	# Khay tầng dưới (y ≈ 0.140 u): vòng ngoài + 4 vòng dây đồng tâm + 2 thanh giằng chữ thập
	_torus_ring(b, "inox", Vector3(0.0, 0.140, 0.0), 0.151, 0.0055, 24, 8, Color(0.60, 0.65, 0.74), Color(0.88, 0.92, 0.98))
	for r_wire_raw in [0.122, 0.094, 0.066, 0.038]:
		var r_wire := float(r_wire_raw)
		_torus_ring(b, "inox", Vector3(0.0, 0.142, 0.0), r_wire, 0.0032, 24, 6, Color(0.58, 0.63, 0.72), Color(0.86, 0.90, 0.97))

	# 2 thanh giằng dưới khay ca (chéo 45° và 135° hàn thẳng vào 4 chân)
	for diag_raw in [0.25 * PI, 0.75 * PI]:
		var diag_phi := float(diag_raw)
		var dir := Vector3(sin(diag_phi), 0.0, cos(diag_phi))
		_straight_rod(b, "inox", -dir * 0.151 + Vector3(0.0, 0.136, 0.0), dir * 0.151 + Vector3(0.0, 0.136, 0.0), 0.0035, 6, Color(0.56, 0.61, 0.70), Color(0.84, 0.88, 0.95))

	# Vòng đai tròn đỡ đáy bình (y = 0.358 u) + 2 thanh ngang đỡ đáy bình (y = 0.355 u)
	_torus_ring(b, "inox", Vector3(0.0, 0.358, 0.0), 0.146, 0.0055, 24, 8, Color(0.60, 0.65, 0.74), Color(0.88, 0.92, 0.98))
	for diag_raw in [0.25 * PI, 0.75 * PI]:
		var diag_phi := float(diag_raw)
		var dir := Vector3(sin(diag_phi), 0.0, cos(diag_phi))
		_straight_rod(b, "inox", -dir * 0.146 + Vector3(0.0, 0.355, 0.0), dir * 0.146 + Vector3(0.0, 0.355, 0.0), 0.0040, 6, Color(0.56, 0.61, 0.70), Color(0.84, 0.88, 0.95))

	# Vành đai tròn ôm thân bình trên (y = 0.442 u)
	_torus_ring(b, "inox", Vector3(0.0, 0.442, 0.0), 0.152, 0.0052, 24, 8, Color(0.62, 0.67, 0.76), Color(0.90, 0.94, 0.99))


# =============================================================================
# 2. Hai Chiếc Ca Uống Nước Inox Trên Vỉ Tầng Dưới (1 ngửa + 1 úp ngược)
# =============================================================================

func _build_cups_on_tray(b: Builder) -> void:
	var tray_top_y := 0.1452
	# Ca 1: đặt ngửa phía trước-trái khay (lòng ca tối rõ chiều sâu, quai chếch trước-trái)
	_build_upright_cup(b, Vector3(-0.044, tray_top_y, 0.025), -0.40 * PI)
	# Ca 2: đặt úp ngược phía trước-phải khay (đáy bạc hướng lên trên, quai chếch trước-phải)
	_build_inverted_cup(b, Vector3(0.045, tray_top_y, 0.018), 0.42 * PI)


func _build_upright_cup(b: Builder, pos: Vector3, handle_phi: float) -> void:
	var prof := [
		[0.0, 0.0, Color(0.50, 0.55, 0.65), false],
		[0.0345, 0.0, Color(0.56, 0.61, 0.70), false],
		[0.0372, 0.004, Color(0.62, 0.67, 0.76), true],
		[0.0375, 0.068, Color(0.76, 0.81, 0.90), true],
		[0.0394, 0.073, Color(0.86, 0.90, 0.98), true],
		[0.0365, 0.075, Color(0.88, 0.92, 0.99), true],
		[0.0338, 0.072, Color(0.48, 0.52, 0.60), true],
		[0.0334, 0.005, Color(0.28, 0.32, 0.40), false],
		[0.0, 0.005, Color(0.24, 0.28, 0.36), false],
	]
	_lathe_profile(b, "inox", pos, prof, 14)
	_build_cup_handle(b, pos, handle_phi, 0.036, 0.016, 0.058)


func _build_inverted_cup(b: Builder, pos: Vector3, handle_phi: float) -> void:
	var prof := [
		[0.0, 0.003, Color(0.32, 0.36, 0.44), false],
		[0.0338, 0.003, Color(0.38, 0.42, 0.50), false],
		[0.0340, 0.069, Color(0.46, 0.50, 0.58), false],
		[0.0345, 0.0, Color(0.56, 0.61, 0.70), false],
		[0.0375, 0.0, Color(0.60, 0.65, 0.75), false],
		[0.0392, 0.003, Color(0.66, 0.71, 0.80), true],
		[0.0375, 0.008, Color(0.66, 0.71, 0.80), true],
		[0.0372, 0.071, Color(0.76, 0.81, 0.90), true],
		[0.0342, 0.075, Color(0.84, 0.88, 0.95), false],
		[0.0285, 0.075, Color(0.78, 0.82, 0.90), false],
		[0.0255, 0.073, Color(0.68, 0.73, 0.82), false],
		[0.0, 0.073, Color(0.72, 0.77, 0.86), false],
	]
	_lathe_profile(b, "inox", pos, prof, 14)
	_build_cup_handle(b, pos, handle_phi, 0.036, 0.017, 0.059)


func _build_cup_handle(b: Builder, cup_pos: Vector3, phi: float, wall_r: float, y_lo: float, y_hi: float) -> void:
	var ym := (y_lo + y_hi) * 0.5
	var handle_pts := [
		Vector2(wall_r - 0.002, y_hi),
		Vector2(wall_r + 0.016, y_hi + 0.002),
		Vector2(wall_r + 0.022, y_hi - 0.008),
		Vector2(wall_r + 0.022, ym),
		Vector2(wall_r + 0.021, y_lo + 0.008),
		Vector2(wall_r + 0.014, y_lo - 0.001),
		Vector2(wall_r - 0.002, y_lo + 0.001),
	]
	_sweep_planar_curve(
		b, "inox", phi, handle_pts, 0.0031, 6, false, true,
		Color(0.62, 0.67, 0.76), Color(0.90, 0.94, 0.99), cup_pos
	)


# =============================================================================
# 3. Bình Nước Tinh Khiết 20L (16 cạnh mượt, 3 nấc gân tăng cứng, nắp đỏ)
# =============================================================================

func _build_water_jug(b: Builder) -> void:
	# Thân bình nhựa xanh dương trong bóng cao (y = 0.360 .. 0.824 u)
	var jug_prof := [
		[0.0, 0.363, Color(0.50, 0.66, 0.90), false],
		[0.104, 0.360, Color(0.56, 0.72, 0.93), false],
		[0.125, 0.363, Color(0.64, 0.78, 0.96), true],
		[0.135, 0.376, Color(0.70, 0.84, 0.98), true],
		[0.135, 0.448, Color(0.76, 0.88, 0.99), true],
		# Nấc gân 1 (dưới nhãn)
		[0.127, 0.458, Color(0.52, 0.68, 0.92), true],
		[0.136, 0.468, Color(0.88, 0.96, 1.0), true],
		[0.128, 0.478, Color(0.54, 0.70, 0.93), true],
		# Eo gắn tem nhãn
		[0.134, 0.484, Color(0.76, 0.88, 0.99), true],
		[0.134, 0.606, Color(0.78, 0.89, 0.99), true],
		# Nấc gân 2 (trên nhãn)
		[0.126, 0.614, Color(0.52, 0.68, 0.92), true],
		[0.137, 0.626, Color(0.90, 0.97, 1.0), true],
		[0.126, 0.638, Color(0.54, 0.70, 0.93), true],
		# Vành thân trên & Nấc gân 3 (chuyển tiếp lên vai bình)
		[0.136, 0.648, Color(0.82, 0.92, 1.0), true],
		[0.135, 0.672, Color(0.84, 0.93, 1.0), true],
		[0.127, 0.682, Color(0.56, 0.72, 0.94), true],
		[0.136, 0.694, Color(0.90, 0.97, 1.0), true],
		# Vai bình bo tròn thuôn lên cổ
		[0.129, 0.716, Color(0.88, 0.95, 1.0), true],
		[0.114, 0.740, Color(0.90, 0.96, 1.0), true],
		[0.088, 0.762, Color(0.90, 0.96, 1.0), true],
		[0.060, 0.778, Color(0.84, 0.92, 0.99), true],
		[0.046, 0.788, Color(0.72, 0.84, 0.96), true],
		# Cổ bình + gờ cổ (r = 0.044 u khớp nắp đỏ 0.050 u)
		[0.044, 0.802, Color(0.76, 0.87, 0.98), false],
		[0.049, 0.805, Color(0.88, 0.94, 1.0), false],
		[0.044, 0.809, Color(0.76, 0.87, 0.98), false],
		[0.044, 0.824, Color(0.76, 0.87, 0.98), false],
		[0.0, 0.824, Color(0.76, 0.87, 0.98), false],
	]
	_lathe_profile(b, "nhua_xanh", Vector3.ZERO, jug_prof, 16)

	# Màng co niêm phong trắng ở chân cổ nắp (y = 0.806 .. 0.836 u, r = 0.0485 u)
	var collar_prof := [
		[0.0, 0.806, Color(0.80, 0.83, 0.88), false],
		[0.0480, 0.806, Color(0.84, 0.87, 0.92), false],
		[0.0488, 0.836, Color(0.94, 0.96, 1.0), false],
		[0.0, 0.836, Color(0.96, 0.98, 1.0), false],
	]
	_lathe_profile(b, "nhua_trang", Vector3.ZERO, collar_prof, 16)

	# Vành in đỏ mảnh ôm sát màng co trắng (không nhô khối vuông thô)
	_build_cyl_band(b, "nap_do", 0.0491, 0.816, 0.826, -0.32, 0.32, 4, Color(0.86, 0.84, 0.88), Color(0.98, 0.96, 0.98))

	# Nắp niêm phong màu đỏ tươi trên đỉnh cổ bình (y = 0.834 .. 0.884 u, r = 0.050 u)
	var cap_prof := [
		[0.0, 0.834, Color(0.76, 0.74, 0.78), false],
		[0.0500, 0.834, Color(0.86, 0.84, 0.88), false],
		[0.0500, 0.877, Color(0.96, 0.94, 0.96), true],
		[0.0455, 0.884, Color(1.0, 1.0, 1.0), false],
		[0.0270, 0.884, Color(0.96, 0.94, 0.96), false],
		[0.0225, 0.878, Color(0.80, 0.76, 0.80), false],
		[0.0, 0.878, Color(0.80, 0.76, 0.80), false],
	]
	_lathe_profile(b, "nap_do", Vector3.ZERO, cap_prof, 16)

	# Tai giật niêm phong mảnh gọn ở bên cổ nắp (+X/+Z)
	b.box("nap_do", Transform3D(Basis(Vector3.UP, 0.42), Vector3(0.050, 0.848, 0.018)), Vector3(0.007, 0.018, 0.004), Color(0.84, 0.82, 0.86), Color.WHITE, true)


# =============================================================================
# 4. Tem Nhãn "Đani" Xanh Đậm - Trắng - Chữ Đỏ (y = 0.486 .. 0.604 u)
# =============================================================================

func _build_jug_label(b: Builder) -> void:
	var sides := 16
	var r := 0.1356
	var y0 := 0.486
	var y1 := 0.604
	for i in sides:
		var u0 := float(i) / float(sides)
		var u1 := float(i + 1) / float(sides)
		var phi0 := (u0 - 0.5) * TAU
		var phi1 := (u1 - 0.5) * TAU
		var n0 := Vector3(sin(phi0), 0.0, cos(phi0))
		var n1 := Vector3(sin(phi1), 0.0, cos(phi1))
		var p00 := n0 * r + Vector3(0.0, y0, 0.0)
		var p10 := n1 * r + Vector3(0.0, y0, 0.0)
		var p11 := n1 * r + Vector3(0.0, y1, 0.0)
		var p01 := n0 * r + Vector3(0.0, y1, 0.0)
		var uv00 := Vector2(u0, 1.0)
		var uv10 := Vector2(u1, 1.0)
		var uv11 := Vector2(u1, 0.0)
		var uv01 := Vector2(u0, 0.0)
		b.tri("tem_nhan", [p00, p10, p11], [n0, n1, n1], [uv00, uv10, uv11], [Color.WHITE, Color.WHITE, Color.WHITE])
		b.tri("tem_nhan", [p00, p11, p01], [n0, n1, n0], [uv00, uv11, uv01], [Color.WHITE, Color.WHITE, Color.WHITE])


func _build_dani_label_texture() -> ImageTexture:
	var w := 160
	var h := 22
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var c_navy := Color.html("#0a2f66")
	var c_blue := Color.html("#134d96")
	var c_mid := Color.html("#1d6bc0")
	var c_cyan := Color.html("#3e9fe8")
	var c_ice := Color.html("#bfe6ff")
	var c_white := Color.html("#f8fbff")
	var c_red := Color.html("#de2228")

	for y in h:
		for x in w:
			var col := c_blue
			if y <= 1 or y >= h - 2:
				col = c_navy
			else:
				var fx := float(x) / float(w)
				var fy := float(y) / float(h)
				var wave := 0.50 + 0.14 * sin(fx * TAU + 0.5)
				var dist_w := absf(fy - wave)
				if dist_w < 0.16:
					col = c_cyan
				elif fy < wave:
					col = c_mid
				# Dải nền sáng lượn sóng cân đối hai bên quanh tâm x = 80 (+Z)
				var dx_front := absf(float(x - 80))
				if dx_front < 16.0 and y >= 4 and y <= 16:
					var curve_y := 10.0 + 1.1 * sin((float(x - 80) / 16.0) * PI * 0.5)
					var half_thick := 4.4 - dx_front * 0.19
					var d_band := absf(float(y) - curve_y)
					if d_band < half_thick:
						col = c_white if d_band < half_thick - 1.0 else c_ice
				# Khung thông tin nhỏ chỉ ở mặt sau (-Z quanh x = 0 / 159)
				if x <= 10 or x >= w - 11:
					if y >= 6 and y <= 15:
						col = c_cyan if (y % 2 == 0 and x % 2 == 0) else c_blue
			img.set_pixel(x, y, col)

	# Chữ pixel art "Đani" căn chính giữa tại x = 67..92 (tâm x = 80), tổng rộng 26px
	var glyphs := {
		"D": [
			"KKKK...",
			"K...K..",
			"K....K.",
			"KKK..K.",
			"K....K.",
			"K....K.",
			"K...K..",
			"KKKK...",
		],
		"a": [
			".RRR.",
			"....R",
			".RRRR",
			"R...R",
			"R...R",
			".RRRR",
		],
		"n": [
			"R.RR.",
			"RR..R",
			"R...R",
			"R...R",
			"R...R",
			"R...R",
		],
		"i": [
			"R",
			".",
			"R",
			"R",
			"R",
			"R",
			"R",
			"R",
		],
	}

	var draw_glyph := func(rows: Array, ox: int, oy: int, fg_map: Dictionary) -> void:
		for gy in rows.size():
			var line: String = rows[gy]
			for gx in line.length():
				var ch := line[gx]
				if ch == ".":
					continue
				for oy_s_raw in [-1, 0, 1]:
					var oy_s := int(oy_s_raw)
					for ox_s_raw in [-1, 0, 1]:
						var ox_s := int(ox_s_raw)
						var px: int = ox + gx + ox_s
						var py: int = oy + gy + oy_s
						if px >= 0 and px < w and py >= 0 and py < h:
							var cur := img.get_pixel(px, py)
							if cur != c_red and cur != c_navy:
								img.set_pixel(px, py, c_white)
		for gy in rows.size():
			var line: String = rows[gy]
			for gx in line.length():
				var ch := line[gx]
				if fg_map.has(ch):
					var px: int = ox + gx
					var py: int = oy + gy
					if px >= 0 and px < w and py >= 0 and py < h:
						img.set_pixel(px, py, fg_map[ch])

	draw_glyph.call(glyphs["D"], 69, 5, {"K": c_navy, "R": c_red})
	# Thanh ngang đỏ của chữ Đ
	img.set_pixel(69, 8, c_red)
	img.set_pixel(70, 8, c_red)
	img.set_pixel(71, 8, c_red)
	draw_glyph.call(glyphs["a"], 77, 7, {"R": c_red})
	draw_glyph.call(glyphs["n"], 83, 7, {"R": c_red})
	draw_glyph.call(glyphs["i"], 90, 5, {"R": c_red})

	# Dòng chữ phụ mảnh bên dưới Đani (y = 16)
	for x in range(69, 92):
		if x % 2 == 1:
			img.set_pixel(x, 16, c_white)

	return ImageTexture.create_from_image(img)


# =============================================================================
# 5. Vòi Bấm Lấy Nước Màu Đỏ - Trắng Hướng +Z (y ≈ 0.398 u)
# =============================================================================

func _build_water_tap(b: Builder) -> void:
	# Cổ ren trắng áp khít thành dưới bình tại z = +0.130 .. +0.145 u, y = 0.398 u
	_straight_rod(b, "nhua_trang", Vector3(0.0, 0.398, 0.130), Vector3(0.0, 0.398, 0.145), 0.017, 10, Color(0.76, 0.80, 0.86), Color(0.96, 0.98, 1.0), true)
	# Thân ống vòi trắng nhô ra trước z = +0.143 .. +0.172 u
	_straight_rod(b, "nhua_trang", Vector3(0.0, 0.398, 0.143), Vector3(0.0, 0.398, 0.172), 0.010, 10, Color(0.78, 0.82, 0.88), Color(0.98, 0.99, 1.0), true)
	# Đầu vòi xả hướng xuống (z = +0.166 u, y = 0.376 .. 0.402 u)
	_lathe_profile(
		b, "nhua_trang", Vector3(0.0, 0.376, 0.166),
		[
			[0.0, 0.0, Color(0.70, 0.74, 0.80), false],
			[0.0075, 0.0, Color(0.76, 0.80, 0.86), false],
			[0.0085, 0.022, Color(0.92, 0.95, 1.0), false],
			[0.0, 0.022, Color(0.96, 0.98, 1.0), false],
		],
		10
	)
	# Nắp chụp đỏ ôm liền trên cổ vòi trắng (z = +0.165 u, y = 0.402 .. 0.415 u)
	_lathe_profile(
		b, "nap_do", Vector3(0.0, 0.402, 0.165),
		[
			[0.0, 0.0, Color(0.80, 0.78, 0.82), false],
			[0.0105, 0.0, Color(0.86, 0.84, 0.88), false],
			[0.0105, 0.012, Color(0.96, 0.94, 0.96), true],
			[0.0085, 0.014, Color(1.0, 1.0, 1.0), false],
			[0.0, 0.014, Color(1.0, 1.0, 1.0), false],
		],
		10
	)
	# Cần gạt / nút bấm đỏ gắn liền cổ trục (y = 0.414 .. 0.423 u, nằm thấp dưới vành ôm 0.442 u)
	b.box("nap_do", Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0.0, 0.417, 0.167)), Vector3(0.024, 0.006, 0.024), Color(0.86, 0.84, 0.88), Color.WHITE, true)
	# Vòng chụp đỏ ở mũi trước vòi
	_straight_rod(b, "nap_do", Vector3(0.0, 0.398, 0.168), Vector3(0.0, 0.398, 0.174), 0.0105, 10, Color(0.84, 0.82, 0.86), Color.WHITE, true)


# =============================================================================
# 6. Tiện Ích Dựng Hình Khối Tròn Mượt (Smooth Normals + Auto-CW qua Builder.tri)
# =============================================================================

func _build_cyl_band(b: Builder, key: String, r: float, y0: float, y1: float, phi_start: float, phi_end: float, segs: int, lo: Color, hi: Color) -> void:
	for i in segs:
		var a0 := lerpf(phi_start, phi_end, float(i) / float(segs))
		var a1 := lerpf(phi_start, phi_end, float(i + 1) / float(segs))
		var n0 := Vector3(sin(a0), 0.0, cos(a0))
		var n1 := Vector3(sin(a1), 0.0, cos(a1))
		var p00 := n0 * r + Vector3(0.0, y0, 0.0)
		var p10 := n1 * r + Vector3(0.0, y0, 0.0)
		var p11 := n1 * r + Vector3(0.0, y1, 0.0)
		var p01 := n0 * r + Vector3(0.0, y1, 0.0)
		b.tri(key, [p00, p10, p11], [n0, n1, n1], Builder.NO_UV, [lo, lo, hi])
		b.tri(key, [p00, p11, p01], [n0, n1, n0], Builder.NO_UV, [lo, hi, hi])


func _lathe_profile(b: Builder, key: String, origin: Vector3, prof: Array, sides: int) -> void:
	var n_pts := prof.size()
	if n_pts < 2:
		return

	var seg_n: Array = []
	for k in n_pts - 1:
		var r0: float = prof[k][0]
		var y0: float = prof[k][1]
		var r1: float = prof[k + 1][0]
		var y1: float = prof[k + 1][1]
		var dr := r1 - r0
		var dy := y1 - y0
		var len2 := dr * dr + dy * dy
		if len2 < 1e-10:
			seg_n.append(Vector2(1.0, 0.0))
		else:
			seg_n.append(Vector2(dy, -dr).normalized())

	for k in n_pts - 1:
		var r0: float = prof[k][0]
		var y0: float = prof[k][1]
		var c0: Color = prof[k][2]
		var sm0: bool = prof[k][3]
		var r1: float = prof[k + 1][0]
		var y1: float = prof[k + 1][1]
		var c1: Color = prof[k + 1][2]
		var sm1: bool = prof[k + 1][3]

		if absf(r1 - r0) < 1e-6 and absf(y1 - y0) < 1e-6:
			continue

		var n2d_0: Vector2 = seg_n[k]
		if sm0 and k > 0 and r0 > 1e-5:
			var sum0: Vector2 = seg_n[k - 1] + seg_n[k]
			if sum0.length_squared() > 1e-6:
				n2d_0 = sum0.normalized()

		var n2d_1: Vector2 = seg_n[k]
		if sm1 and k + 1 < seg_n.size() and r1 > 1e-5:
			var sum1: Vector2 = seg_n[k] + seg_n[k + 1]
			if sum1.length_squared() > 1e-6:
				n2d_1 = sum1.normalized()

		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var s0 := sin(a0)
			var q0 := cos(a0)
			var s1 := sin(a1)
			var q1 := cos(a1)

			var p00 := origin + Vector3(r0 * s0, y0, r0 * q0)
			var p01 := origin + Vector3(r0 * s1, y0, r0 * q1)
			var p10 := origin + Vector3(r1 * s0, y1, r1 * q0)
			var p11 := origin + Vector3(r1 * s1, y1, r1 * q1)

			var n00 := Vector3(n2d_0.x * s0, n2d_0.y, n2d_0.x * q0).normalized()
			var n01 := Vector3(n2d_0.x * s1, n2d_0.y, n2d_0.x * q1).normalized()
			var n10 := Vector3(n2d_1.x * s0, n2d_1.y, n2d_1.x * q0).normalized()
			var n11 := Vector3(n2d_1.x * s1, n2d_1.y, n2d_1.x * q1).normalized()

			if r0 <= 1e-5:
				var np := Vector3(0.0, n2d_0.y, 0.0).normalized()
				if np.length_squared() < 0.5:
					np = n10
				b.tri(key, [p00, p10, p11], [np, n10, n11], Builder.NO_UV, [c0, c1, c1])
			elif r1 <= 1e-5:
				var np := Vector3(0.0, n2d_1.y, 0.0).normalized()
				if np.length_squared() < 0.5:
					np = n00
				b.tri(key, [p00, p01, p10], [n00, n01, np], Builder.NO_UV, [c0, c0, c1])
			else:
				b.tri(key, [p00, p01, p11], [n00, n01, n11], Builder.NO_UV, [c0, c0, c1])
				b.tri(key, [p00, p11, p10], [n00, n11, n10], Builder.NO_UV, [c0, c1, c1])


func _torus_ring(b: Builder, key: String, center: Vector3, ring_r: float, tube_r: float, ring_segs: int, tube_segs: int, lo: Color, hi: Color) -> void:
	for i in ring_segs:
		var t0 := TAU * float(i) / float(ring_segs)
		var t1 := TAU * float(i + 1) / float(ring_segs)
		var u0 := Vector3(sin(t0), 0.0, cos(t0))
		var u1 := Vector3(sin(t1), 0.0, cos(t1))

		for j in tube_segs:
			var a0 := TAU * float(j) / float(tube_segs)
			var a1 := TAU * float(j + 1) / float(tube_segs)
			var ca0 := cos(a0)
			var sa0 := sin(a0)
			var ca1 := cos(a1)
			var sa1 := sin(a1)

			var c0 := lo.lerp(hi, sa0 * 0.5 + 0.5)
			var c1 := lo.lerp(hi, sa1 * 0.5 + 0.5)

			var n00 := (u0 * ca0 + Vector3.UP * sa0).normalized()
			var n10 := (u1 * ca0 + Vector3.UP * sa0).normalized()
			var n11 := (u1 * ca1 + Vector3.UP * sa1).normalized()
			var n01 := (u0 * ca1 + Vector3.UP * sa1).normalized()

			var p00 := center + u0 * (ring_r + ca0 * tube_r) + Vector3.UP * (sa0 * tube_r)
			var p10 := center + u1 * (ring_r + ca0 * tube_r) + Vector3.UP * (sa0 * tube_r)
			var p11 := center + u1 * (ring_r + ca1 * tube_r) + Vector3.UP * (sa1 * tube_r)
			var p01 := center + u0 * (ring_r + ca1 * tube_r) + Vector3.UP * (sa1 * tube_r)

			b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
			b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])


func _sweep_planar_curve(b: Builder, key: String, phi: float, pts: Array, tube_r: float, sides: int, cap_start: bool, cap_end: bool, lo: Color, hi: Color, offset: Vector3 = Vector3.ZERO) -> void:
	if pts.size() < 2:
		return
	var r_dir := Vector3(sin(phi), 0.0, cos(phi))
	var side_dir := Vector3(cos(phi), 0.0, -sin(phi))

	var frames: Array = []
	for k in pts.size():
		var p2: Vector2 = pts[k]
		var tang2: Vector2
		if k == 0:
			tang2 = (pts[1] - pts[0]).normalized()
		elif k == pts.size() - 1:
			tang2 = (pts[k] - pts[k - 1]).normalized()
		else:
			var t_prev: Vector2 = (pts[k] - pts[k - 1]).normalized()
			var t_next: Vector2 = (pts[k + 1] - pts[k]).normalized()
			tang2 = (t_prev + t_next).normalized()
			if tang2.length_squared() < 1e-6:
				tang2 = t_next
		var tang3 := (r_dir * tang2.x + Vector3.UP * tang2.y).normalized()
		var n_in_plane := side_dir.cross(tang3).normalized()
		var pos3 := offset + r_dir * p2.x + Vector3.UP * p2.y
		frames.append([pos3, tang3, n_in_plane])

	for k in frames.size() - 1:
		var f0: Array = frames[k]
		var f1: Array = frames[k + 1]
		var c_pos0: Vector3 = f0[0]
		var n_a0: Vector3 = f0[2]
		var c_pos1: Vector3 = f1[0]
		var n_a1: Vector3 = f1[2]

		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var n00 := (n_a0 * cos(a0) + side_dir * sin(a0)).normalized()
			var n01 := (n_a0 * cos(a1) + side_dir * sin(a1)).normalized()
			var n10 := (n_a1 * cos(a0) + side_dir * sin(a0)).normalized()
			var n11 := (n_a1 * cos(a1) + side_dir * sin(a1)).normalized()

			var p00 := c_pos0 + n00 * tube_r
			var p01 := c_pos0 + n01 * tube_r
			var p10 := c_pos1 + n10 * tube_r
			var p11 := c_pos1 + n11 * tube_r

			var col00 := lo.lerp(hi, n00.y * 0.5 + 0.5)
			var col01 := lo.lerp(hi, n01.y * 0.5 + 0.5)
			var col10 := lo.lerp(hi, n10.y * 0.5 + 0.5)
			var col11 := lo.lerp(hi, n11.y * 0.5 + 0.5)

			b.tri(key, [p00, p01, p11], [n00, n01, n11], Builder.NO_UV, [col00, col01, col11])
			b.tri(key, [p00, p11, p10], [n00, n11, n10], Builder.NO_UV, [col00, col11, col10])

	if cap_start:
		var fs: Array = frames[0]
		var cp: Vector3 = fs[0]
		var cn: Vector3 = -fs[1]
		var na: Vector3 = fs[2]
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p0 := cp + (na * cos(a0) + side_dir * sin(a0)) * tube_r
			var p1 := cp + (na * cos(a1) + side_dir * sin(a1)) * tube_r
			b.tri(key, [cp, p1, p0], [cn, cn, cn], Builder.NO_UV, [hi, hi, hi])

	if cap_end:
		var fe: Array = frames[frames.size() - 1]
		var cp: Vector3 = fe[0]
		var cn: Vector3 = fe[1]
		var na: Vector3 = fe[2]
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var p0 := cp + (na * cos(a0) + side_dir * sin(a0)) * tube_r
			var p1 := cp + (na * cos(a1) + side_dir * sin(a1)) * tube_r
			b.tri(key, [cp, p0, p1], [cn, cn, cn], Builder.NO_UV, [hi, hi, hi])


func _straight_rod(b: Builder, key: String, a: Vector3, c_end: Vector3, tube_r: float, sides: int, lo: Color, hi: Color, capped: bool = false) -> void:
	var tang := (c_end - a).normalized()
	var ref := Vector3.UP if absf(tang.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var side_u := tang.cross(ref).normalized()
	var side_v := side_u.cross(tang).normalized()

	for i in sides:
		var ang0 := TAU * float(i) / float(sides)
		var ang1 := TAU * float(i + 1) / float(sides)
		var n0 := (side_u * cos(ang0) + side_v * sin(ang0)).normalized()
		var n1 := (side_u * cos(ang1) + side_v * sin(ang1)).normalized()

		var p00 := a + n0 * tube_r
		var p01 := a + n1 * tube_r
		var p10 := c_end + n0 * tube_r
		var p11 := c_end + n1 * tube_r

		var col0 := lo.lerp(hi, n0.y * 0.5 + 0.5)
		var col1 := lo.lerp(hi, n1.y * 0.5 + 0.5)

		b.tri(key, [p00, p01, p11], [n0, n1, n1], Builder.NO_UV, [col0, col1, col1])
		b.tri(key, [p00, p11, p10], [n0, n1, n0], Builder.NO_UV, [col0, col1, col0])

		if capped:
			b.tri(key, [a, p01, p00], [-tang, -tang, -tang], Builder.NO_UV, [col0, col1, col0])
			b.tri(key, [c_end, p10, p11], [tang, tang, tang], Builder.NO_UV, [col0, col0, col1])
