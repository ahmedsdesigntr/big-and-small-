extends SceneTree
## Random-play fuzz: mashes buttons and sticks in every room and reports anything that looks broken
## (lost crates, players outside the room, NaN, players glued inside something, script errors).
##   <godot> --headless --path . --script res://tests/fuzz_play.gd [-- seed=3 frames=4000]

const KEYSETS := [
	[KEY_A, KEY_D, KEY_W, KEY_S],
	[KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN],
]
const BUTTONS := ["jump", "jump", "action", "use", "back", "action", "use"]
var _issues: Array[String] = []


func _initialize() -> void:
	await process_frame
	root.get_node("Settings").persist = false   # never write the real settings or save file
	var seed_ := 1
	var frames := 3000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_ = int(a.substr(5))
		elif a.begins_with("frames="):
			frames = int(a.substr(7))
	for room_i in 7:
		await _fuzz_room(room_i, seed_ + room_i, frames)
	print("ISSUES: %d" % _issues.size())
	for i in _issues:
		print("  ", i)
	quit(1 if _issues.size() else 0)


func _fuzz_room(room_i: int, seed_: int, frames: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await physics_frame
	main.load_room(room_i)  # skips the main menu
	await physics_frame
	await physics_frame
	var room: Node3D = main.room
	var players := [room.get_node("Kaya"), room.get_node("Lira")]
	var crates := get_nodes_in_group("liftable").filter(func(n): return n is CharacterBody3D and n.is_in_group("liftable") and not n.is_in_group("player"))
	var held_keys := [[], []]
	var stuck_frames := [0, 0]
	var travelled := [0.0, 0.0]
	var last_pos := [players[0].global_position, players[1].global_position]
	var pressed_dir := [false, false]
	for f in frames:
		if main.room != room:  # a fall restarts the room: follow the new one
			room = main.room
			players = [room.get_node("Kaya"), room.get_node("Lira")]
			last_pos = [players[0].global_position, players[1].global_position]
			crates = get_nodes_in_group("liftable").filter(func(n): return n is CharacterBody3D and not n.is_in_group("player") and room.is_ancestor_of(n))
		for i in 2:
			if f % 40 == 0:
				for k in held_keys[i]:
					_key(k, false)
				held_keys[i] = []
				pressed_dir[i] = false
				if rng.randf() < 0.8:
					var n := rng.randi_range(1, 2)
					for j in n:
						var k: int = KEYSETS[i][rng.randi_range(0, 3)]
						if k not in held_keys[i]:
							held_keys[i].append(k)
							_key(k, true)
					pressed_dir[i] = true
			if rng.randf() < 0.04 and is_instance_valid(players[i]):
				players[i]._on_button(BUTTONS[rng.randi_range(0, BUTTONS.size() - 1)])
		await physics_frame
		# invariants
		for i in 2:
			if not is_instance_valid(players[i]):
				continue  # the room was just restarted
			var p: Node3D = players[i]
			var pos := p.global_position
			if is_nan(pos.x) or is_nan(pos.y) or is_nan(pos.z):
				_issue(room_i, f, "%s has NaN position" % p.name)
			if absf(pos.x) > 60 or absf(pos.z) > 60 or pos.y > 40:
				_issue(room_i, f, "%s left the world at %s" % [p.name, pos])
			if pressed_dir[i] and not p.frozen and p.carrier == null and pos.distance_to(last_pos[i]) < 0.002 and p.is_on_floor():
				stuck_frames[i] += 1
				if stuck_frames[i] == 200:
					_issue(room_i, f, "%s pushed against something for 200 frames without moving at %s" % [p.name, pos.snapped(Vector3(0.1, 0.1, 0.1))])
			else:
				stuck_frames[i] = 0
			travelled[i] += pos.distance_to(last_pos[i])
			last_pos[i] = pos
		for c in crates:
			if is_instance_valid(c) and (c.global_position.y < -6.0 or absf(c.global_position.x) > 40 or absf(c.global_position.z) > 40):
				_issue(room_i, f, "crate %s lost at %s" % [c.name, c.global_position.snapped(Vector3(0.1, 0.1, 0.1))])
				crates.erase(c)
	print("room %d: Kaya walked %.0f m, Lira %.0f m, %d crates" % [room_i + 1, travelled[0], travelled[1], crates.size()])
	for i in 2:
		for k in held_keys[i]:
			_key(k, false)
	main.queue_free()
	await physics_frame


func _key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _issue(room_i: int, f: int, what: String) -> void:
	var line := "room %d frame %d: %s" % [room_i + 1, f, what]
	print("ISSUE ", line)
	_issues.append(line)
