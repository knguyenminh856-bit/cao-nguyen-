// Pre-baked West Campus Ground Shader (100% gl_compatibility / WebGL2).
// Replaces ~70 SDF + multi-octave vnoise operations/pixel in WEST_GROUND_BLEND_SHADER_CODE
// with a single baked albedo lookup covering X in [-83.80 .. -6.85], Z in [-35.80 .. +35.70],
// plus ultra-lightweight 32-texel/m micro-grain & subtle normal detail within < 16.0m of camera.
// Varying budget: 1 user vec4 (wpos.xyz + wnrm.y).
shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec2 bounds_min = vec2(-83.80, -35.80);
uniform vec2 bounds_inv_size = vec2(0.01299545, 0.01398601); // 1 / 76.95, 1 / 71.50
uniform float texel = 32.0;

varying vec4 v_wpos_up; // wpos.xyz, wnrm.y

void vertex() {
	vec3 wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 wnrm = dot(raw_wn, raw_wn) > 1e-12 ? normalize(raw_wn) : vec3(0.0, 1.0, 0.0);
	v_wpos_up = vec4(wpos, wnrm.y);
}

void fragment() {
	vec3 wpos = v_wpos_up.xyz;
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = clamp((wpos.xz - bounds_min) * bounds_inv_size, vec2(0.00025), vec2(0.99975));
	vec3 col = texture(albedo_tex, uv).rgb;

	vec3 cam_delta = CAMERA_POSITION_WORLD - wpos;
	float dist_sq = dot(cam_delta, cam_delta);
	if (dist_sq < 256.0) {
		float near_w = 1.0 - smoothstep(100.0, 256.0, dist_sq);
		vec2 px = floor(wpos.xz * texel);
		float g0 = hash12(px + vec2(3.7, 9.1)) - 0.5;
		col *= 1.0 + g0 * 0.022 * near_w;
		float gx = hash12(px + vec2(4.7, 9.1)) - 0.5;
		float gy = hash12(px + vec2(3.7, 10.1)) - 0.5;
		float bw = 0.045 * near_w;
		vec3 nw = normalize(vec3((g0 - gx) * bw, 1.0, (g0 - gy) * bw));
		NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	}

	float wet = wetness * (0.5 + 0.5 * clamp(v_wpos_up.w, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.35);
	ROUGHNESS = mix(0.95, 0.15, wet);
	SPECULAR = 0.025;
}
