extends Node3D
## The tower clock's pendulum, hanging here and swinging north and south across the bridge. Whoever its weight
## meets is knocked off; they fall to the floor and can try again.

@export var length := 6.0
@export var swing := 0.87        ## radians each way
@export var period := 5.0

const RADIUS := 0.9
const KNOCK := 8.0

var _arm: Node3D
var _t := 0.0


func _ready() -> void:
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.82, 0.62, 0.3)
	brass.metallic = 0.95
	brass.roughness = 0.22
	_arm = Node3D.new()
	add_child(_arm)
	var rod := BoxMesh.new()
	rod.size = Vector3(0.14, length, 0.1)
	var disc := CylinderMesh.new()
	disc.top_radius = RADIUS
	disc.bottom_radius = RADIUS
	disc.height = 0.4
	for part in [[rod, Vector3(0, -length * 0.5, 0), 0.0], [disc, Vector3(0, -length, 0), PI * 0.5]]:
		var m := MeshInstance3D.new()
		m.mesh = part[0]
		m.position = part[1]
		m.rotation.z = part[2]
		m.material_override = brass
		_arm.add_child(m)


func _physics_process(delta: float) -> void:
	var before := sin(_t * TAU / period)
	_t += delta
	var now := sin(_t * TAU / period)
	_arm.rotation.x = now * swing
	if signf(before) != signf(now):
		Sound.play_at("plate_press", bob(), -6.0)   # tick
	for p in get_tree().get_nodes_in_group("player"):
		if p.dead or p.waiting or p.remote or p.launched or p.carrier:
			continue
		var to := _nearest(p) - bob()
		if absf(to.x) < 0.2 + p.get_node("Collision").shape.radius and Vector2(to.y, to.z).length() < RADIUS + p.get_node("Collision").shape.radius:
			p.launch(Vector3(0, 3.0, -KNOCK * signf(cos(_t * TAU / period))))
			Sound.play("thud")
			get_tree().call_group("polish", "hurt_flash", p)


func bob() -> Vector3:
	return _arm.global_transform * Vector3(0, -length, 0)


## The point on this player's axis closest in height to the weight.
func _nearest(p: Node3D) -> Vector3:
	var shape: CapsuleShape3D = p.get_node("Collision").shape
	return Vector3(p.global_position.x, clampf(bob().y, p.global_position.y + shape.radius, p.global_position.y + shape.height - shape.radius), p.global_position.z)
