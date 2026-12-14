extends SceneTree
## Plays the phone version the way one person with two thumbs does: real finger events on the buttons and the
## stick of scripts/touch.gd. test_touch.gd and test_solo.gd extend it.

const JUMP := JOY_BUTTON_A
const USE := JOY_BUTTON_X
const ACTION := JOY_BUTTON_B
const TOGETHER := JOY_BUTTON_Y
const BACK := JOY_BUTTON_RIGHT_SHOULDER
const ATTACK := -2
const SWAP := -3
const THUMB := Vector2(300, 700)     ## where the left thumb lands, canvas pixels

var main
var touch
var _failed := 0
var _walking := false


## The game on a phone, at its main menu.
func open_game() -> void:
	await process_frame
	var settings := root.get_node("Settings")
	settings.persist = false
	settings.touch = true
	settings.split_screen = true
	settings.swapped = false
	settings.language = "tr"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	touch = main.touch
	await frames(5)


func done() -> void:
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func who(name: String) -> CharacterBody3D:
	return main.room.get_node(name)


## Over to this character (with the button at the top right) if the other one is being played.
func be(name: String) -> void:
	if who(name).waiting:
		await tap(SWAP)


## Stands this character somewhere (the walks between the puzzles are not what is tested).
func put(name: String, at: Vector3) -> void:
	who(name).global_position = at
	who(name).velocity = Vector3.ZERO
	await frames(4)


func tap(button: int) -> void:
	press(button, true)
	await idle(3)
	finger(5, Vector2.ZERO, false)
	await idle(6)


func press(button: int, down: bool) -> void:
	if not touch._buttons.has(button):
		check("button %d is on the screen" % button, false)
		return
	finger(5, touch._buttons[button].at, down)


## The left thumb pushes the stick toward a direction in the room; ZERO lets go.
func stick(dir: Vector3, run := false) -> void:
	if dir == Vector3.ZERO:
		if _walking:
			finger(0, THUMB, false)
		_walking = false
		return
	if not _walking:
		finger(0, THUMB, true)
		_walking = true
	var v := dir.normalized().rotated(Vector3.UP, -touch._player().view_yaw)
	drag(0, THUMB, THUMB + Vector2(v.x, v.z) * touch.STICK * (1.2 if run else 0.9))


## Walks the played character (or Lira's spirit) there in a straight line. False when they don't arrive in time.
func walk(to: Vector3, seconds := 8.0, run := false) -> bool:
	for i in int(seconds * 60.0):
		var p: Node3D = touch._player()
		if p.get("spirit") != null and p.spirit.visible:
			p = p.spirit
		var d := to - p.global_position
		d.y = 0.0
		if d.length() < 0.3:
			stick(Vector3.ZERO)
			await idle(2)
			return true
		stick(d, run)
		await physics_frame
	stick(Vector3.ZERO)
	await idle(2)
	return false


## Turns the played character toward a direction (a short push of the stick).
func face(dir: Vector3) -> void:
	stick(dir)
	await frames(12)
	stick(Vector3.ZERO)
	await frames(6)


## Her spirit leaps or returns: her body takes shape again (nox_spirit.gd), meanwhile she can do nothing.
func formed() -> void:
	for i in 300:
		if who("Lira").speed > 0.0 and not who("Lira").frozen and touch._buttons.has(ACTION):
			return
		await idle(1)


## A page is taken: its scenes are skipped with the Skip button until the game runs again.
func skip_story() -> void:
	await idle(20)
	for i in 12:
		if main.cinematic == null:
			break
		if touch._buttons.has(JUMP):
			await tap(JUMP)
		await idle(30)


## A finger on the glass: positions are canvas pixels, sent as window pixels like the phone does.
func finger(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func drag(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = root.get_final_transform() * to
	e.relative = root.get_final_transform().basis_xform(to - from)
	Input.parse_input_event(e)


func frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func idle(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame


func check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
