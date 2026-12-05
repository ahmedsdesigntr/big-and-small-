extends Area3D
## A lever: a player standing in its zone presses Square (use) to pull it.
## Sends toggled(true) once; doors and gates that list it as their trigger open.

signal toggled(on: bool)

@export var who := "any"   ## "any", "Kaya" or "Lira": who can pull it

var pulled := false


func _ready() -> void:
	add_to_group("usable")


func try_use(player: Node3D) -> void:
	if pulled or not overlaps_body(player) or (who != "any" and player.name != who):
		return
	pulled = true
	Sound.play_at("lever_pull", global_position)
	if player.has_method("play_press"):
		player.play_press()
	$Handle.rotation.x = -$Handle.rotation.x
	toggled.emit(true)
