// Pre-baked HD-2D architectural & prop surface shader V2 (100% gl_compatibility / WebGL2).
// Collapses ~280+ surface/concrete/ext_surf ShaderMaterials into ONE single shared ShaderMaterial via:
//   1. Pre-computed planar object-space UV stored in vertex UV, and material palette index stored in UV2.x.
//   2. 7-row float32 RGBA Palette LUT fetched via texelFetch(palette_lut, ivec2(m_id, 0..6), 0).
//   3. Single pat_super_atlas RGBA8 lookup via exact integer texelFetch (0% atlas border bleeding, 100% crisp Nearest).
//   4. Distance LOD: skips cotangent dFdx/dFdy normal perturbation when dist > 15.0m (dist_sq >= 225.0) or bump <= 0.01.
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D pat_atlas : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : filter_nearest, repeat_disable;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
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

	int m_id = max(int(floor(UV2.x + 0.5)), 0);
	vec4 r0 = texelFetch(palette_lut, ivec2(m_id, 0), 0); // c0_lin.rgb, rough
	vec4 r1 = texelFetch(palette_lut, ivec2(m_id, 1), 0); // c1_lin.rgb, spec
	vec4 r2 = texelFetch(palette_lut, ivec2(m_id, 2), 0); // c2_lin.rgb, bump
	vec4 r3 = texelFetch(palette_lut, ivec2(m_id, 3), 0); // c3_lin.rgb, moss
	vec4 r4 = texelFetch(palette_lut, ivec2(m_id, 4), 0); // ecol_lin.rgb, emissive
	vec4 r5 = texelFetch(palette_lut, ivec2(m_id, 5), 0); // atlas_x, atlas_y, tile_w, tile_h
	vec4 r6 = texelFetch(palette_lut, ivec2(m_id, 6), 0); // texel_v, special_mode, 0, 0

	vec3 c0 = r0.rgb;
	float rough_v = r0.a;
	vec3 c1 = r1.rgb;
	float spec_v = r1.a;
	vec3 c2 = r2.rgb;
	float bump_v = r2.a;
	vec3 c3 = r3.rgb;
	float moss_v = r3.a;
	vec3 emit_col = r4.rgb;
	float emis_v = r4.a;

	ivec2 atlas_off = ivec2(int(r5.x + 0.5), int(r5.y + 0.5));
	ivec2 t_sz = max(ivec2(int(r5.z + 0.5), int(r5.w + 0.5)), ivec2(1));
	ivec2 p_raw = ivec2(floor(UV * r6.x));
	// Shift negative coordinates by an exact positive multiple of t_sz so % operands are strictly >= 0 on all WebGL2/GLES3 drivers.
	ivec2 neg_amt = max(-p_raw, ivec2(0));
	ivec2 p_pos = p_raw + ((neg_amt / t_sz) + ivec2(1)) * t_sz;
	ivec2 p_mod = p_pos % t_sz;
	vec4 pt = texelFetch(pat_atlas, atlas_off + p_mod, 0);

	int special_mode = int(r6.y + 0.5);
	float big = vnoise(wpos.xz * 0.11 + vec2(wpos.y * 0.07));
	vec3 col;
	if (special_mode == 1 && pt.r > 0.85) {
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

	vec3 cam_delta = CAMERA_POSITION_WORLD - wpos;
	float dist_sq = dot(cam_delta, cam_delta);
	if (bump_v > 0.01 && dist_sq < 225.0) {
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
		float lod_w = 1.0 - smoothstep(144.0, 225.0, dist_sq);
		NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * (bump_v * 0.6 * lod_w));
	}

	if (emis_v > 0.0) {
		EMISSION = emit_col * emis_v * (0.7 + 0.6 * pt.r);
	}
}
