@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Cụm Cột Cờ Đôi Inox Lễ Đài Quốc Kỳ & Đảng Kỳ (Tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5224.jpg, IMG_5219.jpg, IMG_5221.jpg, IMG_5222.jpg.
## Hệ quy chiếu chuẩn: 1 u = 1 m = 32 texels, Origin (0, 0, 0) tại tâm mặt đáy bệ tiếp đất (min_y = 0.0),
## mặt trước hướng +Z (nhìn từ sân +Z vào lễ đài -Z: bên trái -X là Đảng kỳ búa liềm vàng, bên phải +X là Quốc kỳ sao vàng).
## Tương thích 100% gl_compatibility / WebGL2 (Zero-Repack StageLoader), 0 class_name, 0 _process, 0 wind sway, 0 RID leak.

@export_range(4.50, 9.00, 0.05) var pole_height: float = 6.80:
	set(v):
		pole_height = clampf(v, 4.50, 9.00)
		_queue()

@export_range(0.80, 2.40, 0.02) var pole_spacing: float = 1.40:
	set(v):
		pole_spacing = clampf(v, 0.80, 2.40)
		_queue()

@export_range(1.60, 3.20, 0.02) var pedestal_width: float = 2.20:
	set(v):
		pedestal_width = clampf(v, 1.60, 3.20)
		_queue()

@export_range(0.30, 0.72, 0.01) var outrigger_length: float = 0.49:
	set(v):
		outrigger_length = clampf(v, 0.30, 0.72)
		_queue()

@export_range(0.80, 1.80, 0.02) var flag_length: float = 1.20:
	set(v):
		flag_length = clampf(v, 0.80, 1.80)
		_queue()

@export_range(0.55, 1.20, 0.02) var flag_height: float = 0.80:
	set(v):
		flag_height = clampf(v, 0.55, 1.20)
		_queue()

@export var show_pedestal: bool = true:
	set(v):
		show_pedestal = v
		_queue()

@export var show_flags: bool = true:
	set(v):
		show_flags = v
		_queue()

@export var show_party_flag: bool = true:
	set(v):
		show_party_flag = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var span_x: float = maxf(pedestal_width if show_pedestal else (pole_spacing + 0.30), pole_spacing + 0.80)
	var z_min: float = -0.19 if show_pedestal else -0.14
	var pole_z: float = 0.02 if show_pedestal else 0.0
	var z_max: float = pole_z + outrigger_length
	var local_rect := Rect2(-span_x * 0.5, z_min, span_x, z_max - z_min)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = Kit.materials().duplicate()

	# Bảng vật liệu 4-tone hue-shifted chuẩn SPEC_ITEMS.json & thực địa (32 texels/unit, chống cháy ACES góc -Z, 0 RID leak)
	mats["inox_304"] = Kit._smat(11, ["#353e4d", "#515d6e", "#727f91", "#96a2b3"], {
		"texel": 32.0, "rough": 0.40, "spec": 0.38, "bump": 0.02,
	})
	mats["inox_collar"] = Kit._smat(11, ["#2b3340", "#455061", "#657285", "#8a96a8"], {
		"texel": 32.0, "rough": 0.44, "spec": 0.34, "bump": 0.03,
	})
	mats["galvanized_steel"] = Kit._smat(11, ["#3c434f", "#586170", "#778191", "#98a2b0"], {
		"texel": 32.0, "rough": 0.50, "spec": 0.34, "bump": 0.04,
	})
	mats["puli_wheel"] = Kit._smat(11, ["#1f242e", "#343b4a", "#4e5869", "#6e798c"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.36, "bump": 0.04,
	})
	mats["day_du_trang"] = Kit._smat(11, ["#5c6370", "#7c8492", "#9ea6b4", "#c0c4be"], {
		"texel": 32.0, "rough": 0.88, "spec": 0.08, "bump": 0.10,
	})
	mats["co_do_vai"] = Kit._smat(11, ["#61121b", "#941c24", "#c7282b", "#e63e36"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.14, "bump": 0.03,
	})
	mats["co_vien_do_dam"] = Kit._smat(11, ["#4a0d14", "#75151c", "#a32024", "#c9312c"], {
		"texel": 32.0, "rough": 0.82, "spec": 0.12, "bump": 0.04,
	})
	mats["sao_vang"] = Kit._smat(11, ["#855512", "#b57d19", "#dfa825", "#f2cf46"], {
		"texel": 32.0, "rough": 0.52, "spec": 0.30, "bump": 0.03,
	})
	mats["be_be_tong_kem"] = Kit._smat(11, ["#595c66", "#787b86", "#989aa3", "#b2b1a8"], {
		"texel": 32.0, "rough": 0.90, "spec": 0.06, "bump": 0.04,
	})
	mats["be_da_mai_sang"] = Kit._smat(14, ["#4a4f58", "#686e78", "#888e96", "#a8ada9"], {
		"texel": 32.0, "course": 0.0, "rough": 0.62, "spec": 0.18, "bump": 0.06,
	})
	mats["vien_gach_do_le_dai"] = Kit._smat(14, ["#542224", "#7e3530", "#a84c40", "#c46a57"], {
		"texel": 32.0, "course": 12.8, "rough": 0.76, "spec": 0.14, "bump": 0.08,
	})
	b.mats = mats

	var col_inox_lo := Color(0.75, 0.77, 0.83)
	var col_inox_hi := Color(0.84, 0.86, 0.90)
	var col_base_lo := Color(0.75, 0.75, 0.80)
	var col_base_hi := Color(0.86, 0.86, 0.85)

	# -------------------------------------------------------------------------
	# 1. BỆ LỄ ĐÀI CỘT CỜ (Bệ bê tông trắng kem nắp đá mài + viền chân gạch đỏ + thanh giằng thép hộp sau)
	# -------------------------------------------------------------------------
	var y_mount: float = 0.0
	var pole_z: float = 0.0
	var half_ped_w: float = maxf(pedestal_width * 0.5, pole_spacing * 0.5 + 0.22)

	if show_pedestal:
		pole_z = 0.020
		# Đế viền gạch đỏ tiếp sàn y = 0.000 .. 0.034 (bottom = true 100%)
		_box_span(b, "vien_gach_do_le_dai", -half_ped_w, half_ped_w, 0.0, 0.034, -0.190, 0.230, col_base_lo, col_base_hi, true)
		# Thân bệ bê tông sơn kem trắng sạch đúng thực địa IMG_5224 / IMG_5219 (y = 0.034 .. 0.132)
		_box_span(b, "be_be_tong_kem", -(half_ped_w - 0.035), half_ped_w - 0.035, 0.034, 0.132, -0.162, 0.202, col_base_lo, col_base_hi, true)
		# Tấm nắp bệ đá mài granito sáng đua gờ chắn nước (y = 0.132 .. 0.160, bottom = true)
		_box_span(b, "be_da_mai_sang", -(half_ped_w - 0.012), half_ped_w - 0.012, 0.132, 0.160, -0.178, 0.218, col_base_lo, col_base_hi, true)

		# Thanh giằng thép hộp mạ kẽm 25x25mm chạy dọc mặt sau bệ (sát thực tế IMG_5222 & IMG_5221)
		var rail_hw: float = half_ped_w - 0.06
		_box_span(b, "galvanized_steel", -rail_hw, rail_hw, 0.072, 0.098, -0.188, -0.163, col_inox_lo, col_inox_hi, true)
		for bx_f: float in [-pole_spacing * 0.5, 0.0, pole_spacing * 0.5]:
			_box_span(b, "galvanized_steel", bx_f - 0.018, bx_f + 0.018, 0.034, 0.126, -0.189, -0.161, col_inox_lo, col_inox_hi, true)

		y_mount = 0.160

	# -------------------------------------------------------------------------
	# 2. CẶP 2 CỘT CỜ INOX 304 SÁNG BÓNG THUÔN 3 BẬC (Cách nhau pole_spacing = 1.40 m dọc trục X)
	#    - Cột trái (-X): Đảng kỳ búa liềm vàng
	#    - Cột phải (+X): Quốc kỳ đỏ sao vàng 5 cánh
	# -------------------------------------------------------------------------
	for idx: int in range(2):
		var is_right_pole: bool = (idx == 1)
		var side_sign: float = 1.0 if is_right_pole else -1.0
		var px: float = side_sign * (pole_spacing * 0.5)

		_build_single_flagpole(b, px, pole_z, y_mount, is_right_pole, col_inox_lo, col_inox_hi)

	root.add_child(b.commit("CotCoInoxSanTruongMesh", true))


func _build_single_flagpole(
	b: Builder,
	px: float,
	pz: float,
	y_mount: float,
	is_right_pole: bool,
	col_lo: Color,
	col_hi: Color
) -> void:
	# 2.1. Bản đế mặt bích inox vuông vát cạnh + 4 bu-lông neo M14 + 4 bản gân tam giác tăng cứng
	var plate_h: float = 0.016
	var plate_y1: float = y_mount + plate_h
	_emit_chamfered_flange(b, "inox_collar", Vector3(px, y_mount, pz), 0.118, plate_h, 0.026, col_lo, col_hi)

	# 4 cụm bu-lông neo inox M14 (long đen tròn + đai ốc lục giác + đầu ren)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var bolt_p := Vector3(px + sx * 0.080, plate_y1, pz + sz * 0.080)
			b.prism("inox_collar", Transform3D(Basis.IDENTITY, bolt_p), 10, 0.016, 0.015, 0.004, col_lo, col_hi, true)
			b.prism("inox_304", Transform3D(Basis.IDENTITY, bolt_p + Vector3(0.0, 0.004, 0.0)), 6, 0.011, 0.011, 0.011, col_lo, col_hi, true)
			b.prism("inox_collar", Transform3D(Basis.IDENTITY, bolt_p + Vector3(0.0, 0.015, 0.0)), 8, 0.0055, 0.005, 0.012, col_lo, col_hi, true)

	# 4 bản gân tam giác tăng cứng hàn đối xứng chữ thập (+X, -X, +Z, -Z) đúng IMG_5224
	for g_idx: int in range(4):
		var g_yaw: float = float(g_idx) * PI * 0.5
		_emit_gusset_plate(b, "inox_collar", Vector2(px, pz), g_yaw, plate_y1, plate_y1 + 0.165, 0.038, 0.106, 0.044, 0.010, col_lo, col_hi)

	# 2.2. Thân cột ống inox 304 thuôn 3 bậc (Ø 0.090m -> Ø 0.072m -> Ø 0.054m) + Quả châu inox đỉnh tại y = pole_height
	var r1: float = 0.045
	var r2: float = 0.036
	var r3: float = 0.027

	var finial_h: float = 0.148
	var mast_top_y: float = maxf(plate_y1 + 1.80, pole_height - finial_h)
	var mast_span: float = mast_top_y - plate_y1

	var y_s1: float = plate_y1 + mast_span * 0.365
	var y_s1_end: float = y_s1 + 0.085
	var y_s2: float = plate_y1 + mast_span * 0.690
	var y_s2_end: float = y_s2 + 0.075

	# Bậc 1 (Ø 90mm), bậc 2 (Ø 72mm), bậc 3 (Ø 54mm) quét tròn xoay 16 cạnh mượt sáng
	var mast_profile: Array[Vector2] = [
		Vector2(0.058, 0.0),
		Vector2(0.056, 0.022),
		Vector2(r1, 0.030),
		Vector2(r1, y_s1 - plate_y1),
		Vector2(r2, y_s1_end - plate_y1),
		Vector2(r2, y_s2 - plate_y1),
		Vector2(r3, y_s2_end - plate_y1),
		Vector2(r3, mast_top_y - plate_y1),
	]
	_add_revolved_profile(b, "inox_304", Vector3(px, plate_y1, pz), mast_profile, 16, true, true, col_lo, col_hi)

	# 2 vòng măng-xông côn thu bậc hàn nổi sắc nét tại điểm chuyển bậc 1->2 và 2->3 (thấy rất rõ trong IMG_5219)
	var collar1_prof: Array[Vector2] = [
		Vector2(r1 + 0.001, 0.0),
		Vector2(r1 + 0.006, 0.012),
		Vector2(r1 + 0.006, 0.032),
		Vector2(r2 + 0.004, 0.078),
		Vector2(r2 + 0.001, 0.090),
	]
	_add_revolved_profile(b, "inox_collar", Vector3(px, y_s1 - 0.005, pz), collar1_prof, 16, true, true, col_lo, col_hi)

	var collar2_prof: Array[Vector2] = [
		Vector2(r2 + 0.001, 0.0),
		Vector2(r2 + 0.005, 0.010),
		Vector2(r2 + 0.005, 0.028),
		Vector2(r3 + 0.004, 0.070),
		Vector2(r3 + 0.001, 0.080),
	]
	_add_revolved_profile(b, "inox_collar", Vector3(px, y_s2 - 0.004, pz), collar2_prof, 16, true, true, col_lo, col_hi)

	# Quả châu inox đỉnh tròn bóng + cổ đế tiện (y = mast_top_y .. pole_height chính xác tới milimét)
	var ball_r: float = 0.046
	var neck_h: float = 0.038
	var tip_h: float = 0.018
	var ball_cy: float = finial_h - tip_h - ball_r
	var finial_prof: Array[Vector2] = [
		Vector2(r3 + 0.005, 0.0),
		Vector2(r3 + 0.005, 0.012),
		Vector2(0.016, 0.022),
		Vector2(0.018, neck_h),
	]
	var ball_steps: int = 8
	for bi: int in range(ball_steps + 1):
		var ang_b: float = lerpf(-PI * 0.42, PI * 0.46, float(bi) / float(ball_steps))
		finial_prof.append(Vector2(maxf(0.004, cos(ang_b) * ball_r), ball_cy + sin(ang_b) * ball_r))
	finial_prof.append(Vector2(0.002, finial_h))
	_add_revolved_profile(b, "inox_304", Vector3(px, mast_top_y, pz), finial_prof, 16, true, true, col_hi, col_hi)

	# 2.3. Khung tay vươn ngang + thanh giằng chéo chữ A trên đỉnh cột (chuẩn thực địa IMG_5219 & IMG_5221)
	var y_arm: float = pole_height - 0.215
	var z_arm_end: float = pz + outrigger_length

	# Ống tay ngang inox Ø 26mm vươn về phía trước (+Z)
	_emit_tube_segment(
		b, "inox_304",
		Vector3(px, y_arm, pz + r3 * 0.65),
		Vector3(px, y_arm, z_arm_end),
		0.013, 0.013, 10, col_lo, col_hi, false, true
	)
	# Đai kẹp hàn tay ngang vào thân cột bậc 3
	_add_revolved_profile(
		b, "inox_collar", Vector3(px, y_arm - 0.022, pz),
		[Vector2(r3 + 0.005, 0.0), Vector2(r3 + 0.005, 0.044)],
		14, true, true, col_lo, col_hi
	)

	# Thanh giằng chéo inox Ø 20mm vươn từ dưới cổ cột (y_arm - 0.19) xuyên qua điểm tựa giữa vút lên đầu mút (y_arm + 0.105) đúng y hệt IMG_5219
	var brace_p0 := Vector3(px, y_arm - 0.185, pz + r3 * 0.70)
	var brace_p1 := Vector3(px, y_arm + 0.102, z_arm_end - 0.004)
	_emit_tube_segment(b, "inox_304", brace_p0, brace_p1, 0.010, 0.010, 10, col_lo, col_hi, false, true)

	# Đai kẹp chân thanh giằng dưới + thanh chốt đứng khóa đầu mút ngoài + bản mã liên kết điểm giao giữa
	_add_revolved_profile(
		b, "inox_collar", Vector3(px, y_arm - 0.205, pz),
		[Vector2(r3 + 0.0045, 0.0), Vector2(r3 + 0.0045, 0.038)],
		14, true, true, col_lo, col_hi
	)
	var z_tie_tip: float = z_arm_end - 0.022
	var t_tip: float = (z_tie_tip - brace_p0.z) / maxf(0.05, brace_p1.z - brace_p0.z)
	var y_brace_at_tip: float = lerpf(brace_p0.y, brace_p1.y, t_tip)
	_emit_tube_segment(
		b, "inox_collar",
		Vector3(px, y_arm, z_tie_tip),
		Vector3(px, y_brace_at_tip, z_tie_tip),
		0.0075, 0.0075, 8, col_lo, col_hi, false, false
	)
	var z_cross: float = lerpf(brace_p0.z, brace_p1.z, (y_arm - brace_p0.y) / maxf(0.05, brace_p1.y - brace_p0.y))
	_box_span(b, "inox_collar", px - 0.015, px + 0.015, y_arm - 0.016, y_arm + 0.016, z_cross - 0.018, z_cross + 0.018, col_lo, col_hi, true)

	# 2.4. Cụm 2 ròng rọc Puli (1 puli treo đầu mút tay vươn + 1 puli dẫn hướng sát cổ cột)
	var z_puli_out: float = z_arm_end - 0.028
	var y_puli_out: float = y_arm - 0.036
	_emit_pulley_block(b, Vector3(px, y_puli_out, z_puli_out), 0.024, col_lo, col_hi)

	var z_puli_in: float = pz + r3 + 0.024
	var y_puli_in: float = y_arm - 0.042
	_emit_pulley_block(b, Vector3(px, y_puli_in, z_puli_in), 0.020, col_lo, col_hi)

	# Khuyên tròn dẫn dây giữa thân cột (tại y_s1_end + 0.03)
	var y_guide_mid: float = y_s1_end + 0.035
	_emit_torus_ring(b, "inox_collar", Vector3(px, y_guide_mid, pz + r2 + 0.016), Vector3.RIGHT, 0.015, 0.004, 10, 6, col_hi)

	# 2.5. Tay khóa dây inox 2 sừng (cleat) & Cuộn dây dù trắng quấn 11 vòng quanh thân cột (đúng thực địa IMG_5222)
	var y_cleat: float = plate_y1 + clampf(mast_span * 0.20, 1.05, 1.32)
	var z_cleat: float = pz + r1 + 0.026
	# Chân chạc chữ V hàn tay khóa dây vào mặt trước thân cột
	_emit_tube_segment(b, "inox_collar", Vector3(px, y_cleat - 0.038, pz + r1 * 0.85), Vector3(px, y_cleat - 0.028, z_cleat), 0.008, 0.007, 8, col_lo, col_hi, false, true)
	_emit_tube_segment(b, "inox_collar", Vector3(px, y_cleat + 0.038, pz + r1 * 0.85), Vector3(px, y_cleat + 0.028, z_cleat), 0.008, 0.007, 8, col_lo, col_hi, false, true)
	# Thanh sừng đôi tay khóa dây dài 0.20m
	_emit_tube_segment(b, "inox_304", Vector3(px, y_cleat - 0.098, z_cleat), Vector3(px, y_cleat + 0.098, z_cleat), 0.0055, 0.0055, 8, col_lo, col_hi, true, true)

	# Cuộn 11 vòng dây dù trắng quấn khít quanh ống bậc 1 (IMG_5222.jpg) + vòng chằng qua tay khóa + đầu dây rủ
	var wrap_count: int = 11
	var wrap_y0: float = y_cleat - 0.21
	var wrap_step: float = 0.038
	for wi: int in range(wrap_count):
		var wy: float = wrap_y0 + float(wi) * wrap_step
		var tilt_x: float = 0.09 if (wi % 2 == 0) else -0.06
		var ring_axis := Vector3(tilt_x, 1.0, 0.08).normalized()
		_emit_torus_ring(b, "day_du_trang", Vector3(px, wy, pz), ring_axis, r1 + 0.0058, 0.0062, 14, 6, Color.WHITE)

	# Cụm vòng dây khóa số 8 ôm tay khóa dây + đuôi dây buông ngắn sát cột
	_emit_torus_ring(b, "day_du_trang", Vector3(px, y_cleat + 0.032, z_cleat), Vector3.BACK, 0.016, 0.0058, 10, 6, Color.WHITE)
	_emit_torus_ring(b, "day_du_trang", Vector3(px, y_cleat - 0.032, z_cleat), Vector3.BACK, 0.016, 0.0058, 10, 6, Color.WHITE)
	_emit_tube_segment(
		b, "day_du_trang",
		Vector3(px + 0.014, wrap_y0, pz + r1 + 0.007),
		Vector3(px + 0.022, wrap_y0 - 0.19, pz + r1 + 0.009),
		0.0052, 0.0044, 6, Color(0.90, 0.90, 0.92), Color.WHITE, true, true
	)

	# 2.6. Hệ dây cáp / dây dù trắng kéo cờ (cặp dây chéo đôi từ puli đầu mút về cuộn dây + nhánh dẫn dọc thân cột)
	var rope_top_anchor := Vector3(px, y_puli_out - 0.018, z_puli_out)
	var rope_bot_anchor := Vector3(px, wrap_y0 + float(wrap_count - 1) * wrap_step, pz + r1 + 0.007)

	# Nhánh dây chéo đôi song song như thấy rõ trong IMG_5219 & IMG_5221
	_emit_tube_segment(
		b, "day_du_trang",
		rope_top_anchor + Vector3(-0.007, 0.0, 0.0),
		rope_bot_anchor + Vector3(-0.011, 0.0, 0.004),
		0.0046, 0.0046, 6, Color(0.92, 0.92, 0.94), Color.WHITE, true, true
	)
	_emit_tube_segment(
		b, "day_du_trang",
		rope_top_anchor + Vector3(0.007, 0.0, -0.008),
		rope_bot_anchor + Vector3(0.011, -0.03, 0.004),
		0.0046, 0.0046, 6, Color(0.90, 0.90, 0.93), Color.WHITE, true, true
	)
	# Nhánh ngang dưới tay vươn từ puli ngoài về puli cổ cột + nhánh chạy dọc thân cột xuống khuyên dẫn hướng & tay khóa
	_emit_tube_segment(
		b, "day_du_trang",
		Vector3(px, y_puli_out + 0.018, z_puli_out),
		Vector3(px, y_puli_in + 0.016, z_puli_in),
		0.0044, 0.0044, 6, Color(0.92, 0.92, 0.94), Color.WHITE, true, true
	)
	var guide_pt := Vector3(px, y_guide_mid, pz + r2 + 0.016)
	_emit_tube_segment(b, "day_du_trang", Vector3(px, y_puli_in - 0.014, z_puli_in), guide_pt, 0.0044, 0.0044, 6, Color(0.90, 0.90, 0.93), Color.WHITE, true, false)
	_emit_tube_segment(b, "day_du_trang", guide_pt, Vector3(px, y_cleat + 0.04, z_cleat), 0.0044, 0.0044, 6, Color(0.90, 0.90, 0.93), Color.WHITE, false, true)

	# 2.7. Lá Cờ Đỏ Lễ Đài 3D Rủ Tự Nhiên Tĩnh 100% (Cột phải +X: Quốc kỳ Sao Vàng | Cột trái -X: Đảng kỳ Búa Liềm Vàng)
	if show_flags:
		var is_party: bool = (not is_right_pole) and show_party_flag
		_emit_draped_ceremonial_flag(b, px, rope_top_anchor, rope_bot_anchor, is_right_pole, is_party)


# =============================================================================
# HÌNH HỌC LÁ CỜ 3D RỦ TỰ NHIÊN TĨNH 100% + NGÔI SAO VÀNG & BÚA LIỀM VÀNG NỔI 2 MẶT
# =============================================================================

func _flag_params(px: float, rope_top: Vector3, rope_bot: Vector3, is_right_pole: bool) -> Dictionary:
	var rope_vec: Vector3 = rope_bot - rope_top
	var rope_len: float = maxf(0.50, rope_vec.length())
	var rope_dir: Vector3 = rope_vec / rope_len

	# Đỉnh mép luồn cờ treo ngay sát dưới móc puli ngoài, cạnh hoist dài đúng flag_height bám dọc dây kéo cờ
	var hoist_top: Vector3 = rope_top + rope_dir * 0.045
	var hoist_bot: Vector3 = hoist_top + rope_dir * flag_height

	# Hướng rủ tự nhiên trong không khí tĩnh: cả hai lá cờ buông chéo tự nhiên sao cho rõ trọn biểu tượng ở cả 4 góc chụp
	# và không vượt quá khổ bệ X in [-1.10 .. +1.10], Z in [-0.19 .. +0.51]
	var fly_dir_xz: Vector3
	var reach_ratio: float
	var phase_off: float
	if is_right_pole:
		fly_dir_xz = Vector3(0.680, 0.0, -0.733).normalized()
		reach_ratio = 0.450
		phase_off = 0.18
	else:
		fly_dir_xz = Vector3(0.866, 0.0, -0.500).normalized()
		reach_ratio = 0.585
		phase_off = 0.82

	var perp_xz := Vector3(-fly_dir_xz.z, 0.0, fly_dir_xz.x).normalized()
	return {
		"px": px,
		"hoist_top": hoist_top,
		"hoist_bot": hoist_bot,
		"fly_dir_xz": fly_dir_xz,
		"perp_xz": perp_xz,
		"reach_h": flag_length * reach_ratio,
		"droop_top": flag_length * 0.74,
		"droop_bot": flag_length * 0.64,
		"phase": phase_off,
	}


func _flag_mid_point(fp: Dictionary, u: float, v: float) -> Vector3:
	var h_top: Vector3 = fp["hoist_top"]
	var h_bot: Vector3 = fp["hoist_bot"]
	var fly_dir: Vector3 = fp["fly_dir_xz"]
	var perp_dir: Vector3 = fp["perp_xz"]
	var reach_h: float = float(fp["reach_h"])
	var droop_top: float = float(fp["droop_top"])
	var droop_bot: float = float(fp["droop_bot"])
	var ph: float = float(fp["phase"])

	var base_hoist: Vector3 = h_top.lerp(h_bot, v)
	var horiz_dist: float = reach_h * pow(clampf(u, 0.0, 1.0), 0.94)
	var sag_y: float = lerpf(
		-droop_top * pow(clampf(u, 0.0, 1.0), 1.18),
		-droop_bot * pow(clampf(u, 0.0, 1.0), 1.06),
		v
	)
	# Mép dưới rủ tự nhiên khẽ thu xếp nếp mềm ở đầu cờ tự do
	var gather_v: float = (0.5 - v) * (0.08 * flag_height * u * u)

	# Hệ nếp lượn rủ chéo tự nhiên từ điểm treo (bằng 0 tại mép cán u=0, dịu vừa vùng thêu biểu tượng trung tâm)
	var env: float = u * u * (3.0 - 2.0 * u)
	var center_dist: float = Vector2((u - 0.5) * 1.6, (v - 0.5) * 1.6).length()
	var patch_calm: float = lerpf(0.58, 1.0, clampf(center_dist, 0.0, 1.0))
	var pleat_arg: float = (v * 1.25 - u * 0.38) * TAU * 1.45 + ph
	var wave: float = env * patch_calm * (
		0.040 * sin(pleat_arg)
		+ 0.017 * sin((v * 2.3 + u * 0.85) * TAU + ph * 2.1)
	)

	return (
		base_hoist
		+ fly_dir * horiz_dist
		+ Vector3(0.0, sag_y + gather_v, 0.0)
		+ perp_dir * wave
	)


func _flag_mid_normal(fp: Dictionary, u: float, v: float) -> Vector3:
	var eps: float = 0.012
	var u0: float = maxf(0.0, u - eps)
	var u1: float = minf(1.0, u + eps)
	var v0: float = maxf(0.0, v - eps)
	var v1: float = minf(1.0, v + eps)
	var dpu: Vector3 = _flag_mid_point(fp, u1, v) - _flag_mid_point(fp, u0, v)
	var dpv: Vector3 = _flag_mid_point(fp, u, v1) - _flag_mid_point(fp, u, v0)
	var nrm: Vector3 = dpv.cross(dpu)
	if nrm.length_squared() < 1e-10:
		var fallback_perp: Vector3 = fp["perp_xz"]
		return fallback_perp
	return nrm.normalized()


func _emit_draped_ceremonial_flag(
	b: Builder,
	px: float,
	rope_top: Vector3,
	rope_bot: Vector3,
	is_right_pole: bool,
	is_party_flag: bool
) -> void:
	var fp: Dictionary = _flag_params(px, rope_top, rope_bot, is_right_pole)
	var h_top: Vector3 = fp["hoist_top"]
	var h_bot: Vector3 = fp["hoist_bot"]

	# 1. Ống vải viền luồn dây cờ (hoist sleeve) + 2 khuyên khoen inox kẹp trực tiếp vào dây kéo cờ
	_emit_tube_segment(b, "co_vien_do_dam", h_top, h_bot, 0.0105, 0.0105, 8, Color(0.86, 0.84, 0.86), Color.WHITE, true, true)
	_emit_torus_ring(b, "inox_304", h_top + Vector3(0.0, 0.008, 0.0), Vector3.RIGHT, 0.015, 0.0038, 10, 6, Color.WHITE)
	_emit_torus_ring(b, "inox_304", h_bot - Vector3(0.0, 0.008, 0.0), Vector3.RIGHT, 0.015, 0.0038, 10, 6, Color.WHITE)

	# 2. Lưới vải cờ 3D dày 2 mặt kín viền 4 cạnh (22 x 16 ô, half_thick = 0.0038m -> tổng dày 7.6mm, không rỗng gầm)
	var nu: int = 22
	var nv: int = 16
	var half_t: float = 0.0038

	var front_grid: Array = []
	var back_grid: Array = []
	var nrm_grid: Array = []
	var col_grid: Array = []

	for iu: int in range(nu + 1):
		var u: float = float(iu) / float(nu)
		var f_col: Array[Vector3] = []
		var k_col: Array[Vector3] = []
		var n_col: Array[Vector3] = []
		var c_col: Array[Color] = []
		for iv: int in range(nv + 1):
			var v: float = float(iv) / float(nv)
			var mp: Vector3 = _flag_mid_point(fp, u, v)
			var mn: Vector3 = _flag_mid_normal(fp, u, v)
			f_col.append(mp + mn * half_t)
			k_col.append(mp - mn * half_t)
			n_col.append(mn)
			# Baked fold AO nhẹ làm nổi chiều sâu các nếp lượn vải lụa đỏ dưới nắng HD-2D
			var fold_shade: float = clampf(0.90 + 0.10 * (1.0 - v * 0.45) + 0.06 * mn.z, 0.82, 1.02)
			c_col.append(Color(fold_shade, fold_shade, fold_shade))
		front_grid.append(f_col)
		back_grid.append(k_col)
		nrm_grid.append(n_col)
		col_grid.append(c_col)

	for iu: int in range(nu):
		var f0: Array = front_grid[iu]
		var f1: Array = front_grid[iu + 1]
		var k0: Array = back_grid[iu]
		var k1: Array = back_grid[iu + 1]
		var n0: Array = nrm_grid[iu]
		var n1: Array = nrm_grid[iu + 1]
		var c0: Array = col_grid[iu]
		var c1: Array = col_grid[iu + 1]

		for iv: int in range(nv):
			var is_hem: bool = (iu == 0) or (iu == nu - 1) or (iv == 0) or (iv == nv - 1)
			var mat_cloth: String = "co_vien_do_dam" if (iu == 0) else "co_do_vai"
			var _hem_tint: float = 0.96 if is_hem else 1.0

			var pf00: Vector3 = f0[iv]
			var pf10: Vector3 = f1[iv]
			var pf11: Vector3 = f1[iv + 1]
			var pf01: Vector3 = f0[iv + 1]

			var pk00: Vector3 = k0[iv]
			var pk10: Vector3 = k1[iv]
			var pk11: Vector3 = k1[iv + 1]
			var pk01: Vector3 = k0[iv + 1]

			var nf00: Vector3 = n0[iv]
			var nf10: Vector3 = n1[iv]
			var nf11: Vector3 = n1[iv + 1]
			var nf01: Vector3 = n0[iv + 1]

			var cf00: Color = (c0[iv] as Color) * _hem_tint
			var cf10: Color = (c1[iv] as Color) * _hem_tint
			var cf11: Color = (c1[iv + 1] as Color) * _hem_tint
			var cf01: Color = (c0[iv + 1] as Color) * _hem_tint

			# Mặt trước (+N)
			b.tri(mat_cloth, [pf00, pf10, pf11], [nf00, nf10, nf11], Builder.NO_UV, [cf00, cf10, cf11])
			b.tri(mat_cloth, [pf00, pf11, pf01], [nf00, nf11, nf01], Builder.NO_UV, [cf00, cf11, cf01])
			# Mặt sau (-N)
			b.tri(mat_cloth, [pk00, pk11, pk10], [-nf00, -nf11, -nf10], Builder.NO_UV, [cf00, cf11, cf10])
			b.tri(mat_cloth, [pk00, pk01, pk11], [-nf00, -nf01, -nf11], Builder.NO_UV, [cf00, cf01, cf11])

	# Khâu kín 4 mép biên lá cờ (trên v=0, dưới v=nv, mép bay u=nu, mép cán u=0) để góc thấp pitch=-8° đặc kín 100%
	for iu: int in range(nu):
		var f0_e: Array = front_grid[iu]
		var f1_e: Array = front_grid[iu + 1]
		var k0_e: Array = back_grid[iu]
		var k1_e: Array = back_grid[iu + 1]
		# Mép trên (v = 0)
		var nt_top: Vector3 = ((f0_e[0] as Vector3) - (f0_e[1] as Vector3)).normalized()
		b.quad("co_vien_do_dam", k0_e[0], k1_e[0], f1_e[0], f0_e[0], nt_top, Color.WHITE, Color.WHITE)
		# Mép dưới (v = nv)
		var nt_bot: Vector3 = ((f0_e[nv] as Vector3) - (f0_e[nv - 1] as Vector3)).normalized()
		b.quad("co_vien_do_dam", f0_e[nv], f1_e[nv], k1_e[nv], k0_e[nv], nt_bot, Color(0.88, 0.86, 0.88), Color(0.88, 0.86, 0.88))

	var f_last: Array = front_grid[nu]
	var k_last: Array = back_grid[nu]
	var f_prev: Array = front_grid[nu - 1]
	var f_first: Array = front_grid[0]
	var k_first: Array = back_grid[0]
	var f_second: Array = front_grid[1]
	for iv: int in range(nv):
		var nt_fly: Vector3 = ((f_last[iv] as Vector3) - (f_prev[iv] as Vector3)).normalized()
		b.quad("co_vien_do_dam", f_last[iv], f_last[iv + 1], k_last[iv + 1], k_last[iv], nt_fly, Color(0.92, 0.92, 0.92), Color.WHITE)
		var nt_hoist: Vector3 = ((f_first[iv] as Vector3) - (f_second[iv] as Vector3)).normalized()
		b.quad("co_vien_do_dam", k_first[iv], k_first[iv + 1], f_first[iv + 1], f_first[iv], nt_hoist, Color(0.90, 0.90, 0.90), Color.WHITE)

	# 3. Biểu tượng Vàng Nổi 2 Mặt Ôm Sát Mặt Cong Lá Cờ (0 Z-fighting, có vát mép kín 100%)
	if is_party_flag:
		_emit_party_hammer_sickle(b, fp)
	else:
		_emit_national_star(b, fp)


## Quốc Kỳ: Ngôi Sao Vàng 5 Cánh Chuẩn Hiến Pháp (bán kính R = L / 5, cạnh thẳng đồng tuyến, chia lưới mịn ôm nếp vải).
func _emit_national_star(b: Builder, fp: Dictionary) -> void:
	var r_out: float = minf(flag_length * 0.205, flag_height * 0.308)
	var r_in: float = r_out * (sin(deg_to_rad(18.0)) / sin(deg_to_rad(54.0)))
	var off_star: float = 0.0058

	var ring_pts: Array[Vector2] = []
	for i: int in range(10):
		var ang: float = PI * 0.5 + float(i) * PI / 5.0
		var rad: float = r_out if (i % 2 == 0) else r_in
		ring_pts.append(Vector2(cos(ang) * rad, sin(ang) * rad))

	var ctr := Vector2.ZERO
	for i: int in range(10):
		var p1: Vector2 = ring_pts[i]
		var p2: Vector2 = ring_pts[(i + 1) % 10]
		_emit_emblem_tri_subdiv(b, "sao_vang", fp, ctr, p1, p2, off_star, 0)
		_emit_emblem_edge_skirt(b, "sao_vang", fp, p1, p2, off_star, 0.0034)


## Đảng Kỳ: Biểu Tượng Búa Liềm Vàng Chuẩn Hướng Dẫn 105-HD/BTGTW (Liềm ở cao độ 5.6mm, Búa ở 6.6mm -> 0 Z-fighting giao điểm).
func _emit_party_hammer_sickle(b: Builder, fp: Dictionary) -> void:
	var scale_s: float = minf(flag_length / 1.20, flag_height / 0.80)
	var c45: float = sqrt(0.5)
	var u1 := Vector2(-c45, c45) # hướng cán búa 135° (trên-trái)
	var u2 := Vector2(c45, c45)  # hướng đầu búa 45° (trên-phải)
	var shift := Vector2(0.005, -0.004) * scale_s

	var off_sickle: float = 0.0056
	var off_hammer: float = 0.0066
	var base_tuck: float = 0.0034

	# --- A. LƯỠI LIỀM CONG & CÁN LIỀM TRÒN TIỆN (off_sickle = 0.0056) ---
	var n_arc: int = 24
	var blade_out: Array[Vector2] = []
	var blade_in: Array[Vector2] = []
	for i: int in range(n_arc + 1):
		var t: float = float(i) / float(n_arc)
		var ang_out: float = deg_to_rad(-118.0 + t * 238.0)
		var ro: float = (0.168 - 0.008 * t) * scale_s
		var p_out: Vector2 = Vector2(0.010 * scale_s + ro * cos(ang_out), 0.014 * scale_s + ro * sin(ang_out)) + shift
		blade_out.append(p_out)
		if i == n_arc:
			blade_in.append(p_out)
		else:
			var thick: float = (0.022 * (1.0 - t) + 0.058 * sin(PI * pow(t, 0.76)) * (1.0 - 0.22 * t)) * scale_s
			var n_in := Vector2(-cos(ang_out - 0.12), -sin(ang_out - 0.12))
			blade_in.append(p_out + n_in * thick)

	for i: int in range(n_arc):
		var bo0: Vector2 = blade_out[i]
		var bo1: Vector2 = blade_out[i + 1]
		var bi0: Vector2 = blade_in[i]
		var bi1: Vector2 = blade_in[i + 1]
		if i == n_arc - 1:
			_emit_emblem_tri_subdiv(b, "sao_vang", fp, bo0, bo1, bi0, off_sickle, 0)
			_emit_emblem_edge_skirt(b, "sao_vang", fp, bo0, bo1, off_sickle, base_tuck)
			_emit_emblem_edge_skirt(b, "sao_vang", fp, bo1, bi0, off_sickle, base_tuck)
		else:
			_emit_emblem_quad_2d(b, "sao_vang", fp, bo0, bo1, bi1, bi0, off_sickle)
			_emit_emblem_edge_skirt(b, "sao_vang", fp, bo0, bo1, off_sickle, base_tuck)
			_emit_emblem_edge_skirt(b, "sao_vang", fp, bi1, bi0, off_sickle, base_tuck)

	# Cán liềm nối liền gốc lưỡi liềm dọc hướng (-c45, -c45)
	var heel_mid: Vector2 = (blade_out[0] + blade_in[0]) * 0.5
	var h_dir := Vector2(-c45, -c45)
	var h_perp := Vector2(-c45, c45)
	var hdl_prof: Array = [
		Vector2(-0.012, 0.014),
		Vector2(0.006, 0.025),
		Vector2(0.018, 0.025),
		Vector2(0.026, 0.017),
		Vector2(0.068, 0.024),
		Vector2(0.098, 0.023),
		Vector2(0.112, 0.013),
	]
	for i: int in range(hdl_prof.size() - 1):
		var pr0: Vector2 = (hdl_prof[i] as Vector2) * scale_s
		var pr1: Vector2 = (hdl_prof[i + 1] as Vector2) * scale_s
		var q0: Vector2 = heel_mid + h_dir * pr0.x - h_perp * pr0.y
		var q1: Vector2 = heel_mid + h_dir * pr0.x + h_perp * pr0.y
		var q2: Vector2 = heel_mid + h_dir * pr1.x + h_perp * pr1.y
		var q3: Vector2 = heel_mid + h_dir * pr1.x - h_perp * pr1.y
		_emit_emblem_quad_2d(b, "sao_vang", fp, q0, q1, q2, q3, off_sickle)
		_emit_emblem_edge_skirt(b, "sao_vang", fp, q1, q2, off_sickle, base_tuck)
		_emit_emblem_edge_skirt(b, "sao_vang", fp, q3, q0, off_sickle, base_tuck)
		if i == hdl_prof.size() - 2:
			_emit_emblem_edge_skirt(b, "sao_vang", fp, q2, q3, off_sickle, base_tuck)

	# --- B. CÁN BÚA & ĐẦU BÚA VÁT MỎ (off_hammer = 0.0066, nổi trên lưỡi liềm 1.0mm không chồng mặt) ---
	var s0: Vector2 = (u1 * -0.198 + u2 * -0.022) * scale_s + shift
	var s1: Vector2 = (u1 * -0.198 + u2 * 0.022) * scale_s + shift
	var s2: Vector2 = (u1 * 0.092 + u2 * 0.019) * scale_s + shift
	var s3: Vector2 = (u1 * 0.092 + u2 * -0.019) * scale_s + shift
	_emit_emblem_quad_2d(b, "sao_vang", fp, s0, s1, s2, s3, off_hammer)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, s0, s1, off_hammer, base_tuck)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, s1, s2, off_hammer, base_tuck)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, s3, s0, off_hammer, base_tuck)

	var hd0: Vector2 = (u1 * 0.064 + u2 * -0.082) * scale_s + shift
	var hd1: Vector2 = (u1 * 0.064 + u2 * 0.104) * scale_s + shift
	var hd2: Vector2 = (u1 * 0.132 + u2 * 0.044) * scale_s + shift
	var hd3: Vector2 = (u1 * 0.132 + u2 * -0.082) * scale_s + shift
	_emit_emblem_quad_2d(b, "sao_vang", fp, hd0, hd1, hd2, hd3, off_hammer)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, hd0, hd1, off_hammer, base_tuck)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, hd1, hd2, off_hammer, base_tuck)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, hd2, hd3, off_hammer, base_tuck)
	_emit_emblem_edge_skirt(b, "sao_vang", fp, hd3, hd0, off_hammer, base_tuck)


func _emblem_uv_from_metric(p_metric: Vector2) -> Vector2:
	return Vector2(
		clampf(0.5 + p_metric.x / maxf(0.20, flag_length), 0.01, 0.99),
		clampf(0.5 - p_metric.y / maxf(0.20, flag_height), 0.01, 0.99)
	)


func _emit_emblem_quad_2d(b: Builder, key: String, fp: Dictionary, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, off_m: float) -> void:
	_emit_emblem_tri_subdiv(b, key, fp, p0, p1, p2, off_m, 0)
	_emit_emblem_tri_subdiv(b, key, fp, p0, p2, p3, off_m, 0)


func _emit_emblem_tri_subdiv(
	b: Builder,
	key: String,
	fp: Dictionary,
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	off_m: float,
	depth: int
) -> void:
	var d01: float = p0.distance_to(p1)
	var d12: float = p1.distance_to(p2)
	var d20: float = p2.distance_to(p0)
	var max_d: float = maxf(d01, maxf(d12, d20))

	if max_d > 0.032 and depth < 4:
		if d01 >= d12 and d01 >= d20:
			var m01: Vector2 = (p0 + p1) * 0.5
			_emit_emblem_tri_subdiv(b, key, fp, p0, m01, p2, off_m, depth + 1)
			_emit_emblem_tri_subdiv(b, key, fp, m01, p1, p2, off_m, depth + 1)
		elif d12 >= d01 and d12 >= d20:
			var m12: Vector2 = (p1 + p2) * 0.5
			_emit_emblem_tri_subdiv(b, key, fp, p0, p1, m12, off_m, depth + 1)
			_emit_emblem_tri_subdiv(b, key, fp, p0, m12, p2, off_m, depth + 1)
		else:
			var m20: Vector2 = (p2 + p0) * 0.5
			_emit_emblem_tri_subdiv(b, key, fp, p0, p1, m20, off_m, depth + 1)
			_emit_emblem_tri_subdiv(b, key, fp, m20, p1, p2, off_m, depth + 1)
		return

	var area2: float = absf((p1 - p0).cross(p2 - p0))
	if area2 < 1e-8:
		return

	var uv0: Vector2 = _emblem_uv_from_metric(p0)
	var uv1: Vector2 = _emblem_uv_from_metric(p1)
	var uv2: Vector2 = _emblem_uv_from_metric(p2)

	var m0: Vector3 = _flag_mid_point(fp, uv0.x, uv0.y)
	var m1: Vector3 = _flag_mid_point(fp, uv1.x, uv1.y)
	var m2: Vector3 = _flag_mid_point(fp, uv2.x, uv2.y)

	var n0: Vector3 = _flag_mid_normal(fp, uv0.x, uv0.y)
	var n1: Vector3 = _flag_mid_normal(fp, uv1.x, uv1.y)
	var n2: Vector3 = _flag_mid_normal(fp, uv2.x, uv2.y)

	var cols: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE]
	b.tri(key, [m0 + n0 * off_m, m1 + n1 * off_m, m2 + n2 * off_m], [n0, n1, n2], Builder.NO_UV, cols)
	b.tri(key, [m0 - n0 * off_m, m1 - n1 * off_m, m2 - n2 * off_m], [-n0, -n1, -n2], Builder.NO_UV, cols)


func _emit_emblem_edge_skirt(
	b: Builder,
	key: String,
	fp: Dictionary,
	pa: Vector2,
	pb: Vector2,
	off_top: float,
	off_base: float
) -> void:
	var seg_len: float = pa.distance_to(pb)
	if seg_len < 1e-5:
		return
	var steps: int = maxi(1, int(ceilf(seg_len / 0.035)))
	var edge_2d: Vector2 = (pb - pa).normalized()
	var out_2d := Vector2(edge_2d.y, -edge_2d.x)

	for i: int in range(steps):
		var q0: Vector2 = pa.lerp(pb, float(i) / float(steps))
		var q1: Vector2 = pa.lerp(pb, float(i + 1) / float(steps))
		var uv0: Vector2 = _emblem_uv_from_metric(q0)
		var uv1: Vector2 = _emblem_uv_from_metric(q1)
		var uv_out: Vector2 = _emblem_uv_from_metric(q0 + out_2d * 0.015)

		var m0: Vector3 = _flag_mid_point(fp, uv0.x, uv0.y)
		var m1: Vector3 = _flag_mid_point(fp, uv1.x, uv1.y)
		var m_out: Vector3 = _flag_mid_point(fp, uv_out.x, uv_out.y)

		var n0: Vector3 = _flag_mid_normal(fp, uv0.x, uv0.y)
		var n1: Vector3 = _flag_mid_normal(fp, uv1.x, uv1.y)
		var side_n: Vector3 = (m_out - m0).normalized()
		if side_n.length_squared() < 1e-6:
			side_n = n0

		var n_front_rim: Vector3 = (side_n * 0.85 + n0 * 0.52).normalized()
		var n_back_rim: Vector3 = (side_n * 0.85 - n0 * 0.52).normalized()
		var c_rim := Color(0.92, 0.90, 0.88)

		b.quad(key, m0 + n0 * off_base, m1 + n1 * off_base, m1 + n1 * off_top, m0 + n0 * off_top, n_front_rim, c_rim, Color.WHITE)
		b.quad(key, m0 - n0 * off_base, m1 - n1 * off_base, m1 - n1 * off_top, m0 - n0 * off_top, n_back_rim, c_rim, Color.WHITE)


# =============================================================================
# PRIMITIVES CƠ KHÍ KHÉP KÍN 100% (MẶT BÍCH VÁT GÓC, GÂN TAM GIÁC, ỐNG 3D, PULI, TORUS)
# =============================================================================

func _box_span(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	y0: float,
	y1: float,
	z0: float,
	z1: float,
	lo: Color,
	hi: Color,
	bottom: bool
) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis.IDENTITY, ctr), Vector3(sx, sy, sz), lo, hi, bottom)


## Bản đế mặt bích vuông vát 4 góc (8 cạnh đặc kín cả mặt trên và mặt dưới bottom=true).
func _emit_chamfered_flange(
	b: Builder,
	key: String,
	base_center: Vector3,
	half_size: float,
	height: float,
	chamfer: float,
	lo: Color,
	hi: Color
) -> void:
	var hs: float = half_size
	var ch: float = clampf(chamfer, 0.004, hs * 0.45)
	var ring: Array[Vector2] = [
		Vector2(hs - ch, hs),
		Vector2(-(hs - ch), hs),
		Vector2(-hs, hs - ch),
		Vector2(-hs, -(hs - ch)),
		Vector2(-(hs - ch), -hs),
		Vector2(hs - ch, -hs),
		Vector2(hs, -(hs - ch)),
		Vector2(hs, hs - ch),
	]
	var y0: float = base_center.y
	var y1: float = base_center.y + height
	var top_c := Vector3(base_center.x, y1, base_center.z)
	var bot_c := Vector3(base_center.x, y0, base_center.z)
	var n_pts: int = ring.size()

	for i: int in range(n_pts):
		var p0: Vector2 = ring[i]
		var p1: Vector2 = ring[(i + 1) % n_pts]
		var b0 := Vector3(base_center.x + p0.x, y0, base_center.z + p0.y)
		var b1 := Vector3(base_center.x + p1.x, y0, base_center.z + p1.y)
		var t0 := Vector3(base_center.x + p0.x, y1, base_center.z + p0.y)
		var t1 := Vector3(base_center.x + p1.x, y1, base_center.z + p1.y)

		b.tri(key, [top_c, t0, t1], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
		b.tri(key, [bot_c, b1, b0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [lo, lo, lo])

		var edge: Vector2 = p1 - p0
		var sn := Vector3(edge.y, 0.0, -edge.x).normalized()
		if sn.dot(Vector3((p0.x + p1.x) * 0.5, 0.0, (p0.y + p1.y) * 0.5)) < 0.0:
			sn = -sn
		b.quad(key, b0, b1, t1, t0, sn, lo, hi)


## Bản gân tam giác/hình thang tăng cứng hàn từ thành ống cột ra mặt bích đế (đặc kín 6 mặt).
func _emit_gusset_plate(
	b: Builder,
	key: String,
	pole_xz: Vector2,
	yaw_rad: float,
	y_bot: float,
	y_top: float,
	r_inner: float,
	r_outer: float,
	r_top: float,
	thickness: float,
	lo: Color,
	hi: Color
) -> void:
	var rad_dir := Vector3(cos(yaw_rad), 0.0, sin(yaw_rad)).normalized()
	var side_dir := Vector3(-sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()
	var ht: float = thickness * 0.5
	var origin := Vector3(pole_xz.x, 0.0, pole_xz.y)

	var p_bi_l: Vector3 = origin + rad_dir * r_inner - side_dir * ht + Vector3(0.0, y_bot, 0.0)
	var p_bi_r: Vector3 = origin + rad_dir * r_inner + side_dir * ht + Vector3(0.0, y_bot, 0.0)
	var p_bo_l: Vector3 = origin + rad_dir * r_outer - side_dir * ht + Vector3(0.0, y_bot, 0.0)
	var p_bo_r: Vector3 = origin + rad_dir * r_outer + side_dir * ht + Vector3(0.0, y_bot, 0.0)
	var p_ti_l: Vector3 = origin + rad_dir * r_inner - side_dir * ht + Vector3(0.0, y_top, 0.0)
	var p_ti_r: Vector3 = origin + rad_dir * r_inner + side_dir * ht + Vector3(0.0, y_top, 0.0)
	var p_to_l: Vector3 = origin + rad_dir * r_top - side_dir * ht + Vector3(0.0, y_top, 0.0)
	var p_to_r: Vector3 = origin + rad_dir * r_top + side_dir * ht + Vector3(0.0, y_top, 0.0)

	# 2 mặt hông trái (-side_dir) và phải (+side_dir)
	b.quad(key, p_bi_l, p_bo_l, p_to_l, p_ti_l, -side_dir, lo, hi)
	b.quad(key, p_bi_r, p_bo_r, p_to_r, p_ti_r, side_dir, lo, hi)
	# Lưng vát nghiêng hướng ra ngoài
	var slope_vec: Vector3 = (p_to_l - p_bo_l).normalized()
	var n_slope: Vector3 = side_dir.cross(slope_vec).normalized()
	if n_slope.dot(rad_dir) < 0.0:
		n_slope = -n_slope
	b.quad(key, p_bo_l, p_bo_r, p_to_r, p_to_l, n_slope, lo, hi)
	# Mặt đỉnh nhỏ, mặt đáy & mặt trong hàn vào cột
	b.quad(key, p_ti_l, p_ti_r, p_to_r, p_to_l, Vector3.UP, hi, hi)
	b.quad(key, p_bi_l, p_bi_r, p_bo_r, p_bo_l, Vector3.DOWN, lo, lo)
	b.quad(key, p_bi_l, p_bi_r, p_ti_r, p_ti_l, -rad_dir, lo, hi)


## Ống trụ tròn/côn nối 2 điểm bất kỳ trong không gian 3D (có nắp kín 2 đầu tùy chọn).
func _emit_tube_segment(
	b: Builder,
	key: String,
	p0: Vector3,
	p1: Vector3,
	r0: float,
	r1: float,
	sides: int,
	lo: Color,
	hi: Color,
	cap_start: bool,
	cap_end: bool
) -> void:
	var axis: Vector3 = p1 - p0
	var seg_len: float = axis.length()
	if seg_len < 1e-5 or sides < 3:
		return
	var dir: Vector3 = axis / seg_len
	var ref_up: Vector3 = Vector3.RIGHT if absf(dir.y) > 0.92 else Vector3.UP
	var side_a: Vector3 = ref_up.cross(dir).normalized()
	var side_b: Vector3 = dir.cross(side_a).normalized()

	for i: int in range(sides):
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var rad0: Vector3 = side_a * cos(a0) + side_b * sin(a0)
		var rad1: Vector3 = side_a * cos(a1) + side_b * sin(a1)

		var v00: Vector3 = p0 + rad0 * r0
		var v10: Vector3 = p0 + rad1 * r0
		var v11: Vector3 = p1 + rad1 * r1
		var v01: Vector3 = p1 + rad0 * r1

		var n0: Vector3 = (rad0 * seg_len + dir * (r0 - r1)).normalized()
		var n1: Vector3 = (rad1 * seg_len + dir * (r0 - r1)).normalized()

		b.tri(key, [v00, v10, v11], [n0, n1, n1], Builder.NO_UV, [lo, lo, hi])
		b.tri(key, [v00, v11, v01], [n0, n1, n0], Builder.NO_UV, [lo, hi, hi])

		if cap_start and r0 > 1e-5:
			b.tri(key, [p0, v10, v00], [-dir, -dir, -dir], Builder.NO_UV, [lo, lo, lo])
		if cap_end and r1 > 1e-5:
			b.tri(key, [p1, v01, v11], [dir, dir, dir], Builder.NO_UV, [hi, hi, hi])


## Cụm ròng rọc Puli: gông chữ U inox treo dưới tay vươn + bánh ròng rọc rãnh tối + chốt trục inox.
func _emit_pulley_block(b: Builder, center: Vector3, wheel_r: float, lo: Color, hi: Color) -> void:
	var fork_half_x: float = 0.013
	var cheek_t: float = 0.004
	var fork_top_y: float = center.y + wheel_r + 0.014
	var fork_bot_y: float = center.y - 0.008
	var fork_hz: float = wheel_r * 0.72

	# Nắp đỉnh gông chữ U hàn lên đáy ống tay vươn + 2 má inox 2 bên (bottom = true)
	_box_span(b, "inox_collar", center.x - (fork_half_x + cheek_t), center.x + (fork_half_x + cheek_t), fork_top_y - 0.006, fork_top_y + 0.004, center.z - fork_hz, center.z + fork_hz, lo, hi, true)
	_box_span(b, "inox_collar", center.x - (fork_half_x + cheek_t), center.x - fork_half_x, fork_bot_y, fork_top_y - 0.006, center.z - fork_hz, center.z + fork_hz, lo, hi, true)
	_box_span(b, "inox_collar", center.x + fork_half_x, center.x + (fork_half_x + cheek_t), fork_bot_y, fork_top_y - 0.006, center.z - fork_hz, center.z + fork_hz, lo, hi, true)

	# Bánh xe ròng rọc quay quanh trục X + chốt bu-lông xuyên tâm
	_emit_tube_segment(
		b, "puli_wheel",
		Vector3(center.x - (fork_half_x - 0.001), center.y, center.z),
		Vector3(center.x + (fork_half_x - 0.001), center.y, center.z),
		wheel_r, wheel_r, 12, Color(0.85, 0.86, 0.90), Color.WHITE, true, true
	)
	_emit_tube_segment(
		b, "inox_304",
		Vector3(center.x - (fork_half_x + cheek_t + 0.004), center.y, center.z),
		Vector3(center.x + (fork_half_x + cheek_t + 0.004), center.y, center.z),
		0.005, 0.005, 8, lo, hi, true, true
	)


## Vòng xuyến 3D đặc kín (dùng cho khuyên khoen inox và các vòng dây dù trắng quấn quanh cột cờ).
func _emit_torus_ring(
	b: Builder,
	key: String,
	center: Vector3,
	axis_up: Vector3,
	major_r: float,
	minor_r: float,
	seg_major: int,
	seg_minor: int,
	tint: Color
) -> void:
	var up: Vector3 = axis_up.normalized()
	var ref_v: Vector3 = Vector3.FORWARD if absf(up.x) > 0.9 else Vector3.RIGHT
	var ax_x: Vector3 = up.cross(ref_v).normalized()
	var ax_z: Vector3 = ax_x.cross(up).normalized()

	for i: int in range(seg_major):
		var u0: float = TAU * float(i) / float(seg_major)
		var u1: float = TAU * float(i + 1) / float(seg_major)
		var rdir0: Vector3 = ax_x * cos(u0) + ax_z * sin(u0)
		var rdir1: Vector3 = ax_x * cos(u1) + ax_z * sin(u1)
		var c0: Vector3 = center + rdir0 * major_r
		var c1: Vector3 = center + rdir1 * major_r

		for j: int in range(seg_minor):
			var v0: float = TAU * float(j) / float(seg_minor)
			var v1: float = TAU * float(j + 1) / float(seg_minor)

			var n00: Vector3 = (rdir0 * cos(v0) + up * sin(v0)).normalized()
			var n10: Vector3 = (rdir1 * cos(v0) + up * sin(v0)).normalized()
			var n11: Vector3 = (rdir1 * cos(v1) + up * sin(v1)).normalized()
			var n01: Vector3 = (rdir0 * cos(v1) + up * sin(v1)).normalized()

			var p00: Vector3 = c0 + n00 * minor_r
			var p10: Vector3 = c1 + n10 * minor_r
			var p11: Vector3 = c1 + n11 * minor_r
			var p01: Vector3 = c0 + n01 * minor_r

			var sh0: Color = tint * (0.86 + 0.14 * clampf(n00.y * 0.5 + 0.5, 0.0, 1.0))
			var sh1: Color = tint * (0.86 + 0.14 * clampf(n01.y * 0.5 + 0.5, 0.0, 1.0))

			b.tri(key, [p00, p10, p11], [n00, n10, n11], Builder.NO_UV, [sh0, sh0, sh1])
			b.tri(key, [p00, p11, p01], [n00, n11, n01], Builder.NO_UV, [sh0, sh1, sh1])


## Quét tròn xoay 360° quanh trục Y từ biên dạng `profile_ry: Array` (`[Vector2(r, y), ...]`), luôn đóng nắp đáy & đỉnh (0 RID leak).
func _add_revolved_profile(
	b: Builder,
	mat_key: String,
	origin: Vector3,
	profile_ry: Array,
	sides: int,
	cap_bottom: bool,
	cap_top: bool,
	lo: Color,
	hi: Color
) -> void:
	var n_prof: int = profile_ry.size()
	if n_prof < 2 or sides < 4:
		return

	var y_min: float = (profile_ry[0] as Vector2).y
	var y_max: float = (profile_ry[n_prof - 1] as Vector2).y
	for i: int in range(n_prof):
		var py: float = (profile_ry[i] as Vector2).y
		y_min = minf(y_min, py)
		y_max = maxf(y_max, py)
	var y_span: float = maxf(0.001, y_max - y_min)

	for i: int in range(n_prof - 1):
		var a: Vector2 = profile_ry[i]
		var c: Vector2 = profile_ry[i + 1]
		var r0: float = maxf(0.0, a.x)
		var y0: float = a.y
		var r1: float = maxf(0.0, c.x)
		var y1: float = c.y
		var dr: float = r1 - r0
		var dy: float = y1 - y0
		if absf(dr) < 1e-6 and absf(dy) < 1e-6:
			continue

		var nr_rad: float = dy
		var ny_up: float = -dr
		var c0: Color = lo.lerp(hi, clampf((y0 - y_min) / y_span, 0.0, 1.0))
		var c1: Color = lo.lerp(hi, clampf((y1 - y_min) / y_span, 0.0, 1.0))

		for s: int in range(sides):
			var ang0: float = TAU * float(s) / float(sides)
			var ang1: float = TAU * float(s + 1) / float(sides)
			var ca0: float = cos(ang0)
			var sa0: float = sin(ang0)
			var ca1: float = cos(ang1)
			var sa1: float = sin(ang1)

			var p00: Vector3 = origin + Vector3(ca0 * r0, y0, sa0 * r0)
			var p10: Vector3 = origin + Vector3(ca1 * r0, y0, sa1 * r0)
			var p11: Vector3 = origin + Vector3(ca1 * r1, y1, sa1 * r1)
			var p01: Vector3 = origin + Vector3(ca0 * r1, y1, sa0 * r1)

			var n0: Vector3 = Vector3(ca0 * nr_rad, ny_up, sa0 * nr_rad).normalized()
			var n1: Vector3 = Vector3(ca1 * nr_rad, ny_up, sa1 * nr_rad).normalized()

			if r0 > 1e-5:
				b.tri(mat_key, [p00, p10, p11], [n0, n1, n1], Builder.NO_UV, [c0, c0, c1])
			if r1 > 1e-5:
				b.tri(mat_key, [p00, p11, p01], [n0, n1, n0], Builder.NO_UV, [c0, c1, c1])

	if cap_bottom:
		var first_pt: Vector2 = profile_ry[0]
		if first_pt.x > 1e-5:
			var bc: Vector3 = origin + Vector3(0.0, first_pt.y, 0.0)
			for s: int in range(sides):
				var a0: float = TAU * float(s) / float(sides)
				var a1: float = TAU * float(s + 1) / float(sides)
				var pb0: Vector3 = origin + Vector3(cos(a0) * first_pt.x, first_pt.y, sin(a0) * first_pt.x)
				var pb1: Vector3 = origin + Vector3(cos(a1) * first_pt.x, first_pt.y, sin(a1) * first_pt.x)
				b.tri(mat_key, [bc, pb1, pb0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [lo, lo, lo])

	if cap_top:
		var last_pt: Vector2 = profile_ry[n_prof - 1]
		if last_pt.x > 1e-5:
			var tc: Vector3 = origin + Vector3(0.0, last_pt.y, 0.0)
			for s: int in range(sides):
				var a0: float = TAU * float(s) / float(sides)
				var a1: float = TAU * float(s + 1) / float(sides)
				var pt0: Vector3 = origin + Vector3(cos(a0) * last_pt.x, last_pt.y, sin(a0) * last_pt.x)
				var pt1: Vector3 = origin + Vector3(cos(a1) * last_pt.x, last_pt.y, sin(a1) * last_pt.x)
				b.tri(mat_key, [tc, pt0, pt1], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
