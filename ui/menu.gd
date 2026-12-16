extends Control
## Main menu, pause menu, settings, characters and room choice. Built in code; main.gd owns it.
## Works with both controllers and the keyboard: d-pad / left stick / arrows move, Cross / Enter
## confirm, Circle goes back (Esc / Options are handled by main.gd).
## Look: colours taken from the logo (Kaya's gold and stone, Lira's cyan glow, night purple).
## Only the logo and the sparkles move; Settings.reduce_motion turns all motion off.

const NIGHT_CENTER := Color("#241a3d")
const NIGHT_EDGE := Color("#07060c")
const CARD := Color(0.10, 0.075, 0.17, 0.86)
const CARD_HOVER := Color(0.16, 0.12, 0.26, 0.92)
const CARD_PRESSED := Color(0.32, 0.22, 0.09, 0.95)
const GOLD := Color("#e8b04a")
const GOLD_LIGHT := Color("#ffe2a0")
const CYAN := Color("#7fe6f7")
const CREAM := Color("#f4e9d2")
const MUTED := Color("#cfc3dd")
const FADE_TIME := 0.18
const FOCUS_GROW := 1.04
## The title screen's background: the story's ink drawings drift and cross-fade slowly behind the logo.
const TITLE_ART := ["res://scenes/intro/art/ink_battle.png", "res://scenes/story/art/ink_family.png",
		"res://scenes/intro/art/ink_elders.png", "res://scenes/story/art/ink_demon.png",
		"res://scenes/intro/art/ink_peoples.png", "res://scenes/story/art/ink_mages.png"]
const ART_TIME := 7.0          ## seconds each drawing stays
const ART_GLOW := Color(3.2, 2.7, 4.2, 0.6)   ## brightens the brown ink into a soft glow on the night

var main: Node                 ## set by main.gd
var screen := ""               ## "main", "pause", "settings", "characters", "levels"
var _back := ""                ## the screen Circle returns to ("" = none)
var _list: VBoxContainer
var _title: Label
var _help: Label
var _footer: Label
var _logo: TextureRect
var _panel: PanelContainer
var _column: VBoxContainer
var _bg: TextureRect
var _shade: ColorRect
var _sparkles: CPUParticles2D
var _time := 0.0
var _art: Array[TextureRect] = []
var _art_index := 0
var _art_left := 0.0
var _fade: Tween
var _opening := false          ## true while a screen is being built: its first focus makes no sound


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	_bg = TextureRect.new()
	_bg.texture = _night_gradient()
	_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg.stretch_mode = TextureRect.STRETCH_SCALE
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_bg)
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in 2:
		var art := TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.material = glow
		art.modulate = Color(ART_GLOW, 0.0)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		_art.append(art)
	_shade = ColorRect.new()
	_shade.color = Color(0.03, 0.02, 0.06, 0.72)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_sparkles = _make_sparkles()
	add_child(_sparkles)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 18)
	_column.custom_minimum_size.x = 760
	center.add_child(_column)
	_logo = TextureRect.new()
	_logo.texture = preload("res://ui/logo.png")
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # smooth when a phone shows it small
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.custom_minimum_size = Vector2(980, 450)
	_column.add_child(_logo)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 60)
	_title.add_theme_color_override("font_color", GOLD_LIGHT)
	_title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
	_title.add_theme_constant_override("outline_size", 12)
	_column.add_child(_title)
	_panel = PanelContainer.new()
	_column.add_child(_panel)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 12)
	_panel.add_child(_list)
	_help = Label.new()
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help.add_theme_font_size_override("font_size", 22)
	_help.add_theme_color_override("font_color", MUTED)
	_column.add_child(_help)
	_footer = Label.new()
	_footer.add_theme_font_size_override("font_size", 20)
	_footer.add_theme_color_override("font_color", Color(MUTED, 0.6))
	_footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_footer.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_footer.offset_right = -28
	_footer.offset_bottom = -20
	add_child(_footer)
	resized.connect(_place_sparkles)
	if main.net:
		main.net.changed.connect(func() -> void:
			if visible and screen in ["two_phones", "main"]:
				open(screen))


func open(which: String) -> void:
	screen = which
	visible = true
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var in_game: bool = main.room != null
	_title.text = Settings.t(which)
	_logo.visible = which == "main"
	if Settings.touch:
		_logo.custom_minimum_size = Vector2(980, 330)   # six buttons have to fit under it
		_column.add_theme_constant_override("separation", 10)
	_title.visible = which != "main"
	_bg.visible = not in_game          # in the game the paused room shows behind a dark shade
	for art in _art:
		art.visible = not in_game
	_shade.visible = in_game
	_sparkles.emitting = not Settings.reduce_motion
	_sparkles.visible = not Settings.reduce_motion and not in_game
	_help.text = Settings.t("menu_help")
	_help.visible = not Settings.touch
	_footer.text = Settings.t("team") if which == "main" else ""
	match which:
		"main":
			_back = ""
			if main.PROGRESS.has_save():   # scripts/progress.gd: the room the players reached last time
				_button("", func() -> void: main.continue_game()).text = main.polish.t("continue")
			var guest: bool = main.net != null and main.net.client()
			if not guest:
				_button("start", func() -> void: main.play_intro())
				_button("levels", func() -> void: open("levels"))
			if Settings.touch:
				_button("two_phones", func() -> void: open("two_phones"))
			if not Settings.touch:
				_button("characters", func() -> void: open("characters"))
			_button("settings", func() -> void: open("settings"))
			if Settings.touch:
				_button("credits", func() -> void: open("credits"))
			_button("quit", func() -> void: get_tree().quit())
		"pause":
			_back = ""
			_title.text = Settings.t("paused")
			_button("resume", func() -> void: main.resume())
			if not Settings.touch:   # (the phone has its own button on the screen)
				_button("t_hint", func() -> void:
					main.resume()
					main.hints.ask())
			_button("restart", func() -> void: main.restart_room())
			if not Settings.touch:
				_button("characters", func() -> void: open("characters"))
			_button("settings", func() -> void: open("settings"))
			_button("main_menu", func() -> void: main.to_main_menu())
			_button("quit", func() -> void: get_tree().quit())
		"two_phones":
			_back = "main"
			var net: Node = main.net
			if net.status != "":
				_label(Settings.t(net.status), CYAN)
			if net.hosting and not net.linked:
				_label(Settings.t("net_your_address") % net.local_ip(), GOLD_LIGHT)   # the friend can type this
			if not net.linked and not net.hosting:
				_button("net_host", func() -> void: net.host())
				_button("net_join", func() -> void: net.join())
				_label(Settings.t("net_type_hint"), MUTED)
				var field := LineEdit.new()
				field.placeholder_text = "192.168.1.23"
				field.text = _typed_address
				field.alignment = HORIZONTAL_ALIGNMENT_CENTER
				field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
				field.custom_minimum_size.y = 80 if Settings.touch else 64
				field.add_theme_font_size_override("font_size", 32)
				field.text_changed.connect(func(s: String) -> void: _typed_address = s)
				_list.add_child(field)
				_button("net_join_typed", func() -> void:
					var address: String = net.address_of(_typed_address)
					if address == "":
						net.stop("net_bad_address")
					else:
						net.join(address))
			else:
				_button("net_stop", func() -> void: net.stop())
			_button("back", back)
		"credits":
			_back = "main"
			_label(Settings.t("credits_team"), GOLD_LIGHT)
			_label("Ahmed · Murat · Muhammad · Zaid\nAbdulrahman · Kairoski18", CREAM)
			_label(Settings.t("credits_assets"), CYAN)
			_button("back", back)
		"settings":
			_back = "pause" if in_game else "main"
			_button("language", _then_refresh(Settings.next_language))
			_button("sound_off" if Settings.muted else "sound_on", _then_refresh(Settings.toggle_mute))
			_slider("volume", Settings.volume, Settings.set_volume)
			_slider("music_volume", Settings.music_volume, Settings.set_music_volume)
			if not Settings.touch:
				_button("split_on" if Settings.split_screen else "split_off",
						_then_refresh(func() -> void: main.set_split_screen(not Settings.split_screen)))
			_button("motion_off" if Settings.reduce_motion else "motion_on", _then_refresh(Settings.toggle_motion))
			if not Settings.touch:
				var p: Node = main.polish   # scripts/polish.gd: fullscreen (also F11)
				_button("", _then_refresh(p.toggle_fullscreen)).text = p.t("fullscreen_on" if p.fullscreen else "fullscreen_off")
			_button("back", back)
		"characters":
			_back = "pause" if in_game else "main"
			var first := "lira" if Settings.swapped else "kaya"
			var second := "kaya" if Settings.swapped else "lira"
			_label(Settings.t("player1") % Settings.t(first), GOLD_LIGHT if first == "kaya" else CYAN)
			_label(Settings.t("player2") % Settings.t(second), GOLD_LIGHT if second == "kaya" else CYAN)
			_button("swap", _then_refresh(func() -> void:
				Settings.toggle_swap()
				main.apply_players()))
			_button("back", back)
		"levels":
			_back = "main"
			var names: Array = Settings.t("room_names")
			_label(Settings.t("keepsakes") % [main.STARS.total(), main.ORDER.size() * 3, main.STARS.relics(), main.RELIC.ALL.size()], GOLD_LIGHT)
			for i in main.ORDER.size():
				var index: int = main.ORDER[i]
				var b := _button("", func() -> void: main.start_game(index))
				b.text = Settings.t("room") % [i + 1, names[index]]
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.custom_minimum_size.y = 62   # nine rooms on one screen
				var row: Control = preload("res://ui/star_row.gd").make(main.STARS.of(index),
						int(main.STARS.has_relic(index)) if main.RELIC.ALL.has(index) else -1, 13.0)
				row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
				row.offset_left = -150
				row.offset_right = -20
				row.offset_top = -15
				row.offset_bottom = 15
				b.add_child(row)
			_button("back", back)
	_opening = true
	var first: Control = _list.get_child(_first_focusable())
	(func() -> void:
		if is_instance_valid(first) and first.is_inside_tree():
			first.grab_focus()).call_deferred()
	(func() -> void: _opening = false).call_deferred()
	_fade_in()


func close() -> void:
	visible = false
	screen = ""


## Circle / Esc: one screen back; from the pause screen, back to the game.
func back() -> void:
	Sound.play("ui_back", -4.0)
	if _back != "":
		open(_back)
	elif screen == "pause":
		main.resume()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		get_viewport().set_input_as_handled()
		back()


func _process(delta: float) -> void:
	if not visible or not _logo.visible:
		return
	_art_left -= delta
	if _art_left <= 0.0:
		_next_art()
	if Settings.reduce_motion:
		_logo.position.y = 0.0
		return
	_time += delta
	_logo.position.y = sin(_time * TAU / 4.0) * 6.0   # slow float, one cycle every 4 s


## The next ink drawing fades in over the last one and drifts slowly closer (still with reduce_motion).
func _next_art() -> void:
	_art_left = ART_TIME
	var incoming := _art[_art_index % 2]
	var outgoing := _art[(_art_index + 1) % 2]
	incoming.texture = load(TITLE_ART[_art_index % TITLE_ART.size()])
	_art_index += 1
	incoming.pivot_offset = incoming.size / 2.0
	incoming.scale = Vector2.ONE
	var t := create_tween().set_parallel()
	t.tween_property(incoming, "modulate:a", ART_GLOW.a, 2.0)
	t.tween_property(outgoing, "modulate:a", 0.0, 2.0)
	if not Settings.reduce_motion:
		t.tween_property(incoming, "scale", Vector2(1.1, 1.1), ART_TIME + 2.0)


## Runs `action`, then rebuilds this screen (texts may have changed) keeping the same item focused.
func _then_refresh(action: Callable) -> Callable:
	return func() -> void:
		var focused := get_viewport().gui_get_focus_owner()
		var index := focused.get_index() if focused and focused.get_parent() == _list else -1
		action.call()
		open(screen)
		if index >= 0:
			_list.get_child(index).grab_focus.call_deferred()


var _typed_address := ""   ## what is in the two phones' address box (the screen is rebuilt on every change)


func _button(key: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = Settings.t(key) if key != "" else ""
	b.custom_minimum_size.y = 80 if Settings.touch else 64
	b.pressed.connect(func() -> void: Sound.play("ui_click", -4.0))
	b.pressed.connect(action)
	b.focus_entered.connect(func() -> void:
		_grow(b, FOCUS_GROW)
		if not _opening:
			Sound.play("ui_hover", -10.0))
	b.focus_exited.connect(func() -> void: _grow(b, 1.0))
	b.mouse_entered.connect(b.grab_focus)   # mouse and controller share one highlight
	_list.add_child(b)
	return b


func _label(text: String, color := CREAM) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	_list.add_child(l)


func _slider(key: String, value: float, on_change: Callable) -> void:
	_label(Settings.t(key), MUTED)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.1
	s.value = value
	s.custom_minimum_size.y = 72 if Settings.touch else 44
	s.value_changed.connect(on_change)
	_list.add_child(s)


func _first_focusable() -> int:
	for i in _list.get_child_count():
		if _list.get_child(i) is Button:
			return i
	return 0


func _grow(b: Button, to: float) -> void:
	b.pivot_offset = b.size / 2.0
	if Settings.reduce_motion:
		b.scale = Vector2.ONE * to
		return
	b.create_tween().tween_property(b, "scale", Vector2.ONE * to, 0.12)


func _fade_in() -> void:
	if _fade:
		_fade.kill()   # a newer screen replaces a fade still running
	if Settings.reduce_motion:
		_column.modulate.a = 1.0
		return
	_column.modulate.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_column, "modulate:a", 1.0, FADE_TIME)


func _place_sparkles() -> void:
	_sparkles.position = size / 2.0
	_sparkles.emission_rect_extents = size / 2.0


## Drifting stars: a soft four-point twinkle star (ui/icons/star.png), tinted cyan to gold, drawn
## additive, slowly turning, swelling in and out as they drift up.
func _make_sparkles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = preload("res://ui/icons/star.png")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	p.angle_min = 0.0
	p.angle_max = 45.0
	p.angular_velocity_min = -12.0
	p.angular_velocity_max = 12.0
	var twinkle := Curve.new()
	twinkle.add_point(Vector2(0.0, 0.2))
	twinkle.add_point(Vector2(0.25, 1.0))
	twinkle.add_point(Vector2(0.5, 0.55))
	twinkle.add_point(Vector2(0.75, 1.0))
	twinkle.add_point(Vector2(1.0, 0.2))
	p.scale_amount_curve = twinkle
	p.amount = 60
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(960, 540)
	p.position = Vector2(960, 540)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 22.0
	p.scale_amount_min = 0.18   # the star texture is 64 px
	p.scale_amount_max = 0.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(CYAN, 0.0))
	ramp.add_point(0.3, Color(CYAN, 0.8))
	ramp.add_point(0.7, Color(GOLD_LIGHT, 0.6))
	ramp.set_color(ramp.get_point_count() - 1, Color(GOLD_LIGHT, 0.0))
	p.color_ramp = ramp
	return p


func _night_gradient() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, NIGHT_CENTER)
	g.set_color(1, NIGHT_EDGE)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.42)
	tex.fill_to = Vector2(1.05, 1.05)
	tex.width = 512
	tex.height = 288
	return tex


func _make_theme() -> Theme:
	var t := Theme.new()
	var font := SystemFont.new()   # uses the PC's own serif font; nothing is bundled with the game
	font.font_names = PackedStringArray(["Cambria", "Georgia", "Palatino Linotype", "Book Antiqua", "serif"])
	font.font_weight = 700
	t.default_font = font
	if Settings.touch:   # a phone has none of those: the game's own face
		var own := FontVariation.new()
		own.base_font = preload("res://ui/fonts/EBGaramond.ttf")
		own.variation_opentype = {"wght": 700}
		t.default_font = own
	t.default_font_size = 38 if Settings.touch else 32
	t.set_stylebox("normal", "Button", _box(CARD, Color(1, 1, 1, 0.10), 2))
	t.set_stylebox("hover", "Button", _box(CARD_HOVER, Color(GOLD, 0.55), 2))
	t.set_stylebox("pressed", "Button", _box(CARD_PRESSED, GOLD, 2))
	t.set_stylebox("focus", "Button", _ring())
	t.set_stylebox("disabled", "Button", _box(Color(CARD, 0.4), Color(1, 1, 1, 0.05), 2))
	for state in ["font_color", "font_disabled_color"]:
		t.set_color(state, "Button", CREAM)
	for state in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", GOLD_LIGHT)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.6))
	t.set_constant("outline_size", "Button", 4)
	t.set_color("font_color", "Label", CREAM)
	var panel := _box(Color(0.06, 0.045, 0.11, 0.55), Color(GOLD, 0.25), 2)
	panel.set_content_margin_all(22)
	t.set_stylebox("panel", "PanelContainer", panel)
	var track := _box(Color(1, 1, 1, 0.12), Color(0, 0, 0, 0), 0)
	track.set_content_margin_all(5)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD, Color(0, 0, 0, 0), 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD_LIGHT, Color(0, 0, 0, 0), 0))
	t.set_stylebox("focus", "HSlider", _ring())
	return t


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = border
	b.set_border_width_all(width)
	b.set_corner_radius_all(12)
	b.content_margin_left = 20
	b.content_margin_right = 20
	b.content_margin_top = 8
	b.content_margin_bottom = 8
	return b


## The focus ring: a thick gold outline drawn outside the button, so it never hides the text.
func _ring() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.draw_center = false
	b.border_color = GOLD
	b.set_border_width_all(3)
	b.set_corner_radius_all(14)
	b.set_expand_margin_all(4)
	b.shadow_color = Color(GOLD, 0.35)
	b.shadow_size = 8
	return b
