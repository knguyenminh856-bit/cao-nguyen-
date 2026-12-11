@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Ghế Đá Mài Granito Sân Trường Lưng Cong Bo Tròn (Tĩnh 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5286.jpg, IMG_5311.jpg, IMG_5398.jpg, 3a76705be9_s000 (1 u = 1 m = 32 texels).
## Kích thước chuẩn: 1.20 m (X) × 0.52 m (Z) × 0.78 m (Y).
## Origin (0, 0, 0) tại tâm mặt đáy 2 chân ghế tiếp đất (min_y = 0.0), mặt ngồi & chữ tựa lưng hướng +Z.

const FloraPalette := preload("res://textures/cao_nguyen/flora_palette.gd")

const BASE_LENGTH: float = 1.20
const BACK_TILT_DEG: float = 12.0

const AO_DARK: Color = Color(0.66, 0.69, 0.77)
const AO_MID: Color = Color(0.81, 0.83, 0.88)
const AO_HI: Color = Color(0.82, 0.83, 0.85)
const AO_UNDER: Color = Color(0.55, 0.58, 0.67)

@export_range(0.90, 1.80, 0.02) var bench_length: float = 1.20:
	set(v):
		bench_length = clampf(v, 0.90, 1.80)
		_queue()

@export_enum("VietinBank (Xanh Dương)", "Đoàn KTSP (Chữ Trắng)", "Trơn Không Chữ", "Lớp 12A4 (2024-2025)") var bench_style: int = 0:
	set(v):
		bench_style = clampi(v, 0, 3)
		_queue()

@export_enum("Xám Sáng Đá Mài", "Xám Xanh Rêu") var granito_tone: int = 0:
	set(v):
		granito_tone = clampi(v, 0, 1)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


static func clear_caches() -> void:
	pass


func footprint_world() -> Rect2:
	var hx: float = bench_length * 0.5
	var r := Rect2(-hx, -0.26, bench_length, 0.52)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in 4:
		var c: Vector2 = r.position + r.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _create_materials() -> Dictionary:
	# Đá mài granito bóng (mặt ghế & mặt trước tựa lưng): ramp 4-tone gọn sắc độ + hạt tiêu dịu (hết mảng camo & hết lóa trắng).
	var polished_ramp: Array = (
		["#9ea4aa", "#b6bcc1", "#cfd4d8", "#e6e9ec"]
		if granito_tone == 0
		else ["#364a44", "#49615a", "#5f7a72", "#79948b"]
	)
	var polished_chip_hi: String = "#f2f4f6" if granito_tone == 0 else "#8aa39a"
	var polished_chip_dk: String = "#8b9198" if granito_tone == 0 else "#2b3b37"

	# Xi măng đá đúc nhám mờ (2 chân vòm, mặt sau lưng tựa, gầm mặt ghế): dùng pattern=34 mịn sạch tự nhiên đúng IMG_5286 & IMG_5311.
	var raw_ramp: Array = (
		["#585e66", "#6e747c", "#858b93", "#9da3aa"]
		if granito_tone == 0
		else ["#232f2c", "#32413e", "#445551", "#586b66"]
	)

	var mats: Dictionary = {
		"granito_polished": FloraPalette._smat(32, polished_ramp, {
			"texel": 32.0,
			"chip_light": polished_chip_hi,
			"chip_dark": polished_chip_dk,
			"rough": 0.72,
			"spec": 0.14,
			"bump": 0.05,
		}),
		"granito_raw": FloraPalette._smat(34, raw_ramp, {
			"texel": 32.0,
			"rough": 0.88,
			"spec": 0.12,
			"bump": 0.14,
			"moss": 0.04,
		}),
	}

	if bench_style != 2:
		var decal_img: Image = _make_backrest_decal_image(bench_style)
		var decal_mat: StandardMaterial3D = FloraPalette.make_sign_plate_material(decal_img, false)
		decal_mat.roughness = 0.56
		decal_mat.metallic_specular = 0.18
		mats["backrest_decal"] = decal_mat

	return mats


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	var half_len: float = bench_length * 0.5
	var leg_inset: float = clampf(bench_length * 0.135, 0.11, 0.18)
	var leg_x: float = half_len - leg_inset

	_build_leg(b, -leg_x)
	_build_leg(b, leg_x)
	_build_seat_slab(b, half_len)
	_build_backrest_slab(b, half_len)

	if bench_style != 2:
		_build_backrest_decal(b, half_len)

	var mi: MeshInstance3D = b.commit("GheDaGranitoSanTruongMesh", true)
	root.add_child(mi)


## Dựng 1 chân đá mài đúc liền khối dạng vòm cong thanh thoát chảy mượt xuống nền y=0.0 + trụ tựa lưng nghiêng 12° phía sau.
## Chia 3 dải quad khép kín liên thông không T-junction: chân trước, cầu vòm giữa, chân sau + trụ lưng.
func _build_leg(b: Builder, cx: float) -> void:
	var ht: float = 0.035 # bề dày chân 0.070 m
	var x0: float = cx - ht
	var x1: float = cx + ht

	# 1. Dải chân trước uốn cong mềm loe nhẹ chân đế chạm phẳng y=0.0 (đúng IMG_5311.jpg & IMG_5286.jpg)
	var f_out: Array[Vector2] = [
		Vector2(0.246, 0.000),
		Vector2(0.232, 0.055),
		Vector2(0.219, 0.130),
		Vector2(0.214, 0.212),
		Vector2(0.220, 0.295),
		Vector2(0.230, 0.366),
	]
	var f_in: Array[Vector2] = [
		Vector2(0.152, 0.000),
		Vector2(0.146, 0.055),
		Vector2(0.134, 0.130),
		Vector2(0.116, 0.206),
		Vector2(0.120, 0.295),
		Vector2(0.124, 0.366),
	]
	_emit_leg_strip(b, "granito_raw", x0, x1, f_out, f_in, true, true, 0, 2, true, true, 0.000, 0.366)

	# 2. Dải cầu vòm giữa (nối khớp chính xác với f_in[3..5] ở phía trước và r_in[3..5] ở phía sau)
	var b_top: Array[Vector2] = [
		Vector2(0.124, 0.366),
		Vector2(0.084, 0.364),
		Vector2(0.044, 0.362),
		Vector2(0.004, 0.361),
		Vector2(-0.036, 0.362),
		Vector2(-0.074, 0.364),
		Vector2(-0.108, 0.366),
	]
	var b_bot: Array[Vector2] = [
		Vector2(0.116, 0.206),
		Vector2(0.086, 0.234),
		Vector2(0.048, 0.250),
		Vector2(0.006, 0.254),
		Vector2(-0.034, 0.249),
		Vector2(-0.068, 0.232),
		Vector2(-0.098, 0.206),
	]
	_emit_arch_bridge(b, "granito_raw", x0, x1, b_top, b_bot)

	# 3. Dải chân sau loe nhẹ xuống y=0.0 + trụ nghiêng 12° thuôn mượt chạy lên nâng lưng tựa tới y=0.744
	var r_out: Array[Vector2] = [
		Vector2(-0.224, 0.000),
		Vector2(-0.208, 0.055),
		Vector2(-0.192, 0.130),
		Vector2(-0.181, 0.206),
		Vector2(-0.175, 0.295),
		Vector2(-0.173, 0.366),
		Vector2(-0.188, 0.425),
		Vector2(-0.206, 0.495),
		Vector2(-0.226, 0.585),
		Vector2(-0.243, 0.670),
		Vector2(-0.254, 0.744),
	]
	var r_in: Array[Vector2] = [
		Vector2(-0.128, 0.000),
		Vector2(-0.122, 0.055),
		Vector2(-0.112, 0.130),
		Vector2(-0.098, 0.206),
		Vector2(-0.103, 0.295),
		Vector2(-0.108, 0.366),
		Vector2(-0.132, 0.420),
		Vector2(-0.155, 0.495),
		Vector2(-0.174, 0.585),
		Vector2(-0.192, 0.670),
		Vector2(-0.208, 0.744),
	]
	_emit_rear_leg_and_strut(b, "granito_raw", x0, x1, r_out, r_in)


func _ao_for_y(y: float, y_min: float, y_max: float) -> Color:
	var t: float = clampf((y - y_min) / maxf(0.001, y_max - y_min), 0.0, 1.0)
	return AO_DARK.lerp(AO_HI, t)


func _emit_leg_strip(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	out_pts: Array[Vector2],
	in_pts: Array[Vector2],
	cap_bot: bool,
	cap_top: bool,
	in_wall_from: int,
	in_wall_to: int,
	out_faces_pos_z: bool,
	emit_all_out: bool,
	y_min: float,
	y_max: float
) -> void:
	var n: int = out_pts.size()
	for k: int in range(n - 1):
		var o0 := out_pts[k]
		var o1 := out_pts[k + 1]
		var i0 := in_pts[k]
		var i1 := in_pts[k + 1]
		var c0: Color = _ao_for_y((o0.y + i0.y) * 0.5, y_min, y_max)
		var c1: Color = _ao_for_y((o1.y + i1.y) * 0.5, y_min, y_max)

		b.quad(key, Vector3(x0, o0.y, o0.x), Vector3(x0, i0.y, i0.x), Vector3(x0, i1.y, i1.x), Vector3(x0, o1.y, o1.x), Vector3.LEFT, c0, c1)
		b.quad(key, Vector3(x1, i0.y, i0.x), Vector3(x1, o0.y, o0.x), Vector3(x1, o1.y, o1.x), Vector3(x1, i1.y, i1.x), Vector3.RIGHT, c0, c1)

		if emit_all_out:
			var d_o: Vector2 = o1 - o0
			var n_o := Vector3(0.0, -d_o.x, d_o.y).normalized()
			if (out_faces_pos_z and n_o.z < 0.0) or (not out_faces_pos_z and n_o.z > 0.0):
				n_o = -n_o
			b.quad(key, Vector3(x0, o0.y, o0.x), Vector3(x1, o0.y, o0.x), Vector3(x1, o1.y, o1.x), Vector3(x0, o1.y, o1.x), n_o, c0, c1)

		if k >= in_wall_from and k <= in_wall_to:
			var d_i: Vector2 = i1 - i0
			var n_i := Vector3(0.0, d_i.x, -d_i.y).normalized()
			if (out_faces_pos_z and n_i.z > 0.0) or (not out_faces_pos_z and n_i.z < 0.0):
				n_i = -n_i
			b.quad(key, Vector3(x0, i0.y, i0.x), Vector3(x1, i0.y, i0.x), Vector3(x1, i1.y, i1.x), Vector3(x0, i1.y, i1.x), n_i, AO_UNDER, AO_MID)

	if cap_bot:
		var ob := out_pts[0]
		var ib := in_pts[0]
		b.quad(key, Vector3(x0, ob.y, ob.x), Vector3(x1, ob.y, ob.x), Vector3(x1, ib.y, ib.x), Vector3(x0, ib.y, ib.x), Vector3.DOWN, AO_DARK, AO_DARK)
	if cap_top:
		var ot := out_pts[n - 1]
		var it := in_pts[n - 1]
		b.quad(key, Vector3(x0, ot.y, ot.x), Vector3(x1, ot.y, ot.x), Vector3(x1, it.y, it.x), Vector3(x0, it.y, it.x), Vector3.UP, AO_MID, AO_MID)


func _emit_arch_bridge(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	top_pts: Array[Vector2],
	bot_pts: Array[Vector2]
) -> void:
	var n: int = top_pts.size()
	for m: int in range(n - 1):
		var t0 := top_pts[m]
		var t1 := top_pts[m + 1]
		var b0 := bot_pts[m]
		var b1 := bot_pts[m + 1]

		b.quad(key, Vector3(x0, b0.y, b0.x), Vector3(x0, b1.y, b1.x), Vector3(x0, t1.y, t1.x), Vector3(x0, t0.y, t0.x), Vector3.LEFT, AO_UNDER, AO_MID)
		b.quad(key, Vector3(x1, b1.y, b1.x), Vector3(x1, b0.y, b0.x), Vector3(x1, t0.y, t0.x), Vector3(x1, t1.y, t1.x), Vector3.RIGHT, AO_UNDER, AO_MID)

		# Mặt bụng vòm hướng xuống dưới (bottom = true)
		var d_b: Vector2 = b1 - b0
		var n_b := Vector3(0.0, d_b.x, -d_b.y).normalized()
		if n_b.y > 0.0:
			n_b = -n_b
		b.quad(key, Vector3(x0, b0.y, b0.x), Vector3(x1, b0.y, b0.x), Vector3(x1, b1.y, b1.x), Vector3(x0, b1.y, b1.x), n_b, AO_UNDER, AO_UNDER)

		var d_t: Vector2 = t1 - t0
		var n_t := Vector3(0.0, -d_t.x, d_t.y).normalized()
		if n_t.y < 0.0:
			n_t = -n_t
		b.quad(key, Vector3(x0, t0.y, t0.x), Vector3(x1, t0.y, t0.x), Vector3(x1, t1.y, t1.x), Vector3(x0, t1.y, t1.x), n_t, AO_MID, AO_MID)


func _emit_rear_leg_and_strut(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	r_out: Array[Vector2],
	r_in: Array[Vector2]
) -> void:
	var n: int = r_out.size()
	for k: int in range(n - 1):
		var o0 := r_out[k]
		var o1 := r_out[k + 1]
		var i0 := r_in[k]
		var i1 := r_in[k + 1]
		var c0: Color = _ao_for_y((o0.y + i0.y) * 0.5, 0.0, 0.744)
		var c1: Color = _ao_for_y((o1.y + i1.y) * 0.5, 0.0, 0.744)

		b.quad(key, Vector3(x0, i0.y, i0.x), Vector3(x0, o0.y, o0.x), Vector3(x0, o1.y, o1.x), Vector3(x0, i1.y, i1.x), Vector3.LEFT, c0, c1)
		b.quad(key, Vector3(x1, o0.y, o0.x), Vector3(x1, i0.y, i0.x), Vector3(x1, i1.y, i1.x), Vector3(x1, o1.y, o1.x), Vector3.RIGHT, c0, c1)

		var d_o: Vector2 = o1 - o0
		var n_o := Vector3(0.0, d_o.x, -d_o.y).normalized()
		if n_o.z > 0.0:
			n_o = -n_o
		b.quad(key, Vector3(x0, o0.y, o0.x), Vector3(x1, o0.y, o0.x), Vector3(x1, o1.y, o1.x), Vector3(x0, o1.y, o1.x), n_o, c0, c1)

		if k != 3 and k != 4:
			var d_i: Vector2 = i1 - i0
			var n_i := Vector3(0.0, -d_i.x, d_i.y).normalized()
			if n_i.z < 0.0:
				n_i = -n_i
			var ci0: Color = AO_UNDER if k < 3 else c0
			var ci1: Color = AO_MID if k < 3 else c1
			b.quad(key, Vector3(x0, i0.y, i0.x), Vector3(x1, i0.y, i0.x), Vector3(x1, i1.y, i1.x), Vector3(x0, i1.y, i1.x), n_i, ci0, ci1)

	# Đáy gót chân sau phẳng tại y = 0.0 (bottom = true)
	var ob := r_out[0]
	var ib := r_in[0]
	b.quad(key, Vector3(x0, ob.y, ob.x), Vector3(x1, ob.y, ob.x), Vector3(x1, ib.y, ib.x), Vector3(x0, ib.y, ib.x), Vector3.DOWN, AO_DARK, AO_DARK)

	# Đỉnh vát trên cùng của trụ tựa lưng (y = 0.744)
	var ot := r_out[n - 1]
	var it := r_in[n - 1]
	var n_top := Vector3(0.0, 0.978, -0.208).normalized()
	b.quad(key, Vector3(x0, ot.y, ot.x), Vector3(x1, ot.y, ot.x), Vector3(x1, it.y, it.x), Vector3(x0, it.y, it.x), n_top, AO_MID, AO_MID)


## Dựng mặt ghế đá mài granito dày 0.048m, bo tròn cả 4 góc mặt bằng X-Z lẫn gờ mũi bullnose +Z,
## hơi trũng công thái học ở y=0.41m, bật đầy đủ mặt gầm (bottom = true).
func _build_seat_slab(b: Builder, half_len: float) -> void:
	var z_center: float = 0.068
	var hz_base: float = 0.194 # z in [-0.126 .. +0.262] => sâu 0.388 m, tổng sâu ghế ~0.516 m
	var cr_base: float = 0.036

	# 7 vòng chồng từ gầm ghế (y=0.363) vòng qua gờ mũi bullnose lên mặt ngồi hơi trũng (y=0.405..0.413)
	var specs: Array = [
		{"inset": 0.014, "y": 0.363, "mat": "granito_raw", "under": true},
		{"inset": 0.005, "y": 0.367, "mat": "granito_raw", "under": true},
		{"inset": 0.000, "y": 0.376, "mat": "granito_polished", "under": false},
		{"inset": -0.003, "y": 0.389, "mat": "granito_polished", "under": false},
		{"inset": 0.000, "y": 0.403, "mat": "granito_polished", "under": false},
		{"inset": 0.006, "y": 0.411, "mat": "granito_polished", "under": false},
		{"inset": 0.016, "y": 0.413, "mat": "granito_polished", "under": false},
	]

	var rings: Array[Array] = []
	for sp_raw: Variant in specs:
		var sp: Dictionary = sp_raw
		var ins: float = float(sp["inset"])
		var y_base: float = float(sp["y"])
		var hx_r: float = half_len - 0.003 - ins
		var hz_r: float = hz_base - 0.003 - ins
		var cr_r: float = maxf(0.010, cr_base - ins * 0.7)
		rings.append(_seat_rounded_ring(hx_r, hz_r, cr_r, z_center, y_base, hz_base))

	var ref_center := Vector3(0.0, 0.388, z_center)
	for s: int in range(rings.size() - 1):
		var ra: Array = rings[s]
		var rb: Array = rings[s + 1]
		var sp_lo: Dictionary = specs[s]
		var is_under: bool = bool(sp_lo["under"])
		var mat_key: String = String(sp_lo["mat"])
		var n: int = ra.size()
		for i: int in range(n):
			var j: int = (i + 1) % n
			var a0: Vector3 = ra[i]
			var a1: Vector3 = ra[j]
			var b0: Vector3 = rb[i]
			var b1: Vector3 = rb[j]
			var fn: Vector3 = (a1 - a0).cross(b0 - a0)
			if fn.length_squared() < 1e-12:
				continue
			fn = fn.normalized()
			var mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
			if fn.dot(mid - ref_center) < 0.0:
				fn = -fn
			var use_under: bool = is_under or fn.y < -0.45
			var mk: String = "granito_raw" if use_under else mat_key
			var clo: Color = AO_UNDER if use_under else (AO_MID if fn.y < 0.35 else AO_HI)
			var chi: Color = AO_UNDER if use_under else AO_HI
			b.quad(mk, a0, a1, b1, b0, fn, clo, chi)

	# Bịt kín mặt gầm ghế (bottom = true, hướng xuống dưới)
	var r_bot: Array = rings[0]
	var c_bot := Vector3(0.0, 0.363 - 0.006, z_center)
	_cap_seat_ring(b, "granito_raw", r_bot, c_bot, false, AO_UNDER, AO_UNDER)

	# Bịt kín mặt ngồi trên (đá mài bóng hơi trũng nhẹ ở giữa)
	var r_top: Array = rings[rings.size() - 1]
	var c_top := Vector3(0.0, 0.413 - 0.007, z_center)
	_cap_seat_ring(b, "granito_polished", r_top, c_top, true, AO_MID.lerp(AO_HI, 0.72), AO_HI)


func _seat_rounded_ring(hx: float, hz: float, cr: float, z_center: float, y_base: float, hz_ref: float) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var segs: int = 4
	var corners: Array = [
		{"cx": hx - cr, "cz": hz - cr, "a0": 0.0},
		{"cx": -hx + cr, "cz": hz - cr, "a0": PI * 0.5},
		{"cx": -hx + cr, "cz": -hz + cr, "a0": PI},
		{"cx": hx - cr, "cz": -hz + cr, "a0": PI * 1.5},
	]
	for c_idx: int in range(4):
		var c: Dictionary = corners[c_idx]
		var cx: float = float(c["cx"])
		var cz: float = float(c["cz"])
		var a0: float = float(c["a0"])
		for i: int in range(segs + 1):
			var ang: float = a0 + (PI * 0.5) * (float(i) / float(segs))
			var px: float = cx + cos(ang) * cr
			var pz_rel: float = cz + sin(ang) * cr
			var uz: float = clampf(pz_rel / maxf(0.01, hz_ref), -1.0, 1.0)
			var scoop: float = -0.007 * cos(uz * PI * 0.5)
			pts.append(Vector3(px, y_base + scoop, z_center + pz_rel))
		# Thêm các điểm chia đều trên cạnh dài trước (+Z) và sau (-Z) để độ trũng mượt đều
		if c_idx == 0 or c_idx == 2:
			var next_c: Dictionary = corners[(c_idx + 1) % 4]
			var x_start: float = float(c["cx"])
			var x_end: float = float(next_c["cx"])
			var z_edge: float = hz if c_idx == 0 else -hz
			var steps: int = 6
			for k: int in range(1, steps):
				var t: float = float(k) / float(steps)
				var px_m: float = lerpf(x_start, x_end, t)
				var uz_m: float = clampf(z_edge / maxf(0.01, hz_ref), -1.0, 1.0)
				var scoop_m: float = -0.007 * cos(uz_m * PI * 0.5)
				pts.append(Vector3(px_m, y_base + scoop_m, z_center + z_edge))
	return pts


func _cap_seat_ring(
	b: Builder,
	key: String,
	ring: Array,
	center_pt: Vector3,
	face_up: bool,
	edge_col: Color,
	center_col: Color
) -> void:
	var n: int = ring.size()
	for i: int in range(n):
		var j: int = (i + 1) % n
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[j]
		if p0.distance_squared_to(p1) < 1e-10:
			continue
		var fn: Vector3 = (p1 - p0).cross(center_pt - p0)
		if fn.length_squared() < 1e-12:
			fn = Vector3.UP if face_up else Vector3.DOWN
		else:
			fn = fn.normalized()
			if (face_up and fn.y < 0.0) or (not face_up and fn.y > 0.0):
				fn = -fn
		b.tri(key, [p0, p1, center_pt], [fn, fn, fn], Builder.NO_UV, [edge_col, edge_col, center_col])


## Dựng tấm tựa lưng đá mài granito ngả sau 12°, đỉnh y=0.78m, bo góc mềm 4 góc, vòm đỉnh cong nhẹ & vát cạnh 2 mặt.
func _build_backrest_slab(b: Builder, half_len: float) -> void:
	var tilt: float = deg_to_rad(BACK_TILT_DEG)
	var u_up := Vector3(0.0, cos(tilt), -sin(tilt)).normalized()
	var u_fwd := Vector3(0.0, sin(tilt), cos(tilt)).normalized()
	var base_origin := Vector3(0.0, 0.495, -0.140)
	var half_thick: float = 0.022 # bề dày 0.044 m
	var bevel_t: float = 0.007
	var back_h: float = (0.780 - 0.495 - (half_thick - bevel_t) * sin(tilt)) / cos(tilt) # đỉnh đạt đúng y = 0.780 m

	var ring_outer_2d: Array[Vector2] = _rounded_backrest_2d(half_len, back_h, 0.044, 0.026, 0.008, 4)
	var center_2d := Vector2(0.0, back_h * 0.5)
	var ring_inner_2d: Array[Vector2] = _inset_poly2(ring_outer_2d, center_2d, 0.008)

	var ring_back_in: Array[Vector3] = _map_backrest_ring(ring_inner_2d, base_origin, u_up, u_fwd, -half_thick)
	var ring_back_out: Array[Vector3] = _map_backrest_ring(ring_outer_2d, base_origin, u_up, u_fwd, -half_thick + bevel_t)
	var ring_front_out: Array[Vector3] = _map_backrest_ring(ring_outer_2d, base_origin, u_up, u_fwd, half_thick - bevel_t)
	var ring_front_in: Array[Vector3] = _map_backrest_ring(ring_inner_2d, base_origin, u_up, u_fwd, half_thick)

	var center_back: Vector3 = base_origin + u_up * center_2d.y - u_fwd * half_thick
	var center_front: Vector3 = base_origin + u_up * center_2d.y + u_fwd * half_thick
	var center_mid: Vector3 = base_origin + u_up * center_2d.y

	# 1. Mặt trước tựa lưng (đá mài bóng sáng, hướng +Z)
	_cap_loop_fan(b, "granito_polished", ring_front_in, center_front, u_fwd, AO_MID.lerp(AO_HI, 0.65), AO_HI)

	# 2. Mặt sau tựa lưng (xi măng đá mài thô tối hơn, hướng -Z)
	_cap_loop_fan(b, "granito_raw", ring_back_in, center_back, -u_fwd, AO_DARK.lerp(AO_MID, 0.42), AO_MID)

	# 3. Các dải viền vát trước, thành cạnh (trên/trái/phải/dưới bottom=true) và viền vát sau
	_loft_backrest_band(b, ring_back_in, ring_back_out, center_mid, true)
	_loft_backrest_band(b, ring_back_out, ring_front_out, center_mid, false)
	_loft_backrest_band(b, ring_front_out, ring_front_in, center_mid, false)


func _rounded_backrest_2d(
	hx: float,
	h: float,
	r_top: float,
	r_bot: float,
	top_arch: float,
	segs: int
) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var rt: float = minf(r_top, minf(hx * 0.4, h * 0.4))
	var rb: float = minf(r_bot, minf(hx * 0.4, h * 0.4))

	var c_tr := Vector2(hx - rt, h - top_arch - rt)
	for i: int in range(segs + 1):
		var a: float = (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector2(c_tr.x + cos(a) * rt, c_tr.y + sin(a) * rt))

	var top_steps: int = 8
	for k: int in range(1, top_steps):
		var t: float = float(k) / float(top_steps)
		var px: float = lerpf(hx - rt, -hx + rt, t)
		var u: float = clampf(absf(px) / maxf(0.01, hx - rt), 0.0, 1.0)
		var arch: float = top_arch * cos(u * PI * 0.5)
		pts.append(Vector2(px, h - top_arch + arch))

	var c_tl := Vector2(-hx + rt, h - top_arch - rt)
	for i: int in range(segs + 1):
		var a: float = PI * 0.5 + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector2(c_tl.x + cos(a) * rt, c_tl.y + sin(a) * rt))

	var c_bl := Vector2(-hx + rb, rb)
	for i: int in range(segs + 1):
		var a: float = PI + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector2(c_bl.x + cos(a) * rb, c_bl.y + sin(a) * rb))

	var c_br := Vector2(hx - rb, rb)
	for i: int in range(segs + 1):
		var a: float = PI * 1.5 + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector2(c_br.x + cos(a) * rb, c_br.y + sin(a) * rb))

	return pts


func _map_backrest_ring(
	pts_2d: Array[Vector2],
	origin: Vector3,
	u_up: Vector3,
	u_fwd: Vector3,
	t_offset: float
) -> Array[Vector3]:
	var out: Array[Vector3] = []
	out.resize(pts_2d.size())
	for i: int in range(pts_2d.size()):
		var p: Vector2 = pts_2d[i]
		out[i] = origin + Vector3(p.x, 0.0, 0.0) + u_up * p.y + u_fwd * t_offset
	return out


func _loft_backrest_band(
	b: Builder,
	ring_a: Array[Vector3],
	ring_b: Array[Vector3],
	center_ref: Vector3,
	is_back_bevel: bool
) -> void:
	var n: int = ring_a.size()
	for i: int in range(n):
		var j: int = (i + 1) % n
		var a0: Vector3 = ring_a[i]
		var a1: Vector3 = ring_a[j]
		var b0: Vector3 = ring_b[i]
		var b1: Vector3 = ring_b[j]
		var e1: Vector3 = a1 - a0
		var e2: Vector3 = b0 - a0
		var fn: Vector3 = e1.cross(e2)
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		var mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
		if fn.dot(mid - center_ref) < 0.0:
			fn = -fn
		var is_bottom: bool = fn.y < -0.45
		var mat_key: String = "granito_raw" if (is_back_bevel or is_bottom) else "granito_polished"
		var c_lo: Color = AO_UNDER if is_bottom else (AO_DARK if is_back_bevel else AO_MID)
		var c_hi: Color = AO_UNDER if is_bottom else (AO_MID if is_back_bevel else AO_HI)
		b.quad(mat_key, a0, a1, b1, b0, fn, c_lo, c_hi)


func _cap_loop_fan(
	b: Builder,
	key: String,
	ring: Array[Vector3],
	center_pt: Vector3,
	normal_dir: Vector3,
	edge_col: Color,
	center_col: Color
) -> void:
	var n: int = ring.size()
	var nn: Vector3 = normal_dir.normalized()
	for i: int in range(n):
		var j: int = (i + 1) % n
		if ring[i].distance_squared_to(ring[j]) < 1e-10:
			continue
		b.tri(key, [ring[i], ring[j], center_pt], [nn, nn, nn], Builder.NO_UV, [edge_col, edge_col, center_col])


func _inset_poly2(pts: Array[Vector2], center: Vector2, amount: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.resize(pts.size())
	for i: int in range(pts.size()):
		var v: Vector2 = pts[i] - center
		var len_v: float = v.length()
		if len_v > amount + 0.002:
			out[i] = center + v * ((len_v - amount) / len_v)
		else:
			out[i] = center + v * 0.5
	return out


## Dựng tấm chữ/logo pixel art in trực tiếp lên mặt trước tựa lưng (+Z), không nền hộp, lọc Nearest.
func _build_backrest_decal(b: Builder, half_len: float) -> void:
	var tilt: float = deg_to_rad(BACK_TILT_DEG)
	var u_up := Vector3(0.0, cos(tilt), -sin(tilt)).normalized()
	var u_fwd := Vector3(0.0, sin(tilt), cos(tilt)).normalized()
	var base_origin := Vector3(0.0, 0.495, -0.140)
	var half_thick: float = 0.022
	var bevel_t: float = 0.007
	var back_h: float = (0.780 - 0.495 - (half_thick - bevel_t) * sin(tilt)) / cos(tilt)

	var hw: float = minf(half_len - 0.11, 0.47)
	var s_center: float = back_h * 0.50
	var hh: float = 0.104
	var s0: float = s_center - hh
	var s1: float = s_center + hh
	var offset: Vector3 = u_fwd * (half_thick + 0.0026)

	var tl: Vector3 = base_origin + Vector3(-hw, 0.0, 0.0) + u_up * s1 + offset
	var tr: Vector3 = base_origin + Vector3(hw, 0.0, 0.0) + u_up * s1 + offset
	var br: Vector3 = base_origin + Vector3(hw, 0.0, 0.0) + u_up * s0 + offset
	var bl: Vector3 = base_origin + Vector3(-hw, 0.0, 0.0) + u_up * s0 + offset

	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)

	b.tri("backrest_decal", [tl, tr, br], [u_fwd, u_fwd, u_fwd], [uv_tl, uv_tr, uv_br], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("backrest_decal", [tl, br, bl], [u_fwd, u_fwd, u_fwd], [uv_tl, uv_br, uv_bl], [Color.WHITE, Color.WHITE, Color.WHITE])


func _make_backrest_decal_image(style: int) -> Image:
	var w: int = 136
	var h: int = 30
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	if style == 0:
		# Style 0: "VietinBank" xanh dương đậm sắc nét + logo đồng tiền tròn xanh-đỏ nằm hơi cao bên phải chữ "k" (đúng IMG_5286.jpg)
		var c_blue_dk := Color.html("#153060")
		var c_blue := Color.html("#1f4c94")
		var c_blue_hi := Color.html("#2f68bd")
		var c_red_dk := Color.html("#9e1c2b")
		var c_red := Color.html("#cf2e3e")

		var glyphs: Dictionary = _vietinbank_glyphs()
		var word: String = "VietinBank"
		var cursor_x: int = 15
		var base_y: int = 11
		for idx: int in range(word.length()):
			var ch: String = word[idx]
			var rows: Array = glyphs.get(ch, [])
			var gw: int = 0
			for ry: int in range(rows.size()):
				var row_str: String = String(rows[ry])
				gw = maxi(gw, row_str.length())
				for rx: int in range(row_str.length()):
					if row_str[rx] == "#":
						var px: int = cursor_x + rx
						var py: int = base_y + ry
						if px >= 0 and px < w and py >= 0 and py < h:
							var col: Color = c_blue_hi if ry <= 1 else (c_blue if ry <= 7 else c_blue_dk)
							img.set_pixel(px, py, col)
			cursor_x += gw + 2

		# Logo tròn đồng tiền VietinBank đặt lệch cao hơn vai chữ 'k' đúng như IMG_5286.jpg
		var cx: float = float(cursor_x + 9)
		var cy: float = 13.0
		var r_out: float = 8.5
		var hole_half: float = 2.0
		for py: int in range(2, 24):
			for px: int in range(int(cx) - 10, int(cx) + 11):
				if px < 0 or px >= w or py < 0 or py >= h:
					continue
				var dx: float = float(px) - cx
				var dy: float = float(py) - cy
				var dist: float = sqrt(dx * dx + dy * dy)
				if dist <= r_out:
					# Lỗ vuông giữa đồng tiền trong suốt để thấy đá granito bên dưới
					if absf(dx) <= hole_half and absf(dy) <= hole_half:
						continue
					# Phần dưới màu đỏ lưỡi liềm, phần trên xanh dương VietinBank đồng nhất (không bị vạch đen giữa!)
					if dy > 2.3:
						img.set_pixel(px, py, c_red if dy < 5.6 else c_red_dk)
					else:
						img.set_pixel(px, py, c_blue_hi if dy < -4.0 else (c_blue if dist < r_out - 1.2 else c_blue_dk))
	elif style == 3:
		# dot01_p15_G17: inscription on the west bench of the paired green seats.
		var ink := Color.html("#f0f3f7")
		var shadow := Color.html("#454c57")
		_draw_small_text(img, "TẬP THỂ LỚP 12A4", 34, 4, ink, shadow)
		_draw_small_text(img, "NĂM HỌC 2024 - 2025", 25, 14, ink, shadow)
		_draw_small_text(img, "KÍNH TẶNG", 49, 23, ink, shadow)
	else:
		# Style 1: "DOAN KTSP DH TAY NGUYEN / 2022 - 2023 / KINH TANG" chữ trắng sắc nét (đúng IMG_5398.jpg)
		var c_white := Color.html("#f0f3f7")
		var c_shadow := Color.html("#454c57")
		_draw_small_text(img, "DOAN KTSP DH TAY NGUYEN", 10, 5, c_white, c_shadow)
		_draw_small_text(img, "2022 - 2023   KINH TANG", 20, 16, c_white, c_shadow)

	return img


func _vietinbank_glyphs() -> Dictionary:
	return {
		"V": [
			"##.....##",
			"##.....##",
			"##.....##",
			".##...##.",
			".##...##.",
			"..##.##..",
			"..##.##..",
			"...###...",
			"...###...",
			"....#....",
		],
		"i": [
			".##.",
			".##.",
			"....",
			"###.",
			".##.",
			".##.",
			".##.",
			".##.",
			".##.",
			"####",
		],
		"e": [
			".......",
			".......",
			".......",
			".#####.",
			"##...##",
			"#######",
			"##.....",
			"##.....",
			"##...##",
			".#####.",
		],
		"t": [
			"..##...",
			"..##...",
			"######.",
			"..##...",
			"..##...",
			"..##...",
			"..##...",
			"..##...",
			"..##.##",
			"...###.",
		],
		"n": [
			".......",
			".......",
			".......",
			"##.###.",
			"###..##",
			"##...##",
			"##...##",
			"##...##",
			"##...##",
			"##...##",
		],
		"B": [
			"######..",
			"##...##.",
			"##...##.",
			"##...##.",
			"######..",
			"##...##.",
			"##....##",
			"##....##",
			"##...##.",
			"#######.",
		],
		"a": [
			".......",
			".......",
			".......",
			".#####.",
			".....##",
			".######",
			"##...##",
			"##...##",
			"##..###",
			".######",
		],
		"k": [
			"##.....",
			"##.....",
			"##.....",
			"##...##",
			"##..##.",
			"#####..",
			"##..##.",
			"##...##",
			"##...##",
			"##...##",
		],
	}


func _draw_small_text(img: Image, text: String, ox: int, oy: int, fg: Color, bg: Color) -> void:
	var font: Dictionary = {
		"C": [".###", "#...", "#...", "#...", ".###"],
		"L": ["#...", "#...", "#...", "#...", "####"],
		"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
		"1": [".#.", "##.", ".#.", ".#.", "###"],
		"4": ["#..#", "#..#", "####", "...#", "...#"],
		"5": ["####", "#...", "###.", "...#", "###."],
		# Accented capitals begin three pixels above the other letters.
		"Ậ": ["....", ".##.", "#..#", ".##.", "#..#", "####", "#..#", "#..#", "....", "..#."],
		"Ể": ["..##", "...#", ".##.", "####", "#...", "###.", "#...", "####"],
		"Ớ": ["...#.", "..#..", "....#", ".###.", "#..#.", "#..#.", "#..#.", ".##.."],
		"Ă": ["....", "#..#", ".##.", ".##.", "#..#", "####", "#..#", "#..#"],
		"Ọ": ["....", "....", "....", ".##.", "#..#", "#..#", "#..#", ".##.", "....", "..#."],
		"Í": ["..#", ".#.", "...", "###", ".#.", ".#.", ".#.", "###"],
		"Ặ": ["....", "#..#", ".##.", ".##.", "#..#", "####", "#..#", "#..#", "....", "..#."],
		"A": [".##.", "#..#", "####", "#..#", "#..#"],
		"D": ["###.", "#..#", "#..#", "#..#", "###."],
		"E": ["####", "#...", "###.", "#...", "####"],
		"G": [".###", "#...", "#.##", "#..#", ".###"],
		"H": ["#..#", "#..#", "####", "#..#", "#..#"],
		"I": ["###", ".#.", ".#.", ".#.", "###"],
		"K": ["#..#", "#.#.", "##..", "#.#.", "#..#"],
		"N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
		"O": [".##.", "#..#", "#..#", "#..#", ".##."],
		"P": ["###.", "#..#", "###.", "#...", "#..."],
		"S": [".###", "#...", ".##.", "...#", "###."],
		"T": ["####", ".##.", ".##.", ".##.", ".##."],
		"U": ["#..#", "#..#", "#..#", "#..#", ".##."],
		"Y": ["#..#", "#..#", ".##.", ".##.", ".##."],
		"0": [".##.", "#..#", "#..#", "#..#", ".##."],
		"2": ["###.", "...#", ".##.", "#...", "####"],
		"3": ["###.", "...#", ".##.", "...#", "###."],
		"-": ["....", "....", "###.", "....", "...."],
		" ": ["..", "..", "..", "..", ".."],
	}
	var cx: int = ox
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i: int in range(text.length()):
		var ch: String = text[i]
		var rows: Array = font.get(ch, font[" "])
		var y_shift := -3 if "ẬỂỚĂỌÍẶ".contains(ch) else 0
		var gw: int = 0
		for ry: int in range(rows.size()):
			var rs: String = String(rows[ry])
			gw = maxi(gw, rs.length())
			for rx: int in range(rs.length()):
				if rs[rx] == "#":
					var px: int = cx + rx
					var py: int = oy + ry + y_shift
					if px + 1 >= 0 and px + 1 < w and py + 1 >= 0 and py + 1 < h:
						img.set_pixel(px + 1, py + 1, bg)
					if px >= 0 and px < w and py >= 0 and py < h:
						img.set_pixel(px, py, fg)
		cx += gw + 1
