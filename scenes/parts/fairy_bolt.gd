extends Area3D
## Lira's Light Spell (page 6, kind "bolt") or her basic spark (kind "spark", smaller): light flying
## straight ahead. Hurts the Demon (struck()); the bolt breaks crystals; a spark that hits Kaya gives
## him a light shield (kaya.gd light_up()). Vanishes on walls.
## Look (matches the Light Wand): a spinning cut crystal of light, an aura, motes circling it, a trail of
## light behind; it bursts into sparkles where it hits. The bolt is bigger and brighter than the spark.

const SPEED := 20.0
const LIFE := 1.6

var caster: Node3D
var direction := Vector3.FORWARD
var kind := "bolt"
var _left := LIFE


func _ready() -> void:
	collision_layer = 0
	collision_mask = 5          # bodies and walls (layers 1 + 3)
	monitorable = false
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.35
	shape.shape = ball
	add_child(shape)
	_build_look()
	body_entered.connect(_on_body)


const LIGHT := Color(0.55, 0.92, 1.0)

var _gem: Node3D


func _build_look() -> void:
	var big := kind == "bolt"
	var r := 0.3 if big else 0.16
	_gem = Node3D.new()
	add_child(_gem)
	if direction.length() > 0.01 and absf(direction.normalized().y) < 0.99:
		_gem.basis = Basis.looking_at(direction.normalized(), Vector3.UP)
	var crystal := ShaderMaterial.new()
	crystal.shader = preload("res://scenes/parts/fx/crystal.gdshader")
	crystal.set_shader_parameter("color", LIGHT)
	crystal.set_shader_parameter("base_alpha", 0.75)
	crystal.set_shader_parameter("power", 0.6 if big else 0.3)
	var gem := SphereMesh.new()   # a cut gem: few faces make a double pyramid
	gem.radius = r * 0.7
	gem.height = r * 2.4
	gem.radial_segments = 6
	gem.rings = 2
	var gem_mi := MeshInstance3D.new()
	gem_mi.mesh = gem
	gem_mi.material_override = crystal
	gem_mi.rotation = Vector3(PI / 2.0, 0, 0)   # points along its flight
	_gem.add_child(gem_mi)
	var aura := MeshInstance3D.new()
	aura.mesh = AttackFx.glow_quad(Color(LIGHT, 0.7), r * 5.0)
	add_child(aura)
	for k in (3 if big else 2):   # motes circling the crystal
		var mote := MeshInstance3D.new()
		mote.mesh = AttackFx.glow_quad(Color(1, 1, 1, 0.9), r * 1.1)
		var a := TAU * k / (3.0 if big else 2.0)
		mote.position = Vector3(cos(a), sin(a), 0) * r * 1.6
		_gem.add_child(mote)
	add_child(_trail(r))
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.omni_range = 4.0 if big else 2.0
	light.light_energy = 1.5
	add_child(light)


## Glowing dots left behind in the world as it flies.
func _trail(r: float) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3.ZERO
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = r * 0.5
	m.scale_min = 0.6
	m.scale_max = 1.0
	m.color_ramp = AttackFx.fade_ramp(LIGHT)
	m.scale_curve = AttackFx.shrink_curve()
	var p := GPUParticles3D.new()
	p.amount = 48
	p.lifetime = 0.35
	p.local_coords = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(LIGHT, r * 1.6)
	p.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	return p


func _process(delta: float) -> void:
	if _gem:
		_gem.rotate(direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD, delta * 9.0)


func _physics_process(delta: float) -> void:
	global_position += direction * SPEED * delta
	_left -= delta
	if _left <= 0.0:
		queue_free()


func _on_body(body: Node3D) -> void:
	if body == caster:
		return
	if body.is_in_group("player"):
		if body.has_method("light_up"):
			body.light_up()
		else:
			return
	elif body.has_method("struck"):
		body.struck(caster, kind)
	elif body.is_in_group("crystal"):
		body.hit_by(caster)   # a fairy crystal breaks for her light; a giant's glances off
	Sound.play_at("crystal_shield_hit", global_position, -8.0)
	AttackFx.cast_burst(get_parent(), global_position, -direction, LIGHT, 1.6 if kind == "bolt" else 0.9)
	queue_free()
