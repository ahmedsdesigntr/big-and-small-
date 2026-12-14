extends Node3D
## The clock tower's lift, a pair of scales: the car rises when what stands on the weight plate is heavier than
## who rides in it. Kaya weighs 3, a crate 3, Lira 1, and what they carry comes along. Empty, the car comes
## back down by itself. The dial on the wall shows which side is heavier.

@export var plate_at := Vector3(-7, 0, 0)
@export var car_at := Vector3.ZERO
@export var dial_at := Vector3(0, 4, -4)
@export var height := 6.5

const SIZE := 5.0
const SPEED := 1.8
const CRATE := 3
const KAYA := 3
const LIRA := 1

var plate: Area3D
var car: AnimatableBody3D
var counter := 0                 ## the weight on the plate
var load_on_car := 0
var _riders: Area3D
var _pad: Node3D
var _hand: Node3D
var _moving := false


func _ready() -> void:
	var iron := _mat(Color(0.2, 0.19, 0.21), 0.85, 0.4)
	var brass := _mat(Color(0.74, 0.56, 0.27), 0.9, 0.35)
	var wood := _mat(Color(0.85, 0.72, 0.6), 0.0, 0.8)
	wood.albedo_texture = preload("res://art/environment/polyhaven/textures/dark_wooden_planks/dark_wooden_planks_diff_1k.jpg")
	wood.uv1_triplanar = true   # in its own space: the grain rides along
	wood.uv1_scale = Vector3.ONE * 0.4
	plate = _zone(plate_at)
	_pad = Node3D.new()
	plate.add_child(_pad)
	_box(_pad, Vector3(SIZE, 0.1, SIZE), Vector3.ZERO, iron)
	_box(_pad, Vector3(SIZE * 0.8, 0.12, SIZE * 0.8), Vector3.ZERO, brass)
	_box(_pad, Vector3(SIZE * 0.72, 0.14, SIZE * 0.72), Vector3.ZERO, iron)
	car = AnimatableBody3D.new()
	car.collision_layer = 5
	car.collision_mask = 0
	car.sync_to_physics = false
	car.position = car_at
	add_child(car)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(SIZE, 0.5, SIZE)
	shape.position.y = -0.21
	car.add_child(shape)
	_box(car, Vector3(SIZE, 0.5, SIZE), Vector3(0, -0.215, 0), wood)
	for s in [-1, 1]:
		_box(car, Vector3(SIZE + 0.06, 0.2, 0.2), Vector3(0, -0.07, s * (SIZE * 0.5 - 0.08)), brass)
		_box(car, Vector3(0.2, 0.2, SIZE + 0.06), Vector3(s * (SIZE * 0.5 - 0.08), -0.07, 0), brass)
		for s2 in [-1, 1]:
			_box(car, Vector3(0.07, 13.0, 0.07), Vector3(s * (SIZE * 0.5 - 0.1), 6.5, s2 * (SIZE * 0.5 - 0.1)), iron)   # the chains
	_riders = _zone(Vector3.ZERO)
	_riders.reparent(car, false)
	_dial(brass)


func _physics_process(delta: float) -> void:
	counter = _weight(plate)
	load_on_car = _weight(_riders)
	var up := load_on_car > 0 and counter > load_on_car
	var to := car_at.y + (height if up else 0.0)
	if to < car.position.y and _someone_under():
		to = car.position.y
	var was := car.position.y
	car.position.y = move_toward(was, to, SPEED * delta)
	var moving := car.position.y != was
	if moving and not _moving:
		Sound.play_at("iron_gate_open", car.global_position, -8.0)
	_moving = moving
	_pad.position.y = move_toward(_pad.position.y, 0.0 if counter > 0 else 0.03, delta * 0.1)
	_hand.rotation.z = lerp_angle(_hand.rotation.z, clampf((load_on_car - counter) / 6.0, -1.0, 1.0) * 1.4, minf(delta * 5.0, 1.0))


func _weight(zone: Area3D) -> int:
	var sum := 0
	for b in zone.get_overlapping_bodies():
		if b.is_in_group("liftable"):
			sum += CRATE
		elif b.is_in_group("player"):
			sum += KAYA if b.can_push_heavy else LIRA
			for carried in [b.get("held"), b.get("rider")]:
				if carried != null and is_instance_valid(carried):
					sum += LIRA if carried.is_in_group("player") else CRATE
	return sum


func _someone_under() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = BoxShape3D.new()
	q.shape.size = Vector3(SIZE, 0.3, SIZE)
	q.transform = Transform3D(Basis(), car.global_position + Vector3.DOWN * 0.7)
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q).any(func(h: Dictionary) -> bool:
		return h.collider.is_in_group("player") or h.collider.is_in_group("liftable"))


func _zone(at: Vector3) -> Area3D:
	var a := Area3D.new()
	a.position = at
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(SIZE, 2.0, SIZE)
	shape.position.y = 1.05
	a.add_child(shape)
	add_child(a)
	return a


func _dial(brass: Material) -> void:
	var face := MeshInstance3D.new()
	face.mesh = QuadMesh.new()
	face.mesh.size = Vector2(3.0, 3.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/clock_face.gdshader")
	face.material_override = mat
	face.position = dial_at
	add_child(face)
	_hand = Node3D.new()
	_hand.position = dial_at + Vector3(0, 0, 0.06)
	add_child(_hand)
	_box(_hand, Vector3(0.12, 1.2, 0.05), Vector3(0, 0.5, 0), brass)


func _box(parent: Node, size: Vector3, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.position = at
	m.material_override = mat
	parent.add_child(m)


func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m
