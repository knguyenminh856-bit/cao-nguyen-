@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (Tĩnh, 0 hoạt ảnh) — Bộ Khung Nội Quy Học Sinh + Bảng Tin Thanh Niên & 4 Cờ Thi Đua Đỏ Tua Vàng.
## Bám sát 100% IMG_5210.jpg & IMG_5209.jpg, chuẩn godot-hd2d (1 u = 1 m = 32 texels, lọc Nearest, 4-tone ramps).
## Origin (0, 0, 0) đặt tại tâm mặt đáy khung Bảng Tin dưới (min_y = 0.0, mặt lưng z = 0.0, mặt chính hướng +Z).

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const CLASSROOM_MOUNT_Y := 1.05
const TPU := 256.0 # 8 × 32 texels/unit (bội số nguyên của chuẩn 32 texels/u)

# Kích thước chuẩn (1 u = 1 m)
const TOP_SIZE := Vector2(0.58, 0.78)
const TOP_Y0 := 0.58
const TOP_FRAME_W := 0.025
const TOP_FRAME_D := 0.020

const BOT_SIZE := Vector2(0.74, 0.56)
const BOT_Y0 := 0.0
const BOT_FRAME_W := 0.018
const BOT_FRAME_D := 0.018

const AO_LO := Color(0.68, 0.70, 0.78)
const AO_MID := Color(0.86, 0.87, 0.91)
const AO_HI := Color.WHITE

# Bảng font pixel 3×5 cô đọng (mỗi ký tự gồm 5 hàng bit 3-bit, MSB = trái)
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
	"9": [7, 5, 7, 1, 6], ".": [0, 0, 0, 0, 2], "-": [0, 0, 7, 0, 0],
	":": [0, 2, 0, 2, 0], "/": [1, 1, 2, 4, 4],
}

@export var show_pennants := true:
	set(v):
		show_pennants = v
		_queue()
@export var show_notices := true:
	set(v):
		show_notices = v
		_queue()
@export var show_certificate := true:
	set(v):
		show_certificate = v
		_queue()
@export var mount_height := CLASSROOM_MOUNT_Y

var _cached_mats: Dictionary = {}


func _init() -> void:
	add_to_group("hd2d_footprint")


func _exit_tree() -> void:
	_cached_mats.clear()


func footprint_world() -> Rect2:
	var r := Rect2(-0.37, 0.0, 0.74, 0.075)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf := transform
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
	mt.set_shader_parameter("texel", 32.0)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _pixel_mat(img: Image, rough: float = 0.86, spec: float = 0.14) -> StandardMaterial3D:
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


func _create_materials() -> Dictionary:
	var m: Dictionary = {}
	# Vật liệu 3D theo chuẩn 4-tone hue-shifted ramps cân chỉnh chống cháy sáng ACES
	m["alum_frame"] = _smat(11, ["#2c3340", "#495260", "#6a7484", "#8e97a6"], {"rough": 0.46, "spec": 0.48, "bump": 0.04})
	m["miter_seam"] = _smat(10, ["#171b22", "#222732", "#303644", "#404858"], {"rough": 0.58, "spec": 0.22, "bump": 0.0})
	m["bronze_frame"] = _smat(11, ["#261f14", "#3e3320", "#58492d", "#74623e"], {"rough": 0.48, "spec": 0.45, "bump": 0.05})
	m["board_back"] = _smat(11, ["#48382f", "#5e4b3e", "#765f4e", "#8e7460"], {"rough": 0.88, "spec": 0.14, "bump": 0.08})
	m["clip_silver"] = _smat(11, ["#2a303c", "#464f5d", "#66707f", "#8a94a2"], {"rough": 0.34, "spec": 0.62, "bump": 0.03})
	m["clip_dark"] = _smat(10, ["#171b24", "#262b36", "#373e4c", "#4a5262"], {"rough": 0.52, "spec": 0.32, "bump": 0.02})
	m["paper_edge"] = _smat(11, ["#7c7a74", "#98958d", "#b2afa5", "#c8c4b8"], {"rough": 0.90, "spec": 0.08, "bump": 0.0})
	m["cert_gold"] = _smat(11, ["#342814", "#523f1f", "#725b2d", "#94783d"], {"rough": 0.45, "spec": 0.50, "bump": 0.04})

	# Vật liệu cụm 4 cờ thi đua (nhung đỏ thẫm trầm & tua vàng óng rực vừa dưới ACES)
	m["velvet_red"] = _smat(10, ["#2c050a", "#480910", "#640f17", "#7e1820"], {"rough": 0.85, "spec": 0.14, "bump": 0.10})
	m["velvet_gold"] = _smat(10, ["#4e4116", "#6f5d22", "#907c30", "#ae9942"], {"rough": 0.78, "spec": 0.18, "bump": 0.08})
	m["fringe_gold"] = _smat(4, ["#5a3a0c", "#865a14", "#b47f1d", "#d4a42e"], {"rough": 0.68, "spec": 0.30, "bump": 0.16})
	m["rod_yellow"] = _smat(11, ["#624910", "#8d6c18", "#b69022", "#d2af3c"], {"rough": 0.42, "spec": 0.52, "bump": 0.02})
	m["cord_gold"] = _smat(10, ["#563f10", "#805f1a", "#aa8426", "#c6a23e"], {"rough": 0.74, "spec": 0.24, "bump": 0.05})

	# Vật liệu mặt in pixel-art sắc nét
	m["poster_rules"] = _pixel_mat(_paint_rules_poster(), 0.88, 0.10)
	m["board_bulletin"] = _pixel_mat(_paint_bulletin_board(), 0.84, 0.16)
	m["paper_a4_a"] = _pixel_mat(_paint_a4_sheet(0), 0.90, 0.08)
	m["paper_a4_b"] = _pixel_mat(_paint_a4_sheet(1), 0.90, 0.08)
	m["cert_face"] = _pixel_mat(_paint_certificate(), 0.84, 0.15)
	m["pennant_face_l"] = _pixel_mat(_paint_pennant_face(0), 0.82, 0.18)
	m["pennant_face_g"] = _pixel_mat(_paint_pennant_face(1), 0.78, 0.22)
	m["pennant_face_m"] = _pixel_mat(_paint_pennant_face(2), 0.82, 0.18)
	m["pennant_face_r"] = _pixel_mat(_paint_pennant_face(3), 0.82, 0.18)
	return m


func _build(root: Node3D) -> void:
	var b := Builder.new()
	if _cached_mats.is_empty():
		_cached_mats = _create_materials()
	var mats: Dictionary = _cached_mats
	b.mats = mats

	_build_top_rules_board(b)
	_build_bottom_bulletin_board(b)

	if show_notices:
		_build_clipped_notices(b)
	if show_certificate:
		_build_framed_certificate(b)
	_build_three_metal_clips(b)

	if show_pennants:
		_build_pennant_cluster(b)

	var mi: MeshInstance3D = b.commit("BangNoiQuyCoThiDuaMesh", true)
	root.add_child(mi)


# =============================================================================
# 1. Hình học 3D Khung Bảng Mitered Kín 360° & Nội Dung Mặt Trước
# =============================================================================

func _add_quad_uv(b: Builder, key: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
		uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2,
		n: Vector3, lo: Color = Color.WHITE, hi: Color = Color.WHITE) -> void:
	b.tri(key, [p0, p1, p2], [n, n, n], [uv0, uv1, uv2], [lo, lo, hi])
	b.tri(key, [p0, p2, p3], [n, n, n], [uv0, uv2, uv3], [lo, hi, hi])


func _add_mitered_frame(b: Builder, key: String, seam_key: String,
		ox0: float, oy0: float, ox1: float, oy1: float,
		w: float, depth: float, rabbet_z: float,
		lo: Color, hi: Color, z_base: float = 0.0) -> void:
	# Cross-section (u từ mép ngoài 0 -> mép trong w, z từ z_base -> z_base + depth)
	var chamfer := minf(w * 0.24, 0.005)
	var prof := [
		Vector2(0.0, z_base),
		Vector2(0.0, z_base + depth - minf(0.003, depth * 0.25)),
		Vector2(chamfer, z_base + depth),
		Vector2(w - chamfer * 0.8, z_base + depth),
		Vector2(w, z_base + rabbet_z),
		Vector2(w, z_base),
		Vector2(0.0, z_base),
	]
	# 4 thanh: 0=Bottom, 1=Right, 2=Top, 3=Left — khít tuyệt đối tại 4 đường vát 45°
	for side_idx: int in 4:
		for seg: int in range(prof.size() - 1):
			var p_a: Vector2 = prof[seg]
			var p_b: Vector2 = prof[seg + 1]
			var ua: float = p_a.x
			var za: float = p_a.y
			var ub: float = p_b.x
			var zb: float = p_b.y

			var v0: Vector3
			var v1: Vector3
			var v2: Vector3
			var v3: Vector3
			match side_idx:
				0: # Bottom (+Y lên mép trong)
					v0 = Vector3(ox0 + ua, oy0 + ua, za)
					v1 = Vector3(ox1 - ua, oy0 + ua, za)
					v2 = Vector3(ox1 - ub, oy0 + ub, zb)
					v3 = Vector3(ox0 + ub, oy0 + ub, zb)
				1: # Right (-X vào mép trong)
					v0 = Vector3(ox1 - ua, oy0 + ua, za)
					v1 = Vector3(ox1 - ua, oy1 - ua, za)
					v2 = Vector3(ox1 - ub, oy1 - ub, zb)
					v3 = Vector3(ox1 - ub, oy0 + ub, zb)
				2: # Top (-Y xuống mép trong)
					v0 = Vector3(ox1 - ua, oy1 - ua, za)
					v1 = Vector3(ox0 + ua, oy1 - ua, za)
					v2 = Vector3(ox0 + ub, oy1 - ub, zb)
					v3 = Vector3(ox1 - ub, oy1 - ub, zb)
				_: # Left (+X vào mép trong)
					v0 = Vector3(ox0 + ua, oy1 - ua, za)
					v1 = Vector3(ox0 + ua, oy0 + ua, za)
					v2 = Vector3(ox0 + ub, oy0 + ub, zb)
					v3 = Vector3(ox0 + ub, oy1 - ub, zb)

			var n_face: Vector3 = (v1 - v0).cross(v2 - v0)
			if n_face.length_squared() < 1e-12:
				continue
			n_face = n_face.normalized()
			var c_a: Color = lo.lerp(hi, clampf((za - z_base) / maxf(0.001, depth), 0.0, 1.0))
			var c_b: Color = lo.lerp(hi, clampf((zb - z_base) / maxf(0.001, depth), 0.0, 1.0))
			b.quad(key, v0, v1, v2, v3, n_face, c_a, c_b)

	# Đường rãnh vát miter 45° mảnh nổi nhẹ ở 4 góc để nhìn rõ khớp ghép nhôm/đồng như thật
	var diag_n := Vector3(0.0, 0.0, 1.0)
	var half_g := 0.0007
	var corners := [
		[Vector2(ox0, oy0), Vector2(1.0, 1.0)],
		[Vector2(ox1, oy0), Vector2(-1.0, 1.0)],
		[Vector2(ox1, oy1), Vector2(-1.0, -1.0)],
		[Vector2(ox0, oy1), Vector2(1.0, -1.0)],
	]
	for c_info in corners:
		var c_pt: Vector2 = c_info[0]
		var d_dir: Vector2 = c_info[1]
		var perp := Vector2(-d_dir.y, d_dir.x).normalized() * half_g
		var p_s: Vector2 = c_pt + d_dir * (chamfer + 0.0008)
		var p_e: Vector2 = c_pt + d_dir * (w - chamfer * 0.9)
		var sz := z_base + depth + 0.0004
		b.quad(
			seam_key,
			Vector3(p_s.x - perp.x, p_s.y - perp.y, sz),
			Vector3(p_s.x + perp.x, p_s.y + perp.y, sz),
			Vector3(p_e.x + perp.x, p_e.y + perp.y, sz),
			Vector3(p_e.x - perp.x, p_e.y - perp.y, sz),
			diag_n, AO_MID, AO_MID
		)


func _build_closed_back_slab(b: Builder, ox0: float, oy0: float, ox1: float, oy1: float, z0: float, z1: float) -> void:
	# Tấm lưng kín 100% ở mặt sau z = 0.0 để xoay 360° không hở/lộ mặt trước
	var w := ox1 - ox0
	var h := oy1 - oy0
	var d := z1 - z0
	b.box("board_back", Transform3D(Basis(), Vector3((ox0 + ox1) * 0.5, (oy0 + oy1) * 0.5, (z0 + z1) * 0.5)), Vector3(w, h, d), AO_LO, AO_MID, true)
	# 2 tai móc treo kim loại phẳng áp lưng (z = 0.0005 .. 0.0025, không lùi âm qua z = 0)
	for sx: float in [-1.0, 1.0]:
		var px := (ox0 + ox1) * 0.5 + sx * (w * 0.34)
		var py := oy1 - 0.055
		b.box("clip_dark", Transform3D(Basis(), Vector3(px, py, z0 + 0.0008)), Vector3(0.036, 0.036, 0.0016), AO_LO, AO_MID, true)


func _build_top_rules_board(b: Builder) -> void:
	var hw := TOP_SIZE.x * 0.5
	var x0 := -hw
	var x1 := hw
	var y0 := TOP_Y0
	var y1 := TOP_Y0 + TOP_SIZE.y
	var fw := TOP_FRAME_W

	_build_closed_back_slab(b, x0 + 0.003, y0 + 0.003, x1 - 0.003, y1 - 0.003, 0.0, 0.0095)
	_add_mitered_frame(b, "alum_frame", "miter_seam", x0, y0, x1, y1, fw, TOP_FRAME_D, 0.0135, AO_LO, AO_HI)

	# Mặt giấy poster "NỘI QUY HỌC SINH" đặt tại z = 0.012 (cách tấm lưng 0.0025 u, lọt dưới gờ khung 0.020 u)
	var ix0 := x0 + fw - 0.001
	var ix1 := x1 - fw + 0.001
	var iy0 := y0 + fw - 0.001
	var iy1 := y1 - fw + 0.001
	var pz := 0.012
	_add_quad_uv(
		b, "poster_rules",
		Vector3(ix0, iy0, pz), Vector3(ix1, iy0, pz), Vector3(ix1, iy1, pz), Vector3(ix0, iy1, pz),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
		Vector3(0.0, 0.0, 1.0), Color(0.95, 0.95, 0.97), Color.WHITE
	)


func _build_bottom_bulletin_board(b: Builder) -> void:
	var hw := BOT_SIZE.x * 0.5
	var x0 := -hw
	var x1 := hw
	var y0 := BOT_Y0
	var y1 := BOT_Y0 + BOT_SIZE.y
	var fw := BOT_FRAME_W

	_build_closed_back_slab(b, x0 + 0.003, y0 + 0.003, x1 - 0.003, y1 - 0.003, 0.0, 0.009)
	_add_mitered_frame(b, "bronze_frame", "miter_seam", x0, y0, x1, y1, fw, BOT_FRAME_D, 0.0125, AO_LO, AO_HI)

	# Mặt bảng "BẢNG TIN THANH NIÊN" đặt tại z = 0.011
	var ix0 := x0 + fw - 0.001
	var ix1 := x1 - fw + 0.001
	var iy0 := y0 + fw - 0.001
	var iy1 := y1 - fw + 0.001
	var bz := 0.011
	_add_quad_uv(
		b, "board_bulletin",
		Vector3(ix0, iy0, bz), Vector3(ix1, iy0, bz), Vector3(ix1, iy1, bz), Vector3(ix0, iy1, bz),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
		Vector3(0.0, 0.0, 1.0), Color(0.95, 0.95, 0.97), Color.WHITE
	)


func _add_a4_sheet_3d(b: Builder, key: String, cx: float, top_y: float, w: float, h: float,
		z_back: float, thick: float, tilt_deg: float) -> void:
	var rad := deg_to_rad(tilt_deg)
	var xf := Transform3D(Basis(Vector3.FORWARD, -rad), Vector3(cx, top_y, 0.0))
	var hw := w * 0.5
	var p_bl := xf * Vector3(-hw, -h, z_back)
	var p_br := xf * Vector3(hw, -h, z_back)
	var p_tr := xf * Vector3(hw, 0.0, z_back)
	var p_tl := xf * Vector3(-hw, 0.0, z_back)
	var dz := Vector3(0.0, 0.0, thick)
	var f_bl := p_bl + dz
	var f_br := p_br + dz
	var f_tr := p_tr + dz
	var f_tl := p_tl + dz

	_add_quad_uv(b, key, f_bl, f_br, f_tr, f_tl,
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
		Vector3(0.0, 0.0, 1.0), Color(0.94, 0.94, 0.96), Color.WHITE)
	# Viền cạnh giấy & mặt sau nhẹ
	b.quad("paper_edge", p_bl, p_br, f_br, f_bl, xf.basis * Vector3(0.0, -1.0, 0.0), AO_LO, AO_MID)
	b.quad("paper_edge", p_br, p_tr, f_tr, f_br, xf.basis * Vector3(1.0, 0.0, 0.0), AO_MID, AO_HI)
	b.quad("paper_edge", p_tl, p_bl, f_bl, f_tl, xf.basis * Vector3(-1.0, 0.0, 0.0), AO_MID, AO_HI)
	b.quad("paper_edge", p_tr, p_tl, f_tl, f_tr, xf.basis * Vector3(0.0, 1.0, 0.0), AO_MID, AO_HI)


func _build_clipped_notices(b: Builder) -> void:
	# Cột trái & giữa: tờ thông báo trắng nằm sau chùm cờ (vẫn hiện rõ khi tắt show_pennants hoặc soi nghiêng 3/4)
	_add_a4_sheet_3d(b, "paper_a4_a", -0.235, 0.370, 0.155, 0.202, 0.0125, 0.0018, -1.2)
	_add_a4_sheet_3d(b, "paper_a4_b", 0.005, 0.370, 0.160, 0.208, 0.0125, 0.0018, 0.8)
	# Cột phải (GÓC TUYÊN DƯƠNG): 2 tờ A4 xếp lớp lộ rõ bên phải chùm cờ đúng IMG_5210.jpg
	_add_a4_sheet_3d(b, "paper_a4_a", 0.242, 0.369, 0.162, 0.212, 0.0125, 0.0018, -2.0)
	_add_a4_sheet_3d(b, "paper_a4_b", 0.228, 0.371, 0.162, 0.208, 0.0155, 0.0018, 1.4)


func _build_framed_certificate(b: Builder) -> void:
	# Khung giấy khen nhỏ góc dưới trái (x = -0.320 .. -0.122, y = 0.025 .. 0.148)
	var cx0 := -0.320
	var cx1 := -0.122
	var cy0 := 0.025
	var cy1 := 0.148
	var fw := 0.008
	# Khung vát miter nổi từ z = 0.012 .. 0.0205
	_add_mitered_frame(b, "cert_gold", "miter_seam", cx0, cy0, cx1, cy1, fw, 0.0085, 0.003, AO_LO, AO_HI, 0.012)

	# Mặt giấy khen ở z = 0.0145 (tựa chắc trên mặt bảng z = 0.011, lọt trong rãnh khung z = 0.0205)
	var ix0 := cx0 + fw - 0.0005
	var ix1 := cx1 - fw + 0.0005
	var iy0 := cy0 + fw - 0.0005
	var iy1 := cy1 - fw + 0.0005
	var pz := 0.0145
	_add_quad_uv(
		b, "cert_face",
		Vector3(ix0, iy0, pz), Vector3(ix1, iy0, pz), Vector3(ix1, iy1, pz), Vector3(ix0, iy1, pz),
		Vector2(0.0, 1.0), Vector2(1.0, 1.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0),
		Vector3(0.0, 0.0, 1.0), Color(0.95, 0.95, 0.97), Color.WHITE
	)


func _build_three_metal_clips(b: Builder) -> void:
	# 3 thanh kẹp hồ sơ kim loại bạc ở đầu 3 cột: hạ thấp vừa vặn (tai trên y = 0.388 u) để KHÔNG đè lên tiêu đề cột!
	for cx: float in [-0.235, 0.005, 0.235]:
		var cy := 0.368
		# Thanh kẹp ngang rộng 0.084 u ôm lên mép giấy A4 (z = 0.0185 .. 0.0255)
		b.box("clip_silver", Transform3D(Basis(), Vector3(cx, cy, 0.0220)), Vector3(0.084, 0.013, 0.007), AO_LO, AO_HI, true)
		b.box("clip_dark", Transform3D(Basis(), Vector3(cx, cy, 0.0252)), Vector3(0.070, 0.0035, 0.0012), AO_LO, AO_MID, true)
		# Đầu gá kẹp bướm ở giữa + móc tai dây treo (đỉnh y = 0.388, nằm gọn dưới gạch đỏ cột y = 0.396)
		b.box("clip_silver", Transform3D(Basis(), Vector3(cx, cy + 0.009, 0.0225)), Vector3(0.022, 0.010, 0.006), AO_MID, AO_HI, true)
		b.box("clip_silver", Transform3D(Basis(), Vector3(cx - 0.009, cy + 0.016, 0.0235)), Vector3(0.003, 0.009, 0.003), AO_MID, AO_HI, true)
		b.box("clip_silver", Transform3D(Basis(), Vector3(cx + 0.009, cy + 0.016, 0.0235)), Vector3(0.003, 0.009, 0.003), AO_MID, AO_HI, true)
		b.box("clip_silver", Transform3D(Basis(), Vector3(cx, cy + 0.020, 0.0235)), Vector3(0.021, 0.003, 0.003), AO_HI, AO_HI, true)


# =============================================================================
# 2. Chùm 4 Lá Cờ Thi Đua Ngũ Giác Đỏ/Vàng Tua Rua 3D Xếp Lớp Lệch Z
# =============================================================================

func _add_beam_3d(b: Builder, key: String, pa: Vector3, pb: Vector3, radius: float, sides: int = 6) -> void:
	var d := pb - pa
	var len := d.length()
	if len < 0.001:
		return
	var y_ax := d / len
	var ref := Vector3.UP if absf(y_ax.y) < 0.95 else Vector3(0.0, 0.0, 1.0)
	var x_ax := ref.cross(y_ax).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), pa)
	b.prism(key, xf, sides, radius, radius, len, AO_MID, AO_HI, true)


func _build_pennant(b: Builder, face_key: String, back_key: String,
		rod_cx: float, rod_cy: float, w: float, h: float, angle_deg: float,
		z_back: float, z_front: float, hook_pos: Vector3) -> void:
	# Pivot đặt tại tâm thanh ngang trên (rod_cx, rod_cy), xoay trong mặt phẳng XY quanh trục Z
	var rot_basis := Basis(Vector3.FORWARD, deg_to_rad(-angle_deg))
	var xf := Transform3D(rot_basis, Vector3(rod_cx, rod_cy, 0.0))

	var hw := w * 0.5
	var taper := w * 0.06 # thu nhẹ 2 mép bên trước khi chụm mũi nhọn V
	var y_top := -0.005
	var y_shoulder := -h * 0.65
	var y_tip := -h

	# 5 đỉnh ngũ giác theo chiều ngược kim đồng hồ nhìn từ +Z
	var poly := [
		Vector2(-hw, y_top),             # 0: Top-Left
		Vector2(-hw + taper, y_shoulder),# 1: Mid-Left
		Vector2(0.0, y_tip),             # 2: Bottom Tip
		Vector2(hw - taper, y_shoulder), # 3: Mid-Right
		Vector2(hw, y_top),              # 4: Top-Right
	]
	var z_mid := (z_back + z_front) * 0.5

	# Tọa độ UV ánh xạ đúng lên mặt trước ngũ giác (u: 0..1 từ -hw..+hw, v: 0..1 từ y_top..y_tip)
	var uv_fn := func(p: Vector2) -> Vector2:
		return Vector2((p.x + hw) / w, (y_top - p.y) / (y_top - y_tip))

	# Tâm mặt trước & sau để chia 3 tam giác chuẩn lồi (trái-dưới, giữa, phải-dưới)
	var f_pts := []
	var b_pts := []
	var uvs := []
	for p: Vector2 in poly:
		f_pts.append(xf * Vector3(p.x, p.y, z_front))
		b_pts.append(xf * Vector3(p.x, p.y, z_back))
		uvs.append(uv_fn.call(p))

	var n_front := Vector3(0.0, 0.0, 1.0)
	var n_back := Vector3(0.0, 0.0, -1.0)
	var tris_idx := [[0, 1, 2], [0, 2, 3], [0, 3, 4]]
	for t_i in tris_idx:
		var i0: int = t_i[0]
		var i1: int = t_i[1]
		var i2: int = t_i[2]
		b.tri(face_key, [f_pts[i0], f_pts[i1], f_pts[i2]], [n_front, n_front, n_front],
			[uvs[i0], uvs[i1], uvs[i2]], [Color.WHITE, Color.WHITE, Color.WHITE])
		b.tri(back_key, [b_pts[i0], b_pts[i2], b_pts[i1]], [n_back, n_back, n_back],
			Builder.NO_UV, [AO_LO, AO_LO, AO_MID])

	# Thành bên khép kín 5 cạnh ngũ giác
	for i: int in 5:
		var j := (i + 1) % 5
		var d2: Vector2 = poly[j] - poly[i]
		var n_side: Vector3 = (xf.basis * Vector3(d2.y, -d2.x, 0.0)).normalized()
		b.quad(back_key, b_pts[i], b_pts[j], f_pts[j], f_pts[i], n_side, AO_LO, AO_HI)

	# Diềm tua rua vàng óng 3D dày, rủ mềm theo phương trọng lực (-Y) dọc 4 cạnh bên & đáy V
	# Gồm dải nẹp vàng bọc mép + các sợi tua tơ rủ thẳng (-Y), thuôn mềm ở ngọn, bỏ phần sát thanh nhựa trên
	var fringe_len := 0.018
	var zf0 := z_back + 0.0004
	var zf1 := z_front - 0.0004
	var grav_local := (rot_basis.inverse() * Vector3(0.0, -1.0, 0.0))
	var grav_2d := Vector2(grav_local.x, grav_local.y).normalized()
	var perp_2d := Vector2(-grav_2d.y, grav_2d.x)

	for edge_i: int in 4:
		var pa2: Vector2 = poly[edge_i]
		var pb2: Vector2 = poly[edge_i + 1]
		# Bỏ 0.014 u sát thanh nhựa trên đỉnh ở 2 cạnh bên để tua không chọc lên thanh ngang
		if edge_i == 0:
			pa2 = pa2.lerp(pb2, 0.08)
		elif edge_i == 3:
			pb2 = pb2.lerp(pa2, 0.08)

		var edge_vec := pb2 - pa2
		var edge_len := edge_vec.length()
		var edge_dir := edge_vec / maxf(0.001, edge_len)
		var out_n := Vector2(edge_dir.y, -edge_dir.x).normalized()

		# Dải nẹp chân tua rua dày mềm ôm mép cờ
		var base_a := xf * Vector3(pa2.x, pa2.y, z_mid)
		var base_b := xf * Vector3(pb2.x, pb2.y, z_mid)
		_add_beam_3d(b, "fringe_gold", base_a, base_b, 0.0028, 4)

		# Các sợi tua rủ mềm hướng trọng lực (-Y) + hơi xòe nhẹ ra ngoài ở cạnh đứng
		var tassel_dir := (grav_2d * 0.90 + out_n * 0.25).normalized()
		var n_strands := maxi(9, roundi(edge_len / 0.0072))
		var step := edge_len / float(n_strands)
		var top_hw := 0.0030
		var bot_hw := 0.0014

		for k: int in n_strands:
			var tm := (float(k) + 0.5) * step
			var p_anchor := pa2 + edge_dir * tm - tassel_dir * 0.002
			var h_seed := fmod(absf(sin(float(k * 37 + edge_i * 91)) * 43758.5453), 1.0)
			var cur_len := fringe_len * (0.82 + 0.18 * h_seed)
			var sway_x := (h_seed - 0.5) * 0.0022
			var p_end := p_anchor + tassel_dir * cur_len + perp_2d * sway_x

			var q_tl := p_anchor - perp_2d * top_hw
			var q_tr := p_anchor + perp_2d * top_hw
			var q_bl := p_end - perp_2d * bot_hw
			var q_br := p_end + perp_2d * bot_hw

			var z_j := (0.00025 if (k % 2 == 0) else -0.00025)
			var vfl := xf * Vector3(q_tl.x, q_tl.y, zf1 + z_j)
			var vfr := xf * Vector3(q_tr.x, q_tr.y, zf1 + z_j)
			var vebr := xf * Vector3(q_br.x, q_br.y, zf1 + z_j - 0.0002)
			var vebl := xf * Vector3(q_bl.x, q_bl.y, zf1 + z_j - 0.0002)

			var vbl_b := xf * Vector3(q_tl.x, q_tl.y, zf0 + z_j)
			var vbr_b := xf * Vector3(q_tr.x, q_tr.y, zf0 + z_j)
			var vebr_b := xf * Vector3(q_br.x, q_br.y, zf0 + z_j + 0.0002)
			var vebl_b := xf * Vector3(q_bl.x, q_bl.y, zf0 + z_j + 0.0002)

			var c_top := Color(0.84, 0.80, 0.72)
			var c_tip := Color.WHITE
			b.quad("fringe_gold", vebl, vebr, vfr, vfl, n_front, c_tip, c_top)
			b.quad("fringe_gold", vebr_b, vebl_b, vbl_b, vbr_b, n_back, AO_LO, AO_MID)
			b.quad("fringe_gold", vbl_b, vebl_b, vebl, vfl, (xf.basis * Vector3(-perp_2d.x, -perp_2d.y, 0.0)).normalized(), AO_LO, AO_HI)
			b.quad("fringe_gold", vebr_b, vbr_b, vfr, vebr, (xf.basis * Vector3(perp_2d.x, perp_2d.y, 0.0)).normalized(), AO_LO, AO_HI)

	# Thanh ngang nhựa vàng ở mép trên lá cờ + 2 đầu bịt nhô ra
	var rod_hw := hw + 0.015
	var rod_l := xf * Vector3(-rod_hw, 0.0, z_mid)
	var rod_r := xf * Vector3(rod_hw, 0.0, z_mid)
	_add_beam_3d(b, "rod_yellow", rod_l, rod_r, 0.0044, 8)
	_add_beam_3d(b, "fringe_gold", rod_l, xf * Vector3(-rod_hw - 0.004, 0.0, z_mid), 0.0054, 8)
	_add_beam_3d(b, "fringe_gold", rod_r, xf * Vector3(rod_hw + 0.004, 0.0, z_mid), 0.0054, 8)

	# Dây treo vàng chữ V nối 2 đầu thanh cờ lên móc kẹp trên bảng tin
	var tie_l := xf * Vector3(-hw * 0.70, 0.003, z_mid)
	var tie_r := xf * Vector3(hw * 0.70, 0.003, z_mid)
	_add_beam_3d(b, "cord_gold", tie_l, hook_pos, 0.0018, 4)
	_add_beam_3d(b, "cord_gold", tie_r, hook_pos, 0.0018, 4)


func _build_pennant_cluster(b: Builder) -> void:
	# Xếp lớp 3D lệch Z tách biệt hoàn toàn (từ sau ra trước), giữ gọn nằm trên gờ khung đồng dưới (y >= 0.018)
	# 1) Cờ vàng nhạt lấp ló ở giữa (lớp sâu nhất)
	_build_pennant(b, "pennant_face_g", "velvet_gold", -0.072, 0.305, 0.200, 0.240, -4.0, 0.0235, 0.0285, Vector3(-0.005, 0.376, 0.024))
	# 2) Cờ đỏ ngoài cùng phải ("CỜ THI ĐUA NHẤT TUẦN", nghiêng +7.5° sang phải, gọn trên gờ đồng)
	_build_pennant(b, "pennant_face_r", "velvet_red", 0.195, 0.288, 0.205, 0.248, 7.5, 0.0345, 0.0395, Vector3(0.035, 0.372, 0.025))
	# 3) Cờ đỏ trái ("GIẢI NHẤT", nghiêng -7° nâng đầu phải lên, để lộ rõ Giấy Khen góc dưới trái)
	_build_pennant(b, "pennant_face_l", "velvet_red", -0.228, 0.322, 0.228, 0.236, -7.0, 0.0435, 0.0485, Vector3(-0.235, 0.374, 0.025))
	# 4) Cờ đỏ giữa-phải ("CỜ THI ĐUA NHẤT TUẦN", lớp trên cùng phía trước nhất)
	_build_pennant(b, "pennant_face_m", "velvet_red", 0.056, 0.316, 0.218, 0.270, -5.5, 0.0525, 0.0575, Vector3(0.005, 0.376, 0.026))


# =============================================================================
# 3. Bộ Vẽ Pixel-Art Thủ Công (256 texels/u, Nearest, 4-Tone Palette)
# =============================================================================

func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	for y: int in range(maxi(0, y0), mini(ih, y0 + h)):
		for x: int in range(maxi(0, x0), mini(iw, x0 + w)):
			img.set_pixel(x, y, col)


func _set_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


func _draw_text(img: Image, x0: int, y0: int, txt: String, col: Color, scale: int = 1, gap: int = 1) -> int:
	var cx := x0
	for i: int in txt.length():
		var ch := txt.substr(i, 1)
		var rows: Array = FONT_3X5.get(ch, FONT_3X5[" "])
		for ry: int in 5:
			var mask: int = rows[ry]
			for rx: int in 3:
				if (mask & (1 << (2 - rx))) != 0:
					_fill_rect(img, cx + rx * scale, y0 + ry * scale, scale, scale, col)
		cx += 3 * scale + gap
	return cx - x0


func _draw_text_centered(img: Image, cx: int, y0: int, txt: String, col: Color, scale: int = 1, gap: int = 1) -> void:
	var w := txt.length() * (3 * scale + gap) - gap
	_draw_text(img, cx - w / 2, y0, txt, col, scale, gap)


func _draw_text_bar_line(img: Image, x0: int, y0: int, total_w: int, col: Color, seed_v: int, lead_bold_w: int = 0) -> void:
	var x := x0
	if lead_bold_w > 0:
		_fill_rect(img, x, y0, lead_bold_w, 2, col)
		x += lead_bold_w + 2
	var idx := seed_v
	while x < x0 + total_w - 2:
		var seg_w := 3 + ((idx * 7 + 3) % 6)
		if x + seg_w > x0 + total_w:
			seg_w = x0 + total_w - x
		_fill_rect(img, x, y0, seg_w, 1, col)
		if (idx % 3) == 0 and seg_w >= 4:
			_set_px(img, x + 1, y0 - 1, col)
		x += seg_w + 1 + (idx % 2)
		idx += 1


func _draw_doan_badge(img: Image, cx: int, cy: int, radius: int, with_shield: bool = false) -> void:
	var c_ring := Color.html("#263046")
	var c_white := Color.html("#dcdad0")
	var c_red := Color.html("#a41b22")
	var c_gold := Color.html("#e2bc44")
	var c_blue := Color.html("#224982")
	for dy: int in range(-radius, radius + 1):
		for dx: int in range(-radius, radius + 1):
			var inside := false
			var rim_dist := 0.0
			if with_shield:
				var ny := float(dy) / float(radius)
				var max_x := float(radius) * (0.88 if ny < -0.1 else (0.94 - (ny + 0.1) * 0.75))
				inside = absf(float(dx)) <= max_x and absf(ny) <= 1.0
				if inside:
					rim_dist = minf(absf(max_x - absf(float(dx))) / maxf(1.0, float(radius)), 1.0 - absf(ny))
			else:
				var r_sq := float(dx * dx + dy * dy)
				inside = r_sq <= float(radius * radius)
				if inside:
					rim_dist = 1.0 - sqrt(r_sq) / float(maxi(1, radius))
			if not inside:
				continue
			var col := c_blue
			if rim_dist < 0.18:
				col = c_gold if with_shield else c_ring
			elif rim_dist < 0.32:
				col = c_white
			elif dy < radius / 3 and (dx + dy) < radius / 2:
				col = c_red
			_set_px(img, cx + dx, cy + dy, col)
	# Ngôi sao vàng nhỏ ở tâm huy hiệu
	_fill_rect(img, cx - 1, cy - 2, 3, 3, c_gold)
	_set_px(img, cx, cy - 3, c_gold)
	_set_px(img, cx - 2, cy - 1, c_gold)
	_set_px(img, cx + 2, cy - 1, c_gold)


func _paint_rules_poster() -> Image:
	# Poster "NỘI QUY HỌC SINH" (136 × 188 px) — IMG_5209.jpg & IMG_5210.jpg
	var W := 136
	var H := 188
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var cream := Color.html("#bdb6a5")
	var cream_hi := Color.html("#c9c2b1")
	var cream_sh := Color.html("#a49c8b")
	var border_dark := Color.html("#523b28")
	var title_red := Color.html("#681218")
	var ink_bold := Color.html("#1f1e24")
	var ink_soft := Color.html("#3d3c43")
	var brocade_gold := Color.html("#865c24")
	var brocade_hi := Color.html("#ae8644")
	var brocade_dark := Color.html("#4a2c12")

	img.fill(cream)
	_fill_rect(img, 8, 8, W - 16, H - 16, cream_hi)
	_fill_rect(img, 0, 0, W, 3, cream_sh)
	_fill_rect(img, 0, H - 3, W, 3, cream_sh)

	# Khung viền kép mảnh quanh tờ nội quy
	_fill_rect(img, 4, 4, W - 8, 1, border_dark)
	_fill_rect(img, 4, H - 5, W - 8, 1, border_dark)
	_fill_rect(img, 4, 4, 1, H - 8, border_dark)
	_fill_rect(img, W - 5, 4, 1, H - 8, border_dark)

	# Tiêu đề hành chính trên cùng (trái: Sở/Trường, phải: Quốc hiệu + gạch chân)
	_fill_rect(img, 12, 9, 26, 1, ink_soft)
	_fill_rect(img, 10, 11, 32, 1, ink_bold)
	_fill_rect(img, 18, 13, 14, 1, ink_soft)

	_fill_rect(img, 72, 9, 48, 1, ink_bold)
	_fill_rect(img, 78, 11, 36, 1, ink_soft)
	_fill_rect(img, 86, 13, 20, 1, ink_soft)

	# Chữ đỏ sẫm sắc nét từng ký tự: "NỘI QUY HỌC SINH"
	_draw_text_centered(img, W / 2, 19, "NOI QUY HOC SINH", title_red, 1, 1)
	_set_px(img, 40, 18, title_red)
	_set_px(img, 40, 25, title_red)
	_set_px(img, 84, 25, title_red)

	# 9 Điều khoản (Điều 1 .. Điều 9, trong đó Điều 7 có các dòng gạch đầu dòng thụt lề)
	var y := 29
	for art: int in range(1, 10):
		var n_lines := 2
		if art == 5 or art == 6:
			n_lines = 3
		elif art == 7:
			n_lines = 7
		elif art >= 8:
			n_lines = 2

		_draw_text_bar_line(img, 10, y, W - 20, ink_bold, art * 17, 13)
		y += 3
		for l_idx: int in range(1, n_lines):
			var indent := 14 if (art == 7 and l_idx >= 1) else 10
			var line_w := (W - 22) if l_idx < n_lines - 1 else int((W - 22) * 0.65)
			if art == 7 and l_idx >= 1:
				_set_px(img, 12, y, ink_bold)
			_draw_text_bar_line(img, indent, y, line_w - (indent - 10), ink_soft, art * 31 + l_idx * 13, 0)
			y += 3
		y += 2

	# Khối chữ ký HIỆU TRƯỞNG + dấu đỏ góc dưới phải
	_fill_rect(img, 96, 160, 24, 2, ink_bold)
	_fill_rect(img, 100, 165, 16, 1, ink_soft)
	_fill_rect(img, 104, 162, 5, 5, title_red)

	# Dải hoa văn thổ cẩm / viền vàng nâu sát chân bảng (IMG_5209.jpg!)
	var by := H - 15
	_fill_rect(img, 8, by, W - 16, 1, brocade_dark)
	_fill_rect(img, 8, by + 1, W - 16, 7, brocade_hi)
	_fill_rect(img, 8, by + 8, W - 16, 1, brocade_dark)
	var step := 12
	var bx := 10
	while bx <= W - 20:
		for dy: int in range(-2, 3):
			var span: int = 3 - absi(dy)
			_fill_rect(img, bx + 4 - span, by + 4 + dy, span * 2 + 1, 1, brocade_gold)
		_set_px(img, bx + 4, by + 4, brocade_dark)
		_set_px(img, bx + 3, by + 4, cream_hi)
		_set_px(img, bx + 5, by + 4, cream_hi)
		_fill_rect(img, bx + 9, by + 2, 1, 5, brocade_dark)
		_set_px(img, bx + 10, by + 4, brocade_gold)
		bx += step

	return img


func _paint_bulletin_board() -> Image:
	# Mặt Bảng Tin Thanh Niên (180 × 134 px) — nền xám vừa giúp giấy A4 trắng nổi bật đúng IMG_5210.jpg
	var W := 180
	var H := 134
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var bg_grey := Color.html("#9398a0")
	var bg_light := Color.html("#9ea3ab")
	var white_panel := Color.html("#c2c0b8")
	var red_arrow := Color.html("#96141c")
	var crimson_bar := Color.html("#560e14")
	var red_text := Color.html("#6a1016")
	var dark_ink := Color.html("#1d202a")

	img.fill(bg_grey)
	_fill_rect(img, 2, 32, W - 4, H - 34, bg_light)

	# 1. Băng tiêu đề trên (y = 0..31): Trắng (trái) - Mũi tên Đỏ '>' - Nền Xám Trắng (phải)
	var hdr_h := 31
	_fill_rect(img, 0, 0, 56, hdr_h, white_panel)
	_draw_doan_badge(img, 26, 10, 7, false)
	_fill_rect(img, 12, 20, 28, 1, dark_ink)
	_fill_rect(img, 7, 23, 38, 1, dark_ink)

	# Khối nền xám trắng bên phải
	_fill_rect(img, 54, 0, W - 54, hdr_h, bg_grey)
	# Mũi tên Đỏ '>' nổi bật ngăn cách 2 khối (kèm viền trắng sáng phía trái mũi tên)
	for py: int in hdr_h:
		var arrow_x := 49 + int(roundf(float(15 - absi(py - 15)) * 0.72))
		_fill_rect(img, arrow_x - 2, py, 2, 1, Color.html("#d4d1c7"))
		_fill_rect(img, arrow_x, py, 5, 1, red_arrow)

	# Chữ đỏ sắc nét từng nét "BANG TIN THANH NIEN" + 3 dòng phụ đề đỏ + thanh ngang đỏ thẫm
	_draw_text_centered(img, 120, 4, "BANG TIN THANH NIEN", red_text, 1, 1)
	_fill_rect(img, 78, 12, 84, 1, red_text)
	_fill_rect(img, 84, 16, 72, 1, red_text)
	_fill_rect(img, 80, 20, 80, 1, red_text)
	_fill_rect(img, 0, 26, W, 5, crimson_bar)

	# 2. Tiêu đề 3 cột bên dưới băng đỏ (y = 32..37)
	var cols_x := [30, 91, 150]
	var col_titles := ["BAN TIN NHA TRUONG", "BAN TIN DOAN DOI", "GOC TUYEN DUONG"]
	for idx: int in 3:
		var cx: int = cols_x[idx]
		var tw: int = col_titles[idx].length() * 2
		_draw_text_bar_line(img, cx - 22, 33, 44, dark_ink, idx * 19 + 5, 10)
		_fill_rect(img, cx - mini(24, tw), 36, mini(48, tw * 2), 1, red_arrow)

	return img


func _paint_a4_sheet(variant: int) -> Image:
	var W := 42
	var H := 56
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var paper := Color.html("#cbc9c1") if variant == 1 else Color.html("#bbb9b0")
	var edge := Color.html("#8e8c84")
	var ink := Color.html("#2a2c33")
	var accent := Color.html("#6e161c")
	img.fill(paper)
	_fill_rect(img, 0, 0, W, 1, edge)
	_fill_rect(img, 0, H - 1, W, 1, edge)
	_fill_rect(img, 0, 0, 1, H, edge)
	_fill_rect(img, W - 1, 0, 1, H, edge)
	_fill_rect(img, 5, 5, 14, 1, ink)
	_fill_rect(img, 24, 5, 13, 1, ink)
	_fill_rect(img, 9, 9, 24, 2, accent if variant == 1 else ink)
	for row: int in 14:
		var ry := 14 + row * 3
		if ry >= H - 4:
			break
		_draw_text_bar_line(img, 4, ry, W - 8, ink, variant * 41 + row * 7, 0)
	return img


func _paint_certificate() -> Image:
	# Khung Giấy Khen nhỏ (50 × 32 px) — góc dưới trái IMG_5210.jpg
	var W := 50
	var H := 32
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var paper := Color.html("#c9c3b5")
	var gold := Color.html("#8c6a28")
	var green := Color.html("#2e5428")
	var red := Color.html("#72141a")
	var ink := Color.html("#242227")
	img.fill(paper)
	_fill_rect(img, 2, 2, W - 4, 1, gold)
	_fill_rect(img, 2, H - 3, W - 4, 1, gold)
	_fill_rect(img, 2, 2, 1, H - 4, gold)
	_fill_rect(img, W - 3, 2, 1, H - 4, gold)
	_fill_rect(img, 14, H - 6, 9, 2, green)
	_fill_rect(img, 27, H - 6, 9, 2, green)
	_fill_rect(img, 22, H - 7, 6, 3, gold)
	_draw_text_centered(img, W / 2, 6, "GIAY KHEN", red, 1, 1)
	_fill_rect(img, 10, 14, 30, 1, ink)
	_fill_rect(img, 12, 18, 26, 1, ink)
	_fill_rect(img, 15, 21, 18, 1, ink)
	_fill_rect(img, 36, 19, 4, 4, red)
	return img


func _paint_pennant_face(idx: int) -> Image:
	# Mặt trước lá cờ ngũ giác (58 × 72 px, 256 tpu) — chữ sắc nét rõ khe từng ký tự
	var W := 58
	var H := 72
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var is_gold := (idx == 1)

	var bg_base := Color.html("#947f34") if is_gold else Color.html("#5c0c12")
	var bg_dark := Color.html("#705e22") if is_gold else Color.html("#42070c")
	var bg_hi := Color.html("#a69040") if is_gold else Color.html("#721119")
	var gold_line := Color.html("#7e1218") if is_gold else Color.html("#cea230")
	var text_col := Color.html("#640d13") if is_gold else Color.html("#e0b844")

	img.fill(bg_base)
	for y: int in H:
		for x: int in W:
			if x < 5 or x >= W - 5:
				img.set_pixel(x, y, bg_dark)
			elif (x + y / 4) % 9 == 0:
				img.set_pixel(x, y, bg_hi)

	# Đường viền vàng kép chạy song song theo dáng ngũ giác
	var sh_y := int(roundf(float(H) * 0.65))
	for y: int in H:
		var edge_x := 2
		if y >= sh_y:
			var t := float(y - sh_y) / float(maxi(1, H - 1 - sh_y))
			edge_x = int(roundf(lerpf(3.0, float(W / 2 - 2), t)))
		elif y > 2:
			edge_x = 2 + int(roundf(float(y) / float(sh_y) * 1.5))
		_set_px(img, edge_x, y, gold_line)
		_set_px(img, W - 1 - edge_x, y, gold_line)
		if edge_x + 2 < W / 2:
			_set_px(img, edge_x + 2, y, gold_line)
			_set_px(img, W - 3 - edge_x, y, gold_line)
	_fill_rect(img, 3, 2, W - 6, 1, gold_line)

	# Nội dung chữ & huy hiệu sắc nét trên từng lá cờ theo IMG_5210.jpg
	if idx == 0:
		_fill_rect(img, 10, 6, 38, 1, text_col)
		_draw_text_centered(img, W / 2, 10, "GIAI BONG", text_col, 1, 1)
		_draw_doan_badge(img, W / 2, 24, 7, true)
		_draw_text_centered(img, W / 2, 38, "GIAI NHAT", text_col, 1, 1)
		_draw_text_centered(img, W / 2, 46, "TOAN KHOI", text_col, 1, 1)
	elif idx == 1:
		_fill_rect(img, 12, 8, 34, 1, text_col)
		_draw_doan_badge(img, W / 2, 24, 7, true)
		_draw_text_centered(img, W / 2, 38, "GIAI NHI", text_col, 1, 1)
	else:
		_fill_rect(img, 10, 6, 38, 1, text_col)
		_fill_rect(img, 8, 9, 42, 1, text_col)
		_draw_doan_badge(img, W / 2, 22, 7, true)
		_fill_rect(img, 24, 33, 10, 1, text_col)
		_draw_text_centered(img, W / 2, 37, "CO THI DUA", text_col, 1, 1)
		_draw_text_centered(img, W / 2, 45, "NHAT TUAN", text_col, 1, 1)

	return img
