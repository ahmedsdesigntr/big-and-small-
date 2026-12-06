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
	main._boss_intro_seen = true   # no entrance clip here (test_polish checks it)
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
	await _no_flicker()
	await _looks_up()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Walk along walls, past furniture and into corners while the camera turns slowly: the camera must
## not jump around relative to the player (it used to shake at corners and furniture edges).
func _no_flicker() -> void:
	var settings = root.get_node("Settings")
	settings.split_screen = true
	var runs := [[0, "Kaya", Vector3(-3, 0.2, 2), [KEY_A]], [0, "Kaya", Vector3(0, 0.2, 2), [KEY_W]],
		[1, "Kaya", Vector3(0, 0.2, 2), [KEY_A]], [1, "Kaya", Vector3(0, 0.2, 2), [KEY_D, KEY_S]],
		[2, "Kaya", Vector3(-3, 0.2, 3), [KEY_A]], [2, "Kaya", Vector3(0, 0.2, 2), [KEY_W, KEY_D]],
		[0, "Lira", Vector3(-3, 0.2, 4), [KEY_LEFT]], [1, "Lira", Vector3(2, 0.2, 2), [KEY_RIGHT, KEY_DOWN]],
		[2, "Lira", Vector3(0, 0.2, 4), [KEY_LEFT, KEY_UP]], [3, "Kaya", Vector3(-6, 0.2, 6.3), [KEY_A]]]
	var jumps := 0
	for r in runs:
		main.load_room(r[0])
		await _frames(10)
		main.room.get_node(r[1]).global_position = r[2]
		var rig = main.find_child(r[1] + "Camera", true, false)
		await _frames(30)
		for k in r[3]:
			_key(k, true)
		var last: Vector3 = rig.camera.global_position - rig.global_position
		for f in 240:
			rig.yaw += 0.008
			await process_frame
			var off: Vector3 = rig.camera.global_position - rig.global_position
			if off.distance_to(last) > 0.3:
				jumps += 1
			last = off
		for k in r[3]:
			_key(k, false)
	_check("no camera shake along walls, furniture and corners (%d jumps in 2400 frames)" % jumps, jumps <= 4)


## Both players can look up with the right stick, Lira too (her camera used to hit the floor and tip down).
func _looks_up() -> void:
	for room in [0, 5]:
		main.load_room(room)
		await _frames(30)
		for who in ["Kaya", "Lira"]:
			var rig = main.find_child(who + "Camera", true, false)
			rig.pitch = rig.PITCH_MAX
			await _frames(90)
			var up: float = (-rig.camera.global_basis.z).y
			_check("room %d, %s looks up (view %.2f up)" % [room + 1, who, up], up > 0.5)
			_check("room %d, %s's camera stays above the floor" % [room + 1, who], rig.camera.global_position.y > rig.target.global_position.y + 0.1)
			rig.pitch = rig.PITCH_DEFAULT


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)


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
