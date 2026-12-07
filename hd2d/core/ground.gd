@tool
extends RefCounted
## Web-compatible ground system (replaces C++ Terrain3D for GL Compatibility / HTML5 export):
## builds an indexed ArrayMesh + height/paint grids from a recipe instance or script path, and answers
## bilinear height/mask queries on group "hd2d_terrain" (same channels as terrain.gdshader).

const SPACING := 0.5
const DATA_PATH := ""


static func build_from_recipe_instance(recipe: Object) -> ArrayMesh:
	if recipe == null:
		return null
	if recipe is Script:
		recipe = (recipe as Script).new()
	var bounds: Rect2 = recipe.BOUNDS
	var nx := int(round(bounds.size.x / SPACING)) + 1
	var nz := int(round(bounds.size.y / SPACING)) + 1
	var total := nx * nz
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var heights := PackedFloat32Array()
	verts.resize(total)
	norms.resize(total)
	cols.resize(total)
	heights.resize(total)
	for iz in nz:
		var z := bounds.position.y + iz * SPACING
		var row := iz * nx
		for ix in nx:
			var x := bounds.position.x + ix * SPACING
			var h: float = recipe.height(x, z)
			var p: Vector3 = recipe.paint(x, z)
			var cob := clampf(p.y, 0.0, 1.0)
			var dirt := clampf(maxf(p.x - cob, 0.0), 0.0, 1.0 - cob)
			var flw := clampf(p.z, 0.0, 1.0)
			var idx := row + ix
			heights[idx] = h
			verts[idx] = Vector3(x, h, z)
			cols[idx] = Color(dirt + cob, cob, 0.0, flw)
	for iz in nz:
		var row := iz * nx
		var zd := maxi(iz - 1, 0) * nx
		var zu := mini(iz + 1, nz - 1) * nx
		for ix in nx:
			var hl := heights[row + maxi(ix - 1, 0)]
			var hr := heights[row + mini(ix + 1, nx - 1)]
			var hd := heights[zd + ix]
			var hu := heights[zu + ix]
			norms[row + ix] = Vector3(hl - hr, 2.0 * SPACING, hd - hu).normalized()
	var indices := PackedInt32Array()
	indices.resize((nx - 1) * (nz - 1) * 6)
	var k := 0
	for iz in nz - 1:
		var r0 := iz * nx
		var r1 := (iz + 1) * nx
		for ix in nx - 1:
			var i00 := r0 + ix
			var i10 := i00 + 1
			var i01 := r1 + ix
			var i11 := i01 + 1
			indices[k] = i00
			indices[k + 1] = i10
			indices[k + 2] = i11
			indices[k + 3] = i00
			indices[k + 4] = i11
			indices[k + 5] = i01
			k += 6
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.set_meta("bounds", bounds)
	mesh.set_meta("spacing", SPACING)
	mesh.set_meta("nx", nx)
	mesh.set_meta("nz", nz)
	mesh.set_meta("heights", heights)
	mesh.set_meta("masks", cols)
	if recipe.has_method("terrain_params"):
		var tp: Variant = recipe.call("terrain_params")
		if tp is Dictionary and not (tp as Dictionary).is_empty():
			mesh.set_meta("terrain_params", (tp as Dictionary).duplicate())
	return mesh


static func build_from_recipe(recipe_path: String = "") -> ArrayMesh:
	if recipe_path == "":
		return null
	var script_res: Script = null
	if ResourceLoader.has_cached(recipe_path) or ResourceLoader.exists(recipe_path):
		script_res = load(recipe_path) as Script
	if script_res == null:
		var abs_path := ProjectSettings.globalize_path(recipe_path)
		if FileAccess.file_exists(abs_path):
			var gd := GDScript.new()
			gd.source_code = FileAccess.get_file_as_string(abs_path)
			if gd.reload() == OK:
				script_res = gd
	if script_res == null:
		push_error("Ground: missing recipe " + recipe_path)
		return null
	var recipe = script_res.new()
	return build_from_recipe_instance(recipe)


static func load_or_build(data_path: String = DATA_PATH, recipe_path: String = "") -> ArrayMesh:
	if data_path != "" and (ResourceLoader.has_cached(data_path) or ResourceLoader.exists(data_path)):
		var m := load(data_path) as ArrayMesh
		if m and m.has_meta("heights"):
			return m
	if recipe_path == "":
		return null
	return build_from_recipe(recipe_path)


static func _mesh_of(t: Variant) -> ArrayMesh:
	if t == null:
		return null
	if t is ArrayMesh:
		return t
	if t is Object and t.get("ground_mesh") is ArrayMesh:
		return t.get("ground_mesh")
	return null


static func find(n: Node) -> Node:
	if not n.is_inside_tree():
		return null
	var t := n.get_tree().get_first_node_in_group("hd2d_terrain")
	if t == null:
		return null
	if t.has_method("ensure_loaded"):
		t.call("ensure_loaded")
	return t if _mesh_of(t) != null else null


static func height(t: Variant, x: float, z: float) -> float:
	var m := _mesh_of(t)
	if m == null:
		return 0.0
	var bounds: Rect2 = m.get_meta("bounds")
	var sp: float = m.get_meta("spacing")
	var nx: int = m.get_meta("nx")
	var nz: int = m.get_meta("nz")
	var heights: PackedFloat32Array = m.get_meta("heights")
	var fx := clampf((x - bounds.position.x) / sp, 0.0, float(nx - 1) - 1e-5)
	var fz := clampf((z - bounds.position.y) / sp, 0.0, float(nz - 1) - 1e-5)
	var ix := mini(int(floorf(fx)), nx - 2)
	var iz := mini(int(floorf(fz)), nz - 2)
	var tx := fx - ix
	var tz := fz - iz
	var r0 := iz * nx + ix
	var r1 := r0 + nx
	var h00 := heights[r0]
	var h10 := heights[r0 + 1]
	var h01 := heights[r1]
	var h11 := heights[r1 + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


## r path (dirt + cobbles), g cobbles, a flowers.
static func mask(t: Variant, x: float, z: float) -> Color:
	var m := _mesh_of(t)
	if m == null:
		return Color(0, 0, 0, 0)
	var bounds: Rect2 = m.get_meta("bounds")
	var sp: float = m.get_meta("spacing")
	var nx: int = m.get_meta("nx")
	var nz: int = m.get_meta("nz")
	var masks: PackedColorArray = m.get_meta("masks")
	var fx := clampf((x - bounds.position.x) / sp, 0.0, float(nx - 1) - 1e-5)
	var fz := clampf((z - bounds.position.y) / sp, 0.0, float(nz - 1) - 1e-5)
	var ix := mini(int(floorf(fx)), nx - 2)
	var iz := mini(int(floorf(fz)), nz - 2)
	var tx := fx - ix
	var tz := fz - iz
	var r0 := iz * nx + ix
	var r1 := r0 + nx
	var m0 := masks[r0].lerp(masks[r0 + 1], tx)
	var m1 := masks[r1].lerp(masks[r1 + 1], tx)
	return m0.lerp(m1, tz)


static func water_y(n: Node) -> float:
	if not n.is_inside_tree():
		return -1e6
	var w := n.get_tree().get_first_node_in_group("hd2d_water") as Node3D
	return w.global_position.y if w else -1e6
