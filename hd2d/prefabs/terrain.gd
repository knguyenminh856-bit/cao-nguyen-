@tool
extends Node3D
## Pure-GDScript HD-2D terrain node (group "hd2d_terrain"): loads baked ArrayMesh (.res), builds on the fly
## from a recipe .gd path, or builds directly from a live recipe instance for Web Inspector.

const Ground := preload("res://hd2d/core/ground.gd")
const SHADER := preload("res://hd2d/shaders/terrain.gdshader")
const TERRAIN_PARAM_KEYS := ["g0", "g1", "g2", "g3", "g4", "d0", "d1", "d2", "d3", "s0", "s1", "s2", "s3", "mud"]

@export_file("*.gd") var recipe_path := "":
	set(v):
		recipe_path = v
		if v != "":
			_live_recipe = null
		if is_inside_tree():
			_rebuild_from_recipe()
@export var data_path := "":
	set(v):
		data_path = v
		if v != "":
			_live_recipe = null
		if is_inside_tree():
			_load_mesh()
@export var wet_min_z := -7.0:
	set(v):
		wet_min_z = v
		if _mat:
			_mat.set_shader_parameter("wet_min_z", wet_min_z)
@export_tool_button("Rebake Recipe", "Reload") var rebake_now: Callable = _rebuild_from_recipe

var ground_mesh: ArrayMesh
var _live_recipe: Object = null
var _active_params: Dictionary = {}
var _applied_param_keys: Array[String] = []
var _mi: MeshInstance3D
var _mat: ShaderMaterial


func _init() -> void:
	add_to_group("hd2d_terrain")


func _ready() -> void:
	ensure_loaded()


func ensure_loaded() -> void:
	if ground_mesh == null:
		_load_mesh()


func set_live_recipe(recipe_obj: Object) -> void:
	_live_recipe = recipe_obj
	ground_mesh = Ground.build_from_recipe_instance(_live_recipe) if _live_recipe != null else null
	_sync_active_params(_live_recipe)
	_attach()


func _load_mesh() -> void:
	if _live_recipe != null:
		ground_mesh = Ground.build_from_recipe_instance(_live_recipe)
	elif data_path == "" and recipe_path == "":
		ground_mesh = null
		_active_params = {}
		if _mi:
			_mi.mesh = null
		return
	else:
		ground_mesh = Ground.load_or_build(data_path, recipe_path)
	_sync_active_params(_live_recipe)
	_attach()


func _rebuild_from_recipe() -> void:
	if not is_inside_tree():
		return
	if _live_recipe != null:
		ground_mesh = Ground.build_from_recipe_instance(_live_recipe)
	elif recipe_path == "":
		if data_path == "":
			ground_mesh = null
			_active_params = {}
			if _mi:
				_mi.mesh = null
		return
	else:
		ground_mesh = Ground.build_from_recipe(recipe_path)
	_sync_active_params(_live_recipe)
	_attach()


func _sync_active_params(recipe_obj: Object) -> void:
	_active_params = {}
	if recipe_obj != null:
		var inst: Object = (recipe_obj as Script).new() if recipe_obj is Script else recipe_obj
		if inst != null and inst.has_method("terrain_params"):
			var tp: Variant = inst.call("terrain_params")
			if tp is Dictionary:
				_active_params = (tp as Dictionary).duplicate()
				return
	if ground_mesh != null and ground_mesh.has_meta("terrain_params"):
		var mp: Variant = ground_mesh.get_meta("terrain_params")
		if mp is Dictionary:
			_active_params = (mp as Dictionary).duplicate()


func _attach() -> void:
	if ground_mesh == null:
		if _mi:
			_mi.mesh = null
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
	_mat.set_shader_parameter("wet_min_z", wet_min_z)
	for old_k in _applied_param_keys:
		if not _active_params.has(old_k):
			_mat.set_shader_parameter(old_k, null)
	_applied_param_keys.clear()
	for k in TERRAIN_PARAM_KEYS:
		if _active_params.has(k):
			_mat.set_shader_parameter(k, _active_params[k])
			_applied_param_keys.append(k)
	for k in _active_params:
		var ks := String(k)
		if ks != "wet_min_z" and not (ks in TERRAIN_PARAM_KEYS):
			_mat.set_shader_parameter(ks, _active_params[k])
			_applied_param_keys.append(ks)
	if _mi == null:
		_mi = MeshInstance3D.new()
		_mi.name = "_ground_mesh"
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(_mi)
	_mi.mesh = ground_mesh
	_mi.material_override = _mat
