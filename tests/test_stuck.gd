extends SceneTree
## Soft-lock guards found by playtesting: lost crates come back, nothing is dropped inside a wall,
## a stuck room can be restarted, Lira with her spirit out can't be lifted.
##   <godot> --headless --path . --script res://tests/test_stuck.gd

var _failed := 0


func _initialize() -> void:
	await process_frame
	root.get_node("Settings").persist = false   # never write the real settings or save file
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	main.load_room(2)  # courtyard: has crates (skips the main menu)
	await _frames(30)
	var room: Node3D = main.room
	var kaya = room.get_node("Kaya")
	var lira = room.get_node("Lira")
	var crates := get_nodes_in_group("liftable").filter(func(n): return n is CharacterBody3D and not n.is_in_group("player"))
	_check("room has crates", crates.size() > 0)
	var crate: CharacterBody3D = crates[0]
	var home := crate.global_position

	# 1. A crate that falls out of the world comes back.
	crate.global_position = Vector3(0, -20, 0)
	await _frames(5)
	_check("lost crate returns home", crate.global_position.distance_to(home) < 0.5)

	# 2. Dropping next to a wall never puts the crate inside it.
	kaya.global_position = Vector3(0, 0.1, 0)
	var wall_hits := 0
	for angle in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		kaya.global_position = _near_wall(room)
		kaya.rotation.y = angle
		await _frames(10)
		crate.global_position = kaya.global_position + Vector3(0, 2, 0)
		kaya.held = null
		if not kaya.lift_nearest():
			crate.global_position = kaya.global_position + Vector3(1.5, 0.2, 0)
			kaya.lift_nearest()
		if kaya.held == null:
			continue
		kaya.drop_held()
		await _frames(2)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = crate.get_node("BodyShape").shape
		q.transform = Transform3D(Basis(), crate.global_position + Vector3(0, 1, 0))
		q.collision_mask = 1
		q.exclude = [crate.get_rid(), kaya.get_rid(), lira.get_rid()]
		if not crate.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			wall_hits += 1
	_check("dropped crate never lands inside a wall", wall_hits == 0)

	# 3. Lira with her spirit out can't be picked up.
	kaya.held = null
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	lira.send_spirit()
	var picked: bool = kaya.lift_nearest() and kaya.held == lira
	_check("frozen Lira is not lifted", not picked)
	if kaya.held:
		kaya.drop_held()
	lira.recall_spirit()

	# 4. Restarting reloads the room (main.gd: touchpad / Backspace).
	var old_room: Node3D = main.room
	main.restart_room()
	await _frames(3)
	_check("restart loads a fresh room", main.room != old_room and is_instance_valid(main.room))
	_check("restart keeps the room number", main.room_index == 2)

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## A spot beside the room's first wall-like static body, to provoke a drop into it.
func _near_wall(room: Node3D) -> Vector3:
	for n in room.find_children("*", "StaticBody3D", true, false):
		if n.is_in_group("cutaway"):
			continue
		for c in n.get_children():
			if c is CollisionShape3D and c.shape is BoxShape3D and c.shape.size.y > 3.0:
				return n.global_position + Vector3(0, 0, c.shape.size.z / 2.0 + 2.2) - Vector3(0, n.global_position.y, 0) + Vector3(0, 0.1, 0)
	return Vector3(0, 0.1, 0)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
