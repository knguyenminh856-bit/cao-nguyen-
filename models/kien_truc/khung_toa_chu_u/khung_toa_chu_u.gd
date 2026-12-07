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

	# Bảng vật liệu HD-2D 4-tone hue-shifted ramps chuẩn 32 texels/u (Vòng 2/3 — Ghi đè trực tiếp trên bản sao mats, khử nhiễu pattern=10 & ron đen)
	mats["hoc_toi_thang"] = Kit._smat(11, ["#07080c", "#0b0d14", "#10131c", "#161a26"], {"texel": 32.0, "rough": 0.98, "spec": 0.0, "bump": 0.0})
	mats["lam_trang_sang"] = Kit._smat(11, ["#cfd6e3", "#e2e7f0", "#f2f5fa", "#ffffff"], {"texel": 32.0, "rough": 0.82, "spec": 0.12, "bump": 0.0})
	mats["tuong_thang_ram"] = Kit._smat(11, ["#96856a", "#b09e80", "#cab99a", "#e2d3b5"], {"texel": 32.0, "rough": 0.88, "spec": 0.12, "bump": 0.04})
	mats["bac_da_sang"] = Kit._smat(11, ["#a69e92", "#beb5a8", "#d6cdc0", "#eae2d5"], {"texel": 32.0, "rough": 0.62, "spec": 0.32, "bump": 0.04})

	# Gạch lát sàn hành lang & sảnh thang kem ngà ấm 40x40cm (course=13.0, ron kem cát mảnh dịu, bump thấp khử lưới đen & vệt ố chữ L)
	mats["gach_hanh_lang_kem"] = Kit._smat(14, ["#bda88e", "#d1be9f", "#e6d6bc", "#f4e8d2"], {"texel": 32.0, "course": 13.0, "rough": 0.34, "spec": 0.56, "bump": 0.025})
	mats["gach_lat_hanh_lang"] = mats["gach_hanh_lang_kem"]
	mats["gach_lat_sanh_kem"] = Kit._smat(14, ["#bca992", "#cfc0aa", "#dfd1bc", "#efe3d0"], {"texel": 32.0, "course": 13.0, "rough": 0.36, "spec": 0.54, "bump": 0.025})
	mats["gach_lat_thang_kem"] = Kit._smat(14, ["#bfb39e", "#cec2ad", "#ded3be", "#ece2cf"], {"texel": 32.0, "course": 13.0, "rough": 0.42, "spec": 0.44, "bump": 0.025})
	mats["gach_lat_kem"] = mats["gach_lat_sanh_kem"]

	# Len gạch chân tường kem cát / taupe sáng khớp mạch gạch sàn 13 texels (khử màu đỏ gạch sẫm cũ của Palette)
	mats["gach_len_tuong"] = Kit._smat(14, ["#937f6c", "#ab9682", "#c4b09c", "#dccab7"], {"texel": 32.0, "course": 13.0, "rough": 0.40, "spec": 0.48, "bump": 0.03})
	mats["len_chan_tuong"] = Kit._smat(14, ["#8c6954", "#a37d66", "#b89179", "#cca68e"], {"texel": 32.0, "course": 13.0, "rough": 0.46, "spec": 0.38, "bump": 0.035})
	mats["len_tuong_nau_do"] = Kit._smat(11, ["#7d4a3e", "#965c4e", "#b07160", "#c78876"], {"texel": 32.0, "rough": 0.74, "spec": 0.24, "bump": 0.03})

	# Đá mài terrazzo mịn bóng (pattern=14, course=0.0 — khử triệt để đốm rằn ri vnoise 16cm & sắc tím than)
	mats["da_mai_vang"] = Kit._smat(14, ["#967034", "#b38945", "#cda35b", "#e5c17c"], {"texel": 32.0, "course": 0.0, "rough": 0.35, "spec": 0.54, "bump": 0.035})
	mats["da_mai_vang_nghe"] = mats["da_mai_vang"]
	mats["da_mai_vang_min"] = Kit._smat(14, ["#9b7530", "#b2893c", "#c89d4a", "#ddb35d"], {"texel": 32.0, "course": 0.0, "rough": 0.36, "spec": 0.54, "bump": 0.04})
	mats["da_mai_do"] = Kit._smat(14, ["#6e3229", "#863f34", "#9e4f41", "#b66252"], {"texel": 32.0, "course": 0.0, "rough": 0.38, "spec": 0.48, "bump": 0.035})
	mats["da_mai_do_nau"] = mats["da_mai_do"]
	mats["da_mai_do_min"] = Kit._smat(14, ["#68302c", "#7d3c36", "#934a41", "#a85a4f"], {"texel": 32.0, "course": 0.0, "rough": 0.36, "spec": 0.54, "bump": 0.04})
	mats["ron_da_mai"] = Kit._smat(11, ["#b5aa99", "#cbc0af", "#e0d6c6", "#f2eadc"], {"texel": 32.0, "rough": 0.45, "spec": 0.44, "bump": 0.01})

	# Inox, khung cửa 2 tông xám xanh trầm chống lóa nắng, kính, đèn LED, đá chẻ granite mạch sáng & rãnh mương
	mats["go_mui_bac"] = Kit._smat(11, ["#3b2622", "#52362e", "#6b483d", "#875f50"], {"texel": 32.0, "rough": 0.62, "spec": 0.32, "bump": 0.04})
	mats["co_bac_trang_kem"] = Kit._smat(11, ["#c8c2ba", "#dcd6cd", "#eee9e0", "#fcfaf5"], {"texel": 32.0, "rough": 0.72, "spec": 0.28, "bump": 0.025})
	mats["inox_bong"] = Kit._smat(11, ["#9aa4b2", "#b7c1ce", "#d6dfe9", "#f4f8fc"], {"texel": 32.0, "rough": 0.15, "spec": 0.96, "bump": 0.0})
	mats["inox_thang_bong"] = Kit._smat(11, ["#9da7b5", "#b7c1cf", "#d2dbe7", "#eef4fb"], {"texel": 32.0, "rough": 0.16, "spec": 0.96, "bump": 0.01})
	mats["bantran_bong_den"] = Kit._smat(11, ["#e2ebf5", "#eff5fc", "#f8fbff", "#ffffff"], {"texel": 32.0, "rough": 0.18, "spec": 0.65, "bump": 0.0, "emissive": 1.80, "emit_color": Color(0.97, 0.98, 0.99)})

	mats["cua_xanh_xam"] = Kit._smat(11, ["#54626e", "#6b7b87", "#8494a0", "#a0b0bc"], {"texel": 32.0, "rough": 0.58, "spec": 0.28, "bump": 0.04})
	mats["khung_cua_go_xam"] = Kit._smat(11, ["#45505a", "#5b6772", "#727f8b", "#8b98a4"], {"texel": 32.0, "rough": 0.56, "spec": 0.32, "bump": 0.04})
	mats["kinh_cua"] = Kit._smat(9, ["#1a2b3d", "#243a50", "#314c66", "#436280"], {"texel": 32.0, "rough": 0.18, "spec": 0.86, "bump": 0.02, "emissive": 0.0})
	mats["kinh_ngoai_sau"] = Kit._smat(9, ["#0b1420", "#132336", "#1f3752", "#315273"], {"texel": 32.0, "rough": 0.36, "spec": 0.42, "bump": 0.04, "emissive": 0.0})
	mats["kinh_sang_thang"] = Kit._smat(11, ["#c8d6e6", "#d9e5f2", "#eaf2fa", "#f8fbff"], {"texel": 32.0, "rough": 0.22, "spec": 0.70, "bump": 0.0, "emissive": 0.52, "emit_color": Color(0.96, 0.98, 1.0)})

	mats["da_che_chan_tuong"] = Kit._smat(13, ["#3f434c", "#5d5f65", "#807c76", "#b2aba0"], {"texel": 32.0, "course": 5.0, "rough": 0.85, "spec": 0.20, "bump": 0.46, "moss": 0.04})
	mats["thep_ma_kem"] = Kit._smat(11, ["#4c5460", "#687280", "#8a94a4", "#b8c2d0"], {"texel": 32.0, "rough": 0.30, "spec": 0.82, "bump": 0.04})
	mats["khung_sat_cua_xep"] = Kit._smat(11, ["#4d5560", "#5e6774", "#707a88", "#838e9c"], {"texel": 32.0, "rough": 0.42, "spec": 0.55, "bump": 0.02})
	mats["la_cua_xep_sang"] = Kit._smat(11, ["#b2bac4", "#c3cbd5", "#d5dce5", "#e7edf4"], {"texel": 32.0, "rough": 0.34, "spec": 0.68, "bump": 0.02})
	mats["gach_them_vang_cam"] = Kit._smat(14, ["#8c5328", "#b06d35", "#d18a47", "#eab06a"], {"texel": 32.0, "course": 10.0, "rough": 0.58, "spec": 0.36, "bump": 0.10})
	mats["ong_pvc_trang"] = Kit._smat(11, ["#c8d0dc", "#dde3ec", "#f0f3f8", "#ffffff"], {"texel": 32.0, "rough": 0.35, "spec": 0.62, "bump": 0.02})
	mats["tam_dan_muong"] = Kit._smat(14, ["#635f5a", "#827c73", "#a39b8e", "#c4bba9"], {"texel": 32.0, "course": 0.0, "rough": 0.88, "spec": 0.15, "bump": 0.14})
	mats["ton_mai_hat"] = Kit._smat(12, ["#585c66", "#7a7c80", "#a29e96", "#cbc3b4"], {"texel": 32.0, "rough": 0.46, "spec": 0.52, "bump": 0.38})
	mats["khung_cua_xam"] = Kit._smat(11, ["#353c45", "#4a535e", "#636e7a", "#808c98"], {"texel": 32.0, "rough": 0.46, "spec": 0.50, "bump": 0.04})
	mats["ngoi_noc_dam"] = Kit._smat(11, ["#4c1a1d", "#722825", "#993b31", "#bd5642"], {"texel": 32.0, "rough": 0.58, "spec": 0.32, "bump": 0.12})
	b.mats = mats

	# Builder kính lấy sáng trong suốt gl_compatibility/WebGL2 cho cửa sổ buồng thang Bắc (shadows = false)
	var b_glass := Builder.new()
	var mat_glass_clear := StandardMaterial3D.new()
	mat_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_glass_clear.albedo_color = Color(0.78, 0.90, 0.98, 0.20)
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
		_build_inner_colonnade_and_openings(b, f, f_cnt, y0, y_slab0)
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
		_build_central_portico(b, h_plinth, h_floor)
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
	_box_mm(b, "gach_hanh_lang_kem", X_MIN, hp - floor_cap, Z_MIN, X_W_CORR_END, hp, Z_MAX, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", X_W_CORR_END, hp - floor_cap, Z_MIN, -3.18, hp, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.18, hp - floor_cap, Z_MIN, X_E_CORR_START, hp, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", -3.18, hp - floor_cap, Z_MIN, -1.45, hp, -14.42, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 1.45, hp - floor_cap, Z_MIN, 3.18, hp, -14.42, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", -3.18, hp - floor_cap, Z_N_ROOM_END, 3.18, hp, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_lat_sanh_kem", -3.18, hp - floor_cap, -14.42, 3.18, hp, Z_N_ROOM_END, Color(0.96, 0.95, 0.93), Color.WHITE, false)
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
	for s in n_steps:
		var y_s1 := hp * float(n_steps - s) / float(n_steps)
		var y_s0 := 0.0 if s == n_steps - 1 else hp * float(n_steps - 1 - s) / float(n_steps)
		var d0 := total_run * float(s) / float(n_steps)
		var d1 := total_run * float(s + 1) / float(n_steps)
		var left_end := -3.05 if show_portico else 0.0
		var right_start := 3.05 if show_portico else 0.0

		# Thân cổ bậc đá xám dừng ở y_s1 - tr_h
		_box_mm(b, "bac_tam_cap", X_W_CORR_END + d0, y_s0, Z_N_CORR_END + d0, left_end, y_s1 - tr_h, Z_N_CORR_END + d1, lo_rs, hi_rs, false)
		_box_mm(b, "bac_tam_cap", right_start, y_s0, Z_N_CORR_END + d0, X_E_CORR_START - d0, y_s1 - tr_h, Z_N_CORR_END + d1, lo_rs, hi_rs, false)
		_box_mm(b, "bac_tam_cap", X_W_CORR_END + d0, y_s0, Z_N_CORR_END + d1, X_W_CORR_END + d1, y_s1 - tr_h, Z_MAX, lo_rs, hi_rs, false)
		_box_mm(b, "bac_tam_cap", X_E_CORR_START - d1, y_s0, Z_N_CORR_END + d1, X_E_CORR_START - d0, y_s1 - tr_h, Z_MAX, lo_rs, hi_rs, false)

		# Mặt bậc đá mài dày 3.2cm đua mũi +1.6cm (xen thảm đỏ da_mai_do ở 2 lối lên góc Bắc [-15.83..-12.77] & [12.77..15.93], disjoint 100%)
		var zn_t0 := Z_N_CORR_END + d0
		var zn_t1 := Z_N_CORR_END + d1 + tr_ov
		var xw_n0 := X_W_CORR_END + d0
		_box_mm(b, "da_mai_vang", xw_n0, y_s1 - tr_h, zn_t0, -15.83, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", -15.83, y_s1 - tr_h, zn_t0, -12.77, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_vang", -12.77, y_s1 - tr_h, zn_t0, left_end, y_s1, zn_t1, lo_tm, Color.WHITE, true)

		var xe_n1 := X_E_CORR_START - d0
		_box_mm(b, "da_mai_vang", right_start, y_s1 - tr_h, zn_t0, 12.77, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", 12.77, y_s1 - tr_h, zn_t0, 15.93, y_s1, zn_t1, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_vang", 15.93, y_s1 - tr_h, zn_t0, xe_n1, y_s1, zn_t1, lo_tm, Color.WHITE, true)

		_box_mm(b, "da_mai_vang", X_W_CORR_END + d0, y_s1 - tr_h, zn_t1, X_W_CORR_END + d1 + tr_ov, y_s1, Z_MAX, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_vang", X_E_CORR_START - d1 - tr_ov, y_s1 - tr_h, zn_t1, X_E_CORR_START - d0, y_s1, Z_MAX, lo_tm, Color.WHITE, true)

	# Bậc tam cấp ở 2 đầu hành lang phía Nam (z = +14.75) ốp đá mài 2 tông Vàng - Đỏ - Vàng
	for s in n_steps:
		var y_s1 := hp * float(n_steps - s) / float(n_steps)
		var y_s0 := 0.0 if s == n_steps - 1 else hp * float(n_steps - 1 - s) / float(n_steps)
		var d0 := 0.45 * float(s) / float(n_steps)
		var d1 := 0.45 * float(s + 1) / float(n_steps)
		_box_mm(b, "bac_tam_cap", X_W_ROOM_END, y_s0, Z_MAX + d0, X_W_CORR_END, y_s1 - tr_h, Z_MAX + d1, lo_rs, hi_rs, false)
		_box_mm(b, "da_mai_vang", X_W_ROOM_END, y_s1 - tr_h, Z_MAX + d0, X_W_ROOM_END + 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", X_W_ROOM_END + 0.42, y_s1 - tr_h, Z_MAX + d0, X_W_CORR_END - 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_vang", X_W_CORR_END - 0.42, y_s1 - tr_h, Z_MAX + d0, X_W_CORR_END, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)

		_box_mm(b, "bac_tam_cap", X_E_CORR_START, y_s0, Z_MAX + d0, X_E_ROOM_START, y_s1 - tr_h, Z_MAX + d1, lo_rs, hi_rs, false)
		_box_mm(b, "da_mai_vang", X_E_CORR_START, y_s1 - tr_h, Z_MAX + d0, X_E_CORR_START + 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
		_box_mm(b, "da_mai_do", X_E_CORR_START + 0.42, y_s1 - tr_h, Z_MAX + d0, X_E_ROOM_START - 0.42, y_s1, Z_MAX + d1 + tr_ov, lo_tm, Color.WHITE, true)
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
	var lo_w := Color(0.88, 0.87, 0.88) if f == 0 else Color(0.92, 0.91, 0.92)
	var hi_w := Color.WHITE
	var lo_stair_in := Color(0.91, 0.89, 0.84)
	var hi_stair_in := Color(1.0, 0.99, 0.95)

	# Dãy Bắc: khoét rỗng buồng thang trung tâm X in [-3.18 .. +3.18], Z in [-14.42 .. -6.55] suốt 3 tầng
	# Tường Bắc buồng thang [-3.38 .. +3.38] để mở thật cho _build_north_stairwell_wall_and_openings dựng ô cửa 3 tầng
	_box_mm(b, "tuong_kem", X_W_ROOM_END, y0, Z_MIN, -3.38, y1, Z_N_ROOM_END, lo_w, hi_w, false)
	_box_mm(b, "tuong_kem", 3.38, y0, Z_MIN, X_E_ROOM_START, y1, Z_N_ROOM_END, lo_w, hi_w, false)
	# Hai vách ngăn buồng thang trái/phải sơn vàng kem ấm nắng trong nhà
	_box_mm(b, "tuong_kem", -3.38, y0, -14.42, -3.18, y1, Z_N_ROOM_END, lo_stair_in, hi_stair_in, false)
	_box_mm(b, "tuong_kem", 3.18, y0, -14.42, 3.38, y1, Z_N_ROOM_END, lo_stair_in, hi_stair_in, false)

	if f < f_cnt - 1:
		# Tầng 1 & 2: mở cổng đại sảnh X in [-2.65 .. +2.65] tại Z = -6.55
		var g_zn := Z_N_ROOM_END - 0.30
		var g_yh := minf(y0 + 2.65, y1)
		_box_mm(b, "tuong_kem", -3.18, y0, g_zn, -2.65, y1, Z_N_ROOM_END, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", 2.65, y0, g_zn, 3.18, y1, Z_N_ROOM_END, lo_w, hi_w, false)
		if y1 > g_yh:
			_box_mm(b, "tuong_kem", -2.65, g_yh, g_zn, 2.65, y1, Z_N_ROOM_END, lo_w, hi_w, true)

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
			_box_mm(b, "tuong_kem", x_cw_lo, y0, 10.68, x_cw_hi, y1, 11.15, lo_w, hi_w, false)
			_box_mm(b, "tuong_kem", x_cw_lo, y0, 13.80, x_cw_hi, y1, 14.35, lo_w, hi_w, false)
			if y1 > c_door_top:
				_box_mm(b, "tuong_kem", x_cw_lo, c_door_top, 11.15, x_cw_hi, y1, 13.80, lo_w, hi_w, true)
			if f == 0:
				_build_stairwell_corridor_gate_x(b, x_in_edge, w_side, y0)
			else:
				var x_cf0 := minf(x_in_edge - w_side * 0.015, x_cw_in + w_side * 0.015)
				var x_cf1 := maxf(x_in_edge - w_side * 0.015, x_cw_in + w_side * 0.015)
				_box_mm(b, "cot_trang", x_cf0, y0, 11.15, x_cf1, c_door_top, 11.22, Color(0.88, 0.90, 0.93), Color.WHITE, false)
				_box_mm(b, "cot_trang", x_cf0, y0, 13.73, x_cf1, c_door_top, 13.80, Color(0.88, 0.90, 0.93), Color.WHITE, false)
				_box_mm(b, "cot_trang", x_cf0, c_door_top - 0.07, 11.15, x_cf1, c_door_top, 13.80, Color(0.88, 0.90, 0.93), Color.WHITE, true)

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

	# Khối tường hội trường trung tâm tầng trên cùng nhích ra z = -5.45: giữ thông sảnh thang ra tới Z = -5.78 + mở 2 cửa thông hành lang Trái/Phải
	if f == f_cnt - 1:
		_box_mm(b, "tuong_kem", -2.98, y0, -5.78, 2.98, y1, -5.45, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", -3.18, y0, -5.58, -2.98, y1, -5.45, lo_w, hi_w, false)
		_box_mm(b, "tuong_kem", 2.98, y0, -5.58, 3.18, y1, -5.45, lo_w, hi_w, false)
		var h_door_top := minf(y0 + 2.20, y1)
		for side_x: float in [-1.0, 1.0]:
			var sx0 := -4.40 if side_x < 0.0 else 3.18
			var sx1 := -3.18 if side_x < 0.0 else 4.40
			var fx0 := sx0 - 0.02
			var fx1 := sx1 + 0.02
			_box_mm(b, "tuong_kem", sx0, y0, Z_N_ROOM_END, sx1, y1, -6.48, lo_w, hi_w, false)
			_box_mm(b, "tuong_kem", sx0, y0, -5.58, sx1, y1, -5.45, lo_w, hi_w, false)
			if y1 > h_door_top:
				_box_mm(b, "tuong_kem", sx0, h_door_top, -6.48, sx1, y1, -5.58, lo_w, hi_w, true)
			_box_mm(b, "cot_trang", fx0, y0, -6.48, fx1, h_door_top, -6.44, Color(0.88, 0.90, 0.93), Color.WHITE, false)
			_box_mm(b, "cot_trang", fx0, y0, -5.62, fx1, h_door_top, -5.58, Color(0.88, 0.90, 0.93), Color.WHITE, false)
			_box_mm(b, "cot_trang", fx0, h_door_top - 0.06, -6.48, fx1, h_door_top, -5.58, Color(0.88, 0.90, 0.93), Color.WHITE, true)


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

	# 3. Cụm cửa sắt xếp kéo gọn ~30% ở mép Nam Z in [12.98 .. 13.76], chừa thông suốt ~70% [11.19 .. 12.98]
	var lo_lf := Color(0.88, 0.90, 0.94)
	_box_mm(b, "la_cua_xep_sang", x_g0, y0 + 0.018, 12.98, x_g1, y0 + 2.04, 13.02, lo_lf, Color.WHITE, false)
	_box_mm(b, "khung_sat_cua_xep", x_g0 - 0.008, y0 + 0.98, 12.972, x_g1 + 0.008, y0 + 1.10, 13.024, lo_fr, hi_fr, true)
	_box_mm(b, "la_cua_xep_sang", x_g0, y0 + 2.01, 13.02, x_g1, y0 + 2.04, 13.76, lo_lf, Color.WHITE, true)
	_box_mm(b, "la_cua_xep_sang", x_g0, y0 + 0.018, 13.02, x_g1, y0 + 0.042, 13.76, lo_lf, Color.WHITE, false)

	# 10 lá mảnh rộng 0.014u lệch zíc-zắc mở khe dọc ~6.5cm nhìn xuyên rõ + 4 tầng nhíp chéo tách rời (khoảng thoáng 0.28u)
	var n_fold := 9
	for i in range(n_fold + 1):
		var pz := lerpf(13.035, 13.745, float(i) / float(n_fold))
		var xc_i := x_gm + (0.010 if (i % 2 == 0) else -0.010)
		_box_mm(b, "la_cua_xep_sang", xc_i - 0.009, y0 + 0.042, pz - 0.007, xc_i + 0.009, y0 + 2.01, pz + 0.007, lo_lf, Color.WHITE, false)

	var step_f := (13.745 - 13.035) / float(n_fold)
	var band_h := 0.20
	var ang_f := atan2(band_h, step_f)
	var diag_f := sqrt(step_f * step_f + band_h * band_h)
	var band_ys_f: Array[float] = [y0 + 0.30, y0 + 0.78, y0 + 1.26, y0 + 1.74]
	for by_c: float in band_ys_f:
		for i in n_fold:
			var z_c := 13.035 + step_f * (float(i) + 0.5)
			b.box("la_cua_xep_sang", Transform3D(Basis(Vector3.RIGHT, ang_f), Vector3(x_gm + 0.004, by_c, z_c)), Vector3(0.008, 0.009, diag_f), lo_lf, Color.WHITE, true)
			b.box("la_cua_xep_sang", Transform3D(Basis(Vector3.RIGHT, -ang_f), Vector3(x_gm - 0.004, by_c, z_c)), Vector3(0.008, 0.009, diag_f), lo_lf, Color.WHITE, true)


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
		_box_mm(b, "cot_trang", -4.48, y0, Z_MIN + 0.05, 4.48, y1, -5.45, Color(0.84, 0.86, 0.90), Color(0.92, 0.93, 0.96), true)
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

	# Dãy Bắc: mở thông hoàn toàn buồng thang Bắc [-3.38 .. +3.38, z_n_edge .. -8.35] (không có thanh sàn cắt qua bông gió T2 / cửa 24 ô T3)
	_box_mm(b, "cot_trang", X_W_CORR_END + 0.03, y0, z_n_edge, -3.38, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	_box_mm(b, "cot_trang", 3.38, y0, z_n_edge, X_E_CORR_START - 0.03, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	_box_mm(b, "cot_trang", -3.38, y0, -8.35, 3.38, y_tile0, Z_N_CORR_END + 0.03, lo_s, Color.WHITE, true)
	# Dầm chắn trán sảnh thang dưới mép lỗ thông tầng cầu thang chữ Y (IMG_5231 / IMG_5224)
	_box_mm(b, "cot_trang", -3.174, y0 - 0.36, -8.36, 3.174, y0, -8.14, lo_s, Color.WHITE, true)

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

	# C. Lớp gạch men vuông 40x40cm mặt sàn hành lang & sảnh thang (y_tile0 .. y1, cao độ chuẩn 3.85 & 7.25)
	if show_stair_screens:
		_box_mm(b, "gach_hanh_lang_kem", xw_in, y_tile0, zn_in, X_W_CORR_END, y1, 10.55, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_MIN + 0.02, y_tile0, 10.55, X_W_CORR_END, y1, 10.68, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", -20.22, y_tile0, 10.68, X_W_CORR_END, y1, 14.35, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_MIN + 0.02, y_tile0, 14.35, X_W_CORR_END, y1, Z_MAX - 0.02, lo_fl, Color.WHITE, false)

		_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, y_tile0, zn_in, xe_in, y1, 10.55, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, y_tile0, 10.55, X_MAX - 0.02, y1, 10.68, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, y_tile0, 10.68, 20.22, y1, 14.35, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, y_tile0, 14.35, X_MAX - 0.02, y1, Z_MAX - 0.02, lo_fl, Color.WHITE, false)

		# Viền đá mài mịn 2 tông đầu bậc sảnh thang SW & SE tại |X| in [20.22 .. 20.50] phẳng mặt tuyệt đối với y1 (Góc 11)
		for s_st: float in [-1.0, 1.0]:
			var xs0 := minf(s_st * 20.22, s_st * 20.50)
			var xs1 := maxf(s_st * 20.22, s_st * 20.50)
			if f == 0:
				_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 10.68, xs1, y1, 10.95, Color(0.96, 0.95, 0.93), Color.WHITE, false)
				_box_mm(b, "da_mai_do_min", xs0, y_tile0, 10.95, xs1, y1, 12.03, Color(0.96, 0.95, 0.93), Color.WHITE, false)
				_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 12.03, xs1, y1, 12.28, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			else:
				_box_mm(b, "gach_hanh_lang_kem", xs0, y_tile0, 10.68, xs1, y1, 12.28, lo_fl, Color.WHITE, false)
			_box_mm(b, "gach_hanh_lang_kem", xs0, y_tile0, 12.28, xs1, y1, 12.75, lo_fl, Color.WHITE, false)
			_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 12.75, xs1, y1, 13.00, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			_box_mm(b, "da_mai_do_min", xs0, y_tile0, 13.00, xs1, y1, 14.08, Color(0.96, 0.95, 0.93), Color.WHITE, false)
			_box_mm(b, "da_mai_vang_min", xs0, y_tile0, 14.08, xs1, y1, 14.35, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	else:
		_box_mm(b, "gach_hanh_lang_kem", xw_in, y_tile0, zn_in, X_W_CORR_END, y1, Z_MAX - 0.02, lo_fl, Color.WHITE, false)
		_box_mm(b, "gach_hanh_lang_kem", X_E_CORR_START, y_tile0, zn_in, xe_in, y1, Z_MAX - 0.02, lo_fl, Color.WHITE, false)

	_box_mm(b, "gach_hanh_lang_kem", X_W_CORR_END, y_tile0, zn_in, -3.38, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.38, y_tile0, zn_in, X_E_CORR_START, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	var z_y_lobby_end := -5.78 if f == 1 else Z_N_ROOM_END
	_box_mm(b, "gach_hanh_lang_kem", -3.38, y_tile0, -8.35, -3.18, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", 3.18, y_tile0, -8.35, 3.38, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)
	_box_mm(b, "gach_lat_sanh_kem", -3.18, y_tile0, -8.35, 3.18, y1, z_y_lobby_end, Color(0.96, 0.95, 0.93), Color.WHITE, false)
	_box_mm(b, "gach_hanh_lang_kem", -3.18, y_tile0, z_y_lobby_end, 3.18, y1, Z_N_CORR_END, lo_fl, Color.WHITE, false)


func _build_skirting_run_z(b: Builder, x_min: float, x_max: float, gaps: Array, z0: float, z1: float, y0: float) -> void:
	var lo_sk := Color(0.86, 0.84, 0.81)
	var cur := x_min
	for g: Array in gaps:
		var ga: float = g[0]
		var gb: float = g[1]
		if ga > cur + 0.005:
			_box_mm(b, "gach_len_tuong", cur, y0, z0, minf(ga, x_max), y0 + 0.12, z1, lo_sk, Color.WHITE, false)
		cur = maxf(cur, gb)
	if x_max > cur + 0.005:
		_box_mm(b, "gach_len_tuong", cur, y0, z0, x_max, y0 + 0.12, z1, lo_sk, Color.WHITE, false)


func _build_skirting_run_x(b: Builder, z_min: float, z_max: float, gaps: Array, x0: float, x1: float, y0: float) -> void:
	var lo_sk := Color(0.86, 0.84, 0.81)
	var cur := z_min
	for g: Array in gaps:
		var ga: float = g[0]
		var gb: float = g[1]
		if ga > cur + 0.005:
			_box_mm(b, "gach_len_tuong", x0, y0, cur, x1, y0 + 0.12, minf(ga, z_max), lo_sk, Color.WHITE, false)
		cur = maxf(cur, gb)
	if z_max > cur + 0.005:
		_box_mm(b, "gach_len_tuong", x0, y0, cur, x1, y0 + 0.12, z_max, lo_sk, Color.WHITE, false)


func _build_corridor_ceiling_lamp(b: Builder, cx: float, y_ceil: float, cz: float) -> void:
	# Đèn ốp trần tròn 16 cạnh có vòng viền kim loại xám bạc tách bóng đổ + thân trắng + chao LED sáng (Góc 08 & Góc 09: s015)
	b.prism("lan_can_sat", Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cx, y_ceil, cz)), 16, 0.174, 0.170, 0.014, Color(0.68, 0.72, 0.78), Color(0.82, 0.86, 0.90), true)
	b.prism("lam_trang_sang", Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cx, y_ceil - 0.014, cz)), 16, 0.162, 0.154, 0.018, Color(0.90, 0.92, 0.96), Color.WHITE, true)
	b.prism("bantran_bong_den", Transform3D(Basis(Vector3.RIGHT, PI), Vector3(cx, y_ceil - 0.032, cz)), 16, 0.138, 0.132, 0.010, Color.WHITE, Color.WHITE, true)


func _inox_tube_x(b: Builder, x0: float, x1: float, y_c: float, z_c: float, r: float) -> void:
	var lx := minf(x0, x1)
	var hx := maxf(x0, x1)
	if hx - lx < 0.004:
		return
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(lx, y_c, z_c)), 8, r, r, hx - lx, Color(0.96, 0.98, 1.0), Color.WHITE, false)


func _inox_tube_z(b: Builder, z0: float, z1: float, x_c: float, y_c: float, r: float) -> void:
	var lz := minf(z0, z1)
	var hz := maxf(z0, z1)
	if hz - lz < 0.004:
		return
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y_c, lz)), 8, r, r, hz - lz, Color(0.96, 0.98, 1.0), Color.WHITE, false)


func _build_inner_colonnade_and_openings(b: Builder, f: int, f_cnt: int, y0: float, y1: float) -> void:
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
		# Cổ len gạch ôm chân cột dãy Bắc cao chuẩn 0.12m (thụt 4mm mặt giáp sân để 0% Z-fighting)
		var c_sk0 := (cx - col_hw + 0.004) if is_equal_approx(cx, x_e_col) else (cx - col_hw - sk_t)
		var c_sk1 := (cx + col_hw - 0.004) if is_equal_approx(cx, x_w_col) else (cx + col_hw + sk_t)
		_box_mm(b, "gach_len_tuong", c_sk0, y0, z_n_col - col_hw - sk_t, c_sk1, y0 + 0.12, z_n_col + col_hw - 0.004, lo_sk, Color.WHITE, false)

	# 2 trụ lớn đỡ hai chân vòm chữ A trên tầng 3 (cắt vát đỉnh dưới mái chữ A, không đâm ngói)
	if f == f_cnt - 1:
		var y_top_all := y1 + 0.22
		for side_p: float in [-1.0, 1.0]:
			var px0 := side_p * 4.06
			var px1 := side_p * 4.48
			_sloped_box_x(
				b, "tuong_kem_dam",
				px0, px1, y0,
				minf(y_top_all, _aframe_roof_cap_y(px0, y_top_all)),
				minf(y_top_all, _aframe_roof_cap_y(px1, y_top_all)),
				z_n_col - 0.22, z_n_col + 0.20, lo_c, Color.WHITE, false
			)
			var tx0 := side_p * 4.14
			var tx1 := side_p * 4.46
			_sloped_box_x(
				b, "cot_trang",
				tx0, tx1, y0,
				minf(y_top_all, _aframe_roof_cap_y(tx0, y_top_all)),
				minf(y_top_all, _aframe_roof_cap_y(tx1, y_top_all)),
				z_n_col + 0.15, z_n_col + 0.25, lo_c, Color.WHITE, false
			)

	# Dầm trán dọc trên đầu cột dãy Bắc (T1 sâu 0.44m chuẩn IMG_5265; T2-T3 sâu 0.36m chuẩn IMG_5218)
	var beam_gap := 4.48 if f == f_cnt - 1 else 3.05
	_box_mm(b, "cot_trang", x_w_col - 0.14, y1 - cur_lintel_h, z_n_col - 0.14, -beam_gap, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", beam_gap, y1 - cur_lintel_h, z_n_col - 0.14, x_e_col + 0.14, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)
	if f < f_cnt - 1 and (f != 1 or not show_portico):
		_box_mm(b, "cot_trang", -3.05, y1 - cur_lintel_h, z_n_col - 0.14, 3.05, y1, z_n_col + 0.16, lo_bm, Color.WHITE, true)

	# Hệ dầm ngang trần hành lang dãy Bắc (sâu 0.30m) + phào dầm biên đỉnh tường (0.20m) + đèn LED ốp trần tròn (Góc 08 & Góc 09)
	var north_beam_xs: Array[float] = []
	for cx_b: float in nx_cols:
		if f == f_cnt - 1 and absf(cx_b) < 3.5:
			continue
		north_beam_xs.append(cx_b)
		_box_mm(b, "cot_trang", cx_b - 0.14, y1 - 0.30, Z_N_ROOM_END, cx_b + 0.14, y1, z_n_col - 0.14, lo_bm, Color.WHITE, true)
	if f == f_cnt - 1:
		for s_ab: float in [-1.0, 1.0]:
			var x_ab := s_ab * 4.27
			_box_mm(b, "cot_trang", x_ab - 0.14, y1 - 0.30, -5.45, x_ab + 0.14, y1, z_n_col - 0.22, lo_bm, Color.WHITE, true)
		north_beam_xs = [x_w_col, -11.95, -7.50, -4.41, 4.41, 7.52, 11.99, x_e_col]
		_box_mm(b, "cot_trang", -4.13, y1 - 0.20, -5.45, 4.13, y1, -5.395, lo_bm, Color.WHITE, true)

	for i_nb in range(north_beam_xs.size() - 1):
		var nba := maxf(X_W_ROOM_END, north_beam_xs[i_nb] + 0.14)
		var nbb := minf(X_E_ROOM_START, north_beam_xs[i_nb + 1] - 0.14)
		if f == f_cnt - 1 and absf(0.5 * (nba + nbb)) < 2.0:
			continue
		if nbb > nba + 0.05:
			_box_mm(b, "cot_trang", nba, y1 - 0.20, Z_N_ROOM_END, nbb, y1, Z_N_ROOM_END + 0.055, lo_bm, Color.WHITE, true)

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
				continue
			if f == f_cnt - 1:
				if i == 2:
					_build_corridor_parapet_z(b, xa, -4.58, z_n_col, y0)
				elif i == 3:
					_build_corridor_parapet_z(b, -4.06, 4.06, z_n_col, y0)
				elif i == 4:
					_build_corridor_parapet_z(b, 4.58, xb, z_n_col, y0)
				else:
					_build_corridor_parapet_z(b, xa, xb, z_n_col, y0)
			else:
				_build_corridor_parapet_z(b, xa, xb, z_n_col, y0)
		else:
			if not is_center and i != 0 and i != 6:
				_build_corridor_bench_z(b, xa, xb, z_n_col, y0, 1.0)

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

	# Dải gạch len chân tường dãy Bắc ngắt khít 0.000m tại mép ngoài khung cửa cx ± 0.628 & cổng đại sảnh
	if f < f_cnt - 1:
		var gaps_n: Array = [
			[-13.754, -12.498],
			[-5.081, -3.825],
			[-2.79, 2.79],
			[3.825, 5.081],
			[12.498, 13.754],
		]
		_build_skirting_run_z(b, X_W_ROOM_END, X_E_ROOM_START, gaps_n, Z_N_ROOM_END, Z_N_ROOM_END + sk_t, y0)
	else:
		var gaps_n3: Array = [
			[-13.754, -12.498],
			[-4.42, 4.42],
			[12.498, 13.754],
		]
		_build_skirting_run_z(b, X_W_ROOM_END, X_E_ROOM_START, gaps_n3, Z_N_ROOM_END, Z_N_ROOM_END + sk_t, y0)
		_box_mm(b, "gach_len_tuong", -4.40, y0, -5.45, 4.40, y0 + 0.12, -5.45 + sk_t, lo_sk, Color.WHITE, false)
		for s_aud: float in [-1.0, 1.0]:
			var xa0 := minf(s_aud * 4.40, s_aud * (4.40 + sk_t))
			var xa1 := maxf(s_aud * 4.40, s_aud * (4.40 + sk_t))
			_box_mm(b, "gach_len_tuong", xa0, y0, Z_N_ROOM_END, xa1, y0 + 0.12, -6.48, lo_sk, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong", xa0, y0, -5.58, xa1, y0 + 0.12, -5.45, lo_sk, Color.WHITE, false)

	# Cửa đại sảnh trung tâm dãy Bắc (tầng 1 cửa xếp inox bóng ziczac, tầng 2 khung cổng mở thông) & cửa sổ hội trường lớn (tầng 3)
	if f == f_cnt - 1:
		_build_hall_window_bank_z(b, -2.65, 2.65, -5.45, y0)
	else:
		_build_main_portal_door_z(b, -2.65, 2.65, Z_N_ROOM_END, y0, f == 0)

	# --- Cánh Tây (hành lang x = -16.45 mở +X) & Cánh Đông (hành lang x = +16.55 mở -X) ---
	var z_side_cols: Array[float] = [-3.94, -0.24, 3.46, 7.16, 10.86, 14.56]

	for idx in range(1, z_side_cols.size()):
		var cz: float = z_side_cols[idx]
		_box_mm(b, "cot_trang", x_w_col - col_hw, y0, cz - col_hw, x_w_col + col_hw, y1, cz + col_hw, lo_c, Color.WHITE, false)
		_box_mm(b, "cot_trang", x_e_col - col_hw, y0, cz - col_hw, x_e_col + col_hw, y1, cz + col_hw, lo_c, Color.WHITE, false)
		var z_sk1 := (cz + col_hw - 0.004) if idx == z_side_cols.size() - 1 else (cz + col_hw + sk_t)
		_box_mm(b, "gach_len_tuong", x_w_col - col_hw - sk_t, y0, cz - col_hw - sk_t, x_w_col + col_hw - 0.004, y0 + 0.12, z_sk1, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", x_e_col - col_hw + 0.004, y0, cz - col_hw - sk_t, x_e_col + col_hw + sk_t, y0 + 0.12, z_sk1, lo_sk, Color.WHITE, false)

	_box_mm(b, "cot_trang", x_w_col - 0.14, y1 - cur_lintel_h, z_n_col - 0.14, x_w_col + 0.16, y1, Z_MAX, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", x_e_col - 0.16, y1 - cur_lintel_h, z_n_col - 0.14, x_e_col + 0.14, y1, Z_MAX, lo_bm, Color.WHITE, true)

	# Hệ dầm ngang trần hành lang cánh Tây & Đông (sâu 0.30m) + phào dầm biên đỉnh tường (0.20m) + đèn LED ốp trần tròn
	var side_beam_zs: Array[float] = []
	for idx_b in range(0, z_side_cols.size() - 1):
		var cz_b: float = z_side_cols[idx_b]
		side_beam_zs.append(cz_b)
		_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.30, cz_b - 0.14, x_w_col - 0.14, y1, cz_b + 0.14, lo_bm, Color.WHITE, true)
		_box_mm(b, "cot_trang", x_e_col + 0.14, y1 - 0.30, cz_b - 0.14, X_E_ROOM_START, y1, cz_b + 0.14, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.30, Z_MAX - 0.25, x_w_col - 0.14, y1, Z_MAX, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", x_e_col + 0.14, y1 - 0.30, Z_MAX - 0.25, X_E_ROOM_START, y1, Z_MAX, lo_bm, Color.WHITE, true)

	_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.20, Z_N_ROOM_END + 0.055, X_W_ROOM_END + 0.055, y1, z_side_cols[0] - 0.14, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", X_E_ROOM_START - 0.055, y1 - 0.20, Z_N_ROOM_END + 0.055, X_E_ROOM_START, y1, z_side_cols[0] - 0.14, lo_bm, Color.WHITE, true)
	for i_sb in range(side_beam_zs.size()):
		var sba: float = side_beam_zs[i_sb] + 0.14
		var sbb: float = (Z_MAX - 0.25) if i_sb == side_beam_zs.size() - 1 else (side_beam_zs[i_sb + 1] - 0.14)
		if sbb > sba + 0.05:
			_box_mm(b, "cot_trang", X_W_ROOM_END, y1 - 0.20, sba, X_W_ROOM_END + 0.055, y1, sbb, lo_bm, Color.WHITE, true)
			_box_mm(b, "cot_trang", X_E_ROOM_START - 0.055, y1 - 0.20, sba, X_E_ROOM_START, y1, sbb, lo_bm, Color.WHITE, true)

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
				_build_loggia_breeze_and_inox_x(b, za, zb, x_w_col, y0, y1 - cur_lintel_h, 1.0)
				_build_loggia_breeze_and_inox_x(b, za, zb, x_e_col, y0, y1 - cur_lintel_h, -1.0)
			else:
				_build_corridor_parapet_x(b, za, zb, x_w_col, y0, 1.0)
				_build_corridor_parapet_x(b, za, zb, x_e_col, y0, -1.0)
		else:
			if idx >= 1 and idx <= 3:
				_build_corridor_bench_x(b, za, zb, x_w_col, y0, 1.0)
				_build_corridor_bench_x(b, za, zb, x_e_col, y0, -1.0)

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

	var gaps_side: Array = [
		[-1.829, -0.573],
		[6.171, 7.427],
	]
	if show_stair_screens:
		# Chạy len đoạn lớp học [Z_N_ROOM_END + sk_t .. 10.68 - sk_t] + bọc len góc hồi 90° ôm trụ tường buồng thang nhô 0.30m (Góc 10 Action 2, 0% Z-fighting)
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, 10.68 - sk_t, gaps_side, X_W_ROOM_END, X_W_ROOM_END + sk_t, y0)
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, 10.68 - sk_t, gaps_side, X_E_ROOM_START - sk_t, X_E_ROOM_START, y0)

		_box_mm(b, "gach_len_tuong", X_W_ROOM_END, y0, 10.68 - sk_t, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 10.68, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_E_ROOM_START - 0.30 - sk_t, y0, 10.68 - sk_t, X_E_ROOM_START, y0 + 0.12, 10.68, lo_sk, Color.WHITE, false)

		_box_mm(b, "gach_len_tuong", X_W_ROOM_END + 0.30, y0, 10.68, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 11.15, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_W_ROOM_END + 0.30, y0, 13.80, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 14.35, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_E_ROOM_START - 0.30 - sk_t, y0, 10.68, X_E_ROOM_START - 0.30, y0 + 0.12, 11.15, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_E_ROOM_START - 0.30 - sk_t, y0, 13.80, X_E_ROOM_START - 0.30, y0 + 0.12, 14.35, lo_sk, Color.WHITE, false)

		_box_mm(b, "gach_len_tuong", X_W_ROOM_END, y0, 14.35, X_W_ROOM_END + 0.30 + sk_t, y0 + 0.12, 14.35 + sk_t, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_E_ROOM_START - 0.30 - sk_t, y0, 14.35, X_E_ROOM_START, y0 + 0.12, 14.35 + sk_t, lo_sk, Color.WHITE, false)

		var z_tail_end := (Z_MAX - 0.256) if f >= 1 else (Z_MAX - 0.004)
		_box_mm(b, "gach_len_tuong", X_W_ROOM_END, y0, 14.35 + sk_t, X_W_ROOM_END + sk_t, y0 + 0.12, z_tail_end, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", X_E_ROOM_START - sk_t, y0, 14.35 + sk_t, X_E_ROOM_START, y0 + 0.12, z_tail_end, lo_sk, Color.WHITE, false)
	else:
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, Z_MAX, gaps_side, X_W_ROOM_END, X_W_ROOM_END + sk_t, y0)
		_build_skirting_run_x(b, Z_N_ROOM_END + sk_t, Z_MAX, gaps_side, X_E_ROOM_START - sk_t, X_E_ROOM_START, y0)


func _build_corridor_parapet_z(b: Builder, x0: float, x1: float, z_c: float, y0: float) -> void:
	var span := x1 - x0
	if span < 0.15:
		return
	var lo_sk := Color(0.86, 0.84, 0.81)
	# a) Gờ chân sàn mỏng ±0.072u có lỗ thoát nước nhỏ lệch cạnh con kê (disjoint 100%, lộ nắng sân rõ từ hành lang, Góc 09)
	var mx := 0.5 * (x0 + x1)
	if span > 0.60:
		var sc_a := mx + 0.14
		var sc_b := minf(x1 - 0.04, sc_a + 0.055)
		_box_mm(b, "gach_len_tuong", x0, y0, z_c - 0.072, sc_a, y0 + 0.07, z_c + 0.072, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", sc_b, y0, z_c - 0.072, x1, y0 + 0.07, z_c + 0.072, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", sc_a, y0 + 0.034, z_c - 0.072, sc_b, y0 + 0.07, z_c + 0.072, lo_sk, Color.WHITE, true)
		_box_mm(b, "hoc_toi_thang", sc_a, y0 + 0.001, z_c - 0.070, sc_b, y0 + 0.034, z_c + 0.070, Color.WHITE, Color.WHITE, false)
	else:
		_box_mm(b, "gach_len_tuong", x0, y0, z_c - 0.072, x1, y0 + 0.07, z_c + 0.072, lo_sk, Color.WHITE, false)

	# b) Khe thoáng đáy hở xuyên sáng (y0 + 0.07 .. y0 + 0.18) + con kê nhỏ ±0.062u
	if span > 5.0:
		for t_blk: float in [1.0 / 3.0, 2.0 / 3.0]:
			var bx := lerpf(x0, x1, t_blk)
			_box_mm(b, "cot_trang", bx - 0.06, y0 + 0.07, z_c - 0.062, bx + 0.06, y0 + 0.18, z_c + 0.062, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", mx - 0.06, y0 + 0.07, z_c - 0.062, mx + 0.06, y0 + 0.18, z_c + 0.062, Color(0.86, 0.88, 0.92), Color.WHITE, false)

	# c) Tường lửng sơn hồng kem thanh mảnh ±0.068u (bottom = true)
	_box_mm(b, "seno_kem_hong", x0, y0 + 0.18, z_c - 0.068, x1, y0 + 0.77, z_c + 0.068, Color(0.92, 0.90, 0.89), Color.WHITE, true)

	# d) Mũ lan can đá mài vàng bo tròn bullnose 3 lớp mượt (y0 + 0.77 .. y0 + 0.84, đua 0.042u mỗi bên)
	var lo_cp := Color(0.93, 0.90, 0.85)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.77, z_c - 0.096, x1, y0 + 0.784, z_c + 0.096, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.784, z_c - 0.110, x1, y0 + 0.826, z_c + 0.110, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.826, z_c - 0.092, x1, y0 + 0.84, z_c + 0.092, lo_cp, Color.WHITE, false)

	# e) Tay vịn ống tròn đôi inox bóng + trụ inox ngắn & nắp bích bịt kín cả 2 đầu x0 (+X) và x1 (-X)
	_inox_tube_x(b, x0, x1, y0 + 0.95, z_c, 0.014)
	_inox_tube_x(b, x0, x1, y0 + 1.07, z_c, 0.022)
	var n_seg := clampi(int(roundf(span / 0.95)), 2, 7)
	for i in range(1, n_seg):
		var px := lerpf(x0, x1, float(i) / float(n_seg))
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(px, y0 + 0.84, z_c)), 8, 0.028, 0.024, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(px, y0 + 0.852, z_c)), 8, 0.015, 0.015, 0.218, Color(0.90, 0.94, 0.98), Color.WHITE, false)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x0, y0 + 1.07, z_c)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x1, y0 + 1.07, z_c)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x0, y0 + 0.95, z_c)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x1, y0 + 0.95, z_c)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)


func _build_corridor_parapet_x(b: Builder, z0: float, z1: float, x_c: float, y0: float, _dir_x: float) -> void:
	var span := z1 - z0
	if span < 0.15:
		return
	var lo_sk := Color(0.86, 0.84, 0.81)
	var mz := 0.5 * (z0 + z1)
	if span > 0.60:
		var sc_a := mz + 0.14
		var sc_b := minf(z1 - 0.04, sc_a + 0.055)
		_box_mm(b, "gach_len_tuong", x_c - 0.072, y0, z0, x_c + 0.072, y0 + 0.07, sc_a, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", x_c - 0.072, y0, sc_b, x_c + 0.072, y0 + 0.07, z1, lo_sk, Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", x_c - 0.072, y0 + 0.034, sc_a, x_c + 0.072, y0 + 0.07, sc_b, lo_sk, Color.WHITE, true)
		_box_mm(b, "hoc_toi_thang", x_c - 0.070, y0 + 0.001, sc_a, x_c + 0.070, y0 + 0.034, sc_b, Color.WHITE, Color.WHITE, false)
	else:
		_box_mm(b, "gach_len_tuong", x_c - 0.072, y0, z0, x_c + 0.072, y0 + 0.07, z1, lo_sk, Color.WHITE, false)

	if span > 5.0:
		for t_blk: float in [1.0 / 3.0, 2.0 / 3.0]:
			var bz := lerpf(z0, z1, t_blk)
			_box_mm(b, "cot_trang", x_c - 0.062, y0 + 0.07, bz - 0.06, x_c + 0.062, y0 + 0.18, bz + 0.06, Color(0.86, 0.88, 0.92), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", x_c - 0.062, y0 + 0.07, mz - 0.06, x_c + 0.062, y0 + 0.18, mz + 0.06, Color(0.86, 0.88, 0.92), Color.WHITE, false)

	_box_mm(b, "seno_kem_hong", x_c - 0.068, y0 + 0.18, z0, x_c + 0.068, y0 + 0.77, z1, Color(0.92, 0.90, 0.89), Color.WHITE, true)

	var lo_cp := Color(0.93, 0.90, 0.85)
	_box_mm(b, "da_mai_vang", x_c - 0.096, y0 + 0.77, z0, x_c + 0.096, y0 + 0.784, z1, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x_c - 0.110, y0 + 0.784, z0, x_c + 0.110, y0 + 0.826, z1, lo_cp, Color.WHITE, true)
	_box_mm(b, "da_mai_vang", x_c - 0.092, y0 + 0.826, z0, x_c + 0.092, y0 + 0.84, z1, lo_cp, Color.WHITE, false)

	_inox_tube_z(b, z0, z1, x_c, y0 + 0.95, 0.014)
	_inox_tube_z(b, z0, z1, x_c, y0 + 1.07, 0.022)
	var n_seg := clampi(int(roundf(span / 0.95)), 2, 7)
	for i in range(1, n_seg):
		var pz := lerpf(z0, z1, float(i) / float(n_seg))
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_c, y0 + 0.84, pz)), 8, 0.028, 0.024, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
		b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_c, y0 + 0.852, pz)), 8, 0.015, 0.015, 0.218, Color(0.90, 0.94, 0.98), Color.WHITE, false)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y0 + 1.07, z0)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x_c, y0 + 1.07, z1)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y0 + 0.95, z0)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x_c, y0 + 0.95, z1)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)


func _build_loggia_breeze_and_inox_x(
	b: Builder,
	z0: float,
	z1: float,
	x_c: float,
	y0: float,
	y_top_breeze: float,
	dir_x: float
) -> void:
	if z1 - z0 < 0.65:
		return
	var lo_br := Color(0.88, 0.90, 0.94)
	# a) Mảng bông gió trắng kịch dầm trần phía ngoài giáp sân (2x3 ô chéo đố dày dặn + 8 thanh lam ngang sát cột Nam, Góc 09: s016)
	var x_breeze := x_c + dir_x * 0.09
	var xb0 := x_breeze - 0.05
	var xb1 := x_breeze + 0.05
	var z_split := z1 - 0.56
	_box_mm(b, "lam_trang_sang", xb0, y0, z0, xb1, y0 + 0.07, z1, lo_br, Color.WHITE, false)

	var y_lo := y0 + 0.07
	var y_hi := y_top_breeze
	var cols_x := 2
	var rows_x := 3
	for c_i in range(cols_x + 1):
		var pz := lerpf(z0 + 0.042, z_split - 0.042, float(c_i) / float(cols_x))
		_box_mm(b, "lam_trang_sang", xb0, y_lo, pz - 0.0425, xb1, y_hi, pz + 0.0425, lo_br, Color.WHITE, false)
	for r_i in range(rows_x + 1):
		var py := lerpf(y_lo + 0.0525, y_hi - 0.0525, float(r_i) / float(rows_x))
		_box_mm(b, "lam_trang_sang", xb0 + 0.003, py - 0.0525, z0, xb1 - 0.003, py + 0.0525, z_split, lo_br, Color.WHITE, true)

	var step_z := (z_split - z0 - 0.084) / float(cols_x)
	var step_y := (y_hi - y_lo - 0.105) / float(rows_x)
	var diag_l := sqrt(step_z * step_z + step_y * step_y)
	var ang_b := atan2(step_y, step_z)
	for c_i in cols_x:
		var czm := z0 + 0.042 + step_z * (float(c_i) + 0.5)
		for r_i in rows_x:
			var cym := y_lo + 0.0525 + step_y * (float(r_i) + 0.5)
			b.box("lam_trang_sang", Transform3D(Basis(Vector3.RIGHT, ang_b), Vector3(x_breeze + 0.002, cym, czm)), Vector3(0.080, 0.072, diag_l), lo_br, Color.WHITE, true)
			b.box("lam_trang_sang", Transform3D(Basis(Vector3.RIGHT, -ang_b), Vector3(x_breeze - 0.002, cym, czm)), Vector3(0.080, 0.072, diag_l), lo_br, Color.WHITE, true)

	# Khung 8 thanh lam ngang sát cột Nam [z_split .. z1]
	_box_mm(b, "lam_trang_sang", xb0, y_lo, z1 - 0.075, xb1, y_hi, z1, lo_br, Color.WHITE, false)
	_box_mm(b, "lam_trang_sang", xb0 + 0.003, y_hi - 0.065, z_split, xb1 - 0.003, y_hi, z1 - 0.075, lo_br, Color.WHITE, true)
	for l_i in range(1, 9):
		var ly := lerpf(y_lo, y_hi - 0.065, float(l_i) / 9.0)
		_box_mm(b, "lam_trang_sang", xb0 + 0.003, ly - 0.024, z_split, xb1 - 0.003, ly + 0.024, z1 - 0.075, lo_br, Color.WHITE, true)

	# b) Lan can inox song đứng phía trong hành lang có gờ chân sàn + giằng ngang giữa thân y0+0.54 + nẹp dưới tay vịn (s016)
	var x_inox := x_c - dir_x * 0.10
	var lo_in := Color(0.90, 0.94, 0.98)
	_box_mm(b, "gach_len_tuong", x_inox - 0.038, y0, z0, x_inox + 0.038, y0 + 0.032, z1, Color(0.90, 0.88, 0.86), Color.WHITE, false)
	_inox_tube_z(b, z0, z1, x_inox, y0 + 0.985, 0.022)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_inox, y0 + 0.985, z0)), 8, 0.030, 0.030, 0.014, lo_in, Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(x_inox, y0 + 0.985, z1)), 8, 0.030, 0.030, 0.014, lo_in, Color.WHITE, true)
	_box_mm(b, "inox_bong", x_inox - 0.013, y0 + 0.11, z0, x_inox + 0.013, y0 + 0.134, z1, lo_in, Color.WHITE, true)
	_box_mm(b, "inox_bong", x_inox - 0.012, y0 + 0.53, z0, x_inox + 0.012, y0 + 0.554, z1, lo_in, Color.WHITE, true)
	_box_mm(b, "inox_bong", x_inox - 0.012, y0 + 0.942, z0, x_inox + 0.012, y0 + 0.960, z1, lo_in, Color.WHITE, true)
	var n_p := 3
	for p_i in range(n_p + 1):
		var pz_p := lerpf(z0 + 0.06, z1 - 0.06, float(p_i) / float(n_p))
		_box_mm(b, "inox_bong", x_inox - 0.028, y0 + 0.032, pz_p - 0.028, x_inox + 0.028, y0 + 0.044, pz_p + 0.028, lo_in, Color.WHITE, false)
		_box_mm(b, "inox_bong", x_inox - 0.014, y0 + 0.044, pz_p - 0.014, x_inox + 0.014, y0 + 0.965, pz_p + 0.014, lo_in, Color.WHITE, false)
	var bay_l := (z1 - z0 - 0.12) / float(n_p)
	var n_sub := maxi(1, int(roundf(bay_l / 0.135)) - 1)
	for p_i in n_p:
		var pza := lerpf(z0 + 0.06, z1 - 0.06, float(p_i) / float(n_p))
		var pzb := lerpf(z0 + 0.06, z1 - 0.06, float(p_i + 1) / float(n_p))
		for s_i in range(1, n_sub + 1):
			var sz_b := lerpf(pza, pzb, float(s_i) / float(n_sub + 1))
			b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(x_inox, y0 + 0.134, sz_b)), 6, 0.009, 0.009, 0.808, lo_in, Color.WHITE, false)


func _build_corridor_bench_z(b: Builder, x0: float, x1: float, z_c: float, y0: float, dir_z_out: float = 1.0) -> void:
	var span := x1 - x0
	if span < 0.25:
		return
	var z_curb0 := minf(z_c + dir_z_out * 0.03, z_c + dir_z_out * 0.16)
	var z_curb1 := maxf(z_c + dir_z_out * 0.03, z_c + dir_z_out * 0.16)
	var z_fr0 := minf(z_c - dir_z_out * 0.16, z_c + dir_z_out * 0.03)
	var z_fr1 := maxf(z_c - dir_z_out * 0.16, z_c + dir_z_out * 0.03)
	# Gờ chắn thấp lùi về mép sân để mở sâu 3 ô thoáng chữ nhật xuyên sáng từ lòng hành lang (Góc 08: IMG_5265)
	_box_mm(b, "cot_trang", x0, y0, z_curb0, x1, y0 + 0.11, z_curb1, Color(0.84, 0.86, 0.90), Color.WHITE, false)
	if span >= 2.0:
		_box_mm(b, "cot_trang", x0, y0 + 0.28, z_c - 0.13, x0 + 0.04, y0 + 0.37, z_c + 0.13, Color(0.80, 0.83, 0.88), Color.WHITE, true)
		_box_mm(b, "cot_trang", x1 - 0.04, y0 + 0.28, z_c - 0.13, x1, y0 + 0.37, z_c + 0.13, Color(0.80, 0.83, 0.88), Color.WHITE, true)
		for t_l: float in [0.33, 0.67]:
			var px := lerpf(x0, x1, t_l)
			_box_mm(b, "cot_trang", px - 0.08, y0, z_fr0, px + 0.08, y0 + 0.37, z_fr1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
			_box_mm(b, "cot_trang", px - 0.08, y0 + 0.11, z_curb0, px + 0.08, y0 + 0.37, z_curb1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	elif span >= 0.70:
		_box_mm(b, "cot_trang", x0, y0, z_fr0, x0 + 0.08, y0 + 0.37, z_fr1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x0, y0 + 0.11, z_curb0, x0 + 0.08, y0 + 0.37, z_curb1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
		_box_mm(b, "cot_trang", x1 - 0.08, y0, z_fr0, x1, y0 + 0.37, z_fr1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x1 - 0.08, y0 + 0.11, z_curb0, x1, y0 + 0.37, z_curb1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", x0, y0, z_fr0, x1, y0 + 0.37, z_fr1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x0, y0 + 0.11, z_curb0, x1, y0 + 0.37, z_curb1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	# Mặt ghế đá mài vàng dày 0.08m đua mũi trước/sau (bottom = true)
	_box_mm(b, "da_mai_vang", x0, y0 + 0.37, z_c - 0.21, x1, y0 + 0.45, z_c + 0.21, Color(0.84, 0.80, 0.73), Color.WHITE, true)


func _build_corridor_bench_x(b: Builder, z0: float, z1: float, x_c: float, y0: float, dir_x_out: float = 1.0) -> void:
	var span := z1 - z0
	if span < 0.25:
		return
	var x_curb0 := minf(x_c + dir_x_out * 0.03, x_c + dir_x_out * 0.16)
	var x_curb1 := maxf(x_c + dir_x_out * 0.03, x_c + dir_x_out * 0.16)
	var x_fr0 := minf(x_c - dir_x_out * 0.16, x_c + dir_x_out * 0.03)
	var x_fr1 := maxf(x_c - dir_x_out * 0.16, x_c + dir_x_out * 0.03)
	_box_mm(b, "cot_trang", x_curb0, y0, z0, x_curb1, y0 + 0.11, z1, Color(0.84, 0.86, 0.90), Color.WHITE, false)
	if span >= 2.0:
		_box_mm(b, "cot_trang", x_c - 0.13, y0 + 0.28, z0, x_c + 0.13, y0 + 0.37, z0 + 0.04, Color(0.80, 0.83, 0.88), Color.WHITE, true)
		_box_mm(b, "cot_trang", x_c - 0.13, y0 + 0.28, z1 - 0.04, x_c + 0.13, y0 + 0.37, z1, Color(0.80, 0.83, 0.88), Color.WHITE, true)
		for t_l: float in [0.33, 0.67]:
			var pz := lerpf(z0, z1, t_l)
			_box_mm(b, "cot_trang", x_fr0, y0, pz - 0.08, x_fr1, y0 + 0.37, pz + 0.08, Color(0.76, 0.79, 0.85), Color.WHITE, false)
			_box_mm(b, "cot_trang", x_curb0, y0 + 0.11, pz - 0.08, x_curb1, y0 + 0.37, pz + 0.08, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	elif span >= 0.70:
		_box_mm(b, "cot_trang", x_fr0, y0, z0, x_fr1, y0 + 0.37, z0 + 0.08, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_curb0, y0 + 0.11, z0, x_curb1, y0 + 0.37, z0 + 0.08, Color(0.80, 0.83, 0.88), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_fr0, y0, z1 - 0.08, x_fr1, y0 + 0.37, z1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_curb0, y0 + 0.11, z1 - 0.08, x_curb1, y0 + 0.37, z1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	else:
		_box_mm(b, "cot_trang", x_fr0, y0, z0, x_fr1, y0 + 0.37, z1, Color(0.76, 0.79, 0.85), Color.WHITE, false)
		_box_mm(b, "cot_trang", x_curb0, y0 + 0.11, z0, x_curb1, y0 + 0.37, z1, Color(0.80, 0.83, 0.88), Color.WHITE, false)
	_box_mm(b, "da_mai_vang", x_c - 0.21, y0 + 0.37, z0, x_c + 0.21, y0 + 0.45, z1, Color(0.84, 0.80, 0.73), Color.WHITE, true)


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
	_box_mm(b, "thep_ma_kem", cx - 0.036, y0 + 0.965, z_wall + dir_z * 0.040, cx - 0.008, y0 + 1.015, z_wall + dir_z * 0.047, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "thep_ma_kem", cx + 0.008, y0 + 0.965, z_wall + dir_z * 0.048, cx + 0.036, y0 + 1.015, z_wall + dir_z * 0.053, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "inox_bong", cx - 0.024, y0 + 0.983, z_wall + dir_z * 0.047, cx + 0.022, y0 + 0.997, z_wall + dir_z * 0.054, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	_box_mm(b, "inox_bong", cx + 0.009, y0 + 0.960, z_wall + dir_z * 0.049, cx + 0.023, y0 + 0.984, z_wall + dir_z * 0.055, Color(0.88, 0.92, 0.96), Color.WHITE, false)
	_box_mm(b, "da_mai_vang", cx + 0.005, y0 + 0.928, z_wall + dir_z * 0.048, cx + 0.027, y0 + 0.962, z_wall + dir_z * 0.060, Color(0.76, 0.68, 0.52), Color(0.92, 0.84, 0.66), true)
	_box_mm(b, "thep_ma_kem", cx + 0.009, y_leaf_bot + 0.01, z_wall + dir_z * 0.048, cx + 0.021, y_leaf_bot + 0.14, z_wall + dir_z * 0.055, Color(0.76, 0.80, 0.86), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", cx + 0.009, y_leaf_top - 0.14, z_wall + dir_z * 0.048, cx + 0.021, y_leaf_top - 0.01, z_wall + dir_z * 0.055, Color(0.76, 0.80, 0.86), Color.WHITE, false)

	# 5. Biển tên lớp học 'bang_cong_xanh' (0.34 x 0.14m) nâng lên y0 + 2.440 lộ trọn 4 viền trắng + ký tự pixel-art "PHÒNG / 18"
	var c_sign := cx + sign_side * 0.14
	_box_mm(b, "cot_trang", c_sign - 0.17, y0 + 2.440, z_wall, c_sign + 0.17, y0 + 2.580, z_wall + dir_z * 0.016, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", c_sign - 0.156, y0 + 2.454, z_wall + dir_z * 0.016, c_sign + 0.156, y0 + 2.566, z_wall + dir_z * 0.023, Color(0.92, 0.95, 1.0), Color.WHITE, true)
	for k_ch in 5:
		var x_ch := c_sign - 0.076 + float(k_ch) * 0.032
		_box_mm(b, "cot_trang", x_ch, y0 + 2.520, z_wall + dir_z * 0.023, x_ch + 0.024, y0 + 2.542, z_wall + dir_z * 0.027, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "cot_trang", c_sign - 0.030, y0 + 2.468, z_wall + dir_z * 0.023, c_sign - 0.010, y0 + 2.502, z_wall + dir_z * 0.027, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "cot_trang", c_sign + 0.004, y0 + 2.468, z_wall + dir_z * 0.023, c_sign + 0.030, y0 + 2.502, z_wall + dir_z * 0.027, Color.WHITE, Color.WHITE, true)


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

	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.040, y0 + 0.965, cz - 0.036, x_wall + dir_x * 0.047, y0 + 1.015, cz - 0.008, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y0 + 0.965, cz + 0.008, x_wall + dir_x * 0.053, y0 + 1.015, cz + 0.036, Color(0.78, 0.82, 0.88), Color.WHITE, true)
	_box_mm(b, "inox_bong", x_wall + dir_x * 0.047, y0 + 0.983, cz - 0.024, x_wall + dir_x * 0.054, y0 + 0.997, cz + 0.022, Color(0.88, 0.92, 0.96), Color.WHITE, true)
	_box_mm(b, "inox_bong", x_wall + dir_x * 0.049, y0 + 0.960, cz + 0.009, x_wall + dir_x * 0.055, y0 + 0.984, cz + 0.023, Color(0.88, 0.92, 0.96), Color.WHITE, false)
	_box_mm(b, "da_mai_vang", x_wall + dir_x * 0.048, y0 + 0.928, cz + 0.005, x_wall + dir_x * 0.060, y0 + 0.962, cz + 0.027, Color(0.76, 0.68, 0.52), Color(0.92, 0.84, 0.66), true)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y_leaf_bot + 0.01, cz + 0.009, x_wall + dir_x * 0.055, y_leaf_bot + 0.14, cz + 0.021, Color(0.76, 0.80, 0.86), Color.WHITE, false)
	_box_mm(b, "thep_ma_kem", x_wall + dir_x * 0.048, y_leaf_top - 0.14, cz + 0.009, x_wall + dir_x * 0.055, y_leaf_top - 0.01, cz + 0.021, Color(0.76, 0.80, 0.86), Color.WHITE, false)

	var c_sign := cz + sign_side * 0.14
	_box_mm(b, "cot_trang", x_wall, y0 + 2.440, c_sign - 0.17, x_wall + dir_x * 0.016, y0 + 2.580, c_sign + 0.17, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", x_wall + dir_x * 0.016, y0 + 2.454, c_sign - 0.156, x_wall + dir_x * 0.023, y0 + 2.566, c_sign + 0.156, Color(0.92, 0.95, 1.0), Color.WHITE, true)
	for k_ch in 5:
		var z_ch := c_sign - 0.076 + float(k_ch) * 0.032
		_box_mm(b, "cot_trang", x_wall + dir_x * 0.023, y0 + 2.520, z_ch, x_wall + dir_x * 0.027, y0 + 2.542, z_ch + 0.024, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "cot_trang", x_wall + dir_x * 0.023, y0 + 2.468, c_sign - 0.030, x_wall + dir_x * 0.027, y0 + 2.502, c_sign - 0.010, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "cot_trang", x_wall + dir_x * 0.023, y0 + 2.468, c_sign + 0.004, x_wall + dir_x * 0.027, y0 + 2.502, c_sign + 0.030, Color.WHITE, Color.WHITE, true)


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
	var f_t := 0.14
	if is_ground:
		# Tầng 1: Cửa xếp mạ kẽm inox_bong gấp nếp ziczac chữ V xuyên thoáng vào cầu thang chữ Y (Góc 06)
		var gz0 := z_w - 0.145
		var gz1 := z_w - 0.065
		var g_mid := 0.5 * (gz0 + gz1)
		var lo_m := Color(0.86, 0.90, 0.96)
		var hi_m := Color.WHITE
		var gx0 := x0 + 0.048
		var gx1 := x1 - 0.048
		var y_trans := y0 + 2.04

		# 2 trụ khung bao hộp đứng bịt kín khe 3cm hai bên + ray trượt sàn rãnh đôi + máng ray treo & ray đỉnh
		_box_mm(b, "inox_bong", x0, y0, gz0, gx0, h_top, gz1, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", gx1, y0, gz0, x1, h_top, gz1, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", gx0, y0 + 0.004, gz0, gx1, y0 + 0.022, gz1, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", gx0, y0 + 0.022, gz0, gx1, y0 + 0.038, gz0 + 0.018, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", gx0, y0 + 0.022, gz1 - 0.018, gx1, y0 + 0.038, gz1, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", gx0, y_trans - 0.032, gz0, gx1, y_trans + 0.028, gz1, lo_m, hi_m, true)
		_box_mm(b, "inox_bong", gx0, h_top - 0.045, gz0, gx1, h_top, gz1, lo_m, hi_m, true)

		# Phần cửa xếp dưới: 22 lá U đứng chiều sâu gọn 0.024u lệch ziczac trước/sau + 2 thanh cái khóa đôi + 5 tầng nhíp chéo mảnh
		var n_leaf := 22
		for i in range(n_leaf + 1):
			if i == n_leaf / 2:
				continue
			var px := lerpf(gx0 + 0.02, gx1 - 0.02, float(i) / float(n_leaf))
			var z_c := g_mid + (0.011 if (i % 2 == 0) else -0.011)
			_box_mm(b, "inox_bong", px - 0.009, y0 + 0.038, z_c - 0.012, px + 0.009, y_trans - 0.032, z_c + 0.012, lo_m, hi_m, false)

		var x_ctr := 0.5 * (gx0 + gx1)
		_box_mm(b, "inox_bong", x_ctr - 0.040, y0 + 0.038, g_mid - 0.018, x_ctr - 0.012, y_trans - 0.032, g_mid + 0.018, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", x_ctr + 0.012, y0 + 0.038, g_mid - 0.018, x_ctr + 0.040, y_trans - 0.032, g_mid + 0.018, lo_m, hi_m, false)
		_box_mm(b, "inox_bong", x_ctr - 0.052, y0 + 0.96, g_mid - 0.026, x_ctr + 0.052, y0 + 1.12, g_mid + 0.026, Color(0.80, 0.85, 0.92), hi_m, true)

		var cell_w := (gx1 - gx0 - 0.04) / float(n_leaf)
		var n_bands := 5
		var band_h := (y_trans - y0 - 0.14) / float(n_bands)
		var ang_g := atan2(band_h * 0.72, cell_w)
		var diag_g := sqrt(cell_w * cell_w + (band_h * 0.72) * (band_h * 0.72))
		for b_i in n_bands:
			var by_c := y0 + 0.07 + band_h * (float(b_i) + 0.5)
			for i in n_leaf:
				var xc := gx0 + 0.02 + cell_w * (float(i) + 0.5)
				b.box("inox_bong", Transform3D(Basis(Vector3.BACK, ang_g), Vector3(xc, by_c, g_mid + 0.005)), Vector3(diag_g, 0.011, 0.008), lo_m, hi_m, true)
				b.box("inox_bong", Transform3D(Basis(Vector3.BACK, -ang_g), Vector3(xc, by_c, g_mid - 0.005)), Vector3(diag_g, 0.011, 0.008), lo_m, hi_m, true)
				_box_mm(b, "inox_bong", xc - 0.008, by_c - 0.008, g_mid - 0.011, xc + 0.008, by_c + 0.008, g_mid + 0.011, Color(0.78, 0.84, 0.90), hi_m, true)

		# Phần ô thoáng trên: 2 đố hộp đứng chia 3 khoang + thanh giằng ngang giữa + 36 song đứng mạ kẽm mảnh
		for div_i in range(1, 3):
			var dx := lerpf(gx0, gx1, float(div_i) / 3.0)
			_box_mm(b, "inox_bong", dx - 0.018, y_trans + 0.028, gz0 + 0.008, dx + 0.018, h_top - 0.045, gz1 - 0.008, lo_m, hi_m, false)
		var y_tr_tie := 0.5 * (y_trans + 0.028 + h_top - 0.045)
		_box_mm(b, "inox_bong", gx0, y_tr_tie - 0.007, g_mid - 0.010, gx1, y_tr_tie + 0.007, g_mid + 0.010, lo_m, hi_m, true)
		var n_top_bars := 36
		for t_i in range(1, n_top_bars):
			if t_i == 12 or t_i == 24:
				continue
			var tx := lerpf(gx0, gx1, float(t_i) / float(n_top_bars))
			_box_mm(b, "inox_bong", tx - 0.006, y_trans + 0.028, g_mid - 0.006, tx + 0.006, h_top - 0.045, g_mid + 0.006, lo_m, hi_m, false)

	# Khung đại sảnh trắng cot_trang bao 3 cạnh (cột đứng dừng tại h_top 0% Z-fighting với lanh-tô + bọc chỉ trắng hốc trong)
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
		_tri_auto(b, "seno_kem_hong", Vector3(sx_a, y_eave, z_out), Vector3(sx_a, y_eave, z_in), Vector3(sx_a, y_attach + thick, z_in), Vector3.LEFT, Color(0.90, 0.88, 0.88), Color(0.90, 0.88, 0.88), Color.WHITE)
		_tri_auto(b, "seno_kem_hong", Vector3(sx_b, y_eave, z_out), Vector3(sx_b, y_attach + thick, z_in), Vector3(sx_b, y_eave, z_in), Vector3.RIGHT, Color(0.90, 0.88, 0.88), Color.WHITE, Color(0.90, 0.88, 0.88))
		_box_mm(b, "seno_kem_hong", sx_a, y_eave - 0.020, z_out, sx_b, y_eave, z_in, Color(0.88, 0.86, 0.86), Color.WHITE, true)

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
	z0: float, z1: float
) -> void:
	var dx := xb - xa
	var dy := yb - ya
	var seg_len := sqrt(dx * dx + dy * dy)
	if seg_len < 0.002:
		return
	var ang := atan2(dy, dx)
	var c := Vector3(0.5 * (xa + xb), 0.5 * (ya + yb), 0.5 * (z0 + z1))
	b.box(key, Transform3D(Basis(Vector3.BACK, ang), c), Vector3(seg_len, thick, absf(z1 - z0)), Color(0.74, 0.80, 0.89), Color.WHITE, true)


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

	if ch == "I":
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
	elif ch == "O":
		_box_mm(b, k, x0, y0 + t, z0, x0 + t, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x1 - t, y0 + t, z0, x1, y1 - t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y1 - t, z0, x1 - 0.25 * t, y1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, x0 + 0.25 * t, y0, z0, x1 - 0.25 * t, y0 + t, z1, lo_tx, Color.WHITE, true)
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
	elif ch == "Y":
		_xy_stroke_3d(b, k, x0 + 0.45 * t, y1, xc, yc - 0.05 * t, t * 0.95, z0, z1)
		_xy_stroke_3d(b, k, x1 - 0.45 * t, y1, xc, yc - 0.05 * t, t * 0.95, z0, z1)
		_box_mm(b, k, xc - 0.5 * t, y0, z0, xc + 0.5 * t, yc, z1, lo_tx, Color.WHITE, true)

	# Dấu tiếng Việt 3D (hạ dấu nặng xuống y0 - 1.72*t tạo khe xanh ~1 texel tách rời đáy chữ Ọ, Ậ; bottom = true toàn bộ)
	if diac.contains("^"):
		var y_hat_lo := y1 + 0.55 * t
		var y_hat_hi := y1 + 2.15 * t
		_xy_stroke_3d(b, k, xc - 0.34 * w, y_hat_lo, xc + 0.02 * w, y_hat_hi, 0.72 * t, z0, z1)
		_xy_stroke_3d(b, k, xc - 0.02 * w, y_hat_hi, xc + 0.34 * w, y_hat_lo, 0.72 * t, z0, z1)
	if diac.contains("~"):
		var y_tl := y1 + 2.95 * t
		_xy_stroke_3d(b, k, xc - 0.30 * w, y_tl - 0.22 * t, xc, y_tl + 0.32 * t, 0.62 * t, z0, z1)
		_xy_stroke_3d(b, k, xc - 0.04 * w, y_tl + 0.30 * t, xc + 0.30 * w, y_tl + 0.05 * t, 0.62 * t, z0, z1)
	if diac.contains("'"):
		_xy_stroke_3d(b, k, xc + 0.12 * w, y1 + 2.25 * t, xc + 0.44 * w, y1 + 3.45 * t, 0.66 * t, z0, z1)
	if diac.contains("u"):
		var y_br0 := y1 + 0.65 * t
		var y_br1 := y1 + 1.95 * t
		_box_mm(b, k, xc - 0.28 * w, y_br0, z0, xc + 0.28 * w, y_br0 + 0.68 * t, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc - 0.32 * w, y_br0 + 0.40 * t, z0, xc - 0.32 * w + 0.68 * t, y_br1, z1, lo_tx, Color.WHITE, true)
		_box_mm(b, k, xc + 0.32 * w - 0.68 * t, y_br0 + 0.40 * t, z0, xc + 0.32 * w, y_br1, z1, lo_tx, Color.WHITE, true)
	if diac.contains("."):
		var ds := 1.04 * t
		_box_mm(b, k, xc - 0.5 * ds, y0 - 1.72 * t, z0, xc + 0.5 * ds, y0 - 1.72 * t + ds, z1, lo_tx, Color.WHITE, true)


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
			var cw := (t * 1.35) if ch == "I" else ((w_norm * 0.78) if (ch == "-" or ch == "*") else w_norm)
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
			var cw := (t * 1.35) if ch == "I" else ((w_norm * 0.78) if (ch == "-" or ch == "*") else w_norm)
			_draw_vn_glyph_3d(b, ch, diac, cur_x, y_base, cw, h, t, z0, z1)
			cur_x += cw
			if idx + 1 < tokens.size():
				var nxt: Array = tokens[idx + 1]
				var nxt_ch: String = nxt[0]
				if nxt_ch != " ":
					cur_x += char_gap


func _build_portico_motto_3d(b: Builder, y_base: float, z_face: float) -> void:
	# TIÊN HỌC LỄ - HẬU HỌC VĂN (Góc 05)
	var tokens: Array = [
		["T", ""], ["I", ""], ["E", "^"], ["N", ""], [" ", ""],
		["H", ""], ["O", "."], ["C", ""], [" ", ""],
		["L", ""], ["E", "^~"], [" ", ""],
		["-", ""], [" ", ""],
		["H", ""], ["A", "^."], ["U", ""], [" ", ""],
		["H", ""], ["O", "."], ["C", ""], [" ", ""],
		["V", ""], ["A", "u"], ["N", ""],
	]
	_build_vn_token_line_3d(b, tokens, 0.0, y_base, 0.22, 0.178, 0.036, 0.055, 0.155, z_face, z_face + 0.048)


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

		# Khung tường ô thoáng đầu Nam hành lang Tầng 2 & Tầng 3 chuẩn s015..s017 (0% Z-fighting với dầm trần y_ceil_f - 0.30, Góc 09)
		for f in range(1, f_cnt):
			var yf := h_plinth + float(f) * h_floor
			var lx0 := loggia_x0 if loggia_x0 < 0.0 else (loggia_x0 + 0.38)
			var lx1 := (loggia_x1 - 0.38) if loggia_x0 < 0.0 else loggia_x1
			var y_ceil_f := yf + h_floor - slab_h
			var y_beam_bot := y_ceil_f - 0.30
			var y_lin_lo := y_ceil_f - 0.46
			var lo_wk := Color(0.92, 0.91, 0.92)
			var wx0 := (lx0 + 0.36) if loggia_x0 < 0.0 else (lx0 + 0.16)
			var wx1 := (lx1 - 0.16) if loggia_x0 < 0.0 else (lx1 - 0.36)
			var wx_mid := 0.5 * (wx0 + wx1)
			var z_par := Z_MAX - 0.12

			# Tường lanh-tô dừng tại đáy dầm trần y_beam_bot + 2 má tường bất đối xứng + bệ tường dưới cao 0.62m + len chân tường
			_box_mm(b, "tuong_kem", lx0, y_lin_lo, Z_MAX - 0.24, lx1, y_beam_bot, Z_MAX, lo_wk, Color.WHITE, true)
			_box_mm(b, "tuong_kem", lx0, yf + 0.62, Z_MAX - 0.24, wx0, y_lin_lo, Z_MAX, lo_wk, Color.WHITE, false)
			_box_mm(b, "tuong_kem", wx1, yf + 0.62, Z_MAX - 0.24, lx1, y_lin_lo, Z_MAX, lo_wk, Color.WHITE, false)
			_box_mm(b, "tuong_kem", lx0, yf, Z_MAX - 0.24, lx1, yf + 0.62, Z_MAX, lo_wk, Color.WHITE, false)
			_box_mm(b, "gach_len_tuong", lx0, yf, Z_MAX - 0.256, lx1, yf + 0.12, Z_MAX - 0.24, Color(0.86, 0.84, 0.81), Color.WHITE, false)

			# Viền bệ cửa trắng + khe sáng hở dưới thanh đá mài vàng treo + ống đôi inox kín nắp bích 2 đầu
			_box_mm(b, "cot_trang", wx0, yf + 0.62, Z_MAX - 0.248, wx1, yf + 0.655, Z_MAX + 0.008, lo_tr, Color.WHITE, true)
			_box_mm(b, "cot_trang", wx_mid - 0.04, yf + 0.655, z_par - 0.06, wx_mid + 0.04, yf + 0.745, z_par + 0.06, lo_tr, Color.WHITE, false)
			_box_mm(b, "da_mai_vang", wx0, yf + 0.745, z_par - 0.092, wx1, yf + 0.762, z_par + 0.092, Color(0.93, 0.90, 0.85), Color.WHITE, true)
			_box_mm(b, "da_mai_vang", wx0, yf + 0.762, z_par - 0.106, wx1, yf + 0.832, z_par + 0.106, Color(0.93, 0.90, 0.85), Color.WHITE, true)
			_box_mm(b, "da_mai_vang", wx0, yf + 0.832, z_par - 0.090, wx1, yf + 0.850, z_par + 0.090, Color(0.93, 0.90, 0.85), Color.WHITE, false)
			_inox_tube_x(b, wx0, wx1, yf + 0.94, z_par, 0.013)
			_inox_tube_x(b, wx0, wx1, yf + 1.04, z_par, 0.022)
			b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(wx_mid, yf + 0.850, z_par)), 8, 0.026, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis.IDENTITY, Vector3(wx_mid, yf + 0.862, z_par)), 8, 0.014, 0.014, 0.178, Color(0.90, 0.94, 0.98), Color.WHITE, false)
			b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(wx0, yf + 1.04, z_par)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(wx1, yf + 1.04, z_par)), 8, 0.030, 0.030, 0.014, Color(0.88, 0.92, 0.96), Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(wx0, yf + 0.94, z_par)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(wx1, yf + 0.94, z_par)), 8, 0.022, 0.022, 0.012, Color(0.88, 0.92, 0.96), Color.WHITE, true)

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

		# Ống PVC thoát nước ban công dọc mép Nam trụ cửa xếp + phễu thu + măng sông + co 45° có lòng miệng ống tối (s013 & IMG_5291)
		var z_pipe_st := 14.13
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

			# Cụm ống gen điện đứng + đèn tròn nhỏ ốp chính giữa trán hộp Cấp 1 (z = 12.45, mặt x_b1)
			_box_mm(b, "ong_pvc_trang", minf(x_b1, x_b1 + side * 0.018), y_low_lo, 12.441, maxf(x_b1, x_b1 + side * 0.018), y_low_lo + 0.36, 12.459, Color(0.88, 0.90, 0.94), Color.WHITE, true)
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


func _build_central_portico(b: Builder, hp: float, hf: float) -> void:
	var px0 := -3.05
	var px1 := 3.05
	var pz_back := Z_N_CORR_END # -3.75
	var pz_deck := -0.05
	var pz_front := 0.65
	var lo_p := Color(0.78, 0.76, 0.80)
	var lo_c := Color(0.90, 0.91, 0.94)

	# 1. Nền sảnh lát gạch kem 40x40cm + mũi sàn & 3 bậc tam cấp phối thảm đá mài 2 tông Đỏ - Vàng chuẩn IMG_5268.jpg (bỏ tai bậc răng cưa)
	_box_mm(b, "bac_tam_cap", px0, 0.0, pz_back, px1, hp - 0.05, pz_deck, lo_p, Color.WHITE, true)
	_box_mm(b, "gach_hanh_lang_kem", px0, hp - 0.05, pz_back, px1, hp, pz_deck - 0.04, Color(0.98, 0.96, 0.93), Color.WHITE, false)
	_box_mm(b, "da_mai_do", -2.10, hp - 0.042, pz_deck - 0.04, 2.10, hp + 0.002, pz_deck + 0.026, Color(0.92, 0.88, 0.84), Color.WHITE, true)
	for sx_d: float in [-1.0, 1.0]:
		_box_mm(b, "da_mai_vang", minf(sx_d * 2.10, sx_d * 3.07), hp - 0.042, pz_deck - 0.04, maxf(sx_d * 2.10, sx_d * 3.07), hp + 0.002, pz_deck + 0.026, Color(0.92, 0.88, 0.80), Color.WHITE, true)

	for s in 3:
		var ys0 := hp * float(2 - s) / 3.0
		var ys1 := hp * float(3 - s) / 3.0
		var sz0 := lerpf(pz_deck, pz_front, float(s) / 3.0)
		var sz1 := lerpf(pz_deck, pz_front, float(s + 1) / 3.0)
		_box_mm(b, "co_bac_trang_kem", px0, ys0, sz0, px1, ys1 - 0.036, sz1 - 0.034, Color(0.86, 0.85, 0.84), Color.WHITE, false)
		_box_mm(b, "co_bac_trang_kem", px0, ys0, sz1 - 0.034, px1, ys1 - 0.038, sz1, Color(0.84, 0.83, 0.82), Color.WHITE, false)
		_box_mm(b, "da_mai_do", -2.10, ys1 - 0.036, sz0, 2.10, ys1, sz1 - 0.034, Color(0.94, 0.92, 0.90), Color.WHITE, false)
		_box_mm(b, "da_mai_do", -2.10, ys1 - 0.038, sz1 - 0.034, 2.10, ys1 + 0.002, sz1 + 0.026, Color(0.90, 0.86, 0.82), Color.WHITE, true)
		for sx_t: float in [-1.0, 1.0]:
			_box_mm(b, "da_mai_vang", minf(sx_t * 2.10, sx_t * 3.05), ys1 - 0.036, sz0, maxf(sx_t * 2.10, sx_t * 3.05), ys1, sz1 - 0.034, Color(0.94, 0.90, 0.84), Color.WHITE, false)
			_box_mm(b, "da_mai_vang", minf(sx_t * 2.10, sx_t * 3.07), ys1 - 0.038, sz1 - 0.034, maxf(sx_t * 2.10, sx_t * 3.07), ys1 + 0.002, sz1 + 0.026, Color(0.90, 0.85, 0.78), Color.WHITE, true)

	# 2. Cặp trụ kép thanh thoát |x| in [2.68..3.04] phân lớp AO trước/sau + băng ghế đá mài vàng nối mạch (IMG_5282 & IMG_5264)
	var y_beam_lo := hp + hf + 0.16
	var y_beam_hi := y_beam_lo + 0.48
	var lo_sk_p := Color(0.86, 0.84, 0.81)
	for sx: float in [-1.0, 1.0]:
		var x_c0 := minf(sx * 2.68, sx * 3.04)
		var x_c1 := maxf(sx * 2.68, sx * 3.04)
		var x_sk0 := minf(sx * 2.666, sx * 3.054)
		var x_sk1 := maxf(sx * 2.666, sx * 3.054)
		var x_cp0 := minf(sx * 2.65, sx * 3.06)
		var x_cp1 := maxf(sx * 2.65, sx * 3.06)

		# Trụ trước góc sảnh (trắng sáng bắt nắng + cổ len gạch mỏng chạm sàn)
		_box_mm(b, "cot_trang", x_c0, hp, -0.44, x_c1, y_beam_lo - 0.08, -0.06, Color(0.90, 0.92, 0.96), Color.WHITE, false)
		_box_mm(b, "gach_len_tuong", x_sk0, hp, -0.454, x_sk1, hp + 0.09, -0.046, lo_sk_p, Color.WHITE, false)
		_box_mm(b, "cot_trang", x_cp0, y_beam_lo - 0.08, -0.47, x_cp1, y_beam_lo, -0.035, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", minf(sx * 2.78, sx * 2.94), hp + 0.09, -0.06, maxf(sx * 2.78, sx * 2.94), y_beam_lo - 0.08, -0.038, Color.WHITE, Color.WHITE, false)

		# Trụ kép thứ hai giữa sảnh (dìm nhẹ AO bóng râm để tách biên giới 2 cột trước/sau trên góc chính diện)
		_box_mm(b, "cot_trang", x_c0, hp, -1.88, x_c1, y_beam_lo - 0.08, -1.52, Color(0.79, 0.82, 0.88), Color(0.94, 0.96, 0.99), false)
		_box_mm(b, "gach_len_tuong", x_sk0, hp, -1.894, x_sk1, hp + 0.09, -1.506, lo_sk_p, Color.WHITE, false)
		_box_mm(b, "cot_trang", x_cp0, y_beam_lo - 0.08, -1.91, x_cp1, y_beam_lo, -1.49, Color(0.82, 0.85, 0.90), Color(0.96, 0.98, 1.0), true)

		# 5 chân trụ đỡ ghế tuong_kem dìm AO dưới gầm + 2 nhịp mặt ghế đá mài vàng nối liền nẹp ôm mặt trong trụ giữa
		for leg_z: float in [-0.66, -1.30, -2.16, -2.82, -3.48]:
			_box_mm(b, "tuong_kem", minf(sx * 2.52, sx * 2.92), hp, leg_z - 0.075, maxf(sx * 2.52, sx * 2.92), hp + 0.35, leg_z + 0.075, Color(0.75, 0.74, 0.78), Color(0.91, 0.90, 0.92), false)
		var bench_spans: Array = [[-1.52, -0.44], [-3.75, -1.88]]
		for bsp: Array in bench_spans:
			var bz0: float = bsp[0]
			var bz1: float = bsp[1]
			_box_mm(b, "da_mai_vang", minf(sx * 2.43, sx * 3.01), hp + 0.35, bz0, maxf(sx * 2.43, sx * 3.01), hp + 0.435, bz1, Color(0.90, 0.85, 0.76), Color.WHITE, true)
			_box_mm(b, "da_mai_vang", minf(sx * 2.38, sx * 2.43), hp + 0.325, bz0, maxf(sx * 2.38, sx * 2.43), hp + 0.435, bz1, Color(0.94, 0.89, 0.80), Color.WHITE, true)
			_box_mm(b, "da_mai_vang", minf(sx * 3.01, sx * 3.05), hp + 0.325, bz0, maxf(sx * 3.01, sx * 3.05), hp + 0.435, bz1, Color(0.94, 0.89, 0.80), Color.WHITE, true)
		_box_mm(b, "da_mai_vang", minf(sx * 2.56, sx * 2.68), hp + 0.35, -1.88, maxf(sx * 2.56, sx * 2.68), hp + 0.435, -1.52, Color(0.90, 0.85, 0.76), Color.WHITE, true)

	# 3. Hệ trần âm & khung dầm hộp trần (hạ dầm sau xuống hp + hf = 3.85 khóa kín khe sáng ngang 16cm!) + 4 đèn ốp trần tròn LED
	var y_ceil := y_beam_lo + 0.08
	var lo_bm := Color(0.84, 0.87, 0.92)
	_box_mm(b, "cot_trang", px0, y_ceil, pz_back, px1, y_beam_hi, pz_deck, Color(0.93, 0.94, 0.97), Color.WHITE, true)
	_box_mm(b, "cot_trang", px0, y_beam_lo, -0.45, px1, y_ceil, pz_deck, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", px0 - 0.02, y_beam_lo - 0.025, -0.42, px1 + 0.02, y_beam_lo, pz_deck + 0.015, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", px0 - 0.03, y_beam_hi - 0.05, pz_deck - 0.04, px1 + 0.03, y_beam_hi + 0.02, pz_deck + 0.045, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", px0, hp + hf, pz_back - 0.02, px1, y_ceil, -3.41, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", -2.68, hp + hf, -3.41, 2.68, hp + hf + 0.045, -3.37, lo_c, Color.WHITE, true)
	for sx_b: float in [-1.0, 1.0]:
		_box_mm(b, "cot_trang", minf(sx_b * 2.63, sx_b * 3.05), y_beam_lo, -3.41, maxf(sx_b * 2.63, sx_b * 3.05), y_ceil, -0.45, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", -2.63, y_beam_lo - 0.015, -1.94, 2.63, y_ceil, -1.62, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", -0.14, y_beam_lo - 0.015, -1.62, 0.14, y_ceil, -0.45, lo_bm, Color.WHITE, true)
	_box_mm(b, "cot_trang", -0.14, y_beam_lo - 0.015, -3.41, 0.14, y_ceil, -1.94, lo_bm, Color.WHITE, true)

	_build_round_ceiling_light(b, -1.28, y_ceil, -1.03)
	_build_round_ceiling_light(b, 1.28, y_ceil, -1.03)
	_build_round_ceiling_light(b, -1.28, y_ceil, -2.68)
	_build_round_ceiling_light(b, 1.28, y_ceil, -2.68)

	# 4. Mái trán nghiêng sảnh chính nắn thẳng hai cạnh đứng x_top_half = 3.05 + phào hộp nghiêng 3D kín 6 mặt (IMG_5282)
	var y_apr_hi := 6.58
	var z_apr_top := -1.68
	var x_top_half := 3.05

	_quad_auto(
		b, "seno_kem_hong",
		Vector3(-2.84, y_beam_hi, pz_deck - 0.02),
		Vector3(2.84, y_beam_hi, pz_deck - 0.02),
		Vector3(2.84, y_apr_hi, z_apr_top),
		Vector3(-2.84, y_apr_hi, z_apr_top),
		Vector3(0.0, 0.65, 1.0), Color(0.96, 0.94, 0.94), Color.WHITE
	)
	_quad_auto(
		b, "cot_trang",
		Vector3(2.84, y_beam_hi, pz_deck - 0.14),
		Vector3(-2.84, y_beam_hi, pz_deck - 0.14),
		Vector3(-2.84, y_apr_hi - 0.08, z_apr_top - 0.10),
		Vector3(2.84, y_apr_hi - 0.08, z_apr_top - 0.10),
		Vector3(0.0, -0.65, -1.0), lo_c, Color.WHITE
	)

	for side: float in [-1.0, 1.0]:
		var x_b_out := side * 3.05
		var x_b_in := side * 2.84
		var x_t_out := side * 3.05
		var x_t_in := side * 2.84
		_beam_between(
			b, "cot_trang",
			Vector3(side * 2.945, y_beam_hi - 0.01, pz_deck - 0.02),
			Vector3(side * 2.945, y_apr_hi + 0.02, z_apr_top),
			0.21, 0.14, lo_c, Color.WHITE, true
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(x_b_out, y_beam_hi, pz_deck),
			Vector3(x_b_out, y_beam_hi, pz_back),
			Vector3(x_t_out, y_apr_hi, pz_back),
			Vector3(x_t_out, y_apr_hi, z_apr_top),
			Vector3(side, 0.0, 0.0), lo_c, Color.WHITE
		)
		_quad_auto(
			b, "cot_trang",
			Vector3(x_b_in, y_beam_hi, pz_back),
			Vector3(x_b_in, y_beam_hi, pz_deck),
			Vector3(x_t_in, y_apr_hi, z_apr_top),
			Vector3(x_t_in, y_apr_hi, pz_back),
			Vector3(-side, 0.0, 0.0), lo_c, Color.WHITE
		)

	_quad_auto(
		b, "seno_kem_hong",
		Vector3(-x_top_half, y_apr_hi, z_apr_top),
		Vector3(x_top_half, y_apr_hi, z_apr_top),
		Vector3(px1, y_apr_hi - 0.06, pz_back),
		Vector3(px0, y_apr_hi - 0.06, pz_back),
		Vector3.UP, Color(0.95, 0.93, 0.93), Color.WHITE
	)

	# 5. Bảng khẩu hiệu xanh căn khít bề rộng đỉnh Portico ±3.08 + khung phào 2 lớp + chữ trắng 3D "TIÊN HỌC LỄ - HẬU HỌC VĂN"
	_box_mm(b, "cot_trang", -3.08, y_apr_hi - 0.04, z_apr_top - 0.14, 3.08, y_apr_hi + 0.70, z_apr_top + 0.06, lo_c, Color.WHITE, true)
	_box_mm(b, "bang_cong_xanh", -2.96, y_apr_hi + 0.04, z_apr_top + 0.06, 2.96, y_apr_hi + 0.62, z_apr_top + 0.12, Color(0.84, 0.89, 0.98), Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.09, y_apr_hi - 0.04, z_apr_top + 0.06, 3.09, y_apr_hi + 0.04, z_apr_top + 0.175, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.09, y_apr_hi + 0.62, z_apr_top + 0.06, 3.09, y_apr_hi + 0.70, z_apr_top + 0.175, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.13, y_apr_hi + 0.70, z_apr_top - 0.15, 3.13, y_apr_hi + 0.74, z_apr_top + 0.195, lo_c, Color.WHITE, true)
	for sx_f: float in [-1.0, 1.0]:
		_box_mm(b, "lam_trang_sang", minf(sx_f * 2.96, sx_f * 3.08), y_apr_hi + 0.04, z_apr_top + 0.06, maxf(sx_f * 2.96, sx_f * 3.08), y_apr_hi + 0.62, z_apr_top + 0.175, Color.WHITE, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", minf(sx_f * 2.88, sx_f * 2.90), y_apr_hi + 0.090, z_apr_top + 0.12, maxf(sx_f * 2.88, sx_f * 2.90), y_apr_hi + 0.570, z_apr_top + 0.142, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -2.90, y_apr_hi + 0.070, z_apr_top + 0.12, 2.90, y_apr_hi + 0.090, z_apr_top + 0.142, Color.WHITE, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -2.90, y_apr_hi + 0.570, z_apr_top + 0.12, 2.90, y_apr_hi + 0.590, z_apr_top + 0.142, Color.WHITE, Color.WHITE, true)

	_build_portico_motto_3d(b, y_apr_hi + 0.19, z_apr_top + 0.12)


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
	_box_mm(b, "tuong_kem", -4.36, y_eave - 0.16, -5.45, 4.36, y_eave + 0.02, z_tym + 0.01, Color(0.84, 0.83, 0.84), Color(0.94, 0.93, 0.94), true)
	_box_mm(b, "cot_trang", -4.34, y_eave - 0.17, z_tym, 4.34, y_eave - 0.09, z_tym + 0.11, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	for side_c: float in [-1.0, 1.0]:
		var x_in := side_c * 4.24
		var x_out := side_c * 4.48
		_sloped_box_x(
			b, "tuong_kem",
			x_in, x_out, y_eave - 0.24,
			_aframe_roof_cap_y(x_in, y_top_all),
			_aframe_roof_cap_y(x_out, y_top_all),
			z_mid - 0.20, -3.72, Color(0.90, 0.89, 0.90), Color.WHITE, true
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
		_box_mm(b, "cot_trang", mx_s - 0.032, wy_lo - 0.02, z_tym + 0.06, mx_s + 0.032, wy_m, z_tym + 0.12, Color.WHITE, Color.WHITE, false)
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
	var lo_in := Color(0.92, 0.94, 0.97)
	var hi_in := Color.WHITE
	var y_sub_hi := rail_h - 0.125
	var y_sub_mid := rail_h * 0.48
	var y_sub_lo := 0.075

	# Tay vịn ống tròn inox bóng 3 tầng tiết diện mượt + nút cút bo góc khử khe chữ V + 3 thanh ngang song song (Góc 06 & Góc 07)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, rail_h - 0.006, 0.0), p1 + Vector3(0.0, rail_h - 0.006, 0.0), 0.056, 0.024, Color(0.93, 0.96, 0.99), hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, rail_h + 0.013, 0.0), p1 + Vector3(0.0, rail_h + 0.013, 0.0), 0.038, 0.014, hi_in, hi_in, false)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, rail_h - 0.024, 0.0), p1 + Vector3(0.0, rail_h - 0.024, 0.0), 0.040, 0.012, Color(0.86, 0.90, 0.95), lo_in, true)

	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_hi, 0.0), p1 + Vector3(0.0, y_sub_hi, 0.0), 0.022, 0.022, lo_in, hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_mid, 0.0), p1 + Vector3(0.0, y_sub_mid, 0.0), 0.020, 0.020, lo_in, hi_in, true)
	_beam_between(b, "inox_bong", p0 + Vector3(0.0, y_sub_lo, 0.0), p1 + Vector3(0.0, y_sub_lo, 0.0), 0.022, 0.022, lo_in, hi_in, true)

	if post_start:
		var c0 := p0 + Vector3(0.0, rail_h - 0.005, 0.0)
		_box_mm(b, "inox_bong", c0.x - 0.028, c0.y - 0.022, c0.z - 0.028, c0.x + 0.028, c0.y + 0.022, c0.z + 0.028, lo_in, hi_in, true)
	if post_end:
		var c1 := p1 + Vector3(0.0, rail_h - 0.005, 0.0)
		_box_mm(b, "inox_bong", c1.x - 0.028, c1.y - 0.022, c1.z - 0.028, c1.x + 0.028, c1.y + 0.022, c1.z + 0.028, lo_in, hi_in, true)

	var flat_len := Vector2(p1.x - p0.x, p1.z - p0.z).length()
	var n_bays := maxi(1, int(roundf(flat_len / maxf(0.22, post_step))))
	for i in range(n_bays + 1):
		if i == 0 and not post_start:
			continue
		if i == n_bays and not post_end:
			continue
		var t := float(i) / float(n_bays)
		var base := p0.lerp(p1, t)
		_box_mm(b, "inox_bong", base.x - 0.028, base.y, base.z - 0.028, base.x + 0.028, base.y + 0.012, base.z + 0.028, lo_in, hi_in, true)
		_box_mm(b, "inox_bong", base.x - 0.016, base.y + 0.012, base.z - 0.016, base.x + 0.016, base.y + rail_h - 0.024, base.z + 0.016, lo_in, hi_in, false)

	if flat_len >= 0.14:
		var bay_len := flat_len / float(n_bays)
		var n_sub := maxi(0, int(roundf(bay_len / 0.118)) - 1)
		if n_sub > 0:
			for b_i in n_bays:
				var ba := p0.lerp(p1, float(b_i) / float(n_bays))
				var bb := p0.lerp(p1, float(b_i + 1) / float(n_bays))
				for s_i in range(1, n_sub + 1):
					var sb := ba.lerp(bb, float(s_i) / float(n_sub + 1))
					_box_mm(b, "inox_bong", sb.x - 0.0065, sb.y + y_sub_lo, sb.z - 0.0065, sb.x + 0.0065, sb.y + y_sub_hi, sb.z + 0.0065, lo_in, hi_in, false)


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
	foot_ext: float = 0.0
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
	var lo_curb := Color(0.93, 0.90, 0.89)

	# 1. Bản bụng thang nghiêng sơn trắng kem sáng co_bac_trang_kem phía dưới + má bên tuong_kem (kín đặc 100%)
	var y_bt_lo := y_bot - waist_v
	var y_tp_lo := y_top - waist_v
	var n_soffit := Vector3(0.0, -absf(dz), dy * dir_z).normalized()
	_quad_auto(
		b, "co_bac_trang_kem",
		Vector3(lx, y_bt_lo, z_bot), Vector3(hx, y_bt_lo, z_bot),
		Vector3(hx, y_tp_lo, z_top), Vector3(lx, y_tp_lo, z_top),
		n_soffit, lo_soffit, Color.WHITE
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
		Vector3(0.0, 0.0, -dir_z), lo_soffit, Color.WHITE
	)
	_quad_auto(
		b, "co_bac_trang_kem",
		Vector3(lx, y_tp_lo, z_top), Vector3(hx, y_tp_lo, z_top),
		Vector3(hx, y_top, z_top), Vector3(lx, y_top, z_top),
		Vector3(0.0, 0.0, dir_z), lo_soffit, Color.WHITE
	)

	# 2. Gờ cạp chân lan can đặc 6 mặt seno_kem_hong (khít 0.0mm với chân trụ inox, bịt 100% khe tam giác răng cưa!)
	var curb_h := 0.07
	var side_defs: Array = [[curb_left, lx - 0.01, lx + 0.09, lx, lx + 0.016], [curb_right, hx - 0.09, hx + 0.01, hx - 0.016, hx]]
	for sd: Array in side_defs:
		var has_c: bool = sd[0]
		if has_c:
			var cx0: float = sd[1]
			var cx1: float = sd[2]
			if foot_ext > 0.005:
				_build_sloped_prism_z(
					b, "seno_kem_hong",
					cx0, cx1,
					y_bot, y_bot - 0.04,
					y_bot + curb_h, y_bot + step_dy + curb_h,
					z_bot - dir_z * foot_ext, z_bot,
					lo_curb, Color.WHITE
				)
			_build_sloped_prism_z(
				b, "seno_kem_hong",
				cx0, cx1,
				y_bot - 0.04, y_top - step_dy - 0.04,
				y_bot + step_dy + curb_h, y_top + curb_h,
				z_bot, z_top - step_dz,
				lo_curb, Color.WHITE
			)
			_box_mm(b, "seno_kem_hong", cx0, y_top - 0.04, minf(z_top - step_dz, z_top), cx1, y_top + curb_h, maxf(z_top - step_dz, z_top), lo_curb, Color.WHITE, true)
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

	# 3. Mặt bậc + cổ bậc + mũi bậc đá mài 3 dải xuyên suốt (Vàng 16% - Đỏ 68% - Vàng 16%) + bóng đổ Contact AO + ron đá mài
	var tx0 := (lx + 0.09) if curb_left else (lx + 0.016)
	var tx1 := (hx - 0.09) if curb_right else (hx - 0.016)
	var tw := tx1 - tx0
	var x_v1 := tx0 + 0.16 * tw
	var x_v2 := tx1 - 0.16 * tw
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
			# Cổ bậc đá mài cùng dải màu có dải bóng Contact AO dưới mũi bậc (IMG_5230 / IMG_5227)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, ya, za), Vector3(bx_b, ya, za),
				Vector3(bx_b, y_ao_split, za), Vector3(bx_a, y_ao_split, za),
				Vector3(0.0, 0.0, -dir_z), Color(0.74, 0.71, 0.69), Color(0.85, 0.82, 0.80)
			)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, y_ao_split, za), Vector3(bx_b, y_ao_split, za),
				Vector3(bx_b, yb - 0.028, za), Vector3(bx_a, yb - 0.028, za),
				Vector3(0.0, 0.0, -dir_z), Color(0.58, 0.55, 0.53), Color(0.68, 0.65, 0.63)
			)
			# Mặt bậc sáng rõ + gờ mũi bậc đua 2.6cm (bottom = true)
			_quad_auto(
				b, b_mat,
				Vector3(bx_a, yb, za), Vector3(bx_b, yb, za),
				Vector3(bx_b, yb, zb), Vector3(bx_a, yb, zb),
				Vector3.UP, Color(0.95, 0.94, 0.92), Color.WHITE
			)
			_box_mm(b, b_mat, bx_a, yb - 0.028, minf(za - nos_dz, za), bx_b, yb, maxf(za - nos_dz, za), Color(0.90, 0.88, 0.86), Color.WHITE, true)
			# 2 đường chỉ rãnh chống trượt mảnh chìm cùng chất liệu mỗi dải (KHÔNG cắt đứt biên vàng!)
			var g1_z0 := minf(za + dir_z * 0.010, za + dir_z * 0.016)
			var g1_z1 := maxf(za + dir_z * 0.010, za + dir_z * 0.016)
			var g2_z0 := minf(za + dir_z * 0.026, za + dir_z * 0.032)
			var g2_z1 := maxf(za + dir_z * 0.026, za + dir_z * 0.032)
			_box_mm(b, b_mat, bx_a + 0.006, yb, g1_z0, bx_b - 0.006, yb + 0.0012, g1_z1, Color(0.75, 0.72, 0.70), Color(0.80, 0.77, 0.75), false)
			_box_mm(b, b_mat, bx_a + 0.006, yb, g2_z0, bx_b - 0.006, yb + 0.0012, g2_z1, Color(0.75, 0.72, 0.70), Color(0.80, 0.77, 0.75), false)

		# 2 đường ron chỉ đá mài dọc ranh giới Vàng - Đỏ (0% chồng nhau)
		for x_div: float in div_xs:
			_box_mm(b, "ron_da_mai", x_div - 0.004, yb, minf(za - nos_dz, zb), x_div + 0.004, yb + 0.0016, maxf(za - nos_dz, zb), Color.WHITE, Color.WHITE, false)
			_box_mm(b, "ron_da_mai", x_div - 0.004, ya, minf(za - dir_z * 0.0016, za), x_div + 0.004, yb - 0.028, maxf(za - dir_z * 0.0016, za), Color(0.84, 0.82, 0.80), Color.WHITE, false)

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
			# Cổ bậc chia 2 vùng sáng/tối tạo bóng Contact AO sắc nét dưới mũi bậc
			_quad_auto(
				b, b_mat,
				Vector3(xa, ya, za_b), Vector3(xa, ya, zb_b),
				Vector3(xa, y_ao_x, zb_b), Vector3(xa, y_ao_x, za_b),
				Vector3(-dir_x, 0.0, 0.0), Color(0.74, 0.71, 0.69), Color(0.84, 0.81, 0.79)
			)
			_quad_auto(
				b, b_mat,
				Vector3(xa, y_ao_x, za_b), Vector3(xa, y_ao_x, zb_b),
				Vector3(xa, yb - 0.026, zb_b), Vector3(xa, yb - 0.026, za_b),
				Vector3(-dir_x, 0.0, 0.0), Color(0.55, 0.52, 0.50), Color(0.65, 0.62, 0.60)
			)
			# Mặt bậc đón sáng + gờ mũi bậc nhô 2.4cm (bottom = true)
			_quad_auto(
				b, b_mat,
				Vector3(xa, yb, za_b), Vector3(xa, yb, zb_b),
				Vector3(xb, yb, zb_b), Vector3(xb, yb, za_b),
				Vector3.UP, Color(0.96, 0.95, 0.93), Color.WHITE
			)
			_box_mm(b, b_mat, minf(xa - nos_dx, xa), yb - 0.026, za_b, maxf(xa - nos_dx, xa), yb, zb_b, Color(0.98, 0.97, 0.95), Color.WHITE, true)

		for z_dv: float in div_zs:
			_box_mm(b, "ron_da_mai", minf(xa - nos_dx, xb), yb, z_dv - 0.004, maxf(xa - nos_dx, xb), yb + 0.0014, z_dv + 0.004, Color.WHITE, Color.WHITE, false)
			_box_mm(b, "ron_da_mai", minf(xa - dir_x * 0.0014, xa), ya, z_dv - 0.004, maxf(xa - dir_x * 0.0014, xa), yb - 0.026, z_dv + 0.004, Color(0.84, 0.82, 0.80), Color.WHITE, false)

		_tri_auto(b, "seno_kem_hong", Vector3(xa, ya, lz), Vector3(xa, yb, lz), Vector3(xb, yb, lz), Vector3.FORWARD, lo_str, Color.WHITE, Color.WHITE)
		_tri_auto(b, "seno_kem_hong", Vector3(xa, ya, hz), Vector3(xa, yb, hz), Vector3(xb, yb, hz), Vector3.BACK, lo_str, Color.WHITE, Color.WHITE)


func _build_central_y_staircase(b: Builder, f: int, f_cnt: int, y_fl: float, h_floor: float) -> void:
	var y_mid := y_fl + 0.5 * h_floor
	var y_top := y_fl + h_floor

	# 1. Vế giữa (đi lên hướng Bắc -Z): X in [-1.15 .. +1.15], Z: -8.35 -> -12.35, 11 bậc
	var center_foot := 0.19 if f == 0 else 0.0
	_build_stair_flight_z(b, -1.15, 1.15, -8.35, -12.35, y_fl, y_mid, 11, 0.18, true, true, center_foot)

	# 2. Chiếu nghỉ giữa tầng [-3.174 .. +3.174]: bản bụng trắng kem sáng + phào cạnh trước + 9 ô đá mài 2 tông + chỉ ron chia ô (IMG_5227)
	_box_mm(b, "co_bac_trang_kem", -3.174, y_mid - 0.18, -14.42, 3.174, y_mid - 0.025, -12.35, Color(0.92, 0.91, 0.90), Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.62, y_mid - 0.192, -12.385, -1.15, y_mid - 0.025, -12.345, Color(0.88, 0.90, 0.94), Color.WHITE, true)
	_box_mm(b, "cot_trang", 1.15, y_mid - 0.192, -12.385, 1.62, y_mid - 0.025, -12.345, Color(0.88, 0.90, 0.94), Color.WHITE, true)

	var ly0 := y_mid - 0.025
	var lo_tm := Color(0.95, 0.94, 0.92)
	_box_mm(b, "da_mai_vang", -3.174, ly0, -14.42, 3.174, y_mid, -14.10, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -3.174, ly0, -14.10, -2.93, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", 2.93, ly0, -14.10, 3.174, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", -1.94, ly0, -12.67, -0.72, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_vang", 0.72, ly0, -12.67, 1.94, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_do", -2.93, ly0, -14.10, 2.93, y_mid, -12.67, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_do", -2.93, ly0, -12.67, -1.94, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_do", -0.72, ly0, -12.67, 0.72, y_mid, -12.35, lo_tm, Color.WHITE, false)
	_box_mm(b, "da_mai_do", 1.94, ly0, -12.67, 2.93, y_mid, -12.35, lo_tm, Color.WHITE, false)

	# Ron chỉ đá mài chia ô chiếu nghỉ (0% giao chồng)
	var ry1 := y_mid + 0.0015
	_box_mm(b, "ron_da_mai", -3.174, y_mid, -14.104, 3.174, ry1, -14.096, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.926, y_mid, -12.674, 2.926, ry1, -12.666, Color.WHITE, Color.WHITE, false)
	_box_mm(b, "ron_da_mai", -2.926, y_mid, -13.389, 2.926, ry1, -13.381, Color.WHITE, Color.WHITE, false)
	for sx_r: float in [-1.0, 1.0]:
		_box_mm(b, "ron_da_mai", minf(sx_r * 2.926, sx_r * 2.934), y_mid, -14.096, maxf(sx_r * 2.926, sx_r * 2.934), ry1, -12.35, Color.WHITE, Color.WHITE, false)
	var front_divs: Array[float] = [-1.94, -0.72, 0.72, 1.94]
	for fx_d: float in front_divs:
		_box_mm(b, "ron_da_mai", fx_d - 0.004, y_mid, -12.666, fx_d + 0.004, ry1, -12.35, Color.WHITE, Color.WHITE, false)
	var carpet_divs: Array[float] = [-1.46, 0.0, 1.46]
	for cx_d: float in carpet_divs:
		_box_mm(b, "ron_da_mai", cx_d - 0.004, y_mid, -14.096, cx_d + 0.004, ry1, -13.389, Color.WHITE, Color.WHITE, false)
		_box_mm(b, "ron_da_mai", cx_d - 0.004, y_mid, -13.381, cx_d + 0.004, ry1, -12.674, Color.WHITE, Color.WHITE, false)

	# 3. Hai vế tách đôi Trái & Phải (quay 180° đi lên hướng Nam +Z): Z: -12.35 -> -8.35, 11 bậc (lùi 6mm tránh mặt vữa ±3.174)
	_build_stair_flight_z(b, -3.174, -1.62, -12.35, -8.35, y_mid, y_top, 11, 0.18, false, true, 0.05)
	_build_stair_flight_z(b, 1.62, 3.174, -12.35, -8.35, y_mid, y_top, 11, 0.18, true, false, 0.05)

	# 4. Gờ cạp bê tông sơn kem hồng seno_kem_hong ngang tại chiếu nghỉ & mép sàn tầng trên (bottom = true, 0% overlap với gờ vế thang)
	var curb_h := 0.07
	var lo_cb := Color(0.93, 0.90, 0.89)
	_box_mm(b, "seno_kem_hong", -1.61, y_mid, -12.40, -1.06, y_mid + curb_h, -12.30, lo_cb, Color.WHITE, true)
	_box_mm(b, "seno_kem_hong", 1.06, y_mid, -12.40, 1.61, y_mid + curb_h, -12.30, lo_cb, Color.WHITE, true)
	if f == f_cnt - 2:
		_box_mm(b, "seno_kem_hong", -1.71, y_top, -8.35, 1.71, y_top + curb_h, -8.24, lo_cb, Color.WHITE, true)
	else:
		_box_mm(b, "seno_kem_hong", -1.71, y_top, -8.35, -1.06, y_top + curb_h, -8.24, lo_cb, Color.WHITE, true)
		_box_mm(b, "seno_kem_hong", 1.06, y_top, -8.35, 1.71, y_top + curb_h, -8.24, lo_cb, Color.WHITE, true)

	# 5. Hệ lan can inox bóng chạy chuẩn trên đỉnh gờ 0.07u — trụ góc thẳng đứng mượt tại (±1.66, -12.35), khử hoàn toàn đoạn vát gãy 79°!
	var rail_h := 0.86
	var step_dz := 4.0 / 11.0
	var step_dy := (0.5 * h_floor) / 11.0
	var lo_in := Color(0.92, 0.94, 0.97)

	for x_c: float in [-1.11, 1.11]:
		if f == 0:
			_build_railing_span(b, Vector3(x_c, y_fl + curb_h, -8.16), Vector3(x_c, y_fl + step_dy + curb_h, -8.35), rail_h, 0.25, true, false)
			_build_railing_span(b, Vector3(x_c, y_fl + step_dy + curb_h, -8.35), Vector3(x_c, y_mid + curb_h, -12.35 + step_dz), rail_h, 0.68, true, true)
		else:
			# Trụ góc đứng thẳng chuyển cao độ mượt từ lan can sảnh tầng 2 (-8.30) lên đầu dốc vế giữa (-8.35)
			var y_p0 := y_fl + curb_h
			var y_p1 := y_fl + step_dy + curb_h + rail_h
			_box_mm(b, "inox_bong", x_c - 0.028, y_p0, -8.353, x_c + 0.028, y_p0 + 0.012, -8.297, lo_in, Color.WHITE, true)
			_box_mm(b, "inox_bong", x_c - 0.018, y_p0 + 0.012, -8.348, x_c + 0.018, y_p1 - 0.020, -8.302, lo_in, Color.WHITE, false)
			_box_mm(b, "inox_bong", x_c - 0.028, y_p1 - 0.024, -8.358, x_c + 0.028, y_p1 + 0.018, -8.292, lo_in, Color.WHITE, true)
			_build_railing_span(b, Vector3(x_c, y_fl + step_dy + curb_h, -8.35), Vector3(x_c, y_mid + curb_h, -12.35 + step_dz), rail_h, 0.68, false, true)
		_build_railing_span(b, Vector3(x_c, y_mid + curb_h, -12.35 + step_dz), Vector3(x_c, y_mid + curb_h, -12.35), rail_h, 0.40, false, true)

	_build_railing_span(b, Vector3(-1.66, y_mid + curb_h, -12.35), Vector3(-1.11, y_mid + curb_h, -12.35), rail_h, 0.55, false, false)
	_build_railing_span(b, Vector3(1.11, y_mid + curb_h, -12.35), Vector3(1.66, y_mid + curb_h, -12.35), rail_h, 0.55, false, false)

	for x_u: float in [-1.66, 1.66]:
		# Trụ góc đứng thẳng liên tục tại góc ngoặt chiếu nghỉ (x_u, -12.35) đón tay vịn ngang và phát tay vịn dốc vế trên
		var yu_0 := y_mid + curb_h
		var yu_1 := y_mid + step_dy + curb_h + rail_h
		_box_mm(b, "inox_bong", x_u - 0.028, yu_0, -12.378, x_u + 0.028, yu_0 + 0.012, -12.322, lo_in, Color.WHITE, true)
		_box_mm(b, "inox_bong", x_u - 0.018, yu_0 + 0.012, -12.368, x_u + 0.018, yu_1 - 0.020, -12.332, lo_in, Color.WHITE, false)
		_box_mm(b, "inox_bong", x_u - 0.028, yu_1 - 0.024, -12.378, x_u + 0.028, yu_1 + 0.018, -12.322, lo_in, Color.WHITE, true)

		_build_railing_span(b, Vector3(x_u, y_mid + step_dy + curb_h, -12.35), Vector3(x_u, y_top + curb_h, -8.35 - step_dz), rail_h, 0.68, false, true)
		_build_railing_span(b, Vector3(x_u, y_top + curb_h, -8.35 - step_dz), Vector3(x_u, y_top + curb_h, -8.30), rail_h, 0.42, false, true)

	if f == f_cnt - 2:
		_build_railing_span(b, Vector3(-1.66, y_top + curb_h, -8.30), Vector3(1.66, y_top + curb_h, -8.30), rail_h, 0.66, false, false)
	else:
		_build_railing_span(b, Vector3(-1.66, y_top + curb_h, -8.30), Vector3(-1.11, y_top + curb_h, -8.30), rail_h, 0.55, false, false)
		_build_railing_span(b, Vector3(1.11, y_top + curb_h, -8.30), Vector3(1.66, y_top + curb_h, -8.30), rail_h, 0.55, false, false)


func _build_north_stairwell_wall_and_openings(
	b: Builder,
	b_glass: Builder,
	f_cnt: int,
	h_plinth: float,
	h_floor: float,
	slab_h: float,
	y_top_all: float
) -> void:
	var y_ceil := y_top_all - slab_h # 10.43
	var y_l15 := h_plinth + 0.5 * h_floor # 2.15
	var y_l25 := h_plinth + 1.5 * h_floor # 5.55
	var lo_w := Color(0.92, 0.90, 0.87)
	var hi_w := Color(0.98, 0.97, 0.94)
	var lo_c := Color(0.88, 0.90, 0.94)
	var lo_sk := Color(0.88, 0.84, 0.80)

	# Lớp vữa sơn kem ấm nội suy màu theo Y toàn cục (h_plinth..y_ceil) xóa 100% đường chỉ nối dọc X = ±1.62 (Góc 06 & Góc 07)
	_box_mm_ygrad(b, "tuong_kem", -3.18, h_plinth, -14.42, -3.174, y_ceil, Z_N_ROOM_END, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", 3.174, h_plinth, -14.42, 3.18, y_ceil, Z_N_ROOM_END, h_plinth, y_ceil, lo_w, hi_w, false)

	# Len chân tường sảnh T1 & chiếu nghỉ giữa tầng L1.5, L2.5 + sảnh T2, T3
	_box_mm(b, "len_chan_tuong", -3.174, h_plinth, -14.42, -3.158, h_plinth + 0.11, Z_N_ROOM_END, lo_sk, Color.WHITE, false)
	_box_mm(b, "len_chan_tuong", 3.158, h_plinth, -14.42, 3.174, h_plinth + 0.11, Z_N_ROOM_END, lo_sk, Color.WHITE, false)
	_box_mm(b, "len_chan_tuong", -3.158, h_plinth, -14.42, -1.55, h_plinth + 0.11, -14.404, lo_sk, Color.WHITE, false)
	_box_mm(b, "len_chan_tuong", 1.55, h_plinth, -14.42, 3.158, h_plinth + 0.11, -14.404, lo_sk, Color.WHITE, false)
	for f_m in range(f_cnt - 1):
		var ym := h_plinth + (float(f_m) + 0.5) * h_floor
		_box_mm(b, "len_chan_tuong", -3.174, ym, -14.42, 3.174, ym + 0.11, -14.404, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", -3.174, ym, -14.404, -3.158, ym + 0.11, -12.35, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", 3.158, ym, -14.404, 3.174, ym + 0.11, -12.35, lo_sk, Color.WHITE, false)
	for f_u in range(1, f_cnt):
		var yu := h_plinth + float(f_u) * h_floor
		var z_end_u := -5.78 if f_u == f_cnt - 1 else Z_N_ROOM_END
		_box_mm(b, "len_chan_tuong", -3.174, yu, -8.35, -3.158, yu + 0.11, z_end_u, lo_sk, Color.WHITE, false)
		_box_mm(b, "len_chan_tuong", 3.158, yu, -8.35, 3.174, yu + 0.11, z_end_u, lo_sk, Color.WHITE, false)

	# --- A. TẦNG 1 & CỤM HẬU SẢNH BẮC (X in [-3.46..+3.46], Z in [-15.85..Z_MIN]) (Góc 07 item 5-6 & Góc 13 Action 3) ---
	var z_porch := -15.85
	var lo_st := Color(0.86, 0.87, 0.90)
	var lo_pk := Color(0.92, 0.89, 0.89)

	for sx_1: float in [-1.0, 1.0]:
		_box_mm_ygrad(b, "tuong_kem", minf(sx_1 * 3.38, sx_1 * 3.00), h_plinth, Z_MIN, maxf(sx_1 * 3.38, sx_1 * 3.00), 1.96, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_1 * 3.00, sx_1 * 1.55), h_plinth, Z_MIN, maxf(sx_1 * 3.00, sx_1 * 1.55), 0.68, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm(b, "cot_trang", minf(sx_1 * 3.00, sx_1 * 1.55), 0.68, -14.78, maxf(sx_1 * 3.00, sx_1 * 1.55), 0.72, -14.38, lo_c, Color.WHITE, true)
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

		# 3. Hai vách lưới hoa sắt ô vuông sơn trắng sáng bịt 2 bên Tây & Đông hậu sảnh (Z in [-15.47..-14.83], rỗng thoáng 100% ánh sáng)
		var x_scr := sx_1 * 3.29
		_box_mm(b, "lam_trang_sang", x_scr - 0.022, h_plinth + 0.012, -15.47, x_scr + 0.022, h_plinth + 0.052, -14.83, lo_c, Color.WHITE, false)
		_box_mm(b, "lam_trang_sang", x_scr - 0.022, 3.08, -15.47, x_scr + 0.022, 3.12, -14.83, lo_c, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", x_scr - 0.022, h_plinth + 0.052, -15.47, x_scr + 0.022, 3.08, -15.435, lo_c, Color.WHITE, false)
		_box_mm(b, "lam_trang_sang", x_scr - 0.022, h_plinth + 0.052, -14.865, x_scr + 0.022, 3.08, -14.83, lo_c, Color.WHITE, false)
		for sv_i in range(1, 5):
			var sz_bar := lerpf(-15.45, -14.85, float(sv_i) / 5.0)
			_box_mm(b, "lam_trang_sang", x_scr - 0.011, h_plinth + 0.052, sz_bar - 0.010, x_scr + 0.011, 3.08, sz_bar + 0.010, lo_c, Color.WHITE, false)
		for sh_i in range(1, 11):
			var sy_bar := lerpf(h_plinth + 0.052, 3.08, float(sh_i) / 11.0)
			_box_mm(b, "lam_trang_sang", x_scr - 0.011, sy_bar - 0.009, -15.435, x_scr + 0.011, sy_bar + 0.009, -14.865, lo_c, Color.WHITE, true)

		# Dầm biên bên & Tường má chéo hai bên hậu sảnh (Z = -15.81, y = 3.30 vát lên Z = -14.83, y = 5.34 — để hở giếng trời giữa cho bông gió T2!)
		_box_mm(b, "cot_trang", minf(sx_1 * 3.46, sx_1 * 3.12), 3.12, -15.47, maxf(sx_1 * 3.46, sx_1 * 3.12), 3.30, -14.83, lo_c, Color.WHITE, true)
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

	_box_mm_ygrad(b, "tuong_kem", -3.38, 1.96, Z_MIN, 3.38, y_l15, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)
	_box_mm(b, "tuong_trang_cong", -1.68, 1.96, -15.04, 1.68, 2.42, Z_MIN, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.74, 2.42, -15.14, 1.74, 2.52, Z_MIN, lo_c, Color.WHITE, true)

	# 4. Dầm ngang cổng hậu sảnh Bắc + mái hắt sê-nô vát dốc + khung song sắt xám đậm thông sáng >90% tại mặt tiền Z = -15.68
	_box_mm(b, "tuong_trang_cong", -3.08, 2.78, -15.83, 3.08, 3.16, -15.50, lo_c, Color.WHITE, true)
	_build_sloped_prism_z(b, "cot_trang", -3.50, 3.50, 3.14, 3.22, 3.21, 3.30, -15.92, -15.47, lo_c, Color.WHITE)
	_build_sloped_prism_z(b, "seno_kem_hong", -3.52, 3.52, 3.21, 3.30, 3.28, 3.37, -15.94, -15.47, lo_pk, Color.WHITE)

	var lo_fg := Color(0.68, 0.72, 0.78)
	_box_mm(b, "khung_thep_xam", -3.08, 0.048, -15.70, 3.08, 0.084, -15.65, lo_fg, Color.WHITE, false)
	_box_mm(b, "khung_thep_xam", -3.08, 2.744, -15.70, 3.08, 2.78, -15.65, lo_fg, Color.WHITE, true)
	_box_mm(b, "khung_thep_xam", -3.08, 2.26, -15.695, 3.08, 2.29, -15.655, lo_fg, Color.WHITE, true)
	_box_mm(b, "khung_thep_xam", -0.042, 0.084, -15.70, -0.010, 2.744, -15.65, lo_fg, Color.WHITE, false)
	_box_mm(b, "khung_thep_xam", 0.010, 0.084, -15.70, 0.042, 2.744, -15.65, lo_fg, Color.WHITE, false)
	var n_front_bars := 26
	for fb_i in range(1, n_front_bars):
		if fb_i == n_front_bars / 2:
			continue
		var fbx := lerpf(-3.06, 3.06, float(fb_i) / float(n_front_bars))
		_box_mm(b, "khung_thep_xam", fbx - 0.008, 0.084, -15.688, fbx + 0.008, 2.744, -15.662, lo_fg, Color.WHITE, false)

	# 5. Bộ cửa sắt xếp kéo mạ kẽm thep_ma_kem thông sân sau [-1.45 .. +1.45, y: 0.16 .. 1.96] (tách phẳng Z nhíp chéo 0% Z-fighting)
	var lo_rg := Color(0.70, 0.74, 0.80)
	var hi_rg := Color(0.92, 0.95, 0.98)
	_box_mm(b, "khung_thep_xam", -1.45, 0.16, -14.72, 1.45, 0.198, -14.64, lo_rg, Color.WHITE, true)
	_box_mm(b, "khung_thep_xam", -1.45, 1.922, -14.72, 1.45, 1.96, -14.64, lo_rg, Color.WHITE, true)
	var n_rg := 24
	for i in range(n_rg + 1):
		if i == n_rg / 2:
			continue
		var rx := lerpf(-1.42, 1.42, float(i) / float(n_rg))
		var rzc := -14.68 + (0.010 if (i % 2 == 0) else -0.010)
		_box_mm(b, "thep_ma_kem", rx - 0.011, 0.198, rzc - 0.012, rx + 0.011, 1.922, rzc + 0.012, lo_rg, hi_rg, false)
	_box_mm(b, "thep_ma_kem", -0.036, 0.198, -14.70, -0.010, 1.922, -14.66, lo_rg, hi_rg, false)
	_box_mm(b, "thep_ma_kem", 0.010, 0.198, -14.70, 0.036, 1.922, -14.66, lo_rg, hi_rg, false)
	var rg_cw := 2.84 / float(n_rg)
	var rg_bh := 0.24
	var rg_ang := atan2(rg_bh, rg_cw)
	var rg_diag := sqrt(rg_cw * rg_cw + rg_bh * rg_bh)
	for rb_i in 5:
		var rby := 0.36 + float(rb_i) * 0.35
		for i in n_rg:
			var rxc := -1.42 + rg_cw * (float(i) + 0.5)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.BACK, rg_ang), Vector3(rxc, rby, -14.685)), Vector3(rg_diag, 0.013, 0.014), lo_rg, hi_rg, true)
			b.box("thep_ma_kem", Transform3D(Basis(Vector3.BACK, -rg_ang), Vector3(rxc, rby, -14.675)), Vector3(rg_diag, 0.013, 0.014), lo_rg, hi_rg, true)

	# --- B. CHIẾU NGHỈ TẦNG 2 (y in [2.15 .. 5.55]): Bông gió 12x7 chữ thập + lồng thoi + 2 cửa sổ kính 3x4 cao hai bên ---
	for sx_2: float in [-1.0, 1.0]:
		_box_mm_ygrad(b, "tuong_kem", minf(sx_2 * 3.38, sx_2 * 2.80), y_l15, Z_MIN, maxf(sx_2 * 3.38, sx_2 * 2.80), y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_2 * 1.55, sx_2 * 1.40), y_l15, Z_MIN, maxf(sx_2 * 1.55, sx_2 * 1.40), y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_2 * 2.80, sx_2 * 1.55), y_l15, Z_MIN, maxf(sx_2 * 2.80, sx_2 * 1.55), 2.85, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_2 * 2.80, sx_2 * 1.55), 4.95, Z_MIN, maxf(sx_2 * 2.80, sx_2 * 1.55), y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)

		# Cửa sổ kính cao hai bên [±1.55 .. ±2.80, y: 2.85 .. 4.95] chia 3 cột x 4 hàng + bậu cửa nhô vào lòng thang
		var wx0 := minf(sx_2 * 2.80, sx_2 * 1.55)
		var wx1 := maxf(sx_2 * 2.80, sx_2 * 1.55)
		_box_mm(b, "cot_trang", wx0 - 0.03, 2.835, -14.77, wx1 + 0.03, 2.89, -14.36, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", wx0, 4.91, -14.76, wx1, 4.95, -14.40, lo_c, Color.WHITE, true)
		_box_mm(b, "cot_trang", wx0, 2.89, -14.76, wx0 + 0.045, 4.91, -14.40, lo_c, Color.WHITE, false)
		_box_mm(b, "cot_trang", wx1 - 0.045, 2.89, -14.76, wx1, 4.91, -14.40, lo_c, Color.WHITE, false)
		var lo_fr := Color(0.64, 0.70, 0.77)
		var hi_fr := Color(0.86, 0.90, 0.95)
		_box_mm(b, "cua_xanh_xam", wx0 + 0.045, 2.89, -14.635, wx1 - 0.045, 2.935, -14.555, lo_fr, hi_fr, true)
		_box_mm(b, "cua_xanh_xam", wx0 + 0.045, 4.865, -14.635, wx1 - 0.045, 4.91, -14.555, lo_fr, hi_fr, true)
		_box_mm(b, "cua_xanh_xam", wx0 + 0.045, 2.935, -14.635, wx0 + 0.085, 4.865, -14.555, lo_fr, hi_fr, false)
		_box_mm(b, "cua_xanh_xam", wx1 - 0.085, 2.935, -14.635, wx1 - 0.045, 4.865, -14.555, lo_fr, hi_fr, false)
		for wc_i in range(1, 3):
			var wmx := lerpf(wx0 + 0.065, wx1 - 0.065, float(wc_i) / 3.0)
			_box_mm(b, "cua_xanh_xam", wmx - 0.020, 2.935, -14.632, wmx + 0.020, 4.865, -14.558, lo_fr, hi_fr, false)
		for wr_i in range(1, 4):
			var wmy := lerpf(2.91, 4.89, float(wr_i) / 4.0)
			var hh_w := 0.022 if wr_i == 2 else 0.014
			_box_mm(b, "cua_xanh_xam", wx0 + 0.085, wmy - hh_w, -14.628, wx1 - 0.085, wmy + hh_w, -14.562, lo_fr, hi_fr, true)
		_box_mm(b_glass, "kinh_lay_sang", wx0 + 0.055, 2.90, -14.605, wx1 - 0.055, 4.90, -14.585, Color.WHITE, Color.WHITE, false)

	_box_mm_ygrad(b, "tuong_kem", -1.40, y_l15, Z_MIN, 1.40, 3.05, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", -1.40, 4.73, Z_MIN, 1.40, y_l25, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)

	# Mảng bông gió hoa văn ô vuông lồng thoi + chữ thập '+' tâm ô 12 cột x 7 hàng [-1.40 .. +1.40, y: 3.05 .. 4.73] (IMG_5231)
	_box_mm(b, "cot_trang", -1.43, 3.035, -14.77, 1.43, 3.09, -14.37, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.40, 4.69, -14.76, 1.40, 4.73, -14.41, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.40, 3.09, -14.76, -1.36, 4.69, -14.41, lo_c, Color.WHITE, false)
	_box_mm(b, "cot_trang", 1.36, 3.09, -14.76, 1.40, 4.69, -14.41, lo_c, Color.WHITE, false)
	var bz_x0 := -1.36
	var bz_x1 := 1.36
	var bz_y0 := 3.09
	var bz_y1 := 4.69
	var bz_cols := 12
	var bz_rows := 7
	for bc_i in range(1, bz_cols):
		var bcx := lerpf(bz_x0, bz_x1, float(bc_i) / float(bz_cols))
		_box_mm(b, "lam_trang_sang", bcx - 0.013, bz_y0, -14.645, bcx + 0.013, bz_y1, -14.515, lo_c, Color.WHITE, false)
	for br_i in range(1, bz_rows):
		var bry := lerpf(bz_y0, bz_y1, float(br_i) / float(bz_rows))
		_box_mm(b, "lam_trang_sang", bz_x0, bry - 0.013, -14.640, bz_x1, bry + 0.013, -14.520, lo_c, Color.WHITE, true)

	var cw_bz := (bz_x1 - bz_x0) / float(bz_cols)
	var ch_bz := (bz_y1 - bz_y0) / float(bz_rows)
	# 12 thanh đứng tâm ô + 7 thanh ngang tâm ô tạo chữ thập '+' lồng bên trong từng hình thoi (Z tách lớp 0% Z-fighting)
	for bc_i in bz_cols:
		var cxm_p := bz_x0 + (float(bc_i) + 0.5) * cw_bz
		_box_mm(b, "lam_trang_sang", cxm_p - 0.0065, bz_y0, -14.605, cxm_p + 0.0065, bz_y1, -14.555, lo_c, Color.WHITE, false)
	for br_i in bz_rows:
		var cym_p := bz_y0 + (float(br_i) + 0.5) * ch_bz
		_box_mm(b, "lam_trang_sang", bz_x0, cym_p - 0.0065, -14.602, bz_x1, cym_p + 0.0065, -14.558, lo_c, Color.WHITE, true)

	for bc_i in bz_cols:
		var cxa := bz_x0 + float(bc_i) * cw_bz
		var cxb := cxa + cw_bz
		var cxm := 0.5 * (cxa + cxb)
		for br_i in bz_rows:
			var cya := bz_y0 + float(br_i) * ch_bz
			var cyb := cya + ch_bz
			var cym := 0.5 * (cya + cyb)
			_xy_stroke_3d(b, "lam_trang_sang", cxa + 0.010, cym, cxm, cyb - 0.010, 0.018, -14.625, -14.535)
			_xy_stroke_3d(b, "lam_trang_sang", cxm, cyb - 0.010, cxb - 0.010, cym, 0.018, -14.625, -14.535)
			_xy_stroke_3d(b, "lam_trang_sang", cxb - 0.010, cym, cxm, cya + 0.010, 0.018, -14.625, -14.535)
			_xy_stroke_3d(b, "lam_trang_sang", cxm, cya + 0.010, cxa + 0.010, cym, 0.018, -14.625, -14.535)

	# Gờ sê-nô chắn mưa ngoài T2 (đón khít đỉnh hai tường má chéo hậu sảnh tại y = 5.34..5.52)
	_box_mm(b, "cot_trang", -3.49, 5.34, -15.04, 3.49, 5.42, Z_MIN, lo_c, Color.WHITE, true)
	_box_mm(b, "seno_kem_hong", -3.50, 5.42, -15.06, 3.50, 5.52, Z_MIN, lo_pk, Color.WHITE, false)

	# --- C. TẦNG 3 (y in [5.55 .. 10.43]): Băng cửa sổ lớn 24 ô (3x2 khung cánh chính, 6x4 ô kính) + Hệ dầm trần chữ T đậm nét ---
	for sx_3: float in [-1.0, 1.0]:
		_box_mm_ygrad(b, "tuong_kem", minf(sx_3 * 3.38, sx_3 * 1.62), y_l25, Z_MIN, maxf(sx_3 * 3.38, sx_3 * 1.62), y_ceil, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
		_box_mm_ygrad(b, "tuong_kem", minf(sx_3 * 3.38, sx_3 * 1.62), y_ceil, Z_MIN, maxf(sx_3 * 3.38, sx_3 * 1.62), y_top_all, -14.70, h_plinth, y_ceil, lo_w, hi_w, false)
		# Bổ trụ biên trắng mặt ngoài buồng thang Bắc (đã bỏ hộp tai đôi 9.75..10.05 trùng lặp với tai 3 lớp trán chữ A)
		_box_mm(b, "cot_trang", minf(sx_3 * 3.46, sx_3 * 3.18), h_plinth, -14.83, maxf(sx_3 * 3.46, sx_3 * 3.18), y_top_all - 0.16, Z_MIN, lo_c, Color.WHITE, true)

	_box_mm_ygrad(b, "tuong_kem", -1.62, y_l25, Z_MIN, 1.62, 6.95, -14.42, h_plinth, y_ceil, lo_w, hi_w, false)
	_box_mm_ygrad(b, "tuong_kem", -1.62, 9.23, Z_MIN, 1.62, y_ceil, -14.42, h_plinth, y_ceil, lo_w, hi_w, true)
	_box_mm_ygrad(b, "tuong_kem", -1.62, y_ceil, Z_MIN, 1.62, y_top_all, -14.70, h_plinth, y_ceil, lo_w, hi_w, false)

	# Cửa sổ 24 ô (6 cột x 4 hàng) [-1.62 .. +1.62, y: 6.95 .. 9.23]: bệ cửa trắng nhô 3D + phân cấp rõ 3x2 đố cái dày 6.4cm & đố con 2.4cm (Góc 07 item 4)
	_box_mm(b, "cot_trang", -1.67, 6.90, -14.78, 1.67, 6.955, -14.35, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.62, 9.175, -14.77, 1.62, 9.23, -14.39, lo_c, Color.WHITE, true)
	_box_mm(b, "cot_trang", -1.62, 6.955, -14.77, -1.562, 9.175, -14.39, lo_c, Color.WHITE, false)
	_box_mm(b, "cot_trang", 1.562, 6.955, -14.77, 1.62, 9.175, -14.39, lo_c, Color.WHITE, false)

	var lo_f3 := Color(0.60, 0.66, 0.74)
	var hi_f3 := Color(0.84, 0.89, 0.94)
	_box_mm(b, "cua_xanh_xam", -1.562, 6.955, -14.645, 1.562, 7.005, -14.535, lo_f3, hi_f3, true)
	_box_mm(b, "cua_xanh_xam", -1.562, 9.125, -14.645, 1.562, 9.175, -14.535, lo_f3, hi_f3, true)
	_box_mm(b, "cua_xanh_xam", -1.562, 7.005, -14.645, -1.512, 9.125, -14.535, lo_f3, hi_f3, false)
	_box_mm(b, "cua_xanh_xam", 1.512, 7.005, -14.645, 1.562, 9.125, -14.535, lo_f3, hi_f3, false)
	for c24 in range(1, 6):
		var x24 := lerpf(-1.512, 1.512, float(c24) / 6.0)
		var is_main_c := (c24 == 2 or c24 == 4)
		var hw24 := 0.032 if is_main_c else 0.012
		var zc_0 := -14.645 if is_main_c else -14.618
		var zc_1 := -14.535 if is_main_c else -14.562
		var mat24 := "cua_xanh_xam" if is_main_c else "khung_thep_xam"
		_box_mm(b, mat24, x24 - hw24, 7.005, zc_0, x24 + hw24, 9.125, zc_1, lo_f3, hi_f3, false)
	for r24 in range(1, 4):
		var y24 := lerpf(7.005, 9.125, float(r24) / 4.0)
		var is_main_r := (r24 == 2)
		var hh24 := 0.032 if is_main_r else 0.012
		var zr_0 := -14.640 if is_main_r else -14.614
		var zr_1 := -14.540 if is_main_r else -14.566
		var rmat24 := "cua_xanh_xam" if is_main_r else "khung_thep_xam"
		_box_mm(b, rmat24, -1.512, y24 - hh24, zr_0, 1.512, y24 + hh24, zr_1, lo_f3, hi_f3, true)
	_box_mm(b_glass, "kinh_lay_sang", -1.54, 6.99, -14.60, 1.54, 9.14, -14.58, Color.WHITE, Color.WHITE, false)

	# Hệ dầm trần bê tông trắng sáng chữ T sâu 0.52u nổi khối rõ trên nền trần AO (y_ceil = 10.43, bottom = true, 0% giao chồng)
	var lo_bm := Color(0.86, 0.89, 0.94)
	_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.52, -10.95, 3.174, y_ceil, -10.57, lo_bm, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.32, -8.50, 3.174, y_ceil, -8.20, lo_bm, Color.WHITE, true)
	_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.29, -14.42, 3.174, y_ceil, -14.12, lo_bm, Color.WHITE, true)
	var z_spans_ceil: Array = [[-14.12, -10.95], [-10.57, -8.50], [-8.20, -5.78]]
	for zsp: Array in z_spans_ceil:
		var za_c: float = zsp[0]
		var zb_c: float = zsp[1]
		_box_mm(b, "lam_trang_sang", -0.16, y_ceil - 0.35, za_c, 0.16, y_ceil, zb_c, lo_bm, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", -3.174, y_ceil - 0.27, za_c, -2.98, y_ceil, zb_c, lo_bm, Color.WHITE, true)
		_box_mm(b, "lam_trang_sang", 2.98, y_ceil - 0.27, za_c, 3.174, y_ceil, zb_c, lo_bm, Color.WHITE, true)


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

		# Màn tối chắn mặt ngoài phần trên cửa xếp T1 (Y: 2.15..3.03) để nhìn từ Góc 12 ngoài sân có chiều sâu bóng tối tự nhiên
		_box_mm(b, "hoc_toi_thang", minf(x_ol_mid, x_out_in), y_mid1, 11.05, maxf(x_ol_mid, x_out_in), h_plinth + 2.58, 13.85, Color.WHITE, Color.WHITE, false)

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
			_box_mm(b, "len_tuong_nau_do", minf(x_cl_in, side * 20.50), yfs, 10.70, maxf(x_cl_in, side * 20.50), yfs + 0.11, 10.716, lo_sk, Color.WHITE, false)
			_box_mm(b, "len_tuong_nau_do", minf(x_cl_in, side * 20.50), yfs, 14.314, maxf(x_cl_in, side * 20.50), yfs + 0.11, 14.33, lo_sk, Color.WHITE, false)
			_box_mm(b, "len_tuong_nau_do", x_sk_in0, yfs, 10.716, x_sk_in1, yfs + 0.11, 11.15, lo_sk, Color.WHITE, false)
			_box_mm(b, "len_tuong_nau_do", x_sk_in0, yfs, 13.80, x_sk_in1, yfs + 0.11, 14.314, lo_sk, Color.WHITE, false)


func _build_inox_stair_railing_span(
	b: Builder,
	p0: Vector3,
	p1: Vector3,
	rail_h: float,
	post_step: float,
	post_start: bool = true,
	post_end: bool = true
) -> void:
	var lo_in := Color(0.90, 0.93, 0.97)
	var hi_in := Color.WHITE
	var y_sub := rail_h - 0.13
	var y_mid := rail_h * 0.45
	var y_lo := 0.065

	# Tay vịn đôi inox_thang_bong mượt không vân sọc + sống highlight trắng + nút cút đầu nhịp (Góc 11 Action 5)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, rail_h - 0.006, 0.0), p1 + Vector3(0.0, rail_h - 0.006, 0.0), 0.056, 0.026, Color(0.93, 0.96, 0.99), hi_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, rail_h + 0.014, 0.0), p1 + Vector3(0.0, rail_h + 0.014, 0.0), 0.036, 0.014, hi_in, hi_in, false)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, rail_h - 0.025, 0.0), p1 + Vector3(0.0, rail_h - 0.025, 0.0), 0.040, 0.012, Color(0.84, 0.88, 0.94), lo_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, y_sub, 0.0), p1 + Vector3(0.0, y_sub, 0.0), 0.026, 0.026, lo_in, hi_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, y_mid, 0.0), p1 + Vector3(0.0, y_mid, 0.0), 0.018, 0.018, lo_in, hi_in, true)
	_beam_between(b, "inox_thang_bong", p0 + Vector3(0.0, y_lo, 0.0), p1 + Vector3(0.0, y_lo, 0.0), 0.020, 0.020, lo_in, hi_in, true)

	if post_start:
		var e0 := p0 + Vector3(0.0, rail_h - 0.005, 0.0)
		_box_mm(b, "inox_thang_bong", e0.x - 0.029, e0.y - 0.023, e0.z - 0.029, e0.x + 0.029, e0.y + 0.023, e0.z + 0.029, lo_in, hi_in, true)
	if post_end:
		var e1 := p1 + Vector3(0.0, rail_h - 0.005, 0.0)
		_box_mm(b, "inox_thang_bong", e1.x - 0.029, e1.y - 0.023, e1.z - 0.029, e1.x + 0.029, e1.y + 0.023, e1.z + 0.029, lo_in, hi_in, true)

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
			_box_mm(b, "inox_thang_bong", base.x - 0.026, base.y, base.z - 0.026, base.x + 0.026, base.y + 0.012, base.z + 0.026, lo_in, hi_in, true)
			_box_mm(b, "inox_thang_bong", base.x - 0.016, base.y + 0.012, base.z - 0.016, base.x + 0.016, base.y + rail_h - 0.024, base.z + 0.016, lo_in, hi_in, false)
		else:
			_box_mm(b, "inox_thang_bong", base.x - 0.0075, base.y, base.z - 0.0075, base.x + 0.0075, base.y + y_sub, base.z + 0.0075, lo_in, hi_in, false)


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
		_box_mm(b, "da_mai_do_min", minf(side * 23.75, side * 24.23), ly0, 10.95, maxf(side * 23.75, side * 24.23), y_mid, 12.03, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_do_min", minf(side * 23.75, side * 24.23), ly0, 13.00, maxf(side * 23.75, side * 24.23), y_mid, 14.08, lo_tm, Color.WHITE, false)
		_box_mm(b, "da_mai_do_min", minf(side * 24.23, side * 25.30), ly0, 10.95, maxf(side * 24.23, side * 25.30), y_mid, 14.08, lo_tm, Color.WHITE, false)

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

		# 6. Hệ lan can tay vịn đôi inox_thang_bong nối liền đỉnh-tới-đỉnh không đứt gãy trên đỉnh gờ bê tông
		if f == 0:
			_build_inox_stair_railing_span(b, Vector3(side * 20.38, y_fl + curb_start, 12.34), Vector3(x_in_land, y_fl + curb_start, 12.34), rail_h, 0.14, true, false)
		_build_inox_stair_railing_span(b, Vector3(x_in_land, y_fl + curb_start, 12.34), Vector3(x_out_land, y_mid + curb_top, 12.34), rail_h, 0.145, true, true)
		_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_top, 12.34), Vector3(x_out_land, y_mid + curb_start, 12.69), rail_h, 0.175, false, false)
		_build_inox_stair_railing_span(b, Vector3(x_out_land, y_mid + curb_start, 12.69), Vector3(x_in_land, y_top + curb_top, 12.69), rail_h, 0.145, true, true)

		if f == f_cnt - 2:
			_build_inox_stair_railing_span(b, Vector3(x_in_land, y_top + curb_top, 12.69), Vector3(x_in_land, y_top + curb_top, 10.72), rail_h, 0.145, false, true)
		else:
			_build_inox_stair_railing_span(b, Vector3(x_in_land, y_top + curb_top, 12.69), Vector3(x_in_land, y_top + curb_start, 12.34), rail_h, 0.175, false, false)
