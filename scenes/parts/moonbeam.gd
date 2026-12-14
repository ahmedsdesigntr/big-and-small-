extends Node3D
## The observatory's beam of moonlight. It starts here, going east (+x) at the mirrors' height, turns at every
## mirror it meets (mirror.gd), passes through bars, and stops at a wall, a crate in the way or a moonstone
## (moon_lens.gd), which it wakes. Players don't stop it.

const REACH := 40.0
const CRATE := 0.9               ## half a crate and a little
const HIT := 0.3                 ## a mirror stands in the beam when it is this close to its line

var points: Array[Vector3] = []  ## the corners, in the room
var _parts: Array[MeshInstance3D] = []
var _end: OmniLight3D
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.albedo_color = Color(0.5, 0.68, 1.0, 0.3)
	_end = OmniLight3D.new()
	_end.light_color = Color(0.6, 0.78, 1.0)
	_end.light_energy = 1.2
	_end.omni_range = 4.0
	add_child(_end)


func _physics_process(_delta: float) -> void:
	var at := global_position
	var way := Vector2i(1, 0)
	var lit := {}
	points = [at]
	for i in 8:
		var dir := Vector3(way.x, 0, way.y)
		var stop := REACH
		var mirror: Node3D = null
		var lens: Node3D = null
		var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + dir * REACH, 4))   # layer 3: walls
		if wall:
			stop = at.distance_to(wall.position)
		for n: Node3D in get_tree().get_nodes_in_group("mirror") + get_tree().get_nodes_in_group("moon_lens"):
			var d := _along(n.global_position - at, dir, HIT)
			if d > 0.5 and d < stop + 0.6 and not lit.has(n):   # (a stone set into the wall is a little inside it)
				stop = d
				mirror = n if n.is_in_group("mirror") else null
				lens = null if mirror else n
		for c: Node3D in get_tree().get_nodes_in_group("liftable"):
			var d := _along(c.global_position - at, dir, CRATE)
			if d > 0.0 and d - 0.7 < stop and c.global_position.y < at.y and c.global_position.y + 2.0 > at.y:
				stop = maxf(d - 0.7, 0.0)
				mirror = null
				lens = null
		at += dir * stop
		points.append(at)
		if lens:
			lens.wake()
		if mirror == null:
			break
		lit[mirror] = true
		way = mirror.reflect(way)
	for m in get_tree().get_nodes_in_group("mirror"):
		m.set_lit(lit.has(m))
	_draw()


## How far along the beam this offset is, -1 when it is off its line.
func _along(to: Vector3, dir: Vector3, width: float) -> float:
	to.y = 0.0
	var d := to.dot(dir)
	return d if (to - dir * d).length() < width else -1.0


func _draw() -> void:
	while _parts.size() < (points.size() - 1) * 2:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.07 if _parts.size() % 2 == 0 else 0.2   # a bright core in a soft sheath
		c.bottom_radius = c.top_radius
		c.height = 1.0
		c.radial_segments = 12
		c.cap_top = false
		c.cap_bottom = false
		m.mesh = c
		m.material_override = _mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.top_level = true
		add_child(m)
		_parts.append(m)
	for i in _parts.size():
		var k := i / 2
		_parts[i].visible = k < points.size() - 1 and points[k].distance_to(points[k + 1]) > 0.05
		if _parts[i].visible:
			var d := points[k + 1] - points[k]
			var along := Basis(Vector3.UP, 0.0) if absf(d.x) < 0.01 else Basis(Vector3.UP, PI * 0.5)
			_parts[i].global_transform = Transform3D(along * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1, d.length(), 1)), (points[k] + points[k + 1]) * 0.5)
	_end.global_position = points[-1] + Vector3.UP * 0.3
