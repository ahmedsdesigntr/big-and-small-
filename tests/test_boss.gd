extends SceneTree
## Headless check of the Demon fight in room 7, played through with the real moves:
## breath hits restart only the phase, crystals drop the shield, then he walks after the players and kicks
## whoever is close; Kaya's punches and Lira's light hurt him directly; the final strike together; the ending.
##   <godot console exe> --headless --path . --script res://tests/test_boss.gd

var _failed := 0
var main
var demon
var kaya
var lira


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main._boss_intro_seen = true   # no entrance clip here
	main.load_room(6)
	await _frames(20)
	var room = main.room
	_grab()
	_check("the fight starts in the shield phase", demon.phase == demon.Phase.SHIELD)

	# Hearts: his breath fire costs some, standing in it long enough costs them all; only the phase restarts.
	_check("in the fight Kaya and Lira have hearts", kaya.max_hp == demon.KAYA_HP and lira.max_hp == demon.LIRA_HP)
	var hurt := false
	for i in 900:
		await physics_frame
		if (kaya.hp < kaya.max_hp or lira.hp < lira.max_hp) and not kaya.dead and not lira.dead:
			hurt = true
			break
	_check("his breath fire costs hearts, it doesn't kill at once", hurt)
	_check("three gobs of breath at once", demon.breath_spots.size() == 3)
	_check("standing in the fire slows them", kaya.slowed_left > 0.0 or lira.slowed_left > 0.0)
	var died := false
	for i in 4000:
		await physics_frame
		if kaya.dead or lira.dead:
			died = true
			break
		for i2 in 2:   # stand still in the fire: no dodging
			var p = [kaya, lira][i2]
			if demon.breath_spots.size() > i2 and not p.dead:
				var b: Vector3 = demon.breath_spots[i2]
				p.global_position = Vector3(b.x, 0.2, b.z)
	_check("out of hearts: the player dies", died)
	for i in 300:
		await physics_frame
		if not kaya.dead and not lira.dead:
			break
	_check("after a hit only the phase restarts (same room, both standing)", main.room == room and not kaya.dead and not lira.dead)
	_check("the hearts fill up again", kaya.hp == kaya.max_hp and lira.hp == lira.max_hp)
	_check("still the shield phase", demon.phase == demon.Phase.SHIELD)

	for c in ["CrystalFloor", "CrystalGiant", "CrystalHigh", "CrystalBars", "CrystalPerch", "CrystalPedestal"]:
		room.get_node(c).smash()
	await _frames(5)
	_check("six broken crystals start the fury phase", demon.phase == demon.Phase.FURY)

	# Fury: he comes after them. He walks (stays in the ballroom), kicks whoever is close, and every hit hurts
	# him: Kaya's punches up close, Lira's light from afar.
	var walked := false
	for i in 400:
		await physics_frame
		if demon.chasing != null:
			var from: Vector3 = demon.global_position
			var target: Node3D = demon.chasing
			var gap := _flat(target.global_position, from)
			await _frames(60)
			walked = _flat(demon.global_position, from) > 1.5 and _flat(target.global_position, demon.global_position) < gap
			break
	_check("he walks after a player", walked)

	var kicked := false
	for i in 900:   # Kaya stays right in front of him (Lira far away): he kicks
		await physics_frame
		lira.global_position = _far_spot()
		if demon.kick_spot != Vector3.INF:
			kicked = true
			break
		kaya.global_position = demon.global_position + Vector3(0, 0.2, 3.5)
		kaya.velocity = Vector3.ZERO
	_check("someone close: he kicks, a red circle warns first", kicked)
	for i in 120:
		await physics_frame
		if demon.kick_spot == Vector3.INF:
			break
	await _frames(3)
	_check("the kick hurts Kaya, who stayed in the circle", kaya.hp < kaya.max_hp)

	var hp_before: int = demon.hp
	kaya._attack_wait = 0.0
	kaya._on_button("attack")
	for i in 50:
		await physics_frame
		kaya.global_position = demon.global_position + Vector3(0, 0.2, 3.5)
		kaya.velocity = Vector3.ZERO
	_check("Kaya's punch hurts him right away, no sword", demon.hp < hp_before)
	hp_before = demon.hp
	kaya.global_position = _far_spot()   # out of her light's way
	lira.global_position = _toward_room(demon.global_position, 12.0)
	await _frames(2)
	lira.lock_on = true
	lira._attack_wait = 0.0
	lira._on_button("attack")
	await _frames(45)
	_check("Lira's light hurts him from afar", demon.hp < hp_before)

	# The rest of the fight the way players do it: dodge his circles and fire, Kaya punches, Lira shoots.
	var inside := true
	for i in 12000:
		if demon.phase != demon.Phase.FURY:
			break
		await physics_frame
		var at: Vector3 = demon.global_position
		if at.x < demon.ROAM_MIN.x - 0.01 or at.x > demon.ROAM_MAX.x + 0.01 or at.z < demon.ROAM_MIN.y - 0.01 or at.z > demon.ROAM_MAX.y + 0.01:
			inside = false
		_fight_frame(i)
	_check("he never walks out of the ballroom", inside)
	_check("punches and light bring him to his knees", demon.phase == demon.Phase.TOGETHER)

	await _frames(40)
	_check("his heart broken: he kneels, his heart open", demon._heart.visible)
	var heart: Vector3 = demon.heart_point()
	var close := Vector3(heart.x, 0.2, heart.z + 5.0)
	kaya.global_position = Vector3(heart.x, 0.2, heart.z) + (Vector3(14, 0, -14) - Vector3(heart.x, 0, heart.z)).normalized() * 9.0
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(1)
	_check("too far from the heart: not yet", not demon.strike_ready(kaya))
	kaya.global_position = close
	lira.global_position = close + Vector3(-8.0 if heart.x > 14.0 else 8.0, 0, 0)
	await _frames(1)
	_check("Lira not beside him: not yet", not demon.strike_ready(kaya))
	lira.global_position = close + Vector3(1.5, 0, 0)
	await _frames(5)
	lira._on_button("gesture")
	await _frames(40)
	_check("one Triangle alone isn't the final strike", demon.phase == demon.Phase.TOGETHER)
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("both press Triangle: the light comet", demon.phase == demon.Phase.DONE)
	for i in 40:
		await physics_frame
	_check("Lira hops into Kaya's raised hand", lira.global_position.y > kaya.global_position.y + 3.5 and lira.carrier == null)
	var thrown := false
	var shattered := false
	for i in 700:
		await physics_frame
		thrown = thrown or not lira.visible
		shattered = shattered or (not demon._heart.visible and thrown)
		if main._ending:
			break
	_check("he throws her into the heart (she vanishes into the light)", thrown)
	_check("he shatters, the heart is gone", shattered and demon.collision_layer == 0)
	_check("his crown falls", demon.get_parent().has_node("Crown"))
	_check("Lira comes back out of the light onto Kaya's shoulder", lira.visible and lira.carrier == kaya)
	for i in 700:
		await physics_frame
		if main._ending:
			break
	_check("the ending plays", main._ending)
	for i in 900:
		await physics_frame
		main._skip_line = true
		if not main._ending:
			break
	_check("after the ending: back to the main menu", main.room == null and main.menu.visible and main.menu.screen == "main")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## One frame of the fight: both step out of danger; Kaya stays right beside him and punches, Lira keeps
## 12 m away and shoots her light (locked on).
func _fight_frame(i: int) -> void:
	var danger := _danger()
	var at: Vector3 = demon.global_position
	var kaya_ok := _flat(kaya.global_position, at) <= 4.3 and _clear(Vector2(kaya.global_position.x, kaya.global_position.z), danger)
	if not kaya_ok:
		var spot := _spot_around(at, 3.6, danger)
		if spot == Vector3.INF:
			spot = _spot_around(at, 9.0, danger)
		if spot != Vector3.INF:
			kaya.global_position = spot
			kaya.velocity = Vector3.ZERO
	var lira_ok := _flat(lira.global_position, at) > 7.0 and _clear(Vector2(lira.global_position.x, lira.global_position.z), danger)
	if not lira_ok:
		var spot := _spot_around(at, 12.0, danger)
		if spot != Vector3.INF:
			lira.global_position = spot
			lira.velocity = Vector3.ZERO
	lira.lock_on = true
	if i % 30 == 0:
		lira._on_button("attack")
	if i % 60 == 0:
		kaya._on_button("attack")


## Where he will hit next: the breath's rings and pools, the sword's circle and the line of its blade, the kick.
func _danger() -> Array:
	var danger: Array = []
	for b in demon.breath_spots:
		danger.append([Vector2(b.x, b.z), 2.4 + 1.5])
	for pool in demon.fire_pools():
		danger.append([Vector2(pool.global_position.x, pool.global_position.z), 2.4 + 1.5])
	if demon._shadow.visible:
		var s: Vector3 = demon._shadow.global_position
		danger.append([Vector2(s.x, s.z), demon.ULT_RADIUS + 1.5])
		var from := Vector2(demon.global_position.x, demon.global_position.z)
		for k in 6:
			danger.append([from.lerp(Vector2(s.x, s.z), k / 5.0), demon.BLADE_REACH + 1.0])
	if demon.kick_spot != Vector3.INF:
		danger.append([Vector2(demon.kick_spot.x, demon.kick_spot.z), demon.KICK_RADIUS + 1.2])
	return danger


## A clear spot `radius` from `center`, inside the ballroom (x -6..34, z -30..4), or INF.
func _spot_around(center: Vector3, radius: float, danger: Array) -> Vector3:
	for k in 16:
		var a := TAU * k / 16.0
		var p := Vector3(center.x + sin(a) * radius, 0.2, center.z + cos(a) * radius)
		if p.x > -4.5 and p.x < 32.5 and p.z > -28.5 and p.z < 2.5 and _clear(Vector2(p.x, p.z), danger):
			return p
	return Vector3.INF


## A spot `dist` from `from` toward the front of the ballroom.
func _toward_room(from: Vector3, dist: float) -> Vector3:
	var p: Vector3 = from + (Vector3(14, 0, 2) - Vector3(from.x, 0, from.z)).normalized() * dist
	return Vector3(clampf(p.x, -4.0, 32.0), 0.2, clampf(p.z, -28.0, 2.0))


## The front corner of the ballroom farthest from him.
func _far_spot() -> Vector3:
	return Vector3(-3.0 if demon.global_position.x > 14.0 else 31.0, 0.2, 2.0)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _grab() -> void:
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")


func _clear(at: Vector2, danger: Array) -> bool:
	for d in danger:
		if at.distance_to(d[0]) < d[1]:
			return false
	return true


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
