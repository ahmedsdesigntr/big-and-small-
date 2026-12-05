extends SceneTree
## Headless check of scripts/polish.gd and scripts/progress.gd: room fades, graphics quality, hit-stop,
## hurt flash, Kaya and Lira's lines, forgiving jumps, floor sounds, the presenter key, save and Continue,
## the end screen. Run: <godot console exe> --headless --path . --script res://tests/test_polish.gd

const PROGRESS := preload("res://scripts/progress.gd")
const TEST_SAVE := "user://test_progress.cfg"

var _failed := 0
var main
var polish


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.split_screen = true
	settings.swapped = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	polish = main.polish
	_check("polish is there", polish != null and polish.is_in_group("polish"))

	# a room fades in from black
	main.start_game(0)
	await _frames(2)
	_check("a new room starts black", polish._fade.color.a > 0.8)
	await _seconds(2.5)   # the first room load is slow headless
	_check("then fades in (%.2f)" % polish._fade.color.a, polish._fade.color.a < 0.5)   # headless frames run slow; windowed it is 0.6 s
	_check("room 1's floor is wood (plain steps)", root.get_node("Sound").surface == "")

	# graphics: Low turns the heavy effects off, High brings back what the room had
	var env: Environment = main.room.find_children("*", "WorldEnvironment", true, false)[0].environment
	var had_fog := env.volumetric_fog_enabled
	polish.toggle_quality()
	_check("Low: no volumetric fog, no AO", not env.volumetric_fog_enabled and not env.ssao_enabled)
	_check("Low: 3D renders smaller", is_equal_approx(root.scaling_3d_scale, polish.LOW_3D_SCALE))
	polish.toggle_quality()
	_check("High: the room as it was made", env.volumetric_fog_enabled == had_fog and is_equal_approx(root.scaling_3d_scale, 1.0))

	# forgiving jumps
	var kaya = main.room.get_node("Kaya")
	await _frames(10)
	kaya.global_position.y += 0.6   # just off the ground, falling
	kaya._coyote = 0.1              # as if he walked off an edge a moment ago
	kaya._jump_queued = true
	await _frames(2)
	_check("coyote time: a jump just after leaving the ground still jumps", kaya.velocity.y > 1.0)
	await _frames(90)
	kaya.global_position.y += 0.8
	kaya._coyote = 0.0
	kaya.velocity.y = -6.0
	kaya._jump_queued = true        # pressed a moment before the feet touch
	var jumped := false
	for i in 30:
		await physics_frame
		if kaya.is_on_floor() == false and kaya.velocity.y > 1.0:
			jumped = true
			break
	_check("jump buffer: a press just before landing jumps on landing", jumped)

	# the courtyard has stone underfoot, the greenhouse grass, the ballroom marble
	for pair in [[2, "stone"], [3, "grass"], [6, "marble"]]:
		main.load_room(pair[0])
		await _frames(3)
		_check("room %d's floor is %s" % [pair[0] + 1, pair[1]], root.get_node("Sound").surface == pair[1])
		_check("its step sound exists", root.get_node("Sound")._stream("surf_" + pair[1]) != null)

	# a hit in the ballroom (hearts): hit-stop, red edge on Lira's half, and Kaya says something
	main.load_room(6)
	await _frames(20)
	var lira = main.room.get_node("Lira")
	if lira.max_hp > 0:
		lira.hurt(1, lira.global_position + Vector3.FORWARD)
		_check("hit-stop: the game freezes for a blink", Engine.time_scale < 0.5)
		_check("red edge on Lira's half (the right one)", polish._flash[1].modulate.a > 0.5)
		_check("Kaya says a line", polish._quip.visible and polish._quip.text.begins_with("Kaya: "))
		await _seconds(0.3)
		_check("then the game runs on", is_equal_approx(Engine.time_scale, 1.0))

	# presenter key: F9 finishes the room, the next one comes after the usual wait (with a fade)
	main.load_room(0)
	await _frames(20)
	var e := InputEventKey.new()
	e.physical_keycode = KEY_F9
	e.pressed = true
	Input.parse_input_event(e)
	await _seconds(main.NEXT_ROOM_DELAY + 0.6)
	_check("F9: on to room 2", main.room_index == 1)

	# save and Continue (a test file, never the real save)
	PROGRESS.path = TEST_SAVE
	settings.persist = true
	main.pages.assign([1, 2])
	main.story_choice = ""
	main.load_room(2)            # saves on the way in
	await _frames(5)
	_check("the game is saved on a room start", PROGRESS.has_save())
	main.to_main_menu()
	await _frames(3)
	_check("the main menu offers Continue", main.menu._list.get_child(0).text == polish.t("continue"))
	main.pages.clear()
	main.continue_game()
	await _frames(5)
	_check("Continue: back in room 3", main.room_index == 2)
	_check("Continue: the pages found are back", Array(main.pages) == [1, 2])
	_check("Continue: their parchment pieces are in place", main.parchment.found.size() == 2)
	PROGRESS.clear()
	_check("the save can be cleared", not PROGRESS.has_save())
	settings.persist = false

	# the end screen shows the run's numbers
	polish.deaths = 3
	var shown := false
	polish.end_screen()
	await _seconds(2.0)
	for layer in polish.get_children():
		if layer is CanvasLayer and layer.layer == 4:
			var texts: Array = layer.find_children("*", "Label", true, false).map(func(l): return l.text)
			shown = texts.has(polish.t("deaths") % 3)
	_check("the end screen shows the falls", shown)

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _seconds(s: float) -> void:
	await create_timer(s, true, false, true).timeout
