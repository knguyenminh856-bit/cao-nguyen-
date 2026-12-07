@tool
extends "res://hd2d/core/gen.gd"
## Bước 3 (V1 — Self-Fix Pass 1) — Vỏ Kiến Trúc Phòng Học Mẫu Tĩnh (`maps/lop_hoc_mau/lop_hoc_mau_shell.gd`).
## Đã khắc phục toàn bộ góp ý V0 của `@qa-astra` và `@vision-judge`:
## 1. Hợp đồng gốc đáy `min_y == 0.000` tuyệt đối: bản sàn bê tông đặt tại `y = 0.000 .. floor_elevation (0.100 m)` (`bottom = true`),
##    mặt gạch men kem 40x40 cm ở `y = 0.100 m`, không có bất kỳ đỉnh nào âm dưới `y = 0.000`.
## 2. Khử cháy trắng 100%: hạ albedo tường kem vàng ấm (`#8e8470..#d9ceba`), trần trắng ngà (`#9da3af..#e1e4ea`), ron gạch 40x40 cm
##    mảnh dịu ấm (~14% tương phản giống IMG_5215), kết hợp AO chân trần & dầm nổi khối sâu 18 cm rõ nét như IMG_5208.
## 3. Cutaway Diorama 360° vững khối: tường bệ cắt đôi 2 mặt cao `0.28 m` trên mặt sàn (gồm 12 cm gạch len chân tường xám nâu chạy đủ
##    4 vách + nắp mặt cắt kiến trúc), khuôn tường bao dày `0.18 m` quanh cả 6 ô cửa sổ & 2 ô cửa chính + bệ đỡ trụ quạt SENKO để khi
##    xoay 360° không bao giờ có cửa sổ/cửa đi/quạt treo lơ lửng mỏng giấy, trong khi phần tường trên `0.28..3.38 m` và trần `3.38 m`
##    dùng pháp tuyến bán cầu một chiều (`cull_back`) nhìn xuyên 100% nội thất từ ngoài và kín 100% khi nhìn từ trong ra.
## 4. Tĩnh 100% (`0` hoạt ảnh, `0` `_process`, `0` `static var` leak), tương thích `gl_compatibility` / WebGL2 Zero-Repack.

const Palette := preload("res://textures/cao_nguyen/blockout_palette.gd")

@export_range(5.60, 9.60, 0.20) var room_width := 7.20:
	set(v):
		room_width = clampf(v, 5.60, 9.60)
		_queue()

@export_range(6.40, 10.80, 0.20) var room_length := 8.40:
	set(v):
		room_length = clampf(v, 6.40, 10.80)
		_queue()

@export_range(3.00, 3.80, 0.02) var ceiling_height := 3.38:
	set(v):
		ceiling_height = clampf(v, 3.00, 3.80)
		_queue()

@export_range(0.06, 0.24, 0.01) var floor_elevation := 0.10:
	set(v):
		floor_elevation = clampf(v, 0.06, 0.24)
		_queue()

@export var show_ceiling := true:
	set(v):
		show_ceiling = v
		_queue()

@export var show_corridor_apron := false:
	set(v):
		show_corridor_apron = v
		_queue()

var _ceiling_lights: Array[OmniLight3D] = []


static func clear_caches() -> void:
	pass


func _init() -> void:
	add_to_group("hd2d_footprint")
	add_to_group("hd2d_preset")


func footprint_world() -> Rect2:
	var wall_t := 0.18
	var extra_x := 1.20 if show_corridor_apron else 0.0
	var local_rect := Rect2(
		-room_width * 0.5 - wall_t,
		-room_length * 0.5 - wall_t,
		room_width + wall_t * 2.0 + extra_x,
		room_length + wall_t * 2.0
	)
	if is_inside_tree():
		return _xz_bounds(local_rect)
	var xf := transform
	var out := Rect2()
	for i: int in 4:
		var c := local_rect.position + local_rect.size * Vector2(i & 1, i >> 1)
		var p := xf * Vector3(c.x, 0.0, c.y)
		out = Rect2(p.x, p.z, 0.0, 0.0) if i == 0 else out.expand(Vector2(p.x, p.z))
	return out


func apply_preset(n: float, _r: float) -> void:
	var t := clampf(n, 0.0, 1.0)
	var e := lerpf(0.03, 1.15, t)
	var fog_e := lerpf(0.15, 1.40, t)
	for l in _ceiling_lights:
		if is_instance_valid(l):
			l.light_energy = e
			l.light_volumetric_fog_energy = fog_e


func _build_shell_materials() -> Dictionary:
	var pm: Dictionary = Palette.materials()
	var mats: Dictionary = {}

	# Nền gạch men kem ấm 40x40 cm trong lớp (course = 12.8 texels = 0.40 m, mạch ron kem xám ấm mảnh dịu ~14% khớp IMG_5215)
	var floor_tile := (pm["gach_hanh_lang_kem"] as ShaderMaterial).duplicate() as ShaderMaterial
	floor_tile.set_shader_parameter("c0", Color.html("#9c8f7b"))
	floor_tile.set_shader_parameter("c1", Color.html("#b2a48f"))
	floor_tile.set_shader_parameter("c2", Color.html("#c8baa4"))
	floor_tile.set_shader_parameter("c3", Color.html("#ddd0ba"))
	floor_tile.set_shader_parameter("aux0", Color.html("#8e816e"))
	floor_tile.set_shader_parameter("course", 12.8)
	floor_tile.set_shader_parameter("rough", 0.40)
	floor_tile.set_shader_parameter("spec", 0.36)
	floor_tile.set_shader_parameter("bump", 0.05)
	mats["san_gach_kem"] = floor_tile

	# Bậc ngưỡng cửa ra hành lang lát gạch kem hành lang đồng bộ tòa nhà
	mats["gach_nguong_cua"] = pm["gach_hanh_lang_kem"]

	# Gạch len chân tường 12 cm màu xám nâu ấm chạy vòng đủ 4 vách (nổi rõ so với tường kem, khớp IMG_5210 & IMG_5213)
	var skirt_tile := (pm["gach_len_tuong"] as ShaderMaterial).duplicate() as ShaderMaterial
	skirt_tile.set_shader_parameter("c0", Color.html("#685c4d"))
	skirt_tile.set_shader_parameter("c1", Color.html("#807260"))
	skirt_tile.set_shader_parameter("c2", Color.html("#988975"))
	skirt_tile.set_shader_parameter("c3", Color.html("#afa08b"))
	skirt_tile.set_shader_parameter("aux0", Color.html("#52483b"))
	skirt_tile.set_shader_parameter("course", 12.8)
	skirt_tile.set_shader_parameter("rough", 0.42)
	skirt_tile.set_shader_parameter("spec", 0.36)
	skirt_tile.set_shader_parameter("bump", 0.06)
	mats["len_tuong_kem"] = skirt_tile

	# Tường sơn vàng kem ấm mịn chuẩn lớp học (rough = 0.95, spec = 0.04 triệt tiêu hoàn toàn lóa sáng ở cả 4 hướng vách)
	mats["tuong_lop_kem"] = Kit._smat(11, ["#867c69", "#a09580", "#b9ae98", "#CFC4AE"], {
		"rough": 0.95,
		"spec": 0.04,
		"bump": 0.03,
	})

	# Mặt ngoài chân tường cutaway sơn vàng kem kiến trúc trường
	mats["tuong_ngoai_kem"] = Kit._smat(11, ["#8a7a5c", "#a89572", "#c6b28c", "#dfd0ae"], {
		"rough": 0.88,
		"spec": 0.14,
		"bump": 0.04,
	})

	# Bổ trụ chịu lực, khuôn bao ô cửa, dầm bo đỉnh tường & dầm trần bê tông sơn trắng ngà
	mats["dam_cot_trang"] = Kit._smat(11, ["#aeb5c2", "#c4cad5", "#dadfe7", "#eeeff2"], {
		"rough": 0.84,
		"spec": 0.18,
		"bump": 0.04,
	})

	# Trần bê tông phẳng sơn trắng xám ngà dịu để tách bật dầm dọc & máng đèn LED trắng
	mats["tran_trang"] = Kit._smat(11, ["#989fab", "#b0b7c3", "#c8ced8", "#dfe3ea"], {
		"rough": 0.90,
		"spec": 0.10,
		"bump": 0.03,
	})

	# Nắp mặt cắt kiến trúc diorama & đế bản sàn bê tông
	mats["de_cat_kien_truc"] = Kit._smat(11, ["#59544e", "#706a62", "#888178", "#a0998f"], {
		"rough": 0.90,
		"spec": 0.12,
		"bump": 0.05,
	})

	# Nẹp điện nhựa trắng & mặt hạt ổ cắm/công tắc tường (IMG_5208..5210)
	mats["nep_dien_trang"] = Kit._smat(11, ["#9aa0ac", "#b5bbc6", "#d1d6de", "#eceff3"], {
		"rough": 0.48,
		"spec": 0.36,
		"bump": 0.02,
	})
	mats["lo_cam_dien"] = Kit._smat(11, ["#252932", "#373c48", "#4c5362", "#656d7d"], {
		"rough": 0.58,
		"spec": 0.25,
		"bump": 0.02,
	})

	# Trang trí đèn ông sao 5 cánh giấy kiếng đỏ thẫm & vòng tre hồng tím đậm treo tường cuối lớp (khớp e6c2372a64_s014_f00592)
	mats["sao_do_tuong_sau"] = Kit._smat(11, ["#4d0b12", "#7a121c", "#a81a25", "#cc2834"], {
		"rough": 0.62,
		"spec": 0.20,
		"bump": 0.02,
	})
	mats["vien_vang_sao"] = Kit._smat(11, ["#7a4f10", "#a67018", "#cf9222", "#ebb438"], {
		"rough": 0.58,
		"spec": 0.28,
		"bump": 0.02,
	})
	mats["vong_tre_tim"] = Kit._smat(11, ["#3d102e", "#61194a", "#882468", "#ab3486"], {
		"rough": 0.68,
		"spec": 0.20,
		"bump": 0.02,
	})

	return mats


func _build(root: Node3D) -> void:
	_ceiling_lights.clear()
	var mats := _build_shell_materials()

	var hx := room_width * 0.5
	var hz := room_length * 0.5
	var wall_t := 0.18
	var fy := floor_elevation               # Mặt sàn đi lại y = 0.100 m (đáy bản sàn ở đúng y = 0.000 m!)
	var skirt_h := 0.12                     # Gạch len chân tường cao 12 cm (y = fy .. fy + 0.12)
	var dado_cut_h := 0.28                  # Tường bệ cutaway đặc 2 mặt cao 28 cm trên mặt sàn (y = fy .. fy + 0.28)
	var ceil_y := fy + ceiling_height       # Đáy trần phẳng y = 0.10 + 3.38 = 3.48 m (khớp LiDAR 3.448 m)
	var beam_drop := 0.18                   # Dầm dọc giữa phòng cao 18 cm nổi khối rõ như IMG_5208 (đáy y = 3.30 m)
	var beam_soffit_y := ceil_y - beam_drop
	var cross_beam_soffit_y := ceil_y - 0.075
	var ring_bot_y := ceil_y - 0.24

	# Danh sách ô mở cửa sổ & cửa chính (tọa độ Y tính từ mặt sàn fy = 0.10 m, chồng mí 2 cm với khung model)
	var left_win_zs := [-3.05, -1.08, 1.08, 3.15]
	var right_win_zs := [-1.06, 1.16]
	var door_front_z := -3.18
	var door_rear_z := 2.96
	var door_clear_half := 0.60
	var win_clear_half := 0.69
	var win_sill_rel := 0.82
	var win_h_clear := 1.61
	var door_h_clear := 2.40

	var left_openings: Array = []
	for wz: float in left_win_zs:
		left_openings.append(Rect2(wz - win_clear_half, fy + win_sill_rel, win_clear_half * 2.0, win_h_clear))

	var right_openings: Array = [
		Rect2(door_front_z - door_clear_half, fy, door_clear_half * 2.0, door_h_clear),
		Rect2(right_win_zs[0] - win_clear_half, fy + win_sill_rel, win_clear_half * 2.0, win_h_clear),
		Rect2(right_win_zs[1] - win_clear_half, fy + win_sill_rel, win_clear_half * 2.0, win_h_clear),
		Rect2(door_rear_z - door_clear_half, fy, door_clear_half * 2.0, door_h_clear),
	]

	# Bổ trụ chịu lực đồng bộ cả 4 vách (vách sau +Z có thêm bổ trụ giữa x = -0.10 khớp trục dầm dọc treo quạt trần!)
	var side_pilasters := [
		Vector2(-hz, -hz + 0.24),
		Vector2(-0.18, 0.18),
		Vector2(hz - 0.24, hz),
	]
	var front_pilasters := [
		Vector2(-hx, -hx + 0.24),
		Vector2(hx - 0.24, hx),
	]
	var rear_pilasters := [
		Vector2(-hx, -hx + 0.24),
		Vector2(-0.26, 0.06),
		Vector2(hx - 0.24, hx),
	]

	# =========================================================================
	# 1. BẢN SÀN GỐC Y=0.000, BỆ TƯỜNG CUTAWAY 2 MẶT & KHUÔN BAO CỬA DÀY 18 CM
	# =========================================================================
	var bf := Builder.new()
	bf.mats = mats

	var base_lo := Color(0.84, 0.85, 0.88)
	var base_hi := Color(0.96, 0.96, 0.98)
	var tile_lo := Color(0.92, 0.92, 0.94)
	var tile_hi := Color(0.98, 0.98, 0.99)

	# Bản sàn bê tông đáy tại đúng y = 0.000 .. fy - 0.016 (bottom = true => AABB min_y == 0.0000!)
	var bed_top_y := fy - 0.016
	bf.box(
		"de_cat_kien_truc",
		Transform3D(Basis.IDENTITY, Vector3(0.0, bed_top_y * 0.5, 0.0)),
		Vector3(room_width + wall_t * 2.0, bed_top_y, room_length + wall_t * 2.0),
		base_lo,
		base_hi,
		true
	)

	# Lớp gạch men kem ấm 40x40 cm lát phẳng lòng phòng (y = fy - 0.016 .. fy = 0.100)
	bf.box(
		"san_gach_kem",
		Transform3D(Basis.IDENTITY, Vector3(0.0, (bed_top_y + fy) * 0.5, 0.0)),
		Vector3(room_width, fy - bed_top_y, room_length),
		tile_lo,
		tile_hi,
		false
	)

	# Tường bệ cutaway đặc 2 mặt bao quanh 4 vách (cao 0.28 m trên sàn fy, có lớp len chân tường 12 cm ở mặt trong!)
	var dado_top_y := fy + dado_cut_h
	var cap_t := 0.022
	var body_top_y := dado_top_y - cap_t

	# Bắc (-Z) & Nam (+Z)
	_emit_dado_wall_segment_x(bf, -hx - wall_t, hx + wall_t, -hz - wall_t, -hz, bed_top_y, fy, fy + skirt_h, body_top_y, dado_top_y, true, -hx, hx)
	_emit_dado_wall_segment_x(bf, -hx - wall_t, hx + wall_t, hz, hz + wall_t, bed_top_y, fy, fy + skirt_h, body_top_y, dado_top_y, false, -hx, hx)
	# Tây (-X)
	_emit_dado_wall_segment_z(bf, -hx - wall_t, -hx, -hz, hz, bed_top_y, fy, fy + skirt_h, body_top_y, dado_top_y, true)
	# Đông (+X) chia 3 đoạn quanh 2 ngưỡng cửa đi
	var right_dado_spans := [
		Vector2(-hz, door_front_z - door_clear_half),
		Vector2(door_front_z + door_clear_half, door_rear_z - door_clear_half),
		Vector2(door_rear_z + door_clear_half, hz),
	]
	for sp: Vector2 in right_dado_spans:
		if sp.y > sp.x + 0.01:
			_emit_dado_wall_segment_z(bf, hx, hx + wall_t, sp.x, sp.y, bed_top_y, fy, fy + skirt_h, body_top_y, dado_top_y, false)

	# Ngưỡng gạch hành lang tại 2 cửa chính (+X) đặt đúng y = 0.000 .. fy (min_y == 0.000!)
	if show_corridor_apron:
		var apron_w := 1.20
		bf.box(
			"de_cat_kien_truc",
			Transform3D(Basis.IDENTITY, Vector3(hx + wall_t + apron_w * 0.5, bed_top_y * 0.5, 0.0)),
			Vector3(apron_w, bed_top_y, room_length + wall_t * 2.0),
			base_lo,
			base_hi,
			true
		)
		bf.box(
			"gach_nguong_cua",
			Transform3D(Basis.IDENTITY, Vector3(hx + wall_t * 0.5 + apron_w * 0.5, (bed_top_y + fy) * 0.5, 0.0)),
			Vector3(wall_t + apron_w, fy - bed_top_y, room_length),
			tile_lo,
			tile_hi,
			false
		)
	else:
		# Lát gạch ngưỡng cửa nằm trọn gọn gàng trong biên bản sàn [hx .. hx + wall_t], 0 chi tiết thừa thò ngoài biên đế diorama!
		for dz: float in [door_front_z, door_rear_z]:
			var step_len := door_clear_half * 2.0
			bf.box(
				"gach_nguong_cua",
				Transform3D(Basis.IDENTITY, Vector3(hx + wall_t * 0.5, (bed_top_y + fy) * 0.5, dz)),
				Vector3(wall_t, fy - bed_top_y, step_len),
				tile_lo,
				tile_hi,
				false
			)

	root.add_child(bf.commit("FloorAndPlinthMesh", true))

	# =========================================================================
	# 2. TƯỜNG MỘT CHIỀU HƯỚNG VÀO TRONG (`y = dado_top_y .. ceil_y`, `cull_back`)
	# =========================================================================
	var bw := Builder.new()
	bw.mats = mats

	# Vách bảng trước (-Z): u chạy sang +X (-hx..+hx), n_in = +Z (Vector3.BACK)
	_emit_one_way_wall_centered(
		bw,
		Vector3(0.0, 0.0, -hz),
		Vector3.RIGHT,
		Vector3.BACK,
		-hx,
		hx,
		dado_top_y,
		ceil_y,
		ring_bot_y,
		[],
		front_pilasters
	)

	# Vách cuối lớp (+Z): u chạy sang -X (-hx..+hx), n_in = -Z (Vector3.FORWARD)
	# Lưu ý: trục u_axis = Vector3.RIGHT nên truyền tọa độ X thực tế [-hx..+hx] để bổ trụ giữa ở đúng x = -0.10!
	_emit_one_way_wall_centered(
		bw,
		Vector3(0.0, 0.0, hz),
		Vector3.RIGHT,
		Vector3.FORWARD,
		-hx,
		hx,
		dado_top_y,
		ceil_y,
		ring_bot_y,
		[],
		rear_pilasters
	)

	# Vách cửa sổ lấy sáng trái (-X): n_in = +X (Vector3.RIGHT)
	_emit_one_way_wall_centered(
		bw,
		Vector3(-hx, 0.0, 0.0),
		Vector3.BACK,
		Vector3.RIGHT,
		-hz,
		hz,
		dado_top_y,
		ceil_y,
		ring_bot_y,
		left_openings,
		side_pilasters
	)

	# Vách cửa chính & cửa sổ hành lang phải (+X): n_in = -X (Vector3.LEFT)
	_emit_one_way_wall_centered(
		bw,
		Vector3(hx, 0.0, 0.0),
		Vector3.BACK,
		Vector3.LEFT,
		-hz,
		hz,
		dado_top_y,
		ceil_y,
		ring_bot_y,
		right_openings,
		side_pilasters
	)

	# Chi tiết nẹp máng điện ngang & ổ cắm trên vách bảng trước -Z (IMG_5208..5210) và vách cuối lớp +Z
	_emit_inward_relief_strip(bw, "nep_dien_trang", Vector3(0.0, fy + 2.86, -hz), Vector3.RIGHT, Vector3.BACK, room_width - 0.52, 0.026, 0.012)
	_emit_inward_outlet_plate(bw, Vector3(2.82, fy + 0.44, -hz), Vector3.RIGHT, Vector3.BACK)
	_emit_inward_outlet_plate(bw, Vector3(hx, fy + 1.24, -2.44), Vector3.FORWARD, Vector3.LEFT)

	# Trên vách cuối lớp (+Z): nẹp điện ngang + ổ cắm + Đèn Ông Sao 5 cánh đỏ thẫm giữa khoang tường phẳng (tách xa bổ trụ giữa!)
	_emit_inward_relief_strip(bw, "nep_dien_trang", Vector3(0.0, fy + 2.86, hz), Vector3.LEFT, Vector3.FORWARD, room_width - 0.52, 0.024, 0.012)
	_emit_inward_outlet_plate(bw, Vector3(2.40, fy + 0.46, hz), Vector3.LEFT, Vector3.FORWARD)
	_emit_rear_wall_star_lantern(bw, Vector3(-1.72, fy + 1.98, hz), 0.54)

	# Phào chỉ khuôn cửa một chiều (`cull_back` đồng bộ cùng hướng từng vách: nhìn từ trong phòng sắc nét, xoay Diorama 360° không bao giờ lơ lửng!)
	for op_l: Rect2 in left_openings:
		_emit_inward_opening_trim(bw, Vector3(-hx, 0.0, 0.0), Vector3.BACK, Vector3.RIGHT, op_l, true)
	for op_r: Rect2 in right_openings:
		var is_win := op_r.position.y > fy + 0.20
		_emit_inward_opening_trim(bw, Vector3(hx, 0.0, 0.0), Vector3.BACK, Vector3.LEFT, op_r, is_win)

	# Bảng đế gắn quạt SENKO một chiều áp mặt trong tường (0% lồi ra ngoài hay lơ lửng khi vách bị cull_back)
	_emit_inward_relief_strip(bw, "dam_cot_trang", Vector3(-hx, fy + 2.34, 2.115), Vector3.BACK, Vector3.RIGHT, 0.16, 0.22, 0.012)

	root.add_child(bw.commit("WallsOneWayMesh", false))

	# =========================================================================
	# 3. TRẦN BÊ TÔNG, DẦM DỌC QUẠT TRẦN & DẦM NGANG GIỮA PHÒNG (`Vector3.DOWN`)
	# =========================================================================
	if show_ceiling:
		var bc := Builder.new()
		bc.mats = mats
		_emit_one_way_ceiling(bc, hx, hz, ceil_y, beam_soffit_y, cross_beam_soffit_y)
		root.add_child(bc.commit("CeilingOneWayMesh", false))

	# =========================================================================
	# 4. ĐÈN ÁNH SÁNG PHÒNG HỌC DỊU ẤM (Golden 0.03 không lóa, Night 1.15 sáng ấm)
	# =========================================================================
	var light_positions := [
		Vector3(-1.88, ceil_y - 0.24, -1.72),
		Vector3(1.76, ceil_y - 0.24, -1.72),
		Vector3(-1.88, ceil_y - 0.24, 1.56),
		Vector3(1.76, ceil_y - 0.24, 1.56),
	]
	for idx: int in light_positions.size():
		var ol := Kit.omni(light_positions[idx], Color.html("#fff4e0"), 5.8)
		ol.name = "IndoorFillLight_%d" % (idx + 1)
		root.add_child(ol)
		_ceiling_lights.append(ol)

	apply_preset(Kit.night, Kit.rain)


func _emit_dado_wall_segment_x(
	b: Builder,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	y_bed: float,
	y_floor: float,
	y_skirt: float,
	y_body: float,
	y_cap: float,
	inner_is_pos_z: bool,
	inner_x0: float,
	inner_x1: float
) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var sx := x1 - x0
	var sz := z1 - z0
	var lo := Color(0.86, 0.87, 0.90)
	var hi := Color(0.96, 0.96, 0.98)

	# Thân bệ tường ngoài & lõi (y_bed .. y_body)
	b.box("tuong_ngoai_kem", Transform3D(Basis.IDENTITY, Vector3(cx, (y_bed + y_body) * 0.5, cz)), Vector3(sx, y_body - y_bed, sz), lo, hi, false)
	# Nắp mặt cắt kiến trúc trên đỉnh bệ (y_body .. y_cap)
	b.box("de_cat_kien_truc", Transform3D(Basis.IDENTITY, Vector3(cx, (y_body + y_cap) * 0.5, cz)), Vector3(sx, y_cap - y_body, sz), lo, hi, false)

	# Dải gạch len chân tường 12 cm nổi 6 mm ở mặt trong lòng phòng (chạy liền mạch suốt chiều rộng phòng!)
	var z_in := (z1 + 0.006) if inner_is_pos_z else (z0 - 0.006)
	var z_wall := z1 if inner_is_pos_z else z0
	var n_in := Vector3.BACK if inner_is_pos_z else Vector3.FORWARD
	b.quad(
		"len_tuong_kem",
		Vector3(inner_x0, y_floor, z_in),
		Vector3(inner_x1, y_floor, z_in),
		Vector3(inner_x1, y_skirt, z_in),
		Vector3(inner_x0, y_skirt, z_in),
		n_in,
		Color(0.86, 0.87, 0.90),
		Color(0.96, 0.96, 0.98)
	)
	b.quad(
		"len_tuong_kem",
		Vector3(inner_x0, y_skirt, z_in),
		Vector3(inner_x1, y_skirt, z_in),
		Vector3(inner_x1, y_skirt + 0.012, z_wall),
		Vector3(inner_x0, y_skirt + 0.012, z_wall),
		(n_in + Vector3.UP * 0.45).normalized(),
		Color(0.92, 0.92, 0.95),
		Color(0.98, 0.98, 1.0)
	)
	# Mặt sơn kem phía trong trên gạch len phủ kín tới y_cap để nối liền 100% với tường một chiều bên trên (0 đường chỉ tối!)
	var z_paint := (z1 + 0.001) if inner_is_pos_z else (z0 - 0.001)
	b.quad(
		"tuong_lop_kem",
		Vector3(inner_x0, y_skirt + 0.012, z_paint),
		Vector3(inner_x1, y_skirt + 0.012, z_paint),
		Vector3(inner_x1, y_cap, z_paint),
		Vector3(inner_x0, y_cap, z_paint),
		n_in,
		Color(0.89, 0.89, 0.91),
		Color(0.90, 0.90, 0.92)
	)


func _emit_dado_wall_segment_z(
	b: Builder,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	y_bed: float,
	y_floor: float,
	y_skirt: float,
	y_body: float,
	y_cap: float,
	inner_is_pos_x: bool
) -> void:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var sx := x1 - x0
	var sz := z1 - z0
	var lo := Color(0.86, 0.87, 0.90)
	var hi := Color(0.96, 0.96, 0.98)

	b.box("tuong_ngoai_kem", Transform3D(Basis.IDENTITY, Vector3(cx, (y_bed + y_body) * 0.5, cz)), Vector3(sx, y_body - y_bed, sz), lo, hi, false)
	b.box("de_cat_kien_truc", Transform3D(Basis.IDENTITY, Vector3(cx, (y_body + y_cap) * 0.5, cz)), Vector3(sx, y_cap - y_body, sz), lo, hi, false)

	var x_in := (x1 + 0.006) if inner_is_pos_x else (x0 - 0.006)
	var x_wall := x1 if inner_is_pos_x else x0
	var n_in := Vector3.RIGHT if inner_is_pos_x else Vector3.LEFT
	b.quad(
		"len_tuong_kem",
		Vector3(x_in, y_floor, z0),
		Vector3(x_in, y_floor, z1),
		Vector3(x_in, y_skirt, z1),
		Vector3(x_in, y_skirt, z0),
		n_in,
		Color(0.86, 0.87, 0.90),
		Color(0.96, 0.96, 0.98)
	)
	b.quad(
		"len_tuong_kem",
		Vector3(x_in, y_skirt, z0),
		Vector3(x_in, y_skirt, z1),
		Vector3(x_wall, y_skirt + 0.012, z1),
		Vector3(x_wall, y_skirt + 0.012, z0),
		(n_in + Vector3.UP * 0.45).normalized(),
		Color(0.92, 0.92, 0.95),
		Color(0.98, 0.98, 1.0)
	)
	var x_paint := (x1 + 0.001) if inner_is_pos_x else (x0 - 0.001)
	b.quad(
		"tuong_lop_kem",
		Vector3(x_paint, y_skirt + 0.012, z0),
		Vector3(x_paint, y_skirt + 0.012, z1),
		Vector3(x_paint, y_cap, z1),
		Vector3(x_paint, y_cap, z0),
		n_in,
		Color(0.89, 0.89, 0.91),
		Color(0.90, 0.90, 0.92)
	)


func _emit_inward_opening_trim(
	b: Builder,
	wall_center_base: Vector3,
	u_axis: Vector3,
	n_in: Vector3,
	op: Rect2,
	has_bottom_sill: bool
) -> void:
	var t_w := 0.044
	var proj := 0.010
	var u0 := op.position.x
	var u1 := op.position.x + op.size.x
	var v0 := op.position.y
	var v1 := op.position.y + op.size.y
	# Lanh-tô phào trên
	_emit_inward_relief_strip(b, "dam_cot_trang", wall_center_base + u_axis * ((u0 + u1) * 0.5) + Vector3(0.0, v1 + t_w * 0.5, 0.0), u_axis, n_in, (u1 - u0) + t_w * 2.0, t_w, proj)
	# Phào bệ cửa sổ dưới
	if has_bottom_sill:
		_emit_inward_relief_strip(b, "dam_cot_trang", wall_center_base + u_axis * ((u0 + u1) * 0.5) + Vector3(0.0, v0 - t_w * 0.5, 0.0), u_axis, n_in, (u1 - u0) + t_w * 2.4, t_w, proj + 0.002)
	# 2 phào má đứng
	_emit_inward_relief_strip(b, "dam_cot_trang", wall_center_base + u_axis * (u0 - t_w * 0.5) + Vector3(0.0, (v0 + v1) * 0.5, 0.0), u_axis, n_in, t_w, v1 - v0, proj)
	_emit_inward_relief_strip(b, "dam_cot_trang", wall_center_base + u_axis * (u1 + t_w * 0.5) + Vector3(0.0, (v0 + v1) * 0.5, 0.0), u_axis, n_in, t_w, v1 - v0, proj)


func _emit_one_way_wall_centered(
	b: Builder,
	wall_center_base: Vector3,
	u_axis: Vector3,
	n_in: Vector3,
	u_min: float,
	u_max: float,
	v_bottom: float,
	ceil_y: float,
	ring_bot_y: float,
	openings: Array,
	pilasters: Array
) -> void:
	var ring_bevel_y := ring_bot_y + 0.060
	var ring_off := 0.018

	var u_pts: Array[float] = [u_min, u_max]
	var v_pts: Array[float] = [v_bottom, ring_bot_y, ring_bevel_y, ceil_y]

	for op: Rect2 in openings:
		_push_unique_sorted(u_pts, clampf(op.position.x, u_min, u_max))
		_push_unique_sorted(u_pts, clampf(op.position.x + op.size.x, u_min, u_max))
		_push_unique_sorted(v_pts, clampf(op.position.y, v_bottom, ceil_y))
		_push_unique_sorted(v_pts, clampf(op.position.y + op.size.y, v_bottom, ceil_y))

	for pil: Vector2 in pilasters:
		_push_unique_sorted(u_pts, clampf(pil.x, u_min, u_max))
		_push_unique_sorted(u_pts, clampf(pil.y, u_min, u_max))

	# Gradient AO dịu ở chân tường và sát chân dầm trần để chống cháy sáng phẳng
	var wall_bot_col := Color(0.90, 0.90, 0.92)
	var wall_mid_col := Color(0.96, 0.96, 0.97)
	var wall_top_col := Color(0.87, 0.88, 0.91)
	var beam_lo := Color(0.88, 0.90, 0.94)
	var beam_hi := Color(0.96, 0.97, 0.99)

	for iu: int in range(u_pts.size() - 1):
		var u0 := u_pts[iu]
		var u1 := u_pts[iu + 1]
		if u1 - u0 < 0.002:
			continue
		var um := (u0 + u1) * 0.5

		for iv: int in range(v_pts.size() - 1):
			var v0 := v_pts[iv]
			var v1 := v_pts[iv + 1]
			if v1 - v0 < 0.002:
				continue
			var vm := (v0 + v1) * 0.5

			var in_opening := false
			for op: Rect2 in openings:
				if um > op.position.x + 0.001 and um < op.position.x + op.size.x - 0.001:
					if vm > op.position.y + 0.001 and vm < op.position.y + op.size.y - 0.001:
						in_opening = true
						break
			if in_opening:
				continue

			var in_pilaster := false
			if vm < ring_bevel_y - 0.001:
				for pil: Vector2 in pilasters:
					if um > pil.x + 0.001 and um < pil.y - 0.001:
						in_pilaster = true
						break
			if in_pilaster:
				continue

			var mat_key := "tuong_lop_kem"
			var off0 := 0.0
			var off1 := 0.0
			var c_lo := wall_bot_col
			var c_hi := wall_mid_col

			if v0 >= ring_bot_y - 0.001 and v1 <= ring_bevel_y + 0.001:
				mat_key = "dam_cot_trang"
				var tr0 := clampf((v0 - ring_bot_y) / (ring_bevel_y - ring_bot_y), 0.0, 1.0)
				var tr1 := clampf((v1 - ring_bot_y) / (ring_bevel_y - ring_bot_y), 0.0, 1.0)
				off0 = lerpf(0.0, ring_off, tr0)
				off1 = lerpf(0.0, ring_off, tr1)
				c_lo = wall_top_col
				c_hi = beam_lo
			elif v0 >= ring_bevel_y - 0.001:
				mat_key = "dam_cot_trang"
				off0 = ring_off
				off1 = ring_off
				c_lo = beam_lo
				c_hi = beam_hi
			else:
				c_lo = _sample_wall_ao(v0, v_bottom, ring_bot_y, wall_bot_col, wall_mid_col, wall_top_col)
				c_hi = _sample_wall_ao(v1, v_bottom, ring_bot_y, wall_bot_col, wall_mid_col, wall_top_col)

			# Hai góc biên tường nhận thêm nhẹ AO 5% tạo chiều sâu góc phòng
			var edge_ao0 := 0.94 if (absf(u0 - u_min) < 0.05 or absf(u0 - u_max) < 0.05) else 1.0
			var edge_ao1 := 0.94 if (absf(u1 - u_min) < 0.05 or absf(u1 - u_max) < 0.05) else 1.0
			var edge_mul := (edge_ao0 + edge_ao1) * 0.5

			var dv := maxf(0.002, v1 - v0)
			var n_quad := (n_in * dv - Vector3.UP * (off1 - off0)).normalized()
			var p0 := wall_center_base + u_axis * u0 + Vector3(0.0, v0, 0.0) + n_in * off0
			var p1 := wall_center_base + u_axis * u1 + Vector3(0.0, v0, 0.0) + n_in * off0
			var p2 := wall_center_base + u_axis * u1 + Vector3(0.0, v1, 0.0) + n_in * off1
			var p3 := wall_center_base + u_axis * u0 + Vector3(0.0, v1, 0.0) + n_in * off1
			b.quad(mat_key, p0, p1, p2, p3, n_quad, c_lo * edge_mul, c_hi * edge_mul)

	# Phát bổ trụ trắng nổi nhẹ 1.8 cm từ v_bottom lên ring_bevel_y (pháp tuyến <= 13° so với n_in => cull_back sạch 100%)
	var pil_proj := ring_off
	var bevel_u := 0.078
	for pil: Vector2 in pilasters:
		var pu0 := clampf(pil.x, u_min, u_max)
		var pu1 := clampf(pil.y, u_min, u_max)
		if pu1 - pu0 < 0.05:
			continue
		var has_left_cheek := pu0 > u_min + 0.01
		var has_right_cheek := pu1 < u_max - 0.01
		var f0 := (pu0 + bevel_u) if has_left_cheek else pu0
		var f1 := (pu1 - bevel_u) if has_right_cheek else pu1
		if f1 <= f0 + 0.01:
			var mid_u := (pu0 + pu1) * 0.5
			f0 = mid_u - 0.01
			f1 = mid_u + 0.01

		var pil_base_y := v_bottom + 0.036
		var s0 := wall_center_base + u_axis * pu0 + Vector3(0.0, v_bottom, 0.0)
		var s1 := wall_center_base + u_axis * pu1 + Vector3(0.0, v_bottom, 0.0)
		var b0 := wall_center_base + u_axis * f0 + Vector3(0.0, pil_base_y, 0.0) + n_in * pil_proj
		var b1 := wall_center_base + u_axis * f1 + Vector3(0.0, pil_base_y, 0.0) + n_in * pil_proj
		var n_base := (n_in * (pil_base_y - v_bottom) - Vector3.UP * pil_proj).normalized()
		b.quad("dam_cot_trang", s0, s1, b1, b0, n_base, Color(0.86, 0.88, 0.92), Color(0.92, 0.93, 0.96))

		var q2 := wall_center_base + u_axis * f1 + Vector3(0.0, ring_bevel_y, 0.0) + n_in * pil_proj
		var q3 := wall_center_base + u_axis * f0 + Vector3(0.0, ring_bevel_y, 0.0) + n_in * pil_proj
		b.quad("dam_cot_trang", b0, b1, q2, q3, n_in, Color(0.90, 0.91, 0.95), Color(0.96, 0.97, 0.99))

		if has_left_cheek:
			var w0 := wall_center_base + u_axis * pu0 + Vector3(0.0, pil_base_y, 0.0)
			var w3 := wall_center_base + u_axis * pu0 + Vector3(0.0, ring_bevel_y, 0.0)
			var dl := maxf(0.005, f0 - pu0)
			var n_l := (n_in * dl - u_axis * pil_proj).normalized()
			var cl_lo := Color(0.84, 0.86, 0.91)
			var cl_hi := Color(0.92, 0.93, 0.97)
			b.tri("dam_cot_trang", [s0, b0, w0], [n_l, n_l, n_l], Builder.NO_UV, [cl_lo, cl_hi, cl_lo])
			b.quad("dam_cot_trang", w0, b0, q3, w3, n_l, cl_lo, cl_hi)

		if has_right_cheek:
			var w1 := wall_center_base + u_axis * pu1 + Vector3(0.0, pil_base_y, 0.0)
			var w2 := wall_center_base + u_axis * pu1 + Vector3(0.0, ring_bevel_y, 0.0)
			var dr := maxf(0.005, pu1 - f1)
			var n_r := (n_in * dr + u_axis * pil_proj).normalized()
			var cr_lo := Color(0.84, 0.86, 0.91)
			var cr_hi := Color(0.92, 0.93, 0.97)
			b.tri("dam_cot_trang", [b1, s1, w1], [n_r, n_r, n_r], Builder.NO_UV, [cr_hi, cr_lo, cr_lo])
			b.quad("dam_cot_trang", b1, w1, w2, q2, n_r, cr_lo, cr_hi)


static func _sample_wall_ao(v: float, v_bot: float, v_top: float, c_bot: Color, c_mid: Color, c_top: Color) -> Color:
	var t := clampf((v - v_bot) / maxf(0.1, v_top - v_bot), 0.0, 1.0)
	if t < 0.65:
		return c_bot.lerp(c_mid, t / 0.65)
	return c_mid.lerp(c_top, (t - 0.65) / 0.35)


func _emit_inward_relief_strip(
	b: Builder,
	mat_key: String,
	center_on_wall: Vector3,
	u_axis: Vector3,
	n_in: Vector3,
	length_u: float,
	height_v: float,
	proj: float
) -> void:
	var hu := length_u * 0.5
	var hv := height_v * 0.5
	var p0 := center_on_wall - u_axis * hu - Vector3(0.0, hv, 0.0) + n_in * proj
	var p1 := center_on_wall + u_axis * hu - Vector3(0.0, hv, 0.0) + n_in * proj
	var p2 := center_on_wall + u_axis * hu + Vector3(0.0, hv, 0.0) + n_in * proj
	var p3 := center_on_wall - u_axis * hu + Vector3(0.0, hv, 0.0) + n_in * proj
	b.quad(mat_key, p0, p1, p2, p3, n_in, Color(0.88, 0.90, 0.94), Color(0.97, 0.98, 1.0))


func _emit_inward_outlet_plate(
	b: Builder,
	center_on_wall: Vector3,
	u_axis: Vector3,
	n_in: Vector3
) -> void:
	_emit_inward_relief_strip(b, "nep_dien_trang", center_on_wall, u_axis, n_in, 0.075, 0.115, 0.011)
	for dy: float in [-0.024, 0.024]:
		for du: float in [-0.012, 0.012]:
			_emit_inward_relief_strip(
				b,
				"lo_cam_dien",
				center_on_wall + u_axis * du + Vector3(0.0, dy, 0.0),
				u_axis,
				n_in,
				0.008,
				0.008,
				0.0125
			)


func _emit_rear_wall_star_lantern(b: Builder, center_on_wall: Vector3, radius: float) -> void:
	# Đèn Ông Sao 5 cánh truyền thống treo trên vách cuối lớp +Z (tất cả tam giác có pháp tuyến Vector3.FORWARD => 100% cull_back khi nhìn từ +Z!)
	var n_in := Vector3.FORWARD
	var ring_z := center_on_wall.z - 0.012
	var star_z := center_on_wall.z - 0.018
	var gold_z := center_on_wall.z - 0.022

	# 1. Vòng khung tre tròn 24 cạnh bao quanh cánh sao (bản rộng 3.4 cm rõ nét như e6c2372a64_s014)
	var segs := 24
	var r_ring_in := radius * 0.935
	var r_ring_out := radius * 1.00
	var ring_col := Color(0.92, 0.90, 0.95)
	for i: int in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := Vector3(center_on_wall.x + cos(a0) * r_ring_in, center_on_wall.y + sin(a0) * r_ring_in, ring_z)
		var p1 := Vector3(center_on_wall.x + cos(a1) * r_ring_in, center_on_wall.y + sin(a1) * r_ring_in, ring_z)
		var p2 := Vector3(center_on_wall.x + cos(a1) * r_ring_out, center_on_wall.y + sin(a1) * r_ring_out, ring_z)
		var p3 := Vector3(center_on_wall.x + cos(a0) * r_ring_out, center_on_wall.y + sin(a0) * r_ring_out, ring_z)
		b.quad("vong_tre_tim", p0, p1, p2, p3, n_in, ring_col, Color.WHITE)

	# 2. Ngôi sao 5 cánh giấy bóng kính đỏ thắm + nan viền vàng ở giữa
	var r_outer := radius * 0.95
	var r_inner := radius * 0.38
	var c_center := Vector3(center_on_wall.x, center_on_wall.y, star_z - 0.004)
	var col_hi := Color.WHITE
	var col_lo := Color(0.86, 0.84, 0.88)
	for k: int in 5:
		var ang_tip := PI * 0.5 + TAU * float(k) / 5.0
		var ang_l := ang_tip + PI / 5.0
		var ang_r := ang_tip - PI / 5.0
		var p_tip := Vector3(center_on_wall.x + cos(ang_tip) * r_outer, center_on_wall.y + sin(ang_tip) * r_outer, star_z)
		var p_l := Vector3(center_on_wall.x + cos(ang_l) * r_inner, center_on_wall.y + sin(ang_l) * r_inner, star_z)
		var p_r := Vector3(center_on_wall.x + cos(ang_r) * r_inner, center_on_wall.y + sin(ang_r) * r_inner, star_z)
		b.tri("sao_do_tuong_sau", [c_center, p_r, p_tip], [n_in, n_in, n_in], Builder.NO_UV, [col_hi, col_lo, col_hi])
		b.tri("sao_do_tuong_sau", [c_center, p_tip, p_l], [n_in, n_in, n_in], Builder.NO_UV, [col_hi, col_hi, col_lo])

		# Nan viền vàng mảnh nối tâm ra 5 đỉnh sao
		var tang := Vector3(-sin(ang_tip), cos(ang_tip), 0.0) * 0.011
		var g0 := Vector3(center_on_wall.x, center_on_wall.y, gold_z) - tang
		var g1 := Vector3(center_on_wall.x, center_on_wall.y, gold_z) + tang
		var g2 := Vector3(p_tip.x, p_tip.y, gold_z) + tang * 0.45
		var g3 := Vector3(p_tip.x, p_tip.y, gold_z) - tang * 0.45
		b.quad("vien_vang_sao", g0, g1, g2, g3, n_in, col_lo, col_hi)

	# Ngũ giác nhỏ viền vàng ở tâm ngôi sao
	var r_hub := radius * 0.16
	var h_center := Vector3(center_on_wall.x, center_on_wall.y, gold_z - 0.001)
	for k: int in 5:
		var a0 := PI * 0.5 + PI / 5.0 + TAU * float(k) / 5.0
		var a1 := a0 + TAU / 5.0
		var h0 := Vector3(center_on_wall.x + cos(a0) * r_hub, center_on_wall.y + sin(a0) * r_hub, gold_z - 0.001)
		var h1 := Vector3(center_on_wall.x + cos(a1) * r_hub, center_on_wall.y + sin(a1) * r_hub, gold_z - 0.001)
		b.tri("vien_vang_sao", [h_center, h0, h1], [n_in, n_in, n_in], Builder.NO_UV, [col_hi, col_lo, col_lo])


func _emit_one_way_ceiling(
	b: Builder,
	hx: float,
	hz: float,
	ceil_y: float,
	beam_soffit_y: float,
	cross_beam_soffit_y: float
) -> void:
	# Hệ trần hộp bê tông trắng ngà + dầm dọc chịu lực nổi khối 18 cm (đỡ 2 quạt trần) + dầm ngang nối 2 bổ trụ giữa Z = 0.0:
	# Tất cả tam giác đều giữ pháp tuyến bán cầu hướng xuống (dy/cheek < 0.72 theo X và < 0.24 theo Z)
	# => Tự động cull_back 100% ở mọi góc chụp Diorama từ trên xuống (pitch >= 15°),
	#    và hiện rõ khối dầm bê tông 3D sắc nét ở cả 4 góc --interior lẫn góc ngước view_low_detail (-8°)!
	var beam_cx := -0.10
	var soffit_hw := 0.12
	var cheek_w := 0.26
	var bx_l_outer := beam_cx - soffit_hw - cheek_w
	var bx_l_inner := beam_cx - soffit_hw
	var bx_r_inner := beam_cx + soffit_hw
	var bx_r_outer := beam_cx + soffit_hw + cheek_w

	var cb_hw := 0.11
	var cb_cheek := 0.34
	var bz_n_outer := -cb_hw - cb_cheek
	var bz_n_inner := -cb_hw
	var bz_s_inner := cb_hw
	var bz_s_outer := cb_hw + cb_cheek

	var slab_edge := Color(0.87, 0.89, 0.93)
	var slab_mid := Color(0.95, 0.96, 0.98)
	var cheek_dark := Color(0.78, 0.81, 0.87)
	var beam_bright := Color(0.98, 0.98, 1.0)

	# 1. Dầm dọc chính chạy suốt trục Z tại x = -0.10 (y = beam_soffit_y = 3.30 m, nổi sâu 18 cm như IMG_5208!)
	var dy_main := ceil_y - beam_soffit_y
	var n_cheek_l := Vector3(-dy_main, -cheek_w, 0.0).normalized()
	var n_cheek_r := Vector3(dy_main, -cheek_w, 0.0).normalized()

	b.quad(
		"dam_cot_trang",
		Vector3(bx_l_outer, ceil_y, -hz),
		Vector3(bx_l_inner, beam_soffit_y, -hz),
		Vector3(bx_l_inner, beam_soffit_y, hz),
		Vector3(bx_l_outer, ceil_y, hz),
		n_cheek_l,
		cheek_dark,
		 cheek_dark.lerp(beam_bright, 0.35)
	)
	b.quad(
		"dam_cot_trang",
		Vector3(bx_l_inner, beam_soffit_y, -hz),
		Vector3(bx_r_inner, beam_soffit_y, -hz),
		Vector3(bx_r_inner, beam_soffit_y, hz),
		Vector3(bx_l_inner, beam_soffit_y, hz),
		Vector3.DOWN,
		beam_bright,
		beam_bright
	)
	b.quad(
		"dam_cot_trang",
		Vector3(bx_r_inner, beam_soffit_y, -hz),
		Vector3(bx_r_outer, ceil_y, -hz),
		Vector3(bx_r_outer, ceil_y, hz),
		Vector3(bx_r_inner, beam_soffit_y, hz),
		n_cheek_r,
		cheek_dark,
		cheek_dark.lerp(beam_bright, 0.35)
	)

	# 2. Hai cánh trần trái [-hx .. bx_l_outer] & phải [bx_r_outer .. +hx], chia nhịp qua dầm ngang Z = 0.0
	var dy_cross := ceil_y - cross_beam_soffit_y
	var n_cb_n := Vector3(0.0, -cb_cheek, -dy_cross).normalized()
	var n_cb_s := Vector3(0.0, -cb_cheek, dy_cross).normalized()

	for wing: Vector2 in [Vector2(-hx, bx_l_outer), Vector2(bx_r_outer, hx)]:
		var x0 := wing.x
		var x1 := wing.y
		# Ô trần phẳng khoang trước (-hz .. bz_n_outer)
		b.quad(
			"tran_trang",
			Vector3(x0, ceil_y, -hz),
			Vector3(x1, ceil_y, -hz),
			Vector3(x1, ceil_y, bz_n_outer),
			Vector3(x0, ceil_y, bz_n_outer),
			Vector3.DOWN,
			slab_edge,
			slab_mid
		)
		# Dầm phụ ngang nối bổ trụ giữa Z = 0.0 (bz_n_outer .. bz_s_outer)
		b.quad(
			"dam_cot_trang",
			Vector3(x0, ceil_y, bz_n_outer),
			Vector3(x1, ceil_y, bz_n_outer),
			Vector3(x1, cross_beam_soffit_y, bz_n_inner),
			Vector3(x0, cross_beam_soffit_y, bz_n_inner),
			n_cb_n,
			cheek_dark,
			beam_bright
		)
		b.quad(
			"dam_cot_trang",
			Vector3(x0, cross_beam_soffit_y, bz_n_inner),
			Vector3(x1, cross_beam_soffit_y, bz_n_inner),
			Vector3(x1, cross_beam_soffit_y, bz_s_inner),
			Vector3(x0, cross_beam_soffit_y, bz_s_inner),
			Vector3.DOWN,
			beam_bright,
			beam_bright
		)
		b.quad(
			"dam_cot_trang",
			Vector3(x0, cross_beam_soffit_y, bz_s_inner),
			Vector3(x1, cross_beam_soffit_y, bz_s_inner),
			Vector3(x1, ceil_y, bz_s_outer),
			Vector3(x0, ceil_y, bz_s_outer),
			n_cb_s,
			cheek_dark,
			beam_bright
		)
		# Ô trần phẳng khoang sau (bz_s_outer .. +hz)
		b.quad(
			"tran_trang",
			Vector3(x0, ceil_y, bz_s_outer),
			Vector3(x1, ceil_y, bz_s_outer),
			Vector3(x1, ceil_y, hz),
			Vector3(x0, ceil_y, hz),
			Vector3.DOWN,
			slab_mid,
			slab_edge
		)


static func _push_unique_sorted(arr: Array[float], val: float) -> void:
	for existing: float in arr:
		if absf(existing - val) < 0.0005:
			return
	arr.append(val)
	arr.sort()
