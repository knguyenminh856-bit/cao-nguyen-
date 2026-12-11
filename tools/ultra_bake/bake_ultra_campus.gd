extends SceneTree
## Cloud AOT Baker cho Trường Cao Nguyên (chạy 100% trên GitHub Actions Linux OpenGL3 / Xvfb).
## Thực hiện 4 bước:
##   1. Nướng 15+ texture pattern 256x256 RGBA8 Nearest (pat_00..pat_14 + biến thể course/concrete/ext)
##      và texture mặt đất khu Tây (west_ground_albedo.png + .res) bằng chính GLSL float32 qua SubViewport.
##   2. Nướng 5 lưới cao độ O(1) (PackedFloat32Array) vào 3 node ultra_height_proxy.gd + proxy va chạm bàn ghế chữ L.
##   3. Khử trùng lặp vật liệu & atlas lá, nướng sẵn UV = face_uv(opos, onrm), gộp lưới không gian 4x2 (8 ô)
##      theo HLOD 2 tầng (Chunk_Macro / Chunk_Ground / Chunk_Detail 42m / Chunk_Micro 26m) + MultiMeshInstance3D.
##   4. Đóng gói nhị phân nén Zstd: res://build_baked/truong_cao_nguyen_ultra.scn.

const CAMPUS_SCENE_PATH := "res://maps/truong_cao_nguyen/truong_cao_nguyen.tscn"
const CHAR_SCENE_PATH := "res://characters/nguoi_test_1m7/nguoi_test_1m7.tscn"
const BAKED_DIR := "res://build_baked"
const OUT_SCN_PATH := "res://build_baked/truong_cao_nguyen_ultra.scn"

const BAKED_SURFACE_SHADER_PATH := "res://tools/ultra_bake/baked_surface.gdshader"
const BAKED_WEST_SHADER_PATH := "res://tools/ultra_bake/baked_west_ground.gdshader"
const HEIGHT_PROXY_SCRIPT_PATH := "res://tools/ultra_bake/ultra_height_proxy.gd"

const GRID_MIN_X := -96.0
const GRID_MAX_X := 96.0
const GRID_MIN_Z := -46.0
const GRID_MAX_Z := 50.0
const GRID_COLS := 4
const GRID_ROWS := 2
const CELL_W := (GRID_MAX_X - GRID_MIN_X) / float(GRID_COLS) # 48.0m
const CELL_H := (GRID_MAX_Z - GRID_MIN_Z) / float(GRID_ROWS) # 48.0m

const WEST_MIN := Vector2(-83.80, -35.80)
const WEST_SIZE := Vector2(76.95, 71.50)
const WEST_TEX_W := 1920
const WEST_TEX_H := 1784

const PAT_BAKE_CANVAS_SHADER := """
shader_type canvas_item;
render_mode unshaded;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform int family = 0; // 0: surface.gdshader (0..14), 1: CONCRETE_SHADER_CODE, 2: EXT_SURF (11,22..25)
uniform int pattern = 0;
uniform float course = 7.0;
uniform float joint_step = -1.0;
uniform float agg_strength = 0.028;
uniform float bump = 1.0;
uniform vec2 tile_px = vec2(256.0, 256.0);

vec2 eval_surf_pat(vec2 t) {
	if (pattern == 0) {
		float n = vnoise(t * 0.09) * 0.5 + vnoise(t * 0.31 + 5.0) * 0.25 + hash12(t) * 0.25;
		float stain = smoothstep(0.7, 0.8, vnoise(t * vec2(0.05, 0.11) + 11.0));
		return vec2(0.66 + (n - 0.5) * 0.42 - stain * 0.32, n * 0.35);
	}
	if (pattern == 1) {
		float row = floor(t.y / course);
		float ly = t.y - row * course;
		float w = course + 1.0 + floor(hash12(vec2(row, 3.0)) * course);
		float sx = t.x + hash12(vec2(row, 9.0)) * 40.0;
		float col = floor(sx / w);
		float lx = sx - col * w;
		if (ly < 1.0 || lx < 1.0) return vec2(0.04, 0.0);
		vec2 id = vec2(col, row);
		float v = 0.36 + hash12(id) * 0.3 + (hash12(t) - 0.5) * 0.14;
		if (ly < 2.0 || lx < 2.0) v += 0.2;
		if (ly > course - 2.0 || lx > w - 2.0) v -= 0.14;
		float e = min(min(ly, course - ly), min(lx, w - lx));
		return vec2(v, clamp(e / 2.5, 0.0, 1.0));
	}
	if (pattern == 2) {
		float row = floor(t.y / 6.0);
		float ly = t.y - row * 6.0;
		float sx = t.x + mod(row, 2.0) * 2.0;
		float col = floor(sx / 5.0);
		float lx = sx - col * 5.0;
		float prof = 1.0 - abs(lx - 2.0) / 2.5;
		float v = 0.28 + prof * 0.52 + (hash12(vec2(col, row)) - 0.5) * 0.2;
		if (ly > 4.0) v -= 0.32;
		if (ly < 1.0) v += 0.08;
		return vec2(v, prof * (ly > 4.0 ? 0.25 : 1.0));
	}
	if (pattern == 3) {
		float row = floor(t.y / 5.0);
		float ly = t.y - row * 5.0;
		float w = 7.0 + floor(hash12(vec2(row, 4.0)) * 4.0);
		float sx = t.x + hash12(vec2(row, 7.0)) * 30.0;
		float col = floor(sx / w);
		float lx = sx - col * w;
		if (ly > 3.0 || lx < 1.0) return vec2(0.04, 0.0);
		float v = 0.34 + hash12(vec2(col, row)) * 0.36 + (hash12(t) - 0.5) * 0.1;
		if (ly < 1.0) v += 0.2;
		return vec2(v, 1.0 - ly * 0.18);
	}
	if (pattern == 4) {
		float row = floor(t.y / 8.0);
		float ly = t.y - row * 8.0;
		float streak = hash12(vec2(t.x, floor((t.y + hash12(vec2(t.x, row)) * 4.0) / 3.0)));
		float v = 0.45 + (streak - 0.5) * 0.5 + (vnoise(t * 0.07) - 0.5) * 0.3 + (1.0 - ly / 7.0) * 0.15;
		if (ly > 6.0) v -= 0.35;
		return vec2(v, 1.0 - ly / 8.0 * 0.8 + streak * 0.2);
	}
	if (pattern == 5) {
		float row = floor(t.y / 6.0);
		float ly = t.y - row * 6.0;
		float len = 28.0 + floor(hash12(vec2(row, 2.0)) * 20.0);
		float sx = t.x + hash12(vec2(row, 5.0)) * 60.0;
		float col = floor(sx / len);
		float lx = sx - col * len;
		if (ly < 1.0 || lx < 1.0) return vec2(0.04, 0.0);
		float grain = sin(sx * 0.25 + ly * 1.7 + hash12(vec2(col, row)) * 20.0) * 0.5 + 0.5;
		float v = 0.4 + hash12(vec2(col, row)) * 0.2 + grain * 0.18 + (hash12(t) - 0.5) * 0.08;
		if (ly < 2.0) v += 0.1;
		if (ly > 4.0) v -= 0.08;
		if ((abs(lx - 2.0) < 0.5 || abs(lx - (len - 2.0)) < 0.5) && abs(ly - 3.0) < 0.5) v = 0.02;
		return vec2(v, 0.7 + grain * 0.3);
	}
	if (pattern == 6) {
		float g = vnoise(vec2(t.x * 0.08, t.y * 0.7));
		return vec2(0.3 + g * 0.45 + (hash12(t) - 0.5) * 0.12, g);
	}
	if (pattern == 7) {
		float ridge = vnoise(vec2(t.x * 0.45, t.y * 0.07));
		float v = 0.2 + ridge * 0.65 + (hash12(t) - 0.5) * 0.12;
		if (ridge < 0.28) v = 0.04;
		return vec2(v, ridge);
	}
	if (pattern == 8) {
		vec2 c = t / 7.0;
		vec2 ci = floor(c);
		vec2 cf = fract(c);
		float f1 = 8.0;
		float f2 = 8.0;
		vec2 best = vec2(0.0);
		vec2 boff = vec2(0.0);
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = vec2(float(i), float(j));
				vec2 r = g + hash22(ci + g) * 0.8 + 0.1 - cf;
				float d = dot(r, r);
				if (d < f1) { f2 = f1; f1 = d; best = ci + g; boff = r; } else if (d < f2) { f2 = d; }
			}
		}
		float edge = (sqrt(f2) - sqrt(f1)) * 7.0;
		if (edge < 1.1) return vec2(0.04, 0.0);
		float v = 0.34 + hash12(best) * 0.34 + clamp(dot(boff, vec2(0.7)), -1.0, 1.0) * 0.22;
		return vec2(v, clamp(edge / 3.0, 0.0, 1.0));
	}
	if (pattern == 9) {
		float band = step(0.5, fract(t.x / 6.0)) * 0.12;
		return vec2(0.45 + band + (hash12(floor(t / 2.0)) - 0.5) * 0.15, 0.5);
	}
	if (pattern == 11) {
		float brush = vnoise(t * vec2(0.05, 0.18));
		float micro = hash12(t) - 0.5;
		return vec2(0.64 + (brush - 0.5) * 0.10 + micro * 0.04, brush * 0.06);
	}
	if (pattern == 12) {
		float wave = sin(t.x * 1.0471975) * 0.5 + 0.5;
		float crest = pow(wave, 1.35);
		float sheet = (hash12(vec2(floor(t.x / 32.0), 1.0)) - 0.5) * 0.04;
		return vec2(0.24 + crest * 0.54 + sheet + (hash12(t) - 0.5) * 0.03, wave);
	}
	if (pattern == 13) {
		float ch = max(course, 4.0);
		float row = floor(t.y / ch);
		float ly = t.y - row * ch;
		float w = 8.0 + floor(hash12(vec2(row, 3.0)) * 5.0);
		float sx = t.x + hash12(vec2(row, 9.0)) * 37.0;
		float col = floor(sx / w);
		float lx = sx - col * w;
		if (ly < 1.0 || lx < 1.0) return vec2(0.76, 0.0);
		vec2 id = vec2(col, row);
		float v = 0.28 + hash12(id) * 0.46 + (hash12(t) - 0.5) * 0.06;
		if (ly < 2.0) v += 0.10;
		if (ly > ch - 1.5) v -= 0.10;
		float e = min(min(ly, ch - ly), min(lx, w - lx));
		return vec2(v, clamp(e / 1.5, 0.25, 1.0));
	}
	if (pattern == 14) {
		if (course >= 4.0) {
			vec2 cell = floor(t / course);
			vec2 lc = t - cell * course;
			if (lc.x < 1.25 || lc.y < 1.25) return vec2(0.42, 0.20);
			float tile_var = (hash12(cell) - 0.5) * 0.06;
			float soft = (vnoise(t * 0.10) - 0.5) * 0.06;
			float grain = (hash12(t) - 0.5) * 0.03;
			return vec2(0.66 + tile_var + soft + grain, 0.85);
		}
		float soft = (vnoise(t * 0.12) - 0.5) * 0.08;
		float fleck = (hash12(t) - 0.5) * 0.06;
		return vec2(0.66 + soft + fleck, 0.85);
	}
	float n = vnoise(t * 0.2);
	return vec2(0.45 + (hash12(t) - 0.5) * 0.18 + (n - 0.5) * 0.3, n);
}

vec2 eval_concrete_pat(vec2 t) {
	float step_px = (joint_step >= 0.0) ? joint_step : course;
	vec2 cell = vec2(0.0);
	float lip = 0.0;
	float chip = 0.0;
	if (step_px >= 4.0) {
		cell = floor(t / step_px);
		vec2 lc = t - cell * step_px;
		if (min(lc.x, lc.y) < 0.5) {
			float j_var = vnoise(t * 0.12 + vec2(5.7, 2.3));
			return vec2(0.06, 0.10 + j_var * 0.08);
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
	float pebble = (vnoise(t * 0.52) - 0.5) * 2.0;
	float sand_step = floor(hash12(t + vec2(17.3, 29.1)) * 3.0) - 1.0;
	float agg_eff = agg_strength * clamp(bump / 0.14, 0.35, 1.20);
	float v = clamp(0.53 + slab_var + cloud + med_patch + lip + chip + (pebble * 0.62 + sand_step * 0.38) * agg_eff * 0.65, 0.18, 0.98);
	float h = clamp(0.86 + lip * 0.8 + chip * 1.5 + pebble * 0.05 + sand_step * 0.03, 0.20, 1.0);
	return vec2(v, h);
}

vec2 eval_ext_pat(vec2 t) {
	if (pattern == 22) {
		float ch = max(course, 3.0);
		float row = floor(t.y / ch);
		float ly = t.y - row * ch;
		float bw = 10.0;
		float sx = t.x + mod(row, 2.0) * (bw * 0.5);
		float col_i = floor(sx / bw);
		float lx = sx - col_i * bw;
		if (ly < 1.0 || lx < 1.0) return vec2(0.92, 0.0);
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
			if (lc.x < 1.0 || lc.y < 1.0) return vec2(0.10, 0.25);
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
	return vec2(clamp(0.58 + (cloud11 - 0.5) * 0.22 + grain11 * 0.06, 0.18, 0.96), 0.85 + cloud11 * 0.06);
}

vec2 eval_any(vec2 t) {
	vec2 tw = mod(t, tile_px);
	if (family == 1) return eval_concrete_pat(tw);
	if (family == 2) return eval_ext_pat(tw);
	return eval_surf_pat(tw);
}

void fragment() {
	float half_u = UV.x * 2.0;
	bool is_alpha_half = half_u >= 1.0;
	vec2 local_uv = vec2(is_alpha_half ? (half_u - 1.0) : half_u, UV.y);
	vec2 t = floor(clamp(local_uv, vec2(0.0), vec2(0.999999)) * tile_px);
	if (is_alpha_half) {
		float m = clamp(vnoise(t * 0.06 + 3.0) * 0.7 + hash12(t) * 0.3, 0.0, 1.0);
		COLOR = vec4(m, m, m, 1.0);
	} else {
		vec2 p = eval_any(t);
		vec2 px = eval_any(t + vec2(1.0, 0.0));
		vec2 py = eval_any(t + vec2(0.0, 1.0));
		float dhx = px.y - p.y;
		float dhy = py.y - p.y;
		if (family == 1) {
			vec2 mx = eval_any(t - vec2(1.0, 0.0));
			vec2 my = eval_any(t - vec2(0.0, 1.0));
			dhx = (px.y - mx.y) * 0.5;
			dhy = (py.y - my.y) * 0.5;
		}
		COLOR = vec4(
			clamp(p.x, 0.0, 1.0),
			clamp(dhx * 0.5 + 0.5, 0.0, 1.0),
			clamp(dhy * 0.5 + 0.5, 0.0, 1.0),
			1.0
		);
	}
}
"""

const WEST_BAKE_CANVAS_SHADER := """
shader_type canvas_item;
render_mode unshaded;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 t0 = vec3(0.212, 0.208, 0.196);
uniform vec3 t1 = vec3(0.286, 0.278, 0.263);
uniform vec3 t2 = vec3(0.361, 0.349, 0.329);
uniform vec3 t3 = vec3(0.431, 0.420, 0.396);
uniform vec3 b0 = vec3(0.169, 0.125, 0.098);
uniform vec3 b1 = vec3(0.239, 0.180, 0.145);
uniform vec3 b2 = vec3(0.314, 0.239, 0.192);
uniform vec3 b3 = vec3(0.388, 0.298, 0.243);
uniform vec3 l0 = vec3(0.220, 0.176, 0.129);
uniform vec3 l1 = vec3(0.294, 0.235, 0.173);
uniform vec3 l2 = vec3(0.369, 0.294, 0.220);
uniform vec3 l3 = vec3(0.439, 0.353, 0.263);
uniform vec3 g0 = vec3(0.129, 0.263, 0.204);
uniform vec3 g1 = vec3(0.173, 0.349, 0.224);
uniform vec3 g2 = vec3(0.243, 0.451, 0.235);
uniform vec3 g3 = vec3(0.341, 0.557, 0.263);
uniform vec3 g4 = vec3(0.467, 0.651, 0.314);
uniform vec3 o0 = vec3(0.129, 0.188, 0.106);
uniform vec3 o1 = vec3(0.176, 0.255, 0.145);
uniform vec3 o2 = vec3(0.231, 0.322, 0.188);
uniform vec3 o3 = vec3(0.286, 0.392, 0.231);
uniform vec2 bounds_min = vec2(-83.80, -35.80);
uniform vec2 bounds_size = vec2(76.95, 71.50);
uniform float texel = 32.0;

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

vec3 lin_to_srgb(vec3 c) {
	vec3 cl = max(c, vec3(0.0));
	vec3 lo = cl * 12.92;
	vec3 hi = 1.055 * pow(cl, vec3(1.0 / 2.4)) - 0.055;
	return clamp(mix(lo, hi, step(vec3(0.0031308), cl)), 0.0, 1.0);
}

void fragment() {
	vec2 p = bounds_min + UV * bounds_size;
	vec2 px = floor(p * texel);
	vec2 tc = (px + 0.5) / texel;

	float dt_vert = sd_box(p, vec2(-70.30, 14.70), vec2(-62.20, 29.85));
	float dt_horiz = sd_box(p, vec2(-70.30, 23.90), vec2(-30.10, 29.85));
	float dt_south = sd_box(p, vec2(-33.20, 29.85), vec2(-30.10, 35.60));
	float dt_east = sd_box(p, vec2(-30.10, 23.90), vec2(-6.85, 25.40));
	float dist_trail = min(min(dt_vert, dt_horiz), min(dt_south, dt_east));

	float lock_ends = max(max(1.0 - smoothstep(14.70, 15.20, p.y), smoothstep(35.00, 35.50, p.y)), smoothstep(-7.40, -6.95, p.x));
	float t_jitter = (vnoise(tc * 1.35 + vec2(3.7, 9.1)) - 0.5) * 0.22 * (1.0 - lock_ends);
	float trail_w = 1.0 - smoothstep(-0.02, 0.38, dist_trail + t_jitter);

	float dc_arm = sd_box(p, vec2(-66.20, -29.30), vec2(-46.40, -9.20));
	float dc_base = sd_box(p, vec2(-80.00, -9.20), vec2(-46.40, 14.70));
	float dist_court = min(dc_arm, dc_base);

	float dw0 = sd_segment(p, vec2(-35.20, -30.50), vec2(-45.572, 14.50));
	float dw1 = sd_segment(p, vec2(-45.572, 14.50), vec2(-35.60, 21.15));
	float dw2 = sd_segment(p, vec2(-35.60, 21.15), vec2(-6.625, 21.15));
	float dw3 = sd_segment(p, vec2(-6.625, 21.15), vec2(-6.625, 3.485));
	float dw_tj = sd_segment(p, vec2(-40.62, -7.00), vec2(-16.93, -7.00)) + 0.185;
	float dist_walk = min(min(min(dw0, dw1), min(dw2, dw3)), dw_tj) - 0.825;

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

	float gn = vnoise(tc * 0.23) * 0.45 + vnoise(tc * 0.90 + 4.0) * 0.25;
	float blade = hash12(vec2(px.x, floor(px.y * 0.5)));
	float gv = gn + blade * 0.38 - 0.06;
	float gi = clamp(floor(gv * 5.0), 0.0, 4.0);
	vec3 terrain_grass = gi < 0.5 ? g0 : (gi < 1.5 ? g1 : (gi < 2.5 ? g2 : (gi < 3.5 ? g3 : g4)));

	float olive_var = clamp(0.48 + (vnoise(tc * 0.26 + 1.7) - 0.5) * 0.44 + (blade - 0.5) * 0.26, 0.0, 1.0);
	vec3 olive_grass = ramp4(olive_var, o0, o1, o2, o3);
	float olive_patch = mix(0.68, 0.96, smoothstep(0.28, 0.72, vnoise(tc * 0.11 + vec2(9.2, 3.4)))) * outer_blend;
	vec3 grass_col = mix(terrain_grass, olive_grass, olive_patch);

	float bd = hash12(px + vec2(17.0, 5.0)) - 0.5;
	float bdn = vnoise(tc * 2.2) - 0.5;
	float bv = clamp(0.46 + (vnoise(tc * 0.85 + vec2(4.1, 2.3)) - 0.5) * 0.30 + bd * 0.09 + bdn * 0.14, 0.0, 1.0);
	vec3 soil_col = ramp4(bv, b0, b1, b2, b3);

	float leaf_zone = smoothstep(0.30, 0.78, soil_w) * smoothstep(0.35, 1.45, dist_court);
	float leaf_cluster = smoothstep(0.34, 0.78, vnoise(tc * 0.48 + vec2(6.3, 1.8)) * 0.68 + vnoise(tc * 1.15 + vec2(2.4, 7.1)) * 0.32);
	float lv = clamp(0.46 + (vnoise(tc * 0.65 + vec2(9.1, 4.4)) - 0.5) * 0.36 + (hash12(px + vec2(9.1, 4.4)) - 0.5) * 0.12, 0.0, 1.0);
	vec3 leaf_c = ramp4(lv, l0, l1, l2, l3);
	soil_col = mix(soil_col, leaf_c, leaf_zone * leaf_cluster * 0.54);

	vec3 base_ground = mix(grass_col, soil_col, soil_w);

	float walk_ao = 1.0 - 0.28 * (1.0 - smoothstep(0.0, 0.22, dist_walk)) * (1.0 - trail_w);
	base_ground = mix(base_ground, b0 * 0.85, (1.0 - smoothstep(0.0, 0.16, dist_walk)) * 0.42 * (1.0 - trail_w));
	base_ground *= walk_ao;

	vec3 trail_flat = mix(t1, t2, 0.65);
	float t_grain = clamp((vnoise(tc * 0.42) - 0.5) * 0.008, -0.010, 0.010);
	vec3 trail_edge_col = mix(t0, trail_flat, smoothstep(0.15, 0.85, trail_w));
	vec3 trail_col = trail_edge_col * (1.0 + t_grain);

	vec3 col = mix(base_ground, trail_col, trail_w);

	float court_ao = 1.0 - 0.34 * (1.0 - smoothstep(0.0, 0.32, max(dist_court, 0.0))) * (1.0 - trail_w * 0.65);
	col *= court_ao;

	float z_west = 1.0 - smoothstep(-79.5, -75.0, p.x);
	float z_nw = (1.0 - smoothstep(-66.5, -63.0, p.x)) * (1.0 - smoothstep(-10.5, -7.5, p.y));
	float z_east = (1.0 - smoothstep(1.2, 4.2, abs(p.x - (-43.0)))) * (1.0 - smoothstep(13.5, 16.5, p.y));
	float z_sw = (1.0 - smoothstep(-58.0, -51.0, p.x)) * smoothstep(15.5, 18.5, p.y);
	float z_left_bldg = (1.0 - smoothstep(2.5, 7.5, abs(p.x - (-17.5)))) * (1.0 - smoothstep(4.0, 12.0, abs(p.y - 4.0)));
	float canopy_zone = clamp(max(max(z_west, z_nw), max(max(z_east, z_sw), z_left_bldg)) * outer_blend, 0.0, 1.0);
	float dap = smoothstep(0.36, 0.72, fbm(p * 0.25 + vec2(4.2, -2.7)));
	float dap_str = mix(0.24, 0.11, trail_w);
	col = mix(col, col * vec3(0.76, 0.81, 0.94), dap * canopy_zone * dap_str);

	COLOR = vec4(lin_to_srgb(col), 1.0);
}
"""

var _baked_surf_shader: Shader
var _baked_west_shader: Shader
var _proxy_script: Script

var _pat_tex_cache: Dictionary = {} # key -> { "tex": ImageTexture, "size": Vector2 }
var _west_ground_tex: ImageTexture
var _west_mat_shared: ShaderMaterial

var _dedup_textures: Dictionary = {} # hash -> ImageTexture
var _dedup_shaders: Dictionary = {} # code_md5 -> Shader
var _dedup_materials: Dictionary = {} # sig -> Material
var _mat_uv_mode: Dictionary = {} # Material -> String ("none", "face_uv", "face_uv_opos_y", "glass_xy")
var _mat_is_alpha: Dictionary = {} # Material -> bool
var _dedup_tex_idx: int = 0


func _init() -> void:
	_run_bake.call_deferred()


func _run_bake() -> void:
	var t0_usec := Time.get_ticks_usec()
	print("[ULTRA_BAKE] Starting Cloud AOT Bake for Truong Cao Nguyen...")

	var abs_baked := ProjectSettings.globalize_path(BAKED_DIR)
	DirAccess.make_dir_recursive_absolute(abs_baked)

	_baked_surf_shader = load(BAKED_SURFACE_SHADER_PATH) as Shader
	_baked_west_shader = load(BAKED_WEST_SHADER_PATH) as Shader
	_proxy_script = load(HEIGHT_PROXY_SCRIPT_PATH) as Script
	if _baked_surf_shader == null or _baked_west_shader == null or _proxy_script == null:
		push_error("[ULTRA_BAKE] Missing required shaders/scripts in tools/ultra_bake/!")
		quit(1)
		return

	# 0. Nạp scene gốc & chờ 16 frame cho toàn bộ @tool _rebuild() sinh xong 100% _gen
	var campus_packed := load(CAMPUS_SCENE_PATH) as PackedScene
	if campus_packed == null:
		push_error("[ULTRA_BAKE] Failed to load " + CAMPUS_SCENE_PATH)
		quit(1)
		return

	var campus := campus_packed.instantiate() as Node3D
	root.add_child(campus)
	for _f in range(16):
		await process_frame

	_force_complete_procedural_builds(campus)
	for _f2 in range(4):
		await process_frame

	var before_stats := _measure_tree_geometry(campus)
	print("[ULTRA_BAKE] Original scene ready: ", before_stats)

	# 1. Nướng 15 pattern cơ bản pat_00..pat_14 + texture mặt nền khu Tây
	var pat_bake_sh := Shader.new()
	pat_bake_sh.code = PAT_BAKE_CANVAS_SHADER
	for p_idx in range(15):
		var key: String = "surf_%02d_c70" % p_idx
		var save_path: String = "%s/pat_%02d.res" % [BAKED_DIR, p_idx]
		var entry: Dictionary = await _bake_pattern_texture(pat_bake_sh, 0, p_idx, 7.0, -1.0, 0.028, 1.0, Vector2i(256, 256), save_path)
		_pat_tex_cache[key] = entry

	_west_ground_tex = (await _bake_west_ground_texture()) as ImageTexture
	_west_mat_shared = ShaderMaterial.new()
	_west_mat_shared.shader = _baked_west_shader
	_west_mat_shared.set_shader_parameter("albedo_tex", _west_ground_tex)
	_west_mat_shared.set_shader_parameter("bounds_min", WEST_MIN)
	_west_mat_shared.set_shader_parameter("bounds_inv_size", Vector2(1.0 / WEST_SIZE.x, 1.0 / WEST_SIZE.y))
	_west_mat_shared.set_shader_parameter("texel", 32.0)
	_dedup_materials["__west_ground__"] = _west_mat_shared
	_mat_uv_mode[_west_mat_shared] = "none"
	_mat_is_alpha[_west_mat_shared] = false

	# 2. Tạo cây Ultra Root + Nướng 5 lưới cao độ O(1) + Giữ nhóm va chạm bàn ghế sân chữ L
	var ultra_root := Node3D.new()
	ultra_root.name = "TruongCaoNguyen"

	var cong_trinh_proxy := Node3D.new()
	cong_trinh_proxy.name = "CongTrinh"
	ultra_root.add_child(cong_trinh_proxy)

	_bake_height_proxies(campus, cong_trinh_proxy)
	_bake_furniture_proxies(campus, ultra_root)

	# 3. Thu thập, chuẩn hóa vật liệu (kèm nướng thêm các biến thể course thực tế),
	#    tính sẵn UV = face_uv(opos, onrm), và gộp vào lưới không gian 4x2 (8 Spatial Chunks)
	var static_meshes: Array[MeshInstance3D] = []
	var static_multimeshes: Array[MultiMeshInstance3D] = []
	var char_orig := campus.get_node_or_null("NguoiTest1m7") as Node3D

	for sec_raw in ["Terrain", "CongTrinh", "CayXanhTruong", "VatPhamNho"]:
		var section_name := String(sec_raw)
		var sec := campus.get_node_or_null(NodePath(section_name))
		if sec != null:
			_collect_render_nodes(sec, section_name, static_meshes, static_multimeshes)

	print("[ULTRA_BAKE] Harvested static MeshInstance3D=", static_meshes.size(), " MultiMeshInstance3D=", static_multimeshes.size())

	# Tiền nướng các biến thể pattern/course đặc thù xuất hiện trong scene (await SubViewport)
	await _prebake_scene_material_patterns(static_meshes, pat_bake_sh)

	var chunks_holder := Node3D.new()
	chunks_holder.name = "SpatialChunks"
	ultra_root.add_child(chunks_holder)

	_build_spatial_chunks(static_meshes, static_multimeshes, chunks_holder)

	# 4. Đính kèm nhân vật đi bộ 1.70m nguyên bản (PackedScene instance sạch)
	var char_packed := load(CHAR_SCENE_PATH) as PackedScene
	if char_packed != null:
		var char_inst := char_packed.instantiate() as Node3D
		char_inst.name = "NguoiTest1m7"
		if char_orig != null:
			char_inst.transform = char_orig.transform
			if char_orig.get("walk_mode") != null:
				char_inst.set("walk_mode", char_orig.get("walk_mode"))
			if char_orig.get("auto_enter_on_map") != null:
				char_inst.set("auto_enter_on_map", char_orig.get("auto_enter_on_map"))
		ultra_root.add_child(char_inst)

	# Gán owner đệ quy (trừ con nội bộ của sub-scene NguoiTest1m7 để giữ nguyên instancing sạch)
	_assign_owners_for_pack(ultra_root, ultra_root)

	var after_stats := _measure_tree_geometry(ultra_root)
	after_stats["nodes"] = _count_all_nodes(ultra_root)

	var packed_out := PackedScene.new()
	var pack_err := packed_out.pack(ultra_root)
	if pack_err != OK:
		push_error("[ULTRA_BAKE] PackedScene.pack failed with error " + str(pack_err))
		quit(1)
		return

	var save_err := ResourceSaver.save(packed_out, OUT_SCN_PATH, ResourceSaver.FLAG_COMPRESS)
	if save_err != OK:
		push_error("[ULTRA_BAKE] ResourceSaver.save failed with error " + str(save_err))
		quit(1)
		return

	var elapsed_ms := float(Time.get_ticks_usec() - t0_usec) / 1000.0
	print("BAKE_STATS nodes_before=%d nodes_after=%d surfaces_before=%d surfaces_after=%d verts_before=%d verts_after=%d unique_mats=%d bake_time_ms=%.1f" % [
		int(before_stats["nodes"]),
		int(after_stats["nodes"]),
		int(before_stats["surfaces"]),
		int(after_stats["surfaces"]),
		int(before_stats["verts"]),
		int(after_stats["verts"]),
		_dedup_materials.size(),
		elapsed_ms,
	])

	campus.queue_free()
	ultra_root.free()
	await process_frame
	quit(0)


func _force_complete_procedural_builds(node: Node) -> void:
	if node.has_method("ensure_loaded"):
		node.call("ensure_loaded")
	elif node.has_method("_rebuild") and node.get_node_or_null("_gen") == null:
		node.call("_rebuild")
	for c in node.get_children():
		_force_complete_procedural_builds(c)


func _count_all_nodes(node: Node) -> int:
	var total := 1
	for c in node.get_children():
		total += _count_all_nodes(c)
	return total


func _measure_tree_geometry(root_node: Node) -> Dictionary:
	var stack: Array[Node] = [root_node]
	var nodes := 0
	var mesh_nodes := 0
	var surfaces := 0
	var verts := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		nodes += 1
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.visible and mi.mesh != null:
				mesh_nodes += 1
				var sc := mi.mesh.get_surface_count()
				surfaces += sc
				for s in range(sc):
					var arr := mi.mesh.surface_get_arrays(s)
					if arr.size() > Mesh.ARRAY_VERTEX and arr[Mesh.ARRAY_VERTEX] is PackedVector3Array:
						verts += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		elif n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null:
				mesh_nodes += 1
				surfaces += mmi.multimesh.mesh.get_surface_count()
		for ch in n.get_children():
			stack.append(ch)
	return {
		"nodes": nodes,
		"mesh_nodes": mesh_nodes,
		"surfaces": surfaces,
		"verts": verts,
	}


func _bake_pattern_texture(
	sh: Shader,
	family: int,
	pattern: int,
	course: float,
	joint_step: float,
	agg_strength: float,
	bump_val: float,
	tile_size: Vector2i,
	save_path: String
) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(tile_size.x * 2, tile_size.y)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var rect := ColorRect.new()
	rect.position = Vector2.ZERO
	rect.size = Vector2(vp.size)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("family", family)
	mat.set_shader_parameter("pattern", pattern)
	mat.set_shader_parameter("course", course)
	mat.set_shader_parameter("joint_step", joint_step)
	mat.set_shader_parameter("agg_strength", agg_strength)
	mat.set_shader_parameter("bump", bump_val)
	mat.set_shader_parameter("tile_px", Vector2(tile_size))
	rect.material = mat
	vp.add_child(rect)
	root.add_child(vp)

	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var raw_img := vp.get_texture().get_image()
	vp.queue_free()

	var out_img := Image.create_empty(tile_size.x, tile_size.y, false, Image.FORMAT_RGBA8)
	if raw_img != null and raw_img.get_width() >= tile_size.x * 2 and raw_img.get_height() >= tile_size.y:
		for y in range(tile_size.y):
			for x in range(tile_size.x):
				var c_rgb := raw_img.get_pixel(x, y)
				var c_a := raw_img.get_pixel(x + tile_size.x, y)
				out_img.set_pixel(x, y, Color(c_rgb.r, c_rgb.g, c_rgb.b, c_a.r))
	else:
		out_img.fill(Color(0.55, 0.5, 0.5, 0.5))

	var tex := ImageTexture.create_from_image(out_img)
	var save_pat_err := ResourceSaver.save(tex, save_path, ResourceSaver.FLAG_COMPRESS)
	if save_pat_err != OK:
		push_error("[ULTRA_BAKE] Failed saving pattern texture " + save_path + " err=" + str(save_pat_err))
	var loaded_tex := ResourceLoader.load(save_path, "ImageTexture", ResourceLoader.CACHE_MODE_REPLACE) as ImageTexture
	if loaded_tex != null:
		tex = loaded_tex
	return {
		"tex": tex,
		"size": Vector2(tile_size),
	}


func _bake_west_ground_texture() -> ImageTexture:
	var vp := SubViewport.new()
	vp.size = Vector2i(WEST_TEX_W, WEST_TEX_H)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var sh := Shader.new()
	sh.code = WEST_BAKE_CANVAS_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh

	var palette_hex := {
		"t0": "#363532", "t1": "#494743", "t2": "#5C5954", "t3": "#6E6B65",
		"b0": "#2B2019", "b1": "#3D2E25", "b2": "#503D31", "b3": "#634C3E",
		"l0": "#382D21", "l1": "#4B3C2C", "l2": "#5E4B38", "l3": "#705A43",
		"g0": "#214334", "g1": "#2C5939", "g2": "#3E733C", "g3": "#578E43", "g4": "#77A650",
		"o0": "#21301B", "o1": "#2D4125", "o2": "#3B5230", "o3": "#49643B",
	}
	for k_raw in palette_hex:
		var k := String(k_raw)
		var lin := Color.html(String(palette_hex[k])).srgb_to_linear()
		mat.set_shader_parameter(k, Vector3(lin.r, lin.g, lin.b))
	mat.set_shader_parameter("bounds_min", WEST_MIN)
	mat.set_shader_parameter("bounds_size", WEST_SIZE)
	mat.set_shader_parameter("texel", 32.0)

	var rect := ColorRect.new()
	rect.position = Vector2.ZERO
	rect.size = Vector2(vp.size)
	rect.material = mat
	vp.add_child(rect)
	root.add_child(vp)

	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var img := vp.get_texture().get_image()
	vp.queue_free()

	if img == null or img.is_empty():
		img = Image.create_empty(WEST_TEX_W, WEST_TEX_H, false, Image.FORMAT_RGB8)
		img.fill(Color.html("#3B5230"))
	else:
		img.convert(Image.FORMAT_RGB8)

	var png_abs := ProjectSettings.globalize_path(BAKED_DIR + "/west_ground_albedo.png")
	img.save_png(png_abs)

	var tex := ImageTexture.create_from_image(img)
	var res_path := BAKED_DIR + "/west_ground_albedo.res"
	var save_west_err := ResourceSaver.save(tex, res_path, ResourceSaver.FLAG_COMPRESS)
	if save_west_err != OK:
		push_error("[ULTRA_BAKE] Failed saving west_ground_albedo.res err=" + str(save_west_err))
	var loaded := ResourceLoader.load(res_path, "ImageTexture", ResourceLoader.CACHE_MODE_REPLACE) as ImageTexture
	return loaded if loaded != null else tex


func _sample_method_grid(
	target: Node,
	method_name: String,
	origin: Vector2,
	max_pt: Vector2,
	step: float
) -> Dictionary:
	var w := int(round((max_pt.x - origin.x) / step)) + 1
	var h := int(round((max_pt.y - origin.y) / step)) + 1
	var arr := PackedFloat32Array()
	arr.resize(w * h)
	var has_target := target != null and target.has_method(method_name)
	for iz in range(h):
		var z := origin.y + float(iz) * step
		var row_off := iz * w
		for ix in range(w):
			var x := origin.x + float(ix) * step
			if has_target:
				var v: Variant = target.call(method_name, Vector2(x, z))
				arr[row_off + ix] = float(v) if (v is float or v is int) else NAN
			else:
				arr[row_off + ix] = NAN
	return {
		"heights": arr,
		"origin": origin,
		"step": step,
		"w": w,
		"h": h,
	}


func _bake_height_proxies(campus: Node3D, cong_trinh_proxy: Node3D) -> void:
	var orig_san := campus.get_node_or_null("CongTrinh/KhungSanDuong") as Node3D
	var orig_trai := campus.get_node_or_null("CongTrinh/KhungToaThangTrai") as Node3D
	var orig_bon := campus.get_node_or_null("CongTrinh/KhungBonCay") as Node3D

	# 1. KhungSanDuong proxy (3 lưới: west_surface, u_east_dirt, u_tree_well)
	var proxy_san := Node3D.new()
	proxy_san.set_script(_proxy_script)
	proxy_san.name = "KhungSanDuong"
	if orig_san != null:
		proxy_san.transform = orig_san.transform
	var g_west := _sample_method_grid(orig_san, "sample_west_surface_y", Vector2(-84.0, -36.0), Vector2(-6.0, 36.0), 0.25)
	proxy_san.set("grid_heights", g_west["heights"])
	proxy_san.set("grid_origin", g_west["origin"])
	proxy_san.set("grid_step", g_west["step"])
	proxy_san.set("grid_w", g_west["w"])
	proxy_san.set("grid_h", g_west["h"])

	var g_east := _sample_method_grid(orig_san, "sample_u_east_dirt_y", Vector2(59.25, -26.50), Vector2(62.25, -0.25), 0.125)
	proxy_san.set("east_heights", g_east["heights"])
	proxy_san.set("east_origin", g_east["origin"])
	proxy_san.set("east_step", g_east["step"])
	proxy_san.set("east_w", g_east["w"])
	proxy_san.set("east_h", g_east["h"])

	var g_well := _sample_method_grid(orig_san, "sample_u_tree_well_y", Vector2(16.75, -15.50), Vector2(50.25, 14.25), 0.125)
	proxy_san.set("well_heights", g_well["heights"])
	proxy_san.set("well_origin", g_well["origin"])
	proxy_san.set("well_step", g_well["step"])
	proxy_san.set("well_w", g_well["w"])
	proxy_san.set("well_h", g_well["h"])
	cong_trinh_proxy.add_child(proxy_san)

	# 2. KhungToaThangTrai proxy (sample_east_apron_y)
	var proxy_trai := Node3D.new()
	proxy_trai.set_script(_proxy_script)
	proxy_trai.name = "KhungToaThangTrai"
	if orig_trai != null:
		proxy_trai.transform = orig_trai.transform
	var g_apron := _sample_method_grid(orig_trai, "sample_east_apron_y", Vector2(-7.0, -26.75), Vector2(-5.5, 3.75), 0.125)
	proxy_trai.set("grid_heights", g_apron["heights"])
	proxy_trai.set("grid_origin", g_apron["origin"])
	proxy_trai.set("grid_step", g_apron["step"])
	proxy_trai.set("grid_w", g_apron["w"])
	proxy_trai.set("grid_h", g_apron["h"])
	cong_trinh_proxy.add_child(proxy_trai)

	# 3. KhungBonCay proxy (sample_g6_corner_y)
	var proxy_bon := Node3D.new()
	proxy_bon.set_script(_proxy_script)
	proxy_bon.name = "KhungBonCay"
	if orig_bon != null:
		proxy_bon.transform = orig_bon.transform
	var g_g6 := _sample_method_grid(orig_bon, "sample_g6_corner_y", Vector2(39.75, 18.75), Vector2(42.75, 21.75), 0.125)
	proxy_bon.set("grid_heights", g_g6["heights"])
	proxy_bon.set("grid_origin", g_g6["origin"])
	proxy_bon.set("grid_step", g_g6["step"])
	proxy_bon.set("grid_w", g_g6["w"])
	proxy_bon.set("grid_h", g_g6["h"])
	cong_trinh_proxy.add_child(proxy_bon)


func _bake_furniture_proxies(campus: Node3D, ultra_root: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "CollisionProxies"
	ultra_root.add_child(holder)

	var idx := 0
	for prop in get_nodes_in_group("courtyard_l_table_furniture"):
		if not (prop is Node3D) or not campus.is_ancestor_of(prop):
			continue
		var p3 := prop as Node3D
		var proxy := Node3D.new()
		proxy.set_script(_proxy_script)
		proxy.name = "%s_Proxy_%d" % [p3.name, idx]
		idx += 1
		proxy.transform = p3.global_transform
		proxy.add_to_group("courtyard_l_table_furniture", true)
		if p3.has_meta("round_top"):
			proxy.set_meta("round_top", p3.get_meta("round_top"))
		var tl: Variant = p3.get("table_length")
		if tl != null:
			proxy.set("table_length", float(tl))
		var bl: Variant = p3.get("bench_length")
		if bl != null:
			proxy.set("bench_length", float(bl))
		if p3.has_method("footprint_world"):
			var fp: Variant = p3.call("footprint_world")
			if fp is Rect2:
				proxy.set("baked_footprint", fp)
		holder.add_child(proxy)


func _collect_render_nodes(
	node: Node,
	section_tag: String,
	out_meshes: Array[MeshInstance3D],
	out_mm: Array[MultiMeshInstance3D]
) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mi.set_meta("_ultra_sec", section_tag)
			out_meshes.append(mi)
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
			mmi.set_meta("_ultra_sec", section_tag)
			out_mm.append(mmi)
	for ch in node.get_children():
		_collect_render_nodes(ch, section_tag, out_meshes, out_mm)


func _resolve_surface_material(mi: MeshInstance3D, surf_idx: int) -> Material:
	if mi.material_override != null:
		return mi.material_override
	var ov := mi.get_surface_override_material(surf_idx)
	if ov != null:
		return ov
	return mi.mesh.surface_get_material(surf_idx)


func _compute_pattern_tile_size(course: float) -> Vector2i:
	if course >= 4.0:
		var c_int := maxi(4, int(round(course)))
		if c_int >= 64:
			var mult_big := maxi(2, int(round(256.0 / float(c_int))))
			var dim_big := clampi(mult_big * c_int, 128, 384)
			return Vector2i(dim_big, dim_big)
		var mult := maxi(4, int(round(256.0 / float(c_int))))
		var dim := clampi(mult * c_int, 128, 320)
		return Vector2i(dim, dim)
	return Vector2i(256, 256)


func _prebake_scene_material_patterns(meshes: Array[MeshInstance3D], pat_bake_sh: Shader) -> void:
	var seen_requests: Dictionary = {}
	for mi in meshes:
		var sc := mi.mesh.get_surface_count()
		for s in range(sc):
			var mat := _resolve_surface_material(mi, s)
			if not (mat is ShaderMaterial):
				continue
			var sm := mat as ShaderMaterial
			if sm.shader == null:
				continue
			var rpath := sm.shader.resource_path
			var code := sm.shader.code
			if rpath.ends_with("surface.gdshader"):
				var pat := _int_param(sm, "pattern", 0)
				var crs := _float_param(sm, "course", 7.0)
				var key := _surf_pat_key(pat, crs)
				if not _pat_tex_cache.has(key) and not seen_requests.has(key):
					seen_requests[key] = {"family": 0, "pat": pat, "crs": crs, "jstep": -1.0, "agg": 0.028, "bump": 1.0}
			elif code.contains("vec4 concrete_eval("):
				var crs_c := _float_param(sm, "course", 96.0)
				var jst_c := _float_param(sm, "joint_step", -1.0)
				var agg_c := _float_param(sm, "agg_strength", 0.028)
				var bmp_c := _float_param(sm, "bump", 0.20)
				var eff_step := jst_c if jst_c >= 0.0 else crs_c
				var key_c: String = "conc_s%d_a%d" % [int(round(eff_step * 10.0)), int(round(agg_c * 1000.0))]
				if not _pat_tex_cache.has(key_c) and not seen_requests.has(key_c):
					seen_requests[key_c] = {"family": 1, "pat": 14, "crs": crs_c, "jstep": jst_c, "agg": agg_c, "bump": bmp_c}
			elif code.contains("vec2 pat(vec2 t, float is_top, float metal_env)"):
				var pat_e := _int_param(sm, "pattern", 11)
				var crs_e := _float_param(sm, "course", 16.0)
				if pat_e != 20 and pat_e != 21:
					var key_e: String = "ext_%02d_c%d" % [pat_e, int(round(crs_e * 10.0))]
					if not _pat_tex_cache.has(key_e) and not seen_requests.has(key_e):
						seen_requests[key_e] = {"family": 2, "pat": pat_e, "crs": crs_e, "jstep": -1.0, "agg": 0.028, "bump": 1.0}

	for rk_raw in seen_requests:
		var req_key := String(rk_raw)
		var req: Dictionary = seen_requests[req_key]
		var fam: int = int(req["family"])
		var pat_i: int = int(req["pat"])
		var crs_f: float = float(req["crs"])
		var jst_f: float = float(req["jstep"])
		var step_for_tile := (jst_f if jst_f >= 0.0 else crs_f) if fam == 1 else (crs_f if pat_i in [1, 13, 14, 22, 24, 25] else 0.0)
		var tsize := _compute_pattern_tile_size(step_for_tile)
		var save_p: String = "%s/pat_%s.res" % [BAKED_DIR, req_key]
		var baked_entry: Dictionary = await _bake_pattern_texture(
			pat_bake_sh,
			fam,
			pat_i,
			crs_f,
			jst_f,
			float(req["agg"]),
			float(req["bump"]),
			tsize,
			save_p
		)
		_pat_tex_cache[req_key] = baked_entry


func _surf_pat_key(pat: int, course: float) -> String:
	if pat in [1, 13, 14, 22, 24, 25] and absf(course - 7.0) > 0.05:
		return "surf_%02d_c%d" % [pat, int(round(course * 10.0))]
	return "surf_%02d_c70" % clampi(pat, 0, 25)


func _int_param(sm: ShaderMaterial, pname: String, def_val: int) -> int:
	var v: Variant = sm.get_shader_parameter(pname)
	if v is int:
		return v
	if v is float:
		return int(round(v))
	return def_val


func _float_param(sm: ShaderMaterial, pname: String, def_val: float) -> float:
	var v: Variant = sm.get_shader_parameter(pname)
	if v is float or v is int:
		return float(v)
	return def_val


func _vec3_color_param(sm: ShaderMaterial, pname: String, def_col: Color) -> Color:
	var v: Variant = sm.get_shader_parameter(pname)
	if v is Color:
		return v
	if v is Vector3:
		var v3 := v as Vector3
		return Color(v3.x, v3.y, v3.z, 1.0)
	return def_col


func _dedup_texture(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var rpath := tex.resource_path
	if rpath.begins_with("res://hd2d/") or rpath.begins_with("res://build_baked/"):
		return tex
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	var data := img.get_data()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(data)
	var h: String = "%dx%d_%d_%s" % [img.get_width(), img.get_height(), img.get_format(), ctx.finish().hex_encode()]
	if _dedup_textures.has(h):
		return _dedup_textures[h] as Texture2D
	var new_tex := ImageTexture.create_from_image(img)
	var save_p: String = "%s/atlas_dedup_%03d.res" % [BAKED_DIR, _dedup_tex_idx]
	_dedup_tex_idx += 1
	var save_dedup_err := ResourceSaver.save(new_tex, save_p, ResourceSaver.FLAG_COMPRESS)
	if save_dedup_err != OK:
		push_error("[ULTRA_BAKE] Failed saving dedup texture " + save_p + " err=" + str(save_dedup_err))
	var loaded := ResourceLoader.load(save_p, "ImageTexture", ResourceLoader.CACHE_MODE_REPLACE) as ImageTexture
	var final_tex: Texture2D = loaded if loaded != null else new_tex
	_dedup_textures[h] = final_tex
	return final_tex


func _canonicalize_material(mat: Material) -> Material:
	if mat == null:
		if not _dedup_materials.has("__default_std__"):
			var dmat := StandardMaterial3D.new()
			dmat.vertex_color_use_as_albedo = true
			_dedup_materials["__default_std__"] = dmat
			_mat_uv_mode[dmat] = "none"
			_mat_is_alpha[dmat] = false
		return _dedup_materials["__default_std__"] as Material

	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		var dtex := _dedup_texture(std.albedo_texture)
		var sig := "STD|%s|%d|%d|%.3f|%.3f|%s" % [
			std.albedo_color.to_html(true),
			int(std.cull_mode),
			int(std.transparency),
			std.roughness,
			std.metallic,
			dtex.resource_path if dtex != null else "",
		]
		if _dedup_materials.has(sig):
			return _dedup_materials[sig] as Material
		var c_std := std.duplicate() as StandardMaterial3D
		c_std.resource_path = ""
		c_std.albedo_texture = dtex
		_dedup_materials[sig] = c_std
		_mat_uv_mode[c_std] = "none"
		_mat_is_alpha[c_std] = (c_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or c_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS)
		return c_std

	if not (mat is ShaderMaterial):
		return mat

	var sm := mat as ShaderMaterial
	if sm.shader == null:
		return sm

	var rpath := sm.shader.resource_path
	var code := sm.shader.code

	# A. Mặt đất khu Tây -> 1 texture nướng sẵn
	if code.contains("dt_vert = sd_box") or code.contains("dist_trail = min"):
		return _west_mat_shared

	# B. surface.gdshader / CONCRETE_SHADER_CODE / EXT_SURF (11, 22..25) -> baked_surface.gdshader
	var convert_to_baked := false
	var pat_key := ""
	var special_mode := 0
	var bump_scale := 1.0
	var def_c: Array[Color] = [Color(0.2, 0.2, 0.2), Color(0.4, 0.4, 0.4), Color(0.6, 0.6, 0.6), Color(0.8, 0.8, 0.8)]
	var def_rough := 0.85
	var def_spec := 0.50
	var def_bump := 1.0

	if rpath.ends_with("surface.gdshader"):
		var pat := _int_param(sm, "pattern", 0)
		var crs := _float_param(sm, "course", 7.0)
		pat_key = _surf_pat_key(pat, crs)
		convert_to_baked = _pat_tex_cache.has(pat_key)
	elif code.contains("vec4 concrete_eval("):
		var crs_c := _float_param(sm, "course", 96.0)
		var jst_c := _float_param(sm, "joint_step", -1.0)
		var agg_c := _float_param(sm, "agg_strength", 0.028)
		var eff_step := jst_c if jst_c >= 0.0 else crs_c
		pat_key = "conc_s%d_a%d" % [int(round(eff_step * 10.0)), int(round(agg_c * 1000.0))]
		convert_to_baked = _pat_tex_cache.has(pat_key)
		special_mode = 2
		bump_scale = 1.6667
		def_c = [Color(0.45, 0.44, 0.42), Color(0.54, 0.53, 0.50), Color(0.63, 0.62, 0.58), Color(0.71, 0.69, 0.65)]
		def_rough = 0.88
		def_spec = 0.18
		def_bump = 0.20
	elif code.contains("vec2 pat(vec2 t, float is_top, float metal_env)"):
		var pat_e := _int_param(sm, "pattern", 11)
		var crs_e := _float_param(sm, "course", 16.0)
		if pat_e != 20 and pat_e != 21:
			pat_key = "ext_%02d_c%d" % [pat_e, int(round(crs_e * 10.0))]
			convert_to_baked = _pat_tex_cache.has(pat_key)
			special_mode = 1 if pat_e == 22 else (2 if pat_e in [24, 25] else 0)
			bump_scale = 1.6667
			def_c = [Color(0.3, 0.3, 0.3), Color(0.5, 0.5, 0.5), Color(0.7, 0.7, 0.7), Color(0.9, 0.9, 0.9)]
			def_rough = 0.80
			def_spec = 0.22
			def_bump = 0.15

	if convert_to_baked:
		var entry: Dictionary = _pat_tex_cache[pat_key]
		var ptex := entry["tex"] as ImageTexture
		var psize: Vector2 = entry["size"]
		var texel_v := _float_param(sm, "texel", 32.0)
		var uv_scale := Vector2(texel_v / psize.x, texel_v / psize.y)
		var c0 := _vec3_color_param(sm, "c0", def_c[0])
		var c1 := _vec3_color_param(sm, "c1", def_c[1])
		var c2 := _vec3_color_param(sm, "c2", def_c[2])
		var c3 := _vec3_color_param(sm, "c3", def_c[3])
		var rough_v := _float_param(sm, "rough", def_rough)
		var spec_v := _float_param(sm, "spec", def_spec)
		var bump_v := _float_param(sm, "bump", def_bump) * bump_scale
		var moss_v := _float_param(sm, "moss", 0.0)
		var emis_v := _float_param(sm, "emissive", 0.0)
		var ecol_v := _vec3_color_param(sm, "emit_color", Color(1.0, 0.62, 0.3))

		var bsig := "BAKED_SURF|%s|%.5f,%.5f|%s|%s|%s|%s|%.3f|%.3f|%.3f|%.3f|%.3f|%s|%d" % [
			pat_key, uv_scale.x, uv_scale.y,
			c0.to_html(false), c1.to_html(false), c2.to_html(false), c3.to_html(false),
			rough_v, spec_v, bump_v, moss_v, emis_v, ecol_v.to_html(false), special_mode
		]
		if _dedup_materials.has(bsig):
			return _dedup_materials[bsig] as Material

		var bmat := ShaderMaterial.new()
		bmat.shader = _baked_surf_shader
		bmat.set_shader_parameter("pat_tex", ptex)
		bmat.set_shader_parameter("uv_to_pat", uv_scale)
		bmat.set_shader_parameter("c0", c0)
		bmat.set_shader_parameter("c1", c1)
		bmat.set_shader_parameter("c2", c2)
		bmat.set_shader_parameter("c3", c3)
		bmat.set_shader_parameter("rough", rough_v)
		bmat.set_shader_parameter("spec", spec_v)
		bmat.set_shader_parameter("bump", bump_v)
		bmat.set_shader_parameter("moss", moss_v)
		bmat.set_shader_parameter("emissive", emis_v)
		bmat.set_shader_parameter("emit_color", ecol_v)
		bmat.set_shader_parameter("special_mode", special_mode)
		_dedup_materials[bsig] = bmat
		_mat_uv_mode[bmat] = "face_uv"
		_mat_is_alpha[bmat] = false
		return bmat

	# C. Các shader còn lại: nướng UV planar cho inline shader dùng opos/v_opos để bảo toàn 100% khi xoay/scale ở world space
	var uv_mode := "none"
	var target_shader := sm.shader
	var keep_ext_shader := rpath.begins_with("res://hd2d/") or rpath.begins_with("res://tools/ultra_bake/")

	if not keep_ext_shader:
		var mod_code := code
		var uses_mesh_uv := mod_code.contains("v_slab_rect") or mod_code.contains("texture(atlas, UV") or mod_code.contains("UV.") or mod_code.contains("(UV,")
		if mod_code.contains("vec2 uv = face_uv(opos, onrm);") and not uses_mesh_uv:
			if mod_code.contains("opos.y"):
				uv_mode = "face_uv_opos_y"
				mod_code = mod_code.replace("vec2 uv = face_uv(opos, onrm);", "vec2 uv = UV;")
				mod_code = mod_code.replace("opos.y", "UV2.x")
			else:
				uv_mode = "face_uv"
				mod_code = mod_code.replace("vec2 uv = face_uv(opos, onrm);", "vec2 uv = UV;")
		elif mod_code.contains("v_opos = VERTEX;") and mod_code.contains("v_opos.x") and not uses_mesh_uv:
			uv_mode = "glass_xy"
			mod_code = mod_code.replace("v_opos = VERTEX;", "v_opos = vec3(UV.x, UV.y, 0.0);")

		var code_md5 := mod_code.md5_text()
		if _dedup_shaders.has(code_md5):
			target_shader = _dedup_shaders[code_md5] as Shader
		else:
			var nsh := Shader.new()
			nsh.code = mod_code
			_dedup_shaders[code_md5] = nsh
			target_shader = nsh

	var u_list: Array = sm.shader.get_shader_uniform_list()
	var param_parts: PackedStringArray = PackedStringArray()
	var copied_params: Dictionary = {}
	for u_raw in u_list:
		if not (u_raw is Dictionary):
			continue
		var u_info: Dictionary = u_raw
		var uname := String(u_info.get("name", ""))
		if uname == "":
			continue
		var val: Variant = sm.get_shader_parameter(uname)
		if val is Texture2D:
			val = _dedup_texture(val as Texture2D)
		copied_params[uname] = val
		var val_str := (val as Resource).resource_path if (val is Resource and (val as Resource).resource_path != "") else var_to_str(val)
		param_parts.append(uname + "=" + val_str)
	param_parts.sort()

	var sh_id := target_shader.resource_path if target_shader.resource_path != "" else target_shader.code.md5_text()
	var full_sig: String = "SH|%s|%s|%s" % [sh_id, uv_mode, "|".join(param_parts)]
	if _dedup_materials.has(full_sig):
		return _dedup_materials[full_sig] as Material

	var out_sm := ShaderMaterial.new()
	out_sm.shader = target_shader
	for kp_raw in copied_params:
		var k_p := String(kp_raw)
		out_sm.set_shader_parameter(k_p, copied_params[k_p])

	var is_alpha := code.contains("depth_draw_never") or (
		code.contains("blend_mix")
		and not code.contains("depth_draw_opaque")
		and not code.contains("depth_draw_always")
		and not code.contains("ALPHA_SCISSOR_THRESHOLD")
	)
	_dedup_materials[full_sig] = out_sm
	_mat_uv_mode[out_sm] = uv_mode
	_mat_is_alpha[out_sm] = is_alpha
	return out_sm


func _compute_face_uv_axes(p0: Vector3, p1: Vector3, p2: Vector3, ref_n: Vector3) -> Array[Vector3]:
	var c := (p1 - p0).cross(p2 - p0)
	var n := c.normalized() if c.length_squared() > 1e-20 else (ref_n.normalized() if ref_n.length_squared() > 1e-12 else Vector3.UP)
	if n.dot(ref_n) < 0.0:
		n = -n
	var up := Vector3(0.0, 0.0, -signf(n.y)) if absf(n.y) > 0.9 else Vector3.UP
	var up_proj := up - n * up.dot(n)
	up = up_proj.normalized() if up_proj.length_squared() > 1e-12 else Vector3.FORWARD
	var right := up.cross(n)
	var axes_out: Array[Vector3] = [right, up]
	return axes_out


func _cell_index_for_xz(x: float, z: float) -> Vector2i:
	var ci := clampi(int(floor((x - GRID_MIN_X) / CELL_W)), 0, GRID_COLS - 1)
	var cj := clampi(int(floor((z - GRID_MIN_Z) / CELL_H)), 0, GRID_ROWS - 1)
	return Vector2i(ci, cj)


func _classify_hlod_bucket(mi: MeshInstance3D, world_aabb: AABB, is_alpha: bool) -> String:
	if is_alpha:
		return "ground" # Không đổ bóng, luôn hiển thị (kính, decal AO)
	var sec := String(mi.get_meta("_ultra_sec", ""))
	if sec == "Terrain":
		return "ground"
	var mname := mi.name.to_lower()
	if mname.contains("matsanduong") or mname.contains("glass") or mname.contains("aomesh"):
		return "ground"

	var max_dim := world_aabb.get_longest_axis_size()
	if sec == "VatPhamNho":
		if max_dim < 0.72:
			return "micro"
		if max_dim < 2.85:
			return "detail"
		return "macro" if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "ground"

	if sec == "CayXanhTruong":
		if max_dim < 0.80:
			return "micro"
		if max_dim < 2.15:
			return "detail"
		return "macro" if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else "ground"

	# CongTrinh
	if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return "ground"
	return "macro"


func _build_spatial_chunks(
	meshes: Array[MeshInstance3D],
	multimeshes: Array[MultiMeshInstance3D],
	chunks_holder: Node3D
) -> void:
	# buckets[cell_key][tier][Material] -> SurfaceTool
	var buckets: Dictionary = {}

	for mi in meshes:
		var mesh := mi.mesh
		if mesh == null:
			continue
		var xf := mi.global_transform
		var world_aabb := xf * mesh.get_aabb()
		var split_per_tri := world_aabb.get_longest_axis_size() > 22.0
		var fixed_cell := _cell_index_for_xz(
			world_aabb.position.x + world_aabb.size.x * 0.5,
			world_aabb.position.z + world_aabb.size.z * 0.5
		)

		var local_scale := Vector3(xf.basis.x.length(), xf.basis.y.length(), xf.basis.z.length())
		var det := xf.basis.determinant()
		var flip_winding := det < 0.0
		var nrm_basis := xf.basis.inverse().transposed() if absf(det) > 1e-10 else xf.basis

		var sc := mesh.get_surface_count()
		for s in range(sc):
			if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays := mesh.surface_get_arrays(s)
			if arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			if verts.size() < 3:
				continue

			var raw_mat := _resolve_surface_material(mi, s)
			var cmat := _canonicalize_material(raw_mat)
			var uv_mode := String(_mat_uv_mode.get(cmat, "none"))
			var is_alpha := bool(_mat_is_alpha.get(cmat, false))
			var tier := _classify_hlod_bucket(mi, world_aabb, is_alpha)

			var has_nrm := arrays.size() > Mesh.ARRAY_NORMAL and arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array and (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).size() == verts.size()
			var nrms := (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array) if has_nrm else PackedVector3Array()

			var has_col := arrays.size() > Mesh.ARRAY_COLOR and arrays[Mesh.ARRAY_COLOR] is PackedColorArray and (arrays[Mesh.ARRAY_COLOR] as PackedColorArray).size() == verts.size()
			var cols := (arrays[Mesh.ARRAY_COLOR] as PackedColorArray) if has_col else PackedColorArray()

			var has_uv := arrays.size() > Mesh.ARRAY_TEX_UV and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array and (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).size() == verts.size()
			var uvs := (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array) if has_uv else PackedVector2Array()

			var has_uv2 := arrays.size() > Mesh.ARRAY_TEX_UV2 and arrays[Mesh.ARRAY_TEX_UV2] is PackedVector2Array and (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size() == verts.size()
			var uv2s := (arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array) if has_uv2 else PackedVector2Array()

			var has_idx := arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty()
			var idxs := (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array) if has_idx else PackedInt32Array()
			var tri_count := (idxs.size() / 3) if has_idx else (verts.size() / 3)

			for t_i in range(tri_count):
				var base := t_i * 3
				var i0 := idxs[base] if has_idx else base
				var i1 := idxs[base + 1] if has_idx else (base + 1)
				var i2 := idxs[base + 2] if has_idx else (base + 2)

				var lv0 := verts[i0]
				var lv1 := verts[i1]
				var lv2 := verts[i2]

				var ln0 := nrms[i0] if has_nrm else Vector3.UP
				var ln1 := nrms[i1] if has_nrm else Vector3.UP
				var ln2 := nrms[i2] if has_nrm else Vector3.UP
				if not has_nrm:
					var fn := (lv1 - lv0).cross(lv2 - lv0).normalized()
					ln0 = fn
					ln1 = fn
					ln2 = fn

				var tuv0 := uvs[i0] if has_uv else Vector2.ZERO
				var tuv1 := uvs[i1] if has_uv else Vector2.ZERO
				var tuv2 := uvs[i2] if has_uv else Vector2.ZERO

				var tuv2_0 := uv2s[i0] if has_uv2 else Vector2.ZERO
				var tuv2_1 := uv2s[i1] if has_uv2 else Vector2.ZERO
				var tuv2_2 := uv2s[i2] if has_uv2 else Vector2.ZERO

				if uv_mode == "face_uv" or uv_mode == "face_uv_opos_y":
					var op0 := lv0 * local_scale
					var op1 := lv1 * local_scale
					var op2 := lv2 * local_scale
					var axes := _compute_face_uv_axes(op0, op1, op2, ln0 + ln1 + ln2)
					var ax_r: Vector3 = axes[0]
					var ax_u: Vector3 = axes[1]
					tuv0 = Vector2(op0.dot(ax_r), -op0.dot(ax_u))
					tuv1 = Vector2(op1.dot(ax_r), -op1.dot(ax_u))
					tuv2 = Vector2(op2.dot(ax_r), -op2.dot(ax_u))
					if uv_mode == "face_uv_opos_y":
						tuv2_0 = Vector2(op0.y, 0.0)
						tuv2_1 = Vector2(op1.y, 0.0)
						tuv2_2 = Vector2(op2.y, 0.0)
				elif uv_mode == "glass_xy":
					tuv0 = Vector2(lv0.x, lv0.y)
					tuv1 = Vector2(lv1.x, lv1.y)
					tuv2 = Vector2(lv2.x, lv2.y)

				var w0 := xf * lv0
				var w1 := xf * lv1
				var w2 := xf * lv2

				var wn0 := (nrm_basis * ln0).normalized()
				var wn1 := (nrm_basis * ln1).normalized()
				var wn2 := (nrm_basis * ln2).normalized()

				var c0 := cols[i0] if has_col else Color.WHITE
				var c1 := cols[i1] if has_col else Color.WHITE
				var c2 := cols[i2] if has_col else Color.WHITE

				var cell := _cell_index_for_xz((w0.x + w1.x + w2.x) * 0.3333333, (w0.z + w1.z + w2.z) * 0.3333333) if split_per_tri else fixed_cell
				var st := _get_bucket_st(buckets, cell, tier, cmat)

				if flip_winding:
					_emit_st_vert(st, w0, wn0, c0, tuv0, tuv2_0, has_uv2 or uv_mode == "face_uv_opos_y")
					_emit_st_vert(st, w2, wn2, c2, tuv2, tuv2_2, has_uv2 or uv_mode == "face_uv_opos_y")
					_emit_st_vert(st, w1, wn1, c1, tuv1, tuv2_1, has_uv2 or uv_mode == "face_uv_opos_y")
				else:
					_emit_st_vert(st, w0, wn0, c0, tuv0, tuv2_0, has_uv2 or uv_mode == "face_uv_opos_y")
					_emit_st_vert(st, w1, wn1, c1, tuv1, tuv2_1, has_uv2 or uv_mode == "face_uv_opos_y")
					_emit_st_vert(st, w2, wn2, c2, tuv2, tuv2_2, has_uv2 or uv_mode == "face_uv_opos_y")

	# Gộp MultiMeshInstance3D theo từng ô 4x2 (tách biệt theo cặp mesh + material & xóa sạch đường dẫn ngoài)
	var mm_buckets: Dictionary = {}
	var mm_mesh_cache: Dictionary = {}
	for mmi in multimeshes:
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_surface_count() == 0:
			continue
		var base_mesh := mm.mesh
		var m_mat := _canonicalize_material(mmi.material_override if mmi.material_override != null else base_mesh.surface_get_material(0))
		var src_mesh_id := base_mesh.get_instance_id()
		var clean_mesh: Mesh
		if mm_mesh_cache.has(src_mesh_id):
			clean_mesh = mm_mesh_cache[src_mesh_id] as Mesh
		else:
			clean_mesh = base_mesh.duplicate() as Mesh
			clean_mesh.resource_path = ""
			if clean_mesh is ArrayMesh:
				var am := clean_mesh as ArrayMesh
				for s_i in range(am.get_surface_count()):
					var smat := am.surface_get_material(s_i)
					am.surface_set_material(s_i, _canonicalize_material(smat) if smat != null else m_mat)
			mm_mesh_cache[src_mesh_id] = clean_mesh
		var mm_pair_key: String = "%d_%d_%d_%d" % [
			src_mesh_id,
			m_mat.get_instance_id() if m_mat != null else 0,
			1 if mm.use_colors else 0,
			1 if mm.use_custom_data else 0,
		]
		var parent_xf := mmi.global_transform
		var use_col := mm.use_colors
		var use_cust := mm.use_custom_data
		for idx in range(mm.instance_count):
			var wxf := parent_xf * mm.get_instance_transform(idx)
			var cell_m := _cell_index_for_xz(wxf.origin.x, wxf.origin.z)
			var mkey: String = "%d_%d" % [cell_m.x, cell_m.y]
			if not mm_buckets.has(mkey):
				mm_buckets[mkey] = {}
			var cell_mm_dict: Dictionary = mm_buckets[mkey]
			if not cell_mm_dict.has(mm_pair_key):
				cell_mm_dict[mm_pair_key] = {
					"mat": m_mat,
					"mesh": clean_mesh,
					"use_col": use_col,
					"use_cust": use_cust,
					"xfs": [],
					"cols": [],
					"custs": [],
				}
			var entry_m: Dictionary = cell_mm_dict[mm_pair_key]
			(entry_m["xfs"] as Array).append(wxf)
			(entry_m["cols"] as Array).append(mm.get_instance_color(idx) if use_col else Color.WHITE)
			(entry_m["custs"] as Array).append(mm.get_instance_custom_data(idx) if use_cust else Color(0, 0, 0, 0))

	# Kết xuất 8 ô không gian (4x2)
	for ci in range(GRID_COLS):
		for cj in range(GRID_ROWS):
			var ckey: String = "%d_%d" % [ci, cj]
			if not buckets.has(ckey) and not mm_buckets.has(ckey):
				continue
			var cell_node := Node3D.new()
			cell_node.name = "Cell_%d_%d" % [ci, cj]
			chunks_holder.add_child(cell_node)

			if buckets.has(ckey):
				var cell_tiers: Dictionary = buckets[ckey]
				_commit_tier_mesh(cell_node, cell_tiers, "macro", "Chunk_Macro_%d_%d" % [ci, cj], true, 0.0)
				_commit_tier_mesh(cell_node, cell_tiers, "ground", "Chunk_Ground_%d_%d" % [ci, cj], false, 0.0)
				_commit_tier_mesh(cell_node, cell_tiers, "detail", "Chunk_Detail_%d_%d" % [ci, cj], false, 42.0)
				_commit_tier_mesh(cell_node, cell_tiers, "micro", "Chunk_Micro_%d_%d" % [ci, cj], false, 26.0)

			if mm_buckets.has(ckey):
				var mm_dict: Dictionary = mm_buckets[ckey]
				var mm_idx := 0
				for mmk_raw in mm_dict:
					var info: Dictionary = mm_dict[mmk_raw]
					var m_mat_k := info["mat"] as Material
					if m_mat_k == null:
						continue
					var xfs: Array = info["xfs"]
					var cols_a: Array = info["cols"]
					var custs_a: Array = info["custs"]
					if xfs.is_empty():
						continue
					var new_mm := MultiMesh.new()
					new_mm.transform_format = MultiMesh.TRANSFORM_3D
					new_mm.use_colors = bool(info["use_col"])
					new_mm.use_custom_data = bool(info["use_cust"])
					new_mm.mesh = info["mesh"] as Mesh
					new_mm.instance_count = xfs.size()
					for k_i in range(xfs.size()):
						new_mm.set_instance_transform(k_i, xfs[k_i] as Transform3D)
						if new_mm.use_colors:
							new_mm.set_instance_color(k_i, cols_a[k_i] as Color)
						if new_mm.use_custom_data:
							new_mm.set_instance_custom_data(k_i, custs_a[k_i] as Color)
					var out_mmi := MultiMeshInstance3D.new()
					out_mmi.name = "Chunk_MultiMesh_%d_%d_%d" % [ci, cj, mm_idx]
					mm_idx += 1
					out_mmi.multimesh = new_mm
					out_mmi.material_override = m_mat_k
					out_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					out_mmi.visibility_range_end = 38.0
					out_mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
					cell_node.add_child(out_mmi)


func _get_bucket_st(buckets: Dictionary, cell: Vector2i, tier: String, mat: Material) -> SurfaceTool:
	var ckey: String = "%d_%d" % [cell.x, cell.y]
	if not buckets.has(ckey):
		buckets[ckey] = {}
	var tdict: Dictionary = buckets[ckey]
	if not tdict.has(tier):
		tdict[tier] = {}
	var mdict: Dictionary = tdict[tier]
	if not mdict.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		mdict[mat] = st
	return mdict[mat] as SurfaceTool


func _emit_st_vert(
	st: SurfaceTool,
	pos: Vector3,
	nrm: Vector3,
	col: Color,
	uv: Vector2,
	uv2: Vector2,
	write_uv2: bool
) -> void:
	st.set_normal(nrm)
	st.set_color(col)
	st.set_uv(uv)
	if write_uv2:
		st.set_uv2(uv2)
	st.add_vertex(pos)


func _commit_tier_mesh(
	parent_node: Node3D,
	cell_tiers: Dictionary,
	tier_key: String,
	node_name: String,
	shadows_on: bool,
	vis_end: float
) -> void:
	if not cell_tiers.has(tier_key):
		return
	var mdict: Dictionary = cell_tiers[tier_key]
	if mdict.is_empty():
		return
	var combined := ArrayMesh.new()
	for mk_raw in mdict:
		var mat_k := mk_raw as Material
		if mat_k == null:
			continue
		var st := mdict[mat_k] as SurfaceTool
		st.index()
		st.commit(combined)
		var surf_idx := combined.get_surface_count() - 1
		if surf_idx >= 0:
			combined.surface_set_material(surf_idx, mat_k)
	if combined.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = combined
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_end > 0.0:
		mi.visibility_range_end = vis_end
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent_node.add_child(mi)


func _assign_owners_for_pack(node: Node, pack_owner: Node) -> void:
	for ch in node.get_children():
		ch.owner = pack_owner
		if ch.scene_file_path == "":
			_assign_owners_for_pack(ch, pack_owner)
