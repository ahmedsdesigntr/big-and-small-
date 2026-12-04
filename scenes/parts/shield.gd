extends Node3D
## The Demon's shield: disappears when every crystal in `crystals` is broken.
## shortcut: only the shield; the Demon's moves and phases are Person 2's boss work.

signal down

@export var crystals: Array[NodePath] = []

var _left := 0


func _ready() -> void:
	_left = crystals.size()
	for p in crystals:
		get_node(p).toggled.connect(func(_on: bool) -> void:
			_left -= 1
			if _left <= 0:
				Sound.play("crystal_shield_hit")
				hide()
				down.emit())
