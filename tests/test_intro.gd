extends SceneTree
## Headless check of the intro cinematic: it builds, plays every line, then hands over to Room 1.
## From the project folder:
##   <godot console exe> --headless --fixed-fps 60 --path . --script res://tests/test_intro.gd

var _failed := 0


func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.play_intro()
	var intro = main.get_node_or_null("Intro")
	_check("intro starts from the menu's Start", intro != null)
	_check("menu hides during the intro", not main.menu.visible)
	var said := {}
	var frames := 0
	while is_instance_valid(intro) and frames < 60 * 150:
		var v: AudioStreamPlayer = intro._voice
		if v.playing and v.stream:
			said[v.stream.resource_path.get_file()] = true
		await process_frame
		frames += 1
	_check("all 10 lines played (%d)" % said.size(), said.size() == 10)
	_check("intro ends by itself (%.1f s)" % (frames / 60.0), not is_instance_valid(intro))
	await process_frame
	_check("Room 1 starts after the intro", main.room != null and main.room_index == 0)
	# skipping
	main.queue_free()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.play_intro()
	intro = main.get_node("Intro")
	for i in 30:
		await process_frame
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ESCAPE
	ev.pressed = true
	root.push_input(ev)
	for i in 5:
		await process_frame
	_check("Esc skips the intro", not is_instance_valid(intro) and main.room != null)
	_check("the pause menu did not open on skip", not main.menu.visible)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
