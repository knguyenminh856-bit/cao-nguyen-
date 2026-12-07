@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Quạt Trần 3 Cánh Trắng Lớp Học (`models/noi_that_lop_hoc/quat_tran_3_canh/`).
## Tham chiếu thực tế: `tu_lieu_thuc_te/phan_loai_chi_tiet/01_noi_that_lop_hoc/06_quat_tran_3_canh/IMG_5208.jpg`.
## Gốc Origin (0, 0, 0) tại tâm mặt đáy bầu quạt (`min_y = 0.0`), đỉnh phễu chụp trần ở `y = total_height` (`0.56 u` mặc định).
## Khi lắp vào lớp học cao thông thủy 3.18 u (`floor_height 3.40 - slab_h 0.22`), đặt `position.y = CLASSROOM_BOTTOM_Y` (`2.62 u`).
## Tách riêng `StaticMount` (phễu trần, ty treo, chụp nón dưới) và `Rotor` (bầu mô-tơ + vòng đồng nâu + 3 cánh) để Bước 4 xoay `Rotor.rotation.y`.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const CLASSROOM_BOTTOM_Y := 2.62
const HUB_SIDES := 16
const CONE_SIDES := 24
const BLADE_MOUNT_Y := 0.0435

const COL_WHITE_LO := Color(0.93, 0.94, 0.96)
const COL_WHITE_HI := Color.WHITE
const COL_BRONZE_LO := Color(0.88, 0.86, 0.84)
const COL_BRONZE_HI := Color.WHITE
const COL_SEAM_LO := Color(0.86, 0.87, 0.90)
const COL_SEAM_HI := Color(0.97, 0.97, 0.99)

@export_range(0.80, 2.20, 0.02) var blade_span := 1.40:
	set(v):
		blade_span = clampf(v, 0.80, 2.20)
		_queue()

@export_range(0.20, 1.20, 0.01) var downrod_length := 0.44:
	set(v):
		downrod_length = clampf(v, 0.20, 1.20)
		_queue()

@export_range(2.0, 18.0, 0.5) var blade_pitch_deg := 8.0:
	set(v):
		blade_pitch_deg = clampf(v, 2.0, 18.0)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func get_total_height() -> float:
	return 0.12 + downrod_length


func footprint_world() -> Rect2:
	var r := blade_span * 0.5
	var rect := Rect2(-r, -r, blade_span, blade_span)
	if is_inside_tree():
		return _xz_bounds(rect)
	var xf := transform
	var out := Rect2()
	for i: int in 4:
		var c := rect.position + rect.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _create_fan_materials(base_mats: Dictionary) -> Dictionary:
	var m: Dictionary = base_mats.duplicate()
	# Giữ c2/c3 vừa đủ sáng trắng sạch mà không vượt ngưỡng bloom HDR (>1.0) dưới đèn Studio/Golden
	m["fan_white"] = Kit._smat(11, ["#b9bec9", "#d0d3db", "#e4e1d8", "#eeece2"], {
		"rough": 0.44,
		"spec": 0.34,
		"bump": 0.03,
	})
	# Vòng chỉ đáy bầu màu đồng nâu sẫm (khớp IMG_5208.jpg)
	m["fan_bronze"] = Kit._smat(11, ["#281b12", "#402b1c", "#5b3f28", "#765436"], {
		"rough": 0.34,
		"spec": 0.72,
		"bump": 0.06,
	})
	# Khe lắp vỏ & vòng đệm cổ ty màu xám trung tính mảnh tinh tế
	m["fan_seam"] = Kit._smat(11, ["#525866", "#666d7c", "#7b8394", "#929aad"], {
		"rough": 0.58,
		"spec": 0.30,
		"bump": 0.05,
	})
	# Đầu ốc/đinh tán tay đỡ cánh màu thép sáng mảnh (không bị thành chấm đen)
	m["fan_rivet"] = Kit._smat(11, ["#6b717d", "#808794", "#969eab", "#b0b8c4"], {
		"rough": 0.36,
		"spec": 0.62,
		"bump": 0.04,
	})
	return m


func _emit_lathe(
	b: Builder,
	key: String,
	profile: Array,
	sides: int,
	lo: Color,
	hi: Color,
	cap_bottom: bool,
	cap_top: bool
) -> void:
	var n_pts := profile.size()
	if n_pts < 2 or sides < 3:
		return

	var meridian_n: Array[Vector2] = []
	for i: int in n_pts:
		var p_prev: Vector2 = profile[maxi(i - 1, 0)]
		var p_next: Vector2 = profile[mini(i + 1, n_pts - 1)]
		var t := p_next - p_prev
		if t.length_squared() < 1e-12:
			meridian_n.append(Vector2(1.0, 0.0))
		else:
			t = t.normalized()
			meridian_n.append(Vector2(t.y, -t.x))

	var cos_lut: Array[float] = []
	var sin_lut: Array[float] = []
	for j: int in range(sides + 1):
		var a := TAU * float(j % sides) / float(sides)
		cos_lut.append(cos(a))
		sin_lut.append(sin(a))

	for i: int in range(n_pts - 1):
		var pt0: Vector2 = profile[i]
		var pt1: Vector2 = profile[i + 1]
		var n0_m: Vector2 = meridian_n[i]
		var n1_m: Vector2 = meridian_n[i + 1]
		var c0 := lo.lerp(hi, clampf(0.5 + 0.5 * n0_m.y, 0.0, 1.0))
		var c1 := lo.lerp(hi, clampf(0.5 + 0.5 * n1_m.y, 0.0, 1.0))

		for j: int in sides:
			var ca := cos_lut[j]
			var sa := sin_lut[j]
			var cb := cos_lut[j + 1]
			var sb := sin_lut[j + 1]

			var p00 := Vector3(pt0.x * ca, pt0.y, pt0.x * sa)
			var p01 := Vector3(pt0.x * cb, pt0.y, pt0.x * sb)
			var p11 := Vector3(pt1.x * cb, pt1.y, pt1.x * sb)
			var p10 := Vector3(pt1.x * ca, pt1.y, pt1.x * sa)

			var n00 := Vector3(n0_m.x * ca, n0_m.y, n0_m.x * sa).normalized()
			var n01 := Vector3(n0_m.x * cb, n0_m.y, n0_m.x * sb).normalized()
			var n11 := Vector3(n1_m.x * cb, n1_m.y, n1_m.x * sb).normalized()
			var n10 := Vector3(n1_m.x * ca, n1_m.y, n1_m.x * sa).normalized()

			if (p01 - p00).cross(p11 - p00).length_squared() > 1e-14:
				b.tri(key, [p00, p01, p11], [n00, n01, n11], Builder.NO_UV, [c0, c0, c1])
			if (p11 - p00).cross(p10 - p00).length_squared() > 1e-14:
				b.tri(key, [p00, p11, p10], [n00, n11, n10], Builder.NO_UV, [c0, c1, c1])

	if cap_bottom and profile[0].x > 0.001:
		var pb: Vector2 = profile[0]
		var center_b := Vector3(0.0, pb.y, 0.0)
		var nb := Vector3.DOWN
		for j: int in sides:
			var p_a := Vector3(pb.x * cos_lut[j], pb.y, pb.x * sin_lut[j])
			var p_b := Vector3(pb.x * cos_lut[j + 1], pb.y, pb.x * sin_lut[j + 1])
			b.tri(key, [center_b, p_a, p_b], [nb, nb, nb], Builder.NO_UV, [lo, lo, lo])

	if cap_top and profile[n_pts - 1].x > 0.001:
		var pt: Vector2 = profile[n_pts - 1]
		var center_t := Vector3(0.0, pt.y, 0.0)
		var nt := Vector3.UP
		for j: int in sides:
			var p_a := Vector3(pt.x * cos_lut[j], pt.y, pt.x * sin_lut[j])
			var p_b := Vector3(pt.x * cos_lut[j + 1], pt.y, pt.x * sin_lut[j + 1])
			b.tri(key, [center_t, p_b, p_a], [nt, nt, nt], Builder.NO_UV, [hi, hi, hi])


func _emit_solid_ribbon(
	b: Builder,
	key: String,
	u_rad: Vector3,
	u_tan: Vector3,
	stations: Array,
	pitch_rad: float,
	lo: Color,
	hi: Color
) -> void:
	# Mỗi station: { "r": float, "hw": float, "t": float, "cam": float, "y_off": float, "pitch_k": float }
	var n_st := stations.size()
	if n_st < 2:
		return

	var top_rings: Array = []
	var bot_rings: Array = []
	var top_norms: Array = []
	var bot_norms: Array = []

	for i: int in n_st:
		var st: Dictionary = stations[i]
		var r: float = st["r"]
		var hw: float = st["hw"]
		var ht: float = st["t"] * 0.5
		var cam: float = st.get("cam", 0.0)
		var y_off: float = st.get("y_off", 0.0)
		var p_ang := pitch_rad * float(st.get("pitch_k", 1.0))

		var cp := cos(p_ang)
		var sp := sin(p_ang)
		var axis_c := u_tan * cp + Vector3.UP * sp
		var axis_y := Vector3.UP * cp - u_tan * sp

		var base_c := u_rad * r + Vector3(0.0, BLADE_MOUNT_Y, 0.0) + axis_y * y_off
		var t_ring: Array[Vector3] = [
			base_c - axis_c * hw + axis_y * ht,
			base_c + axis_y * (ht + cam),
			base_c + axis_c * hw + axis_y * ht,
		]
		var b_ring: Array[Vector3] = [
			base_c - axis_c * hw - axis_y * ht,
			base_c - axis_y * (ht - cam * 0.45),
			base_c + axis_c * hw - axis_y * ht,
		]
		var tilt_le := (-axis_c * 0.08 + axis_y).normalized()
		var tilt_te := (axis_c * 0.08 + axis_y).normalized()
		var t_nrm: Array[Vector3] = [tilt_le, axis_y.normalized(), tilt_te]
		var b_nrm: Array[Vector3] = [
			(-axis_c * 0.08 - axis_y).normalized(),
			(-axis_y).normalized(),
			(axis_c * 0.08 - axis_y).normalized(),
		]
		top_rings.append(t_ring)
		bot_rings.append(b_ring)
		top_norms.append(t_nrm)
		bot_norms.append(b_nrm)

	for i: int in range(n_st - 1):
		var tr0: Array[Vector3] = top_rings[i]
		var tr1: Array[Vector3] = top_rings[i + 1]
		var br0: Array[Vector3] = bot_rings[i]
		var br1: Array[Vector3] = bot_rings[i + 1]
		var tn0: Array[Vector3] = top_norms[i]
		var tn1: Array[Vector3] = top_norms[i + 1]
		var bn0: Array[Vector3] = bot_norms[i]
		var bn1: Array[Vector3] = bot_norms[i + 1]

		for c_idx: int in 2:
			b.tri(key, [tr0[c_idx], tr0[c_idx + 1], tr1[c_idx + 1]], [tn0[c_idx], tn0[c_idx + 1], tn1[c_idx + 1]], Builder.NO_UV, [hi, hi, hi])
			b.tri(key, [tr0[c_idx], tr1[c_idx + 1], tr1[c_idx]], [tn0[c_idx], tn1[c_idx + 1], tn1[c_idx]], Builder.NO_UV, [hi, hi, hi])
			b.tri(key, [br0[c_idx], br1[c_idx + 1], br0[c_idx + 1]], [bn0[c_idx], bn1[c_idx + 1], bn0[c_idx + 1]], Builder.NO_UV, [lo, lo, lo])
			b.tri(key, [br0[c_idx], br1[c_idx], br1[c_idx + 1]], [bn0[c_idx], bn1[c_idx], bn1[c_idx + 1]], Builder.NO_UV, [lo, lo, lo])

		var st_mid_p := pitch_rad * float(stations[i].get("pitch_k", 1.0))
		var axis_c_mid := u_tan * cos(st_mid_p) + Vector3.UP * sin(st_mid_p)
		var n_le := -axis_c_mid.normalized()
		var n_te := axis_c_mid.normalized()
		b.tri(key, [br0[0], br1[0], tr1[0]], [n_le, n_le, n_le], Builder.NO_UV, [lo, lo, hi])
		b.tri(key, [br0[0], tr1[0], tr0[0]], [n_le, n_le, n_le], Builder.NO_UV, [lo, hi, hi])
		b.tri(key, [br0[2], tr1[2], br1[2]], [n_te, n_te, n_te], Builder.NO_UV, [lo, hi, lo])
		b.tri(key, [br0[2], tr0[2], tr1[2]], [n_te, n_te, n_te], Builder.NO_UV, [lo, hi, hi])

	var tr_s: Array[Vector3] = top_rings[0]
	var br_s: Array[Vector3] = bot_rings[0]
	var n_root := -u_rad
	for c_idx: int in 2:
		b.tri(key, [br_s[c_idx], tr_s[c_idx], tr_s[c_idx + 1]], [n_root, n_root, n_root], Builder.NO_UV, [lo, hi, hi])
		b.tri(key, [br_s[c_idx], tr_s[c_idx + 1], br_s[c_idx + 1]], [n_root, n_root, n_root], Builder.NO_UV, [lo, hi, lo])

	var tr_e: Array[Vector3] = top_rings[n_st - 1]
	var br_e: Array[Vector3] = bot_rings[n_st - 1]
	var n_tip := u_rad
	for c_idx: int in 2:
		b.tri(key, [br_e[c_idx], tr_e[c_idx + 1], tr_e[c_idx]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, hi, hi])
		b.tri(key, [br_e[c_idx], br_e[c_idx + 1], tr_e[c_idx + 1]], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, hi])


func _build_static_mount(mats: Dictionary) -> Node3D:
	var mount_node := Node3D.new()
	mount_node.name = "StaticMount"

	var b := Builder.new()
	b.mats = mats

	var total_h := get_total_height()
	var rod_top := total_h - 0.045
	var rod_bot := 0.075
	var canopy_bot := total_h - 0.085

	# 1. Nắp chụp hình nón sơn trắng phía trên bầu quạt (cao 0.095 u, đáy rộng 0.14 u -> r = 0.070)
	var lower_cone := [
		Vector2(0.068, 0.076),
		Vector2(0.070, 0.079),
		Vector2(0.069, 0.084),
		Vector2(0.060, 0.100),
		Vector2(0.047, 0.122),
		Vector2(0.034, 0.144),
		Vector2(0.022, 0.163),
		Vector2(0.017, 0.171),
	]
	_emit_lathe(b, "fan_white", lower_cone, CONE_SIDES, COL_WHITE_LO, COL_WHITE_HI, true, true)

	# Vòng đệm mảnh cổ nón dưới ôm sát ty treo
	var lower_grommet := [
		Vector2(0.016, 0.170),
		Vector2(0.0155, 0.174),
		Vector2(0.0115, 0.176),
	]
	_emit_lathe(b, "fan_seam", lower_grommet, CONE_SIDES, COL_SEAM_LO, COL_SEAM_HI, false, true)

	# 2. Ty treo sắt tròn sơn trắng bóng (đường kính 0.022 u -> r = 0.011 u)
	var downrod_prof := [
		Vector2(0.011, rod_bot),
		Vector2(0.011, rod_top),
	]
	_emit_lathe(b, "fan_white", downrod_prof, 16, COL_WHITE_LO, COL_WHITE_HI, true, true)

	# Cổ vòng trắng thanh mảnh ngay dưới phễu chụp trần trên (khớp IMG_5208.jpg, không dùng vòng đen dày)
	var upper_pin_collar := [
		Vector2(0.0115, canopy_bot - 0.011),
		Vector2(0.0155, canopy_bot - 0.009),
		Vector2(0.0155, canopy_bot - 0.004),
		Vector2(0.0115, canopy_bot - 0.002),
	]
	_emit_lathe(b, "fan_white", upper_pin_collar, 16, COL_WHITE_LO, COL_WHITE_HI, true, true)

	var upper_seam_groove := [
		Vector2(0.015, canopy_bot - 0.0025),
		Vector2(0.015, canopy_bot - 0.0005),
		Vector2(0.0175, canopy_bot + 0.001),
	]
	_emit_lathe(b, "fan_seam", upper_seam_groove, CONE_SIDES, COL_SEAM_LO, COL_SEAM_HI, false, false)

	# 3. Phễu chụp trần trên hình nón cụt ngược ốp sát trần (đường kính trên 0.14 u -> r = 0.070, cao 0.085 u)
	var upper_canopy := [
		Vector2(0.0175, canopy_bot),
		Vector2(0.021, canopy_bot + 0.006),
		Vector2(0.029, canopy_bot + 0.020),
		Vector2(0.042, canopy_bot + 0.038),
		Vector2(0.056, canopy_bot + 0.056),
		Vector2(0.066, total_h - 0.013),
		Vector2(0.070, total_h - 0.006),
		Vector2(0.070, total_h),
	]
	_emit_lathe(b, "fan_white", upper_canopy, CONE_SIDES, COL_WHITE_LO, COL_WHITE_HI, true, true)

	mount_node.add_child(b.commit("StaticMountMesh", true))
	return mount_node


func _build_motor_hub(b: Builder) -> void:
	# Nắp đĩa tròn trắng chính giữa đáy bầu (min_y = 0.000, đường kính ~0.112 u)
	var bottom_cap := [
		Vector2(0.0535, 0.000),
		Vector2(0.056, 0.0025),
		Vector2(0.056, 0.005),
	]
	_emit_lathe(b, "fan_white", bottom_cap, HUB_SIDES, COL_WHITE_LO, COL_WHITE_HI, true, true)

	# Vòng chỉ tròn màu nâu đồng sẫm ở mặt dưới bầu quạt (r = 0.056..0.063, sắc nét như IMG_5208.jpg)
	var bronze_ring := [
		Vector2(0.0555, 0.004),
		Vector2(0.0565, 0.0012),
		Vector2(0.0622, 0.0012),
		Vector2(0.064, 0.0048),
		Vector2(0.064, 0.0072),
	]
	_emit_lathe(b, "fan_bronze", bronze_ring, HUB_SIDES, COL_BRONZE_LO, COL_BRONZE_HI, true, true)

	# Vỏ bầu dưới (bo cong mượt từ r = 0.0635 lên xích đạo r = 0.120 u)
	var lower_bowl := [
		Vector2(0.0635, 0.0058),
		Vector2(0.078, 0.010),
		Vector2(0.097, 0.0175),
		Vector2(0.112, 0.027),
		Vector2(0.119, 0.037),
		Vector2(0.120, 0.0422),
	]
	_emit_lathe(b, "fan_white", lower_bowl, HUB_SIDES, COL_WHITE_LO, COL_WHITE_HI, false, false)

	# Khe lắp ghép vỏ bầu mảnh tinh tế quanh xích đạo (2.6 mm: y = 0.0422..0.0448)
	var equator_seam := [
		Vector2(0.120, 0.0422),
		Vector2(0.1175, 0.0427),
		Vector2(0.1175, 0.0443),
		Vector2(0.120, 0.0448),
	]
	_emit_lathe(b, "fan_seam", equator_seam, HUB_SIDES, COL_SEAM_LO, COL_SEAM_HI, false, false)

	# Vỏ bầu trên (bo cong mượt vào dưới chụp nón dưới)
	var upper_dome := [
		Vector2(0.120, 0.0448),
		Vector2(0.1175, 0.0535),
		Vector2(0.107, 0.0635),
		Vector2(0.091, 0.072),
		Vector2(0.072, 0.078),
		Vector2(0.058, 0.080),
	]
	_emit_lathe(b, "fan_white", upper_dome, HUB_SIDES, COL_WHITE_LO, COL_WHITE_HI, false, true)


func _build_blade_rivets(b: Builder, u_rad: Vector3, u_tan: Vector3, pitch_rad: float) -> void:
	var cp := cos(pitch_rad)
	var sp := sin(pitch_rad)
	var axis_c := u_tan * cp + Vector3.UP * sp
	var axis_y := (Vector3.UP * cp - u_tan * sp).normalized()
	var basis_rivet := Basis(u_rad, axis_y, axis_c)

	for r_pos: float in [0.168, 0.200]:
		var center := u_rad * r_pos + Vector3(0.0, BLADE_MOUNT_Y, 0.0)
		var xf_top := Transform3D(basis_rivet, center + axis_y * 0.0036)
		var xf_bot := Transform3D(Basis(u_rad, -axis_y, -axis_c), center - axis_y * 0.0036)
		b.prism("fan_rivet", xf_top, 8, 0.0038, 0.0026, 0.0018, COL_SEAM_LO, COL_SEAM_HI, true)
		b.prism("fan_rivet", xf_bot, 8, 0.0038, 0.0026, 0.0018, COL_SEAM_LO, COL_SEAM_HI, true)


func _emit_blade_with_bracket(b: Builder, u_rad: Vector3, u_tan: Vector3, r_tip: float, pitch_rad: float) -> void:
	# Bản cánh bắt đầu ở r = 0.152 để lộ rõ khoảng hở cổ cánh (0.120..0.152) y hệt ảnh IMG_5208.jpg
	var r_root := 0.152
	var r_flare_start := minf(0.168, r_tip - 0.10)
	var r_tip_round := maxf(r_flare_start + 0.06, r_tip - 0.032)
	var tip_r := r_tip - r_tip_round
	var hw_root := 0.0475
	var hw_body := 0.0625

	var blade_stations := [
		{"r": r_root, "hw": 0.034, "t": 0.0052, "cam": 0.0005, "y_off": 0.0, "pitch_k": 1.0},
		{"r": r_root + 0.006, "hw": 0.044, "t": 0.0050, "cam": 0.0009, "y_off": 0.0, "pitch_k": 1.0},
		{"r": r_flare_start, "hw": hw_root, "t": 0.0050, "cam": 0.0011, "y_off": 0.0, "pitch_k": 1.0},
		{"r": lerpf(r_flare_start, r_tip_round, 0.28), "hw": lerpf(hw_root, hw_body, 0.28), "t": 0.0050, "cam": 0.0013, "y_off": 0.0, "pitch_k": 1.0},
		{"r": lerpf(r_flare_start, r_tip_round, 0.65), "hw": lerpf(hw_root, hw_body, 0.65), "t": 0.0050, "cam": 0.0013, "y_off": 0.0, "pitch_k": 1.0},
		{"r": r_tip_round, "hw": hw_body, "t": 0.0048, "cam": 0.0011, "y_off": 0.0, "pitch_k": 1.0},
	]
	var hw_flat := maxf(0.014, hw_body - tip_r)
	for deg_a: float in [25.0, 52.0, 74.0, 90.0]:
		var ar := deg_to_rad(deg_a)
		blade_stations.append({
			"r": r_tip_round + tip_r * sin(ar),
			"hw": hw_flat + tip_r * cos(ar),
			"t": 0.0045,
			"cam": 0.0008 * cos(ar),
			"y_off": 0.0,
			"pitch_k": 1.0,
		})
	_emit_solid_ribbon(b, "fan_white", u_rad, u_tan, blade_stations, pitch_rad, COL_WHITE_LO, COL_WHITE_HI)

	# Gân tay đỡ cổ cánh từ bên trong khe bầu quạt (r = 0.102 .. 0.220)
	var bracket_stations := [
		{"r": 0.102, "hw": 0.018, "t": 0.0080, "cam": 0.0005, "y_off": 0.0, "pitch_k": 0.15},
		{"r": 0.120, "hw": 0.0185, "t": 0.0084, "cam": 0.0006, "y_off": 0.0, "pitch_k": 0.55},
		{"r": 0.152, "hw": 0.020, "t": 0.0088, "cam": 0.0008, "y_off": 0.0, "pitch_k": 1.0},
		{"r": 0.186, "hw": 0.018, "t": 0.0084, "cam": 0.0008, "y_off": 0.0, "pitch_k": 1.0},
		{"r": 0.220, "hw": 0.012, "t": 0.0066, "cam": 0.0006, "y_off": 0.0, "pitch_k": 1.0},
	]
	_emit_solid_ribbon(b, "fan_white", u_rad, u_tan, bracket_stations, pitch_rad, COL_WHITE_LO, COL_WHITE_HI)

	# Đệm khe mảnh ngay mép vỏ bầu quạt (r = 0.118 .. 0.123)
	var slot_collar := [
		{"r": 0.118, "hw": 0.0205, "t": 0.0092, "cam": 0.0, "y_off": 0.0, "pitch_k": 0.50},
		{"r": 0.123, "hw": 0.0205, "t": 0.0092, "cam": 0.0, "y_off": 0.0, "pitch_k": 0.65},
	]
	_emit_solid_ribbon(b, "fan_seam", u_rad, u_tan, slot_collar, pitch_rad, COL_SEAM_LO, COL_SEAM_HI)


func _build_rotor(mats: Dictionary) -> Node3D:
	var rotor_node := Node3D.new()
	rotor_node.name = "Rotor"

	var b_hub := Builder.new()
	b_hub.mats = mats
	_build_motor_hub(b_hub)
	rotor_node.add_child(b_hub.commit("MotorHubMesh", true))

	var b_blades := Builder.new()
	b_blades.mats = mats
	var r_tip := maxf(0.32, blade_span * 0.5)
	var pitch_rad := deg_to_rad(blade_pitch_deg)
	for k: int in 3:
		var ang := deg_to_rad(-90.0 + float(k) * 120.0)
		var u_rad := Vector3(cos(ang), 0.0, sin(ang))
		var u_tan := Vector3(-sin(ang), 0.0, cos(ang))
		_emit_blade_with_bracket(b_blades, u_rad, u_tan, r_tip, pitch_rad)
		_build_blade_rivets(b_blades, u_rad, u_tan, pitch_rad)
	rotor_node.add_child(b_blades.commit("BladesMesh", true))

	return rotor_node


func _build(root: Node3D) -> void:
	var base_mats: Dictionary = Palette.materials()
	var mats: Dictionary = _create_fan_materials(base_mats)
	root.add_child(_build_static_mount(mats))
	root.add_child(_build_rotor(mats))
