extends SceneTree
## Checks the polish fixes: coyote time, jump buffer, "Continue" (saved progress), full-screen switch,
## debug room keys off outside the editor.
##   <godot> --headless --path . --script res://tests/test_polish.gd

var _failed := 0


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")   # autoloads are not identifiers in a SceneTree script
	settings.persist = false   # never touch the real settings file
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	main.start_game(0)
	await _frames(30)
	var kaya = main.room.get_node("Kaya")

	# Coyote time: just off a ledge (not on the floor), a jump press still jumps.
	kaya.global_position.y += 3.0
	kaya.velocity = Vector3.ZERO
	kaya._coyote = kaya.COYOTE_TIME
	await physics_frame
	kaya._on_button("jump")
	await physics_frame
	_check("coyote time: jump right after leaving a ledge", kaya.velocity.y > 1.0)

	# No coyote long after: the press waits (buffer) and does nothing in mid-air.
	kaya.global_position.y += 6.0
	kaya.velocity = Vector3.ZERO
	kaya._coyote = 0.0
	await _frames(20)
	kaya._on_button("jump")
	await physics_frame
	_check("no jump in mid-air without coyote time", kaya.velocity.y < 0.0)

	# Jump buffer: pressed just before landing, it jumps on landing.
	await _until(func(): return kaya.is_on_floor(), 4.0)
	kaya.global_position.y += 0.4
	kaya.velocity = Vector3(0, -6, 0)
	await physics_frame
	kaya._on_button("jump")
	await _until(func(): return kaya.velocity.y > 1.0, 0.3)
	_check("jump buffer: a press just before landing still jumps", kaya.velocity.y > 1.0)

	# Continue: progress is saved on every room and restored with its pages.
	main.pages.append(1)
	main.load_room(2)
	await _frames(5)
	_check("progress saved: room 3", settings.progress_room == 2 and 1 in settings.progress_pages)
	main.to_main_menu()
	await _frames(2)
	main.continue_game()
	await _frames(10)
	_check("continue: back in room 3", main.room_index == 2 and main.room != null)
	_check("continue: the found page is still found", 1 in main.pages)
	main.load_room(6)
	await _frames(5)
	main.play_ending()
	await _frames(2)
	_check("the ending clears the progress", settings.progress_room == -1)

	# Full screen switch flips and remembers the choice.
	var was: bool = settings.fullscreen
	settings.toggle_fullscreen()
	_check("full screen switch", settings.fullscreen != was)
	settings.toggle_fullscreen()

	_check("room test keys follow the editor flag", main.debug_keys == OS.has_feature("editor"))

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _until(cond: Callable, timeout: float) -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await physics_frame
		t += 1.0 / 60.0


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
