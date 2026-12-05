extends Area3D
## Lira's Light Spell (page 6): a bolt of light flying straight ahead. Hurts the Demon (struck()),
## breaks crystals, vanishes on walls. Players don't stop it.
# shortcut: a glowing ball built in code; Murat's spell design replaces the look.

const SPEED := 20.0
const LIFE := 1.6

var caster: Node3D
var direction := Vector3.FORWARD
var _left := LIFE


func _ready() -> void:
	collision_layer = 0
	collision_mask = 5          # bodies and walls (layers 1 + 3)
	monitorable = false
	var shape := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.35
	shape.shape = ball
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.28
	sphere.height = 0.56
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.95, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.5, 0.9, 1.0)
	mat.emission_energy_multiplier = 4.0
	sphere.material = mat
	mesh.mesh = sphere
	add_child(mesh)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.9, 1.0)
	light.omni_range = 3.0
	add_child(light)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	global_position += direction * SPEED * delta
	_left -= delta
	if _left <= 0.0:
		queue_free()


func _on_body(body: Node3D) -> void:
	if body.is_in_group("player"):
		return
	if body.has_method("struck"):
		body.struck(caster, "bolt")
	elif body.is_in_group("crystal"):
		body.smash()
	Sound.play("crystal_shield_hit", -8.0)
	queue_free()
