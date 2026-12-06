extends SceneTree
## Headless check of all 7 rooms through the real game scene. From the project folder:
##   <godot console exe> --headless --path . --script res://tests/test_rooms.gd
## Brace, shoulder ride, the exit gesture, pause and restart use the real buttons. Throws,
## ground pounds and glides are covered by test_abilities.gd, so here they are stood in for
## (teleporting Lira, calling smash()).

var _failed := 0
var main


func _initialize() -> void:
	await process_frame
	_default_settings(root.get_node("Settings"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._boss_intro_seen = true   # no entrance clip here (test_polish checks it)
	await _frames(5)
	for i in 7:
		main.load_room(i)
		await _frames(20)
		_check("room %d: cameras, players, exit" % (i + 1),
				main.room.has_node("RoomCamera") and main.room.has_node("Kaya") and main.room.has_node("Lira"))
		await call("_room_%d" % (i + 1), main.room)
	main.toggle_pause()
	_check("Options pauses the game", paused)
	main.toggle_pause()
	_check("Options again resumes", not paused)
	var old_room = main.room
	main.restart_room()
	await _frames(5)
	_check("Touchpad restarts the room", main.room != old_room and is_instance_valid(main.room))
	main.set_split_screen(true)
	await _frames(5)
	_check("split screen makes two player cameras", main.find_child("KayaCamera", true, false) != null and main.find_child("LiraCamera", true, false) != null)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _room_1(r: Node3D) -> void:
	var guide: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var lira_near = r.get_node("Lira")
	var keep: Vector3 = lira_near.global_position
	lira_near.global_position = r.get_node("Lever").global_position + Vector3(0.3, 0.1, 0.6)
	await _frames(5)
	var prompt = guide._prompts[lira_near]
	_check("1: the guide shows Lira 'Pull' at the lever, on her screen only", prompt.visible and prompt._label.text.ends_with(String(root.get_node("Settings").t("g_pull"))) 			and prompt.player == lira_near and prompt.get_viewport() == prompt.camera.get_viewport())
	_check("1: a gold target ring waits on the wardrobe's stone", guide._markers.size() == 1 and guide._markers.values()[0].visible)
	lira_near.global_position = Vector3(0, 0.4, 6.0)
	await _frames(2)
	var front = lira_near.move_and_collide(Vector3(0, 0, 6), true)
	_check("1: the front of the bigger room is open up to its wall (no hidden barrier)", front != null and front.get_position().z > 10.5)
	lira_near.global_position = keep
	await _frames(3)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	var wardrobe: Node3D = r.get_node("Wardrobe")
	var door = r.get_node("Door")
	_check("1: cage holds Lira", lira.move_and_collide(Vector3(0, 0, 2), true) != null)
	lira.send_spirit()
	lira.spirit.global_position = Vector3(5.2, 0.3, 4.5)
	_check("1: spirit passes the barred vent", lira.spirit.move_and_collide(Vector3(2, 0, 0), true) == null)
	lira.spirit.global_position = Vector3(7.5, 0.3, 4.5)
	_check("1: Lira's body follows through the vent", lira.jump_to_spirit())
	lira.global_position = Vector3(7.0, 0.1, 2.6)
	await _frames(3)
	lira._on_button("use")
	await _frames(20)
	_check("1: the lever alone isn't enough, a hint says so", not door.is_open and main.card_text() != "")
	kaya.global_position = Vector3(4.5, 0.1, -4.8)
	kaya.view_yaw = 0.0
	await _frames(5)
	await _hold(KEY_S, 200)
	_check("1: Kaya pushes the wardrobe along the wall onto the heavy plate", wardrobe.global_position.z > 3.3 and r.get_node("WardrobePlate").pressed)
	await _frames(60)
	_check("1: lever + wardrobe on the plate open the door", door.is_open)
	await _finish(r, Vector3(-8, 0.1, 1.8), Vector3(10, 0.1, 4))


func _room_2(r: Node3D) -> void:
	var guide2: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var lira2 = r.get_node("Lira")
	var start2: Vector3 = lira2.global_position
	lira2.global_position = Vector3(-3, 7.2, -6.3)   # on the balcony by the books
	await _frames(5)
	var t := root.get_node("Settings")
	_check("2: at the books Lira is told to use her spirit's sight first", guide2._prompts[lira2]._label.text.ends_with(String(t.t("g_spirit_sight"))))
	lira2.spirit_changed.emit(true)
	lira2.spirit_changed.emit(false)
	await _frames(3)
	_check("2: after looking, 'pull the book with the rune'", guide2._prompts[lira2]._label.text.ends_with(String(t.t("g_pull_book"))))
	_check("2: a gold ring waited on the balcony until she got there", guide2._spots.size() == 1 and guide2._spots[0][2])
	lira2.global_position = start2
	await _frames(3)
	var lira = r.get_node("Lira")
	var kaya_start: Vector3 = r.get_node("Kaya").global_position
	_check("2: Lira starts on Kaya's side of the partition, away from him", lira.global_position.x < 6.0 			and Vector2(lira.global_position.x - kaya_start.x, lira.global_position.z - kaya_start.z).length() > 4.0)
	var kaya = r.get_node("Kaya")
	var door = r.get_node("HiddenDoor")
	_check("2: the right book and the right floor tiles have hidden runes",
			not r.get_node("BookRune").visible and not r.get_node("TileRuneB").visible)
	lira.send_spirit()
	_check("2: spirit sight shows the runes on tiles B and E", r.get_node("TileRuneB").visible and r.get_node("TileRuneE").visible)
	lira.recall_spirit()
	lira.global_position = Vector3(-5.5, 7.1, -6.4)   # stands in for Kaya's throw
	await _frames(3)
	lira._on_button("use")
	await _frames(40)
	_check("2: a wrong book opens nothing", not door.is_open)
	lira.global_position = Vector3(-3, 7.1, -6.4)
	await _frames(3)
	lira._on_button("use")
	await _frames(10)
	_check("2: the right book alone isn't enough, a hint says so", not door.is_open and main.card_text() != "")
	r.get_node("CrateA").global_position = Vector3(-4, 0.1, 0.3)   # stands in for Kaya carrying crates
	await _frames(30)
	_check("2: one crate on a rune tile isn't enough", not door.is_open)
	r.get_node("CrateB").global_position = Vector3(-1, 0.1, 3.3)
	await _frames(30)
	_check("2: book + crates on both rune tiles open the hidden door", door.is_open)
	kaya.global_position = Vector3(-7, 0.1, 0.3)
	await _frames(30)
	_check("2: weight on a wrong tile locks it again", not door.is_open)
	kaya.global_position = Vector3(3, 0.1, -1)
	await _frames(40)
	_check("2: step off the wrong tile and it opens", door.is_open)
	await _finish(r, Vector3(12, 0.1, -2.5), Vector3(10, 0.1, 3))


func _room_3(r: Node3D) -> void:
	var guide3: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var kaya3 = r.get_node("Kaya")
	var keep3: Vector3 = kaya3.global_position
	kaya3.global_position = Vector3(5, 0.1, 3.4)   # by the crate on the third shaft
	await _frames(5)
	_check("3: by a crate on a shaft Kaya is told to lift it off", guide3._prompts[kaya3]._label.text.ends_with(String(root.get_node("Settings").t("g_lift_off_shaft"))))
	_check("3: a ring on the window ledge for Lira; the landing's ring waits for the pressure stone", guide3._spots.size() == 2 and guide3._spots[0][0].visible and not guide3._spots[1][0].visible)
	kaya3.global_position = keep3
	await _frames(3)
	var shafts := [r.get_node("Shaft0"), r.get_node("Shaft1"), r.get_node("Shaft2")]
	_check("3: all three shafts start blocked", shafts.all(func(s): return s.blocked))
	r.get_node("ShaftCrateA").global_position = Vector3(-3, 0.1, 3)
	r.get_node("ShaftRubble").smash()   # stands in for the ground pound
	await _frames(5)
	_check("3: moving the crate and smashing the rubble opens two shafts", not shafts[0].blocked and not shafts[1].blocked)
	var lira = r.get_node("Lira")
	var stair := func() -> float:
		var h = r.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(Vector3(-9.5, 20, 1.5), Vector3(-9.5, -5, 1.5)))
		return h.position.y if not h.is_empty() else -99.0
	lira.global_position = Vector3(10, 11.3, -1)   # on the pressure stone up on the window ledge
	await _frames(5)
	_check("3: on the ledge Lira is told to stay on the stone", guide3._prompts[lira]._label.text.ends_with(String(root.get_node("Settings").t("g_stay_plate"))))
	await _frames(150)
	_check("3: Lira on the pressure stone lowers the bridge into the stair gap", absf(stair.call() - 3.6) < 0.6)
	lira.global_position = Vector3(10, 11.3, 2.5)   # steps off it (still on the ledge side)
	await _frames(150)
	_check("3: she steps off: the bridge rises again", stair.call() > 7.0 or stair.call() < 3.0)
	lira.global_position = Vector3(10, 11.3, -1)
	await _frames(150)
	var kaya = r.get_node("Kaya")
	kaya.global_position = Vector3(-9.5, 0.2, 8.0)   # on the floor in front of the stairs
	kaya.view_yaw = 0.0
	await _hold(KEY_W, 420)
	_check("3: Kaya walks from the floor up both flights to the landing (%.1f m)" % kaya.global_position.y, kaya.global_position.y > 7.0)
	await _finish(r, Vector3(5, 8.1, -6.5), Vector3(8.5, 8.1, -6))


func _room_4(r: Node3D) -> void:
	var guide4: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var lira4 = r.get_node("Lira")
	var kaya4 = r.get_node("Kaya")
	var keep_l: Vector3 = lira4.global_position
	var keep_k: Vector3 = kaya4.global_position
	lira4.global_position = Vector3(1.5, 0.2, 0)    # at the pit's edge
	kaya4.global_position = Vector3(-1.5, 0.3, 3)   # on the near rune tiles
	await _frames(5)
	var st := root.get_node("Settings")
	_check("4: at the pit Lira is told to look with her spirit's sight", guide4._prompts[lira4]._label.text.ends_with(String(st.t("g_spirit_tiles"))))
	_check("4: and Kaya to step only on tiles with runes", guide4._prompts[kaya4]._label.text.ends_with(String(st.t("g_safe_tiles"))))
	_check("4: a gold ring on the heavy plate", guide4._markers.size() == 1)
	lira4.global_position = keep_l
	kaya4.global_position = keep_k
	await _frames(3)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	lira.global_position = Vector3(4.5, 0.2, 0)
	await _frames(20)
	_check("4: Lira stands on a fragile tile", r.get_node("Tile41").visible and lira.global_position.y > -0.5)
	lira.global_position = Vector3(-3, 0.1, 6.5)
	for spot in [Vector3(-1.5, 0.3, 3), Vector3(-1.5, 0.3, 0), Vector3(-4.5, 0.3, 0), Vector3(-7.5, 0.3, 0), Vector3(-7.5, 0.3, -3)]:
		kaya.global_position = spot
		await _frames(8)
	_check("4: the long zigzag of rune tiles holds Kaya all the way", kaya.global_position.y > -0.5 and not kaya.dead)
	_check("4: the crate starts on the near side of the pit", r.get_node("Crate").global_position.z > 4.5)
	r.get_node("CrackedPots").smash()   # stands in for the ground pound
	lira.global_position = Vector3(13, 0.1, 4.5)
	await _frames(10)
	_check("4: Lira is too light for the heavy plate", not r.get_node("GardenGate").is_open)
	lira.global_position = Vector3(12, 0.1, -6)
	await _frames(10)
	r.get_node("Crate").global_position = Vector3(13, 0.1, 4.5)   # stands in for Kaya pushing it
	await _frames(60)
	_check("4: a crate on the heavy plate opens the garden gate", r.get_node("GardenGate").is_open)
	# Kaya's own body has to fit the way: through the open gate and along the garden strip past the graves
	var blocked := ""
	var route := [Vector3(12, 0.1, -1), Vector3(17, 0.1, 0), Vector3(18.4, 0.1, 0), Vector3(18.4, 0.1, 5.5)]
	kaya.global_position = route[0]
	await _frames(2)
	for i in range(1, route.size()):
		var hit = kaya.move_and_collide(route[i] - kaya.global_position, true)
		if hit:
			blocked = "%s -> %s: %s" % [kaya.global_position, route[i], hit.get_collider().name]
			break
		kaya.global_position = route[i]
	_check("4: Kaya walks through the open gate to the exit (%s)" % (blocked if blocked else "clear"), blocked == "")
	await _finish(r, Vector3(17.5, 0.1, 0), Vector3(19, 0.1, 5.5))
	kaya.global_position = Vector3(4.5, 0.3, 0)
	await _frames(10)
	_check("4: a fragile tile collapses under Kaya", not r.get_node("Tile41").visible)
	await _frames(40)
	_check("4: Kaya falls into the pit and dies", kaya.dead)
	for i in 240:
		await physics_frame
		if main.room != r:
			break
	_check("4: after the death animation the room starts over", main.room != r and is_instance_valid(main.room))


func _room_5(r: Node3D) -> void:
	var guide5: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var kaya5 = r.get_node("Kaya")
	var lira5 = r.get_node("Lira")
	var k5: Vector3 = kaya5.global_position
	var l5: Vector3 = lira5.global_position
	var gate1 = r.get_node("Gate1")
	kaya5.global_position = gate1.global_position + Vector3(2.4, 0.1, 0)
	lira5.global_position = gate1.global_position + Vector3(1.5, 0.1, 1.5)
	await _frames(5)
	var t5 := root.get_node("Settings")
	_check("5: at the gate Kaya is told to lift and hold it", guide5._prompts[kaya5]._label.text.ends_with(String(t5.t("g_hold_gate"))))
	kaya5._on_button("action")
	await _frames(60)   # he squats and grips first, then the gate rises (kaya.gd GATE_GRIP)
	_check("5: holding it, Kaya is told how to let go; Lira to go under", guide5._prompts[kaya5]._label.text.ends_with(String(t5.t("g_holding"))) 			and guide5._prompts[lira5]._label.text.ends_with(String(t5.t("g_under_gate"))))
	kaya5._on_button("action")
	lira5.send_spirit()
	await _frames(5)
	_check("5: with her spirit out Lira is told to jump to it or call it back", guide5._prompts[lira5]._label.text.ends_with(String(t5.t("g_spirit_out"))))
	lira5.recall_spirit(true)
	kaya5.global_position = k5
	lira5.global_position = l5
	await _frames(20)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	var g1 = r.get_node("Gate1")
	var g2 = r.get_node("Gate2")
	lira.global_position = Vector3(-6.5, 0.1, 0)
	lira.send_spirit()
	lira.spirit.global_position = Vector3(-6.5, 0.3, 0)
	_check("5: iron stops the spirit", lira.spirit.move_and_collide(Vector3(3, 0, 0), true) != null)
	lira.recall_spirit()
	kaya.global_position = Vector3(-7.2, 0.1, -2)
	await _frames(5)
	kaya._on_button("action")
	await _frames(40)
	_check("5: Circle at the gate: Kaya braces it and can't move", kaya.bracing == g1 and g1.is_open and kaya.frozen)
	_check("5: Lira runs under the braced gate", lira.move_and_collide(Vector3(3, 0, 0), true) == null)
	_check("5: Kaya is too tall to pass under it", kaya.move_and_collide(Vector3(4, 0, 0), true) != null)
	lira.global_position = Vector3(-3, 0.1, -2.9)
	await _frames(3)
	lira._on_button("use")
	lira.global_position = Vector3(-1, 0.1, 2.5)   # out of Kaya's way
	kaya._on_button("action")
	await _frames(40)
	_check("5: Lira's lever unlocks gate 1 for Kaya", not kaya.frozen and g1.locked and kaya.move_and_collide(Vector3(4, 0, 0), true) == null)
	kaya.global_position = Vector3(0.8, 0.1, -2)
	await _frames(5)
	kaya._on_button("action")
	await _frames(5)
	kaya._on_button("action")
	await _frames(40)
	_check("5: a released gate drops again", not g2.is_open)
	kaya._on_button("action")
	lira.global_position = Vector3(7.5, 0.1, -8.6)
	await _frames(10)
	lira._on_button("use")
	await _frames(40)
	_check("5: the side lever is too high to reach from the floor", not g2.locked)
	lira.global_position = Vector3(7.5, 3.4, -8.8)   # top of a jump + one wing flap
	await _frames(2)
	lira._on_button("use")
	kaya._on_button("action")
	await _frames(40)
	_check("5: the side-room lever unlocks gate 2", g2.is_open)
	await _finish(r, Vector3(11.5, 0.1, 0), Vector3(12, 0.1, 1.5))


func _room_6(r: Node3D) -> void:
	var guide6: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var kaya6 = r.get_node("Kaya")
	var lira6 = r.get_node("Lira")
	var k6: Vector3 = kaya6.global_position
	var l6: Vector3 = lira6.global_position
	var t6 := root.get_node("Settings")
	kaya6.global_position = Vector3(-3.0, 0.1, -0.8)
	lira6.global_position = Vector3(-3.0, 0.1, 1.2)
	await _frames(10)
	_check("6: next to Kaya, Lira is told to climb onto his shoulder", guide6._prompts[lira6]._label.text.ends_with(String(t6.t("g_climb_shoulder"))))
	_check("6: a gold ring under the high lever for Kaya", guide6._spots.size() == 1 and guide6._spots[0][0].visible)
	lira6._on_button("gesture")
	await _frames(10)
	kaya6.global_position = Vector3(-1.8, 0.1, -0.8)
	await _frames(10)
	_check("6: on his shoulder under the high lever: 'Pull'", lira6.carrier == kaya6 and guide6._prompts[lira6]._label.text.ends_with(String(t6.t("g_pull"))))
	lira6._on_button("gesture")
	await _frames(10)
	kaya6.global_position = k6
	lira6.global_position = l6
	await _frames(10)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	lira.global_position = Vector3(-0.5, 4.0, -0.8)   # as high as she gets alone (jump + 2 flaps)
	await _frames(1)
	lira._on_button("use")
	_check("6: the high lever is out of Lira's reach alone", not r.get_node("Bookcase").is_open)
	kaya.global_position = Vector3(-1.6, 0.1, -0.8)
	kaya.rotation.y = -PI / 2   # facing the wall
	lira.global_position = Vector3(-1.6, 0.1, 1.4)
	await _frames(20)
	lira._on_button("gesture")
	await _frames(5)
	_check("6: Triangle next to Kaya: Lira rides on his shoulder", lira.carrier == kaya and lira.global_position.y > 4.5)
	lira.send_spirit()
	await _frames(10)
	_check("6: her frozen body stays on his shoulder", lira.carrier == kaya and lira.global_position.y > 4.5)
	lira.recall_spirit()
	lira._on_button("use")
	await _frames(60)
	_check("6: from his shoulder she pulls the high lever", r.get_node("Bookcase").is_open)
	lira._on_button("gesture")
	await _frames(20)
	_check("6: Triangle again: she hops down", lira.carrier == null and lira.global_position.y < 1.0)
	_check("6: the page hides inside the iron box", not r.get_node("Page").visible)
	lira.global_position = Vector3(9, 0.1, -5.6)
	await _frames(3)
	lira._on_button("use")
	await _frames(60)
	_check("6: Lira's lever opens Kaya's door", r.get_node("Door").is_open)
	r.get_node("SealBox").smash()   # stands in for the ground pound
	await _frames(2)
	_check("6: smashing the box shows the page", r.get_node("Page").visible)
	await _finish(r, Vector3(13, 0.1, -3), Vector3(15, 0.1, 4))


func _room_7(r: Node3D) -> void:
	var shield: Node3D = r.get_node("Shield")
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	var guide7: Node = r.find_children("*", "", false, false).filter(func(n): return n.get_script() == load("res://scenes/parts/guide.gd")).front()
	var t7 := root.get_node("Settings")
	var k7: Vector3 = kaya.global_position
	var l7: Vector3 = lira.global_position
	kaya.global_position = r.get_node("CrystalGiant").global_position + Vector3(2.6, 0.2, 0)
	lira.global_position = r.get_node("CrystalHigh").global_position + Vector3(1.2, 0.2, 0)
	await _frames(5)
	_check("7: by the giant's crystal Kaya is told to break it", guide7._prompts[kaya]._label.text.ends_with(String(t7.t("g_break_giant"))))
	_check("7: on the high ledge by the fairy crystal Lira is told to break it", guide7._prompts[lira]._label.text.ends_with(String(t7.t("g_break_fairy"))))
	lira.global_position = kaya.global_position + Vector3(2, 0, 0)
	await _frames(5)
	_check("7: in the shield phase Lira isn't told to climb onto Kaya", not guide7._prompts[lira]._label.text.ends_with(String(t7.t("g_climb_shoulder"))) or not guide7._prompts[lira].visible)
	kaya.global_position = k7
	lira.global_position = l7
	await _frames(3)
	var giant = r.get_node("CrystalGiant")
	var fairy = r.get_node("CrystalHigh")
	_check("7: two giant's crystals and four fairy crystals", r.get_node("CrystalFloor").breaker == "kaya" and giant.breaker == "kaya" 			and fairy.breaker == "lira" and r.get_node("CrystalBars").breaker == "lira" 			and r.get_node("CrystalPerch").breaker == "lira" and r.get_node("CrystalPedestal").breaker == "lira")
	var lira_reach: float = lira.jump_height + lira.FLAPS * lira.FLAP_HEIGHT
	_check("7: the pedestal's crystal is in Lira's reach (jump + two flaps)", r.get_node("CrystalPedestal").global_position.y < lira_reach)
	_check("7: the perch is out of her own reach: Kaya throws her up", r.get_node("CrystalPerch").global_position.y > lira_reach + 1.0 			and r.get_node("CrystalPerch").global_position.y < 3.0 + kaya.THROW_UP * kaya.THROW_UP / 40.0 + lira_reach - lira.jump_height)
	lira.global_position = giant.global_position + Vector3(1.5, 0.2, 0)
	await _frames(3)
	lira._on_button("use")
	_check("7: Lira's Square glances off a giant's crystal", not giant.broken)
	lira.global_position = Vector3(10, 0.2, 0)
	kaya.global_position = giant.global_position + Vector3(2.6, 0.2, 0)
	await _frames(3)
	kaya._pound_now()
	_check("7: Kaya's ground pound breaks the giant's crystal", giant.broken)
	fairy.hit_by(kaya)
	_check("7: Kaya can't break a fairy crystal", not fairy.broken)
	fairy.hit_by(lira)
	_check("7: Lira breaks the fairy crystal", fairy.broken)
	r.get_node("CrystalFloor").smash()
	r.get_node("CrystalPerch").hit_by(lira)
	r.get_node("CrystalPedestal").hit_by(lira)
	_check("7: shield holds while a crystal is left", shield.visible)
	lira.global_position = Vector3(-3, 0.1, 0)   # in the bars alcove (Lira's spirit gets in there)
	await _frames(3)
	lira._on_button("use")
	_check("7: six broken crystals drop the shield", not shield.visible)


## Take the page, then put both players in the exit.
func _finish(r: Node3D, page_spot: Vector3, exit_spot: Vector3) -> void:
	var lira = r.get_node("Lira")
	var kaya = r.get_node("Kaya")
	lira.global_position = page_spot
	await _frames(3)
	lira._on_button("use")
	await _frames(2)
	while main.cinematic:   # pages 1-4 play their story cinematic and room scene (test_story.gd); end them here
		main.cinematic.end("weapons")
		await _frames(3)
	kaya.global_position = exit_spot + Vector3(-1.2, 0.1, 0)
	lira.global_position = exit_spot + Vector3(1.2, 0.1, 0)
	await _frames(10)
	var exit = r.get_node("Exit")
	kaya._on_button("gesture")
	await _frames(60)
	_check("%s: one gesture alone isn't enough" % r.name, not exit.done)
	kaya._on_button("gesture")
	lira._on_button("gesture")
	await _frames(2)
	_check("%s: page taken, both at the exit, Triangle together ends the room" % r.name, exit.done)


## Tests never touch the real settings file and always start from the defaults.
func _default_settings(settings: Node) -> void:
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = false   # fixed room camera: the keys walk in fixed directions


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _hold(key: Key, frames: int) -> void:
	_key(key, true)
	await _frames(frames)
	_key(key, false)
	await _frames(20)


func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
