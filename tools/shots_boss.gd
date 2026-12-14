extends SceneTree
## Pictures of the King's poses from the front.  -- <folder>   (not part of the game)
func _initialize() -> void:
	await process_frame
	root.get_node("Settings").persist = false
	root.get_node("Settings").split_screen = false
	var out := OS.get_cmdline_user_args()[0]
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.3).timeout
	main.start_game(6)
	await create_timer(6.0).timeout
	var demon: Node3D = main.room.get_node("Demon")
	demon._gen += 1
	main.room.get_node("Shield").visible = false
	var fill := OmniLight3D.new()
	fill.omni_range = 30
	fill.light_energy = 2.0
	root.add_child(fill)
	fill.global_position = demon.global_position + Vector3(3, 9, 11)
	for p in get_nodes_in_group("player"):
		p.visible = p.name == "Kaya"
	var kaya: Node3D = main.room.get_node("Kaya")
	kaya.global_position = demon.global_position + Vector3(5.5, 0.1, 3.0)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 55
	cam.global_position = demon.global_position + Vector3(1.0, 6.5, 13.0)
	cam.look_at(demon.global_position + Vector3(0, 5.3, 0))
	cam.current = true
	for c in main.get_children():
		if c is CanvasLayer:
			c.visible = false
	for n in ["_boss_bar", "_card"]:
		main.get(n).visible = false
	main.polish._layer.visible = false
	var m: Node3D = demon.get_node("Body/Model")
	for step in [["idle", 1.0], ["channel", 1.0], ["chase", 0.8], ["raise", 1.3], ["slam", 0.5], ["daze", 1.0], ["kneel", 1.2]]:
		if step[0] == "slam":
			m.slam(demon.global_position + Vector3(0, 0, 7))
		else:
			m.set_mode(step[0])
		await create_timer(step[1]).timeout
		print(step[0], " mode=", m.mode, " hands ", m.hand_r.position.snapped(Vector3.ONE * 0.1), " phase ", demon.phase)
		root.get_texture().get_image().save_jpg(out + "/%s.jpg" % step[0], 0.9)
	quit()
