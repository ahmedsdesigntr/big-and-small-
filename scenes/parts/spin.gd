extends Node3D
## Turns for ever around its own axis: the tower's gears, the observatory's planets.

@export var axis := Vector3.UP
@export var speed := 0.3         ## radians per second


func _process(delta: float) -> void:
	rotate_object_local(axis, speed * delta)
