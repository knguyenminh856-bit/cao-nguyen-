@tool
extends RefCounted
## Bảng vật liệu thực tế HD-2D cho Trường Cao Nguyên (1 unit = 32 texels, 4-tone hue-shifted ramps).
## Bao gồm 5 custom procedural shaders tương thích 100% gl_compatibility / WebGL2 (Zero-Repack):
## - PAVER_SHADER_CODE: Gạch đỏ sân trường 40x40cm họa tiết đồng xu 2x2 + rẻ quạt chữ U 180° + caro (Góc 01 - Vòng 2)
## - HEX_PAVER_SHADER_CODE: Gạch lục giác tự chèn 24cm vàng đất - đỏ gạch trầm phong hóa bụi bazan (Góc 02 - Vòng 2)
## - CONCRETE_SHADER_CODE: Bê tông xoa mây cốt liệu mịn & khe co giãn sắc gọn 1 texel hỗ trợ course/joint_step (Góc 02 - Vòng 2)
## - ARCH_SHADER_CODE: Đá mài granito hạt mịn 1-texel đỏ-vàng, gạch hành lang kem mật ron dịu, đá chẻ móng & len tường (Góc 03 - Vòng 2)
## - EXT_SURF_SHADER_CODE: Inox 304 phản xạ hướng nhìn 0% vằn, tấm đan mương, gạch thẻ cam, ngói đỏ, sân bóng chuyền, đá mài tam cấp & vữa mịn (Góc 04 - Vòng 2)

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const TEXEL := 32.0

static var _mats: Dictionary = {}
static var _paver_shader: Shader = null
static var _hex_shader: Shader = null
static var _concrete_shader: Shader = null
static var _arch_shader: Shader = null
static var _shader: Shader = null

const PAVER_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.518, 0.271, 0.208);
uniform vec3 c1 : source_color = vec3(0.659, 0.365, 0.275);
uniform vec3 c2 : source_color = vec3(0.776, 0.463, 0.349);
uniform vec3 c3 : source_color = vec3(0.859, 0.561, 0.435);
uniform vec3 m0 : source_color = vec3(0.325, 0.282, 0.259);
uniform vec3 m1 : source_color = vec3(0.420, 0.369, 0.337);
uniform vec3 m2 : source_color = vec3(0.510, 0.455, 0.416);
uniform float texel = 32.0;
uniform float tile_px = 13.0;
uniform float rough = 0.74;
uniform float spec = 0.28;
uniform float bump = 0.86;
uniform float wear = 0.11;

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

void cotangent(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	T = dp2perp * duv1.x + dp1perp * duv2.x;
	B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
}

// Returns vec4(tone_id_or_neg_mortar, height_0_to_1, sheen_0_to_1, micro_ao)
// tone_id: -2.0 = 4-way mortar cross, -1.0 = 1-texel mortar joint, 0.0..3.0 = locked c0..c3 terracotta tones.
vec4 paver_eval(vec2 t) {
	float tp = max(tile_px, 8.0);
	vec2 cell = floor((t + vec2(0.001)) / tp);
	vec2 lc = floor(t - cell * tp + vec2(0.5));
	int tp_i = max(int(floor(tp + 0.5)), 8);
	int lx = clamp(int(lc.x), 0, tp_i - 1);
	int ly = clamp(int(lc.y), 0, tp_i - 1);
	if (lx == 0 && ly == 0) {
		return vec4(-2.0, 0.00, 0.0, 1.0);
	}
	if (lx == 0 || ly == 0) {
		return vec4(-1.0, 0.05, 0.0, 1.0);
	}
	int ix = (tp_i == 13) ? (lx - 1) : clamp(int(floor((float(lx - 1) * 12.0 + 0.01) / float(tp_i - 1))), 0, 11);
	int iy = (tp_i == 13) ? (ly - 1) : clamp(int(floor((float(ly - 1) * 12.0 + 0.01) / float(tp_i - 1))), 0, 11);

	bool is_outer_hi = (lx == 1 || ly == 1);
	bool is_outer_lo = (lx == tp_i - 1 || ly == tp_i - 1);
	float perim_ao = is_outer_lo ? 0.93 : (is_outer_hi ? 1.02 : 1.00);
	float perim_dh = (is_outer_hi || is_outer_lo) ? -0.06 : 0.0;

	bool is_coin_quad = (ix < 6 && iy < 6) || (ix >= 6 && iy >= 6);
	if (is_coin_quad) {
		bool is_tl = (ix < 6);
		int qx = is_tl ? ix : (11 - ix);
		int qy = is_tl ? iy : (11 - iy);
		float dx = float(qx) - 2.5;
		float dy = float(qy) - 2.5;
		float r2 = dx * dx + dy * dy;
		// Solid 2x2 round embossed coin (all 4 pixels locked to c3 so no corner notch; spherical 3D dome height & micro-bevel)
		if (r2 < 1.0) {
			int cx = is_tl ? (ix - 2) : (ix - 8);
			int cy = is_tl ? (iy - 2) : (iy - 8);
			float coin_ao = (cx == 0 && cy == 0) ? 1.04 : ((cx == 1 && cy == 1) ? 0.95 : 1.00);
			float coin_h = (cx == 0 && cy == 0) ? 1.00 : ((cx == 1 && cy == 1) ? 0.94 : 0.98);
			return vec4(3.0, coin_h, 1.0, coin_ao);
		}
		// Shallow pressed terracotta grooves: circular ring around coin + 180-deg outer fan groove + 2 straight parallel leg grooves
		bool groove = (qy >= 3)
			? ((r2 > 1.0 && r2 < 3.5) || (r2 > 7.5 && r2 < 10.5))
			: (qx == 1 || qx == 4 || r2 < 3.5);
		if (groove) {
			return vec4(0.0, 0.30, 0.22, 0.98);
		}
		// Corner spandrels outside the 180-deg semicircular arch
		if (qy >= 3 && r2 > 10.5) {
			return vec4(1.0, 0.78 + perim_dh, 0.74, perim_ao);
		}
		// Open 180-deg U-arch: ONLY the curved 180-deg arch crown (qy >= 4) gets c3 highlight; straight legs (qy <= 3) stay c2 so U opens cleanly!
		bool curved_crown = (qy == 4 && (qx == 1 || qx == 4)) || (qy == 5 && (qx == 2 || qx == 3));
		if (curved_crown) {
			return vec4(3.0, 0.92 + perim_dh, 0.92, perim_ao * 0.99);
		}
		return vec4(2.0, 0.87 + perim_dh, 0.86, perim_ao);
	}

	// Diagonal Caro Waffle Square quadrants (TR and BL): 4 solid 2x2 raised pads separated by crisp c0 grooves
	bool is_bl = (ix < 6);
	int gx = is_bl ? ix : (11 - ix);
	int gy = is_bl ? (iy - 6) : (5 - iy);
	if (gy == 0 || gy == 3 || gx == 2 || gx == 5) {
		return vec4(0.0, 0.30, 0.22, 0.98);
	}
	int sx = is_bl ? ((ix >= 3) ? (ix - 3) : ix) : ((ix >= 10) ? (ix - 10) : (ix - 7));
	int sy = is_bl ? ((iy >= 10) ? (iy - 10) : (iy - 7)) : ((iy >= 3) ? (iy - 3) : iy);
	float pad_ao = (sx == 0 && sy == 0) ? 1.045 : ((sx == 1 && sy == 1) ? 0.955 : 1.00);
	float pad_h = (sx == 0 && sy == 0) ? 0.90 : ((sx == 1 && sy == 1) ? 0.84 : 0.87);
	return vec4(2.0, pad_h + perim_dh, 0.86, pad_ao * perim_ao);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	vec4 s = paver_eval(t);
	float hx_p = paver_eval(t + vec2(1.0, 0.0)).y;
	float hx_m = paver_eval(t - vec2(1.0, 0.0)).y;
	float hy_p = paver_eval(t + vec2(0.0, 1.0)).y;
	float hy_m = paver_eval(t - vec2(0.0, 1.0)).y;

	float tp = max(tile_px, 8.0);
	vec2 cell = floor((t + vec2(0.001)) / tp);
	float big = vnoise(wpos.xz * 0.13 + vec2(wpos.y * 0.07)) - 0.5;
	vec3 col;
	if (s.x < -0.5) {
		float mv = clamp(0.50 + (vnoise(t * 0.18) - 0.5) * 0.44 + (hash12(t) - 0.5) * 0.24 + big * 0.12, 0.0, 0.99);
		col = (mv < 0.35 ? m0 : (mv < 0.72 ? m1 : m2)) * (s.x < -1.5 ? 0.90 : 1.0);
	} else {
		vec3 base_c = (s.x < 0.5) ? c0 : ((s.x < 1.5) ? c1 : ((s.x < 2.5) ? c2 : c3));
		float tile_step = (floor(hash12(cell + vec2(3.7, 9.1)) * 4.0) - 1.5) / 1.5;
		float tile_mul = 1.0 + tile_step * (wear * 0.45);
		float cloud_mul = 1.0 + big * 0.11;
		float fleck = (s.x > 0.5) ? ((floor(hash12(t * 1.31 + vec2(11.3, 5.7)) * 5.0) - 2.0) * 0.014) : 0.0;
		col = base_c * s.w * tile_mul * cloud_mul * (1.0 + fleck);
	}

	float v_lum = clamp(dot(COLOR.rgb, vec3(0.3333)), 0.35, 1.0);
	float up_face = smoothstep(0.4, 0.8, wnrm.y);
	float ao = mix(clamp(v_lum / 0.74, 0.64, 1.0), mix(0.97, 1.03, clamp((v_lum - 0.50) / 0.50, 0.0, 1.0)), up_face);
	col *= ao;

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float groove_pool = (1.0 - s.z) * 0.26;
	float wet = clamp(wetness * (0.5 + 0.5 * up_w + groove_pool * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.36);
	float base_rough = mix(rough + 0.14, rough - 0.08, s.z);
	ROUGHNESS = clamp(mix(base_rough, mix(0.08, 0.15, s.z), wet), 0.05, 1.0);
	SPECULAR = mix(spec * mix(0.55, 1.18, s.z), 0.60, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float dhx = 0.55 * (hx_p - s.y) + 0.45 * (s.y - hx_m);
	float dhy = 0.55 * (hy_p - s.y) + 0.45 * (s.y - hy_m);
	NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * bump);
}
"""

const HEX_PAVER_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 y0 : source_color = vec3(0.275, 0.220, 0.173);
uniform vec3 y1 : source_color = vec3(0.373, 0.298, 0.227);
uniform vec3 y2 : source_color = vec3(0.478, 0.388, 0.290);
uniform vec3 y3 : source_color = vec3(0.576, 0.475, 0.361);
uniform vec3 r0 : source_color = vec3(0.251, 0.149, 0.149);
uniform vec3 r1 : source_color = vec3(0.345, 0.204, 0.192);
uniform vec3 r2 : source_color = vec3(0.443, 0.267, 0.239);
uniform vec3 r3 : source_color = vec3(0.537, 0.337, 0.298);
uniform vec3 j0 : source_color = vec3(0.235, 0.173, 0.145);
uniform vec3 j1 : source_color = vec3(0.333, 0.251, 0.208);
uniform vec3 j2 : source_color = vec3(0.510, 0.416, 0.337);
uniform float texel = 32.0;
uniform float hex_pitch = 7.8;
uniform float joint_width = 0.51;
uniform float bevel_width = 1.12;
uniform float rough = 0.84;
uniform float spec = 0.20;
uniform float bump = 0.48;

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

void cotangent(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	T = dp2perp * duv1.x + dp1perp * duv2.x;
	B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
}

vec4 hex_eval(vec2 t, float big) {
	float hp = max(hex_pitch, 4.0);
	const vec2 S = vec2(1.7320508, 1.0);
	vec2 q = (t + vec2(0.5)) / hp;
	vec2 ia = floor(q / S + vec2(0.5));
	vec2 ib = floor((q - 0.5 * S) / S + vec2(0.5));
	vec2 da = q - ia * S;
	vec2 db = q - (ib + vec2(0.5)) * S;
	bool pick_a = dot(da, da) < dot(db, db);
	vec2 d = (pick_a ? da : db) * hp;
	float col_id = pick_a ? (ia.x * 2.0) : (ib.x * 2.0 + 1.0);
	float row_id = pick_a ? ia.y : ib.y;
	float d_edge = max(abs(d.y), abs(d.x) * 0.8660254 + abs(d.y) * 0.5);
	float margin = 0.5 * hp - d_edge;

	if (margin < joint_width) {
		float jv = clamp(vnoise(t * 0.16) * 0.85 + 0.15 + big * 0.4, 0.0, 1.0);
		vec3 jcol = mix(j0, j1, jv);
		if (hash12(t + vec2(13.7, 5.3)) > 0.72) {
			jcol = mix(jcol, j2, 0.68);
		}
		return vec4(jcol, 0.06);
	}

	float c_mod = mod(mod(col_id, 2.0) + 2.0, 2.0);
	float r_mod4 = mod(mod(row_id, 4.0) + 4.0, 4.0);
	float zig_r = abs(r_mod4 - 2.0);
	float is_ochre = mod(c_mod + zig_r, 2.0);
	if (is_ochre > 0.5 && hash12(vec2(col_id, row_id) + vec2(19.1, 7.7)) < 0.14) {
		is_ochre = 0.0;
	} else if (is_ochre < 0.5 && hash12(vec2(col_id, row_id) + vec2(7.3, 23.9)) < 0.04) {
		is_ochre = 1.0;
	}

	vec2 hid = vec2(col_id, row_id);
	float tile_var = (hash12(hid + vec2(3.1, 11.7)) - 0.5) * 0.16;
	float bev_t = clamp((margin - joint_width) / max(bevel_width, 0.25), 0.0, 1.0);
	float d_len = length(d);
	vec2 d_dir = d_len > 1e-4 ? (d / d_len) : vec2(0.0, -1.0);
	float bev_shade = (1.0 - bev_t) * (dot(d_dir, vec2(-0.62, -0.78)) * 0.24 - 0.04);
	float rv = clamp(0.57 + tile_var + big + bev_shade, 0.02, 0.98);
	vec3 bcol = (is_ochre > 0.5) ? ramp4(rv, y0, y1, y2, y3) : ramp4(rv, r0, r1, r2, r3);
	float fine_agg = ((vnoise(t * 0.55) - 0.5) * 1.2 + (floor(hash12(t + vec2(9.3, 4.7)) * 3.0) - 1.0) * 0.45) * 0.024;
	float patina = smoothstep(0.38, 0.78, vnoise(t * 0.048 + vec2(5.1, 9.7)));
	bcol = mix(bcol * (1.0 + fine_agg), vec3(0.41, 0.30, 0.24), patina * 0.18) * mix(0.92, 1.0, bev_t);
	float h = mix(0.24, 0.96, bev_t) + (vnoise(t * 0.35) - 0.5) * 0.03 * bev_t;
	return vec4(bcol, h);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float big = (vnoise(wpos.xz * 0.14 + vec2(wpos.y * 0.07)) - 0.5) * 0.10;
	vec4 p = hex_eval(t, big);
	float hx_p = hex_eval(t + vec2(1.0, 0.0), big).w;
	float hx_m = hex_eval(t - vec2(1.0, 0.0), big).w;
	float hy_p = hex_eval(t + vec2(0.0, 1.0), big).w;
	float hy_m = hex_eval(t - vec2(0.0, 1.0), big).w;

	float v_lum = dot(COLOR.rgb, vec3(0.333333));
	float ao_mul = clamp((v_lum - 0.16) / 0.69, 0.56, 1.00);
	float curb_dust = clamp((0.78 - v_lum) / 0.14, 0.0, 1.0);
	vec3 col = mix(p.rgb, vec3(0.40, 0.30, 0.24), curb_dust * 0.20) * ao_mul;

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w + (1.0 - p.w) * 0.22 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.36);
	ROUGHNESS = clamp(mix(rough, 0.14, wet), 0.05, 1.0);
	SPECULAR = mix(spec, 0.55, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float n_mask = step(0.10, p.w);
	float dhx = (hx_p - hx_m) * 0.5 * n_mask;
	float dhy = (hy_p - hy_m) * 0.5 * n_mask;
	NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * bump);
}
"""

const CONCRETE_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.45, 0.44, 0.42);
uniform vec3 c1 : source_color = vec3(0.54, 0.53, 0.50);
uniform vec3 c2 : source_color = vec3(0.63, 0.62, 0.58);
uniform vec3 c3 : source_color = vec3(0.71, 0.69, 0.65);
uniform float texel = 32.0;
uniform float course = 96.0;
uniform float joint_step = -1.0;
uniform float agg_strength = 0.028;
uniform float rough = 0.88;
uniform float spec = 0.18;
uniform float bump = 0.20;
uniform float moss = 0.0;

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

void cotangent(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	T = dp2perp * duv1.x + dp1perp * duv2.x;
	B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
}

vec4 concrete_eval(vec2 t, float big) {
	float step_px = (joint_step >= 0.0) ? joint_step : course;
	vec2 cell = vec2(0.0);
	float lip = 0.0;
	float chip = 0.0;
	if (step_px >= 4.0) {
		cell = floor(t / step_px);
		vec2 lc = t - cell * step_px;
		if (min(lc.x, lc.y) < 0.5) {
			float j_var = vnoise(t * 0.12 + vec2(5.7, 2.3));
			vec3 jcol = mix(c0 * 0.62, mix(c0, c1, 0.24), j_var);
			if (lc.x < 0.5 && lc.y < 0.5) {
				jcol *= 0.88;
			}
			return vec4(jcol, 0.10 + j_var * 0.08);
		}
		float edge_dist = min(min(lc.x, step_px - lc.x), min(lc.y, step_px - lc.y));
		lip = (1.0 - smoothstep(1.0, 3.2, edge_dist)) * 0.055;
		if (edge_dist < 1.5 && vnoise(t * 0.32) > 0.80) {
			chip = -0.08;
		}
	}

	float slab_var = (step_px >= 4.0) ? ((hash12(cell) - 0.5) * 0.11) : 0.0;
	float cloud = (vnoise(t * 0.065) - 0.5) * 0.18;
	float med_patch = (vnoise(t * 0.20) - 0.5) * 0.10;
	float v_ramp = clamp(0.53 + slab_var + cloud + med_patch + big + lip + chip, 0.02, 0.98);
	vec3 base_col = ramp4(v_ramp, c0, c1, c2, c3);
	float pebble = (vnoise(t * 0.52) - 0.5) * 2.0;
	float sand_step = floor(hash12(t + vec2(17.3, 29.1)) * 3.0) - 1.0;
	float agg_eff = agg_strength * clamp(bump / 0.14, 0.35, 1.20);
	vec3 col = base_col * (1.0 + (pebble * 0.62 + sand_step * 0.38) * agg_eff);
	float h = clamp(0.86 + lip * 0.8 + chip * 1.5 + pebble * 0.05 + sand_step * 0.03, 0.20, 1.0);
	return vec4(col, h);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float big = (vnoise(wpos.xz * 0.08 + vec2(wpos.y * 0.05)) - 0.5) * 0.12;
	vec4 p = concrete_eval(t, big);
	float hx_p = concrete_eval(t + vec2(1.0, 0.0), big).w;
	float hx_m = concrete_eval(t - vec2(1.0, 0.0), big).w;
	float hy_p = concrete_eval(t + vec2(0.0, 1.0), big).w;
	float hy_m = concrete_eval(t - vec2(0.0, 1.0), big).w;

	vec3 col = p.rgb;
	float up_w = clamp(wnrm.y, 0.0, 1.0);
	if (moss > 0.001) {
		float m_mask = vnoise(t * 0.09 + vec2(31.7, 12.3)) * clamp(0.4 + 0.6 * up_w, 0.0, 1.0);
		if (m_mask > (1.0 - moss * 0.65)) {
			col = mix(col, vec3(0.20, 0.32, 0.16), 0.65);
		}
	}
	col *= COLOR.rgb;
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = clamp(mix(rough, 0.14, wet), 0.05, 1.0);
	SPECULAR = mix(spec, 0.54, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float dhx = (hx_p - hx_m) * 0.5;
	float dhy = (hy_p - hy_m) * 0.5;
	NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * bump);
}
"""

const ARCH_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform int mode = 1;
uniform vec3 c0 : source_color = vec3(0.43, 0.17, 0.14);
uniform vec3 c1 : source_color = vec3(0.55, 0.23, 0.18);
uniform vec3 c2 : source_color = vec3(0.67, 0.30, 0.24);
uniform vec3 c3 : source_color = vec3(0.78, 0.39, 0.31);
uniform vec3 aux0 : source_color = vec3(0.92, 0.85, 0.76);
uniform vec3 aux1 : source_color = vec3(0.75, 0.66, 0.61);
uniform vec3 aux2 : source_color = vec3(0.29, 0.11, 0.09);
uniform float texel = 32.0;
uniform float course = 12.8;
uniform float block_w = 9.0;
uniform float chip_density = 0.44;
uniform float rough = 0.38;
uniform float spec = 0.48;
uniform float bump = 0.08;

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

void cotangent(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	T = dp2perp * duv1.x + dp1perp * duv2.x;
	B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
}

vec4 eval_pat(vec2 t, float big) {
	if (mode == 1) {
		float n_base = (vnoise(t * 0.28) - 0.5) * 0.22 + (vnoise(t * 0.65 + vec2(11.3, 7.1)) - 0.5) * 0.16;
		float mv = clamp(0.58 + n_base + big * 0.7, 0.08, 0.96);
		vec3 col = ramp4(mv, c0, c1, c2, c3);
		float h = 0.88 + n_base * 0.08;
		if (hash12(t + vec2(17.0, 43.0)) < chip_density) {
			float kind = hash12(t * 1.37 + vec2(71.0, 19.0));
			float str = 0.26 + 0.14 * hash12(t + vec2(113.0, 57.0));
			if (kind < 0.40) {
				col = mix(col, aux0, str);
				h = 0.93;
			} else if (kind < 0.72) {
				col = mix(col, aux1, str * 0.90);
				h = 0.90;
			} else {
				col = mix(col, aux2, str * 0.92);
				h = 0.83;
			}
		}
		return vec4(col, h);
	}

	if (mode == 2) {
		float cp = max(course, 4.0);
		bool gx = floor(t.x / cp) != floor((t.x - 1.0) / cp);
		bool gy = floor(t.y / cp) != floor((t.y - 1.0) / cp);
		if (gx || gy) {
			return vec4(mix(aux0, c1, 0.26), 0.66);
		}
		vec2 cell = floor(t / cp);
		vec2 lc = t - cell * cp;
		float tile_var = (hash12(cell + vec2(5.0, 9.0)) - 0.5) * 0.09;
		float glaze = (vnoise(t * 0.20 + cell * 3.7) - 0.5) * 0.09;
		bool near_lo = (lc.x < 1.8) || (lc.y < 1.8);
		bool near_hi = (lc.x > cp - 1.4) || (lc.y > cp - 1.4);
		float bevel_v = near_lo ? 0.03 : (near_hi ? -0.03 : 0.0);
		float h = (near_lo || near_hi) ? 0.86 : 0.92;
		float rv = clamp(0.62 + tile_var + glaze + bevel_v + big * 0.6, 0.18, 0.96);
		return vec4(ramp4(rv, c0, c1, c2, c3), h);
	}

	if (mode == 3) {
		float ch = max(course, 3.0);
		float row = floor(t.y / ch);
		float ly = t.y - row * ch;
		float bw = max(block_w, 5.0) + floor(hash12(vec2(row, 7.0)) * 2.0);
		float sx = t.x + mod(row, 2.0) * floor(bw * 0.5);
		float col_i = floor(sx / bw);
		float lx = sx - col_i * bw;
		if (ly < 1.0 || lx < 1.0) {
			float jn = (hash12(t + vec2(3.0, 11.0)) - 0.5) * 0.10;
			return vec4(clamp(mix(aux0, c0, 0.28) * (1.0 + jn), vec3(0.0), vec3(1.0)), 0.12);
		}
		vec2 sid = vec2(col_i, row);
		float stone_var = (hash12(sid + vec2(13.0, 29.0)) - 0.5) * 0.22;
		float cleave = (vnoise(t * vec2(0.42, 0.55) + sid * 2.3) - 0.5) * 0.26;
		float pitch = min(min(ly, ch - ly) / (0.5 * ch), min(lx, bw - lx) / 2.2);
		float sv = 0.54 + stone_var + cleave + big;
		float sh = clamp(0.42 + 0.52 * clamp(pitch, 0.0, 1.0) + cleave * 0.18, 0.28, 1.0);
		if (ly < 2.0) {
			sv += 0.14;
		} else if (ly > ch - 1.5) {
			sv -= 0.14;
		}
		if (lx < 2.0 || lx > bw - 1.5) {
			sv -= 0.06;
		}
		return vec4(ramp4(clamp(sv, 0.02, 0.98), c0, c1, c2, c3), sh);
	}

	float cp4 = max(course, 4.0);
	bool vjoint = floor(t.x / cp4) != floor((t.x - 1.0) / cp4);
	if (vjoint) {
		return vec4(mix(aux0, c0, 0.25), 0.58);
	}
	float seg = floor(t.x / cp4);
	float lx4 = t.x - seg * cp4;
	float tj4 = (hash12(vec2(seg, 17.0)) - 0.5) * 0.10;
	float gn4 = (vnoise(t * 0.24 + vec2(seg * 2.9, 1.7)) - 0.5) * 0.10;
	float edge4 = (lx4 < 1.8) ? 0.04 : ((lx4 > cp4 - 1.4) ? -0.04 : 0.0);
	float h4 = (lx4 < 1.8 || lx4 > cp4 - 1.4) ? 0.84 : 0.92;
	float rv4 = clamp(0.58 + tj4 + gn4 + edge4 + big * 0.6, 0.10, 0.96);
	return vec4(ramp4(rv4, c0, c1, c2, c3), h4);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float big = (vnoise(wpos.xz * 0.12 + vec2(wpos.y * 0.07)) - 0.5) * 0.10;
	vec4 p = eval_pat(t, big);
	float hx = eval_pat(t + vec2(1.0, 0.0), big).w;
	float hy = eval_pat(t + vec2(0.0, 1.0), big).w;

	vec3 col = p.rgb * COLOR.rgb;
	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.34);
	float is_grout = ((mode == 2 && p.w < 0.72) || (mode == 3 && p.w < 0.22) || (mode == 4 && p.w < 0.68)) ? 1.0 : 0.0;
	float grout_rough_target = (mode == 3) ? 0.88 : 0.56;
	float grout_spec_target = (mode == 3) ? 0.16 : (spec * 0.70);
	float base_rough = mix(rough, max(rough, grout_rough_target), is_grout);
	float base_spec = mix(spec, min(spec, grout_spec_target), is_grout);
	ROUGHNESS = clamp(mix(base_rough, 0.11, wet), 0.04, 1.0);
	SPECULAR = mix(base_spec, 0.62, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (hx - p.w) + B * (hy - p.w)) * bump);
}
"""

const EXT_SURF_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform int pattern = 11;
uniform vec3 c0 : source_color = vec3(0.3, 0.3, 0.3);
uniform vec3 c1 : source_color = vec3(0.5, 0.5, 0.5);
uniform vec3 c2 : source_color = vec3(0.7, 0.7, 0.7);
uniform vec3 c3 : source_color = vec3(0.9, 0.9, 0.9);
uniform float texel = 32.0;
uniform float course = 16.0;
uniform float rough = 0.80;
uniform float spec = 0.22;
uniform float bump = 0.15;
uniform float moss = 0.0;
uniform float emissive = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.92, 0.76);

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

void cotangent(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
	vec3 dp1 = dFdx(p);
	vec3 dp2 = dFdy(p);
	vec2 duv1 = dFdx(uv);
	vec2 duv2 = dFdy(uv);
	vec3 dp2perp = cross(dp2, N);
	vec3 dp1perp = cross(N, dp1);
	T = dp2perp * duv1.x + dp1perp * duv2.x;
	B = dp2perp * duv1.y + dp1perp * duv2.y;
	float invmax = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	T *= invmax;
	B *= invmax;
}

vec2 pat(vec2 t, float is_top, float metal_env) {
	if (pattern == 20) {
		float brush = (vnoise(t * vec2(0.16, 0.06)) - 0.5) * 0.11 + (hash12(vec2(floor(t.x * 0.25), t.y)) - 0.5) * 0.04;
		float v20 = clamp(metal_env + brush, 0.08, 0.96);
		return vec2(v20, 0.65 + brush * 0.22);
	}
	if (pattern == 21) {
		if (course >= 12.0) {
			float ch = course;
			vec2 cell = floor(t / ch);
			vec2 lc = t - cell * ch;
			if (is_top > 0.5) {
				bool slot_y = (lc.y < 1.5 || lc.y > ch - 1.5) && abs(lc.x - ch * 0.5) < 2.5;
				bool slot_x = (lc.x < 1.5 || lc.x > ch - 1.5) && abs(lc.y - ch * 0.5) < 2.5;
				if (slot_x || slot_y) {
					return vec2(-1.0, 0.0);
				}
			}
			if (lc.x < 1.0 || lc.y < 1.0) {
				return vec2(0.06, 0.18);
			}
			bool rim = (lc.x < 2.0 || lc.y < 2.0 || lc.x > ch - 1.5 || lc.y > ch - 1.5);
			float slab_v = 0.56 + (hash12(cell) - 0.5) * 0.18 + (vnoise(t * 0.14) - 0.5) * 0.14 + (hash12(t) - 0.5) * 0.08;
			if (rim) {
				slab_v -= 0.06;
			}
			return vec2(clamp(slab_v, 0.26, 0.95), rim ? 0.70 : 0.92);
		}
		float trowel = vnoise(t * vec2(0.28, 0.09)) * 0.36 + vnoise(t * 0.08) * 0.38 + hash12(t) * 0.26;
		float damp = smoothstep(0.62, 0.82, vnoise(t * 0.065 + vec2(4.3, 9.1)));
		float sv = clamp(0.56 + (trowel - 0.5) * 0.46 - damp * 0.16, 0.14, 0.95);
		return vec2(sv, 0.68 + trowel * 0.26);
	}
	if (pattern == 22) {
		float ch = max(course, 3.0);
		float row = floor(t.y / ch);
		float ly = t.y - row * ch;
		float bw = 10.0;
		float sx = t.x + mod(row, 2.0) * (bw * 0.5);
		float col_i = floor(sx / bw);
		float lx = sx - col_i * bw;
		if (ly < 1.0 || lx < 1.0) {
			return vec2(0.92, 0.0);
		}
		float tone = hash12(vec2(col_i, row));
		float bev = (ly < 1.8) ? 0.04 : ((ly > ch - 1.1) ? -0.04 : 0.0);
		float v = clamp(0.28 + tone * 0.26 + bev + (hash12(t) - 0.5) * 0.04, 0.08, 0.70);
		float h = clamp(min(min(ly, ch - ly), min(lx, bw - lx)) / 1.4, 0.30, 1.0);
		return vec2(v, h);
	}
	if (pattern == 23) {
		float row = floor(t.y / 7.0);
		float ly = t.y - row * 7.0;
		float wave = sin(t.x * 1.256637) * 0.5 + 0.5;
		float crest = pow(max(wave, 0.0), 1.25);
		float tile_j = (hash12(vec2(floor(t.x / 5.0), row)) - 0.5) * 0.14;
		float v = 0.24 + crest * 0.52 + tile_j + (ly > 5.6 ? -0.28 : (ly < 1.0 ? 0.08 : 0.0));
		return vec2(clamp(v, 0.03, 0.97), crest * (ly > 5.6 ? 0.25 : 1.0));
	}
	if (pattern == 24) {
		if (course >= 8.0) {
			vec2 cell = floor(t / course);
			vec2 lc = t - cell * course;
			if (lc.x < 1.0 || lc.y < 1.0) {
				return vec2(0.16, 0.25);
			}
		}
		float cloud = vnoise(t * 0.09);
		float grain = hash12(t) - 0.5;
		return vec2(clamp(0.58 + (cloud - 0.5) * 0.32 + grain * 0.09, 0.26, 0.94), 0.82 + cloud * 0.10);
	}
	if (pattern == 25) {
		if (course >= 8.0 && (mod(t.x, course) < 1.0 || mod(t.y, course) < 1.0)) {
			return vec2(0.10, 0.30);
		}
		float base_n = (vnoise(t * 0.12) - 0.5) * 0.18;
		float chip_h = hash12(t + vec2(19.3, 41.7));
		float chip = (chip_h < 0.14) ? 0.22 : ((chip_h > 0.88) ? -0.18 : 0.0);
		return vec2(clamp(0.56 + base_n + chip, 0.18, 0.96), 0.84 + chip * 0.20);
	}
	float cloud11 = vnoise(t * 0.14);
	float grain11 = hash12(t) - 0.5;
	return vec2(clamp(0.58 + (cloud11 - 0.5) * 0.22 + grain11 * 0.06, 0.08, 0.96), 0.85 + cloud11 * 0.06);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float is_top = abs(wnrm.y) > 0.7 ? 1.0 : 0.0;
	vec3 r_ws = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 w_refl = dot(r_ws, r_ws) > 1e-12 ? normalize(r_ws) : wnrm;
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float metal_env = clamp(0.46 + 0.24 * abs(w_refl.y - 0.06) + 0.12 * wnrm.y + 0.18 * pow(max(ndv, 0.0), 1.8), 0.16, 0.94);

	vec2 p = pat(t, is_top, metal_env);
	vec2 px = pat(t + vec2(1.0, 0.0), is_top, metal_env);
	vec2 py = pat(t + vec2(0.0, 1.0), is_top, metal_env);

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);

	if (pattern == 21 && p.x < -0.5) {
		ALBEDO = vec3(0.05, 0.052, 0.06) * (1.0 - wet * 0.35);
		ROUGHNESS = 0.97;
		SPECULAR = 0.03;
	} else {
		float big = vnoise(wpos.xz * 0.11 + vec2(wpos.y * 0.07));
		vec3 col;
		if ((pattern == 21 && p.x < 0.12) || (pattern == 24 && p.x < 0.20) || (pattern == 25 && p.x < 0.14)) {
			col = c0;
		} else if (pattern == 22 && p.x > 0.85) {
			col = c3;
		} else if (pattern == 22) {
			float rv22 = clamp(p.x + (big - 0.5) * 0.10, 0.02, 0.73);
			col = ramp4(rv22, c0, c1, c2, c3);
		} else {
			float rv = clamp(p.x + (big - 0.5) * 0.12, 0.0, 0.99);
			col = ramp4(rv, c0, c1, c2, c3);
		}
		if (moss > 0.001) {
			float m_mask = vnoise(t * 0.09 + vec2(31.7, 12.3)) * clamp(0.4 + 0.6 * up_w, 0.0, 1.0);
			if (m_mask > (1.0 - moss * 0.65)) {
				col = mix(col, vec3(0.20, 0.32, 0.16), 0.65);
			}
		}
		col *= COLOR.rgb;
		ALBEDO = col * (1.0 - wet * 0.35);
		if (pattern == 22 && p.x > 0.85) {
			ROUGHNESS = clamp(mix(0.90, 0.18, wet), 0.05, 1.0);
			SPECULAR = mix(0.10, 0.45, wet);
		} else {
			ROUGHNESS = clamp(mix(rough, 0.12, wet), 0.04, 1.0);
			SPECULAR = mix(spec, 0.58, wet);
		}
	}

	if (emissive > 0.0) {
		EMISSION = emit_color * emissive * (0.85 + 0.30 * clamp(p.x, 0.0, 1.0));
	}

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (px.y - p.y) + B * (py.y - p.y)) * bump);
}
"""


static func clear_caches() -> void:
	_mats = {}
	_paver_shader = null
	_hex_shader = null
	_concrete_shader = null
	_arch_shader = null
	_shader = null


static func _get_paver_shader() -> Shader:
	if _paver_shader == null:
		_paver_shader = Shader.new()
		_paver_shader.code = PAVER_SHADER_CODE
	return _paver_shader


static func _paver_mat(cols: Array, mortar_cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = _get_paver_shader()
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for j: int in 3:
		mt.set_shader_parameter("m%d" % j, Color.html(mortar_cols[j]))
	for k: Variant in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


static func _get_hex_paver_shader() -> Shader:
	if _hex_shader == null:
		_hex_shader = Shader.new()
		_hex_shader.code = HEX_PAVER_SHADER_CODE
	return _hex_shader


static func _hex_paver_mat(opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = _get_hex_paver_shader()
	mt.set_shader_parameter("texel", TEXEL)
	var ochre_cols: Array[String] = ["#46382c", "#5f4c3a", "#7a634a", "#93795c"]
	var red_cols: Array[String] = ["#402626", "#583431", "#71443d", "#89564c"]
	var joint_cols: Array[String] = ["#3c2c25", "#554035", "#826a56"]
	for i: int in 4:
		mt.set_shader_parameter("y%d" % i, Color.html(ochre_cols[i]))
		mt.set_shader_parameter("r%d" % i, Color.html(red_cols[i]))
	for j: int in 3:
		mt.set_shader_parameter("j%d" % j, Color.html(joint_cols[j]))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if (val is String) and (val as String).begins_with("#"):
			mt.set_shader_parameter(k, Color.html(val as String))
		else:
			mt.set_shader_parameter(k, val)
	return mt


static func _get_concrete_shader() -> Shader:
	if _concrete_shader == null:
		_concrete_shader = Shader.new()
		_concrete_shader.code = CONCRETE_SHADER_CODE
	return _concrete_shader


static func _cmat(cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = _get_concrete_shader()
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if String(k) == "joint_step":
			mt.set_shader_parameter("course", val)
		elif (val is String) and (val as String).begins_with("#"):
			mt.set_shader_parameter(k, Color.html(val as String))
		else:
			mt.set_shader_parameter(k, val)
	return mt


static func _get_arch_shader() -> Shader:
	if _arch_shader == null:
		_arch_shader = Shader.new()
		_arch_shader.code = ARCH_SHADER_CODE
	return _arch_shader


static func _amat(mode: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = _get_arch_shader()
	mt.set_shader_parameter("mode", mode)
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if (val is String) and (val as String).begins_with("#"):
			mt.set_shader_parameter(k, Color.html(val as String))
		else:
			mt.set_shader_parameter(k, val)
	return mt


static func _get_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = EXT_SURF_SHADER_CODE
	return _shader


static func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	if pattern == 14 and not opts.has("emit_color"):
		return _cmat(cols, opts)
	var mt := ShaderMaterial.new()
	mt.shader = _get_shader() if (pattern >= 20 or opts.has("emit_color")) else SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if (val is String) and (val as String).begins_with("#"):
			mt.set_shader_parameter(k, Color.html(val as String))
		else:
			mt.set_shader_parameter(k, val)
	return mt


static func materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats.duplicate()
	var da_mai_do_mat: ShaderMaterial = _amat(
		1,
		["#6e2c24", "#8c3b2f", "#ab4c3c", "#c7634f"],
		{"aux0": "#ead8c3", "aux1": "#bfa99c", "aux2": "#4a1c17", "chip_density": 0.44, "rough": 0.38, "spec": 0.48, "bump": 0.06}
	)
	var da_mai_vang_mat: ShaderMaterial = _amat(
		1,
		["#966b22", "#b8862e", "#d6a13e", "#ecc05c"],
		{"aux0": "#f7ebd0", "aux1": "#9e7b42", "aux2": "#5c3f18", "chip_density": 0.44, "rough": 0.36, "spec": 0.50, "bump": 0.06}
	)
	var gach_hl_mat: ShaderMaterial = _amat(
		2,
		["#a68f6f", "#bca684", "#d2bd9a", "#e6d3b4"],
		{"aux0": "#a38f75", "course": 12.8, "rough": 0.40, "spec": 0.46, "bump": 0.08}
	)
	var da_che_mat: ShaderMaterial = _amat(
		3,
		["#35373c", "#4d5056", "#676a6f", "#848688"],
		{"aux0": "#6e6c68", "course": 4.0, "block_w": 9.0, "rough": 0.82, "spec": 0.22, "bump": 0.42}
	)
	var gach_len_mat: ShaderMaterial = _amat(
		4,
		["#5e302a", "#7d4137", "#9c5546", "#b86d5b"],
		{"aux0": "#4d2722", "course": 12.8, "rough": 0.38, "spec": 0.48, "bump": 0.10}
	)
	var gach_luc_giac: ShaderMaterial = _hex_paver_mat()
	var be_tong_the_thao: ShaderMaterial = _cmat(
		["#7b7974", "#928f88", "#a9a59d", "#bfbbb1"],
		{"course": 112.0, "agg_strength": 0.028, "rough": 0.88, "spec": 0.18, "bump": 0.22}
	)
	var san_bong_chuyen: ShaderMaterial = _smat(
		24,
		["#1c3d6e", "#265391", "#346bb3", "#4d86ce"],
		{"course": 128.0, "rough": 0.74, "spec": 0.26, "bump": 0.07}
	)
	_mats = {
		# --- Nhóm thực địa Góc 03 & Góc 04 (8 bệ đầu tiên không trùng bí danh cho Web Inspector showcase) ---
		"da_mai_do": da_mai_do_mat,
		"da_mai_vang": da_mai_vang_mat,
		"gach_hanh_lang_kem": gach_hl_mat,
		"da_che_chan_tuong": da_che_mat,
		"gach_len_tuong": gach_len_mat,
		"inox_bong": _smat(20, ["#727b86", "#9da6b3", "#cbd3de", "#f4f8fc"], {"rough": 0.17, "spec": 0.94, "bump": 0.035}),
		"tam_dan_muong": _smat(21, ["#504c44", "#706a5e", "#91897a", "#b0a796"], {"course": 0.0, "rough": 0.88, "spec": 0.15, "bump": 0.28}),
		"bo_via_son_vang": _smat(24, ["#8a5628", "#b87936", "#dc9e4c", "#f3c374"], {"course": 48.0, "rough": 0.80, "spec": 0.22, "bump": 0.12}),
		"san_bong_chuyen_xanh": san_bong_chuyen,
		"san_bong_chuyen_xanh_sang": _smat(24, ["#1d5494", "#266ebe", "#3688de", "#52a3f2"], {"course": 128.0, "rough": 0.72, "spec": 0.28, "bump": 0.07}),
		"vach_son_trang_san": _smat(24, ["#bec3cb", "#d7dce2", "#eceff2", "#fbfcfa"], {"course": 0.0, "rough": 0.76, "spec": 0.24, "bump": 0.04}),
		"bantran_bong_den": _smat(
			11,
			["#dedad2", "#ece8df", "#f7f4ec", "#fffffa"],
			{"rough": 0.22, "spec": 0.62, "bump": 0.03, "emissive": 0.38, "emit_color": Color(1.0, 0.94, 0.80)}
		),

		# --- Nhóm 1: Kiến trúc 3 lầu (Tòa chữ U & Tòa thẳng bên trái) ---
		"tuong_kem": _smat(26, ["#baa98e", "#d1c1a3", "#e6d8ba", "#f6edd6"], {"rough": 0.86, "spec": 0.18, "bump": 0.06}),
		"tuong_kem_dam": _smat(26, ["#ad8f7c", "#c4a692", "#dabda8", "#eed4c2"], {"rough": 0.85, "spec": 0.20, "bump": 0.06}),
		"seno_kem_hong": _smat(11, ["#b88f80", "#cca596", "#e0bcb0", "#f1d4ca"], {"rough": 0.86, "spec": 0.20, "bump": 0.06}),
		"cot_trang": _smat(11, ["#cfd4de", "#dfe3ea", "#eef0f4", "#fbfaf7"], {"rough": 0.80, "spec": 0.26, "bump": 0.05}),
		"gach_op_cam": _smat(22, ["#985334", "#ba6c41", "#d88752", "#968a7c"], {"course": 4.0, "rough": 0.62, "spec": 0.30, "bump": 0.36, "moss": 0.0}),
		"mai_ngoi_do": _smat(23, ["#5e2024", "#8f332b", "#b94b3a", "#da6d50"], {"rough": 0.62, "spec": 0.28, "bump": 0.46, "moss": 0.0}),
		"kinh_cua": _smat(9, ["#122236", "#1e3652", "#305072", "#52789e"], {"rough": 0.22, "spec": 0.78, "bump": 0.05, "emissive": 0.0}),
		"cua_xanh_xam": _smat(11, ["#627588", "#798ea2", "#94a9bc", "#b2c6d6"], {"rough": 0.48, "spec": 0.45, "bump": 0.06}),
		"lan_can_sat": _smat(20, ["#757e8b", "#9ca5b3", "#c6ceda", "#eef3f8"], {"rough": 0.22, "spec": 0.89, "bump": 0.035}),
		"bac_tam_cap": _smat(25, ["#776c5d", "#948876", "#b1a38f", "#cdc0ab"], {"course": 48.0, "rough": 0.50, "spec": 0.38, "bump": 0.10}),

		# --- Nhóm 2: Sân gạch vuông 40x40cm, lối đi lục giác tự chèn, đường bê tông & sân thể thao ---
		"gach_do_san": _paver_mat(
			["#844535", "#a85d46", "#c67659", "#db8f6f"],
			["#534842", "#6b5e56", "#82746a"],
			{"tile_px": 13.0, "rough": 0.74, "spec": 0.28, "bump": 0.86, "wear": 0.11}
		),
		"gach_via_he_do": _paver_mat(
			["#7e4334", "#a15a44", "#be7257", "#d48b6d"],
			["#574c45", "#70635a", "#88796e"],
			{"tile_px": 13.0, "rough": 0.78, "spec": 0.24, "bump": 0.82, "wear": 0.14}
		),
		"gach_do_loi_di": gach_luc_giac,
		"gach_luc_giac_tu_chen": gach_luc_giac,
		"xi_mang_xam": _cmat(
			["#73716c", "#8a8780", "#a09d95", "#b5b1a7"],
			{"course": 96.0, "agg_strength": 0.032, "rough": 0.90, "spec": 0.16, "bump": 0.22}
		),
		"be_tong_san_the_thao": be_tong_the_thao,
		"san_the_thao_xanh": san_bong_chuyen,
		"nhua_duong": _smat(14, ["#3a3b40", "#484a50", "#585a60", "#6a6c72"], {"course": 0.0, "rough": 0.90, "spec": 0.16, "bump": 0.06}),
		"vien_trang_san": _smat(11, ["#b8bcc2", "#ccd0d6", "#dfe2e6", "#f0f1f0"], {"rough": 0.78, "spec": 0.24, "bump": 0.02}),
		"bo_via_da": _cmat(
			["#4a4746", "#5e5a58", "#75706c", "#8c8680"],
			{"course": 24.0, "agg_strength": 0.020, "rough": 0.84, "spec": 0.20, "bump": 0.18}
		),
		"co_bon_cay": _smat(0, ["#264e32", "#396b38", "#528a42", "#72ab52"], {"rough": 0.92, "spec": 0.16, "bump": 0.22}),

		# --- Nhóm 3: Nhà xe mái tôn đỏ nâu, cổng chính, nhà bảo vệ & hàng rào ---
		"mai_nha_xe_hong": _smat(12, ["#4a2224", "#6c312e", "#8e433c", "#ad5a4e"], {"rough": 0.56, "spec": 0.35, "bump": 0.42}),
		"gam_ton_xam": _smat(12, ["#565c66", "#6e7580", "#88909c", "#a4acb8"], {"rough": 0.44, "spec": 0.55, "bump": 0.30}),
		"khung_thep_xam": _smat(11, ["#484e58", "#606773", "#7c8490", "#9aa2ae"], {"rough": 0.44, "spec": 0.62, "bump": 0.08}),
		"bang_cong_xanh": _smat(11, ["#1c4678", "#275d9b", "#3576bd", "#5293d8"], {"rough": 0.50, "spec": 0.46, "bump": 0.04}),
		"tuong_trang_cong": _smat(11, ["#c4beb6", "#d6d0c7", "#e7e2d9", "#f6f2ea"], {"rough": 0.84, "spec": 0.22, "bump": 0.05}),
		"hang_rao_sat": _smat(11, ["#222630", "#323744", "#464c5a", "#606776"], {"rough": 0.44, "spec": 0.60, "bump": 0.08}),

		# --- Nhóm bí danh đồng bộ cho các tòa nhà (đặt cuối để không trùng 8 bệ showcase đầu) ---
		"da_mai_do_nau": da_mai_do_mat,
		"da_mai_vang_nghe": da_mai_vang_mat,
		"gach_lat_hanh_lang": gach_hl_mat,
		"gach_lat_sanh_kem": gach_hl_mat,
		"gach_lat_kem": gach_hl_mat,
		"len_chan_tuong": gach_len_mat,
		"len_tuong_nau_do": gach_len_mat,
		"op_chan_da_xam": da_che_mat,
	}
	return _mats.duplicate()


func get_materials() -> Dictionary:
	return materials()
