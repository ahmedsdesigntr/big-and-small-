extends Node3D
## One player's camera in split screen: sits behind the player, right stick turns it.
## A SpringArm3D pulls the camera in when a wall gets between it and the player
## (except the room's open front: walls in the group "cutaway", hidden in every camera mode).
## main.gd creates one rig per player and sets `target`.

const TURN_SPEED := 2.6              ## radians per second at full stick
const PITCH_MIN := -1.1              ## looking down
const PITCH_MAX := 0.25              ## looking slightly up
const FOLLOW := 10.0                 ## how quickly the rig catches up with the player
const DEADZONE := 0.2
const WALL_MASK := 4                 ## physics layer 3: room walls and iron pull the camera in
## Keyboard camera turn for testing without controllers: [left, right] per device.
const TURN_KEYS := [[KEY_Z, KEY_X], [KEY_J, KEY_L]]

var target: CharacterBody3D
var yaw := 0.0
var pitch := -0.45
var camera: Camera3D


func _ready() -> void:
	top_level = true
	var arm := SpringArm3D.new()
	arm.spring_length = target.camera_distance
	arm.collision_mask = WALL_MASK
	arm.margin = 0.2
	for wall in get_tree().get_nodes_in_group("cutaway"):
		arm.add_excluded_object(wall.get_rid())  # the camera may sit outside the open front of the room
	add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	arm.add_child(camera)
	yaw = target.rotation.y
	global_position = target.camera_focus()


func _process(delta: float) -> void:
	var stick := Vector2(Input.get_joy_axis(target.device, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(target.device, JOY_AXIS_RIGHT_Y))
	if stick.length() < DEADZONE:
		stick = Vector2.ZERO
	if target.device < TURN_KEYS.size():
		var keys: Array = TURN_KEYS[target.device]
		stick.x += float(Input.is_physical_key_pressed(keys[1])) - float(Input.is_physical_key_pressed(keys[0]))
	yaw -= stick.x * TURN_SPEED * delta
	pitch = clampf(pitch - stick.y * TURN_SPEED * delta, PITCH_MIN, PITCH_MAX)
	rotation = Vector3(pitch, yaw, 0.0)
	global_position = global_position.lerp(target.camera_focus(), minf(FOLLOW * delta, 1.0))
	target.view_yaw = yaw
