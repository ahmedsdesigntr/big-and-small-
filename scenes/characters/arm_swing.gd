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
## Works with skeletons that have chest / upperarm_X / forearm_X / hand_X (Kaya and Nox; Nox's
## wingU_X / wingL_X too). player.gd adds one to the model's Skeleton3D and calls swing().

signal struck(kind: String, side: String)

## Keyframes: [share of the move, arm aim in the body's frame (x right, y up, z forward), arm weight,
## chest twist (radians, toward the striking side), chest lean (radians, + forward), wings open (0..1)]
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
}
const WING_OPEN := 0.7            ## radians the wings swing open at most

var _kind := ""
var _side := "R"
var _time := 0.0
var _fired := false
var _body: Node3D
var _chest := Transform3D()       ## the chest's pose this pass, after the turn (arms and wings hang on it)


func swing(kind: String, side := "R") -> void:
	if not MOVES.has(kind):
		return
	_kind = kind
	_side = side
	_time = 0.0
	_fired = false


func is_swinging() -> bool:
	return _kind != ""


## The striking side of the current (or last) move.
func side() -> String:
	return _side


func _process_modification_with_delta(delta: float) -> void:
	if _kind == "":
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
	_turn_chest(sk, (to_sk * Vector3.UP).normalized(), (to_sk * right).normalized(), float(k[2]) * mirror, float(k[3]))
	_aim_arm(sk, (to_sk * aim).normalized(), float(k[1]))
	_open_wings(sk, (to_sk * fwd).normalized(), float(k[4]))


## The keyframe values at share f, eased between keys: [aim, weight, twist, lean, wings].
func _sample(keys: Array, f: float) -> Array:
	for i in range(1, keys.size()):
		if f <= keys[i][0]:
			var a: Array = keys[i - 1]
			var b: Array = keys[i]
			var t := smoothstep(0.0, 1.0, (f - a[0]) / maxf(b[0] - a[0], 0.0001))
			var aim: Vector3 = (a[1] as Vector3).lerp(b[1], t)
			return [aim, lerpf(a[2], b[2], t), lerpf(a[3], b[3], t), lerpf(a[4], b[4], t), lerpf(a[5], b[5], t)]
	var last: Array = keys[keys.size() - 1]
	return [last[1], last[2], last[3], last[4], last[5]]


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


## Turns the upper arm so the elbow points along `aim`, then the forearm so the hand does, by weight w.
## Poses are chained by hand from the bones' local poses (the skeleton's global poses are not
## refreshed between two writes inside one modifier pass; the chest may just have turned).
func _aim_arm(sk: Skeleton3D, aim: Vector3, w: float) -> void:
	var chest := sk.find_bone("chest")
	var up := sk.find_bone("upperarm_" + _side)
	var fore := sk.find_bone("forearm_" + _side)
	var hand := sk.find_bone("hand_" + _side)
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
