@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bàn Đá Mài Granito Mặt Chữ Nhật Bo Góc & 2 Chân Đôn Đá Mài Sân Trường (TĨNH 100%, 0 hoạt ảnh).
## Tham chiếu thực địa: IMG_5286.jpg, IMG_5287.jpg, IMG_5398.jpg & SPEC_ITEMS.json (~1.10 x 0.58 x 0.64 m).
## Tỉ lệ chuẩn: 1 u = 1 m = 32 texels, lọc Nearest, Origin (0, 0, 0) tại tâm mặt đáy chân đế tiếp đất (min_y = 0.0),
## cạnh dài dọc trục X, mặt chính hướng +Z.

const TEXEL := 32.0

const AO_GROUND := Color(0.83, 0.84, 0.87)
const AO_UNDER := Color(0.85, 0.86, 0.89)
const AO_MID := Color(0.92, 0.92, 0.94)
const AO_HI := Color(0.98, 0.98, 0.99)
const AO_TOP := Color(0.85, 0.88, 0.87)

const GRANITO_SHADER_CODE := """shader_type spatial;
render_mode cull_back;

global uniform float wetness;
global uniform float water_level;

uniform vec3 c0 : source_color = vec3(0.071, 0.114, 0.122);
uniform vec3 c1 : source_color = vec3(0.118, 0.184, 0.188);
uniform vec3 c2 : source_color = vec3(0.184, 0.278, 0.275);
uniform vec3 c3 : source_color = vec3(0.286, 0.400, 0.388);
uniform float texel = 32.0;
uniform float rough = 0.62;
uniform float spec = 0.20;
uniform float bump = 0.05;
uniform float chip_thresh = 0.86;
uniform float chip_amp = 0.19;
uniform float tone_bias = 0.48;
uniform float cloud_amp = 0.24;
uniform float base_weather = 0.0;

varying vec3 wpos;
varying vec3 wnrm;
varying vec3 opos;
varying vec3 onrm;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 ramp4(float v, vec3 a0, vec3 a1, vec3 a2, vec3 a3) {
	float idx = clamp(floor(v * 4.0), 0.0, 3.0);
	return idx < 0.5 ? a0 : (idx < 1.5 ? a1 : (idx < 2.5 ? a2 : a3));
}

vec2 face_uv(vec3 p, vec3 ref_n) {
	vec3 cr = cross(dFdx(p), dFdy(p));
	vec3 n = dot(cr, cr) > 1e-20 ? normalize(cr) : normalize(ref_n);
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

vec2 granito_pat(vec2 t) {
	float cloud = vnoise(t * 0.13) * 0.62 + vnoise(t * 0.31 + vec2(5.3, 11.7)) * 0.38;
	float chip1 = hash12(t + vec2(3.7, 29.3));
	float v = tone_bias + (cloud - 0.5) * cloud_amp;
	if (chip1 > chip_thresh) {
		v += chip_amp;
	} else if (chip1 < (1.0 - chip_thresh)) {
		v -= chip_amp * 0.85;
	} else {
		v += (chip1 - 0.5) * 0.07;
	}
	float h = 0.52 + (cloud - 0.5) * 0.22 + (chip1 - 0.5) * 0.14;
	return vec2(clamp(v, 0.0, 0.999), clamp(h, 0.0, 1.0));
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	opos = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	onrm = NORMAL;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec2 uv = face_uv(opos, onrm);
	vec2 t = floor(uv * texel);
	vec2 p = granito_pat(t);
	vec2 px = granito_pat(t + vec2(1.0, 0.0));
	vec2 py = granito_pat(t + vec2(0.0, 1.0));
	float big = vnoise(wpos.xz * 0.18 + wpos.y * 0.14);
	float v = p.x + (big - 0.5) * 0.05;
	if (base_weather > 0.0) {
		float low_band = 1.0 - smoothstep(0.015, 0.12, opos.y);
		v -= low_band * base_weather * 0.16;
	}
	vec3 col = ramp4(clamp(v, 0.0, 0.999), c0, c1, c2, c3);
	col *= COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.28);
	ROUGHNESS = mix(rough, 0.22, wet);
	SPECULAR = spec;
	vec3 T;
	vec3 B;
	cotangent(NORMAL, VERTEX, uv, T, B);
	NORMAL = normalize(NORMAL - (T * (px.y - p.y) + B * (py.y - p.y)) * bump * 0.45);
}
"""

@export var round_lidar_variant := false:
	set(v):
		round_lidar_variant=v
		_queue()

@export_range(0.70, 1.80, 0.02) var table_length: float = 1.10:
	set(v):
		table_length = clampf(v, 0.70, 1.80)
		_queue()

@export_range(0.42, 0.90, 0.02) var table_depth: float = 0.58:
	set(v):
		table_depth = clampf(v, 0.42, 0.90)
		_queue()

@export_range(0.50, 0.80, 0.01) var table_height: float = 0.64:
	set(v):
		table_height = clampf(v, 0.50, 0.80)
		_queue()

@export_range(0.032, 0.065, 0.001) var slab_thickness: float = 0.045:
	set(v):
		slab_thickness = clampf(v, 0.032, 0.065)
		_queue()

@export_range(0.012, 0.060, 0.002) var corner_radius: float = 0.034:
	set(v):
		corner_radius = clampf(v, 0.012, 0.060)
		_queue()

@export_range(0.22, 0.36, 0.005) var leg_spacing_ratio: float = 0.280:
	set(v):
		leg_spacing_ratio = clampf(v, 0.22, 0.36)
		_queue()

var _granito_sh: Shader


static func clear_caches() -> void:
	pass


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var depth := table_length if round_lidar_variant else table_depth
	var r := Rect2(-table_length * 0.5, -depth * 0.5, table_length, depth)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i: int in 4:
		var c := r.position + r.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _get_granito_shader() -> Shader:
	if _granito_sh == null:
		_granito_sh = Shader.new()
		_granito_sh.code = GRANITO_SHADER_CODE
	return _granito_sh


func _make_granito_mat(cols: Array[String], opts: Dictionary) -> ShaderMaterial:
	var mt := ShaderMaterial.new()
	mt.shader = _get_granito_shader()
	mt.set_shader_parameter("texel", TEXEL)
	for i: int in 4:
		mt.set_shader_parameter("c%d" % i, Color.html(cols[i]))
	for k in opts:
		mt.set_shader_parameter(k, opts[k])
	return mt


func _create_materials() -> Dictionary:
	# 4-tone hue-shifted granito xanh đen bóng đồng nhất mặt bàn & cạnh vát (sát IMG_5286 / IMG_5398, hết đen bệt viền & hết lóa trắng):
	var green_top_ramp: Array[String] = ["#1e2d2f", "#293d3e", "#384e4d", "#48605e"]
	var green_edge_ramp: Array[String] = ["#1f2e30", "#2b3f40", "#3a504f", "#4b6361"]
	# 4-tone đá đúc/granito xám trung tính hơi ấm cho 2 chân đôn chữ H (khử ám xanh navy vùng bóng & hết đốm bạc rời rạc):
	var grey_ramp: Array[String] = ["#42454b", "#54575d", "#686b70", "#7c7e82"]
	var under_grey_ramp: Array[String] = ["#36393f", "#494c52", "#5d6065", "#717377"]

	if round_lidar_variant:
		green_top_ramp.assign(["#859182","#a2aea0","#bdc8b9","#d3dacf"])
		green_edge_ramp.assign(["#758578","#8f9e91","#a7b3a8","#bfc8bc"])
		grey_ramp.assign(["#59645f","#6c7870","#849186","#9ba89d"])
	var mats: Dictionary = {
		"granito_top": _make_granito_mat(green_top_ramp, {
			"rough": 0.72,
			"spec": 0.14,
			"bump": 0.02,
			"chip_thresh": 0.86,
			"chip_amp": 0.06,
			"tone_bias": 0.44,
			"cloud_amp": 0.14,
			"base_weather": 0.0,
		}),
		"granito_edge": _make_granito_mat(green_edge_ramp, {
			"rough": 0.72,
			"spec": 0.14,
			"bump": 0.03,
			"chip_thresh": 0.88,
			"chip_amp": 0.08,
			"tone_bias": 0.48,
			"cloud_amp": 0.14,
			"base_weather": 0.0,
		}),
		"pedestal_grey": _make_granito_mat(grey_ramp, {
			"rough": 0.88,
			"spec": 0.08,
			"bump": 0.06,
			"chip_thresh": 0.93,
			"chip_amp": 0.06,
			"tone_bias": 0.50,
			"cloud_amp": 0.10,
			"base_weather": 0.35,
		}),
		"under_concrete": _make_granito_mat(under_grey_ramp, {
			"rough": 0.92,
			"spec": 0.06,
			"bump": 0.09,
			"chip_thresh": 0.94,
			"chip_amp": 0.10,
			"tone_bias": 0.48,
			"cloud_amp": 0.14,
			"base_weather": 0.0,
		}),
	}
	return mats


func _rounded_rect_ring(hx: float, hz: float, r: float, y: float, segs: int = 6) -> Array[Vector3]:
	var cr: float = clampf(r, 0.002, minf(hx, hz) - 0.004)
	var pts: Array[Vector3] = []

	var c_fr := Vector2(hx - cr, hz - cr)
	for i: int in range(segs + 1):
		var ang: float = (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector3(c_fr.x + cos(ang) * cr, y, c_fr.y + sin(ang) * cr))

	var c_fl := Vector2(-hx + cr, hz - cr)
	for i: int in range(segs + 1):
		var ang: float = PI * 0.5 + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector3(c_fl.x + cos(ang) * cr, y, c_fl.y + sin(ang) * cr))

	var c_bl := Vector2(-hx + cr, -hz + cr)
	for i: int in range(segs + 1):
		var ang: float = PI + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector3(c_bl.x + cos(ang) * cr, y, c_bl.y + sin(ang) * cr))

	var c_br := Vector2(hx - cr, -hz + cr)
	for i: int in range(segs + 1):
		var ang: float = PI * 1.5 + (PI * 0.5) * (float(i) / float(segs))
		pts.append(Vector3(c_br.x + cos(ang) * cr, y, c_br.y + sin(ang) * cr))

	return pts


func _loft_rings(
	b: Builder,
	key: String,
	ring_a: Array[Vector3],
	ring_b: Array[Vector3],
	lo: Color,
	hi: Color,
	outward: bool = true,
	y_dir: float = 0.0
) -> void:
	var n: int = ring_a.size()
	if n == 0 or n != ring_b.size():
		return
	for i: int in range(n):
		var j: int = (i + 1) % n
		var a0: Vector3 = ring_a[i]
		var a1: Vector3 = ring_a[j]
		var b0: Vector3 = ring_b[i]
		var b1: Vector3 = ring_b[j]
		var e_h: Vector3 = a1 - a0
		var e_v: Vector3 = b0 - a0
		if e_h.length_squared() < 1e-10 and (b1 - b0).length_squared() < 1e-10:
			continue
		var ref_h: Vector3 = e_h if e_h.length_squared() >= 1e-10 else (b1 - b0)
		var ref_v: Vector3 = e_v if e_v.length_squared() >= 1e-10 else (b1 - a1)
		var fn: Vector3 = ref_h.cross(ref_v)
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		if absf(y_dir) > 0.5:
			if fn.y * y_dir < 0.0:
				fn = -fn
		else:
			var mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
			var rad := Vector3(mid.x, 0.0, mid.z)
			if rad.length_squared() > 1e-8:
				var dot_out: float = fn.dot(rad)
				if (outward and dot_out < 0.0) or (not outward and dot_out > 0.0):
					fn = -fn
		b.quad(key, a0, a1, b1, b0, fn, lo, hi)


func _cap_ring_fan(
	b: Builder,
	key: String,
	ring: Array[Vector3],
	center_pt: Vector3,
	normal_dir: Vector3,
	edge_col: Color,
	center_col: Color
) -> void:
	var n: int = ring.size()
	var n_norm: Vector3 = normal_dir.normalized()
	for i: int in range(n):
		var j: int = (i + 1) % n
		if ring[i].distance_squared_to(ring[j]) < 1e-10:
			continue
		b.tri(key, [ring[i], ring[j], center_pt], [n_norm, n_norm, n_norm], Builder.NO_UV, [edge_col, edge_col, center_col])


## Lăng trụ mặt cắt hình chữ nhật vát 4 cạnh đứng theo trục X (x0..x1), tiết diện YZ thay đổi từ y0 -> y1.
## Hỗ trợ chuyển tiếp độ dày theo X (hx0 -> hx1) giữa đáy và đỉnh để tạo bậc cổ đế & cổ cột vát mịn.
func _add_sculpted_band(
	b: Builder,
	key: String,
	cx: float,
	hx0: float,
	hx1: float,
	y0: float,
	y1: float,
	z0_a: float,
	z0_b: float,
	z1_a: float,
	z1_b: float,
	col_lo: Color,
	col_hi: Color,
	cap_bot: bool,
	cap_top: bool,
	edge_chamfer: float = 0.006
) -> void:
	var za0: float = minf(z0_a, z0_b)
	var zb0: float = maxf(z0_a, z0_b)
	var za1: float = minf(z1_a, z1_b)
	var zb1: float = maxf(z1_a, z1_b)

	var ch0_a: float = 0.0 if absf(za0) < 0.001 else minf(edge_chamfer, minf(hx0 * 0.35, (zb0 - za0) * 0.25))
	var ch0_b: float = 0.0 if absf(zb0) < 0.001 else minf(edge_chamfer, minf(hx0 * 0.35, (zb0 - za0) * 0.25))
	var ch1_a: float = 0.0 if absf(za1) < 0.001 else minf(edge_chamfer, minf(hx1 * 0.35, (zb1 - za1) * 0.25))
	var ch1_b: float = 0.0 if absf(zb1) < 0.001 else minf(edge_chamfer, minf(hx1 * 0.35, (zb1 - za1) * 0.25))

	# 8 điểm vòng tiết diện chữ nhật vát 4 góc tại y0 và y1 (cùng thứ tự vòng ngược chiều kim đồng hồ trong mặt phẳng XZ)
	var r0: Array[Vector3] = [
		Vector3(cx + hx0, y0, zb0 - ch0_b),
		Vector3(cx + hx0 - ch0_b, y0, zb0),
		Vector3(cx - hx0 + ch0_b, y0, zb0),
		Vector3(cx - hx0, y0, zb0 - ch0_b),
		Vector3(cx - hx0, y0, za0 + ch0_a),
		Vector3(cx - hx0 + ch0_a, y0, za0),
		Vector3(cx + hx0 - ch0_a, y0, za0),
		Vector3(cx + hx0, y0, za0 + ch0_a),
	]
	var r1: Array[Vector3] = [
		Vector3(cx + hx1, y1, zb1 - ch1_b),
		Vector3(cx + hx1 - ch1_b, y1, zb1),
		Vector3(cx - hx1 + ch1_b, y1, zb1),
		Vector3(cx - hx1, y1, zb1 - ch1_b),
		Vector3(cx - hx1, y1, za1 + ch1_a),
		Vector3(cx - hx1 + ch1_a, y1, za1),
		Vector3(cx + hx1 - ch1_a, y1, za1),
		Vector3(cx + hx1, y1, za1 + ch1_a),
	]

	var center_z: float = (za0 + zb0 + za1 + zb1) * 0.25
	var center_y: float = (y0 + y1) * 0.5
	var center_ref := Vector3(cx, center_y, center_z)

	for i: int in range(8):
		var j: int = (i + 1) % 8
		var a0: Vector3 = r0[i]
		var a1: Vector3 = r0[j]
		var b0: Vector3 = r1[i]
		var b1: Vector3 = r1[j]
		var eh: Vector3 = a1 - a0
		var ev: Vector3 = b0 - a0
		if eh.length_squared() < 1e-10 and (b1 - b0).length_squared() < 1e-10:
			continue
		var ref_h: Vector3 = eh if eh.length_squared() >= 1e-10 else (b1 - b0)
		var ref_v: Vector3 = ev if ev.length_squared() >= 1e-10 else (b1 - a1)
		var fn: Vector3 = ref_h.cross(ref_v)
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		var face_mid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
		var out_ref := Vector3(face_mid.x - center_ref.x, 0.0, face_mid.z - center_ref.z)
		if out_ref.length_squared() > 1e-10 and fn.dot(out_ref) < 0.0:
			fn = -fn
		b.quad(key, a0, a1, b1, b0, fn, col_lo, col_hi)

	if cap_bot and (zb0 - za0) > 1e-5:
		_cap_ring_fan(b, key, r0, Vector3(cx, y0, (za0 + zb0) * 0.5), Vector3.DOWN, col_lo, col_lo)
	if cap_top and (zb1 - za1) > 1e-5:
		_cap_ring_fan(b, key, r1, Vector3(cx, y1, (za1 + zb1) * 0.5), Vector3.UP, col_hi, col_hi)


## Thanh dầm ngang chạy dọc trục X (từ x0 -> x1) với tiết diện hình bát giác vát 4 cạnh dọc & độ cao thay đổi (tạo nách vát haunch mượt).
func _add_x_chamfered_beam(
	b: Builder,
	key: String,
	x0: float,
	x1: float,
	y_mid: float,
	hy0: float,
	hy1: float,
	hz0: float,
	hz1: float,
	col_lo: Color,
	col_hi: Color,
	cap_ends: bool = false,
	ch: float = 0.005
) -> void:
	var c0: float = minf(ch, minf(hy0 * 0.35, hz0 * 0.35))
	var c1: float = minf(ch, minf(hy1 * 0.35, hz1 * 0.35))
	var r0: Array[Vector3] = [
		Vector3(x0, y_mid - hy0, -hz0 + c0),
		Vector3(x0, y_mid - hy0, hz0 - c0),
		Vector3(x0, y_mid - hy0 + c0, hz0),
		Vector3(x0, y_mid + hy0 - c0, hz0),
		Vector3(x0, y_mid + hy0, hz0 - c0),
		Vector3(x0, y_mid + hy0, -hz0 + c0),
		Vector3(x0, y_mid + hy0 - c0, -hz0),
		Vector3(x0, y_mid - hy0 + c0, -hz0),
	]
	var r1: Array[Vector3] = [
		Vector3(x1, y_mid - hy1, -hz1 + c1),
		Vector3(x1, y_mid - hy1, hz1 - c1),
		Vector3(x1, y_mid - hy1 + c1, hz1),
		Vector3(x1, y_mid + hy1 - c1, hz1),
		Vector3(x1, y_mid + hy1, hz1 - c1),
		Vector3(x1, y_mid + hy1, -hz1 + c1),
		Vector3(x1, y_mid + hy1 - c1, -hz1),
		Vector3(x1, y_mid - hy1 + c1, -hz1),
	]

	for i: int in range(8):
		var j: int = (i + 1) % 8
		var a0: Vector3 = r0[i]
		var a1: Vector3 = r0[j]
		var b0: Vector3 = r1[i]
		var b1: Vector3 = r1[j]
		var e_yz: Vector3 = a1 - a0
		var e_x: Vector3 = b0 - a0
		var fn: Vector3 = e_yz.cross(e_x)
		if fn.length_squared() < 1e-12:
			continue
		fn = fn.normalized()
		var fmid: Vector3 = (a0 + a1 + b0 + b1) * 0.25
		var rad := Vector3(0.0, fmid.y - y_mid, fmid.z)
		if rad.length_squared() > 1e-10 and fn.dot(rad) < 0.0:
			fn = -fn
		var t_i: float = clampf((fmid.y - (y_mid - maxf(hy0, hy1))) / maxf(0.001, 2.0 * maxf(hy0, hy1)), 0.0, 1.0)
		var fcol: Color = col_lo.lerp(col_hi, t_i)
		b.quad(key, a0, a1, b1, b0, fn, fcol, fcol)

	if cap_ends:
		_cap_ring_fan(b, key, r0, Vector3(x0, y_mid, 0.0), Vector3.LEFT, col_lo, col_hi)
		_cap_ring_fan(b, key, r1, Vector3(x1, y_mid, 0.0), Vector3.RIGHT, col_lo, col_hi)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = _create_materials()
	b.mats = mats

	if round_lidar_variant:
		_build_scan_round_table(b)
		root.add_child(b.commit("BanTronBeLMesh",true))
		return
	var y_top: float = table_height
	var y_slab_bot: float = maxf(0.20, table_height - slab_thickness)
	var leg_x: float = table_length * leg_spacing_ratio

	_build_tabletop_and_underframe(b, y_slab_bot, y_top, leg_x)
	_build_pedestal_leg(b, -leg_x, y_slab_bot)
	_build_pedestal_leg(b, leg_x, y_slab_bot)
	_build_h_stretchers(b, leg_x, y_slab_bot)

	var mi: MeshInstance3D = b.commit("BanDaGranitoMesh", true)
	root.add_child(mi)


# Field frames f840/f855: one pale stone round top over a single flared
# central pedestal. Opt-in variant; the rectangular two-leg catalog asset stays unchanged.
func _table_round_ring(rad: float, y: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 40:
		var a := TAU*i/40.0
		out.append(Vector3(rad*cos(a),y,rad*sin(a)))
	return out

func _build_scan_round_table(b: Builder) -> void:
	var radius := table_length*0.5
	var h := table_height
	var wall := h-slab_thickness
	var lip0 := _table_round_ring(radius-0.009,wall)
	var lip1 := _table_round_ring(radius,wall+0.006)
	var lip2 := _table_round_ring(radius,h-0.006)
	var lip3 := _table_round_ring(radius-0.006,h)
	_loft_rings(b,"granito_edge",lip0,lip1,AO_UNDER,AO_MID)
	_loft_rings(b,"granito_edge",lip1,lip2,AO_MID,AO_HI)
	_loft_rings(b,"granito_edge",lip2,lip3,AO_MID,AO_HI)
	_cap_ring_fan(b,"granito_top",lip3,Vector3.UP*h,Vector3.UP,AO_TOP,AO_HI)
	_cap_ring_fan(b,"under_concrete",lip0,Vector3.UP*wall,Vector3.DOWN,AO_UNDER,AO_UNDER)
	var profile: Array[Vector2] = [Vector2(0.235,0),Vector2(0.248,0.025),Vector2(0.238,0.064),
		Vector2(0.15,0.19),Vector2(0.113,0.30),Vector2(0.116,0.39),Vector2(0.145,0.48),
		Vector2(0.208,wall-0.036),Vector2(0.225,wall)]
	var prev := _table_round_ring(profile[0].x,profile[0].y)
	for i in range(1,profile.size()):
		var next := _table_round_ring(profile[i].x,profile[i].y)
		_loft_rings(b,"pedestal_grey",prev,next,AO_GROUND,AO_HI)
		prev=next

func _build_tabletop_and_underframe(b: Builder, y_bot: float, y_top: float, leg_x: float) -> void:
	var hx: float = table_length * 0.5
	var hz: float = table_depth * 0.5
	var cr: float = clampf(corner_radius, 0.012, minf(hx, hz) * 0.45)
	var bev: float = 0.005

	# 1. Mặt bàn đá mài granito xanh đen bóng bo 4 góc + vát mép trên/dưới (6 phân đoạn/góc mịn)
	var r_bot_in := _rounded_rect_ring(hx - bev, hz - bev, cr - 0.003, y_bot, 6)
	var r_bot_out := _rounded_rect_ring(hx, hz, cr, y_bot + bev, 6)
	var r_top_out := _rounded_rect_ring(hx, hz, cr, y_top - bev, 6)
	var r_top_in := _rounded_rect_ring(hx - bev, hz - bev, cr - 0.003, y_top, 6)

	# Mặt trên đá mài xanh đen bóng (không lóa trắng) & vát mép 45°
	_cap_ring_fan(b, "granito_top", r_top_in, Vector3(0.0, y_top, 0.0), Vector3.UP, AO_TOP.lerp(AO_MID, 0.25), AO_TOP)
	_loft_rings(b, "granito_top", r_top_out, r_top_in, AO_MID, AO_TOP, true)
	# Thành đứng cạnh bàn & vát đáy mép ngoài
	_loft_rings(b, "granito_edge", r_bot_out, r_top_out, AO_UNDER, AO_HI, true)
	_loft_rings(b, "granito_edge", r_bot_in, r_bot_out, AO_UNDER, AO_MID, true)

	# 2. Gầm mặt bàn khép kín hoàn toàn (bottom = true): viền đua ngoài rộng thanh thoát + khung bê tông đỡ gầm thu gọn vào trong
	var apron_inset_x: float = 0.088
	var apron_inset_z: float = 0.066
	var ap_hx: float = maxf(leg_x + 0.064, hx - apron_inset_x)
	var ap_hz: float = maxf(0.175, hz - apron_inset_z)
	var ap_cr: float = maxf(0.012, cr * 0.55)
	var r_under_apron := _rounded_rect_ring(ap_hx, ap_hz, ap_cr, y_bot, 6)

	# Vành đáy phần đua ngoài mặt bàn (hướng xuống Vector3.DOWN)
	_loft_rings(b, "granito_edge", r_under_apron, r_bot_in, AO_UNDER, AO_MID, true, -1.0)

	# Khung gờ đỡ bê tông đúc nổi gọn dưới gầm bàn (y_bot - 0.016 .. y_bot)
	var ap_h: float = 0.016
	var ap_y0: float = y_bot - ap_h
	var r_ap_top := _rounded_rect_ring(ap_hx, ap_hz, ap_cr, y_bot, 6)
	var r_ap_bot := _rounded_rect_ring(ap_hx - 0.006, ap_hz - 0.006, maxf(0.008, ap_cr - 0.004), ap_y0, 6)
	var r_ap_in_bot := _rounded_rect_ring(ap_hx - 0.040, ap_hz - 0.040, maxf(0.006, ap_cr - 0.010), ap_y0, 6)
	var r_ap_in_top := _rounded_rect_ring(ap_hx - 0.044, ap_hz - 0.044, maxf(0.006, ap_cr - 0.010), y_bot - 0.004, 6)

	_loft_rings(b, "under_concrete", r_ap_bot, r_ap_top, AO_UNDER, AO_MID, true)
	_loft_rings(b, "under_concrete", r_ap_in_bot, r_ap_bot, AO_UNDER, AO_MID, true, -1.0)
	_loft_rings(b, "under_concrete", r_ap_in_bot, r_ap_in_top, AO_UNDER, AO_GROUND, false)
	_cap_ring_fan(b, "under_concrete", r_ap_in_top, Vector3(0.0, y_bot - 0.004, 0.0), Vector3.DOWN, AO_UNDER, AO_UNDER)

	# 2 gờ ngàm gối đỡ đầu chân bàn ngay vị trí đặt 2 trụ chân (±leg_x, bottom = true, tránh coplanar với khung apron)
	var saddle_y0: float = y_bot - 0.024
	var saddle_y1: float = y_bot - 0.004
	var saddle_h: float = saddle_y1 - saddle_y0
	var saddle_y: float = (saddle_y0 + saddle_y1) * 0.5
	var saddle_z: float = minf((ap_hz - 0.012) * 2.0, 0.420)
	for sx: float in [-1.0, 1.0]:
		b.box(
			"pedestal_grey",
			Transform3D(Basis(), Vector3(sx * leg_x, saddle_y, 0.0)),
			Vector3(0.110, saddle_h, saddle_z),
			AO_UNDER,
			AO_MID,
			true
		)


func _build_pedestal_leg(b: Builder, cx: float, y_slab_bot: float) -> void:
	var h_leg: float = y_slab_bot - 0.020
	var sy: float = h_leg / 0.575
	var z_scale: float = clampf(table_depth / 0.58, 0.72, 1.35)

	var core_hx: float = 0.035
	var plinth_hx: float = 0.044
	var cap_hx: float = 0.043

	# 1. Đế chân vòm tiếp đất y = 0.0 (2 bàn chân trước/sau + vòm cong thoát nước giữa, bottom = true)
	var arch_levels: Array = [
		[0.000, 0.098 * z_scale, 0.224 * z_scale],
		[0.015 * sy, 0.090 * z_scale, 0.224 * z_scale],
		[0.028 * sy, 0.068 * z_scale, 0.222 * z_scale],
		[0.038 * sy, 0.034 * z_scale, 0.220 * z_scale],
		[0.045 * sy, 0.000, 0.218 * z_scale],
	]

	for i: int in range(arch_levels.size() - 1):
		var lv0: Array = arch_levels[i]
		var lv1: Array = arch_levels[i + 1]
		var y0: float = float(lv0[0])
		var y1: float = float(lv1[0])
		var zi0: float = float(lv0[1])
		var zo0: float = float(lv0[2])
		var zi1: float = float(lv1[1])
		var zo1: float = float(lv1[2])
		var col0: Color = AO_GROUND.lerp(AO_MID, float(i) / float(arch_levels.size() - 1))
		var col1: Color = AO_GROUND.lerp(AO_MID, float(i + 1) / float(arch_levels.size() - 1))
		var is_bottom: bool = (i == 0)

		_add_sculpted_band(
			b, "pedestal_grey", cx, plinth_hx, plinth_hx,
			y0, y1, zi0, zo0, zi1, zo1,
			col0, col1, is_bottom, false, 0.005
		)
		_add_sculpted_band(
			b, "pedestal_grey", cx, plinth_hx, plinth_hx,
			y0, y1, -zo0, -zi0, -zo1, -zi1,
			col0, col1, is_bottom, false, 0.005
		)

	# 2. Cổ giật vát mượt từ chân đế plinth_hx -> thân trụ core_hx (y = 0.045..0.066 * sy)
	_add_sculpted_band(
		b, "pedestal_grey", cx, plinth_hx, plinth_hx,
		0.045 * sy, 0.055 * sy, -0.218 * z_scale, 0.218 * z_scale, -0.214 * z_scale, 0.214 * z_scale,
		AO_MID, AO_MID.lerp(AO_HI, 0.25), false, false, 0.006
	)
	_add_sculpted_band(
		b, "pedestal_grey", cx, plinth_hx, core_hx,
		0.055 * sy, 0.068 * sy, -0.214 * z_scale, 0.214 * z_scale, -0.198 * z_scale, 0.198 * z_scale,
		AO_MID.lerp(AO_HI, 0.25), AO_MID.lerp(AO_HI, 0.40), false, false, 0.007
	)

	# 3. Thân trụ đá uốn cong đồng hồ cát thuôn eo vát cạnh mềm (y = 0.068..0.526 * sy)
	var shaft_profile: Array = [
		[0.068 * sy, 0.198 * z_scale],
		[0.098 * sy, 0.178 * z_scale],
		[0.145 * sy, 0.152 * z_scale],
		[0.205 * sy, 0.132 * z_scale],
		[0.268 * sy, 0.121 * z_scale],
		[0.318 * sy, 0.119 * z_scale],
		[0.374 * sy, 0.126 * z_scale],
		[0.432 * sy, 0.145 * z_scale],
		[0.484 * sy, 0.172 * z_scale],
		[0.526 * sy, 0.196 * z_scale],
	]

	for i: int in range(shaft_profile.size() - 1):
		var p0: Array = shaft_profile[i]
		var p1: Array = shaft_profile[i + 1]
		var y0: float = float(p0[0])
		var y1: float = float(p1[0])
		var z0: float = float(p0[1])
		var z1: float = float(p1[1])
		var t0: float = float(i) / float(shaft_profile.size() - 1)
		var t1: float = float(i + 1) / float(shaft_profile.size() - 1)
		var col0: Color = AO_MID.lerp(AO_HI, 0.35 + 0.50 * t0)
		var col1: Color = AO_MID.lerp(AO_HI, 0.35 + 0.50 * t1)
		_add_sculpted_band(
			b, "pedestal_grey", cx, core_hx, core_hx,
			y0, y1, -z0, z0, -z1, z1,
			col0, col1, false, false, 0.008
		)

	# 4. Cổ loe vát mượt + gờ chỉ phào cổ cột tinh tế lên đầu cột đỡ mặt bàn (y = 0.524 * sy .. y_slab_bot - 0.020)
	var y_cap0: float = 0.526 * sy
	var y_cap_m0: float = 0.542 * sy
	var y_cap_m1: float = 0.556 * sy
	var y_cap2: float = y_slab_bot - 0.020
	var z_cap0: float = 0.196 * z_scale
	var z_cap_m: float = 0.214 * z_scale
	var z_cap1: float = 0.210 * z_scale

	_add_sculpted_band(
		b, "pedestal_grey", cx, core_hx, cap_hx + 0.003,
		y_cap0, y_cap_m0, -z_cap0, z_cap0, -z_cap_m, z_cap_m,
		AO_UNDER, AO_MID, false, false, 0.007
	)
	_add_sculpted_band(
		b, "pedestal_grey", cx, cap_hx + 0.003, cap_hx,
		y_cap_m0, y_cap_m1, -z_cap_m, z_cap_m, -z_cap1, z_cap1,
		AO_MID, AO_HI, false, false, 0.006
	)
	_add_sculpted_band(
		b, "pedestal_grey", cx, cap_hx, cap_hx,
		y_cap_m1, y_cap2, -z_cap1, z_cap1, -z_cap1, z_cap1,
		AO_MID, AO_MID, false, true, 0.006
	)


func _build_h_stretchers(b: Builder, leg_x: float, y_slab_bot: float) -> void:
	var h_leg: float = y_slab_bot - 0.020
	var sy: float = h_leg / 0.575
	var leg_inner_x: float = leg_x - 0.032 # chui sâu 3mm vào thân trụ (core_hx = 0.035)
	var haunch_len: float = 0.056

	# 1. Thanh giằng ngang chữ H vát cạnh 4 góc + 2 nách vát loe mượt (haunch) nối vào 2 trụ chân (bottom = true)
	var str_y: float = 0.175 * sy
	var str_hy: float = 0.034 * sy
	var str_hz: float = 0.026
	var haunch_hy: float = 0.046 * sy
	var haunch_hz: float = 0.032

	var x_mid_l: float = -leg_inner_x + haunch_len
	var x_mid_r: float = leg_inner_x - haunch_len
	if x_mid_r > x_mid_l + 0.02:
		# Nách trái (-leg_inner_x -> x_mid_l)
		_add_x_chamfered_beam(
			b, "pedestal_grey", -leg_inner_x, x_mid_l,
			str_y, haunch_hy, str_hy, haunch_hz, str_hz,
			AO_UNDER, AO_HI, false, 0.005
		)
		# Thân thanh giằng giữa (x_mid_l -> x_mid_r)
		_add_x_chamfered_beam(
			b, "pedestal_grey", x_mid_l, x_mid_r,
			str_y, str_hy, str_hy, str_hz, str_hz,
			AO_UNDER, AO_HI, false, 0.005
		)
		# Nách phải (x_mid_r -> +leg_inner_x)
		_add_x_chamfered_beam(
			b, "pedestal_grey", x_mid_r, leg_inner_x,
			str_y, str_hy, haunch_hy, str_hz, haunch_hz,
			AO_UNDER, AO_HI, false, 0.005
		)
	else:
		_add_x_chamfered_beam(
			b, "pedestal_grey", -leg_inner_x, leg_inner_x,
			str_y, str_hy, str_hy, str_hz, str_hz,
			AO_UNDER, AO_HI, false, 0.005
		)

	# Đầu chốt mộng khóa thanh giằng H nhô tinh tế 8mm ra mặt ngoài trụ chân (±X)
	for sx: float in [-1.0, 1.0]:
		var x_a: float = sx * (leg_x + 0.033)
		var x_b: float = sx * (leg_x + 0.043)
		_add_x_chamfered_beam(
			b, "pedestal_grey", minf(x_a, x_b), maxf(x_a, x_b),
			str_y, 0.026 * sy, 0.026 * sy, 0.020, 0.020,
			AO_UNDER, AO_HI, true, 0.004
		)

	# 2. Thanh xà ngang mảnh đỡ sát gầm mặt bàn (tuck gọn trong khung apron, y_slab_bot - 0.048 .. y_slab_bot - 0.004, bottom = true)
	var top_beam_y0: float = y_slab_bot - 0.048 * sy
	var top_beam_y1: float = y_slab_bot - 0.004
	var top_beam_hy: float = maxf(0.016, (top_beam_y1 - top_beam_y0) * 0.5)
	var top_beam_y: float = (top_beam_y0 + top_beam_y1) * 0.5
	_add_x_chamfered_beam(
		b, "pedestal_grey", -leg_inner_x, leg_inner_x,
		top_beam_y, top_beam_hy, top_beam_hy, 0.028, 0.028,
		AO_UNDER, AO_MID, false, 0.004
	)
