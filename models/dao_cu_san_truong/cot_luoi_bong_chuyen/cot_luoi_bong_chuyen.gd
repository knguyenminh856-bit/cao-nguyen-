@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 (V1 — Self-Fix Pass 1) — Bộ Hai Cột Căng Lưới Bóng Chuyền Bánh Xe, Đối Trọng, Tay Quay Tăng Đơ & Ghế Trọng Tài.
## TĨNH 100% (0 hoạt ảnh, 0 _process, 0 wind sway).
## Hệ quy chiếu chuẩn: 1 u = 1 m = 32 texels, Origin (0, 0, 0) tại tâm hình chiếu mặt đất chính giữa lưới (min_y = 0.0).
## Lưới căng dọc trục X (-4.75 .. +4.75 m), mặt chính nhìn xuyên lưới hướng +Z, ghế đứng trọng tài bên ngoài trụ X = -4.85 m.
## Tương thích 100% gl_compatibility / WebGL2 (Zero-Repack StageLoader).

const POST_RADIUS := 0.045
const TOP_BAND_H := 0.070
const BOT_BAND_H := 0.050
const SIDE_BAND_W := 0.0625

const NET_ALPHA_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D net_tex : source_color, filter_nearest;
uniform float rough = 0.80;
uniform float spec = 0.16;

varying vec3 wpos;
varying vec3 wnrm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 raw_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wnrm = dot(raw_n, raw_n) > 1e-12 ? normalize(raw_n) : vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (CAMERA_POSITION_WORLD.y < water_level && wpos.y < water_level) {
		discard;
	}
	vec4 c = texture(net_tex, UV);
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float up_w = clamp(wnrm.y * 0.5 + 0.5, 0.0, 1.0);
	float wet = clamp(wetness * (0.45 + 0.55 * up_w), 0.0, 1.0);
	ALBEDO = c.rgb * COLOR.rgb * (1.0 - wet * 0.24);
	ROUGHNESS = clamp(mix(rough, 0.24, wet), 0.10, 1.0);
	SPECULAR = mix(spec, 0.44, wet);
}
"""

@export_range(8.50, 10.00, 0.05) var net_length: float = 9.50:
	set(v):
		net_length = clampf(v, 8.50, 10.00)
		_queue()

@export_range(9.00, 10.40, 0.05) var post_span: float = 9.70:
	set(v):
		post_span = clampf(v, 9.00, 10.40)
		_queue()

@export_range(2.10, 2.65, 0.01) var post_height: float = 2.45:
	set(v):
		post_height = clampf(v, 2.10, 2.65)
		_queue()

@export_range(2.00, 2.50, 0.01) var net_top_height: float = 2.35:
	set(v):
		net_top_height = clampf(v, 2.00, 2.50)
		_queue()

@export_range(0.85, 1.40, 0.01) var base_depth: float = 1.15:
	set(v):
		base_depth = clampf(v, 0.85, 1.40)
		_queue()

@export var show_referee_stand: bool = true:
	set(v):
		show_referee_stand = v
		_queue()

@export var show_antennas: bool = true:
	set(v):
		show_antennas = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_post: float = maxf(post_span * 0.5, net_length * 0.5 + 0.08)
	var x_max: float = half_post + 0.12
	var x_min: float = -(half_post + (0.38 if show_referee_stand else 0.12))
	var z_half: float = base_depth * 0.5
	var local_rect := Rect2(x_min, -z_half, x_max - x_min, base_depth)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = {}

	# Bảng vật liệu 4-tone hue-shifted đã cân bằng chống lóa trắng view_back (-Z) & khử đốm camo băng bạt trắng
	mats["tru_kem"] = Kit._smat(11, ["#37404e", "#545f70", "#768294", "#9ba7b8"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.38, "bump": 0.03,
	})
	mats["khung_ghe_tt"] = Kit._smat(11, ["#464f5e", "#667082", "#8a95a7", "#b2bdcc"], {
		"texel": 32.0, "rough": 0.50, "spec": 0.30, "bump": 0.03,
	})
	mats["thep_gia_cuong"] = Kit._smat(11, ["#3d434f", "#59606e", "#78808f", "#9ca4b3"], {
		"texel": 32.0, "rough": 0.54, "spec": 0.28, "bump": 0.04,
	})
	mats["san_thep_gan"] = Kit._smat(14, ["#2e3542", "#475060", "#646e80", "#8691a2"], {
		"texel": 32.0, "course": 4.0, "rough": 0.56, "spec": 0.34, "bump": 0.12,
	})
	mats["doi_trong"] = Kit._smat(11, ["#323946", "#4b5464", "#687283", "#8994a4"], {
		"texel": 32.0, "rough": 0.62, "spec": 0.26, "bump": 0.05,
	})
	mats["bang_vai_trang"] = Kit._smat(11, ["#6d7482", "#9198a6", "#b9c0cb", "#e0e4e8"], {
		"texel": 32.0, "rough": 0.84, "spec": 0.10, "bump": 0.03,
	})
	mats["vien_chi_xam"] = Kit._smat(11, ["#3c4350", "#565f6e", "#747e8e", "#959fae"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.14, "bump": 0.02,
	})
	mats["cao_su_den"] = Kit._smat(11, ["#111319", "#1e212a", "#2f3441", "#444b5b"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.18, "bump": 0.05,
	})
	mats["ang_ten_do"] = Kit._smat(11, ["#541018", "#871921", "#bd252b", "#e33e38"], {
		"texel": 32.0, "rough": 0.42, "spec": 0.36, "bump": 0.02,
	})
	mats["ang_ten_trang"] = Kit._smat(11, ["#6e7583", "#949ba8", "#bbc1cc", "#e2e6e9"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.26, "bump": 0.02,
	})
	mats["toi_dong"] = Kit._smat(11, ["#57431b", "#826528", "#af8c38", "#d6b758"], {
		"texel": 32.0, "rough": 0.36, "spec": 0.56, "bump": 0.03,
	})
	mats["day_du_xanh"] = Kit._smat(11, ["#153b2a", "#225c41", "#34825c", "#4fa87b"], {
		"texel": 32.0, "rough": 0.72, "spec": 0.16, "bump": 0.04,
	})

	var net_h: float = 1.00
	var net_top_y: float = clampf(net_top_height, 1.85, post_height - 0.05)
	var net_bot_y: float = net_top_y - net_h
	var half_net_x: float = net_length * 0.5
	var post_x: float = maxf(post_span * 0.5, half_net_x + 0.08)
	var half_base_z: float = base_depth * 0.5

	var mesh_w: float = maxf(1.0, (half_net_x - SIDE_BAND_W) * 2.0)
	var mesh_h: float = maxf(0.4, net_h - TOP_BAND_H - BOT_BAND_H)
	mats["luoi_den_alpha"] = _make_net_alpha_material(mesh_w, mesh_h)
	b.mats = mats

	var lo_steel := Color(0.76, 0.79, 0.84)
	var hi_steel := Color(0.94, 0.95, 0.97)
	var lo_cage := Color(0.78, 0.81, 0.86)
	var hi_cage := Color(0.95, 0.96, 0.98)
	var lo_dark := Color(0.86, 0.87, 0.91)
	var hi_dark := Color(0.98, 0.98, 1.00)
	var lo_white := Color(0.84, 0.86, 0.90)
	var hi_white := Color(0.96, 0.97, 0.98)

	# =========================================================================
	# 1. HAI TRỤ ỐNG THÉP MẠ KẼM + BỆ KHUNG CHỮ T BÁNH XE + HỘP ĐỐI TRỌNG GỌN KHÍT
	# =========================================================================
	for side_i: int in [-1, 1]:
		var side: float = float(side_i)
		var px: float = side * post_x
		_build_post_and_wheeled_base(
			b, side, px, post_height, net_bot_y, net_top_y, half_base_z,
			lo_steel, hi_steel, lo_dark, hi_dark
		)

	# Bộ tay quay tời căng cáp có bánh cóc trên trụ phải (+X) và khuyên móc/tăng đơ trên trụ trái (-X)
	_build_ratchet_winch_right(b, post_x, net_bot_y, net_top_y, lo_steel, hi_steel, lo_dark, hi_dark)
	_build_anchor_rings_left(b, -post_x, net_bot_y, net_top_y, lo_steel, hi_steel)

	# =========================================================================
	# 2. TẤM LƯỚI BÓNG CHUYỀN Ô VUÔNG ĐEN (9 HÀNG x 100 CỘT) + BĂNG BẠT TRẮNG + 2 ĂNG-TEN
	# =========================================================================
	_build_volleyball_net(
		b, half_net_x, post_x, net_bot_y, net_top_y,
		lo_white, hi_white, lo_steel, hi_steel, show_antennas
	)

	# =========================================================================
	# 3. KHUNG GHẾ ĐỨNG TRỌNG TÀI BÊN NGOÀI TRỤ X = -4.85m (SÀN 1.35m, TAY VỊN 2.15m)
	# =========================================================================
	if show_referee_stand:
		_build_referee_stand(b, -post_x, half_base_z, lo_cage, hi_cage, lo_steel, hi_steel, lo_dark, hi_dark)

	root.add_child(b.commit("CotLuoiBongChuyenMesh", true))


func _build_post_and_wheeled_base(
	b: Builder, side: float, px: float, h_post: float, net_bot_y: float, net_top_y: float,
	half_bz: float, lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	# 1.1. Bệ khung thép hộp chữ T (Z = -0.575 .. +0.575 -> đúng 1.150 m; biên ngoài X = ±4.970 m)
	var pad_h: float = 0.028
	var beam_y0: float = pad_h
	var beam_y1: float = 0.092
	var cross_hw: float = 0.042
	var z_bar_end: float = half_bz

	# Thanh ngang chữ T chạy dọc trục Z (-half_bz .. +half_bz)
	_box_span(b, "tru_kem", px - cross_hw, px + cross_hw, beam_y0, beam_y1, -z_bar_end + 0.008, z_bar_end - 0.008, lo_st, hi_st)

	# 2 chân đế cao su chống trượt ở 2 đầu thanh ngang chữ T (chạm y = 0.0000 chính xác) + nút bịt đầu ống
	for z_sgn: float in [-1.0, 1.0]:
		var zc: float = z_sgn * (z_bar_end - 0.056)
		_box_span(b, "cao_su_den", px - 0.046, px + 0.046, 0.0, pad_h, zc - 0.048, zc + 0.048, lo_dk, hi_dk)
		var z_cap0: float = z_sgn * z_bar_end
		var z_cap1: float = z_sgn * (z_bar_end - 0.008)
		_box_span(b, "cao_su_den", px - cross_hw - 0.001, px + cross_hw + 0.001, beam_y0 - 0.001, beam_y1 + 0.001, minf(z_cap0, z_cap1), maxf(z_cap0, z_cap1), lo_dk, hi_dk)

	# Thân chữ T vươn vào phía lưới (0.18 m) và khung bệ sau gọn sát trụ (vươn ra ngoài 0.12 m -> X_max = +4.970 m)
	var x_in: float = px - side * 0.185
	var x_out: float = px + side * 0.120
	var x_stem0: float = minf(x_in, px - side * cross_hw)
	var x_stem1: float = maxf(x_in, px - side * cross_hw)
	_box_span(b, "tru_kem", x_stem0, x_stem1, beam_y0 + 0.001, beam_y1 - 0.001, -0.040, 0.040, lo_st, hi_st)

	# Đệm cao su mũi trong chữ T (chạm đất y = 0.0000)
	var x_pad_in: float = px - side * 0.142
	_box_span(b, "cao_su_den", x_pad_in - 0.038, x_pad_in + 0.038, 0.0, pad_h, -0.044, 0.044, lo_dk, hi_dk)

	# Khung dầm bệ sau ôm dọc hai bên hông trụ để đỡ hộp đối trọng đúc & 2 bánh xe đẩy
	var x_rear0: float = minf(px + side * cross_hw, x_out)
	var x_rear1: float = maxf(px + side * cross_hw, x_out)
	_box_span(b, "tru_kem", x_rear0, x_rear1, beam_y0, beam_y1, -0.27, 0.27, lo_st, hi_st)

	# 1.2. Hai bánh xe đẩy cao su đặc Ø 0.116 m (r = 0.058 m) gắn trên càng thép ở Z = ±0.355 (tiếp đất đúng y = 0.0000)
	var wheel_r: float = 0.058
	var wheel_x: float = px + side * 0.062
	for z_wsgn: float in [-1.0, 1.0]:
		var wz: float = z_wsgn * 0.355
		var z_tie0: float = minf(z_wsgn * 0.265, wz + z_wsgn * 0.030)
		var z_tie1: float = maxf(z_wsgn * 0.265, wz + z_wsgn * 0.030)
		_box_span(b, "thep_gia_cuong", wheel_x - 0.032, wheel_x + 0.032, 0.122, 0.142, z_tie0, z_tie1, lo_st, hi_st)
		var z_riser0: float = minf(z_wsgn * 0.240, z_wsgn * 0.270)
		var z_riser1: float = maxf(z_wsgn * 0.240, z_wsgn * 0.270)
		_box_span(b, "thep_gia_cuong", wheel_x - 0.030, wheel_x + 0.030, beam_y1, 0.122, z_riser0, z_riser1, lo_st, hi_st)
		_add_caster_wheel_z_axle(b, Vector3(wheel_x, wheel_r, wz), wheel_r, 0.038, 0.132, lo_st, hi_st, lo_dk, hi_dk)

	# 1.3. Hai khối hộp đối trọng đúc bọc thép đặt cân đối hai bên sườn chữ T sát sau trụ (cao 0.092 .. 0.335 m, có quai xách)
	var cw_x0: float = minf(px - side * 0.035, px + side * 0.116)
	var cw_x1: float = maxf(px - side * 0.035, px + side * 0.116)
	var cw_y0: float = beam_y1
	var cw_y1: float = 0.325
	for z_cw_sgn: float in [-1.0, 1.0]:
		var cz0: float = minf(z_cw_sgn * 0.068, z_cw_sgn * 0.258)
		var cz1: float = maxf(z_cw_sgn * 0.068, z_cw_sgn * 0.258)
		_box_span(b, "doi_trong", cw_x0, cw_x1, cw_y0, cw_y1, cz0, cz1, lo_st, hi_st)
		_box_span(b, "san_thep_gan", cw_x0 - 0.004, cw_x1 + 0.004, cw_y1, cw_y1 + 0.020, cz0 - 0.004, cz1 + 0.004, lo_st, hi_st)
		var cw_xc: float = (cw_x0 + cw_x1) * 0.5
		var cw_zc: float = (cz0 + cz1) * 0.5
		_box_span(b, "thep_gia_cuong", cw_xc - 0.011, cw_xc + 0.011, cw_y1 + 0.020, cw_y1 + 0.052, cw_zc - 0.038, cw_zc - 0.024, lo_st, hi_st)
		_box_span(b, "thep_gia_cuong", cw_xc - 0.011, cw_xc + 0.011, cw_y1 + 0.020, cw_y1 + 0.052, cw_zc + 0.024, cw_zc + 0.038, lo_st, hi_st)
		_box_span(b, "thep_gia_cuong", cw_xc - 0.011, cw_xc + 0.011, cw_y1 + 0.040, cw_y1 + 0.054, cw_zc - 0.038, cw_zc + 0.038, lo_st, hi_st)

	# 1.4. Cổ ống lồng chân cột + mặt bích + 2 thanh giằng chéo chữ A dọc trục Z + 1 thanh chống mũi trong
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, beam_y0, 0.0), Vector3(px, 0.36, 0.0), POST_RADIUS + 0.011, POST_RADIUS + 0.009, 12, lo_st, hi_st, true, true)
	_box_span(b, "thep_gia_cuong", px - 0.074, px + 0.074, beam_y1, beam_y1 + 0.014, -0.074, 0.074, lo_st, hi_st)
	for z_bsgn: float in [-1.0, 1.0]:
		_add_strut_3d(
			b, "tru_kem",
			Vector3(px, beam_y1 - 0.004, z_bsgn * (z_bar_end - 0.10)),
			Vector3(px, 0.58, z_bsgn * (POST_RADIUS - 0.004)),
			0.026, 0.026, lo_st, hi_st, true
		)
	_add_strut_3d(
		b, "tru_kem",
		Vector3(px - side * 0.145, beam_y1 - 0.004, 0.0),
		Vector3(px - side * (POST_RADIUS - 0.004), 0.38, 0.0),
		0.024, 0.024, lo_st, hi_st, true
	)

	# 1.5. Thân trụ ống thép mạ kẽm Ø 90 mm cao đúng post_height (2.450 m)
	_add_cyl_3d(b, "tru_kem", Vector3(px, 0.35, 0.0), Vector3(px, h_post - 0.022, 0.0), POST_RADIUS, POST_RADIUS, 14, lo_st, hi_st, false, true)
	_add_cyl_3d(b, "cao_su_den", Vector3(px, h_post - 0.022, 0.0), Vector3(px, h_post, 0.0), POST_RADIUS + 0.005, POST_RADIUS * 0.84, 14, lo_dk, hi_dk, true, true)

	# 1.6. Tai gá và bánh xe ròng rọc dẫn cáp trên đỉnh mặt trong trụ (y = net_top_y + 0.008)
	var in_dir: float = -side
	var pulley_y: float = minf(h_post - 0.075, net_top_y + 0.008)
	var px_br0: float = minf(px + in_dir * (POST_RADIUS - 0.006), px + in_dir * (POST_RADIUS + 0.056))
	var px_br1: float = maxf(px + in_dir * (POST_RADIUS - 0.006), px + in_dir * (POST_RADIUS + 0.056))
	_box_span(b, "thep_gia_cuong", px_br0, px_br1, pulley_y - 0.036, pulley_y + 0.036, -0.024, -0.013, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", px_br0, px_br1, pulley_y - 0.036, pulley_y + 0.036, 0.013, 0.024, lo_st, hi_st)
	var wheel_px: float = px + in_dir * (POST_RADIUS + 0.028)
	_add_cyl_3d(b, "toi_dong", Vector3(wheel_px, pulley_y, -0.012), Vector3(wheel_px, pulley_y, 0.012), 0.028, 0.028, 12, lo_st, hi_st, true, true)
	_add_cyl_3d(b, "cao_su_den", Vector3(wheel_px, pulley_y, -0.028), Vector3(wheel_px, pulley_y, 0.028), 0.007, 0.007, 8, lo_dk, hi_dk, true, true)

	# Đai kẹp neo dây căng đáy lưới tại y = net_bot_y
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, net_bot_y - 0.022, 0.0), Vector3(px, net_bot_y + 0.022, 0.0), POST_RADIUS + 0.006, POST_RADIUS + 0.006, 12, lo_st, hi_st, true, true)


## Cụm bộ tời tay quay căng cáp có bánh cóc răng cưa trên trụ phải (gọn trong biên X <= +4.970 m, tay quay vươn về +Z rõ nét).
func _build_ratchet_winch_right(
	b: Builder, px: float, _net_bot_y: float, net_top_y: float,
	lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	var wy: float = 1.12
	for dy: float in [-0.085, 0.085]:
		_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, wy + dy - 0.016, 0.0), Vector3(px, wy + dy + 0.016, 0.0), POST_RADIUS + 0.007, POST_RADIUS + 0.007, 12, lo_st, hi_st, true, true)

	var wx0: float = px + POST_RADIUS - 0.004
	var wx1: float = px + 0.118 # <= 4.968 m
	_box_span(b, "san_thep_gan", wx0, wx0 + 0.014, wy - 0.105, wy + 0.105, -0.048, 0.048, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", wx0 + 0.014, wx1, wy - 0.070, wy + 0.070, -0.046, -0.033, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", wx0 + 0.014, wx1, wy - 0.070, wy + 0.070, 0.033, 0.046, lo_st, hi_st)

	var drum_x: float = wx0 + 0.046
	_add_cyl_3d(b, "tru_kem", Vector3(drum_x, wy, -0.032), Vector3(drum_x, wy, 0.032), 0.030, 0.030, 12, lo_st, hi_st, true, true)
	_add_cyl_3d(b, "toi_dong", Vector3(drum_x, wy, -0.031), Vector3(drum_x, wy, -0.022), 0.044, 0.044, 12, lo_st, hi_st, true, true)
	_add_cyl_3d(b, "toi_dong", Vector3(drum_x, wy, 0.022), Vector3(drum_x, wy, 0.031), 0.044, 0.044, 12, lo_st, hi_st, true, true)

	# Bánh cóc răng cưa đồng thau & lẫy hãm đỏ
	var gear_z: float = 0.054
	_add_cyl_3d(b, "toi_dong", Vector3(drum_x, wy, 0.046), Vector3(drum_x, wy, 0.060), 0.040, 0.040, 10, lo_st, hi_st, true, true)
	for tooth_i: int in range(10):
		var tang: float = TAU * float(tooth_i) / 10.0
		var tx: float = drum_x + cos(tang) * 0.041
		var ty: float = wy + sin(tang) * 0.041
		_box_span(b, "toi_dong", tx - 0.006, tx + 0.006, ty - 0.006, ty + 0.006, 0.047, 0.059, lo_st, hi_st)
	_add_strut_3d(b, "ang_ten_do", Vector3(wx0 + 0.018, wy + 0.058, gear_z), Vector3(drum_x + 0.010, wy + 0.042, gear_z), 0.014, 0.014, lo_dk, hi_dk, true)

	# Trục & Tay quay chữ L hướng chếch xuống dưới và ra trước (+Z) vừa đẹp mắt vừa giữ biên X <= +4.970 m
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(drum_x, wy, -0.056), Vector3(drum_x, wy, 0.080), 0.010, 0.010, 8, lo_st, hi_st, true, true)
	var crank_end := Vector3(drum_x + 0.022, wy - 0.145, 0.076)
	_add_strut_3d(b, "thep_gia_cuong", Vector3(drum_x, wy, 0.076), crank_end, 0.020, 0.014, lo_st, hi_st, true)
	_add_cyl_3d(b, "cao_su_den", crank_end, crank_end + Vector3(0.0, 0.0, 0.105), 0.016, 0.015, 10, lo_dk, hi_dk, true, true)

	var top_pulley_y: float = net_top_y + 0.026
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(drum_x, wy + 0.028, 0.0), Vector3(px + POST_RADIUS + 0.016, top_pulley_y, 0.0), 0.005, 0.005, 6, lo_st, hi_st, false, true)
	_add_cyl_3d(b, "toi_dong", Vector3(px + POST_RADIUS + 0.012, top_pulley_y, -0.010), Vector3(px + POST_RADIUS + 0.012, top_pulley_y, 0.010), 0.022, 0.022, 10, lo_st, hi_st, true, true)


## Khuyên móc & tăng đơ căng dây bên trụ trái (X = -post_x).
func _build_anchor_rings_left(b: Builder, px: float, net_bot_y: float, net_top_y: float, lo_st: Color, hi_st: Color) -> void:
	var hook_ys: Array[float] = [net_bot_y, (net_bot_y + net_top_y) * 0.5, net_top_y - 0.015]
	for hy: float in hook_ys:
		_box_span(b, "thep_gia_cuong", px + POST_RADIUS - 0.004, px + POST_RADIUS + 0.032, hy - 0.010, hy + 0.010, -0.008, 0.008, lo_st, hi_st)
		_add_cyl_3d(b, "toi_dong", Vector3(px + POST_RADIUS + 0.030, hy, -0.012), Vector3(px + POST_RADIUS + 0.030, hy, 0.012), 0.011, 0.011, 8, lo_st, hi_st, true, true)


## Tấm lưới bóng chuyền 9.50 x 1.00 m: băng vải bạt trắng mịn có đường chỉ may viền, lưới ô vuông đen 9 hàng (~9.4 cm/ô) & 2 cọc ăng-ten đỏ-trắng.
func _build_volleyball_net(
	b: Builder, half_nx: float, post_x: float, y_bot: float, y_top: float,
	lo_w: Color, hi_w: Color, lo_st: Color, hi_st: Color, with_antennas: bool
) -> void:
	var y_mesh_bot: float = y_bot + BOT_BAND_H
	var y_mesh_top: float = y_top - TOP_BAND_H
	var x_mesh: float = half_nx - SIDE_BAND_W

	# 2.1. Viền băng vải bạt trắng dày trên đỉnh (7.0 cm) & dưới đáy (5.0 cm) + nẹp chỉ may viền xám tách biên trên nền sáng view_back!
	_box_span(b, "bang_vai_trang", -half_nx, half_nx, y_mesh_top + 0.004, y_top - 0.004, -0.009, 0.009, lo_w, hi_w)
	_box_span(b, "vien_chi_xam", -half_nx, half_nx, y_top - 0.004, y_top, -0.0095, 0.0095, lo_st, hi_st)
	_box_span(b, "vien_chi_xam", -half_nx, half_nx, y_mesh_top, y_mesh_top + 0.004, -0.0095, 0.0095, lo_st, hi_st)

	_box_span(b, "bang_vai_trang", -half_nx, half_nx, y_bot + 0.004, y_mesh_bot - 0.004, -0.008, 0.008, lo_w, hi_w)
	_box_span(b, "vien_chi_xam", -half_nx, half_nx, y_mesh_bot - 0.004, y_mesh_bot, -0.0085, 0.0085, lo_st, hi_st)
	_box_span(b, "vien_chi_xam", -half_nx, half_nx, y_bot, y_bot + 0.004, -0.0085, 0.0085, lo_st, hi_st)

	# 2.2. Hai băng vải bạt trắng biên dọc hai đầu lưới (X = ±half_nx) + cáp thép & dây dù xanh căng vào hai trụ
	for side: float in [-1.0, 1.0]:
		var sx0: float = minf(side * half_nx, side * x_mesh)
		var sx1: float = maxf(side * half_nx, side * x_mesh)
		_box_span(b, "bang_vai_trang", sx0, sx1, y_mesh_bot + 0.0006, y_mesh_top - 0.0006, -0.008, 0.008, lo_w, hi_w)
		# Thanh nẹp sợi thủy tinh luồn căng biên dọc bên trong mép ngoài băng bạt
		var rod_x: float = side * (half_nx - 0.008)
		_box_span(b, "vien_chi_xam", rod_x - 0.004, rod_x + 0.004, y_bot + 0.005, y_top - 0.005, -0.009, 0.009, lo_st, hi_st)

		var cable_y: float = y_top - 0.016
		_add_cyl_3d(
			b, "thep_gia_cuong",
			Vector3(side * half_nx, cable_y, 0.0),
			Vector3(side * (post_x - POST_RADIUS - 0.022), cable_y + 0.022, 0.0),
			0.006, 0.006, 6, lo_st, hi_st, false, false
		)
		_add_cyl_3d(
			b, "day_du_xanh",
			Vector3(side * half_nx, y_bot + 0.020, 0.0),
			Vector3(side * (post_x - POST_RADIUS), y_bot + 0.004, 0.0),
			0.0055, 0.0055, 6, Color.WHITE, Color.WHITE, false, false
		)
		_add_cyl_3d(
			b, "day_du_xanh",
			Vector3(side * half_nx, (y_bot + y_top) * 0.5, 0.0),
			Vector3(side * (post_x - POST_RADIUS), (y_bot + y_top) * 0.5, 0.0),
			0.0048, 0.0048, 6, Color.WHITE, Color.WHITE, false, false
		)

	# 2.3. Mặt lưới đan ô vuông đen sắc nét (32 texels/unit alpha-scissor, 9 hàng x 100 cột chuẩn bóng chuyền)
	var p_tl := Vector3(-x_mesh, y_mesh_top, 0.0)
	var p_tr := Vector3(x_mesh, y_mesh_top, 0.0)
	var p_br := Vector3(x_mesh, y_mesh_bot, 0.0)
	var p_bl := Vector3(-x_mesh, y_mesh_bot, 0.0)
	var n_front := Vector3.BACK
	b.tri("luoi_den_alpha", [p_tl, p_tr, p_br], [n_front, n_front, n_front], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("luoi_den_alpha", [p_tl, p_br, p_bl], [n_front, n_front, n_front], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])

	# 2.4. Hai băng giới hạn biên sân (X = ±4.50 m) có viền chỉ may rõ nét & 2 cọc ăng-ten giới hạn sọc đỏ-trắng
	var ant_x: float = minf(4.50, x_mesh - 0.16)
	for side: float in [-1.0, 1.0]:
		var ax: float = side * ant_x
		_box_span(b, "bang_vai_trang", ax - 0.022, ax + 0.022, y_mesh_bot + 0.0008, y_mesh_top - 0.0008, -0.0095, 0.0095, lo_w, hi_w)
		_box_span(b, "vien_chi_xam", ax - 0.026, ax - 0.022, y_mesh_bot + 0.0008, y_mesh_top - 0.0008, -0.0096, 0.0096, lo_st, hi_st)
		_box_span(b, "vien_chi_xam", ax + 0.022, ax + 0.026, y_mesh_bot + 0.0008, y_mesh_top - 0.0008, -0.0096, 0.0096, lo_st, hi_st)

		if with_antennas:
			var ant_z: float = 0.019
			var ant_r: float = 0.011
			_box_span(b, "cao_su_den", ax - 0.017, ax + 0.017, y_bot + 0.006, y_bot + 0.044, 0.008, 0.032, lo_st, hi_st)
			_box_span(b, "cao_su_den", ax - 0.017, ax + 0.017, y_top - 0.044, y_top - 0.006, 0.008, 0.032, lo_st, hi_st)

			# Cọc ăng-ten tổng dài 1.50 m (1.00 m dọc thân lưới + 0.50 m vươn trên lưới chia 5 vạch 10 cm đỏ-trắng sắc nét)
			var stripe_h: float = 0.10
			var total_stripes: int = 15
			for s_idx: int in range(total_stripes):
				var sy0: float = y_bot + float(s_idx) * stripe_h
				var sy1: float = sy0 + stripe_h
				var mat_key: String = "ang_ten_do" if (s_idx % 2 == 1) else "ang_ten_trang"
				_add_cyl_3d(
					b, mat_key,
					Vector3(ax, sy0, ant_z),
					Vector3(ax, sy1, ant_z),
					ant_r, ant_r, 8, lo_w, hi_w,
					s_idx == 0, s_idx == total_stripes - 1
				)


## Khung ghế đứng trọng tài bên ngoài trụ trái (X = -4.85 m, biên ngoài đúng X = -5.230 m -> tổng rộng X = 10.200 m chuẩn!):
## - Sàn đứng cao đúng 1.35 m, khung lồng tay vịn loe chữ V hướng lên (\ /) cao đúng 2.15 m sát thực tế a443cd2602_s111 & IMG_5249.
## - Bộ gá thép sơn xám đôi (thay gỗ cam) bắt đai ôm trụ trái + thang leo 4 bậc phía sau (-Z) tiếp đất chính xác tại y = 0.000.
func _build_referee_stand(
	b: Builder, left_px: float, _half_bz: float,
	lo_cg: Color, hi_cg: Color, lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	var floor_y: float = 1.35
	var waist_y: float = 1.72
	var rail_top_y: float = 2.15

	var plat_x_in: float = left_px - POST_RADIUS - 0.015 # -4.910
	var plat_x_out: float = left_px - 0.345              # -5.195
	var plat_z0: float = -0.24
	var plat_z1: float = 0.24

	# 3.1. Bộ máng thép gia cường sơn xám ốp dọc thân trụ trái + cặp tay đòn & đôi thanh chống chéo tam giác
	var clamp_x0: float = left_px - POST_RADIUS - 0.020
	var clamp_x1: float = left_px - POST_RADIUS + 0.004
	_box_span(b, "thep_gia_cuong", clamp_x0, clamp_x1, 0.88, floor_y + 0.015, -0.075, 0.075, lo_st, hi_st)
	for cy: float in [0.93, 1.29]:
		_add_cyl_3d(b, "thep_gia_cuong", Vector3(left_px, cy - 0.016, 0.0), Vector3(left_px, cy + 0.016, 0.0), POST_RADIUS + 0.008, POST_RADIUS + 0.008, 12, lo_st, hi_st, true, true)

	for z_br: float in [-0.055, 0.055]:
		_box_span(b, "thep_gia_cuong", plat_x_out + 0.010, clamp_x0, floor_y - 0.040, floor_y - 0.006, z_br - 0.016, z_br + 0.016, lo_st, hi_st)
		_add_strut_3d(
			b, "thep_gia_cuong",
			Vector3(clamp_x0 - 0.004, 0.91, z_br),
			Vector3(plat_x_out + 0.028, floor_y - 0.026, z_br),
			0.030, 0.032, lo_st, hi_st, true
		)

	# 3.2. Khung dầm chu vi sàn đứng (y = 1.314 .. 1.350 m) + 4 tấm ván thép gân chống trượt (bottom = true 100%)
	var rim_t: float = 0.030
	var fy0: float = floor_y - 0.036
	_box_span(b, "khung_ghe_tt", plat_x_out, plat_x_in, fy0, floor_y, plat_z0, plat_z0 + rim_t, lo_cg, hi_cg)
	_box_span(b, "khung_ghe_tt", plat_x_out, plat_x_in, fy0, floor_y, plat_z1 - rim_t, plat_z1, lo_cg, hi_cg)
	_box_span(b, "khung_ghe_tt", plat_x_out, plat_x_out + rim_t, fy0, floor_y, plat_z0 + rim_t, plat_z1 - rim_t, lo_cg, hi_cg)
	_box_span(b, "khung_ghe_tt", plat_x_in - rim_t, plat_x_in, fy0, floor_y, plat_z0 + rim_t, plat_z1 - rim_t, lo_cg, hi_cg)

	var inner_z0: float = plat_z0 + rim_t + 0.002
	var inner_z1: float = plat_z1 - rim_t - 0.002
	var plank_count: int = 4
	var span_x: float = (plat_x_in - rim_t) - (plat_x_out + rim_t)
	var gap_x: float = 0.004
	var plank_w: float = (span_x - gap_x * float(plank_count + 1)) / float(plank_count)
	for p_i: int in range(plank_count):
		var px0: float = plat_x_out + rim_t + gap_x + float(p_i) * (plank_w + gap_x)
		_box_span(b, "san_thep_gan", px0, px0 + plank_w, floor_y - 0.020, floor_y - 0.001, inner_z0, inner_z1, lo_st, hi_st)

	# 3.3. Thang leo thép hộp 4 bậc phía sau (-Z = -0.445 m, tách thoáng hoàn toàn khỏi đối trọng & bánh xe) tiếp đất tại y = 0.000
	var lad_x0: float = plat_x_out + 0.024
	var lad_x1: float = plat_x_in - 0.024
	var lad_z: float = -0.445
	var pad_lad_h: float = 0.024
	for lx: float in [lad_x0, lad_x1]:
		_box_span(b, "cao_su_den", lx - 0.022, lx + 0.022, 0.0, pad_lad_h, lad_z - 0.022, lad_z + 0.022, lo_dk, hi_dk)
		_box_span(b, "khung_ghe_tt", lx - 0.016, lx + 0.016, pad_lad_h, floor_y, lad_z - 0.016, lad_z + 0.016, lo_cg, hi_cg)
		_box_span(b, "khung_ghe_tt", lx - 0.016, lx + 0.016, floor_y - 0.036, floor_y, lad_z + 0.016, plat_z0, lo_cg, hi_cg)

	_box_span(b, "san_thep_gan", lad_x0 + 0.018, lad_x1 - 0.018, floor_y - 0.020, floor_y - 0.001, lad_z + 0.020, plat_z0 - 0.002, lo_st, hi_st)

	for r_idx: int in range(1, 5):
		var ry: float = float(r_idx) * 0.27
		_box_span(b, "san_thep_gan", lad_x0 + 0.017, lad_x1 - 0.017, ry - 0.013, ry + 0.013, lad_z - 0.014, lad_z + 0.014, lo_st, hi_st)

	_box_span(b, "thep_gia_cuong", lad_x0 + 0.016, left_px - 0.042, 0.044, 0.076, lad_z - 0.014, lad_z + 0.014, lo_st, hi_st)

	# 3.4. Khung lồng bảo vệ loe chữ V chuẩn (\ / hướng mở lên trên từ đáy sàn 1.35m lên đai 1.72m -> tay vịn 2.15m) đúng s111!
	var cage_x_out: float = left_px - 0.377 # -5.227 -> kết hợp X_max = +4.970 cho tổng AABB.size.x ≈ 10.200 m!
	var cage_x_in: float = plat_x_in + 0.008
	var cage_z0: float = plat_z0 - 0.055
	var cage_z1: float = plat_z1 + 0.055
	var bar_r: float = 0.015

	for ring_y: float in [waist_y, rail_top_y]:
		var ry0: float = ring_y - bar_r * 2.0
		var ry1: float = ring_y
		_box_span(b, "khung_ghe_tt", cage_x_out, cage_x_in, ry0, ry1, cage_z1 - bar_r * 2.0, cage_z1, lo_cg, hi_cg)
		_box_span(b, "khung_ghe_tt", cage_x_out, cage_x_out + bar_r * 2.0, ry0, ry1, cage_z0, cage_z1 - bar_r * 2.0, lo_cg, hi_cg)
		_box_span(b, "khung_ghe_tt", cage_x_in - bar_r * 2.0, cage_x_in, ry0, ry1, cage_z0, cage_z1 - bar_r * 2.0, lo_cg, hi_cg)
		if ring_y > 2.0:
			_box_span(b, "khung_ghe_tt", cage_x_out + bar_r * 2.0, cage_x_in - bar_r * 2.0, ry0, ry1, cage_z0, cage_z0 + bar_r * 2.0, lo_cg, hi_cg)

	# Đệm tỳ lưng êm màu đen trên thanh ngoài (-X) tại y = 2.15 m cho trọng tài đứng tựa
	_box_span(b, "cao_su_den", cage_x_out, cage_x_out + bar_r * 2.0 + 0.002, rail_top_y - bar_r * 2.0 - 0.002, rail_top_y + 0.004, -0.14, 0.14, lo_dk, hi_dk)

	var corner_xs: Array[float] = [cage_x_out + bar_r, cage_x_in - bar_r]
	var corner_zs: Array[float] = [cage_z0 + bar_r, cage_z1 - bar_r]
	for cx: float in corner_xs:
		for cz: float in corner_zs:
			_box_span(b, "khung_ghe_tt", cx - bar_r, cx + bar_r, waist_y, rail_top_y - bar_r * 2.0, cz - bar_r, cz + bar_r, lo_cg, hi_cg)

	# Hệ giằng chữ V mở hướng lên (\ /) từ tâm & góc sàn đứng (y = 1.35 m) lên 4 góc đai lồng (y = 1.72 m) đúng y hệt s111!
	var plat_xm: float = (plat_x_out + plat_x_in) * 0.5
	var p_fl_bot := Vector3(plat_x_out + 0.018, floor_y - 0.004, plat_z1 - 0.018)
	var p_fr_bot := Vector3(plat_x_in - 0.018, floor_y - 0.004, plat_z1 - 0.018)
	var p_fm_bot := Vector3(plat_xm, floor_y - 0.004, plat_z1 - 0.018)

	var p_bl_bot := Vector3(plat_x_out + 0.018, floor_y - 0.004, plat_z0 + 0.018)
	var p_br_bot := Vector3(plat_x_in - 0.018, floor_y - 0.004, plat_z0 + 0.018)
	var p_om_bot := Vector3(plat_x_out + 0.018, floor_y - 0.004, 0.0)

	var y_w_bot: float = waist_y - bar_r * 2.0 + 0.004
	var c_fl_top := Vector3(cage_x_out + bar_r, y_w_bot, cage_z1 - bar_r)
	var c_fr_top := Vector3(cage_x_in - bar_r, y_w_bot, cage_z1 - bar_r)
	var c_bl_top := Vector3(cage_x_out + bar_r, y_w_bot, cage_z0 + bar_r)
	var c_br_top := Vector3(cage_x_in - bar_r, y_w_bot, cage_z0 + bar_r)

	var v_starts: Array[Vector3] = [
		p_fl_bot, p_fm_bot, p_fm_bot, p_fr_bot,
		p_bl_bot, p_om_bot, p_om_bot, p_br_bot,
	]
	var v_ends: Array[Vector3] = [
		c_fl_top, c_fl_top, c_fr_top, c_fr_top,
		c_bl_top, c_bl_top, c_fl_top, c_br_top,
	]
	for v_idx: int in range(v_starts.size()):
		_add_strut_3d(b, "khung_ghe_tt", v_starts[v_idx], v_ends[v_idx], 0.025, 0.025, lo_cg, hi_cg, true)

	# Các song chắn đứng quanh 3 mặt lồng (y = 1.72 .. 2.12 m)
	var picket_r: float = 0.010
	var py0: float = waist_y
	var py1: float = rail_top_y - bar_r * 2.0
	for i_pk: int in range(1, 4):
		var fx: float = lerpf(cage_x_out + bar_r, cage_x_in - bar_r, float(i_pk) / 4.0)
		_box_span(b, "khung_ghe_tt", fx - picket_r, fx + picket_r, py0, py1, cage_z1 - bar_r - picket_r, cage_z1 - bar_r + picket_r, lo_cg, hi_cg)
	for i_pz: int in range(1, 5):
		var fz: float = lerpf(cage_z0 + bar_r, cage_z1 - bar_r, float(i_pz) / 5.0)
		_box_span(b, "khung_ghe_tt", cage_x_out + bar_r - picket_r, cage_x_out + bar_r + picket_r, py0, py1, fz - picket_r, fz + picket_r, lo_cg, hi_cg)
		if i_pz >= 2 and i_pz <= 3:
			_box_span(b, "khung_ghe_tt", cage_x_in - bar_r - picket_r, cage_x_in - bar_r + picket_r, py0, py1, fz - picket_r, fz + picket_r, lo_cg, hi_cg)


## Sinh vật liệu lưới đan ô vuông đen 32 texels/unit (cell = 3 texels = 9.375 cm -> 9 hàng x 100 cột chuẩn thực tế bóng chuyền!).
func _make_net_alpha_material(mesh_w: float, mesh_h: float) -> ShaderMaterial:
	var w_px: int = maxi(16, int(roundf(mesh_w * 32.0)))
	var h_px: int = maxi(9, int(roundf(mesh_h * 32.0)))
	var img := Image.create(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c0 := Color.html("#12141a")
	var c1 := Color.html("#20232b")
	var c2 := Color.html("#323642")
	var c3 := Color.html("#484e5c")

	var cell: int = 3 # 3 texels = 0.09375 m (~9.4 cm, chuẩn ô lưới bóng chuyền 10 cm: 1 texel sợi đan + 2x2 texel ô thoáng)
	for y: int in range(h_px):
		var is_h_cord: bool = (y % cell == 0) or (y == h_px - 1)
		for x: int in range(w_px):
			var is_v_cord: bool = (x % cell == 0) or (x == w_px - 1)
			if not is_h_cord and not is_v_cord:
				continue
			if is_h_cord and is_v_cord:
				img.set_pixel(x, y, c2 if ((x + y) % 6 == 0) else c1)
			elif is_h_cord:
				img.set_pixel(x, y, c1 if (y < h_px / 2) else c0)
			else:
				img.set_pixel(x, y, c1 if ((y % cell) == 2) else c0)

	var tex := ImageTexture.create_from_image(img)
	var sh := Shader.new()
	sh.code = NET_ALPHA_SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("net_tex", tex)
	return mat


func _add_caster_wheel_z_axle(
	b: Builder, center: Vector3, radius: float, thickness: float, mount_y: float,
	lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	var z0: float = center.z - thickness * 0.5
	var z1: float = center.z + thickness * 0.5
	_add_wheel_disc_z(b, "cao_su_den", center, radius, z0, z1, 16, lo_dk, hi_dk)
	_add_wheel_disc_z(b, "tru_kem", center, radius * 0.52, z0 - 0.003, z1 + 0.003, 12, lo_st, hi_st)
	_add_wheel_disc_z(b, "cao_su_den", center, radius * 0.20, z0 - 0.008, z1 + 0.008, 8, lo_dk, hi_dk)

	var fork_top_y: float = maxf(center.y + radius + 0.010, mount_y)
	_box_span(b, "thep_gia_cuong", center.x - 0.024, center.x + 0.024, center.y - 0.012, fork_top_y, z0 - 0.013, z0 - 0.004, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", center.x - 0.024, center.x + 0.024, center.y - 0.012, fork_top_y, z1 + 0.004, z1 + 0.013, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", center.x - 0.032, center.x + 0.032, fork_top_y - 0.012, fork_top_y, z0 - 0.014, z1 + 0.014, lo_st, hi_st)


func _add_wheel_disc_z(b: Builder, key: String, center: Vector3, r: float, z0: float, z1: float, sides: int, lo: Color, hi: Color) -> void:
	var c_back := Vector3(center.x, center.y, z0)
	var c_front := Vector3(center.x, center.y, z1)
	for i: int in range(sides):
		var a0: float = -PI * 0.5 + TAU * float(i) / float(sides)
		var a1: float = -PI * 0.5 + TAU * float(i + 1) / float(sides)
		var am: float = (a0 + a1) * 0.5
		var p0_xy := Vector2(center.x + cos(a0) * r, center.y + sin(a0) * r)
		var p1_xy := Vector2(center.x + cos(a1) * r, center.y + sin(a1) * r)

		var b0 := Vector3(p0_xy.x, p0_xy.y, z0)
		var b1 := Vector3(p1_xy.x, p1_xy.y, z0)
		var f1 := Vector3(p1_xy.x, p1_xy.y, z1)
		var f0 := Vector3(p0_xy.x, p0_xy.y, z1)

		var n_rim := Vector3(cos(am), sin(am), 0.0).normalized()
		var t_col: float = clampf((sin(am) + 1.0) * 0.5, 0.0, 1.0)
		var c_seg: Color = lo.lerp(hi, t_col)
		b.quad(key, b0, b1, f1, f0, n_rim, c_seg, c_seg)
		b.tri(key, [c_front, f0, f1], [Vector3.BACK, Vector3.BACK, Vector3.BACK], Builder.NO_UV, [hi, c_seg, c_seg])
		b.tri(key, [c_back, b1, b0], [Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD], Builder.NO_UV, [lo, c_seg, c_seg])


func _box_span(b: Builder, key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, lo: Color, hi: Color) -> void:
	var sx: float = absf(x1 - x0)
	var sy: float = absf(y1 - y0)
	var sz: float = absf(z1 - z0)
	if sx < 1e-4 or sy < 1e-4 or sz < 1e-4:
		return
	var ctr := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	b.box(key, Transform3D(Basis.IDENTITY, ctr), Vector3(sx, sy, sz), lo, hi, true)


func _add_strut_3d(b: Builder, key: String, p0: Vector3, p1: Vector3, w: float, h: float, lo: Color, hi: Color, _cap_ends: bool) -> void:
	var diff: Vector3 = p1 - p0
	var len_v: float = diff.length()
	if len_v < 1e-4:
		return
	var y_ax: Vector3 = diff / len_v
	var ref_up: Vector3 = Vector3.BACK if absf(y_ax.y) > 0.94 else Vector3.UP
	var x_ax: Vector3 = ref_up.cross(y_ax).normalized()
	var z_ax: Vector3 = y_ax.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, z_ax), (p0 + p1) * 0.5)
	b.box(key, xf, Vector3(w, len_v, h), lo, hi, true)


func _add_cyl_3d(
	b: Builder, key: String, p0: Vector3, p1: Vector3, r0: float, r1: float, sides: int,
	lo: Color, hi: Color, cap_start: bool, cap_end: bool
) -> void:
	var diff: Vector3 = p1 - p0
	var len_v: float = diff.length()
	if len_v < 1e-5 or sides < 3:
		return
	var y_ax: Vector3 = diff / len_v
	var ref_v: Vector3 = Vector3.BACK if absf(y_ax.y) > 0.94 else Vector3.UP
	var x_ax: Vector3 = ref_v.cross(y_ax).normalized()
	var z_ax: Vector3 = y_ax.cross(x_ax).normalized()
	var basis := Basis(x_ax, y_ax, z_ax)
	var xf0 := Transform3D(basis, p0)

	for i: int in range(sides):
		var a0: float = TAU * float(i) / float(sides)
		var a1: float = TAU * float(i + 1) / float(sides)
		var am: float = (a0 + a1) * 0.5
		var q0: Vector3 = xf0 * Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var q1: Vector3 = xf0 * Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
		var q2: Vector3 = xf0 * Vector3(cos(a1) * r1, len_v, sin(a1) * r1)
		var q3: Vector3 = xf0 * Vector3(cos(a0) * r1, len_v, sin(a0) * r1)
		var slope_y: float = (r0 - r1) / len_v
		var nw: Vector3 = (basis * Vector3(cos(am), slope_y, sin(am))).normalized()
		b.tri(key, [q0, q1, q2], [nw, nw, nw], Builder.NO_UV, [lo, lo, hi])
		b.tri(key, [q0, q2, q3], [nw, nw, nw], Builder.NO_UV, [lo, hi, hi])
		if cap_start and r0 > 1e-5:
			b.tri(key, [p0, q1, q0], [-y_ax, -y_ax, -y_ax], Builder.NO_UV, [lo, lo, lo])
		if cap_end and r1 > 1e-5:
			b.tri(key, [p1, q2, q3], [y_ax, y_ax, y_ax], Builder.NO_UV, [hi, hi, hi])
