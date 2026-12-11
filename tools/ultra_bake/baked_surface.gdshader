// Pre-baked HD-2D architectural & prop surface shader (100% gl_compatibility / WebGL2).
// Replaces procedural pat() x 3 + per-pixel face_uv(dFdx/dFdy) with:
//   1. Pre-computed planar object-space UV stored in vertex UV at Cloud AOT Bake time.
//   2. Single Nearest repeat_enable 256x256 RGBA8 lookup (R=ramp_v, G=dhx, B=dhy, A=moss_noise), 0% seam bleeding.
//   3. Distance LOD: skips cotangent dFdx/dFdy normal perturbation when dist > 22.0m or bump <= 0.01.
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D pat_tex : filter_nearest, repeat_enable;
uniform vec2 uv_to_pat = vec2(0.125, 0.125); // 32 texels/m over 256px = 1.0 / 8.0m = 0.125
uniform vec3 c0 : source_color = vec3(0.2);
uniform vec3 c1 : source_color = vec3(0.4);
uniform vec3 c2 : source_color = vec3(0.6);
uniform vec3 c3 : source_color = vec3(0.8);
uniform float rough = 0.85;
uniform float bump = 1.0;
uniform float moss = 0.0;
uniform float emissive = 0.0;
uniform vec3 emit_color : source_color = vec3(1.0, 0.62, 0.3);
uniform float spec = 0.5;
uniform int special_mode = 0; // 0: standard ramp4, 1: EXT_SURF brick light mortar (p.x>0.85->c3), 2: dark grout (p.x<0.15->c0)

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
	vec4 pt = texture(pat_tex, UV * uv_to_pat);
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
	if (moss > 0.001) {
		if (pt.a > 1.0 - moss * (0.3 + up * 0.6)) {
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
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;

	vec3 cam_delta = CAMERA_POSITION_WORLD - wpos;
	float dist_sq = dot(cam_delta, cam_delta);
	if (bump > 0.01 && dist_sq < 484.0) {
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
		float lod_w = 1.0 - smoothstep(289.0, 484.0, dist_sq);
		NORMAL = normalize(NORMAL - (T * dhx + B * dhy) * (bump * 0.6 * lod_w));
	}

	if (emissive > 0.0) {
		EMISSION = emit_color * emissive * (0.7 + 0.6 * pt.r);
	}
}
