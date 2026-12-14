extends Area3D
## The observatory's mirrors: a mirror on a foot, square to one of two diagonals. The player it belongs to
## presses Square (use) next to it to turn it a quarter. Kaya's are big and of stone, Lira's small and silver
## (his fingers are too thick for them). moonbeam.gd reads `back` and says whether the light falls on it (`lit`).

@export var who := "Kaya"
@export var back := false        ## false: light going east turns north; true: it turns south

const TURN := 0.35
const BEAM := 1.6                ## metres: the middle of the glass, where the light runs

var lit := false
var _head: Node3D
var _glass: StandardMaterial3D


func _ready() -> void:
	add_to_group("usable")
	add_to_group("mirror")
	var kaya := who == "Kaya"
	var zone := CollisionShape3D.new()
	zone.shape = SphereShape3D.new()
	zone.shape.radius = 3.6 if kaya else 1.7
	add_child(zone)
	var stone := _mat(Color(0.42, 0.41, 0.46), 0.0, 0.85) if kaya else _mat(Color(0.72, 0.8, 0.88), 0.9, 0.25)
	var metal := _mat(Color(0.78, 0.58, 0.28), 0.9, 0.3) if kaya else _mat(Color(0.5, 0.86, 0.95), 0.8, 0.25)
	var foot := StaticBody3D.new()
	foot.collision_layer = 1
	add_child(foot)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.9 if kaya else 0.25
	shape.shape.height = 2.8 if kaya else 1.6
	shape.position.y = shape.shape.height * 0.5
	foot.add_child(shape)
	var wide := 1.0 if kaya else 0.36
	_cylinder(self, wide, wide * 1.1, 0.25, Vector3(0, 0.125, 0), stone)
	_cylinder(self, wide * 0.62, wide * 0.8, 0.3, Vector3(0, 0.4, 0), stone)
	_head = Node3D.new()
	add_child(_head)
	_cylinder(_head, wide * 0.18, wide * 0.24, BEAM - 0.5, Vector3(0, 0.5 + (BEAM - 0.5) * 0.5, -0.08), metal)
	var r := 1.05 if kaya else 0.5
	_glass = _mat(Color(0.62, 0.72, 0.9), 1.0, 0.06)
	_glass.emission_enabled = true
	_glass.emission = Color(0.55, 0.72, 1.0)
	_glass.emission_energy_multiplier = 0.3
	for part in [[r * 1.14, 0.14, metal, -0.02], [r, 0.16, _glass, 0.0]]:
		var disc := _cylinder(_head, part[0], part[0], part[1], Vector3(0, BEAM, part[3]), part[2])
		disc.rotation.x = PI * 0.5
	if kaya:
		for s in [-1, 1]:   # the handles he takes hold of
			_cylinder(_head, 0.13, 0.13, 0.7, Vector3(s * r * 1.3, BEAM, 0), metal)
	_head.rotation.y = _angle()


func try_use(player: Node3D) -> void:
	if player.name != who or not overlaps_body(player):
		return
	back = not back
	player.play_press()
	Sound.play_at("lever_pull", global_position, 0.0 if who == "Kaya" else -8.0)
	create_tween().tween_property(_head, "rotation:y", _angle(), TURN).set_trans(Tween.TRANS_SINE)


func set_lit(on: bool) -> void:
	if on == lit:
		return
	lit = on
	_glass.emission_energy_multiplier = 1.6 if on else 0.3
	if on:
		Sound.play_at("crystal_shield_hit", global_position, -12.0)


## Where light going this way goes on from here (x, z).
func reflect(way: Vector2i) -> Vector2i:
	return Vector2i(way.y, way.x) if back else Vector2i(-way.y, -way.x)


func _angle() -> float:
	return -PI * 0.25 if back else PI * 0.25


func _cylinder(parent: Node, top: float, bottom: float, height: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 32
	c.material = mat
	m.mesh = c
	m.position = at
	parent.add_child(m)
	return m


func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m
