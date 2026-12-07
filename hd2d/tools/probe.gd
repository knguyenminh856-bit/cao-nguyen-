extends SceneTree
## Prints baked (or recipe) ground height and paint at world points.
## Usage: godot --headless --path . --script res://hd2d/tools/probe.gd -- --recipe=res://maps/<name>_recipe.gd -12,0.15 7,-8

const Ground := preload("res://hd2d/core/ground.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var recipe_path := ""
	var data_path := Ground.DATA_PATH
	var pts: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--recipe="):
			recipe_path = a.substr(9)
			data_path = ""
		elif a.begins_with("--data="):
			data_path = a.substr(7)
		else:
			pts.append(a)
	if recipe_path == "" and data_path == "":
		push_error("probe usage: --recipe=res://maps/<name>_recipe.gd [--data=res://maps/<name>.res] x,z ...")
		quit(1)
		return
	var mesh := Ground.load_or_build(data_path, recipe_path)
	for a in pts:
		var xz := a.split(",")
		if xz.size() != 2:
			push_error("probe: expected x,z but got " + a)
			continue
		var x := xz[0].to_float()
		var z := xz[1].to_float()
		var m := Ground.mask(mesh, x, z)
		print("PROBE %s %s h=%.3f dirt=%.2f cobble=%.2f flowers=%.2f" % [xz[0], xz[1], Ground.height(mesh, x, z), m.r - m.g, m.g, m.a])
	quit()
