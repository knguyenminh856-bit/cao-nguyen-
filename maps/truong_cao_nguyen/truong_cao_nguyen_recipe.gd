@tool
extends RefCounted
## Bước 1 — Công thức địa hình nền phẳng chuẩn tỉ lệ 1:1,100 cho Trường THPT Thực Hành Cao Nguyên.
## Tương thích 100% GL Compatibility / WebGL2 & Zero-Repack Live Web Inspector (không dùng class_name).

var _side_bed_bounds: Dictionary = {}
const SideBeds := preload("res://models/san_bai/khung_bon_cay/khung_bon_cay.gd")

const BOUNDS := Rect2(-96.0, -46.0, 192.0, 96.0)

# Đa giác hàng rào 5 đỉnh chuẩn Mục 7.1 ARCHITECTURE.md:
# NW(-84.0, -36.1) -> NE(+62.9, -36.1) -> E_bend(+82.9, +2.6) -> SE(+82.5, +35.9) -> SW(-84.0, +35.9)
const FENCE_NW := Vector2(-84.0, -36.1)
const FENCE_NE := Vector2(62.9, -36.1)
const FENCE_E_BEND := Vector2(82.9, 2.6)
const FENCE_SE := Vector2(82.5, 35.9)
const FENCE_SW := Vector2(-84.0, 35.9)

const PAINT_MAIN_ROAD := Vector3(1.0, 0.92, 0.0)
const PAINT_NORTH_ALLEY := Vector3(0.9, 0.75, 0.0)
const PAINT_SHOULDER_DIRT := Vector3(0.66, 0.0, 0.0)
const PAINT_SOUTH_CURB_EDGE := Vector3(0.62, 0.62, 0.0)
const PAINT_OUTER_GRASS := Vector3(0.08, 0.0, 0.05)
const PAINT_PARK_GRASS := Vector3(0.0, 0.0, 0.0)
const PAINT_FOUNDATION_PAD := Vector3(0.35, 0.25, 0.0)

# Hình học Dãy 2 (Nhà xe Xiên Đông-Bắc) tiền tính sẵn cho _is_inside_foundation_or_paved
const SHED2_P0 := Vector2(62.55, -30.07)
const SHED2_P1 := Vector2(67.07, -21.32)
const SHED2_LEN := 9.848497
const SHED2_DIR := Vector2(0.458953, 0.888461)
const SHED2_NOUT := Vector2(0.888461, -0.458953)


func height(x: float, z: float) -> float:
	# Grid substrate immediately underneath the small, detailed east U-wing dirt
	# mesh. Adjacent grid triangles remain hidden by original paving/foundations.
	if x >= 60.0 and x <= 62.0 and z >= -23.5 and z <= -14.5:
		return -0.43
	# Lower only the hidden native terrain grid under the northwest courtyard (portico-left)
	# RGB-D bed, so the surveyed low soil shows instead of the flat base terrain.
	if (x >= 17.0 and x <= 30.5 and z >= -15.0 and z <= -11.0) or (x >= 17.0 and x <= 21.25 and z >= -14.5 and z <= 2.5):
		return -0.15
	return 0.0


func paint(x: float, z: float) -> Vector3:
	if _is_inside_fence(x, z):
		if _is_inside_foundation_or_paved(x, z):
			return PAINT_FOUNDATION_PAD
		return PAINT_PARK_GRASS

	# --- Bên ngoài đa giác hàng rào 5 đỉnh ---
	# 1. Tính trọng số mượt trên lưới 0.5 u cho tuyến đường thẳng phía Nam & đường chéo Y Wang
	#    (lõi đường giữ nguyên Vector3(1.0, 0.92, 0.0), biên feather 0.45 u chống răng cưa tam giác chéo)
	var main_road_w := 0.0

	# Tuyến đường thẳng phía Nam ngoài rào: triệt tiêu hoàn toàn vệt bùn vùng vỉa hè [35.9..37.5] & khép kín góc cua Đông-Nam nối lõi Y Wang
	if z >= 35.9 and z <= 44.9 and x >= FENCE_SW.x - 0.25 and x <= FENCE_SE.x + 11.05:
		var ws_out_s := clampf((44.9 - z) / 0.8, 0.0, 1.0)
		if (x >= -33.00 and x <= 62.50) or x > FENCE_SE.x + 0.35:
			main_road_w = maxf(main_road_w, ws_out_s)
		elif z < 36.25:
			return PAINT_SOUTH_CURB_EDGE
		else:
			main_road_w = maxf(main_road_w, ws_out_s)
	elif z >= 36.05 and z <= 44.9:
		var ws_in := clampf((z - 36.05) / 0.70, 0.0, 1.0)
		var ws_out := clampf((44.9 - z) / 0.8, 0.0, 1.0)
		main_road_w = maxf(main_road_w, minf(ws_in, ws_out))

	# Tuyến đường chéo Y Wang phía Đông Bắc & Đông ngoài rào: cách cạnh rào [0.8 .. 11.5 u] về +X
	if z >= -46.0 and z <= 37.0:
		var dx_yw := x - _east_fence_ref_x(z)
		if dx_yw >= 0.35 and dx_yw <= 11.95:
			var wy_in := clampf((dx_yw - 0.35) / 0.9, 0.0, 1.0)
			var wy_out := clampf((11.95 - dx_yw) / 0.9, 0.0, 1.0)
			main_road_w = maxf(main_road_w, minf(wy_in, wy_out))

	if main_road_w >= 0.999:
		return PAINT_MAIN_ROAD

	# 2. Hẻm nhỏ phía Bắc ngoài rào: z in [-41.0 .. -36.8], x in [-84.0 .. +64.0]
	var alley_w := 0.0
	if z >= -41.25 and z <= -36.55 and x >= -84.25 and x <= 64.25:
		var wa_z := minf(clampf((z + 41.25) / 0.5, 0.0, 1.0), clampf((-36.55 - z) / 0.5, 0.0, 1.0))
		var wa_x := minf(clampf((x + 84.25) / 0.5, 0.0, 1.0), clampf((64.25 - x) / 0.5, 0.0, 1.0))
		alley_w = minf(wa_z, wa_x)

	if main_road_w > 0.001:
		var base_under_main := PAINT_NORTH_ALLEY if alley_w >= 0.5 else PAINT_SHOULDER_DIRT
		return base_under_main.lerp(PAINT_MAIN_ROAD, main_road_w)

	if alley_w >= 0.999:
		return PAINT_NORTH_ALLEY
	if alley_w > 0.001:
		return PAINT_SHOULDER_DIRT.lerp(PAINT_NORTH_ALLEY, alley_w)

	# 3. Lề đất mỏng 0.8 u hai bên các tuyến đường ngoài rào
	var shoulder_w := 0.0

	# Lề đường phía Nam (chỉ bật lề Bắc ngoài phạm vi trường về phía Tây x < FENCE_SW.x - 0.25; giữ lề Nam ngoài cùng)
	if z >= 35.9 and z < 36.6 and x < FENCE_SW.x - 0.25:
		shoulder_w = maxf(shoulder_w, clampf((z - 35.9) / 0.35, 0.0, 1.0))
	elif z > 44.5 and z <= 45.55:
		shoulder_w = maxf(shoulder_w, clampf((45.55 - z) / 0.45, 0.0, 1.0))

	# Lề đường chéo Y Wang phía Đông Bắc & Đông (dừng lề trong ở z <= 35.9 để 0% đất đỏ chèn vào cua giao lộ Đông-Nam)
	if z >= -46.0 and z <= 36.6:
		var dx_sh := x - _east_fence_ref_x(z)
		if z <= 35.9 and dx_sh >= 0.0 and dx_sh < 0.8:
			shoulder_w = maxf(shoulder_w, clampf(dx_sh / 0.35, 0.0, 1.0))
		elif dx_sh > 11.5 and dx_sh <= 12.55:
			shoulder_w = maxf(shoulder_w, clampf((12.55 - dx_sh) / 0.45, 0.0, 1.0))

	# Lề mỏng hẻm phía Bắc
	if z >= -41.95 and z <= -36.1 and x >= -84.95 and x <= 64.0:
		var ws_nz := clampf((z + 41.95) / 0.45, 0.0, 1.0)
		var ws_nx := clampf((x + 84.95) / 0.45, 0.0, 1.0)
		shoulder_w = maxf(shoulder_w, minf(ws_nz, ws_nx))

	if shoulder_w >= 0.999:
		return PAINT_SHOULDER_DIRT
	if shoulder_w > 0.001:
		return PAINT_OUTER_GRASS.lerp(PAINT_SHOULDER_DIRT, shoulder_w)

	# 4. Phần còn lại ngoài rào: cỏ tự nhiên dịu vùng cao nguyên
	return PAINT_OUTER_GRASS


func terrain_params() -> Dictionary:
	return {
		# 5-tone hue-shifted ramp: cỏ xanh cao nguyên êm mượt đồng bộ co_bon_cay (#264e32..#72ab52)
		"g0": Color.html("#214334"),
		"g1": Color.html("#2c5939"),
		"g2": Color.html("#3e733c"),
		"g3": Color.html("#578e43"),
		"g4": Color.html("#77a650"),
		# 4-tone hue-shifted ramp: đất đỏ bazan Tây Nguyên ấm sạch tự nhiên cho lề đường 0.8 u
		"d0": Color.html("#462a26"),
		"d1": Color.html("#6b4134"),
		"d2": Color.html("#8e5b45"),
		"d3": Color.html("#af795b"),
		# 4-tone hue-shifted ramp: mặt đường nhựa xám đá sạch HD-2D tương phản rõ với vỉa hè gạch đỏ Nam
		# Khớp tuyệt đối 8-bit sRGB gl_compatibility: a0 = s0 * (0.46, 0.48, 0.52) == s2 (#4a505c)
		"s0": Color.html("#a1a7b1"),
		"s1": Color.html("#424854"),
		"s2": Color.html("#4a505c"),
		"s3": Color.html("#545a67"),
		"mud": Color.html("#47342a"),
	}


func _is_inside_fence(x: float, z: float) -> bool:
	if x < FENCE_NW.x or z < FENCE_NW.y or z > FENCE_SW.y:
		return false
	if z <= FENCE_E_BEND.y:
		var x_ne := FENCE_NE.x + (z - FENCE_NE.y) * ((FENCE_E_BEND.x - FENCE_NE.x) / (FENCE_E_BEND.y - FENCE_NE.y))
		return x <= x_ne
	var x_se := FENCE_E_BEND.x + (z - FENCE_E_BEND.y) * ((FENCE_SE.x - FENCE_E_BEND.x) / (FENCE_SE.y - FENCE_E_BEND.y))
	return x <= x_se


func _east_fence_ref_x(z: float) -> float:
	if z <= FENCE_E_BEND.y:
		return FENCE_NE.x + (z - FENCE_NE.y) * ((FENCE_E_BEND.x - FENCE_NE.x) / (FENCE_E_BEND.y - FENCE_NE.y))
	if z <= FENCE_SE.y:
		return FENCE_E_BEND.x + (z - FENCE_E_BEND.y) * ((FENCE_SE.x - FENCE_E_BEND.x) / (FENCE_SE.y - FENCE_E_BEND.y))
	return FENCE_SE.x


func _is_inside_planter(x: float, z: float) -> bool:
	# Giữ cỏ xanh mướt bên dưới lòng 9 bồn cây G1..G9 (đồng bộ khung_bon_cay.gd)
	if x >= 2.6 and x <= 6.2 and z >= -23.5 and z <= 3.3:
		return true # G1
	if x >= 2.6 and x <= 16.3 and z >= 5.7 and z <= 10.0:
		return true # G2
	if x >= 49.7 and x <= 63.0 and z >= 5.7 and z <= 10.0:
		return true # G3
	if SideBeds.side_bed_mask(x, z, _side_bed_bounds):
		return true # G4/G7 registered edges
	if x >= 24.0 and x <= 42.2 and z >= 13.9 and z <= 21.2:
		var dx := x - 33.45
		var dz := z - 17.5
		if dx * dx + dz * dz > 3.6 * 3.6:
			return true # G5 & G6
	if x >= 1.3 and x <= 20.15 and z >= 30.4 and z <= 35.55:
		return true # G8
	if x >= 38.45 and x <= 62.50 and z >= 30.4 and z <= 35.55:
		return true # G9
	return false


func _is_inside_foundation_or_paved(x: float, z: float) -> bool:
	if _is_inside_planter(x, z):
		return false
	# Vườn Tây-Bắc (NW garden plot): giữ cỏ, không sơn PAINT_FOUNDATION_PAD
	if x >= -8.20 and x <= 3.50 and z >= -29.15 and z <= -23.40:
		return false
	# 1. Tòa chữ U ngược 3 lầu + Sân gạch đỏ lòng U (X=[+7.5..+59.4], Z=[-26.2..+3.3] & sân Z=[-15.2..+13.4])
	if x >= 7.5 and x <= 59.4 and z >= -25.95 and z <= 3.3:
		return true
	if x >= 17.8 and x <= 48.8 and z >= 3.3 and z <= 13.5:
		return true
	# 2. Tòa thẳng bên trái 3 lầu + đệm dưới thềm thoát nước Tây (X=[-16.83..-6.4], Z=[-26.4..+3.3])
	if x >= -16.35 and x <= -6.4 and z >= -26.15 and z <= 3.15:
		return true
	# 3. Nhà xe mái che Bắc, Xiên Đông-Bắc & Đông + Hẻm Đông (thu mép vào trong >= 0.40..0.60 u trên lưới 0.5 u -> 0.00% đốm đất & tối cỏ ở khe V)
	# Dãy 1 (Bắc): nền thực X[-7.77..59.67] × Z[-33.65..-29.15]
	if x >= -7.35 and x <= 59.25 and z >= -33.25 and z <= -29.55:
		return true
	# Dãy 2 (Xiên Đông-Bắc): tâm (62.55, -30.07) -> (67.07, -21.32), pad_in=0.13, half_w=2.25 (thu s >= 0.60 u chống chéo 0.674 u, w >= 0.45 u)
	if x >= 60.5 and x <= 69.2 and z >= -31.2 and z <= -20.2:
		var d2_rel := Vector2(x, z) - SHED2_P0
		var d2_s := d2_rel.dot(SHED2_DIR)
		var d2_t := d2_rel.dot(SHED2_NOUT)
		if d2_s >= 0.73 and d2_s <= SHED2_LEN - 0.73 and absf(d2_t) <= 1.80:
			return true
	# Dãy 3 (Đông) X[64.65..70.05]×Z[-19.49..1.80] & Hẻm Đông [59.4..62.2]×[-26.2..-19.49], [59.4..64.65]×[-19.49..3.30]
	if x >= 59.4 and x <= 61.80 and z >= -25.80 and z <= -19.49:
		return true
	if x >= 59.4 and x <= 69.65 and z >= -19.05 and z <= 3.30:
		return true
	# 4. Sân thể dục (X=[-72.4..-46.4], Z=[-19.6..+14.7])
	if x >= -72.15 and x <= -46.65 and z >= -19.35 and z <= 14.45:
		return true
	# 5. Mạng trục đường xi măng chính, đại lộ Nam vát góc Đông-Nam & các cổng (thu mép giáp cỏ chống lem trên lưới 0.5 u)
	if x >= -6.6 and x <= 7.5 and z >= -28.95 and z <= 22.5:
		return true
	if x >= 1.8 and x <= 63.6 and z >= 3.3 and z <= 22.5:
		return true
	if x >= 63.6 and x <= 68.85 and z >= 1.8 and z <= 22.0:
		return true
	if z >= 22.25 and z <= 29.45:
		if x >= -61.75 and x <= lerpf(69.3, 62.5, (z - 22.0) / 7.7) - 0.42:
			return true
	if x >= -61.75 and x <= -54.25 and z >= 14.45 and z <= 22.5:
		return true
	if x >= -33.00 and x <= 62.30 and z >= 29.45 and z <= 35.90:
		return true
	if x >= 80.65 and x <= 82.7 and z >= 17.25 and z <= 21.25:
		return true
	return false
