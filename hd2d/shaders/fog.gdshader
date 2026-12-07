// Soft drifting mist plane (Web / GL Compatibility replacement for FogVolume over ponds/courtyards).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded, fog_disabled;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 albedo : source_color = vec3(1.0, 0.95, 0.9);
uniform float density = 0.08;
uniform float wisp = 0.8;
uniform float scale = 0.45;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d2 = (UV - 0.5) * 2.0;
	float radial = clamp(1.0 - dot(d2, d2), 0.0, 1.0);
	float n = fbm(wpos.xz * scale + vec2(TIME * 0.05, TIME * 0.02));
	float zr = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zr * 2.0 - 1.0, 1.0);
#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zr, 1.0);
#endif
	vp.xyz /= vp.w;
	float soft = clamp((VERTEX.z - vp.z) * 1.4, 0.0, 1.0);
	ALBEDO = albedo;
	ALPHA = clamp(density * 1.8 * radial * radial * mix(1.0, smoothstep(0.25, 0.78, n) * 1.6, wisp) * soft, 0.0, 0.65);
}
