extends AnimatableBody3D
## Iron gate: stops bodies and Lira's spirit. Kaya holds it up (hold() / release(), called by
## Person 1's brace move). A trigger (lever) sending toggled(true) locks it open for good.

@export var trigger: NodePath
@export var lift := 3.0      ## metres it rises while held or locked
@export var time := 0.4

var is_open := false
var locked := false
var _closed_y := 0.0


func _ready() -> void:
	_closed_y = position.y
	if not trigger.is_empty():
		get_node(trigger).toggled.connect(func(on: bool) -> void:
			if on:
				locked = true
				_move(true))


func hold() -> void:
	_move(true)


func release() -> void:
	if not locked:
		_move(false)


func _move(up: bool) -> void:
	if up == is_open:
		return
	is_open = up
	create_tween().tween_property(self, "position:y", _closed_y + (lift if up else 0.0), time)
