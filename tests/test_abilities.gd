extends SceneTree
## Headless check of Kaya's lift / throw / ground pound and Lira's flaps / glide, inside the real rooms.
##   <godot console exe> --headless --path . --script res://tests/test_abilities.gd

var _failed := 0
var main


func _initialize() -> void:
	await process_frame
	_default_settings(root.get_node("Settings"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	await _throw_crate()
	await _pound()
	await _throw_lira_to_balcony()
	await _flaps()
	await _glide_and_updraft()
	await _run_crouch_press()
	await _give_up()
	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _room(i: int) -> Node3D:
	main.load_room(i)
	await _frames(20)
	return main.room


func _throw_crate() -> void:
	var r := await _room(2)   # courtyard
	var kaya = r.get_node("Kaya")
	var crate: Node3D = r.get_node("ShaftCrateA")
	kaya.global_position = Vector3(-3, 0.1, 2)
	kaya.rotation.y = 0.0
	await _frames(5)
	kaya._on_button("use")
	await _frames(3)
	_check("Kaya lifts the crate over his head", kaya.held == crate and crate.global_position.y > 4.5)
	_check("a landing marker shows while he holds it", kaya._marker.visible)
	var start := crate.global_position
	kaya._on_button("action")
	await _frames(90)
	_check("the thrown crate flies far and comes to rest", kaya.held == null and crate.global_position.distance_to(start) > 4.0 and crate.velocity.length() < 0.5)
	_check("throwing the crate off clears the shaft", not r.get_node("Shaft0").blocked)
	kaya.global_position = Vector3(1, 0.1, 2.5)
	await _frames(5)
	kaya._on_button("back")
	await _frames(3)
	_check("ground pound smashes the rubble on shaft 2", not is_instance_valid(r.get_node_or_null("ShaftRubble")))


func _pound() -> void:
	var r := await _room(3)   # greenhouse
	var kaya = r.get_node("Kaya")
	kaya.global_position = Vector3(7, 4, -6)
	await _frames(2)
	kaya._on_button("back")   # in the air: slam down, then pound
	await _frames(40)
	_check("an air slam lands and smashes the cracked pot wall", r.get_node_or_null("CrackedPots") == null)
	kaya.global_position = Vector3(-5, 0.1, 6.5)
	await _frames(5)
	kaya._on_button("back")
	await _frames(3)
	_check("pounding far from anything breaks nothing", r.get_node_or_null("Tile00") != null)


func _throw_lira_to_balcony() -> void:
	var r := await _room(1)   # library
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	kaya.global_position = Vector3(-3, 0.1, -1.0)
	kaya.rotation.y = 0.0
	lira.global_position = Vector3(-3, 0.1, 1.0)
	await _frames(10)
	kaya._on_button("use")
	await _frames(3)
	_check("Kaya lifts Lira", lira.carrier == kaya and lira.global_position.y > 4.5)
	lira._on_button("jump")
	await _frames(3)
	_check("Lira hops off his hands with Cross", lira.carrier == null and kaya.held == null)
	await _frames(40)
	lira.global_position = Vector3(-3, 0.1, 1.0)
	await _frames(10)
	kaya._on_button("use")
	await _frames(3)
	kaya._on_button("action")
	await _frames(120)
	_check("thrown Lira lands on the 7 m balcony", lira.global_position.y > 6.5 and lira.global_position.z < -4.0)


func _flaps() -> void:
	var r := await _room(4)   # iron gallery: plenty of headroom
	var lira = r.get_node("Lira")
	lira.global_position = Vector3(-8, 0.1, 2)
	await _frames(20)
	var floor_y: float = lira.global_position.y
	var top := floor_y
	lira._on_button("jump")
	for beat in 3:
		for f in 60:
			await physics_frame
			top = maxf(top, lira.global_position.y)
			if lira.velocity.y <= 0.0 and f > 3:
				break
		if beat < 2:
			lira._on_button("jump")
	_check("jump + 2 flaps reach about 4 m", top - floor_y > 3.5 and top - floor_y < 4.6)
	_check("a third flap does nothing", not lira.flap())
	await _frames(90)
	_check("flaps come back after landing", lira.flaps_left == 2)


func _glide_and_updraft() -> void:
	var r := await _room(2)   # courtyard
	var lira = r.get_node("Lira")
	lira.global_position = Vector3(-6, 6, 4)   # in the air, away from shafts
	await _frames(2)
	_key(KEY_ENTER, true)
	var fastest := 0.0
	for f in 40:
		await physics_frame
		if f > 10:
			fastest = minf(fastest, lira.velocity.y)
	_check("holding Cross while falling glides slowly", lira.is_gliding() and fastest > -1.6)
	_key(KEY_ENTER, false)
	await _frames(60)
	r.get_node("ShaftCrateB").global_position = Vector3(8, 0.1, 6)   # stands in for Kaya clearing it
	await _frames(5)
	lira.global_position = Vector3(5, 2, -1)
	await _frames(2)
	_key(KEY_ENTER, true)
	await _frames(180)
	_check("gliding in an open hot air shaft carries Lira up", lira.global_position.y > 8.0)
	_key(KEY_ENTER, false)


func _run_crouch_press() -> void:
	main._boss_intro_seen = true   # no entrance clip here (test_polish checks it)
	var r := await _room(6)   # ballroom: room to walk
	var kaya = r.get_node("Kaya")
	kaya.global_position = Vector3(4, 0.1, -6)   # inside the 40 x 34 m ballroom, open floor to the right
	kaya.view_yaw = 0.0
	await _frames(10)
	var walk := await _speed_with(kaya, [KEY_D])
	var run := await _speed_with(kaya, [KEY_D, KEY_SHIFT])
	var crouch := await _speed_with(kaya, [KEY_D, KEY_C])
	_check("Shift/R2 runs faster, C/L1 crouches slower", run > walk * 1.4 and crouch < walk * 0.6)
	_check("the test keys don't touch the other player", not r.get_node("Lira").get_node("Animator")._crouching)
	r = await _room(0)   # bedroom
	var lira = r.get_node("Lira")
	lira.global_position = Vector3(7.0, 0.1, 2.6)
	await _frames(3)
	lira._on_button("use")
	await _frames(2)
	_check("pulling a lever plays the press animation", lira.get_node("Animator")._one_shot == "press_button")


## Share (Create): that player dies, the whole death animation plays, then the room starts over.
func _give_up() -> void:
	var r := await _room(0)
	var kaya = r.get_node("Kaya")
	var lira = r.get_node("Lira")
	var anim: AnimationPlayer = kaya.get_node("Model").find_child("AnimationPlayer", true, false)
	var e := InputEventJoypadButton.new()
	e.button_index = JOY_BUTTON_BACK
	e.device = 0
	e.pressed = true
	Input.parse_input_event(e)
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _frames(10)
	_check("Share on controller 1: Kaya dies, Lira doesn't", kaya.dead and not lira.dead)
	_check("Kaya's death animation plays", String(anim.current_animation).begins_with("dead"))
	var wait: float = kaya.death_wait()
	_check("the room waits for the whole death animation (%.1f s)" % wait, wait >= anim.get_animation("dead").length)
	await _frames(int((wait - 0.4) * 60))
	_check("the room doesn't restart before the animation ends", main.room == r)
	for i in 90:
		await physics_frame
		if main.room != r:
			break
	_check("after the death animation the room starts over", main.room != r and is_instance_valid(main.room))
	r = main.room
	await _frames(10)
	_key(KEY_O, true)
	await _frames(2)
	_key(KEY_O, false)
	await _frames(5)
	_check("O on the keyboard: Lira gives up", r.get_node("Lira").dead and not r.get_node("Kaya").dead)


func _speed_with(p: Node3D, keys: Array) -> float:
	for k in keys:
		_key(k, true)
	await _frames(15)
	var a := p.global_position
	await _frames(30)
	var v := a.distance_to(p.global_position) / 0.5
	for k in keys:
		_key(k, false)
	await _frames(15)
	return v


## Tests never touch the real settings file and always start from the defaults.
func _default_settings(settings: Node) -> void:
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = false   # fixed room camera: the keys walk in fixed directions


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _key(key: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
