extends OmniLight3D
## A torch's light: its energy wavers a little around `base` (two sines, no allocation).

@export var base := 2.0
var _t := 0.0


func _ready() -> void:
	_t = randf() * 20.0


func _process(delta: float) -> void:
	_t += delta
	light_energy = base * (0.86 + 0.09 * sin(_t * 11.0) + 0.06 * sin(_t * 23.7 + 1.3))
