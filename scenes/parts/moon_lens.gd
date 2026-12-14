extends Node3D
## A moonstone: when the moonbeam (moonbeam.gd) falls on it, it wakes, sends toggled(true) once and stays lit,
## so a door that has it as its trigger opens for good.

signal toggled(on: bool)

@export var on_wall := false     ## set into a wall: no foot under it

const BEAM := 1.6

var lit := false
var _stone: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("moon_lens")
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.74, 0.56, 0.27)
	brass.metallic = 0.9
	brass.roughness = 0.35
	_stone = StandardMaterial3D.new()
	_stone.albedo_color = Color(0.2, 0.24, 0.36)
	_stone.roughness = 0.12
	_stone.emission_enabled = true
	_stone.emission = Color(0.6, 0.8, 1.0)
	_stone.emission_energy_multiplier = 0.05
	if not on_wall:
		var body := StaticBody3D.new()
		add_child(body)
		var shape := CollisionShape3D.new()
		shape.shape = CylinderShape3D.new()
		shape.shape.radius = 0.35
		shape.shape.height = BEAM
		shape.position.y = BEAM * 0.5
		body.add_child(shape)
		var foot := CylinderMesh.new()
		foot.top_radius = 0.16
		foot.bottom_radius = 0.4
		foot.height = BEAM - 0.5
		_mesh(foot, Vector3(0, foot.height * 0.5, 0), brass)
	var ball := SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.84
	_mesh(ball, Vector3(0, BEAM, 0), _stone)
	for turn in [Vector3.ZERO, Vector3(PI * 0.5, 0, 0), Vector3(0, 0, PI * 0.5)]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.46
		ring.outer_radius = 0.54
		_mesh(ring, Vector3(0, BEAM, 0), brass).rotation = turn
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 0.8, 1.0)
	_light.light_energy = 0.0
	_light.omni_range = 6.0
	_light.position.y = BEAM + 0.6
	add_child(_light)


func wake() -> void:
	if lit:
		return
	lit = true
	Sound.play_at("spirit_return", global_position)
	var t := create_tween().set_parallel()
	t.tween_property(_stone, "emission_energy_multiplier", 2.2, 0.6)
	t.tween_property(_light, "light_energy", 2.0, 0.6)
	toggled.emit(true)


func _mesh(mesh: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = mat
	add_child(m)
	return m
