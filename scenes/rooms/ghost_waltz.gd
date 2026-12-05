extends Node3D
## A ghost couple caught mid-waltz: it turns slowly on the spot and sways up and down a little.

@export var speed := 0.35   ## radians per second
@export var bob := 0.08     ## metres

var _t := 0.0
var _y := 0.0


func _ready() -> void:
	_t = randf() * 10.0
	_y = position.y


func _process(delta: float) -> void:
	_t += delta
	rotate_y(speed * delta)
	position.y = _y + sin(_t * 1.2) * bob
