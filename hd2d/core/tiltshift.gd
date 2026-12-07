extends MeshInstance3D
## Web / GL Compatibility tilt-shift bokeh DOF quad parented to Camera3D.
## Exposes the same tuning fields as the desktop CompositorEffect while running everywhere (HTML5/WebGL2, Mobile, Desktop).

const SHADER := preload("res://hd2d/shaders/tiltshift.gdshader")

var dof_enabled := true:
	set(v):
		dof_enabled = v
		visible = v
var focus_distance := 30.0:
	set(v):
		focus_distance = v
		if _mat:
			_mat.set_shader_parameter("focus_distance", v)
var near_start := 3.0:
	set(v):
		near_start = v
		if _mat:
			_mat.set_shader_parameter("near_start", v)
var near_range := 4.0:
	set(v):
		near_range = v
		if _mat:
			_mat.set_shader_parameter("near_range", v)
var far_start := 9.0:
	set(v):
		far_start = v
		if _mat:
			_mat.set_shader_parameter("far_start", v)
var far_range := 34.0:
	set(v):
		far_range = v
		if _mat:
			_mat.set_shader_parameter("far_range", v)
var max_coc := 18.0:
	set(v):
		max_coc = v
		if _mat:
			_mat.set_shader_parameter("max_coc", v)
var taps := 24:
	set(v):
		taps = v
		if _mat:
			_mat.set_shader_parameter("taps", v)

var _mat: ShaderMaterial


func _init() -> void:
	name = "TiltShiftDOF"
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	mesh = q
	extra_cull_margin = 16384.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = 2 # skipped by the planar water mirror camera (layers 1 | 16)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.render_priority = 120
	material_override = _mat
	_sync()


func _sync() -> void:
	_mat.set_shader_parameter("focus_distance", focus_distance)
	_mat.set_shader_parameter("near_start", near_start)
	_mat.set_shader_parameter("near_range", near_range)
	_mat.set_shader_parameter("far_start", far_start)
	_mat.set_shader_parameter("far_range", far_range)
	_mat.set_shader_parameter("max_coc", max_coc)
	_mat.set_shader_parameter("taps", taps)
