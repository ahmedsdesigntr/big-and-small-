extends Area3D
## The room's exit. Once the page is taken and both Kaya and Lira stand in it, both press
## Triangle (gesture) within GESTURE_WINDOW seconds of each other: the room is done.

signal completed

const GESTURE_WINDOW := 0.5

@export var page: NodePath   ## the room's page; empty = no page needed
@export var message := "Oda tamam!"

var done := false
var _pressed := {}           ## player -> time of their last Triangle press
var _hinted := false


func _ready() -> void:
	add_to_group("exit")


func ready_to_leave() -> bool:
	return not done and (page.is_empty() or get_node(page).is_taken) and _players_inside().size() >= 2


func gesture(player: Node3D) -> void:
	if not ready_to_leave() or not overlaps_body(player):
		return
	player.play_gesture()
	var now := Time.get_ticks_msec() / 1000.0
	_pressed[player] = now
	for other in _pressed:
		if other != player and now - _pressed[other] <= GESTURE_WINDOW:
			done = true
			get_tree().call_group("hud", "show_card", message)
			completed.emit()
			return


func _physics_process(_delta: float) -> void:
	if not _hinted and ready_to_leave():
		_hinted = true
		get_tree().call_group("hud", "show_card", "İkiniz birlikte Üçgen'e basın.")


func _players_inside() -> Array:
	return get_overlapping_bodies().filter(func(b): return b.is_in_group("player"))
