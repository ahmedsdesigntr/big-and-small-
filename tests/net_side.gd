extends "res://tests/touch_robot.gd"
## One of the two phones in test_net.gd (run by it): `-- host` or `-- join`. The two talk over this computer;
## each checks what the OTHER one did shows up on its own screen. Marks in user://net_test/ keep them in step.

const DIR := "user://net_test/"

var side := ""


func _initialize() -> void:
	side = OS.get_cmdline_user_args()[0]
	await open_game()
	if side == "host":
		await _host()
	else:
		await _join()
	mark("done")
	await until(func() -> bool: return seen("done"), 20.0)
	done()


func _host() -> void:
	check("hosting", main.net.host())
	mark("up")
	await until(func() -> bool: return main.net.linked, 30.0)
	check("the other phone joins", main.net.linked)
	main.start_game(0)
	await frames(60)
	check("Kaya is mine, Lira the other phone's", not who("Kaya").remote and who("Lira").remote and not who("Lira").waiting)
	check("no change-character button on two phones", not touch._buttons.has(SWAP))
	await until(func() -> bool: return seen("in_room"), 20.0)
	var start := who("Lira").global_position
	mark("ready")
	await until(func() -> bool: return seen("spirit_out"), 20.0)
	await frames(20)
	check("the other phone's Lira sends her spirit out here too", who("Lira").spirit.visible)
	await until(func() -> bool: return seen("moved"), 20.0)
	await frames(30)
	check("and leaps to where she went there (%.1f m)" % who("Lira").global_position.distance_to(start),
			who("Lira").global_position.distance_to(mark_at("moved")) < 0.6)
	await walk(who("Kaya").global_position + Vector3(2.5, 0, 0), 3.0)
	await frames(20)
	mark("kaya_at", who("Kaya").global_position)
	await until(func() -> bool: return seen("kaya_ok"), 20.0)
	who("Lira").die()
	check("this phone does not decide the other character's death", not who("Lira").dead)
	await until(func() -> bool: return seen("pause"), 20.0)
	await tap(JOY_BUTTON_START)
	mark("paused")
	await until(func() -> bool: return seen("saw_pause"), 20.0)
	main.resume()
	main.load_room(2)
	mark("room3")
	await until(func() -> bool: return seen("in_room3"), 20.0)
	main.restart_room()
	print("== room 1 together")
	main.start_game(0)
	await frames(60)
	mark("game1")
	await until(func() -> bool: return seen("paged"), 40.0)
	await frames(30)
	check("the page the other phone took is taken here", main.pages == ([1] as Array[int]))
	await skip_story()
	await until(func() -> bool: return seen("story_done"), 40.0)
	await put("Kaya", main.room.get_node("Exit").global_position + Vector3(-1.2, 0.1, 0))
	await until(func() -> bool: return seen("at_exit"), 40.0)
	await frames(30)
	mark("go")
	await tap(TOGETHER)
	await until(func() -> bool: return main.room_index == 1, 20.0)
	check("one press each leaves the room", main.room_index == 1)
	await until(func() -> bool: return seen("room2"), 20.0)
	print("== the King")
	main.load_room(6)
	await frames(90)
	var demon: Node = main.room.get_node("Demon")
	demon._begin(demon.Phase.FURY)
	await frames(30)
	demon.damage(7)
	mark("fury")
	await until(func() -> bool: return seen("saw_fury"), 30.0)
	await until(func() -> bool: return seen("left"), 30.0)
	await frames(90)
	check("the other phone left: both are mine again", not main.net.linked and who("Lira").waiting and touch._buttons.has(SWAP))


func _join() -> void:
	await until(func() -> bool: return seen("up"), 40.0)
	main.net.join("127.0.0.1")
	await until(func() -> bool: return main.net.linked, 30.0)
	check("joined", main.net.linked)
	await until(func() -> bool: return main.room != null, 20.0)
	check("the host's room opens here", main.room != null and main.room_index == 0)
	await frames(60)
	check("Lira is mine, Kaya the other phone's", not who("Lira").remote and who("Kaya").remote)
	mark("in_room")
	await until(func() -> bool: return seen("ready"), 20.0)
	await tap(ACTION)
	mark("spirit_out")
	await walk(Vector3(4.5, 0, 4.5), 3.0)
	await tap(ACTION)
	await frames(90)
	mark("moved", who("Lira").global_position)
	await until(func() -> bool: return seen("kaya_at"), 30.0)
	await frames(40)
	check("the host's Kaya walks here too (%.2f m off)" % who("Kaya").global_position.distance_to(mark_at("kaya_at")),
			who("Kaya").global_position.distance_to(mark_at("kaya_at")) < 0.6)
	mark("kaya_ok")
	mark("pause")
	await until(func() -> bool: return seen("paused"), 20.0)
	await idle(30)
	check("the host's pause pauses this phone", paused and main.menu.visible)
	mark("saw_pause")
	await until(func() -> bool: return seen("room3"), 20.0)
	await until(func() -> bool: return main.room_index == 2, 20.0)
	await frames(30)
	check("the host's next room and the end of the pause follow", main.room_index == 2 and not paused)
	main.load_room(5)
	await frames(10)
	check("this phone does not change rooms by itself", main.room_index == 2)
	mark("in_room3")
	await until(func() -> bool: return seen("game1") and main.room_index == 0, 30.0)
	await frames(60)
	var page: Node3D = main.room.get_node("Page")
	await put("Lira", page.global_position + Vector3(0, 0.2, 0.8))
	await frames(10)
	await tap(USE)
	await frames(10)
	mark("paged")
	check("I take the page", main.pages == ([1] as Array[int]))
	await skip_story()
	check("its story ends", main.cinematic == null)
	mark("story_done")
	await frames(30)
	await put("Lira", main.room.get_node("Exit").global_position + Vector3(1.2, 0.1, 0))
	await frames(60)
	mark("at_exit")
	await until(func() -> bool: return seen("go"), 30.0)
	await tap(TOGETHER)
	await until(func() -> bool: return main.room_index == 1, 20.0)
	check("and the next room opens here too", main.room_index == 1)
	mark("room2")
	await until(func() -> bool: return seen("fury") and main.room_index == 6, 40.0)
	await frames(60)
	var demon: Node = main.room.get_node("Demon")
	check("the King's phase and health follow the host (%d hp)" % demon.hp, demon.phase == demon.Phase.FURY and demon.hp == 53)
	mark("saw_fury")
	await frames(120)
	main.net.stop()
	mark("left")


## Each phone also writes its lines to a file, for test_net.gd.
func check(what: String, ok: bool) -> void:
	super(what, ok)
	var f := FileAccess.open(DIR + side + ".log", FileAccess.READ_WRITE if FileAccess.file_exists(DIR + side + ".log") else FileAccess.WRITE)
	f.seek_end()
	f.store_line(("PASS  " if ok else "FAIL  ") + side + ": " + what)


func mark(name: String, at := Vector3.ZERO) -> void:
	var f := FileAccess.open(DIR + side + "_" + name if name == "done" else DIR + name, FileAccess.WRITE)
	f.store_var(at)


func seen(name: String) -> bool:
	if name == "done":
		return FileAccess.file_exists(DIR + ("join" if side == "host" else "host") + "_done")
	return FileAccess.file_exists(DIR + name)


func mark_at(name: String) -> Vector3:
	return FileAccess.open(DIR + name, FileAccess.READ).get_var()


func until(ok: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end and not ok.call():
		await process_frame
	await process_frame
