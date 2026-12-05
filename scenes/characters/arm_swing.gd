extends SkeletonModifier3D
## Attack animation made in code, on top of whatever the AnimationPlayer plays (the models have no
## punch or cast clip): for a moment it turns one arm so it points where the attack goes.
##   swing("punch", "R")  Kaya: a fast straight punch forward (jab), from either hand
##   swing("heavy", "R")  Kaya: the same, a little longer and harder (the third jab, Steel Gloves)
##   swing("cast", "R")   Lira: the arm sweeps up and out ahead, pointing the staff forward
## Works with any skeleton that has upperarm_X / forearm_X / hand_X bones (Kaya and Nox do).
## player.gd adds one to the model's Skeleton3D and calls swing().

## kind -> [seconds, how far down (-) or up (+) the arm points, at the peak]
const MOVES := {
	"punch": [0.28, -0.05],
	"heavy": [0.42, -0.1],
	"cast": [0.5, 0.35],
}
const PEAK := 0.35            ## share of the move spent reaching the target (the rest eases back)

var _kind := ""
var _side := "R"
var _time := 0.0
var _length := 0.0


func swing(kind: String, side := "R") -> void:
	if not MOVES.has(kind):
		return
	_kind = kind
	_side = side
	_time = 0.0
	_length = MOVES[kind][0]


func is_swinging() -> bool:
	return _kind != ""


func _process_modification_with_delta(delta: float) -> void:
	if _kind == "":
		return
	_time += delta
	if _time >= _length:
		_kind = ""
		return
	var sk := get_skeleton()
	if sk == null:
		return
	var f := _time / _length
	# fast out to the peak, then ease back into the animation
	var w := f / PEAK if f < PEAK else 1.0 - smoothstep(PEAK, 1.0, f)
	var body := sk.get_parent()
	while body and not body is CharacterBody3D:
		body = body.get_parent()
	var forward := Vector3.FORWARD
	if body:
		forward = -(body as Node3D).global_basis.z
	forward.y = 0.0
	var aim := (forward.normalized() + Vector3.UP * float(MOVES[_kind][1])).normalized()
	var aim_local := (sk.global_basis.inverse() * aim).normalized()
	_aim_arm(sk, aim_local, w)


## Turns the upper arm so the elbow points along `aim`, then the forearm so the hand does, by weight w.
## Poses are chained by hand from the bones' local poses (the skeleton's global poses are not
## refreshed between two writes inside one modifier pass).
func _aim_arm(sk: Skeleton3D, aim: Vector3, w: float) -> void:
	var up := sk.find_bone("upperarm_" + _side)
	var fore := sk.find_bone("forearm_" + _side)
	var hand := sk.find_bone("hand_" + _side)
	if up < 0 or fore < 0 or hand < 0:
		return
	var g_up := sk.get_bone_global_pose(up)
	var l_fore := sk.get_bone_pose(fore)
	var l_hand := sk.get_bone_pose(hand)
	g_up.basis = _turned(g_up.origin, (g_up * l_fore).origin, aim, w) * g_up.basis
	var g_fore := g_up * l_fore
	g_fore.basis = _turned(g_fore.origin, (g_fore * l_hand).origin, aim, w) * g_fore.basis
	sk.set_bone_global_pose(up, g_up)
	var local := g_up.affine_inverse() * g_fore
	sk.set_bone_pose_rotation(fore, local.basis.orthonormalized().get_rotation_quaternion())


## The rotation (by weight w) that turns the line from -> to so it points along aim.
func _turned(from: Vector3, to: Vector3, aim: Vector3, w: float) -> Basis:
	var now := to - from
	if now.length() < 0.0001:
		return Basis.IDENTITY
	return Basis(Quaternion.IDENTITY.slerp(Quaternion(now.normalized(), aim), clampf(w, 0.0, 1.0)))
