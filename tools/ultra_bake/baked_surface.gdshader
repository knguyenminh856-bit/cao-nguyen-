// Pre-baked HD-2D architectural & prop surface shader V7 (100% gl_compatibility / WebGL2, 100% Hardware Early-Z).
// Collapses ~280+ surface/concrete/ext_surf/paver/hex/arch/flora ShaderMaterials into ONE shared ShaderMaterial via:
//   1. Pre-computed planar object-space UV stored in vertex UV, and material palette index stored in UV2.x.
//   2. 8-row RGBA8 Palette LUT (0% float32 RGBAF texture): rows 5, 6 & 7 (16-bit atlas rect, texel density,
//      special mode, emit flag, m_id) are unpacked ONCE per vertex into 2 flat vec4 outputs; rows 0..3 (colors +
//      rough/spec/moss) and row 4 (emission, only when v_r6.z > 0.5, alpha scaled x4.0) are texelFetch'ed in fragment().
//   3. Single pat_super_atlas RGBA8 lookup via exact integer texelFetch (0% atlas border bleeding, 100% crisp Nearest).
//   4. 0 discard and 0 dFdx/dFdy in fragment() -> 100% Hardware Early-Z / Tile-Based HSR on mobile & ANGLE WebGL2.
//   5. special_mode == 3: full pre-baked sRGB albedo tile (paver / hex paver / arch / flora surface) decoded to linear.
// Varying budget: 3 user vec4 (2 flat LUT slots + 1 world pos/normal.y), well below WebGL2 MAX_VARYING_VECTORS = 15.
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D pat_atlas : filter_nearest, repeat_disable;
uniform sampler2D palette_lut : filter_nearest, repeat_disable;

varying flat vec4 v_r5; // atlas_x, atlas_y, tile_w, tile_h
varying flat vec4 v_r6; // texel_v, special_mode, has_emit (0/1), float(m_id)
varying vec4 v_wpos_up; // wpos.xyz, wnrm.y

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
	v_wpos_up = vec4(wpos, wnrm.y);

	int m_id = max(int(floor(UV2.x + 0.5)), 0);
	vec4 p5 = floor(texelFetch(palette_lut, ivec2(m_id, 5), 0) * 255.0 + vec4(0.5));
	vec4 p6 = floor(texelFetch(palette_lut, ivec2(m_id, 6), 0) * 255.0 + vec4(0.5));
	vec4 p7 = floor(texelFetch(palette_lut, ivec2(m_id, 7), 0) * 255.0 + vec4(0.5));
	v_r5 = vec4(p5.r * 256.0 + p5.g, p5.b * 256.0 + p5.a, p6.r * 256.0 + p6.g, p6.b * 256.0 + p6.a);
	v_r6 = vec4(p7.r, p7.g, (p7.b > 127.0) ? 1.0 : 0.0, float(m_id));
}

void fragment() {
	int m_id = max(int(floor(v_r6.w + 0.5)), 0);
	vec4 r0 = texelFetch(palette_lut, ivec2(m_id, 0), 0);
	vec4 r1 = texelFetch(palette_lut, ivec2(m_id, 1), 0);
	vec4 r2 = texelFetch(palette_lut, ivec2(m_id, 2), 0);
	vec4 r3 = texelFetch(palette_lut, ivec2(m_id, 3), 0);
	vec3 c0 = r0.rgb;
	float rough_v = r0.a;
	vec3 c1 = r1.rgb;
	float spec_v = r1.a;
	vec3 c2 = r2.rgb;
	vec3 c3 = r3.rgb;
	float moss_v = r3.a;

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

	float up = clamp(v_wpos_up.w, 0.0, 1.0);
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

	if (v_r6.z > 0.5) {
		vec4 r4 = texelFetch(palette_lut, ivec2(m_id, 4), 0);
		EMISSION = r4.rgb * (r4.a * 4.0) * (0.7 + 0.6 * pt.r);
	}
}
