@tool
extends "res://hd2d/core/gen.gd"
## Bước 1 — Khung Tòa Trung Tâm Chữ U Ngược 3 Lầu (`models/kien_truc/khung_toa_chu_u/`).
## Gốc cục bộ (0, 0, 0) đặt tại tâm thế giới (+33.45, 0.0, -11.45), mặt mở chữ U hướng về Nam (+Z).
## Tỉ lệ chuẩn: 1 unit = 1 m = 32 texels, tương thích 100% gl_compatibility / WebGL2 (Zero-Repack).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const X_MIN := -25.95
const X_MAX := 25.95
const Z_MIN := -14.75
const Z_MAX := 14.75

# Ranh giới dãy Bắc ngang (z: -14.75 .. -3.75)
const Z_N_ROOM_END := -6.55
const Z_N_CORR_END := -3.75

# Ranh giới cánh Tây (x: -25.95 .. -16.45)
const X_W_ROOM_END := -18.95
const X_W_CORR_END := -16.45

# Ranh giới cánh Đông (x: +16.55 .. +25.95)
const X_E_CORR_START := 16.55
const X_E_ROOM_START := 19.05

@export_range(1, 5, 1) var floors := 3:
	set(v):
		floors = clampi(v, 1, 5)
		_queue()

@export_range(2.6, 4.2, 0.05) var floor_height := 3.40:
	set(v):
		floor_height = v
		_queue()

@export_range(0.20, 0.80, 0.05) var plinth_height := 0.45:
	set(v):
		plinth_height = v
		_queue()

@export_range(0.35, 1.10, 0.05) var roof_overhang := 0.65:
	set(v):
		roof_overhang = v
		_queue()

@export_range(0.45, 1.35, 0.05) var awning_projection := 0.95:
	set(v):
		awning_projection = v
		_queue()

@export var show_portico := true:
	set(v):
		show_portico = v
		_queue()

@export var show_stair_screens := true:
	set(v):
		show_stair_screens = v
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(X_MIN, Z_MIN, X_MAX - X_MIN, Z_MAX - Z_MIN)
	if not is_inside_tree():
		return Rect2(position.x + r.position.x, position.z + r.position.y, r.size.x, r.size.y)
	return _xz_bounds(r)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = Palette.materials().duplicate()

	# Phòng hờ an toàn cho các key nền tảng có thể vắng trong Palette
	if not mats.has("tuong_trang_cong"):
		mats["tuong_trang_cong"] = mats.get("cot_trang", Kit._smat(11, ["#cfd6e3", "#e2e7f0", "#f2f5fa", "#ffffff"], {"texel": 32.0, "rough": 0.82, "spec": 0.12, "bump": 0.02}))
	if not mats.has("bo_via_da"):
		mats["bo_via_da"] = Kit._smat(14, ["#686664", "#84817c", "#a29e96", "#c2bdb4"], {"texel": 32.0, "course": 0.0, "rough": 0.80, "spec": 0.20, "bump": 0.10})
	if not mats.has("gach_do_san"):
		mats["gach_do_san"] = Kit._smat(14, ["#7a3528", "#9c4635", "#bd5a45", "#d9745c"], {"texel": 32.0, "course": 10.0, "rough": 0.58, "spec": 0.34, "bump": 0.10})
	if not mats.has("xi_mang_xam"):
		mats["xi_mang_xam"] = Kit._smat(11, ["#6e7073", "#888a8d", "#a3a5a8", "#bfc1c4"], {"texel": 32.0, "rough": 0.88, "spec": 0.14, "bump": 0.06})
	if not mats.has("gam_ton_xam"):
		mats["gam_ton_xam"] = Kit._smat(12, ["#4c515a", "#666c76", "#838a94", "#a2a9b4"], {"texel": 32.0, "rough": 0.55, "spec": 0.40, "bump": 0.26})

	# Bảng vật liệu HD-2D 4-tone hue-shifted ramps chuẩn 32 texels/u (Vòng 3 — Khôi phục shader chuyên dụng Palette._amat(1..4) & Palette._smat(20/26))
	mats["hoc_toi_thang"] = Kit._smat(11, ["#07080c", "#0b0d14", "#10131c", "#161a26"], {"texel": 32.0, "rough": 0.98, "spec": 0.0, "bump": 0.0})
	mats["lam_trang_sang"] = Palette._smat(11, ["#dce1ea", "#e8ecf2", "#f4f6fa", "#ffffff"], {"rough": 0.80, "spec": 0.14, "bump": 0.008})
	mats["tuong_thang_ram"] = Palette._smat(26, ["#b5a488", "#cab99c", "#ded0b4", "#efe3cb"], {"rough": 0.86, "spec": 0.14, "bump": 0.02})
	mats["bac_da_sang"] = Palette._smat(26, ["#a69e92", "#beb5a8", "#d6cdc0", "#eae2d5"], {"rough": 0.62, "spec": 0.32, "bump": 0.02})
	mats["cap_lan_can_hong_kem"] = Palette._smat(26, ["#c99a86", "#ddb09c", "#eec7b4", "#f9dfd1"], {"rough": 0.42, "spec": 0.46, "bump": 0.015})
	mats["khung_nhom_bac_sang"] = Palette._smat(26, ["#8d96a2", "#a6b0bc", "#c2cbd6", "#e2e8f0"], {"rough": 0.34, "spec": 0.64, "bump": 0.02})
	mats["bong_gio_kem"] = Palette._smat(26, ["#8a8882", "#a6a39b", "#c3bfb5", "#e0dcd2"], {"rough": 0.84, "spec": 0.14, "bump": 0.025})
	mats["bong_gio_gom_nau_do"] = Palette._smat(26, ["#3b1e19", "#4c2720", "#5d3028", "#6d3a30"], {"rough": 0.74, "spec": 0.20, "bump": 0.030})
	mats["nen_sau_cua_xep"] = Palette._smat(26, ["#383b42", "#474b54", "#585d68", "#6b717d"], {"rough": 0.90, "spec": 0.08, "bump": 0.01})

	# Gạch lát sàn hành lang & sảnh thang ceramic kem ngà ấm 40x40cm (Palette._amat(2), course=12.8, ron 1-texel sắc gọn)
	mats["gach_hanh_lang_kem"] = Palette._amat(2, ["#cbb392", "#dcc6a6", "#ead8bc", "#f6e8d0"], {"aux0": "#bfa88a", "course": 12.8, "rough": 0.25, "spec": 0.64, "bump": 0.018})
	mats["gach_sanh_chinh_60"] = Palette._amat(2, ["#eceae4", "#f2f0eb", "#f7f6f2", "#fcfbf8"], {"aux0": "#d8d5cd", "course": 19.2, "rough": 0.18, "spec": 0.78, "bump": 0.015})
	mats["gach_hanh_lang_canh_f23"] = Palette._amat(2, ["#c89e70", "#d7b083", "#e4c196", "#f0d2ac"], {"aux0": "#cca377", "course": 12.8, "rough": 0.20, "spec": 0.72, "bump": 0.012})
	mats["gach_lat_hanh_lang"] = mats["gach_hanh_lang_kem"]
	mats["gach_lat_sanh_kem"] = mats["gach_hanh_lang_kem"]
	mats["gach_lat_thang_kem"] = mats["gach_hanh_lang_kem"]
	mats["gach_lat_kem"] = mats["gach_hanh_lang_kem"]

	# Len gạch chân tường 40cm chỉ kẻ mạch đứng 1-texel (Palette._amat(4), 0% vệt vữa ngang cắt đôi dải len 12cm!)
	mats["gach_len_tuong"] = Palette._amat(4, ["#a69076", "#bca68b", "#d2bda2", "#e5d2b9"], {"aux0": "#8d7860", "course": 12.8, "rough": 0.36, "spec": 0.48, "bump": 0.05})
	mats["gach_len_tuong_be"] = Palette._smat(26, ["#c4b69e", "#d2c5ae", "#e0d4be", "#ede3d0"], {"rough": 0.74, "spec": 0.16, "bump": 0.01})
	mats["len_chan_tuong"] = mats["gach_len_tuong"]
	mats["len_tuong_nau_do"] = Palette._smat(26, ["#7d4a3e", "#965c4e", "#b07160", "#c78876"], {"rough": 0.72, "spec": 0.24, "bump": 0.02})

	# Đá mài granito 2 tông đỏ-vàng hạt khoáng 1-texel bóng mượt (Palette._amat(1), 0% đốm chữ L/Tetris ramp4!)
	mats["da_mai_vang"] = Palette._amat(1, ["#966c24", "#b58530", "#d39f3f", "#eab95a"], {"aux0": "#f7ebd0", "aux1": "#9e7b42", "aux2": "#5c3f18", "chip_density": 0.72, "rough": 0.28, "spec": 0.62, "bump": 0.022})
	mats["da_mai_vang_nghe"] = mats["da_mai_vang"]
	mats["da_mai_vang_min"] = mats["da_mai_vang"]
	mats["da_mai_do"] = Palette._amat(1, ["#5e2c22", "#783a2d", "#91493a", "#a85a48"], {"aux0": "#c47a63", "aux1": "#4d2219", "aux2": "#381710", "chip_density": 0.32, "rough": 0.56, "spec": 0.18, "bump": 0.014})
	mats["da_mai_do_nau"] = mats["da_mai_do"]
	mats["da_mai_do_min"] = mats["da_mai_do"]
	mats["da_mai_vien_thang"] = Palette._amat(1, ["#c8c4bc", "#cfcbc4", "#d6d3cc", "#dcd9d2"], {"aux0": "#e8e5df", "aux1": "#b5b0a7", "aux2": "#9c978e", "chip_density": 0.34, "rough": 0.26, "spec": 0.60, "bump": 0.014})
	mats["ron_da_mai"] = Palette._smat(26, ["#988874", "#ac9c87", "#bfb09b", "#d0c2ad"], {"rough": 0.34, "spec": 0.56, "bump": 0.008})

	# Inox 304 phản xạ theo hướng nhìn (Palette._smat(20)), khung cửa xám-xanh phấn dịu, kính phản quang sạch 0% đốm 2x2 & đèn LED dịu không cháy lóa
	mats["go_mui_bac"] = Palette._smat(26, ["#3b2622", "#52362e", "#6b483d", "#875f50"], {"rough": 0.62, "spec": 0.32, "bump": 0.02})
	mats["go_ghe_sanh"] = Palette._smat(26, ["#5c4333", "#705340", "#85654f", "#997860"], {"rough": 0.38, "spec": 0.45, "bump": 0.012})
	mats["co_bac_trang_kem"] = Palette._smat(11, ["#d6d1ca", "#e4dfd7", "#f1ede5", "#fcfaf5"], {"rough": 0.80, "spec": 0.14, "bump": 0.008})
	mats["inox_bong"] = Palette._smat(20, ["#646c75", "#858e98", "#aeb7c0", "#dce3ea"], {"rough": 0.24, "spec": 0.78, "bump": 0.016})
	mats["inox_thang_bong"] = mats["inox_bong"]
	mats["bantran_bong_den"] = Palette._smat(11, ["#eef3f8", "#f5f8fc", "#fbfdff", "#ffffff"], {"rough": 0.24, "spec": 0.55, "bump": 0.0, "emissive": 0.92, "emit_color": Color(0.99, 0.98, 0.95)})

	mats["cua_xanh_xam"] = Palette._smat(26, ["#5c6c78", "#748692", "#8ea0ac", "#aabbc6"], {"rough": 0.52, "spec": 0.34, "bump": 0.025})
	mats["cua_sat_trang_nga"] = Palette._smat(26, ["#b4b8b4", "#c8ccc8", "#dcdfd9", "#ecefe9"], {"rough": 0.36, "spec": 0.48, "bump": 0.016})
	mats["khung_cua_go_xam"] = Palette._smat(26, ["#525a61", "#687178", "#808990", "#98a1a8"], {"rough": 0.56, "spec": 0.30, "bump": 0.025})
	mats["kinh_cua"] = Palette._smat(26, ["#132232", "#1c3147", "#27425d", "#365675"], {"rough": 0.16, "spec": 0.86, "bump": 0.01})
	mats["kinh_ngoai_sau"] = Palette._smat(26, ["#0c1622", "#152538", "#20364f", "#2f4b69"], {"rough": 0.24, "spec": 0.72, "bump": 0.01})
	mats["kinh_sang_thang"] = Palette._smat(11, ["#8ea8be", "#abc2d6", "#c6d9e8", "#e0edf7"], {"rough": 0.20, "spec": 0.72, "bump": 0.0, "emissive": 0.22, "emit_color": Color(0.82, 0.91, 0.99)})

	mats["thep_ma_kem"] = Palette._smat(20, ["#525a66", "#717b88", "#96a0ae", "#c4cdd8"], {"rough": 0.26, "spec": 0.84, "bump": 0.025})
	mats["khung_sat_cua_xep"] = Palette._smat(26, ["#555e6a", "#687280", "#7c8795", "#929dab"], {"rough": 0.42, "spec": 0.55, "bump": 0.02})
	mats["la_cua_xep_sang"] = Palette._smat(20, ["#7c8694", "#9aa4b2", "#bcc5d1", "#e4eaf2"], {"rough": 0.24, "spec": 0.82, "bump": 0.02})
	mats["gach_them_vang_cam"] = Kit._smat(14, ["#8c5328", "#b06d35", "#d18a47", "#eab06a"], {"texel": 32.0, "course": 10.0, "rough": 0.58, "spec": 0.36, "bump": 0.08})
	mats["ong_pvc_trang"] = Palette._smat(26, ["#c8d0dc", "#dde3ec", "#f0f3f8", "#ffffff"], {"rough": 0.35, "spec": 0.62, "bump": 0.015})
	mats["ton_mai_hat"] = Kit._smat(12, ["#585c66", "#7a7c80", "#a29e96", "#cbc3b4"], {"texel": 32.0, "rough": 0.46, "spec": 0.52, "bump": 0.34})
	mats["khung_cua_xam"] = Palette._smat(26, ["#3c434d", "#525b66", "#6b7682", "#87939f"], {"rough": 0.46, "spec": 0.50, "bump": 0.02})
	mats["khung_cua_xam_than"] = Palette._smat(26, ["#3d4247", "#484e53", "#53595f", "#5f656b"], {"rough": 0.44, "spec": 0.46, "bump": 0.018})
	mats["ngoi_noc_dam"] = Palette._smat(26, ["#5c2224", "#82312c", "#a84439", "#c95f4c"], {"rough": 0.58, "spec": 0.32, "bump": 0.06})
	mats["bang_cong_xanh"] = Palette._smat(11, ["#0d2547", "#143563", "#1c4780", "#285ca0"], {"rough": 0.44, "spec": 0.48, "bump": 0.02})
	mats["co_do_noc"] = Palette._smat(11, ["#8c1414", "#b51e1e", "#d62d28", "#ee463b"], {"rough": 0.68, "spec": 0.24, "bump": 0.02})
	mats["vang_sao"] = Palette._smat(26, ["#b58918", "#d4a624", "#edc236", "#fae058"], {"rough": 0.35, "spec": 0.60, "bump": 0.01})

	# Cửa xếp kem ngà + khóa đen + gạch thềm hồng be + bông gió trắng + lưng yếm sáng + băng khẩu hiệu xanh + nắp cầu dao + bình sát khuẩn + 6 tông cờ đuôi
	mats["cua_xep_kem"] = Palette._smat(26, ["#d8d4c6", "#e2dfd2", "#ebe8dd", "#f4f1e6"], {"rough": 0.34, "spec": 0.56, "bump": 0.016})
	mats["khoa_den_cua_xep"] = Palette._smat(26, ["#16181d", "#22252c", "#2f333c", "#3e434e"], {"rough": 0.42, "spec": 0.48, "bump": 0.015})
	mats["gach_them_hong_be"] = Palette._amat(2, ["#b88474", "#cc9888", "#dfad9d", "#efc2b3"], {"aux0": "#9e6f61", "course": 12.8, "rough": 0.36, "spec": 0.48, "bump": 0.022})
	mats["bong_gio_trang_kem"] = Palette._smat(11, ["#cfd2d4", "#dfe1e0", "#eeefec", "#fbfaf7"], {"rough": 0.76, "spec": 0.18, "bump": 0.018})
	mats["lung_yem_sang"] = Palette._smat(11, ["#eef2f7", "#f5f8fc", "#fafcff", "#ffffff"], {"rough": 0.30, "spec": 0.40, "bump": 0.0, "emissive": 0.35, "emit_color": Color(0.96, 0.98, 1.0)})
	mats["bang_khau_hieu_xanh"] = Palette._smat(11, ["#1e5c9e", "#2972bd", "#3888d6", "#4da0eb"], {"rough": 0.42, "spec": 0.46, "bump": 0.015})
	mats["nap_cau_dao_xanh"] = Palette._smat(26, ["#164a8a", "#2060ad", "#2c78cf", "#3e92eb"], {"rough": 0.32, "spec": 0.58, "bump": 0.01})
	mats["chai_sat_khuan"] = Palette._smat(26, ["#d2e4f2", "#e0eef8", "#eef6fc", "#fafdff"], {"rough": 0.22, "spec": 0.72, "bump": 0.01})
	mats["co_duoi_xanh_la"] = Palette._smat(11, ["#1f7a3a", "#2c964b", "#3bb05b", "#4cc96b"], {"rough": 0.64, "spec": 0.24, "bump": 0.015})
	mats["co_duoi_vang"] = Palette._smat(11, ["#c28e14", "#d9a824", "#edc436", "#fae04b"], {"rough": 0.60, "spec": 0.28, "bump": 0.015})
	mats["co_duoi_hong"] = Palette._smat(11, ["#bd4a7a", "#d46090", "#e876a4", "#f78cb8"], {"rough": 0.64, "spec": 0.24, "bump": 0.015})
	mats["co_duoi_xanh_dam"] = Palette._smat(11, ["#143d8a", "#1e50a6", "#2960bf", "#3670d6"], {"rough": 0.64, "spec": 0.24, "bump": 0.015})
	mats["co_duoi_xanh_lam"] = Palette._smat(11, ["#1d78b5", "#2f92cf", "#44aae3", "#5bc0f5"], {"rough": 0.62, "spec": 0.26, "bump": 0.015})
	mats["co_duoi_la_dam"] = Palette._smat(11, ["#14592d", "#1c733b", "#258c49", "#2fa358"], {"rough": 0.66, "spec": 0.22, "bump": 0.015})
	b.mats = mats

	# Builder kính lấy sáng trong suốt gl_compatibility/WebGL2 cho cửa sổ buồng thang Bắc (shadows = false)
	var b_glass := Builder.new()
	var mat_glass_clear := StandardMaterial3D.new()
	mat_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass_clear.albedo_color = Color(0.72, 0.85, 0.96, 0.28)
	mat_glass_clear.roughness = 0.12
	mat_glass_clear.metallic_specular = 0.88
	mat_glass_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	var glass_mats: Dictionary = {"kinh_lay_sang": mat_glass_clear}
	b_glass.mats = glass_mats

	var f_cnt := maxi(1, floors)
	var h_plinth := plinth_height
	var h_floor := floor_height
	var slab_h := 0.22
	var y_top_all := h_plinth + float(f_cnt) * h_floor

	# 1. Đế nền móng, ốp đá chẻ mặt ngoài, rãnh mương đan bê tông & bậc tam cấp quanh sân chữ U
	_build_plinth_and_steps(b, h_plinth)
	_build_outer_stone_plinth(b, h_plinth)
	_build_perimeter_drain_trench(b)

	# 2. Khối phòng học 3 tầng, sàn/dầm phân tầng & hành lang mở mặt trong lòng chữ U
	for f in f_cnt:
		var y0 := h_plinth + float(f) * h_floor
		var y_slab0 := y0 + h_floor - slab_h
		var y_slab1 := y0 + h_floor
		_build_floor_cores(b, f, f_cnt, y0, y_slab0)
		_build_floor_slabs(b, f, f_cnt, y_slab0, y_slab1)
		_build_inner_colonnade_and_openings(b, b_glass, f, f_cnt, y0, y_slab0)
		_build_outer_perimeter_facades(b, f, f_cnt, y0, y_slab0)
		if f < f_cnt - 1:
			_build_central_y_staircase(b, f, f_cnt, y0, h_floor)
			if show_stair_screens:
				_build_outer_end_staircases(b, f, f_cnt, y0, h_floor)

	_build_north_stairwell_wall_and_openings(b, b_glass, f_cnt, h_plinth, h_floor, slab_h, y_top_all)
	if show_stair_screens:
		_build_outer_stairwell_liners(b, f_cnt, h_plinth, h_floor, slab_h, y_top_all)

	# 3. Mái hắt tầng 1 quanh mặt ngoài + 2 đầu hồi Nam & diềm mái hắt lòng sân chữ U + gờ tầng 2
	var y_f1_top := h_plinth + h_floor
	_build_floor1_awnings(b, y_f1_top)
	if f_cnt >= 2:
		var y_f2_top := h_plinth + 2.0 * h_floor
		_build_floor2_cornice(b, y_f2_top)

	# 4. Hai đầu hồi Nam (gạch ốp cam + băng biển xanh) & ô cầu thang góc Nam (lam gió trắng + ban công nhô)
	_build_south_gable_facades(b, f_cnt, h_plinth, h_floor, slab_h, y_top_all)
	if show_stair_screens:
		_build_corner_stairwells(b, f_cnt, h_plinth, h_floor, y_top_all)

	# 5. Sảnh chính nhô ở tâm dãy Bắc & mái nhọn chữ A cao nổi bật
	if show_portico:
		_build_central_portico(b, b_glass, h_plinth, h_floor)
	_build_central_a_frame_gable(b, y_top_all)

	# 6. Mái chính chữ U dốc 2 chiều ngói đỏ liền mạch + đầu mái thu hồi tam giác phía Nam (bottom = true toàn bộ)
	_build_main_u_roof(b, y_top_all)

	root.add_child(b.commit("KhungToaChuUMesh", true))
	if not b_glass.tools.is_empty():
		root.add_child(b_glass.commit("KhungToaChuUGlass", false))


# =============================================================================
# Helpers hình học cơ sở (không chồng mặt z-fighting, tự động chuẩn pháp tuyến)
# =============================================================================

func _box_mm(
	b: Builder,
	key: String,
	x0: float, y0: float, z0: float,
	x1: float, y1: float, z1: float,
	lo: Color = Color.WHITE,
	hi: Color = Color.WHITE,
	bottom: bool = false
) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	var ly := minf(y0, y1)
	var hy := maxf(y0, y1)
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	if hx - lx < 0.001 or hy - ly < 0.001 or hz - lz < 0.001:
		return
	var c := Vector3(0.5 * (lx + hx), 0.5 * (ly + hy), 0.5 * (lz + hz))
	var sz := Vector3(hx - lx, hy - ly, hz - lz)
	b.box(key, Transform3D(Basis.IDENTITY, c), sz, lo, hi, bottom)


func _quad_auto(
	b: Builder,
	key: String,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	ref_dir: Vector3,
	lo: Color = Color.WHITE,
	hi: Color = Color.WHITE
) -> void:
	var n := (p1 - p0).cross(p3 - p0)
	if n.length_squared() < 1e-10:
		n = (p2 - p0).cross(p3 - p0)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	if n.dot(ref_dir) < 0.0:
		n = -n
	b.quad(key, p0, p1, p2, p3, n, lo, hi)


func _tri_auto(
	b: Builder,
	key: String,
	p0: Vector3, p1: Vector3, p2: Vector3,
	ref_dir: Vector3,
	c0: Color = Color.WHITE,
	c1: Color = Color.WHITE,
	c2: Color = Color.WHITE
) -> void:
	var n := (p1 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	if n.dot(ref_dir) < 0.0:
		n = -n
	b.tri(key, [p0, p1, p2], [n, n, n], Builder.NO_UV, [c0, c1, c2])


func _sloped_box_x(
	b: Builder,
	key: String,
	x0: float, x1: float,
	y_bot: float,
	y_top0: float, y_top1: float,
	z0: float, z1: float,
	lo: Color = Color.WHITE,
	hi: Color = Color.WHITE,
	bottom: bool = false
) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	var yt_l := y_top0 if x0 <= x1 else y_top1
	var yt_h := y_top1 if x0 <= x1 else y_top0
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	if hx - lx < 0.001 or hz - lz < 0.001 or yt_l <= y_bot + 0.002 or yt_h <= y_bot + 0.002:
		return
	_quad_auto(b, key, Vector3(lx, y_bot, lz), Vector3(lx, y_bot, hz), Vector3(lx, yt_l, hz), Vector3(lx, yt_l, lz), Vector3.LEFT, lo, hi)
	_quad_auto(b, key, Vector3(hx, y_bot, lz), Vector3(hx, y_bot, hz), Vector3(hx, yt_h, hz), Vector3(hx, yt_h, lz), Vector3.RIGHT, lo, hi)
	_quad_auto(b, key, Vector3(lx, y_bot, lz), Vector3(hx, y_bot, lz), Vector3(hx, yt_h, lz), Vector3(lx, yt_l, lz), Vector3.FORWARD, lo, hi)
	_quad_auto(b, key, Vector3(lx, y_bot, hz), Vector3(hx, y_bot, hz), Vector3(hx, yt_h, hz), Vector3(lx, yt_l, hz), Vector3.BACK, lo, hi)
	var n_top := Vector3(yt_l - yt_h, hx - lx, 0.0).normalized()
	_quad_auto(b, key, Vector3(lx, yt_l, lz), Vector3(hx, yt_h, lz), Vector3(hx, yt_h, hz), Vector3(lx, yt_l, hz), n_top, hi, hi)
	if bottom:
		_quad_auto(b, key, Vector3(lx, y_bot, lz), Vector3(hx, y_bot, lz), Vector3(hx, y_bot, hz), Vector3(lx, y_bot, hz), Vector3.DOWN, lo, lo)


func _aframe_roof_cap_y(x: float, y_top_all: float) -> float:
	var x_half := 4.52
	var y_eave := y_top_all - 0.62
	var y_peak := y_top_all + 3.43
	return y_eave + (x_half - absf(x)) / x_half * (y_peak - y_eave) - 0.02


# =============================================================================
# 1. Đế nền móng & hệ bậc tam cấp
# =============================================================================

func _build_plinth_and_steps(b: Builder, hp: float) -> void:
	var lo_p := Color(0.76, 0.74, 0.78)
	var hi_p := Color(0.96, 0.95, 0.96)
	var floor_cap := 0.05

	# Khối đế chữ U tách gọn quanh hốc bậc thềm cửa xếp sau Bắc [-1.45 .. 1.45, Z_MIN .. -14.42] (0% chồng mặt)
	_box_mm(b, "bac_tam_cap", X_MIN, 0.0, Z_MIN, X_W_CORR_END, hp - floor_cap, Z_MAX, lo_p, hi_p, true)
	_box_mm(b, "bac_tam_cap", X_W_CORR_END, 0.0, Z_MIN, -1.45, hp - floor_cap, Z_N_CORR_END, lo_p, hi_p, true)
	_box_mm(b, "bac_tam_cap", 1.45, 0.0, Z_MIN, X_E_CORR_START, hp - floor_cap, Z_N_CORR_END, lo_p, hi_p, true)
	_box_mm(b, "bac_tam_cap", -1.45, 0.0, -14.42, 1.45, hp - floor_cap, Z_N_CORR_END, lo_p, hi_p, true)
	_box_mm(b, "bac_tam_cap", X_E_CORR_START, 0.0, Z_MIN, X_MAX, hp - floor_cap, Z_MAX, lo_p, hi_p, true)

	# Mặt lát nền hành lang & sảnh Tầng 1 bằng gạch men vuông 40x40cm kem sáng (tách riêng sảnh thang chữ Y gach_lat_sanh_kem, 0% Z-fighting)
	var lo_fl := Color(0.98, 0.96, 0.93)
	var lo_sanh_toi := Color(0.52, 0.51, 0.50)
	_box_mm(b, "gach_hanh_lang_kem", X_MIN, hp - floor_cap, Z_MIN, X_W_CORR_END, hp, Z_MAX, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", X_W_CORR_END, hp - floor_cap, Z_MIN, -3.18, hp, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.18, hp - floor_cap, Z_MIN, X_E_CORR_START, hp, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", -3.18, hp - floor_cap, Z_MIN, -1.48, hp, -14.42, lo_sanh_toi, lo_sanh_toi, false)
	_box_mm(b, "gach_hanh_lang_kem", -1.48, hp - floor_cap, Z_MIN, -1.45, hp, -14.42, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 1.45, hp - floor_cap, Z_MIN, 1.48, hp, -14.42, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 1.48, hp - floor_cap, Z_MIN, 3.18, hp, -14.42, lo_sanh_toi, lo_sanh_toi, false)
	_box_mm(b, "gach_sanh_chinh_60", -3.18, hp - floor_cap, Z_N_ROOM_END, 3.18, hp, Z_N_CORR_END, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "gach_lat_sanh_kem", -3.18, hp - floor_cap, -14.42, -1.48, hp, Z_N_ROOM_END, lo_sanh_toi, lo_sanh_toi, false)
	_box_mm(b, "gach_lat_sanh_kem", -1.48, hp - floor_cap, -14.42, 1.48, hp, Z_N_ROOM_END, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	_box_mm(b, "gach_lat_sanh_kem", 1.48, hp - floor_cap, -14.42, 3.18, hp, Z_N_ROOM_END, lo_sanh_toi, lo_sanh_toi, false)
	_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, hp - floor_cap, Z_MIN, X_MAX, hp, Z_MAX, lo_fl, Color.WHITE, false)

	# Hốc bậc thềm cửa xếp sau Bắc ra lối nhà xe (Góc 07: s038, s039)
	_box_mm(b, "bac_tam_cap", -1.45, 0.0, -14.58, 1.45, 0.30, -14.42, lo_p, hi_p, false)
	_box_mm(b, "bac_tam_cap", -1.45, 0.0, Z_MIN, 1.45, 0.16, -14.58, lo_p, hi_p, false)
	_box_mm(b, "bac_tam_cap", -1.45, 0.0, -15.14, 1.45, 0.08, Z_MIN, lo_p, hi_p, false)

	# Bậc tam cấp 3 bậc dọc mép trong lòng sân chữ U ốp đá mài 2 tông có mũi bậc đua 1.6cm (bottom = true, 0% Z-fighting, Góc 08: f01366)
	var n_steps := 3
	var total_run := 0.48
	var tr_h := 0.032
	var tr_ov := 0.016
	var lo_rs := Color(0.80, 0.79, 0.81)
	var hi_rs := Color(0.95, 0.94, 0.94)
	var lo_tm := Color(0.92, 0.89, 0.84)
	var lo_tm_do := Color(0.94, 0.88, 0.82)
	var hi_tm_do := Color(1.0, 0.94, 0.88)
	for s in n_steps:
		var y_s1 := hp * float(n_steps - s) / float(n_steps)
		var y_s0 := 0.0 if s == n_steps - 1 else hp * float(n_steps - 1 - s) / float(n_steps)
		var d0 := total_run * float(s) / float(n_steps)
		var d1 := total_run * float(s + 1) / float(n_steps)
		var left_end := -3.05 if show_portico else 0.0
		var right_start := 3.05 if show_portico else 0.0
		# IMG_5524: flat pink tiles under the two fixed bench bays west of the north portico.
		# Stairs remain in the western access bay, not continuously below the benches.
		var west_access_end := -11.95 if show_portico else left_end

		# Thân cổ bậc ốp liền đá mài vàng/đỏ khớp mặt bậc phía trên có bóng Contact AO (Góc 08 Action 2)
		var lo_rv := Color(0.78, 0.74, 0.68)
		var hi_rv := Color(0.90, 0.86, 0.80)
		var zn_r0 := Z_N_CORR_END + d0
		var zn_r1 := Z_N_CORR_END + d1
		var xw_n0 := X_W_CORR_END + d0
		var xe_n1 := X_E_CORR_START - d0
		_box_mm(b, "da_mai_vang", xw_n0, y_s0, zn_r0, -15.83, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		_box_mm(b, "da_mai_do", -15.83, y_s0, zn_r0, -12.77, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		_box_mm(b, "da_mai_vang", -12.77, y_s0, zn_r0, west_access_end, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		_box_mm(b, "da_mai_vang", right_start, y_s0, zn_r0, 12.77, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		_box_mm(b, "da_mai_do", 12.77, y_s0, zn_r0, 15.93, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		_box_mm(b, "da_mai_vang", 15.93, y_s0, zn_r0, xe_n1, y_s1 - tr_h, zn_r1, lo_rv, hi_rv, false)
		# IMG_5529 + scan f480: no steps under the longitudinal west railing.
		# Retain the perpendicular north access steps and the east and south stairs.
		_box_mm(b, "da_mai_vang", X_E_CORR_START - d1, y_s0, zn_r1, X_E_CORR_START - d0, y_s1 - tr_h, (10.86 if show_stair_screens else Z_MAX), lo_rv, hi_rv, false)

		# Mặt bậc đá mài dày 3.2cm đua mũi +1.6cm (xen thảm đỏ da_mai_do ở 2 lối lên góc Bắc [-15.83..-12.77] & [12.77..15.93], disjoint 100%)
		var zn_t0 := Z_N_CORR_END + d0
		var zn_t1 := Z_N_CORR_END + d1 + tr_ov
		_box_mm(b, "da_mai_vang", xw_n0, y_s1 - tr_h, zn_t0, -15.83, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", -15.83, y_s1 - tr_h, zn_t0, -12.77, y_s1, zn_t1, lo_tm_do, hi_tm_do, true)
		_box_mm(b, "da_mai_vang", -12.77, y_s1 - tr_h, zn_t0, west_access_end, y_s1, zn_t1, lo_tm, Color.WHITE, true)

		_box_mm(b, "da_mai_vang", right_start, y_s1 - tr_h, zn_t0, 12.77, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", 12.77, y_s1 - tr_h, zn_t0, 15.93, y_s1, zn_t1, lo_tm_do, hi_tm_do, true)
		_box_mm(b, "da_mai_vang", 15.93, y_s1 - tr_h, zn_t0, xe_n1, y_s1, zn_t1, lo_tm, Color.WHITE, true)


		_box_mm(b, "da_mai_vang", X_E_CORR_START - d1 - tr_ov, y_s1 - tr_h, zn_t1, X_E_CORR_START - d0, y_s1, (10.86 if show_stair_screens else Z_MAX), lo_tm, Color.WHITE, true)

	# Bậc tam cấp ở 2 đầu hành lang phía Nam (z = +14.75) ốp đá mài 2 tông Vàng - Đỏ - Vàng cả mặt bậc & cổ bậc
	var lo_rs_s := Color(0.78, 0.74, 0.68)
	var hi_rs_s := Color(0.90, 0.86, 0.80)
	for s in n_steps:
		var y_s1 := hp * float(n_steps - s) / float(n_steps)
		var y_s0 := 0.0 if s == n_steps - 1 else hp * float(n_steps - 1 - s) / float(n_steps)
		var d0 := 0.45 * float(s) / float(n_steps)
		var d1 := 0.45 * float(s + 1) / float(n_steps)
		_box_mm(b, "da_mai_vang", X_W_ROOM_END, y_s0, Z_MAX + d0, X_W_ROOM_END + 0.42, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_do", X_W_ROOM_END + 0.42, y_s0, Z_MAX + d0, X_W_CORR_END - 0.42, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_vang", X_W_CORR_END - 0.42, y_s0, Z_MAX + d0, X_W_CORR_END, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_vang", X_W_ROOM_END, y_s1 - tr_h, Z_MAX + d0, X_W_ROOM_END + 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", X_W_ROOM_END + 0.42, y_s1 - tr_h, Z_MAX + d0, X_W_CORR_END - 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm_do, hi_tm_do, true)
		_box_mm(b, "da_mai_vang", X_W_CORR_END - 0.42, y_s1 - tr_h, Z_MAX + d0, X_W_CORR_END, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)

		_box_mm(b, "da_mai_vang", X_E_CORR_START, y_s0, Z_MAX + d0, X_E_CORR_START + 0.42, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_do", X_E_CORR_START + 0.42, y_s0, Z_MAX + d0, X_E_ROOM_START - 0.42, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_vang", X_E_ROOM_START - 0.42, y_s0, Z_MAX + d0, X_E_ROOM_START, y_s1 - tr_h, Z_MAX + d1, lo_rs_s, hi_rs_s, false)
		_box_mm(b, "da_mai_vang", X_E_CORR_START, y_s1 - tr_h, Z_MAX + d0, X_E_CORR_START + 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", X_E_CORR_START + 0.42, y_s1 - tr_h, Z_MAX + d0, X_E_ROOM_START - 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm_do, hi_tm_do, true)
		_box_mm(b, "da_mai_vang", X_E_ROOM_START - 0.42, y_s1 - tr_h, Z_MAX + d0, X_E_ROOM_START, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)


func _build_stone_plinth_seg_z(b: Builder, z0: float, z1: float, x_wall: float, dir_x: float, hp: float) -> void:
	if z1 - z0 < 0.02:
		return
	var t_pl := 0.052
	var x_out := x_wall + dir_x * t_pl
	var y_st := hp - 0.030
	var y_cap := hp + 0.032
	var lo_bv := Color(0.88, 0.84, 0.78)
	var hi_bv := Color(1.0, 0.96, 0.90)
	_box_mm(b, "da_che_chan_tuong", minf(x_wall, x_out), 0.0, z0, maxf(x_wall, x_out), y_st, z1, Color(0.86, 0.87, 0.90), Color.WHITE, false)
	var x_bevel := x_wall + dir_x * (t_pl + 0.004)
	_quad_auto(
		b, "seno_kem_hong",
		Vector3(x_bevel, y_st, z0),
		Vector3(x_bevel, y_st, z1),
		Vector3(x_wall, y_cap, z1),
		Vector3(x_wall, y_cap, z0),
		Vector3(dir_x, 1.0, 0.0).normalized(),
		lo_bv, hi_bv
	)
	_tri_auto(b, "seno_kem_hong", Vector3(x_wall, y_st, z0), Vector3(x_bevel, y_st, z0), Vector3(x_wall, y_cap, z0), Vector3.FORWARD, lo_bv, lo_bv, hi_bv)
	_tri_auto(b, "seno_kem_hong", Vector3(x_wall, y_st, z1), Vector3(x_wall, y_cap, z1), Vector3(x_bevel, y_st, z1), Vector3.BACK, lo_bv, hi_bv, lo_bv)


func _build_stone_plinth_seg_x(b: Builder, x0: float, x1: float, z_wall: float, dir_z: float, hp: float) -> void:
	if x1 - x0 < 0.02:
		return
	var t_pl := 0.052
	var z_out := z_wall + dir_z * t_pl
	var y_st := hp - 0.030
	var y_cap := hp + 0.032
	var lo_bv := Color(0.88, 0.84, 0.78)
	var hi_bv := Color(1.0, 0.96, 0.90)
	_box_mm(b, "da_che_chan_tuong", x0, 0.0, minf(z_wall, z_out), x1, y_st, maxf(z_wall, z_out), Color(0.86, 0.87, 0.90), Color.WHITE, false)
	var z_bevel := z_wall + dir_z * (t_pl + 0.004)
	_quad_auto(
		b, "seno_kem_hong",
		Vector3(x0, y_st, z_bevel),
		Vector3(x1, y_st, z_bevel),
		Vector3(x1, y_cap, z_wall),
		Vector3(x0, y_cap, z_wall),
		Vector3(0.0, 1.0, dir_z).normalized(),
		lo_bv, hi_bv
	)
	_tri_auto(b, "seno_kem_hong", Vector3(x0, y_st, z_wall), Vector3(x0, y_st, z_bevel), Vector3(x0, y_cap, z_wall), Vector3.LEFT, lo_bv, lo_bv, hi_bv)
	_tri_auto(b, "seno_kem_hong", Vector3(x1, y_st, z_wall), Vector3(x1, y_cap, z_wall), Vector3(x1, y_st, z_bevel), Vector3.RIGHT, lo_bv, hi_bv, lo_bv)


func _build_outer_stone_plinth(b: Builder, hp: float) -> void:
	var t_pl := 0.052
	if show_stair_screens:
		_build_stone_plinth_seg_z(b, Z_MIN - t_pl, 10.86, X_MIN, -1.0, hp)
		_build_stone_plinth_seg_z(b, 14.04, Z_MAX, X_MIN, -1.0, hp)
		_build_stone_plinth_seg_z(b, Z_MIN - t_pl, 10.86, X_MAX, 1.0, hp)
		_build_stone_plinth_seg_z(b, 14.04, Z_MAX, X_MAX, 1.0, hp)
	else:
		_build_stone_plinth_seg_z(b, Z_MIN - t_pl, Z_MAX, X_MIN, -1.0, hp)
		_build_stone_plinth_seg_z(b, Z_MIN - t_pl, Z_MAX, X_MAX, 1.0, hp)
	_build_stone_plinth_seg_x(b, X_MIN, -3.46, Z_MIN, -1.0, hp)
	_build_stone_plinth_seg_x(b, 3.46, X_MAX, Z_MIN, -1.0, hp)


func _build_trench_run_z(b: Builder, z0: float, z1: float, x_wall: float, dir_x: float, cap_start: bool = false, cap_end: bool = false) -> void:
	if z1 - z0 < 0.12:
		return
	var xa0 := minf(x_wall + dir_x * 0.052, x_wall + dir_x * 0.160)
	var xa1 := maxf(x_wall + dir_x * 0.052, x_wall + dir_x * 0.160)
	var xb0 := minf(x_wall + dir_x * 0.160, x_wall + dir_x * 0.585)
	var xb1 := maxf(x_wall + dir_x * 0.160, x_wall + dir_x * 0.585)
	var xc0 := minf(x_wall + dir_x * 0.585, x_wall + dir_x * 0.660)
	var xc1 := maxf(x_wall + dir_x * 0.585, x_wall + dir_x * 0.660)
	var x_all0 := minf(xa0, xc1)
	var x_all1 := maxf(xa0, xc1)
	_box_mm(b, "xi_mang_xam", xa0, 0.0, z0, xa1, 0.078, z1, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "hoc_toi_thang", xb0, 0.029, z0, xb1, 0.044, z1, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "bo_via_da", xc0, 0.0, z0, xc1, 0.080, z1, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	if cap_start:
		_box_mm(b, "bo_via_da", x_all0, 0.0, z0 - 0.055, x_all1, 0.080, z0, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	if cap_end:
		_box_mm(b, "bo_via_da", x_all0, 0.0, z1, x_all1, 0.080, z1 + 0.055, Color(0.84, 0.84, 0.86), Color.WHITE, false)

	var xs0 := minf(x_wall + dir_x * 0.165, x_wall + dir_x * 0.580)
	var xs1 := maxf(x_wall + dir_x * 0.165, x_wall + dir_x * 0.580)
	var xm0 := 0.5 * (xs0 + xs1) - 0.080
	var xm1 := 0.5 * (xs0 + xs1) + 0.080
	var span := z1 - z0
	var n_sl := maxi(1, int(roundf(span / 0.58)))
	var step_z := span / float(n_sl)
	for k in n_sl:
		var sa := z0 + float(k) * step_z + 0.010
		var sb := z0 + float(k + 1) * step_z - 0.010
		var sa_in := (sa + 0.024) if k > 0 else sa
		var sb_in := (sb - 0.024) if k < n_sl - 1 else sb
		_box_mm(b, "tam_dan_muong", xs0, 0.044, sa_in, xs1, 0.076, sb_in, Color(0.88, 0.86, 0.84), Color.WHITE, true)
		if k > 0:
			_box_mm(b, "tam_dan_muong", xs0, 0.044, sa, xm0, 0.076, sa_in, Color(0.88, 0.86, 0.84), Color.WHITE, true)
			_box_mm(b, "tam_dan_muong", xm1, 0.044, sa, xs1, 0.076, sa_in, Color(0.88, 0.86, 0.84), Color.WHITE, true)
		if k < n_sl - 1:
			_box_mm(b, "tam_dan_muong", xs0, 0.044, sb_in, xm0, 0.076, sb, Color(0.88, 0.86, 0.84), Color.WHITE, true)
			_box_mm(b, "tam_dan_muong", xm1, 0.044, sb_in, xs1, 0.076, sb, Color(0.88, 0.86, 0.84), Color.WHITE, true)


func _build_trench_run_x(b: Builder, x0: float, x1: float, z_wall: float, dir_z: float, cap_start: bool = false, cap_end: bool = false) -> void:
	if x1 - x0 < 0.12:
		return
	var za0 := minf(z_wall + dir_z * 0.052, z_wall + dir_z * 0.160)
	var za1 := maxf(z_wall + dir_z * 0.052, z_wall + dir_z * 0.160)
	var zb0 := minf(z_wall + dir_z * 0.160, z_wall + dir_z * 0.585)
	var zb1 := maxf(z_wall + dir_z * 0.160, z_wall + dir_z * 0.585)
	var zc0 := minf(z_wall + dir_z * 0.585, z_wall + dir_z * 0.660)
	var zc1 := maxf(z_wall + dir_z * 0.585, z_wall + dir_z * 0.660)
	var z_all0 := minf(za0, zc1)
	var z_all1 := maxf(za0, zc1)
	_box_mm(b, "xi_mang_xam", x0, 0.0, za0, x1, 0.078, za1, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "hoc_toi_thang", x0, 0.029, zb0, x1, 0.044, zb1, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "bo_via_da", x0, 0.0, zc0, x1, 0.080, zc1, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	if cap_start:
		_box_mm(b, "bo_via_da", x0 - 0.055, 0.0, z_all0, x0, 0.080, z_all1, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	if cap_end:
		_box_mm(b, "bo_via_da", x1, 0.0, z_all0, x1 + 0.055, 0.080, z_all1, Color(0.84, 0.84, 0.86), Color.WHITE, false)

	var zs0 := minf(z_wall + dir_z * 0.165, z_wall + dir_z * 0.580)
	var zs1 := maxf(z_wall + dir_z * 0.165, z_wall + dir_z * 0.580)
	var zm0 := 0.5 * (zs0 + zs1) - 0.080
	var zm1 := 0.5 * (zs0 + zs1) + 0.080
	var span := x1 - x0
	var n_sl := maxi(1, int(roundf(span / 0.58)))
	var step_x := span / float(n_sl)
	for k in n_sl:
		var sa := x0 + float(k) * step_x + 0.010
		var sb := x0 + float(k + 1) * step_x - 0.010
		var sa_in := (sa + 0.024) if k > 0 else sa
		var sb_in := (sb - 0.024) if k < n_sl - 1 else sb
		_box_mm(b, "tam_dan_muong", sa_in, 0.044, zs0, sb_in, 0.076, zs1, Color(0.88, 0.86, 0.84), Color.WHITE, true)
		if k > 0:
			_box_mm(b, "tam_dan_muong", sa, 0.044, zs0, sa_in, 0.076, zm0, Color(0.88, 0.86, 0.84), Color.WHITE, true)
			_box_mm(b, "tam_dan_muong", sa, 0.044, zm1, sa_in, 0.076, zs1, Color(0.88, 0.86, 0.84), Color.WHITE, true)
		if k < n_sl - 1:
			_box_mm(b, "tam_dan_muong", sb_in, 0.044, zs0, sb, 0.076, zm0, Color(0.88, 0.86, 0.84), Color.WHITE, true)
			_box_mm(b, "tam_dan_muong", sb_in, 0.044, zm1, sb, 0.076, zs1, Color(0.88, 0.86, 0.84), Color.WHITE, true)


func _build_trench_corner_l(b: Builder, x_wall: float, dir_x: float, z_wall: float, dir_z: float) -> void:
	# Ô góc chữ L [0.052..0.660] x [0.052..0.660] bo kín 2 cạnh ngoài + đáy tối + tấm đan góc vuông (0% giao chồng đoạn thẳng)
	var x05 := x_wall + dir_x * 0.052
	var x16 := x_wall + dir_x * 0.160
	var x58 := x_wall + dir_x * 0.585
	var x66 := x_wall + dir_x * 0.660
	var z05 := z_wall + dir_z * 0.052
	var z16 := z_wall + dir_z * 0.160
	var z58 := z_wall + dir_z * 0.585
	var z66 := z_wall + dir_z * 0.660
	_box_mm(b, "xi_mang_xam", minf(x05, x16), 0.0, minf(z05, z16), maxf(x05, x16), 0.078, maxf(z05, z16), Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "hoc_toi_thang", minf(x05, x58), 0.029, minf(z16, z58), maxf(x05, x58), 0.044, maxf(z16, z58), Color.WHITE, Color.WHITE, false)
	_box_mm(b, "hoc_toi_thang", minf(x16, x58), 0.029, minf(z05, z16), maxf(x16, x58), 0.044, maxf(z05, z16), Color.WHITE, Color.WHITE, false)
	_box_mm(b, "bo_via_da", minf(x58, x66), 0.0, minf(z05, z66), maxf(x58, x66), 0.080, maxf(z05, z66), Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "bo_via_da", minf(x05, x58), 0.0, minf(z58, z66), maxf(x05, x58), 0.080, maxf(z58, z66), Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(
		b, "tam_dan_muong",
		minf(x_wall + dir_x * 0.165, x_wall + dir_x * 0.580), 0.044, minf(z_wall + dir_z * 0.165, z_wall + dir_z * 0.580),
		maxf(x_wall + dir_x * 0.165, x_wall + dir_x * 0.580), 0.076, maxf(z_wall + dir_z * 0.165, z_wall + dir_z * 0.580),
		Color(0.88, 0.86, 0.84), Color.WHITE, true
	)


func _build_perimeter_drain_trench(b: Builder) -> void:
	# 4 góc chữ L ngoài cùng (TB, ĐB, TN, ĐN) khép kín 0% giao đè
	_build_trench_corner_l(b, X_MIN, -1.0, Z_MIN, -1.0)
	_build_trench_corner_l(b, X_MAX, 1.0, Z_MIN, -1.0)
	_build_trench_corner_l(b, X_MIN, -1.0, Z_MAX, 1.0)
	_build_trench_corner_l(b, X_MAX, 1.0, Z_MAX, 1.0)

	# Hai cánh Tây & Đông (khóa kín đầu dừng quanh bậc thềm cửa xếp SW/SE tại Z = 10.86 & 14.04)
	if show_stair_screens:
		_build_trench_run_z(b, Z_MIN - 0.052, 10.86, X_MIN, -1.0, false, true)
		_build_trench_run_z(b, 14.04, Z_MAX + 0.052, X_MIN, -1.0, true, false)
		_build_trench_run_z(b, Z_MIN - 0.052, 10.86, X_MAX, 1.0, false, true)
		_build_trench_run_z(b, 14.04, Z_MAX + 0.052, X_MAX, 1.0, true, false)
	else:
		_build_trench_run_z(b, Z_MIN - 0.052, Z_MAX + 0.052, X_MIN, -1.0, false, false)
		_build_trench_run_z(b, Z_MIN - 0.052, Z_MAX + 0.052, X_MAX, 1.0, false, false)

	# 2 đầu hồi Nam (khóa kín đầu trong giáp tam cấp hành lang Nam, Góc 12)
	_build_trench_run_x(b, X_MIN - 0.052, X_W_ROOM_END - 0.06, Z_MAX, 1.0, false, true)
	_build_trench_run_x(b, X_E_ROOM_START + 0.06, X_MAX + 0.052, Z_MAX, 1.0, true, false)

	# Mặt Bắc hai bên + ngoặt chữ U khép kín bọc quanh khối hiên cầu thang Bắc + thềm bê tông lấp kín khe cỏ (Góc 13: s038)
	_build_trench_run_x(b, X_MIN - 0.052, -4.14, Z_MIN, -1.0, false, false)
	_build_trench_run_x(b, 4.14, X_MAX + 0.052, Z_MIN, -1.0, false, false)
	_build_trench_run_z(b, -15.902, Z_MIN - 0.052, -3.48, -1.0, false, false)
	_build_trench_run_z(b, -15.902, Z_MIN - 0.052, 3.48, 1.0, false, false)
	_build_trench_run_x(b, -4.14, 4.14, -15.85, -1.0, true, true)
	_box_mm(b, "xi_mang_xam", -4.14, 0.0, Z_MIN - 0.052, -3.46, 0.078, Z_MIN, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "xi_mang_xam", 3.46, 0.0, Z_MIN - 0.052, 4.14, 0.078, Z_MIN, Color(0.84, 0.84, 0.86), Color.WHITE, false)
	_box_mm(b, "xi_mang_xam", -3.532, 0.0, -15.902, 3.532, 0.048, Z_MIN, Color(0.85, 0.85, 0.87), Color.WHITE, false)


# =============================================================================
# 2. Khối phòng học, sàn phân tầng & hệ hành lang mở mặt trong chữ U
# =============================================================================

func _build_floor_cores(b: Builder, f: int, f_cnt: int, y0: float, y1: float) -> void:
	var lo_w := Color(0.93, 0.92, 0.90) if f == 0 else Color(0.95, 0.94, 0.92)
	var hi_w := Color.WHITE
	var lo_stair_in := Color(0.91, 0.89, 0.84)
	var hi_stair_in := Color(1.0, 0.99, 0.95)
	var lo_stair_f0 := Color(0.52, 0.51, 0.50)
	var lo_part := lo_stair_in if f > 0 else lo_stair_f0
	var hi_part := hi_stair_in if f > 0 else lo_stair_f0

	# Dãy Bắc: khoét rỗng buồng thang trung tâm X in [-3.18 .. +3.18], Z in [-14.42 .. -6.55] suốt 3 tầng
	# Tường Bắc buồng thang [-3.38 .. +3.38] để mở thật cho _build_north_stairwell_wall_and_openings dựng ô cửa 3 tầng
	_box_mm(b, "tuong_kem", X_W_ROOM_END, y0, Z_MIN, -3.38, y1, Z_N_ROOM_END, lo_w, hi_w, false)
	_box_mm(b, "tuong_kem", 3.38, y0, Z_MIN, X_E_ROOM_START, y1, Z_N_ROOM_END, lo_w, hi_w, false)
	var g_zn := Z_N_ROOM_END - 0.30
	var z_side_end := g_zn if f > 0 else Z_N_ROOM_END
	# Hai vách ngăn buồng thang trái/phải sơn vàng kem ấm nắng trong nhà (Tầng 1 AO tối 0.52 sau cửa xếp)
	_box_mm(b, "tuong_kem", -3.38, y0, -14.42, -3.18, y1, z_side_end, lo_part, hi_part, false)
	_box_mm(b, "tuong_kem", 3.18, y0, -14.42, 3.38, y1, z_side_end, lo_part, hi_part, false)

	if f == 0:
		# Tầng 1: mở cổng đại sảnh rộng X in [-3.12 .. +3.12] tại Z = -6.55 (chỉ còn 2 má hẹp 0.06u)
		var g_yh := minf(y0 + 2.65, y1)
		_box_mm(b, "tuong_kem", -3.18, y0, g_zn, -3.12, y1, Z_N_ROOM_END, lo_part, hi_part, false)
		_box_mm(b, "tuong_kem", 3.12, y0, g_zn, 3.18, y1, Z_N_ROOM_END, lo_part, hi_part, false)
		if y1 > g_yh:
			_box_mm(b, "tuong_kem", -3.18, g_yh, g_zn, 3.18, y1, Z_N_ROOM_END, lo_w, hi_w, true)
	else:
		# Tầng 2 & 3: mở thông hoàn toàn buồng thang X in [-3.174 .. +3.174] tại Z = -6.55 với trụ trắng & dầm lanh-tô ngang
		var g_yh_open := y1 - 0.36
		var lo_pil := Color(0.90, 0.91, 0.94)
		_box_mm(b, "cot_trang", -3.38, y0, g_zn, -3.174, g_yh_open, Z_N_ROOM_END, lo_pil, Color.WHITE, false)
		_box_mm(b, "cot_trang", 3.174, y0, g_zn, 3.38, g_yh_open, Z_N_ROOM_END, lo_pil, Color.WHITE, false)
		_box_mm(b, "cot_trang", -3.38, g_yh_open, g_zn - 0.015, 3.38, g_yh_open + 0.04, Z_N_ROOM_END + 0.015, Color(0.88, 0.90, 0.94), Color.WHITE, true)
		_box_mm(b, "tuong_kem", -3.38, g_yh_open + 0.04, g_zn, 3.38, y1, Z_N_ROOM_END, lo_w, hi_w, true)

	if f == 0:
		# Viền tường bịt kín mép sàn tầng 1 mặt Bắc (tách 2 bên buồng thang, cao đủ 0.22u dưới mái tôn) & Tây/Đông
		var z_rim_end := 10.548 if show_stair_screens else (Z_MAX - 0.002)
		_box_mm(b, "tuong_kem", X_MIN, y1, Z_MIN, -3.38, y1 + 0.22, Z_MIN + 0.052, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", 3.38, y1, Z_MIN, X_MAX, y1 + 0.22, Z_MIN + 0.052, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", X_MIN, y1, Z_MIN + 0.048, X_MIN + 0.052, y1 + 0.06, z_rim_end, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", X_MAX - 0.052, y1, Z_MIN + 0.048, X_MAX, y1 + 0.06, z_rim_end, lo_w, hi_w, false)

	# 2 cánh Tây & Đông đối xứng gương hoàn toàn khi show_stair_screens == true
	var side_wings: Array = [
		[X_MIN, X_W_ROOM_END, -1.0],
		[X_E_ROOM_START, X_MAX, 1.0],
	]
	for sw: Array in side_wings:
		var wx0: float = sw[0]
		var wx1: float = sw[1]
		var w_side: float = sw[2]
		var x_out := X_MIN if w_side < 0.0 else X_MAX
		var x_in_edge := X_W_ROOM_END if w_side < 0.0 else X_E_ROOM_START
		if show_stair_screens:
			# Khối phòng học phía Bắc vách ngăn (Z <= 10.68) & đầu hồi Nam (Z >= 14.35)
			_box_mm(b, "tuong_kem", wx0, y0, Z_MIN, wx1, y1, 10.68, lo_w, hi_w, false)
			_box_mm(b, "tuong_kem", wx0, y0, 14.35, wx1, y1, Z_MAX, lo_w, hi_w, false)

			# Tường hành lang buồng thang dày 0.30u phẳng mặt với tường lớp học: Tây [-19.25..-18.95], Đông [+19.05..+19.35]
			var x_cw_in := x_in_edge + w_side * 0.30
			var x_cw_lo := minf(x_in_edge, x_cw_in)
			var x_cw_hi := maxf(x_in_edge, x_cw_in)
			var c_door_top := minf(y0 + 2.52, y1)
			if f == 0:
				# Tầng 1: giữ nguyên vách ngăn 2 bên + lanh-tô trên cửa + khung cửa xếp
				_box_mm(b, "tuong_kem", x_cw_lo, y0, 10.68, x_cw_hi, y1, 11.15, lo_w, hi_w, false)
				_box_mm(b, "tuong_kem", x_cw_lo, y0, 13.80, x_cw_hi, y1, 14.35, lo_w, hi_w, false)
				if y1 > c_door_top:
					_box_mm(b, "tuong_kem", x_cw_lo, c_door_top, 11.15, x_cw_hi, y1, 13.80, lo_w, hi_w, true)
				_build_stairwell_corridor_gate_x(b, x_in_edge, w_side, y0)
			else:
				# Tầng 2 & 3: BỎ HOÀN TOÀN vách ngăn Z in [10.68 .. 13.80] -> mở sảnh rộng 4.0 m
				_box_mm(b, "cot_trang", x_cw_lo, y1 - 0.32, 10.68, x_cw_hi, y1, 13.80, Color(0.88, 0.90, 0.93), Color.WHITE, true)
				_box_mm(b, "tuong_kem", x_cw_lo, y0, 13.80, x_cw_hi, y1, 14.35, lo_w, hi_w, false)
				_box_mm(b, "cot_trang", x_cw_lo + 0.004, y0, 13.79, x_cw_hi - 0.004, y1, 13.80, Color(0.88, 0.90, 0.93), Color.WHITE, false)

			# Vách ngoài buồng thang dày 0.40u quanh cửa xếp Tầng 1 & lưới bông gió 3x6 Tầng 2-3
			var x_ew_in := x_out - w_side * 0.40
			var x_ew_lo := minf(x_out, x_ew_in)
			var x_ew_hi := maxf(x_out, x_ew_in)
			if f == 0:
				var g_z0 := 11.05
				var g_z1 := 13.85
				var g_y_top := plinth_height + 2.58
				_box_mm(b, "tuong_kem", x_ew_lo, y0, 10.68, x_ew_hi, y1, g_z0, lo_w, hi_w, false)
				_box_mm(b, "tuong_kem", x_ew_lo, y0, g_z1, x_ew_hi, y1, 14.35, lo_w, hi_w, false)
				if y1 > g_y_top:
					_box_mm(b, "tuong_kem", x_ew_lo, g_y_top, g_z0, x_ew_hi, y1, g_z1, lo_w, hi_w, true)
				if y0 < plinth_height:
					_box_mm(b, "tuong_kem", x_ew_lo, y0, g_z0, x_ew_hi, minf(plinth_height, y1), g_z1, lo_w, hi_w, false)
			else:
				var s_z1 := 14.28
				var s_y0 := plinth_height + floor_height + 1.02
				var s_y1 := plinth_height + float(f_cnt) * floor_height - 0.22
				_box_mm(b, "tuong_kem", x_ew_lo, y0, s_z1, x_ew_hi, y1, 14.35, lo_w, hi_w, false)
				if y0 < s_y0:
					_box_mm(b, "tuong_kem", x_ew_lo, y0, 10.68, x_ew_hi, minf(s_y0, y1), s_z1, lo_w, hi_w, false)
				if y1 > s_y1:
					_box_mm(b, "tuong_kem", x_ew_lo, maxf(s_y1, y0), 10.68, x_ew_hi, y1, s_z1, lo_w, hi_w, true)
		else:
			_box_mm(b, "tuong_kem", wx0, y0, Z_MIN, wx1, y1, Z_MAX, lo_w, hi_w, false)
		if (f == 0 or f == 1) and f < f_cnt - 1 and show_stair_screens:
			var x_brick_end := -23.62 if w_side < 0.0 else 23.62
			_box_mm(b, "tuong_kem", minf(x_out, x_brick_end), y1, Z_MAX - 0.02, maxf(x_out, x_brick_end), y1 + 0.22, Z_MAX, lo_w, hi_w, false)
			var x_skin_in := x_out - w_side * 0.02
			if f == 0:
				_box_mm(b, "tuong_kem", minf(x_skin_in, x_out), y1, 10.55, maxf(x_skin_in, x_out), y1 + 0.22, Z_MAX - 0.02, lo_w, hi_w, false)
			else:
				_box_mm(b, "tuong_kem", minf(x_skin_in, x_out), y1, 10.55, maxf(x_skin_in, x_out), y1 + 0.22, 10.68, lo_w, hi_w, false)
				_box_mm(b, "tuong_kem", minf(x_skin_in, x_out), y1, 14.28, maxf(x_skin_in, x_out), y1 + 0.22, Z_MAX - 0.02, lo_w, hi_w, false)


func _build_stairwell_corridor_gate_x(b: Builder, x_in_edge: float, w_side: float, y0: float) -> void:
	# Cửa sắt xếp hành lang Tầng 1 vào 2 buồng thang biên SW/SE lùi hốc 12cm + xếp gọn ~30% [12.98..13.76] có khe nhìn xuyên rõ (Góc 11: IMG_5268, s021)
	var x_ga := x_in_edge + w_side * 0.12
	var x_gb := x_in_edge + w_side * 0.17
	var x_g0 := minf(x_ga, x_gb)
	var x_g1 := maxf(x_ga, x_gb)
	var x_gm := 0.5 * (x_g0 + x_g1)
	var lo_fr := Color(0.90, 0.92, 0.96)
	var hi_fr := Color.WHITE

	# 1. Khung bao sắt hộp xám chì mịn & đố ngang chia ô thoáng (khung_sat_cua_xep)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0, 11.15, x_g1, y0 + 2.52, 11.19, lo_fr, hi_fr, false)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0, 13.76, x_g1, y0 + 2.52, 13.80, lo_fr, hi_fr, false)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0 + 2.48, 11.15, x_g1, y0 + 2.52, 13.80, lo_fr, hi_fr, true)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0 + 2.04, 11.15, x_g1, y0 + 2.08, 13.80, lo_fr, hi_fr, true)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0 + 0.006, 11.19, x_g1, y0 + 0.018, 13.76, lo_fr, hi_fr, true)

	# 2. Ô thoáng song sắt đứng 3 khoang + thanh giằng ngang mảnh (0% Z-fighting)
	for dz: float in [12.05, 12.90]:
		_box_mm(b, "khung_sat_cua_xep", x_g0 + 0.004, y0 + 2.08, dz - 0.011, x_g1 - 0.004, y0 + 2.48, dz + 0.011, lo_fr, hi_fr, false)
	_box_mm(b, "khung_sat_cua_xep", x_gm - 0.011, y0 + 2.272, 11.19, x_gm + 0.011, y0 + 2.286, 13.76, lo_fr, hi_fr, true)
	for k in range(1, 22):
		var zk := lerpf(11.19, 13.76, float(k) / 22.0)
		if absf(zk - 12.05) < 0.025 or absf(zk - 12.90) < 0.025:
			continue
		_box_mm(b, "khung_sat_cua_xep", x_gm - 0.009, y0 + 2.08, zk - 0.0065, x_gm + 0.009, y0 + 2.48, zk + 0.0065, lo_fr, hi_fr, false)

	# 3. Cụm cửa sắt xếp kéo gọn ~30% ở mép Nam Z in [12.98 .. 13.76], chừa thông suốt ~70% [11.19 .. 12.98] (Góc 11: 16 lá kim loại gấp nếp 3D)
	var lo_lf := Color(0.74, 0.79, 0.86)
	_box_mm(b, "la_cua_xep_sang", x_g0, y0 + 0.018, 12.98, x_g1, y0 + 2.04, 13.02, lo_lf, Color.WHITE, false)
	_box_mm(b, "khung_sat_cua_xep", x_g0 - 0.010, y0 + 0.98, 12.968, x_g1 + 0.010, y0 + 1.10, 13.026, lo_fr, hi_fr, true)
	_box_mm(b, "inox_bong", x_g0 - 0.016, y0 + 1.01, 12.952, x_g1 + 0.016, y0 + 1.07, 12.968, lo_lf, Color.WHITE, true)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0 + 2.01, 13.02, x_g1, y0 + 2.04, 13.76, lo_fr, hi_fr, true)
	_box_mm(b, "khung_sat_cua_xep", x_g0, y0 + 0.018, 13.02, x_g1, y0 + 0.042, 13.76, lo_fr, hi_fr, false)

	var n_fold := 16
	for i in range(n_fold + 1):
		var pz := lerpf(13.035, 13.745, float(i) / float(n_fold))
		var is_outer := (i % 2 == 0)
		var xc_i := x_gm + (0.014 if is_outer else -0.014)
		var c_lo_f := Color(0.84, 0.88, 0.94) if is_outer else Color(0.62, 0.67, 0.75)
		var c_hi_f := Color.WHITE if is_outer else Color(0.80, 0.85, 0.92)
		_box_mm(b, "la_cua_xep_sang", xc_i - 0.009, y0 + 0.042, pz - 0.008, xc_i + 0.009, y0 + 2.01, pz + 0.008, c_lo_f, c_hi_f, false)

	var step_f := (13.745 - 13.035) / float(n_fold)
	var band_h := 0.21
	var ang_f := atan2(band_h, step_f)
	var diag_f := sqrt(step_f * step_f + band_h * band_h)
	var band_ys_f: Array[float] = [y0 + 0.30, y0 + 0.78, y0 + 1.26, y0 + 1.74]
	for by_c: float in band_ys_f:
		for i in n_fold:
			var z_c := 13.035 + step_f * (float(i) + 0.5)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.RIGHT, ang_f), Vector3(x_gm + 0.005, by_c, z_c)), Vector3(0.008, 0.011, diag_f), lo_lf, Color.WHITE, true)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.RIGHT, -ang_f), Vector3(x_gm - 0.005, by_c, z_c)), Vector3(0.008, 0.011, diag_f), Color(0.64, 0.69, 0.77), Color(0.88, 0.92, 0.97), true)


func _build_floor_slabs(b: Builder, f: int, f_cnt: int, y0: float, y1: float) -> void:
	var lo_s := Color(0.90, 0.91, 0.94)
	var z_n_edge := (Z_MIN + 0.05) if f == 0 else (Z_MIN - 0.04)
	var x_w_edge := (X_MIN + 0.05) if f == 0 else (X_MIN - 0.04)
	var x_e_edge := (X_MAX - 0.05) if f == 0 else (X_MAX + 0.04)

	# Tầng áp mái (f == f_cnt - 1, y1 = 10.65): bản trần buồng thang lùi Z_MIN + 0.05 chống Z-fighting mặt Bắc & dịu AO nổi bật hệ dầm chữ T
	if f == f_cnt - 1:
		_box_mm(b, "cot_trang", x_w_edge, y0, z_n_edge, X_W_CORR_END + 0.03, y1, Z_MAX + 0.04, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, z_n_edge, x_e_edge, y1, Z_MAX + 0.04, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_W_CORR_END + 0.03, y0, z_n_edge, -4.48, y1, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", 4.48, y0, z_n_edge, X_E_CORR_START - 0.03, y1, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", -4.48, y0 + 0.002, Z_MIN + 0.05, 4.48, y1, Z_N_CORR_END + 0.03, Color(0.91, 0.92, 0.95), Color.WHITE, true)
		return

	# Sàn Tầng 2 (y1 = 3.85) & Tầng 3 (y1 = 7.25): tách bản trần chịu lực dưới (y0..y_tile0) và lớp gạch lát + diềm trắng trên (y_tile0..y1), 0% Z-fighting
	var y_tile0 := y1 - 0.025
	var lo_fl := Color(0.98, 0.96, 0.93)

	# A. Bản trần bê tông chịu lực bên dưới (y0 .. y_tile0, bottom = true)
	if show_stair_screens:
		_box_mm(b, "cot_trang", x_w_edge, y0, z_n_edge, X_W_CORR_END + 0.03, y_tile0, 10.55, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_MIN + 0.02, y0, 10.55, X_W_CORR_END + 0.03, y_tile0, 10.68, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", -20.50, y0, 10.68, X_W_CORR_END + 0.03, y_tile0, 14.35, lo_s, Color.WHITE, true)
		if f == 0:
			_box_mm(b, "tuong_kem", X_MIN + 0.02, y0, 10.68, -25.55, y1, 14.35, Color(0.88, 0.87, 0.88), Color.WHITE, true)
		else:
			_box_mm(b, "tuong_kem", X_MIN + 0.02, y0, 14.28, -25.55, y1, 14.35, Color(0.92, 0.91, 0.92), Color.WHITE, true)
		_box_mm(b, "cot_trang", X_MIN + 0.02, y0, 14.35, X_W_CORR_END + 0.03, y_tile0, Z_MAX - 0.02, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", -23.62, y0, Z_MAX - 0.02, X_W_CORR_END + 0.03, y_tile0, Z_MAX + 0.04, lo_s, Color.WHITE, true)

		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, z_n_edge, x_e_edge, y_tile0, 10.55, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, 10.55, X_MAX - 0.02, y_tile0, 10.68, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, 10.68, 20.50, y_tile0, 14.35, lo_s, Color.WHITE, true)
		if f == 0:
			_box_mm(b, "tuong_kem", 25.55, y0, 10.68, X_MAX - 0.02, y1, 14.35, Color(0.88, 0.87, 0.88), Color.WHITE, true)
		else:
			_box_mm(b, "tuong_kem", 25.55, y0, 14.28, X_MAX - 0.02, y1, 14.35, Color(0.92, 0.91, 0.92), Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, 14.35, X_MAX - 0.02, y_tile0, Z_MAX - 0.02, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, Z_MAX - 0.02, 23.62, y_tile0, Z_MAX + 0.04, lo_s, Color.WHITE, true)
	else:
		_box_mm(b, "cot_trang", x_w_edge, y0, z_n_edge, X_W_CORR_END + 0.03, y_tile0, Z_MAX + 0.04, lo_s, Color.WHITE, true)
		_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y0, z_n_edge, x_e_edge, y_tile0, Z_MAX + 0.04, lo_s, Color.WHITE, true)

	# Dãy Bắc: mở thông hoàn toàn buồng thang Bắc [-3.38 .. +3.38, z_n_edge .. -7.15] (không có thanh sàn cắt qua bông gió T2 / cửa 24 ô T3)
	_box_mm(b, "cot_trang", X_W_CORR_END + 0.03, y0, z_n_edge, -3.38, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	_box_mm(b, "cot_trang", 3.38, y0, z_n_edge, X_E_CORR_START - 0.03, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	_box_mm(b, "cot_trang", -3.38, y0, -7.15, 3.38, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	# Dầm chắn trán sảnh thang dưới mép lỗ thông tầng cầu thang chữ Y (IMG_5231 / IMG_5224)
	if f == 0:
		_box_mm(b, "cot_trang", -3.174, y0 - 0.36, -7.16, 3.174, y0, -6.94, lo_s, Color.WHITE, true)
	elif f == 1:
		# Sàn cầu nối T3: dầm yếm trán sâu 0.70 m sơn "tuong_kem" (Y in [6.55 .. 7.25])
		_box_mm(b, "tuong_kem", -3.174, y1 - 0.70, -7.15, 3.174, y_tile0, -6.93, lo_s, Color.WHITE, true)

	# B. Lớp diềm trắng bao mép ngoài bản sàn (y_tile0 .. y1, disjoint XZ 100%)
	var zn_in := maxf(z_n_edge, Z_MIN)
	var xw_in := maxf(x_w_edge, X_MIN)
	var xe_in := minf(x_e_edge, X_MAX)

	_box_mm(b, "cot_trang", X_W_CORR_END, y_tile0, Z_N_CORR_END, X_W_CORR_END + 0.03, y1, Z_MAX + 0.04, lo_s, Color.WHITE, false)
	_box_mm(b, "cot_trang", X_E_CORR_START - 0.03, y_tile0, Z_N_CORR_END, X_E_CORR_START, y1, Z_MAX + 0.04, lo_s, Color.WHITE, false)
	_box_mm(b, "cot_trang", X_W_CORR_END + 0.03, y_tile0, Z_N_CORR_END, X_E_CORR_START - 0.03, y1, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, false)
	var x_sl_w := -23.62 if show_stair_screens else xw_in
	var x_sl_e := 23.62 if show_stair_screens else xe_in
	_box_mm(b, "cot_trang", x_sl_w, y_tile0, Z_MAX - 0.02, X_W_CORR_END, y1, Z_MAX + 0.04, lo_s, Color.WHITE, false)
	_box_mm(b, "cot_trang", X_E_CORR_START, y_tile0, Z_MAX - 0.02, x_sl_e, y1, Z_MAX + 0.04, lo_s, Color.WHITE, false)

	if f == 1:
		var z_ext_end := 10.55 if show_stair_screens else (Z_MAX + 0.04)
		_box_mm(b, "cot_trang", X_MIN - 0.04, y_tile0, Z_MIN - 0.04, -3.38, y1, Z_MIN, lo_s, Color.WHITE, false)
		_box_mm(b, "cot_trang", 3.38, y_tile0, Z_MIN - 0.04, X_MAX + 0.04, y1, Z_MIN, lo_s, Color.WHITE, false)
		_box_mm(b, "cot_trang", X_MIN - 0.04, y_tile0, Z_MIN, X_MIN, y1, z_ext_end, lo_s, Color.WHITE, false)
		_box_mm(b, "cot_trang", X_MAX, y_tile0, Z_MIN, X_MAX + 0.04, y1, z_ext_end, lo_s, Color.WHITE, false)

	# C. Lớp gạch men mặt sàn hành lang & sảnh thang (y_tile0 .. y1, cao độ chuẩn 3.85 & 7.25)
	var wing_tile_mat := "gach_hanh_lang_canh_f23"
	var wing_tile_col := Color(1.0, 0.94, 0.84)
	var wing_tile_lo := Color(0.96, 0.90, 0.80)
	if show_stair_screens:
		_box_mm(b, wing_tile_mat, xw_in, y_tile0, zn_in, X_W_CORR_END, y1, 10.55, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_MIN + 0.02, y_tile0, 10.55, X_W_CORR_END, y1, 10.68, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, -20.22, y_tile0, 10.68, X_W_CORR_END, y1, 14.35, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_MIN + 0.02, y_tile0, 14.35, X_W_CORR_END, y1, Z_MAX - 0.02, wing_tile_lo, wing_tile_col, false)

		_box_mm(b, wing_tile_mat, X_E_CORR_START, y_tile0, zn_in, xe_in, y1, 10.55, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_E_CORR_START, y_tile0, 10.55, X_MAX - 0.02, y1, 10.68, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_E_CORR_START, y_tile0, 10.68, 20.22, y1, 14.35, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_E_CORR_START, y_tile0, 14.35, X_MAX - 0.02, y1, Z_MAX - 0.02, wing_tile_lo, wing_tile_col, false)

		# Viền đá mài mịn 2 tông đầu bậc sảnh thang SW & SE tại |X| in [20.22 .. 20.50] phẳng mặt tuyệt đối với y1 (Góc 11)
		for s_st: float in [-1.0, 1.0]:
			var xs0 := minf(s_st * 20.22, s_st * 20.50)
			var xs1 := maxf(s_st * 20.22, s_st * 20.50)
			if f == 0:
				_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 10.68, xs1, y1, 10.95, Color(0.96, 0.95, 0.93), Color.WHITE, false)
				_box_mm(b, "da_mai_do_min", xs0, y_tile0, 10.95, xs1, y1, 12.03, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)
				_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 12.03, xs1, y1, 12.28, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			else:
				_box_mm(b, wing_tile_mat, xs0, y_tile0, 10.68, xs1, y1, 12.28, wing_tile_lo, wing_tile_col, false)
			_box_mm(b, wing_tile_mat, xs0, y_tile0, 12.28, xs1, y1, 12.75, wing_tile_lo, wing_tile_col, false)
			_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 12.75, xs1, y1, 13.00, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			_box_mm(b, "da_mai_do_min", xs0, y_tile0, 13.00, xs1, y1, 14.08, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)
			_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 14.08, xs1, y1, 14.35, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	else:
		_box_mm(b, wing_tile_mat, xw_in, y_tile0, zn_in, X_W_CORR_END, y1, Z_MAX - 0.02, wing_tile_lo, wing_tile_col, false)
		_box_mm(b, wing_tile_mat, X_E_CORR_START, y_tile0, zn_in, xe_in, y1, Z_MAX - 0.02, wing_tile_lo, wing_tile_col, false)

	_box_mm(b, "gach_hanh_lang_kem", X_W_CORR_END, y_tile0, zn_in, -3.38, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.38, y_tile0, zn_in, X_E_CORR_START, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	var z_y_lobby_end := Z_N_ROOM_END
	_box_mm(b, "gach_hanh_lang_kem", -3.38, y_tile0, -7.15, -3.18, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.18, y_tile0, -7.15, 3.38, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_lat_sanh_kem", -3.18, y_tile0, -7.15, 3.18, y1, z_y_lobby_end, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", -3.18, y_tile0, z_y_lobby_end, 3.18, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)


func _build_skirting_run_z(b: Builder, x_min: float, x_max: float, gaps: Array, z0: float, z1: float, y0: float) -> void:
	var lo_sk := Color(0.92, 0.90, 0.88)
	var cur := x_min
	for g: Array in gaps:
		var ga: float = g[0]
		var gb: float = g[1]
		if ga > cur + 0.005:
			_box_mm(b, "gach_len_tuong", cur, y0, z0, minf(ga, x_max), y0 + 0.12, z1, lo_sk, Color.WHITE, false)
		cur = maxf(cur, gb)
	if x_max > cur + 0.005:
		_box_mm(b, "gach_len_tuong", cur, y0, z0, x_max, y0 + 0.12, z1, lo_sk, Color.WHITE, false)


func _build_skirting_run_x(b: Builder, z_min: float, z_max: float, gaps: Array, x0: float, x1: float, y0: float, mat_key: String = "gach_len_tuong") -> void:
	var lo_sk := Color(0.96, 0.95, 0.93) if mat_key == "gach_len_tuong_be" else Color(0.92, 0.90, 0.88)
	var cur := z_min
	for g: Array in gaps:
		var ga: float = g[0]
		var gb: float = g[1]
		if ga > cur + 0.005:
			_box_mm(b, mat_key, x0, y0, cur, x1, y0 + 0.12, minf(ga, z_max), lo_sk, Color.WHITE, false)
		cur = maxf(cur, gb)
	if z_max > cur + 0.005:
		_box_mm(b, mat_key, x0, y0, cur, x1, y0 + 0.12, z_max, lo_sk, Color.WHITE, false)


func _build_corridor_ceiling_lamp(b: Builder, cx: float, y_ceil: float, cz: float) -> void:
	# Đèn LED ốp trần nổi tròn 20 cạnh 4 tầng đồng tâm lộ rõ vành bezel trắng bao quanh chao LED trắng sữa (Góc 08 & Góc 09: s015)
	var down_xf := Basis(Vector3.RIGHT, PI)
	b.prism("lan_can_sat", Transform3D(down_xf, Vector3(cx, y_ceil, cz)), 20, 0.162, 0.160, 0.008, Color(0.46, 0.50, 0.56), Color(0.56, 0.60, 0.66), false)
	b.prism("lam_trang_sang", Transform3D(down_xf, Vector3(cx, y_ceil - 0.008, cz)), 20, 0.160, 0.158, 0.038, Color(0.90, 0.92, 0.96), Color.WHITE, true)
	b.prism("lan_can_sat", Transform3D(down_xf, Vector3(cx, y_ceil - 0.046, cz)), 20, 0.134, 0.132, 0.0025, Color(0.54, 0.58, 0.64), Color(0.68, 0.72, 0.78), false)
	b.prism("bantran_bong_den", Transform3D(down_xf, Vector3(cx, y_ceil - 0.046, cz)), 20, 0.131, 0.129, 0.0035, Color.WHITE, Color.WHITE, true)


func _inox_tube_x(b: Builder, x0: float, x1: float, y_c: float, z_c: float, r: float) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	if hx - lx < 0.004:
		return
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(lx, y_c, z_c)), 12, r, r, hx - lx, Color(0.78, 0.83, 0.90), Color.WHITE, false)


func _inox_tube_z(b: Builder, z0: float, z1: float, x_c: float, y_c: float, r: float) -> void:
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	if hz - lz < 0.004:
		return
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y_c, lz)), 12, r, r, hz - lz, Color(0.78, 0.83, 0.90), Color.WHITE, false)


func _build_inner_colonnade_and_openings(b: Builder, b_glass: Builder, f: int, f_cnt: int, y0: float, y1: float) -> void:
	var col_w := 0.38
	var col_hw := col_w * 0.5
	var lo_c := Color(0.88, 0.89, 0.92)
	var lo_bm := Color(0.82, 0.84, 0.89)
	var cur_lintel_h := 0.44 if f == 0 else 0.36
	var sk_t := 0.016
	var lo_sk := Color(0.86, 0.84, 0.81)
	var x_w_col := X_W_CORR_END - col_hw
	var x_e_col := X_E_CORR_START + col_hw

	# --- Dãy Bắc ngang (mặt hành lang z = -3.75, tường lớp z = -6.55) ---
	var z_n_col := Z_N_CORR_END - col_hw
	var nx_cols: Array[float] = [x_w_col, -11.95, -7.50, -3.05, 3.05, 7.52, 11.99, x_e_col]
	for cx: float in nx_cols:
		if f == f_cnt - 1 and absf(cx) < 3.5:
			continue
		_box_mm(b, "cot_trang", cx - col_hw, y0, z_n_col - col_hw, cx + col_hw, y1, z_n_col + col_hw, lo_c, Color.WHITE, false)
		# Cổ len gạch ôm chân cột CHỈ có ở Tầng 2–3 (Tầng 1 cột sơn trắng thẳng chạm sàn đúng IMG_5265 & s025!)
		if f >= 1:
			var c_sk0 := (cx - col_hw + 0.004) if is_equal_approx(cx, x_e_col) else (cx - col_hw - sk_t)
			var c_sk1 := (cx + col_hw - 0.004) if is_equal_approx(cx, x_w_col) else (cx + col_hw + sk_t)
			_box_mm(b, "gach_len_tuong", c_sk0, y0, z_n_col - col_hw - sk_t, c_sk1, y0 + 0.12, z_n_col + col_hw - 0.004, lo_sk, Color.WHITE, false)

	# 2 trụ trắng cot_trang duy nhất đỡ hai chân vòm chữ A trên tầng 3 (0% Z-fighting chồng hộp, Góc 05 Action 1)
	if f == f_cnt - 1:
		var y_top_all := y1 + 0.22
		for side_p: float in [-1.0, 1.0]:
			_sloped_box_x(
				b, "cot_trang",
				side_p * 4.10, side_p * 4.48, y0,
				minf(y_top_all, _aframe_roof_cap_y(side_p * 4.10, y_top_all)),
				minf(y_top_all, _aframe_roof_cap_y(side_p * 4.48, y_top_all)),
				z_n_col - 0.19, z_n_col + 0.19, lo_c, Color.WHITE, false
			)

	# Dầm trán dọc trên đầu cột dãy Bắc (T1 sâu 0.44m chuẩn IMG_5265; T2-T3 sâu 0.36m chuẩn IMG_5218)
	var c_bm_bot := Color(0.97, 0.98, 1.0)
	var c_bm_top := Color(0.84, 0.86, 0.91)
	var beam_gap := 4.48 if f == f_cnt - 1 else 3.05
	_box_mm(b, "cot_trang", x_w_col - 0.14, y1 - cur_lintel_h, z_n_col - 0.14, -beam_gap, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", beam_gap, y1 - cur_lintel_h, z_n_col - 0.14, x_e_col + 0.14, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)
	if f < f_cnt - 1:
		_box_mm(b, "cot_trang", -3.05, y1 - cur_lintel_h, z_n_col - 0.14, 3.05, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)

	# Hệ dầm ngang trần hành lang dãy Bắc dừng khít mặt trong cột z_n_col - col_hw (0% khấc 5cm đầu cột, đúng AO âm trần, Góc 09 Action 3)
	var north_beam_xs: Array[float] = []
	for cx_b: float in nx_cols:
		if f == f_cnt - 1 and absf(cx_b) < 3.5:
			continue
		north_beam_xs.append(cx_b)
		_box_mm(b, "cot_trang", cx_b - 0.17, y1 - 0.32, Z_N_ROOM_END, cx_b + 0.17, y1, z_n_col - col_hw, c_bm_bot, c_bm_top, true)
	if f == f_cnt - 1:
		for s_ab: float in [-1.0, 1.0]:
			var x_ab := s_ab * 4.29
			_box_mm(b, "cot_trang", x_ab - 0.17, y1 - 0.32, Z_N_ROOM_END, x_ab + 0.17, y1, z_n_col - col_hw, c_bm_bot, c_bm_top, true)
		north_beam_xs = [x_w_col, -11.95, -7.50, -4.41, 4.41, 7.52, 11.99, x_e_col]

	for i_nb in range(north_beam_xs.size() - 1):
		var nba := maxf(X_W_ROOM_END, north_beam_xs[i_nb] + 0.17)
		var nbb := minf(X_E_ROOM_START, north_beam_xs[i_nb + 1] - 0.17)
		if f == f_cnt - 1 and absf(0.5 * (nba + nbb)) < 2.0:
			continue
		if nbb > nba + 0.05:
			_box_mm(b, "cot_trang", nba, y1 - 0.28, Z_N_ROOM_END, nbb, y1, Z_N_ROOM_END + 0.10, c_bm_bot, c_bm_top, true)

	for i_lamp in range(nx_cols.size() - 1):
		var lx_mid := 0.5 * (nx_cols[i_lamp] + nx_cols[i_lamp + 1])
		var lz_mid := -4.72 if (f == f_cnt - 1 and i_lamp == 3) else -5.28
		_build_corridor_ceiling_lamp(b, lx_mid, y1, lz_mid)

	# Lan can tầng 2 & 3 hoặc bệ ngồi đá mài vàng tầng 1 dãy Bắc
	for i in range(nx_cols.size() - 1):
		var xa: float = nx_cols[i] + col_hw
		var xb: float = nx_cols[i + 1] - col_hw
		var is_center := (i == 3)
		if f >= 1:
			if is_center and f == 1 and show_portico:
				# Mở thông hoàn toàn từ hành lang Bắc T2 vào phòng sảnh T2 trên mái Portico (0% tường bịt, 0% ô bông gió)
				continue
			if f == f_cnt - 1:
				if i == 2:
					_build_corridor_parapet_z(b, xa, -4.58, z_n_col, y0)
				elif i == 3:
					# Chừa 2 lối thông ra hành lang Bắc T3 ở |X| in [3.25 .. 4.10]: lan can hành lang T3 & cây xanh hiện ở 2 góc p05
					_build_corridor_parapet_z(b, -4.08, -3.25, z_n_col, y0)
					_build_corridor_parapet_z(b, 3.25, 4.08, z_n_col, y0)
				elif i == 4:
					_build_corridor_parapet_z(b, 4.58, xb, z_n_col, y0)
				else:
					_build_corridor_parapet_z(b, xa, xb, z_n_col, y0)
			else:
				_build_corridor_parapet_z(b, xa, xb, z_n_col, y0)
		else:
			if not is_center and i != 0 and i != 6:
				_build_corridor_bench_z(b, xa, xb, z_n_col, y0, 1.0, 0.030 if show_portico and i in [1,2] else 0.0)

	# Tường mặt Nam cầu nối T3 + cửa kính lớn 6 cột × 3 hàng = 18 ô (Z in [-3.85 .. -3.70], X in [-2.32 .. +2.32], Y in [7.32 .. 9.72])
	if f == f_cnt - 1:
		var lo_tk := Color(0.94, 0.93, 0.91)
		var lo_nhom := Color(0.86, 0.88, 0.91)
		var wz_a := -3.85
		var wz_b := -3.70
		var y_g0 := 7.32
		var y_g1 := 9.72
		var fx0 := -2.32
		var fx1 := 2.32
		_box_mm(b, "tuong_kem", -3.25, y0, wz_a, fx0, y1, wz_b, lo_tk, Color.WHITE, false)
		_box_mm(b, "tuong_kem", fx1, y0, wz_a, 3.25, y1, wz_b, lo_tk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", -3.25, y0, wz_a - sk_t, fx0, y0 + 0.12, wz_a, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", fx1, y0, wz_a - sk_t, 3.25, y0 + 0.12, wz_a, lo_sk, Color.WHITE, false)
		_box_mm(b, "tuong_kem", fx0, y0, wz_a, fx1, y_g0 - 0.02, wz_b, lo_tk, Color.WHITE, false)
		_box_mm(b, "cot_trang", fx0, y_g0 - 0.02, wz_a - 0.012, fx1, y_g0, wz_b + 0.012, lo_c, Color.WHITE, true)
		_box_mm(b, "tuong_kem", fx0, y_g1, wz_a, fx1, y1, wz_b, lo_tk, Color.WHITE, true)
		var fz0 := -3.83
		var fz1 := -3.75
		var ft := 0.040
		_box_mm(b, "khung_nhom_bac_sang", fx0, y_g0, fz0, fx1, y_g0 + ft, fz1, lo_nhom, Color.WHITE, true)
		_box_mm(b, "khung_nhom_bac_sang", fx0, y_g1 - ft, fz0, fx1, y_g1, fz1, lo_nhom, Color.WHITE, true)
		_box_mm(b, "khung_nhom_bac_sang", fx0, y_g0 + ft, fz0, fx0 + ft, y_g1 - ft, fz1, lo_nhom, Color.WHITE, false)
		_box_mm(b, "khung_nhom_bac_sang", fx1 - ft, y_g0 + ft, fz0, fx1, y_g1 - ft, fz1, lo_nhom, Color.WHITE, false)
		var col_step := (fx1 - fx0) / 6.0
		for c_i in range(1, 6):
			var mx := fx0 + col_step * float(c_i)
			var mhw := 0.024 if (c_i == 2 or c_i == 4) else 0.015
			_box_mm(b, "khung_nhom_bac_sang", mx - mhw, y_g0 + ft, fz0, mx + mhw, y_g1 - ft, fz1, lo_nhom, Color.WHITE, false)
		for r_i in range(1, 3):
			var ry := lerpf(y_g0 + ft, y_g1 - ft, float(r_i) / 3.0)
			_box_mm(b, "khung_nhom_bac_sang", fx0 + ft, ry - 0.016, fz0, fx1 - ft, ry + 0.016, fz1, lo_nhom, Color.WHITE, true)
		_box_mm(b_glass, "kinh_lay_sang", fx0 + ft, y_g0 + ft, -3.785, fx1 - ft, y_g1 - ft, -3.765, Color(0.72, 0.85, 0.96), Color(0.72, 0.85, 0.96), false)

	# Cửa lớp & cửa sổ trên tường hành lang dãy Bắc (z = -6.55)
	var north_bays: Array = [
		[-15.9, -12.1, true],
		[-11.8, -7.7, false],
		[-7.3, -3.4, true],
		[3.4, 7.3, true],
		[7.7, 11.8, false],
		[12.1, 15.9, true],
	]
	for bay: Array in north_bays:
		var bx0: float = bay[0]
		var bx1: float = bay[1]
		var has_door: bool = bay[2]
		if f == f_cnt - 1 and absf(0.5 * (bx0 + bx1)) < 5.8:
			continue
		_build_classroom_wall_bay_z(b, bx0, bx1, Z_N_ROOM_END, 1.0, y0, has_door)

	# 2 cửa sổ kính đứng khung xám chì cuối hành lang cánh Tây & Đông trên tường Z = -6.55 (tầng 2 & 3, #10 & #11)
	if f >= 1:
		for cx_end: float in [-18.10, -17.10, 17.10, 18.10]:
			_build_corridor_end_tall_window_z(b, cx_end, y0, Z_N_ROOM_END, 1.0)

	# Dải gạch len chân tường dãy Bắc ngắt khít 0.000m tại mép ngoài khung cửa cx ± 0.628 & cổng đại sảnh
	if f < f_cnt - 1:
		var center_gap := [-3.26, 3.26] if f == 0 else [-3.38, 3.38]
		var gaps_n: Array = [
			[-13.754, -12.498],
			[-5.081, -3.825],
			center_gap,
			[3.825, 5.081],
			[12.498, 13.754],
		]
		_build_skirting_run_z(b, X_W_ROOM_END, X_E_ROOM_START, gaps_n, Z_N_ROOM_END, Z_N_ROOM_END + sk_t, y0)
	else:
		var gaps_n3: Array = [
			[-13.754, -12.498],
			[-3.38, 3.38],
			[12.498, 13.754],
		]
		_build_skirting_run_z(b, X_W_ROOM_END, X_E_ROOM_START, gaps_n3, Z_N_ROOM_END, Z_N_ROOM_END + sk_t, y0)

	# Cửa xếp đại sảnh trung tâm dãy Bắc tầng 1 (tầng 2 & 3 mở thông toàn bộ chiều rộng buồng thang)
	if f == 0:
		_build_main_portal_door_z(b, -3.12, 3.12, Z_N_ROOM_END, y0, true)

	# --- Cánh Tây (hành lang x = -16.45 mở +X) & Cánh Đông (hành lang x = +16.55 mở -X) ---
	var z_side_cols: Array[float] = [-3.94, -0.24, 3.46, 7.16, 10.86, 14.56]

	var wing_sk_mat := "gach_len_tuong_be" if f >= 1 else "gach_len_tuong"
	var wing_sk_col := Color(0.96, 0.95, 0.93) if f >= 1 else lo_sk
	for idx in range(1, z_side_cols.size()):
		var cz: float = z_side_cols[idx]
		_box_mm(b, "cot_trang", x_w_col - col_hw, y0, cz - col_hw, x_w_col + col_hw, y1, cz + col_hw, lo_c, Color.WHITE, false)
		_box_mm(b, "cot_trang", x_e_col - col_hw, y0, cz - col_hw, x_e_col + col_hw, y1, cz + col_hw, lo_c, Color.WHITE, false)
		if f >= 1:
			var z_sk1 := (cz + col_hw - 0.004) if idx == z_side_cols.size() - 1 else (cz + col_hw + sk_t)
			_box_mm(b, wing_sk_mat, x_w_col - col_hw - sk_t, y0, cz - col_hw - sk_t, x_w_col + col_hw - 0.004, y0 + 0.12, z_sk1, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, x_e_col - col_hw + 0.004, y0, cz - col_hw - sk_t, x_e_col + col_hw + sk_t, y0 + 0.12, z_sk1, wing_sk_col, Color.WHITE, false)

	_box_mm(b, "cot_trang", x_w_col - 0.14, y1 - cur_lintel_h, z_n_col - 0.14, x_w_col + 0.16, y1, Z_MAX, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", x_e_col - 0.16, y1 - cur_lintel_h, z_n_col - 0.14, x_e_col + 0.14, y1, Z_MAX, lo_bm, Color.WHITE, true)

	# Hệ dầm ngang trần hành lang cánh Tây & Đông dừng khít mặt trong cột (0% khấc 5cm đầu cột, đúng AO âm trần, Góc 09 Action 3)
	var side_beam_zs: Array[float] = []
	for idx_b in range(0, z_side_cols.size() - 1):
		var cz_b: float = z_side_cols[idx_b]
		side_beam_zs.append(cz_b)
		_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.32, cz_b - 0.17, x_w_col - col_hw, y1, cz_b + 0.17, c_bm_bot, c_bm_top, true)
		_box_mm(b, "cot_trang", x_e_col + col_hw, y1 - 0.32, cz_b - 0.17, X_E_ROOM_START, y1, cz_b + 0.17, c_bm_bot, c_bm_top, true)
	_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.32, Z_MAX - 0.25, x_w_col - col_hw, y1, Z_MAX, c_bm_bot, c_bm_top, true)
	_box_mm(b, "cot_trang", x_e_col + col_hw, y1 - 0.32, Z_MAX - 0.25, X_E_ROOM_START, y1, Z_MAX, c_bm_bot, c_bm_top, true)

	_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.28, Z_N_ROOM_END + 0.10, X_W_ROOM_END + 0.10, y1, z_side_cols[0] - 0.17, c_bm_bot, c_bm_top, true)
	_box_mm(b, "cot_trang", X_E_ROOM_START - 0.10, y1 - 0.28, Z_N_ROOM_END + 0.10, X_E_ROOM_START, y1, z_side_cols[0] - 0.17, c_bm_bot, c_bm_top, true)
	for i_sb in range(side_beam_zs.size()):
		var sba: float = side_beam_zs[i_sb] + 0.17
		var sbb: float = (Z_MAX - 0.25) if i_sb == side_beam_zs.size() - 1 else (side_beam_zs[i_sb + 1] - 0.17)
		if sbb > sba + 0.05:
			_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.28, sba, X_W_ROOM_END + 0.10, y1, sbb, c_bm_bot, c_bm_top, true)
			_box_mm(b, "cot_trang", X_E_ROOM_START - 0.10, y1 - 0.28, sba, X_E_ROOM_START, y1, sbb, c_bm_bot, c_bm_top, true)

	_build_corridor_ceiling_lamp(b, -17.80, y1, -5.28)
	_build_corridor_ceiling_lamp(b, 17.90, y1, -5.28)
	for i_sl in range(z_side_cols.size() - 1):
		var sz_mid := 0.5 * (z_side_cols[i_sl] + z_side_cols[i_sl + 1])
		_build_corridor_ceiling_lamp(b, -17.80, y1, sz_mid)
		_build_corridor_ceiling_lamp(b, 17.90, y1, sz_mid)

	for idx in range(z_side_cols.size() - 1):
		var za: float = z_side_cols[idx] + col_hw
		var zb: float = z_side_cols[idx + 1] - col_hw
		var is_last_bay := (idx == z_side_cols.size() - 2)
		if f >= 1:
			if is_last_bay and f == 1:
				_build_loggia_f2_bay_x(b, b_glass, za, zb, x_w_col, y0, y1 - cur_lintel_h, 1.0)
				if show_stair_screens:
					_east_court_tower_panel(b,za,zb,x_e_col,y0,y1,f)
				else:
					_build_loggia_f2_bay_x(b, b_glass, za, zb, x_e_col, y0, y1 - cur_lintel_h, -1.0)
			elif is_last_bay and f == 2:
				_build_loggia_f3_bay_x(b, b_glass, za, zb, x_w_col, y0, y1 - cur_lintel_h, 1.0)
				if show_stair_screens:
					_east_court_tower_panel(b,za,zb,x_e_col,y0,y1,f)
				else:
					_build_loggia_f3_bay_x(b, b_glass, za, zb, x_e_col, y0, y1 - cur_lintel_h, -1.0)
			else:
				_build_corridor_parapet_x(b, za, zb, x_w_col, y0, 1.0)
				_build_corridor_parapet_x(b, za, zb, x_e_col, y0, -1.0)
		else:
			# One level, knee-high terrazzo guard/seat along the inner west wing,
			# broken by the existing square piers, NOT a bank of steps.
			_build_corridor_bench_x(b, za, zb, x_w_col, y0, 1.0, 0.030)
			if idx >= 1 and idx <= 3:
				_build_corridor_bench_x(b, za, zb, x_e_col, y0, -1.0)
			elif is_last_bay and show_stair_screens:
				_east_court_tower_gate(b,x_e_col,za,zb,y0)

	# Cửa lớp & cửa sổ dọc tường hành lang cánh Tây (x = -18.95) & cánh Đông (x = +19.05)
	var side_bays: Array = [
		[-6.2, -2.5, false],
		[-2.2, 1.5, true],
		[1.8, 5.5, false],
		[5.8, 9.5, true],
	]
	if not show_stair_screens:
		side_bays.append([9.8, 13.6, false])
	for sbay: Array in side_bays:
		var sz0: float = sbay[0]
		var sz1: float = sbay[1]
		var sdoor: bool = sbay[2]
		_build_classroom_wall_bay_x(b, sz0, sz1, X_W_ROOM_END, 1.0, y0, sdoor)
		_build_classroom_wall_bay_x(b, sz0, sz1, X_E_ROOM_START, -1.0, y0, sdoor)

	# Cửa thông hành lang mở 16° ra sảnh thang cánh Tây & Đông (F2 & F3) + bảng công tắc điện trắng trên mấu jamb
	if f >= 1 and show_stair_screens:
		_build_open_corridor_stair_door(b, b_glass, -18.92, 13.80, -18.68, 13.01, y0)
		_build_open_corridor_stair_door(b, b_glass, 19.02, 13.80, 18.78, 13.01, y0)
		_box_mm(b, "lam_trang_sang", -18.95, y0 + 1.20, 14.01, -18.936, y0 + 1.30, 14.09, Color(0.96, 0.96, 0.97), Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 19.036, y0 + 1.20, 14.01, 19.05, y0 + 1.30, 14.09, Color(0.96, 0.96, 0.97), Color.WHITE, true)

	# F3: hộp điện trắng dời sang vách trái sảnh thang + bình xịt sát khuẩn trên tường vàng Z = 10.68 quay mặt +Z
	if f == 2 and show_stair_screens:
		_build_f3_pier_wall_box_x(b, -19.24, -1.0, 13.97, y0 + 1.72)
		_build_f3_pier_wall_box_x(b, 19.34, 1.0, 13.97, y0 + 1.72)
		_build_wall_sanitizer_z(b, -19.18, y0 + 1.22, 10.68, 1.0)
		_build_wall_sanitizer_z(b, 19.28, y0 + 1.22, 10.68, 1.0)

	var gaps_side: Array = [
		[-1.829, -0.573],
		[6.171, 7.427],
	]
	if show_stair_screens:
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, 10.68 - sk_t, gaps_side, X_W_ROOM_END, X_W_ROOM_END + sk_t, y0, wing_sk_mat)
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, 10.68 - sk_t, gaps_side, X_E_ROOM_START - sk_t, X_E_ROOM_START, y0, wing_sk_mat)

		var z_tail_end := (Z_MAX - 0.256) if f >= 1 else (Z_MAX - 0.004)
		if f == 0:
			_box_mm(b, wing_sk_mat, X_W_ROOM_END, y0, 10.68 - sk_t, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 10.68, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_E_ROOM_START - 0.30 - sk_t, y0, 10.68 - sk_t, X_E_ROOM_START, y0 + 0.12, 10.68, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_W_ROOM_END + 0.30, y0, 10.68, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 11.15, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_W_ROOM_END + 0.30, y0, 13.80, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 14.35, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_E_ROOM_START - 0.30 - sk_t, y0, 10.68, X_E_ROOM_START - 0.30, y0 + 0.12, 11.15, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_E_ROOM_START - 0.30 - sk_t, y0, 13.80, X_E_ROOM_START - 0.30, y0 + 0.12, 14.35, wing_sk_col, Color.WHITE, false)
		else:
			_box_mm(b, wing_sk_mat, -20.48, y0, 10.68, X_W_ROOM_END + sk_t, y0 + 0.12, 10.68 + sk_t, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_E_ROOM_START - sk_t, y0, 10.68, 20.48, y0 + 0.12, 10.68 + sk_t, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_W_ROOM_END + 0.30, y0, 13.80, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 14.35, wing_sk_col, Color.WHITE, false)
			_box_mm(b, wing_sk_mat, X_E_ROOM_START - 0.30 - sk_t, y0, 13.80, X_E_ROOM_START - 0.30, y0 + 0.12, 14.35, wing_sk_col, Color.WHITE, false)

		_box_mm(b, wing_sk_mat, X_W_ROOM_END, y0, 14.35, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 14.35 + sk_t, wing_sk_col, Color.WHITE, false)
		_box_mm(b, wing_sk_mat, X_E_ROOM_START - 0.30 - sk_t, y0, 14.35, X_E_ROOM_START, y0 + 0.12, 14.35 + sk_t, wing_sk_col, Color.WHITE, false)

		_box_mm(b, wing_sk_mat, X_W_ROOM_END, y0, 14.35 + sk_t, X_W_ROOM_END + sk_t, y0 + 0.12, z_tail_end, wing_sk_col, Color.WHITE, false)
		_box_mm(b, wing_sk_mat, X_E_ROOM_START - sk_t, y0, 14.35 + sk_t, X_E_ROOM_START, y0 + 0.12, z_tail_end, wing_sk_col, Color.WHITE, false)
	else:
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, Z_MAX, gaps_side, X_W_ROOM_END, X_W_ROOM_END + sk_t, y0, wing_sk_mat)
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, Z_MAX, gaps_side, X_E_ROOM_START - sk_t, X_E_ROOM_START, y0, wing_sk_mat)


func _build_corridor_parapet_z(b: Builder, x0: float, x1: float, z_c: float, y0: float) -> void:
	var span := x1 - x0
	if span < 0.15:
		return
	var lo_sk := Color(0.92, 0.90, 0.88)
	var mx := 0.5 * (x0 + x1)
	# a) Gờ chân sàn thấp 0.032u ±0.056u có khe thoát nước hở thật (0% khối đen hoc_toi_thang, lộ nắng sân xuyên qua khe thoáng đáy, Góc 09 Action 2)
	if span > 0.60:
		var sc_a := mx + 0.14
		var sc_b := minf(x1 - 0.04, sc_a + 0.055)
		_box_mm(b, "gach_len_tuong", x0, y0, z_c - 0.056, sc_a, y0 + 0.032, z_c + 0.056, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", sc_b, y0, z_c - 0.056, x1, y0 + 0.032, z_c + 0.056, lo_sk, Color.WHITE, false)
	else:
		_box_mm(b, "gach_len_tuong", x0, y0, z_c - 0.056, x1, y0 + 0.032, z_c + 0.056, lo_sk, Color.WHITE, false)

	# b) Khe thoáng đáy rộng y0 + 0.032 .. y0 + 0.188 + con kê trắng ±0.048u
	if span > 4.5:
		for t_blk: float in [1.0 / 3.0, 2.0 / 3.0]:
			var bx := lerpf(x0, x1, t_blk)
			_box_mm(b, "cot_trang", bx - 0.06, y0 + 0.032, z_c - 0.048, bx + 0.06, y0 + 0.188, z_c + 0.048, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	elif span > 2.2:
		for t_blk2: float in [0.28, 0.72]:
			var bx2 := lerpf(x0, x1, t_blk2)
			_box_mm(b, "cot_trang", bx2 - 0.06, y0 + 0.032, z_c - 0.048, bx2 + 0.06, y0 + 0.188, z_c + 0.048, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", mx - 0.06, y0 + 0.032, z_c - 0.048, mx + 0.06, y0 + 0.188, z_c + 0.048, Color(0.86, 0.88, 0.92), Color.WHITE, false)

	# c) Tường lửng thanh mảnh ±0.056u (bottom = true)
	_box_mm(b, "tuong_kem", x0, y0 + 0.188, z_c - 0.056, x1, y0 + 0.740, z_c + 0.056, Color(0.90, 0.88, 0.86), Color(0.99, 0.98, 0.96), true)

	# d) Mũ lan can đá mài vàng dày 10.8cm bo tròn bullnose 5 lớp disjoint Y 100%
	var lo_cp := Color(0.92, 0.89, 0.84)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.740, z_c - 0.078, x1, y0 + 0.754, z_c + 0.078, Color(0.76, 0.73, 0.68), Color(0.86, 0.83, 0.78), true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.754, z_c - 0.098, x1, y0 + 0.774, z_c + 0.098, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.774, z_c - 0.108, x1, y0 + 0.816, z_c + 0.108, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.816, z_c - 0.098, x1, y0 + 0.836, z_c + 0.098, lo_cp, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.836, z_c - 0.080, x1, y0 + 0.848, z_c + 0.080, Color.WHITE, Color.WHITE, false)

	# e) Tay vịn ống đơn inox_bong 12 cạnh trên đỉnh trụ đỡ có chụp đế côn & cổ đỡ (#10, #11)
	_inox_tube_x(b, x0, x1, y0 + 1.075, z_c, 0.025)
	var n_seg := clampi(int(roundf(span / 0.95)), 2, 7)
	for i in range(1, n_seg):
		var px := lerpf(x0, x1, float(i) / float(n_seg))
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(px, y0 + 0.848, z_c)), 12, 0.032, 0.020, 0.016, Color(0.78, 0.83, 0.90), Color.WHITE, true)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(px, y0 + 0.864, z_c)), 12, 0.015, 0.015, 0.188, Color(0.78, 0.83, 0.90), Color.WHITE, false)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(px, y0 + 1.052, z_c)), 12, 0.017, 0.023, 0.016, Color(0.82, 0.87, 0.94), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x0, y0 + 1.075, z_c)), 12, 0.034, 0.034, 0.014, Color(0.80, 0.85, 0.92), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x1, y0 + 1.075, z_c)), 12, 0.034, 0.034, 0.014, Color(0.80, 0.85, 0.92), Color.WHITE, true)


func _build_corridor_parapet_x(b: Builder, z0: float, z1: float, x_c: float, y0: float, _dir_x: float) -> void:
	var span := z1 - z0
	if span < 0.15:
		return
	var lo_sk := Color(0.92, 0.90, 0.88)
	var mz := 0.5 * (z0 + z1)
	if span > 0.60:
		var sc_a := mz + 0.14
		var sc_b := minf(z1 - 0.04, sc_a + 0.055)
		_box_mm(b, "gach_len_tuong", x_c - 0.056, y0, z0, x_c + 0.056, y0 + 0.032, sc_a, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", x_c - 0.056, y0, sc_b, x_c + 0.056, y0 + 0.032, z1, lo_sk, Color.WHITE, false)
	else:
		_box_mm(b, "gach_len_tuong", x_c - 0.056, y0, z0, x_c + 0.056, y0 + 0.032, z1, lo_sk, Color.WHITE, false)

	if span > 4.5:
		for t_blk: float in [1.0 / 3.0, 2.0 / 3.0]:
			var bz := lerpf(z0, z1, t_blk)
			_box_mm(b, "cot_trang", x_c - 0.048, y0 + 0.032, bz - 0.06, x_c + 0.048, y0 + 0.188, bz + 0.06, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	elif span > 2.2:
		for t_blk2: float in [0.28, 0.72]:
			var bz2 := lerpf(z0, z1, t_blk2)
			_box_mm(b, "cot_trang", x_c - 0.048, y0 + 0.032, bz2 - 0.06, x_c + 0.048, y0 + 0.188, bz2 + 0.06, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", x_c - 0.048, y0 + 0.032, mz - 0.06, x_c + 0.048, y0 + 0.188, mz + 0.06, Color(0.86, 0.88, 0.92), Color.WHITE, false)

	_box_mm(b, "tuong_kem", x_c - 0.056, y0 + 0.188, z0, x_c + 0.056, y0 + 0.740, z1, Color(0.90, 0.88, 0.86), Color(0.99, 0.98, 0.96), true)

	var lo_cp := Color(0.92, 0.89, 0.84)
	_box_mm(b, "da_mai_vang", x_c - 0.078, y0 + 0.740, z0, x_c + 0.078, y0 + 0.754, z1, Color(0.76, 0.73, 0.68), Color(0.86, 0.83, 0.78), true)
	_box_mm(b, "da_mai_vang", x_c - 0.098, y0 + 0.754, z0, x_c + 0.098, y0 + 0.774, z1, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x_c - 0.108, y0 + 0.774, z0, x_c + 0.108, y0 + 0.816, z1, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x_c - 0.098, y0 + 0.816, z0, x_c + 0.098, y0 + 0.836, z1, lo_cp, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", x_c - 0.080, y0 + 0.836, z0, x_c + 0.080, y0 + 0.848, z1, Color.WHITE, Color.WHITE, false)

	_inox_tube_z(b, z0, z1, x_c, y0 + 1.075, 0.025)
	var n_seg := clampi(int(roundf(span / 0.95)), 2, 7)
	for i in range(1, n_seg):
		var pz := lerpf(z0, z1, float(i) / float(n_seg))
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_c, y0 + 0.848, pz)), 12, 0.032, 0.020, 0.016, Color(0.78, 0.83, 0.90), Color.WHITE, true)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_c, y0 + 0.864, pz)), 12, 0.015, 0.015, 0.188, Color(0.78, 0.83, 0.90), Color.WHITE, false)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_c, y0 + 1.052, pz)), 12, 0.017, 0.023, 0.016, Color(0.82, 0.87, 0.94), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y0 + 1.075, z0)), 12, 0.034, 0.034, 0.014, Color(0.80, 0.85, 0.92), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x_c, y0 + 1.075, z1)), 12, 0.034, 0.034, 0.014, Color(0.80, 0.85, 0.92), Color.WHITE, true)


func _build_corridor_end_tall_window_z(b: Builder, cx: float, y0: float, z_w: float, dir_z: float) -> void:
	var hw := 0.34
	var y_win0 := y0 + 0.88
	var y_win1 := y0 + 2.66
	var f_t := 0.052
	var lo_dk := Color(0.32, 0.35, 0.40)
	var hi_dk := Color(0.56, 0.60, 0.66)

	_box_mm(b, "kinh_cua", cx - hw, y_win0, z_w + dir_z * 0.006, cx + hw, y_win1, z_w + dir_z * 0.014, Color(0.72, 0.80, 0.90), Color.WHITE, false)
	_box_mm(b, "khung_cua_xam", cx - hw - f_t, y_win1, z_w, cx + hw + f_t, y_win1 + f_t, z_w + dir_z * 0.052, lo_dk, hi_dk, true)
	_box_mm(b, "khung_cua_xam", cx - hw - f_t, y_win0 - f_t, z_w, cx + hw + f_t, y_win0, z_w + dir_z * 0.054, lo_dk, hi_dk, true)
	_box_mm(b, "bac_da_sang", cx - hw - f_t - 0.022, y_win0 - f_t - 0.032, z_w, cx + hw + f_t + 0.022, y_win0 - f_t, z_w + dir_z * 0.074, Color(0.78, 0.76, 0.74), Color(0.92, 0.90, 0.88), true)
	_box_mm(b, "khung_cua_xam", cx - hw - f_t, y_win0, z_w, cx - hw, y_win1, z_w + dir_z * 0.052, lo_dk, hi_dk, false)
	_box_mm(b, "khung_cua_xam", cx + hw, y_win0, z_w, cx + hw + f_t, y_win1, z_w + dir_z * 0.052, lo_dk, hi_dk, false)

	var sw := 0.024
	_box_mm(b, "khung_cua_xam", cx - hw, y_win0, z_w + dir_z * 0.022, cx - hw + sw, y_win1, z_w + dir_z * 0.042, lo_dk, hi_dk, false)
	_box_mm(b, "khung_cua_xam", cx + hw - sw, y_win0, z_w + dir_z * 0.022, cx + hw, y_win1, z_w + dir_z * 0.042, lo_dk, hi_dk, false)
	for ty_r: float in [0.36, 0.72]:
		var ym := lerpf(y_win0, y_win1, ty_r)
		_box_mm(b, "khung_cua_xam", cx - hw + sw, ym - 0.016, z_w + dir_z * 0.020, cx + hw - sw, ym + 0.016, z_w + dir_z * 0.044, lo_dk, hi_dk, true)
	_box_mm(b, "khung_cua_xam", cx - 0.010, y_win0, z_w + dir_z * 0.015, cx + 0.010, y_win1, z_w + dir_z * 0.021, lo_dk, hi_dk, false)


# Photo IMG_71711, courtyard-facing last bay of the east wing only. These
# screens are extruded, open concrete. No glazing, opaque backing or decal.
func _east_screen_cell(b: Builder, front: float, back: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var corners: Array[Vector2] = [Vector2(z0,y1),Vector2(z1,y1),Vector2(z1,y0),Vector2(z0,y0)]
	var mid := Vector2((z0+z1)*0.5,(y0+y1)*0.5)
	var key := "bong_gio_trang_kem"
	var skin := Color(0.97,0.975,0.96)
	var rear := Color(0.68,0.71,0.73)
	for wedge in 4:
		var tri: Array[Vector2] = [corners[wedge],corners[(wedge+1)%4],mid]
		if wedge == 0:
			# The upper triangle is solid. Left, bottom and right triangles are through-open.
			for xx: float in [front,back]:
				var n := Vector3.LEFT if xx==front else Vector3.RIGHT
				var c := skin if xx==front else rear
				_tri_auto(b,key,Vector3(xx,tri[0].y,tri[0].x),Vector3(xx,tri[1].y,tri[1].x),
						Vector3(xx,tri[2].y,tri[2].x),n,c,c,c)
			continue
		var centroid := (tri[0]+tri[1]+tri[2])/3.0
		var hole: Array[Vector2] = []
		for v: Vector2 in tri:
			hole.append(centroid.lerp(v,0.72))
		for i in 3:
			var k := (i+1)%3
			var hi := hole[i]
			var hk := hole[k]
			for xx: float in [front,back]:
				var n := Vector3.LEFT if xx==front else Vector3.RIGHT
				var c := skin if xx==front else rear
				_quad_auto(b,key,Vector3(xx,tri[i].y,tri[i].x),Vector3(xx,tri[k].y,tri[k].x),
						Vector3(xx,hk.y,hk.x),Vector3(xx,hi.y,hi.x),n,c,c)
			var inside := centroid-(hi+hk)*0.5
			_quad_auto(b,key,Vector3(front,hi.y,hi.x),Vector3(front,hk.y,hk.x),
					Vector3(back,hk.y,hk.x),Vector3(back,hi.y,hi.x),Vector3(0,inside.y,inside.x),rear,skin)

func _east_court_tower_panel(b: Builder, z0: float,z1: float,xc: float,base: float,ceil_y: float,level: int) -> void:
	var front := xc-0.35
	var back := xc-0.07
	var k := "bong_gio_trang_kem"
	var lo := Color(0.80,0.84,0.84)
	var hi := Color(0.98,0.98,0.96)
	var a := base+0.18
	if level==1:
		a=base+0.54
		# Broad cream plinth in front of the local pink return fascia.
		_box_mm(b,k,front-0.29,base-0.21,z0-0.10,back,a,z1+0.10,lo,hi,true)
	else:
		_box_mm(b,k,front-0.075,base-0.33,z0-0.018,back,a,z1+0.018,lo,hi,true)
	var top := ceil_y-0.065
	var cz0 := z0+0.67
	var cz1 := z1-0.67
	# Narrow white outer frames and two partition piers.
	for span: Vector2 in [Vector2(z0,z0+0.105),Vector2(cz0-0.11,cz0),Vector2(cz1,cz1+0.11),Vector2(z1-0.105,z1)]:
		_box_mm(b,k,front,a,span.x,back,top,span.y,lo,hi,false)
	_box_mm(b,k,front,a,z0+0.105,back,a+0.075,z1-0.105,lo,hi,true)
	_box_mm(b,k,front,top-0.075,z0+0.105,back,top,z1-0.105,lo,hi,true)
	var bottom := a+0.075
	var upper := top-0.075
	for row in 3:
		var y0 := lerpf(bottom,upper,row/3.0)
		var y1 := lerpf(bottom,upper,(row+1)/3.0)
		for col in 2:
			_east_screen_cell(b,front,back,lerpf(cz0,cz1,col/2.0),lerpf(cz0,cz1,(col+1)/2.0),y0,y1)
	for span: Vector2 in [Vector2(z0+0.105,cz0-0.11),Vector2(cz1+0.11,z1-0.105)]:
		for i in 9:
			var py := lerpf(bottom,upper,(float(i)+0.5)/9.0)
			b.box(k,Transform3D(Basis(Vector3.BACK,deg_to_rad(13.0)),Vector3((front+back)*0.5,py,(span.x+span.y)*0.5)),
					Vector3(back-front-0.012,0.077,span.y-span.x),lo,hi,true)

func _east_court_tower_gate(b: Builder, xc: float,z0: float,z1: float,y0: float) -> void:
	# The gate is recessed in the right-hand side of this bay; the left lane
	# remains open to the existing staircase, without modifying its flights.
	var x := xc+0.74
	var za := z0+1.15
	var zb := z1-0.09
	var bottom := y0+0.028
	var top := y0+2.66
	var k := "khung_cua_xam_than"
	# Local two-riser threshold (max projection .48 m, same old footprint).
	var sill0 := z0+0.12
	var sill1 := z1-0.10
	_box_mm(b,"gach_them_hong_be",X_E_CORR_START-0.48,0.01,sill0,X_E_CORR_START,0.16,sill1,Color(0.77,0.73,0.70),Color.WHITE,true)
	_box_mm(b,"gach_them_hong_be",X_E_CORR_START-0.26,0.16,sill0,X_E_CORR_START,0.305,sill1,Color(0.82,0.78,0.73),Color.WHITE,true)
	_box_mm(b,"gach_hanh_lang_kem",X_E_CORR_START-0.085,0.305,sill0,X_E_CORR_START,y0,sill1,Color(0.86,0.83,0.78),Color.WHITE,true)
	var lo := Color(0.56,0.58,0.57)
	var hi := Color(0.78,0.81,0.79)
	_box_mm(b,k,x-0.063,y0,za-0.045,x+0.063,top+0.06,za,lo,hi,false)
	_box_mm(b,k,x-0.063,y0,zb,x+0.063,top+0.06,zb+0.045,lo,hi,false)
	_box_mm(b,k,x-0.063,top,za,x+0.063,top+0.06,zb,lo,hi,true)
	_box_mm(b,k,x-0.052,y0,za,x+0.052,bottom,zb,lo,hi,true)
	_box_mm(b,"cot_trang",x-0.08,top+0.06,za-0.045,x+0.095,y0+3.17,zb+0.045,Color(0.68,0.71,0.70),Color(0.85,0.87,0.84),true)
	for i in 20:
		var za_i := lerpf(za,zb,i/20.0)
		var zb_i := lerpf(za,zb,(i+1)/20.0)
		var mid := (za_i+zb_i)*0.5
		# Folded galvanized leaves, not widely-spaced black prison bars. Two
		# differently angled faces catch daylight; a narrow gap remains per fold.
		var az := za_i+0.008
		var bz := zb_i-0.008
		var leaf := "thep_ma_kem"
		var pale := Color(0.70,0.73,0.72)
		var recessed := Color(0.40,0.44,0.44)
		_quad_auto(b,leaf,Vector3(x+0.012,bottom,az),Vector3(x-0.032,bottom,mid),
				Vector3(x-0.032,top,mid),Vector3(x+0.012,top,az),Vector3.LEFT,recessed,pale)
		_quad_auto(b,leaf,Vector3(x-0.032,bottom,mid),Vector3(x+0.015,bottom,bz),
				Vector3(x+0.015,top,bz),Vector3(x-0.032,top,mid),Vector3.LEFT,pale,recessed)
		for hh in [0.60,1.30,2.02]:
			_beam_between(b,k,Vector3(x-0.038,bottom+hh,za_i),Vector3(x-0.038,bottom+hh+0.12,zb_i),
					0.012,0.014,lo,hi,true)
			_beam_between(b,k,Vector3(x-0.04,bottom+hh+0.12,za_i),Vector3(x-0.04,bottom+hh,zb_i),
					0.012,0.014,lo,hi,true)

func _build_loggia_f2_bay_x(
	b: Builder,
	b_glass: Builder,
	z0: float,
	z1: float,
	x_c: float,
	y0: float,
	y_top: float,
	dir_x: float
) -> void:
	if z1 - z0 < 0.90:
		return
	var lo_w := Color(0.92, 0.90, 0.87)
	var hi_w := Color(0.99, 0.98, 0.96)
	var wy0 := y0 + 0.62
	var wy1 := minf(y0 + 2.60, y_top - 0.04)
	var pier_w := 0.24
	var wz0 := z0 + pier_w
	var wz1 := z1 - pier_w

	# 1. Đóng kín 100% tường trong nhà: bệ tường dưới [y0..wy0], 2 má tường cạnh cột, dầm tường trên [wy1..y_top] (0% khe hở trời)
	_box_mm(b, "tuong_kem", x_c - 0.085, y0, z0, x_c + 0.085, wy0, z1, lo_w, hi_w, false)
	var x_sk0 := minf(x_c + dir_x * 0.085, x_c + dir_x * 0.097)
	var x_sk1 := maxf(x_c + dir_x * 0.085, x_c + dir_x * 0.097)
	_box_mm(b, "gach_len_tuong_be", x_sk0, y0, z0, x_sk1, y0 + 0.11, z1, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x_c - 0.098, wy0 - 0.025, wz0 - 0.02, x_c + 0.098, wy0, wz1 + 0.02, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "tuong_kem", x_c - 0.085, wy0, z0, x_c + 0.085, wy1, wz0, lo_w, hi_w, false)
	_box_mm(b, "tuong_kem", x_c - 0.085, wy0, wz1, x_c + 0.085, wy1, z1, lo_w, hi_w, false)
	if y_top > wy1 + 0.01:
		_box_mm(b, "tuong_kem", x_c - 0.085, wy1, z0, x_c + 0.085, y_top, z1, lo_w, hi_w, true)

	# 2. Cửa sổ kính khung xám than trầm: 4 cột x 2 hàng chính + 1 hàng ô lật thấp dưới đáy [wz0..wz1, wy0..wy1] (#10)
	var lo_dk := Color(0.86, 0.87, 0.88)
	var hi_dk := Color.WHITE
	var y_hop := wy0 + 0.32
	var y_mid := 0.5 * (y_hop + wy1 - 0.044)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.054, wy0, wz0, x_c + 0.054, wy0 + 0.044, wz1, lo_dk, hi_dk, true)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.054, wy1 - 0.044, wz0, x_c + 0.054, wy1, wz1, lo_dk, hi_dk, true)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.054, wy0 + 0.044, wz0, x_c + 0.054, wy1 - 0.044, wz0 + 0.042, lo_dk, hi_dk, false)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.054, wy0 + 0.044, wz1 - 0.042, x_c + 0.054, wy1 - 0.044, wz1, lo_dk, hi_dk, false)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.050, y_hop - 0.018, wz0 + 0.042, x_c + 0.050, y_hop + 0.018, wz1 - 0.042, lo_dk, hi_dk, true)
	_box_mm(b, "khung_cua_xam_than", x_c - 0.044, y_mid - 0.018, wz0 + 0.042, x_c + 0.044, y_mid + 0.018, wz1 - 0.042, lo_dk, hi_dk, true)
	for c_i in range(1, 4):
		var pz := lerpf(wz0 + 0.042, wz1 - 0.042, float(c_i) / 4.0)
		_box_mm(b, "khung_cua_xam_than", x_c - 0.044, wy0 + 0.044, pz - 0.017, x_c + 0.044, wy1 - 0.044, pz + 0.017, lo_dk, hi_dk, false)
	_box_mm(b_glass, "kinh_lay_sang", x_c - 0.014, wy0 + 0.044, wz0 + 0.042, x_c + 0.014, wy1 - 0.044, wz1 - 0.042, Color(0.88, 0.94, 0.99), Color.WHITE, false)


func _build_loggia_f3_bay_x(
	b: Builder,
	b_glass: Builder,
	z0: float,
	z1: float,
	x_c: float,
	y0: float,
	y_top: float,
	dir_x: float
) -> void:
	if z1 - z0 < 0.65:
		return
	var lo_w := Color(0.92, 0.90, 0.87)
	var hi_w := Color(0.99, 0.98, 0.96)
	var wy0 := y0 + 0.62
	var wy1 := minf(y0 + 2.60, y_top - 0.04)
	var pier_w := 0.24
	var wz0 := z0 + pier_w
	var wz1 := z1 - pier_w

	# 1. Đóng kín 100% tường trong nhà: bệ tường dưới [y0..wy0], 2 má tường cạnh cột, dầm tường trên [wy1..y_top] (#11)
	_box_mm(b, "tuong_kem", x_c - 0.085, y0, z0, x_c + 0.085, wy0, z1, lo_w, hi_w, false)
	var x_sk0 := minf(x_c + dir_x * 0.085, x_c + dir_x * 0.097)
	var x_sk1 := maxf(x_c + dir_x * 0.085, x_c + dir_x * 0.097)
	_box_mm(b, "gach_len_tuong_be", x_sk0, y0, z0, x_sk1, y0 + 0.11, z1, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x_c - 0.098, wy0 - 0.025, wz0 - 0.02, x_c + 0.098, wy0, wz1 + 0.02, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "tuong_kem", x_c - 0.085, wy0, z0, x_c + 0.085, wy1, wz0, lo_w, hi_w, false)
	_box_mm(b, "tuong_kem", x_c - 0.085, wy0, wz1, x_c + 0.085, wy1, z1, lo_w, hi_w, false)
	if y_top > wy1 + 0.01:
		_box_mm(b, "tuong_kem", x_c - 0.085, wy1, z0, x_c + 0.085, y_top, z1, lo_w, hi_w, true)

	# 2. Cửa sổ kính khung nhôm xám 6 cột x 4 hàng kín khít trong [wz0..wz1, wy0..wy1] (#11)
	var lo_fr := Color(0.72, 0.76, 0.82)
	var hi_fr := Color(0.92, 0.95, 0.98)
	_box_mm(b, "khung_nhom_bac_sang", x_c - 0.054, wy0, wz0, x_c + 0.054, wy0 + 0.044, wz1, lo_fr, hi_fr, true)
	_box_mm(b, "khung_nhom_bac_sang", x_c - 0.054, wy1 - 0.044, wz0, x_c + 0.054, wy1, wz1, lo_fr, hi_fr, true)
	_box_mm(b, "khung_nhom_bac_sang", x_c - 0.054, wy0 + 0.044, wz0, x_c + 0.054, wy1 - 0.044, wz0 + 0.042, lo_fr, hi_fr, false)
	_box_mm(b, "khung_nhom_bac_sang", x_c - 0.054, wy0 + 0.044, wz1 - 0.042, x_c + 0.054, wy1 - 0.044, wz1, lo_fr, hi_fr, false)
	for c_i in range(1, 6):
		var pz := lerpf(wz0 + 0.042, wz1 - 0.042, float(c_i) / 6.0)
		var hw_z := 0.022 if (c_i == 2 or c_i == 4) else 0.014
		_box_mm(b, "khung_nhom_bac_sang", x_c - 0.044, wy0 + 0.044, pz - hw_z, x_c + 0.044, wy1 - 0.044, pz + hw_z, lo_fr, hi_fr, false)
	for r_i in range(1, 4):
		var py := lerpf(wy0 + 0.044, wy1 - 0.044, float(r_i) / 4.0)
		var hh_y := 0.020 if r_i == 2 else 0.013
		_box_mm(b, "khung_nhom_bac_sang", x_c - 0.038, py - hh_y, wz0 + 0.042, x_c + 0.038, py + hh_y, wz1 - 0.042, lo_fr, hi_fr, true)
	_box_mm(b_glass, "kinh_lay_sang", x_c - 0.014, wy0 + 0.044, wz0 + 0.042, x_c + 0.014, wy1 - 0.044, wz1 - 0.042, Color(0.88, 0.94, 0.99), Color.WHITE, false)


func _build_f3_pier_wall_box_x(b: Builder, x_wall: float, dir_x: float, cz: float, cy: float) -> void:
	# Hộp tủ điện / báo cháy trắng nhỏ gắn trụ vách buồng thang tầng 3 (#11)
	var x0 := minf(x_wall, x_wall + dir_x * 0.062)
	var x1 := maxf(x_wall, x_wall + dir_x * 0.062)
	var xd0 := minf(x_wall + dir_x * 0.062, x_wall + dir_x * 0.072)
	var xd1 := maxf(x_wall + dir_x * 0.062, x_wall + dir_x * 0.072)
	var xl0 := minf(x_wall + dir_x * 0.072, x_wall + dir_x * 0.080)
	var xl1 := maxf(x_wall + dir_x * 0.072, x_wall + dir_x * 0.080)
	_box_mm(b, "lam_trang_sang", x0, cy - 0.18, cz - 0.14, x1, cy + 0.18, cz + 0.14, Color(0.86, 0.89, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", xd0, cy - 0.155, cz - 0.115, xd1, cy + 0.155, cz + 0.115, Color(0.92, 0.94, 0.98), Color.WHITE, true)
	_box_mm(b, "khung_cua_xam", xl0, cy - 0.035, cz + 0.075, xl1, cy + 0.035, cz + 0.095, Color(0.45, 0.50, 0.56), Color.WHITE, true)
	_box_mm(b, "da_mai_do", xl0, cy + 0.09, cz - 0.09, xl1, cy + 0.12, cz - 0.06, Color.WHITE, Color.WHITE, true)


func _build_open_corridor_stair_door(
	b: Builder,
	b_glass: Builder,
	x_hinge: float,
	z_hinge: float,
	x_tip: float,
	z_tip: float,
	y0: float
) -> void:
	var dx := x_tip - x_hinge
	var dz := z_tip - z_hinge
	var w_len := sqrt(dx * dx + dz * dz)
	if w_len < 0.30:
		return
	var yaw := atan2(-dz, dx)
	var bas := Basis(Vector3.UP, yaw)
	var ux := bas.x
	var nz := bas.z
	var c_mid := Vector3(x_hinge + dx * 0.5, 0.0, z_hinge + dz * 0.5)
	var y_b := y0 + 0.015
	var y_t := y0 + 2.235
	var thk := 0.042
	var hw := w_len * 0.5
	var lo_p := Color(0.90, 0.90, 0.89)
	var hi_p := Color(1.0, 1.0, 0.99)
	var lo_f := Color(0.84, 0.85, 0.84)
	var hi_f := Color(0.97, 0.97, 0.96)
	var y_spl := y_b + 0.86

	# 1. Pano sắt đặc dưới cao 0.86 m + khung gờ chỉ nổi hai mặt (xám trắng ngà sơn dầu #b4b8b4..#ecefe9)
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, y_spl - 0.43, c_mid.z)), Vector3(w_len, 0.86, thk), lo_p, hi_p, true)
	for sgn: float in [-1.0, 1.0]:
		var off := nz * (thk * 0.5 + 0.003) * sgn
		b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, y_b + 0.038, c_mid.z) + off), Vector3(w_len - 0.08, 0.030, 0.006), lo_f, hi_f, true)
		b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, y_spl - 0.038, c_mid.z) + off), Vector3(w_len - 0.08, 0.030, 0.006), lo_f, hi_f, true)
		b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x + ux.x * (-hw + 0.044), y_spl - 0.43, c_mid.z + ux.z * (-hw + 0.044)) + off), Vector3(0.030, 0.86 - 0.076, 0.006), lo_f, hi_f, true)
		b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x + ux.x * (hw - 0.044), y_spl - 0.43, c_mid.z + ux.z * (hw - 0.044)) + off), Vector3(0.030, 0.86 - 0.076, 0.006), lo_f, hi_f, true)

	# 2. Phần trên 0.86..2.22 m: khung bao + đố sắt mảnh chia 2 cột x 3 hàng = 6 ô kính
	var y_in0 := y_spl + 0.050
	var y_in1 := y_t - 0.050
	var inner_w := w_len - 0.100
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x + ux.x * (-hw + 0.025), 0.5 * (y_spl + y_t), c_mid.z + ux.z * (-hw + 0.025))), Vector3(0.050, y_t - y_spl, thk), lo_f, hi_f, true)
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x + ux.x * (hw - 0.025), 0.5 * (y_spl + y_t), c_mid.z + ux.z * (hw - 0.025))), Vector3(0.050, y_t - y_spl, thk), lo_f, hi_f, true)
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, y_spl + 0.025, c_mid.z)), Vector3(w_len, 0.050, thk), lo_f, hi_f, true)
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, y_t - 0.025, c_mid.z)), Vector3(w_len, 0.050, thk), lo_f, hi_f, true)
	b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, 0.5 * (y_in0 + y_in1), c_mid.z)), Vector3(0.036, y_in1 - y_in0, thk), lo_f, hi_f, true)
	for r_i in range(1, 3):
		var py := lerpf(y_in0, y_in1, float(r_i) / 3.0)
		b.box("cua_sat_trang_nga", Transform3D(bas, Vector3(c_mid.x, py, c_mid.z)), Vector3(inner_w, 0.028, thk), lo_f, hi_f, true)

	# 3. 6 ô kính trong suốt (2 cột x 3 hàng)
	for c_i in range(2):
		var lx := -inner_w * 0.25 + inner_w * 0.5 * float(c_i)
		for r_i in range(3):
			var ya := lerpf(y_in0, y_in1, float(r_i) / 3.0)
			var yb := lerpf(y_in0, y_in1, float(r_i + 1) / 3.0)
			var pane_h := (yb - ya) - 0.032
			if pane_h <= 0.02:
				continue
			var cy_p := 0.5 * (ya + yb)
			b_glass.box("kinh_lay_sang", Transform3D(bas, Vector3(c_mid.x + ux.x * lx, cy_p, c_mid.z + ux.z * lx)), Vector3(inner_w * 0.5 - 0.044, pane_h, 0.012), Color(0.88, 0.94, 0.99), Color.WHITE, false)

	# 4. 3 bản lề trụ bạc dọc trục (x_hinge, z_hinge)
	for h_y: float in [y_b + 0.12, y_b + 1.05, y_t - 0.12]:
		_box_mm(b, "inox_bong", x_hinge - 0.017, h_y - 0.06, z_hinge - 0.017, x_hinge + 0.017, h_y + 0.06, z_hinge + 0.017, Color(0.74, 0.80, 0.90), Color.WHITE, true)

	# 5. Tay nắm inox ở mép mở (x_tip, z_tip) hai mặt cánh
	for sgn: float in [-1.0, 1.0]:
		var off_h := nz * 0.048 * sgn
		b.box("inox_bong", Transform3D(bas, Vector3(x_tip - ux.x * 0.075, y0 + 1.02, z_tip - ux.z * 0.075) + off_h), Vector3(0.030, 0.180, 0.026), Color(0.78, 0.84, 0.94), Color.WHITE, true)
		b.box("inox_bong", Transform3D(bas, Vector3(x_tip - ux.x * 0.075, y0 + 1.13, z_tip - ux.z * 0.075) + off_h * 0.55), Vector3(0.030, 0.024, 0.044), Color(0.78, 0.84, 0.94), Color.WHITE, true)


func _build_wall_sanitizer_z(b: Builder, cx: float, cy: float, z_wall: float, dir_z: float) -> void:
	# Khay đỡ chữ L xám đen gắn tường + thân bình nhựa sáng + cổ & vòi nhấn
	var lo_k := Color(0.20, 0.21, 0.23)
	var hi_k := Color(0.44, 0.46, 0.49)
	var lo_b := Color(0.86, 0.88, 0.90)
	var hi_b := Color(0.99, 1.0, 1.0)
	var z_t0 := minf(z_wall, z_wall + dir_z * 0.130)
	var z_t1 := maxf(z_wall, z_wall + dir_z * 0.130)
	var z_lip0 := minf(z_wall + dir_z * 0.118, z_wall + dir_z * 0.130)
	var z_lip1 := maxf(z_wall + dir_z * 0.118, z_wall + dir_z * 0.130)
	var z_bk0 := minf(z_wall, z_wall + dir_z * 0.014)
	var z_bk1 := maxf(z_wall, z_wall + dir_z * 0.014)
	var z_p0 := minf(z_wall + dir_z * 0.026, z_wall + dir_z * 0.101)
	var z_p1 := maxf(z_wall + dir_z * 0.026, z_wall + dir_z * 0.101)
	var z_n0 := minf(z_wall + dir_z * 0.044, z_wall + dir_z * 0.086)
	var z_n1 := maxf(z_wall + dir_z * 0.044, z_wall + dir_z * 0.086)
	_box_mm(b, "khoa_den_cua_xep", cx - 0.068, cy, z_t0, cx + 0.068, cy + 0.012, z_t1, lo_k, hi_k, true)
	_box_mm(b, "khoa_den_cua_xep", cx - 0.068, cy + 0.012, z_lip0, cx + 0.068, cy + 0.036, z_lip1, lo_k, hi_k, true)
	_box_mm(b, "khoa_den_cua_xep", cx - 0.068, cy + 0.012, z_bk0, cx + 0.068, cy + 0.092, z_bk1, lo_k, hi_k, true)
	_box_mm(b, "chai_sat_khuan", cx - 0.0425, cy + 0.012, z_p0, cx + 0.0425, cy + 0.172, z_p1, lo_b, hi_b, true)
	_box_mm(b, "chai_sat_khuan", cx - 0.028, cy + 0.172, z_n0, cx + 0.028, cy + 0.190, z_n1, lo_b, hi_b, true)
	_box_mm(b, "lam_trang_sang", cx - 0.016, cy + 0.190, z_n0 + 0.004, cx + 0.016, cy + 0.214, z_n1 - 0.004, lo_b, hi_b, true)
	var z_sp0 := minf(z_wall + dir_z * 0.065, z_wall + dir_z * 0.122)
	var z_sp1 := maxf(z_wall + dir_z * 0.065, z_wall + dir_z * 0.122)
	_box_mm(b, "lam_trang_sang", cx - 0.012, cy + 0.200, z_sp0, cx + 0.012, cy + 0.216, z_sp1, lo_b, hi_b, true)


func _build_corridor_bench_z(b: Builder, x0: float, x1: float, z_c: float, y0: float, _dir_z_out: float = 1.0, lift: float = 0.0) -> void:
	var span := x1 - x0
	if span < 0.25:
		return
	var lo_cb := Color(0.90, 0.89, 0.86)
	var hi_cb := Color(0.99, 0.98, 0.95)
	var lo_pr := Color(0.88, 0.87, 0.84)
	var hi_pr := Color(0.98, 0.97, 0.94)
	# Gờ chắn thấp căn đúng tâm trục cột ±0.085u + 2 chân ghế mảnh 0.11u mở 3 ô thoáng xuyên sáng (Góc 08 Action 2: IMG_5265)
	_box_mm(b, "cot_trang", x0, y0, z_c - 0.085, x1, y0 + 0.095, z_c + 0.085, lo_cb, hi_cb, false)
	if span >= 2.0:
		for t_l: float in [1.0 / 3.0, 2.0 / 3.0]:
			var px := lerpf(x0, x1, t_l)
			_box_mm(b, "cot_trang", px - 0.055, y0, z_c - 0.155, px + 0.055, y0 + 0.362 + lift, z_c - 0.085, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", px - 0.055, y0 + 0.095, z_c - 0.085, px + 0.055, y0 + 0.362 + lift, z_c + 0.085, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", px - 0.055, y0, z_c + 0.085, px + 0.055, y0 + 0.362 + lift, z_c + 0.155, lo_pr, hi_pr, false)
	elif span >= 0.70:
		for px_e: float in [x0 + 0.055, x1 - 0.055]:
			_box_mm(b, "cot_trang", px_e - 0.055, y0, z_c - 0.155, px_e + 0.055, y0 + 0.362 + lift, z_c - 0.085, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", px_e - 0.055, y0 + 0.095, z_c - 0.085, px_e + 0.055, y0 + 0.362 + lift, z_c + 0.085, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", px_e - 0.055, y0, z_c + 0.085, px_e + 0.055, y0 + 0.362 + lift, z_c + 0.155, lo_pr, hi_pr, false)
	else:
		_box_mm(b, "cot_trang", x0, y0 + 0.095, z_c - 0.12, x1, y0 + 0.362 + lift, z_c + 0.12, lo_pr, hi_pr, false)
	# Mặt ghế đá mài vàng 3 lớp bo mép disjoint Y (bottom = true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.362 + lift, z_c - 0.165, x1, y0 + 0.374 + lift, z_c + 0.165, Color(0.78, 0.74, 0.66), Color(0.88, 0.84, 0.76), true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.374 + lift, z_c - 0.215, x1, y0 + 0.432 + lift, z_c + 0.215, Color(0.92, 0.88, 0.80), Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.432 + lift, z_c - 0.208, x1, y0 + 0.442 + lift, z_c + 0.208, Color(0.96, 0.94, 0.88), Color.WHITE, false)


func _build_corridor_bench_x(b: Builder, z0: float, z1: float, x_c: float, y0: float, _dir_x_out: float = 1.0, lift: float = 0.0) -> void:
	var span := z1 - z0
	# Broader rectangular masonry piers, recessed below the chamfered continuous cap.
	var support_half := 0.165 if lift > 0.0 else 0.055
	if span < 0.25:
		return
	var lo_cb := Color(0.90, 0.89, 0.86)
	var hi_cb := Color(0.99, 0.98, 0.95)
	var lo_pr := Color(0.88, 0.87, 0.84)
	var hi_pr := Color(0.98, 0.97, 0.94)
	_box_mm(b, "cot_trang", x_c - 0.085, y0, z0, x_c + 0.085, y0 + 0.095, z1, lo_cb, hi_cb, false)
	if span >= 2.0:
		for t_l: float in [1.0 / 3.0, 2.0 / 3.0]:
			var pz := lerpf(z0, z1, t_l)
			_box_mm(b, "cot_trang", x_c - 0.155, y0, pz - support_half, x_c - 0.085, y0 + 0.362 + lift, pz + support_half, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", x_c - 0.085, y0 + 0.095, pz - support_half, x_c + 0.085, y0 + 0.362 + lift, pz + support_half, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", x_c + 0.085, y0, pz - support_half, x_c + 0.155, y0 + 0.362 + lift, pz + support_half, lo_pr, hi_pr, false)
	elif span >= 0.70:
		for pz_e: float in [z0 + 0.055, z1 - 0.055]:
			_box_mm(b, "cot_trang", x_c - 0.155, y0, pz_e - 0.055, x_c - 0.085, y0 + 0.362 + lift, pz_e + 0.055, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", x_c - 0.085, y0 + 0.095, pz_e - 0.055, x_c + 0.085, y0 + 0.362 + lift, pz_e + 0.055, lo_pr, hi_pr, false)
			_box_mm(b, "cot_trang", x_c + 0.085, y0, pz_e - 0.055, x_c + 0.155, y0 + 0.362 + lift, pz_e + 0.055, lo_pr, hi_pr, false)
	else:
		_box_mm(b, "cot_trang", x_c - 0.12, y0 + 0.095, z0, x_c + 0.12, y0 + 0.362 + lift, z1, lo_pr, hi_pr, false)
	_box_mm(b, "da_mai_vang", x_c - 0.165, y0 + 0.362 + lift, z0, x_c + 0.165, y0 + 0.374 + lift, z1, Color(0.78, 0.74, 0.66), Color(0.88, 0.84, 0.76), true)
	_box_mm(b, "da_mai_vang", x_c - 0.215, y0 + 0.374 + lift, z0, x_c + 0.215, y0 + 0.432 + lift, z1, Color(0.92, 0.88, 0.80), Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x_c - 0.208, y0 + 0.432 + lift, z0, x_c + 0.208, y0 + 0.442 + lift, z1, Color(0.96, 0.94, 0.88), Color.WHITE, false)


# =============================================================================
# Cửa lớp 2 cánh panô huỳnh nổi + kính 3x3, cửa sổ 3 khoang song sắt & biển PHÒNG (Góc 08, 09, 10)
# =============================================================================

func _build_window_z(b: Builder, cx: float, cy: float, w: float, h: float, z_wall: float, dir_z: float) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var f_t := 0.068
	var lo_f := Color(0.78, 0.81, 0.84)
	var hi_f := Color(0.92, 0.94, 0.96)
	var lo_s := Color(0.84, 0.87, 0.90)
	var hi_s := Color(0.96, 0.98, 1.0)
	var lo_b := Color(0.74, 0.78, 0.82)
	var hi_b := Color(0.91, 0.93, 0.96)

	# Lớp kính nền lùi d in [0.006 .. 0.015]
	_box_mm(b, "kinh_cua", cx - hw, cy - hh, z_wall + dir_z * 0.006, cx + hw, cy + hh, z_wall + dir_z * 0.015, Color(0.88, 0.92, 0.96), Color.WHITE, false)

	# Khung bao ngoài 4 cạnh độ nhô chuẩn 0.052m + bệ cửa bac_da_sang chống cháy nắng (disjoint Y 100%, bottom = true)
	_box_mm(b, "khung_cua_go_xam", cx - hw - f_t - 0.010, cy + hh, z_wall, cx + hw + f_t + 0.010, cy + hh + f_t, z_wall + dir_z * 0.056, lo_f, hi_f, true)
	_box_mm(b, "khung_cua_go_xam", cx - hw - f_t, cy - hh, z_wall, cx - hw, cy + hh, z_wall + dir_z * 0.052, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", cx + hw, cy - hh, z_wall, cx + hw + f_t, cy + hh, z_wall + dir_z * 0.052, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", cx - hw - f_t, cy - hh - f_t, z_wall, cx + hw + f_t, cy - hh, z_wall + dir_z * 0.058, lo_f, hi_f, true)
	_box_mm(b, "bac_da_sang", cx - hw - f_t - 0.036, cy - hh - f_t - 0.038, z_wall, cx + hw + f_t + 0.036, cy - hh - f_t, z_wall + dir_z * 0.088, Color(0.76, 0.74, 0.72), Color(0.90, 0.88, 0.86), true)

	# Đố ngang ô thoáng trên & 2 đố đứng tách 2 đoạn rời trên/dưới khớp T 0% chồng thể tích
	var y_tr_lo := cy + hh * 0.486
	var y_tr_hi := minf(cy + hh - 0.14, y_tr_lo + 0.060)
	_box_mm(b, "cua_xanh_xam", cx - hw, y_tr_lo, z_wall + dir_z * 0.016, cx + hw, y_tr_hi, z_wall + dir_z * 0.048, lo_f, hi_f, true)
	var m1 := cx - w / 6.0
	var m2 := cx + w / 6.0
	var mw := 0.024
	for mx_m: float in [m1, m2]:
		_box_mm(b, "cua_xanh_xam", mx_m - mw, cy - hh, z_wall + dir_z * 0.016, mx_m + mw, y_tr_lo, z_wall + dir_z * 0.048, lo_f, hi_f, false)
		_box_mm(b, "cua_xanh_xam", mx_m - mw, y_tr_hi, z_wall + dir_z * 0.016, mx_m + mw, cy + hh, z_wall + dir_z * 0.048, lo_f, hi_f, false)

	var cols_w: Array = [[cx - hw, m1 - mw], [m1 + mw, m2 - mw], [m2 + mw, cx + hw]]
	var sw := 0.022
	var zb_v0 := z_wall + dir_z * 0.016
	var zb_v1 := z_wall + dir_z * 0.021
	var zb_h0 := z_wall + dir_z * 0.021
	var zb_h1 := z_wall + dir_z * 0.026
	var zs0 := z_wall + dir_z * 0.026
	var zs1 := z_wall + dir_z * 0.038
	for col_pair: Array in cols_w:
		var ca: float = col_pair[0]
		var cb: float = col_pair[1]
		if cb - ca < 0.08:
			continue
		_box_mm(b, "cua_xanh_xam", ca, cy - hh, zs0, ca + sw, y_tr_lo, zs1, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", cb - sw, cy - hh, zs0, cb, y_tr_lo, zs1, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", ca + sw, cy - hh, zs0, cb - sw, cy - hh + sw, zs1, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", ca + sw, y_tr_lo - sw, zs0, cb - sw, y_tr_lo, zs1, lo_s, hi_s, true)

		_box_mm(b, "cua_xanh_xam", ca, y_tr_hi, zs0, ca + sw, cy + hh, zs1, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", cb - sw, y_tr_hi, zs0, cb, cy + hh, zs1, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", ca + sw, y_tr_hi, zs0, cb - sw, y_tr_hi + sw, zs1, lo_s, hi_s, true)
		_box_mm(b, "cua_xanh_xam", ca + sw, cy + hh - sw, zs0, cb - sw, cy + hh, zs1, lo_s, hi_s, true)

		# Song sắt chữ nhật ngang thoáng: 1 thanh đứng giữa + 6 thanh ngang dưới + 2 thanh ngang ô thoáng hàn chồng lớp (0% Z-fighting)
		var ga := ca + sw
		var gb := cb - sw
		var xv := 0.5 * (ga + gb)
		_box_mm(b, "lam_trang_sang", xv - 0.0055, cy - hh + sw, zb_v0, xv + 0.0055, y_tr_lo - sw, zb_v1, lo_b, hi_b, false)
		_box_mm(b, "lam_trang_sang", xv - 0.0055, y_tr_hi + sw, zb_v0, xv + 0.0055, cy + hh - sw, zb_v1, lo_b, hi_b, false)
		for rh in range(1, 7):
			var yh := lerpf(cy - hh + sw, y_tr_lo - sw, float(rh) / 7.0)
			_box_mm(b, "lam_trang_sang", ga, yh - 0.0055, zb_h0, gb, yh + 0.0055, zb_h1, lo_b, hi_b, true)
		for rt in range(1, 3):
			var yt := lerpf(y_tr_hi + sw, cy + hh - sw, float(rt) / 3.0)
			_box_mm(b, "lam_trang_sang", ga, yt - 0.0055, zb_h0, gb, yt + 0.0055, zb_h1, lo_b, hi_b, true)


func _build_window_x(b: Builder, cz: float, cy: float, w: float, h: float, x_wall: float, dir_x: float) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var f_t := 0.068
	var lo_f := Color(0.78, 0.81, 0.84)
	var hi_f := Color(0.92, 0.94, 0.96)
	var lo_s := Color(0.84, 0.87, 0.90)
	var hi_s := Color(0.96, 0.98, 1.0)
	var lo_b := Color(0.74, 0.78, 0.82)
	var hi_b := Color(0.91, 0.93, 0.96)

	_box_mm(b, "kinh_cua", x_wall + dir_x * 0.006, cy - hh, cz - hw, x_wall + dir_x * 0.015, cy + hh, cz + hw, Color(0.88, 0.92, 0.96), Color.WHITE, false)

	_box_mm(b, "khung_cua_go_xam", x_wall, cy + hh, cz - hw - f_t - 0.010, x_wall + dir_x * 0.056, cy + hh + f_t, cz + hw + f_t + 0.010, lo_f, hi_f, true)
	_box_mm(b, "khung_cua_go_xam", x_wall, cy - hh, cz - hw - f_t, x_wall + dir_x * 0.052, cy + hh, cz - hw, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", x_wall, cy - hh, cz + hw, x_wall + dir_x * 0.052, cy + hh, cz + hw + f_t, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", x_wall, cy - hh - f_t, cz - hw - f_t, x_wall + dir_x * 0.058, cy - hh, cz + hw + f_t, lo_f, hi_f, true)
	_box_mm(b, "bac_da_sang", x_wall, cy - hh - f_t - 0.038, cz - hw - f_t - 0.036, x_wall + dir_x * 0.088, cy - hh - f_t, cz + hw + f_t + 0.036, Color(0.76, 0.74, 0.72), Color(0.90, 0.88, 0.86), true)

	var y_tr_lo := cy + hh * 0.486
	var y_tr_hi := minf(cy + hh - 0.14, y_tr_lo + 0.060)
	_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.016, y_tr_lo, cz - hw, x_wall + dir_x * 0.048, y_tr_hi, cz + hw, lo_f, hi_f, true)
	var m1 := cz - w / 6.0
	var m2 := cz + w / 6.0
	var mw := 0.024
	for mz_m: float in [m1, m2]:
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.016, cy - hh, mz_m - mw, x_wall + dir_x * 0.048, y_tr_lo, mz_m + mw, lo_f, hi_f, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.016, y_tr_hi, mz_m - mw, x_wall + dir_x * 0.048, cy + hh, mz_m + mw, lo_f, hi_f, false)

	var cols_w: Array = [[cz - hw, m1 - mw], [m1 + mw, m2 - mw], [m2 + mw, cz + hw]]
	var sw := 0.022
	var xb_v0 := x_wall + dir_x * 0.016
	var xb_v1 := x_wall + dir_x * 0.021
	var xb_h0 := x_wall + dir_x * 0.021
	var xb_h1 := x_wall + dir_x * 0.026
	var xs0 := x_wall + dir_x * 0.026
	var xs1 := x_wall + dir_x * 0.038
	for col_pair: Array in cols_w:
		var ca: float = col_pair[0]
		var cb: float = col_pair[1]
		if cb - ca < 0.08:
			continue
		_box_mm(b, "cua_xanh_xam", xs0, cy - hh, ca, xs1, y_tr_lo, ca + sw, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", xs0, cy - hh, cb - sw, xs1, y_tr_lo, cb, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", xs0, cy - hh, ca + sw, xs1, cy - hh + sw, cb - sw, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", xs0, y_tr_lo - sw, ca + sw, xs1, y_tr_lo, cb - sw, lo_s, hi_s, true)

		_box_mm(b, "cua_xanh_xam", xs0, y_tr_hi, ca, xs1, cy + hh, ca + sw, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", xs0, y_tr_hi, cb - sw, xs1, cy + hh, cb, lo_s, hi_s, false)
		_box_mm(b, "cua_xanh_xam", xs0, y_tr_hi, ca + sw, xs1, y_tr_hi + sw, cb - sw, lo_s, hi_s, true)
		_box_mm(b, "cua_xanh_xam", xs0, cy + hh - sw, ca + sw, xs1, cy + hh, cb - sw, lo_s, hi_s, true)

		var ga := ca + sw
		var gb := cb - sw
		var zv := 0.5 * (ga + gb)
		_box_mm(b, "lam_trang_sang", xb_v0, cy - hh + sw, zv - 0.0055, xb_v1, y_tr_lo - sw, zv + 0.0055, lo_b, hi_b, false)
		_box_mm(b, "lam_trang_sang", xb_v0, y_tr_hi + sw, zv - 0.0055, xb_v1, cy + hh - sw, zv + 0.0055, lo_b, hi_b, false)
		for rh in range(1, 7):
			var yh := lerpf(cy - hh + sw, y_tr_lo - sw, float(rh) / 7.0)
			_box_mm(b, "lam_trang_sang", xb_h0, yh - 0.0055, ga, xb_h1, yh + 0.0055, gb, lo_b, hi_b, true)
		for rt in range(1, 3):
			var yt := lerpf(y_tr_hi + sw, cy + hh - sw, float(rt) / 3.0)
			_box_mm(b, "lam_trang_sang", xb_h0, yt - 0.0055, ga, xb_h1, yt + 0.0055, gb, lo_b, hi_b, true)


func _build_door_z(b: Builder, cx: float, y0: float, w: float, h: float, z_wall: float, dir_z: float, sign_side: float = 1.0) -> void:
	var hw := w * 0.5
	var f_t := 0.068
	var y_thresh := y0 + 0.036
	var y_leaf_bot := y0 + 0.038
	var y_leaf_top := y0 + h
	var y_trans_bar := y0 + h + 0.060
	var y_trans_top := y0 + 2.312
	var y_frame_top := y0 + 2.380
	var lo_f := Color(0.78, 0.81, 0.84)
	var hi_f := Color(0.92, 0.94, 0.96)
	var lo_l := Color(0.82, 0.85, 0.88)
	var hi_l := Color(0.95, 0.97, 0.99)
	var lo_b := Color(0.74, 0.78, 0.82)
	var hi_b := Color(0.91, 0.93, 0.96)

	# 1. Khung bao đứng chạm sàn y0 (khít 0.000m với len chân tường) & ngưỡng đá mài vàng nằm gọn trong lòng khung (Góc 08 & Góc 10)
	_box_mm(b, "da_mai_vang", cx - hw, y0, z_wall, cx + hw, y_thresh, z_wall + dir_z * 0.072, Color(0.88, 0.84, 0.76), Color.WHITE, false)
	_box_mm(b, "khung_cua_go_xam", cx - hw - f_t, y0, z_wall, cx - hw, y_trans_top, z_wall + dir_z * 0.052, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", cx + hw, y0, z_wall, cx + hw + f_t, y_trans_top, z_wall + dir_z * 0.052, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", cx - hw - f_t - 0.012, y_trans_top, z_wall, cx + hw + f_t + 0.012, y_frame_top, z_wall + dir_z * 0.056, lo_f, hi_f, true)
	_box_mm(b, "cua_xanh_xam", cx - hw, y_leaf_top, z_wall + dir_z * 0.006, cx + hw, y_trans_bar, z_wall + dir_z * 0.050, lo_f, hi_f, true)

	# 2. Ô thoáng kính 3 ô đồng bộ khung cánh lồng trong + 1 song sắt đứng giữa + 2 song sắt ngang (s020)
	_box_mm(b, "kinh_cua", cx - hw, y_trans_bar, z_wall + dir_z * 0.006, cx + hw, y_trans_top, z_wall + dir_z * 0.015, Color(0.88, 0.92, 0.96), Color.WHITE, false)
	var tm1 := cx - w / 6.0
	var tm2 := cx + w / 6.0
	var tmw := 0.022
	for x_tm: float in [tm1, tm2]:
		_box_mm(b, "cua_xanh_xam", x_tm - tmw, y_trans_bar, z_wall + dir_z * 0.016, x_tm + tmw, y_trans_top, z_wall + dir_z * 0.048, lo_f, hi_f, false)
	var tr_cells: Array = [[cx - hw, tm1 - tmw], [tm1 + tmw, tm2 - tmw], [tm2 + tmw, cx + hw]]
	var tsw := 0.020
	for tc: Array in tr_cells:
		var tca: float = tc[0]
		var tcb: float = tc[1]
		_box_mm(b, "cua_xanh_xam", tca, y_trans_bar, z_wall + dir_z * 0.026, tca + tsw, y_trans_top, z_wall + dir_z * 0.038, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", tcb - tsw, y_trans_bar, z_wall + dir_z * 0.026, tcb, y_trans_top, z_wall + dir_z * 0.038, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", tca + tsw, y_trans_bar, z_wall + dir_z * 0.026, tcb - tsw, y_trans_bar + tsw, z_wall + dir_z * 0.038, lo_l, hi_l, true)
		_box_mm(b, "cua_xanh_xam", tca + tsw, y_trans_top - tsw, z_wall + dir_z * 0.026, tcb - tsw, y_trans_top, z_wall + dir_z * 0.038, lo_l, hi_l, true)
		var tga := tca + tsw
		var tgb := tcb - tsw
		var txv := 0.5 * (tga + tgb)
		_box_mm(b, "lam_trang_sang", txv - 0.0055, y_trans_bar + tsw, z_wall + dir_z * 0.016, txv + 0.0055, y_trans_top - tsw, z_wall + dir_z * 0.021, lo_b, hi_b, false)
		for tb_t: float in [0.34, 0.67]:
			var y_tb := lerpf(y_trans_bar + tsw, y_trans_top - tsw, tb_t)
			_box_mm(b, "lam_trang_sang", tga, y_tb - 0.0055, z_wall + dir_z * 0.021, tgb, y_tb + 0.0055, z_wall + dir_z * 0.026, lo_b, hi_b, true)

	# 3. Hai cánh cửa chính: đố cánh 0.040m, panô huỳnh nổi có chỉ viền + rãnh âm chống cháy nắng & nan kính 3x3 mảnh
	_box_mm(b, "khung_thep_xam", cx - 0.006, y_leaf_bot, z_wall + dir_z * 0.008, cx + 0.006, y_leaf_top, z_wall + dir_z * 0.024, Color(0.42, 0.46, 0.52), Color(0.52, 0.56, 0.62), false)
	_box_mm(b, "cua_xanh_xam", cx + 0.001, y_leaf_bot, z_wall + dir_z * 0.040, cx + 0.018, y_leaf_top, z_wall + dir_z * 0.048, lo_l, hi_l, false)

	var leaves: Array = [[cx - hw + 0.004, cx - 0.006, -1.0], [cx + 0.006, cx + hw - 0.004, 1.0]]
	var stile_w := 0.066
	for lf: Array in leaves:
		var la: float = lf[0]
		var lb: float = lf[1]
		var s_lf: float = lf[2]
		_box_mm(b, "cua_xanh_xam", la, y_leaf_bot, z_wall + dir_z * 0.010, la + stile_w, y_leaf_top, z_wall + dir_z * 0.040, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", lb - stile_w, y_leaf_bot, z_wall + dir_z * 0.010, lb, y_leaf_top, z_wall + dir_z * 0.040, lo_l, hi_l, false)
		var pa := la + stile_w
		var pb := lb - stile_w
		_box_mm(b, "cua_xanh_xam", pa, y_leaf_bot, z_wall + dir_z * 0.010, pb, y0 + 0.155, z_wall + dir_z * 0.040, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", pa, y0 + 0.840, z_wall + dir_z * 0.010, pb, y0 + 0.935, z_wall + dir_z * 0.040, lo_l, hi_l, true)
		_box_mm(b, "cua_xanh_xam", pa, y_leaf_top - 0.075, z_wall + dir_z * 0.010, pb, y_leaf_top, z_wall + dir_z * 0.040, lo_l, hi_l, true)

		# Panô huỳnh nổi có chỉ viền m_w=0.016 + lòng rãnh âm AO đậm + bậc vát + mặt huỳnh nổi tâm
		var y_p0 := y0 + 0.155
		var y_p1 := y0 + 0.840
		var m_w := 0.016
		var lo_mld := Color(0.86, 0.89, 0.92)
		var hi_mld := Color(0.97, 0.98, 1.0)
		_box_mm(b, "cua_xanh_xam", pa, y_p0, z_wall + dir_z * 0.024, pa + m_w, y_p1, z_wall + dir_z * 0.042, lo_mld, hi_mld, false)
		_box_mm(b, "cua_xanh_xam", pb - m_w, y_p0, z_wall + dir_z * 0.024, pb, y_p1, z_wall + dir_z * 0.042, lo_mld, hi_mld, false)
		_box_mm(b, "cua_xanh_xam", pa + m_w, y_p0, z_wall + dir_z * 0.024, pb - m_w, y_p0 + m_w, z_wall + dir_z * 0.042, lo_mld, hi_mld, true)
		_box_mm(b, "cua_xanh_xam", pa + m_w, y_p1 - m_w, z_wall + dir_z * 0.024, pb - m_w, y_p1, z_wall + dir_z * 0.042, lo_mld, hi_mld, true)
		_box_mm(b, "cua_xanh_xam", pa + m_w, y_p0 + m_w, z_wall + dir_z * 0.010, pb - m_w, y_p1 - m_w, z_wall + dir_z * 0.024, Color(0.54, 0.58, 0.63), Color(0.68, 0.72, 0.77), false)
		_box_mm(b, "cua_xanh_xam", pa + 0.042, y_p0 + 0.046, z_wall + dir_z * 0.024, pb - 0.042, y_p1 - 0.046, z_wall + dir_z * 0.034, Color(0.74, 0.78, 0.83), Color(0.88, 0.91, 0.94), true)
		_box_mm(b, "cua_xanh_xam", pa + 0.064, y_p0 + 0.070, z_wall + dir_z * 0.034, pb - 0.064, y_p1 - 0.070, z_wall + dir_z * 0.043, Color(0.86, 0.89, 0.93), Color(0.98, 0.99, 1.0), true)

		# Ô kính trên chia nan 3x3 mảnh 1.6cm (tách lớp d 1.5mm tại mối giao 0% Z-fighting)
		var y_g0 := y0 + 0.935
		var y_g1 := y_leaf_top - 0.075
		_box_mm(b, "kinh_cua", pa, y_g0, z_wall + dir_z * 0.012, pb, y_g1, z_wall + dir_z * 0.020, Color(0.88, 0.92, 0.96), Color.WHITE, false)
		for g_t: float in [1.0 / 3.0, 2.0 / 3.0]:
			var xg := lerpf(pa, pb, g_t)
			var yg := lerpf(y_g0, y_g1, g_t)
			_box_mm(b, "cua_xanh_xam", xg - 0.008, y_g0, z_wall + dir_z * 0.021, xg + 0.008, y_g1, z_wall + dir_z * 0.033, lo_l, hi_l, false)
			_box_mm(b, "cua_xanh_xam", pa, yg - 0.008, z_wall + dir_z * 0.023, pb, yg + 0.008, z_wall + dir_z * 0.036, lo_l, hi_l, true)

		# 3 bản lề thép gọn mép ngoài cánh
		var x_hg := la if s_lf < 0.0 else (lb - 0.012)
		for yh_o: float in [0.28, 0.98, 1.68]:
			_box_mm(b, "thep_ma_kem", x_hg, y0 + yh_o - 0.0275, z_wall + dir_z * 0.040, x_hg + 0.012, y0 + yh_o + 0.0275, z_wall + dir_z * 0.049, Color(0.75, 0.78, 0.84), Color.WHITE, false)

	# 4. Bộ bát khóa móc + ổ khóa đồng nhỏ + 2 chốt cài đứng chân/đỉnh cánh chuẩn cận cảnh e6c2372a64_s023
	_box_mm(b, "thep_ma_kem", cx - 0.032, y0 + 0.968, z_wall + dir_z * 0.040, cx - 0.008, y0 + 1.012, z_wall + dir_z * 0.047, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "thep_ma_kem", cx + 0.008, y0 + 0.968, z_wall + dir_z * 0.048, cx + 0.032, y0 + 1.012, z_wall + dir_z * 0.053, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "inox_bong", cx - 0.022, y0 + 0.984, z_wall + dir_z * 0.047, cx + 0.020, y0 + 0.996, z_wall + dir_z * 0.054, Color(0.84, 0.89, 0.95), Color.WHITE, true)
	_box_mm(b, "inox_bong", cx + 0.009, y0 + 0.962, z_wall + dir_z * 0.049, cx + 0.021, y0 + 0.984, z_wall + dir_z * 0.055, Color(0.84, 0.89, 0.95), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", cx + 0.007, y0 + 0.936, z_wall + dir_z * 0.048, cx + 0.023, y0 + 0.962, z_wall + dir_z * 0.057, Color(0.74, 0.78, 0.84), Color(0.92, 0.95, 0.99), true)
	_box_mm(b, "thep_ma_kem", cx + 0.009, y_leaf_bot + 0.01, z_wall + dir_z * 0.048, cx + 0.021, y_leaf_bot + 0.14, z_wall + dir_z * 0.055, Color(0.76, 0.80, 0.86), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", cx + 0.009, y_leaf_top - 0.14, z_wall + dir_z * 0.048, cx + 0.021, y_leaf_top - 0.01, z_wall + dir_z * 0.055, Color(0.76, 0.80, 0.86), Color.WHITE, false)

	# 5. Biển tên lớp học 'bang_cong_xanh' (0.36 x 0.15m) với chữ 3D nét mảnh thực "PHÒNG / 18" (Góc 10)
	var c_sign := cx + sign_side * 0.14
	_emit_room_plaque_z(b, c_sign, y0 + 2.440, z_wall, dir_z)


func _build_door_x(b: Builder, cz: float, y0: float, w: float, h: float, x_wall: float, dir_x: float, sign_side: float = 1.0) -> void:
	var hw := w * 0.5
	var f_t := 0.068
	var y_thresh := y0 + 0.036
	var y_leaf_bot := y0 + 0.038
	var y_leaf_top := y0 + h
	var y_trans_bar := y0 + h + 0.060
	var y_trans_top := y0 + 2.312
	var y_frame_top := y0 + 2.380
	var lo_f := Color(0.78, 0.81, 0.84)
	var hi_f := Color(0.92, 0.94, 0.96)
	var lo_l := Color(0.82, 0.85, 0.88)
	var hi_l := Color(0.95, 0.97, 0.99)
	var lo_b := Color(0.74, 0.78, 0.82)
	var hi_b := Color(0.91, 0.93, 0.96)

	_box_mm(b, "da_mai_vang", x_wall, y0, cz - hw, x_wall + dir_x * 0.072, y_thresh, cz + hw, Color(0.88, 0.84, 0.76), Color.WHITE, false)
	_box_mm(b, "khung_cua_go_xam", x_wall, y0, cz - hw - f_t, x_wall + dir_x * 0.052, y_trans_top, cz - hw, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", x_wall, y0, cz + hw, x_wall + dir_x * 0.052, y_trans_top, cz + hw + f_t, lo_f, hi_f, false)
	_box_mm(b, "khung_cua_go_xam", x_wall, y_trans_top, cz - hw - f_t - 0.012, x_wall + dir_x * 0.056, y_frame_top, cz + hw + f_t + 0.012, lo_f, hi_f, true)
	_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.006, y_leaf_top, cz - hw, x_wall + dir_x * 0.050, y_trans_bar, cz + hw, lo_f, hi_f, true)

	_box_mm(b, "kinh_cua", x_wall + dir_x * 0.006, y_trans_bar, cz - hw, x_wall + dir_x * 0.015, y_trans_top, cz + hw, Color(0.88, 0.92, 0.96), Color.WHITE, false)
	var tm1 := cz - w / 6.0
	var tm2 := cz + w / 6.0
	var tmw := 0.022
	for z_tm: float in [tm1, tm2]:
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.016, y_trans_bar, z_tm - tmw, x_wall + dir_x * 0.048, y_trans_top, z_tm + tmw, lo_f, hi_f, false)
	var tr_cells: Array = [[cz - hw, tm1 - tmw], [tm1 + tmw, tm2 - tmw], [tm2 + tmw, cz + hw]]
	var tsw := 0.020
	for tc: Array in tr_cells:
		var tca: float = tc[0]
		var tcb: float = tc[1]
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, y_trans_bar, tca, x_wall + dir_x * 0.038, y_trans_top, tca + tsw, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, y_trans_bar, tcb - tsw, x_wall + dir_x * 0.038, y_trans_top, tcb, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, y_trans_bar, tca + tsw, x_wall + dir_x * 0.038, y_trans_bar + tsw, tcb - tsw, lo_l, hi_l, true)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, y_trans_top - tsw, tca + tsw, x_wall + dir_x * 0.038, y_trans_top, tcb - tsw, lo_l, hi_l, true)
		var tga := tca + tsw
		var tgb := tcb - tsw
		var tzv := 0.5 * (tga + tgb)
		_box_mm(b, "lam_trang_sang", x_wall + dir_x * 0.016, y_trans_bar + tsw, tzv - 0.0055, x_wall + dir_x * 0.021, y_trans_top - tsw, tzv + 0.0055, lo_b, hi_b, false)
		for tb_t: float in [0.34, 0.67]:
			var y_tb := lerpf(y_trans_bar + tsw, y_trans_top - tsw, tb_t)
			_box_mm(b, "lam_trang_sang", x_wall + dir_x * 0.021, y_tb - 0.0055, tga, x_wall + dir_x * 0.026, y_tb + 0.0055, tgb, lo_b, hi_b, true)

	_box_mm(b, "khung_thep_xam", x_wall + dir_x * 0.008, y_leaf_bot, cz - 0.006, x_wall + dir_x * 0.024, y_leaf_top, cz + 0.006, Color(0.42, 0.46, 0.52), Color(0.52, 0.56, 0.62), false)
	_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.040, y_leaf_bot, cz + 0.001, x_wall + dir_x * 0.048, y_leaf_top, cz + 0.018, lo_l, hi_l, false)

	var leaves: Array = [[cz - hw + 0.004, cz - 0.006, -1.0], [cz + 0.006, cz + hw - 0.004, 1.0]]
	var stile_w := 0.066
	for lf: Array in leaves:
		var la: float = lf[0]
		var lb: float = lf[1]
		var s_lf: float = lf[2]
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y_leaf_bot, la, x_wall + dir_x * 0.040, y_leaf_top, la + stile_w, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y_leaf_bot, lb - stile_w, x_wall + dir_x * 0.040, y_leaf_top, lb, lo_l, hi_l, false)
		var pa := la + stile_w
		var pb := lb - stile_w
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y_leaf_bot, pa, x_wall + dir_x * 0.040, y0 + 0.155, pb, lo_l, hi_l, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y0 + 0.840, pa, x_wall + dir_x * 0.040, y0 + 0.935, pb, lo_l, hi_l, true)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y_leaf_top - 0.075, pa, x_wall + dir_x * 0.040, y_leaf_top, pb, lo_l, hi_l, true)

		var y_p0 := y0 + 0.155
		var y_p1 := y0 + 0.840
		var m_w := 0.016
		var lo_mld := Color(0.86, 0.89, 0.92)
		var hi_mld := Color(0.97, 0.98, 1.0)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.024, y_p0, pa, x_wall + dir_x * 0.042, y_p1, pa + m_w, lo_mld, hi_mld, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.024, y_p0, pb - m_w, x_wall + dir_x * 0.042, y_p1, pb, lo_mld, hi_mld, false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.024, y_p0, pa + m_w, x_wall + dir_x * 0.042, y_p0 + m_w, pb - m_w, lo_mld, hi_mld, true)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.024, y_p1 - m_w, pa + m_w, x_wall + dir_x * 0.042, y_p1, pb - m_w, lo_mld, hi_mld, true)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.010, y_p0 + m_w, pa + m_w, x_wall + dir_x * 0.024, y_p1 - m_w, pb - m_w, Color(0.54, 0.58, 0.63), Color(0.68, 0.72, 0.77), false)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.024, y_p0 + 0.046, pa + 0.042, x_wall + dir_x * 0.034, y_p1 - 0.046, pb - 0.042, Color(0.74, 0.78, 0.83), Color(0.88, 0.91, 0.94), true)
		_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.034, y_p0 + 0.070, pa + 0.064, x_wall + dir_x * 0.043, y_p1 - 0.070, pb - 0.064, Color(0.86, 0.89, 0.93), Color(0.98, 0.99, 1.0), true)

		var y_g0 := y0 + 0.935
		var y_g1 := y_leaf_top - 0.075
		_box_mm(b, "kinh_cua", x_wall + dir_x * 0.012, y_g0, pa, x_wall + dir_x * 0.020, y_g1, pb, Color(0.88, 0.92, 0.96), Color.WHITE, false)
		for g_t: float in [1.0 / 3.0, 2.0 / 3.0]:
			var zg := lerpf(pa, pb, g_t)
			var yg := lerpf(y_g0, y_g1, g_t)
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.021, y_g0, zg - 0.008, x_wall + dir_x * 0.033, y_g1, zg + 0.008, lo_l, hi_l, false)
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.023, yg - 0.008, pa, x_wall + dir_x * 0.036, yg + 0.008, pb, lo_l, hi_l, true)

		var z_hg := la if s_lf < 0.0 else (lb - 0.012)
		for yh_o: float in [0.28, 0.98, 1.68]:
			_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.040, y0 + yh_o - 0.0275, z_hg, x_wall + dir_x * 0.049, y0 + yh_o + 0.0275, z_hg + 0.012, Color(0.75, 0.78, 0.84), Color.WHITE, false)

	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.040, y0 + 0.968, cz - 0.032, x_wall + dir_x * 0.047, y0 + 1.012, cz - 0.008, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y0 + 0.968, cz + 0.008, x_wall + dir_x * 0.053, y0 + 1.012, cz + 0.032, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "inox_bong", x_wall + dir_x * 0.047, y0 + 0.984, cz - 0.022, x_wall + dir_x * 0.054, y0 + 0.996, cz + 0.020, Color(0.84, 0.89, 0.95), Color.WHITE, true)
	_box_mm(b, "inox_bong", x_wall + dir_x * 0.049, y0 + 0.962, cz + 0.009, x_wall + dir_x * 0.055, y0 + 0.984, cz + 0.021, Color(0.84, 0.89, 0.95), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y0 + 0.936, cz + 0.007, x_wall + dir_x * 0.057, y0 + 0.962, cz + 0.023, Color(0.74, 0.78, 0.84), Color(0.92, 0.95, 0.99), true)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y_leaf_bot + 0.01, cz + 0.009, x_wall + dir_x * 0.055, y_leaf_bot + 0.14, cz + 0.021, Color(0.76, 0.80, 0.86), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y_leaf_top - 0.14, cz + 0.009, x_wall + dir_x * 0.055, y_leaf_top - 0.01, cz + 0.021, Color(0.76, 0.80, 0.86), Color.WHITE, false)

	var c_sign := cz + sign_side * 0.14
	_emit_room_plaque_x(b, c_sign, y0 + 2.440, x_wall, dir_x)


func _emit_room_plaque_z(b: Builder, c_sign: float, y_lo: float, z_wall: float, dir_z: float) -> void:
	_box_mm(b, "cot_trang", c_sign - 0.18, y_lo, z_wall, c_sign + 0.18, y_lo + 0.148, z_wall + dir_z * 0.015, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", c_sign - 0.166, y_lo + 0.014, z_wall + dir_z * 0.015, c_sign + 0.166, y_lo + 0.134, z_wall + dir_z * 0.022, Color(0.88, 0.93, 1.0), Color.WHITE, true)
	var z_t0 := z_wall + dir_z * 0.022
	var z_t1 := z_wall + dir_z * 0.027
	# Ghép nét chữ pixel-art "PHÒNG" (dòng trên y_lo + 0.084..0.118) & "102" (dòng dưới y_lo + 0.028..0.066)
	var top_rows: Array[String] = [
		"###.#.#..##.#..#..##",
		"#.#.#.#.#.#.##.#.#..",
		"###.###.#.#.#.##.#.#",
		"#...#.#.#.#.#..#.#.#",
		"#...#.#..#..#..#..##",
	]
	var bot_rows: Array[String] = [
		".#.###.###",
		"##.#.#...#",
		".#.#.#.###",
		".#.#.#.#..",
		"##.###.###",
	]
	var px_w := 0.0105
	var py_h := 0.0068
	var tx_start := c_sign - 0.5 * 20.0 * px_w
	for ry in 5:
		var row_s: String = top_rows[4 - ry]
		var ya := y_lo + 0.082 + float(ry) * py_h
		var cx_i := 0
		while cx_i < row_s.length():
			if row_s[cx_i] == "#":
				var run_e := cx_i + 1
				while run_e < row_s.length() and row_s[run_e] == "#":
					run_e += 1
				_box_mm(b, "lam_trang_sang", tx_start + float(cx_i) * px_w, ya, z_t0, tx_start + float(run_e) * px_w, ya + py_h, z_t1, Color.WHITE, Color.WHITE, true)
				cx_i = run_e
			else:
				cx_i += 1
	var bx_start := c_sign - 0.5 * 10.0 * 0.0115
	for ry2 in 5:
		var row_b: String = bot_rows[4 - ry2]
		var yb := y_lo + 0.028 + float(ry2) * 0.0074
		var bx_i := 0
		while bx_i < row_b.length():
			if row_b[bx_i] == "#":
				var brun_e := bx_i + 1
				while brun_e < row_b.length() and row_b[brun_e] == "#":
					brun_e += 1
				_box_mm(b, "lam_trang_sang", bx_start + float(bx_i) * 0.0115, yb, z_t0, bx_start + float(brun_e) * 0.0115, yb + 0.0074, z_t1, Color.WHITE, Color.WHITE, true)
				bx_i = brun_e
			else:
				bx_i += 1


func _emit_room_plaque_x(b: Builder, c_sign: float, y_lo: float, x_wall: float, dir_x: float) -> void:
	_box_mm(b, "cot_trang", x_wall, y_lo, c_sign - 0.18, x_wall + dir_x * 0.015, y_lo + 0.148, c_sign + 0.18, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", x_wall + dir_x * 0.015, y_lo + 0.014, c_sign - 0.166, x_wall + dir_x * 0.022, y_lo + 0.134, c_sign + 0.166, Color(0.88, 0.93, 1.0), Color.WHITE, true)
	var x_t0 := x_wall + dir_x * 0.022
	var x_t1 := x_wall + dir_x * 0.027
	var s_dir := -dir_x
	var top_rows: Array[String] = [
		"###.#.#..##.#..#..##",
		"#.#.#.#.#.#.##.#.#..",
		"###.###.#.#.#.##.#.#",
		"#...#.#.#.#.#..#.#.#",
		"#...#.#..#..#..#..##",
	]
	var bot_rows: Array[String] = [
		".#.###.###",
		"##.#.#...#",
		".#.#.#.###",
		".#.#.#.#..",
		"##.###.###",
	]
	var pz_w := 0.0105
	var py_h := 0.0068
	var tz_start := c_sign - s_dir * (0.5 * 20.0 * pz_w)
	for ry in 5:
		var row_s: String = top_rows[4 - ry]
		var ya := y_lo + 0.082 + float(ry) * py_h
		var cz_i := 0
		while cz_i < row_s.length():
			if row_s[cz_i] == "#":
				var run_e := cz_i + 1
				while run_e < row_s.length() and row_s[run_e] == "#":
					run_e += 1
				var za := tz_start + s_dir * (float(cz_i) * pz_w)
				var zb := tz_start + s_dir * (float(run_e) * pz_w)
				_box_mm(b, "lam_trang_sang", x_t0, ya, za, x_t1, ya + py_h, zb, Color.WHITE, Color.WHITE, true)
				cz_i = run_e
			else:
				cz_i += 1
	var bz_start := c_sign - s_dir * (0.5 * 10.0 * 0.0115)
	for ry2 in 5:
		var row_b: String = bot_rows[4 - ry2]
		var yb := y_lo + 0.028 + float(ry2) * 0.0074
		var bz_i := 0
		while bz_i < row_b.length():
			if row_b[bz_i] == "#":
				var brun_e := bz_i + 1
				while brun_e < row_b.length() and row_b[brun_e] == "#":
					brun_e += 1
				var zba := bz_start + s_dir * (float(bz_i) * 0.0115)
				var zbb := bz_start + s_dir * (float(brun_e) * 0.0115)
				_box_mm(b, "lam_trang_sang", x_t0, yb, zba, x_t1, yb + 0.0074, zbb, Color.WHITE, Color.WHITE, true)
				bz_i = brun_e
			else:
				bz_i += 1


func _build_classroom_wall_bay_z(b: Builder, x0: float, x1: float, z_w: float, dir_z: float, y0: float, has_door: bool) -> void:
	var span := x1 - x0
	if has_door:
		if 0.5 * (x0 + x1) < 0.0:
			_build_window_z(b, x0 + span * 0.28, y0 + 1.61, 1.40, 1.40, z_w, dir_z)
			_build_door_z(b, x0 + span * 0.73, y0, 1.12, 1.95, z_w, dir_z, -1.0)
		else:
			_build_door_z(b, x0 + span * 0.27, y0, 1.12, 1.95, z_w, dir_z, 1.0)
			_build_window_z(b, x0 + span * 0.72, y0 + 1.61, 1.40, 1.40, z_w, dir_z)
	else:
		_build_window_z(b, x0 + span * 0.28, y0 + 1.61, 1.34, 1.40, z_w, dir_z)
		_build_window_z(b, x0 + span * 0.73, y0 + 1.61, 1.34, 1.40, z_w, dir_z)


func _build_classroom_wall_bay_x(b: Builder, z0: float, z1: float, x_w: float, dir_x: float, y0: float, has_door: bool) -> void:
	var span := z1 - z0
	if has_door:
		_build_door_x(b, z0 + span * 0.27, y0, 1.12, 1.95, x_w, dir_x, 1.0)
		_build_window_x(b, z0 + span * 0.72, y0 + 1.61, 1.40, 1.40, x_w, dir_x)
	else:
		_build_window_x(b, z0 + span * 0.28, y0 + 1.61, 1.34, 1.40, x_w, dir_x)
		_build_window_x(b, z0 + span * 0.73, y0 + 1.61, 1.34, 1.40, x_w, dir_x)


func _build_main_portal_door_z(b: Builder, x0: float, x1: float, z_w: float, y0: float, is_ground: bool = false) -> void:
	var h_top := y0 + 2.65
	var f_t := 0.06
	if is_ground:
		# Tầng 1: Cửa xếp sảnh chính - 2 cánh biên kéo giãn, mở thông khoảng giữa [-1.02 .. +1.02] = 2.04 m nhìn thẳng vào cầu thang chữ Y
		var gz0 := z_w - 0.145
		var gz1 := z_w - 0.065
		var g_mid := 0.5 * (gz0 + gz1)
		var lo_fr := Color(0.93, 0.92, 0.89)
		var hi_fr := Color.WHITE
		var lo_ba := Color(0.84, 0.83, 0.79)
		var hi_ba := Color(0.95, 0.94, 0.90)
		var gx0 := x0 + 0.04
		var gx1 := x1 - 0.04
		var y_trans := y0 + 2.04
		var x_gap := 1.02

		# 2 trụ khung bao đứng + ray trượt sàn mảnh + dầm ngang ô thoáng + dầm đỉnh, sơn kem ngà sáng
		_box_mm(b, "cua_xep_kem", x0, y0, gz0, gx0, h_top, gz1, lo_fr, hi_fr, false)
		_box_mm(b, "cua_xep_kem", gx1, y0, gz0, x1, h_top, gz1, lo_fr, hi_fr, false)
		_box_mm(b, "thep_ma_kem", gx0, y0 + 0.003, gz0 + 0.012, gx1, y0 + 0.015, gz1 - 0.012, Color(0.68, 0.73, 0.80), Color.WHITE, false)
		_box_mm(b, "thep_ma_kem", gx0, y0 + 0.015, gz0 + 0.012, gx1, y0 + 0.024, gz0 + 0.024, Color(0.68, 0.73, 0.80), Color.WHITE, false)
		_box_mm(b, "thep_ma_kem", gx0, y0 + 0.015, gz1 - 0.024, gx1, y0 + 0.024, gz1 - 0.012, Color(0.68, 0.73, 0.80), Color.WHITE, false)
		_box_mm(b, "cua_xep_kem", gx0, y_trans - 0.028, gz0, gx1, y_trans + 0.028, gz1, lo_fr, hi_fr, true)
		_box_mm(b, "cua_xep_kem", gx0, h_top - 0.045, gz0, gx1, h_top, gz1, lo_fr, hi_fr, true)

		# 2 cánh biên kéo giãn [-3.08 .. -1.02] và [+1.02 .. +3.08]
		var leaf_defs: Array = [[gx0, -x_gap, 1.0], [x_gap, gx1, -1.0]]
		for lf: Array in leaf_defs:
			var sx_a: float = lf[0]
			var sx_b: float = lf[1]
			var dir_in: float = lf[2]
			var x_lead := sx_b if dir_in > 0.0 else sx_a
			_box_mm(b, "cua_xep_kem", sx_a, y0 + 0.024, gz0 + 0.008, sx_b, y0 + 0.048, gz1 - 0.008, lo_fr, hi_fr, false)
			_box_mm(b, "cua_xep_kem", sx_a, y_trans - 0.052, gz0 + 0.008, sx_b, y_trans - 0.028, gz1 - 0.008, lo_fr, hi_fr, true)

			# Thanh cái đứng rộng 0.085 m tại mép mở ±1.02: trái [-1.105 .. -1.02], phải [+1.02 .. +1.105]
			var stile_x0 := minf(x_lead, x_lead - 0.085 * dir_in)
			var stile_x1 := maxf(x_lead, x_lead - 0.085 * dir_in)
			_box_mm(b, "cua_xep_kem", stile_x0, y0 + 0.048, g_mid - 0.020, stile_x1, y_trans - 0.052, g_mid + 0.020, Color(0.95, 0.94, 0.91), Color.WHITE, false)

			# Thanh đứng rộng 0.024 m màu kem sáng rõ #d8d4c6..#f4f1e6 chạy đều trên lòng cánh còn lại (n_st = 18)
			var n_st := 18
			var st_x0 := (sx_a + 0.018) if dir_in > 0.0 else (sx_a + 0.105)
			var st_x1 := (sx_b - 0.105) if dir_in > 0.0 else (sx_b - 0.018)
			for i in range(n_st + 1):
				var px_s := lerpf(st_x0, st_x1, float(i) / float(n_st))
				var is_front := (i % 2 == 0)
				var z_cs := g_mid + (0.013 if is_front else -0.013)
				var lo_sl := Color(0.95, 0.94, 0.91) if is_front else Color(0.86, 0.85, 0.81)
				var hi_sl := Color.WHITE if is_front else Color(0.96, 0.95, 0.92)
				_box_mm(b, "cua_xep_kem", px_s - 0.012, y0 + 0.048, z_cs - 0.008, px_s + 0.012, y_trans - 0.052, z_cs + 0.008, lo_sl, hi_sl, false)

			# 4 hàng nhíp chéo chữ X hai mặt + chốt đinh tán inox
			var cw_s := (st_x1 - st_x0) / float(n_st)
			var bh_s := 0.22
			var ang_s := atan2(bh_s, cw_s)
			var diag_s := sqrt(cw_s * cw_s + bh_s * bh_s)
			var by_list: Array[float] = [y0 + 0.34, y0 + 0.78, y0 + 1.22, y0 + 1.66]
			for by_s: float in by_list:
				for i in n_st:
					var x_cs := st_x0 + cw_s * (float(i) + 0.5)
					b.box("cua_xep_kem", Transform3D(Basis(Vector3.BACK, ang_s), Vector3(x_cs, by_s, g_mid + 0.005)), Vector3(diag_s, 0.012, 0.007), lo_fr, hi_fr, true)
					b.box("cua_xep_kem", Transform3D(Basis(Vector3.BACK, -ang_s), Vector3(x_cs, by_s, g_mid - 0.005)), Vector3(diag_s, 0.012, 0.007), lo_ba, hi_ba, true)
					_box_mm(b, "inox_bong", x_cs - 0.0045, by_s - 0.0045, g_mid - 0.008, x_cs + 0.0045, by_s + 0.0045, g_mid + 0.008, Color(0.76, 0.78, 0.81), Color.WHITE, true)

		# Bát khóa + ổ khóa đen + càng khóa inox đặt tại mép mở cánh phải X = +1.02, Y = y0 + 1.05
		_box_mm(b, "cua_xep_kem", x_gap - 0.016, y0 + 1.008, g_mid - 0.026, x_gap + 0.048, y0 + 1.092, g_mid + 0.026, lo_fr, hi_fr, true)
		_box_mm(b, "khoa_den_cua_xep", x_gap - 0.010, y0 + 0.985, g_mid + 0.014, x_gap + 0.038, y0 + 1.050, g_mid + 0.040, Color(0.24, 0.25, 0.28), Color(0.48, 0.50, 0.55), true)
		_box_mm(b, "inox_bong", x_gap + 0.001, y0 + 1.050, g_mid + 0.021, x_gap + 0.027, y0 + 1.084, g_mid + 0.031, Color(0.76, 0.78, 0.81), Color.WHITE, true)

		# Ô thoáng song đứng phía trên [y_trans .. h_top], sơn kem ngà sáng
		var n_top_bars := 60
		for t_i in range(1, n_top_bars):
			var tx := lerpf(gx0, gx1, float(t_i) / float(n_top_bars))
			_box_mm(b, "cua_xep_kem", tx - 0.008, y_trans + 0.028, g_mid - 0.005, tx + 0.008, h_top - 0.045, g_mid + 0.005, lo_fr, hi_fr, false)

	# Chỉ khung bao trắng cot_trang hai mép f_t = 0.06 khớp vách buồng thang ±3.18
	_box_mm(b, "cot_trang", x0 - f_t, y0, z_w, x0, h_top, z_w + 0.11, Color(0.88, 0.90, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x1, y0, z_w, x1 + f_t, h_top, z_w + 0.11, Color(0.88, 0.90, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x0 - f_t, h_top, z_w, x1 + f_t, h_top + f_t, z_w + 0.11, Color(0.88, 0.90, 0.93), Color.WHITE, true)
	_box_mm(b, "cot_trang", x0, y0, z_w - 0.30, x0 + 0.016, h_top, z_w, Color(0.88, 0.90, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x1 - 0.016, y0, z_w - 0.30, x1, h_top, z_w, Color(0.88, 0.90, 0.93), Color.WHITE, false)
	_box_mm(b, "cot_trang", x0 + 0.016, h_top - 0.016, z_w - 0.30, x1 - 0.016, h_top, z_w, Color(0.88, 0.90, 0.93), Color.WHITE, true)


func _build_hall_window_bank_z(b: Builder, x0: float, x1: float, z_w: float, y0: float) -> void:
	var y_lo := y0 + 0.56
	var y_hi := y0 + 2.42
	var f_t := 0.11
	# Kính hội trường 5 khoang xanh thẫm đúng ảnh st02_courtyard_u.png
	_box_mm(b, "kinh_cua", x0, y_lo, z_w + 0.01, x1, y_hi, z_w + 0.052, Color.WHITE, Color.WHITE, false)

	# Khung rỗng 4 cạnh bao quanh
	_box_mm(b, "cot_trang", x0 - f_t, y_hi, z_w, x1 + f_t, y_hi + f_t, z_w + 0.10, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", x0 - f_t - 0.03, y_lo - f_t, z_w, x1 + f_t + 0.03, y_lo, z_w + 0.12, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", x0 - f_t, y_lo, z_w, x0, y_hi, z_w + 0.10, Color(0.90, 0.91, 0.94), Color.WHITE, false)
	_box_mm(b, "cot_trang", x1, y_lo, z_w, x1 + f_t, y_hi, z_w + 0.10, Color(0.90, 0.91, 0.94), Color.WHITE, false)

	for i in range(1, 5):
		var mx := lerpf(x0, x1, float(i) / 5.0)
		_box_mm(b, "cot_trang", mx - 0.035, y_lo, z_w + 0.052, mx + 0.035, y_hi, z_w + 0.09, Color.WHITE, Color.WHITE, false)
	var my := lerpf(y_lo, y_hi, 0.66)
	_box_mm(b, "cot_trang", x0, my - 0.03, z_w + 0.052, x1, my + 0.03, z_w + 0.09, Color.WHITE, Color.WHITE, true)


func _build_outer_window_z(b: Builder, cx: float, cy: float, w: float, h: float, z_wall: float, dir_z: float) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var f_t := 0.058
	var lo_fr := Color(0.82, 0.85, 0.90)
	var lo_sh := Color(0.62, 0.67, 0.73)
	var hi_sh := Color(0.80, 0.85, 0.90)

	# 1. Mặt kính sâu kinh_ngoai_sau chống lóa xám kem dưới nắng xiên (Góc 13: s016, s033)
	_box_mm(b, "kinh_ngoai_sau", cx - hw, cy - hh, z_wall + dir_z * 0.012, cx + hw, cy + hh, z_wall + dir_z * 0.020, Color(0.68, 0.74, 0.82), Color(0.88, 0.92, 0.98), false)

	# 2. Khung bao ngoài khung_cua_xam + bệ cửa vữa kem ấm tuong_kem + đố chia chữ thập (disjoint T-junction)
	_box_mm(b, "khung_cua_xam", cx - hw - f_t, cy + hh, z_wall, cx + hw + f_t, cy + hh + f_t, z_wall + dir_z * 0.054, lo_fr, Color.WHITE, true)
	_box_mm(b, "tuong_kem", cx - hw - f_t - 0.024, cy - hh - 0.048, z_wall, cx + hw + f_t + 0.024, cy - hh, z_wall + dir_z * 0.056, Color(0.86, 0.84, 0.82), Color.WHITE, true)
	_box_mm(b, "khung_cua_xam", cx - hw - f_t, cy - hh, z_wall, cx - hw, cy + hh, z_wall + dir_z * 0.054, lo_fr, Color.WHITE, false)
	_box_mm(b, "khung_cua_xam", cx + hw, cy - hh, z_wall, cx + hw + f_t, cy + hh, z_wall + dir_z * 0.054, lo_fr, Color.WHITE, false)

	var y_tr := cy + hh * 0.34
	var y_tr0 := y_tr - 0.022
	var y_tr1 := y_tr + 0.022
	_box_mm(b, "khung_cua_xam", cx - hw, y_tr0, z_wall + dir_z * 0.020, cx + hw, y_tr1, z_wall + dir_z * 0.048, lo_fr, Color.WHITE, true)
	_box_mm(b, "khung_cua_xam", cx - 0.022, cy - hh, z_wall + dir_z * 0.020, cx + 0.022, y_tr0, z_wall + dir_z * 0.048, lo_fr, Color.WHITE, false)
	_box_mm(b, "khung_cua_xam", cx - 0.022, y_tr1, z_wall + dir_z * 0.020, cx + 0.022, cy + hh, z_wall + dir_z * 0.048, lo_fr, Color.WHITE, false)

	# 3. Khung đố cánh đôi 4 ô giật cấp 3D (nhô 0.026..0.038u) + song sắt bảo vệ xám trầm nằm SAU khung cánh (0.020..0.026u)
	var sw := 0.028
	var x_panes: Array = [[cx - hw, cx - 0.022], [cx + 0.022, cx + hw]]
	var y_panes: Array = [[cy - hh, y_tr0, true], [y_tr1, cy + hh, false]]
	for xp: Array in x_panes:
		var xa: float = xp[0]
		var xb: float = xp[1]
		var xm := 0.5 * (xa + xb)
		for yp: Array in y_panes:
			var ya: float = yp[0]
			var yb: float = yp[1]
			var is_low: bool = yp[2]
			_box_mm(b, "cua_xanh_xam", xa, ya, z_wall + dir_z * 0.026, xa + sw, yb, z_wall + dir_z * 0.038, lo_sh, hi_sh, false)
			_box_mm(b, "cua_xanh_xam", xb - sw, ya, z_wall + dir_z * 0.026, xb, yb, z_wall + dir_z * 0.038, lo_sh, hi_sh, false)
			_box_mm(b, "cua_xanh_xam", xa + sw, ya, z_wall + dir_z * 0.026, xb - sw, ya + sw, z_wall + dir_z * 0.038, lo_sh, hi_sh, true)
			_box_mm(b, "cua_xanh_xam", xa + sw, yb - sw, z_wall + dir_z * 0.026, xb - sw, yb, z_wall + dir_z * 0.038, lo_sh, hi_sh, true)

			_box_mm(b, "khung_cua_xam", xm - 0.006, ya + sw, z_wall + dir_z * 0.020, xm + 0.006, yb - sw, z_wall + dir_z * 0.023, lo_fr, Color.WHITE, false)
			var n_hb := 3 if is_low else 1
			for hb_i in range(1, n_hb + 1):
				var y_hb := lerpf(ya + sw, yb - sw, float(hb_i) / float(n_hb + 1))
				_box_mm(b, "khung_cua_xam", xa + sw, y_hb - 0.006, z_wall + dir_z * 0.023, xb - sw, y_hb + 0.006, z_wall + dir_z * 0.026, lo_fr, Color.WHITE, true)


func _build_outer_window_x(b: Builder, cz: float, cy: float, w: float, h: float, x_wall: float, dir_x: float) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var f_t := 0.058
	var lo_fr := Color(0.82, 0.85, 0.90)
	var lo_sh := Color(0.62, 0.67, 0.73)
	var hi_sh := Color(0.80, 0.85, 0.90)

	_box_mm(b, "kinh_ngoai_sau", x_wall + dir_x * 0.012, cy - hh, cz - hw, x_wall + dir_x * 0.020, cy + hh, cz + hw, Color(0.68, 0.74, 0.82), Color(0.88, 0.92, 0.98), false)

	_box_mm(b, "khung_cua_xam", x_wall, cy + hh, cz - hw - f_t, x_wall + dir_x * 0.054, cy + hh + f_t, cz + hw + f_t, lo_fr, Color.WHITE, true)
	_box_mm(b, "tuong_kem", x_wall, cy - hh - 0.048, cz - hw - f_t - 0.024, x_wall + dir_x * 0.056, cy - hh, cz + hw + f_t + 0.024, Color(0.86, 0.84, 0.82), Color.WHITE, true)
	_box_mm(b, "khung_cua_xam", x_wall, cy - hh, cz - hw - f_t, x_wall + dir_x * 0.054, cy + hh, cz - hw, lo_fr, Color.WHITE, false)
	_box_mm(b, "khung_cua_xam", x_wall, cy - hh, cz + hw, x_wall + dir_x * 0.054, cy + hh, cz + hw + f_t, lo_fr, Color.WHITE, false)

	var y_tr := cy + hh * 0.34
	var y_tr0 := y_tr - 0.022
	var y_tr1 := y_tr + 0.022
	_box_mm(b, "khung_cua_xam", x_wall + dir_x * 0.020, y_tr0, cz - hw, x_wall + dir_x * 0.048, y_tr1, cz + hw, lo_fr, Color.WHITE, true)
	_box_mm(b, "khung_cua_xam", x_wall + dir_x * 0.020, cy - hh, cz - 0.022, x_wall + dir_x * 0.048, y_tr0, cz + 0.022, lo_fr, Color.WHITE, false)
	_box_mm(b, "khung_cua_xam", x_wall + dir_x * 0.020, y_tr1, cz - 0.022, x_wall + dir_x * 0.048, cy + hh, cz + 0.022, lo_fr, Color.WHITE, false)

	var sw := 0.028
	var z_panes: Array = [[cz - hw, cz - 0.022], [cz + 0.022, cz + hw]]
	var y_panes: Array = [[cy - hh, y_tr0, true], [y_tr1, cy + hh, false]]
	for zp: Array in z_panes:
		var za: float = zp[0]
		var zb: float = zp[1]
		var zm := 0.5 * (za + zb)
		for yp: Array in y_panes:
			var ya: float = yp[0]
			var yb: float = yp[1]
			var is_low: bool = yp[2]
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, ya, za, x_wall + dir_x * 0.038, yb, za + sw, lo_sh, hi_sh, false)
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, ya, zb - sw, x_wall + dir_x * 0.038, yb, zb, lo_sh, hi_sh, false)
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, ya, za + sw, x_wall + dir_x * 0.038, ya + sw, zb - sw, lo_sh, hi_sh, true)
			_box_mm(b, "cua_xanh_xam", x_wall + dir_x * 0.026, yb - sw, za + sw, x_wall + dir_x * 0.038, yb, zb - sw, lo_sh, hi_sh, true)

			_box_mm(b, "khung_cua_xam", x_wall + dir_x * 0.020, ya + sw, zm - 0.006, x_wall + dir_x * 0.023, yb - sw, zm + 0.006, lo_fr, Color.WHITE, false)
			var n_hb := 3 if is_low else 1
			for hb_i in range(1, n_hb + 1):
				var y_hb := lerpf(ya + sw, yb - sw, float(hb_i) / float(n_hb + 1))
				_box_mm(b, "khung_cua_xam", x_wall + dir_x * 0.023, y_hb - 0.006, za + sw, x_wall + dir_x * 0.026, y_hb + 0.006, zb - sw, lo_fr, Color.WHITE, true)


func _build_pvc_pipe_segment(b: Builder, x_c: float, z_c: float, y_a: float, y_b: float, diam: float = 0.084) -> void:
	var ly := minf(y_a, y_b)
	var hy := maxf(y_a, y_b)
	if hy - ly < 0.005:
		return
	var r := diam * 0.5
	var c := Vector3(x_c, 0.5 * (ly + hy), z_c)
	var h := hy - ly
	var lo_p := Color(0.88, 0.90, 0.94)
	b.box("ong_pvc_trang", Transform3D(Basis.IDENTITY, c), Vector3(diam, h, r * 1.15), lo_p, Color.WHITE, false)
	b.box("ong_pvc_trang", Transform3D(Basis.IDENTITY, c), Vector3(r * 1.15, h, diam), lo_p, Color.WHITE, false)
	b.box("ong_pvc_trang", Transform3D(Basis(Vector3.UP, PI * 0.25), c), Vector3(diam * 0.92, h, diam * 0.92), lo_p, Color.WHITE, false)


func _build_pvc_clamp_z(b: Builder, x_c: float, y_c: float, z_wall: float, dir_z: float) -> void:
	var z_p := z_wall + dir_z * 0.056
	_box_mm(b, "thep_ma_kem", x_c - 0.062, y_c - 0.017, minf(z_wall, z_p + dir_z * 0.048), x_c + 0.062, y_c + 0.017, maxf(z_wall, z_p + dir_z * 0.048), Color(0.78, 0.82, 0.88), Color.WHITE, true)


func _build_pvc_clamp_x(b: Builder, z_c: float, y_c: float, x_wall: float, dir_x: float) -> void:
	var x_p := x_wall + dir_x * 0.056
	_box_mm(b, "thep_ma_kem", minf(x_wall, x_p + dir_x * 0.048), y_c - 0.017, z_c - 0.062, maxf(x_wall, x_p + dir_x * 0.048), y_c + 0.017, z_c + 0.062, Color(0.78, 0.82, 0.88), Color.WHITE, true)


func _build_outer_perimeter_facades(b: Builder, f: int, f_cnt: int, y0: float, y1: float) -> void:
	var lo_pil := Color(0.88, 0.87, 0.88)
	var pil_rel := 0.028
	# Mặt sau Bắc (z = -14.75, hướng -Z): ngắt 2 nhịp giữa i = 5, 6 cho buồng thang Bắc; dùng bổ trụ kem lồi nhẹ & cửa khung xám
	var n_bays := 12
	var step_x := (X_MAX - X_MIN) / float(n_bays)
	for i in range(n_bays + 1):
		if i == 6:
			continue
		var px := X_MIN + float(i) * step_x
		_box_mm(b, "tuong_kem", clampf(px - 0.16, X_MIN, X_MAX - 0.32), y0, Z_MIN - pil_rel, clampf(px + 0.16, X_MIN + 0.32, X_MAX), y1, Z_MIN, lo_pil, Color.WHITE, false)
	for i in n_bays:
		if i == 5 or i == 6:
			continue
		var bx0 := X_MIN + float(i) * step_x
		_build_outer_window_z(b, bx0 + step_x * 0.31, y0 + 1.54, 1.16, 1.30, Z_MIN, -1.0)
		_build_outer_window_z(b, bx0 + step_x * 0.69, y0 + 1.54, 1.16, 1.30, Z_MIN, -1.0)

	# Mặt ngoài cánh Tây & Đông đối xứng: 6 nhịp cửa sổ + buồng thang góc Nam [10.55..14.35]
	var z_start_win := -14.35
	var z_end_side := 10.35 if show_stair_screens else 14.35
	var side_n := 6 if show_stair_screens else 7
	var step_z_side := (z_end_side - z_start_win) / float(side_n)
	for j in range(side_n + 1):
		var pz := z_start_win + float(j) * step_z_side
		var pz0 := (Z_MIN - pil_rel) if j == 0 else (pz - 0.16)
		var pz1 := pz + 0.16
		_box_mm(b, "tuong_kem", X_MIN - pil_rel, y0, pz0, X_MIN, y1, pz1, lo_pil, Color.WHITE, false)
		_box_mm(b, "tuong_kem", X_MAX, y0, pz0, X_MAX + pil_rel, y1, pz1, lo_pil, Color.WHITE, false)
	for j in side_n:
		var bz0 := z_start_win + float(j) * step_z_side
		_build_outer_window_x(b, bz0 + step_z_side * 0.31, y0 + 1.54, 1.14, 1.30, X_MIN, -1.0)
		_build_outer_window_x(b, bz0 + step_z_side * 0.69, y0 + 1.54, 1.14, 1.30, X_MIN, -1.0)
		_build_outer_window_x(b, bz0 + step_z_side * 0.31, y0 + 1.54, 1.14, 1.30, X_MAX, 1.0)
		_build_outer_window_x(b, bz0 + step_z_side * 0.69, y0 + 1.54, 1.14, 1.30, X_MAX, 1.0)

	# Ống thoát nước mưa đứng mặt ngoài Bắc (4 ống tại khe đầu hồi & khe sát buồng thang Bắc 0% xuyên mái tôn!), Tây, Đông (Góc 13: s033)
	if f == 0:
		var y_top_p := plinth_height + float(f_cnt) * floor_height - 0.14
		var north_pipes: Array[float] = [X_MIN + 0.14, -3.52, 3.52, X_MAX - 0.14]
		for px_p: float in north_pipes:
			var zp := Z_MIN - 0.056
			_box_mm(b, "ong_pvc_trang", px_p - 0.068, y_top_p - 0.02, Z_MIN - 0.13, px_p + 0.068, y_top_p + 0.02, Z_MIN, Color(0.88, 0.90, 0.94), Color.WHITE, true)
			_build_pvc_pipe_segment(b, px_p, zp, 0.24, y_top_p - 0.02, 0.078)
			var yc := 0.65
			while yc < y_top_p - 0.25:
				_build_pvc_clamp_z(b, px_p, yc, Z_MIN, -1.0)
				_build_pvc_pipe_segment(b, px_p, zp, yc + 0.02, yc + 0.07, 0.096)
				yc += 1.50
			_beam_between(b, "ong_pvc_trang", Vector3(px_p, 0.24, zp), Vector3(px_p, 0.105, Z_MIN - 0.31), 0.078, 0.078, Color(0.88, 0.90, 0.94), Color.WHITE, true)
			_box_mm(b, "hoc_toi_thang", px_p - 0.026, 0.086, Z_MIN - 0.318, px_p + 0.026, 0.124, Z_MIN - 0.304, Color.WHITE, Color.WHITE, false)

		var side_pipes: Array[float] = [-6.12, 2.12]
		for pz_p: float in side_pipes:
			for s_p: float in [-1.0, 1.0]:
				var x_w_p := X_MIN if s_p < 0.0 else X_MAX
				var xp := x_w_p + s_p * 0.056
				_box_mm(b, "ong_pvc_trang", minf(x_w_p, x_w_p + s_p * 0.13), y_top_p - 0.02, pz_p - 0.068, maxf(x_w_p, x_w_p + s_p * 0.13), y_top_p + 0.02, pz_p + 0.068, Color(0.88, 0.90, 0.94), Color.WHITE, true)
				_build_pvc_pipe_segment(b, xp, pz_p, 0.24, y_top_p - 0.02, 0.078)
				var ycs := 0.65
				while ycs < y_top_p - 0.25:
					_build_pvc_clamp_x(b, pz_p, ycs, x_w_p, s_p)
					_build_pvc_pipe_segment(b, xp, pz_p, ycs + 0.02, ycs + 0.07, 0.096)
					ycs += 1.50
				_beam_between(b, "ong_pvc_trang", Vector3(xp, 0.24, pz_p), Vector3(x_w_p + s_p * 0.31, 0.105, pz_p), 0.078, 0.078, Color(0.88, 0.90, 0.94), Color.WHITE, true)
				_box_mm(b, "hoc_toi_thang", minf(x_w_p + s_p * 0.304, x_w_p + s_p * 0.318), 0.086, pz_p - 0.026, maxf(x_w_p + s_p * 0.304, x_w_p + s_p * 0.318), 0.124, pz_p + 0.026, Color.WHITE, Color.WHITE, false)


# =============================================================================
# 3. Hệ mái hắt tầng 1 (vươn 0.95 u, miter 45°, bottom = true) & gờ tầng 2
# =============================================================================

func _build_mitered_skirt_polyline(
	b: Builder,
	pts_in: Array,
	pts_out: Array,
	y_soffit: float,
	y_fascia_top: float,
	y_wall_top: float,
	slope_mat: String,
	cap_ends: bool,
	add_ribs: bool
) -> void:
	var lo_trim := Color(0.88, 0.89, 0.92)
	var lo_tile := Color(0.88, 0.85, 0.85)
	var seg_cnt := pts_in.size() - 1
	for i in seg_cnt:
		var a_in: Vector2 = pts_in[i]
		var b_in: Vector2 = pts_in[i + 1]
		var a_out: Vector2 = pts_out[i]
		var b_out: Vector2 = pts_out[i + 1]
		var mid_in := 0.5 * (a_in + b_in)
		var mid_out := 0.5 * (a_out + b_out)
		var out_2d := (mid_out - mid_in).normalized()
		var out_dir := Vector3(out_2d.x, 0.0, out_2d.y)

		# 1. Mặt đáy phẳng dưới mái hắt (Vector3.DOWN -> nhìn từ y=1.7u kín đặc 100%)
		_quad_auto(
			b, "cot_trang",
			Vector3(a_in.x, y_soffit, a_in.y),
			Vector3(b_in.x, y_soffit, b_in.y),
			Vector3(b_out.x, y_soffit, b_out.y),
			Vector3(a_out.x, y_soffit, a_out.y),
			Vector3.DOWN, lo_trim, Color.WHITE
		)
		# 2. Diềm trắng đứng ngoài mép mái hắt
		_quad_auto(
			b, "cot_trang",
			Vector3(a_out.x, y_soffit, a_out.y),
			Vector3(b_out.x, y_soffit, b_out.y),
			Vector3(b_out.x, y_fascia_top, b_out.y),
			Vector3(a_out.x, y_fascia_top, a_out.y),
			out_dir, lo_trim, Color.WHITE
		)
		# 3. Mặt dốc ngói đỏ phía trên (góc > 26.5° để ngói ống hướng dọc dốc trên cả 4 hướng)
		_quad_auto(
			b, slope_mat,
			Vector3(a_out.x, y_fascia_top, a_out.y),
			Vector3(b_out.x, y_fascia_top, b_out.y),
			Vector3(b_in.x, y_wall_top, b_in.y),
			Vector3(a_in.x, y_wall_top, a_in.y),
			Vector3(out_2d.x * 0.45, 1.0, out_2d.y * 0.45),
			lo_tile, Color.WHITE
		)

		if add_ribs:
			var seg_len := a_in.distance_to(b_in)
			var rib_n := maxi(2, int(roundf(seg_len / 3.9)))
			var tang_2d := (b_in - a_in).normalized()
			for r in range(1, rib_n):
				var t := float(r) / float(rib_n)
				var r_in := a_in.lerp(b_in, t)
				var r_out := a_out.lerp(b_out, t)
				var hw_r := tang_2d * 0.045
				_quad_auto(
					b, "cot_trang",
					Vector3(r_out.x - hw_r.x, y_fascia_top + 0.025, r_out.y - hw_r.y),
					Vector3(r_out.x + hw_r.x, y_fascia_top + 0.025, r_out.y + hw_r.y),
					Vector3(r_in.x + hw_r.x, y_wall_top + 0.025, r_in.y + hw_r.y),
					Vector3(r_in.x - hw_r.x, y_wall_top + 0.025, r_in.y - hw_r.y),
					Vector3.UP, Color.WHITE, Color.WHITE
				)

	if cap_ends and pts_in.size() >= 2:
		var s_in: Vector2 = pts_in[0]
		var s_out: Vector2 = pts_out[0]
		var s_next: Vector2 = pts_in[1]
		var n_start := (s_in - s_next).normalized()
		_quad_auto(
			b, "cot_trang",
			Vector3(s_in.x, y_soffit, s_in.y),
			Vector3(s_out.x, y_soffit, s_out.y),
			Vector3(s_out.x, y_fascia_top, s_out.y),
			Vector3(s_in.x, y_wall_top, s_in.y),
			Vector3(n_start.x, 0.0, n_start.y), lo_trim, Color.WHITE
		)
		var e_in: Vector2 = pts_in[pts_in.size() - 1]
		var e_out: Vector2 = pts_out[pts_out.size() - 1]
		var e_prev: Vector2 = pts_in[pts_in.size() - 2]
		var n_end := (e_in - e_prev).normalized()
		_quad_auto(
			b, "cot_trang",
			Vector3(e_out.x, y_soffit, e_out.y),
			Vector3(e_in.x, y_soffit, e_in.y),
			Vector3(e_in.x, y_wall_top, e_in.y),
			Vector3(e_out.x, y_fascia_top, e_out.y),
			Vector3(n_end.x, 0.0, n_end.y), lo_trim, Color.WHITE
		)


func _append_rounded_corner_fan(
	pts_in: Array[Vector2],
	pts_out: Array[Vector2],
	wall_corner: Vector2,
	arc_center: Vector2,
	rx: float,
	rz: float,
	ang_start: float,
	ang_end: float,
	fan_segs: int = 6
) -> void:
	for k in range(fan_segs + 1):
		var t_k := float(k) / float(fan_segs)
		var ang := lerpf(ang_start, ang_end, t_k)
		pts_in.append(wall_corner)
		pts_out.append(arc_center + Vector2(cos(ang) * rx, sin(ang) * rz))


func _emit_raised_slope_band_quad(
	b: Builder,
	mat_key: String,
	p0_lo: Vector3,
	p1_lo: Vector3,
	p1_hi: Vector3,
	p0_hi: Vector3,
	slope_n: Vector3,
	out_dir: Vector3,
	thick: float
) -> void:
	var off := slope_n * thick
	var q0_lo := p0_lo + off
	var q1_lo := p1_lo + off
	var q1_hi := p1_hi + off
	var q0_hi := p0_hi + off
	var lo_c := Color(0.90, 0.91, 0.94)
	_quad_auto(b, mat_key, q0_lo, q1_lo, q1_hi, q0_hi, slope_n, Color.WHITE, Color.WHITE)
	_quad_auto(b, mat_key, p0_lo, p1_lo, q1_lo, q0_lo, (out_dir - Vector3(0.0, 0.55, 0.0)).normalized(), lo_c, Color.WHITE)
	_quad_auto(b, mat_key, q0_hi, q1_hi, p1_hi, p0_hi, Vector3.UP, lo_c, Color.WHITE)


func _build_seno_skirt_with_stripe(
	b: Builder,
	pts_in: Array[Vector2],
	pts_out: Array[Vector2],
	y_soffit: float,
	y_fascia_top: float,
	y_wall_top: float,
	slope_mat: String,
	has_mid_stripe: bool,
	has_short_ticks: bool,
	cap_ends: bool,
	back_shelf: float = 0.0
) -> void:
	var lo_trim := Color(0.88, 0.89, 0.92)
	var lo_seno := Color(0.92, 0.89, 0.89)
	var t_s0 := 0.34
	var t_s1 := 0.50
	var stripe_h := 0.034
	var seg_cnt := pts_in.size() - 1

	for i in seg_cnt:
		var a_in: Vector2 = pts_in[i]
		var b_in: Vector2 = pts_in[i + 1]
		var a_out: Vector2 = pts_out[i]
		var b_out: Vector2 = pts_out[i + 1]
		var is_fan := a_in.distance_squared_to(b_in) < 1e-6
		var mid_out := 0.5 * (a_out + b_out)
		var mid_in := 0.5 * (a_in + b_in)
		var out_2d := (mid_out - mid_in).normalized()
		var out_dir := Vector3(out_2d.x, 0.0, out_2d.y)
		var slope_ref := Vector3(out_2d.x * 0.48, 1.0, out_2d.y * 0.48).normalized()

		# Diềm trắng đứng ngoài mép mái hắt / sê-nô
		_quad_auto(
			b, "cot_trang",
			Vector3(a_out.x, y_soffit, a_out.y),
			Vector3(b_out.x, y_soffit, b_out.y),
			Vector3(b_out.x, y_fascia_top, b_out.y),
			Vector3(a_out.x, y_fascia_top, a_out.y),
			out_dir, lo_trim, Color.WHITE
		)

		var pa_out := Vector3(a_out.x, y_fascia_top, a_out.y)
		var pb_out := Vector3(b_out.x, y_fascia_top, b_out.y)
		var pa_in := Vector3(a_in.x, y_wall_top, a_in.y)
		var pb_in := Vector3(b_in.x, y_wall_top, b_in.y)

		if is_fan:
			# Quạt bo tròn góc mềm (tam giác phẳng tuyệt đối, bottom = true 100%)
			_tri_auto(
				b, "cot_trang",
				Vector3(a_in.x, y_soffit, a_in.y),
				Vector3(b_out.x, y_soffit, b_out.y),
				Vector3(a_out.x, y_soffit, a_out.y),
				Vector3.DOWN, lo_trim, Color.WHITE, Color.WHITE
			)
			_tri_auto(
				b, slope_mat,
				pa_out, pb_out, pa_in,
				slope_ref, lo_seno, lo_seno, Color.WHITE
			)
			if has_mid_stripe:
				var fn := (pb_out - pa_out).cross(pa_in - pa_out).normalized()
				if fn.dot(slope_ref) < 0.0:
					fn = -fn
				_emit_raised_slope_band_quad(
					b, "cot_trang",
					pa_out.lerp(pa_in, t_s0),
					pb_out.lerp(pa_in, t_s0),
					pb_out.lerp(pa_in, t_s1),
					pa_out.lerp(pa_in, t_s1),
					fn, out_dir, stripe_h
				)
		else:
			# Đoạn thẳng: mặt đáy phẳng (Vector3.DOWN) + mặt nghiêng phẳng mịn
			var sh_a := a_in - out_2d * back_shelf
			var sh_b := b_in - out_2d * back_shelf
			_quad_auto(
				b, "cot_trang",
				Vector3(sh_a.x, y_soffit, sh_a.y),
				Vector3(sh_b.x, y_soffit, sh_b.y),
				Vector3(b_out.x, y_soffit, b_out.y),
				Vector3(a_out.x, y_soffit, a_out.y),
				Vector3.DOWN, lo_trim, Color.WHITE
			)
			_quad_auto(
				b, slope_mat,
				pa_out, pb_out, pb_in, pa_in,
				slope_ref, lo_seno, Color.WHITE
			)
			if back_shelf > 0.005:
				_quad_auto(
					b, slope_mat,
					pa_in, pb_in,
					Vector3(sh_b.x, y_wall_top, sh_b.y),
					Vector3(sh_a.x, y_wall_top, sh_a.y),
					Vector3.UP, Color.WHITE, Color.WHITE
				)
			if has_mid_stripe:
				var fn_s := (pb_out - pa_out).cross(pa_in - pa_out).normalized()
				if fn_s.dot(slope_ref) < 0.0:
					fn_s = -fn_s
				_emit_raised_slope_band_quad(
					b, "cot_trang",
					pa_out.lerp(pa_in, t_s0),
					pb_out.lerp(pb_in, t_s0),
					pb_out.lerp(pb_in, t_s1),
					pa_out.lerp(pa_in, t_s1),
					fn_s, out_dir, stripe_h
				)
				if has_short_ticks:
					var seg_len := a_in.distance_to(b_in)
					var tick_n := maxi(2, int(roundf(seg_len / 4.325)))
					var tang_2d := (b_in - a_in).normalized()
					for tk in range(1, tick_n):
						var u_t := float(tk) / float(tick_n)
						var c_out := pa_out.lerp(pb_out, u_t)
						var c_in := pa_in.lerp(pb_in, u_t)
						var hw_t := Vector3(tang_2d.x, 0.0, tang_2d.y) * 0.052
						_emit_raised_slope_band_quad(
							b, "cot_trang",
							c_out.lerp(c_in, 0.22) - hw_t,
							c_out.lerp(c_in, 0.22) + hw_t,
							c_out.lerp(c_in, 0.62) + hw_t,
							c_out.lerp(c_in, 0.62) - hw_t,
							fn_s, out_dir, stripe_h + 0.008
						)

	if cap_ends and pts_in.size() >= 2:
		var s_in: Vector2 = pts_in[0]
		var s_out: Vector2 = pts_out[0]
		var n_s2 := Vector2(s_out.y - s_in.y, -(s_out.x - s_in.x)).normalized()
		_quad_auto(
			b, "cot_trang",
			Vector3(s_in.x, y_soffit, s_in.y),
			Vector3(s_out.x, y_soffit, s_out.y),
			Vector3(s_out.x, y_fascia_top, s_out.y),
			Vector3(s_in.x, y_wall_top, s_in.y),
			Vector3(n_s2.x, 0.0, n_s2.y), lo_trim, Color.WHITE
		)
		var last := pts_in.size() - 1
		var e_in: Vector2 = pts_in[last]
		var e_out: Vector2 = pts_out[last]
		var n_e2 := Vector2(-(e_out.y - e_in.y), e_out.x - e_in.x).normalized()
		_quad_auto(
			b, "cot_trang",
			Vector3(e_out.x, y_soffit, e_out.y),
			Vector3(e_in.x, y_soffit, e_in.y),
			Vector3(e_in.x, y_wall_top, e_in.y),
			Vector3(e_out.x, y_fascia_top, e_out.y),
			Vector3(n_e2.x, 0.0, n_e2.y), lo_trim, Color.WHITE
		)


func _build_north_f1_tin_awning(b: Builder, x0: float, x1: float, y_f1: float) -> void:
	# Mái hắt tôn sóng nghiêng Tầng 1 mặt sau Bắc + ke sắt tam giác xám thép sậm khớp 100% trụ tường đặc 5 nhịp phòng (Góc 13: s033)
	var y_attach := y_f1 - 0.10
	var y_eave := y_f1 - 0.56
	var z_in := Z_MIN
	var z_out := Z_MIN - 0.84
	var thick := 0.042
	var n_up := Vector3(0.0, absf(z_in - z_out), -(y_attach - y_eave)).normalized()
	var n_dn := -n_up

	_quad_auto(
		b, "ton_mai_hat",
		Vector3(x0, y_eave + thick, z_out),
		Vector3(x1, y_eave + thick, z_out),
		Vector3(x1, y_attach + thick, z_in),
		Vector3(x0, y_attach + thick, z_in),
		n_up, Color(0.88, 0.88, 0.90), Color.WHITE
	)
	_quad_auto(
		b, "gam_ton_xam",
		Vector3(x0, y_eave, z_out),
		Vector3(x0, y_attach, z_in),
		Vector3(x1, y_attach, z_in),
		Vector3(x1, y_eave, z_out),
		n_dn, Color(0.80, 0.82, 0.86), Color.WHITE
	)
	_box_mm(b, "ton_mai_hat", x0, y_eave - 0.060, z_out, x1, y_eave + thick, z_out + 0.032, Color(0.84, 0.85, 0.88), Color.WHITE, true)
	_box_mm(b, "cot_trang", x0, y_attach + thick - 0.01, z_in - 0.055, x1, y_attach + thick + 0.032, z_in, Color(0.90, 0.91, 0.94), Color.WHITE, true)

	var bay_step := (X_MAX - X_MIN) / 12.0 # 4.325m chuẩn 12 nhịp mặt Bắc
	var seam_indices: Array[int] = [1, 2, 3, 4]
	if x0 >= 0.0:
		seam_indices = [8, 9, 10, 11]
	for s_idx: int in seam_indices:
		var rx := X_MIN + float(s_idx) * bay_step
		_beam_between(
			b, "cot_trang",
			Vector3(rx, y_attach + thick + 0.012, z_in - 0.02),
			Vector3(rx, y_eave + thick + 0.012, z_out + 0.02),
			0.050, 0.020, Color(0.92, 0.93, 0.96), Color.WHITE, true
		)

	for end_x: float in [x0, x1]:
		var sx_a := end_x if is_equal_approx(end_x, x0) else (end_x - 0.028)
		var sx_b := (end_x + 0.028) if is_equal_approx(end_x, x0) else end_x
		_tri_auto(b, "cot_trang", Vector3(sx_a, y_eave, z_out), Vector3(sx_a, y_eave, z_in), Vector3(sx_a, y_attach + thick, z_in), Vector3.LEFT, Color(0.90, 0.92, 0.96), Color(0.90, 0.92, 0.96), Color.WHITE)
		_tri_auto(b, "cot_trang", Vector3(sx_b, y_eave, z_out), Vector3(sx_b, y_attach + thick, z_in), Vector3(sx_b, y_eave, z_in), Vector3.RIGHT, Color(0.90, 0.92, 0.96), Color.WHITE, Color(0.90, 0.92, 0.96))
		_box_mm(b, "cot_trang", sx_a, y_eave - 0.020, z_out, sx_b, y_eave, z_in, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	var lo_st := Color(0.42, 0.45, 0.50)
	var hi_st := Color(0.62, 0.65, 0.70)
	for t_p: float in [0.42, 0.86]:
		var zp := lerpf(z_in, z_out, t_p)
		var yp := lerpf(y_attach, y_eave, t_p) - 0.038
		_box_mm(b, "khung_thep_xam", x0 + 0.03, yp - 0.016, zp - 0.016, x1 - 0.03, yp + 0.016, zp + 0.016, lo_st, hi_st, true)

	var bracket_xs: Array[float] = []
	if x0 < 0.0:
		bracket_xs.append(X_MIN + 0.34)
		for bi in 5:
			bracket_xs.append(X_MIN + (float(bi) + 0.5) * bay_step)
			if bi < 4:
				bracket_xs.append(X_MIN + float(bi + 1) * bay_step)
		bracket_xs.append(-3.74)
	else:
		bracket_xs.append(3.74)
		for bi in range(7, 12):
			bracket_xs.append(X_MIN + (float(bi) + 0.5) * bay_step)
			if bi < 11:
				bracket_xs.append(X_MIN + float(bi + 1) * bay_step)
		bracket_xs.append(X_MAX - 0.34)

	for bx: float in bracket_xs:
		_box_mm(b, "khung_thep_xam", bx - 0.018, y_eave - 0.28, z_in - 0.038, bx + 0.018, y_attach - 0.02, z_in, lo_st, hi_st, true)
		_beam_between(b, "khung_thep_xam", Vector3(bx, y_attach - 0.022, z_in - 0.02), Vector3(bx, y_eave - 0.022, z_out + 0.03), 0.038, 0.038, lo_st, hi_st, true)
		_beam_between(b, "khung_thep_xam", Vector3(bx, y_eave - 0.26, z_in - 0.025), Vector3(bx, y_eave + 0.02, z_out + 0.10), 0.032, 0.032, lo_st, hi_st, true)
		_beam_between(b, "khung_thep_xam", Vector3(bx, y_eave - 0.08, z_in - 0.025), Vector3(bx, y_eave + 0.14, lerpf(z_in, z_out, 0.48)), 0.026, 0.026, lo_st, hi_st, true)


func _build_floor1_awnings(b: Builder, y_f1: float) -> void:
	# 1. Mái hắt tầng 1: Cánh Tây & Đông dừng ở 10.496 (0% đồng phẳng ban công 10.50); Bắc chừa khe 4 ống PVC; 2 đầu hồi Nam bo tròn
	var p := maxf(awning_projection, 0.80)
	var p_in_x := 0.44
	var y_sof := y_f1 - 0.18
	var y_fas := y_f1 - 0.04
	var y_top := y_f1 + 0.50

	if show_stair_screens:
		var west_in: Array[Vector2] = [Vector2(X_MIN, 10.496), Vector2(X_MIN, Z_MIN)]
		var west_out: Array[Vector2] = [Vector2(X_MIN - p, 10.496), Vector2(X_MIN - p, Z_MIN)]
		_build_seno_skirt_with_stripe(b, west_in, west_out, y_sof, y_fas, y_top, "seno_kem_hong", true, true, true, 0.0)

		var east_in: Array[Vector2] = [Vector2(X_MAX, Z_MIN), Vector2(X_MAX, 10.496)]
		var east_out: Array[Vector2] = [Vector2(X_MAX + p, Z_MIN), Vector2(X_MAX + p, 10.496)]
		_build_seno_skirt_with_stripe(b, east_in, east_out, y_sof, y_fas, y_top, "seno_kem_hong", true, true, true, 0.0)

		_build_north_f1_tin_awning(b, -25.66, -3.64, y_f1)
		_build_north_f1_tin_awning(b, 3.64, 25.66, y_f1)

		# Đầu hồi Nam cánh Tây: bo tròn cả góc trong-Nam lẫn góc ngoài Tây-Nam vòng về lưng hộp ban công Cấp 2 tại z = 14.482
		var sw_in: Array[Vector2] = []
		var sw_out: Array[Vector2] = []
		sw_in.append(Vector2(X_W_CORR_END, 14.40))
		sw_out.append(Vector2(X_W_CORR_END + p_in_x, 14.40))
		_append_rounded_corner_fan(sw_in, sw_out, Vector2(X_W_CORR_END, Z_MAX), Vector2(X_W_CORR_END, Z_MAX), p_in_x, p, 0.0, PI * 0.5, 6)
		_append_rounded_corner_fan(sw_in, sw_out, Vector2(X_MIN, Z_MAX), Vector2(X_MIN, Z_MAX), 0.44, p, PI * 0.5, PI, 6)
		sw_in.append(Vector2(X_MIN, 14.482))
		sw_out.append(Vector2(X_MIN - 0.44, 14.482))
		_build_seno_skirt_with_stripe(b, sw_in, sw_out, y_sof, y_fas, y_top, "seno_kem_hong", true, false, false, 0.0)
		_quad_auto(
			b, "cot_trang",
			Vector3(X_W_CORR_END, y_sof, 14.40),
			Vector3(X_W_CORR_END + p_in_x, y_sof, 14.40),
			Vector3(X_W_CORR_END + p_in_x, y_fas, 14.40),
			Vector3(X_W_CORR_END, y_top, 14.40),
			Vector3.FORWARD, Color(0.88, 0.89, 0.92), Color.WHITE
		)
		var fn_sw := Vector3(0.0, p, y_top - y_fas).normalized()
		for xt_w: float in [-23.62, -20.40]:
			var p_ow := Vector3(xt_w, y_fas, Z_MAX + p)
			var p_iw := Vector3(xt_w, y_top, Z_MAX)
			var dx_tw := Vector3(0.055, 0.0, 0.0)
			_emit_raised_slope_band_quad(
				b, "cot_trang",
				p_ow.lerp(p_iw, 0.22) - dx_tw,
				p_ow.lerp(p_iw, 0.22) + dx_tw,
				p_ow.lerp(p_iw, 0.62) + dx_tw,
				p_ow.lerp(p_iw, 0.62) - dx_tw,
				fn_sw, Vector3.BACK, 0.042
			)

		# Đầu hồi Nam cánh Đông: đối xứng gương 100%, vòng từ lưng hộp ban công Cấp 2 z = 14.482 bo góc Đông-Nam & trong-Nam
		var se_in: Array[Vector2] = []
		var se_out: Array[Vector2] = []
		se_in.append(Vector2(X_MAX, 14.482))
		se_out.append(Vector2(X_MAX + 0.44, 14.482))
		_append_rounded_corner_fan(se_in, se_out, Vector2(X_MAX, Z_MAX), Vector2(X_MAX, Z_MAX), 0.44, p, 0.0, PI * 0.5, 6)
		_append_rounded_corner_fan(se_in, se_out, Vector2(X_E_CORR_START, Z_MAX), Vector2(X_E_CORR_START, Z_MAX), p_in_x, p, PI * 0.5, PI, 6)
		se_in.append(Vector2(X_E_CORR_START, 14.40))
		se_out.append(Vector2(X_E_CORR_START - p_in_x, 14.40))
		_build_seno_skirt_with_stripe(b, se_in, se_out, y_sof, y_fas, y_top, "seno_kem_hong", true, false, false, 0.0)
		_quad_auto(
			b, "cot_trang",
			Vector3(X_E_CORR_START - p_in_x, y_sof, 14.40),
			Vector3(X_E_CORR_START, y_sof, 14.40),
			Vector3(X_E_CORR_START, y_top, 14.40),
			Vector3(X_E_CORR_START - p_in_x, y_fas, 14.40),
			Vector3.FORWARD, Color(0.88, 0.89, 0.92), Color.WHITE
		)
		var fn_se := Vector3(0.0, p, y_top - y_fas).normalized()
		for xt: float in [20.40, 23.62]:
			var p_o := Vector3(xt, y_fas, Z_MAX + p)
			var p_i := Vector3(xt, y_top, Z_MAX)
			var dx_t := Vector3(0.055, 0.0, 0.0)
			_emit_raised_slope_band_quad(
				b, "cot_trang",
				p_o.lerp(p_i, 0.22) - dx_t,
				p_o.lerp(p_i, 0.22) + dx_t,
				p_o.lerp(p_i, 0.62) + dx_t,
				p_o.lerp(p_i, 0.62) - dx_t,
				fn_se, Vector3.BACK, 0.042
			)
	else:
		var fw_in: Array[Vector2] = []
		var fw_out: Array[Vector2] = []
		fw_in.append(Vector2(X_W_CORR_END, 14.40))
		fw_out.append(Vector2(X_W_CORR_END + p_in_x, 14.40))
		_append_rounded_corner_fan(fw_in, fw_out, Vector2(X_W_CORR_END, Z_MAX), Vector2(X_W_CORR_END, Z_MAX), p_in_x, p, 0.0, PI * 0.5, 6)
		_append_rounded_corner_fan(fw_in, fw_out, Vector2(X_MIN, Z_MAX), Vector2(X_MIN, Z_MAX), p, p, PI * 0.5, PI, 6)
		fw_in.append(Vector2(X_MIN, Z_MIN))
		fw_out.append(Vector2(X_MIN - p, Z_MIN))
		_build_seno_skirt_with_stripe(b, fw_in, fw_out, y_sof, y_fas, y_top, "seno_kem_hong", true, true, true, 0.0)

		var fe_in: Array[Vector2] = []
		var fe_out: Array[Vector2] = []
		fe_in.append(Vector2(X_MAX, Z_MIN))
		fe_out.append(Vector2(X_MAX + p, Z_MIN))
		_append_rounded_corner_fan(fe_in, fe_out, Vector2(X_MAX, Z_MAX), Vector2(X_MAX, Z_MAX), p, p, 0.0, PI * 0.5, 6)
		_append_rounded_corner_fan(fe_in, fe_out, Vector2(X_E_CORR_START, Z_MAX), Vector2(X_E_CORR_START, Z_MAX), p_in_x, p, PI * 0.5, PI, 6)
		fe_in.append(Vector2(X_E_CORR_START, 14.40))
		fe_out.append(Vector2(X_E_CORR_START - p_in_x, 14.40))
		_build_seno_skirt_with_stripe(b, fe_in, fe_out, y_sof, y_fas, y_top, "seno_kem_hong", true, true, true, 0.0)

		_build_north_f1_tin_awning(b, -25.66, -3.64, y_f1)
		_build_north_f1_tin_awning(b, 3.64, 25.66, y_f1)

	# 2. Mặt trong lòng chữ U (r02_courtyard_u.png):
	var pi := 0.44
	var yi_sof := y_f1 - 0.17
	var yi_fas := y_f1 - 0.04
	var yi_top := y_f1 + 0.34
	var z_left_end := 14.40 if show_stair_screens else Z_MAX
	var z_right_end := 14.40 if show_stair_screens else Z_MAX

	if show_portico:
		var in_left_i: Array[Vector2] = [
			Vector2(X_W_CORR_END, z_left_end),
			Vector2(X_W_CORR_END, Z_N_CORR_END),
			Vector2(-3.05, Z_N_CORR_END),
		]
		var in_left_o: Array[Vector2] = [
			Vector2(X_W_CORR_END + pi, z_left_end),
			Vector2(X_W_CORR_END + pi, Z_N_CORR_END + pi),
			Vector2(-3.05, Z_N_CORR_END + pi),
		]
		_build_seno_skirt_with_stripe(b, in_left_i, in_left_o, yi_sof, yi_fas, yi_top, "seno_kem_hong", false, false, true, 0.24)

		var in_right_i: Array[Vector2] = [
			Vector2(3.05, Z_N_CORR_END),
			Vector2(X_E_CORR_START, Z_N_CORR_END),
			Vector2(X_E_CORR_START, z_right_end),
		]
		var in_right_o: Array[Vector2] = [
			Vector2(3.05, Z_N_CORR_END + pi),
			Vector2(X_E_CORR_START - pi, Z_N_CORR_END + pi),
			Vector2(X_E_CORR_START - pi, z_right_end),
		]
		_build_seno_skirt_with_stripe(b, in_right_i, in_right_o, yi_sof, yi_fas, yi_top, "seno_kem_hong", false, false, true, 0.24)
	else:
		var in_all_i: Array[Vector2] = [
			Vector2(X_W_CORR_END, z_left_end),
			Vector2(X_W_CORR_END, Z_N_CORR_END),
			Vector2(X_E_CORR_START, Z_N_CORR_END),
			Vector2(X_E_CORR_START, z_right_end),
		]
		var in_all_o: Array[Vector2] = [
			Vector2(X_W_CORR_END + pi, z_left_end),
			Vector2(X_W_CORR_END + pi, Z_N_CORR_END + pi),
			Vector2(X_E_CORR_START - pi, Z_N_CORR_END + pi),
			Vector2(X_E_CORR_START - pi, z_right_end),
		]
		_build_seno_skirt_with_stripe(b, in_all_i, in_all_o, yi_sof, yi_fas, yi_top, "seno_kem_hong", false, false, true, 0.24)


func _build_floor2_cornice(b: Builder, y_f2: float) -> void:
	# Gờ phân tầng Tầng 2 tách đôi tại [-3.48 .. +3.48] không cắt ngang cửa sổ 24 ô buồng thang Bắc (Góc 07 & Góc 13)
	var p2 := 0.22
	var p2_n := 0.42
	var y_sof := y_f2 - 0.12
	var y_fas := y_f2 - 0.03
	var y_top := y_f2 + 0.16
	var z_stop := 10.496 if show_stair_screens else Z_MAX

	var cw_in: Array[Vector2] = [
		Vector2(X_MIN, z_stop),
		Vector2(X_MIN, Z_MIN),
		Vector2(-3.62, Z_MIN),
	]
	var cw_out: Array[Vector2] = [
		Vector2(X_MIN - p2, z_stop),
		Vector2(X_MIN - p2, Z_MIN - p2_n),
		Vector2(-3.62, Z_MIN - p2_n),
	]
	_build_seno_skirt_with_stripe(b, cw_in, cw_out, y_sof, y_fas, y_top, "seno_kem_hong", false, false, true, 0.0)

	var ce_in: Array[Vector2] = [
		Vector2(3.62, Z_MIN),
		Vector2(X_MAX, Z_MIN),
		Vector2(X_MAX, z_stop),
	]
	var ce_out: Array[Vector2] = [
		Vector2(3.62, Z_MIN - p2_n),
		Vector2(X_MAX + p2, Z_MIN - p2_n),
		Vector2(X_MAX + p2, z_stop),
	]
	_build_seno_skirt_with_stripe(b, ce_in, ce_out, y_sof, y_fas, y_top, "seno_kem_hong", false, false, true, 0.0)

	# Chỉ trắng gờ chân sàn tầng 3 mặt trong lòng chữ U
	var pi2 := 0.16
	_box_mm(b, "cot_trang", X_W_CORR_END - 0.04, y_f2 - 0.14, Z_N_CORR_END - 0.04, -4.48, y_f2, Z_N_CORR_END + pi2, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", 4.48, y_f2 - 0.14, Z_N_CORR_END - 0.04, X_E_CORR_START + 0.04, y_f2, Z_N_CORR_END + pi2, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", X_W_CORR_END - 0.04, y_f2 - 0.14, Z_N_CORR_END, X_W_CORR_END + pi2, y_f2, Z_MAX, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", X_E_CORR_START - pi2, y_f2 - 0.14, Z_N_CORR_END, X_E_CORR_START + 0.04, y_f2, Z_MAX, Color(0.90, 0.91, 0.94), Color.WHITE, true)


# =============================================================================
# 4. Đầu hồi Nam (gạch ốp cam + băng biển xanh) & Ô cầu thang góc Nam (lam gió trắng)
# =============================================================================

func _xy_stroke_3d(
	b: Builder,
	key: String,
	xa: float, ya: float,
	xb: float, yb: float,
	thick: float,
	z0: float, z1: float,
	lo_col: Color = Color(0.74, 0.80, 0.89),
	hi_col: Color = Color.WHITE
) -> void:
	var dx := xb - xa
	var dy := yb - ya
	var seg_len := sqrt(dx * dx + dy * dy)
	if seg_len < 0.002:
		return
	var ang := atan2(dy, dx)
	var c := Vector3(0.5 * (xa + xb), 0.5 * (ya + yb), 0.5 * (z0 + z1))
	b.box(key, Transform3D(Basis(Vector3.BACK, ang), c), Vector3(seg_len, thick, absf(z1 - z0)), lo_col, hi_col, true)


func _draw_vn_glyph_3d(
	b: Builder,
	ch: String,
	diac: String,
	x0: float,
	y0: float,
	w: float,
	h: float,
	t: float,
	z0: float,
	z1: float
) -> void:
	var k := "lam_trang_sang"
	var lo_tx := Color(0.74, 0.80, 0.89)
	var xc := x0 + 0.5 * w
	var yc := y0 + 0.5 * h
	var x1 := x0 + w
	var y1 := y0 + h

	if ch == "I" or ch == "|":
		_box_mm(b, k, xc - 0.5 * t, y0, z0, xc + 0.5 * t, y1, z1, lo_tx, Color.WHITE, true)
	elif ch == "-":
		_box_mm(b, k, x0, yc - 0.5 * t, z0, x1, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "*":
		b.box(k, Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(xc, yc, 0.5 * (z0 + z1))), Vector3(t * 1.55, t * 1.55, absf(z1 - z0)), lo_tx, Color.WHITE, true)
	elif ch == "T":
		_box_mm(b, k, x0, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc - 0.5 * t, y0, z0, xc + 0.5 * t, y1 - t, z1, lo_tx, Color.WHITE, true)
	elif ch == "L":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y0, z0, x1, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "E":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, yc - 0.5 * t, z0, x1 - 0.22 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y0, z0, x1, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "H":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, yc - 0.5 * t, z0, x1 - t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "O" or ch == "0":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y1 - t, z0, x1 - 0.25 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1 - 0.25 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
		if ch == "0":
			_xy_stroke_3d(b, k, x0 + 0.34 * t, y0 + 0.22 * t, x1 - 0.34 * t, y1 - 0.22 * t, t * 0.80, z0, z1)
	elif ch == "C":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "U":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1 - 0.25 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "D":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y1 - t, z0, x1 - 0.45 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y0, z0, x1 - 0.45 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + 0.65 * t, z0, x1, y1 - 0.65 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "N":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, x0 + 0.65 * t, y1 - 0.25 * t, x1 - 0.65 * t, y0 + 0.25 * t, t * 0.92, z0, z1)
	elif ch == "A":
		_xy_stroke_3d(b, k, x0 + 0.45 * t, y0, xc, y1 - 0.15 * t, t * 0.95, z0, z1)
		_xy_stroke_3d(b, k, x1 - 0.45 * t, y0, xc, y1 - 0.15 * t, t * 0.95, z0, z1)
		_box_mm(b, k, x0 + 0.22 * w, y0 + 0.34 * h, z0, x1 - 0.22 * w, y0 + 0.34 * h + 0.90 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "V":
		_xy_stroke_3d(b, k, x0 + 0.45 * t, y1, xc, y0 + 0.15 * t, t * 0.95, z0, z1)
		_xy_stroke_3d(b, k, x1 - 0.45 * t, y1, xc, y0 + 0.15 * t, t * 0.95, z0, z1)
	elif ch == "P":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y1 - t, z0, x1 - 0.35 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, yc - 0.5 * t, z0, x1 - 0.35 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, yc, z0, x1, y1 - 0.25 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "R":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y1 - t, z0, x1 - 0.35 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, yc - 0.5 * t, z0, x1 - 0.35 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, yc, z0, x1, y1 - 0.25 * t, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, xc + 0.05 * t, yc - 0.10 * t, x1 - 0.35 * t, y0 + 0.15 * t, t * 0.92, z0, z1)
	elif ch == "G":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1, y0 + t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, yc + 0.15 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc - 0.10 * t, yc - 0.35 * t, z0, x1, yc + 0.55 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "Y":
		_xy_stroke_3d(b, k, x0 + 0.45 * t, y1, xc, yc - 0.05 * t, t * 0.95, z0, z1)
		_xy_stroke_3d(b, k, x1 - 0.45 * t, y1, xc, yc - 0.05 * t, t * 0.95, z0, z1)
		_box_mm(b, k, xc - 0.5 * t, y0, z0, xc + 0.5 * t, yc, z1, lo_tx, Color.WHITE, true)
	elif ch == "M":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, x0 + 0.55 * t, y1 - 0.10 * t, xc, y0 + 0.30 * h, t * 0.92, z0, z1)
		_xy_stroke_3d(b, k, x1 - 0.55 * t, y1 - 0.10 * t, xc, y0 + 0.30 * h, t * 0.92, z0, z1)
	elif ch == "B":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y1 - t, z0, x1 - 0.30 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, yc - 0.5 * t, z0, x1 - 0.30 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + t, y0, z0, x1 - 0.30 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, yc + 0.10 * t, z0, x1, y1 - 0.20 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + 0.20 * t, z0, x1, yc - 0.10 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "K":
		_box_mm(b, k, x0, y0, z0, x0 + t, y1, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, x1 - 0.55 * t, y1 - 0.10 * t, x0 + 0.85 * t, yc + 0.05 * t, t * 0.92, z0, z1)
		_xy_stroke_3d(b, k, x0 + 0.85 * t, yc + 0.05 * t, x1 - 0.45 * t, y0 + 0.10 * t, t * 0.92, z0, z1)
	elif ch == "Q":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y1 - t, z0, x1 - 0.25 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1 - 0.25 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, xc + 0.12 * w, y0 + 0.32 * h, x1 + 0.06 * t, y0 - 0.34 * t, t * 0.92, z0, z1)
	elif ch == "S":
		_box_mm(b, k, x0 + 0.20 * t, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0, yc + 0.10 * t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.20 * t, yc - 0.5 * t, z0, x1 - 0.20 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, yc - 0.10 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0, y0, z0, x1 - 0.20 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "2":
		_box_mm(b, k, x0 + 0.20 * t, y1 - t, z0, x1 - 0.20 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, yc + 0.05 * t, z0, x1, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.20 * t, yc - 0.5 * t, z0, x1 - 0.20 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, yc - 0.05 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0, y0, z0, x1, y0 + t, z1, lo_tx, Color.WHITE, true)
	elif ch == "6":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.20 * t, y1 - t, z0, x1 - 0.20 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.20 * t, y0, z0, x1 - 0.20 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, yc + 0.10 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.20 * t, yc - 0.5 * t, z0, x1 - 0.20 * t, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
	elif ch == "7":
		_box_mm(b, k, x0, y1 - t, z0, x1, y1, z1, lo_tx, Color.WHITE, true)
		_xy_stroke_3d(b, k, x1 - 0.55 * t, y1 - t, x0 + 0.55 * t, y0 + 0.10 * t, t * 0.92, z0, z1)

	# Dấu tiếng Việt 3D (hạ dấu nặng xuống y0 - 1.72*t tạo khe xanh ~1 texel tách rời đáy chữ Ọ, Ậ; bottom = true toàn bộ)
	if diac.contains("w"):
		_xy_stroke_3d(b, k, x1 - 0.10 * t, y1 + 0.05 * t, x1 + 0.78 * t, y1 + 0.92 * t, 0.64 * t, z0, z1)
	if diac.contains("^"):
		var y_hat_lo := y1 + 0.55 * t
		var y_hat_hi := y1 + 2.15 * t
		_xy_stroke_3d(b, k, xc - 0.34 * w, y_hat_lo, xc + 0.02 * w, y_hat_hi, 0.72 * t, z0, z1)
		_xy_stroke_3d(b, k, xc - 0.02 * w, y_hat_hi, xc + 0.34 * w, y_hat_lo, 0.72 * t, z0, z1)
	if diac.contains("~"):
		var y_tl := y1 + 2.66 * t
		_xy_stroke_3d(b, k, xc - 0.34 * w, y_tl - 0.16 * t, xc - 0.11 * w, y_tl + 0.30 * t, 0.64 * t, z0, z1)
		_xy_stroke_3d(b, k, xc - 0.13 * w, y_tl + 0.30 * t, xc + 0.13 * w, y_tl - 0.16 * t, 0.64 * t, z0, z1)
		_xy_stroke_3d(b, k, xc + 0.11 * w, y_tl - 0.16 * t, xc + 0.34 * w, y_tl + 0.30 * t, 0.64 * t, z0, z1)
	if diac.contains("'"):
		_xy_stroke_3d(b, k, xc + 0.12 * w, y1 + 2.25 * t, xc + 0.44 * w, y1 + 3.45 * t, 0.66 * t, z0, z1)
	if diac.contains("\\"):
		var y_gr_off := (1.40 * t) if (diac.contains("w") or diac.contains("^")) else (0.55 * t)
		_xy_stroke_3d(b, k, xc - 0.34 * w, y1 + y_gr_off + 1.35 * t, xc + 0.08 * w, y1 + y_gr_off + 0.20 * t, 0.66 * t, z0, z1)
	if diac.contains("u"):
		var y_br0 := y1 + 0.65 * t
		var y_br1 := y1 + 1.95 * t
		_box_mm(b, k, xc - 0.28 * w, y_br0, z0, xc + 0.28 * w, y_br0 + 0.68 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc - 0.32 * w, y_br0 + 0.40 * t, z0, xc - 0.32 * w + 0.68 * t, y_br1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc + 0.32 * w - 0.68 * t, y_br0 + 0.40 * t, z0, xc + 0.32 * w, y_br1, z1, lo_tx, Color.WHITE, true)
	if diac.contains("."):
		var ds := 1.04 * t
		_box_mm(b, k, xc - 0.5 * ds, y0 - 1.72 * t, z0, xc + 0.5 * ds, y0 - 1.72 * t + ds, z1, lo_tx, Color.WHITE, true)
	if diac.contains("d"):
		_box_mm(b, k, x0 - 0.12 * t, yc - 0.5 * t, z0, x0 + 0.58 * w, yc + 0.5 * t, z1, lo_tx, Color.WHITE, true)
	if diac.contains("?"):
		var y_q_off := (2.55 * t) if diac.contains("^") else (0.55 * t)
		var y_q0 := y1 + y_q_off
		_xy_stroke_3d(b, k, xc - 0.26 * w, y_q0 + 1.28 * t, xc + 0.20 * w, y_q0 + 1.58 * t, 0.60 * t, z0, z1)
		_xy_stroke_3d(b, k, xc + 0.20 * w, y_q0 + 1.58 * t, xc + 0.02 * w, y_q0 + 0.62 * t, 0.60 * t, z0, z1)
		_box_mm(b, k, xc - 0.30 * t, y_q0 - 0.10 * t, z0, xc + 0.30 * t, y_q0 + 0.50 * t, z1, lo_tx, Color.WHITE, true)


func _build_vn_token_line_3d(
	b: Builder,
	tokens: Array,
	x_center: float,
	y_base: float,
	h: float,
	w_norm: float,
	t: float,
	char_gap: float,
	word_gap: float,
	z0: float,
	z1: float
) -> void:
	var total_w := 0.0
	for idx in tokens.size():
		var tk: Array = tokens[idx]
		var ch: String = tk[0]
		if ch == " ":
			total_w += word_gap
		else:
			var cw := (t * 1.35) if (ch == "I" or ch == "|") else ((w_norm * 0.78) if (ch == "-" or ch == "*") else w_norm)
			total_w += cw
			if idx + 1 < tokens.size():
				var nxt: Array = tokens[idx + 1]
				var nxt_ch: String = nxt[0]
				if nxt_ch != " ":
					total_w += char_gap

	var cur_x := x_center - 0.5 * total_w
	for idx in tokens.size():
		var tk: Array = tokens[idx]
		var ch: String = tk[0]
		var diac: String = tk[1]
		if ch == " ":
			cur_x += word_gap
		else:
			var cw := (t * 1.35) if (ch == "I" or ch == "|") else ((w_norm * 0.78) if (ch == "-" or ch == "*") else w_norm)
			_draw_vn_glyph_3d(b, ch, diac, cur_x, y_base, cw, h, t, z0, z1)
			cur_x += cw
			if idx + 1 < tokens.size():
				var nxt: Array = tokens[idx + 1]
				var nxt_ch: String = nxt[0]
				if nxt_ch != " ":
					cur_x += char_gap


func _build_portico_motto_3d(b: Builder, y_base: float, z_face: float) -> void:
	# Biển tên chính trường trên mái Portico: huy hiệu trường (trái) + 1 dòng chữ nổi 3D (phải)
	var bx := -2.68
	var by := y_base + 0.12
	var r_badge := 0.25
	var z_badge := z_face + 0.010

	var xf_ring := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(bx, by, z_badge))
	b.prism("lam_trang_sang", xf_ring, 24, r_badge, r_badge, 0.030, Color(0.74, 0.80, 0.89), Color.WHITE, true)
	var xf_disc := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(bx, by, z_badge + 0.030))
	b.prism("bang_cong_xanh", xf_disc, 24, r_badge * 0.86, r_badge * 0.86, 0.020, Color(0.10, 0.30, 0.60), Color(0.24, 0.54, 0.88), true)
	_box_mm(b, "co_do_noc", bx - r_badge * 0.78, by - 0.085, z_badge + 0.050, bx + r_badge * 0.78, by - 0.015, z_badge + 0.070, Color(0.60, 0.09, 0.12), Color(0.88, 0.18, 0.20), true)
	_box_mm(b, "co_do_noc", bx - 0.022, by - 0.185, z_badge + 0.050, bx + 0.022, by - 0.085, z_badge + 0.070, Color(0.60, 0.09, 0.12), Color(0.88, 0.18, 0.20), true)
	var xf_star := Transform3D(Basis(Vector3.BACK, PI * 0.25), Vector3(bx, by + 0.100, z_badge + 0.060))
	b.box("vang_sao", xf_star, Vector3(0.105, 0.105, 0.020), Color(0.86, 0.66, 0.10), Color(1.0, 0.88, 0.22), true)

	var motto: Array = [
		["T", ""], ["R", ""], ["U", "w"], ["O", "w\\"], ["N", ""], ["G", ""], [" ", ""],
		["T", ""], ["H", ""], ["P", ""], ["T", ""], [" ", ""],
		["T", ""], ["H", ""], ["U", "w."], ["C", ""], [" ", ""],
		["H", ""], ["A", "\\"], ["N", ""], ["H", ""], [" ", ""],
		["C", ""], ["A", ""], ["O", ""], [" ", ""],
		["N", ""], ["G", ""], ["U", ""], ["Y", ""], ["E", "^"], ["N", ""],
	]
	_build_vn_token_line_3d(b, motto, 0.32, y_base, 0.24, 0.115, 0.025, 0.030, 0.108, z_face, z_face + 0.058)


func _build_portico_lintel_banner_3d(b: Builder, y_lo: float, y_hi: float, z_face: float) -> void:
	# Băng rôn ngang trên dầm trán đầu cột sảnh T1
	var x0 := -3.06
	var x1 := 3.06
	var z0 := z_face
	var z1 := z_face + 0.040
	var z_bg1 := z_face + 0.018
	var z_tx0 := z_face + 0.020
	var z_tx1 := z_face + 0.040
	var fr := 0.042

	_box_mm(b, "bang_khau_hieu_xanh", x0 + fr, y_lo + fr, z0, x1 - fr, y_hi - fr, z_bg1, Color(0.82, 0.90, 1.0), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", x0, y_hi - fr, z0, x1, y_hi, z1, Color(0.74, 0.80, 0.89), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", x0, y_lo, z0, x1, y_lo + fr, z1, Color(0.74, 0.80, 0.89), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", x0, y_lo + fr, z0, x0 + fr, y_hi - fr, z1, Color(0.74, 0.80, 0.89), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", x1 - fr, y_lo + fr, z0, x1, y_hi - fr, z1, Color(0.74, 0.80, 0.89), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -1.78 - 0.020, y_lo + fr, z0, -1.78 + 0.020, y_hi - fr, z1, Color(0.74, 0.80, 0.89), Color.WHITE, true)

	var nam_hoc: Array = [
		["2", ""], ["0", ""], ["2", ""], ["6", ""], [" ", ""],
		["-", ""], [" ", ""],
		["2", ""], ["0", ""], ["2", ""], ["7", ""],
	]
	var y_nam := y_lo + 0.5 * (y_hi - y_lo) - 0.5 * 0.14
	_build_vn_token_line_3d(b, nam_hoc, -2.41, y_nam, 0.14, 0.078, 0.017, 0.020, 0.060, z_tx0, z_tx1)

	var dong1: Array = [
		["D", "d"], ["O", "^?"], ["I", ""], [" ", ""],
		["M", ""], ["O", "w'"], ["I", ""], [" ", ""],
		["T", ""], ["U", "w"], [" ", ""],
		["D", ""], ["U", ""], ["Y", ""],
	]
	_build_vn_token_line_3d(b, dong1, 0.63, y_lo + 0.39, 0.135, 0.078, 0.017, 0.022, 0.080, z_tx0, z_tx1)

	var dong2: Array = [
		["C", ""], ["H", ""], ["U", ""], ["Y", ""], ["E", "^?"], ["N", ""], [" ", ""],
		["B", ""], ["I", ""], ["E", "^'"], ["N", ""], [" ", ""],
		["M", ""], ["A", "."], ["N", ""], ["H", ""], [" ", ""],
		["M", ""], ["E", "~"], [" ", ""],
		["-", ""], [" ", ""],
		["K", ""], ["E", "^'"], ["T", ""], [" ", ""],
		["Q", ""], ["U", ""], ["A", "?"], [" ", ""],
		["T", ""], ["H", ""], ["U", "w."], ["C", ""], [" ", ""],
		["C", ""], ["H", ""], ["A", "^'"], ["T", ""],
	]
	_build_vn_token_line_3d(b, dong2, 0.63, y_lo + 0.13, 0.112, 0.060, 0.0135, 0.016, 0.060, z_tx0, z_tx1)


func _build_south_banner_3d_text(b: Builder, x_mid: float, y_mid: float, z0: float, z1: float) -> void:
	# DẠY TỐT - HỌC TỐT (Góc 12: bỏ 2 dấu * thừa, tăng độ nhô & khoảng thoáng chữ 3D)
	var tokens: Array = [
		["D", ""], ["A", "."], ["Y", ""], [" ", ""],
		["T", ""], ["O", "^'"], ["T", ""], [" ", ""],
		["-", ""], [" ", ""],
		["H", ""], ["O", "."], ["C", ""], [" ", ""],
		["T", ""], ["O", "^'"], ["T", ""],
	]
	_build_vn_token_line_3d(b, tokens, x_mid, y_mid - 0.145, 0.27, 0.205, 0.040, 0.084, 0.21, z0, z1)


func _build_south_gable_facades(b: Builder, f_cnt: int, h_plinth: float, h_floor: float, slab_h: float, y_top_all: float) -> void:
	var y_f1_awn_lo := h_plinth + h_floor - 0.18
	var y_f1_awn_hi := h_plinth + h_floor + 0.50
	var y_f3_bot := y_top_all - slab_h
	var lo_tr := Color(0.90, 0.91, 0.94)

	# 1. Ốp đá chẻ chân móng & gờ mũ chân móng 2 đầu hồi Nam khớp t_pl=0.052 với hông Đông/Tây (Góc 12)
	_box_mm(b, "da_che_chan_tuong", X_MIN - 0.052, 0.028, Z_MAX + 0.002, X_W_ROOM_END, h_plinth - 0.022, Z_MAX + 0.052, Color(0.86, 0.87, 0.90), Color.WHITE, false)
	_box_mm(b, "bo_via_da", X_MIN - 0.058, h_plinth - 0.022, Z_MAX, X_W_ROOM_END, h_plinth + 0.015, Z_MAX + 0.058, Color(0.88, 0.87, 0.88), Color.WHITE, true)
	_box_mm(b, "da_che_chan_tuong", X_E_ROOM_START, 0.028, Z_MAX + 0.002, X_MAX + 0.052, h_plinth - 0.022, Z_MAX + 0.052, Color(0.86, 0.87, 0.90), Color.WHITE, false)
	_box_mm(b, "bo_via_da", X_E_ROOM_START, h_plinth - 0.022, Z_MAX, X_MAX + 0.058, h_plinth + 0.015, Z_MAX + 0.058, Color(0.88, 0.87, 0.88), Color.WHITE, true)

	var wings_south: Array = [
		[-23.62, -19.25, -25.34, -19.22, X_W_ROOM_END, X_W_CORR_END, -25.95, -25.72, -19.16, -18.95],
		[19.25, 23.62, 19.22, 25.34, X_E_CORR_START, X_E_ROOM_START, 25.72, 25.95, 18.95, 19.16],
	]
	var y_sign := h_plinth + 2.0 * h_floor - 0.34
	for w: Array in wings_south:
		var bx0: float = w[0]
		var bx1: float = w[1]
		var sx0: float = w[2]
		var sx1: float = w[3]
		var loggia_x0: float = w[4]
		var loggia_x1: float = w[5]
		var po0: float = w[6]
		var po1: float = w[7]
		var pi0: float = w[8]
		var pi1: float = w[9]

		# Bổ trụ trắng mép ngoài & mép trong đầu hồi
		_box_mm(b, "cot_trang", po0, h_plinth + 0.015, Z_MAX, po1, y_f3_bot, Z_MAX + 0.052, lo_tr, Color.WHITE, false)
		_box_mm(b, "cot_trang", pi0, h_plinth + 0.015, Z_MAX, pi1, y_f3_bot, Z_MAX + 0.052, lo_tr, Color.WHITE, false)

		# Mảng gạch thẻ cam tách 3 ô theo tầng + phào chỉ trắng nổi đóng khung 4 cạnh (bottom = true)
		var brick_panels: Array = [[h_plinth + 0.085, y_f1_awn_lo - 0.08]]
		if f_cnt >= 2:
			brick_panels.append([y_f1_awn_hi + 0.08, y_sign - 0.08])
		if f_cnt >= 3:
			brick_panels.append([y_sign + 0.58, y_f3_bot - 0.085])

		for bp: Array in brick_panels:
			var py0: float = bp[0]
			var py1: float = bp[1]
			if py1 <= py0 + 0.12:
				continue
			_box_mm(b, "gach_op_cam", bx0, py0, Z_MAX + 0.004, bx1, py1, Z_MAX + 0.044, Color(0.92, 0.88, 0.86), Color.WHITE, false)
			var mf := 0.085
			_box_mm(b, "cot_trang", bx0 - mf, py0 - mf, Z_MAX, bx1 + mf, py0, Z_MAX + 0.072, lo_tr, Color.WHITE, true)
			_box_mm(b, "cot_trang", bx0 - mf, py1, Z_MAX, bx1 + mf, py1 + mf, Z_MAX + 0.072, lo_tr, Color.WHITE, true)
			_box_mm(b, "cot_trang", bx0 - mf, py0, Z_MAX, bx0, py1, Z_MAX + 0.072, lo_tr, Color.WHITE, false)
			_box_mm(b, "cot_trang", bx1, py0, Z_MAX, bx1 + mf, py1, Z_MAX + 0.072, lo_tr, Color.WHITE, false)

		# Băng khẩu hiệu xanh dương khung hộp nổi + chữ trắng 3D "DẠY TỐT - HỌC TỐT"
		if f_cnt >= 2:
			_box_mm(b, "cot_trang", sx0 - 0.06, y_sign - 0.06, Z_MAX, sx1 + 0.06, y_sign + 0.56, Z_MAX + 0.11, Color.WHITE, Color.WHITE, true)
			_box_mm(b, "bang_cong_xanh", sx0, y_sign, Z_MAX + 0.11, sx1, y_sign + 0.50, Z_MAX + 0.146, Color(0.76, 0.82, 0.94), Color(0.92, 0.96, 1.0), true)
			_box_mm(b, "lam_trang_sang", sx0 - 0.06, y_sign - 0.06, Z_MAX + 0.11, sx1 + 0.06, y_sign, Z_MAX + 0.165, Color.WHITE, Color.WHITE, true)
			_box_mm(b, "lam_trang_sang", sx0 - 0.06, y_sign + 0.50, Z_MAX + 0.11, sx1 + 0.06, y_sign + 0.56, Z_MAX + 0.165, Color.WHITE, Color.WHITE, true)
			_box_mm(b, "lam_trang_sang", sx0 - 0.06, y_sign, Z_MAX + 0.11, sx0, y_sign + 0.50, Z_MAX + 0.165, Color.WHITE, Color.WHITE, false)
			_box_mm(b, "lam_trang_sang", sx1, y_sign, Z_MAX + 0.11, sx1 + 0.06, y_sign + 0.50, Z_MAX + 0.165, Color.WHITE, Color.WHITE, false)
			_build_south_banner_3d_text(b, 0.5 * (sx0 + sx1), y_sign + 0.25, Z_MAX + 0.146, Z_MAX + 0.188)

		# Khép kín đầu Nam hành lang Tầng 2 & Tầng 3 bằng tường + cửa sổ kính khung xám (0% hở ban công ngoài trời, #10 & #11)
		for f in range(1, f_cnt):
			var yf := h_plinth + float(f) * h_floor
			var lx0 := loggia_x0 if loggia_x0 < 0.0 else (loggia_x0 + 0.38)
			var lx1 := (loggia_x1 - 0.38) if loggia_x0 < 0.0 else loggia_x1
			# IMG_5530 + IMG_71711: the two rooms facing the courtyard corner
			# have an open-sided end gallery immediately beside the breeze blocks.
			# It is not a third window wall or another screen; leave the corridor
			# behind its end guard open, preserving the pier, floor and gable masonry.
			if loggia_x0 > 0.0 and show_stair_screens:
				var edge_z := Z_MAX-0.10
				_build_railing_span(b,Vector3(lx0,yf,edge_z),Vector3(lx1,yf,edge_z),0.95,1.06,true,true)
				continue
			var y_ceil_f := yf + h_floor - slab_h
			var y_win_lo := yf + 0.62
			var y_win_hi := minf(yf + 2.60, y_ceil_f - 0.04)
			var lo_wk := Color(0.92, 0.91, 0.92)
			var wx0 := (lx0 + 0.34) if loggia_x0 < 0.0 else (lx0 + 0.18)
			var wx1 := (lx1 - 0.18) if loggia_x0 < 0.0 else (lx1 - 0.34)
			var z_w0 := Z_MAX - 0.24
			var z_w1 := Z_MAX

			_box_mm(b, "tuong_kem", lx0, y_win_hi, z_w0, lx1, y_ceil_f, z_w1, lo_wk, Color.WHITE, true)
			_box_mm(b, "tuong_kem", lx0, y_win_lo, z_w0, wx0, y_win_hi, z_w1, lo_wk, Color.WHITE, false)
			_box_mm(b, "tuong_kem", wx1, y_win_lo, z_w0, lx1, y_win_hi, z_w1, lo_wk, Color.WHITE, false)
			_box_mm(b, "tuong_kem", lx0, yf, z_w0, lx1, y_win_lo, z_w1, lo_wk, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong_be", lx0, yf, z_w0 - 0.014, lx1, yf + 0.11, z_w0, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			_box_mm(b, "cot_trang", wx0 - 0.02, y_win_lo - 0.025, z_w0 - 0.010, wx1 + 0.02, y_win_lo, z_w1 + 0.008, lo_tr, Color.WHITE, true)

			var lo_dk_s := Color(0.36, 0.40, 0.46)
			var hi_dk_s := Color(0.62, 0.66, 0.72)
			var zf0 := Z_MAX - 0.16
			var zf1 := Z_MAX - 0.05
			_box_mm(b, "khung_cua_xam", wx0, y_win_lo, zf0, wx1, y_win_lo + 0.044, zf1, lo_dk_s, hi_dk_s, true)
			_box_mm(b, "khung_cua_xam", wx0, y_win_hi - 0.044, zf0, wx1, y_win_hi, zf1, lo_dk_s, hi_dk_s, true)
			_box_mm(b, "khung_cua_xam", wx0, y_win_lo + 0.044, zf0, wx0 + 0.042, y_win_hi - 0.044, zf1, lo_dk_s, hi_dk_s, false)
			_box_mm(b, "khung_cua_xam", wx1 - 0.042, y_win_lo + 0.044, zf0, wx1, y_win_hi - 0.044, zf1, lo_dk_s, hi_dk_s, false)
			for mc_i in range(1, 3):
				var mx_s := lerpf(wx0 + 0.042, wx1 - 0.042, float(mc_i) / 3.0)
				_box_mm(b, "khung_cua_xam", mx_s - 0.016, y_win_lo + 0.044, zf0 + 0.006, mx_s + 0.016, y_win_hi - 0.044, zf1 - 0.006, lo_dk_s, hi_dk_s, false)
			for mr_i in range(1, 3):
				var my_s := lerpf(y_win_lo + 0.044, y_win_hi - 0.044, float(mr_i) / 3.0)
				_box_mm(b, "khung_cua_xam", wx0 + 0.042, my_s - 0.016, zf0 + 0.008, wx1 - 0.042, my_s + 0.016, zf1 - 0.008, lo_dk_s, hi_dk_s, true)
			_box_mm(b, "kinh_cua", wx0 + 0.042, y_win_lo + 0.044, zf0 + 0.036, wx1 - 0.042, y_win_hi - 0.044, zf1 - 0.036, Color(0.76, 0.84, 0.92), Color.WHITE, false)

	# 2. Ống thoát nước mưa PVC trắng tại ±25.56 chạy thẳng qua khe tường kem cạnh bảng chữ xanh (0% đè lên chữ "TỐT", Góc 12)
	var pipe_z := Z_MAX + 0.058
	var lo_pv := Color(0.88, 0.90, 0.94)
	for pipe_x: float in [-25.56, 25.56]:
		var y_eave_p := y_top_all - 0.16
		_box_mm(b, "ong_pvc_trang", pipe_x - 0.072, y_eave_p - 0.03, Z_MAX + 0.18, pipe_x + 0.072, y_eave_p + 0.01, Z_MAX + 0.32, lo_pv, Color.WHITE, true)
		_beam_between(b, "ong_pvc_trang", Vector3(pipe_x, y_eave_p - 0.01, Z_MAX + 0.25), Vector3(pipe_x, y_eave_p - 0.22, pipe_z), 0.084, 0.084, lo_pv, Color.WHITE, true)
		_build_pvc_pipe_segment(b, pipe_x, pipe_z, 0.24, y_eave_p - 0.20, 0.084)
		_box_mm(b, "cot_trang", pipe_x - 0.072, y_f1_awn_lo - 0.02, pipe_z - 0.072, pipe_x + 0.072, y_f1_awn_lo + 0.02, pipe_z + 0.072, lo_tr, Color.WHITE, true)
		for yc_p: float in [0.62, 1.85, 3.10, 4.95, 6.45, 8.15, 9.55]:
			if yc_p < y_eave_p - 0.30:
				_build_pvc_clamp_z(b, pipe_x, yc_p, Z_MAX, 1.0)
				_build_pvc_pipe_segment(b, pipe_x, pipe_z, yc_p + 0.02, yc_p + 0.07, 0.098)
		_beam_between(b, "ong_pvc_trang", Vector3(pipe_x, 0.24, pipe_z), Vector3(pipe_x, 0.105, Z_MAX + 0.30), 0.084, 0.084, lo_pv, Color.WHITE, true)
		_box_mm(b, "hoc_toi_thang", pipe_x - 0.028, 0.085, Z_MAX + 0.294, pipe_x + 0.028, 0.125, Z_MAX + 0.308, Color.WHITE, Color.WHITE, false)


func _build_corner_stairwells(b: Builder, f_cnt: int, h_plinth: float, h_floor: float, y_top_all: float) -> void:
	# Đối xứng gương hoàn hảo 2 buồng thang góc ngoài Đông-Nam (X_MAX, +1.0) & Tây-Nam (X_MIN, -1.0)
	_build_single_stairwell_bay(b, X_MAX, 1.0, 10.55, 14.35, f_cnt, h_plinth, h_floor, y_top_all, true, awning_projection)
	_build_single_stairwell_bay(b, X_MIN, -1.0, 10.55, 14.35, f_cnt, h_plinth, h_floor, y_top_all, true, awning_projection)


func _build_single_stairwell_bay(
	b: Builder,
	x_w: float,
	side: float,
	z0: float,
	z1: float,
	f_cnt: int,
	h_plinth: float,
	h_floor: float,
	y_top_all: float,
	has_ground_gate: bool,
	bal_proj: float
) -> void:
	if has_ground_gate:
		var gz0 := 11.05
		var gz1 := 13.85
		var gy0 := h_plinth
		var gy1 := h_plinth + 2.58
		var lo_tr := Color(0.90, 0.91, 0.94)

		# 1. Hai trụ trắng đóng khung hốc cửa xếp Tầng 1 (s013 & IMG_5291)
		var xp_a := minf(x_w - side * 0.06, x_w + side * 0.042)
		var xp_b := maxf(x_w - side * 0.06, x_w + side * 0.042)
		_box_mm(b, "cot_trang", xp_a, gy0, 10.82, xp_b, gy1, gz0, lo_tr, Color.WHITE, false)
		_box_mm(b, "cot_trang", xp_a, gy0, gz1, xp_b, gy1, 14.08, lo_tr, Color.WHITE, false)

		# 2. Bậc thềm 2 cấp gạch gốm vàng cam tách rời thể tích 0% giao lồng + thềm đế gạch đỏ (Z in [10.86 .. 14.04], Góc 12)
		_box_mm(b, "bac_tam_cap", minf(x_w, x_w + side * 0.61), 0.0, 10.86, maxf(x_w, x_w + side * 0.61), 0.125, 14.04, Color(0.78, 0.77, 0.80), Color.WHITE, false)
		_box_mm(b, "gach_do_san", minf(x_w, x_w + side * 0.56), 0.125, 10.90, maxf(x_w, x_w + side * 0.56), 0.135, 14.00, Color(0.90, 0.86, 0.84), Color.WHITE, false)
		_box_mm(b, "gach_them_vang_cam", minf(x_w, x_w + side * 0.40), 0.135, 10.92, maxf(x_w, x_w + side * 0.40), 0.262, 13.98, Color(0.88, 0.84, 0.80), Color.WHITE, false)
		_box_mm(b, "gach_them_vang_cam", minf(x_w, x_w + side * 0.422), 0.262, 10.90, maxf(x_w, x_w + side * 0.422), 0.292, 14.00, Color(0.92, 0.88, 0.84), Color.WHITE, true)
		_box_mm(b, "gach_them_vang_cam", minf(x_w - side * 0.12, x_w + side * 0.22), 0.292, 10.96, maxf(x_w - side * 0.12, x_w + side * 0.22), 0.422, 13.94, Color(0.88, 0.84, 0.80), Color.WHITE, false)
		_box_mm(b, "gach_them_vang_cam", minf(x_w - side * 0.12, x_w + side * 0.242), 0.422, 10.94, maxf(x_w - side * 0.12, x_w + side * 0.242), h_plinth + 0.002, 13.96, Color(0.92, 0.88, 0.84), Color.WHITE, true)

		# 3. Cửa xếp ngoài thép mạ kẽm 22 lá gấp nếp ziczac kim loại + 2 thanh cái khóa đôi + ổ khóa đồng + 5 tầng nhíp chéo tách lớp
		var gx_a := x_w - side * 0.19
		var gx_b := x_w - side * 0.11
		var gx0 := minf(gx_a, gx_b)
		var gx1 := maxf(gx_a, gx_b)
		var g_mid := 0.5 * (gx0 + gx1)
		var lo_bar := Color(0.74, 0.78, 0.84)
		var hi_bar := Color(0.94, 0.96, 1.0)
		var lo_sc := Color(0.86, 0.90, 0.96)
		_box_mm(b, "thep_ma_kem", gx0, gy0, gz0, gx1, gy0 + 0.038, gz1, lo_bar, hi_bar, true)
		_box_mm(b, "thep_ma_kem", gx0, gy1 - 0.042, gz0, gx1, gy1, gz1, lo_bar, hi_bar, true)
		var n_leaf := 22
		for i in range(n_leaf + 1):
			if i == n_leaf / 2:
				continue
			var pz := lerpf(gz0 + 0.025, gz1 - 0.025, float(i) / float(n_leaf))
			var x_bar := g_mid + (0.014 if (i % 2 == 0) else -0.014)
			_box_mm(b, "thep_ma_kem", x_bar - 0.012, gy0 + 0.038, pz - 0.010, x_bar + 0.012, gy1 - 0.042, pz + 0.010, lo_bar, hi_bar, false)
		_box_mm(b, "thep_ma_kem", g_mid - 0.020, gy0 + 0.038, 12.408, g_mid + 0.020, gy1 - 0.042, 12.436, lo_bar, hi_bar, false)
		_box_mm(b, "thep_ma_kem", g_mid - 0.020, gy0 + 0.038, 12.464, g_mid + 0.020, gy1 - 0.042, 12.492, lo_bar, hi_bar, false)
		_box_mm(b, "thep_ma_kem", g_mid - 0.028, gy0 + 0.99, 12.40, g_mid + 0.028, gy0 + 1.08, 12.50, Color(0.76, 0.80, 0.86), Color.WHITE, true)
		_box_mm(b, "da_mai_vang", minf(g_mid + side * 0.022, g_mid + side * 0.054), gy0 + 0.955, 12.432, maxf(g_mid + side * 0.022, g_mid + side * 0.054), gy0 + 1.010, 12.468, Color(0.84, 0.76, 0.56), Color(0.98, 0.90, 0.70), true)

		var leaf_w := (gz1 - gz0 - 0.05) / float(n_leaf)
		var band_h := 0.26
		var ang_g := atan2(band_h, leaf_w)
		var diag_g := sqrt(leaf_w * leaf_w + band_h * band_h)
		var band_ys: Array[float] = [gy0 + 0.28, gy0 + 0.74, gy0 + 1.24, gy0 + 1.74, gy0 + 2.22]
		for by_c: float in band_ys:
			for i in n_leaf:
				var z_c := gz0 + 0.025 + leaf_w * (float(i) + 0.5)
				b.box("thep_ma_kem", Transform3D(Basis(Vector3.RIGHT, ang_g), Vector3(g_mid + 0.005, by_c, z_c)), Vector3(0.009, 0.014, diag_g), lo_sc, Color.WHITE, true)
				b.box("thep_ma_kem", Transform3D(Basis(Vector3.RIGHT, -ang_g), Vector3(g_mid - 0.005, by_c, z_c)), Vector3(0.009, 0.014, diag_g), lo_sc, Color.WHITE, true)

		# Ống PVC thoát nước ban công lùi sang Z = 14.19 tách 2.2cm khỏi đáy hộp ban công Cấp 1 (Z = 14.10, 0% giao cắt, Góc 12 Action 1)
		var z_pipe_st := 14.19
		var x_pipe_st := x_w + side * 0.056
		var y_bal_bot := h_plinth + h_floor - 0.22
		_box_mm(b, "ong_pvc_trang", minf(x_w, x_w + side * 0.13), y_bal_bot - 0.02, z_pipe_st - 0.068, maxf(x_w, x_w + side * 0.13), y_bal_bot + 0.01, z_pipe_st + 0.068, Color(0.88, 0.90, 0.94), Color.WHITE, true)
		_build_pvc_pipe_segment(b, x_pipe_st, z_pipe_st, 0.24, y_bal_bot - 0.02, 0.080)
		for yc_st: float in [0.58, 1.60, 2.65]:
			_build_pvc_clamp_x(b, z_pipe_st, yc_st, x_w, side)
			_build_pvc_pipe_segment(b, x_pipe_st, z_pipe_st, yc_st + 0.02, yc_st + 0.07, 0.098)
		_beam_between(b, "ong_pvc_trang", Vector3(x_pipe_st, 0.24, z_pipe_st), Vector3(x_w + side * 0.29, 0.105, z_pipe_st), 0.080, 0.080, Color(0.88, 0.90, 0.94), Color.WHITE, true)
		_box_mm(b, "hoc_toi_thang", minf(x_w + side * 0.284, x_w + side * 0.298), 0.085, z_pipe_st - 0.026, maxf(x_w + side * 0.284, x_w + side * 0.298), 0.125, z_pipe_st + 0.026, Color.WHITE, Color.WHITE, false)

		if f_cnt >= 2:
			# 4. Ban công hộp kem giật 2 cấp đồng màu tuong_kem + hốc trần âm AO + đèn tròn nhỏ ốp trán Cấp 1 (s013, s014)
			var lo_k := Color(0.86, 0.85, 0.86)
			var y_low_lo := h_plinth + 2.58
			var y_low_hi := h_plinth + h_floor - 0.18 # 3.67
			var x_b1 := x_w + side * 0.52
			var x_dr_start := x_w + side * 0.046
			_box_mm(b, "tuong_kem", minf(x_w, x_b1), y_low_lo + 0.036, 10.80, maxf(x_w, x_b1), y_low_hi - 0.040, 14.10, lo_k, Color.WHITE, false)
			# Hốc trần âm AO + vành gờ chỉ móc nước 3 cạnh đáy Cấp 1 đồng màu tuong_kem (không lẹm vào 2 trụ trắng xp_a..xp_b)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b1 - side * 0.052), y_low_lo + 0.002, 10.852, maxf(x_dr_start, x_b1 - side * 0.052), y_low_lo + 0.036, 14.048, Color(0.75, 0.73, 0.74), Color(0.87, 0.85, 0.85), true)
			_box_mm(b, "tuong_kem", minf(x_b1 - side * 0.052, x_b1), y_low_lo - 0.036, 10.80, maxf(x_b1 - side * 0.052, x_b1), y_low_lo + 0.036, 14.10, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b1 - side * 0.052), y_low_lo - 0.036, 10.80, maxf(x_dr_start, x_b1 - side * 0.052), y_low_lo + 0.036, 10.852, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b1 - side * 0.052), y_low_lo - 0.036, 14.048, maxf(x_dr_start, x_b1 - side * 0.052), y_low_lo + 0.036, 14.10, lo_k, Color.WHITE, true)

			# Cụm ống gen điện đứng từ gầm ban công Cấp 2 (y_low_hi) xuống đèn tròn ốp trán Cấp 1 (z = 12.45, s013)
			_box_mm(b, "ong_pvc_trang", minf(x_b1, x_b1 + side * 0.018), y_low_lo + 0.38, 12.441, maxf(x_b1, x_b1 + side * 0.018), y_low_hi, 12.459, Color(0.88, 0.90, 0.94), Color.WHITE, true)
			var rot_lamp := (-PI * 0.5) if side > 0.0 else (PI * 0.5)
			b.prism("cot_trang", Transform3D(Basis(Vector3.BACK, rot_lamp), Vector3(x_b1, y_low_lo + 0.38, 12.45)), 12, 0.074, 0.070, 0.022, lo_tr, Color.WHITE, true)
			b.prism("bantran_bong_den", Transform3D(Basis(Vector3.BACK, rot_lamp), Vector3(x_b1 + side * 0.022, y_low_lo + 0.38, 12.45)), 12, 0.062, 0.054, 0.044, Color.WHITE, Color.WHITE, true)

			# Cấp 2: sàn ban công + hốc trần âm AO + vành gờ chỉ nước 3 cạnh + tường lan can rỗng 3 mặt + mũ đỉnh đồng màu tuong_kem
			var y_fl2 := h_plinth + h_floor
			var y_par_hi := y_fl2 + 0.98 # 4.83
			var y_up_hi := y_fl2 + 1.02 # 4.87
			var x_b2 := x_w + side * 1.12
			var xb2_lo := minf(x_w, x_b2)
			var xb2_hi := maxf(x_w, x_b2)
			_box_mm(b, "tuong_kem", xb2_lo, y_low_hi, 10.50, xb2_hi, y_fl2, 14.48, Color(0.90, 0.89, 0.90), Color.WHITE, false)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b2 - side * 0.058), y_low_hi - 0.012, 10.558, maxf(x_dr_start, x_b2 - side * 0.058), y_low_hi, 14.422, Color(0.75, 0.74, 0.76), Color(0.86, 0.85, 0.86), true)
			_box_mm(b, "tuong_kem", minf(x_b2 - side * 0.058, x_b2), y_low_hi - 0.040, 10.50, maxf(x_b2 - side * 0.058, x_b2), y_low_hi, 14.48, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b2 - side * 0.058), y_low_hi - 0.040, 10.50, maxf(x_dr_start, x_b2 - side * 0.058), y_low_hi, 10.558, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_dr_start, x_b2 - side * 0.058), y_low_hi - 0.040, 14.422, maxf(x_dr_start, x_b2 - side * 0.058), y_low_hi, 14.48, lo_k, Color.WHITE, true)

			_box_mm(b, "tuong_kem", minf(x_b2 - side * 0.16, x_b2), y_fl2, 10.50, maxf(x_b2 - side * 0.16, x_b2), y_par_hi, 14.48, Color(0.92, 0.91, 0.92), Color.WHITE, false)
			_box_mm(b, "tuong_kem", minf(x_w, x_b2 - side * 0.16), y_fl2, 10.50, maxf(x_w, x_b2 - side * 0.16), y_par_hi, 10.66, Color(0.92, 0.91, 0.92), Color.WHITE, false)
			_box_mm(b, "tuong_kem", minf(x_w, x_b2 - side * 0.16), y_fl2, 14.32, maxf(x_w, x_b2 - side * 0.16), y_par_hi, 14.48, Color(0.92, 0.91, 0.92), Color.WHITE, false)

			_box_mm(b, "tuong_kem", minf(x_b2 - side * 0.182, x_b2 + side * 0.022), y_par_hi, 10.478, maxf(x_b2 - side * 0.182, x_b2 + side * 0.022), y_up_hi, 14.502, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_w, x_b2 - side * 0.182), y_par_hi, 10.478, maxf(x_w, x_b2 - side * 0.182), y_up_hi, 10.682, lo_k, Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_w, x_b2 - side * 0.182), y_par_hi, 14.298, maxf(x_w, x_b2 - side * 0.182), y_up_hi, 14.502, lo_k, Color.WHITE, true)

			# 5. Tổ hợp Dàn bông gió chữ X 3x6 có chiều sâu AO hốc tam giác + 2 dải lam gió 3 lá/hàng nghiêng 28° (3a76705be9_s014)
			var sz0 := 10.68
			var sz1 := 14.28
			var sy0 := y_up_hi
			var sy1 := y_top_all - 0.22
			if sy1 > sy0 + 0.4:
				var x_f0 := minf(x_w - side * 0.20, x_w + side * 0.048)
				var x_f1 := maxf(x_w - side * 0.20, x_w + side * 0.048)
				var x_l0 := minf(x_w - side * 0.18, x_w + side * 0.034)
				var x_l1 := maxf(x_w - side * 0.18, x_w + side * 0.034)
				var x_lip0 := minf(x_w + side * 0.034, x_w + side * 0.052)
				var x_lip1 := maxf(x_w + side * 0.034, x_w + side * 0.052)
				var x_mid := 0.5 * (x_l0 + x_l1)
				var lo_scr := Color(0.74, 0.79, 0.88)
				var lo_lip := Color(0.95, 0.97, 1.0)

				# Khung bao ngoài + 2 đố đứng chính phân 3 khoang
				_box_mm(b, "lam_trang_sang", x_f0, sy0, sz0, x_f1, sy1, 10.76, lo_scr, Color.WHITE, false)
				_box_mm(b, "lam_trang_sang", x_f0, sy0, 14.20, x_f1, sy1, sz1, lo_scr, Color.WHITE, false)
				_box_mm(b, "lam_trang_sang", x_f0, sy0, 10.76, x_f1, sy0 + 0.08, 14.20, lo_scr, Color.WHITE, true)
				_box_mm(b, "lam_trang_sang", x_f0, sy1 - 0.08, 10.76, x_f1, sy1, 14.20, lo_scr, Color.WHITE, true)
				_box_mm(b, "lam_trang_sang", x_f0, sy0 + 0.08, 11.30, x_f1, sy1 - 0.08, 11.39, lo_scr, Color.WHITE, false)
				_box_mm(b, "lam_trang_sang", x_f0, sy0 + 0.08, 13.57, x_f1, sy1 - 0.08, 13.66, lo_scr, Color.WHITE, false)

				var gy_lo := sy0 + 0.08
				var gy_hi := sy1 - 0.08
				var cols_n := 3
				var rows_n := 6
				var cz_a := 11.39
				var cz_b := 13.57

				# Đố đứng & đố ngang chia lưới 3x6 kèm nẹp mặt tiền trắng sáng mỏng 0.018u tạo tương phản AO hốc sâu
				for c_i in range(1, cols_n):
					var cz := lerpf(cz_a, cz_b, float(c_i) / float(cols_n))
					_box_mm(b, "lam_trang_sang", x_l0, gy_lo, cz - 0.036, x_l1, gy_hi, cz + 0.036, lo_scr, Color.WHITE, false)
					_box_mm(b, "lam_trang_sang", x_lip0, gy_lo, cz - 0.036, x_lip1, gy_hi, cz + 0.036, lo_lip, Color.WHITE, false)
				for r_i in range(1, rows_n):
					var ry := lerpf(gy_lo, gy_hi, float(r_i) / float(rows_n))
					_box_mm(b, "lam_trang_sang", x_l0 + 0.002, ry - 0.036, 10.76, x_l1 - 0.002, ry + 0.036, 14.20, lo_scr, Color.WHITE, true)
					_box_mm(b, "lam_trang_sang", x_lip0, ry - 0.036, 10.76, x_lip1, ry + 0.036, 14.20, lo_lip, Color.WHITE, true)

				var step_z := (cz_b - cz_a) / float(cols_n)
				var step_y := (gy_hi - gy_lo) / float(rows_n)
				var cell_wz := step_z - 0.072
				var cell_hy := step_y - 0.072
				var diag_len := sqrt(cell_wz * cell_wz + cell_hy * cell_hy)
				var ang := atan2(cell_hy, cell_wz)
				for c_i in cols_n:
					var czm := cz_a + step_z * (float(c_i) + 0.5)
					for r_i in rows_n:
						var rym := gy_lo + step_y * (float(r_i) + 0.5)
						b.box("lam_trang_sang", Transform3D(Basis(Vector3.RIGHT, ang), Vector3(x_mid + 0.003, rym, czm)), Vector3(0.20, 0.056, diag_len), lo_scr, Color.WHITE, true)
						b.box("lam_trang_sang", Transform3D(Basis(Vector3.RIGHT, -ang), Vector3(x_mid - 0.003, rym, czm)), Vector3(0.20, 0.056, diag_len), lo_scr, Color.WHITE, true)

				# 2 khoang biên lắp 3 lá sách lam ngang nghiêng 28° mỗi hàng (4 khe mảnh chuẩn s014)
				var louv_spans: Array = [[10.76, 11.30], [13.66, 14.20]]
				var tilt_ang := -side * deg_to_rad(28.0)
				for lsp: Array in louv_spans:
					var lza: float = lsp[0]
					var lzb: float = lsp[1]
					var lzm := 0.5 * (lza + lzb)
					var lzw := lzb - lza
					for r_i in rows_n:
						var rya := gy_lo + step_y * float(r_i)
						for sl_t: float in [0.25, 0.50, 0.75]:
							var sly := rya + step_y * sl_t
							b.box("lam_trang_sang", Transform3D(Basis(Vector3.BACK, tilt_ang), Vector3(x_mid, sly, lzm)), Vector3(0.18, 0.032, lzw), lo_scr, Color.WHITE, true)
	else:
		var y_bal_lo := h_plinth + h_floor - 0.18
		var y_bal_hi := h_plinth + h_floor + 0.96
		var y_scr_hi := y_top_all - 0.24
		var x_bal_out := x_w + side * bal_proj

		if f_cnt >= 2:
			_box_mm(b, "cot_trang", minf(x_w, x_bal_out), y_bal_lo, z0, maxf(x_w, x_bal_out), y_bal_lo + 0.16, z1, Color(0.88, 0.89, 0.92), Color.WHITE, true)
			_box_mm(b, "tuong_kem", minf(x_w, x_bal_out - side * 0.03), y_bal_lo + 0.16, z0 + 0.02, maxf(x_w, x_bal_out - side * 0.03), y_bal_hi, z1 - 0.02, Color(0.92, 0.91, 0.92), Color.WHITE, true)
			_box_mm(b, "cot_trang", minf(x_w, x_bal_out), y_bal_hi, z0, maxf(x_w, x_bal_out), y_bal_hi + 0.08, z1, Color.WHITE, Color.WHITE, true)

			var sz0 := z0 + 0.18
			var sz1 := z1 - 0.18
			var sy0 := y_bal_hi + 0.08
			var sy1 := y_scr_hi
			if sy1 > sy0 + 0.4:
				var x_l0 := minf(x_w - side * 0.12, x_w + side * 0.14)
				var x_l1 := maxf(x_w - side * 0.12, x_w + side * 0.14)
				var x_mid := 0.5 * (x_l0 + x_l1)
				var cols_n := 3
				for c_i in range(cols_n + 1):
					var cz := lerpf(sz0, sz1, float(c_i) / float(cols_n))
					_box_mm(b, "cot_trang", x_l0, sy0, cz - 0.075, x_l1, sy1, cz + 0.075, Color(0.90, 0.92, 0.95), Color.WHITE, false)

				var rows_n := 6
				for r_i in range(rows_n + 1):
					var ry := lerpf(sy0, sy1, float(r_i) / float(rows_n))
					_box_mm(b, "cot_trang", x_l0, ry - 0.055, sz0, x_l1, ry + 0.055, sz1, Color(0.92, 0.93, 0.96), Color.WHITE, true)

				for c_i in cols_n:
					var cza := lerpf(sz0, sz1, float(c_i) / float(cols_n)) + 0.06
					var czb := lerpf(sz0, sz1, float(c_i + 1) / float(cols_n)) - 0.06
					var czm := 0.5 * (cza + czb)
					var cell_w := czb - cza
					for r_i in rows_n:
						var rya := lerpf(sy0, sy1, float(r_i) / float(rows_n)) + 0.05
						var ryb := lerpf(sy0, sy1, float(r_i + 1) / float(rows_n)) - 0.05
						var rym := 0.5 * (rya + ryb)
						var cell_h := ryb - rya
						var diag_len := sqrt(cell_w * cell_w * 0.25 + cell_h * cell_h)
						var ang := atan2(cell_h, cell_w * 0.5)
						var xf_l := Transform3D(Basis(Vector3.RIGHT, ang), Vector3(x_mid, rym, 0.5 * (cza + czm)))
						var xf_r := Transform3D(Basis(Vector3.RIGHT, -ang), Vector3(x_mid, rym, 0.5 * (czm + czb)))
						b.box("cot_trang", xf_l, Vector3(0.16, 0.048, diag_len), Color(0.92, 0.93, 0.96), Color.WHITE, true)
						b.box("cot_trang", xf_r, Vector3(0.16, 0.048, diag_len), Color(0.92, 0.93, 0.96), Color.WHITE, true)
						_box_mm(b, "cot_trang", x_l0 + 0.01, rya, czm - 0.032, x_l1 - 0.01, ryb, czm + 0.032, Color.WHITE, Color.WHITE, false)


# =============================================================================
# 5. Sảnh chính Portico & Mái nhọn chữ A cao nổi bật (Góc 05 & Góc 13)
# =============================================================================

func _build_round_ceiling_light(b: Builder, cx: float, y_ceil: float, cz: float, r_rim: float = 0.23, r_lens: float = 0.18) -> void:
	var n_seg := 12
	var y_rim := y_ceil - 0.046
	var y_lens := y_ceil - 0.068
	var lo_r := Color(0.86, 0.88, 0.93)
	for i in n_seg:
		var a0 := TAU * float(i) / float(n_seg)
		var a1 := TAU * float(i + 1) / float(n_seg)
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)
		var n_out := Vector3(0.5 * (c0 + c1), 0.0, 0.5 * (s0 + s1)).normalized()

		var pr0_hi := Vector3(cx + c0 * r_rim, y_ceil, cz + s0 * r_rim)
		var pr1_hi := Vector3(cx + c1 * r_rim, y_ceil, cz + s1 * r_rim)
		var pr0_lo := Vector3(cx + c0 * r_rim, y_rim, cz + s0 * r_rim)
		var pr1_lo := Vector3(cx + c1 * r_rim, y_rim, cz + s1 * r_rim)
		_quad_auto(b, "cot_trang", pr0_lo, pr1_lo, pr1_hi, pr0_hi, n_out, lo_r, Color.WHITE)

		var pl0_hi := Vector3(cx + c0 * r_lens, y_rim, cz + s0 * r_lens)
		var pl1_hi := Vector3(cx + c1 * r_lens, y_rim, cz + s1 * r_lens)
		_quad_auto(b, "cot_trang", pr0_lo, pr1_lo, pl1_hi, pl0_hi, Vector3.DOWN, lo_r, Color.WHITE)

		var pl0_lo := Vector3(cx + c0 * r_lens, y_lens, cz + s0 * r_lens)
		var pl1_lo := Vector3(cx + c1 * r_lens, y_lens, cz + s1 * r_lens)
		_quad_auto(b, "bantran_bong_den", pl0_lo, pl1_lo, pl1_hi, pl0_hi, n_out, Color.WHITE, Color.WHITE)
		_tri_auto(b, "bantran_bong_den", Vector3(cx, y_lens, cz), pl1_lo, pl0_lo, Vector3.DOWN, Color.WHITE, Color.WHITE, Color.WHITE)


func _build_central_portico(b: Builder, b_glass: Builder, hp: float, hf: float) -> void:
	var px0 := -3.05
	var px1 := 3.05
	var pz_back := Z_N_CORR_END # -3.75
	var pz_deck := -0.05
	var pz_front := 0.65
	var lo_p := Color(0.78, 0.76, 0.80)
	var lo_c := Color(0.90, 0.91, 0.94)
	var y_col_top := 3.84
	var y_ceil_lo := 3.65
	var y_ceil_hi := 3.825
	var y_lintel_hi := 4.52
	var y_yem_hi := 6.48
	var z_yem_bot := -0.04
	var z_yem_top := -1.68

	# 1. Khối đế bê tông đặc dưới nền sảnh T1 + nền gạch kem 60x60 + dải mép & 3 bậc tam cấp ốp đồng nhất gạch hồng be chia mạch vuông 40cm
	_box_mm(b, "bac_tam_cap", px0, 0.0, pz_back, px1, hp - 0.05, pz_deck, lo_p, Color.WHITE, true)
	_box_mm(b, "gach_sanh_chinh_60", px0, hp - 0.05, pz_back, px1, hp, -0.35, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "gach_them_hong_be", px0, hp - 0.05, -0.35, px1, hp, pz_deck, Color(0.94, 0.90, 0.86), Color.WHITE, false)
	_box_mm(b, "gach_them_hong_be", px0, hp - 0.052, pz_deck - 0.004, px1, hp + 0.002, pz_deck + 0.026, Color(0.90, 0.86, 0.82), Color.WHITE, true)
	for s in 3:
		var ys0 := hp * float(2 - s) / 3.0
		var ys1 := hp * float(3 - s) / 3.0
		var ys_ao := maxf(ys0 + 0.02, ys1 - 0.052)
		var sz0 := lerpf(pz_deck, pz_front, float(s) / 3.0)
		var sz1 := lerpf(pz_deck, pz_front, float(s + 1) / 3.0)
		_box_mm(b, "gach_them_hong_be", px0, ys0, sz0, px1, ys_ao, sz1, Color(0.86, 0.82, 0.78), Color(0.94, 0.90, 0.86), false)
		_box_mm(b, "gach_them_hong_be", px0, ys_ao, sz0, px1, ys1 - 0.036, sz1, Color(0.90, 0.86, 0.82), Color.WHITE, false)
		_box_mm(b, "gach_them_hong_be", px0, ys1 - 0.036, sz0, px1, ys1, sz1 - 0.034, Color(0.96, 0.93, 0.89), Color.WHITE, false)
		_box_mm(b, "gach_them_hong_be", px0, ys1 - 0.038, sz1 - 0.034, px1, ys1 + 0.002, sz1 + 0.026, Color(0.92, 0.88, 0.84), Color.WHITE, true)

	# 2. Cột sảnh, bệ tường trắng đặc Cột 1-2, ghế đá mài vàng nâu Cột 2-3, ống PVC & 2 bình sát khuẩn ốp phẳng mặt Nam cột hành lang
	for sx: float in [-1.0, 1.0]:
		var x_c0 := minf(sx * 2.68, sx * 3.04)
		var x_c1 := maxf(sx * 2.68, sx * 3.04)
		var x_cp0 := minf(sx * 2.65, sx * 3.06)
		var x_cp1 := maxf(sx * 2.65, sx * 3.06)
		_box_mm(b, "cot_trang", x_c0, hp, -0.44, x_c1, y_col_top - 0.08, -0.06, Color(0.90, 0.92, 0.96), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_cp0, y_col_top - 0.08, -0.47, x_cp1, y_col_top, -0.035, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", x_c0, hp, -1.48, x_c1, y_col_top - 0.08, -1.12, Color(0.86, 0.89, 0.94), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_cp0, y_col_top - 0.08, -1.51, x_cp1, y_col_top, -1.09, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", x_c0, hp, -1.12, x_c1, hp + 0.48, -0.44, Color(0.93, 0.94, 0.97), Color.WHITE, true)
		_box_mm(b, "cot_trang", x_cp0, hp + 0.48, -1.14, x_cp1, hp + 0.52, -0.42, lo_c, Color.WHITE, true)
		var x_b0 := minf(sx * 2.44, sx * 3.02)
		var x_b1 := maxf(sx * 2.44, sx * 3.02)
		_box_mm(b, "da_mai_vang", x_b0, hp + 0.37, pz_back, x_b1, hp + 0.45, -1.48, Color(0.92, 0.88, 0.80), Color.WHITE, true)
		for leg_z: float in [-1.64, -2.62, -3.58]:
			_box_mm(b, "cot_trang", minf(sx * 2.50, sx * 2.96), hp, leg_z - 0.06, maxf(sx * 2.50, sx * 2.96), hp + 0.37, leg_z + 0.06, Color(0.84, 0.86, 0.91), Color(0.97, 0.98, 1.0), false)
		b.prism("ong_pvc_trang", Transform3D(Basis.IDENTITY, Vector3(sx * 2.83, hp, -3.71)), 12, 0.045, 0.045, hf, Color(0.92, 0.94, 0.98), Color.WHITE, false)
		_build_wall_sanitizer_z(b, sx * 3.05, 1.60, -3.75, 1.0)

	# 3. Trần sảnh T1 phẳng trắng (0 đèn UFO) + dầm trán thẳng đứng gắn băng rôn
	_box_mm(b, "cot_trang", px0, y_ceil_lo, pz_back, px1, y_ceil_hi, -1.48, Color(0.93, 0.94, 0.97), Color.WHITE, true)
	_box_mm(b, "cot_trang", px0, 3.52, -1.48, px1, y_ceil_hi, -1.12, Color(0.88, 0.90, 0.94), Color.WHITE, true)
	for sx_b: float in [-1.0, 1.0]:
		_box_mm(b, "cot_trang", minf(sx_b * 2.63, sx_b * 3.05), 3.52, pz_back, maxf(sx_b * 2.63, sx_b * 3.05), y_ceil_hi, -1.48, Color(0.88, 0.90, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", px0, 3.72, -1.12, px1, 3.86, -0.04, Color(0.93, 0.94, 0.97), Color.WHITE, true)
	_box_mm(b, "cot_trang", px0 - 0.02, 3.70, -1.14, px1 + 0.02, 3.72, -0.02, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -3.06, y_col_top, -0.44, 3.06, y_lintel_hi, 0.02, Color(0.92, 0.94, 0.98), Color.WHITE, true)
	_build_portico_lintel_banner_3d(b, y_col_top, y_lintel_hi, 0.02)
	for side: float in [-1.0, 1.0]:
		_box_mm(b, "cot_trang", minf(side * 3.032, side * 3.065), hp + hf - 0.17, pz_back, maxf(side * 3.032, side * 3.065), hp + hf + 0.345, pz_back + 0.445, lo_c, Color.WHITE, true)

	# 4. Yếm nghiêng hồng sạch trơn + Phòng sảnh kín T2
	_quad_auto(
		b, "seno_kem_hong",
		Vector3(-2.86, y_lintel_hi, z_yem_bot),
		Vector3(2.86, y_lintel_hi, z_yem_bot),
		Vector3(2.86, y_yem_hi, z_yem_top),
		Vector3(-2.86, y_yem_hi, z_yem_top),
		Vector3(0.0, 0.65, 1.0), Color(0.96, 0.94, 0.94), Color.WHITE
	)
	for side: float in [-1.0, 1.0]:
		_beam_between(
			b, "cot_trang",
			Vector3(side * 2.955, y_lintel_hi, z_yem_bot - 0.02),
			Vector3(side * 2.955, y_yem_hi + 0.02, z_yem_top),
			0.19, 0.13, lo_c, Color.WHITE, true
		)
		_box_mm(b, "tuong_kem", minf(side * 2.86, side * 3.032), 3.85, -1.75, maxf(side * 2.86, side * 3.032), y_lintel_hi, -0.44, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		_tri_auto(
			b, "tuong_kem",
			Vector3(side * 3.032, y_lintel_hi, z_yem_bot),
			Vector3(side * 3.032, y_lintel_hi, -1.75),
			Vector3(side * 3.032, y_yem_hi, z_yem_top),
			Vector3(side, 0.0, 0.0), Color(0.92, 0.91, 0.90), Color.WHITE, Color.WHITE
		)
		_tri_auto(
			b, "tuong_kem",
			Vector3(side * 2.86, y_lintel_hi, z_yem_bot),
			Vector3(side * 2.86, y_lintel_hi, -1.75),
			Vector3(side * 2.86, y_yem_hi, z_yem_top),
			Vector3(-side, 0.0, 0.0), Color(0.92, 0.91, 0.90), Color.WHITE, Color.WHITE
		)
	_quad_auto(
		b, "lung_yem_sang",
		Vector3(2.84, y_lintel_hi, -0.14),
		Vector3(-2.84, y_lintel_hi, -0.14),
		Vector3(-2.84, 6.42, -1.62),
		Vector3(2.84, 6.42, -1.62),
		Vector3(0.0, -0.65, -1.0), Color(0.94, 0.92, 0.92), Color.WHITE
	)
	_box_mm(b, "gach_hanh_lang_kem", -2.86, 3.825, pz_back, 2.86, 3.85, -1.75, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "gach_len_tuong", -2.86, 3.85, pz_back, -2.844, 3.97, -1.78, Color(0.94, 0.92, 0.90), Color.WHITE, true)
	_box_mm(b, "gach_len_tuong", 2.844, 3.85, pz_back, 2.86, 3.97, -1.78, Color(0.94, 0.92, 0.90), Color.WHITE, true)
	_box_mm(b, "gach_len_tuong", -2.86, 3.85, -1.796, 2.86, 3.97, -1.78, Color(0.94, 0.92, 0.90), Color.WHITE, true)
	_box_mm(b, "cot_trang", -3.05, 6.40, pz_back, 3.05, 6.46, -1.66, Color(0.93, 0.94, 0.97), Color.WHITE, true)
	_box_mm(b, "seno_kem_hong", -3.05, 6.46, pz_back, 3.05, 6.48, -1.66, Color(0.96, 0.94, 0.94), Color.WHITE, true)
	_box_mm(b, "tuong_kem", -3.05, 6.40, -3.80, 3.05, 6.68, -3.66, Color(0.92, 0.91, 0.90), Color.WHITE, true)

	var z_w0 := -1.78
	var z_w1 := -1.66
	_box_mm(b, "tuong_kem", -2.86, 3.85, z_w0, -1.30, 6.40, z_w1, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	_box_mm(b, "tuong_kem", 1.30, 3.85, z_w0, 2.86, 6.40, z_w1, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	_box_mm(b, "tuong_kem", -1.30, 3.85, z_w0, 1.30, 4.75, z_w1, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	_box_mm(b, "tuong_kem", -1.30, 5.75, z_w0, 1.30, 6.40, z_w1, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	var bg_z0 := -1.775
	var bg_z1 := -1.665
	var bg_t := 0.024
	for ci in 13:
		for rj in 5:
			var cx0 := -1.30 + float(ci) * 0.20
			var cy0 := 4.75 + float(rj) * 0.20
			var cx1 := cx0 + 0.20
			var cy1 := cy0 + 0.20
			_box_mm(b, "bong_gio_trang_kem", cx0, cy0, bg_z0, cx1, cy0 + bg_t, bg_z1, Color(0.94, 0.94, 0.92), Color.WHITE, true)
			_box_mm(b, "bong_gio_trang_kem", cx0, cy1 - bg_t, bg_z0, cx1, cy1, bg_z1, Color(0.94, 0.94, 0.92), Color.WHITE, true)
			_box_mm(b, "bong_gio_trang_kem", cx0, cy0 + bg_t, bg_z0, cx0 + bg_t, cy1 - bg_t, bg_z1, Color(0.94, 0.94, 0.92), Color.WHITE, true)
			_box_mm(b, "bong_gio_trang_kem", cx1 - bg_t, cy0 + bg_t, bg_z0, cx1, cy1 - bg_t, bg_z1, Color(0.94, 0.94, 0.92), Color.WHITE, true)
			var ccx := (cx0 + cx1) * 0.5
			var ccy := (cy0 + cy1) * 0.5
			_box_mm(b, "bong_gio_trang_kem", ccx - 0.009, cy0 + bg_t, bg_z0 + 0.0015, ccx + 0.009, cy1 - bg_t, bg_z1 - 0.0015, Color(0.92, 0.92, 0.90), Color.WHITE, true)
			_box_mm(b, "bong_gio_trang_kem", cx0 + bg_t, ccy - 0.009, bg_z0 + 0.0015, cx1 - bg_t, ccy + 0.009, bg_z1 - 0.0015, Color(0.92, 0.92, 0.90), Color.WHITE, true)
			_xy_stroke_3d(b, "bong_gio_trang_kem", ccx, cy0 + 0.03, cx1 - 0.03, ccy, 0.016, bg_z0, bg_z1, Color(0.92, 0.92, 0.90), Color.WHITE)
			_xy_stroke_3d(b, "bong_gio_trang_kem", cx1 - 0.03, ccy, ccx, cy1 - 0.03, 0.016, bg_z0, bg_z1, Color(0.92, 0.92, 0.90), Color.WHITE)
			_xy_stroke_3d(b, "bong_gio_trang_kem", ccx, cy1 - 0.03, cx0 + 0.03, ccy, 0.016, bg_z0, bg_z1, Color(0.92, 0.92, 0.90), Color.WHITE)
			_xy_stroke_3d(b, "bong_gio_trang_kem", cx0 + 0.03, ccy, ccx, cy0 + 0.03, 0.016, bg_z0, bg_z1, Color(0.92, 0.92, 0.90), Color.WHITE)

	for side: float in [-1.0, 1.0]:
		var xw0 := minf(side * 2.86, side * 3.03)
		var xw1 := maxf(side * 2.86, side * 3.03)
		_box_mm(b, "tuong_kem", xw0, 3.85, pz_back, xw1, 4.50, -1.75, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		_box_mm(b, "cot_trang", xw0 - 0.01, 4.50, pz_back, xw1 + 0.01, 4.54, -1.75, lo_c, Color.WHITE, true)
		_box_mm(b, "tuong_kem", xw0, 3.85, pz_back, xw1, 6.40, -3.50, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		_box_mm(b, "tuong_kem", xw0, 3.85, -1.80, xw1, 6.40, -1.75, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		_box_mm(b, "tuong_kem", xw0, 6.32, -3.50, xw1, 6.40, -1.80, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		var kz0 := -3.50
		var kz1 := -1.80
		var ky0 := 4.50
		var ky1 := 6.32
		var kt := 0.05
		_box_mm(b, "khung_cua_xam", xw0, ky0, kz0, xw1, ky0 + kt, kz1, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		_box_mm(b, "khung_cua_xam", xw0, ky1 - kt, kz0, xw1, ky1, kz1, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		_box_mm(b, "khung_cua_xam", xw0, ky0, kz0, xw1, ky1, kz0 + kt, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		_box_mm(b, "khung_cua_xam", xw0, ky0, kz1 - kt, xw1, ky1, kz1, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		for mi in 2:
			var mz := lerpf(kz0, kz1, float(mi + 1) / 3.0)
			_box_mm(b, "khung_cua_xam", xw0, ky0, mz - 0.022, xw1, ky1, mz + 0.022, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		var my := (ky0 + ky1) * 0.5
		_box_mm(b, "khung_cua_xam", xw0, my - 0.022, kz0, xw1, my + 0.022, kz1, Color(0.80, 0.82, 0.86), Color.WHITE, true)
		_box_mm(b_glass, "kinh_lay_sang", xw0 + 0.012, ky0 + kt, kz0 + kt, xw1 - 0.012, ky1 - kt, kz1 - kt, Color(0.86, 0.92, 0.96), Color.WHITE, false)

	# 5. Biển xanh tên trường + 8 cờ đuôi nheo màu + 2 cột cờ Đảng / Tổ quốc sau đỉnh biển xanh
	_box_mm(b, "cot_trang", -3.12, 6.48, -1.62, 3.12, 7.42, -1.48, lo_c, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", -3.02, 6.54, -1.48, 3.02, 7.36, -1.44, Color(0.90, 0.94, 1.0), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.13, 6.44, -1.48, 3.13, 6.54, -1.42, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.13, 7.36, -1.48, 3.13, 7.46, -1.42, Color.WHITE, Color.WHITE, true)
	for sx_f: float in [-1.0, 1.0]:
		_box_mm(b, "lam_trang_sang", minf(sx_f * 3.02, sx_f * 3.13), 6.54, -1.48, maxf(sx_f * 3.02, sx_f * 3.13), 7.36, -1.42, Color.WHITE, Color.WHITE, true)
	_build_portico_motto_3d(b, 6.81, -1.44)

	var flag_xs: Array[float] = [-2.55, -1.82, -1.10, -0.38, 0.38, 1.10, 1.82, 2.55]
	var flag_keys: Array[String] = ["co_duoi_xanh_la", "co_duoi_vang", "co_duoi_hong", "co_duoi_xanh_dam", "co_duoi_xanh_lam", "co_do_noc", "co_duoi_la_dam", "co_duoi_vang"]
	for fi in 8:
		var fx: float = flag_xs[fi]
		var fk: String = flag_keys[fi]
		var p_base := Vector3(fx, 7.42, -1.52)
		var p_tip := Vector3(fx, 7.98, -1.43)
		_beam_between(b, "lam_trang_sang", p_base, p_tip, 0.022, 0.022, Color(0.92, 0.94, 0.98), Color.WHITE, true)
		var p_a := Vector3(fx, 7.94, -1.435)
		var p_b := Vector3(fx, 7.60, -1.468)
		var p_c := Vector3(fx + 0.30, 7.77, -1.452)
		_tri_auto(b, fk, p_a, p_b, p_c, Vector3.BACK, Color(0.96, 0.94, 0.94), Color.WHITE, Color.WHITE)
		_tri_auto(b, fk, p_c, p_b, p_a, Vector3.FORWARD, Color(0.90, 0.88, 0.88), Color.WHITE, Color.WHITE)

	for side: float in [-1.0, 1.0]:
		var xp := side * 0.42
		b.prism("lam_trang_sang", Transform3D(Basis.IDENTITY, Vector3(xp, 7.42, -1.60)), 12, 0.036, 0.030, 2.53, Color(0.92, 0.94, 0.98), Color.WHITE, false)
		_box_mm(b, "vang_sao", xp - 0.044, 9.95, -1.644, xp + 0.044, 10.04, -1.556, Color(0.96, 0.92, 0.76), Color.WHITE, true)
		var f_segs := 6
		var f_len := 1.10
		var y_f_lo := 8.55
		var y_f_hi := 9.55
		for fs_i in f_segs:
			var t0 := float(fs_i) / float(f_segs)
			var t1 := float(fs_i + 1) / float(f_segs)
			var fx0 := xp + side * (0.040 + t0 * f_len)
			var fx1 := xp + side * (0.040 + t1 * f_len)
			var z0_f := -1.60 + sin(t0 * PI * 1.6) * 0.06
			var z1_f := -1.60 + sin(t1 * PI * 1.6) * 0.06
			var dy0 := -t0 * 0.06 + sin(t0 * PI * 2.0) * 0.02
			var dy1 := -t1 * 0.06 + sin(t1 * PI * 2.0) * 0.02
			var p_bl := Vector3(fx0, y_f_lo + dy0, z0_f)
			var p_br := Vector3(fx1, y_f_lo + dy1, z1_f)
			var p_tr := Vector3(fx1, y_f_hi + dy1 * 0.5, z1_f)
			var p_tl := Vector3(fx0, y_f_hi + dy0 * 0.5, z0_f)
			_quad_auto(b, "co_do_noc", p_bl, p_br, p_tr, p_tl, Vector3.BACK, Color(0.94, 0.90, 0.90), Color.WHITE)
			_quad_auto(b, "co_do_noc", p_br, p_bl, p_tl, p_tr, Vector3.FORWARD, Color(0.90, 0.86, 0.86), Color(0.98, 0.96, 0.96))
		var x_em := xp + side * 0.62
		var y_em := 9.05
		var z_em := -1.60 + sin(0.5 * PI * 1.6) * 0.06
		var z_e0 := z_em - 0.016
		var z_e1 := z_em + 0.016
		if side < 0.0:
			_xy_stroke_3d(b, "vang_sao", x_em - 0.16, y_em - 0.14, x_em + 0.10, y_em + 0.16, 0.030, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)
			_xy_stroke_3d(b, "vang_sao", x_em + 0.02, y_em + 0.16, x_em + 0.16, y_em + 0.10, 0.055, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)
			_xy_stroke_3d(b, "vang_sao", x_em - 0.18, y_em - 0.02, x_em + 0.06, y_em - 0.18, 0.026, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)
			_xy_stroke_3d(b, "vang_sao", x_em + 0.06, y_em - 0.18, x_em + 0.16, y_em - 0.10, 0.026, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)
			_xy_stroke_3d(b, "vang_sao", x_em + 0.16, y_em - 0.10, x_em + 0.10, y_em + 0.02, 0.026, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)
		else:
			for k in 5:
				var ang := -PI * 0.5 + float(k) * TAU / 5.0
				_xy_stroke_3d(b, "vang_sao", x_em, y_em, x_em + cos(ang) * 0.17, y_em + sin(ang) * 0.17, 0.026, z_e0, z_e1, Color(0.96, 0.92, 0.76), Color.WHITE)


func _build_roof_ridge_or_hip_cap(b: Builder, p0: Vector3, p1: Vector3) -> void:
	# Gờ bò 2 lớp nổi khối: đế vữa trắng cot_trang + ngói bò úp đỏ sậm ngoi_noc_dam (bottom = true cả 2 lớp, Góc 13)
	_beam_between(b, "cot_trang", p0 + Vector3(0.0, 0.02, 0.0), p1 + Vector3(0.0, 0.02, 0.0), 0.28, 0.07, Color(0.88, 0.90, 0.94), Color.WHITE, true)
	_beam_between(b, "ngoi_noc_dam", p0 + Vector3(0.0, 0.08, 0.0), p1 + Vector3(0.0, 0.08, 0.0), 0.21, 0.11, Color(0.86, 0.80, 0.80), Color.WHITE, true)


func _build_central_a_frame_gable(b: Builder, y_top_all: float) -> void:
	var x_half := 4.52
	var y_eave := y_top_all - 0.62 # ~10.03 u
	var y_peak := y_top_all + 3.43 # ~14.08 u
	var z_front := -3.08
	var z_tym := -4.45
	var z_mid := -5.55
	var z_north_eave := Z_MIN - roof_overhang # -15.40

	# 1. Trán tường tam giác phía trước (z = -4.45) + hộp lót gầm trán tuong_kem thanh thoát + 1 phào chỉ trắng mảnh (Góc 05)
	_tri_auto(
		b, "tuong_kem",
		Vector3(-x_half + 0.14, y_eave - 0.15, z_tym),
		Vector3(x_half - 0.14, y_eave - 0.15, z_tym),
		Vector3(0.0, y_peak - 0.16, z_tym),
		Vector3.BACK,
		Color(0.92, 0.91, 0.92), Color(0.92, 0.91, 0.92), Color.WHITE
	)
	_box_mm(b, "tuong_kem", -4.36, y_eave - 0.16, -5.45, 4.36, y_eave + 0.02, z_tym + 0.005, Color(0.91, 0.90, 0.92), Color.WHITE, true)
	_box_mm(b, "cot_trang", -4.34, y_eave - 0.17, z_tym, 4.34, y_eave - 0.09, z_tym + 0.11, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	for side_c: float in [-1.0, 1.0]:
		var x_in := side_c * 4.24
		var x_out := side_c * 4.46
		_sloped_box_x(
			b, "tuong_kem",
			x_in, x_out, y_eave - 0.24,
			_aframe_roof_cap_y(x_in, y_top_all),
			_aframe_roof_cap_y(x_out, y_top_all),
			z_mid - 0.20, -4.135, Color(0.91, 0.90, 0.91), Color.WHITE, true
		)

	# Ô kính tam giác khung phào nổi 3D có viên chốt đỉnh 0% Z-fighting + 5 đố đứng (bottom = true)
	var wx_half := 2.15
	var wy_lo := y_eave + 0.42
	var wy_hi := y_peak - 1.25
	var wy_m := lerpf(wy_lo, wy_hi, 0.40)
	var wx_m := wx_half * 0.60
	_tri_auto(
		b, "cot_trang",
		Vector3(-wx_half - 0.14, wy_lo - 0.08, z_tym + 0.04),
		Vector3(wx_half + 0.14, wy_lo - 0.08, z_tym + 0.04),
		Vector3(0.0, wy_hi + 0.13, z_tym + 0.04),
		Vector3.BACK, Color.WHITE, Color.WHITE, Color.WHITE
	)
	_tri_auto(
		b, "kinh_cua",
		Vector3(-wx_half, wy_lo, z_tym + 0.07),
		Vector3(wx_half, wy_lo, z_tym + 0.07),
		Vector3(0.0, wy_hi, z_tym + 0.07),
		Vector3.BACK, Color.WHITE, Color.WHITE, Color.WHITE
	)
	_box_mm(b, "cot_trang", -wx_half - 0.20, wy_lo - 0.11, z_tym, wx_half + 0.20, wy_lo, z_tym + 0.16, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	for side_w: float in [-1.0, 1.0]:
		_beam_between(b, "cot_trang", Vector3(side_w * (wx_half + 0.13), wy_lo - 0.03, z_tym + 0.08), Vector3(side_w * 0.045, wy_hi + 0.08, z_tym + 0.08), 0.15, 0.11, Color(0.90, 0.91, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", -0.065, wy_hi + 0.01, z_tym, 0.065, wy_hi + 0.16, z_tym + 0.158, Color(0.92, 0.93, 0.96), Color.WHITE, true)
	for mx: float in [-0.88, 0.0, 0.88]:
		var mh := lerpf(wy_hi, wy_lo, absf(mx) / wx_half)
		_box_mm(b, "cot_trang", mx - 0.038, wy_lo - 0.04, z_tym + 0.06, mx + 0.038, mh, z_tym + 0.12, Color.WHITE, Color.WHITE, false)
	for mx_s: float in [-1.50, 1.50]:
		var mh_s := minf(wy_m, lerpf(wy_hi, wy_lo, absf(mx_s) / wx_half))
		_box_mm(b, "cot_trang", mx_s - 0.032, wy_lo - 0.02, z_tym + 0.06, mx_s + 0.032, mh_s, z_tym + 0.12, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "cot_trang", -wx_m, wy_m - 0.03, z_tym + 0.06, wx_m, wy_m + 0.03, z_tym + 0.125, Color.WHITE, Color.WHITE, true)

	# 2. Mái chữ A nhô sâu phía trước (z: -5.55 .. -3.08) + đố cờ gầm vòm xoay vuông góc slope_basis tách đoạn sạch 0% xuyên cắt
	var thick := 0.28
	var purlin_z_spans: Array = [[-4.26, -3.86], [-3.70, -3.29]]
	for side: float in [-1.0, 1.0]:
		var xe := side * x_half
		var n_up := Vector3(side * (y_peak - y_eave), x_half, 0.0).normalized()
		var n_dn := -n_up
		var slope_basis := Basis(n_up.cross(Vector3.BACK).normalized(), n_up, Vector3.BACK)

		_quad_auto(
			b, "mai_ngoi_do",
			Vector3(xe, y_eave + thick, z_front),
			Vector3(xe, y_eave + thick, z_mid),
			Vector3(0.0, y_peak + thick, z_mid),
			Vector3(0.0, y_peak + thick, z_front),
			n_up, Color(0.90, 0.86, 0.86), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, y_eave, z_front),
			Vector3(0.0, y_peak, z_front),
			Vector3(0.0, y_peak, z_mid),
			Vector3(xe, y_eave, z_mid),
			n_dn, Color(0.88, 0.90, 0.94), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, y_eave, z_front),
			Vector3(xe, y_eave + thick, z_front),
			Vector3(0.0, y_peak + thick, z_front),
			Vector3(0.0, y_peak, z_front),
			Vector3.BACK, Color(0.94, 0.95, 0.98), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, y_eave, z_front),
			Vector3(xe, y_eave, z_mid),
			Vector3(xe, y_eave + thick, z_mid),
			Vector3(xe, y_eave + thick, z_front),
			Vector3(side, 0.0, 0.0), Color(0.90, 0.91, 0.94), Color.WHITE
		)

		_beam_between(b, "lam_trang_sang", Vector3(side * (x_half + 0.03), y_eave + 0.21, z_front + 0.038), Vector3(side * 0.045, y_peak + 0.18, z_front + 0.038), 0.08, 0.13, Color(0.92, 0.94, 0.98), Color.WHITE, true)
		var off_dn := -n_up * 0.045
		for z_rib: float in [z_front - 0.13, -3.78, z_tym + 0.11]:
			_beam_between(b, "cot_trang", Vector3(side * (x_half - 0.04), y_eave, z_rib) + off_dn, Vector3(side * 0.04, y_peak - 0.04, z_rib) + off_dn, 0.16, 0.09, Color(0.86, 0.88, 0.93), Color.WHITE, true)
		for t_s: float in [0.35, 0.68]:
			var p_sl := Vector3(lerpf(side * x_half, 0.0, t_s), lerpf(y_eave, y_peak, t_s), 0.0) - n_up * 0.038
			for pzs: Array in purlin_z_spans:
				var pza: float = pzs[0]
				var pzb: float = pzs[1]
				b.box("cot_trang", Transform3D(slope_basis, Vector3(p_sl.x, p_sl.y, 0.5 * (pza + pzb))), Vector3(0.11, 0.075, pzb - pza), Color(0.86, 0.88, 0.93), Color.WHITE, true)
		_box_mm(b, "cot_trang", minf(side * 4.16, side * 4.56), y_eave - 0.11, z_mid, maxf(side * 4.16, side * 4.56), y_eave + 0.01, z_front + 0.04, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	_box_mm(b, "lam_trang_sang", -0.085, y_peak + 0.08, z_front - 0.01, 0.085, y_peak + thick + 0.02, z_front + 0.085, Color(0.92, 0.94, 0.98), Color.WHITE, true)
	_box_mm(b, "cot_trang", -0.12, y_peak - 0.11, z_tym, 0.12, y_peak + 0.01, z_front + 0.03, Color(0.90, 0.92, 0.96), Color.WHITE, true)

	# 3. Thân mái chữ A mặt Bắc (z: -15.40 .. -5.55) + 1 cặp tai diềm thu hồi giật 3 lớp + sườn gầm Bắc + ô chớp tam giác (Góc 13: s033, s038)
	var x_back_half := 3.65
	var y_back_eave := lerpf(y_peak, y_eave, x_back_half / x_half)
	for side: float in [-1.0, 1.0]:
		var xb := side * x_back_half
		var n_up := Vector3(side * (y_peak - y_eave), x_half, 0.0).normalized()
		_quad_auto(
			b, "mai_ngoi_do",
			Vector3(xb, y_back_eave + thick, z_mid),
			Vector3(xb, y_back_eave + thick, z_north_eave),
			Vector3(0.0, y_peak + thick, z_north_eave),
			Vector3(0.0, y_peak + thick, z_mid),
			n_up, Color(0.90, 0.86, 0.86), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xb, y_back_eave, z_mid),
			Vector3(0.0, y_peak, z_mid),
			Vector3(0.0, y_peak, z_north_eave),
			Vector3(xb, y_back_eave, z_north_eave),
			-n_up, Color(0.88, 0.90, 0.94), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xb, y_back_eave, z_north_eave),
			Vector3(0.0, y_peak, z_north_eave),
			Vector3(0.0, y_peak + thick, z_north_eave),
			Vector3(xb, y_back_eave + thick, z_north_eave),
			Vector3.FORWARD, Color(0.94, 0.95, 0.98), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xb, y_back_eave, z_mid),
			Vector3(xb, y_back_eave, z_north_eave),
			Vector3(xb, y_back_eave + thick, z_north_eave),
			Vector3(xb, y_back_eave + thick, z_mid),
			Vector3(side, 0.0, 0.0), Color(0.90, 0.91, 0.94), Color.WHITE
		)
		_box_mm(b, "tuong_kem", minf(xb, xb - side * 0.18), y_top_all, Z_MIN, maxf(xb, xb - side * 0.18), y_back_eave + 0.04, z_mid, Color(0.90, 0.89, 0.90), Color.WHITE, false)

		# Sườn dầm chỉ trắng dưới gầm vòm mặt sau Bắc
		var off_b := -n_up * 0.038
		for z_rb: float in [z_north_eave + 0.10, Z_MIN - 0.08]:
			_beam_between(b, "cot_trang", Vector3(xb - side * 0.03, y_back_eave, z_rb) + off_b, Vector3(side * 0.04, y_peak - 0.04, z_rb) + off_b, 0.14, 0.07, Color(0.86, 0.88, 0.93), Color.WHITE, true)

		# 1 khối tai diềm thu hồi giật cấp chuẩn kiến trúc nối soffit mái chính (10.49..10.66) lên chân vòm chữ A (10.86), disjoint quanh 3.65
		_box_mm(b, "cot_trang", minf(side * 3.42, side * 3.65), y_top_all - 0.16, z_north_eave, maxf(side * 3.42, side * 3.65), y_top_all + 0.01, Z_MIN - 0.004, Color(0.88, 0.90, 0.94), Color.WHITE, true)
		_box_mm(b, "seno_kem_hong", minf(side * 3.42, side * 4.12), y_top_all + 0.012, z_north_eave + 0.012, maxf(side * 3.42, side * 4.12), y_back_eave, Z_MIN - 0.004, Color(0.92, 0.89, 0.89), Color.WHITE, true)
		_box_mm(b, "cot_trang", minf(side * 3.40, side * 4.15), y_back_eave, z_north_eave - 0.01, maxf(side * 3.40, side * 4.15), y_back_eave + 0.05, Z_MIN - 0.004, Color(0.90, 0.92, 0.96), Color.WHITE, true)

	_tri_auto(
		b, "tuong_kem",
		Vector3(-x_back_half + 0.18, y_top_all, Z_MIN),
		Vector3(0.0, y_peak + 0.04, Z_MIN),
		Vector3(x_back_half - 0.18, y_top_all, Z_MIN),
		Vector3.FORWARD, Color(0.90, 0.89, 0.90), Color.WHITE, Color(0.90, 0.89, 0.90)
	)
	_box_mm(b, "cot_trang", -3.48, y_top_all - 0.06, Z_MIN - 0.06, 3.48, y_top_all + 0.06, Z_MIN - 0.002, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	# Ô cửa chớp thông gió tam giác nhỏ trên trán hồi Bắc
	var n_vx := 1.15
	var n_vy0 := y_top_all + 0.65
	var n_vy1 := y_top_all + 1.85
	_tri_auto(b, "cot_trang", Vector3(-n_vx - 0.10, n_vy0 - 0.06, Z_MIN - 0.025), Vector3(0.0, n_vy1 + 0.10, Z_MIN - 0.025), Vector3(n_vx + 0.10, n_vy0 - 0.06, Z_MIN - 0.025), Vector3.FORWARD, Color.WHITE, Color.WHITE, Color.WHITE)
	_tri_auto(b, "khung_cua_xam", Vector3(-n_vx, n_vy0, Z_MIN - 0.038), Vector3(0.0, n_vy1, Z_MIN - 0.038), Vector3(n_vx, n_vy0, Z_MIN - 0.038), Vector3.FORWARD, Color(0.72, 0.76, 0.82), Color(0.84, 0.88, 0.92), Color(0.72, 0.76, 0.82))
	_box_mm(b, "cot_trang", -n_vx - 0.14, n_vy0 - 0.09, Z_MIN - 0.075, n_vx + 0.14, n_vy0, Z_MIN - 0.002, Color(0.90, 0.91, 0.95), Color.WHITE, true)
	for lv_t: float in [0.22, 0.44, 0.66]:
		var lvy := lerpf(n_vy0, n_vy1, lv_t)
		var lvw := n_vx * (1.0 - lv_t)
		_box_mm(b, "cot_trang", -lvw, lvy - 0.018, Z_MIN - 0.055, lvw, lvy + 0.018, Z_MIN - 0.025, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	_build_roof_ridge_or_hip_cap(b, Vector3(0.0, y_peak + thick, z_north_eave), Vector3(0.0, y_peak + thick, z_front + 0.02))


# =============================================================================
# 6. Mái chính chữ U ngói đỏ + gờ bò sống nóc & sống mái giao 2 lớp (0% Z-fighting soffit, bottom = true)
# =============================================================================

func _build_main_u_roof(b: Builder, y_top: float) -> void:
	var ov := roof_overhang
	var y_sof := y_top - 0.16 # ~10.49 u
	var y_fas := y_top + 0.01 # ~10.66 u
	var hw := 3.70
	var y_r0 := y_fas + 0.85 # ~11.51 u
	var y_ridge := y_r0 + 1.85 # ~13.36 u

	var x_wc := 0.5 * (X_MIN + X_W_CORR_END) # -21.20
	var x_ec := 0.5 * (X_E_CORR_START + X_MAX) # +21.25
	var z_nc := 0.5 * (Z_MIN + Z_N_CORR_END) # -9.25

	var hw_g := 2.15
	var y_g0 := y_ridge - 0.50 * hw_g
	var z_eave_s := Z_MAX + ov
	var z_gable_s := z_eave_s - 1.48
	var t_hip_w := (0.5 * ((X_W_CORR_END + ov) - (X_MIN - ov)) - hw) / (0.5 * ((X_W_CORR_END + ov) - (X_MIN - ov)) - hw_g)
	var t_hip_e := (0.5 * ((X_MAX + ov) - (X_E_CORR_START - ov)) - hw) / (0.5 * ((X_MAX + ov) - (X_E_CORR_START - ov)) - hw_g)
	var z_r0_w := lerpf(z_eave_s, z_gable_s, t_hip_w)
	var z_r0_e := lerpf(z_eave_s, z_gable_s, t_hip_e)

	# 1. Vành mái ngói diềm tách đôi Tây / Đông dừng khít theo đường giao mái chữ A (|X|=3.95 -> 3.18, không thò nắp chéo dưới gầm vòm!)
	var west_sk_out: Array[Vector2] = [
		Vector2(-3.95, Z_N_CORR_END + ov),
		Vector2(X_W_CORR_END + ov, Z_N_CORR_END + ov),
		Vector2(X_W_CORR_END + ov, z_eave_s),
		Vector2(X_MIN - ov, z_eave_s),
		Vector2(X_MIN - ov, Z_MIN - ov),
		Vector2(-3.65, Z_MIN - ov),
	]
	var west_sk_in: Array[Vector2] = [
		Vector2(-3.18, z_nc + hw),
		Vector2(x_wc + hw, z_nc + hw),
		Vector2(x_wc + hw, z_r0_w),
		Vector2(x_wc - hw, z_r0_w),
		Vector2(x_wc - hw, z_nc - hw),
		Vector2(-3.18, z_nc - hw),
	]
	_build_mitered_skirt_polyline(b, west_sk_in, west_sk_out, y_sof, y_fas, y_r0, "mai_ngoi_do", false, false)

	var east_sk_out: Array[Vector2] = [
		Vector2(3.65, Z_MIN - ov),
		Vector2(X_MAX + ov, Z_MIN - ov),
		Vector2(X_MAX + ov, z_eave_s),
		Vector2(X_E_CORR_START - ov, z_eave_s),
		Vector2(X_E_CORR_START - ov, Z_N_CORR_END + ov),
		Vector2(3.95, Z_N_CORR_END + ov),
	]
	var east_sk_in: Array[Vector2] = [
		Vector2(3.18, z_nc - hw),
		Vector2(x_ec + hw, z_nc - hw),
		Vector2(x_ec + hw, z_r0_e),
		Vector2(x_ec - hw, z_r0_e),
		Vector2(x_ec - hw, z_nc + hw),
		Vector2(3.18, z_nc + hw),
	]
	_build_mitered_skirt_polyline(b, east_sk_in, east_sk_out, y_sof, y_fas, y_r0, "mai_ngoi_do", false, false)

	# Gờ chỉ phào máng xối dọc mép ngoài diềm mái (bottom = true)
	var lo_gt := Color(0.90, 0.91, 0.95)
	_box_mm(b, "cot_trang", X_MIN - ov - 0.042, y_fas - 0.055, Z_MIN - ov - 0.042, X_MIN - ov, y_fas, z_eave_s + 0.042, lo_gt, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_MAX + ov, y_fas - 0.055, Z_MIN - ov - 0.042, X_MAX + ov + 0.042, y_fas, z_eave_s + 0.042, lo_gt, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_MIN - ov, y_fas - 0.055, Z_MIN - ov - 0.042, -3.65, y_fas, Z_MIN - ov, lo_gt, Color.WHITE, true)
	_box_mm(b, "cot_trang", 3.65, y_fas - 0.055, Z_MIN - ov - 0.042, X_MAX + ov, y_fas, Z_MIN - ov, lo_gt, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_MIN - ov, y_fas - 0.055, z_eave_s, X_W_CORR_END + ov, y_fas, z_eave_s + 0.042, lo_gt, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_E_CORR_START - ov, y_fas - 0.055, z_eave_s, X_MAX + ov, y_fas, z_eave_s + 0.042, lo_gt, Color.WHITE, true)

	# Hai bảng khẩu hiệu xanh đặt ngay mặt trước diềm mái dãy Bắc hai bên mái chữ A
	var z_sign_n := Z_N_CORR_END + ov
	for sx: float in [-1.0, 1.0]:
		var bx0 := -12.4 if sx < 0.0 else 6.0
		var bx1 := -6.0 if sx < 0.0 else 12.4
		_box_mm(b, "cot_trang", bx0 - 0.06, y_fas - 0.02, z_sign_n - 0.14, bx1 + 0.06, y_fas + 0.56, z_sign_n + 0.02, Color.WHITE, Color.WHITE, true)
		_box_mm(b, "bang_cong_xanh", bx0, y_fas + 0.04, z_sign_n - 0.01, bx1, y_fas + 0.50, z_sign_n + 0.06, Color(0.92, 0.95, 1.0), Color.WHITE, true)

	# 2. Khối mái chính chữ U dốc 2 chiều + vát hip thu gọn đầu hồi Nam
	var lo_r := Color(0.90, 0.86, 0.86)

	# Cánh Tây
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc - hw, y_r0, z_nc - hw),
		Vector3(x_wc - hw, y_r0, z_r0_w),
		Vector3(x_wc, y_ridge, z_gable_s),
		Vector3(x_wc, y_ridge, z_nc),
		Vector3(-0.5, 1.0, 0.0), lo_r, Color.WHITE
	)
	_tri_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc - hw, y_r0, z_r0_w),
		Vector3(x_wc - hw_g, y_g0, z_gable_s),
		Vector3(x_wc, y_ridge, z_gable_s),
		Vector3(-0.5, 1.0, 0.0), lo_r, lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc + hw, y_r0, z_r0_w),
		Vector3(x_wc + hw, y_r0, z_nc + hw),
		Vector3(x_wc, y_ridge, z_nc),
		Vector3(x_wc, y_ridge, z_gable_s),
		Vector3(0.5, 1.0, 0.0), lo_r, Color.WHITE
	)
	_tri_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc + hw_g, y_g0, z_gable_s),
		Vector3(x_wc + hw, y_r0, z_r0_w),
		Vector3(x_wc, y_ridge, z_gable_s),
		Vector3(0.5, 1.0, 0.0), lo_r, lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc - hw, y_r0, z_r0_w),
		Vector3(x_wc + hw, y_r0, z_r0_w),
		Vector3(x_wc + hw_g, y_g0, z_gable_s),
		Vector3(x_wc - hw_g, y_g0, z_gable_s),
		Vector3(0.0, 1.0, 0.8), lo_r, Color.WHITE
	)

	# Cánh Đông
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec + hw, y_r0, z_r0_e),
		Vector3(x_ec + hw, y_r0, z_nc - hw),
		Vector3(x_ec, y_ridge, z_nc),
		Vector3(x_ec, y_ridge, z_gable_s),
		Vector3(0.5, 1.0, 0.0), lo_r, Color.WHITE
	)
	_tri_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec + hw_g, y_g0, z_gable_s),
		Vector3(x_ec + hw, y_r0, z_r0_e),
		Vector3(x_ec, y_ridge, z_gable_s),
		Vector3(0.5, 1.0, 0.0), lo_r, lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec - hw, y_r0, z_nc + hw),
		Vector3(x_ec - hw, y_r0, z_r0_e),
		Vector3(x_ec, y_ridge, z_gable_s),
		Vector3(x_ec, y_ridge, z_nc),
		Vector3(-0.5, 1.0, 0.0), lo_r, Color.WHITE
	)
	_tri_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec - hw, y_r0, z_r0_e),
		Vector3(x_ec - hw_g, y_g0, z_gable_s),
		Vector3(x_ec, y_ridge, z_gable_s),
		Vector3(-0.5, 1.0, 0.0), lo_r, lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec - hw, y_r0, z_r0_e),
		Vector3(x_ec + hw, y_r0, z_r0_e),
		Vector3(x_ec + hw_g, y_g0, z_gable_s),
		Vector3(x_ec - hw_g, y_g0, z_gable_s),
		Vector3(0.0, 1.0, 0.8), lo_r, Color.WHITE
	)

	# Dãy Bắc: tách 2 nửa Tây & Đông dừng khít theo đường giao thung lũng mái chữ A (|X| = 3.18 tại y_r0 -> |X| = 1.12 tại y_ridge)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(-3.18, y_r0, z_nc - hw),
		Vector3(x_wc - hw, y_r0, z_nc - hw),
		Vector3(x_wc, y_ridge, z_nc),
		Vector3(-1.12, y_ridge, z_nc),
		Vector3(0.0, 1.0, -0.5), lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_ec + hw, y_r0, z_nc - hw),
		Vector3(3.18, y_r0, z_nc - hw),
		Vector3(1.12, y_ridge, z_nc),
		Vector3(x_ec, y_ridge, z_nc),
		Vector3(0.0, 1.0, -0.5), lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(x_wc + hw, y_r0, z_nc + hw),
		Vector3(-3.18, y_r0, z_nc + hw),
		Vector3(-1.12, y_ridge, z_nc),
		Vector3(x_wc, y_ridge, z_nc),
		Vector3(0.0, 1.0, 0.5), lo_r, Color.WHITE
	)
	_quad_auto(
		b, "mai_ngoi_do",
		Vector3(3.18, y_r0, z_nc + hw),
		Vector3(x_ec - hw, y_r0, z_nc + hw),
		Vector3(x_ec, y_ridge, z_nc),
		Vector3(1.12, y_ridge, z_nc),
		Vector3(0.0, 1.0, 0.5), lo_r, Color.WHITE
	)

	# 3. Gờ bò 2 lớp trên toàn bộ sống nóc & sống mái giao chéo (hips) + nẹp máng xối âm thung lũng (valleys)
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc, y_ridge, z_nc), Vector3(x_wc, y_ridge, z_gable_s + 0.34))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec, y_ridge, z_nc), Vector3(x_ec, y_ridge, z_gable_s + 0.34))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc, y_ridge, z_nc), Vector3(-1.12, y_ridge, z_nc))
	_build_roof_ridge_or_hip_cap(b, Vector3(1.12, y_ridge, z_nc), Vector3(x_ec, y_ridge, z_nc))

	# Sống mái giao chéo góc ngoài Tây-Bắc & Đông-Bắc
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc, y_ridge, z_nc), Vector3(x_wc - hw, y_r0, z_nc - hw))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc - hw, y_r0, z_nc - hw), Vector3(X_MIN - ov, y_fas, Z_MIN - ov))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec, y_ridge, z_nc), Vector3(x_ec + hw, y_r0, z_nc - hw))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec + hw, y_r0, z_nc - hw), Vector3(X_MAX + ov, y_fas, Z_MIN - ov))

	# 4 đường sống mái giao chéo đầu hồi thu hồi phía Nam
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc - hw_g, y_g0, z_gable_s), Vector3(x_wc - hw, y_r0, z_r0_w))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc - hw, y_r0, z_r0_w), Vector3(X_MIN - ov, y_fas, z_eave_s))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc + hw_g, y_g0, z_gable_s), Vector3(x_wc + hw, y_r0, z_r0_w))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_wc + hw, y_r0, z_r0_w), Vector3(X_W_CORR_END + ov, y_fas, z_eave_s))

	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec - hw_g, y_g0, z_gable_s), Vector3(x_ec - hw, y_r0, z_r0_e))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec - hw, y_r0, z_r0_e), Vector3(X_E_CORR_START - ov, y_fas, z_eave_s))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec + hw_g, y_g0, z_gable_s), Vector3(x_ec + hw, y_r0, z_r0_e))
	_build_roof_ridge_or_hip_cap(b, Vector3(x_ec + hw, y_r0, z_r0_e), Vector3(X_MAX + ov, y_fas, z_eave_s))

	# Nẹp máng xối âm (valley flashing) góc trong chữ U & thung lũng giao mái chữ A
	var lo_vl := Color(0.76, 0.80, 0.86)
	_beam_between(b, "khung_thep_xam", Vector3(x_wc, y_ridge, z_nc), Vector3(x_wc + hw, y_r0, z_nc + hw), 0.18, 0.05, lo_vl, Color.WHITE, true)
	_beam_between(b, "khung_thep_xam", Vector3(x_wc + hw, y_r0, z_nc + hw), Vector3(X_W_CORR_END + ov, y_fas, Z_N_CORR_END + ov), 0.18, 0.05, lo_vl, Color.WHITE, true)
	_beam_between(b, "khung_thep_xam", Vector3(x_ec, y_ridge, z_nc), Vector3(x_ec - hw, y_r0, z_nc + hw), 0.18, 0.05, lo_vl, Color.WHITE, true)
	_beam_between(b, "khung_thep_xam", Vector3(x_ec - hw, y_r0, z_nc + hw), Vector3(X_E_CORR_START - ov, y_fas, Z_N_CORR_END + ov), 0.18, 0.05, lo_vl, Color.WHITE, true)
	for s_vl: float in [-1.0, 1.0]:
		_beam_between(b, "khung_thep_xam", Vector3(s_vl * 1.12, y_ridge, z_nc), Vector3(s_vl * 3.18, y_r0, z_nc - hw), 0.18, 0.05, lo_vl, Color.WHITE, true)
		_beam_between(b, "khung_thep_xam", Vector3(s_vl * 1.12, y_ridge, z_nc), Vector3(s_vl * 3.18, y_r0, z_nc + hw), 0.18, 0.05, lo_vl, Color.WHITE, true)

	# 4. Hai chóp tam giác thu hồi thanh thoát ở giữa đầu hồi Nam
	for xc: float in [x_wc, x_ec]:
		_build_south_dutch_gable(b, xc, hw_g, y_g0, y_ridge, z_gable_s)


func _build_south_dutch_gable(b: Builder, xc: float, hw: float, y0: float, y_peak: float, z_g: float) -> void:
	var z_hood := z_g + 0.42
	var thick := 0.20
	_tri_auto(
		b, "tuong_kem",
		Vector3(xc - hw + 0.08, y0 - 0.08, z_g),
		Vector3(xc + hw - 0.08, y0 - 0.08, z_g),
		Vector3(xc, y_peak - 0.04, z_g),
		Vector3.BACK, Color(0.90, 0.89, 0.90), Color(0.90, 0.89, 0.90), Color.WHITE
	)
	for side: float in [-1.0, 1.0]:
		var xe := xc + side * (hw + 0.12)
		var ye := y0 - 0.06
		var n_up := Vector3(side * 0.50, 1.0, 0.0).normalized()
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, ye + thick, z_hood),
			Vector3(xe, ye + thick, z_g - 0.06),
			Vector3(xc, y_peak + thick, z_g - 0.06),
			Vector3(xc, y_peak + thick, z_hood),
			n_up, Color.WHITE, Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, ye, z_hood),
			Vector3(xc, y_peak, z_hood),
			Vector3(xc, y_peak, z_g - 0.06),
			Vector3(xe, ye, z_g - 0.06),
			-n_up, Color(0.86, 0.88, 0.92), Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, ye, z_hood),
			Vector3(xe, ye + thick, z_hood),
			Vector3(xc, y_peak + thick, z_hood),
			Vector3(xc, y_peak, z_hood),
			Vector3.BACK, Color.WHITE, Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(xe, ye, z_hood),
			Vector3(xe, ye, z_g - 0.06),
			Vector3(xe, ye + thick, z_g - 0.06),
			Vector3(xe, ye + thick, z_hood),
			Vector3(side, -0.3, 0.0).normalized(), Color(0.88, 0.90, 0.94), Color.WHITE
		)


# =============================================================================
# 7. Hệ 3 Cầu Thang 3D (1 Cầu thang chính giữa chữ Y + 2 Cầu thang đầu hồi SW & SE)
# =============================================================================

func _beam_between(
	b: Builder,
	key: String,
	p0: Vector3,
	p1: Vector3,
	w: float,
	h: float,
	lo: Color,
	hi: Color,
	bottom: bool = true
) -> void:
	var delta := p1 - p0
	var seg_len := delta.length()
	if seg_len < 0.002:
		return
	var dir := delta / seg_len
	var ref_up := Vector3.FORWARD if absf(dir.y) > 0.98 else Vector3.UP
	var right := ref_up.cross(dir).normalized()
	var up_n := dir.cross(right).normalized()
	var mid := 0.5 * (p0 + p1)
	b.box(key, Transform3D(Basis(right, up_n, dir), mid), Vector3(w, h, seg_len), lo, hi, bottom)


func _build_sloped_prism_z(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	yb0: float,
	yb1: float,
	yt0: float,
	yt1: float,
	z0: float,
	z1: float,
	lo: Color,
	hi: Color
) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	var dz := z1 - z0
	if hx - lx < 0.001 or absf(dz) < 0.002:
		return
	var dir_z := 1.0 if dz > 0.0 else -1.0
	var dy_t := yt1 - yt0
	var dy_b := yb1 - yb0
	var n_top := Vector3(0.0, absf(dz), -dy_t * dir_z).normalized()
	var n_bot := Vector3(0.0, -absf(dz), dy_b * dir_z).normalized()

	_quad_auto(b, key, Vector3(lx, yt0, z0), Vector3(hx, yt0, z0), Vector3(hx, yt1, z1), Vector3(lx, yt1, z1), n_top, hi, hi)
	_quad_auto(b, key, Vector3(lx, yb0, z0), Vector3(hx, yb0, z0), Vector3(hx, yb1, z1), Vector3(lx, yb1, z1), n_bot, lo, lo)
	_quad_auto(b, key, Vector3(lx, yb0, z0), Vector3(lx, yb1, z1), Vector3(lx, yt1, z1), Vector3(lx, yt0, z0), Vector3.LEFT, lo, hi)
	_quad_auto(b, key, Vector3(hx, yb0, z0), Vector3(hx, yb1, z1), Vector3(hx, yt1, z1), Vector3(hx, yt0, z0), Vector3.RIGHT, lo, hi)
	if yt0 - yb0 > 0.001:
		_quad_auto(b, key, Vector3(lx, yb0, z0), Vector3(hx, yb0, z0), Vector3(hx, yt0, z0), Vector3(lx, yt0, z0), Vector3(0.0, 0.0, -dir_z), lo, hi)
	if yt1 - yb1 > 0.001:
		_quad_auto(b, key, Vector3(lx, yb1, z1), Vector3(hx, yb1, z1), Vector3(hx, yt1, z1), Vector3(lx, yt1, z1), Vector3(0.0, 0.0, dir_z), lo, hi)


func _build_sloped_prism_x(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	yb0: float,
	yb1: float,
	yt0: float,
	yt1: float,
	z0: float,
	z1: float,
	lo: Color,
	hi: Color
) -> void:
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	var dx := x1 - x0
	if hz - lz < 0.001 or absf(dx) < 0.002:
		return
	var dir_x := 1.0 if dx > 0.0 else -1.0
	var dy_t := yt1 - yt0
	var dy_b := yb1 - yb0
	var n_top := Vector3(-dy_t * dir_x, absf(dx), 0.0).normalized()
	var n_bot := Vector3(dy_b * dir_x, -absf(dx), 0.0).normalized()

	_quad_auto(b, key, Vector3(x0, yt0, lz), Vector3(x0, yt0, hz), Vector3(x1, yt1, hz), Vector3(x1, yt1, lz), n_top, hi, hi)
	_quad_auto(b, key, Vector3(x0, yb0, lz), Vector3(x0, yb0, hz), Vector3(x1, yb1, hz), Vector3(x1, yb1, lz), n_bot, lo, lo)
	_quad_auto(b, key, Vector3(x0, yb0, lz), Vector3(x1, yb1, lz), Vector3(x1, yt1, lz), Vector3(x0, yt0, lz), Vector3.FORWARD, lo, hi)
	_quad_auto(b, key, Vector3(x0, yb0, hz), Vector3(x1, yb1, hz), Vector3(x1, yt1, hz), Vector3(x0, yt0, hz), Vector3.BACK, lo, hi)
	if yt0 - yb0 > 0.001:
		_quad_auto(b, key, Vector3(x0, yb0, lz), Vector3(x0, yb0, hz), Vector3(x0, yt0, hz), Vector3(x0, yt0, lz), Vector3(-dir_x, 0.0, 0.0), lo, hi)
	if yt1 - yb1 > 0.001:
		_quad_auto(b, key, Vector3(x1, yb1, lz), Vector3(x1, yb1, hz), Vector3(x1, yt1, hz), Vector3(x1, yt1, lz), Vector3(dir_x, 0.0, 0.0), lo, hi)


func _box_mm_ygrad(
	b: Builder,
	key: String,
	x0: float, y0: float, z0: float,
	x1: float, y1: float, z1: float,
	y_ref0: float,
	y_ref1: float,
	c_ref0: Color,
	c_ref1: Color,
	bottom: bool = false
) -> void:
	var ly := minf(y0, y1)
	var hy := maxf(y0, y1)
	var span := maxf(0.01, y_ref1 - y_ref0)
	var t0 := clampf((ly - y_ref0) / span, 0.0, 1.0)
	var t1 := clampf((hy - y_ref0) / span, 0.0, 1.0)
	_box_mm(b, key, x0, ly, z0, x1, hy, z1, c_ref0.lerp(c_ref1, t0), c_ref0.lerp(c_ref1, t1), bottom)


func _build_railing_span(
	b: Builder,
	p0: Vector3,
	p1: Vector3,
	rail_h: float,
	post_step: float,
	post_start: bool = true,
	post_end: bool = true
) -> void:
	var lo_in := Color(0.76, 0.78, 0.81)
	var hi_in := Color(0.96, 0.97, 0.99)
	var y_sub_hi := rail_h - 0.14
	var y_sub_mid := rail_h * 0.48
	var y_sub_lo := 0.10

	# Lan can inox 304 xước ánh kim mảnh (bán kính <= 0.018u, 3 thanh ngang mảnh, không bị dày trắng đục #03, #04, #06)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, rail_h, 0.0), p1 + Vector3(0.0, rail_h, 0.0), 0.028, 0.024, lo_in, hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_hi, 0.0), p1 + Vector3(0.0, y_sub_hi, 0.0), 0.011, 0.011, lo_in, hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_mid, 0.0), p1 + Vector3(0.0, y_sub_mid, 0.0), 0.011, 0.011, lo_in, hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_lo, 0.0), p1 + Vector3(0.0, y_sub_lo, 0.0), 0.011, 0.011, lo_in, hi_in, true)

	if post_start:
		var c0 := p0 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "inox_bong", c0.x - 0.016, c0.y - 0.014, c0.z - 0.016, c0.x + 0.016, c0.y + 0.014, c0.z + 0.016, lo_in, hi_in, true)
	if post_end:
		var c1 := p1 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "inox_bong", c1.x - 0.016, c1.y - 0.014, c1.z - 0.016, c1.x + 0.016, c1.y + 0.014, c1.z + 0.016, lo_in, hi_in, true)

	var flat_len := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n_bays := maxi(1, int(roundf(flat_len / maxf(0.22, post_step))))
	for i in range(n_bays + 1):
		if i == 0 and not post_start:
			continue
		if i == n_bays and not post_end:
			continue
		var t := float(i) / float(n_bays)
		var base := p0.lerp(p1, t)
		_box_mm(b, "inox_bong", base.x - 0.018, base.y, base.z - 0.018, base.x + 0.018, base.y + 0.008, base.z + 0.018, lo_in, hi_in, true)
		_box_mm(b, "inox_bong", base.x - 0.010, base.y + 0.008, base.z - 0.010, base.x + 0.010, base.y + rail_h - 0.012, base.z + 0.010, lo_in, hi_in, false)


func _build_stair_flight_z(
	b: Builder,
	x0: float,
	x1: float,
	z_bot: float,
	z_top: float,
	y_bot: float,
	y_top: float,
	n_steps: int,
	waist_v: float = 0.18,
	curb_left: bool = true,
	curb_right: bool = true,
	foot_ext: float = 0.0,
	dark_under_ao: bool = false
) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	var dz := z_top - z_bot
	var dy := y_top - y_bot
	var dir_z := 1.0 if dz > 0.0 else -1.0
	var step_dz := dz / float(n_steps)
	var step_dy := dy / float(n_steps)

	var lo_waist := Color(0.90, 0.89, 0.88)
	var hi_waist := Color(0.98, 0.97, 0.96)
	var lo_soffit := Color(0.92, 0.91, 0.90)
	var hi_soffit := Color.WHITE
	var lo_curb := Color(0.93, 0.90, 0.89)

	if dark_under_ao:
		lo_soffit = Color(0.52, 0.51, 0.50)
		hi_soffit = Color(0.52, 0.51, 0.50)
		lo_waist = Color(0.52, 0.51, 0.50)
		hi_waist = Color(0.52, 0.51, 0.50)

	# 1. Bản bụng thang nghiêng sơn trắng kem sáng co_bac_trang_kem phía dưới + má bên tuong_kem (kín đặc 100%)
	var y_bt_lo := y_bot - waist_v
	var y_tp_lo := y_top - waist_v
	var n_soffit := Vector3(0.0, -absf(dz), dy * dir_z).normalized()
	_quad_auto(
		b, "co_bac_trang_kem",
		Vector3(lx, y_bt_lo, z_bot), Vector3(hx, y_bt_lo, z_bot),
		Vector3(hx, y_tp_lo, z_top), Vector3(lx, y_tp_lo, z_top),
		n_soffit, lo_soffit, hi_soffit
	)
	_quad_auto(
		b, "tuong_kem",
		Vector3(lx, y_bt_lo, z_bot), Vector3(lx, y_tp_lo, z_top),
		Vector3(lx, y_top, z_top), Vector3(lx, y_bot, z_bot),
		Vector3.LEFT, lo_waist, hi_waist
	)
	_quad_auto(
		b, "tuong_kem",
		Vector3(hx, y_bt_lo, z_bot), Vector3(hx, y_tp_lo, z_top),
		Vector3(hx, y_top, z_top), Vector3(hx, y_bot, z_bot),
		Vector3.RIGHT, lo_waist, hi_waist
	)
	_quad_auto(
		b, "co_bac_trang_kem",
		Vector3(lx, y_bt_lo, z_bot), Vector3(hx, y_bt_lo, z_bot),
		Vector3(hx, y_bot, z_bot), Vector3(lx, y_bot, z_bot),
		Vector3(0.0, 0.0, -dir_z), lo_soffit, hi_soffit
	)
	_quad_auto(
		b, "co_bac_trang_kem",
		Vector3(lx, y_tp_lo, z_top), Vector3(hx, y_tp_lo, z_top),
		Vector3(hx, y_top, z_top), Vector3(lx, y_top, z_top),
		Vector3(0.0, 0.0, dir_z), lo_soffit, hi_soffit
	)

	# 2. Gờ cạp chân lan can đặc 6 mặt cap_lan_can_hong_kem ấm đậm + bệ chân ngang tại đáy T1 (Góc 06 Action 1 & 2)
	var curb_h := 0.074
	var side_defs: Array = [[curb_left, lx - 0.01, lx + 0.09, lx, lx + 0.016], [curb_right, hx - 0.09, hx + 0.01, hx - 0.016, hx]]
	for sd: Array in side_defs:
		var has_c: bool = sd[0]
		if has_c:
			var cx0: float = sd[1]
			var cx1: float = sd[2]
			if foot_ext > 0.005:
				var z_toe0 := minf(z_bot - dir_z * (foot_ext + 0.045), z_bot - dir_z * foot_ext)
				var z_toe1 := maxf(z_bot - dir_z * (foot_ext + 0.045), z_bot - dir_z * foot_ext)
				_box_mm(b, "cap_lan_can_hong_kem", cx0, y_bot, z_toe0, cx1, y_bot + curb_h, z_toe1, lo_curb, Color.WHITE, true)
				_build_sloped_prism_z(
					b, "cap_lan_can_hong_kem",
					cx0, cx1,
					y_bot, y_bot - 0.04,
					y_bot + curb_h, y_bot + step_dy + curb_h,
					z_bot - dir_z * foot_ext, z_bot,
					lo_curb, Color.WHITE
				)
			_build_sloped_prism_z(
				b, "cap_lan_can_hong_kem",
				cx0, cx1,
				y_bot - 0.04, y_top - step_dy - 0.04,
				y_bot + step_dy + curb_h, y_top + curb_h,
				z_bot, z_top - step_dz,
				lo_curb, Color.WHITE
			)
			_box_mm(b, "cap_lan_can_hong_kem", cx0, y_top - 0.04, minf(z_top - step_dz, z_top), cx1, y_top + curb_h, maxf(z_top - step_dz, z_top), lo_curb, Color.WHITE, true)
		else:
			var sx0: float = sd[3]
			var sx1: float = sd[4]
			_build_sloped_prism_z(
				b, "len_chan_tuong",
				sx0, sx1,
				y_bot - 0.02, y_top - step_dy - 0.02,
				y_bot + step_dy + 0.10, y_top + 0.11,
				z_bot, z_top - step_dz,
				Color(0.88, 0.84, 0.80), Color.WHITE
			)
			_box_mm(b, "len_chan_tuong", sx0, y_top - 0.02, minf(z_top - step_dz, z_top), sx1, y_top + 0.11, maxf(z_top - step_dz, z_top), Color(0.88, 0.84, 0.80), Color.WHITE, false)

	# 3. Mặt bậc + cổ bậc + mũi bậc đá mài 3 dải (Viền vàng 17.5% - Đỏ sẫm 65.0% - Viền vàng 17.5%)
	var tx0 := (lx + 0.09) if curb_left else (lx + 0.016)
	var tx1 := (hx - 0.09) if curb_right else (hx - 0.016)
	var tw := tx1 - tx0
	var x_v1 := tx0 + 0.175 * tw
	var x_v2 := tx1 - 0.175 * tw
	var nos_dz := dir_z * 0.026
	var bands_x: Array = [[tx0, x_v1, "da_mai_vang"], [x_v1, x_v2, "da_mai_do"], [x_v2, tx1, "da_mai_vang"]]
	var div_xs: Array[float] = [x_v1, x_v2]

	for i in n_steps:
		var za := lerpf(z_bot, z_top, float(i) / float(n_steps))
		var zb := lerpf(z_bot, z_top, float(i + 1) / float(n_steps))
		var ya := lerpf(y_bot, y_top, float(i) / float(n_steps))
		var yb := lerpf(y_bot, y_top, float(i + 1) / float(n_steps))
		var y_ao_split := maxf(ya + 0.02, yb - 0.052)

		for bd: Array in bands_x:
			var bx_a: float = bd[0]
			var bx_b: float = bd[1]
			var b_mat: String = bd[2]
			var warm_red := (b_mat == "da_mai_do" or b_mat == "da_mai_do_min")
			var c_ao_lo := Color(0.78, 0.72, 0.67) if warm_red else Color(0.76, 0.73, 0.71)
			var c_ao_hi := Color(0.90, 0.84, 0.78) if warm_red else Color(0.88, 0.85, 0.83)
			var c_sh_lo := Color(0.54, 0.49, 0.45) if warm_red else Color(0.50, 0.47, 0.45)
			var c_sh_hi := Color(0.66, 0.60, 0.55) if warm_red else Color(0.62, 0.59, 0.57)
			var c_top_lo := Color(0.96, 0.90, 0.84) if warm_red else Color(0.96, 0.95, 0.93)
			var c_top_hi := Color(1.0, 0.94, 0.88) if warm_red else Color.WHITE
			var c_nos_lo := Color(0.96, 0.90, 0.84) if warm_red else Color(0.95, 0.93, 0.91)
			var c_nos_hi := Color(1.0, 0.94, 0.88) if warm_red else Color.WHITE
			var c_gr_lo := Color(0.78, 0.72, 0.67) if warm_red else Color(0.76, 0.73, 0.71)
			var c_gr_hi := Color(0.84, 0.78, 0.72) if warm_red else Color(0.82, 0.79, 0.77)
			# Cổ bậc đá mài cùng dải màu có dải bóng Contact AO đậm rõ dưới mũi bậc (IMG_5230 / IMG_5227)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, ya, za), Vector3(bx_b, ya, za),
				Vector3(bx_b, y_ao_split, za), Vector3(bx_a, y_ao_split, za),
				Vector3(0.0, 0.0, -dir_z), c_ao_lo, c_ao_hi
			)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, y_ao_split, za), Vector3(bx_b, y_ao_split, za),
				Vector3(bx_b, yb - 0.028, za), Vector3(bx_a, yb - 0.028, za),
				Vector3(0.0, 0.0, -dir_z), c_sh_lo, c_sh_hi
			)
			# Mặt bậc sáng rõ + gờ mũi bậc đua 2.6cm sáng nổi (bottom = true)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, yb, za), Vector3(bx_b, yb, za),
				Vector3(bx_b, yb, zb), Vector3(bx_a, yb, zb),
				Vector3.UP, c_top_lo, c_top_hi
			)
			_box_mm(b, b_mat, bx_a, yb - 0.028, minf(za - nos_dz, za), bx_b, yb, maxf(za - nos_dz, za), c_nos_lo, c_nos_hi, true)
			# 2 đường chỉ rãnh chống trượt mảnh chìm cùng chất liệu mỗi dải (KHÔNG cắt đứt biên vàng!)
			var g1_z0 := minf(za + dir_z * 0.010, za + dir_z * 0.015)
			var g1_z1 := maxf(za + dir_z * 0.010, za + dir_z * 0.015)
			var g2_z0 := minf(za + dir_z * 0.025, za + dir_z * 0.030)
			var g2_z1 := maxf(za + dir_z * 0.025, za + dir_z * 0.030)
			_box_mm(b, b_mat, bx_a + 0.006, yb, g1_z0, bx_b - 0.006, yb + 0.0008, g1_z1, c_gr_lo, c_gr_hi, false)
			_box_mm(b, b_mat, bx_a + 0.006, yb, g2_z0, bx_b - 0.006, yb + 0.0008, g2_z1, c_gr_lo, c_gr_hi, false)

		# 2 đường ron chỉ đồng mảnh 3.6mm dọc ranh giới Vàng - Đỏ (0% lóa vạch trắng)
		for x_div: float in div_xs:
			_box_mm(b, "ron_da_mai", x_div - 0.0018, yb, minf(za - nos_dz, zb), x_div + 0.0018, yb + 0.0008, maxf(za - nos_dz, zb), Color.WHITE, Color.WHITE, false)
			_box_mm(b, "ron_da_mai", x_div - 0.0018, ya, minf(za - dir_z * 0.0010, za), x_div + 0.0018, yb - 0.028, maxf(za - dir_z * 0.0010, za), Color(0.82, 0.80, 0.78), Color.WHITE, false)

		_tri_auto(b, "tuong_kem", Vector3(lx, ya, za), Vector3(lx, yb, za), Vector3(lx, yb, zb), Vector3.LEFT, lo_waist, hi_waist, hi_waist)
		_tri_auto(b, "tuong_kem", Vector3(hx, ya, za), Vector3(hx, yb, za), Vector3(hx, yb, zb), Vector3.RIGHT, lo_waist, hi_waist, hi_waist)


func _build_stair_flight_x(
	b: Builder,
	z0: float,
	z1: float,
	x_bot: float,
	x_top: float,
	y_bot: float,
	y_top: float,
	n_steps: int,
	waist_v: float = 0.18
) -> void:
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	var dx := x_top - x_bot
	var dy := y_top - y_bot
	var dir_x := 1.0 if dx > 0.0 else -1.0

	var lo_waist := Color(0.88, 0.89, 0.93)
	var hi_waist := Color(0.98, 0.99, 1.0)
	var lo_str := Color(0.90, 0.88, 0.87)

	# 1. Gầm nghiêng bản thang sơn trắng sáng cot_trang + má sườn seno_kem_hong (Góc 11)
	var y_bt_lo := y_bot - waist_v
	var y_tp_lo := y_top - waist_v
	var n_soffit := Vector3(dy * dir_x, -absf(dx), 0.0).normalized()
	_quad_auto(
		b, "cot_trang",
		Vector3(x_bot, y_bt_lo, lz), Vector3(x_bot, y_bt_lo, hz),
		Vector3(x_top, y_tp_lo, hz), Vector3(x_top, y_tp_lo, lz),
		n_soffit, lo_waist, hi_waist
	)
	_quad_auto(
		b, "seno_kem_hong",
		Vector3(x_bot, y_bt_lo, lz), Vector3(x_top, y_tp_lo, lz),
		Vector3(x_top, y_top, lz), Vector3(x_bot, y_bot, lz),
		Vector3.FORWARD, lo_str, Color.WHITE
	)
	_quad_auto(
		b, "seno_kem_hong",
		Vector3(x_bot, y_bt_lo, hz), Vector3(x_top, y_tp_lo, hz),
		Vector3(x_top, y_top, hz), Vector3(x_bot, y_bot, hz),
		Vector3.BACK, lo_str, Color.WHITE
	)
	_quad_auto(
		b, "cot_trang",
		Vector3(x_bot, y_bt_lo, lz), Vector3(x_bot, y_bt_lo, hz),
		Vector3(x_bot, y_bot, hz), Vector3(x_bot, y_bot, lz),
		Vector3(-dir_x, 0.0, 0.0), lo_waist, hi_waist
	)
	_quad_auto(
		b, "cot_trang",
		Vector3(x_top, y_tp_lo, lz), Vector3(x_top, y_tp_lo, hz),
		Vector3(x_top, y_top, hz), Vector3(x_top, y_top, lz),
		Vector3(dir_x, 0.0, 0.0), lo_waist, hi_waist
	)

	# 2. Mỗi bậc chia 3 dải đá mài mịn (da_mai_vang_min / da_mai_do_min) + tương phản AO 3 mặt bậc-mũi-cổ (Góc 11 Action 3)
	var bw := minf(0.25, 0.22 * (hz - lz))
	var z_d1 := lz + bw
	var z_d2 := hz - bw
	var bands_z: Array = [[lz, z_d1, "da_mai_vang_min"], [z_d1, z_d2, "da_mai_do_min"], [z_d2, hz, "da_mai_vang_min"]]
	var div_zs: Array[float] = [z_d1, z_d2]
	var nos_dx := dir_x * 0.024
	for i in n_steps:
		var xa := lerpf(x_bot, x_top, float(i) / float(n_steps))
		var xb := lerpf(x_bot, x_top, float(i + 1) / float(n_steps))
		var ya := lerpf(y_bot, y_top, float(i) / float(n_steps))
		var yb := lerpf(y_bot, y_top, float(i + 1) / float(n_steps))
		var y_ao_x := maxf(ya + 0.02, yb - 0.044)

		for bz: Array in bands_z:
			var za_b: float = bz[0]
			var zb_b: float = bz[1]
			var b_mat: String = bz[2]
			var warm := (b_mat == "da_mai_do_min" or b_mat == "da_mai_do")
			var c_co_lo := Color(0.57, 0.51, 0.47) if warm else Color(0.55, 0.52, 0.50)
			var c_co_hi := Color(0.67, 0.61, 0.56) if warm else Color(0.65, 0.62, 0.60)
			var c_ao_lo := Color(0.76, 0.70, 0.65) if warm else Color(0.74, 0.71, 0.69)
			var c_ao_hi := Color(0.86, 0.80, 0.75) if warm else Color(0.84, 0.81, 0.79)
			var c_top_lo := Color(0.96, 0.90, 0.84) if warm else Color(0.96, 0.95, 0.93)
			var c_top_hi := Color(1.0, 0.94, 0.88) if warm else Color.WHITE
			var c_nos_lo := Color(0.96, 0.90, 0.84) if warm else Color(0.98, 0.97, 0.95)
			var c_nos_hi := Color(1.0, 0.94, 0.88) if warm else Color.WHITE
			# Cổ bậc chia 2 vùng sáng/tối tạo bóng Contact AO sắc nét dưới mũi bậc
			_quad_auto(
				b, b_mat,
				Vector3(xa, ya, za_b), Vector3(xa, ya, zb_b),
				Vector3(xa, y_ao_x, zb_b), Vector3(xa, y_ao_x, za_b),
				Vector3(-dir_x, 0.0, 0.0), c_ao_lo, c_ao_hi
			)
			_quad_auto(
				b, b_mat,
				Vector3(xa, y_ao_x, za_b), Vector3(xa, y_ao_x, zb_b),
				Vector3(xa, yb - 0.026, zb_b), Vector3(xa, yb - 0.026, za_b),
				Vector3(-dir_x, 0.0, 0.0), c_co_lo, c_co_hi
			)
			# Mặt bậc đón sáng + gờ mũi bậc nhô 2.4cm (bottom = true)
			_quad_auto(
				b, b_mat,
				Vector3(xa, yb, za_b), Vector3(xa, yb, zb_b),
				Vector3(xb, yb, zb_b), Vector3(xb, yb, za_b),
				Vector3.UP, c_top_lo, c_top_hi
			)
			_box_mm(b, b_mat, minf(xa - nos_dx, xa), yb - 0.026, za_b, maxf(xa - nos_dx, xa), yb, zb_b, c_nos_lo, c_nos_hi, true)

		for z_dv: float in div_zs:
			_box_mm(b, "ron_da_mai", minf(xa - nos_dx, xb), yb, z_dv - 0.0018, maxf(xa - nos_dx, xb), yb + 0.0008, z_dv + 0.0018, Color.WHITE, Color.WHITE, false)
			_box_mm(b, "ron_da_mai", minf(xa - dir_x * 0.0010, xa), ya, z_dv - 0.0018, maxf(xa - dir_x * 0.0010, xa), yb - 0.026, z_dv + 0.0018, Color(0.82, 0.80, 0.78), Color.WHITE, false)

		_tri_auto(b, "seno_kem_hong", Vector3(xa, ya, lz), Vector3(xa, yb, lz), Vector3(xb, yb, lz), Vector3.FORWARD, lo_str, Color.WHITE, Color.WHITE)
		_tri_auto(b, "seno_kem_hong", Vector3(xa, ya, hz), Vector3(xa, yb, hz), Vector3(xb, yb, hz), Vector3.BACK, lo_str, Color.WHITE, Color.WHITE)


func _build_central_y_staircase(b: Builder, f: int, f_cnt: int, y_fl: float, h_floor: float) -> void:
	var y_mid := y_fl + 0.5 * h_floor
	var y_top := y_fl + h_floor
	var n_steps := 15
	var z_bot := -7.15
	var z_top := -12.25
	var step_dz := 5.10 / 15.0
	var step_dy := (0.5 * h_floor) / 15.0
	var curb_h := 0.074
	var rail_h := 0.86
	var step_picket := 0.125
	var lo_cb := Color(0.93, 0.90, 0.89)
	var lo_in := Color(0.76, 0.78, 0.81)
	var hi_in := Color(0.96, 0.97, 0.99)
	var lo_tm := Color(0.95, 0.94, 0.92)

	# 1. Vế giữa (đi lên hướng Bắc -Z): X in [-1.45 .. +1.45], Z: -7.15 -> -12.25, 15 bậc
	var center_foot := 0.13 if f == 0 else 0.0
	_build_stair_flight_z(b, -1.45, 1.45, z_bot, z_top, y_fl, y_mid, n_steps, 0.18, true, true, center_foot)

	# 2. Chiếu nghỉ giữa tầng [-3.174 .. +3.174], Z in [-14.42 .. -12.25]: bản bụng trắng kem sáng + phào khe + mặt đá mài vàng viền / đỏ sẫm lòng thảm
	if f == 0:
		_box_mm(b, "co_bac_trang_kem", -3.174, y_mid - 0.18, -14.42, -1.48, y_mid - 0.025, -12.25, Color(0.52, 0.51, 0.50), Color(0.52, 0.51, 0.50), true)
		_box_mm(b, "co_bac_trang_kem", -1.48, y_mid - 0.18, -14.42, 1.48, y_mid - 0.025, -12.25, Color(0.92, 0.91, 0.90), Color.WHITE, true)
		_box_mm(b, "co_bac_trang_kem", 1.48, y_mid - 0.18, -14.42, 3.174, y_mid - 0.025, -12.25, Color(0.52, 0.51, 0.50), Color(0.52, 0.51, 0.50), true)
	else:
		_box_mm(b, "co_bac_trang_kem", -3.174, y_mid - 0.18, -14.42, 3.174, y_mid - 0.025, -12.25, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.59, y_mid - 0.192, -12.25, -1.45, y_mid - 0.18, -12.21, Color(0.88, 0.90, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", 1.45, y_mid - 0.192, -12.25, 1.59, y_mid - 0.18, -12.21, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	var ly0 := y_mid - 0.025
	_box_mm(b, "da_mai_vang", -3.174, ly0, -14.42, 3.174, y_mid, -14.176, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -3.174, ly0, -14.176, -2.93, y_mid, -12.25, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", 2.93, ly0, -14.176, 3.174, y_mid, -12.25, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -2.93, ly0, -14.176, 2.93, y_mid, -13.996, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -2.93, ly0, -13.996, -2.75, y_mid, -12.43, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", 2.75, ly0, -13.996, 2.93, y_mid, -12.43, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -2.75, ly0, -12.43, 2.75, y_mid, -12.25, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_do", -2.75, ly0, -13.996, 2.75, y_mid, -12.43, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)

	var ry1 := y_mid + 0.0008
	_box_mm(b, "ron_da_mai", -2.93, y_mid, -14.1778, 2.93, ry1, -14.1742, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.9318, y_mid, -14.176, -2.9282, ry1, -12.25, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", 2.9282, y_mid, -14.176, 2.9318, ry1, -12.25, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.75, y_mid, -13.9978, 2.75, ry1, -13.9942, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.7518, y_mid, -13.996, -2.7482, ry1, -12.43, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", 2.7482, y_mid, -13.996, 2.7518, ry1, -12.43, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.75, y_mid, -12.4318, 2.75, ry1, -12.4282, Color.WHITE, Color.WHITE, false)
	var carpet_divs_x: Array[float] = [-1.375, 0.0, 1.375]
	for cx_d: float in carpet_divs_x:
		_box_mm(b, "ron_da_mai", cx_d - 0.0018, y_mid, -13.996, cx_d + 0.0018, ry1, -12.43, Color.WHITE, Color.WHITE, false)
	var carpet_divs_z: Array[float] = [-13.386, -12.908]
	for cz_d: float in carpet_divs_z:
		_box_mm(b, "ron_da_mai", -2.75, y_mid, cz_d - 0.0018, 2.75, ry1, cz_d + 0.0018, Color.WHITE, Color.WHITE, false)

	# 3. Hai vế tách đôi Tây & Đông (quay 180° đi lên hướng Nam +Z): Z: -12.25 -> -7.15, 15 bậc, rộng 1.584 m
	_build_stair_flight_z(b, -3.174, -1.59, z_top, z_bot, y_mid, y_top, n_steps, 0.18, false, true, 0.05, f == 0)
	_build_stair_flight_z(b, 1.59, 3.174, z_top, z_bot, y_mid, y_top, n_steps, 0.18, true, false, 0.05, f == 0)

	# 4. Gờ cạp hồng ngang cap_lan_can_hong_kem tại chiếu nghỉ & mép sàn tầng trên (bottom = true, 0% overlap)
	_box_mm(b, "cap_lan_can_hong_kem", -1.68, y_mid, -12.30, -1.36, y_mid + curb_h, -12.20, lo_cb, Color.WHITE, true)
	_box_mm(b, "cap_lan_can_hong_kem", 1.36, y_mid, -12.30, 1.68, y_mid + curb_h, -12.20, lo_cb, Color.WHITE, true)
	if f == f_cnt - 2:
		_box_mm(b, "cap_lan_can_hong_kem", -1.68, y_top, -7.15, 1.68, y_top + curb_h, -7.05, lo_cb, Color.WHITE, true)
	else:
		_box_mm(b, "cap_lan_can_hong_kem", -1.68, y_top, -7.15, -1.36, y_top + curb_h, -7.05, lo_cb, Color.WHITE, true)
		_box_mm(b, "cap_lan_can_hong_kem", 1.36, y_top, -7.15, 1.68, y_top + curb_h, -7.05, lo_cb, Color.WHITE, true)

	# 5. Lan can inox song đứng 100% (_build_inox_stair_railing_span) cho mọi tầng f == 0, 1 & thông tầng T3
	for x_c: float in [-1.405, 1.405]:
		if f == 0:
			_box_mm(b, "inox_thang_bong", x_c - 0.025, y_fl + curb_h, -7.045, x_c + 0.025, y_fl + curb_h + 0.010, -6.995, lo_in, hi_in, true)
			_build_inox_stair_railing_span(b, Vector3(x_c, y_fl + curb_h, -7.02), Vector3(x_c, y_fl + step_dy + curb_h, z_bot), rail_h, step_picket, false, true)
		else:
			var y_p0 := y_fl + curb_h
			var y_p1 := y_fl + step_dy + curb_h + rail_h
			_box_mm(b, "inox_thang_bong", x_c - 0.025, y_p0, -7.150, x_c + 0.025, y_p0 + 0.010, -7.100, lo_in, hi_in, true)
			_box_mm(b, "inox_thang_bong", x_c - 0.015, y_p0 + 0.010, -7.144, x_c + 0.015, y_p1 - 0.020, -7.106, lo_in, hi_in, false)
			_box_mm(b, "inox_thang_bong", x_c - 0.025, y_p1 - 0.022, -7.154, x_c + 0.025, y_p1 + 0.016, -7.096, lo_in, hi_in, true)
		_build_inox_stair_railing_span(b, Vector3(x_c, y_fl + step_dy + curb_h, z_bot), Vector3(x_c, y_mid + curb_h, z_top + step_dz), rail_h, step_picket, false, true)
		_build_inox_stair_railing_span(b, Vector3(x_c, y_mid + curb_h, z_top + step_dz), Vector3(x_c, y_mid + curb_h, z_top), rail_h, step_picket, false, true)

	_build_inox_stair_railing_span(b, Vector3(-1.635, y_mid + curb_h, z_top), Vector3(-1.405, y_mid + curb_h, z_top), rail_h, step_picket, false, false)
	_build_inox_stair_railing_span(b, Vector3(1.405, y_mid + curb_h, z_top), Vector3(1.635, y_mid + curb_h, z_top), rail_h, step_picket, false, false)

	for x_u: float in [-1.635, 1.635]:
		var yu_0 := y_mid + curb_h
		var yu_1 := y_mid + step_dy + curb_h + rail_h
		_box_mm(b, "inox_thang_bong", x_u - 0.025, yu_0, -12.275, x_u + 0.025, yu_0 + 0.010, -12.225, lo_in, hi_in, true)
		_box_mm(b, "inox_thang_bong", x_u - 0.015, yu_0 + 0.010, -12.265, x_u + 0.015, yu_1 - 0.020, -12.235, lo_in, hi_in, false)
		_box_mm(b, "inox_thang_bong", x_u - 0.025, yu_1 - 0.022, -12.275, x_u + 0.025, yu_1 + 0.016, -12.225, lo_in, hi_in, true)
		_build_inox_stair_railing_span(b, Vector3(x_u, y_mid + step_dy + curb_h, z_top), Vector3(x_u, y_top + curb_h, z_bot - step_dz), rail_h, step_picket, false, true)
		_build_inox_stair_railing_span(b, Vector3(x_u, y_top + curb_h, z_bot - step_dz), Vector3(x_u, y_top + curb_h, -7.10), rail_h, step_picket, false, false)

	if f == f_cnt - 2:
		_build_inox_stair_railing_span(b, Vector3(-1.635, y_top + curb_h, -7.10), Vector3(1.635, y_top + curb_h, -7.10), rail_h, step_picket, false, false)
		_box_mm(b, "lam_trang_sang", -3.174, y_top + 1.56, -7.75, -3.160, y_top + 1.80, -7.43, Color(0.90, 0.92, 0.95), Color.WHITE, true)
		_box_mm(b, "da_mai_do", -3.160, y_top + 1.585, -7.725, -3.152, y_top + 1.775, -7.455, Color.WHITE, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", -3.152, y_top + 1.655, -7.67, -3.146, y_top + 1.705, -7.51, Color.WHITE, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 3.160, y_top + 1.56, -7.75, 3.174, y_top + 1.80, -7.43, Color(0.90, 0.92, 0.95), Color.WHITE, true)
		_box_mm(b, "bang_cong_xanh", 3.152, y_top + 1.585, -7.725, 3.160, y_top + 1.775, -7.455, Color(0.88, 0.93, 1.0), Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 3.146, y_top + 1.655, -7.67, 3.152, y_top + 1.705, -7.51, Color.WHITE, Color.WHITE, true)
	else:
		_build_inox_stair_railing_span(b, Vector3(-1.635, y_top + curb_h, -7.10), Vector3(-1.405, y_top + curb_h, -7.10), rail_h, step_picket, false, false)
		_build_inox_stair_railing_span(b, Vector3(1.405, y_top + curb_h, -7.10), Vector3(1.635, y_top + curb_h, -7.10), rail_h, step_picket, false, false)

	if f == 1:
		# Hộp bảng điện T2 trên vách Tây (-X)
		_box_mm(b, "cot_trang", -3.174, y_fl + 1.63, -7.10, -3.124, y_fl + 2.17, -6.68, Color(0.84, 0.87, 0.92), Color.WHITE, true)
		_box_mm(b, "khung_nhom_bac_sang", -3.124, y_fl + 1.66, -7.07, -3.114, y_fl + 2.14, -6.71, Color(0.76, 0.80, 0.86), Color.WHITE, true)
		_box_mm(b, "khung_cua_xam", -3.114, y_fl + 1.84, -7.03, -3.106, y_fl + 1.94, -7.00, Color(0.45, 0.50, 0.56), Color.WHITE, true)
		_box_mm(b, "da_mai_do", -3.114, y_fl + 2.04, -6.80, -3.106, y_fl + 2.08, -6.76, Color.WHITE, Color.WHITE, true)
		# Hộp cầu dao trắng + nắp xanh dương + ống gen điện trên trụ Tây Tầng 3
		_box_mm(b, "cot_trang", -3.18, 8.70, -6.96, -3.11, 9.20, -6.66, Color(0.90, 0.92, 0.95), Color.WHITE, true)
		_box_mm(b, "nap_cau_dao_xanh", -3.18, 9.20, -6.96, -3.11, 9.26, -6.66, Color(0.62, 0.76, 0.94), Color.WHITE, true)
		_box_mm(b, "ong_pvc_trang", -3.175, 8.70, -6.66, -3.135, 9.26, -6.60, Color(0.94, 0.95, 0.96), Color.WHITE, true)
		# Bình sát khuẩn nhỏ trên trụ Đông Tầng 3
		_box_mm(b, "khoa_den_cua_xep", 3.12, 8.42, -6.83, 3.18, 8.44, -6.73, Color(0.55, 0.58, 0.62), Color.WHITE, true)
		_box_mm(b, "chai_sat_khuan", 3.135, 8.44, -6.80, 3.165, 8.56, -6.76, Color(0.86, 0.92, 0.96), Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 3.140, 8.56, -6.79, 3.160, 8.58, -6.77, Color(0.94, 0.96, 0.98), Color.WHITE, true)


func _build_north_stairwell_wall_and_openings(
	b: Builder,
	b_glass: Builder,
	f_cnt: int,
	h_plinth: float,
	h_floor: float,
	slab_h: float,
	y_top_all: float
) -> void:
	var y_ceil := y_top_all - slab_h # 10.430
	var y_l15 := h_plinth + 0.5 * h_floor # 2.15
	var y_l25 := h_plinth + 1.5 * h_floor # 5.55
	var lo_w := Color(0.92, 0.90, 0.87)
	var hi_w := Color(0.98, 0.97, 0.94)
	var lo_c := Color(0.88, 0.90, 0.94)
	var lo_sk := Color(0.88, 0.84, 0.80)

	# Lớp vữa sơn kem ấm nội suy màu theo Y toàn cục (h_plinth..y_ceil), T1 hạ AO xuống 0.52 tại |X| > 1.48 khuất sau cửa xếp
	var ao_t1 := Color(0.52, 0.51, 0.50)
	var z_skin_split := Z_N_ROOM_END - 0.30
	var y_f0_top := h_plinth + h_floor - slab_h
	_box_mm(b, "tuong_kem", -3.18, h_plinth, -14.42, -3.174, y_f0_top, Z_N_ROOM_END, ao_t1, ao_t1, false)
	_box_mm(b, "tuong_kem", 3.174, h_plinth, -14.42, 3.18, y_f0_top, Z_N_ROOM_END, ao_t1, ao_t1, false)
	_box_mm_ygrad(b, "tuong_kem", -3.18, y_f0_top, -14.42, -3.174, y_ceil, z_skin_split, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", 3.174, y_f0_top, -14.42, 3.18, y_ceil, z_skin_split, h_plinth, y_ceil, lo_w, hi_w, false)

	# Len chân tường sảnh T1 (|X| >= 1.55 > 1.48 -> ao_t1) & chiếu nghỉ giữa tầng L1.5, L2.5 + sảnh T2, T3
	_box_mm(b, "len_chan_tuong", -3.174, h_plinth, -14.42, -3.158, h_plinth + 0.11, Z_N_ROOM_END, ao_t1, ao_t1, false)
	_box_mm(b, "len_chan_tuong", 3.158, h_plinth, -14.42, 3.174, h_plinth + 0.11, Z_N_ROOM_END, ao_t1, ao_t1, false)
	_box_mm(b, "len_chan_tuong", -3.158, h_plinth, -14.42, -1.55, h_plinth + 0.11, -14.404, ao_t1, ao_t1, false)
	_box_mm(b, "len_chan_tuong", 1.55, h_plinth, -14.42, 3.158, h_plinth + 0.11, -14.404, ao_t1, ao_t1, false)
	for f_m in range(f_cnt - 1):
		var ym := h_plinth + (float(f_m) + 0.5) * h_floor
		_box_mm(b, "len_chan_tuong", -3.174, ym, -14.42, 3.174, ym + 0.11, -14.404, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", -3.174, ym, -14.404, -3.158, ym + 0.11, -12.25, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", 3.158, ym, -14.404, 3.174, ym + 0.11, -12.25, lo_sk, Color.WHITE, false)
	for f_u in range(1, f_cnt):
		var yu := h_plinth + float(f_u) * h_floor
		_box_mm(b, "len_chan_tuong", -3.174, yu, -7.15, -3.158, yu + 0.11, Z_N_ROOM_END, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", 3.158, yu, -7.15, 3.174, yu + 0.11, Z_N_ROOM_END, lo_sk, Color.WHITE, false)

	# --- A. TẦNG 1 & CỤM HẬU SẢNH BẮC (X in [-3.46..+3.46], Z in [-15.85..Z_MIN]) (Góc 07 item 5-6 & Góc 13 Action 3) ---
	var z_porch := -15.85
	var lo_st := Color(0.86, 0.87, 0.90)
	var lo_pk := Color(0.92, 0.89, 0.89)

	for sx_1: float in [-1.0, 1.0]:
		var xa_1 := minf(sx_1 * 3.38, sx_1 * 3.00)
		var xb_1 := maxf(sx_1 * 3.38, sx_1 * 3.00)
		_box_mm_ygrad(b, "tuong_kem", xa_1, h_plinth, Z_MIN, xb_1, 1.96, -14.56, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", xa_1, h_plinth, -14.56, xb_1, 1.96, -14.42, ao_t1, ao_t1, false)
		var xc_1 := minf(sx_1 * 3.00, sx_1 * 1.55)
		var xd_1 := maxf(sx_1 * 3.00, sx_1 * 1.55)
		_box_mm_ygrad(b, "tuong_kem", xc_1, h_plinth, Z_MIN, xd_1, 0.68, -14.56, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", xc_1, h_plinth, -14.56, xd_1, 0.68, -14.42, ao_t1, ao_t1, false)
		_box_mm(b, "cot_trang", xc_1, 0.68, -14.78, xd_1, 0.72, -14.38, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", minf(sx_1 * 1.55, sx_1 * 1.45), h_plinth, Z_MIN, maxf(sx_1 * 1.55, sx_1 * 1.45), 1.96, -14.42, lo_c, Color.WHITE, false)

		# Khung lưới song sắt trắng 7 cột x 6 hàng rỗng thoáng 100%
		var gx0 := minf(sx_1 * 3.00, sx_1 * 1.55)
		var gx1 := maxf(sx_1 * 3.00, sx_1 * 1.55)
		_box_mm(b, "lam_trang_sang", gx0, 0.72, -14.62, gx0 + 0.032, 1.96, -14.56, lo_c, Color.WHITE, false)
		_box_mm(b, "lam_trang_sang", gx1 - 0.032, 0.72, -14.62, gx1, 1.96, -14.56, lo_c, Color.WHITE, false)
		_box_mm(b, "lam_trang_sang", gx0, 0.72, -14.62, gx1, 0.752, -14.56, lo_c, Color.WHITE, false)
		_box_mm(b, "lam_trang_sang", gx0, 1.928, -14.62, gx1, 1.96, -14.56, lo_c, Color.WHITE, true)
		for gc in range(1, 7):
			var x_gc := lerpf(gx0 + 0.016, gx1 - 0.016, float(gc) / 7.0)
			_box_mm(b, "lam_trang_sang", x_gc - 0.010, 0.752, -14.605, x_gc + 0.010, 1.928, -14.575, lo_c, Color.WHITE, false)
		for gr in range(1, 6):
			var y_gr := lerpf(0.736, 1.944, float(gr) / 6.0)
			_box_mm(b, "lam_trang_sang", gx0 + 0.032, y_gr - 0.010, -14.605, gx1 - 0.032, y_gr + 0.010, -14.575, lo_c, Color.WHITE, true)

		# 1. Đế đá chẻ phẳng đồng cốt h_plinth = 0.45 + gờ vữa kem ấm quanh bệ hậu sảnh Bắc (0% giật bậc 0.28m cũ)
		_box_mm(b, "da_che_chan_tuong", minf(sx_1 * 3.12, sx_1 * 1.45), 0.048, -14.88, maxf(sx_1 * 3.12, sx_1 * 1.45), h_plinth - 0.022, Z_MIN, lo_st, Color.WHITE, false)
		_box_mm(b, "seno_kem_hong", minf(sx_1 * 3.12, sx_1 * 1.45), h_plinth - 0.022, -14.89, maxf(sx_1 * 3.12, sx_1 * 1.45), h_plinth + 0.012, Z_MIN, lo_pk, Color.WHITE, true)
		_box_mm(b, "da_che_chan_tuong", minf(sx_1 * 3.46, sx_1 * 3.12), 0.048, -15.47, maxf(sx_1 * 3.46, sx_1 * 3.12), h_plinth - 0.022, -14.83, lo_st, Color.WHITE, false)
		_box_mm(b, "seno_kem_hong", minf(sx_1 * 3.47, sx_1 * 3.11), h_plinth - 0.022, -15.47, maxf(sx_1 * 3.47, sx_1 * 3.11), h_plinth + 0.012, -14.83, lo_pk, Color.WHITE, true)
		_box_mm(b, "da_che_chan_tuong", minf(sx_1 * 3.48, sx_1 * 3.08), 0.048, z_porch, maxf(sx_1 * 3.48, sx_1 * 3.08), h_plinth - 0.022, -15.47, lo_st, Color.WHITE, false)
		_box_mm(b, "seno_kem_hong", minf(sx_1 * 3.49, sx_1 * 3.07), h_plinth - 0.022, z_porch - 0.01, maxf(sx_1 * 3.49, sx_1 * 3.07), h_plinth + 0.012, -15.47, lo_pk, Color.WHITE, true)

		# Trụ kẹp khung cửa xếp trong lòng sảnh + mái hắt vát dốc che mưa trên 2 ô song sắt 7x6 (IMG_5249)
		_box_mm(b, "cot_trang", minf(sx_1 * 1.68, sx_1 * 1.45), h_plinth + 0.012, -15.04, maxf(sx_1 * 1.68, sx_1 * 1.45), 2.42, Z_MIN, lo_c, Color.WHITE, false)
		var cx_can0 := minf(sx_1 * 3.12, sx_1 * 1.68)
		var cx_can1 := maxf(sx_1 * 3.12, sx_1 * 1.68)
		_build_sloped_prism_z(b, "cot_trang", cx_can0, cx_can1, 1.98, 2.16, 2.06, 2.24, -15.08, Z_MIN, lo_c, Color.WHITE)
		_build_sloped_prism_z(b, "seno_kem_hong", cx_can0, cx_can1, 2.06, 2.24, 2.14, 2.33, -15.10, Z_MIN, lo_pk, Color.WHITE)

		# 2. Hai trụ vuông trắng góc ngoài Bắc (|X| in [3.08..3.46], Z in [-15.85..-15.47], cao tới y = 3.22)
		var col_x0 := minf(sx_1 * 3.46, sx_1 * 3.08)
		var col_x1 := maxf(sx_1 * 3.46, sx_1 * 3.08)
		_box_mm(b, "cot_trang", col_x0, h_plinth + 0.012, z_porch, col_x1, 3.20, -15.47, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", col_x0 - 0.02, 3.12, z_porch - 0.02, col_x1 + 0.02, 3.20, -15.45, lo_c, Color.WHITE, true)

		# 3. Tường lửng tuong_kem cao 0.70m + bệ trắng + lưới hoa sắt 5x6 bịt 2 bên Tây & Đông hậu sảnh (Z in [-15.47..-14.83], Góc 07 Action 3 & Góc 13)
		var x_scr := sx_1 * 3.29
		_box_mm_ygrad(b, "tuong_kem", minf(sx_1 * 3.44, sx_1 * 3.14), h_plinth + 0.012, -15.47, maxf(sx_1 * 3.44, sx_1 * 3.14), 0.70, -14.83, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm(b, "cot_trang", minf(sx_1 * 3.46, sx_1 * 3.12), 0.70, -15.47, maxf(sx_1 * 3.46, sx_1 * 3.12), 0.735, -14.83, lo_c, Color.WHITE, true)
		_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.022, 0.735, -15.47, x_scr + 0.022, 0.768, -14.83, Color(0.76, 0.80, 0.85), Color.WHITE, false)
		_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.022, 2.948, -15.47, x_scr + 0.022, 2.98, -14.83, Color(0.76, 0.80, 0.85), Color.WHITE, true)
		_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.022, 0.768, -15.47, x_scr + 0.022, 2.948, -15.435, Color(0.76, 0.80, 0.85), Color.WHITE, false)
		_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.022, 0.768, -14.865, x_scr + 0.022, 2.948, -14.83, Color(0.76, 0.80, 0.85), Color.WHITE, false)
		for sv_i in range(1, 5):
			var sz_bar := lerpf(-15.45, -14.85, float(sv_i) / 5.0)
			_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.011, 0.768, sz_bar - 0.010, x_scr + 0.011, 2.948, sz_bar + 0.010, Color(0.76, 0.80, 0.85), Color.WHITE, false)
		for sh_i in range(1, 7):
			var sy_bar := lerpf(0.768, 2.948, float(sh_i) / 7.0)
			_box_mm(b, "khung_nhom_bac_sang", x_scr - 0.011, sy_bar - 0.009, -15.435, x_scr + 0.011, sy_bar + 0.009, -14.865, Color(0.76, 0.80, 0.85), Color.WHITE, true)

		# Dầm biên bên từ y = 2.98..3.30 nối liền vào tường má chéo hai bên hậu sảnh (để hở giếng trời giữa cho bông gió T2!)
		_box_mm(b, "cot_trang", minf(sx_1 * 3.46, sx_1 * 3.12), 2.98, -15.47, maxf(sx_1 * 3.46, sx_1 * 3.12), 3.30, -14.83, lo_c, Color.WHITE, true)
		_build_sloped_prism_z(
			b, "tuong_kem",
			minf(sx_1 * 3.44, sx_1 * 3.14), maxf(sx_1 * 3.44, sx_1 * 3.14),
			3.30, 3.30,
			3.34, 5.34,
			-15.80, -14.83,
			lo_w, hi_w
		)
		_build_sloped_prism_z(
			b, "cot_trang",
			minf(sx_1 * 3.48, sx_1 * 3.10), maxf(sx_1 * 3.48, sx_1 * 3.10),
			3.32, 5.32,
			3.38, 5.38,
			-15.86, -14.83,
			lo_c, Color.WHITE
		)
		_build_sloped_prism_z(
			b, "seno_kem_hong",
			minf(sx_1 * 3.49, sx_1 * 3.09), maxf(sx_1 * 3.49, sx_1 * 3.09),
			3.38, 5.38,
			3.45, 5.45,
			-15.88, -14.83,
			lo_pk, Color.WHITE
		)

	_box_mm_ygrad(b, "tuong_kem", -3.38, 1.96, Z_MIN, 3.38, y_l15, -14.56, h_plinth, y_ceil, lo_w, hi_w, true)
	_box_mm_ygrad(b, "tuong_kem", -1.48, 1.96, -14.56, 1.48, y_l15, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)
	_box_mm(b, "tuong_kem", -3.38, 1.96, -14.56, -1.48, y_l15, -14.42, ao_t1, ao_t1, true)
	_box_mm(b, "tuong_kem", 1.48, 1.96, -14.56, 3.38, y_l15, -14.42, ao_t1, ao_t1, true)
	_box_mm(b, "tuong_trang_cong", -1.68, 1.96, -15.04, 1.68, 2.42, Z_MIN, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.74, 2.42, -15.14, 1.74, 2.52, Z_MIN, lo_c, Color.WHITE, true)

	# 4. Trần sảnh Bắc che mưa T1 (y: 2.78..2.86) + dầm ngang cổng hậu sảnh + 1 bộ cửa xếp mạ kẽm sáng duy nhất mặt ngoài Z = -15.66 (IMG_5249)
	_box_mm(b, "cot_trang", -3.12, 2.78, -15.52, 3.12, 2.86, Z_MIN, Color(0.84, 0.86, 0.90), Color.WHITE, true)
	_box_mm(b, "tuong_trang_cong", -3.08, 2.78, -15.83, 3.08, 3.16, -15.50, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -3.08, 2.42, -15.81, 3.08, 2.54, -15.53, lo_c, Color.WHITE, true)
	_build_sloped_prism_z(b, "cot_trang", -3.50, 3.50, 3.14, 3.22, 3.21, 3.30, -15.92, -15.47, lo_c, Color.WHITE)
	_build_sloped_prism_z(b, "seno_kem_hong", -3.52, 3.52, 3.21, 3.30, 3.28, 3.37, -15.94, -15.47, lo_pk, Color.WHITE)

	# Ô thoáng song ngang trên lanh-tô cửa xếp hậu sảnh (y: 2.54..2.78)
	var lo_fg := Color(0.74, 0.78, 0.84)
	var hi_fg := Color(0.95, 0.97, 1.0)
	_box_mm(b, "khung_nhom_bac_sang", -3.06, 2.54, -15.69, 3.06, 2.78, -15.64, lo_fg, hi_fg, false)
	for tr_y: float in [2.62, 2.70]:
		_box_mm(b, "la_cua_xep_sang", -3.04, tr_y - 0.008, -15.695, 3.04, tr_y + 0.008, -15.635, lo_fg, Color.WHITE, true)

	# Bộ cửa sắt xếp kéo Đài Loan mạ kẽm sáng mặt tiền hậu sảnh Bắc (X: -3.06..+3.06, Y: 0.048..2.42, Z = -15.66)
	_box_mm(b, "thep_ma_kem", -3.08, 0.048, -15.70, 3.08, 0.086, -15.62, lo_fg, hi_fg, true)
	_box_mm(b, "thep_ma_kem", -3.08, 2.382, -15.70, 3.08, 2.42, -15.62, lo_fg, hi_fg, true)
	var n_rg := 42
	for i in range(n_rg + 1):
		if i == n_rg / 2:
			continue
		var rx := lerpf(-3.03, 3.03, float(i) / float(n_rg))
		var rzc := -15.66 + (0.011 if (i % 2 == 0) else -0.011)
		_box_mm(b, "la_cua_xep_sang", rx - 0.011, 0.086, rzc - 0.012, rx + 0.011, 2.382, rzc + 0.012, lo_fg, Color.WHITE, false)
	_box_mm(b, "la_cua_xep_sang", -0.038, 0.086, -15.68, -0.010, 2.382, -15.64, lo_fg, Color.WHITE, false)
	_box_mm(b, "la_cua_xep_sang", 0.010, 0.086, -15.68, 0.038, 2.382, -15.64, lo_fg, Color.WHITE, false)
	var rg_cw := 6.06 / float(n_rg)
	var rg_bh := 0.25
	var rg_ang := atan2(rg_bh, rg_cw)
	var rg_diag := sqrt(rg_cw * rg_cw + rg_bh * rg_bh)
	for rb_i in 5:
		var rby := 0.34 + float(rb_i) * 0.43
		for i in n_rg:
			var rxc := -3.03 + rg_cw * (float(i) + 0.5)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.BACK, rg_ang), Vector3(rxc, rby, -15.666)), Vector3(rg_diag, 0.012, 0.013), lo_fg, hi_fg, true)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.BACK, -rg_ang), Vector3(rxc, rby, -15.654)), Vector3(rg_diag, 0.012, 0.013), lo_fg, hi_fg, true)

	# --- B. CHIẾU NGHỈ 1.5 (y in [2.15 .. 5.55]): Bông gió gốm nâu đỏ sẫm 16x9 mở rộng X in [-2.05..+2.05] cao sát gầm dầm T2 + 2 cửa sổ hông |X| in [2.22..2.98] ---
	for sx_2: float in [-1.0, 1.0]:
		var wxo0 := minf(sx_2 * 3.38, sx_2 * 2.98)
		var wxo1 := maxf(sx_2 * 3.38, sx_2 * 2.98)
		_box_mm_ygrad(b, "tuong_kem", wxo0, y_l15, Z_MIN, wxo1, y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		var pxa := minf(sx_2 * 2.22, sx_2 * 2.085)
		var pxb := maxf(sx_2 * 2.22, sx_2 * 2.085)
		_box_mm_ygrad(b, "tuong_kem", pxa, y_l15, Z_MIN, pxb, y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		var wx0 := minf(sx_2 * 2.98, sx_2 * 2.22)
		var wx1 := maxf(sx_2 * 2.98, sx_2 * 2.22)
		_box_mm_ygrad(b, "tuong_kem", wx0, y_l15, Z_MIN, wx1, 2.915, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", wx0, 5.235, Z_MIN, wx1, y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)

		# Cửa sổ kính cao hai bên [±2.22 .. ±2.98, y: 2.915 .. 5.235] chia 2x4 phẳng hốc tường trong -14.42
		_box_mm(b, "cot_trang", wx0, 2.915, -14.76, wx1, 2.955, -14.42, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", wx0, 5.195, -14.76, wx1, 5.235, -14.42, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", wx0, 2.955, -14.76, wx0 + 0.040, 5.195, -14.42, lo_c, Color.WHITE, false)
		_box_mm(b, "cot_trang", wx1 - 0.040, 2.955, -14.76, wx1, 5.195, -14.42, lo_c, Color.WHITE, false)
		var lo_fr := Color(0.76, 0.80, 0.86)
		var hi_fr := Color(0.95, 0.97, 1.0)
		var fx0 := wx0 + 0.040
		var fx1 := wx1 - 0.040
		_box_mm(b, "khung_nhom_bac_sang", fx0, 2.955, -14.635, fx1, 2.997, -14.555, lo_fr, hi_fr, true)
		_box_mm(b, "khung_nhom_bac_sang", fx0, 5.153, -14.635, fx1, 5.195, -14.555, lo_fr, hi_fr, true)
		_box_mm(b, "khung_nhom_bac_sang", fx0, 2.997, -14.635, fx0 + 0.038, 5.153, -14.555, lo_fr, hi_fr, false)
		_box_mm(b, "khung_nhom_bac_sang", fx1 - 0.038, 2.997, -14.635, fx1, 5.153, -14.555, lo_fr, hi_fr, false)
		var wmx := 0.5 * (fx0 + fx1)
		_box_mm(b, "khung_nhom_bac_sang", wmx - 0.018, 2.997, -14.632, wmx + 0.018, 5.153, -14.558, lo_fr, hi_fr, false)
		for wr_i in range(1, 4):
			var wmy := lerpf(2.997, 5.153, float(wr_i) / 4.0)
			var hh_w := 0.020 if wr_i == 2 else 0.013
			_box_mm(b, "khung_nhom_bac_sang", fx0 + 0.038, wmy - hh_w, -14.628, fx1 - 0.038, wmy + hh_w, -14.562, lo_fr, hi_fr, true)
		_box_mm(b_glass, "kinh_lay_sang", fx0 + 0.015, 2.990, -14.605, fx1 - 0.015, 5.160, -14.585, Color.WHITE, Color.WHITE, false)

	_box_mm_ygrad(b, "tuong_kem", -2.085, y_l15, Z_MIN, 2.085, 2.915, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", -2.085, 5.235, Z_MIN, 2.085, y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)

	# Mảng gạch bông gió gốm nâu đỏ sẫm (#3b1e19..#6d3a30) rộng X in [-2.05..+2.05], cao sát gầm dầm T2 Y in [2.95..5.20] (16x9 ô rỗng xuyên sáng 100%)
	var lo_bg := Color(0.82, 0.78, 0.76)
	var hi_bg := Color(1.0, 0.96, 0.94)
	var lo_rev := Color(0.68, 0.64, 0.62)
	var hi_rev := Color(0.84, 0.80, 0.78)
	_box_mm(b, "cot_trang", -2.085, 2.915, -14.75, -2.050, 5.235, -14.42, lo_c, Color.WHITE, false)
	_box_mm(b, "cot_trang", 2.050, 2.915, -14.75, 2.085, 5.235, -14.42, lo_c, Color.WHITE, false)
	_box_mm(b, "cot_trang", -2.050, 2.915, -14.75, 2.050, 2.950, -14.42, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -2.050, 5.200, -14.75, 2.050, 5.235, -14.42, lo_c, Color.WHITE, true)
	_box_mm(b, "bong_gio_gom_nau_do", -2.05, 2.95, -14.665, 2.05, 2.975, -14.495, lo_rev, hi_rev, true)
	_box_mm(b, "bong_gio_gom_nau_do", -2.05, 5.175, -14.665, 2.05, 5.20, -14.495, lo_rev, hi_rev, true)
	_box_mm(b, "bong_gio_gom_nau_do", -2.05, 2.975, -14.665, -2.025, 5.175, -14.495, lo_rev, hi_rev, false)
	_box_mm(b, "bong_gio_gom_nau_do", 2.025, 2.975, -14.665, 2.05, 5.175, -14.495, lo_rev, hi_rev, false)
	var bz_x0 := -2.025
	var bz_x1 := 2.025
	var bz_y0 := 2.975
	var bz_y1 := 5.175
	var bz_cols := 16
	var bz_rows := 9
	for bc_i in range(1, bz_cols):
		var bcx := lerpf(bz_x0, bz_x1, float(bc_i) / float(bz_cols))
		_box_mm(b, "bong_gio_gom_nau_do", bcx - 0.012, bz_y0, -14.645, bcx + 0.012, bz_y1, -14.515, lo_bg, hi_bg, false)
	for br_i in range(1, bz_rows):
		var bry := lerpf(bz_y0, bz_y1, float(br_i) / float(bz_rows))
		_box_mm(b, "bong_gio_gom_nau_do", bz_x0, bry - 0.012, -14.640, bz_x1, bry + 0.012, -14.520, lo_bg, hi_bg, true)

	var cw_bz := (bz_x1 - bz_x0) / float(bz_cols)
	var ch_bz := (bz_y1 - bz_y0) / float(bz_rows)
	for bc_i in bz_cols:
		var cxm_p := bz_x0 + (float(bc_i) + 0.5) * cw_bz
		_box_mm(b, "bong_gio_gom_nau_do", cxm_p - 0.007, bz_y0, -14.605, cxm_p + 0.007, bz_y1, -14.555, lo_bg, hi_bg, false)
	for br_i in bz_rows:
		var cym_p := bz_y0 + (float(br_i) + 0.5) * ch_bz
		_box_mm(b, "bong_gio_gom_nau_do", bz_x0, cym_p - 0.007, -14.602, bz_x1, cym_p + 0.007, -14.558, lo_bg, hi_bg, true)

	for bc_i in bz_cols:
		var cxa := bz_x0 + float(bc_i) * cw_bz
		var cxb := cxa + cw_bz
		var cxm := 0.5 * (cxa + cxb)
		for br_i in bz_rows:
			var cya := bz_y0 + float(br_i) * ch_bz
			var cyb := cya + ch_bz
			var cym := 0.5 * (cya + cyb)
			_xy_stroke_3d(b, "bong_gio_gom_nau_do", cxa + 0.010, cym, cxm, cyb - 0.010, 0.020, -14.625, -14.535, lo_bg, hi_bg)
			_xy_stroke_3d(b, "bong_gio_gom_nau_do", cxm, cyb - 0.010, cxb - 0.010, cym, 0.020, -14.625, -14.535, lo_bg, hi_bg)
			_xy_stroke_3d(b, "bong_gio_gom_nau_do", cxb - 0.010, cym, cxm, cya + 0.010, 0.020, -14.625, -14.535, lo_bg, hi_bg)
			_xy_stroke_3d(b, "bong_gio_gom_nau_do", cxm, cya + 0.010, cxa + 0.010, cym, 0.020, -14.625, -14.535, lo_bg, hi_bg)

	# Gờ sê-nô chắn mưa ngoài T2 (đón khít đỉnh hai tường má chéo hậu sảnh tại y = 5.34..5.52)
	_box_mm(b, "cot_trang", -3.49, 5.34, -15.04, 3.49, 5.42, Z_MIN, lo_c, Color.WHITE, true)
	_box_mm(b, "seno_kem_hong", -3.50, 5.42, -15.06, 3.50, 5.52, Z_MIN, lo_pk, Color.WHITE, false)

	# --- C. TẦNG 3 (y in [5.55 .. 10.43]): Băng cửa sổ lớn 24 ô (6x4) X: ±1.86, Y: 6.82..9.36 + trần phẳng sáng & 1 đèn ốp tròn (IMG_5229) ---
	for sx_3: float in [-1.0, 1.0]:
		_box_mm_ygrad(b, "tuong_kem", minf(sx_3 * 3.38, sx_3 * 1.86), y_l25, Z_MIN, maxf(sx_3 * 3.38, sx_3 * 1.86), y_ceil, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_3 * 3.38, sx_3 * 1.86), y_ceil, Z_MIN, maxf(sx_3 * 3.38, sx_3 * 1.86), y_top_all, -14.70, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm(b, "cot_trang", minf(sx_3 * 3.46, sx_3 * 3.18), h_plinth, -14.83, maxf(sx_3 * 3.46, sx_3 * 3.18), y_top_all - 0.16, Z_MIN, lo_c, Color.WHITE, true)

	_box_mm_ygrad(b, "tuong_kem", -1.86, y_l25, Z_MIN, 1.86, 6.82, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", -1.86, 9.36, Z_MIN, 1.86, y_ceil, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)
	_box_mm_ygrad(b, "tuong_kem", -1.86, y_ceil, Z_MIN, 1.86, y_top_all, -14.70, h_plinth, y_ceil, lo_w, hi_w, false)

	# Cửa sổ 24 ô (6 cột x 4 hàng) [-1.86 .. +1.86, y: 6.82 .. 9.36] phẳng hốc tường trong -14.42 + khung nhôm bạc sáng
	_box_mm(b, "cot_trang", -1.86, 6.82, -14.77, 1.86, 6.87, -14.42, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.86, 9.31, -14.77, 1.86, 9.36, -14.42, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.86, 6.87, -14.77, -1.802, 9.31, -14.42, lo_c, Color.WHITE, false)
	_box_mm(b, "cot_trang", 1.802, 6.87, -14.77, 1.86, 9.31, -14.42, lo_c, Color.WHITE, false)

	var lo_f3 := Color(0.76, 0.80, 0.86)
	var hi_f3 := Color(0.95, 0.97, 1.0)
	_box_mm(b, "khung_nhom_bac_sang", -1.802, 6.87, -14.645, 1.802, 6.918, -14.535, lo_f3, hi_f3, true)
	_box_mm(b, "khung_nhom_bac_sang", -1.802, 9.262, -14.645, 1.802, 9.31, -14.535, lo_f3, hi_f3, true)
	_box_mm(b, "khung_nhom_bac_sang", -1.802, 6.918, -14.645, -1.752, 9.262, -14.535, lo_f3, hi_f3, false)
	_box_mm(b, "khung_nhom_bac_sang", 1.752, 6.918, -14.645, 1.802, 9.262, -14.535, lo_f3, hi_f3, false)
	for c24: int in range(1, 6):
		var x24 := lerpf(-1.752, 1.752, float(c24) / 6.0)
		var is_main_c := (c24 == 2 or c24 == 4)
		var hw24 := 0.026 if is_main_c else 0.016
		var zc_0 := -14.645 if is_main_c else -14.628
		var zc_1 := -14.535 if is_main_c else -14.552
		_box_mm(b, "khung_nhom_bac_sang", x24 - hw24, 6.918, zc_0, x24 + hw24, 9.262, zc_1, lo_f3, hi_f3, false)
	for r24: int in range(1, 4):
		var y24 := lerpf(6.918, 9.262, float(r24) / 4.0)
		var is_main_r := (r24 == 2)
		var hh24 := 0.026 if is_main_r else 0.014
		var zr_0 := -14.638 if is_main_r else -14.620
		var zr_1 := -14.542 if is_main_r else -14.560
		_box_mm(b, "khung_nhom_bac_sang", -1.752, y24 - hh24, zr_0, 1.752, y24 + hh24, zr_1, lo_f3, hi_f3, true)
	_box_mm(b_glass, "kinh_lay_sang", -1.752, 6.90, -14.598, 1.752, 9.28, -14.582, Color(0.72, 0.85, 0.96), Color(0.72, 0.85, 0.96), false)

	# Bảng khung trắng viền tiêu đề xanh trên vách Tây chiếu nghỉ 2.5 (X in [-3.174 .. -3.152], Y 6.52..7.30, Z -13.82..-12.82)
	var lo_plq := Color(0.88, 0.90, 0.94)
	var hi_plq := Color.WHITE
	_box_mm(b, "lam_trang_sang", -3.174, 7.26, -13.82, -3.152, 7.30, -12.82, lo_plq, hi_plq, true)
	_box_mm(b, "lam_trang_sang", -3.174, 6.52, -13.82, -3.152, 6.56, -12.82, lo_plq, hi_plq, true)
	_box_mm(b, "lam_trang_sang", -3.174, 6.56, -13.82, -3.152, 7.26, -13.78, lo_plq, hi_plq, true)
	_box_mm(b, "lam_trang_sang", -3.174, 6.56, -12.86, -3.152, 7.26, -12.82, lo_plq, hi_plq, true)
	_box_mm(b, "cot_trang", -3.174, 6.56, -13.78, -3.158, 7.26, -12.86, lo_c, Color.WHITE, true)
	_box_mm(b, "nap_cau_dao_xanh", -3.158, 7.15, -13.78, -3.150, 7.26, -12.86, Color(0.86, 0.92, 1.0), Color.WHITE, true)

	# Hệ dầm trần giao chữ T: dầm ngang chính Z [-7.15..-6.73] + dầm biên Bắc + 2 sống biên dọc + dầm dọc trục giữa + 1 đèn ốp tròn
	var lo_bm := Color(0.84, 0.87, 0.93)
	_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.48, -7.15, 3.174, y_ceil, -6.73, lo_bm, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.30, -14.42, 3.174, y_ceil, -14.12, lo_bm, Color.WHITE, true)
	var z_spans_ceil: Array = [[-14.12, -7.15], [-6.73, -3.94]]
	for zsp: Array in z_spans_ceil:
		var za_c: float = zsp[0]
		var zb_c: float = zsp[1]
		_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.27, za_c, -2.98, y_ceil, zb_c, lo_bm, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 2.98, y_ceil - 0.27, za_c, 3.174, y_ceil, zb_c, lo_bm, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", -0.15, y_ceil - 0.34, za_c, 0.15, y_ceil, zb_c, lo_bm, Color.WHITE, true)
	_build_round_ceiling_light(b, 0.0, y_ceil - 0.34, -10.80, 0.16, 0.12)


func _build_outer_stairwell_liners(
	b: Builder,
	f_cnt: int,
	h_plinth: float,
	h_floor: float,
	slab_h: float,
	y_top_all: float
) -> void:
	# Nội thất 2 buồng thang SW & SE: tường sơn vôi kem vàng ấm tuong_thang_ram, cụm 3 cửa sổ lấy sáng T1.5, trần trắng cot_trang (Góc 11 & Góc 12)
	var y_ceil0 := y_top_all - slab_h - 0.02
	var y_ceil1 := y_top_all - slab_h
	var c_in := Color.WHITE
	var lo_tr := Color(0.86, 0.87, 0.91)
	var lo_sk := Color(0.90, 0.86, 0.84)
	var lo_ir := Color(0.76, 0.80, 0.86)

	for side: float in [-1.0, 1.0]:
		var x_in_wall := (X_W_ROOM_END - 0.30) if side < 0.0 else (X_E_ROOM_START + 0.30)
		var x_out_in := (X_MIN + 0.40) if side < 0.0 else (X_MAX - 0.40)
		var xl := minf(x_in_wall, x_out_in)
		var xh := maxf(x_in_wall, x_out_in)

		# Mặt trong tường Bắc (Z = 10.68..10.70) & mặt trong đầu hồi Nam (Z = 14.33..14.35)
		_box_mm(b, "tuong_thang_ram", xl, h_plinth, 10.68, xh, y_ceil1, 10.70, c_in, c_in, false)
		_box_mm(b, "tuong_thang_ram", xl, h_plinth, 14.33, xh, y_ceil1, 14.35, c_in, c_in, false)

		# Trần đỉnh buồng thang sơn trắng sáng cot_trang (bottom = true)
		_box_mm(b, "cot_trang", xl, y_ceil0, 10.70, xh, y_ceil1, 14.33, lo_tr, Color.WHITE, true)

		# Mặt trong tường hành lang nhô +0.015u VÀO TRONG lòng buồng thang (0% Z-fighting)
		var x_cl_in := x_in_wall + side * 0.015
		var x_cl0 := minf(x_in_wall, x_cl_in)
		var x_cl1 := maxf(x_in_wall, x_cl_in)
		_box_mm(b, "tuong_thang_ram", x_cl0, h_plinth, 10.70, x_cl1, y_ceil1, 11.15, c_in, c_in, false)
		_box_mm(b, "tuong_thang_ram", x_cl0, h_plinth, 13.80, x_cl1, y_ceil1, 14.33, c_in, c_in, false)
		for f in f_cnt:
			var yf0 := h_plinth + float(f) * h_floor
			var yf1 := yf0 + h_floor - slab_h
			if yf1 > yf0 + 2.52:
				_box_mm(b, "tuong_thang_ram", x_cl0, yf0 + 2.52, 11.15, x_cl1, yf1, 13.80, c_in, c_in, true)
			if f >= 1:
				# Dầm trắng bo mép sàn thông tầng Tầng 2 & 3 tại |X| in [20.32 .. 20.50]
				_box_mm(b, "cot_trang", minf(side * 20.32, side * 20.50), yf0 - slab_h - 0.14, 10.70, maxf(side * 20.32, side * 20.50), yf0 - slab_h, 14.33, lo_tr, Color.WHITE, true)

		# Vách lưng phía ngoài (|X| ≈ 25.52..25.55):
		# - Dưới chiếu nghỉ T1.5 (Y in [0.45..2.15]): mở thông cổng sắt xếp Z in [11.05..13.85] lấy nắng gầm thang
		# - Trên chiếu nghỉ T1.5 (Y in [2.15..4.83]): bịt tường đặc che ngọn cổng T1 + mở cụm 3 cửa sổ lấy sáng hoa sắt hình thoi/bát giác (Góc 11 Action 4)
		var y_mid1 := h_plinth + 0.5 * h_floor # 2.15
		var y_f1_top := h_plinth + h_floor # 3.85
		var y_sill2 := y_f1_top + 1.02 # 4.87
		var x_ol_in := x_out_in - side * 0.030 # ±25.520
		var x_ol_mid := x_out_in - side * 0.005 # ±25.545
		var x_ol0 := minf(x_ol_in, x_ol_mid)
		var x_ol1 := maxf(x_ol_in, x_ol_mid)

		# Hai má tường T1 dưới chiếu nghỉ T1.5
		_box_mm(b, "tuong_thang_ram", x_ol0, h_plinth, 10.70, x_ol1, y_mid1, 11.05, c_in, c_in, false)
		_box_mm(b, "tuong_thang_ram", x_ol0, h_plinth, 13.85, x_ol1, y_mid1, 14.33, c_in, c_in, false)

		# Vách râm lùi sâu 0.32m sau phần trên cửa xếp T1 (Y: 2.15..3.03) tạo chiều sâu cầu thang tự nhiên thay vì mảng đen đặc (Góc 12 Action 2)
		var x_sh_a := minf(x_out_in - side * 0.34, x_out_in - side * 0.31)
		var x_sh_b := maxf(x_out_in - side * 0.34, x_out_in - side * 0.31)
		_box_mm(b, "nen_sau_cua_xep", x_sh_a, y_mid1, 11.05, x_sh_b, h_plinth + 2.58, 13.85, Color(0.72, 0.70, 0.68), Color(0.90, 0.88, 0.86), false)

		if f_cnt >= 2:
			var wy0 := 3.34
			var wy1 := 4.36
			# Tường đặc dưới cửa sổ T1.5 (Y: 2.15 .. 3.34)
			_box_mm(b, "tuong_thang_ram", x_ol0, y_mid1, 10.70, x_ol1, wy0, 14.33, c_in, c_in, true)
			# 4 trụ tường ngăn giữa 3 khoang cửa sổ lấy sáng (Y: 3.34 .. 4.36, 0% chồng lên kính sáng!)
			_box_mm(b, "tuong_thang_ram", x_ol0, wy0, 10.70, x_ol1, wy1, 10.82, c_in, c_in, false)
			_box_mm(b, "tuong_thang_ram", x_ol0, wy0, 11.40, x_ol1, wy1, 11.56, c_in, c_in, false)
			_box_mm(b, "tuong_thang_ram", x_ol0, wy0, 13.48, x_ol1, wy1, 13.64, c_in, c_in, false)
			_box_mm(b, "tuong_thang_ram", x_ol0, wy0, 14.22, x_ol1, wy1, 14.33, c_in, c_in, false)
			# Tường trên cửa sổ tới bệ bông gió T2 (Y: 4.36 .. 4.83) + gờ bệ trắng + trụ biên Nam tới trần
			_box_mm(b, "tuong_thang_ram", x_ol0, wy1, 10.70, x_ol1, y_sill2 - 0.04, 14.28, c_in, c_in, true)
			_box_mm(b, "cot_trang", minf(x_out_in, x_out_in - side * 0.048), y_sill2 - 0.04, 10.70, maxf(x_out_in, x_out_in - side * 0.048), y_sill2, 14.28, lo_tr, Color.WHITE, true)
			_box_mm(b, "tuong_thang_ram", x_ol0, wy1, 14.28, x_ol1, y_ceil1, 14.33, c_in, c_in, false)

			# Cụm 3 ô cửa sổ lấy sáng chiếu nghỉ T1.5 (a443cd2602_s018): 2 ô biên song ngang + 1 ô đôi giữa hoa sắt thoi/bát giác
			var x_gl0 := minf(x_out_in - side * 0.014, x_ol_mid)
			var x_gl1 := maxf(x_out_in - side * 0.014, x_ol_mid)
			var x_tr0 := minf(x_out_in - side * 0.056, x_out_in - side * 0.015)
			var x_tr1 := maxf(x_out_in - side * 0.056, x_out_in - side * 0.015)
			var x_ir0 := minf(x_out_in - side * 0.042, x_out_in - side * 0.022)
			var x_ir1 := maxf(x_out_in - side * 0.042, x_out_in - side * 0.022)
			var x_irm := 0.5 * (x_ir0 + x_ir1)
			var ir_w := x_ir1 - x_ir0

			var side_bays_z: Array = [[10.82, 11.40], [13.64, 14.22]]
			for sbz: Array in side_bays_z:
				var bz0: float = sbz[0]
				var bz1: float = sbz[1]
				var bzm := 0.5 * (bz0 + bz1)
				_box_mm(b, "kinh_sang_thang", x_gl0, wy0 + 0.025, bz0 + 0.025, x_gl1, wy1 - 0.025, bz1 - 0.025, Color.WHITE, Color.WHITE, false)
				_box_mm(b, "cot_trang", x_tr0, wy0 - 0.015, bz0 - 0.02, x_tr1, wy0 + 0.025, bz1 + 0.02, lo_tr, Color.WHITE, true)
				_box_mm(b, "cot_trang", x_tr0, wy1 - 0.025, bz0, x_tr1, wy1, bz1, lo_tr, Color.WHITE, true)
				_box_mm(b, "cot_trang", x_tr0, wy0 + 0.025, bz0, x_tr1, wy1 - 0.025, bz0 + 0.025, lo_tr, Color.WHITE, false)
				_box_mm(b, "cot_trang", x_tr0, wy0 + 0.025, bz1 - 0.025, x_tr1, wy1 - 0.025, bz1, lo_tr, Color.WHITE, false)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.025, bz0 + 0.025, x_ir1, wy0 + 0.048, bz1 - 0.025, lo_ir, Color.WHITE, true)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, wy1 - 0.048, bz0 + 0.025, x_ir1, wy1 - 0.025, bz1 - 0.025, lo_ir, Color.WHITE, true)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.048, bz0 + 0.025, x_ir1, wy1 - 0.048, bz0 + 0.048, lo_ir, Color.WHITE, false)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.048, bz1 - 0.048, x_ir1, wy1 - 0.048, bz1 - 0.025, lo_ir, Color.WHITE, false)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.048, bzm - 0.008, x_ir1, wy1 - 0.048, bzm + 0.008, lo_ir, Color.WHITE, false)
				for hs_i in range(1, 6):
					var hy_s := lerpf(wy0 + 0.048, wy1 - 0.048, float(hs_i) / 6.0)
					_box_mm(b, "khung_sat_cua_xep", x_ir0, hy_s - 0.007, bz0 + 0.048, x_ir1, hy_s + 0.007, bz1 - 0.048, lo_ir, Color.WHITE, true)

			# Ô cửa đôi chính giữa [11.56 .. 13.48] với đố giữa 12.52 & hoa sắt chéo bát giác/hình thoi
			var cz0 := 11.56
			var cz1 := 13.48
			var czm := 12.52
			_box_mm(b, "kinh_sang_thang", x_gl0, wy0 + 0.025, cz0 + 0.025, x_gl1, wy1 - 0.025, cz1 - 0.025, Color.WHITE, Color.WHITE, false)
			_box_mm(b, "cot_trang", x_tr0, wy0 - 0.015, cz0 - 0.02, x_tr1, wy0 + 0.025, cz1 + 0.02, lo_tr, Color.WHITE, true)
			_box_mm(b, "cot_trang", x_tr0, wy1 - 0.025, cz0, x_tr1, wy1, cz1, lo_tr, Color.WHITE, true)
			_box_mm(b, "cot_trang", x_tr0, wy0 + 0.025, cz0, x_tr1, wy1 - 0.025, cz0 + 0.025, lo_tr, Color.WHITE, false)
			_box_mm(b, "cot_trang", x_tr0, wy0 + 0.025, cz1 - 0.025, x_tr1, wy1 - 0.025, cz1, lo_tr, Color.WHITE, false)
			_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.025, cz0 + 0.025, x_ir1, wy0 + 0.050, cz1 - 0.025, lo_ir, Color.WHITE, true)
			_box_mm(b, "khung_sat_cua_xep", x_ir0, wy1 - 0.050, cz0 + 0.025, x_ir1, wy1 - 0.025, cz1 - 0.025, lo_ir, Color.WHITE, true)
			_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.050, cz0 + 0.025, x_ir1, wy1 - 0.050, cz0 + 0.050, lo_ir, Color.WHITE, false)
			_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.050, cz1 - 0.050, x_ir1, wy1 - 0.050, cz1 - 0.025, lo_ir, Color.WHITE, false)
			_box_mm(b, "khung_sat_cua_xep", x_ir0, wy0 + 0.050, czm - 0.018, x_ir1, wy1 - 0.050, czm + 0.018, lo_ir, Color.WHITE, false)

			var center_halves_z: Array = [[cz0 + 0.050, czm - 0.018], [czm + 0.018, cz1 - 0.050]]
			for chz: Array in center_halves_z:
				var hz0: float = chz[0]
				var hz1: float = chz[1]
				var hzm := 0.5 * (hz0 + hz1)
				var hy0 := wy0 + 0.050
				var hy1 := wy1 - 0.050
				var hym := 0.5 * (hy0 + hy1)
				for cv_i in range(1, 4):
					var vz_c := lerpf(hz0, hz1, float(cv_i) / 4.0)
					_box_mm(b, "khung_sat_cua_xep", x_ir0, hy0, vz_c - 0.007, x_ir1, hy1, vz_c + 0.007, lo_ir, Color.WHITE, false)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, hy0 + 0.22, hz0, x_ir1, hy0 + 0.234, hz1, lo_ir, Color.WHITE, true)
				_box_mm(b, "khung_sat_cua_xep", x_ir0, hy1 - 0.234, hz0, x_ir1, hy1 - 0.22, hz1, lo_ir, Color.WHITE, true)
				# 4 thanh sắt chéo tạo khung hình thoi / bát giác đặc trưng giữa ô cửa
				_beam_between(b, "khung_sat_cua_xep", Vector3(x_irm, hym, hz0 + 0.04), Vector3(x_irm, hy1 - 0.04, hzm), ir_w * 0.85, 0.016, lo_ir, Color.WHITE, true)
				_beam_between(b, "khung_sat_cua_xep", Vector3(x_irm, hy1 - 0.04, hzm), Vector3(x_irm, hym, hz1 - 0.04), ir_w * 0.85, 0.016, lo_ir, Color.WHITE, true)
				_beam_between(b, "khung_sat_cua_xep", Vector3(x_irm, hym, hz1 - 0.04), Vector3(x_irm, hy0 + 0.04, hzm), ir_w * 0.85, 0.016, lo_ir, Color.WHITE, true)
				_beam_between(b, "khung_sat_cua_xep", Vector3(x_irm, hy0 + 0.04, hzm), Vector3(x_irm, hym, hz0 + 0.04), ir_w * 0.85, 0.016, lo_ir, Color.WHITE, true)

		# Len chân tường nâu đỏ Tầng 1 & Sảnh Tầng 2-3 (dày 0.016u nổi khỏi mặt liner, 0% chồng mặt)
		var x_sk_in0 := minf(x_cl_in, x_cl_in + side * 0.016)
		var x_sk_in1 := maxf(x_cl_in, x_cl_in + side * 0.016)
		var x_sk_out0 := minf(x_ol_in, x_ol_in - side * 0.016)
		var x_sk_out1 := maxf(x_ol_in, x_ol_in - side * 0.016)
		_box_mm(b, "len_tuong_nau_do", minf(x_cl_in, side * 20.50), h_plinth, 10.70, maxf(x_cl_in, side * 20.50), h_plinth + 0.11, 10.716, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", minf(x_cl_in, x_ol_in), h_plinth, 14.314, maxf(x_cl_in, x_ol_in), h_plinth + 0.11, 14.33, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", x_sk_in0, h_plinth, 10.716, x_sk_in1, h_plinth + 0.11, 11.15, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", x_sk_in0, h_plinth, 13.80, x_sk_in1, h_plinth + 0.11, 14.314, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", x_sk_out0, h_plinth, 10.716, x_sk_out1, h_plinth + 0.11, 11.05, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", x_sk_out0, h_plinth, 13.85, x_sk_out1, h_plinth + 0.11, 14.314, lo_sk, Color.WHITE, false)

		for f_s in range(1, f_cnt):
			var yfs := h_plinth + float(f_s) * h_floor
			var c_sk_be := Color(0.96, 0.95, 0.93)
			_box_mm(b, "gach_len_tuong_be", minf(x_cl_in, side * 20.50), yfs, 10.70, maxf(x_cl_in, side * 20.50), yfs + 0.11, 10.716, c_sk_be, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong_be", minf(x_cl_in, side * 20.50), yfs, 14.314, maxf(x_cl_in, side * 20.50), yfs + 0.11, 14.33, c_sk_be, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong_be", x_sk_in0, yfs, 10.716, x_sk_in1, yfs + 0.11, 11.15, c_sk_be, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong_be", x_sk_in0, yfs, 13.80, x_sk_in1, yfs + 0.11, 14.314, c_sk_be, Color.WHITE, false)


func _build_inox_stair_railing_span(
	b: Builder,
	p0: Vector3,
	p1: Vector3,
	rail_h: float,
	post_step: float,
	post_start: bool = true,
	post_end: bool = true
) -> void:
	var lo_in := Color(0.76, 0.78, 0.81)
	var hi_in := Color(0.96, 0.97, 0.99)
	var y_sub := rail_h - 0.11
	var y_lo := 0.06

	# Lan can inox ánh kim bạc: ống tay vịn đỉnh + 1 thanh phụ sát dưới + 1 thanh đáy trên gờ cạp hồng (bỏ thanh ngang giữa)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, rail_h, 0.0), p1 + Vector3(0.0, rail_h, 0.0), 0.032, 0.026, lo_in, hi_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, y_sub, 0.0), p1 + Vector3(0.0, y_sub, 0.0), 0.016, 0.016, lo_in, hi_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, y_lo, 0.0), p1 + Vector3(0.0, y_lo, 0.0), 0.014, 0.014, lo_in, hi_in, true)

	if post_start:
		var e0 := p0 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "inox_thang_bong", e0.x - 0.019, e0.y - 0.016, e0.z - 0.019, e0.x + 0.019, e0.y + 0.016, e0.z + 0.019, lo_in, hi_in, true)
	if post_end:
		var e1 := p1 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "inox_thang_bong", e1.x - 0.019, e1.y - 0.016, e1.z - 0.019, e1.x + 0.019, e1.y + 0.016, e1.z + 0.019, lo_in, hi_in, true)

	var flat_len := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n_posts := maxi(1, int(roundf(flat_len / maxf(0.10, post_step))))
	for i: int in range(n_posts + 1):
		if i == 0 and not post_start:
			continue
		if i == n_posts and not post_end:
			continue
		var t := float(i) / float(n_posts)
		var base := p0.lerp(p1, t)
		var is_major := (i == 0 or i == n_posts or (i % 5 == 0))
		if is_major:
			_box_mm(b, "inox_thang_bong", base.x - 0.020, base.y, base.z - 0.020, base.x + 0.020, base.y + 0.010, base.z + 0.020, lo_in, hi_in, true)
			_box_mm(b, "inox_thang_bong", base.x - 0.013, base.y + 0.010, base.z - 0.013, base.x + 0.013, base.y + rail_h - 0.014, base.z + 0.013, lo_in, hi_in, false)
		else:
			_box_mm(b, "inox_thang_bong", base.x - 0.006, base.y + y_lo, base.z - 0.006, base.x + 0.006, base.y + y_sub, base.z + 0.006, lo_in, hi_in, false)


func _build_dark_grey_railing_span(
	b: Builder,
	p0: Vector3,
	p1: Vector3,
	rail_h: float,
	post_step: float,
	post_start: bool = true,
	post_end: bool = true
) -> void:
	var lo_dg := Color(0.68, 0.72, 0.78)
	var hi_dg := Color(0.92, 0.95, 1.0)
	var y_sub := rail_h - 0.11
	var y_lo := 0.075

	_beam_between(b, "khung_cua_xam", p0 + Vector3(0.0, rail_h, 0.0), p1 + Vector3(0.0, rail_h, 0.0), 0.036, 0.024, lo_dg, hi_dg, true)
	_beam_between(b, "khung_cua_xam", p0 + Vector3(0.0, y_sub, 0.0), p1 + Vector3(0.0, y_sub, 0.0), 0.016, 0.016, lo_dg, hi_dg, true)
	_beam_between(b, "khung_cua_xam", p0 + Vector3(0.0, y_lo, 0.0), p1 + Vector3(0.0, y_lo, 0.0), 0.016, 0.016, lo_dg, hi_dg, true)

	if post_start:
		var e0 := p0 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "khung_cua_xam", e0.x - 0.020, e0.y - 0.015, e0.z - 0.020, e0.x + 0.020, e0.y + 0.015, e0.z + 0.020, lo_dg, hi_dg, true)
	if post_end:
		var e1 := p1 + Vector3(0.0, rail_h, 0.0)
		_box_mm(b, "khung_cua_xam", e1.x - 0.020, e1.y - 0.015, e1.z - 0.020, e1.x + 0.020, e1.y + 0.015, e1.z + 0.020, lo_dg, hi_dg, true)

	var flat_len := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n_posts := maxi(1, int(roundf(flat_len / maxf(0.10, post_step))))
	for i in range(n_posts + 1):
		if i == 0 and not post_start:
			continue
		if i == n_posts and not post_end:
			continue
		var t := float(i) / float(n_posts)
		var base := p0.lerp(p1, t)
		var is_major := (i == 0 or i == n_posts or (i % 5 == 0))
		if is_major:
			_box_mm(b, "khung_cua_xam", base.x - 0.020, base.y, base.z - 0.020, base.x + 0.020, base.y + 0.010, base.z + 0.020, lo_dg, hi_dg, true)
			_box_mm(b, "khung_cua_xam", base.x - 0.014, base.y + 0.010, base.z - 0.014, base.x + 0.014, base.y + rail_h - 0.012, base.z + 0.014, lo_dg, hi_dg, false)
		else:
			_box_mm(b, "khung_cua_xam", base.x - 0.0065, base.y, base.z - 0.0065, base.x + 0.0065, base.y + y_sub, base.z + 0.0065, lo_dg, hi_dg, false)


func _build_outer_end_staircases(b: Builder, f: int, f_cnt: int, y_fl: float, h_floor: float) -> void:
	var y_mid := y_fl + 0.5 * h_floor
	var y_top := y_fl + h_floor
	var curb_top := 0.15
	var curb_start := 0.25
	var rail_h := 0.76
	var step_dy := (0.5 * h_floor) / 11.0
	var lo_cb := Color(0.92, 0.89, 0.88)
	var lo_sk := Color(0.90, 0.86, 0.84)

	for side: float in [-1.0, 1.0]:
		var x_in_land := side * 20.50
		var x_out_land := side * 23.75
		var x_mid_edge := (side * 25.520) if f == 0 else (side * 25.55)
		var step_dx := (x_out_land - x_in_land) / 11.0

		# 1. Vế 1 ép sát vách Bắc Z in [10.70 .. 12.28], 11 bậc (|X|: 20.50 -> 23.75)
		_build_stair_flight_x(b, 10.70, 12.28, x_in_land, x_out_land, y_fl, y_mid, 11, 0.18)

		# 2. Chiếu nghỉ giữa tầng + dầm đỡ trắng + 7 ô đá mài mịn chữ U Đỏ-Vàng + ron chia ô
		var mx0 := minf(x_out_land, x_mid_edge)
		var mx1 := maxf(x_out_land, x_mid_edge)
		_box_mm(b, "cot_trang", mx0, y_mid - 0.18, 10.70, mx1, y_mid - 0.025, 14.33, Color(0.86, 0.87, 0.91), Color.WHITE, true)
		_box_mm(b, "cot_trang", minf(side * 23.62, side * 23.82), y_mid - 0.30, 10.70, maxf(side * 23.62, side * 23.82), y_mid - 0.18, 14.33, Color(0.86, 0.87, 0.91), Color.WHITE, true)

		var ly0 := y_mid - 0.025
		var lo_tm := Color(0.95, 0.94, 0.92)
		_box_mm(b, "da_mai_vang_min", mx0, ly0, 10.70, mx1, y_mid, 10.95, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_vang_min", mx0, ly0, 14.08, mx1, y_mid, 14.33, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_vang_min", minf(side * 25.30, x_mid_edge), ly0, 10.95, maxf(side * 25.30, x_mid_edge), y_mid, 14.08, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_vang_min", minf(side * 23.75, side * 24.23), ly0, 12.03, maxf(side * 23.75, side * 24.23), y_mid, 13.00, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_do_min", minf(side * 23.75, side * 24.23), ly0, 10.95, maxf(side * 23.75, side * 24.23), y_mid, 12.03, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)
		_box_mm(b, "da_mai_do_min", minf(side * 23.75, side * 24.23), ly0, 13.00, maxf(side * 23.75, side * 24.23), y_mid, 14.08, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)
		_box_mm(b, "da_mai_do_min", minf(side * 24.23, side * 25.30), ly0, 10.95, maxf(side * 24.23, side * 25.30), y_mid, 14.08, Color(0.95, 0.89, 0.83), Color(1.0, 0.94, 0.88), false)

		_box_mm(b, "ron_da_mai", mx0, y_mid, 10.946, mx1, y_mid + 0.0014, 10.954, Color.WHITE, Color.WHITE, false)
		_box_mm(b, "ron_da_mai", mx0, y_mid, 14.076, mx1, y_mid + 0.0014, 14.084, Color.WHITE, Color.WHITE, false)
		_box_mm(b, "ron_da_mai", minf(side * 25.296, side * 25.304), y_mid, 10.954, maxf(side * 25.296, side * 25.304), y_mid + 0.0014, 14.076, Color.WHITE, Color.WHITE, false)
		_box_mm(b, "ron_da_mai", minf(side * 24.226, side * 24.234), y_mid, 10.954, maxf(side * 24.226, side * 24.234), y_mid + 0.0014, 14.076, Color.WHITE, Color.WHITE, false)

		# 3. Vế 2 ép sát vách Nam Z in [12.75 .. 14.33], 11 bậc (|X|: 23.75 -> 20.50)
		_build_stair_flight_x(b, 12.75, 14.33, x_out_land, x_in_land, y_mid, y_top, 11, 0.18)

		# 4. Len chân tường nâu đỏ đặc 6 mặt chạy chéo cao trên mọi mũi bậc (0% lộ mũi bậc) & cắt bỏ trên lỗ bông gió T2.5 (Góc 11 Action 5 & Góc 12 Action 3)
		_box_mm(b, "len_tuong_nau_do", mx0, y_mid, 10.70, mx1, y_mid + 0.11, 10.716, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_tuong_nau_do", mx0, y_mid, 14.314, mx1, y_mid + 0.11, 14.33, lo_sk, Color.WHITE, false)
		if f == 0:
			_box_mm(b, "len_tuong_nau_do", minf(side * 25.504, side * 25.520), y_mid, 10.716, maxf(side * 25.504, side * 25.520), y_mid + 0.11, 14.314, lo_sk, Color.WHITE, false)
		else:
			# Ở T2.5 (f >= 1), Z in [10.70..14.28] là lưới bông gió chữ X thoáng hở — CHỈ ốp len trên mảng tường đặc Nam [14.28..14.314]!
			_box_mm(b, "len_tuong_nau_do", minf(side * 25.504, side * 25.520), y_mid, 14.28, maxf(side * 25.504, side * 25.520), y_mid + 0.11, 14.314, lo_sk, Color.WHITE, false)

		_build_sloped_prism_x(
			b, "len_tuong_nau_do",
			x_in_land, x_out_land - step_dx,
			y_fl - 0.02, y_mid - step_dy - 0.02,
			y_fl + step_dy + 0.10, y_mid + 0.11,
			10.70, 10.716,
			lo_sk, Color.WHITE
		)
		_box_mm(b, "len_tuong_nau_do", minf(x_out_land - step_dx, x_out_land), y_mid - 0.02, 10.70, maxf(x_out_land - step_dx, x_out_land), y_mid + 0.11, 10.716, lo_sk, Color.WHITE, false)

		_build_sloped_prism_x(
			b, "len_tuong_nau_do",
			x_out_land, x_in_land + step_dx,
			y_mid - 0.02, y_top - step_dy - 0.02,
			y_mid + step_dy + 0.10, y_top + 0.11,
			14.314, 14.33,
			lo_sk, Color.WHITE
		)
		_box_mm(b, "len_tuong_nau_do", minf(x_in_land + step_dx, x_in_land), y_top - 0.02, 14.314, maxf(x_in_land + step_dx, x_in_land), y_top + 0.11, 14.33, lo_sk, Color.WHITE, false)

		# 5. Gờ cạp bê tông đặc 6 mặt seno_kem_hong liền dải suốt 3 tầng (đáy bằng bụng thang y - 0.18, 0% khe hở răng cưa!)
		if f == 0:
			_box_mm(b, "seno_kem_hong", minf(side * 20.32, x_in_land), y_fl, 12.27, maxf(side * 20.32, x_in_land), y_fl + curb_start, 12.41, lo_cb, Color.WHITE, true)
		_build_sloped_prism_x(
			b, "seno_kem_hong",
			x_in_land, x_out_land,
			y_fl - 0.18, y_mid - 0.18,
			y_fl + curb_start, y_mid + curb_top,
			12.28, 12.40,
			lo_cb, Color.WHITE
		)

		var tc_x0 := minf(x_out_land, side * 23.87)
		var tc_x1 := maxf(x_out_land, side * 23.87)
		_box_mm(b, "seno_kem_hong", tc_x0, y_mid, 12.28, tc_x1, y_mid + curb_top, 12.40, lo_cb, Color.WHITE, true)
		_build_sloped_prism_z(
			b, "seno_kem_hong",
			tc_x0, tc_x1,
			y_mid, y_mid,
			y_mid + curb_top, y_mid + curb_start,
			12.40, 12.63,
			lo_cb, Color.WHITE
		)
		_box_mm(b, "seno_kem_hong", tc_x0, y_mid, 12.63, tc_x1, y_mid + curb_start, 12.75, lo_cb, Color.WHITE, true)

		_build_sloped_prism_x(
			b, "seno_kem_hong",
			x_out_land, x_in_land,
			y_mid - 0.18, y_top - 0.18,
			y_mid + curb_start, y_top + curb_top,
			12.63, 12.75,
			lo_cb, Color.WHITE
		)

		var uc_x0 := minf(side * 20.38, x_in_land)
		var uc_x1 := maxf(side * 20.38, x_in_land)
		if f == f_cnt - 2:
			_box_mm(b, "seno_kem_hong", uc_x0, y_top, 10.70, uc_x1, y_top + curb_top, 12.75, lo_cb, Color.WHITE, true)
		else:
			_box_mm(b, "seno_kem_hong", uc_x0, y_top, 12.63, uc_x1, y_top + curb_top, 12.75, lo_cb, Color.WHITE, true)
			_build_sloped_prism_z(
				b, "seno_kem_hong",
				uc_x0, uc_x1,
				y_top, y_top,
				y_top + curb_top, y_top + curb_start,
				12.63, 12.40,
				lo_cb, Color.WHITE
			)
			_box_mm(b, "seno_kem_hong", uc_x0, y_top, 12.28, uc_x1, y_top + curb_start, 12.40, lo_cb, Color.WHITE, true)

		# 6. Hệ lan can tay vịn thang SW/SE — Tầng 3 dùng inox bóng song đứng mảnh, thông thoáng hốc cửa buồng thang (#11)
		if f == f_cnt - 2:
			_build_inox_stair_railing_span(b, Vector3(x_in_land, y_fl + curb_start, 12.34), Vector3(x_out_land, y_mid + curb_top, 12.34), rail_h, 0.125, true, true)
			_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_top, 12.34), Vector3(x_out_land, y_mid + curb_start, 12.69), rail_h, 0.125, false, false)
			_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_start, 12.69), Vector3(side * 20.44, y_top + curb_top, 12.69), rail_h, 0.125, true, true)
			_build_inox_stair_railing_span(b, Vector3(side * 20.44, y_top + curb_top, 12.69), Vector3(side * 20.44, y_top + curb_top, 10.72), rail_h, 0.125, false, true)
		else:
			if f == 0:
				_build_inox_stair_railing_span(b, Vector3(side * 20.38, y_fl + curb_start, 12.34), Vector3(x_in_land, y_fl + curb_start, 12.34), rail_h, 0.14, true, false)
			_build_inox_stair_railing_span(b, Vector3(x_in_land, y_fl + curb_start, 12.34), Vector3(x_out_land, y_mid + curb_top, 12.34), rail_h, 0.145, true, true)
			_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_top, 12.34), Vector3(x_out_land, y_mid + curb_start, 12.69), rail_h, 0.175, false, false)
			_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_start, 12.69), Vector3(x_in_land, y_top + curb_top, 12.69), rail_h, 0.145, true, true)
			_build_inox_stair_railing_span(b, Vector3(x_in_land, y_top + curb_top, 12.69), Vector3(x_in_land, y_top + curb_start, 12.34), rail_h, 0.175, false, false)
