extends Node3D
## The look of a room's exit (exit.gd adds one): a rune circle turning on the floor, a column of light
## rising from it with streaks drifting up, sparkles floating up and a warm light, all in the soft
## glowing style of the other effects (fx/magic_circle, fx/exit_beam, AttackFx).
##   closed (the page is not taken yet): a faint cool shimmer, so you know where the exit is
##   open: warm gold, pulsing
##   both players inside: brighter, sparkles faster (press Triangle together)

const OPEN := Color(1.0, 0.82, 0.45)
const CLOSED := Color(0.55, 0.7, 0.95)

var size := 5.0                    ## metres across (the exit zone)
var _circle: MeshInstance3D
var _circle_mat: ShaderMaterial
var _beam_mat: ShaderMaterial
var _light: OmniLight3D
var _sparkles: GPUParticles3D
var _color := CLOSED
var _glow := 0.4


func _ready() -> void:
	_circle_mat = ShaderMaterial.new()
	_circle_mat.shader = preload("res://scenes/parts/fx/magic_circle.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size * 1.05
	quad.orientation = PlaneMesh.FACE_Y
	_circle = MeshInstance3D.new()
	_circle.mesh = quad
	_circle.material_override = _circle_mat
	_circle.position = Vector3.UP * 0.04
	_circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_circle)
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = preload("res://scenes/parts/fx/exit_beam.gdshader")
	var tube := CylinderMesh.new()
	tube.top_radius = size * 0.42
	tube.bottom_radius = size * 0.46
	tube.height = 6.0
	tube.cap_top = false
	tube.cap_bottom = false
	var beam := MeshInstance3D.new()
	beam.mesh = tube
	beam.material_override = _beam_mat
	beam.position = Vector3.UP * 3.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	_sparkles = _make_sparkles()
	add_child(_sparkles)
	_light = OmniLight3D.new()
	_light.position = Vector3.UP * 1.0
	_light.omni_range = size * 1.4
	add_child(_light)
	_apply()


## open: the exit can be used (page taken); full: both players stand in it.
func set_state(open: bool, full: bool) -> void:
	var color := OPEN if open else CLOSED
	var glow := (1.6 if full else 1.0) if open else 0.4
	_color = _color.lerp(color, 0.08)
	_glow = lerpf(_glow, glow, 0.08)
	_sparkles.speed_scale = 1.8 if full else 1.0
	_apply()


func _process(delta: float) -> void:
	_circle.rotate_y(delta * 0.25)
	var pulse := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.003)
	_circle_mat.set_shader_parameter("alpha", clampf(_glow * 0.7 * pulse, 0.0, 1.0))
	_light.light_energy = _glow * 1.4 * pulse


func _apply() -> void:
	_circle_mat.set_shader_parameter("color", _color)
	_beam_mat.set_shader_parameter("color", _color)
	_beam_mat.set_shader_parameter("glow", _glow)
	_light.light_color = _color
	(_sparkles.process_material as ParticleProcessMaterial).color = _color


func _make_sparkles() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_height = 0.1
	m.emission_ring_radius = size * 0.44
	m.emission_ring_inner_radius = size * 0.1
	m.direction = Vector3.UP
	m.spread = 8.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.4
	m.gravity = Vector3.ZERO
	m.scale_min = 0.5
	m.scale_max = 1.1
	m.color_ramp = AttackFx.fade_ramp(Color.WHITE)
	var p := GPUParticles3D.new()
	p.amount = 36
	p.lifetime = 3.5
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(Color.WHITE, 0.16)
	p.visibility_aabb = AABB(Vector3(-size, 0, -size), Vector3(size * 2.0, 8, size * 2.0))
	p.position = Vector3.UP * 0.1
	return p
