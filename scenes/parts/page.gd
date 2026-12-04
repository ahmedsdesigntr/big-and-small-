extends Area3D
## A torn page of the book: a player next to it presses Square (use) to take it.
## Tells the game (group "hud") which page it was; the game shows the old man's line.
## revealed_by: a cracked piece (e.g. the iron box) that hides the page until it is smashed.

signal taken

@export var number := 1
@export_multiline var text := ""
@export var revealed_by: NodePath

var is_taken := false


func _ready() -> void:
	add_to_group("usable")
	if not revealed_by.is_empty():
		hide()
		get_node(revealed_by).smashed.connect(show)


func try_use(player: Node3D) -> void:
	if is_taken or not visible or not overlaps_body(player):
		return
	is_taken = true
	if player.has_method("play_press"):
		player.play_press()
	hide()
	set_deferred("monitoring", false)
	get_tree().call_group("hud", "page_found", number, text)
	taken.emit()
