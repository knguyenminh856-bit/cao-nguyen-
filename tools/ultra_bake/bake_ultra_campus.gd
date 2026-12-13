extends SceneTree
## Cloud AOT Baker V4 cho Trường Cao Nguyên (chạy 100% trên GitHub Actions Linux OpenGL3 / Xvfb).
## Thực hiện tối ưu cực đại V4:
##   1. Nướng Terrain (terrain_albedo.res 2048x1536), Mặt đất khu Tây (west_ground_albedo.res) & Mặt Sân Thể Thao
##      (sports_court_albedo.res 1024x1323) dùng chung baked_west_ground.gdshader (1 lệnh texture()).
##   2. Nướng toàn bộ pattern tile + spatial 2D shaders (DAT_LA_KHO, XI_MANG_DUONG, GACH_VIA_HE, GRANITO...) + SHED_METAL
##      vào 1 pat_super_atlas.res + Palette LUT float32 7 hàng; gộp lá cây vào 1 foliage_super_atlas.res
##      và gộp texture đạo cụ StandardMaterial3D (<= 512x512, UV [0..1], 2px edge-clamp) vào 1 prop_super_atlas.res.
##   3. Nướng 5 lưới cao độ O(1) (PackedFloat32Array) vào 3 node ultra_height_proxy.gd + proxy va chạm bàn ghế chữ L.
##   4. Cụm GPU MultiMeshInstance3D thích ứng 1 cụm / 2x2 / 3x2 (HLOD 14m, tắt cast_shadow trực tiếp) + 1 draw call duy nhất
##      TreeShadowProxies (SHADOWS_ONLY, 20 tam giác kín/cây cho mọi cây >= 2.6m).
##   5. Lưới không gian 4x3 (12 ô 48m x 32m) 4 tầng HLOD (macro >= 0.56m, struct 0.28..0.56m @85m, detail 0.14..0.28m @26m,
##      micro 0.025..0.14m @12m, bỏ bụi < 0.025m) + lượng tử hóa lũy thừa 2 (POS 1/512, NRM 1/64, UV 1/1024),
##      cuộn chu kỳ UV & cắt bỏ ARRAY_COLOR trắng toàn phần.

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
const GRID_ROWS := 3
const CELL_W := (GRID_MAX_X - GRID_MIN_X) / float(GRID_COLS) # 48.0m
const CELL_H := (GRID_MAX_Z - GRID_MIN_Z) / float(GRID_ROWS) # 32.0m

const WEST_MIN := Vector2(-83.80, -35.80)
const WEST_SIZE := Vector2(76.95, 71.50)
const WEST_TEX_W := 1920
const WEST_TEX_H := 1784

const TERRAIN_TEX_SIZE := Vector2i(1536, 1024)
const SPORTS_COURT_MIN := Vector2(-81.0, -30.5)
const SPORTS_COURT_SIZE := Vector2(36.0, 46.5)
const SPORTS_COURT_TEX_SIZE := Vector2i(1024, 1323)

# HLOD 2 tầng cho blueprint MultiMesh (V7)
const HLOD_MIN_BP_TRIS := 180
const HLOD_SWITCH_DIST := 10.0
const LOD0_MIN_EDGE := 0.032
const LOD1_MIN_EDGE := 0.26
const LOD1_FOLIAGE_KEEP_OF_9 := 1
const LOD1_FOLIAGE_GROW := 1.62

# Ngưỡng HLOD lưới tĩnh 4x3 (V7: 4 tầng + lọc bụi < 0.025m, bảo toàn chữ cổng trường >= 0.005m)
const TIER_MACRO_EDGE := 0.56
const TIER_STRUCT_EDGE := 0.28
const TIER_DETAIL_EDGE := 0.14
const TIER_DUST_MIN_EDGE := 0.025
const TIER_STRUCT_VIS_END := 68.0
const TIER_DETAIL_VIS_END := 22.0
const TIER_MICRO_VIS_END := 10.0

const TREE_SHADOW_MIN_HEIGHT := 2.6

# Lượng tử hóa lũy thừa 2 giúp triệt tiêu bit lẻ mantissa IEEE-754 -> nén sâu .scn & .pck.gzbin
const POS_SNAP: float = 1.0 / 512.0
const NRM_SNAP: float = 1.0 / 64.0
const UV_SNAP: float = 1.0 / 1024.0

const FOLIAGE_ATLAS_PAD := 2
const PROP_ATLAS_PAD := 2
const SPATIAL_KEY_SKIP: Array[String] = ["texel", "rough", "spec", "bump", "emissive", "emit_color"]
const SPATIAL_BAKE_RENDER_MODE := "render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, fog_disabled;"

# Shader lá cây tĩnh DUY NHẤT đọc foliage_super_atlas (thay STATIC_FOLIAGE_SHADER_CODE + hd2d/shaders/foliage.gdshader).
# tint từng vật liệu gốc đã được nhân sẵn vào vertex COLOR; UV đã được map vào khung con của atlas lúc bake.
const BAKED_FOLIAGE_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform float rough = 0.74;
uniform float spec = 0.22;
uniform float use_volume_normal = 1.0;

varying vec4 wpos_up;
varying vec3 v_view_nrm;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wn = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
	wpos_up = vec4(wp, wn.y);
	v_view_nrm = (VIEW_MATRIX * vec4(wn, 0.0)).xyz;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos_up.y < water_level) {
		discard;
	}
	vec4 c = texture(atlas, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (use_volume_normal > 0.5 && dot(v_view_nrm, v_view_nrm) > 1e-6) {
		NORMAL = normalize(v_view_nrm);
	}
	float up_w = clamp(wpos_up.w * 0.5 + 0.5, 0.0, 1.0);
	float wet = clamp(wetness * (0.45 + 0.55 * up_w), 0.0, 1.0);
	ALBEDO = c.rgb * COLOR.rgb * (1.0 - wet * 0.24);
	BACKLIGHT = vec3(0.30, 0.42, 0.13) * (0.45 + 0.55 * clamp(COLOR.r, 0.0, 1.2));
	ROUGHNESS = clamp(mix(rough, 0.20, wet), 0.08, 1.0);
	SPECULAR = mix(spec, 0.52, wet);
}
"""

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

var _pat_tex_cache: Dictionary = {} # key -> { "img": Image, "tile_size": Vector2i, "atlas_pos": Vector2i }
var _pat_super_atlas_tex: Texture2D
var _shared_baked_surf_mat: ShaderMaterial
var _palette_entries: Array[Dictionary] = []
var _palette_sig_to_id: Dictionary = {} # bsig -> int
var _raw_mat_info_cache: Dictionary = {} # instance_id(int) -> { "mat": Material, "lut_id": int }

var _west_ground_tex: Texture2D
var _west_mat_shared: ShaderMaterial
var _terrain_albedo_tex: Texture2D
var _terrain_mat_shared: ShaderMaterial
var _sports_court_albedo_tex: Texture2D
var _sports_court_mat_shared: ShaderMaterial

var _dedup_textures: Dictionary = {} # hash -> Texture2D
var _dedup_shaders: Dictionary = {} # code_md5 -> Shader
var _dedup_materials: Dictionary = {} # sig -> Material
var _mat_uv_mode: Dictionary = {} # Material -> String ("none", "baked_lut", "world_xz_lut", "keep_uv_baked_lut", "face_uv", "face_uv_opos_y", "glass_xy")
var _mat_is_alpha: Dictionary = {} # Material -> bool
var _mat_is_foliage: Dictionary = {} # Material -> bool
var _dedup_tex_idx: int = 0
var _rx_opos_assign: RegEx
var _rx_render_mode: RegEx

# V3: 1 StandardMaterial3D vertex-color dùng chung duy nhất cho mọi StandardMaterial3D đặc không texture
var _shared_vcol_std_mat: StandardMaterial3D
# V3: foliage_super_atlas + 1 _shared_foliage_mat
var _fol_tex_md5: Dictionary = {} # texture instance_id -> md5 key ("" = không gộp được)
var _fol_md5_rect: Dictionary = {} # md5 key -> Rect2i (khung con trong atlas, đã trừ padding)
var _fol_atlas_size: Vector2i = Vector2i(1, 1)
var _fol_atlas_tex: Texture2D
var _shared_foliage_mat: ShaderMaterial
# V4: prop_super_atlas + 1 _shared_prop_std_mat cho StandardMaterial3D có texture <= 512x512 & UV trong [0..1]
var _prop_mat_to_md5: Dictionary = {} # StandardMaterial3D instance_id -> md5 key
var _prop_md5_rect: Dictionary = {} # md5 key -> Rect2i (khung con trong atlas, đã trừ 2px padding)
var _prop_atlas_size: Vector2i = Vector2i(1, 1)
var _prop_atlas_tex: Texture2D
var _shared_prop_std_mat: StandardMaterial3D
var _spatial_tile_count: int = 0


func _init() -> void:
	_rx_opos_assign = RegEx.new()
	_rx_opos_assign.compile("(?m)^(\\s*)opos\\s*=\\s*VERTEX[^;]*;")
	_rx_render_mode = RegEx.new()
	_rx_render_mode.compile("(?m)^\\s*render_mode\\b[^;]*;")
	_run_bake.call_deferred()


func _set_bake_global_float(gname: String, value: float) -> void:
	var g_list: PackedStringArray = PackedStringArray()
	for gn_raw in RenderingServer.global_shader_parameter_get_list():
		g_list.append(String(gn_raw))
	if g_list.has(gname):
		RenderingServer.global_shader_parameter_set(gname, value)
	else:
		RenderingServer.global_shader_parameter_add(gname, RenderingServer.GLOBAL_VAR_TYPE_FLOAT, value)


func _prepare_bake_globals() -> void:
	# Giữ lại buffer nén của PortableCompressedTexture2D để ResourceSaver ghi đủ dữ liệu (chống file rỗng 362 byte).
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	# Không discard dưới nước & không tối ướt khi nướng mọi SubViewport.
	_set_bake_global_float("water_level", -1000.0)
	_set_bake_global_float("wetness", 0.0)


func _next_pow2(v: int) -> int:
	var p: int = 1
	while p < v:
		p <<= 1
	return p


func _clean_baked_dir(abs_baked: String) -> void:
	var dir := DirAccess.open(abs_baked)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname: String = dir.get_next()
	while fname != "":
		if not dir.current_is_dir():
			var low := fname.to_lower()
			if low.ends_with(".res") or low.ends_with(".scn") or low.ends_with(".png") or low.ends_with(".uid") or low.ends_with(".import"):
				dir.remove(fname)
		fname = dir.get_next()
	dir.list_dir_end()


func _verify_saved_texture(save_path: String, expect_w: int, expect_h: int) -> Texture2D:
	var fa := FileAccess.open(save_path, FileAccess.READ)
	if fa == null:
		return null
	var f_len: int = fa.get_length()
	fa.close()
	if not (f_len > 64):
		return null
	var loaded := ResourceLoader.load(save_path, "Texture2D", ResourceLoader.CACHE_MODE_REPLACE) as Texture2D
	if loaded == null:
		return null
	if loaded.get_width() != expect_w or loaded.get_height() != expect_h:
		return null
	var chk_img: Image = loaded.get_image()
	if chk_img == null or chk_img.is_empty():
		return null
	return loaded


func _save_lossless_portable_tex(img: Image, save_path: String) -> Texture2D:
	PortableCompressedTexture2D.set_keep_all_compressed_buffers(true)
	var clean_img: Image = img
	if clean_img.is_compressed():
		clean_img = img.duplicate() as Image
		clean_img.decompress()
	var exp_w: int = clean_img.get_width()
	var exp_h: int = clean_img.get_height()

	# 1. Thử PortableCompressedTexture2D Lossless (giữ buffer nén -> ghi đủ dữ liệu)
	var pct := PortableCompressedTexture2D.new()
	pct.keep_compressed_buffer = true
	pct.create_from_image(clean_img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSLESS)
	var save_err := ResourceSaver.save(pct, save_path)
	if save_err == OK:
		var ok_tex := _verify_saved_texture(save_path, exp_w, exp_h)
		if ok_tex != null:
			return ok_tex
	push_warning("[ULTRA_BAKE] PortableCompressedTexture2D invalid/null (%s, err=%d) -> fallback ImageTexture FLAG_COMPRESS" % [save_path, save_err])

	# 2. Fallback chắc chắn: ImageTexture (ảnh thô lossless) nén Zstd bởi ResourceSaver (hợp lệ cho cả ảnh nhỏ > 64 B)
	var fb_tex: ImageTexture = ImageTexture.create_from_image(clean_img)
	var save_err2 := ResourceSaver.save(fb_tex, save_path, ResourceSaver.FLAG_COMPRESS)
	if save_err2 != OK:
		push_error("[ULTRA_BAKE] Failed saving ImageTexture fallback " + save_path + " err=" + str(save_err2))
		return fb_tex
	var loaded_fb := _verify_saved_texture(save_path, exp_w, exp_h)
	if loaded_fb != null and loaded_fb.get_width() > 0:
		return loaded_fb
	return fb_tex


func _run_bake() -> void:
	var t0_usec := Time.get_ticks_usec()
	print("[ULTRA_BAKE] Starting Cloud AOT Bake V7 for Truong Cao Nguyen...")
	_prepare_bake_globals()

	var abs_baked := ProjectSettings.globalize_path(BAKED_DIR)
	DirAccess.make_dir_recursive_absolute(abs_baked)
	_clean_baked_dir(abs_baked)

	_baked_surf_shader = load(BAKED_SURFACE_SHADER_PATH) as Shader
	_baked_west_shader = load(BAKED_WEST_SHADER_PATH) as Shader
	_proxy_script = load(HEIGHT_PROXY_SCRIPT_PATH) as Script
	if _baked_surf_shader == null or _baked_west_shader == null or _proxy_script == null:
		push_error("[ULTRA_BAKE] Missing required shaders/scripts in tools/ultra_bake/!")
		quit(1)
		return

	# 0. Nạp scene gốc & chờ 16 frame cho toàn bộ @tool _rebuild() sinh xong 100% _gen & snap_to_ground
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

	# 1. Phân loại toàn bộ node render:
	#    - Terrain & CongTrinh -> chunk_meshes + static_multimeshes
	#    - CayXanhTruong & VatPhamNho -> gom nhóm blueprint (count >= 2 -> GPU MultiMeshInstance3D; count == 1 -> chunk_meshes)
	var chunk_meshes: Array[MeshInstance3D] = []
	var static_multimeshes: Array[MultiMeshInstance3D] = []
	var all_scan_meshes: Array[MeshInstance3D] = []
	var char_orig := campus.get_node_or_null("NguoiTest1m7") as Node3D

	for sec_raw in ["Terrain", "CongTrinh"]:
		var section_name := String(sec_raw)
		var sec := campus.get_node_or_null(NodePath(section_name))
		if sec != null:
			_collect_render_nodes(sec, section_name, section_name == "Terrain", chunk_meshes, static_multimeshes)
	for cm in chunk_meshes:
		all_scan_meshes.append(cm)

	var blueprint_groups: Dictionary = {} # bp_sig -> { "sec": String, "nodes": Array[Node3D] }
	var all_cay_xanh_nodes: Array[Node3D] = []
	for inst_sec_raw in ["CayXanhTruong", "VatPhamNho"]:
		var inst_sec_name := String(inst_sec_raw)
		var inst_sec := campus.get_node_or_null(NodePath(inst_sec_name))
		if inst_sec == null:
			continue
		for ch in inst_sec.get_children():
			if not (ch is Node3D) or not (ch as Node3D).visible:
				continue
			var p_node := ch as Node3D
			if inst_sec_name == "CayXanhTruong":
				all_cay_xanh_nodes.append(p_node)
			# Quét mọi MeshInstance3D con để tiền nướng đủ 100% biến thể pattern/course
			var sub_meshes: Array[MeshInstance3D] = []
			var sub_mms: Array[MultiMeshInstance3D] = []
			_collect_render_nodes(p_node, inst_sec_name, false, sub_meshes, sub_mms)
			for sm_i in sub_meshes:
				all_scan_meshes.append(sm_i)
			if sub_meshes.is_empty():
				for smm_i in sub_mms:
					static_multimeshes.append(smm_i)
				continue
			if p_node.global_transform.basis.determinant() < 0.0:
				for sm_neg in sub_meshes:
					chunk_meshes.append(sm_neg)
				for smm_neg in sub_mms:
					static_multimeshes.append(smm_neg)
				continue
			var bp_sig := _compute_prefab_blueprint_sig(p_node, inst_sec_name)
			if not blueprint_groups.has(bp_sig):
				var empty_nodes: Array[Node3D] = []
				blueprint_groups[bp_sig] = {
					"sec": inst_sec_name,
					"nodes": empty_nodes,
				}
			var grp_entry: Dictionary = blueprint_groups[bp_sig]
			(grp_entry["nodes"] as Array[Node3D]).append(p_node)

	var active_bp_groups: Array[Dictionary] = []
	var instanced_prefab_count: int = 0
	var singleton_prefab_count: int = 0
	var bp_keys: Array[String] = []
	for bpk_raw in blueprint_groups:
		bp_keys.append(String(bpk_raw))
	bp_keys.sort()

	for bpk in bp_keys:
		var g_info: Dictionary = blueprint_groups[bpk]
		var g_sec := String(g_info["sec"])
		var g_nodes := g_info["nodes"] as Array[Node3D]
		if g_nodes.size() >= 2:
			active_bp_groups.append({
				"sig": bpk,
				"sec": g_sec,
				"nodes": g_nodes,
			})
			instanced_prefab_count += g_nodes.size()
			# Giữ lại MultiMeshInstance3D con nội bộ (nếu có, vd cỏ INSTANCE_CUSTOM)
			for gn in g_nodes:
				_collect_only_multimeshes(gn, g_sec, static_multimeshes)
		else:
			singleton_prefab_count += g_nodes.size()
			for s_node in g_nodes:
				_collect_render_nodes(s_node, g_sec, false, chunk_meshes, static_multimeshes)

	print("[ULTRA_BAKE] Prefab instancing classification: %d blueprint groups covering %d prefabs (%d singletons -> spatial chunks); chunk_meshes=%d" % [
		active_bp_groups.size(),
		instanced_prefab_count,
		singleton_prefab_count,
		chunk_meshes.size(),
	])

	# 2a. Nướng trực giao Terrain (terrain_albedo.res) & Mặt Sân Thể Thao (sports_court_albedo.res) -> dùng chung baked_west_ground.gdshader
	await _bake_terrain_and_sports_court_textures(chunk_meshes)

	# 2b. Nướng toàn bộ pattern cơ bản + biến thể thực tế -> đóng gói 1 pat_super_atlas.res duy nhất
	var pat_bake_sh := Shader.new()
	pat_bake_sh.code = PAT_BAKE_CANVAS_SHADER
	for p_idx in range(15):
		var key: String = "surf_%02d_c70" % p_idx
		var entry: Dictionary = await _bake_pattern_texture(pat_bake_sh, 0, p_idx, 7.0, -1.0, 0.028, 1.0, Vector2i(256, 256))
		_pat_tex_cache[key] = entry

	await _prebake_scene_material_patterns(all_scan_meshes, pat_bake_sh)
	_build_and_save_pat_super_atlas()

	# 2c. Gộp toàn bộ texture lá cây -> 1 foliage_super_atlas.res + 1 _shared_foliage_mat
	_prebake_foliage_super_atlas(all_scan_meshes)

	# 2d. Gộp toàn bộ texture đạo cụ StandardMaterial3D (<= 512x512, UV [0..1]) -> 1 prop_super_atlas.res + 1 _shared_prop_std_mat
	_prebake_prop_super_atlas(all_scan_meshes)

	_shared_baked_surf_mat = ShaderMaterial.new()
	_shared_baked_surf_mat.shader = _baked_surf_shader
	_shared_baked_surf_mat.set_shader_parameter("pat_atlas", _pat_super_atlas_tex)
	_dedup_materials["__shared_baked_surf__"] = _shared_baked_surf_mat
	_mat_uv_mode[_shared_baked_surf_mat] = "baked_lut"
	_mat_is_alpha[_shared_baked_surf_mat] = false
	_mat_is_foliage[_shared_baked_surf_mat] = false

	_west_ground_tex = await _bake_west_ground_texture()
	_west_mat_shared = ShaderMaterial.new()
	_west_mat_shared.shader = _baked_west_shader
	_west_mat_shared.set_shader_parameter("albedo_tex", _west_ground_tex)
	_west_mat_shared.set_shader_parameter("bounds_min", WEST_MIN)
	_west_mat_shared.set_shader_parameter("bounds_inv_size", Vector2(1.0 / WEST_SIZE.x, 1.0 / WEST_SIZE.y))
	_west_mat_shared.set_shader_parameter("texel", 32.0)
	_dedup_materials["__west_ground__"] = _west_mat_shared
	_mat_uv_mode[_west_mat_shared] = "none"
	_mat_is_alpha[_west_mat_shared] = false
	_mat_is_foliage[_west_mat_shared] = false

	# 3. Tạo cây Ultra Root + Nướng 5 lưới cao độ O(1) + Giữ nhóm va chạm bàn ghế sân chữ L
	var ultra_root := Node3D.new()
	ultra_root.name = "TruongCaoNguyen"

	var cong_trinh_proxy := Node3D.new()
	cong_trinh_proxy.name = "CongTrinh"
	ultra_root.add_child(cong_trinh_proxy)

	_bake_height_proxies(campus, cong_trinh_proxy)
	_bake_furniture_proxies(campus, ultra_root)

	# 4. Dựng các cụm MultiMeshInstance3D (gom cụm thích ứng, đặt tâm cluster_centroid, tắt cast_shadow) + 1 TreeShadowProxies 20-tri/cây
	var instanced_holder := Node3D.new()
	instanced_holder.name = "InstancedBlueprints"
	ultra_root.add_child(instanced_holder)
	_build_blueprint_multimeshes(active_bp_groups, instanced_holder)
	_build_tree_shadow_proxies(all_cay_xanh_nodes, ultra_root)

	# 5. Dựng lưới không gian 4x3 (12 ô đặt tâm cục bộ mi.position = center_pos + Per-Triangle 4-Tier HLOD)
	var chunks_holder := Node3D.new()
	chunks_holder.name = "SpatialChunks"
	ultra_root.add_child(chunks_holder)
	_build_spatial_chunks(chunk_meshes, static_multimeshes, chunks_holder)

	# 6. Chốt & lưu texture Palette LUT float32 7 hàng (palette_lut.res) gắn vào _shared_baked_surf_mat
	_finalize_palette_lut_texture()

	# 7. Đính kèm nhân vật đi bộ 1.70m nguyên bản (PackedScene instance sạch)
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

	# Lưu nhị phân .scn bật FLAG_COMPRESS (nén Zstd bên trong .pck để giảm mạnh RAM MEMFS WASM trên trình duyệt)
	var save_err := ResourceSaver.save(packed_out, OUT_SCN_PATH, ResourceSaver.FLAG_COMPRESS)
	if save_err != OK:
		push_error("[ULTRA_BAKE] ResourceSaver.save failed with error " + str(save_err))
		quit(1)
		return

	var elapsed_ms := float(Time.get_ticks_usec() - t0_usec) / 1000.0
	print("BAKE_STATS nodes_before=%d nodes_after=%d surfaces_before=%d surfaces_after=%d verts_before=%d verts_after=%d unique_mats=%d palette_rows=%d multimesh_nodes=%d multimesh_instances=%d bake_time_ms=%.1f" % [
		int(before_stats["nodes"]),
		int(after_stats["nodes"]),
		int(before_stats["surfaces"]),
		int(after_stats["surfaces"]),
		int(before_stats["verts"]),
		int(after_stats["verts"]),
		_dedup_materials.size(),
		_palette_entries.size(),
		int(after_stats["mm_nodes"]),
		int(after_stats["mm_instances"]),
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
	var mm_nodes := 0
	var mm_instances := 0
	var surfaces := 0
	var verts := 0
	var counted_meshes: Dictionary = {}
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
				mm_nodes += 1
				mm_instances += mmi.multimesh.instance_count
				var mm_mesh := mmi.multimesh.mesh
				var sc_m := mm_mesh.get_surface_count()
				surfaces += sc_m
				var mid := mm_mesh.get_instance_id()
				if not counted_meshes.has(mid):
					counted_meshes[mid] = true
					for sm in range(sc_m):
						var arr_m := mm_mesh.surface_get_arrays(sm)
						if arr_m.size() > Mesh.ARRAY_VERTEX and arr_m[Mesh.ARRAY_VERTEX] is PackedVector3Array:
							verts += (arr_m[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for ch in n.get_children():
			stack.append(ch)
	return {
		"nodes": nodes,
		"mesh_nodes": mesh_nodes,
		"mm_nodes": mm_nodes,
		"mm_instances": mm_instances,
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
	tile_size: Vector2i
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

	return {
		"img": out_img,
		"tile_size": tile_size,
		"atlas_pos": Vector2i.ZERO,
	}


func _build_and_save_pat_super_atlas() -> void:
	var keys: Array[String] = []
	for k_raw in _pat_tex_cache:
		keys.append(String(k_raw))
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ea: Dictionary = _pat_tex_cache[a]
		var eb: Dictionary = _pat_tex_cache[b]
		var sa: Vector2i = ea["tile_size"]
		var sb: Vector2i = eb["tile_size"]
		if sa.y != sb.y:
			return sa.y > sb.y
		if sa.x != sb.x:
			return sa.x > sb.x
		return a < b
	)

	var max_w: int = 2048
	var used_w: int = 256
	var used_h: int = 256
	for _attempt in range(2):
		var cur_x: int = 0
		var cur_y: int = 0
		var shelf_h: int = 0
		used_w = 0
		used_h = 0
		for k in keys:
			var entry: Dictionary = _pat_tex_cache[k]
			var tsz: Vector2i = entry["tile_size"]
			if cur_x > 0 and cur_x + tsz.x > max_w:
				cur_y += shelf_h
				cur_x = 0
				shelf_h = 0
			entry["atlas_pos"] = Vector2i(cur_x, cur_y)
			cur_x += tsz.x
			shelf_h = maxi(shelf_h, tsz.y)
			used_w = maxi(used_w, cur_x)
			used_h = maxi(used_h, cur_y + shelf_h)
		if used_h <= 2048:
			break
		max_w = 4096

	var atlas_w: int = _next_pow2(maxi(256, used_w))
	var atlas_h: int = _next_pow2(maxi(256, used_h))
	var atlas_img := Image.create_empty(atlas_w, atlas_h, false, Image.FORMAT_RGBA8)
	atlas_img.fill(Color(0.5, 0.5, 0.5, 0.0))

	for k in keys:
		var entry: Dictionary = _pat_tex_cache[k]
		var tile_img := entry["img"] as Image
		var tsz: Vector2i = entry["tile_size"]
		var apos: Vector2i = entry["atlas_pos"]
		if tile_img != null:
			if tile_img.get_format() != Image.FORMAT_RGBA8:
				tile_img = tile_img.duplicate() as Image
				tile_img.convert(Image.FORMAT_RGBA8)
			atlas_img.blit_rect(tile_img, Rect2i(Vector2i.ZERO, tsz), apos)

	var atlas_path: String = BAKED_DIR + "/pat_super_atlas.res"
	_pat_super_atlas_tex = _save_lossless_portable_tex(atlas_img, atlas_path)
	print("[ULTRA_BAKE] Packed %d pattern tiles (incl. %d spatial albedo tiles) into pat_super_atlas (%dx%d, used=%dx%d)" % [
		keys.size(), _spatial_tile_count, atlas_w, atlas_h, used_w, used_h
	])


func _finalize_palette_lut_texture() -> void:
	var n_mats: int = maxi(1, _palette_entries.size())
	var lut_w: int = _next_pow2(maxi(16, n_mats))
	var lut_img := Image.create_empty(lut_w, 8, false, Image.FORMAT_RGBA8)
	lut_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for idx in range(_palette_entries.size()):
		var p_info: Dictionary = _palette_entries[idx]
		var r0: Color = p_info["r0"] as Color
		var r1: Color = p_info["r1"] as Color
		var r2: Color = p_info["r2"] as Color
		var r3: Color = p_info["r3"] as Color
		var r4: Color = p_info["r4"] as Color
		var r5: Color = p_info["r5"] as Color
		var r6: Color = p_info["r6"] as Color
		lut_img.set_pixel(idx, 0, Color(clampf(r0.r, 0.0, 1.0), clampf(r0.g, 0.0, 1.0), clampf(r0.b, 0.0, 1.0), clampf(r0.a, 0.0, 1.0)))
		lut_img.set_pixel(idx, 1, Color(clampf(r1.r, 0.0, 1.0), clampf(r1.g, 0.0, 1.0), clampf(r1.b, 0.0, 1.0), clampf(r1.a, 0.0, 1.0)))
		lut_img.set_pixel(idx, 2, Color(clampf(r2.r, 0.0, 1.0), clampf(r2.g, 0.0, 1.0), clampf(r2.b, 0.0, 1.0), clampf(r2.a, 0.0, 1.0)))
		lut_img.set_pixel(idx, 3, Color(clampf(r3.r, 0.0, 1.0), clampf(r3.g, 0.0, 1.0), clampf(r3.b, 0.0, 1.0), clampf(r3.a, 0.0, 1.0)))
		lut_img.set_pixel(idx, 4, Color(clampf(r4.r, 0.0, 1.0), clampf(r4.g, 0.0, 1.0), clampf(r4.b, 0.0, 1.0), clampf(r4.a / 4.0, 0.0, 1.0)))
		var ax: int = clampi(int(round(r5.r)), 0, 65535)
		var ay: int = clampi(int(round(r5.g)), 0, 65535)
		lut_img.set_pixel(idx, 5, Color8(ax >> 8, ax & 255, ay >> 8, ay & 255))
		var tw: int = clampi(int(round(r5.b)), 1, 65535)
		var th: int = clampi(int(round(r5.a)), 1, 65535)
		lut_img.set_pixel(idx, 6, Color8(tw >> 8, tw & 255, th >> 8, th & 255))
		var texel_i: int = clampi(int(round(r6.r)), 1, 255)
		var sm_i: int = clampi(int(round(r6.g)), 0, 255)
		var emit_b: int = 255 if r4.a > 0.001 else 0
		lut_img.set_pixel(idx, 7, Color8(texel_i, sm_i, emit_b, 0))

	var lut_tex := ImageTexture.create_from_image(lut_img)
	var lut_path: String = BAKED_DIR + "/palette_lut.res"
	var save_err := ResourceSaver.save(lut_tex, lut_path)
	if save_err != OK:
		push_error("[ULTRA_BAKE] Failed saving palette_lut.res err=" + str(save_err))
	var loaded_lut := ResourceLoader.load(lut_path, "ImageTexture", ResourceLoader.CACHE_MODE_REPLACE) as ImageTexture
	var final_lut: Texture2D = loaded_lut if loaded_lut != null else lut_tex
	_shared_baked_surf_mat.set_shader_parameter("palette_lut", final_lut)
	print("[ULTRA_BAKE] Built palette_lut.res (%dx8 RGBA8, %d material palettes -> 1 shared ShaderMaterial)" % [
		lut_w, _palette_entries.size()
	])


func _bake_west_ground_texture() -> Texture2D:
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

	var res_path: String = BAKED_DIR + "/west_ground_albedo.res"
	return _save_lossless_portable_tex(img, res_path)


func _inject_at_end_of_vertex_fn(shader_code: String, snippet: String) -> String:
	var v_pos: int = shader_code.find("void vertex")
	if v_pos < 0:
		return shader_code + "\nvoid vertex() {\n\t" + snippet + "\n}\n"
	var open_b: int = shader_code.find("{", v_pos)
	if open_b < 0:
		return shader_code
	var depth: int = 0
	for i in range(open_b, shader_code.length()):
		var ch: String = shader_code.substr(i, 1)
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				return shader_code.substr(0, i) + "\t" + snippet + "\n" + shader_code.substr(i)
	return shader_code


func _bake_topdown_region_texture(
	target_mi: MeshInstance3D,
	surface_idx: int,
	region_min: Vector2,
	region_size: Vector2,
	tex_size: Vector2i,
	save_res_path: String
) -> Texture2D:
	var safe_w: int = maxi(16, tex_size.x)
	var safe_h: int = maxi(16, tex_size.y)
	if target_mi == null or target_mi.mesh == null:
		var empty_fb := Image.create_empty(safe_w, safe_h, false, Image.FORMAT_RGB8)
		empty_fb.fill(Color(0.38, 0.42, 0.34))
		return _save_lossless_portable_tex(empty_fb, save_res_path)

	var src_mesh: Mesh = target_mi.mesh
	var world_aabb: AABB = target_mi.global_transform * src_mesh.get_aabb()
	var max_y: float = maxf(world_aabb.position.y + world_aabb.size.y, 1.0)
	var min_y: float = minf(world_aabb.position.y, -20.0)
	var cx: float = region_min.x + region_size.x * 0.5
	var cz: float = region_min.y + region_size.y * 0.5
	var vp_aspect: float = float(safe_w) / float(safe_h)
	var reg_aspect: float = maxf(region_size.x, 0.001) / maxf(region_size.y, 0.001)
	var x_aspect_fix: float = vp_aspect / reg_aspect

	var bake_mesh := ArrayMesh.new()
	var surf_indices: Array[int] = []
	if surface_idx >= 0 and surface_idx < src_mesh.get_surface_count():
		surf_indices.append(surface_idx)
	else:
		for s_all in range(src_mesh.get_surface_count()):
			surf_indices.append(s_all)

	for s_i in surf_indices:
		if src_mesh.surface_get_primitive_type(s_i) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arr: Array = src_mesh.surface_get_arrays(s_i)
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		bake_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var new_s: int = bake_mesh.get_surface_count() - 1
		var orig_mat: Material = _resolve_surface_material(target_mi, s_i)
		if orig_mat is ShaderMaterial and (orig_mat as ShaderMaterial).shader != null:
			var orig_sm := orig_mat as ShaderMaterial
			var mod_code: String = orig_sm.shader.code
			if _rx_render_mode.search(mod_code) != null:
				mod_code = _rx_render_mode.sub(mod_code, SPATIAL_BAKE_RENDER_MODE, true)
			else:
				mod_code = mod_code.replace("shader_type spatial;", "shader_type spatial;\n" + SPATIAL_BAKE_RENDER_MODE)
			if absf(x_aspect_fix - 1.0) > 1e-5:
				var clip_fix: String = "vec4 _uvp = PROJECTION_MATRIX * VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX, 1.0); POSITION = vec4(_uvp.x * %.8f, _uvp.y, _uvp.z, _uvp.w);" % x_aspect_fix
				mod_code = _inject_at_end_of_vertex_fn(mod_code, clip_fix)
			var tmp_sh := Shader.new()
			tmp_sh.code = mod_code
			var tmp_mat := ShaderMaterial.new()
			tmp_mat.shader = tmp_sh
			var u_list: Array = orig_sm.shader.get_shader_uniform_list()
			for u_raw in u_list:
				if not (u_raw is Dictionary):
					continue
				var u_info: Dictionary = u_raw
				var uname: String = String(u_info.get("name", ""))
				if uname == "":
					continue
				var uval: Variant = orig_sm.get_shader_parameter(uname)
				if uval != null:
					tmp_mat.set_shader_parameter(uname, uval)
			bake_mesh.surface_set_material(new_s, tmp_mat)
		elif orig_mat != null:
			bake_mesh.surface_set_material(new_s, orig_mat)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(safe_w, safe_h)
	vp.disable_3d = false
	vp.transparent_bg = false
	vp.use_hdr_2d = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var b_env := Environment.new()
	b_env.background_mode = Environment.BG_COLOR
	b_env.background_color = Color.BLACK
	b_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	b_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	b_env.ambient_light_energy = 0.0
	b_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	b_env.glow_enabled = false
	b_env.fog_enabled = false
	b_env.adjustment_enabled = false
	var we := WorldEnvironment.new()
	we.environment = b_env
	vp.add_child(we)

	var bake_mi := MeshInstance3D.new()
	bake_mi.mesh = bake_mesh
	bake_mi.transform = target_mi.global_transform
	bake_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bake_mi.extra_cull_margin = 16384.0
	vp.add_child(bake_mi)

	var cam_b := Camera3D.new()
	cam_b.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam_b.keep_aspect = Camera3D.KEEP_HEIGHT
	cam_b.size = maxf(region_size.y, 0.1)
	cam_b.near = 0.1
	cam_b.far = maxf(250.0, (max_y + 25.0) - min_y + 60.0)
	vp.add_child(cam_b)
	root.add_child(vp)

	cam_b.look_at_from_position(
		Vector3(cx, max_y + 25.0, cz),
		Vector3(cx, 0.0, cz),
		Vector3(0.0, 0.0, -1.0)
	)

	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var raw_img: Image = vp.get_texture().get_image()
	vp.queue_free()

	if raw_img == null or raw_img.is_empty():
		raw_img = Image.create_empty(safe_w, safe_h, false, Image.FORMAT_RGB8)
		raw_img.fill(Color(0.38, 0.42, 0.34))
	else:
		if raw_img.is_compressed():
			raw_img.decompress()
		if raw_img.get_format() != Image.FORMAT_RGB8:
			raw_img.convert(Image.FORMAT_RGB8)

	return _save_lossless_portable_tex(raw_img, save_res_path)


func _bake_terrain_and_sports_court_textures(meshes: Array[MeshInstance3D]) -> void:
	var baked_terrain: bool = false
	var baked_court: bool = false
	var court_targets: Array[Dictionary] = []

	for mi in meshes:
		if mi.mesh == null:
			continue
		var sc: int = mi.mesh.get_surface_count()
		for s in range(sc):
			var mat := _resolve_surface_material(mi, s)
			if not (mat is ShaderMaterial):
				continue
			var sm := mat as ShaderMaterial
			if sm.shader == null:
				continue
			var rpath: String = sm.shader.resource_path
			var code: String = sm.shader.code
			if not baked_terrain and rpath.ends_with("terrain.gdshader"):
				var w_aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
				var ter_min := Vector2(w_aabb.position.x, w_aabb.position.z)
				var ter_size := Vector2(maxf(w_aabb.size.x, 1.0), maxf(w_aabb.size.z, 1.0))
				var ter_res_path: String = BAKED_DIR + "/terrain_albedo.res"
				var ter_tex: Texture2D = await _bake_topdown_region_texture(
					mi, -1, ter_min, ter_size, TERRAIN_TEX_SIZE, ter_res_path
				)
				_terrain_albedo_tex = ter_tex
				_terrain_mat_shared = ShaderMaterial.new()
				_terrain_mat_shared.shader = _baked_west_shader
				_terrain_mat_shared.set_shader_parameter("albedo_tex", _terrain_albedo_tex)
				_terrain_mat_shared.set_shader_parameter("bounds_min", ter_min)
				_terrain_mat_shared.set_shader_parameter("bounds_inv_size", Vector2(1.0 / ter_size.x, 1.0 / ter_size.y))
				_terrain_mat_shared.set_shader_parameter("texel", 32.0)
				_dedup_materials["__terrain_baked__"] = _terrain_mat_shared
				_mat_uv_mode[_terrain_mat_shared] = "none"
				_mat_is_alpha[_terrain_mat_shared] = false
				_mat_is_foliage[_terrain_mat_shared] = false
				_raw_mat_info_cache[_terrain_mat_shared.get_instance_id()] = {
					"mat": _terrain_mat_shared,
					"lut_id": -1,
					"uv_mode": "none",
				}
				if mi.material_override != null:
					mi.material_override = _terrain_mat_shared
				else:
					mi.set_surface_override_material(s, _terrain_mat_shared)
				baked_terrain = true
				print("[ULTRA_BAKE] Baked Terrain top-down albedo -> terrain_albedo.res (%dx%d, bounds=%s..%s)" % [
					TERRAIN_TEX_SIZE.x, TERRAIN_TEX_SIZE.y, str(ter_min), str(ter_min + ter_size)
				])
			elif code.contains("vec2 court_pat("):
				court_targets.append({"mi": mi, "s": s})

	if not court_targets.is_empty():
		var first_ct: Dictionary = court_targets[0]
		var ct_mi: MeshInstance3D = first_ct["mi"] as MeshInstance3D
		var ct_s: int = int(first_ct["s"])
		var sc_res_path: String = BAKED_DIR + "/sports_court_albedo.res"
		var sc_tex: Texture2D = await _bake_topdown_region_texture(
			ct_mi, ct_s, SPORTS_COURT_MIN, SPORTS_COURT_SIZE, SPORTS_COURT_TEX_SIZE, sc_res_path
		)
		_sports_court_albedo_tex = sc_tex
		_sports_court_mat_shared = ShaderMaterial.new()
		_sports_court_mat_shared.shader = _baked_west_shader
		_sports_court_mat_shared.set_shader_parameter("albedo_tex", _sports_court_albedo_tex)
		_sports_court_mat_shared.set_shader_parameter("bounds_min", SPORTS_COURT_MIN)
		_sports_court_mat_shared.set_shader_parameter("bounds_inv_size", Vector2(1.0 / SPORTS_COURT_SIZE.x, 1.0 / SPORTS_COURT_SIZE.y))
		_sports_court_mat_shared.set_shader_parameter("texel", 32.0)
		_dedup_materials["__sports_court_baked__"] = _sports_court_mat_shared
		_mat_uv_mode[_sports_court_mat_shared] = "none"
		_mat_is_alpha[_sports_court_mat_shared] = false
		_mat_is_foliage[_sports_court_mat_shared] = false
		_raw_mat_info_cache[_sports_court_mat_shared.get_instance_id()] = {
			"mat": _sports_court_mat_shared,
			"lut_id": -1,
			"uv_mode": "none",
		}
		for ct_entry in court_targets:
			var t_mi: MeshInstance3D = ct_entry["mi"] as MeshInstance3D
			var t_s: int = int(ct_entry["s"])
			if t_mi.material_override != null:
				t_mi.material_override = _sports_court_mat_shared
			else:
				t_mi.set_surface_override_material(t_s, _sports_court_mat_shared)
		baked_court = true
		print("[ULTRA_BAKE] Baked Sports Court top-down albedo -> sports_court_albedo.res (%dx%d, surfaces=%d)" % [
			SPORTS_COURT_TEX_SIZE.x, SPORTS_COURT_TEX_SIZE.y, court_targets.size()
		])
	if not baked_terrain or not baked_court:
		print("[ULTRA_BAKE] Top-down region status: baked_terrain=%s baked_court=%s" % [str(baked_terrain), str(baked_court)])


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


const SCALE_OR_SEED_PROPS := {
	"seed_val": true,
	"seed": true,
	"random_seed": true,
	"snap_to_ground": true,
	"tree_height": true,
	"canopy_radius": true,
	"bush_height": true,
	"trunk_radius": true,
	"total_height": true,
	"post_height": true,
	"bench_length": true,
	"length_x": true,
	"depth_z": true,
}


func _collect_render_nodes(
	node: Node,
	section_tag: String,
	is_ground_sub: bool,
	out_meshes: Array[MeshInstance3D],
	out_mm: Array[MultiMeshInstance3D]
) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	var cur_ground: bool = is_ground_sub or (String(node.name) == "KhungSanDuong")
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			mi.set_meta("_ultra_sec", section_tag)
			mi.set_meta("_ultra_ground", cur_ground)
			out_meshes.append(mi)
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
			mmi.set_meta("_ultra_sec", section_tag)
			out_mm.append(mmi)
	for ch in node.get_children():
		_collect_render_nodes(ch, section_tag, cur_ground, out_meshes, out_mm)


func _collect_only_multimeshes(
	node: Node,
	section_tag: String,
	out_mm: Array[MultiMeshInstance3D]
) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh != null and mmi.multimesh.instance_count > 0:
			mmi.set_meta("_ultra_sec", section_tag)
			out_mm.append(mmi)
	for ch in node.get_children():
		_collect_only_multimeshes(ch, section_tag, out_mm)


func _compute_prefab_blueprint_sig(p_node: Node3D, section_tag: String) -> String:
	var spath: String = p_node.scene_file_path
	var scr_v: Variant = p_node.get_script()
	var scr_path: String = (scr_v as Script).resource_path if (scr_v is Script) else ""
	var parts: PackedStringArray = PackedStringArray()
	var plist: Array = p_node.get_property_list()
	for p_raw in plist:
		if not (p_raw is Dictionary):
			continue
		var p_info: Dictionary = p_raw
		var usage: int = int(p_info.get("usage", 0))
		if (usage & PROPERTY_USAGE_STORAGE) == 0 or (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0:
			continue
		var pname: String = String(p_info.get("name", ""))
		if pname == "" or pname.begins_with("_") or SCALE_OR_SEED_PROPS.has(pname):
			continue
		var val: Variant = p_node.get(pname)
		var val_s: String = ""
		if val is float:
			val_s = "%.4f" % float(val)
		elif val is Resource:
			val_s = (val as Resource).resource_path
		else:
			val_s = var_to_str(val)
		parts.append(pname + "=" + val_s)
	parts.sort()
	return "%s|%s|%s|%s" % [section_tag, spath, scr_path, "|".join(parts)]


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


func _classify_spatial_albedo_shader(sm: ShaderMaterial) -> Dictionary:
	if sm == null or sm.shader == null:
		return {}
	var rpath: String = sm.shader.resource_path
	if rpath.ends_with("terrain.gdshader") or rpath.ends_with("surface.gdshader") or rpath.begins_with("res://hd2d/") or rpath.begins_with("res://tools/ultra_bake/"):
		return {}
	var code: String = sm.shader.code
	if (
		code.contains("ALPHA_SCISSOR_THRESHOLD")
		or code.contains("blend_mix")
		or code.contains("v_slab_rect")
		or code.contains("dt_vert = sd_box")
		or code.contains("dist_trail = min")
		or code.contains("vec2 court_pat(")
		or code.contains("vec2 pat_metal(")
		or code.contains("INSTANCE_CUSTOM")
	):
		return {}

	var tag: String = ""
	var tile_dim: int = 256
	var use_vertical_xy: bool = false
	var keep_world_xz: bool = false
	var out_uv_mode: String = "baked_lut"
	var def_rough: float = 0.80
	var def_spec: float = 0.24

	if code.contains("vec4 paver_eval("):
		tag = "sp_paver"
		tile_dim = clampi(int(round(maxf(_float_param(sm, "tile_px", 13.0), 8.0))) * 20, 128, 384)
		use_vertical_xy = false
		def_rough = 0.74
		def_spec = 0.28
	elif code.contains("vec4 hex_eval("):
		tag = "sp_hex"
		tile_dim = 256
		use_vertical_xy = false
		def_rough = 0.84
		def_spec = 0.20
	elif code.contains("uniform int mode =") and code.contains("vec4 eval_pat("):
		tag = "sp_arch"
		var course_a: float = maxf(_float_param(sm, "course", 12.8), 4.0)
		var c_i: int = maxi(4, int(round(course_a)))
		tile_dim = clampi(maxi(4, int(round(256.0 / float(c_i)))) * c_i, 128, 320)
		use_vertical_xy = false
		def_rough = 0.38
		def_spec = 0.48
	elif code.contains("vec4 eval_flora_pat("):
		var pat_f: int = _int_param(sm, "pattern", 30)
		tag = "sp_flora_%02d" % pat_f
		if pat_f == 30:
			var rp: float = maxf(_float_param(sm, "ring_step", 3.5), 2.5)
			var mult: int = maxi(16, int(round(252.0 / rp)))
			tile_dim = clampi(int(round(float(mult) * rp)), 128, 320)
			use_vertical_xy = true
		else:
			tile_dim = 256
			use_vertical_xy = false
		def_rough = 0.82
		def_spec = 0.22
	elif code.contains("leaf_density1"):
		tag = "sp_soil_leaf"
		tile_dim = 256
		use_vertical_xy = false
		keep_world_xz = true
		out_uv_mode = "world_xz_lut"
		def_rough = 0.92
		def_spec = 0.08
	elif code.contains("uniform float slab_size"):
		tag = "sp_road_slab"
		var tex_r: float = maxf(_float_param(sm, "texel", 32.0), 1.0)
		var slab_m: float = maxf(_float_param(sm, "slab_size", 2.8), 0.25)
		var course_r: float = slab_m * tex_r
		tile_dim = _compute_pattern_tile_size(course_r).x
		use_vertical_xy = false
		keep_world_xz = true
		out_uv_mode = "world_xz_lut"
		def_rough = 0.94
		def_spec = 0.06
	elif code.contains("vec3 sw_tile_pat("):
		tag = "sp_sw_tile"
		var tex_sw: float = maxf(_float_param(sm, "texel", 32.0), 1.0)
		var tsz_m: float = maxf(_float_param(sm, "tile_size", 0.463333), 0.10)
		var step_px: float = maxf(tsz_m * tex_sw, 4.0)
		var mult_sw: int = maxi(4, int(round(256.0 / step_px)))
		tile_dim = clampi(int(round(float(mult_sw) * step_px)), 128, 384)
		use_vertical_xy = false
		keep_world_xz = true
		out_uv_mode = "world_xz_lut"
		def_rough = 0.80
		def_spec = 0.18
	elif code.contains("hex_sample("):
		tag = "sp_west_hex"
		tile_dim = 256
		use_vertical_xy = false
		keep_world_xz = true
		out_uv_mode = "world_xz_lut"
		def_rough = 0.90
		def_spec = 0.08
	elif code.contains("vec2 uv = face_uv(opos, onrm);") or code.contains("floor(wpos.xz * texel)"):
		var uses_direct_face_uv: bool = code.contains("vec2 uv = face_uv(opos, onrm);")
		tag = "sp_gen_" + code.md5_text().substr(0, 8)
		use_vertical_xy = false
		if uses_direct_face_uv:
			keep_world_xz = false
			out_uv_mode = "baked_lut"
			if code.contains("uniform float joint_step"):
				tile_dim = _compute_pattern_tile_size(maxf(_float_param(sm, "joint_step", 28.0), 4.0)).x
			elif code.contains("uniform float course"):
				tile_dim = _compute_pattern_tile_size(maxf(_float_param(sm, "course", 16.0), 4.0)).x
			else:
				tile_dim = 256
		else:
			keep_world_xz = true
			out_uv_mode = "world_xz_lut"
			if code.contains("uniform float slab_size"):
				var crs_w: float = maxf(_float_param(sm, "slab_size", 2.8), 0.25) * maxf(_float_param(sm, "texel", 32.0), 1.0)
				tile_dim = _compute_pattern_tile_size(crs_w).x
			else:
				tile_dim = 256
		def_rough = 0.82
		def_spec = 0.18
	else:
		return {}

	var u_list: Array = sm.shader.get_shader_uniform_list()
	var kv_parts: PackedStringArray = PackedStringArray()
	for u_raw in u_list:
		if not (u_raw is Dictionary):
			continue
		var u_info: Dictionary = u_raw
		var uname: String = String(u_info.get("name", ""))
		if uname == "" or SPATIAL_KEY_SKIP.has(uname):
			continue
		var val: Variant = sm.get_shader_parameter(uname)
		var val_s: String = ""
		if val is Color:
			var vc: Color = val as Color
			val_s = "%.4f,%.4f,%.4f,%.4f" % [vc.r, vc.g, vc.b, vc.a]
		elif val is Vector3:
			var vv: Vector3 = val as Vector3
			val_s = "%.4f,%.4f,%.4f,1.0000" % [vv.x, vv.y, vv.z]
		elif val is float or val is int:
			val_s = "%.4f" % float(val)
		else:
			val_s = var_to_str(val)
		kv_parts.append(uname + "=" + val_s)
	kv_parts.sort()
	var p_hash: String = ("|".join(kv_parts)).md5_text().substr(0, 12)
	var mode_tag: String = "wxz" if keep_world_xz else ("xy" if use_vertical_xy else "xz")
	var pat_key: String = "%s_%d_%s_%s" % [tag, tile_dim, mode_tag, p_hash]
	return {
		"key": pat_key,
		"tile_dim": tile_dim,
		"use_vertical_xy": use_vertical_xy,
		"keep_world_xz": keep_world_xz,
		"uv_mode": out_uv_mode,
		"def_rough": def_rough,
		"def_spec": def_spec,
	}


func _bake_spatial_shader_albedo_tile(
	sm: ShaderMaterial,
	tile_dim: int,
	use_vertical_xy: bool,
	keep_world_xz: bool = false
) -> Image:
	var texel_v: float = maxf(_float_param(sm, "texel", 32.0), 1.0)
	var span_m: float = float(tile_dim) / texel_v

	var mod_code: String = sm.shader.code
	if _rx_render_mode.search(mod_code) != null:
		mod_code = _rx_render_mode.sub(mod_code, SPATIAL_BAKE_RENDER_MODE, true)
	else:
		mod_code = mod_code.replace("shader_type spatial;", "shader_type spatial;\n" + SPATIAL_BAKE_RENDER_MODE)
	if not keep_world_xz:
		mod_code = mod_code.replace("wpos.xz", "vec2(4.2, 7.1)")
	mod_code = mod_code.replace("wpos.y", "1.5")

	var tmp_sh := Shader.new()
	tmp_sh.code = mod_code
	var tmp_mat := ShaderMaterial.new()
	tmp_mat.shader = tmp_sh
	var u_list: Array = sm.shader.get_shader_uniform_list()
	for u_raw in u_list:
		if not (u_raw is Dictionary):
			continue
		var u_info: Dictionary = u_raw
		var uname: String = String(u_info.get("name", ""))
		if uname == "":
			continue
		var uval: Variant = sm.get_shader_parameter(uname)
		if uval != null:
			tmp_mat.set_shader_parameter(uname, uval)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(tmp_mat)
	if use_vertical_xy:
		var n_xy := Vector3(0.0, 0.0, 1.0)
		var v00 := Vector3(0.0, 0.0, 0.0)
		var v10 := Vector3(span_m, 0.0, 0.0)
		var v11 := Vector3(span_m, span_m, 0.0)
		var v01 := Vector3(0.0, span_m, 0.0)
		for vp_i in [v00, v10, v11, v00, v11, v01]:
			st.set_normal(n_xy)
			st.set_color(Color.WHITE)
			st.add_vertex(vp_i as Vector3)
	else:
		var n_xz := Vector3(0.0, 1.0, 0.0)
		var q_y: float = 0.0 if keep_world_xz else 0.5
		var h00 := Vector3(0.0, q_y, 0.0)
		var h10 := Vector3(span_m, q_y, 0.0)
		var h11 := Vector3(span_m, q_y, span_m)
		var h01 := Vector3(0.0, q_y, span_m)
		for hp_i in [h00, h11, h10, h00, h01, h11]:
			st.set_normal(n_xz)
			st.set_color(Color.WHITE)
			st.add_vertex(hp_i as Vector3)
	var quad_mesh: ArrayMesh = st.commit()

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.size = Vector2i(tile_dim, tile_dim)
	vp.disable_3d = false
	vp.transparent_bg = false
	vp.use_hdr_2d = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	var b_env := Environment.new()
	b_env.background_mode = Environment.BG_COLOR
	b_env.background_color = Color.BLACK
	b_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	b_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	b_env.ambient_light_energy = 0.0
	b_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	b_env.glow_enabled = false
	b_env.fog_enabled = false
	b_env.adjustment_enabled = false
	var we := WorldEnvironment.new()
	we.environment = b_env
	vp.add_child(we)

	var q_mi := MeshInstance3D.new()
	q_mi.mesh = quad_mesh
	q_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vp.add_child(q_mi)

	var cam_b := Camera3D.new()
	cam_b.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam_b.keep_aspect = Camera3D.KEEP_HEIGHT
	cam_b.size = span_m
	cam_b.near = 0.1
	cam_b.far = 20.0
	vp.add_child(cam_b)
	root.add_child(vp)

	if use_vertical_xy:
		cam_b.look_at_from_position(
			Vector3(span_m * 0.5, span_m * 0.5, 5.0),
			Vector3(span_m * 0.5, span_m * 0.5, 0.0),
			Vector3(0.0, 1.0, 0.0)
		)
	else:
		cam_b.look_at_from_position(
			Vector3(span_m * 0.5, 5.0, span_m * 0.5),
			Vector3(span_m * 0.5, 0.0, span_m * 0.5),
			Vector3(0.0, 0.0, -1.0)
		)

	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw

	var raw_img: Image = vp.get_texture().get_image()
	vp.queue_free()

	if raw_img != null and raw_img.get_width() == tile_dim and raw_img.get_height() == tile_dim:
		if raw_img.is_compressed():
			raw_img.decompress()
		if raw_img.get_format() != Image.FORMAT_RGBA8:
			raw_img.convert(Image.FORMAT_RGBA8)
		return raw_img

	var fb_img := Image.create_empty(tile_dim, tile_dim, false, Image.FORMAT_RGBA8)
	fb_img.fill(Color(0.55, 0.52, 0.48, 1.0))
	return fb_img


func _prebake_scene_material_patterns(meshes: Array[MeshInstance3D], pat_bake_sh: Shader) -> void:
	var seen_requests: Dictionary = {}
	var spatial_requests: Dictionary = {}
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
			elif code.contains("vec2 pat_metal("):
				var key_m: String = "ext_23_c160"
				if not _pat_tex_cache.has(key_m) and not seen_requests.has(key_m):
					seen_requests[key_m] = {"family": 2, "pat": 23, "crs": 16.0, "jstep": -1.0, "agg": 0.028, "bump": 1.0}
			else:
				var sp_cls: Dictionary = _classify_spatial_albedo_shader(sm)
				if not sp_cls.is_empty():
					var sp_key: String = String(sp_cls["key"])
					if not _pat_tex_cache.has(sp_key) and not spatial_requests.has(sp_key):
						spatial_requests[sp_key] = {
							"sm": sm,
							"tile_dim": int(sp_cls["tile_dim"]),
							"use_vertical_xy": bool(sp_cls["use_vertical_xy"]),
							"keep_world_xz": bool(sp_cls["keep_world_xz"]),
						}

	for rk_raw in seen_requests:
		var req_key := String(rk_raw)
		var req: Dictionary = seen_requests[req_key]
		var fam: int = int(req["family"])
		var pat_i: int = int(req["pat"])
		var crs_f: float = float(req["crs"])
		var jst_f: float = float(req["jstep"])
		var step_for_tile := (jst_f if jst_f >= 0.0 else crs_f) if fam == 1 else (crs_f if pat_i in [1, 13, 14, 22, 24, 25] else 0.0)
		var tsize := _compute_pattern_tile_size(step_for_tile)
		var baked_entry: Dictionary = await _bake_pattern_texture(
			pat_bake_sh,
			fam,
			pat_i,
			crs_f,
			jst_f,
			float(req["agg"]),
			float(req["bump"]),
			tsize
		)
		_pat_tex_cache[req_key] = baked_entry

	var sp_keys: Array[String] = []
	for sk_raw in spatial_requests:
		sp_keys.append(String(sk_raw))
	sp_keys.sort()
	_spatial_tile_count = sp_keys.size()
	for sp_k in sp_keys:
		var sp_req: Dictionary = spatial_requests[sp_k]
		var sp_sm: ShaderMaterial = sp_req["sm"] as ShaderMaterial
		var sp_dim: int = int(sp_req["tile_dim"])
		var sp_vxy: bool = bool(sp_req["use_vertical_xy"])
		var sp_kwxz: bool = bool(sp_req.get("keep_world_xz", false))
		var sp_img: Image = await _bake_spatial_shader_albedo_tile(sp_sm, sp_dim, sp_vxy, sp_kwxz)
		_pat_tex_cache[sp_k] = {
			"img": sp_img,
			"tile_size": Vector2i(sp_dim, sp_dim),
			"atlas_pos": Vector2i.ZERO,
		}


func _is_mergeable_foliage_shader_mat(sm: ShaderMaterial) -> bool:
	if sm == null or sm.shader == null:
		return false
	var rpath: String = sm.shader.resource_path
	var code: String = sm.shader.code
	if rpath.ends_with("grass.gdshader") or code.contains("INSTANCE_CUSTOM"):
		return false
	if rpath.ends_with("foliage.gdshader"):
		return sm.get_shader_parameter("atlas") is Texture2D
	if code.contains("uniform sampler2D atlas") and code.contains("ALPHA_SCISSOR_THRESHOLD") and code.contains("cull_disabled"):
		return sm.get_shader_parameter("atlas") is Texture2D
	return false


func _register_foliage_sub_texture(tex: Texture2D, entries_by_md5: Dictionary) -> String:
	if tex == null:
		return ""
	var tid: int = tex.get_instance_id()
	if _fol_tex_md5.has(tid):
		return String(_fol_tex_md5[tid])
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_fol_tex_md5[tid] = ""
		return ""
	var clean_img: Image = img.duplicate() as Image
	if clean_img.is_compressed():
		clean_img.decompress()
	if clean_img.get_format() != Image.FORMAT_RGBA8:
		clean_img.convert(Image.FORMAT_RGBA8)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(clean_img.get_data())
	var md5_key: String = "%dx%d_%s" % [clean_img.get_width(), clean_img.get_height(), ctx.finish().hex_encode()]
	_fol_tex_md5[tid] = md5_key
	if not entries_by_md5.has(md5_key):
		entries_by_md5[md5_key] = {
			"img": clean_img,
			"size": Vector2i(clean_img.get_width(), clean_img.get_height()),
		}
	return md5_key


func _prebake_foliage_super_atlas(meshes: Array[MeshInstance3D]) -> void:
	var entries_by_md5: Dictionary = {}
	for mi in meshes:
		if mi.mesh == null:
			continue
		var sc: int = mi.mesh.get_surface_count()
		for s in range(sc):
			var mat := _resolve_surface_material(mi, s)
			if not (mat is ShaderMaterial):
				continue
			var sm := mat as ShaderMaterial
			if not _is_mergeable_foliage_shader_mat(sm):
				continue
			var ftex := sm.get_shader_parameter("atlas") as Texture2D
			_register_foliage_sub_texture(ftex, entries_by_md5)

	if entries_by_md5.is_empty():
		return

	var keys: Array[String] = []
	for k_raw in entries_by_md5:
		keys.append(String(k_raw))
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ea: Dictionary = entries_by_md5[a]
		var eb: Dictionary = entries_by_md5[b]
		var sa: Vector2i = ea["size"]
		var sb: Vector2i = eb["size"]
		if sa.y != sb.y:
			return sa.y > sb.y
		if sa.x != sb.x:
			return sa.x > sb.x
		return a < b
	)

	var max_w: int = 1024
	var used_w: int = 64
	var used_h: int = 64
	for _attempt in range(3):
		var cur_x: int = 0
		var cur_y: int = 0
		var shelf_h: int = 0
		used_w = 0
		used_h = 0
		for k in keys:
			var entry: Dictionary = entries_by_md5[k]
			var sz: Vector2i = entry["size"]
			var cell_w: int = sz.x + FOLIAGE_ATLAS_PAD * 2
			var cell_h: int = sz.y + FOLIAGE_ATLAS_PAD * 2
			if cur_x > 0 and cur_x + cell_w > max_w:
				cur_y += shelf_h
				cur_x = 0
				shelf_h = 0
			_fol_md5_rect[k] = Rect2i(cur_x + FOLIAGE_ATLAS_PAD, cur_y + FOLIAGE_ATLAS_PAD, sz.x, sz.y)
			cur_x += cell_w
			shelf_h = maxi(shelf_h, cell_h)
			used_w = maxi(used_w, cur_x)
			used_h = maxi(used_h, cur_y + shelf_h)
		if used_h <= max_w:
			break
		max_w *= 2

	var atlas_w: int = _next_pow2(maxi(64, used_w))
	var atlas_h: int = _next_pow2(maxi(64, used_h))
	_fol_atlas_size = Vector2i(atlas_w, atlas_h)
	var fol_img := Image.create_empty(atlas_w, atlas_h, false, Image.FORMAT_RGBA8)
	fol_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for k in keys:
		var entry: Dictionary = entries_by_md5[k]
		var sub_img: Image = entry["img"] as Image
		var dst_rect: Rect2i = _fol_md5_rect[k]
		fol_img.blit_rect(sub_img, Rect2i(Vector2i.ZERO, dst_rect.size), dst_rect.position)

	var fol_path: String = BAKED_DIR + "/foliage_super_atlas.res"
	_fol_atlas_tex = _save_lossless_portable_tex(fol_img, fol_path)

	var fol_sh := Shader.new()
	fol_sh.code = BAKED_FOLIAGE_SHADER_CODE
	_shared_foliage_mat = ShaderMaterial.new()
	_shared_foliage_mat.shader = fol_sh
	_shared_foliage_mat.set_shader_parameter("atlas", _fol_atlas_tex)
	_dedup_materials["__shared_foliage__"] = _shared_foliage_mat
	_mat_uv_mode[_shared_foliage_mat] = "foliage_atlas"
	_mat_is_alpha[_shared_foliage_mat] = false
	_mat_is_foliage[_shared_foliage_mat] = true
	print("[ULTRA_BAKE] Packed %d foliage sub-atlases (2px transparent pad) into foliage_super_atlas (%dx%d, used=%dx%d)" % [
		keys.size(), atlas_w, atlas_h, used_w, used_h
	])


func _prebake_prop_super_atlas(meshes: Array[MeshInstance3D]) -> void:
	var candidate_mats: Dictionary = {} # mat_iid -> StandardMaterial3D
	var disqualified_mats: Dictionary = {} # mat_iid -> true

	for mi in meshes:
		if mi.mesh == null:
			continue
		var mesh := mi.mesh
		var sc: int = mesh.get_surface_count()
		for s in range(sc):
			if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := _resolve_surface_material(mi, s)
			if not (mat is StandardMaterial3D):
				continue
			var std := mat as StandardMaterial3D
			var mid: int = std.get_instance_id()
			if disqualified_mats.has(mid):
				continue
			if (
				std.albedo_texture == null
				or std.cull_mode != BaseMaterial3D.CULL_BACK
				or std.emission_enabled
				or std.uv1_triplanar
				or (
					std.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
					and std.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				)
			):
				disqualified_mats[mid] = true
				continue

			var t_img: Image = std.albedo_texture.get_image()
			if t_img == null or t_img.is_empty() or t_img.get_width() <= 0 or t_img.get_height() <= 0 or t_img.get_width() > 512 or t_img.get_height() > 512:
				disqualified_mats[mid] = true
				continue

			var arrays: Array = mesh.surface_get_arrays(s)
			if arrays.size() > Mesh.ARRAY_TEX_UV and (arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array):
				var uvs := arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array
				if not uvs.is_empty():
					var uv_sc := Vector2(std.uv1_scale.x, std.uv1_scale.y)
					var uv_of := Vector2(std.uv1_offset.x, std.uv1_offset.y)
					var min_u: float = INF
					var max_u: float = -INF
					var min_v: float = INF
					var max_v: float = -INF
					var has_idx: bool = arrays.size() > Mesh.ARRAY_INDEX and (arrays[Mesh.ARRAY_INDEX] is PackedInt32Array) and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty()
					if has_idx:
						var idxs := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
						for vi in idxs:
							if vi >= 0 and vi < uvs.size():
								var uv_p: Vector2 = uvs[vi] * uv_sc + uv_of
								min_u = minf(min_u, uv_p.x)
								max_u = maxf(max_u, uv_p.x)
								min_v = minf(min_v, uv_p.y)
								max_v = maxf(max_v, uv_p.y)
					else:
						for uv_raw in uvs:
							var uv_p2: Vector2 = uv_raw * uv_sc + uv_of
							min_u = minf(min_u, uv_p2.x)
							max_u = maxf(max_u, uv_p2.x)
							min_v = minf(min_v, uv_p2.y)
							max_v = maxf(max_v, uv_p2.y)
					if min_u < -0.02 or max_u > 1.02 or min_v < -0.02 or max_v > 1.02:
						disqualified_mats[mid] = true
						if candidate_mats.has(mid):
							candidate_mats.erase(mid)
						continue

			candidate_mats[mid] = std

	if candidate_mats.is_empty():
		return

	var entries_by_md5: Dictionary = {}
	for mid_raw in candidate_mats:
		var mid_k: int = int(mid_raw)
		if disqualified_mats.has(mid_k):
			continue
		var std_m: StandardMaterial3D = candidate_mats[mid_k] as StandardMaterial3D
		var raw_img: Image = std_m.albedo_texture.get_image()
		if raw_img == null or raw_img.is_empty():
			continue
		var clean_img: Image = raw_img.duplicate() as Image
		if clean_img.is_compressed():
			clean_img.decompress()
		var force_opaque: bool = (std_m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED)
		var had_alpha: bool = (clean_img.detect_alpha() != Image.ALPHA_NONE)
		if clean_img.get_format() != Image.FORMAT_RGBA8:
			clean_img.convert(Image.FORMAT_RGBA8)
		if force_opaque and had_alpha:
			var pdata: PackedByteArray = clean_img.get_data()
			var n_px: int = clean_img.get_width() * clean_img.get_height()
			for p_i in range(n_px):
				pdata[p_i * 4 + 3] = 255
			clean_img = Image.create_from_data(clean_img.get_width(), clean_img.get_height(), false, Image.FORMAT_RGBA8, pdata)
		var ctx := HashingContext.new()
		ctx.start(HashingContext.HASH_MD5)
		ctx.update(clean_img.get_data())
		var md5_key: String = "%dx%d_%s" % [clean_img.get_width(), clean_img.get_height(), ctx.finish().hex_encode()]
		_prop_mat_to_md5[mid_k] = md5_key
		if not entries_by_md5.has(md5_key):
			entries_by_md5[md5_key] = {
				"img": clean_img,
				"size": Vector2i(clean_img.get_width(), clean_img.get_height()),
			}

	if entries_by_md5.is_empty():
		return

	var keys: Array[String] = []
	for k_raw in entries_by_md5:
		keys.append(String(k_raw))
	keys.sort_custom(func(a: String, b: String) -> bool:
		var ea: Dictionary = entries_by_md5[a]
		var eb: Dictionary = entries_by_md5[b]
		var sa: Vector2i = ea["size"]
		var sb: Vector2i = eb["size"]
		if sa.y != sb.y:
			return sa.y > sb.y
		if sa.x != sb.x:
			return sa.x > sb.x
		return a < b
	)

	var max_w: int = 1024
	var used_w: int = 64
	var used_h: int = 64
	for _attempt in range(3):
		var cur_x: int = 0
		var cur_y: int = 0
		var shelf_h: int = 0
		used_w = 0
		used_h = 0
		for k in keys:
			var entry: Dictionary = entries_by_md5[k]
			var sz: Vector2i = entry["size"]
			var cell_w: int = sz.x + PROP_ATLAS_PAD * 2
			var cell_h: int = sz.y + PROP_ATLAS_PAD * 2
			if cur_x > 0 and cur_x + cell_w > max_w:
				cur_y += shelf_h
				cur_x = 0
				shelf_h = 0
			_prop_md5_rect[k] = Rect2i(cur_x + PROP_ATLAS_PAD, cur_y + PROP_ATLAS_PAD, sz.x, sz.y)
			cur_x += cell_w
			shelf_h = maxi(shelf_h, cell_h)
			used_w = maxi(used_w, cur_x)
			used_h = maxi(used_h, cur_y + shelf_h)
		if used_h <= max_w:
			break
		max_w *= 2

	var atlas_w: int = _next_pow2(maxi(64, used_w))
	var atlas_h: int = _next_pow2(maxi(64, used_h))
	_prop_atlas_size = Vector2i(atlas_w, atlas_h)
	var prop_img := Image.create_empty(atlas_w, atlas_h, false, Image.FORMAT_RGBA8)
	prop_img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for k in keys:
		var entry: Dictionary = entries_by_md5[k]
		var sub_img: Image = entry["img"] as Image
		var dst_rect: Rect2i = _prop_md5_rect[k]
		var dx: int = dst_rect.position.x
		var dy: int = dst_rect.position.y
		var sw: int = dst_rect.size.x
		var sh: int = dst_rect.size.y
		prop_img.blit_rect(sub_img, Rect2i(0, 0, sw, sh), Vector2i(dx, dy))
		# 2px edge-clamp padding chống rò viền tuyệt đối
		for pad_i in range(1, PROP_ATLAS_PAD + 1):
			prop_img.blit_rect(sub_img, Rect2i(0, 0, sw, 1), Vector2i(dx, dy - pad_i))
			prop_img.blit_rect(sub_img, Rect2i(0, sh - 1, sw, 1), Vector2i(dx, dy + sh - 1 + pad_i))
			prop_img.blit_rect(sub_img, Rect2i(0, 0, 1, sh), Vector2i(dx - pad_i, dy))
			prop_img.blit_rect(sub_img, Rect2i(sw - 1, 0, 1, sh), Vector2i(dx + sw - 1 + pad_i, dy))
		var c_tl: Color = sub_img.get_pixel(0, 0)
		var c_tr: Color = sub_img.get_pixel(sw - 1, 0)
		var c_bl: Color = sub_img.get_pixel(0, sh - 1)
		var c_br: Color = sub_img.get_pixel(sw - 1, sh - 1)
		for px_o in range(1, PROP_ATLAS_PAD + 1):
			for py_o in range(1, PROP_ATLAS_PAD + 1):
				prop_img.set_pixel(dx - px_o, dy - py_o, c_tl)
				prop_img.set_pixel(dx + sw - 1 + px_o, dy - py_o, c_tr)
				prop_img.set_pixel(dx - px_o, dy + sh - 1 + py_o, c_bl)
				prop_img.set_pixel(dx + sw - 1 + px_o, dy + sh - 1 + py_o, c_br)

	var prop_path: String = BAKED_DIR + "/prop_super_atlas.res"
	_prop_atlas_tex = _save_lossless_portable_tex(prop_img, prop_path)

	_shared_prop_std_mat = StandardMaterial3D.new()
	_shared_prop_std_mat.albedo_color = Color.WHITE
	_shared_prop_std_mat.albedo_texture = _prop_atlas_tex
	_shared_prop_std_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_shared_prop_std_mat.vertex_color_use_as_albedo = true
	_shared_prop_std_mat.vertex_color_is_srgb = true
	_shared_prop_std_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_shared_prop_std_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_shared_prop_std_mat.alpha_scissor_threshold = 0.5
	_shared_prop_std_mat.roughness = 0.65
	_shared_prop_std_mat.metallic = 0.0
	_shared_prop_std_mat.metallic_specular = 0.25
	_dedup_materials["__shared_prop_std__"] = _shared_prop_std_mat
	_mat_uv_mode[_shared_prop_std_mat] = "prop_atlas"
	_mat_is_alpha[_shared_prop_std_mat] = false
	_mat_is_foliage[_shared_prop_std_mat] = false
	print("[ULTRA_BAKE] Packed %d prop textures (%d StandardMaterial3Ds, 2px edge-clamp pad) into prop_super_atlas (%dx%d, used=%dx%d)" % [
		keys.size(), _prop_mat_to_md5.size(), atlas_w, atlas_h, used_w, used_h
	])


func _get_or_create_shared_vcol_std_mat() -> StandardMaterial3D:
	if _shared_vcol_std_mat == null:
		_shared_vcol_std_mat = StandardMaterial3D.new()
		_shared_vcol_std_mat.albedo_color = Color.WHITE
		_shared_vcol_std_mat.vertex_color_use_as_albedo = true
		_shared_vcol_std_mat.vertex_color_is_srgb = true
		_shared_vcol_std_mat.roughness = 0.72
		_shared_vcol_std_mat.metallic = 0.0
		_shared_vcol_std_mat.cull_mode = BaseMaterial3D.CULL_BACK
		_shared_vcol_std_mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		_dedup_materials["__shared_vcol_std__"] = _shared_vcol_std_mat
		_mat_uv_mode[_shared_vcol_std_mat] = "none"
		_mat_is_alpha[_shared_vcol_std_mat] = false
		_mat_is_foliage[_shared_vcol_std_mat] = false
	return _shared_vcol_std_mat


func _bake_std_vertex_color(
	mesh_c: Color,
	has_col: bool,
	std_albedo: Color,
	use_mesh_vcol: bool,
	mesh_vcol_srgb: bool
) -> Color:
	if not use_mesh_vcol or not has_col:
		return Color(std_albedo.r, std_albedo.g, std_albedo.b, 1.0)
	var lin_a: Color = std_albedo.srgb_to_linear()
	var lin_c: Color = mesh_c.srgb_to_linear() if mesh_vcol_srgb else mesh_c
	return Color(lin_a.r * lin_c.r, lin_a.g * lin_c.g, lin_a.b * lin_c.b, 1.0).linear_to_srgb()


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
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()
	var data := img.get_data()
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(data)
	var h: String = "%dx%d_%d_%s" % [img.get_width(), img.get_height(), img.get_format(), ctx.finish().hex_encode()]
	if _dedup_textures.has(h):
		return _dedup_textures[h] as Texture2D
	var save_p: String = "%s/atlas_dedup_%03d.res" % [BAKED_DIR, _dedup_tex_idx]
	_dedup_tex_idx += 1
	var final_tex: Texture2D = _save_lossless_portable_tex(img, save_p)
	_dedup_textures[h] = final_tex
	return final_tex


func _lookup_foliage_md5(tex: Texture2D) -> String:
	if tex == null:
		return ""
	var tid: int = tex.get_instance_id()
	if _fol_tex_md5.has(tid):
		return String(_fol_tex_md5[tid])
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_fol_tex_md5[tid] = ""
		return ""
	var clean_img: Image = img.duplicate() as Image
	if clean_img.is_compressed():
		clean_img.decompress()
	if clean_img.get_format() != Image.FORMAT_RGBA8:
		clean_img.convert(Image.FORMAT_RGBA8)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_MD5)
	ctx.update(clean_img.get_data())
	var md5_key: String = "%dx%d_%s" % [clean_img.get_width(), clean_img.get_height(), ctx.finish().hex_encode()]
	_fol_tex_md5[tid] = md5_key
	return md5_key


func _resolve_material_info(mat: Material) -> Dictionary:
	if mat == null:
		return {
			"mat": _get_or_create_shared_vcol_std_mat() as Material,
			"lut_id": -1,
			"std_vcol_mode": true,
			"std_albedo": Color.WHITE,
			"std_use_mesh_vcol": true,
			"std_mesh_vcol_srgb": true,
		}

	var raw_iid: int = mat.get_instance_id()
	if _raw_mat_info_cache.has(raw_iid):
		return _raw_mat_info_cache[raw_iid] as Dictionary

	if mat is StandardMaterial3D:
		var std := mat as StandardMaterial3D
		if (
			std.albedo_texture == null
			and std.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
			and std.cull_mode == BaseMaterial3D.CULL_BACK
			and not std.emission_enabled
		):
			var merged_std_info: Dictionary = {
				"mat": _get_or_create_shared_vcol_std_mat() as Material,
				"lut_id": -1,
				"uv_mode": "none",
				"std_vcol_mode": true,
				"std_albedo": std.albedo_color,
				"std_use_mesh_vcol": std.vertex_color_use_as_albedo,
				"std_mesh_vcol_srgb": std.vertex_color_is_srgb,
			}
			_raw_mat_info_cache[raw_iid] = merged_std_info
			return merged_std_info

		if _shared_prop_std_mat != null and _prop_mat_to_md5.has(raw_iid):
			var p_md5: String = String(_prop_mat_to_md5[raw_iid])
			if _prop_md5_rect.has(p_md5):
				var prect: Rect2i = _prop_md5_rect[p_md5]
				var prop_info: Dictionary = {
					"mat": _shared_prop_std_mat as Material,
					"lut_id": -1,
					"uv_mode": "prop_atlas",
					"prop_mode": true,
					"prop_pos": Vector2(prect.position),
					"prop_size": Vector2(prect.size),
					"prop_uv_scale": Vector2(std.uv1_scale.x, std.uv1_scale.y),
					"prop_uv_off": Vector2(std.uv1_offset.x, std.uv1_offset.y),
					"std_albedo": std.albedo_color,
					"std_use_mesh_vcol": std.vertex_color_use_as_albedo,
					"std_mesh_vcol_srgb": std.vertex_color_is_srgb,
				}
				_raw_mat_info_cache[raw_iid] = prop_info
				return prop_info

		var dtex := _dedup_texture(std.albedo_texture)
		var sig := "STD|%s|%d|%d|%.3f|%.3f|%s" % [
			std.albedo_color.to_html(true),
			int(std.cull_mode),
			int(std.transparency),
			std.roughness,
			std.metallic,
			dtex.resource_path if dtex != null else "",
		]
		var out_std: StandardMaterial3D
		if _dedup_materials.has(sig):
			out_std = _dedup_materials[sig] as StandardMaterial3D
		else:
			out_std = std.duplicate() as StandardMaterial3D
			out_std.resource_path = ""
			out_std.albedo_texture = dtex
			_dedup_materials[sig] = out_std
			_mat_uv_mode[out_std] = "none"
			_mat_is_alpha[out_std] = (out_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or out_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS)
			_mat_is_foliage[out_std] = (out_std.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
		var std_info: Dictionary = {"mat": out_std, "lut_id": -1}
		_raw_mat_info_cache[raw_iid] = std_info
		return std_info

	if not (mat is ShaderMaterial):
		var fb_info: Dictionary = {"mat": mat, "lut_id": -1}
		_raw_mat_info_cache[raw_iid] = fb_info
		return fb_info

	var sm := mat as ShaderMaterial
	if sm.shader == null:
		var null_sh_info: Dictionary = {"mat": sm, "lut_id": -1}
		_raw_mat_info_cache[raw_iid] = null_sh_info
		return null_sh_info

	var rpath := sm.shader.resource_path
	var code := sm.shader.code

	# A0. Terrain & Mặt sân thể thao đã nướng trực giao -> baked_west_ground.gdshader
	if _terrain_mat_shared != null and rpath.ends_with("terrain.gdshader"):
		var ter_info: Dictionary = {"mat": _terrain_mat_shared, "lut_id": -1, "uv_mode": "none"}
		_raw_mat_info_cache[raw_iid] = ter_info
		return ter_info
	if _sports_court_mat_shared != null and code.contains("vec2 court_pat("):
		var sc_info: Dictionary = {"mat": _sports_court_mat_shared, "lut_id": -1, "uv_mode": "none"}
		_raw_mat_info_cache[raw_iid] = sc_info
		return sc_info

	# A. Mặt đất khu Tây -> 1 texture nướng sẵn
	if code.contains("dt_vert = sd_box") or code.contains("dist_trail = min"):
		var west_info: Dictionary = {"mat": _west_mat_shared, "lut_id": -1, "uv_mode": "none"}
		_raw_mat_info_cache[raw_iid] = west_info
		return west_info

	# A2. Lá cây tĩnh (STATIC_FOLIAGE_SHADER_CODE + hd2d/shaders/foliage.gdshader) -> 1 _shared_foliage_mat + foliage_super_atlas
	if _shared_foliage_mat != null and _is_mergeable_foliage_shader_mat(sm):
		var ftex := sm.get_shader_parameter("atlas") as Texture2D
		var f_md5: String = _lookup_foliage_md5(ftex)
		if f_md5 != "" and _fol_md5_rect.has(f_md5):
			var frect: Rect2i = _fol_md5_rect[f_md5]
			var ftint_lin: Color = _vec3_color_param(sm, "tint", Color.WHITE).srgb_to_linear()
			var fol_info: Dictionary = {
				"mat": _shared_foliage_mat,
				"lut_id": -1,
				"fol_mode": true,
				"fol_pos": Vector2(frect.position),
				"fol_size": Vector2(frect.size),
				"fol_tint": ftint_lin,
			}
			_raw_mat_info_cache[raw_iid] = fol_info
			return fol_info

	# B. surface.gdshader / CONCRETE / EXT_SURF / SHED_METAL / PAVER / HEX_PAVER / ARCH / FLORA / ROAD / SOIL -> 1 _shared_baked_surf_mat + Palette LUT
	var convert_to_baked := false
	var pat_key := ""
	var baked_uv_mode := "baked_lut"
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
	elif code.contains("vec2 pat_metal("):
		pat_key = "ext_23_c160"
		convert_to_baked = _pat_tex_cache.has(pat_key)
		baked_uv_mode = "keep_uv_baked_lut"
		special_mode = 0
		bump_scale = 1.0
		def_c = [Color(0.45, 0.45, 0.45), Color(0.60, 0.60, 0.60), Color(0.75, 0.75, 0.75), Color(0.90, 0.90, 0.90)]
		def_rough = 0.44
		def_spec = 0.52
		def_bump = 0.28
	else:
		var sp_cls: Dictionary = _classify_spatial_albedo_shader(sm)
		if not sp_cls.is_empty():
			pat_key = String(sp_cls["key"])
			convert_to_baked = _pat_tex_cache.has(pat_key)
			baked_uv_mode = String(sp_cls.get("uv_mode", "baked_lut"))
			special_mode = 3
			def_rough = float(sp_cls["def_rough"])
			def_spec = float(sp_cls["def_spec"])

	if convert_to_baked:
		var entry: Dictionary = _pat_tex_cache[pat_key]
		var atlas_pos: Vector2i = entry["atlas_pos"]
		var tile_sz: Vector2i = entry["tile_size"]
		var texel_v := maxf(_float_param(sm, "texel", 32.0), 1.0)
		var period_m := Vector2(float(tile_sz.x) / texel_v, float(tile_sz.y) / texel_v)
		var c0_lin := Color.WHITE if special_mode == 3 else _vec3_color_param(sm, "c0", def_c[0]).srgb_to_linear()
		var c1_lin := Color.WHITE if special_mode == 3 else _vec3_color_param(sm, "c1", def_c[1]).srgb_to_linear()
		var c2_lin := Color.WHITE if special_mode == 3 else _vec3_color_param(sm, "c2", def_c[2]).srgb_to_linear()
		var c3_lin := Color.WHITE if special_mode == 3 else _vec3_color_param(sm, "c3", def_c[3]).srgb_to_linear()
		var rough_v := _float_param(sm, "rough", def_rough)
		var spec_v := _float_param(sm, "spec", def_spec)
		var bump_v := 0.0 if special_mode == 3 else (_float_param(sm, "bump", def_bump) * bump_scale)
		var moss_v := 0.0 if special_mode == 3 else _float_param(sm, "moss", 0.0)
		var emis_v := 0.0 if special_mode == 3 else _float_param(sm, "emissive", 0.0)
		var ecol_lin := Color.BLACK if special_mode == 3 else _vec3_color_param(sm, "emit_color", Color(1.0, 0.62, 0.3)).srgb_to_linear()

		var bsig := "PAL|%s|%.3f|%.4f,%.4f,%.4f|%.4f,%.4f,%.4f|%.4f,%.4f,%.4f|%.4f,%.4f,%.4f|%.3f|%.3f|%.3f|%.3f|%.3f|%.4f,%.4f,%.4f|%d" % [
			pat_key, texel_v,
			c0_lin.r, c0_lin.g, c0_lin.b,
			c1_lin.r, c1_lin.g, c1_lin.b,
			c2_lin.r, c2_lin.g, c2_lin.b,
			c3_lin.r, c3_lin.g, c3_lin.b,
			rough_v, spec_v, bump_v, moss_v, emis_v,
			ecol_lin.r, ecol_lin.g, ecol_lin.b,
			special_mode,
		]
		var lut_id: int = -1
		if _palette_sig_to_id.has(bsig):
			lut_id = int(_palette_sig_to_id[bsig])
		else:
			lut_id = _palette_entries.size()
			_palette_sig_to_id[bsig] = lut_id
			_palette_entries.append({
				"r0": Color(c0_lin.r, c0_lin.g, c0_lin.b, rough_v),
				"r1": Color(c1_lin.r, c1_lin.g, c1_lin.b, spec_v),
				"r2": Color(c2_lin.r, c2_lin.g, c2_lin.b, bump_v),
				"r3": Color(c3_lin.r, c3_lin.g, c3_lin.b, moss_v),
				"r4": Color(ecol_lin.r, ecol_lin.g, ecol_lin.b, emis_v),
				"r5": Color(float(atlas_pos.x), float(atlas_pos.y), float(tile_sz.x), float(tile_sz.y)),
				"r6": Color(texel_v, float(special_mode), 0.0, 0.0),
			})
		var baked_info: Dictionary = {
			"mat": _shared_baked_surf_mat,
			"lut_id": lut_id,
			"uv_mode": baked_uv_mode,
			"period_m": period_m,
		}
		_raw_mat_info_cache[raw_iid] = baked_info
		return baked_info

	# C. Các inline shader còn lại: bảo toàn varying opos cho helper (vd eval_flora_pat),
	#    chỉ thay dòng gán opos = VERTEX... trong vertex() thành opos = vec3(UV.x, UV2.x, UV.y); (TUYỆT ĐỐI KHÔNG replace opos.y -> UV2.x!)
	var uv_mode := "none"
	var target_shader := sm.shader
	var keep_ext_shader := rpath.begins_with("res://hd2d/") or rpath.begins_with("res://tools/ultra_bake/")

	if not keep_ext_shader:
		var mod_code := code
		var uses_mesh_uv := mod_code.contains("v_slab_rect") or mod_code.contains("texture(atlas, UV") or mod_code.contains("UV.") or mod_code.contains("(UV,")
		if mod_code.contains("vec2 uv = face_uv(opos, onrm);") and not uses_mesh_uv:
			if mod_code.contains("opos.y") and _rx_opos_assign.search(mod_code) != null:
				uv_mode = "face_uv_opos_y"
				mod_code = _rx_opos_assign.sub(mod_code, "$1opos = vec3(UV.x, UV2.x, UV.y);", true)
				mod_code = mod_code.replace("vec2 uv = face_uv(opos, onrm);", "vec2 uv = UV;")
			else:
				uv_mode = "face_uv"
				mod_code = mod_code.replace("vec2 uv = face_uv(opos, onrm);", "vec2 uv = UV;")
		elif mod_code.contains("gb_face_uv(") and mod_code.contains("v_opos = VERTEX;"):
			uv_mode = "none"
			mod_code = mod_code.replace("v_opos = VERTEX;", "v_opos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;")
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
		var cached_sm := _dedup_materials[full_sig] as Material
		var cached_info: Dictionary = {"mat": cached_sm, "lut_id": -1}
		_raw_mat_info_cache[raw_iid] = cached_info
		return cached_info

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
	var is_fol := rpath.ends_with("foliage.gdshader") or code.contains("use_volume_normal") or code.contains("ALPHA_SCISSOR_THRESHOLD")
	_dedup_materials[full_sig] = out_sm
	_mat_uv_mode[out_sm] = uv_mode
	_mat_is_alpha[out_sm] = is_alpha
	_mat_is_foliage[out_sm] = is_fol
	var out_info: Dictionary = {"mat": out_sm, "lut_id": -1}
	_raw_mat_info_cache[raw_iid] = out_info
	return out_info


func _canonicalize_material(mat: Material) -> Material:
	var info: Dictionary = _resolve_material_info(mat)
	return info["mat"] as Material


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


func _mm_cell_index_for_xz(x: float, z: float, cols: int, rows: int) -> Vector2i:
	var cw: float = (GRID_MAX_X - GRID_MIN_X) / float(cols)
	var ch: float = (GRID_MAX_Z - GRID_MIN_Z) / float(rows)
	var ci := clampi(int(floor((x - GRID_MIN_X) / cw)), 0, cols - 1)
	var cj := clampi(int(floor((z - GRID_MIN_Z) / ch)), 0, rows - 1)
	return Vector2i(ci, cj)


func _compute_prefab_local_aabb(prefab_root: Node3D) -> AABB:
	var sub_meshes: Array[MeshInstance3D] = []
	var dummy_mm: Array[MultiMeshInstance3D] = []
	_collect_render_nodes(prefab_root, "", false, sub_meshes, dummy_mm)
	var root_inv := prefab_root.global_transform.affine_inverse()
	var has_aabb := false
	var merged := AABB()
	for mi in sub_meshes:
		if mi.mesh == null:
			continue
		var rel_xf := root_inv * mi.global_transform
		var sub_box := rel_xf * mi.mesh.get_aabb()
		if not has_aabb:
			merged = sub_box
			has_aabb = true
		else:
			merged = merged.merge(sub_box)
	if not has_aabb:
		return AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.0, 1.0))
	return merged


func _compute_aabb_scale_ratio(rep_aabb: AABB, inst_aabb: AABB) -> Vector3:
	var sx := clampf(inst_aabb.size.x / rep_aabb.size.x, 0.35, 3.0) if rep_aabb.size.x > 0.05 else 1.0
	var rep_top_y := maxf(rep_aabb.position.y + rep_aabb.size.y, rep_aabb.size.y)
	var inst_top_y := maxf(inst_aabb.position.y + inst_aabb.size.y, inst_aabb.size.y)
	var sy := clampf(inst_top_y / rep_top_y, 0.35, 3.0) if rep_top_y > 0.05 else 1.0
	var sz := clampf(inst_aabb.size.z / rep_aabb.size.z, 0.35, 3.0) if rep_aabb.size.z > 0.05 else 1.0
	return Vector3(sx, sy, sz)


func _is_outdoor_landmark_prop(node: Node3D) -> bool:
	var tag := (node.scene_file_path + " " + String(node.name)).to_lower()
	for kw in [
		"tru_bong_ro", "bong_ro", "cot_luoi", "bong_chuyen",
		"ghe_da", "ban_da", "table_l", "cot_den",
		"bang_tin", "bang_thong_bao", "bang_pano",
	]:
		if tag.contains(String(kw)):
			return true
	return false


func _count_prefab_triangles(prefab_root: Node3D) -> int:
	var sub_meshes: Array[MeshInstance3D] = []
	var dummy_mm: Array[MultiMeshInstance3D] = []
	_collect_render_nodes(prefab_root, "", false, sub_meshes, dummy_mm)
	var total_tris: int = 0
	for mi in sub_meshes:
		var mesh := mi.mesh
		if mesh == null:
			continue
		var sc: int = mesh.get_surface_count()
		for s in range(sc):
			if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var arrays: Array = mesh.surface_get_arrays(s)
			if arrays.size() <= Mesh.ARRAY_VERTEX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var verts := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var has_idx: bool = arrays.size() > Mesh.ARRAY_INDEX and arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty()
			if has_idx:
				total_tris += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			else:
				total_tris += verts.size() / 3
	return total_tris


func _bake_blueprint_local_mesh(
	rep_node: Node3D,
	avg_world_scale: Vector3,
	is_lod1: bool = false,
	min_hard_edge: float = 0.0
) -> ArrayMesh:
	var sub_meshes: Array[MeshInstance3D] = []
	var dummy_mm: Array[MultiMeshInstance3D] = []
	_collect_render_nodes(rep_node, "", false, sub_meshes, dummy_mm)
	var rep_inv := rep_node.global_transform.affine_inverse()
	var st_by_mat: Dictionary = {}
	var inv_fol_atlas := Vector2(
		1.0 / float(maxi(1, _fol_atlas_size.x)),
		1.0 / float(maxi(1, _fol_atlas_size.y))
	)
	var inv_prop_atlas := Vector2(
		1.0 / float(maxi(1, _prop_atlas_size.x)),
		1.0 / float(maxi(1, _prop_atlas_size.y))
	)

	for mi in sub_meshes:
		var mesh := mi.mesh
		if mesh == null:
			continue
		var rel_xf := rep_inv * mi.global_transform
		var rel_scale := Vector3(rel_xf.basis.x.length(), rel_xf.basis.y.length(), rel_xf.basis.z.length())
		var eff_uv_scale := Vector3(
			rel_scale.x * avg_world_scale.x,
			rel_scale.y * avg_world_scale.y,
			rel_scale.z * avg_world_scale.z
		)
		var det := rel_xf.basis.determinant()
		var flip_w := det < 0.0
		var nrm_b := rel_xf.basis.inverse().transposed() if absf(det) > 1e-10 else rel_xf.basis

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
			var minfo: Dictionary = _resolve_material_info(raw_mat)
			var cmat := minfo["mat"] as Material
			var lut_id: int = int(minfo["lut_id"])
			var uv_mode := String(minfo.get("uv_mode", _mat_uv_mode.get(cmat, "none")))
			var period_m: Vector2 = minfo.get("period_m", Vector2.ZERO) as Vector2
			var is_foliage := bool(_mat_is_foliage.get(cmat, false))
			var fol_mode: bool = bool(minfo.get("fol_mode", false))
			var fol_pos: Vector2 = minfo.get("fol_pos", Vector2.ZERO) as Vector2
			var fol_size: Vector2 = minfo.get("fol_size", Vector2.ONE) as Vector2
			var fol_tint: Color = minfo.get("fol_tint", Color.WHITE) as Color
			var prop_mode: bool = bool(minfo.get("prop_mode", false))
			var prop_pos: Vector2 = minfo.get("prop_pos", Vector2.ZERO) as Vector2
			var prop_size: Vector2 = minfo.get("prop_size", Vector2.ONE) as Vector2
			var prop_uv_scale: Vector2 = minfo.get("prop_uv_scale", Vector2.ONE) as Vector2
			var prop_uv_off: Vector2 = minfo.get("prop_uv_off", Vector2.ZERO) as Vector2
			var std_vcol_mode: bool = bool(minfo.get("std_vcol_mode", false))
			var std_albedo: Color = minfo.get("std_albedo", Color.WHITE) as Color
			var std_use_vcol: bool = bool(minfo.get("std_use_mesh_vcol", false))
			var std_vcol_srgb: bool = bool(minfo.get("std_mesh_vcol_srgb", false))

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

			var write_uv2: bool = (not fol_mode) and (not prop_mode) and (not std_vcol_mode) and (
				has_uv2
				or uv_mode == "baked_lut"
				or uv_mode == "world_xz_lut"
				or uv_mode == "keep_uv_baked_lut"
				or uv_mode == "face_uv_opos_y"
			)
			var lut_uv2 := Vector2(float(lut_id), 0.0)

			for t_i in range(tri_count):
				if is_lod1 and is_foliage:
					var quad_i: int = t_i / 2
					if (quad_i % 9) >= LOD1_FOLIAGE_KEEP_OF_9:
						continue

				var base := t_i * 3
				var i0 := idxs[base] if has_idx else base
				var i1 := idxs[base + 1] if has_idx else (base + 1)
				var i2 := idxs[base + 2] if has_idx else (base + 2)

				var lv0 := verts[i0]
				var lv1 := verts[i1]
				var lv2 := verts[i2]

				var p0 := rel_xf * lv0
				var p1 := rel_xf * lv1
				var p2 := rel_xf * lv2
				if (p1 - p0).cross(p2 - p0).length_squared() < 1e-10:
					continue

				if not is_foliage and min_hard_edge > 0.0:
					var wp0 := p0 * avg_world_scale
					var wp1 := p1 * avg_world_scale
					var wp2 := p2 * avg_world_scale
					var max_edge := maxf(wp0.distance_to(wp1), maxf(wp1.distance_to(wp2), wp2.distance_to(wp0)))
					if max_edge < min_hard_edge:
						continue

				if is_lod1 and is_foliage:
					var quad_idx: int = t_i / 2
					var pair_t: int = quad_idx * 2 + (1 if (t_i % 2 == 0) else 0)
					var q_center: Vector3 = (p0 + p1 + p2) * 0.3333333
					if pair_t < tri_count:
						var pbase: int = pair_t * 3
						var pi0: int = idxs[pbase] if has_idx else pbase
						var pi1: int = idxs[pbase + 1] if has_idx else (pbase + 1)
						var pi2: int = idxs[pbase + 2] if has_idx else (pbase + 2)
						var pb0 := rel_xf * verts[pi0]
						var pb1 := rel_xf * verts[pi1]
						var pb2 := rel_xf * verts[pi2]
						var q_min := p0.min(p1).min(p2).min(pb0).min(pb1).min(pb2)
						var q_max := p0.max(p1).max(p2).max(pb0).max(pb1).max(pb2)
						if q_min.distance_squared_to(q_max) <= 6.25:
							q_center = (q_min + q_max) * 0.5
					p0 = q_center + (p0 - q_center) * LOD1_FOLIAGE_GROW
					p1 = q_center + (p1 - q_center) * LOD1_FOLIAGE_GROW
					p2 = q_center + (p2 - q_center) * LOD1_FOLIAGE_GROW

				if not st_by_mat.has(cmat):
					var nst := SurfaceTool.new()
					nst.begin(Mesh.PRIMITIVE_TRIANGLES)
					nst.set_material(cmat)
					st_by_mat[cmat] = nst
				var st := st_by_mat[cmat] as SurfaceTool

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

				if fol_mode:
					tuv0 = (fol_pos + Vector2(clampf(tuv0.x, 0.0, 1.0), clampf(tuv0.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
					tuv1 = (fol_pos + Vector2(clampf(tuv1.x, 0.0, 1.0), clampf(tuv1.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
					tuv2 = (fol_pos + Vector2(clampf(tuv2.x, 0.0, 1.0), clampf(tuv2.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
				elif prop_mode:
					tuv0 = (prop_pos + Vector2(clampf(tuv0.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv0.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
					tuv1 = (prop_pos + Vector2(clampf(tuv1.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv1.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
					tuv2 = (prop_pos + Vector2(clampf(tuv2.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv2.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
				elif uv_mode == "baked_lut" or uv_mode == "face_uv" or uv_mode == "face_uv_opos_y":
					var op0 := lv0 * eff_uv_scale
					var op1 := lv1 * eff_uv_scale
					var op2 := lv2 * eff_uv_scale
					var axes := _compute_face_uv_axes(op0, op1, op2, ln0 + ln1 + ln2)
					var ax_r: Vector3 = axes[0]
					var ax_u: Vector3 = axes[1]
					tuv0 = Vector2(op0.dot(ax_r), -op0.dot(ax_u))
					tuv1 = Vector2(op1.dot(ax_r), -op1.dot(ax_u))
					tuv2 = Vector2(op2.dot(ax_r), -op2.dot(ax_u))
					if uv_mode == "baked_lut":
						if period_m.x > 0.0 and period_m.y > 0.0:
							var uv_sh_bp := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
							tuv0 -= uv_sh_bp
							tuv1 -= uv_sh_bp
							tuv2 -= uv_sh_bp
						tuv2_0 = lut_uv2
						tuv2_1 = lut_uv2
						tuv2_2 = lut_uv2
					elif uv_mode == "face_uv_opos_y":
						tuv2_0 = Vector2(op0.y, 0.0)
						tuv2_1 = Vector2(op1.y, 0.0)
						tuv2_2 = Vector2(op2.y, 0.0)
				elif uv_mode == "world_xz_lut":
					tuv0 = Vector2(p0.x * avg_world_scale.x, p0.z * avg_world_scale.z)
					tuv1 = Vector2(p1.x * avg_world_scale.x, p1.z * avg_world_scale.z)
					tuv2 = Vector2(p2.x * avg_world_scale.x, p2.z * avg_world_scale.z)
					if period_m.x > 0.0 and period_m.y > 0.0:
						var uv_sh_wxz := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
						tuv0 -= uv_sh_wxz
						tuv1 -= uv_sh_wxz
						tuv2 -= uv_sh_wxz
					tuv2_0 = lut_uv2
					tuv2_1 = lut_uv2
					tuv2_2 = lut_uv2
				elif uv_mode == "keep_uv_baked_lut":
					if period_m.x > 0.0 and period_m.y > 0.0:
						var uv_sh_k := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
						tuv0 -= uv_sh_k
						tuv1 -= uv_sh_k
						tuv2 -= uv_sh_k
					tuv2_0 = lut_uv2
					tuv2_1 = lut_uv2
					tuv2_2 = lut_uv2
				elif uv_mode == "glass_xy":
					tuv0 = Vector2(lv0.x, lv0.y)
					tuv1 = Vector2(lv1.x, lv1.y)
					tuv2 = Vector2(lv2.x, lv2.y)

				var bn0 := (nrm_b * ln0).normalized()
				var bn1 := (nrm_b * ln1).normalized()
				var bn2 := (nrm_b * ln2).normalized()

				var c0 := cols[i0] if has_col else Color.WHITE
				var c1 := cols[i1] if has_col else Color.WHITE
				var c2 := cols[i2] if has_col else Color.WHITE
				if fol_mode:
					c0 = Color(c0.r * fol_tint.r, c0.g * fol_tint.g, c0.b * fol_tint.b, c0.a)
					c1 = Color(c1.r * fol_tint.r, c1.g * fol_tint.g, c1.b * fol_tint.b, c1.a)
					c2 = Color(c2.r * fol_tint.r, c2.g * fol_tint.g, c2.b * fol_tint.b, c2.a)
				elif std_vcol_mode or prop_mode:
					c0 = _bake_std_vertex_color(c0, has_col, std_albedo, std_use_vcol, std_vcol_srgb)
					c1 = _bake_std_vertex_color(c1, has_col, std_albedo, std_use_vcol, std_vcol_srgb)
					c2 = _bake_std_vertex_color(c2, has_col, std_albedo, std_use_vcol, std_vcol_srgb)

				if flip_w:
					_emit_st_vert(st, p0, bn0, c0, tuv0, tuv2_0, write_uv2)
					_emit_st_vert(st, p2, bn2, c2, tuv2, tuv2_2, write_uv2)
					_emit_st_vert(st, p1, bn1, c1, tuv1, tuv2_1, write_uv2)
				else:
					_emit_st_vert(st, p0, bn0, c0, tuv0, tuv2_0, write_uv2)
					_emit_st_vert(st, p1, bn1, c1, tuv1, tuv2_1, write_uv2)
					_emit_st_vert(st, p2, bn2, c2, tuv2, tuv2_2, write_uv2)

	var bp_mesh := ArrayMesh.new()
	var ordered_mats := _order_materials_opaque_first(st_by_mat)
	for mat_k in ordered_mats:
		var st_k := st_by_mat[mat_k] as SurfaceTool
		st_k.index()
		var arr_bp: Array = st_k.commit_to_arrays()
		if arr_bp.size() <= Mesh.ARRAY_VERTEX or not (arr_bp[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		if (arr_bp[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() < 3:
			continue
		_strip_white_color_array(arr_bp)
		bp_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_bp)
		var s_idx := bp_mesh.get_surface_count() - 1
		if s_idx >= 0:
			bp_mesh.surface_set_material(s_idx, mat_k)
	return bp_mesh


func _create_cluster_multimesh_node(
	node_name: String,
	centroid: Vector3,
	mesh_res: ArrayMesh,
	local_xfs: Array[Transform3D],
	shadows_on: bool,
	vis_begin: float,
	vis_end: float
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = false
	mm.mesh = mesh_res
	mm.instance_count = local_xfs.size()
	for k_i in range(local_xfs.size()):
		mm.set_instance_transform(k_i, local_xfs[k_i])

	var out_mmi := MultiMeshInstance3D.new()
	out_mmi.name = node_name
	out_mmi.position = centroid
	out_mmi.multimesh = mm
	out_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows_on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if vis_begin > 0.0:
		out_mmi.visibility_range_begin = vis_begin
	if vis_end > 0.0:
		out_mmi.visibility_range_end = vis_end
	if vis_begin > 0.0 or vis_end > 0.0:
		out_mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return out_mmi


func _build_blueprint_multimeshes(bp_groups: Array[Dictionary], holder: Node3D) -> void:
	var bp_idx: int = 0
	for grp in bp_groups:
		var sec_tag := String(grp["sec"])
		var nodes := grp["nodes"] as Array[Node3D]
		if nodes.size() < 2:
			continue

		var local_aabbs: Array[AABB] = []
		var mean_size := Vector3.ZERO
		var mean_wscale := Vector3.ZERO
		for p_node in nodes:
			var la := _compute_prefab_local_aabb(p_node)
			local_aabbs.append(la)
			mean_size += la.size
			var gb := p_node.global_transform.basis
			mean_wscale += Vector3(gb.x.length(), gb.y.length(), gb.z.length())
		var inv_n := 1.0 / float(nodes.size())
		mean_size *= inv_n
		mean_wscale *= inv_n

		# Chọn đại diện có kích thước gần trung bình nhất để tỉ lệ scale của mọi instance quanh ~1.0
		var rep_i: int = 0
		var best_d2: float = INF
		for idx in range(nodes.size()):
			var d2 := local_aabbs[idx].size.distance_squared_to(mean_size)
			if d2 < best_d2:
				best_d2 = d2
				rep_i = idx

		var rep_node := nodes[rep_i]
		var rep_aabb := local_aabbs[rep_i]
		var total_bp_tris: int = _count_prefab_triangles(rep_node)
		var use_hlod: bool = total_bp_tris > HLOD_MIN_BP_TRIS

		var bp_mesh_lod0: ArrayMesh = _bake_blueprint_local_mesh(
			rep_node,
			mean_wscale,
			false,
			LOD0_MIN_EDGE if use_hlod else 0.0
		)
		if bp_mesh_lod0.get_surface_count() == 0 and use_hlod:
			bp_mesh_lod0 = _bake_blueprint_local_mesh(rep_node, mean_wscale, false, 0.0)
		if bp_mesh_lod0.get_surface_count() == 0:
			continue

		var bp_mesh_lod1: ArrayMesh = null
		if use_hlod:
			bp_mesh_lod1 = _bake_blueprint_local_mesh(rep_node, mean_wscale, true, LOD1_MIN_EDGE)

		var scaled_sz := Vector3(
			rep_aabb.size.x * mean_wscale.x,
			rep_aabb.size.y * mean_wscale.y,
			rep_aabb.size.z * mean_wscale.z
		)
		var blueprint_max_dim := maxf(scaled_sz.x, maxf(scaled_sz.y, scaled_sz.z))
		# V4: Tắt cast_shadow = OFF cho toàn bộ BP_*_L0 / BP_*_L1 (bóng cây >= 2.6m chuyển sang 1 draw call TreeShadowProxies)
		var shadows_lod0: bool = false
		var shadows_lod1: bool = false
		var vis_end: float = 0.0
		if sec_tag == "VatPhamNho":
			if _is_outdoor_landmark_prop(rep_node) or blueprint_max_dim > 2.4:
				vis_end = 0.0
			elif blueprint_max_dim < 1.1:
				vis_end = 26.0
			else:
				vis_end = 54.0

		# Gom cụm thích ứng (V5): ít node / vùng hẹp -> 1 cụm; vừa -> 2x2; nhiều -> 3x2 (giảm multimesh_nodes)
		var min_x: float = INF
		var max_x: float = -INF
		var min_z: float = INF
		var max_z: float = -INF
		for nd in nodes:
			var np := nd.global_position
			min_x = minf(min_x, np.x)
			max_x = maxf(max_x, np.x)
			min_z = minf(min_z, np.z)
			max_z = maxf(max_z, np.z)
		var span_x: float = max_x - min_x
		var span_z: float = max_z - min_z
		var mm_cols: int = 3
		var mm_rows: int = 2
		var single_cluster: bool = false
		if nodes.size() <= 8 or maxf(span_x, span_z) <= 48.0:
			single_cluster = true
		elif nodes.size() <= 24:
			mm_cols = 2
			mm_rows = 2
		var clusters: Dictionary = {} # cell_key -> Array[int] (indices into nodes)
		for idx in range(nodes.size()):
			var wp := nodes[idx].global_position
			var ckey: String = "0_0"
			if not single_cluster:
				var mc := _mm_cell_index_for_xz(wp.x, wp.z, mm_cols, mm_rows)
				ckey = "%d_%d" % [mc.x, mc.y]
			if not clusters.has(ckey):
				var empty_idxs: Array[int] = []
				clusters[ckey] = empty_idxs
			(clusters[ckey] as Array[int]).append(idx)

		var ckeys: Array[String] = []
		for ck_raw in clusters:
			ckeys.append(String(ck_raw))
		ckeys.sort()

		for ck in ckeys:
			var idxs := clusters[ck] as Array[int]
			if idxs.is_empty():
				continue
			var centroid := Vector3.ZERO
			for n_i in idxs:
				centroid += nodes[n_i].global_position
			centroid /= float(idxs.size())

			var local_xfs: Array[Transform3D] = []
			for k_i in range(idxs.size()):
				var n_i: int = idxs[k_i]
				var ratio := Vector3.ONE if n_i == rep_i else _compute_aabb_scale_ratio(rep_aabb, local_aabbs[n_i])
				var wxf := nodes[n_i].global_transform * Transform3D(Basis.from_scale(ratio), Vector3.ZERO)
				local_xfs.append(Transform3D(wxf.basis, wxf.origin - centroid))

			if use_hlod:
				var lod0_end: float = minf(HLOD_SWITCH_DIST, vis_end) if vis_end > 0.0 else HLOD_SWITCH_DIST
				var mmi_l0 := _create_cluster_multimesh_node(
					"BP_%02d_%s_%s_L0" % [bp_idx, sec_tag.substr(0, 3), ck],
					centroid,
					bp_mesh_lod0,
					local_xfs,
					shadows_lod0,
					0.0,
					lod0_end
				)
				holder.add_child(mmi_l0)

				if bp_mesh_lod1 != null and bp_mesh_lod1.get_surface_count() > 0 and (vis_end == 0.0 or vis_end > HLOD_SWITCH_DIST):
					var mmi_l1 := _create_cluster_multimesh_node(
						"BP_%02d_%s_%s_L1" % [bp_idx, sec_tag.substr(0, 3), ck],
						centroid,
						bp_mesh_lod1,
						local_xfs,
						shadows_lod1,
						HLOD_SWITCH_DIST,
						vis_end
					)
					holder.add_child(mmi_l1)
			else:
				var mmi_single := _create_cluster_multimesh_node(
					"BP_%02d_%s_%s" % [bp_idx, sec_tag.substr(0, 3), ck],
					centroid,
					bp_mesh_lod0,
					local_xfs,
					shadows_lod0,
					0.0,
					vis_end
				)
				holder.add_child(mmi_single)
		bp_idx += 1


func _emit_shadow_proxy_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_ref: Vector3) -> void:
	var cr: Vector3 = (b - a).cross(c - a)
	var v1: Vector3 = b
	var v2: Vector3 = c
	# Godot front-facing clockwise triangles satisfy (v1 - a).cross(v2 - a).dot(outward_normal) < 0.0
	if cr.dot(outward_ref) > 0.0:
		v1 = c
		v2 = b
		cr = -cr
	var fn: Vector3 = (-cr).normalized() if cr.length_squared() > 1e-12 else outward_ref.normalized()
	for pt_raw in [a, v1, v2]:
		var pt := pt_raw as Vector3
		st.set_normal(fn)
		st.add_vertex(pt)


func _create_unit_tree_shadow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := _get_or_create_shared_vcol_std_mat()
	st.set_material(mat)

	# 1. Thân lăng trụ 6 cạnh từ y=0.0..0.44 bán kính 0.11 -> đúng 12 tam giác
	var r_trunk: float = 0.11
	var y_t0: float = 0.0
	var y_t1: float = 0.44
	for i in range(6):
		var a0: float = float(i) * TAU / 6.0
		var a1: float = float((i + 1) % 6) * TAU / 6.0
		var b0 := Vector3(cos(a0) * r_trunk, y_t0, sin(a0) * r_trunk)
		var b1 := Vector3(cos(a1) * r_trunk, y_t0, sin(a1) * r_trunk)
		var t0 := Vector3(cos(a0) * r_trunk, y_t1, sin(a0) * r_trunk)
		var t1 := Vector3(cos(a1) * r_trunk, y_t1, sin(a1) * r_trunk)
		var out_dir := Vector3((b0.x + b1.x) * 0.5, 0.0, (b0.z + b1.z) * 0.5)
		_emit_shadow_proxy_tri(st, b0, b1, t1, out_dir)
		_emit_shadow_proxy_tri(st, b0, t1, t0, out_dir)

	# 2. Tán chóp/vòm kín 8 tam giác từ y=0.38..1.0 bán kính 0.45 -> tổng đúng 12 + 8 = 20 tam giác
	var r_canopy: float = 0.45
	var y_c_bot: float = 0.38
	var y_c_mid: float = 0.68
	var y_c_top: float = 1.0
	var top_pt := Vector3(0.0, y_c_top, 0.0)
	var bot_pt := Vector3(0.0, y_c_bot, 0.0)
	var can_center := Vector3(0.0, y_c_mid, 0.0)
	var eq_pts: Array[Vector3] = []
	for k in range(4):
		var ang: float = (float(k) + 0.5) * TAU / 4.0
		eq_pts.append(Vector3(cos(ang) * r_canopy, y_c_mid, sin(ang) * r_canopy))
	for k in range(4):
		var e0: Vector3 = eq_pts[k]
		var e1: Vector3 = eq_pts[(k + 1) % 4]
		var up_ref: Vector3 = ((e0 + e1 + top_pt) * 0.3333333) - can_center
		var dn_ref: Vector3 = ((bot_pt + e1 + e0) * 0.3333333) - can_center
		_emit_shadow_proxy_tri(st, e0, e1, top_pt, up_ref)
		_emit_shadow_proxy_tri(st, bot_pt, e1, e0, dn_ref)

	st.index()
	var arr: Array = st.commit_to_arrays()
	_strip_white_color_array(arr)
	var out_mesh := ArrayMesh.new()
	out_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out_mesh.surface_set_material(0, mat)
	return out_mesh


func _compute_node_world_aabb(node_root: Node3D) -> Dictionary:
	var sub_meshes: Array[MeshInstance3D] = []
	var dummy_mm: Array[MultiMeshInstance3D] = []
	_collect_render_nodes(node_root, "", false, sub_meshes, dummy_mm)
	var has_box: bool = false
	var merged := AABB()
	for mi in sub_meshes:
		if mi.mesh == null:
			continue
		var w_box: AABB = mi.global_transform * mi.mesh.get_aabb()
		if not has_box:
			merged = w_box
			has_box = true
		else:
			merged = merged.merge(w_box)
	return {"valid": has_box, "aabb": merged}


func _build_tree_shadow_proxies(cay_xanh_nodes: Array[Node3D], ultra_root: Node3D) -> void:
	var tree_world_xfs: Array[Transform3D] = []
	var centroid := Vector3.ZERO

	for t_node in cay_xanh_nodes:
		if t_node == null or not t_node.visible:
			continue
		var box_info: Dictionary = _compute_node_world_aabb(t_node)
		if not bool(box_info["valid"]):
			continue
		var w_aabb: AABB = box_info["aabb"] as AABB
		var tree_h: float = w_aabb.size.y
		if tree_h < TREE_SHADOW_MIN_HEIGHT:
			continue
		var canopy_w: float = maxf(w_aabb.size.x, 0.5)
		var canopy_d: float = maxf(w_aabb.size.z, 0.5)
		var gp: Vector3 = t_node.global_position
		var foot_x: float = clampf(gp.x, w_aabb.position.x + canopy_w * 0.15, w_aabb.position.x + w_aabb.size.x - canopy_w * 0.15)
		var foot_z: float = clampf(gp.z, w_aabb.position.z + canopy_d * 0.15, w_aabb.position.z + w_aabb.size.z - canopy_d * 0.15)
		var foot_pos := Vector3(foot_x, w_aabb.position.y, foot_z)
		var wxf := Transform3D(Basis.from_scale(Vector3(canopy_w, tree_h, canopy_d)), foot_pos)
		tree_world_xfs.append(wxf)
		centroid += foot_pos

	if tree_world_xfs.is_empty():
		return

	centroid /= float(tree_world_xfs.size())
	var unit_mesh: ArrayMesh = _create_unit_tree_shadow_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = false
	mm.use_custom_data = false
	mm.mesh = unit_mesh
	mm.instance_count = tree_world_xfs.size()
	for idx in range(tree_world_xfs.size()):
		var wxf_i: Transform3D = tree_world_xfs[idx]
		mm.set_instance_transform(idx, Transform3D(wxf_i.basis, wxf_i.origin - centroid))

	var proxy_mmi := MultiMeshInstance3D.new()
	proxy_mmi.name = "TreeShadowProxies"
	proxy_mmi.position = centroid
	proxy_mmi.multimesh = mm
	proxy_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	ultra_root.add_child(proxy_mmi)
	print("[ULTRA_BAKE] Built TreeShadowProxies (1 SHADOWS_ONLY MultiMesh draw call, %d trees >= %.1fm, %d total shadow tris)" % [
		tree_world_xfs.size(), TREE_SHADOW_MIN_HEIGHT, tree_world_xfs.size() * 20
	])


func _order_materials_opaque_first(mat_dict: Dictionary) -> Array[Material]:
	var opaques: Array[Material] = []
	var alphas: Array[Material] = []
	for mk_raw in mat_dict:
		var mat_k := mk_raw as Material
		if mat_k == null:
			continue
		if bool(_mat_is_alpha.get(mat_k, false)):
			alphas.append(mat_k)
		else:
			opaques.append(mat_k)
	var out: Array[Material] = []
	for m_op in opaques:
		out.append(m_op)
	for m_al in alphas:
		out.append(m_al)
	return out


func _is_gate_mesh(mi: Node) -> bool:
	var cur: Node = mi
	for _step in range(7):
		if cur == null:
			break
		var nm: String = String(cur.name)
		if nm.contains("KhungCongHangRao") or nm.contains("CongTruong"):
			return true
		cur = cur.get_parent()
	return false


func _build_spatial_chunks(
	meshes: Array[MeshInstance3D],
	multimeshes: Array[MultiMeshInstance3D],
	chunks_holder: Node3D
) -> void:
	# buckets[cell_key][tier][Material] -> SurfaceTool
	var buckets: Dictionary = {}
	var inv_fol_atlas := Vector2(
		1.0 / float(maxi(1, _fol_atlas_size.x)),
		1.0 / float(maxi(1, _fol_atlas_size.y))
	)
	var inv_prop_atlas := Vector2(
		1.0 / float(maxi(1, _prop_atlas_size.x)),
		1.0 / float(maxi(1, _prop_atlas_size.y))
	)

	for mi in meshes:
		var mesh := mi.mesh
		if mesh == null:
			continue
		var xf := mi.global_transform
		var world_aabb := xf * mesh.get_aabb()
		var split_per_tri := world_aabb.get_longest_axis_size() > 8.0
		var fixed_cell := _cell_index_for_xz(
			world_aabb.position.x + world_aabb.size.x * 0.5,
			world_aabb.position.z + world_aabb.size.z * 0.5
		)

		var sec := String(mi.get_meta("_ultra_sec", ""))
		var mname := String(mi.name).to_lower()
		var force_ground_node := sec == "Terrain" or mname.contains("matsanduong") or mname.contains("glass") or mname.contains("aomesh")
		var mi_casts_shadow := (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF) and (sec != "CayXanhTruong")
		var is_gate_node := _is_gate_mesh(mi)
		var min_edge_cut: float = 0.005 if is_gate_node else TIER_DUST_MIN_EDGE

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
			var minfo: Dictionary = _resolve_material_info(raw_mat)
			var cmat := minfo["mat"] as Material
			var lut_id: int = int(minfo["lut_id"])
			var uv_mode := String(minfo.get("uv_mode", _mat_uv_mode.get(cmat, "none")))
			var period_m: Vector2 = minfo.get("period_m", Vector2.ZERO) as Vector2
			var is_alpha := bool(_mat_is_alpha.get(cmat, false))
			var is_baked_west_family: bool = (cmat is ShaderMaterial and (cmat as ShaderMaterial).shader == _baked_west_shader)
			var fol_mode: bool = bool(minfo.get("fol_mode", false))
			var fol_pos: Vector2 = minfo.get("fol_pos", Vector2.ZERO) as Vector2
			var fol_size: Vector2 = minfo.get("fol_size", Vector2.ONE) as Vector2
			var fol_tint: Color = minfo.get("fol_tint", Color.WHITE) as Color
			var prop_mode: bool = bool(minfo.get("prop_mode", false))
			var prop_pos: Vector2 = minfo.get("prop_pos", Vector2.ZERO) as Vector2
			var prop_size: Vector2 = minfo.get("prop_size", Vector2.ONE) as Vector2
			var prop_uv_scale: Vector2 = minfo.get("prop_uv_scale", Vector2.ONE) as Vector2
			var prop_uv_off: Vector2 = minfo.get("prop_uv_off", Vector2.ZERO) as Vector2
			var std_vcol_mode: bool = bool(minfo.get("std_vcol_mode", false))
			var std_albedo: Color = minfo.get("std_albedo", Color.WHITE) as Color
			var std_use_vcol: bool = bool(minfo.get("std_use_mesh_vcol", false))
			var std_vcol_srgb: bool = bool(minfo.get("std_mesh_vcol_srgb", false))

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

			var write_uv2: bool = (not fol_mode) and (not prop_mode) and (not std_vcol_mode) and (
				has_uv2
				or uv_mode == "baked_lut"
				or uv_mode == "world_xz_lut"
				or uv_mode == "keep_uv_baked_lut"
				or uv_mode == "face_uv_opos_y"
			)
			var lut_uv2 := Vector2(float(lut_id), 0.0)

			for t_i in range(tri_count):
				var base := t_i * 3
				var i0 := idxs[base] if has_idx else base
				var i1 := idxs[base + 1] if has_idx else (base + 1)
				var i2 := idxs[base + 2] if has_idx else (base + 2)

				var lv0 := verts[i0]
				var lv1 := verts[i1]
				var lv2 := verts[i2]

				var w0 := xf * lv0
				var w1 := xf * lv1
				var w2 := xf * lv2

				# Lọc sạch tam giác suy biến diện tích ~0 & bụi nhỏ < 0.016m
				if (w1 - w0).cross(w2 - w0).length_squared() < 1e-10:
					continue
				var max_edge := maxf(w0.distance_to(w1), maxf(w1.distance_to(w2), w2.distance_to(w0)))
				if max_edge < min_edge_cut:
					continue

				var tier: String = "macro"
				if is_alpha or force_ground_node:
					tier = "ground"
				elif sec == "CayXanhTruong":
					# Cây đơn lẻ (vd CayDa): shadows_on = false (đã có TreeShadowProxies), giữ tán lớn >= 0.16m ở tầm nhìn xa
					if max_edge < TIER_DETAIL_EDGE:
						tier = "micro"
					elif max_edge < LOD1_MIN_EDGE:
						tier = "detail"
					else:
						tier = "ground"
				else:
					if max_edge >= TIER_MACRO_EDGE:
						tier = "macro" if mi_casts_shadow else "ground"
					elif is_gate_node or max_edge >= TIER_STRUCT_EDGE:
						tier = "struct"
					elif max_edge >= TIER_DETAIL_EDGE:
						tier = "detail"
					else:
						tier = "micro"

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

				if fol_mode:
					tuv0 = (fol_pos + Vector2(clampf(tuv0.x, 0.0, 1.0), clampf(tuv0.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
					tuv1 = (fol_pos + Vector2(clampf(tuv1.x, 0.0, 1.0), clampf(tuv1.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
					tuv2 = (fol_pos + Vector2(clampf(tuv2.x, 0.0, 1.0), clampf(tuv2.y, 0.0, 1.0)) * fol_size) * inv_fol_atlas
				elif prop_mode:
					tuv0 = (prop_pos + Vector2(clampf(tuv0.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv0.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
					tuv1 = (prop_pos + Vector2(clampf(tuv1.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv1.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
					tuv2 = (prop_pos + Vector2(clampf(tuv2.x * prop_uv_scale.x + prop_uv_off.x, 0.0, 1.0), clampf(tuv2.y * prop_uv_scale.y + prop_uv_off.y, 0.0, 1.0)) * prop_size) * inv_prop_atlas
				elif uv_mode == "baked_lut" or uv_mode == "face_uv" or uv_mode == "face_uv_opos_y":
					var op0 := lv0 * local_scale
					var op1 := lv1 * local_scale
					var op2 := lv2 * local_scale
					var axes := _compute_face_uv_axes(op0, op1, op2, ln0 + ln1 + ln2)
					var ax_r: Vector3 = axes[0]
					var ax_u: Vector3 = axes[1]
					tuv0 = Vector2(op0.dot(ax_r), -op0.dot(ax_u))
					tuv1 = Vector2(op1.dot(ax_r), -op1.dot(ax_u))
					tuv2 = Vector2(op2.dot(ax_r), -op2.dot(ax_u))
					if uv_mode == "baked_lut":
						if period_m.x > 0.0 and period_m.y > 0.0:
							var uv_shift := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
							tuv0 -= uv_shift
							tuv1 -= uv_shift
							tuv2 -= uv_shift
						tuv2_0 = lut_uv2
						tuv2_1 = lut_uv2
						tuv2_2 = lut_uv2
					elif uv_mode == "face_uv_opos_y":
						tuv2_0 = Vector2(op0.y, 0.0)
						tuv2_1 = Vector2(op1.y, 0.0)
						tuv2_2 = Vector2(op2.y, 0.0)
				elif uv_mode == "world_xz_lut":
					tuv0 = Vector2(w0.x, w0.z)
					tuv1 = Vector2(w1.x, w1.z)
					tuv2 = Vector2(w2.x, w2.z)
					if period_m.x > 0.0 and period_m.y > 0.0:
						var uv_shift_w := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
						tuv0 -= uv_shift_w
						tuv1 -= uv_shift_w
						tuv2 -= uv_shift_w
					tuv2_0 = lut_uv2
					tuv2_1 = lut_uv2
					tuv2_2 = lut_uv2
				elif uv_mode == "keep_uv_baked_lut":
					if period_m.x > 0.0 and period_m.y > 0.0:
						var uv_shift_k := Vector2(floor(tuv0.x / period_m.x), floor(tuv0.y / period_m.y)) * period_m
						tuv0 -= uv_shift_k
						tuv1 -= uv_shift_k
						tuv2 -= uv_shift_k
					tuv2_0 = lut_uv2
					tuv2_1 = lut_uv2
					tuv2_2 = lut_uv2
				elif uv_mode == "glass_xy":
					tuv0 = Vector2(lv0.x, lv0.y)
					tuv1 = Vector2(lv1.x, lv1.y)
					tuv2 = Vector2(lv2.x, lv2.y)

				var wn0 := (nrm_basis * ln0).normalized()
				var wn1 := (nrm_basis * ln1).normalized()
				var wn2 := (nrm_basis * ln2).normalized()

				var c0 := Color.WHITE if is_baked_west_family else (cols[i0] if has_col else Color.WHITE)
				var c1 := Color.WHITE if is_baked_west_family else (cols[i1] if has_col else Color.WHITE)
				var c2 := Color.WHITE if is_baked_west_family else (cols[i2] if has_col else Color.WHITE)
				if fol_mode:
					c0 = Color(c0.r * fol_tint.r, c0.g * fol_tint.g, c0.b * fol_tint.b, c0.a)
					c1 = Color(c1.r * fol_tint.r, c1.g * fol_tint.g, c1.b * fol_tint.b, c1.a)
					c2 = Color(c2.r * fol_tint.r, c2.g * fol_tint.g, c2.b * fol_tint.b, c2.a)
				elif std_vcol_mode or prop_mode:
					c0 = _bake_std_vertex_color(c0, has_col, std_albedo, std_use_vcol, std_vcol_srgb)
					c1 = _bake_std_vertex_color(c1, has_col, std_albedo, std_use_vcol, std_vcol_srgb)
					c2 = _bake_std_vertex_color(c2, has_col, std_albedo, std_use_vcol, std_vcol_srgb)

				var cell := _cell_index_for_xz((w0.x + w1.x + w2.x) * 0.3333333, (w0.z + w1.z + w2.z) * 0.3333333) if split_per_tri else fixed_cell
				var st := _get_bucket_st(buckets, cell, tier, cmat)

				if flip_winding:
					_emit_st_vert(st, w0, wn0, c0, tuv0, tuv2_0, write_uv2)
					_emit_st_vert(st, w2, wn2, c2, tuv2, tuv2_2, write_uv2)
					_emit_st_vert(st, w1, wn1, c1, tuv1, tuv2_1, write_uv2)
				else:
					_emit_st_vert(st, w0, wn0, c0, tuv0, tuv2_0, write_uv2)
					_emit_st_vert(st, w1, wn1, c1, tuv1, tuv2_1, write_uv2)
					_emit_st_vert(st, w2, wn2, c2, tuv2, tuv2_2, write_uv2)

	# Gộp MultiMeshInstance3D sẵn có (vd cỏ Flora) theo từng ô 8x6 & đặt tâm cục bộ mm_centroid
	var mm_buckets: Dictionary = {}
	var mm_mesh_cache: Dictionary = {}
	for mmi in multimeshes:
		var mm := mmi.multimesh
		if mm == null or mm.mesh == null or mm.mesh.get_surface_count() == 0:
			continue
		var base_mesh := mm.mesh
		var has_ov: bool = mmi.material_override != null
		var m_mat := _canonicalize_material(mmi.material_override if has_ov else base_mesh.surface_get_material(0))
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
		var mm_pair_key: String = "%d_%d_%d_%d_%d" % [
			src_mesh_id,
			m_mat.get_instance_id() if m_mat != null else 0,
			1 if has_ov else 0,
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
					"has_ov": has_ov,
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

	# Kết xuất 12 ô không gian (4x3), mỗi Chunk_* đặt mi.position = center_pos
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
				_commit_tier_mesh(cell_node, cell_tiers, "struct", "Chunk_Struct_%d_%d" % [ci, cj], false, TIER_STRUCT_VIS_END)
				_commit_tier_mesh(cell_node, cell_tiers, "detail", "Chunk_Detail_%d_%d" % [ci, cj], false, TIER_DETAIL_VIS_END)
				_commit_tier_mesh(cell_node, cell_tiers, "micro", "Chunk_Micro_%d_%d" % [ci, cj], false, TIER_MICRO_VIS_END)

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
					var mm_centroid := Vector3.ZERO
					for k_c in range(xfs.size()):
						mm_centroid += (xfs[k_c] as Transform3D).origin
					mm_centroid /= float(xfs.size())

					var new_mm := MultiMesh.new()
					new_mm.transform_format = MultiMesh.TRANSFORM_3D
					new_mm.use_colors = bool(info["use_col"])
					new_mm.use_custom_data = bool(info["use_cust"])
					new_mm.mesh = info["mesh"] as Mesh
					new_mm.instance_count = xfs.size()
					for k_i in range(xfs.size()):
						var wxf_i := xfs[k_i] as Transform3D
						new_mm.set_instance_transform(k_i, Transform3D(wxf_i.basis, wxf_i.origin - mm_centroid))
						if new_mm.use_colors:
							new_mm.set_instance_color(k_i, cols_a[k_i] as Color)
						if new_mm.use_custom_data:
							new_mm.set_instance_custom_data(k_i, custs_a[k_i] as Color)
					var out_mmi := MultiMeshInstance3D.new()
					out_mmi.name = "Chunk_MultiMesh_%d_%d_%d" % [ci, cj, mm_idx]
					mm_idx += 1
					out_mmi.position = mm_centroid
					out_mmi.multimesh = new_mm
					if bool(info["has_ov"]):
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
	var q_pos := Vector3(snappedf(pos.x, POS_SNAP), snappedf(pos.y, POS_SNAP), snappedf(pos.z, POS_SNAP))
	var n_unit: Vector3 = nrm.normalized() if nrm.length_squared() > 1e-8 else Vector3.UP
	var q_nrm := Vector3(snappedf(n_unit.x, NRM_SNAP), snappedf(n_unit.y, NRM_SNAP), snappedf(n_unit.z, NRM_SNAP))
	if q_nrm.length_squared() <= 1e-8:
		q_nrm = Vector3.UP
	var q_uv := Vector2(snappedf(uv.x, UV_SNAP), snappedf(uv.y, UV_SNAP))
	st.set_normal(q_nrm)
	st.set_color(col)
	st.set_uv(q_uv)
	if write_uv2:
		st.set_uv2(uv2)
	st.add_vertex(q_pos)


func _strip_white_color_array(arr: Array) -> void:
	if arr.size() <= Mesh.ARRAY_COLOR or not (arr[Mesh.ARRAY_COLOR] is PackedColorArray):
		return
	var carr := arr[Mesh.ARRAY_COLOR] as PackedColorArray
	for c in carr:
		if not c.is_equal_approx(Color.WHITE):
			return
	arr[Mesh.ARRAY_COLOR] = null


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

	var ordered_mats := _order_materials_opaque_first(mdict)
	var pending_surfaces: Array[Dictionary] = []
	var has_bounds := false
	var min_v := Vector3.ZERO
	var max_v := Vector3.ZERO

	for mat_k in ordered_mats:
		var st := mdict[mat_k] as SurfaceTool
		st.index()
		var arr: Array = st.commit_to_arrays()
		if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var v_arr := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		if v_arr.size() < 3:
			continue
		_strip_white_color_array(arr)
		for v_pt in v_arr:
			if not has_bounds:
				min_v = v_pt
				max_v = v_pt
				has_bounds = true
			else:
				min_v = min_v.min(v_pt)
				max_v = max_v.max(v_pt)
		pending_surfaces.append({
			"mat": mat_k,
			"arrays": arr,
		})

	if pending_surfaces.is_empty() or not has_bounds:
		return

	var raw_center := (min_v + max_v) * 0.5
	var center_pos := Vector3(roundf(raw_center.x), roundf(raw_center.y), roundf(raw_center.z))

	var combined := ArrayMesh.new()
	for s_entry in pending_surfaces:
		var mat_s := s_entry["mat"] as Material
		var arr_s: Array = s_entry["arrays"]
		var verts_s := arr_s[Mesh.ARRAY_VERTEX] as PackedVector3Array
		for v_i in range(verts_s.size()):
			verts_s[v_i] = verts_s[v_i] - center_pos
		arr_s[Mesh.ARRAY_VERTEX] = verts_s
		combined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr_s)
		var surf_idx := combined.get_surface_count() - 1
		if surf_idx >= 0:
			combined.surface_set_material(surf_idx, mat_s)

	if combined.get_surface_count() == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = center_pos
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
