@tool
extends "res://hd2d/core/gen.gd"
## Places a pixel-art character PNG in 3D light: 32 texels / unit, pivot bottom-centre, always facing the
## camera. Uses a Web-compatible contact shadow quad under the feet and a sun-facing proxy for cast shadows.
## With `controllable = true`, WASD / Arrow keys walk across the ground, courtyard steps, and multi-floor stairs.

@export_file("*.png") var texture_path := "":
	set(v):
		texture_path = v
		if v != "":
			_live_img = null
		_queue()
@export var frames := 1:
	set(v):
		frames = maxi(1, v)
		_queue()
@export var frame := 0:
	set(v):
		frame = maxi(0, v)
		if not _stepping_anim:
			_anim_t = float(frame)
		_apply_frame()
@export var playing := false:
	set(v):
		playing = v
		if playing:
			_anim_t = float(clampi(frame, 0, maxi(0, frames - 1)))
@export var anim_fps := 8.0
@export var focus := true:
	set(v):
		focus = v
		if focus:
			add_to_group("hd2d_focus")
		elif is_in_group("hd2d_focus"):
			remove_from_group("hd2d_focus")
@export var controllable := false
@export var move_speed := 5.8

var sprite: MeshInstance3D
var _shadow: MeshInstance3D
var _live_img: Image = null
var _walk_t := 0.0
var _anim_t := 0.0
var _stepping_anim := false
var _face_x := 1.0


func _init() -> void:
	add_to_group("hd2d_preset")
	add_to_group("hd2d_focus")


func _ready() -> void:
	super()
	set_process(not Engine.is_editor_hint())


func focus_point() -> Vector3:
	return (_gen.global_position if _gen else global_position) + Vector3(0, 1, 0)


func apply_preset(n: float, _r: float) -> void:
	if sprite:
		sprite.material_override.set_shader_parameter("rim_strength", lerp(0.9, 2.0, n))
		sprite.material_override.set_shader_parameter("wrap", lerp(0.5, 0.8, n))


func set_live_image(img: Image, frame_count: int = 1) -> void:
	_live_img = img
	frames = maxi(1, frame_count)
	if frame >= frames:
		frame = 0
	_queue()


func _apply_frame() -> void:
	var f := float(posmod(frame, maxi(1, frames)))
	Kit.sprite_frame(sprite, f)
	Kit.sprite_frame(_shadow, f)


func _build(root: Node3D) -> void:
	sprite = null
	_shadow = null
	var img: Image = null
	if _live_img != null:
		if _live_img.is_empty():
			return
		img = _live_img
	elif texture_path == "":
		return
	else:
		if ResourceLoader.exists(texture_path):
			var tex_res := load(texture_path) as Texture2D
			if tex_res:
				img = tex_res.get_image()
		if img == null or img.is_empty():
			var abs_path := ProjectSettings.globalize_path(texture_path)
			if FileAccess.file_exists(abs_path):
				img = Image.load_from_file(abs_path)
		if img == null or img.is_empty():
			push_error("sprite_actor: cannot load " + texture_path)
			return
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()
	sprite = Kit.sprite(img, frames, false)
	sprite.name = "Sprite"
	sprite.layers = 16
	root.add_child(sprite)
	_shadow = Kit.sprite(img, frames, true)
	_shadow.name = "ShadowProxy"
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_shadow.layers = 16
	root.add_child(_shadow)
	_apply_frame()
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 64
	gt.height = 64
	var w := img.get_width() / float(frames) / Kit.TEXEL
	var cq := PlaneMesh.new()
	cq.size = Vector2(w * 1.05, w * 0.55)
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.albedo_texture = gt
	cm.albedo_color = Color(0.05, 0.04, 0.08, 0.62)
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var contact := MeshInstance3D.new()
	contact.name = "Contact"
	contact.mesh = cq
	contact.material_override = cm
	contact.position = Vector3(0, 0.025, 0)
	contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contact.layers = 2
	root.add_child(contact)


func _step_movement(delta: float, cam: Camera3D) -> void:
	var ix := float(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
	var iz := float(int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var inp := Vector2(ix, iz)
	if inp.length_squared() > 0.01:
		inp = inp.normalized()
		if absf(ix) > 0.05:
			_face_x = 1.0 if ix > 0.0 else -1.0
		var fwd := Vector3.FORWARD
		var right := Vector3.RIGHT
		if cam:
			fwd = Vector3(-cam.global_basis.z.x, 0.0, -cam.global_basis.z.z).normalized()
			right = Vector3(cam.global_basis.x.x, 0.0, cam.global_basis.x.z).normalized()
		var vel := (right * inp.x - fwd * inp.y) * move_speed
		var nxt := global_position + vel * delta
		var gy := Ground.height(_t, nxt.x, nxt.z) + snap_offset if _t else 0.0
		var wy := gy
		for b in get_tree().get_nodes_in_group("hd2d_building"):
			if b.has_method("sample_walk_height"):
				wy = b.call("sample_walk_height", nxt, global_position.y, gy)
		global_position = Vector3(nxt.x, move_toward(global_position.y, wy, delta * 14.0), nxt.z)
		if _gen:
			_gen.position.y = 0.0
		_walk_t += delta * 12.0
		if frames > 1:
			frame = int(floorf(fmod(_walk_t, float(frames))))
		sprite.position.y = absf(sin(_walk_t)) * 0.07
	else:
		sprite.position.y = move_toward(sprite.position.y, 0.0, delta * 0.6)
		if frames > 1 and frame != 0:
			frame = 0


func _process(delta: float) -> void:
	if sprite == null:
		return
	var cam := get_viewport().get_camera_3d()
	if controllable:
		_step_movement(delta, cam)
	elif playing and frames > 1 and anim_fps > 0.0:
		_anim_t = fposmod(_anim_t + delta * anim_fps, float(frames))
		var next_frame := int(floorf(_anim_t)) % frames
		if next_frame != frame:
			_stepping_anim = true
			frame = next_frame
			_stepping_anim = false
		sprite.position.y = move_toward(sprite.position.y, 0.0, delta * 0.6)
	else:
		sprite.position.y = move_toward(sprite.position.y, 0.0, delta * 0.6)
	if cam:
		var d := cam.global_position - sprite.global_position
		sprite.rotation.y = atan2(d.x, d.z)
	sprite.scale.x = _face_x
	var sd := Kit.sun_dir
	var ld := Vector3(sd.x, 0.0, sd.z)
	if ld.length() > 0.01:
		ld = ld.normalized()
		_shadow.position = sprite.position - ld * 0.25
		_shadow.rotation.y = atan2(ld.x, ld.z)
		_shadow.scale.x = _face_x
