extends Area3D
## The room's exit: when the page is taken and both Kaya and Lira stand in it, the room is done.
# shortcut: done as soon as both stand here; the gesture (both press Triangle) comes with Person 1's gesture work.

signal completed

@export var page: NodePath   ## the room's page; empty = no page needed
@export var message := "Oda tamam!"

var done := false


func _physics_process(_delta: float) -> void:
	if done or (not page.is_empty() and not get_node(page).is_taken):
		return
	var inside := 0
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			inside += 1
	if inside >= 2:
		done = true
		get_tree().call_group("hud", "show_card", message)
		completed.emit()
