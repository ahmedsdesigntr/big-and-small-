extends SceneTree
## What each room costs a phone, and what would make it cheaper. Not part of the game (tools/).
##   <godot exe> --path . --rendering-method mobile --resolution 1600x720 --script res://tools/cost_mobile.gd -- --touch

var main


func _initialize() -> void:
	await process_frame
	root.get_node("Settings").persist = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _seconds(0.5)
	for i in 9:
		main.start_game(i)
		await _seconds(3.0)
		for who in ["Kaya", "Lira"]:
			print("ROOM %d %s: %s" % [i + 1, who, _cost()])
			main.touch.swap()
			await _seconds(0.5)
		var lights: Array = main.room.find_children("*", "Light3D", true, false).filter(func(l): return l.visible)
		var shadows := lights.filter(func(l): return l.shadow_enabled)
		print("  lights %d, with shadows %d" % [lights.size(), shadows.size()])
		for l in shadows:
			l.shadow_enabled = false
		await _seconds(0.3)
		print("  no shadows: ", _cost())
		var sizes := {}
		for m: MeshInstance3D in main.room.find_children("*", "MeshInstance3D", true, false):
			if m.mesh and m.is_visible_in_tree():
				_add(sizes, m.mesh, 1, m)
		for m: MultiMeshInstance3D in main.room.find_children("*", "MultiMeshInstance3D", true, false):
			if m.multimesh and m.multimesh.mesh and m.is_visible_in_tree():
				_add(sizes, m.multimesh.mesh, m.multimesh.instance_count, m)
		var all := sizes.values()
		all.sort_custom(func(a, b): return a[0] * a[1] > b[0] * b[1])
		for a in all.slice(0, 6):
			print("    %7d k = %d x %d  %s" % [a[0] * a[1] / 1000, a[1], a[0], a[2]])
	quit()


func _add(sizes: Dictionary, mesh: Mesh, count: int, node: Node) -> void:
	if not sizes.has(mesh):
		var tris := 0
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			tris += (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else a[Mesh.ARRAY_VERTEX].size()) / 3
		sizes[mesh] = [tris, 0, "%s (%s)" % [main.room.get_path_to(node), mesh.resource_name]]
	sizes[mesh][1] += count


func _cost() -> String:
	return "%d k triangles, %d draws, %d MB video (textures %d, buffers %d)" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576]


func _seconds(s: float) -> void:
	await create_timer(s).timeout
