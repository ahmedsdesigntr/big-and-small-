extends CharacterBody3D
## Shared by Kaya and Lira: movement, jump, buttons. Each character's own moves live in
## kaya.gd / lira.gd, which extend this script and override _on_button().
## `device` picks the controller: 0 = first PS controller plugged in, 1 = second.
## Keyboard fallback for testing without controllers (see KEYS).
## Movement is relative to the player's own camera: camera_rig.gd writes view_yaw every frame.

@export var device := 0
@export var speed := 4.0            ## metres per second
@export var jump_height := 1.0      ## metres
@export var can_push_heavy := false ## Kaya: true. Pushes crates, counts as "heavy"
@export var camera_distance := 4.0  ## metres the split-screen camera sits behind
@export var focus_height := 1.0     ## the camera looks at this height above the feet

const GRAVITY := 20.0
const DEADZONE := 0.2
const FALL_LIMIT := -10.0           ## below this height the character respawns
const TURN_SPEED := 12.0            ## how fast the body turns to face where it walks
## PS button -> action name. Cross = A, Circle = B, Square = X, Triangle = Y in Godot's naming.
## Touchpad (restart) and Options (pause) are handled by main.gd for both players.
const BUTTONS := {
	JOY_BUTTON_A: "jump",
	JOY_BUTTON_B: "action",
	JOY_BUTTON_X: "use",
	JOY_BUTTON_Y: "gesture",
	JOY_BUTTON_RIGHT_SHOULDER: "back",
}
const KEYS := [
	{"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S,
		"jump": KEY_SPACE, "action": KEY_E, "back": KEY_Q, "use": KEY_F, "gesture": KEY_R},
	{"left": KEY_LEFT, "right": KEY_RIGHT, "up": KEY_UP, "down": KEY_DOWN,
		"jump": KEY_ENTER, "action": KEY_PERIOD, "back": KEY_COMMA, "use": KEY_SLASH, "gesture": KEY_M},
]

## While frozen the body ignores the stick and jump (Lira's body while her spirit is out).
var frozen := false
## The camera's turn around the vertical axis; stick up walks away from the camera.
var view_yaw := 0.0
## Set by Kaya while he holds this player over his head or carries her on his shoulder;
## the body then just follows him.
var carrier: Node3D = null
## True after being thrown: the body keeps its flying speed until it lands or takes control.
var launched := false
var _spawn: Vector3
var _jump_queued := false


func _ready() -> void:
	_spawn = global_position
	add_to_group("player")
	if can_push_heavy:
		add_to_group("heavy")  # presses heavy plates, breaks fragile floors


func _unhandled_input(event: InputEvent) -> void:
	var button := ""
	if event is InputEventJoypadButton and event.device == device and event.pressed:
		button = BUTTONS.get(event.button_index, "")
	elif event is InputEventKey and event.pressed and not event.echo and device < KEYS.size():
		for name: String in ["jump", "action", "back", "use", "gesture"]:
			if event.physical_keycode == KEYS[device][name]:
				button = name
	if button != "":
		_on_button(button)


## Override in kaya.gd / lira.gd for character moves; call super(button) to keep jumping and using.
func _on_button(button: String) -> void:
	if carrier and button == "jump":
		carrier.let_go(self)  # hop off Kaya's hands or shoulder
	elif button == "jump" and not frozen:
		_jump_queued = true
	elif button == "use" and not frozen:
		get_tree().call_group("usable", "try_use", self)
	elif button == "gesture" and not frozen:
		get_tree().call_group("exit", "gesture", self)


## The exit gesture (nod / fist bump / high five).
# shortcut: plays the press_button clip until Person 3's gesture animations exist.
func play_gesture() -> void:
	var anim := get_node_or_null("Animator")
	if anim:
		anim.press_button()


func _physics_process(delta: float) -> void:
	if carrier:
		return
	var dir := move_dir(Vector2.ZERO if frozen else move_input())
	if not launched:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed

	if is_on_floor():
		if _jump_queued:
			velocity.y = sqrt(2.0 * GRAVITY * jump_height)
	else:
		velocity.y -= GRAVITY * delta
	_jump_queued = false

	move_and_slide()
	if launched and is_on_floor():
		launched = false
	_push(dir, delta)

	if dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), TURN_SPEED * delta)
	if global_position.y < FALL_LIMIT:
		respawn()


func respawn() -> void:
	if carrier:
		carrier.let_go(self)
	global_position = _spawn
	velocity = Vector3.ZERO
	launched = false


## Thrown (by Kaya): fly with this velocity until landing.
func launch(v: Vector3) -> void:
	velocity = v
	launched = true


## True while this player's jump button (Cross / Space / Enter) is held down.
func jump_held() -> bool:
	if Input.is_joy_button_pressed(device, JOY_BUTTON_A):
		return true
	return device < KEYS.size() and Input.is_physical_key_pressed(KEYS[device].jump)


## The stick turned into a world direction, as seen from this player's camera.
func move_dir(stick: Vector2) -> Vector3:
	return Vector3(stick.x, 0.0, stick.y).rotated(Vector3.UP, view_yaw)


## Where the split-screen camera looks. Lira overrides this to follow her spirit.
func camera_focus() -> Vector3:
	return global_position + Vector3.UP * focus_height


## Left stick (or keys) as a vector of length 0..1. y is forward/back.
func move_input() -> Vector2:
	var v := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
	if v.length() < DEADZONE:
		v = Vector2.ZERO
	if device < KEYS.size():
		var k: Dictionary = KEYS[device]
		v.x += float(Input.is_physical_key_pressed(k.right)) - float(Input.is_physical_key_pressed(k.left))
		v.y += float(Input.is_physical_key_pressed(k.down)) - float(Input.is_physical_key_pressed(k.up))
	return v.limit_length(1.0)


func _push(dir: Vector3, delta: float) -> void:
	if not can_push_heavy or dir.length() < 0.1:
		return
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider()
		if other != null and other.has_method("push"):
			other.push(dir * speed * 0.6, delta)
