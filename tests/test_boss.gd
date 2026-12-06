extends SceneTree
## Headless check of the Demon fight in room 7, played through with the real moves:
## shockwave hits restart only the phase, crystals drop the shield, Kaya's pounds on a dazed Demon,
## Kaya holding the stuck sword (stepping out of the King's slaps) while Lira climbs it (Cross, Square to grip
## before every tug) and hits the heart; the final strike with his own sword; the ending.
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

	# Fury: dodge every breath pool and the sword's circle; when his sword sticks, Kaya holds it down (Circle) and Lira
	# climbs it (Cross, Square to grip before every tug) and hits his heart with her spark (L2) until he pulls it out.
	var shaken_checked := false
	for round in 10:
		if demon.phase != demon.Phase.FURY:
			break
		var ok := false
		for i in 900:
			await physics_frame
			_dodge()
			if demon.dazed and is_instance_valid(demon._sword):
				ok = true
				break
		if not ok:
			break
		var sword = demon._sword
		var side: Vector3 = demon._fwd.cross(Vector3.UP).normalized()
		var hold_at: Vector3 = sword.base + side * 2.6 + Vector3.UP * 0.2
		kaya.global_position = hold_at
		await _frames(3)
		kaya._on_button("action")
		lira.global_position = sword.base + (sword.top - sword.base) * 0.12 + Vector3.UP * 0.4
		await _frames(4)
		if round == 0:
			_check("Lira touches the blade: she grabs it", lira.carrier == sword)
		if not shaken_checked and lira.carrier == sword:
			for i in 200:   # a tug without gripping shakes her off
				await physics_frame
				if lira.carrier != sword:
					break
			_check("the King tugs while she doesn't grip: she is shaken off", lira.carrier == null)
			shaken_checked = true
			await _frames(80)
			if not is_instance_valid(sword) or not demon.dazed:
				continue
			lira.global_position = sword.base + (sword.top - sword.base) * 0.12 + Vector3.UP * 0.4
			await _frames(4)
		var climbed := await _climb(sword, hold_at)
		if round <= 1 and is_instance_valid(sword):
			_check("Lira climbs to the top, gripping before every tug", climbed)
		for i in 300:
			if not is_instance_valid(sword) or demon.phase != demon.Phase.FURY or not demon.dazed:
				break
			await _keep_up(sword, hold_at)
			if i % 36 == 0 and not sword.warning:
				lira._on_button("attack")
		_grip(false)
		await _frames(10)
		for p in [kaya, lira]:   # (flung when he ripped the sword out: land them safely)
			p.velocity = Vector3.ZERO
			p.launched = false
		kaya.global_position = demon._home + Vector3(-4, 0.2, 21)
		lira.global_position = demon._home + Vector3(4, 0.2, 21)
	_check("Kaya holds the sword, Lira climbs and hits the heart: he falls to his knees", demon.phase == demon.Phase.TOGETHER)

	await _frames(40)
	_check("his heart broken: he kneels, his sword on the floor", demon._heart.visible and is_instance_valid(demon.final_sword))
	var blade = demon.final_sword
	kaya.global_position = blade.base + Vector3(0, 0.2, 2.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	kaya._on_button("action")
	await _frames(5)
	_check("Kaya picks up the King's sword", blade.carried_by == kaya and not kaya.frozen)
	var heart: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 12.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	_check("too far from the heart: not yet", not demon.strike_ready(kaya))
	kaya.global_position = Vector3(heart.x, 0.2, heart.z + 5.0)
	lira.global_position = Vector3(heart.x + 8.0, 0.2, heart.z + 10.0)
	await _frames(5)
	_check("Lira not beside him: not yet", not demon.strike_ready(kaya))
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	lira._on_button("gesture")
	await _frames(40)
	_check("one Triangle alone isn't the final strike", demon.phase == demon.Phase.TOGETHER)
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("both press Triangle: the final strike", demon.phase == demon.Phase.DONE)
	var death: Node = null
	var said_no := false
	var said_power := false
	for i in 2400:   # the death scene (boss_death.gd, ~12 s), then the ending
		await physics_frame
		if death == null:
			death = get_first_node_in_group("boss_death")
		if is_instance_valid(death) and death._sub.visible:
			said_no = said_no or death._sub.text.contains("HAYIR")
			said_power = said_power or death._sub.text.contains("Bütün gücüm")
		if main._ending:
			break
	_check("the death scene played: \"HAYIR! … bu imkânsız!\", \"Bütün gücüm…\"", said_no and said_power)
	_check("the ending plays", main._ending)
	for i in 900:
		await physics_frame
		main._skip_line = true
		if not main._ending:
			break
	_check("after the ending: back to the main menu", main.room == null and main.menu.visible and main.menu.screen == "main")
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Lira climbs (Cross) up to the heart, gripping (Square held) while the blade warns of a tug.
func _climb(sword, hold_at: Vector3) -> bool:
	for i in 600:
		if not is_instance_valid(sword) or lira.carrier != sword:
			return false
		if sword.at_top(lira):
			return true
		await _keep_up(sword, hold_at)
		if i % 8 == 0 and not sword.warning:
			lira._on_button("jump")
	return false


## One frame of what players do while the sword is stuck: Lira grips when it warns; Kaya lets go and
## steps out of the slap's circle, then comes back and holds again.
func _keep_up(sword, hold_at: Vector3) -> void:
	_grip(sword.warning)
	if demon.slap_spot != Vector3.INF and kaya.bracing == sword:
		kaya._on_button("action")
		kaya.global_position = hold_at + (hold_at - sword.base).normalized() * 0.1 + demon._fwd * 3.5
	elif demon.slap_spot == Vector3.INF and kaya.bracing == null and is_instance_valid(sword):
		kaya.global_position = hold_at
		await physics_frame
		kaya._on_button("action")
	await physics_frame


var _gripping := false

## Lira's Square key (her keyboard's "use") held down or let go.
func _grip(on: bool) -> void:
	if on == _gripping:
		return
	_gripping = on
	var e := InputEventKey.new()
	e.physical_keycode = lira.KEYS[lira.device].use
	e.keycode = e.physical_keycode
	e.pressed = on
	Input.parse_input_event(e)


func _grab() -> void:
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")


## Step out of the breath's rings and the sword's circle before they land (what a player does with the stick).
func _dodge() -> void:
	var danger: Array = []
	for b in demon.breath_spots:
		danger.append([Vector2(b.x, b.z), 2.4 + 1.5])
	for pool in demon.fire_pools():
		danger.append([Vector2(pool.global_position.x, pool.global_position.z), 2.4 + 1.5])
	if demon._shadow.visible:
		var s: Vector3 = demon._shadow.global_position
		danger.append([Vector2(s.x, s.z), demon.ULT_RADIUS + 1.5])
	for p in [kaya, lira]:
		if _clear(Vector2(p.global_position.x, p.global_position.z), danger):
			continue
		for x in range(-3, 32, 3):   # inside the ballroom (x -6..34), in front of him
			for z in range(-8, 3, 4):
				if _clear(Vector2(x, z), danger):
					p.global_position = Vector3(x, 0.2, z)
					return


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
