extends Area3D
## A lever: a player standing in its zone presses Square (use) to pull it.
## Sends toggled(true) once; doors and gates that list it as their trigger open.
## Looks: an iron wall plate in a brass frame with rivets and a slot, a brass pivot, a wooden handle with
## an iron grip and a gem on top in the colour of who may pull it (cyan Lira, amber Kaya, gold anyone),
## glowing while it waits. Pulled, the handle swings from up to down with a clank and the gem turns green.

signal toggled(on: bool)

@export var who := "any"   ## "any", "Kaya" or "Lira": who can pull it

const UP := 0.45     ## handle angle (around x) waiting: up, leaning out of the wall
const DOWN := 2.55   ## pulled: down, still out of the wall
const DONE := Color("#7dff9a")

var pulled := false
var _gem: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("usable")
	_build()


func try_use(player: Node3D) -> void:
	if pulled or not overlaps_body(player) or (who != "any" and player.name != who):
		return
	pulled = true
	Sound.play_at("lever_pull", global_position)
	if player.has_method("play_press"):
		player.play_press()
	var t := create_tween()
	t.tween_property($Handle, "rotation:x", DOWN, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _gem:
		var c := create_tween().set_parallel(true)
		c.tween_property(_gem, "emission", Color.WHITE, 0.1)
		c.tween_property(_light, "light_energy", 2.5, 0.1)
		c.chain().tween_property(_gem, "emission", DONE, 0.5)
		c.tween_property(_gem, "albedo_color", DONE, 0.5)
		c.tween_property(_light, "light_color", DONE, 0.5)
		c.tween_property(_light, "light_energy", 0.5, 0.5)
	toggled.emit(true)


func _tint() -> Color:
	return {"Lira": Color("#7fe6f7"), "Kaya": Color("#ffb347")}.get(who, Color("#ffd86b"))


func _build() -> void:
	var handle := get_node_or_null("Handle") as Node3D
	if handle == null:
		return
	for n in ["Base", "Handle/Rod", "Handle/Knob"]:
		var old := get_node_or_null(n) as Node3D
		if old:
			old.visible = false
	var iron := _mat(Color(0.19, 0.18, 0.2), 0.85, 0.4)
	var brass := _mat(Color(0.74, 0.56, 0.27), 0.9, 0.3)
	var wood := _mat(Color(0.36, 0.21, 0.11), 0.0, 0.7)
	var dark := _mat(Color(0.05, 0.04, 0.05), 0.0, 1.0)
	var hub: Vector3 = handle.position
	_box(self, Vector3(0.6, 0.86, 0.04), hub + Vector3(0, 0, -0.1), brass)
	_box(self, Vector3(0.5, 0.76, 0.06), hub + Vector3(0, 0, -0.07), iron)
	_box(self, Vector3(0.1, 0.62, 0.02), hub + Vector3(0, 0, -0.035), dark)   # the slot it swings in
	for x in [-0.2, 0.2]:
		for y in [-0.32, 0.32]:
			var rivet := _mesh(self, _sphere(0.028), hub + Vector3(x, y, -0.04))
			rivet.material_override = brass
	var pivot := CylinderMesh.new()
	pivot.top_radius = 0.085
	pivot.bottom_radius = 0.085
	pivot.height = 0.16
	var p := _mesh(self, pivot, hub)
	p.rotation.z = PI * 0.5
	p.material_override = brass
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.032
	shaft.bottom_radius = 0.04
	shaft.height = 0.58
	_mesh(handle, shaft, Vector3(0, 0.29, 0)).material_override = wood
	var grip := CylinderMesh.new()
	grip.top_radius = 0.048
	grip.bottom_radius = 0.048
	grip.height = 0.12
	_mesh(handle, grip, Vector3(0, 0.48, 0)).material_override = iron
	_gem = _mat(_tint(), 0.2, 0.15)
	_gem.emission_enabled = true
	_gem.emission = _tint()
	_gem.emission_energy_multiplier = 1.6
	_mesh(handle, _sphere(0.075), Vector3(0, 0.62, 0)).material_override = _gem
	_light = OmniLight3D.new()
	_light.light_color = _tint()
	_light.light_energy = 0.7
	_light.omni_range = 1.4
	_light.position = Vector3(0, 0.62, 0.1)
	handle.add_child(_light)
	handle.rotation.x = UP


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _mesh(parent: Node, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	parent.add_child(m)
	return m


func _box(parent: Node, size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = size
	_mesh(parent, b, at).material_override = mat


func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m
