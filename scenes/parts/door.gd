extends AnimatableBody3D
## Anything that moves out of the way when its trigger (lever, plate) sends toggled(true)
## and back on toggled(false): doors, the bookcase, the bridge.
## Blocks bodies and the spirit (layers 1 + 3).

@export var trigger: NodePath
@export var open_offset := Vector3(0, -6.2, 0)  ## where it moves when open (default: sinks into the floor)
@export var time := 0.8                          ## seconds to open or close

var is_open := false
var _closed: Vector3


func _ready() -> void:
	_closed = position
	if not trigger.is_empty():
		get_node(trigger).toggled.connect(set_open)


func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	create_tween().tween_property(self, "position", _closed + (open_offset if on else Vector3.ZERO), time)
