extends SceneTree
## Headless check of the Demon fight in room 7, played through with the real moves:
## shockwave hits restart only the phase, crystals drop the shield, Kaya's pounds on a dazed Demon,
## Kaya holding the stuck sword while Lira hits the heart, the final strike from his shoulder, the ending.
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

	# Hearts: his breath fire costs some, standing in it long enough costs them all; only the phase restarts.
	_check("in the fight Kaya and Lira have hearts", kaya.max_hp == demon.KAYA_HP and lira.max_hp == demon.LIRA_HP)
	var hurt := false
	for i in 900:
		await physics_frame
		if (kaya.hp < kaya.max_hp or lira.hp < lira.max_hp) and not kaya.dead and not lira.dead:
			hurt = true
			break
	_check("his breath fire costs hearts, it doesn't kill at once", hurt)
	_check("three gobs of breath at once", demon.breath_spots.size() == 3)
	_check("standing in the fire slows them", kaya.slowed_left > 0.0 or lira.slowed_left > 0.0)
	var died := false
	for i in 4000:
		await physics_frame
		if kaya.dead or lira.dead:
			died = true
			break
		for i2 in 2:   # stand still in the fire: no dodging
			var p = [kaya, lira][i2]
			if demon.breath_spots.size() > i2 and not p.dead:
				var b: Vector3 = demon.breath_spots[i2]
				p.global_position = Vector3(b.x, 0.2, b.z)
	_check("out of hearts: the player dies", died)
	for i in 300:
		await physics_frame
		if not kaya.dead and not lira.dead:
			break
	_check("after a hit only the phase restarts (same room, both standing)", main.room == room and not kaya.dead and not lira.dead)
	_check("the hearts fill up again", kaya.hp == kaya.max_hp and lira.hp == lira.max_hp)
	_check("still the shield phase", demon.phase == demon.Phase.SHIELD)

	for c in ["CrystalFloor", "CrystalGiant", "CrystalHigh", "CrystalBars"]:
		room.get_node(c).smash()
	await _frames(5)
	_check("four broken crystals start the fury phase", demon.phase == demon.Phase.FURY)

	# Fury: dodge every breath pool and the sword's circle; when his sword sticks, Kaya holds it down (Circle) and Lira, at the top
	# of the blade, hits his heart with her spark (L2) until he pulls it out.
	for round in 6:
		if demon.phase != demon.Phase.FURY:
			break
		var ok := false
		for i in 900:
			await physics_frame
			_dodge()
			if demon.dazed and is_instance_valid(demon._sword):
				ok = true
				break
		if not ok:
			break
		var sword = demon._sword
		var side: Vector3 = demon._fwd.cross(Vector3.UP).normalized()
		kaya.global_position = sword.base + side * 2.6 + Vector3.UP * 0.2
		await _frames(3)
		kaya._on_button("action")
		lira.global_position = sword.top + Vector3.UP * 0.3
		lira.look_at(Vector3(demon.global_position.x, lira.global_position.y, demon.global_position.z), Vector3.UP)
		for spark in 4:
			await _frames(45)
			if demon.phase != demon.Phase.FURY or not demon.dazed:
				break
			lira._on_button("attack")
		await _frames(10)
		kaya.global_position = demon._home + Vector3(-4, 0.2, 21)
		lira.global_position = demon._home + Vector3(4, 0.2, 21)
	_check("Kaya holds the sword, Lira hits the heart from the blade (no one hit meanwhile)", demon.phase == demon.Phase.TOGETHER)

	await _frames(40)
	_check("his heart broken: he kneels", demon._heart.visible)
	var heart: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 12.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	lira._on_button("gesture")
	await _frames(5)
	_check("Lira climbs onto Kaya's shoulder", lira.carrier == kaya)
	_check("too far from the heart: not yet", not demon.strike_ready(kaya))
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 5.0)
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


## Step out of the breath's rings and the sword's circle before they land (what a player does with the stick).
func _dodge() -> void:
	var danger: Array = []
	for b in demon.breath_spots:
		danger.append([Vector2(b.x, b.z), 2.4 + 1.5])
	if demon._shadow.visible:
		var s: Vector3 = demon._shadow.global_position
		danger.append([Vector2(s.x, s.z), demon.ULT_RADIUS + 1.5])
	for p in [kaya, lira]:
		if _clear(Vector2(p.global_position.x, p.global_position.z), danger):
			continue
		for x in range(-12, 13, 3):
			for z in range(-8, 9, 4):
				if _clear(Vector2(x, z), danger):
					p.global_position = Vector3(x, 0.2, z)
					return


func _clear(at: Vector2, danger: Array) -> bool:
	for d in danger:
		if at.distance_to(d[0]) < d[1]:
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
