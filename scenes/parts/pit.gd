extends Area3D
## Bottom of a pit: whoever falls in dies (death pose, then the room starts over).
## Size: the box shape of the Zone child.

func _ready() -> void:
	body_entered.connect(func(b: Node3D) -> void:
		if b.has_method("die"):
			b.die())
