extends "res://scripts/player.gd"
## Kaya, the Giant.
## Square (use): lift the nearest crate or Lira over his head; Square again puts it down in front.
##   With nothing to lift nearby, Square pulls levers / takes pages like everyone else.
## Circle (action) while lifting: throw it on a fixed arc toward the stick (or where he faces).
##   A marker on the ground shows where it will land.
## R1 (back): ground pound. On the ground: a shockwave that smash()es cracked pieces and
##   crystals within POUND_RADIUS. In the air: he slams down first, then pounds on landing.
## Circle next to an iron gate (hands empty): brace, he holds the gate up and can't move;
##   Circle again lets go. Lira can ride on his shoulder (lira.gd asks take_rider()).

const LIFT_RANGE := 3.2       ## metres from Kaya's centre to something he can lift
const HOLD_HEIGHT := 5.3      ## held things sit this high above his feet
const THROW_FORWARD := 7.0    ## m/s along the ground
const THROW_UP := 12.0        ## m/s upward: the arc peaks about 3.6 m above his head
const POUND_RADIUS := 4.0
const POUND_REACH_UP := 2.5   ## pieces higher than this above his feet are out of reach
const SLAM_SPEED := 25.0
const ARC_MASK := 5           ## layers 1 + 3: what a thrown thing lands on
const SHOULDER_HEIGHT := 5.0  ## Lira rides this high above his feet
const SHOULDER_FORWARD := 0.8 ## and this far in front of his centre, so she reaches walls
const BRACE_REACH := 2.6      ## metres from the gate's plane where he can grab it
const PUNCH_REACH := 4.5      ## Steel Gloves (secret scroll 5): how close the Demon's centre must be
const PUNCH_COOLDOWN := 0.6
const JAB_COOLDOWN := 0.3     ## basic attack (L2, no page power): seconds between jabs
const COMBO_GAP := 0.8        ## jabs closer than this chain into a combo; the third one hits harder
const LIGHT_TIME := 8.0       ## seconds Lira's light shield lasts on him (her spark hits him)

var held: Node3D = null
var rider: Node3D = null      ## Lira on his shoulder
var _rider_mask := 1          ## her collision mask before she climbed up (rooms may give her extra layers)
var bracing: Node3D = null    ## the iron gate he is holding up
var _slamming := false
var _marker: MeshInstance3D
var _held_layers := Vector2i.ZERO
var combo := 0                ## jabs in the current combo (1..3)
var _last_jab := -10.0
var light_time := 0.0         ## seconds of Lira's light shield left
var _shield: Node3D           ## scenes/parts/light_shield.gd


func _ready() -> void:
	super()
	step_length = 2.2
	_marker = _make_marker()
	add_child(_marker)
	_shield = preload("res://scenes/parts/light_shield.gd").new()   # Lira's light shield, a bubble of light
	add_child(_shield)


func _on_button(button: String) -> void:
	match button:
		"use":
			if bracing:
				return
			if held:
				drop_held()
			elif not lift_nearest():
				super(button)
		"action":
			if held:
				throw_held()
			elif bracing:
				stop_bracing()
			else:
				brace()
		"back":
			if not bracing:
				ground_pound()
		"gesture":
			if bracing:
				get_tree().call_group("boss", "gesture", self)   # a gate in a room, or the Demon's sword
			else:
				super(button)
		_:
			super(button)


func _physics_process(delta: float) -> void:
	super(delta)
	light_time = maxf(light_time - delta, 0.0)
	_shield.tick(light_time)
	if light_time <= 0.0 and _shield.is_up():
		_shield.drop()   # ran out
	if _slamming and is_on_floor():
		_slamming = false
		_pound_now()
	if held:
		if not is_instance_valid(held):
			held = null
		else:
			held.global_position = global_position + Vector3.UP * HOLD_HEIGHT
			if held is CharacterBody3D:
				held.velocity = Vector3.ZERO
	if rider:
		rider.global_position = global_position + Vector3.UP * SHOULDER_HEIGHT + _facing() * SHOULDER_FORWARD
		rider.velocity = Vector3.ZERO
	_marker.visible = held != null
	if held:
		_marker.global_position = landing_point()


## Lifts the nearest crate or Lira. Returns false if nothing is in reach.
func lift_nearest() -> bool:
	var best: Node3D = null
	var best_d := LIFT_RANGE
	var candidates := get_tree().get_nodes_in_group("liftable") + get_tree().get_nodes_in_group("player")
	for c: Node3D in candidates:
		if c == self or not c.visible or c == rider or (c.is_in_group("player") and c.frozen):
			continue  # not Lira on his shoulder, nor Lira with her spirit out
		var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
		if d < best_d and absf(c.global_position.y - global_position.y) < 2.0:
			best = c
			best_d = d
	if best == null:
		return false
	held = best
	_held_layers = Vector2i(best.collision_layer, best.collision_mask)
	best.collision_layer = 0
	best.collision_mask = 0
	if best.is_in_group("player"):
		best.carrier = self
		best.launched = false
	else:
		best.set_physics_process(false)
	Input.start_joy_vibration(device, 0.2, 0.3, 0.1)
	Sound.play("lift")
	return true


## Steel Gloves (the old Giant King's, secret scroll 5): a close punch that hurts the Demon and breaks crystals.
## Basic attack: jab, jab, heavy jab. Hurts the Demon only while he is dazed (demon.gd struck()).
func basic_attack() -> void:
	if held or bracing:
		return
	var now := Time.get_ticks_msec() / 1000.0
	combo = combo + 1 if now - _last_jab < COMBO_GAP and combo < 3 else 1
	_last_jab = now
	_attack_wait = JAB_COOLDOWN if combo < 3 else PUNCH_COOLDOWN
	play_attack("heavy" if combo == 3 else "punch", "L" if combo == 2 else "R")   # right, left, right
	Sound.play("throw", -3.0 if combo == 3 else -9.0)
	for b: Node3D in get_tree().get_nodes_in_group("boss"):
		if Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length() <= PUNCH_REACH:
			b.struck(self, "jab3" if combo == 3 else "jab")
	_hit_crystals()


## A punch in front of him hits the crystals there (crystal.gd: only a giant's crystal breaks for him).
func _hit_crystals() -> void:
	for c: Node3D in get_tree().get_nodes_in_group("crystal"):
		if c.global_position.distance_to(global_position + _facing() * 1.5) < 2.5:
			c.hit_by(self)


## Solidarity: Lira's spark gives him a light shield. It takes one Demon hit for him, and while it
## glows his punches hit harder (demon.gd).
func light_up() -> void:
	if light_time <= 0.0:
		Sound.play("spirit_out", -4.0)
		_shield.raise()
	light_time = LIGHT_TIME


## A Demon hit: the light shield takes it instead of him (returns true), once.
func absorb_hit() -> bool:
	if light_time <= 0.0:
		return false
	light_time = 0.0
	_shield.shatter()
	Sound.play("crystal_shield_hit")
	Input.start_joy_vibration(device, 0.6, 0.6, 0.3)
	return true


func use_ability() -> void:
	if ability != "punch" or held or bracing:
		return
	_attack_wait = PUNCH_COOLDOWN
	play_attack("heavy")
	Sound.play("throw", -2.0)
	for b: Node3D in get_tree().get_nodes_in_group("boss"):
		if Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length() <= PUNCH_REACH:
			b.struck(self, "punch")
	_hit_crystals()


## Lira climbs onto his shoulder.
func take_rider(p: Node3D) -> void:
	if rider or held == p:
		return
	rider = p
	p.carrier = self
	Sound.play("lift", -8.0)
	p.launched = false
	_rider_mask = p.collision_mask
	p.collision_mask = 0              # she passes through walls up there...
	add_collision_exception_with(p)   # ...and Kaya doesn't bump into her; levers still see her


## Lira hops off (his hands or his shoulder).
func let_go(p: Node3D) -> void:
	if p == held:
		drop_held()
	elif p == rider:
		rider = null
		p.carrier = null
		p.collision_mask = _rider_mask
		remove_collision_exception_with(p)
		p.global_position = global_position + _facing().cross(Vector3.UP) * 2.0 + Vector3.UP * 0.2


## Grabs the iron gate he stands next to and holds it up. Returns false if none is in reach.
func brace() -> bool:
	for gate: Node3D in get_tree().get_nodes_in_group("iron_gate"):
		if gate.can_brace(global_position):
			bracing = gate
			frozen = true
			gate.hold()
			Input.start_joy_vibration(device, 0.4, 0.6, 0.3)
			Sound.loop_on("brace", "hold_gate", -4.0)
			return true
	return false


func stop_bracing() -> void:
	if bracing:
		bracing.release()
	bracing = null
	frozen = false
	Sound.loop_off("brace")


## Puts the held thing down in front of Kaya (or lets Lira hop off).
func drop_held() -> void:
	if not held:
		return
	var spot := _free_drop_spot(held)
	var thing := _release()
	thing.global_position = spot


func throw_held() -> void:
	if not held:
		return
	var v := throw_velocity()
	var thing := _release()
	thing.launch(v)
	Input.start_joy_vibration(device, 0.5, 0.8, 0.2)
	Sound.play("throw")


## A place beside Kaya where the held thing fits (not inside a wall or crate); tries in front, then around.
func _free_drop_spot(thing: Node3D) -> Vector3:
	var shape_node: CollisionShape3D = null
	for child in thing.get_children():
		if child is CollisionShape3D:
			shape_node = child
			break
	var front := _facing()
	var tries: Array[Vector3] = []
	for dist in [2.6, 2.0, 3.4]:
		for angle in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
			tries.append(global_position + front.rotated(Vector3.UP, angle) * dist + Vector3.UP * 0.2)
	if shape_node == null:
		return tries[0]
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape_node.shape
	query.collision_mask = ARC_MASK
	query.exclude = [get_rid(), thing.get_rid()]
	for spot in tries:
		query.transform = Transform3D(Basis(), spot + shape_node.position + Vector3.UP * 0.05)
		if get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return spot
	return tries[0]


## The fixed arc: toward the stick, or where Kaya faces when the stick is still.
func throw_velocity() -> Vector3:
	var dir := move_dir(move_input())
	if dir.length() < 0.1:
		dir = _facing()
	return dir.normalized() * THROW_FORWARD + Vector3.UP * THROW_UP


## Where a throw right now would land: steps along the arc until it hits something.
func landing_point() -> Vector3:
	var space := get_world_3d().direct_space_state
	var p := global_position + Vector3.UP * HOLD_HEIGHT
	var v := throw_velocity()
	var step := 0.05
	for i in 80:
		var next := p + v * step
		v.y -= GRAVITY * step
		var query := PhysicsRayQueryParameters3D.create(p, next, ARC_MASK, [get_rid()])
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			return hit.position + Vector3.UP * 0.05
		p = next
	return p


func ground_pound() -> void:
	if held:
		return
	if is_on_floor():
		_pound_now()
	else:
		_slamming = true
		velocity.y = -SLAM_SPEED


## Smashes every cracked piece / crystal near his feet. Returns how many broke.
func _pound_now() -> int:
	var count := 0
	for s: Node3D in get_tree().get_nodes_in_group("smashable"):
		var flat := Vector2(s.global_position.x - global_position.x, s.global_position.z - global_position.z).length()
		var up := s.global_position.y - global_position.y
		if flat <= POUND_RADIUS and up > -1.5 and up <= POUND_REACH_UP:
			if s.has_method("hit_by"):
				s.hit_by(self)   # a crystal: only a giant's crystal breaks for Kaya
			else:
				s.smash()
			count += 1
	_shockwave()
	get_tree().call_group("boss", "pounded", global_position)
	Input.start_joy_vibration(device, 0.9, 1.0, 0.3)
	Sound.play("ground_slam")
	return count


func _release() -> Node3D:
	var thing := held
	held = null
	thing.collision_layer = _held_layers.x
	thing.collision_mask = _held_layers.y
	if thing.is_in_group("player"):
		thing.carrier = null
	else:
		thing.set_physics_process(true)
	return thing


func _facing() -> Vector3:
	var f := -global_basis.z
	f.y = 0.0
	return f.normalized()


# shortcut: the marker and shockwave are plain shapes; Person 3/5 can swap in nicer effects.
func _make_marker() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.8
	disc.bottom_radius = 0.8
	disc.height = 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.85, 0.2, 0.6)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = mat
	m.mesh = disc
	m.top_level = true
	m.visible = false
	return m


func _shockwave() -> void:
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.9, 0.7, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = mat
	ring.mesh = disc
	ring.top_level = true
	add_child(ring)
	ring.global_position = global_position + Vector3.UP * 0.05
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(POUND_RADIUS, 1, POUND_RADIUS), 0.3)
	tw.tween_callback(ring.queue_free)
