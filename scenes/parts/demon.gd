extends AnimatableBody3D
## The Demon, the final boss (room 7). Three phases, all built from existing pieces:
##   SHIELD:   three crystals feed his shield (shield.gd). Meanwhile he sends shockwaves at the
##             players from where he stands: a shadow grows on the floor, the slam lands after
##             SHIELD_WARN seconds.
##   FURY:     the shield is down. He leaps onto a player; the shadow warns FURY_WARN seconds before.
##             After landing he is dazed for DAZE_TIME. He has FURY_HP. Both fight with L2: Kaya's
##             jab combo and Lira's spark hurt him while dazed (DAMAGE); Kaya's ground pound next to
##             him while dazed takes POUND_DAMAGE. The optional secret scrolls make L2 stronger: Steel Gloves
##             (scroll 5, Kaya, close) and Light Wand (scroll 6, Lira, from afar), and page 5's weak
##             point keeps him dazed longer. Solidarity moves:
##               - Kaya throws Lira into him (comet()): COMET_DAMAGE and he is knocked down, dazed.
##               - Lira's spark on Kaya: a light shield takes one hit for him, and his punches
##                 deal LIGHT_BONUS more (kaya.gd light_up() / absorb_hit()).
##             At 0 he staggers to the chandelier and kneels.
##   TOGETHER: the chandelier crashes down and cages him. Kaya braces it up (Circle), Lira runs
##             under it to the Demon, and both press Triangle within STRIKE_WINDOW: the final strike.
## A player hit by a slam dies; only the current phase starts over (main.gd calls restart_phase()).
## The model is the Wraith King (scenes/parts/wraith_king.glb), 20 m tall (five Kayas). Its animations: channel (idle, he feeds
## the shield), attack (shockwave), stab (landing from a leap).

const SWORD_SCALE := 0.45     ## his sword is shrunk to this size (bone "sword_JNT")

signal defeated
signal hp_changed(hp: int, max_hp: int)

enum Phase { SHIELD, FURY, TOGETHER, DONE }

const SLAM_RADIUS := 3.2      ## metres around the shadow's centre that a slam hits
const HIT_HEIGHT := 1.8       ## a player higher than this above the floor (gliding, thrown) is safe
const SHIELD_WARN := 1.5      ## seconds of shadow before a shockwave in the shield phase
const SHIELD_PAUSE := 3.5     ## seconds between shockwaves in the shield phase
const FURY_WARN := 1.0        ## seconds of shadow before he lands in the fury phase
const FURY_PAUSE := 1.0       ## seconds between a daze and the next leap
const LEAP_TIME := 0.6        ## seconds he is in the air
const LEAP_HEIGHT := 7.0
const DAZE_TIME := 2.2        ## seconds he stays open after landing
const POUND_REACH := 5.5      ## Kaya's ground pound this close while he is dazed hits him
const FURY_HP := 10
const POUND_DAMAGE := 2
## L2 attacks: [damage when he is not dazed, damage when dazed]. Basic attacks need him dazed.
const DAMAGE := {"jab": [0, 1], "jab3": [0, 2], "spark": [0, 1], "punch": [1, 3], "bolt": [1, 2]}
const LIGHT_BONUS := 1        ## Kaya's punches while Lira's light shield glows on him
const COMET_DAMAGE := 3       ## Lira thrown into him by Kaya
const COMET_REACH := 3.5      ## metres from his centre that a thrown Lira hits him
const COMET_HEIGHT := 20.0    ## anywhere up his body (the Wraith King is about 20 m tall)
const DAZE_TIME_WEAK_POINT := 3.5   ## page 5 tells where he is weak: he stays dazed longer
const STRIKE_WINDOW := 0.5    ## both press Triangle within this many seconds
const STRIKE_REACH_LIRA := 3.2
const STRIKE_REACH_KAYA := 7.0

@export var shield: NodePath
@export var chandelier: NodePath
@export var points: Array[NodePath] = []     ## where he waits between leaps

var phase := Phase.SHIELD
var hp := FURY_HP
var dazed := false
var _home: Vector3
var _gen := 0                 ## bumped on every phase start: older attack loops see it and stop
var _next_target := 0
var _leaping := false         ## in the air during a leap: a thrown Lira can't hit him
var _strike := {}             ## player -> time of their Triangle press in the TOGETHER phase
var _shadow: MeshInstance3D
var _glow: StandardMaterial3D   ## white overlay on every mesh: its alpha is the hit flash
var _anim: AnimationPlayer


func _ready() -> void:
	add_to_group("boss")
	_home = global_position
	_clean_model()
	_glow = StandardMaterial3D.new()
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.albedo_color = Color(1, 1, 1, 0)
	for m in _meshes():
		m.material_overlay = _glow
	_anim = $Body.find_child("AnimationPlayer", true, false)
	_play("channel", 1.0)
	_shadow = _make_shadow()
	add_child(_shadow)
	if not shield.is_empty():
		get_node(shield).down.connect(_start_fury)
	_begin(Phase.SHIELD)


## True while the fight is on: a death restarts only the phase, not the whole room.
func fighting() -> bool:
	return phase != Phase.DONE


## A player died: both stand up at their start and the current phase begins again.
func restart_phase() -> void:
	for p in _players():
		if p.has_method("stop_bracing"):
			p.stop_bracing()
		p._revive_here()
	if phase == Phase.TOGETHER:
		get_node(chandelier).reset()
		_begin(Phase.TOGETHER)
	else:
		_begin(phase)


## Kaya's ground pound (kaya.gd tells every node in the group "boss").
func pounded(at: Vector3) -> void:
	if phase != Phase.FURY or not dazed or _flat(at, global_position) > POUND_REACH:
		return
	dazed = false
	damage(POUND_DAMAGE)


## An L2 attack (DAMAGE): Kaya's jabs or Steel Gloves, Lira's spark or Light Wand. The shield stops all.
func struck(by: Node3D, kind: String) -> void:
	if phase == Phase.SHIELD:
		Sound.play("crystal_shield_hit", -10.0)   # bounces off the shield
		return
	if phase != Phase.FURY or not DAMAGE.has(kind):
		return
	var amount: int = DAMAGE[kind][1 if dazed else 0]
	if kind in ["jab", "jab3", "punch"] and by != null and float(by.get("light_time")) > 0.0:
		amount += LIGHT_BONUS
	if amount <= 0:
		Sound.play("crystal_shield_hit", -16.0)   # he shrugs it off: wait until he is dazed
		return
	damage(amount)


## Kaya threw Lira and she flies into him: a big hit, and he is knocked down (dazed).
func comet(p: Node3D) -> void:
	if phase != Phase.FURY or _leaping or not p.launched:
		return
	if _flat(p.global_position, global_position) > COMET_REACH or p.global_position.y - _home.y > COMET_HEIGHT:
		return
	p.launched = false
	p.velocity = Vector3(0, 7, 0)   # she bounces off him
	Input.start_joy_vibration(p.device, 0.8, 0.8, 0.3)
	Sound.play("mavren_slam", -4.0)
	damage(COMET_DAMAGE)
	if phase == Phase.FURY and not dazed:
		_knocked_down()


## The comet knocked him down mid-attack: the attack stops, he stays open, then fights on.
func _knocked_down() -> void:
	_gen += 1
	var gen := _gen
	_shadow.visible = false
	dazed = true
	_flash(Color(1, 0.85, 0.3))
	await _wait(DAZE_TIME_WEAK_POINT if _knows_page(5) else DAZE_TIME)
	if gen != _gen:
		return
	dazed = false
	await _dash_away(gen)
	if gen == _gen:
		_attack_loop(gen)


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
	player.play_gesture()
	for other in _strike:
		if other != player and now - _strike[other] <= STRIKE_WINDOW:
			_final_strike()
			return


## Whether this player is close enough for the final strike right now.
func strike_ready(player: Node3D) -> bool:
	if phase != Phase.TOGETHER:
		return false
	var reach := STRIKE_REACH_KAYA if player.can_push_heavy else STRIKE_REACH_LIRA
	return _flat(player.global_position, global_position) <= reach and not player.dead


func _begin(next: Phase) -> void:
	_gen += 1
	phase = next
	dazed = false
	_strike.clear()
	_shadow.visible = false
	match next:
		Phase.SHIELD:
			global_position = _home
			_hint("boss_shield")
			_attack_loop(_gen)
		Phase.FURY:
			hp = FURY_HP
			hp_changed.emit(hp, FURY_HP)
			_hint("boss_fury")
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
		var target := _target_spot()
		if phase == Phase.SHIELD:
			await _shockwave_at(target, SHIELD_WARN, gen)
		else:
			await _leap_onto(target, gen)
			if gen != _gen:
				return
			dazed = true
			_flash(Color(1, 0.85, 0.3))
			await _wait(DAZE_TIME_WEAK_POINT if _knows_page(5) else DAZE_TIME)
			dazed = false
			if gen == _gen:
				await _dash_away(gen)


## Shield phase: a shockwave rolls out at a player's spot after a growing shadow.
func _shockwave_at(spot: Vector3, warn: float, gen: int) -> void:
	_face(spot)
	await _warn(spot, warn, gen)
	if gen != _gen:
		return
	_swing("attack")
	Sound.play("mavren_slam")
	_ring(spot)
	_hit_players(spot)


## Fury phase: he jumps up and lands on the spot the shadow showed.
func _leap_onto(spot: Vector3, gen: int) -> void:
	_face(spot)
	Sound.play("mavren_shadow_warning")
	_shadow_at(spot, FURY_WARN)
	await _wait(FURY_WARN - LEAP_TIME)
	if gen != _gen:
		return
	var start := global_position
	var t := create_tween()
	t.tween_method(func(f: float) -> void:
		var p := start.lerp(spot, f)
		p.y = start.y + sin(f * PI) * LEAP_HEIGHT
		global_position = p, 0.0, 1.0, LEAP_TIME)
	_leaping = true
	await t.finished
	_leaping = false
	if gen != _gen:
		return
	_shadow.visible = false
	_swing("stab")
	Sound.play("mavren_slam")
	_ring(spot)
	_hit_players(spot)


func _dash_away(gen: int) -> void:
	if points.is_empty():
		return
	Sound.play("mavren_spirit_dash")
	var to: Vector3 = get_node(points.pick_random()).global_position
	await _fade(0.9, 0.15)
	if gen == _gen:
		global_position = to
	_fade(0.0, 0.15)


## Hit three times: he staggers under the chandelier, which crashes down and cages him.
func _stagger_and_kneel(gen: int) -> void:
	var cage: Node3D = get_node(chandelier)
	var under := Vector3(cage.global_position.x, _home.y, cage.global_position.z)
	var t := create_tween()
	t.tween_property(self, "global_position", under, 0.8)
	await t.finished
	if gen != _gen:
		return
	Sound.play("mavren_stunned")
	$Body.scale = Vector3(1, 0.7, 1)   # on one knee
	if _anim:
		_anim.speed_scale = 0.1
	cage.drop()
	_hint("boss_together")


func _final_strike() -> void:
	phase = Phase.DONE
	_gen += 1
	Sound.play("final_blow")
	_flash(Color(1, 1, 1))
	await _fade(1.0, 1.5)
	collision_layer = 0
	defeated.emit()


## Fades the body and its horns together (0 = solid, 1 = gone).
func _fade(to: float, time: float) -> void:
	var t := create_tween().set_parallel(true)
	for m in _meshes():
		t.tween_property(m, "transparency", to, time)
	await t.finished


func _hit_players(spot: Vector3) -> void:
	for p in _players():
		if p.dead:
			continue
		var low: bool = p.global_position.y - _home.y < HIT_HEIGHT
		if _flat(p.global_position, spot) <= SLAM_RADIUS and low:
			if p.has_method("absorb_hit") and p.absorb_hit():
				continue   # Lira's light shield took the hit for Kaya
			p.die()


## Takes turns between Kaya and Lira, aiming at whoever is still standing.
func _target_spot() -> Vector3:
	var alive := _players().filter(func(p): return not p.dead)
	if alive.is_empty():
		return _home
	_next_target = (_next_target + 1) % alive.size()
	var p: Node3D = alive[_next_target]
	return Vector3(p.global_position.x, _home.y, p.global_position.z)


func _warn(spot: Vector3, time: float, gen: int) -> void:
	Sound.play("mavren_shadow_warning")
	_shadow_at(spot, time)
	await _wait(time)
	if gen == _gen:
		_shadow.visible = false


func _shadow_at(spot: Vector3, time: float) -> void:
	_shadow.global_position = spot + Vector3.UP * 0.03
	_shadow.scale = Vector3(0.2, 1, 0.2)
	_shadow.visible = true
	create_tween().tween_property(_shadow, "scale", Vector3.ONE, time)


func _ring(spot: Vector3) -> void:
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
	t.tween_property(ring, "scale", Vector3(SLAM_RADIUS, 1, SLAM_RADIUS), 0.25)
	t.tween_callback(ring.queue_free)


func _flash(color: Color) -> void:
	_glow.albedo_color = Color(color.r, color.g, color.b, 0.55)
	var t := create_tween()
	t.tween_property(_glow, "albedo_color:a", 0.0, 0.6)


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
	var wanted := {"channel": "channel_versus", "attack": "wk_sk_attack_versus", "stab": "attack3_stab"}[key] as String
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


## Whether the players found this page on the way (main.gd keeps the list).
func _knows_page(number: int) -> bool:
	var game := get_tree().get_first_node_in_group("hud")
	return game != null and number in game.pages


func _players() -> Array:
	return get_tree().get_nodes_in_group("player")


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _make_shadow() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = SLAM_RADIUS
	disc.bottom_radius = SLAM_RADIUS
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
