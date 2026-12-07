@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bộ Cửa Sổ Lớp Học Khung Kính + Bông Gió Song Sắt Chữ Nhật So Le & Rèm Vải Xám Xếp Ly (tĩnh, 0 hoạt ảnh).
## Gốc Origin (0, 0, 0) tại tâm mặt đáy gấu rèm / bệ cửa (min_y = 0.0; cao độ bệ trong lớp CLASSROOM_SILL_Y = 0.88 u).
## Mặt nhìn từ trong lớp học hướng vào model là +Z (rèm & thanh treo inox ở +Z, song sắt ở giữa, khung kính ở -Z).
## Tỉ lệ chuẩn: 1 u = 1 m = 32 texels, tương thích 100% gl_compatibility / WebGL2 (Zero-Repack StageLoader).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const CLASSROOM_SILL_Y := 0.88

const AO_LO := Color(0.80, 0.82, 0.87)
const AO_MID := Color(0.91, 0.92, 0.95)
const AO_HI := Color.WHITE

const CURTAIN_VALLEY_AO := Color(0.75, 0.78, 0.85)
const CURTAIN_CREST_AO := Color.WHITE
const CURTAIN_HEM_AO := Color(0.90, 0.91, 0.95)

const CURTAIN_SHADER_CODE := """shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.392, 0.424, 0.478);
uniform vec3 c1 : source_color = vec3(0.510, 0.545, 0.608);
uniform vec3 c2 : source_color = vec3(0.631, 0.667, 0.725);
uniform vec3 c3 : source_color = vec3(0.745, 0.776, 0.831);
uniform float texel = 32.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 opos;
varying vec3 onrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	opos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	onrm = NORMAL;
}

vec2 face_uv(vec3 p, vec3 ref_n) {
	vec3 c = cross(dFdx(p), dFdy(p));
	vec3 n = dot(c, c) > 1e-20 ? normalize(c) : normalize(ref_n);
	if (dot(n, ref_n) < 0.0) n = -n;
	vec3 up = abs(n.y) > 0.9 ? vec3(0.0, 0.0, -sign(n.y)) : vec3(0.0, 1.0, 0.0);
	up = normalize(up - n * dot(up, n));
	vec3 right = cross(up, n);
	return vec2(dot(p, right), -dot(p, up));
}

float weave_val(vec2 t) {
	float warp = (mod(t.x, 2.0) < 1.0) ? 0.016 : -0.016;
	float weft = (mod(t.y, 3.0) < 1.0) ? 0.008 : -0.008;
	float micro = (hash12(t) - 0.5) * 0.018;
	return 0.60 + warp + weft + micro;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float v = weave_val(t);
	float vx = weave_val(t + vec2(1.0, 0.0));
	float vy = weave_val(t + vec2(0.0, 1.0));
	float fold_bias = (COLOR.r - 0.875) * 0.65;
	vec3 col = ramp4(v + fold_bias, c0, c1, c2, c3) * COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(0.90, 0.25, wet);
	SPECULAR = 0.08;
	BACKLIGHT = col * 0.22;
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, NORMAL);
	vec3 dp1perp = cross(NORMAL, dp1);
	vec3 T = dp2perp * duv1.x + dp1perp * duv2.x;
	vec3 B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
	NORMAL = normalize(NORMAL - (T * (vx - v) + B * (vy - v)) * 0.25);
}
"""

const GLASS_SHADER_CODE := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, shadows_disabled;

uniform vec3 c_deep : source_color = vec3(0.071, 0.133, 0.212);
uniform vec3 c_mid : source_color = vec3(0.118, 0.212, 0.322);
uniform vec3 c_sky : source_color = vec3(0.188, 0.314, 0.447);
uniform vec3 c_glint : source_color = vec3(0.322, 0.471, 0.620);
uniform vec3 light_world = vec3(-0.38, 0.78, 0.50);

varying vec3 v_opos;

void vertex() {
	v_opos = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (!FRONT_FACING) {
		n = -n;
	}
	vec3 v = normalize(VIEW);
	float ndv = clamp(dot(n, v), 0.0, 1.0);
	float fres = pow(1.0 - ndv, 2.4);

	float streak = sin((v_opos.x * 3.8 + v_opos.y * 2.6) * 1.4);
	float band = smoothstep(0.25, 0.85, streak * 0.5 + 0.5);
	float vert = clamp(v_opos.y * 0.55, 0.0, 1.0);

	vec3 base_col = mix(c_deep, c_mid, vert * 0.6 + band * 0.4);
	vec3 refl_col = mix(c_sky, c_glint, clamp(fres * 0.85 + band * 0.35, 0.0, 1.0));
	vec3 l = normalize((VIEW_MATRIX * vec4(light_world, 0.0)).xyz);
	vec3 h = normalize(l + v);
	float spec = pow(max(dot(n, h), 0.0), 48.0) * 0.45;

	ALBEDO = mix(base_col, refl_col, clamp(0.32 + fres * 0.68, 0.0, 1.0)) + vec3(spec * 0.75, spec * 0.85, spec);
	ALPHA = clamp(0.24 + fres * 0.36 + band * 0.06 + spec * 0.28, 0.22, 0.66);
}
"""

static var _glass_mat: ShaderMaterial = null
static var _curtain_mat: ShaderMaterial = null
static var _extra_mats: Dictionary = {}

@export_range(0.80, 2.40, 0.02) var window_width := 1.42:
	set(v):
		window_width = clampf(v, 0.80, 2.40)
		_queue()

@export_range(1.10, 2.30, 0.02) var window_height := 1.65:
	set(v):
		window_height = clampf(v, 1.10, 2.30)
		_queue()

@export_range(0.12, 0.96, 0.02) var curtain_close_ratio := 0.52:
	set(v):
		curtain_close_ratio = clampf(v, 0.12, 0.96)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_x: float = window_width * 0.5 + 0.10
	var r := Rect2(-half_x, -0.105, half_x * 2.0, 0.285)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf := transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _get_materials() -> Dictionary:
	var mats: Dictionary = Palette.materials().duplicate()
	if _glass_mat == null:
		var sh := Shader.new()
		sh.code = GLASS_SHADER_CODE
		_glass_mat = ShaderMaterial.new()
		_glass_mat.shader = sh
	if _curtain_mat == null:
		var csh := Shader.new()
		csh.code = CURTAIN_SHADER_CODE
		_curtain_mat = ShaderMaterial.new()
		_curtain_mat.shader = csh
	if _extra_mats.is_empty():
		_extra_mats = {
			"song_sat_xam": Kit._smat(11, ["#1e232b", "#2b323d", "#394250", "#485262"], {"texel": 32.0, "rough": 0.42, "spec": 0.65, "bump": 0.06}),
			"tay_nam_den": Kit._smat(11, ["#13161c", "#1e222a", "#2b303a", "#3a404c"], {"texel": 32.0, "rough": 0.52, "spec": 0.45, "bump": 0.04}),
			"inox_treo": Kit._smat(11, ["#4e5664", "#758090", "#a4b0c0", "#d8e2ee"], {"texel": 32.0, "rough": 0.22, "spec": 0.88, "bump": 0.02}),
			"nhua_trang": Kit._smat(11, ["#9ba1ac", "#c0c5ce", "#dfe2e7", "#f3f2ef"], {"texel": 32.0, "rough": 0.38, "spec": 0.50, "bump": 0.02}),
		}
	for k in _extra_mats:
		mats[k] = _extra_mats[k]
	mats["rem_vai_xam"] = _curtain_mat
	mats["kinh_cua_glass"] = _glass_mat
	return mats


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_LO, hi: Color = AO_HI, bottom: bool = true) -> void:
	var sz := pmax - pmin
	if sz.x <= 0.0005 or sz.y <= 0.0005 or sz.z <= 0.0005:
		return
	b.box(key, Transform3D(Basis(), (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _cyl_x(b: Builder, key: String, x0: float, x1: float, y: float, z: float, r: float, sides: int = 12, lo: Color = AO_MID, hi: Color = AO_HI) -> void:
	var length := x1 - x0
	if length <= 0.0005:
		return
	var basis := Basis(Vector3.BACK, -PI * 0.5)
	b.prism(key, Transform3D(basis, Vector3(x0, y, z)), sides, r, r, length, lo, hi, true)


func _cyl_z(b: Builder, key: String, x: float, y: float, z0: float, z1: float, r: float, sides: int = 12, lo: Color = AO_MID, hi: Color = AO_HI) -> void:
	var length := z1 - z0
	if length <= 0.0005:
		return
	var basis := Basis(Vector3.RIGHT, PI * 0.5)
	b.prism(key, Transform3D(basis, Vector3(x, y, z0)), sides, r, r, length, lo, hi, true)


func _cyl_y(b: Builder, key: String, x: float, y0: float, y1: float, z: float, r: float, sides: int = 10, lo: Color = AO_MID, hi: Color = AO_HI) -> void:
	var length := y1 - y0
	if length <= 0.0005:
		return
	b.prism(key, Transform3D(Basis(), Vector3(x, y0, z)), sides, r, r, length, lo, hi, true)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	b.mats = _get_materials()

	var hw: float = window_width * 0.5
	var h: float = window_height
	var frame_t: float = 0.042
	var transom_h: float = 0.052
	var transom_y0: float = clampf(h * 0.672, 0.72, h - 0.36)
	var transom_y1: float = transom_y0 + transom_h

	# Lớp A: Khung bao cửa sổ, ô thoáng 2 khoang trên & 2 cánh cửa kính dưới (-Z)
	_build_window_frame_and_sashes(b, hw, h, frame_t, transom_y0, transom_y1)

	# Lớp B: Bông gió song sắt chữ nhật đan lệch nhịp (running bond) ở giữa (z ≈ 0)
	_build_security_grille(b, hw, h, frame_t)

	# Lớp C: Thanh inox tròn, bát đỡ tường, móc nhựa trắng & rèm vải xám xếp ly có cúc tròn trắng (+Z)
	_build_curtain_assembly(b, hw, h)

	var main_mi: MeshInstance3D = b.commit("CuaSoRemXamMesh", true)
	root.add_child(main_mi)

	# Commit kính bán phản xạ thành node con riêng không đổ bóng để bóng nắng xuyên qua khe song sắt thật
	_build_glass_panes(b, hw, h, frame_t, transom_y0, transom_y1)
	var glass_mi: MeshInstance3D = b.commit("KinhCuaBanPhanXa", false)
	root.add_child(glass_mi)


func _build_window_frame_and_sashes(b: Builder, hw: float, h: float, frame_t: float, transom_y0: float, transom_y1: float) -> void:
	var fz0 := -0.095
	var fz1 := -0.012
	var mat_frame := "cua_xanh_xam"

	# Khung bao ngoài 4 cạnh
	_box_mm(b, mat_frame, Vector3(-hw, 0.0, fz0), Vector3(hw, frame_t, fz1), AO_LO, AO_HI)
	_box_mm(b, mat_frame, Vector3(-hw, h - frame_t, fz0), Vector3(hw, h, fz1), AO_LO, AO_HI)
	_box_mm(b, mat_frame, Vector3(-hw, frame_t, fz0), Vector3(-hw + frame_t, h - frame_t, fz1), AO_LO, AO_HI)
	_box_mm(b, mat_frame, Vector3(hw - frame_t, frame_t, fz0), Vector3(hw, h - frame_t, fz1), AO_LO, AO_HI)

	# Đố ngang phân tách ô thoáng kính trên và 2 cánh cửa kính dưới
	_box_mm(b, mat_frame, Vector3(-hw + frame_t, transom_y0, fz0), Vector3(hw - frame_t, transom_y1, fz1), AO_LO, AO_HI)

	# Đố đứng giữa ô thoáng trên (chia 2 khoang kính trên)
	var mullion_hw := 0.022
	_box_mm(b, mat_frame, Vector3(-mullion_hw, transom_y1, fz0 + 0.004), Vector3(mullion_hw, h - frame_t, fz1 - 0.004), AO_LO, AO_MID)

	# 2 khung ô thoáng kính trên (trái & phải)
	_build_sash_rect(b, mat_frame, -hw + frame_t + 0.002, -mullion_hw - 0.002, transom_y1 + 0.002, h - frame_t - 0.002, -0.088, -0.036, 0.032)
	_build_sash_rect(b, mat_frame, mullion_hw + 0.002, hw - frame_t - 0.002, transom_y1 + 0.002, h - frame_t - 0.002, -0.088, -0.036, 0.032)

	# 2 cánh cửa kính lớn bên dưới (có khe hở nhỏ 4 mm ở chính giữa x=0 giống cửa 2 cánh mở quay)
	var leaf_gap := 0.0025
	var sash_z0 := -0.090
	var sash_z1 := -0.034
	_build_sash_rect(b, mat_frame, -hw + frame_t + 0.002, -leaf_gap, frame_t + 0.002, transom_y0 - 0.002, sash_z0, sash_z1, 0.044)
	_build_sash_rect(b, mat_frame, leaf_gap, hw - frame_t - 0.002, frame_t + 0.002, transom_y0 - 0.002, sash_z0, sash_z1, 0.044)

	# Tay nắm cài chốt màu đen bên trong (+Z của cánh phải tại đố đứng giữa, giống IMG_5212.jpg)
	var hx := 0.024
	var hy_c := clampf(transom_y0 * 0.48, 0.34, 0.62)
	var hz_base := sash_z1
	_box_mm(b, "tay_nam_den", Vector3(hx - 0.009, hy_c + 0.036, hz_base), Vector3(hx + 0.009, hy_c + 0.058, hz_base + 0.012), AO_LO, AO_HI)
	_box_mm(b, "tay_nam_den", Vector3(hx - 0.009, hy_c - 0.058, hz_base), Vector3(hx + 0.009, hy_c - 0.036, hz_base + 0.012), AO_LO, AO_HI)
	_box_mm(b, "tay_nam_den", Vector3(hx - 0.007, hy_c + 0.040, hz_base + 0.012), Vector3(hx + 0.007, hy_c + 0.054, hz_base + 0.028), AO_LO, AO_HI)
	_box_mm(b, "tay_nam_den", Vector3(hx - 0.007, hy_c - 0.054, hz_base + 0.012), Vector3(hx + 0.007, hy_c - 0.040, hz_base + 0.028), AO_LO, AO_HI)
	_box_mm(b, "tay_nam_den", Vector3(hx - 0.008, hy_c - 0.056, hz_base + 0.024), Vector3(hx + 0.008, hy_c + 0.056, hz_base + 0.038), AO_MID, AO_HI)
	# Lưỡi chốt cài gạt vào đố cánh trái
	_box_mm(b, "tay_nam_den", Vector3(-0.008, hy_c - 0.010, hz_base + 0.004), Vector3(hx - 0.006, hy_c + 0.010, hz_base + 0.018), AO_LO, AO_MID)

	# 4 bản lề trụ mảnh phía ngoài (-Z) của 2 cánh cửa dưới (nhìn từ hành lang cls_f0920.jpg)
	var hinge_y_lo := frame_t + 0.14
	var hinge_y_hi := transom_y0 - 0.18
	for side_sign: float in [-1.0, 1.0]:
		var hinge_x: float = side_sign * (hw - frame_t - 0.006)
		for hy: float in [hinge_y_lo, hinge_y_hi]:
			_cyl_y(b, "tay_nam_den", hinge_x, hy - 0.028, hy + 0.028, sash_z0 - 0.005, 0.007, 8, AO_LO, AO_HI)


func _build_sash_rect(b: Builder, mat_key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, bar_w: float) -> void:
	# Khung cánh chính
	_box_mm(b, mat_key, Vector3(x0, y0, z0), Vector3(x1, y0 + bar_w, z1), AO_LO, AO_HI)
	_box_mm(b, mat_key, Vector3(x0, y1 - bar_w, z0), Vector3(x1, y1, z1), AO_LO, AO_HI)
	_box_mm(b, mat_key, Vector3(x0, y0 + bar_w, z0), Vector3(x0 + bar_w, y1 - bar_w, z1), AO_LO, AO_HI)
	_box_mm(b, mat_key, Vector3(x1 - bar_w, y0 + bar_w, z0), Vector3(x1, y1 - bar_w, z1), AO_LO, AO_HI)

	# Gờ nẹp kính giật cấp (glazing bead) nhìn sắc nét từ cả 2 mặt
	var bead_w := 0.012
	var bz0 := z0 + 0.011
	var bz1 := z1 - 0.011
	_box_mm(b, mat_key, Vector3(x0 + bar_w, y0 + bar_w, bz0), Vector3(x1 - bar_w, y0 + bar_w + bead_w, bz1), AO_LO, AO_MID)
	_box_mm(b, mat_key, Vector3(x0 + bar_w, y1 - bar_w - bead_w, bz0), Vector3(x1 - bar_w, y1 - bar_w, bz1), AO_LO, AO_MID)
	_box_mm(b, mat_key, Vector3(x0 + bar_w, y0 + bar_w + bead_w, bz0), Vector3(x0 + bar_w + bead_w, y1 - bar_w - bead_w, bz1), AO_LO, AO_MID)
	_box_mm(b, mat_key, Vector3(x1 - bar_w - bead_w, y0 + bar_w + bead_w, bz0), Vector3(x1 - bar_w, y1 - bar_w - bead_w, bz1), AO_LO, AO_MID)


func _build_glass_panes(b: Builder, hw: float, h: float, frame_t: float, transom_y0: float, transom_y1: float) -> void:
	var mullion_hw := 0.022
	var leaf_gap := 0.0025
	var gz := -0.062

	# 2 ô kính thoáng trên
	var t_in := 0.032 + 0.010
	_emit_glass_quad(b, -hw + frame_t + 0.002 + t_in, -mullion_hw - 0.002 - t_in, transom_y1 + 0.002 + t_in, h - frame_t - 0.002 - t_in, gz)
	_emit_glass_quad(b, mullion_hw + 0.002 + t_in, hw - frame_t - 0.002 - t_in, transom_y1 + 0.002 + t_in, h - frame_t - 0.002 - t_in, gz)

	# 2 tấm kính cánh cửa dưới
	var c_in := 0.044 + 0.010
	_emit_glass_quad(b, -hw + frame_t + 0.002 + c_in, -leaf_gap - c_in, frame_t + 0.002 + c_in, transom_y0 - 0.002 - c_in, gz)
	_emit_glass_quad(b, leaf_gap + c_in, hw - frame_t - 0.002 - c_in, frame_t + 0.002 + c_in, transom_y0 - 0.002 - c_in, gz)


func _emit_glass_quad(b: Builder, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 <= x0 + 0.01 or y1 <= y0 + 0.01:
		return
	var p0 := Vector3(x0, y0, z)
	var p1 := Vector3(x1, y0, z)
	var p2 := Vector3(x1, y1, z)
	var p3 := Vector3(x0, y1, z)
	var n := Vector3.BACK
	var uvs0 := [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)]
	var uvs1 := [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]
	var cols := [Color.WHITE, Color.WHITE, Color.WHITE]
	b.tri("kinh_cua_glass", [p0, p1, p2], [n, n, n], uvs0, cols)
	b.tri("kinh_cua_glass", [p0, p2, p3], [n, n, n], uvs1, cols)


func _build_security_grille(b: Builder, hw: float, h: float, frame_t: float) -> void:
	var gx0 := -hw + frame_t - 0.004
	var gx1 := hw - frame_t + 0.004
	var gy0 := frame_t - 0.004
	var gy1 := h - frame_t + 0.004
	var border_t := 0.018
	var gz0 := 0.000
	var gz1 := 0.018
	var mat := "song_sat_xam"

	# Khung thép viền bao trọn ô cửa
	_box_mm(b, mat, Vector3(gx0, gy0, gz0), Vector3(gx1, gy0 + border_t, gz1), AO_LO, AO_HI)
	_box_mm(b, mat, Vector3(gx0, gy1 - border_t, gz0), Vector3(gx1, gy1, gz1), AO_LO, AO_HI)
	_box_mm(b, mat, Vector3(gx0, gy0 + border_t, gz0), Vector3(gx0 + border_t, gy1 - border_t, gz1), AO_LO, AO_HI)
	_box_mm(b, mat, Vector3(gx1 - border_t, gy0 + border_t, gz0), Vector3(gx1, gy1 - border_t, gz1), AO_LO, AO_HI)

	var inner_x0 := gx0 + border_t
	var inner_x1 := gx1 - border_t
	var inner_y0 := gy0 + border_t
	var inner_y1 := gy1 - border_t
	var inner_w := inner_x1 - inner_x0
	var inner_h := inner_y1 - inner_y0

	var cols: int = clampi(int(round(inner_w / 0.22)), 4, 10)
	var rows: int = clampi(int(round(inner_h / 0.13)), 8, 18)
	var col_w := inner_w / float(cols)
	var row_h := inner_h / float(rows)

	var vbar_hw := 0.0070
	var vbar_z0 := gz0 + 0.001
	var vbar_z1 := gz1 - 0.001
	# Thanh đứng chia cột (cắm ngập nhẹ vào viền trên/dưới, tránh đồng phẳng)
	for c in range(1, cols):
		var vx := inner_x0 + float(c) * col_w
		_box_mm(b, mat, Vector3(vx - vbar_hw, inner_y0 - 0.005, vbar_z0), Vector3(vx + vbar_hw, inner_y1 + 0.005, vbar_z1), AO_LO, AO_HI)

	# Thanh ngang ngắn đặt so le nửa nhịp giữa các cột kề nhau (cột ngoài cùng bên phải bắt đầu từ r+0.5 giống IMG_5212.jpg)
	var hbar_hh := 0.0065
	var hbar_z0 := gz0 + 0.003
	var hbar_z1 := gz1 - 0.003
	for c in cols:
		var cx0 := inner_x0 + float(c) * col_w - (0.004 if c > 0 else 0.005)
		var cx1 := inner_x0 + float(c + 1) * col_w + (0.004 if c < cols - 1 else 0.005)
		var has_half_shift := (c % 2) == 1
		if has_half_shift:
			for r in rows:
				var hy := inner_y0 + (float(r) + 0.5) * row_h
				_box_mm(b, mat, Vector3(cx0, hy - hbar_hh, hbar_z0), Vector3(cx1, hy + hbar_hh, hbar_z1), AO_LO, AO_HI)
		else:
			for r in range(1, rows):
				var hy := inner_y0 + float(r) * row_h
				_box_mm(b, mat, Vector3(cx0, hy - hbar_hh, hbar_z0), Vector3(cx1, hy + hbar_hh, hbar_z1), AO_LO, AO_HI)


func _build_curtain_assembly(b: Builder, hw: float, h: float) -> void:
	var rod_y := h + 0.075
	var rod_z := 0.105
	var rod_x0 := -hw - 0.085
	var rod_x1 := hw + 0.085
	var rod_r := 0.010

	# Thanh treo inox tròn + đầu bịt trụ hai bên (hướng nón ra 2 đầu để bịt kín cả mặt -X và +X)
	_cyl_x(b, "inox_treo", rod_x0, rod_x1, rod_y, rod_z, rod_r, 12, AO_LO, AO_HI)
	var basis_neg_x := Basis(Vector3.BACK, PI * 0.5)
	b.prism("inox_treo", Transform3D(basis_neg_x, Vector3(rod_x0 + 0.002, rod_y, rod_z)), 12, rod_r * 1.32, rod_r * 1.32, 0.016, AO_MID, AO_HI, true)
	_cyl_x(b, "inox_treo", rod_x1 - 0.002, rod_x1 + 0.014, rod_y, rod_z, rod_r * 1.32, 12, AO_MID, AO_HI)

	# 2 bát đỡ tròn ốp tường (IMG_5206.jpg) - bịt kín cả 2 mặt trước (+Z) và sau (-Z)
	var basis_neg_z := Basis(Vector3.RIGHT, -PI * 0.5)
	for side_sign: float in [-1.0, 1.0]:
		var bx: float = side_sign * (hw + 0.062)
		# Đế đĩa tròn ốp mặt tường (z = -0.012 .. -0.004), bịt 2 đầu
		_cyl_z(b, "inox_treo", bx, rod_y, -0.008, -0.003, 0.028, 12, AO_LO, AO_HI)
		b.prism("inox_treo", Transform3D(basis_neg_z, Vector3(bx, rod_y, -0.008)), 12, 0.028, 0.028, 0.005, AO_LO, AO_MID, true)
		# Cổ đỡ vươn ra thanh inox
		_cyl_z(b, "inox_treo", bx, rod_y, -0.005, rod_z, 0.007, 10, AO_LO, AO_HI)
		# Vòng cổ kẹp ôm quanh thanh inox (bịt kín 2 đầu)
		b.prism("inox_treo", Transform3D(basis_neg_x, Vector3(bx, rod_y, rod_z)), 12, rod_r * 1.42, rod_r * 1.42, 0.010, AO_MID, AO_HI, true)
		_cyl_x(b, "inox_treo", bx, bx + 0.010, rod_y, rod_z, rod_r * 1.42, 12, AO_MID, AO_HI)

	# Vùng phủ của tấm rèm: tại 0.52 che nửa trái & mép phải dừng sát đố giữa (-0.018), để lộ rõ tay nắm đen như IMG_5212.jpg
	var x_left := -hw - 0.055
	var total_span := window_width + 0.055
	var curtain_w := total_span * curtain_close_ratio
	var num_pleats: int = clampi(int(round(curtain_w / 0.088)), 3, 18)
	var top_y := rod_y - 0.024
	var btn_y := top_y - 0.112

	# Lưới 3D tấm rèm vải xám xếp ly có độ dày thực & cổ bóp pinch-pleat
	_build_pleated_curtain_mesh(b, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)

	# Móc nhựa trắng trên thanh inox & nút cúc tròn trắng bám sát đỉnh sóng mặt +Z mỗi múi ly
	for i in num_pleats:
		var u_center := (float(i) + 0.5) / float(num_pleats)
		var pt_top := _curtain_centerline(u_center, 1.0, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
		var v_btn := btn_y / top_y
		var pt_btn := _curtain_centerline(u_center, v_btn, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
		_build_plastic_hook(b, pt_top.x, rod_y, rod_z, top_y, pt_top.z)
		# Cúc tròn trắng đặt trực tiếp trên bề mặt +Z tại chân cổ bóp (nổi 8 mm, ăn khớp tuyệt đối)
		var btn_z0 := pt_btn.z + 0.004
		var btn_z1 := btn_z0 + 0.010
		_cyl_z(b, "nhua_trang", pt_btn.x, pt_btn.y, btn_z0, btn_z1, 0.0135, 10, AO_MID, AO_HI)


func _build_plastic_hook(b: Builder, x: float, rod_y: float, rod_z: float, top_y: float, pleat_top_z: float) -> void:
	# Khoen vòng 8 cạnh ôm thanh inox + chân móc gắn đỉnh múi rèm
	var ring_r := 0.0155
	var ring_w := 0.0040
	var ring_thick := 0.0040
	var segs := 8
	for s in segs:
		var a0 := TAU * float(s) / float(segs)
		var a1 := TAU * float(s + 1) / float(segs)
		var am := 0.5 * (a0 + a1)
		var seg_len := 2.0 * ring_r * sin(PI / float(segs)) + 0.001
		var cy := rod_y + sin(am) * ring_r
		var cz := rod_z + cos(am) * ring_r
		var basis := Basis(Vector3.RIGHT, -am)
		b.box("nhua_trang", Transform3D(basis, Vector3(x, cy, cz)), Vector3(ring_w, seg_len, ring_thick), AO_MID, AO_HI, true)
	# Thanh móc nối thẳng từ đáy khoen xuống ăn khớp đỉnh gân múi rèm
	var z_min := minf(rod_z, pleat_top_z) - 0.003
	var z_max := maxf(rod_z, pleat_top_z) + 0.003
	_box_mm(b, "nhua_trang", Vector3(x - 0.0025, top_y - 0.005, z_min), Vector3(x + 0.0025, rod_y - ring_r + 0.002, z_max), AO_LO, AO_HI)


func _curtain_centerline(u: float, v: float, x_left: float, curtain_w: float, top_y: float, btn_y: float, rod_z: float, num_pleats: int) -> Vector3:
	var y_raw := v * top_y
	var pinch_k := smoothstep(btn_y - 0.16, btn_y + 0.015, y_raw)
	var top_k := smoothstep(btn_y + 0.01, top_y, y_raw)

	var phase := u * float(num_pleats)
	var q := phase - floorf(phase)
	if u >= 1.0 - 1e-5:
		q = 1.0
	var pleat_w := curtain_w / float(num_pleats)
	var pleat_idx := floorf(clampf(phase, 0.0, float(num_pleats) - 1e-5))
	var x_pleat0 := x_left + pleat_idx * pleat_w

	# Tập trung đỉnh về tâm múi (q=0.5) ở vùng cổ bóp mà vẫn đơn điệu tuyệt đối (0.10 * TAU < 1)
	var q_pinched := q + 0.10 * sin(TAU * q) * pinch_k
	var x := x_pleat0 + q_pinched * pleat_w

	# Sóng dưới nút cúc bung sâu mềm mại; vùng cổ trên bóp thành gân đôi nhọn hẹp (twin-tuck pinch) tại q=0.5 & phẳng lượn giữa các móc
	var w_lower := -cos(TAU * q)
	var ridge := exp(-pow((q - 0.5) / 0.140, 2.0))
	var twin_crease := 1.0 - 0.16 * exp(-pow((absf(q - 0.5) - 0.065) / 0.032, 2.0))
	var w_upper := -0.45 + 1.38 * ridge * twin_crease - 0.10 * cos(TAU * q)

	var lower_amp := 0.0265 * (1.0 + 0.08 * (1.0 - v))
	var upper_amp := 0.0215
	var z_wave: float = lerpf(lower_amp * w_lower, upper_amp * w_upper, pinch_k)

	# Viền gập gấu biên phải (u gần 1.0) lượn nhẹ về sau giống mép viền rèm may thật trong IMG_5212.jpg
	var edge_hem := smoothstep(0.95, 1.0, u)
	z_wave -= edge_hem * 0.010

	# Độ võng nhẹ ở mép trên giữa các móc treo (5 mm) tạo dáng vải rủ tự nhiên
	var top_sag := -0.005 * (1.0 - ridge) * top_k
	var y := clampf(y_raw + top_sag, 0.0, top_y)
	var z := rod_z - 0.003 + z_wave
	return Vector3(x, y, z)


func _build_pleated_curtain_mesh(b: Builder, x_left: float, curtain_w: float, top_y: float, btn_y: float, rod_z: float, num_pleats: int) -> void:
	var n_u := num_pleats * 10
	var v_levels := PackedFloat32Array([
		0.0, 0.08, 0.18, 0.30, 0.42, 0.54, 0.66, 0.76, 0.83, 0.88,
		0.905, 0.922, 0.935, 0.952, 0.972, 0.988, 1.0
	])
	var n_v := v_levels.size() - 1
	var half_t := 0.0060 # độ dày thực 1.2 cm (0.012 u)

	var front_pts := []
	var back_pts := []
	var front_nrms := []
	var back_nrms := []
	var cols := []

	var du := 0.0025
	var dv := 0.004

	for j in n_v + 1:
		var v := v_levels[j]
		var fp_row := []
		var bp_row := []
		var fn_row := []
		var bn_row := []
		var col_row := []

		for i in n_u + 1:
			var u := float(i) / float(n_u)
			var c := _curtain_centerline(u, v, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
			var u0 := maxf(0.0, u - du)
			var u1 := minf(1.0, u + du)
			var cu0 := _curtain_centerline(u0, v, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
			var cu1 := _curtain_centerline(u1, v, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
			var tu := (cu1 - cu0)
			if tu.length_squared() < 1e-10:
				tu = Vector3.RIGHT

			var v0 := maxf(0.0, v - dv)
			var v1 := minf(1.0, v + dv)
			var cv0 := _curtain_centerline(u, v0, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
			var cv1 := _curtain_centerline(u, v1, x_left, curtain_w, top_y, btn_y, rod_z, num_pleats)
			var tv := (cv1 - cv0)
			if tv.length_squared() < 1e-10:
				tv = Vector3.UP

			var n_front := tv.cross(tu).normalized()
			if n_front.z < 0.0:
				n_front = -n_front

			# Đẩy độ dày theo pháp tuyến mặt phẳng XZ để mọi sườn sóng giữ nguyên 1.2 cm
			var n_xz := Vector3(n_front.x, 0.0, n_front.z)
			if n_xz.length_squared() < 1e-8:
				n_xz = Vector3.BACK
			else:
				n_xz = n_xz.normalized()

			fp_row.append(c + n_xz * half_t)
			bp_row.append(c - n_xz * half_t)
			fn_row.append(n_front)
			bn_row.append(-n_front)

			var trough_t := clampf((c.z - (rod_z - 0.024)) / 0.052, 0.0, 1.0)
			var ao := CURTAIN_VALLEY_AO.lerp(CURTAIN_CREST_AO, trough_t)
			if v < 0.12:
				ao = ao * CURTAIN_HEM_AO.lerp(Color.WHITE, v / 0.12)
			col_row.append(ao)

		front_pts.append(fp_row)
		back_pts.append(bp_row)
		front_nrms.append(fn_row)
		back_nrms.append(bn_row)
		cols.append(col_row)

	var mat := "rem_vai_xam"
	for j in n_v:
		for i in n_u:
			# Mặt trước (+Z)
			var f00: Vector3 = front_pts[j][i]
			var f10: Vector3 = front_pts[j][i + 1]
			var f11: Vector3 = front_pts[j + 1][i + 1]
			var f01: Vector3 = front_pts[j + 1][i]
			var nf00: Vector3 = front_nrms[j][i]
			var nf10: Vector3 = front_nrms[j][i + 1]
			var nf11: Vector3 = front_nrms[j + 1][i + 1]
			var nf01: Vector3 = front_nrms[j + 1][i]
			var c00: Color = cols[j][i]
			var c10: Color = cols[j][i + 1]
			var c11: Color = cols[j + 1][i + 1]
			var c01: Color = cols[j + 1][i]
			b.tri(mat, [f00, f10, f11], [nf00, nf10, nf11], Builder.NO_UV, [c00, c10, c11])
			b.tri(mat, [f00, f11, f01], [nf00, nf11, nf01], Builder.NO_UV, [c00, c11, c01])

			# Mặt sau (-Z)
			var b00: Vector3 = back_pts[j][i]
			var b10: Vector3 = back_pts[j][i + 1]
			var b11: Vector3 = back_pts[j + 1][i + 1]
			var b01: Vector3 = back_pts[j + 1][i]
			var nb00: Vector3 = back_nrms[j][i]
			var nb10: Vector3 = back_nrms[j][i + 1]
			var nb11: Vector3 = back_nrms[j + 1][i + 1]
			var nb01: Vector3 = back_nrms[j + 1][i]
			b.tri(mat, [b00, b11, b10], [nb00, nb11, nb10], Builder.NO_UV, [c00, c11, c10])
			b.tri(mat, [b00, b01, b11], [nb00, nb01, nb11], Builder.NO_UV, [c00, c01, c11])

	# Đóng kín 4 mép (gấu dưới, đỉnh trên, cạnh trái, cạnh phải)
	for i in n_u:
		b.quad(mat, back_pts[0][i], back_pts[0][i + 1], front_pts[0][i + 1], front_pts[0][i], Vector3.DOWN, cols[0][i], cols[0][i + 1])
		b.quad(mat, front_pts[n_v][i], front_pts[n_v][i + 1], back_pts[n_v][i + 1], back_pts[n_v][i], Vector3.UP, cols[n_v][i], cols[n_v][i + 1])
	for j in n_v:
		b.quad(mat, back_pts[j][0], front_pts[j][0], front_pts[j + 1][0], back_pts[j + 1][0], Vector3.LEFT, cols[j][0], cols[j + 1][0])
		b.quad(mat, front_pts[j][n_u], back_pts[j][n_u], back_pts[j + 1][n_u], front_pts[j + 1][n_u], Vector3.RIGHT, cols[j][n_u], cols[j + 1][n_u])
