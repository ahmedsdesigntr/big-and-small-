@tool
extends StaticBody3D
## Bars: stop bodies (layer 1), Lira's spirit passes. Thin bars with gaps of GAP metres.
## Set width and height in the Inspector; the bars and the collision box rebuild themselves.

const BAR := 0.05
const GAP := 0.15

@export var width := 3.0:
	set(v):
		width = v
		_build()
@export var height := 2.5:
	set(v):
		height = v
		_build()


func _ready() -> void:
	add_to_group("camera_pass")   # see-through: the player cameras pass through bars
	_build()


func _build() -> void:
	if not is_inside_tree():
		return
	for c in get_children():
		c.queue_free()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.35, 0.25)
	var bar := BoxMesh.new()
	bar.size = Vector3(BAR, height, BAR)
	bar.material = mat
	var count := int(width / (BAR + GAP)) + 1
	for i in count:
		var m := MeshInstance3D.new()
		m.mesh = bar
		m.position = Vector3(-width / 2.0 + i * (BAR + GAP), height / 2.0, 0)
		add_child(m)
	var rail := MeshInstance3D.new()
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(width, 0.1, 0.1)
	rail_mesh.material = mat
	rail.mesh = rail_mesh
	rail.position = Vector3(0, height - 0.05, 0)
	add_child(rail)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, 0.2)
	col.shape = shape
	col.position = Vector3(0, height / 2.0, 0)
	add_child(col)
