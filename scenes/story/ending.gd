extends Node
## The ending, after the Demon falls (scripts/main.gd play_ending):
##   "Beş yıl sonra…" on black
##   a cozy hut at dinner time, sunlight through the window: Lira calls "Yemek hazır, canım!", Kaya answers
##     "Geliyorum, aşkım!" and comes in with their little Mage son on his shoulder; then the three of them eat at
##     the table; the boy floats an apple over to his mother with magic and they laugh
##   the town: giants and fairies side by side (giant houses and mushroom houses), a tavern where they toast
##     together, baby Mages playing in a meadow (their son among them)
##   the sky: the storyteller (the intro's narrator) ends the story; "SON"
## Everything is built here in code from the game's own models (Kaya, Lira) and the Poly Haven art. The characters
## keep their animations; bones are aimed on top of them for sitting, carrying, toasting, waving and laughing.
## Skip: Esc / Enter / Space / Cross / Options. `finished` when it is over.

signal finished

const VOICE := "res://audio/voice/ending/%s.ogg"
const FONT := "res://ui/fonts/EBGaramond.ttf"
const KAYA := "res://scenes/characters/kaya.glb"
const NOX := "res://scenes/characters/nox.glb"
const PH := "res://art/environment/polyhaven/"
const GIANT := 1.634         ## Kaya's model scale in the game (about 4.4 m)
const KID := 0.8             ## a 4-year-old Mage (about 2.2 m beside his giant father)
const SLIM := 0.6           ## the Mages are human-shaped: Kaya's model, much narrower than a giant
const TABLE_TOP := 1.91
const LIRA_SEAT := Vector3(0.95, TABLE_TOP, -1.05)  ## her little chair on the table
const LIRA_FACE := 2.2                               ## towards the boy and the room
const WHO_COLOR := {"Kaya": "#ffb873", "Lira": "#8cccff"}
const LINES := {
	"years": ["Beş yıl sonra…", "Five years later…"],
	"E_LIRA": ["Lira", "Yemek hazır, canım!", "Dinner is ready, honey!"],
	"E_KAYA": ["Kaya", "Geliyorum, aşkım!", "I'm coming, babe!"],
	"E_NARRATOR": ["", "O günden beri… devler ve periler, sonsuza dek barış ve uyum içinde, birlikte yaşadılar.",
			"Since then… giants and fairies lived together in peace and harmony, forever."],
	"end": ["SON", "THE END"],
}
## Bones in parent-first order, so an aimed parent moves its children before they are aimed.
const ORDER := ["hips", "chest", "head_2", "head", "upperarm_L", "forearm_L", "upperarm_R", "forearm_R",
		"thigh_L", "shin_L", "thigh_R", "shin_R"]
const SIT := {"thigh_L": [Vector3(-0.08, -0.12, -1.0), 1.0], "thigh_R": [Vector3(0.08, -0.12, -1.0), 1.0],
		"shin_L": [Vector3(0, -1.0, 0.12), 1.0], "shin_R": [Vector3(0, -1.0, 0.12), 1.0]}
## Kaya's rig has its root bone turned half round: in a bone's own space (BoneAttachment3D) left/right and
## front/back are swapped against the model. FLIP turns a model-space offset into bone space.
const FLIP := Vector3(-1, 1, -1)
const BEARD := ["beard", "braid0", "braid1", "braid2", "braid3", "braid_ring", "braid_tip", "moust1", "moust-1"]

@export var only := ""       ## for test renders: play one part ("kitchen", "town", "tavern", "meadow")

var _done := false
var _set: Node3D
var _cam: Camera3D
var _ui: CanvasLayer
var _fade: ColorRect
var _title: Label
var _sub: RichTextLabel
var _voice: AudioStreamPlayer
var _figs: Array = []        ## posed characters (see _fig)
var _font: FontFile
var _time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_font = load(FONT)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_voice)
	_build_ui()
	_run()


func _run() -> void:
	if only == "":
		await _years()
	for part in ["kitchen", "town", "tavern", "meadow"]:
		if _done:
			return
		if only == "" or only == part:
			await call("_" + part)
	_finish()


## Ends at once (skipped, or the game left the ending).
func end() -> void:
	_finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip := event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	Sound.loops_off()
	_voice.stop()
	finished.emit()
	queue_free()


func _wait(seconds: float) -> bool:
	if _done:
		return true
	await get_tree().create_timer(seconds, true, false, true).timeout
	return _done


func _process(delta: float) -> void:
	_time += delta
	for f in _figs:
		if not is_instance_valid(f.model):
			continue
		f.ap.advance(delta * f.speed)
		_pose(f, delta)


# ---------------------------------------------------------------- the story

func _years() -> void:
	_fade.color.a = 1.0
	_title.text = LINES.years[_en()]
	_title.add_theme_font_size_override("font_size", 64)
	var t := create_tween()
	t.tween_property(_title, "modulate:a", 1.0, 0.9).from(0.0)
	t.tween_interval(1.6)
	t.tween_property(_title, "modulate:a", 0.0, 0.8)
	await _wait(3.3)


## The hut: dinner is ready.
func _kitchen() -> void:
	Sound.music("villa")
	_new_set(Color(0.05, 0.035, 0.03), Color(0.62, 0.48, 0.36), 1.0)
	_hut()
	Sound.loop_on("ending_fire", "fire_crackle_loop", -14.0)
	Sound.loop_on("ending_house", "amb_house_loop", -20.0)
	var lira := _fairy(Vector3(1.1, TABLE_TOP + 0.75, -0.35), deg_to_rad(-112.0), Color(1, 1, 1))   # facing the door
	_play(lira, "flap")
	var hover: Tween = lira.model.create_tween().set_loops(8).set_trans(Tween.TRANS_SINE)
	hover.tween_property(lira.model, "position:y", TABLE_TOP + 0.88, 0.9)
	hover.tween_property(lira.model, "position:y", TABLE_TOP + 0.7, 0.9)
	# 1. The table in the sun.
	_fade_to(0.0, 1.2)
	_move_cam(Vector3(-5.0, 3.4, 3.4), Vector3(-0.8, 2.2, -1.8), Vector3(-2.6, 3.1, 3.9), Vector3(0.6, 2.2, -1.4), 3.4, 46.0)
	if await _wait(3.0):
		return
	# Lira calls towards the door.
	_move_cam(Vector3(2.7, 3.15, 1.2), Vector3(1.1, 3.0, -0.4), Vector3(2.45, 3.1, 0.95), Vector3(1.1, 3.0, -0.4), 2.6, 40.0)
	if await _wait(0.4):
		return
	await _say("E_LIRA")
	if await _wait(0.6):
		return
	# 2. The doorway; Kaya answers from the hall and comes.
	_move_cam(Vector3(1.6, 3.2, 5.2), Vector3(9.5, 3.0, 3.0), Vector3(2.2, 3.2, 5.0), Vector3(9.5, 3.0, 3.2), 4.6, 46.0)
	await _say("E_KAYA")
	var kaya := _giant(Vector3(13.5, 0, 3.25), PI / 2, Color(), Color())   # facing -x: into the kitchen
	var son := _son()
	_carry(kaya, son)
	var spark := _hand_glow(son, "R", 0.6)      # a little light in his waving hand
	_play(kaya, "walk")
	for i in 4:
		var stomp := func() -> void:
			if not _done:
				Sound.play("giant_stomp", -10.0 + i * 2.0)
		get_tree().create_timer(0.35 + i * 0.55, true, false, true).timeout.connect(stomp)
	if await _wait(0.4):
		return
	var walk := create_tween()
	walk.tween_property(kaya.model, "position", Vector3(5.4, 0, 2.6), 3.6)
	walk.tween_callback(func() -> void: _play(kaya, "idle", 0.4))
	_wave(son, true)
	if await _wait(1.0):
		return
	_move_cam(Vector3(-1.2, 3.4, 7.0), Vector3(7.0, 3.4, 2.4), Vector3(-0.4, 3.3, 6.6), Vector3(5.2, 3.2, 1.6), 3.4, 50.0)
	lira.model.rotation.y = deg_to_rad(-80.0)
	if await _wait(3.0):
		return
	# 3. At the table together.
	await _fade_to(1.0, 0.35)
	if _done:
		return
	hover.kill()
	_wave(son, false)
	if is_instance_valid(spark):
		spark.get_parent().queue_free()
	son.model.get_parent().remove_child(son.model)
	_set.add_child(son.model)
	son.model.scale = _kid_scale(KID)
	son.model.position = Vector3(-2.95, 1.3 - KID, -1.55)
	son.model.rotation = Vector3(0, -PI / 2, 0)
	son.aims = SIT.duplicate(true)
	kaya.aims.clear()
	kaya.aims.merge(SIT.duplicate(true))
	kaya.model.position = Vector3(-0.5, 1.14 - GIANT, -3.3)
	kaya.model.rotation.y = PI
	_play(kaya, "idle")
	lira.model.position = LIRA_SEAT + Vector3(0, 0.29 - 0.3, 0)
	lira.model.rotation.y = LIRA_FACE
	lira.aims = SIT.duplicate(true)
	_play(lira, "idle")
	var leg := _drumstick(kaya)
	_fade_to(0.0, 0.45)
	_move_cam(Vector3(-0.9, 3.1, 4.2), Vector3(-0.8, 2.7, -1.9), Vector3(-0.8, 2.95, 3.2), Vector3(-0.8, 2.65, -1.9), 9.0, 48.0)
	# Kaya eats.
	_arm(kaya, "R", Vector3(0.75, 0.05, -0.65), Vector3(-0.55, 0.8, -0.25), 0.5)
	if await _wait(1.1):
		return
	_arm(kaya, "R", Vector3(0.35, -0.6, -0.6), Vector3(0.0, -0.2, -1.0), 0.5)
	if await _wait(0.6):
		return
	# The boy lifts an apple with magic and sends it to his mother.
	_move_cam(Vector3(2.7, 2.85, 0.9), Vector3(0.6, 2.35, -1.3), Vector3(2.4, 2.8, 0.6), Vector3(0.7, 2.4, -1.3), 2.6, 46.0)
	_arm(son, "R", Vector3(0.2, 0.3, -1.0), Vector3(0.0, 0.6, -1.0), 0.4)
	var power := _hand_glow(son, "R", 0.9)
	var apple := _float_apple(Vector3(0.85, TABLE_TOP + 0.24, -2.25), LIRA_SEAT + Vector3(-0.15, 0.62, 0.15))
	Sound.play("story_magic", -8.0)
	if await _wait(1.9):
		return
	# Everyone laughs.
	_move_cam(Vector3(-0.6, 3.0, 3.6), Vector3(-0.6, 2.7, -1.8), Vector3(-0.5, 2.95, 3.0), Vector3(-0.5, 2.7, -1.8), 4.0, 48.0)
	_arm(son, "R", Vector3(0.3, -1.0, -0.1), Vector3(0.1, -1.0, -0.2), 0.4)
	if is_instance_valid(power):
		power.get_parent().queue_free()
	_voice_line("E_LIRA_LAUGH")
	lira.laugh = 1.6
	son.laugh = 2.2
	if await _wait(0.5):
		return
	var k := AudioStreamPlayer.new()
	k.stream = load(VOICE % "E_KAYA_LAUGH")
	k.bus = _voice.bus
	add_child(k)
	k.play()
	kaya.laugh = 2.4
	_arm(kaya, "R", Vector3(0.35, -0.6, -0.6), Vector3(0.0, -0.2, -1.0), 0.3)
	if await _wait(2.6):
		return
	if is_instance_valid(apple):
		apple.queue_free()
	if is_instance_valid(leg):
		leg.queue_free()
	await _fade_to(1.0, 0.7)
	Sound.loop_off("ending_fire")
	Sound.loop_off("ending_house")


## The town square: giant houses and mushroom houses, giants walking, fairies flying around them.
func _town() -> void:
	Sound.music("ending")
	_new_set(Color(0.55, 0.7, 0.9), Color(0.75, 0.75, 0.8), 0.7, true)
	_square()
	var walkers := [
		[Vector3(-11, 0, 0.5), Vector3(-1.5, 0, 1.5), Color(0.24, 0.4, 0.72), Color(0.55, 0.55, 0.55)],
		[Vector3(12, 0, -3.0), Vector3(3.5, 0, -3.5), Color(0.72, 0.28, 0.2), Color(0.12, 0.1, 0.08)],
	]
	for w in walkers:
		var g := _giant(w[0], _face(w[0], w[1]), w[2], w[3], GIANT * randf_range(0.92, 1.05))
		_play(g, "walk")
		create_tween().tween_property(g.model, "position", w[1], 6.0)
		var buddy := _fairy(w[0] + Vector3(0.6, 3.4, 1.4), _face(w[0], w[1]), Color(1.0, 0.75, 0.85), 1.6)
		_play(buddy, "flap")
		create_tween().tween_property(buddy.model, "position", w[1] + Vector3(0.9, 3.2, 1.4), 6.0)
	var stander := _giant(Vector3(4.5, 0, -5.5), deg_to_rad(20), Color(0.75, 0.6, 0.22), Color(0.6, 0.3, 0.1))
	_play(stander, "idle")
	var friend := _fairy(Vector3(0, 0, 0), 0.0, Color(0.7, 1.0, 0.75))
	_ride(stander, friend)
	_wave(stander, true, "L")
	for i in 4:
		var f := _fairy(Vector3([-4.0, -1.0, 2.5, 5.0][i], [2.6, 4.2, 3.0, 4.6][i], [5.5, 3.5, 4.5, 2.0][i]), randf() * TAU,
				[Color(0.85, 0.75, 1.0), Color(1.0, 0.95, 0.6), Color(0.7, 0.9, 1.0), Color(1.0, 0.8, 0.7)][i], 1.6)
		_play(f, "flap")
		_circle(f.model, f.model.position, randf_range(0.8, 1.6), randf_range(3.0, 5.0))
	_fade_to(0.0, 0.8)
	_move_cam(Vector3(-6.5, 3.2, 14.0), Vector3(0.0, 3.4, 0), Vector3(-1.5, 3.6, 13.0), Vector3(2.5, 3.5, -1.0), 5.2, 52.0)
	if await _wait(4.6):
		return
	await _fade_to(1.0, 0.5)


## The tavern: giants and fairies toast together.
func _tavern() -> void:
	_new_set(Color(0.04, 0.025, 0.02), Color(0.45, 0.3, 0.2), 0.5)
	_tavern_room()
	Sound.play("end_tavern", -2.0)
	var giants := []
	for g in [[Vector3(-1.4, 1.14 - GIANT, -3.1), Color(0.3, 0.5, 0.3), Color(0.4, 0.25, 0.1)],
			[Vector3(1.6, 1.14 - GIANT, -3.1), Color(0.5, 0.25, 0.45), Color(0.75, 0.75, 0.72)]]:
		var giant := _giant(g[0], PI, g[1], g[2])
		giant.aims.merge(SIT.duplicate(true))
		_play(giant, "idle")
		_goblet(giant)
		giants.append(giant)
	var fairies := []
	for i in 3:
		var at := Vector3(-1.6 + i * 1.6, TABLE_TOP + 0.02 - 0.3, -0.6)   # on the table's edge, legs over it
		var f := _fairy(at, PI + deg_to_rad([10, 0, -10][i]), [Color(1.0, 0.8, 0.9), Color(0.8, 0.95, 1.0), Color(1.0, 1.0, 0.75)][i])
		f.aims = SIT.duplicate(true)
		_play(f, "idle")
		fairies.append(f)
	var dancer := _fairy(Vector3(0.2, TABLE_TOP + 1.4, -1.4), PI, Color(0.9, 0.8, 1.0))
	_play(dancer, "flap")
	_circle(dancer.model, dancer.model.position, 0.6, 2.4)
	_fade_to(0.0, 0.6)
	_move_cam(Vector3(1.4, 3.3, 7.6), Vector3(0.0, 3.0, -2.0), Vector3(0.9, 3.2, 6.4), Vector3(0.0, 3.1, -2.0), 4.8, 50.0)
	if await _wait(1.2):
		return
	for i in giants.size():      # the toast, towards each other, with the clink in end_tavern at 1.6 s
		var s := 1.0 if i == 0 else -1.0
		_arm(giants[i], "R", Vector3(0.45, 0.55, -0.7), Vector3(-0.3 * s, 1.0, -0.45), 0.35)
	for f in fairies:
		_arm(f, "R", Vector3(0.3, 0.9, -0.3), Vector3(0.0, 1.0, -0.2), 0.35)
	if await _wait(1.0):
		return
	for g in giants:
		g.laugh = 2.0
	for f in fairies:
		f.laugh = 2.0
	if await _wait(2.1):
		return
	await _fade_to(1.0, 0.5)


## The meadow: little Mages play with their powers (their son among them): a magic circle, light in their hands,
## orbs, one of them rises into the air in a beam of light; then up into the sky for the last words.
func _meadow() -> void:
	_new_set(Color(0.5, 0.7, 0.95), Color(0.75, 0.8, 0.8), 0.75, true)
	_field()
	Sound.play("end_kids", -4.0)
	Sound.loop_on("ending_birds", "amb_greenhouse_loop", -16.0)
	var orb := _glow_ball(Vector3(0, 1.8, 0))
	_magic_circle(Vector3(0, 0.04, 0), 3.6, Color(0.75, 0.65, 1.0))
	for k in 5:   # orbs circling the big one
		var small := _sphere(0.15, _glow_mat([Color(1, 0.5, 0.5), Color(0.5, 1, 0.6), Color(0.5, 0.7, 1), Color(1, 0.9, 0.4), Color(0.9, 0.5, 1)][k], 5.0), Vector3.ZERO)
		_circle(small, Vector3(0, 2.4, 0), 1.0 + k * 0.12, 2.0 + k * 0.35)
	var kids := []
	var looks := [[Color(0.45, 0.2, 0.7), Color(0.35, 0.25, 0.6)], [Color(0.2, 0.45, 0.8), Color(0.75, 0.55, 0.2)],
			[Color(0.8, 0.3, 0.35), Color(0.3, 0.55, 0.35)], [Color(0.2, 0.6, 0.5), Color(0.8, 0.75, 0.3)],
			[Color(0.85, 0.6, 0.2), Color(0.45, 0.3, 0.6)]]
	for i in looks.size():
		var a := TAU * i / looks.size()
		var kid := _kid(Vector3(cos(a) * 2.6, 0, sin(a) * 2.6), 0.0, looks[i][0], looks[i][1]) if i > 0 else _son()
		if i == 0:
			_set.add_child(kid.model)
			kid.model.position = Vector3(2.6, 0, 0)
		_play(kid, "run", 0.2, 0.8)
		_run_circle(kid.model, 2.6, a, 5.5)
		_hand_glow(kid, "R")
		kids.append(kid)
	# One rises into the air with both hands full of light, and a beam shoots up.
	var at := Vector3(1.4, 0, -4.2)          # behind the circle, facing the camera
	var flyer := _kid(at, _face(at, Vector3(-6.5, 0, 7.5)), Color(0.95, 0.85, 0.3), Color(0.25, 0.4, 0.75))
	_play(flyer, "idle")
	_arm(flyer, "R", Vector3(0.5, 0.9, -0.2), Vector3(0.2, 1.0, -0.1), 0.6)
	_arm(flyer, "L", Vector3(-0.5, 0.9, -0.2), Vector3(-0.2, 1.0, -0.1), 0.6)
	_hand_glow(flyer, "R", 1.3)
	_hand_glow(flyer, "L", 1.3)
	var lift := create_tween().set_trans(Tween.TRANS_SINE)
	lift.tween_interval(0.6)
	lift.tween_property(flyer.model, "position:y", 1.7, 1.6)
	lift.tween_callback(func() -> void:
		if not _done:
			_beam(at, Color(1.0, 0.9, 0.5))
			Sound.play("story_magic", -6.0))
	_fade_to(0.0, 0.7)
	_move_cam(Vector3(-6.5, 2.6, 7.5), Vector3(0, 1.2, 0), Vector3(-4.5, 2.4, 6.4), Vector3(0, 1.4, 0), 4.6, 50.0)
	if await _wait(4.4):
		return
	# Up into the sky; the storyteller ends the story.
	var up := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var from_look := Vector3(0, 1.4, 0)
	var tilt := func(v: float) -> void:
		if is_instance_valid(_cam):
			_cam.look_at_from_position(Vector3(-4.5, 2.4 + v * 1.5, 6.4), from_look.lerp(Vector3(6.0, 34.0, -30.0), v))
	up.tween_method(tilt, 0.0, 1.0, 3.2)
	if await _wait(1.0):
		return
	await _say("E_NARRATOR", 0.0, true)
	if await _wait(1.0):
		return
	_sub.visible = false
	var white := create_tween()
	_fade.color = Color(1.0, 0.96, 0.86, _fade.color.a)
	white.tween_property(_fade, "color:a", 1.0, 1.4)
	if await _wait(1.5):
		return
	Sound.loop_off("ending_birds")
	_title.text = LINES.end[_en()]
	_title.add_theme_font_size_override("font_size", 150)
	_title.add_theme_color_override("font_color", Color("#7a5320"))
	_title.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0))
	var son := create_tween()
	son.tween_property(_title, "modulate:a", 1.0, 1.0).from(0.0)
	await _wait(2.8)
	if is_instance_valid(orb):
		orb.queue_free()


# ---------------------------------------------------------------- the sets

func _new_set(bg: Color, ambient: Color, ambient_energy: float, sky := false) -> void:
	if _set:
		_set.queue_free()
	_figs.clear()
	_set = Node3D.new()
	_set.name = "EndingSet"
	add_child(_set)
	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 45.0
	_cam.far = 400.0
	_set.add_child(_cam)
	var env := Environment.new()
	if sky:
		var s := Sky.new()
		var m := ProceduralSkyMaterial.new()
		m.sky_top_color = Color(0.32, 0.55, 0.88)
		m.sky_horizon_color = Color(0.95, 0.85, 0.72)
		m.ground_horizon_color = Color(0.75, 0.7, 0.6)
		m.ground_bottom_color = Color(0.3, 0.35, 0.25)
		m.sun_angle_max = 20.0
		s.sky_material = m
		env.background_mode = Environment.BG_SKY
		env.sky = s
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	var we := WorldEnvironment.new()
	we.environment = env
	_set.add_child(we)


## The hut's kitchen, giant-sized: the window with the afternoon sun at the back, the hearth on the left,
## the door to the hall on the right, the table with dinner in the middle.
func _hut() -> void:
	var planks := _tex("dark_wooden_planks", 0.35)
	planks.albedo_color = Color(1.7, 1.45, 1.2)      # a lighter, honey-coloured log cabin
	var floor_m := _tex("old_wooden_floor_03", 0.3)
	var stone := _tex("castle_wall_varriation", 0.45)
	var light_wood := _mat(Color(0.55, 0.38, 0.22), 0.7)
	_box(Vector3(22, 0.2, 18), floor_m, Vector3(0, -0.1, 0))
	_box(Vector3(22, 0.4, 18), planks, Vector3(0, 9.7, 0))
	for x in [-7.0, -2.5, 2.0, 6.5]:
		_box(Vector3(0.5, 0.6, 18), light_wood, Vector3(x, 9.2, 0))
	# back wall with the window
	_box(Vector3(6.0, 9.5, 0.4), planks, Vector3(-7.5, 4.75, -7))
	_box(Vector3(11.0, 9.5, 0.4), planks, Vector3(4.5, 4.75, -7))
	_box(Vector3(3.5, 3.0, 0.4), planks, Vector3(-2.75, 1.5, -7))
	_box(Vector3(3.5, 3.3, 0.4), planks, Vector3(-2.75, 7.85, -7))
	for f in [[Vector3(3.9, 0.3, 0.7), Vector3(-2.75, 3.0, -6.8)], [Vector3(3.9, 0.25, 0.5), Vector3(-2.75, 6.2, -6.9)],
			[Vector3(0.25, 3.4, 0.5), Vector3(-4.55, 4.6, -6.9)], [Vector3(0.25, 3.4, 0.5), Vector3(-0.95, 4.6, -6.9)],
			[Vector3(0.12, 3.2, 0.12), Vector3(-2.75, 4.6, -6.95)], [Vector3(3.5, 0.12, 0.12), Vector3(-2.75, 4.6, -6.95)]]:
		_box(f[0], light_wood, f[1])
	var outside := _mat(Color(1.0, 0.9, 0.7), 1.0)
	outside.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outside.albedo_color = Color(1.25, 1.05, 0.78)
	_box(Vector3(6, 6, 0.1), outside, Vector3(-2.75, 4.6, -8.2))
	_model("planter_pot_clay", 3.0, Vector3(-3.6, 3.15, -6.75))
	_model("shrub_04", 3.0, Vector3(-3.7, 3.75, -6.75))
	# side walls: the hearth (left), the door (right)
	_box(Vector3(0.4, 9.5, 18), planks, Vector3(-10, 4.75, 0))
	_box(Vector3(1.6, 4.6, 4.6), stone, Vector3(-9.3, 2.3, -2.2))
	_box(Vector3(1.0, 6.0, 2.4), stone, Vector3(-9.6, 7.0, -2.2))
	_box(Vector3(0.5, 1.9, 2.6), _mat(Color(0.04, 0.03, 0.03)), Vector3(-8.5, 1.0, -2.2))
	_box(Vector3(2.0, 0.3, 5.0), light_wood, Vector3(-9.1, 4.7, -2.2))
	_fire(Vector3(-8.6, 0.25, -2.2))
	_box(Vector3(0.4, 9.5, 9.5), planks, Vector3(10, 4.75, -4.25))
	_box(Vector3(0.4, 9.5, 3.0), planks, Vector3(10, 4.75, 7.5))
	_box(Vector3(0.4, 3.7, 5.5), planks, Vector3(10, 7.65, 3.25))
	for f in [[Vector3(0.6, 5.8, 0.3), Vector3(9.8, 2.9, 0.4)], [Vector3(0.6, 5.8, 0.3), Vector3(9.8, 2.9, 6.1)],
			[Vector3(0.6, 0.35, 6.0), Vector3(9.8, 5.9, 3.25)]]:
		_box(f[0], light_wood, f[1])
	_box(Vector3(6, 9.5, 8), _mat(Color(0.06, 0.045, 0.04)), Vector3(13.5, 4.75, 3.25))   # the dark hall
	# shelves, jars, pots, the rocking chair, a lantern
	_box(Vector3(5.0, 0.25, 1.0), light_wood, Vector3(4.5, 5.2, -6.4))
	_box(Vector3(5.0, 0.25, 1.0), light_wood, Vector3(4.5, 6.8, -6.4))
	var jar_colors := [Color(0.75, 0.45, 0.2), Color(0.35, 0.55, 0.3), Color(0.8, 0.75, 0.6), Color(0.55, 0.3, 0.45), Color(0.9, 0.7, 0.3)]
	for i in 10:
		var shelf_y: float = 5.35 if i < 5 else 6.95
		_cyl(0.22, 0.25, randf_range(0.45, 0.8), _mat(jar_colors[i % 5], 0.35), Vector3(2.5 + (i % 5) * 0.95, shelf_y, -6.35))
	_model("Rockingchair_01", 3.0, Vector3(7.8, 0, -4.5), deg_to_rad(-140))
	_model("wooden_bucket_01", 2.6, Vector3(-7.6, 0, -5.6))
	_model("wine_barrel_01", 2.6, Vector3(8.2, 0, 5.2))
	_model("wooden_lantern_01", 2.6, Vector3(-6.6, 0, 1.5))
	# the table, the seats and dinner
	_table(Vector3(0, 0, -1.6), Vector2(5.2, 2.2))
	_model("wooden_stool_01", Vector3(3.4, 2.6, 3.0), Vector3(-0.5, 0, -3.3))
	_model("wooden_stool_01", Vector3(2.4, 2.98, 2.4), Vector3(-2.95, 0, -1.55))
	_dinner()
	# light: the sun through the window, the hearth, a warm fill
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.8, 0.55)
	sun.light_energy = 3.2
	sun.shadow_enabled = true
	_set.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.28, -0.55, 1.0))
	for l in [[Vector3(1.5, 7.0, 5.0), 2.0, 20.0], [Vector3(-2.75, 4.2, -5.2), 2.2, 9.0], [Vector3(4.0, 3.0, 1.0), 0.9, 9.0]]:
		var fill := OmniLight3D.new()     # warm bounce light from the sun, the window and the room
		fill.light_color = Color(1.0, 0.8, 0.58)
		fill.light_energy = l[1]
		fill.omni_range = l[2]
		fill.position = l[0]
		_set.add_child(fill)
	_shaft(Vector3(-2.75, 4.6, -6.8), Vector3(0.28, -0.55, 1.0), 9.0, Vector2(3.4, 3.0))
	_dust(Vector3(-1.8, 2.8, -4.4), Vector3(3.0, 2.6, 3.0))


## A big farmhouse table: a thick top on four legs, with a runner down the middle.
func _table(at: Vector3, size: Vector2) -> void:
	var wood := _tex("old_wooden_floor_03", 0.5)
	wood.albedo_color = Color(1.15, 1.0, 0.85)
	_box(Vector3(size.x, 0.18, size.y), wood, at + Vector3(0, TABLE_TOP - 0.09, 0))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		_box(Vector3(0.26, TABLE_TOP - 0.18, 0.26), wood, at + Vector3(c.x * (size.x / 2 - 0.3), (TABLE_TOP - 0.18) / 2, c.y * (size.y / 2 - 0.3)))
	_box(Vector3(size.x - 0.4, 0.2, 0.12), wood, at + Vector3(0, TABLE_TOP - 0.28, size.y / 2 - 0.3))
	_box(Vector3(size.x * 0.82, 0.012, 0.75), _mat(Color(0.75, 0.2, 0.15), 0.9), at + Vector3(0, TABLE_TOP + 0.006, 0.05))


func _dinner() -> void:
	var top := TABLE_TOP
	var cream := _mat(Color(0.93, 0.88, 0.78), 0.4)
	var brown := _mat(Color(0.72, 0.42, 0.16), 0.35)
	_cyl(0.46, 0.42, 0.05, cream, Vector3(-0.5, top + 0.03, -2.2))          # Kaya's plate
	_cyl(0.3, 0.27, 0.04, cream, Vector3(-2.0, top + 0.02, -1.55))          # the boy's plate
	_cyl(0.6, 0.55, 0.05, cream, Vector3(0.35, top + 0.03, -1.55))          # the platter
	var chicken := _sphere(0.34, brown, Vector3(0.35, top + 0.3, -1.55), Vector3(1.25, 0.8, 0.95))
	chicken.rotation.y = 0.4
	for s in [-1.0, 1.0]:
		var drum := _capsule(0.09, 0.42, brown, Vector3(0.35 + s * 0.38, top + 0.2, -1.4))
		drum.rotation = Vector3(0, 0, s * 1.1)
	var loaf := _mat(Color(0.78, 0.52, 0.25), 0.6)
	for i in 2:
		var b := _capsule(0.19, 0.75, loaf, Vector3(1.55 + i * 0.25, top + 0.19, -2.25 + i * 0.4))
		b.rotation = Vector3(0, 0.3 + i * 0.5, PI / 2)
	_cyl(0.4, 0.34, 0.5, _mat(Color(0.13, 0.12, 0.12), 0.5), Vector3(-1.35, top + 0.25, -1.15))   # the soup pot
	_cyl(0.37, 0.37, 0.02, _mat(Color(0.85, 0.45, 0.15), 0.2), Vector3(-1.35, top + 0.48, -1.15))
	_steam(Vector3(-1.35, top + 0.55, -1.15))
	_cyl(0.42, 0.26, 0.2, _mat(Color(0.5, 0.32, 0.18), 0.6), Vector3(0.85, top + 0.1, -2.25))      # the fruit bowl
	var fruit := [Color(0.8, 0.12, 0.1), Color(0.85, 0.2, 0.08), Color(0.5, 0.7, 0.15), Color(0.95, 0.6, 0.1)]
	for i in 4:
		_sphere(0.12, _mat(fruit[i], 0.3), Vector3(0.85 + cos(i * 1.6) * 0.18, top + 0.26, -2.25 + sin(i * 1.6) * 0.15))
	var grape := _mat(Color(0.35, 0.12, 0.4), 0.3)
	for i in 9:
		_sphere(0.055, grape, Vector3(1.2 + (i % 3) * 0.08, top + 0.06 + (i / 3) * 0.07, -1.95))
	_box(Vector3(0.34, 0.2, 0.22), _mat(Color(0.95, 0.78, 0.3), 0.5), Vector3(-1.25, top + 0.1, -2.35))
	_model("brass_goblets", 2.4, Vector3(0.1, top, -2.45))
	for x in [-1.9, 2.0]:
		_cyl(0.05, 0.055, 0.45, cream, Vector3(x, top + 0.22, -2.45))
		var flame := _sphere(0.045, _glow_mat(Color(1.0, 0.7, 0.3), 4.0), Vector3(x, top + 0.5, -2.45), Vector3(1, 1.7, 1))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 0.8
		l.omni_range = 3.0
		flame.add_child(l)
	# Lira's tiny chair and plate, on the table
	var wood := _mat(Color(0.5, 0.33, 0.18), 0.6)
	var at := LIRA_SEAT
	_box(Vector3(0.3, 0.03, 0.3), wood, at + Vector3(0, 0.28, 0))
	for c in [Vector2(-0.12, -0.12), Vector2(0.12, -0.12), Vector2(-0.12, 0.12), Vector2(0.12, 0.12)]:
		_box(Vector3(0.03, 0.28, 0.03), wood, at + Vector3(c.x, 0.14, c.y))
	var back := _box(Vector3(0.3, 0.32, 0.03), wood, at + Vector3(0, 0.45, 0))
	back.rotation.y = LIRA_FACE
	back.position += Vector3(sin(LIRA_FACE), 0, cos(LIRA_FACE)) * 0.13   # behind her (she looks along -z)
	_cyl(0.1, 0.09, 0.015, cream, LIRA_SEAT + Vector3(-0.28, 0.01, 0.12))
	_cyl(0.025, 0.02, 0.06, _mat(Color(0.8, 0.6, 0.25), 0.3), LIRA_SEAT + Vector3(-0.22, 0.03, -0.12))


func _square() -> void:
	_box(Vector3(90, 0.2, 90), _tex("cobblestone_floor_04", 0.2), Vector3(0, -0.1, 0))
	_house(Vector3(-11, 0, -9), Vector3(8, 8.5, 6), Color(0.92, 0.86, 0.72), Color(0.6, 0.22, 0.15), 0.15)
	_house(Vector3(0.5, 0, -12), Vector3(9, 10, 6), Color(0.88, 0.8, 0.7), Color(0.35, 0.3, 0.42), 0.0)
	_house(Vector3(12, 0, -9), Vector3(7, 8, 6), Color(0.95, 0.9, 0.8), Color(0.55, 0.3, 0.12), -0.2)
	_house(Vector3(-17, 0, 2), Vector3(6, 7.5, 7), Color(0.9, 0.82, 0.68), Color(0.4, 0.25, 0.15), PI / 2)
	for m in [[Vector3(-6.2, 0, -5.4), 1.0], [Vector3(-4.9, 0, -6.2), 0.8], [Vector3(6.6, 0, -5.6), 1.1],
			[Vector3(8.0, 0, -4.6), 0.85], [Vector3(-12.5, 0, -4.4), 0.9], [Vector3(15, 0, -4.5), 1.0], [Vector3(-14, 0, 6), 1.2]]:
		_mushroom(m[0], m[1])
	_fountain(Vector3(0, 0, -1.5))
	for t in [Vector3(-20, 0, -14), Vector3(19, 0, -13), Vector3(21, 0, 3), Vector3(-6, 0, -16), Vector3(8, 0, -17)]:
		_tree(t, randf_range(0.9, 1.3))
	_bunting(Vector3(-11, 7.4, -6), Vector3(0.5, 8.6, -9), 14)
	_bunting(Vector3(0.5, 8.6, -9), Vector3(12, 7.0, -6), 14)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.88, 0.7)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	_set.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.6, -0.55))
	_petals(Vector3(0, 6, -2), Vector3(26, 4, 16))


func _tavern_room() -> void:
	var panel := _tex("dark_paneled_wood", 0.35)
	_box(Vector3(20, 0.2, 16), _tex("dark_wooden_planks", 0.3), Vector3(0, -0.1, 0))
	_box(Vector3(20, 9, 0.4), panel, Vector3(0, 4.5, -6))
	_box(Vector3(0.4, 9, 16), panel, Vector3(-9, 4.5, 0))
	_box(Vector3(0.4, 9, 16), panel, Vector3(9, 4.5, 0))
	_box(Vector3(20, 0.4, 16), _tex("dark_wooden_planks", 0.3), Vector3(0, 9.2, 0))
	_table(Vector3(0, 0, -1.4), Vector2(6.0, 1.9))
	_model("wooden_stool_01", Vector3(3.4, 2.6, 3.0), Vector3(-1.4, 0, -3.1))
	_model("wooden_stool_01", Vector3(3.4, 2.6, 3.0), Vector3(1.6, 0, -3.1))
	for b in [Vector3(-7.5, 0, -4.6), Vector3(-7.5, 0, -2.4), Vector3(-7.5, 2.3, -3.5), Vector3(7.4, 0, -4.4), Vector3(7.4, 0, -2.2)]:
		_model("wine_barrel_01", 2.6, b, PI / 2 if b.y > 0 else 0.0)
	for x in [-3.5, 3.5]:
		_model("lantern_chandelier_01", 3.0, Vector3(x, 8.9, -1.5))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 2.6
		l.omni_range = 12.0
		l.position = Vector3(x, 6.2, -1.2)
		_set.add_child(l)
	_box(Vector3(3.0, 4.0, 1.0), _tex("castle_wall_varriation", 0.45), Vector3(-5.0, 2.0, -5.6))
	_fire(Vector3(-5.0, 0.3, -5.0))
	var front := OmniLight3D.new()
	front.light_color = Color(1.0, 0.82, 0.6)
	front.light_energy = 0.9
	front.omni_range = 12.0
	front.position = Vector3(0, 5.0, 4.0)
	_set.add_child(front)
	for i in 3:   # the fairies' tiny goblets
		_cyl(0.035, 0.025, 0.1, _mat(Color(0.85, 0.65, 0.25), 0.3), Vector3(-1.45 + i * 1.6, TABLE_TOP + 0.05, -0.85))


func _field() -> void:
	var grass := _mat(Color(0.36, 0.6, 0.25), 0.9)
	_box(Vector3(160, 0.2, 160), grass, Vector3(0, -0.1, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bud := SphereMesh.new()
	bud.radius = 0.07
	bud.height = 0.12
	var bud_mat := StandardMaterial3D.new()
	bud_mat.vertex_color_use_as_albedo = true
	bud_mat.roughness = 0.6
	bud.material = bud_mat
	mm.mesh = bud
	mm.instance_count = 700
	var colors := [Color(1, 1, 1), Color(1, 0.85, 0.2), Color(0.95, 0.4, 0.6), Color(0.6, 0.5, 1.0), Color(1, 0.55, 0.3)]
	for i in mm.instance_count:
		var r := randf_range(3.5, 26.0)
		var a := randf() * TAU
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * r, 0.08, sin(a) * r)))
		mm.set_instance_color(i, colors[i % colors.size()])
	var flowers := MultiMeshInstance3D.new()
	flowers.multimesh = mm
	_set.add_child(flowers)
	for t in [Vector3(-14, 0, -12), Vector3(12, 0, -14), Vector3(16, 0, 6), Vector3(-18, 0, 4), Vector3(3, 0, -22), Vector3(-6, 0, -20)]:
		_tree(t, randf_range(1.0, 1.4))
	_house(Vector3(-4, 0, -30), Vector3(8, 9, 6), Color(0.92, 0.86, 0.72), Color(0.6, 0.22, 0.15), 0.3)
	_mushroom(Vector3(4.5, 0, -24), 1.6)
	_mushroom(Vector3(7.0, 0, -25), 1.2)
	for i in 6:   # clouds
		var c := Node3D.new()
		c.position = Vector3(-40 + i * 17, 46 + randf_range(-4, 6), -70 + randf_range(-10, 10))
		_set.add_child(c)
		var white := _mat(Color(1, 1, 1), 1.0)
		white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		white.albedo_color = Color(1.0, 0.97, 0.94)
		for j in 5:
			_sphere(randf_range(4, 7), white, Vector3(randf_range(-8, 8), randf_range(-1.5, 2), randf_range(-3, 3)), Vector3(1.4, 0.6, 1), c)
		c.create_tween().set_loops(1).tween_property(c, "position:x", c.position.x + 8.0, 12.0)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.9, 0.72)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	_set.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.4, -0.65, 0.6))
	var glow := _sphere(9.0, _glow_mat(Color(1.0, 0.92, 0.7), 3.0), Vector3(18, 62, -95))   # the sun, high in the sky
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_petals(Vector3(0, 3, 0), Vector3(14, 3, 14))


# ---------------------------------------------------------------- set pieces

func _house(at: Vector3, size: Vector3, wall: Color, roof: Color, turn: float) -> void:
	var h := Node3D.new()
	h.position = at
	h.rotation.y = turn
	_set.add_child(h)
	var timber := _mat(Color(0.3, 0.19, 0.11), 0.8)
	_box(size, _mat(wall, 0.9), Vector3(0, size.y / 2, 0), h)
	for x in [-size.x / 2, size.x / 2]:
		_box(Vector3(0.35, size.y, 0.35), timber, Vector3(x, size.y / 2, size.z / 2), h)
	_box(Vector3(size.x, 0.35, 0.35), timber, Vector3(0, size.y * 0.55, size.z / 2 + 0.02), h)
	var prism := PrismMesh.new()
	prism.size = Vector3(size.x + 1.2, size.y * 0.45, size.z + 1.0)
	var r := MeshInstance3D.new()
	r.mesh = prism
	r.material_override = _mat(roof, 0.8)
	r.position = Vector3(0, size.y + size.y * 0.225, 0)
	h.add_child(r)
	_box(Vector3(2.6, 4.8, 0.3), _mat(Color(0.35, 0.22, 0.12), 0.7), Vector3(-size.x * 0.18, 2.4, size.z / 2 + 0.05), h)
	var lit := _glow_mat(Color(1.0, 0.85, 0.55), 0.6)
	for x in [size.x * 0.22]:
		_box(Vector3(1.8, 1.8, 0.2), lit, Vector3(x, size.y * 0.35, size.z / 2 + 0.05), h)
		_box(Vector3(2.2, 0.4, 0.6), timber, Vector3(x, size.y * 0.35 - 1.1, size.z / 2 + 0.3), h)
		for i in 4:
			_sphere(0.22, _mat([Color(0.95, 0.3, 0.4), Color(1, 0.85, 0.2), Color(0.95, 0.5, 0.8), Color(1, 1, 1)][i], 0.6),
					Vector3(x - 0.75 + i * 0.5, size.y * 0.35 - 0.8, size.z / 2 + 0.35), Vector3.ONE, h)


## A fairy house: a red-capped mushroom with a tiny door and a lit window.
func _mushroom(at: Vector3, size: float) -> void:
	var m := Node3D.new()
	m.position = at
	m.scale = Vector3.ONE * size
	_set.add_child(m)
	_cyl(0.32, 0.4, 1.1, _mat(Color(0.95, 0.9, 0.8), 0.8), Vector3(0, 0.55, 0), m)
	_sphere(0.85, _mat(Color(0.82, 0.15, 0.12), 0.5), Vector3(0, 1.15, 0), Vector3(1, 0.55, 1), m)
	var dot := _mat(Color(1, 1, 1), 0.6)
	for i in 6:
		var a := i * TAU / 6
		_sphere(0.1, dot, Vector3(cos(a) * 0.55, 1.42, sin(a) * 0.55), Vector3(1, 0.5, 1), m)
	_box(Vector3(0.22, 0.38, 0.05), _mat(Color(0.4, 0.25, 0.12)), Vector3(0, 0.2, 0.36), m)
	_sphere(0.09, _glow_mat(Color(1.0, 0.85, 0.5), 1.5), Vector3(0.2, 0.7, 0.3), Vector3.ONE, m)


func _tree(at: Vector3, size: float) -> void:
	var t := Node3D.new()
	t.position = at
	t.scale = Vector3.ONE * size
	_set.add_child(t)
	_cyl(0.45, 0.7, 5.0, _mat(Color(0.4, 0.27, 0.16), 0.9), Vector3(0, 2.5, 0), t)
	var leaves := _mat(Color(0.3, 0.55, 0.22), 0.85)
	for p in [Vector3(0, 6.5, 0), Vector3(1.6, 5.8, 0.4), Vector3(-1.5, 5.9, -0.3), Vector3(0.2, 7.4, 0.8)]:
		_sphere(2.3, leaves, p, Vector3.ONE, t)


func _fountain(at: Vector3) -> void:
	var stone := _mat(Color(0.7, 0.68, 0.64), 0.8)
	_cyl(2.6, 2.8, 0.9, stone, at + Vector3(0, 0.45, 0))
	_cyl(2.35, 2.35, 0.05, _mat(Color(0.35, 0.55, 0.75), 0.05), at + Vector3(0, 0.88, 0))
	_cyl(0.35, 0.45, 2.4, stone, at + Vector3(0, 1.6, 0))
	_cyl(1.1, 0.6, 0.35, stone, at + Vector3(0, 2.85, 0))
	var p := _particles(at + Vector3(0, 3.0, 0), Color(0.8, 0.9, 1.0, 0.7), 0.06, 80, 1.2)
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -7, 0)


func _bunting(a: Vector3, b: Vector3, flags: int) -> void:
	var colors := [Color(0.85, 0.2, 0.2), Color(0.95, 0.8, 0.2), Color(0.25, 0.5, 0.85), Color(0.3, 0.7, 0.35), Color(0.85, 0.45, 0.75)]
	for i in flags:
		var t := (i + 0.5) / flags
		var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 1.2, 0)
		var prism := PrismMesh.new()
		prism.size = Vector3(0.45, 0.6, 0.03)
		var m := MeshInstance3D.new()
		m.mesh = prism
		m.material_override = _mat(colors[i % colors.size()], 0.8)
		m.position = p
		m.rotation = Vector3(0, atan2(b.x - a.x, b.z - a.z) + PI / 2, PI)
		_set.add_child(m)


func _fire(at: Vector3) -> void:
	var p := _particles(at, Color(1.0, 0.55, 0.15, 0.9), 0.22, 50, 0.8, true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.3, 0.05, 0.7)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.6
	p.gravity = Vector3(0, 1.0, 0)
	p.scale_amount_curve = _shrink()
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 3.0
	l.omni_range = 9.0
	l.position = at + Vector3(0.4, 0.8, 0)
	_set.add_child(l)
	var flicker := l.create_tween().set_loops(40)
	flicker.tween_property(l, "light_energy", 2.3, 0.13)
	flicker.tween_property(l, "light_energy", 3.3, 0.17)


func _steam(at: Vector3) -> void:
	var p := _particles(at, Color(1, 1, 1, 0.18), 0.22, 18, 2.2, true)
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0.05, 0.05, 0)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2


func _dust(at: Vector3, extents: Vector3) -> void:
	var p := _particles(at, Color(1.0, 0.9, 0.7, 0.55), 0.025, 70, 6.0, true)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.gravity = Vector3(0, -0.02, 0)
	p.initial_velocity_min = 0.02
	p.initial_velocity_max = 0.08
	p.spread = 180.0
	p.preprocess = 6.0


func _petals(at: Vector3, extents: Vector3) -> void:
	var p := _particles(at, Color(1.0, 0.75, 0.85, 0.9), 0.06, 60, 7.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.gravity = Vector3(0.3, -0.35, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.preprocess = 7.0


## A soft beam of sunlight from the window: an additive box, brighter in the middle, fading towards its end.
func _shaft(from: Vector3, dir: Vector3, length: float, size: Vector2) -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.82, 0.55, 1.0);
uniform float strength = 0.3;
varying vec3 local;
void vertex() { local = VERTEX; }
void fragment() {
	float along = clamp(local.z + 0.5, 0.0, 1.0);
	float edge = (1.0 - abs(local.x) * 2.0) * (1.0 - abs(local.y) * 2.0);
	ALBEDO = tint.rgb * strength * smoothstep(0.0, 0.6, edge) * (1.0 - along) * smoothstep(0.0, 0.08, along);
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set.add_child(mi)
	var d := dir.normalized()
	mi.look_at_from_position(from + d * length * 0.5, from + d * length, Vector3.UP)
	mi.rotate_object_local(Vector3.UP, PI)   # +z of the box runs along the beam
	mi.scale = Vector3(size.x, size.y, length)


func _glow_ball(at: Vector3) -> Node3D:
	var b := _sphere(0.35, _glow_mat(Color(0.7, 0.85, 1.0), 4.0), at)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.8, 1.0)
	l.light_energy = 2.0
	l.omni_range = 6.0
	b.add_child(l)
	var bob := b.create_tween().set_loops(10).set_trans(Tween.TRANS_SINE)
	bob.tween_property(b, "position:y", at.y + 0.5, 0.8)
	bob.tween_property(b, "position:y", at.y, 0.8)
	var p := _particles(Vector3.ZERO, Color(0.75, 0.9, 1.0, 0.9), 0.05, 50, 1.2, true, b)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.5
	p.spread = 180.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3.ZERO
	return b


## The boy's magic: an apple rises out of the bowl with sparkles and floats over to his mother.
func _float_apple(from: Vector3, to: Vector3) -> Node3D:
	var apple := _sphere(0.12, _mat(Color(0.85, 0.12, 0.1), 0.3), from)
	var p := _particles(Vector3.ZERO, Color(0.8, 0.7, 1.0, 0.9), 0.03, 40, 0.8, true, apple)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.18
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3.ZERO
	var t := create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(apple, "position", from + Vector3(0, 0.7, 0), 0.6)
	t.tween_property(apple, "position", to, 1.1)
	t.parallel().tween_property(apple, "rotation:y", TAU, 1.1)
	return apple


# ---------------------------------------------------------------- characters

## Kaya's model (a giant): tunic and beard colours, size. Returns the posed figure.
func _giant(at: Vector3, face: float, tunic: Color, beard: Color, size := GIANT) -> Dictionary:
	var m: Node3D = load(KAYA).instantiate()
	m.scale = Vector3.ONE * size
	m.position = at
	m.rotation.y = face
	_set.add_child(m)
	var colors := {}
	if tunic != Color():
		colors["kaya_tunic"] = tunic
	if beard != Color():
		colors["kaya_beard"] = beard
		colors["kaya_brow"] = beard
	_recolor(m, colors)
	return _fig(m)


## Lira's model (a fairy), tinted.
func _fairy(at: Vector3, face: float, tint: Color, size := 1.0) -> Dictionary:
	var m: Node3D = load(NOX).instantiate()
	m.scale = Vector3.ONE * size
	m.position = at
	m.rotation.y = face
	_set.add_child(m)
	if tint != Color(1, 1, 1):
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				var mat: Material = mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var d: StandardMaterial3D = mat.duplicate()
					d.albedo_color = d.albedo_color * tint
					mi.set_surface_override_material(s, d)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.85, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 2.2
	glow.position = Vector3(0, 0.4, 0)
	m.add_child(glow)
	return _fig(m)


## A little Mage: a human-shaped child (Kaya's model narrow and beardless, small hands, a child's head) in a robe and
## a pointed hat. Their power is light (see _hand_glow, _magic_circle, _beam).
func _kid(at: Vector3, face: float, hat: Color, tunic: Color) -> Dictionary:
	var f := _giant(at, face, tunic, Color(), KID)
	f.model.scale = _kid_scale(KID)
	for n in BEARD:
		var mesh: Node = f.model.find_child(n, true, false)
		if mesh:
			mesh.visible = false
	f.scales["head_2"] = Vector3(1.6, 1.1, 1.6)      # a child's round head on the narrow body
	f.scales["hand_L"] = Vector3.ONE * 0.72
	f.scales["hand_R"] = Vector3.ONE * 0.72
	var head := BoneAttachment3D.new()
	head.bone_name = "head_2"
	f.skeleton.add_child(head)
	var hat_root := Node3D.new()
	hat_root.scale = Vector3(0.75, 1.0, 0.75)
	head.add_child(hat_root)
	_cyl(0.0, 0.42, 0.95, _mat(hat, 0.6), Vector3(0, 0.78, 0.02), hat_root)
	_cyl(0.56, 0.56, 0.05, _mat(hat * 0.85, 0.6), Vector3(0, 0.32, 0.02), hat_root)
	_cyl(0.43, 0.43, 0.1, _mat(Color(0.95, 0.78, 0.3), 0.3), Vector3(0, 0.38, 0.02), hat_root)
	_sphere(0.07, _glow_mat(Color(1.0, 0.9, 0.4), 3.0), Vector3(0, 1.27, 0.02), Vector3.ONE, hat_root)
	f["power"] = hat.lightened(0.45)
	return f


func _kid_scale(size: float) -> Vector3:
	return Vector3(size * SLIM, size, size * SLIM)


## Mage power: a hand full of light (an orb, sparks, a small light).
func _hand_glow(f: Dictionary, side := "R", strength := 1.0) -> Node3D:
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_" + side
	f.skeleton.add_child(hand)
	var c: Color = f.get("power", Color(0.75, 0.6, 1.0))
	var orb := _sphere(0.17 * strength, _glow_mat(c, 5.0), Vector3(0, -0.3, 0), Vector3.ONE, hand)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.4 * strength
	l.omni_range = 3.0 * strength
	orb.add_child(l)
	var p := _particles(Vector3.ZERO, Color(c.r, c.g, c.b, 0.9), 0.07, 30, 0.7, true, orb)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.spread = 180.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, 0.6, 0)
	var pulse := orb.create_tween().set_loops(40).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(orb, "scale", Vector3.ONE * 1.3, 0.35)
	pulse.tween_property(orb, "scale", Vector3.ONE, 0.35)
	return orb


## A magic circle of light on the ground: two turning rings with runes, and a glow.
func _magic_circle(at: Vector3, radius: float, c: Color) -> Node3D:
	var root := Node3D.new()
	root.position = at
	_set.add_child(root)
	for k in 2:
		var ring := TorusMesh.new()
		ring.inner_radius = radius * (0.94 - k * 0.3)
		ring.outer_radius = radius * (1.0 - k * 0.3)
		var spin := Node3D.new()
		root.add_child(spin)
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.material_override = _glow_mat(c, 4.0)
		mi.scale = Vector3(1, 0.12, 1)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spin.add_child(mi)
		for r in 10:   # runes around the ring
			var a := TAU * r / 10.0
			var rune := _box(Vector3(0.28, 0.02, 0.09), _glow_mat(c, 4.0), Vector3(cos(a), 0.02, sin(a)) * radius * (0.85 - k * 0.3), spin)
			rune.rotation.y = -a
		spin.create_tween().set_loops(10).tween_property(spin, "rotation:y", TAU * (1.0 if k == 0 else -1.0), 5.0 + k * 2.0).from(0.0)
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 2.0
	l.omni_range = radius * 2.5
	l.position = Vector3(0, 0.6, 0)
	root.add_child(l)
	return root


## A beam of light straight up.
func _beam(at: Vector3, c: Color, height := 16.0) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(c.r, c.g, c.b) * 0.22
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var b := _cyl(0.16, 0.24, height, m, at + Vector3(0, height / 2.0, 0))
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.scale = Vector3(0.01, 1, 0.01)
	var t := b.create_tween()
	t.tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	t.tween_interval(1.6)
	t.tween_property(m, "albedo_color", Color.BLACK, 1.0)   # gone before the sky
	t.tween_callback(b.queue_free)
	return b


## Their son: a purple hat with a gold star, a little purple tunic.
func _son() -> Dictionary:
	var f := _kid(Vector3.ZERO, 0.0, Color(0.42, 0.2, 0.68), Color(0.36, 0.24, 0.6))
	f.model.get_parent().remove_child(f.model)
	return f


## Kaya carries the boy on his left shoulder, steadying him with his left hand.
func _carry(kaya: Dictionary, son: Dictionary) -> void:
	var shoulder := BoneAttachment3D.new()
	shoulder.bone_name = "chest"
	kaya.skeleton.add_child(shoulder)
	shoulder.add_child(son.model)
	son.model.scale = _kid_scale(KID / GIANT)
	son.model.position = Vector3(-0.82, 1.2 - KID / GIANT, 0.05) * FLIP
	son.model.rotation = Vector3(0, PI, 0)
	son.aims = SIT.duplicate(true)
	kaya.aims["upperarm_L"] = [Vector3(-0.55, -0.55, -0.6), 1.0]   # his left hand holds the boy's legs, below him
	kaya.aims["forearm_L"] = [Vector3(0.1, 0.35, -0.95), 1.0]


## A fairy rides on a giant's right shoulder.
func _ride(giant: Dictionary, fairy: Dictionary) -> void:
	var shoulder := BoneAttachment3D.new()
	shoulder.bone_name = "chest"
	giant.skeleton.add_child(shoulder)
	fairy.model.get_parent().remove_child(fairy.model)
	shoulder.add_child(fairy.model)
	fairy.model.scale = Vector3.ONE / giant.model.scale.x
	fairy.model.position = Vector3(0.6, 1.12 - 0.3 / giant.model.scale.x, 0.0) * FLIP
	fairy.model.rotation = Vector3(0, PI, 0)
	fairy.aims = SIT.duplicate(true)


func _wave(f: Dictionary, on: bool, side := "R") -> void:
	f.wave = side if on else ""
	if not on:
		f.aims.erase("upperarm_" + side)
		f.aims.erase("forearm_" + side)


## Aims one arm: upper arm and forearm directions (in the model's space; forward is -z), blended in over `seconds`.
func _arm(f: Dictionary, side: String, upper: Vector3, fore: Vector3, seconds: float) -> void:
	for pair in [["upperarm_" + side, upper], ["forearm_" + side, fore]]:
		var bone: String = pair[0]
		var old: Array = f.aims.get(bone, [pair[1], 0.0])
		var start: Vector3 = old[0]
		var w0: float = old[1]
		var target: Vector3 = pair[1]
		var blend := func(v: float) -> void:
			f.aims[bone] = [start.slerp(target, v) if w0 > 0.0 else target, lerpf(w0, 1.0, v)]
		create_tween().tween_method(blend, 0.0, 1.0, seconds)


func _drumstick(kaya: Dictionary) -> Node3D:
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_R"
	kaya.skeleton.add_child(hand)
	var leg := _capsule(0.06, 0.32, _mat(Color(0.72, 0.42, 0.16), 0.35), Vector3(0.05, -0.15, -0.12), hand)
	leg.rotation = Vector3(1.2, 0, 0)
	return leg


func _goblet(g: Dictionary) -> void:
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_R"
	g.skeleton.add_child(hand)
	var brass := _mat(Color(0.85, 0.62, 0.22), 0.25)
	brass.metallic = 0.6
	_cyl(0.24, 0.18, 0.5, brass, Vector3(0.0, 0.55, -0.08), hand)   # a giant's tankard, held up above his fist
	_cyl(0.22, 0.22, 0.03, _mat(Color(0.98, 0.92, 0.75), 0.3), Vector3(0.0, 0.81, -0.08), hand)   # foam


func _fig(m: Node3D) -> Dictionary:
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var f := {"model": m, "ap": ap, "skeleton": sk, "aims": {}, "scales": {}, "laugh": 0.0, "speed": 1.0, "wave": ""}
	_figs.append(f)
	return f


func _play(f: Dictionary, anim: String, blend := 0.25, speed := 1.0) -> void:
	if not f.ap.has_animation(anim):
		return
	var a: Animation = f.ap.get_animation(anim)
	if anim in ["idle", "walk", "run", "flap", "glide"]:
		a.loop_mode = Animation.LOOP_LINEAR
	f.ap.play(anim, blend)
	f.speed = speed


## After the animation: bone scales, aimed bones (sitting, carrying, arms), a wave, a laugh.
func _pose(f: Dictionary, delta: float) -> void:
	var sk: Skeleton3D = f.skeleton
	for b in f.scales:
		var i := sk.find_bone(b)
		if i >= 0:
			sk.set_bone_pose_scale(i, f.scales[b])
	var aims: Dictionary = f.aims.duplicate()
	if f.wave != "":
		var s := 1.0 if f.wave == "R" else -1.0
		aims["upperarm_" + f.wave] = [Vector3(s * 0.75, 0.75, -0.2), 1.0]
		aims["forearm_" + f.wave] = [Vector3(s * (0.35 + 0.45 * sin(_time * 9.0)), 1.0, -0.15), 1.0]
	if f.laugh > 0.0:
		f.laugh -= delta
		var k := clampf(f.laugh, 0.0, 0.4) / 0.4
		aims["chest"] = [Vector3(0, 1.0, 0.18 + 0.1 * sin(_time * 17.0)), k]
		aims["head_2"] = [Vector3(0, 1.0, 0.35 + 0.15 * sin(_time * 17.0 + 1.0)), k]
		aims["head"] = aims["head_2"]
	if aims.is_empty():
		return
	for b in ORDER:
		if b in aims:
			_aim(sk, b, aims[b][0], aims[b][1])


func _aim(sk: Skeleton3D, bone: String, dir: Vector3, weight: float) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or weight <= 0.0:
		return
	var p := sk.get_bone_parent(i)
	var pg: Transform3D = sk.get_bone_global_pose(p) if p >= 0 else Transform3D()
	var g: Basis = pg.basis * Basis(sk.get_bone_pose_rotation(i)).scaled(sk.get_bone_pose_scale(i))
	var from := g.y.normalized()
	var to := from.slerp(dir.normalized(), clampf(weight, 0.0, 1.0)).normalized()
	if from.is_equal_approx(to):
		return
	var ng := Basis(Quaternion(from, to)) * g
	var local := pg.basis.inverse() * ng
	sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())


func _recolor(m: Node3D, colors: Dictionary) -> void:
	if colors.is_empty():
		return
	var made := {}
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if mat and mat.resource_name in colors and mat is StandardMaterial3D:
				if not made.has(mat.resource_name):
					var d: StandardMaterial3D = mat.duplicate()
					d.albedo_color = colors[mat.resource_name]
					made[mat.resource_name] = d
				mi.set_surface_override_material(s, made[mat.resource_name])


func _face(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)   # the models look along -z


func _circle(n: Node3D, center: Vector3, radius: float, seconds: float) -> void:
	var start := randf() * TAU
	var step := func(v: float) -> void:
		if is_instance_valid(n):
			var a := start + v * TAU
			n.position = center + Vector3(cos(a) * radius, sin(a * 2.0) * 0.25, sin(a) * radius)
			n.rotation.y = -a
	n.create_tween().set_loops(4).tween_method(step, 0.0, 1.0, seconds)   # dies with the node


func _run_circle(n: Node3D, radius: float, start: float, seconds: float) -> void:
	var step := func(v: float) -> void:
		if is_instance_valid(n):
			var a := start + v * TAU
			n.position = Vector3(cos(a) * radius, 0, sin(a) * radius)
			n.rotation.y = -a + PI
	n.create_tween().set_loops(3).tween_method(step, 0.0, 1.0, seconds)


# ---------------------------------------------------------------- camera, words, fades

func _move_cam(from: Vector3, look_from: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(from, look_from)
	var t := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var step := func(v: float) -> void:
		if is_instance_valid(_cam):
			_cam.look_at_from_position(from.lerp(to, v), look_from.lerp(look_to, v))
	t.tween_method(step, 0.0, 1.0, seconds)


## A voice line with its subtitle; waits for it (plus `gap`).
func _say(id: String, gap := 0.2, storyteller := false) -> void:
	var length := _voice_line(id)
	var line: Array = LINES[id]
	var words: String = line[2] if _en() == 1 else line[1]
	if storyteller:
		_sub.text = "[center][i]%s[/i][/center]" % words
	else:
		_sub.text = "[center][color=%s]%s[/color]\n%s[/center]" % [WHO_COLOR.get(line[0], "#ffffff"), line[0], words]
	_sub.visible = true
	await _wait(length + gap)
	if not _done and not storyteller:
		_sub.visible = false


func _voice_line(id: String) -> float:
	_voice.stream = load(VOICE % id)
	_voice.play()
	return _voice.stream.get_length()


func _fade_to(alpha: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, seconds)
	await _wait(seconds)


func _en() -> int:
	return 1 if Settings.language == "en" else 0


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 8
	add_child(_ui)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 90
		if not top:
			bar.offset_top = -90
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(bar)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -820
	_sub.offset_right = 820
	_sub.offset_top = -230
	_sub.offset_bottom = -105
	_sub.add_theme_font_override("normal_font", _font)
	_sub.add_theme_font_override("italics_font", _font)
	_sub.add_theme_font_size_override("normal_font_size", 42)
	_sub.add_theme_font_size_override("italics_font_size", 44)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false
	_ui.add_child(_sub)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", _font)
	_title.add_theme_color_override("font_color", Color("#f4e9d2"))
	_title.modulate.a = 0.0
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_title)


# ---------------------------------------------------------------- mesh helpers

func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := _mat(c, 0.5)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


## A Poly Haven texture set, projected on world axes (so any box gets the right scale).
func _tex(name: String, scale: float) -> StandardMaterial3D:
	var dir := PH + "textures/%s/%s_" % [name, name]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(dir + "diff_1k.jpg")
	m.normal_enabled = true
	m.normal_texture = load(dir + "nor_gl_1k.jpg")
	m.roughness_texture = load(dir + "rough_1k.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m


func _box(size: Vector3, mat: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, mat, at, parent)


func _cyl(top: float, bottom: float, height: float, mat: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 24
	return _mesh(mesh, mat, at, parent)


func _sphere(r: float, mat: Material, at: Vector3, stretch := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	var mi := _mesh(mesh, mat, at, parent)
	mi.scale = stretch
	return mi


func _capsule(r: float, h: float, mat: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = r
	mesh.height = h
	return _mesh(mesh, mat, at, parent)


func _mesh(mesh: Mesh, mat: Material, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	(parent if parent else _set).add_child(mi)
	return mi


## A Poly Haven model (uniform or per-axis scale).
func _model(name: String, scale, at: Vector3, turn := 0.0) -> Node3D:
	var n: Node3D = load(PH + "models/%s/%s_1k.gltf" % [name, name]).instantiate()
	n.scale = scale if scale is Vector3 else Vector3.ONE * float(scale)
	n.position = at
	n.rotation.y = turn
	_set.add_child(n)
	return n


func _particles(at: Vector3, color: Color, size: float, amount: int, life: float, add := false, parent: Node3D = null) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.position = at
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tex
	q.material = m
	p.mesh = q
	(parent if parent else _set).add_child(p)
	return p


func _shrink() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.1))
	return c
