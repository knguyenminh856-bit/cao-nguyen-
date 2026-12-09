@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Mố Bê-Tông Trắng-Xám Néo Dây Cáp Chằng Cột Điện Giữa Bãi Cỏ Tây.
## Tĩnh 100% (0 hoạt ảnh, 0 _process, 1 u = 1 m = 32 texels, Nearest, gl_compatibility / WebGL2).
## Tham chiếu thực địa Đợt 2: dot02_p10_P20 (#20 / U10 = c457df6e.jpg).
## Hệ quy chiếu: Origin (0, 0, 0) tại tâm mặt đáy tấm đế bê-tông tiếp đất (min_y = 0.0), chùm cáp vươn chéo về -X, +Y.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

@export_range(0.80, 1.50, 0.05) var pad_size: float = 1.15:
	set(v):
		pad_size = clampf(v, 0.80, 1.50)
		_queue()

@export_range(0.05, 0.16, 0.01) var pad_height: float = 0.09:
	set(v):
		pad_height = clampf(v, 0.05, 0.16)
		_queue()

@export_range(35.0, 70.0, 1.0) var cable_angle_deg: float = 55.0:
	set(v):
		cable_angle_deg = clampf(v, 35.0, 70.0)
		_queue()

@export_range(3.0, 20.0, 0.1) var cable_top_height: float = 14.50:
	set(v):
		cable_top_height = clampf(v, 3.0, 20.0)
		_queue()

@export_range(3, 4, 1) var cable_count: int = 4:
	set(v):
		cable_count = clampi(v, 3, 4)
		_queue()

@export var include_utility_pole: bool = true:
	set(v):
		include_utility_pole = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_p: float = pad_size * 0.5
	var local_rect := Rect2(-half_p, -half_p, pad_size, pad_size)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Bê-tông trắng xám cũ (#84847E..#DCDCD6) cho tấm đế vát mép
	mats["be_tong_mo_neo"] = FloraPalette._smat(0, ["#84847e", "#a4a49e", "#c2c2bc", "#dcdcd6"], {
		"rough": 0.90, "spec": 0.08, "bump": 0.18, "moss": 0.12,
	})
	# Cổ mố thép đen thấp & phụ kiện sắt
	mats["thep_den_mo_neo"] = Kit._smat(11, ["#12151b", "#1e232c", "#2d3440", "#424b5a"], {
		"texel": 32.0, "rough": 0.58, "spec": 0.28, "bump": 0.04,
	})
	# Dây cáp thép mạ/bọc đen-xám & tăng-đơ kẹp cáp
	mats["cap_thep_xoan"] = Kit._smat(10, ["#22262e", "#363c46", "#4e5662", "#6a7380"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.36, "bump": 0.14,
	})
	mats["kep_cap_ma_kem"] = Kit._smat(11, ["#525a66", "#6f7886", "#8e98a6", "#aeb8c4"], {
		"texel": 32.0, "rough": 0.38, "spec": 0.48, "bump": 0.04,
	})
	b.mats = mats

	var col_pad_lo := Color(0.78, 0.78, 0.76)
	var col_pad_hi := Color(0.95, 0.95, 0.93)
	var col_iron_lo := Color(0.76, 0.78, 0.82)
	var col_iron_hi := Color(0.92, 0.93, 0.95)
	var col_cable_lo := Color(0.74, 0.76, 0.80)
	var col_cable_hi := Color(0.92, 0.93, 0.95)

	# -------------------------------------------------------------------------
	# 1. TẤM ĐẾ BÊ-TÔNG VUÔNG VÁT MÉP (1.15 x 1.15 x 0.09 m, y = 0.000..0.090)
	# -------------------------------------------------------------------------
	var half_pad: float = pad_size * 0.5
	var chamfer: float = 0.036
	var y_bevel: float = maxf(0.02, pad_height - 0.024)
	_emit_chamfered_square_pad(b, "be_tong_mo_neo", half_pad, 0.0, y_bevel, pad_height, chamfer, col_pad_lo, col_pad_hi)

	# -------------------------------------------------------------------------
	# 2. CỔ MỐ THÉP ĐEN THẤP Ở TÂM ĐẾ (0.28 x 0.22 x 0.18 m, y = 0.090..0.270)
	# -------------------------------------------------------------------------
	var col_y0: float = pad_height
	var col_y1: float = pad_height + 0.180
	# Bản đế thép mỏng + 4 bulông neo chặt vào mặt bê-tông
	_box_span(b, "thep_den_mo_neo", -0.17, 0.17, col_y0, col_y0 + 0.018, -0.14, 0.14, col_iron_lo, col_iron_hi)
	for bx_s: float in [-1.0, 1.0]:
		for bz_s: float in [-1.0, 1.0]:
			_emit_bolt(b, "kep_cap_ma_kem", Vector3(bx_s * 0.135, col_y0 + 0.018, bz_s * 0.108), Vector3.UP, 0.011, 0.012)

	# Khối cổ mố sắt đen chính (0.28 x 0.22 x 0.18 m)
	_box_span(b, "thep_den_mo_neo", -0.14, 0.14, col_y0 + 0.012, col_y1, -0.11, 0.11, col_iron_lo, col_iron_hi)
	# Gân tai giữ khóa cáp trên đỉnh cổ mố (nghiêng hướng -X, +Y đón chùm cáp)
	for ez: float in [-0.070, 0.000, 0.070]:
		_box_span(b, "thep_den_mo_neo", -0.115, 0.045, col_y1 - 0.008, col_y1 + 0.042, ez - 0.014, ez + 0.014, col_iron_lo, col_iron_hi)
	_add_cyl_3d(b, "kep_cap_ma_kem", Vector3(-0.04, col_y1 + 0.020, -0.095), Vector3(-0.04, col_y1 + 0.020, 0.095), 0.013, 0.013, 8, col_iron_lo, col_iron_hi, true, true)

	# -------------------------------------------------------------------------
	# 3. CHÙM 3–4 SỢI DÂY CÁP THÉP Ø0.022 M VƯƠN CHÉO 55° VỀ (-X, +Y) TỚI ĐỈNH CỘT ĐIỆN 14.5 M
	# -------------------------------------------------------------------------
	var base_ang: float = deg_to_rad(cable_angle_deg)
	var cable_r: float = 0.011 # Ø 0.022 m
	var anchor_y: float = col_y1 + 0.018
	var pole_dy: float = maxf(1.0, cable_top_height - anchor_y)
	var pole_x: float = -0.036 - pole_dy / maxf(0.25, tan(base_ang))

	# Cấu hình từng sợi dây cáp chụm ở gốc cổ mố rồi vươn thẳng lên đai néo trên cột điện
	var root_offsets: Array[Vector3] = [
		Vector3(-0.032, anchor_y, -0.048),
		Vector3(-0.045, anchor_y + 0.005, -0.015),
		Vector3(-0.036, anchor_y, 0.022),
		Vector3(-0.018, anchor_y - 0.004, 0.056),
	]
	var top_spreads_z: Array[float] = [-0.065, -0.022, 0.022, 0.065]
	var top_y_offsets: Array[float] = [0.04, 0.015, -0.015, -0.04]
	var clamp_t_list: Array[float] = [0.045, 0.058, 0.040, 0.065]

	for idx: int in range(cable_count):
		var p_root: Vector3 = root_offsets[idx]
		var p_top := Vector3(pole_x + 0.08, cable_top_height + top_y_offsets[idx], top_spreads_z[idx])
		# Độ chùng võng rất nhẹ tự nhiên của dây cáp thép căng dài
		var p_mid1: Vector3 = p_root.lerp(p_top, 0.35) + Vector3(0.0, -0.045, 0.0)
		var p_mid2: Vector3 = p_root.lerp(p_top, 0.70) + Vector3(0.0, -0.035, 0.0)

		FloraPalette.add_branch_chain(
			b,
			"cap_thep_xoan",
			[p_root, p_mid1, p_mid2, p_top],
			[cable_r, cable_r, cable_r * 0.96, cable_r * 0.92],
			8,
			col_cable_lo,
			col_cable_hi,
			true,
			true
		)

		# Ống khóa kẹp / tăng-đơ thép mạ gần gốc cáp (đặc trưng nhìn rõ ở ảnh c457df6e.jpg)
		var ct: float = clamp_t_list[idx]
		var c0: Vector3 = p_root.lerp(p_top, ct - 0.010)
		var c1: Vector3 = p_root.lerp(p_top, ct + 0.010)
		_add_cyl_3d(b, "kep_cap_ma_kem", c0, c1, 0.019, 0.019, 8, col_iron_lo, col_iron_hi, true, true)
		# Vòng đai nhỏ nối từ tai cổ mố tới gốc dây cáp
		_add_cyl_3d(b, "thep_den_mo_neo", Vector3(-0.04, col_y1 + 0.014, p_root.z * 0.7), p_root, 0.013, 0.013, 8, col_iron_lo, col_iron_hi, true, true)

	if include_utility_pole:
		var pole_h: float = cable_top_height + 0.55
		# Trụ cột điện bê-tông ly tâm mảnh cao 15.05 m ở đầu trên chùm cáp (ngoài mép trên-trái #20)
		_add_cyl_3d(b, "be_tong_mo_neo", Vector3(pole_x, 0.0, 0.0), Vector3(pole_x, pole_h, 0.0), 0.135, 0.080, 10, col_pad_lo, col_pad_hi, true, true)
		# Đai thép mạ giữ chùm cáp néo tại cao độ cable_top_height
		_add_cyl_3d(b, "kep_cap_ma_kem", Vector3(pole_x, cable_top_height - 0.08, 0.0), Vector3(pole_x, cable_top_height + 0.08, 0.0), 0.095, 0.095, 10, col_iron_lo, col_iron_hi, true, true)
		# Xà thép đỉnh cột điện + 2 sứ cách điện nhỏ
		_box_span(b, "kep_cap_ma_kem", pole_x - 0.04, pole_x + 0.04, pole_h - 0.25, pole_h - 0.17, -0.55, 0.55, col_iron_lo, col_iron_hi)
		for iz: float in [-0.46, 0.0, 0.46]:
			_add_cyl_3d(b, "be_tong_mo_neo", Vector3(pole_x, pole_h - 0.17, iz), Vector3(pole_x, pole_h - 0.05, iz), 0.042, 0.030, 8, col_pad_lo, col_pad_hi, true, true)

	root.add_child(b.commit("MoNeoCapDienBeTongMesh", true))


func _emit_chamfered_square_pad(
	b: Builder, key: String, half_w: float, y0: float, y_bev: float, y1: float, ch: float,
	lo: Color, hi: Color
) -> void:
	# Khối đế dưới kín đáy (bottom = true)
	_box_span(b, key, -half_w, half_w, y0, y_bev, -half_w, half_w, lo, hi)
	# Phần vát mép trên 4 cạnh xung quanh
	var top_hw: float = maxf(0.10, half_w - ch)
	var mid_col: Color = lo.lerp(hi, 0.65)
	var b_fl := Vector3(-half_w, y_bev, half_w)
	var b_fr := Vector3(half_w, y_bev, half_w)
	var b_br := Vector3(half_w, y_bev, -half_w)
	var b_bl := Vector3(-half_w, y_bev, -half_w)

	var t_fl := Vector3(-top_hw, y1, top_hw)
	var t_fr := Vector3(top_hw, y1, top_hw)
	var t_br := Vector3(top_hw, y1, -top_hw)
	var t_bl := Vector3(-top_hw, y1, -top_hw)

	# Mặt trên phẳng
	b.quad(key, t_fl, t_fr, t_br, t_bl, Vector3.UP, hi, hi)
	# 4 mặt vát nghiêng
	var n_front := Vector3(0.0, ch, y1 - y_bev).normalized()
	var n_back := Vector3(0.0, ch, -(y1 - y_bev)).normalized()
	var n_right := Vector3(y1 - y_bev, ch, 0.0).normalized()
	var n_left := Vector3(-(y1 - y_bev), ch, 0.0).normalized()
	b.quad(key, b_fl, b_fr, t_fr, t_fl, n_front, mid_col, hi)
	b.quad(key, b_br, b_bl, t_bl, t_br, n_back, mid_col, hi)
	b.quad(key, b_fr, b_br, t_br, t_fr, n_right, mid_col, hi)
	b.quad(key, b_bl, b_fl, t_fl, t_bl, n_left, mid_col, hi)


func _box_span(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis.IDENTITY, ctr), Vector3(sx, sy, sz), lo, hi, true)


func _emit_bolt(b: Builder, key: String, pos: Vector3, normal: Vector3, radius: float, height: float) -> void:
	var n: Vector3 = normal.normalized()
	var ref_z: Vector3 = Vector3.BACK if absf(n.y) > 0.9 else Vector3.UP
	var x_ax: Vector3 = ref_z.cross(n).normalized()
	var z_ax: Vector3 = x_ax.cross(n).normalized()
	var basis := Basis(x_ax, n, z_ax)
	b.prism(key, Transform3D(basis, pos - n * 0.0005), 6, radius, radius * 0.92, height, Color(0.76, 0.79, 0.84), Color(0.92, 0.93, 0.96), true)


func _add_cyl_3d(
	b: Builder, key: String, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int,
	lo: Color, hi: Color, cap_start: bool, cap_end: bool
) -> void:
	var diff: Vector3 = p1 - p0
	var len_v: float = diff.length()
	if len_v < 1e-5 or sides < 3:
		return
	var y_ax: Vector3 = diff / len_v
	var ref_v: Vector3 = Vector3.BACK if absf(y_ax.y) > 0.94 else Vector3.UP
	var x_ax: Vector3 = ref_v.cross(y_ax).normalized()
	var z_ax: Vector3 = y_ax.cross(x_ax).normalized()
	var basis := Basis(x_ax, y_ax, z_ax)
	var xf0 := Transform3D(basis, p0)

	for i: int in range(sides):
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var am: float = (a0 + a1) * 0.5
		var q0: Vector3 = xf0 * Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var q1: Vector3 = xf0 * Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
		var q2: Vector3 = xf0 * Vector3(cos(a1) * r1, len_v, sin(a1) * r1)
		var q3: Vector3 = xf0 * Vector3(cos(a0) * r1, len_v, sin(a0) * r1)
		var slope_y: float = (r0 - r1) / len_v
		var nw: Vector3 = (basis * Vector3(cos(am), slope_y, sin(am))).normalized()
		b.tri(key, [q0, q1, q2], [nw, nw, nw], Builder.NO_UV, [lo, lo, hi])
		b.tri(key, [q0, q2, q3], [nw, nw, nw], Builder.NO_UV, [lo, hi, hi])
		if cap_start and r0 > 1e-5:
			b.tri(key, [p0, q1, q0], [-y_ax, -y_ax, -y_ax], Builder.NO_UV, [lo, lo, lo])
		if cap_end and r1 > 1e-5:
			b.tri(key, [p1, q2, q3], [y_ax, y_ax, y_ax], Builder.NO_UV, [hi, hi, hi])
