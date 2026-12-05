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
## L2 (attack): heavy swinging punches, right, left, right (glb clips haymaker_R/L). Every swing counts, hit
##   or miss: after the third his hands fill with shock waves (charge, CHARGE_TIME seconds). The next L2 is
##   the clap: straight arms slam the palms together and a wave runs forward (scenes/parts/fx/kaya_power.gd)
##   hitting the Demon, crystals and cracked pieces in its arc. Steel Gloves (scroll 5) only hit harder.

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
const SWING_COOLDOWN := 0.95  ## seconds before the next L2 (the swing itself lasts 1.33 s)
const SWING_HIT := 0.6        ## seconds from the press to the fist landing (frame 18 of haymaker_R/L)
const SWING_TRAIL := 0.47     ## the fist starts its drive
const SWING_BUSY := 0.85      ## seconds he stands his ground while swinging
const COMBO_GAP := 2.0        ## swings closer than this chain; the third one hits harder and charges him
const CHARGE_DELAY := 0.55    ## after the third swing lands, his hands start to fill
const CHARGE_TIME := 4.0      ## seconds the power waits for the clap
const CLAP_HIT := 0.633       ## seconds from the press to the palms meeting (frame 19 of clap)
const CLAP_COOLDOWN := 1.4
const CLAP_BUSY := 1.2
const CLAP_REACH_UP := 4.5    ## the wave hits things up to this high above his feet
const GATE_GRIP := 0.5        ## seconds from bending down to the gate starting to rise (lift_gate frame 15)
const IronGate := preload("res://scenes/parts/iron_gate.gd")   ## a gate or the chandelier cage (not the Demon's sword)
const LIGHT_TIME := 8.0       ## seconds Lira's light shield lasts on him (her spark hits him)

var held: Node3D = null
var rider: Node3D = null      ## Lira on his shoulder
var _rider_mask := 1          ## her collision mask before she climbed up (rooms may give her extra layers)
var bracing: Node3D = null    ## the iron gate he is holding up
var _slamming := false
var _marker: MeshInstance3D
var _held_layers := Vector2i.ZERO
var combo := 0                ## swings in the current combo (1..3)
var _last_jab := -10.0
var charged := false          ## his hands are full of power: the next L2 claps
var charge_left := 0.0
var _busy := 0.0              ## seconds he stands still (a swing or the clap)
var _power: KayaPower         ## scenes/parts/fx/kaya_power.gd: the punch, charge and clap effects
var _clap_hit := {}           ## what the current clap wave already hit
var _clap_kind := "clap"
var _feet := {}               ## "R"/"L" -> BoneAttachment3D on the foot (where the dust and the dent go)
var light_time := 0.0         ## seconds of Lira's light shield left
var _shield: Node3D           ## scenes/parts/light_shield.gd


func _ready() -> void:
	super()
	step_length = 2.2
	_marker = _make_marker()
	add_child(_marker)
	_shield = preload("res://scenes/parts/light_shield.gd").new()   # Lira's light shield, a bubble of light
	add_child(_shield)
	var anim := get_node_or_null("Animator")
	if anim and anim.has_signal("footstep"):
		footfalls = true
		anim.footstep.connect(_on_footstep)
	var sk: Skeleton3D = find_child("Skeleton3D", true, false)
	if sk:
		for side in ["R", "L"]:
			var foot := BoneAttachment3D.new()
			foot.bone_name = "foot_" + side
			sk.add_child(foot)
			_feet[side] = foot
		_power = KayaPower.new()
		add_child(_power)
		_power.setup(sk, _height())
		_power.wave.connect(_on_wave)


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
	_busy = maxf(_busy - delta, 0.0)
	if charged:
		charge_left -= delta
		if charge_left <= 0.0 or dead:
			_set_charged(false)   # the power fades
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


## Basic attack (L2): a heavy swinging punch, right, left, right; the third charges his hands and the next
## press claps. Hurts the Demon only while he is dazed (demon.gd struck()); Steel Gloves hit harder.
func basic_attack() -> void:
	if held or bracing:
		return
	if charged:
		clap_attack()
		return
	var now := Time.get_ticks_msec() / 1000.0
	combo = combo + 1 if now - _last_jab < COMBO_GAP and combo < 3 else 1
	_last_jab = now
	_attack_wait = SWING_COOLDOWN
	_busy = SWING_BUSY
	var side := "L" if combo == 2 else "R"
	var big := combo == 3
	_anim_move("haymaker_" + side)
	Sound.play("throw", -4.0 if big else -8.0)
	_later(SWING_TRAIL, func() -> void:
		if _power:
			_power.trail(side))
	_later(SWING_HIT, func() -> void: _swing_lands(side, big))
	if big:
		combo = 0
		_later(SWING_HIT + CHARGE_DELAY, func() -> void:
			if not dead and not held and not bracing:
				_anim_move("charge")
				_set_charged(true))


## The fist lands: the Demon (in reach), the crystals in front of him, the effects and the hit-stop.
func _swing_lands(side: String, big: bool) -> void:
	if dead:
		return
	var steel := ability == "punch" and equipped
	var kind := "punch" if steel else ("jab3" if big else "jab")
	for b: Node3D in get_tree().get_nodes_in_group("boss"):
		if Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length() <= PUNCH_REACH:
			b.struck(self, kind)
	_hit_crystals()
	if _power:
		_power.punch(side, _facing(), big or steel)
	Input.start_joy_vibration(device, 0.5 if big else 0.3, 0.6 if big else 0.35, 0.15)


## The clap: straight arms slam the palms together; the wave (kaya_power.gd) does the hitting in _on_wave.
func clap_attack() -> void:
	_set_charged(false)
	combo = 0
	_attack_wait = CLAP_COOLDOWN
	_busy = CLAP_BUSY
	_clap_hit.clear()
	_clap_kind = "clap_power" if ability == "punch" and equipped else "clap"
	_anim_move("clap")
	Sound.play("throw", -2.0)
	_later(CLAP_HIT, func() -> void:
		if not dead and _power:
			_power.clap(_facing())
			Input.start_joy_vibration(device, 1.0, 1.0, 0.4))


## The clap wave's front reached `radius`: everything in its arc it has not hit yet takes the blow.
func _on_wave(origin: Vector3, forward: Vector3, radius: float) -> void:
	for b: Node3D in get_tree().get_nodes_in_group("boss"):
		if _in_wave(b, origin, forward, radius, 1.7):
			b.struck(self, _clap_kind)
	for c: Node3D in get_tree().get_nodes_in_group("crystal") + get_tree().get_nodes_in_group("smashable"):
		if _in_wave(c, origin, forward, radius, 0.5):
			if c.has_method("hit_by"):
				c.hit_by(self)
			elif c.has_method("smash"):
				c.smash()


func _in_wave(n: Node3D, origin: Vector3, forward: Vector3, radius: float, size: float) -> bool:
	if not is_instance_valid(n) or _clap_hit.has(n) or not n.is_inside_tree():
		return false
	var to := Vector2(n.global_position.x - origin.x, n.global_position.z - origin.z)
	var up := n.global_position.y - origin.y
	if to.length() - size > radius or up < -1.5 or up > CLAP_REACH_UP:
		return false
	if to.length() > size and absf(rad_to_deg(Vector2(forward.x, forward.z).angle_to(to))) > KayaPower.ARC_DEG:
		return false
	_clap_hit[n] = true
	return true


func _set_charged(on: bool) -> void:
	charged = on
	charge_left = CHARGE_TIME if on else 0.0
	var anim := get_node_or_null("Animator")
	if anim:
		anim.charged = on
	if _power:
		_power.charge(on)


## Plays one of Kaya's fighting clips (kaya.glb: haymaker_R/L, charge, clap).
func _anim_move(key: String) -> void:
	var anim := get_node_or_null("Animator")
	if anim and anim.has_method("play_move"):
		anim.play_move(key)


func _later(time: float, f: Callable) -> void:
	get_tree().create_timer(time, false).timeout.connect(f)


## He plants his feet while a swing or the clap plays.
func move_input() -> Vector2:
	return Vector2.ZERO if _busy > 0.0 else super()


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


## Steel Gloves (the old Giant King's, secret scroll 5): the same swings and clap, only harder
## (_swing_lands / clap_attack read `ability`).
func use_ability() -> void:
	if ability != "punch":
		return
	basic_attack()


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
			var anim := get_node_or_null("Animator")
			if gate is IronGate and anim and anim.has_method("hold_gate") and anim._names.has("lift_gate"):
				_face_gate(gate)
				anim.hold_gate(true)   # squats, grips the bottom bar...
				_later(GATE_GRIP, func() -> void:
					if bracing == gate:
						gate.hold()   # ...and drives it up with his legs
						_giant_step(0.8))
			else:
				gate.hold()
			Input.start_joy_vibration(device, 0.4, 0.6, 0.3)
			Sound.loop_on("brace", "hold_gate", -4.0)
			return true
	return false


func stop_bracing() -> void:
	if bracing:
		bracing.release()
	var anim := get_node_or_null("Animator")
	if anim and anim.has_method("hold_gate"):
		anim.hold_gate(false)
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


func throw_held() -> void:
	if not held:
		return
	var v := throw_velocity()
	var thing := _release()
	thing.launch(v)
	Input.start_joy_vibration(device, 0.5, 0.8, 0.2)
	Sound.play("throw")
	if thing.is_in_group("player"):
		get_tree().call_group("polish", "quip", "throw_lira")   # scripts/polish.gd: Lira has words about it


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
	get_tree().call_group("polish", "hit_stop", 0.06)   # scripts/polish.gd: the pound lands
	_giant_step(GIANT_LAND_POWER)                       # the ground shakes, dust flies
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


## A foot of the walk / push clip landed: the giant's stomp where that foot is.
func _on_footstep(side: String) -> void:
	if not is_on_floor() or dead or carrier:
		return
	var pace := Vector2(velocity.x, velocity.z).length()
	if pace < 0.3:
		return
	var foot: Node3D = _feet.get(side)
	Sound.play("step_" + voice(), -4.0)
	if Sound.surface != "":   # stone, grass or marble underfoot (scripts/polish.gd SURFACES)
		Sound.play("surf_" + Sound.surface, -3.0)
	_giant_step(clampf(pace / speed, 0.35, 1.4) * (0.45 if crouching() else 1.0), foot.global_position if foot else Vector3.INF)


## Turns him square to the gate's bars, facing them.
func _face_gate(gate: Node3D) -> void:
	var local := gate.to_local(global_position)
	var normal := gate.global_basis.z.normalized() * (1.0 if local.z < 0.0 else -1.0)
	look_at(global_position + Vector3(normal.x, 0.0, normal.z), Vector3.UP)
