@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Màn Chiếu Kéo Tay Treo Tường DA-LITE (`models/noi_that_lop_hoc/man_chieu_treo_tuong/`).
## Tham chiếu thực tế: IMG_5208.jpg (góc trái + tem nhãn DA-LITE + móc treo tường) & IMG_5209.jpg (tổng thể hộp bát giác + nẹp đáy + quai kéo + nút xanh + dây kéo).
## Hệ quy chiếu: 1 u = 1 m = 32 texels. Origin (0, 0, 0) đặt tại tâm X, mặt lưng áp tường z = 0.0 (mặt trước +Z),
## và đáy nút thắt cuối dây kéo khi cuộn gọn (pull_down_ratio = 0.0, cord_length = 1.18) nằm đúng y = 0.0.

const CLASSROOM_CASING_Y: float = 2.38
const DEFAULT_CORD_LENGTH: float = 1.18
const CASING_H: float = 0.088
const CASING_D: float = 0.088
const CASING_CHAMFER: float = 0.022
const CASING_CENTER_Z: float = 0.052
const SLAT_H: float = 0.020
const SLAT_D: float = 0.038
const SLOT_GAP: float = 0.002
const HANDLE_H: float = 0.044
const KNOT_BLUE_H: float = 0.024
const END_KNOT_H: float = 0.024
const MAX_SCREEN_DROP: float = 1.04

# Khi pull_down_ratio = 0.0 và cord_length = 1.18:
# - Đáy nút cuối dây = 0.000, nút kết thúc 0.000..0.024, dây thẳng 0.024..1.180
# - Nút xanh dương 1.180..1.204, quai kéo hình thang ngược 1.198..1.240
# - Thanh nẹp đáy 1.242..1.262, khe rãnh đáy 1.262..1.264, hộp bát giác 1.264..1.352
const CASING_CENTER_Y_LOCAL: float = 1.308

@export_range(1.20, 2.60, 0.01) var casing_width: float = 1.85:
	set(v):
		casing_width = clampf(v, 1.20, 2.60)
		_queue()

@export_range(0.30, 1.80, 0.01) var cord_length: float = 1.18:
	set(v):
		cord_length = clampf(v, 0.30, 1.80)
		_queue()

@export_range(0.0, 1.0, 0.01) var pull_down_ratio: float = 0.0:
	set(v):
		pull_down_ratio = clampf(v, 0.0, 1.0)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-casing_width * 0.5 - 0.02, 0.0, casing_width + 0.04, CASING_CENTER_Z + CASING_D * 0.5 + 0.01)
	if not is_inside_tree():
		return Rect2(position.x + r.position.x, position.z + r.position.y, r.size.x, r.size.y)
	return _xz_bounds(r)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	var half_w: float = casing_width * 0.5
	var cap_t: float = 0.018
	var y_c: float = CASING_CENTER_Y_LOCAL
	var z_c: float = CASING_CENTER_Z
	var casing_bot: float = y_c - CASING_H * 0.5
	var casing_top: float = y_c + CASING_H * 0.5
	var z_front: float = z_c + CASING_D * 0.5

	# 1. Hộp màn chiếu tiết diện bát giác sơn tĩnh điện kem ngà + gân dọc mặt trước + khe rãnh đáy
	_build_octagonal_casing(b, half_w, cap_t, y_c, z_c)

	# 2. Nắp chụp thép/nhựa viền xám ở 2 đầu hộp + 2 khoen móc treo chữ D bắt vít lên tường
	_build_end_caps_and_hangers(b, half_w, cap_t, y_c, z_c, casing_top)

	# 3. Thanh nẹp đáy, màn chiếu (khi kéo xuống), quai kéo hình thang ngược, nút xanh & dây kéo
	var drop: float = clampf(pull_down_ratio, 0.0, 1.0) * MAX_SCREEN_DROP
	var slat_w: float = maxf(0.80, casing_width - 0.07)
	var slat_top: float = casing_bot - SLOT_GAP - drop
	var slat_bot: float = slat_top - SLAT_H
	var slat_center_y: float = (slat_top + slat_bot) * 0.5
	var slot_z: float = z_c

	if pull_down_ratio > 0.01:
		_build_screen_sheet(b, slat_w, casing_bot, slat_top, slot_z)

	_build_bottom_slat(b, slat_w, slat_center_y, slot_z)
	_build_pull_assembly(b, slat_bot, slot_z, drop)

	var mesh_node: MeshInstance3D = b.commit("ManChieuMesh", true)
	root.add_child(mesh_node)

	# 4. Tem nhãn chữ nhật đen viền bạc "DA-LITE" góc trái mặt trước hộp (pixel art Nearest)
	var badge: MeshInstance3D = _build_dalite_badge(half_w, cap_t, y_c, z_front)
	root.add_child(badge)


func _create_materials() -> Dictionary:
	return {
		"casing": Kit._smat(11, ["#b8b6ad", "#d2d0c6", "#eae8df", "#f8f7f2"], {"texel": 32.0, "rough": 0.52, "spec": 0.45, "bump": 0.03}),
		"cap_grey": Kit._smat(11, ["#7c8088", "#989ca4", "#b8bcc4", "#d6dae0"], {"texel": 32.0, "rough": 0.44, "spec": 0.56, "bump": 0.04}),
		"slat_white": Kit._smat(11, ["#b4b5af", "#cecfca", "#e6e7e2", "#f6f7f2"], {"texel": 32.0, "rough": 0.48, "spec": 0.48, "bump": 0.02}),
		"screen_white": Kit._smat(11, ["#d0d4dc", "#e4e7ee", "#f2f4f8", "#fcfdfe"], {"texel": 32.0, "rough": 0.88, "spec": 0.10, "bump": 0.02}),
		"screen_black": Kit._smat(10, ["#101218", "#181b24", "#222632", "#2e3442"], {"texel": 32.0, "rough": 0.86, "spec": 0.14, "bump": 0.02}),
		"hardware_dark": Kit._smat(11, ["#1e222c", "#303644", "#464e60", "#626c80"], {"texel": 32.0, "rough": 0.34, "spec": 0.72, "bump": 0.04}),
		"blue_knot": Kit._smat(10, ["#133a82", "#1c54b4", "#2e74de", "#5ca0f8"], {"texel": 32.0, "rough": 0.72, "spec": 0.24, "bump": 0.10}),
		"cord_dark": Kit._smat(10, ["#141822", "#1e2432", "#2b3346", "#3d475e"], {"texel": 32.0, "rough": 0.78, "spec": 0.20, "bump": 0.08}),
	}


func _outward_yz_normal(p0: Vector2, p1: Vector2) -> Vector3:
	# prof trong tọa độ (z, y) đi theo chiều kim đồng hồ -> pháp tuyến hướng ngoài là (-edge.y, edge.x)
	# Kiểm tra tích vô hướng với trung điểm cạnh để bảo đảm tuyệt đối hướng ra ngoài tâm tiết diện
	var edge: Vector2 = p1 - p0
	var n2: Vector2 = Vector2(-edge.y, edge.x).normalized()
	var mid: Vector2 = (p0 + p1) * 0.5
	if n2.dot(mid) < 0.0:
		n2 = -n2
	return Vector3(0.0, n2.y, n2.x)


func _add_strut(b: Builder, mat_key: String, p0: Vector3, p1: Vector3, width: float, depth: float, lo: Color, hi: Color) -> void:
	var seg: Vector3 = p1 - p0
	var seg_len: float = seg.length()
	if seg_len < 1e-5:
		return
	var y_axis: Vector3 = (p0 - p1) / seg_len
	var z_axis := Vector3.BACK
	if absf(y_axis.dot(z_axis)) > 0.99:
		z_axis = Vector3.RIGHT
	var x_axis: Vector3 = y_axis.cross(z_axis).normalized()
	z_axis = x_axis.cross(y_axis).normalized()
	var xf := Transform3D(Basis(x_axis, y_axis, z_axis), (p0 + p1) * 0.5)
	b.box(mat_key, xf, Vector3(width, seg_len, depth), lo, hi, true)


func _build_octagonal_casing(b: Builder, half_w: float, cap_t: float, y_c: float, z_c: float) -> void:
	# Dừng thân hộp đúng mép trong của nắp chụp (±(half_w - cap_t)) để không lồi xuyên qua nắp chụp
	var body_hw: float = half_w - cap_t
	var hy: float = CASING_H * 0.5
	var hz: float = CASING_D * 0.5
	var ch: float = CASING_CHAMFER

	# 8 đỉnh mặt cắt bát giác theo chiều kim đồng hồ trong mặt phẳng (z, y)
	# Gồm đầy đủ mặt đáy & 2 mặt vát dưới (tương đương bottom = true)
	var prof: Array[Vector2] = [
		Vector2(hz - ch, hy),        # 0: top-front chamfer start
		Vector2(hz, hy - ch),        # 1: front top
		Vector2(hz, -hy + ch),       # 2: front bottom
		Vector2(hz - ch, -hy),       # 3: bottom-front chamfer end
		Vector2(-hz + ch, -hy),      # 4: bottom-back chamfer start
		Vector2(-hz, -hy + ch),      # 5: back bottom
		Vector2(-hz, hy - ch),       # 6: back top
		Vector2(-hz + ch, hy),       # 7: top-back chamfer end
	]

	var col_top := Color(1.00, 1.00, 0.99)
	var col_mid := Color(0.95, 0.95, 0.96)
	var col_bot := Color(0.78, 0.78, 0.82)

	for i in 8:
		var p0: Vector2 = prof[i]
		var p1: Vector2 = prof[(i + 1) % 8]
		var n: Vector3 = _outward_yz_normal(p0, p1)

		# Mặt đáy (i == 3) chừa hốc khe rãnh tối gọn ở giữa cho màn chiếu thả xuống
		if i == 3:
			var slot_z_min: float = -0.009
			var slot_z_max: float = 0.009
			b.quad("casing",
				Vector3(-body_hw, y_c - hy, z_c + p0.x),
				Vector3(body_hw, y_c - hy, z_c + p0.x),
				Vector3(body_hw, y_c - hy, z_c + slot_z_max),
				Vector3(-body_hw, y_c - hy, z_c + slot_z_max),
				Vector3.DOWN, col_bot, col_bot)
			b.quad("casing",
				Vector3(-body_hw, y_c - hy, z_c + slot_z_min),
				Vector3(body_hw, y_c - hy, z_c + slot_z_min),
				Vector3(body_hw, y_c - hy, z_c + p1.x),
				Vector3(-body_hw, y_c - hy, z_c + p1.x),
				Vector3.DOWN, col_bot, col_bot)
			# Hốc khe rãnh tối chạy dọc đáy hộp (có trần & 2 vách trong để góc nhìn dưới không bị rỗng)
			var slot_depth: float = 0.010
			b.quad("screen_black",
				Vector3(-body_hw, y_c - hy + slot_depth, z_c + slot_z_max),
				Vector3(body_hw, y_c - hy + slot_depth, z_c + slot_z_max),
				Vector3(body_hw, y_c - hy + slot_depth, z_c + slot_z_min),
				Vector3(-body_hw, y_c - hy + slot_depth, z_c + slot_z_min),
				Vector3.DOWN, Color(0.85, 0.85, 0.9), Color(0.85, 0.85, 0.9))
			b.quad("screen_black",
				Vector3(-body_hw, y_c - hy, z_c + slot_z_max),
				Vector3(body_hw, y_c - hy, z_c + slot_z_max),
				Vector3(body_hw, y_c - hy + slot_depth, z_c + slot_z_max),
				Vector3(-body_hw, y_c - hy + slot_depth, z_c + slot_z_max),
				Vector3.FORWARD, Color(0.85, 0.85, 0.9), Color(0.85, 0.85, 0.9))
			b.quad("screen_black",
				Vector3(-body_hw, y_c - hy, z_c + slot_z_min),
				Vector3(body_hw, y_c - hy, z_c + slot_z_min),
				Vector3(body_hw, y_c - hy + slot_depth, z_c + slot_z_min),
				Vector3(-body_hw, y_c - hy + slot_depth, z_c + slot_z_min),
				Vector3.BACK, Color(0.85, 0.85, 0.9), Color(0.85, 0.85, 0.9))
			continue

		var c_a: Color = col_top if p0.y > 0.01 else (col_bot if p0.y < -0.01 else col_mid)
		var c_b: Color = col_top if p1.y > 0.01 else (col_bot if p1.y < -0.01 else col_mid)
		var c_lo: Color = c_a if p0.y <= p1.y else c_b
		var c_hi: Color = c_b if p0.y <= p1.y else c_a
		b.quad("casing",
			Vector3(-body_hw, y_c + p0.y, z_c + p0.x),
			Vector3(body_hw, y_c + p0.y, z_c + p0.x),
			Vector3(body_hw, y_c + p1.y, z_c + p1.x),
			Vector3(-body_hw, y_c + p1.y, z_c + p1.x),
			n, c_lo, c_hi)

	# 2 đường gân ngang thanh mảnh dọc mặt trước đặc trưng vỏ Da-Lite (IMG_5209.jpg), dừng đúng body_hw
	var rib_w: float = body_hw * 2.0
	b.box("casing", Transform3D(Basis.IDENTITY, Vector3(0.0, y_c + 0.0175, z_c + hz + 0.0010)),
		Vector3(rib_w, 0.0045, 0.0020), Color(0.90, 0.90, 0.92), Color(1.0, 1.0, 1.0), true)
	b.box("casing", Transform3D(Basis.IDENTITY, Vector3(0.0, y_c - 0.0175, z_c + hz + 0.0010)),
		Vector3(rib_w, 0.0045, 0.0020), Color(0.76, 0.77, 0.81), Color(0.96, 0.96, 0.97), true)


func _build_end_caps_and_hangers(b: Builder, half_w: float, cap_t: float, y_c: float, z_c: float, casing_top: float) -> void:
	var cap_hy: float = CASING_H * 0.5 + 0.003
	var cap_hz: float = CASING_D * 0.5 + 0.003
	var cap_ch: float = CASING_CHAMFER + 0.001

	var prof: Array[Vector2] = [
		Vector2(cap_hz - cap_ch, cap_hy),
		Vector2(cap_hz, cap_hy - cap_ch),
		Vector2(cap_hz, -cap_hy + cap_ch),
		Vector2(cap_hz - cap_ch, -cap_hy),
		Vector2(-cap_hz + cap_ch, -cap_hy),
		Vector2(-cap_hz, -cap_hy + cap_ch),
		Vector2(-cap_hz, cap_hy - cap_ch),
		Vector2(-cap_hz + cap_ch, cap_hy),
	]

	for side in [-1.0, 1.0]:
		var x_in: float = side * (half_w - cap_t)
		var x_out: float = side * half_w
		var x_min: float = minf(x_in, x_out)
		var x_max: float = maxf(x_in, x_out)

		# Vành bát giác của nắp chụp đầu hộp với pháp tuyến hướng ngoài
		for i in 8:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[(i + 1) % 8]
			var n: Vector3 = _outward_yz_normal(p0, p1)
			b.quad("cap_grey",
				Vector3(x_min, y_c + p0.y, z_c + p0.x),
				Vector3(x_max, y_c + p0.y, z_c + p0.x),
				Vector3(x_max, y_c + p1.y, z_c + p1.x),
				Vector3(x_min, y_c + p1.y, z_c + p1.x),
				n, Color(0.80, 0.81, 0.84), Color(0.96, 0.96, 0.98))

		# Mặt bít ngoài & mặt gờ trong của nắp chụp
		var n_out := Vector3(side, 0.0, 0.0)
		var n_in := Vector3(-side, 0.0, 0.0)
		var c_out := Vector3(x_out, y_c, z_c)
		var c_in := Vector3(x_in, y_c, z_c)
		for i in 8:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[(i + 1) % 8]
			b.tri("cap_grey",
				[c_out, Vector3(x_out, y_c + p0.y, z_c + p0.x), Vector3(x_out, y_c + p1.y, z_c + p1.x)],
				[n_out, n_out, n_out], Builder.NO_UV,
				[Color(0.88, 0.89, 0.92), Color(0.84, 0.85, 0.88), Color(0.84, 0.85, 0.88)])
			b.tri("cap_grey",
				[c_in, Vector3(x_in, y_c + p1.y, z_c + p1.x), Vector3(x_in, y_c + p0.y, z_c + p0.x)],
				[n_in, n_in, n_in], Builder.NO_UV,
				[Color(0.76, 0.77, 0.80), Color(0.74, 0.75, 0.78), Color(0.74, 0.75, 0.78)])

		# Khoen móc treo chữ D thanh mảnh + vít tắc-kê đen bắt tường tại 2 đầu hộp (IMG_5208.jpg & IMG_5209.jpg)
		var hx: float = side * (half_w - cap_t * 0.5)
		var hz_ring: float = 0.018
		var ring_base_y: float = casing_top - 0.001
		var ring_mid_y: float = casing_top + 0.015
		var ring_top_y: float = casing_top + 0.023
		var wire_t: float = 0.005

		# Đế kẹp khoen trên nắp hộp
		b.box("cap_grey", Transform3D(Basis.IDENTITY, Vector3(hx, ring_base_y + 0.003, hz_ring)),
			Vector3(0.012, 0.008, 0.014), Color(0.76, 0.78, 0.82), Color(0.96, 0.96, 0.98), true)
		# Vòm khoen chữ D bo góc 5 đoạn (sáng mảnh, có lỗ hở giữa)
		var l_bot := Vector3(hx, ring_base_y, hz_ring - 0.007)
		var l_mid := Vector3(hx, ring_mid_y, hz_ring - 0.008)
		var top_pt := Vector3(hx, ring_top_y, hz_ring)
		var r_mid := Vector3(hx, ring_mid_y, hz_ring + 0.008)
		var r_bot := Vector3(hx, ring_base_y, hz_ring + 0.007)
		_add_strut(b, "hardware_dark", l_bot, l_mid, wire_t, wire_t, Color(0.84, 0.86, 0.90), Color(1.0, 1.0, 1.0))
		_add_strut(b, "hardware_dark", l_mid, top_pt, wire_t, wire_t, Color(0.86, 0.88, 0.92), Color(1.0, 1.0, 1.0))
		_add_strut(b, "hardware_dark", top_pt, r_mid, wire_t, wire_t, Color(0.86, 0.88, 0.92), Color(1.0, 1.0, 1.0))
		_add_strut(b, "hardware_dark", r_mid, r_bot, wire_t, wire_t, Color(0.84, 0.86, 0.90), Color(1.0, 1.0, 1.0))

		# Vít/tắc-kê tròn 8 cạnh bắt sát mặt tường z = 0.0 + thân vít ngang lồng qua khoen
		var screw_y: float = ring_top_y - 0.004
		var plate_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(hx, screw_y, 0.0))
		b.prism("hardware_dark", plate_xf, 8, 0.009, 0.008, 0.004, Color(0.78, 0.80, 0.84), Color(0.96, 0.97, 1.0), true)
		var pin_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(hx, screw_y, 0.002))
		b.prism("hardware_dark", pin_xf, 8, 0.0038, 0.0035, 0.017, Color(0.82, 0.84, 0.88), Color(1.0, 1.0, 1.0), true)


func _build_screen_sheet(b: Builder, slat_w: float, casing_bot: float, bot_y: float, slot_z: float) -> void:
	# Bắt đầu dải màn từ mép dưới hộp (tránh giao cắt z-fighting với môi đáy hộp)
	var top_y: float = casing_bot - 0.001
	var h: float = maxf(0.01, top_y - bot_y)
	var sheet_w: float = slat_w - 0.04
	var sheet_t: float = 0.005
	var border_lr: float = 0.032
	var border_bot: float = minf(0.034, h * 0.25)
	var border_top: float = minf(0.014, h * 0.12)
	var white_h: float = maxf(0.005, h - border_bot - border_top)
	var white_w: float = maxf(0.10, sheet_w - border_lr * 2.0)

	# Phần trắng mịn trung tâm màn chiếu (bottom = true để kín 2 mặt trước/sau)
	var white_cy: float = bot_y + border_bot + white_h * 0.5
	b.box("screen_white", Transform3D(Basis.IDENTITY, Vector3(0.0, white_cy, slot_z)),
		Vector3(white_w, white_h, sheet_t), Color(0.92, 0.92, 0.94), Color(1.0, 1.0, 1.0), true)

	# Viền đen trái, phải, dưới & trên của màn chiếu
	var cy_all: float = bot_y + h * 0.5
	b.box("screen_black", Transform3D(Basis.IDENTITY, Vector3(-white_w * 0.5 - border_lr * 0.5, cy_all, slot_z)),
		Vector3(border_lr, h, sheet_t + 0.001), Color(0.85, 0.85, 0.90), Color(1.0, 1.0, 1.0), true)
	b.box("screen_black", Transform3D(Basis.IDENTITY, Vector3(white_w * 0.5 + border_lr * 0.5, cy_all, slot_z)),
		Vector3(border_lr, h, sheet_t + 0.001), Color(0.85, 0.85, 0.90), Color(1.0, 1.0, 1.0), true)
	b.box("screen_black", Transform3D(Basis.IDENTITY, Vector3(0.0, bot_y + border_bot * 0.5, slot_z)),
		Vector3(white_w, border_bot, sheet_t + 0.001), Color(0.85, 0.85, 0.90), Color(1.0, 1.0, 1.0), true)
	b.box("screen_black", Transform3D(Basis.IDENTITY, Vector3(0.0, top_y - border_top * 0.5, slot_z)),
		Vector3(white_w, border_top, sheet_t + 0.001), Color(0.85, 0.85, 0.90), Color(1.0, 1.0, 1.0), true)
	# Cổ vải nối gọn vào trong khe đáy hộp (nằm hoàn toàn trong khe ±0.009, không chạm môi vỏ)
	b.box("screen_black", Transform3D(Basis.IDENTITY, Vector3(0.0, casing_bot + 0.003, slot_z)),
		Vector3(sheet_w, 0.008, sheet_t), Color(0.80, 0.80, 0.85), Color(0.95, 0.95, 0.98), true)


func _build_bottom_slat(b: Builder, slat_w: float, center_y: float, slot_z: float) -> void:
	var core_w: float = slat_w - 0.028
	var tip_w: float = 0.016

	# Thân thanh nẹp sắt sơn trắng bo dẹt (bottom = true để nhìn từ dưới sàn lên kín khối)
	b.box("slat_white", Transform3D(Basis.IDENTITY, Vector3(0.0, center_y, slot_z)),
		Vector3(core_w, SLAT_H, SLAT_D), Color(0.80, 0.81, 0.84), Color(1.0, 1.0, 1.0), true)
	# Gân bo dẹt trên/dưới tạo tiết diện oval
	b.box("slat_white", Transform3D(Basis.IDENTITY, Vector3(0.0, center_y, slot_z)),
		Vector3(core_w, SLAT_H + 0.003, SLAT_D * 0.68), Color(0.82, 0.82, 0.85), Color(1.0, 1.0, 1.0), true)

	# 2 chụp nhựa xám đầu thanh nẹp (IMG_5209.jpg)
	for side in [-1.0, 1.0]:
		var tx: float = side * (core_w * 0.5 + tip_w * 0.5)
		b.box("cap_grey", Transform3D(Basis.IDENTITY, Vector3(tx, center_y, slot_z)),
			Vector3(tip_w, SLAT_H + 0.002, SLAT_D + 0.002), Color(0.76, 0.77, 0.80), Color(0.95, 0.96, 0.98), true)


func _build_pull_assembly(b: Builder, slat_bot: float, slot_z: float, drop: float) -> void:
	# 1. Pát kẹp giữa thanh nẹp + quai kéo kim loại hình thang ngược (rộng trên ~0.084 u, thu gọn dưới ~0.026 u - IMG_5209.jpg)
	var clip_h: float = 0.009
	var clip_y: float = slat_bot - clip_h * 0.35
	b.box("hardware_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, clip_y, slot_z)),
		Vector3(0.026, clip_h, 0.018), Color(0.78, 0.80, 0.84), Color(1.0, 1.0, 1.0), true)

	var handle_top_y: float = slat_bot - 0.002
	var handle_bot_y: float = slat_bot - HANDLE_H
	var top_hw: float = 0.042
	var bot_hw: float = 0.013
	var wire_t: float = 0.0065

	# Thanh ngang trên (rộng) & thanh ngang đáy (hẹp)
	b.box("hardware_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, handle_top_y, slot_z)),
		Vector3(top_hw * 2.0 + wire_t * 0.4, wire_t, wire_t), Color(0.82, 0.84, 0.88), Color(1.0, 1.0, 1.0), true)
	b.box("hardware_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, handle_bot_y, slot_z)),
		Vector3(bot_hw * 2.0 + wire_t * 0.4, wire_t, wire_t), Color(0.82, 0.84, 0.88), Color(1.0, 1.0, 1.0), true)

	# Hai thanh xiên 2 bên khép kín hình thang ngược nối đúng từ (±top_hw, handle_top_y) -> (±bot_hw, handle_bot_y)
	for side in [-1.0, 1.0]:
		var p_top := Vector3(side * top_hw, handle_top_y, slot_z)
		var p_bot := Vector3(side * bot_hw, handle_bot_y, slot_z)
		_add_strut(b, "hardware_dark", p_top, p_bot, wire_t, wire_t, Color(0.82, 0.84, 0.88), Color(1.0, 1.0, 1.0))

	# 2. Nút buộc dây màu xanh dương sáng tại đáy quai kéo + đuôi dây xanh rủ chéo liền khối (IMG_5209.jpg)
	var blue_top_y: float = handle_bot_y + 0.006
	var blue_bot_y: float = blue_top_y - KNOT_BLUE_H
	var blue_cy: float = (blue_top_y + blue_bot_y) * 0.5
	b.box("blue_knot", Transform3D(Basis.IDENTITY, Vector3(0.0, blue_cy, slot_z)),
		Vector3(0.022, KNOT_BLUE_H, 0.018), Color(0.82, 0.86, 0.94), Color(1.0, 1.0, 1.0), true)
	# Vòng thắt ngang màu xanh ôm quanh thanh đáy quai
	b.box("blue_knot", Transform3D(Basis.IDENTITY, Vector3(0.0, handle_bot_y, slot_z)),
		Vector3(0.026, 0.011, 0.020), Color(0.85, 0.88, 0.96), Color(1.0, 1.0, 1.0), true)
	# Đuôi dây xanh dương nối liền trực tiếp từ mép phải nút xanh rủ chéo xuống phải (~0.044 u)
	var tail_start := Vector3(0.007, blue_bot_y + 0.004, slot_z + 0.002)
	var tail_end := Vector3(0.023, blue_bot_y - 0.036, slot_z + 0.003)
	_add_strut(b, "blue_knot", tail_start, tail_end, 0.008, 0.008, Color(0.80, 0.85, 0.94), Color(1.0, 1.0, 1.0))

	# 3. Sợi dây dù mảnh tối màu buông thẳng xuống tới nút thắt cuối dây (tại y = 0.0 khi cuộn gọn & cord_length = 1.18)
	var cord_top_y: float = blue_bot_y + 0.004
	var cord_tip_y: float = (DEFAULT_CORD_LENGTH - drop) - cord_length
	var straight_bot_y: float = cord_tip_y + END_KNOT_H
	var straight_h: float = maxf(0.02, cord_top_y - straight_bot_y)
	var straight_cy: float = straight_bot_y + straight_h * 0.5

	b.box("cord_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, straight_cy, slot_z)),
		Vector3(0.010, straight_h, 0.010), Color(0.84, 0.86, 0.90), Color(1.0, 1.0, 1.0), true)

	# 4. Nút thắt cuối dây (thân thắt phình + đuôi chóp mảnh chạm đúng cord_tip_y = 0.0 ở mặc định)
	var knot_body_h: float = 0.016
	var knot_tail_h: float = END_KNOT_H - knot_body_h
	b.box("cord_dark", Transform3D(Basis.IDENTITY, Vector3(0.0, cord_tip_y + knot_tail_h + knot_body_h * 0.5, slot_z)),
		Vector3(0.019, knot_body_h, 0.017), Color(0.80, 0.82, 0.88), Color(1.0, 1.0, 1.0), true)
	b.box("cord_dark", Transform3D(Basis.IDENTITY, Vector3(0.002, cord_tip_y + knot_tail_h * 0.5, slot_z)),
		Vector3(0.009, knot_tail_h, 0.009), Color(0.76, 0.78, 0.84), Color(0.95, 0.96, 1.0), true)


func _build_dalite_badge(half_w: float, cap_t: float, y_c: float, z_front: float) -> MeshInstance3D:
	var badge_w: float = 0.094
	var badge_h: float = 0.025
	var badge_x: float = -half_w + cap_t + 0.012 + badge_w * 0.5
	var badge_z: float = z_front + 0.0018

	var q := QuadMesh.new()
	q.size = Vector2(badge_w, badge_h)

	var mi := MeshInstance3D.new()
	mi.name = "DaLiteBadge"
	mi.mesh = q
	mi.position = Vector3(badge_x, y_c, badge_z)
	mi.material_override = _create_dalite_badge_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _create_dalite_badge_material() -> StandardMaterial3D:
	# Tạo ảnh pixel art 46x14 px cho tem đen viền bạc chữ "DA-LITE" (Nearest, không mipmap)
	var w: int = 46
	var h: int = 14
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var col_border := Color.html("#cfd5df")
	var col_bg := Color.html("#12141a")
	var col_inner := Color.html("#1b1f29")
	var col_text := Color.html("#f0f3f8")

	for y in h:
		for x in w:
			if x == 0 or x == w - 1 or y == 0 or y == h - 1:
				img.set_pixel(x, y, col_border)
			elif x == 1 or x == w - 2 or y == 1 or y == h - 2:
				img.set_pixel(x, y, col_inner)
			else:
				img.set_pixel(x, y, col_bg)

	# Font pixel 4x6 cho "DA-LITE" căn giữa
	var glyphs := {
		"D": ["1110", "1001", "1001", "1001", "1001", "1110"],
		"A": ["0110", "1001", "1001", "1111", "1001", "1001"],
		"-": ["0000", "0000", "0000", "1111", "0000", "0000"],
		"L": ["1000", "1000", "1000", "1000", "1000", "1111"],
		"I": ["1110", "0100", "0100", "0100", "0100", "1110"],
		"T": ["1111", "0100", "0100", "0100", "0100", "0100"],
		"E": ["1111", "1000", "1110", "1000", "1000", "1111"],
	}
	var label_str := "DA-LITE"
	var ox: int = 6
	var oy: int = 4
	for ci in label_str.length():
		var ch := label_str[ci]
		var rows: Array = glyphs[ch]
		for ry in rows.size():
			var row_s: String = rows[ry]
			for rx in row_s.length():
				if row_s[rx] == "1":
					img.set_pixel(ox + ci * 5 + rx, oy + ry, col_text)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.roughness = 0.32
	mat.metallic_specular = 0.65
	return mat
