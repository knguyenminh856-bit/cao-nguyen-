@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Dải Viền Cây Chuỗi Ngọc Vàng Xanh & Thảm Cỏ Lạc Bồn Hoa (tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5325.jpg, IMG_5323.jpg, IMG_5311.jpg, IMG_5330.jpg, IMG_5391.jpg.
## Hợp đồng: 1 u = 1 m = 32 texels, lọc Nearest, Origin (0,0,0) tại tâm mặt đáy tiếp đất (min_y = 0.0), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.80, 3.20, 0.05) var length_x: float = 1.60:
	set(v):
		length_x = clampf(v, 0.80, 3.20)
		_queue()

@export_range(0.32, 0.90, 0.02) var depth_z: float = 0.52:
	set(v):
		depth_z = clampf(v, 0.32, 0.90)
		_queue()

@export_range(0.22, 0.65, 0.02) var hedge_height: float = 0.38:
	set(v):
		hedge_height = clampf(v, 0.22, 0.65)
		_queue()

@export_range(0.06, 0.24, 0.01) var groundcover_height: float = 0.14:
	set(v):
		groundcover_height = clampf(v, 0.06, 0.24)
		_queue()

@export var seed_val: int = 5325:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var local_rect := Rect2(-length_x * 0.5, -depth_z * 0.5, length_x, depth_z)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


## Sinh texture 16x16 pixel-art hoa cỏ lạc 5 cánh vàng tươi (Arachis pintoi) theo đúng 4-tone SPEC_ITEMS.json.
func _make_peanut_flower_image() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_amber := Color.html("#8c5818")
	var c_gold_lo := Color.html("#bd821e")
	var c_gold_mid := Color.html("#e6b129")
	var c_gold_hi := Color.html("#ffe054")
	var c_calyx := Color.html("#224829")

	var center := Vector2(7.5, 7.5)
	for y: int in range(16):
		for x: int in range(16):
			var p := Vector2(float(x), float(y)) - center
			var r: float = p.length()
			if r > 6.8:
				continue
			var ang: float = atan2(p.y, p.x)
			# Dáng hoa 5 cánh nhỏ khía nhẹ đặc trưng của hoa cỏ lạc
			var petal_wave: float = cos(ang * 5.0 - 0.35)
			var max_r: float = 4.9 + 1.55 * petal_wave
			if r <= 1.45:
				img.set_pixel(x, y, c_amber if r < 0.95 else c_gold_lo)
			elif r <= max_r:
				var f: float = clampf((r - 1.4) / maxf(1.0, max_r - 1.4), 0.0, 1.0)
				var col: Color = c_gold_lo
				if f > 0.72 and p.y <= 1.5:
					col = c_gold_hi
				elif f > 0.35:
					col = c_gold_mid
				else:
					col = c_gold_lo
				img.set_pixel(x, y, col)
			elif r <= max_r + 0.75 and petal_wave < -0.15:
				img.set_pixel(x, y, c_calyx)
	return img


## Dựng dải nền đất mùn ẩm bó sát mặt đất (y = 0.000 .. ~0.036m), mặt đáy phẳng kín 100% Vector3.DOWN.
func _build_soil_bed(b: Variant, half_x: float, half_z: float, rng: RandomNumberGenerator) -> void:
	var bed_hx: float = maxf(0.18, half_x - 0.035)
	var bed_hz: float = maxf(0.10, half_z - 0.025)
	var top_inset: float = 0.030
	var segs_x: int = maxi(4, int(roundf(length_x / 0.26)))

	var lo_soil := Color(0.68, 0.64, 0.66)
	var hi_soil := Color(0.95, 0.92, 0.88)

	var bot_front: Array[Vector3] = []
	var bot_back: Array[Vector3] = []
	var top_front: Array[Vector3] = []
	var top_back: Array[Vector3] = []
	var top_mid: Array[Vector3] = []

	for i: int in range(segs_x + 1):
		var t: float = float(i) / float(segs_x)
		var x_bot: float = lerpf(-bed_hx, bed_hx, t)
		var x_top: float = lerpf(-(bed_hx - top_inset), bed_hx - top_inset, t)
		var undul: float = sin(t * PI * 3.0 + 0.4) * 0.004 + rng.randf_range(-0.003, 0.003)
		var h_edge: float = clampf(0.024 + undul, 0.018, 0.032)
		var h_crown: float = clampf(0.036 + undul * 1.1, 0.028, 0.044)

		bot_front.append(Vector3(x_bot, 0.0, bed_hz))
		bot_back.append(Vector3(x_bot, 0.0, -bed_hz))
		top_front.append(Vector3(x_top, h_edge, bed_hz - top_inset))
		top_back.append(Vector3(x_top, h_edge, -(bed_hz - top_inset)))
		top_mid.append(Vector3(x_top, h_crown, 0.03 * bed_hz))

	for i: int in range(segs_x):
		# Mặt đáy tiếp đất phẳng hoàn toàn tại y = 0.000 (kín 100% khi soi góc -8°)
		b.quad("soil_dark", bot_front[i], bot_back[i], bot_back[i + 1], bot_front[i + 1], Vector3.DOWN, lo_soil, lo_soil)
		# Sườn vát trước (+Z) và sườn vát sau (-Z)
		var n_f: Vector3 = Vector3(0.0, 0.55, 0.835).normalized()
		var n_b: Vector3 = Vector3(0.0, 0.55, -0.835).normalized()
		b.quad("soil_dark", bot_front[i], bot_front[i + 1], top_front[i + 1], top_front[i], n_f, lo_soil, hi_soil)
		b.quad("soil_dark", bot_back[i + 1], bot_back[i], top_back[i], top_back[i + 1], n_b, lo_soil, hi_soil)
		# Hai dải mặt đất khum nhẹ trên đỉnh luống
		var n_tf: Vector3 = Vector3(0.0, 0.99, 0.14).normalized()
		var n_tb: Vector3 = Vector3(0.0, 0.99, -0.14).normalized()
		b.quad("soil_dark", top_front[i], top_front[i + 1], top_mid[i + 1], top_mid[i], n_tf, hi_soil, hi_soil)
		b.quad("soil_dark", top_mid[i], top_mid[i + 1], top_back[i + 1], top_back[i], n_tb, hi_soil, hi_soil)

	# Khóa kín hai đầu trái (-X) và phải (+X) của mô đất
	var n_l: Vector3 = Vector3(-0.82, 0.57, 0.0).normalized()
	b.quad("soil_dark", bot_back[0], bot_front[0], top_front[0], top_back[0], n_l, lo_soil, hi_soil)
	b.tri("soil_dark", [top_front[0], top_mid[0], top_back[0]], [n_l, n_l, n_l], Builder.NO_UV, [hi_soil, hi_soil, hi_soil])

	var last: int = segs_x
	var n_r: Vector3 = Vector3(0.82, 0.57, 0.0).normalized()
	b.quad("soil_dark", bot_front[last], bot_back[last], top_back[last], top_front[last], n_r, lo_soil, hi_soil)
	b.tri("soil_dark", [top_back[last], top_mid[last], top_front[last]], [n_r, n_r, n_r], Builder.NO_UV, [hi_soil, hi_soil, hi_soil])

	# Điểm vài cục đất đỏ bazan / viên đá nhỏ bám nửa chìm trên mặt đất bồn (tự nhiên như IMG_5325)
	var clod_count: int = maxi(4, int(roundf(length_x * 4.0)))
	for c_i: int in range(clod_count):
		var cx: float = rng.randf_range(-bed_hx * 0.85, bed_hx * 0.85)
		var cz: float = rng.randf_range(-bed_hz * 0.78, bed_hz * 0.78)
		var cw: float = rng.randf_range(0.032, 0.068)
		var ch: float = rng.randf_range(0.016, 0.030)
		var cd: float = rng.randf_range(0.028, 0.058)
		var yaw_c: float = rng.randf() * TAU
		var mat_c: String = "soil_basalt_red" if c_i % 3 != 0 else "pot_cement_aged"
		var tint_lo: Color = Color(0.55, 0.50, 0.48) if mat_c == "pot_cement_aged" else Color(0.72, 0.66, 0.64)
		var tint_hi: Color = Color(0.76, 0.73, 0.68) if mat_c == "pot_cement_aged" else Color(0.94, 0.88, 0.84)
		var xf_c := Transform3D(Basis(Vector3.UP, yaw_c), Vector3(cx, ch * 0.5 + 0.012, cz))
		b.box(mat_c, xf_c, Vector3(cw, ch, cd), tint_lo, tint_hi, true)


## Dựng các cụm cành gốc gỗ nhỏ của cây Chuỗi ngọc cắm thẳng từ y = 0.0 lên nâng tán lá.
func _build_hedge_stems(b: Variant, half_x: float, hedge_z_center: float, rng: RandomNumberGenerator) -> void:
	var stem_groups: int = maxi(4, int(roundf(length_x / 0.23)))
	var lo_stem := Color(0.58, 0.52, 0.50)
	var hi_stem := Color(0.88, 0.82, 0.76)

	for g_i: int in range(stem_groups):
		var t: float = (float(g_i) + 0.5) / float(stem_groups)
		var gx: float = lerpf(-half_x * 0.84, half_x * 0.84, t) + rng.randf_range(-0.025, 0.025)
		var gz: float = hedge_z_center + rng.randf_range(-0.045, 0.045)
		var shoots: int = 3
		for s_i: int in range(shoots):
			var ang: float = TAU * float(s_i) / float(shoots) + rng.randf_range(-0.45, 0.45)
			var lean: float = rng.randf_range(0.032, 0.072)
			var top_y: float = hedge_height * rng.randf_range(0.54, 0.74)
			var p0 := Vector3(gx + cos(ang) * 0.014, 0.0, gz + sin(ang) * 0.014)
			var p1 := Vector3(gx + cos(ang) * lean * 0.48, top_y * 0.50, gz + sin(ang) * lean * 0.48)
			var p2 := Vector3(gx + cos(ang) * lean, top_y, gz + sin(ang) * lean)
			FloraPalette.add_branch_chain(
				b,
				"bark_thuja_redbrown",
				[p0, p1, p2],
				[0.011, 0.008, 0.0045],
				5,
				lo_stem,
				hi_stem,
				true,
				true
			)


## Helper thêm 1 tấm cụm lá pixel-art tĩnh có kẹp cứng AABB chuẩn kích thước mục tiêu & màu ACES-safe.
func _add_clamped_leaf_card(
	b: Variant,
	mat_key: String,
	pos: Vector3,
	yaw: float,
	pitch: float,
	card_w: float,
	card_h: float,
	volume_center: Vector3,
	out_n: Vector3,
	col_lo: Color,
	col_hi: Color,
	min_b: Vector3,
	max_b: Vector3,
	rng: RandomNumberGenerator
) -> void:
	var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
	var right_ax: Vector3 = Vector3.UP.cross(fwd)
	if right_ax.length_squared() < 1e-5:
		right_ax = Vector3(cos(yaw), 0.0, -sin(yaw))
	right_ax = right_ax.normalized()
	var up_ax: Vector3 = fwd.cross(right_ax).normalized()
	var bas := Basis(right_ax, up_ax, fwd)

	var hw: float = card_w * 0.5
	var hh: float = card_h * 0.5
	var cell: int = rng.randi_range(0, 7)
	var u0: float = float(cell) / 8.0
	var u1: float = float(cell + 1) / 8.0
	var flip_u: bool = rng.randf() < 0.5
	var ua: float = u1 if flip_u else u0
	var ub: float = u0 if flip_u else u1

	var corners: Array[Vector3] = [
		Vector3(-hw, -hh, 0.0),
		Vector3(hw, -hh, 0.0),
		Vector3(hw, hh, 0.0),
		Vector3(-hw, hh, 0.0),
	]
	var uvs: Array[Vector2] = [
		Vector2(ua, 1.0),
		Vector2(ub, 1.0),
		Vector2(ub, 0.0),
		Vector2(ua, 0.0),
	]

	var pts: Array[Vector3] = []
	var nrms: Array[Vector3] = []
	var cols: Array[Color] = []

	for k: int in range(4):
		var q: Vector3 = pos + bas * corners[k]
		q.x = clampf(q.x, min_b.x, max_b.x)
		q.y = clampf(q.y, min_b.y, max_b.y)
		q.z = clampf(q.z, min_b.z, max_b.z)
		pts.append(q)

		var rel: Vector3 = q - volume_center
		var rn: Vector3 = rel.normalized() if rel.length_squared() > 1e-6 else out_n
		var vn: Vector3 = (out_n * 0.84 + rn * 0.16).normalized()
		nrms.append(vn)
		var is_top_v: bool = (k >= 2)
		cols.append(col_hi if is_top_v else col_lo)

	b.tri(mat_key, [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
	b.tri(mat_key, [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


## Dựng dải bụi Chuỗi Ngọc cắt tỉa vuông bo mềm (lá vàng chanh - xanh cốm) ở hàng trước (+Z).
func _build_golden_hedge(b: Variant, half_x: float, half_z: float, rng: RandomNumberGenerator) -> void:
	# Hàng Chuỗi ngọc chiếm nửa trước (+Z) của dải viền: z từ -0.055m đến +half_z (0.26m)
	var hz_min: float = -half_z * 0.22
	var hz_max: float = half_z
	var hedge_zc: float = (hz_min + hz_max) * 0.5
	var hedge_half_d: float = (hz_max - hz_min) * 0.5
	var min_b := Vector3(-half_x, 0.025, hz_min - 0.015)
	var max_b := Vector3(half_x, hedge_height, hz_max)

	# 1. Lõi tán xanh đậm bên trong giúp nhìn xuyên từ mọi góc đều đặc kín, không thủng sáng
	var core_n: int = maxi(18, int(roundf(length_x * 22.0)))
	for i: int in range(core_n):
		var t: float = (float(i) + 0.5) / float(core_n)
		var px: float = lerpf(-half_x * 0.90, half_x * 0.90, t) + rng.randf_range(-0.025, 0.025)
		var py: float = rng.randf_range(0.08, hedge_height * 0.78)
		var pz: float = hedge_zc + rng.randf_range(-hedge_half_d * 0.45, hedge_half_d * 0.45)
		var spine := Vector3(px, hedge_height * 0.45, hedge_zc)
		var out_n: Vector3 = Vector3(0.0, 0.55, (pz - hedge_zc) * 4.0).normalized()
		var core_lo := Color(0.36, 0.46, 0.40)
		var core_hi := Color(0.54, 0.62, 0.50)
		var yaw0: float = rng.randf() * TAU
		_add_clamped_leaf_card(b, "shrub_trimmed", Vector3(px, py, pz), yaw0, deg_to_rad(14.0), 0.19, 0.18, spine, out_n, core_lo, core_hi, min_b, max_b, rng)
		_add_clamped_leaf_card(b, "shrub_trimmed", Vector3(px, py, pz), yaw0 + PI * 0.5, deg_to_rad(16.0), 0.19, 0.18, spine, out_n, core_lo, core_hi, min_b, max_b, rng)

	# 2. Lớp vỏ dải bụi Chuỗi ngọc cắt tỉa vuông bo mềm (5 mặt: trước, sau, đỉnh, trái, phải)
	var shell_cols_x: int = maxi(12, int(roundf(length_x / 0.10)))
	for ix: int in range(shell_cols_x):
		var tx: float = (float(ix) + 0.5) / float(shell_cols_x)
		var cx: float = lerpf(-half_x + 0.06, half_x - 0.06, tx)
		# Nhấp nhô mềm mại theo từng cụm cây trồng liền nhau (không bị cứng như khối gạch)
		var lobe_wave: float = sin(tx * PI * 5.0 + 0.6) * 0.016 + cos(tx * PI * 9.0) * 0.008
		var local_top: float = clampf(hedge_height - 0.018 + lobe_wave, hedge_height * 0.84, hedge_height)
		var spine_c := Vector3(cx, hedge_height * 0.48, hedge_zc)

		# 2a. Mặt trước (+Z) - 3 tầng chồng khít liên tục (0.105 .. 0.21 .. 0.31m), tầng trên bo mềm vào trong 1.5cm
		for row_f: int in range(3):
			var rf_t: float = float(row_f) / 2.0
			var fy: float = lerpf(0.105, local_top - 0.055, rf_t) + rng.randf_range(-0.012, 0.012)
			var fz: float = hz_max - 0.042 - (0.016 if row_f == 2 else 0.0) + rng.randf_range(-0.014, 0.010)
			var f_pos := Vector3(cx + rng.randf_range(-0.022, 0.022), fy, fz)
			var f_n := Vector3(rng.randf_range(-0.15, 0.15), 0.24 + rf_t * 0.30, 0.92).normalized()
			var c_lo: Color = Color(0.42, 0.52, 0.44).lerp(Color(0.58, 0.66, 0.52), rf_t)
			var c_hi: Color = Color(0.58, 0.68, 0.54).lerp(Color(0.76, 0.80, 0.64), rf_t)
			var y_ang: float = rng.randf_range(-0.45, 0.45)
			_add_clamped_leaf_card(b, "hedge_golden", f_pos, y_ang, deg_to_rad(14.0), 0.185, 0.175, spine_c, f_n, c_lo, c_hi, min_b, max_b, rng)
			_add_clamped_leaf_card(b, "hedge_golden", f_pos, y_ang + PI * 0.5, deg_to_rad(28.0), 0.170, 0.160, spine_c, f_n, c_lo, c_hi, min_b, max_b, rng)

		# 2b. Mặt sau (-Z, giáp thảm cỏ lạc) - 3 tầng chồng khít liên tục, tầng trên bo mềm vào trong 1.5cm, sắc dịu ACES-safe
		for row_b: int in range(3):
			var rb_t: float = float(row_b) / 2.0
			var by: float = lerpf(0.115, local_top - 0.055, rb_t) + rng.randf_range(-0.012, 0.012)
			var bz: float = hz_min + 0.040 + (0.016 if row_b == 2 else 0.0) + rng.randf_range(-0.012, 0.014)
			var b_pos := Vector3(cx + rng.randf_range(-0.022, 0.022), by, bz)
			var b_n := Vector3(rng.randf_range(-0.15, 0.15), 0.26 + rb_t * 0.28, -0.90).normalized()
			var bc_lo: Color = Color(0.40, 0.49, 0.42).lerp(Color(0.54, 0.62, 0.48), rb_t)
			var bc_hi: Color = Color(0.54, 0.63, 0.50).lerp(Color(0.70, 0.74, 0.58), rb_t)
			var y_ang_b: float = PI + rng.randf_range(-0.45, 0.45)
			_add_clamped_leaf_card(b, "hedge_golden", b_pos, y_ang_b, deg_to_rad(14.0), 0.185, 0.175, spine_c, b_n, bc_lo, bc_hi, min_b, max_b, rng)
			_add_clamped_leaf_card(b, "hedge_golden", b_pos, y_ang_b + PI * 0.5, deg_to_rad(28.0), 0.170, 0.160, spine_c, b_n, bc_lo, bc_hi, min_b, max_b, rng)

		# 2c. Mặt đỉnh cắt tỉa bo mềm (2 hàng theo chiều sâu Z) - sắc vàng chanh non ACES-safe không cháy trắng
		for row_t: int in range(2):
			var tz_off: float = lerpf(-hedge_half_d * 0.46, hedge_half_d * 0.46, float(row_t))
			var ty: float = local_top - 0.042 + rng.randf_range(-0.014, 0.016)
			var t_pos := Vector3(cx + rng.randf_range(-0.022, 0.022), ty, hedge_zc + tz_off)
			var t_n := Vector3(rng.randf_range(-0.14, 0.14), 0.94, tz_off * 1.4).normalized()
			var tc_lo := Color(0.58, 0.66, 0.52)
			var tc_hi := Color(0.76, 0.80, 0.64)
			var y_ang_t: float = rng.randf() * TAU
			# Tấm vòm nghiêng 52° khoá kín mặt trên + tấm đứng tạo tán lá tua tủa nhẹ
			_add_clamped_leaf_card(b, "hedge_golden", t_pos, y_ang_t, deg_to_rad(52.0), 0.185, 0.175, spine_c, t_n, tc_lo, tc_hi, min_b, max_b, rng)
			_add_clamped_leaf_card(b, "hedge_golden", t_pos, y_ang_t + PI * 0.45, deg_to_rad(18.0), 0.160, 0.145, spine_c, t_n, tc_lo, tc_hi, min_b, max_b, rng)

	# 3. Khóa hai đầu hông trái (-X) và phải (+X) của luống Chuỗi ngọc (3 tầng khít)
	for side_x: float in [-1.0, 1.0]:
		var ex: float = side_x * (half_x - 0.050)
		for iz: int in range(3):
			var ez: float = lerpf(hz_min + 0.045, hz_max - 0.045, float(iz) / 2.0)
			for iy: int in range(3):
				var ey: float = lerpf(0.105, hedge_height - 0.065, float(iy) / 2.0)
				var e_pos := Vector3(ex, ey, ez)
				var e_n := Vector3(side_x * 0.92, 0.34, 0.0).normalized()
				var ec_lo: Color = Color(0.44, 0.54, 0.46).lerp(Color(0.58, 0.66, 0.52), float(iy) / 2.0)
				var ec_hi: Color = Color(0.60, 0.68, 0.56).lerp(Color(0.76, 0.80, 0.64), float(iy) / 2.0)
				var eyaw: float = (PI * 0.5 if side_x > 0.0 else -PI * 0.5) + rng.randf_range(-0.3, 0.3)
				_add_clamped_leaf_card(b, "hedge_golden", e_pos, eyaw, deg_to_rad(18.0), 0.175, 0.165, Vector3(ex - side_x * 0.1, hedge_height * 0.5, hedge_zc), e_n, ec_lo, ec_hi, min_b, max_b, rng)
				_add_clamped_leaf_card(b, "hedge_golden", e_pos, eyaw + PI * 0.5, deg_to_rad(36.0), 0.160, 0.150, Vector3(ex - side_x * 0.1, hedge_height * 0.5, hedge_zc), e_n, ec_lo, ec_hi, min_b, max_b, rng)

	# 4. Đọt lá non vươn nhẹ trên đỉnh luống (tạo rìa sống động đúng IMG_5323 & IMG_5325)
	var shoot_count: int = maxi(10, int(roundf(length_x * 11.0)))
	for sh_i: int in range(shoot_count):
		var sx: float = lerpf(-half_x + 0.08, half_x - 0.08, (float(sh_i) + rng.randf_range(0.15, 0.85)) / float(shoot_count))
		var sz: float = rng.randf_range(hz_min + 0.04, hz_max - 0.04)
		var sy: float = hedge_height - 0.048 + rng.randf_range(-0.012, 0.012)
		var s_n := Vector3(rng.randf_range(-0.18, 0.18), 0.95, rng.randf_range(-0.18, 0.18)).normalized()
		var s_lo := Color(0.62, 0.70, 0.52)
		var s_hi := Color(0.78, 0.82, 0.66)
		var syaw: float = rng.randf() * TAU
		_add_clamped_leaf_card(b, "hedge_golden", Vector3(sx, sy, sz), syaw, deg_to_rad(10.0), 0.105, 0.115, Vector3(sx, hedge_height * 0.5, hedge_zc), s_n, s_lo, s_hi, min_b, max_b, rng)
		_add_clamped_leaf_card(b, "hedge_golden", Vector3(sx, sy, sz), syaw + PI * 0.5, deg_to_rad(14.0), 0.100, 0.110, Vector3(sx, hedge_height * 0.5, hedge_zc), s_n, s_lo, s_hi, min_b, max_b, rng)


## Dựng thảm cỏ lạc bò thấp (Arachis pintoi) phủ kín nửa sau (-Z) & bò nhẹ quanh chân viền (+Z),
## kết hợp các bông hoa cỏ lạc 5 cánh vàng tươi nổi bật.
func _build_peanut_groundcover(b: Variant, half_x: float, half_z: float, rng: RandomNumberGenerator) -> void:
	var min_b := Vector3(-half_x, 0.008, -half_z)
	var max_b := Vector3(half_x, groundcover_height, half_z)
	var flower_spots: Array[Vector3] = []

	# 1. Thảm cỏ lạc chính phía sau (-Z: -half_z .. -0.01m), cao 0.02..0.14m
	var cols_x: int = maxi(12, int(roundf(length_x / 0.105)))
	var rows_z: int = 3
	for ix: int in range(cols_x):
		var tx: float = (float(ix) + 0.5) / float(cols_x)
		var bx: float = lerpf(-half_x + 0.055, half_x - 0.055, tx)
		for iz: int in range(rows_z):
			var tz: float = (float(iz) + 0.5) / float(rows_z)
			var bz: float = lerpf(-half_z + 0.045, -0.015, tz)
			var px: float = bx + rng.randf_range(-0.028, 0.028)
			var pz: float = bz + rng.randf_range(-0.022, 0.022)
			# Sát mép ngoài (-Z) bò thấp nhẹ ~0.07m, vào trong dày ~0.125m
			var edge_fade: float = lerpf(0.76, 1.0, tz)
			var py: float = groundcover_height * edge_fade * rng.randf_range(0.42, 0.64)
			var p_mat: String = "arachis_peanut_yellow" if ((ix + iz) % 4 != 0) else "groundcover_green"
			var n_gc := Vector3(rng.randf_range(-0.18, 0.18), 0.92, -0.32 * (1.0 - tz)).normalized()
			var gc_lo := Color(0.46, 0.56, 0.48)
			var gc_hi := Color(0.68, 0.76, 0.64)
			var yaw_g: float = rng.randf() * TAU

			# Tấm trải gần ngang tạo thảm bò kín mặt đất + tấm chéo thấp tạo độ xốp 3D
			_add_clamped_leaf_card(b, p_mat, Vector3(px, py, pz), yaw_g, deg_to_rad(62.0), 0.165, 0.155, Vector3(px, 0.03, pz), n_gc, gc_lo, gc_hi, min_b, max_b, rng)
			_add_clamped_leaf_card(b, p_mat, Vector3(px, py + 0.010, pz), yaw_g + PI * 0.48, deg_to_rad(26.0), 0.145, 0.115, Vector3(px, 0.03, pz), n_gc, gc_lo, gc_hi, min_b, max_b, rng)

			if rng.randf() < 0.54:
				var fy_fl: float = clampf(py + 0.046 + rng.randf_range(-0.008, 0.014), 0.068, groundcover_height - 0.005)
				flower_spots.append(Vector3(px + rng.randf_range(-0.025, 0.025), fy_fl, pz + rng.randf_range(-0.022, 0.022)))

	# 2. Dải cỏ lạc bò thấp len chân hàng trước (+Z: +0.15..+half_z, cao 0.02..0.095m) để góc chính diện thấy rõ sự hòa quyện 2 loài
	var front_n: int = maxi(8, int(roundf(length_x / 0.16)))
	var max_b_front := Vector3(half_x, minf(groundcover_height, 0.105), half_z)
	for fi: int in range(front_n):
		var tf: float = (float(fi) + 0.5) / float(front_n)
		var fx: float = lerpf(-half_x + 0.08, half_x - 0.08, tf) + rng.randf_range(-0.03, 0.03)
		var fz: float = half_z - rng.randf_range(0.035, 0.085)
		var fy: float = rng.randf_range(0.038, 0.062)
		var n_fg := Vector3(rng.randf_range(-0.15, 0.15), 0.88, 0.44).normalized()
		var fg_lo := Color(0.56, 0.64, 0.58)
		var fg_hi := Color(0.84, 0.90, 0.82)
		var fyaw: float = rng.randf() * TAU
		_add_clamped_leaf_card(b, "arachis_peanut_yellow", Vector3(fx, fy, fz), fyaw, deg_to_rad(56.0), 0.140, 0.130, Vector3(fx, 0.02, fz), n_fg, fg_lo, fg_hi, min_b, max_b_front, rng)
		_add_clamped_leaf_card(b, "arachis_peanut_yellow", Vector3(fx, fy + 0.006, fz), fyaw + PI * 0.5, deg_to_rad(24.0), 0.120, 0.090, Vector3(fx, 0.02, fz), n_fg, fg_lo, fg_hi, min_b, max_b_front, rng)
		if fi % 2 == 0:
			flower_spots.append(Vector3(fx + rng.randf_range(-0.018, 0.018), fy + 0.032, minf(half_z - 0.020, fz + 0.012)))

	# 3. Đặt các chấm hoa cỏ lạc 5 cánh vàng tươi (pixel-art 16x16 sắc nét) rải tự nhiên trên mặt thảm cỏ lạc
	for fl_i: int in range(flower_spots.size()):
		var f_pos: Vector3 = flower_spots[fl_i]
		var fl_s: float = rng.randf_range(0.044, 0.058)
		var fyaw_fl: float = rng.randf() * TAU
		# Nghiêng nhẹ về phía mặt thoáng (trước hoặc sau) để bắt sáng và dễ nhìn từ cả góc thẳng & góc 3/4
		var fpitch_fl: float = deg_to_rad(rng.randf_range(58.0, 78.0))
		var fwd_f: Vector3 = (Basis(Vector3.UP, fyaw_fl) * Vector3(0.0, sin(fpitch_fl), cos(fpitch_fl))).normalized()
		var right_f: Vector3 = Vector3.UP.cross(fwd_f)
		if right_f.length_squared() < 1e-5:
			right_f = Vector3.RIGHT
		right_f = right_f.normalized()
		var up_f: Vector3 = fwd_f.cross(right_f).normalized()
		var bas_f := Basis(right_f, up_f, fwd_f)

		var hf: float = fl_s * 0.5
		var raw_fc: Array[Vector3] = [
			f_pos + bas_f * Vector3(-hf, -hf, 0.0),
			f_pos + bas_f * Vector3(hf, -hf, 0.0),
			f_pos + bas_f * Vector3(hf, hf, 0.0),
			f_pos + bas_f * Vector3(-hf, hf, 0.0),
		]
		var fc: Array[Vector3] = []
		for k: int in range(4):
			var qf: Vector3 = raw_fc[k]
			qf.x = clampf(qf.x, -half_x, half_x)
			qf.y = clampf(qf.y, 0.025, groundcover_height)
			qf.z = clampf(qf.z, -half_z, half_z)
			fc.append(qf)

		var fn: Vector3 = (Vector3.UP * 0.85 + fwd_f * 0.15).normalized()
		var fcol := Color(0.96, 0.94, 0.88)
		b.tri("peanut_flower_5petal", [fc[0], fc[1], fc[2]], [fn, fn, fn], [Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0)], [fcol, fcol, fcol])
		b.tri("peanut_flower_5petal", [fc[0], fc[2], fc[3]], [fn, fn, fn], [Vector2(0.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0)], [fcol, fcol, fcol])


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["hedge_golden", "shrub_trimmed", "arachis_peanut_yellow", "groundcover_green"])
	b.mats["peanut_flower_5petal"] = FloraPalette.make_sign_plate_material(_make_peanut_flower_image(), true)

	var half_x: float = length_x * 0.5
	var half_z: float = depth_z * 0.5
	var hedge_zc: float = half_z * 0.39

	_build_soil_bed(b, half_x, half_z, rng)
	_build_hedge_stems(b, half_x, hedge_zc, rng)
	_build_golden_hedge(b, half_x, half_z, rng)
	_build_peanut_groundcover(b, half_x, half_z, rng)

	root.add_child(b.commit("VienCayChuoiNgocBonHoaMesh", true))
