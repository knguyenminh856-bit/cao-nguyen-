@tool
extends "res://hd2d/core/gen.gd"
## Vòng 2/3 — Khung Sân Gạch Đỏ & Mương Đan Thoát Nước Vát Khuôn Đúc, Lối Đi Gạch Lục Giác Xám-Nâu Tự Chèn Khu Tây,
## Sân Thể Dục Chữ L (Bóng Chuyền Tây Xanh Dương + Bóng Rổ & Bóng Chuyền Bắc Bê-Tông Xám Trần) & Nền Đất Bazan Lá Khô
## (1 u = 1 m = 32 texels, 100% gl_compatibility / WebGL2, 0% chồng mặt đồng phẳng).

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const WALK_OPEN_PTS := [
	Vector2(-35.20, -30.50),
	Vector2(-45.572, 14.50),
	Vector2(-35.60, 21.15),
	Vector2(-6.625, 21.15),
	Vector2(-6.625, 3.30),
]

const X_COURT_EAST := -46.400
# Field-registered anchors, approximate centers; keep aligned with SanDoTay/Dong.
const U_YARD_TREE_WEST := Vector2(23.60, -6.40)
const U_YARD_TREE_EAST := Vector2(43.00, -7.55)
const U_TREE_WELL_HALF := 1.34
const U_TREE_WELL_RIM := 0.11
const U_TREE_LIP_RISE := 0.080
const U_TREE_SOIL_Y := 0.026
# Local RGB-D 2026-12-11 + IMG_5523..5526. The wall-side edge follows the
# two existing drain runs. No mirrored bed at the east portico.
const U_WEST_BED_NW := Vector2(17.94, -14.26)
const U_WEST_BED_CAP_X := 29.77
const U_WEST_BED_RETURN_Z := 1.54
const U_WEST_FIRST_WIDTH := 1.82
const U_WEST_RETURN_WIDTH := 1.76
const U_WEST_BEND_R := 0.72
const U_WEST_BED_RIM := 0.125
const U_WEST_BED_RISE := 0.135
const U_WEST_BED_SOIL := -0.035
var _u_west_outline := PackedVector2Array()
var _u_west_soil := PackedVector2Array()

const CENTRAL_BRANCH_Z := -7.00
const CENTRAL_BRANCH_X_EAST := -16.930
const CENTRAL_BRANCH_WIDTH := 1.28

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

uniform vec3 c0 : source_color = vec3(0.306, 0.314, 0.294);
uniform vec3 c1 : source_color = vec3(0.388, 0.396, 0.373);
uniform vec3 c2 : source_color = vec3(0.471, 0.478, 0.451);
uniform vec3 c3 : source_color = vec3(0.549, 0.557, 0.525);
uniform float texel = 32.0;
uniform vec2 court_origin = vec2(-62.30, -5.80);
uniform vec2 bay_size = vec2(3.0, 3.0);
uniform float rough = 0.95;
uniform float spec = 0.04;
uniform float bump = 0.20;
uniform float dappled_strength = 0.24;
uniform float edge_leaf_strength = 1.0;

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

float sd_box_2d(vec2 p, vec2 bmin, vec2 bmax) {
	vec2 d = max(bmin - p, p - bmax);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

vec2 court_pat(vec2 t, float seam_half, float detail_fade, bool is_flat) {
	vec2 pm = (t + vec2(0.5)) / texel;
	if (is_flat) {
		vec2 cf = fract(pm / bay_size);
		vec2 dm = min(cf, vec2(1.0) - cf) * bay_size;
		if (min(dm.x, dm.y) < seam_half) {
			float sv = mix(0.54, 0.32, 0.35 + 0.65 * detail_fade);
			return vec2(sv, 0.32);
		}
	}
	float grain = vnoise(t * 0.08) * 0.42 + vnoise(t * 0.27 + vec2(5.3, 5.3)) * 0.30 + hash12(t) * 0.28;
	float damp = smoothstep(0.60, 0.82, vnoise(t * 0.035 + vec2(11.3, 4.7)));
	float v = 0.58 + (grain - 0.5) * 0.14 - damp * 0.05;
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
	float seam_half = clamp(0.35 * fw, 0.017, 0.022);

	vec2 t = floor(uv * texel);
	vec2 p = court_pat(t, seam_half, detail_fade, is_flat);
	vec2 px1 = court_pat(t + vec2(1.0, 0.0), seam_half, detail_fade, is_flat);
	vec2 py1 = court_pat(t + vec2(0.0, 1.0), seam_half, detail_fade, is_flat);

	float big = vnoise(wpos.xz * 0.09 + wpos.y * 0.07);
	vec3 col = ramp4(p.x + (big - 0.5) * 0.08, c0, c1, c2, c3);
	col *= COLOR.rgb;

	if (is_flat) {
		float d_arm = sd_box_2d(wpos.xz, vec2(-66.20, -29.30), vec2(-46.40, -9.20));
		float d_base = sd_box_2d(wpos.xz, vec2(-80.00, -9.20), vec2(-46.40, 14.70));
		float inward_dist = max(-min(d_arm, d_base), 0.0);

		float d_c1 = sd_box_2d(wpos.xz, vec2(-62.30, -26.65), vec2(-50.80, -9.65));
		float d_c2 = sd_box_2d(wpos.xz, vec2(-77.00, -6.10), vec2(-68.00, 11.90));
		float d_c3 = sd_box_2d(wpos.xz, vec2(-62.30, -5.80), vec2(-50.80, 11.40));
		float out_courts = min(min(d_c1, d_c2), d_c3);

		// Rìa sân tự do (< 1.2 m từ mép sân, ngoài 3 vùng vạch sân): mảng lá mục dịu nhẹ 32 px/m, không chấm đen gắt
		float margin_mask = (1.0 - smoothstep(0.55, 1.25, inward_dist)) * smoothstep(0.18, 0.45, out_courts);
		if (margin_mask > 0.02 && edge_leaf_strength > 0.01 && detail_fade > 0.12) {
			vec2 wpx = floor(wpos.xz * texel);
			float drift = smoothstep(0.45, 0.80, vnoise(wpx * 0.045 + vec2(8.3, 2.7)));
			float lf_prob = 0.018 * margin_mask * drift * edge_leaf_strength;
			float h0 = hash12(wpx + vec2(19.3, 7.7));
			float h_prev = hash12(wpx - vec2(1.0, 0.0) + vec2(19.3, 7.7));
			bool hit_leaf = (h0 > 1.0 - lf_prob) || (h_prev > 1.0 - lf_prob * 0.48 && hash12(wpx + vec2(5.2, 1.4)) > 0.45);
			if (hit_leaf) {
				float lt = hash12(wpx + vec2(3.1, 11.9));
				vec3 leaf_col = lt < 0.33 ? vec3(0.30, 0.25, 0.20) : (lt < 0.68 ? vec3(0.36, 0.30, 0.24) : vec3(0.42, 0.36, 0.29));
				col = mix(col, leaf_col, 0.32 * detail_fade);
			}
		}

		// Bóng râm tán cây dịu ở rìa sân thể dục (1.2 .. 4.4 m vào trong sân)
		float canopy_edge = 1.0 - smoothstep(1.1, 4.4, inward_dist);
		float dap = smoothstep(0.36, 0.74, fbm(wpos.xz * 0.25 + vec2(3.7, -1.9)));
		col = mix(col, col * vec3(0.76, 0.81, 0.94), dap * canopy_edge * dappled_strength);
	}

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

uniform vec3 y0 : source_color = vec3(0.243, 0.224, 0.200);
uniform vec3 y1 : source_color = vec3(0.329, 0.302, 0.271);
uniform vec3 y2 : source_color = vec3(0.420, 0.384, 0.345);
uniform vec3 y3 : source_color = vec3(0.502, 0.463, 0.416);

uniform vec3 r0 : source_color = vec3(0.227, 0.212, 0.192);
uniform vec3 r1 : source_color = vec3(0.310, 0.286, 0.259);
uniform vec3 r2 : source_color = vec3(0.392, 0.361, 0.325);
uniform vec3 r3 : source_color = vec3(0.471, 0.435, 0.396);

uniform vec3 j0 : source_color = vec3(0.169, 0.149, 0.125);
uniform vec3 j1 : source_color = vec3(0.224, 0.196, 0.169);
uniform vec3 j2 : source_color = vec3(0.290, 0.259, 0.220);

uniform float texel = 32.0;
uniform float hex_pitch = 7.5;
uniform float joint_width = 0.46;
uniform float bevel_width = 0.95;
uniform float rough = 0.90;
uniform float spec = 0.08;
uniform float bump = 0.56;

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
		float jv = clamp(0.42 + (vnoise(t * 0.34) - 0.5) * 0.42 + (hash12(px) - 0.5) * 0.22, 0.0, 1.0);
		vec3 jcol = jv < 0.34 ? j0 : (jv < 0.68 ? j1 : j2);
		float soil_dust = smoothstep(0.32, 0.78, vnoise(t * 0.16 + vec2(2.3, 6.7))) * 0.30;
		jcol = mix(jcol, vec3(0.107, 0.024, 0.011), soil_dust);
		return vec4(jcol, 0.02);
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

	float h = 0.30 + 0.66 * bev + grain * 0.14;
	return vec4(bcol, clamp(h, 0.0, 1.0));
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = abs(wnrm.y) > 0.5 ? wpos.xz : face_uv(opos, onrm);
	float fw = max(fwidth(uv.x), fwidth(uv.y));
	float detail_fade = 1.0 - smoothstep(0.045, 0.185, fw);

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
	NORMAL = normalize(NORMAL - (T * (sx.a - s0.a) + B * (sy.a - s0.a)) * bump_eff * 0.78);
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

const CURB_GROUNDED_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.322, 0.314, 0.286);
uniform vec3 c1 : source_color = vec3(0.431, 0.420, 0.384);
uniform vec3 c2 : source_color = vec3(0.541, 0.525, 0.478);
uniform vec3 c3 : source_color = vec3(0.639, 0.624, 0.573);
uniform float texel = 32.0;
uniform float joint_step = 28.0;
uniform float agg_strength = 0.032;
uniform float rough = 0.92;
uniform float spec = 0.08;
uniform float bump = 0.18;
uniform float foot_ao_height = 0.085;
uniform float foot_ao_dark = 0.54;
uniform float foot_stain_strength = 0.52;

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

vec4 curb_eval(vec2 t, float big) {
	float step_px = max(joint_step, 8.0);
	vec2 cell = floor(t / step_px);
	vec2 lc = t - cell * step_px;
	if (min(lc.x, lc.y) < 0.5) {
		float j_var = vnoise(t * 0.14 + vec2(5.7, 2.3));
		return vec4(mix(c0 * 0.62, mix(c0, c1, 0.24), j_var), 0.14);
	}
	float slab_var = (hash12(cell) - 0.5) * 0.10;
	float cloud = (vnoise(t * 0.07) - 0.5) * 0.16;
	float v_ramp = clamp(0.54 + slab_var + cloud + big, 0.04, 0.96);
	vec3 base_col = ramp4(v_ramp, c0, c1, c2, c3);
	float pebble = (vnoise(t * 0.52) - 0.5) * 2.0;
	float sand = floor(hash12(t + vec2(17.3, 29.1)) * 3.0) - 1.0;
	vec3 col = base_col * (1.0 + (pebble * 0.60 + sand * 0.40) * agg_strength);
	float h = clamp(0.84 + pebble * 0.06 + sand * 0.03, 0.20, 1.0);
	return vec4(col, h);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float big = (vnoise(wpos.xz * 0.09 + vec2(wpos.y * 0.06)) - 0.5) * 0.11;
	vec4 p = curb_eval(t, big);
	float hx_p = curb_eval(t + vec2(1.0, 0.0), big).w;
	float hx_m = curb_eval(t - vec2(1.0, 0.0), big).w;
	float hy_p = curb_eval(t + vec2(0.0, 1.0), big).w;
	float hy_m = curb_eval(t - vec2(0.0, 1.0), big).w;

	vec3 col = p.rgb * COLOR.rgb;
	if (abs(wnrm.y) < 0.60 && wpos.y < foot_ao_height + 0.03) {
		float n_foot = (vnoise(vec2(wpos.x + wpos.z, wpos.y) * 3.4) - 0.5) * 0.024;
		float h_foot = 1.0 - smoothstep(0.0, foot_ao_height, wpos.y + n_foot);
		col *= mix(1.0, foot_ao_dark, h_foot);
		float stain_m = smoothstep(0.30, 0.78, vnoise(t * 0.17 + vec2(12.4, 7.1))) * h_foot;
		vec3 moss_c = vec3(0.038, 0.048, 0.018);
		vec3 soil_c = vec3(0.068, 0.020, 0.008);
		vec3 stain_c = mix(moss_c, soil_c, vnoise(t * 0.28 + vec2(3.1, 8.9)));
		col = mix(col, stain_c, stain_m * foot_stain_strength);
	}

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = clamp(mix(rough, 0.16, wet), 0.05, 1.0);
	SPECULAR = mix(spec, 0.48, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (hx_p - hx_m) + B * (hy_p - hy_m)) * (bump * 0.5));
}
"""

const WEST_GROUND_BLEND_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

// Đường mòn màu xám tro đất nện trung tính trầm êm mắt (4-tone ramp: #363532 -> #494743 -> #5C5954 -> #6E6B65)
uniform vec3 t0 : source_color = vec3(0.212, 0.208, 0.196);
uniform vec3 t1 : source_color = vec3(0.286, 0.278, 0.263);
uniform vec3 t2 : source_color = vec3(0.361, 0.349, 0.329);
uniform vec3 t3 : source_color = vec3(0.431, 0.420, 0.396);

// Đất nâu trầm xỉn tự nhiên (4-tone ramp: #2B2019 -> #3D2E25 -> #503D31 -> #634C3E)
uniform vec3 b0 : source_color = vec3(0.169, 0.125, 0.098);
uniform vec3 b1 : source_color = vec3(0.239, 0.180, 0.145);
uniform vec3 b2 : source_color = vec3(0.314, 0.239, 0.192);
uniform vec3 b3 : source_color = vec3(0.388, 0.298, 0.243);

// Lá khô nâu xám mục dịu (4-tone ramp: #382D21 -> #4B3C2C -> #5E4B38 -> #705A43)
uniform vec3 l0 : source_color = vec3(0.220, 0.176, 0.129);
uniform vec3 l1 : source_color = vec3(0.294, 0.235, 0.173);
uniform vec3 l2 : source_color = vec3(0.369, 0.294, 0.220);
uniform vec3 l3 : source_color = vec3(0.439, 0.353, 0.263);

// Cỏ xanh terrain gốc 5-tone (#214334..#77A650) + cỏ rêu trầm thực địa vườn Tây (#21301B..#49643B)
uniform vec3 g0 : source_color = vec3(0.129, 0.263, 0.204);
uniform vec3 g1 : source_color = vec3(0.173, 0.349, 0.224);
uniform vec3 g2 : source_color = vec3(0.243, 0.451, 0.235);
uniform vec3 g3 : source_color = vec3(0.341, 0.557, 0.263);
uniform vec3 g4 : source_color = vec3(0.467, 0.651, 0.314);
uniform vec3 o0 : source_color = vec3(0.129, 0.188, 0.106);
uniform vec3 o1 : source_color = vec3(0.176, 0.255, 0.145);
uniform vec3 o2 : source_color = vec3(0.231, 0.322, 0.188);
uniform vec3 o3 : source_color = vec3(0.286, 0.392, 0.231);

uniform float texel = 32.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

float sd_box(vec2 p, vec2 bmin, vec2 bmax) {
	vec2 d = max(bmin - p, p - bmax);
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-8), 0.0, 1.0);
	return length(pa - ba * h);
}

float ground_height(vec2 px, float trail_w, float soil_w, float leaf_hit) {
	float h = 0.52 + (hash12(px + vec2(3.7, 9.1)) - 0.5) * 0.24;
	h = mix(h, 0.50 + (hash12(px + vec2(5.1, 2.3)) - 0.5) * 0.04, trail_w);
	if (leaf_hit > 0.5 && trail_w < 0.05) {
		h += 0.22;
	}
	return h;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 p = wpos.xz;
	vec2 px = floor(p * texel);
	vec2 tc = (px + 0.5) / texel;
	float fw = max(fwidth(p.x), fwidth(p.y));
	float detail_fade = 1.0 - smoothstep(0.05, 0.22, fw);

	// 1. SDF Đường mòn màu xám chữ L (khớp Map Mới Canva U11)
	float dt_vert = sd_box(p, vec2(-70.30, 14.70), vec2(-62.20, 29.85));
	float dt_horiz = sd_box(p, vec2(-70.30, 23.90), vec2(-30.10, 29.85));
	float dt_south = sd_box(p, vec2(-33.20, 29.85), vec2(-30.10, 35.60));
	float dt_east = sd_box(p, vec2(-30.10, 23.90), vec2(-6.85, 25.40));
	float dist_trail = min(min(dt_vert, dt_horiz), min(dt_south, dt_east));

	float lock_ends = max(max(1.0 - smoothstep(14.70, 15.20, p.y), smoothstep(35.00, 35.50, p.y)), smoothstep(-7.40, -6.95, p.x));
	float t_jitter = (vnoise(tc * 1.35 + vec2(3.7, 9.1)) - 0.5) * 0.22 * (1.0 - lock_ends);
	float trail_w = 1.0 - smoothstep(-0.02, 0.38, dist_trail + t_jitter);

	// 2. SDF Cụm Sân thể dục chữ L & Lối đi gạch lục giác
	float dc_arm = sd_box(p, vec2(-66.20, -29.30), vec2(-46.40, -9.20));
	float dc_base = sd_box(p, vec2(-80.00, -9.20), vec2(-46.40, 14.70));
	float dist_court = min(dc_arm, dc_base);

	float dw0 = sd_segment(p, vec2(-35.20, -30.50), vec2(-45.572, 14.50));
	float dw1 = sd_segment(p, vec2(-45.572, 14.50), vec2(-35.60, 21.15));
	float dw2 = sd_segment(p, vec2(-35.60, 21.15), vec2(-6.625, 21.15));
	float dw3 = sd_segment(p, vec2(-6.625, 21.15), vec2(-6.625, 3.485));
	float dw_tj = sd_segment(p, vec2(-40.62, -7.00), vec2(-16.93, -7.00)) + 0.185;
	float dist_walk = min(min(min(dw0, dw1), min(dw2, dw3)), dw_tj) - 0.825;

	// 3. Vùng đất đỏ bazan & lá khô ôm mềm tự nhiên quanh sân, rào Tây & hàng cây Đông (không đè vào lòng đường mòn, không tràn sang Đông đường gạch)
	float x_path = (p.y <= 14.50)
		? mix(-35.20, -45.572, clamp((p.y - (-30.50)) / 45.00, 0.0, 1.0))
		: mix(-45.572, -35.60, clamp((p.y - 14.50) / 6.65, 0.0, 1.0));
	float east_path_clip = smoothstep(x_path + 0.10, x_path - 0.55, p.x);

	float wobble = (vnoise(tc * 0.32 + vec2(1.9, 4.3)) - 0.5) * 0.95 + (vnoise(tc * 0.85) - 0.5) * 0.35;
	float court_soil = (1.0 - smoothstep(0.55, 2.45, dist_court + wobble)) * east_path_clip;

	float west_wob = (vnoise(vec2(tc.y * 0.25, 2.1)) - 0.5) * 1.10 + (vnoise(tc * 0.75) - 0.5) * 0.40;
	float west_soil = 1.0 - smoothstep(-80.4, -78.6, p.x + west_wob);

	float d_east_strip = sd_box(p, vec2(-46.40, -28.50), vec2(-41.00, 14.20));
	float east_soil = (1.0 - smoothstep(-0.20, 1.45, d_east_strip + wobble * 0.70)) * (1.0 - smoothstep(14.5, 16.0, p.y)) * east_path_clip;

	float tree_pocket_nw = smoothstep(0.66, 0.86, vnoise(tc * 0.14 + vec2(7.3, 2.1))) * (1.0 - smoothstep(-68.0, -66.5, p.x)) * (1.0 - smoothstep(-11.0, -9.5, p.y));
	float tree_pocket_sw = smoothstep(0.68, 0.88, vnoise(tc * 0.14 + vec2(3.1, 9.7))) * (1.0 - smoothstep(-60.0, -54.0, p.x)) * smoothstep(15.2, 17.0, p.y);

	float outer_edge = min(min(p.x - (-83.80), p.y - (-35.80)), 35.70 - p.y);
	float outer_blend = smoothstep(0.0, 0.85, outer_edge);

	float soil_w = clamp(max(max(court_soil, west_soil), max(east_soil, max(tree_pocket_nw, tree_pocket_sw))), 0.0, 1.0);
	soil_w *= (1.0 - trail_w) * smoothstep(0.0, 0.45, outer_edge);

	// 4. Nền cỏ xanh Cao Nguyên (hòa mép 0.85 m khớp 100% terrain.gdshader ở biên ngoài)
	float gn = vnoise(tc * 0.23) * 0.45 + vnoise(tc * 0.90 + 4.0) * 0.25;
	float blade = hash12(vec2(px.x, floor(px.y * 0.5)));
	float gv = gn + blade * 0.38 - 0.06;
	float gi = clamp(floor(gv * 5.0), 0.0, 4.0);
	vec3 terrain_grass = gi < 0.5 ? g0 : (gi < 1.5 ? g1 : (gi < 2.5 ? g2 : (gi < 3.5 ? g3 : g4)));

	float olive_var = clamp(0.48 + (vnoise(tc * 0.26 + 1.7) - 0.5) * 0.44 + (blade - 0.5) * 0.26, 0.0, 1.0);
	vec3 olive_grass = ramp4(olive_var, o0, o1, o2, o3);
	float olive_patch = mix(0.68, 0.96, smoothstep(0.28, 0.72, vnoise(tc * 0.11 + vec2(9.2, 3.4)))) * outer_blend;
	vec3 grass_col = mix(terrain_grass, olive_grass, olive_patch);

	// 5. Vật liệu Đất nâu trầm & Mảng lá mục dịu mềm (bỏ chấm hạt tối lấm tấm rắc gắt ở mép sân)
	float bd = hash12(px + vec2(17.0, 5.0)) - 0.5;
	float bdn = vnoise(tc * 2.2) - 0.5;
	float bv = clamp(0.46 + (vnoise(tc * 0.85 + vec2(4.1, 2.3)) - 0.5) * 0.30 + bd * 0.14 * detail_fade + bdn * 0.14, 0.0, 1.0);
	vec3 soil_col = ramp4(bv, b0, b1, b2, b3);

	float leaf_zone = smoothstep(0.30, 0.78, soil_w) * smoothstep(0.35, 1.45, dist_court);
	float leaf_cluster = smoothstep(0.34, 0.78, vnoise(tc * 0.48 + vec2(6.3, 1.8)) * 0.68 + vnoise(tc * 1.15 + vec2(2.4, 7.1)) * 0.32);
	float lv = clamp(0.46 + (vnoise(tc * 0.65 + vec2(9.1, 4.4)) - 0.5) * 0.36 + (hash12(px + vec2(9.1, 4.4)) - 0.5) * 0.12, 0.0, 1.0);
	vec3 leaf_c = ramp4(lv, l0, l1, l2, l3);
	soil_col = mix(soil_col, leaf_c, leaf_zone * leaf_cluster * 0.54);
	float leaf_hit = 0.0;

	vec3 base_ground = mix(grass_col, soil_col, soil_w);

	// 6. Chân tiếp xúc bó vỉa lối đi gạch & chân gờ sân thể dục
	float walk_ao = 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.22, dist_walk)) * (1.0 - trail_w);
	base_ground = mix(base_ground, b0 * 0.85, (1.0 - smoothstep(0.0, 0.16, dist_walk)) * 0.42 * (1.0 - trail_w));
	base_ground *= walk_ao;

	// 7. Đường mòn màu xám tro đồng màu, phẳng sạch, êm mắt (nhiễu hạt cực mịn <= +/-0.012, không kẻ ô/đốm bẩn)
	vec3 trail_flat = mix(t1, t2, 0.65);
	float t_grain = clamp(((hash12(px + vec2(5.1, 2.3)) - 0.5) * 0.014 + (vnoise(tc * 0.42) - 0.5) * 0.008) * detail_fade, -0.012, 0.012);
	vec3 trail_edge_col = mix(t0, trail_flat, smoothstep(0.15, 0.85, trail_w));
	vec3 trail_col = trail_edge_col * (1.0 + t_grain);

	vec3 col = mix(base_ground, trail_col, trail_w);

	// 8. Tiếp đất chân gờ sân thể dục (0.0 .. 0.32 m quanh sân chữ L)
	float court_ao = 1.0 - 0.34 * (1.0 - smoothstep(0.0, 0.32, max(dist_court, 0.0))) * (1.0 - trail_w * 0.65);
	col *= court_ao;

	// 9. Bóng râm tán cây loang nhẹ (dappled canopy shade)
	float z_west = 1.0 - smoothstep(-79.5, -75.0, p.x);
	float z_nw = (1.0 - smoothstep(-66.5, -63.0, p.x)) * (1.0 - smoothstep(-10.5, -7.5, p.y));
	float z_east = (1.0 - smoothstep(1.2, 4.2, abs(p.x - (-43.0)))) * (1.0 - smoothstep(13.5, 16.5, p.y));
	float z_sw = (1.0 - smoothstep(-58.0, -51.0, p.x)) * smoothstep(15.5, 18.5, p.y);
	float z_left_bldg = (1.0 - smoothstep(2.5, 7.5, abs(p.x - (-17.5)))) * (1.0 - smoothstep(4.0, 12.0, abs(p.y - 4.0)));
	float canopy_zone = clamp(max(max(z_west, z_nw), max(max(z_east, z_sw), z_left_bldg)) * outer_blend, 0.0, 1.0);
	float dap = smoothstep(0.36, 0.72, fbm(p * 0.25 + vec2(4.2, -2.7)));
	float dap_str = mix(0.24, 0.11, trail_w);
	col = mix(col, col * vec3(0.76, 0.81, 0.94), dap * canopy_zone * dap_str);

	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(mix(0.94, 0.96, soil_w), 0.96, trail_w);
	ROUGHNESS = mix(ROUGHNESS, 0.15, wet);
	SPECULAR = mix(mix(0.03, 0.02, soil_w), 0.02, trail_w);

	float h0 = ground_height(px, trail_w, soil_w, leaf_hit);
	float hx = ground_height(px + vec2(1.0, 0.0), trail_w, soil_w, leaf_hit);
	float hy = ground_height(px + vec2(0.0, 1.0), trail_w, soil_w, leaf_hit);
	float bump_w = mix(0.26, 0.04, trail_w) * detail_fade;
	NORMAL = normalize(vec3((h0 - hx) * bump_w, 1.0, (h0 - hy) * bump_w));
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
uniform vec3 leaf_c0 : source_color = vec3(0.561, 0.404, 0.282);
uniform vec3 leaf_c1 : source_color = vec3(0.812, 0.639, 0.478);
uniform float leaf_mix = 0.85;
uniform float leaf_density1 = 0.72;
uniform float leaf_density2 = 0.80;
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
	vec2 l1 = leaf_layer(pm, 1.55, vec2(17.0, 41.0), leaf_density1, detail_fade);
	// Lớp 2: lá nhỏ hơn, mật độ cao hơn, lệch pha -> thảm tự nhiên
	vec2 l2 = leaf_layer(pm, 0.92, vec2(5.0, 29.0), leaf_density2, detail_fade);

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

	// Pha màu lá khô theo thông số ramp
	float leaf = p.z;
	float leaf_tone = p.w;
	vec3 leaf_col = mix(leaf_c0, leaf_c1, leaf_tone);
	// đốm lá hơi lệch tông theo noise lớn -> không đều, tự nhiên
	float tint = vnoise(wpos.xz * 0.31 + vec2(7.0));
	leaf_col = mix(leaf_col, leaf_c1, tint * 0.35);
	col = mix(col, leaf_col, clamp(leaf * leaf_mix, 0.0, 1.0));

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
var _mat_curb_court: ShaderMaterial = null
var _mat_be_tong_san: ShaderMaterial = null
var _mat_xi_mang_duong: ShaderMaterial = null
var _mat_dat_la_kho: ShaderMaterial = null
var _mat_dat_bazan: ShaderMaterial = null
var _mat_dat_hong_u: ShaderMaterial = null
var _mat_tham_la_kho: ShaderMaterial = null
var _mat_vb_xanh: ShaderMaterial = null
var _mat_vb_xanh_sang: ShaderMaterial = null
var _mat_san_bong_ro_cam: ShaderMaterial = null
var _mat_vach_trang: ShaderMaterial = null
var _mat_vach_trang_tay: ShaderMaterial = null
var _mat_co_o_liu_tay: ShaderMaterial = null
var _mat_nen_tay: ShaderMaterial = null
var _mat_thep_fallback: ShaderMaterial = null


func footprint_world() -> Rect2:
	return _xz_bounds(Rect2(-83.6, -34.7, 167.6, 72.3))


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


## Khối lăng trụ đa giác đơn (lồi hoặc lõm hữu cơ) theo thứ tự đỉnh XZ; tự tam giác hóa sạch mặt trên & mặt hông.
func _slab_poly(b: Builder, key: String, pts_xz: Array[Vector2], y0: float, y1: float, lo: Color = Color(0.70, 0.70, 0.68), hi: Color = Color.WHITE) -> void:
	var n := pts_xz.size()
	if n < 3 or y1 - y0 <= 0.0005:
		return
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(PackedVector2Array(pts_xz))
	if tris.size() >= 3:
		for k in range(0, tris.size(), 3):
			var p0 := _v3(pts_xz[tris[k]], y1)
			var p1 := _v3(pts_xz[tris[k + 1]], y1)
			var p2 := _v3(pts_xz[tris[k + 2]], y1)
			b.tri(key, [p0, p1, p2], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
	else:
		var p0 := _v3(pts_xz[0], y1)
		for i in range(1, n - 1):
			var p1 := _v3(pts_xz[i], y1)
			var p2 := _v3(pts_xz[i + 1], y1)
			b.tri(key, [p0, p1, p2], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
	var area2 := 0.0
	for i in n:
		var a := pts_xz[i]
		var c := pts_xz[(i + 1) % n]
		area2 += a.x * c.y - c.x * a.y
	var cw_sign := 1.0 if area2 >= 0.0 else -1.0
	for i in n:
		var a := pts_xz[i]
		var c := pts_xz[(i + 1) % n]
		var edge := c - a
		if edge.length() < 0.001:
			continue
		var n2 := Vector2(edge.y * cw_sign, -edge.x * cw_sign).normalized()
		var nw := Vector3(n2.x, 0.0, n2.y)
		b.quad(key, _v3(a, y0), _v3(c, y0), _v3(c, y1), _v3(a, y1), nw, lo, hi)


## Sinh đa giác hữu cơ 8–12 đỉnh lượn tự nhiên (không tự cắt) trong phạm vi [clamp_min..clamp_max].
func _organic_patch_pts(
	center: Vector2,
	rx: float,
	rz: float,
	n_pts: int,
	seed_val: float,
	rot_rad: float,
	clamp_min: Vector2,
	clamp_max: Vector2,
	east_slope_ref: Vector2 = Vector2.ZERO,
	east_slope_xz: float = 0.0,
	has_east_slope: bool = false
) -> Array[Vector2]:
	var count := clampi(n_pts, 8, 12)
	var pts: Array[Vector2] = []
	var ca := cos(rot_rad)
	var sa := sin(rot_rad)
	var step_ang := TAU / float(count)
	for i in count:
		var jitter := clampf(0.18 * sin(seed_val * 3.17 + float(i) * 2.09), -0.32 * step_ang, 0.32 * step_ang)
		var ang := step_ang * float(i) + jitter
		var r_mod := 1.0 + 0.24 * sin(ang * 2.0 + seed_val * 1.91) + 0.16 * cos(ang * 3.0 - seed_val * 2.73) + 0.10 * sin(ang * 5.0 + seed_val * 4.13)
		r_mod = clampf(r_mod, 0.56, 1.28)
		var lx := cos(ang) * rx * r_mod
		var lz := sin(ang) * rz * r_mod
		var px := clampf(center.x + lx * ca - lz * sa, clamp_min.x, clamp_max.x)
		var pz := clampf(center.y + lx * sa + lz * ca, clamp_min.y, clamp_max.y)
		if has_east_slope:
			var x_lim := east_slope_ref.x + (pz - east_slope_ref.y) * east_slope_xz
			px = minf(px, x_lim)
			px = maxf(px, clamp_min.x)
		var pt := Vector2(px, pz)
		if pts.is_empty() or pt.distance_squared_to(pts[pts.size() - 1]) > 0.0025:
			pts.append(pt)
	if pts.size() >= 3 and pts[0].distance_squared_to(pts[pts.size() - 1]) <= 0.0025:
		pts.pop_back()
	return pts


## Mặt sơn phẳng hướng pháp tuyến Vector3.UP (0 mặt hông, 0% tam giác chồng lấn).
func _paint_quad_xz(b: Builder, key: String, x0: float, x1: float, z0: float, z1: float, y_top: float, col: Color = Color.WHITE) -> void:
	if x1 - x0 <= 0.0005 or z1 - z0 <= 0.0005:
		return
	b.quad(key, Vector3(x0, y_top, z0), Vector3(x1, y_top, z0), Vector3(x1, y_top, z1), Vector3(x0, y_top, z1), Vector3.UP, col, col)


## Vạch sơn thẳng nối 2 điểm XZ bất kỳ (hướng pháp tuyến Vector3.UP).
func _paint_line_xz(b: Builder, key: String, p0: Vector2, p1: Vector2, width: float, y_top: float, col: Color = Color.WHITE) -> void:
	var delta := p1 - p0
	var seg_len := delta.length()
	if seg_len <= 0.0005 or width <= 0.0005:
		return
	var d := delta / seg_len
	var n_side := Vector2(-d.y, d.x) * (width * 0.5)
	b.quad(key, _v3(p0 - n_side, y_top), _v3(p1 - n_side, y_top), _v3(p1 + n_side, y_top), _v3(p0 + n_side, y_top), Vector3.UP, col, col)


func _intersect_rays_2d(pa: Vector2, da: Vector2, pb: Vector2, db: Vector2) -> Vector2:
	var det := da.x * (-db.y) - da.y * (-db.x)
	if absf(det) < 1e-7:
		return pb
	var d := pb - pa
	var t := (d.x * (-db.y) - d.y * (-db.x)) / det
	return pa + da * t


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


func _seg_out_normal(a: Vector2, b_pt: Vector2, fallback: Vector3) -> Vector3:
	var d := b_pt - a
	if d.length_squared() < 1e-10:
		return fallback
	var dn := d.normalized()
	return Vector3(-dn.y, 0.0, dn.x)


## Lấy mẫu tuyến hở G1: bo cung tròn bán kính r_eff tại P1..P3, chèn ngưỡng bê tông đầu P0 (`start_cap_len`) & P4 (`end_cap_len`),
## Only the field-confirmed central T opens the inner curb.
func _sample_open_ribbon_centerline(pts: Array[Vector2], r_target: float, segs: int, min_r: float, half_w: float, _curb_w: float, start_cap_len: float = 0.28, end_cap_len: float = 0.25) -> Dictionary:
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
		"in_branch": "",
	})
	var start_cap_pos := pts[0] + dirs[0] * start_cap_len
	if lens[0] > start_cap_len + r_eff * tan_units[1] + 0.05:
		samples.append({
			"pos": start_cap_pos,
			"tan": dirs[0],
			"corner_idx": -1,
			"in_branch": "",
		})

	for i in range(1, n - 1):
		if i == 1 and dirs[0].y > 0.01:
			var d0 := dirs[0]

			# 1. Ngã ba chữ T giữa (Z = -7.00, rộng 1.28 m)
			var tj_hw := CENTRAL_BRANCH_WIDTH * 0.5
			var z_tj_n_ext := CENTRAL_BRANCH_Z - tj_hw
			var z_tj_s_ext := CENTRAL_BRANCH_Z + tj_hw
			var p_tj_n_y := z_tj_n_ext + d0.x * half_w
			var p_tj_s_y := z_tj_s_ext + d0.x * half_w
			var pos_tj_n := pts[0] + d0 * ((p_tj_n_y - pts[0].y) / d0.y)
			var pos_tj_s := pts[0] + d0 * ((p_tj_s_y - pts[0].y) / d0.y + tj_hw)
			if pos_tj_n.y > start_cap_pos.y + 0.02 and pos_tj_n.y < t_in[1].y - 0.02:
				samples.append({
					"pos": pos_tj_n,
					"tan": d0,
					"corner_idx": -1,
					"in_branch": "tj",
				})
			if pos_tj_s.y > pos_tj_n.y + 0.02 and pos_tj_s.y < t_in[1].y - 0.02:
				samples.append({
					"pos": pos_tj_s,
					"tan": d0,
					"corner_idx": -1,
					"in_branch": "tj",
				})

		if deltas[i] < 0.02 or deltas[i] > PI - 0.02:
			samples.append({
				"pos": pts[i],
				"tan": dirs[i - 1],
				"corner_idx": i,
				"in_branch": "",
			})
			continue

		var c_pt := centers[i]
		var sgn := turn_sgns[i]
		var sweep := sgn * deltas[i]
		var ang0 := atan2(t_in[i].y - c_pt.y, t_in[i].x - c_pt.x)
		for k in range(arc_segs + 1):
			var u := float(k) / float(arc_segs)
			var ang := ang0 + sweep * u
			samples.append({
				"pos": c_pt + Vector2(cos(ang), sin(ang)) * r_eff,
				"tan": Vector2(-sin(ang), cos(ang)) * sgn,
				"corner_idx": i,
				"in_branch": "",
			})

	var last_dir := dirs[n - 2]
	if lens[n - 2] > end_cap_len + r_eff * tan_units[n - 2] + 0.05:
		samples.append({
			"pos": pts[n - 1] - last_dir * end_cap_len,
			"tan": last_dir,
			"corner_idx": -1,
			"in_branch": "",
		})
	samples.append({
		"pos": pts[n - 1],
		"tan": last_dir,
		"corner_idx": -1,
		"in_branch": "",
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
	# Dừng đầu cuối tại mép sân bê tông chân hồi Nam (Z = +3.485); điểm đầu P0 là điểm cụt phía Bắc (-35.20, -30.50)
	pts[pts.size() - 1].y = 3.485

	var start_cap_len := 0.28
	var end_cap_len := 0.25
	var ribbon := _sample_open_ribbon_centerline(pts, walk_corner_radius, walk_corner_segments, min_r, half_w, cw, start_cap_len, end_cap_len)

	return {
		"total_w": total_w,
		"half_w": half_w,
		"cw": cw,
		"pts": pts,
		"ribbon": ribbon,
		"x_court_east": X_COURT_EAST,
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


# Eastern U wing only: measured relative to the NE corner, scan 3a76705be9.
# Row = (world Z, earth depth below surrounding paving at the outside of the service
# edge, pocket width). End/outer shoulders are blends, not surveyed boundaries.
const U_EAST_LIP_X := 60.06
const U_EAST_FIELD_ROWS := [
	Vector3(-23.30, 0.000, 0.22), Vector3(-22.79, 0.112, 0.93),
	Vector3(-22.20, 0.286, 1.56), Vector3(-21.50, 0.367, 1.82),
	Vector3(-20.37, 0.366, 1.86), Vector3(-19.49, 0.379, 1.83),
	Vector3(-18.13, 0.363, 1.77), Vector3(-17.54, 0.351, 1.83),
	Vector3(-16.40, 0.335, 1.86), Vector3(-15.75, 0.336, 1.81),
	Vector3(-15.14, 0.164, 1.21), Vector3(-14.52, 0.000, 0.22),
]


func _u_east_dirt_row(record: Vector3, grade: float) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	# Broad walked earth beyond the step; the lateral shoulder meets intact paving
	# without a fabricated kerb. Irregularity is in the bank, never in the covers.
	for sample: Vector2 in [Vector2(0.0, 1.00), Vector2(0.26, 1.015),
			Vector2(0.59, 1.00), Vector2(0.74, 0.86), Vector2(0.88, 0.41), Vector2(1.0, 0.0)]:
		pts.append(Vector3(U_EAST_LIP_X + record.z * sample.x, grade - record.y * sample.y, record.x))
	return pts


func _build_u_east_dirt(b: Builder, rkey: String, grade: float, lo: Color, hi: Color) -> void:
	var za: float = U_EAST_FIELD_ROWS.front().x
	var zb: float = U_EAST_FIELD_ROWS.back().x
	_slab_rect(b, rkey, 59.40, 62.20, -26.20, za, 0.0, grade, lo, hi)
	_slab_rect(b, rkey, 59.40, 64.65, zb, 3.30, 0.0, grade, lo, hi)
	_slab_rect(b, rkey, 59.40, U_EAST_LIP_X, za, zb, 0.0, grade, lo, hi)
	for i in range(U_EAST_FIELD_ROWS.size() - 1):
		var row0 := _u_east_dirt_row(U_EAST_FIELD_ROWS[i], grade)
		var row1 := _u_east_dirt_row(U_EAST_FIELD_ROWS[i + 1], grade)
		var outer: float = 62.20 if row0[0].z < -19.49 else 64.65
		_slab_poly(b, rkey, [Vector2(row0[-1].x,row0[0].z), Vector2(outer,row0[0].z),
				Vector2(outer,row1[0].z), Vector2(row1[-1].x,row1[0].z)], 0.0, grade, lo, hi)
		for j in range(row0.size() - 1):
			var a := row0[j]
			var c := row1[j + 1]
			for p: Array in [[a,row0[j + 1],c], [a,c,row1[j]]]:
				var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
				b.tri("dat_hong_u", p, [n,n,n], Builder.NO_UV, [Color.WHITE,Color.WHITE,Color.WHITE])
		# Original curb already covers y >= 0; connect from below its bottom to
		# the actual dirt edge. No daylight and no duplicate face on the curb.
		if minf(row0[0].y, row1[0].y) < 0.0:
			var aa := row0[0]
			var bb := row1[0]
			if aa.y > 0.0:
				aa = aa.lerp(bb, aa.y / (aa.y - bb.y))
			if bb.y > 0.0:
				bb = bb.lerp(aa, bb.y / (bb.y - aa.y))
			var top0 := Vector3(aa.x, 0.0, aa.z)
			var top1 := Vector3(bb.x, 0.0, bb.z)
			if aa.y < -0.00001:
				b.tri("thanh_muong_be_tong", [aa,top0,top1], [Vector3.RIGHT,Vector3.RIGHT,Vector3.RIGHT], Builder.NO_UV, [lo,hi,hi])
			if bb.y < -0.00001:
				b.tri("thanh_muong_be_tong", [aa,top1,bb], [Vector3.RIGHT,Vector3.RIGHT,Vector3.RIGHT], Builder.NO_UV, [lo,hi,lo])


func sample_u_east_dirt_y(world_xz: Vector2) -> float:
	var p := to_local(Vector3(world_xz.x, global_position.y, world_xz.y))
	# The narrow construction joints do not swallow a standing foot. These
	# support bands retain the built U drain cross-section; never sample rooms.
	if p.z >= -26.252 and p.z < -0.59 and p.x >= 59.452 and p.x <= U_EAST_LIP_X:
		var y := 0.078 if p.x < 59.56 else (0.076 if p.x < 59.985 else 0.080)
		return to_global(Vector3(p.x,y,p.z)).y
	if p.z < U_EAST_FIELD_ROWS.front().x or p.z > U_EAST_FIELD_ROWS.back().x or p.x <= U_EAST_LIP_X or p.x > 61.94:
		return NAN
	return sample_west_surface_y(world_xz)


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
	_build_u_east_dirt(b, rkey, yc, lo, hi)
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

	# 5. Đã XÓA nhánh đường bê-tông dẫn lên dốc Nam [-65.50 .. -57.25] × [15.80 .. 22.00]
	# để trả lại gờ bê-tông đứng + con đường màu xám chữ L (đường mòn đồng màu) & nền đất cỏ khu Tây.

	# 6. Đại lộ ngang phía Nam [-6.85 .. 62.5] × [22.0 .. 29.7] + Vát góc Đông-Nam nối (69.3, 22.0) -> (62.5, 29.7)
	# (Cắt bỏ hoàn toàn lát xi-măng chia ô sang khu Tây X < -6.85)
	_slab_rect(b, rkey, -6.85, 62.5, 22.0, 29.7, 0.0, yc, lo, hi)
	var se_chamfer: Array[Vector2] = [
		Vector2(62.5, 22.0),
		Vector2(69.3, 22.0),
		Vector2(62.5, 29.7),
	]
	_slab_poly(b, rkey, se_chamfer, 0.0, yc, lo, hi)

	# 7. Sân bê tông sát rào Nam [-6.85 .. 20.2] (chừa khu Tây cho đường mòn & cỏ), Lối xe Cổng chính [20.2 .. 38.5] & bồn G9 [38.5 .. 62.5]
	_slab_rect(b, rkey, -6.85, 20.2, 29.7, 35.8, 0.0, yc, lo, hi)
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
# No second copy of well coordinates/heights in the character controller.
# Outside the bounded courtyard openings, the existing walk model applies.
func sample_u_tree_well_y(world_xz: Vector2) -> float:
	var p := to_local(Vector3(world_xz.x, global_position.y, world_xz.y))
	var pt := Vector2(p.x, p.z)
	if pt.x >= U_WEST_BED_NW.x and pt.x <= U_WEST_BED_CAP_X and pt.y >= U_WEST_BED_NW.y and pt.y <= U_WEST_BED_RETURN_Z:
		if _u_west_outline.is_empty():
			_u_west_outline = PackedVector2Array(_u_west_bed_loop(0.0))
			_u_west_soil = PackedVector2Array(_u_west_bed_loop(U_WEST_BED_RIM))
		if Geometry2D.is_point_in_polygon(pt,_u_west_outline):
			var y := U_WEST_BED_SOIL if Geometry2D.is_point_in_polygon(pt,_u_west_soil) else courtyard_height + U_WEST_BED_RISE
			return to_global(Vector3(p.x,y,p.z)).y
	for center: Vector2 in [U_YARD_TREE_WEST, U_YARD_TREE_EAST]:
		var delta := Vector2(p.x, p.z) - center
		var side := maxf(absf(delta.x), absf(delta.y))
		if side <= U_TREE_WELL_HALF:
			var y := courtyard_height + U_TREE_LIP_RISE if side >= U_TREE_WELL_HALF - U_TREE_WELL_RIM else U_TREE_SOIL_Y
			return to_global(Vector3(p.x, y, p.z)).y
	return NAN


# Both old trees stand in individual soil openings, not on an uninterrupted tile.
# Split only this rectangle around its opening; the central markings and drains keep
# their existing geometry. The curb fills the opening perimeter, with no tile below.
func _build_u_tree_tile_band(b: Builder, curb: Builder, x0: float, x1: float, z0: float, z1: float,
		center: Vector2, yr: float, lo: Color, hi: Color, curb_lo: Color, curb_hi: Color) -> void:
	var left := center.x - U_TREE_WELL_HALF
	var right := center.x + U_TREE_WELL_HALF
	var top := center.y - U_TREE_WELL_HALF
	var bottom := center.y + U_TREE_WELL_HALF
	var rim := U_TREE_WELL_RIM
	var lip_y := yr + U_TREE_LIP_RISE
	if center == U_YARD_TREE_WEST:
		_u_west_paving(b, x0, x1, z0, top, yr, lo, hi)
		_u_west_paving(b, x0, x1, bottom, z1, yr, lo, hi)
		_u_west_paving(b, x0, left, top, bottom, yr, lo, hi)
		_u_west_paving(b, right, x1, top, bottom, yr, lo, hi)
	else:
		_slab_rect(b, "gach_do_san", x0, x1, z0, top, 0.0, yr, lo, hi)
		_slab_rect(b, "gach_do_san", x0, x1, bottom, z1, 0.0, yr, lo, hi)
		_slab_rect(b, "gach_do_san", x0, left, top, bottom, 0.0, yr, lo, hi)
		_slab_rect(b, "gach_do_san", right, x1, top, bottom, 0.0, yr, lo, hi)
	_slab_rect(curb, "bo_via_da", left, right, top, top + rim, 0.0, lip_y, curb_lo, curb_hi)
	_slab_rect(curb, "bo_via_da", left, right, bottom - rim, bottom, 0.0, lip_y, curb_lo, curb_hi)
	_slab_rect(curb, "bo_via_da", left, left + rim, top + rim, bottom - rim, 0.0, lip_y, curb_lo, curb_hi)
	_slab_rect(curb, "bo_via_da", right - rim, right, top + rim, bottom - rim, 0.0, lip_y, curb_lo, curb_hi)
	_slab_rect(b, "dat_la_kho_vuon", left + rim, right - rim, top + rim, bottom - rim,
		0.0, U_TREE_SOIL_Y, Color(0.78, 0.72, 0.66), Color(0.96, 0.92, 0.85))


# Registered to the existing north-portico/west-wing axes. Both cap and bend
# are constrained by this map; these coordinates are not claimed as survey control.
func _u_west_bed_loop(inset: float) -> Array[Vector2]:
	var l := U_WEST_BED_NW.x + inset
	var n := U_WEST_BED_NW.y + inset
	var e := U_WEST_BED_CAP_X - inset
	var s := U_WEST_BED_RETURN_Z - inset
	var xi := U_WEST_BED_NW.x + U_WEST_RETURN_WIDTH - inset
	var zi := U_WEST_BED_NW.y + U_WEST_FIRST_WIDTH - inset
	var center := Vector2(U_WEST_BED_NW.x + U_WEST_RETURN_WIDTH + U_WEST_BEND_R, U_WEST_BED_NW.y + U_WEST_FIRST_WIDTH + U_WEST_BEND_R)
	var points: Array[Vector2] = [Vector2(l,n),Vector2(e,n),Vector2(e,zi)]
	for i in 9:
		var a := -PI * 0.5 - (PI * 0.5) * i / 8.0
		points.append(center + Vector2(cos(a),sin(a)) * (U_WEST_BEND_R + inset))
	points.append(Vector2(xi,s))
	points.append(Vector2(l,s))
	return points

func _u_west_paving(b: Builder, x0: float, x1: float, z0: float, z1: float, yr: float, lo: Color, hi: Color) -> void:
	if z0 >= U_WEST_BED_RETURN_Z or x0 >= U_WEST_BED_CAP_X or z1 <= U_WEST_BED_NW.y:
		_slab_rect(b,"gach_do_san",x0,x1,z0,z1,0.0,yr,lo,hi)
		return
	# Clip the tile itself, don't hide tile/terrain under a decorative soil overlay.
	var tile := PackedVector2Array([Vector2(x0,z0),Vector2(x1,z0),Vector2(x1,z1),Vector2(x0,z1)])
	for piece in Geometry2D.clip_polygons(tile, PackedVector2Array(_u_west_bed_loop(0.0))):
		var pts: Array[Vector2] = []
		pts.assign(piece)
		_slab_poly(b,"gach_do_san",pts,0.0,yr,lo,hi)

func _build_u_west_palm_bed(b: Builder, curb: Builder, yr: float, lo_r: Color, hi_r: Color) -> void:
	_u_west_paving(b,17.94,29.84,-14.26,-10.24,yr,lo_r,hi_r)
	var outer := _u_west_bed_loop(0.0)
	var inner := _u_west_bed_loop(U_WEST_BED_RIM)
	var lip := yr + U_WEST_BED_RISE
	var low := Color(0.75,0.73,0.69)
	var high := Color(1.0,0.98,0.91)
	for i in outer.size():
		var j := (i+1) % outer.size()
		var seg: Array[Vector2] = [outer[i],outer[j],inner[j],inner[i]]
		_slab_poly(curb,"thanh_muong_be_tong",seg,U_WEST_BED_SOIL-0.015,lip,low,high)
	_slab_poly(b,"dat_la_kho_vuon",inner,U_WEST_BED_SOIL-0.02,U_WEST_BED_SOIL,
		Color(0.65,0.60,0.51),Color(0.88,0.81,0.70))

	# Only the three little patches visible around the first palm in IMG_5523/24.
	# No continuous ornamental grass/shrub border. Low leaves are not colliders.
	for tuft: Vector2 in [Vector2(28.57, -13.13), Vector2(28.40, -13.37), Vector2(27.55, -13.97)]:
		for i in 6:
			var a := float(i) * 2.40 + tuft.y
			var d := Vector2(cos(a), sin(a))
			var t := Vector2(-d.y, d.x)
			var foot := tuft + d * 0.032
			var mid := foot + d * (0.070 + float(i % 2) * 0.021)
			var tip := foot + d * (0.12 + float(i % 3) * 0.026)
			var shade := Color(0.68, 0.72, 0.49)
			b.quad("co_bon_cay", _v3(foot, U_WEST_BED_SOIL + 0.006), _v3(mid + t * 0.027, U_WEST_BED_SOIL + 0.079),
				_v3(tip, U_WEST_BED_SOIL + 0.112 + 0.016 * float(i % 3)), _v3(mid - t * 0.027, U_WEST_BED_SOIL + 0.079),
				Vector3.UP, shade, Color(0.91, 0.97, 0.76))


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
	_build_u_west_palm_bed(b, b_curb, yr, lo_r, hi_r)
	_slab_rect(b, "gach_do_san", 37.06, 49.06, -14.26, -10.24, 0.0, yr, lo_r, hi_r)
	_build_u_tree_tile_band(b, b_curb, 17.94, 33.50, -10.24, 3.30 - cw, U_YARD_TREE_WEST, yr, lo_r, hi_r, lo_c, hi_c)
	_build_u_tree_tile_band(b, b_curb, 33.50, 49.06, -10.24, 3.30 - cw, U_YARD_TREE_EAST, yr, lo_r, hi_r, lo_c, hi_c)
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


func _ray_at_x_2d(origin: Vector2, dir: Vector2, target_x: float) -> Vector2:
	if absf(dir.x) < 1e-6:
		return origin
	return origin + dir * ((target_x - origin.x) / dir.x)


func _build_west_side_branch(
	b: Builder,
	b_curb: Builder,
	wp: Dictionary,
	v_in_ext: Array[Vector2],
	v_in_bev_out: Array[Vector2],
	v_in_bev_in: Array[Vector2],
	v_in_int: Array[Vector2],
	j_n_idx: int,
	j_s_idx: int,
	branch_start: Vector2,
	branch_end: Vector2,
	branch_width: float,
	branch_cw: float
) -> void:
	var pts: Array[Vector2] = wp["pts"]
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	var d0 := (p1 - p0).normalized()
	if absf(d0.y) < 0.01:
		return
	var n0_right := Vector2(-d0.y, d0.x)
	var main_hw: float = wp["half_w"]
	var main_cw: float = wp["cw"]
	var main_brick_hw := main_hw - main_cw

	var br_delta := branch_end - branch_start
	if br_delta.length() < 0.20 or br_delta.x <= 0.01:
		return
	var br_dir := br_delta.normalized()
	var br_n_north := Vector2(br_dir.y, -br_dir.x)
	var br_n_south := -br_n_north

	var br_hw := branch_width * 0.5
	var cw_eff := minf(branch_cw, branch_width * 0.30)
	var br_brick_hw := br_hw - cw_eff
	var y_brick := walk_brick_height
	var y_curb := maxf(walk_curb_height, y_brick + 0.036)
	var ch := minf(0.024, cw_eff * 0.20)
	var cy_in := minf(0.016, (y_curb - y_brick) * 0.45)
	var cy_out := minf(0.020, y_curb * 0.20)
	var y_bev_in := y_curb - cy_in
	var y_bev_out := y_curb - cy_out

	var ckey := "bo_via_loi_di_tay"
	var lo_curb := Color(0.76, 0.72, 0.54)
	var lo_curb_step := Color(0.74, 0.70, 0.52)
	var mid_curb := Color(0.90, 0.87, 0.78)
	var hi_curb := Color(0.98, 0.96, 0.90)
	var col_brick_center := Color(0.96, 0.94, 0.91)
	var col_brick_edge := Color(0.74, 0.70, 0.65)

	var x_east := branch_end.x
	var x_ramp_end := x_east - 0.28

	var m_ext0 := p0 - n0_right * main_hw
	var m_bo0 := p0 - n0_right * (main_hw - ch)
	var m_bi0 := p0 - n0_right * (main_brick_hw + ch)
	var m_int0 := p0 - n0_right * main_brick_hw

	var bn_ext := branch_start + br_n_north * br_hw
	var bn_bo := branch_start + br_n_north * (br_hw - ch)
	var bn_bi := branch_start + br_n_north * (br_brick_hw + ch)
	var bn_int := branch_start + br_n_north * br_brick_hw
	var bs_int := branch_start + br_n_south * br_brick_hw
	var bs_bi := branch_start + br_n_south * (br_brick_hw + ch)
	var bs_bo := branch_start + br_n_south * (br_hw - ch)
	var bs_ext := branch_start + br_n_south * br_hw

	var mn_ext := _intersect_rays_2d(m_ext0, d0, bn_ext, br_dir)
	var mn_bo := _intersect_rays_2d(m_bo0, d0, bn_bo, br_dir)
	var mn_bi := _intersect_rays_2d(m_bi0, d0, bn_bi, br_dir)
	var mn_int := _intersect_rays_2d(m_int0, d0, bn_int, br_dir)
	var mm_int := _intersect_rays_2d(m_int0, d0, branch_start, br_dir)
	var ms_int := _intersect_rays_2d(m_int0, d0, bs_int, br_dir)
	var ms_bi := _intersect_rays_2d(m_bi0, d0, bs_bi, br_dir)
	var ms_bo := _intersect_rays_2d(m_bo0, d0, bs_bo, br_dir)
	var ms_ext := _intersect_rays_2d(m_ext0, d0, bs_ext, br_dir)

	var rn_ext := _ray_at_x_2d(bn_ext, br_dir, x_ramp_end)
	var rn_bo := _ray_at_x_2d(bn_bo, br_dir, x_ramp_end)
	var rn_bi := _ray_at_x_2d(bn_bi, br_dir, x_ramp_end)
	var rn_int := _ray_at_x_2d(bn_int, br_dir, x_ramp_end)
	var rm_int := _ray_at_x_2d(branch_start, br_dir, x_ramp_end)
	var rs_int := _ray_at_x_2d(bs_int, br_dir, x_ramp_end)
	var rs_bi := _ray_at_x_2d(bs_bi, br_dir, x_ramp_end)
	var rs_bo := _ray_at_x_2d(bs_bo, br_dir, x_ramp_end)
	var rs_ext := _ray_at_x_2d(bs_ext, br_dir, x_ramp_end)

	var en_ext := _ray_at_x_2d(bn_ext, br_dir, x_east)
	var en_bo := _ray_at_x_2d(bn_bo, br_dir, x_east)
	var en_bi := _ray_at_x_2d(bn_bi, br_dir, x_east)
	var en_int := _ray_at_x_2d(bn_int, br_dir, x_east)
	var es_int := _ray_at_x_2d(bs_int, br_dir, x_east)
	var es_bi := _ray_at_x_2d(bs_bi, br_dir, x_east)
	var es_bo := _ray_at_x_2d(bs_bo, br_dir, x_east)
	var es_ext := _ray_at_x_2d(bs_ext, br_dir, x_east)

	# 1. Lòng gạch tách đôi qua tim nhánh khớp 0 mm cạnh v_in_int trục chính
	b.tri("gach_do_loi_di",
		[_v3(mn_int, y_brick), _v3(rn_int, y_brick), _v3(rm_int, y_brick)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_edge, col_brick_edge, col_brick_center])
	b.tri("gach_do_loi_di",
		[_v3(mn_int, y_brick), _v3(rm_int, y_brick), _v3(mm_int, y_brick)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_edge, col_brick_center, col_brick_center])
	b.tri("gach_do_loi_di",
		[_v3(mm_int, y_brick), _v3(rm_int, y_brick), _v3(rs_int, y_brick)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_center, col_brick_center, col_brick_edge])
	b.tri("gach_do_loi_di",
		[_v3(mm_int, y_brick), _v3(rs_int, y_brick), _v3(ms_int, y_brick)],
		[Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_center, col_brick_edge, col_brick_edge])

	# 2. Bó vỉa Bắc nhánh (mn_* -> rn_*)
	var n_n_out := Vector3(br_n_north.x, 0.0, br_n_north.y).normalized()
	var n_n_in := -n_n_out
	var n_nb_out := (n_n_out * cy_out + Vector3.UP * ch).normalized()
	var n_nb_in := (n_n_in * cy_in + Vector3.UP * ch).normalized()
	b_curb.quad(ckey, _v3(mn_bi, y_curb), _v3(mn_bo, y_curb), _v3(rn_bo, y_curb), _v3(rn_bi, y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(mn_ext, y_bev_out), _v3(rn_ext, y_bev_out), _v3(rn_bo, y_curb), _v3(mn_bo, y_curb), n_nb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(mn_ext, 0.0), _v3(rn_ext, 0.0), _v3(rn_ext, y_bev_out), _v3(mn_ext, y_bev_out), n_n_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(mn_int, y_bev_in), _v3(rn_int, y_bev_in), _v3(rn_bi, y_curb), _v3(mn_bi, y_curb), n_nb_in, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(mn_int, y_brick), _v3(rn_int, y_brick), _v3(rn_int, y_bev_in), _v3(mn_int, y_bev_in), n_n_in, lo_curb_step, mid_curb)

	# 3. Bó vỉa Nam nhánh (ms_* -> rs_*)
	var n_s_out := Vector3(br_n_south.x, 0.0, br_n_south.y).normalized()
	var n_s_in := -n_s_out
	var n_sb_out := (n_s_out * cy_out + Vector3.UP * ch).normalized()
	var n_sb_in := (n_s_in * cy_in + Vector3.UP * ch).normalized()
	# P15: terminate the straight curb at its tangent, not at a sharp T miter.
	var cut_x := ms_ext.x + br_hw
	var cut := [_ray_at_x_2d(bs_int, br_dir, cut_x), _ray_at_x_2d(bs_bi, br_dir, cut_x),
		_ray_at_x_2d(bs_bo, br_dir, cut_x), _ray_at_x_2d(bs_ext, br_dir, cut_x)]
	b_curb.quad(ckey, _v3(cut[2], y_curb), _v3(cut[1], y_curb), _v3(rs_bi, y_curb), _v3(rs_bo, y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(cut[3], y_bev_out), _v3(cut[2], y_curb), _v3(rs_bo, y_curb), _v3(rs_ext, y_bev_out), n_sb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(cut[3], 0.0), _v3(cut[3], y_bev_out), _v3(rs_ext, y_bev_out), _v3(rs_ext, 0.0), n_s_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(cut[0], y_bev_in), _v3(cut[1], y_curb), _v3(rs_bi, y_curb), _v3(rs_int, y_bev_in), n_sb_in, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(cut[0], y_brick), _v3(cut[0], y_bev_in), _v3(rs_int, y_bev_in), _v3(rs_int, y_brick), n_s_in, lo_curb_step, mid_curb)

	# 4. Ngưỡng dốc bê-tông đầu Đông tại thềm Tây Tòa trái (X = -16.930)
	var y_p0 := 0.111
	var y_p0_bo := y_p0 - cy_out
	var dx_p0 := absf(x_east - x_ramp_end)
	var n_p0_ramp := Vector3(-(y_p0 - y_brick), dx_p0, 0.0).normalized()
	b.quad("xi_mang_xam",
		_v3(rs_int, y_brick), _v3(rn_int, y_brick),
		_v3(en_int, y_p0), _v3(es_int, y_p0),
		n_p0_ramp, Color(0.84, 0.82, 0.79), Color(0.89, 0.89, 0.87))

	b_curb.quad(ckey, _v3(en_bi, y_p0), _v3(en_bo, y_p0), _v3(rn_bo, y_curb), _v3(rn_bi, y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(en_ext, y_p0_bo), _v3(rn_ext, y_bev_out), _v3(rn_bo, y_curb), _v3(en_bo, y_p0), n_nb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(en_ext, 0.0), _v3(rn_ext, 0.0), _v3(rn_ext, y_bev_out), _v3(en_ext, y_p0_bo), n_n_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(rn_int, y_bev_in), _v3(en_int, y_p0), _v3(en_bi, y_p0), _v3(rn_bi, y_curb), n_nb_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(en_int, y_p0), _v3(rn_int, y_brick), _v3(rn_int, y_bev_in)], [n_n_in, n_n_in, n_n_in], Builder.NO_UV, [mid_curb, lo_curb_step, mid_curb])

	b_curb.quad(ckey, _v3(es_bo, y_p0), _v3(es_bi, y_p0), _v3(rs_bi, y_curb), _v3(rs_bo, y_curb), Vector3.UP, hi_curb, hi_curb)
	b_curb.quad(ckey, _v3(rs_ext, y_bev_out), _v3(es_ext, y_p0_bo), _v3(es_bo, y_p0), _v3(rs_bo, y_curb), n_sb_out, mid_curb, hi_curb)
	b_curb.quad(ckey, _v3(rs_ext, 0.0), _v3(es_ext, 0.0), _v3(es_ext, y_p0_bo), _v3(rs_ext, y_bev_out), n_s_out, lo_curb, mid_curb)
	b_curb.quad(ckey, _v3(es_int, y_p0), _v3(rs_int, y_bev_in), _v3(rs_bi, y_curb), _v3(es_bi, y_p0), n_sb_in, mid_curb, hi_curb)
	b_curb.tri(ckey, [_v3(es_int, y_p0), _v3(rs_int, y_bev_in), _v3(rs_int, y_brick)], [n_s_in, n_s_in, n_s_in], Builder.NO_UV, [mid_curb, mid_curb, lo_curb_step])

	# 5. Hai nêm vát miter ngã ba nối khít bó vỉa trục nghiêng vào bó vỉa nhánh
	if j_n_idx >= 0:
		var wn_int := v_in_int[j_n_idx]
		var wn_bi := v_in_bev_in[j_n_idx]
		var wn_bo := v_in_bev_out[j_n_idx]
		var wn_ext := v_in_ext[j_n_idx]
		var e_n := mn_int - wn_int
		var n_n2 := Vector2(-e_n.y, e_n.x).normalized()
		if n_n2.dot(br_n_south) < 0.0:
			n_n2 = -n_n2
		var n_sp_n := Vector3(n_n2.x, 0.0, n_n2.y)
		var n_sp_n_in_bev := (n_sp_n * cy_in + Vector3.UP * ch).normalized()
		var n_sp_n_out_bev := (-n_sp_n * cy_out + Vector3.UP * ch).normalized()
		b_curb.quad(ckey, _v3(wn_bi, y_curb), _v3(wn_bo, y_curb), _v3(mn_bo, y_curb), _v3(mn_bi, y_curb), Vector3.UP, hi_curb, hi_curb)
		b_curb.tri(ckey, [_v3(wn_ext, y_bev_out), _v3(wn_bo, y_curb), _v3(mn_bo, y_curb)], [n_sp_n_out_bev, n_sp_n_out_bev, n_sp_n_out_bev], Builder.NO_UV, [mid_curb, hi_curb, hi_curb])
		b_curb.quad(ckey, _v3(wn_int, y_bev_in), _v3(mn_int, y_bev_in), _v3(mn_bi, y_curb), _v3(wn_bi, y_curb), n_sp_n_in_bev, mid_curb, hi_curb)
		b_curb.quad(ckey, _v3(wn_int, y_brick), _v3(mn_int, y_brick), _v3(mn_int, y_bev_in), _v3(wn_int, y_bev_in), n_sp_n, lo_curb_step, mid_curb)

	# P15 southern lip: follow the two survey-visible directions with a short
	# tangent blend. Reuse half the branch width (visual estimate, not a site measurement).
	if j_s_idx >= 0:
		var origin := [v_in_int[j_s_idx], v_in_bev_in[j_s_idx], v_in_bev_out[j_s_idx], v_in_ext[j_s_idx]]
		var miter := [ms_int, ms_bi, ms_bo, ms_ext]
		var prev := origin
		for k in range(1, 9):
			var t := float(k) / 8.0
			var pts_now: Array[Vector2] = []
			for side in 4:
				var a: Vector2 = origin[side]
				var m: Vector2 = miter[side]
				var e: Vector2 = cut[side]
				pts_now.append(a.lerp(m,t).lerp(m.lerp(e,t),t))
			var outside: Vector2 = (pts_now[3] - pts_now[0]).normalized()
			var no := Vector3(outside.x, 0.0, outside.y)
			var ni := -no
			var no_bev := (no * cy_out + Vector3.UP * ch).normalized()
			var ni_bev := (ni * cy_in + Vector3.UP * ch).normalized()
			b_curb.quad(ckey, _v3(prev[2], y_curb), _v3(prev[1], y_curb), _v3(pts_now[1], y_curb), _v3(pts_now[2], y_curb), Vector3.UP, hi_curb, hi_curb)
			b_curb.quad(ckey, _v3(prev[3], y_bev_out), _v3(prev[2], y_curb), _v3(pts_now[2], y_curb), _v3(pts_now[3], y_bev_out), no_bev, mid_curb, hi_curb)
			b_curb.quad(ckey, _v3(prev[3], 0.0), _v3(prev[3], y_bev_out), _v3(pts_now[3], y_bev_out), _v3(pts_now[3], 0.0), no, lo_curb, mid_curb)
			b_curb.quad(ckey, _v3(prev[0], y_bev_in), _v3(prev[1], y_curb), _v3(pts_now[1], y_curb), _v3(pts_now[0], y_bev_in), ni_bev, mid_curb, hi_curb)
			b_curb.quad(ckey, _v3(prev[0], y_brick), _v3(prev[0], y_bev_in), _v3(pts_now[0], y_bev_in), _v3(pts_now[0], y_brick), ni, lo_curb_step, mid_curb)
			b.tri("gach_do_loi_di", [_v3(ms_int, y_brick), _v3(prev[0], y_brick), _v3(pts_now[0], y_brick)], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [col_brick_edge, col_brick_edge, col_brick_edge])
			prev = pts_now


## Lối đi gạch lục giác xám-nâu tự chèn tuyến hở khu Tây: 5 đỉnh WALK_OPEN_PTS bắt đầu từ điểm cụt Bắc (-35.20, -30.50),
## Central T branch (Z = -7.00, width 1.28 m).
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
	var lo_curb := Color(0.76, 0.72, 0.54)
	var lo_curb_step := Color(0.74, 0.70, 0.52)
	var mid_curb := Color(0.90, 0.87, 0.78)
	var hi_curb := Color(0.98, 0.96, 0.90)
	var col_brick_center := Color(0.96, 0.94, 0.91)
	var col_brick_edge := Color(0.74, 0.70, 0.65)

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
	var tj_n_idx := -1
	var tj_s_idx := -1

	# Đoạn trung tâm [1 .. last_i - 1]: mặt gạch lục giác tự chèn & 2 hàng bó vỉa vát 4 mặt liên tục phía ngoài
	for i in range(1, last_i - 1):
		var j := i + 1
		var len_check := v_out_ext[i].distance_squared_to(v_out_ext[j]) + v_in_ext[i].distance_squared_to(v_in_ext[j])
		if len_check < 1e-8:
			continue

		var s0: Dictionary = samples[i]
		var s1: Dictionary = samples[j]
		var p0_pos: Vector2 = s0["pos"]
		var p1_pos: Vector2 = s1["pos"]

		var br0: String = str(s0.get("in_branch", ""))
		var br1: String = str(s1.get("in_branch", ""))
		var skip_inner_curb := (br0 != "" and br0 == br1)

		if br0 != "tj" and br1 == "tj":
			tj_n_idx = j
		if br0 == "tj" and br1 != "tj":
			tj_s_idx = i

		var nw_out := _seg_out_normal(v_out_ext[i], v_out_ext[j], Vector3.FORWARD)
		var nw_out_in := -_seg_out_normal(v_out_int[i], v_out_int[j], nw_out)
		var nw_in_in := _seg_out_normal(v_in_int[i], v_in_int[j], nw_out)
		var nw_in_out := -_seg_out_normal(v_in_ext[i], v_in_ext[j], nw_out)

		# 1. Mặt lòng đường gạch lục giác tự chèn tách đôi qua tim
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

		# 2. Bó vỉa phía ngoài liên tục vát 4 mặt (không còn khoảng hở Cửa 2)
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

		# Inner curb stays continuous except at the actual central T.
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

	# 4A. Đoạn đầu cụt phía Bắc P0 [0 -> 1] ((-35.20, -30.50)): ngưỡng bê-tông hạ mượt xuống y = 0.030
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

	# 4B. Đoạn cuối [last_i - 1 -> last_i] (Z: 3.735 -> 3.485): bản dốc ngưỡng bê tông hạ mượt xuống sân bê tông (y = 0.030)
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

	# Central T; no secondary paved spur in the P15 field view.
	var pts: Array[Vector2] = wp["pts"]
	var p0: Vector2 = pts[0]
	var p1: Vector2 = pts[1]
	var d0 := (p1 - p0).normalized()
	if absf(d0.y) >= 0.01:
		var tj_start := p0 + d0 * ((CENTRAL_BRANCH_Z - p0.y) / d0.y)
		var tj_end := Vector2(CENTRAL_BRANCH_X_EAST, CENTRAL_BRANCH_Z)
		_build_west_side_branch(b, b_curb, wp, v_in_ext, v_in_bev_out, v_in_bev_in, v_in_int, tj_n_idx, tj_s_idx, tj_start, tj_end, CENTRAL_BRANCH_WIDTH, cw)


## Hộp thành Đông Sân thể dục cắt mặt +X từ y_east_bot lên y_top và chia má bên 2 nhịp qua Mốc 1 khớp dốc S-ease.
func _paint_volleyball_lines(b: Builder, key: String, center: Vector2, court_w: float, court_l: float, attack_off: float, lw: float, y_line: float, end_semi_r: float = 0.0) -> void:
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
	if end_semi_r > 0.20:
		_paint_arc_xz(b, key, Vector2(center.x, z0 + lw), end_semi_r, lw, 0.0, PI, 14, y_line)
		_paint_arc_xz(b, key, Vector2(center.x, z1 - lw), end_semi_r, lw, PI, TAU, 14, y_line)


## Sân thể dục chữ L khu Tây:
## - Cánh Đông-Bắc: X in [-66.20 .. -46.40], Z in [-29.30 .. -9.20]; Đế Nam: X in [-80.00 .. -46.40], Z in [-9.20 .. +14.70].
## - Bệ bê-tông 6 cạnh; cạnh lõm Tây-Bắc không có gờ nhô (0% bản dốc bê-tông Nam/Đông), bê-tông xám sẫm rêu cũ y = 0.0 -> y_curb.
## - Nền viền tự do bê-tông xám trần + 3 mặt sân (+0.003 u, 0% Z-fighting):
##   * Western volleyball court over two blue pickleball paint blocks; bare concrete gap.
##   * Bóng Rổ Đông-Nam ([-62.3..-50.8]×[-5.8..+11.4]) bê-tông xám, chỉ còn biên cũ và một cung mờ gần trụ
##   * Bóng Chuyền Bắc (-56.55, -18.15) bê-tông xám trần 0% sơn xanh + vạch trắng 0.05 m & bán nguyệt U13.
func _build_sports_court(b: Builder, b_curb: Builder, _wp: Dictionary) -> void:
	var x_arm_w := -66.20
	var x_base_w := -80.00
	var x1 := X_COURT_EAST
	var z_arm_n := -29.30
	var z_step := -9.20
	var z1 := 14.70
	var cw := clampf(court_curb_width, 0.10, 0.50)
	var y_court := court_height
	var y_curb := y_court + 0.014

	var lo_court := Color(0.90, 0.90, 0.89)
	var hi_court := Color.WHITE
	var lo_vb_blue := Color(0.88, 0.91, 0.96)
	var lo_curb := Color(0.56, 0.56, 0.50)
	var hi_curb := Color(0.84, 0.83, 0.79)

	var x_ramp_top := x1 - cw
	var z_ramp_top := z1 - cw

	# 1. Biên bệ sân: 5 cạnh bó vỉa, mép lõm Tây-Bắc bằng mặt sân (bỏ hoàn toàn bản dốc Nam & dốc Đông)
	_slab_rect(b_curb, "bo_via_san_the_duc", x_arm_w, x1, z_arm_n, z_arm_n + cw, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_san_the_duc", x_arm_w, x_arm_w + cw, z_arm_n + cw, z_step + cw, 0.0, y_curb, lo_curb, hi_curb)
	# P09: the northwest notch has a bare concrete vertical edge, without a raised rim.
	_slab_rect(b, "be_tong_san_the_thao", x_base_w + cw, x_arm_w, z_step, z_step + cw, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b_curb, "bo_via_san_the_duc", x_base_w, x_base_w + cw, z_step, z_ramp_top, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_san_the_duc", x_base_w, x1, z_ramp_top, z1, 0.0, y_curb, lo_curb, hi_curb)
	_slab_rect(b_curb, "bo_via_san_the_duc", x_ramp_top, x1, z_arm_n + cw, z_ramp_top, 0.0, y_curb, lo_curb, hi_curb)

	# 2. Vùng biên tự do xung quanh cả 3 sân: 100% bê-tông xám trần be_tong_san_the_thao (y = y_court, 0% chồng mặt)
	var x_in_arm_w := x_arm_w + cw
	var x_in_base_w := x_base_w + cw
	var z_in_arm_n := z_arm_n + cw
	var z_in_step := z_step + cw
	var x_mid_aisle := -65.15

	# Cánh Đông-Bắc quanh Sân Bóng Chuyền Bắc [-62.30 .. -50.80] × [-26.65 .. -9.65]
	_slab_rect(b, "be_tong_san_the_thao", x_in_arm_w, x_ramp_top, z_in_arm_n, -26.65, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_in_arm_w, x_ramp_top, -9.65, z_in_step, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_in_arm_w, -62.30, -26.65, -9.65, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", -50.80, x_ramp_top, -26.65, -9.65, 0.0, y_court, lo_court, hi_court)

	# Nửa Tây Đế Nam quanh Sân Bóng Chuyền Tây [-77.00 .. -68.00] × [-6.10 .. +11.90] (18×9 m tâm (-72.50, +2.90))
	_slab_rect(b, "be_tong_san_the_thao", x_in_base_w, x_mid_aisle, z_in_step, -6.10, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_in_base_w, x_mid_aisle, 11.90, z_ramp_top, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_in_base_w, -77.00, -6.10, 11.90, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", -68.00, x_mid_aisle, -6.10, 11.90, 0.0, y_court, lo_court, hi_court)

	# Nửa Đông Đế Nam quanh Sân Bóng Rổ [-62.30 .. -50.80] × [-5.80 .. +11.40]
	_slab_rect(b, "be_tong_san_the_thao", x_mid_aisle, x_ramp_top, z_in_step, -5.80, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_mid_aisle, x_ramp_top, 11.40, z_ramp_top, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", x_mid_aisle, -62.30, -5.80, 11.40, 0.0, y_court, lo_court, hi_court)
	_slab_rect(b, "be_tong_san_the_thao", -50.80, x_ramp_top, -5.80, 11.40, 0.0, y_court, lo_court, hi_court)

	# 3. Ba tấm mặt sân rời nhau nâng +0.003 u trên y_court (0% Z-fighting) & vạch kẻ trắng 0.06 m nhô +0.006 m
	var y_slab := y_court + 0.003
	var y_line := y_slab + 0.006
	var lw := 0.06
	var wkey := "vach_son_trang_san_tay"

	# 3A. Sân Bóng Chuyền Bắc (Đông-Bắc, bê-tông xám trần 0% sơn xanh)
	_slab_rect(b, "be_tong_san_the_thao", -62.30, -50.80, -26.65, -9.65, 0.0, y_slab, lo_court, hi_court)
	_paint_volleyball_lines(b, wkey, Vector2(-56.55, -18.15), 9.00, 16.40, 3.00, lw, y_line, 1.60)

	# Owner's marked plan: two east-west blue pickleball zones, with exposed
	# concrete in between under the existing north-south volleyball court/net.
	# The paint alone extends east of the old blue area. Keep all support heights.
	_slab_rect(b, "be_tong_san_the_thao", -77.00, -68.00, -6.10, 11.90, 0.0, y_slab, lo_court, hi_court)
	for limits: Vector2 in [Vector2(-6.10, 0.20), Vector2(6.40, 12.30)]:
		var pb_x0 := -77.00
		var pb_x1 := -64.80
		var z0 := limits.x
		var z1p := limits.y
		var yp := y_line - 0.001
		var ink := Color(0.82, 0.82, 0.80)
		_paint_quad_xz(b, "san_bong_chuyen_xanh", pb_x0, pb_x1, z0, z1p, y_slab + 0.001, lo_vb_blue)
		_paint_quad_xz(b, wkey, pb_x0, pb_x1, z0, z0 + lw, yp, ink)
		_paint_quad_xz(b, wkey, pb_x0, pb_x1, z1p - lw, z1p, yp, ink)
		_paint_quad_xz(b, wkey, pb_x0, pb_x0 + lw, z0 + lw, z1p - lw, yp, ink)
		_paint_quad_xz(b, wkey, pb_x1 - lw, pb_x1, z0 + lw, z1p - lw, yp, ink)
	# Retain the large court. Do not fill the gap blue or add two speculative nets.
	_paint_volleyball_lines(b, wkey, Vector2(-72.50, 2.90), 9.00, 18.00, 3.00, lw, y_line, 0.0)

	# 3C. Sân Bóng Rổ Đông-Nam (bê-tông xám phong hóa 0% sơn cam)
	_slab_rect(b, "be_tong_san_the_thao", -62.30, -50.80, -5.80, 11.40, 0.0, y_slab, lo_court, hi_court)
	# The existing gray play area has mostly worn off. Keep its low-contrast
	# perimeter and one surviving arc in front of H1, not a regulation re-stripe.
	var bb_x0 := -61.55
	var bb_x1 := -51.55
	var bb_z0 := -5.10
	var bb_z1 := 10.70
	var worn := Color(0.55, 0.53, 0.48)
	_paint_quad_xz(b, wkey, bb_x0, bb_x1, bb_z0, bb_z0 + lw, y_line, worn)
	_paint_quad_xz(b, wkey, bb_x0, bb_x1, bb_z1 - lw, bb_z1, y_line, worn)
	_paint_quad_xz(b, wkey, bb_x0, bb_x0 + lw, bb_z0 + lw, bb_z1 - lw, y_line, worn)
	_paint_quad_xz(b, wkey, bb_x1 - lw, bb_x1, bb_z0 + lw, bb_z1 - lw, y_line, worn)
	_paint_arc_xz(b, wkey, Vector2(-53.54, bb_z1 - 2.20), 1.80, lw, PI, TAU, 16, y_line, worn)


## Mặt nền khu Tây liên tục (y = 0.009 m, 0% Z-fighting dưới sân 0.18 m & lối gạch 0.042+ m) dùng WEST_GROUND_BLEND_SHADER_CODE:
## hòa mượt Đường mòn xám chữ L đồng màu phẳng sạch + Đất đỏ bazan & lá khô 32 px/m + Cỏ xanh ô-liu + Bóng râm tán cây.
func _build_west_basalt_soil(b: Builder, _wp: Dictionary) -> void:
	var y_ground := 0.009
	var gkey := "nen_khu_tay_hoa_mep"
	var c_ground := Color.WHITE
	# Chia thành 3 dải phẳng không chồng lấn bao quanh khu Tây [-83.80 .. -6.85] × [-35.80 .. +35.70],
	# chừa sạch hoàn toàn vùng lòng nhà Tòa Trái [-15.80 .. -6.40] × [-26.40 .. +3.30].
	_paint_quad_xz(b, gkey, -83.80, -15.80, -35.80, 35.70, y_ground, c_ground)
	_paint_quad_xz(b, gkey, -15.80, -6.85, -35.80, -26.40, y_ground, c_ground)
	_paint_quad_xz(b, gkey, -15.80, -6.85, 3.30, 35.70, y_ground, c_ground)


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
		_mat_gach_loi_di_tay.set_shader_parameter("y0", Color.html("#3E3933"))
		_mat_gach_loi_di_tay.set_shader_parameter("y1", Color.html("#544D45"))
		_mat_gach_loi_di_tay.set_shader_parameter("y2", Color.html("#6B6258"))
		_mat_gach_loi_di_tay.set_shader_parameter("y3", Color.html("#80766A"))
		_mat_gach_loi_di_tay.set_shader_parameter("r0", Color.html("#3A3631"))
		_mat_gach_loi_di_tay.set_shader_parameter("r1", Color.html("#4F4942"))
		_mat_gach_loi_di_tay.set_shader_parameter("r2", Color.html("#645C53"))
		_mat_gach_loi_di_tay.set_shader_parameter("r3", Color.html("#786F65"))
		_mat_gach_loi_di_tay.set_shader_parameter("j0", Color.html("#2B2620"))
		_mat_gach_loi_di_tay.set_shader_parameter("j1", Color.html("#39322B"))
		_mat_gach_loi_di_tay.set_shader_parameter("j2", Color.html("#4A4238"))
		_mat_gach_loi_di_tay.set_shader_parameter("texel", 32.0)
		_mat_gach_loi_di_tay.set_shader_parameter("hex_pitch", 7.5)
		_mat_gach_loi_di_tay.set_shader_parameter("joint_width", 0.46)
		_mat_gach_loi_di_tay.set_shader_parameter("bevel_width", 0.95)
		_mat_gach_loi_di_tay.set_shader_parameter("rough", 0.90)
		_mat_gach_loi_di_tay.set_shader_parameter("spec", 0.08)
		_mat_gach_loi_di_tay.set_shader_parameter("bump", 0.56)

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
		var sh_curb_w := Shader.new()
		sh_curb_w.code = CURB_GROUNDED_SHADER_CODE
		_mat_curb_west = ShaderMaterial.new()
		_mat_curb_west.shader = sh_curb_w
		_mat_curb_west.set_shader_parameter("c0", Color.html("#4C4636"))
		_mat_curb_west.set_shader_parameter("c1", Color.html("#665D45"))
		_mat_curb_west.set_shader_parameter("c2", Color.html("#807452"))
		_mat_curb_west.set_shader_parameter("c3", Color.html("#96875E"))
		_mat_curb_west.set_shader_parameter("texel", 32.0)
		_mat_curb_west.set_shader_parameter("joint_step", 22.0)
		_mat_curb_west.set_shader_parameter("agg_strength", 0.036)
		_mat_curb_west.set_shader_parameter("rough", 0.92)
		_mat_curb_west.set_shader_parameter("spec", 0.08)
		_mat_curb_west.set_shader_parameter("bump", 0.18)
		_mat_curb_west.set_shader_parameter("foot_ao_height", 0.048)
		_mat_curb_west.set_shader_parameter("foot_ao_dark", 0.64)
		_mat_curb_west.set_shader_parameter("foot_stain_strength", 0.38)

	if _mat_curb_court == null:
		var sh_curb_c := Shader.new()
		sh_curb_c.code = CURB_GROUNDED_SHADER_CODE
		_mat_curb_court = ShaderMaterial.new()
		_mat_curb_court.shader = sh_curb_c
		_mat_curb_court.set_shader_parameter("c0", Color.html("#525049"))
		_mat_curb_court.set_shader_parameter("c1", Color.html("#6E6B62"))
		_mat_curb_court.set_shader_parameter("c2", Color.html("#8A867A"))
		_mat_curb_court.set_shader_parameter("c3", Color.html("#A39F92"))
		_mat_curb_court.set_shader_parameter("texel", 32.0)
		_mat_curb_court.set_shader_parameter("joint_step", 28.0)
		_mat_curb_court.set_shader_parameter("agg_strength", 0.032)
		_mat_curb_court.set_shader_parameter("rough", 0.92)
		_mat_curb_court.set_shader_parameter("spec", 0.08)
		_mat_curb_court.set_shader_parameter("bump", 0.18)
		_mat_curb_court.set_shader_parameter("foot_ao_height", 0.085)
		_mat_curb_court.set_shader_parameter("foot_ao_dark", 0.54)
		_mat_curb_court.set_shader_parameter("foot_stain_strength", 0.52)

	if _mat_be_tong_san == null:
		var sh_court := Shader.new()
		sh_court.code = BE_TONG_SAN_THE_THAO_SHADER_CODE
		_mat_be_tong_san = ShaderMaterial.new()
		_mat_be_tong_san.shader = sh_court
		_mat_be_tong_san.set_shader_parameter("c0", Color.html("#4E504B"))
		_mat_be_tong_san.set_shader_parameter("c1", Color.html("#63655F"))
		_mat_be_tong_san.set_shader_parameter("c2", Color.html("#787A73"))
		_mat_be_tong_san.set_shader_parameter("c3", Color.html("#8C8E86"))
		_mat_be_tong_san.set_shader_parameter("texel", 32.0)
		_mat_be_tong_san.set_shader_parameter("court_origin", Vector2(-62.30, -5.80))
		_mat_be_tong_san.set_shader_parameter("bay_size", Vector2(3.0, 3.0))
		_mat_be_tong_san.set_shader_parameter("rough", 0.95)
		_mat_be_tong_san.set_shader_parameter("spec", 0.04)
		_mat_be_tong_san.set_shader_parameter("bump", 0.20)
		_mat_be_tong_san.set_shader_parameter("dappled_strength", 0.24)
		_mat_be_tong_san.set_shader_parameter("edge_leaf_strength", 0.35)

	if _mat_nen_tay == null:
		var sh_west := Shader.new()
		sh_west.code = WEST_GROUND_BLEND_SHADER_CODE
		_mat_nen_tay = ShaderMaterial.new()
		_mat_nen_tay.shader = sh_west
		_mat_nen_tay.set_shader_parameter("t0", Color.html("#363532"))
		_mat_nen_tay.set_shader_parameter("t1", Color.html("#494743"))
		_mat_nen_tay.set_shader_parameter("t2", Color.html("#5C5954"))
		_mat_nen_tay.set_shader_parameter("t3", Color.html("#6E6B65"))
		_mat_nen_tay.set_shader_parameter("b0", Color.html("#2B2019"))
		_mat_nen_tay.set_shader_parameter("b1", Color.html("#3D2E25"))
		_mat_nen_tay.set_shader_parameter("b2", Color.html("#503D31"))
		_mat_nen_tay.set_shader_parameter("b3", Color.html("#634C3E"))
		_mat_nen_tay.set_shader_parameter("l0", Color.html("#382D21"))
		_mat_nen_tay.set_shader_parameter("l1", Color.html("#4B3C2C"))
		_mat_nen_tay.set_shader_parameter("l2", Color.html("#5E4B38"))
		_mat_nen_tay.set_shader_parameter("l3", Color.html("#705A43"))
		_mat_nen_tay.set_shader_parameter("g0", Color.html("#214334"))
		_mat_nen_tay.set_shader_parameter("g1", Color.html("#2C5939"))
		_mat_nen_tay.set_shader_parameter("g2", Color.html("#3E733C"))
		_mat_nen_tay.set_shader_parameter("g3", Color.html("#578E43"))
		_mat_nen_tay.set_shader_parameter("g4", Color.html("#77A650"))
		_mat_nen_tay.set_shader_parameter("o0", Color.html("#21301B"))
		_mat_nen_tay.set_shader_parameter("o1", Color.html("#2D4125"))
		_mat_nen_tay.set_shader_parameter("o2", Color.html("#3B5230"))
		_mat_nen_tay.set_shader_parameter("o3", Color.html("#49643B"))
		_mat_nen_tay.set_shader_parameter("texel", 32.0)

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
		_mat_dat_la_kho.set_shader_parameter("leaf_c0", Color(0.561, 0.404, 0.282))
		_mat_dat_la_kho.set_shader_parameter("leaf_c1", Color(0.812, 0.639, 0.478))
		_mat_dat_la_kho.set_shader_parameter("leaf_mix", 0.85)
		_mat_dat_la_kho.set_shader_parameter("leaf_density1", 0.72)
		_mat_dat_la_kho.set_shader_parameter("leaf_density2", 0.80)
		_mat_dat_la_kho.set_shader_parameter("texel", 32.0)
		_mat_dat_la_kho.set_shader_parameter("rough", 0.92)
		_mat_dat_la_kho.set_shader_parameter("spec", 0.08)
		_mat_dat_la_kho.set_shader_parameter("bump", 0.30)

	if _mat_dat_bazan == null:
		var sh_bazan := Shader.new()
		sh_bazan.code = DAT_LA_KHO_SHADER_CODE
		_mat_dat_bazan = ShaderMaterial.new()
		_mat_dat_bazan.shader = sh_bazan
		_mat_dat_bazan.set_shader_parameter("c0", Color.html("#2B2019"))
		_mat_dat_bazan.set_shader_parameter("c1", Color.html("#3D2E25"))
		_mat_dat_bazan.set_shader_parameter("c2", Color.html("#503D31"))
		_mat_dat_bazan.set_shader_parameter("c3", Color.html("#634C3E"))
		_mat_dat_bazan.set_shader_parameter("leaf_c0", Color.html("#382D21"))
		_mat_dat_bazan.set_shader_parameter("leaf_c1", Color.html("#5E4B38"))
		_mat_dat_bazan.set_shader_parameter("leaf_mix", 0.24)
		_mat_dat_bazan.set_shader_parameter("leaf_density1", 0.22)
		_mat_dat_bazan.set_shader_parameter("leaf_density2", 0.32)
		_mat_dat_bazan.set_shader_parameter("texel", 32.0)
		_mat_dat_bazan.set_shader_parameter("rough", 0.98)
		_mat_dat_bazan.set_shader_parameter("spec", 0.02)
		_mat_dat_bazan.set_shader_parameter("bump", 0.34)

	if _mat_tham_la_kho == null:
		var sh_leaf := Shader.new()
		sh_leaf.code = DAT_LA_KHO_SHADER_CODE
		_mat_tham_la_kho = ShaderMaterial.new()
		_mat_tham_la_kho.shader = sh_leaf
		_mat_tham_la_kho.set_shader_parameter("c0", Color.html("#382D21"))
		_mat_tham_la_kho.set_shader_parameter("c1", Color.html("#4B3C2C"))
		_mat_tham_la_kho.set_shader_parameter("c2", Color.html("#5E4B38"))
		_mat_tham_la_kho.set_shader_parameter("c3", Color.html("#705A43"))
		_mat_tham_la_kho.set_shader_parameter("leaf_c0", Color.html("#382D21"))
		_mat_tham_la_kho.set_shader_parameter("leaf_c1", Color.html("#705A43"))
		_mat_tham_la_kho.set_shader_parameter("leaf_mix", 0.80)
		_mat_tham_la_kho.set_shader_parameter("leaf_density1", 0.88)
		_mat_tham_la_kho.set_shader_parameter("leaf_density2", 0.94)
		_mat_tham_la_kho.set_shader_parameter("texel", 32.0)
		_mat_tham_la_kho.set_shader_parameter("rough", 0.96)
		_mat_tham_la_kho.set_shader_parameter("spec", 0.02)
		_mat_tham_la_kho.set_shader_parameter("bump", 0.38)

	if _mat_co_o_liu_tay == null:
		_mat_co_o_liu_tay = Palette._smat(0, ["#21301B", "#2D4125", "#3B5230", "#49643B"], {"rough": 0.95, "spec": 0.03, "bump": 0.26})

	if _mat_vb_xanh == null:
		_mat_vb_xanh = Palette._smat(11, ["#10325C", "#18457A", "#235B99", "#3173B5"], {"rough": 0.88, "spec": 0.04, "bump": 0.04})

	if _mat_vb_xanh_sang == null:
		_mat_vb_xanh_sang = Palette._smat(11, ["#10325C", "#18457A", "#235B99", "#3173B5"], {"rough": 0.88, "spec": 0.04, "bump": 0.04})

	if _mat_san_bong_ro_cam == null:
		_mat_san_bong_ro_cam = _mat_be_tong_san

	if _mat_vach_trang == null:
		_mat_vach_trang = Palette._smat(11, ["#C8C8C0", "#D8D8D0", "#E8E8E0", "#F6F6F0"], {"rough": 0.78, "spec": 0.06, "bump": 0.01})

	if _mat_vach_trang_tay == null:
		_mat_vach_trang_tay = Palette._smat(11, ["#E6E6E0", "#EDEDE7", "#F4F4EE", "#FAFAFA"], {"rough": 0.75, "spec": 0.05, "bump": 0.01})

	if _mat_thep_fallback == null:
		_mat_thep_fallback = Palette._smat(11, ["#3d434d", "#565e6b", "#737d8c", "#949fad"], {"rough": 0.45, "spec": 0.52, "bump": 0.05})

	mats["gach_do_san"] = _mat_gach_do_san
	mats["gach_via_he_nam"] = _mat_gach_via_he_nam
	mats["gach_do_loi_di"] = _mat_gach_loi_di_tay
	mats["tam_dan_muong"] = _mat_tam_dan_muong
	mats["thanh_muong_be_tong"] = _mat_thanh_muong
	mats["hoc_muong_toi"] = _mat_hoc_muong_toi
	mats["bo_via_loi_di_tay"] = _mat_curb_west
	mats["bo_via_san_the_duc"] = _mat_curb_court
	mats["be_tong_san_the_thao"] = _mat_be_tong_san
	mats["xi_mang_duong_noi_bo"] = _mat_xi_mang_duong
	mats["dat_la_kho_vuon"] = _mat_dat_la_kho
	mats["dat_bazan_tay"] = _mat_dat_bazan
	# Dry, lighter red-brown earth in the east-wing shade uses a local palette:
	# the dark volcanic soil in the sports grounds remains a separate resource.
	if _mat_dat_hong_u == null:
		_mat_dat_hong_u = _mat_dat_bazan.duplicate() as ShaderMaterial
		_mat_dat_hong_u.set_shader_parameter("c0", Color.html("#9F6937"))
		_mat_dat_hong_u.set_shader_parameter("c1", Color.html("#AF7943"))
		_mat_dat_hong_u.set_shader_parameter("c2", Color.html("#BE8951"))
		_mat_dat_hong_u.set_shader_parameter("c3", Color.html("#CC9960"))
		_mat_dat_hong_u.set_shader_parameter("leaf_mix", 0.0)
	mats["dat_hong_u"] = _mat_dat_hong_u
	mats["tham_la_kho_tay"] = _mat_tham_la_kho
	mats["co_o_liu_tay"] = _mat_co_o_liu_tay
	mats["nen_khu_tay_hoa_mep"] = _mat_nen_tay
	mats["san_bong_chuyen_xanh"] = _mat_vb_xanh
	mats["san_bong_chuyen_xanh_sang"] = _mat_vb_xanh_sang
	mats["san_bong_ro_cam"] = _mat_be_tong_san
	mats["san_the_thao_xanh"] = _mat_be_tong_san
	mats["vien_trang_san"] = mats.get("vien_trang_san", _mat_vach_trang)
	mats["vach_son_trang_san"] = _mat_vach_trang
	mats["vach_son_trang_san_tay"] = _mat_vach_trang_tay

	mats["nhua_duong"] = mats.get("nhua_duong", _mat_hoc_muong_toi)
	mats["khung_thep_xam"] = mats.get("khung_thep_xam", _mat_thep_fallback)
	mats["xi_mang_xam"] = mats.get("xi_mang_xam", _mat_be_tong_san)
	mats["bo_via_da"] = mats.get("bo_via_da", _mat_thanh_muong)



# Height only: query the rendered outdoor terrain, never a building, tree or prop.
# Ground mesh children are identity transforms in _gen. A rebuild invalidates the BVH.
var _west_contact_mesh: TriangleMesh

func sample_west_surface_y(world_xz: Vector2) -> float:
	if not is_instance_valid(_gen):
		return NAN
	if _west_contact_mesh == null:
		var faces := PackedVector3Array()
		for node_name: String in ["MatSanDuong", "BoViaDa"]:
			var mi := _gen.get_node_or_null(NodePath(node_name)) as MeshInstance3D
			if mi == null or mi.mesh == null:
				return NAN
			for surface in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(surface)
				if mat == _mat_vach_trang_tay or mat == _mat_vach_trang or mat == _mat_vb_xanh:
					continue # Paint is raised for rendering only; it is not a physical step.
				var arrays := mi.mesh.surface_get_arrays(surface)
				var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
				if arrays[Mesh.ARRAY_INDEX] == null or arrays[Mesh.ARRAY_INDEX].is_empty():
					faces.append_array(vertices)
				else:
					for index: int in arrays[Mesh.ARRAY_INDEX]:
						faces.append(vertices[index])
		var tree := TriangleMesh.new()
		if faces.is_empty() or not tree.create_from_faces(faces):
			return NAN
		_west_contact_mesh = tree
	var from := Vector3(world_xz.x, _gen.global_position.y + 4.0, world_xz.y)
	var hit := _west_contact_mesh.intersect_segment(_gen.to_local(from), _gen.to_local(from + Vector3.DOWN * 8.0))
	if hit.is_empty():
		return NAN
	var local_hit: Vector3 = hit["position"]
	return _gen.to_global(local_hit).y

func _build(root: Node3D) -> void:
	_west_contact_mesh = null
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
	_build_west_basalt_soil(b_flat, wp)

	# P12: fixed rebound wall at the far end of the north practice court, not a
	# fence or a walkable platform. Extents are visual estimates from the field image.
	var wall := Builder.new()
	wall.mats = {"rebound_concrete": mats["xi_mang_xam"]}
	var wall_span := 16.40 * 0.5
	var wall_height := wall_span * 0.28
	var wall_center := Vector2(-58.30, -28.55)
	_slab_rect(wall, "rebound_concrete", wall_center.x - wall_span * 0.5, wall_center.x + wall_span * 0.5,
		wall_center.y - 0.09, wall_center.y + 0.09, court_height, court_height + wall_height,
		Color(0.38, 0.39, 0.38), Color(0.56, 0.57, 0.55))
	root.add_child(wall.commit("TuongTapBong", true))

	if not b_flat.tools.is_empty():
		root.add_child(b_flat.commit("MatSanDuong", false))
	if not b_curb.tools.is_empty():
		root.add_child(b_curb.commit("BoViaDa", true))
