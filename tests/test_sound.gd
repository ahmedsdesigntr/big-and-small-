extends SceneTree
## Headless check of the sounds: every sound name the code uses has a file, and the right sound
## plays for each event. Run: <godot console exe> --headless --path . --script res://tests/test_sound.gd

var _failed := 0
var main
var sound


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = false   # fixed room camera: the keys walk in fixed directions
	sound = root.get_node("Sound")
	_check_every_name_has_a_file()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	_check("menu music plays on the main menu", sound.current_music == "menu")
	main._boss_intro_seen = true   # the entrance clip silences the music while it plays (test_polish)
	for i in 7:
		main.load_room(i)
		await _frames(3)
		_check("room %d plays the %s music" % [i + 1, main.ROOM_MUSIC[i]], sound.current_music == main.ROOM_MUSIC[i])
	var r: Node3D = await _room(0)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	await _expect("Kaya's jump", "jump_kaya", func() -> void: kaya._jump_queued = true)
	await _expect("Kaya's footsteps", "step_kaya", func() -> void:
		kaya.global_position = Vector3(0.5, 0.1, -0.5)   # open floor, clear of the furniture
		kaya.velocity = Vector3.ZERO                     # still rising from the jump above otherwise
		_key(KEY_W, true), 70)
	_key(KEY_W, false)
	_check("Kaya's steps stomp like a giant", "giant_stomp" in sound.played)
	_check("the fireplace crackles in room 1", sound._loops.has("fire"))
	_check("room 1 has its background sound", sound._loops.has("ambience"))
	_check("Kaya's stomp throws up dust", r.get_children().any(func(c): return c is CPUParticles3D))
	await _expect("spirit out", "spirit_out", func() -> void: lira.send_spirit())
	await _expect("spirit back", "spirit_return", func() -> void: lira.recall_spirit())
	await _expect("Lira's body leaps to her spirit", "body_leap", func() -> void:
		lira.send_spirit()
		lira.spirit.global_position = Vector3(3.5, 0.3, 0.5)
		lira.jump_to_spirit())
	r = await _room(4)   # iron gallery: room to fly
	lira = r.get_node("Lira")
	kaya = r.get_node("Kaya")
	await _expect("a wing flap", "wing_flap", func() -> void:
		lira.global_position = Vector3(-8, 3, 2)
		lira.flap(), 2)
	await _expect("Kaya braces an iron gate", "iron_gate_open", func() -> void:
		kaya.global_position = Vector3(-7.2, 0.1, -2)
		kaya._on_button("action"), 45)   # he squats and grips first (kaya.gd GATE_GRIP)
	_check("holding the gate plays its loop", sound._loops.has("brace"))
	kaya._on_button("action")
	await _frames(2)
	_check("letting go stops the loop", not sound._loops.has("brace"))
	r = await _room(2)   # courtyard: crates and rubble
	kaya = r.get_node("Kaya")
	kaya.global_position = Vector3(-3, 0.1, 2)
	kaya.rotation.y = 0.0
	await _frames(5)
	await _expect("Kaya lifts a crate", "lift", func() -> void: kaya._on_button("use"))
	await _expect("Kaya throws it", "throw", func() -> void: kaya._on_button("action"))
	await _expect("the thrown crate lands", "land_crate", func() -> void: pass, 120)
	await _expect("ground pound", "ground_slam", func() -> void:
		kaya.global_position = Vector3(1, 0.1, 2.5)
		kaya._on_button("back"), 5)
	_check("the pound breaks the rubble with a crash", "wall_break" in sound.played)
	r = await _room(0)
	lira = r.get_node("Lira")
	await _expect("a lever", "lever_pull", func() -> void:
		lira.global_position = Vector3(7.0, 0.1, 2.6)
		await _frames(3)
		lira._on_button("use"))
	await _expect("a page", "clue_pickup", func() -> void:
		lira.global_position = Vector3(-8, 0.1, 1.8)
		await _frames(3)
		lira._on_button("use"))
	while main.cinematic:   # page 1's story cinematic and room scene (test_story.gd)
		main.cinematic.end()
		await _frames(3)
	await _expect("pause", "pause_in", func() -> void: main.toggle_pause())
	await _expect("resume", "pause_out", func() -> void: main.toggle_pause())
	await _expect("restart", "room_restart", func() -> void: main.restart_room())
	await _expect("menu click", "ui_click", func() -> void:
		main.toggle_pause()
		await _frames(3)
		main.menu._list.get_child(0).pressed.emit())
	for i in 7:   # every room but the rainy courtyard has a background loop that has a file
		var amb: Array = main.ROOM_AMBIENCE[i]
		if amb[0] != "":
			_check("room %d's background sound %s exists" % [i + 1, amb[0]], sound._stream(amb[0]) != null)
	r = await _room(6)   # the ballroom: hearts, so a hit hurts before it kills
	lira = r.get_node("Lira")
	if lira.max_hp > 0:
		await _expect("Lira is hit", "hurt_lira", func() -> void: lira.hurt(1, lira.global_position + Vector3.FORWARD))
	await _expect("Kaya dies", "death_kaya", func() -> void: r.get_node("Kaya").die())
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Every Sound.play / loop_on name used in the game's scripts must have a file.
func _check_every_name_has_a_file() -> void:
	var names := {}
	var plain := RegEx.create_from_string("\"([a-z_]+)\"")
	for path in ["res://scripts/player.gd", "res://scripts/kaya.gd", "res://scripts/lira.gd", "res://scripts/main.gd",
			"res://ui/menu.gd", "res://scenes/parts/lever.gd", "res://scenes/parts/door.gd", "res://scenes/parts/iron_gate.gd",
			"res://scenes/parts/plate.gd", "res://scenes/parts/cracked.gd", "res://scenes/parts/fragile.gd",
			"res://scenes/parts/crystal.gd", "res://scenes/parts/shield.gd", "res://scenes/parts/pushable.gd"]:
		for line in FileAccess.get_file_as_string(path).split("\n"):
			if "Sound.play(" in line or "Sound.loop_on(" in line or "[\"gesture" in line:
				for m in plain.search_all(line):
					var n: String = m.get_string(1)
					# loop keys and music names are not files; "jump_" + voice() is checked below
					if n in ["menu", "villa", "tension", "boss", "ending", "brace", "glide", "vent", "spirit", "ambience"] or n.ends_with("_"):
						continue
					names[n] = true
	for prefix in ["jump_", "step_"]:
		for who in ["kaya", "lira"]:
			names[prefix + who] = true
	var missing := names.keys().filter(func(n): return sound._stream(n) == null)
	_check("all %d sound names used in the code have files %s" % [names.size(), missing], missing.is_empty())
	for track in sound.MUSIC:
		_check("music '%s' exists" % track, ResourceLoader.exists(sound.MUSIC[track]))


func _expect(what: String, name: String, action: Callable, frames := 3) -> void:
	sound.played.clear()
	await action.call()
	await _frames(frames)
	_check("%s plays %s" % [what, name], name in sound.played)


func _room(i: int) -> Node3D:
	main.load_room(i)
	await _frames(20)
	return main.room


func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
