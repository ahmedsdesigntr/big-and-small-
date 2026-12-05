extends SceneTree
## Headless check of the fighting in the Demon's fury phase (room 7): L2 basic attacks for both,
## the jab combo, and the two solidarity moves (Lira's light shield on Kaya, Kaya throwing Lira).
##   <godot console exe> --headless --path . --script res://tests/test_combat.gd

var _failed := 0


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main.load_room(6)
	await _frames(20)
	var demon = main.room.get_node("Demon")
	var kaya = main.room.get_node("Kaya")
	var lira = main.room.get_node("Lira")
	demon._begin(demon.Phase.FURY)
	var full: int = demon.FURY_HP
	var at: Vector3 = demon.global_position
	lira.global_position = at + Vector3(-10, 0.2, 0)
	kaya.global_position = Vector3(at.x + 2.5, kaya.global_position.y, at.z)

	demon.dazed = false
	_jab(kaya)
	_check("a basic jab bounces off while he isn't dazed", demon.hp == full)
	demon.dazed = true
	kaya.combo = 0
	for i in 3:
		_jab(kaya)
	_check("jab, jab, heavy jab on the dazed Demon: 1 + 1 + 2", demon.hp == full - 4)

	kaya.light_up()
	kaya.combo = 0
	_jab(kaya)
	_check("Lira's light makes Kaya's punch hit harder (+1)", demon.hp == full - 6)
	demon._hit_players(kaya.global_position)
	_check("the light shield takes a Demon hit for Kaya", not kaya.dead and kaya.light_time == 0.0)

	# Lira shoots her spark at Kaya from the side away from the Demon
	lira.global_position = kaya.global_position + Vector3(4, 0, 0)
	lira.rotation.y = PI / 2.0   # facing -X, toward Kaya
	lira._attack_wait = 0.0
	lira.basic_attack()
	await _frames(20)
	_check("Lira's spark on Kaya gives him the light shield", kaya.light_time > 0.0)

	var before: int = demon.hp
	demon.dazed = false
	demon._leaping = false
	lira.global_position = at + Vector3(1, 1.5, 0)
	lira.launched = true
	demon.comet(lira)
	_check("Kaya throws Lira into him: a big hit", demon.hp == before - demon.COMET_DAMAGE)
	_check("and he is knocked down (dazed)", demon.dazed and not lira.launched)

	demon.struck(lira, "spark")
	_check("Lira's spark on the dazed Demon: the last hit starts the chandelier phase", demon.phase == demon.Phase.TOGETHER)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _jab(kaya) -> void:
	kaya._attack_wait = 0.0
	kaya.basic_attack()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
