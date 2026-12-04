extends Area3D
## A clue: a player standing next to it presses Square (use) to pick it up.
## Shows its card on screen and tells the room it was found.

signal found

@export_multiline var text := ""


func _ready() -> void:
	add_to_group("usable")


func try_use(player: Node3D) -> void:
	if not visible or not overlaps_body(player):
		return
	visible = false
	set_deferred("monitoring", false)
	get_tree().call_group("hud", "show_card", text)
	found.emit()
