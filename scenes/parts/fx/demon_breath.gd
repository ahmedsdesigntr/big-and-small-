extends Node3D
## One gob of the Demon's breath (demon.gd _breath()): a ball of violet spirit fire flies from his mouth
## in an arc to `spot`; a ring on the floor warns where it lands while it flies. Where it lands a pool of
## spirit fire burns for TIME seconds: a player standing in it (on the floor, not gliding over it) loses
## a heart every BURN_EVERY seconds and walks at half speed (player.gd burn() / slowed_left).

const RADIUS := 2.4          ## metres: the pool (and its warning ring)
const TIME := 4.5            ## seconds the pool burns
const BURN_FIRST := 0.45     ## seconds in the fire before the first heart goes
const BURN_EVERY := 1.0      ## then a heart every this many seconds
const SLOW_LINGER := 0.6     ## seconds a player stays slow after stepping out
const SAFE_HEIGHT := 1.8     ## higher than this above the pool is safe (Lira gliding)
const COLOR := Color(0.62, 0.22, 1.0)
const CORE := Color(1.0, 0.45, 0.85)

var spot: Vector3
var _from: Vector3
var _flight := 1.0
var _t := 0.0
var _landed := false
var _burning := 0.0           ## seconds the pool has burned
var _in := {}                 ## player -> seconds in the fire (for the next heart)
var _ball: Node3D
var _ball_light: OmniLight3D
var _warn_mat: ShaderMaterial
var _pool_mat: ShaderMaterial
var _pool_light: OmniLight3D
var _embers: GPUParticles3D


## Starts it: from his mouth to the floor at `to`, landing after `flight` seconds.
func launch(from: Vector3, to: Vector3, flight: float) -> void:
	_from = from
	spot = to
	_flight = flight
	top_level = true
	global_position = Vector3.ZERO
	var warn := _disc(0.0)
	_warn_mat = warn.material_override
	add_child(warn)
	warn.global_position = spot + Vector3.UP * 0.04
	create_tween().tween_method(func(v: float) -> void: _warn_mat.set_shader_parameter("fill", v), 0.0, 1.0, flight)
	_ball = _make_ball()
	add_child(_ball)
	_ball.global_position = from


func _process(delta: float) -> void:
	_t += delta
	if not _landed:
		var f := clampf(_t / _flight, 0.0, 1.0)
		var arc := sin(f * PI) * maxf(2.5, _from.distance_to(spot) * 0.18)
		_ball.global_position = _from.lerp(spot, f) + Vector3.UP * arc
		_ball.scale = Vector3.ONE * (0.8 + 0.4 * f)
		if f >= 1.0:
			_land()
		return
	_burning += delta
	var fade := clampf((TIME - _burning) / 0.8, 0.0, 1.0) * clampf(_burning / 0.15, 0.0, 1.0)
	_pool_mat.set_shader_parameter("fill", fade)
	_pool_light.light_energy = 3.0 * fade * (0.85 + 0.15 * sin(_t * 17.0))
	if _burning >= TIME:
		queue_free()
		return
	if _burning > TIME - 0.6:
		_embers.emitting = false
	for p in get_tree().get_nodes_in_group("player"):
		_burn_player(p, delta)


func _burn_player(p: Node3D, delta: float) -> void:
	var at: Vector3 = p.global_position
	var inside: bool = not p.dead and Vector2(at.x - spot.x, at.z - spot.z).length() <= RADIUS \
			and at.y - spot.y < SAFE_HEIGHT
	if not inside:
		_in.erase(p)
		return
	if "slowed_left" in p:
		p.slowed_left = maxf(p.slowed_left, SLOW_LINGER)
	var before: float = _in.get(p, BURN_EVERY - BURN_FIRST)
	var now := before + delta
	_in[p] = now
	if now >= BURN_EVERY:
		_in[p] = now - BURN_EVERY
		if p.has_method("burn"):
			p.burn(1)
		AttackFx.impact(get_parent(), at + Vector3.UP * 0.6, Vector3.UP, COLOR, 1.2)


func _land() -> void:
	_landed = true
	_ball.queue_free()
	get_child(0).queue_free()   # the warning ring
	var pool := _disc(1.0)
	_pool_mat = pool.material_override
	_pool_mat.set_shader_parameter("seed", randf() * 10.0)
	_pool_mat.set_shader_parameter("fill", 0.0)
	add_child(pool)
	pool.global_position = spot + Vector3.UP * 0.05
	_pool_light = OmniLight3D.new()
	_pool_light.light_color = COLOR.lerp(CORE, 0.3)
	_pool_light.omni_range = RADIUS * 2.2
	_pool_light.shadow_enabled = false
	add_child(_pool_light)
	_pool_light.global_position = spot + Vector3.UP * 1.0
	_embers = _make_embers()
	add_child(_embers)
	_embers.global_position = spot + Vector3.UP * 0.1
	AttackFx.impact(get_parent(), spot + Vector3.UP * 0.4, Vector3.UP, CORE, 3.2, true)
	Sound.play_at("fire_burn", spot, -2.0)
	Sound.play_at("ground_slam", spot, -12.0)


func _disc(mode: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/demon_breath.gdshader")
	mat.set_shader_parameter("color", COLOR)
	mat.set_shader_parameter("core", CORE)
	mat.set_shader_parameter("mode", mode)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	return m


## The flying gob: a hot core in a violet glow, a light, and a trail of sparks left behind.
func _make_ball() -> Node3D:
	var ball := Node3D.new()
	ball.top_level = true
	var core := MeshInstance3D.new()
	core.mesh = AttackFx.glow_quad(Color(1.0, 0.8, 0.95), 1.0)
	ball.add_child(core)
	var halo := MeshInstance3D.new()
	halo.mesh = AttackFx.glow_quad(COLOR, 2.6)
	ball.add_child(halo)
	_ball_light = OmniLight3D.new()
	_ball_light.light_color = COLOR
	_ball_light.light_energy = 3.0
	_ball_light.omni_range = 5.0
	ball.add_child(_ball_light)
	var trail := GPUParticles3D.new()
	trail.amount = 60
	trail.lifetime = 0.5
	trail.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 180.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.2
	pm.gravity = Vector3(0, 0.8, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.scale_curve = AttackFx.shrink_curve()
	pm.color_ramp = AttackFx.fade_ramp(CORE)
	trail.process_material = pm
	trail.draw_pass_1 = AttackFx.glow_quad(COLOR, 0.9)
	ball.add_child(trail)
	return ball


## Sparks and wisps rising out of the pool.
func _make_embers() -> GPUParticles3D:
	var e := GPUParticles3D.new()
	e.amount = 70
	e.lifetime = 1.3
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = RADIUS * 0.85
	pm.direction = Vector3.UP
	pm.spread = 15.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 2.4
	pm.gravity = Vector3(0, 0.6, 0)
	pm.scale_min = 0.25
	pm.scale_max = 0.8
	pm.scale_curve = AttackFx.shrink_curve()
	pm.color_ramp = AttackFx.fade_ramp(CORE)
	e.process_material = pm
	e.draw_pass_1 = AttackFx.glow_quad(COLOR, 0.7)
	e.visibility_aabb = AABB(Vector3(-RADIUS, 0, -RADIUS), Vector3(RADIUS * 2, 4, RADIUS * 2))
	return e
