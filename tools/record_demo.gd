extends SceneTree
## Plays the whole game by itself for a gameplay video (Godot's Movie Maker writes it): the menu, the intro,
## the seven rooms (room 1's puzzle, the pages, the two doors, the shoulder ride, the scrolls), the boss
## fight and the ending. The players walk with a fake stick (InputEventJoypadMotion, so the real walk and
## run animations play); a jump from one place to another dips to black. Not part of the game (tools/ is
## left out of the export).
##   <godot exe> --path . --write-movie C:/folder/demo.avi --fixed-fps 30 --resolution 1920x1080 --script res://tools/record_demo.gd
##   then: ffmpeg -i demo.avi -c:v libx264 -crf 20 -preset slow -pix_fmt yuv420p -c:a aac -b:a 192k demo.mp4

var main
var _black: ColorRect
var _kaya
var _lira


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_build_black()
	var args := OS.get_cmdline_user_args()
	var first := int(args[0]) if args.size() > 0 else 0   # (-- 3: start at room 4, to try a part again)
	if first > 0:
		await _frames(10)
		main.start_game(first)
	else:
		await _seconds(4.5)   # the main menu
		main.play_intro()
		await _seconds(16.0)
		await _key(KEY_ESCAPE)   # skip the rest of the intro
	await _until(func() -> bool: return main.room != null, 10.0)
	for index in range(first, 7):
		if main.room == null or main.room_index != index:
			print("RECORD: lost the way at room %d" % (index + 1))
			break
		print("RECORD: room %d" % (index + 1))
		_kaya = main.room.get_node("Kaya")
		_lira = main.room.get_node("Lira")
		await _seconds(3.0)   # the room's title card
		if index == 6:
			await _boss()
			break
		if index == 0:
			await _room_1_puzzle()
		else:
			await _walk_to_page()
		await _take_page(index)
		if index == 5:
			await _shoulder_ride()
		await _leave(index)
	await _fade(1.0, 1.5)
	await _seconds(0.5)
	print("RECORD: done")
	quit()


## Room 1: Lira pulls the lever, Kaya pushes the wardrobe onto the heavy plate, the door opens.
func _room_1_puzzle() -> void:
	await _cut(func() -> void:
		_place(_lira, Vector3(7.0, 0.1, 2.6))
		_place(_kaya, Vector3(4.5, 0.1, -4.8)))
	await _seconds(0.8)
	_lira._on_button("use")
	await _seconds(1.2)
	var plate = main.room.get_node("WardrobePlate")
	await _walk({_kaya: Vector3(4.5, 0, 8.0)}, 7.0, false, func() -> bool: return plate.pressed)
	_stop()
	await _seconds(2.5)   # the door opens


func _walk_to_page() -> void:
	var page = main.room.get_node_or_null("Page")
	if page == null:
		return
	var at: Vector3 = page.global_position
	await _walk({_lira: at, _kaya: at + Vector3(-2.0, 0, 1.5)}, 3.5, true)
	_stop()


func _take_page(index: int) -> void:
	var page = main.room.get_node_or_null("Page")
	if page == null:
		return
	_stop()
	await _fade(1.0, 0.3)
	page.show()   # (some are hidden in a box or behind a puzzle)
	_place(_lira, page.global_position + Vector3(0, 0.2, 0.8))
	await _frames(3)
	page.try_use(_lira)   # at once: on a ledge she would fall away from it
	await _frames(2)
	await _fade(0.0, 0.3)
	await _seconds(0.3)
	if main.cinematic:
		await _seconds(10.0 if index == 0 else 6.0)   # the story scene, the first one longer
		main.cinematic.end()
		await _seconds(0.3)
		if main.cinematic and main.cinematic.get_script() == main.STORY_DOORS:
			await _until(func() -> bool: return main.cinematic == null, 12.0)   # page 4: the doors rise
		var waited := 0
		while main.cinematic and waited < 60:
			main.cinematic.end()
			await _frames(10)
			waited += 1
	main.close_card()
	await _seconds(4.0)   # the parchment piece flies in
	var t := 0.0
	var shown := false
	while (main.parchment._busy or paused) and t < 40.0:   # the last piece: the whole parchment's secret
		await _seconds(0.5)
		t += 0.5
		if main.parchment._dim.color.a > 0.5 and not shown:
			shown = true
			await _seconds(4.0)
			await _key(KEY_ENTER)


## Room 6: Triangle beside Kaya, Lira rides on his shoulder while he walks.
func _shoulder_ride() -> void:
	await _cut(func() -> void:
		_place(_lira, _kaya.global_position + Vector3(1.5, 0, 0)))
	await _seconds(0.5)
	_lira._on_button("gesture")
	await _seconds(1.0)
	var exit = main.room.get_node("Exit")
	await _walk({_kaya: exit.global_position}, 4.0, false)
	_stop()


func _leave(index: int) -> void:
	var exit = main.room.get_node("Exit")
	var at: Vector3 = exit.global_position
	if _lira.get("carrier") == null or not _lira.carrier:
		await _walk({_kaya: at + Vector3(-0.8, 0, 0), _lira: at + Vector3(0.8, 0, 0)}, 3.0, true)
		_stop()
	await _cut(func() -> void:
		for p in [_kaya, _lira]:
			if p.get("carrier") != null and p.carrier:
				p._on_button("gesture")
		_place(_kaya, at + Vector3(-0.8, 0.3, 0))
		_place(_lira, at + Vector3(0.8, 0.3, 0)))
	await _seconds(0.6)
	_kaya._on_button("gesture")
	_lira._on_button("gesture")
	print("RECORD: exit taken: %s" % exit.done)
	var t := 0.0
	var dim := 0.0
	while main.room_index == index and t < 40.0:
		await _seconds(0.5)
		t += 0.5
		dim = dim + 0.5 if main.parchment._dim.color.a > 0.5 else 0.0
		if dim >= 4.0:
			await _key(KEY_ENTER)
			dim = 0.0


## The boss: the crystals, the fury (he walks after them, Kaya punches up close, Lira shoots from afar),
## the light comet together, the ending.
func _boss() -> void:
	var room = main.room
	var demon = room.get_node("Demon")
	await _until(func() -> bool: return demon.fighting(), 10.0)
	var giant := ["CrystalFloor", "CrystalGiant"]
	for c in ["CrystalFloor", "CrystalBars", "CrystalGiant", "CrystalPerch", "CrystalHigh", "CrystalPedestal"]:
		var crystal = room.get_node(c)
		var who = _kaya if c in giant else _lira
		var spot: Vector3 = crystal.global_position
		await _walk({who: spot}, 2.0, true, func() -> bool: return _flat(who.global_position, spot) < 2.5)
		_stop()
		_heal()
		crystal.smash()
		await _seconds(0.8)
	await _seconds(1.5)
	var t := 0.0
	var kaya_to := Vector3.INF
	var lira_to := Vector3.INF
	var punch := 0.0
	var spark := 0.0
	while demon.phase == demon.Phase.FURY and t < 45.0:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		punch -= dt
		spark -= dt
		_heal()
		var danger := _danger(demon)
		var at: Vector3 = demon.global_position
		var kaya_at := Vector2(_kaya.global_position.x, _kaya.global_position.z)
		var lira_at := Vector2(_lira.global_position.x, _lira.global_position.z)
		if kaya_to == Vector3.INF or not _clear(Vector2(kaya_to.x, kaya_to.z), danger) or _flat(kaya_to, at) > 4.6 \
				or not _clear(kaya_at, danger):
			kaya_to = _spot_around(at, 3.6, danger, _kaya.global_position)
		if lira_to == Vector3.INF or not _clear(Vector2(lira_to.x, lira_to.z), danger) or _flat(lira_to, at) < 8.0 \
				or not _clear(lira_at, danger):
			lira_to = _spot_around(at, 12.0, danger, _lira.global_position)
		_steer(_kaya, kaya_to, true)
		_steer(_lira, lira_to, true)
		_lira.lock_on = true
		if punch <= 0.0 and _flat(_kaya.global_position, at) < 4.8:
			_kaya.look_at(Vector3(at.x, _kaya.global_position.y, at.z), Vector3.UP)
			_kaya._on_button("attack")
			punch = 0.9
		if spark <= 0.0:
			_lira._on_button("attack")
			spark = 0.65
		if t > 30.0 and demon.hp > 6:
			demon.damage(demon.hp - 6)   # the video stays short: the last few hits
	_stop()
	print("RECORD: the fight took %.0f s, his hearts left %d" % [t, demon.hp])
	if demon.phase == demon.Phase.FURY:
		demon.damage(demon.hp)
	await _seconds(2.5)   # he kneels, his heart opens
	var heart: Vector3 = demon.heart_point()
	var front := Vector3(heart.x, 0.2, heart.z + 5.0)
	await _walk({_kaya: front, _lira: front + Vector3(1.5, 0, 0)}, 4.0, true)
	_stop()
	if _flat(_kaya.global_position, front) > 1.5 or _flat(_lira.global_position, front) > 3.0:
		await _cut(func() -> void:
			_place(_kaya, front)
			_place(_lira, front + Vector3(1.5, 0, 0)))
	await _seconds(0.5)
	_lira._on_button("gesture")
	await _seconds(1.5)
	_lira._on_button("gesture")
	_kaya._on_button("gesture")
	await _until(func() -> bool: return main._ending, 15.0)   # the light comet
	print("RECORD: light comet %s, ending %s" % [demon.phase == demon.Phase.DONE, main._ending])
	await _seconds(14.0)   # the ending


# --- walking with a fake stick ---------------------------------------------------------------------

## Walks each player in `targets` (player -> point) for up to `seconds`, until all arrive, `done` says
## so, or they are stuck against something.
func _walk(targets: Dictionary, seconds: float, run: bool, done := Callable()) -> void:
	var t := 0.0
	var check := 0.0
	var last := {}
	for p in targets:
		last[p] = p.global_position
	while t < seconds:
		await physics_frame
		var dt := 1.0 / Engine.physics_ticks_per_second
		t += dt
		check += dt
		var arrived := true
		for p in targets:
			if not _steer(p, targets[p], run):
				arrived = false
		if arrived or (done.is_valid() and done.call()):
			return
		if check >= 0.6:
			check = 0.0
			var moving := false
			for p in targets:
				if p.global_position.distance_to(last[p]) > 0.2:
					moving = true
				last[p] = p.global_position
			if not moving:
				return


## Pushes the player's stick toward `target` (in its camera's frame, as player.move_dir reads it).
func _steer(p, target: Vector3, run: bool) -> bool:
	var d := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
	var stick := Vector2.ZERO
	var arrived := d.length() < 0.5 or target == Vector3.INF
	if not arrived:
		var local := d.normalized().rotated(Vector3.UP, -p.view_yaw)
		stick = Vector2(local.x, local.z)
	_axis(p.device, JOY_AXIS_LEFT_X, stick.x)
	_axis(p.device, JOY_AXIS_LEFT_Y, stick.y)
	_axis(p.device, JOY_AXIS_TRIGGER_RIGHT, 1.0 if run and not arrived else 0.0)
	return arrived


func _stop() -> void:
	for p in [_kaya, _lira]:
		if is_instance_valid(p):
			_steer(p, p.global_position, false)


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _place(p, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO


## The video shows the fight, not the players falling: hearts come back after each hit (never 0).
func _heal() -> void:
	for p in [_kaya, _lira]:
		if p.hp < p.max_hp and p._hurt_left <= 0.0:
			p.hp = p.max_hp
			p.health_changed.emit(p.hp, p.max_hp)


# --- the boss's red circles (as tests/test_playthrough.gd) -------------------------------------------

func _danger(demon) -> Array:
	var danger: Array = []
	for b in demon.breath_spots:
		danger.append([Vector2(b.x, b.z), 3.9])
	for pool in demon.fire_pools():
		danger.append([Vector2(pool.global_position.x, pool.global_position.z), 3.9])
	if demon._shadow.visible:
		var s: Vector3 = demon._shadow.global_position
		danger.append([Vector2(s.x, s.z), demon.ULT_RADIUS + 1.5])
		var from := Vector2(demon.global_position.x, demon.global_position.z)
		for k in 6:
			danger.append([from.lerp(Vector2(s.x, s.z), k / 5.0), demon.BLADE_REACH + 1.0])
	if demon.kick_spot != Vector3.INF:
		danger.append([Vector2(demon.kick_spot.x, demon.kick_spot.z), demon.KICK_RADIUS + 1.2])
	return danger


## The clear spot `radius` from `center` nearest to `near`, inside the ballroom, or INF.
func _spot_around(center: Vector3, radius: float, danger: Array, near: Vector3) -> Vector3:
	var best := Vector3.INF
	for k in 16:
		var a := TAU * k / 16.0
		var p := Vector3(center.x + sin(a) * radius, 0.2, center.z + cos(a) * radius)
		if p.x > -4.5 and p.x < 32.5 and p.z > -28.5 and p.z < 2.5 and _clear(Vector2(p.x, p.z), danger):
			if best == Vector3.INF or p.distance_to(near) < best.distance_to(near):
				best = p
	return best


func _clear(at: Vector2, danger: Array) -> bool:
	for d in danger:
		if at.distance_to(d[0]) < d[1]:
			return false
	return true


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- the cut to black, time ------------------------------------------------------------------------

func _build_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 0)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)


func _cut(action: Callable) -> void:
	_stop()
	await _fade(1.0, 0.3)
	action.call()
	await _frames(4)
	await _fade(0.0, 0.3)


func _fade(alpha: float, seconds: float) -> void:
	var tw := _black.create_tween()
	tw.tween_property(_black, "color:a", alpha, seconds)
	await tw.finished


func _until(ok: Callable, seconds: float) -> void:
	var t := 0.0
	while not ok.call() and t < seconds:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second


func _seconds(s: float) -> void:
	await create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
