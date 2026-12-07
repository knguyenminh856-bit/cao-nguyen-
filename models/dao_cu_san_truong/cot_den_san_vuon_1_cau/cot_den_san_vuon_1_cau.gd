@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cột Đèn Sân Vườn Gang Đen 1 Quả Cầu Trắng Lối Đi (tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5243.jpg, IMG_5246.jpg, IMG_5390.jpg, IMG_5391.jpg & a443cd2602_s144.
## Tỉ lệ 1 u = 1 m = 32 texels. Origin (0, 0, 0) tại tâm mặt đáy móng bê tông tiếp đất (min_y = 0.0), mặt trước hướng +Z.

const BASE_CONCRETE_W := 0.36

# Bảng sắc độ vertex AO cân bằng cho gang đúc đen ánh rêu (nổi khối cả mặt tối lẫn mặt nắng) & bê tông ấm
const AO_UNDER := Color(0.50, 0.54, 0.60)
const AO_DARK := Color(0.60, 0.63, 0.67)
const AO_VALLEY := Color(0.54, 0.58, 0.63)
const AO_MID := Color(0.76, 0.78, 0.80)
const AO_HI := Color(0.86, 0.88, 0.88)
const AO_CREST := Color(0.94, 0.95, 0.93)

const CONC_DARK := Color(0.58, 0.59, 0.60)
const CONC_MID := Color(0.76, 0.76, 0.74)
const CONC_HI := Color(0.87, 0.86, 0.83)

@export_range(1.90, 3.80, 0.05) var post_height: float = 2.85:
	set(v):
		post_height = clampf(v, 1.90, 3.80)
		_queue()

@export_range(0.22, 0.44, 0.01) var globe_diameter: float = 0.32:
	set(v):
		globe_diameter = clampf(v, 0.22, 0.44)
		_queue()

@export var show_concrete_base: bool = true:
	set(v):
		show_concrete_base = v
		_queue()

@export_range(0.03, 0.18, 0.005) var concrete_base_height: float = 0.04:
	set(v):
		concrete_base_height = clampf(v, 0.03, 0.18)
		_queue()

@export_range(0.0, 2.5, 0.05) var lamp_emissive: float = 0.0:
	set(v):
		lamp_emissive = clampf(v, 0.0, 2.5)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


static func clear_caches() -> void:
	pass


func footprint_world() -> Rect2:
	var half: float = BASE_CONCRETE_W * 0.5 if show_concrete_base else 0.172
	var r := Rect2(-half, -half, half * 2.0, half * 2.0)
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
	var mats: Dictionary = {
		"concrete_base": Kit._smat(
			14,
			["#353639", "#515253", "#70706d", "#929089"],
			{"texel": 32.0, "course": 0.0, "rough": 0.94, "spec": 0.05, "bump": 0.44, "moss": 0.26}
		),
		"cast_iron_base": Kit._smat(
			11,
			["#12191c", "#1f2a2d", "#2e3d3f", "#435555"],
			{"texel": 32.0, "rough": 0.58, "spec": 0.30, "bump": 0.26, "moss": 0.08}
		),
		"cast_iron_shaft": Kit._smat(
			11,
			["#12191c", "#1f2a2d", "#2f3e40", "#445656"],
			{"texel": 32.0, "rough": 0.52, "spec": 0.34, "bump": 0.14}
		),
		"rubber_gasket": Kit._smat(
			11,
			["#0b0d11", "#13171d", "#1c222a", "#282f39"],
			{"texel": 32.0, "rough": 0.88, "spec": 0.06, "bump": 0.04}
		),
		"bolt_steel": Kit._smat(
			11,
			["#20252c", "#343c46", "#4f5966", "#707b88"],
			{"texel": 32.0, "rough": 0.42, "spec": 0.50, "bump": 0.06}
		),
		"globe_white": Kit._smat(
			11,
			["#5c6573", "#798392", "#959fac", "#aeb4bd"],
			{
				"texel": 32.0,
				"rough": 0.68,
				"spec": 0.14,
				"bump": 0.01,
				"emissive": lamp_emissive,
				"emit_color": Color("#fff2cc"),
			}
		),
	}
	return mats


## Tạo vòng điểm N đỉnh dạng tròn, bát giác đều chính xác (n chia hết cho 8), hoặc khía rãnh dọc xen kẽ.
## mode: 0 = tròn, 1 = bát giác đều (nội suy tuyến tính chính xác giữa 8 góc), 2 = khía rãnh dọc (chẵn = gờ, lẻ = rãnh).
func _make_ring(n: int, y: float, r_base: float, mode: int = 0, amp: float = 0.0, phase: float = 0.0) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	pts.resize(n)
	if mode == 1 and (n % 8) == 0:
		var segs_per_side: int = n / 8
		for s: int in range(8):
			var a0: float = phase + TAU * float(s) / 8.0
			var a1: float = phase + TAU * float(s + 1) / 8.0
			var p0 := Vector3(cos(a0) * r_base, y, sin(a0) * r_base)
			var p1 := Vector3(cos(a1) * r_base, y, sin(a1) * r_base)
			for k: int in range(segs_per_side):
				var t: float = float(k) / float(segs_per_side)
				pts[s * segs_per_side + k] = p0.lerp(p1, t)
		return pts

	for i: int in range(n):
		var ang: float = phase + TAU * float(i) / float(n)
		var r: float = r_base
		if mode == 2:
			r = r_base + (amp if (i % 2) == 0 else -amp)
		pts[i] = Vector3(cos(ang) * r, y, sin(ang) * r)
	return pts


## Tạo vòng hình vuông vát 4 góc đứng (8 đỉnh) giữ đúng kích thước phủ bì [-hw, +hw].
func _make_chamfered_square_ring(hw: float, ch: float, y: float) -> Array[Vector3]:
	var c: float = clampf(ch, 0.002, hw * 0.4)
	var pts: Array[Vector3] = [
		Vector3(hw, y, hw - c),
		Vector3(hw - c, y, hw),
		Vector3(-hw + c, y, hw),
		Vector3(-hw, y, hw - c),
		Vector3(-hw, y, -hw + c),
		Vector3(-hw + c, y, -hw),
		Vector3(hw - c, y, -hw),
		Vector3(hw, y, -hw + c),
	]
	return pts


func _make_ring_colors(n: int, base_col: Color, mode: int, valley_col: Color, crest_col: Color) -> Array[Color]:
	var cols: Array[Color] = []
	cols.resize(n)
	for i: int in range(n):
		if mode == 2:
			cols[i] = crest_col if (i % 2) == 0 else valley_col
		else:
			cols[i] = base_col
	return cols


## Nối dải 2 vòng điểm cùng số đỉnh N thành lưới kín với pháp tuyến chuẩn hướng ngoài (kể cả gầm nhô & mặt trên).
func _loft_profile_rings(
	b: Builder,
	key: String,
	ring_a: Array[Vector3],
	ring_b: Array[Vector3],
	cols_a: Array[Color],
	cols_b: Array[Color],
	r_a: float,
	r_b: float,
	y_a: float,
	y_b: float,
	phase: float = 0.0,
	smooth_radial: bool = false
) -> void:
	var n: int = ring_a.size()
	if n == 0 or n != ring_b.size():
		return
	var dr: float = r_b - r_a
	var dy: float = y_b - y_a
	var n2d := Vector2(dy, -dr)
	if n2d.length_squared() < 1e-12:
		return
	n2d = n2d.normalized()

	for i: int in range(n):
		var j: int = (i + 1) % n
		var a0: Vector3 = ring_a[i]
		var a1: Vector3 = ring_a[j]
		var b0: Vector3 = ring_b[i]
		var b1: Vector3 = ring_b[j]
		var ca0: Color = cols_a[i]
		var ca1: Color = cols_a[j]
		var cb0: Color = cols_b[i]
		var cb1: Color = cols_b[j]

		var ang_i: float = phase + TAU * float(i) / float(n)
		var ang_j: float = phase + TAU * float(j) / float(n)
		var mid_xz := Vector2((a0.x + a1.x + b0.x + b1.x) * 0.25, (a0.z + a1.z + b0.z + b1.z) * 0.25)
		var radial_dir: Vector2 = mid_xz.normalized() if mid_xz.length_squared() > 1e-10 else Vector2(cos(ang_i), sin(ang_i))
		var ref_out := Vector3(radial_dir.x * n2d.x, n2d.y, radial_dir.y * n2d.x).normalized()

		if smooth_radial:
			var ni := Vector3(cos(ang_i) * n2d.x, n2d.y, sin(ang_i) * n2d.x).normalized()
			var nj := Vector3(cos(ang_j) * n2d.x, n2d.y, sin(ang_j) * n2d.x).normalized()
			b.tri(key, [a0, a1, b1], [ni, nj, nj], Builder.NO_UV, [ca0, ca1, cb1])
			b.tri(key, [a0, b1, b0], [ni, nj, ni], Builder.NO_UV, [ca0, cb1, cb0])
		else:
			var e_h: Vector3 = a1 - a0
			var e_v: Vector3 = b0 - a0
			var fn: Vector3 = e_h.cross(e_v)
			if fn.length_squared() < 1e-12:
				fn = ref_out
			else:
				fn = fn.normalized()
				if fn.dot(ref_out) < 0.0:
					fn = -fn
			b.tri(key, [a0, a1, b1], [fn, fn, fn], Builder.NO_UV, [ca0, ca1, cb1])
			b.tri(key, [a0, b1, b0], [fn, fn, fn], Builder.NO_UV, [ca0, cb1, cb0])


func _cap_ring(b: Builder, key: String, ring: Array[Vector3], center: Vector3, normal_dir: Vector3, edge_col: Color, center_col: Color) -> void:
	var n: int = ring.size()
	var n_norm: Vector3 = normal_dir.normalized()
	for i: int in range(n):
		var j: int = (i + 1) % n
		if ring[i].distance_squared_to(ring[j]) < 1e-10:
			continue
		b.tri(key, [ring[i], ring[j], center], [n_norm, n_norm, n_norm], Builder.NO_UV, [edge_col, edge_col, center_col])


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	var base_y: float = concrete_base_height if show_concrete_base else 0.0
	var r_globe: float = globe_diameter * 0.5
	var y_globe_c: float = maxf(base_y + 1.18, post_height - r_globe)
	var y_cup_top: float = y_globe_c - r_globe * 0.715
	var y_cup_bot: float = y_cup_top - 0.100
	var y_cap_bot: float = y_cup_bot - 0.208
	var y_shaft_bot: float = base_y + 0.745

	if show_concrete_base:
		_build_concrete_pedestal(b, concrete_base_height)

	_build_cast_iron_base(b, base_y)
	_build_fluted_shaft(b, y_shaft_bot, y_cap_bot)
	_build_top_capital_and_cup(b, y_cap_bot, y_cup_bot, y_cup_top, r_globe)
	_build_pmma_globe(b, y_globe_c, r_globe)

	var mi: MeshInstance3D = b.commit("CotDenSanVuon1CauMesh", true)
	root.add_child(mi)


func _build_concrete_pedestal(b: Builder, h: float) -> void:
	# Móng bê tông vuông thấp sát đất (mặc định 0.36 x 0.36 x 0.04m đúng a443cd2602_s144 & IMG_5390), đóng kín đáy y=0.0
	var hw0: float = BASE_CONCRETE_W * 0.5
	var hw1: float = hw0 - 0.002
	var hw2: float = hw0 - 0.011
	var y_bev: float = maxf(0.012, h - 0.011)

	var r0: Array[Vector3] = _make_chamfered_square_ring(hw0, 0.008, 0.0)
	var r1: Array[Vector3] = _make_chamfered_square_ring(hw1, 0.009, y_bev)
	var r2: Array[Vector3] = _make_chamfered_square_ring(hw2, 0.011, h)

	var c0: Array[Color] = _make_ring_colors(8, CONC_DARK, 0, CONC_DARK, CONC_DARK)
	var c1: Array[Color] = _make_ring_colors(8, CONC_MID, 0, CONC_MID, CONC_MID)
	var c2: Array[Color] = _make_ring_colors(8, CONC_HI, 0, CONC_HI, CONC_HI)

	_cap_ring(b, "concrete_base", r0, Vector3(0.0, 0.0, 0.0), Vector3.DOWN, CONC_DARK, CONC_DARK)
	_loft_profile_rings(b, "concrete_base", r0, r1, c0, c1, hw0, hw1, 0.0, y_bev, 0.0, false)
	_loft_profile_rings(b, "concrete_base", r1, r2, c1, c2, hw1, hw2, y_bev, h, 0.0, false)
	_cap_ring(b, "concrete_base", r2, Vector3(0.0, h, 0.0), Vector3.UP, CONC_MID, CONC_HI)


func _build_cast_iron_base(b: Builder, base_y: float) -> void:
	# Đế gang đúc bát giác 8 cạnh giật 3 bậc loe rộng (r = 0.168 -> 0.098m) + cụm cổ thắt đôi + bầu phình 16 rãnh cổ điển vươn tới y ~0.785m
	var n: int = 32
	var phase: float = PI / 8.0

	# [dy, radius, mode (0=tròn,1=bát giác,2=16 rãnh), amp, color, smooth]
	var stations: Array = [
		# Bậc bát giác 1 (chân đế rộng sát móng bê tông, r = 0.168m)
		[0.000, 0.168, 1, 0.000, AO_DARK, false],
		[0.016, 0.167, 1, 0.000, AO_MID, false],
		[0.022, 0.162, 1, 0.000, AO_MID, false],
		[0.092, 0.158, 1, 0.000, AO_HI, false],
		[0.112, 0.140, 1, 0.000, AO_CREST, false],
		# Bậc bát giác 2 (tầng trung giật cấp có gờ phào nổi)
		[0.122, 0.136, 1, 0.000, AO_DARK, false],
		[0.134, 0.143, 1, 0.000, AO_HI, false],
		[0.146, 0.135, 1, 0.000, AO_MID, false],
		[0.205, 0.124, 1, 0.000, AO_HI, false],
		[0.228, 0.110, 1, 0.000, AO_CREST, false],
		# Bậc bát giác 3 (thân bát giác thuôn mang nắp kỹ thuật sau -Z)
		[0.240, 0.108, 1, 0.000, AO_MID, false],
		[0.312, 0.094, 1, 0.000, AO_HI, false],
		# Cổ thắt 2 vòng tiện tròn sâu sắc nét
		[0.324, 0.088, 0, 0.000, AO_DARK, true],
		[0.342, 0.104, 0, 0.000, AO_HI, true],
		[0.358, 0.084, 0, 0.000, AO_UNDER, true],
		[0.376, 0.098, 0, 0.000, AO_HI, true],
		[0.390, 0.079, 0, 0.000, AO_DARK, true],
		# Vòng chỉ chân bầu (astragal) + Bầu gang phình lớn 16 rãnh khía dáng bình hoa cổ điển (y = 0.43..0.68m)
		[0.402, 0.086, 0, 0.000, AO_HI, true],
		[0.412, 0.082, 0, 0.000, AO_DARK, true],
		[0.440, 0.098, 2, 0.0056, AO_MID, false],
		[0.488, 0.105, 2, 0.0072, AO_HI, false],
		[0.542, 0.095, 2, 0.0064, AO_HI, false],
		[0.596, 0.077, 2, 0.0046, AO_MID, false],
		[0.634, 0.065, 0, 0.000, AO_DARK, true],
		# Vòng chỉ cổ bầu + Vành tán loe nổi rõ phía trên bầu (có gầm nghiêng hướng xuống)
		[0.646, 0.073, 0, 0.000, AO_HI, true],
		[0.656, 0.066, 0, 0.000, AO_UNDER, true],
		[0.678, 0.088, 0, 0.000, AO_HI, true],
		[0.696, 0.090, 0, 0.000, AO_CREST, true],
		[0.708, 0.070, 0, 0.000, AO_HI, true],
		[0.730, 0.056, 0, 0.000, AO_MID, true],
		[0.748, 0.047, 0, 0.000, AO_MID, true],
	]

	var rings: Array = []
	var col_rings: Array = []
	for st: Array in stations:
		var y: float = base_y + float(st[0])
		var rad: float = float(st[1])
		var mode: int = int(st[2])
		var amp: float = float(st[3])
		var col: Color = st[4]
		rings.append(_make_ring(n, y, rad, mode, amp, phase))
		col_rings.append(_make_ring_colors(n, col, mode, AO_VALLEY, AO_CREST))

	# Đóng kín đáy gang tiếp xúc móng bê tông (bottom = true)
	_cap_ring(b, "cast_iron_base", rings[0], Vector3(0.0, base_y, 0.0), Vector3.DOWN, AO_DARK, AO_DARK)
	for idx: int in range(stations.size() - 1):
		var st_a: Array = stations[idx]
		var st_b: Array = stations[idx + 1]
		var use_smooth: bool = bool(st_a[5]) and bool(st_b[5])
		_loft_profile_rings(
			b,
			"cast_iron_base",
			rings[idx],
			rings[idx + 1],
			col_rings[idx],
			col_rings[idx + 1],
			float(st_a[1]),
			float(st_b[1]),
			base_y + float(st_a[0]),
			base_y + float(st_b[0]),
			phase,
			use_smooth
		)
	var last_y: float = base_y + float(stations[stations.size() - 1][0])
	_cap_ring(b, "cast_iron_base", rings[rings.size() - 1], Vector3(0.0, last_y, 0.0), Vector3.UP, AO_MID, AO_MID)

	# 4 tai gá + vòng đệm + bu-lông neo ở 4 góc chéo 45° kẹp đế bát giác rộng vào móng bê tông (nằm gọn trong 0.36x0.36m)
	for k: int in range(4):
		var ang: float = PI * 0.25 + float(k) * PI * 0.5
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var lug_rot := Basis(Vector3.UP, -ang)
		var lug_xf := Transform3D(lug_rot, dir * 0.160 + Vector3(0.0, base_y + 0.007, 0.0))
		b.box("cast_iron_base", lug_xf, Vector3(0.028, 0.014, 0.028), AO_DARK, AO_MID, true)
		var wash_xf := Transform3D(Basis(), dir * 0.164 + Vector3(0.0, base_y + 0.014, 0.0))
		b.prism("bolt_steel", wash_xf, 8, 0.010, 0.010, 0.003, AO_DARK, AO_MID, true)
		var bolt_xf := Transform3D(Basis(), dir * 0.164 + Vector3(0.0, base_y + 0.017, 0.0))
		b.prism("bolt_steel", bolt_xf, 6, 0.007, 0.007, 0.009, AO_MID, AO_CREST, true)

	# Nắp cửa kỹ thuật dây điện phẳng gọn có khe viền âm ở mặt sau (-Z) trên bậc bát giác 3
	var door_rot := Basis(Vector3.RIGHT, deg_to_rad(10.5))
	var door_xf := Transform3D(door_rot, Vector3(0.0, base_y + 0.275, -0.095))
	b.box("rubber_gasket", door_xf, Vector3(0.058, 0.060, 0.005), AO_DARK, AO_DARK, true)
	var plate_xf := door_xf * Transform3D(Basis(), Vector3(0.0, 0.0, -0.0022))
	b.box("cast_iron_base", plate_xf, Vector3(0.052, 0.054, 0.0045), AO_MID, AO_HI, true)
	for sy: float in [-0.017, 0.017]:
		var screw_xf := plate_xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, sy, -0.0024))
		b.prism("bolt_steel", screw_xf, 6, 0.0034, 0.0034, 0.0028, AO_MID, AO_CREST, true)


func _build_fluted_shaft(b: Builder, y_bot: float, y_top: float) -> void:
	# Thân ống trụ thép 12 rãnh dọc (24 đỉnh) thuôn đều từ Ø 0.090m xuống Ø 0.065m
	var n: int = 24
	var r_bot: float = 0.0450
	var r_top: float = 0.0325
	var y0: float = y_bot - 0.004
	var y1: float = y_bot + 0.022
	var y2: float = y_top - 0.022
	var y3: float = y_top + 0.006

	var ring0: Array[Vector3] = _make_ring(n, y0, r_bot * 0.98, 0, 0.0, 0.0)
	var ring1: Array[Vector3] = _make_ring(n, y1, r_bot * 0.965, 2, r_bot * 0.072, 0.0)
	var ring2: Array[Vector3] = _make_ring(n, y2, r_top * 0.965, 2, r_top * 0.072, 0.0)
	var ring3: Array[Vector3] = _make_ring(n, y3, r_top * 0.99, 0, 0.0, 0.0)

	var c0: Array[Color] = _make_ring_colors(n, AO_DARK, 0, AO_DARK, AO_DARK)
	var c1: Array[Color] = _make_ring_colors(n, AO_MID, 2, AO_VALLEY, AO_CREST)
	var c2: Array[Color] = _make_ring_colors(n, AO_HI, 2, AO_VALLEY.lerp(AO_MID, 0.25), AO_CREST)
	var c3: Array[Color] = _make_ring_colors(n, AO_MID, 0, AO_MID, AO_MID)

	_loft_profile_rings(b, "cast_iron_shaft", ring0, ring1, c0, c1, r_bot * 0.98, r_bot * 0.965, y0, y1, 0.0, false)
	_loft_profile_rings(b, "cast_iron_shaft", ring1, ring2, c1, c2, r_bot * 0.965, r_top * 0.965, y1, y2, 0.0, false)
	_loft_profile_rings(b, "cast_iron_shaft", ring2, ring3, c2, c3, r_top * 0.965, r_top * 0.99, y2, y3, 0.0, false)


func _build_top_capital_and_cup(b: Builder, y_cap_bot: float, y_cup_bot: float, y_cup_top: float, r_globe: float) -> void:
	# Cổ đèn tiện 3 vòng gờ tròn đậm nét (IMG_5390 góc trái trên) + chén đế nhôm loe rộng đỡ quả cầu (IMG_5243)
	var n: int = 24
	var r_cup_out: float = r_globe * 0.785
	var r_cup_lip: float = r_globe * 0.810
	var r_cup_in: float = r_globe * 0.715

	var stations: Array = [
		[y_cap_bot, 0.032, AO_UNDER],
		[y_cap_bot + 0.008, 0.047, AO_UNDER],
		[y_cap_bot + 0.024, 0.049, AO_MID],
		[y_cap_bot + 0.034, 0.041, AO_DARK],
		# Vòng tiện 1 (đậm rõ)
		[y_cap_bot + 0.050, 0.058, AO_HI],
		[y_cap_bot + 0.072, 0.058, AO_CREST],
		[y_cap_bot + 0.084, 0.042, AO_UNDER],
		# Vòng tiện 2 (lớn nhất)
		[y_cap_bot + 0.102, 0.062, AO_HI],
		[y_cap_bot + 0.126, 0.062, AO_CREST],
		[y_cap_bot + 0.138, 0.043, AO_UNDER],
		# Vòng tiện 3
		[y_cap_bot + 0.156, 0.058, AO_HI],
		[y_cap_bot + 0.176, 0.057, AO_CREST],
		[y_cap_bot + 0.192, 0.043, AO_DARK],
		# Cổ thắt vươn loe rộng thành chén đỡ quả cầu (IMG_5243)
		[y_cup_bot, 0.046, AO_DARK],
		[lerpf(y_cup_bot, y_cup_top, 0.28), lerpf(0.048, r_cup_out, 0.24), AO_UNDER],
		[lerpf(y_cup_bot, y_cup_top, 0.62), lerpf(0.048, r_cup_out, 0.70), AO_MID],
		[y_cup_top - 0.015, r_cup_out, AO_HI],
		[y_cup_top - 0.005, r_cup_lip, AO_CREST],
		[y_cup_top, r_cup_lip - 0.004, AO_CREST],
		[y_cup_top, r_cup_in, AO_MID],
		[y_cup_top - 0.022, r_cup_in - 0.008, AO_DARK],
	]

	var rings: Array = []
	var cols: Array = []
	for st: Array in stations:
		var y: float = float(st[0])
		var r: float = float(st[1])
		var c: Color = st[2]
		rings.append(_make_ring(n, y, r, 0, 0.0, 0.0))
		cols.append(_make_ring_colors(n, c, 0, c, c))

	for idx: int in range(stations.size() - 1):
		var st_a: Array = stations[idx]
		var st_b: Array = stations[idx + 1]
		_loft_profile_rings(
			b,
			"cast_iron_shaft",
			rings[idx],
			rings[idx + 1],
			cols[idx],
			cols[idx + 1],
			float(st_a[1]),
			float(st_b[1]),
			float(st_a[0]),
			float(st_b[0]),
			0.0,
			true
		)
	var inner_y: float = float(stations[stations.size() - 1][0])
	_cap_ring(b, "cast_iron_shaft", rings[rings.size() - 1], Vector3(0.0, inner_y, 0.0), Vector3.UP, AO_DARK, AO_DARK)

	# Gioăng cao su đen mỏng ôm khít chân quả cầu tại lòng chén nhôm
	var g_r0: float = r_globe * 0.720
	var g_r1: float = r_globe * 0.696
	var gr0: Array[Vector3] = _make_ring(n, y_cup_top - 0.002, g_r0, 0, 0.0, 0.0)
	var gr1: Array[Vector3] = _make_ring(n, y_cup_top + 0.008, g_r1, 0, 0.0, 0.0)
	var gc: Array[Color] = _make_ring_colors(n, AO_DARK, 0, AO_DARK, AO_DARK)
	_loft_profile_rings(b, "rubber_gasket", gr0, gr1, gc, gc, g_r0, g_r1, y_cup_top - 0.002, y_cup_top + 0.008, 0.0, true)

	# 3 chốt vít hãm gọn nhẹ (5.5mm) bố trí đều 120° quanh mép chén nhôm đỡ đèn
	for k: int in range(3):
		var ang: float = float(k) * TAU / 3.0 + PI * 0.5
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var knob_y: float = y_cup_top - 0.011
		var knob_basis := Basis(Vector3.UP, -ang) * Basis(Vector3.BACK, -PI * 0.5)
		var knob_xf := Transform3D(knob_basis, dir * (r_cup_out - 0.001) + Vector3(0.0, knob_y, 0.0))
		b.prism("bolt_steel", knob_xf, 6, 0.0046, 0.0046, 0.0055, AO_DARK, AO_HI, true)


func _build_pmma_globe(b: Builder, y_center: float, radius: float) -> void:
	# Quả cầu PMMA trắng sữa Ø 0.32m: giữ khối cầu 3D rõ & tách biên sạch ở cả góc nắng gắt (view_back)
	var lon_segs: int = 24
	var lat_segs: int = 16
	var center := Vector3(0.0, y_center, 0.0)
	var col_bot := Color(0.58, 0.62, 0.70)
	var col_mid := Color(0.70, 0.73, 0.77)
	var col_top := Color(0.78, 0.79, 0.80)

	for i: int in range(lat_segs):
		var t0: float = float(i) / float(lat_segs)
		var t1: float = float(i + 1) / float(lat_segs)
		var phi0: float = -PI * 0.5 + PI * t0
		var phi1: float = -PI * 0.5 + PI * t1

		var y0: float = sin(phi0)
		var r0: float = cos(phi0)
		var y1: float = sin(phi1)
		var r1: float = cos(phi1)

		var c0: Color = col_bot.lerp(col_mid, clampf(t0 * 2.0, 0.0, 1.0)) if t0 < 0.5 else col_mid.lerp(col_top, clampf((t0 - 0.5) * 2.0, 0.0, 1.0))
		var c1: Color = col_bot.lerp(col_mid, clampf(t1 * 2.0, 0.0, 1.0)) if t1 < 0.5 else col_mid.lerp(col_top, clampf((t1 - 0.5) * 2.0, 0.0, 1.0))

		for j: int in range(lon_segs):
			var th0: float = TAU * float(j) / float(lon_segs)
			var th1: float = TAU * float(j + 1) / float(lon_segs)

			var n00 := Vector3(cos(th0) * r0, y0, sin(th0) * r0).normalized()
			var n10 := Vector3(cos(th1) * r0, y0, sin(th1) * r0).normalized()
			var n11 := Vector3(cos(th1) * r1, y1, sin(th1) * r1).normalized()
			var n01 := Vector3(cos(th0) * r1, y1, sin(th0) * r1).normalized()

			var p00: Vector3 = center + n00 * radius
			var p10: Vector3 = center + n10 * radius
			var p11: Vector3 = center + n11 * radius
			var p01: Vector3 = center + n01 * radius

			if i > 0:
				b.tri("globe_white", [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
			if i < lat_segs - 1:
				b.tri("globe_white", [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])
