extends StaticBody3D
## Cracked wall / floor / rubble / box: Kaya's ground pound calls smash() on it.
## (The plan calls it break(), but break is a GDScript keyword.)

signal smashed


func smash() -> void:
	smashed.emit()
	queue_free()
