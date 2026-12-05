extends Node3D
## Lira's light shield on Kaya (kaya.gd light_up() / absorb_hit()): a bubble of light around him.
##   raise()        it pops up around him with a bounce and a sparkle burst
##   tick(left)     each frame with the seconds left: it flickers in the last FLICKER_TIME seconds
##   shatter()      it takes a hit for him: it flares, bursts into shards of light and is gone
##   drop()         it runs out: it fades away
## Size: `radius` metres, centred `lift` metres above his feet.

const LIGHT := Color(0.55, 0.92, 1.0)
const FLICKER_TIME := 2.0

var radius := 3.4
var lift := 2.5
var _mat: ShaderMaterial
var _bubble: MeshInstance3D
var _light: OmniLight3D
var _motes: GPUParticles3D
var _up := false


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://scenes/parts/fx/light_shield.gdshader")
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	_bubble = MeshInstance3D.new()
	_bubble.mesh = sphere
	_bubble.material_override = _mat
	_bubble.position = Vector3.UP * lift
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bubble)
	_light = OmniLight3D.new()
	_light.light_color = LIGHT
	_light.omni_range = radius * 1.6
	_light.light_energy = 1.4
	_light.position = Vector3.UP * lift
	add_child(_light)
	_motes = _make_motes()
	_motes.position = Vector3.UP * lift
	add_child(_motes)
	visible = false


func is_up() -> bool:
	return _up


func raise() -> void:
	_up = true
	visible = true
	_motes.emitting = true
	_mat.set_shader_parameter("fade", 1.0)
	_bubble.scale = Vector3.ONE * 0.4
	create_tween().tween_property(_bubble, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AttackFx.cast_burst(get_parent().get_parent(), global_position + Vector3.UP * lift, Vector3.UP, LIGHT, radius * 1.2)


func tick(left: float) -> void:
	if not _up:
		return
	var fade := 1.0
	if left < FLICKER_TIME:
		fade = 0.45 + 0.55 * absf(sin(Time.get_ticks_msec() * 0.012 * (1.0 + (FLICKER_TIME - left))))
	_mat.set_shader_parameter("fade", fade)
	_light.light_energy = 1.4 * fade


func shatter() -> void:
	if not _up:
		return
	_up = false
	_motes.emitting = false
	var at := global_position + Vector3.UP * lift
	AttackFx.impact(get_parent().get_parent(), at, Vector3.UP, LIGHT, radius * 1.4, true)
	var t := create_tween().set_parallel(true)
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("hit", v), 1.0, 0.0, 0.3)
	t.tween_property(_bubble, "scale", Vector3.ONE * 1.35, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.3)
	t.chain().tween_callback(func() -> void: visible = false)


func drop() -> void:
	if not _up:
		return
	_up = false
	_motes.emitting = false
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.4)
	t.tween_callback(func() -> void: visible = false)


## Specks of light drifting up inside the bubble.
func _make_motes() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = radius * 0.85
	m.gravity = Vector3(0, 0.8, 0)
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.color_ramp = AttackFx.fade_ramp(LIGHT)
	var p := GPUParticles3D.new()
	p.amount = 30
	p.lifetime = 1.4
	p.emitting = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(LIGHT, 0.22)
	p.visibility_aabb = AABB(Vector3.ONE * -radius * 1.5, Vector3.ONE * radius * 3.0)
	return p
