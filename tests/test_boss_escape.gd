extends SceneTree
## The Demon must be escapable: Kaya, walking (not running) and reacting 0.5 s after the shadow
## appears, gets out of every slam in both phases. Also checks the ballroom gives room to run.
##   <godot> --headless --path . --script res://tests/test_boss_escape.gd

const REACTION := 0.5
var _failed := 0


func _initialize() -> void:
	await process_frame
	root.get_node("Settings").persist = false   # never write the real settings or save file
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(2)
	main.load_room(6)
	await _frames(30)
	var room: Node3D = main.room
	var kaya = room.get_node("Kaya")
	var lira = room.get_node("Lira")
	var demon = room.get_node("Demon")

	var floor_size: Vector3 = room.get_node("Build/Floor/Shape").shape.size
	_check("ballroom is at least 38 x 32 m (room to run from the 10 m King)", floor_size.x >= 38.0 and floor_size.z >= 32.0)

	lira.global_position = Vector3(-3, 0.1, 2)  # a front corner, out of the way: every slam goes to Kaya
	for phase_name in ["shield", "fury"]:
		if phase_name == "fury":
			demon._begin(demon.Phase.FURY)
		var survived := 0
		for attempt in 3:
			kaya.global_position = Vector3(10 + attempt * 6, 0.1, 0)
			kaya.view_yaw = 0.0
			lira.dead = true  # the Demon aims only at the living: make every shot Kaya's
			await _until(func(): return demon._shadow.visible, 20.0)
			var shadow_at: Vector3 = demon._shadow.global_position
			await _seconds(REACTION)
			var away := Vector2(kaya.global_position.x - shadow_at.x, kaya.global_position.z - shadow_at.z)
			var key := KEY_D if away.x >= 0 else KEY_A
			_key(key, true)
			await _until(func(): return not demon._shadow.visible, 5.0)
			await _seconds(0.3)
			_key(key, false)
			if not kaya.dead:
				survived += 1
			else:
				await _seconds(4.0)  # death animation + phase restart
		_check("%s phase: walking Kaya escapes 3 of 3 slams" % phase_name, survived == 3)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _until(cond: Callable, timeout: float) -> void:
	var t := 0.0
	while not cond.call() and t < timeout:
		await physics_frame
		t += 1.0 / 60.0


func _seconds(s: float) -> void:
	await _frames(int(s * 60))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
