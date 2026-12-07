@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bộ Máng Đèn Tuýp LED / Huỳnh Quang Lớp Học 1m2 (`models/noi_that_lop_hoc/bo_den_tuyp_led/`).
## Gốc Origin (0, 0, 0) tại tâm mặt đáy thân đèn (min_y = 0.0), hướng chiếu chính +Z.
## Hỗ trợ ceiling_hung = false (gắn tường trên bảng như IMG_5209) và ceiling_hung = true (treo trần).
## Tỉ lệ chuẩn: 1 unit = 1 m = 32 texels, 0 hoạt ảnh, tương thích 100% gl_compatibility / WebGL2.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")
const CLASSROOM_MOUNT_Y := 2.75

@export_range(0.40, 2.40, 0.02) var tube_length := 1.22:
	set(v):
		tube_length = clampf(v, 0.40, 2.40)
		_queue()

@export var is_lit := true:
	set(v):
		is_lit = v
		_queue()

@export var ceiling_hung := false:
	set(v):
		ceiling_hung = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_x := (tube_length + 0.02) * 0.5
	var r := Rect2(-half_x, -0.028, half_x * 2.0, 0.056) if ceiling_hung else Rect2(-half_x, -0.023, half_x * 2.0, 0.079)
	if not is_inside_tree():
		return Rect2(position.x + r.position.x, position.z + r.position.y, r.size.x, r.size.y)
	return _xz_bounds(r)


func _mode_xf() -> Transform3D:
	if ceiling_hung:
		return Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.056, -0.028))
	return Transform3D.IDENTITY


func _build_materials() -> Dictionary:
	var mats: Dictionary = Palette.materials().duplicate()
	# Thân máng thép sơn tĩnh điện trắng kem xám nhẹ (albedo trung tính chống cháy trắng dưới ACES, tách bật ống tuýp)
	mats["mang_thep_kem_xam"] = Kit._smat(11, ["#5e636e", "#7d8089", "#a3a4a6", "#bfbcb2"], {
		"texel": 32.0,
		"rough": 0.66,
		"spec": 0.28,
		"bump": 0.03,
	})
	# Nẹp cạnh gấp mép, nắp bịt đầu máng & bát kẹp gài thép sơn xám kem đậm hơn
	mats["nap_nep_xam"] = Kit._smat(11, ["#414552", "#5e626d", "#808389", "#9e9c95"], {
		"texel": 32.0,
		"rough": 0.62,
		"spec": 0.34,
		"bump": 0.04,
	})
	# Đui đèn nhựa trắng (tombstones) & hộp/nẹp máng điện nhỏ
	mats["dui_nhua_trang"] = Kit._smat(11, ["#727784", "#989ca6", "#bdbec0", "#d8d6ce"], {
		"texel": 32.0,
		"rough": 0.50,
		"spec": 0.42,
		"bump": 0.02,
	})
	# Khe cài tiếp điểm tối trong lòng đui đèn
	mats["khe_tiep_diem"] = Kit._smat(11, ["#262932", "#353944", "#464b58", "#5a606e"], {
		"texel": 32.0,
		"rough": 0.78,
		"spec": 0.25,
		"bump": 0.02,
	})
	# Vòng cổ bóng tuýp nhôm xước bạc
	mats["co_nhom_bac"] = Kit._smat(11, ["#444c58", "#747e8c", "#a8b2be", "#d8e0e6"], {
		"texel": 32.0,
		"rough": 0.28,
		"spec": 0.88,
		"bump": 0.02,
	})
	# Gờ vòng & chân tiếp điểm đồng mờ tinh tế
	mats["chan_dong"] = Kit._smat(11, ["#584c38", "#7e6e50", "#a6926a", "#cbb68a"], {
		"texel": 32.0,
		"rough": 0.30,
		"spec": 0.85,
		"bump": 0.02,
	})
	# Ống tuýp LED trắng sáng ấm áp tinh khiết (is_lit = true)
	mats["ong_tuyp_sang"] = Kit._smat(11, ["#cbc7be", "#e4e0d8", "#f7f4ec", "#fffdf6"], {
		"texel": 32.0,
		"rough": 0.20,
		"spec": 0.60,
		"bump": 0.0,
		"emissive": 1.08,
		"emit_color": Color(1.0, 0.975, 0.91),
	})
	# Ống tuýp thủy tinh mờ trắng sữa khi tắt (is_lit = false)
	mats["ong_tuyp_tat"] = Kit._smat(11, ["#7c8694", "#9ea8b4", "#c2cad2", "#dce2e6"], {
		"texel": 32.0,
		"rough": 0.22,
		"spec": 0.78,
		"bump": 0.0,
		"emissive": 0.0,
	})
	return mats


func _quad_xf(b: Builder, xf: Transform3D, key: String, a: Vector3, bb: Vector3, c: Vector3, d: Vector3, n: Vector3, lo: Color, hi: Color) -> void:
	var nw := (xf.basis * n).normalized()
	b.quad(key, xf * a, xf * bb, xf * c, xf * d, nw, lo, hi)


func _box_xf(b: Builder, xf: Transform3D, key: String, pos: Vector3, size: Vector3, lo: Color, hi: Color) -> void:
	b.box(key, xf * Transform3D(Basis.IDENTITY, pos), size, lo, hi, true)


func _trapezoid_x(b: Builder, xf: Transform3D, key: String, x0: float, x1: float, z_back: float, z_step: float, z_front: float, y_back_lo: float, y_back_hi: float, y_front_lo: float, y_front_hi: float, lo: Color, hi: Color) -> void:
	var n_back := Vector3.FORWARD
	var n_front := Vector3.BACK
	var n_bot_lip := Vector3.DOWN
	var n_top_lip := Vector3.UP
	var n_bot_slope := Vector3(0.0, -(z_front - z_step), y_front_lo - y_back_lo).normalized()
	var n_top_slope := Vector3(0.0, (z_front - z_step), y_back_hi - y_front_hi).normalized()
	var mid_col := lo.lerp(hi, 0.5)

	# Mặt lưng (-Z)
	_quad_xf(b, xf, key,
		Vector3(x0, y_back_lo, z_back), Vector3(x1, y_back_lo, z_back),
		Vector3(x1, y_back_hi, z_back), Vector3(x0, y_back_hi, z_back),
		n_back, lo, hi)

	# Mặt đáy phẳng mép gấp (-Y)
	_quad_xf(b, xf, key,
		Vector3(x0, y_back_lo, z_back), Vector3(x0, y_back_lo, z_step),
		Vector3(x1, y_back_lo, z_step), Vector3(x1, y_back_lo, z_back),
		n_bot_lip, lo, lo)

	# Mặt vát đáy dưới (-Y / +Z)
	_quad_xf(b, xf, key,
		Vector3(x0, y_back_lo, z_step), Vector3(x0, y_front_lo, z_front),
		Vector3(x1, y_front_lo, z_front), Vector3(x1, y_back_lo, z_step),
		n_bot_slope, lo, mid_col)

	# Mặt trước (+Z)
	_quad_xf(b, xf, key,
		Vector3(x0, y_front_lo, z_front), Vector3(x1, y_front_lo, z_front),
		Vector3(x1, y_front_hi, z_front), Vector3(x0, y_front_hi, z_front),
		n_front, mid_col, hi)

	# Mặt vát đỉnh trên (+Y / +Z)
	_quad_xf(b, xf, key,
		Vector3(x0, y_front_hi, z_front), Vector3(x0, y_back_hi, z_step),
		Vector3(x1, y_back_hi, z_step), Vector3(x1, y_front_hi, z_front),
		n_top_slope, mid_col, hi)

	# Mặt đỉnh phẳng mép gấp (+Y)
	_quad_xf(b, xf, key,
		Vector3(x0, y_back_hi, z_step), Vector3(x0, y_back_hi, z_back),
		Vector3(x1, y_back_hi, z_back), Vector3(x1, y_back_hi, z_step),
		n_top_lip, hi, hi)

	# 2 mặt bịt đầu (±X) kín hoàn toàn
	for sx: float in [-1.0, 1.0]:
		var x_end := x0 if sx < 0.0 else x1
		var nx := Vector3(sx, 0.0, 0.0)
		_quad_xf(b, xf, key,
			Vector3(x_end, y_back_lo, z_back), Vector3(x_end, y_back_lo, z_step),
			Vector3(x_end, y_back_hi, z_step), Vector3(x_end, y_back_hi, z_back),
			nx, lo, hi)
		_quad_xf(b, xf, key,
			Vector3(x_end, y_back_lo, z_step), Vector3(x_end, y_front_lo, z_front),
			Vector3(x_end, y_front_hi, z_front), Vector3(x_end, y_back_hi, z_step),
			nx, lo, hi)


func _cylinder_x(b: Builder, xf: Transform3D, key: String, x0: float, x1: float, y_c: float, z_c: float, radius: float, sides: int, lo: Color, hi: Color, smooth_normals: bool = true) -> void:
	var c0 := xf * Vector3(x0, y_c, z_c)
	var c1 := xf * Vector3(x1, y_c, z_c)
	var nx0 := (xf.basis * Vector3.LEFT).normalized()
	var nx1 := (xf.basis * Vector3.RIGHT).normalized()
	var c_mid := lo.lerp(hi, 0.5)

	for i in sides:
		var a0 := TAU * float(i) / float(sides)
		var a1 := TAU * float(i + 1) / float(sides)
		var am := (a0 + a1) * 0.5

		var dy0 := sin(a0)
		var dz0 := cos(a0)
		var dy1 := sin(a1)
		var dz1 := cos(a1)

		var p00 := xf * Vector3(x0, y_c + dy0 * radius, z_c + dz0 * radius)
		var p01 := xf * Vector3(x0, y_c + dy1 * radius, z_c + dz1 * radius)
		var p11 := xf * Vector3(x1, y_c + dy1 * radius, z_c + dz1 * radius)
		var p10 := xf * Vector3(x1, y_c + dy0 * radius, z_c + dz0 * radius)

		var n0 := (xf.basis * Vector3(0.0, dy0, dz0)).normalized()
		var n1 := (xf.basis * Vector3(0.0, dy1, dz1)).normalized()
		var nm := (xf.basis * Vector3(0.0, sin(am), cos(am))).normalized()
		if not smooth_normals:
			n0 = nm
			n1 = nm

		var k0 := clampf(dy0 * 0.5 + 0.5, 0.0, 1.0)
		var k1 := clampf(dy1 * 0.5 + 0.5, 0.0, 1.0)
		var col0 := lo.lerp(hi, k0)
		var col1 := lo.lerp(hi, k1)

		b.tri(key, [p00, p01, p11], [n0, n1, n1], Builder.NO_UV, [col0, col1, col1])
		b.tri(key, [p00, p11, p10], [n0, n1, n0], Builder.NO_UV, [col0, col1, col0])

		b.tri(key, [c0, p01, p00], [nx0, nx0, nx0], Builder.NO_UV, [c_mid, col1, col0])
		b.tri(key, [c1, p10, p11], [nx1, nx1, nx1], Builder.NO_UV, [c_mid, col0, col1])


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = _build_materials()

	var xf := _mode_xf()
	var total_len := tube_length + 0.02
	var half_len := total_len * 0.5
	var cap_len := 0.011
	var body_half := half_len - cap_len

	var ao_lo := Color(0.80, 0.82, 0.87)
	var ao_mid := Color(0.92, 0.93, 0.95)
	var ao_hi := Color.WHITE

	# 1. Thân máng thép dập vát hình thang (1.24 x 0.056 x 0.038 u, bottom = true)
	_trapezoid_x(b, xf, "mang_thep_kem_xam", -body_half, body_half, -0.019, -0.013, 0.019, 0.0, 0.056, 0.010, 0.046, ao_lo, ao_hi)

	# Nẹp cạnh gấp mép dọc trên/dưới ở mép mặt trước & gờ tăng cứng giữa máng (tách offset 0.0015u tránh Z-fighting)
	var rim_len := body_half * 2.0
	_box_xf(b, xf, "nap_nep_xam", Vector3(0.0, 0.0100, 0.0190), Vector3(rim_len, 0.0028, 0.0036), ao_lo, ao_mid)
	_box_xf(b, xf, "nap_nep_xam", Vector3(0.0, 0.0460, 0.0190), Vector3(rim_len, 0.0028, 0.0036), ao_mid, ao_hi)
	_box_xf(b, xf, "nap_nep_xam", Vector3(0.0, 0.0280, 0.0202), Vector3(rim_len - 0.04, 0.0070, 0.0024), ao_mid, ao_hi)

	# 2 nắp bịt đầu máng (±X, giữ min_y = 0.0, nhô gân dập dọc nhẹ)
	for sx: float in [-1.0, 1.0]:
		var cx0 := (-half_len) if sx < 0.0 else body_half
		var cx1 := (-body_half) if sx < 0.0 else half_len
		_trapezoid_x(b, xf, "nap_nep_xam", cx0, cx1, -0.0202, -0.0130, 0.0206, 0.0, 0.0572, 0.0085, 0.0475, ao_lo, ao_hi)
		var rib_x := (-half_len - 0.0010) if sx < 0.0 else (half_len + 0.0010)
		_box_xf(b, xf, "nap_nep_xam", Vector3(rib_x, 0.028, 0.004), Vector3(0.0020, 0.028, 0.022), ao_lo, ao_hi)

	# 2 bát kẹp gài tường/trần (đặt ở ±0.34 * L/1.22, tránh đồng phẳng Z-fighting với đáy/lưng máng)
	var clip_x := 0.34 * (tube_length / 1.22)
	for sx: float in [-1.0, 1.0]:
		var px := sx * clip_x
		# Tấm tựa lưng bát kẹp tách hoàn toàn phía sau Z = -0.019
		_box_xf(b, xf, "nap_nep_xam", Vector3(px, 0.028, -0.0212), Vector3(0.020, 0.055, 0.0032), ao_lo, ao_hi)
		# Ngàm gài ôm gọn cạnh trên/dưới mép lưng (không đè trùng mặt đáy Y = 0.0 của thân máng)
		_box_xf(b, xf, "nap_nep_xam", Vector3(px, 0.0032, -0.0165), Vector3(0.020, 0.0026, 0.0110), ao_lo, ao_mid)
		_box_xf(b, xf, "nap_nep_xam", Vector3(px, 0.0568, -0.0165), Vector3(0.020, 0.0026, 0.0110), ao_mid, ao_hi)

	# Hộp đấu dây trung tâm & đoạn nẹp máng điện nhỏ nằm gọn giữa trung tâm và bát kẹp trái (không đâm xuyên bát kẹp!)
	_box_xf(b, xf, "dui_nhua_trang", Vector3(0.0, 0.028, -0.0216), Vector3(0.040, 0.026, 0.0044), ao_lo, ao_hi)
	var trunk_end := -0.022
	var trunk_start := maxf(-clip_x + 0.024, -0.28)
	if trunk_end > trunk_start + 0.04:
		var trunk_w := trunk_end - trunk_start
		_box_xf(b, xf, "dui_nhua_trang", Vector3((trunk_start + trunk_end) * 0.5, 0.028, -0.0216), Vector3(trunk_w, 0.011, 0.0038), ao_lo, ao_hi)

	# 2. Đui đèn nhựa trắng (tombstones) vát vai ôm đầu bóng tại X = ±(tube_length * 0.5 - 0.010) => ±0.60 u
	var tomb_cx := maxf(0.12, tube_length * 0.5 - 0.010)
	var tomb_half_x := 0.0070
	var collar_len := 0.0135
	var pin_gap := 0.0018
	var collar_outer_x := tomb_cx - tomb_half_x - pin_gap
	var tube_end_x := maxf(0.05, collar_outer_x - collar_len)

	for sx: float in [-1.0, 1.0]:
		var tx := sx * tomb_cx
		var x_in := tx - sx * tomb_half_x
		var x_out := tx + sx * tomb_half_x
		# Đế cài đui đèn áp mặt trước thân máng
		_box_xf(b, xf, "dui_nhua_trang", Vector3(tx, 0.028, 0.0218), Vector3(0.017, 0.032, 0.0056), ao_lo, ao_hi)
		# Thân đui vát hình thang thu gọn về phía chỏm đỡ bóng (hết cảm giác vuông hộp!)
		_trapezoid_x(b, xf, "dui_nhua_trang", minf(x_in, x_out), maxf(x_in, x_out), 0.0235, 0.0420, 0.0555, 0.0135, 0.0425, 0.0180, 0.0380, ao_lo, ao_hi)
		# Gờ chụp tròn 12 cạnh ôm lấy lỗ xoay chân bóng
		var cap_x0 := tx - sx * 0.0080
		var cap_x1 := tx + sx * 0.0040
		_cylinder_x(b, xf, "dui_nhua_trang", minf(cap_x0, cap_x1), maxf(cap_x0, cap_x1), 0.028, 0.040, 0.0132, 12, ao_mid, ao_hi, true)
		# Khe tiếp điểm tối mặt trong đui đèn & 2 chân đồng mảnh
		_box_xf(b, xf, "khe_tiep_diem", Vector3(tx - sx * (tomb_half_x - 0.0005), 0.028, 0.040), Vector3(0.0018, 0.013, 0.006), ao_lo, ao_mid)
		for py: float in [-0.0042, 0.0042]:
			_box_xf(b, xf, "chan_dong", Vector3(sx * (collar_outer_x + pin_gap * 0.5), 0.028 + py, 0.040), Vector3(pin_gap + 0.0016, 0.0018, 0.0018), ao_mid, ao_hi)

		# Vòng cổ nhôm xước bạc 12 cạnh mượt & gờ đồng mảnh sát đầu đui
		var c0 := sx * tube_end_x
		var c1 := sx * (collar_outer_x - 0.0022)
		_cylinder_x(b, xf, "co_nhom_bac", minf(c0, c1), maxf(c0, c1), 0.028, 0.040, 0.0145, 12, ao_lo, ao_hi, true)
		var r0 := sx * (collar_outer_x - 0.0022)
		var r1 := sx * collar_outer_x
		_cylinder_x(b, xf, "chan_dong", minf(r0, r1), maxf(r0, r1), 0.028, 0.040, 0.0147, 12, ao_lo, ao_hi, true)

	# 3. Ống bóng tuýp T8 thủy tinh trắng sáng (đường kính 0.028 u => r = 0.014 u, 12 cạnh mượt)
	var tube_mat := "ong_tuyp_sang" if is_lit else "ong_tuyp_tat"
	var tube_lo := Color(0.94, 0.94, 0.96) if is_lit else Color(0.84, 0.86, 0.90)
	var tube_hi := Color.WHITE
	_cylinder_x(b, xf, tube_mat, -tube_end_x, tube_end_x, 0.028, 0.040, 0.0140, 12, tube_lo, tube_hi, true)

	root.add_child(b.commit("BoDenTuypLedMesh", true))
