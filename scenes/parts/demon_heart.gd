extends Node3D
## The Demon King's heart (demon.gd), open while his sword is stuck and when he kneels: a glowing red
## crystal heart that beats (lub-dub), a dark core, an aura, embers rising off it and its red light.
## hit() makes it flare, jolt and throw sparks. Built like the weapons (fx/crystal, AttackFx) so it
## matches Muraad's spirit look.

const RED := Color(1.0, 0.18, 0.12)
const EMBER := Color(1.0, 0.45, 0.15)
const SIZE := 1.0                 ## metres across, about

var _shell: ShaderMaterial
var _core: ShaderMaterial
var _light: OmniLight3D
var _pivot: Node3D
var _beat: Tween


func _ready() -> void:
	top_level = true
	_pivot = Node3D.new()
	add_child(_pivot)
	_shell = _crystal(RED, 0.5)
	_core = _crystal(Color(1.0, 0.55, 0.35), 0.8)
	# the heart shape: two round lobes on top, a point below
	for x in [-0.2, 0.2]:
		_pivot.add_child(_mesh(_sphere(0.27), _shell, Vector3(x, 0.12, 0)))
	var point := CylinderMesh.new()
	point.top_radius = 0.43
	point.bottom_radius = 0.0
	point.height = 0.55
	_pivot.add_child(_mesh(point, _shell, Vector3(0, -0.2, 0)))
	_pivot.add_child(_mesh(_sphere(0.17), _core, Vector3(0, 0.02, 0)))   # the bright core inside
	var aura := MeshInstance3D.new()
	aura.mesh = AttackFx.glow_quad(Color(RED, 0.55), SIZE * 2.6)
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aura)
	add_child(_embers())
	_light = OmniLight3D.new()
	_light.light_color = RED
	_light.omni_range = 7.0
	_light.light_energy = 1.6
	add_child(_light)
	visibility_changed.connect(_on_shown)
	_on_shown()


## A hit at the heart: it flares white-hot, jolts and throws sparks.
func hit() -> void:
	if not is_inside_tree():
		return
	var t := create_tween().set_parallel(true)
	t.tween_method(_set_power, 1.0, 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pivot.scale = Vector3.ONE * 1.35
	t.tween_property(_pivot, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	AttackFx.impact(get_parent(), global_position, Vector3.UP, EMBER, 3.0, true)


func _set_power(p: float) -> void:
	_shell.set_shader_parameter("power", p)
	_core.set_shader_parameter("power", p)
	_light.light_energy = 1.6 + p * 5.0


## Beats while it is shown: lub-dub, a pause, again.
func _on_shown() -> void:
	if _beat:
		_beat.kill()
	if not visible or not is_inside_tree():
		return
	_beat = create_tween().set_loops()
	_beat.tween_property(_pivot, "scale", Vector3.ONE * 1.16, 0.09).set_trans(Tween.TRANS_SINE)
	_beat.tween_property(_pivot, "scale", Vector3.ONE * 0.97, 0.11).set_trans(Tween.TRANS_SINE)
	_beat.tween_property(_pivot, "scale", Vector3.ONE * 1.1, 0.08).set_trans(Tween.TRANS_SINE)
	_beat.tween_property(_pivot, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_SINE)
	_beat.tween_interval(0.45)


func _embers() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = SIZE * 0.4
	m.direction = Vector3.UP
	m.spread = 30.0
	m.initial_velocity_min = 0.4
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0, 0.6, 0)
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.color_ramp = AttackFx.fade_ramp(EMBER)
	m.scale_curve = AttackFx.shrink_curve()
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 1.6
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(EMBER, 0.14)
	p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 5, 4))
	return p


func _crystal(color: Color, alpha: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/parts/fx/crystal.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("base_alpha", alpha)
	return m


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


func _mesh(m: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
