extends AnimatableBody3D
## A door that slides up when its trigger (a lever or plate) sends toggled(true),
## and back down on toggled(false). Blocks bodies and the spirit (layers 1 + 3).

@export var trigger: NodePath
@export var lift := 3.4      ## metres it rises when open (negative: sinks into the floor)
@export var time := 0.8      ## seconds to open or close

var is_open := false
var _closed_y := 0.0


func _ready() -> void:
	_closed_y = position.y
	if not trigger.is_empty():
		get_node(trigger).toggled.connect(_on_toggled)


func _on_toggled(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	create_tween().tween_property(self, "position:y", _closed_y + (lift if on else 0.0), time)
