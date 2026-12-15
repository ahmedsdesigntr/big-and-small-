extends RigidBody3D
## Things to kick about (It Takes Two fills every room with things that answer a touch): a bucket, a stool, a
## barrel... off the path in most rooms. Whoever walks into one sends it off: the giant kicks it across the room,
## the fairy gives it a nudge. Only for fun: nothing in a puzzle looks at them. main.gd calls spawn_all.
## Their own collision layer: they roll on the world and get shoved by the players, but nothing stops on them.

const MODELS := "res://art/environment/polyhaven/models/%s/%s_1k.gltf"
const LAYER := 1 << 9            ## layer 10: no one else's mask has it
const KICK := {true: [7.0, 3.5], false: [2.2, 1.2]}   ## giant? -> [m/s away, m/s up]
const AGAIN := 0.5               ## seconds before the same toy is kicked again
## model -> [height in metres, kg]
const KINDS := {
	"wooden_bucket_01": [0.5, 3.0], "wooden_stool_01": [0.6, 4.0], "wine_barrel_01": [1.1, 20.0],
	"Rockingchair_01": [1.2, 12.0], "antique_ceramic_vase_01": [0.6, 2.0], "brass_candleholders": [0.45, 1.5],
	"wooden_broom": [1.4, 1.5],
}
## room -> [[where, model], ...]   (spots off the path: 3 m or more from every puzzle part; none in the ballroom)
const ALL := {
	0: [[Vector3(5, 0, -5), "wooden_bucket_01"], [Vector3(10.5, 0, -4), "Rockingchair_01"], [Vector3(7, 0, 9.5), "wooden_stool_01"]],
	1: [[Vector3(11, 0, -6), "wooden_stool_01"], [Vector3(8, 0, -5), "antique_ceramic_vase_01"]],
	2: [[Vector3(-8, 0, -6), "wooden_bucket_01"], [Vector3(9, 0, 8), "wine_barrel_01"], [Vector3(-10, 0, 8), "wooden_stool_01"]],
	3: [[Vector3(14, 0, -7), "wooden_bucket_01"], [Vector3(15, 0, -4.5), "wooden_broom"]],
	4: [[Vector3(-11, 0, -8), "wine_barrel_01"], [Vector3(1, 0, -8), "wooden_bucket_01"], [Vector3(-7, 0, -6), "wooden_stool_01"]],
	5: [[Vector3(-8, 0, -4), "Rockingchair_01"], [Vector3(15, 0, 0), "antique_ceramic_vase_01"], [Vector3(5, 0, 5), "brass_candleholders"]],
	7: [[Vector3(-13, 0, -8), "wooden_bucket_01"], [Vector3(16, 0, -13), "Rockingchair_01"], [Vector3(3, 0, -7), "brass_candleholders"]],
	8: [[Vector3(-9, 0, -6), "wooden_bucket_01"], [Vector3(6, 0, -7), "wooden_stool_01"]],
}

var home := Vector3.ZERO
var _wait := 0.0
var _area: Area3D


static func spawn_all(room: Node3D, index: int) -> void:
	for i in ALL.get(index, []).size():
		var spot: Array = ALL[index][i]
		var toy: RigidBody3D = load("res://scenes/parts/toy.gd").new()
		toy.name = "Toy%d" % i
		toy.setup(spot[1])
		room.add_child(toy)
		toy.position = spot[0] + Vector3.UP * 0.05
		toy.home = toy.position
		toy.rotation.y = float(i) * 1.3


func setup(model: String) -> void:
	add_to_group("toy")
	collision_layer = LAYER
	collision_mask = 1
	mass = KINDS[model][1]
	var m: Node3D = load(MODELS % [model, model]).instantiate()
	var box := AABB()
	var first := true
	for mesh: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var b := _local(mesh, m) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var s: float = KINDS[model][0] / maxf(box.size.y, 0.01)
	m.scale = Vector3.ONE * s
	m.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * s
	add_child(m)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = box.size * s
	shape.position.y = box.size.y * s * 0.5
	add_child(shape)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 1
	var reach := CollisionShape3D.new()
	reach.shape = BoxShape3D.new()
	reach.shape.size = box.size * s + Vector3(0.3, 0.2, 0.3)
	reach.position = shape.position
	_area.add_child(reach)
	add_child(_area)


## A mesh's transform relative to the model's root (the gltf nests them).
func _local(node: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	while node and node != root:
		t = node.transform * t
		node = node.get_parent() as Node3D
	return t


func _physics_process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if global_position.y < -10.0:   # fell out of the room: back where it stood
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_position = home
	if _wait > 0.0 or _area == null:
		return
	for b in _area.get_overlapping_bodies():
		if b.is_in_group("player") and not b.dead and Vector2(b.velocity.x, b.velocity.z).length() > 0.6:
			kick(b)
			return


## `by` walked into it: off it goes, away from them.
func kick(by: Node3D) -> void:
	_wait = AGAIN
	var giant: bool = by.can_push_heavy
	var away := global_position - by.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else -by.global_basis.z
	var k: Array = KICK[giant]
	linear_velocity = away * k[0] + Vector3.UP * k[1]
	angular_velocity = away.cross(Vector3.UP) * -(6.0 if giant else 2.5)
	Sound.play_at("thud" if giant else "land_crate", global_position, 0.0 if giant else -6.0)
	if giant and get_tree().get_frame() % 3 == 0:
		get_tree().call_group("polish", "quip", "toy_kick")
