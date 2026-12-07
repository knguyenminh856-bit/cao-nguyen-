@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bộ Bàn Ghế Học Sinh 2 Chỗ Khung Sắt Liền Băng Ghế (tĩnh, 0 hoạt ảnh).
## Hệ quy chiếu chuẩn: 1 u = 1 m = 32 texels, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0).
## Học sinh ngồi ở phía -Z nhìn về phía bàn (+Z). Tương thích 100% gl_compatibility / WebGL2.

const TUBE_DEFAULT := 0.026
const TOP_THICK := 0.022
const SEAT_THICK := 0.022
const BACK_THICK := 0.018
const CUBBY_THICK := 0.016
const FOOT_PAD_H := 0.015

@export_range(0.80, 1.80, 0.02) var desk_width := 1.20:
	set(v):
		desk_width = clampf(v, 0.80, 1.80)
		_queue()

@export_range(0.55, 0.85, 0.01) var desk_height := 0.74:
	set(v):
		desk_height = clampf(v, 0.55, 0.85)
		_queue()

@export_range(0.32, 0.55, 0.01) var seat_height := 0.43:
	set(v):
		seat_height = clampf(v, 0.32, 0.55)
		_queue()

@export_range(0.36, 0.58, 0.01) var desk_depth := 0.45:
	set(v):
		desk_depth = clampf(v, 0.36, 0.58)
		_queue()

@export_range(0.18, 0.32, 0.01) var seat_depth := 0.24:
	set(v):
		seat_depth = clampf(v, 0.18, 0.32)
		_queue()

@export_range(0.06, 0.22, 0.005) var seat_gap := 0.12:
	set(v):
		seat_gap = clampf(v, 0.06, 0.22)
		_queue()

@export var show_diagonal_brace := true:
	set(v):
		show_diagonal_brace = v
		_queue()

@export var show_center_divider := true:
	set(v):
		show_center_divider = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var hw := desk_width * 0.5
	var z_min := -(seat_gap + seat_depth + 0.12)
	var z_max := desk_depth + 0.02
	var r := Rect2(-hw, z_min, desk_width, z_max - z_min)
	if not is_inside_tree():
		return Rect2(position.x + r.position.x, position.z + r.position.y, r.size.x, r.size.y)
	return _xz_bounds(r)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = Kit.materials().duplicate()
	mats["go_mat_ban"] = Kit._smat(6, ["#966b38", "#ab7f45", "#be9252", "#cfa462"], {
		"texel": 32.0, "rough": 0.58, "spec": 0.22, "bump": 0.06,
	})
	mats["go_ngan_ban"] = Kit._smat(6, ["#724d31", "#8c613d", "#a6774b", "#bd8e5c"], {
		"texel": 32.0, "rough": 0.68, "spec": 0.16, "bump": 0.08,
	})
	mats["sat_khung"] = Kit._smat(11, ["#4d5663", "#697382", "#858f9e", "#a2acb8"], {
		"texel": 32.0, "rough": 0.48, "spec": 0.36, "bump": 0.04,
	})
	mats["nhua_den"] = Kit._smat(10, ["#14151a", "#202229", "#2e313b", "#404450"], {
		"texel": 32.0, "rough": 0.58, "spec": 0.32, "bump": 0.08,
	})
	mats["vit_bac"] = Kit._smat(11, ["#464e58", "#65707d", "#8894a1", "#adb8c4"], {
		"texel": 32.0, "rough": 0.26, "spec": 0.68, "bump": 0.04,
	})
	b.mats = mats

	var tube := TUBE_DEFAULT
	var ht := tube * 0.5
	var frame_x := maxf(0.28, desk_width * 0.5 - 0.05)

	# Tọa độ trục Z chuẩn hoá để khe đứng lên ngồi xuống giữa bàn và ghế chuẩn thực tế (~0.12 u)
	var desk_z_rear := 0.0
	var desk_z_front := desk_depth
	var desk_z_mid := (desk_z_rear + desk_z_front) * 0.5

	var seat_z_front := -seat_gap
	var seat_z_rear := -(seat_gap + seat_depth)
	var seat_z_mid := (seat_z_front + seat_z_rear) * 0.5

	# Tọa độ Y của mặt bàn, hộc ngăn bàn và mặt ghế
	var desk_top_y := desk_height
	var desk_bot_y := desk_top_y - TOP_THICK
	var rail_top_y := desk_bot_y
	var rail_bot_y := rail_top_y - tube

	var cubby_top_y := desk_bot_y
	var cubby_bot_y := maxf(seat_height + 0.10, desk_bot_y - 0.138)
	var cubby_shelf_top_y := cubby_bot_y + CUBBY_THICK
	var cubby_rail_top_y := cubby_bot_y
	var cubby_rail_bot_y := cubby_rail_top_y - tube

	var seat_top_y := seat_height
	var seat_bot_y := seat_top_y - SEAT_THICK
	var seat_rail_top_y := seat_bot_y
	var seat_rail_bot_y := seat_rail_top_y - tube

	# Tọa độ chân bàn & trụ ghế trên thanh trượt sàn
	var z_leg_rear := desk_z_rear + 0.030
	var z_leg_front := desk_z_front - 0.045
	var z_seat_post := seat_z_mid
	var z_runner_rear := seat_z_rear - 0.030
	var z_runner_front := z_leg_front + 0.017

	var y_runner_bot := FOOT_PAD_H
	var y_runner_top := FOOT_PAD_H + tube

	var col_steel_lo := Color(0.78, 0.80, 0.84)
	var col_steel_hi := Color(1.00, 1.00, 1.00)
	var col_wood_lo := Color(0.86, 0.83, 0.86)
	var col_wood_hi := Color(1.00, 1.00, 1.00)
	var col_cubby_lo := Color(0.76, 0.72, 0.74)
	var col_cubby_hi := Color(0.95, 0.94, 0.92)
	var col_dark := Color(0.92, 0.92, 0.94)

	# -------------------------------------------------------------------------
	# 1. KHUNG SẮT HỘP SƠN TĨNH ĐIỆN XÁM BẠC (2 khung hai bên + giằng ngang X)
	# -------------------------------------------------------------------------
	var back_tilt := deg_to_rad(-10.0)
	var sin_t := sin(deg_to_rad(10.0))
	var cos_t := cos(deg_to_rad(10.0))

	# Tọa độ đường tâm tay sắt uốn cong chữ L liền thanh đỡ mặt ghế (mặt phẳng YZ, y = 0.395 u)
	var arm_start_y := (seat_rail_bot_y + seat_rail_top_y) * 0.5
	var arm_bend_r := 0.045
	var arm_bend_z := seat_z_rear - 0.003
	var arm_arc_cy := arm_start_y + arm_bend_r
	var arm_arc_end_z := arm_bend_z - arm_bend_r * cos_t
	var arm_arc_end_y := arm_arc_cy + arm_bend_r * sin_t
	var arm_top_y := desk_top_y + 0.050
	var arm_top_z := arm_arc_end_z - (arm_top_y - arm_arc_end_y) * (sin_t / cos_t)

	for side: float in [-1.0, 1.0]:
		var sx: float = side * frame_x

		# Thanh trượt ngang sát sàn (y = 0.015 .. 0.041)
		_box_span(b, "sat_khung", sx - ht, sx + ht, y_runner_bot, y_runner_top, z_runner_rear, z_runner_front, col_steel_lo, col_steel_hi, true)

		# 2 đế chân nhựa đen (y = 0.000 .. 0.015) nâng thanh trượt khỏi mặt sàn
		_box_span(b, "nhua_den", sx - 0.015, sx + 0.015, 0.0, FOOT_PAD_H, z_runner_rear + 0.005, z_runner_rear + 0.045, col_dark, col_dark, true)
		_box_span(b, "nhua_den", sx - 0.015, sx + 0.015, 0.0, FOOT_PAD_H, z_leg_front - 0.022, z_leg_front + 0.018, col_dark, col_dark, true)

		# Nút bịt nhựa đen ở 2 đầu thanh trượt sàn
		_box_span(b, "nhua_den", sx - 0.0135, sx + 0.0135, y_runner_bot - 0.0005, y_runner_top + 0.0005, z_runner_rear - 0.005, z_runner_rear, col_dark, col_dark, true)
		_box_span(b, "nhua_den", sx - 0.0135, sx + 0.0135, y_runner_bot - 0.0005, y_runner_top + 0.0005, z_runner_front, z_runner_front + 0.005, col_dark, col_dark, true)

		# 2 chân đứng đỡ bàn (trước & sau)
		_box_span(b, "sat_khung", sx - ht, sx + ht, y_runner_top, rail_bot_y, z_leg_rear - ht, z_leg_rear + ht, col_steel_lo, col_steel_hi, false)
		_box_span(b, "sat_khung", sx - ht, sx + ht, y_runner_top, rail_bot_y, z_leg_front - ht, z_leg_front + ht, col_steel_lo, col_steel_hi, false)

		# Thanh ngang đỡ mặt bàn + nút bịt 2 đầu
		var top_rail_z0 := desk_z_rear + 0.008
		var top_rail_z1 := z_leg_front + ht
		_box_span(b, "sat_khung", sx - ht, sx + ht, rail_bot_y, rail_top_y, top_rail_z0, top_rail_z1, col_steel_lo, col_steel_hi, true)
		_box_span(b, "nhua_den", sx - 0.0135, sx + 0.0135, rail_bot_y - 0.0005, rail_top_y + 0.0005, top_rail_z0 - 0.005, top_rail_z0, col_dark, col_dark, true)
		_box_span(b, "nhua_den", sx - 0.0135, sx + 0.0135, rail_bot_y - 0.0005, rail_top_y + 0.0005, top_rail_z1, top_rail_z1 + 0.005, col_dark, col_dark, true)

		# Thanh ngang đỡ đáy hộc ngăn bàn (hẹp hơn 1 mm mỗi bên X để tránh Z-fighting với chân đứng)
		_box_span(b, "sat_khung", sx - (ht - 0.001), sx + (ht - 0.001), cubby_rail_bot_y, cubby_rail_top_y, z_leg_rear + ht, z_leg_front - ht, col_steel_lo, col_steel_hi, true)

		# Trụ đứng đỡ băng ghế (hàn thẳng vào mặt dưới thanh đỡ mặt ghế)
		_box_span(b, "sat_khung", sx - ht, sx + ht, y_runner_top, seat_rail_bot_y, z_seat_post - ht, z_seat_post + ht, col_steel_lo, col_steel_hi, false)

		# Thanh sắt giằng chéo dưới gầm bàn (neo gọn vào tâm thanh trượt sàn và tâm chân bàn sau)
		if show_diagonal_brace:
			var brace_pts: Array[Vector2] = [
				Vector2(z_seat_post + 0.045, y_runner_bot + ht),
				Vector2(z_leg_rear, cubby_rail_bot_y + ht),
			]
			_emit_bent_tube_yz(b, "sat_khung", sx, ht - 0.0012, brace_pts, col_steel_lo, col_steel_hi, false)

		# Tay sắt hộp uốn cong chữ L liền mạch làm thanh đỡ mặt ghế (Z_front -> bo cong -> tựa lưng 10°)
		var seat_rail_z1 := seat_z_front - 0.018
		var arm_pts: Array[Vector2] = [Vector2(seat_rail_z1, arm_start_y)]
		var arc_segs := 7
		for i in range(arc_segs + 1):
			var u := float(i) / float(arc_segs)
			var ang := lerpf(-PI * 0.5, -PI - deg_to_rad(10.0), u)
			var pz := arm_bend_z + cos(ang) * arm_bend_r
			var py := arm_arc_cy + sin(ang) * arm_bend_r
			arm_pts.append(Vector2(pz, py))
		arm_pts.append(Vector2(arm_top_z, arm_top_y))
		_emit_bent_tube_yz(b, "sat_khung", sx, ht, arm_pts, col_steel_lo, col_steel_hi, true)

		# Nút bịt nhựa đen ở đầu trước thanh đỡ ghế và đỉnh tay sắt tựa lưng
		_box_span(b, "nhua_den", sx - 0.0135, sx + 0.0135, seat_rail_bot_y - 0.0005, seat_rail_top_y + 0.0005, seat_rail_z1, seat_rail_z1 + 0.005, col_dark, col_dark, true)
		var cap_xf := Transform3D(
			Basis(Vector3.RIGHT, back_tilt),
			Vector3(sx, arm_top_y + 0.0025 * cos_t, arm_top_z - 0.0025 * sin_t)
		)
		b.box("nhua_den", cap_xf, Vector3(0.027, 0.005, 0.027), col_dark, col_dark, true)

	# Thanh giằng ngang trục X nối hai khung (tránh che mở ngăn bàn và tránh vướng đầu gối)
	var span_x0 := -frame_x + ht
	var span_x1 := frame_x - ht
	# Giằng dưới đáy ngăn bàn phía sau (-Z) và phía trước (+Z)
	_box_span(b, "sat_khung", span_x0, span_x1, cubby_rail_bot_y, cubby_rail_top_y, z_leg_rear - ht + 0.001, z_leg_rear + ht - 0.001, col_steel_lo, col_steel_hi, true)
	_box_span(b, "sat_khung", span_x0, span_x1, cubby_rail_bot_y, cubby_rail_top_y, z_leg_front - ht + 0.001, z_leg_front + ht - 0.001, col_steel_lo, col_steel_hi, true)
	# Giằng trên dưới mặt bàn phía trước (+Z)
	_box_span(b, "sat_khung", span_x0, span_x1, rail_bot_y, rail_top_y, z_leg_front - ht + 0.001, z_leg_front + ht - 0.001, col_steel_lo, col_steel_hi, true)
	# Giằng dưới băng ghế ngồi
	_box_span(b, "sat_khung", span_x0, span_x1, seat_rail_bot_y, seat_rail_top_y, z_seat_post - ht + 0.001, z_seat_post + ht - 0.001, col_steel_lo, col_steel_hi, true)

	# -------------------------------------------------------------------------
	# 2. MẶT BÀN & HỘC NGĂN BÀN GỖ SỒI VÀNG ẤM (bottom = true toàn bộ)
	# -------------------------------------------------------------------------
	var top_xf := Transform3D(Basis(), Vector3(0.0, desk_bot_y + TOP_THICK * 0.5, desk_z_mid))
	_emit_rounded_board(b, "go_mat_ban", top_xf, Vector3(desk_width, TOP_THICK, desk_depth), 0.020, 5, col_wood_lo, col_wood_hi, true)

	# Hộc ngăn bàn: lùi vào phía trong 2 khung sắt (X = ±(frame_x - ht - 0.002))
	var cubby_x_out := frame_x - ht - 0.002
	var cubby_x_in := cubby_x_out - CUBBY_THICK
	var cubby_z_rear := desk_z_rear + 0.020
	var cubby_z_front := z_leg_front + ht - 0.002
	var cubby_z_in_front := cubby_z_front - CUBBY_THICK

	# Tấm đáy ngăn bàn
	_box_span(b, "go_ngan_ban", -cubby_x_out, cubby_x_out, cubby_bot_y, cubby_shelf_top_y, cubby_z_rear, cubby_z_front, col_cubby_lo, col_cubby_hi, true)
	# 2 vách gỗ bên (thụt nhẹ bên trong khung sắt)
	_box_span(b, "go_ngan_ban", -cubby_x_out, -cubby_x_in, cubby_shelf_top_y, cubby_top_y, cubby_z_rear, cubby_z_in_front, col_cubby_lo, col_cubby_hi, true)
	_box_span(b, "go_ngan_ban", cubby_x_in, cubby_x_out, cubby_shelf_top_y, cubby_top_y, cubby_z_rear, cubby_z_in_front, col_cubby_lo, col_cubby_hi, true)
	# Vách chắn phía trước (+Z), hở hoàn toàn phía người ngồi (-Z)
	_box_span(b, "go_ngan_ban", -cubby_x_out, cubby_x_out, cubby_shelf_top_y, cubby_top_y, cubby_z_in_front, cubby_z_front, col_cubby_lo, col_cubby_hi, true)
	# Vách ngăn đứng chính giữa (X = 0) chia 2 hộc sách vở
	if show_center_divider:
		_box_span(b, "go_ngan_ban", -CUBBY_THICK * 0.5, CUBBY_THICK * 0.5, cubby_shelf_top_y, cubby_top_y, cubby_z_rear + 0.002, cubby_z_in_front, col_cubby_lo, col_cubby_hi, true)

	# -------------------------------------------------------------------------
	# 3. MẶT GHẾ BĂNG DÀI & TỰA LƯNG GỖ VÀNG TƯƠI (bottom = true toàn bộ)
	# -------------------------------------------------------------------------
	var seat_xf := Transform3D(Basis(), Vector3(0.0, seat_bot_y + SEAT_THICK * 0.5, seat_z_mid))
	_emit_rounded_board(b, "go_mat_ban", seat_xf, Vector3(desk_width, SEAT_THICK, seat_depth), 0.018, 5, col_wood_lo, col_wood_hi, true)

	# Ván tựa lưng gỗ (nghiêng 10° theo tay sắt, mặt sau áp khít vào mặt +Z của tay sắt)
	var back_h := 0.16
	var back_cy := clampf(desk_height - 0.03, seat_height + 0.22, desk_height - 0.01)
	var arm_z_at_back := arm_arc_end_z - (back_cy - arm_arc_end_y) * (sin_t / cos_t)
	var back_cz := arm_z_at_back + (ht + BACK_THICK * 0.5) / cos_t
	var back_basis := Basis(Vector3.RIGHT, back_tilt)
	# Trong local của ván tựa lưng bo góc trên mặt phẳng XY, ta xoay +90° quanh X để chiều dày nằm dọc trục Z
	var back_board_xf := Transform3D(back_basis * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, back_cy, back_cz))
	_emit_rounded_board(b, "go_mat_ban", back_board_xf, Vector3(desk_width, BACK_THICK, back_h), 0.018, 5, col_wood_lo, col_wood_hi, true)

	# -------------------------------------------------------------------------
	# 4. ĐINH VÍT BẮT KHUNG SẮT (4 cặp mặt bàn, 2 cặp mặt ghế, 2 cặp tựa lưng)
	# -------------------------------------------------------------------------
	for side: float in [-1.0, 1.0]:
		var sx: float = side * frame_x
		# 4 cặp bulông đen + vít bạc nhỏ chìm trên mặt bàn
		_emit_screw(b, "nhua_den", Vector3(sx, desk_top_y, z_leg_rear + 0.002), Vector3.UP, 0.0085, 0.0028)
		_emit_screw(b, "vit_bac", Vector3(sx, desk_top_y, z_leg_rear + 0.026), Vector3.UP, 0.0055, 0.0024)
		_emit_screw(b, "nhua_den", Vector3(sx, desk_top_y, z_leg_front - 0.003), Vector3.UP, 0.0085, 0.0028)
		_emit_screw(b, "vit_bac", Vector3(sx, desk_top_y, z_leg_front - 0.027), Vector3.UP, 0.0055, 0.0024)

		# 2 cặp vít đen hai đầu mặt ghế băng
		_emit_screw(b, "nhua_den", Vector3(sx, seat_top_y, seat_z_mid - 0.055), Vector3.UP, 0.0060, 0.0022)
		_emit_screw(b, "nhua_den", Vector3(sx, seat_top_y, seat_z_mid + 0.055), Vector3.UP, 0.0060, 0.0022)

		# 2 cặp vít đen bắt tấm tựa lưng vào 2 tay sắt
		var back_n := (back_basis * Vector3.BACK).normalized()
		var back_u := (back_basis * Vector3.UP).normalized()
		var back_face_c := Vector3(sx, back_cy, back_cz) + back_n * (BACK_THICK * 0.5)
		_emit_screw(b, "nhua_den", back_face_c + back_u * 0.038, back_n, 0.0055, 0.0020)
		_emit_screw(b, "nhua_den", back_face_c - back_u * 0.038, back_n, 0.0055, 0.0020)

	root.add_child(b.commit("BanGheHocSinh", true))


func _box_span(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color, bottom: bool) -> void:
	var sx := absf(x1 - x0)
	var sy := absf(y1 - y0)
	var sz := absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis(), ctr), Vector3(sx, sy, sz), lo, hi, bottom)


func _emit_screw(b: Builder, key: String, pos: Vector3, normal: Vector3, radius: float, height: float) -> void:
	var n := normal.normalized()
	var ref_z := Vector3.BACK if absf(n.y) > 0.9 else Vector3.UP
	var x_ax := ref_z.cross(n).normalized()
	var z_ax := x_ax.cross(n).normalized()
	var basis := Basis(x_ax, n, z_ax)
	b.prism(key, Transform3D(basis, pos - n * 0.0004), 8, radius, radius * 0.92, height, Color(0.85, 0.85, 0.88), Color.WHITE, true)


## Dựng tấm gỗ chữ nhật bo tròn 4 góc trong mặt phẳng XZ cục bộ của `xf` (bottom = true để không hở khi nhìn từ dưới).
func _emit_rounded_board(b: Builder, key: String, xf: Transform3D, size: Vector3, radius: float, segs: int, lo: Color, hi: Color, bottom: bool) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var r := clampf(radius, 0.002, minf(hx, hz) * 0.45)

	var ring: Array[Vector2] = []
	var corners := [
		[Vector2(hx - r, hz - r), 0.0, PI * 0.5],
		[Vector2(-(hx - r), hz - r), PI * 0.5, PI],
		[Vector2(-(hx - r), -(hz - r)), PI, PI * 1.5],
		[Vector2(hx - r, -(hz - r)), PI * 1.5, TAU],
	]
	for c_info in corners:
		var cc: Vector2 = c_info[0]
		var a0: float = c_info[1]
		var a1: float = c_info[2]
		for k in range(segs + 1):
			var ang := lerpf(a0, a1, float(k) / float(segs))
			ring.append(cc + Vector2(cos(ang), sin(ang)) * r)

	var n := ring.size()
	var top_n := (xf.basis * Vector3.UP).normalized()
	var bot_n := -top_n
	var top_c := xf * Vector3(0.0, hy, 0.0)
	var bot_c := xf * Vector3(0.0, -hy, 0.0)

	for i in n:
		var j := (i + 1) % n
		var p0 := ring[i]
		var p1 := ring[j]
		var t0 := xf * Vector3(p0.x, hy, p0.y)
		var t1 := xf * Vector3(p1.x, hy, p1.y)
		var b0 := xf * Vector3(p0.x, -hy, p0.y)
		var b1 := xf * Vector3(p1.x, -hy, p1.y)

		b.tri(key, [top_c, t0, t1], [top_n, top_n, top_n], Builder.NO_UV, [hi, hi, hi])
		if bottom:
			b.tri(key, [bot_c, b1, b0], [bot_n, bot_n, bot_n], Builder.NO_UV, [lo, lo, lo])

		var edge_2d := p1 - p0
		if edge_2d.length_squared() > 1e-10:
			var out_2d := Vector2(edge_2d.y, -edge_2d.x).normalized()
			var sn := (xf.basis * Vector3(out_2d.x, 0.0, out_2d.y)).normalized()
			b.quad(key, b0, b1, t1, t0, sn, lo, hi)


## Quét ống hộp vuông theo đường gấp khúc/cong trong mặt phẳng YZ tại `x_center` (tránh xoắn normal & hở mặt).
func _emit_bent_tube_yz(b: Builder, key: String, x_center: float, half_w: float, pts_yz: Array[Vector2], lo: Color, hi: Color, cap_ends: bool) -> void:
	var n := pts_yz.size()
	if n < 2:
		return

	var top_pts: Array[Vector2] = []
	var bot_pts: Array[Vector2] = []
	top_pts.resize(n)
	bot_pts.resize(n)

	for i in n:
		var t_dir := Vector2.ZERO
		var n_perp := Vector2.ZERO
		var miter := 1.0
		if i == 0:
			t_dir = (pts_yz[1] - pts_yz[0]).normalized()
			n_perp = Vector2(-t_dir.y, t_dir.x)
		elif i == n - 1:
			t_dir = (pts_yz[n - 1] - pts_yz[n - 2]).normalized()
			n_perp = Vector2(-t_dir.y, t_dir.x)
		else:
			var t0 := (pts_yz[i] - pts_yz[i - 1]).normalized()
			var t1 := (pts_yz[i + 1] - pts_yz[i]).normalized()
			var n0 := Vector2(-t0.y, t0.x)
			var n1 := Vector2(-t1.y, t1.x)
			var n_sum := n0 + n1
			if n_sum.length_squared() < 1e-6:
				n_perp = n0
			else:
				n_perp = n_sum.normalized()
				miter = minf(1.8, 1.0 / maxf(0.55, n_perp.dot(n0)))
		var off := n_perp * (half_w * miter)
		top_pts[i] = pts_yz[i] + off
		bot_pts[i] = pts_yz[i] - off

	var x0 := x_center - half_w
	var x1 := x_center + half_w

	for i in range(n - 1):
		var t0 := top_pts[i]
		var t1 := top_pts[i + 1]
		var b0 := bot_pts[i]
		var b1 := bot_pts[i + 1]

		var seg := (pts_yz[i + 1] - pts_yz[i]).normalized()
		var n_out_top := Vector3(0.0, seg.x, -seg.y).normalized()
		if n_out_top.dot(Vector3(0.0, t0.y - b0.y, t0.x - b0.x)) < 0.0:
			n_out_top = -n_out_top
		var n_out_bot := -n_out_top

		var v_x0_b0 := Vector3(x0, b0.y, b0.x)
		var v_x1_b0 := Vector3(x1, b0.y, b0.x)
		var v_x0_b1 := Vector3(x0, b1.y, b1.x)
		var v_x1_b1 := Vector3(x1, b1.y, b1.x)

		var v_x0_t0 := Vector3(x0, t0.y, t0.x)
		var v_x1_t0 := Vector3(x1, t0.y, t0.x)
		var v_x0_t1 := Vector3(x0, t1.y, t1.x)
		var v_x1_t1 := Vector3(x1, t1.y, t1.x)

		var c_b0 := lo.lerp(hi, clampf(b0.y, 0.0, 1.0))
		var c_t0 := lo.lerp(hi, clampf(t0.y, 0.0, 1.0))

		# Mặt -X và +X
		b.quad(key, v_x0_b0, v_x0_b1, v_x0_t1, v_x0_t0, Vector3.LEFT, c_b0, c_t0)
		b.quad(key, v_x1_b0, v_x1_b1, v_x1_t1, v_x1_t0, Vector3.RIGHT, c_b0, c_t0)
		# Mặt trên (+N) và dưới (-N)
		b.quad(key, v_x0_t0, v_x1_t0, v_x1_t1, v_x0_t1, n_out_top, c_t0, c_t0)
		b.quad(key, v_x0_b0, v_x1_b0, v_x1_b1, v_x0_b1, n_out_bot, c_b0, c_b0)

	if cap_ends:
		var s0 := (pts_yz[1] - pts_yz[0]).normalized()
		var n_start := Vector3(0.0, -s0.y, -s0.x).normalized()
		b.quad(key, Vector3(x0, bot_pts[0].y, bot_pts[0].x), Vector3(x1, bot_pts[0].y, bot_pts[0].x), Vector3(x1, top_pts[0].y, top_pts[0].x), Vector3(x0, top_pts[0].y, top_pts[0].x), n_start, lo, hi)

		var s1 := (pts_yz[n - 1] - pts_yz[n - 2]).normalized()
		var n_end := Vector3(0.0, s1.y, s1.x).normalized()
		var last := n - 1
		b.quad(key, Vector3(x0, bot_pts[last].y, bot_pts[last].x), Vector3(x1, bot_pts[last].y, bot_pts[last].x), Vector3(x1, top_pts[last].y, top_pts[last].x), Vector3(x0, top_pts[last].y, top_pts[last].x), n_end, lo, hi)
