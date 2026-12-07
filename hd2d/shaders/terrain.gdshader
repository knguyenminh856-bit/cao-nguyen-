// Web-compatible HD-2D ground shader (GL Compatibility / HTML5 + Forward+):
// shades the baked recipe mesh at 32 texels / world unit using interpolated vertex COLOR = (path, cobble, 0, flowers).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform float texel = 32.0;
uniform vec3 g0 : source_color = vec3(0.0902, 0.1882, 0.1843); // #17302f
uniform vec3 g1 : source_color = vec3(0.1412, 0.3137, 0.2275); // #24503a
uniform vec3 g2 : source_color = vec3(0.2471, 0.4588, 0.2118); // #3f7536
uniform vec3 g3 : source_color = vec3(0.4353, 0.6118, 0.2275); // #6f9c3a
uniform vec3 g4 : source_color = vec3(0.6902, 0.7765, 0.3373); // #b0c656
uniform vec3 d0 : source_color = vec3(0.2431, 0.1725, 0.1647); // #3e2c2a
uniform vec3 d1 : source_color = vec3(0.4314, 0.3137, 0.2510); // #6e5040
uniform vec3 d2 : source_color = vec3(0.6118, 0.4784, 0.3451); // #9c7a58
uniform vec3 d3 : source_color = vec3(0.7765, 0.6588, 0.4784); // #c6a87a
uniform vec3 s0 : source_color = vec3(0.2745, 0.2235, 0.2353); // #46393c
uniform vec3 s1 : source_color = vec3(0.5020, 0.4353, 0.4000); // #806f66
uniform vec3 s2 : source_color = vec3(0.6902, 0.6275, 0.5255); // #b0a086
uniform vec3 s3 : source_color = vec3(0.8627, 0.7961, 0.6588); // #dccba8
uniform vec3 mud : source_color = vec3(0.2275, 0.2275, 0.1490); // #3a3a26
uniform float wet_min_z = -7.0; // below water_level counts as pond bed / wet bank only where z > wet_min_z

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vmask;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vmask = COLOR;
}

// Flat cement courtyard with subtle expansion joints vs smooth dark asphalt road.
float cement_yard(vec2 t, vec2 tc, float d, float dn, vec2 jit, bool is_asphalt, out vec2 g, out float r) {
	if (is_asphalt) {
		r = 0.78;
		g = jit * 0.04;
		return 0.18 + dn * 0.06 + d * 0.04;
	}
	r = 0.78;
	float grid = 96.0; // 3.0m x 3.0m concrete expansion slabs at 32 texels/unit
	vec2 lm = mod(t, grid);
	bool seam = lm.x < 1.5 || lm.y < 1.5;
	g = jit * 0.04;
	if (seam) {
		g = vec2(lm.x < 1.5 ? -0.05 : 0.0, lm.y < 1.5 ? -0.05 : 0.0);
		return 0.34;
	}
	float soft = vnoise(tc * 0.28) * 0.16 + dn * 0.08 + d * 0.025;
	return 0.56 + soft;
}

// One ground texel: colour, roughness and an analytic height gradient (per-texel normal).
vec3 ground(vec2 t, vec3 wp, vec3 wn, vec4 m, float mg_grad, out vec2 g, out float r) {
	vec2 tc = (t + 0.5) / texel;
	float d = hash12(t + 17.0) - 0.5;
	vec2 jit = hash22(t + 5.0) - 0.5;
	float dn = vnoise(tc * 2.7) - 0.5;
	float y = wp.y + d * 0.06;
	r = 0.92;
	g = jit * 0.35;
	bool wet_zone = wp.z > wet_min_z;
	bool is_asphalt = (m.g >= 0.70 && m.g < 0.92 && mg_grad < 0.02);
	if (wet_zone && y < water_level - 0.08) { // pond bed
		float v = 0.3 + vnoise(tc * 1.5) * 0.4 + d * 0.3;
		r = 0.4;
		if (hash12(t * 0.37 + 2.0) > 0.93) { g = jit * 1.4; return s1; }
		return mud * (0.6 + v * 0.8);
	}
	if (wet_zone && y < water_level + 0.22) { // wet bank
		float v = 0.35 + vnoise(tc * 2.0) * 0.4 + d * 0.3;
		r = 0.3;
		if (hash12(t * 0.53 + 9.0) > 0.86) { g = jit * 1.4; return ramp4(v + 0.15, s0, s1, s2, s3) * 0.8; }
		return ramp4(v - 0.1, d0 * 0.7, d1 * 0.7, d2 * 0.75, d3 * 0.8);
	}
	float path = m.r + d * 0.22 + dn * 0.38;
	float cb = m.g + d * 0.10 + dn * 0.12;
	float steep = 1.0 - smoothstep(0.72, 0.86, wn.y);
	if (cb > 0.5) {
		float cv = cement_yard(t, tc, d, dn, jit, is_asphalt, g, r);
		if (is_asphalt) {
			vec3 a0 = s0 * vec3(0.46, 0.48, 0.52);
			vec3 a1 = s0 * vec3(0.56, 0.58, 0.62);
			vec3 a2 = s1 * vec3(0.50, 0.51, 0.55);
			vec3 a3 = s1 * vec3(0.58, 0.59, 0.63);
			return ramp4(cv, a0, a1, a2, a3);
		}
		return ramp4(cv, s0, s1, s2, s3);
	}
	if (path > 0.5 || steep + d * 0.6 > 0.6) {
		float v = 0.42 + vnoise(tc * 1.7) * 0.3 + d * 0.32 - (path < 0.62 ? 0.12 : 0.0);
		g *= 0.6;
		if (hash12(t * 0.71 + 5.0) > 0.95) { v = 0.85; g = vec2(-0.3, -0.6); }
		if (hash12((t - vec2(0.0, 1.0)) * 0.71 + 5.0) > 0.95) { v = 0.08; }
		return ramp4(v, d0, d1, d2, d3);
	}
	// grass: soft patches + 1x2 blade strokes, 5-tone ramp, tiny flowers
	float n = vnoise(tc * 0.23) * 0.45 + vnoise(tc * 0.9 + 4.0) * 0.25;
	float blade = hash12(vec2(t.x, floor(t.y * 0.5)));
	float v = n + blade * 0.38 - 0.06 - (path > 0.36 ? 0.1 : 0.0);
	if (hash12(t * 1.7 + 3.0) > 0.994 - m.a * 0.05) {
		float k = hash12(t + 41.0);
		g = vec2(0.0, -0.5);
		return k < 0.35 ? vec3(0.95, 0.92, 0.85) : (k < 0.6 ? vec3(0.95, 0.75, 0.2) : (k < 0.8 ? vec3(0.9, 0.35, 0.45) : vec3(0.55, 0.45, 0.85)));
	}
	float i = clamp(floor(v * 5.0), 0.0, 4.0);
	return i < 0.5 ? g0 : (i < 1.5 ? g1 : (i < 2.5 ? g2 : (i < 3.5 ? g3 : g4)));
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard; // planar reflection pass: drop what is below the mirror
	}
	vec3 wn = normalize(wnrm);
	vec2 t = floor(wpos.xz * texel);
	float mg_grad = fwidth(vmask.g);
	vec2 g;
	float r;
	vec3 col = ground(t, wpos, wn, vmask, mg_grad, g, r);
	col *= 0.9 + vnoise(wpos.xz * 0.07) * 0.2;
	if (wpos.y < water_level - 0.05) {
		vec2 q = floor(wpos.xz * 16.0) / 16.0;
		float c = abs(sin(q.x * 3.1 + TIME * 0.9 + sin(q.y * 2.3 + TIME * 0.7) * 1.5) + sin(q.y * 3.7 - TIME * 0.8 + sin(q.x * 1.9) * 1.2));
		col *= 1.0 + smoothstep(1.55, 1.95, c) * 0.6 * (1.0 - night);
	}
	float wet = wetness * smoothstep(0.3, 0.9, wn.y);
	ALBEDO = col * (1.0 - wet * 0.3);
	ROUGHNESS = mix(r, 0.12, wet);
	SPECULAR = 0.4;
	vec3 nw = normalize(wn - vec3(g.x, 0.0, g.y) * 0.45);
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
}
