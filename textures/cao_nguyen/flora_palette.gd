@tool
extends RefCounted
## Thư viện vật liệu 4-tone HD-2D, bộ sinh texture cụm lá pixel-art thủ tục & helper hình học 3D TĨNH 100%
## dùng chung cho toàn bộ Cây Cối (`models/cay_coi/*`) và Đạo Cụ Sân Trường (`models/dao_cu_san_truong/*`).
## Quy chuẩn bắt buộc:
## - Tỉ lệ duy nhất: 1 unit = 1 m = 32 texels, lọc Nearest (không mipmap), alpha-scissor = 0.5.
## - TĨNH 100% (0 hoạt ảnh, 0 wind sway, 0 TIME, 0 _process, 0 AnimationPlayer, 0 CPUParticles3D/GPUParticles3D).
## - Tương thích 100% gl_compatibility / WebGL2 (Zero-Repack StageLoader), không dùng class_name, không dùng instance uniform.

const SURF := preload("res://hd2d/shaders/surface.gdshader")
const Builder := preload("res://hd2d/core/builder.gd")
const TEXEL := 32.0
const LEAF_KEY_DIR := Vector3(-0.36, 0.85, -0.38)

# Không giữ Shader / Material / ImageTexture trong `static var` để đảm bảo 0% rò rỉ RID/DummyShader
# khi thoát Godot headless (`ci_verify_all.py` / `render_item_4views.gd`), toàn bộ RefCounted tự hủy theo MeshInstance3D!

# =============================================================================
# 1. SHADER BỀ MẶT ĐẶC TĨNH (Vỏ cây cau đốt vòng, vỏ nhẵn đốm địa y, đá mài granito, vỏ mít gai)
# =============================================================================
const FLORA_SURFACE_SHADER_CODE := """
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform int pattern = 30;
uniform vec3 c0 : source_color = vec3(0.28, 0.26, 0.28);
uniform vec3 c1 : source_color = vec3(0.45, 0.42, 0.40);
uniform vec3 c2 : source_color = vec3(0.62, 0.59, 0.54);
uniform vec3 c3 : source_color = vec3(0.78, 0.74, 0.67);
uniform vec3 chip_light : source_color = vec3(0.92, 0.92, 0.89);
uniform vec3 chip_dark : source_color = vec3(0.18, 0.20, 0.22);
uniform float texel = 32.0;
uniform float ring_step = 3.5;
uniform float rough = 0.82;
uniform float spec = 0.22;
uniform float bump = 0.35;
uniform float moss = 0.0;
uniform float emissive = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.96, 0.86);

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 opos;
varying vec3 onrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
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

// Returns vec4(rgb_override_or_neg, ramp_val, height_01, chip_mix)
vec4 eval_flora_pat(vec2 t, float big) {
	if (pattern == 30) {
		// Ringed palm trunk (cau vua / cau cảnh): soft natural ash-taupe horizontal growth scars + vertical fiber (no zebra contrast)
		float rp = max(ring_step, 2.5);
		float ry = opos.y * texel;
		float r_id = floor(ry / rp);
		float r_frac = ry - r_id * rp;
		float fiber = (vnoise(vec2(t.x * 0.55, ry * 0.12)) - 0.5) * 0.16;
		float lichen = smoothstep(0.64, 0.84, vnoise(vec2(t.x * 0.10, ry * 0.06) + vec2(7.3, 19.1))) * 0.16;
		if (r_frac < 0.85) {
			float scar_v = clamp(0.34 + (hash12(vec2(r_id, floor(t.x * 0.25))) - 0.5) * 0.14 + lichen, 0.12, 0.88);
			return vec4(-1.0, scar_v, 0.44, 0.0);
		}
		float seg_swell = sin(clamp((r_frac - 0.85) / max(rp - 0.85, 1.0), 0.0, 1.0) * 3.14159265);
		float v = clamp(0.54 + seg_swell * 0.14 + fiber + lichen + big * 0.10 + (hash12(t) - 0.5) * 0.06, 0.16, 0.96);
		return vec4(-1.0, v, 0.68 + seg_swell * 0.22, 0.0);
	}
	if (pattern == 31) {
		// Smooth pale bark with gentle dappled lichen (phượng vĩ, sanh, bồ đề - harmonious transitions, no camo blotches)
		float grain = (vnoise(vec2(t.x * 0.28, t.y * 0.09)) - 0.5) * 0.16;
		float patch_hi = smoothstep(0.60, 0.80, vnoise(t * 0.10 + vec2(13.1, 5.7)));
		float lenticel = (hash12(vec2(floor(t.x * 0.5), t.y)) > 0.95) ? -0.12 : 0.0;
		float v = clamp(0.52 + grain + patch_hi * 0.16 + lenticel + big * 0.09, 0.12, 0.95);
		return vec4(-1.0, v, 0.66 + grain * 0.4 + patch_hi * 0.10, 0.0);
	}
	if (pattern == 32) {
		// Polished stone granito / terrazzo courtyard bench (fine 1-texel mineral chips on uniform slab, no camo blotches)
		float base_n = (vnoise(t * 0.16) - 0.5) * 0.08;
		float v = clamp(0.60 + base_n + big * 0.06, 0.28, 0.92);
		float h_rnd = hash12(t + vec2(23.7, 41.9));
		if (h_rnd < 0.16) {
			return vec4(1.0, v, 0.92, 0.26);
		}
		if (h_rnd > 0.86) {
			return vec4(2.0, v, 0.86, 0.22);
		}
		return vec4(-1.0, v, 0.89 + base_n * 0.06, 0.0);
	}
	if (pattern == 33) {
		// Bumpy jackfruit rind (vỏ mít gai lục giác nhỏ)
		vec2 cell = floor(t / 2.0);
		vec2 lc = t - cell * 2.0;
		bool peak = (lc.x < 1.0 && lc.y < 1.0);
		float cv = hash12(cell) * 0.22;
		float v = peak ? (0.58 + cv) : (0.24 + cv * 0.5);
		return vec4(-1.0, clamp(v + big * 0.10, 0.04, 0.98), peak ? 0.95 : 0.30, 0.0);
	}
	// Pattern 34: Aged molded cement pot / smooth matte plastic / painted metal
	float soft = (vnoise(t * 0.13) - 0.5) * 0.16 + (hash12(t) - 0.5) * 0.05;
	float v34 = clamp(0.58 + soft + big * 0.10, 0.06, 0.96);
	return vec4(-1.0, v34, 0.80 + soft * 0.25, 0.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	float big = vnoise(wpos.xz * 0.14 + vec2(wpos.y * 0.09)) - 0.5;
	vec4 p = eval_flora_pat(t, big);
	float hx = eval_flora_pat(t + vec2(1.0, 0.0), big).z;
	float hy = eval_flora_pat(t + vec2(0.0, 1.0), big).z;

	vec3 col = ramp4(p.y, c0, c1, c2, c3);
	if (p.x > 0.5 && p.x < 1.5) {
		col = mix(col, chip_light, p.w);
	} else if (p.x > 1.5) {
		col = mix(col, chip_dark, p.w);
	}

	float up_w = clamp(wnrm.y, 0.0, 1.0);
	if (moss > 0.001) {
		float m = vnoise(t * 0.08 + vec2(17.3, 9.1)) * 0.72 + hash12(t) * 0.28;
		if (m > 1.0 - moss * (0.35 + 0.65 * up_w)) {
			col = mix(col, ramp4(p.y * 0.85, vec3(0.08, 0.16, 0.09), vec3(0.14, 0.27, 0.12), vec3(0.23, 0.40, 0.16), vec3(0.36, 0.53, 0.22)), 0.72);
		}
	}

	col *= COLOR.rgb;
	float wet = clamp(wetness * (0.5 + 0.5 * up_w), 0.0, 1.0);
	ALBEDO = col * (1.0 - wet * 0.34);
	ROUGHNESS = clamp(mix(rough, 0.14, wet), 0.05, 1.0);
	SPECULAR = mix(spec, 0.56, wet);

	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (hx - p.z) + B * (hy - p.z)) * bump * 0.55);

	if (emissive > 0.0) {
		EMISSION = emit_color * emissive * (0.85 + 0.30 * p.y);
	}
}
"""

# =============================================================================
# 2. SHADER TÁN LÁ PIXEL-ART TĨNH 100% (0 WIND SWAY, ALPHA SCISSOR 0.5, VOLUME NORMAL 360°)
# =============================================================================
const STATIC_FOLIAGE_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest;
uniform vec3 tint : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 translucent : source_color = vec3(0.32, 0.44, 0.14);
uniform float rough = 0.74;
uniform float spec = 0.22;
uniform float use_volume_normal = 1.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 v_view_nrm;

void vertex() {
	// 100% STATIC: zero wind_offset, zero TIME displacement!
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
	v_view_nrm = (VIEW_MATRIX * vec4(wnrm, 0.0)).xyz;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec4 c = texture(atlas, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;

	if (use_volume_normal > 0.5 && dot(v_view_nrm, v_view_nrm) > 1e-6) {
		NORMAL = normalize(v_view_nrm);
	}

	float up_w = clamp(wnrm.y * 0.5 + 0.5, 0.0, 1.0);
	float wet = clamp(wetness * (0.45 + 0.55 * up_w), 0.0, 1.0);
	ALBEDO = c.rgb * COLOR.rgb * tint * (1.0 - wet * 0.24);
	BACKLIGHT = translucent * (0.45 + 0.55 * clamp(COLOR.r, 0.0, 1.2));
	ROUGHNESS = clamp(mix(rough, 0.20, wet), 0.08, 1.0);
	SPECULAR = mix(spec, 0.52, wet);
}
"""


# =============================================================================
# 3. QUẢN LÝ CACHE & SHADER INSTANCE
# =============================================================================

static func clear_caches() -> void:
	# Giữ API tương thích hợp đồng `clear_caches()` của dự án; không lưu Resource tĩnh nên luôn 0 leak.
	pass


static func _get_frame_cache() -> Dictionary:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var st: SceneTree = ml as SceneTree
		var rt: Window = st.root
		if rt != null:
			if rt.has_meta("_cn_flora_frame_cache"):
				var existing_cache: Variant = rt.get_meta("_cn_flora_frame_cache")
				if existing_cache is Dictionary:
					return existing_cache as Dictionary
			var cache: Dictionary = {"mats": null, "fol_sh": null, "fol_mats": {}}
			rt.set_meta("_cn_flora_frame_cache", cache)
			var wr: WeakRef = weakref(rt)
			var cleanup_cb: Callable = func() -> void:
				var ref_val: Variant = wr.get_ref()
				if ref_val is Object:
					var obj: Object = ref_val as Object
					if is_instance_valid(obj) and obj.has_meta("_cn_flora_frame_cache"):
						obj.remove_meta("_cn_flora_frame_cache")
			st.process_frame.connect(cleanup_cb, Object.CONNECT_ONE_SHOT)
			return cache
	return {}


static func _cached_foliage_shader(cache: Dictionary) -> Shader:
	if not cache.is_empty():
		var cached_sh: Variant = cache.get("fol_sh", null)
		if cached_sh is Shader:
			return cached_sh as Shader
		var sh: Shader = _make_static_foliage_shader()
		cache["fol_sh"] = sh
		return sh
	return _make_static_foliage_shader()


static func _cached_foliage_mat(cache: Dictionary, fol_sh: Shader, kind: String) -> ShaderMaterial:
	if not cache.is_empty():
		var fol_mats_v: Variant = cache.get("fol_mats", null)
		if fol_mats_v is Dictionary:
			var fol_mats: Dictionary = fol_mats_v as Dictionary
			if fol_mats.has(kind):
				var existing: Variant = fol_mats[kind]
				if existing is ShaderMaterial:
					return existing as ShaderMaterial
			var mt: ShaderMaterial = _foliage_mat_with_shader(fol_sh, kind)
			fol_mats[kind] = mt
			return mt
	return _foliage_mat_with_shader(fol_sh, kind)


static func _make_flora_surf_shader() -> Shader:
	var sh := Shader.new()
	sh.code = FLORA_SURFACE_SHADER_CODE
	return sh


static func _make_static_foliage_shader() -> Shader:
	var sh := Shader.new()
	sh.code = STATIC_FOLIAGE_SHADER_CODE
	return sh


static func _smat_with(flora_sh: Shader, pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = flora_sh if pattern >= 30 else SURF
	mt.set_shader_parameter("pattern", pattern)
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in range(4):
		mt.set_shader_parameter("c%d" % i, Color.html(String(cols[i])))
	for k: Variant in opts:
		var val: Variant = opts[k]
		if (val is String) and String(val).begins_with("#"):
			mt.set_shader_parameter(String(k), Color.html(String(val)))
		else:
			mt.set_shader_parameter(String(k), val)
	return mt


static func _smat(pattern: int, cols: Array, opts: Dictionary = {}) -> ShaderMaterial:
	var sh: Shader = _make_flora_surf_shader() if pattern >= 30 else null
	return _smat_with(sh, pattern, cols, opts)


# =============================================================================
# 4. BẢNG VẬT LIỆU BỀ MẶT ĐẶC 4-TONE (`materials()` & `get_materials()`)
# =============================================================================

static func materials() -> Dictionary:
	var cache: Dictionary = _get_frame_cache()
	if not cache.is_empty():
		var cached_mats: Variant = cache.get("mats", null)
		if cached_mats is Dictionary:
			return (cached_mats as Dictionary).duplicate()
	var fsh: Shader = _make_flora_surf_shader()
	var out_mats: Dictionary = {
		# --- 8 Bệ Showcase Đầu Tiên Khi Click `flora_palette.gd` Trên Web Inspector ---
		"bark_rough_grey": _smat_with(fsh, 7, ["#2b2630", "#474044", "#685f5b", "#8b8177"], {"rough": 0.88, "spec": 0.16, "bump": 0.90, "moss": 0.14}),
		"bark_pine_brown": _smat_with(fsh, 7, ["#24181c", "#3e2a27", "#5c3f35", "#7c5846"], {"rough": 0.86, "spec": 0.18, "bump": 0.95, "moss": 0.06}),
		"bark_palm_ringed": _smat_with(fsh, 30, ["#56514d", "#6e6861", "#878076", "#a19a8d"], {"ring_step": 4.2, "rough": 0.82, "spec": 0.20, "bump": 0.30, "moss": 0.08}),
		"bark_smooth_pale": _smat_with(fsh, 31, ["#4d494c", "#65605e", "#7f7973", "#9b948a"], {"rough": 0.80, "spec": 0.20, "bump": 0.24, "moss": 0.08}),
		"stone_granito_grey": _smat_with(fsh, 32, ["#687076", "#7a8388", "#8e979c", "#a5aeaf"], {"chip_light": "#d4dad8", "chip_dark": "#464e54", "rough": 0.36, "spec": 0.50, "bump": 0.05}),
		"pot_terracotta": _smat_with(fsh, 34, ["#522623", "#7d3c2e", "#a8583e", "#cc7b56"], {"rough": 0.72, "spec": 0.24, "bump": 0.18}),
		"plastic_green_bin": _smat_with(fsh, 11, ["#133e28", "#1d6339", "#2c8a4d", "#4bb067"], {"rough": 0.48, "spec": 0.38, "bump": 0.04}),
		"cast_iron_dark": _smat_with(fsh, 11, ["#141920", "#222a32", "#344049", "#4e5c65"], {"rough": 0.42, "spec": 0.58, "bump": 0.08}),

		# --- Nhóm Vỏ Cây, Thân Cau, Đất Trồng & Chậu Cảnh Thực Địa ---
		"bark_thuja_redbrown": _smat_with(fsh, 6, ["#2c1b1d", "#4c2e29", "#6f4539", "#93614d"], {"rough": 0.85, "spec": 0.18, "bump": 0.72}),
		"bark_palm_dark": _smat_with(fsh, 30, ["#252326", "#3d3a38", "#58544e", "#767065"], {"ring_step": 3.0, "rough": 0.80, "spec": 0.22, "bump": 0.40, "moss": 0.12}),
		"palm_crownshaft_green": _smat_with(fsh, 11, ["#21442a", "#336638", "#4b8a49", "#6cae61"], {"rough": 0.44, "spec": 0.42, "bump": 0.05}),
		"palm_spathe_dry": _smat_with(fsh, 4, ["#2a1d1b", "#463127", "#654837", "#86634b"], {"rough": 0.90, "spec": 0.14, "bump": 0.85}),
		"soil_dark": _smat_with(fsh, 8, ["#1c1517", "#302420", "#47362d", "#604a3d"], {"rough": 0.94, "spec": 0.10, "bump": 0.45}),
		"soil_basalt_red": _smat_with(fsh, 0, ["#381d1b", "#572f25", "#784332", "#995a43"], {"rough": 0.92, "spec": 0.12, "bump": 0.35}),
		"pot_cement_white": _smat_with(fsh, 11, ["#83858e", "#a7a9b0", "#cbcdcf", "#ecebe6"], {"rough": 0.76, "spec": 0.22, "bump": 0.08}),
		"pot_cement_aged": _smat_with(fsh, 34, ["#55514d", "#767169", "#9a9387", "#beb7a9"], {"rough": 0.82, "spec": 0.20, "bump": 0.24, "moss": 0.18}),
		"stone_granito_beige": _smat_with(fsh, 32, ["#786c5d", "#8d806e", "#a49682", "#bdb09b"], {"chip_light": "#ebe3d3", "chip_dark": "#52463c", "rough": 0.36, "spec": 0.48, "bump": 0.05}),
		"wood_stake_tan": _smat_with(fsh, 6, ["#3c2a21", "#5d4231", "#815e44", "#a57d5b"], {"rough": 0.82, "spec": 0.18, "bump": 0.45}),
		"jackfruit_skin": _smat_with(fsh, 33, ["#324020", "#4d6129", "#6c8335", "#8fa447"], {"rough": 0.78, "spec": 0.22, "bump": 0.55}),
		"ribbon_red": _smat_with(fsh, 11, ["#5b131b", "#8e1e25", "#be2d31", "#e54845"], {"rough": 0.62, "spec": 0.28, "bump": 0.04}),
		"bark_lime_whitewash": _smat_with(fsh, 30, ["#7c7b78", "#a19f9a", "#c7c5be", "#eae8e1"], {"ring_step": 3.5, "rough": 0.86, "spec": 0.16, "bump": 0.34}),
		"pot_porcelain_white": _smat_with(fsh, 11, ["#9da3ad", "#c0c5ce", "#e0e4e9", "#f8f9f7"], {"rough": 0.22, "spec": 0.72, "bump": 0.03}),
		"pebble_white": _smat_with(fsh, 8, ["#7d8088", "#a4a7ae", "#cbcdd2", "#eeefe9"], {"rough": 0.68, "spec": 0.28, "bump": 0.35}),
		"zamioculcas_stem_green": _smat_with(fsh, 11, ["#1e3b24", "#2f5c34", "#468045", "#68a65b"], {"rough": 0.42, "spec": 0.44, "bump": 0.04}),

		# --- Nhóm Đạo Cụ Sân Trường, Hành Lang PCCC, Đèn Sân Vườn & Thể Thao ---
		"pccc_red_paint": _smat_with(fsh, 11, ["#581319", "#8b1c21", "#bc2a2b", "#df453f"], {"rough": 0.38, "spec": 0.52, "bump": 0.04}),
		"pccc_yellow_label": _smat_with(fsh, 11, ["#785219", "#a97623", "#d49c35", "#f0c255"], {"rough": 0.52, "spec": 0.32, "bump": 0.03}),
		"rubber_hose_black": _smat_with(fsh, 11, ["#101216", "#1c1f26", "#2b2f38", "#3f4450"], {"rough": 0.78, "spec": 0.18, "bump": 0.05}),
		"pccc_glass_clear": _smat_with(fsh, 9, ["#182638", "#29405b", "#416182", "#698eb0"], {"rough": 0.18, "spec": 0.82, "bump": 0.02, "emissive": 0.0}),
		"lamp_globe_white": _smat_with(fsh, 34, ["#adb5c3", "#ccd3de", "#e7ebf1", "#fffdf7"], {"rough": 0.24, "spec": 0.65, "bump": 0.02, "emissive": 0.36, "emit_color": "#fff3d6"}),
		"galvanized_steel": _smat_with(fsh, 11, ["#515965", "#727c89", "#97a1af", "#bec7d3"], {"rough": 0.38, "spec": 0.64, "bump": 0.05}),
		"inox_bright": _smat_with(fsh, 11, ["#6d7784", "#95a0af", "#c1cbd8", "#ecf2f9"], {"rough": 0.20, "spec": 0.88, "bump": 0.03}),
		"sign_blue_paint": _smat_with(fsh, 11, ["#13325a", "#1d4b85", "#2b67ae", "#4687d2"], {"rough": 0.46, "spec": 0.42, "bump": 0.04}),
		"sign_white_board": _smat_with(fsh, 11, ["#9da3af", "#bdc3ce", "#dde1e7", "#f6f7f5"], {"rough": 0.50, "spec": 0.36, "bump": 0.03}),
		"hoop_orange_paint": _smat_with(fsh, 11, ["#6c2517", "#9c391f", "#ca512a", "#ea713c"], {"rough": 0.42, "spec": 0.48, "bump": 0.04}),
		"net_cord_white": _smat_with(fsh, 10, ["#8d939e", "#b0b6c0", "#d4d8df", "#f4f5f2"], {"rough": 0.82, "spec": 0.16, "bump": 0.15}),
		"pvc_pipe_grey": _smat_with(fsh, 11, ["#4a535f", "#677281", "#8793a2", "#a9b5c3"], {"rough": 0.46, "spec": 0.40, "bump": 0.03}),
		"roof_corrugated_red": _smat_with(fsh, 12, ["#541a1e", "#822927", "#b03d33", "#d65d48"], {"rough": 0.52, "spec": 0.38, "bump": 0.42}),
		"cement_plaster_aged": _smat_with(fsh, 0, ["#585550", "#78746c", "#999489", "#bab4a7"], {"rough": 0.88, "spec": 0.16, "bump": 0.24, "moss": 0.16}),
		"corkboard_green_felt": _smat_with(fsh, 10, ["#15382a", "#20563f", "#307756", "#489b72"], {"rough": 0.86, "spec": 0.14, "bump": 0.12}),
		"safety_orange_cone": _smat_with(fsh, 11, ["#782313", "#b0361a", "#de5325", "#f87b3c"], {"rough": 0.46, "spec": 0.42, "bump": 0.03}),
		"flag_red_cloth": _smat_with(fsh, 10, ["#5c1118", "#941b20", "#c7292a", "#eb443e"], {"rough": 0.76, "spec": 0.18, "bump": 0.08}),
		"flag_gold_star": _smat_with(fsh, 11, ["#8c6214", "#bd881c", "#e6ae29", "#fcd34d"], {"rough": 0.54, "spec": 0.36, "bump": 0.04}),
		"seat_leather_black": _smat_with(fsh, 10, ["#111318", "#1d2028", "#2c313c", "#414754"], {"rough": 0.62, "spec": 0.32, "bump": 0.06}),
		"body_paint_navy": _smat_with(fsh, 11, ["#12203b", "#1c335e", "#2b4d87", "#456fb3"], {"rough": 0.26, "spec": 0.74, "bump": 0.02}),
	}
	if not cache.is_empty():
		cache["mats"] = out_mats
		return out_mats.duplicate()
	return out_mats


func get_materials() -> Dictionary:
	return materials()


## Tiện ích nạp trọn bộ vật liệu bề mặt đặc + các họ tán lá vào `Builder.mats` chỉ bằng 1 dòng gọi.
static func bind_all_materials(b: Variant, foliage_keys: Array = []) -> void:
	var cache: Dictionary = _get_frame_cache()
	var all_mats: Dictionary = materials()
	var fol_sh: Shader = _cached_foliage_shader(cache)
	var keys_to_load: Array = foliage_keys
	if keys_to_load.is_empty():
		keys_to_load = [
			"pine_needle", "araucaria_tier", "thuja_cypress",
			"palm_frond", "areca_frond", "zamioculcas_frond",
			"flamboyant_feathery", "flamboyant_flower", "acacia_willow",
			"terminalia_broad", "bodhi_heart", "jackfruit_glossy",
			"ficus_banyan", "shade_canopy_dense", "shade_canopy_bright", "lagerstroemia_violet",
			"shrub_trimmed", "hedge_golden", "groundcover_green", "arachis_peanut_yellow",
			"bougainvillea_magenta", "pot_foliage_variegated", "pot_flower_red_yellow",
		]
	for raw_k: Variant in keys_to_load:
		var k_str: String = String(raw_k)
		all_mats[k_str] = _cached_foliage_mat(cache, fol_sh, k_str)
	b.mats = all_mats


## Bọc một `Image` pixel-art thủ tục (như chữ in trên ghế đá, logo thùng rác, bảng PCCC, biển báo) thành StandardMaterial3D Nearest sắc nét.
static func make_sign_plate_material(img: Image, double_sided: bool = false) -> StandardMaterial3D:
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if img.detect_alpha() != Image.ALPHA_NONE:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED if double_sided else BaseMaterial3D.CULL_BACK
	mat.roughness = 0.56
	mat.metallic_specular = 0.24
	return mat


# =============================================================================
# 5. BỘ SINH TEXTURE CỤM LÁ PIXEL-ART THỦ TỤC (`ImageTexture` Nearest, `1u = 32px`)
# =============================================================================

static func _h2(x: int, y: int, s: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _ramp_col(cols: Array, v: float) -> Color:
	var idx: int = clampi(int(floorf(clampf(v, 0.0, 0.999) * float(cols.size()))), 0, cols.size() - 1)
	return Color.html(String(cols[idx]))


static func _set_px_safe(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


## Họ 1: Tán lá cây bóng mát, đa/sanh, bàng bản to, bồ đề, mít (8 ô x 64x64 = 512x64 px).
static func _make_broad_clump_atlas(seed_: int, cols: Array, cell_px: float, hole_rate: float, aspect_y: float) -> ImageTexture:
	var img := Image.create(512, 64, false, Image.FORMAT_RGBA8)
	for k: int in range(8):
		var ox: int = k * 64
		var ph: float = float(k) * 1.63 + float(seed_) * 0.7
		var base_r: float = 21.0 + float(k % 4) * 2.1
		var sub_lobes: bool = (k % 2 == 1)
		for y: int in range(64):
			for x: int in range(64):
				var p := Vector2(float(x) + 0.5, float(y) + 0.5)
				var d := p - Vector2(32.0, 33.0)
				var ang: float = atan2(d.y, d.x)
				var rr: float = base_r + 3.4 * sin(ang * 5.0 + ph) + 2.3 * sin(ang * 8.0 - ph * 1.7) + _h2(x, y, seed_ + k) * 2.4
				var inside: bool = Vector2(d.x, d.y * aspect_y).length() <= rr
				if sub_lobes:
					var side_off: float = 12.5 if (k % 4 == 1) else -12.5
					var d2 := p - Vector2(32.0 + side_off, 24.0)
					var d3 := p - Vector2(32.0 - side_off * 0.8, 37.0)
					inside = (Vector2(d.x * 1.18, d.y * 1.24).length() <= rr * 0.86) or (d2.length() <= rr * 0.56) or (d3.length() <= rr * 0.50)
				if not inside:
					continue

				var gx: int = int(floorf(p.x / cell_px))
				var gy: int = int(floorf(p.y / cell_px))
				var f1: float = 1e9
				var f2: float = 1e9
				var off := Vector2.ZERO
				var best_c := Vector2i.ZERO
				for j: int in range(-1, 2):
					for i: int in range(-1, 2):
						var c := Vector2i(gx + i, gy + j)
						var q := (Vector2(float(c.x), float(c.y)) + Vector2(
							0.16 + 0.68 * _h2(c.x, c.y, seed_ * 3 + k),
							0.16 + 0.68 * _h2(c.y, c.x, seed_ * 5 + k)
						)) * cell_px
						var dd: float = p.distance_squared_to(q)
						if dd < f1:
							f2 = f1
							f1 = dd
							off = p - q
							best_c = c
						elif dd < f2:
							f2 = dd
				var edge: float = sqrt(f2) - sqrt(f1)
				if edge < 0.95 and _h2(best_c.x, best_c.y, seed_ + 73 + k) < hole_rate:
					continue
				var v: float = 0.56 - (off.x * 0.048 + off.y * 0.062) - (d.y / 64.0) * 0.52 + (_h2(best_c.x, best_c.y, seed_ + 19) - 0.5) * 0.30
				if edge < 1.05:
					v -= 0.30
				img.set_pixel(ox + x, y, _ramp_col(cols, v))
	return ImageTexture.create_from_image(img)


## Họ 2: Tán lá phượng vĩ kép lông chim nhỏ mảnh thoáng sáng (& biến thể điểm hoa phượng đỏ).
static func _make_feathery_bipinnate_atlas(seed_: int, cols: Array, flower_cols: Array, flower_chance: float) -> ImageTexture:
	var img := Image.create(512, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 977 + 1337
	var stem_col := _ramp_col(cols, 0.32)

	for cell: int in range(8):
		var ox: int = cell * 64
		# Vẽ 7–9 cuống lá kép (rachis) toả nhẹ và đính hàng chục cặp lá chét 2x1..3x2 px có khe sáng tự nhiên
		var frond_n: int = 8
		for f_idx: int in range(frond_n):
			var sx0: float = rng.randf_range(16.0, 48.0)
			var sy0: float = rng.randf_range(16.0, 50.0)
			var ang: float = rng.randf_range(-PI * 0.92, PI * 0.18) if f_idx % 2 == 0 else rng.randf_range(-PI * 1.08, PI * 0.08)
			var flen: float = rng.randf_range(16.0, 25.0)
			var curve: float = rng.randf_range(-0.35, 0.35)
			var steps: int = int(flen)
			for st: int in range(steps):
				var t: float = float(st) / maxf(1.0, float(steps - 1))
				var ca: float = ang + curve * t
				var cx: float = sx0 + cos(ca) * float(st)
				var cy: float = sy0 + sin(ca) * float(st)
				var px_c: int = int(roundf(cx))
				var py_c: int = int(roundf(cy))
				if px_c >= 3 and px_c <= 60 and py_c >= 3 and py_c <= 60:
					if st % 2 == 0:
						_set_px_safe(img, ox + px_c, py_c, stem_col)
				if st >= 2 and st % 2 == 0:
					var nx: float = -sin(ca)
					var ny: float = cos(ca)
					var pinna_w: int = clampi(int(roundf(4.8 * sin(t * PI * 0.85 + 0.25))), 2, 5)
					for side: float in [-1.0, 1.0]:
						for pw: int in range(1, pinna_w + 1):
							var lx: int = int(roundf(cx + nx * side * float(pw) + cos(ca) * 0.35 * float(pw)))
							var ly: int = int(roundf(cy + ny * side * float(pw) + sin(ca) * 0.35 * float(pw)))
							if lx >= 2 and lx <= 61 and ly >= 2 and ly <= 61:
								var lit: float = 0.62 - (float(ly) / 64.0) * 0.42 + (float(pw) / 6.0) * 0.16 + (_h2(lx, ly, seed_ + cell) - 0.5) * 0.22
								_set_px_safe(img, ox + lx, ly, _ramp_col(cols, lit))
								if pw <= 3 and (pw + st) % 2 == 0 and ly + 1 <= 61:
									_set_px_safe(img, ox + lx, ly + 1, _ramp_col(cols, lit - 0.16))

		# Điểm các cụm hoa nhỏ trên đỉnh tán (hoa phượng đỏ cam hoặc bằng lăng tím)
		if flower_chance > 0.001 and not flower_cols.is_empty():
			var blooms: int = int(roundf(14.0 * flower_chance))
			for _b: int in range(blooms):
				var bx: int = rng.randi_range(12, 51)
				var by: int = rng.randi_range(8, 38)
				var petals: Array = [
					Vector2i(0, 0), Vector2i(-1, 0), Vector2i(1, 0),
					Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1),
				]
				for idx_p: int in range(petals.size()):
					var off_p: Vector2i = petals[idx_p]
					var pv: float = 0.85 if idx_p == 0 else (0.68 - float(off_p.y) * 0.18 + rng.randf_range(-0.1, 0.1))
					_set_px_safe(img, ox + bx + off_p.x, by + off_p.y, _ramp_col(flower_cols, pv))

	return ImageTexture.create_from_image(img)


## Họ 3: Lá kim Thông/Tùng Bách Tán xếp tầng ngang (`mode = 0`) & Trắc Bách Diệp xếp quạt đứng (`mode = 1`).
static func _make_conifer_spray_atlas(seed_: int, cols: Array, mode: int) -> ImageTexture:
	var img := Image.create(512, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 613 + mode * 101
	var twig_col := Color.html("#3b2a24")

	for cell: int in range(8):
		var ox: int = cell * 64
		if mode == 0:
			# Thông bách tán (Araucaria): cành ngang với hàng loạt chổi lá kim cong chếch lên trên như bàn chải dày
			var branches: int = 4 + (cell % 2)
			for b_i: int in range(branches):
				var y_base: float = 18.0 + float(b_i) * 10.5 + rng.randf_range(-1.5, 1.5)
				var x_left: int = 7 + (b_i % 2) * 4
				var x_right: int = 57 - ((b_i + 1) % 2) * 4
				for x: int in range(x_left, x_right + 1):
					var u: float = float(x - x_left) / maxf(1.0, float(x_right - x_left))
					var arch_y: float = y_base + sin(u * PI) * 2.5 - pow(absf(u - 0.5) * 2.0, 2.0) * 2.2
					var py_s: int = clampi(int(roundf(arch_y)), 4, 60)
					_set_px_safe(img, ox + x, py_s, twig_col)
					# Chổi lá kim mọc hướng lên trên (-Y trong ảnh) và hơi xoè 2 bên
					var needle_h: int = 5 + int(roundf(sin(u * PI) * 3.5))
					for ny: int in range(1, needle_h + 1):
						var f: float = float(ny) / float(needle_h)
						var nx_jit: int = int(roundf((u - 0.5) * 3.0 * f))
						var px_n: int = clampi(x + nx_jit, 2, 61)
						var py_n: int = clampi(py_s - ny, 2, 61)
						var v: float = 0.28 + f * 0.56 - float(b_i) * 0.06 + (_h2(px_n, py_n, seed_ + cell) - 0.5) * 0.16
						_set_px_safe(img, ox + px_n, py_n, _ramp_col(cols, v))
					# Hàng gai kim ngắn phía bụng dưới cành tạo độ dày trụ tròn
					for ny_b: int in range(1, 4):
						var py_b: int = clampi(py_s + ny_b, 2, 61)
						_set_px_safe(img, ox + x, py_b, _ramp_col(cols, 0.16 + float(3 - ny_b) * 0.08))
		else:
			# Trắc bách diệp (Thuja): các phiến lá vảy mọc rẽ quạt chữ V thẳng đứng từ gốc cụm lên đỉnh
			var fans: int = 11
			for f_i: int in range(fans):
				var fx0: float = 32.0 + rng.randf_range(-12.0, 12.0)
				var fy0: float = rng.randf_range(44.0, 58.0)
				var spread: float = (fx0 - 32.0) / 14.0
				var ang: float = -PI * 0.5 + spread * 0.55 + rng.randf_range(-0.18, 0.18)
				var flen: int = rng.randi_range(24, 38)
				for st: int in range(flen):
					var t: float = float(st) / float(flen)
					var cx: int = int(roundf(fx0 + cos(ang) * float(st)))
					var cy: int = int(roundf(fy0 + sin(ang) * float(st)))
					var hw: int = clampi(int(roundf(sin(t * PI) * 3.6)), 1, 4)
					for dx: int in range(-hw, hw + 1):
						if abs(dx) == hw and (st + dx) % 2 != 0:
							continue
						var px_t: int = clampi(cx + dx, 2, 61)
						var py_t: int = clampi(cy, 2, 61)
						var lit_t: float = 0.24 + t * 0.62 - absf(float(dx)) * 0.07 + (_h2(px_t, py_t, seed_ + cell) - 0.5) * 0.15
						_set_px_safe(img, ox + px_t, py_t, _ramp_col(cols, lit_t))

	return ImageTexture.create_from_image(img)


## Họ 4: Bụi cây cắt tỉa mịn (tròn/hộp/viền bồn), hoa giấy tím hồng & cây cảnh lá màu/hoa nhỏ trong chậu.
static func _make_trimmed_shrub_atlas(seed_: int, leaf_cols: Array, bloom_cols: Array, bloom_rate: float) -> ImageTexture:
	var img := Image.create(512, 64, false, Image.FORMAT_RGBA8)
	var cs: float = 3.8
	for k: int in range(8):
		var ox: int = k * 64
		var ph: float = float(k) * 1.9 + float(seed_)
		var base_r: float = 23.5 + float(k % 3) * 1.5
		for y: int in range(64):
			for x: int in range(64):
				var p := Vector2(float(x) + 0.5, float(y) + 0.5)
				var d := p - Vector2(32.0, 33.0)
				var ang: float = atan2(d.y, d.x)
				var rr: float = base_r + 2.2 * sin(ang * 7.0 + ph) + 1.6 * cos(ang * 11.0 - ph) + _h2(x, y, seed_ + k) * 2.0
				if Vector2(d.x, d.y * 1.06).length() > rr:
					continue
				var gx: int = int(floorf(p.x / cs))
				var gy: int = int(floorf(p.y / cs))
				var f1: float = 1e9
				var f2: float = 1e9
				var best_c := Vector2i.ZERO
				var off := Vector2.ZERO
				for j: int in range(-1, 2):
					for i: int in range(-1, 2):
						var c := Vector2i(gx + i, gy + j)
						var q := (Vector2(float(c.x), float(c.y)) + Vector2(
							0.18 + 0.64 * _h2(c.x, c.y, seed_ * 7 + k),
							0.18 + 0.64 * _h2(c.y, c.x, seed_ * 11 + k)
						)) * cs
						var dd: float = p.distance_squared_to(q)
						if dd < f1:
							f2 = f1
							f1 = dd
							best_c = c
							off = p - q
						elif dd < f2:
							f2 = dd
				var edge: float = sqrt(f2) - sqrt(f1)
				var radial_f: float = Vector2(d.x, d.y * 1.06).length() / maxf(rr, 1.0)
				var hole_thr: float = 0.06 if radial_f < 0.76 else 0.24
				if edge < 0.82 and _h2(best_c.x, best_c.y, seed_ + 91 + k) < hole_thr:
					continue
				var v: float = 0.58 - (off.x + off.y) * 0.075 - (d.y / 64.0) * 0.48 + (_h2(best_c.x, best_c.y, seed_ + 31) - 0.5) * 0.26
				if edge < 0.9:
					v -= 0.24
				var is_bloom: bool = (
					bloom_rate > 0.001
					and not bloom_cols.is_empty()
					and _h2(best_c.x, best_c.y, seed_ + 211 + k) < bloom_rate * (1.25 - clampf(float(y) / 64.0, 0.0, 0.7))
				)
				img.set_pixel(ox + x, y, _ramp_col(bloom_cols if is_bloom else leaf_cols, v + (0.08 if is_bloom else 0.0)))
	return ImageTexture.create_from_image(img)


## Họ 5: Tàu lá Cau Vua / Cau Cảnh cong vút xẻ thùy lông chim sắc nét (128x48 px: u = 0 gốc tàu -> u = 1 ngọn tàu, v = 0.5 sống tàu).
static func _make_palm_frond_texture(seed_: int, cols: Array, fine_areca: bool) -> ImageTexture:
	var W: int = 128
	var H: int = 48
	var mid_y: float = 23.5
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var rachis_hi := _ramp_col(cols, 0.78)
	var rachis_lo := _ramp_col(cols, 0.45)

	# 1. Sống cuống tàu lá (rachis) thuôn từ gốc (3 px) về ngọn (1 px)
	for x: int in range(W - 3):
		var u: float = float(x) / float(W - 1)
		var half_r: int = 1 if u < 0.45 else 0
		for dy: int in range(-half_r, half_r + 1):
			var py: int = clampi(int(roundf(mid_y)) + dy, 0, H - 1)
			img.set_pixel(x, py, rachis_hi if dy <= 0 else rachis_lo)

	# 2. Các cặp lá chét (pinnae) xẻ thùy chữ V vươn chéo về phía ngọn tàu
	var step_x: int = 3 if fine_areca else 2
	var start_x: int = 8
	var end_x: int = W - 6
	var idx_p: int = 0
	for bx: int in range(start_x, end_x, step_x):
		idx_p += 1
		var u: float = float(bx - start_x) / maxf(1.0, float(end_x - start_x))
		var env: float = sin(pow(u, 0.72) * PI * 0.94)
		var max_span: float = (18.5 if fine_areca else 21.5) * env + 2.5
		var jitter: float = (_h2(bx, idx_p, seed_) - 0.5) * 2.2
		var pinna_len: int = clampi(int(roundf(max_span + jitter)), 3, 22)
		var sweep_fwd: float = 0.42 + u * 0.48

		for side: float in [-1.0, 1.0]:
			for s: int in range(1, pinna_len + 1):
				var f: float = float(s) / float(pinna_len)
				var px_f: float = float(bx) + float(s) * sweep_fwd + f * f * 1.8
				var py_f: float = mid_y + side * float(s)
				var px: int = int(roundf(px_f))
				var py: int = int(roundf(py_f))
				if px < 0 or px >= W or py < 0 or py >= H:
					continue
				var v: float = 0.24 + (1.0 - absf(f - 0.36)) * 0.42 - u * 0.10 + (_h2(px, py, seed_ + 5) - 0.5) * 0.12
				if side > 0.0:
					v -= 0.08
				img.set_pixel(px, py, _ramp_col(cols, v))
				# Bản lá chét dày 2 px ở đoạn thân giữa, vót nhọn 1 px ở đầu mút
				if not fine_areca and f > 0.10 and f < 0.78 and px + 1 < W:
					img.set_pixel(px + 1, py, _ramp_col(cols, v - 0.12))

	return ImageTexture.create_from_image(img)


# =============================================================================
# 6. THƯ VIỆN `ShaderMaterial` TÁN LÁ TĨNH (`foliage_mat(kind)`)
# =============================================================================

static func foliage_mat(kind: String) -> ShaderMaterial:
	var cache: Dictionary = _get_frame_cache()
	var fol_sh: Shader = _cached_foliage_shader(cache)
	return _cached_foliage_mat(cache, fol_sh, kind)


static func _foliage_mat_with_shader(fol_sh: Shader, kind: String) -> ShaderMaterial:
	var tex: ImageTexture = _build_foliage_atlas(kind)
	var mt := ShaderMaterial.new()
	mt.shader = fol_sh
	mt.set_shader_parameter("atlas", tex)

	var is_frond: bool = kind in ["palm_frond", "areca_frond", "zamioculcas_frond"]
	mt.set_shader_parameter("use_volume_normal", 0.0 if is_frond else 1.0)

	var translucent := Color(0.32, 0.45, 0.14)
	var rough: float = 0.74
	var spec: float = 0.22
	match kind:
		"pine_needle", "araucaria_tier", "thuja_cypress":
			translucent = Color(0.18, 0.30, 0.12)
			rough = 0.80
			spec = 0.18
		"jackfruit_glossy", "ficus_banyan", "bodhi_heart":
			translucent = Color(0.28, 0.44, 0.14)
			rough = 0.58
			spec = 0.32
		"hedge_golden":
			translucent = Color(0.46, 0.54, 0.16)
			rough = 0.68
		"bougainvillea_magenta":
			translucent = Color(0.52, 0.20, 0.38)
			rough = 0.70
		"flamboyant_flower", "pot_flower_red_yellow":
			translucent = Color(0.50, 0.26, 0.12)
			rough = 0.68
		"palm_frond", "areca_frond", "zamioculcas_frond":
			translucent = Color(0.14, 0.24, 0.08)
			rough = 0.66
			spec = 0.24

	mt.set_shader_parameter("translucent", translucent)
	mt.set_shader_parameter("rough", rough)
	mt.set_shader_parameter("spec", spec)
	mt.set_shader_parameter("tint", Color.WHITE)
	return mt


static func _build_foliage_atlas(kind: String) -> ImageTexture:
	var tex: ImageTexture = null
	match kind:
		"pine_needle", "araucaria_tier":
			tex = _make_conifer_spray_atlas(101, ["#0f2226", "#193730", "#28533b", "#417345", "#679654"], 0)
		"thuja_cypress":
			tex = _make_conifer_spray_atlas(107, ["#172e2c", "#264d43", "#3c725b", "#5d9976", "#86bd98"], 1)
		"palm_frond":
			tex = _make_palm_frond_texture(203, ["#0d201c", "#163524", "#24512e", "#397238", "#589244"], false)
		"areca_frond":
			tex = _make_palm_frond_texture(211, ["#10251e", "#1b3e29", "#2c5f34", "#46843e", "#69a84d"], true)
		"zamioculcas_frond":
			tex = _make_palm_frond_texture(223, ["#10261b", "#1c4228", "#2e6836", "#4b9146", "#72b55b"], false)
		"flamboyant_feathery":
			tex = _make_feathery_bipinnate_atlas(307, ["#152d2b", "#224d36", "#39783e", "#63a646", "#9fd05c"], [], 0.0)
		"acacia_willow":
			tex = _make_feathery_bipinnate_atlas(319, ["#172d23", "#285035", "#427846", "#6ba359", "#9cc770"], [], 0.0)
		"flamboyant_flower":
			tex = _make_feathery_bipinnate_atlas(
				313,
				["#152d2b", "#224d36", "#39783e", "#63a646", "#9fd05c"],
				["#5e161c", "#962222", "#cc3828", "#eb5c34", "#ffa048"],
				0.85
			)
		"terminalia_broad":
			tex = _make_broad_clump_atlas(401, ["#182e28", "#275133", "#437b3a", "#72a744", "#b2ce5d"], 8.8, 0.16, 1.15)
		"bodhi_heart":
			tex = _make_broad_clump_atlas(409, ["#152c26", "#234e32", "#3c793c", "#6aab46", "#aad75d"], 7.2, 0.18, 1.06)
		"jackfruit_glossy":
			tex = _make_broad_clump_atlas(419, ["#102321", "#1b3d2b", "#2d6034", "#4e863e", "#82b153"], 7.6, 0.14, 1.05)
		"ficus_banyan":
			tex = _make_broad_clump_atlas(431, ["#142a28", "#224832", "#38713a", "#639b43", "#9dc656"], 5.8, 0.17, 1.10)
		"shade_canopy_dense":
			tex = _make_broad_clump_atlas(443, ["#122528", "#1d4030", "#306436", "#548c3d", "#87b54d"], 6.2, 0.15, 1.08)
		"shade_canopy_bright":
			tex = _make_broad_clump_atlas(457, ["#162e2a", "#255036", "#3e7b3e", "#6ba847", "#a8d25c"], 6.0, 0.19, 1.08)
		"lagerstroemia_violet":
			tex = _make_trimmed_shrub_atlas(
				463,
				["#162c28", "#244c34", "#3b753c", "#649e44", "#98c456"],
				["#3b224c", "#63387d", "#8f56ab", "#ba7cd6", "#e0aee8"],
				0.30
			)
		"shrub_trimmed":
			tex = _make_trimmed_shrub_atlas(503, ["#132926", "#204731", "#367039", "#5e9c42", "#9ac755"], [], 0.0)
		"hedge_golden":
			tex = _make_trimmed_shrub_atlas(509, ["#244225", "#3f6e2d", "#6da137", "#a4cc46", "#daf068"], [], 0.0)
		"groundcover_green":
			tex = _make_trimmed_shrub_atlas(521, ["#152c27", "#244e33", "#3d793c", "#68a546", "#a2ce5c"], [], 0.0)
		"arachis_peanut_yellow":
			tex = _make_trimmed_shrub_atlas(
				529,
				["#163025", "#275434", "#428040", "#6dad4c"],
				["#8c6212", "#c4921c", "#ebb928", "#ffe04a", "#fff38a"],
				0.18
			)
		"bougainvillea_magenta":
			tex = _make_trimmed_shrub_atlas(
				601,
				["#162b25", "#244a31", "#3a7039", "#5f9642"],
				["#4c143b", "#821f5d", "#ba3082", "#e854a9", "#ff8ad0"],
				0.58
			)
		"pot_foliage_variegated":
			tex = _make_trimmed_shrub_atlas(
				613,
				["#173028", "#285435", "#447e3e", "#74ab49"],
				["#5e3824", "#96582e", "#c9863b", "#e8be58", "#f6e388"],
				0.42
			)
		"pot_flower_red_yellow":
			tex = _make_trimmed_shrub_atlas(
				619,
				["#152d26", "#244f33", "#3b783c", "#64a145"],
				["#6e181e", "#ab2624", "#de442c", "#f28c30", "#fae056"],
				0.38
			)
		_:
			tex = _make_broad_clump_atlas(443, ["#122528", "#1d4030", "#306436", "#548c3d", "#87b54d"], 6.2, 0.16, 1.08)

	return tex


# =============================================================================
# 7. HELPER HÌNH HỌC 3D CÂY CỐI & ĐẠO CỤ (100% TĨNH, KÍN ĐÁY `bottom = true`)
# =============================================================================

static func _initial_perp(tangent: Vector3) -> Vector3:
	var ref := Vector3.FORWARD if absf(tangent.dot(Vector3.FORWARD)) < 0.88 else Vector3.RIGHT
	return tangent.cross(ref).normalized()


## Dựng chuỗi thân/cành/rễ/ống uốn cong nhiều đốt (`points: Array`, `radii: Array`) không bị xoắn khung (parallel-transport frame),
## tự động hàn kín mặt đáy (`cap_start`) và đầu ngọn (`cap_end`).
static func add_branch_chain(
	b: Variant,
	mat_key: String,
	points: Array,
	radii: Array,
	sides: int = 8,
	lo: Color = Color(0.66, 0.63, 0.68),
	hi: Color = Color.WHITE,
	cap_start: bool = true,
	cap_end: bool = true
) -> void:
	var n_pts: int = mini(points.size(), radii.size())
	if n_pts < 2 or sides < 3:
		return

	var clean_pts: Array[Vector3] = []
	var clean_rad: Array[float] = []
	for i: int in range(n_pts):
		var p_cur: Vector3 = points[i]
		var r_cur: float = maxf(0.003, float(radii[i]))
		if clean_pts.is_empty() or clean_pts[clean_pts.size() - 1].distance_squared_to(p_cur) > 1e-8:
			clean_pts.append(p_cur)
			clean_rad.append(r_cur)

	var m: int = clean_pts.size()
	if m < 2:
		return

	var tangents: Array[Vector3] = []
	tangents.resize(m)
	for i: int in range(m):
		if i == 0:
			tangents[i] = (clean_pts[1] - clean_pts[0]).normalized()
		elif i == m - 1:
			tangents[i] = (clean_pts[m - 1] - clean_pts[m - 2]).normalized()
		else:
			var t_prev: Vector3 = (clean_pts[i] - clean_pts[i - 1]).normalized()
			var t_next: Vector3 = (clean_pts[i + 1] - clean_pts[i]).normalized()
			var t_sum: Vector3 = t_prev + t_next
			tangents[i] = t_sum.normalized() if t_sum.length_squared() > 1e-6 else t_prev

	var ground_locked_start: bool = cap_start and absf(clean_pts[0].y) <= 0.003 and tangents[0].y > 0.25
	var normals_x: Array[Vector3] = []
	var normals_z: Array[Vector3] = []
	normals_x.resize(m)
	normals_z.resize(m)
	if ground_locked_start:
		normals_x[0] = Vector3.RIGHT
		normals_z[0] = Vector3.FORWARD
	else:
		normals_x[0] = _initial_perp(tangents[0])
		normals_z[0] = tangents[0].cross(normals_x[0]).normalized()

	for i: int in range(1, m):
		var prev_x: Vector3 = normals_x[i - 1]
		var cur_t: Vector3 = tangents[i]
		var proj_x: Vector3 = prev_x - cur_t * prev_x.dot(cur_t)
		if proj_x.length_squared() < 1e-6:
			proj_x = _initial_perp(cur_t)
		else:
			proj_x = proj_x.normalized()
		normals_x[i] = proj_x
		normals_z[i] = cur_t.cross(proj_x).normalized()

	var rings: Array = []
	var ring_nrms: Array = []
	for i: int in range(m):
		var ring_p: Array[Vector3] = []
		var ring_n: Array[Vector3] = []
		ring_p.resize(sides)
		ring_n.resize(sides)
		var c_pt: Vector3 = clean_pts[i]
		var rad: float = clean_rad[i]
		var ax: Vector3 = normals_x[i]
		var az: Vector3 = normals_z[i]
		for s: int in range(sides):
			var ang: float = TAU * float(s) / float(sides)
			var out_dir: Vector3 = (ax * cos(ang) + az * sin(ang)).normalized()
			var v_pt: Vector3 = c_pt + out_dir * rad
			if clean_pts[0].y >= -0.0005 and v_pt.y < 0.0:
				v_pt.y = 0.0
			ring_p[s] = v_pt
			ring_n[s] = out_dir
		rings.append(ring_p)
		ring_nrms.append(ring_n)

	for i: int in range(m - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var n0: Array = ring_nrms[i]
		var n1: Array = ring_nrms[i + 1]
		var c0: Color = lo.lerp(hi, float(i) / float(maxi(1, m - 1)))
		var c1: Color = lo.lerp(hi, float(i + 1) / float(maxi(1, m - 1)))
		for s: int in range(sides):
			var s_next: int = (s + 1) % sides
			var p00: Vector3 = r0[s]
			var p10: Vector3 = r0[s_next]
			var p11: Vector3 = r1[s_next]
			var p01: Vector3 = r1[s]
			var nm00: Vector3 = n0[s]
			var nm10: Vector3 = n0[s_next]
			var nm11: Vector3 = n1[s_next]
			var nm01: Vector3 = n1[s]
			b.tri(mat_key, [p00, p10, p11], [nm00, nm10, nm11], Builder.NO_UV, [c0, c0, c1])
			b.tri(mat_key, [p00, p11, p01], [nm00, nm11, nm01], Builder.NO_UV, [c0, c1, c1])

	if cap_start:
		var start_ring: Array = rings[0]
		var start_c: Vector3 = clean_pts[0]
		var start_n: Vector3 = Vector3.DOWN if ground_locked_start else (-tangents[0])
		for s: int in range(sides):
			var s_next: int = (s + 1) % sides
			var ps0: Vector3 = start_ring[s]
			var ps1: Vector3 = start_ring[s_next]
			b.tri(mat_key, [start_c, ps1, ps0], [start_n, start_n, start_n], Builder.NO_UV, [lo, lo, lo])

	if cap_end:
		var end_ring: Array = rings[m - 1]
		var end_c: Vector3 = clean_pts[m - 1]
		var end_n: Vector3 = tangents[m - 1]
		for s: int in range(sides):
			var s_next: int = (s + 1) % sides
			var pe0: Vector3 = end_ring[s]
			var pe1: Vector3 = end_ring[s_next]
			b.tri(mat_key, [end_c, pe0, pe1], [end_n, end_n, end_n], Builder.NO_UV, [hi, hi, hi])


## Dựng bộ rễ bạnh nổi bò lan trên mặt đất (`y = base.y`, thường `y = 0.0`) có mặt đáy tiếp đất kín hoàn toàn (`bottom = true`).
static func add_buttress_roots(
	b: Variant,
	mat_key: String,
	base: Vector3,
	trunk_r: float,
	root_count: int,
	spread_r: float,
	flare_h: float,
	rng: RandomNumberGenerator,
	lo: Color = Color(0.58, 0.55, 0.60),
	hi: Color = Color(0.90, 0.88, 0.90)
) -> void:
	if root_count <= 0:
		return
	var segs: int = 5
	for i: int in range(root_count):
		var base_ang: float = TAU * float(i) / float(root_count) + rng.randf_range(-0.22, 0.22)
		var r_len: float = spread_r * rng.randf_range(0.76, 1.18)
		var r_h: float = flare_h * rng.randf_range(0.78, 1.15)
		var bend: float = rng.randf_range(-0.28, 0.28)

		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		var prev_top := Vector3.ZERO
		for s: int in range(segs + 1):
			var t: float = float(s) / float(segs)
			var ang: float = base_ang + bend * t * t
			var dir2 := Vector2(cos(ang), sin(ang))
			var perp2 := Vector2(-dir2.y, dir2.x)
			var dist: float = lerpf(trunk_r * 0.55, trunk_r + r_len, t)
			var half_w: float = lerpf(trunk_r * 0.34, 0.018, pow(t, 0.78))
			var crest_y: float = base.y + r_h * pow(1.0 - t, 1.85) + (1.0 - t) * 0.035

			var cur_l := Vector3(base.x + dir2.x * dist - perp2.x * half_w, base.y, base.z + dir2.y * dist - perp2.y * half_w)
			var cur_r := Vector3(base.x + dir2.x * dist + perp2.x * half_w, base.y, base.z + dir2.y * dist + perp2.y * half_w)
			var cur_top := Vector3(base.x + dir2.x * dist, crest_y, base.z + dir2.y * dist)

			if s > 0:
				var c_seg: Color = lo.lerp(hi, 0.35 + 0.45 * (1.0 - t))
				# Sườn trái, sườn phải và mặt đáy kín phẳng tại y = base.y (bottom = true)
				var n_left: Vector3 = (cur_top - prev_top).cross(prev_l - prev_top).normalized()
				if n_left.dot(Vector3(-perp2.x, 0.45, -perp2.y)) < 0.0:
					n_left = -n_left
				var n_right: Vector3 = (prev_r - prev_top).cross(cur_top - prev_top).normalized()
				if n_right.dot(Vector3(perp2.x, 0.45, perp2.y)) < 0.0:
					n_right = -n_right
				b.quad(mat_key, prev_l, cur_l, cur_top, prev_top, n_left, lo, c_seg)
				b.quad(mat_key, prev_r, prev_top, cur_top, cur_r, n_right, lo, c_seg)
				b.quad(mat_key, prev_l, prev_r, cur_r, cur_l, Vector3.DOWN, lo, lo)
				if s == segs:
					var n_tip := Vector3(dir2.x, 0.25, dir2.y).normalized()
					b.tri(mat_key, [cur_l, cur_r, cur_top], [n_tip, n_tip, n_tip], Builder.NO_UV, [lo, lo, c_seg])

			prev_l = cur_l
			prev_r = cur_r
			prev_top = cur_top


## Dựng hệ thân bện đa rễ và rễ phụ buông thẳng chạm đất (`y = base.y`) cho cây Sanh / Đa / Bồ Đề (`IMG_5309`, `IMG_5317`).
static func add_braided_aerial_roots(
	b: Variant,
	mat_key: String,
	base: Vector3,
	height: float,
	r_bottom: float,
	r_top: float,
	strand_count: int,
	rng: RandomNumberGenerator,
	lo: Color = Color(0.62, 0.58, 0.64),
	hi: Color = Color(0.95, 0.94, 0.92)
) -> void:
	var segs: int = 6
	for i: int in range(strand_count):
		var a0: float = TAU * float(i) / float(maxi(1, strand_count)) + rng.randf_range(-0.2, 0.2)
		var twist: float = rng.randf_range(-0.75, 0.75)
		var pts: Array = []
		var rads: Array = []
		for s: int in range(segs + 1):
			var t: float = float(s) / float(segs)
			var ang: float = a0 + twist * t
			var ring_r: float = lerpf(r_bottom, r_top, t) * rng.randf_range(0.72, 1.05)
			var wob: float = sin(t * PI * 2.0 + float(i)) * 0.04 * r_bottom
			pts.append(base + Vector3(cos(ang) * (ring_r + wob), height * t, sin(ang) * (ring_r + wob)))
			rads.append(lerpf(r_bottom * 0.34, r_top * 0.28, t))
		add_branch_chain(b, mat_key, pts, rads, 6, lo, hi, true, true)


## Đám mây cụm lá 3D đa mặt phẳng (3-Axis Crossed-Cards + Shelf Card) có pháp tuyến vồng cầu (`normal`) hướng ra ngoài tâm tán:
## Xoay 360° mọi góc yaw/pitch trên Web Inspector đều tròn đầy, pixel luôn thẳng đứng, nhận sáng khối 3D ấm áp mà không lộ cạnh giấy!
static func add_foliage_cloud(
	b: Variant,
	foliage_key: String,
	center: Vector3,
	radii: Vector3,
	cluster_count: int,
	card_size: float,
	rng: RandomNumberGenerator,
	core_fill: float = 0.48
) -> void:
	if cluster_count <= 0 or card_size <= 0.05:
		return
	var safe_r := Vector3(maxf(0.12, radii.x), maxf(0.12, radii.y), maxf(0.12, radii.z))
	var inv_r2 := Vector3(1.0 / (safe_r.x * safe_r.x), 1.0 / (safe_r.y * safe_r.y), 1.0 / (safe_r.z * safe_r.z))

	for i: int in range(cluster_count):
		# Phân bố Fibonacci + jitter giúp các cụm lá rải đều 360° không bị bết cục hay trống hốc
		var fi: float = (float(i) + 0.5) / float(cluster_count)
		var phi: float = acos(clampf(1.0 - 2.0 * fi, -0.98, 0.98))
		var theta: float = float(i) * 2.39996323 + rng.randf_range(-0.28, 0.28)
		var dir := Vector3(sin(phi) * cos(theta), cos(phi) * 0.92 + 0.08, sin(phi) * sin(theta))
		dir += Vector3(rng.randf_range(-0.24, 0.24), rng.randf_range(-0.20, 0.22), rng.randf_range(-0.24, 0.24))
		if dir.length_squared() < 1e-5:
			dir = Vector3.UP
		else:
			dir = dir.normalized()

		var shell_t: float = lerpf(core_fill, 1.0, pow(rng.randf(), 0.45))
		var pos: Vector3 = center + Vector3(dir.x * safe_r.x, dir.y * safe_r.y, dir.z * safe_r.z) * shell_t

		var kd: float = dir.dot(LEAF_KEY_DIR)
		var mass_val: float = 1.08 if kd > 0.36 else (0.93 if kd > -0.18 else 0.74)
		var base_yaw: float = rng.randf() * TAU

		# Cặp 2 tấm đứng vuông góc 90° (trục ngang luôn song song mặt đất để hạt pixel không xoay chéo)
		# + 1 tấm nghiêng vòm (pitch ~38°) khoá kín góc nhìn từ trên xuống và từ gầm thấp ngước lên!
		var planes: Array = [
			Vector2(base_yaw, deg_to_rad(12.0 + rng.randf_range(-6.0, 8.0))),
			Vector2(base_yaw + PI * 0.5, deg_to_rad(14.0 + rng.randf_range(-6.0, 8.0))),
			Vector2(base_yaw + PI * 0.25, deg_to_rad(42.0 + rng.randf_range(-8.0, 10.0))),
		]

		for p_idx: int in range(planes.size()):
			var yp: Vector2 = planes[p_idx]
			var yaw: float = yp.x
			var pitch: float = yp.y
			var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
			var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
			var up_ax: Vector3 = fwd.cross(right_ax).normalized()
			var bas := Basis(right_ax, up_ax, fwd)

			var hs: float = card_size * (0.46 if p_idx == 2 else 0.50)
			var cell: int = rng.randi_range(0, 7)
			var u0: float = float(cell) / 8.0
			var u1: float = float(cell + 1) / 8.0
			var flip_u: bool = rng.randf() < 0.5
			var ua: float = u1 if flip_u else u0
			var ub: float = u0 if flip_u else u1

			var corners: Array[Vector3] = [
				Vector3(-hs, -hs, 0.0),
				Vector3(hs, -hs, 0.0),
				Vector3(hs, hs, 0.0),
				Vector3(-hs, hs, 0.0),
			]
			var uvs: Array[Vector2] = [
				Vector2(ua, 1.0),
				Vector2(ub, 1.0),
				Vector2(ub, 0.0),
				Vector2(ua, 0.0),
			]

			var pts: Array[Vector3] = []
			var nrms: Array[Vector3] = []
			var cols: Array[Color] = []
			for k: int in range(4):
				var q: Vector3 = pos + bas * corners[k]
				if q.y < 0.002:
					q.y = 0.002
				pts.append(q)
				var rel: Vector3 = q - center
				var sph_n := Vector3(rel.x * inv_r2.x, rel.y * inv_r2.y, rel.z * inv_r2.z)
				if sph_n.length_squared() < 1e-6:
					sph_n = Vector3.UP
				else:
					sph_n = sph_n.normalized()
				var final_n: Vector3 = (sph_n * 0.90 + fwd * 0.10).normalized()
				nrms.append(final_n)
				var ao: float = clampf((0.52 + 0.48 * shell_t + sph_n.y * 0.16) * mass_val, 0.36, 1.10)
				cols.append(Color(ao, ao, ao))

			b.tri(foliage_key, [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
			b.tri(foliage_key, [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


## Dựng khối bụi cây cắt tỉa (`shape_kind` = `"dome"` | `"sphere"` | `"box"` | `"cone"`) giữ form kỷ hà sắc gọn kèm rìa lá pixel tự nhiên.
static func add_trimmed_bush_mass(
	b: Variant,
	foliage_key: String,
	center: Vector3,
	half_extents: Vector3,
	shape_kind: String,
	shell_clusters: int,
	card_size: float,
	rng: RandomNumberGenerator
) -> void:
	if shell_clusters <= 0:
		return
	var hx: float = maxf(0.10, half_extents.x)
	var hy: float = maxf(0.10, half_extents.y)
	var hz: float = maxf(0.10, half_extents.z)

	for i: int in range(shell_clusters):
		var fi: float = (float(i) + 0.5) / float(shell_clusters)
		var theta: float = float(i) * 2.39996323 + rng.randf_range(-0.22, 0.22)
		var pos := Vector3.ZERO
		var out_n := Vector3.UP

		match shape_kind:
			"box":
				# Rải đều trên 5 mặt (trước, sau, trái, phải, đỉnh) của luống cây cắt vuông
				var face_pick: int = i % 5
				var u: float = rng.randf_range(-0.88, 0.88)
				var v: float = rng.randf_range(-0.82, 0.88)
				var depth_t: float = rng.randf_range(0.76, 1.0)
				if face_pick == 0:
					pos = center + Vector3(u * hx, (v * 0.5 + 0.5) * hy * 2.0 - hy, hz * depth_t)
					out_n = Vector3(u * 0.25, 0.35, 1.0).normalized()
				elif face_pick == 1:
					pos = center + Vector3(u * hx, (v * 0.5 + 0.5) * hy * 2.0 - hy, -hz * depth_t)
					out_n = Vector3(u * 0.25, 0.35, -1.0).normalized()
				elif face_pick == 2:
					pos = center + Vector3(hx * depth_t, (v * 0.5 + 0.5) * hy * 2.0 - hy, u * hz)
					out_n = Vector3(1.0, 0.35, u * 0.25).normalized()
				elif face_pick == 3:
					pos = center + Vector3(-hx * depth_t, (v * 0.5 + 0.5) * hy * 2.0 - hy, u * hz)
					out_n = Vector3(-1.0, 0.35, u * 0.25).normalized()
				else:
					pos = center + Vector3(u * hx * 0.92, hy * depth_t, v * hz * 0.92)
					out_n = Vector3(u * 0.25, 1.0, v * 0.25).normalized()
			"cone":
				# Hình chóp bầu Trắc Bách Diệp (Thuja): phình ở 1/3 dưới và thuôn nhọn lên đỉnh
				var h_t: float = pow(fi, 0.78)
				var profile_r: float = sin(clampf(h_t * 0.88 + 0.12, 0.0, 1.0) * PI) * 1.08
				if h_t < 0.28:
					profile_r = lerpf(0.45, 1.0, h_t / 0.28)
				else:
					profile_r = pow(1.0 - (h_t - 0.28) / 0.72, 0.76)
				var shell: float = rng.randf_range(0.68, 1.0)
				pos = center + Vector3(
					cos(theta) * hx * profile_r * shell,
					(h_t * 2.0 - 1.0) * hy,
					sin(theta) * hz * profile_r * shell
				)
				out_n = Vector3(cos(theta), 0.42 + h_t * 0.45, sin(theta)).normalized()
			"dome":
				# Vòm bán cầu cắt tỉa tròn sát đất (IMG_5326)
				var phi_d: float = acos(clampf(1.0 - fi * 1.15, -0.20, 0.99))
				var shell_d: float = rng.randf_range(0.66, 1.0)
				var dir_d := Vector3(sin(phi_d) * cos(theta), maxf(-0.18, cos(phi_d)), sin(phi_d) * sin(theta)).normalized()
				pos = center + Vector3(dir_d.x * hx, dir_d.y * hy, dir_d.z * hz) * shell_d
				out_n = Vector3(dir_d.x, maxf(0.15, dir_d.y), dir_d.z).normalized()
			_:
				var phi_s: float = acos(clampf(1.0 - 2.0 * fi, -0.96, 0.98))
				var shell_s: float = rng.randf_range(0.65, 1.0)
				var dir_s := Vector3(sin(phi_s) * cos(theta), cos(phi_s), sin(phi_s) * sin(theta)).normalized()
				pos = center + Vector3(dir_s.x * hx, dir_s.y * hy, dir_s.z * hz) * shell_s
				out_n = dir_s

		var kd: float = out_n.dot(LEAF_KEY_DIR)
		var mass_v: float = 1.06 if kd > 0.32 else (0.92 if kd > -0.20 else 0.75)
		var base_yaw: float = rng.randf() * TAU

		for p_idx: int in range(2):
			var yaw: float = base_yaw + float(p_idx) * PI * 0.5
			var pitch: float = deg_to_rad(18.0 if p_idx == 0 else 36.0)
			var fwd: Vector3 = (Basis(Vector3.UP, yaw) * Vector3(0.0, sin(pitch), cos(pitch))).normalized()
			var right_ax: Vector3 = Vector3.UP.cross(fwd).normalized()
			var up_ax: Vector3 = fwd.cross(right_ax).normalized()
			var bas := Basis(right_ax, up_ax, fwd)

			var hs: float = card_size * 0.5
			var cell: int = rng.randi_range(0, 7)
			var u0: float = float(cell) / 8.0
			var u1: float = float(cell + 1) / 8.0
			var corners: Array[Vector3] = [
				Vector3(-hs, -hs, 0.0), Vector3(hs, -hs, 0.0),
				Vector3(hs, hs, 0.0), Vector3(-hs, hs, 0.0),
			]
			var uvs: Array[Vector2] = [
				Vector2(u0, 1.0), Vector2(u1, 1.0),
				Vector2(u1, 0.0), Vector2(u0, 0.0),
			]
			var pts: Array[Vector3] = []
			var nrms: Array[Vector3] = []
			var cols: Array[Color] = []
			for k: int in range(4):
				var q: Vector3 = pos + bas * corners[k]
				if q.y < 0.002:
					q.y = 0.002
				pts.append(q)
				var rel_q: Vector3 = q - center
				var rq_n: Vector3 = rel_q.normalized() if rel_q.length_squared() > 1e-6 else out_n
				var vn: Vector3 = (out_n * 0.88 + rq_n * 0.12).normalized()
				nrms.append(vn)
				var ao: float = clampf((0.68 + 0.24 * vn.y) * mass_v, 0.42, 1.08)
				cols.append(Color(ao, ao, ao))
			b.tri(foliage_key, [pts[0], pts[1], pts[2]], [nrms[0], nrms[1], nrms[2]], [uvs[0], uvs[1], uvs[2]], [cols[0], cols[1], cols[2]])
			b.tri(foliage_key, [pts[0], pts[2], pts[3]], [nrms[0], nrms[2], nrms[3]], [uvs[0], uvs[2], uvs[3]], [cols[0], cols[2], cols[3]])


## Dựng 1 tàu lá cau 3D uốn vòm cong rủ theo trọng lực & gấp nếp chữ V dọc sống tàu (`v_fold_deg`) để nhìn 360° có khối dày thật.
static func add_palm_frond(
	b: Variant,
	frond_key: String,
	origin: Vector3,
	yaw_rad: float,
	frond_len: float,
	frond_width: float,
	rise: float,
	droop: float,
	v_fold_deg: float = 22.0,
	roll_deg: float = 0.0,
	segs: int = 6
) -> void:
	var n_seg: int = maxi(3, segs)
	var dir_xz := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad)).normalized()
	var side_xz := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad)).normalized()
	var fold_rad: float = deg_to_rad(v_fold_deg)
	var roll_rad: float = deg_to_rad(roll_deg)

	var spine_pts: Array[Vector3] = []
	var left_pts: Array[Vector3] = []
	var right_pts: Array[Vector3] = []
	var left_nrms: Array[Vector3] = []
	var right_nrms: Array[Vector3] = []
	var vcols: Array[Color] = []
	var u_coords: Array[float] = []

	for i: int in range(n_seg + 1):
		var t: float = float(i) / float(n_seg)
		var r_horiz: float = frond_len * (t - 0.10 * pow(t, 2.4))
		var y_off: float = rise * sin(t * PI * 0.58) - droop * pow(t, 2.05)
		var sp: Vector3 = origin + dir_xz * r_horiz + Vector3(0.0, y_off, 0.0)

		var t_next: float = minf(1.0, t + 0.05)
		var t_prev: float = maxf(0.0, t - 0.05)
		var sp_next: Vector3 = origin + dir_xz * (frond_len * (t_next - 0.10 * pow(t_next, 2.4))) + Vector3(0.0, rise * sin(t_next * PI * 0.58) - droop * pow(t_next, 2.05), 0.0)
		var sp_prev: Vector3 = origin + dir_xz * (frond_len * (t_prev - 0.10 * pow(t_prev, 2.4))) + Vector3(0.0, rise * sin(t_prev * PI * 0.58) - droop * pow(t_prev, 2.05), 0.0)
		var tang: Vector3 = (sp_next - sp_prev).normalized()

		var local_side: Vector3 = side_xz.rotated(tang, roll_rad * (0.3 + 0.7 * t)).normalized()
		var local_up: Vector3 = tang.cross(local_side).normalized()
		if local_up.y < 0.0:
			local_up = -local_up

		var width_env: float = sin(pow(clampf(t, 0.02, 0.99), 0.65) * PI * 0.94)
		var hw: float = maxf(0.03, frond_width * 0.5 * (0.18 + 0.88 * width_env))
		var cur_fold: float = fold_rad * (1.0 - 0.35 * t)

		var wing_l_dir: Vector3 = (-local_side * cos(cur_fold) - local_up * sin(cur_fold)).normalized()
		var wing_r_dir: Vector3 = (local_side * cos(cur_fold) - local_up * sin(cur_fold)).normalized()

		var nl: Vector3 = (local_up * cos(cur_fold) - local_side * sin(cur_fold)).normalized()
		var nr: Vector3 = (local_up * cos(cur_fold) + local_side * sin(cur_fold)).normalized()

		spine_pts.append(sp)
		left_pts.append(sp + wing_l_dir * hw)
		right_pts.append(sp + wing_r_dir * hw)
		left_nrms.append(nl)
		right_nrms.append(nr)
		var ao: float = clampf(0.50 + 0.36 * sin(t * PI * 0.72 + 0.20), 0.44, 0.88)
		vcols.append(Color(ao, ao, ao))
		u_coords.append(t)

	for i: int in range(n_seg):
		var u0: float = u_coords[i]
		var u1: float = u_coords[i + 1]
		var c0: Color = vcols[i]
		var c1: Color = vcols[i + 1]

		# Nửa lá bên trái (v: 0.5 -> 0.0)
		b.tri(
			frond_key,
			[spine_pts[i], left_pts[i], left_pts[i + 1]],
			[left_nrms[i], left_nrms[i], left_nrms[i + 1]],
			[Vector2(u0, 0.5), Vector2(u0, 0.0), Vector2(u1, 0.0)],
			[c0, c0, c1]
		)
		b.tri(
			frond_key,
			[spine_pts[i], left_pts[i + 1], spine_pts[i + 1]],
			[left_nrms[i], left_nrms[i + 1], left_nrms[i + 1]],
			[Vector2(u0, 0.5), Vector2(u1, 0.0), Vector2(u1, 0.5)],
			[c0, c1, c1]
		)

		# Nửa lá bên phải (v: 0.5 -> 1.0)
		b.tri(
			frond_key,
			[spine_pts[i], right_pts[i + 1], right_pts[i]],
			[right_nrms[i], right_nrms[i + 1], right_nrms[i]],
			[Vector2(u0, 0.5), Vector2(u1, 1.0), Vector2(u0, 1.0)],
			[c0, c1, c0]
		)
		b.tri(
			frond_key,
			[spine_pts[i], spine_pts[i + 1], right_pts[i + 1]],
			[right_nrms[i], right_nrms[i + 1], right_nrms[i + 1]],
			[Vector2(u0, 0.5), Vector2(u1, 0.5), Vector2(u1, 1.0)],
			[c0, c1, c1]
		)


## Dựng chùm tàu lá cau đối xứng toả tròn 360° nhiều tầng (`tiers = 2..3`) từ đỉnh cổ bẹ lá `origin`.
static func add_frond_crown(
	b: Variant,
	frond_key: String,
	origin: Vector3,
	frond_count: int,
	frond_len: float,
	frond_width: float,
	rise: float,
	droop: float,
	rng: RandomNumberGenerator,
	tiers: int = 3,
	v_fold_deg: float = 22.0
) -> void:
	if frond_count <= 0:
		return
	var n_tiers: int = clampi(tiers, 1, 4)
	var base_yaw0: float = rng.randf() * TAU

	for idx: int in range(frond_count):
		var tier_i: int = idx % n_tiers
		var tier_f: float = float(tier_i) / float(maxi(1, n_tiers - 1)) if n_tiers > 1 else 0.5
		# Xoay lệch góc vàng giữa các tầng để tàu trên luôn xen kẽ vào khe của tàu dưới
		var ring_slot: float = float(idx) / float(frond_count)
		var yaw: float = base_yaw0 + ring_slot * TAU + float(tier_i) * 0.34 + rng.randf_range(-0.10, 0.10)
		var t_len: float = frond_len * lerpf(1.04, 0.82, tier_f) * rng.randf_range(0.94, 1.06)
		var t_wid: float = frond_width * lerpf(1.02, 0.88, tier_f)
		var t_rise: float = rise * lerpf(0.76, 1.45, tier_f)
		var t_droop: float = droop * lerpf(1.22, 0.52, tier_f)
		var t_orig: Vector3 = origin + Vector3(0.0, tier_f * 0.14, 0.0)
		var roll: float = rng.randf_range(-11.0, 11.0)
		add_palm_frond(b, frond_key, t_orig, yaw, t_len, t_wid, t_rise, t_droop, v_fold_deg, roll, 6)


## Dựng 1 vòng tầng cành ngang Thông/Tùng Bách Tán (`Araucaria`, `IMG_5335`): `branch_count` cành ngang hơi cong chếch đầu ngọn + các chổi lá kim 3D.
static func add_conifer_whorl(
	b: Variant,
	branch_mat: String,
	foliage_key: String,
	center: Vector3,
	tier_radius: float,
	branch_count: int,
	upsweep_height: float,
	branch_r: float,
	pad_size: float,
	rng: RandomNumberGenerator
) -> void:
	if branch_count <= 0 or tier_radius <= 0.08:
		return
	var yaw0: float = rng.randf() * TAU
	for i: int in range(branch_count):
		var yaw: float = yaw0 + TAU * float(i) / float(branch_count) + rng.randf_range(-0.14, 0.14)
		var dir_xz := Vector3(sin(yaw), 0.0, cos(yaw)).normalized()
		var side_xz := Vector3(cos(yaw), 0.0, -sin(yaw)).normalized()
		var b_len: float = tier_radius * rng.randf_range(0.92, 1.08)

		var pts: Array = [
			center,
			center + dir_xz * (b_len * 0.38) + Vector3(0.0, -upsweep_height * 0.15, 0.0),
			center + dir_xz * (b_len * 0.74) + Vector3(0.0, upsweep_height * 0.32, 0.0),
			center + dir_xz * b_len + Vector3(0.0, upsweep_height, 0.0),
		]
		var rads: Array = [branch_r, branch_r * 0.74, branch_r * 0.48, maxf(0.008, branch_r * 0.24)]
		add_branch_chain(b, branch_mat, pts, rads, 6, Color(0.62, 0.58, 0.62), Color(0.92, 0.90, 0.90), false, true)

		# Gắn các tấm chổi lá kim dọc cành (vừa có mặt nghiêng sườn chữ V vừa có tấm chắn ngang để nhìn mọi hướng đều dày)
		var pads: int = maxi(2, int(roundf(b_len / maxf(0.28, pad_size * 0.52))))
		for p_i: int in range(pads):
			var ft: float = (float(p_i) + 0.45) / float(pads)
			var p_pos: Vector3 = center + dir_xz * (b_len * ft) + Vector3(0.0, upsweep_height * pow(ft, 1.65) + 0.04, 0.0)
			var local_s: float = pad_size * lerpf(1.05, 0.72, ft)
			var hs: float = local_s * 0.5
			var out_n: Vector3 = (dir_xz * 0.42 + Vector3.UP * 0.90).normalized()
			var ao_base: float = clampf(0.66 + 0.34 * ft, 0.55, 1.05)

			# Tấm 1: chạy dọc theo trục cành (nhìn rõ từ hai bên sườn cây)
			# Tấm 2: cắt ngang đầu cành (nhìn rõ khi nhìn thẳng dọc vào trục cành)
			for mode_c: int in range(2):
				var ax_r: Vector3 = dir_xz if mode_c == 0 else side_xz
				var ax_u: Vector3 = (Vector3.UP * 0.90 + (side_xz if mode_c == 0 else dir_xz) * 0.25).normalized()
				ax_r = (ax_r - ax_u * ax_r.dot(ax_u)).normalized()
				var cell: int = rng.randi_range(0, 7)
				var u0: float = float(cell) / 8.0
				var u1: float = float(cell + 1) / 8.0
				var p0: Vector3 = p_pos - ax_r * hs - ax_u * (hs * 0.55)
				var p1: Vector3 = p_pos + ax_r * hs - ax_u * (hs * 0.55)
				var p2: Vector3 = p_pos + ax_r * hs + ax_u * (hs * 0.85)
				var p3: Vector3 = p_pos - ax_r * hs + ax_u * (hs * 0.85)
				var c_lo := Color(ao_base * 0.78, ao_base * 0.78, ao_base * 0.78)
				var c_hi := Color(ao_base * 1.04, ao_base * 1.04, ao_base * 1.04)
				var n_hi: Vector3 = (out_n + ax_u * 0.25).normalized()
				b.tri(foliage_key, [p0, p1, p2], [out_n, out_n, n_hi], [Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0)], [c_lo, c_lo, c_hi])
				b.tri(foliage_key, [p0, p2, p3], [out_n, n_hi, n_hi], [Vector2(u0, 1.0), Vector2(u1, 0.0), Vector2(u0, 0.0)], [c_lo, c_hi, c_hi])


## Dựng búp ngọn tháp nhọn trên đỉnh Thông/Tùng Bách Tán (`Araucaria` apical spire, `IMG_5335`) để ngọn thông vuốt nhọn sắc sảo thay vì cụt phẳng.
static func add_conifer_apex(
	b: Variant,
	foliage_key: String,
	apex_base: Vector3,
	height: float,
	base_radius: float,
	rng: RandomNumberGenerator
) -> void:
	var h: float = maxf(0.18, height)
	var r: float = maxf(0.12, base_radius)
	var planes_n: int = 3
	var yaw0: float = rng.randf() * TAU
	for i: int in range(planes_n):
		var yaw: float = yaw0 + PI * float(i) / float(planes_n)
		var right_ax := Vector3(cos(yaw), 0.0, -sin(yaw)).normalized()
		var cell: int = rng.randi_range(0, 7)
		var u0: float = float(cell) / 8.0
		var u1: float = float(cell + 1) / 8.0
		var p_bl: Vector3 = apex_base - right_ax * r
		var p_br: Vector3 = apex_base + right_ax * r
		var p_tr: Vector3 = apex_base + right_ax * (r * 0.28) + Vector3(0.0, h, 0.0)
		var p_tl: Vector3 = apex_base - right_ax * (r * 0.28) + Vector3(0.0, h, 0.0)
		var n_bl: Vector3 = (-right_ax * 0.75 + Vector3.UP * 0.65).normalized()
		var n_br: Vector3 = (right_ax * 0.75 + Vector3.UP * 0.65).normalized()
		var n_top := Vector3.UP
		var c_lo := Color(0.68, 0.68, 0.68)
		var c_hi := Color(0.98, 0.98, 0.98)
		b.tri(foliage_key, [p_bl, p_br, p_tr], [n_bl, n_br, n_top], [Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0)], [c_lo, c_lo, c_hi])
		b.tri(foliage_key, [p_bl, p_tr, p_tl], [n_bl, n_top, n_top], [Vector2(u0, 1.0), Vector2(u1, 0.0), Vector2(u0, 0.0)], [c_lo, c_hi, c_hi])


## Quét tròn xoay 360° quanh trục Y từ biên dạng `profile_ry: Array` (`[Vector2(r, y), ...]`), luôn hỗ trợ nắp đáy kín (`cap_bottom = true`).
static func add_revolved_profile(
	b: Variant,
	mat_key: String,
	origin: Vector3,
	profile_ry: Array,
	sides: int = 16,
	cap_bottom: bool = true,
	cap_top: bool = true,
	lo: Color = Color(0.74, 0.72, 0.78),
	hi: Color = Color.WHITE
) -> void:
	var n_prof: int = profile_ry.size()
	if n_prof < 2 or sides < 4:
		return

	var y_min: float = float((profile_ry[0] as Vector2).y)
	var y_max: float = float((profile_ry[n_prof - 1] as Vector2).y)
	for i: int in range(n_prof):
		var py: float = (profile_ry[i] as Vector2).y
		y_min = minf(y_min, py)
		y_max = maxf(y_max, py)
	var y_span: float = maxf(0.001, y_max - y_min)

	for i: int in range(n_prof - 1):
		var a: Vector2 = profile_ry[i]
		var c: Vector2 = profile_ry[i + 1]
		var r0: float = maxf(0.0, a.x)
		var y0: float = a.y
		var r1: float = maxf(0.0, c.x)
		var y1: float = c.y
		var dr: float = r1 - r0
		var dy: float = y1 - y0
		if absf(dr) < 1e-6 and absf(dy) < 1e-6:
			continue

		# Vector tiếp tuyến dọc kinh tuyến (dr, dy) -> pháp tuyến hướng ra ngoài là (dy, -dr)
		var nr_rad: float = dy
		var ny_up: float = -dr
		# Nếu đi từ ngoài miệng vào trong lòng chậu (dy <= 0 và r giảm hoặc đi xuống trong lòng), vẫn giữ hướng pháp tuyến chuẩn theo chiều profile
		var c0: Color = lo.lerp(hi, clampf((y0 - y_min) / y_span, 0.0, 1.0))
		var c1: Color = lo.lerp(hi, clampf((y1 - y_min) / y_span, 0.0, 1.0))

		for s: int in range(sides):
			var ang0: float = TAU * float(s) / float(sides)
			var ang1: float = TAU * float(s + 1) / float(sides)
			var ca0: float = cos(ang0)
			var sa0: float = sin(ang0)
			var ca1: float = cos(ang1)
			var sa1: float = sin(ang1)

			var p00: Vector3 = origin + Vector3(ca0 * r0, y0, sa0 * r0)
			var p10: Vector3 = origin + Vector3(ca1 * r0, y0, sa1 * r0)
			var p11: Vector3 = origin + Vector3(ca1 * r1, y1, sa1 * r1)
			var p01: Vector3 = origin + Vector3(ca0 * r1, y1, sa0 * r1)

			var n0: Vector3 = Vector3(ca0 * nr_rad, ny_up, sa0 * nr_rad).normalized()
			var n1: Vector3 = Vector3(ca1 * nr_rad, ny_up, sa1 * nr_rad).normalized()

			if r0 > 1e-5:
				b.tri(mat_key, [p00, p10, p11], [n0, n1, n1], Builder.NO_UV, [c0, c0, c1])
			if r1 > 1e-5:
				b.tri(mat_key, [p00, p11, p01], [n0, n1, n0], Builder.NO_UV, [c0, c1, c1])

	if cap_bottom:
		var first_pt: Vector2 = profile_ry[0]
		if first_pt.x > 1e-5:
			var bc: Vector3 = origin + Vector3(0.0, first_pt.y, 0.0)
			for s: int in range(sides):
				var a0: float = TAU * float(s) / float(sides)
				var a1: float = TAU * float(s + 1) / float(sides)
				var pb0: Vector3 = origin + Vector3(cos(a0) * first_pt.x, first_pt.y, sin(a0) * first_pt.x)
				var pb1: Vector3 = origin + Vector3(cos(a1) * first_pt.x, first_pt.y, sin(a1) * first_pt.x)
				b.tri(mat_key, [bc, pb1, pb0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [lo, lo, lo])

	if cap_top:
		var last_pt: Vector2 = profile_ry[n_prof - 1]
		if last_pt.x > 1e-5:
			var tc: Vector3 = origin + Vector3(0.0, last_pt.y, 0.0)
			for s: int in range(sides):
				var a0: float = TAU * float(s) / float(sides)
				var a1: float = TAU * float(s + 1) / float(sides)
				var pt0: Vector3 = origin + Vector3(cos(a0) * last_pt.x, last_pt.y, sin(a0) * last_pt.x)
				var pt1: Vector3 = origin + Vector3(cos(a1) * last_pt.x, last_pt.y, sin(a1) * last_pt.x)
				b.tri(mat_key, [tc, pt0, pt1], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])


## Dựng sẵn chậu cây cảnh tròn có chân đế cổ (`style = "classic_pedestal"`), chậu bát miệng loe (`"wide_bowl"`), hoặc chậu trụ (`"cylinder"`),
## kèm lòng đất mùn khum nhẹ, đáy kín `y = base.y`, trả về cao độ mặt đất `soil_top_y` để cắm gốc cây cảnh.
static func add_round_planter_pot(
	b: Variant,
	pot_mat: String,
	soil_mat: String,
	base: Vector3,
	outer_radius: float,
	height: float,
	style: String = "classic_pedestal",
	sides: int = 16
) -> float:
	var r: float = maxf(0.10, outer_radius)
	var h: float = maxf(0.10, height)
	var wall_t: float = clampf(r * 0.12, 0.022, 0.055)
	var soil_y: float = h * 0.88
	var prof: Array[Vector2] = []

	match style:
		"wide_bowl":
			# Chậu tròn miệng loe đặt hành lang (IMG_5317)
			prof = [
				Vector2(r * 0.56, 0.0),
				Vector2(r * 0.60, h * 0.08),
				Vector2(r * 0.58, h * 0.12),
				Vector2(r * 0.74, h * 0.45),
				Vector2(r * 0.88, h * 0.82),
				Vector2(r * 1.00, h * 0.90),
				Vector2(r * 1.00, h * 1.00),
				Vector2(r - wall_t, h * 1.00),
				Vector2(r - wall_t, soil_y - 0.015),
			]
		"cylinder":
			prof = [
				Vector2(r * 0.92, 0.0),
				Vector2(r * 0.96, h * 0.86),
				Vector2(r * 1.00, h * 0.90),
				Vector2(r * 1.00, h * 1.00),
				Vector2(r - wall_t, h * 1.00),
				Vector2(r - wall_t, soil_y - 0.015),
			]
		_:
			# Chậu xi măng đúc kiểu cổ có đôn chân đế (IMG_5316, IMG_5285)
			prof = [
				Vector2(r * 0.66, 0.0),
				Vector2(r * 0.68, h * 0.12),
				Vector2(r * 0.62, h * 0.24),
				Vector2(r * 0.48, h * 0.31),
				Vector2(r * 0.56, h * 0.36),
				Vector2(r * 0.78, h * 0.62),
				Vector2(r * 0.90, h * 0.84),
				Vector2(r * 1.00, h * 0.91),
				Vector2(r * 1.00, h * 1.00),
				Vector2(r - wall_t, h * 1.00),
				Vector2(r - wall_t, soil_y - 0.015),
			]

	add_revolved_profile(b, pot_mat, base, prof, sides, true, false, Color(0.68, 0.66, 0.70), Color.WHITE)

	var soil_r: float = maxf(0.04, r - wall_t + 0.004)
	var soil_prof: Array[Vector2] = [
		Vector2(soil_r, soil_y - 0.012),
		Vector2(soil_r * 0.55, soil_y + 0.010),
		Vector2(0.001, soil_y + 0.018),
	]
	add_revolved_profile(b, soil_mat, base, soil_prof, sides, false, true, Color(0.75, 0.72, 0.74), Color(0.95, 0.94, 0.94))
	return base.y + soil_y + 0.012
