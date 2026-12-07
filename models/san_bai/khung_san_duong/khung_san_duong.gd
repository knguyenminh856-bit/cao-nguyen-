@tool
extends "res://hd2d/core/gen.gd"
## Vòng 2/3 — Khung Sân Gạch Đỏ & Mương Đan Thoát Nước Vát Khuôn Đúc, Lối Đi Gạch Lục Giác Tự Chèn Khu Tây,
## Mạng Đường Bê Tông Khe Cắt 3m Có Song Chắn Cống Khung Thép V & Vỉa Hè Gạch Nguyên Viên Ngoài Rào Nam,
## Sân Thể Dục Kép (Bóng Rổ Cung 3 Điểm Tiếp Tuyến G1 + Bóng Chuyền Xanh Sơn Phủ Acrylic Liền Mạch)
## (1 u = 1 m = 32 texels, 100% gl_compatibility / WebGL2, 0% chồng mặt đồng phẳng).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const WALK_OPEN_PTS := [
	Vector2(-15.80, -11.55),
	Vector2(-45.572, -11.55),
	Vector2(-45.572, 13.85),
	Vector2(-35.60, 20.375),
	Vector2(-6.625, 20.375),
	Vector2(-6.625, 3.30),
]

const GATE2_Z0 := 12.40
const GATE2_Z1 := 14.00
const X_COURT_EAST := -46.400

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

uniform vec3 c0 : source_color = vec3(0.333, 0.322, 0.302);
uniform vec3 c1 : source_color = vec3(0.529, 0.510, 0.475);
uniform vec3 c2 : source_color = vec3(0.612, 0.588, 0.549);
uniform vec3 c3 : source_color = vec3(0.690, 0.667, 0.624);
uniform float texel = 32.0;
uniform vec2 court_origin = vec2(-72.20, -19.40);
uniform vec2 bay_size = vec2(4.2667, 4.2375);
uniform float rough = 0.90;
uniform float spec = 0.13;
uniform float bump = 0.10;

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
			return vec2(0.10, 0.22);
		}
	}
	float grain = (vnoise(t * 0.11) - 0.5) * 0.10 + (vnoise(t * 0.29 + vec2(5.3, 5.3)) - 0.5) * 0.06 + (hash12(t) - 0.5) * 0.04;
	float damp = smoothstep(0.56, 0.86, vnoise(t * 0.032 + vec2(11.3, 4.7))) * 0.045;
	float v = 0.64 + grain - damp;
	return vec2(clamp(v, 0.35, 0.95), 0.72 + grain * 0.60);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	bool is_flat = abs(wnrm.y) > 0.5;
	vec2 uv = is_flat ? (wpos.xz - court_origin) : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.045, 0.18, fw);
	float seam_half = clamp(0.55 * fw, 0.015, 0.032);

	vec2 t = floor(uv * texel);
	vec2 p = court_pat(t, seam_half, is_flat);
	bool is_seam = p.x < 0.25;
	vec2 px1 = is_seam ? p : court_pat(t + vec2(1.0, 0.0), seam_half, is_flat);
	vec2 py1 = is_seam ? p : court_pat(t + vec2(0.0, 1.0), seam_half, is_flat);

	float big = (vnoise(wpos.xz * 0.08 + wpos.y * 0.06) - 0.5) * 0.09;
	vec3 col;
	if (is_seam) {
		col = mix(c2, c0, mix(0.28, 0.88, detail_fade));
	} else {
		float st = clamp((p.x - 0.50) * 2.2 + big, 0.0, 1.0);
		col = st < 0.45 ? mix(c1, c2, st / 0.45) : mix(c2, c3, (st - 0.45) / 0.55);
	}
	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	float bump_eff = bump * detail_fade;
	NORMAL = normalize(NORMAL - (T * (px1.y - p.y) + B * (py1.y - p.y)) * bump_eff * 0.55);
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

uniform vec3 c0 : source_color = vec3(0.427, 0.408, 0.373);
uniform vec3 c1 : source_color = vec3(0.529, 0.510, 0.471);
uniform vec3 c2 : source_color = vec3(0.635, 0.612, 0.569);
uniform vec3 c3 : source_color = vec3(0.729, 0.706, 0.659);
uniform float texel = 32.0;
uniform float slab_size = 3.0;
uniform float rough = 0.90;
uniform float spec = 0.14;
uniform float bump = 0.14;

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
		return vec3(0.42, 0.56, 0.0);
	}

	bool qx = q.x >= c_mid.x;
	bool qy = q.y >= c_mid.y;
	if (qx == qy) {
		vec2 c_cor = vec2(qx ? (1.0 + 0.5 * step_q) : (0.5 * step_q), qy ? (1.0 + 0.5 * step_q) : (0.5 * step_q));
		vec2 dc = abs(q - c_cor);
		float r_cor = length(dc);
		if (r_cor < 0.165) {
			v = 0.76 + tile_tone;
			h = 0.90;
		} else if (r_cor < 0.165 + 0.92 * step_q) {
			v = 0.40;
			h = 0.54;
		} else if (r_cor < 0.385) {
			if (abs(dc.x - dc.y) < 0.55 * step_q) {
				v = 0.44;
				h = 0.58;
			} else {
				v = 0.68 + tile_tone;
				h = 0.84;
			}
		} else if (r_cor < 0.385 + 0.88 * step_q) {
			v = 0.42;
			h = 0.56;
		}
	} else {
		vec2 ad = abs(d);
		if (abs(ad.x - 0.24) < 0.46 * step_q || abs(ad.y - 0.24) < 0.46 * step_q) {
			v = 0.44;
			h = 0.58;
		} else {
			v = 0.68 + tile_tone;
			h = 0.84;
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
var _mat_vb_xanh: ShaderMaterial = null
var _mat_vb_xanh_sang: ShaderMaterial = null
var _mat_vach_trang: ShaderMaterial = null
var _mat_thep_fallback: ShaderMaterial = null


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-72.6, -29.2, 156.5, 66.8))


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
		if i == 2 and t_out[1].y < GATE2_Z0 - 0.02 and t_in[2].y > GATE2_Z0 + 0.02:
			samples.append({
				"pos": Vector2(pts[1].x, GATE2_Z0),
				"tan": dirs[1],
				"corner_idx": -1,
				"in_gate2": false,
			})

		if deltas[i] < 0.02 or deltas[i] > PI - 0.02:
			samples.append({
				"pos": pts[i],
				"tan": dirs[i - 1],
				"corner_idx": i,
				"in_gate2": false,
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
				})
			for k in range(segs_b + 1):
				var u := float(k) / float(segs_b)
				var ang := ang0 + a_rel_split + (sweep - a_rel_split) * u
				samples.append({
					"pos": c_pt + Vector2(cos(ang), sin(ang)) * r_eff,
					"tan": Vector2(-sin(ang), cos(ang)) * sgn,
					"corner_idx": i,
					"in_gate2": (k == 0),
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
				})

	var last_dir := dirs[n - 2]
	if lens[n - 2] > end_cap_len + r_eff * tan_units[n - 2] + 0.05:
		samples.append({
			"pos": pts[n - 1] - last_dir * end_cap_len,
			"tan": last_dir,
			"corner_idx": -1,
			"in_gate2": false,
		})
	samples.append({
		"pos": pts[n - 1],
		"tan": last_dir,
		"corner_idx": -1,
		"in_gate2": false,
	})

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
	# Dừng mesh lối đi tại bệ nối chữ T Tây Tòa thẳng trái (X = -16.930) và mép sân bê tông chân hồi Nam (Z = +3.485)
	pts[0].x = -16.930
	pts[5].y = 3.485

	var start_cap_len := 0.28
	var end_cap_len := 0.25
	var ribbon := _sample_open_ribbon_centerline(pts, walk_corner_radius, walk_corner_segments, min_r, half_w, cw, start_cap_len, end_cap_len)
	var c1: Vector2 = ribbon["c1"]
	var t_in_p2: Vector2 = ribbon["t_in_p2"]
	var p1: Vector2 = pts[1]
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
		var mid_pos := (p0_pos + p1_pos) * 0.5
		var is_g1_arc := (ci0 == 1 and ci1 == 1)
		var is_g2_straight := (not is_g1_arc) and absf(mid_pos.x - p1.x) < 0.02 and mid_pos.y >= GATE2_Z0 - 0.005 and mid_pos.y <= t_in_p2.y + 0.005
		var is_g2_arc := (ci0 == 2 and ci1 == 2 and bool(s0["in_gate2"]) and bool(s1["in_gate2"]))
		var s0_tan: Vector2 = s0["tan"]
		var s1_tan: Vector2 = s1["tan"]
		var n0_r := Vector2(-s0_tan.y, s0_tan.x)
		var n1_r := Vector2(-s1_tan.y, s1_tan.x)
		if is_g2_straight or is_g2_arc:
			var v0_int := p0_pos + n0_r * (half_w - cw)
			var v1_int := p1_pos + n1_r * (half_w - cw)
			if g2_ramp_pts.is_empty():
				g2_ramp_pts.append(v0_int)
			g2_ramp_pts.append(v1_int)
		if ci0 == 2 and ci1 == 2 and bool(s0["in_gate2"]) and not bool(s1["in_gate2"]):
			var v0_ext := p0_pos + n0_r * half_w
			g2_wc_z = v0_ext.y

	if g2_ramp_pts.size() < 2:
		var xb := p1.x - (half_w - cw)
		g2_ramp_pts = [Vector2(xb, GATE2_Z0), Vector2(xb, GATE2_Z1)]

	return {
		"total_w": total_w,
		"half_w": half_w,
		"cw": cw,
		"pts": pts,
		"ribbon": ribbon,
		"g1_z0": p1.y - (half_w - cw),
		"g1_z1": c1.y,
		"g2_z0": GATE2_Z0,
		"g2_z1": GATE2_Z1,
		"x_west_edge": p1.x - half_w,
		"x_brick_west": p1.x - (half_w - cw),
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
	var lo := Color(0.68, 0.68, 0.67)
	var hi := Color(0.84, 0.84, 0.82)

	# 1. Dải ngang nối nhà xe Bắc [-29.15 .. -26.20] (tách né apron [-6.58..-6.40]×[-26.40..3.30] của Tòa trái)
	_slab_rect(b, rkey, -8.2, 7.5, -29.15, -26.40, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, -8.2, -6.58, -26.40, -26.20, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, -6.40, 7.5, -26.40, -26.20, 0.0, yc, lo, hi)

	# 2. Dải dọc giữa Tòa trái [-15.8..-6.4] và Tòa chữ U [7.5..59.4] (phủ liền dưới bồn G1), chân hồi Nam Tòa trái & hẻm Đông đồng bộ Nhà xe Đông
	_slab_rect(b, rkey, -15.8, -6.58, 2.90, 3.30, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, -6.4, 7.5, -26.2, 3.3, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 59.4, 62.2, -26.2, -19.49, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 59.4, 64.65, -19.49, 3.3, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 64.65, 70.05, 1.8, 3.3, 0.0, yc, lo, hi)
	var east_shed_chamfer: Array[Vector2] = [
		Vector2(69.3, 3.3),
		Vector2(70.05, 3.3),
		Vector2(69.3, 6.5),
	]
	_slab_poly(b, rkey, east_shed_chamfer, 0.0, yc, lo, hi)

	# 3. Hai cánh sân bê tông Nam đầu hồi chữ U [3.3 .. 13.9], chừa trống chính xác Sân gạch đỏ [18.0 .. 48.6] (phủ liền dưới G2 & G3)
	_slab_rect(b, rkey, -6.85, 18.0, 3.3, 13.9, 0.0, yc, lo, hi)
	_slab_rect(b, rkey, 48.6, 69.3, 3.3, 13.9, 0.0, yc, lo, hi)

	# 4. Tấm bê tông liền mạch [13.9 .. 22.0] phủ trọn dưới G4, G5, đảo tròn vòng xuyến, G6, G7 & trục Đông
	_slab_rect(b, rkey, -6.85, 69.3, 13.9, 22.0, 0.0, yc, lo, hi)

	# 5. Nhánh đường bê tông nối từ đại lộ Nam lên chân dốc sân thể dục [15.8 .. 22.0]
	_slab_rect(b, rkey, -62.0, -54.0, 15.8, 22.0, 0.0, yc, lo, hi)

	# 6. Đại lộ ngang phía Nam [22.0 .. 29.7] + Vát góc Đông-Nam nối (69.3, 22.0) -> (62.5, 29.7)
	_slab_rect(b, rkey, -62.0, 62.5, 22.0, 29.7, 0.0, yc, lo, hi)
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

	# 10. Hệ 8 cụm nắp cống song sắt thu nước mưa áp sát rãnh chân bó vỉa (0.03 u) quanh bồn G5/G6 & G2/G3
	_build_storm_drain(b, 23.70, 15.10, false, yc)
	_build_storm_drain(b, 25.25, 21.50, true, yc)
	_build_storm_drain(b, 35.10, 21.50, true, yc)
	_build_storm_drain(b, 42.50, 15.10, false, yc)
	_build_storm_drain(b, 2.30, 7.05, false, yc)
	_build_storm_drain(b, 14.85, 10.30, true, yc)
	_build_storm_drain(b, 51.15, 10.30, true, yc)
	_build_storm_drain(b, 63.30, 7.05, false, yc)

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


## Sân gạch đỏ lòng chữ U (0 vạch trắng) & hệ rãnh mương thoát nước đậy tấm đan bê tông quanh chân bậc tam cấp.
func _build_red_courtyard(b: Builder, b_curb: Builder) -> void:
	var yr := courtyard_height
	var tw := 0.46
	var cw := clampf(courtyard_curb_width, 0.06, 0.40)
	var yc_top := yr + 0.005
	var lo_r := Color(0.94, 0.92, 0.90)
	var hi_r := Color.WHITE
	var lo_c := Color(0.60, 0.59, 0.57)
	var hi_c := Color(0.80, 0.79, 0.76)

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

	# 3. Các mảng sân gạch đỏ gach_do_san phẳng sạch (0 vạch trắng) khớp phẳng khít 100% mép trong mương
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


func _stage2_ramp_y(x: float, x_west: float, x_mid: float, x_east: float, y_curb: float, y_mid: float, y_brick: float) -> float:
	if x <= x_mid:
		var d0 := maxf(0.0001, x_mid - x_west)
		return lerpf(y_curb, y_mid, clampf((x - x_west) / d0, 0.0, 1.0))
	var d1 := maxf(0.0001, x_east - x_mid)
	return lerpf(y_mid, y_brick, clampf((x - x_mid) / d1, 0.0, 1.0))


## Đóng kín má đầu bó vỉa vát 4 mặt khớp 0.000 mm với đường cong 2 dải Nhịp 2 (qua Mốc 3) của bản dốc S-ease Cửa 1 & Cửa 2.
func _build_curb_ramp_cheek(b_curb: Builder, b_ramp: Builder, ckey: String, z_plane: float, x_west: float, x_bev_out: float, x_bev_in: float, x_east: float, y_brick: float, y_bev_in_top: float, y_bev_out: float, y_curb: float, face_south: bool, lo_c: Color, mid_c: Color, hi_c: Color, col_r_mid: Color) -> void:
	var dx_total := x_east - x_west
	if dx_total <= 0.002:
		return
	var n_cheek := Vector3.BACK if face_south else Vector3.FORWARD
	var x_s3 := lerpf(x_west, x_east, 0.5)
	var y_s3 := lerpf(y_curb, y_brick, 0.56)

	var y_r_bo := _stage2_ramp_y(x_bev_out, x_west, x_s3, x_east, y_curb, y_s3, y_brick)
	var y_r_bi := _stage2_ramp_y(x_bev_in, x_west, x_s3, x_east, y_curb, y_s3, y_brick)

	var cy_out := maxf(0.0001, y_curb - y_bev_out)
	var diff_bo := maxf(0.0, y_curb - y_r_bo)
	var t_int := clampf(cy_out / (cy_out + diff_bo), 0.0, 1.0)
	var x_int := lerpf(x_west, x_bev_out, t_int)
	var y_int := lerpf(y_curb, y_r_bo, t_int)

	if x_int - x_west > 0.0005 and y_curb - y_bev_out > 0.0005:
		b_ramp.tri("xi_mang_xam",
			[Vector3(x_west, y_bev_out, z_plane), Vector3(x_west, y_curb, z_plane), Vector3(x_int, y_int, z_plane)],
			[-n_cheek, -n_cheek, -n_cheek], Builder.NO_UV, [col_r_mid, col_r_mid, col_r_mid])

	if x_bev_out - x_int > 0.0005 and y_curb - y_r_bo > 0.0005:
		b_curb.tri(ckey,
			[Vector3(x_int, y_int, z_plane), Vector3(x_bev_out, y_r_bo, z_plane), Vector3(x_bev_out, y_curb, z_plane)],
			[n_cheek, n_cheek, n_cheek], Builder.NO_UV, [mid_c, mid_c, hi_c])

	if x_s3 > x_bev_out + 0.0005 and x_s3 < x_bev_in - 0.0005:
		b_curb.quad(ckey,
			Vector3(x_bev_out, y_r_bo, z_plane), Vector3(x_s3, y_s3, z_plane),
			Vector3(x_s3, y_curb, z_plane), Vector3(x_bev_out, y_curb, z_plane),
			n_cheek, lo_c, hi_c)
		b_curb.quad(ckey,
			Vector3(x_s3, y_s3, z_plane), Vector3(x_bev_in, y_r_bi, z_plane),
			Vector3(x_bev_in, y_curb, z_plane), Vector3(x_s3, y_curb, z_plane),
			n_cheek, lo_c, hi_c)
	elif x_bev_in - x_bev_out > 0.0005:
		b_curb.quad(ckey,
			Vector3(x_bev_out, y_r_bo, z_plane), Vector3(x_bev_in, y_r_bi, z_plane),
			Vector3(x_bev_in, y_curb, z_plane), Vector3(x_bev_out, y_curb, z_plane),
			n_cheek, lo_c, hi_c)

	if x_east - x_bev_in > 0.0005:
		b_curb.quad(ckey,
			Vector3(x_bev_in, y_r_bi, z_plane), Vector3(x_east, y_brick, z_plane),
			Vector3(x_east, y_bev_in_top, z_plane), Vector3(x_bev_in, y_curb, z_plane),
			n_cheek, lo_c, hi_c)


## Lối đi gạch lục giác tự chèn tuyến hở khu Tây: 6 đỉnh WALK_OPEN_PTS, bó vỉa bê tông ấm vát mép 4 mặt,
## ngưỡng bê tông khớp nối sạch đầu P0 (Tòa trái Tây) & đầu P5 (sân chân hồi Nam), khít 0 mm dọc thành Đông Sân thể dục.
func _build_west_red_walkway(b: Builder, b_curb: Builder, wp: Dictionary) -> void:
	var half_w: float = wp["half_w"]
	var cw: float = wp["cw"]
	var ribbon: Dictionary = wp["ribbon"]
	var samples: Array[Dictionary] = ribbon["samples"]
	var count := samples.size()
	if count < 4:
		return

	var t_in_p1: Vector2 = ribbon["t_in_p1"]
	var t_in_p2: Vector2 = ribbon["t_in_p2"]
	var g1_z0: float = wp["g1_z0"]
	var g1_z1: float = wp["g1_z1"]
	var g2_z0: float = wp["g2_z0"]
	var x_brick_west: float = wp["x_brick_west"]
	var x_court_east: float = wp["x_court_east"]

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
	var col_ramp_mid := Color(0.93, 0.91, 0.89)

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
		if absf(v_out_ext[i].x - (-46.397)) < 0.015:
			v_out_ext[i].x = x_court_east
			v_out_bev_out[i].x = x_court_east + ch

		v_in_int[i] = s_pos - n_right * (half_w - cw)
		v_in_bev_in[i] = s_pos - n_right * (half_w - cw + ch)
		v_in_bev_out[i] = s_pos - n_right * (half_w - ch)
		v_in_ext[i] = s_pos - n_right * half_w

	var last_i := count - 1
	var p1_arc_brick_pts: Array[Vector2] = []
	var g2_split_idx := -1
	var g2_curb_start_idx := -1

	# Đoạn trung tâm [1 .. last_i - 1]: mặt gạch lục giác tự chèn & 2 hàng bó vỉa vát 4 mặt
	for i in range(1, last_i - 1):
		var j := i + 1
		var len_check := v_out_ext[i].distance_squared_to(v_out_ext[j]) + v_in_ext[i].distance_squared_to(v_in_ext[j])
		if len_check < 1e-8:
			continue

		var s0: Dictionary = samples[i]
		var s1: Dictionary = samples[j]
		var ci0: int = s0["corner_idx"]
		var ci1: int = s1["corner_idx"]
		var p0_pos: Vector2 = s0["pos"]
		var p1_pos: Vector2 = s1["pos"]
		var mid_pos := (p0_pos + p1_pos) * 0.5

		var is_g1_arc := (ci0 == 1 and ci1 == 1)
		var is_g2_straight := (not is_g1_arc) and absf(mid_pos.x - WALK_OPEN_PTS[1].x) < 0.02 and mid_pos.y >= g2_z0 - 0.005 and mid_pos.y <= t_in_p2.y + 0.005
		var is_g2_arc := (ci0 == 2 and ci1 == 2 and bool(s0["in_gate2"]) and bool(s1["in_gate2"]))
		var skip_outer_curb := is_g1_arc or is_g2_straight or is_g2_arc

		if is_g1_arc:
			if p1_arc_brick_pts.is_empty():
				p1_arc_brick_pts.append(v_out_int[i])
			p1_arc_brick_pts.append(v_out_int[j])

		if ci0 == 2 and ci1 == 2 and bool(s0["in_gate2"]) and not bool(s1["in_gate2"]):
			g2_split_idx = i

		if not is_g2_straight and absf(p1_pos.x - WALK_OPEN_PTS[1].x) < 0.02 and absf(p1_pos.y - g2_z0) < 0.02:
			g2_curb_start_idx = j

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

		# 2. Bó vỉa phía ngoài vát 4 mặt (mở qua Cửa 1 & Cửa 2; bỏ mặt đứng -X tại đoạn áp sát thành Đông Sân thể dục)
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
			var touches_court := (absf(v_out_ext[i].x - x_court_east) < 0.005 and absf(v_out_ext[j].x - x_court_east) < 0.005)
			if not touches_court:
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

		# 3. Bó vỉa phía trong vát 4 mặt liên tục G1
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

	# 4A. Đoạn đầu P0 [0 -> 1] (X: -16.930 -> -17.210): bản vuốt ngưỡng bê tông từ bệ chữ T (y = 0.111) xuống gạch (0.070), 0 mặt đứng +X
	var y_p0 := 0.111
	var y_p0_bo := y_p0 - cy_out
	var dx_p0 := maxf(0.05, absf(v_out_int[0].x - v_out_int[1].x))
	var n_p0_ramp := Vector3(-(y_p0 - y_brick), dx_p0, 0.0).normalized()
	b.quad("xi_mang_xam",
		_v3(v_in_int[1], y_brick), _v3(v_out_int[1], y_brick),
		_v3(v_out_int[0], y_p0), _v3(v_in_int[0], y_p0),
		n_p0_ramp, Color(0.84, 0.82, 0.79), Color(0.89, 0.89, 0.87))

	var nw0_out := _seg_out_normal(v_out_ext[0], v_out_ext[1], Vector3.FORWARD)
	var nw0_out_in := -_seg_out_normal(v_out_int[0], v_out_int[1], nw0_out)
	var nw0_in_in := _seg_out_normal(v_in_int[0], v_in_int[1], nw0_out)
	var nw0_in_out := -_seg_out_normal(v_in_ext[0], v_in_ext[1], nw0_out)
	var n0_ob_out := (nw0_out * cy_out + Vector3.UP * ch).normalized()
	var n0_ob_in := (nw0_out_in * cy_in + Vector3.UP * ch).normalized()
	var n0_ib_out := (nw0_in_out * cy_out + Vector3.UP * ch).normalized()
	var n0_ib_in := (nw0_in_in * cy_in + Vector3.UP * ch).normalized()

	b_curb.quad(ckey, _v3(v_out_bev_in[0], y_p0), _v3(v_out_bev_out[0], y_p0), _v3(v_out_bev_out[1], y_curb), _v3(v_out_bev_in[1], y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[0], y_p0_bo), _v3(v_out_ext[1], y_bev_out), _v3(v_out_bev_out[1], y_curb), _v3(v_out_bev_out[0], y_p0), n0_ob_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_out_ext[0], 0.0), _v3(v_out_ext[1], 0.0), _v3(v_out_ext[1], y_bev_out), _v3(v_out_ext[0], y_p0_bo), nw0_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_out_int[1], y_bev_in), _v3(v_out_int[0], y_p0), _v3(v_out_bev_in[0], y_p0), _v3(v_out_bev_in[1], y_curb), n0_ob_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_out_int[0], y_p0), _v3(v_out_int[1], y_brick), _v3(v_out_int[1], y_bev_in)], [nw0_out_in, nw0_out_in, nw0_out_in], Builder.NO_UV, [mid_curb, lo_curb_step, mid_curb])

	b_curb.quad(ckey, _v3(v_in_bev_out[0], y_p0), _v3(v_in_bev_in[0], y_p0), _v3(v_in_bev_in[1], y_curb), _v3(v_in_bev_out[1], y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[1], y_bev_out), _v3(v_in_ext[0], y_p0_bo), _v3(v_in_bev_out[0], y_p0), _v3(v_in_bev_out[1], y_curb), n0_ib_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(v_in_ext[1], 0.0), _v3(v_in_ext[0], 0.0), _v3(v_in_ext[0], y_p0_bo), _v3(v_in_ext[1], y_bev_out), nw0_in_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(v_in_int[0], y_p0), _v3(v_in_int[1], y_bev_in), _v3(v_in_bev_in[1], y_curb), _v3(v_in_bev_in[0], y_p0), n0_ib_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(v_in_int[0], y_p0), _v3(v_in_int[1], y_bev_in), _v3(v_in_int[1], y_brick)], [nw0_in_in, nw0_in_in, nw0_in_in], Builder.NO_UV, [mid_curb, mid_curb, lo_curb_step])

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

	# 5. Gờ Bắc Cửa 1 vát 4 mặt kèm gờ vát Tây 45° tại X = -46.400 (0% tường chìm chồng thành Sân thể dục)
	var z_nc_ext := g1_z0 - cw
	var z_nc_bo := z_nc_ext + ch
	var z_nc_bi := g1_z0 - ch
	var x_ce_bo := x_court_east + ch
	var n_nc_out_bev := Vector3(0.0, ch, -cy_out).normalized()
	var n_nc_in_bev := Vector3(0.0, ch, cy_in).normalized()
	var n_west_bev := Vector3(-cy_out, ch, 0.0).normalized()

	# Mặt đứng & vát Bắc miter 45° tại góc Tây-Bắc (-46.400, z_nc_ext)
	b_curb.quad(ckey,
		Vector3(t_in_p1.x, 0.0, z_nc_ext), Vector3(x_court_east, 0.0, z_nc_ext),
		Vector3(x_court_east, y_bev_out, z_nc_ext), Vector3(t_in_p1.x, y_bev_out, z_nc_ext),
		Vector3.FORWARD, lo_curb, mid_curb)
	b_curb.quad(ckey,
		Vector3(t_in_p1.x, y_bev_out, z_nc_ext), Vector3(x_court_east, y_bev_out, z_nc_ext),
		Vector3(x_ce_bo, y_curb, z_nc_bo), Vector3(t_in_p1.x, y_curb, z_nc_bo),
		n_nc_out_bev, mid_curb, hi_curb)

	# Gờ vát Tây dọc thành Đông Sân thể dục Z in [z_nc_ext .. g1_z0] (0 mặt đứng -X)
	b_curb.quad(ckey,
		Vector3(x_court_east, y_bev_out, z_nc_ext), Vector3(x_court_east, y_bev_out, g1_z0),
		Vector3(x_ce_bo, y_curb, g1_z0), Vector3(x_ce_bo, y_curb, z_nc_bo),
		n_west_bev, mid_curb, hi_curb)

	# Đoạn [-46.247 .. t_in_p1.x] tiếp giáp quạt gạch góc P1
	b_curb.quad(ckey,
		Vector3(x_brick_west, y_curb, z_nc_bo), Vector3(t_in_p1.x, y_curb, z_nc_bo),
		Vector3(t_in_p1.x, y_curb, z_nc_bi), Vector3(x_brick_west, y_curb, z_nc_bi),
		Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey,
		Vector3(x_brick_west, y_bev_in, g1_z0), Vector3(t_in_p1.x, y_bev_in, g1_z0),
		Vector3(t_in_p1.x, y_curb, z_nc_bi), Vector3(x_brick_west, y_curb, z_nc_bi),
		n_nc_in_bev, mid_curb, hi_curb)
	b_curb.quad(ckey,
		Vector3(x_brick_west, y_brick, g1_z0), Vector3(t_in_p1.x, y_brick, g1_z0),
		Vector3(t_in_p1.x, y_bev_in, g1_z0), Vector3(x_brick_west, y_bev_in, g1_z0),
		Vector3.BACK, lo_curb_step, mid_curb)

	# Đoạn [x_ce_bo .. x_brick_west] phủ phẳng đỉnh tới Z = g1_z0 + má Nam khớp dốc S-ease Cửa 1
	b_curb.quad(ckey,
		Vector3(x_ce_bo, y_curb, z_nc_bo), Vector3(x_brick_west, y_curb, z_nc_bo),
		Vector3(x_brick_west, y_curb, g1_z0), Vector3(x_ce_bo, y_curb, g1_z0),
		Vector3.UP, hi_curb, hi_curb)
	_build_curb_ramp_cheek(b_curb, b, ckey, g1_z0, x_court_east, x_ce_bo, x_brick_west, x_brick_west,
		y_brick, y_curb, y_bev_out, y_curb, true, lo_curb_step, mid_curb, hi_curb, col_ramp_mid)
	b_curb.tri(ckey,
		[Vector3(x_brick_west, y_curb, z_nc_bi), Vector3(x_brick_west, y_bev_in, g1_z0), Vector3(x_brick_west, y_curb, g1_z0)],
		[Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT], Builder.NO_UV, [hi_curb, mid_curb, hi_curb])

	# Quạt gạch lục giác góc Cửa 1 khớp thẳng hàng X = -46.247
	var q1_brick_nw := Vector2(x_brick_west, g1_z0)
	if p1_arc_brick_pts.size() >= 2:
		for k in range(p1_arc_brick_pts.size() - 1):
			b.tri("gach_do_loi_di",
				[_v3(q1_brick_nw, y_brick), _v3(p1_arc_brick_pts[k], y_brick), _v3(p1_arc_brick_pts[k + 1], y_brick)],
				[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV,
				[col_brick_edge, col_brick_edge, col_brick_edge])
		_build_curb_ramp_cheek(b_curb, b, ckey, g1_z1, x_court_east, x_ce_bo, x_brick_west - ch, x_brick_west,
			y_brick, y_bev_in, y_bev_out, y_curb, false, lo_curb_step, mid_curb, hi_curb, col_ramp_mid)

	# 6. Má đầu bó vỉa Bắc Cửa 2 (Z = g2_z0) và khối thang khóa Nam Cửa 2 (wa-wb-wc-wd tại Z = g2_z1 = 14.0000)
	if g2_curb_start_idx >= 0:
		_build_curb_ramp_cheek(b_curb, b, ckey, g2_z0, x_court_east, x_ce_bo, x_brick_west - ch, x_brick_west,
			y_brick, y_bev_in, y_bev_out, y_curb, true, lo_curb_step, mid_curb, hi_curb, col_ramp_mid)

	if g2_split_idx >= 0:
		var wb := v_out_int[g2_split_idx]
		var wb_bi := v_out_bev_in[g2_split_idx]
		var wc_bo := v_out_bev_out[g2_split_idx]
		var wc := v_out_ext[g2_split_idx]
		var wa := Vector2(x_court_east, wb.y)
		var wd := Vector2(x_court_east, wc.y)
		var wa_bo := Vector2(x_ce_bo, wb.y)
		var wb_n_bi := Vector2(wb_bi.x, wb.y)
		var wd_s_bo := Vector2(x_ce_bo, wc_bo.y)

		var cap_top_pts: Array[Vector2] = [wa_bo, wb_n_bi, wb_bi, wc_bo, wd_s_bo]
		for k in range(1, cap_top_pts.size() - 1):
			b_curb.tri(ckey,
				[_v3(cap_top_pts[0], y_curb), _v3(cap_top_pts[k], y_curb), _v3(cap_top_pts[k + 1], y_curb)],
				[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi_curb, hi_curb, hi_curb])

		var n_east_tri := (_v3(wb_bi, y_curb) - _v3(wb, y_bev_in)).cross(_v3(wb_n_bi, y_curb) - _v3(wb, y_bev_in))
		if n_east_tri.length_squared() > 1e-12:
			n_east_tri = n_east_tri.normalized()
			if n_east_tri.y < 0.0:
				n_east_tri = -n_east_tri
			b_curb.tri(ckey,
				[_v3(wb, y_bev_in), _v3(wb_bi, y_curb), _v3(wb_n_bi, y_curb)],
				[n_east_tri, n_east_tri, n_east_tri], Builder.NO_UV, [mid_curb, hi_curb, hi_curb])

		b_curb.quad(ckey,
			_v3(wa, y_bev_out), _v3(wd, y_bev_out),
			_v3(wd_s_bo, y_curb), _v3(wa_bo, y_curb),
			n_west_bev, mid_curb, hi_curb)

		var dz_s := maxf(0.004, wc.y - wc_bo.y)
		var n_south_bev := Vector3(0.0, dz_s, cy_out).normalized()
		b_curb.quad(ckey,
			_v3(wd, 0.0), _v3(wc, 0.0),
			_v3(wc, y_bev_out), _v3(wd, y_bev_out),
			Vector3.BACK, lo_curb, mid_curb)
		b_curb.quad(ckey,
			_v3(wd, y_bev_out), _v3(wc, y_bev_out),
			_v3(wc_bo, y_curb), _v3(wd_s_bo, y_curb),
			n_south_bev, mid_curb, hi_curb)

		_build_curb_ramp_cheek(b_curb, b, ckey, wb.y, x_court_east, wa_bo.x, wb_n_bi.x, wb.x,
			y_brick, y_bev_in, y_bev_out, y_curb, false, lo_curb_step, mid_curb, hi_curb, col_ramp_mid)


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


## Sân thể dục kép khu Tây (X in [-72.4 .. -46.4], Z in [-19.6 .. +14.7], cao +0.18 u):
## - Thành bó vỉa nổi +0.014 u kèm mạch khe nhựa đường chân vỉa 4.5 cm, 2 bản dốc Đông S-ease 4 dải mượt, dốc Nam Z in [14.5 .. 15.8].
## - Nửa Tây: Sân bóng rổ 12.20 m × 27.00 m kẻ vạch trắng chuẩn FIBA có cung 3 điểm vuốt tiếp tuyến G1 mượt (0 trụ/bảng rổ 3D).
## - Nửa Đông: Sân bóng chuyền 9.00 m × 18.00 m sơn phủ acrylic liền mạch 2 sắc độ xanh + diềm tràn 8 cm kẻ vạch trắng (0 cột/lưới 3D).
func _build_sports_court(b: Builder, b_curb: Builder, wp: Dictionary) -> void:
	var x0 := -72.4
	var x1 := X_COURT_EAST
	var z0 := -19.6
	var z1 := 14.7
	var cw := clampf(court_curb_width, 0.10, 0.50)
	var y_court := court_height
	var y_curb := y_court + 0.014
	var y_brick := walk_brick_height
	var y_walk_curb := maxf(walk_curb_height, y_brick + 0.036)
	var y_walk_bev_out := y_walk_curb - minf(0.020, y_walk_curb * 0.20)

	var lo_court := Color(0.88, 0.87, 0.85)
	var hi_court := Color(0.98, 0.97, 0.96)
	var lo_curb := Color(0.58, 0.58, 0.57)
	var hi_curb := Color(0.80, 0.80, 0.78)

	var open_x0 := -62.0
	var open_x1 := -54.0
	var z_ramp_top := z1 - cw
	var z_ramp_bot := 15.8
	var yc := concrete_height
	var lo_ramp := Color(0.64, 0.64, 0.62)
	var hi_ramp := Color(0.78, 0.78, 0.76)

	var walk_cw: float = wp["cw"]
	var g1_z0: float = wp["g1_z0"]
	var g1_z1: float = wp["g1_z1"]
	var g2_z0: float = wp["g2_z0"]
	var g2_z1: float = wp["g2_z1"]
	var x_brick_west: float = wp["x_brick_west"]
	var g2_ramp_pts: Array[Vector2] = wp["g2_ramp_pts"]
	var g2_wc_z: float = wp["g2_wc_z"]
	var x_ramp_top := x1 - cw

	# 1. Thành vỉa bao quanh bo_via_da dày 0.20 u, cao y_court + 0.014; thành Đông cắt mặt +X chống chồng mặt
	_slab_rect(b_curb, "bo_via_da", x0, x1, z0, z0 + cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x0, open_x0, z1 - cw, z1, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", open_x1, x1, z1 - cw, z1, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_da", x0, x0 + cw, z0 + cw, z1 - cw, 0.0, y_curb, lo_curb, hi_curb)

	var z_g1_nc := maxf(z0 + cw, g1_z0 - walk_cw)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, z0 + cw, z_g1_nc, y_court, y_curb, 0.0, y_walk_curb, false, false, lo_curb, hi_curb)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, z_g1_nc, g1_z0, y_court, y_curb, y_walk_bev_out, y_walk_curb, false, true, lo_curb, hi_curb)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, g1_z1, g2_z0, y_court, y_curb, y_walk_bev_out, y_walk_curb, true, true, lo_curb, hi_curb)
	var z_g2_sc := clampf(g2_wc_z, g2_z1, z1 - cw)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, g2_z1, z_g2_sc, y_court, y_curb, y_walk_bev_out, y_walk_curb, true, false, lo_curb, hi_curb)
	_build_east_court_curb_seg(b_curb, "bo_via_da", x_ramp_top, x1, z_g2_sc, z1 - cw, y_court, y_curb, 0.0, y_walk_curb, false, false, lo_curb, hi_curb)

	# 2. Nền sân thể dục bê tông xám ngoài trời chia đúng 6×8 ô khe co giãn + mạch nhựa đường chân bó vỉa
	_slab_rect(b, "be_tong_san_the_thao", x0 + cw, x_ramp_top, z0 + cw, z_ramp_top, 0.0, y_court, lo_court, hi_court)

	var sw := 0.040
	var y_seam := y_court + 0.002
	var col_seam := Color(0.46, 0.44, 0.41)
	_paint_quad_xz(b, "nhua_duong", x0 + cw, x_ramp_top, z0 + cw, z0 + cw + sw, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", x0 + cw, x0 + cw + sw, z0 + cw + sw, z_ramp_top - sw, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", x0 + cw, open_x0, z_ramp_top - sw, z_ramp_top, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", open_x1, x_ramp_top, z_ramp_top - sw, z_ramp_top, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", x_ramp_top - sw, x_ramp_top, z0 + cw + sw, g1_z0, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", x_ramp_top - sw, x_ramp_top, g1_z1, g2_z0, y_seam, col_seam)
	_paint_quad_xz(b, "nhua_duong", x_ramp_top - sw, x_ramp_top, g2_z1, z_ramp_top - sw, y_seam, col_seam)

	# 3. Hai bản dốc bê tông cong S-ease 4 dải mượt & pháp tuyến đỉnh nội suy mềm tại Cửa 1 & Cửa 2
	_emit_s_ease_ramp_strip(b, "xi_mang_xam", x_ramp_top, x1, x_brick_west, x_brick_west, g1_z0, g1_z1, y_court, y_walk_curb, y_brick)
	for m in range(g2_ramp_pts.size() - 1):
		var pt0: Vector2 = g2_ramp_pts[m]
		var pt1: Vector2 = g2_ramp_pts[m + 1]
		_emit_s_ease_ramp_strip(b, "xi_mang_xam", x_ramp_top, x1, pt0.x, pt1.x, pt0.y, pt1.y, y_court, y_walk_curb, y_brick)

	# 4. Tấm dốc bê tông Nam nối từ mép Nam sân (Z = 14.50, y = y_court) xuống đường (Z = 15.80, y = yc)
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

	# 5. NỬA TÂY — SÂN BÓNG RỔ KẺ VẠCH TRẮNG ([-71.10 .. -58.90] × [-17.40 .. +9.60], 12.20 m × 27.00 m)
	var lw_bb := 0.075
	var hlw := lw_bb * 0.5
	var y_bb_line := y_court + 0.0045

	# Khung biên chữ nhật khép kín 0% chồng góc
	_paint_quad_xz(b, "vach_son_trang_san", -71.10, -58.90, -17.40, -17.40 + lw_bb, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -71.10, -58.90, 9.60 - lw_bb, 9.60, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -71.10, -71.10 + lw_bb, -17.40 + lw_bb, 9.60 - lw_bb, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -58.90 - lw_bb, -58.90, -17.40 + lw_bb, 9.60 - lw_bb, y_bb_line)

	# Vòng tròn tâm sân (R = 1.80 m) & vạch giữa sân tách 3 đoạn né vòng tròn tâm
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00, -3.90), 1.80, lw_bb, 0.0, TAU, 24, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -71.10 + lw_bb, -65.00 - 1.80 - hlw, -3.90 - hlw, -3.90 + hlw, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -65.00 - 1.80 + hlw, -65.00 + 1.80 - hlw, -3.90 - hlw, -3.90 + hlw, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -65.00 + 1.80 + hlw, -58.90 - lw_bb, -3.90 - hlw, -3.90 + hlw, y_bb_line)

	# 2 Khu vực chữ nhật dưới rổ chuẩn FIBA hiện đại (rộng 4.90 m × sâu 5.50 m) + nửa vòng tròn ném phạt R = 1.80 m
	var z_ft_n := -11.90
	_paint_quad_xz(b, "vach_son_trang_san", -67.45 - hlw, -67.45 + hlw, -17.40 + lw_bb, z_ft_n - hlw, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -62.55 - hlw, -62.55 + hlw, -17.40 + lw_bb, z_ft_n - hlw, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -67.45 - hlw, -62.55 + hlw, z_ft_n - hlw, z_ft_n + hlw, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00, z_ft_n + hlw), 1.80, lw_bb, 0.0, PI, 12, y_bb_line)

	var z_ft_s := 4.10
	_paint_quad_xz(b, "vach_son_trang_san", -67.45 - hlw, -67.45 + hlw, z_ft_s + hlw, 9.60 - lw_bb, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -62.55 - hlw, -62.55 + hlw, z_ft_s + hlw, 9.60 - lw_bb, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -67.45 - hlw, -62.55 + hlw, z_ft_s - hlw, z_ft_s + hlw, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00, z_ft_s - hlw), 1.80, lw_bb, PI, TAU, 12, y_bb_line)

	# 2 Cung vòng 3 điểm tiếp tuyến trơn G1 (0.000° gãy góc, R_fillet = 2.40 m vuốt vào R_3pt = 6.25 m)
	var dx_3pt := 5.55
	var r_3pt := 6.25
	var r_fillet := 2.40
	var d_cen := r_3pt - r_fillet
	var dx_fc := dx_3pt - r_fillet
	var dz_fc := sqrt(maxf(0.01, d_cen * d_cen - dx_fc * dx_fc))
	var ang_tan := atan2(dz_fc, dx_fc)

	var c_hoop_n := Vector2(-65.00, -16.05)
	var z_n_join := -16.05 + dz_fc
	_paint_quad_xz(b, "vach_son_trang_san", -70.55 - hlw, -70.55 + hlw, -17.40 + lw_bb, z_n_join, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -59.45 - hlw, -59.45 + hlw, -17.40 + lw_bb, z_n_join, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00 + dx_fc, z_n_join), r_fillet, lw_bb, 0.0, ang_tan, 4, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", c_hoop_n, r_3pt, lw_bb, ang_tan, PI - ang_tan, 16, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00 - dx_fc, z_n_join), r_fillet, lw_bb, PI - ang_tan, PI, 4, y_bb_line)

	var c_hoop_s := Vector2(-65.00, 8.25)
	var z_s_join := 8.25 - dz_fc
	_paint_quad_xz(b, "vach_son_trang_san", -70.55 - hlw, -70.55 + hlw, z_s_join, 9.60 - lw_bb, y_bb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -59.45 - hlw, -59.45 + hlw, z_s_join, 9.60 - lw_bb, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00 - dx_fc, z_s_join), r_fillet, lw_bb, PI, PI + ang_tan, 4, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", c_hoop_s, r_3pt, lw_bb, PI + ang_tan, TAU - ang_tan, 16, y_bb_line)
	_paint_arc_xz(b, "vach_son_trang_san", Vector2(-65.00 + dx_fc, z_s_join), r_fillet, lw_bb, TAU - ang_tan, TAU, 4, y_bb_line)

	# 6. NỬA ĐÔNG — SÂN BÓNG CHUYỀN SƠN PHỦ ACRYLIC XANH DƯƠNG LIỀN MẠCH ([-56.80 .. -47.80] × [-16.00 .. +2.00], 9.00 m × 18.00 m)
	var y_vb_blue := y_court + 0.0035
	var col_vb_royal := Color(0.86, 0.88, 0.94)
	var col_vb_cerulean := Color(0.86, 0.89, 0.95)
	_paint_quad_xz(b, "san_bong_chuyen_xanh", -56.88, -47.72, -16.08, -10.00, y_vb_blue, col_vb_royal)
	_paint_quad_xz(b, "san_bong_chuyen_xanh", -56.88, -47.72, -4.00, 2.08, y_vb_blue, col_vb_royal)
	_paint_quad_xz(b, "san_bong_chuyen_xanh", -56.88, -56.80, -10.00, -4.00, y_vb_blue, col_vb_royal)
	_paint_quad_xz(b, "san_bong_chuyen_xanh", -47.80, -47.72, -10.00, -4.00, y_vb_blue, col_vb_royal)
	_paint_quad_xz(b, "san_bong_chuyen_xanh_sang", -56.80, -47.80, -10.00, -4.00, y_vb_blue, col_vb_cerulean)

	var lw_vb := 0.070
	var hlw_vb := lw_vb * 0.5
	var y_vb_line := y_court + 0.0075
	_paint_quad_xz(b, "vach_son_trang_san", -56.80, -47.80, -16.00, -16.00 + lw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -56.80, -47.80, 2.00 - lw_vb, 2.00, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -56.80, -56.80 + lw_vb, -16.00 + lw_vb, 2.00 - lw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -47.80 - lw_vb, -47.80, -16.00 + lw_vb, 2.00 - lw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -56.80 + lw_vb, -47.80 - lw_vb, -7.00 - hlw_vb, -7.00 + hlw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -56.80 + lw_vb, -47.80 - lw_vb, -10.00 - hlw_vb, -10.00 + hlw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -56.80 + lw_vb, -47.80 - lw_vb, -4.00 - hlw_vb, -4.00 + hlw_vb, y_vb_line)
	# Vạch dọc chia đôi khu giao cầu/đa năng hai đầu sân (X = -52.30, IMG_5249 & s114)
	_paint_quad_xz(b, "vach_son_trang_san", -52.30 - hlw_vb, -52.30 + hlw_vb, -16.00 + lw_vb, -10.00 - hlw_vb, y_vb_line)
	_paint_quad_xz(b, "vach_son_trang_san", -52.30 - hlw_vb, -52.30 + hlw_vb, -4.00 + hlw_vb, 2.00 - lw_vb, y_vb_line)


static func clear_caches() -> void:
	pass


func _ensure_instance_materials(mats: Dictionary) -> void:
	if _mat_gach_do_san == null:
		var base_paver: Material = mats.get("gach_do_san", null)
		if base_paver is ShaderMaterial:
			_mat_gach_do_san = (base_paver as ShaderMaterial).duplicate() as ShaderMaterial
			_mat_gach_do_san.set_shader_parameter("c0", Color.html("#7c3e29"))
			_mat_gach_do_san.set_shader_parameter("c1", Color.html("#b05a3a"))
			_mat_gach_do_san.set_shader_parameter("c2", Color.html("#c56643"))
			_mat_gach_do_san.set_shader_parameter("c3", Color.html("#d16f4a"))
			_mat_gach_do_san.set_shader_parameter("m0", Color.html("#683524"))
			_mat_gach_do_san.set_shader_parameter("m1", Color.html("#783e2a"))
			_mat_gach_do_san.set_shader_parameter("m2", Color.html("#884832"))
			_mat_gach_do_san.set_shader_parameter("bump", 0.26)
			_mat_gach_do_san.set_shader_parameter("wear", 0.07)
		else:
			_mat_gach_do_san = Palette._smat(14, ["#7c3e29", "#b05a3a", "#c56643", "#d16f4a"], {"course": 13.0, "rough": 0.85, "spec": 0.17, "bump": 0.26})

	if _mat_gach_via_he_nam == null:
		var sh_sw := Shader.new()
		sh_sw.code = GACH_VIA_HE_NAM_SHADER_CODE
		_mat_gach_via_he_nam = ShaderMaterial.new()
		_mat_gach_via_he_nam.shader = sh_sw
		_mat_gach_via_he_nam.set_shader_parameter("c0", Color.html("#7e4434"))
		_mat_gach_via_he_nam.set_shader_parameter("c1", Color.html("#a85b44"))
		_mat_gach_via_he_nam.set_shader_parameter("c2", Color.html("#c26e53"))
		_mat_gach_via_he_nam.set_shader_parameter("c3", Color.html("#d48266"))
		_mat_gach_via_he_nam.set_shader_parameter("mortar_dark", Color.html("#6c4638"))
		_mat_gach_via_he_nam.set_shader_parameter("mortar_light", Color.html("#8a5c4b"))
		_mat_gach_via_he_nam.set_shader_parameter("texel", 32.0)
		_mat_gach_via_he_nam.set_shader_parameter("tile_size", 1.39 / 3.0)
		_mat_gach_via_he_nam.set_shader_parameter("grid_origin", Vector2(20.05, 35.96))
		_mat_gach_via_he_nam.set_shader_parameter("rough", 0.83)
		_mat_gach_via_he_nam.set_shader_parameter("spec", 0.17)
		_mat_gach_via_he_nam.set_shader_parameter("bump", 0.26)

	if _mat_gach_loi_di_tay == null:
		var sh_hex := Shader.new()
		sh_hex.code = GACH_LOI_DI_TAY_SHADER_CODE
		_mat_gach_loi_di_tay = ShaderMaterial.new()
		_mat_gach_loi_di_tay.shader = sh_hex
		_mat_gach_loi_di_tay.set_shader_parameter("y0", Color.html("#634c3a"))
		_mat_gach_loi_di_tay.set_shader_parameter("y1", Color.html("#7f6149"))
		_mat_gach_loi_di_tay.set_shader_parameter("y2", Color.html("#98765b"))
		_mat_gach_loi_di_tay.set_shader_parameter("y3", Color.html("#ad8c6e"))
		_mat_gach_loi_di_tay.set_shader_parameter("r0", Color.html("#5b3932"))
		_mat_gach_loi_di_tay.set_shader_parameter("r1", Color.html("#774a40"))
		_mat_gach_loi_di_tay.set_shader_parameter("r2", Color.html("#915c4e"))
		_mat_gach_loi_di_tay.set_shader_parameter("r3", Color.html("#a66d5e"))
		_mat_gach_loi_di_tay.set_shader_parameter("j0", Color.html("#4a362b"))
		_mat_gach_loi_di_tay.set_shader_parameter("j1", Color.html("#63493a"))
		_mat_gach_loi_di_tay.set_shader_parameter("j2", Color.html("#82634f"))
		_mat_gach_loi_di_tay.set_shader_parameter("texel", 32.0)
		_mat_gach_loi_di_tay.set_shader_parameter("hex_pitch", 7.5)
		_mat_gach_loi_di_tay.set_shader_parameter("joint_width", 0.46)
		_mat_gach_loi_di_tay.set_shader_parameter("bevel_width", 0.95)
		_mat_gach_loi_di_tay.set_shader_parameter("rough", 0.86)
		_mat_gach_loi_di_tay.set_shader_parameter("spec", 0.15)
		_mat_gach_loi_di_tay.set_shader_parameter("bump", 0.24)

	if _mat_tam_dan_muong == null:
		var sh_slab := Shader.new()
		sh_slab.code = TAM_DAN_MUONG_SHADER_CODE
		_mat_tam_dan_muong = ShaderMaterial.new()
		_mat_tam_dan_muong.shader = sh_slab
		_mat_tam_dan_muong.set_shader_parameter("c0", Color.html("#736e66"))
		_mat_tam_dan_muong.set_shader_parameter("c1", Color.html("#908b81"))
		_mat_tam_dan_muong.set_shader_parameter("c2", Color.html("#aca69b"))
		_mat_tam_dan_muong.set_shader_parameter("c3", Color.html("#c4beb2"))
		_mat_tam_dan_muong.set_shader_parameter("texel", 32.0)
		_mat_tam_dan_muong.set_shader_parameter("rough", 0.88)
		_mat_tam_dan_muong.set_shader_parameter("spec", 0.15)
		_mat_tam_dan_muong.set_shader_parameter("bump", 0.20)

	if _mat_thanh_muong == null:
		_mat_thanh_muong = Palette._cmat(["#736e66", "#8c877e", "#a59f95", "#bdb7ac"], {"joint_step": 38.0, "agg_strength": 0.022, "rough": 0.87, "spec": 0.16, "bump": 0.14})

	if _mat_hoc_muong_toi == null:
		_mat_hoc_muong_toi = Palette._smat(26, ["#121417", "#1a1c20", "#22252a", "#2c3036"], {"rough": 0.98, "spec": 0.02, "bump": 0.0})

	if _mat_curb_west == null:
		var base_curb_mat: Material = mats.get("bo_via_da", _mat_thanh_muong)
		if base_curb_mat is ShaderMaterial:
			_mat_curb_west = (base_curb_mat as ShaderMaterial).duplicate() as ShaderMaterial
			_mat_curb_west.set_shader_parameter("c0", Color.html("#5d554b"))
			_mat_curb_west.set_shader_parameter("c1", Color.html("#796f62"))
			_mat_curb_west.set_shader_parameter("c2", Color.html("#968a7a"))
			_mat_curb_west.set_shader_parameter("c3", Color.html("#b0a493"))
			_mat_curb_west.set_shader_parameter("joint_step", 22.0)
			_mat_curb_west.set_shader_parameter("agg_strength", 0.026)
			_mat_curb_west.set_shader_parameter("rough", 0.87)
			_mat_curb_west.set_shader_parameter("spec", 0.16)
			_mat_curb_west.set_shader_parameter("bump", 0.14)
		else:
			_mat_curb_west = Palette._cmat(["#5d554b", "#796f62", "#968a7a", "#b0a493"], {"joint_step": 22.0, "agg_strength": 0.026, "rough": 0.87, "spec": 0.16, "bump": 0.14})

	if _mat_be_tong_san == null:
		var sh_court := Shader.new()
		sh_court.code = BE_TONG_SAN_THE_THAO_SHADER_CODE
		_mat_be_tong_san = ShaderMaterial.new()
		_mat_be_tong_san.shader = sh_court
		_mat_be_tong_san.set_shader_parameter("c0", Color.html("#55524d"))
		_mat_be_tong_san.set_shader_parameter("c1", Color.html("#878279"))
		_mat_be_tong_san.set_shader_parameter("c2", Color.html("#9c968c"))
		_mat_be_tong_san.set_shader_parameter("c3", Color.html("#b0aa9f"))
		_mat_be_tong_san.set_shader_parameter("texel", 32.0)
		_mat_be_tong_san.set_shader_parameter("court_origin", Vector2(-72.20, -19.40))
		_mat_be_tong_san.set_shader_parameter("bay_size", Vector2(4.2667, 4.2375))
		_mat_be_tong_san.set_shader_parameter("rough", 0.90)
		_mat_be_tong_san.set_shader_parameter("spec", 0.13)
		_mat_be_tong_san.set_shader_parameter("bump", 0.10)

	if _mat_xi_mang_duong == null:
		var sh_road := Shader.new()
		sh_road.code = XI_MANG_DUONG_SHADER_CODE
		_mat_xi_mang_duong = ShaderMaterial.new()
		_mat_xi_mang_duong.shader = sh_road
		_mat_xi_mang_duong.set_shader_parameter("c0", Color.html("#6d685f"))
		_mat_xi_mang_duong.set_shader_parameter("c1", Color.html("#878278"))
		_mat_xi_mang_duong.set_shader_parameter("c2", Color.html("#a29c91"))
		_mat_xi_mang_duong.set_shader_parameter("c3", Color.html("#bab4a8"))
		_mat_xi_mang_duong.set_shader_parameter("texel", 32.0)
		_mat_xi_mang_duong.set_shader_parameter("slab_size", 3.0)
		_mat_xi_mang_duong.set_shader_parameter("rough", 0.90)
		_mat_xi_mang_duong.set_shader_parameter("spec", 0.14)
		_mat_xi_mang_duong.set_shader_parameter("bump", 0.14)

	if _mat_vb_xanh == null:
		_mat_vb_xanh = Palette._smat(26, ["#223d60", "#2d4e78", "#396091", "#4773a8"], {"rough": 0.84, "spec": 0.14, "bump": 0.02})

	if _mat_vb_xanh_sang == null:
		_mat_vb_xanh_sang = Palette._smat(26, ["#315682", "#3f6a9c", "#4e7fb5", "#6093cb"], {"rough": 0.82, "spec": 0.16, "bump": 0.02})

	if _mat_vach_trang == null:
		_mat_vach_trang = Palette._smat(26, ["#dce1e8", "#ebeef3", "#f6f8fb", "#ffffff"], {"rough": 0.66, "spec": 0.22, "bump": 0.015})

	if _mat_thep_fallback == null:
		_mat_thep_fallback = Palette._smat(26, ["#3d434d", "#565e6b", "#737d8c", "#949fad"], {"rough": 0.45, "spec": 0.52, "bump": 0.02})

	mats["gach_do_san"] = _mat_gach_do_san
	mats["gach_via_he_nam"] = _mat_gach_via_he_nam
	mats["gach_do_loi_di"] = _mat_gach_loi_di_tay
	mats["tam_dan_muong"] = _mat_tam_dan_muong
	mats["thanh_muong_be_tong"] = _mat_thanh_muong
	mats["hoc_muong_toi"] = _mat_hoc_muong_toi
	mats["bo_via_loi_di_tay"] = _mat_curb_west
	mats["be_tong_san_the_thao"] = _mat_be_tong_san
	mats["xi_mang_duong_noi_bo"] = _mat_xi_mang_duong
	mats["san_bong_chuyen_xanh"] = _mat_vb_xanh
	mats["san_bong_chuyen_xanh_sang"] = _mat_vb_xanh_sang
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
