extends SceneTree
## Headless check of Kaya's fighting moves (kaya.gd basic_attack / clap_attack, scenes/parts/fx/kaya_power.gd):
## three swinging punches fill his hands with power, the next L2 claps and the wave hurts the Demon from
## afar and breaks a crystal in its arc; unused power fades after CHARGE_TIME.
##   <godot console exe> --headless --path . --script res://tests/test_kaya_clap.gd

var _failed := 0
var demon
var kaya
var main


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main._boss_intro_seen = true   # no entrance clip here
	main.load_room(6)
	await _frames(20)
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	main.room.get_node("Lira").global_position = demon._home + Vector3(-10, 0.2, 12)   # in the room, out of the way
	demon._begin(demon.Phase.FURY)
	demon.process_mode = Node.PROCESS_MODE_DISABLED   # he stands still: only Kaya's moves are tested here
	demon._gen += 1                                   # and his running stab loop gives up
	await _frames(2)

	_check("Kaya has the fight clips", _has_clips())
	# three swings, every one counts (they miss: he is far away)
	_face(demon.global_position + Vector3(0, 0, 9), demon.global_position)
	for i in 3:
		await _press()
	_check("three swings: not charged before the third lands", not kaya.charged)
	await _seconds(kaya.SWING_HIT + kaya.CHARGE_DELAY + 0.2)
	_check("after the third swing his hands fill with power", kaya.charged and kaya._power.is_charged())

	# the clap from 9 m: only the wave can reach him
	_face(demon.global_position + Vector3(0, 0, 9), demon.global_position)
	await _frames(2)
	demon.dazed = true
	var hp: int = demon.hp
	await _press()
	_check("the fourth press claps (the power is spent)", not kaya.charged)
	await _seconds(kaya.CLAP_HIT + kaya._power.WAVE_TIME + 0.3)
	_check("the clap wave hurts the dazed Demon from afar: 3", demon.hp == hp - demon.DAMAGE["clap"][0])

	# unused power fades
	await _seconds(1.0)
	for i in 3:
		await _press()
	await _seconds(kaya.SWING_HIT + kaya.CHARGE_DELAY + 0.2)
	_check("charged again", kaya.charged)
	await _seconds(kaya.CHARGE_TIME + 0.3)
	_check("unused, the power fades after %d s" % int(kaya.CHARGE_TIME), not kaya.charged and not kaya._power.is_charged())

	# the wave breaks the giant's crystal in front of him
	var crystal = main.room.get_node("CrystalGiant")
	var back: Vector3 = crystal.global_position + Vector3(0, 0, 7.0)
	_face(Vector3(back.x, 0.2, back.z), crystal.global_position)
	await _frames(3)
	for i in 3:
		await _press()
	await _seconds(kaya.SWING_HIT + kaya.CHARGE_DELAY + 0.2)
	await _press()
	await _seconds(kaya.CLAP_HIT + kaya._power.WAVE_TIME + 0.3)
	_check("the clap wave breaks the crystal 7 m away", crystal.broken)
	_check("the hit-stop gave the time back", is_equal_approx(Engine.time_scale, 1.0))
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _has_clips() -> bool:
	var ap: AnimationPlayer = kaya.get_node("Model").find_child("AnimationPlayer", true, false)
	for n in ["haymaker_R", "haymaker_L", "charge", "charged", "clap"]:
		if not ap.has_animation(n):
			return false
	return true


## Stands Kaya at `at` facing `target`.
func _face(at: Vector3, target: Vector3) -> void:
	kaya.global_position = Vector3(at.x, 0.2, at.z)
	kaya.velocity = Vector3.ZERO
	kaya.look_at(Vector3(target.x, kaya.global_position.y, target.z), Vector3.UP)


## Presses L2 once the last attack allows it.
func _press() -> void:
	while kaya._attack_wait > 0.0:
		await physics_frame
	kaya._on_button("attack")
	await physics_frame


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
