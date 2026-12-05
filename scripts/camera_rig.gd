extends Node3D
## One player's camera in split screen: sits behind the player, right stick turns it.
## Stays inside the room: a SpringArm3D with a small sphere pulls the camera in front of any wall,
## ceiling, furniture or the room's front wall (rooms 1-2 show it to the player cameras), so it never
## looks through or out of something. Lira's camera also stops in front of Kaya when he stands in the
## way; Kaya's camera ignores little Lira. When a room starts it picks the side with the most room
## behind the player.
## When a wall squeezes it close, the camera rises and looks down over the player instead of sitting
## on their back; if it still ends up very close, the player's own model turns see-through.
## With the stick left alone for a moment while walking, it eases back behind the player.
## main.gd creates one rig per player and sets `target`.

const TURN_SPEED := 2.6              ## radians per second at full stick
const PITCH_MIN := -1.15             ## looking down
const PITCH_MAX := 0.2               ## looking slightly up
const PITCH_DEFAULT := -0.42
const PITCH_SQUEEZED := -1.3         ## how far it tips down when a wall pushes it in (almost overhead)
const FOLLOW := 10.0                 ## how quickly the rig catches up with the player
const PITCH_EASE := 4.0              ## how quickly the squeeze tilt comes and goes
const DEADZONE := 0.2
const WALL_MASK := 5                 ## layers 1 + 3: walls, ceilings, iron, furniture pull the camera in
const CAMERA_RADIUS := 0.35          ## the camera's own size against walls, so the view never clips
                                     ## (smaller for Lira: it starts at her focus, half a metre up)
const RECENTER_AFTER := 1.6          ## seconds of no stick before it eases behind a walking player
const RECENTER_SPEED := 1.4          ## radians per second
const FADE_RATIO := 0.3              ## closer than this share of its distance: the player turns see-through
const EASE_OUT := 4.0                ## m/s: after a wall lets go the camera slides back out (in is instant),
                                     ## so an arm grazing an edge (hit, miss, hit...) cannot flicker
## Keyboard camera turn for testing without controllers: [left, right] per device.
const TURN_KEYS := [[KEY_Z, KEY_X], [KEY_J, KEY_L]]

var target: CharacterBody3D
var yaw := 0.0
var pitch := PITCH_DEFAULT           ## what the player chose with the stick
var camera: Camera3D
var _arm: SpringArm3D
var _tilt := 0.0                     ## 0..1, extra downward tilt while squeezed
var _idle := 0.0
var _faded := {}                     ## player -> whether their model is see-through now
var _dist := 0.0                     ## the camera's distance behind the focus, smoothed outward


func _ready() -> void:
	top_level = true
	_arm = SpringArm3D.new()
	_arm.spring_length = target.camera_distance
	_arm.collision_mask = WALL_MASK
	var ball := SphereShape3D.new()
	ball.radius = clampf(target.focus_height * 0.5, 0.12, CAMERA_RADIUS)   # must not touch the floor at the start
	_arm.shape = ball
	_arm.margin = 0.05
	for p in _ignored():
		_arm.add_excluded_object(p.get_rid())
	add_child(_arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 70.0
	camera.near = 0.05
	add_child(camera)                # not under the arm: _process places it at the smoothed distance
	yaw = _roomiest_yaw()
	global_position = target.camera_focus()
	_dist = target.camera_distance


func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return   # the room is being swapped; main.gd makes new rigs
	var stick := Vector2(Input.get_joy_axis(target.device, JOY_AXIS_RIGHT_X),
			Input.get_joy_axis(target.device, JOY_AXIS_RIGHT_Y))
	if stick.length() < DEADZONE:
		stick = Vector2.ZERO
	if target.device < TURN_KEYS.size():
		var keys: Array = TURN_KEYS[target.device]
		stick.x += float(Input.is_physical_key_pressed(keys[1])) - float(Input.is_physical_key_pressed(keys[0]))
	yaw -= stick.x * TURN_SPEED * delta
	pitch = clampf(pitch - stick.y * TURN_SPEED * delta, PITCH_MIN, PITCH_MAX)
	_idle = 0.0 if stick != Vector2.ZERO else _idle + delta
	_recenter(delta)

	# How much a wall squeezes the arm: tip the camera down over the player instead.
	var hit := _arm.get_hit_length()
	_dist = hit if hit < _dist else move_toward(_dist, hit, EASE_OUT * delta)
	camera.position = Vector3(0, 0, _dist)
	var squeeze := 1.0 - clampf(_dist / target.camera_distance, 0.0, 1.0)
	_tilt = lerpf(_tilt, squeeze, minf(PITCH_EASE * delta, 1.0))
	var shown_pitch := lerpf(pitch, minf(pitch, PITCH_SQUEEZED), _tilt)
	rotation = Vector3(shown_pitch, yaw, 0.0)
	global_position = global_position.lerp(target.camera_focus(), minf(FOLLOW * delta, 1.0))
	target.view_yaw = yaw
	_fade(target, _dist < target.camera_distance * FADE_RATIO)


## Walking with the stick left alone: ease behind the player (not when they walk toward the camera).
func _recenter(delta: float) -> void:
	var moving := Vector2(target.velocity.x, target.velocity.z).length() > 1.0
	if _idle < RECENTER_AFTER or not moving or target.frozen:
		return
	var diff := wrapf(target.rotation.y - yaw, -PI, PI)
	if absf(diff) > deg_to_rad(110.0):
		return
	yaw += clampf(diff, -RECENTER_SPEED * delta, RECENTER_SPEED * delta)


## At the start: of eight directions around the player, the one with the most free space behind.
func _roomiest_yaw() -> float:
	var space := target.get_world_3d().direct_space_state
	var from: Vector3 = target.camera_focus()
	var best := target.rotation.y
	var best_free := -1.0
	for i in 8:
		var a := target.rotation.y + i * TAU / 8.0
		var back: Vector3 = Basis.from_euler(Vector3(PITCH_DEFAULT, a, 0)) * Vector3.BACK * target.camera_distance
		var q := PhysicsRayQueryParameters3D.create(from, from + back, WALL_MASK)
		q.exclude = _ignored().map(func(p): return p.get_rid())
		var hit := space.intersect_ray(q)
		var free: float = target.camera_distance if hit.is_empty() else from.distance_to(hit.position)
		if free > best_free + 0.5:   # prefer the player's own facing unless another side is clearly roomier
			best_free = free
			best = a
	return best


## What never stops this camera: its own player, smaller players (Kaya's camera ignores Lira),
## and see-through things (bars, cages: group "camera_pass").
func _ignored() -> Array:
	var out: Array = get_tree().get_nodes_in_group("camera_pass")
	for p in get_tree().get_nodes_in_group("player"):
		if p == target or (target.can_push_heavy and not p.can_push_heavy):
			out.append(p)
	return out


func _fade(p: Node3D, on: bool) -> void:
	if _faded.get(p, false) == on:
		return
	_faded[p] = on
	var model := p.get_node_or_null("Model")
	if model:
		for m in model.find_children("*", "GeometryInstance3D", true, false):
			m.transparency = 0.6 if on else 0.0
