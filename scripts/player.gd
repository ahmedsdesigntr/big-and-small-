extends CharacterBody3D
## One player character (Giant or Minion). Both use this script with different numbers.
## `device` picks the controller: 0 = first PS controller plugged in, 1 = second.
## Keyboard fallback for testing without controllers:
##   device 0 = WASD + Space, device 1 = arrow keys + Enter.

@export var device := 0
@export var speed := 4.0        ## metres per second
@export var jump_height := 1.0  ## metres

const GRAVITY := 20.0
const DEADZONE := 0.2
const FALL_LIMIT := -10.0       ## below this height the character respawns
const KEYS := [
	{"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE},
	{"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN, "jump": KEY_ENTER},
]

var _spawn: Vector3
var _jump_queued := false


func _ready() -> void:
	_spawn = global_position


func _unhandled_input(event: InputEvent) -> void:
	# Cross on a PS controller is JOY_BUTTON_A in Godot.
	if event is InputEventJoypadButton and event.device == device \
			and event.pressed and event.button_index == JOY_BUTTON_A:
		_jump_queued = true
	elif event is InputEventKey and event.pressed and not event.echo \
			and device < KEYS.size() and event.physical_keycode == KEYS[device].jump:
		_jump_queued = true


func _physics_process(delta: float) -> void:
	var stick := _move_input()
	var dir := Vector3(stick.x, 0.0, stick.y)  # stick up = away from the fixed camera
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	if is_on_floor():
		if _jump_queued:
			velocity.y = sqrt(2.0 * GRAVITY * jump_height)
	else:
		velocity.y -= GRAVITY * delta
	_jump_queued = false

	move_and_slide()

	if dir.length() > 0.1:
		look_at(global_position + dir, Vector3.UP)
	if global_position.y < FALL_LIMIT:
		respawn()


func respawn() -> void:
	global_position = _spawn
	velocity = Vector3.ZERO


func _move_input() -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	if v.length() < DEADZONE:
		v = Vector2.ZERO
	if device < KEYS.size():
		var k: Dictionary = KEYS[device]
		v.x += float(Input.is_physical_key_pressed(k.right)) - float(Input.is_physical_key_pressed(k.left))
		v.y += float(Input.is_physical_key_pressed(k.down)) - float(Input.is_physical_key_pressed(k.up))
	return v.limit_length(1.0)
