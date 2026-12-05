extends "res://scenes/parts/iron_gate.gd"
## The ballroom chandelier: hangs under the ceiling until drop(). Then it lies around the Demon as a
## cage (an iron gate on all four sides). Kaya braces it from any side (Circle) and it rises LIFT
## metres, enough for Lira to run under it to the Demon.

@export var hang_height := 12.5   ## metres above its floor position while it hangs (above the Demon in the camera view)
@export var half_size := 3.4      ## the cage is this far from its centre on each side

var dropped := false


func _ready() -> void:
	super()
	position.y = _closed_y + hang_height
	collision_layer = 0


func drop() -> void:
	dropped = true
	Sound.play_at("chandelier_fall", global_position)
	var t := create_tween()
	t.tween_property(self, "position:y", _closed_y, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	collision_layer = 5


## After a death in the last phase: the cage lies on the floor again, nobody holds it.
func reset() -> void:
	is_open = false
	position.y = _closed_y if dropped else _closed_y + hang_height


func can_brace(pos: Vector3) -> bool:
	if not dropped:
		return false
	var local := to_local(pos)
	var out := maxf(absf(local.x), absf(local.z))
	return out > half_size - 0.5 and out < half_size + 2.6


func hold() -> void:
	if dropped:
		super()
