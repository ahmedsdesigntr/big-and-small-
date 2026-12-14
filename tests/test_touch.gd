extends "res://tests/touch_robot.gd"
## Headless check of the phone controls (scripts/touch.gd) with real finger events: one player walks, looks,
## jumps, changes character, leaves a room and ends the boss fight alone.
##   <godot console exe> --headless --path . --script res://tests/test_touch.gd


func _initialize() -> void:
	await open_game()
	check("the main menu shows no game buttons", not touch.visible and touch._buttons.is_empty())

	print("== ROOM 1: walk, look, jump, change character")
	main.start_game(0)
	await frames(60)
	var kaya: CharacterBody3D = main.room.get_node("Kaya")
	var lira: CharacterBody3D = main.room.get_node("Lira")
	check("only Kaya's view is shown, and Lira waits", _shown() == ["Kaya"] and lira.waiting and not kaya.waiting)
	check("only buttons that do something: no fight, no gesture in the first room",
			touch._buttons.has(JOY_BUTTON_A) and touch._buttons.has(JOY_BUTTON_X)
			and not touch._buttons.has(ATTACK) and not touch._buttons.has(TOGETHER) and not touch._buttons.has(JOY_BUTTON_RIGHT_STICK))
	check("the buttons carry words", touch._buttons[JOY_BUTTON_A].word == "Zıpla")

	var start := kaya.global_position
	var lira_start := lira.global_position
	var stick := Vector2(300, 700)
	finger(0, stick, true)
	drag(0, stick, stick + Vector2(0, -70))
	await frames(25)
	check("dragging on the left walks Kaya", kaya.global_position.distance_to(start) > 0.3 and not kaya.running())
	drag(0, stick + Vector2(0, -70), stick + Vector2(0, -160))
	await frames(5)
	check("pushing to the edge runs", kaya.running())
	check("Lira stays where she is", lira.global_position.distance_to(lira_start) < 0.1)
	finger(0, stick, false)
	await frames(30)
	start = kaya.global_position
	await frames(20)
	check("lifting the finger stops him", kaya.global_position.distance_to(start) < 0.1)

	var rig: Node3D = get_nodes_in_group("camera_rigs").filter(func(r): return r.target == kaya)[0]
	var yaw: float = rig.yaw
	var free := Vector2(1100, 500)
	finger(1, free, true)
	drag(1, free, free + Vector2(200, 0))
	await frames(2)
	check("dragging on the right turns the camera", absf(rig.yaw - yaw) > 0.4)
	finger(1, free, false)

	var ground := kaya.global_position.y
	press(JOY_BUTTON_A, true)
	await frames(12)
	check("the jump button jumps", kaya.global_position.y > ground + 0.2)
	press(JOY_BUTTON_A, false)
	await frames(60)

	await tap(SWAP)
	check("the other character's button: Lira's view, Kaya waits", _shown() == ["Lira"] and kaya.waiting and not lira.waiting)
	check("her buttons: the spirit, no ground pound", touch._buttons[ACTION].word == "Ruh" and not touch._buttons.has(JOY_BUTTON_RIGHT_SHOULDER))
	await tap(ACTION)
	check("her spirit goes out, and the buttons now move it", lira.spirit.visible and touch._buttons[ACTION].word == "Sıçra"
			and touch._buttons[JOY_BUTTON_A].word == "Yüksel" and touch._buttons.has(JOY_BUTTON_RIGHT_SHOULDER))
	await tap(JOY_BUTTON_RIGHT_SHOULDER)
	check("and comes back", not lira.spirit.visible)
	main.start_game(3)
	await frames(30)
	var rune: Node3D = get_nodes_in_group("spirit_only")[0]
	var lira4: CharacterBody3D = main.room.get_node("Lira")
	lira4.send_spirit()
	lira4.recall_spirit()
	await frames(5)
	check("what her spirit saw stays visible for the walk as Kaya", rune.visible)
	lira4._sight_left = 0.01
	await frames(3)
	check("then it fades", not rune.visible)
	main.start_game(0)
	await frames(30)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")

	print("== the pause menu and Android's back button")
	await tap(JOY_BUTTON_START)
	check("pause opens the menu and hides the buttons", paused and main.menu.visible and not touch.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check("back goes back to the game", not paused and not main.menu.visible)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(3)
	check("back in the game pauses it", paused and main.menu.visible)
	main.resume()
	root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await frames(3)
	check("leaving the app pauses the game", paused)
	main.resume()
	await frames(3)

	print("== a story page: only Skip")
	var page: Node = main.room.get_node("Page")
	page.show()
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await frames(5)
	page.try_use(lira)
	await idle(30)
	check("only the Skip button", main.cinematic != null and touch._buttons.size() == 1 and touch._buttons[JOY_BUTTON_A].word == "Atla")
	for i in 5:   # the page, then the reaction in the room
		if main.cinematic:
			await tap(JOY_BUTTON_A)
			await idle(40)
	check("Skip ends the scenes", main.cinematic == null and not paused)

	print("== one player leaves the room")
	var exit: Node3D = main.room.get_node("Exit")
	kaya.global_position = exit.global_position + Vector3(-0.8, 0.3, 0)
	await frames(10)
	check("one alone can't leave", not touch._buttons.has(TOGETHER) or not exit.ready_to_leave())
	lira.global_position = exit.global_position + Vector3(0.8, 0.3, 0)
	await frames(10)
	check("both there: the Together button shows and glows", touch._buttons.has(TOGETHER) and touch._buttons[TOGETHER].glow)
	await tap(TOGETHER)
	check("one press and the other one joins in: the room is done", exit.done)

	print("== ROOM 7: the King goes after the one who is played")
	main.start_game(6)
	await frames(30)
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")
	var demon: Node = main.room.get_node("Demon")
	var i_play: CharacterBody3D = lira if kaya.waiting else kaya
	var waits: CharacterBody3D = kaya if kaya.waiting else lira
	for i in 300:
		await physics_frame
		if i_play.max_hp > 0:
			break
	check("the fight shows the attack and lock buttons", touch._buttons.has(ATTACK) and touch._buttons.has(JOY_BUTTON_RIGHT_STICK))
	check("he aims only at the one who is played", demon._targets() == [i_play])
	var hp: int = waits.hp
	waits.hurt(1, demon.global_position)
	waits.burn(1)
	check("the one who waits can't be hurt", waits.hp == hp and not waits.dead)
	hp = i_play.hp
	i_play.burn(1)
	check("the one who is played can", i_play.hp == hp - 1)
	await tap(SWAP)
	check("changing character changes whom he goes after", demon._targets() == [waits])

	print("== the final strike, alone")
	demon._begin(demon.Phase.TOGETHER)
	await frames(60)
	var heart: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 5.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await frames(10)
	check("near the open heart: Together", touch._buttons.has(TOGETHER) and touch._buttons[TOGETHER].word == "Birlikte")
	await tap(TOGETHER)
	check("one press: the light comet", demon.phase == demon.Phase.DONE)

	done()


func _shown() -> Array:
	return main._screens.get_child(0).get_children().filter(func(s): return s.visible).map(func(s): return s.get_meta("who"))
