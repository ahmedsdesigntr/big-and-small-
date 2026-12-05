extends SceneTree
## Headless check of the menus: main menu, settings, characters, rooms and the pause menu.
##   <godot console exe> --headless --path . --script res://tests/test_menu.gd

var _failed := 0
var main
var settings


func _initialize() -> void:
	await process_frame
	settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	var menu = main.menu
	_check("the game opens on the main menu", menu.visible and menu.screen == "main" and main.room == null)
	_check("the first button has focus, so a controller can use it", _focused_text() == "Başla")
	_press("Ayarlar")
	_check("Settings opens", menu.screen == "settings")
	_press("Dil: Türkçe")
	await _frames(2)
	_check("language switches to English", settings.language == "en" and _has_button("Language: English"))
	_check("focus stays on the language button", _focused_text() == "Language: English")
	_press("Language: English")
	await _frames(2)
	_press("Ses: Açık")
	_check("sound off mutes the game", settings.muted and AudioServer.is_bus_mute(0))
	_press("Ses: Kapalı")
	_check("sound on again", not settings.muted and not AudioServer.is_bus_mute(0))
	var slider: HSlider = menu._list.get_children().filter(func(c): return c is HSlider)[0]
	slider.value = 0.3
	_check("the volume slider sets the volume", is_equal_approx(settings.volume, 0.3))
	menu.back()
	_check("Circle goes back to the main menu", menu.screen == "main")
	_press("Karakter seçimi")
	_press("Karakterleri değiştir")
	_check("swap: player 1 now plays Lira", settings.swapped and settings.device_for("Lira") == 0)
	menu.back()
	_press("Bölüm seç")
	_press("Oda 4: Sera")
	await _frames(20)
	_check("choosing room 4 starts it with the menu closed", main.room != null and main.room_index == 3 and not menu.visible)
	_check("swapped: Lira listens to controller 1", main.room.get_node("Lira").device == 0 and main.room.get_node("Kaya").device == 1)
	main.toggle_pause()
	_check("Options pauses and opens the pause menu", paused and menu.screen == "pause")
	_press("Karakter seçimi")
	_press("Karakterleri değiştir")
	_check("swapping back during the game updates the players", main.room.get_node("Kaya").device == 0)
	menu.back()
	_check("Circle from characters returns to the pause menu", menu.screen == "pause")
	menu.back()
	_check("Circle on the pause menu resumes", not paused and not menu.visible)
	main.toggle_pause()
	_press("Ana menü")
	await _frames(3)
	_check("Main menu leaves the game", main.room == null and menu.screen == "main" and not paused)
	await _controller_flow()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## The menus with real controller buttons only (Cross used to do nothing in any menu).
func _controller_flow() -> void:
	settings.swapped = false
	settings.clear_progress()   # no "Continue" button: the main menu starts at "Start" like a first run
	main.menu.open("main")
	var menu = main.menu
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check("pad: d-pad moves the menu focus", _focused_text() == "Bölüm seç")
	await _pad(JOY_BUTTON_A)
	_check("pad: Cross confirms the focused button", menu.screen == "levels")
	await _pad(JOY_BUTTON_B)
	_check("pad: Circle goes back", menu.screen == "main")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	await _frames(20)
	_check("pad: Cross on a room starts it", main.room != null and main.room_index == 0 and not menu.visible)
	var kaya = main.room.get_node("Kaya")
	await _pad(JOY_BUTTON_START)
	_check("pad: Options pauses and focuses Resume", paused and menu.screen == "pause" and _focused_text() == "Devam")
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_check("pad: d-pad works in the pause menu", _focused_text() == "Odayı baştan başlat")
	await _pad(JOY_BUTTON_DPAD_UP)
	await _pad(JOY_BUTTON_A)
	await _frames(5)
	_check("pad: Cross on Resume resumes", not paused and not menu.visible)
	_check("pad: that Cross doesn't also make Kaya jump", kaya.velocity.y <= 0.0)
	await _pad(JOY_BUTTON_START, 1)
	_check("pad: the second controller can pause too", paused)
	await _pad(JOY_BUTTON_DPAD_DOWN, 1)
	await _pad(JOY_BUTTON_DPAD_DOWN, 1)
	await _pad(JOY_BUTTON_DPAD_DOWN, 1)
	await _pad(JOY_BUTTON_A, 1)
	_check("pad: Settings opens from the pause menu", menu.screen == "settings")
	await _pad(JOY_BUTTON_START)
	_check("pad: Options in Settings goes back to the pause menu", menu.screen == "pause" and paused)
	await _pad(JOY_BUTTON_B)
	_check("pad: Circle on the pause menu resumes", not paused and not menu.visible)


func _pad(button: JoyButton, device := 0) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.device = device
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _frames(2)


func _press(text: String) -> void:
	for c in main.menu._list.get_children():
		if c is Button and c.text == text:
			c.grab_focus()
			c.pressed.emit()
			return
	_check("button '%s' exists" % text, false)


func _has_button(text: String) -> bool:
	return main.menu._list.get_children().any(func(c): return c is Button and c.text == text)


func _focused_text() -> String:
	var f = main.menu.get_viewport().gui_get_focus_owner()
	return f.text if f is Button else ""


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
