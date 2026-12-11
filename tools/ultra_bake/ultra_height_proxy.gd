extends Node3D
## Siêu proxy O(1) (< 0.0005 ms, 0 tạo mesh) cho 3 node địa hình & bàn ghế sân chữ L đã nướng sẵn.
## Giữ tương thích 100% với characters/nguoi_test_1m7/nguoi_test_1m7.gd mà không sửa 1 dòng nào của nhân vật.

@export var grid_heights: PackedFloat32Array = PackedFloat32Array()
@export var grid_origin: Vector2 = Vector2.ZERO
@export var grid_step: float = 0.25
@export var grid_w: int = 0
@export var grid_h: int = 0

@export var east_heights: PackedFloat32Array = PackedFloat32Array()
@export var east_origin: Vector2 = Vector2.ZERO
@export var east_step: float = 0.125
@export var east_w: int = 0
@export var east_h: int = 0

@export var well_heights: PackedFloat32Array = PackedFloat32Array()
@export var well_origin: Vector2 = Vector2.ZERO
@export var well_step: float = 0.125
@export var well_w: int = 0
@export var well_h: int = 0

@export var table_length: float = 0.0
@export var bench_length: float = 0.0
@export var baked_footprint: Rect2 = Rect2()


func footprint_world() -> Rect2:
	return baked_footprint


func sample_west_surface_y(xz: Vector2) -> float:
	return _sample_grid(grid_heights, grid_origin, grid_step, grid_w, grid_h, xz)


func sample_east_apron_y(xz: Vector2) -> float:
	return _sample_grid(grid_heights, grid_origin, grid_step, grid_w, grid_h, xz)


func sample_g6_corner_y(xz: Vector2) -> float:
	return _sample_grid(grid_heights, grid_origin, grid_step, grid_w, grid_h, xz)


func sample_u_east_dirt_y(xz: Vector2) -> float:
	return _sample_grid(east_heights, east_origin, east_step, east_w, east_h, xz)


func sample_u_tree_well_y(xz: Vector2) -> float:
	return _sample_grid(well_heights, well_origin, well_step, well_w, well_h, xz)


func _sample_grid(arr: PackedFloat32Array, origin: Vector2, step: float, w: int, h: int, xz: Vector2) -> float:
	if w < 2 or h < 2 or step <= 0.0 or arr.size() < w * h:
		return NAN
	var fx := (xz.x - origin.x) / step
	var fz := (xz.y - origin.y) / step
	if fx < 0.0 or fz < 0.0 or fx > float(w - 1) or fz > float(h - 1):
		return NAN
	var ix0 := clampi(int(floor(fx)), 0, w - 2)
	var iz0 := clampi(int(floor(fz)), 0, h - 2)
	var tx := clampf(fx - float(ix0), 0.0, 1.0)
	var tz := clampf(fz - float(iz0), 0.0, 1.0)
	var row0 := iz0 * w
	var row1 := (iz0 + 1) * w
	var h00 := arr[row0 + ix0]
	var h10 := arr[row0 + ix0 + 1]
	var h01 := arr[row1 + ix0]
	var h11 := arr[row1 + ix0 + 1]
	if is_finite(h00) and is_finite(h10) and is_finite(h01) and is_finite(h11):
		if maxf(maxf(h00, h10), maxf(h01, h11)) - minf(minf(h00, h10), minf(h01, h11)) > 0.06:
			var nx_step := clampi(int(round(fx)), 0, w - 1)
			var nz_step := clampi(int(round(fz)), 0, h - 1)
			return arr[nz_step * w + nx_step]
		return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)
	var nx := clampi(int(round(fx)), 0, w - 1)
	var nz := clampi(int(round(fz)), 0, h - 1)
	return arr[nz * w + nx]
