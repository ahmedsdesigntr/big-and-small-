extends Node3D
## One player's camera in split screen: sits behind the player, right stick turns it.
## Stays inside the room: every frame a small sphere is cast from the player back to the camera, and
## the camera stops in front of any wall, ceiling, furniture or the room's front wall (rooms 1-2 show it
## to the player cameras), so it never looks through or out of something. Lira's camera also stops in
## front of Kaya when he stands in the way; Kaya's camera ignores little Lira. Bars and cages (group
## "camera_pass") never stop it. When a room starts it picks the side with the most room behind the player.
## When a wall squeezes it close, the camera rises and looks down over the player instead of sitting
## on their back; if it still ends up very close, the player's own model turns see-through.
## With the stick left alone for a moment while walking, it eases back behind the player.
## Locked on (R3 in the boss fight, player.gd lock_on): it turns to look past the player at the Demon's
## chest or open heart, up or down as needed.
## Looking up: the camera stays at its height and only the lens tilts up (ORBIT_UP_MAX), so little Lira
## can look up at levers and Kaya instead of the camera hitting the floor and tipping down.
## No flicker at corners and furniture edges:
##   - how much to tilt is measured along the player's own chosen angle, never along the tilted one,
##     so tilting can't change its own reason to tilt (that loop made the camera shake);
##   - the tilt moves at a steady speed;
##   - the distance has a dead zone: it comes in at once only when something is clearly closer,
##     and slides back out slowly only when the way is clearly free again.
## main.gd creates one rig per player and sets `target`.

const TURN_SPEED := 2.6              ## radians per second at full stick
const PITCH_MIN := -1.15             ## looking down
const PITCH_MAX := 0.9               ## looking up (about 50 degrees)
const ORBIT_UP_MAX := 0.05           ## the camera never swings lower than this; looking further up tilts
                                     ## the lens in place (orbiting down took Lira's camera into the floor)
const PITCH_DEFAULT := -0.42
const PITCH_SQUEEZED := -1.3         ## how far it tips down when a wall pushes it in (almost overhead)
const FOLLOW := 10.0                 ## how quickly the rig catches up with the player
const TILT_SPEED := 1.2              ## share of the full squeeze tilt per second, both ways
const DEADZONE := 0.2
const WALL_MASK := 5                 ## layers 1 + 3: walls, ceilings, iron, furniture pull the camera in
const CAMERA_RADIUS := 0.35          ## the camera's own size against walls, so the view never clips
                                     ## (smaller for Lira: it starts at her focus, half a metre up)
const LOCK_TURN := 6.0               ## how quickly a locked-on camera swings to the Demon
const LOCK_LOOK_DOWN := 0.12         ## radians: a little below his chest, so the floor and the player show too
const RECENTER_AFTER := 1.6          ## seconds of no stick before it eases behind a walking player
const RECENTER_SPEED := 1.4          ## radians per second
const FADE_RATIO := 0.3              ## closer than this share of its distance: the player turns see-through
const EASE_OUT := 3.0                ## m/s: the camera slides back out this fast once the way is free
const IN_SLACK := 0.08               ## metres: a wall must be this much closer before the camera jumps in
const OUT_SLACK := 0.35              ## metres: the way must be this much freer before it slides back out
## Keyboard camera turn for testing without controllers: [left, right] per device.
const TURN_KEYS := [[KEY_Z, KEY_X], [KEY_J, KEY_L]]
## Ground shake from the giant's steps (quake()): metres the camera jolts at power 1 right next to him,
## how fast it settles, and how far away it can still be felt.
const QUAKE_JOLT := 0.06
const QUAKE_SETTLE := 7.0
const QUAKE_REACH := 18.0

var target: CharacterBody3D
var yaw := 0.0
var pitch := PITCH_DEFAULT           ## what the player chose with the stick
var camera: Camera3D
var _ball := SphereShape3D.new()
var _skip: Array[RID] = []
var _passes := 0                     ## how many "camera_pass" things _skip was built with
var _tilt := 0.0                     ## 0..1, extra downward tilt while squeezed
var _idle := 0.0
var _faded := {}                     ## player -> whether their model is see-through now
var _dist := 0.0                     ## the camera's distance behind the focus, smoothed
var _quake := 0.0                    ## how hard the ground is shaking under this camera now


func _ready() -> void:
	top_level = true
	add_to_group("camera_rigs")
	_ball.radius = clampf(target.focus_height * 0.5, 0.12, CAMERA_RADIUS)   # must not touch the floor at the start
	_update_skip()
	camera = Camera3D.new()
	camera.current = true
	camera.fov = float(target.get("camera_fov")) if target.get("camera_fov") != null else 70.0
	camera.near = 0.05
	add_child(camera)
	yaw = _roomiest_yaw()
	global_position = target.camera_focus()
	_dist = target.camera_distance


func _process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return   # the room is being swapped; main.gd makes new rigs
	if get_tree().get_node_count_in_group("camera_pass") != _passes:
		_update_skip()   # something see-through came or went (the Demon's sword)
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
	if _locked():
		_follow_lock(delta)
	else:
		_recenter(delta)
	global_position = global_position.lerp(target.camera_focus(), minf(FOLLOW * delta, 1.0))

	var full := float(target.camera_distance)
	# 1. How squeezed is the player's own chosen angle? That decides the tilt (no feedback from the tilt).
	var orbit := minf(pitch, ORBIT_UP_MAX)   # where the camera sits; the rest of a look up is the lens
	var squeeze := 1.0 - _free(orbit, full) / full
	_tilt = move_toward(_tilt, squeeze, TILT_SPEED * delta)
	var shown_pitch := lerpf(orbit, minf(orbit, PITCH_SQUEEZED), _tilt)
	# 2. How far can the camera sit along the angle it actually shows? Dead zone both ways.
	var free := _free(shown_pitch, full)
	if free < _dist - IN_SLACK:
		_dist = free
	elif free > _dist + OUT_SLACK:
		_dist = move_toward(_dist, free, EASE_OUT * delta)
	_dist = minf(_dist, free)   # never inside a wall, whatever the smoothing says
	rotation = Vector3(shown_pitch, yaw, 0.0)
	camera.position = Vector3(0, 0, _dist)
	camera.rotation.x = pitch - orbit
	camera.rotation.z = 0.0
	if _quake > 0.001:   # the giant's step: a short jolt, mostly up and down, that settles quickly
		camera.position += Vector3(randf_range(-0.4, 0.4), randf_range(-1.0, 1.0), 0.0) * _quake * QUAKE_JOLT
		camera.rotation.z = randf_range(-1.0, 1.0) * _quake * 0.004
		_quake = move_toward(_quake, 0.0, QUAKE_SETTLE * _quake * delta + 0.2 * delta)
	target.view_yaw = yaw
	_fade(target, _dist < full * FADE_RATIO)


## The giant stomped at `at` (player.gd _giant_step, through the "camera_rigs" group): shake this camera,
## harder the closer its player is. Lira, small and close to the floor, feels it the most.
func quake(at: Vector3, power: float) -> void:
	if not is_instance_valid(target):
		return
	var near := 1.0 - clampf(target.global_position.distance_to(at) / QUAKE_REACH, 0.0, 1.0)
	var small := 1.0 if target.can_push_heavy else 1.5
	_quake = maxf(_quake, power * near * near * small)


## Free distance behind the focus at this pitch: a sphere the camera's size is cast back from the focus.
func _free(at_pitch: float, length: float) -> float:
	var back := Basis.from_euler(Vector3(at_pitch, yaw, 0.0)) * Vector3.BACK
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _ball
	q.transform = Transform3D(Basis(), global_position)
	q.motion = back * length
	q.collision_mask = WALL_MASK
	q.exclude = _skip
	var hit := get_world_3d().direct_space_state.cast_motion(q)
	return length * hit[0]


## Phone: a finger dragged across the screen turns the camera by these angles (scripts/touch.gd).
func turn(by: Vector2) -> void:
	yaw -= by.x
	pitch = clampf(pitch - by.y, PITCH_MIN, PITCH_MAX)
	_idle = 0.0


func _locked() -> bool:
	return target.get("lock_on") == true and target.lock_target_node() != null


## Turns toward the Demon: yaw so he is straight ahead, pitch so his chest (or heart) is in the middle.
func _follow_lock(delta: float) -> void:
	var from: Vector3 = target.camera_focus()
	var to: Vector3 = target.lock_point() - from
	var flat := Vector2(to.x, to.z).length()
	if flat < 0.5:
		return
	var want_yaw := atan2(-to.x, -to.z)
	var want_pitch := clampf(atan2(to.y, flat) - LOCK_LOOK_DOWN, PITCH_MIN, PITCH_MAX)
	var k := minf(LOCK_TURN * delta, 1.0)
	yaw = lerp_angle(yaw, want_yaw, k)
	pitch = lerpf(pitch, want_pitch, k)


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


func _update_skip() -> void:
	_passes = get_tree().get_node_count_in_group("camera_pass")
	_skip.clear()
	for n in _ignored():
		if n is CollisionObject3D:
			_skip.append(n.get_rid())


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
