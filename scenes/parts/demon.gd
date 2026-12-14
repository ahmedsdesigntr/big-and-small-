extends AnimatableBody3D
## The Demon, the final boss (room 7), a 10 m Wraith King (two Kayas). Three phases:
##   SHIELD:   six crystals feed his shield (shield.gd). He stands at his place and breathes fire at the
##             players (_breath): three gobs of violet spirit fire land at once, one at each player and one
##             between them; each leaves a burning pool (fx/demon_breath.gd) that costs a heart a second
##             and halves the speed of whoever stands in it.
##   FURY:     the shield is down and he comes after them: he stomps after one player at a time (_chase,
##             they take turns) for CHASE_TIME, then attacks:
##               - someone close (KICK_RANGE): he kicks (_kick: a red circle in front of him for KICK_WARN
##                 seconds, then KICK_DAMAGE and a throw back);
##               - else breath and his sword blow take turns (_swing_down: a red rune circle at the players
##                 for ULT_WARN seconds, then ULT_DAMAGE in it, BLADE_DAMAGE under the blade). After the
##                 blow he stands bent over for RECOVER seconds (longer with scroll 5's weak point).
##             Every hit hurts him (DAMAGE): Kaya's punches up close, Lira's light from afar. He has FURY_HP.
##             Solidarity moves:
##               - Kaya throws Lira at his heart (comet()): COMET_DAMAGE.
##               - Lira's spark on Kaya: a light shield takes one hit for him, and his punches
##                 deal LIGHT_BONUS more (kaya.gd light_up() / absorb_hit()).
##   TOGETHER: at 0 he kneels, his heart low and open. Kaya comes close with Lira on his shoulder (or
##             beside him); both press Triangle within STRIKE_WINDOW: the light comet (_final_strike).
##             Lira hops into Kaya's raised hand, glowing; he throws her into the heart like a comet; light
##             breaks out through the cracks of his armour, he rises roaring and shatters into shards of
##             light, his crown falls and rolls to Kaya's feet, and Lira comes out of the light, back to
##             Kaya's shoulder.
## Hearts: in the fight Kaya has KAYA_HP and Lira LIRA_HP (player.gd hurt(): a hit throws them back and
## they blink a moment). The breath fire burns a heart a second (player.gd burn(): no throw back). At 0
## hearts the player dies and only the current phase starts over (main.gd calls restart_phase()); the
## hearts fill up again at every phase start, and he goes back to his place.
## The model is the Wraith King (scenes/parts/wraith_king.glb). Its animations: channel (idle, he feeds
## the shield), attack (the overhead swing), kick, stab. No walk or breath clip: his walk is a heavy bob
## and sway of the body (_physics_process); BreathPose throws the head back and opens the jaw.

const SWORD_SCALE := 0.45     ## his sword is shrunk to this size (bone "sword_JNT")

signal defeated
signal hp_changed(hp: int, max_hp: int)

enum Phase { SHIELD, FURY, TOGETHER, DONE }

const KAYA_HP := 6
const LIRA_HP := 4
const BLADE_DAMAGE := 3
const BLADE_REACH := 1.6      ## metres beside the blade's line that the falling blade hits
const HIT_HEIGHT := 1.8       ## a player higher than this above the floor (gliding, thrown) is safe
const SHIELD_PAUSE := 4.5     ## seconds between breaths in the shield phase
const FURY_PAUSE := 0.8       ## seconds he waits between an attack and the next chase
const WALK_SPEED := 2.6       ## m/s he stomps after a player (Kaya walks 3, runs 4.8: they can get away)
const CHASE_TIME := 2.6       ## seconds he walks before he attacks
const CHASE_STOP := 4.2       ## he stops this close to the one he chases
const STEP_TIME := 0.6        ## seconds per heavy step (the body bobs, a thud, a small quake)
const ROAM_MIN := Vector2(1.0, -26.0)    ## where in the ballroom he may walk (x, z): off the walls and
const ROAM_MAX := Vector2(27.0, -3.0)    ## away from where the players stand up
const KICK_RANGE := 6.0       ## a player this close after the chase: he kicks
const KICK_REACH := 3.0       ## metres in front of him the kick lands
const KICK_RADIUS := 3.0
const KICK_WARN := 0.8        ## seconds its circle glows first
const KICK_DAMAGE := 2
const STAB_DIST := 10.0       ## the farthest in front of him his sword strikes the floor
const RECOVER := 1.4          ## seconds he stands bent over after his sword blow
const RECOVER_WEAK_POINT := 2.6   ## scroll 5 tells where he is weak: he stays down longer
const HEART_FORWARD := 0.9    ## his heart: this far in front of his centre
const HEART_HEIGHT := 5.8     ## and this high, in his chest
const HEART_HEIGHT_KNEEL := 4.1   ## kneeling: Kaya's fist reaches it
const HEART_REACH := 3.0      ## Lira thrown this close to his heart hits it (comet)
const FURY_HP := 60
const BREATH_WARN := 1.1      ## seconds he rears back with the fire glowing in his mouth
const BREATH_FLIGHT := 1.1    ## seconds the three gobs fly (their rings warn where they land)
const BREATH_SPREAD := 4.0    ## metres: with one player left, the other two gobs land this far to the sides
const ULT_RADIUS := 3.6       ## metres: the red circle his swung sword comes down in
const ULT_WARN := 2.0         ## seconds the circle glows before the blow: Kaya (3 m/s) walks out in 1.2 s
const ULT_DAMAGE := 3         ## in the circle when the sword lands
## What each L2 attack does to him once the shield is down.
const DAMAGE := {"jab": 1, "jab3": 2, "spark": 1, "punch": 2, "bolt": 2,
		"clap": 3, "clap_power": 4}   ## Kaya's charged clap wave (kaya.gd clap_attack)
const PUNCHES := ["jab", "jab3", "punch", "clap", "clap_power"]
const LIGHT_BONUS := 1        ## Kaya's punches while Lira's light shield glows on him
const COMET_DAMAGE := 3       ## Lira thrown at the heart by Kaya
const STRIKE_WINDOW := 0.5    ## both press Triangle within this many seconds
const SECRET_RANGE := 11.0    ## the Kings' secret: giant and fairy this close together crack his armour
const SECRET_BONUS := 1       ## and every hit on him does this much more
const FINAL_REACH := 7.0      ## Kaya this close to the kneeling heart can strike it
const LIGHT_REACH := 5.0      ## and Lira this close to Kaya (or on his shoulder) can be thrown

@export var shield: NodePath

var phase := Phase.SHIELD
var hp := FURY_HP
var _home: Vector3
var _gen := 0                 ## bumped on every phase start: older attack loops see it and stop
var _next_target := 0
var _fwd := Vector3(0, 0, 1)  ## the way he faces; the model faces +Z
var _heart: Node3D            ## the glowing heart, shown while he kneels
var _strike := {}             ## player -> time of their Triangle press in the TOGETHER phase
var _shadow: MeshInstance3D
var _glow: ShaderMaterial    ## overlay on every mesh (fx/armour_cracks): the hit flash and the secret's cracks
var _cracks := 0.0            ## 0..1: how far the Kings' secret has cracked his armour right now
var _anim: AnimationPlayer
var _turn := 0                ## fury attacks from afar so far: breath and sword blow take turns
var breath_spots: Array[Vector3] = []   ## where the last breath lands (tests dodge it)
var _pose: BreathPose         ## rears his head back and opens his jaw for the breath
var _mouth: Node3D            ## the fire glowing in his mouth (on the jaw bone)
var _blade_glow: Node3D       ## his raised sword burning red before the swing (on the sword bone)
var _circle: MeshInstance3D   ## the red rune circle where the swung sword will come down
var kick_spot := Vector3.INF  ## where his kick will land (tests step out of it)
var chasing: Node3D = null    ## the player he walks after right now
var _chase_left := 0.0
var _step := 0.0              ## time into the current step
var _steps := 0


func _ready() -> void:
	add_to_group("boss")
	_home = global_position
	collision_mask = 4            # his walk tests the room's walls, pillars and pedestal (layer 3), not the players
	_clean_model()
	_glow = ShaderMaterial.new()
	_glow.shader = preload("res://scenes/parts/fx/armour_cracks.gdshader")
	for m in _meshes():
		m.material_overlay = _glow
	_anim = $Body.find_child("AnimationPlayer", true, false)
	_play("channel", 1.0)
	_shadow = _make_shadow()
	add_child(_shadow)
	_circle = _make_circle()
	add_child(_circle)
	_make_glows()
	_heart = _make_heart()
	add_child(_heart)
	if not shield.is_empty():
		get_node(shield).down.connect(_start_fury)
	_begin(Phase.SHIELD)
	_center_model.call_deferred()


## The model's body stands well in front of its own origin (its hips are offset in the clips): move the
## model back so his spine is over this node, where the collision box, the shield and the heart are.
func _center_model() -> void:
	await get_tree().process_frame   # one animated frame, so the bones are posed
	var sk: Skeleton3D = $Body.find_child("Skeleton3D", true, false)
	var model: Node3D = $Body.get_node_or_null("Model")
	if sk == null or model == null or sk.find_bone("spine_base") < 0:
		return
	var spine: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("spine_base")).origin
	var off: Vector3 = $Body.global_basis.inverse() * (spine - $Body.global_position)
	model.position -= Vector3(off.x, 0.0, off.z)


## True while the fight is on: a death restarts only the phase, not the whole room.
func fighting() -> bool:
	return phase != Phase.DONE


## A player died: both stand up at their start and the current phase begins again.
func restart_phase() -> void:
	for p in _players():
		if p.has_method("stop_bracing"):
			p.stop_bracing()
		p._revive_here()
	_begin(phase)


## Kaya's ground pound (kaya.gd tells every node in the group "boss"): too small for a 10 m King.
func pounded(_at: Vector3) -> void:
	pass


## An L2 attack (DAMAGE): Kaya's punches or Steel Gloves, Lira's spark or Light Wand. The shield stops all;
## after that every hit counts.
func struck(by: Node3D, kind: String) -> void:
	if phase == Phase.SHIELD:
		Sound.play("crystal_shield_hit", -10.0)   # bounces off the shield
		return
	if phase != Phase.FURY or not DAMAGE.has(kind):
		return
	var amount: int = DAMAGE[kind]
	if kind in PUNCHES and by != null and float(by.get("light_time")) > 0.0:
		amount += LIGHT_BONUS
	damage(amount + _secret_bonus())


## Kaya threw Lira and she flies into his chest: a big hit.
func comet(p: Node3D) -> void:
	if phase != Phase.FURY or not p.launched or not at_heart(p, 1.0):
		return
	p.launched = false
	p.velocity = Vector3(0, 6, 0)   # she bounces off
	Input.start_joy_vibration(p.device, 0.8, 0.8, 0.3)
	Sound.play("mavren_slam", -4.0)
	damage(COMET_DAMAGE + _secret_bonus())


## Where his heart is now (lower while he kneels).
func heart_point() -> Vector3:
	var height := HEART_HEIGHT_KNEEL if phase == Phase.TOGETHER or phase == Phase.DONE else HEART_HEIGHT
	return global_position + _fwd * HEART_FORWARD + Vector3.UP * height


## Where a locked-on camera looks (player.gd R3): the heart while it is open, else his chest.
func lock_point() -> Vector3:
	if _heart and _heart.visible:
		return heart_point()
	return global_position + Vector3.UP * HEART_HEIGHT * 0.9


func at_heart(p: Node3D, extra := 0.0) -> bool:
	return p != null and p.global_position.distance_to(heart_point()) <= HEART_REACH + extra


func damage(amount: int) -> void:
	if phase != Phase.FURY:
		return
	hp = maxi(hp - amount, 0)
	hp_changed.emit(hp, FURY_HP)
	Sound.play("crystal_shield_hit")
	_flash(Color(1, 0.3, 0.2))
	if hp <= 0:
		_begin(Phase.TOGETHER)


## Triangle from a player (player.gd / kaya.gd / lira.gd call every node in the group "boss").
func gesture(player: Node3D) -> void:
	if not strike_ready(player):
		return
	var now := Time.get_ticks_msec() / 1000.0
	_strike[player] = now
	player.play_attack("heavy" if player.can_push_heavy else "cast")   # the final strike: his arm, her wand
	for other in _strike:
		if other != player and now - _strike[other] <= STRIKE_WINDOW:
			_final_strike()
			return


## Whether this player can strike now: Kaya close to the kneeling heart, Lira beside him or on his shoulder.
func strike_ready(player: Node3D) -> bool:
	if phase != Phase.TOGETHER or player.dead:
		return false
	var kaya := _kaya()
	var lira := _lira()
	if kaya == null or lira == null or kaya.dead or lira.dead:
		return false
	var beside: bool = lira.carrier == kaya or _flat(kaya.global_position, lira.global_position) <= LIGHT_REACH
	return beside and _flat(kaya.global_position, heart_point()) <= FINAL_REACH


func _begin(next: Phase) -> void:
	_gen += 1
	phase = next
	_strike.clear()
	_shadow.visible = false
	_circle.visible = false
	breath_spots.clear()
	kick_spot = Vector3.INF
	_stop_chase()
	_glows_off()
	for pool in fire_pools():
		pool.queue_free()   # a phase starting again: no fire left burning where the players stand up
	_heart.visible = false
	$Body.scale = Vector3.ONE
	if _anim:
		_anim.speed_scale = 1.0
	if next == Phase.SHIELD or next == Phase.FURY:
		global_position = _home   # back at his place, facing the room
		_fwd = Vector3(0, 0, 1)
		$Body.rotation = Vector3.ZERO
		_play("channel", 1.0)
		for p in _players():
			p.set_health(KAYA_HP if p.can_push_heavy else LIRA_HP)
	match next:
		Phase.SHIELD:
			_hint("boss_shield")
			_attack_loop(_gen)
		Phase.FURY:
			hp = FURY_HP
			hp_changed.emit(hp, FURY_HP)
			_hint("boss_fury_secret" if knows_secret() else "boss_fury")
			_attack_loop(_gen)
		Phase.TOGETHER:
			_stagger_and_kneel(_gen)


func _start_fury() -> void:
	if phase == Phase.SHIELD:
		Sound.play("mavren_slam")
		_begin(Phase.FURY)


func _attack_loop(gen: int) -> void:
	while gen == _gen:
		await _wait(SHIELD_PAUSE if phase == Phase.SHIELD else FURY_PAUSE)
		if gen != _gen:
			return
		if phase == Phase.SHIELD:
			await _breath(gen)
			continue
		await _chase(gen)
		if gen != _gen:
			return
		var near := _nearest()
		if near and _flat(near.global_position, global_position) <= KICK_RANGE:
			await _kick(gen, near)
		else:
			_turn += 1
			if _turn % 2 == 1:
				await _breath(gen)
			else:
				await _swing_down(gen)


## He stomps after the next player in turn for CHASE_TIME or until he is close (_physics_process walks).
func _chase(gen: int) -> void:
	chasing = _next_player()
	_chase_left = CHASE_TIME
	_step = 0.0
	while gen == _gen and chasing != null:
		await _wait(0.1)


func _stop_chase() -> void:
	chasing = null
	$Body.position.y = 0.0
	$Body.rotation.z = 0.0
	var a: float = $Body.rotation.y
	_fwd = Vector3(sin(a), 0, cos(a))


## His walk: toward the one he chases, slowly turning; every step the body bobs and sways, a thud.
func _physics_process(delta: float) -> void:
	if chasing == null:
		return
	_chase_left -= delta
	var to: Vector3 = chasing.global_position - global_position
	to.y = 0.0
	if _chase_left <= 0.0 or chasing.dead or to.length() <= CHASE_STOP or phase != Phase.FURY:
		_stop_chase()
		return
	_walk(to.normalized() * WALK_SPEED * delta)
	$Body.rotation.y = lerp_angle($Body.rotation.y, atan2(to.x, to.z), minf(delta * 5.0, 1.0))
	_step += delta
	if _step >= STEP_TIME:
		_step -= STEP_TIME
		_steps += 1
		Sound.play_at("ground_slam", global_position, -16.0)
		get_tree().call_group("camera_rigs", "quake", global_position, 0.35)
	var lift := sin(_step / STEP_TIME * PI)
	$Body.position.y = lift * 0.22
	$Body.rotation.z = lift * 0.04 * (1.0 if _steps % 2 == 0 else -1.0)


## One step's move, kept in the ballroom; blocked by a pillar or the pedestal he slides along it.
func _walk(motion: Vector3) -> void:
	for m: Vector3 in [motion, Vector3(motion.x, 0, 0), Vector3(0, 0, motion.z)]:
		var to := global_position + m
		if to.x < ROAM_MIN.x or to.x > ROAM_MAX.x or to.z < ROAM_MIN.y or to.z > ROAM_MAX.y:
			continue
		if not test_move(global_transform.translated(Vector3.UP * 0.3), m):
			global_position = to
			return


## His breath (both phases): he rears back, the fire glows in his mouth, then he spits three gobs of
## violet spirit fire at once: one at each player and one between them (with one player left: at them
## and to both sides). Rings on the floor warn where they land; each leaves a burning pool
## (fx/demon_breath.gd) that costs a heart a second and slows whoever stands in it.
func _breath(gen: int) -> void:
	breath_spots = _breath_targets()
	if breath_spots.is_empty():
		return
	var mid := Vector3.ZERO
	for b in breath_spots:
		mid += b
	_face(mid / breath_spots.size())
	Sound.play("mavren_shadow_warning")
	Sound.play("story_magic", -6.0)
	_glow_up(_mouth, 1.0, BREATH_WARN)
	var t := create_tween()
	t.tween_property(_pose, "rear", 1.0, BREATH_WARN * 0.8).set_trans(Tween.TRANS_SINE)
	await _wait(BREATH_WARN)
	if gen != _gen:
		return
	Sound.play("story_roar", -2.0)
	Sound.play("fire_burn", -4.0)
	t = create_tween()
	t.tween_property(_pose, "rear", -0.6, 0.18).set_trans(Tween.TRANS_BACK)   # lunges forward, jaw wide
	t.tween_property(_pose, "rear", 0.0, 0.9).set_delay(0.5)
	var from := _mouth.global_position
	for b in breath_spots:
		var gob: Node3D = preload("res://scenes/parts/fx/demon_breath.gd").new()
		get_parent().add_child(gob)
		gob.launch(from, b, BREATH_FLIGHT)
	_glow_up(_mouth, 0.0, 0.5)
	await _wait(BREATH_FLIGHT + 0.3)


## Three landing spots: where each player will be in half a second and the middle between them.
func _breath_targets() -> Array[Vector3]:
	var spots: Array[Vector3] = []
	var alive := _targets()
	for p in alive:
		var at: Vector3 = p.global_position + Vector3(p.velocity.x, 0, p.velocity.z) * 0.5
		spots.append(Vector3(at.x, _home.y, at.z))
	if spots.size() == 2:
		spots.append((spots[0] + spots[1]) * 0.5)
	elif spots.size() == 1:
		var to := spots[0] - global_position
		var side := Vector3(-to.z, 0, to.x).normalized() * BREATH_SPREAD
		spots.append(spots[0] + side)
		spots.append(spots[0] - side)
	return spots


## His sword blow: he heaves the sword up over his head, it burns red, a red rune circle glows on the
## floor at the players; after ULT_WARN he swings it down into the circle (ULT_DAMAGE to everyone in it,
## BLADE_DAMAGE under the blade). Then he stands bent over a moment (_recover): hit him!
func _swing_down(gen: int) -> void:
	var target := _ult_target()
	var d := target - global_position
	d.y = 0.0
	if d.length() > 0.5:
		_fwd = d.normalized()
	var spot := global_position + _fwd * clampf(d.length(), KICK_RANGE, STAB_DIST)
	spot.y = _home.y
	_face(spot)
	Sound.play("mavren_shadow_warning")
	Sound.play("story_dark", -4.0)
	_circle_at(spot, ULT_WARN)
	_shadow_at(spot, ULT_WARN)
	_glow_up(_blade_glow, 1.0, ULT_WARN * 0.6)
	_play("attack", 1.0)   # heaves it up...
	await _wait(0.3)
	if _anim:
		_anim.speed_scale = 0.04   # ...and holds it there, burning
	await _wait(ULT_WARN - 0.75)
	if gen != _gen:
		return
	if _anim:
		_anim.speed_scale = 1.6     # the swing
	Sound.play("mavren_spirit_dash")
	await _wait(0.45)
	if gen != _gen:
		return
	_circle.visible = false
	_shadow.visible = false
	_glow_up(_blade_glow, 0.0, 0.6)
	Sound.play("mavren_slam")
	Sound.play("ground_slam", -2.0)
	Sound.play("thunder_1", -8.0)
	_ring(spot, ULT_RADIUS)
	AttackFx.impact(get_parent(), spot + Vector3.UP * 0.5, Vector3.UP, Color(1.0, 0.25, 0.15), 7.0, true)
	get_tree().call_group("camera_rigs", "quake", spot, 2.2)
	_hit_circle(spot, ULT_RADIUS, ULT_DAMAGE)
	_hit_blade(spot)
	await _recover(gen)


## After the blow he stands bent over, the sword in the floor, slow to move again.
func _recover(gen: int) -> void:
	if _anim:
		_anim.speed_scale = 0.05
	Sound.play("mavren_stunned")
	await _wait(RECOVER_WEAK_POINT if _knows_page(5) else RECOVER)
	if gen != _gen:
		return
	if _anim:
		_anim.speed_scale = 1.0
	_play("channel", 1.0)


## A blow lands: everyone on the floor (not gliding over it) within `radius` of the spot loses `amount`.
func _hit_circle(spot: Vector3, radius: float, amount: int) -> void:
	for p in _players():
		if p.dead or p.global_position.y - _home.y > HIT_HEIGHT:
			continue
		if _flat(p.global_position, spot) <= radius:
			if p.has_method("absorb_hit") and p.absorb_hit():
				continue   # Lira's light shield took the hit for Kaya
			p.hurt(amount, spot)


## Both players close together: the middle between them; else the next one in turn.
func _ult_target() -> Vector3:
	var alive := _targets()
	if alive.size() == 2 and _flat(alive[0].global_position, alive[1].global_position) < ULT_RADIUS * 1.6:
		var m: Vector3 = (alive[0].global_position + alive[1].global_position) * 0.5
		return Vector3(m.x, _home.y, m.z)
	return _target_spot()


## The blade comes down along the line from his hand to the spot: whoever stands under it is hit.
func _hit_blade(spot: Vector3) -> void:
	var from := global_position + _fwd * HEART_FORWARD
	for p in _players():
		if p.dead or p.global_position.y - _home.y > HIT_HEIGHT:
			continue
		var at: Vector3 = p.global_position
		var line := Vector2(spot.x - from.x, spot.z - from.z)
		var rel := Vector2(at.x - from.x, at.z - from.z)
		var t := clampf(rel.dot(line) / maxf(line.length_squared(), 0.001), 0.0, 1.0)
		if (rel - line * t).length() <= BLADE_REACH and _flat(at, spot) > ULT_RADIUS:
			if p.has_method("absorb_hit") and p.absorb_hit():
				continue
			p.hurt(BLADE_DAMAGE, from + Vector3(line.x, 0, line.y) * t)


## Someone came close (Kaya punching his legs): he kicks. A red circle in front of him for KICK_WARN
## seconds, then his foot: KICK_DAMAGE and a throw back for everyone in it.
func _kick(gen: int, at: Node3D) -> void:
	var to: Vector3 = at.global_position - global_position
	to.y = 0.0
	if to.length() > 0.5:
		_fwd = to.normalized()
	_face(global_position + _fwd)
	var spot := global_position + _fwd * KICK_REACH
	spot.y = _home.y
	kick_spot = spot
	var warn := _make_circle()
	add_child(warn)
	warn.global_position = spot + Vector3.UP * 0.07
	warn.scale = Vector3.ONE * (KICK_RADIUS / ULT_RADIUS) * 0.3
	warn.visible = true
	var mat: ShaderMaterial = warn.material_override
	var fill: ShaderMaterial = warn.get_node("Fill").material_override
	var t := create_tween().set_parallel()
	t.tween_property(warn, "scale", Vector3.ONE * (KICK_RADIUS / ULT_RADIUS), KICK_WARN * 0.3)
	t.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("alpha", 0.55 + 0.45 * sin(v * v * 30.0))
		fill.set_shader_parameter("fill", v), 0.0, 1.0, KICK_WARN)
	Sound.play("mavren_shadow_warning", -6.0)
	await _wait(maxf(KICK_WARN - 0.45, 0.0))
	_play("kick", 1.0)
	await _wait(minf(0.45, KICK_WARN))
	warn.queue_free()
	kick_spot = Vector3.INF
	if gen != _gen or phase != Phase.FURY:
		return
	Sound.play("mavren_slam", -4.0)
	_ring(spot, KICK_RADIUS)
	AttackFx.impact(get_parent(), spot + Vector3.UP * 0.4, Vector3.UP, Color(0.6, 0.2, 0.9), 4.5, true)
	get_tree().call_group("camera_rigs", "quake", spot, 1.2)
	_hit_circle(spot, KICK_RADIUS, KICK_DAMAGE)
	await _wait(0.7)
	if gen == _gen and phase == Phase.FURY:
		_play("channel", 1.0)


## His heart is broken: he kneels facing the room, the heart low and open for the final strike.
func _stagger_and_kneel(gen: int) -> void:
	_fwd = Vector3(0, 0, 1)
	_face(global_position + _fwd * STAB_DIST)
	await _wait(0.4)
	if gen != _gen:
		return
	Sound.play("mavren_stunned")
	Sound.play("ground_slam", -6.0)
	$Body.scale = Vector3(1, 0.7, 1)   # on one knee
	if _anim:
		_anim.speed_scale = 0.1
	_heart.global_position = heart_point()
	_heart.visible = true
	_hint("boss_together")


## The final strike, the light comet: Lira hops into Kaya's raised hand and glows; he throws her into
## the heart like a comet (slow motion and a white flash: polish.gd final_blow); light breaks out through
## the cracks of his armour (fx/armour_cracks), beams burst from his chest, he rises roaring and shatters
## into shards of light; his crown falls and rolls to Kaya's feet; Lira comes out of the light and lands
## back on Kaya's shoulder. Then the ending (main.gd, `defeated`).
func _final_strike() -> void:
	phase = Phase.DONE
	_gen += 1
	var kaya: Node3D = null
	var lira: Node3D = null
	for p in _players():
		p.set_health(0)   # the fight is over: the hearts go away
		if p.can_push_heavy:
			kaya = p
		else:
			lira = p
	if lira.carrier:
		lira.carrier.let_go(lira)
	for p in [kaya, lira]:
		p.set_physics_process(false)
		p.set_process_unhandled_input(false)
		p.velocity = Vector3.ZERO
	var heart := heart_point()
	var to_heart := heart - kaya.global_position
	kaya.rotation.y = atan2(-to_heart.x, -to_heart.z)
	var ahead := Vector3(to_heart.x, 0, to_heart.z).normalized()
	# Lira hops into his raised hand and lights up
	var hand := kaya.global_position + Vector3.UP * 4.4 + ahead * 0.9
	var glow := _lira_glow()
	lira.add_child(glow)
	glow.position = Vector3.UP * 0.5
	lira.play_attack("cast")
	Sound.play("spirit_out", -2.0)
	var hop := create_tween()
	hop.tween_property(lira, "global_position", hand, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	hop.parallel().tween_property(glow, "scale", Vector3.ONE * 1.3, 0.45)
	await hop.finished
	# he draws back...
	var back := create_tween()
	back.tween_property(lira, "global_position", hand - ahead * 0.9 + Vector3.UP * 0.5, 0.3).set_trans(Tween.TRANS_SINE)
	await back.finished
	# ...and throws her: a comet of light into the heart
	kaya.play_attack("heavy")
	Sound.play("throw_a")
	Sound.play("body_leap", -4.0)
	var trail := _comet_trail()
	lira.add_child(trail)
	trail.position = Vector3.UP * 0.5
	var start := lira.global_position
	var mid := (start + heart) * 0.5 + Vector3.UP * 2.5
	var fly := create_tween()
	fly.tween_method(func(t: float) -> void:
		lira.global_position = start.lerp(mid, t).lerp(mid.lerp(heart, t), t), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly.finished
	lira.visible = false
	trail.emitting = false
	# into his heart: the flash, the slow motion, light cracking through him
	var dir := (heart - start).normalized()
	Sound.play("final_blow")
	Sound.play("crystal_break", -2.0)
	_flash(Color(1, 1, 1))
	_heart.hit()
	_glow.set_shader_parameter("crack_color", Color(1.0, 0.95, 0.75))
	get_tree().call_group("polish", "final_blow")   # scripts/polish.gd: slow motion, flash, cameras close in
	get_tree().call_group("camera_rigs", "quake", heart, 2.5)
	AttackFx.impact(get_parent(), heart, dir, Color(0.75, 0.95, 1.0), 8.0, true)
	var burst := _burst_light(heart)
	var beams := _light_beams(heart)
	await _wait(1.0)   # the cracks of light spread (_process: DONE -> cracks 1)
	# he rises, roaring, the light pouring out of him
	Sound.play("story_roar", -2.0)
	Sound.play("mavren_stunned", -4.0)
	var rise := create_tween().set_parallel(true)
	rise.tween_property($Body, "scale", Vector3(1, 1.08, 1), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for b in beams:
		rise.tween_property(b, "scale", Vector3(1, 1, 1), 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	rise.tween_property(burst, "light_energy", 16.0, 0.9)
	await rise.finished
	# he shatters into shards of light
	Sound.play("wall_break", -2.0)
	Sound.play("crystal_break")
	get_tree().call_group("camera_rigs", "quake", heart, 1.5)
	_flash(Color(0.85, 0.97, 1.0))
	_heart.visible = false
	_shards(heart)
	_ash(heart)
	_crown(kaya)
	var gone := create_tween().set_parallel(true)
	for m in _meshes():
		gone.tween_property(m, "transparency", 1.0, 0.7)
	for b in beams:
		gone.tween_property(b, "scale", Vector3(0.01, 1.4, 0.01), 0.7)
	gone.tween_property(burst, "light_energy", 0.0, 1.6)
	collision_layer = 0
	await gone.finished
	$Body.visible = false   # (the light cracks are an overlay: they would stay hanging in the air)
	await _wait(0.6)
	for b in beams:
		b.queue_free()
	# Lira comes out of the light, back to Kaya's shoulder
	lira.global_position = heart
	lira.visible = true
	Sound.play("spirit_return")
	var home := kaya.global_position + Vector3.UP * 5.0 + ahead * 0.8
	var down := create_tween()
	down.tween_property(lira, "global_position", home, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	down.parallel().tween_property(glow, "scale", Vector3.ONE * 0.6, 1.2)
	await down.finished
	trail.queue_free()
	glow.queue_free()
	burst.queue_free()
	for p in [kaya, lira]:
		p.set_physics_process(true)
		p.set_process_unhandled_input(true)
	kaya.take_rider(lira)
	await _wait(0.6)
	defeated.emit()


## The glow around Lira while she is the light comet: a soft halo and a light (no solid ball).
func _lira_glow() -> Node3D:
	var g := MeshInstance3D.new()
	g.mesh = AttackFx.glow_quad(Color(0.75, 0.95, 1.0), 1.4)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = Color(0.7, 0.95, 1.0)
	light.light_energy = 3.0
	light.omni_range = 5.0
	g.add_child(light)
	return g


## Sparks streaming behind Lira as she flies (the light comet).
func _comet_trail() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 0.5
	p.local_coords = false
	p.direction = Vector3.ZERO
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.mesh = AttackFx.glow_quad(Color(0.7, 0.95, 1.0), 0.45)
	p.color_ramp = AttackFx.fade_ramp(Color(0.8, 0.97, 1.0)).gradient
	p.emitting = true
	return p


## A light at the heart that grows as he breaks.
func _burst_light(at: Vector3) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(0.8, 0.95, 1.0)
	l.light_energy = 6.0
	l.omni_range = 18.0
	get_parent().add_child(l)
	l.global_position = at
	return l


## Long beams of light bursting from his chest in every direction (they grow as he rises).
func _light_beams(at: Vector3) -> Array:
	var beams := []
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.85, 0.97, 1.0, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 9:
		var beam := MeshInstance3D.new()
		var box := CylinderMesh.new()
		box.top_radius = 0.02
		box.bottom_radius = 0.35
		box.height = 9.0
		box.material = mat
		beam.mesh = box
		var pivot := Node3D.new()
		get_parent().add_child(pivot)
		pivot.global_position = at
		var yaw := TAU * i / 9.0 + randf() * 0.3
		var tilt := deg_to_rad(randf_range(-70.0, 70.0))
		pivot.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI / 2.0 + tilt)
		pivot.add_child(beam)
		beam.position = Vector3(0, -4.5, 0)   # from the heart outward
		pivot.scale = Vector3(1, 0.05, 1)
		beams.append(pivot)
	return beams


## He shatters: bright shards of light fly out of him and drift up.
func _shards(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 260
	p.lifetime = 2.6
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.0, 3.5, 1.5)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.gravity = Vector3(0, 0.8, 0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 7.0
	p.damping_min = 2.0
	p.damping_max = 4.0
	p.angular_velocity_min = -300.0
	p.angular_velocity_max = 300.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var shard := PrismMesh.new()
	shard.size = Vector3(0.18, 0.4, 0.05)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.85, 0.97, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard.material = mat
	p.mesh = shard
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(0.7, 0.9, 1.0, 0))
	p.color_ramp = fade
	get_parent().add_child(p)
	p.global_position = at - Vector3.UP * 1.0
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)


## His crown falls from where his head was and rolls to Kaya's feet.
func _crown(kaya: Node3D) -> void:
	var crown := RigidBody3D.new()
	crown.name = "Crown"
	crown.collision_layer = 0
	crown.collision_mask = 1
	crown.mass = 4.0
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.83, 0.64, 0.25)
	gold.metallic = 0.9
	gold.roughness = 0.3
	gold.emission_enabled = true
	gold.emission = Color(0.4, 0.28, 0.08)
	var band := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.75
	ring.bottom_radius = 0.7
	ring.height = 0.35
	ring.material = gold
	band.mesh = ring
	crown.add_child(band)
	for i in 7:   # its spikes
		var spike := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.14
		cone.height = 0.5
		cone.material = gold
		spike.mesh = cone
		var a := TAU * i / 7.0
		spike.position = Vector3(cos(a) * 0.72, 0.42, sin(a) * 0.72)
		crown.add_child(spike)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.75
	cyl.height = 0.4
	shape.shape = cyl
	crown.add_child(shape)
	get_parent().add_child(crown)
	crown.global_position = global_position + Vector3.UP * 9.0 + _fwd * 1.5
	crown.rotation = Vector3(0.5, randf() * TAU, 0.3)
	var to_kaya := kaya.global_position - crown.global_position
	to_kaya.y = 0.0
	crown.linear_velocity = to_kaya.normalized() * 3.5 + Vector3.UP * 2.0
	crown.angular_velocity = Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
	crown.body_entered.connect(func(_b: Node) -> void: Sound.play("thud", -6.0), CONNECT_ONE_SHOT)
	crown.contact_monitor = true
	crown.max_contacts_reported = 1


## He crumbles: dark ash and embers rise from his body.
func _ash(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 220
	p.lifetime = 3.0
	p.explosiveness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.5, 3.5, 2.0)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.6
	var flake := BoxMesh.new()
	flake.size = Vector3(0.12, 0.12, 0.03)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.1, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.2)
	mat.emission_energy_multiplier = 0.6
	flake.material = mat
	p.mesh = flake
	get_parent().add_child(p)
	p.global_position = at - Vector3.UP * 1.5
	p.emitting = true
	get_tree().create_timer(4.0).timeout.connect(p.queue_free)


func _fade(to: float, time: float) -> void:
	var t := create_tween().set_parallel(true)
	for m in _meshes():
		t.tween_property(m, "transparency", to, time)
	await t.finished


## Takes turns between Kaya and Lira, aiming at whoever is still standing.
func _target_spot() -> Vector3:
	var p := _next_player()
	if p == null:
		return _home
	return Vector3(p.global_position.x, _home.y, p.global_position.z)


func _next_player() -> Node3D:
	var alive := _targets()
	if alive.is_empty():
		return null
	_next_target = (_next_target + 1) % alive.size()
	return alive[_next_target]


## The player standing closest to him on the floor (not flying over him), or null.
func _nearest() -> Node3D:
	var best: Node3D = null
	for p in _targets():
		if p.global_position.y - _home.y > HIT_HEIGHT:
			continue
		if best == null or _flat(p.global_position, global_position) < _flat(best.global_position, global_position):
			best = p
	return best


func _kaya() -> Node3D:
	for p in _players():
		if p.can_push_heavy:
			return p
	return null


func _lira() -> Node3D:
	for p in _players():
		if not p.can_push_heavy:
			return p
	return null


func _shadow_at(spot: Vector3, time: float) -> void:
	_shadow.global_position = spot + Vector3.UP * 0.03
	_shadow.scale = Vector3(0.2, 1, 0.2)
	_shadow.visible = true
	create_tween().tween_property(_shadow, "scale", Vector3.ONE, time)


func _ring(spot: Vector3, radius := ULT_RADIUS) -> void:
	var ring := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.05
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.35, 0.2, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = mat
	ring.mesh = disc
	ring.top_level = true
	add_child(ring)
	ring.global_position = spot + Vector3.UP * 0.05
	var t := ring.create_tween()
	t.tween_property(ring, "scale", Vector3(radius, 1, radius), 0.25)
	t.tween_callback(ring.queue_free)


func _flash(color: Color) -> void:
	_glow.set_shader_parameter("flash_color", color)
	_glow.set_shader_parameter("flash", 1.0)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _glow.set_shader_parameter("flash", v), 1.0, 0.0, 0.6)


## The model's materials glow white and it carries a second "alt" skin on top of the first: switch both off,
## and shrink the sword.
func _clean_model() -> void:
	for m in $Body.find_children("*", "MeshInstance3D"):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is BaseMaterial3D:
				if String(mat.resource_name).contains("alt"):
					mi.visible = false
				mat.emission_enabled = false
	var sk: Skeleton3D = $Body.find_child("Skeleton3D", true, false)
	if sk and sk.find_bone("sword_JNT") >= 0:
		var shrink := SwordShrink.new()
		shrink.bone = sk.find_bone("sword_JNT")
		shrink.factor = SWORD_SCALE
		sk.add_child(shrink)


## Runs after the animation each frame and keeps the sword bone small.
class SwordShrink extends SkeletonModifier3D:
	var bone := -1
	var factor := 1.0

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk and bone >= 0:
			sk.set_bone_pose_scale(bone, Vector3.ONE * factor)


func _meshes() -> Array:
	return $Body.find_children("*", "GeometryInstance3D")


## The animation names are long (wk_arc_sk_attack_versus ...): find one by a short key.
func _play(key: String, speed: float) -> void:
	if _anim == null:
		return
	var wanted := {"channel": "channel_versus", "attack": "wk_sk_attack_versus", "stab": "attack3_stab",
			"kick": "attack4_kick_versus"}[key] as String
	for a in _anim.get_animation_list():
		if String(a).ends_with(wanted):
			_anim.play(a, 0.15, speed)
			return


## One swing, then back to the channel loop.
func _swing(key: String) -> void:
	_play(key, 1.0)
	await _wait(1.1)
	if phase == Phase.SHIELD or phase == Phase.FURY:
		_play("channel", 1.0)


## Turns him toward a spot (the model faces +Z).
func _face(spot: Vector3) -> void:
	var d := spot - global_position
	if Vector2(d.x, d.z).length() > 0.5:
		create_tween().tween_property($Body, "rotation:y", atan2(d.x, d.z), 0.3)


func _hint(key: String) -> void:
	get_tree().call_group("hud", "show_card", Settings.t(key))


## The Kings' secret (the whole parchment, all 6 pieces): "when giant and fairy stand together, the
## Demon's armour cracks". While both stand within SECRET_RANGE in the fury phase his armour glows with
## cracks (fx/armour_cracks) and every hit does SECRET_BONUS more.
func knows_secret() -> bool:
	var game := get_tree().get_first_node_in_group("hud")
	return game != null and game.pages.size() >= 6


func secret_active() -> bool:
	if phase != Phase.FURY or not knows_secret():
		return false
	var alive := _players().filter(func(p): return not p.dead)
	return alive.size() == 2 and _flat(alive[0].global_position, alive[1].global_position) <= SECRET_RANGE


func _secret_bonus() -> int:
	return SECRET_BONUS if secret_active() else 0


func _process(delta: float) -> void:
	var want := 1.0 if secret_active() or phase == Phase.DONE else 0.0   # the final strike: light cracks through him
	if not is_equal_approx(_cracks, want):
		_cracks = move_toward(_cracks, want, delta * 1.5)
		_glow.set_shader_parameter("cracks", _cracks)


## Whether the players found this page on the way (main.gd keeps the list).
func _knows_page(number: int) -> bool:
	var game := get_tree().get_first_node_in_group("hud")
	return game != null and number in game.pages


## The breath's burning pools on the floor right now (fx/demon_breath.gd).
func fire_pools() -> Array:
	var breath_script := preload("res://scenes/parts/fx/demon_breath.gd")
	return get_parent().get_children().filter(func(n: Node) -> bool: return n.get_script() == breath_script)


func _players() -> Array:
	return get_tree().get_nodes_in_group("player")


## Who he goes after: not the dead, nor on a phone the character who waits while the other is played.
func _targets() -> Array:
	return _players().filter(func(p): return not p.dead and not p.waiting)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## The glowing heart (demon_heart.gd): it beats, flares when hit.
func _make_heart() -> Node3D:
	var heart: Node3D = preload("res://scenes/parts/demon_heart.gd").new()
	heart.visible = false
	return heart


## The red rune circle (fx/magic_circle) the swung sword will come down in: it turns, pulses faster as
## the blow comes, and grows to ULT_RADIUS.
func _make_circle() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(ULT_RADIUS * 2.0, ULT_RADIUS * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	m.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/magic_circle.gdshader")
	mat.set_shader_parameter("color", Color(1.0, 0.12, 0.08))
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	m.visible = false
	# under the runes: a red warning that fills in from the middle as the blow comes (fx/demon_breath mode 0)
	var fill := MeshInstance3D.new()
	fill.name = "Fill"
	fill.mesh = q
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://scenes/parts/fx/demon_breath.gdshader")
	fm.set_shader_parameter("mode", 0.0)
	fm.set_shader_parameter("color", Color(1.0, 0.1, 0.05))
	fm.set_shader_parameter("core", Color(1.0, 0.35, 0.1))
	fill.material_override = fm
	fill.position.y = -0.01
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(fill)
	return m


func _circle_at(spot: Vector3, time: float) -> void:
	_circle.global_position = spot + Vector3.UP * 0.06
	_circle.scale = Vector3(0.3, 1, 0.3)
	_circle.rotation = Vector3.ZERO
	_circle.visible = true
	var mat: ShaderMaterial = _circle.material_override
	var t := create_tween().set_parallel()
	t.tween_property(_circle, "scale", Vector3.ONE, time * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_circle, "rotation:y", TAU * 0.5, time)
	var fill: ShaderMaterial = _circle.get_node("Fill").material_override
	t.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("alpha", 0.55 + 0.45 * sin(v * v * 40.0))
		fill.set_shader_parameter("fill", v), 0.0, 1.0, time)


## The fire in his mouth (jaw bone) and the red burn on his sword (sword bone): a glow and a light each.
func _make_glows() -> void:
	var sk: Skeleton3D = $Body.find_child("Skeleton3D", true, false)
	_pose = BreathPose.new()
	if sk:
		_pose.neck = sk.find_bone("neck1")
		_pose.head = sk.find_bone("head")
		_pose.jaw = sk.find_bone("jaw")
		sk.add_child(_pose)
	_mouth = _glow_on(sk, "jaw", Color(0.75, 0.3, 1.0), Vector3(0, 0, 0.35), 2.2)
	_blade_glow = _glow_on(sk, "sword_JNT", Color(1.0, 0.18, 0.08), Vector3(0, 0, 0), 4.0)


func _glow_on(sk: Skeleton3D, bone: String, color: Color, offset: Vector3, size: float) -> Node3D:
	var holder := BoneAttachment3D.new()
	if sk and sk.find_bone(bone) >= 0:
		holder.bone_name = bone
		sk.add_child(holder)
	else:
		add_child(holder)
	var g := Node3D.new()
	g.position = offset
	holder.add_child(g)
	var halo := MeshInstance3D.new()
	halo.mesh = AttackFx.glow_quad(color, size)
	g.add_child(halo)
	var core := MeshInstance3D.new()
	core.mesh = AttackFx.glow_quad(color.lerp(Color.WHITE, 0.6), size * 0.35)
	g.add_child(core)
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = size * 2.5
	g.add_child(light)
	g.scale = Vector3.ONE * 0.01
	g.visible = false
	return g


func _glow_up(g: Node3D, to: float, time: float) -> void:
	if g == null:
		return
	g.visible = true
	var t := g.create_tween()
	t.tween_property(g, "scale", Vector3.ONE * maxf(to, 0.01), time).set_trans(Tween.TRANS_SINE)
	if to <= 0.0:
		t.tween_callback(func() -> void: g.visible = false)


func _glows_off() -> void:
	for g in [_mouth, _blade_glow]:
		if g:
			g.visible = false
			g.scale = Vector3.ONE * 0.01
	if _pose:
		_pose.rear = 0.0


## Runs after the animation: `rear` > 0 throws his head back and opens the jaw, < 0 thrusts it forward.
class BreathPose extends SkeletonModifier3D:
	var neck := -1
	var head := -1
	var jaw := -1
	var rear := 0.0

	func _process_modification_with_delta(_delta: float) -> void:
		var sk := get_skeleton()
		if sk == null or is_zero_approx(rear):
			return
		var open := absf(rear)
		for b in [neck, head]:
			if b >= 0:
				var q := sk.get_bone_pose_rotation(b)
				sk.set_bone_pose_rotation(b, q * Quaternion(Vector3.RIGHT, deg_to_rad(-18.0 * rear)))
		if jaw >= 0:
			var qj := sk.get_bone_pose_rotation(jaw)
			sk.set_bone_pose_rotation(jaw, qj * Quaternion(Vector3.RIGHT, deg_to_rad(28.0 * open)))


func _make_shadow() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = ULT_RADIUS
	disc.bottom_radius = ULT_RADIUS
	disc.height = 0.02
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0, 0.02, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material = mat
	m.mesh = disc
	m.top_level = true
	m.visible = false
	return m
