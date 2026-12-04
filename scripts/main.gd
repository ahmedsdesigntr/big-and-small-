extends Node
## The game: loads the rooms in order, counts pages, shows cards, and runs the camera.
## Two camera modes (Tab switches while playing):
##   split (default): the screen splits, each player gets a camera behind them (camera_rig.gd), like It Takes Two
##   fixed: each room's own RoomCamera, both players on one screen
## Walls in the group "cutaway" (the room's front side) are always hidden, so cameras can look in from outside.
## Either controller: Touchpad restarts the room, Options pauses. Keyboard: Backspace / Esc.
## Test keys while playing: 1-7 jump to that room.
# shortcut: this is a minimal GameManager; Person 2's GameManager (fades, page drawings, voice, menus) replaces it.

const ROOMS := [
	"res://scenes/rooms/room_01.tscn",  # bedroom
	"res://scenes/rooms/room_02.tscn",  # library
	"res://scenes/rooms/room_03.tscn",  # courtyard (interlude)
	"res://scenes/rooms/room_04.tscn",  # greenhouse
	"res://scenes/rooms/room_05.tscn",  # iron gallery
	"res://scenes/rooms/room_06.tscn",  # Mavren's study
	"res://scenes/rooms/room_07.tscn",  # ballroom
]
const CARD_TIME := 6.0
const NEXT_ROOM_DELAY := 3.0

@export var split_screen := true
@export var start_room := 0
@export var debug_keys := true

var room: Node3D
var room_index := 0
var pages: Array[int] = []
var _screens: CanvasLayer
var _card: Label
var _card_left := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps listening for Options while the game is paused
	add_to_group("hud")
	_make_card()
	load_room(start_room)
	Input.joy_connection_changed.connect(func(_id: int, _on: bool) -> void: show_controllers())
	show_controllers()


## Which controller drives whom; shown at start and whenever a controller is plugged in or out.
func show_controllers() -> void:
	var pads := Input.get_connected_joypads()
	var lines: Array[String] = []
	for who in [["Kaya", 0], ["Lira", 1]]:
		var device: int = who[1]
		var pad := ("kol %d: %s" % [device + 1, Input.get_joy_name(device)]) if device in pads else "kol yok, klavye"
		lines.append("%s: %s" % [who[0], pad])
	show_card("
".join(lines))


func load_room(index: int) -> void:
	if room:
		room.queue_free()
		remove_child(room)
	room_index = clampi(index, 0, ROOMS.size() - 1)
	get_tree().paused = false
	room = load(ROOMS[room_index]).instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var exit := room.get_node_or_null("Exit")
	if exit:
		exit.completed.connect(_on_room_done)
	_apply_camera()


## Touchpad: the room starts over (its page has to be found again).
func restart_room(message := "Oda baştan başladı.") -> void:
	load_room(room_index)
	show_card(message)


func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		_card.text = "Duraklatıldı
(Options ya da Esc: devam)"
		_card.visible = true
		_card_left = 0.0
	else:
		_card.visible = false


func set_split_screen(on: bool) -> void:
	split_screen = on
	_apply_camera()


func page_found(number: int, text: String) -> void:
	if number not in pages:
		pages.append(number)
	show_card("Sayfa %d/6\n%s" % [number, text])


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
	if event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START:
			toggle_pause()
		elif event.button_index == JOY_BUTTON_TOUCHPAD and not get_tree().paused:
			restart_room()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_ESCAPE:
		toggle_pause()
	elif get_tree().paused:
		return
	elif event.physical_keycode == KEY_BACKSPACE:
		restart_room()
	elif event.physical_keycode == KEY_TAB:
		set_split_screen(not split_screen)
	elif debug_keys and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_7:
		load_room(event.physical_keycode - KEY_1)


func _on_room_done() -> void:
	var done_room := room
	await get_tree().create_timer(NEXT_ROOM_DELAY, false).timeout  # waits while paused
	if room == done_room and room_index + 1 < ROOMS.size():  # not if someone jumped rooms meanwhile
		load_room(room_index + 1)


func _apply_camera() -> void:
	if _screens:
		_screens.queue_free()
		_screens = null
	for wall in get_tree().get_nodes_in_group("cutaway"):
		wall.visible = false
	var room_cam: Camera3D = room.get_node("RoomCamera")
	room_cam.current = not split_screen
	if not split_screen:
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
	for player_name in ["Kaya", "Lira"]:
		split.add_child(_make_screen(room.get_node(player_name)))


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
