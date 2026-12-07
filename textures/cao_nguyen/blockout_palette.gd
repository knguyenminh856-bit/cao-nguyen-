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

	// Shallow pressed terracotta grooves: circular ring around coin + 180-deg outer fan groove + 2 straight parallel leg grooves
	// Reserved tone 1.0 (c1) with gentle height 0.66 so intra-tile grooves NEVER drop to dark c0 or cause purple-black moire at distance!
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
			float coin_ao = (cx == 0 && cy == 0) ? 1.025 : ((cx == 1 && cy == 1) ? 0.965 : 1.00);
			float coin_h = (cx == 0 && cy == 0) ? 0.98 : ((cx == 1 && cy == 1) ? 0.93 : 0.96);
			return vec4(3.0, coin_h, 0.95, coin_ao);
		}
		bool groove = (qy >= 3)
			? ((r2 > 1.0 && r2 < 3.5) || (r2 > 8.8 && r2 < 11.6) || (qy == 4 && (qx == 0 || qx == 5)))
			: (qx == 1 || qx == 4 || r2 < 3.5);
		if (groove) {
			return vec4(1.0, 0.66, 0.42, 0.99);
		}
		// Corner spandrels outside the 180-deg semicircular arch
		if (qy >= 3 && r2 >= 11.6) {
			return vec4(2.0, 0.82 + perim_dh, 0.76, perim_ao * 0.97);
		}
		// Continuous 180-deg U-arch ribbon from straight outer legs (qx == 0, 5) up around curved arch crown (qy >= 4)
		bool curved_crown = (qy >= 4) || (qx == 0) || (qx == 5);
		if (curved_crown) {
			return vec4(3.0, 0.90 + perim_dh, 0.86, perim_ao);
		}
		return vec4(2.0, 0.85 + perim_dh, 0.80, perim_ao);
	}

	// Diagonal Caro Waffle Square quadrants (TR and BL): 4 solid 2x2 raised pads separated by shallow c1 grooves
	bool is_bl = (ix < 6);
	int gx = is_bl ? ix : (11 - ix);
	int gy = is_bl ? (iy - 6) : (5 - iy);
	if (gy == 0 || gy == 3 || gx == 2 || gx == 5) {
		return vec4(1.0, 0.66, 0.42, 0.99);
	}
	int sx = is_bl ? ((ix >= 3) ? (ix - 3) : ix) : ((ix >= 10) ? (ix - 10) : (ix - 7));
	int sy = is_bl ? ((iy >= 10) ? (iy - 10) : (iy - 7)) : ((iy >= 3) ? (iy - 3) : iy);
	float pad_ao = (sx == 0 && sy == 0) ? 1.025 : ((sx == 1 && sy == 1) ? 0.975 : 1.00);
	float pad_h = (sx == 0 && sy == 0) ? 0.90 : ((sx == 1 && sy == 1) ? 0.85 : 0.88);
	return vec4(2.0, pad_h + perim_dh, 0.84, pad_ao * perim_ao);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = (abs(onrm.y) > 0.55) ? opos.xz : face_uv(opos, onrm);
	vec2 uv_tx = uv * texel;
	vec2 fw_v = fwidth(uv_tx);
	float far_fade = smoothstep(0.52, 1.50, max(fw_v.x, fw_v.y));
	vec2 t = floor(uv_tx);
	vec4 s = paver_eval(t);
	float hx_p = paver_eval(t + vec2(1.0, 0.0)).y;
	float hx_m = paver_eval(t - vec2(1.0, 0.0)).y;
	float hy_p = paver_eval(t + vec2(0.0, 1.0)).y;
	float hy_m = paver_eval(t - vec2(0.0, 1.0)).y;

	float tp = max(tile_px, 8.0);
	vec2 cell = floor((t + vec2(0.001)) / tp);
	float big = vnoise(wpos.xz * 0.11 + vec2(wpos.y * 0.07)) - 0.5;
	vec3 tile_avg = mix(c2, c3, 0.28) * (1.0 + big * 0.07);
	vec3 col;
	if (s.x < -0.5) {
		float mv = clamp(0.52 + (vnoise(t * 0.18) - 0.5) * 0.34 + (hash12(t) - 0.5) * 0.16 + big * 0.10, 0.0, 0.99);
		vec3 m_col = (mv < 0.34 ? m0 : (mv < 0.70 ? m1 : m2)) * (s.x < -1.5 ? 0.93 : 1.0);
		col = mix(m_col, mix(m2, tile_avg, 0.72), far_fade);
	} else {
		vec3 base_c = (s.x < 0.5) ? c0 : ((s.x < 1.5) ? c1 : ((s.x < 2.5) ? c2 : c3));
		float tile_step = (floor(hash12(cell + vec2(3.7, 9.1)) * 4.0) - 1.5) / 1.5;
		float tile_mul = 1.0 + tile_step * (wear * 0.34) * (1.0 - far_fade * 0.65);
		float cloud_mul = 1.0 + big * 0.08;
		float fleck = (s.x > 0.5) ? ((floor(hash12(t * 1.31 + vec2(11.3, 5.7)) * 5.0) - 2.0) * 0.010 * (1.0 - far_fade)) : 0.0;
		vec3 near_col = base_c * mix(1.0, s.w, 1.0 - far_fade) * tile_mul * cloud_mul * (1.0 + fleck);
		col = mix(near_col, tile_avg * tile_mul, far_fade * 0.86);
	}

	float v_lum = clamp(dot(COLOR.rgb, vec3(0.3333)), 0.42, 1.0);
	float up_face = smoothstep(0.4, 0.8, wnrm.y);
	float ao = mix(clamp(v_lum / 0.78, 0.72, 1.0), mix(0.96, 1.03, clamp((v_lum - 0.55) / 0.45, 0.0, 1.0)), up_face);
	col *= ao;

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float groove_pool = (1.0 - s.z) * 0.22;
	float wet = clamp(wetness * (0.5 + 0.5 * up_w + groove_pool * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.34);
	float base_rough = mix(rough + 0.08, rough - 0.05, s.z);
	ROUGHNESS = clamp(mix(base_rough, mix(0.09, 0.16, s.z), wet), 0.05, 1.0);
	SPECULAR = mix(spec * mix(0.70, 1.12, s.z), 0.58, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_fade = 1.0 - far_fade * 0.85;
	float n_mask = (s.x < -0.5) ? 0.25 : 1.0;
	float dhx = (hx_p - hx_m) * 0.5 * n_mask;
	float dhy = (hy_p - hy_m) * 0.5 * n_mask;
	NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * (bump * bump_fade));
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
	vec2 uv = (abs(onrm.y) > 0.55) ? opos.xz : face_uv(opos, onrm);
	vec2 uv_tx = uv * texel;
	vec2 fw_h = fwidth(uv_tx);
	float hex_fade = smoothstep(0.60, 1.70, max(fw_h.x, fw_h.y));
	vec2 t = floor(uv_tx);
	float big = (vnoise(wpos.xz * 0.14 + vec2(wpos.y * 0.07)) - 0.5) * 0.09;
	vec4 p = hex_eval(t, big);
	float hx_p = hex_eval(t + vec2(1.0, 0.0), big).w;
	float hx_m = hex_eval(t - vec2(1.0, 0.0), big).w;
	float hy_p = hex_eval(t + vec2(0.0, 1.0), big).w;
	float hy_m = hex_eval(t - vec2(0.0, 1.0), big).w;

	vec3 hex_avg = mix(mix(y2, r2, 0.46), j1, 0.14);
	vec3 base_hex = mix(p.rgb, hex_avg, hex_fade * 0.72);
	float v_lum = dot(COLOR.rgb, vec3(0.333333));
	float ao_mul = clamp((v_lum - 0.14) / 0.69, 0.62, 1.00);
	float curb_dust = clamp((0.78 - v_lum) / 0.14, 0.0, 1.0);
	vec3 col = mix(base_hex, vec3(0.46, 0.35, 0.28), curb_dust * 0.18) * ao_mul;

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w + (1.0 - p.w) * 0.22 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = clamp(mix(rough, 0.14, wet), 0.05, 1.0);
	SPECULAR = mix(spec, 0.55, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float n_mask = step(0.10, p.w) * (1.0 - hex_fade * 0.85);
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

vec4 concrete_eval(vec2 t, float big, float detail_fade) {
	float step_px = (joint_step >= 0.0) ? joint_step : course;
	vec2 cell = vec2(0.0);
	float lip = 0.0;
	if (step_px >= 4.0) {
		cell = floor(t / step_px);
		vec2 lc = t - cell * step_px;
		if (min(lc.x, lc.y) < 0.5) {
			float j_var = vnoise(t * 0.12 + vec2(5.7, 2.3));
			vec3 jcol = mix(c0 * 0.72, mix(c0, c1, 0.30), j_var);
			if (lc.x < 0.5 && lc.y < 0.5) {
				jcol *= 0.90;
			}
			return vec4(jcol, 0.12);
		}
		float edge_dist = min(min(lc.x, step_px - lc.x), min(lc.y, step_px - lc.y));
		lip = (1.0 - smoothstep(1.0, 3.0, edge_dist)) * 0.032 * detail_fade;
	}

	float slab_var = (step_px >= 4.0) ? ((hash12(cell) - 0.5) * 0.065) : 0.0;
	float cloud = (vnoise(t * 0.065) - 0.5) * 0.09 * detail_fade;
	float med_patch = (vnoise(t * 0.20) - 0.5) * 0.045 * detail_fade;
	// Centered at 0.64 with smooth c1..c2..c3 blend so concrete NEVER drops into dark leopard-spot blotches
	float v_ramp = clamp(0.64 + slab_var + cloud + med_patch + big * 0.55 + lip, 0.51, 0.94);
	vec3 base_col = mix(c2, c3, clamp((v_ramp - 0.52) / 0.38, 0.0, 1.0));
	float pebble = (vnoise(t * 0.52) - 0.5) * 2.0 * detail_fade;
	float sand_step = (floor(hash12(t + vec2(17.3, 29.1)) * 3.0) - 1.0) * detail_fade;
	float agg_eff = agg_strength * clamp(bump / 0.16, 0.30, 1.00);
	vec3 col = base_col * (1.0 + (pebble * 0.55 + sand_step * 0.32) * agg_eff);
	float h = clamp(0.88 + lip * 0.7 + pebble * 0.035 + sand_step * 0.02, 0.24, 1.0);
	return vec4(col, h);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = (abs(onrm.y) > 0.55) ? opos.xz : face_uv(opos, onrm);
	vec2 uv_tx = uv * texel;
	vec2 fw_c = fwidth(uv_tx);
	float detail_fade = 1.0 - smoothstep(0.60, 1.65, max(fw_c.x, fw_c.y));
	vec2 t = floor(uv_tx);
	float big = (vnoise(wpos.xz * 0.08 + vec2(wpos.y * 0.05)) - 0.5) * 0.08;
	vec4 p = concrete_eval(t, big, detail_fade);
	float hx_p = concrete_eval(t + vec2(1.0, 0.0), big, detail_fade).w;
	float hx_m = concrete_eval(t - vec2(1.0, 0.0), big, detail_fade).w;
	float hy_p = concrete_eval(t + vec2(0.0, 1.0), big, detail_fade).w;
	float hy_m = concrete_eval(t - vec2(0.0, 1.0), big, detail_fade).w;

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
	float j_mask = step(0.20, p.w) * detail_fade;
	float dhx = (hx_p - hx_m) * 0.5 * j_mask;
	float dhy = (hy_p - hy_m) * 0.5 * j_mask;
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

vec4 eval_pat(vec2 t, float big, float chip_fade) {
	if (mode == 1) {
		// Smooth continuous granito binder (0% Tetris ramp4 blotches!) + crisp 1-texel mineral chips
		float n_base = (vnoise(t * 0.14) - 0.5) * 0.10;
		vec3 col = mix(c1, c2, clamp(0.64 + n_base + big * 0.45, 0.25, 0.92));
		float h = 0.89 + n_base * 0.05;
		if (chip_fade > 0.02 && hash12(t + vec2(17.0, 43.0)) < chip_density) {
			float kind = hash12(t * 1.37 + vec2(71.0, 19.0));
			float str = (0.30 + 0.16 * hash12(t + vec2(113.0, 57.0))) * chip_fade;
			if (kind < 0.44) {
				col = mix(col, aux0, str);
				h = mix(h, 0.93, chip_fade);
			} else if (kind < 0.74) {
				col = mix(col, aux1, str * 0.88);
				h = mix(h, 0.90, chip_fade);
			} else {
				col = mix(col, aux2, str * 0.86);
				h = mix(h, 0.85, chip_fade);
			}
		}
		return vec4(col, h);
	}

	if (mode == 2) {
		// Smooth flat glazed 40x40cm corridor ceramic tile + crisp 1-texel warm-grey grout (0% puffy sidewalk bevel)
		float cp = max(course, 4.0);
		bool gx = floor(t.x / cp) != floor((t.x - 1.0) / cp);
		bool gy = floor(t.y / cp) != floor((t.y - 1.0) / cp);
		if (gx || gy) {
			return vec4(mix(aux0, c2, 0.30) * ((gx && gy) ? 0.94 : 1.0), 0.80);
		}
		vec2 cell = floor(t / cp);
		float tile_var = (hash12(cell + vec2(5.0, 9.0)) - 0.5) * 0.06;
		float glaze = (vnoise(t * 0.18 + cell * 3.7) - 0.5) * 0.025;
		vec3 tcol = mix(c2, c3, clamp(0.46 + tile_var * 2.0 + big * 0.40, 0.10, 0.86)) * (1.0 + glaze);
		return vec4(clamp(tcol, vec3(0.0), vec3(1.0)), 0.92);
	}

	if (mode == 3) {
		// Authentic split-granite plinth: larger courses, dark recessed cement mortar & smooth multi-texel split facets
		float ch = max(course, 4.0);
		float row = floor(t.y / ch);
		float ly = t.y - row * ch;
		float bw = max(block_w, 7.0) + floor(hash12(vec2(row, 7.0)) * 3.0);
		float sx = t.x + mod(row, 2.0) * floor(bw * 0.5);
		float col_i = floor(sx / bw);
		float lx = sx - col_i * bw;
		if (ly < 1.0 || lx < 1.0) {
			float jn = (vnoise(t * 0.25) - 0.5) * 0.08;
			return vec4(clamp(mix(aux0, c0, 0.30) * (1.0 + jn), vec3(0.0), vec3(1.0)), 0.10);
		}
		vec2 sid = vec2(col_i, row);
		float stone_var = (hash12(sid + vec2(13.0, 29.0)) - 0.5) * 0.24;
		float cleave = (vnoise(t * vec2(0.32, 0.42) + sid * 2.3) - 0.5) * 0.22;
		float pitch = min(min(ly, ch - ly) / (0.45 * ch), min(lx, bw - lx) / 2.4);
		float sv = 0.56 + stone_var + cleave + big * 0.6;
		float sh = clamp(0.46 + 0.48 * clamp(pitch, 0.0, 1.0) + cleave * 0.16, 0.32, 1.0);
		if (ly < 2.0) {
			sv += 0.11;
		} else if (ly > ch - 1.4) {
			sv -= 0.11;
		}
		if (lx < 1.8) {
			sv += 0.04;
		} else if (lx > bw - 1.4) {
			sv -= 0.06;
		}
		vec3 scol = (sv < 0.42) ? mix(c0, c1, clamp(sv / 0.42, 0.0, 1.0)) : ((sv < 0.72) ? mix(c1, c2, (sv - 0.42) / 0.30) : mix(c2, c3, clamp((sv - 0.72) / 0.28, 0.0, 1.0)));
		return vec4(scol, sh);
	}

	// Mode 4: 12cm glazed skirting tile — ONLY vertical 40cm joints (0% horizontal mid-strip mortar!)
	float cp4 = max(course, 4.0);
	bool vjoint = floor(t.x / cp4) != floor((t.x - 1.0) / cp4);
	if (vjoint) {
		return vec4(mix(aux0, c0, 0.30), 0.58);
	}
	float seg = floor(t.x / cp4);
	float lx4 = t.x - seg * cp4;
	float tj4 = (hash12(vec2(seg, 17.0)) - 0.5) * 0.08;
	float gn4 = (vnoise(t * 0.20 + vec2(seg * 2.9, 1.7)) - 0.5) * 0.07;
	float edge4 = (lx4 < 1.8) ? 0.04 : ((lx4 > cp4 - 1.4) ? -0.04 : 0.0);
	float h4 = (lx4 < 1.8 || lx4 > cp4 - 1.4) ? 0.85 : 0.92;
	float tv4 = clamp(0.58 + tj4 * 1.8 + gn4 * 1.3 + edge4 * 1.8 + big * 0.45, 0.10, 0.95);
	return vec4(mix(c1, c2, tv4 * 0.65) + (c3 - c2) * max(tv4 - 0.55, 0.0) * 0.6, h4);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 uv_tx = uv * texel;
	vec2 fw_a = fwidth(uv_tx);
	float chip_fade = 1.0 - smoothstep(0.55, 1.45, max(fw_a.x, fw_a.y));
	vec2 t = floor(uv_tx);
	float big = (vnoise(wpos.xz * 0.12 + vec2(wpos.y * 0.07)) - 0.5) * 0.08;
	vec4 p = eval_pat(t, big, chip_fade);
	float hx_p = eval_pat(t + vec2(1.0, 0.0), big, chip_fade).w;
	float hx_m = eval_pat(t - vec2(1.0, 0.0), big, chip_fade).w;
	float hy_p = eval_pat(t + vec2(0.0, 1.0), big, chip_fade).w;
	float hy_m = eval_pat(t - vec2(0.0, 1.0), big, chip_fade).w;

	vec3 col = p.rgb * COLOR.rgb;
	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.34);
	float is_grout = ((mode == 2 && p.w < 0.85) || (mode == 3 && p.w < 0.22) || (mode == 4 && p.w < 0.68)) ? 1.0 : 0.0;
	float grout_rough_target = (mode == 3) ? 0.90 : 0.58;
	float grout_spec_target = (mode == 3) ? 0.14 : (spec * 0.68);
	float base_rough = mix(rough, max(rough, grout_rough_target), is_grout);
	float base_spec = mix(spec, min(spec, grout_spec_target), is_grout);
	ROUGHNESS = clamp(mix(base_rough, 0.11, wet), 0.04, 1.0);
	SPECULAR = mix(base_spec, 0.62, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	// Lock flat normal inside recessed mortar joints so grout lines never glow with false bevel highlights
	float n_mask = (1.0 - is_grout) * chip_fade;
	float dhx = (hx_p - hx_m) * 0.5 * n_mask;
	float dhy = (hy_p - hy_m) * 0.5 * n_mask;
	NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * bump);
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
		float brush = (vnoise(t * vec2(0.14, 0.05)) - 0.5) * 0.06 + (hash12(vec2(floor(t.x * 0.25), t.y)) - 0.5) * 0.025;
		float v20 = clamp(metal_env + brush, 0.06, 0.97);
		return vec2(v20, 0.65 + brush * 0.18);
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
			float slab_v = 0.62 + (hash12(cell) - 0.5) * 0.12 + (vnoise(t * 0.14) - 0.5) * 0.10 + (hash12(t) - 0.5) * 0.05;
			if (rim) {
				slab_v -= 0.05;
			}
			return vec2(clamp(slab_v, 0.52, 0.94), rim ? 0.74 : 0.92);
		}
		float trowel = vnoise(t * vec2(0.24, 0.09)) * 0.36 + vnoise(t * 0.08) * 0.38 + hash12(t) * 0.26;
		float damp = smoothstep(0.64, 0.86, vnoise(t * 0.065 + vec2(4.3, 9.1)));
		float sv = clamp(0.64 + (trowel - 0.5) * 0.24 - damp * 0.08, 0.51, 0.93);
		return vec2(sv, 0.72 + trowel * 0.20);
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
			return vec2(0.92, 0.15);
		}
		// Uniform per-brick kiln tone (0% intra-brick dark cloud blotches!)
		float tone = hash12(vec2(col_i, row) + vec2(5.3, 11.7));
		float bev = (ly < 1.7) ? 0.03 : ((ly > ch - 0.9) ? -0.03 : 0.0);
		float grain22 = (hash12(t + vec2(3.1, 7.9)) - 0.5) * 0.035;
		float v = clamp(0.18 + tone * 0.48 + bev + grain22, 0.06, 0.70);
		float h = clamp(0.62 + 0.38 * clamp(min(min(ly, ch - ly), min(lx, bw - lx)) / 1.4, 0.0, 1.0), 0.48, 1.0);
		return vec2(v, h);
	}
	if (pattern == 23) {
		float row = floor(t.y / 7.0);
		float ly = t.y - row * 7.0;
		float wave = sin(t.x * 1.256637) * 0.5 + 0.5;
		float crest = pow(max(wave, 0.0), 1.25);
		float tile_j = (hash12(vec2(floor(t.x / 5.0), row)) - 0.5) * 0.12;
		float v = 0.26 + crest * 0.50 + tile_j + (ly > 5.6 ? -0.26 : (ly < 1.0 ? 0.08 : 0.0));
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
		return vec2(clamp(0.64 + (cloud - 0.5) * 0.20 + grain * 0.05, 0.52, 0.94), 0.84 + cloud * 0.08);
	}
	if (pattern == 25) {
		if (course >= 8.0 && (mod(t.x, course) < 1.0 || mod(t.y, course) < 1.0)) {
			return vec2(0.10, 0.30);
		}
		float base_n = (vnoise(t * 0.12) - 0.5) * 0.10;
		float chip_h = hash12(t + vec2(19.3, 41.7));
		float chip = (chip_h < 0.14) ? 0.14 : ((chip_h > 0.88) ? -0.10 : 0.0);
		return vec2(clamp(0.64 + base_n + chip, 0.51, 0.94), 0.86 + chip * 0.14);
	}
	if (pattern == 26) {
		// Ultra-clean roller-painted architectural plaster (tuong_kem & tuong_kem_dam: 0% dark peeling stains!)
		float roller = vnoise(t * 0.055);
		float micro = hash12(t) - 0.5;
		return vec2(clamp(0.62 + (roller - 0.5) * 0.14 + micro * 0.03, 0.51, 0.96), 0.88 + roller * 0.04);
	}
	if (pattern == 27) {
		// Fine 32-texel/u HD-2D manicured turf grass (0% large camo/plaster blobs from pattern 0!)
		float tuft = vnoise(t * vec2(0.45, 0.32)) * 0.55 + vnoise(t * 0.14) * 0.45;
		float blade = hash12(t + vec2(11.3, 5.7)) - 0.5;
		float gv = clamp(0.56 + (tuft - 0.5) * 0.34 + blade * 0.16, 0.12, 0.94);
		return vec2(gv, 0.70 + tuft * 0.18 + blade * 0.06);
	}
	float cloud11 = vnoise(t * 0.12);
	float grain11 = hash12(t) - 0.5;
	return vec2(clamp(0.64 + (cloud11 - 0.5) * 0.14 + grain11 * 0.04, 0.52, 0.95), 0.86 + cloud11 * 0.05);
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
	float metal_env = clamp(0.44 + 0.25 * abs(w_refl.y - 0.06) + 0.13 * wnrm.y + 0.20 * pow(max(ndv, 0.0), 1.8), 0.12, 0.96);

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
		float big = vnoise(wpos.xz * 0.10 + vec2(wpos.y * 0.06));
		vec3 col;
		if ((pattern == 21 && p.x < 0.12) || (pattern == 24 && p.x < 0.20) || (pattern == 25 && p.x < 0.14)) {
			col = c0;
		} else if (pattern == 20) {
			// Continuous 4-stop metallic cylindrical reflection gradient (0% hard contour stripes!)
			float rv20 = clamp(p.x + (big - 0.5) * 0.04, 0.0, 1.0);
			col = (rv20 < 0.34) ? mix(c0, c1, rv20 / 0.34) : ((rv20 < 0.68) ? mix(c1, c2, (rv20 - 0.34) / 0.34) : mix(c2, c3, (rv20 - 0.68) / 0.32));
		} else if (pattern == 22 && p.x > 0.85) {
			col = c3 * (0.97 + (hash12(t + vec2(9.1, 4.7)) - 0.5) * 0.05);
		} else if (pattern == 22) {
			// Smooth per-brick terracotta hue without macro cloud crossing ramp4 thresholds inside a brick
			float bt = clamp((p.x - 0.08) / 0.60, 0.0, 1.0);
			col = (bt < 0.50) ? mix(c0, c1, bt * 2.0) : mix(c1, c2, (bt - 0.50) * 2.0);
			col *= (0.97 + big * 0.06);
		} else if (pattern == 25) {
			float bt25 = clamp((p.x - 0.50) / 0.44 + (big - 0.5) * 0.14, 0.0, 1.0);
			col = mix(c1, c3, bt25);
		} else if (pattern == 26) {
			// Smooth warm butter-cream plaster blend strictly between c2 and c3 (0% dark stains!)
			float bt26 = clamp(0.56 + (p.x - 0.62) * 1.4 + (big - 0.5) * 0.14, 0.08, 0.96);
			col = mix(c2, c3, bt26);
		} else if (pattern == 27) {
			float gt27 = clamp(p.x + (big - 0.5) * 0.10, 0.0, 1.0) * 3.0;
			col = (gt27 < 1.0) ? mix(c0, c1, gt27) : ((gt27 < 2.0) ? mix(c1, c2, gt27 - 1.0) : mix(c2, c3, gt27 - 2.0));
		} else {
			float rv = clamp(p.x + (big - 0.5) * 0.08, 0.0, 0.99);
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
	float n22_mask = (pattern == 22 && p.x > 0.85) ? 0.0 : 1.0;
	NORMAL = normalize(NORMAL - (T * (px.y - p.y) + B * (py.y - p.y)) * (bump * n22_mask));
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
	var ochre_cols: Array[String] = ["#5a4736", "#755d47", "#907459", "#a98b6d"]
	var red_cols: Array[String] = ["#54322d", "#6f433c", "#8a554b", "#a3695d"]
	var joint_cols: Array[String] = ["#4a382e", "#664f41", "#8f7560"]
	for i: int in 4:
		mt.set_shader_parameter("y%d" % i, Color.html(ochre_cols[i]))
		mt.set_shader_parameter("r%d" % i, Color.html(red_cols[i]))
	for j: int in 3:
		mt.set_shader_parameter("j%d" % j, Color.html(joint_cols[j]))
	mt.set_shader_parameter("bump", 0.32)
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
		["#733026", "#914033", "#ae5241", "#c86954"],
		{"aux0": "#ead9c5", "aux1": "#c2ab9b", "aux2": "#4d201a", "chip_density": 0.72, "rough": 0.34, "spec": 0.52, "bump": 0.025}
	)
	var da_mai_vang_mat: ShaderMaterial = _amat(
		1,
		["#946a22", "#b5842e", "#d29e3d", "#e8bd5a"],
		{"aux0": "#f5e7ca", "aux1": "#96723a", "aux2": "#5e4118", "chip_density": 0.72, "rough": 0.33, "spec": 0.54, "bump": 0.025}
	)
	var gach_hl_mat: ShaderMaterial = _amat(
		2,
		["#ad936e", "#c5ab84", "#dcc49e", "#efe0bf"],
		{"aux0": "#8e785e", "course": 12.8, "rough": 0.34, "spec": 0.50, "bump": 0.04}
	)
	var da_che_mat: ShaderMaterial = _amat(
		3,
		["#424346", "#5a5b5e", "#747578", "#909092"],
		{"aux0": "#323336", "course": 6.0, "block_w": 13.0, "rough": 0.84, "spec": 0.20, "bump": 0.36}
	)
	var gach_len_mat: ShaderMaterial = _amat(
		4,
		["#63342d", "#82453b", "#a15a4b", "#bd7260"],
		{"aux0": "#4d2722", "course": 12.8, "rough": 0.38, "spec": 0.48, "bump": 0.08}
	)
	var gach_luc_giac: ShaderMaterial = _hex_paver_mat()
	var be_tong_the_thao: ShaderMaterial = _cmat(
		["#7c7a74", "#8e8b84", "#a19e96", "#b3afa6"],
		{"course": 112.0, "agg_strength": 0.014, "rough": 0.88, "spec": 0.18, "bump": 0.08}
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
		"tuong_kem": _smat(26, ["#c8b89e", "#ddd0b8", "#eee3cd", "#f9f2e2"], {"rough": 0.86, "spec": 0.18, "bump": 0.03}),
		"tuong_kem_dam": _smat(26, ["#bc9e89", "#d2b6a2", "#e5ccba", "#f4e0d1"], {"rough": 0.85, "spec": 0.20, "bump": 0.03}),
		"seno_kem_hong": _smat(26, ["#bc9384", "#d0aa9b", "#e3c1b5", "#f3d8ce"], {"rough": 0.85, "spec": 0.20, "bump": 0.03}),
		"cot_trang": _smat(26, ["#d2d7e0", "#e2e6ed", "#f0f2f6", "#fcfbf8"], {"rough": 0.80, "spec": 0.26, "bump": 0.025}),
		"gach_op_cam": _smat(22, ["#965033", "#b86940", "#d68552", "#cfc6b8"], {"course": 3.4, "rough": 0.66, "spec": 0.28, "bump": 0.24, "moss": 0.0}),
		"mai_ngoi_do": _smat(23, ["#5e2024", "#8f332b", "#b94b3a", "#da6d50"], {"rough": 0.62, "spec": 0.28, "bump": 0.42, "moss": 0.0}),
		"kinh_cua": _smat(9, ["#122236", "#1e3652", "#305072", "#52789e"], {"rough": 0.22, "spec": 0.78, "bump": 0.04, "emissive": 0.0}),
		"cua_xanh_xam": _smat(26, ["#66798c", "#7d92a5", "#97acbf", "#b4c8d8"], {"rough": 0.46, "spec": 0.45, "bump": 0.03}),
		"lan_can_sat": _smat(20, ["#757e8b", "#9ca5b3", "#c6ceda", "#eef3f8"], {"rough": 0.20, "spec": 0.90, "bump": 0.03}),
		"bac_tam_cap": _smat(25, ["#7b7061", "#988c7a", "#b4a793", "#cfc3af"], {"course": 48.0, "rough": 0.50, "spec": 0.38, "bump": 0.08}),

		# --- Nhóm 2: Sân gạch vuông 40x40cm, lối đi lục giác tự chèn, đường bê tông & sân thể thao ---
		"gach_do_san": _paver_mat(
			["#7c3e29", "#b05a3a", "#c56643", "#d16f4a"],
			["#683524", "#783e2a", "#884832"],
			{"tile_px": 13.0, "rough": 0.85, "spec": 0.17, "bump": 0.26, "wear": 0.08}
		),
		"gach_via_he_do": _paver_mat(
			["#763b27", "#aa5638", "#bf6240", "#cb6b48"],
			["#633322", "#733c29", "#834530"],
			{"tile_px": 13.0, "rough": 0.86, "spec": 0.16, "bump": 0.25, "wear": 0.10}
		),
		"gach_do_loi_di": gach_luc_giac,
		"gach_luc_giac_tu_chen": gach_luc_giac,
		"xi_mang_xam": _cmat(
			["#7e7a73", "#908b83", "#a29c93", "#b3ada2"],
			{"course": 96.0, "agg_strength": 0.016, "rough": 0.90, "spec": 0.15, "bump": 0.11}
		),
		"be_tong_san_the_thao": be_tong_the_thao,
		"san_the_thao_xanh": san_bong_chuyen,
		"nhua_duong": _smat(14, ["#42403d", "#504e4a", "#605d59", "#706d68"], {"course": 0.0, "rough": 0.91, "spec": 0.14, "bump": 0.05}),
		"vien_trang_san": _smat(26, ["#c0c3c8", "#d2d5d9", "#e3e5e8", "#f2f2ef"], {"rough": 0.78, "spec": 0.24, "bump": 0.02}),
		"bo_via_da": _cmat(
			["#5c5854", "#706b66", "#857f79", "#99938c"],
			{"course": 48.0, "agg_strength": 0.014, "rough": 0.85, "spec": 0.18, "bump": 0.12}
		),
		"co_bon_cay": _smat(27, ["#2f5228", "#3e6732", "#4f7b3d", "#618e48"], {"rough": 0.92, "spec": 0.12, "bump": 0.12}),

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
