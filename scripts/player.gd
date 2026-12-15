extends CharacterBody3D
## Shared by Kaya and Lira: movement, jump, buttons. Each character's own moves live in
## kaya.gd / lira.gd, which extend this script and override _on_button().
## `device` picks the controller: 0 = first PS controller plugged in, 1 = second.
## Keyboard fallback for testing without controllers (see KEYS).
## Movement is relative to the player's own camera: camera_rig.gd writes view_yaw every frame.

@export var device := 0
@export var speed := 4.0            ## metres per second
@export var jump_height := 1.0      ## metres
@export var can_push_heavy := false ## Kaya: true. Pushes crates, counts as "heavy"
@export var camera_distance := 4.0  ## metres the split-screen camera sits behind
@export var focus_height := 1.0     ## the camera looks at this height above the feet
@export var camera_fov := 70.0      ## the split-screen camera's field of view (degrees)
@export var step_length := 1.2      ## metres walked between two footstep sounds

const GRAVITY := 20.0
const DEADZONE := 0.2
const FALL_LIMIT := -10.0           ## below this height the character respawns
const TURN_SPEED := 12.0            ## how fast the body turns to face where it walks
const RUN_FACTOR := 1.6             ## speed while running (R2 / L3)
const CROUCH_FACTOR := 0.4          ## speed while crouching (L1)
const COYOTE_TIME := 0.12          ## seconds after walking off an edge when jump still works
const JUMP_BUFFER := 0.15          ## seconds a jump press waits for the feet to touch the ground
const GIANT_LAND_POWER := 2.2      ## Kaya landing from a jump shakes this much harder than a step
const GIANT_CREAK_CHANCE := 0.3     ## share of Kaya's steps that also make the floorboards creak
const DEATH_TIME := 1.2             ## shortest wait before the room restarts after a death
const DEATH_HOLD := 0.5             ## extra seconds on the last frame of the death animation
## PS button -> action name. Cross = A, Circle = B, Square = X, Triangle = Y in Godot's naming.
## Touchpad (restart) and Options (pause) are handled by main.gd for both players.
## Held, not pressed: L1 = crouch, R2 or L3 = run (see crouching() / running()).
## Share (Create on PS5): this player gives up and dies; the room starts over after the death animation.
## L2: use the equipped weapon / spell (learned from pages 5 and 6). D-pad right: equip / unequip it.
const BUTTONS := {
	JOY_BUTTON_A: "jump",
	JOY_BUTTON_B: "action",
	JOY_BUTTON_X: "use",
	JOY_BUTTON_Y: "gesture",
	JOY_BUTTON_BACK: "die",
	JOY_BUTTON_DPAD_RIGHT: "equip",
	JOY_BUTTON_RIGHT_SHOULDER: "back",
	JOY_BUTTON_RIGHT_STICK: "lock",   ## R3: lock the camera onto the Demon (boss fight)
}
const KEYS := [
	{"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
		"jump": KEY_SPACE, "action": KEY_E, "back": KEY_Q, "use": KEY_F, "gesture": KEY_R,
		"crouch": KEY_C, "run": KEY_SHIFT, "die": KEY_K, "attack": KEY_G, "equip": KEY_T, "lock": KEY_V},
	{"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN,
		"jump": KEY_ENTER, "action": KEY_PERIOD, "back": KEY_COMMA, "use": KEY_SLASH, "gesture": KEY_M,
		"crouch": KEY_N, "run": KEY_B, "die": KEY_O, "attack": KEY_P, "equip": KEY_U, "lock": KEY_I},
]

## While frozen the body ignores the stick and jump (Lira's body while her spirit is out).
var frozen := false
## A phone's one player is playing the other character: this one waits, and the Demon leaves them alone.
var waiting := false
## Two phones: this character is played on the other one (net.gd moves them and presses their buttons).
var remote := false
## A mini game this player is in (scenes/parts/tug.gd): it gets every button press instead of the character.
var minigame: Node = null
## Fell into a pit or off the world: the death pose plays, then the room starts over.
var dead := false
## The weapon / spell this player has learned ("" = none yet; Kaya: "punch", Lira: "bolt").
var ability := ""
## Whether it is equipped (shown in the slot on the right of this player's screen).
var equipped := true
var _attack_wait := 0.0
var _l2_held := false
var _swing: Node                    ## scenes/characters/arm_swing.gd on the model's skeleton
const GESTURES := ["nod", "nod", "fistbump", "fistbump", "fistbump", "highfive", "highfive", "nod", "highfive"]   ## per room
const GESTURE_HOP := 1.2             ## metres Lira hops for the high five
var _weapon: Node3D                 ## the weapon in the hands while the ability is learned
var _push_left := 0.0               ## seconds the push pose stays after the last shove
var lock_on := false                ## R3: the camera follows the Demon, attacks aim at him
## Health, only in the boss fight (demon.gd calls set_health()): 0 = none, one hit kills, as everywhere else.
var hp := 0
var max_hp := 0
var _hurt_left := 0.0               ## seconds of not being hurt again after a hit (the model blinks)
const HURT_GRACE := 1.3
const KNOCKBACK := 9.0              ## m/s away from the hit
var slowed_left := 0.0              ## seconds left walking at SLOW_FACTOR (the Demon's breath fire, demon_breath.gd)
const SLOW_FACTOR := 0.5
signal health_changed(hp: int, max_hp: int)
const PUSH_HOLD := 0.2
## The camera's turn around the vertical axis; stick up walks away from the camera.
var view_yaw := 0.0
## Set by Kaya while he holds this player over his head or carries her on his shoulder;
## the body then just follows him.
var carrier: Node3D = null
## True after being thrown: the body keeps its flying speed until it lands or takes control.
var launched := false
var _spawn: Vector3
var _jump_queued := false
var _squash_tween: Tween
var _coyote := 0.0                  ## seconds left to jump after leaving the ground
var _buffer := 0.0                  ## seconds a jump press is still waiting to happen
var _step_walked := 0.0
var _was_in_air := false
var footfalls := false            ## Kaya: the walk clip's footfalls (kaya_anim.gd footstep) make the steps, not distance
var _fall_speed := 0.0


func _ready() -> void:
	_spawn = global_position
	add_to_group("player")
	if can_push_heavy:
		add_to_group("heavy")  # presses heavy plates, breaks fragile floors
	var sk: Skeleton3D = find_child("Skeleton3D", true, false)
	if sk:
		_swing = preload("res://scenes/characters/arm_swing.gd").new()
		sk.add_child(_swing)
		_swing.struck.connect(_on_struck)
	if ability != "":
		_make_weapon()


func _process(delta: float) -> void:
	_blink(delta)
	if _weapon:
		_weapon.visible = equipped and not dead and visible


func _unhandled_input(event: InputEvent) -> void:
	var button := ""
	if event is InputEventJoypadButton and event.device == device and event.pressed:
		button = BUTTONS.get(event.button_index, "")
	elif event is InputEventKey and event.pressed and not event.echo and device < KEYS.size():
		for name: String in ["jump", "action", "back", "use", "gesture", "die", "attack", "equip", "lock"]:
			if event.physical_keycode == KEYS[device][name]:
				button = name
	if button != "" and minigame:
		minigame.pressed(self, button)
	elif button != "":
		_on_button(button)


## Override in kaya.gd / lira.gd for character moves; call super(button) to keep jumping and using.
func _on_button(button: String) -> void:
	if carrier and button == "jump":
		carrier.let_go(self)  # hop off Kaya's hands or shoulder
	elif button == "jump" and not frozen:
		_jump_queued = true
	elif button == "use" and not frozen:
		get_tree().call_group("usable", "try_use", self)
	elif button == "gesture" and not frozen:
		get_tree().call_group("exit", "gesture", self)
		get_tree().call_group("boss", "gesture", self)
	elif button == "lock":
		lock_on = not lock_on and lock_target_node() != null
		Sound.play("ui_click", -8.0)
	elif button == "die":
		die()
	elif button == "equip":
		toggle_equip()
	elif button == "attack" and not frozen and not dead and _attack_wait <= 0.0:
		_face_lock()
		if ability != "" and equipped:
			use_ability()      # the page power: the strong attack
		else:
			basic_attack()     # everyone can fight, pages or not


## The exit gesture, warmer room by room (main.gd ROOM_END_SOUNDS has the matching sounds): a cold nod
## in rooms 1-2, a fist bump in rooms 3-5, a high five in rooms 6-7. Both turn to face each other;
## for the high five Kaya bends down and Lira hops up to his hand (scenes/characters/arm_swing.gd).
func play_gesture() -> void:
	var kind: String = GESTURES[clampi(_room_number(), 0, GESTURES.size() - 1)]
	var partner := _partner()
	if partner == null or kind == "nod":
		if _swing:
			_swing.swing("nod")
		return
	var to := partner.global_position - global_position
	to.y = 0.0
	if to.length() > 0.1:
		create_tween().tween_property(self, "rotation:y", rotation.y + wrapf(atan2(-to.x, -to.z) - rotation.y, -PI, PI), 0.15)
	if kind == "highfive" and not can_push_heavy and is_on_floor():
		velocity.y = sqrt(2.0 * GRAVITY * GESTURE_HOP)   # little Lira hops up to meet his hand
	var their_height: float = partner._height()
	var reach_up := their_height * (0.75 if kind == "highfive" else 0.45)
	if kind == "highfive" and can_push_heavy:
		reach_up = their_height + GESTURE_HOP   # down to where Lira's hand will be at the top of her hop
	if _swing:
		_swing.swing(kind, "R", partner.global_position + Vector3.UP * reach_up)


func _partner() -> Node3D:
	for p in get_tree().get_nodes_in_group("player"):
		if p != self and not p.dead:
			return p
	return null


## Which room this is (0 = the first), from the game (main.gd); 0 without one (tests, test rooms).
func _room_number() -> int:
	var game := get_tree().get_first_node_in_group("hud")
	return int(game.get("room_index")) if game and game.get("room_index") != null else 0



## The word on the phone's button for this action right now (a Settings text key), "" = it does nothing
## now, so the button hides (scripts/touch.gd). kaya.gd / lira.gd add their own moves.
func button_word(button: String) -> String:
	match button:
		"jump":
			return "t_get_off" if carrier else "t_jump"
		"use":
			return "t_use"
		"gesture":
			return "t_together" if together_ready() else ""
		"lock":
			return "" if lock_target_node() == null else ("t_unlock" if lock_on else "t_lock")
	return ""


## Both are in place for a move they make together: the room's exit, or the King's open heart.
func together_ready() -> bool:
	for e in get_tree().get_nodes_in_group("exit"):
		if e.ready_to_leave() and e.overlaps_body(self):
			return true
	return get_tree().get_nodes_in_group("boss").any(func(b: Node) -> bool: return b.strike_ready(self))


## Fighting makes sense here: the Demon is in the room, or there is a new weapon to try.
func _can_fight() -> bool:
	return ability != "" or lock_target_node() != null


## This player's height in metres (the collision capsule).
func _height() -> float:
	var shape: CollisionShape3D = get_node_or_null("Collision")
	return shape.shape.height if shape and shape.shape is CapsuleShape3D else 1.0


func _physics_process(delta: float) -> void:
	_attack_wait = maxf(_attack_wait - delta, 0.0)
	var l2 := Input.get_joy_axis(device, JOY_AXIS_TRIGGER_LEFT) > 0.5   # L2 is an axis, not a button
	if l2 and not _l2_held:
		_on_button("attack")
	_l2_held = l2
	if carrier:
		return
	var dir := move_dir(Vector2.ZERO if frozen else move_input())
	var crouch := crouching() and not frozen
	var run := running() and not crouch and not frozen
	var anim := get_node_or_null("Animator")
	if anim and not dead:
		anim.crouch(crouch and is_on_floor())
		anim.sprint = run
	var pace := speed * (RUN_FACTOR if run else 1.0) * (CROUCH_FACTOR if crouch else 1.0)
	if slowed_left > 0.0:
		slowed_left = maxf(slowed_left - delta, 0.0)
		pace *= SLOW_FACTOR   # wading through the Demon's fire
	if not launched:
		velocity.x = dir.x * pace
		velocity.z = dir.z * pace

	# Forgiving jumps: a press just before landing still jumps when the feet touch (JUMP_BUFFER), and a
	# press just after walking off an edge still jumps (COYOTE_TIME).
	if is_on_floor():
		_coyote = COYOTE_TIME
	else:
		_coyote -= delta
		velocity.y -= GRAVITY * delta
	if _jump_queued:
		_buffer = JUMP_BUFFER
	_jump_queued = false
	if _buffer > 0.0 and _coyote > 0.0:
		velocity.y = sqrt(2.0 * GRAVITY * jump_height)
		Sound.play("jump_" + voice())
		squash(Vector3(0.9, 1.12, 0.9))
		_buffer = 0.0
		_coyote = 0.0
	_buffer = maxf(_buffer - delta, 0.0)

	_fall_speed = maxf(_fall_speed, -velocity.y) if not is_on_floor() else _fall_speed
	move_and_slide()
	if launched and is_on_floor():
		launched = false
	_sounds(delta)
	_push(dir, delta)

	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), TURN_SPEED * delta)
	if global_position.y < FALL_LIMIT:
		die()


func respawn() -> void:
	if carrier:
		carrier.let_go(self)
	global_position = _spawn
	velocity = Vector3.ZERO
	launched = false


## A page taught this player a weapon / spell; it is equipped right away and shows in their hand.
func learn(what: String) -> void:
	ability = what
	equipped = true
	_make_weapon()


## The Demon while the fight is on (lock-on works only then), else null.
func lock_target_node() -> Node3D:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.has_method("fighting") and b.fighting():
			return b
	return null


## Where a locked-on camera and attacks aim: the Demon's open heart, or his chest.
func lock_point() -> Vector3:
	var b := lock_target_node()
	if b == null:
		lock_on = false
		return global_position
	return b.lock_point()


## Locked on: turn to face the Demon before an attack.
func _face_lock() -> void:
	if not lock_on or lock_target_node() == null:
		return
	var to := lock_point() - global_position
	to.y = 0.0
	if to.length() > 0.1:
		rotation.y = atan2(-to.x, -to.z)


## The boss fight gives each player hearts (demon.gd); 0 takes them away again.
func set_health(value: int) -> void:
	max_hp = value
	hp = value
	_hurt_left = 0.0
	health_changed.emit(hp, max_hp)


## A hit from the Demon at `from`: with hearts it costs `amount` of them, throws the player back and
## makes them blink for HURT_GRACE seconds (no new hit meanwhile); without hearts, or at 0, they die.
func hurt(amount: int, from: Vector3) -> void:
	if dead or waiting or _hurt_left > 0.0:
		return
	if max_hp <= 0:
		die()
		return
	hp = maxi(hp - amount, 0)
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		die()
		return
	_hurt_left = HURT_GRACE
	Sound.play("hurt_" + voice())
	get_tree().call_group("polish", "hit_stop", 0.07)       # scripts/polish.gd: the hit lands
	get_tree().call_group("polish", "hurt_flash", self)     # red edges on this player's half
	get_tree().call_group("polish", "quip", voice() + "_hurt")
	if has_method("stop_bracing") and get("bracing") != null:
		call("stop_bracing")   # a hit knocks Kaya's hands off the gate / the sword
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -global_basis.z
	if carrier:
		carrier.let_go(self)
	velocity = away * KNOCKBACK + Vector3.UP * 6.0
	launched = true   # flies back until it lands
	Input.start_joy_vibration(device, 0.9, 0.9, 0.35)
	Sound.play("thud", -2.0)
	AttackFx.impact(get_parent(), global_position + Vector3.UP * _height() * 0.5, away, Color(1.0, 0.3, 0.2), _height() * 0.8, true)


## The Demon's breath fire burns: `amount` hearts, no throw back and no grace (it ticks while they stand in it).
func burn(amount: int) -> void:
	if dead or waiting or max_hp <= 0:
		return
	hp = maxi(hp - amount, 0)
	health_changed.emit(hp, max_hp)
	if hp <= 0:
		die()
		return
	Sound.play("hurt_" + voice(), -6.0)
	Input.start_joy_vibration(device, 0.4, 0.5, 0.2)


func _blink(delta: float) -> void:
	if _hurt_left <= 0.0:
		return
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	var model := get_node_or_null("Model") as Node3D
	if model:
		model.visible = _hurt_left <= 0.0 or fmod(_hurt_left, 0.16) > 0.07


## The legendary weapon in the hands (scenes/parts/hand_weapon.gd): the Steel Gloves or the Light Wand.
func _make_weapon() -> void:
	if _weapon:
		_weapon.queue_free()
	var sk: Skeleton3D = find_child("Skeleton3D", true, false)
	if sk == null or not is_inside_tree():
		return
	var shape: CollisionShape3D = get_node_or_null("Collision")
	var height: float = shape.shape.height if shape and shape.shape is CapsuleShape3D else 1.0
	_weapon = preload("res://scenes/parts/hand_weapon.gd").make(ability, sk, _swing, height)
	add_child(_weapon)


## The strike moment of an attack animation: the weapon flares, the effects go off at the fist or the
## wand's crystal (scenes/parts/attack_fx.gd).
func _on_struck(kind: String, side: String) -> void:
	if not is_inside_tree():
		return
	var height := _height()
	var forward := -global_basis.z
	if kind == "nod":
		return
	if kind == "fistbump" or kind == "highfive":
		if can_push_heavy:   # one burst at the touch is enough: Kaya's side makes it
			var touch: Vector3 = _swing._at   # where his hand met hers
			var joy := Color(1.0, 0.82, 0.4) if kind == "highfive" else Color(1.0, 0.7, 0.45)
			AttackFx.cast_burst(get_parent(), touch, Vector3.UP, joy, height * (0.5 if kind == "highfive" else 0.35))
		return
	var armed: bool = _weapon != null and _weapon.visible
	var at: Vector3 = _weapon.tip(side) if armed else global_position + Vector3.UP * height * 0.55 + forward * height * 0.35
	if armed:
		_weapon.flare()
	var color := Color(1.0, 0.62, 0.22) if armed else Color(0.95, 0.88, 0.75)
	if kind == "cast":
		color = Color(0.55, 0.92, 1.0)
		AttackFx.cast_burst(get_parent(), at, forward, color, height)
		AttackFx.magic_circle(get_parent(), global_position, color, height * (1.6 if armed else 1.1))
	else:
		AttackFx.impact(get_parent(), at, forward, color, height, kind == "heavy")


## The attack animation (scenes/characters/arm_swing.gd): "punch" / "heavy" (Kaya), "cast" (Lira).
func play_attack(kind: String, side := "R") -> void:
	if _swing:
		_swing.swing(kind, side)


func toggle_equip() -> void:
	if ability == "":
		return
	equipped = not equipped
	Sound.play("ui_click", -6.0)


## Kaya punches, Lira casts (kaya.gd / lira.gd). `cooldown` seconds until the next use.
func use_ability() -> void:
	pass


## L2 without a page power: Kaya's three-hit jab combo, Lira's little light spark (kaya.gd / lira.gd).
func basic_attack() -> void:
	pass


## Falling into a pit or out of the world. The plan has no health: the room starts over.
func die(told := false) -> void:
	if dead or (remote and not told):
		return   # on two phones each one decides about its own character
	dead = true
	frozen = true
	Sound.play("death_" + voice())
	if not told:
		get_tree().call_group("net", "sync_death")
	if carrier:
		carrier.let_go(self)
	var anim := get_node_or_null("Animator")
	if anim:
		anim.die()
	Input.start_joy_vibration(device, 0.8, 0.8, 0.4)
	await get_tree().create_timer(death_wait(), false).timeout
	if not is_inside_tree():
		return
	if get_tree().get_nodes_in_group("hud").is_empty():
		_revive_here()  # no game around it (test rooms): just start over at the spawn
	else:
		get_tree().call_group("hud", "player_died", self)


## How long a death plays before the room starts over: the whole death animation, then a short hold.
func death_wait() -> float:
	var model := get_node_or_null("Model")
	var player: AnimationPlayer = model.find_child("AnimationPlayer", true, false) if model else null
	if player and player.has_animation("dead"):
		return maxf(DEATH_TIME, player.get_animation("dead").length + DEATH_HOLD)
	return DEATH_TIME


func _revive_here() -> void:
	dead = false
	frozen = false
	_hurt_left = 0.0
	var model := get_node_or_null("Model") as Node3D
	if model:
		model.visible = true
	respawn()
	var anim := get_node_or_null("Animator")
	if anim:
		anim.revive()


## Squash and stretch: the model is scaled by `by` for a blink and springs back (a jump stretches, a landing squashes).
func squash(by: Vector3) -> void:
	var model := get_node_or_null("Model") as Node3D
	if model == null:
		return
	if not has_meta("model_scale"):
		set_meta("model_scale", model.scale)
	var base: Vector3 = get_meta("model_scale")
	if _squash_tween:
		_squash_tween.kill()
	model.scale = base * by
	_squash_tween = create_tween()
	_squash_tween.tween_property(model, "scale", base, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## One-shot "press" animation for pulling levers and taking pages.
func play_press() -> void:
	var anim := get_node_or_null("Animator")
	if anim:
		anim.press_button()


## True while the crouch button (L1 / C / N) is held.
func crouching() -> bool:
	return _held(JOY_BUTTON_LEFT_SHOULDER, "crouch")


## True while the run button (R2 / L3 / Shift / B) is held.
func running() -> bool:
	return Input.get_joy_axis(device, JOY_AXIS_TRIGGER_RIGHT) > 0.5 or _held(JOY_BUTTON_LEFT_STICK, "run")


func _held(button: JoyButton, key_name: String) -> bool:
	if Input.is_joy_button_pressed(device, button):
		return true
	return device < KEYS.size() and Input.is_physical_key_pressed(KEYS[device][key_name])


## Thrown (by Kaya): fly with this velocity until landing.
func launch(v: Vector3) -> void:
	velocity = v
	launched = true


## True while this player's jump button (Cross / Space / Enter) is held down.
func jump_held() -> bool:
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		return true
	return device < KEYS.size() and Input.is_physical_key_pressed(KEYS[device].jump)


## "kaya" or "lira": the start of this character's sound names (step_kaya, jump_lira…).
func voice() -> String:
	return "kaya" if can_push_heavy else "lira"


## Footsteps while walking, a thud on landing.
func _sounds(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and _was_in_air and _fall_speed > 6.0:
		Sound.play("land_crate" if can_push_heavy else "step_lira")
		squash(Vector3(1.12, 0.86, 1.12))
		if can_push_heavy:
			_giant_step(GIANT_LAND_POWER)
		_step_walked = 0.0
	if on_floor:
		_fall_speed = 0.0
		var pace := Vector2(velocity.x, velocity.z).length()
		_step_walked += pace * delta
		if _step_walked >= step_length and not footfalls:
			_step_walked = 0.0
			Sound.play("step_" + voice(), -4.0)
			if Sound.surface != "":   # stone, grass or marble under the feet (scripts/polish.gd SURFACES)
				Sound.play("surf_" + Sound.surface, -3.0 if can_push_heavy else -7.0)
			if can_push_heavy:
				# knee-walking is soft, running hits hardest
				_giant_step(clampf(pace / speed, 0.35, 1.4) * (0.45 if crouching() else 1.0))
	_was_in_air = not on_floor


## The giant's weight: a deep stomp that shakes the ground, both cameras (more when close) and his pad.
## power 1 = a walking step; landing from a jump is GIANT_LAND_POWER. `at`: where the foot came down.
func _giant_step(power: float, at := Vector3.INF) -> void:
	if power >= GIANT_LAND_POWER:
		Sound.play("giant_land", -1.0)
	else:
		Sound.play("giant_stomp", linear_to_db(clampf(power, 0.2, 1.2)) - 2.0)
	if randf() < GIANT_CREAK_CHANCE:
		Sound.play("floor_creak", -10.0)
	get_tree().call_group("camera_rigs", "quake", global_position, power)
	Input.start_joy_vibration(device, minf(0.25 * power, 1.0), minf(0.5 * power, 1.0), 0.12 + 0.08 * power)
	_stomp_dust(power, at)
	_dent(power, global_position if at == Vector3.INF else at)


static var _dust_mesh: QuadMesh   ## shared by every dust puff: a soft round speck that faces the camera

## A puff of dust around the giant's feet; a landing (power >= GIANT_LAND_POWER) throws a wide ring of it.
func _stomp_dust(power: float, at := Vector3.INF) -> void:
	var room := get_parent()
	if not room or not is_inside_tree():
		return
	if _dust_mesh == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1.0
		_dust_mesh = QuadMesh.new()
		_dust_mesh.size = Vector2(0.7, 0.7)
		_dust_mesh.material = mat
	var land := power >= GIANT_LAND_POWER
	var dust := CPUParticles3D.new()
	dust.mesh = _dust_mesh
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = 26 if land else int(clampf(10.0 * power, 4.0, 14.0))
	dust.lifetime = 1.6 if land else 1.1
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.9 if land else 0.45
	dust.emission_ring_inner_radius = 0.2
	dust.emission_ring_height = 0.05
	dust.direction = Vector3(0, 0.25, 0)
	dust.spread = 90.0
	dust.flatness = 0.7                       # spreads out along the floor more than up
	dust.initial_velocity_min = 1.5 * minf(power, 2.5)
	dust.initial_velocity_max = 3.0 * minf(power, 2.5)
	dust.gravity = Vector3(0, 0.4, 0)         # dust drifts up a little, it doesn't fall
	dust.damping_min = 3.0
	dust.damping_max = 5.0
	dust.scale_amount_min = 0.6
	dust.scale_amount_max = 1.6 if land else 1.1
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.5))
	grow.add_point(Vector2(1, 1.6))
	dust.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.62, 0.56, 0.48, 0.55), Color(0.55, 0.5, 0.44, 0.0)])
	dust.color_ramp = fade
	room.add_child(dust)
	dust.global_position = (global_position if at == Vector3.INF else Vector3(at.x, global_position.y, at.z)) + Vector3.UP * 0.05
	dust.emitting = true
	dust.finished.connect(dust.queue_free)


## The stick turned into a world direction, as seen from this player's camera.
func move_dir(stick: Vector2) -> Vector3:
	return Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, view_yaw)


## Where the split-screen camera looks. Lira overrides this to follow her spirit.
func camera_focus() -> Vector3:
	return global_position + Vector3.UP * focus_height


## Left stick (or keys) as a vector of length 0..1. y is forward/back.
func move_input() -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	if v.length() < DEADZONE:
		v = Vector2.ZERO
	if device < KEYS.size():
		var k: Dictionary = KEYS[device]
		v.x += float(Input.is_physical_key_pressed(k.right)) - float(Input.is_physical_key_pressed(k.left))
		v.y += float(Input.is_physical_key_pressed(k.down)) - float(Input.is_physical_key_pressed(k.up))
	return v.limit_length(1.0)


func _push(dir: Vector3, delta: float) -> void:
	_push_left = maxf(_push_left - delta, 0.0)
	var anim := get_node_or_null("Animator")
	if anim and "pushing" in anim and anim._names.has("push"):
		anim.pushing = _push_left > 0.0   # Kaya's push clip: bent in, both hands on it
	elif _swing:
		_swing.push(_push_left > 0.0)   # arms out onto it, leaning in (arm_swing.gd)
	if not can_push_heavy or dir.length() < 0.1:
		return
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider()
		if other != null and other.has_method("push"):
			other.push(dir * speed * 0.6, delta)
			_push_left = PUSH_HOLD


static var _dent_tex: GradientTexture2D   ## shared: a dark round print, soft at the rim

## The ground gives under the giant: a dark print where the foot pressed down, fading in a second or two.
func _dent(power: float, at: Vector3) -> void:
	var room := get_parent()
	if room == null:
		return
	if _dent_tex == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(0.08, 0.06, 0.05, 0.75), Color(0.12, 0.09, 0.07, 0.45), Color(0.2, 0.16, 0.12, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		_dent_tex = GradientTexture2D.new()
		_dent_tex.gradient = g
		_dent_tex.fill = GradientTexture2D.FILL_RADIAL
		_dent_tex.fill_from = Vector2(0.5, 0.5)
		_dent_tex.fill_to = Vector2(0.5, 0.0)
		_dent_tex.width = 64
		_dent_tex.height = 64
	var d := Decal.new()
	var r := clampf(0.9 + 0.5 * power, 1.0, 2.6)
	d.size = Vector3(r, 1.2, r * 1.3)
	d.texture_albedo = _dent_tex
	d.cull_mask = 1
	room.add_child(d)
	d.global_position = Vector3(at.x, global_position.y + 0.2, at.z)
	d.rotation.y = rotation.y
	var t := d.create_tween()
	t.tween_property(d, "modulate:a", 0.0, 1.6).set_delay(0.4)
	t.tween_callback(d.queue_free)
