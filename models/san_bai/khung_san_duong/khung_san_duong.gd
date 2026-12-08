@tool
extends "res://hd2d/core/gen.gd"
## Vòng 2/3 — Khung Sân Gạch Đỏ & Mương Đan Thoát Nước Vát Khuôn Đúc, Lối Đi Gạch Lục Giác Tự Chèn Khu Tây,
## Sân Thể Dục Chữ L (Bóng Rổ Cam + 2 Sân Bóng Chuyền Xám Trên Nền Xanh Dương) & Lối Đi Gạch Đỏ Khu Tây
## (1 u = 1 m = 32 texels, 100% gl_compatibility / WebGL2, 0% chồng mặt đồng phẳng).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const WALK_OPEN_PTS := [
	Vector2(-15.80, -25.20),
	Vector2(-35.60, -30.50),
	Vector2(-45.572, 12.70),
	Vector2(-35.60, 21.15),
	Vector2(-6.625, 21.15),
	Vector2(-6.625, 3.30),
]

const GATE2_Z0 := 11.90
const GATE2_Z1 := 13.50
const X_COURT_EAST := -46.400
const CENTRAL_BRANCH_Z := -11.55
const CENTRAL_BRANCH_X_EAST := -16.930

const TAM_DAN_MUONG_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.431, 0.416, 0.384);
uniform vec3 c1 : source_color = vec3(0.557, 0.537, 0.498);
uniform vec3 c2 : source_color = vec3(0.678, 0.655, 0.608);
uniform vec3 c3 : source_color = vec3(0.784, 0.761, 0.706);
uniform float texel = 32.0;
uniform float rough = 0.87;
uniform float spec = 0.16;
uniform float bump = 0.24;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 opos;
varying vec3 onrm;
varying vec4 v_slab_rect;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	opos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	onrm = NORMAL;
	v_slab_rect = vec4(UV, UV2);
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

vec2 slab_pat(vec2 t) {
	float trowel = (vnoise(t * vec2(0.26, 0.11)) - 0.5) * 0.16;
	float cloud = (vnoise(t * 0.09 + vec2(3.7, 8.2)) - 0.5) * 0.10;
	float sand = (hash12(t * 1.17 + vec2(5.1, 2.9)) - 0.5) * 0.08;
	return vec2(clamp(0.58 + trowel + cloud + sand, 0.30, 0.90), 0.86 + trowel * 0.30 + sand * 0.18);
}

float slab_edge_t(vec2 xz, vec4 rect) {
	float d_edge = min(min(xz.x - rect.x, rect.z - xz.x), min(xz.y - rect.y, rect.w - xz.y));
	return 1.0 - clamp(d_edge / 0.026, 0.0, 1.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	bool is_up = abs(wnrm.y) > 0.5;
	vec2 uv = is_up ? wpos.xz : face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	vec2 p = slab_pat(t);
	vec2 px1 = slab_pat(t + vec2(1.0, 0.0));
	vec2 py1 = slab_pat(t + vec2(0.0, 1.0));

	float rv = p.x;
	float h0 = p.y;
	float hx = px1.y;
	float hy = py1.y;

	if (is_up && v_slab_rect.z > v_slab_rect.x + 0.05) {
		float step_m = 1.0 / texel;
		float edge_t = slab_edge_t(wpos.xz, v_slab_rect);
		float edge_tx = slab_edge_t(wpos.xz + vec2(step_m, 0.0), v_slab_rect);
		float edge_ty = slab_edge_t(wpos.xz + vec2(0.0, step_m), v_slab_rect);
		float slab_var = (hash12(floor(v_slab_rect.xy * 8.0 + vec2(0.5))) - 0.5) * 0.12;
		rv = rv + slab_var - edge_t * 0.34;
		h0 -= edge_t * 0.42;
		hx -= edge_tx * 0.42;
		hy -= edge_ty * 0.42;
	}

	float big = vnoise(wpos.xz * 0.14 + wpos.y * 0.07);
	vec3 col = ramp4(rv + (big - 0.5) * 0.08, c0, c1, c2, c3);
	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;
	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (hx - h0) + B * (hy - h0)) * bump * 0.6);
}
"""

const BE_TONG_SAN_THE_THAO_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.322, 0.337, 0.369);
uniform vec3 c1 : source_color = vec3(0.408, 0.424, 0.451);
uniform vec3 c2 : source_color = vec3(0.494, 0.510, 0.533);
uniform vec3 c3 : source_color = vec3(0.580, 0.592, 0.612);
uniform float texel = 32.0;
uniform vec2 court_origin = vec2(-72.20, -19.40);
uniform vec2 bay_size = vec2(4.2667, 4.2375);
uniform float rough = 0.91;
uniform float spec = 0.13;
uniform float bump = 0.22;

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

vec2 court_pat(vec2 t, float seam_half, bool is_flat) {
	vec2 pm = (t + vec2(0.5)) / texel;
	if (is_flat) {
		vec2 cf = fract(pm / bay_size);
		vec2 dm = min(cf, vec2(1.0) - cf) * bay_size;
		if (min(dm.x, dm.y) < seam_half) {
			return vec2(0.10, 0.12);
		}
	}
	float grain = vnoise(t * 0.08) * 0.42 + vnoise(t * 0.27 + vec2(5.3, 5.3)) * 0.30 + hash12(t) * 0.28;
	float damp = smoothstep(0.60, 0.82, vnoise(t * 0.035 + vec2(11.3, 4.7)));
	float v = 0.62 + (grain - 0.5) * 0.14 - damp * 0.04;
	return vec2(clamp(v, 0.0, 1.0), 0.55 + grain * 0.45);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	bool is_flat = abs(wnrm.y) > 0.5;
	vec2 uv = is_flat ? (wpos.xz - court_origin) : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.05, 0.20, fw);
	float seam_half = clamp(0.55 * fw, 0.016, 0.036);

	vec2 t = floor(uv * texel);
	vec2 p = court_pat(t, seam_half, is_flat);
	vec2 px1 = court_pat(t + vec2(1.0, 0.0), seam_half, is_flat);
	vec2 py1 = court_pat(t + vec2(0.0, 1.0), seam_half, is_flat);

	float big = vnoise(wpos.xz * 0.09 + wpos.y * 0.07);
	vec3 col = ramp4(p.x + (big - 0.5) * 0.08, c0, c1, c2, c3);
	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (px1.y - p.y) + B * (py1.y - p.y)) * bump_eff * 0.6);
}
"""

const GACH_LOI_DI_TAY_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 y0 : source_color = vec3(0.369, 0.263, 0.196);
uniform vec3 y1 : source_color = vec3(0.486, 0.349, 0.255);
uniform vec3 y2 : source_color = vec3(0.600, 0.439, 0.318);
uniform vec3 y3 : source_color = vec3(0.706, 0.537, 0.400);

uniform vec3 r0 : source_color = vec3(0.341, 0.200, 0.173);
uniform vec3 r1 : source_color = vec3(0.459, 0.271, 0.227);
uniform vec3 r2 : source_color = vec3(0.573, 0.345, 0.286);
uniform vec3 r3 : source_color = vec3(0.678, 0.435, 0.361);

uniform vec3 j0 : source_color = vec3(0.275, 0.188, 0.149);
uniform vec3 j1 : source_color = vec3(0.380, 0.267, 0.208);
uniform vec3 j2 : source_color = vec3(0.518, 0.384, 0.298);

uniform float texel = 32.0;
uniform float hex_pitch = 7.5;
uniform float joint_width = 0.46;
uniform float bevel_width = 0.95;
uniform float rough = 0.85;
uniform float spec = 0.16;
uniform float bump = 0.30;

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

// rgb: quantised hex/joint color, a: height 0..1
vec4 hex_sample(vec2 px) {
	vec2 t = px + vec2(0.5);
	vec2 rep = vec2(1.0, 1.7320508) * hex_pitch;
	vec2 h_rep = rep * 0.5;
	vec2 a = mod(t, rep) - h_rep;
	vec2 b = mod(t - h_rep, rep) - h_rep;
	vec2 gv = dot(a, a) < dot(b, b) ? a : b;
	vec2 hc = t - gv;

	float r_id = floor(hc.y / (0.8660254 * hex_pitch) + 0.5);
	float q_id = floor((hc.x - 0.5 * hex_pitch * r_id) / hex_pitch + 0.5);
	vec2 hid = vec2(q_id, r_id);

	vec2 ag = abs(gv);
	float hex_r = max(ag.x, ag.x * 0.5 + ag.y * 0.8660254);
	float edge_dist = 0.5 * hex_pitch - hex_r;

	if (edge_dist < joint_width) {
		float jv = clamp(0.46 + (vnoise(t * 0.34) - 0.5) * 0.42 + (hash12(px) - 0.5) * 0.22, 0.0, 1.0);
		vec3 jcol = jv < 0.34 ? j0 : (jv < 0.68 ? j1 : j2);
		return vec4(jcol, 0.08);
	}

	float bev = clamp((edge_dist - joint_width) / max(0.05, bevel_width), 0.0, 1.0);
	float grain = (vnoise(t * 0.28 + hid * 3.1) - 0.5) * 0.16 + (hash12(px) - 0.5) * 0.08;
	float cell_var = (hash12(hid) - 0.5) * 0.18;
	float sun_tilt = clamp((-gv.x * 0.65 - gv.y * 0.45) / max(0.5, 0.5 * hex_pitch), -1.0, 1.0);
	float rv = clamp(0.56 + cell_var + grain + (1.0 - bev) * (sun_tilt * 0.16 - 0.08), 0.0, 1.0);

	float pat_sel = mod(q_id + 2.0 * r_id, 3.0);
	bool use_red = (hash12(hid + vec2(17.3, 9.1)) < 0.18) ? (mod(q_id + r_id, 2.0) < 0.5) : (pat_sel < 1.5);
	vec3 bcol = use_red ? ramp4(rv, r0, r1, r2, r3) : ramp4(rv, y0, y1, y2, y3);

	float dust = smoothstep(0.35, 0.78, vnoise(t * 0.055 + vec2(4.1, 8.7))) * 0.24;
	bcol = mix(bcol, ramp4(rv, r0, y1, r2, y3), dust);

	float h = 0.26 + 0.68 * bev + grain * 0.15;
	return vec4(bcol, clamp(h, 0.0, 1.0));
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = abs(wnrm.y) > 0.5 ? wpos.xz : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.032, 0.135, fw);

	vec2 px = floor(uv * texel);
	vec4 s0 = hex_sample(px);
	vec4 sx = hex_sample(px + vec2(1.0, 0.0));
	vec4 sy = hex_sample(px + vec2(0.0, 1.0));

	float big = vnoise(wpos.xz * 0.13 + vec2(2.7, 5.9));
	vec3 mean_hex = mix(y2, r2, 0.52) * (0.93 + 0.14 * big);
	vec3 hex_col = mix(mean_hex, s0.rgb * (0.95 + 0.10 * big), detail_fade);
	vec3 col = hex_col * COLOR.rgb;

	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (sx.a - s0.a) + B * (sy.a - s0.a)) * bump_eff * 0.6);
}
"""

const XI_MANG_DUONG_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.290, 0.286, 0.271);
uniform vec3 c1 : source_color = vec3(0.408, 0.404, 0.380);
uniform vec3 c2 : source_color = vec3(0.537, 0.529, 0.498);
uniform vec3 c3 : source_color = vec3(0.671, 0.659, 0.620);
uniform float texel = 32.0;
uniform float slab_size = 2.8;
uniform float rough = 0.94;
uniform float spec = 0.06;
uniform float bump = 0.34;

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

vec2 road_pat(vec2 px, float detail_fade, bool is_flat) {
	vec2 pm = (px + vec2(0.5)) / texel;
	vec2 uv_s = pm / slab_size;
	vec2 cell = floor(uv_s);
	vec2 q = uv_s - cell;
	float step_s = 1.0 / (texel * slab_size);

	if (is_flat && (q.x < step_s || q.y < step_s)) {
		return vec2(mix(0.58, 0.14, detail_fade), mix(0.58, 0.14, detail_fade));
	}

	float brush = vnoise(px * vec2(0.28, 0.11)) * 0.35 + vnoise(px * 0.08) * 0.40 + hash12(px) * 0.25;
	float v = 0.60 + (hash12(cell) - 0.5) * 0.07 + (brush - 0.5) * 0.24 * detail_fade;
	float h = 0.55 + (brush - 0.5) * 0.40;
	if (is_flat && (q.x < 2.0 * step_s || q.y < 2.0 * step_s || q.x > 1.0 - step_s || q.y > 1.0 - step_s)) {
		v += 0.08 * detail_fade;
		h += 0.08;
	}

	float jd = min(min(q.x, 1.0 - q.x), min(q.y, 1.0 - q.y));
	float jw = step_s * 4.0;
	if (jd < jw) {
		float jmask = 1.0 - smoothstep(step_s, jw, jd);
		float n1 = fbm(px * 0.045);
		float n2 = vnoise(px * vec2(0.26, 0.07));
		float lime = smoothstep(0.50, 0.76, n1 * 0.62 + n2 * 0.38);
		float moss = smoothstep(0.54, 0.80, 1.0 - (n1 * 0.58 + n2 * 0.42));
		float k = jmask * mix(0.30, 1.0, detail_fade);
		v = mix(v, 0.93, lime * k * 0.55);
		v = mix(v, 0.08, moss * k * 0.50);
		h -= k * 0.12 * (1.0 - lime);
	}
	return vec2(clamp(v, 0.0, 1.0), clamp(h, 0.0, 1.0));
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	bool is_flat = abs(wnrm.y) > 0.5;
	vec2 uv = is_flat ? wpos.xz : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.05, 0.18, fw);

	vec2 px = floor(uv * texel);
	vec2 p = road_pat(px, detail_fade, is_flat);
	vec2 px1 = road_pat(px + vec2(1.0, 0.0), detail_fade, is_flat);
	vec2 py1 = road_pat(px + vec2(0.0, 1.0), detail_fade, is_flat);

	float big = vnoise(wpos.xz * 0.10 + wpos.y * 0.07);
	vec3 col = ramp4(p.x + (big - 0.5) * 0.08, c0, c1, c2, c3);
	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (px1.y - p.y) + B * (py1.y - p.y)) * bump_eff * 0.6);
}
"""

const DAT_LA_KHO_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.369, 0.278, 0.212);
uniform vec3 c1 : source_color = vec3(0.451, 0.341, 0.263);
uniform vec3 c2 : source_color = vec3(0.529, 0.408, 0.314);
uniform vec3 c3 : source_color = vec3(0.612, 0.478, 0.376);
uniform float texel = 32.0;
uniform float rough = 0.92;
uniform float spec = 0.08;
uniform float bump = 0.30;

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

// Một lớp lưới lá khô: ô lưới lớn có kích thước ngẫu nhiên, mỗi ô chứa 1-2 lá
// xoay/gãy tuỳ ý -> mật độ dày không đều kiểu thảm lá rụng dưới tán cây.
// Trả về (leaf_mask, leaf_tone).
vec2 leaf_layer(vec2 pm, float cell, vec2 seed, float density, float fade) {
	vec2 g = pm / cell + seed;
	vec2 lc = floor(g);
	vec2 lq = g - lc;

	float pick = hash12(lc + seed * 7.31);
	float cover = step(pick, density);

	float acc = 0.0;
	float tone = 0.5;
	for (int k = 0; k < 2; k++) {
		float fk = float(k);
		vec2 ks = lc + vec2(fk * 37.0, fk * 61.0);
		// kích thước ô lá thay đổi -> phá vỡ nhịp lưới vuông
		float sc = 0.70 + hash12(ks + vec2(11.7, 4.3)) * 0.70;
		vec2 lo = vec2(hash12(ks + vec2(3.1, 9.7)), hash12(ks + vec2(23.3, 5.9))) * 0.55 + 0.22;
		vec2 ld = (lq - lo) / sc;
		// tỉ lệ lá dài, hơi cong
		ld.y *= 1.0 + hash12(ks + vec2(2.7, 8.1)) * 1.1;
		float ang = hash12(ks + vec2(31.9, 13.4)) * 6.2831853;
		float ca = cos(ang);
		float sa = sin(ang);
		vec2 rd = vec2(ca * ld.x - sa * ld.y, sa * ld.x + ca * ld.y);
		float rad = 0.085 + hash12(ks + vec2(7.9, 19.2)) * 0.085;
		float lobe = 1.0 - smoothstep(rad * 0.50, rad, length(rd));
		float inner = step(0.15, fk);
		float lk = lobe * mix(1.0, hash12(ks + vec2(41.2, 27.6)), inner);
		float tk = hash12(ks + vec2(53.3, 29.7));
		if (lk > acc) {
			acc = lk;
			tone = tk;
		}
	}

	float leaf = acc * cover * fade;
	return vec2(leaf, tone);
}

// Trả về vec4(v, h, leaf, leaf_tone) — leaf là mask lá khô, leaf_tone là tông
// riêng của lá (tách khỏi mask để lá tông thấp vẫn giữ nguyên mask).
vec4 soil_pat(vec2 px, float detail_fade, bool is_flat) {
	vec2 pm = (px + vec2(0.5)) / texel;
	float grain = vnoise(px * 0.55) * 0.45 + vnoise(px * 0.13) * 0.35 + hash12(px) * 0.20;
	float clod = fbm(px * 0.06);
	float v = 0.42 + (clod - 0.5) * 0.30 + (grain - 0.5) * 0.22 * detail_fade;
	float h = 0.50 + (grain - 0.5) * 0.55 + (clod - 0.5) * 0.25;
	if (is_flat) {
		v += (vnoise(px * 0.02) - 0.5) * 0.06;
	}

	// Lớp 1: lá lớn, mật độ dày vừa
	vec2 l1 = leaf_layer(pm, 1.55, vec2(17.0, 41.0), 0.72, detail_fade);
	// Lớp 2: lá nhỏ hơn, mật độ cao hơn, lệch pha -> thảm tự nhiên
	vec2 l2 = leaf_layer(pm, 0.92, vec2(5.0, 29.0), 0.80, detail_fade);

	float leaf = max(l1.x, l2.x * 0.85);
	float leaf_tone = mix(l1.y, l2.y, clamp(l2.x / max(leaf, 1e-4), 0.0, 1.0));

	// lá khô sáng hơn nền đất, hơi khô xác -> nâng v nhẹ
	v = mix(v, mix(0.62, 0.90, leaf_tone), leaf * 0.78);
	h += leaf * 0.26;

	return vec4(clamp(v, 0.0, 1.0), clamp(h, 0.0, 1.0), clamp(leaf, 0.0, 1.0), clamp(leaf_tone, 0.0, 1.0));
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	bool is_flat = abs(wnrm.y) > 0.5;
	vec2 uv = is_flat ? wpos.xz : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.05, 0.18, fw);

	vec2 px = floor(uv * texel);
	vec4 p = soil_pat(px, detail_fade, is_flat);
	vec4 px1 = soil_pat(px + vec2(1.0, 0.0), detail_fade, is_flat);
	vec4 py1 = soil_pat(px + vec2(0.0, 1.0), detail_fade, is_flat);

	float big = vnoise(wpos.xz * 0.09 + wpos.y * 0.05);
	vec3 col = ramp4(p.x + (big - 0.5) * 0.10, c0, c1, c2, c3);

	// Pha thẳng màu lá khô vàng nâu / cam đất #8f6748..#cfa37a
	float leaf = p.z;
	float leaf_tone = p.w;
	vec3 leaf_col = mix(vec3(0.561, 0.404, 0.282), vec3(0.812, 0.639, 0.478), leaf_tone);
	// đốm lá hơi lệch tông theo noise lớn -> không đều, tự nhiên
	float tint = vnoise(wpos.xz * 0.31 + vec2(7.0));
	leaf_col = mix(leaf_col, vec3(0.812, 0.639, 0.478), tint * 0.35);
	col = mix(col, leaf_col, clamp(leaf * 0.85, 0.0, 1.0));

	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.45);
	ROUGHNESS = mix(rough, 0.22, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (px1.y - p.y) + B * (py1.y - p.y)) * bump_eff * 0.6);
}
"""

const GACH_VIA_HE_NAM_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.431, 0.259, 0.267);
uniform vec3 c1 : source_color = vec3(0.576, 0.357, 0.337);
uniform vec3 c2 : source_color = vec3(0.710, 0.467, 0.427);
uniform vec3 c3 : source_color = vec3(0.820, 0.608, 0.557);
uniform vec3 mortar_dark : source_color = vec3(0.400, 0.357, 0.341);
uniform vec3 mortar_light : source_color = vec3(0.533, 0.486, 0.463);
uniform float texel = 32.0;
uniform float tile_size = 0.463333;
uniform vec2 grid_origin = vec2(20.05, 35.96);
uniform float rough = 0.80;
uniform float spec = 0.18;
uniform float bump = 0.44;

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

// x: ramp value 0..1, y: height 0..1, z: mortar_mask 0..1
vec3 sw_tile_pat(vec2 px) {
	vec2 pm = (px + vec2(0.5)) / texel;
	vec2 uv_t = pm / tile_size;
	vec2 cell = floor(uv_t);
	vec2 q = uv_t - cell;
	float step_q = 1.0 / (texel * tile_size);

	if (q.x < step_q || q.y < step_q) {
		float mv = 0.38 + 0.42 * vnoise(px * 0.22) + (hash12(px) - 0.5) * 0.20;
		return vec3(clamp(mv, 0.0, 1.0), 0.10, 1.0);
	}

	vec2 c_mid = vec2(0.5 + 0.5 * step_q);
	vec2 d = q - c_mid;
	float tile_tone = (hash12(cell) - 0.5) * 0.10;
	float v = 0.60 + tile_tone + (hash12(px) - 0.5) * 0.04;
	float h = 0.66;

	if (abs(d.x) < 0.45 * step_q || abs(d.y) < 0.45 * step_q) {
		return vec3(0.24, 0.28, 0.0);
	}

	bool qx = q.x >= c_mid.x;
	bool qy = q.y >= c_mid.y;
	if (qx == qy) {
		vec2 c_cor = vec2(qx ? (1.0 + 0.5 * step_q) : (0.5 * step_q), qy ? (1.0 + 0.5 * step_q) : (0.5 * step_q));
		vec2 dc = abs(q - c_cor);
		float r_cor = length(dc);
		if (r_cor < 0.165) {
			v = 0.78 + tile_tone;
			h = 0.94;
		} else if (r_cor < 0.165 + 0.92 * step_q) {
			v = 0.20;
			h = 0.25;
		} else if (r_cor < 0.385) {
			if (abs(dc.x - dc.y) < 0.55 * step_q) {
				v = 0.28;
				h = 0.34;
			} else {
				v = 0.70 + tile_tone;
				h = 0.86;
			}
		} else if (r_cor < 0.385 + 0.88 * step_q) {
			v = 0.24;
			h = 0.30;
		}
	} else {
		vec2 ad = abs(d);
		if (abs(ad.x - 0.24) < 0.46 * step_q || abs(ad.y - 0.24) < 0.46 * step_q) {
			v = 0.26;
			h = 0.32;
		} else {
			v = 0.68 + tile_tone;
			h = 0.86;
		}
	}

	return vec3(clamp(v, 0.0, 1.0), h, 0.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 p_uv = abs(wnrm.y) > 0.5 ? (wpos.xz - grid_origin) : face_uv(opos, onrm);
	float fw = max(fwidth(p_uv.x), fwidth(p_uv.y));
	float detail_fade = 1.0 - smoothstep(0.045, 0.16, fw);

	vec2 px = floor(p_uv * texel);
	vec3 p = sw_tile_pat(px);
	vec3 px1 = sw_tile_pat(px + vec2(1.0, 0.0));
	vec3 py1 = sw_tile_pat(px + vec2(0.0, 1.0));

	float big = vnoise(wpos.xz * 0.11 + wpos.y * 0.07);
	float v_eff = mix(0.60, p.x, detail_fade) + (big - 0.5) * 0.09;
	vec3 tile_col = ramp4(v_eff, c0, c1, c2, c3);
	vec3 mort_col = mix(mortar_dark, mortar_light, clamp(floor(p.x * 3.0) * 0.5, 0.0, 1.0));
	float mort_mix = p.z * mix(0.18, 1.0, detail_fade);
	vec3 col = mix(tile_col, mort_col, mort_mix);
	col *= COLOR.rgb;

	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, p_uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (px1.y - p.y) + B * (py1.y - p.y)) * bump_eff * 0.6);
}
"""

@export var concrete_height := 0.028:
	set(v):
		concrete_height = clampf(v, 0.015, 0.080)
		_queue()
@export var courtyard_height := 0.040:
	set(v):
		courtyard_height = clampf(v, 0.020, 0.100)
		_queue()
@export var courtyard_curb_width := 0.15:
	set(v):
		courtyard_curb_width = clampf(v, 0.06, 0.40)
		_queue()
@export var walk_loop_width := 1.65:
	set(v):
		walk_loop_width = clampf(v, 0.90, 3.20)
		_queue()
@export var walk_corner_radius := 0.95:
	set(v):
		walk_corner_radius = clampf(v, 0.20, 2.50)
		_queue()
@export var walk_corner_segments := 12:
	set(v):
		walk_corner_segments = clampi(v, 4, 24)
		_queue()
@export var walk_brick_height := 0.070:
	set(v):
		walk_brick_height = clampf(v, 0.030, 0.220)
		_queue()
@export var walk_curb_width := 0.15:
	set(v):
		walk_curb_width = clampf(v, 0.08, 0.35)
		_queue()
@export var walk_curb_height := 0.106:
	set(v):
		walk_curb_height = clampf(v, 0.045, 0.260)
		_queue()
@export var court_height := 0.180:
	set(v):
		court_height = clampf(v, 0.050, 0.450)
		_queue()
@export var court_curb_width := 0.20:
	set(v):
		court_curb_width = clampf(v, 0.10, 0.50)
		_queue()

var _mat_gach_do_san: ShaderMaterial = null
var _mat_gach_via_he_nam: ShaderMaterial = null
var _mat_gach_loi_di_tay: ShaderMaterial = null
var _mat_tam_dan_muong: ShaderMaterial = null
var _mat_thanh_muong: ShaderMaterial = null
var _mat_hoc_muong_toi: ShaderMaterial = null
var _mat_curb_west: ShaderMaterial = null
var _mat_be_tong_san: ShaderMaterial = null
var _mat_xi_mang_duong: ShaderMaterial = null
var _mat_dat_la_kho: ShaderMaterial = null
var _mat_vb_xanh: ShaderMaterial = null
var _mat_vb_xanh_sang: ShaderMaterial = null
var _mat_san_bong_ro_cam: ShaderMaterial = null
var _mat_vach_trang: ShaderMaterial = null
var _mat_thep_fallback: ShaderMaterial = null


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-80.2, -31.5, 164.2, 69.1))


func _v3(xz: Vector2, y: float) -> Vector3:
	return Vector3(xz.x, y, xz.y)


## Hộp chữ nhật đặt theo biên XZ [x0..x1] × [z0..z1] và cao độ [y0..y1], không sinh mặt đáy âm.
func _slab_rect(b: Builder, key: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, lo: Color = Color(0.70, 0.70, 0.68), hi: Color = Color.WHITE) -> void:
	var sx := x1 - x0
	var sz := z1 - z0
	var sy := y1 - y0
	if sx <= 0.001 or sz <= 0.001 or sy <= 0.0005:
		return
	b.boxp(key, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(sx, sy, sz), lo, hi)


## Khối lăng trụ đa giác lồi bất kỳ theo thứ tự đỉnh XZ chiều kim đồng hồ nhìn từ trên xuống (+X sang phải, +Z xuống dưới).
func _slab_poly(b: Builder, key: String, pts_xz: Array[Vector2], y0: float, y1: float, lo: Color = Color(0.70, 0.70, 0.68), hi: Color = Color.WHITE) -> void:
	var n := pts_xz.size()
	if n < 3 or y1 - y0 <= 0.0005:
		return
	var p0 := _v3(pts_xz[0], y1)
	for i in range(1, n - 1):
		var p1 := _v3(pts_xz[i], y1)
		var p2 := _v3(pts_xz[i + 1], y1)
		b.tri(key, [p0, p1, p2], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
	var center := Vector2.ZERO
	for p in pts_xz:
		center += p
	center /= float(n)
	for i in n:
		var a := pts_xz[i]
		var c := pts_xz[(i + 1) % n]
		var edge := c - a
		if edge.length() < 0.001:
			continue
		var n2 := Vector2(-edge.y, edge.x).normalized()
		if n2.dot(((a + c) * 0.5) - center) < 0.0:
			n2 = -n2
		var nw := Vector3(n2.x, 0.0, n2.y)
		b.quad(key, _v3(a, y0), _v3(c, y0), _v3(c, y1), _v3(a, y1), nw, lo, hi)


## Mặt sơn phẳng hướng pháp tuyến Vector3.UP (0 mặt hông, 0% tam giác chồng lấn).
func _paint_quad_xz(b: Builder, key: String, x0: float, x1: float, z0: float, z1: float, y_top: float, col: Color = Color.WHITE) -> void:
	if x1 - x0 <= 0.0005 or z1 - z0 <= 0.0005:
		return
	b.quad(key, Vector3(x0, y_top, z0), Vector3(x1, y_top, z0), Vector3(x1, y_top, z1), Vector3(x0, y_top, z1), Vector3.UP, col, col)


## Vạch cung tròn sơn phẳng hướng pháp tuyến Vector3.UP (chung đỉnh hướng tâm, 0 khe hở, 0 chồng góc).
func _paint_arc_xz(b: Builder, key: String, center: Vector2, radius: float, width: float, ang0: float, ang1: float, segs: int, y_top: float, col: Color = Color.WHITE) -> void:
	var r_in := maxf(0.01, radius - width * 0.5)
	var r_out := radius + width * 0.5
	var n_segs := maxi(4, segs)
	for k in n_segs:
		var a0 := ang0 + (ang1 - ang0) * (float(k) / float(n_segs))
		var a1 := ang0 + (ang1 - ang0) * (float(k + 1) / float(n_segs))
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p0 := center + d0 * r_in
		var p1 := center + d0 * r_out
		var p2 := center + d1 * r_out
		var p3 := center + d1 * r_in
		b.quad(key, _v3(p0, y_top), _v3(p1, y_top), _v3(p2, y_top), _v3(p3, y_top), Vector3.UP, col, col)


## Quad có truyền UV = slab_min và UV2 = slab_max cho tấm đan bê tông đúc sẵn.
func _quad_uv2(b: Builder, key: String, a: Vector3, b_pt: Vector3, c: Vector3, d: Vector3, n: Vector3, lo: Color, hi: Color, uv_val: Vector2, uv2_val: Vector2) -> void:
	var uvs := [uv_val, uv_val, uv_val]
	b.tri(key, [a, b_pt, c], [n, n, n], uvs, [lo, lo, hi], uv2_val)
	b.tri(key, [a, c, d], [n, n, n], uvs, [lo, hi, hi], uv2_val)


## Thành mương bê tông mảnh vát mép đỉnh 4 phía (0 mặt đáy âm, 0% tam giác chồng lấn).
func _chamfer_wall_box(b_curb: Builder, key: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, bev_xz: float, bev_y: float, lo_c: Color, mid_c: Color, hi_c: Color) -> void:
	var sx := x1 - x0
	var sz := z1 - z0
	var sy := y1 - y0
	if sx <= 0.001 or sz <= 0.001 or sy <= 0.0005:
		return
	var bx := minf(bev_xz, sx * 0.30)
	var bz := minf(bev_xz, sz * 0.30)
	var by := minf(bev_y, sy * 0.45)
	var ix0 := x0 + bx
	var ix1 := x1 - bx
	var iz0 := z0 + bz
	var iz1 := z1 - bz
	var ym := y1 - by

	var n_bn := Vector3(0.0, bz, -by).normalized()
	var n_bs := Vector3(0.0, bz, by).normalized()
	var n_bw := Vector3(-by, bx, 0.0).normalized()
	var n_be := Vector3(by, bx, 0.0).normalized()

	b_curb.quad(key, Vector3(ix0, y1, iz0), Vector3(ix1, y1, iz0), Vector3(ix1, y1, iz1), Vector3(ix0, y1, iz1), Vector3.UP, hi_c, hi_c)

	b_curb.quad(key, Vector3(x1, ym, z0), Vector3(x0, ym, z0), Vector3(ix0, y1, iz0), Vector3(ix1, y1, iz0), n_bn, mid_c, hi_c)
	b_curb.quad(key, Vector3(x0, ym, z1), Vector3(x1, ym, z1), Vector3(ix1, y1, iz1), Vector3(ix0, y1, iz1), n_bs, mid_c, hi_c)
	b_curb.quad(key, Vector3(x0, ym, z0), Vector3(x0, ym, z1), Vector3(ix0, y1, iz1), Vector3(ix0, y1, iz0), n_bw, mid_c, hi_c)
	b_curb.quad(key, Vector3(x1, ym, z1), Vector3(x1, ym, z0), Vector3(ix1, y1, iz0), Vector3(ix1, y1, iz1), n_be, mid_c, hi_c)

	b_curb.quad(key, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, ym, z0), Vector3(x1, ym, z0), Vector3.FORWARD, lo_c, mid_c)
	b_curb.quad(key, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, ym, z1), Vector3(x0, ym, z1), Vector3.BACK, lo_c, mid_c)
	b_curb.quad(key, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, ym, z1), Vector3(x0, ym, z0), Vector3.LEFT, lo_c, mid_c)
	b_curb.quad(key, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, ym, z0), Vector3(x1, ym, z1), Vector3.RIGHT, lo_c, mid_c)


## Hộp thành phần của tấm đan 'tam_dan_muong' truyền UV = slab_min, UV2 = slab_max và tối hóa AO 4 vách đứng lòng khe hở.
func _precast_part_box(b_curb: Builder, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, slab_min: Vector2, slab_max: Vector2) -> void:
	if x1 - x0 <= 0.0005 or z1 - z0 <= 0.0005 or y1 - y0 <= 0.0005:
		return
	var top_c := Color(0.99, 0.98, 0.96)
	var lo_side := Color(0.10, 0.11, 0.13)
	var hi_side := Color(0.32, 0.32, 0.34)
	_quad_uv2(b_curb, "tam_dan_muong", Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.UP, top_c, top_c, slab_min, slab_max)
	_quad_uv2(b_curb, "tam_dan_muong", Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3.FORWARD, lo_side, hi_side, slab_min, slab_max)
	_quad_uv2(b_curb, "tam_dan_muong", Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1), Vector3.BACK, lo_side, hi_side, slab_min, slab_max)
	_quad_uv2(b_curb, "tam_dan_muong", Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3.LEFT, lo_side, hi_side, slab_min, slab_max)
	_quad_uv2(b_curb, "tam_dan_muong", Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3.RIGHT, lo_side, hi_side, slab_min, slab_max)


## Dựng 4 dải dốc cong S-ease mượt có pháp tuyến nội suy mềm (Smooth Vertex Normals) từ sân thể dục xuống lối đi gạch.
func _emit_s_ease_ramp_strip(b: Builder, key: String, x_top: float, x_mid: float, xb_a: float, xb_b: float, za: float, zb: float, y_court: float, y_walk_curb: float, y_brick: float) -> void:
	if zb - za <= 0.0002:
		return
	var xs_a: Array[float] = [
		x_top,
		lerpf(x_top, x_mid, 0.5),
		x_mid,
		lerpf(x_mid, xb_a, 0.5),
		xb_a,
	]
	var xs_b: Array[float] = [
		x_top,
		lerpf(x_top, x_mid, 0.5),
		x_mid,
		lerpf(x_mid, xb_b, 0.5),
		xb_b,
	]
	var ys: Array[float] = [
		y_court,
		lerpf(y_court, y_walk_curb, 0.46),
		y_walk_curb,
		lerpf(y_walk_curb, y_brick, 0.56),
		y_brick,
	]
	var nrms: Array[Vector3] = [
		Vector3.UP,
		Vector3(0.22, 0.9755, 0.0).normalized(),
		Vector3(0.28, 0.9600, 0.0).normalized(),
		Vector3(0.20, 0.9798, 0.0).normalized(),
		Vector3(0.10, 0.9950, 0.0).normalized(),
	]
	var cols: Array[Color] = [
		Color(0.89, 0.90, 0.90),
		Color(0.92, 0.92, 0.91),
		Color(0.93, 0.91, 0.89),
		Color(0.91, 0.88, 0.84),
		Color(0.85, 0.81, 0.76),
	]
	for s in 4:
		var p00 := Vector3(xs_a[s], ys[s], za)
		var p10 := Vector3(xs_a[s + 1], ys[s + 1], za)
		var p11 := Vector3(xs_b[s + 1], ys[s + 1], zb)
		var p01 := Vector3(xs_b[s], ys[s], zb)
		var n0: Vector3 = nrms[s]
		var n1: Vector3 = nrms[s + 1]
		var c0: Color = cols[s]
		var c1: Color = cols[s + 1]
		b.tri(key, [p00, p10, p11], [n0, n1, n1], Builder.NO_UV, [c0, c1, c1])
		b.tri(key, [p00, p11, p01], [n0, n1, n0], Builder.NO_UV, [c0, c1, c0])


func _seg_out_normal(a: Vector2, b_pt: Vector2, fallback: Vector3) -> Vector3:
	var d := b_pt - a
	if d.length_squared() < 1e-10:
		return fallback
	var dn := d.normalized()
	return Vector3(-dn.y, 0.0, dn.x)


## Lấy mẫu tuyến hở G1: bo cung tròn bán kính r_eff tại P1..P4, chèn ngưỡng bê tông đầu P0 (`start_cap_len`) & P5 (`end_cap_len`),
## và tách cung P2 đúng tại góc ứng với mép gạch trong (`r_brick_out`) đạt Z = GATE2_Z1 (14.0000).
func _sample_open_ribbon_centerline(pts: Array[Vector2], r_target: float, segs: int, min_r: float, half_w: float, curb_w: float, start_cap_len: float = 0.28, end_cap_len: float = 0.25) -> Dictionary:
	var n := pts.size()
	var arc_segs := maxi(4, segs)
	var dirs: Array[Vector2] = []
	var lens: Array[float] = []
	dirs.resize(n - 1)
	lens.resize(n - 1)
	for i in range(n - 1):
		var delta_v := pts[i + 1] - pts[i]
		var l := delta_v.length()
		lens[i] = l
		dirs[i] = (delta_v / l) if l > 1e-6 else Vector2.RIGHT

	var tan_units: Array[float] = []
	var deltas: Array[float] = []
	var turn_sgns: Array[float] = []
	tan_units.resize(n)
	deltas.resize(n)
	turn_sgns.resize(n)
	for i in n:
		tan_units[i] = 0.0
		deltas[i] = 0.0
		turn_sgns[i] = 1.0

	for i in range(1, n - 1):
		var d_in := dirs[i - 1]
		var d_out := dirs[i]
		var cross := d_in.x * d_out.y - d_in.y * d_out.x
		var dot_v := clampf(d_in.dot(d_out), -1.0, 1.0)
		var delta := acos(dot_v)
		if delta >= 0.02 and delta <= PI - 0.02:
			deltas[i] = delta
			tan_units[i] = tan(delta * 0.5)
			turn_sgns[i] = -1.0 if cross < 0.0 else 1.0

	var r_eff := maxf(r_target, min_r)
	for seg_i in range(n - 1):
		var denom := tan_units[seg_i] + tan_units[seg_i + 1]
		if denom > 1e-5:
			r_eff = minf(r_eff, (lens[seg_i] * 0.98) / denom)
	r_eff = maxf(r_eff, min_r)

	var t_in: Array[Vector2] = []
	var t_out: Array[Vector2] = []
	var centers: Array[Vector2] = []
	t_in.resize(n)
	t_out.resize(n)
	centers.resize(n)
	for i in range(1, n - 1):
		var t_dist := r_eff * tan_units[i]
		var d_in := dirs[i - 1]
		var d_out := dirs[i]
		t_in[i] = pts[i] - d_in * t_dist
		t_out[i] = pts[i] + d_out * t_dist
		centers[i] = t_in[i] + Vector2(-d_in.y, d_in.x) * (turn_sgns[i] * r_eff)

	var samples: Array[Dictionary] = []
	samples.append({
		"pos": pts[0],
		"tan": dirs[0],
		"corner_idx": -1,
		"in_gate2": false,
	})
	if lens[0] > start_cap_len + r_eff * tan_units[1] + 0.05:
		samples.append({
			"pos": pts[0] + dirs[0] * start_cap_len,
			"tan": dirs[0],
			"corner_idx": -1,
			"in_gate2": false,
		})

	var r_brick_out := r_eff + (half_w - curb_w)
	for i in range(1, n - 1):
		if i == 2 and dirs[1].y > 0.01:
			var d1 := dirs[1]
			var z_tj_n_ext := CENTRAL_BRANCH_Z - half_w
			var z_tj_s_ext := CENTRAL_BRANCH_Z + half_w
			var p_tj_n_y := z_tj_n_ext + d1.x * half_w
			var p_tj_s_y := z_tj_s_ext + d1.x * half_w
			var pos_tj_n := pts[1] + d1 * ((p_tj_n_y - pts[1].y) / d1.y)
			var pos_tj_s := pts[1] + d1 * ((p_tj_s_y - pts[1].y) / d1.y)
			if pos_tj_n.y > t_out[1].y + 0.02 and pos_tj_n.y < t_in[2].y - 0.02:
				samples.append({
					"pos": pos_tj_n,
					"tan": d1,
					"corner_idx": -1,
					"in_gate2": false,
					"in_tj": true,
				})
			if pos_tj_s.y > pos_tj_n.y + 0.02 and pos_tj_s.y < t_in[2].y - 0.02:
				samples.append({
					"pos": pos_tj_s,
					"tan": d1,
					"corner_idx": -1,
					"in_gate2": false,
					"in_tj": true,
				})
			var p_g2_start_y := GATE2_Z0 - d1.x * (half_w - curb_w)
			var pos_g2_start := pts[1] + d1 * ((p_g2_start_y - pts[1].y) / d1.y)
			if pos_g2_start.y > t_out[1].y + 0.02 and pos_g2_start.y < t_in[2].y - 0.01:
				samples.append({
					"pos": pos_g2_start,
					"tan": d1,
					"corner_idx": -1,
					"in_gate2": true,
					"in_tj": false,
				})

		if deltas[i] < 0.02 or deltas[i] > PI - 0.02:
			samples.append({
				"pos": pts[i],
				"tan": dirs[i - 1],
				"corner_idx": i,
				"in_gate2": false,
				"in_tj": false,
			})
			continue

		var c_pt := centers[i]
		var sgn := turn_sgns[i]
		var sweep := sgn * deltas[i]
		var ang0 := atan2(t_in[i].y - c_pt.y, t_in[i].x - c_pt.x)

		var has_g2_split := false
		var a_rel_split := 0.0
		if i == 2:
			var dz := GATE2_Z1 - c_pt.y
			if absf(dz) < r_brick_out - 0.01:
				var ang_target := PI - asin(clampf(dz / r_brick_out, -1.0, 1.0))
				var a_rel := wrapf(ang_target - ang0, -PI, PI)
				if sweep < 0.0 and a_rel < -0.02 and a_rel > sweep + 0.02:
					has_g2_split = true
					a_rel_split = a_rel

		if has_g2_split:
			var segs_a := maxi(2, int(roundf(float(arc_segs) * absf(a_rel_split / sweep))))
			var segs_b := maxi(2, arc_segs - segs_a)
			for k in range(segs_a):
				var u := float(k) / float(segs_a)
				var ang := ang0 + a_rel_split * u
				samples.append({
					"pos": c_pt + Vector2(cos(ang), sin(ang)) * r_eff,
					"tan": Vector2(-sin(ang), cos(ang)) * sgn,
					"corner_idx": i,
					"in_gate2": true,
					"in_tj": false,
				})
			for k in range(segs_b + 1):
				var u := float(k) / float(segs_b)
				var ang := ang0 + a_rel_split + (sweep - a_rel_split) * u
				samples.append({
					"pos": c_pt + Vector2(cos(ang), sin(ang)) * r_eff,
					"tan": Vector2(-sin(ang), cos(ang)) * sgn,
					"corner_idx": i,
					"in_gate2": (k == 0),
					"in_tj": false,
				})
		else:
			for k in range(arc_segs + 1):
				var u := float(k) / float(arc_segs)
				var ang := ang0 + sweep * u
				samples.append({
					"pos": c_pt + Vector2(cos(ang), sin(ang)) * r_eff,
					"tan": Vector2(-sin(ang), cos(ang)) * sgn,
					"corner_idx": i,
					"in_gate2": false,
					"in_tj": false,
				})

	var last_dir := dirs[n - 2]
	if lens[n - 2] > end_cap_len + r_eff * tan_units[n - 2] + 0.05:
		samples.append({
			"pos": pts[n - 1] - last_dir * end_cap_len,
			"tan": last_dir,
			"corner_idx": -1,
			"in_gate2": false,
			"in_tj": false,
		})
	samples.append({
		"pos": pts[n - 1],
		"tan": last_dir,
		"corner_idx": -1,
		"in_gate2": false,
		"in_tj": false,
	})

	samples[0]["in_tj"] = false
	if samples.size() > 1 and not samples[1].has("in_tj"):
		samples[1]["in_tj"] = false
	return {
		"samples": samples,
		"r_eff": r_eff,
		"c1": centers[1],
		"c2": centers[2],
		"t_in_p1": t_in[1],
		"t_out_p1": t_out[1],
		"t_in_p2": t_in[2],
	}


func _walkway_params() -> Dictionary:
	var total_w := walk_loop_width
	var half_w := total_w * 0.5
	var cw := minf(walk_curb_width, total_w * 0.35)
	var min_r := half_w + 0.04
	var pts: Array[Vector2] = []
	for p in WALK_OPEN_PTS:
		pts.append(p)
	# Dừng đầu P5 tại mép sân bê tông chân hồi Nam (Z = +3.485); giữ nguyên P0 (-15.80, -25.20) sau Tòa trái
	pts[5].y = 3.485

	var start_cap_len := 0.28
	var end_cap_len := 0.25
	var ribbon := _sample_open_ribbon_centerline(pts, walk_corner_radius, walk_corner_segments, min_r, half_w, cw, start_cap_len, end_cap_len)
	var samples: Array[Dictionary] = ribbon["samples"]
	var count := samples.size()

	var g2_ramp_pts: Array[Vector2] = []
	var g2_wc_z := GATE2_Z1 + 0.06
	for i in range(count - 1):
		var j := i + 1
		var s0: Dictionary = samples[i]
		var s1: Dictionary = samples[j]
		var ci0: int = s0["corner_idx"]
		var ci1: int = s1["corner_idx"]
		var p0_pos: Vector2 = s0["pos"]
		var p1_pos: Vector2 = s1["pos"]
		var s0_tan: Vector2 = s0["tan"]
		var s1_tan: Vector2 = s1["tan"]
		var n0_r := Vector2(-s0_tan.y, s0_tan.x)
		var n1_r := Vector2(-s1_tan.y, s1_tan.x)
		if bool(s0.get("in_gate2", false)) and bool(s1.get("in_gate2", false)):
			var v0_int := p0_pos + n0_r * (half_w - cw)
			var v1_int := p1_pos + n1_r * (half_w - cw)
			if g2_ramp_pts.is_empty():
				g2_ramp_pts.append(v0_int)
			g2_ramp_pts.append(v1_int)
		if ci0 == 2 and ci1 == 2 and bool(s0.get("in_gate2", false)) and not bool(s1.get("in_gate2", false)):
			var v0_ext := p0_pos + n0_r * half_w
			g2_wc_z = v0_ext.y

	if g2_ramp_pts.size() < 2:
		var xb := pts[2].x - (half_w - cw)
		g2_ramp_pts = [Vector2(xb, GATE2_Z0), Vector2(xb, GATE2_Z1)]

	return {
		"total_w": total_w,
		"half_w": half_w,
		"cw": cw,
		"pts": pts,
		"ribbon": ribbon,
		"g2_z0": GATE2_Z0,
		"g2_z1": GATE2_Z1,
		"x_court_east": X_COURT_EAST,
		"g2_ramp_pts": g2_ramp_pts,
		"g2_wc_z": g2_wc_z,
	}


## Cụm nắp cống song sắt đô thị 420×740 mm có khung viền thép chữ V 4 cạnh, 6 nan dọc + giằng ngang giữa (0% chồng mặt, 0% Z-fighting).
func _build_storm_drain(b: Builder, cx: float, cz: float, along_x: bool, yc: float) -> void:
	var inner_w := 0.42
	var inner_l := 0.74
	var collar := 0.06
	var rim_w := 0.022
	var clear_w := inner_w - 2.0 * rim_w
	var clear_l := inner_l - 2.0 * rim_w
	var bar_count := 6
	var bar_w := 0.028
	var slot_w := (clear_w - float(bar_count) * bar_w) / float(bar_count + 1)
	var half_tie := 0.016

	var y_pit := yc + 0.003
	var y_col := yc + 0.0046
	var y_rim := yc + 0.0052
	var y_bar := yc + 0.0056
	var y_tie := yc + 0.0050

	var lo_pit := Color(0.45, 0.48, 0.55)
	var hi_pit := Color(0.55, 0.58, 0.66)
	var lo_col := Color(0.68, 0.68, 0.67)
	var hi_col := Color(0.88, 0.88, 0.86)
	var lo_rim := Color(0.42, 0.45, 0.50)
	var hi_rim := Color(0.60, 0.63, 0.69)
	var lo_bar := Color(0.46, 0.49, 0.55)
	var hi_bar := Color(0.68, 0.71, 0.77)

	var hx_in := (inner_l if along_x else inner_w) * 0.5
	var hz_in := (inner_w if along_x else inner_l) * 0.5
	var hx_cl := hx_in - rim_w
	var hz_cl := hz_in - rim_w

	# Lớp 1: Nền hốc tối sâu 0% lóa nắng
	_slab_rect(b, "hoc_muong_toi", cx - hx_in, cx + hx_in, cz - hz_in, cz + hz_in, yc, y_pit, lo_pit, hi_pit)

	# Lớp 2: Khung cổ bê tông xám phẳng 4 thanh rời nhau
	_slab_rect(b, "tam_dan_muong", cx - hx_in - collar, cx + hx_in + collar, cz - hz_in - collar, cz - hz_in, yc, y_col, lo_col, hi_col)
	_slab_rect(b, "tam_dan_muong", cx - hx_in - collar, cx + hx_in + collar, cz + hz_in, cz + hz_in + collar, yc, y_col, lo_col, hi_col)
	_slab_rect(b, "tam_dan_muong", cx - hx_in - collar, cx - hx_in, cz - hz_in, cz + hz_in, yc, y_col, lo_col, hi_col)
	_slab_rect(b, "tam_dan_muong", cx + hx_in, cx + hx_in + collar, cz - hz_in, cz + hz_in, yc, y_col, lo_col, hi_col)

	# Lớp 3: Khung viền thép chữ V 4 cạnh rời nhau ôm bên trong cổ bê tông
	_slab_rect(b, "khung_thep_xam", cx - hx_in, cx + hx_in, cz - hz_in, cz - hz_cl, y_pit, y_rim, lo_rim, hi_rim)
	_slab_rect(b, "khung_thep_xam", cx - hx_in, cx + hx_in, cz + hz_cl, cz + hz_in, y_pit, y_rim, lo_rim, hi_rim)
	_slab_rect(b, "khung_thep_xam", cx - hx_in, cx - hx_cl, cz - hz_cl, cz + hz_cl, y_pit, y_rim, lo_rim, hi_rim)
	_slab_rect(b, "khung_thep_xam", cx + hx_cl, cx + hx_in, cz - hz_cl, cz + hz_cl, y_pit, y_rim, lo_rim, hi_rim)

	# Lớp 4: 6 nan thép dọc gang xám chì + 7 đoạn thanh giằng ngang giữa lọt khít trong 7 khe
	var t_base := -clear_w * 0.5
	var hl := clear_l * 0.5
	for k in bar_count:
		var tb0 := t_base + slot_w + float(k) * (bar_w + slot_w)
		var tb1 := tb0 + bar_w
		if along_x:
			_slab_rect(b, "khung_thep_xam", cx - hl, cx + hl, cz + tb0, cz + tb1, y_pit, y_bar, lo_bar, hi_bar)
		else:
			_slab_rect(b, "khung_thep_xam", cx + tb0, cx + tb1, cz - hl, cz + hl, y_pit, y_bar, lo_bar, hi_bar)

	for s in range(bar_count + 1):
		var ts0 := t_base + float(s) * (slot_w + bar_w)
		var ts1 := ts0 + slot_w
		if along_x:
			_slab_rect(b, "khung_thep_xam", cx - half_tie, cx + half_tie, cz + ts0, cz + ts1, y_pit, y_tie, lo_rim, hi_rim)
		else:
			_slab_rect(b, "khung_thep_xam", cx + ts0, cx + ts1, cz - half_tie, cz + half_tie, y_pit, y_tie, lo_rim, hi_rim)


## Mạng đường bê tông nội bộ khe cắt máy 3m×3m chia mảng rời nhau tuyệt đối (0% chồng mặt),
## kèm 8 cụm song chắn cống sát rãnh chân bó vỉa & vỉa hè gạch đỏ 3 hàng nguyên viên ngoài hàng rào Nam.
func _build_concrete_network(b: Builder, b_curb: Builder = null) -> void:
	var cb: Builder = b_curb if b_curb != null else b
	var yc := concrete_height
	var rkey := "xi_mang_duong_noi_bo"
	var lo := Color(0.84, 0.83, 0.81)
	var hi := Color(0.96, 0.95, 0.93)
	var y_la := 0.022
	var lo_la := Color(0.88, 0.84, 0.80)
	var hi_la := Color(1.0, 0.97, 0.93)

	# 1. Dải ngang nối nhà xe Bắc [-29.15 .. -26.20] — cắt trọn vườn Tây-Bắc:
	#    X in [-8.20 .. 3.50] × Z in [-29.15 .. -23.40] nhường chỗ cho đất lá khô.
	_slab_rect(b, rkey, 3.50, 7.50, -29.15, -26.40, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 3.50, 7.50, -26.40, -26.20, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 3.50, 7.50, -26.20, -23.40, 0.0, yc, lo, hi)

	# 1b. Đất lá khô vườn Tây-Bắc — hạ thấp hơn mặt bê tông, chừa apron [-6.58..-6.40]
	_slab_rect(b, "dat_la_kho_vuon", -8.20, 3.50, -29.15, -26.20, 0.0, y_la, lo_la, hi_la)
	_slab_rect(b, "dat_la_kho_vuon", -8.20, -6.58, -26.20, -26.03, 0.0, y_la, lo_la, hi_la)
	_slab_rect(b, "dat_la_kho_vuon", -6.40, 3.50, -26.20, -23.40, 0.0, y_la, lo_la, hi_la)

	# 2. Dải dọc giữa Tòa trái [-15.8..-6.4] và Tòa chữ U [7.5..59.4] (phủ liền dưới bồn G1), chân hồi Nam Tòa trái & hẻm Đông đồng bộ Nhà xe Đông
	_slab_rect(b, rkey, -15.8, -6.58, 2.90, 3.30, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, -6.4, 7.5, -23.4, 3.3, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 59.4, 62.2, -26.2, -19.49, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 59.4, 64.65, -19.49, 3.3, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 64.65, 70.05, 1.8, 3.3, 0.0, yc, lo, hi)
	var east_shed_chamfer: Array[Vector2] = [
		Vector2(69.3, 3.3),
		Vector2(70.05, 3.3),
		Vector2(69.3, 6.5),
	]
	_slab_poly(b, rkey, east_shed_chamfer, 0.0, yc, lo, hi)

	# 2b. Dải lá khô sát chân hàng rào Đông (Nhà xe Đông): X = 70.05 .. x_fence(Z) - 0.08
	var fence_slope := 20.0 / 38.7
	var z_leaf0 := -20.78
	var z_leaf1 := 2.50
	var x_leaf0 := 62.9 + (z_leaf0 + 36.1) * fence_slope - 0.08
	var x_leaf1 := 62.9 + (z_leaf1 + 36.1) * fence_slope - 0.08
	var east_leaf: Array[Vector2] = [
		Vector2(70.05, z_leaf0),
		Vector2(x_leaf0, z_leaf0),
		Vector2(x_leaf1, z_leaf1),
		Vector2(70.05, z_leaf1),
	]
	_slab_poly(b, "dat_la_kho_vuon", east_leaf, 0.0, 0.012, lo_la, hi_la)

	# 3. Hai cánh sân bê tông Nam đầu hồi chữ U [3.3 .. 13.9], chừa trống chính xác Sân gạch đỏ [18.0 .. 48.6] (phủ liền dưới G2 & G3)
	_slab_rect(b, rkey, -6.85, 18.0, 3.3, 13.9, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 48.6, 69.3, 3.3, 13.9, 0.0, yc, lo, hi)

	# 4. Tấm bê tông liền mạch [13.9 .. 22.0] phủ trọn dưới G4, G5, đảo tròn vòng xuyến, G6, G7 & trục Đông
	_slab_rect(b, rkey, -6.85, 69.3, 13.9, 22.0, 0.0, yc, lo, hi)

	# 5. Nhánh đường bê tông nối từ đại lộ Nam lên chân dốc sân thể dục [-65.50 .. -57.25] × [15.80 .. 22.00]
	_slab_rect(b, rkey, -65.50, -57.25, 15.8, 22.0, 0.0, yc, lo, hi)

	# 6. Đại lộ ngang phía Nam [-65.50 .. 62.5] × [22.0 .. 29.7] + Vát góc Đông-Nam nối (69.3, 22.0) -> (62.5, 29.7)
	_slab_rect(b, rkey, -65.50, 62.5, 22.0, 29.7, 0.0, yc, lo, hi)
	var se_chamfer: Array[Vector2] = [
		Vector2(62.5, 22.0),
		Vector2(69.3, 22.0),
		Vector2(62.5, 29.7),
	]
	_slab_poly(b, rkey, se_chamfer, 0.0, yc, lo, hi)

	# 7. Sân bê tông sát rào Nam phủ liền dưới bồn G8 [-33.2 .. 20.2], Lối xe Cổng chính [20.2 .. 38.5] & bồn G9 [38.5 .. 62.5]
	_slab_rect(b, rkey, -33.2, 20.2, 29.7, 35.8, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 20.2, 38.5, 29.7, 36.85, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 38.5, 62.5, 29.7, 35.8, 0.0, yc, lo, hi)

	# 8. Ngưỡng bê tông gọn qua khe Cổng phụ Đông (Z in [17.0 .. 21.5], giữ nguyên 100% thảm cỏ [69.3 .. 80.4])
	_slab_rect(b, rkey, 80.4, 83.8, 17.0, 21.5, 0.0, yc, lo, hi)

	# 9. Ô xi măng sảnh chính trong lòng chữ U (cao độ +0.046 u trong ô cắt của sân gạch đỏ)
	var y_lobby := maxf(courtyard_height + 0.006, 0.046)
	_slab_rect(b, rkey, 30.3, 36.6, -15.2, -10.7, 0.0, y_lobby, lo, hi)

	# 10. Hệ 8 cụm nắp cống song sắt thu nước mưa áp sát rãnh chân bó vỉa (0.03 u) quanh bồn G5/G6, G2/G3 & cửa Nam Nhà xe
	_build_storm_drain(b, 23.70, 15.10, false, yc)
	_build_storm_drain(b, 42.50, 15.10, false, yc)
	_build_storm_drain(b, 2.30, 7.05, false, yc)
	_build_storm_drain(b, 14.85, 10.30, true, yc)
	_build_storm_drain(b, 51.15, 10.30, true, yc)
	_build_storm_drain(b, 63.30, 7.05, false, yc)
	_build_storm_drain(b, 64.55, 4.95, false, yc)
	_build_storm_drain(b, 69.75, 4.95, false, yc)

	# 11. Dải vỉa hè lát gạch đỏ 3 hàng nguyên viên ngoài hàng rào Nam kèm bó vỉa bê tông đúc sẵn sáng màu
	var y_sw_brick := 0.032
	var y_sw_curb := 0.042
	var lo_sw := Color(0.82, 0.79, 0.78)
	var hi_sw := Color(0.96, 0.94, 0.93)
	var lo_swc := Color(0.70, 0.70, 0.68)
	var hi_swc := Color(0.94, 0.93, 0.90)

	# Cánh Tây cổng chính [-33.20 .. 20.20]
	_slab_rect(b, "gach_via_he_nam", -33.05, 20.05, 35.96, 37.35, 0.0, y_sw_brick, lo_sw, hi_sw)
	_slab_rect(cb, "thanh_muong_be_tong", -33.20, 20.20, 37.35, 37.50, 0.0, y_sw_curb, lo_swc, hi_swc)
	_slab_rect(cb, "thanh_muong_be_tong", -33.20, -33.05, 35.96, 37.35, 0.0, y_sw_curb, lo_swc, hi_swc)
	_slab_rect(cb, "thanh_muong_be_tong", 20.05, 20.20, 35.96, 37.35, 0.0, y_sw_curb, lo_swc, hi_swc)

	# Cánh Đông cổng chính [38.50 .. 62.50]
	_slab_rect(b, "gach_via_he_nam", 38.65, 62.35, 35.96, 37.35, 0.0, y_sw_brick, lo_sw, hi_sw)
	_slab_rect(cb, "thanh_muong_be_tong", 38.50, 62.50, 37.35, 37.50, 0.0, y_sw_curb, lo_swc, hi_swc)
	_slab_rect(cb, "thanh_muong_be_tong", 38.50, 38.65, 35.96, 37.35, 0.0, y_sw_curb, lo_swc, hi_swc)
	_slab_rect(cb, "thanh_muong_be_tong", 62.35, 62.50, 35.96, 37.35, 0.0, y_sw_curb, lo_swc, hi_swc)


## Rãnh mương thoát nước dọc trục Z đậy tấm đan bê tông đúc sẵn có viền vát khuôn đúc & khe thu nước 15.6×5.2 cm đen sâu (0% Z-fighting).
func _build_drain_trench_run_z(b_curb: Builder, x0: float, z0: float, z1: float, tw: float, yr: float, slot_start: bool, slot_end: bool, cap_south: bool = false) -> void:
	var x1 := x0 + tw
	var rw := 0.048
	var sm := 0.010
	var y_bed := 0.006
	var yc_wall := yr + 0.005

	var lo_wall := Color(0.72, 0.71, 0.69)
	var mid_wall := Color(0.90, 0.89, 0.87)
	var hi_wall := Color(1.00, 0.99, 0.97)
	var lo_bed := Color(0.18, 0.19, 0.22)
	var hi_bed := Color(0.22, 0.23, 0.26)

	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", x0, x0 + rw, z0, z1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)
	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", x1 - rw, x1, z0, z1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)

	var z_run1 := (z1 - rw) if cap_south else z1
	if cap_south:
		_chamfer_wall_box(b_curb, "thanh_muong_be_tong", x0 + rw, x1 - rw, z1 - rw, z1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)

	var run_len := z_run1 - z0
	if run_len <= 0.12:
		return

	_slab_rect(b_curb, "hoc_muong_toi", x0 + rw, x1 - rw, z0, z_run1, 0.0, y_bed, lo_bed, hi_bed)

	var u0 := x0 + rw + sm
	var u3 := x1 - rw - sm
	var u1 := x0 + tw * 0.5 - 0.078
	var u2 := x0 + tw * 0.5 + 0.078
	var butt_half := 0.008
	var slot_half := 0.026
	var slot_corner := 0.040

	var n_slabs := maxi(2, int(roundf(run_len / 0.60)))
	var step := run_len / float(n_slabs)
	for k in n_slabs:
		var za := z0 + float(k) * step
		var zb := z0 + float(k + 1) * step
		var za_sh := za + butt_half
		var zb_sh := zb - butt_half
		var za_body := za + slot_half
		if k == 0:
			za_body = za + (slot_corner if slot_start else butt_half)
		var zb_body := zb - slot_half
		if k == n_slabs - 1:
			zb_body = zb - (slot_corner if slot_end else butt_half)

		var s_min := Vector2(u0, za_sh)
		var s_max := Vector2(u3, zb_sh)
		_precast_part_box(b_curb, u0, u3, za_body, zb_body, y_bed, yr, s_min, s_max)
		if za_body - za_sh > 0.001:
			_precast_part_box(b_curb, u0, u1, za_sh, za_body, y_bed, yr, s_min, s_max)
			_precast_part_box(b_curb, u2, u3, za_sh, za_body, y_bed, yr, s_min, s_max)
		if zb_sh - zb_body > 0.001:
			_precast_part_box(b_curb, u0, u1, zb_body, zb_sh, y_bed, yr, s_min, s_max)
			_precast_part_box(b_curb, u2, u3, zb_body, zb_sh, y_bed, yr, s_min, s_max)


## Rãnh mương thoát nước dọc trục X đậy tấm đan bê tông đúc sẵn có viền vát khuôn đúc & khe thu nước 15.6×5.2 cm đen sâu (0% Z-fighting).
func _build_drain_trench_run_x(b_curb: Builder, x0: float, x1: float, z0: float, tw: float, yr: float, slot_start: bool, slot_end: bool) -> void:
	var z1 := z0 + tw
	var rw := 0.048
	var sm := 0.010
	var y_bed := 0.006
	var yc_wall := yr + 0.005

	var lo_wall := Color(0.72, 0.71, 0.69)
	var mid_wall := Color(0.90, 0.89, 0.87)
	var hi_wall := Color(1.00, 0.99, 0.97)
	var lo_bed := Color(0.18, 0.19, 0.22)
	var hi_bed := Color(0.22, 0.23, 0.26)

	var run_len := x1 - x0
	if run_len <= 0.12:
		return

	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", x0, x1, z0, z0 + rw, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)
	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", x0, x1, z1 - rw, z1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)
	_slab_rect(b_curb, "hoc_muong_toi", x0, x1, z0 + rw, z1 - rw, 0.0, y_bed, lo_bed, hi_bed)

	var v0 := z0 + rw + sm
	var v3 := z1 - rw - sm
	var v1 := z0 + tw * 0.5 - 0.078
	var v2 := z0 + tw * 0.5 + 0.078
	var butt_half := 0.008
	var slot_half := 0.026
	var slot_corner := 0.040

	var n_slabs := maxi(2, int(roundf(run_len / 0.60)))
	var step := run_len / float(n_slabs)
	for k in n_slabs:
		var xa := x0 + float(k) * step
		var xb := x0 + float(k + 1) * step
		var xa_sh := xa + butt_half
		var xb_sh := xb - butt_half
		var xa_body := xa + slot_half
		if k == 0:
			xa_body = xa + (slot_corner if slot_start else butt_half)
		var xb_body := xb - slot_half
		if k == n_slabs - 1:
			xb_body = xb - (slot_corner if slot_end else butt_half)

		var s_min := Vector2(xa_sh, v0)
		var s_max := Vector2(xb_sh, v3)
		_precast_part_box(b_curb, xa_body, xb_body, v0, v3, y_bed, yr, s_min, s_max)
		if xa_body - xa_sh > 0.001:
			_precast_part_box(b_curb, xa_sh, xa_body, v0, v1, y_bed, yr, s_min, s_max)
			_precast_part_box(b_curb, xa_sh, xa_body, v2, v3, y_bed, yr, s_min, s_max)
		if xb_sh - xb_body > 0.001:
			_precast_part_box(b_curb, xb_body, xb_sh, v0, v1, y_bed, yr, s_min, s_max)
			_precast_part_box(b_curb, xb_body, xb_sh, v2, v3, y_bed, yr, s_min, s_max)


## Ô góc vuông 0.46 × 0.46 m chuyển hướng rãnh mương 90° vát thành & tối hóa vách hông tấm đan không chồng mặt.
func _build_drain_trench_corner(b_curb: Builder, x0: float, z0: float, tw: float, yr: float, open_dir_x: int, open_dir_z: int) -> void:
	var x1 := x0 + tw
	var z1 := z0 + tw
	var rw := 0.048
	var sm := 0.010
	var butt_half := 0.008
	var y_bed := 0.006
	var yc_wall := yr + 0.005

	var lo_wall := Color(0.72, 0.71, 0.69)
	var mid_wall := Color(0.90, 0.89, 0.87)
	var hi_wall := Color(1.00, 0.99, 0.97)
	var lo_bed := Color(0.18, 0.19, 0.22)
	var hi_bed := Color(0.22, 0.23, 0.26)

	# 1. Thành ngoài chữ L vát mép ở 2 cạnh đóng (0% chồng góc)
	var wx0 := x0 if open_dir_x > 0 else (x1 - rw)
	var wx1 := (x0 + rw) if open_dir_x > 0 else x1
	var rx0 := (x0 + rw) if open_dir_x > 0 else x0
	var rx1 := x1 if open_dir_x > 0 else (x1 - rw)
	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", wx0, wx1, z0, z1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)

	var wz0 := z0 if open_dir_z > 0 else (z1 - rw)
	var wz1 := (z0 + rw) if open_dir_z > 0 else z1
	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", rx0, rx1, wz0, wz1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)

	# 2. Trụ thành góc trong vát mép tại hướng (open_dir_x, open_dir_z)
	var px0 := (x1 - rw) if open_dir_x > 0 else x0
	var px1 := x1 if open_dir_x > 0 else (x0 + rw)
	var pz0 := (z1 - rw) if open_dir_z > 0 else z0
	var pz1 := z1 if open_dir_z > 0 else (z0 + rw)
	_chamfer_wall_box(b_curb, "thanh_muong_be_tong", px0, px1, pz0, pz1, 0.0, yc_wall, 0.009, 0.004, lo_wall, mid_wall, hi_wall)

	# 3. Đáy lòng mương tối chữ L (2 mảng rời nhau, không chồng trụ góc trong)
	_slab_rect(b_curb, "hoc_muong_toi", rx0, rx1, z0 + rw, z1 - rw, 0.0, y_bed, lo_bed, hi_bed)
	var bz0 := (z1 - rw) if open_dir_z > 0 else z0
	var bz1 := z1 if open_dir_z > 0 else (z0 + rw)
	_slab_rect(b_curb, "hoc_muong_toi", x0 + rw, x1 - rw, bz0, bz1, 0.0, y_bed, lo_bed, hi_bed)

	# 4. Tấm đan góc vuông chữ L nối thông ra 2 hướng mở (cách mép 0.008 m, dùng chung bao ngoài L-slab)
	var cx0 := x0 + rw + sm
	var cx1 := x1 - rw - sm
	var cz0 := z0 + rw + sm
	var cz1 := z1 - rw - sm
	var sx0 := cx0 if open_dir_x > 0 else (x0 + butt_half)
	var sx1 := (x1 - butt_half) if open_dir_x > 0 else cx1
	var sz0 := cz1 if open_dir_z > 0 else (z0 + butt_half)
	var sz1 := (z1 - butt_half) if open_dir_z > 0 else cz0
	var c_min := Vector2(minf(sx0, cx0), minf(cz0, sz0))
	var c_max := Vector2(maxf(sx1, cx1), maxf(cz1, sz1))

	_precast_part_box(b_curb, sx0, sx1, cz0, cz1, y_bed, yr, c_min, c_max)
	_precast_part_box(b_curb, cx0, cx1, sz0, sz1, y_bed, yr, c_min, c_max)


## Vẽ dải sơn cong mềm (ribbon) theo đường parabol z(u) = z0 + (z_mid - z0) * (1 - (2u - 1)^2) trên mặt phẳng XZ.
func _paint_courtyard_curve_xz(b: Builder, key: String, x0: float, z0: float, x1: float, z_mid: float, width: float, segs: int, y_top: float, col: Color = Color.WHITE) -> void:
	var n_segs := maxi(2, segs)
	var hw := width * 0.5
	var dx_span := x1 - x0
	var x_prev := x0
	var z_prev := z0
	var dzdx_prev := 4.0 * (z_mid - z0) / dx_span
	for k in range(1, n_segs + 1):
		var u := float(k) / float(n_segs)
		var x_cur := lerpf(x0, x1, u)
		var z_cur := z0 + (z_mid - z0) * (1.0 - pow(2.0 * u - 1.0, 2.0))
		var dzdx_next := -4.0 * (z_mid - z0) * (2.0 * u - 1.0) / dx_span
		var t_prev := Vector2(1.0, dzdx_prev).normalized()
		var t_cur := Vector2(1.0, dzdx_next).normalized()
		var n_prev := Vector2(-t_prev.y, t_prev.x)
		var n_cur := Vector2(-t_cur.y, t_cur.x)
		var p0 := Vector2(x_prev, z_prev) + n_prev * hw
		var p1 := Vector2(x_prev, z_prev) - n_prev * hw
		var p2 := Vector2(x_cur, z_cur) - n_cur * hw
		var p3 := Vector2(x_cur, z_cur) + n_cur * hw
		b.quad(key, _v3(p0, y_top), _v3(p1, y_top), _v3(p2, y_top), _v3(p3, y_top), Vector3.UP, col, col)
		x_prev = x_cur
		z_prev = z_cur
		dzdx_prev = dzdx_next


## Sân gạch đỏ lòng chữ U & hệ rãnh mương thoát nước đậy tấm đan bê tông quanh chân bậc tam cấp + vạch sơn trắng trước sảnh U.
func _build_red_courtyard(b: Builder, b_curb: Builder) -> void:
	var yr := courtyard_height
	var tw := 0.46
	var cw := clampf(courtyard_curb_width, 0.06, 0.40)
	var yc_top := yr + 0.005
	var lo_r := Color(0.88, 0.85, 0.84)
	var hi_r := Color.WHITE
	var lo_c := Color(0.56, 0.56, 0.55)
	var hi_c := Color(0.76, 0.75, 0.73)

	# 1. Đệm nền gach_do_san dưới chân bậc tam cấp tòa chữ U (0% hở cỏ)
	_slab_rect(b, "gach_do_san", 17.00, 17.48, -15.20, 3.30, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 49.52, 50.00, -15.20, 3.30, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 17.48, 30.30, -15.20, -14.72, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 36.60, 49.52, -15.20, -14.72, 0.0, yr, lo_r, hi_r)

	# 2. Hệ rãnh mương thoát nước đậy tấm đan bê tông rộng 0.46 m bao quanh sát chân bậc tam cấp & sảnh chính
	_build_drain_trench_corner(b_curb, 17.48, -14.72, tw, yr, 1, 1)
	_build_drain_trench_run_x(b_curb, 17.94, 29.84, -14.72, tw, yr, true, true)
	_build_drain_trench_corner(b_curb, 29.84, -14.72, tw, yr, -1, 1)
	_build_drain_trench_run_z(b_curb, 29.84, -14.26, -10.70, tw, yr, true, true, false)
	_build_drain_trench_corner(b_curb, 29.84, -10.70, tw, yr, 1, -1)
	_build_drain_trench_run_x(b_curb, 30.30, 36.60, -10.70, tw, yr, true, true)
	_build_drain_trench_corner(b_curb, 36.60, -10.70, tw, yr, -1, -1)
	_build_drain_trench_run_z(b_curb, 36.60, -14.26, -10.70, tw, yr, true, true, false)
	_build_drain_trench_corner(b_curb, 36.60, -14.72, tw, yr, 1, 1)
	_build_drain_trench_run_x(b_curb, 37.06, 49.06, -14.72, tw, yr, true, true)
	_build_drain_trench_corner(b_curb, 49.06, -14.72, tw, yr, -1, 1)
	_build_drain_trench_run_z(b_curb, 17.48, -14.26, 3.30, tw, yr, true, false, true)
	_build_drain_trench_run_z(b_curb, 49.06, -14.26, 3.30, tw, yr, true, false, true)

	# 3. Các mảng sân gạch đỏ gach_do_san phẳng sạch khớp phẳng khít 100% mép trong mương
	_slab_rect(b, "gach_do_san", 17.94, 29.84, -14.26, -10.24, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 37.06, 49.06, -14.26, -10.24, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 17.94, 49.06, -10.24, 3.30 - cw, 0.0, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 18.00 + cw, 48.60 - cw, 3.30 - cw, 13.90 - cw, 0.0, yr, lo_r, hi_r)

	# 4. 5 đoạn viền bo_via_da khóa gọn phần mở ra quảng trường Nam (0% chồng góc)
	_slab_rect(b_curb, "bo_via_da", 17.94, 18.00 + cw, 3.30 - cw, 3.30, 0.0, yc_top, lo_c, hi_c)
	_slab_rect(b_curb, "bo_via_da", 48.60 - cw, 49.06, 3.30 - cw, 3.30, 0.0, yc_top, lo_c, hi_c)
	_slab_rect(b_curb, "bo_via_da", 18.00, 18.00 + cw, 3.30, 13.90, 0.0, yc_top, lo_c, hi_c)
	_slab_rect(b_curb, "bo_via_da", 48.60 - cw, 48.60, 3.30, 13.90, 0.0, yc_top, lo_c, hi_c)
	_slab_rect(b_curb, "bo_via_da", 18.00 + cw, 48.60 - cw, 13.90 - cw, 13.90, 0.0, yc_top, lo_c, hi_c)

	# 5. Vạch sơn trắng sân gạch đỏ trước sảnh U (y = 0.0418 m, 0% Z-fighting)
	var key_paint := "vach_son_trang_san"
	var lw := 0.06
	var hlw := 0.03
	var y_paint := yr + 0.0018
	var col_p := Color.WHITE

	# 5a. Hai vòng tròn R = 2.25 m (đường kính 4.50 m, 28 cạnh)
	_paint_arc_xz(b, key_paint, Vector2(30.15, -3.80), 2.25, lw, 0.0, TAU, 28, y_paint, col_p)
	_paint_arc_xz(b, key_paint, Vector2(36.75, -3.80), 2.25, lw, 0.0, TAU, 28, y_paint, col_p)

	# 5b. Hai cung lượn nối mềm giữa 2 vòng tròn tại Z ≈ -5.95 & Z ≈ -1.65 (nối sát mép ngoài vành tròn, 0% chồng lấn)
	_paint_courtyard_curve_xz(b, key_paint, 31.30, -5.80, 35.60, -5.95, lw, 12, y_paint, col_p)
	_paint_courtyard_curve_xz(b, key_paint, 31.30, -1.80, 35.60, -1.65, lw, 12, y_paint, col_p)

	# 5c. Bốn vạch dọc hướng Nam (cắt quanh điểm giao vành tròn Z = -2.270 & cung Nam Z = -1.7383)
	var z_cut_c0 := -2.305
	var z_cut_c1 := -2.235
	for xv: float in [28.50, 38.40]:
		_paint_quad_xz(b, key_paint, xv - hlw, xv + hlw, -3.80, z_cut_c0, y_paint, col_p)
		_paint_quad_xz(b, key_paint, xv - hlw, xv + hlw, z_cut_c1, 2.80, y_paint, col_p)

	var z_cut_s0 := -1.774
	var z_cut_s1 := -1.703
	for xv: float in [31.80, 35.10]:
		_paint_quad_xz(b, key_paint, xv - hlw, xv + hlw, -3.80, z_cut_c0, y_paint, col_p)
		_paint_quad_xz(b, key_paint, xv - hlw, xv + hlw, z_cut_c1, z_cut_s0, y_paint, col_p)
		_paint_quad_xz(b, key_paint, xv - hlw, xv + hlw, z_cut_s1, 2.80, y_paint, col_p)

	# 5d. Vạch ngang khóa đầu
	_paint_quad_xz(b, key_paint, 28.47, 38.43, 2.80, 2.86, y_paint, col_p)


func _cap_walkway_curb_end(b_curb: Builder, ckey: String, v_ext: Vector2, v_bev_out: Vector2, v_bev_in: Vector2, v_int: Vector2, y_brick: float, y_bev_in: float, y_bev_out: float, y_curb: float, n_cap: Vector3, lo_c: Color, mid_c: Color, hi_c: Color) -> void:
	var p_ext_b := Vector3(v_ext.x, 0.0, v_ext.y)
	var p_int_b := Vector3(v_int.x, 0.0, v_int.y)
	var p_ext_t := Vector3(v_ext.x, y_bev_out, v_ext.y)
	var p_bo := Vector3(v_bev_out.x, y_curb, v_bev_out.y)
	var p_bi := Vector3(v_bev_in.x, y_curb, v_bev_in.y)
	var p_int_t := Vector3(v_int.x, y_bev_in, v_int.y)
	var p_int_br := Vector3(v_int.x, y_brick, v_int.y)
	var ns := [n_cap, n_cap, n_cap]
	b_curb.tri(ckey, [p_ext_b, p_int_b, p_int_br], ns, Builder.NO_UV, [lo_c, lo_c, mid_c])
	b_curb.tri(ckey, [p_ext_b, p_int_br, p_int_t], ns, Builder.NO_UV, [lo_c, mid_c, mid_c])
	b_curb.tri(ckey, [p_ext_b, p_int_t, p_bi], ns, Builder.NO_UV, [lo_c, mid_c, hi_c])
	b_curb.tri(ckey, [p_ext_b, p_bi, p_bo], ns, Builder.NO_UV, [lo_c, hi_c, hi_c])
	b_curb.tri(ckey, [p_ext_b, p_bo, p_ext_t], ns, Builder.NO_UV, [lo_c, hi_c, mid_c])


func _build_west_central_branch(b: Builder, b_curb: Builder, wp: Dictionary, v_in_ext: Array[Vector2], v_in_bev_out: Array[Vector2], v_in_bev_in: Array[Vector2], v_in_int: Array[Vector2], tj_n_idx: int, tj_s_idx: int) -> void:
	var pts: Array[Vector2] = wp["pts"]
	var p1: Vector2 = pts[1]
	var p2: Vector2 = pts[2]
	var d1 := (p2 - p1).normalized()
	if absf(d1.y) < 0.01:
		return
	var slope_xz := d1.x / d1.y
	var half_w: float = wp["half_w"]
	var cw: float = wp["cw"]
	var brick_hw := half_w - cw
	var y_brick := walk_brick_height
	var y_curb := maxf(walk_curb_height, y_brick + 0.036)
	var ch := minf(0.024, cw * 0.20)
	var cy_in := minf(0.016, (y_curb - y_brick) * 0.45)
	var cy_out := minf(0.020, y_curb * 0.20)
	var y_bev_in := y_curb - cy_in
	var y_bev_out := y_curb - cy_out

	var ckey := "bo_via_loi_di_tay"
	var lo_curb := Color(0.68, 0.64, 0.57)
	var lo_curb_step := Color(0.70, 0.65, 0.59)
	var mid_curb := Color(0.89, 0.86, 0.81)
	var hi_curb := Color(1.00, 0.98, 0.94)
	var col_brick_center := Color(0.95, 0.93, 0.90)
	var col_brick_edge := Color(0.73, 0.67, 0.62)

	var zc := CENTRAL_BRANCH_Z
	var x_east := CENTRAL_BRANCH_X_EAST
	var x_ramp_end := x_east - 0.28

	var z_n_ext := zc - half_w
	var z_n_bo := z_n_ext + ch
	var z_n_bi := zc - brick_hw - ch
	var z_n_int := zc - brick_hw

	var z_s_int := zc + brick_hw
	var z_s_bi := zc + brick_hw + ch
	var z_s_bo := zc + half_w - ch
	var z_s_ext := zc + half_w

	var x_n_ext := p1.x + (z_n_ext - p1.y) * slope_xz + half_w / d1.y
	var x_n_bo := p1.x + (z_n_bo - p1.y) * slope_xz + (half_w - ch) / d1.y
	var x_n_bi := p1.x + (z_n_bi - p1.y) * slope_xz + (brick_hw + ch) / d1.y
	var x_n_int := p1.x + (z_n_int - p1.y) * slope_xz + brick_hw / d1.y
	var x_mid_int := p1.x + (zc - p1.y) * slope_xz + brick_hw / d1.y
	var x_s_int := p1.x + (z_s_int - p1.y) * slope_xz + brick_hw / d1.y
	var x_s_bi := p1.x + (z_s_bi - p1.y) * slope_xz + (brick_hw + ch) / d1.y
	var x_s_bo := p1.x + (z_s_bo - p1.y) * slope_xz + (half_w - ch) / d1.y
	var x_s_ext := p1.x + (z_s_ext - p1.y) * slope_xz + half_w / d1.y

	# 1. Lòng gạch nhánh giữa tách đôi theo tim Z = -11.55 khớp khít 0 mm cạnh v_in_int trục nghiêng
	b.tri("gach_do_loi_di",
		[Vector3(x_n_int, y_brick, z_n_int), Vector3(x_ramp_end, y_brick, z_n_int), Vector3(x_ramp_end, y_brick, zc)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_edge, col_brick_edge, col_brick_center])
	b.tri("gach_do_loi_di",
		[Vector3(x_n_int, y_brick, z_n_int), Vector3(x_ramp_end, y_brick, zc), Vector3(x_mid_int, y_brick, zc)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_edge, col_brick_center, col_brick_center])
	b.tri("gach_do_loi_di",
		[Vector3(x_mid_int, y_brick, zc), Vector3(x_ramp_end, y_brick, zc), Vector3(x_ramp_end, y_brick, z_s_int)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_center, col_brick_center, col_brick_edge])
	b.tri("gach_do_loi_di",
		[Vector3(x_mid_int, y_brick, zc), Vector3(x_ramp_end, y_brick, z_s_int), Vector3(x_s_int, y_brick, z_s_int)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_center, col_brick_edge, col_brick_edge])

	# 2. Bó vỉa Bắc nhánh giữa (X: x_n_* -> x_ramp_end)
	var n_nb_out := Vector3(0.0, ch, -cy_out).normalized()
	var n_nb_in := Vector3(0.0, ch, cy_in).normalized()
	b_curb.quad(ckey, Vector3(x_n_bi, y_curb, z_n_bi), Vector3(x_n_bo, y_curb, z_n_bo), Vector3(x_ramp_end, y_curb, z_n_bo), Vector3(x_ramp_end, y_curb, z_n_bi), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_n_ext, y_bev_out, z_n_ext), Vector3(x_ramp_end, y_bev_out, z_n_ext), Vector3(x_ramp_end, y_curb, z_n_bo), Vector3(x_n_bo, y_curb, z_n_bo), n_nb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_n_ext, 0.0, z_n_ext), Vector3(x_ramp_end, 0.0, z_n_ext), Vector3(x_ramp_end, y_bev_out, z_n_ext), Vector3(x_n_ext, y_bev_out, z_n_ext), Vector3.FORWARD, lo_curb, mid_curb)
	b_curb.quad(ckey, Vector3(x_n_int, y_bev_in, z_n_int), Vector3(x_ramp_end, y_bev_in, z_n_int), Vector3(x_ramp_end, y_curb, z_n_bi), Vector3(x_n_bi, y_curb, z_n_bi), n_nb_in, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_n_int, y_brick, z_n_int), Vector3(x_ramp_end, y_brick, z_n_int), Vector3(x_ramp_end, y_bev_in, z_n_int), Vector3(x_n_int, y_bev_in, z_n_int), Vector3.BACK, lo_curb_step, mid_curb)

	# 3. Bó vỉa Nam nhánh giữa (X: x_s_* -> x_ramp_end)
	var n_sb_out := Vector3(0.0, ch, cy_out).normalized()
	var n_sb_in := Vector3(0.0, ch, -cy_in).normalized()
	b_curb.quad(ckey, Vector3(x_s_bo, y_curb, z_s_bo), Vector3(x_s_bi, y_curb, z_s_bi), Vector3(x_ramp_end, y_curb, z_s_bi), Vector3(x_ramp_end, y_curb, z_s_bo), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_s_ext, y_bev_out, z_s_ext), Vector3(x_s_bo, y_curb, z_s_bo), Vector3(x_ramp_end, y_curb, z_s_bo), Vector3(x_ramp_end, y_bev_out, z_s_ext), n_sb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_s_ext, 0.0, z_s_ext), Vector3(x_s_ext, y_bev_out, z_s_ext), Vector3(x_ramp_end, y_bev_out, z_s_ext), Vector3(x_ramp_end, 0.0, z_s_ext), Vector3.BACK, lo_curb, mid_curb)
	b_curb.quad(ckey, Vector3(x_s_int, y_bev_in, z_s_int), Vector3(x_s_bi, y_curb, z_s_bi), Vector3(x_ramp_end, y_curb, z_s_bi), Vector3(x_ramp_end, y_bev_in, z_s_int), n_sb_in, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_s_int, y_brick, z_s_int), Vector3(x_s_int, y_bev_in, z_s_int), Vector3(x_ramp_end, y_bev_in, z_s_int), Vector3(x_ramp_end, y_brick, z_s_int), Vector3.FORWARD, lo_curb_step, mid_curb)

	# 4. Ngưỡng dốc bê tông đầu Đông tại lối ra giữa Tây Tòa trái (-16.930 -> -17.210, 0 mặt đứng +X)
	var y_p0 := 0.111
	var y_p0_bo := y_p0 - cy_out
	var dx_p0 := absf(x_east - x_ramp_end)
	var n_p0_ramp := Vector3(-(y_p0 - y_brick), dx_p0, 0.0).normalized()
	b.quad("xi_mang_xam",
		Vector3(x_ramp_end, y_brick, z_s_int), Vector3(x_ramp_end, y_brick, z_n_int),
		Vector3(x_east, y_p0, z_n_int), Vector3(x_east, y_p0, z_s_int),
		n_p0_ramp, Color(0.84, 0.82, 0.79), Color(0.89, 0.89, 0.87))

	b_curb.quad(ckey, Vector3(x_east, y_p0, z_n_bi), Vector3(x_east, y_p0, z_n_bo), Vector3(x_ramp_end, y_curb, z_n_bo), Vector3(x_ramp_end, y_curb, z_n_bi), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_east, y_p0_bo, z_n_ext), Vector3(x_ramp_end, y_bev_out, z_n_ext), Vector3(x_ramp_end, y_curb, z_n_bo), Vector3(x_east, y_p0, z_n_bo), n_nb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_east, 0.0, z_n_ext), Vector3(x_ramp_end, 0.0, z_n_ext), Vector3(x_ramp_end, y_bev_out, z_n_ext), Vector3(x_east, y_p0_bo, z_n_ext), Vector3.FORWARD, lo_curb, mid_curb)
	b_curb.quad(ckey, Vector3(x_ramp_end, y_bev_in, z_n_int), Vector3(x_east, y_p0, z_n_int), Vector3(x_east, y_p0, z_n_bi), Vector3(x_ramp_end, y_curb, z_n_bi), n_nb_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [Vector3(x_east, y_p0, z_n_int), Vector3(x_ramp_end, y_brick, z_n_int), Vector3(x_ramp_end, y_bev_in, z_n_int)], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [mid_curb, lo_curb_step, mid_curb])

	b_curb.quad(ckey, Vector3(x_east, y_p0, z_s_bo), Vector3(x_east, y_p0, z_s_bi), Vector3(x_ramp_end, y_curb, z_s_bi), Vector3(x_ramp_end, y_curb, z_s_bo), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_ramp_end, y_bev_out, z_s_ext), Vector3(x_east, y_p0_bo, z_s_ext), Vector3(x_east, y_p0, z_s_bo), Vector3(x_ramp_end, y_curb, z_s_bo), n_sb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, Vector3(x_ramp_end, 0.0, z_s_ext), Vector3(x_east, 0.0, z_s_ext), Vector3(x_east, y_p0_bo, z_s_ext), Vector3(x_ramp_end, y_bev_out, z_s_ext), Vector3.BACK, lo_curb, mid_curb)
	b_curb.quad(ckey, Vector3(x_east, y_p0, z_s_int), Vector3(x_ramp_end, y_bev_in, z_s_int), Vector3(x_ramp_end, y_curb, z_s_bi), Vector3(x_east, y_p0, z_s_bi), n_sb_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [Vector3(x_east, y_p0, z_s_int), Vector3(x_ramp_end, y_bev_in, z_s_int), Vector3(x_ramp_end, y_brick, z_s_int)], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Builder.NO_UV, [mid_curb, mid_curb, lo_curb_step])

	# 5. Hai nêm vát miter ngã ba chữ T nối khít bó vỉa trục nghiêng vào bó vỉa nhánh giữa
	var n_sp_in := Vector3(d1.y, 0.0, -d1.x).normalized()
	var n_sp_in_bev := (n_sp_in * cy_in + Vector3.UP * ch).normalized()
	var n_sp_out_bev := (-n_sp_in * cy_out + Vector3.UP * ch).normalized()
	if tj_n_idx >= 0:
		var wn_int := v_in_int[tj_n_idx]
		var wn_bi := v_in_bev_in[tj_n_idx]
		var wn_bo := v_in_bev_out[tj_n_idx]
		var wn_ext := v_in_ext[tj_n_idx]
		var mn_int := Vector2(x_n_int, z_n_int)
		var mn_bi := Vector2(x_n_bi, z_n_bi)
		var mn_bo := Vector2(x_n_bo, z_n_bo)
		b_curb.quad(ckey, _v3(wn_bi, y_curb), _v3(wn_bo, y_curb), _v3(mn_bo, y_curb), _v3(mn_bi, y_curb), Vector3.UP, hi_curb, hi_curb)
		b_curb.tri(ckey, [_v3(wn_ext, y_bev_out), _v3(wn_bo, y_curb), _v3(mn_bo, y_curb)], [n_sp_out_bev, n_sp_out_bev, n_sp_out_bev], Builder.NO_UV, [mid_curb, hi_curb, hi_curb])
		b_curb.quad(ckey, _v3(wn_int, y_bev_in), _v3(mn_int, y_bev_in), _v3(mn_bi, y_curb), _v3(wn_bi, y_curb), n_sp_in_bev, mid_curb, hi_curb)
		b_curb.quad(ckey, _v3(wn_int, y_brick), _v3(mn_int, y_brick), _v3(mn_int, y_bev_in), _v3(wn_int, y_bev_in), n_sp_in, lo_curb_step, mid_curb)

	if tj_s_idx >= 0:
		var ws_int := v_in_int[tj_s_idx]
		var ws_bi := v_in_bev_in[tj_s_idx]
		var ws_bo := v_in_bev_out[tj_s_idx]
		var ws_ext := v_in_ext[tj_s_idx]
		var ms_int := Vector2(x_s_int, z_s_int)
		var ms_bi := Vector2(x_s_bi, z_s_bi)
		var ms_bo := Vector2(x_s_bo, z_s_bo)
		b_curb.quad(ckey, _v3(ms_bi, y_curb), _v3(ms_bo, y_curb), _v3(ws_bo, y_curb), _v3(ws_bi, y_curb), Vector3.UP, hi_curb, hi_curb)
		b_curb.tri(ckey, [_v3(ws_ext, y_bev_out), _v3(ms_bo, y_curb), _v3(ws_bo, y_curb)], [n_sp_out_bev, n_sp_out_bev, n_sp_out_bev], Builder.NO_UV, [mid_curb, hi_curb, hi_curb])
		b_curb.quad(ckey, _v3(ms_int, y_bev_in), _v3(ws_int, y_bev_in), _v3(ws_bi, y_curb), _v3(ms_bi, y_curb), n_sp_in_bev, mid_curb, hi_curb)
		b_curb.quad(ckey, _v3(ms_int, y_brick), _v3(ws_int, y_brick), _v3(ws_int, y_bev_in), _v3(ms_int, y_bev_in), n_sp_in, lo_curb_step, mid_curb)


## Lối đi gạch lục giác tự chèn tuyến hở khu Tây: 6 đỉnh WALK_OPEN_PTS + nhánh ngang giữa nối ra Tòa trái (-16.93, -11.55),
## bó vỉa bê tông ấm vát mép 4 mặt, ngã ba miter sạch không chồng mặt, mở duy nhất Cửa 2 (Z in [11.90 .. 13.50]) sang sân thể dục.
func _build_west_red_walkway(b: Builder, b_curb: Builder, wp: Dictionary) -> void:
	var half_w: float = wp["half_w"]
	var cw: float = wp["cw"]
	var ribbon: Dictionary = wp["ribbon"]
	var samples: Array[Dictionary] = ribbon["samples"]
	var count := samples.size()
	if count < 4:
		return

	var y_brick := walk_brick_height
	var y_curb := maxf(walk_curb_height, y_brick + 0.036)
	var ch := minf(0.024, cw * 0.20)
	var cy_in := minf(0.016, (y_curb - y_brick) * 0.45)
	var cy_out := minf(0.020, y_curb * 0.20)
	var y_bev_in := y_curb - cy_in
	var y_bev_out := y_curb - cy_out

	var ckey := "bo_via_loi_di_tay"
	var lo_curb := Color(0.68, 0.64, 0.57)
	var lo_curb_step := Color(0.70, 0.65, 0.59)
	var mid_curb := Color(0.89, 0.86, 0.81)
	var hi_curb := Color(1.00, 0.98, 0.94)
	var col_brick_center := Color(0.95, 0.93, 0.90)
	var col_brick_edge := Color(0.73, 0.67, 0.62)

	var v_out_ext: Array[Vector2] = []
	var v_out_bev_out: Array[Vector2] = []
	var v_out_bev_in: Array[Vector2] = []
	var v_out_int: Array[Vector2] = []
	var v_in_int: Array[Vector2] = []
	var v_in_bev_in: Array[Vector2] = []
	var v_in_bev_out: Array[Vector2] = []
	var v_in_ext: Array[Vector2] = []

	v_out_ext.resize(count)
	v_out_bev_out.resize(count)
	v_out_bev_in.resize(count)
	v_out_int.resize(count)
	v_in_int.resize(count)
	v_in_bev_in.resize(count)
	v_in_bev_out.resize(count)
	v_in_ext.resize(count)

	for i in count:
		var s_dict: Dictionary = samples[i]
		var s_pos: Vector2 = s_dict["pos"]
		var s_tan: Vector2 = s_dict["tan"]
		var n_right := Vector2(-s_tan.y, s_tan.x)
		v_out_int[i] = s_pos + n_right * (half_w - cw)
		v_out_bev_in[i] = s_pos + n_right * (half_w - cw + ch)
		v_out_bev_out[i] = s_pos + n_right * (half_w - ch)
		v_out_ext[i] = s_pos + n_right * half_w

		v_in_int[i] = s_pos - n_right * (half_w - cw)
		v_in_bev_in[i] = s_pos - n_right * (half_w - cw + ch)
		v_in_bev_out[i] = s_pos - n_right * (half_w - ch)
		v_in_ext[i] = s_pos - n_right * half_w

	var last_i := count - 1
	var g2_split_idx := -1
	var g2_curb_start_idx := -1
	var tj_n_idx := -1
	var tj_s_idx := -1

	# Đoạn trung tâm [1 .. last_i - 1]: mặt gạch lục giác tự chèn & 2 hàng bó vỉa vát 4 mặt
	for i in range(1, last_i - 1):
		var j := i + 1
		var len_check := v_out_ext[i].distance_squared_to(v_out_ext[j]) + v_in_ext[i].distance_squared_to(v_in_ext[j])
		if len_check < 1e-8:
			continue

		var s0: Dictionary = samples[i]
		var s1: Dictionary = samples[j]
		var p0_pos: Vector2 = s0["pos"]
		var p1_pos: Vector2 = s1["pos"]

		var g2_0 := bool(s0.get("in_gate2", false))
		var g2_1 := bool(s1.get("in_gate2", false))
		var tj_0 := bool(s0.get("in_tj", false))
		var tj_1 := bool(s1.get("in_tj", false))

		var skip_outer_curb := g2_0 and g2_1
		var skip_inner_curb := tj_0 and tj_1

		if not g2_0 and g2_1:
			g2_curb_start_idx = j
		if g2_0 and not g2_1:
			g2_split_idx = i
		if not tj_0 and tj_1:
			tj_n_idx = j
		if tj_0 and not tj_1:
			tj_s_idx = i

		var nw_out := _seg_out_normal(v_out_ext[i], v_out_ext[j], Vector3.FORWARD)
		var nw_out_in := -_seg_out_normal(v_out_int[i], v_out_int[j], nw_out)
		var nw_in_in := _seg_out_normal(v_in_int[i], v_in_int[j], nw_out)
		var nw_in_out := -_seg_out_normal(v_in_ext[i], v_in_ext[j], nw_out)

		# 1. Mặt lòng đường gạch lục giác tự chèn tách đôi qua tim để hiện rõ AO sát 2 chân bó vỉa
		b.tri("gach_do_loi_di",
			[_v3(v_in_int[i], y_brick), _v3(p0_pos, y_brick), _v3(p1_pos, y_brick)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[col_brick_edge, col_brick_center, col_brick_center])
		b.tri("gach_do_loi_di",
			[_v3(v_in_int[i], y_brick), _v3(p1_pos, y_brick), _v3(v_in_int[j], y_brick)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[col_brick_edge, col_brick_center, col_brick_edge])
		b.tri("gach_do_loi_di",
			[_v3(p0_pos, y_brick), _v3(v_out_int[i], y_brick), _v3(v_out_int[j], y_brick)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[col_brick_center, col_brick_edge, col_brick_edge])
		b.tri("gach_do_loi_di",
			[_v3(p0_pos, y_brick), _v3(v_out_int[j], y_brick), _v3(p1_pos, y_brick)],
			[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
			[col_brick_center, col_brick_edge, col_brick_center])

		# 2. Bó vỉa phía ngoài vát 4 mặt (chỉ mở qua Cửa 2 Z in [11.90 .. 13.50])
		if not skip_outer_curb:
			var n_ob_out := (nw_out * cy_out + Vector3.UP * ch).normalized()
			var n_ob_in := (nw_out_in * cy_in + Vector3.UP * ch).normalized()
			b_curb.quad(ckey,
				_v3(v_out_bev_in[i], y_curb), _v3(v_out_bev_out[i], y_curb),
				_v3(v_out_bev_out[j], y_curb), _v3(v_out_bev_in[j], y_curb),
				Vector3.UP, hi_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_out_ext[i], y_bev_out), _v3(v_out_ext[j], y_bev_out),
				_v3(v_out_bev_out[j], y_curb), _v3(v_out_bev_out[i], y_curb),
				n_ob_out, mid_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_out_ext[i], 0.0), _v3(v_out_ext[j], 0.0),
				_v3(v_out_ext[j], y_bev_out), _v3(v_out_ext[i], y_bev_out),
				nw_out, lo_curb, mid_curb)
			b_curb.quad(ckey,
				_v3(v_out_int[j], y_bev_in), _v3(v_out_int[i], y_bev_in),
				_v3(v_out_bev_in[i], y_curb), _v3(v_out_bev_in[j], y_curb),
				n_ob_in, mid_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_out_int[j], y_brick), _v3(v_out_int[i], y_brick),
				_v3(v_out_int[i], y_bev_in), _v3(v_out_int[j], y_bev_in),
				nw_out_in, lo_curb_step, mid_curb)

		# 3. Bó vỉa phía trong vát 4 mặt (mở sạch qua ngã ba chữ T nhánh giữa Z = -11.55)
		if not skip_inner_curb:
			var n_ib_out := (nw_in_out * cy_out + Vector3.UP * ch).normalized()
			var n_ib_in := (nw_in_in * cy_in + Vector3.UP * ch).normalized()
			b_curb.quad(ckey,
				_v3(v_in_bev_out[i], y_curb), _v3(v_in_bev_in[i], y_curb),
				_v3(v_in_bev_in[j], y_curb), _v3(v_in_bev_out[j], y_curb),
				Vector3.UP, hi_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_in_ext[j], y_bev_out), _v3(v_in_ext[i], y_bev_out),
				_v3(v_in_bev_out[i], y_curb), _v3(v_in_bev_out[j], y_curb),
				n_ib_out, mid_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_in_ext[j], 0.0), _v3(v_in_ext[i], 0.0),
				_v3(v_in_ext[i], y_bev_out), _v3(v_in_ext[j], y_bev_out),
				nw_in_out, lo_curb, mid_curb)
			b_curb.quad(ckey,
				_v3(v_in_int[i], y_bev_in), _v3(v_in_int[j], y_bev_in),
				_v3(v_in_bev_in[j], y_curb), _v3(v_in_bev_in[i], y_curb),
				n_ib_in, mid_curb, hi_curb)
			b_curb.quad(ckey,
				_v3(v_in_int[i], y_brick), _v3(v_in_int[j], y_brick),
				_v3(v_in_int[j], y_bev_in), _v3(v_in_int[i], y_bev_in),
				nw_in_in, lo_curb_step, mid_curb)

	# 4A. Đoạn đầu P0 [0 -> 1] ((-15.80, -25.20) sau Tòa trái): bản dốc ngưỡng bê tông khép kín hạ mượt xuống y = 0.030
	var s0_tan: Vector2 = samples[0]["tan"]
	var n_p0_cap := Vector3(-s0_tan.x, 0.0, -s0_tan.y).normalized()
	var y_p0 := 0.030
	var y_p0_curb := 0.033
	var y_p0_bo := 0.026
	var p0_l := _v3(v_in_int[0], y_p0)
	var p0_r := _v3(v_out_int[0], y_p0)
	var p1_l := _v3(v_in_int[1], y_brick)
	var n_p0_ramp := (p1_l - p0_l).cross(p0_r - p0_l).normalized()
	if n_p0_ramp.y < 0.0:
		n_p0_ramp = -n_p0_ramp
	b.quad("xi_mang_xam",
		_v3(v_in_int[1], y_brick), _v3(v_out_int[1], y_brick),
		_v3(v_out_int[0], y_p0), _v3(v_in_int[0], y_p0),
		n_p0_ramp, Color(0.86, 0.85, 0.82), Color(0.78, 0.78, 0.76))
	b.quad("xi_mang_xam",
		_v3(v_in_int[0], 0.0), _v3(v_out_int[0], 0.0),
		_v3(v_out_int[0], y_p0), _v3(v_in_int[0], y_p0),
		n_p0_cap, Color(0.68, 0.68, 0.67), Color(0.78, 0.78, 0.76))

	var nw0_out := _seg_out_normal(v_out_ext[0], v_out_ext[1], Vector3.FORWARD)
	var nw0_out_in := -_seg_out_normal(v_out_int[0], v_out_int[1], nw0_out)
	var nw0_in_in := _seg_out_normal(v_in_int[0], v_in_int[1], nw0_out)
	var nw0_in_out := -_seg_out_normal(v_in_ext[0], v_in_ext[1], nw0_out)
	var n0_ob_out := (nw0_out * cy_out + Vector3.UP * ch).normalized()
	var n0_ob_in := (nw0_out_in * cy_in + Vector3.UP * ch).normalized()
	var n0_ib_out := (nw0_in_out * cy_out + Vector3.UP * ch).normalized()
	var n0_ib_in := (nw0_in_in * cy_in + Vector3.UP * ch).normalized()

	b_curb.quad(ckey, _v3(v_out_bev_in[0], y_p0_curb), _v3(v_out_bev_out[0], y_p0_curb), _v3(v_out_bev_out[1], y_curb), _v3(v_out_bev_in[1], y_curb), Vector3.UP, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[0], y_p0_bo), _v3(v_out_ext[1], y_bev_out), _v3(v_out_bev_out[1], y_curb), _v3(v_out_bev_out[0], y_p0_curb), n0_ob_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[0], 0.0), _v3(v_out_ext[1], 0.0), _v3(v_out_ext[1], y_bev_out), _v3(v_out_ext[0], y_p0_bo), nw0_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_out_int[1], y_bev_in), _v3(v_out_int[0], y_p0), _v3(v_out_bev_in[0], y_p0_curb), _v3(v_out_bev_in[1], y_curb), n0_ob_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_out_int[0], y_p0), _v3(v_out_int[1], y_brick), _v3(v_out_int[1], y_bev_in)], [nw0_out_in, nw0_out_in, nw0_out_in], Builder.NO_UV, [lo_curb_step, lo_curb_step, mid_curb])
	b_curb.quad(ckey, _v3(v_out_int[0], 0.0), _v3(v_out_ext[0], 0.0), _v3(v_out_ext[0], y_p0_bo), _v3(v_out_int[0], y_p0), n_p0_cap, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_out_int[0], y_p0), _v3(v_out_ext[0], y_p0_bo), _v3(v_out_bev_out[0], y_p0_curb), _v3(v_out_bev_in[0], y_p0_curb), n_p0_cap, mid_curb, hi_curb)

	b_curb.quad(ckey, _v3(v_in_bev_out[0], y_p0_curb), _v3(v_in_bev_in[0], y_p0_curb), _v3(v_in_bev_in[1], y_curb), _v3(v_in_bev_out[1], y_curb), Vector3.UP, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[1], y_bev_out), _v3(v_in_ext[0], y_p0_bo), _v3(v_in_bev_out[0], y_p0_curb), _v3(v_in_bev_out[1], y_curb), n0_ib_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[1], 0.0), _v3(v_in_ext[0], 0.0), _v3(v_in_ext[0], y_p0_bo), _v3(v_in_ext[1], y_bev_out), nw0_in_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_in_int[0], y_p0), _v3(v_in_int[1], y_bev_in), _v3(v_in_bev_in[1], y_curb), _v3(v_in_bev_in[0], y_p0_curb), n0_ib_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_in_int[0], y_p0), _v3(v_in_int[1], y_bev_in), _v3(v_in_int[1], y_brick)], [nw0_in_in, nw0_in_in, nw0_in_in], Builder.NO_UV, [lo_curb_step, mid_curb, lo_curb_step])
	b_curb.quad(ckey, _v3(v_in_ext[0], 0.0), _v3(v_in_int[0], 0.0), _v3(v_in_int[0], y_p0), _v3(v_in_ext[0], y_p0_bo), n_p0_cap, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_in_ext[0], y_p0_bo), _v3(v_in_int[0], y_p0), _v3(v_in_bev_in[0], y_p0_curb), _v3(v_in_bev_out[0], y_p0_curb), n_p0_cap, mid_curb, hi_curb)

	# 4B. Đoạn cuối P5 [last_i - 1 -> last_i] (Z: 3.735 -> 3.485): bản dốc ngưỡng bê tông hạ mượt xuống sân bê tông (y = 0.030)
	var a_i := last_i - 1
	var b_i := last_i
	var y_p5 := 0.030
	var y_p5_curb := 0.033
	var y_p5_bo := 0.026
	var dz_p5 := maxf(0.05, absf(v_out_int[a_i].y - v_out_int[b_i].y))
	var n_p5_ramp := Vector3(0.0, dz_p5, -(y_brick - y_p5)).normalized()
	b.quad("xi_mang_xam",
		_v3(v_in_int[b_i], y_p5), _v3(v_out_int[b_i], y_p5),
		_v3(v_out_int[a_i], y_brick), _v3(v_in_int[a_i], y_brick),
		n_p5_ramp, Color(0.78, 0.78, 0.76), Color(0.86, 0.85, 0.82))
	b.quad("xi_mang_xam",
		_v3(v_in_int[b_i], 0.0), _v3(v_out_int[b_i], 0.0),
		_v3(v_out_int[b_i], y_p5), _v3(v_in_int[b_i], y_p5),
		Vector3.FORWARD, Color(0.68, 0.68, 0.67), Color(0.78, 0.78, 0.76))

	var nw5_out := _seg_out_normal(v_out_ext[a_i], v_out_ext[b_i], Vector3.LEFT)
	var nw5_out_in := -_seg_out_normal(v_out_int[a_i], v_out_int[b_i], nw5_out)
	var nw5_in_in := _seg_out_normal(v_in_int[a_i], v_in_int[b_i], nw5_out)
	var nw5_in_out := -_seg_out_normal(v_in_ext[a_i], v_in_ext[b_i], nw5_out)
	var n5_ob_out := (nw5_out * cy_out + Vector3.UP * ch).normalized()
	var n5_ob_in := (nw5_out_in * cy_in + Vector3.UP * ch).normalized()
	var n5_ib_out := (nw5_in_out * cy_out + Vector3.UP * ch).normalized()
	var n5_ib_in := (nw5_in_in * cy_in + Vector3.UP * ch).normalized()

	b_curb.quad(ckey, _v3(v_out_bev_in[b_i], y_p5_curb), _v3(v_out_bev_out[b_i], y_p5_curb), _v3(v_out_bev_out[a_i], y_curb), _v3(v_out_bev_in[a_i], y_curb), Vector3.UP, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[a_i], y_bev_out), _v3(v_out_ext[b_i], y_p5_bo), _v3(v_out_bev_out[b_i], y_p5_curb), _v3(v_out_bev_out[a_i], y_curb), n5_ob_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[a_i], 0.0), _v3(v_out_ext[b_i], 0.0), _v3(v_out_ext[b_i], y_p5_bo), _v3(v_out_ext[a_i], y_bev_out), nw5_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_out_int[b_i], y_p5), _v3(v_out_int[a_i], y_bev_in), _v3(v_out_bev_in[a_i], y_curb), _v3(v_out_bev_in[b_i], y_p5_curb), n5_ob_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_out_int[b_i], y_p5), _v3(v_out_int[a_i], y_brick), _v3(v_out_int[a_i], y_bev_in)], [nw5_out_in, nw5_out_in, nw5_out_in], Builder.NO_UV, [lo_curb_step, lo_curb_step, mid_curb])
	b_curb.quad(ckey, _v3(v_out_int[b_i], 0.0), _v3(v_out_ext[b_i], 0.0), _v3(v_out_ext[b_i], y_p5_bo), _v3(v_out_int[b_i], y_p5), Vector3.FORWARD, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_out_int[b_i], y_p5), _v3(v_out_ext[b_i], y_p5_bo), _v3(v_out_bev_out[b_i], y_p5_curb), _v3(v_out_bev_in[b_i], y_p5_curb), Vector3.FORWARD, mid_curb, hi_curb)

	b_curb.quad(ckey, _v3(v_in_bev_out[b_i], y_p5_curb), _v3(v_in_bev_in[b_i], y_p5_curb), _v3(v_in_bev_in[a_i], y_curb), _v3(v_in_bev_out[a_i], y_curb), Vector3.UP, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[b_i], y_p5_bo), _v3(v_in_ext[a_i], y_bev_out), _v3(v_in_bev_out[a_i], y_curb), _v3(v_in_bev_out[b_i], y_p5_curb), n5_ib_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[b_i], 0.0), _v3(v_in_ext[a_i], 0.0), _v3(v_in_ext[a_i], y_bev_out), _v3(v_in_ext[b_i], y_p5_bo), nw5_in_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_in_int[a_i], y_bev_in), _v3(v_in_int[b_i], y_p5), _v3(v_in_bev_in[b_i], y_p5_curb), _v3(v_in_bev_in[a_i], y_curb), n5_ib_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_in_int[a_i], y_brick), _v3(v_in_int[b_i], y_p5), _v3(v_in_int[a_i], y_bev_in)], [nw5_in_in, nw5_in_in, nw5_in_in], Builder.NO_UV, [lo_curb_step, lo_curb_step, mid_curb])
	b_curb.quad(ckey, _v3(v_in_ext[b_i], 0.0), _v3(v_in_int[b_i], 0.0), _v3(v_in_int[b_i], y_p5), _v3(v_in_ext[b_i], y_p5_bo), Vector3.FORWARD, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_in_ext[b_i], y_p5_bo), _v3(v_in_int[b_i], y_p5), _v3(v_in_bev_in[b_i], y_p5_curb), _v3(v_in_bev_out[b_i], y_p5_curb), Vector3.FORWARD, mid_curb, hi_curb)

	# 5. Bịt mặt cắt đầu bó vỉa ngoài tại 2 đầu Cửa 2 (Z = 11.90 & Z = 13.50)
	if g2_curb_start_idx >= 0:
		var t_g2n: Vector2 = samples[g2_curb_start_idx]["tan"]
		_cap_walkway_curb_end(b_curb, ckey, v_out_ext[g2_curb_start_idx], v_out_bev_out[g2_curb_start_idx], v_out_bev_in[g2_curb_start_idx], v_out_int[g2_curb_start_idx],
			y_brick, y_bev_in, y_bev_out, y_curb, Vector3(t_g2n.x, 0.0, t_g2n.y), lo_curb, mid_curb, hi_curb)
	if g2_split_idx >= 0:
		var t_g2s: Vector2 = samples[g2_split_idx]["tan"]
		_cap_walkway_curb_end(b_curb, ckey, v_out_ext[g2_split_idx], v_out_bev_out[g2_split_idx], v_out_bev_in[g2_split_idx], v_out_int[g2_split_idx],
			y_brick, y_bev_in, y_bev_out, y_curb, Vector3(-t_g2s.x, 0.0, -t_g2s.y), lo_curb, mid_curb, hi_curb)

	# 6. Nhánh ngang giữa Z = -11.55 nối từ Tòa trái (-16.93, -11.55) sang trục nghiêng Tây với ngã ba chữ T miter sạch
	_build_west_central_branch(b, b_curb, wp, v_in_ext, v_in_bev_out, v_in_bev_in, v_in_int, tj_n_idx, tj_s_idx)


## Hộp thành Đông Sân thể dục cắt mặt +X từ y_east_bot lên y_top và chia má bên 2 nhịp qua Mốc 1 khớp dốc S-ease.
func _build_east_court_curb_seg(b_curb: Builder, key: String, x0: float, x1: float, za: float, zb: float, y_court: float, y_top: float, y_east_bot: float, y_walk_curb: float, jamb_north: bool, jamb_south: bool, lo: Color, hi: Color) -> void:
	if zb - za <= 0.001 or x1 - x0 <= 0.001:
		return
	b_curb.quad(key, Vector3(x0, y_top, za), Vector3(x1, y_top, za), Vector3(x1, y_top, zb), Vector3(x0, y_top, zb), Vector3.UP, hi, hi)
	if y_top - y_court > 0.0005:
		b_curb.quad(key, Vector3(x0, y_court, za), Vector3(x0, y_court, zb), Vector3(x0, y_top, zb), Vector3(x0, y_top, za), Vector3.LEFT, lo, hi)
	if y_top - y_east_bot > 0.0005:
		var lo_e := lo.lerp(hi, clampf(y_east_bot / maxf(0.01, y_top), 0.0, 1.0))
		b_curb.quad(key, Vector3(x1, y_east_bot, zb), Vector3(x1, y_east_bot, za), Vector3(x1, y_top, za), Vector3(x1, y_top, zb), Vector3.RIGHT, lo_e, hi)
	var xm := lerpf(x0, x1, 0.5)
	var ym := lerpf(y_court, y_walk_curb, 0.46)
	if jamb_north:
		b_curb.quad(key, Vector3(xm, ym, za), Vector3(x0, y_court, za), Vector3(x0, y_top, za), Vector3(xm, y_top, za), Vector3.FORWARD, lo, hi)
		b_curb.quad(key, Vector3(x1, y_walk_curb, za), Vector3(xm, ym, za), Vector3(xm, y_top, za), Vector3(x1, y_top, za), Vector3.FORWARD, lo, hi)
	if jamb_south:
		b_curb.quad(key, Vector3(x0, y_court, zb), Vector3(xm, ym, zb), Vector3(xm, y_top, zb), Vector3(x0, y_top, zb), Vector3.BACK, lo, hi)
		b_curb.quad(key, Vector3(xm, ym, zb), Vector3(x1, y_walk_curb, zb), Vector3(x1, y_top, zb), Vector3(xm, y_top, zb), Vector3.BACK, lo, hi)


func _emit_s_ease_ramp_skirt(b: Builder, key: String, x_top: float, x_mid: float, xb: float, z_plane: float, y_court: float, y_walk_curb: float, y_brick: float, face_south: bool) -> void:
	var xs: Array[float] = [
		x_top,
		lerpf(x_top, x_mid, 0.5),
		x_mid,
		lerpf(x_mid, xb, 0.5),
		xb,
	]
	var ys: Array[float] = [
		y_court,
		lerpf(y_court, y_walk_curb, 0.46),
		y_walk_curb,
		lerpf(y_walk_curb, y_brick, 0.56),
		y_brick,
	]
	var n_side := Vector3.BACK if face_south else Vector3.FORWARD
	var lo_side := Color(0.64, 0.64, 0.62)
	var hi_side := Color(0.86, 0.85, 0.82)
	for s in 4:
		b.quad(key,
			Vector3(xs[s], 0.0, z_plane), Vector3(xs[s + 1], 0.0, z_plane),
			Vector3(xs[s + 1], ys[s + 1], z_plane), Vector3(xs[s], ys[s], z_plane),
			n_side, lo_side, hi_side)


func _paint_volleyball_lines(b: Builder, key: String, center: Vector2, court_w: float, court_l: float, attack_off: float, lw: float, y_line: float) -> void:
	var hlw := lw * 0.5
	var x0 := center.x - court_w * 0.5
	var x1 := center.x + court_w * 0.5
	var z0 := center.y - court_l * 0.5
	var z1 := center.y + court_l * 0.5
	_paint_quad_xz(b, key, x0, x1, z0, z0 + lw, y_line)
	_paint_quad_xz(b, key, x0, x1, z1 - lw, z1, y_line)
	_paint_quad_xz(b, key, x0, x0 + lw, z0 + lw, z1 - lw, y_line)
	_paint_quad_xz(b, key, x1 - lw, x1, z0 + lw, z1 - lw, y_line)
	_paint_quad_xz(b, key, x0 + lw, x1 - lw, center.y - hlw, center.y + hlw, y_line)
	_paint_quad_xz(b, key, x0 + lw, x1 - lw, center.y - attack_off - hlw, center.y - attack_off + hlw, y_line)
	_paint_quad_xz(b, key, x0 + lw, x1 - lw, center.y + attack_off - hlw, center.y + attack_off + hlw, y_line)


## Sân thể dục chữ L khu Tây:
## - Cánh Đông-Bắc: X in [-66.20 .. -46.40], Z in [-29.30 .. -9.20]; Đế Nam: X in [-80.00 .. -46.40], Z in [-9.20 .. +14.70].
## - Thành bó vỉa 6 cạnh bo_via_da nổi +0.014 u, mở dốc Nam [-65.50 .. -57.25] & Cửa 2 Đông [11.90 .. 13.50].
## - Nền viền xanh san_the_thao_xanh + 3 tấm sân rời nhau (+0.003 u, 0% Z-fighting): 2 sân Bóng Chuyền xám & 1 sân Bóng Rổ cam.
func _build_sports_court(b: Builder, b_curb: Builder, wp: Dictionary) -> void:
	var x_arm_w := -66.20
	var x_base_w := -80.00
	var x1 := X_COURT_EAST
	var z_arm_n := -29.30
	var z_step := -9.20
	var z1 := 14.70
	var cw := clampf(court_curb_width, 0.10, 0.50)
	var y_court := court_height
	var y_curb := y_court + 0.014
	var y_brick := walk_brick_height
	var y_walk_curb := maxf(walk_curb_height, y_brick + 0.036)

	var lo_court := Color(0.76, 0.78, 0.81)
	var hi_court := Color(0.92, 0.94, 0.96)
	var lo_apron := Color(0.78, 0.82, 0.88)
	var hi_apron := Color(0.92, 0.95, 0.99)
	var lo_bb := Color(0.95, 0.78, 0.72)
	var hi_bb := Color(1.0, 0.86, 0.80)
	var lo_curb := Color(0.56, 0.57, 0.58)
	var hi_curb := Color(0.78, 0.79, 0.78)

	var open_x0 := -65.50
	var open_x1 := -57.25
	var z_ramp_top := z1 - cw
	var z_ramp_bot := 15.8
	var yc := concrete_height
	var lo_ramp := Color(0.64, 0.64, 0.62)
	var hi_ramp := Color(0.78, 0.78, 0.76)

	var g2_z0: float = wp["g2_z0"]
	var g2_z1: float = wp["g2_z1"]
	var g2_ramp_pts: Array[Vector2] = wp["g2_ramp_pts"]
	var x_ramp_top := x1 - cw

	# 1. Thành bó vỉa 6 cạnh bo_via_da dày 0.20 u, cao y_court + 0.014 (chia rời hoàn toàn 0% chồng hộp)
	_slab_rect(b_curb, "bo_via_da", x_arm_w, x1, z_arm_n, z_arm_n + cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x_arm_w, x_arm_w + cw, z_arm_n + cw, z_step + cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x_base_w + cw, x_arm_w, z_step, z_step + cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x_base_w, x_base_w + cw, z_step, z1 - cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x_base_w, open_x0, z1 - cw, z1, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", open_x1, x1, z1 - cw, z1, 0.0, y_curb, lo_curb, hi_curb)

	# Thành Đông cắt Cửa 2 duy nhất tại Z in [11.90 .. 13.50]
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, z_arm_n + cw, g2_z0, y_court, y_curb, 0.0, y_walk_curb, false, true, lo_curb, hi_curb)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, g2_z1, z1 - cw, y_court, y_curb, 0.0, y_walk_curb, true, false, lo_curb, hi_curb)

	# 2. Bản dốc bê tông Đông Cửa 2 (S-ease 4 dải + má vách xuống y = 0.0 ở hai đầu Bắc/Nam)
	for m in range(g2_ramp_pts.size() - 1):
		var pt0: Vector2 = g2_ramp_pts[m]
		var pt1: Vector2 = g2_ramp_pts[m + 1]
		_emit_s_ease_ramp_strip(b, "xi_mang_xam", x_ramp_top, x1, pt0.x, pt1.x, pt0.y, pt1.y, y_court, y_walk_curb, y_brick)
		if m == 0:
			_emit_s_ease_ramp_skirt(b, "xi_mang_xam", x_ramp_top, x1, pt0.x, pt0.y, y_court, y_walk_curb, y_brick, false)
		if m == g2_ramp_pts.size() - 2:
			_emit_s_ease_ramp_skirt(b, "xi_mang_xam", x_ramp_top, x1, pt1.x, pt1.y, y_court, y_walk_curb, y_brick, true)

	# 3. Tấm dốc bê tông Nam [-65.50 .. -57.25] nối từ mép sân (Z = 14.50, y = y_court) xuống đường (Z = 15.80, y = yc)
	var n_slope := Vector3(0.0, z_ramp_bot - z_ramp_top, y_court - yc).normalized()
	b.quad("xi_mang_xam",
		Vector3(open_x0, y_court, z_ramp_top), Vector3(open_x1, y_court, z_ramp_top),
		Vector3(open_x1, yc, z_ramp_bot), Vector3(open_x0, yc, z_ramp_bot),
		n_slope, hi_ramp, hi_ramp)
	b.quad("xi_mang_xam",
		Vector3(open_x0, 0.0, z_ramp_top), Vector3(open_x0, 0.0, z_ramp_bot),
		Vector3(open_x0, yc, z_ramp_bot), Vector3(open_x0, y_court, z_ramp_top),
		Vector3.LEFT, lo_ramp, hi_ramp)
	b.quad("xi_mang_xam",
		Vector3(open_x1, 0.0, z_ramp_bot), Vector3(open_x1, 0.0, z_ramp_top),
		Vector3(open_x1, y_court, z_ramp_top), Vector3(open_x1, yc, z_ramp_bot),
		Vector3.RIGHT, lo_ramp, hi_ramp)
	b.quad("xi_mang_xam",
		Vector3(open_x1, 0.0, z_ramp_top), Vector3(open_x0, 0.0, z_ramp_top),
		Vector3(open_x0, y_court, z_ramp_top), Vector3(open_x1, y_court, z_ramp_top),
		Vector3.FORWARD, lo_ramp, hi_ramp)
	b.quad("xi_mang_xam",
		Vector3(open_x0, 0.0, z_ramp_bot), Vector3(open_x1, 0.0, z_ramp_bot),
		Vector3(open_x1, yc, z_ramp_bot), Vector3(open_x0, yc, z_ramp_bot),
		Vector3.BACK, lo_ramp, hi_ramp)

	# 4. Viền nền xanh dương san_the_thao_xanh chia 12 ô rời quanh 3 mặt sân (y = y_court = 0.180, 0% Z-fighting)
	var x_in_arm_w := x_arm_w + cw
	var x_in_base_w := x_base_w + cw
	var z_in_arm_n := z_arm_n + cw
	var z_in_step := z_step + cw
	var x_mid_aisle := -64.50

	# Cánh Đông-Bắc quanh Sân Bóng Chuyền #1 [-62.30 .. -50.80] × [-26.65 .. -9.65]
	_slab_rect(b, "san_the_thao_xanh", x_in_arm_w, x_ramp_top, z_in_arm_n, -26.65, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_in_arm_w, x_ramp_top, -9.65, z_in_step, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_in_arm_w, -62.30, -26.65, -9.65, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", -50.80, x_ramp_top, -26.65, -9.65, 0.0, y_court, lo_apron, hi_apron)

	# Nửa Tây Đế Nam quanh Sân Bóng Chuyền #2 [-78.25 .. -66.75] × [-5.60 .. +11.40]
	_slab_rect(b, "san_the_thao_xanh", x_in_base_w, x_mid_aisle, z_in_step, -5.60, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_in_base_w, x_mid_aisle, 11.40, z_ramp_top, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_in_base_w, -78.25, -5.60, 11.40, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", -66.75, x_mid_aisle, -5.60, 11.40, 0.0, y_court, lo_apron, hi_apron)

	# Nửa Đông Đế Nam quanh Sân Bóng Rổ [-62.30 .. -50.80] × [-5.80 .. +11.40]
	_slab_rect(b, "san_the_thao_xanh", x_mid_aisle, x_ramp_top, z_in_step, -5.80, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_mid_aisle, x_ramp_top, 11.40, z_ramp_top, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", x_mid_aisle, -62.30, -5.80, 11.40, 0.0, y_court, lo_apron, hi_apron)
	_slab_rect(b, "san_the_thao_xanh", -50.80, x_ramp_top, -5.80, 11.40, 0.0, y_court, lo_apron, hi_apron)

	# 5. Ba tấm mặt sân rời nhau nâng +0.003 u trên y_court (có gờ cạnh 3 mm sắc nét, 0% Z-fighting)
	var y_slab := y_court + 0.003
	var y_line := y_slab + 0.003
	var lw := 0.06
	var hlw := lw * 0.5

	# 5A. Sân Bóng Chuyền #1 (Đông-Bắc, bê tông xám be_tong_san_the_thao)
	_slab_rect(b, "be_tong_san_the_thao", -62.30, -50.80, -26.65, -9.65, 0.0, y_slab, lo_court, hi_court)
	_paint_volleyball_lines(b, "vien_trang_san", Vector2(-56.55, -18.15), 8.60, 15.40, 2.60, lw, y_line)

	# 5B. Sân Bóng Chuyền #2 (Tây-Nam, bê tông xám be_tong_san_the_thao)
	_slab_rect(b, "be_tong_san_the_thao", -78.25, -66.75, -5.60, 11.40, 0.0, y_slab, lo_court, hi_court)
	_paint_volleyball_lines(b, "vien_trang_san", Vector2(-72.50, 2.90), 8.60, 15.40, 2.60, lw, y_line)

	# 5C. Sân Bóng Rổ (Đông-Nam, cam đất san_bong_ro_cam)
	_slab_rect(b, "san_bong_ro_cam", -62.30, -50.80, -5.80, 11.40, 0.0, y_slab, lo_bb, hi_bb)
	var bb_cx := -56.55
	var bb_cz := 2.80
	var bb_x0 := -61.55
	var bb_x1 := -51.55
	var bb_z0 := -5.10
	var bb_z1 := 10.70

	# Biên ngoài 10.0 m × 15.8 m (tách 4 cạnh rời 0% chồng góc)
	_paint_quad_xz(b, "vien_trang_san", bb_x0, bb_x1, bb_z0, bb_z0 + lw, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_x0, bb_x1, bb_z1 - lw, bb_z1, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_x0, bb_x0 + lw, bb_z0 + lw, bb_z1 - lw, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_x1 - lw, bb_x1, bb_z0 + lw, bb_z1 - lw, y_line)

	# Vòng tròn giữa sân R = 1.50 m & vạch giữa sân Z = +2.80 tách 3 đoạn né vòng tròn
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx, bb_cz), 1.50, lw, 0.0, TAU, 24, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_x0 + lw, bb_cx - 1.50 - hlw, bb_cz - hlw, bb_cz + hlw, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_cx - 1.50 + hlw, bb_cx + 1.50 - hlw, bb_cz - hlw, bb_cz + hlw, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_cx + 1.50 + hlw, bb_x1 - lw, bb_cz - hlw, bb_cz + hlw, y_line)

	# 2 Khu vực hình thang/chữ nhật dưới rổ (rộng 3.60 m × sâu 4.20 m) + nửa vòng tròn ném phạt R = 1.50 m
	var kx0 := bb_cx - 1.80
	var kx1 := bb_cx + 1.80
	var z_ft_n := bb_z0 + 4.20
	_paint_quad_xz(b, "vien_trang_san", kx0 - hlw, kx0 + hlw, bb_z0 + lw, z_ft_n - hlw, y_line)
	_paint_quad_xz(b, "vien_trang_san", kx1 - hlw, kx1 + hlw, bb_z0 + lw, z_ft_n - hlw, y_line)
	_paint_quad_xz(b, "vien_trang_san", kx0 - hlw, kx1 + hlw, z_ft_n - hlw, z_ft_n + hlw, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx, z_ft_n + hlw), 1.50, lw, 0.0, PI, 14, y_line)

	var z_ft_s := bb_z1 - 4.20
	_paint_quad_xz(b, "vien_trang_san", kx0 - hlw, kx0 + hlw, z_ft_s + hlw, bb_z1 - lw, y_line)
	_paint_quad_xz(b, "vien_trang_san", kx1 - hlw, kx1 + hlw, z_ft_s + hlw, bb_z1 - lw, y_line)
	_paint_quad_xz(b, "vien_trang_san", kx0 - hlw, kx1 + hlw, z_ft_s - hlw, z_ft_s + hlw, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx, z_ft_s - hlw), 1.50, lw, PI, TAU, 14, y_line)

	# 2 Cung vòng 3 điểm R = 4.35 m + đoạn thẳng góc tiếp tuyến trơn G1
	var dx_3pt := 4.20
	var r_3pt := 4.35
	var r_fillet := 0.80
	var d_cen := r_3pt - r_fillet
	var dx_fc := dx_3pt - r_fillet
	var dz_fc := sqrt(maxf(0.01, d_cen * d_cen - dx_fc * dx_fc))
	var ang_tan := atan2(dz_fc, dx_fc)

	var c_hoop_n := Vector2(bb_cx, bb_z0 + 1.50)
	var z_n_join := c_hoop_n.y + dz_fc
	_paint_quad_xz(b, "vien_trang_san", bb_cx - dx_3pt - hlw, bb_cx - dx_3pt + hlw, bb_z0 + lw, z_n_join, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_cx + dx_3pt - hlw, bb_cx + dx_3pt + hlw, bb_z0 + lw, z_n_join, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx + dx_fc, z_n_join), r_fillet, lw, 0.0, ang_tan, 4, y_line)
	_paint_arc_xz(b, "vien_trang_san", c_hoop_n, r_3pt, lw, ang_tan, PI - ang_tan, 16, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx - dx_fc, z_n_join), r_fillet, lw, PI - ang_tan, PI, 4, y_line)

	var c_hoop_s := Vector2(bb_cx, bb_z1 - 1.50)
	var z_s_join := c_hoop_s.y - dz_fc
	_paint_quad_xz(b, "vien_trang_san", bb_cx - dx_3pt - hlw, bb_cx - dx_3pt + hlw, z_s_join, bb_z1 - lw, y_line)
	_paint_quad_xz(b, "vien_trang_san", bb_cx + dx_3pt - hlw, bb_cx + dx_3pt + hlw, z_s_join, bb_z1 - lw, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx - dx_fc, z_s_join), r_fillet, lw, PI, PI + ang_tan, 4, y_line)
	_paint_arc_xz(b, "vien_trang_san", c_hoop_s, r_3pt, lw, PI + ang_tan, TAU - ang_tan, 16, y_line)
	_paint_arc_xz(b, "vien_trang_san", Vector2(bb_cx + dx_fc, z_s_join), r_fillet, lw, TAU - ang_tan, TAU, 4, y_line)


static func clear_caches() -> void:
	pass


func _ensure_instance_materials(mats: Dictionary) -> void:
	if _mat_gach_do_san == null:
		var base_paver: Material = mats.get("gach_do_san", null)
		if base_paver is ShaderMaterial:
			_mat_gach_do_san = (base_paver as ShaderMaterial).duplicate() as ShaderMaterial
			_mat_gach_do_san.set_shader_parameter("c0", Color.html("#823f2c"))
			_mat_gach_do_san.set_shader_parameter("c1", Color.html("#ad583d"))
			_mat_gach_do_san.set_shader_parameter("c2", Color.html("#c96e4d"))
			_mat_gach_do_san.set_shader_parameter("c3", Color.html("#de8663"))
			_mat_gach_do_san.set_shader_parameter("m0", Color.html("#534842"))
			_mat_gach_do_san.set_shader_parameter("m1", Color.html("#6b5e56"))
			_mat_gach_do_san.set_shader_parameter("m2", Color.html("#82746a"))
			_mat_gach_do_san.set_shader_parameter("bump", 0.78)
			_mat_gach_do_san.set_shader_parameter("wear", 0.12)
		else:
			_mat_gach_do_san = Palette._smat(14, ["#823f2c", "#ad583d", "#c96e4d", "#de8663"], {"course": 13.0, "rough": 0.78, "spec": 0.22, "bump": 0.78})

	if _mat_gach_via_he_nam == null:
		var sh_sw := Shader.new()
		sh_sw.code = GACH_VIA_HE_NAM_SHADER_CODE
		_mat_gach_via_he_nam = ShaderMaterial.new()
		_mat_gach_via_he_nam.shader = sh_sw
		_mat_gach_via_he_nam.set_shader_parameter("c0", Color.html("#6e4244"))
		_mat_gach_via_he_nam.set_shader_parameter("c1", Color.html("#935b56"))
		_mat_gach_via_he_nam.set_shader_parameter("c2", Color.html("#b5776d"))
		_mat_gach_via_he_nam.set_shader_parameter("c3", Color.html("#d19b8e"))
		_mat_gach_via_he_nam.set_shader_parameter("mortar_dark", Color.html("#665b57"))
		_mat_gach_via_he_nam.set_shader_parameter("mortar_light", Color.html("#887c76"))
		_mat_gach_via_he_nam.set_shader_parameter("texel", 32.0)
		_mat_gach_via_he_nam.set_shader_parameter("tile_size", 1.39 / 3.0)
		_mat_gach_via_he_nam.set_shader_parameter("grid_origin", Vector2(20.05, 35.96))
		_mat_gach_via_he_nam.set_shader_parameter("rough", 0.80)
		_mat_gach_via_he_nam.set_shader_parameter("spec", 0.18)
		_mat_gach_via_he_nam.set_shader_parameter("bump", 0.44)

	if _mat_gach_loi_di_tay == null:
		var sh_hex := Shader.new()
		sh_hex.code = GACH_LOI_DI_TAY_SHADER_CODE
		_mat_gach_loi_di_tay = ShaderMaterial.new()
		_mat_gach_loi_di_tay.shader = sh_hex
		_mat_gach_loi_di_tay.set_shader_parameter("y0", Color.html("#5e4332"))
		_mat_gach_loi_di_tay.set_shader_parameter("y1", Color.html("#7c5941"))
		_mat_gach_loi_di_tay.set_shader_parameter("y2", Color.html("#997051"))
		_mat_gach_loi_di_tay.set_shader_parameter("y3", Color.html("#b48966"))
		_mat_gach_loi_di_tay.set_shader_parameter("r0", Color.html("#57332c"))
		_mat_gach_loi_di_tay.set_shader_parameter("r1", Color.html("#75453a"))
		_mat_gach_loi_di_tay.set_shader_parameter("r2", Color.html("#925849"))
		_mat_gach_loi_di_tay.set_shader_parameter("r3", Color.html("#ad6f5c"))
		_mat_gach_loi_di_tay.set_shader_parameter("j0", Color.html("#463026"))
		_mat_gach_loi_di_tay.set_shader_parameter("j1", Color.html("#614435"))
		_mat_gach_loi_di_tay.set_shader_parameter("j2", Color.html("#84624c"))
		_mat_gach_loi_di_tay.set_shader_parameter("texel", 32.0)
		_mat_gach_loi_di_tay.set_shader_parameter("hex_pitch", 7.5)
		_mat_gach_loi_di_tay.set_shader_parameter("joint_width", 0.46)
		_mat_gach_loi_di_tay.set_shader_parameter("bevel_width", 0.95)
		_mat_gach_loi_di_tay.set_shader_parameter("rough", 0.85)
		_mat_gach_loi_di_tay.set_shader_parameter("spec", 0.16)
		_mat_gach_loi_di_tay.set_shader_parameter("bump", 0.30)

	if _mat_tam_dan_muong == null:
		var sh_slab := Shader.new()
		sh_slab.code = TAM_DAN_MUONG_SHADER_CODE
		_mat_tam_dan_muong = ShaderMaterial.new()
		_mat_tam_dan_muong.shader = sh_slab
		_mat_tam_dan_muong.set_shader_parameter("c0", Color.html("#6e6a62"))
		_mat_tam_dan_muong.set_shader_parameter("c1", Color.html("#8e897f"))
		_mat_tam_dan_muong.set_shader_parameter("c2", Color.html("#ada79b"))
		_mat_tam_dan_muong.set_shader_parameter("c3", Color.html("#c8c2b4"))
		_mat_tam_dan_muong.set_shader_parameter("texel", 32.0)
		_mat_tam_dan_muong.set_shader_parameter("rough", 0.87)
		_mat_tam_dan_muong.set_shader_parameter("spec", 0.16)
		_mat_tam_dan_muong.set_shader_parameter("bump", 0.24)

	if _mat_thanh_muong == null:
		_mat_thanh_muong = Palette._cmat(["#6e6a63", "#88837a", "#a39d93", "#bdb7ac"], {"joint_step": 38.0, "agg_strength": 0.024, "rough": 0.86, "spec": 0.18, "bump": 0.16})

	if _mat_hoc_muong_toi == null:
		_mat_hoc_muong_toi = Palette._smat(11, ["#030406", "#06080b", "#0a0d12", "#0f131a"], {"rough": 0.99, "spec": 0.01, "bump": 0.0})

	if _mat_curb_west == null:
		var base_curb_mat: Material = mats.get("bo_via_da", _mat_thanh_muong)
		if base_curb_mat is ShaderMaterial:
			_mat_curb_west = (base_curb_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_mat_curb_west.set_shader_parameter("c0", Color.html("#584e43"))
			_mat_curb_west.set_shader_parameter("c1", Color.html("#75695b"))
			_mat_curb_west.set_shader_parameter("c2", Color.html("#938574"))
			_mat_curb_west.set_shader_parameter("c3", Color.html("#b0a28f"))
			_mat_curb_west.set_shader_parameter("joint_step", 22.0)
			_mat_curb_west.set_shader_parameter("agg_strength", 0.032)
			_mat_curb_west.set_shader_parameter("rough", 0.86)
			_mat_curb_west.set_shader_parameter("spec", 0.18)
			_mat_curb_west.set_shader_parameter("bump", 0.15)
		else:
			_mat_curb_west = Palette._cmat(["#584e43", "#75695b", "#938574", "#b0a28f"], {"joint_step": 22.0, "agg_strength": 0.032, "rough": 0.86, "spec": 0.18, "bump": 0.15})

	if _mat_be_tong_san == null:
		var sh_court := Shader.new()
		sh_court.code = BE_TONG_SAN_THE_THAO_SHADER_CODE
		_mat_be_tong_san = ShaderMaterial.new()
		_mat_be_tong_san.shader = sh_court
		_mat_be_tong_san.set_shader_parameter("c0", Color.html("#52565e"))
		_mat_be_tong_san.set_shader_parameter("c1", Color.html("#686c73"))
		_mat_be_tong_san.set_shader_parameter("c2", Color.html("#7e8288"))
		_mat_be_tong_san.set_shader_parameter("c3", Color.html("#94979c"))
		_mat_be_tong_san.set_shader_parameter("texel", 32.0)
		_mat_be_tong_san.set_shader_parameter("court_origin", Vector2(-62.30, -26.65))
		_mat_be_tong_san.set_shader_parameter("bay_size", Vector2(3.8333, 4.25))
		_mat_be_tong_san.set_shader_parameter("rough", 0.91)
		_mat_be_tong_san.set_shader_parameter("spec", 0.13)
		_mat_be_tong_san.set_shader_parameter("bump", 0.22)

	if _mat_xi_mang_duong == null:
		var sh_road := Shader.new()
		sh_road.code = XI_MANG_DUONG_SHADER_CODE
		_mat_xi_mang_duong = ShaderMaterial.new()
		_mat_xi_mang_duong.shader = sh_road
		_mat_xi_mang_duong.set_shader_parameter("c0", Color.html("#4a4945"))
		_mat_xi_mang_duong.set_shader_parameter("c1", Color.html("#686761"))
		_mat_xi_mang_duong.set_shader_parameter("c2", Color.html("#89877f"))
		_mat_xi_mang_duong.set_shader_parameter("c3", Color.html("#aba89e"))
		_mat_xi_mang_duong.set_shader_parameter("texel", 32.0)
		_mat_xi_mang_duong.set_shader_parameter("slab_size", 2.8)
		_mat_xi_mang_duong.set_shader_parameter("rough", 0.94)
		_mat_xi_mang_duong.set_shader_parameter("spec", 0.06)
		_mat_xi_mang_duong.set_shader_parameter("bump", 0.34)

	if _mat_dat_la_kho == null:
		var sh_soil := Shader.new()
		sh_soil.code = DAT_LA_KHO_SHADER_CODE
		_mat_dat_la_kho = ShaderMaterial.new()
		_mat_dat_la_kho.shader = sh_soil
		_mat_dat_la_kho.set_shader_parameter("c0", Color.html("#5e4736"))
		_mat_dat_la_kho.set_shader_parameter("c1", Color.html("#735743"))
		_mat_dat_la_kho.set_shader_parameter("c2", Color.html("#876850"))
		_mat_dat_la_kho.set_shader_parameter("c3", Color.html("#9c7a60"))
		_mat_dat_la_kho.set_shader_parameter("texel", 32.0)
		_mat_dat_la_kho.set_shader_parameter("rough", 0.92)
		_mat_dat_la_kho.set_shader_parameter("spec", 0.08)
		_mat_dat_la_kho.set_shader_parameter("bump", 0.30)

	if _mat_vb_xanh == null:
		_mat_vb_xanh = Palette._smat(11, ["#15386e", "#1c4b91", "#245fb5", "#3276d9"], {"rough": 0.74, "spec": 0.22, "bump": 0.03})

	if _mat_vb_xanh_sang == null:
		_mat_vb_xanh_sang = Palette._smat(11, ["#103066", "#17458c", "#215cb5", "#3175d6"], {"rough": 0.74, "spec": 0.22, "bump": 0.03})

	if _mat_san_bong_ro_cam == null:
		_mat_san_bong_ro_cam = Palette._smat(11, ["#7a230a", "#a3330f", "#c94416", "#e35a20"], {"rough": 0.74, "spec": 0.22, "bump": 0.03})

	if _mat_vach_trang == null:
		_mat_vach_trang = Palette._smat(11, ["#d8dee6", "#e8edf3", "#f5f8fb", "#ffffff"], {"rough": 0.62, "spec": 0.26, "bump": 0.02})

	if _mat_thep_fallback == null:
		_mat_thep_fallback = Palette._smat(11, ["#3d434d", "#565e6b", "#737d8c", "#949fad"], {"rough": 0.45, "spec": 0.52, "bump": 0.05})

	mats["gach_do_san"] = _mat_gach_do_san
	mats["gach_via_he_nam"] = _mat_gach_via_he_nam
	mats["gach_do_loi_di"] = _mat_gach_loi_di_tay
	mats["tam_dan_muong"] = _mat_tam_dan_muong
	mats["thanh_muong_be_tong"] = _mat_thanh_muong
	mats["hoc_muong_toi"] = _mat_hoc_muong_toi
	mats["bo_via_loi_di_tay"] = _mat_curb_west
	mats["be_tong_san_the_thao"] = _mat_be_tong_san
	mats["xi_mang_duong_noi_bo"] = _mat_xi_mang_duong
	mats["dat_la_kho_vuon"] = _mat_dat_la_kho
	mats["san_bong_chuyen_xanh"] = _mat_vb_xanh
	mats["san_bong_chuyen_xanh_sang"] = _mat_vb_xanh_sang
	mats["san_bong_ro_cam"] = _mat_san_bong_ro_cam
	mats["san_the_thao_xanh"] = _mat_vb_xanh
	mats["vien_trang_san"] = mats.get("vien_trang_san", _mat_vach_trang)
	mats["vach_son_trang_san"] = _mat_vach_trang

	mats["nhua_duong"] = mats.get("nhua_duong", _mat_hoc_muong_toi)
	mats["khung_thep_xam"] = mats.get("khung_thep_xam", _mat_thep_fallback)
	mats["xi_mang_xam"] = mats.get("xi_mang_xam", _mat_be_tong_san)
	mats["bo_via_da"] = mats.get("bo_via_da", _mat_thanh_muong)


func _build(root: Node3D) -> void:
	var mats: Dictionary = Palette.materials().duplicate()
	_ensure_instance_materials(mats)

	var b_flat := Builder.new()
	b_flat.mats = mats
	var b_curb := Builder.new()
	b_curb.mats = mats
	var wp: Dictionary = _walkway_params()

	_build_concrete_network(b_flat, b_curb)
	_build_red_courtyard(b_flat, b_curb)
	_build_west_red_walkway(b_flat, b_curb, wp)
	_build_sports_court(b_flat, b_curb, wp)

	if not b_flat.tools.is_empty():
		root.add_child(b_flat.commit("MatSanDuong", false))
	if not b_curb.tools.is_empty():
		root.add_child(b_curb.commit("BoViaDa", true))
