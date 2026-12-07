extends Node3D
## Live Stage Runtime controller for Cao Nguyen Web Inspector (Zero-Repack WebGL2).
## Polls commands from window.__cnPopCmd(), loads live resources directly into memory without .pck,
## mounts isolated models/textures/animations/characters/layers/maps onto MountRoot, auto-frames AABB,
## introspects @export properties, and streams events back via window.__cnPushEvent().

const LiveTscn := preload("res://inspector/stage/live_tscn.gd")
const Kit := preload("res://hd2d/core/kit.gd")
const Builder := preload("res://hd2d/core/builder.gd")
const SPRITE_ACTOR_SCENE := preload("res://hd2d/prefabs/sprite_actor.tscn")
const TERRAIN_SCENE := preload("res://hd2d/prefabs/terrain.tscn")
const TEXEL := 32.0

var reference_grid: MeshInstance3D
var scale_dummy: Node3D
var mount_root: Node3D

var _rig: Node3D = null
var _is_ready := false
var _is_web := false
var _load_token := 0

# Live caches (kept alive across loads or updated as files change on disk)
var _live_cache: Dictionary = {}
var _live_images: Dictionary = {}
var _live_json: Dictionary = {}
var _live_texts: Dictionary = {}
var _live_tscn_texts: Dictionary = {}

# Stage & environment state
var _current_entry := ""
var _current_category := ""
var _current_preset := "golden"
var _studio_mode := false
var _grid_pref := true
var _scale_ref_enabled := false
var _sky_overridden := false

var _base_focus := Vector3(0.0, 0.9, 0.0)
var _base_distance := 12.0

# Inspected target & animation state
var _inspect_target: Node = null
var _anim_actor: Node = null
var _anim_player: AnimationPlayer = null
var _actor_was_controllable := false
var _anim_loop := true
var _anim_clips: Dictionary = {}
var _current_anim_name := "default"
var _active_clip_start := 0
var _active_clip_count := 0
var _clip_accum := 0.0
var _ap_fps := 30.0
var _ap_total_frames := 1
var _last_emitted_frame := -1

# Event hook for automated headless self-testing
var _event_log: Array = []
var _test_event_cb: Callable = Callable()


class _WaterPreviewNode extends Node3D:
	var material: ShaderMaterial
	var size := Vector2(10.0, 10.0)


func _ready() -> void:
	_is_web = OS.has_feature("web")
	_build_reference_grid()
	_build_scale_dummy()
	mount_root = Node3D.new()
	mount_root.name = "MountRoot"
	add_child(mount_root)
	_finish_ready.call_deferred()


func _finish_ready() -> void:
	_rig = get_parent() as Node3D
	if _rig != null:
		_rig.set("hud_on", false)
		var hud_lbl = _rig.get("hud")
		if hud_lbl is CanvasItem:
			(hud_lbl as CanvasItem).visible = false
		_set_rig_frame(Vector3(0.0, 0.9, 0.0), 12.0, true)
	_is_ready = true
	_push_event({
		"type": "ready",
		"engine": "Godot 4.7.2 gl_compatibility"
	})


func _process(delta: float) -> void:
	if _rig != null:
		_rig.set("hud_on", false)
		var hud_lbl = _rig.get("hud")
		if hud_lbl is CanvasItem and (hud_lbl as CanvasItem).visible:
			(hud_lbl as CanvasItem).visible = false
		# Exit studio override if user pressed 1/2/R keyboard shortcuts directly on canvas
		if _studio_mode and (float(_rig.get("night_target")) > 0.01 or float(_rig.get("rain_target")) > 0.01):
			_exit_studio_mode()

	if _is_ready and _is_web:
		for _i in 8:
			var raw = JavaScriptBridge.eval("window.__cnPopCmd()", true)
			if not (raw is String) or String(raw) == "":
				break
			var parsed = JSON.parse_string(String(raw))
			if parsed is Dictionary:
				execute_command(parsed)
			else:
				_push_error("", "Invalid command JSON: " + String(raw))

	_apply_closeup_camera_assist()
	_tick_animation(delta)


func _push_event(ev_dict: Dictionary) -> void:
	if not ev_dict.has("event") and ev_dict.has("type"):
		ev_dict["event"] = ev_dict["type"]
	_event_log.append(ev_dict)
	if _event_log.size() > 64:
		_event_log.pop_front()
	if _test_event_cb.is_valid():
		_test_event_cb.call(ev_dict)
	if _is_web:
		var js_arg := JSON.stringify(JSON.stringify(ev_dict))
		JavaScriptBridge.eval("window.__cnPushEvent(" + js_arg + ")", true)


func _push_error(res_path: String, message: String) -> void:
	push_warning("[StageLoader] " + message)
	_push_event({
		"type": "error",
		"entry": _current_entry,
		"res_path": res_path,
		"message": message
	})


# =============================================================================
# Public Command Dispatcher
# =============================================================================

func execute_command(cmd: Dictionary) -> void:
	var op := String(cmd.get("op", ""))
	match op:
		"load_bundle":
			_cmd_load_bundle(cmd)
		"clear_stage":
			_cmd_clear_stage()
		"set_env":
			_cmd_set_env(cmd)
		"set_helpers":
			_cmd_set_helpers(cmd)
		"set_camera":
			_cmd_set_camera(cmd)
		"set_cutaway":
			_cmd_set_cutaway(cmd)
		"set_anim":
			_cmd_set_anim(cmd)
		"set_export":
			_cmd_set_export(cmd)
		"set_layers":
			_cmd_set_layers(cmd)
		"ping":
			_push_event({"type": "pong", "entry": _current_entry})
		_:
			_push_error("", "Unknown command op: '%s'" % op)


# =============================================================================
# Reference Grid (1 unit = 32 texels) & Scale Dummy (2.0 u = 64 px)
# =============================================================================

func _build_reference_grid() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var half := 20
	var y_minor := 0.003
	var y_major := 0.005
	var y_axis := 0.008

	var col_minor := Color(0.55, 0.62, 0.72, 0.22)
	var col_major := Color(0.76, 0.82, 0.92, 0.44)
	var col_x_pos := Color(0.96, 0.40, 0.42, 0.88)
	var col_x_neg := Color(0.85, 0.40, 0.42, 0.30)
	var col_z_pos := Color(0.36, 0.66, 0.98, 0.92)
	var col_z_neg := Color(0.36, 0.66, 0.98, 0.30)
	var col_unit := Color(0.98, 0.86, 0.48, 0.55)

	for i in range(-half, half + 1):
		var f := float(i)
		if i == 0:
			# -X and +X axis
			_add_line(st, Vector3(-half, y_axis, 0.0), Vector3(0.0, y_axis, 0.0), col_x_neg)
			_add_line(st, Vector3(0.0, y_axis, 0.0), Vector3(half, y_axis, 0.0), col_x_pos)
			# -Z and +Z axis (+Z = front direction)
			_add_line(st, Vector3(0.0, y_axis, -half), Vector3(0.0, y_axis, 0.0), col_z_neg)
			_add_line(st, Vector3(0.0, y_axis, 0.0), Vector3(0.0, y_axis, half), col_z_pos)
			continue
		var is_maj := (i % 5) == 0
		var c := col_major if is_maj else col_minor
		var y := y_major if is_maj else y_minor
		_add_line(st, Vector3(f, y, -half), Vector3(f, y, half), c)
		_add_line(st, Vector3(-half, y, f), Vector3(half, y, f), c)

	# +Z front direction arrowhead at z = +1.35 u
	_add_line(st, Vector3(0.0, y_axis + 0.002, 1.45), Vector3(-0.18, y_axis + 0.002, 1.18), col_z_pos)
	_add_line(st, Vector3(0.0, y_axis + 0.002, 1.45), Vector3(0.18, y_axis + 0.002, 1.18), col_z_pos)

	# +X right direction arrowhead at x = +1.35 u
	_add_line(st, Vector3(1.45, y_axis + 0.002, 0.0), Vector3(1.18, y_axis + 0.002, -0.18), col_x_pos)
	_add_line(st, Vector3(1.45, y_axis + 0.002, 0.0), Vector3(1.18, y_axis + 0.002, 0.18), col_x_pos)

	# Subtle 1.0u x 1.0u (32x32 texels) center tile outline around origin
	var h05 := 0.5
	var y_u := 0.006
	_add_line(st, Vector3(-h05, y_u, -h05), Vector3(h05, y_u, -h05), col_unit)
	_add_line(st, Vector3(h05, y_u, -h05), Vector3(h05, y_u, h05), col_unit)
	_add_line(st, Vector3(h05, y_u, h05), Vector3(-h05, y_u, h05), col_unit)
	_add_line(st, Vector3(-h05, y_u, h05), Vector3(-h05, y_u, -h05), col_unit)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	reference_grid = MeshInstance3D.new()
	reference_grid.name = "ReferenceGrid"
	reference_grid.mesh = st.commit()
	reference_grid.material_override = mat
	reference_grid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	reference_grid.layers = 2
	add_child(reference_grid)


func _build_scale_dummy() -> void:
	scale_dummy = Node3D.new()
	scale_dummy.name = "ScaleDummy"
	scale_dummy.visible = false
	scale_dummy.position = Vector3(1.1, 0.0, 0.0)

	# Wireframe frame: exact 0.75 u wide x 2.0 u tall (64 px character reference)
	# with ticks at 0.45u (chair), 0.75u (table), 1.0u (32px), 1.9u (door), 2.0u (head top)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var hw := 0.375
	var hd := 0.16
	var c_frame := Color(0.42, 0.90, 1.0, 0.80)
	var c_tick := Color(1.0, 0.84, 0.45, 0.68)

	# Front & back vertical posts + top/bottom rectangles
	for z in [-hd, hd]:
		_add_line(st, Vector3(-hw, 0.0, z), Vector3(-hw, 2.0, z), c_frame)
		_add_line(st, Vector3(hw, 0.0, z), Vector3(hw, 2.0, z), c_frame)
		_add_line(st, Vector3(-hw, 0.0, z), Vector3(hw, 0.0, z), c_frame)
		_add_line(st, Vector3(-hw, 2.0, z), Vector3(hw, 2.0, z), c_frame)
	for x in [-hw, hw]:
		_add_line(st, Vector3(x, 0.0, -hd), Vector3(x, 0.0, hd), c_frame)
		_add_line(st, Vector3(x, 2.0, -hd), Vector3(x, 2.0, hd), c_frame)

	# Reference height ticks across front (+Z)
	for ty in [0.45, 0.75, 1.0, 1.9]:
		_add_line(st, Vector3(-hw, ty, hd), Vector3(hw, ty, hd), c_tick)

	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.vertex_color_use_as_albedo = true
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wire_mi := MeshInstance3D.new()
	wire_mi.name = "ScaleWire"
	wire_mi.mesh = st.commit()
	wire_mi.material_override = wmat
	wire_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire_mi.layers = 2
	scale_dummy.add_child(wire_mi)

	# Ghost silhouette blocks inside 0.75u x 2.0u envelope
	var gmat := StandardMaterial3D.new()
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.albedo_color = Color(0.42, 0.88, 1.0, 0.22)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.cull_mode = BaseMaterial3D.CULL_BACK

	var parts := [
		[Vector3(-0.11, 0.42, 0.0), Vector3(0.16, 0.84, 0.20)], # left leg
		[Vector3(0.11, 0.42, 0.0), Vector3(0.16, 0.84, 0.20)],  # right leg
		[Vector3(0.0, 1.18, 0.0), Vector3(0.42, 0.66, 0.24)],   # torso
		[Vector3(-0.29, 1.16, 0.0), Vector3(0.13, 0.58, 0.18)], # left arm
		[Vector3(0.29, 1.16, 0.0), Vector3(0.13, 0.58, 0.18)],  # right arm
		[Vector3(0.0, 1.77, 0.0), Vector3(0.38, 0.44, 0.34)],   # head (reaches 1.99u ~ 2.0u)
	]
	for idx in parts.size():
		var bm := BoxMesh.new()
		bm.size = parts[idx][1]
		var mi := MeshInstance3D.new()
		mi.name = "GhostPart_%d" % idx
		mi.mesh = bm
		mi.position = parts[idx][0]
		mi.material_override = gmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 2
		scale_dummy.add_child(mi)

	add_child(scale_dummy)


func _add_line(st: SurfaceTool, a: Vector3, b: Vector3, col: Color) -> void:
	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)


# =============================================================================
# Step A & B & C: Live Bundle Loading (Zero-Repack)
# =============================================================================

func _cmd_load_bundle(cmd: Dictionary) -> void:
	_load_token += 1
	var my_token := _load_token

	_clear_mount_internal()

	var entry := LiveTscn.norm_res_path(String(cmd.get("entry", "")))
	var category := String(cmd.get("category", "")).to_lower()
	var files: Array = cmd.get("files", []) if cmd.get("files") is Array else []
	var anim_meta: Dictionary = cmd.get("anim_meta", {}) if cmd.get("anim_meta") is Dictionary else {}

	_current_entry = entry
	_current_category = category

	if entry == "":
		_push_error("", "load_bundle missing 'entry' path")
		return

	# Categorize bundle files for deterministic dependency order:
	# 1) images -> 2) gdshaderinc -> 3) gdshader -> 4) json -> 5) tres -> 6) gd -> 7) tscn
	var f_images: Array = []
	var f_shader_incs: Array = []
	var f_shaders: Array = []
	var f_jsons: Array = []
	var f_tres: Array = []
	var f_scripts: Array = []
	var f_tscns: Array = []

	for raw_f in files:
		if not (raw_f is Dictionary):
			continue
		var fd: Dictionary = raw_f
		var rp := LiveTscn.norm_res_path(String(fd.get("res_path", "")))
		if rp == "":
			continue
		var ext := String(fd.get("ext", "")).trim_prefix(".").to_lower()
		if ext == "":
			ext = rp.get_extension().to_lower()
		var item := {
			"res_path": rp,
			"ext": ext,
			"kind": String(fd.get("kind", "")),
			"base64": String(fd.get("base64", "")),
			"text": String(fd.get("text", ""))
		}
		if item["kind"] == "text" or item["text"] != "":
			_live_texts[rp] = item["text"]

		match ext:
			"png", "webp", "jpg", "jpeg", "bmp", "svg":
				f_images.append(item)
			"gdshaderinc":
				f_shader_incs.append(item)
			"gdshader":
				f_shaders.append(item)
			"json":
				f_jsons.append(item)
			"tres":
				f_tres.append(item)
			"gd":
				f_scripts.append(item)
			"tscn":
				f_tscns.append(item)

	# A1: Images -> Image + ImageTexture + take_over_path
	for item in f_images:
		var rp: String = item["res_path"]
		var raw_bytes := Marshalls.base64_to_raw(String(item["base64"]))
		if raw_bytes.is_empty():
			_push_error(rp, "Empty base64 buffer for image: " + rp)
			continue
		var img := Image.new()
		var err := ERR_FILE_UNRECOGNIZED
		match String(item["ext"]):
			"png":
				err = img.load_png_from_buffer(raw_bytes)
			"webp":
				err = img.load_webp_from_buffer(raw_bytes)
			"jpg", "jpeg":
				err = img.load_jpg_from_buffer(raw_bytes)
			"bmp":
				err = img.load_bmp_from_buffer(raw_bytes)
			"svg":
				err = img.load_svg_from_buffer(raw_bytes)
		if err != OK or img.is_empty():
			_push_error(rp, "Failed to decode image '%s' (err=%d)" % [rp, err])
			continue
		_live_images[rp] = img
		var tex := ImageTexture.create_from_image(img)
		tex.take_over_path(rp)
		_live_cache[rp] = tex

	# A2: Shader includes & Shaders
	for item in f_shader_incs:
		var rp: String = item["res_path"]
		var inc := ShaderInclude.new()
		inc.code = String(item["text"])
		inc.take_over_path(rp)
		_live_cache[rp] = inc

	for item in f_shaders:
		var rp: String = item["res_path"]
		var sh := Shader.new()
		sh.code = _preprocess_live_shader(String(item["text"]))
		sh.take_over_path(rp)
		_live_cache[rp] = sh

	# A3: JSON metadata (.anim.json, etc.)
	for item in f_jsons:
		var rp: String = item["res_path"]
		var parsed_json = JSON.parse_string(String(item["text"]))
		if parsed_json == null:
			_push_error(rp, "Invalid JSON in: " + rp)
			continue
		_live_json[rp] = parsed_json
		_live_cache[rp] = parsed_json

	# Store .tscn texts early so scripts/scenes know what live scenes exist
	for item in f_tscns:
		_live_tscn_texts[String(item["res_path"])] = String(item["text"])

	# A4: .tres resources
	for item in f_tres:
		var rp: String = item["res_path"]
		var tres_errs: Array = []
		var res := LiveTscn.parse_tres(String(item["text"]), _live_cache, _live_images, _live_tscn_texts, tres_errs)
		for te in tres_errs:
			_push_error(rp, String(te))
		if res != null:
			res.take_over_path(rp)
			_live_cache[rp] = res

	# A5: GDScript files (sorted so base scripts compile before derived scripts)
	var sorted_scripts := _sort_scripts_by_extends(f_scripts)
	for item in sorted_scripts:
		var rp: String = item["res_path"]
		var processed_code := _rewrite_live_gd_source(String(item["text"]))
		var scr := GDScript.new()
		scr.source_code = processed_code
		var err := scr.reload()
		if err != OK:
			_push_error(rp, "GDScript compile error (code %d) in %s" % [err, rp])
			return
		scr.take_over_path(rp)
		_live_cache[rp] = scr

	# A6: Also register PackedScene wrappers for non-entry .tscn dependencies (in case a live .gd calls load("res://...tscn"))
	for item in f_tscns:
		var rp: String = item["res_path"]
		if rp != entry:
			var sub_errs: Array = []
			var proto := LiveTscn.instantiate_scene(String(item["text"]), _live_cache, _live_images, _live_tscn_texts, sub_errs)
			if proto != null:
				var ps := PackedScene.new()
				if ps.pack(proto) == OK:
					ps.take_over_path(rp)
					_live_cache[rp] = ps
				proto.free()

	# Step B: Mount entry onto MountRoot
	var mounted_main := _mount_entry(entry, category, anim_meta)
	if mounted_main == null:
		_push_error(entry, "Could not mount entry: " + entry)
		return

	# Pre-bind targets right away so any back-to-back set_anim / set_export in the same frame takes effect
	_bind_targets(mounted_main)

	# Step C: Wait 2 process frames for @tool prefabs (_rebuild.call_deferred) to build _gen meshes
	_finalize_load_after_frames(my_token, entry, category, mounted_main)


func _finalize_load_after_frames(my_token: int, entry: String, category: String, mounted_main: Node) -> void:
	if is_inside_tree():
		await get_tree().process_frame
		await get_tree().process_frame
	if my_token != _load_token or not is_instance_valid(mounted_main):
		return
	_complete_stage_post_mount(entry, category, mounted_main)


func _complete_stage_post_mount(entry: String, category: String, mounted_main: Node) -> void:
	var has_terrain := not get_tree().get_nodes_in_group("hd2d_terrain").is_empty()
	if category == "maps" or has_terrain:
		reference_grid.visible = false
	else:
		reference_grid.visible = _grid_pref

	# Bind planar water reflection if a live pond / water shader was mounted
	if _rig != null:
		var w := get_tree().get_first_node_in_group("hd2d_water") as Node3D
		_rig.set("water", w)
		RenderingServer.global_shader_parameter_set("water_level", w.global_position.y if w else -1000.0)
		if w != null:
			if _rig.get("refl_vp") == null and _rig.has_method("_reflection"):
				_rig.call("_reflection")
			elif _rig.get("refl_vp") != null and w.get("material") is ShaderMaterial:
				(w.get("material") as ShaderMaterial).set_shader_parameter("reflection_tex", (_rig.get("refl_vp") as SubViewport).get_texture())
		# Ensure main rig camera stays active even if a scene had a test Camera3D
		var main_cam := _rig.get("cam") as Camera3D
		if main_cam != null:
			main_cam.make_current()
		if _studio_mode:
			_apply_studio_lighting()
		elif _rig.has_method("_apply"):
			_rig.call("_apply")

	# Auto-Frame AABB
	var world_aabb := compute_mount_aabb()
	_auto_frame_camera(world_aabb, mounted_main, category)

	# Position ScaleDummy right next to the mounted AABB
	var dummy_x := world_aabb.end.x + maxf(0.55, world_aabb.size.x * 0.08)
	var dummy_y := maxf(0.0, world_aabb.position.y) if world_aabb.size.length_squared() > 0.001 else 0.0
	scale_dummy.position = Vector3(dummy_x, dummy_y, world_aabb.get_center().z)
	scale_dummy.visible = _scale_ref_enabled

	# Bind animation target & export introspection target
	_bind_targets(mounted_main)

	var bldgs := get_tree().get_nodes_in_group("hd2d_building")
	var max_floors := 0
	for b in bldgs:
		if b.get("floors") != null:
			max_floors = maxi(max_floors, int(b.get("floors")))

	var aabb_center := world_aabb.get_center()
	_push_event({
		"type": "loaded",
		"entry": entry,
		"category": category,
		"node_name": mounted_main.name,
		"node_class": mounted_main.get_class(),
		"aabb": {
			"position": [snappedf(world_aabb.position.x, 0.001), snappedf(world_aabb.position.y, 0.001), snappedf(world_aabb.position.z, 0.001)],
			"size": [snappedf(world_aabb.size.x, 0.001), snappedf(world_aabb.size.y, 0.001), snappedf(world_aabb.size.z, 0.001)],
			"center": [snappedf(aabb_center.x, 0.001), snappedf(aabb_center.y, 0.001), snappedf(aabb_center.z, 0.001)]
		},
		"camera": {
			"focus": [_base_focus.x, _base_focus.y, _base_focus.z],
			"distance": snappedf(_base_distance, 0.01),
			"yaw": float(_rig.get("yaw_target")) if _rig else 0.0,
			"pitch": float(_rig.get("pitch_target")) if _rig else Kit.CAM_PITCH,
			"zoom": float(_rig.get("zoom")) if _rig else 0.0,
			"cutaway_floor": int(_rig.get("cutaway_floor")) if _rig else -1,
			"cutaway_wing": String(_rig.get("cutaway_wing")) if _rig else "all",
			"has_building": not bldgs.is_empty(),
			"max_floors": max_floors
		},
		"env": {
			"preset": _current_preset,
			"grid": reference_grid.visible,
			"scale_ref": scale_dummy.visible,
			"dof": bool(_rig.get("dof_on")) if _rig else true,
			"fog": bool(_rig.get("fog_on")) if _rig else true
		},
		"exports": _collect_exports(_inspect_target),
		"anim": _build_anim_info()
	})


# =============================================================================
# Step B Helpers — Mount Entry by Extension & Category
# =============================================================================

func _mount_entry(entry: String, category: String, anim_meta: Dictionary) -> Node:
	var ext := entry.get_extension().to_lower()

	# 1. Image (.png / .webp / .jpg / .jpeg / .bmp / .svg)
	if ext in ["png", "webp", "jpg", "jpeg", "bmp", "svg"]:
		var img: Image = _live_images.get(entry, null)
		if img == null and ResourceLoader.exists(entry):
			var t := load(entry) as Texture2D
			if t != null:
				img = t.get_image()
		if img == null or img.is_empty():
			return null

		# Merge companion .anim.json metadata if present in bundle
		var merged_anim := anim_meta.duplicate()
		for jp in _live_json:
			if _live_json[jp] is Dictionary:
				var jd: Dictionary = _live_json[jp]
				var jtex := _resolve_json_tex_path(String(jp), jd)
				if jtex == entry or _live_json.size() == 1:
					for k in jd:
						if not merged_anim.has(k):
							merged_anim[k] = jd[k]

		var frames := maxi(1, int(merged_anim.get("frames", merged_anim.get("frame_count", 1))))
		var fps := float(merged_anim.get("fps", merged_anim.get("anim_fps", 8.0)))
		_anim_loop = bool(merged_anim.get("loop", true))
		_extract_clips_from_meta(merged_anim)

		var is_actor := (
			category in ["characters", "animations"]
			or entry.begins_with("res://characters/")
			or entry.begins_with("res://animations/")
			or frames > 1
		)
		if is_actor:
			var actor := SPRITE_ACTOR_SCENE.instantiate()
			actor.name = entry.get_file().get_basename()
			actor.set("snap_to_ground", false)
			actor.call("set_live_image", img, frames)
			actor.set("anim_fps", fps)
			actor.set("playing", frames > 1)
			mount_root.add_child(actor)
			return actor
		else:
			var board := _build_texture_board(entry, img)
			mount_root.add_child(board)
			return board

	# 2. Animation JSON (.anim.json / .json)
	if ext == "json":
		var jd = _live_json.get(entry, null)
		if not (jd is Dictionary):
			return null
		var meta: Dictionary = jd
		var tex_path := _resolve_json_tex_path(entry, meta)
		var img: Image = _live_images.get(tex_path, null)
		if img == null and not _live_images.is_empty():
			img = _live_images[_live_images.keys()[0]]
		if img == null and tex_path != "" and ResourceLoader.exists(tex_path):
			var tres := load(tex_path) as Texture2D
			if tres != null:
				img = tres.get_image()
		if img == null or img.is_empty():
			_push_error(entry, "Animation JSON '%s' missing sprite sheet image '%s'" % [entry, tex_path])
			return null
		var frames := maxi(1, int(meta.get("frames", meta.get("frame_count", anim_meta.get("frames", 1)))))
		var fps := float(meta.get("fps", meta.get("anim_fps", anim_meta.get("fps", 8.0))))
		_anim_loop = bool(meta.get("loop", anim_meta.get("loop", true)))
		_extract_clips_from_meta(meta)

		var actor := SPRITE_ACTOR_SCENE.instantiate()
		actor.name = entry.get_file().get_basename()
		actor.set("snap_to_ground", false)
		actor.call("set_live_image", img, frames)
		actor.set("anim_fps", fps)
		actor.set("playing", true)
		mount_root.add_child(actor)
		return actor

	# 3. GDScript (.gd)
	if ext == "gd":
		var scr: GDScript = _live_cache.get(entry, null)
		if scr == null and ResourceLoader.exists(entry):
			scr = load(entry) as GDScript
		if scr == null:
			return null

		# 3a: Terrain recipe (const BOUNDS + height method)
		var cmap := scr.get_script_constant_map()
		if cmap.has("BOUNDS") and _script_has_method(scr, "height"):
			var terrain_node := TERRAIN_SCENE.instantiate()
			terrain_node.name = entry.get_file().get_basename()
			mount_root.add_child(terrain_node)
			terrain_node.call("set_live_recipe", scr.new())
			return terrain_node

		# 3b: Node / Node3D script (e.g., gen.gd prefab or custom procedural actor)
		var base_type := scr.get_instance_base_type()
		if ClassDB.is_parent_class(base_type, "Node") or base_type == "Node":
			var inst = scr.new()
			if inst is Node:
				(inst as Node).name = entry.get_file().get_basename()
				mount_root.add_child(inst)
				return inst

		# 3c: RefCounted palette / ramp / material / procedural texture script
		var showcase := _build_material_script_showcase(entry, scr)
		mount_root.add_child(showcase)
		return showcase

	# 4. Shader (.gdshader)
	if ext == "gdshader":
		var sh: Shader = _live_cache.get(entry, null)
		if sh == null and ResourceLoader.exists(entry):
			sh = load(entry) as Shader
		if sh == null:
			return null
		var showcase := _build_shader_showcase(entry, sh)
		mount_root.add_child(showcase)
		return showcase

	# 5. Scene (.tscn)
	if ext == "tscn":
		var tscn_errs: Array = []
		var node: Node = null
		if _live_tscn_texts.has(entry):
			node = LiveTscn.instantiate_scene(_live_tscn_texts[entry], _live_cache, _live_images, _live_tscn_texts, tscn_errs)
		elif ResourceLoader.exists(entry):
			var ps := load(entry) as PackedScene
			if ps != null:
				node = ps.instantiate()
		for err_msg in tscn_errs:
			_push_error(entry, String(err_msg))
		if node == null:
			return null
		mount_root.add_child(node)
		return node

	# 6. Resource (.tres / .res)
	if ext == "tres":
		var res = _live_cache.get(entry, null)
		if res is Material:
			var holder := _build_single_material_pedestal(entry.get_file().get_basename(), res as Material)
			mount_root.add_child(holder)
			return holder
		elif res is Mesh:
			var mi := MeshInstance3D.new()
			mi.name = entry.get_file().get_basename()
			mi.mesh = res as Mesh
			mount_root.add_child(mi)
			return mi

	if ext == "res":
		for k in _live_cache:
			var cand = _live_cache[k]
			if cand is GDScript and (cand as GDScript).get_script_constant_map().has("BOUNDS") and _script_has_method(cand as GDScript, "height"):
				var terrain_node := TERRAIN_SCENE.instantiate()
				terrain_node.name = entry.get_file().get_basename()
				mount_root.add_child(terrain_node)
				terrain_node.call("set_live_recipe", (cand as GDScript).new())
				return terrain_node

	return null


func _build_texture_board(entry: String, img: Image) -> Node3D:
	var root := Node3D.new()
	root.name = entry.get_file().get_basename()

	var tex: Texture2D = _live_cache.get(entry, null)
	if tex == null:
		tex = ImageTexture.create_from_image(img)

	var w_u := maxf(float(img.get_width()) / TEXEL, 0.25)
	var h_u := maxf(float(img.get_height()) / TEXEL, 0.25)
	# If tiny palette strip (e.g. 4x1 px ramp), upscale proportionally by integer factor so texels remain crisp & inspectable
	if img.get_height() <= 8 and img.get_width() <= 16:
		var scale_int := float(maxi(1, int(floorf(32.0 / float(maxi(1, img.get_height()))))))
		w_u = (float(img.get_width()) * scale_int) / TEXEL
		h_u = (float(img.get_height()) * scale_int) / TEXEL

	var q := QuadMesh.new()
	q.size = Vector2(w_u, h_u)
	q.center_offset = Vector3(0.0, h_u * 0.5, 0.0)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.82
	mat.metallic_specular = 0.18
	if img.detect_alpha() != Image.ALPHA_NONE:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5

	var board_mi := MeshInstance3D.new()
	board_mi.name = "TextureQuad32px"
	board_mi.mesh = q
	board_mi.material_override = mat
	board_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(board_mi)
	return root


func _build_material_script_showcase(entry: String, scr: GDScript) -> Node3D:
	var root := Node3D.new()
	root.name = entry.get_file().get_basename()
	var discovered_mats: Dictionary = {}

	# Check constants first
	var cmap := scr.get_script_constant_map()
	for k in cmap:
		_collect_materials_from_variant(String(k), cmap[k], discovered_mats)

	# Instantiate & probe common factory methods
	if scr.can_instantiate():
		var inst = scr.new()
		for mname in ["materials", "get_materials", "palette", "get_palette", "ramps", "get_ramps", "build", "create_material", "material", "texture", "make_texture", "create_texture"]:
			if inst.has_method(mname) and _method_zero_required_args(inst, mname):
				var res = inst.call(mname)
				_collect_materials_from_variant(mname, res, discovered_mats)

	if discovered_mats.is_empty():
		discovered_mats["default"] = Kit.materials()["plaster"]

	var keys := discovered_mats.keys()
	var count := mini(keys.size(), 8)
	var spacing := 1.45
	var start_x := -0.5 * float(count - 1) * spacing

	for idx in count:
		var mkey := String(keys[idx])
		var mat: Material = discovered_mats[mkey]
		var slot := _build_single_material_pedestal(mkey, mat)
		slot.position = Vector3(start_x + float(idx) * spacing, 0.0, 0.0)
		root.add_child(slot)

	return root


func _collect_materials_from_variant(label: String, val: Variant, out: Dictionary) -> void:
	if val is Material:
		out[label] = val
	elif val is Texture2D:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = val
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sm.roughness = 0.8
		out[label] = sm
	elif val is Image and not (val as Image).is_empty():
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = ImageTexture.create_from_image(val as Image)
		sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sm.roughness = 0.8
		out[label] = sm
	elif val is Array:
		var arr: Array = val
		if arr.size() == 4 and (arr[0] is String or arr[0] is Color):
			var hexes: Array = []
			for c in arr:
				hexes.append("#" + (c as Color).to_html(false) if c is Color else String(c))
			out[label] = Kit._smat(0, hexes)
	elif val is Dictionary:
		var d: Dictionary = val
		for k in d:
			_collect_materials_from_variant(String(k), d[k], out)


func _build_single_material_pedestal(slot_name: String, mat: Material) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Mat_" + slot_name
	var b := Builder.new()
	b.mats["m"] = mat
	var lo := Color(0.82, 0.82, 0.86)
	# Plinth box (0.85 x 0.55 x 0.85)
	b.box("m", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.275, 0.0)), Vector3(0.85, 0.55, 0.85), lo, Color.WHITE, true)
	# 12-sided column on left-back to inspect smooth curved light wrap
	b.prism("m", Transform3D(Basis.IDENTITY, Vector3(-0.18, 0.55, -0.10)), 12, 0.20, 0.18, 0.62, lo, Color.WHITE, true)
	# Angled roof slab (bottom = true per godot-hd2d rule!) on right-front
	var roof_xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(28.0)), Vector3(0.18, 0.82, 0.12))
	b.box("m", roof_xf, Vector3(0.46, 0.09, 0.52), lo, Color.WHITE, true)
	holder.add_child(b.commit("SampleMesh", true))
	return holder


func _build_shader_showcase(entry: String, sh: Shader) -> Node3D:
	var root := Node3D.new()
	var fname := entry.get_file().to_lower()
	root.name = entry.get_file().get_basename()

	var sm := ShaderMaterial.new()
	sm.shader = sh

	var mode := sh.get_mode()
	if mode == Shader.MODE_SKY:
		if _rig != null and _rig.get("env") != null:
			var env_res: Environment = _rig.get("env")
			if env_res.sky != null:
				env_res.sky.sky_material = sm
				_sky_overridden = true
		# Add reference ground & reflective sphere so sky reflections are clear on stage
		var sph := SphereMesh.new()
		sph.radius = 0.65
		sph.height = 1.3
		var rmat := StandardMaterial3D.new()
		rmat.metallic = 0.85
		rmat.roughness = 0.12
		var mi := MeshInstance3D.new()
		mi.mesh = sph
		mi.position = Vector3(0.0, 0.7, 0.0)
		mi.material_override = rmat
		root.add_child(mi)
		return root

	if mode == Shader.MODE_CANVAS_ITEM:
		var cl := CanvasLayer.new()
		cl.layer = 1
		var cr := ColorRect.new()
		cr.set_anchors_preset(Control.PRESET_FULL_RECT)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cr.material = sm
		cl.add_child(cr)
		root.add_child(cl)
		# Place a sample prop on stage so post-process canvas shaders have 3D content behind them
		root.add_child(_build_single_material_pedestal("Preview", Kit.materials()["clay"]))
		return root

	# Spatial shaders
	if fname.contains("water") or fname.contains("pond") or fname.contains("river") or fname.contains("lake") or fname.contains("sea"):
		# Riverbed basin underneath so depth refraction & shoreline foam show up immediately
		var bed := Builder.new()
		bed.mats["stone"] = Kit.materials()["stone"]
		bed.box("stone", Transform3D(Basis.IDENTITY, Vector3(0.0, -0.35, 0.0)), Vector3(8.4, 0.25, 8.4), Color(0.7, 0.75, 0.8), Color.WHITE, false)
		bed.box("stone", Transform3D(Basis.IDENTITY, Vector3(-1.4, -0.02, -0.8)), Vector3(1.1, 0.45, 1.1), Color(0.8, 0.8, 0.85), Color.WHITE, false)
		root.add_child(bed.commit("WaterBasin", true))

		var pm := PlaneMesh.new()
		pm.size = Vector2(8.0, 8.0)
		pm.subdivide_width = 32
		pm.subdivide_depth = 32
		var wmi := MeshInstance3D.new()
		wmi.name = "WaterPlane"
		wmi.mesh = pm
		wmi.position = Vector3(0.0, 0.08, 0.0)
		wmi.material_override = sm
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(wmi)

		var wp := _WaterPreviewNode.new()
		wp.name = "WaterHook"
		wp.position = wmi.position
		wp.material = sm
		wp.size = Vector2(8.0, 8.0)
		wp.add_to_group("hd2d_water")
		root.add_child(wp)
		return root

	if fname.contains("fog") or fname.contains("mist") or fname.contains("cloud") or fname.contains("ray") or fname.contains("shaft"):
		var base := Builder.new()
		base.mats["stone"] = Kit.materials()["stone"]
		base.box("stone", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0)), Vector3(4.5, 0.2, 4.5))
		root.add_child(base.commit("ContrastBase", true))
		for idx in 3:
			var qm := QuadMesh.new()
			qm.size = Vector2(3.6, 2.0)
			qm.center_offset = Vector3(0.0, 1.0, 0.0)
			var qmi := MeshInstance3D.new()
			qmi.name = "AtmosSlice_%d" % idx
			qmi.mesh = qm
			qmi.position = Vector3(0.0, 0.2, -1.0 + float(idx) * 1.0)
			qmi.material_override = sm
			qmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(qmi)
		return root

	# Default spatial shader showcase: Box + Sphere + Subdivided Upright Quad
	_populate_default_shader_textures(sh, sm)

	var box_m := BoxMesh.new()
	box_m.size = Vector3(1.1, 1.1, 1.1)
	var bmi := MeshInstance3D.new()
	bmi.name = "ShaderBox"
	bmi.mesh = box_m
	bmi.position = Vector3(0.0, 0.55, 0.0)
	bmi.material_override = sm
	root.add_child(bmi)

	var sph_m := SphereMesh.new()
	sph_m.radius = 0.52
	sph_m.height = 1.04
	var smi := MeshInstance3D.new()
	smi.name = "ShaderSphere"
	smi.mesh = sph_m
	smi.position = Vector3(-1.35, 0.52, 0.0)
	smi.material_override = sm
	root.add_child(smi)

	var quad_m := QuadMesh.new()
	quad_m.size = Vector2(1.1, 1.4)
	quad_m.subdivide_width = 8
	quad_m.subdivide_depth = 8
	quad_m.center_offset = Vector3(0.0, 0.7, 0.0)
	var qmi := MeshInstance3D.new()
	qmi.name = "ShaderQuad"
	qmi.mesh = quad_m
	qmi.position = Vector3(1.35, 0.0, 0.0)
	qmi.material_override = sm
	root.add_child(qmi)

	return root


func _populate_default_shader_textures(sh: Shader, sm: ShaderMaterial) -> void:
	var ulist := sh.get_shader_uniform_list()
	var checker_tex: ImageTexture = null
	for u in ulist:
		if not (u is Dictionary):
			continue
		var ud: Dictionary = u
		var uname := String(ud.get("name", ""))
		var utype := int(ud.get("type", 0))
		if utype == TYPE_OBJECT and uname in ["tex", "albedo_tex", "sprite_tex"]:
			if checker_tex == null:
				var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
				for y in 32:
					for x in 32:
						var even := ((x / 4) + (y / 4)) % 2 == 0
						img.set_pixel(x, y, Color(0.92, 0.85, 0.72, 1.0) if even else Color(0.45, 0.58, 0.48, 1.0))
				checker_tex = ImageTexture.create_from_image(img)
			sm.set_shader_parameter(uname, checker_tex)


# =============================================================================
# Step C Helpers — World AABB, Auto-Frame, @export & Animation Binding
# =============================================================================

func compute_mount_aabb() -> AABB:
	var has_aabb := false
	var merged := AABB()
	var mesh_nodes: Array = []
	var fallback_particles: Array = []
	_gather_visuals(mount_root, mesh_nodes, fallback_particles)

	for mi_var in mesh_nodes:
		var mi := mi_var as MeshInstance3D
		if mi.mesh == null:
			continue
		var la := mi.mesh.get_aabb()
		if la.size.length_squared() < 1e-8:
			continue
		var wa := _transform_aabb(mi.global_transform, la)
		if not has_aabb:
			merged = wa
			has_aabb = true
		else:
			merged = merged.merge(wa)

	if not has_aabb:
		for cp_var in fallback_particles:
			var cp := cp_var as CPUParticles3D
			var ext := cp.emission_box_extents if cp.emission_shape == CPUParticles3D.EMISSION_SHAPE_BOX else Vector3(1.5, 1.5, 1.5)
			var pa := AABB(cp.global_position - ext, ext * 2.0)
			if not has_aabb:
				merged = pa
				has_aabb = true
			else:
				merged = merged.merge(pa)

	if not has_aabb:
		merged = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 2.0, 1.0))
	return merged


func _gather_visuals(n: Node, out_meshes: Array, out_particles: Array) -> void:
	if n is Node3D and not (n as Node3D).visible:
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and mi.extra_cull_margin < 1000.0 and mi.name != "Contact":
			out_meshes.append(mi)
	elif n is CPUParticles3D:
		out_particles.append(n)
	for child in n.get_children():
		_gather_visuals(child, out_meshes, out_particles)


func _transform_aabb(xf: Transform3D, aabb: AABB) -> AABB:
	var out := AABB()
	for i in 8:
		var corner := Vector3(
			aabb.position.x + (aabb.size.x if (i & 1) != 0 else 0.0),
			aabb.position.y + (aabb.size.y if (i & 2) != 0 else 0.0),
			aabb.position.z + (aabb.size.z if (i & 4) != 0 else 0.0)
		)
		var wc := xf * corner
		if i == 0:
			out = AABB(wc, Vector3.ZERO)
		else:
			out = out.expand(wc)
	return out


func _auto_frame_camera(world_aabb: AABB, mounted_main: Node, category: String) -> void:
	if _rig == null:
		return

	# Reset cutaway & tracking for fresh mount
	_rig.set("cutaway_floor", -1)
	_rig.set("cutaway_wing", "all")

	# Check if mounted map carried explicit rig focus/distance overrides
	if mounted_main != null and mounted_main.has_meta("_map_rig_props"):
		var mp: Dictionary = mounted_main.get_meta("_map_rig_props")
		var map_focus: Vector3 = mp.get("focus", world_aabb.get_center())
		var map_dist := float(mp.get("distance", 40.0))
		if mp.has("sun_golden") and mp["sun_golden"] is Vector2:
			_rig.set("sun_golden", mp["sun_golden"])
		if mp.has("moon") and mp["moon"] is Vector2:
			_rig.set("moon", mp["moon"])
		_set_rig_frame(map_focus, map_dist, true)
		var fn_map := get_tree().get_first_node_in_group("hd2d_focus") as Node3D
		if fn_map != null:
			_rig.set("_actor_start", fn_map.global_position)
			_rig.set("_actor_tracked", true)
		else:
			_rig.set("_actor_tracked", false)
		return

	var center := world_aabb.get_center()
	var sz := world_aabb.size
	var vp_size := get_viewport().get_visible_rect().size
	var aspect := clampf(vp_size.x / maxf(1.0, vp_size.y), 1.0, 3.0)

	var pitch_rad := deg_to_rad(float(_rig.get("pitch_target")))
	var diag_xz := sqrt(sz.x * sz.x + sz.z * sz.z)
	var proj_h := maxf(0.45, sz.y * cos(pitch_rad) + diag_xz * sin(pitch_rad))
	var proj_w := maxf(0.45, maxf(sz.x, diag_xz * 0.78))

	var margin := 1.38 if category != "maps" else 1.12
	var half_vert := maxf(proj_h * 0.5, (proj_w / aspect) * 0.5) * margin
	var fov_deg := float(_rig.get("fov"))
	var ideal_dist := clampf(half_vert / tan(deg_to_rad(fov_deg * 0.5)), 2.5, 130.0)

	if category == "maps":
		ideal_dist = clampf(ideal_dist, 24.0, 68.0)

	_set_rig_frame(center, ideal_dist, true)

	# Keep large buildings / meshes sharp across their depth in DOF
	var tilt_node = _rig.get("tilt")
	if tilt_node != null:
		tilt_node.set("far_start", maxf(9.0, diag_xz * 0.65))

	var fn := get_tree().get_first_node_in_group("hd2d_focus") as Node3D
	if fn != null and category == "maps":
		_rig.set("_actor_start", fn.global_position)
		_rig.set("_actor_tracked", true)
	else:
		_rig.set("_actor_tracked", false)


func _set_rig_frame(target_focus: Vector3, target_dist: float, snap_now: bool) -> void:
	_base_focus = target_focus
	_base_distance = target_dist
	if _rig == null:
		return
	_rig.set("_focus_start", target_focus)
	_rig.set("pan_offset", Vector3.ZERO)
	_rig.set("distance", target_dist)
	_rig.set("zoom", 0.0)
	if snap_now:
		_rig.set("focus", target_focus)
		_rig.set("yaw_target", 0.0)
		_rig.set("yaw_deg", 0.0)
		_rig.set("pitch_target", Kit.CAM_PITCH)
		_rig.set("pitch_deg", Kit.CAM_PITCH)


func _apply_closeup_camera_assist() -> void:
	if _rig == null:
		return
	var cam := _rig.get("cam") as Camera3D
	if cam == null:
		return
	var raw_dist := float(_rig.get("distance")) + float(_rig.get("zoom"))
	cam.near = 0.12 if raw_dist < 18.0 else 0.5
	if raw_dist < 3.0:
		var sub_dist := maxf(1.8, raw_dist)
		var y_deg := float(_rig.get("yaw_deg"))
		var p_deg := float(_rig.get("pitch_deg"))
		var cur_fwd := Basis(Vector3.UP, deg_to_rad(y_deg)) * (Basis(Vector3.RIGHT, deg_to_rad(-p_deg)) * Vector3.FORWARD)
		var right := cur_fwd.cross(Vector3.UP).normalized()
		var orbiting := bool(_rig.get("orbiting"))
		var dragging := bool(_rig.get("dragging"))
		var touches_val = _rig.get("_touches")
		var touching := (touches_val is Dictionary) and not (touches_val as Dictionary).is_empty()
		var t_val := float(_rig.get("t"))
		var drift_k := clampf(sub_dist / 28.0, 0.03, 1.0)
		var drift := (right * sin(t_val * 0.11) * 0.45 + Vector3.UP * sin(t_val * 0.17) * 0.18) * drift_k if not orbiting and not dragging and not touching else Vector3.ZERO
		var foc: Vector3 = _rig.get("focus")
		cam.position = foc - cur_fwd * sub_dist + drift
		cam.look_at(foc)
		var tilt_node = _rig.get("tilt")
		if tilt_node != null:
			tilt_node.set("focus_distance", maxf(0.8, (foc - cam.global_position).dot(-cam.global_basis.z)))


# =============================================================================
# Target Binding, @export Introspection & Animation Controls
# =============================================================================

func _bind_targets(mounted_main: Node) -> void:
	_inspect_target = mounted_main
	# If mounted_main is a wrapper without script exports and has 1 scripted child, inspect that child
	if _inspect_target != null and _inspect_target.get_script() == null and _inspect_target.get_child_count() == 1:
		var ch := _inspect_target.get_child(0)
		if ch.get_script() != null:
			_inspect_target = ch

	_anim_actor = _find_frame_actor(mounted_main)
	_anim_player = _find_anim_player(mounted_main)
	_actor_was_controllable = false
	_last_emitted_frame = -1

	if _anim_actor != null:
		_actor_was_controllable = bool(_anim_actor.get("controllable")) if _anim_actor.get("controllable") != null else false
		if not _anim_clips.is_empty() and _current_anim_name != "" and _anim_clips.has(_current_anim_name):
			_select_sprite_clip(_current_anim_name)
		else:
			_current_anim_name = "default"
			_active_clip_start = 0
			_active_clip_count = 0
		_last_emitted_frame = int(_anim_actor.get("frame"))
	elif _anim_player != null:
		var alist := _anim_player.get_animation_list()
		if alist.size() > 0:
			_current_anim_name = _anim_player.current_animation if _anim_player.current_animation != "" else String(alist[0])
			_sync_anim_player_metrics(_current_anim_name)
			if _current_category == "animations" and not _anim_player.is_playing():
				_anim_player.play(_current_anim_name)


func _find_frame_actor(n: Node) -> Node:
	if n == null:
		return null
	if n.get("frames") != null and n.get("frame") != null:
		return n
	for ch in n.get_children():
		if ch.name == "_gen":
			continue
		var found := _find_frame_actor(ch)
		if found != null:
			return found
	return null


func _find_anim_player(n: Node) -> AnimationPlayer:
	if n == null:
		return null
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for ch in n.get_children():
		var found := _find_anim_player(ch)
		if found != null:
			return found
	return null


func _collect_exports(target: Node) -> Array:
	var out: Array = []
	if target == null or target.get_script() == null:
		return out
	for p in target.get_property_list():
		var usage := int(p.get("usage", 0))
		if (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or (usage & PROPERTY_USAGE_EDITOR) == 0:
			continue
		var ptype := int(p.get("type", TYPE_NIL))
		if ptype == TYPE_CALLABLE or ptype == TYPE_NIL or ptype == TYPE_OBJECT:
			continue
		var pname := String(p.get("name", ""))
		if pname == "" or pname.begins_with("_"):
			continue
		var raw_val = target.get(pname)
		var hint_code := int(p.get("hint", 0))
		var hint_str := String(p.get("hint_string", ""))
		var exp_item := {
			"name": pname,
			"type": _type_name_str(ptype),
			"type_id": ptype,
			"value": _variant_to_json(raw_val, ptype),
			"hint": hint_code,
			"hint_string": hint_str
		}
		if hint_code == PROPERTY_HINT_RANGE and hint_str != "":
			var rparts := hint_str.split(",")
			if rparts.size() >= 2 and rparts[0].is_valid_float() and rparts[1].is_valid_float():
				exp_item["min"] = rparts[0].to_float()
				exp_item["max"] = rparts[1].to_float()
				if rparts.size() >= 3 and rparts[2].is_valid_float():
					exp_item["step"] = rparts[2].to_float()
		elif hint_code == PROPERTY_HINT_ENUM and hint_str != "":
			var opts: Array = []
			for raw_opt in hint_str.split(","):
				var clean_opt := raw_opt.split(":")[0].strip_edges()
				if clean_opt != "":
					opts.append(clean_opt)
			if not opts.is_empty():
				exp_item["options"] = opts
		out.append(exp_item)
	return out


func _build_anim_info() -> Dictionary:
	if _anim_actor != null and is_instance_valid(_anim_actor):
		var fc := maxi(1, int(_anim_actor.get("frames")))
		var fps := float(_anim_actor.get("anim_fps")) if _anim_actor.get("anim_fps") != null else 8.0
		var is_play := bool(_anim_actor.get("playing")) if _anim_actor.get("playing") != null else false
		var cur_f := int(_anim_actor.get("frame"))
		var flip := (float(_anim_actor.get("_face_x")) < 0.0) if _anim_actor.get("_face_x") != null else false
		var clip_names: Array = ["default"]
		if not _anim_clips.is_empty():
			clip_names = _anim_clips.keys()
		return {
			"has_anim": fc > 1 or _current_category in ["animations", "characters"],
			"mode": "sprite",
			"playing": is_play,
			"fps": fps,
			"frame": cur_f,
			"frames": fc,
			"loop": _anim_loop,
			"flip_x": flip,
			"anim_name": _current_anim_name,
			"anim_list": clip_names
		}
	if _anim_player != null and is_instance_valid(_anim_player):
		var alist: Array = []
		for a in _anim_player.get_animation_list():
			alist.append(String(a))
		var cur_f := int(floorf(_anim_player.current_animation_position * _ap_fps)) if _anim_player.current_animation != "" else 0
		return {
			"has_anim": alist.size() > 0,
			"mode": "player",
			"playing": _anim_player.is_playing(),
			"fps": _ap_fps * _anim_player.speed_scale,
			"frame": clampi(cur_f, 0, maxi(0, _ap_total_frames - 1)),
			"frames": _ap_total_frames,
			"loop": true,
			"flip_x": false,
			"anim_name": _current_anim_name,
			"anim_list": alist
		}
	return {
		"has_anim": false,
		"mode": "none",
		"playing": false,
		"fps": 8.0,
		"frame": 0,
		"frames": 1,
		"loop": true,
		"flip_x": false,
		"anim_name": "",
		"anim_list": []
	}


func _extract_clips_from_meta(meta: Dictionary) -> void:
	_anim_clips.clear()
	_active_clip_start = 0
	_active_clip_count = 0
	_current_anim_name = "default"
	if meta.get("clips") is Dictionary:
		var cd: Dictionary = meta["clips"]
		for cname in cd:
			if cd[cname] is Dictionary:
				_anim_clips[String(cname)] = cd[cname]
		if not _anim_clips.is_empty():
			_current_anim_name = String(_anim_clips.keys()[0])


func _select_sprite_clip(cname: String) -> void:
	if not _anim_clips.has(cname) or _anim_actor == null:
		_active_clip_start = 0
		_active_clip_count = 0
		return
	_current_anim_name = cname
	var c: Dictionary = _anim_clips[cname]
	var st := int(c.get("start", c.get("from", 0)))
	var cnt := int(c.get("count", c.get("frames", 0)))
	if cnt <= 0 and c.has("end"):
		cnt = maxi(1, int(c["end"]) - st + 1)
	_active_clip_start = maxi(0, st)
	_active_clip_count = maxi(1, cnt)
	_clip_accum = 0.0
	if c.has("fps"):
		_anim_actor.set("anim_fps", float(c["fps"]))
	if c.has("loop"):
		_anim_loop = bool(c["loop"])
	_anim_actor.set("frame", _active_clip_start)


func _sync_anim_player_metrics(aname: String) -> void:
	if _anim_player == null or not _anim_player.has_animation(aname):
		_ap_fps = 30.0
		_ap_total_frames = 1
		return
	var anim := _anim_player.get_animation(aname)
	_ap_fps = (1.0 / anim.step) if anim.step > 0.001 else 30.0
	_ap_total_frames = maxi(1, int(roundf(anim.length * _ap_fps)))


func _tick_animation(delta: float) -> void:
	if _anim_actor != null and is_instance_valid(_anim_actor):
		if _actor_was_controllable and not bool(_anim_actor.get("controllable")):
			if (
				Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_A)
				or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_D)
				or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_DOWN)
				or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)
			):
				_anim_actor.set("controllable", true)

		var is_play := bool(_anim_actor.get("playing")) if _anim_actor.get("playing") != null else false
		var total_fc := maxi(1, int(_anim_actor.get("frames")))
		var fps := float(_anim_actor.get("anim_fps")) if _anim_actor.get("anim_fps") != null else 8.0

		# Sub-clip or non-looping control
		if is_play and fps > 0.0 and (_active_clip_count > 0 or not _anim_loop):
			var start_f := _active_clip_start if _active_clip_count > 0 else 0
			var len_f := _active_clip_count if _active_clip_count > 0 else total_fc
			_clip_accum += delta * fps
			if _clip_accum >= float(len_f):
				if _anim_loop:
					_clip_accum = fposmod(_clip_accum, float(len_f))
				else:
					_clip_accum = float(len_f - 1)
					_anim_actor.set("playing", false)
					is_play = false
			var target_f := clampi(start_f + int(floorf(_clip_accum)), 0, total_fc - 1)
			if _anim_actor.get("_stepping_anim") != null:
				_anim_actor.set("_stepping_anim", true)
				_anim_actor.set("frame", target_f)
				_anim_actor.set("_stepping_anim", false)
			else:
				_anim_actor.set("frame", target_f)

		var cur_f := int(_anim_actor.get("frame"))
		if cur_f != _last_emitted_frame:
			_last_emitted_frame = cur_f
			_push_event({
				"type": "anim_tick",
				"frame": cur_f,
				"frames": total_fc,
				"fps": fps,
				"playing": is_play,
				"anim_name": _current_anim_name
			})
	elif _anim_player != null and is_instance_valid(_anim_player):
		if _anim_player.current_animation != "":
			var cur_f := clampi(int(floorf(_anim_player.current_animation_position * _ap_fps)), 0, maxi(0, _ap_total_frames - 1))
			if cur_f != _last_emitted_frame:
				_last_emitted_frame = cur_f
				_push_event({
					"type": "anim_tick",
					"frame": cur_f,
					"frames": _ap_total_frames,
					"fps": _ap_fps * _anim_player.speed_scale,
					"playing": _anim_player.is_playing(),
					"anim_name": _anim_player.current_animation
				})


# =============================================================================
# Real-Time Stage Commands: clear_stage, set_env, set_camera, set_anim, set_export
# =============================================================================

func _clear_mount_internal() -> void:
	if _sky_overridden and _rig != null and _rig.get("env") != null:
		var env_res: Environment = _rig.get("env")
		if env_res.sky != null and _rig.get("sky_mat") != null:
			env_res.sky.sky_material = _rig.get("sky_mat")
		_sky_overridden = false

	for ch in mount_root.get_children():
		mount_root.remove_child(ch)
		ch.queue_free()

	_inspect_target = null
	_anim_actor = null
	_anim_player = null
	_actor_was_controllable = false
	_anim_clips.clear()
	_active_clip_start = 0
	_active_clip_count = 0
	_clip_accum = 0.0
	_last_emitted_frame = -1

	if _rig != null:
		_rig.set("water", null)
		_rig.set("_actor_tracked", false)
		RenderingServer.global_shader_parameter_set("water_level", -1000.0)


func _cmd_clear_stage() -> void:
	_load_token += 1
	_clear_mount_internal()
	_current_entry = ""
	_current_category = ""
	_grid_pref = true
	reference_grid.visible = true
	scale_dummy.position = Vector3(1.1, 0.0, 0.0)
	scale_dummy.visible = _scale_ref_enabled
	_set_rig_frame(Vector3(0.0, 0.9, 0.0), 12.0, true)
	_push_event({"type": "cleared"})


func _cmd_set_helpers(cmd: Dictionary) -> void:
	_cmd_set_env(cmd)


func _cmd_set_env(cmd: Dictionary) -> void:
	if cmd.has("grid") or cmd.has("show_grid"):
		_grid_pref = bool(cmd.get("grid", cmd.get("show_grid", true)))
		reference_grid.visible = _grid_pref
	if cmd.has("scale_ref") or cmd.has("human_ref") or cmd.has("show_human"):
		_scale_ref_enabled = bool(cmd.get("scale_ref", cmd.get("human_ref", cmd.get("show_human", false))))
		scale_dummy.visible = _scale_ref_enabled

	if _rig == null:
		return

	if cmd.has("dof"):
		var d_on := bool(cmd["dof"])
		_rig.set("dof_on", d_on)
		var tilt_node = _rig.get("tilt")
		if tilt_node != null:
			tilt_node.set("dof_enabled", d_on)

	if cmd.has("fog"):
		var f_on := bool(cmd["fog"])
		_rig.set("fog_on", f_on)
		var env_res: Environment = _rig.get("env")
		if env_res != null:
			env_res.fog_enabled = f_on

	if cmd.has("bloom"):
		var b_on := bool(cmd["bloom"])
		_rig.set("bloom_on", b_on)
		var env_res: Environment = _rig.get("env")
		if env_res != null:
			env_res.glow_enabled = b_on

	if cmd.has("quality"):
		var hq := (String(cmd["quality"]) == "high") if cmd["quality"] is String else bool(cmd["quality"])
		if _rig.has_method("_set_quality"):
			_rig.call("_set_quality", hq)

	if cmd.has("preset") or cmd.has("mode"):
		var preset := String(cmd.get("preset", cmd.get("mode", "golden"))).to_lower()
		_current_preset = preset
		match preset:
			"golden":
				_exit_studio_mode()
				_rig.set("night", 0.0)
				_rig.set("night_target", 0.0)
				_rig.set("rain", 0.0)
				_rig.set("rain_target", 0.0)
				_rig.call("_apply")
			"night":
				_exit_studio_mode()
				_rig.set("night", 1.0)
				_rig.set("night_target", 1.0)
				_rig.set("rain", 0.0)
				_rig.set("rain_target", 0.0)
				_rig.call("_apply")
			"rain":
				_exit_studio_mode()
				_rig.set("night", 0.0)
				_rig.set("night_target", 0.0)
				_rig.set("rain", 1.0)
				_rig.set("rain_target", 1.0)
				_rig.call("_apply")
			"studio":
				_studio_mode = true
				_rig.set("night", 0.0)
				_rig.set("night_target", 0.0)
				_rig.set("rain", 0.0)
				_rig.set("rain_target", 0.0)
				_rig.call("_apply")
				_apply_studio_lighting()

	if cmd.has("cutaway_floor") or cmd.has("floor") or cmd.has("active_floor") or cmd.has("cutaway"):
		var req_f := int(cmd.get("cutaway_floor", cmd.get("floor", cmd.get("active_floor", cmd.get("cutaway", -1)))))
		var cur_f := int(_rig.get("cutaway_floor"))
		if req_f != cur_f:
			_apply_cutaway_internal(req_f, String(cmd.get("cutaway_wing", cmd.get("wing", _rig.get("cutaway_wing")))))


func _apply_studio_lighting() -> void:
	if _rig == null:
		return
	var sun_l := _rig.get("sun") as DirectionalLight3D
	var env_res := _rig.get("env") as Environment
	var sky_m := _rig.get("sky_mat") as ShaderMaterial
	var post_m := _rig.get("post_mat") as ShaderMaterial

	var az := deg_to_rad(-32.0)
	var el := deg_to_rad(42.0)
	var to_light := Vector3(cos(el) * sin(az), sin(el), -cos(el) * cos(az))
	Kit.sun_dir = to_light

	if sun_l != null:
		sun_l.transform = Transform3D(Basis.looking_at(-to_light, Vector3.UP), Vector3.ZERO)
		sun_l.light_color = Color(1.0, 0.99, 0.97)
		var sun_scale := 0.72 if RenderingServer.get_current_rendering_method() == "gl_compatibility" else 1.0
		sun_l.light_energy = 3.4 * sun_scale

	if env_res != null:
		env_res.ambient_light_color = Color(0.84, 0.86, 0.90)
		env_res.ambient_light_energy = 0.88
		env_res.ambient_light_sky_contribution = 0.35
		env_res.tonemap_exposure = 1.0
		env_res.adjustment_contrast = 1.01
		env_res.adjustment_saturation = 1.0
		env_res.fog_light_color = Color(0.76, 0.80, 0.86)

	if sky_m != null and not _sky_overridden:
		sky_m.set_shader_parameter("zenith", Color.html("#72849e"))
		sky_m.set_shader_parameter("horizon", Color.html("#b4c0ce"))
		sky_m.set_shader_parameter("below", Color.html("#646d7a"))
		sky_m.set_shader_parameter("sun_glow", Color(0.18, 0.18, 0.18))

	if post_m != null:
		post_m.set_shader_parameter("shadow_tint", Color.WHITE)
		post_m.set_shader_parameter("high_tint", Color.WHITE)


func _exit_studio_mode() -> void:
	if not _studio_mode:
		return
	_studio_mode = false
	if _rig != null:
		var env_res := _rig.get("env") as Environment
		if env_res != null:
			env_res.adjustment_contrast = 1.06
			env_res.adjustment_saturation = 1.1


func _cmd_set_camera(cmd: Dictionary) -> void:
	if _rig == null:
		return

	if bool(cmd.get("reset", false)):
		_set_rig_frame(_base_focus, _base_distance, false)
		_rig.set("yaw_target", 0.0)
		_rig.set("pitch_target", Kit.CAM_PITCH)
		_rig.set("pan_offset", Vector3.ZERO)
		_rig.set("zoom", 0.0)
		_rig.set("cutaway_floor", -1)
		_rig.set("cutaway_wing", "all")
		for b in get_tree().get_nodes_in_group("hd2d_building"):
			b.set("auto_cutaway", true)
			b.set("cutaway_wing", "all")
			b.set("active_floor", -1)
		if bool(cmd.get("immediate", false)):
			_rig.set("focus", _base_focus)
			_rig.set("yaw_deg", 0.0)
			_rig.set("pitch_deg", Kit.CAM_PITCH)

	var base_d := maxf(0.1, float(_rig.get("distance")))

	if cmd.has("fov"):
		var fval := clampf(float(cmd["fov"]), 14.0, 90.0)
		var cam_n := _rig.get("cam") as Camera3D
		if cam_n != null:
			cam_n.fov = fval
	elif bool(cmd.get("reset", false)):
		var cam_n := _rig.get("cam") as Camera3D
		if cam_n != null:
			cam_n.fov = float(_rig.get("fov"))

	if cmd.has("yaw"):
		var y := float(cmd["yaw"])
		_rig.set("yaw_target", y)
		if bool(cmd.get("immediate", false)):
			_rig.set("yaw_deg", y)

	if cmd.has("pitch"):
		var p := clampf(float(cmd["pitch"]), 6.0, 86.0)
		_rig.set("pitch_target", p)
		if bool(cmd.get("immediate", false)):
			_rig.set("pitch_deg", p)

	if cmd.has("zoom"):
		_rig.set("zoom", clampf(float(cmd["zoom"]), 3.0 - base_d, 260.0 - base_d))

	if cmd.has("zoom_factor"):
		var cur_d := clampf(base_d + float(_rig.get("zoom")), 3.0, 260.0)
		var target_d := clampf(cur_d * float(cmd["zoom_factor"]), 3.0, 260.0)
		_rig.set("zoom", target_d - base_d)

	if cmd.has("distance_abs"):
		var target_d := clampf(float(cmd["distance_abs"]), 2.0, 260.0)
		_rig.set("zoom", target_d - base_d)

	if cmd.has("touch_mode"):
		var tm := String(cmd["touch_mode"])
		_rig.set("touch_mode", "orbit" if tm == "orbit" else "pan")

	if cmd.has("pan_x") or cmd.has("pan_y") or cmd.has("pan_z") or cmd.has("focus_x") or cmd.has("focus_y") or cmd.has("focus_z"):
		var pan_val = _rig.get("pan_offset")
		var pan: Vector3 = pan_val if pan_val is Vector3 else Vector3.ZERO
		var fs_val = _rig.get("_focus_start")
		var focus_start: Vector3 = fs_val if fs_val is Vector3 else Vector3.ZERO
		if cmd.has("focus_x"):
			pan.x = float(cmd["focus_x"]) - focus_start.x
		if cmd.has("focus_y"):
			pan.y = float(cmd["focus_y"]) - focus_start.y
		if cmd.has("focus_z"):
			pan.z = float(cmd["focus_z"]) - focus_start.z
		if cmd.has("pan_x"):
			pan.x = float(cmd["pan_x"])
		if cmd.has("pan_y"):
			pan.y = float(cmd["pan_y"])
		if cmd.has("pan_z"):
			pan.z = float(cmd["pan_z"])
		pan.x = clampf(pan.x, -180.0, 180.0)
		pan.y = clampf(pan.y, -40.0, 80.0)
		pan.z = clampf(pan.z, -180.0, 180.0)
		_rig.set("pan_offset", pan)
		if bool(cmd.get("immediate", false)):
			_rig.set("focus", focus_start + pan)

	if cmd.has("cutaway_floor") or cmd.has("floor") or cmd.has("active_floor") or cmd.has("cutaway") or cmd.has("cutaway_wing") or cmd.has("wing"):
		var cf := int(cmd.get("cutaway_floor", cmd.get("floor", cmd.get("active_floor", cmd.get("cutaway", _rig.get("cutaway_floor"))))))
		var cw := String(cmd.get("cutaway_wing", cmd.get("wing", _rig.get("cutaway_wing"))))
		_apply_cutaway_internal(cf, cw)


func _cmd_set_cutaway(cmd: Dictionary) -> void:
	if _rig == null:
		return
	var cf := int(cmd.get("cutaway_floor", cmd.get("floor", cmd.get("active_floor", cmd.get("cutaway", -1)))))
	var cw := String(cmd.get("cutaway_wing", cmd.get("wing", _rig.get("cutaway_wing"))))
	_apply_cutaway_internal(cf, cw)


func _apply_cutaway_internal(cf: int, cw: String) -> void:
	if _rig == null:
		return
	_rig.set("cutaway_floor", cf)
	_rig.set("cutaway_wing", cw)
	if _rig.has_method("_apply_building_cutaway"):
		_rig.call("_apply_building_cutaway", cf, cw)
	if cf < 0:
		for b in get_tree().get_nodes_in_group("hd2d_building"):
			b.set("auto_cutaway", true)
			b.set("active_floor", -1)


func _cmd_set_anim(cmd: Dictionary) -> void:
	if _anim_actor != null and is_instance_valid(_anim_actor):
		var total_fc := maxi(1, int(_anim_actor.get("frames")))

		if cmd.has("anim_name"):
			var an := String(cmd["anim_name"])
			if _anim_clips.has(an):
				_select_sprite_clip(an)
			else:
				_current_anim_name = an
				_active_clip_start = 0
				_active_clip_count = 0

		if cmd.has("fps"):
			_anim_actor.set("anim_fps", maxf(0.1, float(cmd["fps"])))

		if cmd.has("loop"):
			_anim_loop = bool(cmd["loop"])

		if cmd.has("flip_x") or cmd.has("flip_h"):
			var fx := -1.0 if bool(cmd.get("flip_x", cmd.get("flip_h", false))) else 1.0
			if _anim_actor.get("_face_x") != null:
				_anim_actor.set("_face_x", fx)

		if cmd.has("playing"):
			var p := bool(cmd["playing"])
			if p and _anim_actor.get("controllable") != null:
				_anim_actor.set("controllable", false)
			if p and not _anim_loop:
				var end_f := (_active_clip_start + _active_clip_count - 1) if _active_clip_count > 0 else (total_fc - 1)
				if int(_anim_actor.get("frame")) >= end_f:
					var start_f := _active_clip_start if _active_clip_count > 0 else 0
					_anim_actor.set("frame", start_f)
					_clip_accum = 0.0
			_anim_actor.set("playing", p)

		if cmd.has("frame"):
			if _anim_actor.get("controllable") != null:
				_anim_actor.set("controllable", false)
			var f := posmod(int(cmd["frame"]), total_fc)
			_anim_actor.set("frame", f)
			_clip_accum = float(maxi(0, f - _active_clip_start))

		if cmd.has("step"):
			if _anim_actor.get("controllable") != null:
				_anim_actor.set("controllable", false)
			_anim_actor.set("playing", false)
			var delta_step := int(cmd["step"])
			var start_f := _active_clip_start if _active_clip_count > 0 else 0
			var len_f := _active_clip_count if _active_clip_count > 0 else total_fc
			var rel := posmod(int(_anim_actor.get("frame")) - start_f + delta_step, len_f)
			var next_f := clampi(start_f + rel, 0, total_fc - 1)
			_anim_actor.set("frame", next_f)
			_clip_accum = float(rel)

		# Force immediate anim_tick feedback on explicit command
		var now_f := int(_anim_actor.get("frame"))
		_last_emitted_frame = now_f
		_push_event({
			"type": "anim_tick",
			"frame": now_f,
			"frames": total_fc,
			"fps": float(_anim_actor.get("anim_fps")) if _anim_actor.get("anim_fps") != null else 8.0,
			"playing": bool(_anim_actor.get("playing")) if _anim_actor.get("playing") != null else false,
			"anim_name": _current_anim_name
		})
		return

	if _anim_player != null and is_instance_valid(_anim_player):
		if cmd.has("anim_name"):
			var an := String(cmd["anim_name"])
			if _anim_player.has_animation(an):
				_current_anim_name = an
				_sync_anim_player_metrics(an)
				_anim_player.play(an)

		if cmd.has("fps"):
			var desired_fps := maxf(0.5, float(cmd["fps"]))
			_anim_player.speed_scale = desired_fps / maxf(1.0, _ap_fps)

		if cmd.has("playing"):
			if bool(cmd["playing"]):
				if _anim_player.current_animation == "" and _current_anim_name != "":
					_anim_player.play(_current_anim_name)
				else:
					_anim_player.play()
			else:
				_anim_player.pause()

		if cmd.has("frame"):
			var f := clampi(int(cmd["frame"]), 0, maxi(0, _ap_total_frames - 1))
			if _anim_player.current_animation == "" and _current_anim_name != "":
				_anim_player.assigned_animation = _current_anim_name
			_anim_player.seek(float(f) / maxf(1.0, _ap_fps), true)

		if cmd.has("step"):
			_anim_player.pause()
			if _anim_player.current_animation == "" and _current_anim_name != "":
				_anim_player.assigned_animation = _current_anim_name
			var cur_f := int(roundf(_anim_player.current_animation_position * _ap_fps))
			var next_f := posmod(cur_f + int(cmd["step"]), maxi(1, _ap_total_frames))
			_anim_player.seek(float(next_f) / maxf(1.0, _ap_fps), true)

		var out_f := clampi(int(floorf(_anim_player.current_animation_position * _ap_fps)), 0, maxi(0, _ap_total_frames - 1))
		_last_emitted_frame = out_f
		_push_event({
			"type": "anim_tick",
			"frame": out_f,
			"frames": _ap_total_frames,
			"fps": _ap_fps * _anim_player.speed_scale,
			"playing": _anim_player.is_playing(),
			"anim_name": _current_anim_name
		})


func _cmd_set_export(cmd: Dictionary) -> void:
	if _inspect_target == null or not is_instance_valid(_inspect_target):
		return
	var prop_name := String(cmd.get("name", cmd.get("prop", cmd.get("property", ""))))
	if prop_name == "" or not cmd.has("value"):
		return

	var target_type := TYPE_NIL
	for p in _inspect_target.get_property_list():
		if String(p.get("name", "")) == prop_name:
			target_type = int(p.get("type", TYPE_NIL))
			break
	if target_type == TYPE_NIL:
		_push_error("", "Unknown export property '%s'" % prop_name)
		return

	var coerced = _coerce_json_to_type(cmd["value"], target_type)
	_inspect_target.set(prop_name, coerced)

	# Trigger procedural _queue() rebuild even if a gen.gd subclass omitted a custom property setter
	if _inspect_target.has_method("_queue") and not (prop_name in ["frame", "playing", "anim_fps", "controllable", "move_speed"]):
		_inspect_target.call("_queue")


func _find_mounted_map_node() -> Node:
	if mount_root == null or mount_root.get_child_count() == 0:
		return null
	for ch in mount_root.get_children():
		if is_instance_valid(ch) and (
			ch.get_node_or_null("CongTrinh") != null
			or ch.get_node_or_null("VatPhamNho") != null
			or ch.get_node_or_null("CayXanhTruong") != null
		):
			return ch
	var first := mount_root.get_child(0)
	return first if is_instance_valid(first) else null


func _cmd_set_layers(cmd: Dictionary) -> void:
	var map_node := _find_mounted_map_node()
	if map_node == null:
		return

	var cong_trinh := map_node.get_node_or_null("CongTrinh")
	var terrain := map_node.get_node_or_null("Terrain")
	var vp_node := map_node.get_node_or_null("VatPhamNho")
	var tree_node := map_node.get_node_or_null("CayXanhTruong")

	if cmd.has("macro"):
		var show_m := bool(cmd["macro"])
		if terrain is Node3D:
			(terrain as Node3D).visible = show_m
		if cong_trinh is Node3D:
			(cong_trinh as Node3D).visible = show_m

	if cmd.has("items") and vp_node != null:
		var show_i := bool(cmd["items"])
		if vp_node is Node3D:
			(vp_node as Node3D).visible = show_i
		if vp_node.get("enabled") != null:
			var prev_i := bool(vp_node.get("enabled"))
			if show_i and not prev_i:
				vp_node.set("enabled", true)
				if vp_node.has_method("_queue"):
					vp_node.call("_queue")

	if cmd.has("trees") and tree_node != null:
		var show_t := bool(cmd["trees"])
		if tree_node is Node3D:
			(tree_node as Node3D).visible = show_t
		if tree_node.get("enabled") != null:
			var prev_t := bool(tree_node.get("enabled"))
			if show_t and not prev_t:
				tree_node.set("enabled", true)
				if tree_node.has_method("_queue"):
					tree_node.call("_queue")

	if cmd.has("details") and cong_trinh != null:
		var show_d := bool(cmd["details"])
		for ch in cong_trinh.get_children():
			if "detail_mode" in ch and bool(ch.get("detail_mode")) != show_d:
				ch.set("detail_mode", show_d)
				if ch.has_method("_queue"):
					ch.call("_queue")
			for sub in ch.get_children():
				if "detail_mode" in sub and bool(sub.get("detail_mode")) != show_d:
					sub.set("detail_mode", show_d)
					if sub.has_method("_queue"):
						sub.call("_queue")

	var macro_vis := true
	if cong_trinh is Node3D:
		macro_vis = (cong_trinh as Node3D).visible
	elif terrain is Node3D:
		macro_vis = (terrain as Node3D).visible
	var items_vis := (vp_node as Node3D).visible if vp_node is Node3D else false
	var trees_vis := (tree_node as Node3D).visible if tree_node is Node3D else false
	var details_on := false
	if cong_trinh != null:
		for ch in cong_trinh.get_children():
			if "detail_mode" in ch:
				details_on = bool(ch.get("detail_mode"))
				break
			for sub in ch.get_children():
				if "detail_mode" in sub:
					details_on = bool(sub.get("detail_mode"))
					break
			if details_on:
				break

	_push_event({
		"type": "layers_updated",
		"macro": macro_vis,
		"items": items_vis,
		"trees": trees_vis,
		"details": details_on
	})


# =============================================================================
# Live GDScript & Shader Preprocessing + Type Coercion Helpers
# =============================================================================

func _rewrite_live_gd_source(code: String) -> String:
	var lines := code.replace("\r\n", "\n").split("\n")
	var out_lines := PackedStringArray()
	var in_func := false
	var func_indent := 0

	for raw_line in lines:
		var stripped := raw_line.strip_edges(true, false)
		var indent_len := raw_line.length() - stripped.length()

		if stripped != "" and not stripped.begins_with("#"):
			if in_func and indent_len <= func_indent:
				in_func = false
			if stripped.begins_with("func ") or stripped.begins_with("static func "):
				in_func = true
				func_indent = indent_len

		var rewritten := _rewrite_preload_calls_in_line(raw_line)
		if rewritten != raw_line and stripped.begins_with("const "):
			var indent := raw_line.substr(0, indent_len)
			var rest := rewritten.substr(indent_len + 6) # after "const "
			var eq_pos := rest.find("=")
			if eq_pos > 0:
				var lhs := rest.substr(0, eq_pos).strip_edges()
				var rhs := rest.substr(eq_pos + 1).strip_edges()
				if lhs.ends_with(":"):
					lhs = lhs.substr(0, lhs.length() - 1).strip_edges()
				var colon_idx := lhs.find(":")
				if colon_idx > 0:
					lhs = lhs.substr(0, colon_idx).strip_edges()
				var kw := "var " if in_func else "static var "
				rewritten = indent + kw + lhs + " = " + rhs
		out_lines.append(rewritten)

	return "\n".join(out_lines)


func _rewrite_preload_calls_in_line(line: String) -> String:
	var out := ""
	var i := 0
	var n := line.length()
	var in_str := false
	var str_q := ""
	var esc := false

	while i < n:
		var ch := line[i]
		if in_str:
			out += ch
			if esc:
				esc = false
			elif ch == "\\":
				esc = true
			elif ch == str_q:
				in_str = false
			i += 1
			continue

		if ch == "#":
			out += line.substr(i)
			break

		if ch == "\"" or ch == "'":
			in_str = true
			str_q = ch
			out += ch
			i += 1
			continue

		if line.substr(i, 7) == "preload":
			var prev_ok := (i == 0) or not _is_ident_char(line[i - 1])
			var j := i + 7
			while j < n and (line[j] == " " or line[j] == "\t"):
				j += 1
			if prev_ok and j < n and line[j] == "(":
				var k := j + 1
				while k < n and (line[k] == " " or line[k] == "\t"):
					k += 1
				if k < n and (line[k] == "\"" or line[k] == "'"):
					var q := line[k]
					var p_start := k + 1
					var p_end := line.find(q, p_start)
					if p_end > p_start:
						var raw_path := line.substr(p_start, p_end - p_start)
						var close_p := p_end + 1
						while close_p < n and (line[close_p] == " " or line[close_p] == "\t"):
							close_p += 1
						if close_p < n and line[close_p] == ")":
							var norm := LiveTscn.norm_res_path(raw_path)
							var in_pck := norm.begins_with("res://hd2d/") or norm.begins_with("res://inspector/")
							if not in_pck:
								out += "load(\"" + norm + "\")"
								i = close_p + 1
								continue

		out += ch
		i += 1

	return out


func _is_ident_char(ch: String) -> bool:
	var c := ch.unicode_at(0)
	return (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or ch == "_"


func _sort_scripts_by_extends(scripts: Array) -> Array:
	if scripts.size() <= 1:
		return scripts
	var by_path := {}
	var deps := {}
	for item in scripts:
		var rp: String = item["res_path"]
		by_path[rp] = item
		deps[rp] = _extract_extends_path(String(item["text"]))

	var visited := {}
	var ordered: Array = []
	for item in scripts:
		_visit_script_dep(String(item["res_path"]), by_path, deps, visited, ordered)
	return ordered


func _visit_script_dep(rp: String, by_path: Dictionary, deps: Dictionary, visited: Dictionary, ordered: Array) -> void:
	var st := int(visited.get(rp, 0))
	if st == 2 or st == 1:
		return
	visited[rp] = 1
	var parent_p := String(deps.get(rp, ""))
	if parent_p != "" and by_path.has(parent_p):
		_visit_script_dep(parent_p, by_path, deps, visited, ordered)
	visited[rp] = 2
	ordered.append(by_path[rp])


func _extract_extends_path(code: String) -> String:
	for line in code.replace("\r\n", "\n").split("\n"):
		var s := line.strip_edges()
		if s.begins_with("extends "):
			var rest := s.substr(8).strip_edges()
			if rest.length() >= 2 and (rest.begins_with("\"") or rest.begins_with("'")):
				var q := rest[0]
				var end_q := rest.find(q, 1)
				if end_q > 1:
					return LiveTscn.norm_res_path(rest.substr(1, end_q - 1))
			break
	return ""


func _preprocess_live_shader(code: String) -> String:
	var lines := code.replace("\r\n", "\n").split("\n")
	var out := PackedStringArray()
	for line in lines:
		var s := line.strip_edges()
		if s.begins_with("#include"):
			var q1 := s.find("\"")
			var q2 := s.find("\"", q1 + 1) if q1 >= 0 else -1
			if q1 >= 0 and q2 > q1:
				var inc_p := LiveTscn.norm_res_path(s.substr(q1 + 1, q2 - q1 - 1))
				if not inc_p.begins_with("res://hd2d/") and _live_texts.has(inc_p):
					out.append(String(_live_texts[inc_p]))
					continue
		out.append(line)
	return "\n".join(out)


func _resolve_json_tex_path(json_res_path: String, meta: Dictionary) -> String:
	for k in ["texture", "sprite", "sheet", "texture_path", "image"]:
		if meta.has(k) and String(meta[k]) != "":
			var raw := String(meta[k]).strip_edges()
			if raw.begins_with("res://"):
				return LiveTscn.norm_res_path(raw)
			return LiveTscn.norm_res_path(json_res_path.get_base_dir().path_join(raw))
	return ""


func _script_has_method(scr: GDScript, mname: String) -> bool:
	for m in scr.get_script_method_list():
		if String(m.get("name", "")) == mname:
			return true
	return false


func _method_zero_required_args(obj: Object, mname: String) -> bool:
	for m in obj.get_method_list():
		if String(m.get("name", "")) == mname:
			var args: Array = m.get("args", [])
			var def_args: Array = m.get("default_args", [])
			return args.size() - def_args.size() <= 0
	return false


func _type_name_str(t: int) -> String:
	match t:
		TYPE_BOOL:
			return "bool"
		TYPE_INT:
			return "int"
		TYPE_FLOAT:
			return "float"
		TYPE_STRING, TYPE_STRING_NAME:
			return "string"
		TYPE_COLOR:
			return "color"
		TYPE_VECTOR2:
			return "vector2"
		TYPE_VECTOR2I:
			return "vector2i"
		TYPE_VECTOR3:
			return "vector3"
		TYPE_RECT2:
			return "rect2"
	return "variant"


func _variant_to_json(val: Variant, t: int) -> Variant:
	match t:
		TYPE_BOOL:
			return bool(val)
		TYPE_INT:
			return int(val)
		TYPE_FLOAT:
			return snappedf(float(val), 0.0001)
		TYPE_STRING, TYPE_STRING_NAME:
			return String(val)
		TYPE_COLOR:
			var c := val as Color
			return "#" + c.to_html(c.a < 0.999)
		TYPE_VECTOR2:
			var v := val as Vector2
			return [snappedf(v.x, 0.001), snappedf(v.y, 0.001)]
		TYPE_VECTOR2I:
			var v := val as Vector2i
			return [v.x, v.y]
		TYPE_VECTOR3:
			var v := val as Vector3
			return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]
		TYPE_RECT2:
			var r := val as Rect2
			return [snappedf(r.position.x, 0.001), snappedf(r.position.y, 0.001), snappedf(r.size.x, 0.001), snappedf(r.size.y, 0.001)]
	return str(val)


func _coerce_json_to_type(raw: Variant, t: int) -> Variant:
	match t:
		TYPE_BOOL:
			if raw is String:
				return String(raw).to_lower() in ["true", "1", "yes", "on"]
			return bool(raw)
		TYPE_INT:
			return int(roundf(float(raw))) if (raw is float or raw is int) else String(raw).to_int()
		TYPE_FLOAT:
			return float(raw) if (raw is float or raw is int) else String(raw).to_float()
		TYPE_STRING:
			return String(raw)
		TYPE_STRING_NAME:
			return StringName(String(raw))
		TYPE_COLOR:
			if raw is Color:
				return raw
			if raw is String:
				return Color.html(String(raw))
			if raw is Array:
				var a: Array = raw
				if a.size() >= 4:
					return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]))
				if a.size() == 3:
					return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
			if raw is Dictionary:
				var d: Dictionary = raw
				return Color(float(d.get("r", 1.0)), float(d.get("g", 1.0)), float(d.get("b", 1.0)), float(d.get("a", 1.0)))
			return Color.WHITE
		TYPE_VECTOR2:
			if raw is Array and (raw as Array).size() >= 2:
				return Vector2(float(raw[0]), float(raw[1]))
			if raw is Dictionary:
				return Vector2(float(raw.get("x", 0.0)), float(raw.get("y", 0.0)))
			return Vector2.ZERO
		TYPE_VECTOR2I:
			if raw is Array and (raw as Array).size() >= 2:
				return Vector2i(int(raw[0]), int(raw[1]))
			if raw is Dictionary:
				return Vector2i(int(raw.get("x", 0)), int(raw.get("y", 0)))
			return Vector2i.ZERO
		TYPE_VECTOR3:
			if raw is Array and (raw as Array).size() >= 3:
				return Vector3(float(raw[0]), float(raw[1]), float(raw[2]))
			if raw is Dictionary:
				return Vector3(float(raw.get("x", 0.0)), float(raw.get("y", 0.0)), float(raw.get("z", 0.0)))
			return Vector3.ZERO
		TYPE_RECT2:
			if raw is Array and (raw as Array).size() >= 4:
				return Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))
			return Rect2()
	return raw
