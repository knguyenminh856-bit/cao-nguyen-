@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Chậu Sứ Trắng Xoắn Cây Kim Tiền Cảnh Dọc Sân (tĩnh 100%, 0 hoạt ảnh, 1 u = 1 m = 32 texels).
## Tham chiếu thực địa: IMG_5235.jpg, IMG_5236.jpg (SPEC_ITEMS.json: cao 0.92m, BK tán 0.36m,
## chậu sứ trắng kem trụ loe gân xoắn nổi y=0..0.44m Ø đáy 0.22m Ø miệng 0.34m, sỏi trắng ở y=0.42m,
## cụm 8-10 cuống lá Kim tiền Zamioculcas mọng thẳng vươn xiên tỏa tròn lên y=0.92m).
## Origin (0, 0, 0) tại tâm mặt đáy chậu tiếp đất (min_y = 0.0, kín đáy 100%), mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.55, 1.40, 0.01) var total_height: float = 0.92:
	set(v):
		total_height = clampf(v, 0.55, 1.40)
		_queue()

@export_range(0.20, 0.65, 0.01) var canopy_radius: float = 0.36:
	set(v):
		canopy_radius = clampf(v, 0.20, 0.65)
		_queue()

@export_range(0.28, 0.62, 0.01) var pot_height: float = 0.44:
	set(v):
		pot_height = clampf(v, 0.28, 0.62)
		_queue()

@export_range(0.14, 0.32, 0.005) var pot_bottom_diameter: float = 0.22:
	set(v):
		pot_bottom_diameter = clampf(v, 0.14, 0.32)
		_queue()

@export_range(0.22, 0.48, 0.005) var pot_top_diameter: float = 0.34:
	set(v):
		pot_top_diameter = clampf(v, 0.22, 0.48)
		_queue()

@export_range(6, 14, 1) var stem_count: int = 10:
	set(v):
		stem_count = clampi(v, 6, 14)
		_queue()

@export var seed_val: int = 5235:
	set(v):
		seed_val = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r_foot: float = maxf(pot_top_diameter * 0.5 + 0.02, 0.19)
	var local_rect := Rect2(-r_foot, -r_foot, r_foot * 2.0, r_foot * 2.0)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)


func _h2(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


func _ramp_pick(cols: Array[Color], v: float) -> Color:
	var idx: int = clampi(int(floorf(clampf(v, 0.0, 0.999) * float(cols.size()))), 0, cols.size() - 1)
	return cols[idx]


## Sinh atlas 4 biến thể lá chét Kim tiền (Zamioculcas) bầu dục dày bóng đầu nhọn (128x32 px, Nearest, 0 cache tĩnh).
## Trục V: v=1.0 là gốc cuống lá chét (đáy ô), v=0.0 là đầu chóp nhọn (đỉnh ô).
func _make_zz_leaflet_atlas() -> ImageTexture:
	var cell_w: int = 32
	var cell_h: int = 32
	var img := Image.create(cell_w * 4, cell_h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# 4-tone hue-shifted ramp bám SPEC_ITEMS.json + highlight sáp bóng
	var mature_cols: Array[Color] = [
		Color.html("#10261b"),
		Color.html("#1a3e28"),
		Color.html("#2c6236"),
		Color.html("#498e46"),
		Color.html("#72b85e"),
	]
	var sunlit_cols: Array[Color] = [
		Color.html("#142e20"),
		Color.html("#245432"),
		Color.html("#3d8244"),
		Color.html("#68b558"),
		Color.html("#90d474"),
	]
	var young_cols: Array[Color] = [
		Color.html("#1d4024"),
		Color.html("#326934"),
		Color.html("#529944"),
		Color.html("#7fc758"),
		Color.html("#a9df74"),
	]

	for cell: int in range(4):
		var ox: int = cell * cell_w
		var pal: Array[Color] = mature_cols if cell == 0 else (sunlit_cols if cell <= 2 else young_cols)
		var curve_bias: float = 0.0 if cell != 2 else 1.4
		for y: int in range(cell_h):
			# t = 0 ở gốc cuống (y = 30), t = 1 ở mũi lá nhọn (y = 1)
			var t: float = clampf((30.0 - float(y)) / 29.0, 0.0, 1.0)
			if y == 0 or y == 31:
				continue
			# Hình bầu dục mọng tròn bụng dưới và vuốt nhọn thanh thoát ở chóp (đặc trưng Zamioculcas)
			var half_w: float = 0.0
			if t < 0.08:
				half_w = lerpf(1.6, 4.2, t / 0.08)
			elif t < 0.54:
				var u0: float = (t - 0.08) / 0.46
				half_w = lerpf(4.2, 11.4, sin(u0 * PI * 0.5))
			else:
				var u1: float = (t - 0.54) / 0.46
				half_w = 11.4 * pow(1.0 - u1, 1.24) + (1.0 - u1) * 0.8
			if cell == 3:
				half_w *= 0.88

			var cx: float = 15.5 + curve_bias * sin(t * PI)
			for x: int in range(cell_w):
				var dx: float = float(x) - cx
				var adx: float = absf(dx)
				if adx > half_w:
					continue

				var norm_x: float = adx / maxf(1.0, half_w)
				var edge_dist: float = half_w - adx
				var v_lit: float = 0.48 + (1.0 - norm_x * 0.52) * 0.24
				# Chuyển sắc trên-dưới & ánh sáp bóng lệch một bên sống lá
				v_lit += (t - 0.35) * 0.16
				if dx < -0.5 and dx > -half_w * 0.78 and t > 0.16 and t < 0.86:
					v_lit += 0.20 * (1.0 - absf(norm_x - 0.42))
				elif dx > 0.5:
					v_lit -= 0.08

				# Rãnh gân giữa lá Kim tiền đặc trưng (hơi lõm tối sát trục giữa)
				if adx < 1.15 and t > 0.06 and t < 0.88:
					v_lit -= 0.24 if adx < 0.6 else 0.10
				# Gân phụ xiên rất mảnh tạo chiều sâu pixel-art
				var vein_wave: float = sin((t * 16.0 - norm_x * 4.2) * PI)
				if vein_wave > 0.82 and norm_x > 0.22 and norm_x < 0.82:
					v_lit -= 0.07

				# Viền lá tối 1px sắc nét chuẩn HD-2D
				if edge_dist < 1.15 or t < 0.07:
					v_lit -= 0.28
				# Điểm sáng sáp mọng trên bề mặt lá
				if dx < -1.5 and dx > -half_w * 0.58 and t > 0.44 and t < 0.72 and cell != 0:
					v_lit += 0.16

				v_lit += (_h2(x, y, 5235 + cell * 17) - 0.5) * 0.05
				img.set_pixel(ox + x, y, _ramp_pick(pal, v_lit))

	return ImageTexture.create_from_image(img)


## Dựng chậu sứ trắng kem dáng trụ loe cao có gân xoắn nổi 3D thật (kín đáy 100% tại y = 0.000, lòng chậu dày thật).
func _add_spiral_fluted_pot(
	b: Variant,
	pot_mat: String,
	r_bot: float,
	r_top: float,
	h: float,
	soil_y: float
) -> float:
	var sides: int = 48
	var flute_count: float = 12.0
	var twist_rad: float = 1.65  # ~95° xoắn mượt dọc thân chậu giống IMG_5235 / IMG_5236
	var wall_t: float = clampf(r_top * 0.135, 0.018, 0.026)

	# Biên dạng dọc kinh tuyến: [y, base_r, flute_weight, is_inner]
	# 1. Chân đế phẳng chạm y=0.000 -> 2. Thân loe có gân xoắn nổi -> 3. Vành miệng bo dày -> 4. Thành trong
	var rings_spec: Array = []
	# Chân đế sạch sát mặt đất (y = 0.000 .. 0.024h)
	rings_spec.append([0.000, r_bot * 0.965, 0.0, false])
	rings_spec.append([h * 0.022, r_bot * 1.000, 0.0, false])
	rings_spec.append([h * 0.048, r_bot * 1.015, 0.18, false])

	# Phần thân chính có gân xoắn nổi (14 vòng từ y = 0.055h .. 0.905h)
	var body_steps: int = 14
	for k: int in range(1, body_steps + 1):
		var tb: float = float(k) / float(body_steps)
		var y_k: float = lerpf(h * 0.052, h * 0.905, tb)
		# Dáng trụ loe hơi thắt nhẹ eo dưới và mở mềm lên miệng chuẩn chậu sứ thực địa
		var flare_t: float = pow(tb, 0.92)
		var r_k: float = lerpf(r_bot * 1.015, r_top * 0.935, flare_t) + sin(tb * PI) * 0.004
		var fw: float = 1.0
		if tb < 0.10:
			fw = lerpf(0.20, 1.0, tb / 0.10)
		elif tb > 0.88:
			fw = lerpf(1.0, 0.12, (tb - 0.88) / 0.12)
		rings_spec.append([y_k, r_k, fw, false])

	# Cổ thắt nhẹ dưới miệng + vành miệng bo tròn dày (Ø miệng = 2 * r_top = 0.34m)
	rings_spec.append([h * 0.928, r_top * 0.945, 0.0, false])
	rings_spec.append([h * 0.955, r_top * 0.992, 0.0, false])
	rings_spec.append([h * 0.980, r_top * 1.000, 0.0, false])
	rings_spec.append([h * 0.996, r_top * 0.982, 0.0, false])
	rings_spec.append([h * 1.000, r_top * 0.942, 0.0, false])
	rings_spec.append([h * 0.994, r_top - wall_t * 0.92, 0.0, true])
	rings_spec.append([h * 0.968, r_top - wall_t, 0.0, true])
	rings_spec.append([soil_y - 0.025, r_top - wall_t * 1.05, 0.0, true])

	var n_rings: int = rings_spec.size()
	var flute_amp: float = clampf((r_top - r_bot) * 0.115, 0.0055, 0.0078)

	# Tính sẵn lưới tọa độ & màu đỉnh AO chống cháy lóa ACES cho sứ trắng kem
	var grid_p: Array = []
	var grid_c: Array = []
	for ri: int in range(n_rings):
		var spec: Array = rings_spec[ri]
		var y_v: float = float(spec[0])
		var r_base: float = float(spec[1])
		var fw: float = float(spec[2])
		var is_inner: bool = bool(spec[3])
		var y_norm: float = clampf(y_v / maxf(0.01, h), 0.0, 1.0)
		var ring_p: Array[Vector3] = []
		var ring_c: Array[Color] = []
		ring_p.resize(sides)
		ring_c.resize(sides)

		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var phase: float = flute_count * (ang - twist_rad * y_norm)
			var raw_w: float = 0.5 + 0.5 * cos(phase)
			# Gân xoắn tròn đầy phần gờ, rãnh sắc nét tạo sọc sáng tối chéo đặc trưng
			var ridge: float = pow(raw_w, 0.72)
			var rad: float = r_base + (ridge - 0.35) * flute_amp * fw
			ring_p[s] = Vector3(cos(ang) * rad, y_v, sin(ang) * rad)

			var vcol: Color
			if is_inner:
				# Thành trong chậu chìm bóng mát nhẹ, không cháy trắng
				vcol = Color(0.46, 0.48, 0.54).lerp(Color(0.62, 0.62, 0.62), clampf((y_v - (soil_y - 0.025)) / maxf(0.01, h - soil_y + 0.025), 0.0, 1.0))
			else:
				# Thân ngoài: trắng kem ấm an toàn ACES (giữ gân xoắn rõ nét cả ở góc nắng gắt view_back)
				var base_ao: float = lerpf(0.76, 0.96, pow(y_norm, 0.45))
				var groove_t: float = lerpf(1.0, ridge, fw)
				var c_trough := Color(0.50, 0.52, 0.58) * base_ao
				var c_crest := Color(0.68, 0.67, 0.64) * base_ao
				vcol = c_trough.lerp(c_crest, groove_t)
				if y_norm > 0.94:
					# Miệng gờ sứ sáng sạch gọn gàng
					vcol = Color(0.70, 0.69, 0.66)
			ring_c[s] = vcol

		grid_p.append(ring_p)
		grid_c.append(ring_c)

	# Tính pháp tuyến mượt theo đạo hàm bề mặt xoắn (dP/dθ × dP/dv)
	var grid_n: Array = []
	for ri: int in range(n_rings):
		var ring_n: Array[Vector3] = []
		ring_n.resize(sides)
		var rp_cur: Array = grid_p[ri]
		var rp_prev: Array = grid_p[maxi(0, ri - 1)]
		var rp_next: Array = grid_p[mini(n_rings - 1, ri + 1)]
		for s: int in range(sides):
			var s_prev: int = (s + sides - 1) % sides
			var s_next: int = (s + 1) % sides
			var dp_ang: Vector3 = (rp_cur[s_next] as Vector3) - (rp_cur[s_prev] as Vector3)
			var dp_v: Vector3 = (rp_next[s] as Vector3) - (rp_prev[s] as Vector3)
			# Vector hướng ra ngoài chuẩn với góc tang tăng theo (cos θ, 0, sin θ) -> dp_v × dp_ang hướng ra ngoài
			var nrm: Vector3 = dp_v.cross(dp_ang)
			if nrm.length_squared() < 1e-10:
				var ang_f: float = TAU * float(s) / float(sides)
				nrm = Vector3(cos(ang_f), 0.0, sin(ang_f))
			else:
				nrm = nrm.normalized()
			ring_n[s] = nrm
		grid_n.append(ring_n)

	# Nối tam giác mặt bên chậu
	for ri: int in range(n_rings - 1):
		var p0_row: Array = grid_p[ri]
		var p1_row: Array = grid_p[ri + 1]
		var n0_row: Array = grid_n[ri]
		var n1_row: Array = grid_n[ri + 1]
		var c0_row: Array = grid_c[ri]
		var c1_row: Array = grid_c[ri + 1]
		for s: int in range(sides):
			var sn: int = (s + 1) % sides
			var p00: Vector3 = p0_row[s]
			var p10: Vector3 = p0_row[sn]
			var p11: Vector3 = p1_row[sn]
			var p01: Vector3 = p1_row[s]
			var n00: Vector3 = n0_row[s]
			var n10: Vector3 = n0_row[sn]
			var n11: Vector3 = n1_row[sn]
			var n01: Vector3 = n1_row[s]
			var c00: Color = c0_row[s]
			var c10: Color = c0_row[sn]
			var c11: Color = c1_row[sn]
			var c01: Color = c1_row[s]
			b.tri(pot_mat, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c00, c10, c11])
			b.tri(pot_mat, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c00, c11, c01])

	# Nắp đáy kín 100% tại y = 0.000 (chống hở đáy ở góc chụp -8°)
	var bot_row: Array = grid_p[0]
	var bot_c := Vector3(0.0, 0.0, 0.0)
	var bot_col := Color(0.56, 0.57, 0.62)
	for s: int in range(sides):
		var sn: int = (s + 1) % sides
		var pb0: Vector3 = bot_row[s]
		var pb1: Vector3 = bot_row[sn]
		b.tri(pot_mat, [bot_c, pb1, pb0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [bot_col, bot_col, bot_col])

	return r_top - wall_t


## Dựng 1 viên sỏi trắng trang trí tròn dẹt 3D (ellipsoid nghiêng tự nhiên, đáy khép kín).
func _add_pebble(
	b: Variant,
	mat_key: String,
	center: Vector3,
	rx: float,
	ry: float,
	rz: float,
	yaw_rad: float,
	tilt_rad: float,
	lo: Color,
	hi: Color
) -> void:
	var bas := Basis(Vector3.UP, yaw_rad) * Basis(Vector3.RIGHT, tilt_rad)
	var sides: int = 6
	var rings_v: Array[Vector2] = [
		Vector2(0.0, -1.0),
		Vector2(0.84, -0.45),
		Vector2(1.00, 0.12),
		Vector2(0.68, 0.72),
		Vector2(0.0, 1.0),
	]
	var prev_ring: Array[Vector3] = []
	var prev_nrm: Array[Vector3] = []
	var prev_col := lo
	for ri: int in range(rings_v.size()):
		var rv: Vector2 = rings_v[ri]
		var c_t: float = clampf((rv.y + 1.0) * 0.5, 0.0, 1.0)
		var cur_col: Color = lo.lerp(hi, c_t)
		var cur_ring: Array[Vector3] = []
		var cur_nrm: Array[Vector3] = []
		cur_ring.resize(sides)
		cur_nrm.resize(sides)
		for s: int in range(sides):
			var a: float = TAU * float(s) / float(sides)
			var lp := Vector3(cos(a) * rv.x * rx, rv.y * ry, sin(a) * rv.x * rz)
			var ln := Vector3(cos(a) * rv.x / maxf(0.002, rx), rv.y / maxf(0.002, ry), sin(a) * rv.x / maxf(0.002, rz)).normalized()
			cur_ring[s] = center + bas * lp
			cur_nrm[s] = (bas * ln).normalized()

		if ri > 0:
			for s: int in range(sides):
				var sn: int = (s + 1) % sides
				if ri == 1:
					b.tri(mat_key, [prev_ring[0], cur_ring[sn], cur_ring[s]], [prev_nrm[0], cur_nrm[sn], cur_nrm[s]], Builder.NO_UV, [prev_col, cur_col, cur_col])
				elif ri == rings_v.size() - 1:
					b.tri(mat_key, [prev_ring[s], prev_ring[sn], cur_ring[0]], [prev_nrm[s], prev_nrm[sn], cur_nrm[0]], Builder.NO_UV, [prev_col, prev_col, cur_col])
				else:
					b.tri(mat_key, [prev_ring[s], prev_ring[sn], cur_ring[sn]], [prev_nrm[s], prev_nrm[sn], cur_nrm[sn]], Builder.NO_UV, [prev_col, prev_col, cur_col])
					b.tri(mat_key, [prev_ring[s], cur_ring[sn], cur_ring[s]], [prev_nrm[s], cur_nrm[sn], cur_nrm[s]], Builder.NO_UV, [prev_col, cur_col, cur_col])

		prev_ring = cur_ring
		prev_nrm = cur_nrm
		prev_col = cur_col


## Dựng 1 lá chét Kim tiền 3D uốn cong nhẹ và khum lòng thuyền dọc sống gân giữa (6 tam giác/lá -> nhìn 360° & góc -8° đầy đặn).
func _add_zz_leaflet(
	b: Variant,
	mat_key: String,
	attach_pt: Vector3,
	fwd_dir: Vector3,
	up_hint: Vector3,
	leaf_len: float,
	leaf_width: float,
	atlas_cell: int,
	ao_base: float,
	cup_deg: float,
	arch_deg: float
) -> void:
	var f_ax: Vector3 = fwd_dir.normalized()
	var s_ax: Vector3 = up_hint.cross(f_ax)
	if s_ax.length_squared() < 1e-6:
		s_ax = Vector3.RIGHT.cross(f_ax)
	s_ax = s_ax.normalized()
	var u_ax: Vector3 = f_ax.cross(s_ax).normalized()

	var u0: float = float(atlas_cell) / 4.0
	var u1: float = float(atlas_cell + 1) / 4.0
	var um: float = (u0 + u1) * 0.5

	var hw: float = leaf_width * 0.5
	var cup_lift: float = hw * tan(deg_to_rad(cup_deg))
	var arch_mid: float = leaf_len * 0.06
	var arch_tip: float = -leaf_len * sin(deg_to_rad(arch_deg))

	# 3 hàng dọc chiều dài lá (gốc t=0, bụng giữa t=0.48, đỉnh t=1.0), mỗi hàng có trái/giữa/phải
	var p_b_l: Vector3 = attach_pt - s_ax * (hw * 0.62) + u_ax * (cup_lift * 0.45)
	var p_b_m: Vector3 = attach_pt
	var p_b_r: Vector3 = attach_pt + s_ax * (hw * 0.62) + u_ax * (cup_lift * 0.45)

	var mid_c: Vector3 = attach_pt + f_ax * (leaf_len * 0.48) + u_ax * arch_mid
	var p_m_l: Vector3 = mid_c - s_ax * hw + u_ax * cup_lift
	var p_m_m: Vector3 = mid_c
	var p_m_r: Vector3 = mid_c + s_ax * hw + u_ax * cup_lift

	var tip_c: Vector3 = attach_pt + f_ax * leaf_len + u_ax * arch_tip
	var p_t_l: Vector3 = tip_c - s_ax * (hw * 0.55) + u_ax * (cup_lift * 0.25)
	var p_t_m: Vector3 = tip_c
	var p_t_r: Vector3 = tip_c + s_ax * (hw * 0.55) + u_ax * (cup_lift * 0.25)

	# Pháp tuyến khum bóng bắt sáng mềm hai bên sống lá
	var n_mid: Vector3 = (u_ax * 0.92 + f_ax * 0.14).normalized()
	var n_l: Vector3 = (u_ax * 0.86 + s_ax * 0.34 + f_ax * 0.12).normalized()
	var n_r: Vector3 = (u_ax * 0.86 - s_ax * 0.34 + f_ax * 0.12).normalized()
	var n_tip: Vector3 = (u_ax * 0.72 + f_ax * 0.56).normalized()

	var c_b := Color(ao_base * 0.82, ao_base * 0.84, ao_base * 0.82)
	var c_m := Color(ao_base * 0.98, ao_base * 1.00, ao_base * 0.96)
	var c_t := Color(ao_base * 1.04, ao_base * 1.06, ao_base * 1.00)

	# UV: gốc v=1.0, giữa v=0.52, đỉnh v=0.0
	var uv_bl := Vector2(u0, 1.0)
	var uv_bm := Vector2(um, 1.0)
	var uv_br := Vector2(u1, 1.0)
	var uv_ml := Vector2(u0, 0.52)
	var uv_mm := Vector2(um, 0.52)
	var uv_mr := Vector2(u1, 0.52)
	var uv_tl := Vector2(u0, 0.0)
	var uv_tm := Vector2(um, 0.0)
	var uv_tr := Vector2(u1, 0.0)

	# Nửa trái lá (gốc -> giữa -> ngọn)
	b.tri(mat_key, [p_b_l, p_b_m, p_m_m], [n_l, n_mid, n_mid], [uv_bl, uv_bm, uv_mm], [c_b, c_b, c_m])
	b.tri(mat_key, [p_b_l, p_m_m, p_m_l], [n_l, n_mid, n_l], [uv_bl, uv_mm, uv_ml], [c_b, c_m, c_m])
	b.tri(mat_key, [p_m_l, p_m_m, p_t_m], [n_l, n_mid, n_tip], [uv_ml, uv_mm, uv_tm], [c_m, c_m, c_t])
	b.tri(mat_key, [p_m_l, p_t_m, p_t_l], [n_l, n_tip, n_tip], [uv_ml, uv_tm, uv_tl], [c_m, c_t, c_t])

	# Nửa phải lá (gốc -> giữa -> ngọn)
	b.tri(mat_key, [p_b_m, p_b_r, p_m_r], [n_mid, n_r, n_r], [uv_bm, uv_br, uv_mr], [c_b, c_b, c_m])
	b.tri(mat_key, [p_b_m, p_m_r, p_m_m], [n_mid, n_r, n_mid], [uv_bm, uv_mr, uv_mm], [c_b, c_m, c_m])
	b.tri(mat_key, [p_m_m, p_m_r, p_t_r], [n_mid, n_r, n_tip], [uv_mm, uv_mr, uv_tr], [c_m, c_m, c_t])
	b.tri(mat_key, [p_m_m, p_t_r, p_t_m], [n_mid, n_tip, n_tip], [uv_mm, uv_tr, uv_tm], [c_m, c_t, c_t])


## Dựng 1 cuống lá Kim tiền (Zamioculcas) mọng nước kèm các cặp lá kép bầu dục đối xứng & lá chóp đỉnh.
func _add_zz_stem(
	b: Variant,
	root_pos: Vector3,
	yaw_rad: float,
	stem_height: float,
	out_reach: float,
	arch_bow: float,
	base_r: float,
	pair_count: int,
	leaf_scale: float,
	is_young: bool,
	rng: RandomNumberGenerator
) -> void:
	var dir_xz := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()
	var side_xz := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)).normalized()

	var segs: int = 7
	var pts: Array[Vector3] = []
	var rads: Array[float] = []
	for i: int in range(segs + 1):
		var t: float = float(i) / float(segs)
		# Đường cong vươn xiên mềm tự nhiên, hơi ngả nhẹ ở nửa trên
		var r_cur: float = out_reach * pow(t, 1.18) + sin(t * PI) * arch_bow
		var y_cur: float = stem_height * (t - 0.06 * pow(t, 2.4))
		var side_jit: float = sin(t * PI * 1.2) * rng.randf_range(-0.008, 0.008)
		pts.append(root_pos + dir_xz * r_cur + side_xz * side_jit + Vector3(0.0, y_cur, 0.0))

		# Cuống Kim tiền phình mọng rõ ở gốc (t=0..0.18) rồi thuôn thanh dần lên ngọn
		var rad_v: float
		if t < 0.16:
			rad_v = lerpf(base_r * 1.18, base_r * 0.92, t / 0.16)
		else:
			rad_v = lerpf(base_r * 0.92, base_r * 0.24, pow((t - 0.16) / 0.84, 0.85))
		rads.append(maxf(0.0028, rad_v))

	var stem_lo: Color = Color(0.48, 0.58, 0.46) if is_young else Color(0.42, 0.52, 0.42)
	var stem_hi: Color = Color(0.82, 0.90, 0.66) if is_young else Color(0.70, 0.78, 0.64)
	FloraPalette.add_branch_chain(b, "zamioculcas_stem_green", pts, rads, 6, stem_lo, stem_hi, true, true)

	# Bẹ gốc phình nhỏ bọc chân cuống ngay trên mặt đất/sỏi
	var sheath_pts: Array[Vector3] = [
		pts[0] - Vector3(0.0, 0.008, 0.0),
		pts[0].lerp(pts[1], 0.55),
		pts[1],
	]
	var sheath_rads: Array[float] = [base_r * 1.28, base_r * 1.16, base_r * 0.90]
	FloraPalette.add_branch_chain(b, "zamioculcas_stem_green", sheath_pts, sheath_rads, 6, Color(0.46, 0.52, 0.44), Color(0.68, 0.74, 0.58), true, false)

	# Rải các cặp lá chét kép bầu dục đối xứng từ t=0.25..0.93 dọc theo cuống lá
	for p_i: int in range(pair_count):
		var frac: float = float(p_i) / float(maxi(1, pair_count - 1)) if pair_count > 1 else 0.5
		var t_pos: float = lerpf(0.24, 0.92, frac)
		var seg_f: float = t_pos * float(segs)
		var idx0: int = clampi(int(floorf(seg_f)), 0, segs - 1)
		var idx1: int = idx0 + 1
		var lt: float = seg_f - float(idx0)

		var node_pt: Vector3 = pts[idx0].lerp(pts[idx1], lt)
		var stem_tang: Vector3 = (pts[idx1] - pts[idx0]).normalized()
		var local_side: Vector3 = Vector3.UP.cross(stem_tang)
		if local_side.length_squared() < 1e-5:
			local_side = side_xz
		else:
			local_side = local_side.normalized()
		var local_out: Vector3 = local_side.cross(stem_tang).normalized()
		if local_out.dot(dir_xz) < 0.0:
			local_out = -local_out
			local_side = -local_side

		# Kích thước lá lớn mọng nhất ở đoạn giữa cuống, gọn hơn ở cặp đáy & cặp gần chóp
		var env: float = 0.74 + 0.34 * sin(pow(frac, 0.85) * PI * 0.90 + 0.16)
		var l_len: float = 0.105 * leaf_scale * env * rng.randf_range(0.94, 1.06)
		var l_wid: float = 0.062 * leaf_scale * env * rng.randf_range(0.94, 1.06)
		var stem_r_here: float = lerpf(rads[idx0], rads[idx1], lt)

		for side_sign: float in [-1.0, 1.0]:
			# Hai lá trong một cặp hơi so le rất nhẹ (sub-opposite tự nhiên) và mở chữ V hướng lên trên
			var stagger: float = 0.004 * side_sign
			var att: Vector3 = node_pt + stem_tang * stagger + local_side * (side_sign * stem_r_here * 0.85)
			var sweep_up: float = lerpf(0.56, 0.84, frac) + rng.randf_range(-0.06, 0.06)
			var out_lift: float = rng.randf_range(0.16, 0.34)
			var l_fwd: Vector3 = (local_side * (side_sign * 0.88) + stem_tang * sweep_up + local_out * out_lift).normalized()
			var l_up: Vector3 = (Vector3.UP * 0.72 + local_out * 0.45 - local_side * (side_sign * 0.18)).normalized()

			var cell: int
			if is_young or (frac > 0.78 and rng.randf() < 0.55):
				cell = 3
			else:
				cell = (p_i + (0 if side_sign < 0.0 else 1)) % 3
			var ao_v: float = clampf(lerpf(0.68, 0.88, frac) + (0.04 if is_young else 0.0), 0.64, 0.90)
			_add_zz_leaflet(b, "zamioculcas_frond", att, l_fwd, l_up, l_len, l_wid, cell, ao_v, 15.0, 11.0)

	# Lá chóp đỉnh (terminal leaflet) kéo tiếp hướng mũi cuống tạo ngọn lá Kim tiền thanh thoát
	var tip_pt: Vector3 = pts[segs]
	var tip_tang: Vector3 = (pts[segs] - pts[segs - 1]).normalized()
	var term_up: Vector3 = (Vector3.UP * 0.55 + dir_xz * 0.45).normalized()
	var term_len: float = 0.066 * leaf_scale
	var term_wid: float = 0.036 * leaf_scale
	var term_cell: int = 3 if (is_young or rng.randf() < 0.45) else 1
	_add_zz_leaflet(b, "zamioculcas_frond", tip_pt - tip_tang * 0.004, tip_tang, term_up, term_len, term_wid, term_cell, 1.02, 14.0, 9.0)


func _build(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var b := Builder.new()
	FloraPalette.bind_all_materials(b, ["zamioculcas_frond"])

	# Gắn atlas lá chét bầu dục dày bóng đặc trưng Kim tiền lên bản sao vật liệu tĩnh của FloraPalette (0 leak)
	var zz_mat: ShaderMaterial = b.mats["zamioculcas_frond"]
	zz_mat.set_shader_parameter("atlas", _make_zz_leaflet_atlas())
	zz_mat.set_shader_parameter("use_volume_normal", 0.0)
	zz_mat.set_shader_parameter("rough", 0.44)
	zz_mat.set_shader_parameter("spec", 0.28)
	zz_mat.set_shader_parameter("translucent", Color(0.14, 0.28, 0.09))

	# Điều chỉnh nhẹ độ bóng gốm sứ trắng để nổi gân xoắn mềm không cháy gắt
	var pot_mat: ShaderMaterial = b.mats["pot_porcelain_white"]
	pot_mat.set_shader_parameter("rough", 0.48)
	pot_mat.set_shader_parameter("spec", 0.28)

	var r_bot: float = pot_bottom_diameter * 0.5
	var r_top: float = pot_top_diameter * 0.5
	var soil_y: float = pot_height - 0.028  # ~0.412m (sỏi trắng nổi lên ~0.420..0.426m đúng SPEC)

	# 1. Chậu sứ trắng kem trụ loe gân xoắn nổi (y = 0.000 .. pot_height, kín đáy 100%)
	var inner_r: float = _add_spiral_fluted_pot(b, "pot_porcelain_white", r_bot, r_top, pot_height, soil_y)

	# 2. Lòng đất mùn ẩm tối ôm khít thành trong chậu (y = soil_y - 0.014 .. soil_y + 0.006)
	var soil_prof: Array[Vector2] = [
		Vector2(inner_r + 0.004, soil_y - 0.012),
		Vector2(inner_r * 0.72, soil_y - 0.001),
		Vector2(inner_r * 0.35, soil_y + 0.005),
		Vector2(0.001, soil_y + 0.007),
	]
	FloraPalette.add_revolved_profile(b, "soil_dark", Vector3.ZERO, soil_prof, 24, false, true, Color(0.68, 0.66, 0.68), Color(0.86, 0.84, 0.82))

	# 3. Lớp sỏi trắng trang trí 3D tròn dẹt phủ xen kẽ trên mặt đất tối ở y ≈ 0.416..0.426m (chuẩn IMG_5235)
	var pebble_rings: Array = [
		[0.118, 15, 0.0145, 0.0075],
		[0.084, 11, 0.0135, 0.0070],
		[0.050, 7, 0.0120, 0.0065],
	]
	for r_idx: int in range(pebble_rings.size()):
		var pr: Array = pebble_rings[r_idx]
		var ring_rad: float = minf(float(pr[0]), inner_r - 0.016)
		var p_cnt: int = int(pr[1])
		var p_rx_base: float = float(pr[2])
		var p_ry_base: float = float(pr[3])
		for k: int in range(p_cnt):
			var ang: float = TAU * float(k) / float(p_cnt) + float(r_idx) * 0.42 + rng.randf_range(-0.18, 0.18)
			var rr: float = ring_rad + rng.randf_range(-0.010, 0.008)
			var px: float = cos(ang) * rr
			var pz: float = sin(ang) * rr
			var p_rx: float = p_rx_base * rng.randf_range(0.82, 1.24)
			var p_rz: float = p_rx * rng.randf_range(0.68, 0.96)
			var p_ry: float = p_ry_base * rng.randf_range(0.85, 1.20)
			var py: float = soil_y + lerpf(0.004, 0.000, clampf(rr / maxf(0.05, inner_r), 0.0, 1.0)) + p_ry * 0.32
			var shade_jit: float = rng.randf_range(0.84, 0.98)
			var p_lo := Color(0.68 * shade_jit, 0.69 * shade_jit, 0.73 * shade_jit)
			var p_hi := Color(0.88 * shade_jit, 0.87 * shade_jit, 0.84 * shade_jit)
			_add_pebble(b, "pebble_white", Vector3(px, py, pz), p_rx, p_ry, p_rz, rng.randf() * TAU, rng.randf_range(-0.18, 0.18), p_lo, p_hi)

	# 4. Cụm 8-10 cuống lá Kim tiền (Zamioculcas) mọng thẳng vươn xiên tỏa tròn từ y ≈ 0.41m lên y = total_height (0.92m)
	var avail_h: float = maxf(0.24, total_height - soil_y - 0.029)  # trừ chiều dài lá chóp đỉnh để đỉnh AABB khớp ~0.92m
	var max_reach: float = maxf(0.14, canopy_radius - 0.068)      # trừ lá chét ngoài cùng (~6.8cm) để BK tán khớp 0.36m
	var leaf_sc: float = clampf(total_height / 0.92, 0.72, 1.35)

	# Chia 3 tầng tự nhiên: tầng lõi đứng cao (30%), tầng giữa xòe đều (40%), tầng ngoài vươn rộng (30%)
	var n_inner: int = maxi(2, int(roundf(float(stem_count) * 0.30)))
	var n_mid: int = maxi(2, int(roundf(float(stem_count) * 0.40)))
	var n_outer: int = maxi(2, stem_count - n_inner - n_mid)

	var base_root_y: float = soil_y - 0.008

	# Tầng 1 (lõi cao vươn đứng lên y = 0.86..0.92m, mặt chính +Z mở đẹp)
	for i: int in range(n_inner):
		var yaw: float = TAU * float(i) / float(n_inner) + 0.32 + rng.randf_range(-0.18, 0.18)
		var r_off: float = rng.randf_range(0.012, 0.032)
		var root_p := Vector3(sin(yaw) * r_off, base_root_y, cos(yaw) * r_off)
		var h_frac: float = 1.00 if i == 0 else rng.randf_range(0.90, 0.97)
		var st_h: float = avail_h * h_frac
		var st_reach: float = max_reach * rng.randf_range(0.28, 0.44)
		_add_zz_stem(b, root_p, yaw, st_h, st_reach, 0.016, 0.0135, 6, leaf_sc * 1.02, false, rng)

	# Tầng 2 (giữa xiên 30..40° tạo khối tán dày tròn đầy 360°)
	for i: int in range(n_mid):
		var yaw: float = TAU * (float(i) + 0.5) / float(n_mid) + 0.15 + rng.randf_range(-0.16, 0.16)
		var r_off: float = rng.randf_range(0.030, 0.052)
		var root_p := Vector3(sin(yaw) * r_off, base_root_y, cos(yaw) * r_off)
		var st_h: float = avail_h * rng.randf_range(0.74, 0.86)
		var st_reach: float = max_reach * rng.randf_range(0.62, 0.80)
		_add_zz_stem(b, root_p, yaw, st_h, st_reach, 0.022, 0.0125, 5, leaf_sc * 0.98, false, rng)

	# Tầng 3 (ngoài vươn xiên rộng chạm chuẩn BK tán 0.36m, mặt chính +Z có nhánh tỏa duyên dáng)
	for i: int in range(n_outer):
		var yaw: float = TAU * float(i) / float(n_outer) + 0.62 + rng.randf_range(-0.16, 0.16)
		var r_off: float = rng.randf_range(0.046, 0.068)
		var root_p := Vector3(sin(yaw) * r_off, base_root_y, cos(yaw) * r_off)
		var st_h: float = avail_h * rng.randf_range(0.50, 0.66)
		var st_reach: float = max_reach * rng.randf_range(0.86, 1.00)
		_add_zz_stem(b, root_p, yaw, st_h, st_reach, 0.026, 0.0115, 5, leaf_sc * 0.94, false, rng)

	# 2 chồi mầm non xanh cốm tươi mọc xen sát tâm chậu (đặc trưng chậu Kim tiền khỏe đẹp)
	for j: int in range(2):
		var y_yaw: float = 0.95 + float(j) * PI + rng.randf_range(-0.35, 0.35)
		var r_off: float = rng.randf_range(0.016, 0.038)
		var root_p := Vector3(sin(y_yaw) * r_off, base_root_y, cos(y_yaw) * r_off)
		var y_h: float = avail_h * rng.randf_range(0.38, 0.48)
		var y_reach: float = max_reach * rng.randf_range(0.24, 0.38)
		_add_zz_stem(b, root_p, y_yaw, y_h, y_reach, 0.010, 0.0095, 3, leaf_sc * 0.80, true, rng)

	root.add_child(b.commit("ChauSuTrangCayKimTienMesh", true))
