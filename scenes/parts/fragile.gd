extends StaticBody3D
## Fragile floor tile: collapses under anything in the group "heavy" (Kaya, crates),
## and comes back after RESTORE seconds. Lira can walk on it.

const RESTORE := 3.0

var _layer := 1


func _ready() -> void:
	_layer = collision_layer
	$Weight.body_entered.connect(func(b: Node3D) -> void:
		if b.is_in_group("heavy") and visible:
			collapse())


func collapse() -> void:
	Sound.play_at("crack_floor_collapse", global_position)
	visible = false
	collision_layer = 0
	await get_tree().create_timer(RESTORE).timeout
	visible = true
	collision_layer = _layer
