extends "res://tests/touch_robot.gd"
## One person on one phone solves every room's puzzle and beats the King, with nothing but finger events: one
## character at a time, the other one waiting where they were left. The walks between the puzzles are skipped (put).
##   <godot console exe> --headless --path . --fixed-fps 60 --script res://tests/test_solo.gd
##   one room only:  ... -- 5


func _initialize() -> void:
	await open_game()
	var args := OS.get_cmdline_user_args()
	for i in 9:
		if args.size() > 0 and args[0] != str(i + 1):
			continue
		print("== ROOM %d" % (i + 1))
		main.start_game(i)
		await frames(40)
		await call("_room_%d" % (i + 1))
	done()


func _room_1() -> void:
	var r: Node3D = main.room
	await be("Lira")
	await tap(ACTION)
	check("1: her spirit leaves the cage", await walk(Vector3(4.5, 0, 4.5), 3.0))
	await tap(ACTION)
	check("1: her body leaps after it", who("Lira").global_position.x > 3.5 and not who("Lira").frozen)
	check("1: no buttons that do nothing while her body takes shape", touch._buttons.keys().filter(func(b): return b not in [SWAP, touch.HINT, JOY_BUTTON_START]).is_empty())
	await formed()
	await tap(ACTION)
	check("1: her spirit passes the barred vent", await walk(Vector3(7.4, 0, 4.5), 4.0))
	await tap(ACTION)
	check("1: she stands in the corridor", who("Lira").global_position.x > 6.5)
	await formed()
	await walk(Vector3(6.9, 0, 2.4), 4.0)
	await tap(USE)
	check("1: she pulls the lever", r.get_node("Lever").pulled)
	await be("Kaya")
	await put("Kaya", Vector3(4.5, 0.1, -4.8))
	await walk(Vector3(4.5, 0, 4.0), 6.0)
	check("1: Kaya pushes the wardrobe onto its stone", r.get_node("WardrobePlate").pressed)
	await frames(60)
	check("1: the door opens", r.get_node("Door").is_open)
	await _take_page(Vector3(-8, 0.1, 1.8))
	await _leave(Vector3(10, 0.1, 4))


func _room_2() -> void:
	var r: Node3D = main.room
	await be("Kaya")
	await put("Kaya", Vector3(-3, 0.1, 1.4))
	await put("Lira", Vector3(-3, 0.1, 3.2))
	await tap(USE)
	check("2: Kaya lifts Lira, who waits", who("Kaya").held == who("Lira"))
	stick(Vector3.FORWARD)   # toward the balcony
	await idle(4)
	await tap(ACTION)
	stick(Vector3.ZERO)
	check("2: thrown, the player goes with her", who("Kaya").waiting and not who("Lira").waiting)
	await frames(90)
	check("2: she lands on the balcony", who("Lira").global_position.y > 6.5)
	await tap(ACTION)
	check("2: her spirit sees the runes", r.get_node("BookRune").visible and r.get_node("TileRuneB").visible)
	await tap(BACK)
	await formed()
	await walk(Vector3(-3, 0, -6.5), 5.0)
	await tap(USE)
	check("2: she pulls the book with the rune", r.get_node("Book2").pulled)
	await be("Kaya")
	for tile in ["FloorTileB", "FloorTileE"]:
		var at: Vector3 = r.get_node(tile).global_position
		await put("Kaya", Vector3(2.6, 0.1, 2.2))
		await tap(USE)
		check("2: Kaya lifts a crate", who("Kaya").held != null and who("Kaya").held.is_in_group("liftable"))
		await put("Kaya", at + Vector3(3.1, 0.1, 0))
		await face(Vector3.LEFT)
		await tap(USE)
		await frames(30)
		check("2: and puts it down on %s" % tile, who("Kaya").held == null and r.get_node(tile).pressed)
	await put("Kaya", Vector3(3, 0.1, -1))
	await frames(40)
	check("2: the hidden door opens", r.get_node("HiddenDoor").is_open)
	await _take_page(Vector3(12, 0.1, -2.5))
	await _leave(Vector3(10, 0.1, 3))


func _room_3() -> void:
	var r: Node3D = main.room
	await be("Kaya")
	await put("Kaya", Vector3(-3, 0.1, 1.6))
	await tap(USE)
	check("3: Kaya lifts the crate off the first shaft", who("Kaya").held == r.get_node("ShaftCrateA"))
	await put("Kaya", Vector3(-6, 0.1, 5))
	await tap(USE)
	await put("Kaya", Vector3(1, 0.1, 2))
	await tap(BACK)
	await frames(60)
	check("3: and pounds the rubble off the second", not is_instance_valid(r.get_node_or_null("ShaftRubble")) or not r.get_node("Shaft1").blocked)
	await put("Kaya", Vector3(5, 0.1, 1.6))
	await tap(USE)
	await put("Kaya", Vector3(8, 0.1, 5))
	await tap(USE)
	await frames(10)
	check("3: all three shafts blow", not r.get_node("Shaft0").blocked and not r.get_node("Shaft1").blocked and not r.get_node("Shaft2").blocked)
	await be("Lira")
	await put("Lira", Vector3(5, 0.2, -1))
	press(JUMP, true)      # held: she glides up on the hot air
	await frames(240)
	var up: float = who("Lira").global_position.y
	check("3: holding jump, the hot air carries her up (%.1f m)" % up, up > 8.0)
	await walk(Vector3(10, 0, -1), 4.0)
	finger(5, Vector2.ZERO, false)
	await frames(60)
	check("3: she glides over to the window ledge (%s)" % who("Lira").global_position.snapped(Vector3.ONE * 0.1), who("Lira").global_position.y > 10.5)
	await put("Lira", Vector3(10, 11.3, -1))
	await frames(150)
	await be("Kaya")
	await put("Kaya", Vector3(-9.5, 0.2, 8))
	await walk(Vector3(-9.5, 0, -6), 8.0)
	check("3: she waits on the stone, Kaya climbs both flights (%.1f m)" % who("Kaya").global_position.y, who("Kaya").global_position.y > 7.0)
	await _take_page(Vector3(5, 8.1, -6.2))
	await _leave(Vector3(8.5, 8.1, -6))


func _room_4() -> void:
	var r: Node3D = main.room
	await be("Lira")
	await put("Lira", Vector3(-3, 0.1, 6.5))
	await tap(ACTION)
	var rune: Node3D = get_nodes_in_group("spirit_only")[0]
	check("4: her spirit sees the safe tiles", rune.visible)
	await be("Kaya")
	var t := Time.get_ticks_msec()
	await put("Kaya", Vector3(-1.5, 0.1, 5.8))
	var there := true
	for spot in [Vector3(-1.5, 0, 3), Vector3(-1.5, 0, 0), Vector3(-4.5, 0, 0), Vector3(-7.5, 0, 0), Vector3(-7.5, 0, -3), Vector3(-7.5, 0, -4.8)]:
		there = await walk(spot, 5.0) and there
		check("4: the runes still show at %s" % spot, rune.visible)
	check("4: Kaya walks the zigzag over the pit (%.1f s)" % ((Time.get_ticks_msec() - t) / 1000.0), there and not who("Kaya").dead)
	await put("Kaya", Vector3(8.5, 0.1, -4))
	await tap(BACK)
	await frames(60)
	check("4: he pounds the wall of pots", not is_instance_valid(r.get_node_or_null("CrackedPots")) or not r.get_node("CrackedPots").visible)
	r.get_node("Crate").global_position = Vector3(13, 0.1, 4.5)   # (pushing is room 1's test)
	await frames(60)
	check("4: the crate on the heavy plate opens the gate", r.get_node("GardenGate").is_open)
	await _take_page(Vector3(17.5, 0.1, 0))
	await frames(30)
	check("4: after page 4 two doors stand there", r.get_node_or_null("StoryDoors") != null)
	await _leave(Vector3(19, 0.1, 5.5))


func _room_5() -> void:
	var r: Node3D = main.room
	await be("Kaya")
	await put("Kaya", Vector3(-7.2, 0.1, -2))
	await tap(ACTION)
	await frames(60)
	check("5: Kaya holds the first gate up", r.get_node("Gate1").is_open and who("Kaya").bracing != null)
	await be("Lira")
	check("5: he keeps holding it while Lira is played", who("Kaya").bracing != null and who("Kaya").waiting)
	await put("Lira", Vector3(-6.5, 0.1, 0.5))
	check("5: she runs under it", await walk(Vector3(-3, 0, 0.5), 4.0, true))
	await walk(Vector3(-3, 0, -2.9), 4.0)
	await tap(USE)
	check("5: her lever unlocks it", r.get_node("Gate1").locked)
	await be("Kaya")
	await tap(ACTION)
	await frames(40)
	check("5: he lets go and it stays open", who("Kaya").bracing == null and r.get_node("Gate1").is_open)
	check("5: he walks through", await walk(Vector3(1.0, 0, -2), 8.0))
	await tap(ACTION)
	await frames(60)
	check("5: he holds the second gate", who("Kaya").bracing == r.get_node("Gate2") and r.get_node("Gate2").is_open)
	await be("Lira")
	await put("Lira", Vector3(1.4, 0.1, 0.5))
	check("5: she runs under the second", await walk(Vector3(5.5, 0, 0.5), 4.0, true))
	await walk(Vector3(7.5, 0, -2.6), 4.0)
	await tap(ACTION)
	check("5: her spirit passes the bars of the side room", await walk(Vector3(7.5, 0, -7.5), 4.0))
	await tap(ACTION)
	check("5: she stands in the side room", who("Lira").global_position.z < -5.0)
	await formed()
	await walk(Vector3(7.5, 0, -8.9), 3.0)
	await _flap_to(3.0)
	await tap(USE)
	check("5: jumping and flapping she pulls the high lever", r.get_node("Lever").pulled)
	await frames(60)
	await be("Kaya")
	await tap(ACTION)
	await frames(40)
	check("5: the second gate stays open for Kaya", who("Kaya").bracing == null and r.get_node("Gate2").is_open)
	await _take_page(Vector3(10.6, 0.1, 0))
	await _leave(Vector3(12, 0.1, 1.5))


func _room_6() -> void:
	var r: Node3D = main.room
	await be("Lira")
	await put("Kaya", Vector3(-3.4, 0.1, -0.8))
	await put("Lira", Vector3(-3.4, 0.1, 1.2))
	await tap(TOGETHER)
	check("6: Lira climbs onto Kaya's shoulder", who("Lira").carrier == who("Kaya"))
	await be("Kaya")
	await walk(Vector3(-1.6, 0, -0.8), 4.0)
	check("6: Kaya carries her to the high lever", who("Lira").carrier == who("Kaya"))
	await be("Lira")
	await tap(USE)
	await frames(60)
	check("6: from his shoulder she pulls it", r.get_node("Bookcase").is_open)
	await tap(JUMP)
	await frames(40)
	check("6: and hops down", who("Lira").carrier == null)
	await put("Lira", Vector3(9, 0.1, -5.6))   # (the pit and the bars: rooms 4 and 5)
	await tap(USE)
	await frames(60)
	check("6: the desk's lever opens Kaya's door", r.get_node("Door").is_open)
	await be("Kaya")
	await put("Kaya", Vector3(11.5, 0.1, -3.5))
	await tap(BACK)
	await frames(60)
	check("6: Kaya pounds the iron box open", r.get_node("Page").visible)
	await _take_page(Vector3(13, 0.1, -3.4))
	await _leave(Vector3(15, 0.1, 4))


func _room_7() -> void:
	var r: Node3D = main.room
	var demon: Node3D = r.get_node("Demon")
	for i in 400:
		await physics_frame
		if touch._buttons.has(ATTACK):
			break
	await be("Kaya")
	for c in ["CrystalFloor", "CrystalGiant"]:
		await put("Kaya", r.get_node(c).global_position + Vector3(0, 0.1, 2.8))
		await tap(BACK)
		await frames(70)
		check("7: Kaya pounds %s" % c, r.get_node(c).broken)
	# the perch: Kaya throws her, the player goes with her and flies her to the crystal
	var perch: Node3D = r.get_node("CrystalPerch")
	await put("Kaya", Vector3(25.5, 0.1, -2))
	await put("Lira", Vector3(25.5, 0.1, 0))
	await tap(USE)
	stick(Vector3.RIGHT)
	await idle(4)
	await tap(ACTION)
	stick(Vector3.ZERO)
	check("7: the player goes with Lira when Kaya throws her", not who("Lira").waiting)
	await frames(90)
	await tap(USE)
	check("7: thrown by Kaya she breaks the crystal on the perch", perch.broken)
	await be("Lira")
	await put("Lira", Vector3(21, 0.1, -5.4))
	await _flap_to(2.6)
	await tap(USE)
	check("7: flapping she breaks the pedestal's", r.get_node("CrystalPedestal").broken)
	await frames(60)
	await put("Lira", Vector3(0.5, 0.1, 0))
	await tap(ACTION)
	await walk(Vector3(-3.4, 0, 0), 4.0)
	await tap(ACTION)
	await formed()
	await tap(USE)
	check("7: her spirit takes her behind the bars to the next", r.get_node("CrystalBars").broken)
	await put("Lira", Vector3(8, 0.2, 1))
	press(JUMP, true)
	var top := 0.0
	for i in 600:   # up with the hot air until it carries her no higher
		await physics_frame
		if i > 60 and who("Lira").global_position.y < top + 0.002:
			break
		top = maxf(top, who("Lira").global_position.y)
	finger(5, Vector2.ZERO, false)
	await idle(2)
	var high: Vector3 = r.get_node("CrystalHigh").global_position
	await tap(JUMP)   # two wing beats, then she glides over
	await tap(JUMP)
	press(JUMP, true)
	for i in 150:
		var d: Vector3 = high - who("Lira").global_position
		d.y = 0.0
		if d.length() < 1.3:
			break
		stick(d)
		await physics_frame
	stick(Vector3.ZERO)
	finger(5, Vector2.ZERO, false)
	await frames(20)
	print("      the hot air carries her %.1f m up, she gets to %s" % [top, who("Lira").global_position.snapped(Vector3.ONE * 0.1)])
	await tap(USE)
	check("7: the hot air carries her to the high one", r.get_node("CrystalHigh").broken)
	await frames(20)
	check("7: six crystals: the shield falls", demon.phase == demon.Phase.FURY)
	await put("Lira", Vector3(12, 0.1, -4))
	await _fight(demon)
	check("7: alone she brings the King to his knees", demon.phase == demon.Phase.TOGETHER)
	await frames(60)
	var heart: Vector3 = demon.heart_point()
	await put("Kaya", Vector3(heart.x, 0.1, heart.z + 9.0))
	await put("Lira", Vector3(heart.x + 1.8, 0.1, heart.z + 9.0))
	await tap(TOGETHER)
	check("7: she climbs onto Kaya's shoulder", who("Lira").carrier == who("Kaya"))
	await be("Kaya")
	await walk(Vector3(heart.x, 0, heart.z + 4.5), 5.0)
	await tap(TOGETHER)
	check("7: the light comet: the King falls", demon.phase == demon.Phase.DONE)


## Lira against the King: locked on, light whenever it is ready, out of his circles on foot.
func _fight(demon: Node) -> void:
	await tap(JOY_BUTTON_RIGHT_STICK)
	var i := 0
	while demon.phase == demon.Phase.FURY and i < 60 * 240:
		await physics_frame
		i += 1
		var lira := who("Lira")
		if lira.dead:
			stick(Vector3.ZERO)
			continue
		var at := lira.global_position
		var away := Vector3.ZERO
		for d: Array in _danger(demon):   # [centre, radius]
			var v := Vector3(at.x - d[0].x, 0, at.z - d[0].z)
			if v.length() < d[1]:
				away += (v.normalized() if v.length() > 0.05 else Vector3.RIGHT) * (d[1] - v.length())
		var from: Vector3 = at - demon.global_position
		from.y = 0.0
		var dir := away * 3.0
		if away.length() < 0.1 and absf(from.length() - 11.0) > 1.0:
			dir = from * signf(11.0 - from.length())
		for edge: Array in [[at.x < 0.5, Vector3.RIGHT], [at.x > 28.0, Vector3.LEFT], [at.z < -26.0, Vector3.BACK], [at.z > 2.0, Vector3.FORWARD]]:
			if edge[0]:
				dir += edge[1] * 4.0
		stick(dir, away.length() > 0.1)
		if i % 40 == 0 and touch._buttons.has(ATTACK):
			finger(5, touch._buttons[ATTACK].at, true)
		elif i % 40 == 8:
			finger(5, Vector2.ZERO, false)
	stick(Vector3.ZERO)
	finger(5, Vector2.ZERO, false)
	print("      the fight took %d s" % (i / 60))


func _danger(demon: Node) -> Array:
	var out := []
	for b: Vector3 in demon.breath_spots:
		out.append([b, 4.0])
	for pool: Node3D in demon.fire_pools():
		out.append([pool.global_position, 4.0])
	if demon._shadow.visible:
		for k in 6:
			out.append([demon.global_position.lerp(demon._shadow.global_position, k / 5.0), demon.BLADE_REACH + 1.1])
		out.append([demon._shadow.global_position, demon.ULT_RADIUS + 1.2])
	if demon.kick_spot != Vector3.INF:
		out.append([demon.kick_spot, demon.KICK_RADIUS + 1.2])
	return out


## Jumps and flaps until she is `height` above the floor.
func _flap_to(height: float) -> void:
	for i in 3:
		await tap(JUMP)
		for k in 14:
			await physics_frame
			if who("Lira").global_position.y >= height:
				return


func _take_page(at: Vector3) -> void:
	var name := "Kaya" if who("Lira").waiting else "Lira"
	await put(name, at)
	await tap(USE)
	check("the page is taken", main.room.get_node("Page").is_taken)
	await skip_story()
	check("its story can be skipped and the game runs on", main.cinematic == null and not paused)


## Both into the exit, one after the other, then one press.
func _leave(at: Vector3) -> void:
	var exit: Node3D = main.room.get_node("Exit")
	await be("Kaya")
	await put("Kaya", at + Vector3(-1.2, 0.1, 0))
	await be("Lira")
	await put("Lira", at + Vector3(1.2, 0.1, 0))
	await frames(10)
	await tap(TOGETHER)
	check("one press of Together leaves the room", exit.done)


## The observatory (room_08.tscn, played third).
func _room_8() -> void:
	var r: Node3D = main.room
	await be("Kaya")
	await put("Kaya", Vector3(-8, 0.1, -0.6))
	await tap(USE)
	check("8: Kaya turns the big mirror", not r.get_node("Mirror1").back)
	await put("Kaya", Vector3(-9, 0.1, -6.2))
	await tap(USE)
	await frames(20)
	check("8: he lifts the crate and the light passes", r.get_node("Mirror2").lit)
	await walk(Vector3(-11, 0, -1), 4.0)
	await tap(USE)
	await be("Lira")
	await put("Lira", Vector3(-5.2, 0.1, -8.4))
	await tap(USE)
	check("8: Lira's mirror sends it through the bars", r.get_node("Mirror3").lit)
	await put("Lira", Vector3(-1.2, 0.1, -9))
	await tap(ACTION)
	check("8: her spirit passes the bars", await walk(Vector3(1.8, 0, -9), 4.0))
	await tap(ACTION)
	await formed()
	check("8: she follows", who("Lira").global_position.x > 1.0)
	await walk(Vector3(5.2, 0, -8.4), 4.0)
	await tap(USE)
	await frames(60)
	check("8: the first moonstone opens Kaya's door", r.get_node("Door").is_open)
	await tap(USE)
	await be("Kaya")
	await put("Kaya", Vector3(-2.5, 0.1, 1))
	check("8: he walks through", await walk(Vector3(3.2, 0, 1), 5.0))
	await walk(Vector3(4.4, 0, -0.9), 4.0)
	await tap(USE)
	await frames(60)
	check("8: the second one opens the way out", r.get_node("ExitDoor").is_open)
	await _leave(Vector3(17.5, 0.1, -9))


## The clock tower (room_09.tscn, played before the ballroom).
func _room_9() -> void:
	var r: Node3D = main.room
	var lift: Node3D = r.get_node("Lift")
	await be("Kaya")
	await put("Kaya", Vector3(-7, 0.2, 0.5))
	check("9: Kaya steps onto the plate", await walk(Vector3(-7, 0, -3), 4.0))
	await be("Lira")
	await put("Lira", Vector3(2.6, 0.2, -1.5))
	await walk(Vector3(0.5, 0, -3.5), 4.0)
	await frames(270)
	check("9: the lift carries Lira up while he waits there", who("Lira").global_position.y > 6.3)
	check("9: she walks to the lever", await walk(Vector3(-1, 6.5, -9), 4.0))
	await tap(USE)
	check("9: it opens the store", r.get_node("Door").is_open)
	await be("Kaya")
	for at in [[Vector3(-12.2, 0.1, -0.6), -8.3], [Vector3(-12.2, 0.1, -4.2), -5.9]]:
		await put("Kaya", at[0])
		await face(Vector3.FORWARD)
		await tap(USE)
		check("9: he lifts a crate in the store", who("Kaya").held != null)
		await walk(Vector3(-12.2, 0, 1), 4.0)
		check("9: and carries it out", await walk(Vector3(at[1], 0, 1.3), 6.0))
		await walk(Vector3(at[1], 0, -0.2), 3.0)
		await tap(USE)
		await frames(40)
	check("9: both crates on the plate (%d)" % lift.counter, lift.counter >= 6)
	await put("Kaya", Vector3(-2.2, 0.1, 1.6))
	await walk(Vector3(0, 0, -2.6), 4.0)
	await frames(270)
	check("9: now the lift carries Kaya", who("Kaya").global_position.y > 6.3)
	await _leave(Vector3(11.4, 6.6, 0.6))
