extends Node
## The game: menus, the rooms in order, page counter, on-screen cards and the cameras.
## Starts on the main menu (ui/menu.gd). Options / Esc pauses and opens the pause menu.
## Two camera modes (menu setting, or Tab while playing):
##   split (default): each player gets half the screen and a camera behind them (camera_rig.gd), like It Takes Two
##   shared: each room's own RoomCamera, both players on one screen
## Walls in the group "cutaway" (the room's front side) are always hidden, so cameras can look in from outside.
## Touchpad / Backspace restarts the room. Test keys while playing: 1-7 jump to that room.
## Settings (language, sound, who plays whom) live in the autoload Settings (scripts/settings.gd).
# shortcut: this is a minimal GameManager; Person 2's GameManager (fades, page drawings, voice) replaces it.

const ROOMS := [
	"res://scenes/rooms/room_01.tscn",  # bedroom
	"res://scenes/rooms/room_02.tscn",  # library
	"res://scenes/rooms/room_03.tscn",  # courtyard (interlude)
	"res://scenes/rooms/room_04.tscn",  # greenhouse
	"res://scenes/rooms/room_05.tscn",  # iron gallery
	"res://scenes/rooms/room_06.tscn",  # Mavren's study
	"res://scenes/rooms/room_07.tscn",  # ballroom
]
## Music per room (Sound.MUSIC): the house, then darker from the greenhouse on, then the boss.
const ROOM_MUSIC := ["villa", "villa", "villa", "tension", "tension", "tension", "boss"]
## The exit gesture and its sound grow warmer: cold nod, fist bump, high five (the plan's arc).
const ROOM_END_SOUNDS := [
	["gesture_nod", "room_complete_cold"], ["gesture_nod", "room_complete_cold"],
	["gesture_fistbump", "room_complete_warm"], ["gesture_fistbump", "room_complete_warm"],
	["gesture_fistbump", "room_complete_warm"], ["gesture_highfive", "room_complete_joy"],
	["gesture_highfive", "room_complete_joy"],
]
const CARD_TIME := 6.0
const NEXT_ROOM_DELAY := 3.0

@export var debug_keys := true

var room: Node3D
var room_index := 0
var pages: Array[int] = []
var menu: Control
var _screens: CanvasLayer
var _card: Label
var _card_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps listening for Options while the game is paused
	add_to_group("hud")
	_make_card()
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	menu = preload("res://ui/menu.gd").new()
	menu.main = self
	layer.add_child(menu)
	menu.open("main")
	Sound.music("menu")
	Input.joy_connection_changed.connect(func(_id: int, _on: bool) -> void:
		if room:
			show_controllers())


## Menu "Start": the intro cinematic (scenes/intro), then Room 1. Skippable with Options / Esc.
func play_intro() -> void:
	menu.close()
	Sound.music("")   # the intro has its own rain, drone and voices
	var intro: Node = preload("res://scenes/intro/intro.tscn").instantiate()
	add_child(intro)
	intro.finished.connect(func() -> void: start_game(0))


## From the menus: a new game from this room.
func start_game(index: int) -> void:
	pages.clear()
	load_room(index)
	Sound.play("game_start")
	show_controllers()


func resume() -> void:
	get_tree().paused = false
	menu.close()
	Sound.play("pause_out")


func to_main_menu() -> void:
	if room:
		room.queue_free()
		remove_child(room)
		room = null
	_clear_screens()
	get_tree().paused = false
	_card.visible = false
	_card_left = 0.0
	Sound.loops_off()
	Sound.music("menu")
	menu.open("main")


## Which controller drives whom; shown at start and whenever a controller is plugged in or out.
func show_controllers() -> void:
	var pads := Input.get_connected_joypads()
	var lines: Array[String] = []
	for who in ["Kaya", "Lira"]:
		var device := Settings.device_for(who)
		var pad: String = Settings.t("pad") % [device + 1, Input.get_joy_name(device)] if device in pads else Settings.t("no_pad")
		lines.append("%s: %s" % [who, pad])
	show_card("\n".join(lines))


func load_room(index: int) -> void:
	if room:
		room.queue_free()
		remove_child(room)
	room_index = clampi(index, 0, ROOMS.size() - 1)
	get_tree().paused = false
	menu.close()
	Sound.loops_off()
	Sound.music(ROOM_MUSIC[room_index])
	room = load(ROOMS[room_index]).instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var exit := room.get_node_or_null("Exit")
	if exit:
		exit.completed.connect(_on_room_done)
	apply_players()


## Gives each character its controller (character choice) and rebuilds the cameras.
func apply_players() -> void:
	if not room:
		return
	for who in ["Kaya", "Lira"]:
		room.get_node(who).device = Settings.device_for(who)
	_apply_camera()


## Touchpad: the room starts over (its page has to be found again).
func restart_room(message := "") -> void:
	load_room(room_index)
	Sound.play("room_restart")
	show_card(message if message != "" else Settings.t("restarted"))


func toggle_pause() -> void:
	if get_tree().paused:
		resume()
	elif room:
		get_tree().paused = true
		_card.visible = false
		_card_left = 0.0
		Sound.play("pause_in")
		menu.open("pause")


func set_split_screen(on: bool) -> void:
	Settings.set_split_screen(on)
	if room:
		_apply_camera()


func page_found(number: int, text: String) -> void:
	if number not in pages:
		pages.append(number)
	Sound.play("clue_pickup")
	Sound.play("clue_card_open", -4.0)
	show_card((Settings.t("page") % number) + "\n" + text)


func show_card(text: String) -> void:
	_card.text = text
	_card.visible = true
	_card_left = CARD_TIME


func card_text() -> String:
	return _card.text if _card.visible else ""


func _process(delta: float) -> void:
	if _card_left > 0.0:
		_card_left -= delta
		_card.visible = _card_left > 0.0


func _unhandled_input(event: InputEvent) -> void:
	var pause_pressed: bool = (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
	if pause_pressed:
		get_viewport().set_input_as_handled()
		if menu.visible:
			menu.back()   # pause screen: back to the game; settings: back to the pause screen
		else:
			toggle_pause()
		return
	if menu.visible or not room:
		return
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_TOUCHPAD:
		restart_room()
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_BACKSPACE:
		restart_room()
	elif event.physical_keycode == KEY_TAB:
		set_split_screen(not Settings.split_screen)
	elif debug_keys and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_7:
		load_room(event.physical_keycode - KEY_1)


func _on_room_done() -> void:
	for s in ROOM_END_SOUNDS[room_index]:
		Sound.play(s)
	var done_room := room
	await get_tree().create_timer(NEXT_ROOM_DELAY, false).timeout  # waits while paused
	if room == done_room and room_index + 1 < ROOMS.size():  # not if someone jumped rooms meanwhile
		load_room(room_index + 1)


func _apply_camera() -> void:
	_clear_screens()
	for wall in get_tree().get_nodes_in_group("cutaway"):
		wall.visible = false
	var room_cam: Camera3D = room.get_node("RoomCamera")
	room_cam.current = not Settings.split_screen
	if not Settings.split_screen:
		for player_name in ["Kaya", "Lira"]:
			room.get_node(player_name).view_yaw = room_cam.global_rotation.y
		return
	_screens = CanvasLayer.new()
	_screens.process_mode = Node.PROCESS_MODE_PAUSABLE  # cameras stop turning while paused
	add_child(_screens)
	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 6)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screens.add_child(split)
	var order := ["Lira", "Kaya"] if Settings.swapped else ["Kaya", "Lira"]   # player 1 on the left
	for player_name in order:
		split.add_child(_make_screen(room.get_node(player_name)))


func _clear_screens() -> void:
	if _screens:
		_screens.queue_free()
		_screens = null


func _make_screen(player: CharacterBody3D) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	box.add_child(view)
	var rig := preload("res://scripts/camera_rig.gd").new()
	rig.name = player.name + "Camera"
	rig.target = player
	view.add_child(rig)
	return box


func _make_card() -> void:
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_card = Label.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -50
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.custom_minimum_size.x = 1400
	_card.add_theme_font_size_override("font_size", 30)
	_card.add_theme_color_override("font_outline_color", Color.BLACK)
	_card.add_theme_constant_override("outline_size", 10)
	_card.visible = false
	top.add_child(_card)
