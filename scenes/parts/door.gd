extends AnimatableBody3D
## Anything that moves out of the way when its triggers say so: doors, the bookcase, the bridge.
## Blocks bodies and the spirit (layers 1 + 3).
##   trigger:  one lever / plate; open while it is on (the simple case).
##   triggers: several; open only while ALL of them are on.
##   blockers: plates that must ALL be off (e.g. wrong tiles of a floor puzzle).
## locked_hint: shown on screen when the FIRST trigger turns on but the door stays shut.

@export var trigger: NodePath
@export var triggers: Array[NodePath] = []
@export var blockers: Array[NodePath] = []
@export var locked_hint := ""                    ## a Settings text key, e.g. "door_stuck"
@export var open_offset := Vector3(0, -6.2, 0)  ## where it moves when open (default: sinks into the floor)
@export var time := 0.8                          ## seconds to open or close

var is_open := false
var _closed: Vector3
var _needs: Array[Node] = []
var _forbidden: Array[Node] = []
var _on := {}                                    ## trigger / blocker node -> its last toggled() value


func _ready() -> void:
	_closed = position
	var paths: Array[NodePath] = []
	if not trigger.is_empty():
		paths.append(trigger)
	paths.append_array(triggers)
	for p in paths:
		_needs.append(get_node(p))
	for p in blockers:
		_forbidden.append(get_node(p))
	for n in _needs + _forbidden:
		_on[n] = false
		n.toggled.connect(_on_toggled.bind(n))


func _on_toggled(on: bool, from: Node) -> void:
	_on[from] = on
	var open := _needs.all(func(n): return _on[n]) and not _forbidden.any(func(n): return _on[n])
	set_open(open)
	if on and not open and from == _needs[0] and locked_hint != "":
		get_tree().call_group("hud", "show_card", Settings.t(locked_hint))


func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	Sound.play_at("door_open", global_position)
	create_tween().tween_property(self, "position", _closed + (open_offset if on else Vector3.ZERO), time)
