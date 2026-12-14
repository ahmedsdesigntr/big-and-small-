extends CanvasLayer
## Phone controls: a virtual controller on the glass. It only sends joypad events, so the players, the
## menus and the cinematics work unchanged.
##   left side      drag = walk (push to the edge = run)
##   rest           drag = turn the camera
##   bottom right   the character's moves; each button carries the word for what it does right now
##                  (player.gd button_word) and hides while it does nothing; the one the guide's prompt
##                  asks for glows
##   top right      pause, and over to the other character: one player plays both. The other one waits
##                  where they stand, can't be hurt (player.gd `waiting`), and joins in by themselves in
##                  the moves the two make together (the exits, the final strike). When Kaya throws Lira
##                  the player goes with her: she has to be flown
##   cinematics     only a Skip button
## Android: back = pause / one menu back; leaving the app pauses the game.

const STICK := 130.0                 ## how far the thumb moves the stick, canvas pixels
const LOOK := 0.0032                 ## radians the camera turns per pixel
const LEFT := 0.42                   ## this share of the screen walks
const ATTACK := -2                   ## L2 is an axis, not a joypad button
const SWAP := -3
const HINT := -4
## action (player.gd BUTTONS) -> [joypad button, centre from the bottom right corner, radius]
const MOVES := {
	"jump": [JOY_BUTTON_A, Vector2(-150, -150), 96.0],
	"use": [JOY_BUTTON_X, Vector2(-350, -120), 78.0],
	"action": [JOY_BUTTON_B, Vector2(-300, -300), 78.0],
	"back": [JOY_BUTTON_RIGHT_SHOULDER, Vector2(-120, -360), 78.0],
	"attack": [ATTACK, Vector2(-500, -240), 78.0],
	"gesture": [JOY_BUTTON_Y, Vector2(-290, -490), 78.0],
	"lock": [JOY_BUTTON_RIGHT_STICK, Vector2(-470, -420), 66.0],
}
const KAYA := Color("#e8b04a")
const LIRA := Color("#7fe6f7")

var _face: GradientTexture2D          ## a button's dark, softly lit face
var _icons := {}                     ## icon name -> Texture2D (ui/icons/touch/, tools/make_touch_art.py)
var _font: Font
var main: Node
var device := 0                      ## the controller we are: the character whose device this is (Settings.device_for)
var _pad := Control.new()
var _buttons := {}                   ## joypad button -> {at, r, word, color, glow}, as shown now
var _held := {}                      ## finger -> [joypad button, the device it was pressed for]
var _walk := -1                      ## the finger on the stick, -1 = none
var _walk_from := Vector2.ZERO
var _walk_at := Vector2.ZERO
var _look := -1                      ## the finger turning the camera
var _lifted := false                 ## Kaya had Lira in his hands last frame


func _ready() -> void:
	layer = 100                               # over the cinematics too: their Skip button
	process_mode = Node.PROCESS_MODE_ALWAYS   # cinematics pause the game
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.draw.connect(_draw_pad)
	add_child(_pad)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.62, 0.96, 1.0])
	g.colors = PackedColorArray([Color(0.27, 0.21, 0.4, 0.82), Color(0.11, 0.08, 0.19, 0.78), Color(0.06, 0.045, 0.11, 0.72), Color(0.06, 0.045, 0.11, 0.0)])
	_face = GradientTexture2D.new()
	_face.gradient = g
	_face.fill = GradientTexture2D.FILL_RADIAL
	_face.fill_from = Vector2(0.5, 0.5)
	_face.fill_to = Vector2(0.5, 1.0)
	_face.width = 256
	_face.height = 256
	var face := FontVariation.new()
	face.base_font = preload("res://ui/fonts/EBGaramond.ttf")
	face.variation_opentype = {"wght": 700}
	_font = face
	if not OS.has_feature("mobile"):
		Input.emulate_touch_from_mouse = true   # trying it on a computer: the mouse is the finger


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not main.menu.visible:
			main.toggle_pause()
		elif main.menu.screen == "main":
			get_tree().quit()
		else:
			main.menu.back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and main.room and not get_tree().paused:
		main.toggle_pause()


func _process(_delta: float) -> void:
	visible = not main.menu.visible
	# the story scenes are drawn for 16:9 and keep it; the game and the menus fill the whole phone
	var story := visible and not _playing()
	var aspect := Window.CONTENT_SCALE_ASPECT_KEEP if story else Window.CONTENT_SCALE_ASPECT_EXPAND
	if get_window().content_scale_aspect != aspect:
		get_window().content_scale_aspect = aspect
	get_window().disable_3d = not story   # the room is drawn in the character's own view; only story scenes use this one
	if not visible:
		release_all()
	elif _playing():
		_follow_throw()
	_buttons = _layout() if visible else {}
	_pad.queue_redraw()


## A room is being played (not the intro, a cinematic or the ending).
func _playing() -> bool:
	return main.room != null and not main.cinematic and not main._ending


func _follow_throw() -> void:
	var lira: Node3D = main.room.get_node("Lira")
	if _lifted and lira.launched and lira.waiting and not main.net.linked:
		swap()
	_lifted = main.room.get_node("Kaya").held == lira


func _player() -> Node3D:
	return main.room.get_node("Kaya" if Settings.device_for("Kaya") == device else "Lira")


## The buttons to show now: joypad button -> {at, r, word, color, glow}.
func _layout() -> Dictionary:
	var size := _pad.size - Vector2(_notch(), 0.0)
	if not _playing():
		return {JOY_BUTTON_A: {"at": Vector2(size.x - 110, size.y - 110), "r": 72.0, "word": Settings.t("t_skip"), "icon": "skip", "color": Color.WHITE, "glow": false}}
	var p := _player()
	var kaya: bool = p.can_push_heavy
	var out := {
		JOY_BUTTON_START: {"at": Vector2(size.x - 90, 90), "r": 60.0, "word": "", "icon": "pause", "color": Color.WHITE, "glow": false},
	}
	out[HINT] = {"at": Vector2(size.x - 90, 222), "r": 46.0, "word": "", "icon": "hint", "color": Color.WHITE, "glow": false}
	if not main.net.linked:   # with two phones each one keeps their own character
		out[SWAP] = {"at": Vector2(size.x - 270, 110), "r": 84.0, "word": Settings.t("t_to_lira" if kaya else "t_to_kaya"), "icon": "swap", "color": LIRA if kaya else KAYA, "glow": false}
	var guide: Node = main.room.get_node_or_null("Guide")
	var wanted: String = guide.wanted(p) if guide else ""
	for move: String in MOVES:
		var key: String = p.button_word(move)
		if key == "":
			continue
		var word: String = Settings.t(key)
		var m: Array = MOVES[move]
		out[m[0]] = {"at": size + m[1], "r": m[2], "word": word, "icon": key.trim_prefix("t_"), "color": KAYA if kaya else LIRA,
				"glow": word == wanted or key == "t_together"}
	return out


## Canvas pixels the phone's camera hole takes on the right.
func _notch() -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var screen := DisplayServer.window_get_size()
	return maxf(screen.x - DisplayServer.get_display_safe_area().end.x, 0.0) * _pad.size.x / screen.x


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_down(event.index, event.position)
		else:
			_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _walk:
			_walk_at = event.position
			_send_walk()
		elif event.index == _look:
			_turn(event.relative)


func _down(finger: int, at: Vector2) -> void:
	for id: int in _buttons:
		var b: Dictionary = _buttons[id]
		if at.distance_to(b.at) <= b.r + 8.0:
			if id == SWAP:
				swap()
			elif id == HINT:
				main.hints.ask()
			else:
				_held[finger] = [id, device]
				Input.vibrate_handheld(12, 0.35)
				_send(id, true, device)
				if id == JOY_BUTTON_Y and _playing() and not main.net.linked and _player().together_ready():
					_send(id, true, 1 - device)   # the one who waits joins in
					_send(id, false, 1 - device)
			return
	if not _playing():
		return
	if main.card_text() != "" and main._card.get_global_rect().has_point(at):
		main.close_card()
	elif at.x < _pad.size.x * LEFT:
		if _walk < 0:
			_walk = finger
			_walk_from = at
			_walk_at = at
	elif _look < 0:
		_look = finger


func _up(finger: int) -> void:
	if _held.has(finger):
		_send(_held[finger][0], false, _held[finger][1])
		_held.erase(finger)
	if finger == _walk:
		_walk_at = _walk_from
		_send_walk()
		_walk = -1
	if finger == _look:
		_look = -1


func _send_walk() -> void:
	var v := ((_walk_at - _walk_from) / STICK).limit_length(1.0)
	_axis(JOY_AXIS_LEFT_X, v.x, device)
	_axis(JOY_AXIS_LEFT_Y, v.y, device)
	_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if v.length() > 0.97 else 0.0, device)


func _turn(by: Vector2) -> void:
	for rig in get_tree().get_nodes_in_group("camera_rigs"):
		if rig.target == _player():
			rig.turn(by * LOOK)


func _send(id: int, pressed: bool, to: int) -> void:
	if to == device and id != ATTACK and id != JOY_BUTTON_START:   # pause goes its own way (net.sync_pause)
		main.net.send_input(false, id, 1.0 if pressed else 0.0)
	if id == ATTACK:
		_axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if pressed else 0.0, to)
		return
	var e := InputEventJoypadButton.new()
	e.device = to
	e.button_index = id as JoyButton
	e.pressed = pressed
	Input.parse_input_event(e)


func _axis(axis: JoyAxis, value: float, to: int) -> void:
	if to == device:
		main.net.send_input(true, axis, value)
	var e := InputEventJoypadMotion.new()
	e.device = to
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func release_all() -> void:
	for finger: int in _held.keys() + [_walk, _look]:
		if finger >= 0:
			_up(finger)


## Over to the other character.
func swap() -> void:
	release_all()
	device = 1 - device
	Sound.play("ui_click", -6.0)
	main.show_focus()


func _icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var path := "res://ui/icons/touch/%s.png" % name
		_icons[name] = load(path) if ResourceLoader.exists(path) else null
	return _icons[name]


func _draw_pad() -> void:
	var pressed := _held.values().map(func(h: Array) -> int: return h[0])
	for id: int in _buttons:
		var b: Dictionary = _buttons[id]
		var down := id in pressed
		var r: float = b.r * (0.92 if down else 1.0)
		var tint: Color = b.color
		if b.glow:   # the one to press: a breathing halo
			var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
			for i in 3:
				_pad.draw_arc(b.at, r + 8.0 + i * 7.0 + pulse * 6.0, 0.0, TAU, 64, Color(tint, 0.34 - i * 0.1), 7.0, true)
		_pad.draw_texture_rect(_face, Rect2(b.at - Vector2.ONE * r * 1.04, Vector2.ONE * r * 2.08), false)
		if down:
			_pad.draw_circle(b.at, r * 0.95, Color(tint, 0.4))
		_pad.draw_arc(b.at, r, 0.0, TAU, 72, Color(tint, 1.0 if b.glow or down else 0.75), 5.0 if b.glow else 3.5, true)
		_pad.draw_arc(b.at, r - 9.0, 0.0, TAU, 72, Color(tint, 0.18), 2.0, true)
		var icon := _icon(b.icon)
		var lines: PackedStringArray = b.word.split(" ") if b.word != "" else PackedStringArray()
		var size := int(clampf(r * 0.36, 27.0, 36.0))
		var lift := 0.0 if lines.is_empty() else r * (0.24 if lines.size() == 1 else 0.42)
		if icon:
			var side := r * (0.86 if lines.is_empty() else (0.78 if lines.size() == 1 else 0.58))
			_pad.draw_texture_rect(icon, Rect2(b.at - Vector2(side * 0.5, side * 0.5 + lift), Vector2.ONE * side), false,
					Color.WHITE if down else tint.lerp(Color.WHITE, 0.55))
		var top: float = b.at.y + r * (0.44 if lines.size() == 1 else 0.17) if icon else b.at.y
		for i in lines.size():
			var at := Vector2(b.at.x - r, top + i * size * 0.98)
			_pad.draw_string_outline(_font, at, lines[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, 8, Color(0, 0, 0, 0.75))
			_pad.draw_string(_font, at, lines[i], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, Color("#f8efd9"))
	if not _playing():
		return
	var base := _walk_from if _walk >= 0 else Vector2(280, _pad.size.y - 260)   # at rest: where the stick is
	var seen := 1.0 if _walk >= 0 else 0.5
	var gold := KAYA if Settings.device_for("Kaya") == device else LIRA
	_pad.draw_texture_rect(_face, Rect2(base - Vector2.ONE * STICK * 1.04, Vector2.ONE * STICK * 2.08), false, Color(1, 1, 1, 0.55 * seen))
	_pad.draw_arc(base, STICK, 0.0, TAU, 72, Color(gold, 0.6 * seen), 3.5, true)
	for i in 4:   # four little arrows round the ring
		var out := Vector2.UP.rotated(i * PI / 2.0)
		var side := out.orthogonal() * 11.0
		_pad.draw_colored_polygon(PackedVector2Array([base + out * (STICK - 12.0), base + out * (STICK - 28.0) + side, base + out * (STICK - 28.0) - side]), Color(gold, 0.55 * seen))
	var knob := base + (_walk_at - _walk_from).limit_length(STICK)
	_pad.draw_texture_rect(_face, Rect2(knob - Vector2.ONE * 66.0, Vector2.ONE * 132.0), false, Color(1, 1, 1, seen + 0.2))
	_pad.draw_arc(knob, 60.0, 0.0, TAU, 48, Color(gold, 0.9 * seen), 4.0, true)
