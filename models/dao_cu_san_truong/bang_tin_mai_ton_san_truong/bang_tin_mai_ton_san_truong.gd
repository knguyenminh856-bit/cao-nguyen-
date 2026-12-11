@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (Tĩnh 100%, 0 hoạt ảnh) — Bảng Tin Học Sinh 3 Khoang Kính Lùa Khung Thép Có Mái Tôn Đỏ 2 Dốc.
## Tham chiếu thực địa: IMG_5235.jpg & IMG_5309.jpg (~3.20 × 0.68 × 2.18 m, chuẩn 1 u = 1 m = 32 texels).
## Origin (0, 0, 0) tại tâm mặt đáy 4 chân trụ sắt tiếp sân gạch (min_y = 0.0), mặt dán áp phích hướng +Z.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0
const POSTER_TPU := 128.0 # 4 × 32 texels/u: bội số nguyên giữ pixel art sắc nét ở lọc Nearest

const AO_GROUND := Color(0.54, 0.58, 0.68)
const AO_BOT := Color(0.68, 0.71, 0.80)
const AO_MID := Color(0.84, 0.86, 0.91)
const AO_HI := Color(0.97, 0.97, 0.99)
const AO_UNDER := Color(0.56, 0.60, 0.70)
const AO_EAVE_TOP := Color(0.72, 0.76, 0.86)

# Font pixel 3×5 (kèm biến thể 4px cho K/M/N) để tiêu đề áp phích ("HOI XUAN", "CLB", "SU KIEN") đọc sắc nét
const FONT_3X5 := {
	"A": [2, 5, 7, 5, 5], "B": [6, 5, 6, 5, 6], "C": [3, 4, 4, 4, 3],
	"D": [6, 5, 5, 5, 6], "E": [7, 4, 6, 4, 7], "G": [3, 4, 5, 5, 3],
	"H": [5, 5, 7, 5, 5], "I": [7, 2, 2, 2, 7], "L": [4, 4, 4, 4, 7],
	"O": [2, 5, 5, 5, 2], "P": [6, 5, 6, 4, 4], "R": [6, 5, 6, 5, 5],
	"S": [3, 4, 2, 1, 6], "T": [7, 2, 2, 2, 2], "U": [5, 5, 5, 5, 7],
	"V": [5, 5, 5, 2, 2], "X": [5, 5, 2, 5, 5], "Y": [5, 5, 2, 2, 2],
	" ": [0, 0, 0, 0, 0], "2": [6, 1, 2, 4, 7], "0": [7, 5, 5, 5, 7],
	"5": [7, 4, 6, 1, 6], "6": [3, 4, 7, 5, 7],
}
const FONT_4X5 := {
	"K": [9, 10, 12, 10, 9],
	"M": [9, 15, 15, 9, 9],
	"N": [9, 13, 15, 11, 9],
}

@export_range(2.20, 4.40, 0.02) var total_width: float = 3.20:
	set(v):
		total_width = clampf(v, 2.20, 4.40)
		_queue()

@export_range(0.50, 0.95, 0.01) var roof_depth: float = 0.68:
	set(v):
		roof_depth = clampf(v, 0.50, 0.95)
		_queue()

@export_range(1.85, 2.60, 0.01) var total_height: float = 2.18:
	set(v):
		total_height = clampf(v, 1.85, 2.60)
		_queue()

@export var show_posters: bool = true:
	set(v):
		show_posters = v
		_cached_mats.clear()
		_queue()

# IMG_5525/26: local U court board only. Keep the catalog model's poster layout elsewhere.
@export var rose_center_panel: bool = false:
	set(v):
		rose_center_panel = v
		_cached_mats.clear()
		_queue()

@export var show_glass_doors: bool = true:
	set(v):
		show_glass_doors = v
		_queue()

var _cached_mats: Dictionary = {}


static func clear_caches() -> void:
	pass


func _init() -> void:
	add_to_group("hd2d_footprint")


func _exit_tree() -> void:
	_cached_mats.clear()


func footprint_world() -> Rect2:
	var hw: float = total_width * 0.5
	var hd: float = roof_depth * 0.5
	var r := Rect2(-hw, -hd, total_width, roof_depth)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _pixel_mat(img: Image, rough: float = 0.84, spec: float = 0.14) -> StandardMaterial3D:
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.texture_repeat = false
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mat.roughness = rough
	mat.metallic_specular = spec
	mat.vertex_color_use_as_albedo = true
	return mat


func _glass_mat(col: Color, rough: float, spec: float) -> StandardMaterial3D:
	var gm := StandardMaterial3D.new()
	gm.albedo_color = col
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	gm.roughness = rough
	gm.metallic = 0.06
	gm.metallic_specular = spec
	return gm


func _create_materials() -> Dictionary:
	var m: Dictionary = {}
	# Bảng màu 4-tone hue-shifted cân chỉnh chuẩn ACES, bám sát tôn đỏ mận đậm & khung thép xám đen trong IMG_5235.jpg.
	# Dùng pattern = 11 cho mái tôn vì 24 sóng tôn hình thang đã dựng hình khối 3D thật (tránh xung đột sọc moiré với pattern = 12).
	m["roof_red"] = _smat(11, ["#2e0e13", "#48171c", "#642225", "#80302e"], {"rough": 0.46, "spec": 0.40, "bump": 0.05})
	m["roof_trim"] = _smat(11, ["#280c11", "#401418", "#591d20", "#732928"], {"rough": 0.48, "spec": 0.36, "bump": 0.04})
	m["roof_under"] = _smat(11, ["#3d4350", "#565e6d", "#727c8c", "#909aa9"], {"rough": 0.58, "spec": 0.34, "bump": 0.05})
	m["steel_frame"] = _smat(11, ["#1a1e26", "#2c323e", "#424a58", "#5b6474"], {"rough": 0.48, "spec": 0.48, "bump": 0.05})
	m["galv_purlin"] = _smat(11, ["#323945", "#4b5463", "#697383", "#8a94a3"], {"rough": 0.46, "spec": 0.50, "bump": 0.04})
	m["alu_trim"] = _smat(11, ["#626a78", "#848d9b", "#a9b1be", "#ced4dd"], {"rough": 0.38, "spec": 0.60, "bump": 0.04})
	m["board_white"] = _smat(11, ["#7c828e", "#9ea4b0", "#c2c7d0", "#e2e5ea"], {"rough": 0.80, "spec": 0.14, "bump": 0.02})
	m["board_back"] = _smat(11, ["#444b58", "#5c6574", "#788291", "#959fad"], {"rough": 0.68, "spec": 0.22, "bump": 0.05})
	m["dark_hardware"] = _smat(11, ["#12151d", "#202530", "#323948", "#485163"], {"rough": 0.42, "spec": 0.52, "bump": 0.03})
	m["glass_pane"] = _glass_mat(Color(0.64, 0.80, 0.88, 0.07), 0.05, 0.90)
	m["glass_edge"] = _glass_mat(Color(0.28, 0.50, 0.56, 0.48), 0.08, 0.86)

	# 3 mặt bảng tin pixel-art sắc nét khớp ảnh thực địa IMG_5235.jpg
	m["bay_face_0"] = _pixel_mat(_paint_bay_image(0), 0.84, 0.12)
	m["bay_face_1"] = _pixel_mat(_paint_bay_image(1), 0.84, 0.12)
	m["bay_face_2"] = _pixel_mat(_paint_bay_image(2), 0.84, 0.12)
	return m


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_BOT, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz: Vector3 = pmax - pmin
	if sz.x <= 0.0004 or sz.y <= 0.0004 or sz.z <= 0.0004:
		return
	b.box(key, Transform3D(Basis(), (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _strut(b: Builder, key: String, p_from: Vector3, p_to: Vector3, w_x: float, thick_perp: float, lo: Color = AO_BOT, hi: Color = AO_HI) -> void:
	var v: Vector3 = p_to - p_from
	var length: float = v.length()
	if length <= 0.001:
		return
	var mid: Vector3 = (p_from + p_to) * 0.5
	var y_dir: Vector3 = v / length
	var x_dir := Vector3.RIGHT
	if absf(y_dir.dot(x_dir)) > 0.98:
		x_dir = Vector3.BACK
	var z_dir: Vector3 = x_dir.cross(y_dir).normalized()
	x_dir = y_dir.cross(z_dir).normalized()
	var xf := Transform3D(Basis(x_dir, y_dir, z_dir), mid)
	b.box(key, xf, Vector3(w_x, length, thick_perp), lo, hi, true)


func _add_uv_quad(b: Builder, key: String, bl: Vector3, br: Vector3, tr: Vector3, tl: Vector3, n: Vector3, col_bot: Color, col_top: Color) -> void:
	var uv_tl := Vector2(0.0, 0.0)
	var uv_tr := Vector2(1.0, 0.0)
	var uv_br := Vector2(1.0, 1.0)
	var uv_bl := Vector2(0.0, 1.0)
	b.tri(key, [tl, tr, br], [n, n, n], [uv_tl, uv_tr, uv_br], [col_top, col_top, col_bot])
	b.tri(key, [tl, br, bl], [n, n, n], [uv_tl, uv_br, uv_bl], [col_top, col_bot, col_bot])


func _build(root: Node3D) -> void:
	var b := Builder.new()
	if _cached_mats.is_empty():
		_cached_mats = _create_materials()
	var mats: Dictionary = _cached_mats
	b.mats = mats

	# Kích thước chuẩn thực địa 3.20 × 0.68 × 2.18 m
	var eave_x_overhang: float = 0.08
	var board_w: float = maxf(1.80, total_width - eave_x_overhang * 2.0) # 3.04 m
	var post_w: float = 0.050
	var post_d: float = 0.050
	var board_y0: float = clampf(total_height - 1.42, 0.56, 0.96) # 0.76 m
	var board_y1: float = board_y0 + 1.12 # 1.88 m
	var ridge_top_y: float = total_height # 2.18 m
	var valley_ridge_y: float = ridge_top_y - 0.044 # 2.136 m
	# Mái ôm sát trên đầu khung bảng như ảnh IMG_5235.jpg (độ dốc ~33°)
	var valley_eave_y: float = board_y1 + 0.036 # 1.916 m

	var post_xs: Array[float] = _compute_post_xs(board_w, post_w)

	_build_steel_frame_and_legs(b, post_xs, post_w, post_d, board_w, board_y0, board_y1, valley_eave_y, valley_ridge_y)
	_build_three_bays(b, post_xs, post_w, board_y0, board_y1)
	_build_corrugated_gable_roof(b, post_xs, valley_eave_y, valley_ridge_y, ridge_top_y)

	var mi: MeshInstance3D = b.commit("BangTinMaiTonSanTruongMesh", true)
	root.add_child(mi)


func _compute_post_xs(board_w: float, post_w: float) -> Array[float]:
	var half_span: float = (board_w - post_w) * 0.5
	var out: Array[float] = []
	for i: int in range(4):
		var t: float = float(i) / 3.0
		out.append(lerpf(-half_span, half_span, t))
	return out


func _build_steel_frame_and_legs(
	b: Builder,
	post_xs: Array[float],
	post_w: float,
	post_d: float,
	board_w: float,
	board_y0: float,
	board_y1: float,
	valley_eave_y: float,
	valley_ridge_y: float
) -> void:
	var half_bw: float = board_w * 0.5
	var half_pw: float = post_w * 0.5
	var half_pd: float = post_d * 0.5
	var half_rd: float = roof_depth * 0.5

	# 1. Bốn trụ thép hộp vuông 0.05×0.05m từ mặt sân y=0.0 lên tới đòn nóc dưới mái
	var post_top_y: float = valley_ridge_y - 0.024
	for i: int in range(post_xs.size()):
		var px: float = post_xs[i]
		# Bản mã chân đế thép bắt vít xuống sân gạch đỏ (min_y = 0.0, bottom = true)
		_box_mm(
			b, "steel_frame",
			Vector3(px - 0.052, 0.0, -0.052),
			Vector3(px + 0.052, 0.012, 0.052),
			AO_GROUND, AO_BOT, true
		)
		# Cổ hàn chân trụ
		_box_mm(
			b, "steel_frame",
			Vector3(px - 0.032, 0.012, -0.032),
			Vector3(px + 0.032, 0.026, 0.032),
			AO_GROUND, AO_BOT, false
		)
		# 4 đầu bu-lông nở góc bản mã
		for bx: float in [-0.036, 0.036]:
			for bz: float in [-0.036, 0.036]:
				_box_mm(
					b, "dark_hardware",
					Vector3(px + bx - 0.006, 0.012, bz - 0.006),
					Vector3(px + bx + 0.006, 0.020, bz + 0.006),
					AO_BOT, AO_HI, false
				)
		# Đoạn chân trụ dưới có AO sậm tự nhiên gần mặt đất (y = 0.012..board_y0)
		_box_mm(
			b, "steel_frame",
			Vector3(px - half_pw, 0.012, -half_pd),
			Vector3(px + half_pw, board_y0, half_pd),
			AO_GROUND, AO_MID, false
		)
		# Đoạn trụ trên dọc khung bảng lên đỉnh kèo
		_box_mm(
			b, "steel_frame",
			Vector3(px - half_pw, board_y0, -half_pd),
			Vector3(px + half_pw, post_top_y, half_pd),
			AO_MID, AO_HI, false
		)

	# 2. Thanh dầm ngang thép hộp trên & dưới khung bảng (y = 0.76..0.802 và y = 1.838..1.880)
	var rail_h: float = 0.042
	_box_mm(
		b, "steel_frame",
		Vector3(-half_bw, board_y0, -0.028),
		Vector3(half_bw, board_y0 + rail_h, 0.044),
		AO_UNDER, AO_MID, true
	)
	_box_mm(
		b, "steel_frame",
		Vector3(-half_bw, board_y1 - rail_h, -0.028),
		Vector3(half_bw, board_y1, 0.044),
		AO_MID, AO_HI, true
	)
	# Gờ che mưa nhỏ dọc mép trên khung bảng mặt trước
	_box_mm(
		b, "steel_frame",
		Vector3(-half_bw, board_y1 - 0.012, 0.044),
		Vector3(half_bw, board_y1, 0.056),
		AO_UNDER, AO_HI, true
	)

	# 3. Hai thanh giằng thép ngang gia cường sau lưng bảng (-Z) + bản mã hàn góc chống xô
	var rear_brace_ys: Array[float] = [
		lerpf(board_y0 + rail_h, board_y1 - rail_h, 0.34),
		lerpf(board_y0 + rail_h, board_y1 - rail_h, 0.67),
	]
	for ry: float in rear_brace_ys:
		_box_mm(
			b, "steel_frame",
			Vector3(-half_bw + post_w, ry - 0.016, -0.028),
			Vector3(half_bw - post_w, ry + 0.016, -0.010),
			AO_BOT, AO_MID, true
		)
	# Bản mã ke góc sau lưng tại 4 trụ tiếp giáp dầm dưới & dầm trên
	for i: int in range(post_xs.size()):
		var px: float = post_xs[i]
		for gy: float in [board_y0 + rail_h, board_y1 - rail_h - 0.036]:
			_box_mm(
				b, "dark_hardware",
				Vector3(px - half_pw - 0.016 if i > 0 else px - half_pw, gy, -0.027),
				Vector3(px + half_pw + 0.016 if i < 3 else px + half_pw, gy + 0.036, -0.021),
				AO_BOT, AO_MID, true
			)

	# 4. Hệ vì kèo tam giác chữ A (4 bộ trên đỉnh 4 trụ) + 2 thanh chống xiên đỡ mái tôn
	# Hạ cao độ chuẩn xác nằm hoàn toàn dưới mặt gầm tôn (0mm xuyên thủng tôn ở mọi góc nhìn!)
	var truss_z: float = half_rd - 0.046 # 0.294 m
	var tie_y: float = valley_eave_y - 0.018 # 1.898 m
	var apex_y: float = valley_ridge_y - 0.024 # 2.112 m
	for i: int in range(post_xs.size()):
		var px: float = post_xs[i]
		# Thanh giằng đáy vì kèo ngang theo Z
		_box_mm(
			b, "steel_frame",
			Vector3(px - 0.016, tie_y - 0.014, -truss_z),
			Vector3(px + 0.016, tie_y + 0.014, truss_z),
			AO_UNDER, AO_MID, true
		)
		# Hai thanh kèo mái dốc trước & sau (nằm gọn dưới gầm mái tôn)
		_strut(b, "steel_frame", Vector3(px, tie_y + 0.004, truss_z), Vector3(px, apex_y, 0.0), 0.028, 0.024, AO_UNDER, AO_HI)
		_strut(b, "steel_frame", Vector3(px, tie_y + 0.004, -truss_z), Vector3(px, apex_y, 0.0), 0.028, 0.024, AO_UNDER, AO_HI)
		# Hai thanh chống chéo từ thân trụ vươn ra đỡ thanh đáy vì kèo
		_strut(b, "steel_frame", Vector3(px, board_y1 - 0.028, 0.020), Vector3(px, tie_y - 0.004, truss_z * 0.64), 0.022, 0.022, AO_UNDER, AO_MID)
		_strut(b, "steel_frame", Vector3(px, board_y1 - 0.028, -0.020), Vector3(px, tie_y - 0.004, -truss_z * 0.64), 0.022, 0.022, AO_UNDER, AO_MID)

	# 5. Đòn nóc giữa & 2 xà gồ hộp mạ kẽm hạ chuẩn dưới gầm tôn (0% xuyên thủng mái & không thò qua đầu hồi!)
	var purlin_hx: float = total_width * 0.5 - 0.024
	_box_mm(
		b, "galv_purlin",
		Vector3(-purlin_hx, apex_y - 0.015, -0.016),
		Vector3(purlin_hx, apex_y + 0.011, 0.016),
		AO_UNDER, AO_MID, true
	)
	var purlin_z: float = half_rd * 0.54
	var purlin_y: float = lerpf(valley_ridge_y, valley_eave_y, 0.54) - 0.036
	for sz: float in [-1.0, 1.0]:
		_box_mm(
			b, "galv_purlin",
			Vector3(-purlin_hx, purlin_y - 0.012, sz * purlin_z - 0.013),
			Vector3(purlin_hx, purlin_y + 0.012, sz * purlin_z + 0.013),
			AO_UNDER, AO_MID, true
		)


func _build_three_bays(
	b: Builder,
	post_xs: Array[float],
	post_w: float,
	board_y0: float,
	board_y1: float
) -> void:
	var half_pw: float = post_w * 0.5
	var rail_h: float = 0.042
	var bay_y0: float = board_y0 + rail_h
	var bay_y1: float = board_y1 - rail_h
	var alu_w: float = 0.024

	for bay_idx: int in range(3):
		var x0: float = post_xs[bay_idx] + half_pw
		var x1: float = post_xs[bay_idx + 1] - half_pw
		var disp_x0: float = x0 + alu_w
		var disp_x1: float = x1 - alu_w
		var disp_y0: float = bay_y0 + alu_w
		var disp_y1: float = bay_y1 - alu_w

		# 1. Tấm lưng tôn mạ kẽm sơn xám chống chói lùi nhẹ sau khung thép (-Z)
		_box_mm(
			b, "board_back",
			Vector3(x0, bay_y0, -0.010),
			Vector3(x1, bay_y1, 0.012),
			AO_BOT, AO_MID, true
		)
		# Gân đứng tăng cứng giữa mặt sau từng khoang + pat nối giằng tạo nhịp cơ khí thật cho góc nhìn sau
		var back_mid_x: float = (x0 + x1) * 0.5
		_box_mm(
			b, "steel_frame",
			Vector3(back_mid_x - 0.010, bay_y0, -0.018),
			Vector3(back_mid_x + 0.010, bay_y1, -0.010),
			AO_BOT, AO_MID, false
		)
		for ry_frac: float in [0.34, 0.67]:
			var pat_y: float = lerpf(bay_y0, bay_y1, ry_frac)
			_box_mm(
				b, "dark_hardware",
				Vector3(back_mid_x - 0.016, pat_y - 0.020, -0.030),
				Vector3(back_mid_x + 0.016, pat_y + 0.020, -0.026),
				AO_BOT, AO_HI, false
			)

		# 2. Khung viền nhôm trắng sáng 4 cạnh cho mỗi khoang
		_box_mm(
			b, "alu_trim",
			Vector3(x0, bay_y0, 0.010),
			Vector3(x1, disp_y0, 0.050),
			AO_UNDER, AO_HI, true
		)
		_box_mm(
			b, "alu_trim",
			Vector3(x0, disp_y1, 0.010),
			Vector3(x1, bay_y1, 0.050),
			AO_UNDER, AO_HI, true
		)
		_box_mm(
			b, "alu_trim",
			Vector3(x0, disp_y0, 0.010),
			Vector3(disp_x0, disp_y1, 0.050),
			AO_MID, AO_HI, false
		)
		_box_mm(
			b, "alu_trim",
			Vector3(disp_x1, disp_y0, 0.010),
			Vector3(x1, disp_y1, 0.050),
			AO_MID, AO_HI, false
		)

		# 3. Mặt bảng trắng dán poster pixel-art sắc nét (nằm lùi bên trong lòng khoang z = +0.016)
		var face_z: float = 0.016
		var face_key: String = ("bay_face_%d" % bay_idx) if show_posters else "board_white"
		if show_posters:
			_add_uv_quad(
				b, face_key,
				Vector3(disp_x0, disp_y0, face_z),
				Vector3(disp_x1, disp_y0, face_z),
				Vector3(disp_x1, disp_y1, face_z),
				Vector3(disp_x0, disp_y1, face_z),
				Vector3.BACK,
				Color(0.95, 0.95, 0.97),
				AO_EAVE_TOP
			)
		else:
			_box_mm(
				b, "board_white",
				Vector3(disp_x0, disp_y0, 0.011),
				Vector3(disp_x1, disp_y1, face_z),
				Color(0.92, 0.93, 0.95), AO_EAVE_TOP, false
			)

		# 4. Ray nhôm trượt đôi + 2 cánh kính lùa + tay nắm âm & ổ khóa nhỏ giữa khoang
		if show_glass_doors:
			_box_mm(
				b, "dark_hardware",
				Vector3(disp_x0, disp_y0, 0.032),
				Vector3(disp_x1, disp_y0 + 0.008, 0.046),
				AO_BOT, AO_MID, false
			)
			_box_mm(
				b, "dark_hardware",
				Vector3(disp_x0, disp_y1 - 0.008, 0.032),
				Vector3(disp_x1, disp_y1, 0.046),
				AO_UNDER, AO_MID, true
			)

			var mid_x: float = (disp_x0 + disp_x1) * 0.5
			var overlap: float = 0.012
			var g_y0: float = disp_y0 + 0.008
			var g_y1: float = disp_y1 - 0.008

			# Cánh kính lùa trái (rãnh trong z = 0.035)
			b.quad(
				"glass_pane",
				Vector3(disp_x0, g_y0, 0.035),
				Vector3(mid_x + overlap, g_y0, 0.035),
				Vector3(mid_x + overlap, g_y1, 0.035),
				Vector3(disp_x0, g_y1, 0.035),
				Vector3.BACK, Color.WHITE, Color.WHITE
			)
			# Cánh kính lùa phải (rãnh ngoài z = 0.043)
			b.quad(
				"glass_pane",
				Vector3(mid_x - overlap, g_y0, 0.043),
				Vector3(disp_x1, g_y0, 0.043),
				Vector3(disp_x1, g_y1, 0.043),
				Vector3(mid_x - overlap, g_y1, 0.043),
				Vector3.BACK, Color.WHITE, Color.WHITE
			)
			# Gờ mép kính đứng mảnh tinh tế ở khe giao nhau
			_box_mm(
				b, "glass_edge",
				Vector3(mid_x - overlap - 0.002, g_y0, 0.041),
				Vector3(mid_x - overlap + 0.002, g_y1, 0.045),
				AO_MID, AO_HI, false
			)
			_box_mm(
				b, "glass_edge",
				Vector3(mid_x + overlap - 0.002, g_y0, 0.033),
				Vector3(mid_x + overlap + 0.002, g_y1, 0.037),
				AO_MID, AO_HI, false
			)
			# Hai tay nắm âm nhôm nhỏ sát mép ngoài 2 cánh lùa
			var handle_y: float = lerpf(g_y0, g_y1, 0.44)
			_box_mm(
				b, "alu_trim",
				Vector3(disp_x0 + 0.022, handle_y - 0.034, 0.036),
				Vector3(disp_x0 + 0.034, handle_y + 0.034, 0.041),
				AO_MID, AO_HI, true
			)
			_box_mm(
				b, "alu_trim",
				Vector3(disp_x1 - 0.034, handle_y - 0.034, 0.044),
				Vector3(disp_x1 - 0.022, handle_y + 0.034, 0.049),
				AO_MID, AO_HI, true
			)
			# Ổ khóa cửa kính lùa nhỏ ở chính giữa mép dưới
			_box_mm(
				b, "dark_hardware",
				Vector3(mid_x - 0.011, g_y0 + 0.004, 0.044),
				Vector3(mid_x + 0.011, g_y0 + 0.026, 0.051),
				AO_BOT, AO_HI, true
			)


func _build_corrugated_gable_roof(
	b: Builder,
	post_xs: Array[float],
	valley_eave_y: float,
	valley_ridge_y: float,
	ridge_top_y: float
) -> void:
	var half_rw: float = total_width * 0.5 # 1.60 m
	var half_rd: float = roof_depth * 0.5 # 0.34 m (giữ tuyệt đối AABB Z = 0.680 m!)
	var sheet_t: float = 0.011
	var rib_h_y: float = 0.023 # Nhô thẳng theo trục +Y để mép sóng kết thúc phẳng khít tại z = ±half_rd!

	# 1. Bản tôn nền 2 mái dốc (+Z trước và -Z sau) mặt trên đỏ mận & mặt gầm mạ kẽm sáng (bottom = true)
	for side_z: float in [1.0, -1.0]:
		var p_ridge_l := Vector3(-half_rw, valley_ridge_y, 0.0)
		var p_ridge_r := Vector3(half_rw, valley_ridge_y, 0.0)
		var p_eave_l := Vector3(-half_rw, valley_eave_y, side_z * half_rd)
		var p_eave_r := Vector3(half_rw, valley_eave_y, side_z * half_rd)

		var slope_vec: Vector3 = p_eave_l - p_ridge_l
		var n_up: Vector3 = Vector3.RIGHT.cross(slope_vec).normalized()
		if n_up.y < 0.0:
			n_up = -n_up
		var n_down: Vector3 = -n_up
		var thick_y := Vector3(0.0, -sheet_t, 0.0)
		var n_eave := Vector3(0.0, 0.0, side_z)

		# Mặt trên thung lũng sóng tôn đỏ
		b.quad("roof_red", p_eave_l, p_eave_r, p_ridge_r, p_ridge_l, n_up, AO_BOT, AO_MID)
		# Mặt dưới gầm tôn mạ kẽm (đóng kín góc thấp, không sọc moiré)
		b.quad("roof_under", p_ridge_l + thick_y, p_ridge_r + thick_y, p_eave_r + thick_y, p_eave_l + thick_y, n_down, AO_UNDER, AO_MID)
		# Mép cắt đứng diềm mái dưới tại z = ±half_rd
		b.quad("roof_trim", p_eave_l + thick_y, p_eave_r + thick_y, p_eave_r, p_eave_l, n_eave, AO_BOT, AO_MID)

		# 2. 24 gân sóng tôn hình thang 3D nhô theo +Y (nổi khối sắc nét dưới ánh nắng & giữ chặt z = ±0.340m)
		var rib_count: int = maxi(14, int(round(total_width / 0.132)))
		var margin_x: float = 0.048
		var span_x: float = (half_rw - margin_x) * 2.0
		var rib_base_hw: float = 0.024
		var rib_top_hw: float = 0.011
		var rib_off := Vector3(0.0, rib_h_y, 0.0)

		for k: int in range(rib_count):
			var frac: float = float(k) / float(rib_count - 1)
			var rx: float = -half_rw + margin_x + frac * span_x
			var rb_l0 := Vector3(rx - rib_base_hw, valley_ridge_y, 0.0)
			var rb_r0 := Vector3(rx + rib_base_hw, valley_ridge_y, 0.0)
			var rb_l1 := Vector3(rx - rib_base_hw, valley_eave_y, side_z * half_rd)
			var rb_r1 := Vector3(rx + rib_base_hw, valley_eave_y, side_z * half_rd)

			var rt_l0: Vector3 = Vector3(rx - rib_top_hw, valley_ridge_y, 0.0) + rib_off
			var rt_r0: Vector3 = Vector3(rx + rib_top_hw, valley_ridge_y, 0.0) + rib_off
			var rt_l1: Vector3 = Vector3(rx - rib_top_hw, valley_eave_y, side_z * half_rd) + rib_off
			var rt_r1: Vector3 = Vector3(rx + rib_top_hw, valley_eave_y, side_z * half_rd) + rib_off

			# Đỉnh phẳng sóng tôn sáng hơn thung lũng tạo chiều sâu sóng tôn thực tế
			b.quad("roof_red", rt_l1, rt_r1, rt_r0, rt_l0, n_up, AO_MID, AO_HI)
			# Sườn trái sóng tôn
			var nl_rib: Vector3 = (rt_l0 - rb_l0).cross(rb_l1 - rb_l0).normalized()
			if nl_rib.x > 0.0:
				nl_rib = -nl_rib
			b.quad("roof_red", rb_l1, rt_l1, rt_l0, rb_l0, nl_rib, AO_BOT, AO_MID)
			# Sườn phải sóng tôn
			var nr_rib: Vector3 = (rb_r0 - rt_r0).cross(rt_r1 - rt_r0).normalized()
			if nr_rib.x < 0.0:
				nr_rib = -nr_rib
			b.quad("roof_red", rt_r1, rb_r1, rb_r0, rt_r0, nr_rib, AO_BOT, AO_HI)
			# Bịt đầu sóng tôn phẳng đứng tại mép mái z = ±half_rd
			b.quad("roof_trim", rb_l1, rb_r1, rt_r1, rt_l1, n_eave, AO_BOT, AO_MID)

			# Gân gầm tôn mờ nhẹ phía dưới mặt tôn giúp view_low_detail đọc rõ sóng tôn mạ kẽm
			var ur_off := Vector3(0.0, -sheet_t - 0.008, 0.0)
			var ub_l0: Vector3 = rb_l0 + thick_y
			var ub_r0: Vector3 = rb_r0 + thick_y
			var ub_l1: Vector3 = rb_l1 + thick_y
			var ub_r1: Vector3 = rb_r1 + thick_y
			var ut_l0: Vector3 = Vector3(rx - rib_top_hw, valley_ridge_y, 0.0) + ur_off
			var ut_r0: Vector3 = Vector3(rx + rib_top_hw, valley_ridge_y, 0.0) + ur_off
			var ut_l1: Vector3 = Vector3(rx - rib_top_hw, valley_eave_y, side_z * half_rd) + ur_off
			var ut_r1: Vector3 = Vector3(rx + rib_top_hw, valley_eave_y, side_z * half_rd) + ur_off
			b.quad("roof_under", ut_l0, ut_r0, ut_r1, ut_l1, n_down, AO_UNDER, AO_BOT)
			b.quad("roof_under", ub_l0, ut_l0, ut_l1, ub_l1, nl_rib, AO_UNDER, AO_MID)
			b.quad("roof_under", ut_r0, ub_r0, ub_r1, ut_r1, nr_rib, AO_UNDER, AO_MID)

	# 3. Viền tôn úp đầu hồi (barge flashing) màu đỏ mận bọc kín 2 đầu trái/phải mái tôn & che kín đầu xà gồ
	var barge_t: float = 0.020
	var barge_h: float = 0.070
	for sx: float in [-1.0, 1.0]:
		var x_out: float = sx * half_rw
		var x_in: float = sx * (half_rw - barge_t)
		var x_min: float = minf(x_out, x_in)
		var x_max: float = maxf(x_out, x_in)
		for side_z: float in [1.0, -1.0]:
			var top_ridge := Vector3(x_out, valley_ridge_y + rib_h_y + 0.008, 0.0)
			var top_eave := Vector3(x_out, valley_eave_y + rib_h_y + 0.008, side_z * half_rd)
			var bot_ridge := top_ridge - Vector3(0.0, barge_h, 0.0)
			var bot_eave := top_eave - Vector3(0.0, barge_h, 0.0)
			var n_out := Vector3(sx, 0.0, 0.0)
			var n_in := Vector3(-sx, 0.0, 0.0)
			var dx_in := Vector3(x_in - x_out, 0.0, 0.0)
			var ne := Vector3(0.0, 0.0, side_z)
			b.quad("roof_trim", bot_eave, bot_ridge, top_ridge, top_eave, n_out, AO_BOT, AO_HI)
			b.quad("roof_trim", bot_ridge + dx_in, bot_eave + dx_in, top_eave + dx_in, top_ridge + dx_in, n_in, AO_UNDER, AO_MID)
			var sv: Vector3 = top_eave - top_ridge
			var nu: Vector3 = Vector3.RIGHT.cross(sv).normalized()
			if nu.y < 0.0:
				nu = -nu
			b.quad("roof_trim", top_eave, top_ridge, top_ridge + dx_in, top_eave + dx_in, nu, AO_MID, AO_HI)
			b.quad("roof_trim", bot_ridge, bot_eave, bot_eave + dx_in, bot_ridge + dx_in, -nu, AO_UNDER, AO_BOT)
			b.quad("roof_trim", bot_eave, bot_eave + dx_in, top_eave + dx_in, top_eave, ne, AO_BOT, AO_MID)

		# Thanh ngang nhỏ đỡ viền đầu hồi gắn vào trụ ngoài
		var post_outer_x: float = post_xs[0] if sx < 0.0 else post_xs[3]
		var span_min_x: float = minf(x_min, post_outer_x)
		var span_max_x: float = maxf(x_max, post_outer_x)
		_box_mm(
			b, "steel_frame",
			Vector3(span_min_x, valley_eave_y - 0.020, -0.014),
			Vector3(span_max_x, valley_eave_y - 0.002, 0.014),
			AO_UNDER, AO_MID, true
		)

	# 4. Tôn úp nóc (ridge cap) đỏ mận chạy dọc suốt 3.20m đỉnh mái, đỉnh y = ridge_top_y (2.18 m)
	var cap_hx: float = half_rw
	var cap_hz: float = 0.060
	var cap_edge_y: float = valley_ridge_y + 0.005
	var cap_peak_y: float = ridge_top_y
	var cap_t: float = 0.010

	var cr_l := Vector3(-cap_hx, cap_peak_y, 0.0)
	var cr_r := Vector3(cap_hx, cap_peak_y, 0.0)
	for side_z: float in [1.0, -1.0]:
		var ce_l := Vector3(-cap_hx, cap_edge_y, side_z * cap_hz)
		var ce_r := Vector3(cap_hx, cap_edge_y, side_z * cap_hz)
		var sv_c: Vector3 = ce_l - cr_l
		var nu_c: Vector3 = Vector3.RIGHT.cross(sv_c).normalized()
		if nu_c.y < 0.0:
			nu_c = -nu_c
		var off_c := Vector3(0.0, -cap_t, 0.0)
		b.quad("roof_trim", ce_l, ce_r, cr_r, cr_l, nu_c, AO_BOT, AO_HI)
		b.quad("roof_trim", cr_l + off_c, cr_r + off_c, ce_r + off_c, ce_l + off_c, -nu_c, AO_UNDER, AO_BOT)
		b.quad("roof_trim", ce_l + off_c, ce_r + off_c, ce_r, ce_l, Vector3(0.0, 0.0, side_z), AO_BOT, AO_MID)

	for sx: float in [-1.0, 1.0]:
		var cx: float = sx * cap_hx
		var p_top := Vector3(cx, cap_peak_y, 0.0)
		var p_f := Vector3(cx, cap_edge_y - 0.008, cap_hz)
		var p_b := Vector3(cx, cap_edge_y - 0.008, -cap_hz)
		var nx := Vector3(sx, 0.0, 0.0)
		b.tri("roof_trim", [p_top, p_f, p_b], [nx, nx, nx], Builder.NO_UV, [AO_HI, AO_BOT, AO_BOT])


# ==============================================================================
# VẼ PIXEL-ART 3 KHOANG BẢNG TIN SÁT ẢNH THỰC ĐỊA IMG_5235.jpg (128 texels/u)
# ==============================================================================
func _paint_bay_image(bay_idx: int) -> Image:
	var w: int = 116
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Nền bảng trắng hơi ngà mát (khử cháy sáng ACES) + bóng viền khung nhôm & bóng mái hiên trên đỉnh
	var c_bg := Color.html("#d5d8dc")
	var c_bg_shade := Color.html("#bcc2ca")
	var c_bg_top := Color.html("#adb4be")
	var c_bg_top2 := Color.html("#c0c6ce")
	var c_speck := Color.html("#ccd0d6")
	for y: int in range(h):
		for x: int in range(w):
			var col: Color = c_bg
			if y < 4:
				col = c_bg_top
			elif y < 8:
				col = c_bg_top2
			elif x < 2 or x >= w - 2 or y >= h - 2:
				col = c_bg_shade
			elif (x * 5 + y * 7) % 37 == 0:
				col = c_speck
			img.set_pixel(x, y, col)

	if bay_idx == 0:
		_draw_bay_left(img)
	elif bay_idx == 1:
		if rose_center_panel:
			# No legible content in the reference; render only the observed rose panel.
			_fill_rect(img, 3, 5, w - 6, h - 8, Color.html("#e899a8"))
			_frame_rect(img, 3, 5, w - 6, h - 8, Color.html("#bd7988"))
		else:
			_draw_bay_center(img)
	else:
		_draw_bay_right(img)

	# Vệt phản quang kính lùa cực mảnh chéo góc trên (tạo cảm giác tủ kính thật mà không mờ chữ)
	_draw_subtle_glass_glint(img)

	return img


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


func _blend_pixel(img: Image, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var base: Color = img.get_pixel(x, y)
	img.set_pixel(x, y, base.lerp(col, alpha))


func _frame_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	_fill_rect(img, x0, y0, rw, 1, col)
	_fill_rect(img, x0, y0 + rh - 1, rw, 1, col)
	_fill_rect(img, x0, y0, 1, rh, col)
	_fill_rect(img, x0 + rw - 1, y0, 1, rh, col)


func _draw_poster_shadow(img: Image, x0: int, y0: int, rw: int, rh: int) -> void:
	var sh := Color.html("#a4acb8")
	_fill_rect(img, x0 + 2, y0 + rh, rw, 2, sh)
	_fill_rect(img, x0 + rw, y0 + 2, 2, rh, sh)


func _draw_pin(img: Image, px: int, py: int, col: Color) -> void:
	_fill_rect(img, px - 1, py - 1, 3, 3, col)
	_fill_rect(img, px, py, 1, 1, Color.html("#f4f6f9"))


func _draw_tape(img: Image, x0: int, y0: int, rw: int) -> void:
	for x: int in range(x0, x0 + rw):
		_blend_pixel(img, x, y0, Color.html("#f2efe2"), 0.55)
		_blend_pixel(img, x, y0 + 1, Color.html("#ebe7d6"), 0.55)


func _draw_pixel_text(img: Image, text: String, x0: int, y0: int, col: Color) -> void:
	var cx: int = x0
	for idx: int in range(text.length()):
		var ch: String = text[idx].to_upper()
		if FONT_4X5.has(ch):
			var rows4: Array = FONT_4X5[ch]
			for ry: int in range(5):
				var mask4: int = int(rows4[ry])
				for rx: int in range(4):
					if ((mask4 >> (3 - rx)) & 1) != 0:
						_fill_rect(img, cx + rx, y0 + ry, 1, 1, col)
			cx += 5
			continue
		if not FONT_3X5.has(ch):
			cx += 3
			continue
		var rows: Array = FONT_3X5[ch]
		for ry: int in range(5):
			var mask: int = int(rows[ry])
			for rx: int in range(3):
				if ((mask >> (2 - rx)) & 1) != 0:
					_fill_rect(img, cx + rx, y0 + ry, 1, 1, col)
		cx += 4


func _draw_text_lines(img: Image, x0: int, y0: int, rw: int, count: int, step_y: int, col: Color, seed_off: int) -> void:
	for i: int in range(count):
		var ly: int = y0 + i * step_y
		var line_w: int = rw - ((i * 7 + seed_off) % maxi(3, rw / 3))
		_fill_rect(img, x0, ly, maxi(4, line_w), 1, col)


func _draw_subtle_glass_glint(img: Image) -> void:
	var glint := Color.html("#f0f5fa")
	# Hai vệt sáng chéo rất nhẹ trên 2 cánh kính lùa trái/phải
	for k: int in range(26):
		_blend_pixel(img, 10 + k, 32 - k, glint, 0.22)
		_blend_pixel(img, 11 + k, 32 - k, glint, 0.14)
		_blend_pixel(img, 66 + k, 36 - k, glint, 0.20)
		_blend_pixel(img, 67 + k, 36 - k, glint, 0.12)


func _draw_bay_left(img: Image) -> void:
	# Khoang trái giống IMG_5235: bảng kế hoạch/lịch đứng nhiều dải màu dọc mép trái + 1 khung mảnh góc phải + thông báo nhỏ gọn
	var sx: int = 5
	var sy: int = 8
	var sw: int = 35
	var sh: int = 109
	_draw_poster_shadow(img, sx, sy, sw, sh)
	_fill_rect(img, sx, sy, sw, sh, Color.html("#eceff3"))
	_frame_rect(img, sx, sy, sw, sh, Color.html("#4a5870"))

	# Dải tiêu đề xanh navy đậm trên cùng
	_fill_rect(img, sx + 1, sy + 1, sw - 2, 11, Color.html("#1f3763"))
	_draw_pixel_text(img, "LICH", sx + 10, sy + 4, Color.html("#f0f4fa"))

	# Khối bảng xanh dương nhạt phần trên (có cột kẻ lưới thực tế)
	_fill_rect(img, sx + 2, sy + 14, sw - 4, 27, Color.html("#c8d9ed"))
	_fill_rect(img, sx + 12, sy + 14, 1, 27, Color.html("#98b0cf"))
	for row: int in range(6):
		var ry: int = sy + 17 + row * 4
		_fill_rect(img, sx + 4, ry, 6, 1, Color.html("#28467a"))
		_fill_rect(img, sx + 15, ry, sw - 19, 1, Color.html("#4e6485"))

	# Dải cam đất / gạch ấm ở giữa (rất nổi trong IMG_5235)
	_fill_rect(img, sx + 2, sy + 43, sw - 4, 24, Color.html("#c26b42"))
	_fill_rect(img, sx + 4, sy + 46, sw - 10, 2, Color.html("#f7e7d4"))
	for row: int in range(4):
		_fill_rect(img, sx + 4, sy + 51 + row * 4, sw - 10 - (row % 2) * 4, 1, Color.html("#eed2bc"))

	# Dải xanh đậm ngăn cách
	_fill_rect(img, sx + 2, sy + 69, sw - 4, 8, Color.html("#223452"))
	_draw_pixel_text(img, "CLB", sx + 11, sy + 71, Color.html("#e4edf7"))

	# Phần bảng vàng chanh dưới cùng (khớp phần đáy vàng của tờ lịch trái IMG_5235)
	_fill_rect(img, sx + 2, sy + 79, sw - 4, 28, Color.html("#decb62"))
	_frame_rect(img, sx + 2, sy + 79, sw - 4, 28, Color.html("#9c8222"))
	for row: int in range(6):
		_fill_rect(img, sx + 4, sy + 82 + row * 4, sw - 9, 1, Color.html("#52461d"))
	_draw_pin(img, sx + 3, sy + 3, Color.html("#b8302c"))
	_draw_pin(img, sx + sw - 4, sy + 3, Color.html("#b8302c"))
	_draw_tape(img, sx + sw / 2 - 4, sy - 1, 8)

	# 1 khung viền mảnh góc trên-phải + 1 tờ thông báo nhỏ gần mép dưới (thoáng tự nhiên như IMG_5235)
	var nx: int = 84
	var ny: int = 12
	_frame_rect(img, nx, ny, 24, 34, Color.html("#949eab"))
	_fill_rect(img, nx + 1, ny + 1, 22, 32, Color.html("#e3e7ec"))
	_draw_text_lines(img, nx + 4, ny + 6, 15, 7, 3, Color.html("#8892a0"), 2)
	_draw_tape(img, nx + 8, ny - 1, 8)

	_draw_poster_shadow(img, 46, 86, 23, 25)
	_fill_rect(img, 46, 86, 23, 25, Color.html("#e8ecf1"))
	_fill_rect(img, 48, 88, 19, 3, Color.html("#2f5490"))
	_draw_text_lines(img, 48, 94, 18, 5, 3, Color.html("#737e8e"), 5)
	_draw_pin(img, 57, 88, Color.html("#2a62a6"))


func _draw_bay_center(img: Image) -> void:
	# Khoang giữa giống hệt IMG_5235: 4 poster sự kiện/CLB học sinh xếp 2×2 sống động có chữ & ảnh nhỏ!

	# --- 1. Poster Trên-Trái: Collage ảnh CLB học sinh trên nền sáng ---
	var p1x: int = 7
	var p1y: int = 10
	var p1w: int = 44
	var p1h: int = 47
	_draw_poster_shadow(img, p1x, p1y, p1w, p1h)
	_fill_rect(img, p1x, p1y, p1w, p1h, Color.html("#e4e7ec"))
	_frame_rect(img, p1x, p1y, p1w, p1h, Color.html("#828c9a"))
	# 4 khung ảnh nhỏ với chi tiết người/phong cảnh mini
	_fill_rect(img, p1x + 4, p1y + 5, 16, 13, Color.html("#252f3b"))
	_fill_rect(img, p1x + 5, p1y + 6, 14, 5, Color.html("#7aa0b8"))
	_fill_rect(img, p1x + 8, p1y + 11, 3, 5, Color.html("#e0d8c8"))
	_fill_rect(img, p1x + 13, p1y + 12, 3, 4, Color.html("#d45d4c"))

	_fill_rect(img, p1x + 23, p1y + 7, 17, 13, Color.html("#323842"))
	_fill_rect(img, p1x + 25, p1y + 9, 13, 6, Color.html("#c49462"))
	_fill_rect(img, p1x + 27, p1y + 14, 8, 4, Color.html("#4a6e54"))

	_fill_rect(img, p1x + 7, p1y + 22, 18, 14, Color.html("#1e2630"))
	_fill_rect(img, p1x + 9, p1y + 24, 14, 6, Color.html("#4d7d62"))
	_fill_rect(img, p1x + 11, p1y + 29, 9, 5, Color.html("#e0a650"))

	_fill_rect(img, p1x + 28, p1y + 24, 12, 16, Color.html("#2a3340"))
	_fill_rect(img, p1x + 30, p1y + 27, 8, 6, Color.html("#cc6244"))
	_fill_rect(img, p1x + 31, p1y + 34, 6, 4, Color.html("#cfd8e2"))

	_draw_text_lines(img, p1x + 5, p1y + 39, 19, 2, 3, Color.html("#384252"), 1)
	_draw_pin(img, p1x + p1w / 2, p1y + 2, Color.html("#2864a8"))
	_draw_tape(img, p1x + 3, p1y - 1, 7)

	# --- 2. Poster Trên-Phải: Poster Đoàn/CLB tông xanh đậm - vàng hiện đại ---
	var p2x: int = 61
	var p2y: int = 10
	var p2w: int = 47
	var p2h: int = 48
	_draw_poster_shadow(img, p2x, p2y, p2w, p2h)
	_fill_rect(img, p2x, p2y, p2w, p2h, Color.html("#1a2f46"))
	_frame_rect(img, p2x, p2y, p2w, p2h, Color.html("#0d1826"))
	_fill_rect(img, p2x + 2, p2y + 2, p2w - 4, 11, Color.html("#285582"))
	_draw_pixel_text(img, "CLB 2026", p2x + 7, p2y + 5, Color.html("#f0c84b"))
	# Khung ảnh sự kiện ở giữa
	_fill_rect(img, p2x + 4, p2y + 16, 22, 16, Color.html("#2b5e56"))
	_fill_rect(img, p2x + 6, p2y + 18, 18, 6, Color.html("#8ac2ac"))
	_fill_rect(img, p2x + 9, p2y + 24, 12, 6, Color.html("#3c5068"))
	_fill_rect(img, p2x + 28, p2y + 16, 15, 16, Color.html("#45683a"))
	_fill_rect(img, p2x + 30, p2y + 18, 11, 7, Color.html("#a4ca6c"))
	_fill_rect(img, p2x + 31, p2y + 26, 9, 4, Color.html("#e3a84a"))
	# Khối chữ & thông tin dưới
	_fill_rect(img, p2x + 4, p2y + 35, 39, 10, Color.html("#24405e"))
	_draw_text_lines(img, p2x + 7, p2y + 37, 32, 3, 3, Color.html("#d4e4f2"), 3)
	_draw_pin(img, p2x + p2w / 2, p2y + 2, Color.html("#dba024"))

	# --- 3. Poster Dưới-Trái: Poster nền tối xanh lam có huy hiệu đỏ rực ở tâm (rất đặc trưng IMG_5235!) ---
	var p3x: int = 7
	var p3y: int = 62
	var p3w: int = 45
	var p3h: int = 56
	_draw_poster_shadow(img, p3x, p3y, p3w, p3h)
	_fill_rect(img, p3x, p3y, p3w, p3h, Color.html("#132132"))
	_frame_rect(img, p3x, p3y, p3w, p3h, Color.html("#0a121d"))
	_fill_rect(img, p3x + 2, p3y + 2, p3w - 4, 15, Color.html("#1b415e"))
	_draw_pixel_text(img, "DOAN TN", p3x + 8, p3y + 5, Color.html("#7cd0e0"))
	_fill_rect(img, p3x + 9, p3y + 12, 26, 2, Color.html("#e4ecf2"))
	# Logo/emblem đỏ nổi bật giữa poster
	_fill_rect(img, p3x + 15, p3y + 19, 14, 12, Color.html("#ad2328"))
	_fill_rect(img, p3x + 17, p3y + 21, 10, 8, Color.html("#dc483c"))
	_fill_rect(img, p3x + 20, p3y + 24, 4, 2, Color.html("#f5dc78"))
	# Lưới 4 ảnh hoạt động bên dưới
	_fill_rect(img, p3x + 4, p3y + 34, 17, 9, Color.html("#294e4a"))
	_fill_rect(img, p3x + 6, p3y + 36, 8, 4, Color.html("#6aa89a"))
	_fill_rect(img, p3x + 23, p3y + 34, 18, 9, Color.html("#324869"))
	_fill_rect(img, p3x + 26, p3y + 36, 10, 4, Color.html("#7c9bc4"))
	_fill_rect(img, p3x + 4, p3y + 45, 17, 8, Color.html("#253647"))
	_fill_rect(img, p3x + 23, p3y + 45, 18, 8, Color.html("#473540"))
	_draw_pin(img, p3x + p3w / 2, p3y + 2, Color.html("#cc3630"))

	# --- 4. Poster Dưới-Phải: Poster "HOI XUAN" nền kem ấm có dòng chữ pixel-art thực thụ! ---
	var p4x: int = 59
	var p4y: int = 62
	var p4w: int = 49
	var p4h: int = 56
	_draw_poster_shadow(img, p4x, p4y, p4w, p4h)
	_fill_rect(img, p4x, p4y, p4w, p4h, Color.html("#e5d8bd"))
	_frame_rect(img, p4x, p4y, p4w, p4h, Color.html("#856a48"))
	# Chữ "HOI XUAN" đỏ đậm bằng font 3×5 sắc nét giống y IMG_5235!
	_draw_pixel_text(img, "HOI XUAN", p4x + 9, p4y + 4, Color.html("#9c2022"))
	_fill_rect(img, p4x + 8, p4y + 11, 33, 2, Color.html("#c4502b"))
	# 4 ô ảnh lễ hội đỏ - vàng - xanh
	_fill_rect(img, p4x + 4, p4y + 16, 19, 17, Color.html("#282024"))
	_fill_rect(img, p4x + 6, p4y + 18, 15, 8, Color.html("#be3c2e"))
	_fill_rect(img, p4x + 9, p4y + 27, 8, 4, Color.html("#e6c98a"))

	_fill_rect(img, p4x + 26, p4y + 16, 19, 17, Color.html("#332420"))
	_fill_rect(img, p4x + 28, p4y + 19, 15, 7, Color.html("#dca036"))
	_fill_rect(img, p4x + 30, p4y + 27, 10, 4, Color.html("#a63832"))

	_fill_rect(img, p4x + 4, p4y + 35, 19, 16, Color.html("#222832"))
	_fill_rect(img, p4x + 6, p4y + 38, 14, 7, Color.html("#d47844"))

	_fill_rect(img, p4x + 26, p4y + 35, 19, 16, Color.html("#1c262c"))
	_fill_rect(img, p4x + 28, p4y + 38, 14, 7, Color.html("#4d8860"))
	_draw_pin(img, p4x + p4w / 2, p4y + 2, Color.html("#b02626"))


func _draw_bay_right(img: Image) -> void:
	# Khoang phải giống IMG_5235: 1 poster sự kiện nổi bật góc trên-trái + nền bảng trắng thoáng + 1 thông báo A4 đóng dấu đỏ
	var px: int = 8
	var py: int = 10
	var pw: int = 49
	var ph: int = 56
	_draw_poster_shadow(img, px, py, pw, ph)
	_fill_rect(img, px, py, pw, ph, Color.html("#eaedf1"))
	_frame_rect(img, px, py, pw, ph, Color.html("#767e8c"))

	# Nửa trên: ảnh sự kiện học sinh áo trắng + cờ/áo đỏ + nền vàng ấm
	_fill_rect(img, px + 2, py + 2, pw - 4, 24, Color.html("#4d231e"))
	_fill_rect(img, px + 4, py + 4, 14, 18, Color.html("#d4c9b4"))
	_fill_rect(img, px + 18, py + 5, 14, 17, Color.html("#ad2927"))
	_fill_rect(img, px + 32, py + 4, 13, 18, Color.html("#c98946"))
	_fill_rect(img, px + 7, py + 6, 7, 5, Color.html("#865237"))
	_fill_rect(img, px + 21, py + 7, 7, 5, Color.html("#deb084"))

	# Nửa dưới: tiêu đề đỏ + nội dung + thanh chân xanh đậm
	_draw_pixel_text(img, "SU KIEN", px + 5, py + 29, Color.html("#9c2226"))
	_fill_rect(img, px + 5, py + 36, 26, 2, Color.html("#2f4262"))
	_draw_text_lines(img, px + 5, py + 40, 38, 3, 3, Color.html("#596578"), 4)
	_fill_rect(img, px + 2, py + 49, 21, 5, Color.html("#21324e"))
	_fill_rect(img, px + 25, py + 49, 22, 5, Color.html("#c4cbd4"))
	_draw_pin(img, px + 4, py + 4, Color.html("#bd322e"))
	_draw_pin(img, px + pw - 5, py + 4, Color.html("#bd322e"))

	# Tờ thông báo A4 gọn gàng bên dưới-phải có dấu đỏ
	var ax: int = 68
	var ay: int = 64
	var aw: int = 35
	var ah: int = 45
	_draw_poster_shadow(img, ax, ay, aw, ah)
	_fill_rect(img, ax, ay, aw, ah, Color.html("#e9ecf1"))
	_frame_rect(img, ax, ay, aw, ah, Color.html("#929aa8"))
	_fill_rect(img, ax + 5, ay + 4, 25, 2, Color.html("#24406e"))
	_fill_rect(img, ax + 8, ay + 8, 19, 2, Color.html("#9e2e2e"))
	_draw_text_lines(img, ax + 4, ay + 14, 27, 8, 3, Color.html("#687282"), 7)
	# Dấu tròn đỏ góc dưới-phải văn bản
	_fill_rect(img, ax + 24, ay + 36, 5, 5, Color.html("#bc3636"))
	_fill_rect(img, ax + 25, ay + 37, 3, 3, Color.html("#e9ecf1"))
	_draw_pin(img, ax + aw / 2, ay + 2, Color.html("#2864a8"))
	_draw_tape(img, ax + aw / 2 - 4, ay - 1, 8)
