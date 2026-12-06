extends SceneTree
## Headless check of the fury phase against the 20 m Wraith King (room 7), played with the real stabs:
## the sword sticks, Kaya holds it, Lira climbs the blade and hits the heart, the two solidarity moves
## (light shield, throwing Lira at the heart), and the final strike with the King's own sword.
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
	main._boss_intro_seen = true   # no entrance clip here
	main.load_room(6)
	await _frames(20)
	demon = main.room.get_node("Demon")
	kaya = main.room.get_node("Kaya")
	lira = main.room.get_node("Lira")
	demon._begin(demon.Phase.FURY)
	var full: int = demon.FURY_HP
	_stand_back()

	demon.struck(lira, "spark")
	_check("before the sword sticks, attacks bounce off", demon.hp == full)
	_check("the sword comes down and sticks", await _until_stuck())
	var sword = demon._sword
	_check("the stuck sword is a blade from the floor up toward his heart", sword.top.y > 4.0 and sword.base.y < 0.5)
	_check("his heart glows while the sword is stuck", demon._heart.visible)
	await _seconds(demon.FREE_TIME + 0.6)
	_check("nobody holds it: he pulls the sword out", not demon.dazed and not is_instance_valid(sword))

	_stand_back()
	_check("the next stab sticks too", await _until_stuck())
	sword = demon._sword
	var side: Vector3 = demon._fwd.cross(Vector3.UP).normalized()
	kaya.global_position = sword.base + side * 2.6 + Vector3.UP * 0.2
	await _frames(3)
	kaya._on_button("action")
	_check("Circle at the bottom: Kaya holds the sword", kaya.bracing == sword)
	await _seconds(demon.FREE_TIME + 1.0)
	_check("while Kaya holds it, it stays stuck", demon.dazed and is_instance_valid(sword))

	lira.global_position = (sword.base + sword.top) * 0.5 + Vector3.UP * 0.6
	await _frames(5)
	_check("Lira touches the blade halfway up: she grabs it", lira.carrier == sword and lira.global_position.y > 2.0)
	for k in 10:
		lira._on_button("jump")   # Cross: up the blade, a move at a time
	_grip(true)                   # Square held: she holds on through his tugs
	await _frames(20)
	_check("Cross climbs her to the top of the blade: at his heart", sword.at_top(lira) and demon.at_heart(lira))
	var heart: Vector3 = demon.heart_point()
	lira.look_at(Vector3(demon.global_position.x, lira.global_position.y, demon.global_position.z), Vector3.UP)
	lira._attack_wait = 0.0
	lira.basic_attack()
	await _frames(20)
	_check("her spark at the heart: 2", demon.hp == full - 2)

	demon.struck(kaya, "jab3")
	_check("Kaya's heavy jab on his legs while the sword is stuck: 1", demon.hp == full - 3)
	kaya.light_up()
	demon.struck(kaya, "jab3")
	_check("with Lira's light shield Kaya's punch hits harder: 2", demon.hp == full - 5)
	demon._hit_circle(kaya.global_position)
	_check("the light shield takes a slam for Kaya", not kaya.dead and kaya.light_time == 0.0)

	lira.global_position = heart + Vector3(0, 0, 1.0)
	lira.launched = true
	demon.comet(lira)
	_check("Kaya throws Lira at the heart: 3", demon.hp == full - 8 and not lira.launched)
	_grip(false)

	kaya._on_button("action")
	_check("Circle again: Kaya lets go", kaya.bracing == null)
	await _seconds(demon.FREE_TIME + 0.6)
	_check("let go: he pulls it out", not demon.dazed and not is_instance_valid(sword))
	demon.struck(lira, "bolt")
	_check("with the sword out, even the Light Spell bounces off", demon.hp == full - 8)

	# R3 locks on: the camera turns to the King, Lira's light flies to his open heart
	_stand_back()
	_check("a stab sticks for the lock-on check", await _until_stuck())
	lira.global_position = demon._home + Vector3(10, 0.2, 14)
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
	_check("locked on: her light flies at the heart, up too", bolts.size() > 0 and bolts[-1].direction.dot(aim) > 0.95 and bolts[-1].direction.y > 0.1)
	lira._on_button("lock")
	_check("R3 again: unlocked", not lira.lock_on)
	await _frames(60)

	# the blade coming down hurts whoever stands under it; the stuck sword shows its bar; ripping it out throws Kaya back
	lira.set_health(demon.LIRA_HP)
	var spot: Vector3 = demon._home + demon._fwd * demon.STAB_DIST
	var under: Vector3 = demon._home + demon._fwd * (demon.STAB_DIST * 0.55)
	lira.global_position = Vector3(under.x, 0.2, under.z)
	await _frames(2)
	demon._hit_blade(spot)
	_check("the falling blade costs Lira %d hearts, she's thrown back, not dead" % demon.BLADE_DAMAGE, lira.hp == demon.LIRA_HP - demon.BLADE_DAMAGE and not lira.dead and lira.launched)
	lira.set_health(demon.LIRA_HP)
	lira.global_position = demon._home + Vector3(8, 0.2, 18)
	_stand_back()
	_check("another stab sticks", await _until_stuck())
	var held_sword = demon._sword
	kaya.global_position = held_sword.base + demon._fwd.cross(Vector3.UP).normalized() * 2.6 + Vector3.UP * 0.2
	await _frames(3)
	kaya._on_button("action")
	await _frames(10)
	_check("the bar over the held sword says he is pulling", held_sword._label.text == String(root.get_node("Settings").t("sword_pull")))
	demon._rip_out()
	_check("he rips it out: Kaya lets go and is thrown back", kaya.bracing == null and kaya.launched)
	await _frames(30)

	# the Kings' secret: with all 6 parchment pieces, standing together cracks his armour (+1 a hit)
	var game = main
	game.pages.assign([1, 2, 3, 4, 5, 6])
	demon.dazed = true
	kaya.global_position = demon._home + Vector3(-3, 0.2, 14)
	lira.global_position = demon._home + Vector3(3, 0.2, 14)
	await _frames(2)
	demon.hp = demon.FURY_HP   # room for both hits below
	var hp_now: int = demon.hp
	demon.struck(kaya, "jab3")
	_check("the Kings' secret: side by side, his armour cracks (+1)", demon.secret_active() and demon.hp == hp_now - 2)
	lira.global_position = demon._home + Vector3(30, 0.2, 14)
	await _frames(2)
	hp_now = demon.hp
	demon.struck(kaya, "jab3")
	_check("apart, no bonus", not demon.secret_active() and demon.hp == hp_now - 1)
	game.pages.assign([1, 2, 3, 4])
	demon.dazed = true
	demon.damage(demon.hp)
	await _frames(40)
	_check("his heart broken: he kneels, heart open", demon.phase == demon.Phase.TOGETHER and demon._heart.visible)
	var blade = demon.final_sword
	_check("his sword lies on the floor", is_instance_valid(blade) and blade.loose)
	var kneel: Vector3 = demon.heart_point()
	kaya.global_position = Vector3(kneel.x, 0.2, kneel.z + 5.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	_check("his sword not in Kaya's hands: they can't strike yet", not demon.strike_ready(lira) and not demon.strike_ready(kaya))
	kaya.global_position = blade.base + Vector3(0, 0.2, 2.0)
	await _frames(3)
	kaya._on_button("action")
	await _frames(5)
	_check("Circle by the sword: Kaya picks it up and can walk", blade.carried_by == kaya and not kaya.frozen and kaya.bracing == null)
	kaya.global_position = Vector3(kneel.x, 0.2, kneel.z + 5.0)
	lira.global_position = kaya.global_position + Vector3(1.5, 0, 0)
	await _frames(5)
	_check("the sword in his hands, Lira beside him, before the heart: both are ready", demon.strike_ready(lira) and demon.strike_ready(kaya))
	lira._on_button("gesture")
	await _frames(40)
	_check("one Triangle alone isn't the final strike", demon.phase == demon.Phase.TOGETHER)
	lira._on_button("gesture")
	kaya._on_button("gesture")
	await _frames(2)
	_check("both press Triangle: the final strike", demon.phase == demon.Phase.DONE)
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


## Both well in front of him, beyond where the sword strikes (STAB_DIST), so no stab hits them.
func _stand_back() -> void:
	var home: Vector3 = demon._home
	kaya.global_position = home + Vector3(-4, 0.2, 21)
	lira.global_position = home + Vector3(4, 0.2, 21)


func _until_stuck() -> bool:
	for i in 900:
		await physics_frame
		_out_of_fire()
		if demon.dazed and is_instance_valid(demon._sword):
			return true
	return false


## His breath lands on the players: step out of the rings (as a player would) before they burn.
func _out_of_fire() -> void:
	var home: Vector3 = demon._home
	for p in [kaya, lira]:
		for b in demon.breath_spots:
			if Vector2(p.global_position.x - b.x, p.global_position.z - b.z).length() < 4.0:
				var x: float = -1.0 if p == kaya else 1.0
				var z: float = 16.0 if p.global_position.z - home.z > 18.5 else 21.0
				p.global_position = home + Vector3(x * 4.0, 0.2, z)
				break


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


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
