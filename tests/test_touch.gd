extends SceneTree
## Headless check of the phone controls (scripts/touch.gd) with real finger events: one player walks, looks,
## jumps, changes character, leaves a room and ends the boss fight alone.
##   <godot console exe> --headless --path . --script res://tests/test_touch.gd

const ACTION := JOY_BUTTON_B
const TOGETHER := JOY_BUTTON_Y
const SWAP := -3
const ATTACK := -2

var _failed := 0
var main
var touch


func _initialize() -> void:
	await process_frame
	var settings := root.get_node("Settings")
	settings.persist = false
	settings.touch = true
	settings.language = "tr"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	touch = main.touch
	await _frames(5)
	_check("the main menu shows no game buttons", not touch.visible and touch._buttons.is_empty())

	print("== ROOM 1: walk, look, jump, change character")
	main.start_game(0)
	await _frames(60)
	var kaya: CharacterBody3D = main.room.get_node("Kaya")
	var lira: CharacterBody3D = main.room.get_node("Lira")
	_check("only Kaya's view is shown, and Lira waits", _shown() == ["Kaya"] and lira.waiting and not kaya.waiting)
	_check("only buttons that do something: no fight, no gesture in the first room",
			touch._buttons.has(JOY_BUTTON_A) and touch._buttons.has(JOY_BUTTON_X)
			and not touch._buttons.has(ATTACK) and not touch._buttons.has(TOGETHER) and not touch._buttons.has(JOY_BUTTON_RIGHT_STICK))
	_check("the buttons carry words", touch._buttons[JOY_BUTTON_A].word == "Zıpla")

	var start := kaya.global_position
	var lira_start := lira.global_position
	var stick := Vector2(300, 700)
	_finger(0, stick, true)
	_drag(0, stick, stick + Vector2(0, -70))
	await _frames(25)
	_check("dragging on the left walks Kaya", kaya.global_position.distance_to(start) > 0.3 and not kaya.running())
	_drag(0, stick + Vector2(0, -70), stick + Vector2(0, -160))
	await _frames(5)
	_check("pushing to the edge runs", kaya.running())
	_check("Lira stays where she is", lira.global_position.distance_to(lira_start) < 0.1)
	_finger(0, stick, false)
	await _frames(30)
	start = kaya.global_position
	await _frames(20)
	_check("lifting the finger stops him", kaya.global_position.distance_to(start) < 0.1)

	var rig: Node3D = get_nodes_in_group("camera_rigs").filter(func(r): return r.target == kaya)[0]
	var yaw: float = rig.yaw
	var free := Vector2(1100, 500)
	_finger(1, free, true)
	_drag(1, free, free + Vector2(200, 0))
	await _frames(2)
	_check("dragging on the right turns the camera", absf(rig.yaw - yaw) > 0.4)
	_finger(1, free, false)

	var ground := kaya.global_position.y
	_press(JOY_BUTTON_A, true)
	await _frames(12)
	_check("the jump button jumps", kaya.global_position.y > ground + 0.2)
	_press(JOY_BUTTON_A, false)
	await _frames(60)

	await _tap(SWAP)
	_check("the other character's button: Lira's view, Kaya waits", _shown() == ["Lira"] and kaya.waiting and not lira.waiting)
	_check("her buttons: the spirit, no ground pound", touch._buttons[ACTION].word == "Ruh" and not touch._buttons.has(JOY_BUTTON_RIGHT_SHOULDER))
	await _tap(ACTION)
	_check("her spirit goes out, and the buttons now move it", lira.spirit.visible and touch._buttons[ACTION].word == "Sıçra"
			and touch._buttons[JOY_BUTTON_A].word == "Yüksel" and touch._buttons.has(JOY_BUTTON_RIGHT_SHOULDER))
	await _tap(JOY_BUTTON_RIGHT_SHOULDER)
	_check("and comes back", not lira.spirit.visible)
	main.start_game(3)
	await _frames(30)
	var rune: Node3D = get_nodes_in_group("spirit_only")[0]
	var lira4: CharacterBody3D = main.room.get_node("Lira")
	lira4.send_spirit()
	lira4.recall_spirit()
	await _frames(5)
	_check("what her spirit saw stays visible for the walk as Kaya", rune.visible)
	lira4._sight_left = 0.01
	await _frames(3)
	_check("then it fades", not rune.visible)
	main.start_game(0)
	await _frames(30)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")

	print("== the pause menu and Android's back button")
	await _tap(JOY_BUTTON_START)
	_check("pause opens the menu and hides the buttons", paused and main.menu.visible and not touch.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	_check("back goes back to the game", not paused and not main.menu.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(3)
	_check("back in the game pauses it", paused and main.menu.visible)
	main.resume()
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _frames(3)
	_check("leaving the app pauses the game", paused)
	main.resume()
	await _frames(3)

	print("== a story page: only Skip")
	var page: Node = main.room.get_node("Page")
	page.show()
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await _frames(5)
	page.try_use(lira)
	await _idle(30)
	_check("only the Skip button", main.cinematic != null and touch._buttons.size() == 1 and touch._buttons[JOY_BUTTON_A].word == "Atla")
	for i in 5:   # the page, then the reaction in the room
		if main.cinematic:
			await _tap(JOY_BUTTON_A)
			await _idle(40)
	_check("Skip ends the scenes", main.cinematic == null and not paused)

	print("== one player leaves the room")
	var exit: Node3D = main.room.get_node("Exit")
	kaya.global_position = exit.global_position + Vector3(-0.8, 0.3, 0)
	await _frames(10)
	_check("one alone can't leave", not touch._buttons.has(TOGETHER) or not exit.ready_to_leave())
	lira.global_position = exit.global_position + Vector3(0.8, 0.3, 0)
	await _frames(10)
	_check("both there: the Together button shows and glows", touch._buttons.has(TOGETHER) and touch._buttons[TOGETHER].glow)
	await _tap(TOGETHER)
	_check("one press and the other one joins in: the room is done", exit.done)

	print("== ROOM 7: the King goes after the one who is played")
	main.start_game(6)
	await _frames(30)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")
	var demon: Node = main.room.get_node("Demon")
	var i_play: CharacterBody3D = lira if kaya.waiting else kaya
	var waits: CharacterBody3D = kaya if kaya.waiting else lira
	for i in 300:
		await physics_frame
		if i_play.max_hp > 0:
			break
	_check("the fight shows the attack and lock buttons", touch._buttons.has(ATTACK) and touch._buttons.has(JOY_BUTTON_RIGHT_STICK))
	_check("he aims only at the one who is played", demon._targets() == [i_play])
	var hp: int = waits.hp
	waits.hurt(1, demon.global_position)
	waits.burn(1)
	_check("the one who waits can't be hurt", waits.hp == hp and not waits.dead)
	hp = i_play.hp
	i_play.burn(1)
	_check("the one who is played can", i_play.hp == hp - 1)
	await _tap(SWAP)
	_check("changing character changes whom he goes after", demon._targets() == [waits])

	print("== the final strike, alone")
	demon._begin(demon.Phase.TOGETHER)
	await _frames(60)
	var heart: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 5.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(10)
	_check("near the open heart: Together", touch._buttons.has(TOGETHER) and touch._buttons[TOGETHER].word == "Birlikte")
	await _tap(TOGETHER)
	_check("one press: the light comet", demon.phase == demon.Phase.DONE)

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## A finger on the glass: positions are canvas pixels, sent as window pixels like the phone does.
func _finger(index: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _drag(index: int, from: Vector2, to: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = root.get_final_transform() * to
	e.relative = root.get_final_transform().basis_xform(to - from)
	Input.parse_input_event(e)


func _press(button: int, down: bool) -> void:
	if not touch._buttons.has(button):
		_check("button %d is on the screen" % button, false)
		return
	_finger(5, touch._buttons[button].at, down)


func _tap(button: int) -> void:
	_press(button, true)
	await _idle(3)
	_finger(5, Vector2.ZERO, false)
	await _idle(6)


func _shown() -> Array:
	return main._screens.get_child(0).get_children().filter(func(s): return s.visible).map(func(s): return s.get_meta("who"))


func _frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame


func _idle(n: int) -> void:
	for i in n:
		await process_frame
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
