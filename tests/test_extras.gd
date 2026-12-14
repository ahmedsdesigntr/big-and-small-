extends SceneTree
## The hints, the stars, the keepsakes and the two later rooms (observatory, clock tower), the way they are played:
## the real mirrors, beam, lift and doors, with the players put where they have to stand.
##   <godot console exe> --headless --path . --script res://tests/test_extras.gd

var STARS
var HINTS
var RELIC

var _failed := 0
var main
var kaya
var lira


func _initialize() -> void:
	await process_frame
	STARS = load("res://scripts/stars.gd")   # (not preload: the autoloads are not there yet when this file compiles)
	HINTS = load("res://scripts/hints.gd")
	RELIC = load("res://scenes/parts/relic.gd")
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	_stars(settings)
	await _hints()
	await _relics()
	await _observatory()
	await _tower()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _stars(settings) -> void:
	print("== STARS")
	_check("quick and without a fall: three", STARS.earned(0, 60.0, 0) == 3)
	_check("slow, or a fall: two; both: one", STARS.earned(0, 9999.0, 0) == 2 and STARS.earned(0, 60.0, 2) == 2 and STARS.earned(0, 9999.0, 1) == 1)
	STARS.path = "user://test_stars.cfg"
	settings.persist = true
	STARS.forget()
	STARS.finish(2, 3)
	STARS.finish(2, 1)
	STARS.found(4)
	STARS.forget()
	_check("the best result and the keepsake are there again after a restart", STARS.of(2) == 3 and STARS.has_relic(4) and STARS.total() == 3)
	settings.persist = false
	STARS.forget()
	DirAccess.remove_absolute(STARS.path)
	_check("every room has a time for its third star", main.ORDER.all(func(i): return STARS.PAR.has(i)))


func _hints() -> void:
	print("== HINTS")
	for index in main.ORDER:
		_load(index)
		await _frames(3)
		var bad: Array = HINTS.STEPS[index].filter(func(s): return not _known(s[0]))
		_check("room %d: every hint watches something that is there %s" % [index, bad.map(func(s): return s[0])], bad.is_empty())
		_check("room %d: at the start the first step is open" % index, main.hints.step() == 0)
	_load(0)
	await _frames(3)
	await _frames(20)
	var hints = main.hints
	hints.waited = hints.FIRST
	await _frames(20)
	_check("stuck: a first hint by itself", hints.level == 1 and main.polish._quip.text.contains(HINTS.STEPS[0][0][2][0]))
	hints.ask()
	_check("asking gives the plain one", hints.level == 2 and main.polish._quip.text.contains(HINTS.STEPS[0][0][3][0]))
	main.room.get_node("Lever").pulled = true
	await _frames(3)
	_check("the step done: the next one starts with nothing said", hints.step() == 1 and hints.level == 0)


func _known(what: String) -> bool:
	var parts := what.split(".")
	var n: Node = main.room.get_node_or_null(parts[0])
	return n != null and (parts[1] == "gone" or n.get(parts[1].split(">")[0]) != null)


func _relics() -> void:
	print("== KEEPSAKES")
	for index in RELIC.ALL:
		_load(index)
		await _frames(5)
		var relic = main.room.get_node("Relic")
		var space: PhysicsDirectSpaceState3D = main.room.get_world_3d().direct_space_state
		var at: Vector3 = relic.global_position
		var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.3)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = SphereShape3D.new()
		q.shape.radius = 0.2
		q.transform.origin = at + Vector3.UP * 0.4
		_check("room %d: the keepsake lies on a floor, inside nothing" % index, not space.intersect_ray(ray).is_empty() and space.intersect_shape(q).is_empty())
		lira.global_position = at + Vector3(0, 0.1, 0)
		await _frames(4)
		relic.try_use(lira)
		_check("room %d: Lira picks it up" % index, STARS.has_relic(index))
	_load(0)
	await _frames(2)
	_check("found ones are not there again", main.room.get_node_or_null("Relic") == null)
	_check("all of them counted", STARS.relics() == RELIC.ALL.size())


func _observatory() -> void:
	print("== OBSERVATORY")
	_load(7)
	await _frames(10)
	var r = main.room
	_check("the beam finds the first mirror only", r.get_node("Mirror1").lit and not r.get_node("Mirror2").lit)
	await _turn("Mirror1", lira)
	_check("Lira can't turn the big one", r.get_node("Mirror1").back)
	await _turn("Mirror1", kaya)
	_check("the crate stands in the light", not r.get_node("Mirror2").lit)
	kaya.global_position = Vector3(-8.8, 0.1, -6.2)
	kaya.rotation.y = -PI / 2
	await _frames(4)
	kaya._on_button("use")
	await _frames(10)
	_check("Kaya lifts the crate: the light reaches the silver mirror", kaya.held != null and r.get_node("Mirror2").lit)
	kaya.global_position = Vector3(-11, 0.1, -10)
	kaya.drop_held()
	await _turn("Mirror2", lira)
	_check("through the bars to the far room", r.get_node("Mirror3").lit and r.get_node("Mirror4").lit and not r.get_node("Lens1").lit)
	await _turn("Mirror3", lira)
	_check("the first moonstone opens the door", r.get_node("Lens1").lit and r.get_node("Door").is_open)
	await _turn("Mirror3", lira)
	_check("the first one stays open when the light goes on", r.get_node("Door").is_open)
	await _turn("Mirror4", kaya)
	_check("the second moonstone opens the way out", r.get_node("Lens2").lit and r.get_node("ExitDoor").is_open)
	await _frames(70)
	for d in [Vector3(0, 0, 1), Vector3(14, 0, -9)]:
		kaya.global_position = d + Vector3(-2.5, 0.1, 0)
		await _walk(kaya, d + Vector3(2.5, 0, 0), 4.0)
		_check("Kaya walks through the door at %s" % d, kaya.global_position.x > d.x + 1.5)
	await _leave()
	_check("the room ends with stars", STARS.of(7) >= 1)
	await create_timer(main.NEXT_ROOM_DELAY + 3.0).timeout
	_check("and the courtyard comes next", main.room_index == 2)


func _tower() -> void:
	print("== CLOCK TOWER")
	_load(8)
	await _frames(10)
	var r = main.room
	var lift = r.get_node("Lift")
	lira.global_position = Vector3(0, 0.2, -3)
	await _frames(60)
	_check("nothing on the plate: the lift stays down", lift.car.position.y < 0.1)
	kaya.global_position = Vector3(-7, 0.2, -3)
	await _seconds(5.0)
	_check("Kaya on the plate lifts Lira (%.2f)" % lira.global_position.y, lira.global_position.y > 6.3 and lift.car.position.y > 6.4)
	await _walk(lira, Vector3(-1, 6.5, -8.9), 3.0)
	_check("she walks onto the landing", lira.global_position.y > 6.3 and lira.global_position.z < -7.5)
	r.get_node("Lever").try_use(lira)
	_check("the lever opens the store", r.get_node("Door").is_open)
	kaya.global_position = Vector3(-7, 0.2, 1)
	await _seconds(5.0)
	_check("off the plate, the empty lift comes back down", lift.car.position.y < 0.1)
	await _walk(kaya, Vector3(-12, 0, 1), 4.0)
	_check("Kaya walks into the store", kaya.global_position.x < -11.0)
	var crates := [r.get_node("CrateA"), r.get_node("CrateB")]
	crates[0].global_position = Vector3(-8.3, 0.1, -3)
	kaya.global_position = Vector3(0, 0.2, -3)
	await _seconds(1.5)
	_check("one crate does not lift Kaya", lift.counter == 3 and kaya.global_position.y < 0.3)
	crates[1].global_position = Vector3(-5.8, 0.1, -3)
	await _seconds(5.0)
	_check("two crates do", lift.counter == 6 and kaya.global_position.y > 6.3)
	var pendulum = r.get_node("Pendulum")
	kaya.global_position = Vector3(5.8, 6.7, -3)
	await _seconds(2.0)
	_check("standing on the bridge, the pendulum knocks him off", kaya.global_position.y < 3.0)
	kaya.global_position = Vector3(2.6, 6.7, -3)
	for i in 400:   # wait for the weight to pass, then go
		await physics_frame
		var z: float = pendulum.bob().z + 3.0
		if absf(z) > 2.3 and absf(z) < 2.6 and signf(z) == signf(_bob_speed(pendulum)):
			break
	await _walk(kaya, Vector3(11.2, 6.5, -3), 4.0)
	_check("well timed, Kaya crosses the bridge (%s)" % kaya.global_position, kaya.global_position.x > 9.5 and kaya.global_position.y > 6.3)
	await _leave()
	await create_timer(main.NEXT_ROOM_DELAY + 3.0).timeout
	_check("and then the ballroom", main.room_index == 6)


func _bob_speed(p) -> float:
	return -cos(p._t * TAU / p.period)


func _leave() -> void:
	var exit = main.room.get_node("Exit")
	kaya.global_position = exit.global_position + Vector3(-0.8, 0.2, 0)
	lira.global_position = exit.global_position + Vector3(1.4, 0.2, 0)
	await _frames(10)
	exit.gesture(kaya)
	exit.gesture(lira)
	_check("both leave together", exit.done)


func _turn(mirror: String, who) -> void:
	var m = main.room.get_node(mirror)
	who.global_position = m.global_position + (Vector3(2.3, 0.1, 1.0) if who == kaya else Vector3(0.8, 0.1, 0.5))
	await _frames(4)
	m.try_use(who)
	await _frames(4)


## Walks a player straight to `to` (no turning around things), at their own speed.
func _walk(who, to: Vector3, time: float) -> void:
	var t := 0.0
	while t < time:
		var d: Vector3 = to - who.global_position
		d.y = 0
		if d.length() < 0.2:
			break
		who.velocity.x = 0.0
		var step: Vector3 = d.normalized() * who.speed / 60.0
		who.move_and_collide(step)
		await physics_frame
		t += 1.0 / 60.0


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
