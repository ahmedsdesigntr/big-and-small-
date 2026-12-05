extends Node3D
## Rainy night: rain sound while the room is loaded, and every few seconds a lightning flash
## (moon and sky light up, one or two flickers) followed by thunder.

@export var moon_path: NodePath
@export var clouds_path: NodePath
@export var min_gap := 7.0
@export var max_gap := 15.0
@export var flash_energy := 3.5

var _moon: DirectionalLight3D
var _clouds: GeometryInstance3D
var _env: Environment
var _moon_energy := 0.0
var _ambient := 0.0
var _wait := 4.0


func _ready() -> void:
	_moon = get_node_or_null(moon_path) as DirectionalLight3D
	_clouds = get_node_or_null(clouds_path) as GeometryInstance3D
	var we := get_parent().get_parent().find_child("WorldEnvironment", false, false) as WorldEnvironment
	if we:
		_env = we.environment
		_ambient = _env.ambient_light_energy
	if _moon:
		_moon_energy = _moon.light_energy
	Sound.loop_on("rain", "rain_loop", -10.0)


func _exit_tree() -> void:
	Sound.loop_off("rain")


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(min_gap, max_gap)
		_strike()


func _strike() -> void:
	var t := create_tween()
	for i in randi_range(1, 2):
		t.tween_method(_set_flash, 0.0, 1.0, 0.04)
		t.tween_method(_set_flash, 1.0, 0.15, 0.09)
	t.tween_method(_set_flash, 0.15, 0.0, 0.5)
	get_tree().create_timer(randf_range(0.4, 1.4)).timeout.connect(
			func() -> void: Sound.play("thunder_1" if randf() < 0.5 else "thunder_2", -6.0))


func _set_flash(k: float) -> void:
	if _moon:
		_moon.light_energy = _moon_energy + k * flash_energy
	if _env:
		_env.ambient_light_energy = _ambient + k * 1.2
	if _clouds:
		_clouds.set_instance_shader_parameter("flash", k)
