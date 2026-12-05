extends StaticBody3D
## Cracked wall / floor / rubble / box: Kaya's ground pound calls smash() on it.
## (The plan calls it break(), but break is a GDScript keyword.)

signal smashed


func _ready() -> void:
	add_to_group("smashable")


func smash() -> void:
	Sound.play_at("wall_break", global_position)
	smashed.emit()
	queue_free()
