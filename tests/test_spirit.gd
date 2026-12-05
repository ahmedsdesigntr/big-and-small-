extends SceneTree
## Headless check of Lira's spirit walk in the test room. From the project folder run:
##   <godot console exe> --headless --path . --script res://tests/test_spirit.gd
## Prints PASS/FAIL per check; exit code 1 if anything failed.

var _failed := 0


func _initialize() -> void:
	var room: Node3D = load("res://scenes/rooms/room_00_test.tscn").instantiate()
	root.add_child(room)
	for i in 30:  # let both characters land
		await physics_frame
	var lira = room.get_node("Lira")
	var rune: Node3D = room.get_node("Rune")
	var start: Vector3 = lira.global_position
	var through_bars := Vector3(-5, 0, 0)  # from Lira's side (x=3) across the fence at x=0

	_check("bars block Lira's body", lira.move_and_collide(through_bars, true) != null)

	lira.send_spirit()
	_check("spirit out freezes the body", lira.frozen)
	_check("spirit sight shows runes", rune.visible)

	lira.spirit.global_position = Vector3(3, start.y + 0.6, -1)
	_check("spirit passes bars", lira.spirit.move_and_collide(through_bars, true) == null)
	lira.spirit.global_position = Vector3(3, start.y + 0.6, 3)
	_check("iron blocks the spirit", lira.spirit.move_and_collide(through_bars, true) != null)

	lira.spirit.global_position = Vector3(0, start.y + 0.6, 3)  # inside the iron wall
	_check("body won't jump into a wall", not lira.jump_to_spirit())

	lira.spirit.global_position = Vector3(-2, start.y + 0.6, -1)
	_check("body jumps to the spirit", lira.jump_to_spirit() and lira.global_position.x < 0)
	_check("jump ends spirit form", not lira.frozen and not lira.spirit.visible and not rune.visible)

	lira.send_spirit()
	for i in int(lira.SPIRIT_TIME * 60) + 20:
		await physics_frame
	_check("spirit returns by itself after 4 s", not lira.frozen)

	var wing = load("res://ui/spirit_timeline.gd").new()
	root.add_child(wing)
	wing.run(1.0, 5.0)
	_check("wing opens with 5 feathers", wing.is_open() and wing.feather_count() == 5 and wing.feathers_left() == 5)
	wing.run(0.5, 2.5)
	_check("a feather falls each second (3 left at 2.5 s)", wing.feathers_left() == 3)
	wing.run(0.1, 0.5)
	_check("last feather at 0.5 s", wing.feathers_left() == 1 and wing.feather_count() == 5)
	wing.stop()
	_check("wing closes when the spirit is back", not wing.is_open())
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
