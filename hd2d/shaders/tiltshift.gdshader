// Web / GL Compatibility tilt-shift bokeh DOF (replaces Vulkan compute CompositorEffect):
// reconstructs linear view depth, computes signed circle of confusion (near < 0, far > 0), and gathers
// on a golden-angle spiral while leaving in-focus focal-band pixels untouched.
shader_type spatial;
render_mode unshaded, blend_mix, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, ambient_light_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform float focus_distance = 30.0;
uniform float near_start = 3.0;
uniform float near_range = 4.0;
uniform float far_start = 9.0;
uniform float far_range = 34.0;
uniform float max_coc = 18.0; // full-blur radius in pixels at 1440p reference height
uniform int taps = 24;

const float GOLDEN = 2.39996323;

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.5, 1.0);
}

float linear_depth(vec2 uv, mat4 inv_proj) {
	float zr = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = inv_proj * vec4(uv * 2.0 - 1.0, zr * 2.0 - 1.0, 1.0);
#else
	vec4 vp = inv_proj * vec4(uv * 2.0 - 1.0, zr, 1.0);
#endif
	return -vp.z / vp.w;
}

float signed_coc(float d) {
	float far_c = clamp((d - (focus_distance + far_start)) / far_range, 0.0, 1.0);
	float near_c = clamp(((focus_distance - near_start) - d) / near_range, 0.0, 1.0);
	return far_c - near_c;
}

vec3 clamp_hot(vec3 c) {
	float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
	return c / (1.0 + max(l - 6.0, 0.0) * 0.15);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float max_r = max_coc * (VIEWPORT_SIZE.y / 1440.0);
	float d0 = linear_depth(SCREEN_UV, INV_PROJECTION_MATRIX);
	float coc0 = signed_coc(d0);
	float k0 = abs(coc0);

	// Fast skip for pixels squarely inside the sharp focal band with no nearby near-field occluder.
	if (k0 < 0.008) {
		float nr_thresh = focus_distance - near_start;
		vec2 p1 = px * max_r * 0.65;
		bool near_hit = linear_depth(SCREEN_UV + vec2(p1.x, 0.0), INV_PROJECTION_MATRIX) < nr_thresh
			|| linear_depth(SCREEN_UV - vec2(p1.x, 0.0), INV_PROJECTION_MATRIX) < nr_thresh
			|| linear_depth(SCREEN_UV + vec2(0.0, p1.y), INV_PROJECTION_MATRIX) < nr_thresh
			|| linear_depth(SCREEN_UV - vec2(0.0, p1.y), INV_PROJECTION_MATRIX) < nr_thresh;
		if (!near_hit) {
			discard;
		}
	}

	vec3 c0 = clamp_hot(texture(screen_tex, SCREEN_UV).rgb);
	float csize = k0 * max_r;
	vec3 acc = c0;
	float tot = 1.0;
	float nearcov = max(-coc0, 0.0);
	int n_taps = max(taps, 8);
	for (int i = 1; i <= 36; i++) {
		if (i > n_taps) {
			break;
		}
		float fi = float(i) / float(n_taps);
		float r = sqrt(fi) * max_r;
		float ang = float(i) * GOLDEN;
		vec2 suv = clamp(SCREEN_UV + vec2(cos(ang), sin(ang)) * px * r, px * 0.5, vec2(1.0) - px * 0.5);
		float sd = linear_depth(suv, INV_PROJECTION_MATRIX);
		float sc = signed_coc(sd);
		float ssize = abs(sc) * max_r;
		if (sc > coc0) {
			ssize = min(ssize, csize * 2.0 + 1.0); // sharper foreground or deeper background cannot bleed forward
		}
		float m = smoothstep(r - 1.0, r + 1.0, ssize);
		vec3 scol = clamp_hot(texture(screen_tex, suv).rgb);
		acc += mix(acc / tot, scol, m);
		tot += 1.0;
		if (sc < 0.0) {
			nearcov = max(nearcov, -sc * m);
		}
	}

	float blend = clamp(max(k0 * 2.5, nearcov), 0.0, 1.0);
	if (blend < 0.005) {
		discard;
	}
	ALBEDO = acc / tot;
	ALPHA = blend;
}
