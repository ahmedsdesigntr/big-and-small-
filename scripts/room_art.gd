extends RefCounted
## Extra dressing for a room, on top of its scene (polish.gd calls dress() once per room as it loads):
##   - skirting boards and a crown moulding along the walls, so the room has an architecture and not only boxes
##   - warm pools of lamplight in the dark corners (they waver a little, like candle light)
## Only for the rooms listed in DRESS. Pure looks: nothing here collides or is looked at by a puzzle.

const FLICKER := preload("res://scenes/rooms/torch_flicker.gd")
const WOOD := Color(0.16, 0.09, 0.06)
const SKIRT := Vector2(0.5, 0.14)    ## height, depth (m)
const CROWN := Vector2(0.4, 0.22)
## room -> [[where, energy, (colour)], ...]; the stone rooms (courtyard, greenhouse, iron gallery, clock tower)
## already have textured walls and plenty of lamps, so they are left out: mouldings on bare brick would look wrong.
const DRESS := {
	0: [[Vector3(7.5, 3.2, -5.0), 1.1], [Vector3(-1.5, 3.0, 8.0), 0.9], [Vector3(11.0, 3.0, 8.5), 0.8]],
	1: [[Vector3(-8.5, 2.8, 3.5), 0.9], [Vector3(12.0, 2.8, 3.5), 0.9]],
	7: [[Vector3(-11.0, 3.0, -10.5), 0.9, Color(0.55, 0.7, 1.0)], [Vector3(18.0, 3.0, -10.5), 0.9, Color(0.55, 0.7, 1.0)]],
	5: [[Vector3(-7.0, 3.0, -4.5), 0.9], [Vector3(8.0, 3.0, 5.0), 0.8]],
	6: [],
}
## room -> colour of its moulding (the wood rooms only)
const MOULD := {0: WOOD, 1: Color(0.2, 0.11, 0.06), 7: Color(0.07, 0.09, 0.17), 5: Color(0.15, 0.08, 0.09), 6: Color(0.1, 0.05, 0.14)}


static func dress(room: Node3D, index: int) -> void:
	if room.has_meta("dressed") or not DRESS.has(index):
		return
	room.set_meta("dressed", true)
	var build := room.get_node_or_null("Build")
	if build == null:
		return
	var holder := Node3D.new()
	holder.name = "Dressing"
	room.add_child(holder)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = MOULD.get(index, WOOD)
	wood.roughness = 0.5
	wood.metallic_specular = 0.6
	var centre := _bounds(build).get_center()
	for wall: Node3D in build.get_children():
		if not String(wall.name).begins_with("Wall") or wall.is_in_group("cutaway"):
			continue
		var b := _bounds(wall)
		if b.size.y < 3.0:
			continue
		var along_x := b.size.x > b.size.z       # a wall that runs along X is thin in Z
		var thin := minf(b.size.x, b.size.z)
		var side := signf((centre.z - b.get_center().z) if along_x else (centre.x - b.get_center().x))
		_strip(holder, wood, b, along_x, side, thin, 0.0 + SKIRT.x * 0.5, SKIRT)
		_strip(holder, wood, b, along_x, side, thin, b.end.y - 0.3, CROWN)
	for spot: Array in DRESS[index]:
		var l := OmniLight3D.new()
		l.set_script(FLICKER)
		l.base = spot[1]
		l.light_color = spot[2] if spot.size() > 2 else Color(1.0, 0.72, 0.42)
		l.omni_range = 7.0
		l.shadow_enabled = false
		holder.add_child(l)
		l.global_position = spot[0]


## One moulding strip against the inner face of a wall piece.
static func _strip(holder: Node3D, mat: Material, b: AABB, along_x: bool, side: float, thin: float,
		y: float, size: Vector2) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	var length := b.size.x if along_x else b.size.z
	box.size = Vector3(length, size.x, size.y) if along_x else Vector3(size.y, size.x, length)
	box.material = mat
	m.mesh = box
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(m)
	var c := b.get_center()
	var inset := thin * 0.5 + size.y * 0.5
	m.global_position = Vector3(c.x, y, c.z + side * inset) if along_x else Vector3(c.x + side * inset, y, c.z)


static func _bounds(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	if first or out.size == Vector3.ZERO:   # a wall with no mesh of its own (its brick comes from elsewhere): use its collision box
		for cs: CollisionShape3D in node.find_children("*", "CollisionShape3D", true, false):
			if cs.shape is BoxShape3D:
				var s: Vector3 = cs.shape.size
				var b := cs.global_transform * AABB(-s * 0.5, s)
				out = b if out.size == Vector3.ZERO else out.merge(b)
	return out
