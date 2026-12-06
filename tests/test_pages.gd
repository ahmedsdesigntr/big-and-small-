extends SceneTree
## Headless check of the pages and the powers they teach:
##   pages 1-4 are required to leave a room, pages 5-6 are optional;
##   secret scroll 5 gives Kaya the Steel Gloves (close), scroll 6 gives Lira the Light Wand (from afar);
##   the slot on the right of each half, equip / unequip, L2; damage on the Demon.
##   <godot console exe> --headless --path . --script res://tests/test_pages.gd

var _failed := 0
var main


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main.start_game(3)
	await _frames(20)
	_check("room 4: the exit waits for the page (pages 1-4 are required)", not await _exit_ready_without_page())
	for i in [4, 5]:
		main.load_room(i)
		await _frames(20)
		_check("room %d: the exit opens without its page (pages 5-6 are optional)" % (i + 1), await _exit_ready_without_page())

	main.start_game(4)
	await _frames(20)
	var kaya = main.room.get_node("Kaya")
	var lira = main.room.get_node("Lira")
	_check("no power before page 5", kaya.ability == "" and lira.ability == "")
	var huds: Array = main._huds.get_children().filter(func(n): return n.get_script() == load("res://ui/equip_hud.gd"))
	_check("each player has a slot on the right", huds.size() == 2 and huds[0].player == kaya and huds[1].player == lira)
	_check("the empty slot says which page teaches it", huds[0]._power.text == "Boş" and "5" in huds[0]._state.text)
	await _take_page(lira)
	await _frames(3)
	_check("scroll 5: Kaya gets the Steel Gloves", kaya.ability == "punch" and kaya.equipped)
	_check("the card says so", "Çelik Eldivenler" in main.card_text())
	await _frames(2)
	huds = main._huds.get_children().filter(func(n): return n.get_script() == load("res://ui/equip_hud.gd"))   # rebuilt after the scene
	_check("the slot shows it", huds[0]._power.text == "Çelik Eldivenler")
	main.load_room(5)
	await _frames(20)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")
	_check("the power stays in the next room", kaya.ability == "punch")
	main.room.get_node("SealBox").smash()
	await _frames(2)
	await _take_page(lira)
	await _frames(3)
	_check("scroll 6: Lira gets the Light Wand", lira.ability == "bolt")
	_check("scroll 6 plays its clip", main.cinematic != null and main.cinematic.get_script() == load("res://scenes/story/video_clip.gd")
			and main.cinematic.path == "res://scenes/story/scroll6.ogv")
	_check("the game is paused under the clip", paused)
	await create_timer(4.0).timeout   # a while into the clip, then skipped
	if main.cinematic:
		main.cinematic.end()
	await _frames(5)
	_check("after the scroll's cinematic: the game runs, the wand is in her hand", not paused and main.cinematic == null and lira.equipped)

	# Controller: D-pad right equips / unequips, L2 uses it.
	await _pad_button(JOY_BUTTON_DPAD_RIGHT, 1)
	_check("D-pad right unequips Lira's spell", not lira.equipped)
	await _l2(1)
	var sparks: Array = main.room.find_children("*", "Area3D", true, false).filter(func(n): return n.get_script() == load("res://scenes/parts/fairy_bolt.gd"))
	_check("L2 while unequipped: the basic spark, not the spell", sparks.size() == 1 and sparks[0].kind == "spark")
	await _frames(120)   # the spark flies out before the spell test below
	await _pad_button(JOY_BUTTON_DPAD_RIGHT, 1)
	await _l2(1)
	var bolts: Array = main.room.get_children().filter(func(n): return n.get_script() == load("res://scenes/parts/fairy_bolt.gd"))
	_check("D-pad right equips again, L2 casts a light bolt", lira.equipped and bolts.size() == 1)

	# The Demon: the shield stops the powers, then they hurt him.
	main._boss_intro_seen = true   # no entrance clip here
	main.load_room(6)
	await _frames(20)
	var room = main.room
	var demon = room.get_node("Demon")
	kaya = room.get_node("Kaya")
	lira = room.get_node("Lira")
	_check("in the ballroom both still have their powers", kaya.ability == "punch" and lira.ability == "bolt")
	kaya.global_position = demon.global_position + Vector3(0, 0.2, 4)
	await _frames(5)
	kaya._on_button("attack")
	await _frames(3)
	_check("the shield stops the Steel Gloves", demon.phase == demon.Phase.SHIELD)
	for c in ["CrystalFloor", "CrystalGiant", "CrystalHigh", "CrystalBars", "CrystalPerch", "CrystalPedestal"]:
		room.get_node(c).smash()
	await _frames(3)
	var hp_before: int = demon.hp
	kaya.global_position = demon.global_position + Vector3(0, 0.2, 4)
	await _frames(40)
	demon.dazed = true   # stands in for his sword stuck in the floor (test_combat.gd plays the real one)
	kaya._attack_wait = 0.0
	kaya._on_button("attack")
	await _frames(45)    # the heavy swing lands 0.6 s after the press (kaya.gd SWING_HIT)
	_check("the Steel Gloves hurts the Demon", demon.hp < hp_before or demon.phase != demon.Phase.FURY)
	hp_before = demon.hp
	kaya.global_position = Vector3(-10, 0.2, 7)
	lira.global_position = demon.global_position + Vector3(0, 0.2, 9)
	lira.look_at(Vector3(demon.global_position.x, lira.global_position.y, demon.global_position.z), Vector3.UP)
	await _frames(2)
	demon.dazed = true
	lira._on_button("attack")
	await _frames(40)
	_check("the Light Wand hurts him from afar", demon.hp < hp_before or demon.phase != demon.Phase.FURY)
	_check("the boss bar shows his health", main._boss_bar.visible and int(main._boss_bar.value) == demon.hp)
	_check("page 5's weak point: Kaya holds the sword down longer", demon._knows_page(5) and demon.HELD_TIME_WEAK_POINT > demon.HELD_TIME)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Both players in the exit with the page still on the floor: can they leave?
func _exit_ready_without_page() -> bool:
	var exit = main.room.get_node("Exit")
	main.room.get_node("Kaya").global_position = exit.global_position + Vector3(-1.2, 0.2, 0)
	main.room.get_node("Lira").global_position = exit.global_position + Vector3(1.2, 0.2, 0)
	await _frames(10)
	return exit.ready_to_leave()


func _take_page(lira: Node3D) -> void:
	var page = main.room.get_node("Page")
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await _frames(3)   # the page's zone notices her on the next physics step
	page.try_use(lira)
	for i in 6:   # scroll 5 plays its short scene (test_story.gd); end it here (scroll 6's clip is checked below)
		await _frames(2)
		while main.cinematic and main.cinematic.get_script() != load("res://scenes/story/video_clip.gd"):
			main.cinematic.end()
			await _frames(3)


func _pad_button(button: JoyButton, device: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.device = device
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _l2(device: int) -> void:
	for value in [1.0, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_LEFT
		e.axis_value = value
		e.device = device
		Input.parse_input_event(e)
		await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
