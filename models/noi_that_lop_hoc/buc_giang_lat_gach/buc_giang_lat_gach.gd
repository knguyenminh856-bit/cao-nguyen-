@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bục Giảng Xây Lát Gạch Men Vát Góc (tĩnh, chưa hoạt ảnh).
## Tham chiếu thực địa: IMG_5215.jpg, cls_f0335.jpg, IMG_5226.jpg.
## Tỉ lệ chuẩn: 1 u = 1 m = 32 texels; Origin (0, 0, 0) tại tâm mặt đáy tiếp đất; mặt trước +Z, lưng áp tường bảng -Z.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

const TILE_SZ := 0.40
const GROUT_HALF := 0.003
const SIDE_TILE_T := 0.010
const TOP_TILE_T := 0.007
const MORTAR_REVEAL_Y := 0.006
const TRIM_PROTRUDE := 0.002
const TRIM_W := 0.024
const TRIM_H := 0.022
const TRIM_TOP_LIP := 0.003
const TRIM_BEVEL := 0.004
const MIN_PANEL_MARGIN := 0.016

const AO_CORE_LO := Color(0.76, 0.77, 0.82)
const AO_CORE_HI := Color(0.92, 0.92, 0.94)
const AO_RISER_LO := Color(0.84, 0.84, 0.88)
const AO_RISER_HI := Color(0.98, 0.98, 0.99)
const TRIM_LO := Color(0.86, 0.84, 0.86)
const TRIM_HI := Color(1.00, 0.98, 0.95)

@export_range(0.80, 12.0, 0.05) var podium_width := 4.80:
	set(v):
		podium_width = clampf(v, 0.80, 12.0)
		_queue()

@export_range(0.40, 4.0, 0.05) var podium_depth := 1.20:
	set(v):
		podium_depth = clampf(v, 0.40, 4.0)
		_queue()

@export_range(0.06, 0.50, 0.01) var podium_height := 0.17:
	set(v):
		podium_height = clampf(v, 0.06, 0.50)
		_queue()

@export_range(0.0, 1.0, 0.02) var chamfer_size := 0.36:
	set(v):
		chamfer_size = clampf(v, 0.0, 1.0)
		_queue()

@export var chamfer_left := true:
	set(v):
		chamfer_left = v
		_queue()

@export var chamfer_right := true:
	set(v):
		chamfer_right = v
		_queue()

var _mats: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var pad := TRIM_PROTRUDE
	var r := Rect2(-podium_width * 0.5 - pad, -podium_depth * 0.5, podium_width + pad * 2.0, podium_depth + pad)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf := transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats
	_mats = {
		# Gạch men kem xám ấm 40x40cm (cân chuẩn dưới nắng HD-2D & Studio ACES để lộ vân men kem & lệch tông từng viên):
		"ceramic": _smat(14, ["#58514e", "#766d60", "#918573", "#aaa08c"], {
			"course": 0.0,
			"rough": 0.45,
			"spec": 0.25,
			"bump": 0.07,
			"moss": 0.0,
		}),
		# Vữa xi măng xám đậm lộ tại khe mạch ron 6mm & rãnh chân đế:
		"mortar": _smat(14, ["#26242a", "#383539", "#4a4748", "#5b5856"], {
			"course": 0.0,
			"rough": 0.92,
			"spec": 0.08,
			"bump": 0.14,
			"moss": 0.0,
		}),
		# Nẹp chữ L bo mũi bậc tông nâu đồng / vàng đất (#5e4632 -> #a8825a khi nhận sáng):
		"trim_bronze": _smat(11, ["#443228", "#5e4632", "#7a5b3e", "#94704c"], {
			"rough": 0.40,
			"spec": 0.42,
			"bump": 0.0,
			"moss": 0.0,
		}),
	}
	return _mats


func _build(root: Node3D) -> void:
	var mats: Dictionary = _materials()
	var b: Builder = Builder.new()
	b.mats = mats

	var w := maxf(0.80, podium_width)
	var d := maxf(0.40, podium_depth)
	var h := maxf(0.06, podium_height)
	var hw := w * 0.5
	var hd := d * 0.5
	var max_c := minf(w * 0.45, d * 0.90)
	var cl := clampf(chamfer_size, 0.0, max_c) if chamfer_left else 0.0
	var cr := clampf(chamfer_size, 0.0, max_c) if chamfer_right else 0.0
	if cl < 0.005:
		cl = 0.0
	if cr < 0.005:
		cr = 0.0

	# Đường bao các cạnh hở theo chiều (-X, -Z) -> trước (+Z) -> (+X, -Z); pháp tuyến ngoài = (-e.y, e.x)
	var path: Array = []
	path.append(Vector2(-hw, -hd))
	if cl > 0.0:
		path.append(Vector2(-hw, hd - cl))
		path.append(Vector2(-hw + cl, hd))
	else:
		path.append(Vector2(-hw, hd))
	if cr > 0.0:
		path.append(Vector2(hw - cr, hd))
		path.append(Vector2(hw, hd - cr))
	else:
		path.append(Vector2(hw, hd))
	path.append(Vector2(hw, -hd))

	var p_core: Array = _offset_open_path(path, -SIDE_TILE_T)
	var y_core_top := h - TOP_TILE_T
	var y_trim_top := h + TRIM_TOP_LIP
	var y_trim_bot := minf(y_core_top - 0.004, y_trim_top - TRIM_H)

	_build_core(b, p_core, y_core_top)
	_build_bronze_trim(b, path, p_core, y_trim_bot, y_core_top, y_trim_top)
	_build_risers(b, path, p_core, MORTAR_REVEAL_Y, y_trim_bot, hw, hd)
	_build_top_tiles(b, path, w, d, hw, hd, y_core_top, h)

	root.add_child(b.commit("BucGiangLatGachMesh", true))


func _offset_open_path(path: Array, dist: float) -> Array:
	var n := path.size()
	var out: Array = []
	if n == 0:
		return out
	if n == 1:
		out.append(path[0])
		return out
	var normals: Array = []
	for i: int in range(n - 1):
		var a: Vector2 = path[i]
		var c: Vector2 = path[i + 1]
		var e := c - a
		if e.length_squared() < 1e-12:
			normals.append(Vector2.ZERO)
		else:
			normals.append(Vector2(-e.y, e.x).normalized())
	for i: int in range(n):
		var p: Vector2 = path[i]
		if i == 0:
			var n0: Vector2 = normals[0]
			out.append(p + n0 * dist)
		elif i == n - 1:
			var n_last: Vector2 = normals[n - 2]
			out.append(p + n_last * dist)
		else:
			var n_prev: Vector2 = normals[i - 1]
			var n_next: Vector2 = normals[i]
			var denom := 1.0 + n_prev.dot(n_next)
			if absf(denom) < 1e-6:
				out.append(p + (n_prev + n_next).normalized() * dist)
			else:
				out.append(p + (n_prev + n_next) * (dist / denom))
	return out


func _emit_poly_cap(b: Builder, key: String, poly: Array, y: float, normal: Vector3, col: Color) -> void:
	var n := poly.size()
	if n < 3:
		return
	var centroid := Vector2.ZERO
	for pt in poly:
		centroid += (pt as Vector2)
	centroid /= float(n)
	var vc := Vector3(centroid.x, y, centroid.y)
	var norms := [normal, normal, normal]
	var cols := [col, col, col]
	for i: int in range(n):
		var p0: Vector2 = poly[i]
		var p1: Vector2 = poly[(i + 1) % n]
		if p0.distance_squared_to(p1) < 1e-10:
			continue
		b.tri(key, [vc, Vector3(p0.x, y, p0.y), Vector3(p1.x, y, p1.y)], norms, Builder.NO_UV, cols)


func _build_core(b: Builder, p_core: Array, y_top: float) -> void:
	_emit_poly_cap(b, "mortar", p_core, y_top, Vector3.UP, AO_CORE_HI)
	_emit_poly_cap(b, "mortar", p_core, 0.0, Vector3.DOWN, AO_CORE_LO)
	var n := p_core.size()
	for i: int in range(n):
		var a: Vector2 = p_core[i]
		var c: Vector2 = p_core[(i + 1) % n]
		var e := c - a
		if e.length_squared() < 1e-10:
			continue
		var out_n2 := Vector2(-e.y, e.x).normalized()
		var out_n := Vector3(out_n2.x, 0.0, out_n2.y)
		b.quad(
			"mortar",
			Vector3(a.x, 0.0, a.y),
			Vector3(c.x, 0.0, c.y),
			Vector3(c.x, y_top, c.y),
			Vector3(a.x, y_top, a.y),
			out_n,
			AO_CORE_LO,
			AO_CORE_HI
		)


func _build_bronze_trim(b: Builder, path: Array, p_core: Array, y_bot: float, y_core_top: float, y_top: float) -> void:
	# Nẹp chữ L chuẩn: chân đứng ngoài ôm từ y_bot..y_top (offset -SIDE_TILE_T..+TRIM_PROTRUDE),
	# cánh ngang trên nằm từ offset -SIDE_TILE_T..+(TRIM_PROTRUDE-TRIM_W) trên y_core_top -> 0 trùng mặt với lõi vữa!
	var n := path.size()
	if n < 2:
		return
	var y_bevel := y_top - TRIM_BEVEL
	var p_out: Array = _offset_open_path(path, TRIM_PROTRUDE)
	var p_bev: Array = _offset_open_path(path, TRIM_PROTRUDE - TRIM_BEVEL)
	var p_in: Array = _offset_open_path(path, TRIM_PROTRUDE - TRIM_W)

	for i: int in range(n - 1):
		var a2: Vector2 = path[i]
		var c2: Vector2 = path[i + 1]
		var e := c2 - a2
		if e.length_squared() < 1e-10:
			continue
		var out_n2 := Vector2(-e.y, e.x).normalized()
		var n_out := Vector3(out_n2.x, 0.0, out_n2.y)
		var n_in := -n_out
		var n_bev := Vector3(out_n2.x, 1.0, out_n2.y).normalized()

		var o0: Vector2 = p_out[i]
		var o1: Vector2 = p_out[i + 1]
		var b0: Vector2 = p_bev[i]
		var b1: Vector2 = p_bev[i + 1]
		var c0: Vector2 = p_core[i]
		var c1: Vector2 = p_core[i + 1]
		var i0: Vector2 = p_in[i]
		var i1: Vector2 = p_in[i + 1]

		# Mặt đứng ngoài nẹp
		b.quad(
			"trim_bronze",
			Vector3(o0.x, y_bot, o0.y),
			Vector3(o1.x, y_bot, o1.y),
			Vector3(o1.x, y_bevel, o1.y),
			Vector3(o0.x, y_bevel, o0.y),
			n_out,
			TRIM_LO,
			TRIM_HI
		)
		# Cạnh vát 45° phía trên ngoài
		b.quad(
			"trim_bronze",
			Vector3(o0.x, y_bevel, o0.y),
			Vector3(o1.x, y_bevel, o1.y),
			Vector3(b1.x, y_top, b1.y),
			Vector3(b0.x, y_top, b0.y),
			n_bev,
			TRIM_HI,
			TRIM_HI
		)
		# Mặt ngang trên nẹp
		b.quad(
			"trim_bronze",
			Vector3(b0.x, y_top, b0.y),
			Vector3(b1.x, y_top, b1.y),
			Vector3(i1.x, y_top, i1.y),
			Vector3(i0.x, y_top, i0.y),
			Vector3.UP,
			TRIM_HI,
			TRIM_HI
		)
		# Mặt đứng trong cánh ngang nẹp (từ y_core_top lên y_top, tiếp giáp khe ron tóc gạch mặt trên)
		b.quad(
			"trim_bronze",
			Vector3(i0.x, y_core_top, i0.y),
			Vector3(i1.x, y_core_top, i1.y),
			Vector3(i1.x, y_top, i1.y),
			Vector3(i0.x, y_top, i0.y),
			n_in,
			TRIM_LO,
			TRIM_HI
		)
		# Mặt đáy chân đứng nẹp (bottom = true, phủ kín trên mép gạch thành đứng)
		b.quad(
			"trim_bronze",
			Vector3(c0.x, y_bot, c0.y),
			Vector3(c1.x, y_bot, c1.y),
			Vector3(o1.x, y_bot, o1.y),
			Vector3(o0.x, y_bot, o0.y),
			Vector3.DOWN,
			TRIM_LO,
			TRIM_LO
		)

	# Bịt kín 2 đầu chữ L của nẹp tại tường sau -Z (khít cạnh với mặt sau lõi vữa, 0 trùng mặt)
	var cap_n := Vector3(0.0, 0.0, -1.0)
	var norms := [cap_n, cap_n, cap_n]
	var cols_mid := [TRIM_LO, TRIM_HI, TRIM_HI]
	var cols_low := [TRIM_LO, TRIM_LO, TRIM_HI]
	for idx: int in [0, n - 1]:
		var vo: Vector2 = p_out[idx]
		var vb: Vector2 = p_bev[idx]
		var vc: Vector2 = p_core[idx]
		var vi: Vector2 = p_in[idx]
		var p_ob := Vector3(vo.x, y_bot, vo.y)
		var p_ov := Vector3(vo.x, y_bevel, vo.y)
		var p_bt := Vector3(vb.x, y_top, vb.y)
		var p_ct := Vector3(vc.x, y_top, vc.y)
		var p_cm := Vector3(vc.x, y_core_top, vc.y)
		var p_cb := Vector3(vc.x, y_bot, vc.y)
		var p_it := Vector3(vi.x, y_top, vi.y)
		var p_im := Vector3(vi.x, y_core_top, vi.y)
		b.tri("trim_bronze", [p_ob, p_ov, p_bt], norms, Builder.NO_UV, cols_mid)
		b.tri("trim_bronze", [p_ob, p_bt, p_ct], norms, Builder.NO_UV, cols_mid)
		b.tri("trim_bronze", [p_ob, p_ct, p_cb], norms, Builder.NO_UV, cols_low)
		b.tri("trim_bronze", [p_cm, p_ct, p_it], norms, Builder.NO_UV, cols_mid)
		b.tri("trim_bronze", [p_cm, p_it, p_im], norms, Builder.NO_UV, cols_low)


func _build_risers(b: Builder, path: Array, p_core: Array, y_bot: float, y_top: float, hw: float, hd: float) -> void:
	var n := path.size()
	if n < 2:
		return
	for i: int in range(n - 1):
		var a: Vector2 = path[i]
		var c: Vector2 = path[i + 1]
		var delta := c - a
		var edge_len := delta.length()
		if edge_len < 0.005:
			continue
		var dir2 := delta / edge_len
		var out_n2 := Vector2(-dir2.y, dir2.x)
		var n_out := Vector3(out_n2.x, 0.0, out_n2.y)
		var dir3 := Vector3(dir2.x, 0.0, dir2.y)

		var cuts: Array = [0.0, edge_len]
		if absf(delta.x) > 1e-4:
			var k_min := int(floor((minf(a.x, c.x) + hw) / TILE_SZ)) - 1
			var k_max := int(ceil((maxf(a.x, c.x) + hw) / TILE_SZ)) + 1
			for k: int in range(k_min, k_max + 1):
				var gx := -hw + float(k) * TILE_SZ
				var s := (gx - a.x) / dir2.x
				if s > MIN_PANEL_MARGIN and s < edge_len - MIN_PANEL_MARGIN:
					cuts.append(s)
		if absf(delta.y) > 1e-4:
			var kz_min := int(floor((minf(a.y, c.y) + hd) / TILE_SZ)) - 1
			var kz_max := int(ceil((maxf(a.y, c.y) + hd) / TILE_SZ)) + 1
			for kz: int in range(kz_min, kz_max + 1):
				var gz := -hd + float(kz) * TILE_SZ
				var sz := (gz - a.y) / dir2.y
				if sz > MIN_PANEL_MARGIN and sz < edge_len - MIN_PANEL_MARGIN:
					cuts.append(sz)

		cuts.sort()
		var clean_cuts: Array = [0.0]
		for s_val in cuts:
			var sv: float = s_val
			if sv > float(clean_cuts[clean_cuts.size() - 1]) + MIN_PANEL_MARGIN and sv < edge_len - MIN_PANEL_MARGIN:
				clean_cuts.append(sv)
		clean_cuts.append(edge_len)

		var p_in_start: Vector2 = p_core[i]
		var p_in_end: Vector2 = p_core[i + 1]

		for j: int in range(clean_cuts.size() - 1):
			var s0: float = clean_cuts[j]
			var s1: float = clean_cuts[j + 1]
			var at_edge_start := (j == 0)
			var at_edge_end := (j == clean_cuts.size() - 2)

			var g0 := 0.0 if at_edge_start else GROUT_HALF
			var g1 := 0.0 if at_edge_end else GROUT_HALF
			var o0 := a + dir2 * (s0 + g0)
			var o1 := a + dir2 * (s1 - g1)
			var i0 := p_in_start if at_edge_start else (o0 - out_n2 * SIDE_TILE_T)
			var i1 := p_in_end if at_edge_end else (o1 - out_n2 * SIDE_TILE_T)
			if o0.distance_to(o1) < 0.002 or i0.distance_to(i1) < 0.002:
				continue

			var tone := _tile_tone(i * 31 + j, 7)
			var lo := AO_RISER_LO * tone
			var hi := AO_RISER_HI * tone

			# Mặt ngoài gạch ốp thành đứng
			b.quad(
				"ceramic",
				Vector3(o0.x, y_bot, o0.y),
				Vector3(o1.x, y_bot, o1.y),
				Vector3(o1.x, y_top, o1.y),
				Vector3(o0.x, y_top, o0.y),
				n_out,
				lo,
				hi
			)
			# Mặt đáy gạch thành đứng trên rãnh chân (bottom = true)
			b.quad(
				"ceramic",
				Vector3(i0.x, y_bot, i0.y),
				Vector3(i1.x, y_bot, i1.y),
				Vector3(o1.x, y_bot, o1.y),
				Vector3(o0.x, y_bot, o0.y),
				Vector3.DOWN,
				lo,
				lo
			)
			# Cạnh hồi bên trái/phải vào mạch ron đứng (hoặc bịt kín ở 2 đầu tường sau -Z)
			if (not at_edge_start) or (i == 0):
				var n_cap0 := Vector3(0.0, 0.0, -1.0) if (i == 0 and at_edge_start) else -dir3
				b.quad(
					"ceramic",
					Vector3(i0.x, y_bot, i0.y),
					Vector3(o0.x, y_bot, o0.y),
					Vector3(o0.x, y_top, o0.y),
					Vector3(i0.x, y_top, i0.y),
					n_cap0,
					lo,
					hi
				)
			if (not at_edge_end) or (i == n - 2):
				var n_cap1 := Vector3(0.0, 0.0, -1.0) if (i == n - 2 and at_edge_end) else dir3
				b.quad(
					"ceramic",
					Vector3(o1.x, y_bot, o1.y),
					Vector3(i1.x, y_bot, i1.y),
					Vector3(i1.x, y_top, i1.y),
					Vector3(o1.x, y_top, o1.y),
					n_cap1,
					lo,
					hi
				)


func _build_top_tiles(b: Builder, path: Array, w: float, d: float, hw: float, hd: float, y_bot: float, y_top: float) -> void:
	# Cắt gạch mặt trên lùi 0.001 u khỏi mép trong nẹp đồng (tại -0.022 u) tạo khe ron tóc sạch không trùng mặt
	var clip_poly: Array = _offset_open_path(path, TRIM_PROTRUDE - TRIM_W - 0.001)
	var nx := maxi(1, int(ceil((w - 1e-5) / TILE_SZ)))
	var nz := maxi(1, int(ceil((d - 1e-5) / TILE_SZ)))

	for iz: int in range(nz):
		var z_raw0 := -hd + float(iz) * TILE_SZ
		var z_raw1 := minf(z_raw0 + TILE_SZ, hd)
		var z0 := z_raw0 + (GROUT_HALF if iz > 0 else 0.0)
		var z1 := z_raw1 - (GROUT_HALF if z_raw1 < hd - 1e-4 else 0.0)
		if z1 - z0 <= 0.002:
			continue
		for ix: int in range(nx):
			var x_raw0 := -hw + float(ix) * TILE_SZ
			var x_raw1 := minf(x_raw0 + TILE_SZ, hw)
			var x0 := x_raw0 + (GROUT_HALF if ix > 0 else 0.0)
			var x1 := x_raw1 - (GROUT_HALF if x_raw1 < hw - 1e-4 else 0.0)
			if x1 - x0 <= 0.002:
				continue

			var cell: Array = [
				Vector2(x0, z0),
				Vector2(x0, z1),
				Vector2(x1, z1),
				Vector2(x1, z0),
			]
			var clipped: Array = _clip_poly_convex(cell, clip_poly)
			if clipped.size() < 3 or _poly_area(clipped) < 1e-6:
				continue

			var tone := _tile_tone(ix, iz)
			var top_col := Color(tone, tone, tone)
			var edge_lo := Color(0.62 * tone, 0.61 * tone, 0.64 * tone)
			var edge_hi := Color(0.92 * tone, 0.91 * tone, 0.90 * tone)

			_emit_poly_cap(b, "ceramic", clipped, y_top, Vector3.UP, top_col)
			var m := clipped.size()
			for k: int in range(m):
				var a: Vector2 = clipped[k]
				var c: Vector2 = clipped[(k + 1) % m]
				var e := c - a
				if e.length_squared() < 1e-10:
					continue
				var out_n2 := Vector2(-e.y, e.x).normalized()
				b.quad(
					"ceramic",
					Vector3(a.x, y_bot, a.y),
					Vector3(c.x, y_bot, c.y),
					Vector3(c.x, y_top, c.y),
					Vector3(a.x, y_top, a.y),
					Vector3(out_n2.x, 0.0, out_n2.y),
					edge_lo,
					edge_hi
				)


func _clip_poly_convex(subject: Array, clip_poly: Array) -> Array:
	var output: Array = subject.duplicate()
	var m := clip_poly.size()
	for i: int in range(m):
		if output.size() < 3:
			return []
		var a: Vector2 = clip_poly[i]
		var c: Vector2 = clip_poly[(i + 1) % m]
		var e := c - a
		if e.length_squared() < 1e-12:
			continue
		# Đường biên theo chiều kim đồng hồ trong (X, Z): pháp tuyến hướng vào trong là (e.y, -e.x)
		var n_in := Vector2(e.y, -e.x)
		var input: Array = output
		output = []
		var count := input.size()
		var s: Vector2 = input[count - 1]
		var ds := (s - a).dot(n_in)
		for idx: int in range(count):
			var p: Vector2 = input[idx]
			var dp := (p - a).dot(n_in)
			if dp >= -1e-7:
				if ds < -1e-7:
					output.append(_seg_plane_hit(s, p, ds, dp))
				output.append(p)
			elif ds >= -1e-7:
				output.append(_seg_plane_hit(s, p, ds, dp))
			s = p
			ds = dp
	return _dedup_poly(output)


func _seg_plane_hit(s: Vector2, p: Vector2, ds: float, dp: float) -> Vector2:
	var denom := ds - dp
	if absf(denom) < 1e-12:
		return s
	return s.lerp(p, clampf(ds / denom, 0.0, 1.0))


func _dedup_poly(poly: Array) -> Array:
	var res: Array = []
	for pt in poly:
		var v: Vector2 = pt
		if res.is_empty() or (res[res.size() - 1] as Vector2).distance_squared_to(v) > 1e-9:
			res.append(v)
	if res.size() >= 2 and (res[0] as Vector2).distance_squared_to(res[res.size() - 1] as Vector2) <= 1e-9:
		res.pop_back()
	return res


func _poly_area(poly: Array) -> float:
	var n := poly.size()
	if n < 3:
		return 0.0
	var acc := 0.0
	for i: int in range(n):
		var a: Vector2 = poly[i]
		var c: Vector2 = poly[(i + 1) % n]
		acc += a.x * c.y - c.x * a.y
	return absf(acc) * 0.5


func _tile_tone(ix: int, iz: int) -> float:
	var n := (ix * 374761393 + iz * 668265263 + 19391) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	var f := float(n & 0xffff) / 65535.0
	return 0.91 + f * 0.09
