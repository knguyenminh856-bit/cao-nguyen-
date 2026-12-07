@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cột Đèn Trang Trí Sân Trường Thân Gang Đen Cao + Chùm 5 Quả Cầu Trắng (Tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5324.jpg, IMG_5392.jpg, a443cd2602_s068_t103s_f03664.jpg, IMG_5255.jpg.
## Kích thước chuẩn: ~0.92 x 0.92 x 3.65 m (1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy bệ tiếp đất (min_y = 0.0), 4 tay đèn chia đối xứng 4 trục +Z/-Z/+X/-X.

const BASE_HEIGHT := 3.65

const AO_GROUND := Color(0.68, 0.70, 0.76)
const AO_LOW := Color(0.76, 0.78, 0.84)
const AO_MID := Color(0.84, 0.86, 0.90)
const AO_HI := Color(0.92, 0.93, 0.95)
const AO_UNDER := Color(0.58, 0.62, 0.70)

const GLOBE_AO_BOT := Color(0.72, 0.75, 0.84)
const GLOBE_AO_MID := Color(0.86, 0.87, 0.91)
const GLOBE_AO_TOP := Color(0.80, 0.80, 0.80)

@export_range(2.60, 4.80, 0.05) var post_height: float = 3.65:
	set(v):
		post_height = clampf(v, 2.60, 4.80)
		_queue()

@export_range(0.24, 0.44, 0.005) var arm_reach: float = 0.325:
	set(v):
		arm_reach = clampf(v, 0.24, 0.44)
		_queue()

@export_range(0.20, 0.34, 0.01) var globe_diameter: float = 0.27:
	set(v):
		globe_diameter = clampf(v, 0.20, 0.34)
		_queue()

@export var show_concrete_plinth: bool = true:
	set(v):
		show_concrete_plinth = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_w: float = 0.19 if show_concrete_plinth else 0.165
	var r := Rect2(-half_w, -half_w, half_w * 2.0, half_w * 2.0)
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
	# Clean painted dark charcoal-teal cast iron (pattern 11 eliminates horizontal banding on narrow shafts)
	# Warm weathered concrete plinth & frosted alabaster-white PMMA globes (preserves 3D spherical volume in direct sun)
	var mats: Dictionary = {
		"iron_body": Kit._smat(11, ["#090e12", "#121c22", "#1d2c34", "#2d434e"], {"texel": 32.0, "rough": 0.50, "spec": 0.36, "bump": 0.04}),
		"iron_trim": Kit._smat(11, ["#10191f", "#1b2b34", "#2a404c", "#405e6d"], {"texel": 32.0, "rough": 0.42, "spec": 0.44, "bump": 0.03}),
		"iron_dark": Kit._smat(11, ["#070b0e", "#0e171c", "#16232a", "#21333d"], {"texel": 32.0, "rough": 0.62, "spec": 0.22, "bump": 0.03}),
		"globe_white": Kit._smat(11, ["#707684", "#949aa7", "#a2a8b1", "#aeb4bd"], {"texel": 32.0, "rough": 0.68, "spec": 0.14, "bump": 0.02}),
		"concrete_base": Kit._smat(14, ["#464548", "#656362", "#86827c", "#a8a298"], {"texel": 32.0, "course": 0.0, "rough": 0.90, "spec": 0.06, "bump": 0.16}),
	}
	return mats


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	var top_globe_r: float = clampf(globe_diameter * 0.5 * 1.037, 0.10, 0.18)
	var side_globe_r: float = clampf(globe_diameter * 0.5, 0.095, 0.175)

	var plinth_h: float = 0.10 if show_concrete_plinth else 0.0
	var base_top_y: float = plinth_h + 0.84
	var top_globe_cy: float = post_height - top_globe_r
	var crown_base_y: float = maxf(base_top_y + 0.55, top_globe_cy - 0.82)

	if show_concrete_plinth:
		_build_concrete_plinth(b, plinth_h)

	_build_cast_iron_base(b, plinth_h, base_top_y)
	_build_fluted_shaft(b, base_top_y, crown_base_y)
	_build_capital_and_hub(b, crown_base_y)
	_build_top_stem_and_globe(b, crown_base_y, top_globe_cy, top_globe_r)
	_build_four_scroll_arms_and_globes(b, crown_base_y, top_globe_cy, side_globe_r)

	var mi: MeshInstance3D = b.commit("CotDenChum4CauMesh", true)
	root.add_child(mi)


# =============================================================================
# Geometry Helpers (Watertight Lathes, Smooth Bezier Scroll Tubes & Spheres)
# =============================================================================

func _circle_ring(r: float, y: float, sides: int, flute_count: int = 0, flute_amp: float = 0.0, center_xz: Vector2 = Vector2.ZERO) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	pts.resize(sides)
	for i: int in range(sides):
		var ang: float = TAU * float(i) / float(sides)
		var rad: float = r
		if flute_count > 0 and absf(flute_amp) > 1e-6:
			rad += flute_amp * cos(float(flute_count) * ang)
		pts[i] = Vector3(center_xz.x + cos(ang) * rad, y, center_xz.y + sin(ang) * rad)
	return pts


func _cap_ring(b: Builder, key: String, ring: Array[Vector3], center_pt: Vector3, normal_dir: Vector3, edge_col: Color, center_col: Color) -> void:
	var n: int = ring.size()
	var n_norm: Vector3 = normal_dir.normalized()
	for i: int in range(n):
		var j: int = (i + 1) % n
		if ring[i].distance_squared_to(ring[j]) < 1e-10:
			continue
		b.tri(key, [ring[i], ring[j], center_pt], [n_norm, n_norm, n_norm], Builder.NO_UV, [edge_col, edge_col, center_col])


func _lathe_profile(
	b: Builder,
	key: String,
	profile: Array,
	sides: int = 24,
	flute_count: int = 0,
	cap_bottom: bool = true,
	cap_top: bool = true,
	center_xz: Vector2 = Vector2.ZERO
) -> void:
	var count: int = profile.size()
	if count < 2:
		return
	var rings: Array = []
	rings.resize(count)
	for m: int in range(count):
		var entry: Dictionary = profile[m]
		var r: float = float(entry["r"])
		var y: float = float(entry["y"])
		var f_amp: float = float(entry.get("flute", 0.0))
		rings[m] = _circle_ring(r, y, sides, flute_count, f_amp, center_xz)

	var first_entry: Dictionary = profile[0]
	var last_entry: Dictionary = profile[count - 1]
	if cap_bottom and float(first_entry["r"]) > 1e-4:
		var bc: Color = first_entry.get("col", AO_UNDER)
		_cap_ring(b, key, rings[0], Vector3(center_xz.x, float(first_entry["y"]), center_xz.y), Vector3.DOWN, bc, bc)

	for m: int in range(count - 1):
		var e0: Dictionary = profile[m]
		var e1: Dictionary = profile[m + 1]
		var r0: float = float(e0["r"])
		var y0: float = float(e0["y"])
		var r1: float = float(e1["r"])
		var y1: float = float(e1["y"])
		var dr: float = r1 - r0
		var dy: float = y1 - y0
		if absf(dr) < 1e-6 and absf(dy) < 1e-6:
			continue
		var seg_key: String = String(e0.get("mat", key))
		var c0: Color = e0.get("col", AO_MID)
		var c1: Color = e1.get("col", AO_MID)
		if dy <= 0.002 and dr > 0.002:
			c0 = AO_UNDER
			c1 = AO_UNDER.lerp(AO_LOW, 0.35)
		var ring_a: Array[Vector3] = rings[m]
		var ring_b: Array[Vector3] = rings[m + 1]
		for i: int in range(sides):
			var j: int = (i + 1) % sides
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
			var mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
			var rad_dir := Vector3(mid.x - center_xz.x, 0.0, mid.z - center_xz.y)
			if rad_dir.length_squared() > 1e-10:
				rad_dir = rad_dir.normalized()
			var out_ref: Vector3 = rad_dir * dy + Vector3.UP * (-dr)
			if out_ref.length_squared() > 1e-10 and fn.dot(out_ref) < 0.0:
				fn = -fn
			b.quad(seg_key, a0, a1, b1, b0, fn, c0, c1)

	if cap_top and float(last_entry["r"]) > 1e-4:
		var tc: Color = last_entry.get("col", AO_HI)
		_cap_ring(b, key, rings[count - 1], Vector3(center_xz.x, float(last_entry["y"]), center_xz.y), Vector3.UP, tc, tc)


## Appends a smooth rounded torus bulge ring to a lathe profile array
func _append_torus_ring(profile: Array, y_center: float, half_h: float, r_base: float, r_peak: float, mat_key: String, col_lo: Color, col_hi: Color) -> void:
	profile.append({"y": y_center - half_h, "r": r_base, "col": AO_UNDER, "mat": mat_key})
	profile.append({"y": y_center - half_h * 0.55, "r": lerpf(r_base, r_peak, 0.78), "col": col_lo, "mat": mat_key})
	profile.append({"y": y_center, "r": r_peak, "col": col_hi, "mat": mat_key})
	profile.append({"y": y_center + half_h * 0.55, "r": lerpf(r_base, r_peak, 0.78), "col": col_hi, "mat": mat_key})
	profile.append({"y": y_center + half_h, "r": r_base, "col": col_lo, "mat": mat_key})


## Smooth Catmull-Rom subdivision of a 2D control polyline so every cast-iron scroll curve is buttery smooth
func _sample_catmull_rom(ctrl: Array[Vector2], subdivs_per_seg: int = 5) -> Array[Vector2]:
	var n: int = ctrl.size()
	if n < 2:
		return ctrl
	var out: Array[Vector2] = []
	for i: int in range(n - 1):
		var p0: Vector2 = ctrl[maxi(0, i - 1)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(n - 1, i + 2)]
		var steps: int = subdivs_per_seg
		for s: int in range(steps):
			var t: float = float(s) / float(steps)
			var t2: float = t * t
			var t3: float = t2 * t
			var pt: Vector2 = 0.5 * (
				(2.0 * p1)
				+ (-p0 + p2) * t
				+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
			)
			out.append(pt)
	out.append(ctrl[n - 1])
	return out


func _eval_cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u * u) * p0 + (3.0 * u * u * t) * p1 + (3.0 * u * t * t) * p2 + (t * t * t) * p3


## Sweeps a closed N-sided solid bar along a 2D curve in the radial-vertical plane (r, y) at azimuth `ang`.
func _sweep_radial_tube(
	b: Builder,
	key: String,
	pts_2d: Array[Vector2],
	w_start: float,
	w_end: float,
	h_start: float,
	h_end: float,
	ang: float,
	cross_sides: int = 8,
	lo_col: Color = AO_LOW,
	hi_col: Color = AO_HI
) -> void:
	var n_pts: int = pts_2d.size()
	if n_pts < 2:
		return
	var dir := Vector3(cos(ang), 0.0, sin(ang))
	var side := Vector3(-sin(ang), 0.0, cos(ang))

	var centers: Array[Vector3] = []
	var rings: Array = []
	var tangents: Array[Vector3] = []
	centers.resize(n_pts)
	rings.resize(n_pts)
	tangents.resize(n_pts)

	for i: int in range(n_pts):
		var t_frac: float = float(i) / float(n_pts - 1)
		var p: Vector2 = pts_2d[i]
		var t2d: Vector2
		if i == 0:
			t2d = pts_2d[1] - pts_2d[0]
		elif i == n_pts - 1:
			t2d = pts_2d[n_pts - 1] - pts_2d[n_pts - 2]
		else:
			var t_prev: Vector2 = (pts_2d[i] - pts_2d[i - 1]).normalized()
			var t_next: Vector2 = (pts_2d[i + 1] - pts_2d[i]).normalized()
			t2d = t_prev + t_next
			if t2d.length_squared() < 1e-6:
				t2d = t_next
		t2d = t2d.normalized()
		var n2d := Vector2(-t2d.y, t2d.x)

		var c3: Vector3 = dir * p.x + Vector3.UP * p.y
		centers[i] = c3
		tangents[i] = (dir * t2d.x + Vector3.UP * t2d.y).normalized()

		var hw: float = lerpf(w_start, w_end, t_frac) * 0.5
		var hh: float = lerpf(h_start, h_end, t_frac) * 0.5
		var u_vec: Vector3 = side * hw
		var v_vec: Vector3 = (dir * n2d.x + Vector3.UP * n2d.y) * hh

		var ring: Array[Vector3] = []
		ring.resize(cross_sides)
		for k: int in range(cross_sides):
			var ka: float = TAU * (float(k) + 0.5) / float(cross_sides)
			ring[k] = c3 + u_vec * cos(ka) + v_vec * sin(ka)
		rings[i] = ring

	_cap_ring(b, key, rings[0], centers[0], -tangents[0], lo_col, lo_col)
	_cap_ring(b, key, rings[n_pts - 1], centers[n_pts - 1], tangents[n_pts - 1], hi_col, hi_col)

	for i: int in range(n_pts - 1):
		var ra: Array[Vector3] = rings[i]
		var rb: Array[Vector3] = rings[i + 1]
		var seg_mid: Vector3 = (centers[i] + centers[i + 1]) * 0.5
		var t0: float = float(i) / float(n_pts - 1)
		var t1: float = float(i + 1) / float(n_pts - 1)
		var base_c0: Color = lo_col.lerp(hi_col, t0)
		var base_c1: Color = lo_col.lerp(hi_col, t1)

		for k: int in range(cross_sides):
			var k1: int = (k + 1) % cross_sides
			var a0: Vector3 = ra[k]
			var a1: Vector3 = ra[k1]
			var b0: Vector3 = rb[k]
			var b1: Vector3 = rb[k1]
			var fn: Vector3 = (a1 - a0).cross(b0 - a0)
			if fn.length_squared() < 1e-12:
				continue
			fn = fn.normalized()
			var face_mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
			if fn.dot(face_mid - seg_mid) < 0.0:
				fn = -fn
			var shade_mul: float = clampf(0.84 + fn.y * 0.14, 0.72, 0.98)
			var q0 := Color(base_c0.r * shade_mul, base_c0.g * shade_mul, base_c0.b * shade_mul)
			var q1 := Color(base_c1.r * shade_mul, base_c1.g * shade_mul, base_c1.b * shade_mul)
			b.quad(key, a0, a1, b1, b0, fn, q0, q1)


func _build_smooth_globe(b: Builder, key: String, center: Vector3, radius: float, lon_segs: int = 20, lat_segs: int = 12) -> void:
	for lat: int in range(lat_segs):
		var v0: float = float(lat) / float(lat_segs)
		var v1: float = float(lat + 1) / float(lat_segs)
		var phi0: float = -PI * 0.5 + PI * v0
		var phi1: float = -PI * 0.5 + PI * v1
		var y0: float = sin(phi0)
		var r0: float = cos(phi0)
		var y1: float = sin(phi1)
		var r1: float = cos(phi1)

		var c0: Color = GLOBE_AO_BOT.lerp(GLOBE_AO_MID, clampf(v0 * 2.0, 0.0, 1.0)) if v0 < 0.5 else GLOBE_AO_MID.lerp(GLOBE_AO_TOP, clampf((v0 - 0.5) * 2.0, 0.0, 1.0))
		var c1: Color = GLOBE_AO_BOT.lerp(GLOBE_AO_MID, clampf(v1 * 2.0, 0.0, 1.0)) if v1 < 0.5 else GLOBE_AO_MID.lerp(GLOBE_AO_TOP, clampf((v1 - 0.5) * 2.0, 0.0, 1.0))

		for lon: int in range(lon_segs):
			var th0: float = TAU * float(lon) / float(lon_segs)
			var th1: float = TAU * float(lon + 1) / float(lon_segs)

			var n00 := Vector3(cos(th0) * r0, y0, sin(th0) * r0).normalized()
			var n10 := Vector3(cos(th1) * r0, y0, sin(th1) * r0).normalized()
			var n11 := Vector3(cos(th1) * r1, y1, sin(th1) * r1).normalized()
			var n01 := Vector3(cos(th0) * r1, y1, sin(th0) * r1).normalized()

			var p00: Vector3 = center + n00 * radius
			var p10: Vector3 = center + n10 * radius
			var p11: Vector3 = center + n11 * radius
			var p01: Vector3 = center + n01 * radius

			if lat == 0:
				b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])
			elif lat == lat_segs - 1:
				b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
			else:
				b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [c0, c0, c1])
				b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [c0, c1, c1])


# =============================================================================
# Part Builders (Matched to a443cd2602_s068, IMG_5324 & IMG_5392)
# =============================================================================

func _build_concrete_plinth(b: Builder, plinth_h: float) -> void:
	# Warm weathered square concrete footing sitting flush at y = 0.0 (bottom = true)
	var h_main: float = plinth_h * 0.78
	var hw0: float = 0.190
	var hw1: float = 0.172
	var r_bot: Array[Vector3] = [
		Vector3(-hw0, 0.0, -hw0),
		Vector3(hw0, 0.0, -hw0),
		Vector3(hw0, 0.0, hw0),
		Vector3(-hw0, 0.0, hw0),
	]
	var r_mid: Array[Vector3] = [
		Vector3(-hw0, h_main, -hw0),
		Vector3(hw0, h_main, -hw0),
		Vector3(hw0, h_main, hw0),
		Vector3(-hw0, h_main, hw0),
	]
	var r_top: Array[Vector3] = [
		Vector3(-hw1, plinth_h, -hw1),
		Vector3(hw1, plinth_h, -hw1),
		Vector3(hw1, plinth_h, hw1),
		Vector3(-hw1, plinth_h, hw1),
	]

	_cap_ring(b, "concrete_base", r_bot, Vector3(0.0, 0.0, 0.0), Vector3.DOWN, AO_GROUND, AO_GROUND)
	_cap_ring(b, "concrete_base", r_top, Vector3(0.0, plinth_h, 0.0), Vector3.UP, AO_MID, AO_HI)

	for i: int in range(4):
		var j: int = (i + 1) % 4
		var fn_side: Vector3 = (r_bot[j] - r_bot[i]).cross(r_mid[i] - r_bot[i]).normalized()
		var side_mid: Vector3 = (r_bot[i] + r_bot[j]) * 0.5
		if fn_side.dot(Vector3(side_mid.x, 0.0, side_mid.z)) < 0.0:
			fn_side = -fn_side
		b.quad("concrete_base", r_bot[i], r_bot[j], r_mid[j], r_mid[i], fn_side, AO_GROUND, AO_MID)

		var fn_bev: Vector3 = (r_mid[j] - r_mid[i]).cross(r_top[i] - r_mid[i]).normalized()
		var bev_ref: Vector3 = (Vector3(side_mid.x, 0.0, side_mid.z).normalized() + Vector3.UP).normalized()
		if fn_bev.dot(bev_ref) < 0.0:
			fn_bev = -fn_bev
		b.quad("concrete_base", r_mid[i], r_mid[j], r_top[j], r_top[i], fn_bev, AO_MID, AO_HI)


func _build_cast_iron_base(b: Builder, y0: float, y1: float) -> void:
	# Single continuous 24-vertex watertight classical pedestal (zero seams!)
	# Exact 3-tier Vietnamese Banian/DC06 silhouette from a443cd2602_s068_t103s_f03664.jpg:
	# Tier 1: Wide circular drum base -> Tier 2: Fluted waist + 3 stacked rings -> Tier 3: Bulbous vase urn + neck collar
	var h: float = y1 - y0
	var prof: Array = [
		# Tier 1: Base flange & wide lower cylindrical plinth drum
		{"y": y0 + 0.000 * h, "r": 0.164, "flute": 0.0, "col": AO_GROUND, "mat": "iron_body"},
		{"y": y0 + 0.038 * h, "r": 0.164, "flute": 0.0, "col": AO_LOW, "mat": "iron_body"},
		{"y": y0 + 0.052 * h, "r": 0.150, "flute": 0.0, "col": AO_MID, "mat": "iron_trim"},
		{"y": y0 + 0.210 * h, "r": 0.144, "flute": 0.0022, "col": AO_LOW, "mat": "iron_body"},
		{"y": y0 + 0.232 * h, "r": 0.152, "flute": 0.0, "col": AO_HI, "mat": "iron_trim"},
		{"y": y0 + 0.258 * h, "r": 0.152, "flute": 0.0, "col": AO_MID, "mat": "iron_trim"},
		{"y": y0 + 0.278 * h, "r": 0.128, "flute": 0.0, "col": AO_LOW, "mat": "iron_body"},
		{"y": y0 + 0.305 * h, "r": 0.114, "flute": 0.0, "col": AO_MID, "mat": "iron_body"},
		# Tier 2: Narrower fluted middle pedestal waist
		{"y": y0 + 0.320 * h, "r": 0.106, "flute": 0.0038, "col": AO_LOW, "mat": "iron_body"},
		{"y": y0 + 0.455 * h, "r": 0.102, "flute": 0.0038, "col": AO_MID, "mat": "iron_body"},
		{"y": y0 + 0.472 * h, "r": 0.104, "flute": 0.0, "col": AO_LOW, "mat": "iron_body"},
	]
	# 2 bold stacked astragal torus rings separating Tier 2 and Tier 3 (seen clearly in a443cd2602_s068!)
	_append_torus_ring(prof, y0 + 0.495 * h, 0.018 * h, 0.103, 0.118, "iron_trim", AO_LOW, AO_MID)
	_append_torus_ring(prof, y0 + 0.540 * h, 0.018 * h, 0.099, 0.115, "iron_trim", AO_LOW, AO_MID)

	# Tier 3: Classical bulbous cast-iron vase / urn swell tapering gracefully into the shaft
	prof.append({"y": y0 + 0.575 * h, "r": 0.098, "flute": 0.0020, "col": AO_LOW, "mat": "iron_body"})
	prof.append({"y": y0 + 0.635 * h, "r": 0.114, "flute": 0.0036, "col": AO_MID, "mat": "iron_body"})
	prof.append({"y": y0 + 0.700 * h, "r": 0.112, "flute": 0.0036, "col": AO_HI, "mat": "iron_body"})
	prof.append({"y": y0 + 0.775 * h, "r": 0.092, "flute": 0.0026, "col": AO_MID, "mat": "iron_body"})
	prof.append({"y": y0 + 0.855 * h, "r": 0.072, "flute": 0.0012, "col": AO_LOW, "mat": "iron_body"})
	prof.append({"y": y0 + 0.915 * h, "r": 0.062, "flute": 0.0, "col": AO_MID, "mat": "iron_body"})

	# Upper pedestal collar ring transitioning to slender shaft
	_append_torus_ring(prof, y0 + 0.955 * h, 0.024 * h, 0.056, 0.070, "iron_trim", AO_LOW, AO_MID)
	prof.append({"y": y0 + 1.000 * h, "r": 0.053, "flute": 0.0, "col": AO_LOW, "mat": "iron_body"})

	_lathe_profile(b, "iron_body", prof, 24, 12, true, true)

	# 4 Anchor bolts seated cleanly on the base flange (±45 deg)
	for k: int in range(4):
		var ba: float = deg_to_rad(45.0 + 90.0 * float(k))
		var bx: float = cos(ba) * 0.148
		var bz: float = sin(ba) * 0.148
		var bolt_prof: Array = [
			{"y": y0 + 0.032 * h, "r": 0.013, "col": AO_LOW, "mat": "iron_trim"},
			{"y": y0 + 0.058 * h, "r": 0.012, "col": AO_HI, "mat": "iron_trim"},
		]
		_lathe_profile(b, "iron_trim", bolt_prof, 6, 0, true, true, Vector2(bx, bz))

	# Recessed rear (-Z) electrical inspection hatch on lower pedestal drum
	var door_xf := Transform3D(Basis(), Vector3(0.0, y0 + 0.140 * h, -0.143))
	b.box("iron_trim", door_xf, Vector3(0.064, 0.115 * h, 0.016), AO_LOW, AO_MID, true)
	b.box("iron_dark", door_xf * Transform3D(Basis(), Vector3(0.0, 0.0, -0.007)), Vector3(0.050, 0.090 * h, 0.006), AO_UNDER, AO_LOW, true)
	b.box("iron_trim", door_xf * Transform3D(Basis(), Vector3(0.0, 0.034 * h, -0.010)), Vector3(0.011, 0.011, 0.007), AO_MID, AO_HI, true)
	b.box("iron_trim", door_xf * Transform3D(Basis(), Vector3(0.0, -0.034 * h, -0.010)), Vector3(0.011, 0.011, 0.007), AO_MID, AO_HI, true)


func _build_fluted_shaft(b: Builder, y0: float, y1: float) -> void:
	# Continuous clean slender fluted cast-iron pole from pedestal collar to top capital (matches a443cd2602_s068!)
	var shaft_profile: Array = [
		{"y": y0 - 0.008, "r": 0.052, "flute": 0.0022, "col": AO_LOW, "mat": "iron_body"},
		{"y": lerpf(y0, y1, 0.35), "r": 0.047, "flute": 0.0020, "col": AO_MID, "mat": "iron_body"},
		{"y": lerpf(y0, y1, 0.70), "r": 0.042, "flute": 0.0018, "col": AO_MID, "mat": "iron_body"},
		{"y": y1 + 0.008, "r": 0.038, "flute": 0.0015, "col": AO_HI, "mat": "iron_body"},
	]
	_lathe_profile(b, "iron_body", shaft_profile, 24, 12, false, false)


func _build_capital_and_hub(b: Builder, crown_base_y: float) -> void:
	# Iconic 4 stacked plump torus rings under the 4-arm hub (directly matching IMG_5324.jpg & IMG_5392.jpg!)
	var cap_prof: Array = [
		{"y": crown_base_y + 0.000, "r": 0.038, "col": AO_LOW, "mat": "iron_body"},
	]
	_append_torus_ring(cap_prof, crown_base_y + 0.020, 0.018, 0.040, 0.056, "iron_trim", AO_LOW, AO_HI)
	_append_torus_ring(cap_prof, crown_base_y + 0.062, 0.020, 0.043, 0.061, "iron_body", AO_LOW, AO_MID)
	_append_torus_ring(cap_prof, crown_base_y + 0.106, 0.020, 0.045, 0.064, "iron_trim", AO_LOW, AO_HI)
	_append_torus_ring(cap_prof, crown_base_y + 0.150, 0.020, 0.047, 0.068, "iron_body", AO_LOW, AO_MID)

	# Central 4-arm mounting hub drum + top hub cap collar
	cap_prof.append({"y": crown_base_y + 0.175, "r": 0.052, "col": AO_LOW, "mat": "iron_body"})
	cap_prof.append({"y": crown_base_y + 0.305, "r": 0.052, "col": AO_MID, "mat": "iron_body"})
	_append_torus_ring(cap_prof, crown_base_y + 0.326, 0.018, 0.046, 0.065, "iron_trim", AO_LOW, AO_HI)
	cap_prof.append({"y": crown_base_y + 0.352, "r": 0.044, "col": AO_LOW, "mat": "iron_body"})

	_lathe_profile(b, "iron_body", cap_prof, 16, 0, true, true)


func _build_globe_fitter_cup(b: Builder, center_xz: Vector2, cup_base_y: float, cup_top_y: float, globe_r: float) -> void:
	# Ornate cast-iron chalice/socket cup holding the base of each frosted PMMA globe
	var h: float = cup_top_y - cup_base_y
	var rim_r: float = clampf(globe_r * 0.57, 0.062, 0.094)
	var neck_r: float = clampf(rim_r * 0.36, 0.022, 0.034)
	var bead_r: float = clampf(rim_r * 0.58, 0.036, 0.052)

	var cup_profile: Array = [
		{"y": cup_base_y + 0.000 * h, "r": neck_r, "col": AO_UNDER, "mat": "iron_body"},
		{"y": cup_base_y + 0.140 * h, "r": neck_r * 1.06, "col": AO_LOW, "mat": "iron_body"},
		{"y": cup_base_y + 0.240 * h, "r": bead_r, "col": AO_HI, "mat": "iron_trim"},
		{"y": cup_base_y + 0.380 * h, "r": bead_r, "col": AO_MID, "mat": "iron_trim"},
		{"y": cup_base_y + 0.480 * h, "r": bead_r * 0.84, "col": AO_LOW, "mat": "iron_body"},
		{"y": cup_base_y + 0.780 * h, "r": rim_r * 0.96, "col": AO_MID, "mat": "iron_body"},
		{"y": cup_base_y + 0.920 * h, "r": rim_r * 1.04, "col": AO_HI, "mat": "iron_trim"},
		{"y": cup_base_y + 1.000 * h, "r": rim_r * 0.98, "col": AO_MID, "mat": "iron_trim"},
		{"y": cup_base_y + 0.960 * h, "r": rim_r * 0.84, "col": AO_UNDER, "mat": "iron_dark"},
	]
	_lathe_profile(b, "iron_body", cup_profile, 14, 0, true, true, center_xz)


func _build_top_stem_and_globe(b: Builder, crown_base_y: float, top_globe_cy: float, top_globe_r: float) -> void:
	# Central baluster stem rising from hub top to the 5th (top) globe fitter cup
	var stem_y0: float = crown_base_y + 0.348
	var cup_top_y: float = top_globe_cy - top_globe_r + 0.028
	var cup_base_y: float = cup_top_y - 0.082
	var stem_mid_y: float = lerpf(stem_y0, cup_base_y, 0.48)

	var stem_profile: Array = [
		{"y": stem_y0, "r": 0.044, "col": AO_LOW, "mat": "iron_body"},
		{"y": stem_y0 + 0.032, "r": 0.033, "col": AO_MID, "mat": "iron_body"},
		{"y": stem_mid_y - 0.024, "r": 0.031, "col": AO_MID, "mat": "iron_body"},
	]
	_append_torus_ring(stem_profile, stem_mid_y, 0.016, 0.031, 0.044, "iron_trim", AO_LOW, AO_HI)
	stem_profile.append({"y": cup_base_y + 0.006, "r": 0.029, "col": AO_MID, "mat": "iron_body"})

	_lathe_profile(b, "iron_body", stem_profile, 14, 0, true, true)

	_build_globe_fitter_cup(b, Vector2.ZERO, cup_base_y, cup_top_y, top_globe_r)
	_build_smooth_globe(b, "globe_white", Vector3(0.0, top_globe_cy, 0.0), top_globe_r, 16, 10)


func _build_four_scroll_arms_and_globes(b: Builder, crown_base_y: float, top_globe_cy: float, side_globe_r: float) -> void:
	# 4 symmetrical ornate Vietnamese CH02 cast-iron U-scroll arms along +Z, +X, -Z, -X
	# Closely matches IMG_5392.jpg & IMG_5324.jpg:
	#   - Triple horizontal rib clamp on hub
	#   - Bold sweeping U-curve main bracket arm
	#   - Smooth inner wave crest C-scroll beside hub
	#   - Smooth inner leaf volute curling UPWARD inside the belly of the U-arm
	#   - Small delicate teardrop curl tucked neatly under the outer elbow
	var side_globe_cy: float = top_globe_cy - 0.195
	var cup_top_y: float = side_globe_cy - side_globe_r + 0.026
	var cup_base_y: float = cup_top_y - 0.080
	var hub_mid_y: float = crown_base_y + 0.255
	var reach: float = arm_reach

	# 1. Main sweeping U-arm centerline (smooth 14-segment cubic Bezier, WebGL2-friendly vertex budget)
	var main_pts: Array[Vector2] = []
	var m_p0 := Vector2(0.048, hub_mid_y)
	var m_p1 := Vector2(reach * 0.42, hub_mid_y - 0.190)
	var m_p2 := Vector2(reach * 1.03, cup_base_y - 0.215)
	var m_p3 := Vector2(reach, cup_base_y + 0.012)
	var m_steps: int = 14
	for s: int in range(m_steps + 1):
		var t: float = float(s) / float(m_steps)
		main_pts.append(_eval_cubic(m_p0, m_p1, m_p2, m_p3, t))

	# 2. Iconic hub-side upper C-scroll crest (curling UP and OUTWARD beside hub, clearly seen in IMG_5392.jpg!)
	var inner_crest_ctrl: Array[Vector2] = [
		Vector2(0.048, hub_mid_y + 0.032),
		Vector2(reach * 0.23, hub_mid_y + 0.072),
		Vector2(reach * 0.34, hub_mid_y + 0.038),
		Vector2(reach * 0.33, hub_mid_y - 0.048),
		Vector2(reach * 0.24, hub_mid_y - 0.095),
		Vector2(reach * 0.15, hub_mid_y - 0.068),
		Vector2(reach * 0.17, hub_mid_y - 0.020),
	]
	var inner_crest_pts: Array[Vector2] = _sample_catmull_rom(inner_crest_ctrl, 3)

	# 3. Inner belly volute scroll (welded to top of U-arm belly, curling gracefully UP and INWARD inside the bowl!)
	var belly_volute_ctrl: Array[Vector2] = [
		Vector2(reach * 0.69, hub_mid_y - 0.055),
		Vector2(reach * 0.56, hub_mid_y - 0.052),
		Vector2(reach * 0.47, hub_mid_y + 0.005),
		Vector2(reach * 0.52, hub_mid_y + 0.050),
		Vector2(reach * 0.61, hub_mid_y + 0.045),
		Vector2(reach * 0.63, hub_mid_y + 0.012),
		Vector2(reach * 0.57, hub_mid_y - 0.002),
	]
	var belly_volute_pts: Array[Vector2] = _sample_catmull_rom(belly_volute_ctrl, 3)

	# 4. Delicate lower acanthus/scroll rib tucked cleanly along the underside of the U-arm belly
	var under_accent_ctrl: Array[Vector2] = [
		Vector2(0.050, hub_mid_y - 0.062),
		Vector2(reach * 0.30, hub_mid_y - 0.098),
		Vector2(reach * 0.58, hub_mid_y - 0.088),
		Vector2(reach * 0.77, hub_mid_y - 0.056),
		Vector2(reach * 0.84, hub_mid_y - 0.072),
		Vector2(reach * 0.76, hub_mid_y - 0.084),
	]
	var under_accent_pts: Array[Vector2] = _sample_catmull_rom(under_accent_ctrl, 3)

	# 5. Small outer leaf curl hugging just below the globe fitter cup (seen in IMG_5392.jpg!)
	var outer_leaf_ctrl: Array[Vector2] = [
		Vector2(reach * 0.92, cup_base_y - 0.125),
		Vector2(reach * 1.03, cup_base_y - 0.095),
		Vector2(reach * 1.08, cup_base_y - 0.055),
		Vector2(reach * 1.01, cup_base_y - 0.032),
	]
	var outer_leaf_pts: Array[Vector2] = _sample_catmull_rom(outer_leaf_ctrl, 3)

	var angles: Array[float] = [PI * 0.5, 0.0, PI * 1.5, PI]
	for ang: float in angles:
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var cup_xz := Vector2(dir.x * reach, dir.z * reach)

		# Iconic triple horizontal rib clamp bracket bolting each arm to the central hub (IMG_5324 & IMG_5392!)
		var boss_rot := Basis(Vector3.UP, -ang)
		for rib_i: int in range(3):
			var ry: float = hub_mid_y + (float(rib_i) - 1.0) * 0.022
			var rib_xf := Transform3D(boss_rot, Vector3(dir.x * 0.060, ry, dir.z * 0.060))
			b.box("iron_trim", rib_xf, Vector3(0.036, 0.013, 0.038), AO_LOW, AO_HI, true)
		var backplate_xf := Transform3D(boss_rot, Vector3(dir.x * 0.052, hub_mid_y, dir.z * 0.052))
		b.box("iron_body", backplate_xf, Vector3(0.024, 0.072, 0.032), AO_LOW, AO_MID, true)

		# Smooth solid swept cast-iron main arm + graceful ornamental scrollwork
		_sweep_radial_tube(b, "iron_body", main_pts, 0.026, 0.021, 0.030, 0.022, ang, 6, AO_LOW, AO_HI)
		_sweep_radial_tube(b, "iron_trim", inner_crest_pts, 0.017, 0.012, 0.019, 0.013, ang, 5, AO_LOW, AO_HI)
		_sweep_radial_tube(b, "iron_trim", belly_volute_pts, 0.016, 0.011, 0.018, 0.012, ang, 5, AO_LOW, AO_HI)
		_sweep_radial_tube(b, "iron_body", under_accent_pts, 0.015, 0.010, 0.017, 0.011, ang, 5, AO_UNDER, AO_MID)
		_sweep_radial_tube(b, "iron_trim", outer_leaf_pts, 0.014, 0.010, 0.015, 0.010, ang, 5, AO_LOW, AO_HI)

		# Outer globe fitter cup & frosted alabaster-white globe
		_build_globe_fitter_cup(b, cup_xz, cup_base_y, cup_top_y, side_globe_r)
		_build_smooth_globe(b, "globe_white", Vector3(cup_xz.x, side_globe_cy, cup_xz.y), side_globe_r, 16, 10)


static func clear_caches() -> void:
	pass
