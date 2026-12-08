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
@export var porch_awning_ext := 1.62:
	set(v):
		porch_awning_ext = clampf(v, 0.65, 2.2)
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
	mats["da_che_chan_tuong"] = Palette._amat(3, ["#4d4f52", "#606265", "#737578", "#86888a"], {"aux0": "#2e3033", "course": 5.5, "block_w": 11.5, "rough": 0.86, "spec": 0.18, "bump": 0.32})
	mats["gach_op_cam"] = Palette._smat(22, ["#a66040", "#bf7854", "#d4916c", "#cfc6b8"], {"course": 3.4, "rough": 0.74, "spec": 0.24, "bump": 0.24, "moss": 0.0})
	mats["tuong_kem"] = Palette._smat(11, ["#cfc9b4", "#dad4c0", "#e3decb", "#ece7d5"], {"rough": 0.85, "spec": 0.18, "bump": 0.018})
	mats["tuong_kem_sang"] = Palette._smat(11, ["#d4ceba", "#dfd9c6", "#e8e3d2", "#f2eee0"], {"rough": 0.84, "spec": 0.18, "bump": 0.015})
	mats["tuong_kem_dam"] = Palette._smat(11, ["#b5b0a0", "#c7c2b2", "#d8d3c4", "#e8e3d5"], {"rough": 0.85, "spec": 0.16, "bump": 0.03})
	mats["bac_granito_do"] = Palette._amat(1, ["#6b433d", "#84554d", "#9c685f", "#b27d73"], {"aux0": "#d6cabf", "aux1": "#a89b92", "aux2": "#452623", "chip_density": 0.32, "rough": 0.42, "spec": 0.46, "bump": 0.02})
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
	mats["cua_xanh_xam"] = Palette._smat(11, ["#4b555f", "#5b6671", "#6a7580", "#7a8590"], {"rough": 0.46, "spec": 0.42, "bump": 0.03})
	mats["ong_pvc_xam"] = Palette._smat(26, ["#5a6063", "#72787b", "#8b9295", "#a4abae"], {"rough": 0.40, "spec": 0.54, "bump": 0.015})
	mats["hoc_toi_sanh"] = Palette._smat(11, ["#262930", "#32363f", "#3f444f", "#4e5461"], {"rough": 0.94, "spec": 0.04, "bump": 0.005})
	mats["sat_xep_ma_kem"] = Palette._smat(20, ["#6d737c", "#8e959f", "#b3bac4", "#e4e9f0"], {"rough": 0.28, "spec": 0.82, "bump": 0.03})
	mats["sat_xep_dong_nau"] = Palette._smat(11, ["#322f24", "#423e30", "#544f3e", "#66604c"], {"rough": 0.46, "spec": 0.48, "bump": 0.04})

	# Góc 14, 16 & 17 (Loop 3) — Dedicated smooth granito, glazed 50cm ceramic, sloped non-grouted skirting & polished inox 304
	mats["gach_lat_hanh_lang"] = mats["gach_hanh_lang_kem"]
	mats["gach_hanh_lang_t1_xam"] = Palette._amat(2, ["#b8b7b0", "#c8c7c0", "#d6d5ce", "#e4e3dc"], {"aux0": "#b4b3ac", "course": 10.6, "rough": 0.36, "spec": 0.45, "bump": 0.012})
	mats["gach_vien_do_t1"] = Palette._amat(2, ["#7a3e36", "#83443c", "#8d4b42", "#965248"], {"aux0": "#663630", "course": 16.0, "rough": 0.42, "spec": 0.42, "bump": 0.015})
	mats["da_mai_xam_kem"] = Palette._amat(1, ["#b8b4aa", "#c3bfb5", "#cecac0", "#d8d4ca"], {"aux0": "#e2ded4", "aux1": "#9e9a90", "aux2": "#7c786e", "chip_density": 0.45, "rough": 0.48, "spec": 0.36, "bump": 0.02})
	mats["gach_len_cheo_thang"] = Palette._smat(11, ["#7a6352", "#947a66", "#ad927c", "#c6ad97"], {"rough": 0.44, "spec": 0.44, "bump": 0.02})
	mats["da_bac_do_hong"] = Palette._amat(1, ["#7c4640", "#9c5c52", "#b87468", "#d49082"], {"aux0": "#efe4d8", "aux1": "#bfa99e", "aux2": "#4a2220", "chip_density": 0.72, "rough": 0.38, "spec": 0.50, "bump": 0.025})
	mats["bantran_bong_den"] = Palette._smat(11, ["#c8c5bc", "#d8d5cc", "#e6e3da", "#f2efe6"], {"rough": 0.28, "spec": 0.52, "bump": 0.01, "emissive": 0.0, "emit_color": Color(1.0, 0.94, 0.80)})
	mats["nhua_pvc_trang"] = Palette._smat(11, ["#b4bcc8", "#cdd5df", "#e6ebf1", "#fcfdff"], {"rough": 0.28, "spec": 0.68, "bump": 0.015})

	# Góc 17 (Loop 4) — Weathered heritage strata: aged cam-brick, granite granito, aged teak & glowing skylight apertures
	mats["da_mai_vang"] = Palette._amat(1, ["#967a46", "#ab8f58", "#c0a46a", "#d4b87c"], {"aux0": "#e6d8b8", "aux1": "#856b3c", "aux2": "#5c4824", "chip_density": 0.36, "rough": 0.44, "spec": 0.42, "bump": 0.02})
	mats["gam_sanh_ram"] = Palette._smat(11, ["#9da0a2", "#aaadaf", "#b6b9ba", "#c2c4c4"], {"rough": 0.86, "spec": 0.12, "bump": 0.01})
	mats["vien_gam_do_nau"] = Palette._smat(11, ["#4a2a26", "#55302c", "#603732", "#6b3d37"], {"rough": 0.76, "spec": 0.20, "bump": 0.02})
	mats["diem_mai_reu"] = Palette._smat(22, ["#2d2e2d", "#583b36", "#8c5c52", "#b57f73"], {"course": 2.4, "rough": 0.88, "spec": 0.12, "bump": 0.14, "moss": 0.48})
	mats["nep_vua_xam_moc"] = Palette._smat(11, ["#585a57", "#6e706c", "#848681", "#9a9c96"], {"rough": 0.86, "spec": 0.12, "bump": 0.03})
	mats["be_voi_trang_xam_cu"] = Palette._smat(22, ["#5e605e", "#858883", "#abaeaa", "#cfd2cc"], {"course": 1.8, "rough": 0.90, "spec": 0.10, "bump": 0.12, "moss": 0.35})
	mats["reu_chan_be_den"] = Palette._smat(11, ["#1e211e", "#262926", "#333733", "#434742"], {"rough": 0.94, "spec": 0.06, "bump": 0.08})
	mats["gach_cu_vang_xam"] = Palette._amat(3, ["#6e604c", "#86765f", "#9e8d73", "#b5a388"], {"aux0": "#6e6d68", "course": 3.4, "block_w": 7.4, "rough": 0.88, "spec": 0.12, "bump": 0.28})
	mats["gach_cu_reu_den"] = Palette._amat(3, ["#2f332f", "#40433e", "#51524b", "#626058"], {"aux0": "#3d403b", "course": 3.4, "block_w": 7.4, "rough": 0.90, "spec": 0.10, "bump": 0.30})
	mats["vua_xi_mang_cu"] = Palette._cmat(["#7c7e7b", "#929490", "#a8aaa5", "#bec0ba"], {"joint_step": 0.0, "agg_strength": 0.04, "rough": 0.86, "spec": 0.12, "bump": 0.10})
	mats["mu_vua_be_xam"] = Palette._cmat(["#8c8e8a", "#9b9d98", "#aaaca6", "#b8bab4"], {"joint_step": 0.0, "agg_strength": 0.04, "rough": 0.84, "spec": 0.14, "bump": 0.10})
	mats["go_ban_hoc_vecni"] = Palette._smat(11, ["#6b441a", "#825523", "#98672c", "#ad7935"], {"rough": 0.46, "spec": 0.44, "bump": 0.04})
	mats["mai_bang_tin_nau_do"] = Palette._smat(11, ["#422019", "#5a2e25", "#703b30", "#86493c"], {"rough": 0.56, "spec": 0.32, "bump": 0.03})
	mats["cua_phong_sam"] = Palette._smat(11, ["#2b2725", "#383330", "#47403c", "#574f4a"], {"rough": 0.54, "spec": 0.32, "bump": 0.03})
	mats["o_thoang_xuyen_sang"] = Palette._smat(11, ["#d8e0e8", "#e6edf4", "#f2f6fa", "#fcfdff"], {"rough": 0.30, "spec": 0.20, "bump": 0.005, "emissive": 0.52, "emit_color": Color(0.93, 0.96, 1.0)})

	# Safe fallbacks for shared palette keys
	if not mats.has("co_bon_cay"):
		mats["co_bon_cay"] = mats.get("co_xanh", Palette._smat(11, ["#2b4a26", "#3d6634", "#538546", "#6ea35c"], {"rough": 0.92, "spec": 0.08}))
	if not mats.has("bo_via_da"):
		mats["bo_via_da"] = mats.get("xi_mang_xam", mats["da_che_chan_tuong"])
	if not mats.has("bang_cong_xanh"):
		mats["bang_cong_xanh"] = Palette._smat(11, ["#133b78", "#1b4f9c", "#2566c2", "#387ee0"], {"rough": 0.36, "spec": 0.54})
	if not mats.has("hang_rao_sat"):
		mats["hang_rao_sat"] = mats["hoc_toi_sanh"]
	if not mats.has("xi_mang_xam"):
		mats["xi_mang_xam"] = mats["vua_xi_mang_cu"]
	if not mats.has("gach_len_tuong"):
		mats["gach_len_tuong"] = mats["gach_len_cheo_thang"]
	if not mats.has("cot_trang"):
		mats["cot_trang"] = mats["bien_nen_trang"]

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
	var mid_open_bay := 3
	var z_stair_n: float = z_cols[1]
	var z_stair_s: float = z_cols[n_bays - 1]

	# Stairwell mouth clear-span limits (0 fake steps, 0 pink lobby mats!)
	var z_nsw_lo: float = z_cols[1] + 0.20 # -10.20
	var z_nsw_hi: float = z_cols[2] - 0.20 # -6.75
	var z_ssw_lo: float = z_cols[n_bays - 1] + 0.20 # +10.65
	var z_ssw_hi: float = z_cols[n_bays] - 0.20 # +14.10

	# West Floor-1 central folding-gate alcove coordinates (Góc 15)
	var z_wgate_center: float = (z_cols[mid_open_bay] + z_cols[mid_open_bay + 1]) * 0.5
	var wgate_half := 1.48
	var z_wgate_a := z_wgate_center - wgate_half
	var z_wgate_b := z_wgate_center + wgate_half
	var x_alcove_back := x_wall_w + 0.85 # -3.75
	var y_wgate_sill := 0.245

	var y0 := plinth_height # 0.45
	var y_top := y0 + float(floors) * floor_height

	var c_ao_base := Color(0.74, 0.74, 0.73)
	var c_ao_mid := Color(0.88, 0.88, 0.91)
	var c_hi := Color(0.99, 0.98, 0.97)
	var c_roof_lo := Color(0.86, 0.82, 0.84)
	var c_roof_hi := Color(1.0, 0.98, 0.96)

	var body_l := z_wall_s - z_wall_n
	var mid_z_len := z_ssw_lo - z_nsw_hi
	var f1_tile_t := 0.04
	var y_plinth_top := y0 - f1_tile_t # 0.41
	var stair_well_depth := 3.85
	var x_sw_back := x_part - stair_well_depth # -1.65
	var gable_wall_t := 0.34
	var brick_x1 := x_part - 0.68 # +1.52
	var total_wall_h := float(floors) * floor_height # 10.20

	# -------------------------------------------------------------------------
	# 1. PLINTH FOUNDATION, FLOOR-1 PAVING, PLANTERS & ENTRANCE STEPS
	# -------------------------------------------------------------------------
	var west_n_len := z_wgate_a - z_wall_n
	var west_s_len := z_wall_s - z_wgate_b
	b.boxp("tuong_kem_dam", Vector3((x_alcove_back + x_col_e - 0.04) * 0.5, y_plinth_top * 0.5, 0.0),
		Vector3((x_col_e - 0.04) - x_alcove_back, y_plinth_top, body_l - 0.14), c_ao_base, c_hi)
	if west_n_len > 0.1:
		b.boxp("tuong_kem_dam", Vector3((x_wall_w + x_alcove_back) * 0.5, y_plinth_top * 0.5, (z_wall_n + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - x_wall_w, y_plinth_top, west_n_len), c_ao_base, c_hi)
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

	# East colonnade plinth under benches: 100% "da_che_chan_tuong" full height (0 gach_op_cam!), split cleanly around pedestals
	for seg_e: Array in [
		[z_wall_n + 0.04, z_cols[1] - 0.21],
		[z_cols[2] + 0.21, z_cols[n_bays - 1] - 1.15]
	]:
		var ze_a: float = seg_e[0]
		var ze_b: float = seg_e[1]
		if ze_b > ze_a + 0.08:
			var ze_c := (ze_a + ze_b) * 0.5
			var ze_l := ze_b - ze_a
			b.boxp("da_che_chan_tuong", Vector3(x_col_e - 0.045, (0.028 + y_plinth_top) * 0.5, ze_c),
				Vector3(0.12, y_plinth_top - 0.028, ze_l), Color(0.88, 0.88, 0.90), Color.WHITE)
			b.box("da_che_chan_tuong", Transform3D(Basis(), Vector3(x_col_e - 0.045, 0.014, ze_c)),
				Vector3(0.12, 0.028, ze_l), Color(0.84, 0.84, 0.86), Color.WHITE, true)

	# Slim aged-mortar bench ledge ("vua_xi_mang_cu") on the two long non-step bay runs (bi = 0 and bi = 2..5)
	for seg_l: Array in [[z_wall_n + 0.04, z_cols[1] - 0.21], [z_cols[2] + 0.21, z_cols[n_bays - 1] - 1.15]]:
		var zl_a: float = seg_l[0]
		var zl_b: float = seg_l[1]
		if zl_b > zl_a + 0.10:
			b.box("vua_xi_mang_cu", Transform3D(Basis(), Vector3(x_col_e - 0.045, (0.395 + 0.435) * 0.5, (zl_a + zl_b) * 0.5)),
				Vector3(0.14, 0.040, zl_b - zl_a), Color(0.92, 0.92, 0.92), Color.WHITE, true)

	# Floor-1 classroom interior warm cream granito tiles ("gach_hanh_lang_kem", y = 0.41 .. 0.45)
	var tile_y := y0 - f1_tile_t * 0.5
	var c_tile_lo := Color(0.92, 0.91, 0.90)
	# (a) bi = 0 full North classroom
	b.boxp("gach_hanh_lang_kem", Vector3((x_wall_w + 0.02 + x_part) * 0.5, tile_y, (z_wall_n + 0.02 + z_nsw_lo) * 0.5),
		Vector3(x_part - (x_wall_w + 0.02), f1_tile_t, z_nsw_lo - (z_wall_n + 0.02)), c_tile_lo, Color.WHITE)
	# (b) 4 central classrooms, centred exactly on (z_nsw_hi + z_ssw_lo) * 0.5
	b.boxp("gach_hanh_lang_kem", Vector3((x_alcove_back + x_part) * 0.5, tile_y, (z_nsw_hi + z_ssw_lo) * 0.5),
		Vector3(x_part - x_alcove_back, f1_tile_t, z_ssw_lo - z_nsw_hi), c_tile_lo, Color.WHITE)
	# (c) West strips behind the bi = 1 and bi = 6 stairwells (x_alcove_back .. x_sw_back)
	if x_sw_back > x_alcove_back + 0.05:
		b.boxp("gach_hanh_lang_kem", Vector3((x_alcove_back + x_sw_back) * 0.5, tile_y, (z_nsw_lo + z_nsw_hi) * 0.5),
			Vector3(x_sw_back - x_alcove_back, f1_tile_t, z_nsw_hi - z_nsw_lo), c_tile_lo, Color.WHITE)
		b.boxp("gach_hanh_lang_kem", Vector3((x_alcove_back + x_sw_back) * 0.5, tile_y, (z_ssw_lo + z_wall_s - 0.02) * 0.5),
			Vector3(x_sw_back - x_alcove_back, f1_tile_t, (z_wall_s - 0.02) - z_ssw_lo), c_tile_lo, Color.WHITE)
	# (d) South under-gable strip (z_ssw_hi .. z_wall_s - 0.01)
	b.boxp("gach_hanh_lang_kem", Vector3((x_sw_back + x_part) * 0.5, tile_y, (z_ssw_hi + z_wall_s - 0.01) * 0.5),
		Vector3(x_part - x_sw_back, f1_tile_t, (z_wall_s - 0.01) - z_ssw_hi), c_tile_lo, Color.WHITE)
	# (e) West alcove flanks
	if west_n_len > 0.1:
		b.boxp("gach_hanh_lang_kem", Vector3((x_wall_w + 0.02 + x_alcove_back) * 0.5, tile_y, (z_wall_n + 0.02 + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - (x_wall_w + 0.02), f1_tile_t, west_n_len - 0.02), c_tile_lo, Color.WHITE)
	if west_s_len > 0.1:
		b.boxp("gach_hanh_lang_kem", Vector3((x_wall_w + 0.02 + x_alcove_back) * 0.5, tile_y, (z_wgate_b + z_wall_s - 0.02) * 0.5),
			Vector3(x_alcove_back - (x_wall_w + 0.02), f1_tile_t, west_s_len - 0.02), c_tile_lo, Color.WHITE)

	# East F1 corridor & porches (y = 0.41 .. 0.45, 0% overlap), warm grey-cream 48cm tiles with slim 0.075m terracotta-red border strip
	var z_f1_a: float = z_wall_n + 0.02
	var z_f1_b: float = z_wall_s - 0.02
	var x_strip_a: float = x_part
	var x_strip_b: float = x_col_cx - col_size * 0.5 - 0.075
	var x_strip_c: float = x_col_cx - col_size * 0.5
	var x_strip_d: float = x_col_e - 0.26
	var x_strip_e: float = x_col_e + 0.02
	var c_f1_lo := Color(0.93, 0.93, 0.93)
	# (1) Continuous inner corridor field
	b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_strip_a + x_strip_b) * 0.5, tile_y, (z_f1_a + z_f1_b) * 0.5)),
		Vector3(x_strip_b - x_strip_a, f1_tile_t, z_f1_b - z_f1_a), c_f1_lo, Color.WHITE, true)
	# (2) Slim 0.075m outer border: terracotta red on bi = 0 and bi = 2..5, plain grey across the bi = 1 / bi = 6 stairwell mouths
	for seg_r: Array in [[z_f1_a, z_cols[1] - col_size * 0.5], [z_cols[2] + col_size * 0.5, z_cols[n_bays - 1] - col_size * 0.5]]:
		var zr_a: float = seg_r[0]
		var zr_b: float = seg_r[1]
		if zr_b > zr_a + 0.05:
			b.box("gach_vien_do_t1", Transform3D(Basis(), Vector3((x_strip_b + x_strip_c) * 0.5, tile_y, (zr_a + zr_b) * 0.5)),
				Vector3(x_strip_c - x_strip_b, f1_tile_t, zr_b - zr_a), Color(0.92, 0.92, 0.92), Color.WHITE, true)
	for seg_m: Array in [[z_cols[1] - col_size * 0.5, z_cols[2] + col_size * 0.5], [z_cols[n_bays - 1] - col_size * 0.5, z_f1_b]]:
		var zm_a: float = seg_m[0]
		var zm_b: float = seg_m[1]
		if zm_b > zm_a + 0.05:
			b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_strip_b + x_strip_c) * 0.5, tile_y, (zm_a + zm_b) * 0.5)),
				Vector3(x_strip_c - x_strip_b, f1_tile_t, zm_b - zm_a), c_f1_lo, Color.WHITE, true)
	# (3) Continuous outer porch field up to the bullnose edge trim
	b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_strip_c + x_strip_d) * 0.5, tile_y, (z_f1_a + z_f1_b) * 0.5)),
		Vector3(x_strip_d - x_strip_c, f1_tile_t, z_f1_b - z_f1_a), c_f1_lo, Color.WHITE, true)
	# (4) Bullnose edge band with 2 genuine step notches cut out
	for seg_n: Array in [
		[z_f1_a, z_cols[1] + 0.21],
		[z_cols[2] - 0.21, z_cols[n_bays - 1] + 0.21],
		[z_cols[n_bays] - 0.19, z_f1_b]
	]:
		var zn_a: float = seg_n[0]
		var zn_b: float = seg_n[1]
		if zn_b > zn_a + 0.05:
			b.box("gach_hanh_lang_t1_xam", Transform3D(Basis(), Vector3((x_strip_d + x_strip_e) * 0.5, tile_y, (zn_a + zn_b) * 0.5)),
				Vector3(x_strip_e - x_strip_d, f1_tile_t, zn_b - zn_a), c_f1_lo, Color.WHITE, true)

	# Continuous East concrete apron reaching flush to the East drain strip
	b.boxp("xi_mang_xam", Vector3(((x_col_e - 0.02) + (x_col_e + 0.50)) * 0.5, 0.013, 0.0),
		Vector3(0.52, 0.026, total_length), c_ao_mid, c_hi)
	_build_east_drain_strip(b, x_col_e + 0.50, -hl + 0.05, hl - 0.05)

	# Gable-foot hollow brick planters, column pedestals & 2-way porch steps (Góc 14 & Góc 17)
	_build_gable_planters_and_porch_steps(
		b,
		x_wall_w,
		x_gable_pil_e,
		x_col_cx,
		x_col_e,
		col_size,
		z_wall_s,
		z_cols,
		y0
	)

	# West rear perimeter concrete apron (0.65m), sealed-end perforated drain slabs ('tam_dan_muong') & 2 U-shaped brick planters (Góc 14 & 15)
	_build_west_rear_apron_and_drain(b, x_wall_w, z_wall_n - 0.12, z_wall_s + 0.12, z_wall_s)
	_build_west_brick_planters(b, x_wall_w)

	# -------------------------------------------------------------------------
	# 2. CLASSROOM BLOCK CORE (WITH WEST GATE ALCOVE), STAIRWELL SHAFTS & SLABS
	# -------------------------------------------------------------------------
	var room_w := x_part - x_wall_w
	var room_cx := (x_wall_w + x_part) * 0.5
	var c_wall_lo := Color(0.85, 0.85, 0.84)

	# (a) bi = 0 full North room block [x_wall_w .. x_part] x [y0 .. y_top] x [z_wall_n .. z_nsw_lo]
	b.boxp("tuong_kem", Vector3(room_cx, y0 + total_wall_h * 0.5, (z_wall_n + z_nsw_lo) * 0.5),
		Vector3(room_w, total_wall_h, z_nsw_lo - z_wall_n), c_wall_lo, c_hi)

	# (b) bi = 1 West backing block [x_wall_w .. x_sw_back] x [z_nsw_lo .. z_nsw_hi]
	if x_sw_back > x_wall_w + 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_sw_back) * 0.5, y0 + total_wall_h * 0.5, (z_nsw_lo + z_nsw_hi) * 0.5),
			Vector3(x_sw_back - x_wall_w, total_wall_h, z_nsw_hi - z_nsw_lo), c_wall_lo, c_hi)

	# (c) bi = 2..5 central core [z_nsw_hi .. z_ssw_lo] — Floor 1 split around the West folding-gate alcove
	var y_f1_top := y0 + floor_height
	var y_wgate_top := y0 + 2.18 # 2.63
	b.boxp("tuong_kem", Vector3((x_alcove_back + x_part) * 0.5, y0 + floor_height * 0.5, (z_nsw_hi + z_ssw_lo) * 0.5),
		Vector3(x_part - x_alcove_back, floor_height, z_ssw_lo - z_nsw_hi), c_wall_lo, c_hi)
	var alc_n_len := z_wgate_a - z_nsw_hi
	if alc_n_len > 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_alcove_back) * 0.5, y0 + floor_height * 0.5, (z_nsw_hi + z_wgate_a) * 0.5),
			Vector3(x_alcove_back - x_wall_w, floor_height, alc_n_len), c_wall_lo, c_hi)
	var alc_s_len := z_ssw_lo - z_wgate_b
	if alc_s_len > 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_alcove_back) * 0.5, y0 + floor_height * 0.5, (z_wgate_b + z_ssw_lo) * 0.5),
			Vector3(x_alcove_back - x_wall_w, floor_height, alc_s_len), c_wall_lo, c_hi)
	b.box("tuong_kem", Transform3D(Basis(), Vector3((x_wall_w + x_alcove_back) * 0.5, (y_wgate_top + y_f1_top) * 0.5, z_wgate_center)),
		Vector3(x_alcove_back - x_wall_w, y_f1_top - y_wgate_top, z_wgate_b - z_wgate_a), c_wall_lo, c_hi, true)

	# Lower alcove cheek plaster liners sealing the jamb bases (Góc 15 Action 2!)
	for z_chk_w: float in [z_wgate_a - 0.015, z_wgate_b + 0.015]:
		b.boxp("tuong_kem", Vector3((x_wall_w + (x_wall_w + 0.28)) * 0.5, (0.118 + 0.46) * 0.5, z_chk_w),
			Vector3(0.28, 0.46 - 0.118, 0.03), c_wall_lo, c_hi)

	# Floors 2 & 3 uninterrupted central classroom core
	if floors > 1:
		var upper_h := float(floors - 1) * floor_height
		b.boxp("tuong_kem", Vector3(room_cx, y_f1_top + upper_h * 0.5, (z_nsw_hi + z_ssw_lo) * 0.5),
			Vector3(room_w, upper_h, z_ssw_lo - z_nsw_hi), c_wall_lo, c_hi)

	# West central gate recessed dark lobby backdrop, dark sill block, warm red-orange cement threshold & 24-cell gate (Góc 15 Action 2!)
	var x_alcove_face := x_wall_w + 0.34 # -4.26
	b.box("hoc_toi_sanh", Transform3D(Basis(), Vector3((x_alcove_face + x_alcove_back) * 0.5, (0.24 + y_wgate_top - 0.01) * 0.5, z_wgate_center)),
		Vector3(x_alcove_back - x_alcove_face, (y_wgate_top - 0.01) - 0.24, (z_wgate_b - z_wgate_a) - 0.02), Color(0.95, 0.95, 1.0), Color.WHITE, true)
	b.boxp("bo_via_da", Vector3((x_wall_w + 0.28 + x_alcove_face) * 0.5, (0.24 + y0) * 0.5, z_wgate_center),
		Vector3(x_alcove_face - (x_wall_w + 0.28), y0 - 0.24, (z_wgate_b - z_wgate_a) - 0.02), Color(0.26, 0.26, 0.29), Color(0.36, 0.36, 0.40))
	b.boxp("them_cua_do_cam", Vector3(((x_wall_w - 0.12) + (x_wall_w + 0.28)) * 0.5, (0.118 + y_wgate_sill) * 0.5, z_wgate_center),
		Vector3(0.40, y_wgate_sill - 0.118, z_wgate_b - z_wgate_a), Color(0.82, 0.76, 0.72), Color.WHITE)
	b.box("them_cua_do_cam", Transform3D(Basis(), Vector3(((x_wall_w - 0.132) + (x_wall_w + 0.22)) * 0.5, y_wgate_sill - 0.014, z_wgate_center)),
		Vector3(0.352, 0.028, z_wgate_b - z_wgate_a), Color(0.88, 0.82, 0.78), Color.WHITE, true)
	_add_west_central_gate(b, x_wall_w + 0.18, y_wgate_sill, y_wgate_top, z_wgate_a, z_wgate_b)

	# (d) bi = 6 West backing block + South gable wall
	if x_sw_back > x_wall_w + 0.05:
		b.boxp("tuong_kem", Vector3((x_wall_w + x_sw_back) * 0.5, y0 + total_wall_h * 0.5, (z_ssw_lo + z_wall_s) * 0.5),
			Vector3(x_sw_back - x_wall_w, total_wall_h, z_wall_s - z_ssw_lo), c_wall_lo, c_hi)
	if brick_x1 > x_sw_back + 0.05:
		b.boxp("tuong_kem", Vector3((x_sw_back + brick_x1) * 0.5, y0 + total_wall_h * 0.5, (z_ssw_hi + z_wall_s) * 0.5),
			Vector3(brick_x1 - x_sw_back, total_wall_h, z_wall_s - z_ssw_hi), c_wall_lo, c_hi)

	# Stairwell mouth jamb pilasters [x_part .. x_gable_pil_e] + "gach_len_tuong" base skirtings at the 4 column lines (Góc 14 & Góc 17!)
	for idx_p: int in [1, 2, n_bays - 1, n_bays]:
		var z_j: float = z_cols[idx_p]
		b.boxp("tuong_kem_sang", Vector3((x_part + x_gable_pil_e) * 0.5, y0 + total_wall_h * 0.5, z_j),
			Vector3(x_gable_pil_e - x_part, total_wall_h, col_size), Color(0.90, 0.89, 0.88), c_hi)
		b.boxp("gach_len_tuong", Vector3(x_gable_pil_e + 0.012, y0 + 0.07, z_j),
			Vector3(0.024, 0.14, col_size - 0.02), Color(0.88, 0.86, 0.84), Color.WHITE)

	# Floor slabs, bright white underside ceilings, non-overlapping corridor tiles & deep coffer AO beams (Góc 16 Action 4)
	var slab_t := 0.16
	var tile_t := 0.03
	var c_ceil_lo := Color(0.92, 0.91, 0.89)
	var c_ceil_hi := Color(0.99, 0.98, 0.96)
	var c_beam_lo := Color(0.76, 0.79, 0.85)
	var c_beam_hi := Color(0.99, 0.99, 0.98)
	var east_beam_w := col_size - 0.04
	var deck_x1 := x_col_e - 0.02
	var soffit_x1 := x_col_cx - east_beam_w * 0.5

	for f: int in range(1, floors + 1):
		var yf := y0 + float(f) * floor_height
		if f < floors:
			b.box("cot_trang", Transform3D(Basis(), Vector3((x_part - 0.08 + soffit_x1) * 0.5, yf - tile_t - slab_t * 0.5, 0.0)),
				Vector3(soffit_x1 - (x_part - 0.08), slab_t, body_l - 0.04), c_ceil_lo, c_ceil_hi, true)
			# F2/F3 corridor warm cream granito tiles across the full glazed corridor span
			b.boxp("gach_hanh_lang_kem", Vector3((x_part + x_col_cx) * 0.5, yf - tile_t * 0.5, (z_wall_n + 0.03 + z_wall_s - 0.03) * 0.5),
				Vector3(x_col_cx - x_part, tile_t, (z_wall_s - 0.03) - (z_wall_n + 0.03)), c_tile_lo, Color.WHITE)
			b.boxp("cot_trang", Vector3((x_col_cx + deck_x1) * 0.5, yf - tile_t * 0.5, 0.0),
				Vector3(deck_x1 - x_col_cx, tile_t, body_l - 0.06), c_ao_mid, c_hi)
		else:
			b.box("cot_trang", Transform3D(Basis(), Vector3((x_wall_w + soffit_x1) * 0.5, yf - 0.095, 0.0)),
				Vector3(soffit_x1 - x_wall_w, 0.19, body_l), c_ceil_lo, c_ceil_hi, true)

		# Longitudinal East colonnade beam (spans yf - 0.43 .. yf - 0.03 -> 0 overlap with the tile_t layer!)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, yf - tile_t - 0.20, 0.0)),
			Vector3(east_beam_w, 0.40, body_l - 0.04), c_beam_lo, c_beam_hi, true)

		# Wall-side longitudinal coffer beams on classroom bays only (bi in [0, 2, 3, 4, 5])
		for bi_c: int in [0, 2, 3, 4, 5]:
			if bi_c + 1 >= z_cols.size():
				continue
			var zw_a: float = z_cols[bi_c] + 0.15
			var zw_b: float = z_cols[bi_c + 1] - 0.15
			if zw_b > zw_a + 0.1:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_part + 0.05, yf - 0.31, (zw_a + zw_b) * 0.5)),
					Vector3(0.10, 0.24, zw_b - zw_a), c_beam_lo, c_beam_hi, true)

		# West horizontal floor band in soft cream 'tuong_kem_sang' (blends naturally on the West facade, Góc 15 Action 5!)
		b.boxp("tuong_kem_sang", Vector3(x_wall_w - 0.020, yf - 0.095, 0.0),
			Vector3(0.04, 0.22, body_l + 0.02), Color(0.88, 0.87, 0.85), c_hi)

		# Stairwell partition beams along x = x_part across the bi = 1 and bi = 6 mouths (bottom at yf - 0.43)
		for bi_p: int in [1, 6]:
			if bi_p + 1 >= z_cols.size():
				continue
			var z_st_a: float = z_cols[bi_p] + col_size * 0.5
			var z_st_b: float = z_cols[bi_p + 1] - col_size * 0.5
			if z_st_b > z_st_a + 0.1:
				b.box("cot_trang", Transform3D(Basis(), Vector3(x_part + 0.04, yf - 0.31, (z_st_a + z_st_b) * 0.5)),
					Vector3(0.22, 0.24, z_st_b - z_st_a), c_beam_lo, c_beam_hi, true)

		# Deep white transverse concrete beams clamped cleanly outside the stairwell pilasters (Góc 16 Action 4!)
		for idx_b: int in z_cols.size():
			var zc: float = z_cols[idx_b]
			var xb_0 := (x_gable_pil_e + 0.005) if (idx_b == 1 or idx_b == 2 or idx_b >= z_cols.size() - 2) else (x_part + 0.07)
			if soffit_x1 > xb_0 + 0.05:
				b.box("cot_trang", Transform3D(Basis(), Vector3((xb_0 + soffit_x1) * 0.5, yf - 0.31, zc)),
					Vector3(soffit_x1 - xb_0, 0.24, 0.30), c_beam_lo, c_beam_hi, true)

	# 3D Globe ceiling lamps ('bantran_bong_den') with surface electrical conduit on all 3 floors (visible even on Floor 1, Góc 16 Action 4!)
	# F1 outdoor stairwell porch bays (bi = 1 and bi = n_bays - 1) stay clean ivory-grey: no daytime ceiling globes under p07/p08.
	for f: int in floors:
		var y_soffit: float = y0 + float(f + 1) * floor_height - 0.19
		var x_lamp: float = (x_part + x_col_cx) * 0.5
		for bi: int in n_bays:
			if f == 0 and (bi == 1 or bi == n_bays - 1):
				continue
			var z_lamp: float = (z_cols[bi] + z_cols[bi + 1]) * 0.5
			_add_corridor_ceiling_lamp(b, x_lamp, y_soffit, z_lamp, bi >= 1 and bi <= n_bays - 2)

	# -------------------------------------------------------------------------
	# 3. EAST OPEN COLONNADE, GATES, GOLDEN BENCHES, INOX RAILINGS & STAIRWELLS
	# -------------------------------------------------------------------------
	var y_awn_bot := y0 + floor_height - 0.57 # 3.28
	var y_awn_std_top := y0 + floor_height + 0.07 # 3.92
	var upper_pil_h := y_top - y_awn_std_top

	for idx: int in z_cols.size():
		var zc: float = z_cols[idx]
		# Warm pale-cream colonnade columns (p07/p08/p09 family) — no cold white stubs
		b.boxp("tuong_kem_sang", Vector3(x_col_cx, y0 + total_wall_h * 0.5, zc),
			Vector3(col_size, total_wall_h, col_size), Color(0.93, 0.91, 0.86), c_hi)
		# Subtle base plinth collar at Floor 1
		b.box("tuong_kem_sang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.06, zc)),
			Vector3(col_size + 0.024, 0.12, col_size + 0.024), Color(0.88, 0.86, 0.81), c_hi, true)
		# Wall pilasters only on the four structural lines that carry the corridor
		if idx in [0, 3, 4, 5]:
			b.boxp("tuong_kem_sang", Vector3(x_part + 0.035, y0 + total_wall_h * 0.5, zc),
				Vector3(0.07, total_wall_h, 0.30), Color(0.92, 0.90, 0.85), c_hi)
		# West upper-floor pilasters, bottom = true so no bright stub shows above the seno
		if upper_pil_h > 0.2:
			b.box("tuong_kem_sang", Transform3D(Basis(), Vector3(x_wall_w - 0.0225, y_awn_std_top + upper_pil_h * 0.5, zc)),
				Vector3(0.045, upper_pil_h, 0.30), Color(0.90, 0.89, 0.86), c_hi, true)

	# Lowered F1 folding iron gates flush with the 0.72m gable pilaster, head at 3.04
	var x_gate := x_gable_pil_e
	var y_f1_beam_bot := 3.04
	var y_spand_top := y_awn_bot + 0.40 # 3.68
	var spand_x0 := x_part - 0.06
	var spand_x1 := x_gable_pil_e + 0.01
	for bi: int in [1, n_bays - 1]:
		if bi + 1 >= z_cols.size():
			continue
		var g_za: float = z_cols[bi] + col_size * 0.5
		var g_zb: float = z_cols[bi + 1] - col_size * 0.5
		if g_zb - g_za <= 0.2:
			continue
		_add_folding_iron_gate(b, x_gate, y0, y_f1_beam_bot, g_za, g_zb, "sat_xep_dong_nau")
		# Spandrel beam ONLY across this stairwell gate bay (never hides PHÒNG 101..104 signs)
		b.box("tuong_kem_sang", Transform3D(Basis(), Vector3((spand_x0 + spand_x1) * 0.5, (y_f1_beam_bot + y_spand_top) * 0.5, (g_za + g_zb) * 0.5)),
			Vector3(spand_x1 - spand_x0, y_spand_top - y_f1_beam_bot, g_zb - g_za),
			Color(0.91, 0.89, 0.85), c_hi, true)

	# Upper transom tie-bars under the Floor-2 and Floor-3 beams
	for f: int in range(1, floors):
		var yf_ceil := y0 + float(f + 1) * floor_height
		var y_transom := yf_ceil - 0.62
		for bi: int in n_bays:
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

	# Floor-1 corridor benches: continuous across bi = 2..5 plus the North gable room bay bi = 0
	for bi: int in [0, 2, 3, 4, 5]:
		if bi + 1 >= z_cols.size():
			continue
		var za: float = z_cols[bi] + col_size * 0.5 + 0.012
		var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.012
		var span := zb - za
		if span <= 0.3:
			continue
		var zm := (za + zb) * 0.5
		b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.04, zm),
			Vector3(0.26, 0.08, span), Color(0.76, 0.79, 0.84), Color(0.95, 0.96, 0.98))
		for z_end: float in [za + 0.05, zb - 0.05]:
			b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.215, z_end),
				Vector3(0.22, 0.27, 0.10), Color(0.68, 0.71, 0.78), Color(0.92, 0.93, 0.97))
		var n_piers := 5
		for pi: int in n_piers:
			var zp := lerpf(za + 0.56, zb - 0.56, float(pi) / float(n_piers - 1))
			b.boxp("cot_trang", Vector3(x_col_cx, y0 + 0.215, zp),
				Vector3(0.22, 0.27, 0.17), Color(0.68, 0.71, 0.78), Color(0.92, 0.93, 0.97))
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.370, zm)),
			Vector3(0.25, 0.040, span), Color(0.74, 0.77, 0.83), Color(0.95, 0.96, 0.98), true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.399, zm)),
			Vector3(0.32, 0.018, span), Color(0.90, 0.88, 0.83), Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_col_cx, y0 + 0.437, zm)),
			Vector3(0.40, 0.058, span), Color(0.90, 0.88, 0.83), Color.WHITE, true)

	# Floors 2 & 3 cylindrical inox railings on capped white concrete parapets
	for f: int in range(1, floors):
		var yf := y0 + float(f) * floor_height
		for bi: int in n_bays:
			var za: float = z_cols[bi] + col_size * 0.5 + 0.012
			var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.012
			if zb - za <= 0.2:
				continue
			_add_corridor_railing_z(b, x_col_cx, yf, za, zb)
		_add_corridor_railing_x(b, z_col_n, yf, x_gable_pil_e, x_col_cx - col_size * 0.5 - 0.012)
		_add_corridor_railing_x(b, z_col_s, yf, x_gable_pil_e, x_col_cx - col_size * 0.5 - 0.012)

	# Two-tone terrazzo U-switchback stairwells, North and South
	_build_stairwell(b, x_sw_back, x_part, z_nsw_lo, z_nsw_hi, y0, floors, floor_height, true)
	_build_stairwell(b, x_sw_back, x_part, z_ssw_lo, z_ssw_hi, y0, floors, floor_height, false)

	# -------------------------------------------------------------------------
	# 4. EAST CLASSROOM DOORS ('PHÒNG 101..305' 3D SIGNS), TWIN BARRED WINDOWS & SKIRTING
	# -------------------------------------------------------------------------
	for f: int in floors:
		var yf := y0 + float(f) * floor_height
		_add_north_gable_room_openings(b, x_part, yf, z_cols[0] + col_size * 0.5, z_cols[1] - col_size * 0.5, f + 1)
		for bi: int in [2, 3, 4, 5]:
			if bi + 1 >= z_cols.size():
				continue
			var z_pil_a: float = z_cols[bi] + col_size * 0.5
			var z_pil_b: float = z_cols[bi + 1] - col_size * 0.5
			var za := z_pil_a + 0.14
			var zb := z_pil_b - 0.14
			if zb - za < 1.8:
				continue
			var door_w := 1.16
			var ft_d := 0.075
			var z_door: float
			var win_zone_a: float
			var win_zone_b: float
			if bi == 5:
				# South-end door hard against z_cols[6], windows to the North
				z_door = zb - door_w * 0.5 - 0.08
				win_zone_a = za + 0.04
				win_zone_b = z_door - door_w * 0.5 - 0.22
			else:
				z_door = za + door_w * 0.5 + 0.08
				win_zone_a = z_door + door_w * 0.5 + 0.22
				win_zone_b = zb - 0.04
			_add_east_door(b, x_part, yf, z_door, door_w, 1.96, f + 1, bi - 1)

			var win_gap := 0.20
			if win_zone_b - win_zone_a > win_gap + 1.44:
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

	# Static South props: stacked desks and the corridor notice cabinet
	_build_stacked_wooden_desks(b, Vector3(2.72, y0, 12.35))
	_build_corridor_notice_cabinet(b, Vector3(2.75, y0, 8.80))

	# -------------------------------------------------------------------------
	# 5. WEST CLASSROOM FACADE 3D-MOLDED WINDOWS (x = x_wall_w = -4.60)
	# -------------------------------------------------------------------------
	for f: int in floors:
		var yf := y0 + float(f) * floor_height
		for bi: int in n_bays:
			if f == 0 and bi == mid_open_bay:
				continue
			var za: float = z_cols[bi] + col_size * 0.5 + 0.22
			var zb: float = z_cols[bi + 1] - col_size * 0.5 - 0.22
			var span := zb - za
			if span < 1.4:
				continue
			if bi == 1 or bi == n_bays - 1:
				var w1 := clampf(span * 0.56, 1.12, 1.68)
				_add_west_window_z(b, x_wall_w, yf + 0.88, (za + zb) * 0.5, w1, 1.48, 2)
			else:
				var gap := 0.40
				var w_each := (span - gap) * 0.5
				_add_west_window_z(b, x_wall_w, yf + 0.88, za + w_each * 0.5, w_each, 1.48, 2)
				_add_west_window_z(b, x_wall_w, yf + 0.88, zb - w_each * 0.5, w_each, 1.48, 2)

	# -------------------------------------------------------------------------
	# 6. NORTH (-Z) & SOUTH (+Z) GABLE PILASTERS (0.72M), SPLIT-STONE BAND, BRICK & SIGN
	# -------------------------------------------------------------------------
	var brick_x0 := x_wall_w + 0.76 # -3.84
	var brick_w := brick_x1 - brick_x0
	var brick_cx := (brick_x0 + brick_x1) * 0.5
	var y_brick_bot := y0 + 0.17

	for sgn: float in [-1.0, 1.0]:
		var z_face: float = sgn * (z_wall_s + 0.03)
		var w_pil_x0 := x_wall_w - 0.03
		b.boxp("tuong_kem_sang", Vector3((w_pil_x0 + brick_x0) * 0.5, y0 + total_wall_h * 0.5, sgn * (z_wall_s + 0.028)),
			Vector3(brick_x0 - w_pil_x0, total_wall_h, 0.056), Color(0.90, 0.89, 0.88), c_hi)
		var e_pil_z0 := sgn * (z_col_s - col_size * 0.5)
		var e_pil_z1 := sgn * (z_wall_s + 0.035)
		b.boxp("tuong_kem_sang", Vector3((brick_x1 + x_gable_pil_e) * 0.5, y0 + total_wall_h * 0.5, (e_pil_z0 + e_pil_z1) * 0.5),
			Vector3(x_gable_pil_e - brick_x1, total_wall_h, absf(e_pil_z1 - e_pil_z0)), Color(0.90, 0.89, 0.88), c_hi)

		# Balanced neutral split-stone foundation band + mortar ledge
		b.boxp("da_che_chan_tuong", Vector3(brick_cx, (y0 + y_brick_bot) * 0.5, sgn * (z_wall_s + 0.028)),
			Vector3(brick_w, y_brick_bot - y0, 0.056), Color(0.90, 0.90, 0.92), Color.WHITE)
		b.box("xi_mang_xam", Transform3D(Basis(), Vector3(brick_cx, y_brick_bot + 0.012, sgn * (z_wall_s + 0.033))),
			Vector3(brick_w, 0.024, 0.066), c_ao_mid, c_hi, true)

		# Floor 1 running-bond terracotta brick panel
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

	# 3D signage on the South gable
	_add_pedagogy_center_sign(b, brick_x1, z_wall_s + 0.06, y_awn_bot)

	# -------------------------------------------------------------------------
	# 7. FIRST-FLOOR SENO AWNING, DRIP SKIRT & EXTERIOR-ONLY CONSOLE BEAMS
	# -------------------------------------------------------------------------
	var std_ext := 0.80
	var y_porch_top := 3.82

	_build_first_floor_awning(
		b,
		x_wall_w,
		x_part,
		x_gable_pil_e,
		x_col_cx,
		x_col_e,
		z_wall_n,
		z_wall_s,
		z_cols,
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
		for i: int in range(n_bays + 1):
			out.append(lerpf(z_n, z_s, float(i) / float(n_bays)))
		return out
	if n_bays == 7:
		# Reference spacing measured off the elevation drawing; remapped onto the live z_n..z_s span
		const REF: Array[float] = [-14.30, -10.40, -6.55, -2.33, 1.89, 6.11, 10.45, 14.30]
		for v: float in REF:
			out.append(lerpf(z_n, z_s, (v + 14.30) / 28.60))
		return out
	var span := z_s - z_n
	var end_bay := clampf(span / float(n_bays) * 0.91, 3.2, 4.2)
	var mid_span := span - 2.0 * end_bay
	var mid_count := n_bays - 2
	out.append(z_n)
	out.append(z_n + end_bay)
	for i: int in range(1, mid_count):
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
	center_mat: String = "bac_granito_do",
	wing_mat: String = "da_mai_vang",
	bw_override: float = 0.84,
	y_step1: float = 0.170,
	y_step2: float = 0.310,
	top_inset_x: float = 0.28
) -> void:
	var span_z: float = z_b - z_a
	if span_z <= 0.32 or total_run <= 0.15:
		return
	var bw: float = bw_override if bw_override > 0.0 else minf(0.14, span_z * 0.22)
	bw = minf(bw, span_z * 0.34)
	var z_mid: float = (z_a + z_b) * 0.5
	var c_w: float = span_z - bw * 2.0
	var z_w0: float = z_a + bw * 0.5
	var z_w1: float = z_b - bw * 0.5
	var c_center_lo := Color(0.84, 0.80, 0.80)
	var c_wing_lo := Color(0.86, 0.83, 0.78)
	var c_center_hi := Color(0.90, 0.86, 0.86)
	var c_wing_hi := Color(0.92, 0.90, 0.86)
	var step_runs: Array = [
		[y_ground, y_step1, x_base, x_base + total_run],
		[y_step1, y_step2, x_base, x_base + total_run * 0.50],
	]
	for st: Array in step_runs:
		var y_a: float = st[0]
		var y_b: float = st[1]
		var xa: float = st[2]
		var xb: float = st[3]
		var yc: float = (y_a + y_b) * 0.5
		var hs: float = y_b - y_a
		var xc: float = (xa + xb) * 0.5
		var dx: float = xb - xa
		b.boxp(center_mat, Vector3(xc, yc, z_mid), Vector3(dx, hs, c_w), c_center_lo, Color.WHITE)
		b.boxp(wing_mat, Vector3(xc, yc, z_w0), Vector3(dx, hs, bw), c_wing_lo, Color.WHITE)
		b.boxp(wing_mat, Vector3(xc, yc, z_w1), Vector3(dx, hs, bw), c_wing_lo, Color.WHITE)
		# Overhanging 0.022 m bullnose nosing, bottom = true
		var n_cx: float = xb + 0.011
		var n_cy: float = y_b - 0.014
		b.box(center_mat, Transform3D(Basis(), Vector3(n_cx, n_cy, z_mid)),
			Vector3(0.022, 0.028, c_w), Color(0.88, 0.84, 0.84), Color.WHITE, true)
		b.box(wing_mat, Transform3D(Basis(), Vector3(n_cx, n_cy, z_w0)),
			Vector3(0.022, 0.028, bw), Color(0.90, 0.88, 0.84), Color.WHITE, true)
		b.box(wing_mat, Transform3D(Basis(), Vector3(n_cx, n_cy, z_w1)),
			Vector3(0.022, 0.028, bw), Color(0.90, 0.88, 0.84), Color.WHITE, true)
	# Step 3 upper threshold riser (x_base - 0.02 .. x_base + 0.02)
	var y_r3_lo: float = y_step2
	var y_r3_hi: float = y_top_fl - 0.04
	if y_r3_hi > y_r3_lo + 0.01:
		var yc3: float = (y_r3_lo + y_r3_hi) * 0.5
		var hs3: float = y_r3_hi - y_r3_lo
		b.boxp(center_mat, Vector3(x_base, yc3, z_mid), Vector3(0.04, hs3, c_w), c_center_lo, Color.WHITE)
		b.boxp(wing_mat, Vector3(x_base, yc3, z_w0), Vector3(0.04, hs3, bw), c_wing_lo, Color.WHITE)
		b.boxp(wing_mat, Vector3(x_base, yc3, z_w1), Vector3(0.04, hs3, bw), c_wing_lo, Color.WHITE)
	# Top tread slab eating top_inset_x into porch edge, bottom = true
	var tx0: float = x_base - (top_inset_x - 0.02)
	var tx1: float = x_base + 0.02
	var t_dx: float = tx1 - tx0
	var t_cx: float = (tx0 + tx1) * 0.5
	var t_cy: float = y_top_fl - 0.02
	b.box(center_mat, Transform3D(Basis(), Vector3(t_cx, t_cy, z_mid)),
		Vector3(t_dx, 0.04, c_w), c_center_hi, Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(t_cx, t_cy, z_w0)),
		Vector3(t_dx, 0.04, bw), c_wing_hi, Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(t_cx, t_cy, z_w1)),
		Vector3(t_dx, 0.04, bw), c_wing_hi, Color.WHITE, true)
	# Outer bullnose lip (x_base + 0.02 .. x_base + 0.036), bottom = true
	var l_cx: float = x_base + 0.028
	b.box(center_mat, Transform3D(Basis(), Vector3(l_cx, y_top_fl - 0.014, z_mid)),
		Vector3(0.016, 0.028, c_w), Color(0.90, 0.86, 0.86), Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(l_cx, y_top_fl - 0.014, z_w0)),
		Vector3(0.016, 0.028, bw), Color(0.92, 0.90, 0.86), Color.WHITE, true)
	b.box(wing_mat, Transform3D(Basis(), Vector3(l_cx, y_top_fl - 0.014, z_w1)),
		Vector3(0.016, 0.028, bw), Color(0.92, 0.90, 0.86), Color.WHITE, true)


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
	z_cols: Array[float],
	y0: float
) -> void:
	# Strictly bounded inside abs(z) <= z_wall_s + 0.55 (15.03m) so South open lawn stays 100% untouched!
	var c_br_lo := Color(0.58, 0.52, 0.48)
	var c_cap_lo := Color(0.88, 0.85, 0.80)
	var c_pl_lo := Color(0.74, 0.76, 0.80)
	var cx0: float = x_col_cx - col_size * 0.5
	var cx1: float = x_col_e + 0.44
	var y_b0: float = 0.028
	var y_b1: float = 0.380
	var byc: float = (y_b0 + y_b1) * 0.5
	var bh: float = y_b1 - y_b0

	for sgn: float in [-1.0, 1.0]:
		# 1. Warm red-dust concrete foot apron & outer 'tam_dan_muong' drain slabs within abs(z) <= z_wall_s + 0.55
		var ap_x0: float = x_wall_w - 0.04
		var ap_x1: float = x_col_e + 0.50
		var ap_z_in: float = sgn * z_wall_s
		var ap_z_out: float = sgn * (z_wall_s + 0.44)
		b.boxp("xi_mang_xam", Vector3((ap_x0 + ap_x1) * 0.5, 0.014, (ap_z_in + ap_z_out) * 0.5),
			Vector3(ap_x1 - ap_x0, 0.028, 0.44), Color(0.80, 0.72, 0.64), Color(0.96, 0.88, 0.80))

		var dr_z_c: float = sgn * (z_wall_s + 0.495)
		var dr_span_x: float = ap_x1 - ap_x0
		b.boxp("hoc_toi_sanh", Vector3((ap_x0 + ap_x1) * 0.5, 0.009, dr_z_c),
			Vector3(dr_span_x - 0.06, 0.018, 0.105), Color(0.75, 0.75, 0.78), Color.WHITE)
		for x_ec: float in [ap_x0 + 0.015, ap_x1 - 0.015]:
			b.boxp("bo_via_da", Vector3(x_ec, 0.016, dr_z_c),
				Vector3(0.03, 0.032, 0.11), Color(0.78, 0.72, 0.66), Color(0.94, 0.88, 0.82))
		var n_dr: int = maxi(8, int(round(dr_span_x / 0.56)))
		var dr_step: float = dr_span_x / float(n_dr)
		for di: int in n_dr:
			var dxc: float = ap_x0 + (float(di) + 0.5) * dr_step
			b.boxp("tam_dan_muong", Vector3(dxc, 0.024, dr_z_c),
				Vector3(dr_step - 0.016, 0.016, 0.11), Color(0.78, 0.73, 0.67), Color(0.96, 0.91, 0.84))

		# 2. Long Gable-Foot Hollow Planter (x in [-4.60 .. +2.24])
		var px0: float = x_wall_w
		var px1: float = x_gable_pil_e
		var y_c1: float = 0.425
		var cyc: float = (y_b1 + y_c1) * 0.5
		var ch: float = y_c1 - y_b1

		var z_fw_c: float = sgn * (z_wall_s + 0.370)
		b.boxp("gach_xay_bon_cam", Vector3((px0 + px1) * 0.5, byc, z_fw_c),
			Vector3(px1 - px0, bh, 0.11), c_br_lo, Color.WHITE)
		var z_ew_c: float = sgn * (z_wall_s + 0.160)
		b.boxp("gach_xay_bon_cam", Vector3(px0 + 0.06, byc, z_ew_c),
			Vector3(0.12, bh, 0.32), c_br_lo, Color.WHITE)
		b.boxp("gach_xay_bon_cam", Vector3(px1 - 0.13, byc, z_ew_c),
			Vector3(0.26, bh, 0.32), c_br_lo, Color.WHITE)

		var in_px_c: float = ((px0 + 0.12) + (px1 - 0.26)) * 0.5
		var in_px_l: float = (px1 - 0.26) - (px0 + 0.12)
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

		b.box("da_mai_vang", Transform3D(Basis(), Vector3(((px0 - 0.02) + px1) * 0.5, cyc, sgn * (z_wall_s + 0.370))),
			Vector3(px1 - (px0 - 0.02), ch, 0.14), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(((px0 + 0.14) + (px1 - 0.28)) * 0.5, cyc, sgn * (z_wall_s + 0.045))),
			Vector3((px1 - 0.28) - (px0 + 0.14), ch, 0.09), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(px0 + 0.06, cyc, sgn * (z_wall_s + 0.195))),
			Vector3(0.16, ch, 0.21), c_cap_lo, Color.WHITE, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(px1 - 0.14, cyc, sgn * (z_wall_s + 0.195))),
			Vector3(0.28, ch, 0.21), c_cap_lo, Color.WHITE, true)

		# 5. Full-width South (+Z) / North (-Z) Porch 3-Step Run between px1 and cx0
		_add_two_tone_step_run_z(b, sgn * z_wall_s, sgn, 0.46, px1 + 0.005, cx0 - 0.025, 0.028, y0, "bac_granito_do")

	# ------------------------------------------------------------------
	# NE CORNER (z_cols[0] = -14.30): solid grey split-stone plinth, no East steps
	# ------------------------------------------------------------------
	var z_ne: float = z_cols[0]
	var nz0: float = -z_wall_s - 0.42
	var nz1: float = z_ne + col_size * 0.5 - 0.02
	var ne_x0: float = cx0
	var ne_x1: float = cx1
	b.boxp("da_che_chan_tuong", Vector3((ne_x0 + ne_x1) * 0.5, (0.028 + 0.41) * 0.5, (nz0 + nz1) * 0.5),
		Vector3(ne_x1 - ne_x0, 0.41 - 0.028, nz1 - nz0), Color(0.62, 0.62, 0.60), Color.WHITE)
	b.box("vua_xi_mang_cu", Transform3D(Basis(), Vector3((ne_x0 + ne_x1) * 0.5, (0.41 + 0.45) * 0.5, (nz0 + nz1) * 0.5)),
		Vector3(ne_x1 - ne_x0, 0.45 - 0.41, nz1 - nz0), Color(0.80, 0.78, 0.74), Color.WHITE, true)

	# ------------------------------------------------------------------
	# NORTH STAIRWELL (bi = 1): z_cols[1] = -10.40 .. z_cols[2] = -6.55
	# ------------------------------------------------------------------
	var ped_x0: float = x_col_e - 0.04
	var ped_x1: float = x_col_e + 0.48
	var ped_shaft_lo: float = 0.13
	var ped_shaft_hi: float = 0.42
	var ped_cap_hi: float = 0.46
	for z_p: float in [z_cols[1], z_cols[2]]:
		var pz0: float = z_p - 0.21
		var pz1: float = z_p + 0.21
		var pxm: float = (ped_x0 + ped_x1) * 0.5
		var pzm: float = (pz0 + pz1) * 0.5
		var pdx: float = ped_x1 - ped_x0
		var pdz: float = pz1 - pz0
		b.boxp("reu_chan_be_den", Vector3(pxm, (0.026 + ped_shaft_lo) * 0.5, pzm),
			Vector3(pdx, ped_shaft_lo - 0.026, pdz), Color(0.30, 0.34, 0.26), Color.WHITE)
		b.boxp("be_voi_trang_xam_cu", Vector3(pxm, (ped_shaft_lo + ped_shaft_hi) * 0.5, pzm),
			Vector3(pdx, ped_shaft_hi - ped_shaft_lo, pdz), Color(0.84, 0.83, 0.79), Color.WHITE)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(pxm, (ped_shaft_hi + ped_cap_hi) * 0.5, pzm)),
			Vector3(pdx + 0.03, ped_cap_hi - ped_shaft_hi, pdz + 0.03), Color(0.88, 0.85, 0.78), Color.WHITE, true)
	_add_two_tone_step_run_x(b, x_col_e, 0.48, z_cols[1] + 0.21, z_cols[2] - 0.21, 0.026, y0,
		"bac_granito_do", "da_mai_vang", 0.84, 0.170, 0.310, 0.28)

	# ------------------------------------------------------------------
	# SOUTH STAIRWELL (bi = 6): z_cols[6] = +10.45 .. z_cols[7] = +14.30
	# ------------------------------------------------------------------
	var z_se_far: float = z_cols[7]
	var z_se_near: float = z_cols[6]
	# Left SE pedestal (z_cols[7]) — faded pale yellow-grey old brick
	var se_l_x0: float = cx0
	var se_l_x1: float = x_col_e + 0.48
	var se_l_z0: float = z_se_far - 0.19
	var se_l_z1: float = z_wall_s + 0.42
	var se_l_xm: float = (se_l_x0 + se_l_x1) * 0.5
	var se_l_zm: float = (se_l_z0 + se_l_z1) * 0.5
	var se_l_dx: float = se_l_x1 - se_l_x0
	var se_l_dz: float = se_l_z1 - se_l_z0
	b.boxp("gach_cu_vang_xam", Vector3(se_l_xm, (0.028 + 0.415) * 0.5, se_l_zm),
		Vector3(se_l_dx, 0.415 - 0.028, se_l_dz), Color(0.78, 0.73, 0.58), Color.WHITE)
	b.box("vua_xi_mang_cu", Transform3D(Basis(), Vector3(se_l_xm, (0.415 + 0.455) * 0.5, se_l_zm)),
		Vector3(se_l_dx + 0.03, 0.455 - 0.415, se_l_dz + 0.03), Color(0.82, 0.80, 0.76), Color.WHITE, true)
	# Right pedestal (z_cols[6]) — dark moss-blackened old brick
	var se_r_x0: float = x_col_e - 0.04
	var se_r_x1: float = x_col_e + 0.48
	var se_r_z0: float = z_se_near - 0.21
	var se_r_z1: float = z_se_near + 0.21
	var se_r_xm: float = (se_r_x0 + se_r_x1) * 0.5
	var se_r_zm: float = (se_r_z0 + se_r_z1) * 0.5
	var se_r_dx: float = se_r_x1 - se_r_x0
	var se_r_dz: float = se_r_z1 - se_r_z0
	b.boxp("gach_cu_reu_den", Vector3(se_r_xm, (0.028 + 0.415) * 0.5, se_r_zm),
		Vector3(se_r_dx, 0.415 - 0.028, se_r_dz), Color(0.78, 0.78, 0.74), Color.WHITE)
	b.box("mu_vua_be_xam", Transform3D(Basis(), Vector3(se_r_xm, (0.415 + 0.455) * 0.5, se_r_zm)),
		Vector3(se_r_dx + 0.03, 0.455 - 0.415, se_r_dz + 0.03), Color(0.92, 0.92, 0.90), Color.WHITE, true)
	# Continuous 1.15 m Northward extension under bi = 5 bench
	var ext_x0: float = x_col_e - 0.11
	var ext_x1: float = x_col_e + 0.16
	var ext_z0: float = z_se_near - 1.15
	var ext_z1: float = z_se_near - 0.21
	var ext_xm: float = (ext_x0 + ext_x1) * 0.5
	var ext_zm: float = (ext_z0 + ext_z1) * 0.5
	var ext_dx: float = ext_x1 - ext_x0
	var ext_dz: float = ext_z1 - ext_z0
	b.boxp("gach_cu_reu_den", Vector3(ext_xm, (0.028 + 0.41) * 0.5, ext_zm),
		Vector3(ext_dx, 0.41 - 0.028, ext_dz), Color(0.78, 0.78, 0.74), Color.WHITE)
	b.box("mu_vua_be_xam", Transform3D(Basis(), Vector3(ext_xm, (0.41 + 0.445) * 0.5, ext_zm)),
		Vector3(ext_dx + 0.02, 0.445 - 0.41, ext_dz), Color(0.92, 0.92, 0.90), Color.WHITE, true)
	# East 3-step terrazzo run between South pedestals
	_add_two_tone_step_run_x(b, x_col_e, 0.48, z_cols[6] + 0.21, z_cols[7] - 0.19, 0.028, y0,
		"bac_granito_do", "da_mai_vang", 0.84, 0.170, 0.310, 0.28)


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
	fh: float,
	is_north: bool = false
) -> void:
	# 10-step U-switchback staircase, 1.05 m shaded buffer lobby behind the folding gate,
	# dark AO liners and a 6x2 backlit barred vent on the north back wall (Góc 17).
	var well_gap := 0.14
	var z_mid := (z_lo + z_hi) * 0.5
	var flight_w := (z_hi - z_lo - well_gap) * 0.5
	if flight_w < 0.45:
		return
	var x_land_w := 1.08
	var x_run_0 := x_back + x_land_w
	var x_run_1 := x_front - 1.05
	var run_len := x_run_1 - x_run_0
	if run_len < 0.60:
		return
	var steps_per_half := 10
	var step_d := run_len / float(steps_per_half)
	var step_h := (fh * 0.5) / float(steps_per_half)
	var bw := minf(0.13, flight_w * 0.22)
	var center_w := flight_w - bw * 2.0
	var y_top := y0 + float(n_floors) * fh

	# Subdued stairwell palette: nothing inside the well reads brighter than 0.58.
	var c_wlo := Color(0.44, 0.45, 0.48)
	var c_w_hi := Color(0.56, 0.57, 0.60)
	var c_ylo := Color(0.52, 0.50, 0.47)
	var c_y_hi := Color(0.58, 0.56, 0.52)
	var c_rlo := Color(0.50, 0.47, 0.47)
	var c_r_hi := Color(0.56, 0.52, 0.51)
	var c_sk_lo := Color(0.46, 0.45, 0.44)
	var c_sk_hi := Color(0.55, 0.54, 0.53)
	var c_in_lo := Color(0.40, 0.44, 0.50)
	var c_in_hi := Color(0.58, 0.62, 0.68)
	var c_ao_lo := Color(0.32, 0.33, 0.36)
	var c_ao_hi := Color(0.54, 0.54, 0.56)
	var c_pav_lo := Color(0.30, 0.31, 0.34)
	var c_pav_hi := Color(0.44, 0.45, 0.47)
	var c_lob_lo := Color(0.48, 0.49, 0.51)
	var c_lob_hi := Color(0.70, 0.70, 0.72)
	var c_lnd_lo := Color(0.46, 0.47, 0.49)
	var c_lnd_hi := Color(0.64, 0.64, 0.66)

	# Ground-floor stairwell paving (y0 - 0.04 .. y0): shaded buffer lobby + deep under-stair floor.
	b.boxp("gach_hanh_lang_t1_xam", Vector3((x_run_1 + x_front) * 0.5, y0 - 0.02, z_mid),
		Vector3(x_front - x_run_1, 0.04, z_hi - z_lo), c_lob_lo, c_lob_hi)
	b.boxp("gach_hanh_lang_t1_xam", Vector3((x_back + x_run_1) * 0.5, y0 - 0.02, z_mid),
		Vector3(x_run_1 - x_back, 0.04, z_hi - z_lo), c_pav_lo, c_pav_hi)

	# Ground-floor perimeter skirting.
	b.boxp("gach_len_tuong", Vector3(x_back + 0.012, y0 + 0.07, z_mid),
		Vector3(0.024, 0.14, z_hi - z_lo), c_sk_lo, c_sk_hi)
	b.boxp("gach_len_tuong", Vector3((x_back + x_front) * 0.5, y0 + 0.07, z_lo + 0.012),
		Vector3(x_front - x_back, 0.14, 0.024), c_sk_lo, c_sk_hi)
	b.boxp("gach_len_tuong", Vector3((x_back + x_front) * 0.5, y0 + 0.07, z_hi - 0.012),
		Vector3(x_front - x_back, 0.14, 0.024), c_sk_lo, c_sk_hi)

	# Upper-floor landing slabs at F2 & F3: dark AO soffit + shaded terrazzo top tile.
	for f_up: int in range(1, n_floors):
		var y_up := y0 + float(f_up) * fh
		b.box("tuong_kem_dam", Transform3D(Basis(), Vector3((x_run_1 + x_front) * 0.5, y_up - 0.10, z_mid)),
			Vector3(x_front - x_run_1, 0.14, z_hi - z_lo), c_ao_lo, c_ao_hi, true)
		b.boxp("gach_hanh_lang_t1_xam", Vector3((x_run_1 + x_front) * 0.5, y_up - 0.015, z_mid),
			Vector3(x_front - x_run_1, 0.03, z_hi - z_lo), c_lnd_lo, c_lnd_hi)

	# Dark realistic stairwell AO liners: north wall, south wall, top ceiling, west back wall.
	b.boxp("tuong_kem_dam", Vector3((x_back + x_front) * 0.5, (y0 + y_top) * 0.5, z_lo + 0.007),
		Vector3(x_front - x_back, y_top - y0, 0.014), c_ao_lo, c_ao_hi)
	b.boxp("tuong_kem_dam", Vector3((x_back + x_front) * 0.5, (y0 + y_top) * 0.5, z_hi - 0.007),
		Vector3(x_front - x_back, y_top - y0, 0.014), c_ao_lo, c_ao_hi)
	b.box("tuong_kem_dam", Transform3D(Basis(), Vector3((x_back + x_front) * 0.5, y_top - 0.20, z_mid)),
		Vector3(x_front - x_back, 0.014, z_hi - z_lo), c_ao_lo, c_ao_hi, true)

	if is_north:
		# West back wall liner split into 4 non-overlapping panels around the vent opening.
		var hole_y0 := 2.22 - 0.042
		var hole_y1 := 2.74 + 0.042
		var hole_z0 := maxf(z_lo, -9.15 - 0.042)
		var hole_z1 := minf(z_hi, -7.80 + 0.042)
		var lx := x_back + 0.007
		var p_bot_h := hole_y0 - y0
		if p_bot_h > 0.001:
			b.boxp("tuong_kem_dam", Vector3(lx, y0 + p_bot_h * 0.5, z_mid),
				Vector3(0.014, p_bot_h, z_hi - z_lo), c_ao_lo, c_ao_hi)
		var p_top_h := y_top - hole_y1
		if p_top_h > 0.001:
			b.boxp("tuong_kem_dam", Vector3(lx, hole_y1 + p_top_h * 0.5, z_mid),
				Vector3(0.014, p_top_h, z_hi - z_lo), c_ao_lo, c_ao_hi)
		var p_mid_h := hole_y1 - hole_y0
		var p_left_w := hole_z0 - z_lo
		if p_left_w > 0.001:
			b.boxp("tuong_kem_dam", Vector3(lx, (hole_y0 + hole_y1) * 0.5, z_lo + p_left_w * 0.5),
				Vector3(0.014, p_mid_h, p_left_w), c_ao_lo, c_ao_hi)
		var p_right_w := z_hi - hole_z1
		if p_right_w > 0.001:
			b.boxp("tuong_kem_dam", Vector3(lx, (hole_y0 + hole_y1) * 0.5, hole_z1 + p_right_w * 0.5),
				Vector3(0.014, p_mid_h, p_right_w), c_ao_lo, c_ao_hi)

		# Soft daylight backlit pane behind the bars.
		b.boxp("o_thoang_xuyen_sang", Vector3(x_back + 0.010, 2.48, -8.475),
			Vector3(0.008, 0.48, 1.31), Color(0.92, 0.95, 0.98), Color.WHITE)

		# Outer reveal frame, 0.042 m thick, 0.052 m deep.
		var fx := x_back + 0.016
		var fz_c := -8.475
		var fz_w := 1.392
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.199, fz_c)),
			Vector3(0.052, 0.042, fz_w), c_in_lo, c_in_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.761, fz_c)),
			Vector3(0.052, 0.042, fz_w), c_in_lo, c_in_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.48, -9.171)),
			Vector3(0.052, 0.52, 0.042), c_in_lo, c_in_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.48, -7.779)),
			Vector3(0.052, 0.52, 0.042), c_in_lo, c_in_hi, true)

		# 6x2 grid: 5 vertical mullions + 1 horizontal centre bar.
		var mull_pitch := 1.27 / 6.0
		for mi: int in range(5):
			var mz := -9.11 + float(mi + 1) * mull_pitch
			b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.48, mz)),
				Vector3(0.024, 0.48, 0.024), c_in_lo, c_in_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(fx, 2.48, -8.475)),
			Vector3(0.024, 0.024, 1.31), c_in_lo, c_in_hi, true)
	else:
		b.boxp("tuong_kem_dam", Vector3(x_back + 0.007, (y0 + y_top) * 0.5, z_mid),
			Vector3(0.014, y_top - y0, z_hi - z_lo), c_ao_lo, c_ao_hi)

	for f: int in range(n_floors - 1):
		var ya := y0 + float(f) * fh
		var ym := ya + fh * 0.5
		var yb := ya + fh

		# Half-landing slab (bottom = true) + shaded terrazzo top tile.
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_back + x_land_w * 0.5, ym - 0.105, z_mid)),
			Vector3(x_land_w, 0.15, z_hi - z_lo), c_wlo, c_w_hi, true)
		b.boxp("gach_hanh_lang_t1_xam", Vector3(x_back + x_land_w * 0.5, ym - 0.015, z_mid),
			Vector3(x_land_w, 0.03, z_hi - z_lo), c_lnd_lo, c_lnd_hi)

		var waist_len := sqrt(run_len * run_len + (fh * 0.5) * (fh * 0.5))
		var ang := atan2(fh * 0.5, run_len)

		# Landing + sloped stair wall skirtings.
		b.boxp("gach_len_tuong", Vector3(x_back + 0.012, ym + 0.07, z_mid),
			Vector3(0.024, 0.14, z_hi - z_lo), c_sk_lo, c_sk_hi)
		b.boxp("gach_len_tuong", Vector3((x_back + x_run_0) * 0.5, ym + 0.07, z_lo + 0.012),
			Vector3(x_run_0 - x_back, 0.14, 0.024), c_sk_lo, c_sk_hi)
		b.boxp("gach_len_tuong", Vector3((x_back + x_run_0) * 0.5, ym + 0.07, z_hi - 0.012),
			Vector3(x_run_0 - x_back, 0.14, 0.024), c_sk_lo, c_sk_hi)
		b.box("gach_len_cheo_thang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 + 0.11, z_lo + 0.013)),
			Vector3(waist_len, 0.14, 0.024), c_sk_lo, c_sk_hi, true)
		b.box("gach_len_cheo_thang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 + 0.11, z_hi - 0.013)),
			Vector3(waist_len, 0.14, 0.024), c_sk_lo, c_sk_hi, true)

		# Flight 1 (ya at x_run_1 -> ym at x_run_0): waist slab underside + 10 solid steps.
		var z_f1 := z_lo + flight_w * 0.5
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 - step_h * 0.85, z_f1)),
			Vector3(waist_len - 0.08, 0.13, flight_w), c_wlo, c_w_hi, true)
		for s: int in range(steps_per_half):
			var y_prev := ya + float(s) * step_h
			var y_cur := ya + float(s + 1) * step_h
			var x_hi := x_run_1 - float(s) * step_d
			var x_lo := x_run_1 - float(s + 1) * step_d
			_emit_two_tone_stair_step(b, x_lo, x_hi, +1.0, y_prev, y_cur, z_f1, flight_w, bw, center_w, c_rlo, c_ylo)

		# Flight 2 (ym at x_run_0 -> yb at x_run_1): waist slab underside + 10 solid steps.
		var z_f2 := z_hi - flight_w * 0.5
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 - step_h * 0.85, z_f2)),
			Vector3(waist_len - 0.08, 0.13, flight_w), c_wlo, c_w_hi, true)
		for s: int in range(steps_per_half):
			var y_prev := ym + float(s) * step_h
			var y_cur := ym + float(s + 1) * step_h
			var x_lo := x_run_0 + float(s) * step_d
			var x_hi := x_run_0 + float(s + 1) * step_d
			_emit_two_tone_stair_step(b, x_lo, x_hi, -1.0, y_prev, y_cur, z_f2, flight_w, bw, center_w, c_rlo, c_ylo)

		# Sealed inner well cheek stringers.
		var z_r1 := z_mid - well_gap * 0.5 + 0.035
		var z_r2 := z_mid + well_gap * 0.5 - 0.035
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 - 0.055, z_r1)),
			Vector3(waist_len - 0.04, 0.15, 0.06), c_wlo, c_w_hi, true)
		b.box("da_mai_vang", Transform3D(Basis(Vector3.BACK, -ang), Vector3((x_run_0 + x_run_1) * 0.5, (ya + ym) * 0.5 + 0.075, z_r1)),
			Vector3(waist_len, 0.15, 0.072), c_ylo, c_y_hi, true)
		b.box("cot_trang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 - 0.055, z_r2)),
			Vector3(waist_len - 0.04, 0.15, 0.06), c_wlo, c_w_hi, true)
		b.box("da_mai_vang", Transform3D(Basis(Vector3.BACK, ang), Vector3((x_run_0 + x_run_1) * 0.5, (ym + yb) * 0.5 + 0.075, z_r2)),
			Vector3(waist_len, 0.15, 0.072), c_ylo, c_y_hi, true)
		b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.055, z_mid)),
			Vector3(0.072, 0.11, z_r2 - z_r1 + 0.072), c_ylo, c_y_hi, true)

		# 10-sided polished inox newel posts, balusters and twin tubular handrails.
		for nw_pt: Vector3 in [Vector3(x_run_1 - 0.02, ya + 0.08, z_r1), Vector3(x_run_1 - 0.02, yb + 0.02, z_r2)]:
			b.prism("inox_bong", Transform3D(Basis(), nw_pt), 10, 0.038, 0.028, 0.018, c_in_lo, c_in_hi, true)
			b.prism("inox_bong", Transform3D(Basis(), nw_pt + Vector3(0.0, 0.018, 0.0)), 10, 0.025, 0.025, 0.93, c_in_lo, c_in_hi, false)
			b.prism("inox_bong", Transform3D(Basis(), nw_pt + Vector3(0.0, 0.948, 0.0)), 10, 0.032, 0.014, 0.042, c_in_lo, c_in_hi, true)

		for s_idx: int in [3, 6, 9]:
			var frac := (float(s_idx) + 0.5) / float(steps_per_half)
			var xp1 := lerpf(x_run_1, x_run_0, frac)
			var yp1 := lerpf(ya, ym, frac) + 0.06
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp1, yp1, z_r1)), 10, 0.030, 0.020, 0.014, c_in_lo, c_in_hi, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp1, yp1 + 0.014, z_r1)), 10, 0.017, 0.017, 0.85, c_in_lo, c_in_hi, false)
		for s_idx2: int in [0, 3, 6]:
			var frac2 := (float(s_idx2) + 0.5) / float(steps_per_half)
			var xp2 := lerpf(x_run_0, x_run_1, frac2)
			var yp2 := lerpf(ym, yb, frac2) + 0.06
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp2, yp2, z_r2)), 10, 0.030, 0.020, 0.014, c_in_lo, c_in_hi, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(xp2, yp2 + 0.014, z_r2)), 10, 0.017, 0.017, 0.85, c_in_lo, c_in_hi, false)
		for zr_c: float in [z_r1, z_r2]:
			b.prism("inox_bong", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.11, zr_c)), 10, 0.032, 0.022, 0.014, c_in_lo, c_in_hi, true)
			b.prism("inox_bong", Transform3D(Basis(), Vector3(x_run_0 - 0.035, ym + 0.124, zr_c)), 10, 0.019, 0.019, 0.83, c_in_lo, c_in_hi, false)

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
	var c_rhi := Color(0.56, 0.52, 0.51)
	var c_yhi := Color(0.58, 0.56, 0.52)
	var tread_t := 0.032
	var riser_h := maxf(0.02, (y_cur - tread_t) - y_prev)
	var riser_yc := y_prev + riser_h * 0.5
	var riser_t := 0.055
	var x_riser := (x_hi - riser_t * 0.5) if nose_dir_x > 0.0 else (x_lo + riser_t * 0.5)

	b.boxp("bac_granito_do", Vector3(x_riser, riser_yc, z_c), Vector3(riser_t, riser_h, center_w), c_rlo, c_rhi)
	b.boxp("da_mai_vang", Vector3(x_riser, riser_yc, z_c - flight_w * 0.5 + bw * 0.5), Vector3(riser_t, riser_h, bw), c_ylo, c_yhi)
	b.boxp("da_mai_vang", Vector3(x_riser, riser_yc, z_c + flight_w * 0.5 - bw * 0.5), Vector3(riser_t, riser_h, bw), c_ylo, c_yhi)

	var nose_ext := 0.026
	var nose_band := 0.034
	var tread_yc := y_cur - tread_t * 0.5
	var x_nose_c := (x_hi + nose_ext - nose_band * 0.5) if nose_dir_x > 0.0 else (x_lo - nose_ext + nose_band * 0.5)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_nose_c, tread_yc, z_c)),
		Vector3(nose_band, tread_t, flight_w), c_ylo, c_yhi, true)

	var x_body_a := x_lo if nose_dir_x > 0.0 else (x_lo - nose_ext + nose_band)
	var x_body_b := (x_hi + nose_ext - nose_band) if nose_dir_x > 0.0 else x_hi
	var body_dx := maxf(0.02, x_body_b - x_body_a)
	var body_xc := (x_body_a + x_body_b) * 0.5
	b.boxp("bac_granito_do", Vector3(body_xc, tread_yc, z_c), Vector3(body_dx, tread_t, center_w), c_rlo, c_rhi)
	b.boxp("da_mai_vang", Vector3(body_xc, tread_yc, z_c - flight_w * 0.5 + bw * 0.5), Vector3(body_dx, tread_t, bw), c_ylo, c_yhi)
	b.boxp("da_mai_vang", Vector3(body_xc, tread_yc, z_c + flight_w * 0.5 - bw * 0.5), Vector3(body_dx, tread_t, bw), c_ylo, c_yhi)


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
	var ft := 0.068
	var fd := 0.052
	var total_h := h + 0.42

	# Terrazzo door threshold ('da_mai_vang', bottom = true)
	b.box("da_mai_vang", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + 0.008, z_c)),
		Vector3(0.060, 0.016, w), Color(0.86, 0.83, 0.78), Color.WHITE, true)

	# Outer blue-grey door frame (bottom = true for low-angle corridor cameras)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h * 0.5, z_c - w * 0.5 - ft * 0.5)),
		Vector3(fd, total_h, ft), c_lo, c_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h * 0.5, z_c + w * 0.5 + ft * 0.5)),
		Vector3(fd, total_h, ft), c_lo, c_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + total_h + ft * 0.5, z_c)),
		Vector3(fd + 0.01, ft, w + ft * 2.0), c_lo, c_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h + ft * 0.5, z_c)),
		Vector3(fd, ft, w), c_lo, c_hi, true)

	# Upper 2-pane transom fanlight + center mullion + vertical & horizontal security bars
	var th := total_h - h - ft
	if th > 0.08:
		var y_tr_c := y_fl + h + ft + th * 0.5
		b.boxp("kinh_cua", Vector3(x_wall + 0.018, y_tr_c, z_c),
			Vector3(0.018, th, w), Color(0.68, 0.74, 0.84), Color(0.90, 0.94, 0.98))
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.040, y_tr_c, z_c)),
			Vector3(0.036, th, 0.048), c_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_tr_c, z_c)),
			Vector3(0.018, 0.022, w - 0.02), Color(0.92, 0.94, 0.98), Color.WHITE, true)
		for z_tv: float in [z_c - w * 0.25, z_c + w * 0.25]:
			b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_tr_c, z_tv)),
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
			b.boxp("cua_xanh_xam", Vector3(x_wall + 0.030, (g_y0 + g_y1) * 0.5, z_leaf),
				Vector3(0.016, g_y1 - g_y0, 0.020), Color(0.92, 0.94, 0.98), Color.WHITE)
			for gy_f: float in [0.34, 0.68]:
				b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + 0.030, lerpf(g_y0, g_y1, gy_f), z_leaf)),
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


func _add_north_gable_room_openings(
	b: RefCounted,
	x_wall: float,
	y_fl: float,
	z_pil_a: float,
	z_pil_b: float,
	floor_num: int
) -> void:
	# North gable bay 'bi = 0': recessed passage alcove + dark room door (+ upper window on floors > 1)
	var c_lo := Color(0.84, 0.86, 0.90)
	var c_hi := Color(0.99, 0.99, 1.0)
	var c_dk := Color(0.30, 0.31, 0.33)
	var c_dk_hi := Color(0.52, 0.53, 0.55)
	var fd := 0.052
	var ft := 0.068

	if floor_num == 1:
		# Narrow recessed dark passage alcove near z_pil_b
		var z_alc := z_pil_b - 0.48
		var w_alc := 0.68
		var h_alc := 2.04
		b.boxp("hoc_toi_sanh", Vector3(x_wall + 0.020, y_fl + h_alc * 0.5, z_alc),
			Vector3(0.040, h_alc, w_alc), Color(0.16, 0.17, 0.19), Color(0.30, 0.31, 0.33))
		b.box("tuong_kem_dam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + h_alc * 0.5, z_alc - w_alc * 0.5 - 0.030)),
			Vector3(0.060, h_alc, 0.060), c_lo, c_hi, true)
		b.box("tuong_kem_dam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + h_alc * 0.5, z_alc + w_alc * 0.5 + 0.030)),
			Vector3(0.060, h_alc, 0.060), c_lo, c_hi, true)
		b.box("tuong_kem_dam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + h_alc + 0.030, z_alc)),
			Vector3(0.060, 0.060, w_alc + 0.120), c_lo, c_hi, true)

		# Dark room door North of the alcove
		var z_door := z_pil_b - 1.62
		var w_door := 1.04
		var h_door := 1.96
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door * 0.5, z_door - w_door * 0.5 - ft * 0.5)),
			Vector3(fd, h_door, ft), c_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door * 0.5, z_door + w_door * 0.5 + ft * 0.5)),
			Vector3(fd, h_door, ft), c_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door + ft * 0.5, z_door)),
			Vector3(fd + 0.01, ft, w_door + ft * 2.0), c_lo, c_hi, true)
		b.boxp("cua_phong_sam", Vector3(x_wall + 0.020, y_fl + h_door * 0.5, z_door),
			Vector3(0.030, h_door, w_door), c_dk, c_dk_hi)
		b.box("cua_phong_sam", Transform3D(Basis(), Vector3(x_wall + 0.036, y_fl + h_door * 0.62, z_door)),
			Vector3(0.010, 0.62, w_door - 0.16), Color(0.24, 0.25, 0.27), c_dk_hi, true)
		b.box("inox_bong", Transform3D(Basis(), Vector3(x_wall + 0.046, y_fl + 0.98, z_door + 0.34)),
			Vector3(0.014, 0.030, 0.120), Color(0.68, 0.74, 0.84), Color.WHITE, true)
		# Small dark plaque above
		b.box("cua_phong_sam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + h_door + 0.20, z_door)),
			Vector3(0.014, 0.14, 0.36), Color(0.22, 0.23, 0.25), c_dk_hi, true)
		# Skirting
		b.box("gach_len_tuong", Transform3D(Basis(), Vector3(x_wall + 0.014, y_fl + 0.055, z_pil_a + (z_pil_b - z_pil_a) * 0.5)),
			Vector3(0.028, 0.110, absf(z_pil_b - z_pil_a) - 0.06), Color(0.62, 0.60, 0.56), Color.WHITE, true)
	else:
		# Dark room door + upper window + skirting
		var z_door := z_pil_b - 0.82
		var w_door := 1.04
		var h_door := 1.96
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door * 0.5, z_door - w_door * 0.5 - ft * 0.5)),
			Vector3(fd, h_door, ft), c_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door * 0.5, z_door + w_door * 0.5 + ft * 0.5)),
			Vector3(fd, h_door, ft), c_lo, c_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + fd * 0.5, y_fl + h_door + ft * 0.5, z_door)),
			Vector3(fd + 0.01, ft, w_door + ft * 2.0), c_lo, c_hi, true)
		b.boxp("cua_phong_sam", Vector3(x_wall + 0.020, y_fl + h_door * 0.5, z_door),
			Vector3(0.030, h_door, w_door), c_dk, c_dk_hi)
		b.box("cua_phong_sam", Transform3D(Basis(), Vector3(x_wall + 0.036, y_fl + h_door * 0.62, z_door)),
			Vector3(0.010, 0.62, w_door - 0.16), Color(0.24, 0.25, 0.27), c_dk_hi, true)
		b.box("inox_bong", Transform3D(Basis(), Vector3(x_wall + 0.046, y_fl + 0.98, z_door + 0.34)),
			Vector3(0.014, 0.030, 0.120), Color(0.68, 0.74, 0.84), Color.WHITE, true)
		b.box("cua_phong_sam", Transform3D(Basis(), Vector3(x_wall + 0.030, y_fl + h_door + 0.20, z_door)),
			Vector3(0.014, 0.14, 0.36), Color(0.22, 0.23, 0.25), c_dk_hi, true)
		_add_wall_window_z(b, x_wall, 1.0, y_fl + 0.88, z_pil_a + 1.05, 0.96, 1.40, 2, true)
		b.box("gach_len_tuong", Transform3D(Basis(), Vector3(x_wall + 0.014, y_fl + 0.055, z_pil_a + (z_pil_b - z_pil_a) * 0.5)),
			Vector3(0.028, 0.110, absf(z_pil_b - z_pil_a) - 0.06), Color(0.62, 0.60, 0.56), Color.WHITE, true)


func _build_stacked_wooden_desks(b: RefCounted, origin: Vector3) -> void:
	# Static cluster of 2 side-by-side stacks of honey-varnished long wooden student desks & benches
	var c_wood_lo := Color(0.62, 0.44, 0.22)
	var c_wood_hi := Color(0.90, 0.72, 0.44)
	var c_wood_dk := Color(0.48, 0.33, 0.16)
	var c_wood_dk_hi := Color(0.72, 0.55, 0.30)
	var desk_w := 0.44
	var desk_l := 1.14
	var desk_h := 0.74
	var bench_w := 0.28
	var bench_l := 1.14

	for z_off: float in [-0.62, 0.62]:
		for tier: int in [0, 1]:
			var y_t := origin.y + float(tier) * 0.75
			var yaw := 0.032 if tier == 0 else -0.032
			var basis_t := Basis(Vector3.UP, yaw)
			var z_t := origin.z + z_off
			var x_t := origin.x

			# Desk top plank
			b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_t, y_t + desk_h - 0.014, z_t)),
				Vector3(desk_w, 0.028, desk_l), c_wood_lo, c_wood_hi, true)
			# Under-desk book shelf box
			b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_t, y_t + 0.34, z_t)),
				Vector3(desk_w - 0.10, 0.14, desk_l - 0.14), c_wood_dk, c_wood_dk_hi, true)
			# 4 square wooden legs
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(
						x_t + sx * (desk_w * 0.5 - 0.030),
						y_t + (desk_h - 0.028) * 0.5,
						z_t + sz * (desk_l * 0.5 - 0.040))),
						Vector3(0.042, desk_h - 0.028, 0.042), c_wood_dk, c_wood_dk_hi, true)
			# Lower stretchers
			for sz2: float in [-1.0, 1.0]:
				b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_t, y_t + 0.16, z_t + sz2 * (desk_l * 0.5 - 0.040))),
					Vector3(desk_w - 0.10, 0.030, 0.030), c_wood_dk, c_wood_dk_hi, true)
			b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_t, y_t + 0.16, z_t)),
				Vector3(0.030, 0.030, desk_l - 0.10), c_wood_dk, c_wood_dk_hi, true)

			# Paired long wooden student bench (offset toward -X)
			var x_b := x_t - desk_w * 0.5 - bench_w * 0.5 - 0.06
			b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_b, y_t + 0.43, z_t)),
				Vector3(bench_w, 0.030, bench_l), c_wood_lo, c_wood_hi, true)
			for sx2: float in [-1.0, 1.0]:
				for sz3: float in [-1.0, 1.0]:
					b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(
						x_b + sx2 * (bench_w * 0.5 - 0.026),
						y_t + 0.215,
						z_t + sz3 * (bench_l * 0.5 - 0.040))),
						Vector3(0.036, 0.43, 0.036), c_wood_dk, c_wood_dk_hi, true)
			for sz4: float in [-1.0, 1.0]:
				b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_b, y_t + 0.18, z_t + sz4 * (bench_l * 0.5 - 0.040))),
					Vector3(bench_w - 0.08, 0.026, 0.026), c_wood_dk, c_wood_dk_hi, true)
			# 2 rear backrest posts + top rail + 6 vertical wooden backrest slats
			var x_r := x_b - bench_w * 0.5 + 0.030
			for sz5: float in [-1.0, 1.0]:
				b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_r, y_t + 0.60, z_t + sz5 * (bench_l * 0.5 - 0.040))),
					Vector3(0.036, 0.34, 0.036), c_wood_dk, c_wood_dk_hi, true)
			b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_r, y_t + 0.755, z_t)),
				Vector3(0.040, 0.030, bench_l - 0.06), c_wood_lo, c_wood_hi, true)
			for si: int in range(6):
				var z_s := z_t - (bench_l - 0.14) * 0.5 + (bench_l - 0.14) * (float(si) / 5.0)
				b.box("go_ban_hoc_vecni", Transform3D(basis_t, Vector3(x_r, y_t + 0.605, z_s)),
					Vector3(0.016, 0.270, 0.046), c_wood_dk, c_wood_dk_hi, true)


func _build_corridor_notice_cabinet(b: RefCounted, origin: Vector3) -> void:
	# Static corridor notice cabinet facing East (+X): iron legs, felt display box, pitched roof
	var c_iron_lo := Color(0.30, 0.34, 0.36)
	var c_iron_hi := Color(0.56, 0.60, 0.62)
	var c_wood_lo := Color(0.62, 0.44, 0.22)
	var c_wood_hi := Color(0.90, 0.72, 0.44)
	var c_roof_lo := Color(0.42, 0.20, 0.16)
	var c_roof_hi := Color(0.68, 0.38, 0.30)
	var w_cab := 0.95
	var d_cab := 0.11

	# 2 slender iron legs + footplates + cross-tie
	for sz: float in [-1.0, 1.0]:
		var z_l := origin.z + sz * 0.39
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(origin.x, origin.y + 0.35, z_l)),
			Vector3(0.038, 0.70, 0.038), c_iron_lo, c_iron_hi, true)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(origin.x, origin.y + 0.010, z_l)),
			Vector3(0.110, 0.020, 0.110), c_iron_lo, c_iron_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(origin.x, origin.y + 0.18, origin.z)),
		Vector3(0.026, 0.026, 0.78), c_iron_lo, c_iron_hi, true)

	# Display box case
	b.box("mai_bang_tin_nau_do", Transform3D(Basis(), Vector3(origin.x, origin.y + 1.11, origin.z)),
		Vector3(d_cab, 0.82, w_cab), c_roof_lo, c_roof_hi, true)
	# Felt board
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(origin.x + 0.048, origin.y + 1.11, origin.z)),
		Vector3(0.014, 0.72, w_cab - 0.10), Color(0.24, 0.30, 0.34), Color(0.44, 0.52, 0.56), true)
	# 3 static white paper sheets
	for pi: int in range(3):
		var z_p := origin.z - 0.28 + 0.28 * float(pi)
		b.box("bien_nen_trang", Transform3D(Basis(), Vector3(origin.x + 0.058, origin.y + 1.13, z_p)),
			Vector3(0.006, 0.30, 0.20), Color(0.94, 0.94, 0.92), Color.WHITE, true)
	# Sash + center stile
	b.box("go_ban_hoc_vecni", Transform3D(Basis(), Vector3(origin.x + 0.056, origin.y + 1.11, origin.z)),
		Vector3(0.020, 0.76, 0.030), c_wood_lo, c_wood_hi, true)
	b.box("go_ban_hoc_vecni", Transform3D(Basis(), Vector3(origin.x + 0.056, origin.y + 1.11, origin.z - w_cab * 0.5 + 0.020)),
		Vector3(0.020, 0.76, 0.030), c_wood_lo, c_wood_hi, true)
	b.box("go_ban_hoc_vecni", Transform3D(Basis(), Vector3(origin.x + 0.056, origin.y + 1.11, origin.z + w_cab * 0.5 - 0.020)),
		Vector3(0.020, 0.76, 0.030), c_wood_lo, c_wood_hi, true)
	# Front glass
	b.boxp("kinh_cua", Vector3(origin.x + 0.062, origin.y + 1.11, origin.z),
		Vector3(0.008, 0.70, w_cab - 0.12), Color(0.72, 0.78, 0.84), Color(0.92, 0.96, 1.0))

	# Small overhanging pitched roof: 2 wings offset along X, shedding rain East/West
	for sx: float in [-1.0, 1.0]:
		var basis_r := Basis(Vector3.BACK, -sx * 0.28)
		b.box("mai_bang_tin_nau_do", Transform3D(basis_r, Vector3(origin.x + sx * 0.068, origin.y + 1.59, origin.z)),
			Vector3(0.155, 0.022, 1.00), c_roof_lo, c_roof_hi, true)
	b.box("mai_bang_tin_nau_do", Transform3D(Basis(), Vector3(origin.x, origin.y + 1.665, origin.z)),
		Vector3(0.10, 0.030, 1.00), c_roof_lo, c_roof_hi, true)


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
	var ft := 0.052
	var fd := 0.048
	var x_frame := x_wall + dir_x * (fd * 0.5)

	b.boxp("cua_xanh_xam", Vector3(x_frame, y_bot + h * 0.5, z_c - w * 0.5 - ft * 0.5),
		Vector3(fd, h + ft, ft), c_lo, c_hi)
	b.boxp("cua_xanh_xam", Vector3(x_frame, y_bot + h * 0.5, z_c + w * 0.5 + ft * 0.5),
		Vector3(fd, h + ft, ft), c_lo, c_hi)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_frame, y_bot + h + ft * 0.5, z_c)),
		Vector3(fd + 0.02, ft, w + ft * 2.0), c_lo, c_hi, true)
	b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.048, y_bot - 0.04, z_c)),
		Vector3(0.096, 0.08, w + ft * 2.0), c_lo, c_hi, true)

	if with_security_bars:
		# 3-layer East corridor window: deep glass -> blue-grey security bars -> 4-side 'cua_xanh_xam' sash + split casement stiles
		b.boxp("kinh_cua", Vector3(x_wall + dir_x * 0.015, y_bot + h * 0.5, z_c),
			Vector3(0.016, h, w), Color(0.70, 0.72, 0.74), Color(0.88, 0.90, 0.92))
		var n_bars := maxi(5, int(round(w / 0.13)))
		for bi_s in range(1, n_bars):
			var zb_s := (z_c - w * 0.5) + w * (float(bi_s) / float(n_bars))
			b.boxp("cua_xanh_xam", Vector3(x_wall + dir_x * 0.030, y_bot + h * 0.5, zb_s),
				Vector3(0.014, h - 0.04, 0.022), Color(0.92, 0.94, 0.96), Color.WHITE)
		for by_f: float in [0.24, 0.48, 0.86]:
			b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.030, y_bot + h * by_f, z_c)),
				Vector3(0.014, 0.022, w - 0.04), Color(0.92, 0.94, 0.96), Color.WHITE, true)

		var c_sash_lo := Color(0.64, 0.65, 0.66)
		var c_sash_hi := Color(0.86, 0.87, 0.88)
		var x_sash := x_wall + dir_x * 0.046
		var fr_s := 0.036
		# 4-sided outer blue-grey sash frame inside masonry surround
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
			b.boxp("cua_xanh_xam", Vector3(x_wall + dir_x * 0.036, y_bot + h * 0.5, zm),
				Vector3(0.028, h, 0.044), c_lo, c_hi)
		b.box("cua_xanh_xam", Transform3D(Basis(), Vector3(x_wall + dir_x * 0.036, y_bot + h * 0.72, z_c)),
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


func _build_first_floor_awning(b: RefCounted, x_w: float, x_part: float, x_gable_pil_e: float, x_col_cx: float, x_e: float, z_n: float, z_s: float, z_cols: Array[float], col_size: float, y_bot: float, y_std_top: float, y_porch_top: float, std_ext: float, porch_ext: float) -> void:
	var y_eave_top := y_bot + 0.13
	var y_drip := 2.68
	var y_eave := 2.86
	var y_in_sof := 3.26
	var x_lobby_join := x_part - 0.12
	var x_out := x_e + porch_ext
	var z_out := z_s + 1.42
	var z_n_porch_join := z_cols[1] - 0.18
	var z_s_nsw_join := z_cols[2] + 0.18
	var z_n_ssw_join := z_cols[6] - 0.18
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)

	var pts_in: Array[Vector2] = [
		Vector2(x_lobby_join, z_s),
		Vector2(x_w, z_s),
		Vector2(x_w, z_n),
		Vector2(x_e, z_n),
		Vector2(x_e, z_n_porch_join),
	]
	var pts_out: Array[Vector2] = [
		Vector2(x_lobby_join, z_s + std_ext),
		Vector2(x_w - std_ext, z_s + std_ext),
		Vector2(x_w - std_ext, z_n - std_ext),
		Vector2(x_e + std_ext, z_n - std_ext),
		Vector2(x_e + std_ext, z_n_porch_join),
	]
	_emit_skirt_chain(
		b,
		pts_in,
		pts_out,
		y_bot,
		y_eave_top,
		y_std_top,
		false,
		"seno_kem_hong",
		false,
		{},
		false
	)

	for zc: float in z_cols:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_w - 0.35, y_bot - 0.055, zc)),
			Vector3(0.70, 0.11, 0.22), c_trim_lo, c_trim_hi, true)
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_w - 0.18, y_bot - 0.135, zc)),
			Vector3(0.36, 0.055, 0.22), c_trim_lo, c_trim_hi, true)

	for sgn: float in [-1.0, 1.0]:
		for x_gb: float in [x_w + 0.36, x_gable_pil_e - 0.14]:
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_gb, y_bot - 0.065, sgn * (z_s + 0.33))),
				Vector3(0.16, 0.13, 0.66), c_trim_lo, c_trim_hi, true)

	b.box("cot_trang", Transform3D(Basis(), Vector3(x_e + 0.33, y_bot - 0.06, z_cols[0])),
		Vector3(0.66, 0.12, 0.16), c_trim_lo, c_trim_hi, true)

	var z_sp0 := minf(z_n, z_n_porch_join)
	var z_sp1 := maxf(z_n, z_n_porch_join)
	if z_sp1 > z_sp0 + 0.05:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_e - 0.02, (y_bot + y_std_top) * 0.5, (z_sp0 + z_sp1) * 0.5)),
			Vector3(0.04, y_std_top - y_bot, z_sp1 - z_sp0), c_trim_lo, c_trim_hi, true)

	_emit_skirt_chain(
		b,
		[Vector2(x_e, z_s_nsw_join), Vector2(x_e, z_n_ssw_join)],
		[Vector2(x_e + std_ext, z_s_nsw_join), Vector2(x_e + std_ext, z_n_ssw_join)],
		y_bot,
		y_eave_top,
		y_std_top,
		false,
		"seno_kem_hong",
		false,
		{},
		false
	)

	for zi: int in [3, 4, 5]:
		if zi >= 0 and zi < z_cols.size():
			b.box("cot_trang", Transform3D(Basis(), Vector3(x_e + 0.33, y_bot - 0.06, z_cols[zi])),
				Vector3(0.66, 0.12, 0.16), c_trim_lo, c_trim_hi, true)

	var zc0 := minf(z_s_nsw_join, z_n_ssw_join)
	var zc1 := maxf(z_s_nsw_join, z_n_ssw_join)
	if zc1 > zc0 + 0.05:
		b.box("cot_trang", Transform3D(Basis(), Vector3(x_e - 0.02, (y_bot + y_std_top) * 0.5, (zc0 + zc1) * 0.5)),
			Vector3(0.04, y_std_top - y_bot, zc1 - zc0), c_trim_lo, c_trim_hi, true)

	_emit_east_bay_porch_canopy(
		b,
		x_e,
		x_out,
		z_n_porch_join,
		z_s_nsw_join,
		y_drip,
		y_eave,
		y_porch_top,
		y_in_sof,
		y_std_top,
		y_bot,
		std_ext,
		z_cols
	)

	_emit_porch_canopy(
		b,
		x_lobby_join,
		x_e,
		z_s,
		z_n_ssw_join,
		z_out,
		x_out,
		y_drip,
		y_eave,
		y_porch_top,
		y_in_sof,
		y_std_top,
		y_bot,
		std_ext,
		z_cols
	)


func _emit_bar_between(
	b: RefCounted,
	mat: String,
	pa: Vector3,
	pb: Vector3,
	w: float,
	h: float,
	c_lo: Color,
	c_hi: Color,
	bottom: bool
) -> void:
	var sv := pb - pa
	var sl := sv.length()
	if sl < 0.008:
		return
	var sd := sv / sl
	var sr := Vector3.UP.cross(sd)
	if sr.length() < 0.0001:
		sr = Vector3.RIGHT
	sr = sr.normalized()
	var su := sd.cross(sr).normalized()
	if su.y < 0.0:
		su = -su
		sr = sd.cross(su).normalized()
	b.box(mat, Transform3D(Basis(sr, su, sd), (pa + pb) * 0.5), Vector3(w, h, sl), c_lo, c_hi, bottom)


func _emit_tile_ridge(b: RefCounted, pa: Vector3, pb: Vector3, c_lo: Color, c_hi: Color) -> void:
	var sv := pb - pa
	var sl := sv.length()
	if sl < 0.05:
		return
	var sd := sv / sl
	var sr := Vector3.UP.cross(sd)
	if sr.length() < 0.0001:
		sr = Vector3.RIGHT
	sr = sr.normalized()
	var su := sd.cross(sr).normalized()
	if su.y < 0.0:
		su = -su
		sr = sd.cross(su).normalized()
	var bs := Basis(sr, su, sd)
	b.box("mai_ngoi_do", Transform3D(bs, (pa + pb) * 0.5 + su * 0.010),
		Vector3(0.086, 0.048, sl), c_lo, c_hi, true)
	b.box("nep_vua_xam_moc", Transform3D(bs, pb + su * 0.010),
		Vector3(0.092, 0.030, 0.045), Color(0.62, 0.62, 0.60), Color(0.84, 0.84, 0.80), true)


func _emit_console_bracket(
	b: RefCounted,
	x_e: float,
	x_out: float,
	y_in_sof: float,
	y_drip: float,
	z: float,
	c_lo: Color,
	c_hi: Color
) -> void:
	var pa := Vector3(x_e, y_in_sof - 0.058, z)
	var pb := Vector3(x_e + (x_out - x_e) * 0.72, lerpf(y_in_sof, y_drip, 0.72) - 0.058, z)
	_emit_bar_between(b, "cot_trang", pa, pb, 0.16, 0.12, c_lo, c_hi, true)


func _emit_east_bay_porch_canopy(
	b: RefCounted,
	x_e: float,
	x_out: float,
	z_a: float,
	z_b: float,
	y_drip: float,
	y_eave: float,
	y_porch_top: float,
	y_in_sof: float,
	y_std_top: float,
	y_bot: float,
	std_ext: float,
	z_cols: Array[float]
) -> void:
	var c_roof_lo := Color(0.86, 0.82, 0.84)
	var c_roof_hi := Color(1.0, 0.98, 0.96)
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)
	var c_soffit := Color(0.86, 0.87, 0.89)
	var c_band_lo := Color(0.38, 0.22, 0.19)
	var c_band_hi := Color(0.56, 0.34, 0.29)

	var y_eave_std := y_bot + 0.13
	var y_sof_std := y_bot - 0.05

	var in_pos: Array[Vector2] = [
		Vector2(x_e, z_a),
		Vector2(x_e, z_a + 0.34),
		Vector2(x_e, z_b - 0.34),
		Vector2(x_e, z_b),
	]
	var in_ry: Array[float] = [y_std_top, y_porch_top, y_porch_top, y_std_top]
	var in_sy: Array[float] = [y_bot, y_in_sof, y_in_sof, y_bot]
	var out_pos: Array[Vector2] = [
		Vector2(x_e + std_ext, z_a),
		Vector2(x_out, z_a + 0.46),
		Vector2(x_out, z_b - 0.46),
		Vector2(x_e + std_ext, z_b),
	]
	var out_ry: Array[float] = [y_eave_std, y_eave, y_eave, y_eave_std]
	var out_sy: Array[float] = [y_sof_std, y_drip, y_drip, y_sof_std]

	for k: int in range(3):
		_emit_porch_panel(
			b,
			in_pos[k], in_pos[k + 1],
			out_pos[k], out_pos[k + 1],
			in_ry[k], in_ry[k + 1],
			out_ry[k], out_ry[k + 1],
			in_sy[k], in_sy[k + 1],
			out_sy[k], out_sy[k + 1],
			c_roof_lo, c_roof_hi, c_trim_lo, c_trim_hi, c_soffit, c_band_lo, c_band_hi
		)

	for k: int in range(4):
		_emit_ridge_cap(
			b,
			Vector3(in_pos[k].x, in_ry[k], in_pos[k].y),
			Vector3(out_pos[k].x, out_ry[k], out_pos[k].y),
			0.085, 0.048, "mai_ngoi_do", c_roof_lo, c_roof_hi
		)

	# Seal both outer end profiles so the canopy meets seno_kem_hong with no open wedge.
	b.quad(
		"cot_trang",
		Vector3(in_pos[0].x, in_sy[0], in_pos[0].y),
		Vector3(out_pos[0].x, out_sy[0], out_pos[0].y),
		Vector3(out_pos[0].x, out_ry[0], out_pos[0].y),
		Vector3(in_pos[0].x, in_ry[0], in_pos[0].y),
		Vector3(0.0, 0.0, -1.0), c_trim_lo, c_trim_hi
	)
	b.quad(
		"cot_trang",
		Vector3(out_pos[3].x, out_sy[3], out_pos[3].y),
		Vector3(in_pos[3].x, in_sy[3], in_pos[3].y),
		Vector3(in_pos[3].x, in_ry[3], in_pos[3].y),
		Vector3(out_pos[3].x, out_ry[3], out_pos[3].y),
		Vector3(0.0, 0.0, 1.0), c_trim_lo, c_trim_hi
	)

	var z_mid := (z_a + z_b) * 0.5
	var z_brk: Array[float] = [z_mid]
	for k: int in [1, 2]:
		if k < z_cols.size():
			z_brk.append(z_cols[k])
	var z_lo := minf(z_a, z_b)
	var z_hi := maxf(z_a, z_b)
	for zc: float in z_brk:
		if zc <= z_lo + 0.10 or zc >= z_hi - 0.10:
			continue
		var k_brk: int = -1
		for k: int in range(3):
			var y0: float = in_pos[k].y
			var y1: float = in_pos[k + 1].y
			if zc >= minf(y0, y1) and zc <= maxf(y0, y1):
				k_brk = k
				break
		if k_brk < 0:
			continue
		var dy: float = in_pos[k_brk + 1].y - in_pos[k_brk].y
		var t: float = 0.0
		if absf(dy) > 0.001:
			t = clampf((zc - in_pos[k_brk].y) / dy, 0.0, 1.0)
		var x_out_z: float = lerpf(out_pos[k_brk].x, out_pos[k_brk + 1].x, t)
		var y_in_z: float = lerpf(in_sy[k_brk], in_sy[k_brk + 1], t)
		var y_drip_z: float = lerpf(out_sy[k_brk], out_sy[k_brk + 1], t)
		_emit_console_bracket(b, x_e, x_out_z, y_in_z, y_drip_z, zc, c_trim_lo, c_trim_hi)

	var z_sp_lo := minf(z_a, z_b)
	var z_sp_hi := maxf(z_a, z_b)
	var y_sp_bot: float = y_in_sof - 0.02
	if z_sp_hi > z_sp_lo + 0.05:
		b.box("tuong_kem_sang", Transform3D(Basis(), Vector3(x_e - 0.05, (y_sp_bot + y_porch_top) * 0.5, (z_sp_lo + z_sp_hi) * 0.5)),
			Vector3(0.10, y_porch_top - y_sp_bot, z_sp_hi - z_sp_lo), c_trim_lo, c_trim_hi, true)


func _emit_porch_canopy(
	b: RefCounted,
	x_lobby_join: float,
	x_e: float,
	z_s: float,
	z_inner: float,
	z_out: float,
	x_out: float,
	y_drip: float,
	y_eave: float,
	y_porch_top: float,
	y_in_sof: float,
	y_std_top: float,
	y_bot: float,
	std_ext: float,
	z_cols: Array[float]
) -> void:
	var c_roof_lo := Color(0.86, 0.82, 0.84)
	var c_roof_hi := Color(1.0, 0.98, 0.96)
	var c_trim_lo := Color(0.85, 0.86, 0.90)
	var c_trim_hi := Color(0.99, 0.99, 1.0)
	var c_soffit := Color(0.86, 0.87, 0.89)
	var c_band_lo := Color(0.38, 0.22, 0.19)
	var c_band_hi := Color(0.56, 0.34, 0.29)

	var y_eave_std := y_bot + 0.13
	var y_sof_std := y_bot - 0.05

	var in_pos: Array[Vector2] = [
		Vector2(x_lobby_join, z_s),
		Vector2(x_lobby_join + 0.36, z_s),
		Vector2(x_e, z_s),
		Vector2(x_e, z_inner + 0.36),
		Vector2(x_e, z_inner),
	]
	var in_ry: Array[float] = [y_std_top, y_porch_top, y_porch_top, y_porch_top, y_std_top]
	var in_sy: Array[float] = [y_bot, y_in_sof, y_in_sof, y_in_sof, y_bot]
	var out_pos: Array[Vector2] = [
		Vector2(x_lobby_join, z_s + std_ext),
		Vector2(x_lobby_join + 0.44, z_out),
		Vector2(x_out, z_out),
		Vector2(x_out, z_inner + 0.44),
		Vector2(x_e + std_ext, z_inner),
	]
	var out_ry: Array[float] = [y_eave_std, y_eave, y_eave, y_eave, y_eave_std]
	var out_sy: Array[float] = [y_sof_std, y_drip, y_drip, y_drip, y_sof_std]

	for k: int in range(4):
		_emit_porch_panel(
			b,
			in_pos[k], in_pos[k + 1],
			out_pos[k], out_pos[k + 1],
			in_ry[k], in_ry[k + 1],
			out_ry[k], out_ry[k + 1],
			in_sy[k], in_sy[k + 1],
			out_sy[k], out_sy[k + 1],
			c_roof_lo, c_roof_hi, c_trim_lo, c_trim_hi, c_soffit, c_band_lo, c_band_hi
		)

	for k: int in range(5):
		_emit_ridge_cap(
			b,
			Vector3(in_pos[k].x, in_ry[k], in_pos[k].y),
			Vector3(out_pos[k].x, out_ry[k], out_pos[k].y),
			0.095 if k == 2 else 0.085,
			0.052 if k == 2 else 0.048,
			"mai_ngoi_do", c_roof_lo, c_roof_hi
		)

	# Seal both outer end profiles so the canopy meets seno_kem_hong with no open wedge.
	b.quad(
		"cot_trang",
		Vector3(in_pos[0].x, in_sy[0], in_pos[0].y),
		Vector3(out_pos[0].x, out_sy[0], out_pos[0].y),
		Vector3(out_pos[0].x, out_ry[0], out_pos[0].y),
		Vector3(in_pos[0].x, in_ry[0], in_pos[0].y),
		Vector3(-1.0, 0.0, 0.0), c_trim_lo, c_trim_hi
	)
	b.quad(
		"cot_trang",
		Vector3(out_pos[4].x, out_sy[4], out_pos[4].y),
		Vector3(in_pos[4].x, in_sy[4], in_pos[4].y),
		Vector3(in_pos[4].x, in_ry[4], in_pos[4].y),
		Vector3(out_pos[4].x, out_ry[4], out_pos[4].y),
		Vector3(0.0, 0.0, -1.0), c_trim_lo, c_trim_hi
	)

	var z_lo := minf(z_inner, z_s)
	var z_hi := maxf(z_inner, z_s)
	var z_brk: Array[float] = []
	for zi: int in [6, 7]:
		if zi < z_cols.size():
			z_brk.append(z_cols[zi])
	z_brk.append((z_lo + z_hi) * 0.5)
	for zc: float in z_brk:
		if zc <= z_lo + 0.10 or zc >= z_hi - 0.10:
			continue
		var k_brk: int = -1
		for k: int in range(2, 4):
			var y0: float = in_pos[k].y
			var y1: float = in_pos[k + 1].y
			if zc >= minf(y0, y1) and zc <= maxf(y0, y1):
				k_brk = k
				break
		if k_brk < 0:
			continue
		var dy: float = in_pos[k_brk + 1].y - in_pos[k_brk].y
		var t: float = 0.0
		if absf(dy) > 0.001:
			t = clampf((zc - in_pos[k_brk].y) / dy, 0.0, 1.0)
		var x_out_z: float = lerpf(out_pos[k_brk].x, out_pos[k_brk + 1].x, t)
		var y_in_z: float = lerpf(in_sy[k_brk], in_sy[k_brk + 1], t)
		var y_drip_z: float = lerpf(out_sy[k_brk], out_sy[k_brk + 1], t)
		_emit_console_bracket(b, x_e, x_out_z, y_in_z, y_drip_z, zc, c_trim_lo, c_trim_hi)

	var y_sp_bot: float = y_in_sof - 0.02
	var x_sp_lo := minf(x_lobby_join, x_e)
	var x_sp_hi := maxf(x_lobby_join, x_e)
	if x_sp_hi > x_sp_lo + 0.05:
		b.box("tuong_kem_sang", Transform3D(Basis(), Vector3((x_sp_lo + x_sp_hi) * 0.5, (y_sp_bot + y_porch_top) * 0.5, z_s - 0.05)),
			Vector3(x_sp_hi - x_sp_lo, y_porch_top - y_sp_bot, 0.10), c_trim_lo, c_trim_hi, true)
	var zw_sp_lo := minf(z_inner, z_s)
	var zw_sp_hi := maxf(z_inner, z_s)
	if zw_sp_hi > zw_sp_lo + 0.05:
		b.box("tuong_kem_sang", Transform3D(Basis(), Vector3(x_e - 0.05, (y_sp_bot + y_porch_top) * 0.5, (zw_sp_lo + zw_sp_hi) * 0.5)),
			Vector3(0.10, y_porch_top - y_sp_bot, zw_sp_hi - zw_sp_lo), c_trim_lo, c_trim_hi, true)


func _emit_porch_panel(
	b: RefCounted,
	ia: Vector2,
	ib: Vector2,
	oa: Vector2,
	ob: Vector2,
	y_in_a: float,
	y_in_b: float,
	y_out_a: float,
	y_out_b: float,
	y_sof_in_a: float,
	y_sof_in_b: float,
	y_sof_out_a: float,
	y_sof_out_b: float,
	c_roof_lo: Color,
	c_roof_hi: Color,
	c_trim_lo: Color,
	c_trim_hi: Color,
	c_soffit: Color,
	c_band_lo: Color,
	c_band_hi: Color
) -> void:
	var edge := ob - oa
	var edge_len := edge.length()
	if edge_len < 0.12:
		return
	var inner_len := (ib - ia).length()
	if inner_len < 0.12:
		return

	var ia3 := Vector3(ia.x, y_in_a, ia.y)
	var ib3 := Vector3(ib.x, y_in_b, ib.y)
	var oa3 := Vector3(oa.x, y_out_a, oa.y)
	var ob3 := Vector3(ob.x, y_out_b, ob.y)
	var n_roof := (ib3 - ia3).cross(oa3 - ia3)
	if n_roof.length() < 0.000001:
		return
	n_roof = n_roof.normalized()
	if n_roof.y < 0.0:
		n_roof = -n_roof
	b.quad("mai_ngoi_do", ia3, ib3, ob3, oa3, n_roof, c_roof_lo, c_roof_hi)

	var dir2 := edge / edge_len
	var dir3 := Vector3(dir2.x, 0.0, dir2.y)
	var n2 := Vector2(dir2.y, -dir2.x)
	var mid_o2 := (oa + ob) * 0.5
	var mid_i2 := (ia + ib) * 0.5
	if n2.dot(mid_o2 - mid_i2) < 0.0:
		n2 = -n2
	var n_out := Vector3(n2.x, 0.0, n2.y)

	var in_dir := Vector2((ia - oa).x, (ia - oa).y)
	if in_dir.length() < 0.001:
		in_dir = Vector2(-1.0, 0.0)
	else:
		in_dir = in_dir.normalized()
	var in_dir3 := Vector3(in_dir.x, 0.0, in_dir.y)
	var ia_in := ia + in_dir * 0.08
	var ib_in := ib + in_dir * 0.08

	var proj_d := maxf(0.35, ((oa - ia).length() + (ob - ib).length()) * 0.5)
	var t_mid := clampf(1.0 - 0.24 / proj_d, 0.0, 1.0)
	var mid_a := ia_in.lerp(oa, t_mid)
	var mid_b := ib_in.lerp(ob, t_mid)
	var y_ma := lerpf(y_sof_in_a, y_sof_out_a, t_mid)
	var y_mb := lerpf(y_sof_in_b, y_sof_out_b, t_mid)
	var up_off := Vector3(0.0, 0.045, 0.0)
	var ia_s := Vector3(ia_in.x, y_sof_in_a, ia_in.y)
	var ib_s := Vector3(ib_in.x, y_sof_in_b, ib_in.y)
	var ma_s := Vector3(mid_a.x, y_ma, mid_a.y)
	var mb_s := Vector3(mid_b.x, y_mb, mid_b.y)
	var oa_s := Vector3(oa.x, y_sof_out_a, oa.y)
	var ob_s := Vector3(ob.x, y_sof_out_b, ob.y)

	var n_gam := (mb_s - ia_s).cross(ib_s - ia_s)
	if n_gam.length_squared() < 0.0000000001:
		n_gam = Vector3.DOWN
	else:
		n_gam = n_gam.normalized()
		if n_gam.y > 0.0:
			n_gam = -n_gam
	var n_vien := (ob_s - ma_s).cross(mb_s - ma_s)
	if n_vien.length_squared() < 0.0000000001:
		n_vien = Vector3.DOWN
	else:
		n_vien = n_vien.normalized()
		if n_vien.y > 0.0:
			n_vien = -n_vien
	b.quad("gam_sanh_ram", ia_s, ib_s, mb_s, ma_s, n_gam, c_soffit, c_soffit)
	b.quad("vien_gam_do_nau", ma_s, mb_s, ob_s, oa_s, n_vien, c_band_lo, c_band_hi)

	b.quad("gam_sanh_ram", ia_s + up_off, ib_s + up_off, mb_s + up_off, ma_s + up_off, -n_gam, c_soffit, c_soffit)
	b.quad("vien_gam_do_nau", ma_s + up_off, mb_s + up_off, ob_s + up_off, oa_s + up_off, -n_vien, c_band_lo, c_band_hi)

	var n_in := (ib_s - ia_s).cross(up_off)
	if n_in.length_squared() < 0.0000000001:
		n_in = in_dir3
	else:
		n_in = n_in.normalized()
		if n_in.dot(in_dir3) < 0.0:
			n_in = -n_in
	b.quad("gam_sanh_ram", ia_s, ib_s, ib_s + up_off, ia_s + up_off, n_in, c_soffit, c_soffit)

	var n_of := (ob_s - oa_s).cross(up_off)
	if n_of.length_squared() < 0.0000000001:
		n_of = -in_dir3
	else:
		n_of = n_of.normalized()
		if n_of.dot(in_dir3) > 0.0:
			n_of = -n_of
	b.quad("vien_gam_do_nau", oa_s, ob_s, ob_s + up_off, oa_s + up_off, n_of, c_band_lo, c_band_hi)

	var n_sa := (ma_s - ia_s).cross(up_off)
	if n_sa.length_squared() < 0.0000000001:
		n_sa = -dir3
	else:
		n_sa = n_sa.normalized()
		if n_sa.dot(dir3) > 0.0:
			n_sa = -n_sa
	b.quad("gam_sanh_ram", ia_s, ma_s, ma_s + up_off, ia_s + up_off, n_sa, c_soffit, c_soffit)
	b.quad("vien_gam_do_nau", ma_s, oa_s, oa_s + up_off, ma_s + up_off, n_sa, c_band_lo, c_band_hi)

	var n_sb := (mb_s - ib_s).cross(up_off)
	if n_sb.length_squared() < 0.0000000001:
		n_sb = dir3
	else:
		n_sb = n_sb.normalized()
		if n_sb.dot(dir3) < 0.0:
			n_sb = -n_sb
	b.quad("gam_sanh_ram", ib_s, mb_s, mb_s + up_off, ib_s + up_off, n_sb, c_soffit, c_soffit)
	b.quad("vien_gam_do_nau", mb_s, ob_s, ob_s + up_off, mb_s + up_off, n_sb, c_band_lo, c_band_hi)

	b.quad(
		"diem_mai_reu",
		Vector3(oa.x, y_sof_out_a - 0.005, oa.y),
		Vector3(ob.x, y_sof_out_b - 0.005, ob.y),
		Vector3(ob.x, y_out_b - 0.022, ob.y),
		Vector3(oa.x, y_out_a - 0.022, oa.y),
		n_out,
		Color(0.72, 0.55, 0.50), Color(0.92, 0.78, 0.70)
	)

	_emit_bar_between(
		b,
		"nep_vua_xam_moc",
		Vector3(oa.x, y_out_a - 0.011, oa.y) + n_out * 0.006,
		Vector3(ob.x, y_out_b - 0.011, ob.y) + n_out * 0.006,
		0.075, 0.022,
		Color(0.62, 0.62, 0.60), Color(0.84, 0.84, 0.80),
		true
	)

	b.box("nep_vua_xam_moc", Transform3D(Basis(Vector3.UP, atan2(dir2.x, dir2.y)),
		Vector3(mid_i2.x, (y_in_a + y_in_b) * 0.5 + 0.03, mid_i2.y)),
		Vector3(0.05, 0.06, inner_len), Color(0.62, 0.62, 0.60), Color(0.84, 0.84, 0.80), true)

	if absf(y_out_a - y_out_b) < 0.02:
		var n_boss := maxi(1, int(round(edge_len / 1.12)))
		for bi: int in range(n_boss + 1):
			var u := float(bi) / float(n_boss)
			var p_s := ia3.lerp(ib3, u)
			var p_e := oa3.lerp(ob3, u) + n_out * 0.035
			_emit_tile_ridge(b, p_s, p_e, c_roof_lo, c_roof_hi)

		var n_ribs := maxi(2, int(round(edge_len / 0.28)))
		for ri: int in range(n_ribs + 1):
			var u2 := float(ri) / float(n_ribs)
			var r_s := ia3.lerp(ib3, u2) + n_roof * 0.008
			var r_e := oa3.lerp(ob3, u2) + n_roof * 0.008
			_emit_bar_between(b, "mai_ngoi_do", r_s, r_e, 0.052, 0.026, c_roof_lo, c_roof_hi, true)


func _emit_ridge_cap(
	b: RefCounted,
	pa: Vector3,
	pb: Vector3,
	w: float,
	h: float,
	mat: String,
	c_lo: Color,
	c_hi: Color
) -> void:
	var sv := pb - pa
	var sl := sv.length()
	if sl < 0.18:
		return
	var sd := sv / sl
	var sr := Vector3.UP.cross(sd).normalized()
	var su := sd.cross(sr).normalized()
	if su.y < 0.0:
		su = -su
	b.box("nep_vua_xam_moc", Transform3D(Basis(sr, su, sd), (pa + pb) * 0.5 + su * 0.010),
		Vector3(w + 0.025, h * 0.55, sl), Color(0.62, 0.62, 0.60), Color(0.84, 0.84, 0.80), true)
	b.box(mat, Transform3D(Basis(sr, su, sd), (pa + pb) * 0.5 + su * 0.030),
		Vector3(w, h, sl), c_lo, c_hi, true)


func _emit_fascia_edge_mouldings(
	b: RefCounted,
	oa: Vector2,
	ob: Vector2,
	n_fascia: Vector3,
	y_eave_top: float
) -> void:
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


func _build_rainwater_downspouts(b: RefCounted, x_wall_w: float, x_col_e: float, z_wall_s: float, z_col_s: float, z_cols: Array[float], y_top: float, overhang: float, y_awn_bot: float, y_awn_std_top: float, y_porch_top: float) -> void:
	var c_pvc_lo := Color(0.76, 0.78, 0.82)
	var c_clamp_lo := Color(0.56, 0.62, 0.72)

	# 1. West gable corners (NW & SW) -> full-height white PVC downspouts into West trench
	for sgn: float in [-1.0, 1.0]:
		var y_hop := y_top - 0.16
		var y_knee := y_top - 0.58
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

	# 2. East facade: ZERO white PVC on the 2 North stairwell columns (z_cols[1], z_cols[2])
	if z_cols.size() >= 8:
		var y_hop_e := y_top - 0.16
		var y_knee_e := y_top - 0.58

		# (a) NE corner column (z_cols[0]) -> upper roof-to-seno pipe + lower pipe tucked on North side
		var z_ne: float = z_cols[0]
		var x_ne := x_col_e + 0.046
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_col_e + overhang + 0.04, y_hop_e - 0.08, z_ne)), 10, 0.056, 0.092, 0.15, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_ne, y_knee_e, z_ne), Vector3(x_col_e + overhang + 0.04, y_hop_e - 0.07, z_ne), 0.045, c_pvc_lo)
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_ne, y_awn_std_top, z_ne)), 10, 0.045, 0.045, y_knee_e - y_awn_std_top, c_pvc_lo, Color.WHITE, true)
		b.prism("cot_trang", Transform3D(Basis(), Vector3(x_ne, y_awn_std_top, z_ne)), 10, 0.072, 0.065, 0.042, c_pvc_lo, Color.WHITE, true)
		var x_ne_lo := x_col_e - 0.16
		var z_ne_lo := -z_wall_s - 0.04
		var y_ne_top_el := y_awn_bot - 0.16
		b.prism("nhua_pvc_trang", Transform3D(Basis(), Vector3(x_ne_lo, 0.43, z_ne_lo)), 10, 0.043, 0.043, y_ne_top_el - 0.43, c_pvc_lo, Color.WHITE, true)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_ne_lo, y_ne_top_el, z_ne_lo), Vector3(x_ne_lo - 0.11, y_awn_bot + 0.01, z_ne_lo - 0.08), 0.042, c_pvc_lo)
		for y_cl_ne: float in [1.05, 1.95, 2.85, 5.10, 6.70, 8.30, 9.80]:
			if y_cl_ne < y_knee_e - 0.15 and (y_cl_ne < y_ne_top_el - 0.12 or y_cl_ne > y_awn_std_top + 0.15):
				_emit_round_pipe_clamp(b, "inox_bong", x_ne_lo, y_cl_ne, z_ne_lo, 0.044, -1.0, c_clamp_lo)
		_emit_round_pipe_seg(b, "nhua_pvc_trang", Vector3(x_ne_lo, 0.43, z_ne_lo), Vector3(x_ne_lo - 0.12, 0.30, z_ne_lo - 0.06), 0.042, c_pvc_lo, true)

		# (b) South stairwell (bi = 6, p07): ZERO on right column z_cols[6]; 1 slim cream downspout on SE corner z_cols[7]
		var x_pe := x_col_e - 0.02
		var z_pe := z_col_s - 0.195
		var c_kem := Color(0.90, 0.86, 0.76)
		b.prism("tuong_kem_sang", Transform3D(Basis(), Vector3(x_pe, y_porch_top, z_pe)), 10, 0.038, 0.038, y_top - 0.58 - y_porch_top, c_kem, Color.WHITE, true)
		b.prism("tuong_kem_sang", Transform3D(Basis(), Vector3(x_pe, 0.46, z_pe)), 10, 0.036, 0.036, 3.18 - 0.46, c_kem, Color.WHITE, true)
		_emit_round_pipe_seg(b, "tuong_kem_sang", Vector3(x_pe, 3.18, z_pe), Vector3(x_pe + 0.10, 3.06, z_pe + 0.06), 0.036, c_kem, true)
		for y_cl_se: float in [0.95, 1.85, 2.75]:
			_emit_round_pipe_clamp(b, "tuong_kem_sang", x_pe, y_cl_se, z_pe, 0.038, -1.0, c_kem)
		for y_cl_se2: float in [y_porch_top + 0.55, y_porch_top + 1.85, y_top - 1.05]:
			if y_cl_se2 < y_top - 0.72:
				_emit_round_pipe_clamp(b, "tuong_kem_sang", x_pe, y_cl_se2, z_pe, 0.038, -1.0, c_kem)

	# 3. 2 Straight-vertical West grey PVC seno downspouts ('ong_pvc_xam') into mortar collar on apron
	if z_cols.size() >= 6:
		var west_pipe_z: Array[float] = [z_cols[2] + 0.18, z_cols[5] - 0.18]
		for z_wp: float in west_pipe_z:
			var x_wp := x_wall_w - 0.055
			b.prism("ong_pvc_xam", Transform3D(Basis(), Vector3(x_wp, y_awn_bot - 0.11, z_wp)),
				10, 0.048, 0.078, 0.11, Color(0.74, 0.76, 0.78), Color.WHITE, true)
			b.prism("ong_pvc_xam", Transform3D(Basis(), Vector3(x_wp, 0.118, z_wp)),
				10, 0.045, 0.045, y_awn_bot - 0.228, Color(0.78, 0.80, 0.82), Color.WHITE, false)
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
