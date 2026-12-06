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
	await _until(func(): return polish._fade.color.a < 0.05, 8.0)   # headless frames run slow; windowed it is 0.6 s
	_check("then fades in (%.2f)" % polish._fade.color.a, polish._fade.color.a < 0.05)
	_check("room 1's floor is wood (plain steps)", root.get_node("Sound").surface == "")

	# graphics: always the highest
	var env: Environment = main.room.find_children("*", "WorldEnvironment", true, false)[0].environment
	_check("light bounce and contact shadows on", env.ssil_enabled and env.ssao_enabled and env.volumetric_fog_enabled)
	_check("3D at full resolution", is_equal_approx(root.scaling_3d_scale, 1.0))
	var views: Array = main.find_children("*", "SubViewport", true, false)
	_check("both split-screen halves: 4x MSAA + SMAA, 8K shadow atlas", views.size() == 2 and views.all(func(v):
		return v.msaa_3d == Viewport.MSAA_4X and v.screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA and v.positional_shadow_atlas_size == 8192))
	var shadowed: int = main.room.find_children("*", "Light3D", true, false).filter(func(l):
		return (l is OmniLight3D or l is SpotLight3D) and l.shadow_enabled).size()
	_check("the room's strongest lamps cast shadows (%d)" % shadowed, shadowed >= mini(polish.SHADOW_LIGHTS, 3))
	_check("project: 4x MSAA, 8K directional shadows", ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") == 2
			and ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size") == 8192)
	_check("starts at the highest step (Q0, no mesh LOD)", polish.perf_level == 0 and views.all(func(v): return v.mesh_lod_threshold == 0.0))

	# a slow computer: the graphics step down, and back up
	polish.set_perf_level(2)
	_check("step 2: lower 3D resolution, no MSAA, no light bounce, mesh LOD on", root.scaling_3d_scale < 1.0
			and views.all(func(v): return v.scaling_3d_scale < 1.0 and v.msaa_3d == Viewport.MSAA_DISABLED and v.mesh_lod_threshold > 0.0)
			and not env.ssil_enabled and env.ssao_enabled)
	_check("step 2: no extra lamp shadows", main.room.find_children("*", "Light3D", true, false).all(func(l): return not l.has_meta("polish_shadow")))
	polish.set_perf_level(99)
	_check("never past the last step", polish.perf_level == polish.PERF_STEPS.size() - 1 and not env.volumetric_fog_enabled)
	polish.set_perf_level(0)
	_check("back at step 0: everything as before", is_equal_approx(root.scaling_3d_scale, 1.0) and env.ssil_enabled
			and env.volumetric_fog_enabled and views.all(func(v): return v.msaa_3d == Viewport.MSAA_4X and v.positional_shadow_atlas_size == 8192)
			and main.room.find_children("*", "Light3D", true, false).filter(func(l): return l.has_meta("polish_shadow")).size() > 0)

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

	# the ballroom's entrance clip: the first time in a run, with the game paused under it; not on a retry
	main.load_room(6)
	await _frames(3)
	_check("the boss room opens with its entrance clip", main.cinematic != null and main.cinematic.path == main.BOSS_ENTRANCE_VIDEO)
	_check("the game waits under the clip", paused)
	main.cinematic.end()
	await _frames(3)
	_check("after the clip: the fight's room runs", not paused and main.cinematic == null)
	main.load_room(6)
	await _frames(3)
	_check("the room again: no clip", main.cinematic == null and not paused)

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
	var badge_texts := []
	for layer in polish.get_children():
		if layer is CanvasLayer and layer.layer == 4:
			badge_texts = layer.find_children("*", "Label", true, false).map(func(l): return l.text)
	_check("the end screen shows the badges", badge_texts.has(polish.t("badges")) and badge_texts.has(polish.t("badge_pages")))
	polish.deaths = 0
	main.pages.assign([1, 2, 3, 4, 5, 6])
	main.story_choice = "fight"
	polish.play_time = 400.0
	_check("all four badges earned on a perfect run", polish.badges().all(func(b): return b[1]))
	polish.deaths = 2
	main.story_choice = "weapons"
	_check("falls and the weapons road leave those badges dim",
			not polish.badges()[0][1] and not polish.badges()[3][1] and polish.badges()[2][1])

	# a room's title card: on a new room, not again when the same room restarts
	main.start_game(1)
	await _until(func(): return polish._card.modulate.a > 0.9, 8.0)
	_check("a new room shows its title card", polish._card.modulate.a > 0.5 and polish._card_title.text != "")
	await _until(func(): return polish._card.modulate.a < 0.01, 15.0)
	main.restart_room()
	await _seconds(1.2)
	_check("a restart of the same room shows no card", polish._card.modulate.a < 0.1)

	# F3: the frame counter
	var f3 := InputEventKey.new()
	f3.physical_keycode = KEY_F3
	f3.pressed = true
	Input.parse_input_event(f3)
	await _frames(3)
	_check("F3 shows the frame counter", polish._fps.visible and polish._fps.text.ends_with("FPS"))

	# the final blow: slow motion, then full speed again
	polish.final_blow()
	await _frames(2)
	_check("final blow: slow motion", Engine.time_scale < 0.5)
	_check("final blow: a white flash", polish._white.color.a > 0.3)
	await _seconds(polish.SLOW_MO_TIME + 0.8)
	_check("then full speed again", is_equal_approx(Engine.time_scale, 1.0))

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


## Waits until `cond` is true, at most `limit` real seconds.
func _until(cond: Callable, limit: float) -> void:
	var start := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - start < limit * 1000.0:
		await process_frame
