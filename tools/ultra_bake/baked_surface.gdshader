// Pre-baked HD-2D architectural & prop surface shader V3 (100% gl_compatibility / WebGL2).
// Collapses ~280+ surface/concrete/ext_surf/paver/hex/arch/flora ShaderMaterials into ONE shared ShaderMaterial via:
//   1. Pre-computed planar object-space UV stored in vertex UV, and material palette index stored in UV2.x.
//   2. 7-row float32 RGBA Palette LUT fetched ONCE PER VERTEX in vertex() (texelFetch rows 0,1,2,3,5,6) and passed
//      through 6 flat varyings (row 4 = emission is fetched per-pixel ONLY when the material emits).
//   3. Single pat_super_atlas RGBA8 lookup via exact integer texelFetch (0% atlas border bleeding, 100% crisp Nearest).
//   4. 0 per-pixel vnoise: macro variation comes from the baked tile alpha (big = pt.a).
//   5. special_mode == 3: full pre-baked sRGB albedo tile (paver / hex paver / arch / flora surface) decoded to linear.
//   6. Distance LOD: cotangent dFdx/dFdy bump only when bump > 0.02 and dist < 9.0m (dist_sq < 81.0).
// Varying budget: 6 flat vec4 (LUT rows) + 1 vec4 (wpos.xyz + world normal y) = 7 user slots (WebGL2 min 15 total).
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D pat_atlas : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : filter_nearest, repeat_disable;

varying vec4 v_r0; // c0_lin.rgb, rough
varying vec4 v_r1; // c1_lin.rgb, spec
varying vec4 v_r2; // c2_lin.rgb, bump
varying vec4 v_r3; // c3_lin.rgb, moss
varying vec4 v_r5; // atlas_x, atlas_y, tile_w, tile_h
varying vec4 v_r6; // texel_v, special_mode, has_emit_flag (0/1), 0
varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);

	int m_id = max(int(floor(UV2.x + 0.5)), 0);
	v_r0 = texelFetch(palette_lut, ivec2(m_id, 0), 0);
	v_r1 = texelFetch(palette_lut, ivec2(m_id, 1), 0);
	v_r2 = texelFetch(palette_lut, ivec2(m_id, 2), 0);
	v_r3 = texelFetch(palette_lut, ivec2(m_id, 3), 0);
	v_r5 = texelFetch(palette_lut, ivec2(m_id, 5), 0);
	vec4 r6 = texelFetch(palette_lut, ivec2(m_id, 6), 0);
	float emis_v = texelFetch(palette_lut, ivec2(m_id, 4), 0).a;
	v_r6 = vec4(r6.x, r6.y, (emis_v > 0.001) ? 1.0 : 0.0, 0.0);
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

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}

	vec3 c0 = v_r0.rgb;
	float rough_v = v_r0.a;
	vec3 c1 = v_r1.rgb;
	float spec_v = v_r1.a;
	vec3 c2 = v_r2.rgb;
	float bump_v = v_r2.a;
	vec3 c3 = v_r3.rgb;
	float moss_v = v_r3.a;

	ivec2 atlas_off = ivec2(int(floor(v_r5.x + 0.5)), int(floor(v_r5.y + 0.5)));
	ivec2 t_sz = max(ivec2(int(floor(v_r5.z + 0.5)), int(floor(v_r5.w + 0.5))), ivec2(1));
	ivec2 p_raw = ivec2(floor(UV * v_r6.x));
	// Shift negative coordinates by an exact positive multiple of t_sz so % operands are strictly >= 0 on all WebGL2/GLES3 drivers.
	ivec2 neg_amt = max(-p_raw, ivec2(0));
	ivec2 p_pos = p_raw + ((neg_amt / t_sz) + ivec2(1)) * t_sz;
	ivec2 p_mod = p_pos % t_sz;
	vec4 pt = texelFetch(pat_atlas, atlas_off + p_mod, 0);

	int special_mode = int(floor(v_r6.y + 0.5));
	float big = pt.a;
	vec3 col;
	if (special_mode == 3) {
		// Full pre-baked albedo tile stored as sRGB RGBA8 -> exact sRGB-to-linear decode.
		vec3 lin_pt = mix(pt.rgb / 12.92, pow((pt.rgb + vec3(0.055)) / 1.055, vec3(2.4)), step(vec3(0.04045), pt.rgb));
		col = lin_pt;
	} else if (special_mode == 1 && pt.r > 0.85) {
		col = c3;
	} else if (special_mode == 1) {
		col = ramp4(clamp(pt.r + (big - 0.5) * 0.10, 0.02, 0.73), c0, c1, c2, c3);
	} else if (special_mode == 2 && pt.r < 0.17) {
		col = c0;
	} else {
		col = ramp4(pt.r + (big - 0.5) * 0.12, c0, c1, c2, c3);
	}

	float up = clamp(wnrm.y, 0.0, 1.0);
	if (moss_v > 0.001) {
		if (pt.a > 1.0 - moss_v * (0.3 + up * 0.6)) {
			col = ramp4(
				pt.r * 0.8 + 0.1,
				vec3(0.03, 0.06, 0.04),
				vec3(0.06, 0.12, 0.04),
				vec3(0.13, 0.22, 0.05),
				vec3(0.27, 0.36, 0.08)
			);
		}
	}

	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * up);
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(rough_v, 0.15, wet);
	SPECULAR = spec_v;

	if (special_mode != 3 && bump_v > 0.02) {
		vec3 cam_delta = CAMERA_POSITION_WORLD - wpos;
		float dist_sq = dot(cam_delta, cam_delta);
		if (dist_sq < 81.0) {
			vec3 T;
			vec3 B;
			cotangent(NORMAL, VERTEX, UV, T, B);
			float dhx = (pt.g - 0.5) * 2.0;
			float dhy = (pt.b - 0.5) * 2.0;
			if (abs(dhx) < 0.012) {
				dhx = 0.0;
			}
			if (abs(dhy) < 0.012) {
				dhy = 0.0;
			}
			float lod_w = 1.0 - smoothstep(49.0, 81.0, dist_sq);
			NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * (bump_v * 0.6 * lod_w));
		}
	}

	if (v_r6.z > 0.001) {
		int m_id = max(int(floor(UV2.x + 0.5)), 0);
		vec4 r4 = texelFetch(palette_lut, ivec2(m_id, 4), 0);
		EMISSION = r4.rgb * r4.a * (0.7 + 0.6 * pt.r);
	}
}
