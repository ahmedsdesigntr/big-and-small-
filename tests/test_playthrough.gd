extends SceneTree
## The whole game in one go, the way players go through it: main menu -> intro -> rooms 1..7 (the gold door
## after page 4, so the two secret scrolls too) -> the boss -> the ending -> back to the main menu.
## The puzzles themselves are checked room by room in test_rooms.gd; here each room's page is taken, its
## cinematic skipped, and both players stand in the exit and press Triangle together.
##   <godot console exe> --headless --path . --script res://tests/test_playthrough.gd
##   windowed with a folder argument also saves a picture of every room:  ... -- C:/some/folder/pt

var _failed := 0
var main
var _shots := ""


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	_shots = args[0] if args.size() > 0 else ""
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	_check("the game opens on the main menu", main.menu.visible and main.menu.screen == "main")
	_shot("00_menu")

	print("== INTRO")
	main.play_intro()
	var t := 0.0
	while main.room == null and t < 150.0:
		await create_timer(0.5).timeout
		t += 0.5
		if is_equal_approx(t, 6.0):
			_shot("00_intro")
	_check("the intro plays and hands over to room 1 (%.0f s)" % t, main.room != null and main.room_index == 0)

	var order := [0, 1, 2, 3, 4, 5, 6]
	for index in order:
		print("== ROOM %d" % (index + 1))
		_check("room %d is loaded" % (index + 1), main.room != null and main.room_index == index)
		if main.room_index != index:
			break
		await create_timer(2.0).timeout
		_shot("%02d_room" % (index + 1))
		if index == 6:
			if main.cinematic:   # the entrance clip, if it is still playing
				main.cinematic.end()
			await _frames(3)
			_check("7: the boss room starts clear, no parchment over it", main.parchment._dim.color.a < 0.05 and not paused)
			await _boss()
			break
		await _take_page(index)
		if index == 3:
			_check("4: after page 4 the gold and red doors stand", main.room.get_node_or_null("StoryDoors") != null)
		if index in [4, 5]:
			var who = main.room.get_node("Kaya" if index == 4 else "Lira")
			_check("%d: the secret scroll gives a legendary weapon" % (index + 1), String(who.ability) != "")
		await _leave(index)

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _take_page(index: int) -> void:
	var page = main.room.get_node_or_null("Page")
	if page == null:
		return
	if not page.visible:
		page.show()   # (hidden in a box or behind a puzzle: solved in test_rooms.gd)
	var lira = main.room.get_node("Lira")
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await _frames(3)
	page.try_use(lira)
	await _frames(30)
	_check("%d: the page is taken" % (index + 1), page.is_taken)
	if main.cinematic:
		await create_timer(3.0).timeout
		_shot("%02d_page" % (index + 1))
	var waited := 0
	while main.cinematic and waited < 60:
		main.cinematic.end()
		await _frames(10)
		waited += 1
	_check("%d: the page's scene ends and the game runs" % (index + 1), main.cinematic == null and not paused)
	main.close_card()
	await create_timer(4.0).timeout   # the parchment piece flies in
	var t := 0.0
	var shown := false
	while (main.parchment._busy or paused) and t < 40.0:   # the last piece: the whole parchment's secret
		await create_timer(0.5).timeout
		t += 0.5
		if main.parchment._dim.color.a > 0.5 and not shown:
			shown = true
			_check("%d: the whole parchment pauses the game while it is read" % (index + 1), paused)
			_shot("%02d_secret" % (index + 1))
			await create_timer(2.5).timeout
			await _key(KEY_ENTER)   # any button closes it
	_check("%d: the game runs again before leaving" % (index + 1), not paused and main.parchment._dim.color.a < 0.05)


func _leave(index: int) -> void:
	var exit = main.room.get_node("Exit")
	var kaya = main.room.get_node("Kaya")
	var lira = main.room.get_node("Lira")
	for p in [kaya, lira]:
		if p.get("carrier") != null and p.carrier:
			p._on_button("gesture")
	kaya.global_position = exit.global_position + Vector3(-0.8, 0.3, 0)
	lira.global_position = exit.global_position + Vector3(0.8, 0.3, 0)
	await _frames(10)
	_check("%d: both stand in the exit, it is ready" % (index + 1), exit.ready_to_leave())
	_shot("%02d_exit" % (index + 1))
	exit.gesture(kaya)
	exit.gesture(lira)
	_check("%d: Triangle together finishes the room" % (index + 1), exit.done)
	var t := 0.0
	while main.room_index == index and t < 40.0:   # (the whole parchment's secret pauses the game after room 6)
		await create_timer(0.5).timeout
		t += 0.5


## The boss fight the short way (test_boss.gd checks it in detail): the crystals, the sword, the heart.
func _boss() -> void:
	var room = main.room
	var demon = room.get_node("Demon")
	var kaya = room.get_node("Kaya")
	var lira = room.get_node("Lira")
	for i in 300:
		await physics_frame
		if demon.fighting():
			break
	_check("7: the fight starts", demon.fighting())
	await create_timer(3.0).timeout
	_shot("07_fight")
	for c in ["CrystalFloor", "CrystalGiant", "CrystalHigh", "CrystalBars", "CrystalPerch", "CrystalPedestal"]:
		room.get_node(c).smash()
	await _frames(5)
	_check("7: six crystals broken: fury", demon.phase == demon.Phase.FURY)
	for round in 12:
		if demon.phase != demon.Phase.FURY:
			break
		var ok := false
		for i in 900:
			await physics_frame
			_dodge(demon, kaya, lira)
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
		lira.global_position = sword.base + (sword.top - sword.base) * 0.12 + Vector3.UP * 0.4
		await _frames(4)
		for k in 10:
			lira._on_button("jump")   # she grabs the blade and climbs it (Cross)
		_grip(true)                   # and holds on (Square) through his tugs
		if round == 0:
			await _frames(20)
			_shot("07_sword")
		for spark in 6:
			await _frames(40)
			if demon.phase != demon.Phase.FURY or not demon.dazed:
				break
			if demon.slap_spot != Vector3.INF and kaya.bracing == sword:
				kaya._on_button("action")   # step out of his slap
				kaya.global_position += demon._fwd * 3.5
			elif demon.slap_spot == Vector3.INF and kaya.bracing == null and is_instance_valid(sword):
				kaya.global_position = sword.base + side * 2.6 + Vector3.UP * 0.2
				await _frames(2)
				kaya._on_button("action")
			lira._on_button("attack")
		_grip(false)
		await _frames(10)
		for p in [kaya, lira]:
			p.velocity = Vector3.ZERO
			p.launched = false
		kaya.global_position = demon._home + Vector3(-4, 0.2, 21)
		lira.global_position = demon._home + Vector3(4, 0.2, 21)
	_check("7: sword held, heart hit: he kneels", demon.phase == demon.Phase.TOGETHER)
	await _frames(40)
	var blade = demon.final_sword
	kaya.global_position = blade.base + Vector3(0, 0.2, 2.0)
	await _frames(3)
	kaya._on_button("action")   # he picks up the King's sword
	await _frames(5)
	var heart: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 5.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	lira._on_button("gesture")
	await _frames(40)
	_shot("07_heart")
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("7: both press Triangle: the final strike", demon.phase == demon.Phase.DONE)
	print("== ENDING")
	for i in 2400:   # the Demon's death scene (boss_death.gd, ~12 s) comes first
		await physics_frame
		if main._ending:
			break
	_check("the ending plays", main._ending)
	await create_timer(3.0).timeout
	_shot("08_ending")
	for i in 1500:
		await physics_frame
		main._skip_line = true
		if i == 600:
			_shot("09_end_screen")
		if not main._ending:
			break
	if main._ending:   # the end screen waits for a button
		for k in [KEY_ENTER, KEY_ESCAPE]:
			await _key(k)
		await create_timer(2.0).timeout
	_check("after the ending: back to the main menu", main.room == null and main.menu.visible and main.menu.screen == "main")
	_shot("10_menu_again")


## Step out of the breath's fire and the sword's red circle (what players do with the stick).
func _dodge(demon, kaya, lira) -> void:
	var danger: Array = []
	for b in demon.breath_spots:
		danger.append([Vector2(b.x, b.z), 3.9])
	if demon._shadow.visible:
		var s: Vector3 = demon._shadow.global_position
		danger.append([Vector2(s.x, s.z), demon.ULT_RADIUS + 1.5])
	for p in [kaya, lira]:
		if _clear(Vector2(p.global_position.x, p.global_position.z), danger):
			continue
		var moved := false
		for x in range(-3, 32, 3):   # inside the ballroom (x -6..34), in front of him
			for z in range(-8, 3, 4):
				if not moved and _clear(Vector2(x, z), danger):
					p.global_position = Vector3(x, 0.2, z)
					moved = true


var _gripping := false

## Lira's Square key (her keyboard's "use") held down or let go.
func _grip(on: bool) -> void:
	var lira = main.room.get_node_or_null("Lira")
	if on == _gripping or lira == null:
		return
	_gripping = on
	var e := InputEventKey.new()
	e.physical_keycode = lira.KEYS[lira.device].use
	e.keycode = e.physical_keycode
	e.pressed = on
	Input.parse_input_event(e)


func _clear(at: Vector2, danger: Array) -> bool:
	for d in danger:
		if at.distance_to(d[0]) < d[1]:
			return false
	return true


func _shot(name: String) -> void:
	if _shots == "" or DisplayServer.get_name() == "headless":
		return
	root.get_texture().get_image().save_png("%s_%s.png" % [_shots, name])


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
