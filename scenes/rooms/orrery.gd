extends Node3D
## The brass orrery over Mavren's desk: the one thing in the stopped house that still turns.
## Spins its children Arm0, Arm1, ... around Y at their own speeds (radians per second).

@export var speeds := PackedFloat32Array([0.22, -0.14, 0.08])


func _process(delta: float) -> void:
	for i in speeds.size():
		var arm := get_node_or_null("Arm%d" % i) as Node3D
		if arm:
			arm.rotate_y(speeds[i] * delta)
