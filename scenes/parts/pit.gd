extends Area3D
## Bottom of a pit: whoever falls in respawns at their start point.
## Size: the box shape of the Zone child.

func _ready() -> void:
	body_entered.connect(func(b: Node3D) -> void:
		if b.has_method("respawn"):
			b.respawn())
