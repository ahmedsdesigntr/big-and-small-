extends SceneTree
## Headless check of the fury phase against the Wraith King (room 7): every hit hurts him now (Kaya's
## punches up close, Lira's light from afar), the two solidarity moves (light shield, throwing Lira at his
## heart), lock-on, his walk after the players, his kick, the Kings' secret and the final strike together.
##   <godot console exe> --headless --path . --script res://tests/test_combat.gd

var _failed := 0
var demon
var kaya
var lira
var main


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main.load_room(6)
	await _frames(20)
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")
	demon._begin(demon.Phase.FURY)
	demon._gen += 1   # his attack loop gives up: each move is played by hand below
	var full: int = demon.FURY_HP
	var at: Vector3 = demon.global_position
	_stand_back()

	demon.struck(lira, "spark")
	_check("no sword needed: Lira's spark hurts him at once: 1", demon.hp == full - 1)
	lira.global_position = at + Vector3(0, 0.2, 12)
	lira.look_at(Vector3(at.x, lira.global_position.y, at.z), Vector3.UP)
	lira._attack_wait = 0.0
	lira.basic_attack()
	await _frames(40)
	_check("her spark flies 12 m and hits him: 1", demon.hp == full - 2)
	_stand_back()
	kaya.global_position = at + Vector3(0, 0.2, 3.5)
	await _frames(2)
	kaya._attack_wait = 0.0
	kaya._on_button("attack")
	await _frames(50)
	_check("Kaya's punch on his legs: 1", demon.hp == full - 3)
	demon.struck(kaya, "jab3")
	_check("Kaya's third, heavy punch: 2", demon.hp == full - 5)
	kaya.light_up()
	demon.struck(kaya, "jab3")
	_check("with Lira's light shield Kaya's punch hits harder: 3", demon.hp == full - 8)
	demon._hit_circle(kaya.global_position, demon.ULT_RADIUS, demon.ULT_DAMAGE)
	_check("the light shield takes a blow for Kaya", not kaya.dead and kaya.hp == kaya.max_hp and kaya.light_time == 0.0)
	lira.global_position = demon.heart_point() + Vector3(0, 0, 1.0)
	lira.launched = true
	demon.comet(lira)
	_check("Kaya throws Lira at his heart: 3", demon.hp == full - 11 and not lira.launched)
	demon.struck(lira, "bolt")
	_check("the Light Wand: 2", demon.hp == full - 13)
	await _frames(30)

	# R3 locks on: the camera turns to the King, Lira's light flies at his chest
	_stand_back()
	lira.global_position = at + Vector3(10, 0.2, 14)
	lira.rotation.y = 0.0   # facing away from him
	lira._on_button("lock")
	await _frames(60)
	var rig = main.find_child("LiraCamera", true, false)
	var view: Vector3 = -rig.camera.global_basis.z
	var to_him: Vector3 = (demon.lock_point() - rig.camera.global_position).normalized()
	_check("locked on: Lira's camera looks at the King (%.2f)" % view.dot(to_him), lira.lock_on and view.dot(to_him) > 0.9)
	lira._attack_wait = 0.0
	lira.basic_attack()
	await _frames(2)
	var bolts: Array = main.room.find_children("*", "Area3D", true, false).filter(func(n): return n.get_script() == load("res://scenes/parts/fairy_bolt.gd"))
	var aim: Vector3 = (demon.lock_point() - lira.global_position).normalized()
	_check("locked on: her light flies at him, up too", bolts.size() > 0 and bolts[-1].direction.dot(aim) > 0.95 and bolts[-1].direction.y > 0.1)
	lira._on_button("lock")
	_check("R3 again: unlocked", not lira.lock_on)
	await _frames(60)

	# the blade coming down hurts whoever stands under it
	lira.set_health(demon.LIRA_HP)
	var spot: Vector3 = at + demon._fwd * demon.STAB_DIST
	var under: Vector3 = at + demon._fwd * (demon.STAB_DIST * 0.55)
	lira.global_position = Vector3(under.x, 0.2, under.z)
	await _frames(2)
	demon._hit_blade(spot)
	_check("the falling blade costs Lira %d hearts, she's thrown back, not dead" % demon.BLADE_DAMAGE, lira.hp == demon.LIRA_HP - demon.BLADE_DAMAGE and not lira.dead and lira.launched)
	lira.set_health(demon.LIRA_HP)
	await _frames(30)

	# he walks after a player, and never out of his part of the ballroom
	_stand_back()
	await _frames(2)
	var gap: float = _flat(kaya.global_position, demon.global_position)
	demon.chasing = kaya
	demon._chase_left = 1.5
	await _frames(60)
	_check("he walks after Kaya", _flat(kaya.global_position, demon.global_position) < gap - 2.0 and demon.global_position.z > at.z + 2.0)
	await _frames(40)
	_check("the chase ends after its time", demon.chasing == null)
	demon.chasing = kaya
	demon._chase_left = 20.0
	await _frames(600)
	_check("chasing Kaya at the front, he stops at the edge of his part (z %.1f)" % demon.global_position.z, demon.global_position.z <= demon.ROAM_MAX.y + 0.01)
	demon._stop_chase()

	# his kick: Kaya close in front of him is hit, Lira far away is not
	kaya.set_health(demon.KAYA_HP)
	lira.set_health(demon.LIRA_HP)
	var here: Vector3 = demon.global_position
	kaya.global_position = here + Vector3(0, 0.2, 3.5)
	lira.global_position = Vector3(-3, 0.2, 2) if here.x > 14.0 else Vector3(31, 0.2, 2)
	await _frames(2)
	demon._kick(demon._gen, kaya)
	await _frames(3)
	_check("the kick: a red circle in front of him first", demon.kick_spot != Vector3.INF and kaya.hp == kaya.max_hp)
	await _seconds(demon.KICK_WARN + 0.2)
	_check("the kick costs Kaya %d hearts, Lira far away none" % demon.KICK_DAMAGE, kaya.hp == demon.KAYA_HP - demon.KICK_DAMAGE and lira.hp == demon.LIRA_HP)
	await _frames(60)

	# the Kings' secret: with all 6 parchment pieces, standing together cracks his armour (+1 a hit)
	var game = main
	game.pages.assign([1, 2, 3, 4, 5, 6])
	here = demon.global_position
	kaya.global_position = Vector3(here.x - 3, 0.2, -1)
	lira.global_position = Vector3(here.x + 3, 0.2, -1)
	await _frames(2)
	demon.hp = demon.FURY_HP   # room for both hits below
	var hp_now: int = demon.hp
	demon.struck(kaya, "jab3")
	_check("the Kings' secret: side by side, his armour cracks (+1)", demon.secret_active() and demon.hp == hp_now - 3)
	lira.global_position = Vector3(-3, 0.2, 2) if here.x > 14.0 else Vector3(31, 0.2, 2)
	await _frames(2)
	hp_now = demon.hp
	demon.struck(kaya, "jab3")
	_check("apart, no bonus", not demon.secret_active() and demon.hp == hp_now - 2)
	game.pages.assign([1, 2, 3, 4])

	demon.damage(demon.hp)
	await _frames(40)
	_check("his heart broken: he kneels, heart open", demon.phase == demon.Phase.TOGETHER and demon._heart.visible)
	var kneel: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(kneel.x, 0.2, kneel.z + 5.0)
	lira.global_position = Vector3(-3, 0.2, 2) if kneel.x > 14.0 else Vector3(31, 0.2, 2)
	await _frames(2)
	_check("Lira far from Kaya: they can't strike yet", not demon.strike_ready(lira) and not demon.strike_ready(kaya))
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	_check("Kaya before the heart, Lira beside him: both are ready", demon.strike_ready(lira) and demon.strike_ready(kaya))
	lira._on_button("gesture")
	await _frames(40)
	_check("one Triangle alone isn't the final strike", demon.phase == demon.Phase.TOGETHER)
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("both press Triangle: the final strike", demon.phase == demon.Phase.DONE)
	await _seconds(4.0)
	_check("Lira's light and Kaya's fist break him: he is gone", demon.collision_layer == 0)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Both well in front of him, out of his reach.
func _stand_back() -> void:
	kaya.global_position = Vector3(10, 0.2, 2)
	lira.global_position = Vector3(18, 0.2, 2)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
