extends RefCounted
## Makes a room cheaper for a phone without changing how it looks (polish.gd calls lighten() when it loads):
##   - walls, floors and wood are textured from three sides at once (triplanar), nine texture reads for every
##     pixel they cover. They never move, so the side each triangle faces is worked out once and they become
##     plain textured meshes, three reads
##   - the processor pays for every piece drawn, and the decor is hundreds of small ones: pieces that share a
##     material and stand close together become one mesh
## Made once per room and kept for its restarts. Left alone: what code or an animation moves, see-through
## pieces (drawn sorted by distance) and shader materials (they look at their own piece).

const CELL := 6.0                ## small pieces whose middles are in the same cube of this many metres...
const SMALL := 1500              ## ...and that have no more vertices than this, are joined

static var _rooms := {}          ## room index -> {pieces: their paths, meshes: [mesh, cast_shadow, layers]}
static var _plain := {}          ## triplanar material -> the same one with ordinary texture coordinates


static func lighten(room: Node3D, index: int) -> void:
	if room.has_meta("lightened"):
		return
	room.set_meta("lightened", true)
	if not _rooms.has(index):
		_rooms[index] = _plan(room)
	for path: NodePath in _rooms[index].pieces:
		(room.get_node(path) as MeshInstance3D).mesh = null
	var holder := Node3D.new()
	holder.name = "Lightened"
	room.add_child(holder)
	for m: Array in _rooms[index].meshes:
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		mi.cast_shadow = m[1]
		mi.layers = m[2]
		holder.add_child(mi)


static func _plan(room: Node3D) -> Dictionary:
	var moved := _animated(room)
	var to_room := room.global_transform.affine_inverse()
	var pieces: Array[NodePath] = []
	var groups := {}   # [material, where, cast_shadow, layers] -> SurfaceTool
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if not _still(mi, room, moved):
			continue
		var small := _vertices(mi.mesh) <= SMALL
		if not small and not range(mi.mesh.get_surface_count()).any(func(s: int) -> bool: return _triplanar(mi.get_active_material(s))):
			continue   # big and already plain: as good as it gets
		pieces.append(room.get_path_to(mi))
		var middle := (to_room * mi.global_transform * mi.get_aabb()).get_center()
		var where: Variant = Vector3i((middle / CELL).floor()) if small else mi.get_instance_id()
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s) as BaseMaterial3D
			var mesh := mi.mesh
			var surface := s
			if _triplanar(mat):
				mesh = _unwrapped(mi, s, mat)
				surface = 0
				mat = _plain_copy(mat)
			var key := [mat, where, mi.cast_shadow, mi.layers]
			if not groups.has(key):
				groups[key] = SurfaceTool.new()
			groups[key].append_from(mesh, surface, to_room * mi.global_transform)
	var meshes := []
	for key: Array in groups:
		groups[key].set_material(key[0])
		meshes.append([groups[key].commit(), key[2], key[3]])
	return {"pieces": pieces, "meshes": meshes}


## The nodes the room's animations move or hide.
static func _animated(room: Node3D) -> Dictionary:
	var out := {}
	for player: AnimationPlayer in room.find_children("*", "AnimationPlayer", true, false):
		var base := player.get_node_or_null(player.root_node)
		for anim_name in player.get_animation_list():
			var anim := player.get_animation(anim_name)
			for i in anim.get_track_count():
				if base:
					out[base.get_node_or_null(NodePath(anim.track_get_path(i).get_concatenated_names()))] = true
	return out


static func _still(mi: MeshInstance3D, room: Node, moved: Dictionary) -> bool:
	if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin or mi.material_overlay \
			or mi.transparency > 0.0 or mi.global_basis.determinant() <= 0.0:
		return false
	var n: Node = mi
	while n != room:
		if n.get_script() or moved.has(n) or String(n.name).begins_with("@") or (n is PhysicsBody3D and not n is StaticBody3D) \
				or n is AnimatableBody3D or n is Area3D or n.get_groups().any(func(g: StringName) -> bool: return not g.begins_with("_")):
			return false
		n = n.get_parent()
	for s in mi.mesh.get_surface_count():
		var mat := mi.get_active_material(s) as BaseMaterial3D
		if mat == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or mat.grow or mat.uv2_triplanar \
				or mat.billboard_mode != BaseMaterial3D.BILLBOARD_DISABLED \
				or (mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES):
			return false
	return true


static func _triplanar(mat: Material) -> bool:
	return mat is BaseMaterial3D and mat.uv1_triplanar


static func _vertices(mesh: Mesh) -> int:
	var out := 0
	for s in mesh.get_surface_count():
		out += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	return out


static func _plain_copy(mat: BaseMaterial3D) -> BaseMaterial3D:
	if not _plain.has(mat):
		var copy := mat.duplicate() as BaseMaterial3D
		copy.uv1_triplanar = false
		copy.uv1_scale = Vector3.ONE
		copy.uv1_offset = Vector3.ZERO
		_plain[mat] = copy
	return _plain[mat]


## This surface with the texture coordinates the triplanar shader would use on the side each triangle faces most
## (Godot's own projections: xy seen along z, xz along y, -zy along x, with y pointing down).
static func _unwrapped(mi: MeshInstance3D, surface: int, mat: BaseMaterial3D) -> ArrayMesh:
	var from := mi.mesh.surface_get_arrays(surface)
	var v: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
	var space := mi.global_transform if mat.uv1_world_triplanar else Transform3D.IDENTITY
	var turn := space.basis.inverse().transposed()   # how normals go into that space
	var made := {}   # old vertex * 3 + side -> new vertex (a vertex between two sides is there twice)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for t in range(0, index.size(), 3):
		var side := (turn * (n[index[t]] + n[index[t + 1]] + n[index[t + 2]])).abs().max_axis_index()
		for k in 3:
			var old := index[t + k]
			var id := old * 3 + side
			if not made.has(id):
				made[id] = vertices.size()
				vertices.append(v[old])
				normals.append(n[old])
				var p := (space * v[old]) * mat.uv1_scale + mat.uv1_offset
				uvs.append([Vector2(-p.z, -p.y), Vector2(p.x, p.z), Vector2(p.x, -p.y)][side])
				var along: Vector3 = (space.basis.inverse() * [Vector3.FORWARD, Vector3.RIGHT, Vector3.RIGHT][side]).normalized()
				var up: Vector3 = space.basis.inverse() * [Vector3.UP, Vector3.FORWARD, Vector3.UP][side]
				tangents.append_array([along.x, along.y, along.z, 1.0 if n[old].cross(along).dot(up) >= 0.0 else -1.0])
			indices.append(made[id])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
