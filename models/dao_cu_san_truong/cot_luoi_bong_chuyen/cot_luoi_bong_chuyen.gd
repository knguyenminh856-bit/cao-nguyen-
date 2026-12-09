@tool
extends "res://hd2d/core/gen.gd"
## Bước 2 — Bộ 2 Cột Ống Thép Tròn Mảnh Sơn Trắng Xám Cũ & Lưới Bóng Chuyền Căng Phẳng.
## TĨNH 100% (0 hoạt ảnh, 0 _process, 0 wind sway).
## Hệ quy chiếu chuẩn: 1 u = 1 m = 32 texels, Origin (0, 0, 0) tại tâm hình chiếu mặt đất chính giữa lưới (min_y = 0.0).
## Giữ nguyên trục trải dài cục bộ dọc X (-4.75 .. +4.75 m), cột tại X = ±4.80 m (xoay 90° trong scene chính).
## Tham chiếu thực địa Đợt 2: dot02_p01_P09 (U01), dot02_p12_P12 (U13), 86b2d9e8 (U08), c457df6e.
## Tuyệt đối KHÔNG có bục ghế trọng tài hay đế bê-tông xanh to.
## Tương thích 100% gl_compatibility / WebGL2 (Zero-Repack StageLoader).

const POST_RADIUS := 0.0375 # Ø 0.075 m
const TOP_BAND_H := 0.070   # Băng vải viền trắng sáng mép trên cao 0.07 m
const BOT_BAND_H := 0.026
const SIDE_BAND_W := 0.035

const NET_ALPHA_SHADER_CODE := """
shader_type spatial;
render_mode cull_disabled;
#include "res://hd2d/shaders/common.gdshaderinc"

uniform sampler2D net_tex : source_color, filter_nearest;
uniform float rough = 0.78;
uniform float spec = 0.14;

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

@export_range(9.00, 10.40, 0.05) var post_span: float = 9.60:
	set(v):
		post_span = clampf(v, 9.00, 10.40)
		_queue()

@export_range(2.10, 2.70, 0.01) var post_height: float = 2.55:
	set(v):
		post_height = clampf(v, 2.10, 2.70)
		_queue()

@export_range(2.00, 2.50, 0.01) var net_top_height: float = 2.43:
	set(v):
		net_top_height = clampf(v, 2.00, 2.50)
		_queue()

@export_range(0.40, 1.40, 0.05) var guy_wire_reach: float = 1.05:
	set(v):
		guy_wire_reach = clampf(v, 0.40, 1.40)
		_queue()

@export var show_referee_stand: bool = false:
	set(_v):
		show_referee_stand = false
		_queue()

@export var show_antennas: bool = false:
	set(v):
		show_antennas = v
		_queue()


static func clear_caches() -> void:
	pass


func _init() -> void:
	if not is_in_group("hd2d_footprint"):
		add_to_group("hd2d_footprint")


func footprint_world() -> Rect2:
	var half_post: float = maxf(post_span * 0.5, net_length * 0.5 + 0.05)
	var half_x: float = half_post + guy_wire_reach + 0.10
	var z_half: float = 0.22
	var local_rect := Rect2(-half_x, -z_half, half_x * 2.0, z_half * 2.0)
	if not is_inside_tree():
		return Rect2(position.x + local_rect.position.x, position.z + local_rect.position.y, local_rect.size.x, local_rect.size.y)
	return _xz_bounds(local_rect)


func _build(root: Node3D) -> void:
	var b := Builder.new()
	var mats: Dictionary = {}

	# Cột ống thép sơn trắng xám cũ (#9A9A92..#DEDED6) & phụ kiện nhỏ gọn
	mats["tru_trang_xam_cu"] = Kit._smat(11, ["#9a9a92", "#b2b2aa", "#c8c8c0", "#deded6"], {
		"texel": 32.0, "rough": 0.62, "spec": 0.24, "bump": 0.04,
	})
	mats["thep_gia_cuong"] = Kit._smat(11, ["#525862", "#6c737f", "#88909c", "#a6aeb9"], {
		"texel": 32.0, "rough": 0.54, "spec": 0.30, "bump": 0.04,
	})
	mats["cap_thep_neo"] = Kit._smat(11, ["#343942", "#4c535f", "#68707d", "#868f9c"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.38, "bump": 0.03,
	})
	mats["bang_vai_trang"] = Kit._smat(11, ["#e6e6e0", "#ededeb", "#f4f4f2", "#fafafa"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.12, "bump": 0.02,
	})
	mats["vien_den_luoi"] = Kit._smat(11, ["#161920", "#222630", "#323846", "#464d5c"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.12, "bump": 0.03,
	})
	mats["vien_chi_xam"] = Kit._smat(11, ["#545c6a", "#707988", "#8e97a6", "#acb4c2"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.12, "bump": 0.02,
	})
	mats["cao_su_den"] = Kit._smat(11, ["#12141a", "#1e222a", "#2e333e", "#424856"], {
		"texel": 32.0, "rough": 0.78, "spec": 0.16, "bump": 0.04,
	})
	mats["ang_ten_do"] = Kit._smat(11, ["#541018", "#871921", "#bd252b", "#e33e38"], {
		"texel": 32.0, "rough": 0.42, "spec": 0.36, "bump": 0.02,
	})
	mats["ang_ten_trang"] = Kit._smat(11, ["#8e949e", "#afb5bf", "#cfd4dc", "#eceef0"], {
		"texel": 32.0, "rough": 0.46, "spec": 0.24, "bump": 0.02,
	})
	mats["toi_dong"] = Kit._smat(11, ["#57431b", "#826528", "#af8c38", "#d6b758"], {
		"texel": 32.0, "rough": 0.36, "spec": 0.56, "bump": 0.03,
	})

	var net_h: float = 1.00
	var net_top_y: float = clampf(net_top_height, 1.85, post_height - 0.05)
	var net_bot_y: float = net_top_y - net_h # 1.43 m ở mặc định
	var half_net_x: float = net_length * 0.5
	var post_x: float = maxf(post_span * 0.5, half_net_x + 0.05)

	var mesh_w: float = maxf(1.0, (half_net_x - SIDE_BAND_W) * 2.0)
	var mesh_h: float = maxf(0.4, net_h - TOP_BAND_H - BOT_BAND_H)
	mats["luoi_den_alpha"] = _make_net_alpha_material(mesh_w, mesh_h)
	b.mats = mats

	var lo_steel := Color(0.80, 0.81, 0.84)
	var hi_steel := Color(0.95, 0.96, 0.97)
	var lo_dark := Color(0.84, 0.86, 0.90)
	var hi_dark := Color(0.96, 0.97, 0.99)
	var lo_white := Color(0.94, 0.94, 0.93)
	var hi_white := Color(1.00, 1.00, 1.00)

	# =========================================================================
	# 1. HAI CỘT ỐNG THÉP MẢNH SƠN TRẮNG XÁM CŨ (Ø 0.075 m, CAO 2.55 m) + CÁP NEO MẢNH
	# =========================================================================
	for side_i: int in [-1, 1]:
		var side: float = float(side_i)
		var px: float = side * post_x
		_build_slim_post_with_guy_wire(
			b, side, px, post_height, net_bot_y, net_top_y,
			lo_steel, hi_steel, lo_dark, hi_dark
		)

	# Tay quay tăng-đơ nhỏ gọn sát thân cột phải (+X) và khuyên móc trên cột trái (-X)
	_build_compact_winch_right(b, post_x, net_bot_y, net_top_y, lo_steel, hi_steel, lo_dark, hi_dark)
	_build_anchor_rings_left(b, -post_x, net_bot_y, net_top_y, lo_steel, hi_steel)

	# =========================================================================
	# 2. TẤM LƯỚI BÓNG CHUYỀN ĐEN-XÁM ĐAN Ô MẢNH (1.43 .. 2.43 m) + BĂNG TRẮNG ĐỈNH 0.06 m
	# =========================================================================
	_build_volleyball_net(
		b, half_net_x, post_x, net_bot_y, net_top_y,
		lo_white, hi_white, lo_steel, hi_steel, lo_dark, hi_dark, show_antennas
	)

	root.add_child(b.commit("CotLuoiBongChuyenMesh", true))


func _build_slim_post_with_guy_wire(
	b: Builder, side: float, px: float, h_post: float, net_bot_y: float, net_top_y: float,
	lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	# Đế ống lồng chân cột gọn trên mặt sân (Ø 0.12 m, cao 0.028 m, chạm đất y = 0.000)
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, 0.000, 0.0), Vector3(px, 0.024, 0.0), 0.062, 0.060, 12, lo_dk, hi_dk, true, true)
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, 0.024, 0.0), Vector3(px, 0.110, 0.0), POST_RADIUS + 0.008, POST_RADIUS + 0.006, 12, lo_st, hi_st, true, true)

	# Thân cột ống thép tròn mảnh Ø 0.075 m cao 2.55 m
	_add_cyl_3d(b, "tru_trang_xam_cu", Vector3(px, 0.105, 0.0), Vector3(px, h_post - 0.018, 0.0), POST_RADIUS, POST_RADIUS, 12, lo_st, hi_st, false, true)
	_add_cyl_3d(b, "cao_su_den", Vector3(px, h_post - 0.018, 0.0), Vector3(px, h_post, 0.0), POST_RADIUS + 0.004, POST_RADIUS * 0.85, 12, lo_dk, hi_dk, true, true)

	# Ròng rọc nhỏ đầu cột phía trong dẫn cáp đỉnh lưới
	var in_dir: float = -side
	var pulley_y: float = minf(h_post - 0.065, net_top_y + 0.006)
	var px_br0: float = minf(px + in_dir * (POST_RADIUS - 0.004), px + in_dir * (POST_RADIUS + 0.040))
	var px_br1: float = maxf(px + in_dir * (POST_RADIUS - 0.004), px + in_dir * (POST_RADIUS + 0.040))
	_box_span(b, "thep_gia_cuong", px_br0, px_br1, pulley_y - 0.026, pulley_y + 0.026, -0.016, -0.009, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", px_br0, px_br1, pulley_y - 0.026, pulley_y + 0.026, 0.009, 0.016, lo_st, hi_st)
	var wheel_px: float = px + in_dir * (POST_RADIUS + 0.020)
	_add_cyl_3d(b, "toi_dong", Vector3(wheel_px, pulley_y, -0.008), Vector3(wheel_px, pulley_y, 0.008), 0.020, 0.020, 10, lo_st, hi_st, true, true)

	# Đai kẹp neo đáy lưới tại y = net_bot_y
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, net_bot_y - 0.018, 0.0), Vector3(px, net_bot_y + 0.018, 0.0), POST_RADIUS + 0.005, POST_RADIUS + 0.005, 12, lo_st, hi_st, true, true)

	# Đai khuyên trên đỉnh cột (y = net_top_y - 0.02) & Dây cáp neo mảnh chéo xuống móc nền sân
	var guy_top_y: float = minf(h_post - 0.10, net_top_y - 0.02)
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, guy_top_y - 0.016, 0.0), Vector3(px, guy_top_y + 0.016, 0.0), POST_RADIUS + 0.006, POST_RADIUS + 0.006, 12, lo_st, hi_st, true, true)

	var anchor_x: float = px + side * guy_wire_reach
	# Móc sắt nhỏ chôn nền sân tại y = 0.000
	_box_span(b, "thep_gia_cuong", anchor_x - 0.032, anchor_x + 0.032, 0.000, 0.014, -0.032, 0.032, lo_dk, hi_dk)
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(anchor_x, 0.012, 0.0), Vector3(anchor_x - side * 0.014, 0.042, 0.0), 0.010, 0.008, 8, lo_st, hi_st, true, true)

	# Dây cáp neo mảnh Ø 0.009 m + ống tăng-đơ nhỏ gần chân dây neo
	var p_cable_top := Vector3(px + side * (POST_RADIUS + 0.006), guy_top_y, 0.0)
	var p_cable_bot := Vector3(anchor_x - side * 0.012, 0.036, 0.0)
	_add_cyl_3d(b, "cap_thep_neo", p_cable_bot, p_cable_top, 0.0045, 0.0045, 6, lo_dk, hi_dk, true, true)
	var tb0: Vector3 = p_cable_bot.lerp(p_cable_top, 0.08)
	var tb1: Vector3 = p_cable_bot.lerp(p_cable_top, 0.16)
	_add_cyl_3d(b, "thep_gia_cuong", tb0, tb1, 0.009, 0.009, 8, lo_st, hi_st, true, true)


## Tay quay tăng-đơ nhỏ gọn sát thân cột phải (+X).
func _build_compact_winch_right(
	b: Builder, px: float, _net_bot_y: float, net_top_y: float,
	lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color
) -> void:
	var wy: float = 1.15
	for dy: float in [-0.055, 0.055]:
		_add_cyl_3d(b, "thep_gia_cuong", Vector3(px, wy + dy - 0.012, 0.0), Vector3(px, wy + dy + 0.012, 0.0), POST_RADIUS + 0.006, POST_RADIUS + 0.006, 12, lo_st, hi_st, true, true)

	var wx0: float = px + POST_RADIUS - 0.003
	var wx1: float = wx0 + 0.068
	_box_span(b, "thep_gia_cuong", wx0, wx0 + 0.010, wy - 0.068, wy + 0.068, -0.030, 0.030, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", wx0 + 0.010, wx1, wy - 0.044, wy + 0.044, -0.028, -0.020, lo_st, hi_st)
	_box_span(b, "thep_gia_cuong", wx0 + 0.010, wx1, wy - 0.044, wy + 0.044, 0.020, 0.028, lo_st, hi_st)

	var drum_x: float = wx0 + 0.032
	_add_cyl_3d(b, "cap_thep_neo", Vector3(drum_x, wy, -0.020), Vector3(drum_x, wy, 0.020), 0.020, 0.020, 10, lo_st, hi_st, true, true)
	_add_cyl_3d(b, "toi_dong", Vector3(drum_x, wy, 0.028), Vector3(drum_x, wy, 0.038), 0.026, 0.026, 10, lo_st, hi_st, true, true)
	_add_cyl_3d(b, "thep_gia_cuong", Vector3(drum_x, wy, -0.036), Vector3(drum_x, wy, 0.054), 0.007, 0.007, 8, lo_st, hi_st, true, true)
	var crank_end := Vector3(drum_x + 0.010, wy - 0.105, 0.052)
	_add_strut_3d(b, "thep_gia_cuong", Vector3(drum_x, wy, 0.052), crank_end, 0.014, 0.010, lo_st, hi_st, true)
	_add_cyl_3d(b, "cao_su_den", crank_end, crank_end + Vector3(0.0, 0.0, 0.072), 0.011, 0.010, 8, lo_dk, hi_dk, true, true)

	# Dây cáp căng chạy dọc sát mặt ngoài thân cột lên ròng rọc đỉnh
	var top_pulley_y: float = net_top_y + 0.018
	_add_cyl_3d(b, "cap_thep_neo", Vector3(drum_x, wy + 0.018, 0.0), Vector3(px + POST_RADIUS + 0.010, top_pulley_y, 0.0), 0.004, 0.004, 6, lo_dk, hi_dk, false, true)


## Khuyên móc & tăng-đơ nhỏ bên trụ trái (-X).
func _build_anchor_rings_left(b: Builder, px: float, net_bot_y: float, net_top_y: float, lo_st: Color, hi_st: Color) -> void:
	var hook_ys: Array[float] = [net_bot_y, (net_bot_y + net_top_y) * 0.5, net_top_y - 0.015]
	for hy: float in hook_ys:
		_box_span(b, "thep_gia_cuong", px + POST_RADIUS - 0.003, px + POST_RADIUS + 0.024, hy - 0.008, hy + 0.008, -0.007, 0.007, lo_st, hi_st)
		_add_cyl_3d(b, "toi_dong", Vector3(px + POST_RADIUS + 0.022, hy, -0.009), Vector3(px + POST_RADIUS + 0.022, hy, 0.009), 0.008, 0.008, 8, lo_st, hi_st, true, true)


## Tấm lưới bóng chuyền 9.50 x 1.00 m (y = 1.43..2.43 m): băng vải viền trắng sáng đỉnh 0.06 m, ô lưới mảnh sắc nét.
func _build_volleyball_net(
	b: Builder, half_nx: float, post_x: float, y_bot: float, y_top: float,
	lo_w: Color, hi_w: Color, lo_st: Color, hi_st: Color, lo_dk: Color, hi_dk: Color, with_antennas: bool
) -> void:
	var y_mesh_bot: float = y_bot + BOT_BAND_H
	var y_mesh_top: float = y_top - TOP_BAND_H
	var x_mesh: float = half_nx - SIDE_BAND_W

	# Băng vải viền trắng sáng chạy thẳng tắp dọc suốt mép trên lưới (cao 0.07 m, dày 0.025 m)
	_box_span(b, "bang_vai_trang", -half_nx, half_nx, y_mesh_top, y_top, -0.0125, 0.0125, lo_w, hi_w)

	# Viền dây dưới & biên dọc mảnh rõ nét khi nhìn từ hai đầu sân
	_box_span(b, "vien_den_luoi", -half_nx, half_nx, y_bot, y_mesh_bot, -0.009, 0.009, lo_dk, hi_dk)

	# Viền biên dọc mảnh hai đầu lưới + cáp thép căng vào hai cột
	for side: float in [-1.0, 1.0]:
		var sx0: float = minf(side * half_nx, side * x_mesh)
		var sx1: float = maxf(side * half_nx, side * x_mesh)
		_box_span(b, "vien_den_luoi", sx0, sx1, y_mesh_bot, y_mesh_top, -0.009, 0.009, lo_dk, hi_dk)

		var cable_y: float = y_top - 0.014
		_add_cyl_3d(
			b, "cap_thep_neo",
			Vector3(side * half_nx, cable_y, 0.0),
			Vector3(side * (post_x - POST_RADIUS - 0.015), cable_y + 0.014, 0.0),
			0.0045, 0.0045, 6, lo_dk, hi_dk, false, false
		)
		_add_cyl_3d(
			b, "cap_thep_neo",
			Vector3(side * half_nx, y_bot + 0.009, 0.0),
			Vector3(side * (post_x - POST_RADIUS), y_bot + 0.004, 0.0),
			0.004, 0.004, 6, lo_dk, hi_dk, false, false
		)
		_add_cyl_3d(
			b, "cap_thep_neo",
			Vector3(side * half_nx, (y_bot + y_top) * 0.5, 0.0),
			Vector3(side * (post_x - POST_RADIUS), (y_bot + y_top) * 0.5, 0.0),
			0.0038, 0.0038, 6, lo_dk, hi_dk, false, false
		)

	# Mặt lưới đan ô vuông mảnh sắc nét (alpha-scissor thoáng sáng, không đặc kín đen xì)
	var p_tl := Vector3(-x_mesh, y_mesh_top, 0.0)
	var p_tr := Vector3(x_mesh, y_mesh_top, 0.0)
	var p_br := Vector3(x_mesh, y_mesh_bot, 0.0)
	var p_bl := Vector3(-x_mesh, y_mesh_bot, 0.0)
	var n_front := Vector3.BACK
	b.tri("luoi_den_alpha", [p_tl, p_tr, p_br], [n_front, n_front, n_front], [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])
	b.tri("luoi_den_alpha", [p_tl, p_br, p_bl], [n_front, n_front, n_front], [Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)], [Color.WHITE, Color.WHITE, Color.WHITE])

	if with_antennas:
		var ant_x: float = minf(4.50, x_mesh - 0.14)
		for side: float in [-1.0, 1.0]:
			var ax: float = side * ant_x
			var ant_z: float = 0.016
			var ant_r: float = 0.010
			var stripe_h: float = 0.10
			for s_idx: int in range(15):
				var sy0: float = y_bot + float(s_idx) * stripe_h
				var sy1: float = sy0 + stripe_h
				var mat_key: String = "ang_ten_do" if (s_idx % 2 == 1) else "ang_ten_trang"
				_add_cyl_3d(
					b, mat_key,
					Vector3(ax, sy0, ant_z),
					Vector3(ax, sy1, ant_z),
					ant_r, ant_r, 8, lo_w, hi_w,
					s_idx == 0, s_idx == 14
				)


## Sinh vật liệu lưới đan ô vuông mảnh thoáng (1 texel sợi + 3x3 texel ô thoáng ở 32 texels/unit).
func _make_net_alpha_material(mesh_w: float, mesh_h: float) -> ShaderMaterial:
	var w_px: int = maxi(16, int(roundf(mesh_w * 32.0)))
	var h_px: int = maxi(10, int(roundf(mesh_h * 32.0)))
	var img := Image.create(w_px, h_px, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c0 := Color.html("#1e222a")
	var c1 := Color.html("#2c313c")
	var c2 := Color.html("#3d4452")

	var cell: int = 4 # 1 px sợi mảnh + 3x3 px ô thoáng => tỷ lệ hở ~56% không bị đặc đen
	for y: int in range(h_px):
		var is_h_cord: bool = (y % cell == 0) or (y == h_px - 1)
		for x: int in range(w_px):
			var is_v_cord: bool = (x % cell == 0) or (x == w_px - 1)
			if not is_h_cord and not is_v_cord:
				continue
			if is_h_cord and is_v_cord:
				img.set_pixel(x, y, c2 if ((x + y) % 8 == 0) else c1)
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
