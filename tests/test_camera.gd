extends SceneTree
## Headless check of the split-screen cameras in every room: each camera sees its player (no wall,
## ceiling or furniture between them), isn't stuck on the player's back, and stays put on a wall.
##   <godot console exe> --headless --path . --script res://tests/test_camera.gd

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
	for i in 7:
		main.load_room(i)
		await _frames(60)
		for who in ["Kaya", "Lira"]:
			_check_camera("room %d, %s" % [i + 1, who], main.find_child(who + "Camera", true, false))
	# Backed against the front wall of the bedroom (the wall the player cameras see in rooms 1-2).
	main.load_room(0)
	await _frames(20)
	main.room.get_node("Kaya").global_position = Vector3(-4, 0.2, 5.5)
	await _frames(80)
	_check_camera("Kaya against the bedroom's front wall", main.find_child("KayaCamera", true, false))
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check_camera(where: String, rig: Node3D) -> void:
	if rig == null:
		_check(where + ": has a camera", false)
		return
	var player: Node3D = rig.target
	var cam: Vector3 = rig.camera.global_position
	var q := PhysicsRayQueryParameters3D.create(cam, player.camera_focus(), 5)
	q.exclude = rig._ignored().map(func(n): return n.get_rid())
	var blocked = player.get_world_3d().direct_space_state.intersect_ray(q)
	_check(where + ": sees its player (nothing in between)", blocked.is_empty())
	var gap := cam.distance_to(player.camera_focus())
	_check(where + ": not stuck on the player (%.1f m away)" % gap, gap > player.camera_distance * 0.25)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
