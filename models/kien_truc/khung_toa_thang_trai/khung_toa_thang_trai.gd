@tool
extends "res://hd2d/core/gen.gd"
## Bước 1 (Vòng 2/3) — Khung Tòa Thẳng Bên Trái 3 Lầu (Trường Cao Nguyên, tỉ lệ thực 1 u = 1 m = 32 texels).
## Gốc (0, 0, 0) tại tâm mặt đáy tiếp đất (đặt tại (-11.10, 0.0, -11.55) trên bản đồ).
## Khổ bao cục bộ chính: x in [-4.70 .. +4.70] (9.40 u), z in [-14.85 .. +14.85] (29.70 u).
## Mặt Đông (+X): hành lang mở 3 tầng lát gạch kem, ghế đá mài vàng 6 ô thoáng T1, lan can ống tròn inox T2-3, dầm hộp âm & đèn cầu 3D có ống gen, cửa lớp 2 cánh pano nổi & biển PHÒNG 101..305 bitmask 3D.
## Mặt Tây (-X): hốc cửa sắt xếp sảnh giữa T1 có thềm xi măng đỏ cam, 2 bồn gạch chữ công mạch tối, thềm bê tông 0.65m + 32 tấm đan đục lỗ, cửa sổ hộp phào vuông 3 tầng & ống PVC đứng có măng-xông.
## 2 Đầu hồi Bắc (-Z) & Nam (+Z): móng đá chẻ cân sáng, bồn gạch thẻ chữ công chân hồi lòng sâu, trụ biên 0.72m phẳng mặt cửa xếp, cầu thang chữ U 10 bậc tay vịn đôi inox có trụ cái & biển Trung Tâm Kỹ Năng Sư Phạm 3 dòng bitmask thật.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

@export var total_width := 9.40:
	set(v):
		total_width = maxf(5.0, v)
		_queue()
@export var total_length := 29.70:
	set(v):
		total_length = maxf(12.0, v)
		_queue()
@export var corridor_depth := 2.50:
	set(v):
		corridor_depth = clampf(v, 1.4, 4.0)
		_queue()
@export var plinth_height := 0.45:
	set(v):
		plinth_height = clampf(v, 0.20, 1.0)
		_queue()
@export var floors := 3:
	set(v):
		floors = clampi(v, 1, 5)
		_queue()
@export var floor_height := 3.40:
	set(v):
		floor_height = clampf(v, 2.6, 4.5)
		_queue()
@export var bays := 7:
	set(v):
		bays = clampi(v, 3, 11)
		_queue()
@export var roof_peak_height := 1.85:
	set(v):
		roof_peak_height = clampf(v, 0.8, 3.2)
		_queue()
@export var roof_overhang := 0.60:
	set(v):
		roof_overhang = clampf(v, 0.25, 1.2)
		_queue()
@export var porch_awning_ext := 1.38:
	set(v):
		porch_awning_ext = clampf(v, 0.65, 2.0)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-total_width * 0.5, -total_length * 0.5, total_width, total_length)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf := transform
	var out := Rect2()
	for i in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = Palette.materials().duplicate()

	# Góc 14 (Loop 3) — Neutral granite split-stone plinth with dark recessed mortar, warm apricot-terracotta brick & clean roller plaster
	mats["da_che_chan_tuong"] = Palette._amat(3, ["#424346", "#5a5b5e", "#747578", "#909092"], {"aux0": "#323336", "course": 5.5, "block_w": 12.5, "rough": 0.84, "spec": 0.20, "bump": 0.30})
	mats["gach_op_cam"] = Palette._smat(22, ["#a66040", "#bf7854", "#d4916c", "#cfc6b8"], {"course": 3.4, "rough": 0.74, "spec": 0.24, "bump": 0.24, "moss": 0.0})
	mats["tuong_kem_sang"] = Palette._smat(11, ["#cbc6b6", "#dcd8c8", "#ece9dc", "#f7f5ec"], {"rough": 0.84, "spec": 0.20, "bump": 0.015})
	mats["tuong_kem_dam"] = Palette._smat(11, ["#b5b0a4", "#c7c2b6", "#d9d4c8", "#eae6da"], {"rough": 0.85, "spec": 0.16, "bump": 0.03})
	mats["bac_granito_do"] = Palette._amat(1, ["#6e3434", "#8e4742", "#ad5d54", "#c8776b"], {"aux0": "#eaded2", "aux1": "#b8ada4", "aux2": "#452022", "chip_density": 0.72, "rough": 0.38, "spec": 0.52, "bump": 0.025})
	mats["diem_mai_nau"] = Palette._smat(11, ["#5e3430", "#7c463f", "#9a5a50", "#b57266"], {"rough": 0.72, "spec": 0.24, "bump": 0.02})
	mats["bien_nen_trang"] = Palette._smat(11, ["#dce2ec", "#eaeef5", "#f5f7fb", "#ffffff"], {"rough": 0.42, "spec": 0.52, "bump": 0.01})

	# Góc 15 (Loop 3) — Neutral precast drain slabs, dark-grey drainage slots, dark-mortar planter brick, soft shaded alcove & galvanized iron
	mats["tam_dan_muong"] = Palette._cmat(["#6e6a63", "#848078", "#9a958c", "#afa99f"], {"joint_step": 0.0, "agg_strength": 0.022, "rough": 0.89, "spec": 0.14, "bump": 0.12})
	mats["khe_dan_muong"] = Palette._smat(26, ["#232528", "#2d3034", "#383b40", "#44484e"], {"rough": 0.94, "spec": 0.04, "bump": 0.01})
	mats["them_cua_do_cam"] = Palette._cmat(["#7c4c3b", "#975f4b", "#b2755d", "#c98e74"], {"joint_step": 0.0, "agg_strength": 0.018, "rough": 0.66, "spec": 0.28, "bump": 0.08})
	mats["gach_xay_bon_cam"] = Palette._amat(3, ["#6c3622", "#964e32", "#ba6844", "#d48158"], {"aux0": "#2f2a27", "course": 3.2, "block_w": 7.2, "rough": 0.78, "spec": 0.22, "bump": 0.34})
	mats["op_chan_da_xam"] = Palette._amat(3, ["#282b32", "#383c45", "#4b505c", "#606674"], {"aux0": "#1e2026", "course": 4.8, "block_w": 10.0, "rough": 0.48, "spec": 0.38, "bump": 0.34})
	mats["kinh_cua"] = Palette._smat(9, ["#1b222a", "#27313d", "#364454", "#4c5d70"], {"rough": 0.22, "spec": 0.72, "bump": 0.04, "emissive": 0.0})
	mats["kinh_cua_tay"] = Palette._smat(11, ["#162436", "#20344c", "#2c4664", "#3c5c80"], {"rough": 0.16, "spec": 0.86, "bump": 0.008})
	mats["cua_xanh_xam"] = Palette._smat(11, ["#4f5862", "#606a75", "#737e8a", "#88939e"], {"rough": 0.48, "spec": 0.40, "bump": 0.04})
	mats["ong_pvc_xam"] = Palette._smat(26, ["#5a6063", "#72787b", "#8b9295", "#a4abae"], {"rough": 0.40, "spec": 0.54, "bump": 0.015})
	mats["hoc_toi_sanh"] = Palette._smat(11, ["#262930", "#32363f", "#3f444f", "#4e5461"], {"rough": 0.94, "spec": 0.04, "bump": 0.005})
	mats["sat_xep_ma_kem"] = Palette._smat(20, ["#6d737c", "#8e959f", "#b3bac4", "#e4e9f0"], {"rough": 0.28, "spec": 0.82, "bump": 0.03})
	mats["sat_xep_dong_nau"] = Palette._smat(11, ["#322f24", "#423e30", "#544f3e", "#66604c"], {"rough": 0.46, "spec": 0.48, "bump": 0.04})

	# Góc 14, 16 & 17 (Loop 3) — Dedicated smooth granito, glazed 40cm/50cm ceramic, sloped non-grouted skirting & polished inox 304
	mats["gach_lat_hanh_lang"] = mats["gach_hanh_lang_kem"]
	mats["gach_hanh_lang_t1_xam"] = Palette._amat(2, ["#b8bcc0", "#c4c8cb", "#d0d3d5", "#dcdedf"], {"aux0": "#a2a5a8", "course": 16.0, "rough": 0.40, "spec": 0.44, "bump": 0.015})
	mats["gach_vien_do_t1"] = Palette._amat(2, ["#7a3e36", "#83443c", "#8d4b42", "#965248"], {"aux0": "#663630", "course": 16.0, "rough": 0.42, "spec": 0.42, "bump": 0.015})
	mats["da_mai_xam_kem"] = Palette._amat(1, ["#b8b4aa", "#c3bfb5", "#cecac0", "#d8d4ca"], {"aux0": "#e2ded4", "aux1": "#9e9a90", "aux2": "#7c786e", "chip_density": 0.45, "rough": 0.48, "spec": 0.36, "bump": 0.02})
	mats["gach_len_cheo_thang"] = Palette._smat(11, ["#7a6352", "#947a66", "#ad927c", "#c6ad97"], {"rough": 0.44, "spec": 0.44, "bump": 0.02})
	mats["da_bac_do_hong"] = Palette._amat(1, ["#7c4640", "#9c5c52", "#b87468", "#d49082"], {"aux0": "#efe4d8", "aux1": "#bfa99e", "aux2": "#4a2220", "chip_density": 0.72, "rough": 0.38, "spec": 0.50, "bump": 0.025})
	mats["bantran_bong_den"] = Palette._smat(11, ["#d6cca4", "#ebe2be", "#f8f3dc", "#fffef4"], {"rough": 0.24, "spec": 0.64, "bump": 0.01, "emissive": 0.92, "emit_color": Color(1.0, 0.94, 0.80)})
	mats["nhua_pvc_trang"] = Palette._smat(11, ["#b4bcc8", "#cdd5df", "#e6ebf1", "#fcfdff"], {"rough": 0.28, "spec": 0.68, "bump": 0.015})

	# Safe fallbacks for shared palette keys
	if not mats.has("co_bon_cay"):
		mats["co_bon_cay"] = mats.get("co_xanh", Palette._smat(11, ["#2b4a26", "#3d6634", "#538546", "#6ea35c"], {"rough": 0.92, "spec": 0.08}))
	if not mats.has("bo_via_da"):
		mats["bo_via_da"] = mats.get("xi_mang_xam", mats["da_che_chan_tuong"])
	if not mats.has("bang_cong_xanh"):
		mats["bang_cong_xanh"] = Palette._smat(11, ["#133b78", "#1b4f9c", "#2566c2", "#387ee0"], {"rough": 0.36, "spec": 0.54})
	if not mats.has("hang_rao_sat"):
		mats["hang_rao_sat"] = mats["hoc_toi_sanh"]

	b.mats = mats

	var hw := total_width * 0.5 # 4.70
	var hl := total_length * 0.5 # 14.85

	# Key local X coordinates (x_gable_pil_e = x_part + 0.04 = +2.24 -> exact 0.72m East gable pilaster flush with stairwell gate!)
	var x_wall_w := -hw + 0.10 # -4.60
	var x_part := hw - corridor_depth # +2.20 (classroom-corridor wall)
	var x_gable_pil_e := x_part + 0.04 # +2.24
	var col_size := 0.36
	var x_col_e := hw - 0.18 # +4.52 (outer face of East colonnade)
	var x_col_cx := x_col_e - col_size * 0.5 # +4.34

	# Key local Z coordinates
	var z_wall_n := -hl + 0.37 # -14.48
	var z_wall_s := hl - 0.37 # +14.48
	var z_col_n := z_wall_n + col_size * 0.5 # -14.30
	var z_col_s := z_wall_s - col_size * 0.5 # +14.30

	var z_cols: Array[float] = _compute_column_z(z_col_n, z_col_s, bays)
	var n_bays := z_cols.size() - 1
	var z_stair_n: float = z_cols[1]
	var z_stair_s: float = z_cols[n_bays - 1]
	var mid_open_bay := int(n_bays / 2)

	# West Floor-1 central folding-gate alcove coordinates (Góc 15)
	var z_wgate_center: float = (z_cols[mid_open_bay] + z_cols[mid_open_bay + 1]) * 0.5
	var wgate_half := 1.48
	var z_wgate_a := z_wgate_center - wgate_half
	var z_wgate_b := z_wgate_center + wgate_half
	var x_alcove_back := x_wall_w + 0.85 # -3.75
	var y_wgate_sill := 0.245

	var y0 := plinth_height # 0.45
	var y_top := y0 + float(floors) * floor_height # 10.65

	var c_ao_base := Color(0.74, 0.74, 0.73)
	var c_ao_mid := Color(0.88, 0.88, 0.91)
	var c_hi := Color(0.99, 0.98, 0.97)
	var c_roof_lo := Color(0.86, 0.82, 0.84)
	var c_roof_hi := Color(1.0, 0.98, 0.96)

	var body_l := z_wall_s - z_wall_n
	var mid_z_len := z_stair_s - z_stair_n
	var f1_tile_t := 0.04
	var y_plinth_top := y0 - f1_tile_t # 0.41
	var stair_well_depth := 3.05
	var gable_wall_t := 0.34

	# -------------------------------------------------------------------------
	# 1. PLINTH FOUNDATION, FLOOR-1 PAVING, PLANTERS & ENTRANCE STEPS
	# -------------------------------------------------------------------------
	var east_plinth_l := body_l - 0.14
	b.boxp("tuong_kem_dam", Vector3((x_alcove_back + x_col_e - 0.04) * 0.5, y_plinth_top * 0.5, 0.0),
		Vector3((x_col_e - 0.04) - x_alcove_back, y_plinth_top, east_plinth_l), c_ao_base, c_hi)
	var west_n_len := z_wgate_a - z_wall_n
	if west_n_len > 0.1:
		b.boxp("tuong_kem_dam", Vector3((x_wall_w + x_alcove_back) * 0.5, y_plinth_top * 0.5, (z_wall_n + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - x_wall_w, y_plinth_top, west_n_len), c_ao_base, c_hi)
	var west_s_len := z_wall_s - z_wgate_b
	if west_s_len > 0.1:
		b.boxp("tuong_kem_dam", Vector3((x_wall_w + x_alcove_back) * 0.5, y_plinth_top * 0.5, (z_wgate_b + z_wall_s) * 0.5),
			Vector3(x_alcove_back - x_wall_w, y_plinth_top, west_s_len), c_ao_base, c_hi)

	# West rear dark charcoal split-stone base cladding ("op_chan_da_xam") tightened right to z_wgate_a/b (0 pink gap, Góc 15!)
	for seg_w: Array in [[z_wall_n - 0.02, z_wgate_a], [z_wgate_b, z_wall_s + 0.02]]:
		var z_wa: float = seg_w[0]
		var z_wb: float = seg_w[1]
		if z_wb > z_wa + 0.1:
			var zw_c := (z_wa + z_wb) * 0.5
			var zw_l := z_wb - z_wa
			b.boxp("op_chan_da_xam", Vector3(x_wall_w - 0.014, (0.115 + 0.435) * 0.5, zw_c),
				Vector3(0.028, 0.320, zw_l), Color(0.76, 0.78, 0.82), Color.WHITE)
			b.box("gach_op_cam", Transform3D(Basis(), Vector3(x_wall_w - 0.016, (0.435 + 0.456) * 0.5, zw_c)),
				Vector3(0.032, 0.021, zw_l), Color(0.86, 0.80, 0.78), Color.WHITE, true)

	# North & South Gable split-stone plinth facing ("da_che_chan_tuong"), stopping at x_gable_pil_e (+2.24) (Góc 14)
	var gable_plinth_x0 := x_wall_w - 0.03
	for sgn: float in [-1.0, 1.0]:
		var z_trim: float = sgn * (z_wall_s + 0.02)
		b.boxp("da_che_chan_tuong", Vector3((gable_plinth_x0 + x_gable_pil_e) * 0.5, y0 * 0.5, z_trim),
			Vector3(x_gable_pil_e - gable_plinth_x0, y0, 0.045), Color(0.90, 0.90, 0.92), Color.WHITE)

	# East colonnade plinth facing along non-step bays (tightened right up to central column inner edges, Góc 16 Action 3)
	var za_col_mid: float = z_cols[mid_open_bay] + col_size * 0.5
	var zb_col_mid: float = z_cols[mid_open_bay + 1] - col_size * 0.5
	for seg_e: Array in [[z_stair_n + 0.26, za_col_mid], [zb_col_mid, z_stair_s - 0.26]]:
		var ze_a: float = seg_e[0]
		var ze_b: float = seg_e[1]
		if ze_b > ze_a + 0.1:
			var ze_c := (ze_a + ze_b) * 0.5
			var ze_l := ze_b - ze_a
			b.boxp("da_che_chan_tuong", Vector3(x_col_e - 0.042, 0.04, ze_c),
				Vector3(0.11, 0.08, ze_l), Color(0.88, 0.88, 0.90), Color.WHITE)
			b.boxp("gach_op_cam", Vector3(x_col_e - 0.045, (0.08 + y_plinth_top) * 0.5, ze_c),
				Vector3(0.12, y_plinth_top - 0.08, ze_l), Color(0.90, 0.88, 0.88), Color.WHITE)

	# Floor-1 paved top surface (y = 0.41 .. 0.45, zero overlap anywhere!):
	# (a) Classroom interior floor slab trimmed to mid_z_len + West end rooms, leaving stairwell shafts for 2-tone terrazzo! (Góc 17 Action 1)
	b.boxp("gach_hanh_lang_kem", Vector3((x_alcove_back + x_part) * 0.5, y0 - f1_tile_t * 0.5, 0.0),
		Vector3(x_part - x_alcove_back, f1_tile_t, mid_z_len), Color(0.92, 0.91, 0.90), Color.WHITE)
	var x_sw_back := x_part - stair_well_depth
	for sgn: float in [-1.0, 1.0]:
		var z_ew0 := minf(sgn * z_stair_s, sgn * (z_wall_s - 0.02))
		var z_ew1 := maxf(sgn * z_stair_s, sgn * (z_wall_s - 0.02))
		if x_sw_back > x_alcove_back + 0.05 and z_ew1 > z_ew0 + 0.05:
			b.boxp("gach_hanh_lang_kem", Vector3((x_alcove_back + x_sw_back) * 0.5, y0 - f1_tile_t * 0.5, (z_ew0 + z_ew1) * 0.5),
				Vector3(x_sw_back - x_alcove_back, f1_tile_t, z_ew1 - z_ew0), Color(0.92, 0.91, 0.90), Color.WHITE)
		# Under-gable-wall strip for stairwell X range
		var z_ug0 := minf(sgn * (z_wall_s - gable_wall_t), sgn * (z_wall_s - 0.01))
		var z_ug1 := maxf(sgn * (z_wall_s - gable_wall_t), sgn * (z_wall_s - 0.01))
		if z_ug1 > z_ug0 + 0.02:
			b.boxp("gach_hanh_lang_kem", Vector3((x_sw_back + x_part) * 0.5, y0 - f1_tile_t * 0.5, (z_ug0 + z_ug1) * 0.5),
				Vector3(x_part - x_sw_back, f1_tile_t, z_ug1 - z_ug0), Color(0.92, 0.91, 0.90), Color.WHITE)

	# Floor-1 2-tone terrazzo mats inside North & South stairwell ground floors (behind stairwell gate, Góc 17 Action 1!)
	_add_two_tone_lobby_mat(b, x_sw_back + 0.01, x_part, z_wall_n + gable_wall_t, z_stair_n, y0 - f1_tile_t, y0, 0.15)
	_add_two_tone_lobby_mat(b, x_sw_back + 0.01, x_part, z_stair_s, z_wall_s - gable_wall_t, y0 - f1_tile_t, y0, 0.15)

	if west_n_len > 0.1:
		b.boxp("gach_hanh_lang_kem", Vector3((x_wall_w + 0.02 + x_alcove_back) * 0.5, y0 - f1_tile_t * 0.5, (z_wall_n + 0.02 + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - (x_wall_w + 0.02), f1_tile_t, west_n_len - 0.02), Color(0.92, 0.91, 0.90), Color.WHITE)
	if west_s_len > 0.1:
		b.boxp("gach_hanh_lang_kem", Vector3((x_wall_w + 0.02 + x_alcove_back) * 0.5, y0 - f1_tile_t * 0.5, (z_wgate_b + z_wall_s - 0.02) * 0.5),
			Vector3(x_alcove_back - (x_wall_w + 0.02), f1_tile_t, west_s_len - 0.02), Color(0.92, 0.91, 0.90), Color.WHITE)

	# (b) East corridor Floor-1 cool light-grey 50cm square tiles + 0.22m terracotta-red outer border strip (middle 5 classroom bays, X-disjoint, bottom = true overhanging bullnose)
	var x_f1_border_0 := x_col_cx - 0.22 # +4.12
	var x_f1_border_1 := x_col_cx # +4.34
	var x_f1_slab_e := x_col_e + 0.02 # +4.54
	b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_part + x_f1_border_0) * 0.5, y0 - f1_tile_t * 0.5, 0.0)),
		Vector3(x_f1_border_0 - x_part, f1_tile_t, mid_z_len), Color(0.94, 0.94, 0.94), Color.WHITE, true)
	b.box("gach_vien_do_t1", Transform3D(Basis(), Vector3((x_f1_border_0 + x_f1_border_1) * 0.5, y0 - f1_tile_t * 0.5, 0.0)),
		Vector3(x_f1_border_1 - x_f1_border_0, f1_tile_t, mid_z_len), Color(0.92, 0.92, 0.92), Color.WHITE, true)
	b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_f1_border_1 + x_f1_slab_e) * 0.5, y0 - f1_tile_t * 0.5, 0.0)),
		Vector3(x_f1_slab_e - x_f1_border_1, f1_tile_t, mid_z_len), Color(0.93, 0.93, 0.93), Color.WHITE, true)

	# (c) North & South stairwell outer porch Floor-1 two-tone terrazzo mats (zero overlap!)
	_add_two_tone_lobby_mat(b, x_part, x_col_e + 0.02, z_wall_n + 0.01, z_stair_n, y0 - f1_tile_t, y0, 0.16)
	_add_two_tone_lobby_mat(b, x_part, x_col_e + 0.02, z_stair_s, z_wall_s - 0.01, y0 - f1_tile_t, y0, 0.16)

	# Continuous East concrete apron reaching flush to East drain strip (eliminates 0.32m dirt gap, Góc 16 Action 3!)
	b.boxp("xi_mang_xam", Vector3(((x_col_e - 0.02) + (x_col_e + 0.50)) * 0.5, 0.013, 0.0),
		Vector3(0.52, 0.026, total_length), c_ao_mid, c_hi)
	_build_east_drain_strip(b, x_col_e + 0.50, -hl + 0.05, hl - 0.05)

	# Central East entrance 3-step two-tone terrazzo run widened cleanly to column faces + slim golden side cheek curbs
	var za_step_mid := za_col_mid + 0.02
	var zb_step_mid := zb_col_mid - 0.02
	_add_two_tone_step_run_x(b, x_col_e, 0.48, za_step_mid, zb_step_mid, 0.026, y0, "da_bac_do_hong")
	for z_cheek: float in [za_col_mid + 0.01, zb_col_mid - 0.01]:
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_col_e + 0.245, 0.186, z_cheek)),
			Vector3(0.49, 0.32, 0.02), Color(0.86, 0.83, 0.78), Color.WHITE, true)

	# Gable-foot hollow brick planters, corner column planters, z_stair rainwater catch boxes & 2-way porch steps (Góc 14 & Góc 17)
	_build_gable_planters_and_porch_steps(
		b,
		x_wall_w,
		x_gable_pil_e,
		x_col_cx,
		x_col_e,
		col_size,
		z_wall_s,
		z_col_s,
		z_stair_s,
		y0
	)

	# West rear perimeter concrete apron (0.65m), sealed-end perforated drain slabs ('tam_dan_muong') & 2 U-shaped brick planters (Góc 14 & 15)
	_build_west_rear_apron_and_drain(b, x_wall_w, z_wall_n - 0.12, z_wall_s + 0.12, z_wall_s)
	_build_west_brick_planters(b, x_wall_w)

	# -------------------------------------------------------------------------
	# 2. CLASSROOM BLOCK CORE (WITH WEST GATE ALCOVE), STAIRWELL SHAFTS & SLABS
	# -------------------------------------------------------------------------
	var room_w := x_part - x_wall_w # 6.80 u
	var room_cx := (x_wall_w + x_part) * 0.5
	var total_wall_h := float(floors) * floor_height # 10.20 u
	var c_wall_lo := Color(0.85, 0.85, 0.84)

	# Floor 1 central classroom core split cleanly around West central folding-gate alcove
	var y_f1_top := y0 + floor_height
	var y_wgate_top := y0 + 2.18 # 2.63
	b.boxp("tuong_kem", Vector3((x_alcove_back + x_part) * 0.5, y0 + floor_height * 0.5, 0.0),
		Vector3(x_part - x_alcove_back, floor_height, mid_z_len), c_wall_lo, c_hi)
	var alc_n_len := z_wgate_a - z_stair_n
	if alc_n_len > 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_alcove_back) * 0.5, y0 + floor_height * 0.5, (z_stair_n + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - x_wall_w, floor_height, alc_n_len), c_wall_lo, c_hi)
	var alc_s_len := z_stair_s - z_wgate_b
	if alc_s_len > 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_alcove_back) * 0.5, y0 + floor_height * 0.5, (z_wgate_b + z_stair_s) * 0.5),
			Vector3(x_alcove_back - x_wall_w, floor_height, alc_s_len), c_wall_lo, c_hi)
	b.box("tuong_kem", Transform3D(Basis(), Vector3((x_wall_w + x_alcove_back) * 0.5, (y_wgate_top + y_f1_top) * 0.5, z_wgate_center)),
		Vector3(x_alcove_back - x_wall_w, y_f1_top - y_wgate_top, z_wgate_b - z_wgate_a), c_wall_lo, c_hi, true)

	# Lower alcove cheek plaster liners sealing y = 0.118 .. 0.46 at both jamb bases (Góc 15 Action 2!)
	for z_chk_w: float in [z_wgate_a - 0.015, z_wgate_b + 0.015]:
		b.boxp("tuong_kem", Vector3((x_wall_w + (-4.32)) * 0.5, (0.118 + 0.46) * 0.5, z_chk_w),
			Vector3((-4.32) - x_wall_w, 0.46 - 0.118, 0.03), c_wall_lo, c_hi)

	# Floors 2 & 3 uninterrupted central classroom core
	if floors > 1:
		var upper_h := float(floors - 1) * floor_height
		b.boxp("tuong_kem", Vector3(room_cx, y_f1_top + upper_h * 0.5, 0.0),
			Vector3(room_w, upper_h, mid_z_len), c_wall_lo, c_hi)

	# West central gate recessed dark lobby backdrop, dark interior floor, smooth red-orange cement sill & 24-cell gate (Góc 15 Action 2!)
	b.box("hoc_toi_sanh", Transform3D(Basis(), Vector3((-4.26 + x_alcove_back) * 0.5, (0.24 + y_wgate_top - 0.01) * 0.5, z_wgate_center)),
		Vector3(x_alcove_back - (-4.26), (y_wgate_top - 0.01) - 0.24, (z_wgate_b - z_wgate_a) - 0.02), Color(0.95, 0.95, 1.0), Color.WHITE, true)
	b.boxp("bo_via_da", Vector3((-4.32 + (-4.26)) * 0.5, (0.24 + y0) * 0.5, z_wgate_center),
		Vector3((-4.26) - (-4.32), y0 - 0.24, (z_wgate_b - z_wgate_a) - 0.02), Color(0.26, 0.26, 0.29), Color(0.36, 0.36, 0.40))
	b.boxp("them_cua_do_cam", Vector3(((x_wall_w - 0.12) + (-4.32)) * 0.5, (0.118 + y_wgate_sill) * 0.5, z_wgate_center),
		Vector3((-4.32) - (x_wall_w - 0.12), y_wgate_sill - 0.118, z_wgate_b - z_wgate_a), Color(0.82, 0.76, 0.72), Color.WHITE)
	b.box("them_cua_do_cam", Transform3D(Basis(), Vector3(((x_wall_w - 0.132) + (-4.38)) * 0.5, y_wgate_sill - 0.014, z_wgate_center)),
		Vector3((-4.38) - (x_wall_w - 0.132), 0.028, z_wgate_b - z_wgate_a), Color(0.88, 0.82, 0.78), Color.WHITE, true)
	_add_west_central_gate(b, x_wall_w + 0.18, y_wgate_sill, y_wgate_top, z_wgate_a, z_wgate_b)

	# North & South end blocks with deepened 3.05m stairwell shaft & 0.72m East pilaster boundary (brick_x1 = x_part - 0.68 = +1.52)
	var end_west_w := room_w - stair_well_depth # 3.75 u
	var end_west_cx := x_wall_w + end_west_w * 0.5
	var end_bay_len := z_wall_s - z_stair_s
	var brick_x1 := x_part - 0.68 # +1.52
	for sgn: float in [-1.0, 1.0]:
		var z_bay_c: float = sgn * (z_stair_s + z_wall_s) * 0.5
		b.boxp("tuong_kem", Vector3(end_west_cx, y0 + total_wall_h * 0.5, z_bay_c),
			Vector3(end_west_w, total_wall_h, end_bay_len), c_wall_lo, c_hi)
		var z_gw: float = sgn * (z_wall_s - gable_wall_t * 0.5)
		b.boxp("tuong_kem", Vector3((x_wall_w + brick_x1) * 0.5, y0 + total_wall_h * 0.5, z_gw),
			Vector3(brick_x1 - x_wall_w, total_wall_h, gable_wall_t), c_wall_lo, c_hi)
		# Inner stairwell mouth jamb pilaster at +-z_stair_s + skirting base around gate jambs (Góc 14 & Góc 17!)
		b.boxp("tuong_kem_sang", Vector3((x_part + x_gable_pil_e) * 0.5, y0 + total_wall_h * 0.5, sgn * z_stair_s),
			Vector3(x_gable_pil_e - x_part, total_wall_h, col_size), Color(0.90, 0.89, 0.88), c_hi)
		b.boxp("gach_len_tuong", Vector3(x_gable_pil_e + 0.012, y0 + 0.07, sgn * z_stair_s),
			Vector3(0.024, 0.14, col_size - 0.02), Color(0.88, 0.86, 0.84), Color.WHITE)
		b.boxp("gach_len_tuong", Vector3(x_gable_pil_e + 0.012, y0 + 0.07, sgn * (z_col_s + 0.02)),
			Vector3(0.024, 0.14, col_size), Color(0.88, 0.86, 0.84), Color.WHITE)

	# Floor slabs, bright white underside ceilings ("cot_trang", bottom = true), non-overlapping floor tiles & deep coffer AO beams (Góc 16 Action 4)
	var slab_t := 0.16
	var tile_t := 0.03
	var c_ceil_lo := Color(0.92, 0.91, 0.89)
	var c_ceil_hi := Color(0.99, 0.98, 0.96)
	var c_beam_lo := Color(0.76, 0.79, 0.85)
	var c_beam_hi := Color(0.99, 0.99, 0.98)
	var east_beam_w := col_size - 0.04 # 0.32 -> x in [+4.18 .. +4.50]
	var deck_x1 := x_col_e - 0.02 # +4.50
	var soffit_x1 := x_col_cx - east_beam_w * 0.5 # +4.18

	for f in range(1, floors + 1):
		var yf := y0 + float(f) * floor_height
		if f < floors:
			b.box("cot_trang", Transform3D(Basis(), Vector3((x_part - 0.08 + soffit_x1) * 0.5, yf - tile_t - slab_t * 0.5, 0.0)),
				Vector3(soffit_x1 - (x_part - 0.08), slab_t, body_l - 0.04), c_ceil_lo, c_ceil_hi, true)
			# Tile ends at x_col_cx (+4.34) with white outer slab edge trim [x_col_cx .. deck_x1] -> 0% coplanarity at x = +4.50!
			b.boxp("gach_hanh_lang_kem", Vector3((x_part + x_col_cx) * 0.5, yf - tile_t * 0.5, 0.0),
				Vector3(x_col_cx - x_part, tile_t, mid_z_len), Color(0.92, 0.91, 0.90), Color.WHITE)
			b.boxp("cot_trang", Vector3((x_col_cx + deck_x1) * 0.5, yf - tile_t * 0.5, 0.0),
				Vector3(deck_x1 - x_col_cx, tile_t, mid_z_len), c_ao_mid, c_hi)
			_add_two_tone_lobby_mat(b, x_part, x_col_cx, z_wall_n + 0.03, z_stair_n, yf - tile_t, yf, 0.15)
			_add_two_tone_lobby_mat(b, x_part, x_col_cx, z_stair_s, z_wall_s - 0.03, yf - tile_t, yf, 0.15)
			for sgn_e: float in [-1.0, 1.0]:
				var ze0 := minf(sgn_e * z_stair_s, sgn_e * (z_wall_s - 0.03))
				var ze1 := maxf(sgn_e * z_stair_s, sgn_e * (z_wall_s - 0.03))
				b.boxp("cot_trang", Vector3((x_col_cx + deck_x1) * 0.5, yf - tile_t * 0.5, (ze0 + ze1) * 0.5),
					Vector3(deck_x1 - x_col_cx, tile_t, ze1 - ze0), c_ao_mid, c_hi)
		else:
			b.box("cot_trang", Transform3D(Basis(), Vector3((x_wall_w + soffit_x1) * 0.5, yf - 0.095, 0.0)),
				Vector3(soffit_x1 - x_wall_w, 0.19, body_l), c_ceil_lo, c_ceil_hi, true)

		# Longitudinal East colonnade beam (spans yf - 0.43 .. yf - 0.03 -> 0 overlap with tile_t layer!)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, yf - tile_t - 0.20, 0.0)),
			Vector3(east_beam_w, 0.40, body_l - 0.04), c_beam_lo, c_beam_hi, true)

		# Segmented wall-side longitudinal coffer beams along classroom bays (deepens ceiling coffer AO, Góc 16 Action 4!)
		for bi_w in range(1, n_bays - 1):
			var zw_a: float = z_cols[bi_w] + 0.15
			var zw_b: float = z_cols[bi_w + 1] - 0.15
			if zw_b > zw_a + 0.1:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_part + 0.05, yf - 0.31, (zw_a + zw_b) * 0.5)),
					Vector3(0.10, 0.24, zw_b - zw_a), c_beam_lo, c_beam_hi, true)

		# West horizontal floor band in soft cream 'tuong_kem_sang' (blends naturally on West facade, Góc 15 Action 5!)
		b.boxp("tuong_kem_sang", Vector3(x_wall_w - 0.020, yf - 0.095, 0.0),
			Vector3(0.04, 0.22, body_l + 0.02), Color(0.88, 0.87, 0.85), c_hi)

		# Stairwell partition beam along x = x_part across North & South stairwell mouths (bottom at yf - 0.43 = 3.42)
		for sgn: float in [-1.0, 1.0]:
			var z_st_a := minf(sgn * z_stair_s, sgn * z_col_s) + col_size * 0.5
			var z_st_b := maxf(sgn * z_stair_s, sgn * z_col_s) - col_size * 0.5
			if z_st_b > z_st_a + 0.1:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_part + 0.04, yf - 0.31, (z_st_a + z_st_b) * 0.5)),
					Vector3(0.22, 0.24, z_st_b - z_st_a), c_beam_lo, c_beam_hi, true)

		# Deep white transverse concrete beams clamped cleanly outside stairwell pilasters (Góc 16 Action 4!)
		for idx_b in z_cols.size():
			var zc: float = z_cols[idx_b]
			var xb_0 := (x_gable_pil_e + 0.005) if (idx_b <= 1 or idx_b >= z_cols.size() - 2) else (x_part + 0.07)
			if soffit_x1 > xb_0 + 0.05:
				b.box("cot_trang", Transform3D(Basis(), Vector3((xb_0 + soffit_x1) * 0.5, yf - 0.31, zc)),
					Vector3(soffit_x1 - xb_0, 0.24, 0.30), c_beam_lo, c_beam_hi, true)

	# 3D Globe ceiling lamps ('bantran_bong_den') with surface electrical conduit on all 3 floors (visible even on Floor 1, Góc 16 Action 4!)
	for f in floors:
		var y_soffit := y0 + float(f + 1) * floor_height - 0.19
		var x_lamp := (x_part + x_col_cx) * 0.5
		for bi in n_bays:
			var z_lamp: float = (z_cols[bi] + z_cols[bi + 1]) * 0.5
			_add_corridor_ceiling_lamp(b, x_lamp, y_soffit, z_lamp, bi >= 1 and bi <= n_bays - 2)

	# -------------------------------------------------------------------------
	# 3. EAST OPEN COLONNADE, GATES, GOLDEN BENCHES, INOX RAILINGS & STAIRWELLS
	# -------------------------------------------------------------------------
	var y_awn_bot := y0 + floor_height - 0.57 # 3.28
	var y_awn_std_top := y0 + floor_height + 0.07 # 3.92
	var upper_pil_h := y_top - y_awn_std_top

	for idx in z_cols.size():
		var zc: float = z_cols[idx]
		b.boxp("cot_trang", Vector3(x_col_cx, y0 + total_wall_h * 0.5, zc),
			Vector3(col_size, total_wall_h, col_size), Color(0.88, 0.89, 0.93), c_hi)
		# Subtle column base plinth collar at Floor 1 (Góc 17 Action 1)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.06, zc)),
			Vector3(col_size + 0.024, 0.12, col_size + 0.024), Color(0.82, 0.84, 0.89), c_hi, true)
		if idx >= 2 and idx <= n_bays - 2:
			b.boxp("cot_trang", Vector3(x_part + 0.035, y0 + total_wall_h * 0.5, zc),
				Vector3(0.07, total_wall_h, 0.30), Color(0.89, 0.90, 0.93), c_hi)
		# West upper-floor pilasters in slim 'tuong_kem_sang' with bottom = true (no bright white stubs above seno, Góc 15 Action 5!)
		if upper_pil_h > 0.2:
			b.box("tuong_kem_sang", Transform3D(Basis(), Vector3(x_wall_w - 0.0225, y_awn_std_top + upper_pil_h * 0.5, zc)),
				Vector3(0.045, upper_pil_h, 0.30), Color(0.88, 0.87, 0.85), c_hi, true)

	# Stairwell folding iron gates flush with 0.72m gable pilaster (x_gate = x_part + 0.04 = +2.24) & extending straight to y_f1_beam_bot (3.42)!
	var x_gate := x_gable_pil_e
	var y_f1_beam_bot := y0 + floor_height - 0.43 # 3.42
	var gate_bays := [
		[z_col_n + col_size * 0.5, z_stair_n - col_size * 0.5],
		[z_stair_s + col_size * 0.5, z_col_s - col_size * 0.5],
	]
	for g_pair: Array in gate_bays:
		var g_za: float = g_pair[0]
		var g_zb: float = g_pair[1]
		_add_folding_iron_gate(b, x_gate, y0, y_f1_beam_bot, g_za, g_zb, "sat_xep_dong_nau")

	# Upper transom tie-bars under floor 2 & floor 3 beams
	for f in range(1, floors):
		var yf_ceil := y0 + float(f + 1) * floor_height
		var y_transom := yf_ceil - 0.62
		for bi in n_bays:
			var za: float = z_cols[bi] + col_size * 0.5
			var zb: float = z_cols[bi + 1] - col_size * 0.5
			var span := zb - za
			if span <= 0.2:
				continue
			var zm := (za + zb) * 0.5
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, y_transom, zm)),
				Vector3(0.16, 0.11, span), c_ao_mid, c_hi, true)
			for m_off: float in [-span * 0.18, span * 0.18]:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, (y_transom + (yf_ceil - 0.43)) * 0.5, zm + m_off)),
					Vector3(0.12, (yf_ceil - 0.43) - y_transom, 0.10), c_ao_mid, c_hi, true)

	# Floor-1 corridor benches: deep-AO 5 piers (6 shaded openings) + white lintel + recessed neck + widest 0.40u 'da_mai_vang' top (Góc 16 Action 5!)
	for bi in range(1, n_bays - 1):
		if bi == mid_open_bay:
			continue
		var za: float = z_cols[bi] + col_size * 0.5 + 0.012
		var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.012
		var span := zb - za
		var zm := (za + zb) * 0.5
		b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.04, zm),
			Vector3(0.26, 0.08, span), Color(0.76, 0.79, 0.84), Color(0.95, 0.96, 0.98))
		for z_end: float in [za + 0.05, zb - 0.05]:
			b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.215, z_end),
				Vector3(0.22, 0.27, 0.10), Color(0.68, 0.71, 0.78), Color(0.92, 0.93, 0.97))
		var n_piers := 5
		for pi in n_piers:
			var zp := lerpf(za + 0.56, zb - 0.56, float(pi) / float(n_piers - 1))
			b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.215, zp),
				Vector3(0.22, 0.27, 0.17), Color(0.68, 0.71, 0.78), Color(0.92, 0.93, 0.97))
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.370, zm)),
			Vector3(0.25, 0.040, span), Color(0.74, 0.77, 0.83), Color(0.95, 0.96, 0.98), true)
		b.box("da_mai_xam_kem", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.399, zm)),
			Vector3(0.32, 0.018, span), Color(0.86, 0.85, 0.84), Color.WHITE, true)
		b.box("da_mai_xam_kem", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.437, zm)),
			Vector3(0.40, 0.058, span), Color(0.90, 0.89, 0.88), Color.WHITE, true)

	# Floors 2 & 3 cylindrical 'inox_bong' railings on capped white concrete parapets (Góc 14 & Góc 16 Action 5)
	for f in range(1, floors):
		var yf := y0 + float(f) * floor_height
		for bi in n_bays:
			var za: float = z_cols[bi] + col_size * 0.5 + 0.012
			var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.012
			_add_corridor_railing_z(b, x_col_cx, yf, za, zb)
		for sgn: float in [-1.0, 1.0]:
			var z_rail: float = sgn * z_col_s
			_add_corridor_railing_x(b, z_rail, yf, x_gable_pil_e, x_col_cx - col_size * 0.5 - 0.012)

	# 10-step two-tone terrazzo U-switchback stairwells with sloped skirtings, starting newel posts & twin inox handrails (Góc 17)
	for sgn: float in [-1.0, 1.0]:
		var z_inner: float = sgn * (z_stair_s + col_size * 0.5)
		var z_outer: float = sgn * (z_wall_s - gable_wall_t)
		var z_lo := minf(z_inner, z_outer) + 0.02
		var z_hi := maxf(z_inner, z_outer) - 0.02
		_build_stairwell(b, x_part - stair_well_depth + 0.05, x_part - 0.02, z_lo, z_hi, y0, floors, floor_height)

	# -------------------------------------------------------------------------
	# 4. EAST CLASSROOM DOORS ('PHÒNG 101..305' 3D SIGNS), TWIN BARRED WINDOWS & SKIRTING
	# -------------------------------------------------------------------------
	for f in floors:
		var yf := y0 + float(f) * floor_height
		for bi in range(1, n_bays - 1):
			var z_pil_a: float = z_cols[bi] + col_size * 0.5
			var z_pil_b: float = z_cols[bi + 1] - col_size * 0.5
			var za := z_pil_a + 0.14
			var zb := z_pil_b - 0.14
			var span := zb - za
			if span < 1.8:
				continue
			var door_w := 1.16
			var ft_d := 0.075
			var z_door := za + door_w * 0.5 + 0.08
			_add_east_door(b, x_part, yf, z_door, door_w, 1.96, f + 1, bi)

			var win_zone_a := z_door + door_w * 0.5 + 0.22
			var win_zone_b := zb - 0.04
			var win_gap := 0.20
			var w_each := clampf((win_zone_b - win_zone_a - win_gap) * 0.5, 0.72, 1.02)
			_add_wall_window_z(b, x_part, +1.0, yf + 0.88, win_zone_a + w_each * 0.5, w_each, 1.40, 2, true)
			_add_wall_window_z(b, x_part, +1.0, yf + 0.88, win_zone_a + w_each * 1.5 + win_gap, w_each, 1.40, 2, true)

			var sk_a0 := z_pil_a + 0.01
			var sk_a1 := z_door - door_w * 0.5 - ft_d - 0.005
			if sk_a1 > sk_a0 + 0.03:
				b.boxp("gach_len_tuong", Vector3(x_part + 0.013, yf + 0.07, (sk_a0 + sk_a1) * 0.5),
					Vector3(0.026, 0.14, sk_a1 - sk_a0), Color(0.90, 0.88, 0.86), Color.WHITE)
			var sk_b0 := z_door + door_w * 0.5 + ft_d + 0.005
			var sk_b1 := z_pil_b - 0.01
			if sk_b1 > sk_b0 + 0.03:
				b.boxp("gach_len_tuong", Vector3(x_part + 0.013, yf + 0.07, (sk_b0 + sk_b1) * 0.5),
					Vector3(0.026, 0.14, sk_b1 - sk_b0), Color(0.90, 0.88, 0.86), Color.WHITE)

	# -------------------------------------------------------------------------
	# 5. WEST CLASSROOM FACADE 3D-MOLDED WINDOWS (x = x_wall_w = -4.60, Góc 15)
	# -------------------------------------------------------------------------
	for f in floors:
		var yf := y0 + float(f) * floor_height
		for bi in n_bays:
			if f == 0 and bi == mid_open_bay:
				continue
			var za: float = z_cols[bi] + col_size * 0.5 + 0.22
			var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.22
			var span := zb - za
			if span < 1.4:
				continue
			if bi == 0 or bi == n_bays - 1:
				var w1 := clampf(span * 0.56, 1.12, 1.68)
				_add_west_window_z(b, x_wall_w, yf + 0.88, (za + zb) * 0.5, w1, 1.48, 2)
			else:
				var gap := 0.40
				var w_each := (span - gap) * 0.5
				var z1 := za + w_each * 0.5
				var z2 := zb - w_each * 0.5
				_add_west_window_z(b, x_wall_w, yf + 0.88, z1, w_each, 1.48, 2)
				_add_west_window_z(b, x_wall_w, yf + 0.88, z2, w_each, 1.48, 2)

	# -------------------------------------------------------------------------
	# 6. NORTH (-Z) & SOUTH (+Z) GABLE PILASTERS (0.72M), SPLIT-STONE BAND, BRICK & SIGN
	# -------------------------------------------------------------------------
	var brick_x0 := x_wall_w + 0.76 # -3.84
	var brick_w := brick_x1 - brick_x0
	var brick_cx := (brick_x0 + brick_x1) * 0.5
	var y_brick_bot := y0 + 0.17 # 0.62m

	for sgn: float in [-1.0, 1.0]:
		var z_face: float = sgn * (z_wall_s + 0.03)
		var w_pil_x0 := x_wall_w - 0.03
		b.boxp("tuong_kem_sang", Vector3((w_pil_x0 + brick_x0) * 0.5, y0 + total_wall_h * 0.5, sgn * (z_wall_s + 0.028)),
			Vector3(brick_x0 - w_pil_x0, total_wall_h, 0.056), Color(0.90, 0.89, 0.88), c_hi)
		var e_pil_z0 := sgn * (z_col_s - col_size * 0.5)
		var e_pil_z1 := sgn * (z_wall_s + 0.035)
		b.boxp("tuong_kem_sang", Vector3((brick_x1 + x_gable_pil_e) * 0.5, y0 + total_wall_h * 0.5, (e_pil_z0 + e_pil_z1) * 0.5),
			Vector3(x_gable_pil_e - brick_x1, total_wall_h, absf(e_pil_z1 - e_pil_z0)), Color(0.90, 0.89, 0.88), c_hi)

		# Balanced neutral split-stone foundation band y = 0.45 .. 0.62 + mortar ledge (Góc 14 Action 1!)
		b.boxp("da_che_chan_tuong", Vector3(brick_cx, (y0 + y_brick_bot) * 0.5, sgn * (z_wall_s + 0.028)),
			Vector3(brick_w, y_brick_bot - y0, 0.056), Color(0.90, 0.90, 0.92), Color.WHITE)
		b.box("xi_mang_xam", Transform3D(Basis(), Vector3(brick_cx, y_brick_bot + 0.012, sgn * (z_wall_s + 0.033))),
			Vector3(brick_w, 0.024, 0.066), c_ao_mid, c_hi, true)

		# Floor 1 pattern-22 running-bond terracotta brick panel (y = 0.644 .. 3.28)
		var y_b1_lo := y_brick_bot + 0.024
		b.boxp("gach_op_cam", Vector3(brick_cx, (y_b1_lo + y_awn_bot) * 0.5, z_face),
			Vector3(brick_w, y_awn_bot - y_b1_lo, 0.06), Color(0.92, 0.90, 0.90), Color.WHITE)

		# Floors 2 & 3 continuous running-bond terracotta brick panel
		var y_b2_hi := y_top - 0.26
		b.boxp("gach_op_cam", Vector3(brick_cx, (y_awn_std_top + y_b2_hi) * 0.5, z_face),
			Vector3(brick_w, y_b2_hi - y_awn_std_top, 0.06), Color(0.94, 0.92, 0.92), Color.WHITE)

		# Top white gable cornice band
		b.box("cot_trang", Transform3D(Basis(), Vector3((w_pil_x0 + x_gable_pil_e) * 0.5, y_top - 0.13, sgn * (z_wall_s + 0.038))),
			Vector3(x_gable_pil_e - w_pil_x0 + 0.02, 0.26, 0.075), c_ao_mid, c_hi, true)

	# 3D Signage "TRUNG TÂM / KỸ NĂNG SƯ PHẠM / CENTER FOR TEACHING EXCELLENCE" on South Gable (Góc 14 Action 4!)
	_add_pedagogy_center_sign(b, brick_x1, z_wall_s + 0.06, y_awn_bot)

	# -------------------------------------------------------------------------
	# 7. FIRST-FLOOR SENO AWNING, DRIP SKIRT & EXTERIOR-ONLY CONSOLE BEAMS
	# -------------------------------------------------------------------------
	var std_ext := 0.80
	var y_porch_top := y_awn_std_top + 0.06 # 3.98m (ties flush into Floor-2 slab without hiding Floor-2 parapet, Góc 14 Action 5!)

	_build_first_floor_awning(
		b,
		x_wall_w,
		x_part,
		x_gable_pil_e,
		x_col_cx,
		x_col_e,
		z_wall_n,
		z_wall_s,
		z_col_s,
		z_stair_n,
		z_stair_s,
		z_cols,
		mid_open_bay,
		col_size,
		y_awn_bot,
		y_awn_std_top,
		y_porch_top,
		std_ext,
		porch_awning_ext
	)

	# -------------------------------------------------------------------------
	# 8. MAIN RED-TILE GABLE ROOF, STEPPED RIDGE, RIBBED VERGE CAPS & LOUVERS
	# -------------------------------------------------------------------------
	_build_main_gable_roof(
		b,
		x_wall_w,
		x_col_e,
		z_wall_n,
		z_wall_s,
		y_top,
		roof_peak_height,
		roof_overhang,
		c_roof_lo,
		c_roof_hi
	)

	# -------------------------------------------------------------------------
	# 9. CYLINDRICAL PVC RAINWATER DOWNSPOUT SYSTEM WITH COUPLINGS & RING CLAMPS
	# -------------------------------------------------------------------------
	_build_rainwater_downspouts(
		b,
		x_wall_w,
		x_col_e,
		z_wall_s,
		z_col_s,
		z_stair_s,
		z_cols,
		y_top,
		roof_overhang,
		y_awn_bot,
		y_awn_std_top,
		y_porch_top
	)

	root.add_child(b.commit("KhungToaThangTraiMesh"))


func _compute_column_z(z_n: float, z_s: float, n_bays: int) -> Array[float]:
	var out: Array[float] = []
	if n_bays <= 2:
		for i in range(n_bays + 1):
			out.append(lerpf(z_n, z_s, float(i) / float(n_bays)))
		return out
	var span := z_s - z_n
	var end_bay := clampf(span / float(n_bays) * 0.91, 3.2, 4.2)
	var mid_span := span - 2.0 * end_bay
	var mid_count := n_bays - 2
	out.append(z_n)
	out.append(z_n + end_bay)
	for i in range(1, mid_count):
		out.append(z_n + end_bay + mid_span * (float(i) / float(mid_count)))
	out.append(z_s - end_bay)
	out.append(z_s)
	return out


func _add_two_tone_lobby_mat(
	b: RefCounted,
	x_a: float,
	x_b: float,
	z_a: float,
	z_b: float,
	y_lo: float,
	y_hi: float,
	bw: float
) -> void:
	if x_b <= x_a + bw * 2.1 or z_b <= z_a + bw * 2.1 or y_hi <= y_lo:
		return
	var yc := (y_lo + y_hi) * 0.5
	var th := y_hi - y_lo
	var c_ylo := Color(0.88, 0.86, 0.82)
	var c_rlo := Color(0.88, 0.85, 0.84)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_a + bw * 0.5, yc, (z_a + z_b) * 0.5)),
		Vector3(bw, th, z_b - z_a), c_ylo, Color.WHITE, true)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_b - bw * 0.5, yc, (z_a + z_b) * 0.5)),
		Vector3(bw, th, z_b - z_a), c_ylo, Color.WHITE, true)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3((x_a + bw + x_b - bw) * 0.5, yc, z_a + bw * 0.5)),
		Vector3((x_b - x_a) - bw * 2.0, th, bw), c_ylo, Color.WHITE, true)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3((x_a + bw + x_b - bw) * 0.5, yc, z_b - bw * 0.5)),
		Vector3((x_b - x_a) - bw * 2.0, th, bw), c_ylo, Color.WHITE, true)
	b.boxp("da_mai_do", Vector3((x_a + bw + x_b - bw) * 0.5, yc, (z_a + bw + z_b - bw) * 0.5),
		Vector3((x_b - x_a) - bw * 2.0, th, (z_b - z_a) - bw * 2.0), c_rlo, Color.WHITE)


func _add_two_tone_step_run_x(
	b: RefCounted,
	x_base: float,
	total_run: float,
	z_a: float,
	z_b: float,
	y_ground: float,
	y_top_fl: float,
	center_mat: String = "da_mai_do",
	wing_mat: String = "da_mai_vang",
	bw_override: float = -1.0,
	y_step1: float = 0.160,
	y_step2: float = 0.305
) -> void:
	var span_z := z_b - z_a
	if span_z <= 0.32 or total_run <= 0.15:
		return
	var bw := bw_override if bw_override > 0.0 else minf(0.14, span_z * 0.22)
	bw = minf(bw, span_z * 0.32)
	var z_mid := (z_a + z_b) * 0.5
	var c_w := span_z - bw * 2.0
	var step_runs := [
		[y_ground, y_step1, x_base, x_base + total_run],
		[y_step1, y_step2, x_base, x_base + total_run * 0.50],
	]
	for st: Array in step_runs:
		var y_a: float = st[0]
		var y_b: float = st[1]
		var xa: float = st[2]
		var xb: float = st[3]
		var yc := (y_a + y_b) * 0.5
		var hs := y_b - y_a
		var xc := (xa + xb) * 0.5
		var dx := xb - xa
		b.boxp(center_mat, Vector3(xc, yc, z_mid), Vector3(dx, hs, c_w), Color(0.84, 0.80, 0.80), Color.WHITE)
		b.boxp(wing_mat, Vector3(xc, yc, z_a + bw * 0.5), Vector3(dx, hs, bw), Color(0.86, 0.83, 0.78), Color.WHITE)
		b.boxp(wing_mat, Vector3(xc, yc, z_b - bw * 0.5), Vector3(dx, hs, bw), Color(0.86, 0.83, 0.78), Color.WHITE)
		b.box(center_mat, Transform3D(Basis(), Vector3(xb + 0.011, y_b - 0.014, z_mid)),
			Vector3(0.022, 0.028, c_w), Color(0.88, 0.84, 0.84), Color.WHITE, true)
		b.box(wing_mat, Transform3D(Basis(), Vector3(xb + 0.011, y_b - 0.014, z_a + bw * 0.5)),
			Vector3(0.022, 0.028, bw), Color(0.90, 0.88, 0.84), Color.WHITE, true)
		b.box(wing_mat, Transform3D(Basis(), Vector3(xb + 0.011, y_b - 0.014, z_b - bw * 0.5)),
			Vector3(0.022, 0.028, bw), Color(0.90, 0.88, 0.84), Color.WHITE, true)
	# Step 3 upper threshold riser positioned at x_base + 0.005 so East face supports nosing cleanly (0 gap, Góc 16 Action 3!)
	var y_r3_lo := y_step2
	var y_r3_hi := y_top_fl - 0.04
	if y_r3_hi > y_r3_lo + 0.01:
		var yc3 := (y_r3_lo + y_r3_hi) * 0.5
		var hs3 := y_r3_hi - y_r3_lo
		b.boxp(center_mat, Vector3(x_base + 0.005, yc3, z_mid), Vector3(0.04, hs3, c_w), Color(0.84, 0.80, 0.80), Color.WHITE)
		b.boxp(wing_mat, Vector3(x_base + 0.005, yc3, z_a + bw * 0.5), Vector3(0.04, hs3, bw), Color(0.86, 0.83, 0.78), Color.WHITE)
		b.boxp(wing_mat, Vector3(x_base + 0.005, yc3, z_b - bw * 0.5), Vector3(0.04, hs3, bw), Color(0.86, 0.83, 0.78), Color.WHITE)
	b.box(center_mat, Transform3D(Basis(), Vector3(x_base + 0.031, y_top_fl - 0.014, z_mid)),
		Vector3(0.022, 0.028, c_w), Color(0.90, 0.86, 0.86), Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(x_base + 0.031, y_top_fl - 0.014, z_a + bw * 0.5)),
		Vector3(0.022, 0.028, bw), Color(0.92, 0.90, 0.86), Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(x_base + 0.031, y_top_fl - 0.014, z_b - bw * 0.5)),
		Vector3(0.022, 0.028, bw), Color(0.92, 0.90, 0.86), Color.WHITE, true)


func _add_two_tone_step_run_z(
	b: RefCounted,
	z_base: float,
	sgn_z: float,
	total_run: float,
	x_a: float,
	x_b: float,
	y_ground: float,
	y_top_fl: float,
	center_mat: String = "bac_granito_do"
) -> void:
	var span_x := x_b - x_a
	if span_x <= 0.32 or total_run <= 0.15:
		return
	var bw := minf(0.14, span_x * 0.20)
	var x_mid := (x_a + x_b) * 0.5
	var c_w := span_x - bw * 2.0
	var step_runs := [
		[y_ground, 0.155, 0.0, total_run],
		[0.155, 0.305, 0.0, total_run * 0.50],
	]
	for st: Array in step_runs:
		var y_a: float = st[0]
		var y_b: float = st[1]
		var d0: float = st[2]
		var d1: float = st[3]
		var za := z_base + sgn_z * d0
		var zb := z_base + sgn_z * d1
		var zc := (za + zb) * 0.5
		var dz := absf(zb - za)
		var yc := (y_a + y_b) * 0.5
		var hs := y_b - y_a
		b.boxp(center_mat, Vector3(x_mid, yc, zc), Vector3(c_w, hs, dz), Color(0.84, 0.80, 0.80), Color.WHITE)
		b.boxp("da_mai_vang", Vector3(x_a + bw * 0.5, yc, zc), Vector3(bw, hs, dz), Color(0.86, 0.83, 0.78), Color.WHITE)
		b.boxp("da_mai_vang", Vector3(x_b - bw * 0.5, yc, zc), Vector3(bw, hs, dz), Color(0.86, 0.83, 0.78), Color.WHITE)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_mid, y_b - 0.013, zb + sgn_z * 0.011)),
			Vector3(span_x, 0.026, 0.022), Color(0.90, 0.88, 0.84), Color.WHITE, true)
	var yc3 := (0.305 + y_top_fl) * 0.5
	var hs3 := y_top_fl - 0.305
	var z_th := z_base - sgn_z * 0.015
	b.boxp(center_mat, Vector3(x_mid, yc3, z_th), Vector3(c_w, hs3, 0.06), Color(0.86, 0.82, 0.82), Color.WHITE)
	b.boxp("da_mai_vang", Vector3(x_a + bw * 0.5, yc3, z_th), Vector3(bw, hs3, 0.06), Color(0.88, 0.85, 0.80), Color.WHITE)
	b.boxp("da_mai_vang", Vector3(x_b - bw * 0.5, yc3, z_th), Vector3(bw, hs3, 0.06), Color(0.88, 0.85, 0.80), Color.WHITE)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_mid, y_top_fl - 0.013, z_base + sgn_z * 0.018)),
		Vector3(span_x, 0.026, 0.024), Color(0.92, 0.90, 0.86), Color.WHITE, true)


func _build_east_drain_strip(b: RefCounted, x_in: float, z_a: float, z_b: float) -> void:
	var w_x := 0.26
	var x_c := x_in + w_x * 0.5
	var total_z := z_b - z_a
	if total_z <= 1.0:
		return
	b.boxp("hoc_toi_sanh", Vector3(x_c, 0.008, (z_a + z_b) * 0.5),
		Vector3(w_x, 0.016, total_z - 0.04), Color(0.75, 0.75, 0.78), Color.WHITE)
	for z_ec: float in [z_a + 0.01, z_b - 0.01]:
		b.boxp("bo_via_da", Vector3(x_c, 0.013, z_ec),
			Vector3(w_x, 0.026, 0.02), Color(0.74, 0.72, 0.70), Color(0.92, 0.90, 0.88))
	var n_slabs := maxi(8, int(round(total_z / 0.62)))
	var step_z := total_z / float(n_slabs)
	for si in n_slabs:
		var zc := z_a + (float(si) + 0.5) * step_z
		b.boxp("tam_dan_muong", Vector3(x_c, 0.021, zc),
			Vector3(w_x - 0.01, 0.010, step_z - 0.016), Color(0.78, 0.74, 0.69), Color(0.96, 0.92, 0.87))
		for dx: float in [-0.055, 0.055]:
			for dz: float in [-0.14, 0.14]:
				var xh := x_c + dx
				var zh := zc + dz
				b.quad("hoc_toi_sanh",
					Vector3(xh - 0.012, 0.0268, zh - 0.018),
					Vector3(xh - 0.012, 0.0268, zh + 0.018),
					Vector3(xh + 0.012, 0.0268, zh + 0.018),
					Vector3(xh + 0.012, 0.0268, zh - 0.018),
					Vector3.UP, Color.WHITE, Color.WHITE)


func _build_gable_planters_and_porch_steps(
	b: RefCounted,
	x_wall_w: float,
	x_gable_pil_e: float,
	x_col_cx: float,
	x_col_e: float,
	col_size: float,
	z_wall_s: float,
	z_col_s: float,
	z_stair_s: float,
	y0: float
) -> void:
	# Strictly bounded inside abs(z) <= z_wall_s + 0.55 (15.03m) so South open lawn stays 100% untouched!
	var c_br_lo := Color(0.58, 0.52, 0.48)
	var c_cap_lo := Color(0.88, 0.85, 0.80)
	var c_pl_lo := Color(0.74, 0.76, 0.80)

	for sgn: float in [-1.0, 1.0]:
		# 1. Warm red-dust concrete foot apron & outer 'tam_dan_muong' drain slabs within abs(z) <= z_wall_s + 0.55 (Góc 14 Action 2!)
		var ap_x0 := x_wall_w - 0.04
		var ap_x1 := x_col_e + 0.50
		var ap_z_in := sgn * z_wall_s
		var ap_z_out := sgn * (z_wall_s + 0.44)
		b.boxp("xi_mang_xam", Vector3((ap_x0 + ap_x1) * 0.5, 0.014, (ap_z_in + ap_z_out) * 0.5),
			Vector3(ap_x1 - ap_x0, 0.028, 0.44), Color(0.80, 0.72, 0.64), Color(0.96, 0.88, 0.80))

		var dr_z_c := sgn * (z_wall_s + 0.495) # abs(z) in [14.92 .. 15.03] <= 15.03!
		var dr_span_x := ap_x1 - ap_x0
		b.boxp("hoc_toi_sanh", Vector3((ap_x0 + ap_x1) * 0.5, 0.009, dr_z_c),
			Vector3(dr_span_x - 0.06, 0.018, 0.105), Color(0.75, 0.75, 0.78), Color.WHITE)
		for x_ec: float in [ap_x0 + 0.015, ap_x1 - 0.015]:
			b.boxp("bo_via_da", Vector3(x_ec, 0.016, dr_z_c),
				Vector3(0.03, 0.032, 0.11), Color(0.78, 0.72, 0.66), Color(0.94, 0.88, 0.82))
		var n_dr := maxi(8, int(round(dr_span_x / 0.56)))
		var dr_step := dr_span_x / float(n_dr)
		for di in n_dr:
			var dxc := ap_x0 + (float(di) + 0.5) * dr_step
			b.boxp("tam_dan_muong", Vector3(dxc, 0.024, dr_z_c),
				Vector3(dr_step - 0.016, 0.016, 0.11), Color(0.78, 0.73, 0.67), Color(0.96, 0.91, 0.84))

		# 2. Long Gable-Foot Hollow Planter (x in [-4.60 .. +2.24], slimmed curb flush inside step line)
		var px0 := x_wall_w # -4.60
		var px1 := x_gable_pil_e # +2.24
		var y_b0 := 0.028
		var y_b1 := 0.380
		var y_c1 := 0.425
		var bh := y_b1 - y_b0
		var byc := (y_b0 + y_b1) * 0.5
		var cyc := (y_b1 + y_c1) * 0.5
		var ch := y_c1 - y_b1

		var z_fw_c := sgn * (z_wall_s + 0.370) # abs in [14.795 .. 14.905], coping <= 14.92
		b.boxp("gach_xay_bon_cam", Vector3((px0 + px1) * 0.5, byc, z_fw_c),
			Vector3(px1 - px0, bh, 0.11), c_br_lo, Color.WHITE)
		var z_ew_c := sgn * (z_wall_s + 0.160)
		b.boxp("gach_xay_bon_cam", Vector3(px0 + 0.06, byc, z_ew_c),
			Vector3(0.12, bh, 0.32), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(px1 - 0.13, byc, z_ew_c),
			Vector3(0.26, bh, 0.32), c_br_lo, Color.WHITE)

		# Deepened inner cement plaster walls (y = 0.19 .. 0.380) + recessed green soil/grass bed at y = 0.19
		var in_px_c := ((px0 + 0.12) + (px1 - 0.26)) * 0.5
		var in_px_l := (px1 - 0.26) - (px0 + 0.12)
		b.boxp("xi_mang_xam", Vector3(in_px_c, (0.19 + y_b1) * 0.5, sgn * (z_wall_s + 0.305)),
			Vector3(in_px_l, y_b1 - 0.19, 0.02), c_pl_lo, Color.WHITE)
		b.boxp("xi_mang_xam", Vector3(in_px_c, (0.19 + y_b1) * 0.5, sgn * (z_wall_s + 0.01)),
			Vector3(in_px_l, y_b1 - 0.19, 0.02), c_pl_lo, Color.WHITE)
		b.boxp("xi_mang_xam", Vector3(px0 + 0.13, (0.19 + y_b1) * 0.5, z_ew_c),
			Vector3(0.02, y_b1 - 0.19, 0.28), c_pl_lo, Color.WHITE)
		b.boxp("xi_mang_xam", Vector3(px1 - 0.27, (0.19 + y_b1) * 0.5, z_ew_c),
			Vector3(0.02, y_b1 - 0.19, 0.28), c_pl_lo, Color.WHITE)
		b.boxp("co_bon_cay", Vector3(in_px_c, 0.11, z_ew_c),
			Vector3(in_px_l - 0.02, 0.16, 0.28), Color(0.68, 0.76, 0.66), Color(0.92, 0.96, 0.90))

		# Granito golden terrazzo coping ('da_mai_vang', bottom = true, max abs(z) = 14.92 <= 14.94 step edge)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(((px0 - 0.02) + px1) * 0.5, cyc, sgn * (z_wall_s + 0.370))),
			Vector3(px1 - (px0 - 0.02), ch, 0.14), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(((px0 + 0.14) + (px1 - 0.28)) * 0.5, cyc, sgn * (z_wall_s + 0.045))),
			Vector3((px1 - 0.28) - (px0 + 0.14), ch, 0.09), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(px0 + 0.06, cyc, sgn * (z_wall_s + 0.195))),
			Vector3(0.16, ch, 0.21), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(px1 - 0.14, cyc, sgn * (z_wall_s + 0.195))),
			Vector3(0.28, ch, 0.21), c_cap_lo, Color.WHITE, true)

		# 3. Hollow Square Corner Planter pulled back flush with corner column faces (no protrusion into N/S/E stair openings)
		var cx0 := x_col_cx - col_size * 0.5 # +4.16
		var cx1 := x_col_e + 0.44 # +4.96
		var cz_in_abs := z_col_s - col_size * 0.5 + 0.02 # 14.14 (coping at 14.12 flush with column inner face!)
		var cz_out_abs := z_wall_s + 0.44 # 14.92
		var cz_mid := sgn * ((cz_in_abs + cz_out_abs) * 0.5)
		var cz_len := cz_out_abs - cz_in_abs # 0.78
		var cx_mid := (cx0 + cx1) * 0.5
		var cx_len := cx1 - cx0 # 0.80
		var wt := 0.10

		b.boxp("gach_xay_bon_cam", Vector3(cx_mid, byc, sgn * (cz_out_abs - wt * 0.5)),
			Vector3(cx_len, bh, wt), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(cx_mid, byc, sgn * (cz_in_abs + wt * 0.5)),
			Vector3(cx_len, bh, wt), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(cx0 + wt * 0.5, byc, cz_mid),
			Vector3(wt, bh, cz_len - wt * 2.0), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(cx1 - wt * 0.5, byc, cz_mid),
			Vector3(wt, bh, cz_len - wt * 2.0), c_br_lo, Color.WHITE)

		# Tall exposed white inner plaster basin walls (y = 0.19 .. 0.380) + deep soil at y = 0.19
		var in_cx_len := cx_len - wt * 2.0
		var in_cz_len := cz_len - wt * 2.0
		var in_pl_yc := (0.19 + y_b1) * 0.5
		var in_pl_h := y_b1 - 0.19
		b.boxp("cot_trang", Vector3(cx_mid, in_pl_yc, sgn * (cz_out_abs - wt - 0.01)),
			Vector3(in_cx_len, in_pl_h, 0.02), c_pl_lo, Color.WHITE)
		b.boxp("cot_trang", Vector3(cx_mid, in_pl_yc, sgn * (cz_in_abs + wt + 0.01)),
			Vector3(in_cx_len, in_pl_h, 0.02), c_pl_lo, Color.WHITE)
		b.boxp("cot_trang", Vector3(cx0 + wt + 0.01, in_pl_yc, cz_mid),
			Vector3(0.02, in_pl_h, in_cz_len - 0.04), c_pl_lo, Color.WHITE)
		b.boxp("cot_trang", Vector3(cx1 - wt - 0.01, in_pl_yc, cz_mid),
			Vector3(0.02, in_pl_h, in_cz_len - 0.04), c_pl_lo, Color.WHITE)
		b.boxp("co_bon_cay", Vector3(cx_mid, 0.11, cz_mid),
			Vector3(in_cx_len - 0.02, 0.16, in_cz_len - 0.02), Color(0.68, 0.76, 0.66), Color(0.92, 0.96, 0.90))

		var cr_w := 0.125
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(cx_mid, cyc, sgn * (cz_out_abs + 0.02 - cr_w * 0.5))),
			Vector3(cx_len + 0.04, ch, cr_w), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(cx_mid, cyc, sgn * (cz_in_abs - 0.02 + cr_w * 0.5))),
			Vector3(cx_len + 0.04, ch, cr_w), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(cx0 - 0.02 + cr_w * 0.5, cyc, cz_mid)),
			Vector3(cr_w, ch, cz_len + 0.04 - cr_w * 2.0), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(cx1 + 0.02 - cr_w * 0.5, cyc, cz_mid)),
			Vector3(cr_w, ch, cz_len + 0.04 - cr_w * 2.0), c_cap_lo, Color.WHITE, true)

		# 4. Slimmed Hollow Orange-Brick Rainwater Catch Box at +-z_stair_s (flush with stairwell column!)
		var z_ped := sgn * z_stair_s
		var bx0 := x_col_e - 0.02
		var bx1 := x_col_e + 0.44
		var bz_hw := 0.175
		var b_wt := 0.075
		var bx_mid := (bx0 + bx1) * 0.5
		var bx_len := bx1 - bx0
		b.boxp("gach_xay_bon_cam", Vector3(bx1 - b_wt * 0.5, byc, z_ped),
			Vector3(b_wt, bh, bz_hw * 2.0), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(bx0 + b_wt * 0.5, byc, z_ped),
			Vector3(b_wt, bh, bz_hw * 2.0), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(bx_mid, byc, z_ped - bz_hw + b_wt * 0.5),
			Vector3(bx_len - b_wt * 2.0, bh, b_wt), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(bx_mid, byc, z_ped + bz_hw - b_wt * 0.5),
			Vector3(bx_len - b_wt * 2.0, bh, b_wt), c_br_lo, Color.WHITE)
		b.boxp("cot_trang", Vector3(bx_mid, 0.11, z_ped),
			Vector3(bx_len - b_wt * 2.0, 0.17, bz_hw * 2.0 - b_wt * 2.0), c_pl_lo, Color.WHITE)
		b.boxp("cot_trang", Vector3(bx1 - b_wt - 0.01, (0.19 + y_b1) * 0.5, z_ped),
			Vector3(0.02, y_b1 - 0.19, bz_hw * 2.0 - b_wt * 2.0), c_pl_lo, Color.WHITE)
		var br_w := 0.095
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(bx1 + 0.02 - br_w * 0.5, cyc, z_ped)),
			Vector3(br_w, ch, bz_hw * 2.0 + 0.04), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(bx0 - 0.01 + br_w * 0.5, cyc, z_ped)),
			Vector3(br_w, ch, bz_hw * 2.0 + 0.04), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(bx_mid, cyc, z_ped - bz_hw - 0.02 + br_w * 0.5)),
			Vector3(bx_len + 0.03 - br_w * 2.0, ch, br_w), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(bx_mid, cyc, z_ped + bz_hw + 0.02 - br_w * 0.5)),
			Vector3(bx_len + 0.03 - br_w * 2.0, ch, br_w), c_cap_lo, Color.WHITE, true)

		# 5. Full-width South (+Z) / North (-Z) Porch 3-Step Run between px1 (+2.24) and cx0 (+4.16)
		_add_two_tone_step_run_z(b, sgn * z_wall_s, sgn, 0.46, px1 + 0.005, cx0 - 0.025, 0.028, y0, "bac_granito_do")

		# 6. East (+X) Stairwell Porch: full-width 3-step 2-tone terrazzo entrance between columns (#07, #08)
		var e_bay_lo := z_stair_s + bz_hw + 0.025
		var e_bay_hi := cz_in_abs - 0.025
		var e_step_lo := e_bay_lo + 0.03
		var e_step_hi := e_bay_hi - 0.03
		if e_step_hi > e_step_lo + 0.8:
			var ez_0 := minf(sgn * e_step_lo, sgn * e_step_hi)
			var ez_1 := maxf(sgn * e_step_lo, sgn * e_step_hi)
			_add_two_tone_step_run_x(b, x_col_e, 0.48, ez_0, ez_1, 0.028, y0, "bac_granito_do", "da_mai_xam_kem", 0.22, 0.170, 0.310)
			for z_chk_abs: float in [e_bay_lo + 0.015, e_bay_hi - 0.015]:
				b.box("da_mai_xam_kem", Transform3D(Basis(), Vector3(x_col_e + 0.245, 0.188, sgn * z_chk_abs)),
					Vector3(0.49, 0.32, 0.03), Color(0.86, 0.84, 0.80), Color.WHITE, true)
		else:
			var ez_0 := minf(sgn * (z_stair_s + bz_hw + 0.005), sgn * (cz_in_abs - 0.005))
			var ez_1 := maxf(sgn * (z_stair_s + bz_hw + 0.005), sgn * (cz_in_abs - 0.005))
			_add_two_tone_step_run_x(b, x_col_e, 0.48, ez_0, ez_1, 0.028, y0, "bac_granito_do", "da_mai_xam_kem", 0.22, 0.170, 0.310)


func _build_west_rear_apron_and_drain(
	b: RefCounted,
	x_wall_w: float,
	z_lo: float,
	z_hi: float,
	z_wall_s: float
) -> void:
	# 1. Clean 0.65m concrete apron stained with warm red-brown highland dust (0 raised joint bars, Góc 15 Action 3!)
	var x_apron_in := x_wall_w # -4.60
	var x_apron_out := x_wall_w - 0.65 # -5.25
	var y_apron := 0.118
	var z_len := z_hi - z_lo
	var z_mid := (z_lo + z_hi) * 0.5
	b.boxp("xi_mang_xam", Vector3((x_apron_in + x_apron_out) * 0.5, y_apron * 0.5, z_mid),
		Vector3(x_apron_in - x_apron_out, y_apron, z_len), Color(0.82, 0.73, 0.63), Color(1.0, 0.91, 0.80))

	# 2. Perforated precast concrete drainage trench ('tam_dan_muong') with sealed North/South end curbs (0 black hole in Góc 14!)
	var x_tr_in := x_apron_out # -5.25
	var x_tr_out := x_apron_out - 0.42 # -5.67
	b.boxp("hoc_toi_sanh", Vector3((x_tr_in + x_tr_out) * 0.5, 0.038, z_mid),
		Vector3(0.42, 0.076, z_len - 0.08), Color(0.70, 0.70, 0.75), Color.WHITE)
	b.boxp("bo_via_da", Vector3(x_tr_out - 0.03, 0.113 * 0.5, z_mid),
		Vector3(0.06, 0.113, z_len), Color(0.72, 0.67, 0.62), Color(0.92, 0.87, 0.80))

	# End-cap curbs sealing North/South trench ends + NW/SW corner apron connector pads (Góc 14 Action 2!)
	for z_cap: float in [z_lo + 0.02, z_hi - 0.02]:
		b.boxp("bo_via_da", Vector3(((x_tr_out - 0.06) + x_apron_in) * 0.5, 0.115 * 0.5, z_cap),
			Vector3(x_apron_in - (x_tr_out - 0.06), 0.115, 0.04), Color(0.74, 0.68, 0.62), Color(0.93, 0.87, 0.80))
	for sgn_c: float in [-1.0, 1.0]:
		var z_cn0 := sgn_c * (z_wall_s + 0.12)
		var z_cn1 := sgn_c * (z_wall_s + 0.55)
		b.boxp("xi_mang_xam", Vector3(((x_tr_out - 0.06) + (x_wall_w - 0.04)) * 0.5, 0.016, (z_cn0 + z_cn1) * 0.5),
			Vector3((x_wall_w - 0.04) - (x_tr_out - 0.06), 0.032, absf(z_cn1 - z_cn0)), Color(0.80, 0.72, 0.64), Color(0.96, 0.88, 0.80))

	# 32 discrete 'tam_dan_muong' precast concrete slabs with crisp 0.014m joints & 2 slim drainage slots per slab (0 domino dots, Góc 15!)
	var z_s0 := z_lo + 0.04
	var z_s1 := z_hi - 0.04
	var n_slabs := 32
	var slab_len := (z_s1 - z_s0) / float(n_slabs)
	var x_slab_c := (x_tr_in + x_tr_out) * 0.5 # -5.46
	for si in n_slabs:
		var z_slab_c := z_s0 + (float(si) + 0.5) * slab_len
		b.boxp("tam_dan_muong", Vector3(x_slab_c, (0.076 + 0.115) * 0.5, z_slab_c),
			Vector3(0.415, 0.039, slab_len - 0.014), Color(0.84, 0.82, 0.79), Color(0.98, 0.96, 0.93))
		for z_off: float in [-0.18, 0.18]:
			var z_slot := z_slab_c + z_off
			b.quad("khe_dan_muong",
				Vector3(x_slab_c - 0.008, 0.1156, z_slot - 0.085),
				Vector3(x_slab_c - 0.008, 0.1156, z_slot + 0.085),
				Vector3(x_slab_c + 0.008, 0.1156, z_slot + 0.085),
				Vector3(x_slab_c + 0.008, 0.1156, z_slot - 0.085),
				Vector3.UP, Color.WHITE, Color.WHITE)


func _build_west_brick_planters(b: RefCounted, x_wall_w: float) -> void:
	# 2 U-shaped hollow 7-course dark-mortar brick planters ('gach_xay_bon_cam') at +-2.02..3.86m (0 plants, Góc 15 Action 4!)
	var x_p_out := x_wall_w - 0.54 # -5.14 (cap to -5.15 -> exact 0.55m from x_wall_w!)
	var y_p0 := 0.118
	var y_p1 := 0.573
	var y_c1 := 0.635
	var t_brick := 0.11
	var bh := y_p1 - y_p0
	var byc := (y_p0 + y_p1) * 0.5
	var cyc := (y_p1 + y_c1) * 0.5
	var ch := y_c1 - y_p1
	var c_br_lo := Color(0.46, 0.40, 0.37)
	var c_br_hi := Color(1.0, 0.96, 0.92)
	var c_cap_lo := Color(0.82, 0.79, 0.75)
	var c_cap_hi := Color(0.97, 0.95, 0.90)

	for p_range: Array in [[-3.86, -2.02], [2.02, 3.86]]:
		var za: float = p_range[0]
		var zb: float = p_range[1]
		var zm := (za + zb) * 0.5
		var plen := zb - za # 1.84m

		b.boxp("gach_xay_bon_cam", Vector3(x_p_out + t_brick * 0.5, byc, zm),
			Vector3(t_brick, bh, plen), c_br_lo, c_br_hi)
		var side_x_len := x_wall_w - (x_p_out + t_brick)
		var side_x_c := (x_p_out + t_brick + x_wall_w) * 0.5
		b.boxp("gach_xay_bon_cam", Vector3(side_x_c, byc, za + t_brick * 0.5),
			Vector3(side_x_len, bh, t_brick), c_br_lo, c_br_hi)
		b.boxp("gach_xay_bon_cam", Vector3(side_x_c, byc, zb - t_brick * 0.5),
			Vector3(side_x_len, bh, t_brick), c_br_lo, c_br_hi)

		# Deepened dark-shaded empty cement trough (in_y0 = 0.16, 0 vegetation!)
		var in_z_len := plen - t_brick * 2.0
		var in_y0 := 0.16
		var in_yc := (in_y0 + y_p1) * 0.5
		var in_h := y_p1 - in_y0
		b.boxp("xi_mang_xam", Vector3(x_p_out + t_brick + 0.01, in_yc, zm),
			Vector3(0.02, in_h, in_z_len), Color(0.44, 0.45, 0.48), Color(0.70, 0.71, 0.74))
		b.boxp("xi_mang_xam", Vector3(x_wall_w - 0.01, in_yc, zm),
			Vector3(0.02, in_h, in_z_len), Color(0.40, 0.41, 0.44), Color(0.66, 0.67, 0.70))
		b.boxp("xi_mang_xam", Vector3(side_x_c, in_yc, za + t_brick + 0.01),
			Vector3(side_x_len - 0.02, in_h, 0.02), Color(0.44, 0.45, 0.48), Color(0.70, 0.71, 0.74))
		b.boxp("xi_mang_xam", Vector3(side_x_c, in_yc, zb - t_brick - 0.01),
			Vector3(side_x_len - 0.02, in_h, 0.02), Color(0.44, 0.45, 0.48), Color(0.70, 0.71, 0.74))
		b.boxp("bo_via_da", Vector3(side_x_c, (y_p0 + in_y0) * 0.5, zm),
			Vector3(side_x_len, in_y0 - y_p0, in_z_len), Color(0.28, 0.27, 0.26), Color(0.42, 0.41, 0.40))

		var cap_w := 0.132
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_p_out - 0.01 + cap_w * 0.5, cyc, zm)),
			Vector3(cap_w, ch, plen + 0.02), c_cap_lo, c_cap_hi, true)
		var u_arm_len := x_wall_w - (x_p_out - 0.01 + cap_w)
		var u_arm_cx := (x_p_out - 0.01 + cap_w + x_wall_w) * 0.5
		b.box("cot_trang", Transform3D(Basis(), Vector3(u_arm_cx, cyc, za - 0.01 + cap_w * 0.5)),
			Vector3(u_arm_len, ch, cap_w), c_cap_lo, c_cap_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(u_arm_cx, cyc, zb + 0.01 - cap_w * 0.5)),
			Vector3(u_arm_len, ch, cap_w), c_cap_lo, c_cap_hi, true)


func _add_west_central_gate(b: RefCounted, x_g: float, y_lo: float, y_hi: float, za: float, zb: float) -> void:
	var span := zb - za
	var h := y_hi - y_lo
	if span <= 0.4 or h <= 0.4:
		return
	var zm := (za + zb) * 0.5

	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_g, y_hi - 0.0425, zm)),
		Vector3(0.075, 0.085, span), Color(0.42, 0.48, 0.54), Color(0.64, 0.71, 0.78), true)
	b.boxp("khung_thep_xam", Vector3(x_g, y_lo + 0.015, zm),
		Vector3(0.055, 0.030, span), Color(0.62, 0.65, 0.68), Color(0.84, 0.86, 0.88))
	b.boxp("cua_xanh_xam", Vector3(x_g, y_lo + h * 0.5, za + 0.024),
		Vector3(0.055, h, 0.048), Color(0.44, 0.50, 0.56), Color(0.66, 0.72, 0.78))
	b.boxp("cua_xanh_xam", Vector3(x_g, y_lo + h * 0.5, zb - 0.024),
		Vector3(0.055, h, 0.048), Color(0.44, 0.50, 0.56), Color(0.66, 0.72, 0.78))

	# Twin wide polished-inox central locking stiles with crisp 0.014m dark split seam (Góc 15 Action 2!)
	b.boxp("inox_bong", Vector3(x_g, y_lo + h * 0.5, zm - 0.031),
		Vector3(0.055, h - 0.05, 0.048), Color(0.76, 0.82, 0.90), Color.WHITE)
	b.boxp("inox_bong", Vector3(x_g, y_lo + h * 0.5, zm + 0.031),
		Vector3(0.055, h - 0.05, 0.048), Color(0.76, 0.82, 0.90), Color.WHITE)
	b.boxp("hoc_toi_sanh", Vector3(x_g - 0.002, y_lo + h * 0.5, zm),
		Vector3(0.056, h - 0.05, 0.014), Color.WHITE, Color.WHITE)
	b.box("inox_bong", Transform3D(Basis(), Vector3(x_g - 0.030, y_lo + 1.12, zm)),
		Vector3(0.024, 0.075, 0.16), Color(0.76, 0.82, 0.90), Color.WHITE, true)
	b.box("khung_thep_xam", Transform3D(Basis(), Vector3(x_g - 0.045, y_lo + 1.09, zm)),
		Vector3(0.022, 0.055, 0.042), Color(0.55, 0.58, 0.62), Color(0.82, 0.85, 0.88), true)
	b.box("khung_thep_xam", Transform3D(Basis(), Vector3(x_g - 0.028, y_lo + 1.60, zm)),
		Vector3(0.020, 0.045, 0.13), Color(0.68, 0.70, 0.74), Color(0.90, 0.92, 0.95), true)

	var z_inner_a := za + 0.06
	var z_inner_b := zb - 0.06
	var n_cells := 24
	for ci in range(1, n_cells):
		var zp := lerpf(z_inner_a, z_inner_b, float(ci) / float(n_cells))
		if absf(zp - zm) < 0.06:
			continue
		var x_leaf_w := x_g + (0.008 if (ci % 2 == 0) else -0.008)
		b.boxp("sat_xep_ma_kem", Vector3(x_leaf_w, y_lo + h * 0.5, zp),
			Vector3(0.024, h - 0.08, 0.022), Color(0.76, 0.80, 0.86), Color(0.95, 0.97, 1.0))

	var band_bh := 0.165
	for y_frac: float in [0.15, 0.32, 0.50, 0.68, 0.85]:
		var yc := y_lo + h * y_frac
		for ci in n_cells:
			var z0 := lerpf(z_inner_a, z_inner_b, float(ci) / float(n_cells))
			var z1 := lerpf(z_inner_a, z_inner_b, float(ci + 1) / float(n_cells))
			var dz := z1 - z0
			var dy := band_bh * 2.0
			var dlen := sqrt(dz * dz + dy * dy)
			var zc := (z0 + z1) * 0.5
			var ang_up := atan2(-dy, dz)
			var ang_dn := atan2(dy, dz)
			b.box("sat_xep_ma_kem", Transform3D(Basis(Vector3.RIGHT, ang_up), Vector3(x_g - 0.007, yc, zc)),
				Vector3(0.009, 0.014, dlen), Color(0.72, 0.76, 0.82), Color(0.92, 0.95, 0.99), true)
			b.box("sat_xep_ma_kem", Transform3D(Basis(Vector3.RIGHT, ang_dn), Vector3(x_g + 0.007, yc, zc)),
				Vector3(0.009, 0.014, dlen), Color(0.72, 0.76, 0.82), Color(0.92, 0.95, 0.99), true)


func _add_folding_iron_gate(b: RefCounted, x_g: float, y_lo: float, y_hi: float, za: float, zb: float, gate_mat: String = "sat_xep_dong_nau") -> void:
	# 32-cell 5-tier dense folding gate up to beam soffit (3.42m) tinted dark olive-bronze iron
	var span := zb - za
	var h := y_hi - y_lo
	if span <= 0.4 or h <= 0.4:
		return
	var zm := (za + zb) * 0.5
	var c_f_lo := Color(0.74, 0.74, 0.71)
	var c_f_hi := Color(0.95, 0.95, 0.93)
	var c_bar_lo := Color(0.80, 0.80, 0.78)

	b.box(gate_mat, Transform3D(Basis(), Vector3(x_g, y_hi - 0.025, zm)),
		Vector3(0.065, 0.05, span), c_f_lo, c_f_hi, true)
	b.boxp(gate_mat, Vector3(x_g, y_lo + 0.015, zm),
		Vector3(0.05, 0.03, span), c_f_lo, c_f_hi)
	b.boxp(gate_mat, Vector3(x_g, y_lo + h * 0.5, za + 0.022),
		Vector3(0.052, h, 0.044), c_f_lo, c_f_hi)
	b.boxp(gate_mat, Vector3(x_g, y_lo + h * 0.5, zb - 0.022),
		Vector3(0.052, h, 0.044), c_f_lo, c_f_hi)
	b.boxp(gate_mat, Vector3(x_g, y_lo + h * 0.5, zm - 0.022),
		Vector3(0.048, h - 0.04, 0.028), c_f_lo, c_f_hi)
	b.boxp(gate_mat, Vector3(x_g, y_lo + h * 0.5, zm + 0.022),
		Vector3(0.048, h - 0.04, 0.028), c_f_lo, c_f_hi)
	b.box("inox_bong", Transform3D(Basis(), Vector3(x_g, y_lo + 1.02, zm)),
		Vector3(0.062, 0.13, 0.088), Color(0.62, 0.60, 0.58), Color.WHITE, true)

	var z_inner_a := za + 0.055
	var z_inner_b := zb - 0.055
	var n_cells := 32
	for ci in range(1, n_cells):
		var zp := lerpf(z_inner_a, z_inner_b, float(ci) / float(n_cells))
		if absf(zp - zm) < 0.045:
			continue
		var x_bar_f := x_g + (0.008 if (ci % 2 == 0) else -0.008)
		b.boxp(gate_mat, Vector3(x_bar_f, y_lo + h * 0.5, zp),
			Vector3(0.026, h - 0.06, 0.024), c_bar_lo, c_f_hi)

	var band_bh := 0.150
	for y_frac: float in [0.13, 0.315, 0.50, 0.685, 0.87]:
		var yc := y_lo + h * y_frac
		for ci in n_cells:
			var z0 := lerpf(z_inner_a, z_inner_b, float(ci) / float(n_cells))
			var z1 := lerpf(z_inner_a, z_inner_b, float(ci + 1) / float(n_cells))
			var dz := z1 - z0
			var dy := band_bh * 2.0
			var dlen := sqrt(dz * dz + dy * dy)
			var zc := (z0 + z1) * 0.5
			var ang_up := atan2(-dy, dz)
			var ang_dn := atan2(dy, dz)
			b.box(gate_mat, Transform3D(Basis(Vector3.RIGHT, ang_up), Vector3(x_g - 0.007, yc, zc)),
				Vector3(0.012, 0.020, dlen), c_bar_lo, c_f_hi, true)
			b.box(gate_mat, Transform3D(Basis(Vector3.RIGHT, ang_dn), Vector3(x_g + 0.007, yc, zc)),
				Vector3(0.012, 0.020, dlen), c_bar_lo, c_f_hi, true)


func _add_corridor_ceiling_lamp(b: RefCounted, x_c: float, y_soffit: float, z_c: float, with_conduit: bool = true) -> void:
	# Surface ceiling electrical conduit + base flange + inox collar + 3-segment 0.195u glowing 3D glass globe (Góc 16 Action 4, s071!)
	if with_conduit:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_c - 0.50, y_soffit - 0.010, z_c)),
			Vector3(1.00, 0.020, 0.024), Color(0.84, 0.86, 0.90), Color.WHITE, true)
	var down_basis := Basis(Vector3.RIGHT, PI)
	b.prism("cot_trang", Transform3D(down_basis, Vector3(x_c, y_soffit + 0.002, z_c)), 12, 0.16, 0.145, 0.024, Color(0.84, 0.86, 0.90), Color.WHITE, true)
	b.prism("inox_bong", Transform3D(down_basis, Vector3(x_c, y_soffit - 0.022, z_c)), 12, 0.115, 0.092, 0.036, Color(0.68, 0.74, 0.82), Color.WHITE, true)
	b.prism("bantran_bong_den", Transform3D(down_basis, Vector3(x_c, y_soffit - 0.058, z_c)), 12, 0.092, 0.155, 0.045, Color(0.84, 0.80, 0.72), Color.WHITE, false)
	b.prism("bantran_bong_den", Transform3D(down_basis, Vector3(x_c, y_soffit - 0.103, z_c)), 12, 0.155, 0.145, 0.050, Color(0.90, 0.87, 0.80), Color.WHITE, false)
	b.prism("bantran_bong_den", Transform3D(down_basis, Vector3(x_c, y_soffit - 0.153, z_c)), 12, 0.145, 0.068, 0.042, Color(0.96, 0.94, 0.88), Color.WHITE, true)


func _add_corridor_railing_z(b: RefCounted, x_c: float, y_fl: float, za: float, zb: float) -> void:
	var span := zb - za
	if span <= 0.15:
		return
	var zm := (za + zb) * 0.5
	var c_wlo := Color(0.86, 0.88, 0.93)
	var c_mlo := Color(0.62, 0.68, 0.77)

	b.boxp("cot_trang", Vector3(x_c, y_fl + 0.16, zm), Vector3(0.20, 0.32, span), c_wlo, Color.WHITE)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_c, y_fl + 0.342, zm)),
		Vector3(0.25, 0.044, span), c_wlo, Color.WHITE, true)

	# 10-sided cylindrical 'inox_bong' handrail + conical flanges + 3 cylindrical mid tubes + round posts (Góc 16 Action 5!)
	b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y_fl + 1.02, za)),
		10, 0.026, 0.026, span, Color(0.68, 0.74, 0.82), Color.WHITE, true)
	for z_fl: float in [za, zb - 0.016]:
		b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y_fl + 1.02, z_fl)),
			10, 0.036, 0.036, 0.016, c_mlo, Color.WHITE, true)
	for ry: float in [0.52, 0.68, 0.84]:
		b.prism("inox_bong", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x_c, y_fl + ry, za)),
			10, 0.013, 0.013, span, c_mlo, Color.WHITE, true)
	var n_posts := 3 if span > 3.0 else 1
	for pi in range(1, n_posts + 1):
		var zp := lerpf(za, zb, float(pi) / float(n_posts + 1))
		b.prism("inox_bong", Transform3D(Basis(), Vector3(x_c, y_fl + 0.364, zp)),
			10, 0.036, 0.024, 0.016, c_mlo, Color.WHITE, true)
		b.prism("inox_bong", Transform3D(Basis(), Vector3(x_c, y_fl + 0.376, zp)),
			10, 0.019, 0.019, 0.644, Color(0.68, 0.74, 0.82), Color.WHITE, false)


func _add_corridor_railing_x(b: RefCounted, z_c: float, y_fl: float, xa: float, xb: float) -> void:
	var span := xb - xa
	if span <= 0.15:
		return
	var xm := (xa + xb) * 0.5
	var c_wlo := Color(0.86, 0.88, 0.93)
	var c_mlo := Color(0.62, 0.68, 0.77)

	b.boxp("cot_trang", Vector3(xm, y_fl + 0.16, z_c), Vector3(span, 0.32, 0.20), c_wlo, Color.WHITE)
	b.box("cot_trang", Transform3D(Basis(), Vector3(xm, y_fl + 0.342, z_c)),
		Vector3(span, 0.044, 0.25), c_wlo, Color.WHITE, true)

	b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(xa, y_fl + 1.02, z_c)),
		10, 0.026, 0.026, span, Color(0.68, 0.74, 0.82), Color.WHITE, true)
	for x_fl: float in [xa, xb - 0.016]:
		b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(x_fl, y_fl + 1.02, z_c)),
			10, 0.036, 0.036, 0.016, c_mlo, Color.WHITE, true)
	for ry: float in [0.52, 0.68, 0.84]:
		b.prism("inox_bong", Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(xa, y_fl + ry, z_c)),
			10, 0.013, 0.013, span, c_mlo, Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(), Vector3(xm, y_fl + 0.364, z_c)),
		10, 0.036, 0.024, 0.016, c_mlo, Color.WHITE, true)
	b.prism("inox_bong", Transform3D(Basis(), Vector3(xm, y_fl + 0.376, z_c)),
		10, 0.019, 0.019, 0.644, Color(0.68, 0.74, 0.82), Color.WHITE, false)


func _emit_inox_tube_seg(b: RefCounted, p0: Vector3, p1: Vector3, radius: float, c_lo: Color) -> void:
	var dv := p1 - p0
	var dl := dv.length()
	if dl < 0.008:
		return
	var dir := dv / dl
	var ref_v := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := dir.cross(ref_v).normalized()
	var fwd := right.cross(dir).normalized()
	b.prism("inox_bong", Transform3D(Basis(right, dir, fwd), p0), 10, radius, radius, dl, c_lo, Color.WHITE, true)


func _build_stairwell(
	b: RefCounted,
	x_back: float,
	x_front: float,
	z_lo: float,
	z_hi: float,
	y0: float,
	n_floors: int,
	fh: float
) -> void:
	# 10-step ~41.8° U-switchback staircase with sloped wall skirtings, sealed cheek stringers, newel posts & twin inox handrails (Góc 17!)
	var well_gap := 0.22
	var z_mid := (z_lo + z_hi) * 0.5
	var flight_w := (z_hi - z_lo - well_gap) * 0.5
	if flight_w < 0.45:
		return
	var x_land_w := 1.08
	var x_run_0 := x_back + x_land_w
	var x_run_1 := x_front
	var run_len := maxf(1.10, x_run_1 - x_run_0)
	var steps_per_half := 10
	var step_d := run_len / float(steps_per_half)
	var step_h := (fh * 0.5) / float(steps_per_half)
	var bw := minf(0.13, flight_w * 0.22)
	var center_w := flight_w - bw * 2.0

	var c_wlo := Color(0.90, 0.91, 0.94)
	var c_ylo := Color(0.88, 0.85, 0.80)
	var c_rlo := Color(0.86, 0.82, 0.82)
	var c_sk_lo := Color(0.88, 0.85, 0.82)
	var c_in_lo := Color(0.66, 0.73, 0.84)

	# Ground-floor stairwell perimeter 'gach_len_tuong' skirting (back wall & side walls, Góc 17 Action 1!)
	b.boxp("gach_len_tuong", Vector3(x_back + 0.012, y0 + 0.07, z_mid),
		Vector3(0.024, 0.14, z_hi - z_lo), c_sk_lo, Color.WHITE)
	b.boxp("gach_len_tuong", Vector3((x_back + x_front) * 0.5, y0 + 0.07, z_lo + 0.012),
		Vector3(x_front - x_back, 0.14, 0.024), c_sk_lo, Color.WHITE)
	b.boxp("gach_len_tuong", Vector3((x_back + x_front) * 0.5, y0 + 0.07, z_hi - 0.012),
		Vector3(x_front - x_back, 0.14, 0.024), c_sk_lo, Color.WHITE)

	for f in range(n_floors - 1):
		var ya := y0 + float(f) * fh
		var ym := ya + fh * 0.5
		var yb := ya + fh

		# Half-landing white concrete soffit slab (bottom = true) + 2-tone terrazzo top mat
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_back + x_land_w * 0.5, ym - 0.105, z_mid)),
			Vector3(x_land_w, 0.15, z_hi - z_lo), c_wlo, Color.WHITE, true)
		_add_two_tone_lobby_mat(b, x_back + 0.01, x_run_0, z_lo + 0.01, z_hi - 0.01, ym - 0.03, ym, 0.14)

		var waist_len := sqrt(run_len * run_len + (fh * 0.5) * (fh * 0.5))
		var ang := atan2(fh * 0.5, run_len)

		# Sloped stair wall skirtings ('gach_len_tuong', rotated +-ang, 0 floating horizontal bars!) + landing skirtings (Góc 17 Action 1!)
		b.boxp("gach_len_tuong", Vector3(x_back + 0.012, ym + 0.07, z_mid),
			Vector3(0.024, 0.14, z_hi - z_lo), c_sk_lo, Color.WHITE)
		b.boxp("gach_len_tuong", Vector3((x_back + x_run_0) * 0.5, ym + 0.07, z_lo + 0.012),
			Vector3(x_run_0 - x_back, 0.14, 0.024), c_sk_lo, Color.WHITE)
		b.boxp("gach_len_tuong", Vector3((x_back + x_run_0) * 0.5, ym + 0.07, z_hi - 0.012),
			Vector3(x_run_0 - x_back, 0.14, 0.024), c_sk_lo, Color.WHITE)
		b.box("gach_len_cheo_thang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 + 0.11, z_lo + 0.013)),
			Vector3(waist_len, 0.14, 0.024), c_sk_lo, Color.WHITE, true)
		b.box("gach_len_cheo_thang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 + 0.11, z_hi - 0.013)),
			Vector3(waist_len, 0.14, 0.024), c_sk_lo, Color.WHITE, true)

		# Flight 1 (ya at x_run_1 -> ym at x_run_0): smooth white underside waist slab (bottom = true!) + 10 solid 2-tone steps
		var z_f1 := z_lo + flight_w * 0.5
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 - step_h * 0.85, z_f1)),
			Vector3(waist_len - 0.08, 0.13, flight_w), c_wlo, Color.WHITE, true)
		for s in steps_per_half:
			var y_prev := ya + float(s) * step_h
			var y_cur := ya + float(s + 1) * step_h
			var x_hi := x_run_1 - float(s) * step_d
			var x_lo := x_run_1 - float(s + 1) * step_d
			_emit_two_tone_stair_step(b, x_lo, x_hi, +1.0, y_prev, y_cur, z_f1, flight_w, bw, center_w, c_rlo, c_ylo)

		# Flight 2 (ym at x_run_0 -> yb at x_run_1): smooth white underside waist slab (bottom = true!) + 10 solid 2-tone steps
		var z_f2 := z_hi - flight_w * 0.5
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 - step_h * 0.85, z_f2)),
			Vector3(waist_len - 0.08, 0.13, flight_w), c_wlo, Color.WHITE, true)
		for s in steps_per_half:
			var y_prev := ym + float(s) * step_h
			var y_cur := ym + float(s + 1) * step_h
			var x_lo := x_run_0 + float(s) * step_d
			var x_hi := x_run_0 + float(s + 1) * step_d
			_emit_two_tone_stair_step(b, x_lo, x_hi, -1.0, y_prev, y_cur, z_f2, flight_w, bw, center_w, c_rlo, c_ylo)

		# Sealed inner well cheek stringers ('da_mai_vang' top curb + 'cot_trang' lower cheek fascia, 0 step sawtooth gap, Góc 17 Action 3!)
		var z_r1 := z_mid - well_gap * 0.5 + 0.035
		var z_r2 := z_mid + well_gap * 0.5 - 0.035
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 - 0.055, z_r1)),
			Vector3(waist_len - 0.04, 0.15, 0.06), c_wlo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 + 0.075, z_r1)),
			Vector3(waist_len, 0.15, 0.072), c_ylo, Color.WHITE, true)
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 - 0.055, z_r2)),
			Vector3(waist_len - 0.04, 0.15, 0.06), c_wlo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 + 0.075, z_r2)),
			Vector3(waist_len, 0.15, 0.072), c_ylo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.055, z_mid)),
			Vector3(0.072, 0.11, z_r2 - z_r1 + 0.072), c_ylo, Color.WHITE, true)

		# Cylindrical 10-sided polished inox 304 newel posts, intermediate balusters & twin tubular handrails (Góc 17!)
		for nw_pt: Vector3 in [Vector3(x_run_1 - 0.02, ya + 0.08, z_r1), Vector3(x_run_1 - 0.02, yb + 0.02, z_r2)]:
			b.prism("inox_bong", Transform3D(Basis(), nw_pt), 10, 0.038, 0.028, 0.018, c_in_lo, Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(), nw_pt + Vector3(0.0, 0.018, 0.0)), 10, 0.025, 0.025, 0.93, c_in_lo, Color.WHITE, false)
			b.prism("inox_bong", Transform3D(Basis(), nw_pt + Vector3(0.0, 0.948, 0.0)), 10, 0.032, 0.014, 0.042, c_in_lo, Color.WHITE, true)

		for s_idx: int in [3, 6, 9]:
			var frac := (float(s_idx) + 0.5) / float(steps_per_half)
			var xp1 := lerpf(x_run_1, x_run_0, frac)
			var yp1 := lerpf(ya, ym, frac) + 0.06
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp1, yp1, z_r1)), 10, 0.030, 0.020, 0.014, c_in_lo, Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp1, yp1 + 0.014, z_r1)), 10, 0.017, 0.017, 0.85, c_in_lo, Color.WHITE, false)
		for s_idx2: int in [0, 3, 6]:
			var frac2 := (float(s_idx2) + 0.5) / float(steps_per_half)
			var xp2 := lerpf(x_run_0, x_run_1, frac2)
			var yp2 := lerpf(ym, yb, frac2) + 0.06
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp2, yp2, z_r2)), 10, 0.030, 0.020, 0.014, c_in_lo, Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp2, yp2 + 0.014, z_r2)), 10, 0.017, 0.017, 0.85, c_in_lo, Color.WHITE, false)
		for zr_c: float in [z_r1, z_r2]:
			b.prism("inox_bong", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.11, zr_c)), 10, 0.032, 0.022, 0.014, c_in_lo, Color.WHITE, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.124, zr_c)), 10, 0.019, 0.019, 0.83, c_in_lo, Color.WHITE, false)

		for rail_cfg: Array in [[0.90, 0.024], [0.71, 0.017], [0.45, 0.013]]:
			var ry_off: float = rail_cfg[0]
			var r_rad: float = rail_cfg[1]
			_emit_inox_tube_seg(b, Vector3(x_run_1 + 0.02, ya + ry_off, z_r1), Vector3(x_run_0 - 0.035, ym + ry_off + 0.03, z_r1), r_rad, c_in_lo)
			_emit_inox_tube_seg(b, Vector3(x_run_0 - 0.035, ym + ry_off + 0.03, z_r2), Vector3(x_run_1 + 0.02, yb + ry_off, z_r2), r_rad, c_in_lo)
			_emit_inox_tube_seg(b, Vector3(x_run_0 - 0.035, ym + ry_off + 0.03, z_r1), Vector3(x_run_0 - 0.035, ym + ry_off + 0.03, z_r2), r_rad, c_in_lo)


func _emit_two_tone_stair_step(
	b: RefCounted,
	x_lo: float,
	x_hi: float,
	nose_dir_x: float,
	y_prev: float,
	y_cur: float,
	z_c: float,
	flight_w: float,
	bw: float,
	center_w: float,
	c_rlo: Color,
	c_ylo: Color
) -> void:
	var tread_t := 0.032
	var riser_h := maxf(0.02, (y_cur - tread_t) - y_prev)
	var riser_yc := y_prev + riser_h * 0.5
	var riser_t := 0.055
	var x_riser := (x_hi - riser_t * 0.5) if nose_dir_x > 0.0 else (x_lo + riser_t * 0.5)

	b.boxp("da_mai_do", Vector3(x_riser, riser_yc, z_c), Vector3(riser_t, riser_h, center_w), c_rlo, Color.WHITE)
	b.boxp("da_mai_vang", Vector3(x_riser, riser_yc, z_c - flight_w * 0.5 + bw * 0.5), Vector3(riser_t, riser_h, bw), c_ylo, Color.WHITE)
	b.boxp("da_mai_vang", Vector3(x_riser, riser_yc, z_c + flight_w * 0.5 - bw * 0.5), Vector3(riser_t, riser_h, bw), c_ylo, Color.WHITE)

	var nose_ext := 0.026
	var nose_band := 0.034
	var tread_yc := y_cur - tread_t * 0.5
	var x_nose_c := (x_hi + nose_ext - nose_band * 0.5) if nose_dir_x > 0.0 else (x_lo - nose_ext + nose_band * 0.5)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_nose_c, tread_yc, z_c)),
		Vector3(nose_band, tread_t, flight_w), c_ylo, Color.WHITE, true)

	var x_body_a := x_lo if nose_dir_x > 0.0 else (x_lo - nose_ext + nose_band)
	var x_body_b := (x_hi + nose_ext - nose_band) if nose_dir_x > 0.0 else x_hi
	var body_dx := maxf(0.02, x_body_b - x_body_a)
	var body_xc := (x_body_a + x_body_b) * 0.5
	b.boxp("da_mai_do", Vector3(body_xc, tread_yc, z_c), Vector3(body_dx, tread_t, center_w), c_rlo, Color.WHITE)
	b.boxp("da_mai_vang", Vector3(body_xc, tread_yc, z_c - flight_w * 0.5 + bw * 0.5), Vector3(body_dx, tread_t, bw), c_ylo, Color.WHITE)
	b.boxp("da_mai_vang", Vector3(body_xc, tread_yc, z_c + flight_w * 0.5 - bw * 0.5), Vector3(body_dx, tread_t, bw), c_ylo, Color.WHITE)


func _add_east_door(
	b: RefCounted,
	x_wall: float,
	y_fl: float,
	z_c: float,
	w: float,
	h: float,
	floor_num: int = 1,
	room_idx: int = 1
) -> void:
	# 2-leaf classroom door with golden terrazzo threshold, raised lower panels, vertical+horizontal security bars & 3D bitmask 'PHÒNG 101..305' sign!
	var c_lo := Color(0.84, 0.86, 0.90)
	var c_hi := Color(0.99, 0.99, 1.0)
	var ft := 0.075
	var fd := 0.075
	var total_h := h + 0.42

	# Terrazzo door threshold ('da_mai_vang', bottom = true)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + 0.008, z_c)),
		Vector3(0.060, 0.016, w), Color(0.86, 0.83, 0.78), Color.WHITE, true)

	# Outer white masonry/wood door frame (bottom = true for low-angle corridor cameras)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h * 0.5, z_c - w * 0.5 - ft * 0.5)),
		Vector3(fd, total_h, ft), c_lo, c_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h * 0.5, z_c + w * 0.5 + ft * 0.5)),
		Vector3(fd, total_h, ft), c_lo, c_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h + ft * 0.5, z_c)),
		Vector3(fd + 0.01, ft, w + ft * 2.0), c_lo, c_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h + ft * 0.5, z_c)),
		Vector3(fd, ft, w), c_lo, c_hi, true)

	# Upper 2-pane transom fanlight + center mullion + vertical & horizontal white security bars
	var th := total_h - h - ft
	if th > 0.08:
		var y_tr_c := y_fl + h + ft + th * 0.5
		b.boxp("kinh_cua", Vector3(x_wall + 0.018, y_tr_c, z_c),
			Vector3(0.018, th, w), Color(0.68, 0.74, 0.84), Color(0.90, 0.94, 0.98))
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + 0.040, y_tr_c, z_c)),
			Vector3(0.036, th, 0.048), c_lo, c_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + 0.030, y_tr_c, z_c)),
			Vector3(0.018, 0.022, w - 0.02), Color(0.92, 0.94, 0.98), Color.WHITE, true)
		for z_tv: float in [z_c - w * 0.25, z_c + w * 0.25]:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + 0.030, y_tr_c, z_tv)),
				Vector3(0.018, th - 0.01, 0.020), Color(0.92, 0.94, 0.98), Color.WHITE, true)

	# 2 distinct neutral slate-grey door leaves with raised center panel molding + barred upper glass
	var leaf_w := w * 0.5 - 0.014
	var st_w := 0.085
	var c_frame_lo := Color(0.80, 0.81, 0.82)
	var c_panel_lo := Color(0.70, 0.71, 0.72)
	var c_panel_hi := Color(0.91, 0.92, 0.93)
	for side: float in [-1.0, 1.0]:
		var z_leaf := z_c + side * (w * 0.25 + 0.003)
		var inner_w := maxf(0.12, leaf_w - st_w * 2.0)
		b.boxp("cua_xanh_xam", Vector3(x_wall + 0.036, y_fl + h * 0.5, z_leaf - leaf_w * 0.5 + st_w * 0.5),
			Vector3(0.032, h, st_w), c_frame_lo, c_hi)
		b.boxp("cua_xanh_xam", Vector3(x_wall + 0.036, y_fl + h * 0.5, z_leaf + leaf_w * 0.5 - st_w * 0.5),
			Vector3(0.032, h, st_w), c_frame_lo, c_hi)
		b.boxp("cua_xanh_xam", Vector3(x_wall + 0.036, y_fl + 0.083, z_leaf),
			Vector3(0.032, 0.134, inner_w), c_frame_lo, c_hi)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.036, y_fl + 0.92, z_leaf)),
			Vector3(0.032, 0.11, inner_w), c_frame_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.036, y_fl + h - 0.045, z_leaf)),
			Vector3(0.032, 0.09, inner_w), c_frame_lo, c_hi, true)
		# Recessed panel backing + raised central panel relief
		b.boxp("cua_xanh_xam", Vector3(x_wall + 0.020, y_fl + (0.15 + 0.865) * 0.5, z_leaf),
			Vector3(0.016, 0.865 - 0.15, inner_w), c_panel_lo, c_panel_hi)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.031, y_fl + 0.508, z_leaf)),
			Vector3(0.008, 0.54, maxf(0.08, inner_w - 0.10)), Color(0.84, 0.85, 0.86), c_hi, true)

		var g_y0 := y_fl + 0.975
		var g_y1 := y_fl + h - 0.09
		if g_y1 > g_y0 + 0.05:
			b.boxp("kinh_cua", Vector3(x_wall + 0.018, (g_y0 + g_y1) * 0.5, z_leaf),
				Vector3(0.016, g_y1 - g_y0, inner_w), Color(0.72, 0.74, 0.76), Color(0.90, 0.92, 0.94))
			b.boxp("cot_trang", Vector3(x_wall + 0.030, (g_y0 + g_y1) * 0.5, z_leaf),
				Vector3(0.016, g_y1 - g_y0, 0.020), Color(0.92, 0.94, 0.98), Color.WHITE)
			for gy_f: float in [0.34, 0.68]:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + 0.030, lerpf(g_y0, g_y1, gy_f), z_leaf)),
					Vector3(0.016, 0.020, inner_w + 0.01), Color(0.92, 0.94, 0.98), Color.WHITE, true)

		var z_hdl := z_c + side * 0.055
		b.box("inox_bong", Transform3D(Basis(), Vector3(x_wall + 0.054, y_fl + 0.95, z_hdl)),
			Vector3(0.012, 0.14, 0.026), Color(0.68, 0.74, 0.84), Color.WHITE, true)
		b.box("inox_bong", Transform3D(Basis(), Vector3(x_wall + 0.072, y_fl + 0.96, z_hdl + side * 0.030)),
			Vector3(0.036, 0.020, 0.082), Color(0.72, 0.78, 0.88), Color.WHITE, true)

	b.boxp("hoc_toi_sanh", Vector3(x_wall + 0.034, y_fl + h * 0.5, z_c),
		Vector3(0.028, h, 0.012), Color.WHITE, Color.WHITE)

	# Blue 'PHÒNG 101..305' room plaque with true 3D bitmask typography (Góc 16 Action 6!)
	var y_sign := y_fl + total_h + ft + 0.15
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + 0.013, y_sign, z_c)),
		Vector3(0.026, 0.21, 0.52), c_lo, Color.WHITE, true)
	b.box("bang_cong_xanh", Transform3D(Basis(), Vector3(x_wall + 0.029, y_sign, z_c)),
		Vector3(0.012, 0.17, 0.48), Color(0.86, 0.90, 0.96), Color.WHITE, true)
	_emit_east_room_sign_text(b, x_wall + 0.035, y_sign, z_c, floor_num, room_idx)


func _emit_east_room_sign_text(
	b: RefCounted,
	x_face: float,
	y_sign: float,
	z_c: float,
	floor_num: int,
	room_idx: int
) -> void:
	# Facing +X (viewer looks -X, so screen left-to-right advances from +Z toward -Z!)
	var r_glyphs: Dictionary = {
		"P": ["###.", "#..#", "###.", "#...", "#..."],
		"H": ["#..#", "#..#", "####", "#..#", "#..#"],
		"O": [".##.", "#..#", "#..#", "#..#", ".##."],
		"N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
		"G": [".###", "#...", "#.##", "#..#", ".###"],
		"0": [".##.", "#..#", "#..#", "#..#", ".##."],
		"1": [".#..", "##..", ".#..", ".#..", "###."],
		"2": ["###.", "...#", ".##.", "#...", "####"],
		"3": ["###.", "...#", ".##.", "...#", "###."],
		"4": ["#..#", "#..#", "####", "...#", "...#"],
		"5": ["####", "#...", "###.", "...#", "###."],
		"6": [".##.", "#...", "###.", "#..#", ".##."],
		"7": ["####", "...#", "..#.", ".#..", ".#.."],
		"8": [".##.", "#..#", ".##.", "#..#", ".##."],
		"9": [".##.", "#..#", ".###", "...#", ".##."],
	}
	# Line 1: "PHÒNG" (5 chars across z_c + 0.145 -> z_c - 0.145)
	_emit_east_z_bitmask_word(b, r_glyphs, "PHONG", x_face, y_sign + 0.016, 0.044, z_c + 0.145, 0.290)
	# Grave accent '`' above 'O' (index 2 -> centered at z_c)
	b.box("bien_nen_trang", Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(x_face + 0.004, y_sign + 0.068, z_c + 0.004)),
		Vector3(0.008, 0.009, 0.022), Color(0.95, 0.97, 1.0), Color.WHITE, true)

	# Line 2: 3-digit room number "101..305"
	var room_num := clampi(floor_num, 1, 9) * 100 + maxi(1, 6 - room_idx)
	var code_str := str(room_num)
	_emit_east_z_bitmask_word(b, r_glyphs, code_str, x_face, y_sign - 0.062, 0.046, z_c + 0.080, 0.160)


func _emit_east_z_bitmask_word(
	b: RefCounted,
	glyphs: Dictionary,
	word: String,
	x_face: float,
	y_bot: float,
	char_h: float,
	z_left: float,
	total_span_z: float
) -> void:
	var n_ch := word.length()
	if n_ch <= 0:
		return
	var step_z := total_span_z / float(n_ch)
	var char_w := step_z * 0.78
	var px_z := char_w / 4.0
	var px_y := char_h / 5.0
	var extrude_x := 0.008
	for ci in n_ch:
		var ch := word.substr(ci, 1)
		if not glyphs.has(ch):
			continue
		var rows: Array = glyphs[ch]
		var cz_start := z_left - float(ci) * step_z - (step_z - char_w) * 0.5
		for ri in 5:
			var row_s: String = rows[ri]
			var py := y_bot + (4.5 - float(ri)) * px_y
			var col := 0
			while col < 4:
				if row_s.substr(col, 1) == "#":
					var r0 := col
					while col < 4 and row_s.substr(col, 1) == "#":
						col += 1
					var rlen := col - r0
					var pz := cz_start - (float(r0) + float(rlen) * 0.5) * px_z
					b.box("bien_nen_trang", Transform3D(Basis(), Vector3(x_face + extrude_x * 0.5, py, pz)),
						Vector3(extrude_x, px_y * 1.03, float(rlen) * px_z * 1.03), Color(0.95, 0.97, 1.0), Color.WHITE, true)
				else:
					col += 1


func _add_wall_window_z(
	b: RefCounted,
	x_wall: float,
	dir_x: float,
	y_bot: float,
	z_c: float,
	w: float,
	h: float,
	panes: int,
	with_security_bars: bool = false
) -> void:
	var c_lo := Color(0.84, 0.86, 0.90)
	var c_hi := Color(0.99, 0.99, 1.0)
	var ft := 0.065
	var fd := 0.065
	var x_frame := x_wall + dir_x * (fd * 0.5)

	b.boxp("cot_trang", Vector3(x_frame, y_bot + h * 0.5, z_c - w * 0.5 - ft * 0.5),
		Vector3(fd, h + ft, ft), c_lo, c_hi)
	b.boxp("cot_trang", Vector3(x_frame, y_bot + h * 0.5, z_c + w * 0.5 + ft * 0.5),
		Vector3(fd, h + ft, ft), c_lo, c_hi)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_frame, y_bot + h + ft * 0.5, z_c)),
		Vector3(fd + 0.02, ft, w + ft * 2.0), c_lo, c_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.048, y_bot - 0.04, z_c)),
		Vector3(0.096, 0.08, w + ft * 2.0), c_lo, c_hi, true)

	if with_security_bars:
		# 3-layer East corridor window: deep glass -> white security bars -> 4-side 'cua_xanh_xam' sash + split casement stiles (Góc 16 Action 6!)
		b.boxp("kinh_cua", Vector3(x_wall + dir_x * 0.015, y_bot + h * 0.5, z_c),
			Vector3(0.016, h, w), Color(0.70, 0.72, 0.74), Color(0.88, 0.90, 0.92))
		var n_bars := maxi(5, int(round(w / 0.13)))
		for bi_s in range(1, n_bars):
			var zb_s := (z_c - w * 0.5) + w * (float(bi_s) / float(n_bars))
			b.boxp("cot_trang", Vector3(x_wall + dir_x * 0.030, y_bot + h * 0.5, zb_s),
				Vector3(0.014, h - 0.04, 0.022), Color(0.92, 0.94, 0.96), Color.WHITE)
		for by_f: float in [0.24, 0.48, 0.86]:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.030, y_bot + h * by_f, z_c)),
				Vector3(0.014, 0.022, w - 0.04), Color(0.92, 0.94, 0.96), Color.WHITE, true)

		var c_sash_lo := Color(0.64, 0.65, 0.66)
		var c_sash_hi := Color(0.86, 0.87, 0.88)
		var x_sash := x_wall + dir_x * 0.046
		var fr_s := 0.036
		# 4-sided outer blue-grey sash frame inside white masonry surround
		b.boxp("cua_xanh_xam", Vector3(x_sash, y_bot + h * 0.5, z_c - w * 0.5 + fr_s * 0.5),
			Vector3(0.024, h, fr_s), c_sash_lo, c_sash_hi)
		b.boxp("cua_xanh_xam", Vector3(x_sash, y_bot + h * 0.5, z_c + w * 0.5 - fr_s * 0.5),
			Vector3(0.024, h, fr_s), c_sash_lo, c_sash_hi)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_sash, y_bot + h - fr_s * 0.5, z_c)),
			Vector3(0.024, fr_s, w - fr_s * 2.0), c_sash_lo, c_sash_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_sash, y_bot + fr_s * 0.5, z_c)),
			Vector3(0.024, fr_s, w - fr_s * 2.0), c_sash_lo, c_sash_hi, true)

		var y_tr_e := y_bot + h * 0.72
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_sash, y_tr_e, z_c)),
			Vector3(0.024, 0.042, w - fr_s * 2.0), c_sash_lo, c_sash_hi, true)
		if panes == 2:
			var top_mh := (y_bot + h - fr_s) - (y_tr_e + 0.021)
			if top_mh > 0.04:
				b.boxp("cua_xanh_xam", Vector3(x_sash, (y_tr_e + 0.021 + y_bot + h - fr_s) * 0.5, z_c),
					Vector3(0.022, top_mh, 0.040), c_sash_lo, c_sash_hi)
			var bot_y0 := y_bot + fr_s
			var bot_y1 := y_tr_e - 0.021
			var bot_mh := maxf(0.1, bot_y1 - bot_y0)
			var bot_yc := (bot_y0 + bot_y1) * 0.5
			for s_m: float in [-1.0, 1.0]:
				b.boxp("cua_xanh_xam", Vector3(x_sash, bot_yc, z_c + s_m * 0.018),
					Vector3(0.024, bot_mh, 0.026), c_sash_lo, c_sash_hi)
			b.boxp("hoc_toi_sanh", Vector3(x_sash + dir_x * 0.002, bot_yc, z_c),
				Vector3(0.022, bot_mh, 0.010), Color.WHITE, Color.WHITE)
		else:
			for pi in range(1, panes):
				var zm := (z_c - w * 0.5) + w * (float(pi) / float(panes))
				b.boxp("cua_xanh_xam", Vector3(x_sash, y_bot + h * 0.5, zm),
					Vector3(0.022, h - fr_s * 2.0, 0.042), c_sash_lo, c_sash_hi)
	else:
		b.boxp("kinh_cua", Vector3(x_wall + dir_x * 0.02, y_bot + h * 0.5, z_c),
			Vector3(0.022, h, w), Color(0.82, 0.86, 0.93), Color.WHITE)
		for pi in range(1, panes):
			var zm := (z_c - w * 0.5) + w * (float(pi) / float(panes))
			b.boxp("cot_trang", Vector3(x_wall + dir_x * 0.036, y_bot + h * 0.5, zm),
				Vector3(0.028, h, 0.044), c_lo, c_hi)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.036, y_bot + h * 0.72, z_c)),
			Vector3(0.028, 0.044, w), c_lo, c_hi, true)


func _add_west_window_z(
	b: RefCounted,
	x_wall: float,
	y_bot: float,
	z_c: float,
	w: float,
	h: float,
	panes: int
) -> void:
	# 32-texel/u precision 5-layer West rear window (Góc 15 Action 5: square ear-free box hood, clean dark glass, 1-texel bars & deep blue-grey sash!)
	var c_wlo := Color(0.86, 0.87, 0.90)
	var c_whi := Color(0.99, 0.99, 1.0)
	var st := 0.092
	var sd := 0.140

	# Layer 1: Square 4-side white cement box surround (0 sill side-ears, 0 corner overlap, mandatory bottom = true!)
	var x_hood := x_wall - sd * 0.5
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_hood, y_bot + h * 0.5, z_c - w * 0.5 - st * 0.5)),
		Vector3(sd, h, st), c_wlo, c_whi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_hood, y_bot + h * 0.5, z_c + w * 0.5 + st * 0.5)),
		Vector3(sd, h, st), c_wlo, c_whi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_hood - 0.005, y_bot + h + st * 0.5, z_c)),
		Vector3(sd + 0.01, st, w + st * 2.0), c_wlo, c_whi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_wall - 0.165 * 0.5, y_bot - 0.045, z_c)),
		Vector3(0.165, 0.090, w + st * 2.0), c_wlo, c_whi, true)

	# Layer 2: Smooth noise-free dark reflective glass ('kinh_cua_tay')
	b.boxp("kinh_cua_tay", Vector3(x_wall - 0.010, y_bot + h * 0.5, z_c),
		Vector3(0.016, h, w), Color(0.68, 0.74, 0.84), Color(0.92, 0.96, 1.0))

	# Layer 3: Subtle recessed silver-grey interior security bars so blue-grey casement sash reads cleanly (Góc 15, s080..s082)
	var x_bar := x_wall - 0.022
	var n_bars := 6
	for bi_s in range(1, n_bars):
		if panes == 2 and bi_s == 3:
			continue
		var zb_s := (z_c - w * 0.5) + w * (float(bi_s) / float(n_bars))
		b.box("sat_xep_ma_kem", Transform3D(Basis(), Vector3(x_bar, y_bot + h * 0.5, zb_s)),
			Vector3(0.012, h - 0.08, 0.022), Color(0.54, 0.58, 0.64), Color(0.74, 0.78, 0.84), true)
	for by_f: float in [0.35, 0.73]:
		b.box("sat_xep_ma_kem", Transform3D(Basis(), Vector3(x_bar, y_bot + h * by_f, z_c)),
			Vector3(0.012, 0.022, w - 0.08), Color(0.54, 0.58, 0.64), Color(0.74, 0.78, 0.84), true)

	# Layer 4 & 5: Deep blue-grey outer sash frame & casement moldings ('cua_xanh_xam' tuned for direct West sunlight!)
	var x_fr := x_wall - 0.050
	var fr_w := 0.056
	var c_cx_lo := Color(0.38, 0.39, 0.40)
	var c_cx_hi := Color(0.56, 0.57, 0.58)
	b.boxp("cua_xanh_xam", Vector3(x_fr, y_bot + h * 0.5, z_c - w * 0.5 + fr_w * 0.5),
		Vector3(0.036, h, fr_w), c_cx_lo, c_cx_hi)
	b.boxp("cua_xanh_xam", Vector3(x_fr, y_bot + h * 0.5, z_c + w * 0.5 - fr_w * 0.5),
		Vector3(0.036, h, fr_w), c_cx_lo, c_cx_hi)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_fr, y_bot + h - fr_w * 0.5, z_c)),
		Vector3(0.036, fr_w, w - fr_w * 2.0), c_cx_lo, c_cx_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_fr, y_bot + fr_w * 0.5, z_c)),
		Vector3(0.036, fr_w, w - fr_w * 2.0), c_cx_lo, c_cx_hi, true)

	var y_tr := y_bot + h * 0.73
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_fr, y_tr, z_c)),
		Vector3(0.036, 0.052, w - fr_w * 2.0), c_cx_lo, c_cx_hi, true)
	if panes == 2:
		b.boxp("cua_xanh_xam", Vector3(x_fr, y_bot + h * 0.5, z_c),
			Vector3(0.036, h - fr_w * 2.0, 0.068), c_cx_lo, c_cx_hi)
		b.boxp("hoc_toi_sanh", Vector3(x_fr - 0.002, y_bot + h * 0.5, z_c),
			Vector3(0.036, h - fr_w * 2.0, 0.010), Color.WHITE, Color.WHITE)
		var leaf_y0 := y_bot + fr_w
		var leaf_y1 := y_tr - 0.026
		var leaf_h := maxf(0.2, leaf_y1 - leaf_y0)
		var leaf_yc := (leaf_y0 + leaf_y1) * 0.5
		var sub_w := (w - fr_w * 2.0 - 0.068) * 0.5
		if sub_w > 0.12:
			for side_s: float in [-1.0, 1.0]:
				var z_sub := z_c + side_s * (0.034 + sub_w * 0.5)
				b.boxp("cua_xanh_xam", Vector3(x_wall - 0.042, leaf_yc, z_sub - sub_w * 0.5 + 0.018),
					Vector3(0.018, leaf_h, 0.036), c_cx_lo, c_cx_hi)
				b.boxp("cua_xanh_xam", Vector3(x_wall - 0.042, leaf_yc, z_sub + sub_w * 0.5 - 0.018),
					Vector3(0.018, leaf_h, 0.036), c_cx_lo, c_cx_hi)
				b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall - 0.042, leaf_y1 - 0.018, z_sub)),
					Vector3(0.018, 0.036, sub_w - 0.072), c_cx_lo, c_cx_hi, true)
				b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall - 0.042, leaf_y0 + 0.018, z_sub)),
					Vector3(0.018, 0.036, sub_w - 0.072), c_cx_lo, c_cx_hi, true)


func _add_pedagogy_center_sign(
	b: RefCounted,
	brick_x1: float,
	z_base: float,
	y_awn_bot: float
) -> void:
	# 3D Signage "TRUNG TÂM / KỸ NĂNG SƯ PHẠM / CENTER FOR TEACHING EXCELLENCE" (Góc 14 Action 4: 0 horizontal steel bar, real 5x7 English line 3!)
	var sx1 := brick_x1 - 0.02 # +1.50
	var sx0 := sx1 - 1.16 # +0.34
	var sy0 := 2.12
	var sy1 := 2.74
	var s_cx := (sx0 + sx1) * 0.5
	var s_cy := (sy0 + sy1) * 0.5
	var s_w := sx1 - sx0
	var s_h := sy1 - sy0

	# Slim vertical electrical conduit tucked right along East pilaster seam (0 horizontal wall bar!)
	b.box("khung_thep_xam", Transform3D(Basis(), Vector3(brick_x1 - 0.008, (1.60 + y_awn_bot) * 0.5, z_base + 0.006)),
		Vector3(0.012, y_awn_bot - 1.60, 0.012), Color(0.50, 0.52, 0.56), Color(0.76, 0.78, 0.82), true)

	b.box("khung_thep_xam", Transform3D(Basis(), Vector3(s_cx, s_cy, z_base + 0.016)),
		Vector3(s_w, s_h, 0.032), Color(0.68, 0.70, 0.75), Color(0.90, 0.92, 0.95), true)
	b.box("bien_nen_trang", Transform3D(Basis(), Vector3(s_cx, s_cy, z_base + 0.037)),
		Vector3(s_w - 0.036, s_h - 0.036, 0.010), Color(0.95, 0.97, 0.99), Color.WHITE, true)

	var rim_w := 0.018
	var rim_d := 0.048
	var z_rim_c := z_base + rim_d * 0.5
	var c_rim_lo := Color(0.84, 0.88, 0.93)
	b.box("lan_can_sat", Transform3D(Basis(), Vector3(s_cx, sy1 - rim_w * 0.5, z_rim_c)),
		Vector3(s_w, rim_w, rim_d), c_rim_lo, Color.WHITE, true)
	b.box("lan_can_sat", Transform3D(Basis(), Vector3(s_cx, sy0 + rim_w * 0.5, z_rim_c)),
		Vector3(s_w, rim_w, rim_d), c_rim_lo, Color.WHITE, true)
	b.box("lan_can_sat", Transform3D(Basis(), Vector3(sx0 + rim_w * 0.5, s_cy, z_rim_c)),
		Vector3(rim_w, s_h - rim_w * 2.0, rim_d), c_rim_lo, Color.WHITE, true)
	b.box("lan_can_sat", Transform3D(Basis(), Vector3(sx1 - rim_w * 0.5, s_cy, z_rim_c)),
		Vector3(rim_w, s_h - rim_w * 2.0, rim_d), c_rim_lo, Color.WHITE, true)

	var z_face := z_base + 0.042
	for rx: float in [sx0 + 0.038, sx1 - 0.038]:
		for ry: float in [sy0 + 0.038, sy1 - 0.038]:
			b.box("khung_thep_xam", Transform3D(Basis(), Vector3(rx, ry, z_face + 0.004)),
				Vector3(0.018, 0.018, 0.008), Color(0.65, 0.68, 0.72), Color(0.90, 0.92, 0.95), true)

	# Concentric 3-disk round blue-and-white logo at top-left
	var logo_cx := sx0 + 0.122
	var logo_cy := sy1 - 0.182
	var logo_basis := Basis(Vector3.RIGHT, PI * 0.5)
	b.prism("bang_cong_xanh", Transform3D(logo_basis, Vector3(logo_cx, logo_cy, z_face)), 12, 0.062, 0.062, 0.003, Color(0.88, 0.92, 0.98), Color.WHITE, true)
	b.prism("bien_nen_trang", Transform3D(logo_basis, Vector3(logo_cx, logo_cy, z_face + 0.003)), 12, 0.042, 0.042, 0.0025, Color(0.95, 0.97, 1.0), Color.WHITE, true)
	b.prism("bang_cong_xanh", Transform3D(logo_basis, Vector3(logo_cx, logo_cy, z_face + 0.0055)), 12, 0.021, 0.021, 0.0025, Color(0.88, 0.92, 0.98), Color.WHITE, true)

	# Full 19-letter 5x7 glyph dictionary covering all 3 lines ("TRUNG TÂM / KỸ NĂNG SƯ PHẠM / CENTER FOR TEACHING EXCELLENCE")
	var glyphs: Dictionary = {
		"A": ["..#..", ".#.#.", "#...#", "#####", "#...#", "#...#", "#...#"],
		"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
		"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
		"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
		"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
		"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
		"I": [".###.", "..#..", "..#..", "..#..", "..#..", "..#..", ".###."],
		"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
		"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
		"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
		"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
		"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
		"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
		"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
		"S": [".###.", "#...#", "#....", ".###.", "....#", "#...#", ".###."],
		"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
		"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
		"X": ["#...#", ".#.#.", "..#..", "..#..", "..#..", ".#.#.", "#...#"],
		"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
	}

	var ex_d := 0.0025
	# Line 1: "TRUNG TÂM"
	var l1_text := "TRUNG TAM"
	var l1_x0 := sx0 + 0.28
	var l1_x1 := sx1 - 0.14
	var l1_y0 := 2.528
	var l1_h := 0.104
	var l1_step := (l1_x1 - l1_x0) / float(l1_text.length())
	var l1_cw := l1_step * 0.78
	_emit_3d_bitmask_line(b, glyphs, l1_text, l1_x0, l1_y0, l1_h, l1_step, l1_cw, z_face, ex_d, "bang_cong_xanh")
	var x_a_tam := l1_x0 + 7.0 * l1_step + l1_cw * 0.5
	var y_hat_1 := l1_y0 + l1_h + 0.014
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, 0.48), Vector3(x_a_tam - 0.010, y_hat_1, z_face + ex_d * 0.5)),
		Vector3(0.023, 0.008, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, -0.48), Vector3(x_a_tam + 0.010, y_hat_1, z_face + ex_d * 0.5)),
		Vector3(0.023, 0.008, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)

	# Line 2: "KỸ NĂNG SƯ PHẠM"
	var l2_text := "KY NANG SU PHAM"
	var l2_x0 := sx0 + 0.085
	var l2_x1 := sx1 - 0.065
	var l2_y0 := 2.352
	var l2_h := 0.108
	var l2_step := (l2_x1 - l2_x0) / float(l2_text.length())
	var l2_cw := l2_step * 0.78
	_emit_3d_bitmask_line(b, glyphs, l2_text, l2_x0, l2_y0, l2_h, l2_step, l2_cw, z_face, ex_d, "bang_cong_xanh")

	# Smooth 3-segment wave tilde '~' on Y(1), breve on A(4), horn on U(9), dot under A(13)
	var x_y_ky := l2_x0 + 1.0 * l2_step + l2_cw * 0.5
	var y_tl := l2_y0 + l2_h + 0.015
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, -0.22), Vector3(x_y_ky - 0.011, y_tl, z_face + ex_d * 0.5)),
		Vector3(0.013, 0.007, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, 0.22), Vector3(x_y_ky, y_tl, z_face + ex_d * 0.5)),
		Vector3(0.013, 0.007, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, -0.22), Vector3(x_y_ky + 0.011, y_tl, z_face + ex_d * 0.5)),
		Vector3(0.013, 0.007, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)

	var x_a_nang := l2_x0 + 4.0 * l2_step + l2_cw * 0.5
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, -0.40), Vector3(x_a_nang - 0.009, l2_y0 + l2_h + 0.015, z_face + ex_d * 0.5)),
		Vector3(0.019, 0.008, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, 0.40), Vector3(x_a_nang + 0.009, l2_y0 + l2_h + 0.015, z_face + ex_d * 0.5)),
		Vector3(0.019, 0.008, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)

	var x_u_su := l2_x0 + 9.0 * l2_step + l2_cw + 0.004
	b.box("bang_cong_xanh", Transform3D(Basis(Vector3.BACK, -0.35), Vector3(x_u_su, l2_y0 + l2_h - 0.004, z_face + ex_d * 0.5)),
		Vector3(0.015, 0.008, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)

	var x_a_pham := l2_x0 + 13.0 * l2_step + l2_cw * 0.5
	b.box("bang_cong_xanh", Transform3D(Basis(), Vector3(x_a_pham, l2_y0 - 0.013, z_face + ex_d * 0.5)),
		Vector3(0.011, 0.011, ex_d), Color(0.88, 0.92, 0.98), Color.WHITE, true)

	# Line 3: True 5x7 English bitmask text "CENTER FOR TEACHING EXCELLENCE" (replaces barcode blocks!)
	var l3_text := "CENTER FOR TEACHING EXCELLENCE"
	var l3_x0 := sx0 + 0.055
	var l3_x1 := sx1 - 0.055
	var l3_y0 := 2.218
	var l3_h := 0.042
	var l3_step := (l3_x1 - l3_x0) / float(l3_text.length())
	var l3_cw := l3_step * 0.78
	_emit_3d_bitmask_line(b, glyphs, l3_text, l3_x0, l3_y0, l3_h, l3_step, l3_cw, z_face, 0.002, "cua_xanh_xam")


func _emit_3d_bitmask_line(
	b: RefCounted,
	glyphs: Dictionary,
	text: String,
	x0: float,
	y0: float,
	char_h: float,
	char_step: float,
	char_w: float,
	z_face: float,
	extrude_d: float,
	mat_name: String = "bang_cong_xanh"
) -> void:
	var px_w := char_w / 5.0
	var px_h := char_h / 7.0
	var c_lo := Color(0.86, 0.90, 0.98) if mat_name == "bang_cong_xanh" else Color(0.32, 0.42, 0.56)
	var c_hi := Color.WHITE if mat_name == "bang_cong_xanh" else Color(0.50, 0.62, 0.78)
	for ci in text.length():
		var ch := text.substr(ci, 1)
		if not glyphs.has(ch):
			continue
		var rows: Array = glyphs[ch]
		var cx0 := x0 + float(ci) * char_step
		for ri in 7:
			var row_s: String = rows[ri]
			var py := y0 + (6.5 - float(ri)) * px_h
			var col := 0
			while col < 5:
				if row_s.substr(col, 1) == "#":
					var run_start := col
					while col < 5 and row_s.substr(col, 1) == "#":
						col += 1
					var run_len := col - run_start
					var px := cx0 + (float(run_start) + float(run_len) * 0.5) * px_w
					b.box(mat_name, Transform3D(Basis(), Vector3(px, py, z_face + extrude_d * 0.5)),
						Vector3(float(run_len) * px_w * 1.02, px_h * 1.02, extrude_d), c_lo, c_hi, true)
				else:
					col += 1


func _build_first_floor_awning(
	b: RefCounted,
	x_w: float,
	x_part: float,
	x_gable_pil_e: float,
	x_col_cx: float,
	x_e: float,
	z_n: float,
	z_s: float,
	z_col_s: float,
	z_sn: float,
	z_ss: float,
	z_cols: Array[float],
	mid_open_bay: int,
	col_size: float,
	y_bot: float,
	y_std_top: float,
	y_porch_top: float,
	std_ext: float,
	porch_ext: float
) -> void:
	var fascia_h := 0.13
	var y_eave_top := y_bot + fascia_h # 3.41
	var x_lobby_join := x_part - 0.12 # +2.08
	var c_trim_lo := Color(0.86, 0.87, 0.91)
	var c_trim_hi := Color(0.99, 0.99, 1.0)

	# 1) West side + North classroom gable + South classroom gable
	_emit_skirt_chain(
		b,
		[
			Vector2(x_lobby_join, z_s),
			Vector2(x_w, z_s),
			Vector2(x_w, z_n),
			Vector2(x_lobby_join, z_n),
		],
		[
			Vector2(x_lobby_join, z_s + std_ext),
			Vector2(x_w - std_ext, z_s + std_ext),
			Vector2(x_w - std_ext, z_n - std_ext),
			Vector2(x_lobby_join, z_n - std_ext),
		],
		y_bot,
		y_eave_top,
		y_std_top,
		false,
		"seno_kem_hong",
		false,
		{},
		false
	)

	# 2-tier haunched concrete console brackets under West seno (Góc 15 Action 6!) + 2 border-only brackets on N/S gables (0 middle sign bracket, Góc 14 Action 5!)
	for zc: float in z_cols:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_w - 0.35, y_bot - 0.055, zc)),
			Vector3(0.70, 0.11, 0.22), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_w - 0.18, y_bot - 0.135, zc)),
			Vector3(0.36, 0.055, 0.22), c_trim_lo, c_trim_hi, true)
	for sgn: float in [-1.0, 1.0]:
		for x_gb: float in [x_w + 0.36, x_gable_pil_e - 0.14]:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_gb, y_bot - 0.065, sgn * (z_s + 0.33))),
				Vector3(0.16, 0.13, 0.66), c_trim_lo, c_trim_hi, true)

	# 2) Middle East corridor awning across the 5 classroom bays + watertight end caps at za_mid / zb_mid (Góc 16 Action 2!)
	var z_sn_join := z_sn + 0.36
	var z_ss_join := z_ss - 0.36
	var za_mid: float = z_cols[mid_open_bay] + col_size * 0.5 - 0.04
	var zb_mid: float = z_cols[mid_open_bay + 1] - col_size * 0.5 + 0.04

	_emit_skirt_chain(
		b,
		[Vector2(x_e, z_sn_join), Vector2(x_e, za_mid)],
		[Vector2(x_e + std_ext, z_sn_join), Vector2(x_e + std_ext, za_mid)],
		y_bot,
		y_eave_top,
		y_std_top,
		false,
		"seno_kem_hong",
		false,
		{},
		false
	)
	_emit_skirt_chain(
		b,
		[Vector2(x_e, zb_mid), Vector2(x_e, z_ss_join)],
		[Vector2(x_e + std_ext, zb_mid), Vector2(x_e + std_ext, z_ss_join)],
		y_bot,
		y_eave_top,
		y_std_top,
		false,
		"seno_kem_hong",
		false,
		{},
		false
	)

	# Watertight end-section closure caps + brown fascia returns at za_mid & zb_mid (eliminates triangular holes in loop1/goc_16.png!)
	var y_drip_e := y_bot - 0.05
	b.quad("cot_trang",
		Vector3(x_e, y_drip_e, za_mid),
		Vector3(x_e + std_ext, y_drip_e, za_mid),
		Vector3(x_e + std_ext, y_eave_top, za_mid),
		Vector3(x_e, y_std_top, za_mid),
		Vector3.BACK, c_trim_lo, c_trim_hi)
	b.box("diem_mai_nau", Transform3D(Basis(), Vector3(x_e + std_ext * 0.5, (y_drip_e + y_eave_top) * 0.5, za_mid + 0.008)),
		Vector3(std_ext, y_eave_top - y_drip_e, 0.016), Color(0.86, 0.82, 0.82), Color.WHITE, true)

	b.quad("cot_trang",
		Vector3(x_e + std_ext, y_drip_e, zb_mid),
		Vector3(x_e, y_drip_e, zb_mid),
		Vector3(x_e, y_std_top, zb_mid),
		Vector3(x_e + std_ext, y_eave_top, zb_mid),
		Vector3.FORWARD, c_trim_lo, c_trim_hi)
	b.box("diem_mai_nau", Transform3D(Basis(), Vector3(x_e + std_ext * 0.5, (y_drip_e + y_eave_top) * 0.5, zb_mid - 0.008)),
		Vector3(std_ext, y_eave_top - y_drip_e, 0.016), Color(0.86, 0.82, 0.82), Color.WHITE, true)

	# Console brackets under East corridor awning at intermediate column axes
	for ci_e in range(2, z_cols.size() - 2):
		if ci_e == mid_open_bay or ci_e == mid_open_bay + 1:
			continue
		var z_ce: float = z_cols[ci_e]
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_e + 0.33, y_bot - 0.06, z_ce)),
			Vector3(0.66, 0.12, 0.16), c_trim_lo, c_trim_hi, true)

	# Solid double-sided spandrel closure along East corridor seno inner wall
	for seg_z: Array in [[z_sn_join, za_mid], [zb_mid, z_ss_join]]:
		var z_a: float = seg_z[0]
		var z_b: float = seg_z[1]
		if z_b > z_a + 0.05:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_e - 0.02, (y_bot + y_std_top) * 0.5, (z_a + z_b) * 0.5)),
				Vector3(0.04, y_std_top - y_bot, z_b - z_a), c_trim_lo, c_trim_hi, true)

	# Raised stepped central entrance canopy at mid_open_bay
	if mid_open_bay >= 0 and mid_open_bay < z_cols.size() - 1 and zb_mid > za_mid:
		var raise_dy := 0.44
		var raise_ext := std_ext + 0.24
		var z_raise_a := za_mid - 0.18
		var z_raise_b := zb_mid + 0.18
		var y_r_bot := y_bot + raise_dy
		var y_r_eave := y_eave_top + raise_dy
		var y_r_top := y_std_top + raise_dy
		_emit_raised_mid_canopy(b, x_e, raise_ext, z_raise_a, z_raise_b, y_r_bot, y_r_eave, y_r_top)
		for z_rc: float in [z_cols[mid_open_bay], z_cols[mid_open_bay + 1]]:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_e + raise_ext * 0.42, y_r_bot - 0.06, z_rc)),
				Vector3(raise_ext * 0.84, 0.12, 0.18), c_trim_lo, c_trim_hi, true)

	# Part B: 3-way hipped stairwell porch canopies with exterior-only console ribs & sealed spandrel collars!
	_emit_porch_canopy(b, x_lobby_join, x_gable_pil_e, x_col_cx, x_e, z_n, z_sn_join, absf(z_col_s), absf(z_sn), -1.0, std_ext, porch_ext, y_bot, y_eave_top, y_std_top, y_porch_top)
	_emit_porch_canopy(b, x_lobby_join, x_gable_pil_e, x_col_cx, x_e, z_s, z_ss_join, absf(z_col_s), absf(z_ss), +1.0, std_ext, porch_ext, y_bot, y_eave_top, y_std_top, y_porch_top)


func _emit_raised_mid_canopy(
	b: RefCounted,
	x_e: float,
	ext: float,
	z_a: float,
	z_b: float,
	y_bot: float,
	y_eave_top: float,
	y_top: float
) -> void:
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)

	_emit_skirt_chain(
		b,
		[Vector2(x_e, z_a), Vector2(x_e, z_b)],
		[Vector2(x_e + ext, z_a), Vector2(x_e + ext, z_b)],
		y_bot,
		y_eave_top,
		y_top,
		false,
		"seno_kem_hong",
		false,
		{},
		true
	)

	# Solid 2-sided concrete spandrel closure box (replaces single-sided culled quad, Góc 16 Action 2!)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_e - 0.02, ((y_bot - 0.44) + y_top) * 0.5, (z_a + z_b) * 0.5)),
		Vector3(0.06, y_top - (y_bot - 0.44), z_b - z_a), c_trim_lo, c_trim_hi, true)


func _emit_porch_canopy(
	b: RefCounted,
	x_in_w: float,
	x_gable_pil_e: float,
	x_col_cx: float,
	x_in_e: float,
	z_gable: float,
	z_inner: float,
	z_col_abs: float,
	z_stair_abs: float,
	sgn_z: float,
	std_ext: float,
	porch_ext: float,
	y_bot: float,
	y_eave_top: float,
	y_std_top: float,
	y_porch_top: float
) -> void:
	# Watertight 3-sided hipped stairwell porch canopy with sloped red-tiled roof eaves ('mai_ngoi_do') above N & S porches (#07 & #08)!
	var c_roof_lo := Color(0.86, 0.82, 0.84)
	var c_roof_hi := Color(1.0, 0.98, 0.96)
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)
	var c_soffit := Color(0.92, 0.92, 0.95)
	var y_drip_bot := y_bot - 0.05
	var tile_t := 0.044
	var tile_ext := 0.065
	var dy_ext := (y_porch_top - y_eave_top) * (tile_ext / maxf(0.4, porch_ext))

	var z_out := z_gable + sgn_z * porch_ext
	var x_out := x_in_e + porch_ext
	var r0 := Vector2(x_in_w + 0.48, z_gable)
	var r1 := Vector2(x_in_e, z_gable)
	var r2 := Vector2(x_in_e, z_inner + sgn_z * 0.52)

	var w_join_in := Vector2(x_in_w, z_gable)
	var w_join_out := Vector2(x_in_w, z_gable + sgn_z * std_ext)
	var e1 := Vector2(x_in_w + 0.48, z_out)
	var e2 := Vector2(x_out, z_out)
	var e3 := Vector2(x_out, z_inner + sgn_z * 0.52)
	var c_join_out := Vector2(x_in_e + std_ext, z_inner)
	var c_join_in := Vector2(x_in_e, z_inner)

	var e1_tile := e1 + Vector2(0.0, sgn_z * tile_ext)
	var e2_tile := e2 + Vector2(tile_ext, sgn_z * tile_ext)
	var e3_tile := e3 + Vector2(tile_ext, 0.0)

	var quads := [
		[Vector3(w_join_in.x, y_std_top, w_join_in.y), Vector3(r0.x, y_porch_top, r0.y), w_join_out, e1, w_join_out, e1_tile, 0.0, dy_ext],
		[Vector3(r0.x, y_porch_top, r0.y), Vector3(r1.x, y_porch_top, r1.y), e1, e2, e1_tile, e2_tile, dy_ext, dy_ext],
		[Vector3(r1.x, y_porch_top, r1.y), Vector3(r2.x, y_porch_top, r2.y), e2, e3, e2_tile, e3_tile, dy_ext, dy_ext],
		[Vector3(r2.x, y_porch_top, r2.y), Vector3(c_join_in.x, y_std_top, c_join_in.y), e3, c_join_out, e3_tile, c_join_out, dy_ext, 0.0],
	]

	for qi in quads.size():
		var qd: Array = quads[qi]
		var ai_t: Vector3 = qd[0]
		var bi_t: Vector3 = qd[1]
		var oa: Vector2 = qd[2]
		var ob: Vector2 = qd[3]
		var oa_tile: Vector2 = qd[4]
		var ob_tile: Vector2 = qd[5]
		var dya: float = qd[6]
		var dyb: float = qd[7]
		if sgn_z > 0.0:
			var tmp_t := ai_t
			ai_t = bi_t
			bi_t = tmp_t
			var tmp_o := oa
			oa = ob
			ob = tmp_o
			var tmp_ot := oa_tile
			oa_tile = ob_tile
			ob_tile = tmp_ot
			var tmp_dy := dya
			dya = dyb
			dyb = tmp_dy

		var ai2 := Vector2(ai_t.x, ai_t.z)
		var bi2 := Vector2(bi_t.x, bi_t.z)
		var oa_lip := oa.lerp(ai2, 0.11)
		var ob_lip := ob.lerp(bi2, 0.11)

		var ao_e := Vector3(oa.x, y_eave_top, oa.y)
		var bo_e := Vector3(ob.x, y_eave_top, ob.y)
		var ai_b := Vector3(ai2.x, y_bot, ai2.y)
		var bi_b := Vector3(bi2.x, y_bot, bi2.y)
		var ao_lip_b := Vector3(oa_lip.x, y_bot, oa_lip.y)
		var bo_lip_b := Vector3(ob_lip.x, y_bot, ob_lip.y)
		var ao_drip := Vector3(oa.x, y_drip_bot, oa.y)
		var bo_drip := Vector3(ob.x, y_drip_bot, ob.y)
		var ao_lip_drip := Vector3(oa_lip.x, y_drip_bot, oa_lip.y)
		var bo_lip_drip := Vector3(ob_lip.x, y_drip_bot, ob_lip.y)

		var n_s := (bo_e - ao_e).cross(ai_t - ao_e).normalized()
		if n_s.y < 0.0:
			n_s = -n_s

		# Sloped terracotta-red tiled roof eave ('mai_ngoi_do') with overhanging double-sided eave lip
		var ai_tile_top := ai_t + Vector3(0.0, tile_t, 0.0)
		var bi_tile_top := bi_t + Vector3(0.0, tile_t, 0.0)
		var ao_tile_top := Vector3(oa_tile.x, y_eave_top + tile_t - dya, oa_tile.y)
		var bo_tile_top := Vector3(ob_tile.x, y_eave_top + tile_t - dyb, ob_tile.y)
		var ao_tile_bot := Vector3(oa_tile.x, y_eave_top - dya, oa_tile.y)
		var bo_tile_bot := Vector3(ob_tile.x, y_eave_top - dyb, ob_tile.y)

		b.quad("mai_ngoi_do", ao_tile_top, bo_tile_top, bi_tile_top, ai_tile_top, n_s, c_roof_lo, c_roof_hi)
		if dya > 0.001 or dyb > 0.001:
			b.quad("mai_ngoi_do", ao_tile_bot, bo_tile_bot, bo_e, ao_e, -n_s, c_roof_lo, c_roof_lo)

		b.quad("cot_trang", ao_lip_b, bo_lip_b, bi_b, ai_b, Vector3.DOWN, c_soffit, c_soffit)
		b.quad("cot_trang", ao_drip, bo_drip, bo_lip_drip, ao_lip_drip, Vector3.DOWN, c_soffit, c_soffit)

		if (ob - oa).length_squared() > 0.0004:
			var out_dir := Vector3(ob.x - oa.x, 0.0, ob.y - oa.y).normalized()
			var n_f := Vector3.UP.cross(out_dir).normalized()
			var mid_o := (oa + ob) * 0.5
			if Vector2(n_f.x, n_f.z).dot(mid_o - r1) < 0.0:
				n_f = -n_f
			b.quad("cot_trang", bo_lip_drip, ao_lip_drip, ao_lip_b, bo_lip_b, -n_f, c_soffit, c_soffit)
			b.quad("diem_mai_nau", ao_drip, bo_drip, bo_e, ao_e, n_f, Color(0.86, 0.82, 0.82), Color.WHITE)
			b.quad("mai_ngoi_do", ao_tile_bot, bo_tile_bot, bo_tile_top, ao_tile_top, n_f, c_roof_lo, c_roof_hi)

		# Wall-junction white flashing collar above tile top
		b.quad("cot_trang",
			ai_tile_top + Vector3(0.0, 0.004, 0.0),
			bi_tile_top + Vector3(0.0, 0.004, 0.0),
			bi_tile_top + Vector3(0.0, 0.052, 0.0),
			ai_tile_top + Vector3(0.0, 0.052, 0.0),
			n_s, c_trim_lo, c_trim_hi)

	# Cap the 4.4cm tiled step edges at w_join and c_join where porch tile meets corridor seno
	var n_wj := Vector3.LEFT
	b.quad("mai_ngoi_do",
		Vector3(w_join_out.x, y_eave_top, w_join_out.y),
		Vector3(w_join_in.x, y_std_top, w_join_in.y),
		Vector3(w_join_in.x, y_std_top + tile_t, w_join_in.y),
		Vector3(w_join_out.x, y_eave_top + tile_t, w_join_out.y),
		n_wj, c_roof_lo, c_roof_hi)
	var n_cj := Vector3(0.0, 0.0, -sgn_z)
	b.quad("mai_ngoi_do",
		Vector3(c_join_out.x, y_eave_top, c_join_out.y),
		Vector3(c_join_in.x, y_std_top, c_join_in.y),
		Vector3(c_join_in.x, y_std_top + tile_t, c_join_in.y),
		Vector3(c_join_out.x, y_eave_top + tile_t, c_join_out.y),
		n_cj, c_roof_lo, c_roof_hi)

	# Periodic sloped terracotta barrel-tile ribs down the gable & East stairwell roof slopes (visible from #07 & #08!)
	var g_x0 := e1_tile.x + 0.14
	var g_x1 := e2_tile.x - 0.16
	var n_g_ribs := maxi(6, int(round((g_x1 - g_x0) / 0.28)))
	for gri in range(n_g_ribs + 1):
		var rx := lerpf(g_x0, g_x1, float(gri) / float(n_g_ribs))
		var z_st := z_gable
		var y_st := y_porch_top + tile_t
		if rx > r1.x:
			var ug := (rx - r1.x) / maxf(0.05, e2_tile.x - r1.x)
			z_st = lerpf(z_gable, e2_tile.y, ug)
			y_st = lerpf(y_porch_top + tile_t, y_eave_top + tile_t - dy_ext, ug)
		var p_s := Vector3(rx, y_st, z_st)
		var p_e := Vector3(rx, y_eave_top + tile_t - dy_ext, e1_tile.y) + Vector3(0.0, 0.0, sgn_z * 0.015)
		var rv := p_e - p_s
		var rl := rv.length()
		if rl > 0.22:
			var rd := rv / rl
			var rr := Vector3.UP.cross(rd).normalized()
			var ru := rd.cross(rr).normalized()
			b.box("mai_ngoi_do", Transform3D(Basis(rr, ru, rd), (p_s + p_e) * 0.5 + ru * 0.008),
				Vector3(0.068, 0.032, rl), c_roof_lo, c_roof_hi, true)

	var ez_lo := minf(e2_tile.y, e3_tile.y) + 0.16
	var ez_hi := maxf(e2_tile.y, e3_tile.y) - 0.16
	var n_e_ribs := maxi(8, int(round((ez_hi - ez_lo) / 0.28)))
	for eri in range(n_e_ribs + 1):
		var rz := lerpf(ez_lo, ez_hi, float(eri) / float(n_e_ribs))
		var x_st := x_in_e
		var y_st := y_porch_top + tile_t
		if absf(rz) > absf(z_gable):
			var ue := (absf(rz) - absf(z_gable)) / maxf(0.05, absf(e2_tile.y) - absf(z_gable))
			x_st = lerpf(x_in_e, e2_tile.x, ue)
			y_st = lerpf(y_porch_top + tile_t, y_eave_top + tile_t - dy_ext, ue)
		var p_s := Vector3(x_st, y_st, rz)
		var p_e := Vector3(e2_tile.x + 0.015, y_eave_top + tile_t - dy_ext, rz)
		var rv := p_e - p_s
		var rl := rv.length()
		if rl > 0.22:
			var rd := rv / rl
			var rr := Vector3.UP.cross(rd).normalized()
			var ru := rd.cross(rr).normalized()
			b.box("mai_ngoi_do", Transform3D(Basis(rr, ru, rd), (p_s + p_e) * 0.5 + ru * 0.008),
				Vector3(0.068, 0.032, rl), c_roof_lo, c_roof_hi, true)

	# Exterior-only orthogonal console beams under cantilevered porch canopy (NEVER intruding into porch interior ceiling!)
	var z_c_main := sgn_z * absf(z_col_abs)
	var z_st_line := sgn_z * absf(z_stair_abs)
	var x_bm0 := x_in_e - 0.03
	var x_bm1 := x_in_e + porch_ext * 0.80
	if x_bm1 > x_bm0 + 0.1:
		b.box("cot_trang", Transform3D(Basis(), Vector3((x_bm0 + x_bm1) * 0.5, y_bot - 0.075, z_c_main)),
			Vector3(x_bm1 - x_bm0, 0.15, 0.22), c_trim_lo, c_trim_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_in_e - 0.03 + porch_ext * 0.39, y_bot - 0.065, z_st_line)),
		Vector3(porch_ext * 0.78, 0.13, 0.18), c_trim_lo, c_trim_hi, true)

	# Gable-side outward consoles at x = x_col_cx & x = x_in_w + 0.52 + parallel coffer rib
	var z_gb0 := z_gable - sgn_z * 0.03
	var z_gb1 := sgn_z * (absf(z_gable) + porch_ext * 0.80)
	var z_gl0 := minf(z_gb0, z_gb1)
	var z_gl1 := maxf(z_gb0, z_gb1)
	if z_gl1 > z_gl0 + 0.1:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, y_bot - 0.075, (z_gl0 + z_gl1) * 0.5)),
			Vector3(0.22, 0.15, z_gl1 - z_gl0), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_in_w + 0.52, y_bot - 0.065, (z_gl0 + z_gl1) * 0.5)),
			Vector3(0.18, 0.13, z_gl1 - z_gl0), c_trim_lo, c_trim_hi, true)

	var x_rib0 := r0.x + 0.08
	var x_rib1 := x_in_e + 0.12
	if x_rib1 > x_rib0 + 0.1:
		b.box("cot_trang", Transform3D(Basis(), Vector3((x_rib0 + x_rib1) * 0.5, y_bot - 0.055, sgn_z * (absf(z_gable) + porch_ext * 0.46))),
			Vector3(x_rib1 - x_rib0, 0.11, 0.14), c_trim_lo, c_trim_hi, true)

	# Solid white spandrel collar beams sealing y_bot (3.28) up to porch structural beams (3.44) (0 air gap, Góc 17 Action 2!)
	var z_sp_lo := minf(z_gable, c_join_in.y)
	var z_sp_hi := maxf(z_gable, c_join_in.y)
	var x_sp_e := x_in_e - 0.01
	if z_sp_hi > z_sp_lo + 0.05:
		b.box("cot_trang", Transform3D(Basis(), Vector3(((x_col_cx - 0.14) + x_sp_e) * 0.5, (y_bot + 3.44) * 0.5, (z_sp_lo + z_sp_hi) * 0.5)),
			Vector3(x_sp_e - (x_col_cx - 0.14), 3.44 - y_bot, z_sp_hi - z_sp_lo), c_trim_lo, c_trim_hi, true)
	if x_sp_e > x_gable_pil_e + 0.05:
		var zg_c := z_gable - sgn_z * 0.11
		b.box("cot_trang", Transform3D(Basis(), Vector3((x_gable_pil_e + x_sp_e) * 0.5, (y_bot + 3.44) * 0.5, zg_c)),
			Vector3(x_sp_e - x_gable_pil_e, 3.44 - y_bot, 0.22), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3((x_gable_pil_e + x_sp_e) * 0.5, (3.44 + y_porch_top) * 0.5, z_gable - sgn_z * 0.02)),
			Vector3(x_sp_e - x_gable_pil_e, maxf(0.04, y_porch_top - 3.44), 0.04), c_trim_lo, c_trim_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_in_e - 0.02, (3.44 + y_porch_top) * 0.5, (z_sp_lo + z_sp_hi) * 0.5)),
		Vector3(0.04, maxf(0.04, y_porch_top - 3.44), z_sp_hi - z_sp_lo), c_trim_lo, c_trim_hi, true)

	# Crisp terracotta hip ridge caps ('mai_ngoi_do') over white mortar bed along the 5 hip/valley seams
	var seams := [
		[Vector3(w_join_in.x, y_std_top + tile_t, w_join_in.y), Vector3(w_join_out.x, y_eave_top + tile_t, w_join_out.y)],
		[Vector3(r0.x, y_porch_top + tile_t, r0.y), Vector3(e1_tile.x, y_eave_top + tile_t - dy_ext, e1_tile.y)],
		[Vector3(r1.x, y_porch_top + tile_t, r1.y), Vector3(e2_tile.x, y_eave_top + tile_t - dy_ext, e2_tile.y)],
		[Vector3(r2.x, y_porch_top + tile_t, r2.y), Vector3(e3_tile.x, y_eave_top + tile_t - dy_ext, e3_tile.y)],
		[Vector3(c_join_in.x, y_std_top + tile_t, c_join_in.y), Vector3(c_join_out.x, y_eave_top + tile_t, c_join_out.y)],
	]
	for sp: Array in seams:
		var pa3: Vector3 = sp[0]
		var pb3: Vector3 = sp[1]
		var sv := pb3 - pa3
		var sl := sv.length()
		if sl > 0.2:
			var sd := sv / sl
			var sr := Vector3.UP.cross(sd).normalized()
			var su := sd.cross(sr).normalized()
			if su.y < 0.0:
				su = -su
			b.box("cot_trang", Transform3D(Basis(sr, su, sd), (pa3 + pb3) * 0.5 + su * 0.012),
				Vector3(0.11, 0.026, sl), c_trim_lo, c_trim_hi, true)
			b.box("mai_ngoi_do", Transform3D(Basis(sr, su, sd), (pa3 + pb3) * 0.5 + su * 0.036),
				Vector3(0.085, 0.048, sl), c_roof_lo, c_roof_hi, true)


func _emit_fascia_edge_mouldings(
	b: RefCounted,
	oa: Vector2,
	ob: Vector2,
	n_fascia: Vector3,
	y_eave_top: float
) -> void:
	# Clean top-only 'seno_kem_hong' lip moulding with +0.018m corner miter overlap (0 bottom white strip, Góc 14 Action 5 & Góc 17 Action 2!)
	var seg2 := ob - oa
	var sl := seg2.length()
	if sl < 0.08:
		return
	var mid2 := (oa + ob) * 0.5
	var ang_y := atan2(seg2.x, seg2.y)
	var off3 := Vector3(n_fascia.x, 0.0, n_fascia.z) * 0.008
	b.box("seno_kem_hong", Transform3D(Basis(Vector3.UP, ang_y), Vector3(mid2.x, y_eave_top - 0.011, mid2.y) + off3),
		Vector3(0.018, 0.022, sl + 0.018), Color(0.88, 0.84, 0.85), Color(1.0, 0.97, 0.95), true)


func _emit_skirt_chain(
	b: RefCounted,
	p_in: Array,
	p_out: Array,
	y_bot: float,
	y_eave_top: float,
	y_top: float,
	closed: bool,
	slope_mat: String = "seno_kem_hong",
	_has_stripe: bool = false,
	_tick_map: Dictionary = {},
	cap_ends: bool = false
) -> void:
	var n_pts := p_in.size()
	var seg_count := n_pts if closed else (n_pts - 1)
	var is_seno := (slope_mat == "seno_kem_hong")
	var c_slope_lo := Color(0.88, 0.84, 0.85) if is_seno else Color(0.84, 0.80, 0.82)
	var c_slope_hi := Color(1.0, 0.97, 0.95) if is_seno else Color(1.0, 0.98, 0.95)
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)
	var c_soffit := Color(0.92, 0.92, 0.95)
	var y_drip_bot := (y_bot - 0.05) if is_seno else y_bot

	for i in seg_count:
		var j := (i + 1) % n_pts
		var ai2: Vector2 = p_in[i]
		var bi2: Vector2 = p_in[j]
		var ao2: Vector2 = p_out[i]
		var bo2: Vector2 = p_out[j]

		var ai_top := Vector3(ai2.x, y_top, ai2.y)
		var bi_top := Vector3(bi2.x, y_top, bi2.y)
		var ao_eave := Vector3(ao2.x, y_eave_top, ao2.y)
		var bo_eave := Vector3(bo2.x, y_eave_top, bo2.y)
		var ai_bot := Vector3(ai2.x, y_bot, ai2.y)
		var bi_bot := Vector3(bi2.x, y_bot, bi2.y)

		var n_slope := (bo_eave - ao_eave).cross(ai_top - ao_eave).normalized()
		if n_slope.y < 0.0:
			n_slope = -n_slope
		b.quad(slope_mat, ao_eave, bo_eave, bi_top, ai_top, n_slope, c_slope_lo, c_slope_hi)

		var out_dir_3d := Vector3(bo2.x - ao2.x, 0.0, bo2.y - ao2.y).normalized()
		var n_fascia := Vector3.UP.cross(out_dir_3d).normalized()
		var mid_in := (ai2 + bi2) * 0.5
		var mid_out := (ao2 + bo2) * 0.5
		if Vector2(n_fascia.x, n_fascia.z).dot(mid_out - mid_in) < 0.0:
			n_fascia = -n_fascia

		if is_seno:
			var ao_lip2 := ao2.lerp(ai2, 0.11)
			var bo_lip2 := bo2.lerp(bi2, 0.11)
			var ao_lip_bot := Vector3(ao_lip2.x, y_bot, ao_lip2.y)
			var bo_lip_bot := Vector3(bo_lip2.x, y_bot, bo_lip2.y)
			var ao_drip := Vector3(ao2.x, y_drip_bot, ao2.y)
			var bo_drip := Vector3(bo2.x, y_drip_bot, bo2.y)
			var ao_lip_drip := Vector3(ao_lip2.x, y_drip_bot, ao_lip2.y)
			var bo_lip_drip := Vector3(bo_lip2.x, y_drip_bot, bo_lip2.y)

			b.quad("cot_trang", ao_lip_bot, bo_lip_bot, bi_bot, ai_bot, Vector3.DOWN, c_soffit, c_soffit)
			b.quad("cot_trang", ao_drip, bo_drip, bo_lip_drip, ao_lip_drip, Vector3.DOWN, c_soffit, c_soffit)
			b.quad("cot_trang", bo_lip_drip, ao_lip_drip, ao_lip_bot, bo_lip_bot, -n_fascia, c_soffit, c_soffit)
			b.quad("diem_mai_nau", ao_drip, bo_drip, bo_eave, ao_eave, n_fascia, Color(0.86, 0.82, 0.82), Color.WHITE)
			_emit_fascia_edge_mouldings(b, ao2, bo2, n_fascia, y_eave_top)
		else:
			var ao_bot := Vector3(ao2.x, y_bot, ao2.y)
			var bo_bot := Vector3(bo2.x, y_bot, bo2.y)
			b.quad("cot_trang", ao_bot, bo_bot, bi_bot, ai_bot, Vector3.DOWN, c_soffit, c_soffit)
			b.quad("cot_trang", ao_bot, bo_bot, bo_eave, ao_eave, n_fascia, c_trim_lo, c_trim_hi)

		var flash_lo := ai_top + Vector3(0.0, 0.005, 0.0)
		var flash_hi := ai_top + Vector3(0.0, 0.055, 0.0)
		var flash_blo := bi_top + Vector3(0.0, 0.005, 0.0)
		var flash_bhi := bi_top + Vector3(0.0, 0.055, 0.0)
		b.quad("cot_trang", flash_lo, flash_blo, flash_bhi, flash_hi, n_fascia, c_trim_lo, c_trim_hi)

		if closed or (i > 0):
			var sv := ao_eave - ai_top
			var sl := sv.length()
			if sl > 0.25:
				var sd := sv / sl
				var sr := Vector3.UP.cross(sd).normalized()
				var su := sd.cross(sr).normalized()
				var hip_mat := "seno_kem_hong" if is_seno else "cot_trang"
				b.box(hip_mat, Transform3D(Basis(sr, su, sd), (ai_top + ao_eave) * 0.5 + su * 0.022),
					Vector3(0.085, 0.050, sl), c_slope_lo, c_slope_hi, true)

	if cap_ends and not closed and n_pts >= 2:
		var s_in: Vector2 = p_in[0]
		var s_out: Vector2 = p_out[0]
		var s_next: Vector2 = p_in[1]
		var n_start := Vector3(s_in.x - s_next.x, 0.0, s_in.y - s_next.y).normalized()
		b.quad(
			"cot_trang",
			Vector3(s_in.x, y_drip_bot, s_in.y),
			Vector3(s_out.x, y_drip_bot, s_out.y),
			Vector3(s_out.x, y_eave_top, s_out.y),
			Vector3(s_in.x, y_top, s_in.y),
			n_start, c_trim_lo, c_trim_hi
		)
		var last := n_pts - 1
		var e_in: Vector2 = p_in[last]
		var e_out: Vector2 = p_out[last]
		var e_prev: Vector2 = p_in[last - 1]
		var n_end := Vector3(e_in.x - e_prev.x, 0.0, e_in.y - e_prev.y).normalized()
		b.quad(
			"cot_trang",
			Vector3(e_out.x, y_drip_bot, e_out.y),
			Vector3(e_in.x, y_drip_bot, e_in.y),
			Vector3(e_in.x, y_top, e_in.y),
			Vector3(e_out.x, y_eave_top, e_out.y),
			n_end, c_trim_lo, c_trim_hi
		)


func _build_main_gable_roof(
	b: RefCounted,
	x_w: float,
	x_e: float,
	z_n: float,
	z_s: float,
	y_top: float,
	peak_h: float,
	overhang: float,
	c_roof_lo: Color,
	c_roof_hi: Color
) -> void:
	var c_trim_lo := Color(0.85, 0.87, 0.91)
	var c_trim_hi := Color(0.99, 0.99, 1.0)
	var c_gable_lo := Color(0.86, 0.84, 0.88)
	var c_gable_hi := Color(0.99, 0.98, 0.96)
	var c_soffit := Color(0.90, 0.90, 0.94)

	var x_ridge := (x_w + x_e) * 0.5
	var x_eave_w := x_w - overhang
	var x_eave_e := x_e + overhang
	var y_eave := y_top - 0.04 # 10.61 u
	var y_peak := y_top + peak_h # 12.50 u
	var roof_z_len := (z_s - z_n) + overhang * 2.0

	# 1. North & South Gable-Base Pent Eaves + 4 Raised Corner Hip Caps
	for sgn: float in [-1.0, 1.0]:
		var z_g: float = sgn * z_s
		var z_g_out: float = sgn * (z_s + overhang - 0.04)
		var pa_in := Vector2(x_w + 0.20, z_g)
		var pb_in := Vector2(x_e - 0.20, z_g)
		var pa_out := Vector2(x_eave_w + 0.38, z_g_out)
		var pb_out := Vector2(x_eave_e - 0.38, z_g_out)
		if sgn > 0.0:
			_emit_skirt_chain(b, [pb_in, pa_in], [pb_out, pa_out], y_top - 0.14, y_top, y_top + 0.20, false, "mai_ngoi_do", false, {}, true)
		else:
			_emit_skirt_chain(b, [pa_in, pb_in], [pa_out, pb_out], y_top - 0.14, y_top, y_top + 0.20, false, "mai_ngoi_do", false, {}, true)
		b.quad("cot_trang",
			Vector3(x_w, y_top - 0.14, z_g),
			Vector3(x_w + 0.20, y_top - 0.14, z_g),
			Vector3(x_eave_w + 0.38, y_top - 0.14, z_g_out),
			Vector3(x_eave_w + 0.04, y_top - 0.14, z_g_out),
			Vector3.DOWN, c_soffit, c_soffit)
		b.quad("cot_trang",
			Vector3(x_e - 0.20, y_top - 0.14, z_g),
			Vector3(x_e, y_top - 0.14, z_g),
			Vector3(x_eave_e - 0.04, y_top - 0.14, z_g_out),
			Vector3(x_eave_e - 0.38, y_top - 0.14, z_g_out),
			Vector3.DOWN, c_soffit, c_soffit)

		for hip_pair: Array in [
			[Vector3(pa_in.x, y_top + 0.20, pa_in.y), Vector3(pa_out.x, y_top, pa_out.y)],
			[Vector3(pb_in.x, y_top + 0.20, pb_in.y), Vector3(pb_out.x, y_top, pb_out.y)],
		]:
			var hp0: Vector3 = hip_pair[0]
			var hp1: Vector3 = hip_pair[1]
			var hv := hp1 - hp0
			var hl_seg := hv.length()
			if hl_seg > 0.15:
				var hd := hv / hl_seg
				var hr := Vector3.UP.cross(hd).normalized()
				var hu := hd.cross(hr).normalized()
				var h_mid := (hp0 + hp1) * 0.5
				b.box("cot_trang", Transform3D(Basis(hr, hu, hd), h_mid + hu * 0.025),
					Vector3(0.14, 0.05, hl_seg + 0.02), c_trim_lo, c_trim_hi, true)
				b.box("mai_ngoi_do", Transform3D(Basis(hr, hu, hd), h_mid + hu * 0.075),
					Vector3(0.11, 0.07, hl_seg + 0.02), c_roof_lo, c_roof_hi, true)

	# 2. Horizontal eave soffit strips, fascia boards & white PVC eave gutters along West & East roof eaves
	b.quad("cot_trang",
		Vector3(x_eave_w, y_top - 0.14, z_n - overhang),
		Vector3(x_w, y_top - 0.14, z_n),
		Vector3(x_w, y_top - 0.14, z_s),
		Vector3(x_eave_w, y_top - 0.14, z_s + overhang),
		Vector3.DOWN, c_soffit, c_soffit)
	b.quad("cot_trang",
		Vector3(x_e, y_top - 0.14, z_n),
		Vector3(x_eave_e, y_top - 0.14, z_n - overhang),
		Vector3(x_eave_e, y_top - 0.14, z_s + overhang),
		Vector3(x_e, y_top - 0.14, z_s),
		Vector3.DOWN, c_soffit, c_soffit)

	b.box("cot_trang", Transform3D(Basis(), Vector3(x_eave_w + 0.04, y_top - 0.06, 0.0)),
		Vector3(0.08, 0.16, roof_z_len + 0.02), c_trim_lo, c_trim_hi, true)
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_eave_e - 0.04, y_top - 0.06, 0.0)),
		Vector3(0.08, 0.16, roof_z_len + 0.02), c_trim_lo, c_trim_hi, true)
	b.box("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_eave_w - 0.045, y_top - 0.085, 0.0)),
		Vector3(0.10, 0.10, roof_z_len + 0.02), Color(0.86, 0.89, 0.94), Color.WHITE, true)
	b.box("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_eave_e + 0.045, y_top - 0.085, 0.0)),
		Vector3(0.10, 0.10, roof_z_len + 0.02), Color(0.86, 0.89, 0.94), Color.WHITE, true)

	# 3. North & South triangular gable walls + attic louver vents
	var y_gable_base := y_top + 0.02
	var gable_thick := 0.30
	for sgn: float in [-1.0, 1.0]:
		var z_out: float = sgn * z_s
		var z_in: float = sgn * (z_s - gable_thick)
		var n_out := Vector3(0.0, 0.0, sgn)
		var n_in := Vector3(0.0, 0.0, -sgn)

		var p_wl := Vector3(x_w + 0.04, y_gable_base, z_out)
		var p_wr := Vector3(x_e - 0.04, y_gable_base, z_out)
		var p_wp := Vector3(x_ridge, y_peak - 0.06, z_out)
		b.tri("tuong_kem", [p_wl, p_wr, p_wp], [n_out, n_out, n_out], Builder.NO_UV, [c_gable_lo, c_gable_lo, c_gable_hi])

		var p_il := Vector3(x_w + 0.04, y_gable_base, z_in)
		var p_ir := Vector3(x_e - 0.04, y_gable_base, z_in)
		var p_ip := Vector3(x_ridge, y_peak - 0.06, z_in)
		b.tri("tuong_kem", [p_il, p_ir, p_ip], [n_in, n_in, n_in], Builder.NO_UV, [c_gable_lo, c_gable_lo, c_gable_hi])
		b.quad("tuong_kem", p_wl, p_wr, p_ir, p_il, Vector3.DOWN, c_gable_lo, c_gable_lo)

		var y_lv := y_top + 0.82
		var z_lv := sgn * (z_s + 0.028)
		var lv_w := 0.86
		var lv_h := 0.50
		var lv_ft := 0.055
		b.boxp("hoc_toi_sanh", Vector3(x_ridge, y_lv, sgn * (z_s + 0.012)),
			Vector3(lv_w - lv_ft * 2.0, lv_h - lv_ft * 2.0, 0.022), Color.WHITE, Color.WHITE)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_ridge, y_lv + lv_h * 0.5 - lv_ft * 0.5, z_lv)),
			Vector3(lv_w, lv_ft, 0.06), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_ridge, y_lv - lv_h * 0.5 + lv_ft * 0.5, z_lv)),
			Vector3(lv_w, lv_ft, 0.06), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_ridge - lv_w * 0.5 + lv_ft * 0.5, y_lv, z_lv)),
			Vector3(lv_ft, lv_h - lv_ft * 2.0, 0.06), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_ridge + lv_w * 0.5 - lv_ft * 0.5, y_lv, z_lv)),
			Vector3(lv_ft, lv_h - lv_ft * 2.0, 0.06), c_trim_lo, c_trim_hi, true)
		for li in 4:
			var y_slat := lerpf(y_lv - 0.14, y_lv + 0.14, float(li) / 3.0)
			b.box("cot_trang", Transform3D(Basis(Vector3.RIGHT, sgn * 0.42), Vector3(x_ridge, y_slat, z_lv)),
				Vector3(lv_w - lv_ft * 2.0, 0.020, 0.052), c_trim_lo, c_trim_hi, true)

	# 4. Two smooth pitched red-tile roof slopes (MANDATORY bottom = true!)
	var roof_slab_t := 0.15
	var dx_w := x_ridge - x_eave_w
	var dy_w := y_peak - y_eave
	var len_w := sqrt(dx_w * dx_w + dy_w * dy_w) + 0.06
	var ang_w := atan2(dy_w, dx_w)
	var xf_w := Transform3D(
		Basis(Vector3.BACK, ang_w),
		Vector3((x_eave_w + x_ridge) * 0.5, (y_eave + y_peak) * 0.5 + 0.07, 0.0)
	)
	b.box("mai_ngoi_do", xf_w, Vector3(len_w, roof_slab_t, roof_z_len + 0.04), c_roof_lo, c_roof_hi, true)

	var dx_e := x_eave_e - x_ridge
	var dy_e := y_peak - y_eave
	var len_e := sqrt(dx_e * dx_e + dy_e * dy_e) + 0.06
	var ang_e := atan2(dy_e, dx_e)
	var xf_e := Transform3D(
		Basis(Vector3.BACK, -ang_e),
		Vector3((x_ridge + x_eave_e) * 0.5, (y_eave + y_peak) * 0.5 + 0.07, 0.0)
	)
	b.box("mai_ngoi_do", xf_e, Vector3(len_e, roof_slab_t, roof_z_len + 0.04), c_roof_lo, c_roof_hi, true)

	# 5. White A-frame bargeboards + 4 Raised Gable Verge Ribs with periodic barrel-tile segments & tail/apex caps (Góc 17 Action 6!)
	var barge_depth := overhang - 0.02
	var n_up_w := Vector3(-sin(ang_w), cos(ang_w), 0.0)
	var n_up_e := Vector3(sin(ang_e), cos(ang_e), 0.0)
	var dir_w := Vector3(cos(ang_w), sin(ang_w), 0.0)
	var dir_e := Vector3(cos(ang_e), -sin(ang_e), 0.0)
	var bw_basis := Basis(Vector3.BACK, ang_w)
	var be_basis := Basis(Vector3.BACK, -ang_e)

	for sgn: float in [-1.0, 1.0]:
		var z_barge: float = sgn * (z_s + overhang * 0.5 - 0.02)
		b.box("cot_trang", Transform3D(bw_basis, Vector3((x_eave_w + x_ridge) * 0.5 + 0.04, (y_eave + y_peak) * 0.5 - 0.06, z_barge)),
			Vector3(len_w - 0.06, 0.18, barge_depth), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(be_basis, Vector3((x_ridge + x_eave_e) * 0.5 - 0.04, (y_eave + y_peak) * 0.5 - 0.06, z_barge)),
			Vector3(len_e - 0.06, 0.18, barge_depth), c_trim_lo, c_trim_hi, true)

		var z_verge: float = sgn * (z_s + overhang - 0.08)
		var cw_base := Vector3((x_eave_w + x_ridge) * 0.5, (y_eave + y_peak) * 0.5 + 0.07, z_verge)
		b.box("cot_trang", Transform3D(bw_basis, cw_base + n_up_w * 0.105),
			Vector3(len_w + 0.04, 0.06, 0.22), c_trim_lo, c_trim_hi, true)
		b.box("mai_ngoi_do", Transform3D(bw_basis, cw_base + n_up_w * 0.185),
			Vector3(len_w + 0.04, 0.11, 0.17), c_roof_lo, c_roof_hi, true)
		var nw_ribs := maxi(6, int(round(len_w / 0.46)))
		for vri in range(nw_ribs + 1):
			var sw_off := lerpf(-len_w * 0.48, len_w * 0.48, float(vri) / float(nw_ribs))
			b.box("mai_ngoi_do", Transform3D(bw_basis, cw_base + dir_w * sw_off + n_up_w * 0.195),
				Vector3(0.08, 0.13, 0.195), c_roof_lo, c_roof_hi, true)
		b.box("mai_ngoi_do", Transform3D(bw_basis, cw_base - dir_w * (len_w * 0.50) + n_up_w * 0.195),
			Vector3(0.11, 0.17, 0.21), c_roof_lo, c_roof_hi, true)

		var ce_base := Vector3((x_ridge + x_eave_e) * 0.5, (y_eave + y_peak) * 0.5 + 0.07, z_verge)
		b.box("cot_trang", Transform3D(be_basis, ce_base + n_up_e * 0.105),
			Vector3(len_e + 0.04, 0.06, 0.22), c_trim_lo, c_trim_hi, true)
		b.box("mai_ngoi_do", Transform3D(be_basis, ce_base + n_up_e * 0.185),
			Vector3(len_e + 0.04, 0.11, 0.17), c_roof_lo, c_roof_hi, true)
		var ne_ribs := maxi(6, int(round(len_e / 0.46)))
		for eri in range(ne_ribs + 1):
			var se_off := lerpf(-len_e * 0.48, len_e * 0.48, float(eri) / float(ne_ribs))
			b.box("mai_ngoi_do", Transform3D(be_basis, ce_base + dir_e * se_off + n_up_e * 0.195),
				Vector3(0.08, 0.13, 0.195), c_roof_lo, c_roof_hi, true)
		b.box("mai_ngoi_do", Transform3D(be_basis, ce_base + dir_e * (len_e * 0.50) + n_up_e * 0.195),
			Vector3(0.11, 0.17, 0.21), c_roof_lo, c_roof_hi, true)

		# Verge-ridge apex junction finial cap
		b.box("mai_ngoi_do", Transform3D(Basis(), Vector3(x_ridge, y_peak + 0.155, z_verge)),
			Vector3(0.36, 0.22, 0.22), c_roof_lo, c_roof_hi, true)

	# 6. Stepped main ridge cap + periodic barrel tile ribs + 2 end-finial caps
	b.box("cot_trang", Transform3D(Basis(), Vector3(x_ridge, y_peak + 0.03, 0.0)),
		Vector3(0.42, 0.07, roof_z_len + 0.08), c_trim_lo, c_trim_hi, true)
	b.box("mai_ngoi_do", Transform3D(Basis(), Vector3(x_ridge, y_peak + 0.12, 0.0)),
		Vector3(0.30, 0.16, roof_z_len + 0.06), c_roof_lo, c_roof_hi, true)
	var n_ribs := maxi(10, int(round(roof_z_len / 0.45)))
	for ri in range(n_ribs + 1):
		var zr := lerpf(-(roof_z_len * 0.5), roof_z_len * 0.5, float(ri) / float(n_ribs))
		b.box("mai_ngoi_do", Transform3D(Basis(), Vector3(x_ridge, y_peak + 0.135, zr)),
			Vector3(0.34, 0.185, 0.08), c_roof_lo, c_roof_hi, true)
	for sgn: float in [-1.0, 1.0]:
		b.box("mai_ngoi_do", Transform3D(Basis(), Vector3(x_ridge, y_peak + 0.16, sgn * (z_s + overhang + 0.03))),
			Vector3(0.38, 0.24, 0.10), c_roof_lo, c_roof_hi, true)


func _build_rainwater_downspouts(
	b: RefCounted,
	x_wall_w: float,
	x_col_e: float,
	z_wall_s: float,
	z_col_s: float,
	z_stair_s: float,
	z_cols: Array[float],
	y_top: float,
	overhang: float,
	y_awn_bot: float,
	y_awn_std_top: float,
	y_porch_top: float
) -> void:
	# Cylindrical 10-sided PVC downspouts with socket couplings & round inox ring clamps (0 square elbows, 0 square plates!)
	var c_pvc_lo := Color(0.76, 0.78, 0.82)
	var c_clamp_lo := Color(0.56, 0.62, 0.72)

	# 1. 4 Full-height white/off-white PVC roof downspouts at NW, SW, NE, SE gable corners
	for sgn: float in [-1.0, 1.0]:
		var y_hop := y_top - 0.16
		var y_knee := y_top - 0.58

		# (a) West gable corners -> discharge into West 'tam_dan_muong' trench
		var x_pw := x_wall_w - 0.072
		var z_pw := sgn * (z_wall_s - 0.22)
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_wall_w - overhang - 0.04, y_hop - 0.08, z_pw)), 10, 0.056, 0.092, 0.15, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pw, y_knee, z_pw), Vector3(x_wall_w - overhang - 0.04, y_hop - 0.07, z_pw), 0.046, c_pvc_lo)
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_pw, y_awn_std_top, z_pw)), 10, 0.046, 0.046, y_knee - y_awn_std_top, c_pvc_lo, Color.WHITE, true)
		b.prism("cot_trang", Transform3D(Basis(), Vector3(x_pw, y_awn_std_top, z_pw)), 10, 0.075, 0.068, 0.045, c_pvc_lo, Color.WHITE, true)
		var y_w_top_el := y_awn_bot - 0.16
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_pw, 0.26, z_pw)), 10, 0.046, 0.046, y_w_top_el - 0.26, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pw, y_w_top_el, z_pw), Vector3(x_pw - 0.08, y_awn_bot + 0.01, z_pw), 0.045, c_pvc_lo)
		for y_cl: float in [0.95, 2.30, 4.90, 6.50, 8.10, 9.70]:
			if y_cl < y_knee - 0.15:
				_emit_round_pipe_clamp(b, "inox_bong", x_pw, y_cl, z_pw, 0.046, +1.0, c_clamp_lo)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pw, 0.26, z_pw), Vector3(x_pw - 0.16, 0.14, z_pw), 0.045, c_pvc_lo, true)

		# (b) East corner columns (NE & SE) -> centered on East face of corner column (z_pe = sgn * z_col_s, x_pe = x_col_e + 0.046)!
		var x_pe := x_col_e + 0.046
		var z_pe := sgn * z_col_s
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_col_e + overhang + 0.04, y_hop - 0.08, z_pe)), 10, 0.056, 0.092, 0.15, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pe, y_knee, z_pe), Vector3(x_col_e + overhang + 0.04, y_hop - 0.07, z_pe), 0.045, c_pvc_lo)
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_pe, y_porch_top, z_pe)), 10, 0.045, 0.045, y_knee - y_porch_top, c_pvc_lo, Color.WHITE, true)
		b.prism("cot_trang", Transform3D(Basis(), Vector3(x_pe, y_porch_top, z_pe)), 10, 0.072, 0.065, 0.042, c_pvc_lo, Color.WHITE, true)

		# Lower column section trimmed cleanly at y_awn_bot - 0.16 (0 spike above top elbow!) + round straps + 45° planter shoe
		var y_e_top_el := y_awn_bot - 0.16
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_pe, 0.43, z_pe)), 10, 0.043, 0.043, y_e_top_el - 0.43, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pe, y_e_top_el, z_pe), Vector3(x_pe + 0.11, y_awn_bot + 0.01, z_pe + sgn * 0.08), 0.042, c_pvc_lo)
		for y_cl_e: float in [1.05, 1.95, 2.85, 5.10, 6.70, 8.30, 9.80]:
			if y_cl_e < y_knee - 0.15 and (y_cl_e < y_e_top_el - 0.12 or y_cl_e > y_porch_top + 0.15):
				_emit_round_pipe_clamp(b, "inox_bong", x_pe, y_cl_e, z_pe, 0.044, -1.0, c_clamp_lo)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pe, 0.43, z_pe), Vector3(x_pe + 0.12, 0.30, z_pe + sgn * 0.06), 0.042, c_pvc_lo, true)

		# (c) East stairwell column (+-z_stair_s) seno PVC downspout discharging into hollow brick catch box (s072!)
		var z_ps := sgn * z_stair_s
		var y_s_top_el := y_awn_bot - 0.15
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_pe, 0.44, z_ps)), 10, 0.043, 0.043, y_s_top_el - 0.44, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pe, y_s_top_el, z_ps), Vector3(x_pe + 0.10, y_awn_bot + 0.01, z_ps + sgn * 0.06), 0.042, c_pvc_lo)
		for y_cs: float in [1.25, 2.25]:
			_emit_round_pipe_clamp(b, "inox_bong", x_pe, y_cs, z_ps, 0.043, -1.0, c_clamp_lo)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_pe, 0.44, z_ps), Vector3(x_pe + 0.16, 0.29, z_ps), 0.042, c_pvc_lo, true)

	# 2. 2 Straight-vertical West grey PVC seno downspouts ('ong_pvc_xam') plunging straight into mortar collar on apron (Góc 15 Action 6, s082!)
	if z_cols.size() >= 6:
		var west_pipe_z: Array[float] = [z_cols[2] + 0.18, z_cols[z_cols.size() - 3] - 0.18]
		for z_wp: float in west_pipe_z:
			var x_wp := x_wall_w - 0.055
			b.prism("ong_pvc_xam", Transform3D(Basis(), Vector3(x_wp, y_awn_bot - 0.11, z_wp)),
				10, 0.048, 0.078, 0.11, Color(0.74, 0.76, 0.78), Color.WHITE, true)
			b.prism("ong_pvc_xam", Transform3D(Basis(), Vector3(x_wp, 0.118, z_wp)),
				10, 0.045, 0.045, y_awn_bot - 0.228, Color(0.78, 0.80, 0.82), Color.WHITE, false)
			# Mid-height flared PVC socket coupling (măng-xông) at y = 1.55 + base cement collar on apron at y = 0.118
			b.prism("ong_pvc_xam", Transform3D(Basis(), Vector3(x_wp, 1.55, z_wp)),
				10, 0.052, 0.052, 0.09, Color(0.74, 0.77, 0.80), Color.WHITE, true)
			b.prism("xi_mang_xam", Transform3D(Basis(), Vector3(x_wp, 0.118, z_wp)),
				10, 0.068, 0.056, 0.032, Color(0.76, 0.70, 0.63), Color(0.94, 0.88, 0.80), true)
			for y_cw: float in [0.75, 1.85, 2.85]:
				_emit_round_pipe_clamp(b, "khung_thep_xam", x_wp, y_cw, z_wp, 0.045, +1.0, Color(0.52, 0.55, 0.60))


func _emit_round_pipe_seg(
	b: RefCounted,
	mat_name: String,
	p0: Vector3,
	p1: Vector3,
	radius: float,
	c_lo: Color,
	open_mouth_p1: bool = false
) -> void:
	var dv := p1 - p0
	var dl := dv.length()
	if dl < 0.015:
		return
	var dir := dv / dl
	var ref_v := Vector3.FORWARD if absf(dir.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var right := dir.cross(ref_v).normalized()
	var fwd := right.cross(dir).normalized()
	var pipe_basis := Basis(right, dir, fwd)
	var rev_basis := Basis(right, -dir, -fwd)

	# Cylindrical 10-sided pipe body + watertight bottom end cap + flared socket coupling collar at p0 joint!
	b.prism(mat_name, Transform3D(pipe_basis, p0), 10, radius, radius, dl, c_lo, Color.WHITE, true)
	b.prism(mat_name, Transform3D(rev_basis, p0 + dir * 0.004), 10, radius, radius, 0.004, c_lo, Color.WHITE, true)
	var col_len := minf(0.042, dl * 0.45)
	b.prism(mat_name, Transform3D(pipe_basis, p0), 10, radius * 1.18, radius * 1.18, col_len, c_lo, Color.WHITE, true)
	b.prism(mat_name, Transform3D(rev_basis, p0 + dir * 0.004), 10, radius * 1.18, radius * 1.18, 0.004, c_lo, Color.WHITE, true)
	if open_mouth_p1:
		b.prism("hoc_toi_sanh", Transform3D(pipe_basis, p1), 10, radius * 0.78, radius * 0.78, 0.003, Color.WHITE, Color.WHITE, true)


func _emit_round_pipe_clamp(
	b: RefCounted,
	strap_mat: String,
	x_p: float,
	y_c: float,
	z_p: float,
	radius: float,
	anchor_dir_x: float,
	c_lo: Color
) -> void:
	var r_cl := radius + 0.006
	b.prism(strap_mat, Transform3D(Basis(), Vector3(x_p, y_c - 0.012, z_p)), 10, r_cl, r_cl, 0.024, c_lo, Color.WHITE, true)
	b.prism(strap_mat, Transform3D(Basis(Vector3.RIGHT, PI), Vector3(x_p, y_c - 0.010, z_p)), 10, r_cl, r_cl, 0.002, c_lo, Color.WHITE, true)
	b.box(strap_mat, Transform3D(Basis(), Vector3(x_p + anchor_dir_x * (radius * 0.72), y_c, z_p)),
		Vector3(radius * 1.1, 0.020, 0.026), c_lo, Color.WHITE, true)
