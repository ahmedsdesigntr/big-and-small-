extends SceneTree
## The things to kick about (toy.gd), the tug of war (tug.gd) and the squash on a jump.
##   <godot console exe> --headless --path . --fixed-fps 60 --script res://tests/test_fun.gd

var STARS
var TOY

var _failed := 0
var main
var kaya
var lira


func _initialize() -> void:
	await process_frame
	STARS = load("res://scripts/stars.gd")
	TOY = load("res://scenes/parts/toy.gd")
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	await _toys()
	await _tug()
	await _squash()
	_address()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _toys() -> void:
	print("== TOYS")
	for index in main.ORDER:
		_load(index)
		await _seconds(2.0)
		var toys := get_nodes_in_group("toy")
		_check("room %d: %d toys" % [index, TOY.ALL.get(index, []).size()], toys.size() == TOY.ALL.get(index, []).size())
		var moved := toys.filter(func(t): return t.global_position.distance_to(t.home) > 0.6)
		_check("room %d: every toy stays where it stands until kicked" % index, moved.is_empty())
	_load(0)
	await _seconds(1.0)
	var toy = main.room.get_node("Toy0")
	var start: Vector3 = toy.global_position
	kaya.global_position = start + Vector3(-1.0, 0, 0)   # inside his reach, walking
	_walk(kaya, Vector3(1, 0, 0), 0.5)
	await _seconds(0.5)
	_walk(kaya, Vector3.ZERO, 0)
	await _seconds(1.0)
	_check("Kaya walking into a toy kicks it away (%.1f m)" % toy.global_position.distance_to(start), toy.global_position.distance_to(start) > 1.0)


func _tug() -> void:
	print("== TUG OF WAR")
	_load(1)
	await _frames(5)
	_check("only in the first room", main.room.get_node_or_null("TugOfWar") == null)
	_load(0)
	await _frames(5)
	var tug = main.room.get_node_or_null("TugOfWar")
	_check("the first room has the tug of war", tug != null)
	if tug == null:
		return
	STARS.forget()
	var before: int = STARS.tug_wins().get("Lira", 0)
	kaya.global_position = tug.to_global(tug.KAYA_RING)
	lira.global_position = tug.to_global(tug.LIRA_RING)
	await _seconds(1.0)
	_check("both in their rings: the count starts and they are held", tug.state == tug.COUNTING and kaya.frozen and lira.minigame == tug)
	await _seconds(3.5)
	_check("then the pulling", tug.state == tug.PULLING)
	for i in 40:
		_press(lira)
		if i % 3 == 0:
			_press(kaya)
		await _frames(4)
	_check("more presses pull the knot home: Lira wins (%s, %.2f)" % [tug.state, tug.knot], tug.state == tug.DONE and tug.knot >= tug.WIN)
	_check("the win is counted", STARS.tug_wins().get("Lira", 0) == before + 1)
	await _seconds(1.6)
	_check("both can move again", not kaya.frozen and not lira.frozen and kaya.minigame == null)
	lira.global_position += Vector3(3, 0, 0)
	await _seconds(0.5)
	_check("stepping out readies the next round", tug.state == tug.IDLE and tug.knot == 0.0)
	STARS.forget()


func _squash() -> void:
	print("== SQUASH")
	_load(0)
	await _seconds(1.0)
	var model: Node3D = lira.get_node("Model")
	var base := model.scale
	_press(lira)   # jump
	await _frames(2)
	_check("a jump stretches the model", model.scale.y > base.y * 1.02)
	await _seconds(1.5)
	_check("and it springs back", model.scale.distance_to(base) < 0.01 * base.length())


## A real button press for this player (the device's jump button), as a pad would send it.
func _press(p) -> void:
	for down in [true, false]:
		var b := InputEventJoypadButton.new()
		b.device = p.device
		b.button_index = JOY_BUTTON_A
		b.pressed = down
		Input.parse_input_event(b)


func _walk(p, dir: Vector3, _t: float) -> void:
	for axis in [[JOY_AXIS_LEFT_X, dir.x], [JOY_AXIS_LEFT_Y, dir.z]]:
		var m := InputEventJoypadMotion.new()
		m.device = p.device
		m.axis = axis[0]
		m.axis_value = axis[1]
		Input.parse_input_event(m)


func _load(index: int) -> void:
	if main.cinematic:
		main.cinematic.end()
	main.start_game(index)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")


func _seconds(s: float) -> void:
	await _frames(int(s * 60))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1


func _address() -> void:
	print("== ADDRESS")
	var net = load("res://scripts/net.gd")
	_check("a whole address is taken as it is", net.address_of(" 192.168.1.23 ") == "192.168.1.23")
	_check("rubbish is refused", net.address_of("abc") == "" and net.address_of("300") == "" and net.address_of("") == "")
	var mine: String = net.local_ip()
	if mine != "":
		_check("a last number gets this phone's own start", net.address_of("7") == mine.substr(0, mine.rfind(".") + 1) + "7")
