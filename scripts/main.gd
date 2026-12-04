extends Node
## The game: loads a room and splits the screen. Left half follows Kaya, right half Lira.
## Both halves look into the same 3D world (sub-viewports share the main window's world).
## Also the on-screen card for clues and messages: call_group("hud", "show_card", text).

@export var room_scene: PackedScene

const CARD_TIME := 5.0

var room: Node3D
var _card: Label
var _card_left := 0.0


func _ready() -> void:
	add_to_group("hud")
	room = room_scene.instantiate()
	add_child(room)

	var screens := CanvasLayer.new()
	add_child(screens)
	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 6)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screens.add_child(split)
	for player_name in ["Kaya", "Lira"]:
		split.add_child(_make_screen(room.get_node(player_name)))

	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_card = Label.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -60
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_theme_font_size_override("font_size", 34)
	_card.add_theme_color_override("font_outline_color", Color.BLACK)
	_card.add_theme_constant_override("outline_size", 10)
	_card.visible = false
	top.add_child(_card)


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
