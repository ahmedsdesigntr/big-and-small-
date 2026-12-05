extends Node3D
## The Demon's shield: disappears when every crystal in `crystals` is broken.
## Each crystal feeds it through an energy line in the crystal's colour (fx/tether), pulses running
## toward the shield; when a crystal breaks its line flares and snaps out, and the shield flickers.

signal down

@export var crystals: Array[NodePath] = []

var _left := 0


func _ready() -> void:
	_left = crystals.size()
	for p in crystals:
		var crystal: Node3D = get_node(p)
		var line := _tether(crystal)
		crystal.toggled.connect(func(_on: bool) -> void:
			_snap(line)
			_left -= 1
			if _left <= 0:
				Sound.play("crystal_shield_hit")
				hide()
				down.emit()
			else:
				_flicker())


## A flat strip from the shield's edge to the top of the crystal, turned to face up (seen from the
## players' cameras above it).
func _tether(crystal: Node3D) -> MeshInstance3D:
	var c: Color = crystal.color() if crystal.has_method("color") else Color(0.7, 0.3, 1.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/tether.gdshader")
	mat.set_shader_parameter("color", c)
	var to: Vector3 = crystal.global_position + Vector3.UP * 1.6
	var from := global_position
	var dir := (to - from).normalized()
	from += dir * 5.0   # starts at the shield's surface
	var length := from.distance_to(to)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.45, length)
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	add_child(mi)
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	var normal := side.cross(dir).normalized()
	mi.global_transform = Transform3D(Basis(side, dir, normal), (from + to) * 0.5)
	return mi


## The crystal broke: its line flares and fades out.
func _snap(line: MeshInstance3D) -> void:
	var mat: ShaderMaterial = line.material_override
	var t := line.create_tween()
	t.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 2.5, 0.0, 0.5)
	t.tween_callback(line.queue_free)


## A crystal is gone: the shield flickers.
func _flicker() -> void:
	var t := create_tween()
	for k in 3:
		t.tween_property(self, "scale", Vector3.ONE * 0.94, 0.05)
		t.tween_property(self, "scale", Vector3.ONE, 0.07)
