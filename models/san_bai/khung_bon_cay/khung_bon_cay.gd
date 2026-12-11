@tool
extends "res://hd2d/core/gen.gd"
## Khung 9 Bồn Cây Bó Vỉa Bê Tông Đúc Sẵn (Có Hốc Lỗ Thoát Nước Chữ Nhật & Mạch Ghép Vữa 3D) + Bồn Hoa Tròn Trung Tâm Xây Gạch Đỏ Mũ Đá (1 u = 1 m = 32 texels).
## Gốc Origin (0, 0, 0) ứng với tọa độ thế giới (+32.15, 0.0, +6.00).
## Khớp sát sơ đồ gốc & ảnh thực địa (IMG_5222, IMG_5278, IMG_5288, a443cd2602_s052..057, 3a76705be9_s006..013):
## - Cụm trung tâm tại (33.45, +17.55): Bồn hoa tròn R = 2.40 u, cao 0.32 u, 48 đoạn mịn, chân đế vữa xám miết gờ vát sát mặt đường + thân gạch đỏ cam sáng rõ mạch vữa kèm AO bóng đổ gầm mũ + vành mũ đá rộng 0.18 u đua 4.4 cm vát 2 cạnh + lòng cỏ vồng nhẹ 2 lớp Ring AO đất ẩm.
## - Hai cánh cỏ G5 & G6 ôm sát theo cung R_arc = 2.95 u (khe vòng cung 0.55 u), 2 đầu lối vào Bắc/Nam rộng 1.46 m (X = 32.72 .. 34.18) góc vuông 90° sắc gọn (R_tip = 0.04 u, R_throat = 0.12 u).
## - G1..G9: Bó vỉa bê tông đúc sẵn xám xi măng phong hóa, chia viên ~0.98 m (cạnh thẳng) / ~0.72 m (cung bo) bằng rãnh mạch vữa 3D chữ V vuông góc, kèm hốc lỗ thoát nước chữ nhật âm 3D (0.12 m × 0.055 m) sát cốt đường bê tông (+0.028 u) và 2 lớp Ring AO đất ẩm/rêu mượt vào thảm cỏ (0 cây cối rời).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

# Mirrored owner-approved right trapezoids. All values are campus X/Z metres.
# Broad side faces the U; the north/south path offsets and curb Z are unchanged.
const SIDE_BED_REFLECT_X2 := 66.9
const SIDE_BED_WEST: Array[Vector2] = [Vector2(2.65,13.9), Vector2(16.55,13.9),
	Vector2(16.55,21.2), Vector2(9.75,21.2)]
const SIDE_BED_OLD_W: Array[Vector2] = [Vector2(3.1,13.9),Vector2(16.1,13.9),Vector2(16.1,21.2),Vector2(8.6,21.2),Vector2(3.1,15.2)]
const SIDE_BED_OLD_E: Array[Vector2] = [Vector2(49.9,13.9),Vector2(62.7,13.9),Vector2(62.7,15.2),Vector2(57.2,21.2),Vector2(49.9,21.2)]

static func side_bed_corners(east: bool, original: bool = false) -> Array[Vector2]:
	if original:
		return SIDE_BED_OLD_E if east else SIDE_BED_OLD_W
	if not east:
		return SIDE_BED_WEST
	var right: Array[Vector2] = []
	for i in range(SIDE_BED_WEST.size() - 1, -1, -1):
		var v: Vector2 = SIDE_BED_WEST[i]
		right.append(Vector2(SIDE_BED_REFLECT_X2 - v.x, v.y))
	return right

static func side_bed_radii(east: bool, original: bool = false) -> Array:
	if original:
		return [0.90, 0.90, 1.15, 1.15, 0.90] if east else [0.90, 0.90, 0.90, 1.15, 1.15]
	return [1.15, 0.90, 0.90, 0.90] if east else [0.90, 0.90, 0.90, 1.15]

static func side_bed_outline(east: bool, original: bool = false, cache: Dictionary = {}) -> PackedVector2Array:
	var key := int(east) + 2 * int(original)
	if not cache.has(key):
		cache[key] = PackedVector2Array(_build_filleted_ring(side_bed_corners(east, original), side_bed_radii(east, original), 0.0, 14))
	return cache[key]

# Only the swept visible edge is authorized to change. Keep pre-existing
# helper behavior outside BOTH actual footprints; correcting unrelated old
# box corners would alter more area than the owner approved.
static func side_bed_mask(x: float, z: float, cache: Dictionary = {}) -> bool:
	if z < 13.9 or z > 21.2 or x < 2.65 or x > 64.25 or (x > 16.55 and x < 49.9):
		return false
	var east := x > 33.45
	var p := Vector2(x, z)
	if Geometry2D.is_point_in_polygon(p, side_bed_outline(east, false, cache)):
		return true
	if Geometry2D.is_point_in_polygon(p, side_bed_outline(east, true, cache)):
		return false
	return (x >= 49.9 and x <= 62.7) if east else (x >= 3.1 and x <= 16.1)

const ORIGIN_W := Vector2(32.15, 6.00)
const ROUNDABOUT_W := Vector2(33.45, 17.55)

# Bộ màu bó vỉa bê tông đúc sẵn G1..G9 ("bo_via_bon_cay") — AO 4 dải theo Y, vát 2 cạnh, rãnh mạch vữa U phẳng 3D & hốc thoát nước
const CURB_COL_TOP := Color(0.92, 0.92, 0.90)
const CURB_COL_TOP_IN := Color(0.82, 0.82, 0.80)
const CURB_COL_BEVEL_HI := Color(0.97, 0.97, 0.95)
const CURB_COL_CHAMFER_LO := Color(0.84, 0.85, 0.84)
const CURB_COL_SIDE_HI := Color(0.78, 0.79, 0.78)
const CURB_COL_SIDE_MID := Color(0.60, 0.61, 0.61)
const CURB_COL_LO := Color(0.34, 0.34, 0.35)
const CURB_COL_FOOT_DARK := Color(0.15, 0.15, 0.15)
const CURB_COL_TOE_DAMP := Color(0.15, 0.14, 0.14)
const CURB_COL_WEEP_RIM := Color(0.35, 0.35, 0.36)
const CURB_COL_IN_HI := Color(0.74, 0.74, 0.73)
const CURB_COL_IN_LO := Color(0.33, 0.34, 0.35)
const CURB_COL_BOT := Color(0.24, 0.24, 0.26)
const CURB_COL_JOINT_TOP := Color(0.26, 0.26, 0.28)
const CURB_COL_JOINT_MID := Color(0.20, 0.20, 0.22)
const CURB_COL_JOINT_LO := Color(0.14, 0.14, 0.16)

# Bộ màu khấc âm 3D hốc lỗ thoát nước chữ nhật sát mặt đường (lộ rõ chiều dày thành bê tông)
const WEEP_COL_BACK := Color(0.06, 0.06, 0.07)
const WEEP_COL_SILL_IN := Color(0.10, 0.10, 0.11)
const WEEP_COL_SILL_OUT := Color(0.28, 0.27, 0.26)
const WEEP_COL_SOFFIT_IN := Color(0.12, 0.12, 0.14)
const WEEP_COL_SOFFIT_OUT := Color(0.25, 0.25, 0.27)
const WEEP_COL_JAMB_IN := Color(0.11, 0.11, 0.13)
const WEEP_COL_JAMB_OUT := Color(0.46, 0.46, 0.47)

# Bộ màu & bề rộng 2 lớp Ring AO đất ẩm/lá khô -> đất rêu -> thảm cỏ cho G1..G9 (kèm giới hạn an toàn tuyệt đối ở cổ cánh cung G5/G6)
const GRASS_AO_RING1 := 0.135
const GRASS_AO_RING2 := 0.185
const ARC_AO_RING1 := 0.360
const ARC_AO_RING2 := 0.290
const PLANTER_SOIL_BAND := 0.95
const PLANTER_AO_BAND := 0.320
const SOIL_COL_EDGE := Color(0.32, 0.24, 0.17)
const SOIL_COL_MID := Color(0.48, 0.37, 0.26)
const PLANTER_SOIL_COL := Color(0.32, 0.24, 0.17)
const PLANTER_GRASS_EDGE := Color(0.52, 0.42, 0.30)
const PLANTER_GRASS_COL := Color(0.64, 0.67, 0.56)
const GRASS_COL := Color(0.65, 0.72, 0.57)

# Bộ màu bồn hoa tròn trung tâm 3 lớp tách bạch (chân đế vữa xám tối + tường xây xám nâu phong hóa + mũ đá chia 24 đốt hướng tâm + đất mùn tối)
const PLINTH_COL_CONTACT := Color(0.22, 0.22, 0.24)
const PLINTH_COL_LO := Color(0.40, 0.40, 0.42)
const PLINTH_COL_HI := Color(0.58, 0.57, 0.56)
const PLINTH_COL_TOP := Color(0.70, 0.68, 0.66)
const CENTER_BRICK_BASE_AO := Color(0.50, 0.49, 0.47)
const CENTER_BRICK_LO := Color(0.82, 0.80, 0.78)
const CENTER_BRICK_HI := Color(0.94, 0.92, 0.90)
const CENTER_BRICK_UNDER_MID := Color(0.52, 0.50, 0.49)
const CENTER_BRICK_UNDER_AO := Color(0.30, 0.29, 0.29)
const CENTER_RIM_TOP := Color(0.88, 0.87, 0.84)
const CENTER_RIM_BEVEL_HI := Color(0.93, 0.92, 0.89)
const CENTER_RIM_SIDE_HI := Color(0.77, 0.76, 0.75)
const CENTER_RIM_SIDE_LO := Color(0.56, 0.56, 0.59)
const CENTER_RIM_IN_HI := Color(0.74, 0.73, 0.72)
const CENTER_RIM_IN_LO := Color(0.36, 0.34, 0.34)
const CENTER_RIM_SOFFIT_IN := Color(0.24, 0.25, 0.29)
const CENTER_RIM_SOFFIT_OUT := Color(0.36, 0.37, 0.41)
const CENTER_RIM_JOINT_TOP := Color(0.46, 0.45, 0.47)
const CENTER_RIM_JOINT_SIDE := Color(0.36, 0.35, 0.38)
const CENTER_AO_RING1 := 0.220
const CENTER_AO_RING2 := 0.340
const CENTER_SOIL_EDGE := Color(0.68, 0.65, 0.60)
const CENTER_SOIL_MID := Color(0.92, 0.90, 0.86)
const CENTER_GRASS_CROWN_COL := Color(0.98, 1.0, 0.96)

@export var curb_width := 0.16:
	set(v):
		curb_width = clampf(v, 0.10, 0.60)
		_queue()
@export var curb_height := 0.16:
	set(v):
		curb_height = clampf(v, 0.08, 0.60)
		_queue()
@export var curb_chamfer := 0.024:
	set(v):
		curb_chamfer = clampf(v, 0.0, 0.08)
		_queue()
@export var grass_height := 0.108:
	set(v):
		grass_height = clampf(v, 0.04, 0.55)
		_queue()
@export var corner_segments := 14:
	set(v):
		corner_segments = clampi(v, 4, 32)
		_queue()
@export var arc_segments := 48:
	set(v):
		arc_segments = clampi(v, 12, 96)
		_queue()
@export var roundabout_cutout_radius := 2.95:
	set(v):
		roundabout_cutout_radius = clampf(v, 2.20, 5.50)
		_queue()
@export var arc_nose_radius := 0.04:
	set(v):
		arc_nose_radius = clampf(v, 0.01, 0.60)
		_queue()
@export var arc_throat_radius := 0.12:
	set(v):
		arc_throat_radius = clampf(v, 0.0, 0.50)
		_queue()
@export var center_island_radius := 2.40:
	set(v):
		center_island_radius = clampf(v, 0.80, 3.20)
		_queue()
@export var center_curb_width := 0.18:
	set(v):
		center_curb_width = clampf(v, 0.10, 0.80)
		_queue()
@export var center_curb_height := 0.34:
	set(v):
		center_curb_height = clampf(v, 0.12, 0.80)
		_queue()
@export var center_grass_height := 0.255:
	set(v):
		center_grass_height = clampf(v, 0.08, 0.75)
		_queue()
@export var center_island_sides := 48:
	set(v):
		center_island_sides = clampi(v, 16, 96)
		_queue()
@export var road_surface_y := 0.028:
	set(v):
		road_surface_y = clampf(v, 0.0, 0.20)
		_queue()
@export var block_joint_spacing := 0.94:
	set(v):
		block_joint_spacing = clampf(v, 0.35, 3.00)
		_queue()
@export var block_joint_width := 0.025:
	set(v):
		block_joint_width = clampf(v, 0.006, 0.06)
		_queue()
@export var weep_hole_spacing := 2.80:
	set(v):
		weep_hole_spacing = clampf(v, 1.00, 10.00)
		_queue()
@export var weep_hole_width := 0.12:
	set(v):
		weep_hole_width = clampf(v, 0.04, 0.35)
		_queue()
@export var weep_hole_height := 0.055:
	set(v):
		weep_hole_height = clampf(v, 0.02, 0.12)
		_queue()
@export var weep_hole_depth := 0.048:
	set(v):
		weep_hole_depth = clampf(v, 0.015, 0.12)
		_queue()


func _ready() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")
	super._ready()


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-30.85, -29.5, 61.7, 59.05))


func _w2l(xw: float, zw: float) -> Vector2:
	return Vector2(xw - ORIGIN_W.x, zw - ORIGIN_W.y)


# G17: an owner-confirmed slight lift only at the exposed G6 southeast corner.
# Keep bases, planting surface and adjacent curbs unchanged.
const G6_SE_CORNER_W := Vector2(42.20, 21.20)
const G6_SE_RIM_LIFT := 0.020
var _grading_g6_rim := false

func _v3(xz: Vector2, y: float) -> Vector3:
	if _grading_g6_rim and y > grass_height:
		var distance := (xz + ORIGIN_W).distance_to(G6_SE_CORNER_W)
		var local_weight := 1.0 - smoothstep(0.70, 1.70, distance)
		var top_weight := smoothstep(grass_height, maxf(curb_height, grass_height + 0.001), y)
		y += G6_SE_RIM_LIFT * local_weight * top_weight
	return Vector3(xz.x, y, xz.y)


## Tiện ích dựng tứ giác với 4 màu đỉnh độc lập (không phụ thuộc chiều lo/hi của Builder.quad).
func _quad4(b: Builder, key: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, c0: Color, c1: Color, c2: Color, c3: Color) -> void:
	var norms: Array[Vector3] = [n, n, n]
	b.tri(key, [p0, p1, p2], norms, Builder.NO_UV, [c0, c1, c2])
	b.tri(key, [p0, p2, p3], norms, Builder.NO_UV, [c0, c2, c3])


## Đảm bảo đa giác XZ đi theo chiều kim đồng hồ nhìn từ trên xuống (+X sang phải, +Z xuống dưới).
func _ensure_cw(pts: Array[Vector2]) -> Array[Vector2]:
	var area2 := 0.0
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		area2 += a.x * b.y - b.x * a.y
	if area2 < 0.0:
		var rev: Array[Vector2] = []
		for i in range(n - 1, -1, -1):
			rev.append(pts[i])
		return rev
	return pts


## Khử các đỉnh trùng nhau quá sát để tránh vector cạnh bằng 0 khi tính pháp tuyến.
func _dedup_closed_poly(pts: Array[Vector2], min_dist: float = 0.002) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in pts:
		if out.is_empty() or out[out.size() - 1].distance_to(p) >= min_dist:
			out.append(p)
	while out.size() > 3 and out[out.size() - 1].distance_to(out[0]) < min_dist:
		out.pop_back()
	return out


## Tính bán kính bo hiệu dụng tại từng đỉnh của đa giác `poly`, tự cân đối khoảng tiếp tuyến trên cạnh ngắn.
static func _compute_fillet_base_radii(poly: Array[Vector2], radii: Variant) -> Array[float]:
	var n: int = poly.size()
	var r_req: Array[float] = []
	r_req.resize(n)
	for i in n:
		var rv: float = 0.0
		if radii is float or radii is int:
			rv = float(radii)
		elif radii is Array or radii is PackedFloat32Array:
			var arr_sz: int = radii.size()
			if i < arr_sz:
				rv = float(radii[i])
		r_req[i] = maxf(0.0, rv)
	if n < 3:
		return r_req

	var cot_half: Array[float] = []
	var tan_need: Array[float] = []
	var edge_len: Array[float] = []
	cot_half.resize(n)
	tan_need.resize(n)
	edge_len.resize(n)

	for i in n:
		edge_len[i] = poly[i].distance_to(poly[(i + 1) % n])

	for i in n:
		var prev_p: Vector2 = poly[(i - 1 + n) % n]
		var curr_p: Vector2 = poly[i]
		var next_p: Vector2 = poly[(i + 1) % n]
		var ua: Vector2 = prev_p - curr_p
		var ub: Vector2 = next_p - curr_p
		var la: float = ua.length()
		var lb: float = ub.length()
		if la < 1e-4 or lb < 1e-4 or r_req[i] <= 0.001:
			cot_half[i] = 0.0
			tan_need[i] = 0.0
			continue
		var da: Vector2 = ua / la
		var db: Vector2 = ub / lb
		var alpha: float = acos(clampf(da.dot(db), -1.0, 1.0))
		if alpha < 0.02 or alpha > PI - 0.02:
			cot_half[i] = 0.0
			tan_need[i] = 0.0
		else:
			var ch: float = 1.0 / maxf(tan(alpha * 0.5), 1e-5)
			cot_half[i] = ch
			tan_need[i] = r_req[i] * ch

	var r_cap: Array[float] = r_req.duplicate()
	for i in n:
		var j: int = (i + 1) % n
		var needed: float = tan_need[i] + tan_need[j]
		var max_allow: float = edge_len[i] * 0.98
		if needed > max_allow and needed > 1e-6:
			var ci: float = cot_half[i]
			var cj: float = cot_half[j]
			var r_fair: float = max_allow / maxf(ci + cj, 1e-5)
			var cap_i: float = r_fair
			var cap_j: float = r_fair
			if r_req[i] <= r_fair and cj > 1e-5:
				cap_i = r_req[i]
				cap_j = maxf(0.0, max_allow - tan_need[i]) / cj
			elif r_req[j] <= r_fair and ci > 1e-5:
				cap_j = r_req[j]
				cap_i = maxf(0.0, max_allow - tan_need[j]) / ci
			r_cap[i] = minf(r_cap[i], cap_i)
			r_cap[j] = minf(r_cap[j], cap_j)
	return r_cap


## Bo tròn mềm mại tất cả các đỉnh của đa giác khép kín `poly` với bán kính `radii`.
func fillet_closed_polygon(poly: Array[Vector2], radii: Variant, segs: int = 8) -> Array[Vector2]:
	var n: int = poly.size()
	if n < 3:
		return poly.duplicate()
	var base_segs: int = maxi(4, segs)
	var r_cap: Array[float] = _compute_fillet_base_radii(poly, radii)
	var out: Array[Vector2] = []
	for i in n:
		var prev_p: Vector2 = poly[(i - 1 + n) % n]
		var curr_p: Vector2 = poly[i]
		var next_p: Vector2 = poly[(i + 1) % n]
		var ua: Vector2 = prev_p - curr_p
		var ub: Vector2 = next_p - curr_p
		var la: float = ua.length()
		var lb: float = ub.length()
		var r_eff: float = r_cap[i]
		if la < 1e-4 or lb < 1e-4 or r_eff <= 0.001:
			out.append(curr_p)
			continue
		var da: Vector2 = ua / la
		var db: Vector2 = ub / lb
		var alpha: float = acos(clampf(da.dot(db), -1.0, 1.0))
		if alpha < 0.02 or alpha > PI - 0.02:
			out.append(curr_p)
			continue
		var t_eff: float = r_eff / maxf(tan(alpha * 0.5), 1e-5)
		var bis_sum: Vector2 = da + db
		if t_eff <= 0.001 or bis_sum.length_squared() < 1e-8:
			out.append(curr_p)
			continue
		var p_start: Vector2 = curr_p + da * t_eff
		var p_end: Vector2 = curr_p + db * t_eff
		var bis: Vector2 = bis_sum.normalized()
		var center: Vector2 = curr_p + bis * (r_eff / maxf(sin(alpha * 0.5), 1e-5))
		var a0: float = atan2(p_start.y - center.y, p_start.x - center.x)
		var a1: float = atan2(p_end.y - center.y, p_end.x - center.x)
		var sweep: float = wrapf(a1 - a0, -PI, PI)
		var arc_n: int = maxi(6, int(ceil(float(base_segs) * absf(sweep) / (PI * 0.5))))
		for k in range(arc_n + 1):
			var u: float = float(k) / float(arc_n)
			var ang: float = a0 + sweep * u
			out.append(center + Vector2(cos(ang), sin(ang)) * r_eff)
	return _dedup_closed_poly(out)


## Thu nhỏ đa giác khép kín (CW) vào trong khoảng `inset` theo phân giác góc ổn định số học.
static func _inset_poly_miter(outer_pts: Array[Vector2], inset: float, _max_curv_frac: float = 0.88) -> Array[Vector2]:
	var count: int = outer_pts.size()
	var n_out: Array[Vector2] = []
	n_out.resize(count)
	for i in count:
		var e: Vector2 = outer_pts[(i + 1) % count] - outer_pts[i]
		var l: float = e.length()
		if l < 1e-5:
			n_out[i] = Vector2.UP
		else:
			n_out[i] = Vector2(e.y, -e.x) / l

	var inner: Array[Vector2] = []
	inner.resize(count)
	for i in count:
		var na: Vector2 = n_out[(i + count - 1) % count]
		var nb: Vector2 = n_out[i]
		var denom: float = maxf(1.0 + na.dot(nb), 0.25)
		var miter: Vector2 = (na + nb) / denom
		inner[i] = outer_pts[i] - miter * inset
	return inner


## Sinh vòng đa giác đồng tâm tại mức lùi `inset` với số điểm cố định trên mỗi góc để 6 vòng khớp đỉnh 1-1 tuyệt đối (0% xoắn góc ở G8/G9).
static func _build_filleted_ring(local_raw_cw: Array[Vector2], radii: Variant, inset: float, segs: int) -> Array[Vector2]:
	var n: int = local_raw_cw.size()
	if n < 3:
		return local_raw_cw.duplicate()
	var count: int = maxi(4, segs)
	var r_zero: Array[float] = _compute_fillet_base_radii(local_raw_cw, radii)
	var raw_in: Array[Vector2] = _inset_poly_miter(local_raw_cw, inset) if inset > 0.0001 else local_raw_cw.duplicate()
	var r_in_req: Array[float] = []
	r_in_req.resize(n)
	for i in n:
		r_in_req[i] = maxf(0.0, r_zero[i] - inset)
	var r_eff_arr: Array[float] = _compute_fillet_base_radii(raw_in, r_in_req)

	var out: Array[Vector2] = []
	for i in n:
		var prev_p: Vector2 = raw_in[(i - 1 + n) % n]
		var curr_p: Vector2 = raw_in[i]
		var next_p: Vector2 = raw_in[(i + 1) % n]
		var ua: Vector2 = prev_p - curr_p
		var ub: Vector2 = next_p - curr_p
		var la: float = ua.length()
		var lb: float = ub.length()
		var r_eff: float = r_eff_arr[i]
		if la < 1e-4 or lb < 1e-4 or r_eff <= 0.002:
			for _k in count:
				out.append(curr_p)
			continue
		var da: Vector2 = ua / la
		var db: Vector2 = ub / lb
		var alpha: float = acos(clampf(da.dot(db), -1.0, 1.0))
		if alpha < 0.02 or alpha > PI - 0.02:
			for _k in count:
				out.append(curr_p)
			continue
		var t_eff: float = r_eff / maxf(tan(alpha * 0.5), 1e-5)
		var bis_sum: Vector2 = da + db
		if t_eff <= 0.001 or bis_sum.length_squared() < 1e-8:
			for _k in count:
				out.append(curr_p)
			continue
		var p_start: Vector2 = curr_p + da * t_eff
		var p_end: Vector2 = curr_p + db * t_eff
		var bis: Vector2 = bis_sum.normalized()
		var center: Vector2 = curr_p + bis * (r_eff / maxf(sin(alpha * 0.5), 1e-5))
		var a0: float = atan2(p_start.y - center.y, p_start.x - center.x)
		var a1: float = atan2(p_end.y - center.y, p_end.x - center.x)
		var sweep: float = wrapf(a1 - a0, -PI, PI)
		for k in count:
			var u: float = float(k) / float(count - 1)
			var ang: float = a0 + sweep * u
			out.append(center + Vector2(cos(ang), sin(ang)) * r_eff)
	return out


## Tam giác hóa đa giác đơn bất kỳ (lồi hoặc lõm) trên mặt phẳng Y cố định (tự đảo chiều tam giác khi normal hướng xuống Vector3.DOWN).
func _emit_flat_poly(b: Builder, key: String, pts: Array[Vector2], y: float, normal: Vector3, col: Color) -> void:
	var clean: Array[Vector2] = _dedup_closed_poly(pts, 0.0005)
	if clean.size() < 3:
		return
	var packed := PackedVector2Array(clean)
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(packed)
	if indices.is_empty():
		push_warning("khung_bon_cay: triangulate_polygon failed for polygon with %d vertices" % clean.size())
		return
	var norms: Array[Vector3] = [normal, normal, normal]
	var cols: Array[Color] = [col, col, col]
	var flip_winding: bool = normal.y < 0.0
	for t in range(0, indices.size(), 3):
		var p0: Vector3 = _v3(clean[indices[t]], y)
		var p1: Vector3 = _v3(clean[indices[t + 1]], y)
		var p2: Vector3 = _v3(clean[indices[t + 2]], y)
		if flip_winding:
			b.tri(key, [p0, p2, p1], norms, Builder.NO_UV, cols)
		else:
			b.tri(key, [p0, p1, p2], norms, Builder.NO_UV, cols)


## Nội suy màu mặt đứng ngoài bó vỉa theo cao độ Y (4 dải AO chân vỉa sát cốt mặt đường +0.028 u).
func _curb_outer_col_at_y(y: float, y_h0: float, y_contact: float, y_ao: float, y_side_top: float, hi_side: Color) -> Color:
	if y <= 0.0:
		return CURB_COL_BOT
	if y <= y_h0:
		return CURB_COL_BOT.lerp(CURB_COL_FOOT_DARK, clampf(y / maxf(y_h0, 1e-4), 0.0, 1.0))
	if y <= y_contact:
		return CURB_COL_FOOT_DARK.lerp(CURB_COL_LO, clampf((y - y_h0) / maxf(y_contact - y_h0, 1e-4), 0.0, 1.0))
	if y <= y_ao:
		return CURB_COL_LO.lerp(CURB_COL_SIDE_MID, clampf((y - y_contact) / maxf(y_ao - y_contact, 1e-4), 0.0, 1.0))
	return CURB_COL_SIDE_MID.lerp(hi_side, clampf((y - y_ao) / maxf(y_side_top - y_ao, 1e-4), 0.0, 1.0))


## Dựng 1 viên bó vỉa bê tông đúc sẵn: đủ gờ vát ngoài + đỉnh phẳng + gờ vát trong 45° + AO 4 dải theo Y + Khấc Âm 3D Lỗ Thoát Nước Chữ Nhật có gờ bóng lanh-tô.
func _emit_curb_block_span(
	b_curb: Builder,
	o_a: Vector2,
	to_a: Vector2,
	ti_a: Vector2,
	i_a: Vector2,
	o_b: Vector2,
	to_b: Vector2,
	ti_b: Vector2,
	i_b: Vector2,
	no2: Vector2,
	ni2: Vector2,
	y_road: float,
	y_ao_mid: float,
	y_side_top: float,
	y_in_top: float,
	y_curb: float,
	yg_edge: float,
	use_bevel_out: bool,
	use_bevel_in: bool,
	has_weep_hole: bool
) -> void:
	var mat_key := "bo_via_bon_cay"
	var top_out_a: Vector2 = to_a if use_bevel_out else o_a
	var top_out_b: Vector2 = to_b if use_bevel_out else o_b
	var top_in_a: Vector2 = ti_a if use_bevel_in else i_a
	var top_in_b: Vector2 = ti_b if use_bevel_in else i_b

	var has_o: bool = o_a.distance_to(o_b) > 0.0002
	var has_to: bool = top_out_a.distance_to(top_out_b) > 0.0002
	var has_ti: bool = top_in_a.distance_to(top_in_b) > 0.0002
	var has_i: bool = i_a.distance_to(i_b) > 0.0002

	# 1. Mặt đỉnh phẳng bó vỉa (y = y_curb) chuyển sáng từ mép trong ra mép ngoài
	if has_to and has_ti:
		_quad4(
			b_curb, mat_key,
			_v3(top_in_a, y_curb), _v3(top_out_a, y_curb), _v3(top_out_b, y_curb), _v3(top_in_b, y_curb),
			Vector3.UP, CURB_COL_TOP_IN, CURB_COL_TOP, CURB_COL_TOP, CURB_COL_TOP_IN
		)
	elif has_to:
		b_curb.tri(
			mat_key,
			[_v3(top_in_a, y_curb), _v3(top_out_a, y_curb), _v3(top_out_b, y_curb)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[CURB_COL_TOP_IN, CURB_COL_TOP, CURB_COL_TOP]
		)
	elif has_ti:
		b_curb.tri(
			mat_key,
			[_v3(top_in_a, y_curb), _v3(top_out_a, y_curb), _v3(top_in_b, y_curb)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[CURB_COL_TOP_IN, CURB_COL_TOP, CURB_COL_TOP_IN]
		)

	var no3 := Vector3(no2.x, 0.0, no2.y)
	var ni3 := Vector3(ni2.x, 0.0, ni2.y)

	# 2. Mặt vát ngoài 45° (y_side_top .. y_curb)
	if use_bevel_out:
		var nb_out3: Vector3 = (no3 + Vector3.UP).normalized()
		if has_o and has_to:
			b_curb.quad(
				mat_key,
				_v3(o_a, y_side_top), _v3(o_b, y_side_top), _v3(top_out_b, y_curb), _v3(top_out_a, y_curb),
				nb_out3, CURB_COL_CHAMFER_LO, CURB_COL_BEVEL_HI
			)
		elif has_o:
			b_curb.tri(
				mat_key,
				[_v3(o_a, y_side_top), _v3(o_b, y_side_top), _v3(top_out_a, y_curb)],
				[nb_out3, nb_out3, nb_out3], Builder.NO_UV,
				[CURB_COL_CHAMFER_LO, CURB_COL_CHAMFER_LO, CURB_COL_BEVEL_HI]
			)
		elif has_to:
			b_curb.tri(
				mat_key,
				[_v3(o_a, y_side_top), _v3(top_out_b, y_curb), _v3(top_out_a, y_curb)],
				[nb_out3, nb_out3, nb_out3], Builder.NO_UV,
				[CURB_COL_CHAMFER_LO, CURB_COL_BEVEL_HI, CURB_COL_BEVEL_HI]
			)

	# 3. Mặt vát trong 45° (y_in_top .. y_curb) bắt sáng tách khối rõ với lòng đất/cỏ
	if use_bevel_in:
		var nb_in3: Vector3 = (ni3 + Vector3.UP).normalized()
		if has_i and has_ti:
			b_curb.quad(
				mat_key,
				_v3(i_b, y_in_top), _v3(i_a, y_in_top), _v3(top_in_a, y_curb), _v3(top_in_b, y_curb),
				nb_in3, CURB_COL_IN_HI, CURB_COL_BEVEL_HI
			)
		elif has_ti:
			b_curb.tri(
				mat_key,
				[_v3(i_a, y_in_top), _v3(top_in_a, y_curb), _v3(top_in_b, y_curb)],
				[nb_in3, nb_in3, nb_in3], Builder.NO_UV,
				[CURB_COL_IN_HI, CURB_COL_BEVEL_HI, CURB_COL_BEVEL_HI]
			)
		elif has_i:
			b_curb.tri(
				mat_key,
				[_v3(i_b, y_in_top), _v3(i_a, y_in_top), _v3(top_in_a, y_curb)],
				[nb_in3, nb_in3, nb_in3], Builder.NO_UV,
				[CURB_COL_IN_HI, CURB_COL_IN_HI, CURB_COL_BEVEL_HI]
			)

	# 4. Mặt đứng trong lòng bồn (yg_edge .. y_in_top)
	var y_inner_hi: float = y_in_top if use_bevel_in else y_curb
	var col_inner_hi: Color = CURB_COL_IN_HI if use_bevel_in else CURB_COL_TOP_IN
	if has_i and y_inner_hi > yg_edge:
		b_curb.quad(
			mat_key,
			_v3(i_b, yg_edge), _v3(i_a, yg_edge), _v3(i_a, y_inner_hi), _v3(i_b, y_inner_hi),
			ni3, CURB_COL_IN_LO, col_inner_hi
		)

	# 5. Mặt đứng ngoài (0.0 .. y_side_top): AO 4 dải ghim chân vỉa sát mặt đường (+0.028 u) + Hốc lỗ thoát nước chữ nhật 3D
	if not has_o:
		return

	var hi_side: Color = CURB_COL_SIDE_HI if use_bevel_out else CURB_COL_TOP
	var y_h0: float = clampf(y_road + 0.001, 0.004, maxf(0.006, y_side_top - 0.070))
	var y_contact: float = clampf(y_h0 + 0.018, y_h0 + 0.006, maxf(y_h0 + 0.008, y_side_top - 0.040))
	var y_ao: float = clampf(y_ao_mid, y_contact + 0.014, maxf(y_contact + 0.016, y_side_top - 0.015))
	var blen: float = o_a.distance_to(o_b)
	var can_open_weep: bool = has_weep_hole and blen >= weep_hole_width + 0.14 and (y_side_top - y_h0) >= 0.045

	if not can_open_weep:
		b_curb.quad(mat_key, _v3(o_a, 0.0), _v3(o_b, 0.0), _v3(o_b, y_h0), _v3(o_a, y_h0), no3, CURB_COL_BOT, CURB_COL_FOOT_DARK)
		b_curb.quad(mat_key, _v3(o_a, y_h0), _v3(o_b, y_h0), _v3(o_b, y_contact), _v3(o_a, y_contact), no3, CURB_COL_FOOT_DARK, CURB_COL_LO)
		b_curb.quad(mat_key, _v3(o_a, y_contact), _v3(o_b, y_contact), _v3(o_b, y_ao), _v3(o_a, y_ao), no3, CURB_COL_LO, CURB_COL_SIDE_MID)
		b_curb.quad(mat_key, _v3(o_a, y_ao), _v3(o_b, y_ao), _v3(o_b, y_side_top), _v3(o_a, y_side_top), no3, CURB_COL_SIDE_MID, hi_side)
		return

	var y_h1: float = minf(y_h0 + weep_hole_height, y_side_top - 0.022)
	var hw0: float = (blen - weep_hole_width) * 0.5
	var hw1: float = hw0 + weep_hole_width
	var dir2: Vector2 = (o_b - o_a) / maxf(blen, 1e-5)
	var dir3 := Vector3(dir2.x, 0.0, dir2.y)
	var ho0: Vector2 = o_a + dir2 * hw0
	var ho1: Vector2 = o_a + dir2 * hw1
	var depth: float = minf(weep_hole_depth, curb_width * 0.34)
	var hi0: Vector2 = ho0 - no2 * depth
	var hi1: Vector2 = ho1 - no2 * depth

	# (a) Dải đế kín đáy [0.0 .. y_h0] chia 3 đoạn khớp khít đáy y = 0.0, tô vệt nước ẩm dưới miệng lỗ
	_quad4(
		b_curb, mat_key,
		_v3(o_a, 0.0), _v3(ho0, 0.0), _v3(ho0, y_h0), _v3(o_a, y_h0),
		no3, CURB_COL_BOT, CURB_COL_BOT, CURB_COL_TOE_DAMP, CURB_COL_FOOT_DARK
	)
	b_curb.quad(mat_key, _v3(ho0, 0.0), _v3(ho1, 0.0), _v3(ho1, y_h0), _v3(ho0, y_h0), no3, CURB_COL_BOT, CURB_COL_TOE_DAMP)
	_quad4(
		b_curb, mat_key,
		_v3(ho1, 0.0), _v3(o_b, 0.0), _v3(o_b, y_h0), _v3(ho1, y_h0),
		no3, CURB_COL_BOT, CURB_COL_BOT, CURB_COL_FOOT_DARK, CURB_COL_TOE_DAMP
	)

	# (b) Hai trụ biên o_a->ho0 và ho1->o_b từ y_h0 .. y_h1 (khớp tuyệt đối mốc AO với viên bên cạnh & tô viền miệng lỗ)
	var pier_ys: Array[float] = [y_h0]
	if y_contact > y_h0 + 0.002 and y_contact < y_h1 - 0.002:
		pier_ys.append(y_contact)
	if y_ao > pier_ys[pier_ys.size() - 1] + 0.002 and y_ao < y_h1 - 0.002:
		pier_ys.append(y_ao)
	pier_ys.append(y_h1)

	var hole_span_y: float = maxf(y_h1 - y_h0, 1e-4)
	for py_idx in range(pier_ys.size() - 1):
		var ya: float = pier_ys[py_idx]
		var yb: float = pier_ys[py_idx + 1]
		var col_out_a: Color = _curb_outer_col_at_y(ya, y_h0, y_contact, y_ao, y_side_top, hi_side)
		var col_out_b: Color = _curb_outer_col_at_y(yb, y_h0, y_contact, y_ao, y_side_top, hi_side)
		var col_rim_a: Color = CURB_COL_TOE_DAMP.lerp(CURB_COL_WEEP_RIM, clampf((ya - y_h0) / hole_span_y, 0.0, 1.0))
		var col_rim_b: Color = CURB_COL_TOE_DAMP.lerp(CURB_COL_WEEP_RIM, clampf((yb - y_h0) / hole_span_y, 0.0, 1.0))
		_quad4(
			b_curb, mat_key,
			_v3(o_a, ya), _v3(ho0, ya), _v3(ho0, yb), _v3(o_a, yb),
			no3, col_out_a, col_rim_a, col_rim_b, col_out_b
		)
		_quad4(
			b_curb, mat_key,
			_v3(ho1, ya), _v3(o_b, ya), _v3(o_b, yb), _v3(ho1, yb),
			no3, col_rim_a, col_out_a, col_out_b, col_rim_b
		)

	# (c) Dải gờ bóng lanh-tô ngay trên miệng lỗ [y_h1 .. y_rim] + thân lanh-tô trên [y_rim .. y_side_top] (3 cột T-junction-free)
	var y_rim: float = minf(y_h1 + 0.014, y_side_top)
	var col_yh1: Color = _curb_outer_col_at_y(y_h1, y_h0, y_contact, y_ao, y_side_top, hi_side)
	var col_yrim: Color = _curb_outer_col_at_y(y_rim, y_h0, y_contact, y_ao, y_side_top, hi_side)
	if y_rim > y_h1 + 0.001:
		_quad4(
			b_curb, mat_key,
			_v3(o_a, y_h1), _v3(ho0, y_h1), _v3(ho0, y_rim), _v3(o_a, y_rim),
			no3, col_yh1, CURB_COL_WEEP_RIM, col_yrim, col_yrim
		)
		b_curb.quad(mat_key, _v3(ho0, y_h1), _v3(ho1, y_h1), _v3(ho1, y_rim), _v3(ho0, y_rim), no3, CURB_COL_WEEP_RIM, col_yrim)
		_quad4(
			b_curb, mat_key,
			_v3(ho1, y_h1), _v3(o_b, y_h1), _v3(o_b, y_rim), _v3(ho1, y_rim),
			no3, CURB_COL_WEEP_RIM, col_yh1, col_yrim, col_yrim
		)

	if y_side_top > y_rim + 0.001:
		var lintel_ys: Array[float] = [y_rim]
		if y_ao > y_rim + 0.002 and y_ao < y_side_top - 0.002:
			lintel_ys.append(y_ao)
		lintel_ys.append(y_side_top)
		for ly_idx in range(lintel_ys.size() - 1):
			var lya: float = lintel_ys[ly_idx]
			var lyb: float = lintel_ys[ly_idx + 1]
			var lcol_a: Color = _curb_outer_col_at_y(lya, y_h0, y_contact, y_ao, y_side_top, hi_side)
			var lcol_b: Color = _curb_outer_col_at_y(lyb, y_h0, y_contact, y_ao, y_side_top, hi_side)
			b_curb.quad(mat_key, _v3(o_a, lya), _v3(ho0, lya), _v3(ho0, lyb), _v3(o_a, lyb), no3, lcol_a, lcol_b)
			b_curb.quad(mat_key, _v3(ho0, lya), _v3(ho1, lya), _v3(ho1, lyb), _v3(ho0, lyb), no3, lcol_a, lcol_b)
			b_curb.quad(mat_key, _v3(ho1, lya), _v3(o_b, lya), _v3(o_b, lyb), _v3(ho1, lyb), no3, lcol_a, lcol_b)

	# (d) 5 mặt khấc âm 3D bên trong hốc lỗ thoát nước (bao gồm mặt gầm lanh-tô Vector3.DOWN đảm bảo bottom = true)
	b_curb.quad(mat_key, _v3(hi0, y_h0), _v3(hi1, y_h0), _v3(hi1, y_h1), _v3(hi0, y_h1), no3, WEEP_COL_BACK, WEEP_COL_BACK)
	b_curb.quad(mat_key, _v3(hi1, y_h0), _v3(hi0, y_h0), _v3(ho0, y_h0), _v3(ho1, y_h0), Vector3.UP, WEEP_COL_SILL_IN, WEEP_COL_SILL_OUT)
	b_curb.quad(mat_key, _v3(hi0, y_h1), _v3(hi1, y_h1), _v3(ho1, y_h1), _v3(ho0, y_h1), Vector3.DOWN, WEEP_COL_SOFFIT_IN, WEEP_COL_SOFFIT_OUT)
	b_curb.quad(mat_key, _v3(hi0, y_h0), _v3(hi0, y_h1), _v3(ho0, y_h1), _v3(ho0, y_h0), dir3, WEEP_COL_JAMB_IN, WEEP_COL_JAMB_OUT)
	b_curb.quad(mat_key, _v3(hi1, y_h1), _v3(hi1, y_h0), _v3(ho1, y_h0), _v3(ho1, y_h1), -dir3, WEEP_COL_JAMB_IN, WEEP_COL_JAMB_OUT)


## Dựng rãnh mạch ghép vữa đáy phẳng 3 phần (Planar U-Groove: vát 4 mm + đáy vữa phẳng tối đặc 16 mm + vát 4 mm).
## Triệt tiêu 100% tứ giác xoắn non-planar gây nứt dFdx/dFdy, 0% shadow-map acne trên cung G5/G6, hiện sắc nét mọi góc nhìn.
func _emit_curb_joint_vgroove(
	b_curb: Builder,
	r_a: Array[Vector2],
	r_m0: Array[Vector2],
	r_m1: Array[Vector2],
	r_b: Array[Vector2],
	no2: Vector2,
	ni2: Vector2,
	dir2: Vector2,
	y_road: float,
	y_ao_mid: float,
	y_side_top: float,
	y_in_top: float,
	y_curb: float,
	yg_edge: float,
	use_bevel_out: bool,
	use_bevel_in: bool
) -> void:
	var mat_key := "bo_via_bon_cay"
	var o_a: Vector2 = r_a[0]
	var to_a: Vector2 = r_a[1]
	var ti_a: Vector2 = r_a[2]
	var i_a: Vector2 = r_a[3]

	var o_m0: Vector2 = r_m0[0]
	var to_m0: Vector2 = r_m0[1]
	var ti_m0: Vector2 = r_m0[2]
	var i_m0: Vector2 = r_m0[3]

	var o_m1: Vector2 = r_m1[0]
	var to_m1: Vector2 = r_m1[1]
	var ti_m1: Vector2 = r_m1[2]
	var i_m1: Vector2 = r_m1[3]

	var o_b: Vector2 = r_b[0]
	var to_b: Vector2 = r_b[1]
	var ti_b: Vector2 = r_b[2]
	var i_b: Vector2 = r_b[3]

	var y_h0: float = clampf(y_road + 0.001, 0.004, maxf(0.006, y_side_top - 0.070))
	var y_contact: float = clampf(y_h0 + 0.018, y_h0 + 0.006, maxf(y_h0 + 0.008, y_side_top - 0.040))
	var y_ao: float = clampf(y_ao_mid, y_contact + 0.014, maxf(y_contact + 0.016, y_side_top - 0.015))

	# Thụt đều nhau tại r_m0 và r_m1 để tạo đáy rãnh vữa phẳng tuyệt đối 100% (0% xoắn lưới, 0% shadow acne)
	var o_m0_rec: Vector2 = o_m0 - no2 * 0.0045
	var o_m1_rec: Vector2 = o_m1 - no2 * 0.0045
	var to_m0_rec: Vector2 = to_m0 - no2 * 0.0035
	var to_m1_rec: Vector2 = to_m1 - no2 * 0.0035
	var ti_m0_rec: Vector2 = ti_m0 - ni2 * 0.0030
	var ti_m1_rec: Vector2 = ti_m1 - ni2 * 0.0030
	var i_m0_rec: Vector2 = i_m0 - ni2 * 0.0030
	var i_m1_rec: Vector2 = i_m1 - ni2 * 0.0030

	var y_curb_rec: float = y_curb - 0.0032
	var y_side_rec: float = y_side_top - 0.0030
	var y_in_rec: float = maxf(yg_edge + 0.005, y_in_top - 0.0030)

	var dir3 := Vector3(dir2.x, 0.0, dir2.y)
	var no3 := Vector3(no2.x, 0.0, no2.y)
	var ni3 := Vector3(ni2.x, 0.0, ni2.y)
	var no_l: Vector3 = (no3 + dir3 * 0.25).normalized()
	var no_r: Vector3 = (no3 - dir3 * 0.25).normalized()
	var ni_l: Vector3 = (ni3 + dir3 * 0.20).normalized()
	var ni_r: Vector3 = (ni3 - dir3 * 0.20).normalized()
	var ntop_l: Vector3 = (Vector3.UP + dir3 * 0.10).normalized()
	var ntop_r: Vector3 = (Vector3.UP - dir3 * 0.10).normalized()

	var hi_side: Color = CURB_COL_SIDE_HI if use_bevel_out else CURB_COL_TOP
	var col_j_contact: Color = CURB_COL_JOINT_LO.lerp(CURB_COL_JOINT_MID, 0.40)
	var up_norms: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP]

	# 1. Dải đế âm phẳng dưới cốt đường [0.0 .. y_h0] + nắp bậc ngang kín tại y = y_h0 (0% tứ giác xoắn non-planar)
	_quad4(
		b_curb, mat_key,
		_v3(o_a, 0.0), _v3(o_m0, 0.0), _v3(o_m0, y_h0), _v3(o_a, y_h0),
		no3, CURB_COL_BOT, CURB_COL_BOT, CURB_COL_JOINT_LO, CURB_COL_FOOT_DARK
	)
	b_curb.quad(mat_key, _v3(o_m0, 0.0), _v3(o_m1, 0.0), _v3(o_m1, y_h0), _v3(o_m0, y_h0), no3, CURB_COL_BOT, CURB_COL_JOINT_LO)
	_quad4(
		b_curb, mat_key,
		_v3(o_m1, 0.0), _v3(o_b, 0.0), _v3(o_b, y_h0), _v3(o_m1, y_h0),
		no3, CURB_COL_BOT, CURB_COL_BOT, CURB_COL_FOOT_DARK, CURB_COL_JOINT_LO
	)
	b_curb.tri(
		mat_key,
		[_v3(o_m0_rec, y_h0), _v3(o_a, y_h0), _v3(o_m0, y_h0)],
		up_norms, Builder.NO_UV,
		[CURB_COL_JOINT_LO, CURB_COL_FOOT_DARK, CURB_COL_JOINT_LO]
	)
	b_curb.quad(
		mat_key,
		_v3(o_m1_rec, y_h0), _v3(o_m0_rec, y_h0), _v3(o_m0, y_h0), _v3(o_m1, y_h0),
		Vector3.UP, CURB_COL_JOINT_LO, CURB_COL_JOINT_LO
	)
	b_curb.tri(
		mat_key,
		[_v3(o_m1_rec, y_h0), _v3(o_m1, y_h0), _v3(o_b, y_h0)],
		up_norms, Builder.NO_UV,
		[CURB_COL_JOINT_LO, CURB_COL_JOINT_LO, CURB_COL_FOOT_DARK]
	)

	# 2. Mặt đứng ngoài trên mặt đường: 3 dải Y × (vát trái 4 mm + đáy vữa phẳng 16 mm + vát phải 4 mm)
	# Dải [y_h0 .. y_contact]
	_quad4(
		b_curb, mat_key,
		_v3(o_a, y_h0), _v3(o_m0_rec, y_h0), _v3(o_m0_rec, y_contact), _v3(o_a, y_contact),
		no_l, CURB_COL_FOOT_DARK, CURB_COL_JOINT_LO, col_j_contact, CURB_COL_LO
	)
	b_curb.quad(
		mat_key,
		_v3(o_m0_rec, y_h0), _v3(o_m1_rec, y_h0), _v3(o_m1_rec, y_contact), _v3(o_m0_rec, y_contact),
		no3, CURB_COL_JOINT_LO, col_j_contact
	)
	_quad4(
		b_curb, mat_key,
		_v3(o_m1_rec, y_h0), _v3(o_b, y_h0), _v3(o_b, y_contact), _v3(o_m1_rec, y_contact),
		no_r, CURB_COL_JOINT_LO, CURB_COL_FOOT_DARK, CURB_COL_LO, col_j_contact
	)
	# Dải [y_contact .. y_ao]
	_quad4(
		b_curb, mat_key,
		_v3(o_a, y_contact), _v3(o_m0_rec, y_contact), _v3(o_m0_rec, y_ao), _v3(o_a, y_ao),
		no_l, CURB_COL_LO, col_j_contact, CURB_COL_JOINT_MID, CURB_COL_SIDE_MID
	)
	b_curb.quad(
		mat_key,
		_v3(o_m0_rec, y_contact), _v3(o_m1_rec, y_contact), _v3(o_m1_rec, y_ao), _v3(o_m0_rec, y_ao),
		no3, col_j_contact, CURB_COL_JOINT_MID
	)
	_quad4(
		b_curb, mat_key,
		_v3(o_m1_rec, y_contact), _v3(o_b, y_contact), _v3(o_b, y_ao), _v3(o_m1_rec, y_ao),
		no_r, col_j_contact, CURB_COL_LO, CURB_COL_SIDE_MID, CURB_COL_JOINT_MID
	)
	# Dải [y_ao .. y_side_top / y_side_rec]
	_quad4(
		b_curb, mat_key,
		_v3(o_a, y_ao), _v3(o_m0_rec, y_ao), _v3(o_m0_rec, y_side_rec), _v3(o_a, y_side_top),
		no_l, CURB_COL_SIDE_MID, CURB_COL_JOINT_MID, CURB_COL_JOINT_TOP, hi_side
	)
	b_curb.quad(
		mat_key,
		_v3(o_m0_rec, y_ao), _v3(o_m1_rec, y_ao), _v3(o_m1_rec, y_side_rec), _v3(o_m0_rec, y_side_rec),
		no3, CURB_COL_JOINT_MID, CURB_COL_JOINT_TOP
	)
	_quad4(
		b_curb, mat_key,
		_v3(o_m1_rec, y_ao), _v3(o_b, y_ao), _v3(o_b, y_side_top), _v3(o_m1_rec, y_side_rec),
		no_r, CURB_COL_JOINT_MID, CURB_COL_SIDE_MID, hi_side, CURB_COL_JOINT_TOP
	)

	# 3. Mặt vát ngoài 45° qua rãnh U phẳng
	if use_bevel_out:
		var nb_out3: Vector3 = (no3 + Vector3.UP).normalized()
		var nb_out_l: Vector3 = (no_l + Vector3.UP).normalized()
		var nb_out_r: Vector3 = (no_r + Vector3.UP).normalized()
		_quad4(
			b_curb, mat_key,
			_v3(o_a, y_side_top), _v3(o_m0_rec, y_side_rec), _v3(to_m0_rec, y_curb_rec), _v3(to_a, y_curb),
			nb_out_l, CURB_COL_CHAMFER_LO, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP, CURB_COL_BEVEL_HI
		)
		b_curb.quad(
			mat_key,
			_v3(o_m0_rec, y_side_rec), _v3(o_m1_rec, y_side_rec), _v3(to_m1_rec, y_curb_rec), _v3(to_m0_rec, y_curb_rec),
			nb_out3, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP
		)
		_quad4(
			b_curb, mat_key,
			_v3(o_m1_rec, y_side_rec), _v3(o_b, y_side_top), _v3(to_b, y_curb), _v3(to_m1_rec, y_curb_rec),
			nb_out_r, CURB_COL_JOINT_TOP, CURB_COL_CHAMFER_LO, CURB_COL_BEVEL_HI, CURB_COL_JOINT_TOP
		)

	# 4. Mặt đỉnh phẳng qua rãnh U (đáy giữa phẳng ngang Vector3.UP tô đặc màu vữa -> rõ nét 100%, 0% shadow acne)
	var top_out_a: Vector2 = to_a if use_bevel_out else o_a
	var top_out_m0: Vector2 = to_m0_rec if use_bevel_out else o_m0_rec
	var top_out_m1: Vector2 = to_m1_rec if use_bevel_out else o_m1_rec
	var top_out_b: Vector2 = to_b if use_bevel_out else o_b
	var top_in_a: Vector2 = ti_a if use_bevel_in else i_a
	var top_in_m0: Vector2 = ti_m0_rec if use_bevel_in else i_m0_rec
	var top_in_m1: Vector2 = ti_m1_rec if use_bevel_in else i_m1_rec
	var top_in_b: Vector2 = ti_b if use_bevel_in else i_b
	var y_top_out_m: float = y_curb_rec if use_bevel_out else y_side_rec
	var y_top_in_m: float = y_curb_rec if use_bevel_in else y_in_rec

	_quad4(
		b_curb, mat_key,
		_v3(top_in_a, y_curb), _v3(top_out_a, y_curb), _v3(top_out_m0, y_top_out_m), _v3(top_in_m0, y_top_in_m),
		ntop_l, CURB_COL_TOP_IN, CURB_COL_TOP, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP
	)
	_quad4(
		b_curb, mat_key,
		_v3(top_in_m0, y_top_in_m), _v3(top_out_m0, y_top_out_m), _v3(top_out_m1, y_top_out_m), _v3(top_in_m1, y_top_in_m),
		Vector3.UP, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP
	)
	_quad4(
		b_curb, mat_key,
		_v3(top_in_m1, y_top_in_m), _v3(top_out_m1, y_top_out_m), _v3(top_out_b, y_curb), _v3(top_in_b, y_curb),
		ntop_r, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP, CURB_COL_TOP, CURB_COL_TOP_IN
	)

	# 5. Mặt vát trong 45° qua rãnh U phẳng
	if use_bevel_in:
		var nb_in3: Vector3 = (ni3 + Vector3.UP).normalized()
		var nb_in_l: Vector3 = (ni_l + Vector3.UP).normalized()
		var nb_in_r: Vector3 = (ni_r + Vector3.UP).normalized()
		_quad4(
			b_curb, mat_key,
			_v3(i_m0_rec, y_in_rec), _v3(i_a, y_in_top), _v3(ti_a, y_curb), _v3(ti_m0_rec, y_curb_rec),
			nb_in_l, CURB_COL_JOINT_TOP, CURB_COL_IN_HI, CURB_COL_BEVEL_HI, CURB_COL_JOINT_TOP
		)
		b_curb.quad(
			mat_key,
			_v3(i_m1_rec, y_in_rec), _v3(i_m0_rec, y_in_rec), _v3(ti_m0_rec, y_curb_rec), _v3(ti_m1_rec, y_curb_rec),
			nb_in3, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP
		)
		_quad4(
			b_curb, mat_key,
			_v3(i_b, y_in_top), _v3(i_m1_rec, y_in_rec), _v3(ti_m1_rec, y_curb_rec), _v3(ti_b, y_curb),
			nb_in_r, CURB_COL_IN_HI, CURB_COL_JOINT_TOP, CURB_COL_JOINT_TOP, CURB_COL_BEVEL_HI
		)

	# 6. Mặt đứng trong lòng bồn: dải chân phẳng [yg_edge .. y_in_bot] khớp kín mép đất + bậc ngang nhỏ + rãnh U phẳng phía trên
	var y_inner_hi_end: float = y_in_top if use_bevel_in else y_curb
	var y_inner_hi_mid: float = y_in_rec if use_bevel_in else y_curb_rec
	var col_inner_hi: Color = CURB_COL_IN_HI if use_bevel_in else CURB_COL_TOP_IN
	if y_inner_hi_end > yg_edge + 0.005:
		var y_in_bot: float = minf(yg_edge + 0.003, y_inner_hi_mid - 0.002)
		_quad4(
			b_curb, mat_key,
			_v3(i_m0, yg_edge), _v3(i_a, yg_edge), _v3(i_a, y_in_bot), _v3(i_m0, y_in_bot),
			ni3, CURB_COL_JOINT_LO, CURB_COL_IN_LO, CURB_COL_IN_LO, CURB_COL_JOINT_LO
		)
		b_curb.quad(mat_key, _v3(i_m1, yg_edge), _v3(i_m0, yg_edge), _v3(i_m0, y_in_bot), _v3(i_m1, y_in_bot), ni3, CURB_COL_JOINT_LO, CURB_COL_JOINT_LO)
		_quad4(
			b_curb, mat_key,
			_v3(i_b, yg_edge), _v3(i_m1, yg_edge), _v3(i_m1, y_in_bot), _v3(i_b, y_in_bot),
			ni3, CURB_COL_IN_LO, CURB_COL_JOINT_LO, CURB_COL_JOINT_LO, CURB_COL_IN_LO
		)
		b_curb.tri(
			mat_key,
			[_v3(i_m0_rec, y_in_bot), _v3(i_m0, y_in_bot), _v3(i_a, y_in_bot)],
			up_norms, Builder.NO_UV,
			[CURB_COL_JOINT_LO, CURB_COL_JOINT_LO, CURB_COL_IN_LO]
		)
		b_curb.quad(
			mat_key,
			_v3(i_m0_rec, y_in_bot), _v3(i_m1_rec, y_in_bot), _v3(i_m1, y_in_bot), _v3(i_m0, y_in_bot),
			Vector3.UP, CURB_COL_JOINT_LO, CURB_COL_JOINT_LO
		)
		b_curb.tri(
			mat_key,
			[_v3(i_m1_rec, y_in_bot), _v3(i_b, y_in_bot), _v3(i_m1, y_in_bot)],
			up_norms, Builder.NO_UV,
			[CURB_COL_JOINT_LO, CURB_COL_IN_LO, CURB_COL_JOINT_LO]
		)
		_quad4(
			b_curb, mat_key,
			_v3(i_m0_rec, y_in_bot), _v3(i_a, y_in_bot), _v3(i_a, y_inner_hi_end), _v3(i_m0_rec, y_inner_hi_mid),
			ni_l, CURB_COL_JOINT_LO, CURB_COL_IN_LO, col_inner_hi, CURB_COL_JOINT_TOP
		)
		b_curb.quad(
			mat_key,
			_v3(i_m1_rec, y_in_bot), _v3(i_m0_rec, y_in_bot), _v3(i_m0_rec, y_inner_hi_mid), _v3(i_m1_rec, y_inner_hi_mid),
			ni3, CURB_COL_JOINT_LO, CURB_COL_JOINT_TOP
		)
		_quad4(
			b_curb, mat_key,
			_v3(i_b, y_in_bot), _v3(i_m1_rec, y_in_bot), _v3(i_m1_rec, y_inner_hi_mid), _v3(i_b, y_inner_hi_end),
			ni_r, CURB_COL_IN_LO, CURB_COL_JOINT_LO, CURB_COL_JOINT_TOP, col_inner_hi
		)
	elif y_inner_hi_end > yg_edge:
		b_curb.quad(mat_key, _v3(i_b, yg_edge), _v3(i_a, yg_edge), _v3(i_a, y_inner_hi_end), _v3(i_b, y_inner_hi_end), ni3, CURB_COL_IN_LO, col_inner_hi)


## Nội suy 4 đường rail vuông góc 90.0° tuyệt đối theo tọa độ dọc `s` trên đoạn thẳng [o0 -> o1].
func _eval_straight_rails(
	s: float,
	seg_len: float,
	o0: Vector2, o1: Vector2,
	to0: Vector2, to1: Vector2, s_to0: float, s_to1: float,
	ti0: Vector2, ti1: Vector2, s_ti0: float, s_ti1: float,
	i0: Vector2, i1: Vector2, s_i0: float, s_i1: float
) -> Array[Vector2]:
	if s <= 0.0001 and absf(s_to0) <= 0.0002 and absf(s_ti0) <= 0.0002 and absf(s_i0) <= 0.0002:
		return [o0, to0, ti0, i0]
	if s >= seg_len - 0.0001 and absf(s_to1 - seg_len) <= 0.0002 and absf(s_ti1 - seg_len) <= 0.0002 and absf(s_i1 - seg_len) <= 0.0002:
		return [o1, to1, ti1, i1]
	var uo: float = clampf(s / maxf(seg_len, 1e-5), 0.0, 1.0)
	var uto: float = clampf((s - s_to0) / maxf(s_to1 - s_to0, 1e-5), 0.0, 1.0)
	var uti: float = clampf((s - s_ti0) / maxf(s_ti1 - s_ti0, 1e-5), 0.0, 1.0)
	var ui: float = clampf((s - s_i0) / maxf(s_i1 - s_i0, 1e-5), 0.0, 1.0)
	return [o0.lerp(o1, uo), to0.lerp(to1, uto), ti0.lerp(ti1, uti), i0.lerp(i1, ui)]


## Phát 1 dải vòng chuyển sắc AO đất/cỏ giữa hai đường đồng tâm, tự xử lý cạnh thu gọn thành tam giác.
func _emit_ao_ring_band(
	b_grass: Builder,
	grass_key: String,
	p0: Vector2,
	p1: Vector2,
	y_out: float,
	q0: Vector2,
	q1: Vector2,
	y_in: float,
	n_slope: Vector3,
	col_out: Color,
	col_in: Color
) -> void:
	var has_p: bool = p0.distance_to(p1) > 0.0005
	var has_q: bool = q0.distance_to(q1) > 0.0005
	if has_p and has_q:
		b_grass.quad(grass_key, _v3(p0, y_out), _v3(p1, y_out), _v3(q1, y_in), _v3(q0, y_in), n_slope, col_out, col_in)
	elif has_p:
		b_grass.tri(grass_key, [_v3(p0, y_out), _v3(p1, y_out), _v3(q0, y_in)], [n_slope, n_slope, n_slope], Builder.NO_UV, [col_out, col_out, col_in])
	elif has_q:
		b_grass.tri(grass_key, [_v3(p0, y_out), _v3(q1, y_in), _v3(q0, y_in)], [n_slope, n_slope, n_slope], Builder.NO_UV, [col_out, col_in, col_in])


## Dựng bồn cây G1..G9: chia viên bó vỉa đúc sẵn vuông góc 90° + rãnh mạch vữa 3D + hốc lỗ thoát nước chữ nhật + 2 lớp Ring AO đất ẩm/cỏ.
func _emit_planter_rings(
	b_curb: Builder,
	b_grass: Builder,
	outer_pts: Array[Vector2],
	bevel_out_pts: Array[Vector2],
	bevel_in_pts: Array[Vector2],
	inner_pts: Array[Vector2],
	soil_pts: Array[Vector2],
	core_pts: Array[Vector2],
	y_curb: float,
	bw_out: float,
	bw_in: float,
	y_grass: float
) -> void:
	var n: int = outer_pts.size()
	if n < 3 or bevel_out_pts.size() != n or bevel_in_pts.size() != n or inner_pts.size() != n:
		return

	var yg: float = minf(y_grass, y_curb - 0.024)
	var yg_mid: float = maxf(0.015, yg - 0.004)
	var yg_edge: float = maxf(0.010, yg - 0.012)

	var use_bevel_out: bool = bw_out > 0.002 and y_curb > bw_out + 0.03
	var use_bevel_in: bool = bw_in > 0.002 and y_curb > bw_in + yg_edge + 0.012
	var y_side_top: float = (y_curb - bw_out) if use_bevel_out else y_curb
	var y_in_top: float = (y_curb - bw_in) if use_bevel_in else y_curb
	var y_road: float = road_surface_y
	var y_ao_mid: float = y_road + 0.056
	var jw: float = clampf(block_joint_width, 0.006, 0.06)

	# Bắt đầu duyệt từ cạnh thẳng đầu tiên (seg_len >= 0.65) để mọi chuỗi cung bo góc không bị cắt đôi qua chỉ số 0
	var start_edge: int = 0
	for idx in n:
		if outer_pts[idx].distance_to(outer_pts[(idx + 1) % n]) >= 0.65:
			start_edge = idx
			break

	var step: int = 0
	while step < n:
		var edge_idx: int = (start_edge + step) % n
		var next_idx: int = (edge_idx + 1) % n
		var o0: Vector2 = outer_pts[edge_idx]
		var o1: Vector2 = outer_pts[next_idx]
		var seg_len: float = o0.distance_to(o1)

		if seg_len >= 0.65:
			var to0: Vector2 = bevel_out_pts[edge_idx]
			var to1: Vector2 = bevel_out_pts[next_idx]
			var ti0: Vector2 = bevel_in_pts[edge_idx]
			var ti1: Vector2 = bevel_in_pts[next_idx]
			var i0: Vector2 = inner_pts[edge_idx]
			var i1: Vector2 = inner_pts[next_idx]

			var dir2: Vector2 = (o1 - o0) / seg_len
			var no2 := Vector2(dir2.y, -dir2.x)
			var ni2 := -no2

			var s_to0: float = (to0 - o0).dot(dir2)
			var s_to1: float = (to1 - o0).dot(dir2)
			var s_ti0: float = (ti0 - o0).dot(dir2)
			var s_ti1: float = (ti1 - o0).dot(dir2)
			var s_i0: float = (i0 - o0).dot(dir2)
			var s_i1: float = (i1 - o0).dot(dir2)

			var s_min_perp: float = maxf(0.0, maxf(s_to0, maxf(s_ti0, s_i0)))
			var s_max_perp: float = minf(seg_len, minf(s_to1, minf(s_ti1, s_i1)))
			var avail_perp: float = s_max_perp - s_min_perp

			var joint_centers: Array[float] = []
			# Nâng ngưỡng avail_perp > 0.95 để 4 đoạn mũi thẳng ngắn 0.66 m ở cửa G5/G6 liền khối sắc gọn (0% rãnh cắt vụn sát R_throat)
			if avail_perp > 0.95:
				var jc_start: float = s_min_perp + jw * 0.5
				var jc_end: float = s_max_perp - jw * 0.5
				joint_centers.append(jc_start)
				var n_blocks: int = maxi(1, int(round(seg_len / maxf(block_joint_spacing, 0.35))))
				for k in range(1, n_blocks):
					var s_k: float = float(k) * (seg_len / float(n_blocks))
					if s_k >= jc_start + 0.25 and s_k <= jc_end - 0.25:
						joint_centers.append(s_k)
				if jc_end >= jc_start + 0.25:
					joint_centers.append(jc_end)

			if joint_centers.is_empty():
				_emit_curb_block_span(
					b_curb, o0, to0, ti0, i0, o1, to1, ti1, i1,
					no2, ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
					use_bevel_out, use_bevel_in, false
				)
			else:
				var m_cnt: int = joint_centers.size()
				var n_main_blocks: int = maxi(0, m_cnt - 1)
				var weep_flags: Array[bool] = []
				weep_flags.resize(n_main_blocks)
				for wb in n_main_blocks:
					weep_flags[wb] = false
				if seg_len > 3.5 and n_main_blocks > 0:
					var block_len_est: float = seg_len / float(n_main_blocks)
					var step_b: int = maxi(2, int(round(weep_hole_spacing / maxf(block_len_est, 0.25))))
					var hole_count: int = maxi(1, int(floor(float(n_main_blocks - 1) / float(step_b))) + 1)
					if (hole_count - 1) * step_b >= n_main_blocks - 1 and n_main_blocks > 3:
						hole_count = maxi(1, hole_count - 1)
					var start_b: int = clampi(int(floor(float(n_main_blocks - 1 - (hole_count - 1) * step_b) * 0.5)), 0, n_main_blocks - 1)
					for h in hole_count:
						var b_idx: int = start_b + h * step_b
						if b_idx >= 0 and b_idx < n_main_blocks:
							weep_flags[b_idx] = true

				var cur_r: Array[Vector2] = [o0, to0, ti0, i0]
				for j_idx in m_cnt:
					var jc: float = joint_centers[j_idx]
					var s_a: float = maxf(0.0, jc - jw * 0.50)
					var s_m0: float = clampf(jc - jw * 0.33, s_a + 0.0005, seg_len)
					var s_b: float = minf(seg_len, jc + jw * 0.50)
					var s_m1: float = clampf(jc + jw * 0.33, s_m0 + 0.0005, maxf(s_m0 + 0.0005, s_b - 0.0005))
					var r_a: Array[Vector2] = _eval_straight_rails(
						s_a, seg_len, o0, o1, to0, to1, s_to0, s_to1, ti0, ti1, s_ti0, s_ti1, i0, i1, s_i0, s_i1
					)
					var r_m0: Array[Vector2] = _eval_straight_rails(
						s_m0, seg_len, o0, o1, to0, to1, s_to0, s_to1, ti0, ti1, s_ti0, s_ti1, i0, i1, s_i0, s_i1
					)
					var r_m1: Array[Vector2] = _eval_straight_rails(
						s_m1, seg_len, o0, o1, to0, to1, s_to0, s_to1, ti0, ti1, s_ti0, s_ti1, i0, i1, s_i0, s_i1
					)
					var r_b: Array[Vector2] = _eval_straight_rails(
						s_b, seg_len, o0, o1, to0, to1, s_to0, s_to1, ti0, ti1, s_ti0, s_ti1, i0, i1, s_i0, s_i1
					)
					if cur_r[0].distance_to(r_a[0]) > 0.0002 or cur_r[3].distance_to(r_a[3]) > 0.0002:
						var has_wh: bool = (j_idx > 0) and ((j_idx - 1) < n_main_blocks) and weep_flags[j_idx - 1]
						_emit_curb_block_span(
							b_curb, cur_r[0], cur_r[1], cur_r[2], cur_r[3],
							r_a[0], r_a[1], r_a[2], r_a[3],
							no2, ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
							use_bevel_out, use_bevel_in, has_wh
						)
					_emit_curb_joint_vgroove(
						b_curb, r_a, r_m0, r_m1, r_b,
						no2, ni2, dir2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in
					)
					cur_r = r_b

				if cur_r[0].distance_to(o1) > 0.0002 or cur_r[3].distance_to(i1) > 0.0002:
					_emit_curb_block_span(
						b_curb, cur_r[0], cur_r[1], cur_r[2], cur_r[3],
						o1, to1, ti1, i1,
						no2, ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in, false
					)
			step += 1
		else:
			# Gom chuỗi các đoạn dây cung liên tiếp (seg_len < 0.65) của góc bo tròn hoặc cung lõm vòng xuyến G5/G6
			var curve_edges: Array[int] = []
			var curve_lens: Array[float] = []
			var l_curve: float = 0.0
			while step < n:
				var ce_idx: int = (start_edge + step) % n
				var cn_idx: int = (ce_idx + 1) % n
				var clen: float = outer_pts[ce_idx].distance_to(outer_pts[cn_idx])
				if clen >= 0.65:
					break
				curve_edges.append(ce_idx)
				curve_lens.append(clen)
				l_curve += clen
				step += 1

			var c_cnt: int = curve_edges.size()
			var chord_joint_u: Array[float] = []
			chord_joint_u.resize(c_cnt)
			for ci in c_cnt:
				chord_joint_u[ci] = -1.0

			if l_curve >= 1.10 and c_cnt > 1:
				var n_cblocks: int = maxi(2, int(round(l_curve / 0.72)))
				for cb in range(1, n_cblocks):
					var target_s: float = float(cb) * l_curve / float(n_cblocks)
					var acc_s: float = 0.0
					for ci in c_cnt:
						var clen: float = curve_lens[ci]
						if target_s >= acc_s and target_s <= acc_s + clen and clen >= jw * 2.0 and chord_joint_u[ci] < 0.0:
							var ce_test: int = curve_edges[ci]
							var cn_test: int = (ce_test + 1) % n
							if inner_pts[ce_test].distance_to(inner_pts[cn_test]) >= jw * 1.4:
								chord_joint_u[ci] = (target_s - acc_s) / maxf(clen, 1e-5)
							break
						acc_s += clen

			for ci in c_cnt:
				var ce_idx: int = curve_edges[ci]
				var cn_idx: int = (ce_idx + 1) % n
				var co0: Vector2 = outer_pts[ce_idx]
				var co1: Vector2 = outer_pts[cn_idx]
				var cto0: Vector2 = bevel_out_pts[ce_idx]
				var cto1: Vector2 = bevel_out_pts[cn_idx]
				var cti0: Vector2 = bevel_in_pts[ce_idx]
				var cti1: Vector2 = bevel_in_pts[cn_idx]
				var ci0: Vector2 = inner_pts[ce_idx]
				var ci1: Vector2 = inner_pts[cn_idx]

				var ceo: Vector2 = co1 - co0
				var cei: Vector2 = ci1 - ci0
				var cti_e: Vector2 = cti1 - cti0
				var c_len: float = ceo.length()
				if c_len <= 0.0002 and cei.length() <= 0.0002 and cti_e.length() <= 0.0002:
					continue

				var c_dir2: Vector2 = (ceo / c_len) if c_len > 0.0002 else Vector2.RIGHT
				var c_no2: Vector2 = Vector2(c_dir2.y, -c_dir2.x)
				var c_ni2: Vector2 = -c_no2
				if cei.length() > 0.0002:
					c_ni2 = Vector2(-cei.y, cei.x).normalized()
				elif cti_e.length() > 0.0002:
					c_ni2 = Vector2(-cti_e.y, cti_e.x).normalized()

				var u_j: float = chord_joint_u[ci]
				if u_j >= 0.0 and c_len >= jw * 2.0:
					var half_u: float = (jw * 0.50) / c_len
					var flat_u: float = (jw * 0.33) / c_len
					var u_mid: float = clampf(u_j, half_u + 0.05, 1.0 - half_u - 0.05)
					var u_a: float = u_mid - half_u
					var u_m0: float = u_mid - flat_u
					var u_m1: float = u_mid + flat_u
					var u_b: float = u_mid + half_u

					var cr_a: Array[Vector2] = [co0.lerp(co1, u_a), cto0.lerp(cto1, u_a), cti0.lerp(cti1, u_a), ci0.lerp(ci1, u_a)]
					var cr_m0: Array[Vector2] = [co0.lerp(co1, u_m0), cto0.lerp(cto1, u_m0), cti0.lerp(cti1, u_m0), ci0.lerp(ci1, u_m0)]
					var cr_m1: Array[Vector2] = [co0.lerp(co1, u_m1), cto0.lerp(cto1, u_m1), cti0.lerp(cti1, u_m1), ci0.lerp(ci1, u_m1)]
					var cr_b: Array[Vector2] = [co0.lerp(co1, u_b), cto0.lerp(cto1, u_b), cti0.lerp(cti1, u_b), ci0.lerp(ci1, u_b)]

					_emit_curb_block_span(
						b_curb, co0, cto0, cti0, ci0, cr_a[0], cr_a[1], cr_a[2], cr_a[3],
						c_no2, c_ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in, false
					)
					_emit_curb_joint_vgroove(
						b_curb, cr_a, cr_m0, cr_m1, cr_b,
						c_no2, c_ni2, c_dir2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in
					)
					_emit_curb_block_span(
						b_curb, cr_b[0], cr_b[1], cr_b[2], cr_b[3], co1, cto1, cti1, ci1,
						c_no2, c_ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in, false
					)
				else:
					_emit_curb_block_span(
						b_curb, co0, cto0, cti0, ci0, co1, cto1, cti1, ci1,
						c_no2, c_ni2, y_road, y_ao_mid, y_side_top, y_in_top, y_curb, yg_edge,
						use_bevel_out, use_bevel_in, false
					)

	# Đáy kín tại y = 0.0 để ngồi khít lên nền xi măng (+0.028 u) mà không bao giờ hở khe
	_emit_flat_poly(b_curb, "bo_via_bon_cay", outer_pts, 0.0, Vector3.DOWN, CURB_COL_BOT)

	# Lòng thảm cỏ "co_dao_co" xanh tự nhiên không đốm vàng neon, kèm 2 lớp Ring AO đất ẩm nghiêng pháp tuyến 3D thực
	var grass_key := "co_dao_co"
	var clean_soil: Array[Vector2] = _dedup_closed_poly(soil_pts, 0.0005)
	var clean_core: Array[Vector2] = _dedup_closed_poly(core_pts, 0.0005)
	var soil_ok: bool = soil_pts.size() == n and clean_soil.size() >= 3 and not Geometry2D.triangulate_polygon(PackedVector2Array(clean_soil)).is_empty()
	var core_ok: bool = core_pts.size() == n and clean_core.size() >= 3 and not Geometry2D.triangulate_polygon(PackedVector2Array(clean_core)).is_empty()

	if soil_ok and core_ok:
		for i in n:
			var j: int = (i + 1) % n
			var i0: Vector2 = inner_pts[i]
			var i1: Vector2 = inner_pts[j]
			var s0: Vector2 = soil_pts[i]
			var s1: Vector2 = soil_pts[j]
			var c0: Vector2 = core_pts[i]
			var c1: Vector2 = core_pts[j]

			var e_ref: Vector2 = (i1 - i0) if i0.distance_to(i1) > 0.0005 else (s1 - s0)
			var n_slope1: Vector3 = Vector3.UP
			var n_slope2: Vector3 = Vector3.UP
			if e_ref.length() > 0.0005:
				var out_xz: Vector3 = Vector3(e_ref.y, 0.0, -e_ref.x).normalized()
				n_slope1 = (out_xz * 0.14 + Vector3.UP).normalized()
				n_slope2 = (out_xz * 0.06 + Vector3.UP).normalized()

			# Ring AO 1: Viền đất ẩm tối sát chân thành đá (inner_pts @ yg_edge -> soil_pts @ yg_mid)
			_emit_ao_ring_band(b_grass, grass_key, i0, i1, yg_edge, s0, s1, yg_mid, n_slope1, SOIL_COL_EDGE, SOIL_COL_MID)

			# Ring AO 2: Vành chuyển tiếp mùn lá nâu ấm -> mép cỏ -> thảm cỏ (soil_pts @ yg_mid -> core_pts @ yg)
			var m0: Vector2 = s0.lerp(c0, 0.45)
			var m1: Vector2 = s1.lerp(c1, 0.45)
			var yg_m2: float = lerpf(yg_mid, yg, 0.45)
			_emit_ao_ring_band(b_grass, grass_key, s0, s1, yg_mid, m0, m1, yg_m2, n_slope2, SOIL_COL_MID, PLANTER_GRASS_EDGE)
			_emit_ao_ring_band(b_grass, grass_key, m0, m1, yg_m2, c0, c1, yg, n_slope2, PLANTER_GRASS_EDGE, PLANTER_GRASS_COL)

		_emit_flat_poly(b_grass, grass_key, clean_core, yg, Vector3.UP, PLANTER_GRASS_COL)
	elif soil_ok:
		for i in n:
			var j: int = (i + 1) % n
			_emit_ao_ring_band(b_grass, grass_key, inner_pts[i], inner_pts[j], yg_edge, soil_pts[i], soil_pts[j], yg, Vector3.UP, SOIL_COL_EDGE, PLANTER_GRASS_COL)
		_emit_flat_poly(b_grass, grass_key, clean_soil, yg, Vector3.UP, PLANTER_GRASS_COL)
	else:
		_emit_flat_poly(b_grass, grass_key, inner_pts, yg_edge, Vector3.UP, PLANTER_GRASS_COL)


## Dựng bồn cây từ đa giác thế giới `world_pts` được sinh 6 vòng đồng dạng qua `_build_filleted_ring`.
func _build_filleted_planter(b_curb: Builder, b_grass: Builder, world_pts: Array[Vector2], radii: Variant) -> void:
	var local_raw: Array[Vector2] = []
	for wp in world_pts:
		local_raw.append(_w2l(wp.x, wp.y))
	local_raw = _ensure_cw(local_raw)

	var bw_out: float = minf(curb_chamfer, curb_width * 0.35)
	var bw_in: float = minf(0.018, curb_width * 0.25)

	var outer: Array[Vector2] = _build_filleted_ring(local_raw, radii, 0.0, corner_segments)
	var bevel_out: Array[Vector2] = _build_filleted_ring(local_raw, radii, bw_out, corner_segments)
	var bevel_in: Array[Vector2] = _build_filleted_ring(local_raw, radii, maxf(bw_out, curb_width - bw_in), corner_segments)
	var inner: Array[Vector2] = _build_filleted_ring(local_raw, radii, curb_width, corner_segments)
	var soil: Array[Vector2] = _build_filleted_ring(local_raw, radii, curb_width + GRASS_AO_RING1, corner_segments)
	var core: Array[Vector2] = _build_filleted_ring(local_raw, radii, curb_width + GRASS_AO_RING1 + GRASS_AO_RING2, corner_segments)
	_emit_planter_rings(b_curb, b_grass, outer, bevel_out, bevel_in, inner, soil, core, curb_height, bw_out, bw_in, grass_height)


func _build_rect_planter(b_curb: Builder, b_grass: Builder, x0_w: float, x1_w: float, z0_w: float, z1_w: float, corner_r: float) -> void:
	var rect_pts: Array[Vector2] = [
		Vector2(x0_w, z0_w),
		Vector2(x1_w, z0_w),
		Vector2(x1_w, z1_w),
		Vector2(x0_w, z1_w),
	]
	_build_filleted_planter(b_curb, b_grass, rect_pts, corner_r)


## Tính chuỗi điểm mũi đầu lối vào trong hệ tọa độ góc phần tư chuẩn (u >= 0 ra xa tâm X, v >= 0 ra xa tâm Z):
## - Góc ngoài (dx_gate, dz_edge) vuông 90° sắc gọn (chỉ bo viền cực nhỏ R_tip = 0.04 u),
## - Đi thẳng song song dọc u = dx_gate vào trong (~0.80 m) tới cổ trong,
## - Bo tiếp tuyến nhẹ R_throat = 0.12 u tại giao điểm với cung tròn đồng tâm r_arc.
## Với `inset > 0`, các cung lồi nhỏ có bán kính <= inset tự thu gọn về điểm giao tiếp tuyến (cùng số đỉnh cố định) để 6 vòng khớp 1-1 và không bao giờ tự cắt.
func _sample_nose_uv(dx_gate: float, dz_edge: float, r_arc: float, r_tip: float, r_throat: float, inset: float) -> Array[Vector2]:
	const N_TIP := 5
	const N_THROAT := 6
	var pts_uv: Array[Vector2] = []

	var dx_g: float = dx_gate + inset
	var dz_e: float = dz_edge - inset
	var r_a: float = r_arc + inset
	var r_t: float = maxf(0.0, r_tip - inset)
	var r_th: float = maxf(0.0, r_throat - inset)

	if dx_g * dx_g + dz_e * dz_e <= r_a * r_a + 0.0001:
		var u_int: float = sqrt(maxf(0.0, r_a * r_a - dz_e * dz_e))
		var p_int := Vector2(u_int, dz_e)
		for _k in (N_TIP + N_THROAT):
			pts_uv.append(p_int)
		return pts_uv

	# 1. Góc vuông ngoài 90° tại (dx_g, dz_e) với bo viền R_tip (hoặc thu về góc nhọn nếu inset >= r_tip)
	if r_t > 0.002:
		var ctr_tip := Vector2(dx_g + r_t, dz_e - r_t)
		for k in N_TIP:
			var ang: float = PI * 0.5 + (PI * 0.5) * (float(k) / float(N_TIP - 1))
			pts_uv.append(ctr_tip + Vector2(cos(ang), sin(ang)) * r_t)
	else:
		var p_tip := Vector2(dx_g, dz_e)
		for _k in N_TIP:
			pts_uv.append(p_tip)

	# 2. Đoạn thẳng u = dx_g nối vào góc cổ trong gặp cung tròn R = r_a (bo R_throat hoặc thu về giao điểm thực)
	if r_th > 0.002 and dx_g < r_a - 0.005:
		var u_th: float = dx_g + r_th
		var v_th: float = sqrt(maxf(0.0001, (r_a + r_th) * (r_a + r_th) - u_th * u_th))
		v_th = minf(v_th, dz_e - r_t)
		var ctr_th := Vector2(u_th, v_th)
		var dir_th: Vector2 = ctr_th.normalized()
		var a_th0: float = PI
		var a_th1: float = atan2(-dir_th.y, -dir_th.x)
		var sw_th: float = wrapf(a_th1 - a_th0, 0.0, TAU)
		for k in N_THROAT:
			var ang: float = a_th0 + sw_th * (float(k) / float(N_THROAT - 1))
			pts_uv.append(ctr_th + Vector2(cos(ang), sin(ang)) * r_th)
	else:
		var v_hit: float = sqrt(maxf(0.0001, r_a * r_a - dx_g * dx_g))
		v_hit = minf(v_hit, dz_e - r_t)
		var p_hit := Vector2(dx_g, v_hit)
		for _k in N_THROAT:
			pts_uv.append(p_hit)

	return pts_uv


func _sample_outer_corner(corner: Vector2, dir_in_offset: Vector2, r_eff: float, a0: float, a1: float, segs: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var count: int = maxi(4, segs)
	if r_eff > 0.002:
		var ctr: Vector2 = corner + dir_in_offset * r_eff
		for k in count:
			var u: float = float(k) / float(count - 1)
			var ang: float = lerpf(a0, a1, u)
			pts.append(ctr + Vector2(cos(ang), sin(ang)) * r_eff)
	else:
		for _k in count:
			pts.append(corner)
	return pts


func _build_arc_ring(c: Vector2, x0_w: float, x1_w: float, z0_w: float, z1_w: float, east_cutout: bool, outer_corner_r: float, r_arc: float, r_tip: float, r_throat: float, inset: float) -> Array[Vector2]:
	var dx_gate: float = (c.x - x1_w) if east_cutout else (x0_w - c.x)
	var dz_top: float = c.y - z0_w
	var dz_bot: float = z1_w - c.y
	var sx: float = -1.0 if east_cutout else 1.0

	var uv_top: Array[Vector2] = _sample_nose_uv(dx_gate, dz_top, r_arc, r_tip, r_throat, inset)
	var uv_bot: Array[Vector2] = _sample_nose_uv(dx_gate, dz_bot, r_arc, r_tip, r_throat, inset)

	var nose_top_w: Array[Vector2] = []
	for p in uv_top:
		nose_top_w.append(Vector2(c.x + sx * p.x, c.y - p.y))
	var nose_bot_w: Array[Vector2] = []
	for p in uv_bot:
		nose_bot_w.append(Vector2(c.x + sx * p.x, c.y + p.y))

	var r_oc: float = maxf(0.0, outer_corner_r - inset)
	var r_a: float = r_arc + inset
	var x0_i: float = x0_w + inset
	var x1_i: float = x1_w - inset
	var z0_i: float = z0_w + inset
	var z1_i: float = z1_w - inset

	var ring_w: Array[Vector2] = []
	if east_cutout:
		# G5: Góc Tây-Bắc -> nose_top_w -> Cung lõm R_arc -> nose_bot_w đảo -> Góc Tây-Nam
		ring_w.append_array(_sample_outer_corner(Vector2(x0_i, z0_i), Vector2(1.0, 1.0), r_oc, PI, PI * 1.5, corner_segments))
		ring_w.append_array(nose_top_w)

		var p_arc_start: Vector2 = nose_top_w[nose_top_w.size() - 1]
		var p_arc_end: Vector2 = nose_bot_w[nose_bot_w.size() - 1]
		var a_arc0: float = atan2(p_arc_start.y - c.y, p_arc_start.x - c.x)
		var a_arc1: float = atan2(p_arc_end.y - c.y, p_arc_end.x - c.x)
		var sw_arc: float = wrapf(a_arc1 - a_arc0, -PI, PI)
		for k in range(1, arc_segments):
			var ang: float = a_arc0 + sw_arc * (float(k) / float(arc_segments))
			ring_w.append(c + Vector2(cos(ang), sin(ang)) * r_a)

		for idx in range(nose_bot_w.size() - 1, -1, -1):
			ring_w.append(nose_bot_w[idx])
		ring_w.append_array(_sample_outer_corner(Vector2(x0_i, z1_i), Vector2(1.0, -1.0), r_oc, PI * 0.5, PI, corner_segments))
	else:
		# G6: Góc Đông-Bắc -> Góc Đông-Nam -> nose_bot_w -> Cung lõm R_arc -> nose_top_w đảo
		ring_w.append_array(_sample_outer_corner(Vector2(x1_i, z0_i), Vector2(-1.0, 1.0), r_oc, -PI * 0.5, 0.0, corner_segments))
		# G17: roll only the southeast corner, keeping both straight tangent edges.
		var r_se := maxf(0.0, outer_corner_r + 0.20 - inset)
		ring_w.append_array(_sample_outer_corner(Vector2(x1_i, z1_i), Vector2(-1.0, -1.0), r_se, 0.0, PI * 0.5, corner_segments))
		ring_w.append_array(nose_bot_w)

		var p_arc_start: Vector2 = nose_bot_w[nose_bot_w.size() - 1]
		var p_arc_end: Vector2 = nose_top_w[nose_top_w.size() - 1]
		var a_arc0: float = atan2(p_arc_start.y - c.y, p_arc_start.x - c.x)
		var a_arc1: float = atan2(p_arc_end.y - c.y, p_arc_end.x - c.x)
		var sw_arc: float = wrapf(a_arc1 - a_arc0, -PI, PI)
		for k in range(1, arc_segments):
			var ang: float = a_arc0 + sw_arc * (float(k) / float(arc_segments))
			ring_w.append(c + Vector2(cos(ang), sin(ang)) * r_a)

		for idx in range(nose_top_w.size() - 1, -1, -1):
			ring_w.append(nose_top_w[idx])

	var ring_loc: Array[Vector2] = []
	for wp in ring_w:
		ring_loc.append(_w2l(wp.x, wp.y))
	return ring_loc


## Sinh bồn cỏ G5 & G6 ôm sát bồn hoa tròn trung tâm với đủ 6 vòng đồng dạng (vát 2 cạnh + 2 lớp Ring AO đất ẩm):
## - Cung khoét lõm R_arc = 2.95 u đồng tâm (33.45, +17.55), chừa khe vòng cung đúng 0.55 u quanh bồn tròn R = 2.40 u.
## - Cửa vào Bắc/Nam rộng 1.46 u (X = 32.72 .. 34.18), góc đầu lối vào vuông 90° sắc gọn (R_tip = 0.04 u, đi thẳng ~0.80 m rồi bo cổ R_throat = 0.12 u).
func _build_arc_planter(b_curb: Builder, b_grass: Builder, x0_w: float, x1_w: float, z0_w: float, z1_w: float, east_cutout: bool, outer_corner_r: float = 0.50) -> void:
	var c := ROUNDABOUT_W
	var r_arc: float = roundabout_cutout_radius
	var r_tip: float = clampf(arc_nose_radius, 0.01, 0.40)
	var r_throat: float = clampf(arc_throat_radius, 0.0, 0.40)
	var bw_out: float = minf(curb_chamfer, curb_width * 0.35)
	var bw_in: float = minf(0.018, curb_width * 0.25)

	var outer: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, 0.0)
	var bevel_out: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, bw_out)
	var bevel_in: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, maxf(bw_out, curb_width - bw_in))
	var inner: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, curb_width)
	var soil_r1: float = minf(ARC_AO_RING1, PLANTER_SOIL_BAND * 0.55)
	var soil: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, curb_width + soil_r1)
	var core: Array[Vector2] = _build_arc_ring(c, x0_w, x1_w, z0_w, z1_w, east_cutout, outer_corner_r, r_arc, r_tip, r_throat, curb_width + PLANTER_SOIL_BAND)
	_grading_g6_rim = not east_cutout
	_emit_planter_rings(b_curb, b_grass, outer, bevel_out, bevel_in, inner, soil, core, curb_height, bw_out, bw_in, grass_height)
	_grading_g6_rim = false


## Sinh trạm mặt cắt mũ đá tròn trung tâm tại góc `ang`: [p_soffit_in, p_out, p_bvo, p_bvi, p_in].
func _center_cap_station(c_loc: Vector2, ang: float, r_sof_in: float, r_o: float, r_bvo: float, r_bvi: float, r_i: float) -> Array[Vector2]:
	var dir := Vector2(cos(ang), sin(ang))
	return [
		c_loc + dir * r_sof_in,
		c_loc + dir * r_o,
		c_loc + dir * r_bvo,
		c_loc + dir * r_bvi,
		c_loc + dir * r_i,
	]


## Dựng 1 lát góc khép kín của mũ đá tròn trung tâm (đủ 6 mặt manifold, mặt đỉnh phẳng Vector3.UP 0% shadow acne, gầm bottom = true).
func _emit_center_cap_slice(
	b_curb: Builder,
	st0: Array[Vector2],
	st1: Array[Vector2],
	y_cap_bot: float,
	y_bvo0: float,
	y_bvo1: float,
	y_top0: float,
	y_top1: float,
	y_bvi0: float,
	y_bvi1: float,
	y_in_bot: float,
	c_side_lo0: Color,
	c_side_lo1: Color,
	c_side_hi0: Color,
	c_side_hi1: Color,
	c_bvo_hi0: Color,
	c_bvo_hi1: Color,
	c_top0: Color,
	c_top1: Color,
	c_bvi_hi0: Color,
	c_bvi_hi1: Color,
	c_in_hi0: Color,
	c_in_hi1: Color,
	c_in_lo0: Color,
	c_in_lo1: Color,
	c_sof_out0: Color,
	c_sof_out1: Color
) -> void:
	var eo: Vector2 = st1[1] - st0[1]
	if eo.length() <= 0.0001:
		return
	var no2: Vector2 = Vector2(eo.y, -eo.x).normalized()
	var no3 := Vector3(no2.x, 0.0, no2.y)
	var ni3 := -no3
	var nb_out3: Vector3 = (no3 + Vector3.UP).normalized()
	var nb_in3: Vector3 = (ni3 + Vector3.UP).normalized()

	_quad4(
		b_curb, "bo_via_da",
		_v3(st0[0], y_cap_bot), _v3(st1[0], y_cap_bot), _v3(st1[1], y_cap_bot), _v3(st0[1], y_cap_bot),
		Vector3.DOWN, CENTER_RIM_SOFFIT_IN, CENTER_RIM_SOFFIT_IN, c_sof_out1, c_sof_out0
	)
	_quad4(
		b_curb, "bo_via_da",
		_v3(st0[1], y_cap_bot), _v3(st1[1], y_cap_bot), _v3(st1[1], y_bvo1), _v3(st0[1], y_bvo0),
		no3, c_side_lo0, c_side_lo1, c_side_hi1, c_side_hi0
	)
	_quad4(
		b_curb, "bo_via_da",
		_v3(st0[1], y_bvo0), _v3(st1[1], y_bvo1), _v3(st1[2], y_top1), _v3(st0[2], y_top0),
		nb_out3, c_side_hi0, c_side_hi1, c_bvo_hi1, c_bvo_hi0
	)
	_quad4(
		b_curb, "bo_via_da",
		_v3(st0[3], y_top0), _v3(st0[2], y_top0), _v3(st1[2], y_top1), _v3(st1[3], y_top1),
		Vector3.UP, c_top0, c_top0, c_top1, c_top1
	)
	_quad4(
		b_curb, "bo_via_da",
		_v3(st1[4], y_bvi1), _v3(st0[4], y_bvi0), _v3(st0[3], y_top0), _v3(st1[3], y_top1),
		nb_in3, c_in_hi1, c_in_hi0, c_bvi_hi0, c_bvi_hi1
	)
	_quad4(
		b_curb, "bo_via_da",
		_v3(st1[4], y_in_bot), _v3(st0[4], y_in_bot), _v3(st0[4], y_bvi0), _v3(st1[4], y_bvi1),
		ni3, c_in_lo1, c_in_lo0, c_in_hi0, c_in_hi1
	)


## Bồn hoa tròn lớn xây cao tại tâm thế giới (33.45, +17.55), R_center = 2.40 u (48 đoạn mịn), cao theo center_curb_height:
## - Tầng 1: Chân đế vữa xi măng xám "xi_mang_xam" nhô rõ 2.4 cm khỏi mặt gạch, cao 0.062 u + gờ vát 45° lên 0.074 u, có viền AO tiếp giáp tại cốt đường +0.028 u.
## - Tầng 2: Thân trụ gạch thẻ đỏ cam "gach_op_cam" 48 đoạn mịn 4 dải chuyển sắc dọc Y (AO chân vữa -> gạch đỏ cam sáng rõ mạch vữa -> bóng đổ 2 tầng dưới gờ đua 5.0 cm).
## - Vành mũ đá "bo_via_da" rộng 0.18 u chia 24 đốt đá cong hướng tâm bằng mạch vữa rộng 2.6 cm (0% sọc lưới trục thế giới, gầm bottom = true, vát 2 cạnh).
## - Lòng cỏ "co_bon_cay" 48 đoạn mịn có pháp tuyến vòm 3D thực + 2 lớp Ring AO đất ẩm + lõi vòm 2 tầng đồng tâm mượt (0 cây/vật rời).
# G14: a handful of uneven herbaceous stems, not bonsai topiary or a clipped ring.
# A separate non-colliding mesh keeps these fine details out of ground ray queries.
func _g14_sprig(b: Builder, base: Vector3, h: float, phase: float, bloom: int) -> void:
	var tip := base + Vector3(cos(phase) * h * 0.23, h, sin(phase) * h * 0.27)
	var up := (tip - base).normalized()
	var right := up.cross(Vector3.FORWARD).normalized()
	var frame := Basis(right, up, right.cross(up).normalized())
	var stem := Color("#435138")
	b.prism("sprig", Transform3D(frame, (base + tip) * 0.5), 5, h * 0.013, h * 0.009,
		base.distance_to(tip), stem, Color("#5b6647"), true)
	for j in 5:
		var angle := phase + float(j) * 2.33
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var side := Vector3(-direction.z, 0.0, direction.x)
		var start := base.lerp(tip, 0.21 + float(j) * 0.14)
		var span := clampf(h * 0.37, 0.060, 0.165)
		var mid := start + direction * span * 0.54 + Vector3.UP * span * 0.30
		var end := start + direction * span + Vector3.UP * span * 0.42
		var leaf := Color("#698441") if bloom == 2 else Color("#456b42")
		b.quad("sprig", start, mid - side * span * 0.235, end, mid + side * span * 0.235,
			Vector3.UP, leaf.darkened(0.18), leaf)
		# Short lateral shoots and basal leaves make these read as leafy herbs,
		# rather than upright wires, without closing the exposed soil between bases.
		if j % 2 == 0:
			var shoot := start + direction * span * 0.48 + Vector3.UP * span * 0.24
			var far := shoot + direction * span * 0.84 + side * span * 0.45 + Vector3.UP * span * 0.55
			var knuckle := shoot.lerp(far, 0.56)
			b.quad("sprig", shoot, knuckle - side * span * 0.20, far, knuckle + side * span * 0.20,
				Vector3.UP, leaf.darkened(0.12), leaf)
		var basal := base + direction * span * 1.48 + Vector3.UP * span * (0.34 + 0.12 * float(j % 3))
		var base_mid := base.lerp(basal, 0.54) + Vector3.UP * span * 0.23
		b.quad("sprig", base, base_mid - side * span * 0.30, basal, base_mid + side * span * 0.30,
			Vector3.UP, leaf.darkened(0.19), leaf)
	if bloom <= 0:
		return
	var petal := Color("#bd3344") if bloom == 1 else Color("#c6a642")
	for j in 5:
		var t := phase + TAU * float(j) / 5.0
		var v := Vector3(cos(t), 0, sin(t))
		var w := Vector3(-v.z, 0, v.x)
		var rad := 0.049 if bloom == 1 else 0.032
		var m := tip + v * rad * 0.56 + Vector3.UP * rad * 0.54
		b.quad("sprig", tip, m - w * rad * 0.37, tip + v * rad + Vector3.UP * rad * 0.85,
			m + w * rad * 0.37, Vector3.UP, petal.darkened(0.10), petal)


func _build_g14_field_planting(root: Node3D) -> void:
	var b := Builder.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	b.mats["sprig"] = mat
	var c := _w2l(ROUNDABOUT_W.x, ROUNDABOUT_W.y)
	var soil := minf(center_grass_height, center_curb_height - 0.055) - 0.006
	# x, z (fraction of inner radius), height, bloom; the asymmetric pattern is
	# illustrative. Photo establishes sparse planting, not surveyed stem positions.
	var samples: Array[Vector4] = [
		Vector4(-0.63, 0.08, 0.26, 2), Vector4(-0.58, 0.14, 0.19, 2),
		Vector4(-0.37, -0.32, 0.61, 1), Vector4(-0.19, 0.35, 0.37, 0),
		Vector4(0.08, -0.53, 0.72, 0), Vector4(0.36, -0.12, 0.57, 1),
		Vector4(0.38, 0.40, 0.33, 1), Vector4(0.64, -0.27, 0.39, 0),
		Vector4(0.01, 0.12, 0.49, 0)]
	var r := maxf(0.25, center_island_radius - center_curb_width - 0.18)
	for i in samples.size():
		var a := samples[i]
		var pos := Vector3(c.x + a.x * r, soil, c.y + a.y * r)
		_g14_sprig(b, pos, a.z, float(i) * 2.17, int(a.w))
		_g14_sprig(b, pos + Vector3(0.047, 0, -0.036), a.z * 0.66, float(i) * 2.17 + 2.2, 0)
	# In the two adjacent beds the foreground growth is low and broken; no
	# continuous hedge or additional tree. Keep discrete leaves off the walkway.
	var sides: Array[Vector2] = [Vector2(30.12,20.23), Vector2(30.53,20.34),
		Vector2(30.86,20.30), Vector2(36.20,20.42), Vector2(36.58,20.35)]
	for i in sides.size():
		var q := _w2l(sides[i].x, sides[i].y)
		var pos := Vector3(q.x, 0.10, q.y)
		_g14_sprig(b, pos, 0.19 + 0.04 * float(i % 3), 2.30 * float(i), 0)
		_g14_sprig(b, pos + Vector3(0.085,0,0.03), 0.16, 1.43 * float(i), 0)
	root.add_child(b.commit("HoaThuaG14", false))


func _build_center_round_planter(b_curb: Builder, b_grass: Builder) -> void:
	var c_loc: Vector2 = _w2l(ROUNDABOUT_W.x, ROUNDABOUT_W.y)
	var r_out: float = center_island_radius
	var y_top: float = center_curb_height
	var sides: int = center_island_sides

	var cap_h: float = clampf(y_top * 0.23, 0.068, 0.095)
	var y_cap_bot: float = y_top - cap_h
	var overhang: float = 0.050
	var r_brick: float = maxf(0.40, r_out - overhang)
	var bw_out: float = minf(0.024, center_curb_width * 0.22)
	var bw_in: float = minf(0.020, center_curb_width * 0.20)
	var r_bv_out: float = maxf(0.36, r_out - bw_out)
	var r_in: float = maxf(0.30, r_out - center_curb_width)
	var r_bv_in: float = minf(r_bv_out - 0.01, r_in + bw_in)
	var r_soffit_in: float = clampf(r_brick - 0.015, r_in + 0.005, r_brick)

	var y_road: float = clampf(road_surface_y, 0.0, 0.05)
	var r_plinth: float = minf(r_out - 0.016, r_brick + 0.024)
	var y_plinth_v: float = minf(0.062, y_cap_bot * 0.34)
	var y_plinth_top: float = minf(0.074, y_cap_bot * 0.40)

	var y_brick_base: float = minf(y_plinth_top + 0.018, y_cap_bot - 0.060)
	var y_brick_ao1: float = maxf(y_brick_base + 0.020, y_cap_bot - 0.036)
	var y_brick_ao2: float = maxf(y_brick_ao1 + 0.008, y_cap_bot - 0.014)
	var y_bv_out_bot: float = y_top - bw_out
	var y_bv_in_bot: float = y_top - bw_in

	var y_deck: float = minf(center_grass_height, y_top - 0.055)
	var y_soil_edge: float = maxf(0.02, y_deck - 0.018)
	var y_soil_mid: float = maxf(0.02, y_deck - 0.006)
	var y_crown: float = minf(y_top - 0.035, y_deck + 0.016)
	var y_dome_mid: float = lerpf(y_deck, y_crown, 0.72)
	var col_moss_outer := Color(0.64, 0.62, 0.56)
	var col_earth_outer := Color(0.86, 0.88, 0.82)
	var col_dome_mid := Color(0.94, 0.96, 0.90)

	var r_grass_edge: float = minf(r_bv_in, r_in + 0.004)
	var r_ao1: float = maxf(0.20, r_in - CENTER_AO_RING1)
	var r_core: float = maxf(0.16, r_ao1 - CENTER_AO_RING2)
	var r_dome_mid: float = r_core * 0.50

	var r_collar_in: float = maxf(0.20, r_plinth - 0.008)
	var r_collar_out: float = roundabout_cutout_radius + 0.03
	var r_collar_bev: float = maxf(r_collar_in + 0.04, r_collar_out - 0.028)
	var r_collar_mid: float = minf(r_collar_out - 0.30, 2.674)
	var y_collar_top: float = 0.038
	var y_collar_lip: float = 0.032
	var y_collar_bot: float = 0.024
	var col_collar_ao := Color(0.78, 0.76, 0.73)
	var col_collar_top := Color(0.93, 0.91, 0.88)
	var col_collar_edge := Color(0.88, 0.86, 0.83)
	var col_collar_lip := Color(0.66, 0.64, 0.61)
	var col_collar_toe := Color(0.48, 0.46, 0.44)

	var pts_plinth: Array[Vector2] = []
	var pts_brick: Array[Vector2] = []
	var pts_grass_edge: Array[Vector2] = []
	var pts_ao1: Array[Vector2] = []
	var pts_core: Array[Vector2] = []
	var pts_dome_mid: Array[Vector2] = []
	var pts_collar_in: Array[Vector2] = []
	var pts_collar_mid: Array[Vector2] = []

	for i in sides:
		var a: float = TAU * float(i) / float(sides)
		var dir := Vector2(cos(a), sin(a))
		pts_plinth.append(c_loc + dir * r_plinth)
		pts_brick.append(c_loc + dir * r_brick)
		pts_grass_edge.append(c_loc + dir * r_grass_edge)
		pts_ao1.append(c_loc + dir * r_ao1)
		pts_core.append(c_loc + dir * r_core)
		pts_dome_mid.append(c_loc + dir * r_dome_mid)
		pts_collar_in.append(c_loc + dir * r_collar_in)
		pts_collar_mid.append(c_loc + dir * r_collar_mid)

	var p_crown: Vector3 = _v3(c_loc, y_crown)

	for i in sides:
		var j: int = (i + 1) % sides
		var pl0: Vector2 = pts_plinth[i]
		var pl1: Vector2 = pts_plinth[j]
		var br0: Vector2 = pts_brick[i]
		var br1: Vector2 = pts_brick[j]
		var ge0: Vector2 = pts_grass_edge[i]
		var ge1: Vector2 = pts_grass_edge[j]
		var ao0: Vector2 = pts_ao1[i]
		var ao1: Vector2 = pts_ao1[j]
		var gc0: Vector2 = pts_core[i]
		var gc1: Vector2 = pts_core[j]
		var dm0: Vector2 = pts_dome_mid[i]
		var dm1: Vector2 = pts_dome_mid[j]

		var epl: Vector2 = pl1 - pl0
		var no2: Vector2 = Vector2(epl.y, -epl.x).normalized()
		var no3 := Vector3(no2.x, 0.0, no2.y)

		# 1. Tầng 1 — Chân đế vữa xi măng xám 3 dải (đế âm + mặt đứng có AO tiếp giáp cốt đường +0.028 u + gờ vát 45° bắt sáng)
		if y_road > 0.002:
			b_curb.quad("xi_mang_xam", _v3(pl0, 0.0), _v3(pl1, 0.0), _v3(pl1, y_road), _v3(pl0, y_road), no3, CURB_COL_BOT, PLINTH_COL_CONTACT)
			b_curb.quad("xi_mang_xam", _v3(pl0, y_road), _v3(pl1, y_road), _v3(pl1, y_plinth_v), _v3(pl0, y_plinth_v), no3, PLINTH_COL_CONTACT, PLINTH_COL_HI)
		else:
			b_curb.quad("xi_mang_xam", _v3(pl0, 0.0), _v3(pl1, 0.0), _v3(pl1, y_plinth_v), _v3(pl0, y_plinth_v), no3, PLINTH_COL_CONTACT, PLINTH_COL_HI)
		var n_plinth_bv: Vector3 = (no3 * 0.56 + Vector3.UP * 0.83).normalized()
		b_curb.quad("xi_mang_xam", _v3(pl0, y_plinth_v), _v3(pl1, y_plinth_v), _v3(br1, y_plinth_top), _v3(br0, y_plinth_top), n_plinth_bv, PLINTH_COL_HI, PLINTH_COL_TOP)

		# 1b. Vành sỏi rửa trong 360° (r_collar_in -> r_collar_mid = 2.674 m)
		var ci0: Vector2 = pts_collar_in[i]
		var ci1: Vector2 = pts_collar_in[j]
		var cm0: Vector2 = pts_collar_mid[i]
		var cm1: Vector2 = pts_collar_mid[j]
		b_curb.quad("soi_rua_bon_tron", _v3(cm0, y_collar_top), _v3(cm1, y_collar_top), _v3(ci1, y_collar_top), _v3(ci0, y_collar_top), Vector3.UP, col_collar_top, col_collar_ao)

		# 2. Tầng 2 — Thân trụ gạch/đá phong hóa 48 đoạn mịn 4 dải chuyển sắc dọc Y
		b_curb.quad("gach_op_cam", _v3(br0, y_plinth_top), _v3(br1, y_plinth_top), _v3(br1, y_brick_base), _v3(br0, y_brick_base), no3, CENTER_BRICK_BASE_AO, CENTER_BRICK_LO)
		b_curb.quad("gach_op_cam", _v3(br0, y_brick_base), _v3(br1, y_brick_base), _v3(br1, y_brick_ao1), _v3(br0, y_brick_ao1), no3, CENTER_BRICK_LO, CENTER_BRICK_HI)
		b_curb.quad("gach_op_cam", _v3(br0, y_brick_ao1), _v3(br1, y_brick_ao1), _v3(br1, y_brick_ao2), _v3(br0, y_brick_ao2), no3, CENTER_BRICK_HI, CENTER_BRICK_UNDER_MID)
		b_curb.quad("gach_op_cam", _v3(br0, y_brick_ao2), _v3(br1, y_brick_ao2), _v3(br1, y_cap_bot), _v3(br0, y_cap_bot), no3, CENTER_BRICK_UNDER_MID, CENTER_BRICK_UNDER_AO)

		# 3. Viền đất ẩm nâu (r = 2.00..2.22 m) + lõi rêu/cỏ tối (r < 2.00 m) có pháp tuyến vòm 3D thực
		var n_ao1: Vector3 = (no3 * 0.13 + Vector3.UP).normalized()
		var n_ao2: Vector3 = (no3 * 0.05 + Vector3.UP).normalized()
		var n_dome1: Vector3 = (no3 * 0.03 + Vector3.UP).normalized()
		var n_dome0: Vector3 = (no3 * 0.015 + Vector3.UP).normalized()

		b_grass.quad("dat_vien_bon_tron", _v3(ge0, y_soil_edge), _v3(ge1, y_soil_edge), _v3(ao1, y_soil_mid), _v3(ao0, y_soil_mid), n_ao1, CENTER_SOIL_EDGE, CENTER_SOIL_MID)
		b_grass.quad("dat_vien_bon_tron", _v3(ao0, y_soil_mid), _v3(ao1, y_soil_mid), _v3(gc1, y_deck), _v3(gc0, y_deck), n_ao2, col_moss_outer, col_earth_outer)
		b_grass.quad("dat_vien_bon_tron", _v3(gc0, y_deck), _v3(gc1, y_deck), _v3(dm1, y_dome_mid), _v3(dm0, y_dome_mid), n_dome1, col_earth_outer, col_dome_mid)
		b_grass.tri(
			"dat_vien_bon_tron",
			[p_crown, _v3(dm0, y_dome_mid), _v3(dm1, y_dome_mid)],
			[Vector3.UP, n_dome0, n_dome0], Builder.NO_UV,
			[CENTER_SOIL_MID, col_dome_mid, col_dome_mid]
		)

	_build_round_planter_collar_outer(b_curb, c_loc, r_collar_mid, r_collar_bev, r_collar_out, y_collar_top, y_collar_lip, y_collar_bot, col_collar_top, col_collar_edge, col_collar_lip, col_collar_toe)
	_build_round_planter_entrances(b_curb, c_loc, r_collar_mid, y_collar_top, y_collar_lip, y_collar_bot, col_collar_top, col_collar_edge, col_collar_lip, col_collar_toe)
	_build_round_planter_faucet(b_curb)

	# 4. Vành mũ đá "bo_via_da" chia 24 đốt đá cong hướng tâm bằng dải mạch vữa rộng 2.6 cm (0% hở khe, 0% shadow acne)
	var n_stones: int = maxi(8, sides / 2)
	var d_stone: float = TAU / float(n_stones)
	var da_j: float = clampf(0.010 / maxf(r_out, 1.0), 0.002, d_stone * 0.14)
	var da_s: float = clampf(0.013 / maxf(r_out, 1.0), da_j + 0.001, d_stone * 0.20)

	var r_out_j: float = r_out - 0.0025
	var r_bvo_j: float = r_bv_out - 0.0020
	var r_bvi_j: float = r_bv_in + 0.0018
	var r_in_j: float = r_in + 0.0020
	var y_top_j: float = y_top - 0.0022
	var y_bvo_j: float = y_bv_out_bot - 0.0020
	var y_bvi_j: float = y_bv_in_bot - 0.0020
	var y_cap_in_bot: float = maxf(0.02, y_soil_edge - 0.010)
	var col_j_sof: Color = CENTER_RIM_SOFFIT_OUT.lerp(CENTER_RIM_JOINT_SIDE, 0.5)

	for s_idx in n_stones:
		var a0: float = float(s_idx) * d_stone
		var a_mid: float = a0 + d_stone * 0.5
		var a2: float = float(s_idx + 1) * d_stone

		var st_j0: Array[Vector2] = _center_cap_station(c_loc, a0 - da_j, r_soffit_in, r_out_j, r_bvo_j, r_bvi_j, r_in_j)
		var st_j1: Array[Vector2] = _center_cap_station(c_loc, a0 + da_j, r_soffit_in, r_out_j, r_bvo_j, r_bvi_j, r_in_j)
		var st_s0: Array[Vector2] = _center_cap_station(c_loc, a0 + da_s, r_soffit_in, r_out, r_bv_out, r_bv_in, r_in)
		var st_sm: Array[Vector2] = _center_cap_station(c_loc, a_mid, r_soffit_in, r_out, r_bv_out, r_bv_in, r_in)
		var st_s1: Array[Vector2] = _center_cap_station(c_loc, a2 - da_s, r_soffit_in, r_out, r_bv_out, r_bv_in, r_in)
		var st_nj0: Array[Vector2] = _center_cap_station(c_loc, a2 - da_j, r_soffit_in, r_out_j, r_bvo_j, r_bvi_j, r_in_j)

		# (a) Đáy mạch vữa phẳng hướng tâm rộng ~2.0 cm + 2 mép vát 0.3 cm = tổng 2.6 cm
		_emit_center_cap_slice(
			b_curb, st_j0, st_j1, y_cap_bot,
			y_bvo_j, y_bvo_j, y_top_j, y_top_j, y_bvi_j, y_bvi_j, y_cap_in_bot,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_IN_LO, CENTER_RIM_IN_LO,
			col_j_sof, col_j_sof
		)
		# (b) Mép vát chuyển từ mạch vữa lên đốt đá
		_emit_center_cap_slice(
			b_curb, st_j1, st_s0, y_cap_bot,
			y_bvo_j, y_bv_out_bot, y_top_j, y_top, y_bvi_j, y_bv_in_bot, y_cap_in_bot,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_SIDE_LO,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_SIDE_HI,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_TOP,
			CENTER_RIM_JOINT_TOP, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_JOINT_SIDE, CENTER_RIM_IN_HI,
			CENTER_RIM_IN_LO, CENTER_RIM_IN_LO,
			col_j_sof, CENTER_RIM_SOFFIT_OUT
		)
		# (c) Nửa đầu đốt đá cong
		_emit_center_cap_slice(
			b_curb, st_s0, st_sm, y_cap_bot,
			y_bv_out_bot, y_bv_out_bot, y_top, y_top, y_bv_in_bot, y_bv_in_bot, y_cap_in_bot,
			CENTER_RIM_SIDE_LO, CENTER_RIM_SIDE_LO,
			CENTER_RIM_SIDE_HI, CENTER_RIM_SIDE_HI,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_TOP, CENTER_RIM_TOP,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_IN_HI, CENTER_RIM_IN_HI,
			CENTER_RIM_IN_LO, CENTER_RIM_IN_LO,
			CENTER_RIM_SOFFIT_OUT, CENTER_RIM_SOFFIT_OUT
		)
		# (d) Nửa sau đốt đá cong
		_emit_center_cap_slice(
			b_curb, st_sm, st_s1, y_cap_bot,
			y_bv_out_bot, y_bv_out_bot, y_top, y_top, y_bv_in_bot, y_bv_in_bot, y_cap_in_bot,
			CENTER_RIM_SIDE_LO, CENTER_RIM_SIDE_LO,
			CENTER_RIM_SIDE_HI, CENTER_RIM_SIDE_HI,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_TOP, CENTER_RIM_TOP,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_BEVEL_HI,
			CENTER_RIM_IN_HI, CENTER_RIM_IN_HI,
			CENTER_RIM_IN_LO, CENTER_RIM_IN_LO,
			CENTER_RIM_SOFFIT_OUT, CENTER_RIM_SOFFIT_OUT
		)
		# (e) Mép vát hạ từ đốt đá xuống mạch vữa kế tiếp
		_emit_center_cap_slice(
			b_curb, st_s1, st_nj0, y_cap_bot,
			y_bv_out_bot, y_bvo_j, y_top, y_top_j, y_bv_in_bot, y_bvi_j, y_cap_in_bot,
			CENTER_RIM_SIDE_LO, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_SIDE_HI, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_TOP, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_BEVEL_HI, CENTER_RIM_JOINT_TOP,
			CENTER_RIM_IN_HI, CENTER_RIM_JOINT_SIDE,
			CENTER_RIM_IN_LO, CENTER_RIM_IN_LO,
			CENTER_RIM_SOFFIT_OUT, col_j_sof
		)

	# Mặt đáy kín tại y = 0.0 khớp chân đế vữa xám
	_emit_flat_poly(b_curb, "xi_mang_xam", pts_plinth, 0.0, Vector3.DOWN, CURB_COL_BOT)


## Vành sỏi rửa ngoài (r 2.674 -> 2.98 m) cho 2 cung Đông (dx >= +0.74) & Tây (dx <= -0.74),
## khớp edge-to-edge dọc 2 đường |dx| = 0.74 với 2 lối vào Bắc/Nam (0% hở, 0% chồng).
func _build_round_planter_collar_outer(b_curb: Builder, c_loc: Vector2, r_mid: float, r_bev: float, r_out: float, y_top: float, y_lip: float, y_bot: float, c_top: Color, c_edge: Color, c_lip: Color, c_toe: Color) -> void:
	var dx_cut: float = 0.74
	var seg: int = 16
	var a_mid_cut: float = atan2(sqrt(maxf(0.0, r_mid * r_mid - dx_cut * dx_cut)), dx_cut)
	var a_bev_cut: float = atan2(sqrt(maxf(0.0, r_bev * r_bev - dx_cut * dx_cut)), dx_cut)
	var a_out_cut: float = atan2(sqrt(maxf(0.0, r_out * r_out - dx_cut * dx_cut)), dx_cut)

	# s == 0: cung Đông [-a_cut .. +a_cut]; s == 1: cung Tây [PI - a_cut .. PI + a_cut]
	for s: int in 2:
		var a_mid0: float = -a_mid_cut if s == 0 else (PI - a_mid_cut)
		var a_mid1: float = a_mid_cut if s == 0 else (PI + a_mid_cut)
		var a_bev0: float = -a_bev_cut if s == 0 else (PI - a_bev_cut)
		var a_bev1: float = a_bev_cut if s == 0 else (PI + a_bev_cut)
		var a_out0: float = -a_out_cut if s == 0 else (PI - a_out_cut)
		var a_out1: float = a_out_cut if s == 0 else (PI + a_out_cut)
		for k in seg:
			var t0: float = float(k) / float(seg)
			var t1: float = float(k + 1) / float(seg)
			var am0: float = lerpf(a_mid0, a_mid1, t0)
			var am1: float = lerpf(a_mid0, a_mid1, t1)
			var ab0: float = lerpf(a_bev0, a_bev1, t0)
			var ab1: float = lerpf(a_bev0, a_bev1, t1)
			var ao0: float = lerpf(a_out0, a_out1, t0)
			var ao1: float = lerpf(a_out0, a_out1, t1)
			var m0: Vector2 = c_loc + Vector2(cos(am0), sin(am0)) * r_mid
			var m1: Vector2 = c_loc + Vector2(cos(am1), sin(am1)) * r_mid
			var b0: Vector2 = c_loc + Vector2(cos(ab0), sin(ab0)) * r_bev
			var b1: Vector2 = c_loc + Vector2(cos(ab1), sin(ab1)) * r_bev
			var o0: Vector2 = c_loc + Vector2(cos(ao0), sin(ao0)) * r_out
			var o1: Vector2 = c_loc + Vector2(cos(ao1), sin(ao1)) * r_out
			var dir_rad: Vector2 = ((o0 + o1) * 0.5 - c_loc).normalized()
			var no3 := Vector3(dir_rad.x, 0.0, dir_rad.y)
			var n_bv_seg: Vector3 = (no3 * 0.35 + Vector3.UP * 0.94).normalized()
			b_curb.quad("soi_rua_bon_tron", _v3(b0, y_top), _v3(b1, y_top), _v3(m1, y_top), _v3(m0, y_top), Vector3.UP, c_edge, c_top)
			b_curb.quad("soi_rua_bon_tron", _v3(o0, y_lip), _v3(o1, y_lip), _v3(b1, y_top), _v3(b0, y_top), n_bv_seg, c_lip, c_edge)
			b_curb.quad("soi_rua_bon_tron", _v3(o0, y_bot), _v3(o1, y_bot), _v3(o1, y_lip), _v3(o0, y_lip), no3, c_toe, c_lip)
			b_curb.quad("soi_rua_bon_tron", _v3(m0, y_bot), _v3(m1, y_bot), _v3(o1, y_bot), _v3(o0, y_bot), Vector3.DOWN, c_toe, c_toe)


## 2 lối vào sỏi rửa phẳng Bắc/Nam (soi_rua_bon_tron, World X in [32.71..34.19], Nam Z in [20.05..21.21], Bắc Z in [13.89..15.05]) — 0% Z-fighting.
func _build_round_planter_entrances(b_curb: Builder, c_loc: Vector2, r_mid: float, y_top: float, y_lip: float, y_bot: float, c_top: Color, c_edge: Color, c_lip: Color, c_toe: Color) -> void:
	var dx_cut: float = 0.74
	var n_strips: int = 16
	var y_groove: float = y_top - 0.005
	var z_joint: float = 20.30 - ROUNDABOUT_W.y # 2.75 m từ tâm đảo tròn (Nam +2.75 -> 20.30, Bắc -2.75 -> 14.80)
	var z_edge: float = 21.20 - ROUNDABOUT_W.y  # 3.65 m (Nam +3.65 -> 21.20, Bắc -3.65 -> 13.90)
	var z_toe: float = 21.21 - ROUNDABOUT_W.y   # 3.66 m (mép vát 6 mm -> 10 mm tới 21.21 / 13.89)

	for side: int in 2:
		var zs: float = 1.0 if side == 0 else -1.0
		var n_lip: Vector3 = Vector3(0.0, 0.94, zs * 0.34).normalized()
		var n_out: Vector3 = Vector3(0.0, 0.0, zs)

		for k in n_strips:
			var dx0: float = lerpf(-dx_cut, dx_cut, float(k) / float(n_strips))
			var dx1: float = lerpf(-dx_cut, dx_cut, float(k + 1) / float(n_strips))
			var za0: float = sqrt(maxf(0.0, r_mid * r_mid - dx0 * dx0))
			var za1: float = sqrt(maxf(0.0, r_mid * r_mid - dx1 * dx1))
			var a0: Vector2 = c_loc + Vector2(dx0, zs * za0)
			var a1: Vector2 = c_loc + Vector2(dx1, zs * za1)
			var j0: Vector2 = c_loc + Vector2(dx0, zs * z_joint)
			var j1: Vector2 = c_loc + Vector2(dx1, zs * z_joint)
			var gm0: Vector2 = c_loc + Vector2(dx0, zs * (z_joint + 0.003))
			var gm1: Vector2 = c_loc + Vector2(dx1, zs * (z_joint + 0.003))
			var gm2: Vector2 = c_loc + Vector2(dx0, zs * (z_joint + 0.009))
			var gm3: Vector2 = c_loc + Vector2(dx1, zs * (z_joint + 0.009))
			var g0: Vector2 = c_loc + Vector2(dx0, zs * (z_joint + 0.012))
			var g1: Vector2 = c_loc + Vector2(dx1, zs * (z_joint + 0.012))
			var e0: Vector2 = c_loc + Vector2(dx0, zs * z_edge)
			var e1: Vector2 = c_loc + Vector2(dx1, zs * z_edge)
			var t0: Vector2 = c_loc + Vector2(dx0, zs * z_toe)
			var t1: Vector2 = c_loc + Vector2(dx1, zs * z_toe)

			b_curb.quad("soi_rua_bon_tron", _v3(a0, y_top), _v3(a1, y_top), _v3(j1, y_top), _v3(j0, y_top), Vector3.UP, c_top, c_edge)
			b_curb.quad("soi_rua_bon_tron", _v3(j0, y_top), _v3(j1, y_top), _v3(gm1, y_groove), _v3(gm0, y_groove), Vector3.UP, c_edge, c_lip)
			b_curb.quad("soi_rua_bon_tron", _v3(gm0, y_groove), _v3(gm1, y_groove), _v3(gm3, y_groove), _v3(gm2, y_groove), Vector3.UP, c_lip, c_lip)
			b_curb.quad("soi_rua_bon_tron", _v3(gm2, y_groove), _v3(gm3, y_groove), _v3(g1, y_top), _v3(g0, y_top), Vector3.UP, c_lip, c_edge)
			b_curb.quad("soi_rua_bon_tron", _v3(g0, y_top), _v3(g1, y_top), _v3(e1, y_top), _v3(e0, y_top), Vector3.UP, c_edge, c_top)
			b_curb.quad("soi_rua_bon_tron", _v3(e0, y_top), _v3(e1, y_top), _v3(t1, y_lip), _v3(t0, y_lip), n_lip, c_top, c_lip)
			b_curb.quad("soi_rua_bon_tron", _v3(t0, y_lip), _v3(t1, y_lip), _v3(t1, y_bot), _v3(t0, y_bot), n_out, c_lip, c_toe)
			b_curb.quad("soi_rua_bon_tron", _v3(a0, y_bot), _v3(a1, y_bot), _v3(t1, y_bot), _v3(t0, y_bot), Vector3.DOWN, c_toe, c_toe)


## Vòi nước tưới cây sắt kẽm cao 0.36 m tay khóa xanh dương — World (32.15, 0.25, 18.60) -> Local (0.0, 12.60).
func _build_round_planter_faucet(b_curb: Builder) -> void:
	var p: Vector2 = _w2l(32.15, 18.60)
	var y_ground: float = 0.25
	var y_embed: float = 0.22
	var y_pipe_top: float = y_ground + 0.36
	var dir_sp: Vector2 = (ROUNDABOUT_W - Vector2(32.15, 18.60)).normalized()
	var dir3 := Vector3(dir_sp.x, 0.0, dir_sp.y)

	# 1. Đế bê tông xám neo chân ống (y = 0.22..0.265)
	b_curb.prism("xi_mang_xam", Transform3D(Basis.IDENTITY, _v3(p, y_embed)), 10, 0.032, 0.026, 0.045, PLINTH_COL_HI, PLINTH_COL_TOP, true)

	# 2. Ống đứng sắt kẽm (y = 0.22..0.61 -> nhô đúng 0.36 m trên mặt đất 0.25)
	b_curb.prism("ong_kem_voi_nuoc", Transform3D(Basis.IDENTITY, _v3(p, y_embed)), 10, 0.016, 0.016, y_pipe_top - y_embed, Color(0.42, 0.46, 0.50), Color(0.70, 0.75, 0.80), true)

	# 3. Thân van / cổ khóa (y = 0.55..0.59, r = 0.022)
	b_curb.prism("ong_kem_voi_nuoc", Transform3D(Basis.IDENTITY, _v3(p, 0.55)), 10, 0.022, 0.022, 0.040, Color(0.48, 0.52, 0.56), Color(0.76, 0.80, 0.84), true)

	# 4. Vòi ngang hướng vào tâm bồn (trục Y của prism xoay dọc theo dir3)
	var y_spout: float = 0.56
	var bx := Vector3.UP
	var by := dir3
	var bz := bx.cross(by).normalized()
	var basis_sp := Basis(bx, by, bz)
	b_curb.prism("ong_kem_voi_nuoc", Transform3D(basis_sp, _v3(p, y_spout)), 10, 0.013, 0.013, 0.090, Color(0.46, 0.50, 0.54), Color(0.74, 0.78, 0.82), true)

	# 5. Đầu vòi ngắn chúc xuống (0.032 m)
	var p_tip: Vector2 = p + dir_sp * 0.085
	b_curb.prism("ong_kem_voi_nuoc", Transform3D(Basis.IDENTITY, _v3(p_tip, y_spout - 0.032)), 10, 0.012, 0.012, 0.032, Color(0.42, 0.46, 0.50), Color(0.70, 0.75, 0.80), true)

	# 6. Tay khóa xanh dương trên đỉnh van (y = 0.605, bottom = true)
	var basis_lev := Basis(Vector3.UP, -atan2(dir_sp.y, dir_sp.x))
	b_curb.box("tay_khoa_xanh_duong", Transform3D(basis_lev, _v3(p, 0.605)), Vector3(0.078, 0.012, 0.018), Color(0.12, 0.30, 0.62), Color(0.23, 0.53, 0.94), true)


static func clear_caches() -> void:
	pass


# Only used inside the small G17 footprint. Query the two generated planter
# surfaces, not a box: the rounded corner reveals pavement outside its edge.
var _g6_contacts: Array[TriangleMesh] = []

func sample_g6_corner_y(world_xz: Vector2) -> float:
	if not is_instance_valid(_gen):
		return NAN
	if _g6_contacts.is_empty():
		var trees: Array[TriangleMesh] = []
		for name_in_gen: String in ["BoViaDa", "MatCoBonCay"]:
			var mi := _gen.get_node_or_null(NodePath(name_in_gen)) as MeshInstance3D
			if mi == null or mi.mesh == null:
				return NAN
			var tree := mi.mesh.generate_triangle_mesh()
			if tree == null:
				return NAN
			trees.append(tree)
		_g6_contacts = trees
	var start := Vector3(world_xz.x, _gen.global_position.y + 2.0, world_xz.y)
	var a := _gen.to_local(start)
	var b := _gen.to_local(start + Vector3.DOWN * 4.0)
	var floor_y := _gen.global_position.y + road_surface_y
	for tree in _g6_contacts:
		var hit := tree.intersect_segment(a, b)
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			floor_y = maxf(floor_y, _gen.to_global(at).y)
	return floor_y

func _build(root: Node3D) -> void:
	_g6_contacts.clear()
	var b_curb := Builder.new()

	# Mũ đá & thành bồn tròn trung tâm: xám hồng mốc & vữa/gạch hồng nâu đất cũ, pattern = 11 tắt sọc lưới X/Z
	var cap_mat: Material = Palette._smat(
		11,
		["#524b48", "#6d6460", "#8b817c", "#aba19b"],
		{"rough": 0.84, "spec": 0.16, "bump": 0.18}
	)
	b_curb.mats["bo_via_da"] = cap_mat
	b_curb.mats["gach_op_cam"] = Palette._smat(
		11,
		["#3d2b25", "#594037", "#76564b", "#916d60"],
		{"rough": 0.88, "spec": 0.14, "bump": 0.22}
	)
	b_curb.mats["xi_mang_xam"] = Palette._smat(
		11,
		["#54524f", "#706d68", "#8f8b84", "#ada89f"],
		{"rough": 0.90, "spec": 0.14, "bump": 0.24}
	)
	b_curb.mats["soi_rua_bon_tron"] = Palette._cmat(
		["#5a534c", "#7b736a", "#a39b90", "#dad4c8"],
		{"joint_step": 0.0, "agg_strength": 0.32, "rough": 0.90, "spec": 0.12, "bump": 0.30}
	)

	# Bó vỉa bê tông đúc sẵn G1..G9: xám xi măng mốc địa y
	var curb_mat: Material = Palette._smat(
		11,
		["#3a3c3b", "#4f5250", "#686b68", "#838681"],
		{"rough": 0.91, "spec": 0.14, "bump": 0.18}
	)
	b_curb.mats["bo_via_bon_cay"] = curb_mat
	b_curb.mats["ong_kem_voi_nuoc"] = Palette._smat(
		11,
		["#5d646b", "#788088", "#949ca4", "#b2bac2"],
		{"rough": 0.42, "spec": 0.62, "bump": 0.06}
	)
	b_curb.mats["tay_khoa_xanh_duong"] = Palette._smat(
		11,
		["#103978", "#1852a8", "#236cd4", "#3b88f0"],
		{"rough": 0.48, "spec": 0.45, "bump": 0.04}
	)

	var b_grass := Builder.new()
	b_grass.mats["dat_vien_bon_tron"] = Palette._smat(
		0,
		["#171913", "#24251b", "#303124", "#3d392b"],
		{"rough": 0.95, "spec": 0.08, "bump": 0.34}
	)
	b_grass.mats["co_bon_cay"] = Palette._smat(
		0,
		["#1f331c", "#294122", "#324e28", "#3c5c2e"],
		{"rough": 0.94, "spec": 0.10, "bump": 0.30}
	)
	var island_grass_mat: Material = Palette._smat(
		0,
		["#263d23", "#38542e", "#4b6b3a", "#5e8047"],
		{"rough": 0.93, "spec": 0.12, "bump": 0.25}
	)
	b_grass.mats["co_dao_co"] = island_grass_mat

	# 1. G1: Dải chữ nhật dọc cạnh Tây tòa chữ U — bo 4 góc vừa phải R = 0.45 u
	_build_rect_planter(b_curb, b_grass, 2.6, 6.2, -23.5, 3.3, 0.45)

	# 2. G2: Bồn chữ nhật trước đầu hồi Tây tòa chữ U — bo 4 góc R = 0.85 u
	_build_rect_planter(b_curb, b_grass, 2.6, 16.3, 5.7, 10.0, 0.85)

	# 3. G3: Bồn chữ nhật trước đầu hồi Đông tòa chữ U — bo 4 góc R = 0.85 u
	_build_rect_planter(b_curb, b_grass, 49.7, 63.0, 5.7, 10.0, 0.85)

	# G4: right trapezoid, registered as a mirrored pair.
	_build_filleted_planter(b_curb, b_grass, side_bed_corners(false), side_bed_radii(false))

	# 5. G5: Cánh cỏ trung tâm bên trái [24.0 .. 32.72] × [13.9 .. 21.2] ôm sát bồn tròn theo cung R_arc = 2.95 u
	_build_arc_planter(b_curb, b_grass, 24.0, 32.72, 13.9, 21.2, true, 0.50)

	# 6. G6: Cánh cỏ trung tâm bên phải [34.18 .. 42.2] × [13.9 .. 21.2] ôm sát bồn tròn theo cung R_arc = 2.95 u
	_build_arc_planter(b_curb, b_grass, 34.18, 42.2, 13.9, 21.2, false, 0.50)

	# G7: right trapezoid, registered as a mirrored pair.
	_build_filleted_planter(b_curb, b_grass, side_bed_corners(true), side_bed_radii(true))

	# 8. G8: Dải bồn cỏ sát rào Nam bên trái Nhà bảo vệ [1.3 .. 20.15] × [30.4 .. 35.55], bo 4 góc R = 0.40 u
	_build_rect_planter(b_curb, b_grass, 1.3, 20.15, 30.4, 35.55, 0.40)

	# 9. G9: Dải bồn cỏ sát rào Nam phía Đông Cổng chính [38.45 .. 62.50] × [30.4 .. 35.55], bo 4 góc R = 0.40 u
	_build_rect_planter(b_curb, b_grass, 38.45, 62.50, 30.4, 35.55, 0.40)

	# 10. Bồn hoa tròn lớn xây cao tại tâm thế giới (33.45, +17.55), R_center = 2.40 u, cao 0.32 u, 48 cạnh mịn
	_build_center_round_planter(b_curb, b_grass)

	root.add_child(b_curb.commit("BoViaDa", true))
	root.add_child(b_grass.commit("MatCoBonCay", false))
	_build_g14_field_planting(root)
