extends StaticBody3D
## The Demon's sword stuck in the floor (fury phase, demon.gd): a long blade from where it struck up to
## his glowing heart. Lira runs up it; Kaya holds it down at the bottom with Circle (it is in the group
## "iron_gate", so kaya.gd brace() / stop_bracing() work on it like on a gate), and while he holds it the
## Demon can't pull it out. demon.gd builds it with setup() and frees it when he pulls it out.
# shortcut: a plain steel box with a glowing edge; Murat's sword model can replace the Mesh.

const WIDTH := 1.8            ## wide enough for Lira to run up
const THICK := 0.5
const GRIP_REACH := 3.5       ## metres from where it pierces the floor that Kaya can grab it

var base: Vector3             ## where it pierces the floor
var top: Vector3              ## the end near his heart
var held := false


func _ready() -> void:
	add_to_group("iron_gate")
	add_to_group("camera_pass")   # the cameras look past it
	collision_layer = 1           # bodies walk on it
	collision_mask = 0


## Lays the blade from `from` (on the floor) up to `to`, its flat top running along that line.
func setup(from: Vector3, to: Vector3) -> void:
	base = from
	top = to
	var length := from.distance_to(to)
	var b := Basis.looking_at((to - from).normalized(), Vector3.UP)
	global_transform = Transform3D(b, (from + to) * 0.5 - b.y * THICK * 0.5)
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, THICK, length)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)
	var mesh := BoxMesh.new()
	mesh.size = box.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.33, 0.38)
	mat.metallic = 0.8
	mat.roughness = 0.3
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0.12, 0.1)   # a red glow, like his heart
	mat.emission_energy_multiplier = 0.6
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)


func can_brace(pos: Vector3) -> bool:
	return Vector2(pos.x - base.x, pos.z - base.z).length() <= GRIP_REACH


func hold() -> void:
	held = true


func release() -> void:
	held = false
