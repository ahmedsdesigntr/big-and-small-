extends StaticBody3D
## A crystal feeding the Demon's shield. Broken by Kaya's ground pound (smash()) or by
## a player next to it pressing Square (use). Sends toggled(true) when broken.

signal toggled(on: bool)

var broken := false


func _ready() -> void:
	add_to_group("usable")
	add_to_group("smashable")
	add_to_group("crystal")


func try_use(player: Node3D) -> void:
	if player.global_position.distance_to(global_position) < 2.0:
		smash()


func smash() -> void:
	if broken:
		return
	broken = true
	Sound.play_at("crystal_break", global_position)
	toggled.emit(true)
	hide()
	collision_layer = 0
