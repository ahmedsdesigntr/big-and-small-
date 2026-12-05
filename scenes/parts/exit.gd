extends Area3D
## The room's exit. Once the page is taken (if it is required) and both Kaya and Lira stand in it,
## both press Triangle (gesture) within GESTURE_WINDOW seconds of each other: the room is done.
## Pages 1-4 are required (the story of the Demon); pages 5-6 are optional (they make the boss easier).

signal completed

const GESTURE_WINDOW := 0.5

@export var page: NodePath   ## the room's page; empty = no page needed
@export var page_required := true
@export var message := "Oda tamam!"
@export var message_en := "Room done!"

var done := false
var _pressed := {}           ## player -> time of their last Triangle press
var _hinted := false


var _glow: Node3D   ## exit_glow.gd: the rune circle and the column of light


func _ready() -> void:
	add_to_group("exit")
	var flat := get_node_or_null("Glow")
	if flat:
		flat.visible = false   # the old flat green pad
	_glow = preload("res://scenes/parts/exit_glow.gd").new()
	add_child(_glow)


func ready_to_leave() -> bool:
	var page_ok: bool = page.is_empty() or not page_required or get_node(page).is_taken
	return not done and page_ok and _players_inside().size() >= 2


func gesture(player: Node3D) -> void:
	if not ready_to_leave() or not overlaps_body(player):
		return
	player.play_gesture()
	var now := Time.get_ticks_msec() / 1000.0
	_pressed[player] = now
	for other in _pressed:
		if other != player and now - _pressed[other] <= GESTURE_WINDOW:
			done = true
			get_tree().call_group("hud", "show_card", message_en if Settings.language == "en" else message)
			completed.emit()
			return


func _physics_process(_delta: float) -> void:
	if _glow:
		var page_ok: bool = page.is_empty() or not page_required or get_node(page).is_taken
		_glow.set_state(page_ok and not done, _players_inside().size() >= 2)
	if not _hinted and ready_to_leave():
		_hinted = true
		get_tree().call_group("hud", "show_card", Settings.t("gesture_hint"))


func _players_inside() -> Array:
	return get_overlapping_bodies().filter(func(b): return b.is_in_group("player"))
