extends SceneTree
## Bakes a terrain recipe .gd into a compressed Web-compatible ArrayMesh (.res).
## Usage: godot --headless --path . --script res://hd2d/tools/bake_terrain.gd -- --recipe=res://maps/<name>_recipe.gd --out=res://maps/<name>.res

const Ground := preload("res://hd2d/core/ground.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var recipe_path := ""
	var out_path := Ground.DATA_PATH
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--recipe="):
			recipe_path = a.substr(9)
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	if recipe_path == "" or out_path == "":
		push_error("BAKE usage: --recipe=res://maps/<name>_recipe.gd --out=res://maps/<name>.res")
		quit(1)
		return
	var mesh := Ground.build_from_recipe(recipe_path)
	if mesh == null:
		push_error("BAKE failed: could not build " + recipe_path)
		quit(1)
		return
	var dir := ProjectSettings.globalize_path(out_path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(dir)
	var err := ResourceSaver.save(mesh, out_path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("BAKE failed saving %s (err=%d)" % [out_path, err])
		quit(1)
		return
	print("BAKE ok regions=1 verts=%d out=%s" % [mesh.surface_get_array_len(0), out_path])
	quit()
