extends SceneTree
## Pictures of the phone version on a computer: the phone's renderer, a 20:9 window and the touch controls.
## Not part of the game (tools/ is left out of the export).
##   <godot exe> --path . --rendering-method mobile --resolution 1600x720 --script res://tools/shots_mobile.gd -- <folder> --touch

var main
var _folder := ""


func _initialize() -> void:
	await process_frame
	_folder = OS.get_cmdline_user_args()[0]
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _shot("00_menu", 1.0)
	for screen in ["levels", "settings"]:
		main.menu.open(screen)
		await _shot("01_" + screen, 0.3)
	main.menu.open("main")
	main.play_intro()
	await _shot("02_intro", 8.0)
	for n in main.get_children():
		if n.has_method("_finish"):
			n._finish()
	await _seconds(1.0)
	for i in 9:
		main.start_game(i)
		await _shot("1%d_kaya" % (i + 1), 6.0)
		main.touch.swap()
		await _shot("1%d_lira" % (i + 1), 1.5)
		main.touch.swap()
	main.start_game(0)
	await _seconds(3.0)
	main.toggle_pause()
	await _shot("20_pause", 0.3)
	main.resume()
	var page = main.room.get_node("Page")
	var lira = main.room.get_node("Lira")
	page.show()
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await _seconds(0.2)
	page.try_use(lira)
	await _shot("21_page", 6.0)
	main.cinematic.end()
	await _shot("22_reaction", 4.0)
	main.cinematic.end()
	await _seconds(4.0)
	var exit = main.room.get_node("Exit")
	main.room.get_node("Kaya").global_position = exit.global_position + Vector3(-0.8, 0.3, 0)
	lira.global_position = exit.global_position + Vector3(0.8, 0.3, 0)
	await _shot("23_exit", 2.0)
	main.touch.swap()
	main.room.get_node("Lira").send_spirit()
	await _shot("24_spirit", 1.5)
	main.start_game(5)
	await _seconds(0.5)
	main.touch.swap()
	main.page_found(5, main.room.get_node("Page").shown_text())
	await _shot("25_scroll", 3.5)
	quit()


func _shot(name: String, after: float) -> void:
	await _seconds(after)
	root.get_texture().get_image().save_jpg(_folder.path_join(name + ".jpg"), 0.85)


func _seconds(s: float) -> void:
	await create_timer(s).timeout
