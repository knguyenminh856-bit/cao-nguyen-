@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (V1 — Self-Fix Pass 1) — Tủ Máy Bán Nước Giải Khát Tự Động Ngoài Sân Trường Có Mái Che Nhỏ Xanh Dương (TĨNH 100%, 0 HOẠT ẢNH).
## Đối chiếu thực địa: 3a76705be9_s004_t005s_f00275.jpg, IMG_5398.jpg, IMG_5404.jpg, SPEC_ITEMS.json.
## Hợp đồng kỹ thuật: 1 u = 1 m = 32 texels, lọc Nearest, Origin (0, 0, 0) tại tâm mặt đáy tiếp đất (min_y = 0.0),
## mặt tủ kính trưng bày hướng +Z, kích thước chuẩn X × Z × Y = 1.12 × 0.82 × 1.94 m, tương thích 100% gl_compatibility / WebGL2.

const AO_DARK := Color(0.74, 0.77, 0.83)
const AO_LO := Color(0.82, 0.85, 0.90)
const AO_MID := Color(0.89, 0.91, 0.95)
const AO_CAB_HI := Color(0.88, 0.90, 0.94)
const AO_HI := Color.WHITE

@export_range(0.92, 1.45, 0.02) var total_width: float = 1.12:
	set(v):
		total_width = clampf(v, 0.92, 1.45)
		_queue()

@export_range(0.68, 1.15, 0.02) var total_depth: float = 0.82:
	set(v):
		total_depth = clampf(v, 0.68, 1.15)
		_queue()

@export_range(1.65, 2.25, 0.02) var total_height: float = 1.94:
	set(v):
		total_height = clampf(v, 1.65, 2.25)
		_queue()

@export_range(3, 6, 1) var shelf_tiers: int = 5:
	set(v):
		shelf_tiers = clampi(v, 3, 6)
		_queue()

@export var show_rain_canopy: bool = true:
	set(v):
		show_rain_canopy = v
		_queue()

@export var show_stocked_drinks: bool = true:
	set(v):
		show_stocked_drinks = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var sx: float = total_width / 1.12
	var sz: float = total_depth / 0.82
	var z_min: float = (-0.40 if show_rain_canopy else -0.37) * sz
	var z_max: float = (0.42 if show_rain_canopy else 0.27) * sz
	var hw: float = (0.56 if show_rain_canopy else 0.51) * sx
	var local_r := Rect2(-hw, z_min, hw * 2.0, z_max - z_min)
	if is_inside_tree():
		return _xz_bounds(local_r)
	return Rect2(position.x + local_r.position.x, position.z + local_r.position.y, local_r.size.x, local_r.size.y)


func _make_pixel_plate_mat(img: Image, rough_val: float = 0.52, spec_val: float = 0.24, emit_energy: float = 0.0, emit_col: Color = Color.BLACK) -> StandardMaterial3D:
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.roughness = rough_val
	mat.metallic_specular = spec_val
	mat.vertex_color_use_as_albedo = true
	if emit_energy > 0.001:
		mat.emission_enabled = true
		mat.emission = emit_col
		mat.emission_energy_multiplier = emit_energy
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	return mat


func _make_glass_mat(col: Color, rough_val: float, spec_val: float) -> StandardMaterial3D:
	var gm := StandardMaterial3D.new()
	gm.albedo_color = col
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gm.roughness = rough_val
	gm.metallic = 0.04
	gm.metallic_specular = spec_val
	return gm


func _build_materials() -> Dictionary:
	var mats: Dictionary = {
		# Vỏ tủ thép sơn tĩnh điện trắng xám chống lóa ACES (khử 100% cháy trắng mặt lưng & hông)
		"cabinet_white": Kit._smat(11, ["#656d7c", "#818a9b", "#a1aab9", "#c2cbd6"], {"rough": 0.64, "spec": 0.16, "bump": 0.03}),
		"rear_panel_grey": Kit._smat(11, ["#3f4652", "#566070", "#717c8f", "#8f9bad"], {"rough": 0.72, "spec": 0.14, "bump": 0.04}),
		"cabinet_seam": Kit._smat(11, ["#333945", "#495161", "#646e80", "#848fa3"], {"rough": 0.62, "spec": 0.20, "bump": 0.04}),
		"accent_blue": Kit._smat(11, ["#0f396b", "#17559c", "#2072cc", "#3a92eb"], {"rough": 0.42, "spec": 0.34, "bump": 0.03}),
		# Tấm lợp nhựa lấy sáng polycarbonate xanh dương mịn sạch (0 sọc lều, 0 cháy nắng)
		"canopy_poly_blue": Kit._smat(11, ["#0e3e73", "#15589e", "#1e72c4", "#328ce0"], {"rough": 0.50, "spec": 0.22, "bump": 0.03}),
		"canopy_steel": Kit._smat(11, ["#565f6e", "#768091", "#9aa4b5", "#c0cad6"], {"rough": 0.46, "spec": 0.36, "bump": 0.04}),
		"interior_dark": Kit._smat(11, ["#1a202c", "#2b3446", "#414e66", "#5c6c87"], {"rough": 0.68, "spec": 0.22, "bump": 0.04}),
		"chassis_dark": Kit._smat(11, ["#11141b", "#1d222d", "#2f3644", "#464f60"], {"rough": 0.66, "spec": 0.24, "bump": 0.05}),
		"rubber_black": Kit._smat(11, ["#0e1015", "#181b22", "#262a34", "#393f4c"], {"rough": 0.84, "spec": 0.14, "bump": 0.06}),
		"shelf_steel": Kit._smat(11, ["#505866", "#737d8e", "#9ba5b5", "#c5ced9"], {"rough": 0.36, "spec": 0.52, "bump": 0.04}),
		"chrome_bright": Kit._smat(11, ["#3c4554", "#687587", "#9eabbd", "#dce5f0"], {"rough": 0.22, "spec": 0.82, "bump": 0.03}),
		"divider_white": Kit._smat(11, ["#838c9c", "#a8b1c0", "#cbd3df", "#edf1f6"], {"rough": 0.42, "spec": 0.38, "bump": 0.02}),
		"push_bezel_green": Kit._smat(11, ["#21382b", "#345743", "#4c7a5f", "#6d9e80"], {"rough": 0.48, "spec": 0.32, "bump": 0.04}),
		"sticker_maroon": Kit._smat(11, ["#45131c", "#6b1e29", "#912b37", "#b5414c"], {"rough": 0.54, "spec": 0.24, "bump": 0.02}),
		"led_strip_cool": Kit._smat(11, ["#6e98d1", "#9ec4f5", "#cfe6ff", "#f5fbff"], {"rough": 0.18, "spec": 0.60, "bump": 0.01, "emissive": 1.45, "emit_color": Color(0.70, 0.88, 1.0)}),
		"led_track_blue": Kit._smat(11, ["#19365e", "#28558f", "#3c7ac4", "#64a4eb"], {"rough": 0.36, "spec": 0.45, "bump": 0.02}),
		"led_red_dot": Kit._smat(11, ["#6e1119", "#a81b24", "#de2b33", "#ff5c5c"], {"rough": 0.26, "spec": 0.55, "bump": 0.01, "emissive": 1.15, "emit_color": Color(1.0, 0.24, 0.22)}),
		"led_green_slot": Kit._smat(11, ["#114f32", "#1c804e", "#2bb56e", "#5ee69c"], {"rough": 0.26, "spec": 0.55, "bump": 0.01, "emissive": 0.95, "emit_color": Color(0.22, 0.92, 0.54)}),

		# Nhóm vật liệu 4-tone chai/lon nước giải khát trưng bày trong tủ (tươi rõ sau lớp kính trong)
		"drink_red": Kit._smat(11, ["#631119", "#9e1c26", "#d62d35", "#fa5552"], {"rough": 0.34, "spec": 0.56, "bump": 0.02}),
		"drink_blue": Kit._smat(11, ["#122e63", "#1d4da1", "#2c74db", "#55a0fa"], {"rough": 0.34, "spec": 0.56, "bump": 0.02}),
		"drink_cyan": Kit._smat(11, ["#134963", "#1f769c", "#32a8d4", "#66d4f7"], {"rough": 0.32, "spec": 0.58, "bump": 0.02}),
		"drink_green": Kit._smat(11, ["#134a26", "#1f7a3c", "#30ad54", "#5cdb78"], {"rough": 0.34, "spec": 0.56, "bump": 0.02}),
		"drink_orange": Kit._smat(11, ["#732a11", "#b34719", "#e66d26", "#ffa047"], {"rough": 0.34, "spec": 0.56, "bump": 0.02}),
		"drink_yellow": Kit._smat(11, ["#7a5211", "#b8801a", "#e8af28", "#ffdb54"], {"rough": 0.34, "spec": 0.56, "bump": 0.02}),
		"drink_coffee": Kit._smat(11, ["#2e1b15", "#4f3024", "#754836", "#9e6850"], {"rough": 0.38, "spec": 0.48, "bump": 0.02}),
		"drink_white": Kit._smat(11, ["#858e9e", "#aeb7c7", "#d4dce8", "#f4f7fb"], {"rough": 0.34, "spec": 0.52, "bump": 0.02}),

		# Nhóm mặt tem / màn hình pixel-art thủ tục (Nearest, chống lóa góc thấp -8°)
		"plate_warn": _make_pixel_plate_mat(_img_warning_banner(), 0.52, 0.24),
		"plate_push": _make_pixel_plate_mat(_img_push_flap(), 0.42, 0.38),
		"plate_screen": _make_pixel_plate_mat(_img_touchscreen_panel(), 0.46, 0.22, 0.14, Color(0.18, 0.40, 0.66)),
		"plate_guide_small": _make_pixel_plate_mat(_img_guide_small(), 0.52, 0.24),
		"plate_guide_wide": _make_pixel_plate_mat(_img_guide_wide(), 0.52, 0.24),
		"plate_badge": _make_pixel_plate_mat(_img_top_badge(), 0.36, 0.48),
		"plate_spec_rear": _make_pixel_plate_mat(_img_rear_spec_plate(), 0.48, 0.32),

		# Mặt kính tủ trưng bày trong trẻo nhìn rõ trọn vẹn 5 tầng lon/chai + dải phản quang nhẹ
		"showcase_glass": _make_glass_mat(Color(0.76, 0.90, 0.98, 0.09), 0.10, 0.72),
		"showcase_glass_glint": _make_glass_mat(Color(0.92, 0.97, 1.00, 0.11), 0.08, 0.80),
	}
	return mats


func _build(root: Node3D) -> void:
	var mats: Dictionary = _build_materials()
	var bs := Builder.new()
	bs.mats = mats
	var bg := Builder.new()
	bg.mats = mats

	var sx: float = total_width / 1.12
	var sz: float = total_depth / 0.82
	var sy: float = total_height / 1.94

	# Tọa độ khung chuẩn (mặc định sx=sz=sy=1.0 -> AABB size chính xác [1.12, 1.94, 0.82], min_y = 0.0)
	var cab_hw: float = 0.510 * sx
	var z_cab_back: float = -0.370 * sz
	var z_cab_seam: float = 0.192 * sz
	var z_door_back: float = 0.198 * sz
	var z_door_front: float = 0.250 * sz

	var y_foot_top: float = 0.056 * sy
	var y_chassis_top: float = 0.072 * sy
	var y_cab_top: float = (1.760 * sy) if show_rain_canopy else total_height

	# Vách chia đứng giữa Cửa Kính Trưng Bày bên trái (~68%) và Cột Điều Khiển/Tiền bên phải (~32%)
	var x_split: float = 0.182 * sx
	var wall_t: float = 0.034 * sx

	# Ô kính trưng bày ở cánh trái
	var win_x0: float = -0.430 * sx
	var win_x1: float = 0.122 * sx
	var win_y0: float = 0.545 * sy
	var win_y1: float = y_cab_top - 0.118 * sy

	# Lòng khoang trưng bày âm sâu thật 3D
	var cav_x0: float = -cab_hw + wall_t
	var cav_x1: float = x_split - 0.012 * sx
	var cav_y0: float = 0.515 * sy
	var cav_y1: float = y_cab_top - 0.072 * sy
	var cav_z0: float = z_cab_back + 0.048 * sz
	var cav_z1: float = z_cab_seam

	# 1. Bốn chân tăng đưa cao su-thép chạm đất y = 0.000 + khung gầm thép đáy kín (bottom = true)
	_build_feet_and_chassis(bs, cab_hw, z_cab_back, z_door_front, y_foot_top, y_chassis_top, sx, sz, sy)

	# 2. Thân vỏ tủ thép trắng có khoang rỗng trưng bày, khe gió máy nén 2 bên hông & chi tiết mặt lưng (-Z)
	_build_cabinet_body_and_rear(
		bs, cab_hw, z_cab_back, z_cab_seam, y_chassis_top, y_cab_top,
		cav_x0, cav_x1, cav_y0, cav_y1, cav_z0, cav_z1, sx, sz, sy
	)

	# 3. Năm tầng kệ kim loại, vách chia làn, vòng lò xo xoắn đẩy hàng & hàng chục chai/lon nước giải khát
	_build_interior_shelves_and_drinks(
		bs, cav_x0, cav_x1, cav_y0, cav_y1, cav_z0, cav_z1,
		win_y0, win_y1, sx, sz, sy
	)

	# 4. Cửa trước bên trái (ron viền rỗng không chắn kính, dải 32 mắt LED dọc, tem cảnh báo, hộc cửa lật PUSH viền xanh)
	_build_left_showcase_door(
		bs, bg, -cab_hw + 0.002 * sx, x_split - 0.003 * sx,
		y_chassis_top + 0.002 * sy, y_cab_top - 0.002 * sy,
		z_cab_seam, z_door_back, z_door_front,
		win_x0, win_x1, win_y0, win_y1, sx, sz, sy
	)

	# 5. Cửa điều khiển bên phải (logo đỉnh, màn hình kính đen chống lóa, hốc tay khóa T-handle, đầu nhận tiền/QR, 2 tem hướng dẫn)
	_build_right_control_door(
		bs, x_split + 0.003 * sx, cab_hw - 0.002 * sx,
		y_chassis_top + 0.002 * sy, y_cab_top - 0.002 * sy,
		z_cab_seam, z_door_back, z_door_front,
		win_y0, win_y1, sx, sz, sy
	)

	# 6. Khung giàn thép hộp & mái che mưa 2 dốc nhựa polycarbonate xanh dương mịn có nẹp gân trên đỉnh
	if show_rain_canopy:
		_build_blue_gable_canopy(
			bs, total_width * 0.5, cab_hw,
			-0.400 * sz, -0.050 * sz, 0.420 * sz,
			y_cab_top, total_height, sx, sz, sy
		)

	root.add_child(bs.commit("MayBanNuocSolid", true))
	root.add_child(bg.commit("MayBanNuocGlass", false))


# =============================================================================
# 1. CHÂN TĂNG ĐƯA TIẾP ĐẤT (min_y = 0.000) & KHUNG GẦM THÉP KÍN ĐÁY
# =============================================================================

func _build_feet_and_chassis(
	bs: Builder, cab_hw: float, z_cab_back: float, z_door_front: float,
	y_foot_top: float, y_chassis_top: float, sx: float, sz: float, sy: float
) -> void:
	var foot_x: float = cab_hw - 0.068 * sx
	var foot_z_back: float = z_cab_back + 0.072 * sz
	var foot_z_front: float = z_door_front - 0.072 * sz

	for side_x: float in [-1.0, 1.0]:
		for fz: float in [foot_z_back, foot_z_front]:
			var fx: float = side_x * foot_x
			_closed_cylinder_y(bs, "rubber_black", Vector3(fx, 0.0, fz), 0.034 * minf(sx, sz), 0.030 * minf(sx, sz), 0.016 * sy, 8, AO_DARK, AO_MID)
			_closed_cylinder_y(bs, "canopy_steel", Vector3(fx, 0.016 * sy, fz), 0.019 * minf(sx, sz), 0.019 * minf(sx, sz), 0.010 * sy, 6, AO_LO, AO_CAB_HI)
			_closed_cylinder_y(bs, "chrome_bright", Vector3(fx, 0.026 * sy, fz), 0.012 * minf(sx, sz), 0.012 * minf(sx, sz), y_foot_top - 0.026 * sy, 8, AO_LO, AO_HI)
			_box_mm(
				bs, "chassis_dark",
				Vector3(fx - 0.048 * sx, y_foot_top - 0.008 * sy, fz - 0.048 * sz),
				Vector3(fx + 0.048 * sx, y_foot_top + 0.002 * sy, fz + 0.048 * sz),
				AO_DARK, AO_MID, true
			)

	_box_mm(
		bs, "chassis_dark",
		Vector3(-cab_hw + 0.014 * sx, y_foot_top, z_cab_back + 0.014 * sz),
		Vector3(cab_hw - 0.014 * sx, y_chassis_top, z_door_front - 0.022 * sz),
		AO_DARK, AO_LO, true
	)
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * (cab_hw - 0.14 * sx)
		_box_mm(
			bs, "chassis_dark",
			Vector3(rx - 0.024 * sx, y_foot_top - 0.010 * sy, z_cab_back + 0.030 * sz),
			Vector3(rx + 0.024 * sx, y_foot_top, z_door_front - 0.040 * sz),
			AO_DARK, AO_LO, true
		)


# =============================================================================
# 2. THÂN TỦ THÉP TRẮNG SẠCH, KHE CHỚP HÔNG & MẶT LƯNG KỸ THUẬT RÕ NÉT (-Z)
# =============================================================================

func _build_cabinet_body_and_rear(
	bs: Builder, cab_hw: float, z_cab_back: float, z_cab_seam: float,
	y_bot: float, y_top: float,
	cav_x0: float, cav_x1: float, cav_y0: float, cav_y1: float, cav_z0: float, cav_z1: float,
	sx: float, sz: float, sy: float
) -> void:
	# 2.1. Thành bên trái (-X) có ô lưới tản nhiệt máy nén ở góc dưới sau đúng ảnh s004 & IMG_5398
	var vent_z0: float = z_cab_back + 0.048 * sz
	var vent_z1: float = z_cab_back + 0.335 * sz
	var vent_y0: float = y_bot + 0.048 * sy
	var vent_y1: float = y_bot + 0.228 * sy

	_box_mm(bs, "cabinet_white", Vector3(-cab_hw, y_bot, z_cab_back), Vector3(cav_x0, vent_y0, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw, vent_y1, z_cab_back), Vector3(cav_x0, y_top, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw, vent_y0, z_cab_back), Vector3(cav_x0, vent_y1, vent_z0), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw, vent_y0, vent_z1), Vector3(cav_x0, vent_y1, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "chassis_dark", Vector3(-cab_hw + 0.006 * sx, vent_y0, vent_z0), Vector3(cav_x0, vent_y1, vent_z1), AO_DARK, AO_LO, true)
	_emit_side_perforated_grille(bs, "cabinet_white", -cab_hw, -cab_hw + 0.0055 * sx, vent_y0, vent_y1, vent_z0, vent_z1, 13, 7)

	# 2.2. Thành bên phải (+X) & khoang kỹ thuật cột phải
	var r_wall_in: float = cab_hw - 0.034 * sx
	_box_mm(bs, "cabinet_white", Vector3(cav_x1, y_bot, z_cab_back), Vector3(r_wall_in, y_top, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(r_wall_in, y_bot, z_cab_back), Vector3(cab_hw, vent_y0, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(r_wall_in, vent_y1, z_cab_back), Vector3(cab_hw, y_top, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(r_wall_in, vent_y0, z_cab_back), Vector3(cab_hw, vent_y1, vent_z0), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(r_wall_in, vent_y0, vent_z1), Vector3(cab_hw, vent_y1, z_cab_seam), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "chassis_dark", Vector3(r_wall_in, vent_y0, vent_z0), Vector3(cab_hw - 0.006 * sx, vent_y1, vent_z1), AO_DARK, AO_LO, true)
	_emit_side_perforated_grille(bs, "cabinet_white", cab_hw - 0.0055 * sx, cab_hw, vent_y0, vent_y1, vent_z0, vent_z1, 13, 7)

	# 2.3. Khối bệ dưới khoang trưng bày, nóc tủ trắng nguyên bản (bỏ vệt xanh bịa trên nóc tủ đúng s004!) & thành lưng cách nhiệt
	var z_rear_inner_panel: float = z_cab_back + 0.010 * sz
	_box_mm(bs, "cabinet_white", Vector3(cav_x0, y_bot, z_rear_inner_panel), Vector3(cav_x1, cav_y0, z_cab_seam), AO_LO, AO_MID, true)
	_box_mm(bs, "cabinet_white", Vector3(cav_x0, cav_y1, z_rear_inner_panel), Vector3(cav_x1, y_top, z_cab_seam), AO_MID, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(cav_x0, cav_y0, z_rear_inner_panel), Vector3(cav_x1, cav_y1, cav_z0), AO_LO, AO_CAB_HI, true)

	# Gờ mí tôn gập trắng mảnh trên đỉnh tủ tạo đường bo cơ khí sạch sẽ
	_box_mm(
		bs, "cabinet_white",
		Vector3(-cab_hw + 0.003 * sx, y_top - 0.016 * sy, z_cab_back + 0.003 * sz),
		Vector3(cab_hw - 0.003 * sx, y_top, z_cab_seam),
		AO_MID, AO_CAB_HI, true
	)

	# 2.4. Lớp lót thép xám đậm lòng khoang trưng bày + máng đèn LED chiếu sáng trần khoang
	var lt: float = 0.006 * minf(sx, sz)
	_box_mm(bs, "interior_dark", Vector3(cav_x0, cav_y0, cav_z0), Vector3(cav_x1, cav_y1, cav_z0 + lt), AO_LO, AO_HI, true)
	_box_mm(bs, "interior_dark", Vector3(cav_x0, cav_y0, cav_z0 + lt), Vector3(cav_x0 + lt, cav_y1, cav_z1), AO_LO, AO_HI, true)
	_box_mm(bs, "interior_dark", Vector3(cav_x1 - lt, cav_y0, cav_z0 + lt), Vector3(cav_x1, cav_y1, cav_z1), AO_LO, AO_HI, true)
	_box_mm(bs, "interior_dark", Vector3(cav_x0 + lt, cav_y0, cav_z0 + lt), Vector3(cav_x1 - lt, cav_y0 + lt, cav_z1), AO_DARK, AO_MID, true)
	_box_mm(bs, "interior_dark", Vector3(cav_x0 + lt, cav_y1 - lt, cav_z0 + lt), Vector3(cav_x1 - lt, cav_y1, cav_z1), AO_MID, AO_HI, true)
	# Đèn LED trần khoang giúp chiếu sáng dịu bên trong
	_box_mm(
		bs, "led_strip_cool",
		Vector3(cav_x0 + 0.035 * sx, cav_y1 - 0.014 * sy, cav_z1 - 0.058 * sz),
		Vector3(cav_x1 - 0.035 * sx, cav_y1 - 0.006 * sy, cav_z1 - 0.036 * sz),
		AO_HI, AO_HI, true
	)

	# 2.5. Mặt sau kỹ thuật (-Z) âm sâu 10mm với tấm tôn mạ kẽm xám tách biệt hoàn toàn khỏi viền tủ trắng (0 cháy trắng ở view_back!)
	var zb: float = z_cab_back
	var fl_w: float = 0.042 * sx
	# Khung viền tôn trắng gập bao 4 cạnh mặt lưng
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw, y_bot, zb), Vector3(-cab_hw + fl_w, y_top, z_rear_inner_panel), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(cab_hw - fl_w, y_bot, zb), Vector3(cab_hw, y_top, z_rear_inner_panel), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw + fl_w, y_top - 0.044 * sy, zb), Vector3(cab_hw - fl_w, y_top, z_rear_inner_panel), AO_MID, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(-cab_hw + fl_w, y_bot, zb), Vector3(cab_hw - fl_w, y_bot + 0.036 * sy, z_rear_inner_panel), AO_DARK, AO_LO, true)

	# Tấm lưng tôn xám kỹ thuật âm ở z = zb + 0.008 .. z_rear_inner_panel
	var zp_back: float = zb + 0.008 * sz
	_box_mm(
		bs, "rear_panel_grey",
		Vector3(-cab_hw + fl_w, y_bot + 0.036 * sy, zp_back),
		Vector3(cab_hw - fl_w, y_top - 0.044 * sy, z_rear_inner_panel + 0.002 * sz),
		AO_LO, AO_CAB_HI, true
	)

	# Thanh nẹp ngang chia khoang dàn lạnh trên & khoang lốc máy nén dưới
	var y_rear_div: float = y_bot + 0.460 * sy
	_box_mm(bs, "cabinet_seam", Vector3(-cab_hw + fl_w, y_rear_div - 0.016 * sy, zb + 0.001 * sz), Vector3(cab_hw - fl_w, y_rear_div + 0.016 * sy, zp_back + 0.001 * sz), AO_LO, AO_CAB_HI, true)

	# Hai gân hộp dập nổi tăng cứng dọc lưng trên (rõ khối ở góc view_back)
	for rx_u: float in [-0.21 * sx, 0.21 * sx]:
		_box_mm(
			bs, "cabinet_seam",
			Vector3(rx_u - 0.020 * sx, y_rear_div + 0.055 * sy, zb + 0.002 * sz),
			Vector3(rx_u + 0.020 * sx, y_top - 0.280 * sy, zp_back + 0.001 * sz),
			AO_LO, AO_MID, true
		)

	# Hốc tối + 6 lá sách thoát gió nóng phía trên lưng (nổi rõ từng nan chớp!)
	_box_mm(bs, "chassis_dark", Vector3(-0.34 * sx, y_top - 0.235 * sy, zp_back - 0.003 * sz), Vector3(0.34 * sx, y_top - 0.085 * sy, zp_back + 0.001 * sz), AO_DARK, AO_LO, true)
	_emit_rear_louvers(bs, "canopy_steel", -0.34 * sx, 0.34 * sx, y_top - 0.232 * sy, y_top - 0.088 * sy, zp_back - 0.002 * sz, 6, sz)

	# Hốc tối dàn ngưng + 9 lá sách thông gió khoang máy nén phía dưới lưng
	_box_mm(bs, "chassis_dark", Vector3(-0.39 * sx, y_bot + 0.068 * sy, zp_back - 0.003 * sz), Vector3(0.20 * sx, y_rear_div - 0.050 * sy, zp_back + 0.001 * sz), AO_DARK, AO_LO, true)
	_emit_rear_louvers(bs, "canopy_steel", -0.39 * sx, 0.20 * sx, y_bot + 0.072 * sy, y_rear_div - 0.054 * sy, zp_back - 0.002 * sz, 9, sz)

	# Hai cục đệm cao su chống va tường sau lưng + 8 vít lục giác bắt nắp kỹ thuật
	for side_b: float in [-1.0, 1.0]:
		_box_mm(
			bs, "rubber_black",
			Vector3(side_b * (cab_hw - 0.085 * sx) - 0.022 * sx, y_top - 0.34 * sy, zb - 0.012 * sz),
			Vector3(side_b * (cab_hw - 0.085 * sx) + 0.022 * sx, y_top - 0.30 * sy, zb + 0.002 * sz),
			AO_DARK, AO_MID, true
		)
	for by_bolt: float in [y_bot + 0.06 * sy, y_rear_div - 0.035 * sy, y_rear_div + 0.045 * sy, y_top - 0.075 * sy]:
		for bx_bolt: float in [-cab_hw + fl_w + 0.022 * sx, cab_hw - fl_w - 0.022 * sx]:
			_box_mm(bs, "chassis_dark", Vector3(bx_bolt - 0.006 * sx, by_bolt - 0.006 * sy, zp_back - 0.004 * sz), Vector3(bx_bolt + 0.006 * sx, by_bolt + 0.006 * sy, zp_back + 0.001 * sz), AO_DARK, AO_MID, true)

	# Tem nhãn thông số kỹ thuật nhôm bạc & hộp đấu dây nguồn sau lưng
	_emit_back_plate_quad(
		bs, "plate_spec_rear",
		0.25 * sx, 0.43 * sx,
		y_rear_div + 0.08 * sy, y_rear_div + 0.21 * sy,
		zp_back, 0.003 * sz
	)
	_box_mm(bs, "rubber_black", Vector3(0.26 * sx, y_bot + 0.11 * sy, zb - 0.016 * sz), Vector3(0.41 * sx, y_bot + 0.26 * sy, zp_back + 0.001 * sz), AO_DARK, AO_MID, true)
	_closed_cylinder_y(bs, "rubber_black", Vector3(0.335 * sx, y_bot + 0.038 * sy, zb - 0.006 * sz), 0.011 * minf(sx, sz), 0.013 * minf(sx, sz), 0.075 * sy, 8, AO_DARK, AO_MID)


func _emit_side_perforated_grille(
	bs: Builder, mat_key: String, x0: float, x1: float,
	y0: float, y1: float, z0: float, z1: float, cols: int, rows: int
) -> void:
	var dz: float = (z1 - z0) / float(cols)
	var dy: float = (y1 - y0) / float(rows)
	var bar_z: float = dz * 0.34
	var bar_y: float = dy * 0.34
	for c: int in range(cols + 1):
		var cz: float = z0 + float(c) * dz
		var bz0: float = maxf(z0, cz - bar_z * 0.5)
		var bz1: float = minf(z1, cz + bar_z * 0.5)
		_box_mm(bs, mat_key, Vector3(x0, y0, bz0), Vector3(x1, y1, bz1), AO_LO, AO_CAB_HI, true)
	for r: int in range(rows + 1):
		var ry: float = y0 + float(r) * dy
		var by0: float = maxf(y0, ry - bar_y * 0.5)
		var by1: float = minf(y1, ry + bar_y * 0.5)
		_box_mm(bs, mat_key, Vector3(x0 + 0.0005, by0, z0), Vector3(x1 - 0.0005, by1, z1), AO_LO, AO_CAB_HI, true)


func _emit_rear_louvers(
	bs: Builder, mat_key: String, x0: float, x1: float,
	y0: float, y1: float, z_face: float, count: int, sz: float
) -> void:
	if count <= 0:
		return
	var step_y: float = (y1 - y0) / float(count)
	var slat_h: float = step_y * 0.62
	var slat_d: float = 0.011 * sz
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(-26.0))
	for i: int in range(count):
		var cy: float = y0 + (float(i) + 0.5) * step_y
		var xf := Transform3D(tilt, Vector3((x0 + x1) * 0.5, cy, z_face - slat_d * 0.45))
		bs.box(mat_key, xf, Vector3(x1 - x0, slat_h, slat_d), AO_DARK, AO_CAB_HI, true)


# =============================================================================
# 3. NĂM TẦNG KỆ LÒ XO XOẮN & CHAI/LON NƯỚC GIẢI KHÁT TRƯNG BÀY BÊN TRONG
# =============================================================================

func _build_interior_shelves_and_drinks(
	bs: Builder, cav_x0: float, cav_x1: float, cav_y0: float, cav_y1: float,
	cav_z0: float, cav_z1: float, win_y0: float, win_y1: float,
	sx: float, sz: float, sy: float
) -> void:
	var tray_x0: float = cav_x0 + 0.012 * sx
	var tray_x1: float = cav_x1 - 0.024 * sx
	var tray_z0: float = cav_z0 + 0.016 * sz
	var tray_z1: float = cav_z1 - 0.022 * sz
	var lanes: int = 6
	var lane_w: float = (tray_x1 - tray_x0) / float(lanes)

	var y_first: float = win_y0 + 0.036 * sy
	var y_span: float = (win_y1 - win_y0) - 0.235 * sy
	var tier_step: float = y_span / float(maxi(1, shelf_tiers - 1))

	var palette_rows: Array = [
		["drink_cyan", "drink_green", "drink_red", "drink_yellow", "drink_blue", "drink_white"],
		["drink_yellow", "drink_blue", "drink_orange", "drink_green", "drink_red", "drink_cyan"],
		["drink_red", "drink_blue", "drink_green", "drink_orange", "drink_yellow", "drink_red"],
		["drink_green", "drink_coffee", "drink_yellow", "drink_cyan", "drink_orange", "drink_white"],
		["drink_blue", "drink_red", "drink_white", "drink_green", "drink_orange", "drink_cyan"],
		["drink_red", "drink_yellow", "drink_blue", "drink_green", "drink_white", "drink_orange"],
	]

	for t_idx: int in range(shelf_tiers):
		var sy_tray: float = y_first + float(t_idx) * tier_step
		if sy_tray + 0.14 * sy > cav_y1:
			break

		# Mâm kệ thép mạ kẽm sáng (bottom = true) + thanh ray đen gắn nhãn mã giá ở mũi kệ
		_box_mm(
			bs, "shelf_steel",
			Vector3(tray_x0, sy_tray - 0.012 * sy, tray_z0),
			Vector3(tray_x1, sy_tray, tray_z1),
			AO_MID, AO_HI, true
		)
		_box_mm(
			bs, "rubber_black",
			Vector3(tray_x0, sy_tray - 0.019 * sy, tray_z1),
			Vector3(tray_x1, sy_tray + 0.003 * sy, tray_z1 + 0.008 * sz),
			AO_DARK, AO_MID, true
		)

		# Vách nhựa trắng chia 6 làn hàng rõ nét như ảnh s004
		for l_idx: int in range(lanes + 1):
			var div_x: float = tray_x0 + float(l_idx) * lane_w
			var dx0: float = clampf(div_x - 0.0024 * sx, tray_x0, tray_x1 - 0.0048 * sx)
			_box_mm(
				bs, "divider_white",
				Vector3(dx0, sy_tray, tray_z0 + 0.008 * sz),
				Vector3(dx0 + 0.0048 * sx, sy_tray + 0.052 * sy, tray_z1 + 0.002 * sz),
				AO_MID, AO_HI, true
			)

		var row_mats: Array = palette_rows[t_idx % palette_rows.size()]
		var is_bottle_row: bool = (t_idx <= 1 or t_idx == shelf_tiers - 1)

		for l_idx: int in range(lanes):
			var cx: float = tray_x0 + (float(l_idx) + 0.5) * lane_w

			# Tem nhãn mã chọn hàng màu trắng trước mũi từng làn
			_box_mm(
				bs, "divider_white",
				Vector3(cx - lane_w * 0.27, sy_tray - 0.015 * sy, tray_z1 + 0.008 * sz),
				Vector3(cx + lane_w * 0.27, sy_tray - 0.002 * sy, tray_z1 + 0.0105 * sz),
				AO_HI, AO_HI, true
			)

			# Vòng lò xo inox đẩy hàng đầu kệ (vòng cung crôm sáng đặc trưng ở mũi mỗi ô hàng trong s004)
			var coil_r: float = minf(lane_w * 0.35, 0.029 * sx)
			_emit_coil_arch(bs, "chrome_bright", Vector3(cx, sy_tray + 0.003 * sy, tray_z1 - 0.008 * sz), coil_r, 0.0042 * minf(sx, sy))
			_emit_coil_arch(bs, "chrome_bright", Vector3(cx, sy_tray + 0.003 * sy, tray_z1 - 0.068 * sz), coil_r, 0.0038 * minf(sx, sy))

			if not show_stocked_drinks:
				continue

			var mat_drink: String = String(row_mats[l_idx % row_mats.size()])
			for depth_i: int in range(3):
				var dz_pos: float = tray_z1 - (0.044 + float(depth_i) * 0.098) * sz
				if dz_pos - 0.035 * sz < tray_z0:
					continue
				if is_bottle_row:
					_emit_pet_bottle(bs, mat_drink, Vector3(cx, sy_tray, dz_pos), minf(lane_w * 0.33, 0.030 * sx), minf(tier_step * 0.78, 0.162 * sy))
				else:
					_emit_soda_can(bs, mat_drink, Vector3(cx, sy_tray, dz_pos), minf(lane_w * 0.32, 0.029 * sx), minf(tier_step * 0.60, 0.120 * sy))


func _emit_coil_arch(bs: Builder, mat_key: String, base_center: Vector3, radius: float, wire_t: float) -> void:
	var segs: int = 6
	for i: int in range(segs):
		var a0: float = PI * float(i) / float(segs)
		var a1: float = PI * float(i + 1) / float(segs)
		var p0 := base_center + Vector3(cos(a0) * radius, sin(a0) * radius, 0.0)
		var p1 := base_center + Vector3(cos(a1) * radius, sin(a1) * radius, 0.005)
		_strut_3d(bs, mat_key, p0, p1, wire_t, wire_t, AO_HI, AO_HI)


func _emit_soda_can(bs: Builder, body_mat: String, base: Vector3, r: float, h: float) -> void:
	var rim_h: float = h * 0.07
	var body_h: float = h * 0.86
	_closed_cylinder_y(bs, "chrome_bright", base, r * 0.88, r, rim_h, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, body_mat, base + Vector3(0.0, rim_h, 0.0), r, r, body_h * 0.42, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, "drink_white", base + Vector3(0.0, rim_h + body_h * 0.42, 0.0), r * 1.006, r * 1.006, body_h * 0.18, 8, AO_HI, AO_HI)
	_closed_cylinder_y(bs, body_mat, base + Vector3(0.0, rim_h + body_h * 0.60, 0.0), r, r, body_h * 0.40, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, "chrome_bright", base + Vector3(0.0, rim_h + body_h, 0.0), r, r * 0.86, rim_h, 8, AO_HI, AO_HI)


func _emit_pet_bottle(bs: Builder, label_mat: String, base: Vector3, r: float, h: float) -> void:
	var lower_h: float = h * 0.24
	var label_h: float = h * 0.36
	var shoulder_h: float = h * 0.24
	var neck_h: float = h * 0.06
	var cap_h: float = h * 0.10
	var body_mat: String = "drink_white" if label_mat == "drink_blue" or label_mat == "drink_cyan" else label_mat
	_closed_cylinder_y(bs, body_mat, base, r * 0.92, r, lower_h, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, label_mat, base + Vector3(0.0, lower_h, 0.0), r * 1.012, r * 1.012, label_h, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, body_mat, base + Vector3(0.0, lower_h + label_h, 0.0), r, r * 0.40, shoulder_h, 8, AO_MID, AO_HI)
	_closed_cylinder_y(bs, "drink_white", base + Vector3(0.0, lower_h + label_h + shoulder_h, 0.0), r * 0.38, r * 0.38, neck_h, 8, AO_HI, AO_HI)
	_closed_cylinder_y(bs, label_mat, base + Vector3(0.0, h - cap_h, 0.0), r * 0.43, r * 0.41, cap_h, 8, AO_HI, AO_HI)


# =============================================================================
# 4. CÁNH CỬA KÍNH TRƯNG BÀY BÊN TRÁI (RON VIỀN RỖNG, DẢI 32 MẮT LED, PUSH)
# =============================================================================

func _build_left_showcase_door(
	bs: Builder, bg: Builder, x0: float, x1: float, y0: float, y1: float,
	z_seam: float, z_back: float, z_front: float,
	win_x0: float, win_x1: float, win_y0: float, win_y1: float,
	sx: float, sz: float, sy: float
) -> void:
	# QUAN TRỌNG (Sửa lỗi V0): Ron cao su giữa thân tủ và cánh cửa CHỈ chạy dọc 4 mép viền ngoài (KHÔNG che bít ô kính!)
	var g_rim: float = 0.018 * minf(sx, sy)
	_box_mm(bs, "rubber_black", Vector3(x0 + 0.003 * sx, y0 + 0.003 * sy, z_seam), Vector3(x0 + g_rim, y1 - 0.003 * sy, z_back), AO_DARK, AO_LO, true)
	_box_mm(bs, "rubber_black", Vector3(x1 - g_rim, y0 + 0.003 * sy, z_seam), Vector3(x1 - 0.002 * sx, y1 - 0.003 * sy, z_back), AO_DARK, AO_LO, true)
	_box_mm(bs, "rubber_black", Vector3(x0 + g_rim, y0 + 0.003 * sy, z_seam), Vector3(x1 - g_rim, y0 + g_rim, z_back), AO_DARK, AO_LO, true)
	_box_mm(bs, "rubber_black", Vector3(x0 + g_rim, y1 - g_rim, z_seam), Vector3(x1 - g_rim, y1 - 0.003 * sy, z_back), AO_DARK, AO_LO, true)

	var win_cx: float = (win_x0 + win_x1) * 0.5
	var push_w: float = 0.355 * sx
	var push_h: float = 0.185 * sy
	var push_x0: float = win_cx - push_w * 0.5
	var push_x1: float = win_cx + push_w * 0.5
	var push_y0: float = y0 + 0.110 * sy
	var push_y1: float = push_y0 + push_h

	# Bốn mảng cánh cửa trắng bao quanh ô kính trên và ô hộc lấy hàng dưới
	_box_mm(bs, "cabinet_white", Vector3(x0, win_y0, z_back), Vector3(win_x0, y1, z_front), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(win_x1, win_y0, z_back), Vector3(x1, y1, z_front), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(win_x0, win_y1, z_back), Vector3(win_x1, y1, z_front), AO_MID, AO_CAB_HI, true)

	_box_mm(bs, "cabinet_white", Vector3(x0, y0, z_back), Vector3(push_x0, win_y0, z_front), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(push_x1, y0, z_back), Vector3(x1, win_y0, z_front), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "cabinet_white", Vector3(push_x0, y0, z_back), Vector3(push_x1, push_y0, z_front), AO_LO, AO_MID, true)
	_box_mm(bs, "cabinet_white", Vector3(push_x0, push_y1, z_back), Vector3(push_x1, win_y0, z_front), AO_LO, AO_CAB_HI, true)

	# Gioăng nhôm/cao su đen viền quanh lòng ô kính trưng bày
	var gk: float = 0.010 * minf(sx, sy)
	_box_mm(bs, "rubber_black", Vector3(win_x0, win_y0, z_seam), Vector3(win_x0 + gk, win_y1, z_front - 0.005 * sz), AO_DARK, AO_MID, true)
	_box_mm(bs, "rubber_black", Vector3(win_x1 - gk, win_y0, z_seam), Vector3(win_x1, win_y1, z_front - 0.005 * sz), AO_DARK, AO_MID, true)
	_box_mm(bs, "rubber_black", Vector3(win_x0 + gk, win_y0, z_seam), Vector3(win_x1 - gk, win_y0 + gk, z_front - 0.005 * sz), AO_DARK, AO_MID, true)
	_box_mm(bs, "rubber_black", Vector3(win_x0 + gk, win_y1 - gk, z_seam), Vector3(win_x1 - gk, win_y1, z_front - 0.005 * sz), AO_DARK, AO_MID, true)

	# Thanh nẹp LED 32 mắt sáng trắng-xanh chạy dọc sát mép phải trong ô kính (đúng hệt chi tiết sáng rực trong s004 & IMG_5404!)
	var led_bar_x0: float = win_x1 - gk - 0.013 * sx
	var led_bar_x1: float = win_x1 - gk
	var led_bar_z0: float = z_seam + 0.002 * sz
	var led_bar_z1: float = z_front - 0.022 * sz
	_box_mm(bs, "led_track_blue", Vector3(led_bar_x0, win_y0 + gk, led_bar_z0), Vector3(led_bar_x1, win_y1 - gk, led_bar_z1), AO_MID, AO_HI, true)
	var dot_count: int = 32
	var led_span_y: float = (win_y1 - win_y0) - gk * 2.0 - 0.020 * sy
	var dot_step: float = led_span_y / float(dot_count)
	for d_i: int in range(dot_count):
		var dy0: float = win_y0 + gk + 0.010 * sy + float(d_i) * dot_step
		_box_mm(
			bs, "led_strip_cool",
			Vector3(led_bar_x0 + 0.002 * sx, dy0, led_bar_z1),
			Vector3(led_bar_x1 - 0.001 * sx, dy0 + dot_step * 0.62, led_bar_z1 + 0.003 * sz),
			AO_HI, AO_HI, true
		)

	# Tấm kính trưng bày trong trẻo + 2 dải ánh gương phản chiếu chéo nhẹ
	var glass_w: float = (win_x1 - win_x0) - gk * 2.0
	var glass_h: float = (win_y1 - win_y0) - gk * 2.0
	var glass_z: float = z_front - 0.012 * sz
	bg.box(
		"showcase_glass",
		Transform3D(Basis.IDENTITY, Vector3(win_cx, (win_y0 + win_y1) * 0.5, glass_z)),
		Vector3(glass_w, glass_h, 0.004 * sz),
		Color.WHITE, Color.WHITE, true
	)
	var glint_xf := Transform3D(Basis(Vector3.BACK, deg_to_rad(-24.0)), Vector3(win_cx - 0.09 * sx, (win_y0 + win_y1) * 0.5 + 0.14 * sy, glass_z + 0.0025 * sz))
	bg.box("showcase_glass_glint", glint_xf, Vector3(0.055 * sx, glass_h * 0.55, 0.0015 * sz), Color.WHITE, Color.WHITE, false)

	# Tem cảnh báo màu đỏ đô viền trắng ngay dưới ô kính
	var warn_w: float = 0.395 * sx
	var warn_h: float = 0.086 * sy
	var warn_y0: float = win_y0 - 0.118 * sy
	_emit_front_plate_quad(
		bs, "plate_warn", "sticker_maroon",
		win_cx - warn_w * 0.5, win_cx + warn_w * 0.5,
		warn_y0, warn_y0 + warn_h,
		z_front, 0.0024 * sz
	)

	# Hộc máng lấy lon nước âm sâu bên dưới + khung viền xanh rêu/ngọc + nắp lật "PUSH" lộ khe hở bóng đổ thật
	var chute_z0: float = z_seam - 0.14 * sz
	_box_mm(bs, "chassis_dark", Vector3(push_x0 - 0.01 * sx, push_y0 - 0.01 * sy, chute_z0), Vector3(push_x1 + 0.01 * sx, push_y0, z_back + 0.004 * sz), AO_DARK, AO_LO, true)
	_box_mm(bs, "chassis_dark", Vector3(push_x0 - 0.01 * sx, push_y1, chute_z0), Vector3(push_x1 + 0.01 * sx, push_y1 + 0.01 * sy, z_back + 0.004 * sz), AO_DARK, AO_LO, true)
	_box_mm(bs, "chassis_dark", Vector3(push_x0 - 0.01 * sx, push_y0, chute_z0), Vector3(push_x0, push_y1, z_back + 0.004 * sz), AO_DARK, AO_LO, true)
	_box_mm(bs, "chassis_dark", Vector3(push_x1, push_y0, chute_z0), Vector3(push_x1 + 0.01 * sx, push_y1, z_back + 0.004 * sz), AO_DARK, AO_LO, true)
	_box_mm(bs, "chassis_dark", Vector3(push_x0, push_y0, chute_z0), Vector3(push_x1, push_y1, chute_z0 + 0.012 * sz), AO_DARK, AO_LO, true)

	var bz_t: float = 0.022 * minf(sx, sy)
	var z_bz_out: float = z_front + 0.016 * sz
	_box_mm(bs, "push_bezel_green", Vector3(push_x0 - bz_t, push_y0 - bz_t, z_front - 0.002 * sz), Vector3(push_x0, push_y1 + bz_t, z_bz_out), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "push_bezel_green", Vector3(push_x1, push_y0 - bz_t, z_front - 0.002 * sz), Vector3(push_x1 + bz_t, push_y1 + bz_t, z_bz_out), AO_LO, AO_CAB_HI, true)
	_box_mm(bs, "push_bezel_green", Vector3(push_x0, push_y0 - bz_t, z_front - 0.002 * sz), Vector3(push_x1, push_y0, z_bz_out), AO_LO, AO_MID, true)
	_box_mm(bs, "push_bezel_green", Vector3(push_x0, push_y1, z_front - 0.002 * sz), Vector3(push_x1, push_y1 + bz_t, z_bz_out), AO_MID, AO_CAB_HI, true)

	var flap_w: float = (push_x1 - push_x0) - 0.022 * sx
	var flap_h: float = (push_y1 - push_y0) - 0.020 * sy
	var flap_hinge_y: float = push_y1 - 0.005 * sy
	var flap_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(13.0)), Vector3(win_cx, flap_hinge_y, z_front - 0.006 * sz))
	var flap_c := flap_xf * Vector3(0.0, -flap_h * 0.5, 0.0)
	bs.box("divider_white", Transform3D(flap_xf.basis, flap_c), Vector3(flap_w, flap_h, 0.008 * sz), AO_MID, AO_CAB_HI, true)

	var n_flap: Vector3 = (flap_xf.basis * Vector3.BACK).normalized()
	var u_flap: Vector3 = (flap_xf.basis * Vector3.UP).normalized()
	var r_flap: Vector3 = (flap_xf.basis * Vector3.RIGHT).normalized()
	var fc_front: Vector3 = flap_c + n_flap * (0.004 * sz + 0.0012 * sz)
	var hw_f: float = flap_w * 0.48
	var hh_f: float = flap_h * 0.46
	var p_tl: Vector3 = fc_front - r_flap * hw_f + u_flap * hh_f
	var p_tr: Vector3 = fc_front + r_flap * hw_f + u_flap * hh_f
	var p_br: Vector3 = fc_front + r_flap * hw_f - u_flap * hh_f
	var p_bl: Vector3 = fc_front - r_flap * hw_f - u_flap * hh_f
	bs.tri("plate_push", [p_tl, p_tr, p_br], [n_flap, n_flap, n_flap], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	bs.tri("plate_push", [p_tl, p_br, p_bl], [n_flap, n_flap, n_flap], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])


# =============================================================================
# 5. CÁNH CỬA ĐIỀU KHIỂN & THANH TOÁN BÊN PHẢI (MÀN HÌNH ĐEN CHỐNG LÓA, T-LOCK)
# =============================================================================

func _build_right_control_door(
	bs: Builder, x0: float, x1: float, y0: float, y1: float,
	z_seam: float, z_back: float, z_front: float,
	win_y0: float, win_y1: float, sx: float, sz: float, sy: float
) -> void:
	var cx: float = (x0 + x1) * 0.5
	var w_col: float = x1 - x0

	_box_mm(bs, "rubber_black", Vector3(x0 + 0.002 * sx, y0 + 0.004 * sy, z_seam), Vector3(x1 - 0.004 * sx, y1 - 0.004 * sy, z_back), AO_DARK, AO_LO, true)
	_box_mm(bs, "cabinet_white", Vector3(x0, y0, z_back), Vector3(x1, y1, z_front), AO_LO, AO_CAB_HI, true)

	# 5.1. Logo tem kim loại nhỏ trên đỉnh cột phải
	_emit_front_plate_quad(
		bs, "plate_badge", "canopy_steel",
		cx - 0.032 * sx, cx + 0.032 * sx,
		y1 - 0.088 * sy, y1 - 0.048 * sy,
		z_front, 0.0022 * sz
	)

	# 5.2. Màn hình kính đen lớn (Touchscreen / Bảng chọn mã & QR) chống lóa trắng ở góc thấp
	var scr_w: float = w_col * 0.76
	var scr_y1: float = win_y1 - 0.025 * sy
	var scr_y0: float = win_y0 + 0.405 * sy
	var scr_x0: float = cx - scr_w * 0.5
	var scr_x1: float = cx + scr_w * 0.5
	_box_mm(
		bs, "rubber_black",
		Vector3(scr_x0 - 0.008 * sx, scr_y0 - 0.008 * sy, z_front - 0.001 * sz),
		Vector3(scr_x1 + 0.008 * sx, scr_y1 + 0.008 * sy, z_front + 0.005 * sz),
		AO_DARK, AO_MID, true
	)
	_emit_front_plate_quad(
		bs, "plate_screen", "rubber_black",
		scr_x0, scr_x1, scr_y0, scr_y1,
		z_front + 0.004 * sz, 0.0025 * sz
	)

	# 5.3. Ổ tay khóa chữ T mạ crôm nằm trong hốc đen âm nổi bật sát mép trái cột điều khiển (đúng s004!)
	var lk_x0: float = x0 + 0.010 * sx
	var lk_x1: float = x0 + 0.038 * sx
	var lk_y0: float = scr_y0 - 0.084 * sy
	var lk_y1: float = scr_y0 - 0.016 * sy
	_box_mm(bs, "chassis_dark", Vector3(lk_x0, lk_y0, z_front - 0.001 * sz), Vector3(lk_x1, lk_y1, z_front + 0.006 * sz), AO_DARK, AO_MID, true)
	_box_mm(bs, "chrome_bright", Vector3(lk_x0 + 0.005 * sx, lk_y0 + 0.006 * sy, z_front + 0.005 * sz), Vector3(lk_x1 - 0.005 * sx, lk_y1 - 0.006 * sy, z_front + 0.014 * sz), AO_MID, AO_HI, true)
	_box_mm(bs, "rubber_black", Vector3(lk_x0 + 0.011 * sx, lk_y0 + 0.012 * sy, z_front + 0.013 * sz), Vector3(lk_x1 - 0.011 * sx, lk_y0 + 0.024 * sy, z_front + 0.016 * sz), AO_DARK, AO_LO, true)

	# 5.4. Cụm đầu nhận tiền giấy / khe thanh toán màu đen bên trái + đèn báo đỏ ở tâm
	var bill_x0: float = scr_x0
	var bill_x1: float = cx - 0.012 * sx
	var bill_y0: float = scr_y0 - 0.235 * sy
	var bill_y1: float = scr_y0 - 0.092 * sy
	_box_mm(bs, "rubber_black", Vector3(bill_x0, bill_y0, z_front - 0.001 * sz), Vector3(bill_x1, bill_y1, z_front + 0.016 * sz), AO_DARK, AO_MID, true)
	var bill_mx0: float = bill_x0 + 0.012 * sx
	var bill_mx1: float = bill_x1 - 0.012 * sx
	_box_mm(bs, "chassis_dark", Vector3(bill_mx0, bill_y1 - 0.056 * sy, z_front + 0.015 * sz), Vector3(bill_mx1, bill_y1 - 0.018 * sy, z_front + 0.025 * sz), AO_DARK, AO_MID, true)
	_box_mm(bs, "led_green_slot", Vector3(bill_mx0 + 0.006 * sx, bill_y1 - 0.041 * sy, z_front + 0.024 * sz), Vector3(bill_mx1 - 0.006 * sx, bill_y1 - 0.033 * sy, z_front + 0.027 * sz), AO_HI, AO_HI, true)
	_box_mm(bs, "led_red_dot", Vector3((bill_x0 + bill_x1) * 0.5 - 0.011 * sx, bill_y0 + 0.028 * sy, z_front + 0.015 * sz), Vector3((bill_x0 + bill_x1) * 0.5 + 0.011 * sx, bill_y0 + 0.052 * sy, z_front + 0.019 * sz), AO_HI, AO_HI, true)

	# 5.5. Hai tấm tem hướng dẫn màu đỏ đô viền trắng bên phải và bên dưới đầu đút tiền
	_emit_front_plate_quad(
		bs, "plate_guide_small", "sticker_maroon",
		bill_x1 + 0.010 * sx, x1 - 0.018 * sx,
		bill_y0 + 0.038 * sy, bill_y1 - 0.010 * sy,
		z_front, 0.0022 * sz
	)
	_emit_front_plate_quad(
		bs, "plate_guide_wide", "sticker_maroon",
		scr_x0 - 0.004 * sx, x1 - 0.018 * sx,
		bill_y0 - 0.112 * sy, bill_y0 - 0.018 * sy,
		z_front, 0.0022 * sz
	)

	# 5.6. Đường gờ nắp két tiền phụ phía dưới chân cột phải
	var vlt_x0: float = x0 + 0.052 * sx
	var vlt_x1: float = cx + 0.020 * sx
	var vlt_y0: float = y0 + 0.115 * sy
	var vlt_y1: float = y0 + 0.235 * sy
	_box_mm(bs, "cabinet_seam", Vector3(vlt_x0, vlt_y0, z_front - 0.0005 * sz), Vector3(vlt_x1, vlt_y1, z_front + 0.0022 * sz), AO_LO, AO_MID, true)
	_box_mm(bs, "cabinet_white", Vector3(vlt_x0 + 0.004 * sx, vlt_y0 + 0.004 * sy, z_front + 0.001 * sz), Vector3(vlt_x1 - 0.004 * sx, vlt_y1 - 0.004 * sy, z_front + 0.0032 * sz), AO_MID, AO_CAB_HI, true)


# =============================================================================
# 6. KHUNG THÉP HỘP HÀN KHÍT NÚT & MÁI NHỰA POLYCARBONATE XANH DƯƠNG MỊN SẠCH
# =============================================================================

func _build_blue_gable_canopy(
	bs: Builder, roof_hw: float, cab_hw: float,
	z_rear: float, z_ridge: float, z_front: float,
	y_cab_top: float, y_peak: float, sx: float, sz: float, sy: float
) -> void:
	var tube: float = 0.020 * minf(sx, sy)
	var ht: float = tube * 0.5
	var sheet_t: float = 0.009 * sy
	var rib_t: float = 0.003 * sy

	# Mặt trên tấm polycarbonate gặp nhau ở y_peak - 0.0035, nẹp úp sống nóc khóa đúng y_peak (= 1.9400 m)
	var y_sheet_apex: float = y_peak - 0.0035 * sy
	var y_chord_c: float = y_cab_top + 0.056 * sy
	# Mép mái trước và sau hạ vừa khít ôm lên đầu khung kèo ngang (không lộ bậc thừa đầu kèo!)
	var y_rear_eave_top: float = y_chord_c + ht + sheet_t + 0.004 * sy
	var y_front_eave_top: float = y_chord_c + ht + sheet_t + 0.002 * sy

	var truss_x: float = cab_hw - 0.028 * sx
	var z_truss_r: float = z_rear + 0.016 * sz
	var z_truss_f: float = z_front - 0.016 * sz

	# 6.1. Hai dàn vì kèo tam giác thép hộp trắng-xám hai bên (-X & +X)
	var ht_post: float = ht - 0.0008
	var ht_raf: float = ht - 0.0005
	var y_bot_truss_r: float = _lerp_slope_bot(z_truss_r, z_rear, y_rear_eave_top, z_ridge, y_sheet_apex, sheet_t)
	var y_bot_ridge_r: float = _lerp_slope_bot(z_ridge, z_rear, y_rear_eave_top, z_ridge, y_sheet_apex, sheet_t)
	var y_bot_ridge_f: float = _lerp_slope_bot(z_ridge, z_ridge, y_sheet_apex, z_front, y_front_eave_top, sheet_t)
	var y_bot_truss_f: float = _lerp_slope_bot(z_truss_f, z_ridge, y_sheet_apex, z_front, y_front_eave_top, sheet_t)

	for side_x: float in [-1.0, 1.0]:
		var tx: float = side_x * truss_x
		# Thanh đáy kèo chạy ngang dọc trục Z vươn đỡ mái hiên trước
		_box_mm(
			bs, "canopy_steel",
			Vector3(tx - ht, y_chord_c - ht, z_truss_r),
			Vector3(tx + ht, y_chord_c + ht, z_truss_f),
			AO_LO, AO_CAB_HI, true
		)
		# Ba chân trụ đứng hàn từ nóc tủ lên khung kèo (trụ sau, trụ đỉnh giữa, trụ mép trước tủ)
		for pz: float in [z_rear + 0.068 * sz, z_ridge, 0.168 * sz]:
			var post_top: float = (y_sheet_apex - sheet_t - tube * 0.5) if absf(pz - z_ridge) < 0.005 else (y_chord_c - ht)
			_box_mm(
				bs, "canopy_steel",
				Vector3(tx - ht_post, y_cab_top, pz - ht_post),
				Vector3(tx + ht_post, post_top, pz + ht_post),
				AO_LO, AO_CAB_HI, false
			)

		# Kèo xiên mái sau & kèo xiên mái trước áp sát mặt dưới tấm polycarbonate
		_emit_sloped_rafter_yz(
			bs, "canopy_steel", tx - ht_raf, tx + ht_raf,
			z_truss_r, y_bot_truss_r - tube,
			z_ridge, y_bot_ridge_r - tube,
			tube, AO_LO, AO_CAB_HI
		)
		_emit_sloped_rafter_yz(
			bs, "canopy_steel", tx - ht_raf, tx + ht_raf,
			z_ridge, y_bot_ridge_f - tube,
			z_truss_f, y_bot_truss_f - tube,
			tube, AO_LO, AO_CAB_HI
		)

	# Kèo xiên giữa (X = 0) & chân trụ đỉnh giữa
	_box_mm(bs, "canopy_steel", Vector3(-ht_post, y_cab_top, z_ridge - ht_post), Vector3(ht_post, y_sheet_apex - sheet_t - tube * 0.5, z_ridge + ht_post), AO_LO, AO_CAB_HI, false)
	_emit_sloped_rafter_yz(
		bs, "canopy_steel", -ht_raf, ht_raf,
		z_ridge, y_bot_ridge_f - tube,
		z_truss_f, y_bot_truss_f - tube,
		tube, AO_LO, AO_CAB_HI
	)
	_emit_sloped_rafter_yz(
		bs, "canopy_steel", -ht_raf, ht_raf,
		z_truss_r, y_bot_truss_r - tube,
		z_ridge, y_bot_ridge_r - tube,
		tube, AO_LO, AO_CAB_HI
	)

	# Các thanh xà gồ ngang dọc trục X nằm gọn dưới mặt đáy tấm polycarbonate (0mm xuyên mái!)
	var purlin_x0: float = -roof_hw + 0.014 * sx
	var purlin_x1: float = roof_hw - 0.014 * sx
	var purlin_h: float = tube * 0.82
	# Xà gồ đỉnh nóc
	var y_p_ridge: float = y_bot_ridge_f - 0.002 * sy
	_box_mm(bs, "canopy_steel", Vector3(purlin_x0, y_p_ridge - purlin_h, z_ridge - ht), Vector3(purlin_x1, y_p_ridge, z_ridge + ht), AO_LO, AO_CAB_HI, true)
	# Xà gồ đuôi mái sau
	var z_p_rear: float = z_truss_r + ht
	var y_p_rear: float = _lerp_slope_bot(z_p_rear + ht, z_rear, y_rear_eave_top, z_ridge, y_sheet_apex, sheet_t) - 0.001 * sy
	_box_mm(bs, "canopy_steel", Vector3(purlin_x0, y_p_rear - purlin_h, z_p_rear - ht), Vector3(purlin_x1, y_p_rear, z_p_rear + ht), AO_LO, AO_CAB_HI, true)
	# Xà gồ giữa mái trước
	var z_mid_f: float = (z_ridge + z_front) * 0.5
	var y_p_mid: float = _lerp_slope_bot(z_mid_f + ht, z_ridge, y_sheet_apex, z_front, y_front_eave_top, sheet_t) - 0.001 * sy
	_box_mm(bs, "canopy_steel", Vector3(purlin_x0, y_p_mid - purlin_h, z_mid_f - ht), Vector3(purlin_x1, y_p_mid, z_mid_f + ht), AO_LO, AO_CAB_HI, true)
	# Xà gồ mũi mái hiên trước (kiêm thanh nối đầu 2 kèo ngang)
	var z_p_front: float = z_truss_f - ht
	_box_mm(bs, "canopy_steel", Vector3(purlin_x0, y_chord_c - ht * 0.92, z_p_front - ht), Vector3(purlin_x1, y_chord_c + ht * 0.92, z_p_front + ht), AO_LO, AO_CAB_HI, true)

	# 6.2. Hai tấm nhựa polycarbonate xanh dương tươi mịn (cắt đứng tại z_rear, z_ridge, z_front, kín mặt đáy 100%)
	var col_poly_under := Color(0.86, 0.93, 0.99)
	_emit_sloped_roof_sheet(
		bs, "canopy_poly_blue",
		-roof_hw, roof_hw,
		z_rear, y_rear_eave_top,
		z_ridge, y_sheet_apex,
		sheet_t, col_poly_under, AO_CAB_HI
	)
	_emit_sloped_roof_sheet(
		bs, "canopy_poly_blue",
		-roof_hw, roof_hw,
		z_ridge, y_sheet_apex,
		z_front, y_front_eave_top,
		sheet_t, col_poly_under, AO_CAB_HI
	)

	# Năm nẹp sóng polycarbonate mảnh chạy xuôi dốc tạo độ chi tiết cơ khí tinh tế mà không biến thành sọc lều
	for rib_i: int in range(5):
		var rx: float = lerpf(-roof_hw + 0.035 * sx, roof_hw - 0.035 * sx, float(rib_i) / 4.0)
		var rw: float = 0.006 * sx
		_emit_sloped_roof_sheet(
			bs, "accent_blue",
			rx - rw, rx + rw,
			z_rear + 0.004 * sz, y_rear_eave_top + rib_t,
			z_ridge, y_sheet_apex + rib_t,
			rib_t, AO_MID, AO_CAB_HI
		)
		_emit_sloped_roof_sheet(
			bs, "accent_blue",
			rx - rw, rx + rw,
			z_ridge, y_sheet_apex + rib_t,
			z_front - 0.004 * sz, y_front_eave_top + rib_t,
			rib_t, AO_MID, AO_CAB_HI
		)

	# Nẹp úp sống nóc xanh dương khóa kín giao tuyến đỉnh tại đúng cao độ y_peak (= 1.9400 m)
	_box_mm(
		bs, "accent_blue",
		Vector3(-roof_hw, y_sheet_apex - 0.003 * sy, z_ridge - 0.020 * sz),
		Vector3(roof_hw, y_peak, z_ridge + 0.020 * sz),
		AO_MID, AO_CAB_HI, true
	)


# =============================================================================
# 7. BỘ SINH HÌNH ẢNH PIXEL-ART THỦ TỤC (NEAREST, SẮC NÉT, 0 PNG RỜI)
# =============================================================================

func _fill_rect_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var xa: int = clampi(x0, 0, img.get_width())
	var xb: int = clampi(x1, 0, img.get_width())
	var ya: int = clampi(y0, 0, img.get_height())
	var yb: int = clampi(y1, 0, img.get_height())
	for y: int in range(ya, yb):
		for x: int in range(xa, xb):
			img.set_pixel(x, y, col)


func _stroke_rect_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	_fill_rect_px(img, x0, y0, x1, y0 + 1, col)
	_fill_rect_px(img, x0, y1 - 1, x1, y1, col)
	_fill_rect_px(img, x0, y0, x0 + 1, y1, col)
	_fill_rect_px(img, x1 - 1, y0, x1, y1, col)


func _img_warning_banner() -> Image:
	var w: int = 56
	var h: int = 14
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg_lo := Color.html("#631b26")
	var bg_hi := Color.html("#822532")
	var border := Color.html("#eceef0")
	var txt_hi := Color.html("#f5f4ee")
	var txt_sub := Color.html("#d6c4c7")
	for y: int in range(h):
		var c: Color = bg_hi if y < h / 2 else bg_lo
		for x: int in range(w):
			img.set_pixel(x, y, c)
	_stroke_rect_px(img, 1, 1, w - 1, h - 1, border)
	for x: int in range(14, 42):
		if x % 5 != 0:
			img.set_pixel(x, 4, txt_hi)
	for x: int in range(5, 51):
		if x % 4 != 0:
			img.set_pixel(x, 7, txt_hi)
	for x: int in range(9, 47):
		if x % 3 != 0:
			img.set_pixel(x, 10, txt_sub)
	return img


func _img_push_flap() -> Image:
	var w: int = 44
	var h: int = 18
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in range(h):
		var t: float = float(y) / float(h - 1)
		var base_c: Color = Color.html("#e7ecf2").lerp(Color.html("#bfc8d4"), t)
		for x: int in range(w):
			img.set_pixel(x, y, base_c)
	_stroke_rect_px(img, 1, 1, w - 1, h - 1, Color.html("#949fae"))

	var glyph_col := Color.html("#d45b2a")
	var glyph_shadow := Color.html("#9c3b19")
	var rows: Array = [
		"####..#...#..####.#...#",
		"#...#.#...#.#.....#...#",
		"#...#.#...#.#.....#...#",
		"####..#...#..###..#####",
		"#.....#...#.....#.#...#",
		"#.....#...#.....#.#...#",
		"#......###..####..#...#",
	]
	var ox: int = 10
	var oy: int = 5
	for ry: int in range(rows.size()):
		var r_str: String = String(rows[ry])
		for rx: int in range(r_str.length()):
			if r_str[rx] == "#":
				img.set_pixel(ox + rx, oy + ry, glyph_col if ry < 4 else glyph_shadow)
	return img


func _img_touchscreen_panel() -> Image:
	var w: int = 36
	var h: int = 92
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bezel := Color.html("#0c1017")
	var glass_dark := Color.html("#131b26")
	var glass_sheen := Color.html("#1c2838")
	for y: int in range(h):
		for x: int in range(w):
			var inside: bool = (x >= 2 and x < w - 2 and y >= 2 and y < h - 2)
			var c: Color = glass_dark if inside else bezel
			if inside and (x + y / 2) % 23 < 5:
				c = glass_sheen
			img.set_pixel(x, y, c)

	# Màn hình thông tin LCD + mã QR thanh toán ở phần trên
	_fill_rect_px(img, 4, 6, w - 4, 30, Color.html("#112b45"))
	_stroke_rect_px(img, 4, 6, w - 4, 30, Color.html("#2d6ca3"))
	_fill_rect_px(img, w - 14, 10, w - 6, 18, Color.html("#e2effa"))
	_fill_rect_px(img, w - 13, 11, w - 10, 14, Color.html("#112b45"))
	_fill_rect_px(img, w - 9, 14, w - 7, 17, Color.html("#112b45"))
	_fill_rect_px(img, 7, 10, 19, 12, Color.html("#72c6ff"))
	_fill_rect_px(img, 7, 15, 17, 17, Color.html("#4695d1"))
	# Ba ô icon lon nước nhỏ trên màn hình LCD
	_fill_rect_px(img, 7, 21, 13, 27, Color.html("#cf343c"))
	_fill_rect_px(img, 15, 21, 21, 27, Color.html("#2c7be0"))
	_fill_rect_px(img, 23, 21, 29, 27, Color.html("#30a852"))

	# Cụm 3x4 phím cảm ứng chọn mã hàng bên dưới
	for row_i: int in range(4):
		for col_i: int in range(3):
			var bx: int = 6 + col_i * 9
			var by: int = 37 + row_i * 10
			_fill_rect_px(img, bx, by, bx + 6, by + 7, Color.html("#203044"))
			_stroke_rect_px(img, bx, by, bx + 6, by + 7, Color.html("#324b69"))
			_fill_rect_px(img, bx + 2, by + 2, bx + 4, by + 5, Color.html("#98c4e8"))
	return img


func _img_guide_small() -> Image:
	var w: int = 24
	var h: int = 13
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_fill_rect_px(img, 0, 0, w, h, Color.html("#75202c"))
	_stroke_rect_px(img, 1, 1, w - 1, h - 1, Color.html("#eceef0"))
	for ry: int in [3, 6, 9]:
		for x: int in range(3, w - 3):
			if x % 4 != 0:
				img.set_pixel(x, ry, Color.html("#f4f2ec"))
	return img


func _img_guide_wide() -> Image:
	var w: int = 38
	var h: int = 14
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_fill_rect_px(img, 0, 0, w, h, Color.html("#78222e"))
	_stroke_rect_px(img, 1, 1, w - 1, h - 1, Color.html("#eceef0"))
	_fill_rect_px(img, w / 2, 2, w / 2 + 1, h - 2, Color.html("#d6c2c5"))
	for ry: int in [3, 6, 8, 10]:
		for x: int in range(3, w / 2 - 2):
			if x % 4 != 1:
				img.set_pixel(x, ry, Color.html("#f4f2ec"))
		for x: int in range(w / 2 + 3, w - 3):
			if x % 4 != 1:
				img.set_pixel(x, ry, Color.html("#f4f2ec"))
	return img


func _img_top_badge() -> Image:
	var w: int = 14
	var h: int = 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_fill_rect_px(img, 0, 0, w, h, Color.html("#c8d0dc"))
	_stroke_rect_px(img, 0, 0, w, h, Color.html("#657080"))
	_fill_rect_px(img, 2, 2, w - 2, 6, Color.html("#1c5296"))
	img.set_pixel(4, 3, Color.html("#f2f6fa"))
	img.set_pixel(7, 3, Color.html("#f2f6fa"))
	img.set_pixel(10, 3, Color.html("#f2f6fa"))
	return img


func _img_rear_spec_plate() -> Image:
	var w: int = 24
	var h: int = 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	_fill_rect_px(img, 0, 0, w, h, Color.html("#bfc8d4"))
	_stroke_rect_px(img, 1, 1, w - 1, h - 1, Color.html("#464f5e"))
	_fill_rect_px(img, 3, 3, w - 3, 6, Color.html("#262e3a"))
	for ry: int in [8, 10, 12]:
		for x: int in range(3, w - 3):
			if x % 3 != 0:
				img.set_pixel(x, ry, Color.html("#384250"))
	return img


# =============================================================================
# 8. HELPER HÌNH HỌC 3D CHUẨN (KÍN ĐÁY 100%, PLUMB-CUT MITER, 0 Z-FIGHTING)
# =============================================================================

func _box_mm(bs: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_LO, hi: Color = AO_CAB_HI, bottom: bool = true) -> void:
	var sz: Vector3 = pmax - pmin
	if sz.x <= 0.0003 or sz.y <= 0.0003 or sz.z <= 0.0003:
		return
	bs.box(key, Transform3D(Basis.IDENTITY, (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _closed_cylinder_y(
	bs: Builder, key: String, base: Vector3, r0: float, r1: float,
	h: float, sides: int, lo: Color, hi: Color
) -> void:
	if h <= 0.0002 or sides < 3:
		return
	var xf := Transform3D(Basis.IDENTITY, base)
	bs.prism(key, xf, sides, r0, r1, h, lo, hi, true)
	if r0 > 0.0001:
		for i: int in range(sides):
			var a0: float = TAU * float(i) / float(sides)
			var a1: float = TAU * float(i + 1) / float(sides)
			var p0 := base + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
			var p1 := base + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
			bs.tri(key, [base, p1, p0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [lo, lo, lo])


func _strut_3d(bs: Builder, key: String, p_from: Vector3, p_to: Vector3, w: float, thick: float, lo: Color, hi: Color) -> void:
	var v: Vector3 = p_to - p_from
	var len_v: float = v.length()
	if len_v <= 0.0005:
		return
	var y_ax: Vector3 = v / len_v
	var ref: Vector3 = Vector3.BACK if absf(y_ax.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var x_ax: Vector3 = ref.cross(y_ax).normalized()
	var z_ax: Vector3 = y_ax.cross(x_ax).normalized()
	bs.box(key, Transform3D(Basis(x_ax, y_ax, z_ax), (p_from + p_to) * 0.5), Vector3(w, len_v, thick), lo, hi, true)


func _emit_front_plate_quad(
	bs: Builder, front_mat: String, edge_mat: String,
	x0: float, x1: float, y0: float, y1: float, z_surface: float, thick: float
) -> void:
	_box_mm(bs, edge_mat, Vector3(x0, y0, z_surface - 0.0004), Vector3(x1, y1, z_surface + thick), AO_MID, AO_CAB_HI, true)
	var zf: float = z_surface + thick + 0.0004
	var p_tl := Vector3(x0, y1, zf)
	var p_tr := Vector3(x1, y1, zf)
	var p_br := Vector3(x1, y0, zf)
	var p_bl := Vector3(x0, y0, zf)
	var n := Vector3.BACK
	bs.tri(front_mat, [p_tl, p_tr, p_br], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	bs.tri(front_mat, [p_tl, p_br, p_bl], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])


func _emit_back_plate_quad(
	bs: Builder, back_mat: String,
	x0: float, x1: float, y0: float, y1: float, z_surface: float, thick: float
) -> void:
	_box_mm(bs, "canopy_steel", Vector3(x0, y0, z_surface - thick), Vector3(x1, y1, z_surface + 0.0004), AO_LO, AO_CAB_HI, true)
	var zb: float = z_surface - thick - 0.0004
	var p_tl := Vector3(x1, y1, zb)
	var p_tr := Vector3(x0, y1, zb)
	var p_br := Vector3(x0, y0, zb)
	var p_bl := Vector3(x1, y0, zb)
	var n := Vector3.FORWARD
	bs.tri(back_mat, [p_tl, p_tr, p_br], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	bs.tri(back_mat, [p_tl, p_br, p_bl], [n, n, n], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])


func _emit_sloped_roof_sheet(
	bs: Builder, key: String, x0: float, x1: float,
	z_a: float, y_top_a: float, z_b: float, y_top_b: float,
	thick: float, lo: Color, hi: Color
) -> void:
	var dz: float = z_b - z_a
	var dy: float = y_top_b - y_top_a
	if absf(dz) <= 0.0003 or absf(x1 - x0) <= 0.0003:
		return
	var n_top := Vector3(0.0, dz, -dy).normalized()
	if n_top.y < 0.0:
		n_top = -n_top
	var n_bot: Vector3 = -n_top

	var ta0 := Vector3(x0, y_top_a, z_a)
	var ta1 := Vector3(x1, y_top_a, z_a)
	var tb0 := Vector3(x0, y_top_b, z_b)
	var tb1 := Vector3(x1, y_top_b, z_b)

	var ba0 := Vector3(x0, y_top_a - thick, z_a)
	var ba1 := Vector3(x1, y_top_a - thick, z_a)
	var bb0 := Vector3(x0, y_top_b - thick, z_b)
	var bb1 := Vector3(x1, y_top_b - thick, z_b)

	bs.quad(key, ta0, ta1, tb1, tb0, n_top, hi, hi)
	bs.quad(key, ba0, bb0, bb1, ba1, n_bot, lo, lo)
	bs.quad(key, ba0, bb0, tb0, ta0, Vector3.LEFT, lo, hi)
	bs.quad(key, ba1, ta1, tb1, bb1, Vector3.RIGHT, lo, hi)
	var n_a: Vector3 = Vector3.FORWARD if z_a < z_b else Vector3.BACK
	bs.quad(key, ba0, ba1, ta1, ta0, n_a, lo, hi)
	bs.quad(key, bb0, tb0, tb1, bb1, -n_a, lo, hi)


func _lerp_slope_bot(z_val: float, z0: float, y0: float, z1: float, y1: float, sheet_t: float) -> float:
	var t_val: float = clampf((z_val - z0) / maxf(0.001, z1 - z0), 0.0, 1.0)
	return lerpf(y0, y1, t_val) - sheet_t


func _emit_sloped_rafter_yz(
	bs: Builder, key: String, x0: float, x1: float,
	z_a: float, y_bot_a: float, z_b: float, y_bot_b: float,
	height_v: float, lo: Color, hi: Color
) -> void:
	_emit_sloped_roof_sheet(bs, key, x0, x1, z_a, y_bot_a + height_v, z_b, y_bot_b + height_v, height_v, lo, hi)
