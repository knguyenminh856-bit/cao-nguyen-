@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (Tĩnh 100%, 0 hoạt ảnh) — Cụm Tủ PCCC Đỏ Kính Trong Vòi Rồng, Kệ Đôi Bình Chữa Cháy & Cặp Bảng Tiêu Lệnh / Nội Quy Hành Lang.
## Tham chiếu thực địa: IMG_5229.jpg, IMG_5269.jpg (0.96 × 0.28 × 1.62 m, 1 u = 1 m = 32 texels, Nearest, 4-tone ramps).
## Origin (0, 0, 0) tại tâm mặt đáy tiếp sàn hành lang (min_y = 0.0), lưng áp tường tại z = -0.14 m, mặt chính hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")
const SURF := preload("res://hd2d/shaders/surface.gdshader")

const AO_BOT := Color(0.66, 0.68, 0.76)
const AO_MID := Color(0.84, 0.85, 0.90)
const AO_HI := Color(0.95, 0.95, 0.98)
const AO_UNDER := Color(0.54, 0.56, 0.66)
const AO_CAVITY := Color(0.32, 0.32, 0.40)

const FONT_3X5 := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3],
	"D": [6, 5, 5, 5, 6], "E": [7, 4, 6, 4, 7], "F": [7, 4, 6, 4, 4],
	"G": [3, 4, 5, 5, 3], "H": [5, 5, 7, 5, 5], "I": [7, 2, 2, 2, 7],
	"J": [1, 1, 1, 5, 2], "K": [5, 5, 6, 5, 5], "L": [4, 4, 4, 4, 7],
	"M": [5, 7, 7, 5, 5], "N": [5, 7, 7, 7, 5], "O": [2, 5, 5, 5, 2],
	"P": [6, 5, 6, 4, 4], "Q": [2, 5, 5, 7, 3], "R": [6, 5, 6, 5, 5],
	"S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2], "U": [5, 5, 5, 5, 7],
	"V": [5, 5, 5, 2, 2], "W": [5, 5, 7, 7, 5], "X": [5, 5, 2, 5, 5],
	"Y": [5, 5, 2, 2, 2], "Z": [7, 1, 2, 4, 7], " ": [0, 0, 0, 0, 0],
	"0": [7, 5, 5, 5, 7], "1": [2, 6, 2, 2, 7], "2": [6, 1, 2, 4, 7],
	"3": [6, 1, 6, 1, 6], "4": [5, 5, 7, 1, 1], "5": [7, 4, 6, 1, 6],
	"6": [3, 4, 7, 5, 7], "7": [7, 1, 2, 2, 2], "8": [7, 5, 7, 5, 7],
	"9": [7, 5, 7, 1, 6], "-": [0, 0, 7, 0, 0], ".": [0, 0, 0, 0, 2],
}

@export var show_wall_signs: bool = true:
	set(v):
		show_wall_signs = v
		_queue()

@export var show_top_extinguishers: bool = true:
	set(v):
		show_top_extinguishers = v
		_queue()

@export var show_floor_rack: bool = true:
	set(v):
		show_floor_rack = v
		_queue()


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var min_x: float = -0.48 if (show_floor_rack or show_wall_signs) else -0.02
	var max_x: float = 0.48
	var min_z: float = -0.14
	var max_z: float = 0.14 if show_floor_rack else 0.08
	var local_rect := Rect2(min_x, min_z, max_x - min_x, max_z - min_z)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	return Rect2(
		position.x + local_rect.position.x,
		position.z + local_rect.position.y,
		local_rect.size.x,
		local_rect.size.y
	)


func _make_surf_mat(pattern: int, cols: Array, rough: float, spec: float, bump: float) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", 32.0)
	for i: int in range(4):
		mt.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	mt.set_shader_parameter("rough", rough)
	mt.set_shader_parameter("spec", spec)
	mt.set_shader_parameter("bump", bump)
	return mt


func _make_glass_pane_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.56, 0.72, 0.82, 0.18)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.roughness = 0.07
	mat.metallic = 0.05
	mat.metallic_specular = 0.88
	return mat


func _make_sign_mat_tuned(img: Image, alpha_cut: bool = false, rough: float = 0.76, spec: float = 0.18) -> StandardMaterial3D:
	var mat: StandardMaterial3D = FloraPalette.make_sign_plate_material(img, false)
	mat.texture_repeat = false
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = rough
	mat.metallic_specular = spec
	mat.vertex_color_use_as_albedo = true
	if alpha_cut:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	return mat


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_BOT, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz: Vector3 = pmax - pmin
	if sz.x <= 0.0004 or sz.y <= 0.0004 or sz.z <= 0.0004:
		return
	b.box(key, Transform3D(Basis.IDENTITY, (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _add_uv_quad(
	b: Builder,
	key: String,
	bl: Vector3,
	br: Vector3,
	tr: Vector3,
	tl: Vector3,
	n: Vector3,
	col_bot: Color = Color.WHITE,
	col_top: Color = Color.WHITE
) -> void:
	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)
	b.tri(key, [tl, tr, br], [n, n, n], [uv_tl, uv_tr, uv_br], [col_top, col_top, col_bot])
	b.tri(key, [tl, br, bl], [n, n, n], [uv_tl, uv_br, uv_bl], [col_top, col_bot, col_bot])


func _eval_cubic_bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, steps: int) -> Array:
	var out: Array = []
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var u: float = 1.0 - t
		var pt: Vector3 = (u * u * u) * p0 + (3.0 * u * u * t) * p1 + (3.0 * u * t * t) * p2 + (t * t * t) * p3
		out.append(pt)
	return out


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = FloraPalette.materials()

	# Tinh chỉnh 4-tone ACES-safe giữ đỏ PCCC sâu đậm, không bệt hồng/cháy trắng dưới nắng studio
	mats["pccc_red_deep"] = _make_surf_mat(11, ["#35080e", "#5b1017", "#84191e", "#a82626"], 0.48, 0.30, 0.04)
	mats["pccc_red_tank"] = _make_surf_mat(11, ["#3e0a10", "#681219", "#941d22", "#be2d2c"], 0.34, 0.48, 0.02)
	mats["sign_back_steel"] = _make_surf_mat(11, ["#2b313a", "#434c58", "#5f6a79", "#7d8898"], 0.58, 0.32, 0.04)
	mats["brass_fitting"] = _make_surf_mat(11, ["#483514", "#6e521d", "#987329", "#bc943b"], 0.36, 0.56, 0.03)
	mats["hose_canvas_mid"] = _make_surf_mat(10, ["#5e636d", "#7d838e", "#9fa5b0", "#bfc4cc"], 0.86, 0.14, 0.14)

	# Mặt in pixel-art thủ tục sắc nét (Nearest, tạo cục bộ trong _build -> 0 leak)
	mats["glass_pane"] = _make_glass_pane_material()
	mats["glass_pccc_text"] = _make_sign_mat_tuned(_paint_glass_pccc_decal(), true, 0.34, 0.44)
	mats["sign_tieu_lenh"] = _make_sign_mat_tuned(_paint_tieu_lenh_board(), false, 0.78, 0.16)
	mats["sign_noi_quy"] = _make_sign_mat_tuned(_paint_noi_quy_board(), false, 0.74, 0.18)
	mats["ext_label_yellow"] = _make_sign_mat_tuned(_paint_extinguisher_yellow_label(), false, 0.64, 0.24)
	mats["ext_sticker_white"] = _make_sign_mat_tuned(_paint_inspection_sticker(), false, 0.76, 0.16)
	mats["hose_coil_face"] = _make_sign_mat_tuned(_paint_hose_coil_disc(), false, 0.86, 0.12)
	b.mats = mats

	# 1. Tủ PCCC thép sơn đỏ gắn tường bên phải (x: -0.02..+0.48, y: 0.28..0.93, z: -0.14..+0.06)
	_build_pccc_cabinet(b)

	# 2. Khay kệ sắt đỏ 4 chân + 2 bình chữa cháy bột dưới sàn bên trái (x: -0.48..-0.06, y: 0.0..0.53, z: -0.08..+0.14)
	if show_floor_rack:
		_build_floor_extinguisher_rack(b)

	# 3. Hai bình chữa cháy CO2 đặt trên nóc tủ PCCC (y = 0.93..1.43) với cặp vòi loa đen vắt chéo mượt gọn trong X <= +0.48
	if show_top_extinguishers:
		_build_top_extinguishers(b)

	# 4. Cặp bảng Tiêu Lệnh Chữa Cháy (trái) & Nội Quy PCCC (phải) áp tường trên (y = 1.18..1.62, z = -0.14)
	if show_wall_signs:
		_build_wall_signs(b)

	var mi: MeshInstance3D = b.commit("HopPcccBinhChuaChayMesh", true)
	root.add_child(mi)


# ==============================================================================
# 1. TỦ PCCC THÉP SƠN ĐỎ KÍNH TRONG & CUỘN VÒI RỒNG VẢI TRẮNG (BÊN PHẢI)
# ==============================================================================

func _build_pccc_cabinet(b: Builder) -> void:
	var x0: float = -0.020
	var x1: float = 0.480
	var y0: float = 0.280
	var y1: float = 0.930
	var z_wall: float = -0.140
	var z_back: float = -0.135 # Chừa 5mm cho nẹp treo tường nổi sạch trên lưng tủ (view_back)
	var z_front: float = 0.040
	var wall_t: float = 0.014

	# Tấm lưng tủ (z = -0.135..-0.121), bật bottom = true
	_box_mm(b, "pccc_red_deep", Vector3(x0, y0 + 0.002, z_back), Vector3(x1, y1, z_back + wall_t), AO_BOT, AO_MID, true)
	# Đáy tủ (y = 0.282..0.296), BẮT BUỘC bottom = true cho góc soi gầm thấp view_low_detail
	_box_mm(b, "pccc_red_deep", Vector3(x0, y0 + 0.002, z_back + wall_t), Vector3(x1, y0 + 0.002 + wall_t, z_front), AO_UNDER, AO_MID, true)
	# 2 gờ dập lỗ chờ ống cấp nước dưới gầm đáy tủ (y = 0.280..0.283) tạo chi tiết cơ khí thật khi nhìn ngước!
	for kx: float in [x0 + 0.11, x1 - 0.11]:
		var ko_prof: Array[Vector2] = [Vector2(0.032, 0.0), Vector2(0.034, 0.003)]
		FloraPalette.add_revolved_profile(b, "pccc_red_deep", Vector3(kx, y0, -0.055), ko_prof, 12, true, false, AO_UNDER, AO_BOT)

	# Nóc tủ phẳng đỡ 2 bình CO2 phía trên (y = 0.916..0.930), dùng AO_MID chống chói hồng mặt trên
	_box_mm(b, "pccc_red_deep", Vector3(x0, y1 - wall_t, z_back + wall_t), Vector3(x1, y1, z_front), AO_BOT, AO_MID, true)
	# Vách trái & phải tủ
	_box_mm(b, "pccc_red_deep", Vector3(x0, y0 + 0.002 + wall_t, z_back + wall_t), Vector3(x0 + wall_t, y1 - wall_t, z_front), AO_BOT, AO_MID, false)
	_box_mm(b, "pccc_red_deep", Vector3(x1 - wall_t, y0 + 0.002 + wall_t, z_back + wall_t), Vector3(x1, y1 - wall_t, z_front), AO_BOT, AO_MID, false)

	# Lót khoang tối 4 vách trong lòng tủ để tạo chiều sâu bóng đổ cho cuộn vòi vải & chữ trắng trên kính
	_box_mm(
		b, "pccc_red_deep",
		Vector3(x0 + wall_t + 0.001, y0 + wall_t + 0.003, z_back + wall_t),
		Vector3(x1 - wall_t - 0.001, y1 - wall_t - 0.001, z_back + wall_t + 0.005),
		AO_CAVITY, AO_CAVITY, false
	)
	_box_mm(
		b, "pccc_red_deep",
		Vector3(x0 + wall_t + 0.001, y0 + wall_t + 0.003, z_back + wall_t + 0.005),
		Vector3(x1 - wall_t - 0.001, y0 + wall_t + 0.008, z_front - 0.004),
		AO_CAVITY, AO_CAVITY, false
	)

	# 2 thanh nẹp thép bắt tường & 2 gân dập dọc ở lưng tủ (nằm nổi gọn tại z = -0.140..-0.135 -> đẹp sắc nét ở view_back!)
	for by: float in [y0 + 0.11, y1 - 0.11]:
		_box_mm(
			b, "sign_back_steel",
			Vector3(x0 + 0.036, by - 0.018, z_wall),
			Vector3(x1 - 0.036, by + 0.018, z_back),
			AO_BOT, AO_MID, true
		)
		# 2 lỗ tắc-kê vít bắt tường trên mỗi thanh nẹp
		for bx: float in [x0 + 0.070, x1 - 0.070]:
			_box_mm(
				b, "cast_iron_dark",
				Vector3(bx - 0.009, by - 0.009, z_wall),
				Vector3(bx + 0.009, by + 0.009, z_wall + 0.002),
				AO_BOT, AO_MID, true
			)
	# 2 gân tăng cứng dọc lưng tủ
	for rx: float in [x0 + 0.155, x1 - 0.155]:
		_box_mm(
			b, "pccc_red_deep",
			Vector3(rx - 0.012, y0 + 0.14, z_back - 0.003),
			Vector3(rx + 0.012, y1 - 0.14, z_back),
			AO_UNDER, AO_BOT, true
		)

	# Khe bóng âm phân tách vỏ tủ ngoài và cánh cửa (chỉ chạy viền ngoài 4 cạnh, KHÔNG che ô kính!)
	var gap_z0: float = z_front - 0.002
	var gap_z1: float = z_front + 0.003
	_box_mm(b, "cast_iron_dark", Vector3(x0 + 0.008, y0 + 0.008, gap_z0), Vector3(x1 - 0.008, y0 + 0.015, gap_z1), AO_CAVITY, AO_CAVITY, true)
	_box_mm(b, "cast_iron_dark", Vector3(x0 + 0.008, y1 - 0.015, gap_z0), Vector3(x1 - 0.008, y1 - 0.008, gap_z1), AO_CAVITY, AO_CAVITY, true)
	_box_mm(b, "cast_iron_dark", Vector3(x0 + 0.008, y0 + 0.015, gap_z0), Vector3(x0 + 0.015, y1 - 0.015, gap_z1), AO_CAVITY, AO_CAVITY, false)
	_box_mm(b, "cast_iron_dark", Vector3(x1 - 0.015, y0 + 0.015, gap_z0), Vector3(x1 - 0.008, y1 - 0.015, gap_z1), AO_CAVITY, AO_CAVITY, false)

	# Khung cánh cửa tủ phía trước (z = 0.042..0.058) với ô kính chữ nhật lớn giữa cánh
	var door_x0: float = x0 + 0.013
	var door_x1: float = x1 - 0.013
	var door_y0: float = y0 + 0.013
	var door_y1: float = y1 - 0.013
	var stile_w: float = 0.066
	var rail_b: float = 0.068
	var rail_t: float = 0.072
	var win_x0: float = door_x0 + stile_w
	var win_x1: float = door_x1 - stile_w
	var win_y0: float = door_y0 + rail_b
	var win_y1: float = door_y1 - rail_t
	var dz0: float = z_front + 0.002
	var dz1: float = z_front + 0.018

	# 4 thanh khung cửa sơn đỏ (bật bottom = true cho gờ trên/dưới)
	_box_mm(b, "pccc_red_deep", Vector3(door_x0, door_y0, dz0), Vector3(door_x1, win_y0, dz1), AO_UNDER, AO_MID, true)
	_box_mm(b, "pccc_red_deep", Vector3(door_x0, win_y1, dz0), Vector3(door_x1, door_y1, dz1), AO_BOT, AO_MID, true)
	_box_mm(b, "pccc_red_deep", Vector3(door_x0, win_y0, dz0), Vector3(win_x0, win_y1, dz1), AO_BOT, AO_MID, false)
	_box_mm(b, "pccc_red_deep", Vector3(win_x1, win_y0, dz0), Vector3(door_x1, win_y1, dz1), AO_BOT, AO_MID, false)

	# Gioăng cao su đen dày ôm viền 4 cạnh ô kính (đặc trưng rất rõ trong IMG_5229.jpg!)
	var gt: float = 0.011
	var gz0: float = dz0 + 0.002
	var gz1: float = dz1 + 0.004
	_box_mm(b, "rubber_hose_black", Vector3(win_x0, win_y0, gz0), Vector3(win_x1, win_y0 + gt, gz1), AO_BOT, AO_MID, true)
	_box_mm(b, "rubber_hose_black", Vector3(win_x0, win_y1 - gt, gz0), Vector3(win_x1, win_y1, gz1), AO_BOT, AO_MID, true)
	_box_mm(b, "rubber_hose_black", Vector3(win_x0, win_y0 + gt, gz0), Vector3(win_x0 + gt, win_y1 - gt, gz1), AO_BOT, AO_MID, false)
	_box_mm(b, "rubber_hose_black", Vector3(win_x1 - gt, win_y0 + gt, gz0), Vector3(win_x1, win_y1 - gt, gz1), AO_BOT, AO_MID, false)
	# Bo góc nhẹ 4 góc gioăng cao su
	var corner_s: float = 0.013
	for cx: float in [win_x0 + gt, win_x1 - gt - corner_s]:
		for cy: float in [win_y0 + gt, win_y1 - gt - corner_s]:
			_box_mm(b, "rubber_hose_black", Vector3(cx, cy, gz0 + 0.001), Vector3(cx + corner_s, cy + corner_s, gz1 - 0.001), AO_BOT, AO_MID, true)

	# Ổ khóa bật cánh bướm kim loại nằm bên cạnh trái cánh cửa (khớp 100% IMG_5229.jpg!)
	var lock_cx: float = door_x0 + 0.023
	var lock_cy: float = 0.562
	_box_mm(b, "sign_back_steel", Vector3(lock_cx - 0.015, lock_cy - 0.028, dz1), Vector3(lock_cx + 0.015, lock_cy + 0.028, dz1 + 0.008), AO_BOT, AO_MID, true)
	_box_mm(b, "cast_iron_dark", Vector3(lock_cx - 0.011, lock_cy - 0.022, dz1 + 0.008), Vector3(lock_cx + 0.011, lock_cy + 0.022, dz1 + 0.015), AO_BOT, AO_MID, true)
	_box_mm(b, "brass_fitting", Vector3(lock_cx - 0.004, lock_cy - 0.011, dz1 + 0.014), Vector3(lock_cx + 0.004, lock_cy + 0.003, dz1 + 0.018), AO_MID, AO_HI, true)
	_box_mm(b, "inox_bright", Vector3(lock_cx - 0.006, lock_cy + 0.008, dz1 + 0.014), Vector3(lock_cx + 0.006, lock_cy + 0.016, dz1 + 0.019), AO_MID, AO_HI, true)

	# Hai bản lề trụ tròn kim loại bên cạnh phải cánh cửa (giữ gọn trong max_x = 0.480)
	for hy: float in [y0 + 0.135, y1 - 0.135]:
		FloraPalette.add_branch_chain(
			b, "sign_back_steel",
			[Vector3(x1 - 0.008, hy - 0.024, dz1 - 0.002), Vector3(x1 - 0.008, hy + 0.024, dz1 - 0.002)],
			[0.0075, 0.0075], 8, AO_BOT, AO_HI, true, true
		)

	# Nội thất bên trong tủ: Cuộn vòi vải trắng lớn + đường ống van góc chữa cháy + lăng phun gắn kẹp
	_build_cabinet_interior_hose_and_valve(b, (x0 + x1) * 0.5, y0 + 0.002 + wall_t, z_back + wall_t + 0.008)

	# Tấm kính trong suốt + lớp chữ in trắng có bóng viền mảnh "PCCC / FIRE HOSE REEL / 114"
	var gx0: float = win_x0 + gt - 0.002
	var gx1: float = win_x1 - gt + 0.002
	var gy0: float = win_y0 + gt - 0.002
	var gy1: float = win_y1 - gt + 0.002
	var glass_z: float = dz0 + 0.007
	b.quad(
		"glass_pane",
		Vector3(gx0, gy0, glass_z),
		Vector3(gx1, gy0, glass_z),
		Vector3(gx1, gy1, glass_z),
		Vector3(gx0, gy1, glass_z),
		Vector3.BACK, Color.WHITE, Color.WHITE
	)
	var decal_z: float = glass_z + 0.0028
	_add_uv_quad(
		b, "glass_pccc_text",
		Vector3(gx0, gy0, decal_z),
		Vector3(gx1, gy0, decal_z),
		Vector3(gx1, gy1, decal_z),
		Vector3(gx0, gy1, decal_z),
		Vector3.BACK, Color.WHITE, Color.WHITE
	)


func _build_cabinet_interior_hose_and_valve(b: Builder, cx: float, floor_y: float, z_inner_back: float) -> void:
	# 1. Cuộn vòi rồng vải trắng đường kính ~0.315 m tựa sát sàn trong tủ (hạ thấp vừa vặn để chữ PCCC nổi rõ trên!)
	var coil_r: float = 0.156
	var coil_depth: float = 0.084
	var coil_cy: float = floor_y + coil_r + 0.006
	var coil_z0: float = z_inner_back + 0.014
	var coil_z1: float = coil_z0 + coil_depth
	var sides: int = 20

	var c_front := Vector3(cx + 0.006, coil_cy, coil_z1)
	var c_back := Vector3(cx + 0.006, coil_cy, coil_z0)
	for s: int in range(sides):
		var a0: float = TAU * float(s) / float(sides)
		var a1: float = TAU * float(s + 1) / float(sides)
		var ca0: float = cos(a0)
		var sa0: float = sin(a0)
		var ca1: float = cos(a1)
		var sa1: float = sin(a1)

		var pb0 := Vector3(c_back.x + ca0 * coil_r, c_back.y + sa0 * coil_r, coil_z0)
		var pb1 := Vector3(c_back.x + ca1 * coil_r, c_back.y + sa1 * coil_r, coil_z0)
		var pf0 := Vector3(c_front.x + ca0 * coil_r, c_front.y + sa0 * coil_r, coil_z1)
		var pf1 := Vector3(c_front.x + ca1 * coil_r, c_front.y + sa1 * coil_r, coil_z1)

		var n0 := Vector3(ca0, sa0, 0.0)
		var n1 := Vector3(ca1, sa1, 0.0)
		b.tri("hose_canvas_mid", [pb0, pf0, pf1], [n0, n0, n1], Builder.NO_UV, [AO_BOT, AO_MID, AO_MID])
		b.tri("hose_canvas_mid", [pb0, pf1, pb1], [n0, n1, n1], Builder.NO_UV, [AO_BOT, AO_MID, AO_BOT])

		var uv_c := Vector2(0.5, 0.5)
		var uv0 := Vector2(0.5 + 0.5 * ca0, 0.5 - 0.5 * sa0)
		var uv1 := Vector2(0.5 + 0.5 * ca1, 0.5 - 0.5 * sa1)
		b.tri("hose_coil_face", [c_front, pf0, pf1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], [uv_c, uv0, uv1], [AO_MID, AO_BOT, AO_BOT])
		b.tri("hose_canvas_mid", [c_back, pb1, pb0], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Builder.NO_UV, [AO_BOT, AO_BOT, AO_BOT])

	# Khớp nối đồng/nhôm Storz ở tâm cuộn vòi (2 tai gài)
	_box_mm(
		b, "brass_fitting",
		Vector3(c_front.x - 0.022, c_front.y - 0.020, coil_z1 - 0.002),
		Vector3(c_front.x + 0.022, c_front.y + 0.020, coil_z1 + 0.011),
		AO_BOT, AO_MID, true
	)
	_box_mm(
		b, "cast_iron_dark",
		Vector3(c_front.x - 0.012, c_front.y - 0.012, coil_z1 + 0.010),
		Vector3(c_front.x + 0.012, c_front.y + 0.012, coil_z1 + 0.014),
		AO_CAVITY, AO_CAVITY, true
	)

	# 2. Ống cấp nước đứng + van góc chữa cháy (góc trên-trái bên trong tủ, nối liền xuống đáy không lơ lửng!)
	var valve_x: float = cx - 0.145
	var valve_y: float = floor_y + 0.450
	var valve_z: float = z_inner_back + 0.040
	# Ống cấp nước đỏ nối từ sàn đáy tủ lên van góc
	FloraPalette.add_branch_chain(
		b, "pccc_red_deep",
		[Vector3(valve_x, floor_y, valve_z), Vector3(valve_x, valve_y - 0.020, valve_z)],
		[0.018, 0.018], 8, AO_CAVITY, AO_BOT, true, true
	)
	# Thân van đồng + tay vặn van tròn đỏ
	_box_mm(b, "brass_fitting", Vector3(valve_x - 0.024, valve_y - 0.026, valve_z - 0.022), Vector3(valve_x + 0.024, valve_y + 0.026, valve_z + 0.024), AO_BOT, AO_MID, true)
	var wheel_prof: Array[Vector2] = [
		Vector2(0.006, 0.0), Vector2(0.042, 0.0), Vector2(0.042, 0.011), Vector2(0.006, 0.011)
	]
	FloraPalette.add_revolved_profile(b, "pccc_red_tank", Vector3(valve_x, valve_y + 0.028, valve_z), wheel_prof, 10, true, true, AO_BOT, AO_MID)

	# 3. Lăng phun nhôm gắn chắc lên 2 ngàm kẹp bắt vách lưng góc trên-phải (KHÔNG lơ lửng!)
	var noz_y: float = floor_y + 0.488
	var noz_z: float = z_inner_back + 0.032
	for clip_x: float in [cx + 0.045, cx + 0.135]:
		_box_mm(b, "sign_back_steel", Vector3(clip_x - 0.008, noz_y - 0.016, z_inner_back - 0.004), Vector3(clip_x + 0.008, noz_y + 0.016, noz_z + 0.014), AO_CAVITY, AO_BOT, true)
	var noz_pts: Array = [
		Vector3(cx + 0.020, noz_y, noz_z),
		Vector3(cx + 0.120, noz_y - 0.008, noz_z),
		Vector3(cx + 0.168, noz_y - 0.012, noz_z),
	]
	var noz_rads: Array = [0.020, 0.014, 0.009]
	FloraPalette.add_branch_chain(b, "sign_back_steel", noz_pts, noz_rads, 10, AO_BOT, AO_MID, true, true)


# ==============================================================================
# 2. KHAY KỆ SẮT ĐỎ 4 CHÂN & 2 BÌNH CHỮA CHÁY BỘT DƯỚI SÀN (BÊN TRÁI)
# ==============================================================================

func _build_floor_extinguisher_rack(b: Builder) -> void:
	# Khay sắt đỏ 4 chân: x = -0.480..-0.060 (0.42 m), z = -0.080..+0.140 (0.22 m), y = 0.0..0.260 m
	var x0: float = -0.480
	var x1: float = -0.060
	var z0: float = -0.080
	var z1: float = 0.140
	var leg_h: float = 0.048
	var floor_t: float = 0.016
	var tray_y0: float = leg_h
	var tray_floor_top: float = leg_h + floor_t # 0.064 m
	var tray_y1: float = 0.256
	var wall_t: float = 0.012

	# 4 chân sắt gập góc chạm phẳng mặt sàn y = 0.000 (BẮT BUỘC bottom = true!)
	var leg_w: float = 0.042
	var leg_d: float = 0.040
	var leg_inset: float = 0.003
	for lx0: float in [x0 + leg_inset, x1 - leg_inset - leg_w]:
		for lz0: float in [z0 + leg_inset, z1 - leg_inset - leg_d]:
			_box_mm(
				b, "pccc_red_deep",
				Vector3(lx0, 0.0, lz0),
				Vector3(lx0 + leg_w, leg_h, lz0 + leg_d),
				AO_UNDER, AO_BOT, true
			)

	# Mặt đáy khay kín 100% (y = 0.048..0.064, BẮT BUỘC bottom = true cho góc nhìn ngước!)
	_box_mm(
		b, "pccc_red_deep",
		Vector3(x0, tray_y0, z0),
		Vector3(x1, tray_floor_top, z1),
		AO_UNDER, AO_BOT, true
	)

	# 4 vách tôn gấp của khay (rỗng giữa để đặt lọt 2 bình chữa cháy bên trong)
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_floor_top, z1 - wall_t), Vector3(x1, tray_y1, z1), AO_BOT, AO_MID, false)
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_floor_top, z0), Vector3(x1, tray_y1, z0 + wall_t), AO_BOT, AO_MID, false)
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_floor_top, z0 + wall_t), Vector3(x0 + wall_t, tray_y1, z1 - wall_t), AO_BOT, AO_MID, false)
	_box_mm(b, "pccc_red_deep", Vector3(x1 - wall_t, tray_floor_top, z0 + wall_t), Vector3(x1, tray_y1, z1 - wall_t), AO_BOT, AO_MID, false)

	# Gờ cuốn viền đỉnh khay
	var lip_h: float = 0.008
	var lip_t: float = 0.017
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_y1 - lip_h, z1 - lip_t), Vector3(x1, tray_y1 + 0.004, z1), AO_BOT, AO_MID, true)
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_y1 - lip_h, z0), Vector3(x1, tray_y1 + 0.004, z0 + lip_t), AO_BOT, AO_MID, true)
	_box_mm(b, "pccc_red_deep", Vector3(x0, tray_y1 - lip_h, z0 + lip_t), Vector3(x0 + lip_t, tray_y1 + 0.004, z1 - lip_t), AO_BOT, AO_MID, true)
	_box_mm(b, "pccc_red_deep", Vector3(x1 - lip_t, tray_y1 - lip_h, z0 + lip_t), Vector3(x1, tray_y1 + 0.004, z1 - lip_t), AO_BOT, AO_MID, true)

	# Thanh ngăn giữa khay tách 2 bình
	var mid_x: float = (x0 + x1) * 0.5
	_box_mm(b, "pccc_red_deep", Vector3(mid_x - 0.005, tray_floor_top, z0 + wall_t), Vector3(mid_x + 0.005, tray_y1 - 0.045, z1 - wall_t), AO_CAVITY, AO_BOT, false)

	# 2 bình chữa cháy bột đặt đứng trong khay (đáy bình tiếp khít mặt khay tại y = 0.064)
	var left_base := Vector3(-0.368, tray_floor_top, 0.030)
	_build_extinguisher(b, left_base, 0.076, 0.375, "yellow_front", -16.0, true, "floor_left")

	var right_base := Vector3(-0.172, tray_floor_top, 0.030)
	_build_extinguisher(b, right_base, 0.076, 0.352, "white_sticker", 12.0, false, "floor_right")


# ==============================================================================
# 3. HAI BÌNH CHỮA CHÁY ĐỎ TRÊN NÓC TỦ PCCC VỚI VÒI LOA ĐEN VẮT CHÉO MƯỢT
# ==============================================================================

func _build_top_extinguishers(b: Builder) -> void:
	var roof_y: float = 0.930
	# Bình trên-trái: đặt tại x = +0.120, z = -0.042, cần bóp hướng trái, vòi loa đen vắt vòng mượt sang phải (+X)
	_build_extinguisher(b, Vector3(0.120, roof_y, -0.042), 0.070, 0.398, "none", -10.0, false, "top_left_cross_right")
	# Bình trên-phải: đặt tại x = +0.335, z = -0.042, cần bóp hướng phải đối xứng (IMG_5229!), nhãn vàng quay thẳng +Z, vòi vắt sang trái (-X)
	_build_extinguisher(b, Vector3(0.335, roof_y, -0.042), 0.070, 0.402, "yellow_front_with_tag", 8.0, true, "top_right_cross_left")


# ==============================================================================
# HELPER DỰNG 1 BÌNH CHỮA CHÁY ĐỎ HOÀN CHỈNH (THÂN TRỤ BO VAI + NHÃN CONG + VAN + VÒI)
# ==============================================================================

func _build_extinguisher(
	b: Builder,
	base: Vector3,
	radius: float,
	body_h: float,
	label_style: String,
	yaw_deg: float,
	mirror_lever: bool,
	hose_mode: String
) -> void:
	# 1. Thân bình đỏ bóng tròn xoay mượt 16 cạnh có chân vành đáy hàn (cap_bottom = true) & vai bo tròn
	var r: float = radius
	var h_cyl: float = body_h * 0.77
	var h_top: float = body_h
	var prof: Array[Vector2] = [
		Vector2(r * 0.96, 0.0),
		Vector2(r * 1.01, 0.012),
		Vector2(r * 0.98, 0.022),
		Vector2(r, 0.032),
		Vector2(r, h_cyl),
		Vector2(r * 0.95, lerpf(h_cyl, h_top, 0.32)),
		Vector2(r * 0.77, lerpf(h_cyl, h_top, 0.66)),
		Vector2(r * 0.48, lerpf(h_cyl, h_top, 0.89)),
		Vector2(r * 0.27, h_top),
	]
	FloraPalette.add_revolved_profile(b, "pccc_red_tank", base, prof, 16, true, true, AO_BOT, AO_HI)

	# 2. Cổ van đồng thau & đai ốc trên đỉnh vai bình
	var neck_prof: Array[Vector2] = [
		Vector2(r * 0.29, h_top - 0.002),
		Vector2(r * 0.29, h_top + 0.018),
		Vector2(r * 0.22, h_top + 0.022),
		Vector2(r * 0.22, h_top + 0.040),
	]
	FloraPalette.add_revolved_profile(b, "brass_fitting", base, neck_prof, 10, false, true, AO_BOT, AO_HI)

	# 3. Cụm đầu van bóp đen + 2 tay đòn (hỗ trợ đối xứng trái/phải đúng IMG_5229) + đồng hồ áp suất tròn nhỏ + chốt vàng
	var valve_y: float = base.y + h_top + 0.040
	var rot_y := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	var valve_c := Vector3(base.x, valve_y, base.z)
	var dir_s: float = 1.0 if mirror_lever else -1.0

	# Thân khối van đen
	b.box("cast_iron_dark", Transform3D(rot_y, valve_c + Vector3(0.0, 0.012, 0.0)), Vector3(0.032, 0.028, 0.034), AO_BOT, AO_MID, true)

	# Tay xách dưới nằm ngang
	var carry_xf := Transform3D(rot_y * Basis(Vector3.FORWARD, deg_to_rad(dir_s * 7.0)), valve_c + rot_y * Vector3(dir_s * 0.044, 0.008, 0.0))
	b.box("rubber_hose_black", carry_xf, Vector3(0.084, 0.009, 0.016), AO_BOT, AO_MID, true)

	# Cần bóp trên mở chéo góc ~24°
	var lever_xf := Transform3D(rot_y * Basis(Vector3.FORWARD, deg_to_rad(-dir_s * 24.0)), valve_c + rot_y * Vector3(dir_s * 0.046, 0.030, 0.0))
	b.box("rubber_hose_black", lever_xf, Vector3(0.092, 0.0085, 0.014), AO_BOT, AO_MID, true)

	# Đồng hồ áp suất tròn nhỏ gọn (vỏ bạc tròn + mặt áp kế hướng +Z, không thô vuông)
	var g_fwd: Vector3 = rot_y * Vector3.BACK
	var g_pos: Vector3 = valve_c + rot_y * Vector3(0.0, 0.013, 0.018)
	FloraPalette.add_branch_chain(
		b, "sign_back_steel",
		[g_pos, g_pos + g_fwd * 0.010],
		[0.0105, 0.0105], 8, AO_MID, AO_HI, true, true
	)
	FloraPalette.add_branch_chain(
		b, "plastic_green_bin",
		[g_pos + g_fwd * 0.009, g_pos + g_fwd * 0.0115],
		[0.007, 0.007], 8, AO_MID, AO_HI, false, true
	)

	# Chốt an toàn kéo vòng vàng nhỏ gọn
	var pin_pos: Vector3 = valve_c + rot_y * Vector3(-dir_s * 0.017, 0.020, 0.006)
	b.box("pccc_yellow_label", Transform3D(rot_y, pin_pos), Vector3(0.012, 0.014, 0.005), AO_MID, AO_HI, true)

	# 4. Nhãn hướng dẫn cong ôm sát thân trụ tròn
	if label_style == "yellow_front":
		_add_curved_cylinder_label(b, "ext_label_yellow", base, r + 0.0020, body_h * 0.24, body_h * 0.74, -56.0, 56.0, 10)
	elif label_style == "yellow_front_with_tag":
		_add_curved_cylinder_label(b, "ext_label_yellow", base, r + 0.0020, body_h * 0.24, body_h * 0.76, -56.0, 56.0, 10)
		_add_curved_cylinder_label(b, "ext_sticker_white", base, r + 0.0024, body_h * 0.09, body_h * 0.19, -22.0, 14.0, 6)
	elif label_style == "white_sticker":
		_add_curved_cylinder_label(b, "ext_sticker_white", base, r + 0.0020, body_h * 0.48, body_h * 0.68, -48.0, -4.0, 6)

	# 5. Vòi phun cao su đen uốn cong Bezier 10 đốt mượt mà & loa phun CO2 gọn trong khung AABB
	_build_extinguisher_hose(b, base, valve_c, hose_mode)


func _add_curved_cylinder_label(
	b: Builder,
	mat_key: String,
	base: Vector3,
	r_label: float,
	y_bot_rel: float,
	y_top_rel: float,
	ang_start_deg: float,
	ang_end_deg: float,
	segs: int
) -> void:
	var y0: float = base.y + y_bot_rel
	var y1: float = base.y + y_top_rel
	for i: int in range(segs):
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		var a0: float = deg_to_rad(lerpf(ang_start_deg, ang_end_deg, u0))
		var a1: float = deg_to_rad(lerpf(ang_start_deg, ang_end_deg, u1))

		var n0 := Vector3(sin(a0), 0.0, cos(a0))
		var n1 := Vector3(sin(a1), 0.0, cos(a1))

		var p_bl := Vector3(base.x + n0.x * r_label, y0, base.z + n0.z * r_label)
		var p_br := Vector3(base.x + n1.x * r_label, y0, base.z + n1.z * r_label)
		var p_tr := Vector3(base.x + n1.x * r_label, y1, base.z + n1.z * r_label)
		var p_tl := Vector3(base.x + n0.x * r_label, y1, base.z + n0.z * r_label)

		b.tri(mat_key, [p_tl, p_tr, p_br], [n0, n1, n1], [Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, 1.0)], [AO_HI, AO_HI, AO_MID])
		b.tri(mat_key, [p_tl, p_br, p_bl], [n0, n1, n0], [Vector2(u0, 0.0), Vector2(u1, 1.0), Vector2(u0, 1.0)], [AO_HI, AO_MID, AO_MID])


func _build_extinguisher_hose(b: Builder, base: Vector3, valve_c: Vector3, hose_mode: String) -> void:
	var pts: Array = []
	var has_co2_horn: bool = false

	match hose_mode:
		"floor_left":
			# Vòi bình trái dưới khay uốn mượt vào mép sau-phải khay
			pts = _eval_cubic_bezier(
				valve_c + Vector3(-0.015, 0.008, -0.006),
				valve_c + Vector3(-0.072, -0.004, -0.042),
				Vector3(base.x - 0.088, base.y + 0.25, base.z - 0.042),
				Vector3(base.x - 0.076, base.y + 0.11, base.z - 0.012),
				9
			)
		"floor_right":
			# Vòi bình phải dưới khay cong mượt bên mép phải khay đúng IMG_5229.jpg!
			pts = _eval_cubic_bezier(
				valve_c + Vector3(0.016, 0.008, 0.004),
				valve_c + Vector3(0.110, 0.012, 0.036),
				Vector3(base.x + 0.125, base.y + 0.23, base.z + 0.042),
				Vector3(base.x + 0.084, base.y + 0.07, base.z + 0.018),
				10
			)
		"top_right_cross_left":
			# Vòi bình trên-phải vòng cung Bezier mượt sang mép trái nóc tủ (khớp IMG_5229.jpg!)
			pts = _eval_cubic_bezier(
				valve_c + Vector3(-0.016, 0.008, 0.010),
				Vector3(0.205, valve_c.y + 0.036, 0.056),
				Vector3(0.052, valve_c.y - 0.025, 0.072),
				Vector3(-0.012, valve_c.y - 0.215, 0.076),
				11
			)
			has_co2_horn = true
		"top_left_cross_right":
			# Vòi bình trên-trái vòng cung Bezier mượt sang phải, giữ gọn max_x <= 0.478 m!
			pts = _eval_cubic_bezier(
				valve_c + Vector3(0.016, 0.008, 0.008),
				Vector3(0.255, valve_c.y + 0.042, 0.006),
				Vector3(0.415, valve_c.y - 0.018, 0.038),
				Vector3(0.440, valve_c.y - 0.205, 0.062),
				11
			)
			has_co2_horn = true
		_:
			return

	var rads: Array = []
	for i: int in range(pts.size()):
		rads.append(0.0092 if i == 0 else 0.0088)

	FloraPalette.add_branch_chain(b, "rubber_hose_black", pts, rads, 8, AO_BOT, AO_MID, true, true)

	# Đầu vòi phun kim loại & loa phun CO2 loe đen
	var n_pts: int = pts.size()
	var p_prev: Vector3 = pts[n_pts - 2]
	var p_tip: Vector3 = pts[n_pts - 1]
	var dir: Vector3 = (p_tip - p_prev).normalized()
	if has_co2_horn:
		# Cổ nối kim loại kẹp đầu vòi
		FloraPalette.add_branch_chain(b, "sign_back_steel", [p_tip - dir * 0.008, p_tip + dir * 0.012], [0.011, 0.011], 8, AO_MID, AO_HI, true, true)
		# Loa phun CO2 hình phễu loe đen gọn gàng
		FloraPalette.add_branch_chain(
			b, "rubber_hose_black",
			[p_tip + dir * 0.010, p_tip + dir * 0.044, p_tip + dir * 0.082],
			[0.0105, 0.019, 0.025],
			10, AO_BOT, AO_MID, true, true
		)
		# Miệng đen sâu trong lòng loa phun
		FloraPalette.add_branch_chain(
			b, "cast_iron_dark",
			[p_tip + dir * 0.078, p_tip + dir * 0.084],
			[0.019, 0.021],
			10, AO_CAVITY, AO_CAVITY, true, true
		)
	else:
		# Đầu vòi phun bình bột nhỏ gọn có vòng kẹp kim loại
		FloraPalette.add_branch_chain(b, "sign_back_steel", [p_tip - dir * 0.012, p_tip + dir * 0.008], [0.0105, 0.0095], 8, AO_MID, AO_HI, true, true)


# ==============================================================================
# 4. CẶP BẢNG "TIÊU LỆNH CHỮA CHÁY" (TRÁI) & "NỘI QUY PCCC" (PHẢI) ÁP TƯỜNG
# ==============================================================================

func _build_wall_signs(b: Builder) -> void:
	var z_wall: float = -0.140
	var z_plate0: float = -0.136
	var z_plate1: float = -0.128
	var z_face: float = z_plate1 + 0.0018

	# 1. Bảng trái: "TIÊU LỆNH CHỮA CHÁY" (rộng 0.48 × cao 0.36 m, y = 1.26..1.62)
	var tl_x0: float = -0.470
	var tl_x1: float = 0.010
	var tl_y0: float = 1.260
	var tl_y1: float = 1.620
	# Lưng tấm tôn dùng sign_back_steel xám đậm (HẾT CHÁY TRẮNG ở view_back.png!) + 2 thanh nẹp áp tường tại z = -0.140
	_box_mm(b, "sign_back_steel", Vector3(tl_x0, tl_y0, z_plate0), Vector3(tl_x1, tl_y1, z_plate1), AO_BOT, AO_MID, true)
	for sx_bar: float in [tl_x0 + 0.07, tl_x1 - 0.07]:
		_box_mm(b, "cast_iron_dark", Vector3(sx_bar - 0.014, tl_y0 + 0.028, z_wall), Vector3(sx_bar + 0.014, tl_y1 - 0.028, z_plate0), AO_BOT, AO_MID, true)
	_add_uv_quad(
		b, "sign_tieu_lenh",
		Vector3(tl_x0 + 0.003, tl_y0 + 0.003, z_face),
		Vector3(tl_x1 - 0.003, tl_y0 + 0.003, z_face),
		Vector3(tl_x1 - 0.003, tl_y1 - 0.003, z_face),
		Vector3(tl_x0 + 0.003, tl_y1 - 0.003, z_face),
		Vector3.BACK, AO_MID, AO_HI
	)
	for sx: float in [tl_x0 + 0.014, tl_x1 - 0.014]:
		for sy: float in [tl_y0 + 0.014, tl_y1 - 0.014]:
			_box_mm(b, "cast_iron_dark", Vector3(sx - 0.004, sy - 0.004, z_face), Vector3(sx + 0.004, sy + 0.004, z_face + 0.003), AO_BOT, AO_MID, true)

	# 2. Bảng phải: "NỘI QUY PHÒNG CHÁY VÀ CHỮA CHÁY" (rộng 0.39 × cao 0.44 m, y = 1.18..1.62)
	var nq_x0: float = 0.045
	var nq_x1: float = 0.435
	var nq_y0: float = 1.180
	var nq_y1: float = 1.620
	_box_mm(b, "pccc_red_deep", Vector3(nq_x0, nq_y0, z_plate0), Vector3(nq_x1, nq_y1, z_plate1), AO_BOT, AO_MID, true)
	for sx_bar: float in [nq_x0 + 0.065, nq_x1 - 0.065]:
		_box_mm(b, "sign_back_steel", Vector3(sx_bar - 0.014, nq_y0 + 0.032, z_wall), Vector3(sx_bar + 0.014, nq_y1 - 0.032, z_plate0), AO_BOT, AO_MID, true)
	_add_uv_quad(
		b, "sign_noi_quy",
		Vector3(nq_x0 + 0.003, nq_y0 + 0.003, z_face),
		Vector3(nq_x1 - 0.003, nq_y0 + 0.003, z_face),
		Vector3(nq_x1 - 0.003, nq_y1 - 0.003, z_face),
		Vector3(nq_x0 + 0.003, nq_y1 - 0.003, z_face),
		Vector3.BACK, AO_MID, AO_HI
	)
	for sx: float in [nq_x0 + 0.014, nq_x1 - 0.014]:
		for sy: float in [nq_y0 + 0.014, nq_y1 - 0.014]:
			_box_mm(b, "cast_iron_dark", Vector3(sx - 0.004, sy - 0.004, z_face), Vector3(sx + 0.004, sy + 0.004, z_face + 0.003), AO_BOT, AO_MID, true)


# ==============================================================================
# 5. BỘ VẼ TEXTURE PIXEL-ART THỦ TỤC (NEAREST, SÁT ẢNH THỰC ĐỊA IMG_5229.jpg)
# ==============================================================================

func _fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ax0: int = maxi(0, x0)
	var ay0: int = maxi(0, y0)
	var ax1: int = mini(w, x0 + rw)
	var ay1: int = mini(h, y0 + rh)
	for y: int in range(ay0, ay1):
		for x: int in range(ax0, ax1):
			img.set_pixel(x, y, col)


func _frame_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color, thick: int = 1) -> void:
	_fill_rect(img, x0, y0, rw, thick, col)
	_fill_rect(img, x0, y0 + rh - thick, rw, thick, col)
	_fill_rect(img, x0, y0, thick, rh, col)
	_fill_rect(img, x0 + rw - thick, y0, thick, rh, col)


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _draw_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2: int = r * r
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_set_px(img, cx + dx, cy + dy, col)


func _draw_text(img: Image, x0: int, y0: int, txt: String, col: Color, scale: int = 1, gap: int = 1) -> int:
	var cx: int = x0
	for i: int in range(txt.length()):
		var ch: String = txt.substr(i, 1)
		var rows: Array = FONT_3X5.get(ch, FONT_3X5[" "])
		for ry: int in range(5):
			var mask: int = int(rows[ry])
			for rx: int in range(3):
				if (mask & (1 << (2 - rx))) != 0:
					_fill_rect(img, cx + rx * scale, y0 + ry * scale, scale, scale, col)
		cx += 3 * scale + gap
	return cx - x0


func _draw_text_centered(img: Image, cx: int, y0: int, txt: String, col: Color, scale: int = 1, gap: int = 1) -> void:
	var tw: int = txt.length() * (3 * scale + gap) - gap
	_draw_text(img, cx - tw / 2, y0, txt, col, scale, gap)


func _draw_text_centered_shadow(img: Image, cx: int, y0: int, txt: String, col: Color, shadow_col: Color, scale: int = 1, gap: int = 1) -> void:
	var tw: int = txt.length() * (3 * scale + gap) - gap
	var x0: int = cx - tw / 2
	_draw_text(img, x0 + 1, y0 + 1, txt, shadow_col, scale, gap)
	_draw_text(img, x0 - 1, y0, txt, shadow_col, scale, gap)
	_draw_text(img, x0 + 1, y0, txt, shadow_col, scale, gap)
	_draw_text(img, x0, y0 - 1, txt, shadow_col, scale, gap)
	_draw_text(img, x0, y0 + 1, txt, shadow_col, scale, gap)
	_draw_text(img, x0, y0, txt, col, scale, gap)


func _paint_tieu_lenh_board() -> Image:
	# Bảng "TIÊU LỆNH CHỮA CHÁY" 4 ô chuẩn Việt Nam (192 × 144 px) — bám sát IMG_5229.jpg
	var w: int = 192
	var h: int = 144
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg := Color.html("#c4c8ce")
	var bg_edge := Color.html("#888f99")
	var red_hdr := Color.html("#9c181e")
	var red_bright := Color.html("#c42525")
	var blue_box := Color.html("#1a3c74")
	var yellow_acc := Color.html("#dfb032")
	var dark_ink := Color.html("#1c222e")
	var white_hi := Color.html("#e4e7ea")

	img.fill(bg)
	_frame_rect(img, 0, 0, w, h, bg_edge, 3)
	_frame_rect(img, 4, 4, w - 8, h - 8, Color.html("#a4aab4"), 1)

	# Tiêu đề đỏ đậm ở trên cùng: "TIÊU LỆNH CHỮA CHÁY" (có dấu mũ Ê, nặng Ệ, ngã Ữ, sắc Á chuẩn tọa độ!)
	var title_str: String = "TIEU LENH CHUA CHAY"
	var tw: int = title_str.length() * (3 * 2 + 2) - 2 # 150 px -> x0 = 21
	var tx0: int = (w - tw) / 2
	_draw_text(img, tx0, 11, title_str, red_hdr, 2, 2)
	# Dấu mũ chữ Ê (index 2: x = tx0 + 2*8 = 37)
	_set_px(img, tx0 + 18, 8, red_hdr)
	_fill_rect(img, tx0 + 17, 9, 4, 1, red_hdr)
	# Dấu mũ + chấm nặng chữ Ệ (index 6: x = tx0 + 6*8 = 69)
	_set_px(img, tx0 + 50, 8, red_hdr)
	_fill_rect(img, tx0 + 49, 9, 4, 1, red_hdr)
	_fill_rect(img, tx0 + 50, 22, 2, 2, red_hdr)
	# Dấu móc + ngã chữ Ữ (index 12: x = tx0 + 12*8 = 117)
	_fill_rect(img, tx0 + 97, 8, 4, 1, red_hdr)
	# Dấu sắc chữ Á (index 17: x = tx0 + 17*8 = 157)
	_set_px(img, tx0 + 139, 8, red_hdr)
	_set_px(img, tx0 + 138, 9, red_hdr)

	# 4 cột ô số 1, 2, 3, 4 viền xanh dương đậm
	var box_y: int = 35
	var box_h: int = 97
	var col_w: int = 43
	var start_x: int = 9
	for idx: int in range(4):
		var bx: int = start_x + idx * (col_w + 1)
		_fill_rect(img, bx + 1, box_y + 1, col_w - 2, box_h - 2, Color.html("#cfd4da"))
		_frame_rect(img, bx, box_y, col_w, box_h, blue_box, 2)

		# Huy hiệu tròn số 1..4 màu xanh viền trắng chữ đỏ nổi trên đỉnh mỗi ô
		var cx: int = bx + col_w / 2
		_draw_disc(img, cx, box_y, 9, blue_box)
		_draw_disc(img, cx, box_y, 7, white_hi)
		_draw_text_centered(img, cx, box_y - 4, String.num_int64(idx + 1), red_hdr, 2, 1)

		if idx == 0:
			# Ô 1: Ngọn lửa đỏ rực có chóp nhọn + chữ trắng "BÁO ĐỘNG"
			_fill_rect(img, bx + 4, box_y + 18, col_w - 8, 40, red_bright)
			_fill_rect(img, bx + 6, box_y + 13, 6, 7, red_bright)
			_fill_rect(img, bx + 16, box_y + 10, 9, 10, red_bright)
			_fill_rect(img, bx + 28, box_y + 12, 8, 8, red_bright)
			_draw_text_centered(img, cx, box_y + 24, "BAO", white_hi, 2, 1)
			_draw_text_centered(img, cx, box_y + 39, "DONG", white_hi, 2, 1)
		elif idx == 1:
			# Ô 2: Cúp cầu dao điện (hộp cầu dao vàng + cần gạt đỏ + bàn tay)
			_fill_rect(img, bx + 17, box_y + 15, 16, 36, yellow_acc)
			_frame_rect(img, bx + 17, box_y + 15, 16, 36, dark_ink, 1)
			_fill_rect(img, bx + 22, box_y + 20, 6, 14, white_hi)
			_fill_rect(img, bx + 7, box_y + 33, 18, 6, red_bright)
			_fill_rect(img, bx + 5, box_y + 30, 9, 10, Color.html("#d49b72"))
		elif idx == 2:
			# Ô 3: Bình chữa cháy đỏ + xô cát vàng dập đám lửa
			_fill_rect(img, bx + 6, box_y + 22, 11, 28, red_bright)
			_fill_rect(img, bx + 8, box_y + 16, 7, 6, dark_ink)
			_fill_rect(img, bx + 22, box_y + 20, 14, 14, yellow_acc)
			_fill_rect(img, bx + 24, box_y + 34, 10, 14, red_bright)
			_fill_rect(img, bx + 17, box_y + 24, 7, 5, Color.html("#3e7ec4"))
		else:
			# Ô 4: Tay cầm ống nghe điện thoại đỏ gọi 114
			_fill_rect(img, bx + 8, box_y + 16, 26, 8, red_bright)
			_fill_rect(img, bx + 6, box_y + 21, 7, 7, red_bright)
			_fill_rect(img, bx + 29, box_y + 21, 7, 7, red_bright)
			_fill_rect(img, bx + 11, box_y + 32, 20, 18, Color.html("#858d99"))
			_draw_disc(img, cx, box_y + 41, 6, white_hi)
			_draw_disc(img, cx, box_y + 41, 3, dark_ink)

		var ty: int = box_y + 65
		_fill_rect(img, bx + 5, ty, col_w - 10, 2, dark_ink)
		_fill_rect(img, bx + 7, ty + 6, col_w - 14, 2, dark_ink)
		_fill_rect(img, bx + 6, ty + 12, col_w - 12, 2, dark_ink)
		_fill_rect(img, bx + 10, ty + 18, col_w - 20, 2, dark_ink)

	return img


func _paint_noi_quy_board() -> Image:
	# Bảng "NỘI QUY PHÒNG CHÁY VÀ CHỮA CHÁY" nền đỏ sẫm chữ vàng (156 × 176 px) — IMG_5229.jpg
	var w: int = 156
	var h: int = 176
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var red_bg := Color.html("#8e161c")
	var red_dark := Color.html("#590d12")
	var gold := Color.html("#e0b342")
	var gold_soft := Color.html("#c08c2e")

	img.fill(red_bg)
	_frame_rect(img, 0, 0, w, h, red_dark, 3)
	_frame_rect(img, 5, 5, w - 10, h - 10, gold_soft, 1)

	# Góc trên trái: biểu tượng ống nghe nhỏ + số 114 vàng sáng
	_fill_rect(img, 10, 14, 4, 9, gold)
	_fill_rect(img, 13, 14, 3, 3, gold)
	_fill_rect(img, 13, 20, 3, 3, gold)
	_draw_text(img, 19, 13, "114", gold, 2, 1)
	# Tiêu đề vàng giữa-phải: "NỘI QUY"
	_draw_text_centered(img, 100, 12, "NOI QUY", gold, 2, 2)
	# Dấu mũ + nặng chữ Ộ trên "NOI"
	_fill_rect(img, 82, 9, 4, 1, gold)
	_fill_rect(img, 83, 23, 2, 2, gold)
	# Phụ đề: "PHONG CHAY VA CHUA CHAY"
	_draw_text_centered(img, w / 2, 29, "PHONG CHAY VA CHUA CHAY", gold, 1, 1)
	_fill_rect(img, 14, 38, w - 28, 1, gold_soft)

	# 8 điều nội quy chữ vàng xếp hàng gọn gàng
	var cur_y: int = 46
	for idx: int in range(8):
		_fill_rect(img, 12, cur_y, 7, 3, gold)
		_fill_rect(img, 23, cur_y, w - 36 - ((idx * 11) % 18), 2, gold_soft)
		_fill_rect(img, 23, cur_y + 5, w - 42 - ((idx * 7) % 24), 2, gold_soft)
		if idx % 2 == 0:
			_fill_rect(img, 23, cur_y + 10, w - 58, 1, gold_soft)
			cur_y += 16
		else:
			cur_y += 14

	# Vệt xước nhẹ đặc trưng thực tế ở giữa bảng (IMG_5229.jpg)
	_fill_rect(img, 54, 88, 64, 2, Color.html("#4c0b10"))
	return img


func _paint_glass_pccc_decal() -> Image:
	# Chữ trắng sắc nét có bóng viền tối 1px: "PCCC / FIRE HOSE REEL / 114" (128 × 180 px, ALPHA_SCISSOR)
	var w: int = 128
	var h: int = 180
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var white := Color.html("#f2f4f6")
	var white_soft := Color.html("#dfe4ea")
	var outline := Color.html("#1a1e26")
	var sheen := Color.html("#b4d0e0")

	# Đẩy cụm chữ lên cao hơn một chút (y = 40..98) + bóng viền 1px giúp đọc sắc nét 100% trước cuộn vòi!
	_draw_text_centered_shadow(img, w / 2, 42, "PCCC", white, outline, 5, 4)
	_draw_text_centered_shadow(img, w / 2, 74, "FIRE HOSE REEL", white, outline, 2, 1)

	# Biểu tượng điện thoại + số "114" có bóng viền đọc rõ từng số
	_fill_rect(img, 41, 91, 12, 5, outline)
	_fill_rect(img, 42, 92, 10, 3, white_soft)
	_fill_rect(img, 41, 95, 3, 3, white_soft)
	_fill_rect(img, 50, 95, 3, 3, white_soft)
	_draw_text_centered_shadow(img, 72, 89, "114", white, outline, 2, 2)

	# 2 vệt sáng phản chiếu kính pixel-art cực mảnh ở góc trên trái
	for i: int in range(16):
		_set_px(img, 10 + i, 24 - i, sheen)
		_set_px(img, 11 + i, 24 - i, sheen)
		if i < 10:
			_set_px(img, 12 + i, 32 - i, sheen)

	return img


func _paint_extinguisher_yellow_label() -> Image:
	# Tem hướng dẫn vàng nghệ trên thân bình chữa cháy (64 × 80 px) — bám sát IMG_5229.jpg
	var w: int = 64
	var h: int = 80
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var yellow := Color.html("#d49d2a")
	var yellow_hi := Color.html("#e2b546")
	var black := Color.html("#1a1d24")
	var red := Color.html("#9c181e")
	var white := Color.html("#dde0dc")

	img.fill(yellow)
	_frame_rect(img, 0, 0, w, h, red, 2)
	_fill_rect(img, 3, 3, w - 6, 12, yellow_hi)
	_fill_rect(img, 4, 14, w - 8, 7, black)
	_fill_rect(img, 8, 16, w - 16, 3, yellow_hi)
	_fill_rect(img, 6, 6, w - 12, 3, black)

	for k: int in range(3):
		var px: int = 5 + k * 19
		_fill_rect(img, px, 25, 16, 22, yellow_hi)
		_frame_rect(img, px, 25, 16, 22, black, 1)
		_fill_rect(img, px + 3, 30, 5, 12, red)
		_fill_rect(img, px + 9, 34, 4, 8, black)

	for row: int in range(6):
		var ly: int = 52 + row * 4
		_fill_rect(img, 6, ly, w - 12 - ((row * 5) % 10), 2, black)

	_fill_rect(img, 4, h - 7, w - 8, 3, red)
	_fill_rect(img, 20, h - 12, 24, 5, white)
	return img


func _paint_inspection_sticker() -> Image:
	# Tem kiểm định trắng nhỏ dán trên thân bình (32 × 24 px)
	var w: int = 32
	var h: int = 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color.html("#cfd2ce"))
	_frame_rect(img, 0, 0, w, h, Color.html("#727882"), 1)
	_fill_rect(img, 3, 3, w - 6, 3, Color.html("#9c1a20"))
	for row: int in range(4):
		_fill_rect(img, 3, 9 + row * 3, w - 7 - (row % 2) * 4, 1, Color.html("#2e3440"))
	return img


func _paint_hose_coil_disc() -> Image:
	# Mặt đĩa cuộn vòi rồng vải bạt trắng xám đổ bóng dịu trong lòng tủ (64 × 64 px) — IMG_5229.jpg
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c_light := Color.html("#aeb3b9")
	var c_mid := Color.html("#90969e")
	var c_seam := Color.html("#5e646e")
	var c_dark := Color.html("#1b1f27")
	var c_hub := Color.html("#454c57")

	var half: float = float(sz) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var dx: float = (float(x) + 0.5 - half) / half
			var dy: float = (float(y) + 0.5 - half) / half
			var dist: float = sqrt(dx * dx + dy * dy)
			if dist > 1.0:
				img.set_pixel(x, y, c_seam)
				continue
			if dist < 0.25:
				var col_core: Color = c_hub if (absf(dx) < 0.14 and absf(dy) < 0.16 and ((x + y) % 3 != 0)) else c_dark
				img.set_pixel(x, y, col_core)
				continue
			var ang: float = atan2(dy, dx)
			var spiral: float = dist * 11.5 + ang / TAU
			var frac: float = spiral - floorf(spiral)
			# Bóng tối nhẹ ở nửa trên (chìm trong bóng mái tủ) giúp chữ trắng PCCC / FIRE HOSE REEL / 114 nổi cực rõ!
			var shade: float = clampf(0.84 + dy * 0.14 - absf(dx) * 0.08, 0.64, 0.96)
			var base_col: Color = c_seam if frac < 0.26 else (c_light if frac > 0.62 else c_mid)
			img.set_pixel(x, y, Color(base_col.r * shade, base_col.g * shade, base_col.b * shade, 1.0))

	return img
