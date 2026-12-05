extends Area3D
## Pressure plate: sends toggled(true) while pressed and toggled(false) when released.
## Light plate: any player or crate. Heavy plate: only things in the group "heavy" (Kaya, crates).
## Looks: a carved stone slab in an iron frame with brass studs and a rune circle inlaid in it (amber on a
## heavy plate, cyan on a light one) that lights up and pulses while it is pressed; the slab sinks a little.

signal toggled(on: bool)

@export var heavy := false
@export var runes := true   ## false: a plain stone tile (room 2's floor tiles keep their runes hidden)

var pressed := false
var _inlay: ShaderMaterial
var _light: OmniLight3D


func _ready() -> void:
	_build()


func _physics_process(_delta: float) -> void:
	var now := false
	for b in get_overlapping_bodies():
		if b.is_in_group("heavy") or (not heavy and b.is_in_group("player")):
			now = true
	if now != pressed:
		pressed = now
		Sound.play_at("plate_press" if now else "plate_release", global_position, -4.0)
		$Pad.position.y = -0.08 if now else 0.0
		if _inlay:
			var t := create_tween().set_parallel(true)
			t.tween_method(_set_glow, 1.0 - float(now), float(now), 0.25)
			t.tween_property(_light, "light_energy", 1.6 if now else 0.0, 0.25)
		toggled.emit(now)


func _set_glow(g: float) -> void:
	_inlay.set_shader_parameter("glow", g)


## The slab, the frame and the inlay, sized from the old pad mesh (so every plate keeps its size).
func _build() -> void:
	var old := get_node_or_null("Pad/PadMesh") as MeshInstance3D
	if old == null or not (old.mesh is BoxMesh):
		return
	var size: Vector3 = (old.mesh as BoxMesh).size
	old.visible = false
	var stone := _mat(Color(0.46, 0.43, 0.4), 0.0, 0.9)
	var carved := _mat(Color(0.3, 0.28, 0.27), 0.0, 0.95)
	var iron := _mat(Color(0.2, 0.19, 0.21), 0.85, 0.4)
	var brass := _mat(Color(0.74, 0.56, 0.27), 0.9, 0.35)
	var h := 0.16
	_box($Pad, Vector3(size.x * 0.92, h, size.z * 0.92), Vector3(0, h * 0.5, 0), stone)
	_box($Pad, Vector3(size.x * 0.78, 0.02, size.z * 0.78), Vector3(0, h + 0.005, 0), carved)
	var e := 0.1   # the iron frame stays on the floor while the slab sinks
	for side in [-1, 1]:
		_box(self, Vector3(size.x + e, 0.1, e), Vector3(0, 0.05, side * (size.z + e) * 0.5), iron)
		_box(self, Vector3(e, 0.1, size.z + e), Vector3(side * (size.x + e) * 0.5, 0.05, 0), iron)
		for side2 in [-1, 1]:
			var stud := MeshInstance3D.new()
			var c := CylinderMesh.new()
			c.top_radius = 0.07
			c.bottom_radius = 0.08
			c.height = 0.06
			c.material = brass
			stud.mesh = c
			stud.position = Vector3(side * (size.x + e) * 0.5, 0.12, side2 * (size.z + e) * 0.5)
			add_child(stud)
	if not runes:
		return
	var tint := Color("#ffb347") if heavy else Color("#7fe6f7")
	var quad := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * minf(size.x, size.z) * 0.74
	quad.mesh = q
	quad.rotation.x = -PI * 0.5
	quad.position = Vector3(0, h + 0.02, 0)
	_inlay = ShaderMaterial.new()
	_inlay.shader = preload("res://scenes/parts/fx/plate_runes.gdshader")
	_inlay.set_shader_parameter("color", tint)
	quad.material_override = _inlay
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	$Pad.add_child(quad)
	_light = OmniLight3D.new()
	_light.light_color = tint
	_light.omni_range = maxf(size.x, size.z) * 0.9
	_light.light_energy = 0.0
	_light.position = Vector3(0, 0.6, 0)
	$Pad.add_child(_light)


func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m


func _box(parent: Node, size: Vector3, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	m.mesh = b
	m.position = at
	parent.add_child(m)
