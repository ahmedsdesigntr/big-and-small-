extends SceneTree
## Headless check of the Demon fight in room 7, played through with the real moves:
## shockwave hits restart only the phase, crystals drop the shield, Kaya's pounds on a dazed Demon,
## the chandelier cage, Kaya bracing it, Lira under it, the joint strike, then the ending.
##   <godot console exe> --headless --path . --script res://tests/test_boss.gd

var _failed := 0
var main
var demon
var kaya
var lira


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main.load_room(6)
	await _frames(20)
	var room = main.room
	_grab()
	_check("the fight starts in the shield phase", demon.phase == demon.Phase.SHIELD)

	# A shockwave on someone standing still: they die, but only the phase restarts.
	var died := false
	for i in 600:
		await physics_frame
		if kaya.dead or lira.dead:
			died = true
			break
	_check("a shockwave lands on a player who stands still", died)
	for i in 300:
		await physics_frame
		if not kaya.dead and not lira.dead:
			break
	_check("after a hit only the phase restarts (same room, both standing)", main.room == room and not kaya.dead and not lira.dead)
	_check("still the shield phase", demon.phase == demon.Phase.SHIELD)

	for c in ["CrystalFloor", "CrystalHigh", "CrystalBars"]:
		room.get_node(c).smash()
	await _frames(5)
	_check("three broken crystals start the fury phase", demon.phase == demon.Phase.FURY)

	# Fury: dodge every shadow; when he lands dazed, Kaya's jab combo (L2), then a pound next to him.
	for daze in 4:
		if demon.phase != demon.Phase.FURY:
			break
		var ok := false
		for i in 900:
			await physics_frame
			_dodge()
			if demon.dazed:
				ok = true
				break
		if not ok:
			break
		kaya.global_position = demon.global_position + Vector3(4.2, 0.2, 0)
		await _frames(4)
		kaya.combo = 0
		for jab in 3:
			kaya._attack_wait = 0.0
			kaya._on_button("attack")
		kaya._on_button("back")   # the pound ends his daze, so it comes last
		await _frames(4)
	_check("pounds and jab combos on the dazed Demon (no one hit meanwhile)", demon.phase == demon.Phase.TOGETHER)

	var cage = room.get_node("Chandelier")
	for i in 120:
		await physics_frame
		if cage.dropped and cage.collision_layer != 0:
			break
	_check("he kneels and the chandelier cages him", cage.dropped)
	var c: Vector3 = cage.global_position
	lira.global_position = c + Vector3(5.5, 0.2, 0)
	await _frames(10)
	_check("the cage stops Lira", lira.move_and_collide(Vector3(-3.5, 0, 0), true) != null)
	kaya.global_position = c + Vector3(0, 0.2, 5.2)
	await _frames(10)
	kaya._on_button("action")
	await _frames(30)
	_check("Kaya braces the chandelier up", kaya.bracing == cage and cage.is_open)
	_check("Lira runs under it", lira.move_and_collide(Vector3(-3.5, 0, 0), true) == null)
	lira.global_position = c + Vector3(2.3, 0.2, 0)
	await _frames(5)
	lira._on_button("gesture")
	await _frames(40)
	_check("one Triangle alone isn't the final strike", demon.phase == demon.Phase.TOGETHER)
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("both press Triangle: the final strike", demon.phase == demon.Phase.DONE)
	for i in 400:
		await physics_frame
		if main._ending:
			break
	_check("the ending plays", main._ending)
	for i in 900:
		await physics_frame
		main._skip_line = true
		if not main._ending:
			break
	_check("after the ending: back to the main menu", main.room == null and main.menu.visible and main.menu.screen == "main")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _grab() -> void:
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")


## Step out of a shadow before the slam lands (what a player does with the stick).
func _dodge() -> void:
	if not demon._shadow.visible:
		return
	var s: Vector3 = demon._shadow.global_position
	for p in [kaya, lira]:
		var flat: Vector2 = Vector2(p.global_position.x - s.x, p.global_position.z - s.z)
		if flat.length() < demon.SLAM_RADIUS + 1.5:
			var away: Vector2 = flat.normalized() if flat.length() > 0.1 else Vector2(1, 0)
			var spot: Vector2 = Vector2(s.x, s.z) + away * (demon.SLAM_RADIUS + 3.0)
			p.global_position = Vector3(clampf(spot.x, -12, 12), 0.2, clampf(spot.y, -8, 8))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
