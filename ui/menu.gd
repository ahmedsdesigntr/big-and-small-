extends Control
## Main menu, pause menu, settings, characters and room choice. Built in code; main.gd owns it.
## Works with both controllers and the keyboard: d-pad / left stick / arrows move, Cross / Enter
## confirm, Circle goes back (Esc / Options are handled by main.gd).
# shortcut: plain built-in look; Person 5 restyles it (theme, logo, background picture).

var main: Node                 ## set by main.gd
var screen := ""               ## "main", "pause", "settings", "characters", "levels"
var _back := ""                ## the screen Circle returns to ("" = none)
var _list: VBoxContainer
var _title: Label
var _logo: TextureRect
var _help: Label
var _shade: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	column.custom_minimum_size.x = 720
	center.add_child(column)
	_logo = TextureRect.new()
	_logo.texture = preload("res://ui/logo.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(900, 360)
	column.add_child(_logo)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 72)
	column.add_child(_title)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	column.add_child(_list)
	_help = Label.new()
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_theme_font_size_override("font_size", 20)
	_help.modulate = Color(1, 1, 1, 0.7)
	column.add_child(_help)


func open(which: String) -> void:
	screen = which
	visible = true
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_title.text = Settings.t("title") if which in ["main", "pause"] else Settings.t(which)
	_logo.visible = which == "main"   # the logo on the main menu; other screens show their name
	_title.visible = which != "main"
	_help.text = Settings.t("menu_help")
	_shade.color = Color(0.04, 0.03, 0.06, 0.75 if main.room else 1.0)
	match which:
		"main":
			_back = ""
			_button("start", func() -> void: main.start_game(0))
			_button("levels", func() -> void: open("levels"))
			_button("characters", func() -> void: open("characters"))
			_button("settings", func() -> void: open("settings"))
			_button("quit", func() -> void: get_tree().quit())
		"pause":
			_back = ""
			_title.text = Settings.t("paused")
			_button("resume", func() -> void: main.resume())
			_button("restart", func() -> void: main.restart_room())
			_button("characters", func() -> void: open("characters"))
			_button("settings", func() -> void: open("settings"))
			_button("main_menu", func() -> void: main.to_main_menu())
			_button("quit", func() -> void: get_tree().quit())
		"settings":
			_back = "pause" if main.room else "main"
			_button("language", _then_refresh(Settings.next_language))
			_button("sound_off" if Settings.muted else "sound_on", _then_refresh(Settings.toggle_mute))
			_slider("volume", Settings.volume, Settings.set_volume)
			_button("split_on" if Settings.split_screen else "split_off",
					_then_refresh(func() -> void: main.set_split_screen(not Settings.split_screen)))
			_button("back", back)
		"characters":
			_back = "pause" if main.room else "main"
			var first := "lira" if Settings.swapped else "kaya"
			var second := "kaya" if Settings.swapped else "lira"
			_label(Settings.t("player1") % Settings.t(first))
			_label(Settings.t("player2") % Settings.t(second))
			_button("swap", _then_refresh(func() -> void:
				Settings.toggle_swap()
				main.apply_players()))
			_button("back", back)
		"levels":
			_back = "main"
			var names: Array = Settings.t("room_names")
			for i in names.size():
				var b := _button("", func() -> void: main.start_game(i))
				b.text = Settings.t("room") % [i + 1, names[i]]
			_button("back", back)
	_list.get_child(_first_focusable()).grab_focus.call_deferred()


## Runs `action`, then rebuilds this screen (texts may have changed) keeping the same item focused.
func _then_refresh(action: Callable) -> Callable:
	return func() -> void:
		var focused := get_viewport().gui_get_focus_owner()
		var index := focused.get_index() if focused and focused.get_parent() == _list else -1
		action.call()
		open(screen)
		if index >= 0:
			_list.get_child(index).grab_focus.call_deferred()


func close() -> void:
	visible = false
	screen = ""


## Circle / Esc: one screen back; from the pause screen, back to the game.
func back() -> void:
	if _back != "":
		open(_back)
	elif screen == "pause":
		main.resume()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		back()


func _button(key: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = Settings.t(key) if key != "" else ""
	b.add_theme_font_size_override("font_size", 34)
	b.custom_minimum_size.y = 60
	b.pressed.connect(action)
	_list.add_child(b)
	return b


func _label(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	_list.add_child(l)


func _slider(key: String, value: float, on_change: Callable) -> void:
	_label(Settings.t(key))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = value
	s.custom_minimum_size.y = 40
	s.value_changed.connect(on_change)
	_list.add_child(s)


func _first_focusable() -> int:
	for i in _list.get_child_count():
		if _list.get_child(i) is Button:
			return i
	return 0
