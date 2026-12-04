extends SceneTree
## Headless check of stage 1 (the locked bedroom) inside the split-screen game. Run:
##   <godot console exe> --headless --path . --script res://tests/test_room_01.gd

var _failed := 0


func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(30)
	var room: Node3D = main.room
	var kaya = room.get_node("Kaya")
	var lira = room.get_node("Lira")
	var wardrobe: Node3D = room.get_node("Wardrobe")
	var door = room.get_node("Door")

	# Camera-relative movement: camera turned 90 degrees left, stick up walks toward -x.
	lira.view_yaw = PI / 2
	_check("stick follows the camera", lira.move_dir(Vector2(0, -1)).distance_to(Vector3(-1, 0, 0)) < 0.01)
	_check("each player has a split-screen camera", main.find_children("*Camera", "", true, false).size() == 2)

	# Lira starts in the cage; her spirit flies out through the bars.
	_check("cage holds Lira's body", lira.move_and_collide(Vector3(0, 0, -3), true) != null)
	var spirit = lira.spirit
	lira.send_spirit()
	spirit.global_position = Vector3(-3.5, 0.6, -4)
	_check("spirit passes the barred window", spirit.move_and_collide(Vector3(0, 0, -2), true) == null)
	spirit.global_position = Vector3(3.5, 0.6, -4)
	_check("room walls block the spirit", spirit.move_and_collide(Vector3(0, 0, -2), true) != null)
	lira.recall_spirit()

	# Lira can't push the wardrobe, Kaya can.
	var start_x := wardrobe.global_position.x
	lira.global_position = Vector3(2.0, 0.1, -4.2)
	lira.view_yaw = 0.0
	await _hold(KEY_LEFT, 40)
	_check("Lira can't push the wardrobe", absf(wardrobe.global_position.x - start_x) < 0.05)
	lira.global_position = Vector3(4.5, 0.1, -2.5)  # out of the way
	kaya.global_position = Vector3(-2.4, 0.1, -4.2)
	kaya.view_yaw = 0.0
	await _hold(KEY_D, 120)
	_check("Kaya pushes the wardrobe aside", wardrobe.global_position.x > start_x + 1.5)

	# The door is locked until Lira pulls the lever in the corridor.
	kaya.global_position = Vector3(0, 0.1, -3.6)
	_check("locked door blocks Kaya", kaya.move_and_collide(Vector3(0, 0, -3), true) != null)
	kaya._on_button("use")
	_check("Kaya can't pull Lira's lever", not door.is_open)
	lira.global_position = Vector3(1.8, 0.1, -6.2)
	await _frames(5)
	lira._on_button("use")
	await _frames(70)
	_check("lever opens the door", door.is_open)
	_check("Kaya walks through the open door", kaya.move_and_collide(Vector3(0, 0, -3), true) == null)

	# The clue on the bedside table.
	lira.global_position = Vector3(-3.6, 0.1, 3.6)
	await _frames(5)
	lira._on_button("use")
	_check("clue shows its card", main.card_text().begins_with("İpucu 1/5"))

	# Both in the exit: stage done.
	kaya.global_position = Vector3(-4.2, 0.1, -7.6)
	lira.global_position = Vector3(-4.2, 0.1, -6.4)
	await _frames(10)
	_check("both at the exit end the stage", room.get_node("Exit").done)

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _hold(key: Key, frames: int) -> void:
	_key(key, true)
	await _frames(frames)
	_key(key, false)
	await _frames(20)


func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
