extends "res://scripts/player.gd"
## Lira, the Fairy.
## Circle (action): her spirit leaves the body; the stick now steers the spirit.
## Circle again: her body jumps to where the spirit is (refused if that spot is inside something).
## While the spirit is out it flies in 3D: Cross (jump) = up, Square (use) = down, up to SPIRIT_MAX_UP above
##   where the body stands (no further than Lira could reach herself), so throw / shoulder puzzles still matter.
##   The body only jumps to a spot with floor under it (no teleporting into the air or a pit).
## R1 (back) or after SPIRIT_TIME: the spirit returns and the body stays where it was.
## Bars (layer 1) block bodies only; iron and room walls (layer 3) block the spirit too.
## While the spirit is out, nodes in the group "spirit_only" are visible (spirit sight).
## Cross in the air: a wing flap (up to FLAPS per jump). Cross held while falling: glide.
## A gliding Lira rises in hot air shafts (shaft.gd asks is_gliding()).
## Triangle (gesture): at the exit, the exit gesture; next to Kaya, ride on his shoulder
##   (Triangle or Cross again: hop off). Her frozen body stays safe up there during a spirit walk.

signal spirit_changed(is_out: bool)

const SPIRIT_SPEED := 8.0
const SPIRIT_RANGE := 40.0      ## metres from the body, sideways (room walls are the real limit)
const SPIRIT_TIME := 5.0        ## seconds
const SPIRIT_VSPEED := 4.0      ## m/s up or down
const SPIRIT_MAX_UP := 3.0      ## metres above the spirit's starting height (about her own jump + flaps reach)
const SPIRIT_MAX_DOWN := 1.5    ## metres below it (floors stop it earlier; this only limits flying down into a pit)
const JUMP_GROUND_CHECK := 1.2  ## the body only jumps to a spot with floor within this many metres below
const SPIRIT_LIFT := 0.3        ## the spirit floats this much above the body's feet
const IRON_MASK := 4            ## physics layer 3 = iron and room walls: the spirit can't pass
const LAND_LIFT := 0.1          ## body lands a little above the spot, then falls onto it

const SIGHT_STAYS := 20.0       ## on a phone: seconds what the spirit saw (runes) stays visible after it is back
const FLAPS := 2               ## extra wing beats per jump
const FLAP_HEIGHT := 1.0        ## metres each flap adds
const GLIDE_FALL := 1.5         ## m/s: the fastest she falls while gliding
const SHOULDER_RANGE := 3.0     ## metres from Kaya's centre to climb onto his shoulder
const BOLT_COOLDOWN := 0.8      ## Light Wand (secret scroll 6): seconds between casts
const SPARK_COOLDOWN := 0.6     ## basic attack (L2, no page power): a little light spark

var spirit: CharacterBody3D
var flaps_left := FLAPS
var _spirit_left := 0.0
var _warned := false            ## the 'time is running out' sound played for this spirit walk
var _spirit_base_y := 0.0       ## spirit height when it left the body
var _updraft := 0.0             ## seconds left of riding hot air (shaft.gd refreshes it)
var _sight_left := 0.0          ## seconds left of SIGHT_STAYS


func _ready() -> void:
	super()
	step_length = 0.6
	spirit = _make_spirit()
	add_child(spirit)


func _on_button(button: String) -> void:
	if button == "action":
		if frozen:
			jump_to_spirit()
		else:
			send_spirit()
	elif button == "back":
		if frozen:
			recall_spirit()
	elif button == "jump" and not is_on_floor() and not frozen and not carrier:
		flap()
	elif button == "gesture" and not frozen:
		_triangle()
	else:
		super(button)


func button_word(button: String) -> String:
	if dead:
		return ""
	if speed == 0.0:
		return ""   # her body is still taking shape after a spirit walk (nox_spirit.gd)
	if frozen:   # her spirit is out: the buttons move it
		return {"jump": "t_rise", "use": "t_sink", "action": "t_leap", "back": "t_recall"}.get(button, "")
	match button:
		"jump":
			return super(button) if carrier or is_on_floor() else "t_flap"
		"action":
			return "t_spirit"
		"attack":
			return "t_light" if _can_fight() else ""
		"gesture":
			if not carrier and not together_ready() and _kaya_nearby():
				return "t_shoulder"
	return super(button)


func _triangle() -> void:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.strike_ready(self):   # the final strike: from Kaya's shoulder, so this comes first
			b.gesture(self)
			return
	if carrier:
		carrier.let_go(self)
		return
	for e in get_tree().get_nodes_in_group("exit"):
		if e.ready_to_leave() and e.overlaps_body(self):
			super._on_button("gesture")
			return
	var kaya := _kaya_nearby()
	if kaya:
		kaya.take_rider(self)


func _kaya_nearby() -> Node3D:
	for p in get_tree().get_nodes_in_group("player"):
		if p != self and p.has_method("take_rider"):
			var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
			if d <= SHOULDER_RANGE and absf(p.global_position.y - global_position.y) < 1.5:
				return p
	return null


func _physics_process(delta: float) -> void:
	_updraft = maxf(_updraft - delta, 0.0)
	if _sight_left > 0.0 and not spirit.visible:
		_sight_left -= delta
		if _sight_left <= 0.0:
			get_tree().call_group("spirit_only", "hide")
	if is_gliding():
		launched = false  # taking the wings back from a throw gives her steering again
		velocity.y = maxf(velocity.y, -GLIDE_FALL + GRAVITY * delta)  # super() adds this frame's gravity
	super(delta)
	if launched:
		get_tree().call_group("boss", "comet", self)   # thrown by Kaya into the Demon (demon.gd)
	if is_on_floor():
		flaps_left = FLAPS
	if frozen:
		_move_spirit(delta)
	_loop_sounds()


## Held sounds: wind while gliding, the hot air shaft while it carries her.
func _loop_sounds() -> void:
	if is_gliding():
		Sound.loop_on("glide", "glide_loop", -6.0)
	else:
		Sound.loop_off("glide")
	if _updraft > 0.0:
		Sound.loop_on("vent", "vent_wind_loop", -6.0)
	else:
		Sound.loop_off("vent")


## Light Wand (the Fairy Queen's, secret scroll 6): a bolt of light straight ahead, hurts the Demon
## from afar and breaks crystals.
func use_ability() -> void:
	if ability != "bolt":
		return
	_attack_wait = BOLT_COOLDOWN
	Sound.play("spirit_out", -6.0)
	_cast("bolt")


## Basic attack: a little spark. Hurts the Demon once his shield is down; shot at Kaya it gives him a
## light shield.
func basic_attack() -> void:
	if carrier:
		return
	_attack_wait = SPARK_COOLDOWN
	Sound.play("spirit_out", -12.0)
	_cast("spark")


func _cast(kind: String) -> void:
	play_attack("cast")
	var forward := -global_basis.z
	forward.y = 0.0
	var from := global_position + Vector3.UP * 0.4
	if lock_on and lock_target_node() != null:
		forward = lock_point() - from   # locked on: the light flies to his heart (or chest), up too
	var bolt: Node3D = preload("res://scenes/parts/fairy_bolt.gd").new()
	bolt.caster = self
	bolt.kind = kind
	bolt.direction = forward.normalized()
	get_parent().add_child(bolt)
	bolt.global_position = global_position + Vector3.UP * 0.4 + bolt.direction * 0.5


## One wing beat in the air. Returns false when no flaps are left.
func flap() -> bool:
	if flaps_left <= 0:
		return false
	flaps_left -= 1
	launched = false
	velocity.y = sqrt(2.0 * GRAVITY * FLAP_HEIGHT)
	Sound.play("wing_flap")
	return true


## True while she holds Cross in the air on her way down (or riding hot air).
func is_gliding() -> bool:
	var falling_or_lifted := velocity.y <= 0.5 or _updraft > 0.0
	return not is_on_floor() and not frozen and carrier == null and jump_held() and falling_or_lifted


## Called by a hot air shaft every physics frame she glides inside it.
func ride_updraft(speed: float) -> void:
	_updraft = 0.15
	velocity.y = maxf(velocity.y, speed)


func send_spirit() -> void:
	frozen = true
	_spirit_left = SPIRIT_TIME
	spirit.global_position = global_position + Vector3.UP * SPIRIT_LIFT
	_spirit_base_y = spirit.global_position.y
	spirit.velocity = Vector3.ZERO
	spirit.visible = true
	get_tree().call_group("spirit_only", "show")
	spirit_changed.emit(true)
	Sound.play("spirit_out")
	Sound.loop_on("spirit", "spirit_loop", -8.0)
	_warned = false


func recall_spirit(quiet := false) -> void:
	frozen = false
	spirit.visible = false
	if Settings.touch:
		_sight_left = SIGHT_STAYS   # one player can't look as Lira while walking as Kaya
	else:
		get_tree().call_group("spirit_only", "hide")
	spirit_changed.emit(false)
	Sound.loop_off("spirit")
	if not quiet:
		Sound.play("spirit_return")


## Returns true if the body moved.
func jump_to_spirit() -> bool:
	var target := spirit.global_position + Vector3.UP * (LAND_LIFT - SPIRIT_LIFT)
	if not _is_free(target) or not _has_ground(target):
		target = _free_spot_near(target)
		if target == Vector3.INF:
			Input.start_joy_vibration(device, 0.6, 0.0, 0.2)
			return false
	if carrier:
		carrier.let_go(self)
	global_position = target
	velocity = Vector3.ZERO
	recall_spirit(true)
	Sound.play("body_leap")
	Input.start_joy_vibration(device, 0.3, 0.6, 0.15)
	return true


## While the spirit is out, her camera follows the spirit.
func camera_focus() -> Vector3:
	if frozen:
		return spirit.global_position + Vector3.UP * 0.2
	return super()


func respawn() -> void:
	if frozen:
		recall_spirit()
	super()


func _move_spirit(delta: float) -> void:
	_spirit_left -= delta
	if _spirit_left < 1.2 and not _warned:
		_warned = true
		Sound.play("spirit_time_warning")
	if _spirit_left <= 0.0:
		recall_spirit()
		return
	var stick := move_input()
	spirit.velocity = move_dir(stick) * SPIRIT_SPEED
	var rise := float(jump_held()) - float(_held(JOY_BUTTON_X, "use"))       # Cross up, Square down
	spirit.velocity.y = rise * SPIRIT_VSPEED
	spirit.move_and_slide()
	spirit.global_position.y = clampf(spirit.global_position.y, _spirit_base_y - SPIRIT_MAX_DOWN, _spirit_base_y + SPIRIT_MAX_UP)
	# Keep the spirit within SPIRIT_RANGE of the body, measured sideways only.
	var flat := spirit.global_position - global_position
	flat.y = 0.0
	if flat.length() > SPIRIT_RANGE:
		var edge := global_position + flat.normalized() * SPIRIT_RANGE
		spirit.global_position = Vector3(edge.x, spirit.global_position.y, edge.z)


## The spirit is inside furniture: reform on top of it, or else just beside it.
## Inside iron or a room wall (layer 3) there is no spot: the jump is refused.
func _free_spot_near(pos: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var point := PhysicsPointQueryParameters3D.new()
	point.position = spirit.global_position
	point.collision_mask = IRON_MASK
	if not space.intersect_point(point, 1).is_empty():
		return Vector3.INF  # the spirit itself is inside a wall or iron
	# first choice: the nearest spot on the ground beside the furniture
	# (first pass: ground close below the spirit, so a spirit on a balcony doesn't drop her to the floor)
	for max_drop in [1.5, 30.0]:
		for r in [0.3, 0.6, 0.9, 1.2, 1.6, 2.0, 2.5, 3.0, 3.5]:
			for i in 16:
				var p: Vector3 = pos + Vector3(cos(i * TAU / 16.0), 0.0, sin(i * TAU / 16.0)) * r
				if not _is_free(p):
					continue
				var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * max_drop, collision_mask, [get_rid()]))
				if down and _is_free(down.position + Vector3.UP * LAND_LIFT):
					return down.position + Vector3.UP * LAND_LIFT
	# last resort: on top of it
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos, collision_mask, [get_rid()]))
	if hit and _is_free(hit.position + Vector3.UP * LAND_LIFT):
		return hit.position + Vector3.UP * LAND_LIFT
	return Vector3.INF


## 1 at the start of a spirit walk, 0 when the time is up (for the countdown ring).
func spirit_fraction() -> float:
	return clampf(_spirit_left / SPIRIT_TIME, 0.0, 1.0) if frozen else 0.0


## True if there is floor within JUMP_GROUND_CHECK below `pos`.
func _has_ground(pos: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.2, pos + Vector3.DOWN * JUMP_GROUND_CHECK, collision_mask)
	q.exclude = [get_rid()]
	return not get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## True if Lira's collision shape fits at `pos` without touching anything solid.
func _is_free(pos: Vector3) -> bool:
	var col: CollisionShape3D = $Collision
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = col.shape
	query.transform = Transform3D(Basis(), pos + col.position)
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


# shortcut: the spirit is built in code from Lira's mesh; swap for Person 3's spirit model later.
func _make_spirit() -> CharacterBody3D:
	var s := CharacterBody3D.new()
	s.name = "Spirit"
	s.top_level = true
	s.visible = false
	s.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	s.collision_layer = 0
	s.collision_mask = IRON_MASK

	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.15
	shape.shape = sphere
	s.add_child(shape)

	var body_mesh: MeshInstance3D = $Mesh
	var mesh := MeshInstance3D.new()
	mesh.mesh = body_mesh.mesh
	mesh.position = body_mesh.position - Vector3.UP * SPIRIT_LIFT
	var glow := StandardMaterial3D.new()
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(0.6, 0.9, 1.0, 0.45)
	glow.emission_enabled = true
	glow.emission = Color(0.5, 0.85, 1.0)
	glow.emission_energy_multiplier = 2.0
	mesh.material_override = glow
	s.add_child(mesh)

	var light := OmniLight3D.new()  # the spirit lights dark rooms (the cellar)
	light.light_color = Color(0.6, 0.9, 1.0)
	light.omni_range = 4.0
	s.add_child(light)
	return s
