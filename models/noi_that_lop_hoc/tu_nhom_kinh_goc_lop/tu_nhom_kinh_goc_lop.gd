@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Tủ Nhôm Kính Góc Lớp + Cúp Vàng & Bằng Khen (tĩnh, 0 hoạt ảnh, tỉ lệ thực 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy tủ (min_y = 0.0), mặt trước hướng +Z.
## Trong lớp học thực tế (IMG_5215.jpg), tủ được bắt treo lên tường góc lớp trên bàn giáo viên ở độ cao CLASSROOM_WALL_MOUNT_Y = 0.98 u.

const CLASSROOM_WALL_MOUNT_Y := 0.98
const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

const AO_LO := Color(0.82, 0.84, 0.89)
const AO_MID := Color(0.91, 0.92, 0.96)
const AO_HI := Color.WHITE

var _mats: Dictionary = {}

@export var cabinet_width := 0.72:
	set(v):
		cabinet_width = clampf(v, 0.48, 1.20)
		_queue()
@export var cabinet_depth := 0.34:
	set(v):
		cabinet_depth = clampf(v, 0.22, 0.60)
		_queue()
@export var cabinet_height := 1.02:
	set(v):
		cabinet_height = clampf(v, 0.60, 1.60)
		_queue()
@export var door_open_deg := 22.0:
	set(v):
		door_open_deg = clampf(v, 0.0, 105.0)
		_queue()
@export var show_top_awards := true:
	set(v):
		show_top_awards = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func _exit_tree() -> void:
	_mats.clear()


func footprint_world() -> Rect2:
	var hw := cabinet_width * 0.5
	var hd := cabinet_depth * 0.5
	var r := Rect2(-hw, -hd, cabinet_width, cabinet_depth)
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
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _glass_mat(col: Color, rough: float, spec: float) -> StandardMaterial3D:
	var gm := StandardMaterial3D.new()
	gm.albedo_color = col
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gm.roughness = rough
	gm.metallic = 0.08
	gm.metallic_specular = spec
	return gm


func _materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats
	_mats = {
		"alu_frame": _smat(11, ["#48525e", "#74808c", "#a3aeb9", "#d4dce4"], {"rough": 0.36, "spec": 0.66, "bump": 0.06}),
		"chrome": _smat(11, ["#101419", "#283038", "#56626e", "#a8b6c4"], {"rough": 0.14, "spec": 0.96, "bump": 0.04}),
		"alu_panel": _smat(11, ["#4a525c", "#6c7480", "#8f98a4", "#b4bcc6"], {"rough": 0.56, "spec": 0.24, "bump": 0.04}),
		"metal_dark": _smat(11, ["#14181e", "#242a34", "#3b424e", "#5a6372"], {"rough": 0.42, "spec": 0.55, "bump": 0.04}),
		"speaker_wood": _smat(11, ["#1c0d0b", "#351a15", "#512920", "#6e3a2d"], {"rough": 0.58, "spec": 0.22, "bump": 0.10}),
		"speaker_grille": _smat(10, ["#0c0d10", "#18191e", "#282a30", "#3a3d46"], {"rough": 0.90, "spec": 0.08, "bump": 0.28}),
		"paper_white": _smat(11, ["#989ea8", "#c2c7d0", "#e4e7ec", "#f7f6f0"], {"rough": 0.85, "spec": 0.06, "bump": 0.03}),
		"folder_blue": _smat(11, ["#2b4259", "#44627e", "#6688a8", "#94b4d2"], {"rough": 0.72, "spec": 0.14, "bump": 0.04}),
		"chalk_red": _smat(11, ["#520e14", "#8e1922", "#c42830", "#ea5e5e"], {"rough": 0.72, "spec": 0.12, "bump": 0.04}),
		"chalk_orange": _smat(11, ["#7c2f08", "#c45410", "#ea8626", "#f8ba62"], {"rough": 0.72, "spec": 0.12, "bump": 0.04}),
		"chalk_cream": _smat(11, ["#8a5018", "#c88236", "#ebaa5a", "#f8d494"], {"rough": 0.72, "spec": 0.12, "bump": 0.04}),
		"trophy_base": _smat(11, ["#090a0e", "#14161c", "#242832", "#3b404d"], {"rough": 0.28, "spec": 0.58, "bump": 0.04}),
		"gold_shiny": _smat(11, ["#422806", "#8f6010", "#d49c24", "#ffea78"], {"rough": 0.16, "spec": 0.94, "bump": 0.04}),
		"gold_dark": _smat(11, ["#241605", "#40290a", "#5c3c10", "#7c541a"], {"rough": 0.55, "spec": 0.30, "bump": 0.05}),
		"ribbon_blue": _smat(10, ["#102252", "#1c3a86", "#2c58bc", "#5f8ee6"], {"rough": 0.45, "spec": 0.32, "bump": 0.08}),
		"ribbon_red": _smat(10, ["#4e0c14", "#901824", "#c82834", "#ec6262"], {"rough": 0.45, "spec": 0.32, "bump": 0.08}),
		"cert_gold": _smat(11, ["#422a08", "#7b5412", "#bc8a20", "#ecc658"], {"rough": 0.26, "spec": 0.78, "bump": 0.08}),
		"cert_paper": _smat(11, ["#988e72", "#c4b99a", "#e6dbb8", "#faf4e2"], {"rough": 0.85, "spec": 0.06, "bump": 0.03}),
		"emblem_red": _smat(11, ["#46090b", "#861214", "#be2022", "#e84e4c"], {"rough": 0.60, "spec": 0.18, "bump": 0.04}),
		"ink_dark": _smat(11, ["#1b1e26", "#303542", "#4a5162", "#687084"], {"rough": 0.82, "spec": 0.06, "bump": 0.02}),
		"cardboard": _smat(11, ["#382b20", "#564433", "#755f49", "#957d64"], {"rough": 0.88, "spec": 0.08, "bump": 0.05}),
		"glass_pane": _glass_mat(Color(0.26, 0.46, 0.52, 0.17), 0.05, 0.94),
		"glass_edge": _glass_mat(Color(0.14, 0.48, 0.50, 0.72), 0.10, 0.90),
	}
	return _mats


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_LO, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz := pmax - pmin
	if sz.x <= 0.0005 or sz.y <= 0.0005 or sz.z <= 0.0005:
		return
	b.box(key, Transform3D(Basis(), (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _box_xf(b: Builder, key: String, xf: Transform3D, pmin: Vector3, pmax: Vector3, lo: Color = AO_LO, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz := pmax - pmin
	if sz.x <= 0.0005 or sz.y <= 0.0005 or sz.z <= 0.0005:
		return
	b.box(key, xf * Transform3D(Basis(), (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _strut(b: Builder, key: String, p_from: Vector3, p_to: Vector3, w: float, thick: float, lo: Color = AO_LO, hi: Color = AO_HI) -> void:
	var v := p_to - p_from
	var length := v.length()
	if length <= 0.001:
		return
	var mid := (p_from + p_to) * 0.5
	var y_dir := v / length
	var x_dir := Vector3.RIGHT
	var z_dir := x_dir.cross(y_dir).normalized()
	x_dir = y_dir.cross(z_dir).normalized()
	var xf := Transform3D(Basis(x_dir, y_dir, z_dir), mid)
	b.box(key, xf, Vector3(w, length, thick), lo, hi, true)


func _bevel_bar(b: Builder, key: String, xf: Transform3D, sz: Vector3, axis: String, bev: float, lo: Color = AO_LO, hi: Color = AO_HI, bottom: bool = true) -> void:
	var a := clampf(bev, 0.001, minf(sz.x, minf(sz.y, sz.z)) * 0.36)
	if axis == "y":
		b.box(key, xf, Vector3(sz.x - a * 2.0, sz.y, sz.z), lo, hi, bottom)
		b.box(key, xf, Vector3(sz.x, sz.y, sz.z - a * 2.0), lo, hi, bottom)
		var d := sz.y - 0.001
		var diag := sqrt(2.0) * a
		var hx := sz.x * 0.5 - a * 0.52
		var hz := sz.z * 0.5 - a * 0.52
		for sx: float in [-1.0, 1.0]:
			for sz_s: float in [-1.0, 1.0]:
				var ang := atan2(sx, sz_s)
				var cx := Transform3D(Basis(Vector3.UP, ang), Vector3(sx * hx, 0.0, sz_s * hz))
				b.box(key, xf * cx, Vector3(diag, d, diag * 0.68), lo, hi, bottom)
	elif axis == "x":
		b.box(key, xf, Vector3(sz.x, sz.y - a * 2.0, sz.z), lo, hi, bottom)
		b.box(key, xf, Vector3(sz.x, sz.y, sz.z - a * 2.0), lo, hi, bottom)
		var d := sz.x - 0.001
		var diag := sqrt(2.0) * a
		var hy := sz.y * 0.5 - a * 0.52
		var hz := sz.z * 0.5 - a * 0.52
		for sy: float in [-1.0, 1.0]:
			for sz_s: float in [-1.0, 1.0]:
				var ang := atan2(sy, sz_s)
				var cx := Transform3D(Basis(Vector3.RIGHT, -ang), Vector3(0.0, sy * hy, sz_s * hz))
				b.box(key, xf * cx, Vector3(d, diag, diag * 0.68), lo, hi, bottom)
	else:
		b.box(key, xf, Vector3(sz.x - a * 2.0, sz.y, sz.z), lo, hi, bottom)
		b.box(key, xf, Vector3(sz.x, sz.y - a * 2.0, sz.z), lo, hi, bottom)
		var d := sz.z - 0.001
		var diag := sqrt(2.0) * a
		var hx := sz.x * 0.5 - a * 0.52
		var hy := sz.y * 0.5 - a * 0.52
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var ang := atan2(sx, sy)
				var cx := Transform3D(Basis(Vector3.BACK, -ang), Vector3(sx * hx, sy * hy, 0.0))
				b.box(key, xf * cx, Vector3(diag, diag * 0.68, d), lo, hi, bottom)


func _glass_slab(bg: Builder, xf: Transform3D, sz: Vector3, edge_front: bool = false, edge_sides: bool = false) -> void:
	bg.box("glass_pane", xf, sz, Color.WHITE, Color.WHITE, true)
	if edge_front and sz.x > 0.02 and sz.z > 0.02:
		var et := 0.004
		var e_xf := xf * Transform3D(Basis(), Vector3(0.0, 0.0, sz.z * 0.5 + et * 0.5))
		bg.box("glass_edge", e_xf, Vector3(sz.x, sz.y, et), Color.WHITE, Color.WHITE, true)
	if edge_sides and sz.z > 0.02 and sz.x > 0.02:
		var et := 0.004
		for s: float in [-1.0, 1.0]:
			var e_xf := xf * Transform3D(Basis(), Vector3(s * (sz.x * 0.5 + et * 0.5), 0.0, 0.0))
			bg.box("glass_edge", e_xf, Vector3(et, sz.y, sz.z), Color.WHITE, Color.WHITE, true)


func _build(root: Node3D) -> void:
	var mats: Dictionary = _materials()
	var bs := Builder.new()
	bs.mats = mats
	var bg := Builder.new()
	bg.mats = mats

	var w := cabinet_width
	var d := cabinet_depth
	var h := cabinet_height
	var hw := w * 0.5
	var hd := d * 0.5

	# Profile dimensions (1 u = 1 m)
	var col_t := 0.028
	var col_bev := 0.007
	var cap_t := 0.032
	var cap_bev := 0.0085
	var rail_t := 0.026
	var div_w := 0.018

	# Asymmetric split: left bay ~0.44 u, right bay ~0.28 u
	var x_div := -hw + w * (0.44 / 0.72)
	var x_div_l := x_div - div_w * 0.5
	var x_div_r := x_div + div_w * 0.5

	var x_in_l := -hw + col_t
	var x_in_r := hw - col_t
	var z_in_b := -hd + col_t
	var z_in_f := hd - col_t

	# Shelf Y levels
	var sy := h / 1.02
	var y_bot := 0.030 * sy
	var y_sub := 0.195 * sy
	var y_mid := 0.360 * sy
	var y_top := 0.720 * sy
	var y_roof := h - 0.020 * sy

	# 1. Outer frame: 4 rounded vertical posts, 8 outer horizontal rails, 8 dark glossy chrome corner caps, rear frame & wall brackets
	_build_frame(bs, hw, hd, h, col_t, col_bev, cap_t, cap_bev, rail_t, x_div, div_w, y_bot, y_mid, y_top, y_roof)

	# 2. Back ALU panel (framed nicely on rear), bottom/mid ALU decks, roof ribbed ceiling
	_build_panels_and_decks(bs, hw, hd, h, col_t, x_in_l, x_in_r, z_in_b, z_in_f, x_div, x_div_l, x_div_r, y_bot, y_mid, y_top, y_roof)

	# 3. Glass shelves & side/divider glass panels
	_build_cabinet_glass(bs, bg, hw, hd, col_t, x_in_l, x_in_r, z_in_b, z_in_f, x_div, x_div_l, x_div_r, y_bot, y_sub, y_mid, y_top, y_roof)

	# 4. Lower-left hinged aluminum & glass door (door_open_deg = 22 deg, 2 hinges on right)
	_build_door(bs, bg, x_in_l, x_div_l, hd, y_bot, y_mid)

	# 5. Interior classroom props: chalk boxes, dark walnut speaker + wire, lined document stacks, notebook
	_build_interior_props(bs, x_in_l, x_in_r, x_div_l, x_div_r, z_in_b, z_in_f, y_bot, y_mid, y_top)

	# 6. Top awards (when show_top_awards == true): Golden Trophy + 15 deg Leaning Certificate
	if show_top_awards:
		_build_trophy(bs, Vector3(-hw + w * 0.285, h, 0.005))
		_build_certificate(bs, Vector3(hw - w * 0.265, h, 0.032))

	root.add_child(bs.commit("CabinetSolid", true))
	root.add_child(bg.commit("CabinetGlass", false))


func _build_frame(
	bs: Builder, hw: float, hd: float, h: float,
	col_t: float, col_bev: float, cap_t: float, cap_bev: float, rail_t: float,
	x_div: float, div_w: float, y_bot: float, y_mid: float, y_top: float, y_roof: float
) -> void:
	var post_x := hw - col_t * 0.5
	var post_z := hd - col_t * 0.5
	var post_h := h - cap_t * 2.0 + 0.004
	var post_cy := h * 0.5

	# 4 rounded corner vertical columns
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p_xf := Transform3D(Basis(), Vector3(sx * post_x, post_cy, sz * post_z))
			_bevel_bar(bs, "alu_frame", p_xf, Vector3(col_t, post_h, col_t), "y", col_bev, AO_LO, AO_HI, true)

	# 8 rounded horizontal outer rails (bottom >= 0.002 so min_y >= 0.0)
	var span_x := (hw - cap_t) * 2.0 + 0.004
	var span_z := (hd - cap_t) * 2.0 + 0.004
	var rail_y_bot := rail_t * 0.5 + 0.0025
	var rail_y_top := h - rail_t * 0.5 - 0.002
	for ry: float in [rail_y_bot, rail_y_top]:
		var lo := AO_LO if ry < h * 0.5 else AO_MID
		for sz: float in [-1.0, 1.0]:
			var rx_xf := Transform3D(Basis(), Vector3(0.0, ry, sz * post_z))
			_bevel_bar(bs, "alu_frame", rx_xf, Vector3(span_x, rail_t, rail_t), "x", col_bev * 0.80, lo, AO_HI, true)
		for sx: float in [-1.0, 1.0]:
			var rz_xf := Transform3D(Basis(), Vector3(sx * post_x, ry, 0.0))
			_bevel_bar(bs, "alu_frame", rz_xf, Vector3(rail_t, rail_t, span_z), "z", col_bev * 0.80, lo, AO_HI, true)

	# 8 dark glossy chrome corner bracket caps (4 bottom y=0..cap_t, 4 roof y=h-cap_t..h)
	var cap_x := hw - cap_t * 0.5
	var cap_z := hd - cap_t * 0.5
	for sy: float in [0.0, 1.0]:
		var cap_y := cap_t * 0.5 if sy < 0.5 else (h - cap_t * 0.5)
		var lo := Color(0.76, 0.80, 0.88) if sy < 0.5 else Color(0.88, 0.91, 0.96)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var c_xf := Transform3D(Basis(), Vector3(sx * cap_x, cap_y, sz * cap_z))
				_bevel_bar(bs, "chrome", c_xf, Vector3(cap_t, cap_t, cap_t), "y", cap_bev, lo, AO_HI, true)

	# Mid horizontal front bar (y_mid)
	var x_in_l := -hw + col_t - 0.002
	var x_in_r := hw - col_t + 0.002
	var z_f_in := hd - 0.020
	var z_f_out := hd - 0.001
	_box_mm(bs, "alu_frame", Vector3(x_in_l, y_mid - 0.017, z_f_in), Vector3(x_in_r, y_mid + 0.017, z_f_out), AO_MID, AO_HI, true)

	# Mid horizontal side & rear rails
	for sx: float in [-1.0, 1.0]:
		var px0 := -hw + 0.003 if sx < 0.0 else hw - 0.017
		var px1 := px0 + 0.014
		_box_mm(bs, "alu_frame", Vector3(px0, y_mid - 0.010, -hd + col_t - 0.002), Vector3(px1, y_mid + 0.010, hd - col_t + 0.002), AO_MID, AO_HI, true)
	# Rear horizontal mid & top braces (visible on 360 back view!)
	_box_mm(bs, "alu_frame", Vector3(x_in_l, y_mid - 0.014, -hd + 0.001), Vector3(x_in_r, y_mid + 0.014, -hd + 0.022), AO_LO, AO_HI, true)
	_box_mm(bs, "alu_frame", Vector3(x_in_l, y_top - 0.010, -hd + 0.001), Vector3(x_in_r, y_top + 0.010, -hd + 0.019), AO_LO, AO_MID, true)

	# Vertical asymmetric divider mullions (front + back)
	_box_mm(bs, "alu_frame", Vector3(x_div - div_w * 0.5, y_bot - 0.004, hd - 0.022), Vector3(x_div + div_w * 0.5, y_mid - 0.015, hd - 0.002), AO_LO, AO_HI, true)
	var udiv_w := div_w * 0.78
	_box_mm(bs, "alu_frame", Vector3(x_div - udiv_w * 0.5, y_mid + 0.015, hd - 0.018), Vector3(x_div + udiv_w * 0.5, y_roof + 0.002, hd - 0.003), AO_MID, AO_HI, true)
	# Rear vertical divider brace protruding slightly behind back ALU panel for crisp back view
	_box_mm(bs, "alu_frame", Vector3(x_div - udiv_w * 0.5, y_bot - 0.002, -hd + 0.001), Vector3(x_div + udiv_w * 0.5, y_roof + 0.002, -hd + 0.028), AO_LO, AO_HI, true)

	# Two small steel wall-mount brackets at upper rear corners (matches classroom wall mounting in IMG_5215)
	for sx: float in [-1.0, 1.0]:
		var bx := sx * (hw - 0.062)
		_box_mm(bs, "metal_dark", Vector3(bx - 0.014, h - 0.062, -hd - 0.002), Vector3(bx + 0.014, h - 0.032, -hd + 0.008), AO_LO, AO_HI, true)
		_box_mm(bs, "chrome", Vector3(bx - 0.004, h - 0.049, -hd - 0.004), Vector3(bx + 0.004, h - 0.041, -hd - 0.001), AO_MID, AO_HI, true)


func _build_panels_and_decks(
	bs: Builder, hw: float, hd: float, h: float, col_t: float,
	x_in_l: float, x_in_r: float, z_in_b: float, z_in_f: float,
	x_div: float, x_div_l: float, x_div_r: float,
	y_bot: float, y_mid: float, y_top: float, y_roof: float
) -> void:
	# Back white-silver ALU panel inset cleanly behind rear frame rails (z in [-hd+0.015 .. -hd+0.023])
	_box_mm(bs, "alu_panel", Vector3(-hw + 0.018, 0.018, -hd + 0.015), Vector3(hw - 0.018, h - 0.018, -hd + 0.023), AO_LO, AO_HI, true)

	# Bottom ALU floor deck (y_bot, visible from below)
	_box_mm(bs, "alu_panel", Vector3(-hw + 0.014, 0.008, -hd + 0.014), Vector3(hw - 0.014, y_bot - 0.006, hd - 0.014), AO_LO, AO_MID, true)

	# Mid ALU deck at y_mid
	_box_mm(bs, "alu_panel", Vector3(x_in_l - 0.010, y_mid - 0.012, z_in_b - 0.006), Vector3(x_in_r + 0.010, y_mid + 0.006, z_in_f + 0.006), AO_LO, AO_HI, true)

	# Roof top ALU plate + underside parallel aluminum ceiling ribs running along X (IMG_5216 looking up!)
	_box_mm(bs, "alu_panel", Vector3(-hw + 0.014, y_roof + 0.003, -hd + 0.014), Vector3(hw - 0.014, h - 0.004, hd - 0.014), AO_MID, AO_HI, true)
	# Recessed dark shadow groove backing under roof so ribs read crisply from below
	_box_mm(bs, "metal_dark", Vector3(x_in_l - 0.004, y_roof + 0.001, z_in_b + 0.004), Vector3(x_in_r + 0.004, y_roof + 0.004, z_in_f - 0.004), AO_LO, AO_LO, true)
	var rib_count := 5
	var rib_span := (z_in_f - z_in_b) - 0.028
	for i in rib_count:
		var f := (float(i) + 0.5) / float(rib_count)
		var rz := z_in_b + 0.014 + f * rib_span
		_box_mm(bs, "alu_frame", Vector3(x_in_l - 0.006, y_roof - 0.004, rz - 0.011), Vector3(x_in_r + 0.006, y_roof + 0.002, rz + 0.011), AO_LO, AO_HI, true)

	# Small aluminum shelf brackets under upper glass shelf at y_top
	for sx_p: float in [x_in_l + 0.002, x_in_r - 0.012]:
		_box_mm(bs, "alu_frame", Vector3(sx_p, y_top - 0.010, z_in_b + 0.01), Vector3(sx_p + 0.010, y_top - 0.002, z_in_f - 0.01), AO_LO, AO_MID, true)
	_box_mm(bs, "alu_frame", Vector3(x_div_l - 0.005, y_top - 0.010, z_in_b + 0.02), Vector3(x_div_r + 0.005, y_top - 0.002, z_in_f - 0.02), AO_LO, AO_MID, true)


func _build_cabinet_glass(
	bs: Builder, bg: Builder, hw: float, hd: float, col_t: float,
	x_in_l: float, x_in_r: float, z_in_b: float, z_in_f: float,
	x_div: float, x_div_l: float, x_div_r: float,
	y_bot: float, y_sub: float, y_mid: float, y_top: float, y_roof: float
) -> void:
	var gt := 0.006
	var glass_span_z := (hd - col_t) * 2.0 + 0.006

	# Left & right side translucent glass panels
	var side_h := (y_roof - y_bot) - 0.004
	var side_cy := (y_roof + y_bot) * 0.5
	for sx: float in [-1.0, 1.0]:
		var gx := sx * (hw - 0.012)
		_glass_slab(bg, Transform3D(Basis(), Vector3(gx, side_cy, 0.0)), Vector3(gt, side_h, glass_span_z), false, false)

	var z_shelf_c := -0.002
	var shelf_d := glass_span_z - 0.014
	var w_left := (x_div_l - x_in_l) - 0.004
	var cx_left := (x_in_l + x_div_l) * 0.5
	var w_right := (x_in_r - x_div_r) - 0.004
	var cx_right := (x_div_r + x_in_r) * 0.5

	# Bottom glass plates sitting just over bottom ALU deck
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_left, y_bot - 0.001, z_shelf_c)), Vector3(w_left, gt, shelf_d), true, false)
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_right, y_bot - 0.001, z_shelf_c)), Vector3(w_right, gt, shelf_d), true, false)

	# Lower intermediate glass shelf (y_sub ~ 0.195 u)
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_left, y_sub, z_shelf_c)), Vector3(w_left, gt, shelf_d), true, false)
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_right, y_sub, z_shelf_c)), Vector3(w_right, gt, shelf_d), true, false)

	# Upper glass shelf (y_top ~ 0.72 u)
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_left, y_top, z_shelf_c)), Vector3(w_left, gt, shelf_d), true, false)
	_glass_slab(bg, Transform3D(Basis(), Vector3(cx_right, y_top, z_shelf_c)), Vector3(w_right, gt, shelf_d), true, false)

	# Vertical glass divider between left & right bays
	var up_h := (y_roof - y_mid) - 0.018
	_glass_slab(bg, Transform3D(Basis(), Vector3(x_div, (y_mid + y_roof) * 0.5, z_shelf_c)), Vector3(gt, up_h, shelf_d - 0.016), false, false)
	var lo_h := (y_mid - y_bot) - 0.024
	_glass_slab(bg, Transform3D(Basis(), Vector3(x_div, (y_bot + y_mid) * 0.5, z_shelf_c)), Vector3(gt, lo_h, shelf_d - 0.016), false, false)

	# Small chrome shelf clip pins holding y_sub glass shelf
	for sx_pin: float in [x_in_l + 0.004, x_div_l - 0.004, x_div_r + 0.004, x_in_r - 0.004]:
		for sz_pin: float in [z_in_b + 0.04, z_in_f - 0.04]:
			_box_mm(bs, "chrome", Vector3(sx_pin - 0.004, y_sub - 0.008, sz_pin - 0.005), Vector3(sx_pin + 0.004, y_sub - 0.003, sz_pin + 0.005), AO_LO, AO_HI, true)


func _build_door(bs: Builder, bg: Builder, x_in_l: float, x_div_l: float, hd: float, y_bot: float, y_mid: float) -> void:
	var gap := 0.0025
	var door_w := (x_div_l - x_in_l) - gap * 2.0
	var y_d_bot := y_bot - 0.004 + gap
	var y_d_top := y_mid - 0.017 - gap
	var door_h := y_d_top - y_d_bot
	var door_t := 0.018
	var stile := 0.034

	# Hinge axis at right front edge of the door (+door_open_deg around +Y swings left edge to +Z)
	var hinge_x := x_div_l - gap
	var hinge_z := hd - 0.001
	var door_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(door_open_deg)), Vector3(hinge_x, 0.0, hinge_z))

	# 2 hinges on the right side
	for hy: float in [y_d_bot + door_h * 0.20, y_d_bot + door_h * 0.80]:
		var h_xf := Transform3D(Basis(), Vector3(hinge_x + 0.001, hy - 0.013, hinge_z))
		bs.prism("chrome", h_xf, 8, 0.0048, 0.0048, 0.026, AO_LO, AO_HI, true)
		_box_xf(bs, "chrome", door_xf, Vector3(-0.016, hy - 0.012, -0.006), Vector3(0.002, hy + 0.012, 0.001), AO_LO, AO_HI, true)

	# Door frame: wide aluminum stiles & rails
	_box_xf(bs, "alu_frame", door_xf, Vector3(-stile, y_d_bot, -door_t), Vector3(0.0, y_d_top, 0.0), AO_LO, AO_HI, true)
	_box_xf(bs, "alu_frame", door_xf, Vector3(-door_w, y_d_bot, -door_t), Vector3(-door_w + stile, y_d_top, 0.0), AO_LO, AO_HI, true)
	_box_xf(bs, "alu_frame", door_xf, Vector3(-door_w + stile - 0.001, y_d_bot, -door_t + 0.0005), Vector3(-stile + 0.001, y_d_bot + stile, -0.0005), AO_LO, AO_HI, true)
	_box_xf(bs, "alu_frame", door_xf, Vector3(-door_w + stile - 0.001, y_d_top - stile, -door_t + 0.0005), Vector3(-stile + 0.001, y_d_top, -0.0005), AO_MID, AO_HI, true)

	# Thin dark rubber gasket trim along inner window rebate so glass opening pops cleanly
	var gk := 0.003
	_box_xf(bs, "metal_dark", door_xf, Vector3(-door_w + stile, y_d_bot + stile, -door_t + 0.003), Vector3(-door_w + stile + gk, y_d_top - stile, -0.003), AO_LO, AO_MID, true)
	_box_xf(bs, "metal_dark", door_xf, Vector3(-stile - gk, y_d_bot + stile, -door_t + 0.003), Vector3(-stile, y_d_top - stile, -0.003), AO_LO, AO_MID, true)
	_box_xf(bs, "metal_dark", door_xf, Vector3(-door_w + stile + gk, y_d_bot + stile, -door_t + 0.003), Vector3(-stile - gk, y_d_bot + stile + gk, -0.003), AO_LO, AO_MID, true)
	_box_xf(bs, "metal_dark", door_xf, Vector3(-door_w + stile + gk, y_d_top - stile - gk, -door_t + 0.003), Vector3(-stile - gk, y_d_top - stile, -0.003), AO_LO, AO_MID, true)

	# Door inner glass pane
	var g_w := door_w - stile * 2.0
	var g_h := door_h - stile * 2.0
	var g_xf := door_xf * Transform3D(Basis(), Vector3(-door_w * 0.5, (y_d_bot + y_d_top) * 0.5, -door_t * 0.5))
	_glass_slab(bg, g_xf, Vector3(g_w, g_h, 0.005), false, false)

	# Vertical rectangular silver/chrome door handle (front + inner face, on left stile)
	var hx_c := -door_w + stile * 0.50
	var hy_mid := (y_d_bot + y_d_top) * 0.5 + 0.012
	var handle_h := 0.092
	for sy_off: float in [-handle_h * 0.36, handle_h * 0.36]:
		_box_xf(bs, "metal_dark", door_xf, Vector3(hx_c - 0.006, hy_mid + sy_off - 0.005, 0.0), Vector3(hx_c + 0.006, hy_mid + sy_off + 0.005, 0.009), AO_LO, AO_HI, true)
	_box_xf(bs, "chrome", door_xf, Vector3(hx_c - 0.009, hy_mid - handle_h * 0.5, 0.009), Vector3(hx_c + 0.009, hy_mid + handle_h * 0.5, 0.020), AO_MID, AO_HI, true)
	for sy_off: float in [-handle_h * 0.36, handle_h * 0.36]:
		_box_xf(bs, "metal_dark", door_xf, Vector3(hx_c - 0.006, hy_mid + sy_off - 0.005, -door_t - 0.008), Vector3(hx_c + 0.006, hy_mid + sy_off + 0.005, -door_t), AO_LO, AO_HI, true)
	_box_xf(bs, "chrome", door_xf, Vector3(hx_c - 0.008, hy_mid - handle_h * 0.5, -door_t - 0.017), Vector3(hx_c + 0.008, hy_mid + handle_h * 0.5, -door_t - 0.008), AO_LO, AO_HI, true)

	# Small round chrome cam lock near bottom-left of door + rear latch tongue
	var lock_y := y_d_bot + 0.036
	var lock_front_xf := door_xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(hx_c, lock_y, -0.001))
	bs.prism("chrome", lock_front_xf, 10, 0.0115, 0.0105, 0.006, AO_LO, AO_HI, true)
	_box_xf(bs, "ink_dark", door_xf, Vector3(hx_c - 0.0015, lock_y - 0.004, 0.004), Vector3(hx_c + 0.0015, lock_y + 0.004, 0.0065), AO_LO, AO_LO, true)
	var lock_back_xf := door_xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-90.0)), Vector3(hx_c, lock_y, -door_t + 0.001))
	bs.prism("chrome", lock_back_xf, 10, 0.009, 0.008, 0.010, AO_LO, AO_MID, true)
	_box_xf(bs, "metal_dark", door_xf, Vector3(hx_c - 0.018, lock_y - 0.004, -door_t - 0.013), Vector3(hx_c + 0.004, lock_y + 0.004, -door_t - 0.009), AO_LO, AO_HI, true)


func _build_interior_props(
	bs: Builder, x_in_l: float, x_in_r: float, x_div_l: float, x_div_r: float,
	z_in_b: float, z_in_f: float, y_bot: float, y_mid: float, y_top: float
) -> void:
	# 1. Lower-left bay floor: white document stack with subtle ink rule lines
	var doc_bot_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(-8.0)), Vector3((x_in_l + x_div_l) * 0.5 + 0.03, y_bot + 0.002, 0.02))
	_box_xf(bs, "paper_white", doc_bot_xf, Vector3(-0.10, 0.0, -0.09), Vector3(0.10, 0.012, 0.09), AO_LO, AO_HI, true)
	_box_xf(bs, "ink_dark", doc_bot_xf, Vector3(-0.06, 0.012, -0.04), Vector3(0.06, 0.0132, -0.032), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", doc_bot_xf, Vector3(-0.07, 0.012, -0.01), Vector3(0.05, 0.0132, -0.002), AO_LO, AO_MID, true)

	# 2. Mid-left bay (y_mid + 0.006): dark walnut speaker box + compact audio wire + white document stack
	var deck_y := y_mid + 0.006
	var spk_w := 0.135
	var spk_h := 0.195
	var spk_d := 0.130
	var spk_x := x_in_l + 0.088
	var spk_z := z_in_b + 0.088
	var spk_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(5.0)), Vector3(spk_x, deck_y, spk_z))
	# Walnut speaker main body & protruding wood bezel rim
	_box_xf(bs, "speaker_wood", spk_xf, Vector3(-spk_w * 0.5, 0.0, -spk_d * 0.5), Vector3(spk_w * 0.5, spk_h, spk_d * 0.5 - 0.008), AO_LO, AO_HI, true)
	# Front wood bezel border around grille
	var bz := 0.010
	_box_xf(bs, "speaker_wood", spk_xf, Vector3(-spk_w * 0.5, 0.0, spk_d * 0.5 - 0.008), Vector3(-spk_w * 0.5 + bz, spk_h, spk_d * 0.5), AO_LO, AO_HI, true)
	_box_xf(bs, "speaker_wood", spk_xf, Vector3(spk_w * 0.5 - bz, 0.0, spk_d * 0.5 - 0.008), Vector3(spk_w * 0.5, spk_h, spk_d * 0.5), AO_LO, AO_HI, true)
	_box_xf(bs, "speaker_wood", spk_xf, Vector3(-spk_w * 0.5 + bz - 0.001, 0.0, spk_d * 0.5 - 0.008), Vector3(spk_w * 0.5 - bz + 0.001, bz, spk_d * 0.5), AO_LO, AO_MID, true)
	_box_xf(bs, "speaker_wood", spk_xf, Vector3(-spk_w * 0.5 + bz - 0.001, spk_h - bz, spk_d * 0.5 - 0.008), Vector3(spk_w * 0.5 - bz + 0.001, spk_h, spk_d * 0.5), AO_MID, AO_HI, true)
	# Dark acoustic grille cloth inset
	_box_xf(bs, "speaker_grille", spk_xf, Vector3(-spk_w * 0.5 + bz, bz, spk_d * 0.5 - 0.009), Vector3(spk_w * 0.5 - bz, spk_h - bz, spk_d * 0.5 - 0.003), AO_LO, AO_HI, true)
	# Metallic speaker badge
	_box_xf(bs, "chrome", spk_xf, Vector3(-0.014, 0.016, spk_d * 0.5 - 0.003), Vector3(0.014, 0.022, spk_d * 0.5), AO_MID, AO_HI, true)
	# Neat speaker cable loop running from side-back onto deck (IMG_5216)
	_strut(bs, "metal_dark", Vector3(spk_x + 0.055, deck_y + 0.055, spk_z + 0.03), Vector3(spk_x + 0.072, deck_y + 0.004, spk_z + 0.065), 0.005, 0.005, AO_LO, AO_MID)
	_strut(bs, "metal_dark", Vector3(spk_x + 0.072, deck_y + 0.004, spk_z + 0.065), Vector3(spk_x + 0.030, deck_y + 0.004, spk_z + 0.110), 0.005, 0.005, AO_LO, AO_MID)

	# White document stack next to speaker (with printed rule lines so it reads crisply)
	var d1_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(14.0)), Vector3(x_div_l - 0.108, deck_y, 0.025))
	_box_xf(bs, "paper_white", d1_xf, Vector3(-0.095, 0.0, -0.095), Vector3(0.095, 0.010, 0.095), AO_LO, AO_HI, true)
	var d2_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(8.0)) * Basis(Vector3.BACK, deg_to_rad(6.0)), Vector3(x_div_l - 0.122, deck_y + 0.012, 0.032))
	_box_xf(bs, "paper_white", d2_xf, Vector3(-0.085, 0.0, -0.088), Vector3(0.085, 0.008, 0.088), AO_MID, AO_HI, true)
	_box_xf(bs, "ink_dark", d2_xf, Vector3(-0.055, 0.008, -0.045), Vector3(0.055, 0.0092, -0.038), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", d2_xf, Vector3(-0.055, 0.008, -0.020), Vector3(0.045, 0.0092, -0.013), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", d2_xf, Vector3(-0.055, 0.008, 0.005), Vector3(0.050, 0.0092, 0.012), AO_LO, AO_MID, true)

	# 3. Mid-right bay (y_mid + 0.006): stack of 4 chalk boxes (red, orange, cream-orange) near front edge
	var chk_w := 0.096
	var chk_h := 0.028
	var chk_d := 0.072
	var chk_x := (x_div_r + x_in_r) * 0.5 + 0.012
	var chk_z := z_in_f - 0.056
	var chalk_stack := [
		{"mat": "chalk_cream", "yaw": 1.5, "dx": 0.0, "dz": 0.0},
		{"mat": "chalk_orange", "yaw": -2.0, "dx": -0.002, "dz": 0.002},
		{"mat": "chalk_cream", "yaw": 2.5, "dx": 0.001, "dz": -0.001},
		{"mat": "chalk_red", "yaw": -1.0, "dx": 0.006, "dz": -0.012},
	]
	for idx in chalk_stack.size():
		var item: Dictionary = chalk_stack[idx]
		var cy := deck_y + float(idx) * chk_h
		var cxf := Transform3D(Basis(Vector3.UP, deg_to_rad(float(item["yaw"]))), Vector3(chk_x + float(item["dx"]), cy, chk_z + float(item["dz"])))
		_box_xf(bs, String(item["mat"]), cxf, Vector3(-chk_w * 0.5, 0.0, -chk_d * 0.5), Vector3(chk_w * 0.5, chk_h - 0.001, chk_d * 0.5), AO_LO, AO_HI, true)
		# Crisp front white band & emblem
		_box_xf(bs, "paper_white", cxf, Vector3(-0.022, 0.004, chk_d * 0.5 - 0.001), Vector3(0.022, chk_h - 0.005, chk_d * 0.5 + 0.0015), AO_MID, AO_HI, true)
		var dot_mat := "chalk_red" if String(item["mat"]) != "chalk_red" else "chalk_orange"
		_box_xf(bs, dot_mat, cxf, Vector3(-0.006, 0.008, chk_d * 0.5 + 0.001), Vector3(0.006, chk_h - 0.009, chk_d * 0.5 + 0.0025), AO_HI, AO_HI, true)
		# Subtle white box-end side stripe
		_box_xf(bs, "paper_white", cxf, Vector3(-chk_w * 0.5 - 0.001, 0.006, -0.016), Vector3(-chk_w * 0.5 + 0.001, chk_h - 0.007, 0.016), AO_MID, AO_HI, true)

	# 4. Top glass shelf (y_top + 0.003): left white paper sheaf + right thin folder/notebook
	var top_y := y_top + 0.003
	var t_doc_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(-4.0)), Vector3((x_in_l + x_div_l) * 0.5 + 0.02, top_y, 0.01))
	_box_xf(bs, "paper_white", t_doc_xf, Vector3(-0.115, 0.0, -0.095), Vector3(0.115, 0.012, 0.095), AO_LO, AO_HI, true)
	var t_top_flap := Transform3D(Basis(Vector3.UP, deg_to_rad(3.0)) * Basis(Vector3.BACK, deg_to_rad(5.0)), Vector3((x_in_l + x_div_l) * 0.5 + 0.04, top_y + 0.011, 0.015))
	_box_xf(bs, "paper_white", t_top_flap, Vector3(-0.08, 0.0, -0.085), Vector3(0.08, 0.005, 0.085), AO_MID, AO_HI, true)
	_box_xf(bs, "ink_dark", t_top_flap, Vector3(-0.05, 0.005, -0.04), Vector3(0.05, 0.006, -0.032), AO_LO, AO_MID, true)

	var nb_xf := Transform3D(Basis(Vector3.UP, deg_to_rad(6.0)), Vector3((x_div_r + x_in_r) * 0.5, top_y, 0.01))
	_box_xf(bs, "folder_blue", nb_xf, Vector3(-0.075, 0.0, -0.095), Vector3(0.075, 0.009, 0.095), AO_LO, AO_HI, true)


func _build_trophy(bs: Builder, origin: Vector3) -> void:
	# Total height ~ 0.32 u on black square base (IMG_5216 top-left)
	var xf := Transform3D(Basis(), origin)

	# 1. Stepped black square base (y = 0.000 .. 0.080)
	_box_xf(bs, "trophy_base", xf, Vector3(-0.056, 0.000, -0.056), Vector3(0.056, 0.020, 0.056), AO_LO, AO_MID, true)
	_box_xf(bs, "trophy_base", xf, Vector3(-0.048, 0.020, -0.048), Vector3(0.048, 0.072, 0.048), AO_LO, AO_HI, true)
	_box_xf(bs, "trophy_base", xf, Vector3(-0.052, 0.072, -0.052), Vector3(0.052, 0.080, 0.052), AO_MID, AO_HI, true)
	_box_xf(bs, "gold_shiny", xf, Vector3(-0.028, 0.032, 0.047), Vector3(0.028, 0.056, 0.050), AO_MID, AO_HI, true)

	# 2. Shiny gold trophy stem & flared chalice cup (16 sides for smooth gleam, y = 0.080 .. 0.320)
	var segments := [
		[0.080, 0.018, 0.038, 0.026],
		[0.098, 0.020, 0.024, 0.015],
		[0.118, 0.016, 0.015, 0.024],
		[0.134, 0.022, 0.024, 0.016],
		[0.156, 0.055, 0.018, 0.046],
		[0.211, 0.072, 0.046, 0.068],
		[0.283, 0.020, 0.068, 0.074],
		[0.303, 0.017, 0.074, 0.069],
	]
	for seg in segments:
		var sy: float = seg[0]
		var sh: float = seg[1]
		var r0: float = seg[2]
		var r1: float = seg[3]
		var s_xf := xf * Transform3D(Basis(), Vector3(0.0, sy, 0.0))
		bs.prism("gold_shiny", s_xf, 16, r0, r1, sh, AO_LO, AO_HI, true)

	# Dark recessed cup interior disk recessed INSIDE the top rim (top <= 0.312 < 0.320!)
	var inner_xf := xf * Transform3D(Basis(), Vector3(0.0, 0.296, 0.0))
	bs.prism("gold_dark", inner_xf, 16, 0.058, 0.058, 0.015, AO_LO, AO_MID, true)

	# 3. Graceful curved gold handles (left & right ears via 3-segment arc struts)
	for sx: float in [-1.0, 1.0]:
		var p0 := origin + Vector3(sx * 0.058, 0.268, 0.0)
		var p1 := origin + Vector3(sx * 0.088, 0.270, 0.0)
		var p2 := origin + Vector3(sx * 0.090, 0.220, 0.0)
		var p3 := origin + Vector3(sx * 0.074, 0.178, 0.0)
		var p4 := origin + Vector3(sx * 0.032, 0.176, 0.0)
		_strut(bs, "gold_shiny", p0, p1, 0.008, 0.008, AO_MID, AO_HI)
		_strut(bs, "gold_shiny", p1, p2, 0.008, 0.008, AO_MID, AO_HI)
		_strut(bs, "gold_shiny", p2, p3, 0.008, 0.008, AO_LO, AO_MID)
		_strut(bs, "gold_shiny", p3, p4, 0.008, 0.008, AO_LO, AO_MID)

	# 4. Blue & Red-White trailing ribbons tied on both sides of cup stem (2-segment gentle drape)
	for sx: float in [-1.0, 1.0]:
		# Blue outer ribbon
		var b0 := origin + Vector3(sx * 0.054, 0.252, 0.010)
		var b1 := origin + Vector3(sx * 0.068, 0.165, 0.016)
		var b2 := origin + Vector3(sx * 0.074, 0.078, 0.012)
		_strut(bs, "ribbon_blue", b0, b1, 0.016, 0.004, AO_MID, AO_HI)
		_strut(bs, "ribbon_blue", b1, b2, 0.016, 0.004, AO_LO, AO_MID)
		# Red inner ribbon
		var r0 := origin + Vector3(sx * 0.044, 0.246, 0.018)
		var r1 := origin + Vector3(sx * 0.056, 0.162, 0.022)
		var r2 := origin + Vector3(sx * 0.058, 0.088, 0.020)
		_strut(bs, "ribbon_red", r0, r1, 0.013, 0.004, AO_MID, AO_HI)
		_strut(bs, "ribbon_red", r1, r2, 0.013, 0.004, AO_LO, AO_MID)
		# White accent ribbon behind blue
		var w0 := origin + Vector3(sx * 0.060, 0.242, -0.004)
		var w1 := origin + Vector3(sx * 0.076, 0.155, -0.008)
		var w2 := origin + Vector3(sx * 0.082, 0.095, -0.006)
		_strut(bs, "paper_white", w0, w1, 0.010, 0.003, AO_MID, AO_HI)
		_strut(bs, "paper_white", w1, w2, 0.010, 0.003, AO_LO, AO_MID)


func _build_certificate(bs: Builder, origin: Vector3) -> void:
	# Golden-framed Certificate of Merit (~0.34 x 0.25 u), leaning back 15 deg (IMG_5216 top-right)
	var cw := 0.34
	var ch := 0.25
	var cd := 0.018
	var rim := 0.020
	var tilt := deg_to_rad(-15.0)
	var xf := Transform3D(Basis(Vector3.RIGHT, tilt), origin)

	# 1. Rear cardboard backing panel (z in [-cd, -0.007])
	_box_xf(bs, "cardboard", xf, Vector3(-cw * 0.5 + 0.008, 0.008, -cd), Vector3(cw * 0.5 - 0.008, ch - 0.008, -0.007), AO_LO, AO_MID, true)

	# Rear easel support leg strictly BEHIND the back face (never pierces front paper!)
	var p_attach := xf * Vector3(0.0, 0.155, -cd - 0.002)
	var p_foot := Vector3(origin.x, origin.y + 0.002, origin.z - 0.102)
	_strut(bs, "cardboard", p_foot, p_attach, 0.036, 0.009, AO_LO, AO_MID)
	# Small easel hinge bracket at back attachment
	_box_xf(bs, "metal_dark", xf, Vector3(-0.020, 0.145, -cd - 0.004), Vector3(0.020, 0.165, -cd + 0.001), AO_LO, AO_MID, true)

	# 2. Gold frame outer perimeter (4 beveled bars)
	var hw := cw * 0.5
	_box_xf(bs, "cert_gold", xf, Vector3(-hw, 0.0, -cd), Vector3(-hw + rim, ch, 0.0), AO_LO, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(hw - rim, 0.0, -cd), Vector3(hw, ch, 0.0), AO_LO, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(-hw + rim - 0.001, 0.0, -cd + 0.0005), Vector3(hw - rim + 0.001, rim, -0.0005), AO_LO, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(-hw + rim - 0.001, ch - rim, -cd + 0.0005), Vector3(hw - rim + 0.001, ch, -0.0005), AO_MID, AO_HI, true)

	# Inner stepped shiny gold lip
	_box_xf(bs, "gold_shiny", xf, Vector3(-hw + rim, rim, -0.006), Vector3(-hw + rim + 0.005, ch - rim, -0.0015), AO_MID, AO_HI, true)
	_box_xf(bs, "gold_shiny", xf, Vector3(hw - rim - 0.005, rim, -0.006), Vector3(hw - rim, ch - rim, -0.0015), AO_MID, AO_HI, true)
	_box_xf(bs, "gold_shiny", xf, Vector3(-hw + rim + 0.004, rim, -0.006), Vector3(hw - rim - 0.004, rim + 0.005, -0.0015), AO_MID, AO_HI, true)
	_box_xf(bs, "gold_shiny", xf, Vector3(-hw + rim + 0.004, ch - rim - 0.005, -0.006), Vector3(hw - rim - 0.004, ch - rim, -0.0015), AO_MID, AO_HI, true)

	# 3. Cream paper face inside frame
	var pw := hw - rim - 0.004
	_box_xf(bs, "cert_paper", xf, Vector3(-pw, rim + 0.004, -0.008), Vector3(pw, ch - rim - 0.004, -0.003), AO_LO, AO_HI, true)

	# 4. Decorative inner gold border frame + corner rosettes on the paper
	var bw := pw - 0.012
	var b_bot := rim + 0.014
	var b_top := ch - rim - 0.014
	_box_xf(bs, "cert_gold", xf, Vector3(-bw, b_bot, -0.0032), Vector3(-bw + 0.005, b_top, -0.0018), AO_MID, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(bw - 0.005, b_bot, -0.0032), Vector3(bw, b_top, -0.0018), AO_MID, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(-bw + 0.004, b_bot, -0.0032), Vector3(bw - 0.004, b_bot + 0.005, -0.0018), AO_MID, AO_HI, true)
	_box_xf(bs, "cert_gold", xf, Vector3(-bw + 0.004, b_top - 0.005, -0.0032), Vector3(bw - 0.004, b_top, -0.0018), AO_MID, AO_HI, true)
	for cx_r: float in [-bw + 0.005, bw - 0.005]:
		for cy_r: float in [b_bot + 0.005, b_top - 0.005]:
			_box_xf(bs, "emblem_red", xf, Vector3(cx_r - 0.004, cy_r - 0.004, -0.0030), Vector3(cx_r + 0.004, cy_r + 0.004, -0.0015), AO_MID, AO_HI, true)

	# 5. National Red Emblem at top center + Gold Star center
	var emb_xf := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0.0, ch - 0.054, -0.003))
	bs.prism("emblem_red", emb_xf, 10, 0.015, 0.015, 0.0020, AO_LO, AO_HI, true)
	var star_xf := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0.0, ch - 0.054, -0.0018))
	bs.prism("gold_shiny", star_xf, 5, 0.0075, 0.0075, 0.0020, AO_HI, AO_HI, true)
	_box_xf(bs, "emblem_red", xf, Vector3(-0.026, ch - 0.060, -0.003), Vector3(-0.013, ch - 0.047, -0.0012), AO_LO, AO_HI, true)
	_box_xf(bs, "emblem_red", xf, Vector3(0.013, ch - 0.060, -0.003), Vector3(0.026, ch - 0.047, -0.0012), AO_LO, AO_HI, true)

	# 6. "GIẤY KHEN" red title stripe + decorative dark text lines + red stamp seal
	_box_xf(bs, "emblem_red", xf, Vector3(-0.056, ch - 0.090, -0.003), Vector3(0.056, ch - 0.078, -0.0015), AO_MID, AO_HI, true)
	_box_xf(bs, "ink_dark", xf, Vector3(-0.084, ch - 0.112, -0.003), Vector3(0.084, ch - 0.106, -0.0018), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", xf, Vector3(-0.072, ch - 0.129, -0.003), Vector3(0.072, ch - 0.123, -0.0018), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", xf, Vector3(-0.054, ch - 0.146, -0.003), Vector3(0.054, ch - 0.140, -0.0018), AO_LO, AO_MID, true)
	_box_xf(bs, "ink_dark", xf, Vector3(-0.038, ch - 0.163, -0.003), Vector3(0.038, ch - 0.157, -0.0018), AO_LO, AO_MID, true)
	var stamp_xf := xf * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(90.0)), Vector3(0.064, rim + 0.036, -0.003))
	bs.prism("emblem_red", stamp_xf, 10, 0.011, 0.011, 0.0018, AO_MID, AO_HI, true)
	_box_xf(bs, "ink_dark", xf, Vector3(0.044, rim + 0.029, -0.0028), Vector3(0.082, rim + 0.033, -0.0014), AO_LO, AO_MID, true)
