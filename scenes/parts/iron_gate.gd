extends AnimatableBody3D
## Iron gate: stops bodies and Lira's spirit. Kaya braces it (Circle): hold() raises it LIFT metres,
## enough for Lira to run under, and release() drops it. A trigger (lever) sending toggled(true)
## unlocks it for good: it sinks into the floor so Kaya can pass too.

@export var trigger: NodePath
@export var lift := 3.0      ## metres it rises while held
@export var width := 8.0     ## metres; where Kaya can grab it
@export var time := 0.4

var is_open := false
var locked := false
var _closed_y := 0.0


func _ready() -> void:
	add_to_group("iron_gate")
	_closed_y = position.y
	if not trigger.is_empty():
		get_node(trigger).toggled.connect(func(on: bool) -> void:
			if on:
				unlock())


func hold() -> void:
	if not locked:
		_move_to(lift)


func release() -> void:
	if not locked:
		_move_to(0.0)


func unlock() -> void:
	locked = true
	_move_to(-7.2)


func _move_to(offset: float) -> void:
	is_open = offset != 0.0
	Sound.play("iron_gate_open")
	create_tween().tween_property(self, "position:y", _closed_y + offset, time)
