extends Area3D
## Hot air shaft: a column of warm air. A gliding Lira inside it rises to the top.
## Off while a crate or rubble (group "blocks_shaft") sits on its grate.
## Lira glides when her script has is_gliding() returning true (Person 1's glide move).

const LIFT := 4.0   ## metres per second upward

@export var height := 6.0

var blocked := false


func _ready() -> void:
	var shape := BoxShape3D.new()
	shape.size = Vector3(2, height, 2)
	$Column.shape = shape
	$Column.position.y = height / 2.0
	var mesh: CylinderMesh = $Air.mesh.duplicate()
	mesh.height = height
	$Air.mesh = mesh
	$Air.position.y = height / 2.0


func _physics_process(_delta: float) -> void:
	blocked = false
	for b in $Grate.get_overlapping_bodies():
		if b.is_in_group("blocks_shaft"):
			blocked = true
	$Air.visible = not blocked
	if blocked:
		return
	for b in get_overlapping_bodies():
		if b.has_method("is_gliding") and b.is_gliding() and b.global_position.y < global_position.y + height:
			b.velocity.y = LIFT
