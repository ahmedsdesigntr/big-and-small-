extends SceneTree
## Records one shot of the game trailer with Godot's Movie Maker (tools/make_trailer.py runs every shot and
## cuts them together). Each run: the game starts in Turkish, a shot is set up under black, then plays for
## its length with a slow film camera on it (HUD hidden). "RECORD: action <seconds>" says where the
## black setup ends in the movie. Not part of the game (tools/ is left out of the export).
##   <godot exe> --path . --write-movie C:/folder/<shot>.avi --fixed-fps 30 --resolution 1920x1080 --script res://tools/record_trailer.gd -- <shot>

const FPS := 30.0

var main
var _black: ColorRect
var _kaya
var _lira
var _cam: Camera3D
var _subject: Node3D
var _off_a := Vector3.ZERO
var _off_b := Vector3.ZERO
var _look_h := 1.5
var _cam_t := 0.0
var _cam_len := 3.0
var _clean := false
var _hush := []              ## voice players to keep silent (page cinematic)
var _start_frame := 0


func _initialize() -> void:
	await process_frame
	_start_frame = Engine.get_frames_drawn()
	var shot: String = OS.get_cmdline_user_args()[0]
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = shot == "split"
	if shot != "page":   # the opening page plays alone, without the menu and its music under it
		main = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
	_build_black()
	await _frames(5)
	await call("_shot_" + shot)
	print("RECORD: end %.3f" % _now())
	quit()


func _process(delta: float) -> bool:
	if _clean:
		_hide_ui()
	for p in _hush:
		if is_instance_valid(p):
			p.volume_db = -80.0
	if _cam and is_instance_valid(_cam) and _subject and is_instance_valid(_subject):
		_cam_t += delta
		var s := smoothstep(0.0, 1.0, clampf(_cam_t / _cam_len, 0.0, 1.0))
		var at: Vector3 = _subject.global_position
		_cam.global_position = at + _off_a.lerp(_off_b, s)
		_cam.look_at(at + Vector3.UP * _look_h, Vector3.UP)
	return false


# --- the shots ----------------------------------------------------------------------------------------

## The opening page (tools/trailer_page.gd): new drawings and the narrator's first two lines.
##   ... -- page <folder with war.png, strings.png and the narrator's take.mp3>
func _shot_page() -> void:
	var folder: String = OS.get_cmdline_user_args()[1]
	var page = load("res://tools/trailer_page.gd").new()
	page.art_dir = folder
	page.vo_path = folder.path_join("take.mp3")
	root.add_child(page)
	_reveal()
	await page.finished
	await _seconds(0.1)


## The cold open: page 1's ink scene (voice off), then the room scene: "Is that… real?"
func _shot_cold() -> void:
	await _room(0)
	_clean = false   # the page scene and the room scene's words are on screen layers
	main._huds.visible = false
	_music_off()
	var page = main.room.get_node("Page")
	page.show()
	_place(_lira, page.global_position + Vector3(0, 0.2, 0.8))
	await _frames(3)
	page.try_use(_lira)
	await _until(func() -> bool: return main.cinematic != null, 3.0)
	var cine = main.cinematic
	await _frames(2)
	_hush.append(cine._voice)
	_reveal()
	print("RECORD: mark cine %.3f" % _now())
	await _seconds(10.0)
	cine.end()
	await _until(func() -> bool: return main.cinematic != cine, 3.0)
	print("RECORD: mark reaction %.3f" % _now())
	await _seconds(5.5)


## One giant: Kaya slams the ground, the camera low in front of him.
func _shot_kaya_hero() -> void:
	await _room(3)
	_music_off()
	_face(_kaya, main.room.get_node("RoomCamera").global_position)
	_track_rc(_kaya, 15.0, 12.0, -14.0, 6.0, 3.2, 3.5, 40.0, 0.45)
	_reveal()
	await _seconds(1.0)
	_kaya.ground_pound()
	await _seconds(2.5)


## One fairy: Lira jumps and beats her wings, the camera looking up at her.
func _shot_lira_hero() -> void:
	await _room(3)
	_music_off()
	_kaya.visible = false  # her moment alone: his big back stood between her and the camera
	_face(_lira, main.room.get_node("RoomCamera").global_position)
	_track_rc(_lira, 3.6, 2.9, 12.0, -6.0, 0.9, 3.5, 42.0, 0.45)
	_reveal()
	await _seconds(0.4)
	_lira._on_button("jump")
	await _seconds(0.45)
	_lira.flap()
	await _seconds(0.45)
	_lira.flap()
	await _seconds(2.2)


## Her spirit slips out of the cage, through the barred vent, and her body leaps after it.
func _shot_spirit() -> void:
	await _room(0)
	_music_off()
	_lira.send_spirit()
	await _frames(2)
	var sp: Node3D = _lira.spirit
	_track(sp, _off(3.6, 1.6, 1.0), _off(3.0, 1.2, -1.2), 0.4, 3.0, 50.0)
	_reveal()
	var path := [sp.global_position, Vector3(5.2, 0.6, 4.5), Vector3(7.5, 0.6, 4.5)]
	var tw := sp.create_tween()
	tw.tween_property(sp, "global_position", path[1], 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sp, "global_position", path[2], 0.9).set_trans(Tween.TRANS_SINE)
	await _seconds(2.5)
	_lira.jump_to_spirit()
	await _seconds(0.8)


## Kaya pushes the wardrobe along the wall onto the heavy plate.
func _shot_push() -> void:
	await _room(0)
	_music_off()
	_place(_kaya, Vector3(4.5, 0.1, -4.8))
	await _frames(5)
	_rig(_kaya, Vector3(4.5, 0, 8.0))
	_reveal()
	await _walk({_kaya: Vector3(4.5, 0, 8.0)}, 3.2, false)
	_stop()
	await _seconds(0.3)


## Lever pulled with the wardrobe on the plate: the door opens.
func _shot_door() -> void:
	await _room(0)
	_music_off()
	var wardrobe: Node3D = main.room.get_node("Wardrobe")
	var plate: Node3D = main.room.get_node("WardrobePlate")
	wardrobe.global_position = Vector3(plate.global_position.x, wardrobe.global_position.y, plate.global_position.z)
	_place(_lira, Vector3(7.0, 0.1, 2.6))
	await _seconds(0.5)
	var door: Node3D = _mark(main.room.get_node("Door").global_position)
	_rig(_lira, door.global_position)
	_reveal()
	await _seconds(0.3)
	_lira._on_button("use")
	await _seconds(2.7)


## Her spirit's sight shows the runes hidden on the floor tiles.
func _shot_runes() -> void:
	await _room(1)
	_music_off()
	var tile: Node3D = main.room.get_node("TileRuneB")
	_place(_lira, tile.global_position + Vector3(2.5, 0.1, 1.0))
	await _frames(5)
	_lira.send_spirit()
	await _frames(2)
	var sp: Node3D = _lira.spirit
	_track(sp, _off(3.4, 2.4, 1.2), _off(2.8, 2.0, -0.8), 0.0, 3.0, 50.0)
	_reveal()
	var tw := sp.create_tween()
	tw.tween_property(sp, "global_position", tile.global_position + Vector3(-1.0, 0.7, 0.5), 2.6).set_trans(Tween.TRANS_SINE)
	await _seconds(3.0)


## Kaya picks Lira up and throws her.
func _shot_throw() -> void:
	await _room(1)
	_music_off()
	_place(_kaya, Vector3(3.0, 0.1, 2.0))
	var to_cam: Vector3 = main.room.get_node("RoomCamera").global_position - _kaya.global_position
	to_cam.y = 0.0
	var side := to_cam.normalized().cross(Vector3.UP)  # throw across the frame, not away from the camera
	_place(_lira, _kaya.global_position + side * 1.2)
	await _frames(5)
	_face(_kaya, _kaya.global_position + side * 5.0)
	print("RECORD: lifted ", _kaya.lift_nearest())
	_rig(_kaya, _kaya.global_position + side * 5.0)
	_reveal()
	await _seconds(1.0)
	_kaya.throw_held()
	await _seconds(0.5)
	_lira.flap()
	await _seconds(2.0)


## Kaya carries a crate onto a rune tile.
func _shot_crate() -> void:
	await _room(1)
	_music_off()
	var crate: Node3D = main.room.get_node("CrateA")
	_place(_kaya, crate.global_position + Vector3(1.4, 0.1, 0.0))
	await _frames(5)
	_kaya.lift_nearest()
	_rig(_kaya, Vector3(-4.0, 0, 0.3))
	_reveal()
	await _walk({_kaya: Vector3(-4.0, 0, 0.3)}, 2.6, false)
	_stop()
	_kaya.drop_held()
	await _seconds(0.6)


## Page 4: the two doors rise out of the garden (the game's own camera).
func _shot_doors() -> void:
	await _room(3)
	_music_off()
	var page = main.room.get_node("Page")
	page.show()
	_place(_lira, page.global_position + Vector3(0, 0.2, 0.8))
	await _frames(3)
	page.try_use(_lira)
	await _until(func() -> bool: return main.cinematic != null, 3.0)
	await _frames(5)
	main.cinematic.end()
	await _until(func() -> bool: return main.cinematic != null and main.cinematic.get_script() == main.STORY_DOORS, 3.0)
	_reveal()
	await _seconds(6.0)


## Kaya holds the iron gate up, Lira runs under it.
func _shot_brace() -> void:
	await _room(4)
	_music_off()
	_place(_kaya, Vector3(-7.2, 0.1, -2.0))
	_place(_lira, Vector3(-9.0, 0.1, 0.5))
	await _frames(5)
	var gate: Node3D = _mark(main.room.get_node("Gate1").global_position)
	_rig(_lira, Vector3(-2.0, 0, 0.5))
	_reveal()
	_kaya._on_button("action")
	await _seconds(1.6)
	await _walk({_lira: Vector3(-2.0, 0, 0.5)}, 2.2, true)
	_stop()
	await _seconds(0.3)


## Lira rides on Kaya's shoulder and pulls the high lever: the bookcase opens.
func _shot_shoulder() -> void:
	await _room(5)
	_music_off()
	_place(_kaya, Vector3(-1.6, 0.1, -0.8))
	_kaya.rotation.y = -PI / 2
	_place(_lira, Vector3(-1.6, 0.1, 1.4))
	await _frames(20)
	_lira._on_button("gesture")
	await _seconds(0.6)
	_rig(_kaya)
	_reveal()
	await _seconds(0.8)
	_lira._on_button("use")
	await _seconds(2.7)


## The giant walks with the fairy on his shoulder.
func _shot_ride() -> void:
	await _room(5)
	_music_off()
	_place(_kaya, Vector3(-3.0, 0.1, -0.8))
	_place(_lira, Vector3(-3.0, 0.1, 1.2))
	await _frames(20)
	_lira._on_button("gesture")
	await _seconds(0.6)
	var exit: Node3D = main.room.get_node("Exit")
	_rig(_kaya, exit.global_position)
	_reveal()
	await _walk({_kaya: exit.global_position}, 3.5, false)
	_stop()


## Split screen: both players run, each with their own camera.
func _shot_split() -> void:
	await _room(3)
	_music_off()
	_reveal()
	var exit: Node3D = main.room.get_node("Exit")
	var page: Node3D = main.room.get_node("Page")
	await _walk({_kaya: exit.global_position, _lira: page.global_position}, 3.5, true)
	_stop()


## The Wraith King walks after Kaya, the camera low behind him.
func _shot_king() -> void:
	var demon = await _fury()
	var at: Vector3 = demon.global_position
	var fwd: Vector3 = demon._fwd
	var side: Vector3 = fwd.cross(Vector3.UP)
	_place(_lira, at + fwd * 17.0 + side * 3.0 + Vector3.UP * 0.1)
	_place(_kaya, at + fwd * 8.0 - side * 7.0 + Vector3.UP * 0.1)
	await _frames(3)
	demon.chasing = _kaya
	demon._chase_left = 8.0
	_lira.lock_on = true
	_rig(_lira)   # the game's locked-on camera: past Lira at the King, who chases Kaya across the hall
	_reveal()
	await _walk({_kaya: at + fwd * 9.0 + side * 9.0}, 3.5, true)
	_stop()
	await _seconds(0.3)


## Kaya's punch breaks a giant's crystal; Lira's light breaks a fairy's.
func _shot_crystal() -> void:
	await _room(6)
	_music_off()
	var demon = main.room.get_node("Demon")
	await _until(func() -> bool: return demon.fighting(), 10.0)
	var giant: Node3D = main.room.get_node("CrystalFloor")
	_place(_kaya, giant.global_position + Vector3(0, 0.1, 2.2))
	await _frames(3)
	_kaya.look_at(Vector3(giant.global_position.x, _kaya.global_position.y, giant.global_position.z), Vector3.UP)
	_rig(_kaya, giant.global_position)
	_reveal()
	await _seconds(0.4)
	_kaya._on_button("attack")
	await _seconds(0.6)
	giant.smash()
	await _seconds(1.6)


## Lira shoots light at the King from afar, locked on.
func _shot_bolts() -> void:
	var demon = await _fury()
	_place(_lira, demon.global_position + Vector3(4.0, 0.1, 21.0))
	_place(_kaya, demon.global_position + Vector3(-6.0, 0.1, 6.0))
	await _frames(3)
	_lira.look_at(Vector3(demon.global_position.x, _lira.global_position.y, demon.global_position.z), Vector3.UP)
	_lira.lock_on = true
	_rig(_lira)
	_reveal()
	for i in 5:
		_heal()
		_lira._attack_wait = 0.0
		_lira._on_button("attack")
		await _seconds(0.65)
	await _seconds(0.3)


## Kaya punches the King up close: right, left, right, clap.
func _shot_punch() -> void:
	var demon = await _fury()
	demon._gen += 1   # he stands still for the camera
	_place(_kaya, demon.global_position + demon._fwd * 3.6 + Vector3.UP * 0.1)
	_place(_lira, demon.global_position + Vector3(8.0, 0.1, 10.0))
	await _frames(3)
	var at: Vector3 = demon.global_position
	_kaya.look_at(Vector3(at.x, _kaya.global_position.y, at.z), Vector3.UP)
	_kaya.lock_on = true
	_rig(_kaya)
	_reveal()
	for i in 4:
		_heal()
		_kaya._attack_wait = 0.0
		_kaya._on_button("attack")
		await _seconds(0.75)
	await _seconds(0.5)


## The King's kick: a red circle, then the blow.
func _shot_kick() -> void:
	var demon = await _fury()
	demon._gen += 1
	_place(_kaya, demon.global_position + demon._fwd * 3.5 + Vector3.UP * 0.1)
	_place(_lira, demon.global_position + demon._fwd * 13.0 + demon._fwd.cross(Vector3.UP) * 5.0 + Vector3.UP * 0.1)
	await _frames(3)
	_lira.lock_on = true
	_rig(_lira)
	_reveal()
	demon._kick(demon._gen, _kaya)
	await _seconds(3.0)


## The sword comes down into its circle.
func _shot_swing() -> void:
	var demon = await _fury()
	demon._gen += 1
	_place(_kaya, demon.global_position + demon._fwd * 8.0 + Vector3.UP * 0.1)
	_place(_lira, demon.global_position + demon._fwd * 9.0 + demon._fwd.cross(Vector3.UP) * 4.0 + Vector3.UP * 0.1)
	await _frames(3)
	var side: Vector3 = demon._fwd.cross(Vector3.UP)
	_track(demon, demon._fwd * 17.0 - side * 8.0 + Vector3.UP * 3.0, demon._fwd * 15.0 - side * 5.0 + Vector3.UP * 2.5, 4.0, 4.5, 50.0)
	_reveal()
	demon._swing_down(demon._gen)
	for i in 120:
		_heal()
		await _frames(1)
	await _seconds(1.0)


## Together: the light comet into his heart.
func _shot_comet() -> void:
	var demon = await _fury()
	demon.damage(demon.hp)
	await _seconds(2.5)
	var heart: Vector3 = demon.heart_point()
	var front := Vector3(heart.x, 0.2, heart.z + 5.0)
	_place(_kaya, front)
	_place(_lira, front + Vector3(1.5, 0, 0))
	await _frames(5)
	_lira._on_button("gesture")
	await _seconds(1.2)
	_track(demon, demon._fwd * 15.0 + demon._fwd.cross(Vector3.UP) * 6.0 + Vector3.UP * 2.0,
			demon._fwd * 12.0 + demon._fwd.cross(Vector3.UP) * 3.0 + Vector3.UP * 3.0, 5.0, 7.0, 55.0)
	_reveal()
	await _seconds(0.3)
	_lira._on_button("gesture")
	_kaya._on_button("gesture")
	await _seconds(7.0)


## Lira runs and flies: a jump and four wing beats across the garden (the game's camera behind her).
func _shot_fly() -> void:
	await _room(3)
	_music_off()
	var exit: Node3D = main.room.get_node("Exit")
	_rig(_lira, exit.global_position)
	_reveal()
	_walk({_lira: exit.global_position}, 3.0, true)
	await _seconds(0.25)
	_lira._on_button("jump")
	for i in 4:
		await _seconds(0.4)
		_lira.flap()
	await _seconds(1.4)
	_stop()


## Kaya runs and stamps the ground (the game's camera behind him).
func _shot_stomp() -> void:
	await _room(3)
	_music_off()
	var exit: Node3D = main.room.get_node("Exit")
	_rig(_kaya, exit.global_position)
	_reveal()
	_walk({_kaya: exit.global_position}, 1.1, true)
	await _seconds(1.2)
	_stop()
	_kaya.ground_pound()
	await _seconds(1.6)


## The end of a page: the paper burns away to black (as the story scenes do).
func _shot_burn() -> void:
	await _room(1)
	_clean = false
	_music_off()
	var page = main.room.get_node("Page")
	page.show()
	_place(_lira, page.global_position + Vector3(0, 0.2, 0.8))
	await _frames(3)
	page.try_use(_lira)
	await _until(func() -> bool: return main.cinematic != null, 3.0)
	var cine = main.cinematic
	await _frames(2)
	_hush.append(cine._voice)
	_reveal()
	await _seconds(2.6)
	cine.hold_black = true
	cine._burn_away()
	await _seconds(2.4)


## The logo on black, as on the title screen, with drifting stars and the line under it.
func _shot_logo() -> void:
	_music_off()
	var layer := CanvasLayer.new()
	layer.layer = 120
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var stars := CPUParticles2D.new()
	stars.texture = load("res://ui/icons/star.png")
	stars.amount = 70
	stars.lifetime = 3.0
	stars.preprocess = 3.0
	stars.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	stars.emission_rect_extents = Vector2(760, 300)
	stars.position = Vector2(960, 470)
	stars.gravity = Vector2(0, -12)
	stars.scale_amount_min = 0.06
	stars.scale_amount_max = 0.22
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 0.9, 1.0, 0.0))
	ramp.add_point(0.5, Color(1.0, 0.85, 0.5, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.55, 0.9, 1.0, 0.0))
	stars.color_ramp = ramp
	stars.modulate.a = 0.0
	layer.add_child(stars)
	var logo := TextureRect.new()
	logo.texture = load("res://ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(1300, 600)
	logo.position = Vector2(310, 150)
	logo.pivot_offset = logo.size / 2.0
	logo.scale = Vector2(1.12, 1.12)
	logo.modulate.a = 0.0
	layer.add_child(logo)
	var font := FontVariation.new()
	font.base_font = load("res://ui/fonts/EBGaramond.ttf")
	font.variation_opentype = {"wght": 600}
	font.spacing_glyph = 6
	var line := Label.new()
	line.text = "İKİ KİŞİLİK BİR MACERA"
	line.add_theme_font_override("font", font)
	line.add_theme_font_size_override("font_size", 44)
	line.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.size = Vector2(1920, 60)
	line.position = Vector2(0, 790)
	line.modulate.a = 0.0
	layer.add_child(line)
	var credit := Label.new()
	credit.text = "Marajel Takımı  ·  HKU Game Jam 2026"
	credit.add_theme_font_override("font", font)
	credit.add_theme_font_size_override("font_size", 30)
	credit.add_theme_color_override("font_color", Color(0.75, 0.82, 0.95))
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.size = Vector2(1920, 40)
	credit.position = Vector2(0, 880)
	credit.modulate.a = 0.0
	layer.add_child(credit)
	_reveal()
	await _seconds(0.5)
	var tw := logo.create_tween().set_parallel()
	tw.tween_property(logo, "modulate:a", 1.0, 1.2)
	tw.tween_property(logo, "scale", Vector2.ONE, 6.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(stars, "modulate:a", 1.0, 2.0)
	await _seconds(1.6)
	line.create_tween().tween_property(line, "modulate:a", 1.0, 1.0)
	await _seconds(0.8)
	credit.create_tween().tween_property(credit, "modulate:a", 1.0, 1.0)
	await _seconds(5.0)


# --- setting up --------------------------------------------------------------------------------------

func _room(index: int) -> void:
	main.start_game(index)
	await _until(func() -> bool: return main.room != null and main.room_index == index, 10.0)
	await _seconds(1.2)
	_kaya = main.room.get_node("Kaya")
	_lira = main.room.get_node("Lira")
	_clean = true


## Room 7 with the six crystals broken: the fury phase, players safe.
func _fury():
	await _room(6)
	_music_off()
	var demon = main.room.get_node("Demon")
	await _until(func() -> bool: return demon.fighting(), 10.0)
	for c in ["CrystalFloor", "CrystalGiant", "CrystalHigh", "CrystalBars", "CrystalPerch", "CrystalPedestal"]:
		main.room.get_node(c).smash()
	await _seconds(1.5)
	return demon


func _music_off() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), true)


func _hide_ui() -> void:
	for layer: CanvasLayer in root.find_children("*", "CanvasLayer", true, false):
		if layer != _black.get_parent() and layer != main._screens and layer.layer < 120:
			layer.visible = false
	if main.room:
		for g in main.room.find_children("*", "Node3D", false, false):
			if g.get_script() == load("res://scenes/parts/guide.gd"):
				for p in g._prompts.values():
					p.visible = false
				g.visible = false


## A camera offset: `back` metres toward the room's own camera (so no wall is in the way), `up`, `side`.
func _off(back: float, up: float, side: float) -> Vector3:
	var rc: Node3D = main.room.get_node("RoomCamera")
	var dir: Vector3 = rc.global_position - (_kaya.global_position if _kaya else Vector3.ZERO)
	dir.y = 0.0
	dir = dir.normalized()
	return dir * back + Vector3.UP * up + dir.cross(Vector3.UP) * side


## A camera on the line from `subject` to the room's own camera (that view is always clear of walls),
## `d_a` -> `d_b` metres out, turning `yaw_a` -> `yaw_b` degrees around it; `low` < 1 flattens the angle.
func _track_rc(subject: Node3D, d_a: float, d_b: float, yaw_a: float, yaw_b: float, look_h: float, seconds: float,
		fov: float, low := 0.7) -> void:
	var rc: Node3D = main.room.get_node("RoomCamera")
	var dir: Vector3 = rc.global_position - subject.global_position
	dir.y *= low
	dir = dir.normalized()
	_track(subject, dir.rotated(Vector3.UP, deg_to_rad(yaw_a)) * d_a, dir.rotated(Vector3.UP, deg_to_rad(yaw_b)) * d_b,
			look_h, seconds, fov)


## The game's own split-screen camera (camera_rig.gd), full screen: behind `p`, kept clear of walls by the
## rig itself; turned to look toward `toward` if given.
func _rig(p: Node3D, toward := Vector3.INF) -> void:
	var rig := preload("res://scripts/camera_rig.gd").new()
	rig.target = p
	main.room.add_child(rig)
	if toward != Vector3.INF:
		var to := toward - p.global_position
		rig.yaw = atan2(-to.x, -to.z)
	_subject = null


## The room's own camera angle, `k_a` -> `k_b` of the way out to it: high above the furniture, always clear.
func _track_high(subject: Node3D, k_a: float, k_b: float, look_h: float, seconds: float, fov: float) -> void:
	var off: Vector3 = main.room.get_node("RoomCamera").global_position - subject.global_position
	_track(subject, off * k_a, off * k_b, look_h, seconds, fov)


## Turns a player to look at `at` (the same angle player.gd turns them by).
func _face(p: Node3D, at: Vector3) -> void:
	var to := at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)


## A still point to aim at (a door that moves would drag the camera with it).
func _mark(at: Vector3) -> Node3D:
	var m := Node3D.new()
	main.room.add_child(m)
	m.global_position = at
	return m


## Over the shoulder of `who`, looking at `at`.
func _behind(who: Node3D, at: Node3D, back: float, up: float, side: float) -> Vector3:
	var dir: Vector3 = who.global_position - at.global_position
	dir.y = 0.0
	dir = dir.normalized()
	return dir * back + Vector3.UP * up + dir.cross(Vector3.UP) * side


func _track(subject: Node3D, off_a: Vector3, off_b: Vector3, look_h: float, seconds: float, fov: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		_cam = Camera3D.new()
		main.room.add_child(_cam)
	_cam.fov = fov
	var rc := main.room.get_node_or_null("RoomCamera") as Camera3D
	if rc:
		_cam.cull_mask = rc.cull_mask  # the room's front walls and curtains (layer 2) stay hidden, as in play
	_subject = subject
	_off_a = off_a
	_off_b = off_b
	_look_h = look_h
	_cam_len = seconds
	_cam_t = 0.0
	_cam.global_position = subject.global_position + off_a
	_cam.look_at(subject.global_position + Vector3.UP * look_h, Vector3.UP)
	_cam.make_current()


func _reveal() -> void:
	_black.color.a = 0.0
	print("RECORD: action %.3f" % _now())


func _now() -> float:
	return (Engine.get_frames_drawn() - _start_frame) / FPS


func _place(p, at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO


func _heal() -> void:
	for p in [_kaya, _lira]:
		if p.hp < p.max_hp and p._hurt_left <= 0.0:
			p.hp = p.max_hp
			p.health_changed.emit(p.hp, p.max_hp)


# --- walking with a fake stick (as tools/record_demo.gd) -----------------------------------------------

func _walk(targets: Dictionary, seconds: float, run: bool, done := Callable()) -> void:
	var t := 0.0
	while t < seconds:
		await physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		var arrived := true
		for p in targets:
			if not _steer(p, targets[p], run):
				arrived = false
		if arrived or (done.is_valid() and done.call()):
			return


func _steer(p, target: Vector3, run: bool) -> bool:
	var d := Vector3(target.x - p.global_position.x, 0.0, target.z - p.global_position.z)
	var stick := Vector2.ZERO
	var arrived := d.length() < 0.5
	if not arrived:
		var local := d.normalized().rotated(Vector3.UP, -p.view_yaw)
		stick = Vector2(local.x, local.z)
	_axis(p.device, JOY_AXIS_LEFT_X, stick.x)
	_axis(p.device, JOY_AXIS_LEFT_Y, stick.y)
	_axis(p.device, JOY_AXIS_TRIGGER_RIGHT, 1.0 if run and not arrived else 0.0)
	return arrived


func _stop() -> void:
	for p in [_kaya, _lira]:
		if p and is_instance_valid(p):
			_steer(p, p.global_position, false)


func _axis(device: int, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


# --- black, time ---------------------------------------------------------------------------------------

func _build_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 128
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(layer)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_black)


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
