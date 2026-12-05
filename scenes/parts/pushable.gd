extends CharacterBody3D
## A heavy thing only Kaya can push (wardrobe, crate). player.gd calls push() while
## a player with can_push_heavy walks into it. It slides, falls, and stops when let go.
## Crates are also in the group "liftable": Kaya lifts and throws them (kaya.gd calls launch()).
## While pushed along the floor it scrapes: dust puffs out at its foot and it bumps heavily every
## BUMP_EVERY metres (Muraad's dust recipe, AttackFx).

const GRAVITY := 20.0
const STOP := 12.0   ## how quickly it stops once nobody pushes
const LOST_BELOW := -10.0   ## fell out of the world (pit, thrown over a wall): back to where it started
const BUMP_EVERY := 0.9   ## metres slid between two heavy bumps
const DUST := Color(0.75, 0.68, 0.58)

var _home := Vector3.ZERO
var _home_basis := Basis.IDENTITY


func launch(v: Vector3) -> void:
	velocity = v


func push(v: Vector3, _delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z


var _flying := false
var _slid := 0.0
var _dust: GPUParticles3D


func _ready() -> void:
	_home = global_position
	_home_basis = global_basis
	_dust = _make_dust()
	add_child(_dust)


func _physics_process(delta: float) -> void:
	if global_position.y < LOST_BELOW or absf(global_position.x - _home.x) > 60.0 \
			or absf(global_position.z - _home.z) > 60.0:
		global_transform = Transform3D(_home_basis, _home)
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var fall := -velocity.y
	move_and_slide()
	if is_on_floor() and _flying and fall > 4.0:
		Sound.play_at("land_crate", global_position)   # a thrown crate hits the ground
	_flying = not is_on_floor()
	if not is_on_floor():
		return  # thrown: keeps its speed until it lands
	var moving := Vector2(velocity.x, velocity.z).length()
	_dust.emitting = moving > 0.4
	_slid += moving * delta
	if _slid > BUMP_EVERY:
		_slid = 0.0
		Sound.play_at("land_crate", global_position, -12.0)
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, STOP * delta)
	velocity.x = flat.x
	velocity.z = flat.y


## A low puff of dust at the foot, all round (it is drawn in the world so it stays behind as it slides).
func _make_dust() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_height = 0.05
	m.emission_ring_radius = 1.2
	m.emission_ring_inner_radius = 0.8
	m.direction = Vector3.UP
	m.spread = 70.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 0.9
	m.radial_accel_min = 0.6
	m.radial_accel_max = 1.4
	m.gravity = Vector3(0, 0.25, 0)
	m.damping_min = 1.5
	m.damping_max = 2.5
	m.scale_min = 0.8
	m.scale_max = 1.8
	m.color_ramp = AttackFx.fade_ramp(Color(DUST, 0.5))
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.0
	p.local_coords = false
	p.emitting = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(Color(DUST, 0.45), 0.55, false)   # dust: blended, not glowing
	p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 5, 12))
	p.position = Vector3(0, 0.1, 0)
	return p
