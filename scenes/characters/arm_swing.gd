extends SkeletonModifier3D
## Attack animations made in code, on top of whatever the AnimationPlayer plays (the models have no
## punch or cast clip). Each move is a few keyframes for the striking arm and the chest:
##   wind-up    the arm pulls back, the chest turns away
##   strike     the arm snaps out where the attack goes, the chest turns into it and leans forward;
##              `struck` is emitted here (player.gd spawns the effects, the weapon flares)
##   follow     a short hold, a little past the target
##   recover    everything eases back into the animation
##   swing("punch", "R" / "L")  Kaya's jab, either hand
##   swing("heavy", "R")        Kaya's third jab and the Steel Gloves: a bigger wind-up, a harder lean
##   swing("cast", "R")         Lira: the arm sweeps up and back, then points the wand ahead; her wings
##                              open on the wind-up and beat on the cast
## Gestures at a room's exit (player.gd play_gesture()), warmer room by room like the plan's arc:
##   swing("nod")               a short cold nod of the head (rooms 1-2)
##   swing("fistbump", "R", at) the fist goes out to the partner's (rooms 3-5)
##   swing("highfive", "R", at) the hand goes up, then over to the partner's (rooms 6-7)
## `at` is a point in the world the arm reaches for (the partner's hand).
## Held pose: push(true) while Kaya pushes a wardrobe or crate: both arms go out onto it and the chest
## leans in; push(false) eases back (player.gd). A swing plays over it.
## Works with skeletons that have chest / head / upperarm_X / forearm_X / hand_X (Kaya: head_2; Nox:
## wingU_X / wingL_X too). player.gd adds one to the model's Skeleton3D and calls swing().

signal struck(kind: String, side: String)

## Keyframes: [share of the move, arm aim in the body's frame (x right, y up, z forward), arm weight,
## chest twist (radians, toward the striking side), chest lean (radians, + forward), wings open (0..1),
## head nod (radians, + down), reach (0..1: how much the arm aims at `at` instead)]. Missing values are 0.
const MOVES := {
	"punch": {"time": 0.36, "strike": 0.38, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0],
		[0.22, Vector3(0.55, -0.35, -0.6), 0.55, -0.22, -0.05, 0.0],
		[0.38, Vector3(0.0, -0.02, 1.0), 1.0, 0.32, 0.14, 0.0],
		[0.6, Vector3(-0.08, -0.05, 1.0), 1.0, 0.36, 0.16, 0.0],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0]]},
	"heavy": {"time": 0.58, "strike": 0.46, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0],
		[0.3, Vector3(0.75, -0.2, -0.75), 0.8, -0.42, -0.12, 0.0],
		[0.46, Vector3(-0.05, -0.08, 1.0), 1.0, 0.5, 0.26, 0.0],
		[0.66, Vector3(-0.15, -0.12, 1.0), 1.0, 0.55, 0.3, 0.0],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0]]},
	"cast": {"time": 0.62, "strike": 0.48, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0],
		[0.3, Vector3(0.35, 0.9, -0.35), 0.85, -0.15, -0.14, 1.0],
		[0.48, Vector3(0.0, 0.22, 1.0), 1.0, 0.18, 0.12, 0.2],
		[0.7, Vector3(0.0, 0.18, 1.0), 1.0, 0.2, 0.1, 0.6],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0]]},
	"nod": {"time": 0.9, "strike": 0.33, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.3, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.05, 0.0, 0.38],
		[0.5, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.04],
		[0.66, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.02, 0.0, 0.2],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"fistbump": {"time": 0.8, "strike": 0.45, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.25, Vector3(0.45, -0.3, -0.3), 0.5, -0.15, 0.0, 0.0, -0.05, 0.0],
		[0.45, Vector3(0.0, 0.0, 1.0), 1.0, 0.3, 0.1, 0.0, 0.12, 1.0],
		[0.72, Vector3(0.0, 0.0, 1.0), 1.0, 0.3, 0.1, 0.0, 0.12, 1.0],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
	"highfive": {"time": 1.0, "strike": 0.48, "keys": [
		[0.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0],
		[0.28, Vector3(0.4, 1.0, 0.0), 0.9, -0.1, -0.08, 1.0, -0.15, 0.0],
		[0.48, Vector3(0.0, 0.6, 1.0), 1.0, 0.25, 0.22, 0.6, 0.1, 1.0],
		[0.72, Vector3(0.0, 0.6, 1.0), 1.0, 0.25, 0.2, 0.8, 0.1, 1.0],
		[1.0, Vector3(0.3, -0.6, 0.2), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]]},
}
const WING_OPEN := 0.7            ## radians the wings swing open at most

var _kind := ""
var _side := "R"
var _time := 0.0
var _fired := false
var _body: Node3D
var _chest := Transform3D()       ## the chest's pose this pass, after the turn (arms and wings hang on it)
var _at := Vector3.ZERO           ## the world point a gesture reaches for
var _push_on := false
var _push := 0.0                  ## 0..1: how far into the push pose
const PUSH_EASE := 6.0            ## per second
const PUSH_LEAN := 0.32           ## radians the chest leans into a push


func swing(kind: String, side := "R", at := Vector3.ZERO) -> void:
	if not MOVES.has(kind):
		return
	_kind = kind
	_side = side
	_at = at
	_time = 0.0
	_fired = false


func push(on: bool) -> void:
	_push_on = on


func is_swinging() -> bool:
	return _kind != ""


## The striking side of the current (or last) move.
func side() -> String:
	return _side


func _process_modification_with_delta(delta: float) -> void:
	_push = move_toward(_push, 1.0 if _push_on else 0.0, PUSH_EASE * delta)
	if _kind == "":
		if _push > 0.001:
			_push_pose(delta)
		return
	var move: Dictionary = MOVES[_kind]
	_time += delta
	var f: float = _time / float(move.time)
	if not _fired and f >= float(move.strike):
		_fired = true
		struck.emit.call_deferred(_kind, _side)
	if f >= 1.0:
		_kind = ""
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var k := _sample(move.keys, f)
	var body := _find_body(sk)
	var fwd := -body.global_basis.z if body else Vector3.FORWARD
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var mirror := 1.0 if _side == "R" else -1.0
	var a: Vector3 = k[0]
	var aim := (right * a.x * mirror + Vector3.UP * a.y + fwd * a.z).normalized()
	var to_sk := sk.global_basis.inverse()
	if float(k[6]) > 0.0 and _at != Vector3.ZERO:
		var shoulder: Vector3 = sk.global_transform * sk.get_bone_global_pose(maxi(sk.find_bone("upperarm_" + _side), 0)).origin
		var reach := (_at - shoulder).normalized()
		aim = aim.slerp(reach, float(k[6])).normalized() if aim.dot(reach) > -0.99 else reach
	_turn_chest(sk, (to_sk * Vector3.UP).normalized(), (to_sk * right).normalized(), float(k[2]) * mirror, float(k[3]))
	_nod(sk, (to_sk * right).normalized(), float(k[5]))
	_aim_arm(sk, (to_sk * aim).normalized(), float(k[1]), _side)
	_open_wings(sk, (to_sk * fwd).normalized(), float(k[4]))


## The keyframe values at share f, eased between keys: [aim, weight, twist, lean, wings, nod, reach].
func _sample(keys: Array, f: float) -> Array:
	var i := 1
	while i < keys.size() - 1 and f > keys[i][0]:
		i += 1
	var a: Array = keys[i - 1]
	var b: Array = keys[i]
	var t := smoothstep(0.0, 1.0, clampf((f - a[0]) / maxf(b[0] - a[0], 0.0001), 0.0, 1.0))
	var out: Array = [(a[1] as Vector3).lerp(b[1], t)]
	for v in range(2, 8):
		out.append(lerpf(_val(a, v), _val(b, v), t))
	return out


func _val(key: Array, index: int) -> float:
	return float(key[index]) if index < key.size() else 0.0


func _find_body(sk: Skeleton3D) -> Node3D:
	if _body == null:
		var n := sk.get_parent()
		while n and not n is CharacterBody3D:
			n = n.get_parent()
		_body = n
	return _body


## Turns the chest about the body's up axis (toward the striking side) and leans it forward.
func _turn_chest(sk: Skeleton3D, up: Vector3, right: Vector3, twist: float, lean: float) -> void:
	var chest := sk.find_bone("chest")
	if chest < 0:
		return
	_chest = sk.get_bone_global_pose(chest)
	if absf(twist) < 0.001 and absf(lean) < 0.001:
		return
	_chest.basis = Basis(up, twist) * Basis(right, -lean) * _chest.basis
	sk.set_bone_global_pose(chest, _chest)


## Both arms out onto what Kaya pushes, the chest leaning in, a small heave with each step.
func _push_pose(_delta: float) -> void:
	var sk := get_skeleton()
	var body := _find_body(sk) if sk else null
	if body == null:
		return
	var fwd := -body.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var to_sk := sk.global_basis.inverse()
	var heave := 0.05 * sin(Time.get_ticks_msec() * 0.008)
	_turn_chest(sk, (to_sk * Vector3.UP).normalized(), (to_sk * right).normalized(), 0.0, (PUSH_LEAN + heave) * _push)
	for side in ["R", "L"]:
		var out := right * (0.18 if side == "R" else -0.18)
		var aim := (fwd + Vector3.UP * 0.05 + out).normalized()
		_aim_arm(sk, (to_sk * aim).normalized(), _push, side)


## Tips the head forward about the body's right axis (a nod).
func _nod(sk: Skeleton3D, right: Vector3, amount: float) -> void:
	if absf(amount) < 0.001:
		return
	var head := sk.find_bone("head")
	if head < 0:
		head = sk.find_bone("head_2")
	if head < 0:
		return
	var pose := sk.get_bone_global_pose(head)
	if sk.get_bone_parent(head) == sk.find_bone("chest"):
		pose = _chest * sk.get_bone_pose(head)
	sk.set_bone_global_pose(head, Transform3D(Basis(right, -amount) * pose.basis, pose.origin))


## Turns the upper arm so the elbow points along `aim`, then the forearm so the hand does, by weight w.
## Poses are chained by hand from the bones' local poses (the skeleton's global poses are not
## refreshed between two writes inside one modifier pass; the chest may just have turned).
func _aim_arm(sk: Skeleton3D, aim: Vector3, w: float, side: String) -> void:
	var chest := sk.find_bone("chest")
	var up := sk.find_bone("upperarm_" + side)
	var fore := sk.find_bone("forearm_" + side)
	var hand := sk.find_bone("hand_" + side)
	if up < 0 or fore < 0 or hand < 0 or w < 0.001:
		return
	var g_up := sk.get_bone_global_pose(up)
	if chest >= 0 and sk.get_bone_parent(up) == chest:
		g_up = _chest * sk.get_bone_pose(up)
	var l_fore := sk.get_bone_pose(fore)
	var l_hand := sk.get_bone_pose(hand)
	g_up.basis = _turned(g_up.origin, (g_up * l_fore).origin, aim, w) * g_up.basis
	var g_fore := g_up * l_fore
	g_fore.basis = _turned(g_fore.origin, (g_fore * l_hand).origin, aim, w) * g_fore.basis
	sk.set_bone_global_pose(up, g_up)
	var local := g_up.affine_inverse() * g_fore
	sk.set_bone_pose_rotation(fore, local.basis.orthonormalized().get_rotation_quaternion())


## Nox's wings swing open about the body's forward axis (left and right mirrored), with a flutter.
func _open_wings(sk: Skeleton3D, fwd: Vector3, open: float) -> void:
	if open < 0.01:
		return
	var flutter := 1.0 + 0.25 * sin(_time * 40.0)
	var chest := sk.find_bone("chest")
	for wing in ["wingU_L", "wingL_L", "wingU_R", "wingL_R"]:
		var b := sk.find_bone(wing)
		if b < 0:
			continue
		var sign := -1.0 if wing.ends_with("_L") else 1.0
		var pose := sk.get_bone_global_pose(b)
		if sk.get_bone_parent(b) == chest:
			pose = _chest * sk.get_bone_pose(b)
		var turn := Basis(fwd, sign * WING_OPEN * open * flutter)
		sk.set_bone_global_pose(b, Transform3D(turn * pose.basis, pose.origin))


## The rotation (by weight w) that turns the line from -> to so it points along aim.
func _turned(from: Vector3, to: Vector3, aim: Vector3, w: float) -> Basis:
	var now := to - from
	if now.length() < 0.0001:
		return Basis.IDENTITY
	return Basis(Quaternion.IDENTITY.slerp(Quaternion(now.normalized(), aim), clampf(w, 0.0, 1.0)))
