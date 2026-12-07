@tool
extends "res://hd2d/core/gen.gd"
## Bảng Từ Xanh Viết Phấn Khung Nhôm + Máng Phấn (Bước 2 — tĩnh, 0 hoạt ảnh).
## Tỉ lệ thực tế: 1 unit = 1 m = 32 texels.
## Origin (0, 0, 0) đặt tại tâm mặt đáy của khung bảng (min_y = 0.0 để đứng vững trên sàn Stage Web Inspector).
## Mặt viết hướng +Z. Khi lắp đặt lên tường lớp học ở Bước 3, nâng độ cao theo CLASSROOM_MOUNT_Y = 0.92.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

## Độ cao treo bảng tiêu chuẩn trên tường lớp học (tính từ mặt sàn bục giảng lên đáy khung ở Bước 3).
const CLASSROOM_MOUNT_Y := 0.92

const FRAME_W := 0.038
const FRAME_D := 0.028
const Z_BACK := -0.014
const Z_FRONT := 0.014
const Z_BOARD_FRONT := 0.006
const CAP_ARM := 0.058
const CAP_W := 0.041
const CAP_OUTER_PAD := 0.002
const CAP_Z0 := -0.0155
const CAP_Z1 := 0.0160
const BRACKET_REACH := 0.042
const TRAY_PROTRUDE := 0.068

@export var board_width: float = 3.60:
	set(v):
		board_width = clampf(v, 1.20, 6.00)
		_queue()
@export var board_height: float = 1.25:
	set(v):
		board_height = clampf(v, 0.80, 2.20)
		_queue()
@export var show_chalk_props: bool = true:
	set(v):
		show_chalk_props = v
		_queue()

var _mats: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func _exit_tree() -> void:
	_mats.clear()


func footprint_world() -> Rect2:
	var hw: float = board_width * 0.5 + BRACKET_REACH + 0.004
	var min_z: float = CAP_Z0 - 0.002
	var max_z: float = Z_FRONT + TRAY_PROTRUDE + 0.006
	var local_rect: Rect2 = Rect2(-hw, min_z, hw * 2.0, max_z - min_z)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	var xf: Transform3D = transform
	var out: Rect2 = Rect2()
	for i in 4:
		var c: Vector2 = local_rect.position + local_rect.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt: ShaderMaterial = ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	for k in opts:
		mt.set_shader_parameter(String(k), opts[k])
	return mt


func _get_materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats
	_mats = {
		"chalkboard": _smat(11, ["#0d231c", "#143329", "#1d4537", "#285746"], {"rough": 0.86, "spec": 0.08, "bump": 0.015}),
		"chalk_rule": _smat(11, ["#112b22", "#18392d", "#214b3c", "#2d604d"], {"rough": 0.86, "spec": 0.08, "bump": 0.01}),
		"aluminum": _smat(11, ["#707780", "#8b929c", "#a9b0ba", "#c9d0da"], {"rough": 0.38, "spec": 0.62, "bump": 0.04}),
		"aluminum_groove": _smat(11, ["#4c535c", "#626973", "#7c838e", "#989faa"], {"rough": 0.44, "spec": 0.48, "bump": 0.04}),
		"corner_cap": _smat(11, ["#5e646d", "#747a83", "#8d939c", "#a8aeb7"], {"rough": 0.58, "spec": 0.32, "bump": 0.03}),
		"tray_endcap": _smat(11, ["#3d424b", "#515761", "#686e79", "#818792"], {"rough": 0.60, "spec": 0.28, "bump": 0.03}),
		"steel_bracket": _smat(11, ["#525861", "#6b727b", "#868d96", "#a4abb4"], {"rough": 0.44, "spec": 0.52, "bump": 0.04}),
		"galv_back": _smat(11, ["#5b605d", "#6f7470", "#858a84", "#9ca199"], {"rough": 0.58, "spec": 0.30, "bump": 0.05}),
		"screw_hole": _smat(11, ["#12151a", "#1a1e26", "#232832", "#2f3542"], {"rough": 0.78, "spec": 0.12, "bump": 0.02}),
		"chalk_box": _smat(11, ["#a58b66", "#c2a880", "#dcc59a", "#eedcb6"], {"rough": 0.86, "spec": 0.08, "bump": 0.04}),
		"chalk_box_label": _smat(11, ["#6e2022", "#98312d", "#c04b3f", "#dc6d59"], {"rough": 0.82, "spec": 0.10, "bump": 0.02}),
		"chalk_white": _smat(11, ["#c4c2b9", "#d6d4ca", "#e7e5db", "#f5f4ec"], {"rough": 0.92, "spec": 0.04, "bump": 0.03}),
		"chalk_yellow": _smat(11, ["#ac9036", "#caad4e", "#e3c970", "#f2df98"], {"rough": 0.92, "spec": 0.04, "bump": 0.03}),
		"chalk_pink": _smat(11, ["#a4586a", "#c27889", "#de99a8", "#eebcc8"], {"rough": 0.92, "spec": 0.04, "bump": 0.03}),
		"eraser_felt": _smat(11, ["#484b52", "#5e626a", "#787d85", "#969aa2"], {"rough": 0.94, "spec": 0.04, "bump": 0.10}),
		"eraser_handle": _smat(11, ["#1a293f", "#273d5a", "#385376", "#4f6e94"], {"rough": 0.48, "spec": 0.40, "bump": 0.03}),
	}
	return _mats


func _build(root: Node3D) -> void:
	var mats: Dictionary = _get_materials()
	var b: Builder = Builder.new()
	b.mats = mats

	_build_board_panel(b)
	_build_aluminum_frame(b)
	_build_corner_caps(b)
	_build_wall_brackets(b)
	_build_chalk_tray(b)
	if show_chalk_props:
		_build_chalk_props(b)

	var mi: MeshInstance3D = b.commit("BangXanhVietPhanMesh", true)
	root.add_child(mi)


func _build_board_panel(b: Builder) -> void:
	var inner_w: float = board_width - FRAME_W * 2.0 + 0.006
	var inner_h: float = board_height - FRAME_W * 2.0 + 0.006
	var cy: float = board_height * 0.5 + 0.001

	# Mặt bảng từ xanh rêu đậm phẳng mịn (linear vertex color ~0.58..0.68 để giữ đúng độ sẫm đặc trưng của IMG_5208/5209)
	var panel_d: float = 0.008
	var panel_z_center: float = Z_BOARD_FRONT - panel_d * 0.5
	b.box(
		"chalkboard",
		Transform3D(Basis(), Vector3(0.0, cy, panel_z_center)),
		Vector3(inner_w, inner_h, panel_d),
		Color(0.56, 0.59, 0.58),
		Color(0.68, 0.71, 0.70),
		true
	)

	# Đường kẻ chia cột mảnh mờ nhẹ (chạm khít vào mép trong khung nhôm để không bị đầu hở)
	var col_x: float = -board_width * 0.25
	var rule_z: float = Z_BOARD_FRONT + 0.0005
	var rule_h: float = board_height - FRAME_W * 2.0 + 0.002
	if rule_h > 0.20:
		b.box(
			"chalk_rule",
			Transform3D(Basis(), Vector3(col_x, cy, rule_z)),
			Vector3(0.0024, rule_h, 0.0008),
			Color(0.60, 0.63, 0.62),
			Color(0.69, 0.72, 0.71),
			true
		)
		var left_inner: float = -board_width * 0.5 + FRAME_W - 0.001
		var header_w: float = col_x - left_inner
		if header_w > 0.15:
			var header_y: float = board_height - FRAME_W - 0.115
			b.box(
				"chalk_rule",
				Transform3D(Basis(), Vector3((left_inner + col_x) * 0.5, header_y, rule_z)),
				Vector3(header_w, 0.0024, 0.0008),
				Color(0.64, 0.67, 0.66),
				Color(0.68, 0.71, 0.70),
				true
			)

	# Hậu bảng mạ kẽm kín mặt sau (-Z) + 3 thanh gân tăng cứng đứng phía sau
	var back_d: float = 0.010
	var back_z: float = (Z_BOARD_FRONT - panel_d) - back_d * 0.5
	b.box(
		"galv_back",
		Transform3D(Basis(), Vector3(0.0, cy, back_z)),
		Vector3(inner_w, inner_h, back_d),
		Color(0.76, 0.77, 0.78),
		Color(0.90, 0.90, 0.89),
		true
	)

	var rib_h: float = board_height - FRAME_W * 2.0 - 0.02
	var rib_z: float = Z_BACK - 0.0015
	for rx in [-board_width * 0.28, 0.0, board_width * 0.28]:
		b.box(
			"steel_bracket",
			Transform3D(Basis(), Vector3(float(rx), cy, rib_z)),
			Vector3(0.036, rib_h, 0.004),
			Color(0.76, 0.78, 0.80),
			Color(0.92, 0.93, 0.93),
			true
		)


func _build_aluminum_frame(b: Builder) -> void:
	var hw: float = board_width * 0.5
	var bh: float = board_height
	var inset: float = CAP_ARM - 0.004
	var horiz_len: float = board_width - inset * 2.0
	var vert_len: float = bh - inset * 2.0

	var lo: Color = Color(0.76, 0.78, 0.81)
	var hi: Color = Color(0.92, 0.93, 0.95)
	var gr_lo: Color = Color(0.68, 0.71, 0.74)
	var gr_hi: Color = Color(0.84, 0.86, 0.89)

	_add_rail_h(b, 0.0, bh - FRAME_W * 0.5, horiz_len, 1.0, lo, hi, gr_lo, gr_hi)
	_add_rail_h(b, 0.0, 0.002 + FRAME_W * 0.5, horiz_len, -1.0, lo, hi, gr_lo, gr_hi)
	_add_rail_v(b, -hw + FRAME_W * 0.5, bh * 0.5, vert_len, -1.0, lo, hi, gr_lo, gr_hi)
	_add_rail_v(b, hw - FRAME_W * 0.5, bh * 0.5, vert_len, 1.0, lo, hi, gr_lo, gr_hi)


func _add_rail_h(
	b: Builder, cx: float, cy: float, length: float, out_sign_y: float,
	lo: Color, hi: Color, gr_lo: Color, gr_hi: Color
) -> void:
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, cy, -0.002)), Vector3(length, FRAME_W, 0.024), lo, hi, true)
	var outer_y: float = cy + out_sign_y * (FRAME_W * 0.5 - 0.0065)
	var inner_y: float = cy - out_sign_y * (FRAME_W * 0.5 - 0.0055)
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, outer_y, 0.0115)), Vector3(length, 0.013, 0.005), lo, hi, true)
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, inner_y, 0.0110)), Vector3(length, 0.011, 0.004), lo, hi, true)
	b.box("aluminum_groove", Transform3D(Basis(), Vector3(cx, cy, 0.0102)), Vector3(length, 0.014, 0.0014), gr_lo, gr_hi, true)
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, cy, 0.0124)), Vector3(length, 0.0032, 0.0026), lo, hi, true)


func _add_rail_v(
	b: Builder, cx: float, cy: float, length: float, out_sign_x: float,
	lo: Color, hi: Color, gr_lo: Color, gr_hi: Color
) -> void:
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, cy, -0.002)), Vector3(FRAME_W, length, 0.024), lo, hi, true)
	var outer_x: float = cx + out_sign_x * (FRAME_W * 0.5 - 0.0065)
	var inner_x: float = cx - out_sign_x * (FRAME_W * 0.5 - 0.0055)
	b.box("aluminum", Transform3D(Basis(), Vector3(outer_x, cy, 0.0115)), Vector3(0.013, length, 0.005), lo, hi, true)
	b.box("aluminum", Transform3D(Basis(), Vector3(inner_x, cy, 0.0110)), Vector3(0.011, length, 0.004), lo, hi, true)
	b.box("aluminum_groove", Transform3D(Basis(), Vector3(cx, cy, 0.0102)), Vector3(0.014, length, 0.0014), gr_lo, gr_hi, true)
	b.box("aluminum", Transform3D(Basis(), Vector3(cx, cy, 0.0124)), Vector3(0.0032, length, 0.0026), lo, hi, true)


func _build_corner_caps(b: Builder) -> void:
	var hw: float = board_width * 0.5
	var bh: float = board_height
	var corners: Array = [
		[-hw - CAP_OUTER_PAD, 0.0, 1.0, 1.0],
		[hw + CAP_OUTER_PAD, 0.0, -1.0, 1.0],
		[-hw - CAP_OUTER_PAD, bh + CAP_OUTER_PAD, 1.0, -1.0],
		[hw + CAP_OUTER_PAD, bh + CAP_OUTER_PAD, -1.0, -1.0],
	]
	for c in corners:
		_add_corner_cap(b, float(c[0]), float(c[1]), float(c[2]), float(c[3]))


func _add_corner_cap(b: Builder, ox: float, oy: float, ix: float, iy: float) -> void:
	# Bịt góc nhựa xám bạc bo tròn rõ nét (r = 0.016 u) + nẹp chỉ phân tách tại điểm nối thanh nhôm
	var r: float = 0.016
	var w: float = CAP_W
	var arm: float = CAP_ARM
	var elbow: Vector2 = Vector2(ox + ix * w, oy + iy * w)
	var ring: Array[Vector2] = [
		Vector2(ox + ix * arm, oy + iy * w),
		Vector2(ox + ix * arm, oy),
	]
	var center: Vector2 = Vector2(ox + ix * r, oy + iy * r)
	for s in 6:
		var t: float = float(s) / 5.0
		var a: float = lerp(0.0, PI * 0.5, t)
		var px: float = center.x - ix * sin(a) * r
		var py: float = center.y - iy * cos(a) * r
		ring.append(Vector2(px, py))
	ring.append(Vector2(ox, oy + iy * arm))
	ring.append(Vector2(ox + ix * w, oy + iy * arm))

	var lo: Color = Color(0.74, 0.76, 0.79)
	var hi: Color = Color(0.88, 0.90, 0.92)
	_extrude_star_poly(b, "corner_cap", elbow, ring, CAP_Z0, CAP_Z1, lo, hi)

	# Gờ rãnh phân tách khớp bịt góc - thanh nhôm (giữ nằm gọn trong [0.0, w] để min_y = 0.0 chuẩn xác)
	var seam_lo: Color = Color(0.58, 0.60, 0.64)
	var seam_hi: Color = Color(0.72, 0.74, 0.78)
	var seam_d: float = CAP_Z1 - CAP_Z0 + 0.0004
	b.box(
		"tray_endcap",
		Transform3D(Basis(), Vector3(ox + ix * (arm - 0.0012), oy + iy * (w * 0.5), 0.0002)),
		Vector3(0.0022, w - 0.0004, seam_d),
		seam_lo, seam_hi, true
	)
	b.box(
		"tray_endcap",
		Transform3D(Basis(), Vector3(ox + ix * (w * 0.5), oy + iy * (arm - 0.0012), 0.0002)),
		Vector3(w - 0.0004, 0.0022, seam_d),
		seam_lo, seam_hi, true
	)


func _extrude_star_poly(
	b: Builder, key: String, hub: Vector2, ring: Array[Vector2],
	z0: float, z1: float, lo: Color, hi: Color
) -> void:
	var n_front: Vector3 = Vector3.BACK
	var n_back: Vector3 = Vector3.FORWARD
	var count: int = ring.size()
	for i in count - 1:
		var a: Vector2 = ring[i]
		var c: Vector2 = ring[i + 1]
		var c_hub: Color = lo.lerp(hi, 0.55)
		var c_a: Color = lo.lerp(hi, 0.5 if a.y < hub.y else 0.9)
		var c_c: Color = lo.lerp(hi, 0.5 if c.y < hub.y else 0.9)
		b.tri(key, [Vector3(hub.x, hub.y, z1), Vector3(a.x, a.y, z1), Vector3(c.x, c.y, z1)],
			[n_front, n_front, n_front], Builder.NO_UV, [c_hub, c_a, c_c])
		b.tri(key, [Vector3(hub.x, hub.y, z0), Vector3(c.x, c.y, z0), Vector3(a.x, a.y, z0)],
			[n_back, n_back, n_back], Builder.NO_UV, [c_hub, c_c, c_a])

	var perim: Array[Vector2] = [hub]
	for p in ring:
		perim.append(p)
	var pcount: int = perim.size()
	var ring_mid: Vector2 = ring[int(count * 0.5)]
	for i in pcount:
		var p0: Vector2 = perim[i]
		var p1: Vector2 = perim[(i + 1) % pcount]
		var seg: Vector2 = p1 - p0
		if seg.length() < 1e-5:
			continue
		var n2_a: Vector2 = Vector2(seg.y, -seg.x).normalized()
		var mid: Vector2 = (p0 + p1) * 0.5
		if n2_a.dot(mid - (hub + ring_mid) * 0.5) < 0.0:
			n2_a = -n2_a
		var n3: Vector3 = Vector3(n2_a.x, n2_a.y, 0.0).normalized()
		var c0_col: Color = lo if n3.y < -0.2 else hi
		var c1_col: Color = hi
		b.quad(
			key,
			Vector3(p0.x, p0.y, z0),
			Vector3(p1.x, p1.y, z0),
			Vector3(p1.x, p1.y, z1),
			Vector3(p0.x, p0.y, z1),
			n3, c0_col, c1_col
		)


func _build_wall_brackets(b: Builder) -> void:
	var hw: float = board_width * 0.5
	var bh: float = board_height
	# 2 tai móc tam giác cạnh trên (bám mặt lưng khung Z_BACK, giống IMG_5208.jpg)
	for bx in [-board_width * 0.28, board_width * 0.28]:
		_add_triangular_bracket(b, Vector3(float(bx), bh - 0.005, Z_BACK + 0.002), Vector3.UP, Vector3.RIGHT)
	# 2 tai móc tam giác cạnh bên trái & phải ở độ cao 0.74*bh (khớp góc trên phải trong IMG_5209.jpg)
	var side_y: float = bh * 0.74
	_add_triangular_bracket(b, Vector3(hw - 0.005, side_y, Z_BACK + 0.002), Vector3.RIGHT, Vector3.DOWN)
	_add_triangular_bracket(b, Vector3(-hw + 0.005, side_y, Z_BACK + 0.002), Vector3.LEFT, Vector3.UP)


func _add_triangular_bracket(b: Builder, base_pos: Vector3, out_dir: Vector3, side_dir: Vector3) -> void:
	var reach: float = BRACKET_REACH + 0.005
	var half_base: float = 0.024
	var half_tip: float = 0.007
	var z0: float = base_pos.z - 0.002
	var z1: float = base_pos.z + 0.002

	var p_b0: Vector3 = base_pos - side_dir * half_base
	var p_b1: Vector3 = base_pos + side_dir * half_base
	var p_t1: Vector3 = base_pos + out_dir * reach + side_dir * half_tip
	var p_t0: Vector3 = base_pos + out_dir * reach - side_dir * half_tip
	var pts: Array[Vector2] = [
		Vector2(p_b0.x, p_b0.y),
		Vector2(p_b1.x, p_b1.y),
		Vector2(p_t1.x, p_t1.y),
		Vector2(p_t0.x, p_t0.y),
	]
	var center2: Vector2 = (pts[0] + pts[1] + pts[2] + pts[3]) * 0.25
	var lo: Color = Color(0.76, 0.78, 0.80)
	var hi: Color = Color(0.92, 0.93, 0.94)

	b.quad(
		"steel_bracket",
		Vector3(pts[0].x, pts[0].y, z1), Vector3(pts[1].x, pts[1].y, z1),
		Vector3(pts[2].x, pts[2].y, z1), Vector3(pts[3].x, pts[3].y, z1),
		Vector3.BACK, lo, hi
	)
	b.quad(
		"steel_bracket",
		Vector3(pts[0].x, pts[0].y, z0), Vector3(pts[3].x, pts[3].y, z0),
		Vector3(pts[2].x, pts[2].y, z0), Vector3(pts[1].x, pts[1].y, z0),
		Vector3.FORWARD, lo, hi
	)
	for i in 4:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 1) % 4]
		var seg: Vector2 = c - a
		var n2: Vector2 = Vector2(seg.y, -seg.x).normalized()
		if n2.dot(((a + c) * 0.5) - center2) < 0.0:
			n2 = -n2
		b.quad(
			"steel_bracket",
			Vector3(a.x, a.y, z0), Vector3(c.x, c.y, z0),
			Vector3(c.x, c.y, z1), Vector3(a.x, a.y, z1),
			Vector3(n2.x, n2.y, 0.0), lo, hi
		)

	# Lỗ khoét dập tròn tối + đầu vít âm chìm nhẹ (không bị chấm trắng lồi như mắt tròn)
	var hole_pos: Vector3 = base_pos + out_dir * (reach - 0.015)
	var hole_xf: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(hole_pos.x, hole_pos.y, z0 - 0.0005))
	b.prism("screw_hole", hole_xf, 8, 0.0052, 0.0052, 0.0050, Color(0.85, 0.86, 0.88), Color(0.95, 0.96, 0.98), true)
	var screw_xf: Transform3D = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(hole_pos.x, hole_pos.y, z0 + 0.0004))
	b.prism("steel_bracket", screw_xf, 8, 0.0028, 0.0028, 0.0032, Color(0.68, 0.70, 0.74), Color(0.82, 0.84, 0.86), true)


func _build_chalk_tray(b: Builder) -> void:
	var cap_w: float = 0.013
	var total_span: float = board_width - (CAP_ARM - 0.002) * 2.0
	var tray_len: float = maxf(0.40, total_span - cap_w * 2.0)

	var lo: Color = Color(0.74, 0.76, 0.79)
	var hi: Color = Color(0.91, 0.93, 0.95)
	var gr_lo: Color = Color(0.64, 0.67, 0.71)
	var gr_hi: Color = Color(0.80, 0.83, 0.86)

	# Nẹp lưng máng tựa sát mặt trước thanh khung dưới (z: 0.014 -> 0.019, y: 0.000 -> 0.034)
	b.box("aluminum", Transform3D(Basis(), Vector3(0.0, 0.017, 0.0165)), Vector3(tray_len, 0.034, 0.005), lo, hi, true)
	# Mặt đáy máng nằm ngang (y: 0.000 -> 0.007, z: 0.019 -> 0.076), bottom = true
	b.box("aluminum", Transform3D(Basis(), Vector3(0.0, 0.0035, 0.0475)), Vector3(tray_len, 0.007, 0.057), lo, hi, true)
	# 2 gân chỉ chống trượt mảnh dọc lòng máng
	b.box("aluminum_groove", Transform3D(Basis(), Vector3(0.0, 0.0073, 0.032)), Vector3(tray_len, 0.0008, 0.003), gr_lo, gr_hi, false)
	b.box("aluminum_groove", Transform3D(Basis(), Vector3(0.0, 0.0073, 0.062)), Vector3(tray_len, 0.0008, 0.003), gr_lo, gr_hi, false)
	# Gờ chắn trước uốn cong lên thấp vừa phải (y: 0.000 -> 0.0175, mép bo trên 0.019) để lộ rõ phấn & đồ lau bảng như cls_f0150.jpg
	b.box("aluminum", Transform3D(Basis(), Vector3(0.0, 0.0085, 0.079)), Vector3(tray_len, 0.017, 0.006), lo, hi, true)
	b.box("aluminum", Transform3D(Basis(), Vector3(0.0, 0.0168, 0.080)), Vector3(tray_len, 0.0044, 0.008), lo, hi, true)

	# 2 đầu bịt nhựa an toàn 2 bên máng phấn
	var end_x: float = tray_len * 0.5 + cap_w * 0.5
	for sx in [-1.0, 1.0]:
		var ex: float = float(sx) * end_x
		b.box(
			"tray_endcap",
			Transform3D(Basis(), Vector3(ex, 0.0105, 0.049)),
			Vector3(cap_w, 0.021, 0.071),
			Color(0.76, 0.78, 0.81),
			Color(0.92, 0.94, 0.96),
			true
		)
		b.box(
			"tray_endcap",
			Transform3D(Basis(), Vector3(ex, 0.0235, 0.0185)),
			Vector3(cap_w, 0.019, 0.010),
			Color(0.78, 0.80, 0.83),
			Color(0.92, 0.94, 0.96),
			true
		)


func _build_chalk_props(b: Builder) -> void:
	var tray_y: float = 0.007
	var span_limit: float = board_width * 0.5 - 0.16
	# Gom cụm tự nhiên trong khoảng [-0.36, +0.36] để vừa gọn đẹp vừa dễ quan sát
	var box_x: float = clampf(-0.33, -span_limit, -0.18)
	var eraser_x: float = clampf(0.34, 0.18, span_limit)

	# 1. Hộp phấn giấy chữ nhật nhỏ (cao 0.028 để hé mép nhãn & phấn bên trong lên trên gờ máng 0.025)
	var bx_w: float = 0.088
	var bx_h: float = 0.028
	var bx_d: float = 0.048
	var bx_z: float = 0.047
	b.box(
		"chalk_box",
		Transform3D(Basis(), Vector3(box_x, tray_y + bx_h * 0.5, bx_z)),
		Vector3(bx_w, bx_h, bx_d),
		Color(0.82, 0.80, 0.78),
		Color(0.95, 0.94, 0.92),
		true
	)
	b.box(
		"chalk_box_label",
		Transform3D(Basis(), Vector3(box_x, tray_y + bx_h * 0.56, bx_z + bx_d * 0.5 + 0.0006)),
		Vector3(bx_w * 0.86, bx_h * 0.52, 0.0012),
		Color(0.88, 0.86, 0.86),
		Color(0.98, 0.96, 0.96),
		true
	)
	b.box(
		"chalk_box",
		Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-28.0)), Vector3(box_x, tray_y + bx_h + 0.010, bx_z - bx_d * 0.42)),
		Vector3(bx_w, 0.022, 0.003),
		Color(0.84, 0.82, 0.80),
		Color(0.96, 0.95, 0.93),
		true
	)
	for i in 4:
		var cx: float = box_x - 0.024 + float(i) * 0.016
		b.box(
			"chalk_white",
			Transform3D(Basis(), Vector3(cx, tray_y + bx_h + 0.0025, bx_z)),
			Vector3(0.010, 0.006, 0.036),
			Color(0.88, 0.88, 0.88),
			Color(0.98, 0.98, 0.98),
			true
		)

	# 2. Vài viên phấn trắng / vàng / hồng rời nằm trong máng
	var sticks: Array = [
		["chalk_white", -0.18, 0.045, 0.074, 8.0],
		["chalk_white", -0.07, 0.052, 0.046, -15.0],
		["chalk_yellow", 0.05, 0.046, 0.070, -9.0],
		["chalk_pink", 0.17, 0.044, 0.066, 12.0],
	]
	for st in sticks:
		var sx: float = float(st[1])
		var sz: float = float(st[2])
		var slen: float = float(st[3])
		var syaw: float = deg_to_rad(float(st[4]))
		var r0: float = 0.0064
		var r1: float = 0.0055
		var rot: Basis = Basis(Vector3.UP, syaw) * Basis(Vector3.BACK, -PI * 0.5)
		var origin: Vector3 = Vector3(sx, tray_y + r0, sz) - rot.y * (slen * 0.5)
		b.prism(
			String(st[0]),
			Transform3D(rot, origin),
			8, r0, r1, slen,
			Color(0.86, 0.86, 0.86),
			Color(0.98, 0.98, 0.98),
			true
		)

	# 3. Đồ lau bảng chữ nhật: mặt nỉ xám + vệt bụi phấn nhạt dưới nỉ + tay cầm nhựa đúc xanh than ở trên
	var er_w: float = 0.136
	var er_d: float = 0.044
	var felt_h: float = 0.015
	b.box(
		"eraser_felt",
		Transform3D(Basis(), Vector3(eraser_x, tray_y + felt_h * 0.5, bx_z)),
		Vector3(er_w, felt_h, er_d),
		Color(0.84, 0.85, 0.86),
		Color(0.98, 0.98, 0.98),
		true
	)
	var grip_base_h: float = 0.009
	b.box(
		"eraser_handle",
		Transform3D(Basis(), Vector3(eraser_x, tray_y + felt_h + grip_base_h * 0.5, bx_z)),
		Vector3(er_w + 0.002, grip_base_h, er_d + 0.002),
		Color(0.82, 0.84, 0.88),
		Color(0.98, 0.98, 1.0),
		true
	)
	var grip_top_h: float = 0.016
	b.box(
		"eraser_handle",
		Transform3D(Basis(), Vector3(eraser_x, tray_y + felt_h + grip_base_h + grip_top_h * 0.5, bx_z)),
		Vector3(er_w - 0.012, grip_top_h, er_d - 0.012),
		Color(0.86, 0.88, 0.92),
		Color(1.0, 1.0, 1.0),
		true
	)
