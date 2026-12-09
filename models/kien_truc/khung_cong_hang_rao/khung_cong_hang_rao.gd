@tool
extends "res://hd2d/core/gen.gd"
## Bước 1 (Vòng 2/3) — Khung Hàng Rào Bao Quanh, Cổng Chính, Cổng Phụ Đi Bộ, Nhà Bảo Vệ Vòm Chữ A & Cổng Phụ Đông
## (tỉ lệ thực 1 u = 1 m = 32 texels, gốc Origin (0, 0, 0) tại gốc thế giới).
## 1. Đa giác hàng rào 5 đỉnh: NW(-84.0, -36.1) -> NE(+62.9, -36.1) -> E_bend(+82.9, +2.6) -> SE(+82.5, +35.9) -> SW(-84.0, +35.9)
##    - Mặt tiền Nam/Tây/Bắc: chân tường xây gờ đất ấm chống bẩn + rãnh bóng AO dưới mũ coping + trụ bê tông cổ thắt AO mũ vát 4 cạnh
##      + song sắt dày 0.22 u mũi giáo + đố biên thép bắt góc Nhà bảo vệ + 3 bảng tuyên truyền xanh gắn rào Nam (lộ trọn thanh kép & mũi giáo).
##    - Phía Đông sau nhà xe (V_NE -> V_EBEND -> p_east_n): tường xây đặc 1.58 u vữa vàng kem + chân AO rêu ẩm + bóng ố nước dưới mũ tường
##      + bổ trụ nách AO mềm + dàn khung sắt thoáng 2 tầng có đố thép khóa đầu sát mặt trắng trụ cổng.
## 2. Cổng chính phía Nam: 2 trụ trắng bệ sơn cam đất mịn + hốc gạch thẻ cam có chỉ bậc âm + cặp cổ thép hộp xanh gân đôi có bóng AO cổ đỉnh,
##    bảng hình thang vát khỏe + gờ nẹp hộp nổi + chỉ viền tam giác khép kín + huy hiệu 5 lớp nền lam đậm nổi đỉnh núi-sách + chữ khối 3D mượt,
##    cánh cổng sắt tôn phẳng mịn "vien_trang_san" 4 ô huỳnh nổi + băng vòng tròn sắt tiếp tuyến rỗng tâm + khung chống lật mặt Bắc + đố trụ & ray trượt.
## 3. Cổng phụ đi bộ [26.64..28.78]: 1 cánh cổng sắt liền mạch, băng vòng tròn tiếp tuyến lưng chừng + diềm hoa sắt nhỏ phía trên & hộp khóa.
## 4. Nhà bảo vệ [20.60..26.60] x [32.15..35.85]: shader riêng "gach_the_nha_bv" gạch thẻ cam mịn mạch âm (3x7 texels), vòm chữ A mở ~53°
##    (đỉnh 3.68 u, k = 1.34) vát thẳng không răng cưa xuống 2 bệ chân cam đất, soffit & đỉnh gạch đổ bóng AO sâu, mái bằng đua 0.80 u gầm vát nghiêng,
##    gờ bệ gạch thẻ cam hình thang 3D, kính sẫm sâu có mặt bàn trực bên trong & 2 ô cửa lùa giao dịch khung trắng kép.
## 5. Cổng phụ cạnh Đông [Z in 17.0..21.5]: bó vỉa chuẩn trục ôm khít sân bê tông + ngưỡng đá 2.4 cm hết z-fighting, trụ phào chỉ 3 tầng chống lóa
##    + cặp cổ thép hộp xanh + bảng xanh cobalt đậm mái hắt 0.56 u chữ 3D 2 dòng, bản lề cối gắn nẹp trắng & 2 cánh cổng "khung_thep_xam"
##    đồng bộ băng 10 vòng tròn sắt rỗng lưng chừng cánh mở ~96°.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const V_NW := Vector2(-84.0, -36.1)
const V_NE := Vector2(62.9, -36.1)
const V_EBEND := Vector2(82.9, 2.6)
const V_SE := Vector2(82.5, 35.9)
const V_SW := Vector2(-84.0, 35.9)

const AO_LO := Color(0.80, 0.81, 0.87)
const AO_MID := Color(0.91, 0.92, 0.95)
const AO_HI := Color.WHITE
const GATE_BLUE_LO := Color(0.52, 0.60, 0.84)
const GATE_BLUE_HI := Color(0.70, 0.77, 0.94)
const WALL_OLD_LO := Color(0.56, 0.54, 0.47)
const WALL_OLD_HI := Color(0.68, 0.66, 0.58)
const POST_OLD_LO := Color(0.62, 0.61, 0.57)
const POST_OLD_HI := Color(0.75, 0.74, 0.69)

const TERRA_LO := Color(0.76, 0.44, 0.30)
const TERRA_HI := Color(0.88, 0.53, 0.37)

const WALL_MOSS_LO := Color(0.24, 0.27, 0.19)
const WALL_MOSS_MID := Color(0.39, 0.41, 0.30)
const WALL_MOSS_HI := Color(0.60, 0.57, 0.43)
const WALL_OCHRE_LO := Color(0.71, 0.64, 0.47)
const WALL_OCHRE_HI := Color(0.89, 0.82, 0.63)
const COPE_OLD_LO := Color(0.45, 0.45, 0.41)
const COPE_OLD_HI := Color(0.66, 0.65, 0.58)
const IRON_DARK_LO := Color(0.36, 0.39, 0.45)
const IRON_DARK_HI := Color(0.64, 0.68, 0.74)

const GATE_STEEL_LO := Color(0.40, 0.45, 0.53)
const GATE_STEEL_MID := Color(0.55, 0.60, 0.69)
const GATE_STEEL_HI := Color(0.73, 0.78, 0.85)

const GUARD_BRICK_SHADER_CODE := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 c0 : source_color = vec4(0.79, 0.75, 0.70, 1.0);
uniform vec4 c1 : source_color = vec4(0.65, 0.34, 0.22, 1.0);
uniform vec4 c2 : source_color = vec4(0.77, 0.45, 0.30, 1.0);
uniform vec4 c3 : source_color = vec4(0.87, 0.56, 0.39, 1.0);
uniform float rough = 0.75;
uniform float spec = 0.22;
uniform float bump = 0.22;
uniform float texel = 32.0;

varying vec3 v_opos;
varying vec3 v_onrm;
varying vec3 v_tu;
varying vec3 v_tv;

float gb_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 gb_face_uv(vec3 opos, vec3 onrm) {
	vec3 a = abs(onrm);
	if (a.y > a.x && a.y > a.z) {
		return opos.xz;
	} else if (a.x > a.z) {
		return vec2(opos.z, opos.y);
	}
	return opos.xy;
}

vec2 gb_brick_eval(vec2 t) {
	float ch = 3.0;
	float bw = 7.0;
	float row = floor(t.y / ch);
	float ly = t.y - row * ch;
	float sx = t.x + mod(row, 2.0) * 3.5;
	float col = floor(sx / bw);
	float lx = sx - col * bw;
	if (ly < 0.82 || lx < 0.82) {
		return vec2(0.10, 0.35);
	}
	vec2 id = vec2(col, row);
	float v = 0.46 + gb_hash12(id) * 0.26 + (ly > 2.05 ? 0.05 : 0.0);
	return vec2(v, 1.0);
}

vec3 gb_ramp4(float v) {
	if (v < 0.25) {
		return c0.rgb;
	} else if (v < 0.55) {
		return c1.rgb;
	} else if (v < 0.68) {
		return c2.rgb;
	}
	return c3.rgb;
}

void vertex() {
	v_opos = VERTEX;
	v_onrm = normalize(NORMAL);
	vec3 a = abs(v_onrm);
	vec3 tu_o = vec3(1.0, 0.0, 0.0);
	vec3 tv_o = vec3(0.0, 1.0, 0.0);
	if (a.y > a.x && a.y > a.z) {
		tu_o = vec3(1.0, 0.0, 0.0);
		tv_o = vec3(0.0, 0.0, 1.0);
	} else if (a.x > a.z) {
		tu_o = vec3(0.0, 0.0, 1.0);
		tv_o = vec3(0.0, 1.0, 0.0);
	}
	mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	v_tu = mv * tu_o;
	v_tv = mv * tv_o;
}

void fragment() {
	vec2 uv = gb_face_uv(v_opos, normalize(v_onrm));
	float fw = max(fwidth(uv.x), fwidth(uv.y)) * texel;
	float detail_fade = 1.0 - smoothstep(0.65, 2.2, fw);
	vec2 t = floor(uv * texel);
	vec2 ev = gb_brick_eval(t);
	bool is_mortar = ev.y < 0.5;
	float h0 = ev.y;
	float hx = is_mortar ? h0 : gb_brick_eval(t + vec2(1.0, 0.0)).y;
	float hy = is_mortar ? h0 : gb_brick_eval(t + vec2(0.0, 1.0)).y;
	vec3 n = normalize(NORMAL);
	vec3 tu = normalize(v_tu);
	vec3 tv = normalize(v_tv);
	NORMAL = normalize(n + (tu * (h0 - hx) + tv * (h0 - hy)) * (bump * detail_fade));
	vec3 brick_col = gb_ramp4(ev.x);
	vec3 far_col = mix(c2.rgb, c0.rgb, 0.16);
	ALBEDO = mix(far_col, brick_col, detail_fade) * COLOR.rgb;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
"""

const GLYPH_STROKES := {
	"A": [[0.0, 0.0, 0.22, 0.84], [0.78, 0.0, 1.0, 0.84], [0.08, 0.84, 0.92, 1.0], [0.22, 0.40, 0.78, 0.56]],
	"B": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.84, 0.88, 1.0], [0.22, 0.44, 0.86, 0.58], [0.22, 0.0, 0.90, 0.16], [0.76, 0.58, 0.98, 0.84], [0.78, 0.16, 1.0, 0.44]],
	"C": [[0.0, 0.16, 0.22, 0.84], [0.06, 0.84, 1.0, 1.0], [0.06, 0.0, 1.0, 0.16]],
	"D": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.84, 0.88, 1.0], [0.22, 0.0, 0.88, 0.16], [0.78, 0.16, 1.0, 0.84]],
	"D+": [[0.0, 0.0, 0.22, 0.44], [0.0, 0.58, 0.22, 1.0], [-0.08, 0.44, 0.54, 0.58], [0.22, 0.84, 0.88, 1.0], [0.22, 0.0, 0.88, 0.16], [0.78, 0.16, 1.0, 0.84]],
	"E": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.84, 1.0, 1.0], [0.22, 0.42, 0.86, 0.58], [0.22, 0.0, 1.0, 0.16]],
	"G": [[0.0, 0.16, 0.22, 0.84], [0.06, 0.84, 1.0, 1.0], [0.06, 0.0, 1.0, 0.16], [0.78, 0.16, 1.0, 0.38], [0.48, 0.38, 1.0, 0.54]],
	"H": [[0.0, 0.0, 0.22, 1.0], [0.78, 0.0, 1.0, 1.0], [0.22, 0.42, 0.78, 0.58]],
	"I": [[0.36, 0.0, 0.64, 1.0]],
	"K": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.42, 0.54, 0.58], [0.50, 0.58, 0.78, 0.80], [0.74, 0.80, 1.0, 1.0], [0.50, 0.20, 0.78, 0.42], [0.74, 0.0, 1.0, 0.20]],
	"L": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.0, 1.0, 0.16]],
	"M": [[0.0, 0.0, 0.20, 1.0], [0.80, 0.0, 1.0, 1.0], [0.20, 0.60, 0.40, 0.92], [0.40, 0.34, 0.60, 0.66], [0.60, 0.60, 0.80, 0.92]],
	"N": [[0.0, 0.0, 0.22, 1.0], [0.78, 0.0, 1.0, 1.0], [0.22, 0.68, 0.40, 0.90], [0.31, 0.50, 0.50, 0.68], [0.43, 0.30, 0.63, 0.50], [0.56, 0.10, 0.78, 0.30]],
	"O": [[0.0, 0.16, 0.22, 0.84], [0.78, 0.16, 1.0, 0.84], [0.08, 0.84, 0.92, 1.0], [0.08, 0.0, 0.92, 0.16]],
	"P": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.84, 0.92, 1.0], [0.22, 0.44, 0.92, 0.60], [0.78, 0.60, 1.0, 0.84]],
	"Q": [[0.0, 0.16, 0.22, 0.84], [0.78, 0.16, 1.0, 0.84], [0.08, 0.84, 0.92, 1.0], [0.08, 0.0, 0.92, 0.16], [0.58, -0.12, 0.96, 0.0]],
	"R": [[0.0, 0.0, 0.22, 1.0], [0.22, 0.84, 0.92, 1.0], [0.22, 0.44, 0.92, 0.60], [0.78, 0.60, 1.0, 0.84], [0.46, 0.30, 0.74, 0.44], [0.60, 0.15, 0.88, 0.30], [0.74, 0.0, 1.0, 0.15]],
	"S": [[0.06, 0.84, 0.96, 1.0], [0.0, 0.56, 0.22, 0.84], [0.08, 0.42, 0.92, 0.56], [0.78, 0.16, 1.0, 0.42], [0.04, 0.0, 0.94, 0.16]],
	"T": [[0.0, 0.84, 1.0, 1.0], [0.39, 0.0, 0.61, 0.84]],
	"U": [[0.0, 0.16, 0.22, 1.0], [0.78, 0.16, 1.0, 1.0], [0.08, 0.0, 0.92, 0.16]],
	"V": [[0.0, 0.36, 0.22, 1.0], [0.78, 0.36, 1.0, 1.0], [0.16, 0.14, 0.38, 0.36], [0.62, 0.14, 0.84, 0.36], [0.36, 0.0, 0.64, 0.18]],
	"X": [[0.0, 0.72, 0.24, 1.0], [0.76, 0.72, 1.0, 1.0], [0.20, 0.54, 0.40, 0.72], [0.60, 0.54, 0.80, 0.72], [0.36, 0.40, 0.64, 0.58], [0.20, 0.24, 0.40, 0.40], [0.60, 0.24, 0.80, 0.40], [0.0, 0.0, 0.24, 0.24], [0.76, 0.0, 1.0, 0.24]],
	"Y": [[0.0, 0.60, 0.24, 1.0], [0.76, 0.60, 1.0, 1.0], [0.18, 0.44, 0.82, 0.60], [0.39, 0.0, 0.61, 0.44]],
	",": [[0.18, -0.16, 0.68, 0.14]],
	"-": [[0.16, 0.42, 0.84, 0.58]],
}

const DIACRITIC_STROKES := {
	"h": [[0.92, 0.88, 1.08, 0.98], [0.96, 0.98, 1.10, 1.14]],
	"c": [[0.18, 1.05, 0.42, 1.16], [0.58, 1.05, 0.82, 1.16], [0.36, 1.16, 0.64, 1.27]],
	"b": [[0.18, 1.15, 0.36, 1.26], [0.36, 1.05, 0.64, 1.16], [0.64, 1.15, 0.82, 1.26]],
	"g": [[0.20, 1.20, 0.44, 1.28], [0.33, 1.12, 0.57, 1.20], [0.46, 1.04, 0.70, 1.12]],
	"s": [[0.30, 1.04, 0.54, 1.12], [0.43, 1.12, 0.67, 1.20], [0.56, 1.20, 0.80, 1.28]],
	"q": [[0.34, 1.21, 0.66, 1.31], [0.52, 1.11, 0.70, 1.21], [0.38, 1.04, 0.56, 1.11]],
	"t": [[0.16, 1.07, 0.40, 1.18], [0.40, 1.14, 0.62, 1.25], [0.62, 1.09, 0.84, 1.20]],
	"d": [[0.38, -0.22, 0.62, -0.07]],
}


@export var fence_curb_thick := 0.26:
	set(v):
		fence_curb_thick = clampf(v, 0.14, 0.60)
		_queue()
@export var fence_curb_height := 0.55:
	set(v):
		fence_curb_height = clampf(v, 0.25, 1.20)
		_queue()
@export var fence_post_size := 0.36:
	set(v):
		fence_post_size = clampf(v, 0.20, 0.75)
		_queue()
@export var fence_post_height := 2.05:
	set(v):
		fence_post_height = clampf(v, 1.40, 3.20)
		_queue()
@export var fence_post_step := 4.40:
	set(v):
		fence_post_step = clampf(v, 2.50, 8.00)
		_queue()
@export var fence_bar_size := 0.036:
	set(v):
		fence_bar_size = clampf(v, 0.024, 0.12)
		_queue()
@export var fence_bar_step := 0.22:
	set(v):
		fence_bar_step = clampf(v, 0.15, 1.20)
		_queue()
@export var fence_bar_top := 1.95:
	set(v):
		fence_bar_top = clampf(v, 1.20, 3.00)
		_queue()
@export var main_pillar_size := 0.95:
	set(v):
		main_pillar_size = clampf(v, 0.60, 1.60)
		_queue()
@export var main_pillar_height := 3.10:
	set(v):
		main_pillar_height = clampf(v, 2.20, 5.00)
		_queue()
@export var sign_bot_y := 3.52:
	set(v):
		sign_bot_y = clampf(v, 2.60, 5.50)
		_queue()
@export var sign_top_y := 4.22:
	set(v):
		sign_top_y = clampf(v, 3.10, 6.00)
		_queue()
@export var sign_peak_y := 4.88:
	set(v):
		sign_peak_y = clampf(v, 3.60, 7.00)
		_queue()
@export var guard_wall_height := 2.62:
	set(v):
		guard_wall_height = clampf(v, 2.10, 3.80)
		_queue()
@export var guard_spire_peak_y := 3.68:
	set(v):
		guard_spire_peak_y = clampf(v, 2.90, 4.50)
		_queue()


static func clear_caches() -> void:
	pass


static func _make_guard_brick_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = GUARD_BRICK_SHADER_CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-84.25, -36.35, 167.40, 72.70)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf := transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _box_mm(b: Builder, key: String, pmin: Vector3, pmax: Vector3, lo: Color = AO_LO, hi: Color = AO_HI, bottom: bool = false) -> void:
	var sz := pmax - pmin
	if sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001:
		return
	b.box(key, Transform3D(Basis(), (pmin + pmax) * 0.5), sz, lo, hi, bottom)


func _beam(b: Builder, key: String, pa: Vector3, pb: Vector3, w: float, h: float, lo: Color = AO_MID, hi: Color = AO_HI, bottom: bool = true) -> void:
	var d := pb - pa
	var len := d.length()
	if len <= 0.002:
		return
	var z_ax := d / len
	var ref_up := Vector3.UP if absf(z_ax.y) < 0.99 else Vector3(0.0, 0.0, 1.0)
	var x_ax := ref_up.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	b.box(key, Transform3D(Basis(x_ax, y_ax, z_ax), (pa + pb) * 0.5), Vector3(w, h, len), lo, hi, bottom)


func _post_at(
	b: Builder,
	xz: Vector2,
	dir_xz: Vector2,
	sz: float,
	h: float,
	lo: Color = AO_LO,
	hi: Color = AO_HI,
	post_mat_key: String = "cot_trang",
	base_mat_key: String = "tuong_trang_cong"
) -> void:
	var z_ax := Vector3(dir_xz.x, 0.0, dir_xz.y).normalized()
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)

	# 1. Đế móng mỏng thu gọn + chân trụ đất ấm chống bẩn nước mưa (0.035..0.210)
	var toe_h := 0.035
	b.box("bo_via_da", Transform3D(basis, Vector3(xz.x, toe_h * 0.5, xz.y)), Vector3(sz + 0.06, toe_h, sz + 0.06), lo * Color(0.72, 0.69, 0.65), hi * Color(0.80, 0.77, 0.73), false)
	var plinth_h := 0.175
	var plinth_lo: Color = (lo * Color(0.74, 0.77, 0.70)) if base_mat_key == "be_tong_rao_tay" else (lo * Color(0.72, 0.54, 0.40))
	var plinth_hi: Color = (hi * Color(0.86, 0.88, 0.82)) if base_mat_key == "be_tong_rao_tay" else (hi * Color(0.84, 0.67, 0.52))
	b.box(base_mat_key, Transform3D(basis, Vector3(xz.x, toe_h + plinth_h * 0.5, xz.y)), Vector3(sz + 0.044, plinth_h, sz + 0.044), plinth_lo, plinth_hi, false)

	# 2. Thân trụ + khe chỉ bóng đổ tối ngay dưới gờ cổ
	var shaft_y0 := 0.210
	var shaft_y1 := maxf(0.55, h - 0.175)
	var body_y1 := shaft_y1 - 0.020
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, (shaft_y0 + body_y1) * 0.5, xz.y)), Vector3(sz, body_y1 - shaft_y0, sz), lo, hi, false)
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, shaft_y1 - 0.010, xz.y)), Vector3(sz + 0.012, 0.020, sz + 0.012), lo * Color(0.56, 0.59, 0.67), hi * Color(0.68, 0.71, 0.78), true)

	# 3. Gờ đai cổ dưới đua nhẹ (bottom = true) + cổ trụ thắt âm sâu có AO bóng đổ + vành bóng sẫm dưới gầm đế mũ
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, shaft_y1 + 0.021, xz.y)), Vector3(sz + 0.052, 0.042, sz + 0.052), lo * Color(0.86, 0.88, 0.93), hi, true)
	var neck_y0 := shaft_y1 + 0.042
	var neck_y1 := maxf(neck_y0 + 0.03, h - 0.032)
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, (neck_y0 + neck_y1) * 0.5, xz.y)), Vector3(sz - 0.048, neck_y1 - neck_y0, sz - 0.048), lo * Color(0.60, 0.64, 0.72), hi * Color(0.74, 0.77, 0.84), false)
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, h - 0.021, xz.y)), Vector3(sz - 0.020, 0.022, sz - 0.020), lo * Color(0.48, 0.52, 0.60), hi * Color(0.60, 0.64, 0.72), true)

	# 4. Đế mũ trụ đua 4 phía (bottom = true) + mũ chóp vát 4 cạnh rõ khối
	b.box(post_mat_key, Transform3D(basis, Vector3(xz.x, h + 0.017, xz.y)), Vector3(sz + 0.084, 0.054, sz + 0.084), lo * Color(0.82, 0.85, 0.91), hi, true)

	var cap_y0 := h + 0.044
	var cap_y1 := h + 0.148
	var pyr_h := cap_y1 - cap_y0
	var hw0 := (sz + 0.072) * 0.5
	var hw1 := 0.030
	var c_base := Vector3(xz.x, cap_y0, xz.y)
	var c_top := Vector3(xz.x, cap_y1, xz.y)

	var b_nx_nz := c_base - x_ax * hw0 - z_ax * hw0
	var b_px_nz := c_base + x_ax * hw0 - z_ax * hw0
	var b_px_pz := c_base + x_ax * hw0 + z_ax * hw0
	var b_nx_pz := c_base - x_ax * hw0 + z_ax * hw0

	var t_nx_nz := c_top - x_ax * hw1 - z_ax * hw1
	var t_px_nz := c_top + x_ax * hw1 - z_ax * hw1
	var t_px_pz := c_top + x_ax * hw1 + z_ax * hw1
	var t_nx_pz := c_top - x_ax * hw1 + z_ax * hw1

	var dh := hw0 - hw1
	var n_pz := (z_ax * pyr_h + Vector3.UP * dh).normalized()
	var n_nz := (-z_ax * pyr_h + Vector3.UP * dh).normalized()
	var n_px := (x_ax * pyr_h + Vector3.UP * dh).normalized()
	var n_nx := (-x_ax * pyr_h + Vector3.UP * dh).normalized()
	var slope_lo := lo * Color(0.74, 0.77, 0.85)

	b.quad(post_mat_key, b_nx_pz, b_px_pz, t_px_pz, t_nx_pz, n_pz, slope_lo, hi)
	b.quad(post_mat_key, b_px_nz, b_nx_nz, t_nx_nz, t_px_nz, n_nz, slope_lo, hi)
	b.quad(post_mat_key, b_px_pz, b_px_nz, t_px_nz, t_px_pz, n_px, slope_lo, hi)
	b.quad(post_mat_key, b_nx_nz, b_nx_pz, t_nx_pz, t_nx_nz, n_nx, slope_lo, hi)
	b.quad(post_mat_key, t_nx_pz, t_px_pz, t_px_nz, t_nx_nz, Vector3.UP, hi, hi)


func _solid_pilaster_at(b: Builder, xz: Vector2, dir_xz: Vector2, wall_t: float) -> void:
	var dir_n := dir_xz.normalized()
	var z_ax := Vector3(dir_n.x, 0.0, dir_n.y)
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)

	# Chân bổ trụ rêu ẩm + thân bổ trụ vữa vàng kem + 2 dải vữa AO chuyển tiếp mềm ở nách trụ
	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 0.16, xz.y)), Vector3(wall_t + 0.17, 0.32, 0.39), WALL_MOSS_LO, WALL_MOSS_MID, false)
	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 1.015, xz.y)), Vector3(wall_t + 0.14, 1.39, 0.36), Color(0.68, 0.61, 0.45), Color(0.88, 0.81, 0.63), false)
	for s_side: float in [-1.0, 1.0]:
		var nxz := xz + dir_n * (s_side * 0.205)
		b.box("tuong_kem", Transform3D(basis, Vector3(nxz.x, 0.895, nxz.y)), Vector3(wall_t + 0.008, 1.13, 0.065), Color(0.48, 0.45, 0.35), Color(0.66, 0.61, 0.47), false)

	# Bậc chỉ cổ đầu bổ trụ + mũ bổ trụ bê tông + trụ thép hộp đứng vươn lên đỡ dàn khung sắt
	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 1.73, xz.y)), Vector3(wall_t + 0.17, 0.04, 0.39), Color(0.56, 0.52, 0.40), WALL_OCHRE_LO, true)
	b.box("xi_mang_xam", Transform3D(basis, Vector3(xz.x, 1.78, xz.y)), Vector3(wall_t + 0.20, 0.06, 0.42), COPE_OLD_LO, COPE_OLD_HI, true)
	b.box("hang_rao_sat", Transform3D(basis, Vector3(xz.x, 2.095, xz.y)), Vector3(0.065, 0.57, 0.065), IRON_DARK_LO, IRON_DARK_HI, false)
	b.box("hang_rao_sat", Transform3D(basis, Vector3(xz.x, 2.392, xz.y)), Vector3(0.085, 0.024, 0.085), IRON_DARK_LO, IRON_DARK_HI, true)


func _solid_corner_post_at(b: Builder, xz: Vector2, dir_xz: Vector2, corner_sz: float) -> void:
	var dir_n := dir_xz.normalized()
	var z_ax := Vector3(dir_n.x, 0.0, dir_n.y)
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)

	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 0.16, xz.y)), Vector3(corner_sz + 0.06, 0.32, corner_sz + 0.06), WALL_MOSS_LO, WALL_MOSS_MID, false)
	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 1.015, xz.y)), Vector3(corner_sz + 0.02, 1.39, corner_sz + 0.02), Color(0.68, 0.61, 0.45), Color(0.88, 0.81, 0.63), false)
	b.box("tuong_kem", Transform3D(basis, Vector3(xz.x, 1.73, xz.y)), Vector3(corner_sz + 0.05, 0.04, corner_sz + 0.05), Color(0.56, 0.52, 0.40), WALL_OCHRE_LO, true)
	b.box("xi_mang_xam", Transform3D(basis, Vector3(xz.x, 1.78, xz.y)), Vector3(corner_sz + 0.09, 0.06, corner_sz + 0.09), COPE_OLD_LO, COPE_OLD_HI, true)
	b.box("hang_rao_sat", Transform3D(basis, Vector3(xz.x, 2.095, xz.y)), Vector3(0.075, 0.57, 0.075), IRON_DARK_LO, IRON_DARK_HI, false)
	b.box("hang_rao_sat", Transform3D(basis, Vector3(xz.x, 2.392, xz.y)), Vector3(0.095, 0.024, 0.095), IRON_DARK_LO, IRON_DARK_HI, true)


func _add_spear_finial(b: Builder, mat_key: String, bxz: Vector2, y_base: float, x_ax: Vector3, z_ax: Vector3, seg_basis: Basis, bar_sz: float, lo: Color, hi: Color) -> void:
	var collar_sz := bar_sz * 1.38
	b.box(mat_key, Transform3D(seg_basis, Vector3(bxz.x, y_base + 0.008, bxz.y)), Vector3(collar_sz, 0.016, collar_sz), lo, hi, true)

	var y_sp0 := y_base + 0.016
	var tip_h := 0.074
	var shw := collar_sz * 0.5
	var c0 := Vector3(bxz.x, y_sp0, bxz.y)
	var p_tip := Vector3(bxz.x, y_base + 0.090, bxz.y)

	var c_nx_nz := c0 - x_ax * shw - z_ax * shw
	var c_px_nz := c0 + x_ax * shw - z_ax * shw
	var c_px_pz := c0 + x_ax * shw + z_ax * shw
	var c_nx_pz := c0 - x_ax * shw + z_ax * shw

	var n_pz := (z_ax * tip_h + Vector3.UP * shw).normalized()
	var n_nz := (-z_ax * tip_h + Vector3.UP * shw).normalized()
	var n_px := (x_ax * tip_h + Vector3.UP * shw).normalized()
	var n_nx := (-x_ax * tip_h + Vector3.UP * shw).normalized()

	b.tri(mat_key, [c_nx_pz, c_px_pz, p_tip], [n_pz, n_pz, n_pz], Builder.NO_UV, [lo, lo, hi])
	b.tri(mat_key, [c_px_nz, c_nx_nz, p_tip], [n_nz, n_nz, n_nz], Builder.NO_UV, [lo, lo, hi])
	b.tri(mat_key, [c_px_pz, c_px_nz, p_tip], [n_px, n_px, n_px], Builder.NO_UV, [lo, lo, hi])
	b.tri(mat_key, [c_nx_nz, c_nx_pz, p_tip], [n_nx, n_nx, n_nx], Builder.NO_UV, [lo, lo, hi])


func _fence_segment(
	b: Builder,
	p0: Vector2,
	p1: Vector2,
	start_post: bool,
	end_post: bool,
	solid_wall: bool = false,
	custom_curb_h: float = -1.0,
	east_open_detail: bool = false,
	start_at_wall: bool = false,
	end_at_wall: bool = false,
	steel_trim_start: float = 0.0,
	steel_trim_end: float = 0.0
) -> void:
	var delta := p1 - p0
	var total_len := delta.length()
	if total_len < 0.25:
		return
	var dir := delta / total_len
	var z_ax := Vector3(dir.x, 0.0, dir.y)
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var seg_basis := Basis(x_ax, Vector3.UP, z_ax)
	var mid_xz := (p0 + p1) * 0.5

	var steel_p0 := p0 + dir * steel_trim_start
	var steel_p1 := p1 - dir * steel_trim_end
	var steel_len := maxf(0.10, total_len - steel_trim_start - steel_trim_end)
	var steel_mid := (steel_p0 + steel_p1) * 0.5

	if solid_wall:
		# Tường xây đặc cao 1.58 u phía Đông/Đông-Bắc sau nhà xe: chân rêu ẩm đậm + thân vữa vàng nghệ + dải AO ố nước dưới gờ mũ tường
		var wall_t := fence_curb_thick
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 0.07, mid_xz.y)), Vector3(wall_t + 0.030, 0.14, total_len), WALL_MOSS_LO, WALL_MOSS_MID, false)
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 0.24, mid_xz.y)), Vector3(wall_t + 0.016, 0.20, total_len), WALL_MOSS_MID, WALL_MOSS_HI, false)
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 0.845, mid_xz.y)), Vector3(wall_t, 1.01, total_len), WALL_OCHRE_LO, WALL_OCHRE_HI, false)
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 1.385, mid_xz.y)), Vector3(wall_t + 0.008, 0.07, total_len), Color(0.68, 0.62, 0.46), Color(0.76, 0.70, 0.54), false)
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 1.445, mid_xz.y)), Vector3(wall_t + 0.014, 0.05, total_len), Color(0.50, 0.46, 0.36), Color(0.62, 0.57, 0.44), true)
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 1.495, mid_xz.y)), Vector3(wall_t + 0.04, 0.05, total_len), Color(0.54, 0.50, 0.39), WALL_OCHRE_LO, true)
		b.box("xi_mang_xam", Transform3D(seg_basis, Vector3(mid_xz.x, 1.55, mid_xz.y)), Vector3(wall_t + 0.085, 0.06, total_len), COPE_OLD_LO, COPE_OLD_HI, true)

		var solid_bays := maxi(1, roundi(total_len / 3.35))
		var solid_bay_len := total_len / float(solid_bays)
		for i: int in range(solid_bays + 1):
			if i == 0 and not start_post:
				continue
			if i == solid_bays and not end_post:
				continue
			var pxz := p0 + dir * (float(i) * solid_bay_len)
			_solid_pilaster_at(b, pxz, dir, wall_t)

		# 3 thanh giằng sắt hộp ngang dừng chuẩn tại steel_p0..steel_p1 (không đâm vào hốc gạch trụ cổng!)
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, 1.63, steel_mid.y)), Vector3(0.046, 0.042, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, 2.04, steel_mid.y)), Vector3(0.050, 0.046, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, 2.34, steel_mid.y)), Vector3(0.056, 0.052, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)

		if steel_trim_end > 0.01:
			var end_stile_xz := p1 - dir * (steel_trim_end + 0.025)
			b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(end_stile_xz.x, 1.97, end_stile_xz.y)), Vector3(0.050, 0.78, 0.050), IRON_DARK_LO, IRON_DARK_HI, false)
			for ty_a: float in [1.68, 2.28]:
				var tab_xz := p1 - dir * (steel_trim_end - 0.01)
				b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(tab_xz.x, ty_a, tab_xz.y)), Vector3(0.044, 0.036, 0.07), IRON_DARK_LO, IRON_DARK_HI, true)

		for bay: int in range(solid_bays):
			var s0 := float(bay) * solid_bay_len + 0.21
			var s1_lim := (total_len - steel_trim_end - 0.055) if (bay == solid_bays - 1 and steel_trim_end > 0.01) else (float(bay + 1) * solid_bay_len - 0.21)
			var clear := s1_lim - s0
			if clear <= 0.20:
				continue
			# Tầng dưới (1.65..2.02): song sắt hộp đứng dày bước ~0.26 u
			var spaces := maxi(1, roundi(clear / 0.26))
			var step := clear / float(spaces)
			for k: int in range(1, spaces):
				var bxz := p0 + dir * (s0 + float(k) * step)
				b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(bxz.x, 1.835, bxz.y)), Vector3(0.026, 0.37, 0.026), IRON_DARK_LO, IRON_DARK_HI, false)

			# Tầng diềm thoáng trên (2.04..2.34): dàn giằng chéo chữ V (Warren truss) kín tới sát đố khóa đầu
			var n_truss := maxi(2, roundi(clear / 0.56))
			var t_step := clear / float(n_truss)
			for tk: int in range(n_truss):
				var d_a := s0 + float(tk) * t_step
				var d_m := d_a + t_step * 0.5
				var d_b := d_a + t_step
				var xz_a := p0 + dir * d_a
				var xz_m := p0 + dir * d_m
				var xz_b := p0 + dir * d_b
				var pa := Vector3(xz_a.x, 2.055, xz_a.y)
				var pm := Vector3(xz_m.x, 2.325, xz_m.y)
				var pb := Vector3(xz_b.x, 2.055, xz_b.y)
				_beam(b, "hang_rao_sat", pa, pm, 0.028, 0.028, IRON_DARK_LO, IRON_DARK_HI, true)
				_beam(b, "hang_rao_sat", pm, pb, 0.028, 0.028, IRON_DARK_LO, IRON_DARK_HI, true)
				if tk > 0:
					b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(xz_a.x, 2.19, xz_a.y)), Vector3(0.024, 0.26, 0.024), IRON_DARK_LO, IRON_DARK_HI, false)
		return

	var n_bays := maxi(1, roundi(total_len / fence_post_step))
	var bay_len := total_len / float(n_bays)
	var ch := custom_curb_h if custom_curb_h > 0.0 else fence_curb_height
	var ct := fence_curb_thick

	if east_open_detail:
		# Đoạn rào thoáng cạnh Đông-Nam (p_east_s -> V_SE): đế AO rêu ẩm sát cỏ + khung sắt dừng sát mặt trắng trụ Nam
		var ch_e := 0.56
		b.box("tuong_kem", Transform3D(seg_basis, Vector3(mid_xz.x, 0.075, mid_xz.y)), Vector3(ct + 0.018, 0.15, total_len), Color(0.42, 0.44, 0.36), POST_OLD_LO, false)
		b.box("tuong_trang_cong", Transform3D(seg_basis, Vector3(mid_xz.x, 0.335, mid_xz.y)), Vector3(ct, 0.37, total_len), POST_OLD_LO, AO_MID, false)
		b.box("cot_trang", Transform3D(seg_basis, Vector3(mid_xz.x, 0.5425, mid_xz.y)), Vector3(ct + 0.06, 0.045, total_len), POST_OLD_LO, AO_HI, true)

		var rail_w_e := maxf(fence_bar_size * 1.35, 0.048)
		var rail_h_e := maxf(fence_bar_size * 1.05, 0.038)
		var y_lo_e := ch_e + 0.11
		var y_top_e := maxf(y_lo_e + 0.40, fence_bar_top - 0.10)
		var y_sub_e := y_top_e - 0.15
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, y_lo_e, steel_mid.y)), Vector3(rail_w_e, rail_h_e, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, y_sub_e, steel_mid.y)), Vector3(rail_w_e * 0.94, rail_h_e * 0.92, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)
		b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(steel_mid.x, y_top_e, steel_mid.y)), Vector3(rail_w_e, rail_h_e, steel_len), IRON_DARK_LO, IRON_DARK_HI, true)

		if steel_trim_start > 0.01:
			var st_stile_xz := p0 + dir * (steel_trim_start + 0.025)
			b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(st_stile_xz.x, 1.23, st_stile_xz.y)), Vector3(0.048, 1.34, 0.048), IRON_DARK_LO, IRON_DARK_HI, false)
			for ty_s: float in [y_lo_e, y_top_e]:
				var tab_s_xz := p0 + dir * (steel_trim_start - 0.01)
				b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(tab_s_xz.x, ty_s, tab_s_xz.y)), Vector3(0.042, 0.036, 0.07), IRON_DARK_LO, IRON_DARK_HI, true)

		for i: int in range(n_bays + 1):
			if i == 0 and not start_post:
				continue
			if i == n_bays and not end_post:
				continue
			var pxz := p0 + dir * (float(i) * bay_len)
			_post_at(b, pxz, dir, fence_post_size, fence_post_height, POST_OLD_LO, AO_MID)

		var y_b0_e := ch_e + 0.015
		var y_b1_e := fence_bar_top - 0.04
		var bh_e := maxf(0.20, y_b1_e - y_b0_e)
		var bym_e := (y_b0_e + y_b1_e) * 0.5
		for bay: int in range(n_bays):
			var pad0 := (steel_trim_start + 0.055) if (bay == 0 and steel_trim_start > 0.01) else (0.10 if (bay == 0 and start_at_wall) else fence_post_size * 0.5)
			var pad1 := 0.02 if (bay == n_bays - 1 and end_at_wall) else fence_post_size * 0.5
			var s0 := float(bay) * bay_len + pad0
			var s1 := float(bay + 1) * bay_len - pad1
			var clear := s1 - s0
			if clear <= 0.18:
				continue
			var spaces := maxi(1, roundi(clear / 0.24))
			var step := clear / float(spaces)
			for k: int in range(1, spaces):
				var bxz := p0 + dir * (s0 + float(k) * step)
				b.box("hang_rao_sat", Transform3D(seg_basis, Vector3(bxz.x, bym_e, bxz.y)), Vector3(fence_bar_size, bh_e, fence_bar_size), IRON_DARK_LO, IRON_DARK_HI, false)
				_add_spear_finial(b, "hang_rao_sat", bxz, y_b1_e, x_ax, z_ax, seg_basis, fence_bar_size, IRON_DARK_LO, IRON_DARK_HI)
		return

	# Mặt tiền thoáng chuẩn (Nam, Tây, Bắc): riêng đoạn rào biên phía Tây (x <= -80.0) dùng bê-tông xám cũ & song sắt xanh rêu
	var is_west_edge: bool = (p0.x <= -80.0 and p1.x <= -80.0)
	var wall_mat: String = "be_tong_rao_tay" if is_west_edge else "tuong_trang_cong"
	var cope_mat: String = "be_tong_rao_tay" if is_west_edge else "cot_trang"
	var iron_mat: String = "sat_xanh_reu_tay" if is_west_edge else "khung_thep_xam"

	b.box("bo_via_da", Transform3D(seg_basis, Vector3(mid_xz.x, 0.0175, mid_xz.y)), Vector3(ct + 0.064, 0.035, total_len), AO_LO, AO_MID, false)
	var plinth_c0: Color = Color(0.72, 0.75, 0.68) if is_west_edge else Color(0.68, 0.50, 0.36)
	var plinth_c1: Color = Color(0.86, 0.88, 0.82) if is_west_edge else Color(0.82, 0.64, 0.48)
	b.box(wall_mat, Transform3D(seg_basis, Vector3(mid_xz.x, 0.120, mid_xz.y)), Vector3(ct + 0.044, 0.170, total_len), plinth_c0, plinth_c1, false)
	var trim_c0: Color = Color(0.74, 0.75, 0.71) if is_west_edge else Color(0.62, 0.58, 0.54)
	var trim_c1: Color = Color(0.86, 0.87, 0.83) if is_west_edge else Color(0.74, 0.70, 0.66)
	b.box(wall_mat, Transform3D(seg_basis, Vector3(mid_xz.x, 0.212, mid_xz.y)), Vector3(ct + 0.018, 0.014, total_len), trim_c0, trim_c1, true)
	var wall_body_h := maxf(0.08, ch - 0.294)
	var body_c0: Color = Color(0.84, 0.85, 0.82) if is_west_edge else Color(0.78, 0.77, 0.74)
	var body_c1: Color = Color(0.98, 0.98, 0.96) if is_west_edge else AO_HI
	b.box(wall_mat, Transform3D(seg_basis, Vector3(mid_xz.x, 0.219 + wall_body_h * 0.5, mid_xz.y)), Vector3(ct, wall_body_h, total_len), body_c0, body_c1, false)
	var sh_c0: Color = Color(0.64, 0.66, 0.64) if is_west_edge else Color(0.48, 0.50, 0.56)
	var sh_c1: Color = Color(0.78, 0.80, 0.78) if is_west_edge else Color(0.62, 0.64, 0.70)
	b.box(cope_mat, Transform3D(seg_basis, Vector3(mid_xz.x, ch - 0.060, mid_xz.y)), Vector3(ct + 0.014, 0.030, total_len), sh_c0, sh_c1, false)
	var cb_c0: Color = Color(0.78, 0.80, 0.77) if is_west_edge else Color(0.68, 0.70, 0.76)
	var cb_c1: Color = Color(0.92, 0.93, 0.91) if is_west_edge else AO_MID
	b.box(cope_mat, Transform3D(seg_basis, Vector3(mid_xz.x, ch - 0.0375, mid_xz.y)), Vector3(ct + 0.050, 0.015, total_len), cb_c0, cb_c1, true)
	var cope_c0: Color = Color(0.84, 0.85, 0.82) if is_west_edge else AO_MID
	var cope_c1: Color = Color(0.98, 0.98, 0.96) if is_west_edge else AO_HI
	b.box(cope_mat, Transform3D(seg_basis, Vector3(mid_xz.x, ch - 0.005, mid_xz.y)), Vector3(ct + 0.084, 0.050, total_len), cope_c0, cope_c1, true)
	b.box(cope_mat, Transform3D(seg_basis, Vector3(mid_xz.x, ch + 0.027, mid_xz.y)), Vector3(ct + 0.032, 0.014, total_len), cope_c1, cope_c1, false)

	# Hệ song sắt: đoạn Tây dùng xanh rêu trầm ("sat_xanh_reu_tay"), các mặt khác giữ nguyên "khung_thep_xam"
	var rail_w := maxf(fence_bar_size * 1.35, 0.048)
	var rail_h := maxf(fence_bar_size * 1.05, 0.038)
	var y_rail_lo := ch + 0.11
	var y_rail_top := maxf(y_rail_lo + 0.42, fence_bar_top - 0.075)
	var y_rail_sub := y_rail_top - 0.115
	var rail_lo: Color = Color(0.84, 0.86, 0.84) if is_west_edge else Color(0.56, 0.60, 0.68)
	var rail_hi: Color = Color(0.98, 1.00, 0.97) if is_west_edge else Color(0.84, 0.88, 0.94)
	b.box(iron_mat, Transform3D(seg_basis, Vector3(steel_mid.x, y_rail_lo, steel_mid.y)), Vector3(rail_w, rail_h, steel_len), rail_lo, rail_hi, true)
	b.box(iron_mat, Transform3D(seg_basis, Vector3(steel_mid.x, y_rail_sub, steel_mid.y)), Vector3(rail_w * 0.94, rail_h * 0.92, steel_len), rail_lo, rail_hi, true)
	b.box(iron_mat, Transform3D(seg_basis, Vector3(steel_mid.x, y_rail_top, steel_mid.y)), Vector3(rail_w, rail_h, steel_len), rail_lo, rail_hi, true)

	for i: int in range(n_bays + 1):
		if i == 0 and not start_post:
			continue
		if i == n_bays and not end_post:
			continue
		var pxz := p0 + dir * (float(i) * bay_len)
		if is_west_edge:
			_post_at(b, pxz, dir, fence_post_size, fence_post_height, Color(0.82, 0.83, 0.80), Color(0.98, 0.98, 0.96), "be_tong_rao_tay", "be_tong_rao_tay")
		else:
			_post_at(b, pxz, dir, fence_post_size, fence_post_height)

	var y_bar_0 := ch + 0.030
	var y_bar_1 := fence_bar_top - 0.015
	var bar_h := maxf(0.20, y_bar_1 - y_bar_0)
	var bar_y_mid := (y_bar_0 + y_bar_1) * 0.5
	var bar_lo: Color = Color(0.86, 0.88, 0.86) if is_west_edge else Color(0.64, 0.68, 0.76)
	var bar_hi: Color = Color(0.98, 1.00, 0.97) if is_west_edge else Color(0.90, 0.93, 0.98)
	var sp_lo: Color = Color(0.88, 0.90, 0.88) if is_west_edge else Color(0.74, 0.78, 0.86)
	var sp_hi: Color = Color(0.98, 1.00, 0.97) if is_west_edge else AO_HI

	for bay: int in range(n_bays):
		var pad0 := 0.02 if (bay == 0 and start_at_wall) else fence_post_size * 0.5
		var pad1 := 0.05 if (bay == n_bays - 1 and end_at_wall) else fence_post_size * 0.5
		var s0 := float(bay) * bay_len + pad0
		var s1 := float(bay + 1) * bay_len - pad1
		var clear := s1 - s0
		if clear <= 0.18:
			continue
		var spaces := maxi(1, roundi(clear / fence_bar_step))
		var step := clear / float(spaces)
		for k: int in range(1, spaces):
			var dist := s0 + float(k) * step
			var bxz := p0 + dir * dist
			b.box(iron_mat, Transform3D(seg_basis, Vector3(bxz.x, bar_y_mid, bxz.y)), Vector3(fence_bar_size, bar_h, fence_bar_size), bar_lo, bar_hi, false)
			_add_spear_finial(b, iron_mat, bxz, y_bar_1, x_ax, z_ax, seg_basis, fence_bar_size, sp_lo, sp_hi)


func _glyph_advance_factor(base_ch: String) -> float:
	if base_ch == ",":
		return 0.44
	if base_ch == "I":
		return 0.72
	if base_ch == "-":
		return 0.74
	return 1.0


func _build_3d_text_oriented(
	b: Builder,
	tokens: Array,
	origin_center: Vector3,
	read_ax: Vector3,
	out_ax: Vector3,
	y_base: float,
	char_w: float,
	char_h: float,
	gap: float,
	space_w: float,
	depth: float,
	lo: Color = AO_MID,
	hi: Color = AO_HI
) -> void:
	if tokens.is_empty():
		return
	var r_ax := read_ax.normalized()
	var n_ax := out_ax.normalized()
	var basis := Basis(r_ax, Vector3.UP, n_ax)

	# Tính tổng chiều rộng dòng chữ (cộng bù khoảng thoáng cho chữ có móc Ư/Ơ không chạm chữ kế bên)
	var total_w := 0.0
	var prev_was_glyph := false
	for idx: int in range(tokens.size()):
		var tok: String = String(tokens[idx])
		if tok == " ":
			total_w += space_w
			prev_was_glyph = false
		else:
			var base_ch: String = tok.get_slice("_", 0) if tok.contains("_") else tok
			var horn_extra := (0.045 * char_w) if (tok.contains("_") and tok.get_slice("_", 1).contains("h")) else 0.0
			var w_i := char_w * _glyph_advance_factor(base_ch) + horn_extra
			if prev_was_glyph:
				total_w += gap
			total_w += w_i
			prev_was_glyph = true

	var cur_u := -total_w * 0.5
	prev_was_glyph = false
	for idx: int in range(tokens.size()):
		var tok: String = String(tokens[idx])
		if tok == " ":
			cur_u += space_w
			prev_was_glyph = false
			continue

		var base_ch: String = tok
		var diac_flags: String = ""
		if tok.contains("_"):
			base_ch = tok.get_slice("_", 0)
			diac_flags = tok.get_slice("_", 1)

		var factor := _glyph_advance_factor(base_ch)
		var w_glyph := char_w * factor
		var horn_extra := (0.045 * char_w) if diac_flags.contains("h") else 0.0
		if prev_was_glyph:
			cur_u += gap

		var base_strokes: Array = GLYPH_STROKES.get(base_ch, [])
		for s_i: int in range(base_strokes.size()):
			var rect: Array = base_strokes[s_i]
			var u0: float = float(rect[0])
			var v0: float = float(rect[1])
			var u1: float = float(rect[2])
			var v1: float = float(rect[3])
			var um := cur_u + (u0 + u1) * 0.5 * w_glyph
			var uw := absf(u1 - u0) * w_glyph
			var ym := y_base + (v0 + v1) * 0.5 * char_h
			var yh := absf(v1 - v0) * char_h
			if uw > 0.001 and yh > 0.001:
				var p := Vector3(origin_center.x, ym, origin_center.z) + r_ax * um
				b.box("cot_trang", Transform3D(basis, p), Vector3(uw, yh, depth), lo, hi, true)

		var has_hat := diac_flags.contains("c") or diac_flags.contains("b")
		for f_i: int in range(diac_flags.length()):
			var flag_ch: String = diac_flags.substr(f_i, 1)
			var d_strokes: Array = DIACRITIC_STROKES.get(flag_ch, [])
			var du_shift := 0.0
			var dv_shift := 0.0
			if has_hat and (flag_ch == "s" or flag_ch == "g" or flag_ch == "q" or flag_ch == "t"):
				dv_shift = 0.17
				if flag_ch == "s" or flag_ch == "q":
					du_shift = 0.14
				elif flag_ch == "g":
					du_shift = -0.10
			for ds_i: int in range(d_strokes.size()):
				var drect: Array = d_strokes[ds_i]
				var du0: float = float(drect[0]) + du_shift
				var dv0: float = float(drect[1]) + dv_shift
				var du1: float = float(drect[2]) + du_shift
				var dv1: float = float(drect[3]) + dv_shift
				var dum := cur_u + (du0 + du1) * 0.5 * w_glyph
				var duw := absf(du1 - du0) * w_glyph
				var dym := y_base + (dv0 + dv1) * 0.5 * char_h
				var dyh := absf(dv1 - dv0) * char_h
				if duw > 0.001 and dyh > 0.001:
					var dp := Vector3(origin_center.x, dym, origin_center.z) + r_ax * dum
					b.box("cot_trang", Transform3D(basis, dp), Vector3(duw, dyh, depth), lo, hi, true)

		cur_u += w_glyph + horn_extra
		prev_was_glyph = true


func _build_3d_sign_line(
	b: Builder,
	tokens: Array,
	center_x: float,
	dir_x: float,
	y_base: float,
	char_w: float,
	char_h: float,
	gap: float,
	space_w: float,
	z_min: float,
	z_max: float,
	lo: Color = AO_MID,
	hi: Color = AO_HI
) -> void:
	var z_mid := (z_min + z_max) * 0.5
	var depth := maxf(0.004, z_max - z_min)
	var read_ax := Vector3(1.0 if dir_x >= 0.0 else -1.0, 0.0, 0.0)
	var out_ax := Vector3(0.0, 0.0, 1.0 if dir_x >= 0.0 else -1.0)
	_build_3d_text_oriented(b, tokens, Vector3(center_x, y_base, z_mid), read_ax, out_ax, y_base, char_w, char_h, gap, space_w, depth, lo, hi)


func _build_south_fence_propaganda_boards(b: Builder, p_south_guard_w: Vector2) -> void:
	# 3 tấm bảng tuyên truyền an toàn giao thông & văn hóa cổng trường gắn trên 3 khoang rào Nam sát Tây Nhà bảo vệ
	var seg_len := p_south_guard_w.x - V_SW.x
	var n_bays := maxi(1, roundi(seg_len / fence_post_step))
	if n_bays < 3:
		return
	var bay_len := seg_len / float(n_bays)
	var by0 := fence_curb_height + 0.11
	var by1 := fence_bar_top - 0.22
	var y_rail_top := maxf(fence_curb_height + 0.53, fence_bar_top - 0.075)
	var y_rail_sub := y_rail_top - 0.115
	var bw := 0.040
	var basis_f := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))

	var yellow_lo := Color(0.95, 0.80, 0.18)
	var yellow_hi := Color(1.0, 0.90, 0.28)
	var green_lo := Color(0.22, 0.62, 0.44)
	var green_hi := Color(0.30, 0.74, 0.54)

	var lines_l1: Array = [
		["T", "R", "U_h", "O_hg", "N", "G", " ", "T", "H", "P", "T", " ", "T", "H", "U_hd", "C", " ", "H", "A_g", "N", "H", " ", "C", "A", "O", " ", "N", "G", "U", "Y", "E_c", "N"],
		["A", "N", " ", "T", "O", "A_g", "N", " ", "G", "I", "A", "O", " ", "T", "H", "O_c", "N", "G", " ", "H", "O_d", "C", " ", "D+", "U_h", "O_hg", "N", "G"],
		["C", "O_cq", "N", "G", " ", "T", "R", "U_h", "O_hg", "N", "G", " ", "X", "A", "N", "H", " ", "-", " ", "S", "A_d", "C", "H", " ", "-", " ", "A", "N", " ", "T", "O", "A_g", "N"],
	]
	var lines_l2: Array = [
		["C", "O_cq", "N", "G", " ", "T", "R", "U_h", "O_hg", "N", "G", " ", "A", "N", " ", "T", "O", "A_g", "N", " ", "G", "I", "A", "O", " ", "T", "H", "O_c", "N", "G"],
		["C", "H", "A_cs", "P", " ", "H", "A_g", "N", "H", " ", "L", "U", "A_cd", "T", " ", "G", "I", "A", "O", " ", "T", "H", "O_c", "N", "G"],
		["K", "H", "O_c", "N", "G", " ", "D", "U_hg", "N", "G", " ", "D+", "O_ct", " ", "X", "E", " ", "T", "R", "U_h", "O_hs", "C", " ", "C", "O_cq", "N", "G"],
	]
	var lines_l3: Array = [
		["V", "A_b", "N", " ", "H", "O_s", "A", " ", "G", "I", "A", "O", " ", "T", "H", "O_c", "N", "G", " ", "H", "O_d", "C", " ", "D+", "U_h", "O_hg", "N", "G"],
		["D+", "O_cd", "I", " ", "M", "U_t", " ", "B", "A_q", "O", " ", "H", "I", "E_cq", "M", " ", "D+", "U_s", "N", "G", " ", "Q", "U", "Y", " ", "D+", "I_d", "N", "H"],
		["A", "N", " ", "T", "O", "A_g", "N", " ", "L", "A_g", " ", "B", "A_d", "N", " ", "-", " ", "T", "A", "I", " ", "N", "A_d", "N", " ", "L", "A_g", " ", "T", "H", "U_g"],
	]

	for b_idx: int in range(3):
		var bay_i := n_bays - 1 - b_idx
		var x_left_clear := V_SW.x + float(bay_i) * bay_len + fence_post_size * 0.5
		var x_right_clear := 20.56 if b_idx == 0 else (V_SW.x + float(bay_i + 1) * bay_len - fence_post_size * 0.5)
		var bx0: float
		var bx1: float
		if b_idx == 0:
			# Bảng 1 sát Tây Nhà bảo vệ: mép phải áp gần sát vách Tây (20.50), chỉ bên trái hở 2-3 song sắt cạnh trụ (IMG_5293)
			bx0 = x_left_clear + 0.42
			bx1 = 20.50
		else:
			var mid_bay := (x_left_clear + x_right_clear) * 0.5
			var b_w := 3.24 if b_idx == 1 else 3.06
			bx0 = mid_bay - b_w * 0.5
			bx1 = mid_bay + b_w * 0.5
		var cx := (bx0 + bx1) * 0.5

		# 2 thanh sườn thép ngang sau lưng bảng + gông kẹp dưới & tai treo móc trực tiếp lên thanh ngang kép dưới y_rail_sub
		_box_mm(b, "khung_thep_xam", Vector3(bx0 + 0.06, by0 + 0.06, 35.924), Vector3(bx1 - 0.06, by0 + 0.096, 35.944), AO_LO, AO_MID, true)
		_box_mm(b, "khung_thep_xam", Vector3(bx0 + 0.06, by1 - 0.096, 35.924), Vector3(bx1 - 0.06, by1 - 0.06, 35.944), AO_LO, AO_MID, true)
		for gx_clamp: float in [bx0 + 0.36, bx1 - 0.36]:
			_box_mm(b, "khung_thep_xam", Vector3(gx_clamp - 0.024, by0 - 0.02, 35.872), Vector3(gx_clamp + 0.024, by0 + 0.04, 35.946), AO_LO, AO_MID, true)
			_box_mm(b, "khung_thep_xam", Vector3(gx_clamp - 0.024, by1 - 0.06, 35.932), Vector3(gx_clamp + 0.024, y_rail_sub + 0.024, 35.950), Color(0.56, 0.60, 0.68), AO_MID, true)
			_box_mm(b, "khung_thep_xam", Vector3(gx_clamp - 0.024, y_rail_sub - 0.022, 35.872), Vector3(gx_clamp + 0.024, y_rail_sub + 0.024, 35.932), Color(0.56, 0.60, 0.68), AO_MID, true)

		# Tấm lưng tôn phẳng + mặt bảng xanh dương + khung viền trắng 4 thanh không chồng góc
		_box_mm(b, "khung_thep_xam", Vector3(bx0, by0, 35.944), Vector3(bx1, by1, 35.960), AO_MID, AO_HI, true)
		_box_mm(b, "bang_cong_xanh", Vector3(bx0 + 0.004, by0 + 0.004, 35.960), Vector3(bx1 - 0.004, by1 - 0.004, 35.980), Color(0.62, 0.71, 0.93), Color(0.84, 0.90, 0.99), true)
		_box_mm(b, "cot_trang", Vector3(bx0, by1 - bw, 35.980), Vector3(bx1, by1, 35.990), AO_MID, AO_HI, true)
		_box_mm(b, "cot_trang", Vector3(bx0, by0, 35.980), Vector3(bx1, by0 + bw, 35.990), AO_MID, AO_HI, true)
		_box_mm(b, "cot_trang", Vector3(bx0, by0 + bw, 35.980), Vector3(bx0 + bw, by1 - bw, 35.990), AO_MID, AO_HI, false)
		_box_mm(b, "cot_trang", Vector3(bx1 - bw, by0 + bw, 35.980), Vector3(bx1, by1 - bw, 35.990), AO_MID, AO_HI, false)

		# Dải chân bảng xanh lá thông tin dưới đáy + icon điện thoại đường dây nóng chuẩn phân tầng Z
		var gx0 := bx0 + bw + 0.032
		var gx1 := bx1 - bw - 0.032
		var gy0 := by0 + bw + 0.022
		var gy1 := gy0 + 0.138
		var gym := (gy0 + gy1) * 0.5
		_box_mm(b, "cot_trang", Vector3(gx0, gy0, 35.980), Vector3(gx1, gy1, 35.987), green_lo, green_hi, true)
		b.prism("cot_trang", Transform3D(basis_f, Vector3(gx0 + 0.085, gym, 35.987)), 14, 0.048, 0.047, 0.005, AO_MID, AO_HI, true)
		b.prism("cot_trang", Transform3D(basis_f, Vector3(gx0 + 0.085, gym, 35.992)), 14, 0.034, 0.033, 0.004, green_lo, green_hi, true)
		_box_mm(b, "cot_trang", Vector3(gx0 + 0.078, gym - 0.018, 35.9965), Vector3(gx0 + 0.092, gym + 0.018, 36.001), AO_HI, AO_HI, true)
		_build_3d_sign_line(
			b,
			["A", "N", " ", "T", "O", "A_g", "N", " ", "-", " ", "V", "A_b", "N", " ", "M", "I", "N", "H", " ", "-", " ", "T", "H", "A_c", "N", " ", "T", "H", "I", "E_cd", "N"],
			cx + 0.08,
			1.0,
			gy0 + 0.036,
			0.052,
			0.062,
			0.018,
			0.055,
			35.987,
			35.994,
			AO_MID,
			AO_HI
		)

		# Huy hiệu biển báo an toàn giao thông tròn trên bảng khoang 2 & 3 (phân lớp Z rõ ràng, 0% Z-burial)
		var text_cx := cx
		if b_idx > 0:
			var sign_x := bx0 + bw + 0.21
			var sign_y := 1.275
			b.prism("cot_trang", Transform3D(basis_f, Vector3(sign_x, sign_y, 35.981)), 18, 0.142, 0.140, 0.006, AO_MID, AO_HI, true)
			var badge_col_lo := Color(0.80, 0.18, 0.16) if b_idx == 2 else Color(0.20, 0.46, 0.88)
			var badge_col_hi := Color(0.96, 0.26, 0.22) if b_idx == 2 else Color(0.34, 0.62, 0.98)
			b.prism("cot_trang", Transform3D(basis_f, Vector3(sign_x, sign_y, 35.987)), 18, 0.116, 0.114, 0.006, badge_col_lo, badge_col_hi, true)
			if b_idx == 1:
				# Mũi tên chỉ hướng đi an toàn màu trắng nổi phía trước Z = 35.9935..36.000
				_box_mm(b, "cot_trang", Vector3(sign_x - 0.016, sign_y - 0.068, 35.9935), Vector3(sign_x + 0.016, sign_y + 0.032, 36.000), AO_HI, AO_HI, true)
				_beam(b, "cot_trang", Vector3(sign_x - 0.052, sign_y + 0.006, 35.9972), Vector3(sign_x, sign_y + 0.066, 35.9972), 0.0066, 0.026, AO_HI, AO_HI, true)
				_beam(b, "cot_trang", Vector3(sign_x + 0.052, sign_y + 0.006, 35.9972), Vector3(sign_x, sign_y + 0.066, 35.9972), 0.0066, 0.026, AO_HI, AO_HI, true)
			else:
				# Biển cấm dừng đỗ vạch trắng ngang nổi phía trước Z = 35.9935..36.000
				_box_mm(b, "cot_trang", Vector3(sign_x - 0.068, sign_y - 0.018, 35.9935), Vector3(sign_x + 0.068, sign_y + 0.018, 36.000), AO_HI, AO_HI, true)
			text_cx = cx + 0.17

		var t1: Array = lines_l1[b_idx]
		var t2: Array = lines_l2[b_idx]
		var t3: Array = lines_l3[b_idx]
		var fit_k := clampf(((bx1 - bx0) - 0.16) / 2.90, 0.76, 1.0)
		_build_3d_sign_line(b, t1, text_cx, 1.0, 1.505, 0.054 * fit_k, 0.092, 0.017 * fit_k, 0.056 * fit_k, 35.980, 35.991, AO_MID, AO_HI)
		_build_3d_sign_line(b, t2, text_cx, 1.0, 1.255, 0.068 * fit_k, 0.130, 0.020 * fit_k, 0.072 * fit_k, 35.980, 35.992, yellow_lo, yellow_hi)
		_build_3d_sign_line(b, t3, text_cx, 1.0, 1.020, 0.056 * fit_k, 0.104, 0.018 * fit_k, 0.058 * fit_k, 35.980, 35.991, yellow_lo, yellow_hi)


func _build_perimeter_fence(b: Builder) -> void:
	# 5 trụ góc chính tại 5 đỉnh đa giác (V_NE & V_EBEND dùng trụ xây vữa vàng kem đồng bộ tường đặc phía Đông)
	var corner_sz := fence_post_size + 0.05
	var corner_h := fence_post_height + 0.04
	_post_at(b, V_NW, Vector2(1.0, 0.0), corner_sz, corner_h)
	_solid_corner_post_at(b, V_NE, (V_EBEND - V_NE).normalized(), corner_sz)
	_solid_corner_post_at(b, V_EBEND, (V_SE - V_EBEND).normalized(), corner_sz)
	_post_at(b, V_SE, Vector2(-1.0, 0.0), corner_sz, corner_h)
	_post_at(b, V_SW, Vector2(0.0, -1.0), corner_sz, corner_h)

	# 1. Cạnh Bắc: NW -> NE (đoạn sau nhà xe phía Bắc là tường xây đặc tối, che kín nền trời)
	var p_north_shed_w := Vector2(-11.0, V_NW.y)
	var p_north_shed_e := Vector2(V_NE.x - 0.24, V_NE.y)
	_fence_segment(b, V_NW, p_north_shed_w, false, true, false)
	var wall_z: float = V_NW.y
	var wall_x0: float = p_north_shed_w.x
	var wall_x1: float = p_north_shed_e.x
	var wall_len: float = wall_x1 - wall_x0
	if wall_len > 0.001:
		var wall_cx: float = (wall_x0 + wall_x1) * 0.5
		# Bó vỉa rêu tối sát đất
		b.box("tuong_kem", Transform3D(Basis(), Vector3(wall_cx, 0.16, wall_z)), Vector3(wall_len, 0.32, fence_curb_thick + 0.028), Color(0.15, 0.17, 0.14), Color(0.23, 0.25, 0.20), false)
		# Thân tường xây xám tối (không hứng sáng)
		b.box("xi_mang_xam", Transform3D(Basis(), Vector3(wall_cx, 1.0, wall_z)), Vector3(wall_len, 1.36, fence_curb_thick), Color(0.20, 0.21, 0.22), Color(0.32, 0.34, 0.35), false)
		# Gờ đỉnh bê tông
		b.box("xi_mang_xam", Transform3D(Basis(), Vector3(wall_cx, 1.705, wall_z)), Vector3(wall_len, 0.05, fence_curb_thick + 0.05), Color(0.18, 0.19, 0.20), Color(0.28, 0.29, 0.31), true)
		# Vách tôn tối phía trên
		b.box("gam_ton_xam", Transform3D(Basis(), Vector3(wall_cx, 2.065, wall_z)), Vector3(wall_len, 0.67, 0.06), Color(0.17, 0.19, 0.22), Color(0.27, 0.30, 0.34), false)
		# Thanh thép hộp đỉnh
		b.box("hang_rao_sat", Transform3D(Basis(), Vector3(wall_cx, 2.425, wall_z)), Vector3(wall_len, 0.05, 0.08), Color(0.16, 0.18, 0.21), Color(0.26, 0.29, 0.33), true)
		# Trụ liền ốp nổi chia nhịp tường
		var pil_x: float = wall_x0 + 0.20
		var pil_x_end: float = wall_x1 - 0.20
		while pil_x <= pil_x_end:
			b.box("xi_mang_xam", Transform3D(Basis(), Vector3(pil_x, 1.21, wall_z)), Vector3(0.26, 2.42, fence_curb_thick + 0.07), Color(0.18, 0.19, 0.20), Color(0.29, 0.31, 0.32), false)
			pil_x += 3.8

	# 2. Cạnh Đông Bắc vát xiên (tường xây đặc 1.58 u sau lưng nhà xe): NE -> E_bend
	_fence_segment(b, V_NE, V_EBEND, false, false, true)

	# 3. Cạnh Đông Nam: tường xây ăn sâu 0.24 u vào lõi trụ cổng, nhưng khung sắt dừng tại mặt trắng ngoài trụ (trim 0.105 u)
	var se_span_z := V_SE.y - V_EBEND.y
	var e_pillar_embed := 0.24
	var z_gap_n := 17.0 - e_pillar_embed
	var z_gap_s := 21.5 + e_pillar_embed
	var p_east_n := V_EBEND.lerp(V_SE, (z_gap_n - V_EBEND.y) / se_span_z)
	var p_east_s := V_EBEND.lerp(V_SE, (z_gap_s - V_EBEND.y) / se_span_z)
	_fence_segment(b, V_EBEND, p_east_n, false, false, true, -1.0, false, false, false, 0.0, 0.105)
	_fence_segment(b, p_east_s, V_SE, false, false, false, -1.0, true, true, false, 0.105, 0.0)

	# 4. Cạnh Nam: SW -> góc Tây-Nam Nhà bảo vệ (X = 20.595) có đố biên thép & 3 tai sắt chữ L neo khít vào tường Z = 35.85
	var p_south_guard_w := Vector2(20.595, 35.9)
	var p_south_gate_e := Vector2(37.30 + main_pillar_size * 0.5, 35.9)
	_fence_segment(b, V_SW, p_south_guard_w, false, false, false, -1.0, false, false, true)
	_box_mm(b, "khung_thep_xam", Vector3(20.558, fence_curb_height + 0.028, 35.876), Vector3(20.596, fence_bar_top - 0.015, 35.924), Color(0.58, 0.62, 0.70), Color(0.86, 0.90, 0.95), false)
	var y_r_lo := fence_curb_height + 0.11
	var y_r_top := maxf(y_r_lo + 0.42, fence_bar_top - 0.075)
	var y_r_sub := y_r_top - 0.115
	for yr_tie: float in [y_r_lo, y_r_sub, y_r_top]:
		_box_mm(b, "khung_thep_xam", Vector3(20.560, yr_tie - 0.019, 35.845), Vector3(20.598, yr_tie + 0.019, 35.876), Color(0.56, 0.60, 0.68), Color(0.84, 0.88, 0.94), true)

	_build_south_fence_propaganda_boards(b, p_south_guard_w)
	_fence_segment(b, p_south_gate_e, V_SE, false, false, false, -1.0, false, true, false)

	# 5. Cạnh Tây: SW -> NW (chân tường xây cao 0.85 u)
	_fence_segment(b, V_SW, V_NW, false, false, false, 0.85)


func _build_brick_pillar(
	b: Builder,
	center_xz: Vector2,
	dir_xz: Vector2,
	sz: float,
	pillar_top_y: float,
	neck_top_y: float,
	is_east_gate: bool = false
) -> void:
	var z_ax := Vector3(dir_xz.x, 0.0, dir_xz.y).normalized()
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)

	var shaft_y0: float
	if is_east_gate:
		# Cổng phụ Đông: đế đá AO + thân bệ trắng + chỉ bóng âm + gờ mũ bệ đua (chống cháy lóa trắng dưới nắng hướng Tây)
		var plinth_h := minf(0.56, pillar_top_y * 0.20)
		b.box("bo_via_da", Transform3D(basis, Vector3(center_xz.x, 0.065, center_xz.y)), Vector3(sz + 0.08, 0.13, sz + 0.08), Color(0.48, 0.50, 0.54), Color(0.66, 0.68, 0.72), false)
		var p_body_h := maxf(0.10, plinth_h - 0.188)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, 0.13 + p_body_h * 0.5, center_xz.y)), Vector3(sz + 0.06, p_body_h, sz + 0.06), Color(0.70, 0.73, 0.79), Color(0.88, 0.90, 0.94), false)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, plinth_h - 0.049, center_xz.y)), Vector3(sz + 0.068, 0.018, sz + 0.068), Color(0.50, 0.53, 0.60), Color(0.62, 0.65, 0.72), true)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, plinth_h - 0.02, center_xz.y)), Vector3(sz + 0.09, 0.04, sz + 0.09), Color(0.66, 0.69, 0.76), Color(0.94, 0.95, 0.98), true)
		shaft_y0 = plinth_h
	else:
		# Cổng chính Nam (IMG_5294 & IMG_5222): đế đá AO + bệ sơn vữa cam đất phẳng mịn (KHÔNG dùng gach_do_san lốm đốm!) + đệm trắng
		b.box("bo_via_da", Transform3D(basis, Vector3(center_xz.x, 0.0125, center_xz.y)), Vector3(sz + 0.048, 0.025, sz + 0.048), Color(0.46, 0.43, 0.41), Color(0.62, 0.58, 0.55), false)
		b.box("tuong_trang_cong", Transform3D(basis, Vector3(center_xz.x, 0.135, center_xz.y)), Vector3(sz + 0.036, 0.220, sz + 0.036), Color(0.78, 0.45, 0.30), Color(0.92, 0.55, 0.38), false)
		b.box("tuong_trang_cong", Transform3D(basis, Vector3(center_xz.x, 0.255, center_xz.y)), Vector3(sz + 0.042, 0.020, sz + 0.042), Color(0.74, 0.42, 0.28), Color(0.95, 0.60, 0.42), true)
		var apron_y0 := 0.265
		shaft_y0 = minf(0.56, pillar_top_y * 0.19)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, (apron_y0 + shaft_y0) * 0.5, center_xz.y)), Vector3(sz, shaft_y0 - apron_y0, sz), AO_MID, AO_HI, false)

	var shaft_y1 := maxf(shaft_y0 + 0.60, pillar_top_y - 0.42)
	var band_h := 0.040
	var inner_y0 := shaft_y0 + band_h
	var inner_y1 := shaft_y1 - band_h
	var inner_h := maxf(0.20, inner_y1 - inner_y0)

	# 2 đai chỉ trắng đáy hốc & đỉnh hốc phẳng khít sz × sz + nẹp bậc âm tạo bóng sâu sát mép trên & dưới lòng hốc gạch
	var trim_hi_col := Color(0.94, 0.95, 0.98) if is_east_gate else AO_HI
	var trim_lo_col := Color(0.74, 0.77, 0.83) if is_east_gate else AO_MID
	b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, shaft_y0 + band_h * 0.5, center_xz.y)), Vector3(sz, band_h, sz), trim_lo_col, trim_hi_col, false)
	b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, shaft_y1 - band_h * 0.5, center_xz.y)), Vector3(sz, band_h, sz), Color(0.68, 0.71, 0.78), trim_lo_col, true)
	b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, inner_y0 + 0.010, center_xz.y)), Vector3(sz - 0.056, 0.020, sz - 0.056), trim_lo_col, trim_hi_col, false)
	b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, inner_y1 - 0.011, center_xz.y)), Vector3(sz - 0.056, 0.022, sz - 0.056), Color(0.60, 0.64, 0.73), AO_LO, true)

	# Lõi gạch thẻ cam lùi sâu 0.065 u mỗi mặt (chống cháy lóa mặt hướng Tây) + 4 cột nẹp góc trắng bản rộng thanh thoát (~1:4)
	var core_sz := sz - 0.13
	var brick_y0 := inner_y0 + 0.020
	var brick_y1 := inner_y1 - 0.022
	var brick_lo := Color(0.68, 0.62, 0.58) if is_east_gate else Color(0.84, 0.78, 0.74)
	var brick_hi := Color(0.86, 0.81, 0.76) if is_east_gate else Color(0.95, 0.90, 0.86)
	b.box("gach_op_cam", Transform3D(basis, Vector3(center_xz.x, (brick_y0 + brick_y1) * 0.5, center_xz.y)), Vector3(core_sz, maxf(0.16, brick_y1 - brick_y0), core_sz), brick_lo, brick_hi, false)

	var pil_w := 0.215 * (sz / 0.95)
	var off := sz * 0.5 - pil_w * 0.5
	var pil_lo := Color(0.76, 0.78, 0.84) if is_east_gate else AO_MID
	var pil_hi := Color(0.94, 0.95, 0.98) if is_east_gate else AO_HI
	for sx: float in [-1.0, 1.0]:
		for sz_sign: float in [-1.0, 1.0]:
			var local_off: Vector3 = x_ax * (sx * off) + z_ax * (sz_sign * off)
			var p_mid: Vector3 = Vector3(center_xz.x, inner_y0 + inner_h * 0.5, center_xz.y) + local_off
			b.box("cot_trang", Transform3D(basis, p_mid), Vector3(pil_w, inner_h, pil_w), pil_lo, pil_hi, false)

	# Đầu trụ trắng giật cấp 3 tầng gọn sắc có gờ chỉ bóng tối tách khối
	if is_east_gate:
		var cap_e_h1 := maxf(0.08, pillar_top_y - 0.112 - shaft_y1)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, shaft_y1 + cap_e_h1 * 0.5, center_xz.y)), Vector3(sz, cap_e_h1, sz), Color(0.74, 0.77, 0.83), Color(0.90, 0.92, 0.96), false)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.103, center_xz.y)), Vector3(sz + 0.02, 0.018, sz + 0.02), Color(0.52, 0.55, 0.63), Color(0.66, 0.69, 0.76), true)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.068, center_xz.y)), Vector3(sz + 0.075, 0.052, sz + 0.075), Color(0.66, 0.69, 0.76), Color(0.94, 0.95, 0.98), true)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.021, center_xz.y)), Vector3(sz - 0.06, 0.042, sz - 0.06), Color(0.68, 0.71, 0.78), Color(0.88, 0.90, 0.95), false)
	else:
		var cap_h1 := maxf(0.10, pillar_top_y - 0.114 - shaft_y1)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, shaft_y1 + cap_h1 * 0.5, center_xz.y)), Vector3(sz, cap_h1, sz), AO_MID, AO_HI, false)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.107, center_xz.y)), Vector3(sz + 0.015, 0.014, sz + 0.015), Color(0.62, 0.65, 0.73), AO_LO, true)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.076, center_xz.y)), Vector3(sz + 0.045, 0.048, sz + 0.045), AO_MID, AO_HI, true)
		b.box("cot_trang", Transform3D(basis, Vector3(center_xz.x, pillar_top_y - 0.026, center_xz.y)), Vector3(sz - 0.08, 0.052, sz - 0.08), AO_MID, AO_HI, false)

	# Hệ cặp cổ thép hộp xanh dương đứng song song trước-sau đỡ bảng hiệu
	if neck_top_y > pillar_top_y + 0.20:
		# Cổng chính Nam: bản mã đế + 2 chân hộp thép xanh có gân biên sáng, rãnh dọc giữa & cổ bóng AO sẫm dưới bản mã đỉnh
		b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, pillar_top_y + 0.016, center_xz.y)), Vector3(0.46, 0.032, 0.42), GATE_BLUE_LO, Color(0.82, 0.88, 1.0), false)
		var leg_y0 := pillar_top_y + 0.032
		var leg_y1 := neck_top_y - 0.036
		var collar_h := 0.044
		var main_leg_h := maxf(0.08, leg_y1 - collar_h - leg_y0)
		var main_leg_ym := leg_y0 + main_leg_h * 0.5
		var full_leg_h := maxf(0.10, leg_y1 - leg_y0)
		var full_leg_ym := (leg_y0 + leg_y1) * 0.5
		for s_d: float in [-1.0, 1.0]:
			var off_d := x_ax * (s_d * 0.135)
			b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, main_leg_ym, center_xz.y) + off_d), Vector3(0.15, main_leg_h, 0.34), Color(0.48, 0.58, 0.85), Color(0.74, 0.83, 0.98), false)
			b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, leg_y1 - collar_h * 0.5, center_xz.y) + off_d), Vector3(0.156, collar_h, 0.346), Color(0.32, 0.40, 0.64), Color(0.44, 0.53, 0.78), true)
			b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, full_leg_ym, center_xz.y) + off_d), Vector3(0.160, full_leg_h - 0.01, 0.020), Color(0.32, 0.40, 0.64), Color(0.45, 0.54, 0.78), false)
			for s_w: float in [-1.0, 1.0]:
				b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, full_leg_ym, center_xz.y) + off_d + z_ax * (s_w * 0.158)), Vector3(0.165, maxf(0.06, full_leg_h - 0.02), 0.032), Color(0.80, 0.88, 1.0), Color.WHITE, false)
		b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, neck_top_y - 0.018, center_xz.y)), Vector3(0.48, 0.036, 0.42), GATE_BLUE_LO, Color(0.88, 0.94, 1.0), true)
	elif neck_top_y > pillar_top_y + 0.04:
		# Cổng phụ Đông: cặp 2 chân cổ thép hộp xanh dương đứng song song trước-sau đồng bộ Cổng chính
		b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, pillar_top_y + 0.013, center_xz.y)), Vector3(0.36, 0.026, 0.38), Color(0.34, 0.42, 0.70), Color(0.58, 0.66, 0.90), false)
		var e_y0 := pillar_top_y + 0.026
		var e_y1 := neck_top_y - 0.026
		var e_h := maxf(0.05, e_y1 - e_y0)
		var e_ym := (e_y0 + e_y1) * 0.5
		for s_ed: float in [-1.0, 1.0]:
			var e_pos := Vector3(center_xz.x, e_ym, center_xz.y) + x_ax * (s_ed * 0.105)
			b.box("bang_cong_xanh", Transform3D(basis, e_pos), Vector3(0.11, e_h, 0.26), Color(0.36, 0.45, 0.74), Color(0.62, 0.70, 0.92), false)
		b.box("bang_cong_xanh", Transform3D(basis, Vector3(center_xz.x, neck_top_y - 0.013, center_xz.y)), Vector3(0.36, 0.026, 0.40), Color(0.34, 0.42, 0.70), Color(0.64, 0.72, 0.94), true)


func _add_iron_ring(
	b: Builder,
	center: Vector3,
	x_ax: Vector3,
	z_ax: Vector3,
	r_mid: float,
	radial_t: float,
	depth_x: float,
	n_seg: int = 12,
	lo: Color = Color(0.74, 0.78, 0.86),
	hi: Color = AO_HI,
	mat_key: String = "lan_can_sat"
) -> void:
	var seg_len := 2.0 * r_mid * tan(PI / float(n_seg)) + 0.004
	for s: int in range(n_seg):
		var a := (float(s) + 0.5) * TAU / float(n_seg)
		var r_dir := (cos(a) * Vector3.UP + sin(a) * z_ax).normalized()
		var t_dir := (-sin(a) * Vector3.UP + cos(a) * z_ax).normalized()
		b.box(mat_key, Transform3D(Basis(x_ax, r_dir, t_dir), center + r_dir * r_mid), Vector3(depth_x, radial_t, seg_len), lo, hi, true)


func _build_gate_leaf(
	b: Builder,
	hinge_xz: Vector2,
	open_dir_xz: Vector2,
	leaf_len: float,
	leaf_h: float,
	with_lower_sheet: bool = true,
	east_style: bool = false,
	ground_y: float = 0.0
) -> void:
	var dir_n := open_dir_xz.normalized()
	var z_ax := Vector3(dir_n.x, 0.0, dir_n.y)
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)
	var mid_xz := hinge_xz + dir_n * (leaf_len * 0.5)

	if with_lower_sheet and east_style:
		# Cổng phụ Đông (Góc 21): vật liệu "khung_thep_xam" + "cua_xanh_xam" không lóa gương dưới nắng Tây,
		# đồng bộ băng 10 vòng tròn sắt rỗng xuống dải lưng chừng y = 0.68..0.86 u + thanh kép đỉnh & mũi giáo
		var frame_t := 0.044
		var y_bot := 0.14
		var y_ring_lo := 0.68
		var y_ring_hi := 0.86
		var y_rail_sub := leaf_h - 0.26
		var y_rail_top := leaf_h - 0.11

		var g_lo := Color(0.42, 0.47, 0.55)
		var g_mid := Color(0.56, 0.61, 0.69)
		var g_hi := Color(0.70, 0.75, 0.82)

		b.box("khung_thep_xam", Transform3D(basis, Vector3(mid_xz.x, y_bot, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), g_lo, g_hi, true)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(mid_xz.x, y_ring_lo, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), g_mid, g_hi, true)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(mid_xz.x, y_ring_hi, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), g_mid, g_hi, true)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(mid_xz.x, y_rail_sub, mid_xz.y)), Vector3(frame_t * 0.84, frame_t * 0.82, leaf_len), g_mid, g_hi, true)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(mid_xz.x, y_rail_top, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), g_mid, g_hi, true)

		var v_h := y_rail_top - y_bot + frame_t
		var v_ym := y_bot + v_h * 0.5 - frame_t * 0.5
		var p_start := hinge_xz + dir_n * (frame_t * 0.5)
		var p_center := hinge_xz + dir_n * (leaf_len * 0.5)
		var p_end := hinge_xz + dir_n * (leaf_len - frame_t * 0.5)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(p_start.x, v_ym, p_start.y)), Vector3(frame_t, v_h, frame_t), g_lo, g_hi, false)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(p_center.x, v_ym, p_center.y)), Vector3(frame_t * 0.88, v_h - frame_t * 1.8, frame_t * 0.88), g_lo, g_hi, false)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(p_end.x, v_ym, p_end.y)), Vector3(frame_t, v_h, frame_t), g_lo, g_hi, false)

		var sheet_h := y_ring_lo - y_bot - frame_t
		var sheet_ym := (y_bot + y_ring_lo) * 0.5
		var up_y0 := y_ring_hi + frame_t * 0.5
		var up_y1 := leaf_h - 0.085
		var up_h := maxf(0.15, up_y1 - up_y0)
		var up_ym := (up_y0 + up_y1) * 0.5

		for half_i: int in range(2):
			var seg_s0 := frame_t if half_i == 0 else (leaf_len * 0.5 + frame_t * 0.44)
			var seg_s1 := (leaf_len * 0.5 - frame_t * 0.44) if half_i == 0 else (leaf_len - frame_t)
			var seg_len := seg_s1 - seg_s0
			if seg_len <= 0.18:
				continue
			var seg_xz := hinge_xz + dir_n * ((seg_s0 + seg_s1) * 0.5)
			b.box("cua_xanh_xam", Transform3D(basis, Vector3(seg_xz.x, sheet_ym, seg_xz.y)), Vector3(0.020, sheet_h, seg_len), Color(0.52, 0.58, 0.66), Color(0.70, 0.76, 0.84), false)

			var m_len := maxf(0.10, seg_len - 0.14)
			var m_h := maxf(0.10, sheet_h - 0.14)
			var m_st := 0.026
			b.box("khung_thep_xam", Transform3D(basis, Vector3(seg_xz.x, sheet_ym + m_h * 0.5 - m_st * 0.5, seg_xz.y)), Vector3(0.036, m_st, m_len), g_mid, g_hi, true)
			b.box("khung_thep_xam", Transform3D(basis, Vector3(seg_xz.x, sheet_ym - m_h * 0.5 + m_st * 0.5, seg_xz.y)), Vector3(0.036, m_st, m_len), g_lo, g_mid, true)
			for s_m: float in [-1.0, 1.0]:
				var mxz := seg_xz + dir_n * (s_m * (m_len * 0.5 - m_st * 0.5))
				b.box("khung_thep_xam", Transform3D(basis, Vector3(mxz.x, sheet_ym, mxz.y)), Vector3(0.036, m_h - m_st * 2.0, m_st), g_lo, g_hi, false)

			# 5 vòng tròn sắt rỗng 12 cạnh mỗi nửa (= 10 vòng tròn/cánh) tiếp tuyến ở dải lưng chừng 0.68..0.86 u
			var n_rings := maxi(3, roundi(seg_len / 0.17))
			var ring_step := seg_len / float(n_rings)
			var ring_ym := (y_ring_lo + y_ring_hi) * 0.5
			var r_ring := minf(0.068, ring_step * 0.48)
			for ri: int in range(n_rings):
				var rxz := hinge_xz + dir_n * (seg_s0 + (float(ri) + 0.5) * ring_step)
				_add_iron_ring(b, Vector3(rxz.x, ring_ym, rxz.y), x_ax, z_ax, r_ring, 0.021, 0.028, 12, g_lo, g_hi, "khung_thep_xam")

			# Song sắt đứng tầng trên chạy từ y_ring_hi xuyên qua thanh kép đỉnh lên mũi giáo
			var n_up_bars := maxi(3, roundi(seg_len / 0.16))
			var up_step := seg_len / float(n_up_bars)
			for bi: int in range(1, n_up_bars):
				var bxz := hinge_xz + dir_n * (seg_s0 + float(bi) * up_step)
				b.box("khung_thep_xam", Transform3D(basis, Vector3(bxz.x, up_ym, bxz.y)), Vector3(0.026, up_h, 0.026), g_lo, g_hi, false)
				_add_spear_finial(b, "khung_thep_xam", bxz, up_y1, x_ax, z_ax, basis, 0.026, g_mid, g_hi)

		# Bánh xe chạm chuẩn mặt sân ground_y + chốt đứng cắm đất (cane drop-bolt) + hộp khóa & chốt ngang
		var wheel_xz := hinge_xz + dir_n * (leaf_len - 0.18)
		var wheel_y := ground_y + 0.065
		var wheel_basis := Basis(z_ax, x_ax, Vector3.UP)
		b.prism("khung_thep_xam", Transform3D(wheel_basis, Vector3(wheel_xz.x, wheel_y, wheel_xz.y) - x_ax * 0.016), 14, 0.065, 0.065, 0.032, Color(0.26, 0.28, 0.32), g_mid, true)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(wheel_xz.x, (wheel_y + y_bot) * 0.5, wheel_xz.y)), Vector3(0.052, maxf(0.04, y_bot - wheel_y + 0.02), 0.075), g_lo, g_mid, true)

		var cane_xz := hinge_xz + dir_n * (leaf_len - 0.11)
		var cane_y0 := ground_y + 0.025
		b.box("khung_thep_xam", Transform3D(basis, Vector3(cane_xz.x, (cane_y0 + 0.63) * 0.5, cane_xz.y) - x_ax * 0.028), Vector3(0.022, 0.63 - cane_y0, 0.022), IRON_DARK_LO, g_hi, false)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(cane_xz.x, 0.61, cane_xz.y) - x_ax * 0.028), Vector3(0.022, 0.022, 0.075), IRON_DARK_LO, g_hi, true)

		var lock_xz := hinge_xz + dir_n * (leaf_len - 0.085)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(lock_xz.x, 0.96, lock_xz.y)), Vector3(0.058, 0.15, 0.095), g_lo, g_hi, true)
		var bolt_xz := hinge_xz + dir_n * (leaf_len - 0.01)
		b.box("khung_thep_xam", Transform3D(basis, Vector3(bolt_xz.x, 0.96, bolt_xz.y)), Vector3(0.026, 0.026, 0.09), g_mid, AO_HI, true)
		return

	# Nhánh Cổng chính Nam (with_lower_sheet = true) & Cổng phụ đi bộ 1 cánh cạnh Nhà bảo vệ (with_lower_sheet = false)
	var frame_t := 0.044
	var y_bot := 0.12
	var y_ring_lo := 0.72 if with_lower_sheet else 0.76
	var y_ring_hi := 0.90 if with_lower_sheet else 0.94
	var y_rail_top := leaf_h - 0.14
	var y_ped_sub := leaf_h - 0.30

	var metal_lo := Color(0.68, 0.73, 0.81) if with_lower_sheet else Color(0.56, 0.61, 0.70)
	var metal_hi := AO_HI if with_lower_sheet else Color(0.86, 0.90, 0.96)

	b.box("lan_can_sat", Transform3D(basis, Vector3(mid_xz.x, y_bot, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), metal_lo, metal_hi, true)
	b.box("lan_can_sat", Transform3D(basis, Vector3(mid_xz.x, y_ring_lo, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), metal_lo, metal_hi, true)
	b.box("lan_can_sat", Transform3D(basis, Vector3(mid_xz.x, y_ring_hi, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), metal_lo, metal_hi, true)
	if not with_lower_sheet:
		b.box("lan_can_sat", Transform3D(basis, Vector3(mid_xz.x, y_ped_sub, mid_xz.y)), Vector3(frame_t * 0.84, frame_t * 0.80, leaf_len), metal_lo, metal_hi, true)
	b.box("lan_can_sat", Transform3D(basis, Vector3(mid_xz.x, y_rail_top, mid_xz.y)), Vector3(frame_t, frame_t, leaf_len), metal_lo, metal_hi, true)

	var v_h := y_rail_top - y_bot + frame_t
	var v_ym := y_bot + v_h * 0.5 - frame_t * 0.5
	var p_start := hinge_xz + dir_n * (frame_t * 0.5)
	var p_end := hinge_xz + dir_n * (leaf_len - frame_t * 0.5)
	b.box("lan_can_sat", Transform3D(basis, Vector3(p_start.x, v_ym, p_start.y)), Vector3(frame_t, v_h, frame_t), metal_lo, metal_hi, false)
	b.box("lan_can_sat", Transform3D(basis, Vector3(p_end.x, v_ym, p_end.y)), Vector3(frame_t, v_h, frame_t), metal_lo, metal_hi, false)

	var bar_span := leaf_len - frame_t * 2.0
	var sheet_h := y_ring_lo - y_bot - frame_t
	if with_lower_sheet and sheet_h > 0.05:
		# Tấm tôn phẳng mịn "vien_trang_san" (pattern = 11, 0% sọc ngang zebra!) + đố chia ô + gờ huỳnh chấn nổi + bánh xe tròn
		var sheet_ym := (y_bot + y_ring_lo) * 0.5
		b.box("vien_trang_san", Transform3D(basis, Vector3(mid_xz.x, sheet_ym, mid_xz.y)), Vector3(0.020, sheet_h, bar_span), Color(0.68, 0.73, 0.81), Color(0.82, 0.87, 0.94), false)
		var n_panels := maxi(2, roundi(bar_span / 0.84))
		var p_step := bar_span / float(n_panels)
		for pi: int in range(n_panels):
			if pi > 0:
				var pxz := hinge_xz + dir_n * (frame_t + float(pi) * p_step)
				b.box("lan_can_sat", Transform3D(basis, Vector3(pxz.x, sheet_ym, pxz.y)), Vector3(0.036, sheet_h, 0.032), Color(0.62, 0.67, 0.76), Color(0.86, 0.90, 0.96), false)
			var pan_cxz := hinge_xz + dir_n * (frame_t + (float(pi) + 0.5) * p_step)
			var pm_len := maxf(0.12, p_step - 0.13)
			var pm_h := maxf(0.12, sheet_h - 0.11)
			var pm_st := 0.024
			var pm_lo := Color(0.76, 0.81, 0.89)
			var pm_hi := Color(0.94, 0.97, 1.0)
			b.box("vien_trang_san", Transform3D(basis, Vector3(pan_cxz.x, sheet_ym + pm_h * 0.5 - pm_st * 0.5, pan_cxz.y)), Vector3(0.030, pm_st, pm_len), pm_lo, pm_hi, true)
			b.box("vien_trang_san", Transform3D(basis, Vector3(pan_cxz.x, sheet_ym - pm_h * 0.5 + pm_st * 0.5, pan_cxz.y)), Vector3(0.030, pm_st, pm_len), Color(0.60, 0.65, 0.74), pm_lo, true)
			for s_pm: float in [-1.0, 1.0]:
				var pm_xz := pan_cxz + dir_n * (s_pm * (pm_len * 0.5 - pm_st * 0.5))
				b.box("vien_trang_san", Transform3D(basis, Vector3(pm_xz.x, sheet_ym, pm_xz.y)), Vector3(0.030, pm_h - pm_st * 2.0, pm_st), pm_lo, pm_hi, false)

		var w_basis := Basis(z_ax, x_ax, Vector3.UP)
		for w_dist: float in [0.22, maxf(0.30, leaf_len - 0.18)]:
			var wxz := hinge_xz + dir_n * w_dist
			b.prism("khung_thep_xam", Transform3D(w_basis, Vector3(wxz.x, 0.056, wxz.y) - x_ax * 0.016), 14, 0.052, 0.052, 0.032, Color(0.30, 0.33, 0.38), AO_MID, true)
			b.box("lan_can_sat", Transform3D(basis, Vector3(wxz.x, 0.088, wxz.y)), Vector3(0.048, 0.064, 0.072), Color(0.58, 0.63, 0.72), AO_MID, true)

	# NGẮT song sắt đứng để KHÔNG đâm xuyên cắt nát băng vòng tròn tiếp tuyến y_ring_lo..y_ring_hi!
	var bar_pitch := 0.142
	var n_bars := maxi(3, roundi(bar_span / bar_pitch))
	var step := bar_span / float(n_bars)
	var up_y0 := y_ring_hi + frame_t * 0.5
	var up_y1 := leaf_h - 0.035
	var up_h := maxf(0.15, up_y1 - up_y0)
	var up_ym := (up_y0 + up_y1) * 0.5

	var lo_y0 := y_bot + frame_t * 0.5
	var lo_y1 := y_ring_lo - frame_t * 0.5
	var lo_h := maxf(0.10, lo_y1 - lo_y0)
	var lo_ym := (lo_y0 + lo_y1) * 0.5

	for i: int in range(1, n_bars):
		var bxz := hinge_xz + dir_n * (frame_t + float(i) * step)
		b.box("lan_can_sat", Transform3D(basis, Vector3(bxz.x, up_ym, bxz.y)), Vector3(0.025, up_h, 0.025), metal_lo, metal_hi, false)
		_add_spear_finial(b, "lan_can_sat", bxz, up_y1, x_ax, z_ax, basis, 0.025, metal_lo, metal_hi)
		if not with_lower_sheet:
			b.box("lan_can_sat", Transform3D(basis, Vector3(bxz.x, lo_ym, bxz.y)), Vector3(0.025, lo_h, 0.025), metal_lo, metal_hi, false)

	# Băng vòng tròn sắt rỗng tâm 12 cạnh lớn tiếp tuyến sát nhau (OOOOOOOOOO) suốt bar_span
	var n_rings := maxi(3, roundi(bar_span / 0.142))
	var r_step := bar_span / float(n_rings)
	var radial_t := 0.017
	var r_outer := minf(r_step * 0.50, (y_ring_hi - y_ring_lo - frame_t) * 0.50 + 0.002)
	var r_mid := maxf(0.045, r_outer - radial_t * 0.5)
	var y_ring_mid := (y_ring_lo + y_ring_hi) * 0.5
	var ring_lo := Color(0.72, 0.77, 0.85) if with_lower_sheet else metal_lo
	for ri: int in range(n_rings):
		var rc_xz := hinge_xz + dir_n * (frame_t + (float(ri) + 0.5) * r_step)
		_add_iron_ring(b, Vector3(rc_xz.x, y_ring_mid, rc_xz.y), x_ax, z_ax, r_mid, radial_t, 0.028, 12, ring_lo, metal_hi)

	# Diềm hoa sắt vòng tròn nhỏ phía trên của Cổng phụ đi bộ giữa y_ped_sub..y_rail_top (IMG_5293)
	if not with_lower_sheet:
		var top_ring_ym := (y_ped_sub + y_rail_top) * 0.5
		var top_r_mid := minf(step - 0.025, y_rail_top - y_ped_sub - frame_t) * 0.43
		if top_r_mid > 0.028:
			for bi_top: int in range(n_bars):
				var tr_xz := hinge_xz + dir_n * (frame_t + (float(bi_top) + 0.5) * step)
				_add_iron_ring(b, Vector3(tr_xz.x, top_ring_ym, tr_xz.y), x_ax, z_ax, top_r_mid, 0.014, 0.022, 10, metal_lo, metal_hi)


func _build_main_south_gate(b: Builder) -> void:
	var z_gate := 35.90
	var x_west := 29.30
	var x_east := 37.30
	var x_mid := 33.30

	var pil_top := main_pillar_height
	var y0 := maxf(pil_top + 0.25, sign_bot_y)
	var y1 := maxf(y0 + 0.50, sign_top_y)
	var y_peak := maxf(y1 + 0.68, sign_peak_y + 0.06)

	# 2 trụ cổng chính (0.95 × 0.95 u, bệ sơn cam đất mịn, hốc gạch thẻ cam có chỉ bậc âm, cặp cổ thép hộp xanh dương gân đôi)
	_build_brick_pillar(b, Vector2(x_west, z_gate), Vector2(1.0, 0.0), main_pillar_size, pil_top, y0, false)
	_build_brick_pillar(b, Vector2(x_east, z_gate), Vector2(1.0, 0.0), main_pillar_size, pil_top, y0, false)

	# Bảng hiệu cổng hình thang cân vát khỏe (~33°, dx = 0.46 u) + chóp tam giác giữa đỉnh
	var xt0 := 28.08
	var xt1 := 38.52
	var xb0 := 28.54
	var xb1 := 38.06
	var half_z := 0.24
	var z0 := z_gate - half_z
	var z1 := z_gate + half_z

	var panel_lo := Color(0.56, 0.65, 0.88)
	var panel_hi := Color(0.74, 0.81, 0.96)
	var soffit_blue := Color(0.44, 0.52, 0.74)
	var trim_lo := Color(0.80, 0.88, 1.0)
	var trim_hi := Color.WHITE

	var f_bl := Vector3(xb0, y0, z1)
	var f_br := Vector3(xb1, y0, z1)
	var f_tr := Vector3(xt1, y1, z1)
	var f_tl := Vector3(xt0, y1, z1)
	var r_bl := Vector3(xb0, y0, z0)
	var r_br := Vector3(xb1, y0, z0)
	var r_tr := Vector3(xt1, y1, z0)
	var r_tl := Vector3(xt0, y1, z0)

	b.quad("bang_cong_xanh", f_bl, f_br, f_tr, f_tl, Vector3(0.0, 0.0, 1.0), panel_lo, panel_hi)
	b.quad("bang_cong_xanh", r_br, r_bl, r_tl, r_tr, Vector3(0.0, 0.0, -1.0), panel_lo, panel_hi)
	b.quad("bang_cong_xanh", f_tl, f_tr, r_tr, r_tl, Vector3(0.0, 1.0, 0.0), panel_hi, panel_hi)
	b.quad("bang_cong_xanh", r_bl, r_br, f_br, f_bl, Vector3(0.0, -1.0, 0.0), soffit_blue, soffit_blue)
	var n_left := Vector3(-(y1 - y0), -(xb0 - xt0), 0.0).normalized()
	var n_right := Vector3(y1 - y0, -(xt1 - xb1), 0.0).normalized()
	b.quad("bang_cong_xanh", r_bl, f_bl, f_tl, r_tl, n_left, panel_lo, panel_hi)
	b.quad("bang_cong_xanh", f_br, r_br, r_tr, f_tr, n_right, panel_lo, panel_hi)

	var ped_half_w := 1.66
	var ped_x0 := x_mid - ped_half_w
	var ped_x1 := x_mid + ped_half_w

	var pf_l := Vector3(ped_x0, y1, z1)
	var pf_r := Vector3(ped_x1, y1, z1)
	var pf_t := Vector3(x_mid, y_peak, z1)
	var pr_l := Vector3(ped_x0, y1, z0)
	var pr_r := Vector3(ped_x1, y1, z0)
	var pr_t := Vector3(x_mid, y_peak, z0)

	var n_front := Vector3(0.0, 0.0, 1.0)
	var n_back := Vector3(0.0, 0.0, -1.0)
	b.tri("bang_cong_xanh", [pf_l, pf_r, pf_t], [n_front, n_front, n_front], Builder.NO_UV, [panel_lo, panel_lo, panel_hi])
	b.tri("bang_cong_xanh", [pr_r, pr_l, pr_t], [n_back, n_back, n_back], Builder.NO_UV, [panel_lo, panel_lo, panel_hi])
	var ped_dy := y_peak - y1
	var ped_dx := x_mid - ped_x0
	var n_ped_l := Vector3(-ped_dy, ped_dx, 0.0).normalized()
	var n_ped_r := Vector3(ped_dy, ped_dx, 0.0).normalized()
	b.quad("bang_cong_xanh", pr_l, pf_l, pf_t, pr_t, n_ped_l, panel_lo, panel_hi)
	b.quad("bang_cong_xanh", pf_r, pr_r, pr_t, pf_t, n_ped_r, panel_lo, panel_hi)

	# Hệ gờ nẹp hộp nổi nhô 0.055 u (thu đầu ngoài hộp ngang 0.024 u không thò tai vuông cắt thanh nẹp xiên!)
	var trim_z0 := z0 - 0.055
	var trim_z1 := z1 + 0.055
	var trim_w := trim_z1 - trim_z0
	_box_mm(b, "khung_thep_xam", Vector3(xb0 + 0.01, y0 - 0.036, z0 - 0.02), Vector3(xb1 - 0.01, y0 - 0.008, z1 + 0.02), AO_LO, AO_MID, true)
	_box_mm(b, "bang_cong_xanh", Vector3(xb0 - 0.01, y0 - 0.008, trim_z0), Vector3(xb1 + 0.01, y0 + 0.048, trim_z1), trim_lo, trim_hi, true)
	_beam(b, "bang_cong_xanh", Vector3(xb0, y0 - 0.004, z_gate), Vector3(xt0, y1 + 0.018, z_gate), trim_w, 0.054, trim_lo, trim_hi, true)
	_beam(b, "bang_cong_xanh", Vector3(xb1, y0 - 0.004, z_gate), Vector3(xt1, y1 + 0.018, z_gate), trim_w, 0.054, trim_lo, trim_hi, true)
	_box_mm(b, "bang_cong_xanh", Vector3(xt0 + 0.024, y1 - 0.042, trim_z0), Vector3(ped_x0 + 0.02, y1 + 0.026, trim_z1), trim_lo, trim_hi, true)
	_box_mm(b, "bang_cong_xanh", Vector3(ped_x1 - 0.02, y1 - 0.042, trim_z0), Vector3(xt1 - 0.024, y1 + 0.026, trim_z1), trim_lo, trim_hi, true)
	_box_mm(b, "bang_cong_xanh", Vector3(ped_x0 + 0.02, y1 - 0.026, z0 - 0.032), Vector3(ped_x1 - 0.02, y1 + 0.014, z1 + 0.032), trim_lo, trim_hi, true)
	_beam(b, "bang_cong_xanh", Vector3(ped_x0 - 0.03, y1 + 0.008, z_gate), Vector3(x_mid, y_peak + 0.026, z_gate), trim_w + 0.03, 0.056, trim_lo, trim_hi, true)
	_beam(b, "bang_cong_xanh", Vector3(ped_x1 + 0.03, y1 + 0.008, z_gate), Vector3(x_mid, y_peak + 0.026, z_gate), trim_w + 0.03, 0.056, trim_lo, trim_hi, true)

	# Dải bóng đổ AO dưới gầm diềm + đường chỉ viền mảnh khép kín cả khung hình thang lẫn 3 cạnh chóp tam giác ở cả 2 mặt
	var pin_lo := Color(0.74, 0.85, 1.0)
	var pin_hi := Color(0.92, 0.97, 1.0)
	var sh_lo := Color(0.32, 0.40, 0.64)
	var sh_hi := Color(0.46, 0.55, 0.78)
	for face_s: float in [1.0, -1.0]:
		var z_pin := (z1 + 0.008) if face_s > 0.0 else (z0 - 0.008)
		var z_p0 := z1 if face_s > 0.0 else (z0 - 0.016)
		var z_p1 := (z1 + 0.016) if face_s > 0.0 else z0
		var z_sh0 := z1 if face_s > 0.0 else (z0 - 0.004)
		var z_sh1 := (z1 + 0.004) if face_s > 0.0 else z0
		var z_sh_m := (z_sh0 + z_sh1) * 0.5

		_box_mm(b, "bang_cong_xanh", Vector3(xt0 + 0.05, y1 - 0.070, z_sh0), Vector3(ped_x0 + 0.01, y1 - 0.042, z_sh1), sh_lo, sh_hi, false)
		_box_mm(b, "bang_cong_xanh", Vector3(ped_x1 - 0.01, y1 - 0.070, z_sh0), Vector3(xt1 - 0.05, y1 - 0.042, z_sh1), sh_lo, sh_hi, false)
		_beam(b, "bang_cong_xanh", Vector3(ped_x0 + 0.05, y1, z_sh_m), Vector3(x_mid, y_peak - 0.025, z_sh_m), 0.004, 0.028, sh_lo, sh_hi, false)
		_beam(b, "bang_cong_xanh", Vector3(ped_x1 - 0.05, y1, z_sh_m), Vector3(x_mid, y_peak - 0.025, z_sh_m), 0.004, 0.028, sh_lo, sh_hi, false)

		_box_mm(b, "cot_trang", Vector3(xb0 + 0.06, y0 + 0.058, z_p0), Vector3(xb1 - 0.06, y0 + 0.074, z_p1), pin_lo, pin_hi, true)
		_box_mm(b, "cot_trang", Vector3(xt0 + 0.09, y1 - 0.086, z_p0), Vector3(xt1 - 0.09, y1 - 0.070, z_p1), pin_lo, pin_hi, true)
		_beam(b, "cot_trang", Vector3(xb0 + 0.058, y0 + 0.066, z_pin), Vector3(xt0 + 0.088, y1 - 0.078, z_pin), 0.016, 0.016, pin_lo, pin_hi, true)
		_beam(b, "cot_trang", Vector3(xb1 - 0.058, y0 + 0.066, z_pin), Vector3(xt1 - 0.088, y1 - 0.078, z_pin), 0.016, 0.016, pin_lo, pin_hi, true)

		# Khép kín 3 cạnh tam giác chỉ viền mảnh trong lòng chóp
		_box_mm(b, "cot_trang", Vector3(ped_x0 + 0.17, y1 + 0.024, z_p0), Vector3(ped_x1 - 0.17, y1 + 0.038, z_p1), pin_lo, pin_hi, true)
		_beam(b, "cot_trang", Vector3(ped_x0 + 0.17, y1 + 0.031, z_pin), Vector3(x_mid, y_peak - 0.052, z_pin), 0.016, 0.015, pin_lo, pin_hi, true)
		_beam(b, "cot_trang", Vector3(ped_x1 - 0.17, y1 + 0.031, z_pin), Vector3(x_mid, y_peak - 0.052, z_pin), 0.016, 0.015, pin_lo, pin_hi, true)

	# Chữ khối 3D tiếng Việt có độ chuyển AO thành bên sắc nét trên cả mặt Nam & mặt Bắc
	var sign_txt_lo := Color(0.74, 0.80, 0.92)
	_build_3d_sign_line(
		b,
		["T", "R", "U_h", "O_hg", "N", "G", " ", "T", "H", "P", "T", " ", "T", "H", "U_hd", "C", " ", "H", "A_g", "N", "H", " ", "C", "A", "O", " ", "N", "G", "U", "Y", "E_c", "N"],
		x_mid,
		1.0,
		y0 + 0.185,
		0.20,
		0.285,
		0.060,
		0.20,
		z1 - 0.002,
		z1 + 0.030,
		sign_txt_lo,
		AO_HI
	)
	_build_3d_sign_line(
		b,
		["H", "O_d", "C", ",", " ", "H", "O_d", "C", " ", "N", "U_ht", "A", ",", " ", "H", "O_d", "C", " ", "M", "A_t", "I"],
		x_mid,
		-1.0,
		y0 + 0.195,
		0.22,
		0.28,
		0.075,
		0.26,
		z0 - 0.030,
		z0 + 0.002,
		sign_txt_lo,
		AO_HI
	)

	# Huy hiệu trường 5 vòng đồng tâm (Lớp 4 xanh lam đậm vừa nổi bật 100% biểu tượng đỉnh núi trắng, sách mở & ngọn đuốc!)
	var emblem_y := y1 + ped_dy * 0.43
	var basis_f := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, -1.0, 0.0))
	var basis_b := Basis(Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, -1.0, 0.0))

	for face_s: float in [1.0, -1.0]:
		var z_f := z1 if face_s > 0.0 else z0
		var b_em := basis_f if face_s > 0.0 else basis_b
		var n_em := Vector3(0.0, 0.0, face_s)
		b.prism("cot_trang", Transform3D(b_em, Vector3(x_mid, emblem_y, z_f + face_s * 0.004)), 24, 0.265, 0.260, 0.012, AO_MID, AO_HI, true)
		b.prism("bang_cong_xanh", Transform3D(b_em, Vector3(x_mid, emblem_y, z_f + face_s * 0.009)), 24, 0.238, 0.235, 0.015, Color(0.36, 0.46, 0.76), Color(0.52, 0.63, 0.88), true)
		var z_t0 := minf(z_f + face_s * 0.020, z_f + face_s * 0.028)
		var z_t1 := maxf(z_f + face_s * 0.020, z_f + face_s * 0.028)
		for ti: int in range(9):
			var deg := lerpf(25.0, 155.0, float(ti) / 8.0)
			var rad := deg_to_rad(deg)
			var tx := x_mid - cos(rad) * 0.206 * face_s
			var ty := emblem_y + sin(rad) * 0.206
			_box_mm(b, "cot_trang", Vector3(tx - 0.009, ty - 0.011, z_t0), Vector3(tx + 0.009, ty + 0.011, z_t1), AO_MID, AO_HI, true)
		for bi_arc: int in range(5):
			var deg_b := lerpf(-130.0, -50.0, float(bi_arc) / 4.0)
			var rad_b := deg_to_rad(deg_b)
			var tbx := x_mid - cos(rad_b) * 0.206 * face_s
			var tby := emblem_y + sin(rad_b) * 0.206
			_box_mm(b, "cot_trang", Vector3(tbx - 0.011, tby - 0.008, z_t0), Vector3(tbx + 0.011, tby + 0.008, z_t1), AO_MID, AO_HI, true)
		b.prism("cot_trang", Transform3D(b_em, Vector3(x_mid, emblem_y, z_f + face_s * 0.014)), 20, 0.175, 0.172, 0.016, AO_HI, AO_HI, true)
		b.prism("bang_cong_xanh", Transform3D(b_em, Vector3(x_mid, emblem_y, z_f + face_s * 0.020)), 20, 0.154, 0.151, 0.018, Color(0.34, 0.52, 0.84), Color(0.48, 0.66, 0.94), true)

		# Biểu tượng đỉnh núi Cao Nguyên trắng nổi + 2 cánh sách mở chữ V + ngọn đuốc nhỏ (nằm hẳn trước Lớp 4: 0.039..0.048)
		var zm_out := z_f + face_s * 0.048
		var zm_in := z_f + face_s * 0.0385
		var zm_mid := (zm_in + zm_out) * 0.5
		var m_l := Vector3(x_mid - 0.086 * face_s, emblem_y - 0.024, zm_out)
		var m_r := Vector3(x_mid + 0.086 * face_s, emblem_y - 0.024, zm_out)
		var m_t := Vector3(x_mid, emblem_y + 0.086, zm_out)
		b.tri("cot_trang", [m_l, m_r, m_t], [n_em, n_em, n_em], Builder.NO_UV, [AO_MID, AO_MID, AO_HI])
		_beam(b, "cot_trang", Vector3(x_mid - 0.086, emblem_y - 0.024, zm_mid), Vector3(x_mid, emblem_y + 0.086, zm_mid), 0.0095, 0.018, AO_MID, AO_HI, true)
		_beam(b, "cot_trang", Vector3(x_mid + 0.086, emblem_y - 0.024, zm_mid), Vector3(x_mid, emblem_y + 0.086, zm_mid), 0.0095, 0.018, AO_MID, AO_HI, true)
		_beam(b, "cot_trang", Vector3(x_mid - 0.084, emblem_y - 0.044, zm_mid), Vector3(x_mid, emblem_y - 0.072, zm_mid), 0.010, 0.018, AO_MID, AO_HI, true)
		_beam(b, "cot_trang", Vector3(x_mid + 0.084, emblem_y - 0.044, zm_mid), Vector3(x_mid, emblem_y - 0.072, zm_mid), 0.010, 0.018, AO_MID, AO_HI, true)
		var z_s0 := minf(zm_in, zm_out + face_s * 0.002)
		var z_s1 := maxf(zm_in, zm_out + face_s * 0.002)
		_box_mm(b, "cot_trang", Vector3(x_mid - 0.012, emblem_y + 0.092, z_s0), Vector3(x_mid + 0.012, emblem_y + 0.128, z_s1), AO_HI, AO_HI, true)

	# Đố thép dẫn hướng/bản lề khóa kín khe 5cm ở mặt trong 2 trụ chính + thanh ray sắt trượt nền
	var pil_in_w := x_west + main_pillar_size * 0.5
	var pil_in_e := x_east - main_pillar_size * 0.5
	_box_mm(b, "khung_thep_xam", Vector3(pil_in_w, 0.0, z_gate - 0.12), Vector3(pil_in_w + 0.046, 1.84, z_gate - 0.04), Color(0.50, 0.54, 0.62), AO_MID, false)
	_box_mm(b, "khung_thep_xam", Vector3(pil_in_e - 0.046, 0.0, z_gate - 0.12), Vector3(pil_in_e, 1.84, z_gate - 0.04), Color(0.50, 0.54, 0.62), AO_MID, false)
	for gy_b: float in [0.26, 1.68]:
		_box_mm(b, "khung_thep_xam", Vector3(pil_in_w, gy_b - 0.02, z_gate - 0.13), Vector3(pil_in_w + 0.058, gy_b + 0.02, z_gate - 0.03), Color(0.46, 0.50, 0.58), AO_MID, true)
		_box_mm(b, "khung_thep_xam", Vector3(pil_in_e - 0.058, gy_b - 0.02, z_gate - 0.13), Vector3(pil_in_e, gy_b + 0.02, z_gate - 0.03), Color(0.46, 0.50, 0.58), AO_MID, true)

	var inner_w := pil_in_w + 0.05
	var inner_e := pil_in_e - 0.05
	var leaf_w := (inner_e - inner_w) * 0.5 - 0.02
	_box_mm(b, "khung_thep_xam", Vector3(inner_w - 0.04, 0.0, z_gate - 0.105), Vector3(inner_e + 0.04, 0.015, z_gate - 0.055), Color(0.42, 0.45, 0.52), AO_MID, false)

	_build_gate_leaf(b, Vector2(inner_w, z_gate - main_pillar_size * 0.5 + 0.12), Vector2(0.0, -1.0), leaf_w, 1.90, true, false)
	_build_gate_leaf(b, Vector2(inner_e, z_gate - 0.08), Vector2(-1.0, 0.0), leaf_w, 1.90, true, false)

	# Khung giá đỡ bánh xe chống lật nằm hoàn toàn phía Bắc sau lưng cánh cổng phải (0% đâm lộ/z-fighting mặt trước tấm tôn!)
	var cg_x0 := inner_e - 0.82
	var cg_x1 := inner_e - 0.08
	var cg_z0 := z_gate - 0.54
	var cg_z_back := (z_gate - 0.08) - 0.028
	var cg_t := 0.034
	var cg_lo := Color(0.62, 0.67, 0.76)
	for cx_p: float in [cg_x0, cg_x1]:
		_box_mm(b, "khung_thep_xam", Vector3(cx_p - cg_t * 0.5, 0.08, cg_z0 - cg_t * 0.5), Vector3(cx_p + cg_t * 0.5, 0.68, cg_z0 + cg_t * 0.5), cg_lo, AO_HI, false)
	for cy_p: float in [0.12, 0.66]:
		_box_mm(b, "khung_thep_xam", Vector3(cg_x0 + cg_t * 0.5, cy_p - cg_t * 0.5, cg_z0 - cg_t * 0.5), Vector3(cg_x1 - cg_t * 0.5, cy_p + cg_t * 0.5, cg_z0 + cg_t * 0.5), cg_lo, AO_HI, true)
		_box_mm(b, "khung_thep_xam", Vector3(cg_x0 - cg_t * 0.5, cy_p - cg_t * 0.5, cg_z0 + cg_t * 0.5), Vector3(cg_x0 + cg_t * 0.5, cy_p + cg_t * 0.5, cg_z_back), cg_lo, AO_HI, true)
		_box_mm(b, "khung_thep_xam", Vector3(cg_x1 - cg_t * 0.5, cy_p - cg_t * 0.5, cg_z0 + cg_t * 0.5), Vector3(cg_x1 + cg_t * 0.5, cy_p + cg_t * 0.5, cg_z_back), cg_lo, AO_HI, true)

	# Cổng Phụ Đi Bộ: 1 cánh cổng sắt liền mạch duy nhất đúng thực tế IMG_5294 & IMG_5222 + hộp ổ khóa
	var ped_w_x := 26.64
	var plinth_w_x := x_west - main_pillar_size * 0.5
	var ped_e_x := plinth_w_x - 0.04
	var ped_z := 35.72
	_box_mm(b, "khung_thep_xam", Vector3(26.60, 0.055, ped_z - 0.035), Vector3(ped_w_x, 1.86, ped_z + 0.035), Color(0.54, 0.58, 0.66), AO_MID, false)
	_box_mm(b, "khung_thep_xam", Vector3(ped_e_x, 0.265, ped_z - 0.035), Vector3(plinth_w_x, 1.86, ped_z + 0.035), Color(0.54, 0.58, 0.66), AO_MID, false)
	_box_mm(b, "khung_thep_xam", Vector3(ped_e_x, 0.0, ped_z - 0.035), Vector3(plinth_w_x - 0.022, 0.265, ped_z + 0.035), Color(0.46, 0.50, 0.58), AO_MID, false)
	var ped_span := ped_e_x - ped_w_x
	if ped_span > 0.40:
		_build_gate_leaf(b, Vector2(ped_w_x, ped_z), Vector2(1.0, 0.0), ped_span - 0.012, 1.85, false, false)
		_box_mm(b, "khung_thep_xam", Vector3(ped_e_x - 0.075, 0.94, ped_z - 0.028), Vector3(ped_e_x - 0.010, 1.08, ped_z + 0.028), Color(0.48, 0.52, 0.60), Color(0.84, 0.88, 0.94), true)


func _add_window_x(b: Builder, z0: float, z1: float, y0: float, y1: float, x_wall: float, face_sign: float) -> void:
	var x_glass := x_wall - face_sign * 0.04
	var x_min := minf(x_glass, x_wall + face_sign * 0.025)
	var x_max := maxf(x_glass, x_wall + face_sign * 0.025)
	_box_mm(b, "kinh_cua", Vector3(x_glass - 0.02, y0 + 0.045, z0 + 0.045), Vector3(x_glass + 0.02, y1 - 0.045, z1 - 0.045), Color(0.24, 0.28, 0.36), Color(0.42, 0.48, 0.58), false)
	var ft := 0.05
	_box_mm(b, "cot_trang", Vector3(x_min - 0.015, y0 - 0.025, z0 - 0.02), Vector3(x_max + 0.015, y0 + ft, z1 + 0.02), AO_MID, AO_HI, true)
	_box_mm(b, "cot_trang", Vector3(x_min - 0.015, y1 - ft, z0 - 0.02), Vector3(x_max + 0.015, y1 + 0.02, z1 + 0.02), AO_MID, AO_HI, true)
	_box_mm(b, "cot_trang", Vector3(x_min, y0, z0), Vector3(x_max, y1, z0 + ft), AO_MID, AO_HI, false)
	_box_mm(b, "cot_trang", Vector3(x_min, y0, z1 - ft), Vector3(x_max, y1, z1), AO_MID, AO_HI, false)
	var z_a := lerpf(z0, z1, 0.34)
	var z_b := lerpf(z0, z1, 0.67)
	var ym := y0 + (y1 - y0) * 0.45
	_box_mm(b, "cot_trang", Vector3(x_min, y0, z_a - 0.02), Vector3(x_max, y1, z_a + 0.02), AO_MID, AO_HI, false)
	_box_mm(b, "cot_trang", Vector3(x_min, y0, z_b - 0.02), Vector3(x_max, y1, z_b + 0.02), AO_MID, AO_HI, false)
	_box_mm(b, "cot_trang", Vector3(x_min, ym - 0.022, z0), Vector3(x_max, ym + 0.022, z1), AO_MID, AO_HI, true)


func _build_guardhouse(b: Builder) -> void:
	# Nhà Bảo Vệ vòm mái tam giác chữ A mở ~53° (đỉnh 3.68 u, k = 1.34) + gạch thẻ cam mịn mạch âm "gach_the_nha_bv"
	# Footprint tường chính: X in [+20.60 .. +26.60], Z in [+32.15 .. +35.85], wh = 2.62 u
	var x0 := 20.60
	var x1 := 26.60
	var x_mid := 23.60
	var z0 := 32.15
	var z1 := 35.85
	var t := 0.14
	var wh := guard_wall_height

	# Chuẩn hóa góc mở vòm chữ A ~53° sát thực tế IMG_5293 & IMG_5296 (chừa chân tường trắng 2 bên ~0.254m)
	var y_peak_out := 3.68 if absf(guard_spire_peak_y - 3.86) < 0.01 else maxf(3.45, guard_spire_peak_y)
	var k_slope := 1.34
	var w_leg := 0.36
	var y_peak_in := y_peak_out - k_slope * w_leg

	# 1. Thềm nền bê tông mở rộng ra Z = 36.26 + bó vỉa mặt Bắc + chân tường sơn cam đất cao khớp 0.20u + lõi tối lùi Z = 35.48
	_box_mm(b, "xi_mang_xam", Vector3(20.46, 0.0, 31.65), Vector3(26.74, 0.055, 36.26), AO_LO, AO_MID, false)
	_box_mm(b, "bo_via_da", Vector3(20.56, 0.055, 32.11), Vector3(26.64, 0.12, 32.35), AO_LO, AO_MID, false)
	_box_mm(b, "tuong_trang_cong", Vector3(20.585, 0.055, 32.13), Vector3(20.74, 0.20, 35.865), TERRA_LO, TERRA_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(26.46, 0.055, 32.13), Vector3(26.615, 0.20, 35.865), TERRA_LO, TERRA_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(20.74, 0.055, 35.71), Vector3(21.02, 0.20, 35.865), TERRA_LO, TERRA_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(26.18, 0.055, 35.71), Vector3(26.46, 0.20, 35.865), TERRA_LO, TERRA_HI, false)
	_box_mm(b, "khung_thep_xam", Vector3(x0 + t + 0.04, 0.12, z0 + t + 0.08), Vector3(x1 - t - 0.04, wh - 0.06, 35.48), Color(0.11, 0.13, 0.17), Color(0.20, 0.23, 0.28), false)

	# 2. Mặt Bắc quay vào sân (z0 = 32.15): giữ nguyên 100% cửa đi xanh xám [21.35..22.20], ghế đá [22.45..23.58], vách kính [23.85..25.85]
	var nx0 := x0 + t
	var nx1 := x1 - t
	_box_mm(b, "tuong_trang_cong", Vector3(nx0, 0.12, z0), Vector3(21.35, wh, z0 + t), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(21.35, 2.05, z0), Vector3(22.20, wh, z0 + t), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(22.20, 0.12, z0), Vector3(23.85, wh, z0 + t), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(23.85, 2.15, z0), Vector3(25.85, wh, z0 + t), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(25.85, 0.12, z0), Vector3(nx1, wh, z0 + t), AO_MID, AO_HI, false)

	var gw0 := 23.85
	var gw1 := 25.85
	var gy0 := 0.12
	var gy1 := 2.15
	var fw := 0.055
	var frame_lo := Color(0.60, 0.66, 0.72)
	var frame_hi := Color(0.80, 0.85, 0.90)
	var mull_lo := Color(0.50, 0.56, 0.62)
	var mull_hi := Color(0.70, 0.76, 0.82)
	_box_mm(b, "cua_xanh_xam", Vector3(gw0 + 0.02, gy0 + 0.02, z0 + 0.060), Vector3(gw1 - 0.02, gy1 - 0.02, z0 + 0.11), Color(0.70, 0.76, 0.82), Color(0.86, 0.90, 0.94), false)
	_box_mm(b, "kinh_cua", Vector3(gw0 + fw, gy0 + fw, z0 + 0.02), Vector3(gw1 - fw, gy1 - fw, z0 + 0.054), Color(0.56, 0.64, 0.76), Color(0.76, 0.84, 0.92), false)
	_box_mm(b, "cua_xanh_xam", Vector3(gw0, gy0, z0 - 0.015), Vector3(gw0 + fw, gy1, z0 + 0.10), frame_lo, frame_hi, false)
	_box_mm(b, "cua_xanh_xam", Vector3(gw1 - fw, gy0, z0 - 0.015), Vector3(gw1, gy1, z0 + 0.10), frame_lo, frame_hi, false)
	_box_mm(b, "cua_xanh_xam", Vector3(gw0 + fw, gy0, z0 - 0.015), Vector3(gw1 - fw, gy0 + fw, z0 + 0.10), frame_lo, frame_hi, true)
	_box_mm(b, "cua_xanh_xam", Vector3(gw0 + fw, gy1 - fw, z0 - 0.015), Vector3(gw1 - fw, gy1, z0 + 0.10), frame_lo, frame_hi, true)
	var span_gx := (gw1 - fw) - (gw0 + fw)
	var span_gy := (gy1 - fw) - (gy0 + fw)
	for i: int in range(1, 3):
		var mx := gw0 + fw + span_gx * (float(i) / 3.0)
		_box_mm(b, "cua_xanh_xam", Vector3(mx - 0.022, gy0 + fw, z0 - 0.012), Vector3(mx + 0.022, gy1 - fw, z0 + 0.09), mull_lo, mull_hi, false)
	var my := gy0 + fw + span_gy * 0.52
	_box_mm(b, "cua_xanh_xam", Vector3(gw0 + fw, my - 0.022, z0 - 0.012), Vector3(gw1 - fw, my + 0.022, z0 + 0.09), mull_lo, mull_hi, true)

	var dw0 := 21.35
	var dw1 := 22.20
	var dy0 := 0.12
	var dy1 := 2.05
	var door_lo := Color(0.46, 0.52, 0.60)
	var door_hi := Color(0.64, 0.70, 0.78)
	_box_mm(b, "cua_xanh_xam", Vector3(dw0, dy0, z0 + 0.015), Vector3(dw1, dy1, z0 + 0.09), door_lo, door_hi, false)
	_box_mm(b, "cua_xanh_xam", Vector3(dw0, dy0, z0 - 0.012), Vector3(dw0 + 0.055, dy1, z0 + 0.09), frame_lo, frame_hi, false)
	_box_mm(b, "cua_xanh_xam", Vector3(dw1 - 0.055, dy0, z0 - 0.012), Vector3(dw1, dy1, z0 + 0.09), frame_lo, frame_hi, false)
	_box_mm(b, "cua_xanh_xam", Vector3(dw0 + 0.055, dy1 - 0.055, z0 - 0.012), Vector3(dw1 - 0.055, dy1, z0 + 0.09), frame_lo, frame_hi, true)
	_box_mm(b, "kinh_cua", Vector3(dw0 + 0.10, 1.15, z0 - 0.002), Vector3(dw1 - 0.10, dy1 - 0.10, z0 + 0.05), Color(0.42, 0.48, 0.58), Color(0.64, 0.70, 0.80), false)
	_box_mm(b, "lan_can_sat", Vector3(dw1 - 0.13, 0.96, z0 - 0.025), Vector3(dw1 - 0.09, 1.10, z0 + 0.01), AO_MID, AO_HI, false)
	_box_mm(b, "bac_tam_cap", Vector3(dw0 - 0.08, 0.055, 31.78), Vector3(dw1 + 0.08, 0.12, z0), AO_LO, AO_MID, false)

	var sw0 := 22.45
	var sw1 := 23.58
	var sz0_b := 31.68
	var sz1_b := 32.10
	_box_mm(b, "bac_tam_cap", Vector3(sw0, 0.42, sz0_b), Vector3(sw1, 0.48, sz1_b), AO_MID, AO_HI, true)
	_box_mm(b, "bac_tam_cap", Vector3(sw0 + 0.10, 0.055, sz0_b + 0.06), Vector3(sw0 + 0.22, 0.42, sz1_b - 0.06), AO_LO, AO_MID, false)
	_box_mm(b, "bac_tam_cap", Vector3(sw1 - 0.22, 0.055, sz0_b + 0.06), Vector3(sw1 - 0.10, 0.42, sz1_b - 0.06), AO_LO, AO_MID, false)

	# 3. Mặt Đông (x1 = 26.60): ốp gạch thẻ mịn "gach_the_nha_bv" [32.15..35.20] + cửa sổ quan sát [33.00..35.12]
	_box_mm(b, "gach_the_nha_bv", Vector3(x1 - t, 0.20, z0), Vector3(x1, 0.86, 35.20), Color(0.90, 0.88, 0.86), AO_HI, false)
	_box_mm(b, "cot_trang", Vector3(x1 - t - 0.01, 0.86, z0 - 0.015), Vector3(x1 + 0.02, 0.90, 35.20), AO_MID, AO_HI, true)
	_box_mm(b, "tuong_trang_cong", Vector3(x1 - t, 0.90, z0), Vector3(x1, wh, 33.00), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(x1 - t, 2.18, 33.00), Vector3(x1, wh, 35.12), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(x1 - t, 0.90, 35.12), Vector3(x1, wh, 35.20), AO_MID, AO_HI, false)
	_add_window_x(b, 33.00, 35.12, 0.90, 2.18, x1, 1.0)

	# 4. Mặt Tây, góc Đông-Nam & 2 cánh tường trắng mặt Nam kẻ 5 đường chỉ âm vữa kem mảnh dịu 1.4cm tại [0.63, 1.03, 1.43, 1.82, 2.20]
	var groove_col_lo := Color(0.76, 0.75, 0.72)
	var groove_col_hi := Color(0.82, 0.81, 0.78)
	var band_y_pairs: Array = [
		Vector2(0.20, 0.623),
		Vector2(0.637, 1.023),
		Vector2(1.037, 1.423),
		Vector2(1.437, 1.813),
		Vector2(1.827, 2.193),
		Vector2(2.207, wh),
	]

	_box_mm(b, "tuong_trang_cong", Vector3(x0 + 0.012, 0.20, z0), Vector3(x0 + t, wh, z1 - 0.012), groove_col_lo, groove_col_hi, false)
	_box_mm(b, "tuong_trang_cong", Vector3(x1 - t, 0.20, 35.20), Vector3(x1 - 0.012, wh, z1 - 0.012), groove_col_lo, groove_col_hi, false)
	for bi: int in range(band_y_pairs.size()):
		var byp: Vector2 = band_y_pairs[bi]
		var ya := byp.x
		var yb := byp.y
		if yb <= ya + 0.005:
			continue
		var c_lo := AO_LO.lerp(AO_MID, float(bi) / 6.0)
		var c_hi := AO_MID.lerp(AO_HI, float(bi + 1) / 6.0)
		var has_bot := bi > 0
		_box_mm(b, "tuong_trang_cong", Vector3(x0, ya, z0), Vector3(x0 + 0.012, yb, z1 - 0.012), c_lo, c_hi, has_bot)
		_box_mm(b, "tuong_trang_cong", Vector3(x1 - 0.012, ya, 35.20), Vector3(x1, yb, z1 - 0.012), c_lo, c_hi, has_bot)

	var z_g := 35.838
	var z_f := 35.85
	var z_in_wall := z1 - t
	var j_bot := ((y_peak_out - 0.20) / k_slope) - 0.16
	var j_top := ((y_peak_out - wh) / k_slope) - 0.16

	b.quad("tuong_trang_cong", Vector3(x0, 0.20, z_g), Vector3(x_mid - j_bot, 0.20, z_g), Vector3(x_mid - j_top, wh, z_g), Vector3(x0, wh, z_g), Vector3(0.0, 0.0, 1.0), groove_col_lo, groove_col_hi)
	b.quad("tuong_trang_cong", Vector3(x_mid + j_bot, 0.20, z_g), Vector3(x1, 0.20, z_g), Vector3(x1, wh, z_g), Vector3(x_mid + j_top, wh, z_g), Vector3(0.0, 0.0, 1.0), groove_col_lo, groove_col_hi)
	b.quad("tuong_trang_cong", Vector3(x_mid - j_bot, 0.20, z_in_wall), Vector3(x0 + t, 0.20, z_in_wall), Vector3(x0 + t, wh, z_in_wall), Vector3(x_mid - j_top, wh, z_in_wall), Vector3(0.0, 0.0, -1.0), AO_LO, AO_MID)
	b.quad("tuong_trang_cong", Vector3(x1 - t, 0.20, z_in_wall), Vector3(x_mid + j_bot, 0.20, z_in_wall), Vector3(x_mid + j_top, wh, z_in_wall), Vector3(x1 - t, wh, z_in_wall), Vector3(0.0, 0.0, -1.0), AO_LO, AO_MID)

	for bi: int in range(band_y_pairs.size()):
		var byp: Vector2 = band_y_pairs[bi]
		var ya := byp.x
		var yb := byp.y
		if yb <= ya + 0.005:
			continue
		var ja := ((y_peak_out - ya) / k_slope) - 0.16
		var jb := ((y_peak_out - yb) / k_slope) - 0.16
		var xw_a := x_mid - ja
		var xw_b := x_mid - jb
		var xe_a := x_mid + ja
		var xe_b := x_mid + jb
		var c_lo := AO_MID.lerp(AO_HI, float(bi) * 0.10)
		var c_hi := AO_MID.lerp(AO_HI, 0.22 + float(bi) * 0.13)

		b.quad("tuong_trang_cong", Vector3(x0, ya, z_f), Vector3(xw_a, ya, z_f), Vector3(xw_b, yb, z_f), Vector3(x0, yb, z_f), Vector3(0.0, 0.0, 1.0), c_lo, c_hi)
		b.quad("tuong_trang_cong", Vector3(x0, ya, z_g), Vector3(x0, ya, z_f), Vector3(x0, yb, z_f), Vector3(x0, yb, z_g), Vector3(-1.0, 0.0, 0.0), c_lo, c_hi)
		if bi > 0:
			b.quad("tuong_trang_cong", Vector3(x0, ya, z_g), Vector3(xw_a, ya, z_g), Vector3(xw_a, ya, z_f), Vector3(x0, ya, z_f), Vector3(0.0, -1.0, 0.0), groove_col_lo, c_lo)
		if bi < band_y_pairs.size() - 1:
			b.quad("tuong_trang_cong", Vector3(x0, yb, z_f), Vector3(xw_b, yb, z_f), Vector3(xw_b, yb, z_g), Vector3(x0, yb, z_g), Vector3(0.0, 1.0, 0.0), c_lo, c_hi)

		b.quad("tuong_trang_cong", Vector3(xe_a, ya, z_f), Vector3(x1, ya, z_f), Vector3(x1, yb, z_f), Vector3(xe_b, yb, z_f), Vector3(0.0, 0.0, 1.0), c_lo, c_hi)
		b.quad("tuong_trang_cong", Vector3(x1, ya, z_f), Vector3(x1, ya, z_g), Vector3(x1, yb, z_g), Vector3(x1, yb, z_f), Vector3(1.0, 0.0, 0.0), c_lo, c_hi)
		if bi > 0:
			b.quad("tuong_trang_cong", Vector3(xe_a, ya, z_g), Vector3(x1, ya, z_g), Vector3(x1, ya, z_f), Vector3(xe_a, ya, z_f), Vector3(0.0, -1.0, 0.0), groove_col_lo, c_lo)
		if bi < band_y_pairs.size() - 1:
			b.quad("tuong_trang_cong", Vector3(xe_b, yb, z_f), Vector3(x1, yb, z_f), Vector3(x1, yb, z_g), Vector3(xe_b, yb, z_g), Vector3(0.0, 1.0, 0.0), c_lo, c_hi)

	# 5. Khối Vòm Mái Tam Giác Chữ A Bê Tông Trắng vát thẳng 1 mạch xuống y = 0.20 (0% răng vuông thò ngang!) + 2 Bệ Chân Cam Đất y = 0..0.20
	var z_af0 := 35.72
	var z_af1 := 36.22
	var z_foot1 := 36.15
	var y_a0 := 0.20
	var n_out_l := Vector3(-k_slope, 1.0, 0.0).normalized()
	var n_out_r := Vector3(k_slope, 1.0, 0.0).normalized()
	var n_in_l := Vector3(k_slope, -1.0, 0.0).normalized()
	var n_in_r := Vector3(-k_slope, -1.0, 0.0).normalized()
	var n_south := Vector3(0.0, 0.0, 1.0)
	var n_north := Vector3(0.0, 0.0, -1.0)

	var dxo_0 := y_peak_out / k_slope
	var dxi_0 := y_peak_in / k_slope
	var dxo_a0 := (y_peak_out - y_a0) / k_slope
	var dxi_a0 := (y_peak_in - y_a0) / k_slope
	var dxo_pin := (y_peak_out - y_peak_in) / k_slope

	# (a) 2 bệ chân vát cam đất đi đúng cùng đường chéo dx_out(y) & dx_in(y) từ y = 0.00..0.20, lùi mặt trước về z_foot1 = 36.15
	b.quad("tuong_trang_cong", Vector3(x_mid - dxo_0, 0.0, z_foot1), Vector3(x_mid - dxi_0, 0.0, z_foot1), Vector3(x_mid - dxi_a0, y_a0, z_foot1), Vector3(x_mid - dxo_a0, y_a0, z_foot1), n_south, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid - dxi_0, 0.0, z_af0), Vector3(x_mid - dxo_0, 0.0, z_af0), Vector3(x_mid - dxo_a0, y_a0, z_af0), Vector3(x_mid - dxi_a0, y_a0, z_af0), n_north, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid - dxo_0, 0.0, z_af0), Vector3(x_mid - dxo_0, 0.0, z_foot1), Vector3(x_mid - dxo_a0, y_a0, z_foot1), Vector3(x_mid - dxo_a0, y_a0, z_af0), n_out_l, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid - dxi_0, 0.0, z_foot1), Vector3(x_mid - dxi_0, 0.0, z_af0), Vector3(x_mid - dxi_a0, y_a0, z_af0), Vector3(x_mid - dxi_a0, y_a0, z_foot1), n_in_l, TERRA_LO, TERRA_HI)

	b.quad("tuong_trang_cong", Vector3(x_mid + dxi_0, 0.0, z_foot1), Vector3(x_mid + dxo_0, 0.0, z_foot1), Vector3(x_mid + dxo_a0, y_a0, z_foot1), Vector3(x_mid + dxi_a0, y_a0, z_foot1), n_south, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid + dxo_0, 0.0, z_af0), Vector3(x_mid + dxi_0, 0.0, z_af0), Vector3(x_mid + dxi_a0, y_a0, z_af0), Vector3(x_mid + dxo_a0, y_a0, z_af0), n_north, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid + dxo_0, 0.0, z_foot1), Vector3(x_mid + dxo_0, 0.0, z_af0), Vector3(x_mid + dxo_a0, y_a0, z_af0), Vector3(x_mid + dxo_a0, y_a0, z_foot1), n_out_r, TERRA_LO, TERRA_HI)
	b.quad("tuong_trang_cong", Vector3(x_mid + dxi_0, 0.0, z_af0), Vector3(x_mid + dxi_0, 0.0, z_foot1), Vector3(x_mid + dxi_a0, y_a0, z_foot1), Vector3(x_mid + dxi_a0, y_a0, z_af0), n_in_r, TERRA_LO, TERRA_HI)

	# Bịt kín gờ đáy chữ A trắng nhô 7cm phía trước bệ chân cam tại y = 0.20 (Z in [36.15..36.22], normal = DOWN)
	b.quad("cot_trang", Vector3(x_mid - dxo_a0, y_a0, z_foot1), Vector3(x_mid - dxi_a0, y_a0, z_foot1), Vector3(x_mid - dxi_a0, y_a0, z_af1), Vector3(x_mid - dxo_a0, y_a0, z_af1), Vector3.DOWN, Color(0.68, 0.71, 0.78), AO_MID)
	b.quad("cot_trang", Vector3(x_mid + dxi_a0, y_a0, z_foot1), Vector3(x_mid + dxo_a0, y_a0, z_foot1), Vector3(x_mid + dxo_a0, y_a0, z_af1), Vector3(x_mid + dxi_a0, y_a0, z_af1), Vector3.DOWN, Color(0.68, 0.71, 0.78), AO_MID)

	# (b) Bản diềm vòm chữ A bê tông trắng y = 0.20..y_peak_out + mặt gầm Soffit đổ bóng sâu AO từ z_af0 (0.54) ra z_af1 (0.86)
	b.quad("cot_trang", Vector3(x_mid - dxo_a0, y_a0, z_af1), Vector3(x_mid - dxi_a0, y_a0, z_af1), Vector3(x_mid, y_peak_in, z_af1), Vector3(x_mid - dxo_pin, y_peak_in, z_af1), n_south, AO_MID, AO_HI)
	b.quad("cot_trang", Vector3(x_mid + dxi_a0, y_a0, z_af1), Vector3(x_mid + dxo_a0, y_a0, z_af1), Vector3(x_mid + dxo_pin, y_peak_in, z_af1), Vector3(x_mid, y_peak_in, z_af1), n_south, AO_MID, AO_HI)
	b.tri("cot_trang", [Vector3(x_mid - dxo_pin, y_peak_in, z_af1), Vector3(x_mid + dxo_pin, y_peak_in, z_af1), Vector3(x_mid, y_peak_out, z_af1)], [n_south, n_south, n_south], Builder.NO_UV, [AO_HI, AO_HI, AO_HI])

	b.quad("cot_trang", Vector3(x_mid - dxi_a0, y_a0, z_af0), Vector3(x_mid - dxo_a0, y_a0, z_af0), Vector3(x_mid - dxo_pin, y_peak_in, z_af0), Vector3(x_mid, y_peak_in, z_af0), n_north, AO_LO, AO_MID)
	b.quad("cot_trang", Vector3(x_mid + dxo_a0, y_a0, z_af0), Vector3(x_mid + dxi_a0, y_a0, z_af0), Vector3(x_mid, y_peak_in, z_af0), Vector3(x_mid + dxo_pin, y_peak_in, z_af0), n_north, AO_LO, AO_MID)
	b.tri("cot_trang", [Vector3(x_mid + dxo_pin, y_peak_in, z_af0), Vector3(x_mid - dxo_pin, y_peak_in, z_af0), Vector3(x_mid, y_peak_out, z_af0)], [n_north, n_north, n_north], Builder.NO_UV, [AO_MID, AO_MID, AO_HI])

	b.quad("cot_trang", Vector3(x_mid - dxo_a0, y_a0, z_af0), Vector3(x_mid - dxo_a0, y_a0, z_af1), Vector3(x_mid, y_peak_out, z_af1), Vector3(x_mid, y_peak_out, z_af0), n_out_l, AO_MID, AO_HI)
	b.quad("cot_trang", Vector3(x_mid + dxo_a0, y_a0, z_af1), Vector3(x_mid + dxo_a0, y_a0, z_af0), Vector3(x_mid, y_peak_out, z_af0), Vector3(x_mid, y_peak_out, z_af1), n_out_r, AO_MID, AO_HI)

	var soffit_deep := Color(0.54, 0.58, 0.66)
	var soffit_edge := Color(0.86, 0.88, 0.93)
	b.quad("cot_trang", Vector3(x_mid - dxi_a0, y_a0, z_af0), Vector3(x_mid, y_peak_in, z_af0), Vector3(x_mid, y_peak_in, z_af1), Vector3(x_mid - dxi_a0, y_a0, z_af1), n_in_l, soffit_deep, soffit_edge)
	b.quad("cot_trang", Vector3(x_mid, y_peak_in, z_af0), Vector3(x_mid + dxi_a0, y_a0, z_af0), Vector3(x_mid + dxi_a0, y_a0, z_af1), Vector3(x_mid, y_peak_in, z_af1), n_in_r, soffit_deep, soffit_edge)

	# 6. Mái bằng bê tông trắng liền khối (rz0 -> z_af0 + 2 cánh diềm Nam rz1, 0% khe hở 35.15..35.72, bottom = true)
	var rx0 := x0 - 0.80
	var rx1 := x1 + 0.80
	var rz0 := z0 - 0.42
	var rz1 := 36.17
	var y_eave0 := wh + 0.075
	var roof_y1 := wh + 0.165
	var y_roof_top := roof_y1 + 0.016
	var dxo_roof := maxf(0.32, (y_peak_out - roof_y1) / k_slope)
	var dxo_rtop := maxf(0.30, (y_peak_out - y_roof_top) / k_slope)
	var wing_w_x1 := x_mid - dxo_roof
	var wing_e_x0 := x_mid + dxo_roof
	var eave_lo := Color(0.76, 0.79, 0.85)
	var eave_hi := AO_HI

	_box_mm(b, "cot_trang", Vector3(rx0, y_eave0, rz0), Vector3(rx1, roof_y1, z_af0), eave_lo, eave_hi, true)
	_box_mm(b, "cot_trang", Vector3(rx0, y_eave0, z_af0), Vector3(wing_w_x1, roof_y1, rz1), eave_lo, eave_hi, true)
	_box_mm(b, "cot_trang", Vector3(wing_e_x0, y_eave0, z_af0), Vector3(rx1, roof_y1, rz1), eave_lo, eave_hi, true)

	_box_mm(b, "tuong_trang_cong", Vector3(rx0 + 0.06, roof_y1, rz0 + 0.06), Vector3(rx1 - 0.06, y_roof_top, z_af0), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(rx0 + 0.06, roof_y1, z_af0), Vector3(wing_w_x1, y_roof_top, rz1 - 0.06), AO_MID, AO_HI, false)
	_box_mm(b, "tuong_trang_cong", Vector3(wing_e_x0, roof_y1, z_af0), Vector3(rx1 - 0.06, y_roof_top, rz1 - 0.06), AO_MID, AO_HI, false)

	# (c) Lưng sống mái chữ A mặt Bắc vuốt mượt không vây cá từ đỉnh z_af0 (y_peak_out) đáp phẳng xuống mặt sàn mái bằng (y_roof_top, z = 33.92)
	var z_saddle_n := 33.92
	var p_north_tip := Vector3(x_mid, y_roof_top, z_saddle_n)
	var p_l_s := Vector3(x_mid - dxo_rtop, y_roof_top, z_af0)
	var p_e_s := Vector3(x_mid + dxo_rtop, y_roof_top, z_af0)
	var p_r_s := Vector3(x_mid, y_peak_out, z_af0)
	var n_sad_w := (p_l_s - p_north_tip).cross(p_r_s - p_north_tip).normalized()
	var n_sad_e := (p_r_s - p_north_tip).cross(p_e_s - p_north_tip).normalized()

	b.tri("cot_trang", [p_north_tip, p_l_s, p_r_s], [n_sad_w, n_sad_w, n_sad_w], Builder.NO_UV, [AO_MID, AO_MID, AO_HI])
	b.tri("cot_trang", [p_north_tip, p_r_s, p_e_s], [n_sad_e, n_sad_e, n_sad_e], Builder.NO_UV, [AO_MID, AO_HI, AO_MID])
	_beam(b, "cot_trang", p_north_tip + Vector3(0.0, 0.012, 0.0), p_r_s + Vector3(0.0, 0.008, 0.0), 0.088, 0.036, AO_MID, AO_HI, true)
	_beam(b, "cot_trang", p_north_tip + Vector3(0.0, 0.006, 0.0), p_l_s + Vector3(0.0, 0.006, 0.0), 0.052, 0.020, eave_lo, AO_MID, true)
	_beam(b, "cot_trang", p_north_tip + Vector3(0.0, 0.006, 0.0), p_e_s + Vector3(0.0, 0.006, 0.0), 0.052, 0.020, eave_lo, AO_MID, true)
	_box_mm(b, "khung_thep_xam", Vector3(x_mid + 0.03, y_peak_out - 0.02, 35.84), Vector3(x_mid + 0.052, y_peak_out + 0.055, 35.862), AO_LO, AO_MID, false)

	# 5 mặt gầm mái vát nghiêng liền lạc từ chân tường (wh = 2.62) lên mép dưới diềm ngoài (y_eave0 = 2.695), kín trần z0..z1 100%
	var iw_nw := Vector3(x0, wh, z0)
	var iw_ne := Vector3(x1, wh, z0)
	var iw_se := Vector3(x1, wh, z1)
	var iw_sw := Vector3(x0, wh, z1)
	var oe_nw := Vector3(rx0, y_eave0, rz0)
	var oe_ne := Vector3(rx1, y_eave0, rz0)
	var oe_se := Vector3(rx1, y_eave0, rz1)
	var oe_sw := Vector3(rx0, y_eave0, rz1)
	var s_in_col := Color(0.64, 0.67, 0.74)
	var s_out_col := Color(0.86, 0.88, 0.93)
	var n_soff_w := Vector3(-0.075, -0.80, 0.0).normalized()
	var n_soff_e := Vector3(0.075, -0.80, 0.0).normalized()
	var n_soff_n := Vector3(0.0, -0.42, -0.075).normalized()
	var n_soff_s := Vector3(0.0, -0.32, 0.075).normalized()

	b.quad("cot_trang", iw_nw, iw_sw, oe_sw, oe_nw, n_soff_w, s_in_col, s_out_col)
	b.quad("cot_trang", iw_se, iw_ne, oe_ne, oe_se, n_soff_e, s_in_col, s_out_col)
	b.quad("cot_trang", iw_ne, iw_nw, oe_nw, oe_ne, n_soff_n, s_in_col, s_out_col)
	b.quad("cot_trang", iw_sw, Vector3(wing_w_x1, wh, z1), Vector3(wing_w_x1, y_eave0, rz1), oe_sw, n_soff_s, s_in_col, s_out_col)
	b.quad("cot_trang", Vector3(wing_e_x0, wh, z1), iw_se, oe_se, Vector3(wing_e_x0, y_eave0, rz1), n_soff_s, s_in_col, s_out_col)
	b.quad("cot_trang", Vector3(x0, wh, z0), Vector3(x1, wh, z0), Vector3(x1, wh, z1), Vector3(x0, wh, z1), Vector3.DOWN, s_in_col, s_in_col)

	# 7. Ba tầng chi tiết lọt lòng tam giác chữ A mặt Nam tại z_rec = 35.715 ("gach_the_nha_bv" mịn mạch âm, không thanh trắng thừa)
	var z_rec := 35.715
	var f_016 := maxf(0.01, ((y_peak_in - 0.16) / k_slope) + 0.07)
	var f_096 := maxf(0.01, ((y_peak_in - 0.96) / k_slope) + 0.07)
	var f_104 := maxf(0.01, ((y_peak_in - 1.04) / k_slope) + 0.07)
	var f_220 := maxf(0.01, ((y_peak_in - 2.20) / k_slope) + 0.07)

	# (a) Tầng dưới: chân đế sơn cam + tường gạch thẻ cam mịn y = 0.16..0.96 + gờ gạch thẻ cam nhô hình thang 3D y = 0.96..1.04 (bỏ thanh trắng!)
	_box_mm(b, "tuong_trang_cong", Vector3(x_mid - f_016, 0.055, 35.67), Vector3(x_mid + f_016, 0.16, 35.74), TERRA_LO, TERRA_HI, false)
	b.quad(
		"gach_the_nha_bv",
		Vector3(x_mid - f_016, 0.16, z_rec),
		Vector3(x_mid + f_016, 0.16, z_rec),
		Vector3(x_mid + f_096, 0.96, z_rec),
		Vector3(x_mid - f_096, 0.96, z_rec),
		n_south,
		Color(0.88, 0.85, 0.83),
		Color(0.98, 0.96, 0.95)
	)
	var z_sill := 35.785
	b.quad(
		"gach_the_nha_bv",
		Vector3(x_mid - f_096, 0.96, z_sill),
		Vector3(x_mid + f_096, 0.96, z_sill),
		Vector3(x_mid + f_104, 1.04, z_sill),
		Vector3(x_mid - f_104, 1.04, z_sill),
		n_south,
		Color(0.86, 0.82, 0.80),
		Color.WHITE
	)
	b.quad(
		"gach_the_nha_bv",
		Vector3(x_mid - f_104, 1.04, z_sill),
		Vector3(x_mid + f_104, 1.04, z_sill),
		Vector3(x_mid + f_104, 1.04, 35.68),
		Vector3(x_mid - f_104, 1.04, 35.68),
		Vector3.UP,
		Color(0.92, 0.90, 0.88),
		Color.WHITE
	)
	b.quad(
		"gach_the_nha_bv",
		Vector3(x_mid - f_096, 0.96, z_rec),
		Vector3(x_mid + f_096, 0.96, z_rec),
		Vector3(x_mid + f_096, 0.96, z_sill),
		Vector3(x_mid - f_096, 0.96, z_sill),
		Vector3.DOWN,
		Color(0.54, 0.50, 0.48),
		Color(0.74, 0.70, 0.68)
	)

	# (b) Tầng giữa (y = 1.04..2.20): đố trụ trắng giữa [23.30..23.90] có gradient bóng mái + 2 ô kính sẫm bóng sâu + chi tiết bàn trực nội thất
	_box_mm(b, "tuong_trang_cong", Vector3(23.30, 1.04, 35.62), Vector3(23.90, 2.20, 35.742), AO_MID, Color(0.82, 0.84, 0.89), false)
	b.quad("tuong_trang_cong", Vector3(23.30, 1.04, 35.745), Vector3(23.90, 1.04, 35.745), Vector3(23.90, 2.20, 35.745), Vector3(23.30, 2.20, 35.745), n_south, AO_HI, Color(0.82, 0.84, 0.89))

	# Chi tiết nội thất nhìn xuyên qua kính cửa phải (IMG_5293): gờ mặt bàn trực màu kem + ánh sáng ấm hắt mờ hậu cảnh
	_box_mm(b, "tuong_trang_cong", Vector3(23.92, 1.15, 35.62), Vector3(24.72, 1.185, 35.67), Color(0.58, 0.56, 0.52), Color(0.66, 0.64, 0.60), true)
	_box_mm(b, "tuong_trang_cong", Vector3(23.92, 1.45, 35.54), Vector3(24.30, 1.80, 35.56), Color(0.28, 0.22, 0.17), Color(0.36, 0.29, 0.22), false)

	var z_glass := 35.685
	var glass_lo := Color(0.13, 0.15, 0.20)
	var glass_hi := Color(0.24, 0.28, 0.36)
	b.quad("kinh_cua", Vector3(x_mid - f_104, 1.04, z_glass), Vector3(23.30, 1.04, z_glass), Vector3(23.30, 2.20, z_glass), Vector3(x_mid - f_220, 2.20, z_glass), n_south, glass_lo, glass_hi)
	b.quad("kinh_cua", Vector3(23.90, 1.04, z_glass), Vector3(x_mid + f_104, 1.04, z_glass), Vector3(x_mid + f_220, 2.20, z_glass), Vector3(23.90, 2.20, z_glass), n_south, glass_lo, glass_hi)

	# Khung bao nhôm mỏng & lưới đố nhôm trắng 3x3
	_box_mm(b, "cot_trang", Vector3(x_mid - f_104, 1.04, 35.675), Vector3(23.30, 1.064, 35.728), AO_MID, AO_HI, true)
	_box_mm(b, "cot_trang", Vector3(23.90, 1.04, 35.675), Vector3(x_mid + f_104, 1.064, 35.728), AO_MID, AO_HI, true)
	_box_mm(b, "cot_trang", Vector3(x_mid - f_220, 2.176, 35.675), Vector3(23.30, 2.20, 35.735), Color(0.78, 0.80, 0.86), AO_MID, true)
	_box_mm(b, "cot_trang", Vector3(23.90, 2.176, 35.675), Vector3(x_mid + f_220, 2.20, 35.735), Color(0.78, 0.80, 0.86), AO_MID, true)
	_box_mm(b, "cot_trang", Vector3(23.276, 1.064, 35.675), Vector3(23.30, 2.176, 35.728), AO_MID, AO_HI, false)
	_box_mm(b, "cot_trang", Vector3(23.90, 1.064, 35.675), Vector3(23.924, 2.176, 35.728), AO_MID, AO_HI, false)

	var dxi_w_lo := maxf(0.05, ((y_peak_in - 1.052) / k_slope) - 0.012)
	var dxi_w_hi := maxf(0.05, ((y_peak_in - 2.188) / k_slope) - 0.012)
	_beam(b, "cot_trang", Vector3(x_mid - dxi_w_lo, 1.052, 35.702), Vector3(x_mid - dxi_w_hi, 2.188, 35.702), 0.050, 0.024, AO_MID, AO_HI, true)
	_beam(b, "cot_trang", Vector3(x_mid + dxi_w_lo, 1.052, 35.702), Vector3(x_mid + dxi_w_hi, 2.188, 35.702), 0.050, 0.024, AO_MID, AO_HI, true)

	for yh: float in [1.43, 1.82]:
		var dxi_h := maxf(0.05, ((y_peak_in - yh) / k_slope) + 0.03)
		_box_mm(b, "cot_trang", Vector3(x_mid - dxi_h, yh - 0.013, 35.675), Vector3(23.276, yh + 0.013, 35.732), AO_MID, AO_HI, true)
		_box_mm(b, "cot_trang", Vector3(23.924, yh - 0.013, 35.675), Vector3(x_mid + dxi_h, yh + 0.013, 35.732), AO_MID, AO_HI, true)

	for xm: float in [22.88, 22.45, 24.32, 24.75]:
		var y_top_m := minf(2.176, y_peak_in - k_slope * absf(xm - x_mid) + 0.02)
		if y_top_m > 1.09:
			_box_mm(b, "cot_trang", Vector3(xm - 0.013, 1.064, 35.675), Vector3(xm + 0.013, y_top_m, 35.732), AO_MID, AO_HI, false)

	# 2 ô cửa lùa giao dịch khung kép (rãnh ray nhôm xám bạc ngoài + khung cánh trắng bản dày, thanh trên ô phải dày 0.056m đúng IMG_5296)
	_box_mm(b, "khung_thep_xam", Vector3(22.452, 1.045, 35.695), Vector3(23.298, 1.057, 35.742), Color(0.58, 0.62, 0.70), AO_MID, true)
	_box_mm(b, "khung_thep_xam", Vector3(22.452, 1.416, 35.695), Vector3(23.298, 1.428, 35.742), Color(0.58, 0.62, 0.70), AO_MID, true)
	var sash_spans: Array = [Vector2(22.465, 22.865), Vector2(22.895, 23.295)]
	var sw_bar := 0.044
	for s_idx: int in range(sash_spans.size()):
		var sp: Vector2 = sash_spans[s_idx]
		var sx0 := sp.x
		var sx1 := sp.y
		var top_bar_h := 0.056 if s_idx == 1 else sw_bar
		_box_mm(b, "kinh_cua", Vector3(sx0 + sw_bar, 1.055 + sw_bar, 35.714), Vector3(sx1 - sw_bar, 1.418 - top_bar_h, 35.724), Color(0.09, 0.11, 0.15), Color(0.13, 0.16, 0.21), false)
		_box_mm(b, "cot_trang", Vector3(sx0, 1.055, 35.705), Vector3(sx1, 1.055 + sw_bar, 35.762), AO_HI, AO_HI, true)
		_box_mm(b, "cot_trang", Vector3(sx0, 1.418 - top_bar_h, 35.705), Vector3(sx1, 1.418, 35.762), AO_MID, AO_HI, true)
		_box_mm(b, "cot_trang", Vector3(sx0, 1.055 + sw_bar, 35.705), Vector3(sx0 + sw_bar, 1.418 - top_bar_h, 35.762), AO_MID, AO_HI, false)
		_box_mm(b, "cot_trang", Vector3(sx1 - sw_bar, 1.055 + sw_bar, 35.705), Vector3(sx1, 1.418 - top_bar_h, 35.762), AO_MID, AO_HI, false)
		var latch_x := (sx0 + sw_bar + 0.022) if s_idx == 0 else (sx1 - sw_bar - 0.022)
		_box_mm(b, "khung_thep_xam", Vector3(latch_x - 0.007, 1.18, 35.758), Vector3(latch_x + 0.007, 1.29, 35.774), Color(0.45, 0.49, 0.56), AO_HI, true)

	# (c) Tam giác đỉnh gạch thẻ cam bắt đầu trực tiếp từ y = 2.20 (không thanh lanh-tô trắng thừa), đổ bóng tối AO sâu vào hốc đỉnh chữ A!
	b.tri(
		"gach_the_nha_bv",
		[
			Vector3(x_mid - f_220, 2.20, z_rec),
			Vector3(x_mid + f_220, 2.20, z_rec),
			Vector3(x_mid, y_peak_in + 0.07, z_rec),
		],
		[n_south, n_south, n_south],
		Builder.NO_UV,
		[Color(0.98, 0.95, 0.93), Color(0.98, 0.95, 0.93), Color(0.60, 0.56, 0.58)]
	)


func _build_secondary_east_gate(b: Builder) -> void:
	# Cổng phụ cạnh Đông trên cạnh E_bend(+82.9, +2.6) -> SE(+82.5, +35.9) tại Z in [+17.0 .. +21.5]
	var se_span_z := V_SE.y - V_EBEND.y
	var p_n := V_EBEND.lerp(V_SE, (17.0 - V_EBEND.y) / se_span_z)
	var p_s := V_EBEND.lerp(V_SE, (21.5 - V_EBEND.y) / se_span_z)
	var edge_dir := (V_SE - V_EBEND).normalized()
	var in_dir := Vector2(-edge_dir.y, edge_dir.x)

	var pil_sz := 0.68
	var pil_h := 2.86
	var beam_y0 := 3.02
	_build_brick_pillar(b, p_n, edge_dir, pil_sz, pil_h, beam_y0, true)
	_build_brick_pillar(b, p_s, edge_dir, pil_sz, pil_h, beam_y0, true)

	var beam_z_ax := Vector3(edge_dir.x, 0.0, edge_dir.y).normalized()
	var beam_x_ax := Vector3.UP.cross(beam_z_ax).normalized()
	var beam_basis := Basis(beam_x_ax, Vector3.UP, beam_z_ax)

	# Bó vỉa đá chuẩn trục thế giới ôm khít tuyệt đối biên sân bê tông [80.40..83.80] × [17.00..21.50] (0% lộ góc bê tông màu be!)
	var curb_lo := Color(0.50, 0.52, 0.56)
	var curb_hi := Color(0.78, 0.79, 0.82)
	var half_base := (pil_sz + 0.08) * 0.5
	_box_mm(b, "bo_via_da", Vector3(80.38, 0.0, 16.93), Vector3(p_n.x - half_base + 0.01, 0.096, 17.07), curb_lo, curb_hi, false)
	_box_mm(b, "bo_via_da", Vector3(p_n.x + half_base - 0.01, 0.0, 16.93), Vector3(83.82, 0.096, 17.07), curb_lo, curb_hi, false)
	_box_mm(b, "bo_via_da", Vector3(80.38, 0.0, 21.43), Vector3(p_s.x - half_base + 0.01, 0.096, 21.57), curb_lo, curb_hi, false)
	_box_mm(b, "bo_via_da", Vector3(p_s.x + half_base - 0.01, 0.0, 21.43), Vector3(83.82, 0.096, 21.57), curb_lo, curb_hi, false)

	# Ngưỡng đá cao 2.4cm trên cốt sân 0.028u (y = 0.028..0.052) + ray thép dẫn hướng & bản ổ chốt trung tâm (0% z-fighting!)
	var thr_p0 := p_n + edge_dir * 0.382
	var thr_p1 := p_s - edge_dir * 0.382
	_beam(b, "bo_via_da", Vector3(thr_p0.x, 0.040, thr_p0.y), Vector3(thr_p1.x, 0.040, thr_p1.y), 0.16, 0.024, Color(0.46, 0.48, 0.53), Color(0.70, 0.72, 0.76), false)
	_beam(b, "khung_thep_xam", Vector3(thr_p0.x, 0.043, thr_p0.y), Vector3(thr_p1.x, 0.043, thr_p1.y), 0.044, 0.026, IRON_DARK_LO, IRON_DARK_HI, false)
	var gate_mid_xz := (p_n + p_s) * 0.5
	b.box("khung_thep_xam", Transform3D(beam_basis, Vector3(gate_mid_xz.x, 0.044, gate_mid_xz.y)), Vector3(0.15, 0.028, 0.13), IRON_DARK_LO, IRON_DARK_HI, false)

	# Khung hộp bảng hiệu xanh cobalt đậm chống lóa + mũ diềm mái hắt rộng 0.56 u có nẹp bóng gầm + đế thép chạy suốt
	var beam_p0 := p_n - edge_dir * 0.54
	var beam_p1 := p_s + edge_dir * 0.54
	var beam_h := 0.58
	var beam_mid := Vector3((beam_p0.x + beam_p1.x) * 0.5, beam_y0 + beam_h * 0.5, (beam_p0.y + beam_p1.y) * 0.5)
	var beam_len := beam_p0.distance_to(beam_p1)
	var sign_blue_lo := Color(0.18, 0.27, 0.54)
	var sign_blue_hi := Color(0.32, 0.43, 0.72)
	var box_trim_lo := Color(0.42, 0.53, 0.80)
	var box_trim_hi := Color(0.68, 0.77, 0.94)

	b.box("bang_cong_xanh", Transform3D(beam_basis, beam_mid), Vector3(0.42, beam_h, beam_len), sign_blue_lo, sign_blue_hi, true)
	b.box("bang_cong_xanh", Transform3D(beam_basis, Vector3(beam_mid.x, beam_y0 + 0.020, beam_mid.z)), Vector3(0.46, 0.040, beam_len + 0.01), box_trim_lo, box_trim_hi, true)
	b.box("bang_cong_xanh", Transform3D(beam_basis, Vector3(beam_mid.x, beam_y0 + beam_h - 0.020, beam_mid.z)), Vector3(0.46, 0.040, beam_len + 0.01), box_trim_lo, box_trim_hi, true)
	for s_end: float in [-1.0, 1.0]:
		var end_pos := beam_mid + beam_z_ax * (s_end * (beam_len * 0.5 - 0.0225))
		b.box("bang_cong_xanh", Transform3D(beam_basis, end_pos), Vector3(0.46, beam_h - 0.080, 0.045), box_trim_lo, box_trim_hi, false)

	_beam(b, "bang_cong_xanh", Vector3(beam_p0.x, beam_y0 + beam_h + 0.008, beam_p0.y), Vector3(beam_p1.x, beam_y0 + beam_h + 0.008, beam_p1.y), 0.50, 0.016, Color(0.26, 0.32, 0.52), Color(0.38, 0.44, 0.62), true)
	_beam(b, "cot_trang", Vector3(beam_p0.x, beam_y0 + beam_h + 0.038, beam_p0.y), Vector3(beam_p1.x, beam_y0 + beam_h + 0.038, beam_p1.y), 0.56, 0.044, Color(0.76, 0.80, 0.88), AO_HI, true)
	_beam(b, "khung_thep_xam", Vector3(beam_p0.x, beam_y0 - 0.014, beam_p0.y), Vector3(beam_p1.x, beam_y0 - 0.014, beam_p1.y), 0.43, 0.028, IRON_DARK_LO, AO_MID, true)

	# Viền chỉ trắng mảnh + 2 dòng chữ Tiếng Việt khối 3D đọc xuôi Trái -> Phải trên cả 2 mặt
	var border_len := beam_len - 0.136
	var border_stroke := 0.024
	var border_inset_y := 0.068
	var border_h := beam_h - border_inset_y * 2.0 - border_stroke
	var top_tokens: Array = ["T", "R", "U_h", "O_hg", "N", "G", " ", "D+", "A_d", "I", " ", "H", "O_d", "C", " ", "T", "A_c", "Y", " ", "N", "G", "U", "Y", "E_c", "N"]
	var main_tokens: Array = ["T", "H", "P", "T", " ", "T", "H", "U_hd", "C", " ", "H", "A_g", "N", "H", " ", "C", "A", "O", " ", "N", "G", "U", "Y", "E_c", "N"]
	var txt_lo := Color(0.86, 0.90, 0.96)

	for face_sign: float in [-1.0, 1.0]:
		var x_off := beam_x_ax * (face_sign * 0.217)
		b.box("cot_trang", Transform3D(beam_basis, beam_mid + x_off + Vector3(0.0, beam_h * 0.5 - border_inset_y, 0.0)), Vector3(0.014, border_stroke, border_len), txt_lo, AO_HI, true)
		b.box("cot_trang", Transform3D(beam_basis, beam_mid + x_off - Vector3(0.0, beam_h * 0.5 - border_inset_y, 0.0)), Vector3(0.014, border_stroke, border_len), txt_lo, AO_HI, true)
		b.box("cot_trang", Transform3D(beam_basis, beam_mid + x_off + beam_z_ax * (-border_len * 0.5 + border_stroke * 0.5)), Vector3(0.014, border_h, border_stroke), txt_lo, AO_HI, false)
		b.box("cot_trang", Transform3D(beam_basis, beam_mid + x_off + beam_z_ax * (border_len * 0.5 - border_stroke * 0.5)), Vector3(0.014, border_h, border_stroke), txt_lo, AO_HI, false)

		var face_center := beam_mid + beam_x_ax * (face_sign * 0.218)
		var read_ax := beam_z_ax * (-face_sign)
		var out_ax := beam_x_ax * face_sign
		_build_3d_text_oriented(b, top_tokens, face_center, read_ax, out_ax, beam_y0 + 0.365, 0.062, 0.082, 0.022, 0.080, 0.016, txt_lo, AO_HI)
		_build_3d_text_oriented(b, main_tokens, face_center, read_ax, out_ax, beam_y0 + 0.135, 0.112, 0.148, 0.034, 0.125, 0.018, txt_lo, AO_HI)

	# Bản lề cối thép (bản mã + tay nối + ống cối xoay đứng) bắt thẳng lên nẹp bê tông góc trắng (in_dir * 0.255) + 2 cánh cổng mở ~96°
	var h_n := p_n + edge_dir * (pil_sz * 0.5 + 0.036) + in_dir * 0.255
	var h_s := p_s - edge_dir * (pil_sz * 0.5 + 0.036) + in_dir * 0.255
	var plate_n := p_n + edge_dir * (pil_sz * 0.5 + 0.008) + in_dir * 0.255
	var plate_s := p_s - edge_dir * (pil_sz * 0.5 + 0.008) + in_dir * 0.255
	for hy: float in [0.28, 1.54]:
		b.box("khung_thep_xam", Transform3D(beam_basis, Vector3(plate_n.x, hy, plate_n.y)), Vector3(0.09, 0.10, 0.016), IRON_DARK_LO, IRON_DARK_HI, true)
		b.box("khung_thep_xam", Transform3D(beam_basis, Vector3(plate_s.x, hy, plate_s.y)), Vector3(0.09, 0.10, 0.016), IRON_DARK_LO, IRON_DARK_HI, true)
		_beam(b, "khung_thep_xam", Vector3(plate_n.x, hy, plate_n.y), Vector3(h_n.x + edge_dir.x * 0.015, hy, h_n.y + edge_dir.y * 0.015), 0.046, 0.042, IRON_DARK_LO, IRON_DARK_HI, true)
		_beam(b, "khung_thep_xam", Vector3(plate_s.x, hy, plate_s.y), Vector3(h_s.x - edge_dir.x * 0.015, hy, h_s.y - edge_dir.y * 0.015), 0.046, 0.042, IRON_DARK_LO, IRON_DARK_HI, true)
		b.prism("khung_thep_xam", Transform3D(Basis(), Vector3(h_n.x, hy - 0.045, h_n.y)), 10, 0.022, 0.022, 0.09, IRON_DARK_LO, IRON_DARK_HI, true)
		b.prism("khung_thep_xam", Transform3D(Basis(), Vector3(h_s.x, hy - 0.045, h_s.y)), 10, 0.022, 0.022, 0.09, IRON_DARK_LO, IRON_DARK_HI, true)

	var open_n := (in_dir - edge_dir * 0.10).normalized()
	var open_s := (in_dir + edge_dir * 0.10).normalized()
	_build_gate_leaf(b, h_n, open_n, 1.85, 1.84, true, true, 0.028)
	_build_gate_leaf(b, h_s, open_s, 1.85, 1.84, true, true, 0.028)


func _build(root: Node3D) -> void:
	var mats: Dictionary = Palette.materials().duplicate()
	var fallback_wall: Material = mats.get("tuong_trang_cong", mats.get("cot_trang", null))
	if not mats.has("tuong_kem"):
		mats["tuong_kem"] = fallback_wall
	if not mats.has("gach_do_san"):
		mats["gach_do_san"] = mats.get("gach_op_cam", fallback_wall)
	if not mats.has("vien_trang_san"):
		mats["vien_trang_san"] = fallback_wall
	mats["gach_the_nha_bv"] = _make_guard_brick_mat()
	mats["kinh_cua"] = Palette._smat(26, ["#1b2d42", "#283f59", "#375575", "#4c6f94"], {"rough": 0.14, "spec": 0.88, "bump": 0.005})
	mats["be_tong_rao_tay"] = Palette._smat(11, ["#5c5e58", "#70726b", "#85877f", "#9a9c94"], {"rough": 0.88, "spec": 0.14, "bump": 0.22, "moss": 0.16})
	mats["sat_xanh_reu_tay"] = Palette._smat(11, ["#2f3b28", "#3a4831", "#46553b", "#526346"], {"rough": 0.56, "spec": 0.34, "bump": 0.10})

	var b := Builder.new()
	b.mats = mats

	_build_perimeter_fence(b)
	_build_main_south_gate(b)
	_build_guardhouse(b)
	_build_secondary_east_gate(b)

	root.add_child(b.commit("PerimeterGateBlockout", true))
