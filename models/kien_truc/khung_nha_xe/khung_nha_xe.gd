@tool
extends "res://hd2d/core/gen.gd"
## Khung Nhà Xe Mái Tôn Liền Mạch 3 Đoạn Polyline (Bắc -> Xiên ĐB -> Đông) (1 u = 1 m = 32 texels).
## Gốc Origin (0, 0, 0) ứng với tọa độ thế giới (+30.70, 0.0, -15.80).
## Nâng cấp Vòng 2/3 bám sát thực địa `3a76705be9` (`s015, s018, s029, s030, s031, s032, s037, s041, s042`):
## - Giữ nguyên 100% mái liền mạch 3 đoạn cắt vát miter tại P1, P2 và khe hở >= 1.17..1.80 m tách khỏi mái Tòa chữ U.
## - Bó vỉa bê tông liền khối sơn vàng cam (`bo_via_son_vang`, `course = 0.0`), vát mép 45° hai cạnh trên & bịt vát 2 đầu mút;
##   cửa vào đầu hồi P0, P3 mở thoáng không thanh cam chắn ngang, bản dốc bê tông xám nối phẳng xuống `y = 0.028` (`s015`).
## - Mặt sàn bê tông chia lưới trực tiếp tại từng bước cột `seg_s_perp` (dùng chung đỉnh 100%, 0% Z-fighting đứt nét khe co giãn),
##   có hạt xoa nền 32 texels/u & AO chân bó vỉa cả trong lòng sàn lẫn ngoài thảm cỏ.
## - Bồn đất/cỏ Tây dãy Đông dùng shader hữu cơ 32 texels/u (`nen_bon_dat_co_dong`): đất cát lá khô ấm chuyển dither pixel-art
##   mượt vào cỏ xanh ô-liu (khử sạch viền đen Voronoi & khung răng cưa).
## - Bệ đế trụ bê tông vuông `0.285 × 0.285 × 0.215 m` chạm đất `y = 0.0` ôm chùm hai bên bó vỉa; bản mã thép tròn 12 cạnh,
##   4 gân tam giác chữ thập, 4 bu lông góc chéo; thân cột ống 12 cạnh sơn kem xám (`cot_thep_son_kem`, `pattern = 11`) chạy
##   xuyên suốt lên đỡ thanh kèo mái với gradient gỉ chân cột mượt 0% ngấn cắt ngang.
## - Giàn dọc Warren hàng trong có thanh đứng mọi nút `\|/|\|/` (`0.27 m`), hàng ngoài chữ V thoáng `/\/\/\` (`0.225 m`);
##   bản mã dẹt mỏng phẳng sườn; vì kèo ngang 4 khoang chuẩn `/|\`, chạc chữ V trên đỉnh cột trong, 7 bát chữ L đỡ xà gồ,
##   giằng gió chéo chữ X dưới mái, diềm đầu hồi liền 1 nhịp không vạch 1/4 & 7 xà gồ miter tách khe an toàn khỏi nẹp miter P1/P2.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

const ORIGIN_WORLD_XZ := Vector2(30.70, -15.80)

# Tọa độ hàng rào thực địa (`khung_cong_hang_rao.gd`) để căn Dãy Xiên ĐB song song sát rào
const FENCE_NE_WORLD := Vector2(62.9, -36.1)
const FENCE_EBEND_WORLD := Vector2(82.9, 2.6)
const DIAG_FENCE_CLEARANCE := 3.08 # Khoảng cách tâm Xiên ĐB tới tim rào (~0.62 m từ mép mái -> tim rào)

const NORTH_START_WORLD := Vector2(-7.90, -31.40)
const EAST_END_WORLD := Vector2(67.35, 1.80)

# Tọa độ tiếp giáp bồn đất Tây dãy Đông khớp khít `khung_san_duong.gd`
const PLANTER_X_WEST_WORLD := 62.20
const PLANTER_Z_NORTH_WORLD := -24.80

const SHED_METAL_CODE := """shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.45);
uniform vec3 c1 : source_color = vec3(0.60);
uniform vec3 c2 : source_color = vec3(0.75);
uniform vec3 c3 : source_color = vec3(0.90);
uniform float texel = 32.0;
uniform float rough = 0.44;
uniform float spec = 0.52;
uniform float bump = 0.28;

varying vec3 wpos;
varying vec3 wnrm;
varying float mode_flat;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	mode_flat = UV2.x;
}

vec2 pat_metal(vec2 t, float is_flat) {
	if (is_flat > 0.5) {
		float seam_x = mod(t.x + 32.0, 64.0);
		float n = vnoise(t * vec2(0.07, 0.18)) * 0.5 + (hash12(t) - 0.5) * 0.04;
		float v = 0.65 + (n - 0.25) * 0.20;
		float h = 0.55 + n * 0.08;
		if (seam_x < 1.0) {
			v -= 0.20;
			h = 0.18;
		} else if (seam_x < 2.0) {
			v += 0.10;
			h = 0.80;
		}
		return vec2(clamp(v, 0.0, 0.99), h);
	}
	float lx = mod(t.x, 5.0);
	float wave = 0.5 - 0.5 * cos(lx * 1.256637);
	float grit = (vnoise(t * vec2(0.05, 0.03)) - 0.5) * 0.035 + (hash12(t) - 0.5) * 0.012;
	float v = 0.44 + wave * 0.44 + grit;
	float h = wave;
	float sheet_seam = mod(t.x + 15.0, 30.0);
	if (sheet_seam < 1.0) {
		v -= 0.15;
		h *= 0.55;
	}
	float lap_y = mod(t.y + 22.0, 44.0);
	if (lap_y < 1.0) {
		v -= 0.10;
		h *= 0.45;
	} else if (lap_y < 2.0) {
		v += 0.05;
	}
	return vec2(clamp(v, 0.0, 0.99), h);
}

void cotangent_uv(vec3 N, vec3 p, vec2 uv, out vec3 T, out vec3 B) {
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
	vec2 t = floor(UV * texel);
	vec2 p = pat_metal(t, mode_flat);
	vec2 px = pat_metal(t + vec2(1.0, 0.0), mode_flat);
	vec2 py = pat_metal(t + vec2(0.0, 1.0), mode_flat);
	float big = vnoise(wpos.xz * 0.09 + wpos.y * 0.06);
	vec3 col = ramp4(p.x + (big - 0.5) * 0.05, c0, c1, c2, c3) * COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.30);
	ROUGHNESS = mix(rough, 0.15, wet);
	SPECULAR = spec;
	vec3 T;
	vec3 B;
	cotangent_uv(NORMAL, VERTEX, UV, T, B);
	NORMAL = normalize(NORMAL - (T * (px.y - p.y) + B * (py.y - p.y)) * bump * 0.6);
}
"""

const SHED_AO_CODE := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.96;
	SPECULAR = 0.02;
	float nz = (hash12(floor(wpos.xz * 32.0)) - 0.5) * 0.08;
	ALPHA = clamp(COLOR.a * (1.0 + nz), 0.0, 1.0);
}
"""

const SHED_WALL_CODE := """shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec3 c0 : source_color = vec3(0.42, 0.41, 0.38);
uniform vec3 c1 : source_color = vec3(0.51, 0.50, 0.46);
uniform vec3 c2 : source_color = vec3(0.60, 0.58, 0.54);
uniform vec3 c3 : source_color = vec3(0.69, 0.67, 0.63);
uniform float texel = 32.0;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	float horiz_u = (abs(wnrm.x) > abs(wnrm.z)) ? wpos.z : wpos.x;
	vec2 t = floor(vec2(horiz_u, wpos.y) * texel);
	float course_h = 8.0;
	float block_w = 16.0;
	float row = floor(t.y / course_h);
	float ly = mod(t.y, course_h);
	float lx = mod(t.x + mod(row, 2.0) * (block_w * 0.5), block_w);
	float seam = (ly < 1.0 || lx < 1.0) ? 1.0 : 0.0;

	float stain = fbm(vec2(horiz_u * 0.45, wpos.y * 0.9)) * 0.35 + (vnoise(t * 0.08) - 0.5) * 0.25 + (hash12(t) - 0.5) * 0.08;
	float base_damp = smoothstep(0.0, 0.42, wpos.y);
	float top_drip = 1.0 - smoothstep(1.12, 1.36, wpos.y);
	float v = 0.54 + stain - (1.0 - base_damp) * 0.24 - (1.0 - top_drip) * 0.14;
	if (seam > 0.5) {
		v -= 0.26;
	}
	vec3 col = ramp4(clamp(v, 0.0, 0.99), c0, c1, c2, c3) * COLOR.rgb;
	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * (1.0 - wet * 0.30);
	ROUGHNESS = mix(0.91, 0.28, wet);
	SPECULAR = 0.10;
}
"""

const SHED_LED_CODE := """shader_type spatial;
render_mode unshaded, cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	ALBEDO = vec3(1.0, 1.0, 1.0) * 1.45;
}
"""

const SHED_PLANTER_CODE := """shader_type spatial;
render_mode cull_back;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform vec2 bed_size = vec2(2.32, 21.03);
uniform vec3 s0 : source_color = vec3(0.23, 0.16, 0.11);
uniform vec3 s1 : source_color = vec3(0.33, 0.23, 0.15);
uniform vec3 s2 : source_color = vec3(0.45, 0.31, 0.20);
uniform vec3 s3 : source_color = vec3(0.57, 0.40, 0.26);
uniform vec3 g0 : source_color = vec3(0.196, 0.235, 0.137);
uniform vec3 g1 : source_color = vec3(0.247, 0.294, 0.169);
uniform vec3 g2 : source_color = vec3(0.302, 0.353, 0.204);
uniform vec3 g3 : source_color = vec3(0.353, 0.408, 0.239);

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}

	float d_min = clamp(UV.x, 0.0, 2.0);
	float wall_ao = mix(0.80, 1.0, smoothstep(0.0, 0.18, d_min));

	vec2 t = floor(wpos.xz * 32.0);

	float v_tex = 0.52 + (vnoise(t * 0.16) - 0.5) * 0.34 + (hash12(t) - 0.5) * 0.12;
	float big = (vnoise(wpos.xz * 0.14) - 0.5) * 0.12;
	float leaf_fleck = hash12(t + vec2(31.0, 17.0));

	vec3 soil_col = ramp4(clamp(v_tex + big, 0.0, 0.99), s0, s1, s2, s3);

	float leaf_n = vnoise(t * 0.26);
	float leaf_h = hash12(floor(t * 0.5));
	float leaf_gate = smoothstep(0.44, 0.66, leaf_n + (leaf_h - 0.5) * 0.22);
	vec3 leaf_warm = vec3(0.62, 0.43, 0.25);
	vec3 leaf_damp = vec3(0.17, 0.12, 0.08);
	vec3 leaf_col = mix(leaf_damp, leaf_warm, clamp(leaf_h * 0.62 + v_tex * 0.48, 0.0, 1.0));
	soil_col = mix(soil_col, leaf_col, leaf_gate * 0.72);

	if (leaf_fleck > 0.88) {
		soil_col = mix(soil_col, leaf_warm * 1.06, 0.55);
	} else if (leaf_fleck < 0.10) {
		soil_col = mix(soil_col, leaf_damp, 0.50);
	}

	vec3 col = soil_col;

	float moss_gate = step(0.28, UV.x) * step(0.74, vnoise(wpos.xz * 0.65));
	float moss_n = hash12(t + vec2(13.0, 7.0));
	if (moss_gate > 0.5 && moss_n > 0.86) {
		vec3 moss_col = ramp4(clamp(v_tex + big, 0.0, 0.99), g0, g1, g2, g3);
		col = mix(col, moss_col, 0.30);
	}

	float wet = wetness * (0.5 + 0.5 * clamp(wnrm.y, 0.0, 1.0));
	ALBEDO = col * COLOR.rgb * wall_ao * (1.0 - wet * 0.30);
	ROUGHNESS = mix(0.92, 0.24, wet);
	SPECULAR = 0.09;

	float hx = 0.52 + (vnoise((t + vec2(1.0, 0.0)) * 0.16) - 0.5) * 0.34 + (hash12(t + vec2(1.0, 0.0)) - 0.5) * 0.12;
	float hy = 0.52 + (vnoise((t + vec2(0.0, 1.0)) * 0.16) - 0.5) * 0.34 + (hash12(t + vec2(0.0, 1.0)) - 0.5) * 0.12;
	vec3 dp1 = dFdx(VERTEX);
	vec3 dp2 = dFdy(VERTEX);
	vec2 duv1 = dFdx(wpos.xz);
	vec2 duv2 = dFdy(wpos.xz);
	vec3 dp2p = cross(dp2, NORMAL);
	vec3 dp1p = cross(NORMAL, dp1);
	vec3 T = dp2p * duv1.x + dp1p * duv2.x;
	vec3 B = dp2p * duv1.y + dp1p * duv2.y;
	float invm = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-12));
	NORMAL = normalize(NORMAL - (T * (hx - v_tex) + B * (hy - v_tex)) * invm * 0.09);
}
"""

static func clear_caches() -> void:
	pass

@export var width_north: float = 4.50:
	set(v):
		width_north = clampf(v, 2.40, 10.0)
		_queue()
@export var width_diag: float = 4.50:
	set(v):
		width_diag = clampf(v, 2.40, 10.0)
		_queue()
@export var width_east: float = 5.40:
	set(v):
		width_east = clampf(v, 2.40, 10.0)
		_queue()
@export var y_in: float = 3.12:
	set(v):
		y_in = clampf(v, 2.20, 5.00)
		_queue()
@export var y_out: float = 2.52:
	set(v):
		y_out = clampf(v, 2.00, 4.50)
		_queue()
@export var roof_thickness: float = 0.036:
	set(v):
		roof_thickness = clampf(v, 0.02, 0.12)
		_queue()
@export var roof_overhang: float = 0.24:
	set(v):
		roof_overhang = clampf(v, 0.05, 0.80)
		_queue()
@export var fascia_height: float = 0.15:
	set(v):
		fascia_height = clampf(v, 0.06, 0.35)
		_queue()
@export var fascia_thickness: float = 0.045:
	set(v):
		fascia_thickness = clampf(v, 0.02, 0.10)
		_queue()
@export var column_radius: float = 0.043:
	set(v):
		column_radius = clampf(v, 0.03, 0.15)
		_queue()
@export var column_step: float = 4.50:
	set(v):
		column_step = clampf(v, 2.20, 8.00)
		_queue()
@export var slab_height: float = 0.035:
	set(v):
		slab_height = clampf(v, 0.02, 0.30)
		_queue()
@export var curb_height: float = 0.14:
	set(v):
		curb_height = clampf(v, 0.05, 0.35)
		_queue()
@export var curb_width: float = 0.18:
	set(v):
		curb_width = clampf(v, 0.10, 0.45)
		_queue()


func _init() -> void:
	add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var r := Rect2(-38.65, -18.10, 78.30, 35.75)
	if is_inside_tree():
		return _xz_bounds(r)
	var xf: Transform3D = transform
	var out := Rect2()
	for i in 4:
		var c: Vector2 = r.position + r.size * Vector2(i & 1, i >> 1)
		var p: Vector3 = xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func _v3(xz: Vector2, y: float) -> Vector3:
	return Vector3(xz.x, y, xz.y)


func _intersect_lines_2d(p1: Vector2, d1: Vector2, p2: Vector2, d2: Vector2) -> Vector2:
	var det: float = d1.x * d2.y - d1.y * d2.x
	if absf(det) < 1e-5:
		return (p1 + p2) * 0.5
	var diff: Vector2 = p2 - p1
	var t: float = (diff.x * d2.y - diff.y * d2.x) / det
	return p1 + d1 * t


## Tạo bảng vật liệu cục bộ (copy từ `Palette.materials()`, không mutate cache dùng chung) + cập nhật mã shader mới nhất.
func _build_shed_materials() -> Dictionary:
	var base_mats: Dictionary = Palette.materials()
	var mats: Dictionary = base_mats.duplicate()

	mats["bo_via_son_vang"] = Palette._cmat(["#5d5a54", "#726e67", "#87837a", "#9c978d"], {"joint_step": 0.0, "agg_strength": 0.02, "rough": 0.89, "spec": 0.14, "bump": 0.10})
	mats["bo_via_bon_dong"] = Palette._cmat(["#4c4843", "#615c56", "#77716a", "#8d867e"], {"joint_step": 0.0, "agg_strength": 0.024, "rough": 0.89, "spec": 0.14, "bump": 0.14})
	mats["nen_be_tong_nha_xe"] = Palette._cmat(["#78736b", "#8e887f", "#a39d93", "#b8b2a7"], {"joint_step": 0.0, "agg_strength": 0.018, "rough": 0.89, "spec": 0.14, "bump": 0.08})
	mats["khe_co_gian_san"] = Palette._smat(11, ["#4b4945", "#5a5752", "#68655f", "#77746d"], {"rough": 0.92, "spec": 0.08, "bump": 0.02})

	# Thép ống cột & giàn kèo dùng `pattern = 11` sơn kim loại mịn, xám nguội (0% vết loang đen)
	mats["cot_thep_son_kem"] = Palette._smat(11, ["#5c6066", "#71767d", "#878c93", "#9da2a8"], {"rough": 0.44, "spec": 0.54, "bump": 0.02})
	mats["thep_xam_am"] = Palette._smat(11, ["#54585e", "#696e75", "#7f848c", "#969ba3"], {"rough": 0.45, "spec": 0.52, "bump": 0.02})
	mats["thep_gi_am"] = Palette._smat(11, ["#4d4a48", "#63605d", "#7a7774", "#918e8a"], {"rough": 0.56, "spec": 0.38, "bump": 0.03})
	mats["thep_xa_go"] = Palette._smat(11, ["#626870", "#7d848d", "#99a1ab", "#b7bfc9"], {"rough": 0.40, "spec": 0.60, "bump": 0.02})
	mats["thep_luoi_b40_toi"] = Palette._smat(11, ["#1c2024", "#272c32", "#343a42", "#424952"], {"rough": 0.42, "spec": 0.54, "bump": 0.02})

	var led_sh := Shader.new()
	led_sh.code = SHED_LED_CODE
	var sm_led := ShaderMaterial.new()
	sm_led.shader = led_sh
	mats["den_tuyp_trang"] = sm_led

	mats["tuong_gach_thap"] = Palette._smat(11, ["#4a2c24", "#5b372d", "#6c4235", "#7c4d3e"], {"rough": 0.88, "spec": 0.14, "bump": 0.06})
	mats["ngoi_coping_do"] = Palette._smat(11, ["#481b16", "#63261f", "#7f332a", "#9c4237"], {"rough": 0.26, "spec": 0.65, "bump": 0.03})

	var wall_sh := Shader.new()
	wall_sh.code = SHED_WALL_CODE
	var sm_wall := ShaderMaterial.new()
	sm_wall.shader = wall_sh
	sm_wall.set_shader_parameter("c0", Color("#6b6962"))
	sm_wall.set_shader_parameter("c1", Color("#827f76"))
	sm_wall.set_shader_parameter("c2", Color("#98958b"))
	sm_wall.set_shader_parameter("c3", Color("#aeaaa0"))
	mats["tuong_xay_kem_xam"] = sm_wall

	mats["be_tong_tru_xam"] = Palette._cmat(["#52555a", "#666a70", "#7b7f86", "#90949b"], {"joint_step": 0.0, "agg_strength": 0.024, "rough": 0.90, "spec": 0.12, "bump": 0.12})
	mats["tu_dien_xam_toi"] = Palette._smat(11, ["#36393f", "#484c52", "#595e66", "#6c727b"], {"rough": 0.70, "spec": 0.30, "bump": 0.04})
	mats["thep_song_toi"] = Palette._smat(11, ["#24282e", "#333840", "#444a54", "#565d68"], {"rough": 0.44, "spec": 0.52, "bump": 0.02})

	mats["tu_soat_ve_xam_sang"] = Palette._smat(11, ["#8b9198", "#999fa7", "#a8aeb6", "#b6bcc4"], {"rough": 0.50, "spec": 0.44, "bump": 0.02})
	mats["bang_noi_quy_trang"] = Palette._smat(11, ["#cfcdc6", "#dedcd5", "#eceae4", "#f7f5f0"], {"rough": 0.65, "spec": 0.18, "bump": 0.01})
	mats["bien_nha_xe_xanh"] = Palette._smat(11, ["#14365e", "#1c497d", "#255d9c", "#3172ba"], {"rough": 0.46, "spec": 0.42, "bump": 0.01})
	mats["bat_xanh_la"] = Palette._smat(11, ["#1c5428", "#266e35", "#338744", "#439e55"], {"rough": 0.68, "spec": 0.24, "bump": 0.04})
	# mats["bat_trang_xam"] — ĐÃ BỎ: bạt mép Đông đã xóa khỏi `_add_south_entrance_details`, không còn hình học nào tham chiếu.
	mats["go_ban_bao_ve"] = Palette._smat(11, ["#472b19", "#5e3a22", "#754a2d", "#8d5b39"], {"rough": 0.74, "spec": 0.20, "bump": 0.04})

	mats["dat_la_bon_dong"] = Palette._smat(10, ["#735940", "#8f7352", "#ab8c66", "#c4a67d"], {"rough": 0.92, "spec": 0.08, "bump": 0.14})
	mats["co_dat_chuyen_tiep"] = Palette._smat(10, ["#3d4a2c", "#546636", "#6e8244", "#889c56"], {"rough": 0.92, "spec": 0.12, "bump": 0.16})
	mats["co_bon_dong"] = Palette._smat(0, ["#3d6633", "#52803d", "#6b994a", "#87b35c"], {"rough": 0.90, "spec": 0.10, "bump": 0.06})

	var metal_sh := Shader.new()
	metal_sh.code = SHED_METAL_CODE

	var sm_ceil := ShaderMaterial.new()
	sm_ceil.shader = metal_sh
	sm_ceil.set_shader_parameter("c0", Color("#1c1f24"))
	sm_ceil.set_shader_parameter("c1", Color("#282c33"))
	sm_ceil.set_shader_parameter("c2", Color("#353a43"))
	sm_ceil.set_shader_parameter("c3", Color("#434954"))
	sm_ceil.set_shader_parameter("rough", 0.48)
	sm_ceil.set_shader_parameter("spec", 0.45)
	sm_ceil.set_shader_parameter("bump", 0.26)
	mats["gam_ton_xam"] = sm_ceil
	mats["gam_ton_sang"] = sm_ceil

	var sm_roof := ShaderMaterial.new()
	sm_roof.shader = metal_sh
	sm_roof.set_shader_parameter("c0", Color("#341215"))
	sm_roof.set_shader_parameter("c1", Color("#46191c"))
	sm_roof.set_shader_parameter("c2", Color("#582023"))
	sm_roof.set_shader_parameter("c3", Color("#692629"))
	sm_roof.set_shader_parameter("rough", 0.48)
	sm_roof.set_shader_parameter("spec", 0.40)
	sm_roof.set_shader_parameter("bump", 0.28)
	mats["mai_nha_xe_hong"] = sm_roof

	var sm_back_corrugated := ShaderMaterial.new()
	sm_back_corrugated.shader = metal_sh
	sm_back_corrugated.set_shader_parameter("c0", Color("#22262b"))
	sm_back_corrugated.set_shader_parameter("c1", Color("#31363d"))
	sm_back_corrugated.set_shader_parameter("c2", Color("#414750"))
	sm_back_corrugated.set_shader_parameter("c3", Color("#525964"))
	sm_back_corrugated.set_shader_parameter("rough", 0.50)
	sm_back_corrugated.set_shader_parameter("spec", 0.42)
	sm_back_corrugated.set_shader_parameter("bump", 0.26)
	mats["ton_song_hau_toi"] = sm_back_corrugated

	var ao_sh := Shader.new()
	ao_sh.code = SHED_AO_CODE

	var sm_ao := ShaderMaterial.new()
	sm_ao.shader = ao_sh
	mats["ao_vien_bon"] = sm_ao

	var planter_sh := Shader.new()
	planter_sh.code = SHED_PLANTER_CODE

	var sm_planter := ShaderMaterial.new()
	sm_planter.shader = planter_sh
	mats["nen_bon_dat_co_dong"] = sm_planter

	return mats


func _quad_uv(
	b: Builder,
	key: String,
	a: Vector3,
	b_pt: Vector3,
	c: Vector3,
	d: Vector3,
	n: Vector3,
	uva: Vector2,
	uvb: Vector2,
	uvc: Vector2,
	uvd: Vector2,
	lo: Color,
	hi: Color,
	uv2: Vector2 = Vector2.ZERO
) -> void:
	b.tri(key, [a, b_pt, c], [n, n, n], [uva, uvb, uvc], [lo, lo, hi], uv2)
	b.tri(key, [a, c, d], [n, n, n], [uva, uvc, uvd], [lo, hi, hi], uv2)


func _roof_uv_at(pt: Vector2, seg_idx: int, pts: Array[Vector2], dirs: Array[Vector2], n_outs: Array[Vector2]) -> Vector2:
	if seg_idx == 0:
		var u0: float = -(pt - pts[1]).dot(dirs[0])
		var v0: float = (pt - pts[0]).dot(n_outs[0])
		return Vector2(u0, v0)
	elif seg_idx == 1:
		var u1: float = (pt - pts[1]).dot(dirs[1])
		var v1: float = (pt - pts[1]).dot(n_outs[1])
		return Vector2(u1, v1)
	var l1: float = pts[1].distance_to(pts[2])
	var u2: float = l1 - (pt - pts[2]).dot(dirs[2])
	var v2: float = (pt - pts[2]).dot(n_outs[2])
	return Vector2(u2, v2)


func _add_beam(b: Builder, key: String, pa: Vector3, pb: Vector3, w: float, h: float, lo: Color, hi: Color, bottom: bool = true) -> void:
	var d: Vector3 = pb - pa
	var len: float = d.length()
	if len < 0.005:
		return
	var z_ax: Vector3 = d / len
	var ref_up: Vector3 = Vector3.UP if absf(z_ax.y) < 0.99 else Vector3.FORWARD
	var x_ax: Vector3 = ref_up.cross(z_ax).normalized()
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), (pa + pb) * 0.5)
	b.box(key, xf, Vector3(w, h, len), lo, hi, bottom)


func _add_beam_uv2(b: Builder, key: String, pa: Vector3, pb: Vector3, w: float, h: float, lo: Color, hi: Color, uv2: Vector2) -> void:
	var d: Vector3 = pb - pa
	var len: float = d.length()
	if len < 0.005:
		return
	var z_ax: Vector3 = d / len
	var ref_up: Vector3 = Vector3.UP if absf(z_ax.y) < 0.99 else Vector3.FORWARD
	var x_ax: Vector3 = ref_up.cross(z_ax).normalized()
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), (pa + pb) * 0.5)
	var hs: Vector3 = Vector3(w, h, len) * 0.5
	var faces: Array = [
		[Vector3.RIGHT, Vector3.UP], [Vector3.LEFT, Vector3.UP],
		[Vector3.BACK, Vector3.UP], [Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.FORWARD], [Vector3.DOWN, Vector3.BACK],
	]
	for f_v in faces:
		var f: Array = f_v
		var n_loc: Vector3 = f[0]
		var up_loc: Vector3 = f[1]
		var right_loc: Vector3 = up_loc.cross(n_loc)
		var c_loc: Vector3 = n_loc * hs
		var r_loc: Vector3 = right_loc * hs
		var u_loc: Vector3 = up_loc * hs
		var nw: Vector3 = (xf.basis * n_loc).normalized()
		var side: bool = n_loc.y == 0.0
		var ru: float = r_loc.length() * 2.0
		var uu: float = u_loc.length() * 2.0
		_quad_uv(b, key,
			xf * (c_loc - r_loc - u_loc), xf * (c_loc + r_loc - u_loc),
			xf * (c_loc + r_loc + u_loc), xf * (c_loc - r_loc + u_loc),
			nw, Vector2(0.0, 0.0), Vector2(ru, 0.0), Vector2(ru, uu), Vector2(0.0, uu),
			lo if side else hi, hi, uv2)


func _add_pipe_column(b: Builder, key: String, xz: Vector2, y0: float, y1: float, radius: float, lo: Color, hi: Color, cap: bool = false) -> void:
	_add_capped_cylinder(b, key, xz, y0, y1, radius, 12, lo, hi, cap, cap)


## Lăng trụ tròn N cạnh đóng kín nắp đỉnh (`Vector3.UP`) & nắp đáy (`Vector3.DOWN`, `bottom = true`) cho ống cột, bản mã tròn & măng sông.
func _add_capped_cylinder(
	b: Builder,
	key: String,
	xz: Vector2,
	y0: float,
	y1: float,
	radius: float,
	sides: int,
	lo: Color,
	hi: Color,
	cap_top: bool = true,
	cap_bot: bool = true
) -> void:
	var h: float = y1 - y0
	if h <= 0.002 or sides < 3:
		return
	var top_c := Vector3(xz.x, y1, xz.y)
	var bot_c := Vector3(xz.x, y0, xz.y)
	for i in sides:
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var am: float = (a0 + a1) * 0.5
		var p0 := Vector3(xz.x + cos(a0) * radius, y0, xz.y + sin(a0) * radius)
		var p1 := Vector3(xz.x + cos(a1) * radius, y0, xz.y + sin(a1) * radius)
		var p2 := Vector3(xz.x + cos(a1) * radius, y1, xz.y + sin(a1) * radius)
		var p3 := Vector3(xz.x + cos(a0) * radius, y1, xz.y + sin(a0) * radius)
		var n_side := Vector3(cos(am), 0.0, sin(am))
		b.quad(key, p0, p1, p2, p3, n_side, lo, hi)
		if cap_top:
			b.tri(key, [top_c, p2, p3], [Vector3.UP, Vector3.UP, Vector3.UP], Builder.NO_UV, [hi, hi, hi])
		if cap_bot:
			b.tri(key, [bot_c, p1, p0], [Vector3.DOWN, Vector3.DOWN, Vector3.DOWN], Builder.NO_UV, [lo, lo, lo])


## Khối chóp cụt 4 mặt vát nghiêng + 1 mặt đỉnh phẳng dùng cho cổ vát bệ trụ bê tông.
func _add_frustum_box(
	b: Builder,
	key: String,
	xf_base: Transform3D,
	sz_bot: Vector2,
	sz_top: Vector2,
	h: float,
	lo: Color,
	hi: Color,
	cap_top: bool = true
) -> void:
	if h <= 0.001:
		return
	var bx: float = sz_bot.x * 0.5
	var bz: float = sz_bot.y * 0.5
	var tx: float = sz_top.x * 0.5
	var tz: float = sz_top.y * 0.5

	var b0: Vector3 = xf_base * Vector3(-bx, 0.0, -bz)
	var b1: Vector3 = xf_base * Vector3(bx, 0.0, -bz)
	var b2: Vector3 = xf_base * Vector3(bx, 0.0, bz)
	var b3: Vector3 = xf_base * Vector3(-bx, 0.0, bz)

	var t0: Vector3 = xf_base * Vector3(-tx, h, -tz)
	var t1: Vector3 = xf_base * Vector3(tx, h, -tz)
	var t2: Vector3 = xf_base * Vector3(tx, h, tz)
	var t3: Vector3 = xf_base * Vector3(-tx, h, tz)

	var nx_slope: float = bx - tx
	var nz_slope: float = bz - tz
	var n_front: Vector3 = (xf_base.basis * Vector3(0.0, nz_slope, h)).normalized()
	var n_back: Vector3 = (xf_base.basis * Vector3(0.0, nz_slope, -h)).normalized()
	var n_right: Vector3 = (xf_base.basis * Vector3(h, nx_slope, 0.0)).normalized()
	var n_left: Vector3 = (xf_base.basis * Vector3(-h, nx_slope, 0.0)).normalized()

	b.quad(key, b1, b0, t0, t1, n_back, lo, hi)
	b.quad(key, b2, b1, t1, t2, n_right, lo, hi)
	b.quad(key, b3, b2, t2, t3, n_front, lo, hi)
	b.quad(key, b0, b3, t3, t0, n_left, lo, hi)
	if cap_top:
		var n_up: Vector3 = (xf_base.basis * Vector3.UP).normalized()
		b.quad(key, t0, t1, t2, t3, n_up, hi, hi)


## Tính các điểm offset đã cắt vát miter tại 4 trạm (P0, P1, P2, P3) cho dãy offset `offs` (dương = ra ngoài rào, âm = vào sân).
func _compute_miter_chain(pts: Array[Vector2], dirs: Array[Vector2], n_outs: Array[Vector2], offs: Array[float]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.append(pts[0] + n_outs[0] * offs[0])
	out.append(_intersect_lines_2d(pts[1] + n_outs[0] * offs[0], dirs[0], pts[1] + n_outs[1] * offs[1], dirs[1]))
	out.append(_intersect_lines_2d(pts[2] + n_outs[1] * offs[1], dirs[1], pts[2] + n_outs[2] * offs[2], dirs[2]))
	out.append(pts[3] + n_outs[2] * offs[2])
	return out


func _trim_chain_ends(chain: Array[Vector2], dirs: Array[Vector2], trim0: float, trim3: float) -> Array[Vector2]:
	return [
		chain[0] + dirs[0] * trim0,
		chain[1],
		chain[2],
		chain[3] - dirs[2] * trim3,
	]


## Dựng dải bó vỉa 5 mặt vát mép 45° chạy liên tục qua khớp miter P1, P2 và bịt vát gọn 2 đầu mút P0, P3 (0% thò ngang cửa xe).
func _add_beveled_curb_strip_with_caps(
	b: Builder,
	key: String,
	raw_out: Array[Vector2],
	raw_ob: Array[Vector2],
	raw_ib: Array[Vector2],
	raw_in: Array[Vector2],
	dirs: Array[Vector2],
	n_outs_3d: Array[Vector3],
	outer_sign: float,
	h: float,
	bev_w: float,
	bev_h: float,
	y_in_base: float,
	c_lo: Color,
	c_mid: Color,
	c_top: Color
) -> void:
	var c_out_chain: Array[Vector2] = _trim_chain_ends(raw_out, dirs, bev_w, bev_w)
	var c_ob_chain: Array[Vector2] = _trim_chain_ends(raw_ob, dirs, bev_w, bev_w)
	var c_ib_chain: Array[Vector2] = _trim_chain_ends(raw_ib, dirs, bev_w, bev_w)
	var c_in_chain: Array[Vector2] = _trim_chain_ends(raw_in, dirs, bev_w, bev_w)

	var y_hi: float = h - 0.0005
	var y_sh: float = clampf(h - bev_h, minf(y_in_base, y_hi), y_hi)
	for i in 3:
		var n_outer: Vector3 = n_outs_3d[i] * outer_sign
		var n_inner: Vector3 = -n_outer
		var n_bev_out: Vector3 = (n_outer + Vector3.UP).normalized()
		var n_bev_in: Vector3 = (n_inner + Vector3.UP).normalized()

		var o_a: Vector2 = c_out_chain[i]
		var o_b: Vector2 = c_out_chain[i + 1]
		var ob_a: Vector2 = c_ob_chain[i]
		var ob_b: Vector2 = c_ob_chain[i + 1]
		var ib_a: Vector2 = c_ib_chain[i]
		var ib_b: Vector2 = c_ib_chain[i + 1]
		var in_a: Vector2 = c_in_chain[i]
		var in_b: Vector2 = c_in_chain[i + 1]

		b.quad(key, _v3(o_a, 0.0), _v3(o_b, 0.0), _v3(o_b, y_sh), _v3(o_a, y_sh), n_outer, c_lo, c_mid)
		b.quad(key, _v3(o_a, y_sh), _v3(o_b, y_sh), _v3(ob_b, h), _v3(ob_a, h), n_bev_out, c_mid, c_top)
		b.quad(key, _v3(ob_a, h), _v3(ob_b, h), _v3(ib_b, h), _v3(ib_a, h), Vector3.UP, c_top, c_top)
		b.quad(key, _v3(in_a, y_sh), _v3(in_b, y_sh), _v3(ib_b, h), _v3(ib_a, h), n_bev_in, c_mid, c_top)
		b.quad(key, _v3(in_a, y_in_base), _v3(in_b, y_in_base), _v3(in_b, y_sh), _v3(in_a, y_sh), n_inner, c_lo, c_mid)

	# Bịt kín vát 45° tại 2 đầu mút P0 (k = 0) và P3 (k = 3), rộng đúng bề rộng bó vỉa 0.18 m
	var end_configs: Array = [
		[0, 0, Vector3(-dirs[0].x, 0.0, -dirs[0].y)],
		[3, 2, Vector3(dirs[2].x, 0.0, dirs[2].y)],
	]
	for cfg_v in end_configs:
		var cfg: Array = cfg_v
		var k_end: int = int(cfg[0])
		var seg_i: int = int(cfg[1])
		var n_end: Vector3 = cfg[2]
		var n_outer_e: Vector3 = n_outs_3d[seg_i] * outer_sign
		var n_inner_e: Vector3 = -n_outer_e

		var o_raw: Vector2 = raw_out[k_end]
		var in_raw: Vector2 = raw_in[k_end]
		var o_tr: Vector2 = c_out_chain[k_end]
		var in_tr: Vector2 = c_in_chain[k_end]
		var ob_tr: Vector2 = c_ob_chain[k_end]
		var ib_tr: Vector2 = c_ib_chain[k_end]

		b.quad(key, _v3(o_tr, 0.0), _v3(o_raw, 0.0), _v3(o_raw, y_sh), _v3(o_tr, y_sh), n_outer_e, c_lo, c_mid)
		b.quad(key, _v3(in_tr, 0.028), _v3(in_raw, 0.028), _v3(in_raw, y_sh), _v3(in_tr, y_sh), n_inner_e, c_lo, c_mid)
		b.quad(key, _v3(o_raw, 0.0), _v3(in_raw, 0.0), _v3(in_raw, y_sh), _v3(o_raw, y_sh), n_end, c_lo, c_mid)

		var n_end_bev: Vector3 = (n_end + Vector3.UP).normalized()
		var n_c_out: Vector3 = (n_outer_e + n_end + Vector3.UP).normalized()
		var n_c_in: Vector3 = (n_inner_e + n_end + Vector3.UP).normalized()
		b.quad(key, _v3(o_raw, y_sh), _v3(in_raw, y_sh), _v3(ib_tr, h), _v3(ob_tr, h), n_end_bev, c_mid, c_top)
		b.tri(key, [_v3(o_tr, y_sh), _v3(o_raw, y_sh), _v3(ob_tr, h)], [n_c_out, n_c_out, n_c_out], Builder.NO_UV, [c_mid, c_mid, c_top])
		b.tri(key, [_v3(in_raw, y_sh), _v3(in_tr, y_sh), _v3(ib_tr, h)], [n_c_in, n_c_in, n_c_in], Builder.NO_UV, [c_mid, c_mid, c_top])


func _floor_perp_ring(pt_origin: Vector2, dir_i: Vector2, n_out_i: Vector2, offs_6: Array[float], s: float) -> Array[Vector2]:
	var base: Vector2 = pt_origin + dir_i * s
	var ring: Array[Vector2] = []
	for c in 6:
		ring.append(base + n_out_i * offs_6[c])
	return ring


func _floor_miter_ring(m_chains_6: Array, k: int, shift: Vector2) -> Array[Vector2]:
	var ring: Array[Vector2] = []
	for c in 6:
		var ch: Array[Vector2] = m_chains_6[c]
		ring.append(ch[k] + shift)
	return ring


func _emit_floor_slice(
	b: Builder,
	key_slab: String,
	key_joint: String,
	ring_a: Array[Vector2],
	ring_b: Array[Vector2],
	ya: float,
	yb: float,
	n_face: Vector3,
	is_joint_band: bool,
	c_fl_ao: Color,
	c_fl_edge: Color,
	c_fl_mid: Color,
	c_fl_joint: Color
) -> void:
	if is_joint_band:
		for c in 5:
			b.quad(key_joint,
				_v3(ring_a[c], ya), _v3(ring_b[c], yb),
				_v3(ring_b[c + 1], yb), _v3(ring_a[c + 1], ya),
				n_face, c_fl_joint, c_fl_joint)
		return

	# 5 dải dọc đối xứng dùng chung đỉnh biên 100% (0% T-junction, 0% Z-fighting)
	b.quad(key_slab, _v3(ring_a[0], ya), _v3(ring_b[0], yb), _v3(ring_b[1], yb), _v3(ring_a[1], ya), n_face, c_fl_ao, c_fl_edge)
	b.quad(key_slab, _v3(ring_a[1], ya), _v3(ring_b[1], yb), _v3(ring_b[2], yb), _v3(ring_a[2], ya), n_face, c_fl_edge, c_fl_mid)
	b.quad(key_joint, _v3(ring_a[2], ya), _v3(ring_b[2], yb), _v3(ring_b[3], yb), _v3(ring_a[3], ya), n_face, c_fl_joint, c_fl_joint)
	b.quad(key_slab, _v3(ring_a[4], ya), _v3(ring_b[4], yb), _v3(ring_b[3], yb), _v3(ring_a[3], ya), n_face, c_fl_edge, c_fl_mid)
	b.quad(key_slab, _v3(ring_a[5], ya), _v3(ring_b[5], yb), _v3(ring_b[4], yb), _v3(ring_a[4], ya), n_face, c_fl_ao, c_fl_edge)


## Chia lưới mặt sàn bê tông trực tiếp tại từng bước cột `seg_s_perp` + bản dốc bê tông xám nối phẳng `y = 0.028` tại P0, P3 (`s015`).
func _build_segmented_shed_floor(
	b: Builder,
	key_slab: String,
	key_joint: String,
	pts: Array[Vector2],
	dirs: Array[Vector2],
	n_outs: Array[Vector2],
	seg_offs_6: Array,
	m_chains_6: Array,
	seg_s_perp: Array,
	c_fl_ao: Color,
	c_fl_edge: Color,
	c_fl_mid: Color,
	c_fl_joint: Color
) -> void:
	var j_hw: float = 0.011
	var ramp_d: float = 0.16
	var ramp_joint_w: float = 0.018
	var y_apron: float = 0.028

	for i in 3:
		var dir_i: Vector2 = dirs[i]
		var n_out_i: Vector2 = n_outs[i]
		var offs_i: Array[float] = seg_offs_6[i]
		var s_list: Array = seg_s_perp[i]
		var seg_len: float = pts[i].distance_to(pts[i + 1])

		var rings: Array = []
		var band_is_joint: Array[bool] = []

		# Điểm đầu đoạn `i`
		if i == 0:
			var r_ext0: Array[Vector2] = _floor_perp_ring(pts[0], dir_i, n_out_i, offs_i, 0.0)
			var r_rmp0: Array[Vector2] = _floor_perp_ring(pts[0], dir_i, n_out_i, offs_i, ramp_d)
			var n_rmp0: Vector3 = Vector3(-(slab_height - y_apron) * dir_i.x, ramp_d, -(slab_height - y_apron) * dir_i.y).normalized()
			_emit_floor_slice(b, key_slab, key_joint, r_ext0, r_rmp0, y_apron, slab_height, n_rmp0, false, c_fl_ao, c_fl_edge, c_fl_mid, c_fl_joint)
			var n_toe0 := Vector3(-dir_i.x, 0.0, -dir_i.y)
			b.quad(key_slab, _v3(r_ext0[0], 0.0), _v3(r_ext0[5], 0.0), _v3(r_ext0[5], y_apron), _v3(r_ext0[0], y_apron), n_toe0, c_fl_ao, c_fl_edge)

			rings.append(r_rmp0)
			rings.append(_floor_perp_ring(pts[0], dir_i, n_out_i, offs_i, ramp_d + ramp_joint_w))
			band_is_joint.append(true)
		else:
			rings.append(_floor_miter_ring(m_chains_6, i, Vector2.ZERO))
			rings.append(_floor_miter_ring(m_chains_6, i, dir_i * j_hw))
			band_is_joint.append(true)

		# Các lát khe co giãn ngang tại từng bước cột vuông góc `s_val`
		for s_val_v in s_list:
			var s_val: float = float(s_val_v)
			rings.append(_floor_perp_ring(pts[i], dir_i, n_out_i, offs_i, s_val - j_hw))
			band_is_joint.append(false)
			rings.append(_floor_perp_ring(pts[i], dir_i, n_out_i, offs_i, s_val + j_hw))
			band_is_joint.append(true)

		# Điểm cuối đoạn `i`
		if i == 2:
			var s_j3_lo: float = seg_len - 0.27 - ramp_joint_w
			var s_j3_hi: float = seg_len - 0.27
			var r_rmp3: Array[Vector2] = _floor_perp_ring(pts[2], dir_i, n_out_i, offs_i, s_j3_hi)

			rings.append(_floor_perp_ring(pts[2], dir_i, n_out_i, offs_i, s_j3_lo))
			band_is_joint.append(false)
			rings.append(r_rmp3)
			band_is_joint.append(true)
		else:
			rings.append(_floor_miter_ring(m_chains_6, i + 1, -dir_i * j_hw))
			band_is_joint.append(false)
			rings.append(_floor_miter_ring(m_chains_6, i + 1, Vector2.ZERO))
			band_is_joint.append(true)

		for r_idx in range(band_is_joint.size()):
			var ra: Array[Vector2] = rings[r_idx]
			var rb: Array[Vector2] = rings[r_idx + 1]
			_emit_floor_slice(b, key_slab, key_joint, ra, rb, slab_height, slab_height, Vector3.UP, band_is_joint[r_idx], c_fl_ao, c_fl_edge, c_fl_mid, c_fl_joint)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var b_ao := Builder.new()
	var mats: Dictionary = _build_shed_materials()
	b.mats = mats
	b_ao.mats = mats

	var key_curb: String = "bo_via_son_vang" if mats.has("bo_via_son_vang") else "bo_via_da"
	var key_slab: String = "nen_be_tong_nha_xe" if mats.has("nen_be_tong_nha_xe") else "xi_mang_xam"
	var key_joint: String = "khe_co_gian_san" if mats.has("khe_co_gian_san") else key_slab
	var key_col: String = "cot_thep_son_kem" if mats.has("cot_thep_son_kem") else "khung_thep_xam"
	var key_steel: String = "thep_xam_am" if mats.has("thep_xam_am") else key_col
	var key_rust: String = "thep_gi_am" if mats.has("thep_gi_am") else key_steel
	var key_purlin: String = "thep_xa_go" if mats.has("thep_xa_go") else "khung_thep_xam"
	var key_ceil: String = "gam_ton_xam"
	var key_roof: String = "mai_nha_xe_hong"

	# -------------------------------------------------------------------------
	# 1. Tính hình học Polyline 3 đoạn (Bắc -> Xiên ĐB -> Đông) & khớp miter P1, P2
	# -------------------------------------------------------------------------
	var v_ne: Vector2 = FENCE_NE_WORLD - ORIGIN_WORLD_XZ
	var v_eb: Vector2 = FENCE_EBEND_WORLD - ORIGIN_WORLD_XZ
	var d_diag: Vector2 = (v_eb - v_ne).normalized()
	var n_in_diag := Vector2(-d_diag.y, d_diag.x)
	var p_diag_ref: Vector2 = v_ne + n_in_diag * DIAG_FENCE_CLEARANCE

	var p0: Vector2 = NORTH_START_WORLD - ORIGIN_WORLD_XZ
	var p3: Vector2 = EAST_END_WORLD - ORIGIN_WORLD_XZ
	var d_north := Vector2(1.0, 0.0)
	var d_east := Vector2(0.0, 1.0)
	var p1: Vector2 = _intersect_lines_2d(p0, d_north, p_diag_ref, d_diag)
	var p2: Vector2 = _intersect_lines_2d(p_diag_ref, d_diag, p3, d_east)

	var pts: Array[Vector2] = [p0, p1, p2, p3]
	var dirs: Array[Vector2] = [
		(p1 - p0).normalized(),
		(p2 - p1).normalized(),
		(p3 - p2).normalized(),
	]
	var n_outs: Array[Vector2] = []
	var n_outs_3d: Array[Vector3] = []
	for i in 3:
		var n2 := Vector2(dirs[i].y, -dirs[i].x)
		n_outs.append(n2)
		n_outs_3d.append(Vector3(n2.x, 0.0, n2.y))

	var widths: Array[float] = [width_north, width_diag, width_east]
	var half_ws: Array[float] = []
	var cws_out: Array[float] = []
	var cws_in: Array[float] = []
	var col_offs: Array[float] = []
	var roof_offs: Array[float] = []
	var deck_offs: Array[float] = []

	var ft: float = clampf(fascia_thickness, 0.02, 0.10)
	var col_inset: float = 0.102 # Tâm cột đặt giữa gờ bó vỉa 0.18 m để bệ vuông 0.285 m ôm chùm cả 2 bên bó vỉa
	var inner_cw: float = minf(0.18, curb_width)
	var inner_ch: float = maxf(0.05, curb_height - 0.004)
	var roof_extra: float = maxf(0.05, roof_overhang - 0.035)
	var bev_w: float = 0.022
	var bev_h: float = 0.020
	var end_inset: float = 0.34
	var lip_return: float = 0.036

	for i in 3:
		var hw: float = widths[i] * 0.5
		half_ws.append(hw)
		cws_out.append(minf(curb_width, hw * 0.35))
		cws_in.append(minf(inner_cw, hw * 0.35))
		col_offs.append(hw - col_inset)
		var r_off: float = hw + roof_extra
		roof_offs.append(r_off)
		deck_offs.append(r_off - ft)

	var off_slab_in: Array[float] = [-half_ws[0], -half_ws[1], -half_ws[2]]
	var off_cin_ob: Array[float] = [-half_ws[0] + bev_w, -half_ws[1] + bev_w, -half_ws[2] + bev_w]
	var off_cin_ib: Array[float] = [-half_ws[0] + cws_in[0] - bev_w, -half_ws[1] + cws_in[1] - bev_w, -half_ws[2] + cws_in[2] - bev_w]
	var off_curb_in_edge: Array[float] = [-half_ws[0] + cws_in[0], -half_ws[1] + cws_in[1], -half_ws[2] + cws_in[2]]

	var off_curb_out_in: Array[float] = [half_ws[0] - cws_out[0], half_ws[1] - cws_out[1], half_ws[2] - cws_out[2]]
	var off_cout_ib: Array[float] = [half_ws[0] - cws_out[0] + bev_w, half_ws[1] - cws_out[1] + bev_w, half_ws[2] - cws_out[2] + bev_w]
	var off_cout_ob: Array[float] = [half_ws[0] - bev_w, half_ws[1] - bev_w, half_ws[2] - bev_w]
	var off_slab_out: Array[float] = [half_ws[0], half_ws[1], half_ws[2]]

	var off_col_in: Array[float] = [-col_offs[0], -col_offs[1], -col_offs[2]]
	var off_col_out: Array[float] = [col_offs[0], col_offs[1], col_offs[2]]
	var off_roof_in: Array[float] = [-roof_offs[0], -roof_offs[1], -roof_offs[2]]
	var off_roof_out: Array[float] = [roof_offs[0], roof_offs[1], roof_offs[2]]
	var off_deck_in: Array[float] = [-deck_offs[0], -deck_offs[1], -deck_offs[2]]
	var off_deck_out: Array[float] = [deck_offs[0], deck_offs[1], deck_offs[2]]
	var off_lip_in: Array[float] = [-deck_offs[0] + lip_return, -deck_offs[1] + lip_return, -deck_offs[2] + lip_return]
	var off_lip_out: Array[float] = [deck_offs[0] - lip_return, deck_offs[1] - lip_return, deck_offs[2] - lip_return]

	var m_slab_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_slab_in)
	var m_cin_ob: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_cin_ob)
	var m_cin_ib: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_cin_ib)
	var m_curb_in_e: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_curb_in_edge)

	var m_curb_out_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_curb_out_in)
	var m_cout_ib: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_cout_ib)
	var m_cout_ob: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_cout_ob)
	var m_slab_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_slab_out)

	var m_roof_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_roof_in)
	var m_roof_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_roof_out)
	var m_deck_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_deck_in)
	var m_deck_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_deck_out)
	var m_lip_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_lip_in)
	var m_lip_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_lip_out)

	# Tính trước trạm cột để chia lưới mặt sàn bê tông khớp 1:1 với khe co giãn ngang (0% Z-fighting)
	var m_col_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_col_in)
	var m_col_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_col_out)
	m_col_in[0] = m_col_in[0] + dirs[0] * end_inset
	m_col_out[0] = m_col_out[0] + dirs[0] * end_inset
	m_col_in[3] = m_col_in[3] - dirs[2] * end_inset
	m_col_out[3] = m_col_out[3] - dirs[2] * end_inset
	var seg_s_perp: Array = _compute_segment_perp_stations(pts, dirs, m_col_in, m_col_out)

	# -------------------------------------------------------------------------
	# 2. Gờ bó vỉa vàng cam liền khối (`course = 0.0`), sàn bê tông chia lưới 0% Z-fighting & AO trong/ngoài
	# -------------------------------------------------------------------------
	var c_curb_lo := Color(0.83, 0.79, 0.77)
	var c_curb_mid := Color(0.94, 0.91, 0.89)
	var c_curb_top := Color(1.00, 0.98, 0.95)
	var flush_curb_h: float = slab_height + 0.004
	var bev_h_flush: float = 0.003

	_add_beveled_curb_strip_with_caps(b, key_curb,
		m_slab_in, m_cin_ob, m_cin_ib, m_curb_in_e,
		dirs, n_outs_3d, -1.0, flush_curb_h, bev_w, bev_h_flush, slab_height,
		c_curb_lo, c_curb_mid, c_curb_top)

	_add_beveled_curb_strip_with_caps(b, key_curb,
		m_slab_out, m_cout_ob, m_cout_ib, m_curb_out_in,
		dirs, n_outs_3d, 1.0, flush_curb_h, bev_w, bev_h_flush, slab_height,
		c_curb_lo, c_curb_mid, c_curb_top)

	var j_half: float = 0.012
	var ao_band_w: float = 0.22
	var ao_soft_w: float = 0.14
	var off_s1: Array[float] = []
	var off_s2: Array[float] = []
	var off_s3: Array[float] = []
	var off_s4: Array[float] = []
	var off_ao_in: Array[float] = []
	var off_ao_out: Array[float] = []
	var seg_offs_6: Array = []

	for i in 3:
		var e_in: float = off_curb_in_edge[i]
		var e_out: float = off_curb_out_in[i]
		var e_mid: float = (e_in + e_out) * 0.5
		var ao_eff: float = minf(ao_band_w, (e_out - e_in) * 0.22)
		var s1_i: float = e_in + ao_eff
		var s2_i: float = e_mid - j_half
		var s3_i: float = e_mid + j_half
		var s4_i: float = e_out - ao_eff
		off_s1.append(s1_i)
		off_s2.append(s2_i)
		off_s3.append(s3_i)
		off_s4.append(s4_i)
		off_ao_in.append(e_in + minf(ao_soft_w, ao_eff))
		off_ao_out.append(e_out - minf(ao_soft_w, ao_eff))
		var row_6: Array[float] = [e_in, s1_i, s2_i, s3_i, s4_i, e_out]
		seg_offs_6.append(row_6)

	var m_s1: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_s1)
	var m_s2: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_s2)
	var m_s3: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_s3)
	var m_s4: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_s4)
	var m_chains_6: Array = [m_curb_in_e, m_s1, m_s2, m_s3, m_s4, m_curb_out_in]

	var c_fl_ao := Color(0.79, 0.77, 0.74)
	var c_fl_edge := Color(0.94, 0.93, 0.91)
	var c_fl_mid := Color(0.98, 0.97, 0.95)
	var c_fl_joint := Color(0.78, 0.76, 0.74)

	_build_segmented_shed_floor(b, key_slab, key_joint, pts, dirs, n_outs, seg_offs_6, m_chains_6, seg_s_perp, c_fl_ao, c_fl_edge, c_fl_mid, c_fl_joint)

	# AO mềm chân bó vỉa trong lòng sàn (`y = slab_height + 0.0035`) & AO chân bó vỉa phía bãi cỏ ngoài (`y = 0.006`)
	var t_s0_ao: Array[Vector2] = _trim_chain_ends(m_curb_in_e, dirs, 0.17, 0.17)
	var t_s5_ao: Array[Vector2] = _trim_chain_ends(m_curb_out_in, dirs, 0.17, 0.17)
	var t_ao_in: Array[Vector2] = _trim_chain_ends(_compute_miter_chain(pts, dirs, n_outs, off_ao_in), dirs, 0.17, 0.17)
	var t_ao_out: Array[Vector2] = _trim_chain_ends(_compute_miter_chain(pts, dirs, n_outs, off_ao_out), dirs, 0.17, 0.17)

	var c_ao_dark := Color(0.14, 0.13, 0.11, 0.22)
	var c_ao_zero := Color(0.14, 0.13, 0.11, 0.0)
	var y_ao_slab: float = slab_height + 0.0035
	for i in 3:
		b_ao.quad("ao_vien_bon", _v3(t_s0_ao[i], y_ao_slab), _v3(t_s0_ao[i + 1], y_ao_slab), _v3(t_ao_in[i + 1], y_ao_slab), _v3(t_ao_in[i], y_ao_slab), Vector3.UP, c_ao_dark, c_ao_zero)
		b_ao.quad("ao_vien_bon", _v3(t_s5_ao[i], y_ao_slab), _v3(t_s5_ao[i + 1], y_ao_slab), _v3(t_ao_out[i + 1], y_ao_slab), _v3(t_ao_out[i], y_ao_slab), Vector3.UP, c_ao_dark, c_ao_zero)

	var grass_ao_w: float = 0.16
	var y_ao_grass: float = 0.006
	var c_gao_in := Color(0.10, 0.12, 0.09, 0.30)
	var c_gao_out := Color(0.10, 0.12, 0.09, 0.0)
	var off_g_out: Array[float] = [half_ws[0] + grass_ao_w, half_ws[1] + grass_ao_w, half_ws[2] + grass_ao_w]
	var off_g_in: Array[float] = [-half_ws[0] - grass_ao_w, -half_ws[1] - grass_ao_w, -half_ws[2] - grass_ao_w]
	var m_grass_out: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_g_out)
	var m_grass_in: Array[Vector2] = _compute_miter_chain(pts, dirs, n_outs, off_g_in)

	var plan_z_n: float = PLANTER_Z_NORTH_WORLD - ORIGIN_WORLD_XZ.y

	for i in 3:
		b_ao.quad("ao_vien_bon", _v3(m_slab_out[i], y_ao_grass), _v3(m_slab_out[i + 1], y_ao_grass), _v3(m_grass_out[i + 1], y_ao_grass), _v3(m_grass_out[i], y_ao_grass), Vector3.UP, c_gao_in, c_gao_out)
		if i == 0:
			b_ao.quad("ao_vien_bon", _v3(m_slab_in[0], y_ao_grass), _v3(m_slab_in[1], y_ao_grass), _v3(m_grass_in[1], y_ao_grass), _v3(m_grass_in[0], y_ao_grass), Vector3.UP, c_gao_in, c_gao_out)
		elif i == 1:
			var t1_trim: float = clampf((plan_z_n - m_slab_in[1].y) / maxf(0.01, m_slab_in[2].y - m_slab_in[1].y), 0.0, 1.0)
			var slab_in_1_end: Vector2 = m_slab_in[1].lerp(m_slab_in[2], t1_trim)
			var grass_in_1_end: Vector2 = m_grass_in[1].lerp(m_grass_in[2], t1_trim)
			b_ao.quad("ao_vien_bon", _v3(m_slab_in[1], y_ao_grass), _v3(slab_in_1_end, y_ao_grass), _v3(grass_in_1_end, y_ao_grass), _v3(m_grass_in[1], y_ao_grass), Vector3.UP, c_gao_in, c_gao_out)

	_add_east_planter(b, b_ao, mats, key_slab)
	_add_south_entrance_details(b, slab_height)
	_add_boundary_screens(b)

	# -------------------------------------------------------------------------
	# 3. Mái 2 dốc tam giác đối xứng, miter sạch tại P1, P2
	# -------------------------------------------------------------------------
	var c_roof_lo := Color(0.90, 0.88, 0.88)
	var c_roof_hi := Color(1.0, 0.98, 0.98)
	var c_ceil_lo := Color(0.74, 0.76, 0.80)
	var c_ceil_hi := Color(0.88, 0.90, 0.94)
	var c_fascia_lo := Color(0.88, 0.85, 0.85)
	var c_fascia_hi := Color(1.0, 0.97, 0.97)

	var y_ridge: float = maxf(y_in, y_out + 0.10)
	var y_eave: float = y_out
	var dy_half_slope: float = y_ridge - y_eave

	var y_deck_eave_top: float = y_eave
	var y_deck_ridge_top: float = y_ridge
	var y_deck_eave_bot: float = y_deck_eave_top - roof_thickness
	var y_deck_ridge_bot: float = y_deck_ridge_top - roof_thickness

	var fh: float = fascia_height
	var y_lip_eave_top: float = y_eave + 0.006
	var y_lip_eave_bot: float = y_eave - fh
	var y_lip_ridge_top: float = y_ridge + 0.006
	var y_lip_ridge_bot: float = y_ridge - fh

	var d_deck_in_0: Vector2 = m_deck_in[0] + dirs[0] * ft
	var d_deck_out_0: Vector2 = m_deck_out[0] + dirs[0] * ft
	var d_deck_mid_0: Vector2 = pts[0] + dirs[0] * ft
	var d_deck_in_3: Vector2 = m_deck_in[3] - dirs[2] * ft
	var d_deck_out_3: Vector2 = m_deck_out[3] - dirs[2] * ft
	var d_deck_mid_3: Vector2 = pts[3] - dirs[2] * ft

	var d_lip_in_0: Vector2 = m_lip_in[0] + dirs[0] * (ft + lip_return)
	var d_lip_out_0: Vector2 = m_lip_out[0] + dirs[0] * (ft + lip_return)
	var d_lip_mid_0: Vector2 = pts[0] + dirs[0] * (ft + lip_return)
	var d_lip_in_3: Vector2 = m_lip_in[3] - dirs[2] * (ft + lip_return)
	var d_lip_out_3: Vector2 = m_lip_out[3] - dirs[2] * (ft + lip_return)
	var d_lip_mid_3: Vector2 = pts[3] - dirs[2] * (ft + lip_return)

	var deck_in_pts: Array[Vector2] = [d_deck_in_0, m_deck_in[1], m_deck_in[2], d_deck_in_3]
	var deck_out_pts: Array[Vector2] = [d_deck_out_0, m_deck_out[1], m_deck_out[2], d_deck_out_3]
	var deck_mid_pts: Array[Vector2] = [d_deck_mid_0, pts[1], pts[2], d_deck_mid_3]
	var lip_in_pts: Array[Vector2] = [d_lip_in_0, m_lip_in[1], m_lip_in[2], d_lip_in_3]
	var lip_out_pts: Array[Vector2] = [d_lip_out_0, m_lip_out[1], m_lip_out[2], d_lip_out_3]

	var roof_normals_in: Array[Vector3] = []
	var roof_normals_out: Array[Vector3] = []

	for i in 3:
		var nL: Vector3 = n_outs_3d[i]
		var nR: Vector3 = -nL
		var half_span: float = maxf(deck_offs[i], 0.01)
		var n_top_out: Vector3 = (nL * dy_half_slope + Vector3.UP * half_span).normalized()
		var n_bot_out: Vector3 = -n_top_out
		var n_top_in: Vector3 = (nR * dy_half_slope + Vector3.UP * half_span).normalized()
		var n_bot_in: Vector3 = -n_top_in
		roof_normals_in.append(n_top_in)
		roof_normals_out.append(n_top_out)

		var d_out_a: Vector2 = deck_out_pts[i]
		var d_out_b: Vector2 = deck_out_pts[i + 1]
		var d_mid_a: Vector2 = deck_mid_pts[i]
		var d_mid_b: Vector2 = deck_mid_pts[i + 1]
		var d_in_a: Vector2 = deck_in_pts[i]
		var d_in_b: Vector2 = deck_in_pts[i + 1]

		var uv_out_a: Vector2 = _roof_uv_at(d_out_a, i, pts, dirs, n_outs)
		var uv_out_b: Vector2 = _roof_uv_at(d_out_b, i, pts, dirs, n_outs)
		var uv_mid_a: Vector2 = _roof_uv_at(d_mid_a, i, pts, dirs, n_outs)
		var uv_mid_b: Vector2 = _roof_uv_at(d_mid_b, i, pts, dirs, n_outs)
		var uv_in_a: Vector2 = _roof_uv_at(d_in_a, i, pts, dirs, n_outs)
		var uv_in_b: Vector2 = _roof_uv_at(d_in_b, i, pts, dirs, n_outs)

		_quad_uv(b, key_roof,
			_v3(d_out_a, y_deck_eave_top), _v3(d_out_b, y_deck_eave_top),
			_v3(d_mid_b, y_deck_ridge_top), _v3(d_mid_a, y_deck_ridge_top),
			n_top_out, uv_out_a, uv_out_b, uv_mid_b, uv_mid_a,
			c_roof_lo, c_roof_hi, Vector2.ZERO)
		_quad_uv(b, key_ceil,
			_v3(d_out_b, y_deck_eave_bot), _v3(d_out_a, y_deck_eave_bot),
			_v3(d_mid_a, y_deck_ridge_bot), _v3(d_mid_b, y_deck_ridge_bot),
			n_bot_out, uv_out_b, uv_out_a, uv_mid_a, uv_mid_b,
			c_ceil_lo, c_ceil_hi, Vector2.ZERO)

		_quad_uv(b, key_roof,
			_v3(d_mid_a, y_deck_ridge_top), _v3(d_mid_b, y_deck_ridge_top),
			_v3(d_in_b, y_deck_eave_top), _v3(d_in_a, y_deck_eave_top),
			n_top_in, uv_mid_a, uv_mid_b, uv_in_b, uv_in_a,
			c_roof_lo, c_roof_hi, Vector2.ZERO)
		_quad_uv(b, key_ceil,
			_v3(d_mid_b, y_deck_ridge_bot), _v3(d_mid_a, y_deck_ridge_bot),
			_v3(d_in_a, y_deck_eave_bot), _v3(d_in_b, y_deck_eave_bot),
			n_bot_in, uv_mid_b, uv_mid_a, uv_in_a, uv_in_b,
			c_ceil_lo, c_ceil_hi, Vector2.ZERO)

		_add_fascia_strip(b, key_roof,
			m_roof_out[i], m_roof_out[i + 1], d_out_a, d_out_b, lip_out_pts[i], lip_out_pts[i + 1],
			y_lip_eave_bot, y_lip_eave_top, y_lip_eave_bot, y_lip_eave_top,
			nL, n_top_out, c_fascia_lo, c_fascia_hi)
		_add_fascia_strip(b, key_roof,
			m_roof_in[i + 1], m_roof_in[i], d_in_b, d_in_a, lip_in_pts[i + 1], lip_in_pts[i],
			y_lip_eave_bot, y_lip_eave_top, y_lip_eave_bot, y_lip_eave_top,
			nR, n_top_in, c_fascia_lo, c_fascia_hi)

	# 2 diềm đầu hồi chữ V ngược (`^`) đối xứng tại P0 (Tây) và P3 (Nam)
	var n_cap0 := Vector3(-dirs[0].x, 0.0, -dirs[0].y)
	var n_cap3 := Vector3(dirs[2].x, 0.0, dirs[2].y)
	_add_fascia_strip(b, key_roof,
		m_roof_out[0], pts[0], d_deck_out_0, d_deck_mid_0, d_lip_out_0, d_lip_mid_0,
		y_lip_eave_bot, y_lip_eave_top, y_lip_ridge_bot, y_lip_ridge_top,
		n_cap0, roof_normals_out[0], c_fascia_lo, c_fascia_hi)
	_add_fascia_strip(b, key_roof,
		pts[0], m_roof_in[0], d_deck_mid_0, d_deck_in_0, d_lip_mid_0, d_lip_in_0,
		y_lip_ridge_bot, y_lip_ridge_top, y_lip_eave_bot, y_lip_eave_top,
		n_cap0, roof_normals_in[0], c_fascia_lo, c_fascia_hi)
	_add_fascia_strip(b, key_roof,
		m_roof_in[3], pts[3], d_deck_in_3, d_deck_mid_3, d_lip_in_3, d_lip_mid_3,
		y_lip_eave_bot, y_lip_eave_top, y_lip_ridge_bot, y_lip_ridge_top,
		n_cap3, roof_normals_in[2], c_fascia_lo, c_fascia_hi)
	_add_fascia_strip(b, key_roof,
		pts[3], m_roof_out[3], d_deck_mid_3, d_deck_out_3, d_lip_mid_3, d_lip_out_3,
		y_lip_ridge_bot, y_lip_ridge_top, y_lip_eave_bot, y_lip_eave_top,
		n_cap3, roof_normals_out[2], c_fascia_lo, c_fascia_hi)

	# Nẹp úp sống liên tục trên đỉnh mái `pts[0] -> pts[1] -> pts[2] -> pts[3]`
	for k_ridge in 3:
		_add_beam_uv2(b, key_roof,
			_v3(pts[k_ridge], y_deck_ridge_top + 0.010), _v3(pts[k_ridge + 1], y_deck_ridge_top + 0.010),
			0.14, 0.018, c_fascia_lo, c_fascia_hi, Vector2(1.0, 0.0))

	# Nẹp miter 2 dốc tại P1, P2 & tôn mạ kẽm mỏng dưới gầm mái (`h = 0.008 m`, tách rời đỉnh xà gồ 2.5 mm)
	for k_mit in [1, 2]:
		_add_beam_uv2(b, key_roof,
			_v3(m_roof_in[k_mit], y_deck_eave_top + 0.010), _v3(pts[k_mit], y_deck_ridge_top + 0.010),
			0.14, 0.018, c_fascia_lo, c_fascia_hi, Vector2(1.0, 0.0))
		_add_beam_uv2(b, key_roof,
			_v3(pts[k_mit], y_deck_ridge_top + 0.010), _v3(m_roof_out[k_mit], y_deck_eave_top + 0.010),
			0.14, 0.018, c_fascia_lo, c_fascia_hi, Vector2(1.0, 0.0))
		_add_beam(b, key_purlin,
			_v3(m_deck_in[k_mit], y_deck_eave_bot - 0.0045), _v3(pts[k_mit], y_deck_ridge_bot - 0.0045),
			0.086, 0.008, Color(0.86, 0.88, 0.90), Color(0.97, 0.98, 0.99), true)
		_add_beam(b, key_purlin,
			_v3(pts[k_mit], y_deck_ridge_bot - 0.0045), _v3(m_deck_out[k_mit], y_deck_eave_bot - 0.0045),
			0.086, 0.008, Color(0.86, 0.88, 0.90), Color(0.97, 0.98, 0.99), true)

	# -------------------------------------------------------------------------
	# 4. Hệ kết cấu thép thực địa: xà gồ dọc cắt vát miter, cột 12 cạnh trên
	#    bệ đế bê tông xám, giàn dọc Warren, vì kèo ngang + giằng gió chữ X.
	# -------------------------------------------------------------------------
	var c_steel_lo := Color(0.86, 0.88, 0.90)
	var c_steel_hi := Color(0.99, 0.99, 1.0)
	var c_pur_lo := Color(0.84, 0.86, 0.89)
	var c_pur_hi := Color(0.98, 0.99, 1.0)
	var c_rust_lo := Color(0.82, 0.83, 0.85)
	var c_rust_hi := Color(0.96, 0.97, 0.98)

	var pur_w: float = 0.046
	var pur_h: float = 0.054
	var pur_gap: float = 0.011
	var raf_h: float = 0.070
	var rafter_drop: float = pur_gap + pur_h + raf_h * 0.5
	var g_off: float = ft + 0.030
	var pur_end_trim: float = g_off + 0.023

	var purlin_fracs: Array[float] = [0.04, 0.185, 0.33, 0.465, 0.535, 0.67, 0.815, 0.96]
	for u_frac: float in purlin_fracs:
		var slope_nrms: Array[Vector3] = roof_normals_in if u_frac < 0.5 else roof_normals_out
		_add_mitered_purlin_chain(b, key_purlin, pts, dirs, n_outs, n_outs_3d, slope_nrms,
			deck_offs, u_frac, y_deck_eave_bot, y_deck_ridge_bot, pur_w, pur_h, pur_gap,
			pur_end_trim, c_pur_lo, c_pur_hi)

	# 2 thanh xà gồ khóa biên đầu hồi P0, P3 (2 dốc mái đối xứng)
	var y_gb_eave: float = y_deck_eave_bot - pur_gap - 0.025
	var y_gb_ridge: float = y_deck_ridge_bot - pur_gap - 0.025
	var p0_in: Vector2 = d_deck_in_0 + dirs[0] * g_off
	var p0_mid: Vector2 = d_deck_mid_0 + dirs[0] * g_off
	var p0_out: Vector2 = d_deck_out_0 + dirs[0] * g_off
	_add_beam(b, key_purlin, _v3(p0_in, y_gb_eave), _v3(p0_mid, y_gb_ridge), 0.042, 0.050, c_pur_lo, c_pur_hi, true)
	_add_beam(b, key_purlin, _v3(p0_mid, y_gb_ridge), _v3(p0_out, y_gb_eave), 0.042, 0.050, c_pur_lo, c_pur_hi, true)
	var p3_in: Vector2 = d_deck_in_3 - dirs[2] * g_off
	var p3_mid: Vector2 = d_deck_mid_3 - dirs[2] * g_off
	var p3_out: Vector2 = d_deck_out_3 - dirs[2] * g_off
	_add_beam(b, key_purlin, _v3(p3_in, y_gb_eave), _v3(p3_mid, y_gb_ridge), 0.042, 0.050, c_pur_lo, c_pur_hi, true)
	_add_beam(b, key_purlin, _v3(p3_mid, y_gb_ridge), _v3(p3_out, y_gb_eave), 0.042, 0.050, c_pur_lo, c_pur_hi, true)

	var y_raf_eave: float = y_deck_eave_bot - rafter_drop
	var y_raf_ridge: float = y_deck_ridge_bot - rafter_drop
	var y_tie: float = 2.42
	var y_girder_in_top: float = y_tie - 0.024
	var y_girder_in_bot: float = y_girder_in_top - 0.25
	var y_girder_out_top: float = y_tie - 0.024
	var y_girder_out_bot: float = y_girder_out_top - 0.22

	var pad_sz: float = 0.26
	var pad_h: float = 0.26
	var key_pad_conc: String = "be_tong_tru_xam"
	var c_pad_conc_lo := Color(0.84, 0.85, 0.87)
	var c_pad_conc_mid := Color(0.93, 0.94, 0.95)
	var c_pad_conc_top := Color(1.0, 1.0, 1.0)

	# 4.1. Cột & Vì kèo tại 4 trạm chính P0, P1, P2, P3
	for k in 4:
		var orient_dir: Vector2 = dirs[0] if k == 0 else (dirs[2] if k == 3 else (dirs[k - 1] + dirs[k]).normalized())
		var n_inward_ci: Vector2 = n_outs[0] if k == 0 else (n_outs[2] if k == 3 else (n_outs[k - 1] + n_outs[k]).normalized())
		var p_ci: Vector2 = m_col_in[k]
		var p_co: Vector2 = m_col_out[k]

		var r_in_pt: Vector2 = m_deck_in[k]
		var r_out_pt: Vector2 = m_deck_out[k]
		if k == 0:
			r_in_pt = d_deck_in_0 + dirs[0] * (end_inset - ft)
			r_out_pt = d_deck_out_0 + dirs[0] * (end_inset - ft)
		elif k == 3:
			r_in_pt = d_deck_in_3 - dirs[2] * (end_inset - ft)
			r_out_pt = d_deck_out_3 - dirs[2] * (end_inset - ft)

		var tot_sp_k: float = maxf(r_in_pt.distance_to(r_out_pt), 0.01)
		var u_ci_k: float = clampf(r_in_pt.distance_to(p_ci) / tot_sp_k, 0.0, 0.45)
		var u_co_k: float = clampf(1.0 - r_out_pt.distance_to(p_co) / tot_sp_k, 0.55, 1.0)
		var y_r_ci_k: float = lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_ci_k - 1.0))
		var y_r_co_k: float = lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_co_k - 1.0))

		_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, p_ci, orient_dir, n_inward_ci,
			y_girder_in_bot, y_girder_in_top, y_tie, y_r_ci_k, pad_sz, pad_h,
			c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)
		_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, p_co, orient_dir, -n_inward_ci,
			y_girder_out_bot, y_girder_out_top, y_tie, y_r_co_k, pad_sz, pad_h,
			c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)

		if k == 2:
			_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, pts[2], dirs[2], -n_outs[2],
				y_tie - 0.04, y_tie, y_tie, y_raf_ridge, pad_sz, pad_h,
				c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)

		_add_transverse_truss(b, key_steel, key_rust, p_ci, p_co, r_in_pt, r_out_pt,
			y_deck_eave_bot, y_deck_ridge_bot, rafter_drop, raf_h, y_tie,
			y_girder_in_bot, y_girder_out_bot, purlin_fracs, k <= 1, false,
			c_steel_lo, c_steel_hi, c_rust_lo, c_rust_hi)

	# 4.2. Cột & Vì kèo trung gian + Dàn dọc Warren + Giằng gió chữ X dưới mái
	for i in 3:
		var dir_i: Vector2 = dirs[i]
		var n_out_i: Vector2 = n_outs[i]
		var s_list: Array = seg_s_perp[i]

		var in_chain: Array[Vector2] = [m_col_in[i]]
		var out_chain: Array[Vector2] = [m_col_out[i]]

		var u_ci_i: float = clampf((deck_offs[i] - col_offs[i]) / maxf(2.0 * deck_offs[i], 0.01), 0.0, 0.45)
		var u_co_i: float = 1.0 - u_ci_i
		var y_r_ci_i: float = lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_ci_i - 1.0))
		var y_r_co_i: float = lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_co_i - 1.0))

		for s_val_v in s_list:
			var s_val: float = float(s_val_v)
			var p_c: Vector2 = pts[i] + dir_i * s_val
			var p_ci: Vector2 = p_c - n_out_i * col_offs[i]
			var p_co: Vector2 = p_c + n_out_i * col_offs[i]
			var r_in_pt: Vector2 = p_c - n_out_i * deck_offs[i]
			var r_out_pt: Vector2 = p_c + n_out_i * deck_offs[i]

			_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, p_ci, dir_i, n_out_i,
				y_girder_in_bot, y_girder_in_top, y_tie, y_r_ci_i, pad_sz, pad_h,
				c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)
			_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, p_co, dir_i, -n_out_i,
				y_girder_out_bot, y_girder_out_top, y_tie, y_r_co_i, pad_sz, pad_h,
				c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)

			if i == 2:
				_add_column_unit(b, b_ao, key_pad_conc, key_col, key_rust, p_c, dir_i, -n_out_i,
					y_tie - 0.04, y_tie, y_tie, y_raf_ridge, pad_sz, pad_h,
					c_rust_lo, c_rust_hi, c_pad_conc_lo, c_pad_conc_mid, c_pad_conc_top)

			_add_transverse_truss(b, key_steel, key_rust, p_ci, p_co, r_in_pt, r_out_pt,
				y_deck_eave_bot, y_deck_ridge_bot, rafter_drop, raf_h, y_tie,
				y_girder_in_bot, y_girder_out_bot, purlin_fracs, i < 2, i < 2,
				c_steel_lo, c_steel_hi, c_rust_lo, c_rust_hi)

			in_chain.append(p_ci)
			out_chain.append(p_co)

		in_chain.append(m_col_in[i + 1])
		out_chain.append(m_col_out[i + 1])

		var n_bays_seg: int = in_chain.size() - 1
		for idx in range(n_bays_seg):
			_add_warren_girder_bay(b, key_steel, in_chain[idx], in_chain[idx + 1],
				y_girder_in_bot, y_girder_in_top, true, c_steel_lo, c_steel_hi)
		for idx in range(out_chain.size() - 1):
			_add_warren_girder_bay(b, key_steel, out_chain[idx], out_chain[idx + 1],
				y_girder_out_bot, y_girder_out_top, false, c_steel_lo, c_steel_hi)

		# Hệ thanh giằng gió chéo chữ X dưới mái (2 nửa dốc đối xứng)
		var x_bays: Array[int] = []
		if i == 0:
			x_bays = [1, 5, 9, 13]
		elif i == 1:
			x_bays = [1]
		else:
			x_bays = [0, maxi(0, n_bays_seg - 1)]
		for xb_idx: int in x_bays:
			if xb_idx >= 0 and xb_idx < n_bays_seg:
				var mid_a: Vector2 = (in_chain[xb_idx] + out_chain[xb_idx]) * 0.5
				var mid_b: Vector2 = (in_chain[xb_idx + 1] + out_chain[xb_idx + 1]) * 0.5
				_add_roof_wind_x_brace(b, key_steel, key_rust,
					in_chain[xb_idx], in_chain[xb_idx + 1], mid_a, mid_b,
					y_r_ci_i + 0.004, y_raf_ridge - 0.008,
					c_steel_lo, c_steel_hi, c_rust_lo, c_rust_hi)
				_add_roof_wind_x_brace(b, key_steel, key_rust,
					mid_a, mid_b, out_chain[xb_idx], out_chain[xb_idx + 1],
					y_raf_ridge - 0.008, y_r_ci_i + 0.004,
					c_steel_lo, c_steel_hi, c_rust_lo, c_rust_hi)

		# 4.3. Trục tim nhà seg 2: dầm thép dọc + đèn tuýp LED giữa nhịp
		if i == 2:
			var p3_truss_c: Vector2 = pts[3] - dir_i * end_inset
			_add_beam(b, key_steel, _v3(pts[2], y_tie + 0.022), _v3(p3_truss_c, y_tie + 0.022),
				0.042, 0.042, c_steel_lo, c_steel_hi, true)
			_add_beam(b, key_steel, _v3(pts[2], y_raf_ridge - 0.016), _v3(p3_truss_c, y_raf_ridge - 0.016),
				0.040, 0.040, c_steel_lo, c_steel_hi, true)

			var mid_chain: Array[Vector2] = [pts[2]]
			for s_val_v in s_list:
				mid_chain.append(pts[2] + dir_i * float(s_val_v))
			mid_chain.append(p3_truss_c)

			for bi in range(mid_chain.size() - 1):
				var bay_mid: Vector2 = (mid_chain[bi] + mid_chain[bi + 1]) * 0.5
				_add_beam(b, key_steel,
					_v3(bay_mid - dir_i * 0.675, y_tie - 0.012),
					_v3(bay_mid + dir_i * 0.675, y_tie - 0.012),
					0.12, 0.014, c_steel_lo, c_steel_hi, true)
				_add_beam(b, "den_tuyp_trang",
					_v3(bay_mid - dir_i * 0.66, y_tie - 0.036),
					_v3(bay_mid + dir_i * 0.66, y_tie - 0.036),
					0.105, 0.042, Color(1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0), true)

	root.add_child(b.commit("KhungNhaXeMesh"))
	root.add_child(b_ao.commit("KhungNhaXeAOMesh", false))


## Hệ thanh giằng gió chéo chữ X dưới mặt mái (`0.024 × 0.024 m`, `bottom = true`) kèm bản mã dẹt trung tâm chống Z-fighting.
func _add_roof_wind_x_brace(
	b: Builder,
	key_steel: String,
	key_rust: String,
	in_a: Vector2,
	in_b: Vector2,
	out_a: Vector2,
	out_b: Vector2,
	y_x_in: float,
	y_x_out: float,
	c_lo: Color,
	c_hi: Color,
	c_rust_lo: Color,
	c_rust_hi: Color
) -> void:
	var p_ia := _v3(in_a, y_x_in + 0.004)
	var p_ob := _v3(out_b, y_x_out + 0.004)
	var p_oa := _v3(out_a, y_x_out - 0.004)
	var p_ib := _v3(in_b, y_x_in - 0.004)
	_add_beam(b, key_steel, p_ia, p_ob, 0.024, 0.024, c_lo, c_hi, true)
	_add_beam(b, key_steel, p_oa, p_ib, 0.024, 0.024, c_lo, c_hi, true)

	var mid_pt: Vector3 = (p_ia + p_ob + p_oa + p_ib) * 0.25
	var d_along: Vector3 = ((_v3(in_b, y_x_in) - _v3(in_a, y_x_in))).normalized()
	var d_across: Vector3 = ((_v3(out_a, y_x_out) - _v3(in_a, y_x_in))).normalized()
	var n_pl: Vector3 = d_along.cross(d_across).normalized()
	if n_pl.y < 0.0:
		n_pl = -n_pl
	var x_pl: Vector3 = d_along
	var z_pl: Vector3 = x_pl.cross(n_pl).normalized()
	b.box(key_rust, Transform3D(Basis(x_pl, n_pl, z_pl), mid_pt), Vector3(0.082, 0.012, 0.082), c_rust_lo, c_rust_hi, true)


## Dựng 1 dải xà gồ dọc cắt vát miter liên tục qua P1, P2 (`bottom = true`, 0% hở góc V, 0% Z-fighting).
func _add_mitered_purlin_chain(
	b: Builder,
	key: String,
	pts: Array[Vector2],
	dirs: Array[Vector2],
	n_outs: Array[Vector2],
	n_outs_3d: Array[Vector3],
	roof_normals_slope: Array[Vector3],
	deck_offs: Array[float],
	u_frac: float,
	y_ceil_eave: float,
	y_ceil_ridge: float,
	pur_w: float,
	pur_h: float,
	pur_gap: float,
	end_trim: float,
	c_lo: Color,
	c_hi: Color
) -> void:
	var hw_p: float = pur_w * 0.5
	var off_in_arr: Array[float] = []
	var off_out_arr: Array[float] = []
	for i in 3:
		var c_off: float = lerpf(-deck_offs[i], deck_offs[i], u_frac)
		off_in_arr.append(c_off - hw_p)
		off_out_arr.append(c_off + hw_p)

	var ch_in: Array[Vector2] = _trim_chain_ends(_compute_miter_chain(pts, dirs, n_outs, off_in_arr), dirs, end_trim, end_trim)
	var ch_out: Array[Vector2] = _trim_chain_ends(_compute_miter_chain(pts, dirs, n_outs, off_out_arr), dirs, end_trim, end_trim)

	var u_slope: float = 1.0 - absf(2.0 * u_frac - 1.0)
	var y_c_top: float = lerpf(y_ceil_eave, y_ceil_ridge, u_slope) - pur_gap
	var slope_dy: float = (y_ceil_ridge - y_ceil_eave) * (hw_p / maxf(deck_offs[0], 0.5))
	var yt_in: float = y_c_top - slope_dy
	var yt_out: float = y_c_top + slope_dy
	if u_frac >= 0.5:
		yt_in = y_c_top + slope_dy
		yt_out = y_c_top - slope_dy
	var yb_in: float = yt_in - pur_h
	var yb_out: float = yt_out - pur_h

	for i in 3:
		var n_top: Vector3 = roof_normals_slope[i]
		var n_bot: Vector3 = -n_top
		var n_out_s: Vector3 = n_outs_3d[i]
		var n_in_s: Vector3 = -n_out_s

		var ia: Vector2 = ch_in[i]
		var ib: Vector2 = ch_in[i + 1]
		var oa: Vector2 = ch_out[i]
		var ob: Vector2 = ch_out[i + 1]

		b.quad(key, _v3(ia, yt_in), _v3(ib, yt_in), _v3(ob, yt_out), _v3(oa, yt_out), n_top, c_hi, c_hi)
		b.quad(key, _v3(oa, yb_out), _v3(ob, yb_out), _v3(ib, yb_in), _v3(ia, yb_in), n_bot, c_lo, c_lo)
		b.quad(key, _v3(oa, yb_out), _v3(ob, yb_out), _v3(ob, yt_out), _v3(oa, yt_out), n_out_s, c_lo, c_hi)
		b.quad(key, _v3(ib, yb_in), _v3(ia, yb_in), _v3(ia, yt_in), _v3(ib, yt_in), n_in_s, c_lo, c_hi)

	var n0 := Vector3(-dirs[0].x, 0.0, -dirs[0].y)
	var n3 := Vector3(dirs[2].x, 0.0, dirs[2].y)
	b.quad(key, _v3(ch_in[0], yb_in), _v3(ch_out[0], yb_out), _v3(ch_out[0], yt_out), _v3(ch_in[0], yt_in), n0, c_lo, c_hi)
	b.quad(key, _v3(ch_out[3], yb_out), _v3(ch_in[3], yb_in), _v3(ch_in[3], yt_in), _v3(ch_out[3], yt_out), n3, c_lo, c_hi)


## Chia tọa độ s vuông góc dọc từng đoạn sao cho nhịp cột luôn đều (~4.3–4.6 u) và tránh chồng vào cột góc miter.
func _compute_segment_perp_stations(pts: Array[Vector2], dirs: Array[Vector2], m_col_in: Array[Vector2], m_col_out: Array[Vector2]) -> Array:
	var result: Array = []
	for i in 3:
		var dir_i: Vector2 = dirs[i]
		var s_in0: float = (m_col_in[i] - pts[i]).dot(dir_i)
		var s_out0: float = (m_col_out[i] - pts[i]).dot(dir_i)
		var s_in1: float = (m_col_in[i + 1] - pts[i]).dot(dir_i)
		var s_out1: float = (m_col_out[i + 1] - pts[i]).dot(dir_i)

		var s_lo: float = maxf(s_in0, s_out0)
		var s_hi: float = minf(s_in1, s_out1)
		var stations: Array = []

		if i == 0:
			var s_last: float = s_hi - 2.95
			var n_bays: int = maxi(1, roundi((s_last - s_lo) / column_step))
			for k in range(1, n_bays + 1):
				stations.append(lerpf(s_lo, s_last, float(k) / float(n_bays)))
		elif i == 1:
			var span: float = s_hi - s_lo
			if span > 4.2:
				stations.append(lerpf(s_lo, s_hi, 0.3333))
				stations.append(lerpf(s_lo, s_hi, 0.6667))
			elif span > 1.8:
				stations.append(lerpf(s_lo, s_hi, 0.50))
		else:
			var s_first_target: float = s_lo + 0.15
			var n_bays: int = maxi(1, roundi((s_hi - s_first_target) / column_step))
			for k in range(1, n_bays):
				stations.append(lerpf(s_lo, s_hi, float(k) / float(n_bays)))

		result.append(stations)
	return result


## Gân bản mã tam giác vát chéo 3D nằm trên mặt bản mã tròn chân cột, nhúng gọn vào sườn ống thép 0% Z-fighting.
func _add_gusset_fin(
	b: Builder,
	key: String,
	base_center: Vector3,
	dir_out: Vector3,
	dir_side: Vector3,
	r_in: float,
	r_out: float,
	h_toe: float,
	h_top: float,
	thick: float,
	lo: Color,
	hi: Color
) -> void:
	if r_out <= r_in + 0.004 or h_top <= h_toe + 0.004:
		return
	var hs: Vector3 = dir_side * (thick * 0.5)
	var r_top: float = r_in + 0.008
	var v0: Vector3 = base_center + dir_out * r_in
	var v1: Vector3 = base_center + dir_out * r_out
	var v2: Vector3 = base_center + dir_out * r_out + Vector3.UP * h_toe
	var v3: Vector3 = base_center + dir_out * r_top + Vector3.UP * h_top

	var p0: Vector3 = v0 + hs
	var p1: Vector3 = v1 + hs
	var p2: Vector3 = v2 + hs
	var p3: Vector3 = v3 + hs

	var q0: Vector3 = v0 - hs
	var q1: Vector3 = v1 - hs
	var q2: Vector3 = v2 - hs
	var q3: Vector3 = v3 - hs

	var n_slope: Vector3 = (dir_side.cross(v3 - v2)).normalized()
	if n_slope.y < 0.0:
		n_slope = -n_slope

	b.quad(key, p0, p1, p2, p3, dir_side, lo, hi)
	b.quad(key, q3, q2, q1, q0, -dir_side, lo, hi)
	b.quad(key, q1, p1, p2, q2, dir_out, lo, lo)
	b.quad(key, q2, p2, p3, q3, n_slope, lo, hi)


## Cụm cột ống thép thực địa (`s015, s029, s031, s037, s041, s042`):
## - Bệ bê tông vuông `0.285×0.285×0.215 m` chạm đất `y = 0.0` ôm chùm 2 bên bó vỉa + AO mềm quanh phần bệ nhô vào sàn.
## - Bản mã thép TRÒN 12 cạnh + 4 gân tam giác chữ thập + 4 đai ốc bu lông & long đen tròn ở 4 góc chéo 45°.
## - Thân cột ống 12 cạnh dùng CÙNG MỘT vật liệu `cot_thep_son_kem` xuyên suốt lên đỡ thanh kèo mái, chia 4 khúc màu nối tiếp 100%.
func _add_column_unit(
	b: Builder,
	b_ao: Builder,
	key_curb: String,
	key_col: String,
	key_rust: String,
	xz: Vector2,
	orient_dir: Vector2,
	inward_dir_2d: Vector2,
	y_girder_bot: float,
	y_girder_top: float,
	y_tie: float,
	y_rafter_here: float,
	pad_sz_eff: float,
	pad_h: float,
	c_rust_lo: Color,
	c_rust_hi: Color,
	c_curb_lo: Color,
	c_curb_mid: Color,
	c_curb_hi: Color
) -> void:
	var z_ax := Vector3(orient_dir.x, 0.0, orient_dir.y).normalized()
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var basis := Basis(x_ax, Vector3.UP, z_ax)

	# 1. Bệ trụ vuông chạm đất `y = 0.0` ôm chùm hai bên gờ bó vỉa + cổ vát 4 mặt
	var y_pad0: float = 0.0
	var neck_h: float = 0.024
	var y_neck: float = maxf(0.05, pad_h - neck_h)
	var body_h: float = y_neck - y_pad0
	var pad_top_sz: float = maxf(0.180, pad_sz_eff - 0.044)

	b.box(key_curb, Transform3D(basis, Vector3(xz.x, y_pad0 + body_h * 0.5, xz.y)), Vector3(pad_sz_eff, body_h, pad_sz_eff), c_curb_lo, c_curb_mid, false)
	_add_frustum_box(b, key_curb, Transform3D(basis, Vector3(xz.x, y_neck, xz.y)), Vector2(pad_sz_eff, pad_sz_eff), Vector2(pad_top_sz, pad_top_sz), pad_h - y_neck, c_curb_mid, c_curb_hi, true)

	# Vành AO mềm quanh phần chân bệ trụ nhô vào mặt sàn bê tông (`y = slab_height + 0.0040`)
	var in_2d: Vector2 = inward_dir_2d.normalized()
	var tang_2d := Vector2(-in_2d.y, in_2d.x)
	var hp: float = pad_sz_eff * 0.5
	var ao_w_pad: float = 0.085
	var y_pao: float = slab_height + 0.0040
	var c_pao_in := Color(0.14, 0.13, 0.11, 0.24)
	var c_pao_out := Color(0.14, 0.13, 0.11, 0.0)
	var pi0: Vector2 = xz + in_2d * 0.076 - tang_2d * hp
	var pi1: Vector2 = xz + in_2d * hp - tang_2d * hp
	var pi2: Vector2 = xz + in_2d * hp + tang_2d * hp
	var pi3: Vector2 = xz + in_2d * 0.076 + tang_2d * hp
	var po0: Vector2 = pi0 - tang_2d * ao_w_pad
	var po1: Vector2 = pi1 + (in_2d - tang_2d) * ao_w_pad
	var po2: Vector2 = pi2 + (in_2d + tang_2d) * ao_w_pad
	var po3: Vector2 = pi3 + tang_2d * ao_w_pad
	b_ao.quad("ao_vien_bon", _v3(pi0, y_pao), _v3(pi1, y_pao), _v3(po1, y_pao), _v3(po0, y_pao), Vector3.UP, c_pao_in, c_pao_out)
	b_ao.quad("ao_vien_bon", _v3(pi1, y_pao), _v3(pi2, y_pao), _v3(po2, y_pao), _v3(po1, y_pao), Vector3.UP, c_pao_in, c_pao_out)
	b_ao.quad("ao_vien_bon", _v3(pi2, y_pao), _v3(pi3, y_pao), _v3(po3, y_pao), _v3(po2, y_pao), Vector3.UP, c_pao_in, c_pao_out)

	# 2. Bản mã thép TRÒN 12 cạnh + 4 gân tam giác chữ thập + 4 đai ốc bu lông góc chéo 45°
	var y_base: float = pad_h
	var bp_h: float = 0.018
	var y_bp_top: float = y_base + bp_h
	var r_bp: float = minf(0.092, pad_top_sz * 0.5 - 0.008)
	_add_capped_cylinder(b, key_rust, xz, y_base, y_bp_top, r_bp, 12, c_rust_lo, c_rust_hi, true, false)

	var bolt_r: float = r_bp * 0.72
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var b_off3: Vector3 = basis * (Vector3(sx, 0.0, sz).normalized() * bolt_r)
			var b_xz := Vector2(xz.x + b_off3.x, xz.y + b_off3.z)
			_add_capped_cylinder(b, key_rust, b_xz, y_bp_top, y_bp_top + 0.005, 0.013, 8, c_rust_lo, c_rust_hi, true, false)
			_add_capped_cylinder(b, key_rust, b_xz, y_bp_top + 0.005, y_bp_top + 0.019, 0.0085, 8, c_rust_lo, c_rust_hi, true, false)

	var fin_center := Vector3(xz.x, y_bp_top, xz.y)
	var r_fin_in: float = maxf(0.032, column_radius - 0.010)
	var r_fin_out: float = r_bp - 0.006
	_add_gusset_fin(b, key_rust, fin_center, x_ax, z_ax, r_fin_in, r_fin_out, 0.020, 0.098, 0.014, c_rust_lo, c_rust_hi)
	_add_gusset_fin(b, key_rust, fin_center, -x_ax, -z_ax, r_fin_in, r_fin_out, 0.020, 0.098, 0.014, c_rust_lo, c_rust_hi)
	_add_gusset_fin(b, key_rust, fin_center, z_ax, -x_ax, r_fin_in, r_fin_out, 0.020, 0.098, 0.014, c_rust_lo, c_rust_hi)
	_add_gusset_fin(b, key_rust, fin_center, -z_ax, x_ax, r_fin_in, r_fin_out, 0.020, 0.098, 0.014, c_rust_lo, c_rust_hi)

	# 3. Thân cột ống 12 cạnh dùng CÙNG MỘT vật liệu `key_col` xuyên suốt lên đỡ thanh kèo mái (AO xám thép nguội)
	var y_col_top: float = maxf(y_tie + 0.04, y_rafter_here - 0.022)
	var y_s1: float = minf(y_col_top - 0.30, 0.48)
	var y_s2: float = minf(y_col_top - 0.20, 0.92)
	var y_s3: float = minf(y_col_top - 0.10, 1.62)

	var col_c0 := Color(0.72, 0.74, 0.77)
	var col_c1 := Color(0.82, 0.84, 0.87)
	var col_c2 := Color(0.90, 0.92, 0.94)
	var col_c3 := Color(0.96, 0.97, 0.99)
	var col_c4 := Color(1.0, 1.0, 1.0)

	_add_capped_cylinder(b, key_col, xz, y_bp_top, y_s1, column_radius, 12, col_c0, col_c1, false, false)
	_add_capped_cylinder(b, key_col, xz, y_s1, y_s2, column_radius, 12, col_c1, col_c2, false, false)
	_add_capped_cylinder(b, key_col, xz, y_s2, y_s3, column_radius, 12, col_c2, col_c3, false, false)
	_add_capped_cylinder(b, key_col, xz, y_s3, y_col_top, column_radius, 12, col_c3, col_c4, false, false)

	# 4. Đai bích gọn tại `y_tie`, bản mã đỡ thanh kèo tại `y_col_top` & 2 đai hàn kín đáy (`bottom = true`)
	var c_ring_lo := Color(0.82, 0.84, 0.87)
	b.box(key_col, Transform3D(basis, Vector3(xz.x, y_tie - 0.008, xz.y)), Vector3(0.108, 0.016, 0.108), c_ring_lo, col_c4, true)
	b.box(key_col, Transform3D(basis, Vector3(xz.x, y_col_top, xz.y)), Vector3(0.102, 0.016, 0.102), c_ring_lo, col_c4, true)
	_add_capped_cylinder(b, key_col, xz, y_girder_top - 0.013, y_girder_top + 0.013, column_radius + 0.009, 12, c_ring_lo, col_c4, true, true)
	_add_capped_cylinder(b, key_col, xz, y_girder_bot - 0.013, y_girder_bot + 0.013, column_radius + 0.009, 12, c_ring_lo, col_c4, true, true)


## Dàn dầm kèo dọc đôi chữ V:
## - Hàng cột trong (`with_verticals = true`): đủ thanh đứng ở mọi nút `\|/|\|/` (`s029, s031, s041, s042`).
## - Hàng cột ngoài (`with_verticals = false`): chữ V thoáng sắc nét `/\/\/\` kèm 1 thanh đứng mảnh giữa nhịp (`s032`).
## - Bản mã thép dẹt mỏng phẳng trong lòng cánh (`0.018 m < 0.044 m`), xóa sạch các cục hộp nâu thô lồi ra ngoài.
func _add_warren_girder_bay(
	b: Builder,
	key_steel: String,
	pa: Vector2,
	pb: Vector2,
	y_bot: float,
	y_top: float,
	with_verticals: bool,
	c_lo: Color,
	c_hi: Color
) -> void:
	var span: float = pa.distance_to(pb)
	if span < 0.30:
		return

	var d_dir: Vector2 = (pb - pa) / span
	var chord_trim: float = minf(column_radius * 0.86, span * 0.08)
	var ca: Vector2 = pa + d_dir * chord_trim
	var cb: Vector2 = pb - d_dir * chord_trim
	_add_beam(b, key_steel, _v3(ca, y_top), _v3(cb, y_top), 0.044, 0.044, c_lo, c_hi, true)
	_add_beam(b, key_steel, _v3(ca, y_bot), _v3(cb, y_bot), 0.044, 0.044, c_lo, c_hi, true)

	var n_half: int = clampi(roundi(span / 0.56), 4, 14)
	if (n_half % 2) != 0:
		n_half = mini(n_half + 1, 14)

	var web_trim: float = minf(column_radius + 0.020, span * 0.10)
	var p_start: Vector2 = pa + d_dir * web_trim
	var p_end: Vector2 = pb - d_dir * web_trim

	var z_ax := Vector3(d_dir.x, 0.0, d_dir.y).normalized()
	var x_ax := Vector3.UP.cross(z_ax).normalized()
	var g_basis := Basis(x_ax, Vector3.UP, z_ax)
	var c_diag_lo := Color(0.79, 0.70, 0.61)
	var c_diag_hi := Color(0.97, 0.95, 0.93)
	var c_plate_lo := Color(0.83, 0.79, 0.75)

	for k in n_half:
		var t0: float = float(k) / float(n_half)
		var t1: float = float(k + 1) / float(n_half)
		var q0: Vector2 = p_start.lerp(p_end, t0)
		var q1: Vector2 = p_start.lerp(p_end, t1)
		var y0: float = y_bot if (k % 2) == 0 else y_top
		var y1: float = y_top if (k % 2) == 0 else y_bot
		_add_beam(b, key_steel, _v3(q0, y0), _v3(q1, y1), 0.032, 0.032, c_diag_lo, c_diag_hi, true)

		if k > 0:
			if with_verticals or k == n_half / 2:
				_add_beam(b, key_steel, _v3(q0, y_bot), _v3(q0, y_top), 0.028, 0.028, c_lo, c_hi, true)
			b.box(key_steel, Transform3D(g_basis, _v3(q0, y0)), Vector3(0.018, 0.040, 0.056), c_plate_lo, c_hi, true)


## Vì kèo ngang 4 khoang chuẩn (`t_nodes = [0.0, 0.22, 0.45, 0.68, 0.88]`):
## - Chạc chữ V hướng lên phía trên đỉnh cột trong (đỡ đầu mái đua trước & bụng thanh cánh trên như `s029, s041`).
## - 7 bát thép chữ L đỡ 7 thanh xà gồ dọc (`s041`), bản mã nút dẹt mỏng không lồi cục nâu.
func _add_transverse_truss(
	b: Builder,
	key_steel: String,
	key_rust: String,
	p_in: Vector2,
	p_out: Vector2,
	r_in: Vector2,
	r_out: Vector2,
	y_ceil_eave: float,
	y_ceil_ridge: float,
	raf_drop: float,
	raf_h: float,
	y_tie: float,
	y_girder_in_bot: float,
	y_girder_out_bot: float,
	purlin_fracs: Array[float],
	has_lower_knee: bool,
	emit_truss_led: bool,
	c_lo: Color,
	c_hi: Color,
	c_rust_lo: Color,
	c_rust_hi: Color
) -> void:
	var y_raf_eave: float = y_ceil_eave - raf_drop
	var y_raf_ridge: float = y_ceil_ridge - raf_drop
	var r_mid: Vector2 = (r_in + r_out) * 0.5
	var p_mid: Vector2 = (p_in + p_out) * 0.5
	var span_cols: float = p_in.distance_to(p_out)
	var y_tie_chord: float = y_tie + 0.022

	var tr_dir: Vector2 = (p_out - p_in) / maxf(span_cols, 0.01)
	var tr_z := Vector3(tr_dir.x, 0.0, tr_dir.y).normalized()
	var tr_x := Vector3.UP.cross(tr_z).normalized()
	var tr_basis := Basis(tr_x, Vector3.UP, tr_z)

	var c_web_lo := Color(0.76, 0.79, 0.83)
	var c_plate_lo := Color(0.80, 0.82, 0.86)

	var total_roof_span: float = maxf(r_in.distance_to(r_out), 0.01)
	var u_col_in: float = clampf(r_in.distance_to(p_in) / total_roof_span, 0.0, 0.45)
	var u_col_out: float = clampf(1.0 - r_out.distance_to(p_out) / total_roof_span, 0.55, 1.0)
	var y_top_at := func(t: float) -> float:
		var u_t: float = lerpf(u_col_in, u_col_out, t)
		return lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_t - 1.0))

	# 1. Hai thanh cánh trên dốc đối xứng 2 mái, đỉnh chạm `r_mid` tại `y_raf_ridge`
	var raf_a: Vector2 = r_in.lerp(r_out, 0.012)
	var raf_b: Vector2 = r_in.lerp(r_out, 0.988)
	var y_raf_eave_lo: float = lerpf(y_raf_eave, y_raf_ridge, 0.024)
	_add_beam(b, key_steel, _v3(raf_a, y_raf_eave_lo), _v3(r_mid, y_raf_ridge), 0.052, raf_h, c_lo, c_hi, true)
	_add_beam(b, key_steel, _v3(r_mid, y_raf_ridge), _v3(raf_b, y_raf_eave_lo), 0.052, raf_h, c_lo, c_hi, true)

	b.box(key_steel, Transform3D(tr_basis, _v3(r_mid, y_raf_ridge - 0.012)), Vector3(0.018, 0.068, 0.140), c_plate_lo, c_hi, true)

	# 2. Thanh cánh dưới ngang đặt trên bích cột `y_tie`
	_add_beam(b, key_steel, _v3(p_in, y_tie_chord), _v3(p_out, y_tie_chord), 0.044, 0.044, c_lo, c_hi, true)

	# 3. Bát thép chữ L đỡ xà gồ dọc trên lưng kèo, cao độ theo đường dốc 2 mái đối xứng
	for u_f: float in purlin_fracs:
		var p_pur: Vector2 = r_in.lerp(r_out, u_f) + tr_dir * 0.030
		var y_raf_at: float = lerpf(y_raf_eave, y_raf_ridge, 1.0 - absf(2.0 * u_f - 1.0))
		b.box(key_rust, Transform3D(tr_basis, _v3(p_pur, y_raf_at + raf_h * 0.5 + 0.015)), Vector3(0.044, 0.030, 0.014), c_rust_lo, c_rust_hi, true)

	# 4. Hệ bụng vì kèo đối xứng `/|\`: trụ đứng giữa nhịp + 2 thanh đứng 1/4 + 4 thanh chéo
	_add_beam(b, key_steel, _v3(p_mid, y_tie_chord), _v3(p_mid, y_raf_ridge), 0.034, 0.034, c_lo, c_hi, true)

	for t_q: float in [0.25, 0.75]:
		var p_q: Vector2 = p_in.lerp(p_out, t_q)
		var y_q: float = y_top_at.call(t_q)
		if y_q - y_tie_chord > 0.045:
			_add_beam(b, key_steel, _v3(p_q, y_tie_chord), _v3(p_q, y_q), 0.028, 0.028, c_lo, c_hi, true)

	var t_diag: Array[float] = [0.0, 0.25, 0.50, 0.75, 1.0]
	for i in range(t_diag.size() - 1):
		var t0: float = t_diag[i]
		var t1: float = t_diag[i + 1]
		var xz0: Vector2 = p_in.lerp(p_out, t0)
		var xz1: Vector2 = p_in.lerp(p_out, t1)
		var y_top0: float = y_top_at.call(t0)
		var y_top1: float = y_top_at.call(t1)
		if i < 2:
			_add_beam(b, key_steel, _v3(xz0, y_tie_chord), _v3(xz1, y_top1), 0.030, 0.030, c_web_lo, c_hi, true)
		else:
			_add_beam(b, key_steel, _v3(xz0, y_top0), _v3(xz1, y_tie_chord), 0.030, 0.030, c_web_lo, c_hi, true)

	for t_n: float in [0.25, 0.50, 0.75]:
		var p_n: Vector2 = p_in.lerp(p_out, t_n)
		var y_n: float = y_top_at.call(t_n)
		b.box(key_steel, Transform3D(tr_basis, _v3(p_n, y_n - 0.018)), Vector3(0.016, 0.036, 0.050), c_plate_lo, c_hi, true)

	# 5. Tay chống xiên đỡ đầu mái đua trước / sau, đối xứng qua đỉnh
	var p_in_eave: Vector2 = r_in.lerp(r_out, 0.018)
	var y_in_eave: float = lerpf(y_raf_eave, y_raf_ridge, 0.036) - 0.022
	_add_beam(b, key_steel, _v3(p_in, y_tie + 0.012), _v3(p_in_eave, y_in_eave), 0.036, 0.036, c_web_lo, c_hi, true)

	var p_out_eave: Vector2 = r_out.lerp(r_in, 0.018)
	var y_out_eave: float = lerpf(y_raf_eave, y_raf_ridge, 0.036) - 0.022
	_add_beam(b, key_steel, _v3(p_out, y_tie - 0.012), _v3(p_out_eave, y_out_eave), 0.034, 0.034, c_web_lo, c_hi, true)

	if has_lower_knee and span_cols > 1.0:
		var p_in_knee: Vector2 = p_in.lerp(p_out, 0.105)
		_add_beam(b, key_steel, _v3(p_in, y_girder_in_bot + 0.022), _v3(p_in_knee, y_tie_chord), 0.034, 0.034, c_web_lo, c_hi, true)

		var p_out_knee: Vector2 = p_out.lerp(p_in, 0.105)
		_add_beam(b, key_steel, _v3(p_out, y_girder_out_bot + 0.022), _v3(p_out_knee, y_tie_chord), 0.034, 0.034, c_web_lo, c_hi, true)

	# 6. Đèn tuýp LED 1.25 m gắn dưới thanh cánh dưới giữa nhịp
	if emit_truss_led and span_cols >= 1.50:
		var y_light: float = y_tie_chord - 0.048
		b.box(key_steel, Transform3D(tr_basis, _v3(p_mid, y_tie_chord - 0.024)), Vector3(0.12, 0.012, 1.41), c_lo, c_hi, true)
		b.box("den_tuyp_trang", Transform3D(tr_basis, _v3(p_mid, y_light)), Vector3(0.11, 0.045, 1.38), Color(0.96, 0.99, 1.0), Color(1.0, 1.0, 1.0), true)


func _w2l(wx: float, wz: float) -> Vector2:
	return Vector2(wx - ORIGIN_WORLD_XZ.x, wz - ORIGIN_WORLD_XZ.y)


## Bồn đất lá khô nâng cao khúc cua trong Đông-Bắc (`X_world [62.20..64.56]`, `Z_world [-24.80..+1.80]`):
## - Bó vỉa bê tông xám cũ 5 cạnh kín (`bo_via_bon_dong`, `0.14 × 0.16 m`) vát mép 45° + viền AO ngoài lối đi (`alpha = 0.25`).
## - Dải bê tông nối liền (`key_slab`, `y = 0.0345`) khử khe cỏ 0 mm giữa sàn nhà xe và bó vỉa, né mọi bệ cột ra sàn bê tông.
## - Mặt lòng bồn đất lá khô nâu dày (`nen_bon_dat_co_dong`, `y = 0.104..0.118 m`).
func _add_east_planter(b: Builder, b_ao: Builder, mats: Dictionary, key_slab: String) -> void:
	var cw_p: float = 0.14
	var ch_p: float = 0.16
	var bev_p: float = 0.018
	var y_psh: float = ch_p - bev_p

	var c_pc_lo := Color(0.78, 0.76, 0.74)
	var c_pc_mid := Color(0.93, 0.92, 0.90)
	var c_pc_top := Color(1.00, 0.99, 0.97)

	var p_out: Array[Vector2] = [
		_w2l(62.65, -24.80),
		_w2l(62.20, -24.80),
		_w2l(62.20, 1.80),
		_w2l(64.56, 1.80),
		_w2l(64.56, -21.10),
	]

	var center_p := Vector2.ZERO
	for k in 5:
		center_p += p_out[k]
	center_p /= 5.0

	var n2_out: Array[Vector2] = []
	for e in 5:
		var a: Vector2 = p_out[e]
		var b_pt: Vector2 = p_out[(e + 1) % 5]
		var d: Vector2 = b_pt - a
		var n2 := Vector2(d.y, -d.x).normalized()
		if n2.dot(a - center_p) < 0.0:
			n2 = -n2
		n2_out.append(n2)

	var p_ob: Array[Vector2] = []
	var p_ib: Array[Vector2] = []
	var p_in: Array[Vector2] = []
	for k in 5:
		var kp: int = (k + 4) % 5
		var a_prev: Vector2 = p_out[kp]
		var b_prev: Vector2 = p_out[k]
		var a_cur: Vector2 = p_out[k]
		var b_cur: Vector2 = p_out[(k + 1) % 5]
		var d_prev: Vector2 = (b_prev - a_prev).normalized()
		var d_cur: Vector2 = (b_cur - a_cur).normalized()
		var n_prev: Vector2 = n2_out[kp]
		var n_cur: Vector2 = n2_out[k]
		p_ob.append(_intersect_lines_2d(a_prev - n_prev * bev_p, d_prev, a_cur - n_cur * bev_p, d_cur))
		p_ib.append(_intersect_lines_2d(a_prev - n_prev * (cw_p - bev_p), d_prev, a_cur - n_cur * (cw_p - bev_p), d_cur))
		p_in.append(_intersect_lines_2d(a_prev - n_prev * cw_p, d_prev, a_cur - n_cur * cw_p, d_cur))

	var y_ap: float = 0.0345
	var c_ap := Color(0.84, 0.82, 0.79)
	var ap_a0: Vector2 = p_out[0]
	var ap_a1: Vector2 = p_out[4]
	var ap_b0: Vector2 = _w2l(62.76, -24.80)
	var ap_b1: Vector2 = _w2l(64.67, -21.104)
	var ap_c0: Vector2 = _w2l(64.67, 1.80)
	b.quad(key_slab, _v3(ap_a0, y_ap), _v3(ap_b0, y_ap), _v3(ap_b1, y_ap), _v3(ap_a1, y_ap), Vector3.UP, c_ap, c_ap)
	b.quad(key_slab, _v3(ap_a1, y_ap), _v3(ap_b1, y_ap), _v3(ap_c0, y_ap), _v3(p_out[3], y_ap), Vector3.UP, c_ap, c_ap)

	for seg in 5:
		var n_out_c := Vector3(n2_out[seg].x, 0.0, n2_out[seg].y)
		var n_in_c: Vector3 = -n_out_c
		var nb_out: Vector3 = (n_out_c + Vector3.UP).normalized()
		var nb_in: Vector3 = (n_in_c + Vector3.UP).normalized()

		var oa: Vector2 = p_out[seg]
		var ob: Vector2 = p_out[(seg + 1) % 5]
		var oba: Vector2 = p_ob[seg]
		var obb: Vector2 = p_ob[(seg + 1) % 5]
		var iba: Vector2 = p_ib[seg]
		var ibb: Vector2 = p_ib[(seg + 1) % 5]
		var ia: Vector2 = p_in[seg]
		var ib: Vector2 = p_in[(seg + 1) % 5]

		b.quad("bo_via_bon_dong", _v3(oa, 0.0), _v3(ob, 0.0), _v3(ob, y_psh), _v3(oa, y_psh), n_out_c, c_pc_lo, c_pc_mid)
		b.quad("bo_via_bon_dong", _v3(oa, y_psh), _v3(ob, y_psh), _v3(obb, ch_p), _v3(oba, ch_p), nb_out, c_pc_mid, c_pc_top)
		b.quad("bo_via_bon_dong", _v3(oba, ch_p), _v3(obb, ch_p), _v3(ibb, ch_p), _v3(iba, ch_p), Vector3.UP, c_pc_top, c_pc_top)
		b.quad("bo_via_bon_dong", _v3(ia, y_psh), _v3(ib, y_psh), _v3(ibb, ch_p), _v3(iba, ch_p), nb_in, c_pc_mid, c_pc_top)
		b.quad("bo_via_bon_dong", _v3(ia, 0.068), _v3(ib, 0.068), _v3(ib, y_psh), _v3(ia, y_psh), n_in_c, c_pc_lo, c_pc_mid)

	var z0: float = p_in[0].y
	var z1: float = p_in[0].y
	for k in 5:
		z0 = minf(z0, p_in[k].y)
		z1 = maxf(z1, p_in[k].y)
	var bw: float = maxf(0.1, 64.56 - 62.20 - cw_p * 2.0)
	var bl: float = maxf(0.1, z1 - z0)

	if mats.has("nen_bon_dat_co_dong"):
		var sm_p: ShaderMaterial = mats["nen_bon_dat_co_dong"]
		sm_p.set_shader_parameter("bed_size", Vector2(bw, bl))

	var nx_grid: int = 6
	var nz_grid: int = 24
	var c_bed := Color(0.99, 0.99, 0.97)

	for iz in nz_grid:
		var vz0: float = float(iz) / float(nz_grid)
		var vz1: float = float(iz + 1) / float(nz_grid)
		var za: float = lerpf(z0, z1, vz0)
		var zb: float = lerpf(z0, z1, vz1)

		var xa_l: float = INF
		var xa_r: float = -INF
		var xb_l: float = INF
		var xb_r: float = -INF
		for k in 5:
			var a: Vector2 = p_in[k]
			var b_pt: Vector2 = p_in[(k + 1) % 5]
			if absf(b_pt.y - a.y) > 1e-6:
				var ta: float = (za - a.y) / (b_pt.y - a.y)
				if ta >= 0.0 and ta <= 1.0:
					var xa_hit: float = a.x + (b_pt.x - a.x) * ta
					xa_l = minf(xa_l, xa_hit)
					xa_r = maxf(xa_r, xa_hit)
				var tb: float = (zb - a.y) / (b_pt.y - a.y)
				if tb >= 0.0 and tb <= 1.0:
					var xb_hit: float = a.x + (b_pt.x - a.x) * tb
					xb_l = minf(xb_l, xb_hit)
					xb_r = maxf(xb_r, xb_hit)
		if xa_l > xa_r or xb_l > xb_r:
			continue

		for ix in nx_grid:
			var ux0: float = float(ix) / float(nx_grid)
			var ux1: float = float(ix + 1) / float(nx_grid)
			var xa0: float = lerpf(xa_l, xa_r, ux0)
			var xa1: float = lerpf(xa_l, xa_r, ux1)
			var xb0: float = lerpf(xb_l, xb_r, ux0)
			var xb1: float = lerpf(xb_l, xb_r, ux1)

			var d00: float = _d_min_ring(Vector2(xa0, za), p_in)
			var d10: float = _d_min_ring(Vector2(xa1, za), p_in)
			var d11: float = _d_min_ring(Vector2(xb1, zb), p_in)
			var d01: float = _d_min_ring(Vector2(xb0, zb), p_in)

			var y00: float = lerpf(0.104, 0.118, clampf(d00 / 0.60, 0.0, 1.0))
			var y10: float = lerpf(0.104, 0.118, clampf(d10 / 0.60, 0.0, 1.0))
			var y11: float = lerpf(0.104, 0.118, clampf(d11 / 0.60, 0.0, 1.0))
			var y01: float = lerpf(0.104, 0.118, clampf(d01 / 0.60, 0.0, 1.0))

			var p00 := Vector3(xa0, y00, za)
			var p10 := Vector3(xa1, y10, za)
			var p11 := Vector3(xb1, y11, zb)
			var p01 := Vector3(xb0, y01, zb)
			var uv00 := Vector2(d00, 0.0)
			var uv10 := Vector2(d10, 0.0)
			var uv11 := Vector2(d11, 0.0)
			var uv01 := Vector2(d01, 0.0)

			_quad_uv(b, "nen_bon_dat_co_dong", p00, p10, p11, p01, Vector3.UP, uv00, uv10, uv11, uv01, c_bed, c_bed, Vector2.ZERO)

	var ao_w: float = 0.18
	var y_ao: float = 0.0305
	var c_ao_in := Color(0.16, 0.15, 0.13, 0.25)
	var c_ao_out := Color(0.16, 0.15, 0.13, 0.0)
	for seg in 3:
		var oa: Vector2 = p_out[seg]
		var ob: Vector2 = p_out[seg + 1]
		var n2: Vector2 = n2_out[seg]
		var oa_o: Vector2 = oa + n2 * ao_w
		var ob_o: Vector2 = ob + n2 * ao_w
		b_ao.quad("ao_vien_bon",
			_v3(oa, y_ao), _v3(ob, y_ao),
			_v3(ob_o, y_ao), _v3(oa_o, y_ao),
			Vector3.UP, c_ao_in, c_ao_out)


func _d_min_ring(pt: Vector2, ring: Array[Vector2]) -> float:
	var d_min: float = INF
	var n: int = ring.size()
	for k in n:
		var a: Vector2 = ring[k]
		var b_pt: Vector2 = ring[(k + 1) % n]
		var ab: Vector2 = b_pt - a
		var len2: float = ab.length_squared()
		var t: float = 0.0
		if len2 > 1e-9:
			t = clampf((pt - a).dot(ab) / len2, 0.0, 1.0)
		var proj: Vector2 = a + ab * t
		d_min = minf(d_min, pt.distance_to(proj))
	return d_min


## Dựng dải diềm tôn chấn phẳng đỏ cam ("mai_nha_xe_hong", `UV2.x = 1.0`) có gờ mép gập chữ C quay vào trong ở đáy (`bottom = true`).
func _add_fascia_strip(
	b: Builder,
	key: String,
	out_a: Vector2,
	out_b: Vector2,
	in_a: Vector2,
	in_b: Vector2,
	lip_a: Vector2,
	lip_b: Vector2,
	y_bot_a: float,
	y_top_a: float,
	y_bot_b: float,
	y_top_b: float,
	n_out_xz: Vector3,
	n_roof_top: Vector3,
	c_lo: Color,
	c_hi: Color
) -> void:
	var n_in_xz: Vector3 = -n_out_xz
	var n_roof_bot: Vector3 = -n_roof_top
	var uv2_flat := Vector2(1.0, 0.0)

	var seg_len: float = out_a.distance_to(out_b)
	var h_a: float = maxf(0.02, y_top_a - y_bot_a)
	var h_b: float = maxf(0.02, y_top_b - y_bot_b)
	var lip_t: float = 0.018
	var w_top: float = out_a.distance_to(in_a)
	var w_bot: float = out_a.distance_to(lip_a)
	var w_shelf: float = in_a.distance_to(lip_a)

	_quad_uv(b, key,
		_v3(out_a, y_bot_a), _v3(out_b, y_bot_b),
		_v3(out_b, y_top_b), _v3(out_a, y_top_a),
		n_out_xz,
		Vector2(0.0, 0.0), Vector2(seg_len, 0.0), Vector2(seg_len, h_b), Vector2(0.0, h_a),
		c_lo, c_hi, uv2_flat)

	_quad_uv(b, key,
		_v3(in_a, y_top_a), _v3(in_b, y_top_b),
		_v3(out_b, y_top_b), _v3(out_a, y_top_a),
		n_roof_top,
		Vector2(0.0, 0.0), Vector2(seg_len, 0.0), Vector2(seg_len, w_top), Vector2(0.0, w_top),
		c_hi, c_hi, uv2_flat)

	_quad_uv(b, key,
		_v3(in_b, y_bot_b + lip_t), _v3(in_a, y_bot_a + lip_t),
		_v3(in_a, y_top_a), _v3(in_b, y_top_b),
		n_in_xz,
		Vector2(seg_len, lip_t), Vector2(0.0, lip_t), Vector2(0.0, h_a), Vector2(seg_len, h_b),
		c_lo, c_hi, uv2_flat)

	_quad_uv(b, key,
		_v3(lip_a, y_bot_a + lip_t), _v3(lip_b, y_bot_b + lip_t),
		_v3(in_b, y_bot_b + lip_t), _v3(in_a, y_bot_a + lip_t),
		n_roof_top,
		Vector2(0.0, 0.0), Vector2(seg_len, 0.0), Vector2(seg_len, w_shelf), Vector2(0.0, w_shelf),
		c_lo, c_hi, uv2_flat)

	_quad_uv(b, key,
		_v3(lip_b, y_bot_b), _v3(lip_a, y_bot_a),
		_v3(lip_a, y_bot_a + lip_t), _v3(lip_b, y_bot_b + lip_t),
		n_in_xz,
		Vector2(seg_len, 0.0), Vector2(0.0, 0.0), Vector2(0.0, lip_t), Vector2(seg_len, lip_t),
		c_lo, c_lo, uv2_flat)

	_quad_uv(b, key,
		_v3(out_a, y_bot_a), _v3(out_b, y_bot_b),
		_v3(lip_b, y_bot_b), _v3(lip_a, y_bot_a),
		n_roof_bot,
		Vector2(0.0, 0.0), Vector2(seg_len, 0.0), Vector2(seg_len, w_bot), Vector2(0.0, w_bot),
		c_lo, c_lo, uv2_flat)


## Chi tiết cửa Nam (`#18`): tủ/bục soát vé lùi sâu trục giữa (Z_world = -3.85) để đầu lối vào thoáng đúng phối cảnh `p18`, biển treo "NHÀ XE", góc trực bảo vệ bên trái. Mép Đông để thoáng 100% (chỉ còn hàng cột thép mảnh + hàng cây xanh + xe máy đen).
func _add_south_entrance_details(b: Builder, y_slab: float) -> void:
	var c_ao_lo := Color(0.82, 0.84, 0.86)
	var c_ao_hi := Color.WHITE
	var c_ao_wood_lo := Color(0.74, 0.72, 0.70)
	var c_ao_wood_hi := Color(0.94, 0.92, 0.90)

	# 1) Không còn rãnh thoát nước cắt ngang P3 — đã xóa hoàn toàn.

	# 2) Bục/tủ soát vé đặt lùi sâu vào trong trên trục giữa (Z_world = -3.85), không có hộp đồng hồ trên nóc
	var p_cab: Vector2 = _w2l(67.35, -3.85)

	b.box("thep_song_toi", Transform3D(Basis.IDENTITY, _v3(p_cab, y_slab + 0.02)), Vector3(0.50, 0.04, 0.34), c_ao_lo, c_ao_hi, true)
	b.box("tu_soat_ve_xam_sang", Transform3D(Basis.IDENTITY, _v3(p_cab, y_slab + 0.58)), Vector3(0.54, 1.08, 0.38), c_ao_lo, c_ao_hi, true)
	b.box("tu_soat_ve_xam_sang", Transform3D(Basis.IDENTITY, _v3(p_cab, y_slab + 1.131)), Vector3(0.56, 0.022, 0.40), c_ao_lo, c_ao_hi, true)

	# Bảng nội quy trắng trên mặt +Z
	var z_plac: float = p_cab.y + 0.194
	var y_plac: float = y_slab + 0.66
	b.box("thep_song_toi", Transform3D(Basis.IDENTITY, Vector3(p_cab.x, y_plac, z_plac + 0.001)), Vector3(0.436, 0.696, 0.006), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(p_cab.x, y_plac, z_plac + 0.008)), Vector3(0.42, 0.68, 0.008), c_ao_lo, c_ao_hi, true)
	b.box("bien_nha_xe_xanh", Transform3D(Basis.IDENTITY, Vector3(p_cab.x, y_slab + 0.93, z_plac + 0.013)), Vector3(0.36, 0.06, 0.004), c_ao_lo, c_ao_hi, true)
	var y_line0: float = y_slab + 0.845
	for i_line in 8:
		var y_ln: float = y_line0 - float(i_line) * 0.045
		b.box("thep_luoi_b40_toi", Transform3D(Basis.IDENTITY, Vector3(p_cab.x, y_ln, z_plac + 0.013)), Vector3(0.34, 0.013, 0.003), c_ao_lo, c_ao_hi, true)

	# 3) Biển treo "NHÀ XE" (0.50 × 0.16 × 0.025 m) tại world (67.35, 2.30, 1.46)
	var p_sign: Vector2 = _w2l(67.35, 1.46)
	var y_sign: float = 2.30

	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(p_sign.x, y_sign, p_sign.y)), Vector3(0.50, 0.16, 0.022), c_ao_lo, c_ao_hi, true)
	b.box("bien_nha_xe_xanh", Transform3D(Basis.IDENTITY, Vector3(p_sign.x, y_sign, p_sign.y)), Vector3(0.474, 0.134, 0.026), c_ao_lo, c_ao_hi, true)
	b.box("cot_thep_son_kem", Transform3D(Basis.IDENTITY, Vector3(p_sign.x - 0.18, 2.405, p_sign.y)), Vector3(0.016, 0.055, 0.016), c_ao_lo, c_ao_hi, true)
	b.box("cot_thep_son_kem", Transform3D(Basis.IDENTITY, Vector3(p_sign.x + 0.18, 2.405, p_sign.y)), Vector3(0.016, 0.055, 0.016), c_ao_lo, c_ao_hi, true)

	# Chữ nổi khối trắng 3D "NHÀ XE"
	var z_txt: float = p_sign.y + 0.015
	var d_txt: float = 0.004
	var th_txt: float = 0.010
	var hh_txt: float = 0.034
	var x_cur: float = p_sign.x - 0.185

	# N
	var n0: float = x_cur + 0.014
	var n1: float = x_cur + 0.042
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(n0, y_sign, z_txt)), Vector3(th_txt, hh_txt * 2.0, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(n1, y_sign, z_txt)), Vector3(th_txt, hh_txt * 2.0, d_txt), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "bang_noi_quy_trang", Vector3(n0, y_sign + hh_txt, z_txt), Vector3(n1, y_sign - hh_txt, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	x_cur += 0.056

	# H
	var h0: float = x_cur + 0.014
	var h1: float = x_cur + 0.042
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(h0, y_sign, z_txt)), Vector3(th_txt, hh_txt * 2.0, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(h1, y_sign, z_txt)), Vector3(th_txt, hh_txt * 2.0, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(x_cur + 0.028, y_sign, z_txt)), Vector3(0.028, th_txt, d_txt), c_ao_lo, c_ao_hi, true)
	x_cur += 0.056

	# A
	var a0: float = x_cur + 0.014
	var a1: float = x_cur + 0.042
	var a_mid: float = x_cur + 0.028
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(a0, y_sign - hh_txt * 0.5, z_txt)), Vector3(th_txt, hh_txt, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(a1, y_sign - hh_txt * 0.5, z_txt)), Vector3(th_txt, hh_txt, d_txt), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "bang_noi_quy_trang", Vector3(a0, y_sign - hh_txt, z_txt), Vector3(a_mid, y_sign + hh_txt, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "bang_noi_quy_trang", Vector3(a1, y_sign - hh_txt, z_txt), Vector3(a_mid, y_sign + hh_txt, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(a_mid, y_sign - hh_txt * 0.35, z_txt)), Vector3(0.028, th_txt, d_txt), c_ao_lo, c_ao_hi, true)
	x_cur += 0.056

	# Huyền (\)
	_add_beam(b, "bang_noi_quy_trang", Vector3(x_cur + 0.002, y_sign + hh_txt * 0.75, z_txt), Vector3(x_cur + 0.022, y_sign + hh_txt * 1.15, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	x_cur += 0.052

	# X
	var x0: float = x_cur + 0.014
	var x1: float = x_cur + 0.042
	_add_beam(b, "bang_noi_quy_trang", Vector3(x0, y_sign - hh_txt, z_txt), Vector3(x1, y_sign + hh_txt, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "bang_noi_quy_trang", Vector3(x1, y_sign - hh_txt, z_txt), Vector3(x0, y_sign + hh_txt, z_txt), th_txt, d_txt, c_ao_lo, c_ao_hi, true)
	x_cur += 0.056

	# E
	var e0: float = x_cur + 0.014
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(e0, y_sign, z_txt)), Vector3(th_txt, hh_txt * 2.0, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(x_cur + 0.028, y_sign + hh_txt, z_txt)), Vector3(0.028, th_txt, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(x_cur + 0.028, y_sign, z_txt)), Vector3(0.028, th_txt, d_txt), c_ao_lo, c_ao_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(x_cur + 0.028, y_sign - hh_txt, z_txt)), Vector3(0.028, th_txt, d_txt), c_ao_lo, c_ao_hi, true)

	# 4) Góc trực bảo vệ phía Tây
	var z_t0: float = _w2l(64.86, -1.60).y
	var z_t1: float = _w2l(64.86, 0.35).y
	var x_tarp: float = _w2l(64.86, 0.0).x
	var z_tc: float = (z_t0 + z_t1) * 0.5
	var len_tarp: float = absf(z_t1 - z_t0)
	var y_tc: float = (0.15 + 1.32) * 0.5

	b.box("bat_xanh_la", Transform3D(Basis.IDENTITY, Vector3(x_tarp, y_tc, z_tc)), Vector3(0.020, 1.17, len_tarp), c_ao_lo, c_ao_hi, true)
	for i_f in 4:
		var t_f: float = (float(i_f) + 0.5) / 4.0
		var z_f: float = z_t0 + (z_t1 - z_t0) * t_f
		b.box("bat_xanh_la", Transform3D(Basis.IDENTITY, Vector3(x_tarp + 0.013, y_tc, z_f)), Vector3(0.026, 1.17, 0.026), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_tarp, 1.32, z_t0), Vector3(x_tarp, 1.32, z_t1), 0.022, 0.022, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_tarp, 0.15, z_t0), Vector3(x_tarp, 0.15, z_t1), 0.022, 0.022, c_ao_lo, c_ao_hi, true)

	var p_desk: Vector2 = _w2l(65.42, 0.45)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, _v3(p_desk, y_slab + 0.725)), Vector3(0.56, 0.030, 0.86), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, _v3(p_desk, y_slab + 0.635)), Vector3(0.49, 0.15, 0.78), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, _v3(p_desk, y_slab + 0.42) + Vector3(0.0, 0.0, 0.36)), Vector3(0.47, 0.30, 0.018), c_ao_wood_lo, c_ao_wood_hi, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_desk.x + 0.24 * sx, y_slab + 0.355, p_desk.y + 0.39 * sz)), Vector3(0.040, 0.71, 0.040), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_desk.x, y_slab + 0.14, p_desk.y - 0.39)), Vector3(0.44, 0.028, 0.026), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_desk.x, y_slab + 0.14, p_desk.y + 0.39)), Vector3(0.44, 0.028, 0.026), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, _v3(p_desk, y_slab + 0.752)), Vector3(0.24, 0.024, 0.17), c_ao_lo, c_ao_hi, true)
	b.box("thep_song_toi", Transform3D(Basis.IDENTITY, _v3(p_desk, y_slab + 0.750)), Vector3(0.25, 0.020, 0.18), c_ao_lo, c_ao_hi, true)

	var p_stool: Vector2 = _w2l(65.01, 0.15)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, _v3(p_stool, y_slab + 0.43)), Vector3(0.24, 0.030, 0.24), c_ao_wood_lo, c_ao_wood_hi, true)
	for sx2 in [-1.0, 1.0]:
		for sz2 in [-1.0, 1.0]:
			b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_stool.x + 0.095 * sx2, y_slab + 0.2075, p_stool.y + 0.095 * sz2)), Vector3(0.026, 0.415, 0.026), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_stool.x, y_slab + 0.13, p_stool.y - 0.095)), Vector3(0.20, 0.020, 0.020), c_ao_wood_lo, c_ao_wood_hi, true)
	b.box("go_ban_bao_ve", Transform3D(Basis.IDENTITY, Vector3(p_stool.x, y_slab + 0.13, p_stool.y + 0.095)), Vector3(0.20, 0.020, 0.020), c_ao_wood_lo, c_ao_wood_hi, true)

	var p_aframe: Vector2 = _w2l(65.85, 0.52)
	var h_af: float = 0.64
	var ang: float = 0.19
	for sgn in [-1.0, 1.0]:
		var bas_af := Basis().rotated(Vector3.RIGHT, ang * sgn)
		var ctr_af := Vector3(p_aframe.x, y_slab + h_af * 0.5, p_aframe.y + 0.055 * sgn)
		b.box("tu_soat_ve_xam_sang", Transform3D(bas_af, ctr_af), Vector3(0.40, h_af, 0.022), c_ao_lo, c_ao_hi, true)
		b.box("bang_noi_quy_trang", Transform3D(bas_af, ctr_af + bas_af * Vector3(0.0, 0.0, 0.013 * sgn)), Vector3(0.34, h_af - 0.09, 0.010), c_ao_lo, c_ao_hi, true)
		for i_b in 4:
			var y_off: float = 0.18 - float(i_b) * 0.10
			b.box("thep_luoi_b40_toi", Transform3D(bas_af, ctr_af + bas_af * Vector3(0.0, y_off, 0.019 * sgn)), Vector3(0.26, 0.014, 0.003), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "tu_soat_ve_xam_sang", Vector3(p_aframe.x, y_slab + h_af, p_aframe.y - 0.055), Vector3(p_aframe.x, y_slab + h_af, p_aframe.y + 0.055), 0.030, 0.030, c_ao_lo, c_ao_hi, true)

	var x_ban: float = _w2l(64.79, 0.0).x
	var z_b0: float = _w2l(64.79, -2.20).y
	var z_b1: float = _w2l(64.79, 1.25).y
	var z_bc: float = (z_b0 + z_b1) * 0.5
	var len_ban: float = absf(z_b1 - z_b0)
	var y_bc: float = (1.40 + 2.30) * 0.5
	var h_ban: float = 0.90

	b.box("bang_noi_quy_trang", Transform3D(Basis.IDENTITY, Vector3(x_ban, y_bc, z_bc)), Vector3(0.014, h_ban, len_ban), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_ban, 2.30, z_b0), Vector3(x_ban, 2.30, z_b1), 0.018, 0.018, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_ban, 1.40, z_b0), Vector3(x_ban, 1.40, z_b1), 0.018, 0.018, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_ban, 2.30, z_b1), Vector3(x_ban, 2.44, _w2l(64.79, 1.46).y), 0.010, 0.010, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_ban, 2.30, z_b0), Vector3(x_ban, 2.44, _w2l(64.79, -2.92).y), 0.010, 0.010, c_ao_lo, c_ao_hi, true)

	for sface in [-1.0, 1.0]:
		var x_f: float = x_ban + 0.007 * sface
		var x_fg: float = x_ban + 0.0085 * sface
		b.box("bien_nha_xe_xanh", Transform3D(Basis.IDENTITY, Vector3(x_f, 2.16, z_bc)), Vector3(0.003, 0.22, len_ban - 0.04), c_ao_lo, c_ao_hi, true)
		b.box("ngoi_coping_do", Transform3D(Basis.IDENTITY, Vector3(x_f, 2.00, z_bc)), Vector3(0.003, 0.035, len_ban - 0.04), c_ao_lo, c_ao_hi, true)
		b.box("bat_xanh_la", Transform3D(Basis.IDENTITY, Vector3(x_fg, 1.68, z_bc + len_ban * 0.22)), Vector3(0.003, 0.42, len_ban * 0.36), c_ao_lo, c_ao_hi, true)
		for i_t in 3:
			var y_t: float = 1.86 - float(i_t) * 0.075
			b.box("thep_luoi_b40_toi", Transform3D(Basis.IDENTITY, Vector3(x_fg, y_t, z_bc - len_ban * 0.20)), Vector3(0.003, 0.020, len_ban * 0.38), c_ao_lo, c_ao_hi, true)

	var x_r0: float = _w2l(63.80, 0.0).x
	var x_r1: float = _w2l(64.55, 0.0).x
	var z_r: float = _w2l(63.80, 1.35).y
	b.box("cot_thep_son_kem", Transform3D(Basis.IDENTITY, Vector3(x_r0, 0.455, z_r)), Vector3(0.028, 0.59, 0.028), c_ao_lo, c_ao_hi, true)
	b.box("cot_thep_son_kem", Transform3D(Basis.IDENTITY, Vector3(x_r1, 0.455, z_r)), Vector3(0.028, 0.59, 0.028), c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_r0, 0.75, z_r), Vector3(x_r1, 0.75, z_r), 0.028, 0.028, c_ao_lo, c_ao_hi, true)
	_add_beam(b, "cot_thep_son_kem", Vector3(x_r0, 0.46, z_r), Vector3(x_r1, 0.46, z_r), 0.028, 0.028, c_ao_lo, c_ao_hi, true)

	# 5) Mép Đông để thoáng 100%: đã xóa hoàn toàn bạt trên cao (khớp `p18` — chỉ còn cột thép mảnh + cây xanh + xe máy đen).


## Hàng rào chắn thấp mép Nam giáp vườn Tây-Bắc (`#16`, `Z_world = -29.02, X_world = -7.90..+2.20`):
## - Tường gạch đỏ phong hóa `0..0.58 m` + hàng ngói bò bán trụ cong đỏ nâu bóng (`rough = 0.26, spec = 0.65`)
##   + lưới B40 thép tối mảnh xuyên thấu (`d = 0.005 m`, trụ tối `0.030 m`).
## - Biên Đông & Đông-Bắc (`seg 1, 2`): ĐÃ XÓA 100% tường giả để mở thoáng thấy hàng cây & tường rào vàng đất phía sau (`#17, #18`).
func _add_boundary_screens(b: Builder) -> void:
	var p_a: Vector2 = _w2l(-7.90, -29.02)
	var p_b: Vector2 = _w2l(2.20, -29.02)
	var nw_len: float = p_b.x - p_a.x
	if nw_len <= 0.5:
		return
	var x_mid: float = (p_a.x + p_b.x) * 0.5
	var z_c: float = p_a.y

	var c_plinth_lo := Color(0.55, 0.58, 0.50)
	var c_plinth_hi := Color(0.72, 0.70, 0.66)
	var c_brick_lo := Color(0.84, 0.80, 0.78)
	var c_brick_hi := Color(1.0, 0.97, 0.95)
	var c_panel_lo := Color(0.72, 0.70, 0.68)
	var c_panel_hi := Color(0.88, 0.86, 0.83)
	var c_tile_lo := Color(0.80, 0.76, 0.74)
	var c_tile_hi := Color(0.95, 0.92, 0.90)
	var c_b40_lo := Color(0.82, 0.84, 0.88)
	var c_b40_hi := Color(0.98, 0.99, 1.0)

	var xf_id := Basis.IDENTITY

	b.box("tuong_gach_thap", Transform3D(xf_id, Vector3(x_mid, 0.055, z_c)), Vector3(nw_len, 0.11, 0.155), c_plinth_lo, c_plinth_hi, false)
	b.box("tuong_gach_thap", Transform3D(xf_id, Vector3(x_mid, 0.345, z_c)), Vector3(nw_len, 0.47, 0.135), c_brick_lo, c_brick_hi, false)

	var n_bays: int = 5
	var bay_len: float = nw_len / 5.0

	for k in range(6):
		var x_k: float = p_a.x + float(k) * bay_len
		b.box("tuong_gach_thap", Transform3D(xf_id, Vector3(x_k, 0.29, z_c)), Vector3(0.18, 0.58, 0.162), c_brick_lo, c_brick_hi, false)

	for b_i in range(n_bays):
		var x_pan: float = p_a.x + (float(b_i) + 0.5) * bay_len
		b.box("bo_via_bon_dong", Transform3D(xf_id, Vector3(x_pan, 0.36, z_c + 0.070)), Vector3(bay_len - 0.30, 0.24, 0.010), c_panel_lo, c_panel_hi, true)

	b.box("ngoi_coping_do", Transform3D(xf_id, Vector3(x_mid, 0.586, z_c)), Vector3(nw_len + 0.06, 0.016, 0.188), c_tile_lo, c_tile_hi, true)

	var x0: float = p_a.x - 0.03
	var x1: float = p_b.x + 0.03
	var y_base: float = 0.592
	var rz: float = 0.094
	var ry: float = 0.066
	var dx: float = x1 - x0

	var cap_lo := Vector3(x0, y_base, z_c)
	var cap_hi := Vector3(x1, y_base, z_c)
	for s_i in range(8):
		var th0: float = PI * float(s_i) / 8.0
		var th1: float = PI * float(s_i + 1) / 8.0
		var y0: float = y_base + sin(th0) * ry
		var z0: float = z_c - cos(th0) * rz
		var y1: float = y_base + sin(th1) * ry
		var z1: float = z_c - cos(th1) * rz
		var th_m: float = (th0 + th1) * 0.5
		var n_mid := Vector3(0.0, sin(th_m), -cos(th_m)).normalized()
		var v0: float = th0 * rz
		var v1: float = th1 * rz
		_quad_uv(
			b, "ngoi_coping_do",
			Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1),
			n_mid,
			Vector2(0.0, v0), Vector2(dx, v0), Vector2(dx, v1), Vector2(0.0, v1),
			c_tile_lo, c_tile_hi
		)
		b.tri(
			"ngoi_coping_do",
			[cap_lo, Vector3(x0, y0, z0), Vector3(x0, y1, z1)],
			[Vector3.LEFT, Vector3.LEFT, Vector3.LEFT],
			[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
			[c_tile_lo, c_tile_hi, c_tile_hi]
		)
		b.tri(
			"ngoi_coping_do",
			[cap_hi, Vector3(x1, y1, z1), Vector3(x1, y0, z0)],
			[Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT],
			[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
			[c_tile_lo, c_tile_hi, c_tile_hi]
		)

	var rz_rib: float = rz + 0.005
	var ry_rib: float = ry + 0.005
	var rib_w: float = 0.026
	var x_rib: float = x0 + 0.13
	while x_rib < x1 - 0.05:
		var rx0: float = x_rib - rib_w * 0.5
		var rx1: float = x_rib + rib_w * 0.5
		var rdx: float = rx1 - rx0
		var arc: Array[Vector3] = []
		for s_i in range(9):
			var th_a: float = PI * float(s_i) / 8.0
			arc.append(Vector3(0.0, y_base + sin(th_a) * ry_rib, z_c - cos(th_a) * rz_rib))
		for s_i in range(8):
			var th0: float = PI * float(s_i) / 8.0
			var th1: float = PI * float(s_i + 1) / 8.0
			var th_m: float = (th0 + th1) * 0.5
			var n_mid := Vector3(0.0, sin(th_m), -cos(th_m)).normalized()
			var pa0: Vector3 = arc[s_i]
			var pa1: Vector3 = arc[s_i + 1]
			var v0: float = th0 * rz_rib
			var v1: float = th1 * rz_rib
			_quad_uv(
				b, "ngoi_coping_do",
				Vector3(rx0, pa0.y, pa0.z), Vector3(rx1, pa0.y, pa0.z),
				Vector3(rx1, pa1.y, pa1.z), Vector3(rx0, pa1.y, pa1.z),
				n_mid,
				Vector2(0.0, v0), Vector2(rdx, v0), Vector2(rdx, v1), Vector2(0.0, v1),
				c_tile_lo, c_tile_hi
			)
		var c_lo := Vector3(rx0, y_base, z_c)
		var c_hi := Vector3(rx1, y_base, z_c)
		for s_i in range(8):
			var pa0: Vector3 = arc[s_i]
			var pa1: Vector3 = arc[s_i + 1]
			b.tri(
				"ngoi_coping_do",
				[c_lo, Vector3(rx0, pa0.y, pa0.z), Vector3(rx0, pa1.y, pa1.z)],
				[Vector3.LEFT, Vector3.LEFT, Vector3.LEFT],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
				[c_tile_lo, c_tile_hi, c_tile_hi]
			)
			b.tri(
				"ngoi_coping_do",
				[c_hi, Vector3(rx1, pa1.y, pa1.z), Vector3(rx1, pa0.y, pa0.z)],
				[Vector3.RIGHT, Vector3.RIGHT, Vector3.RIGHT],
				[Vector2.ZERO, Vector2.ZERO, Vector2.ZERO],
				[c_tile_lo, c_tile_hi, c_tile_hi]
			)
		x_rib += 0.26

	for k in range(6):
		var x_k: float = p_a.x + float(k) * bay_len
		b.box("thep_luoi_b40_toi", Transform3D(xf_id, Vector3(x_k, 1.215, z_c)), Vector3(0.030, 1.13, 0.030), c_b40_lo, c_b40_hi, true)

	_add_beam(b, "thep_luoi_b40_toi", Vector3(p_a.x, 0.680, z_c), Vector3(p_b.x, 0.680, z_c), 0.022, 0.022, c_b40_lo, c_b40_hi, true)
	_add_beam(b, "thep_luoi_b40_toi", Vector3(p_a.x, 1.565, z_c), Vector3(p_b.x, 1.565, z_c), 0.022, 0.022, c_b40_lo, c_b40_hi, true)
	_add_beam(b, "thep_luoi_b40_toi", Vector3(p_a.x, 1.765, z_c), Vector3(p_b.x, 1.765, z_c), 0.022, 0.022, c_b40_lo, c_b40_hi, true)

	var y_m_lo: float = 0.692
	var y_m_hi: float = 1.753
	var mesh_h: float = y_m_hi - y_m_lo
	var mesh_step: float = 0.11
	for b_i in range(n_bays):
		var x_qa: float = p_a.x + float(b_i) * bay_len + 0.025
		var x_qb: float = p_a.x + float(b_i + 1) * bay_len - 0.025
		var bay_w: float = x_qb - x_qa
		var s_start: float = -mesh_h
		while s_start < bay_w:
			var s0: float = maxf(0.0, s_start)
			var s1: float = minf(bay_w, s_start + mesh_h)
			if s1 - s0 > 0.04:
				var x_q0: float = x_qa + s0
				var x_q1: float = x_qa + s1
				var ya0: float = y_m_lo + (s0 - s_start)
				var ya1: float = y_m_lo + (s1 - s_start)
				var yb0: float = y_m_hi - (s0 - s_start)
				var yb1: float = y_m_hi - (s1 - s_start)
				_add_beam(b, "thep_luoi_b40_toi", Vector3(x_q0, ya0, z_c), Vector3(x_q1, ya1, z_c), 0.005, 0.005, c_b40_lo, c_b40_hi, true)
				_add_beam(b, "thep_luoi_b40_toi", Vector3(x_q0, yb0, z_c), Vector3(x_q1, yb1, z_c), 0.005, 0.005, c_b40_lo, c_b40_hi, true)
			s_start += mesh_step

