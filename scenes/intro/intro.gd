extends Node
## Intro cinematic (script lines I_01..I_10, see the voice script PDF).
## Part 1: a storm over the mountains while Mavren speaks.
## Part 2: the real Room 1 (bedroom): Kaya wakes up on the floor, Lira in her cage; they argue; Mavren's voice fills the house.
## Then the title card, and `finished` is emitted (main.gd starts Room 1).
## Skip: Options / Esc / Enter / Cross. Voices: audio/voice/intro/, sounds: audio/sfx/.
## Subtitles follow Settings.language (the voices are Turkish).

signal finished

const VOICE := "res://audio/voice/intro/%s.ogg"
const ROOM := "res://scenes/rooms/room_01.tscn"
const LOGO := "res://ui/logo.png"

## id, Turkish subtitle, English subtitle
const LINES := {
	"I_01_MAVREN": ["Yüz yıldır devler ve periler birbirinden nefret ediyor. Kimse nedenini hatırlamıyor.",
			"For a hundred years, giants and fairies have hated each other. Nobody remembers why."],
	"I_02_MAVREN": ["Bu gece, ikisine hatırlatacağım.", "Tonight, I will make two of them remember."],
	"I_03_KAYA": ["Neredeyim ben? Burası benim dağım değil.", "Where... where am I? This is not my mountain."],
	"I_04_LIRA": ["Bir dev. Tabii ya. Kilitlenecek onca yaratık varken...", "A giant. Of course. Of all the creatures to be locked up with..."],
	"I_05_KAYA": ["Bir peri mi? Bunu sen mi yaptın, küçük böcek?", "A fairy? Did you do this, little bug?"],
	"I_06_LIRA": ["Kuş kafesindeyim, dâhi. Bunu ben yapmışım gibi mi duruyor?", "I'm in a birdcage, genius. Does it look like I did this?"],
	"I_07_MAVREN": ["Kitabımdan altı sayfa koparıldı. Onları birlikte bulun, kapılar açılsın.",
			"Six pages were torn from my book. Find them, together, and the doors will open."],
	"I_08_KAYA": ["Birlikte mi? Onunla mı?", "Together? With HER?"],
	"I_09_LIRA": ["Kafeste kalmayı tercih ederim.", "I'd rather stay in the cage."],
	"I_10_MAVREN": ["O zaman ikiniz de sonsuza dek burada kalırsınız.", "Then you will both stay here forever."],
}
const NAMES := {"MAVREN": "Mavren", "KAYA": "Kaya", "LIRA": "Lira"}
const COLORS := {"MAVREN": Color(0.78, 0.68, 1.0), "KAYA": Color(1.0, 0.72, 0.45), "LIRA": Color(0.55, 0.8, 1.0)}

var _done := false
var _ui: CanvasLayer
var _storm: Control
var _flash: ColorRect
var _fade: ColorRect
var _sub: RichTextLabel
var _title: Control
var _orb: Control
var _rain_drops: CPUParticles2D
var _voice: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _drone: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _room: Node3D
var _cam: Camera3D
var _look := Vector3.ZERO
var _cam_tween: Tween
var _kaya: CharacterBody3D
var _lira: CharacterBody3D
var _lamps: Array[OmniLight3D] = []
var _lamp_energy: Array[float] = []
var _flicker := 0.0


func _ready() -> void:
	_build_audio()
	_build_ui()
	_run()


# ---------------------------------------------------------------- timeline

func _run() -> void:
	# Part 1: storm
	_rain.play()
	await _fade_to(0.0, 1.5)
	if _done: return
	_lightning(1)
	await _wait(1.2)
	if _done: return
	await _say("I_01_MAVREN")
	if _done: return
	_lightning(2)
	var t := create_tween()
	t.tween_property(_orb, "position:x", get_viewport().get_visible_rect().size.x * 0.62, 4.0).set_trans(Tween.TRANS_SINE)
	await _wait(0.6)
	if _done: return
	await _say("I_02_MAVREN")
	if _done: return
	await _wait(0.4)
	if _done: return
	# the light swallows the screen
	_flash.color.a = 0.0
	var w := create_tween()
	w.tween_property(_flash, "color:a", 1.0, 0.6)
	await w.finished
	if _done: return

	# Part 2: the bedroom
	_storm.visible = false
	_rain.stop()
	_load_room()
	_drone.play()
	_fade.color.a = 1.0
	_flash.color.a = 0.0
	# shot 1: Kaya on the floor
	_shot(_kaya.position + Vector3(5.5, 1.6, 2.5), _kaya.position + Vector3(0, 0.8, 0),
			_kaya.position + Vector3(6.5, 2.6, 3.5), 5.5, _kaya.position + Vector3(0, 3.6, 0))
	await _fade_to(0.0, 1.8)
	if _done: return
	_kaya_anim().revive()
	await _wait(0.8)
	if _done: return
	await _say("I_03_KAYA")
	if _done: return
	# shot 2: Lira in the cage
	_face(_lira, _lira.position + Vector3(-0.6, 0, 1))
	_shot(_lira.position + Vector3(-0.3, 0.55, 2.0), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.2, 0.5, 1.6), 5.0)
	await _wait(0.3)
	if _done: return
	await _say("I_04_LIRA")
	if _done: return
	# shot 3: both of them, the giant turns to the cage
	_face(_kaya, _lira.position)
	var two := (_kaya.position + _lira.position) * 0.5
	_shot(two + Vector3(-0.5, 3.0, 9.5), two + Vector3(0, 2.0, 0), two + Vector3(0.3, 2.8, 8.5), 4.0)
	await _wait(0.3)
	if _done: return
	await _say("I_05_KAYA")
	if _done: return
	# shot 4: Lira looks up at him
	_face(_lira, _kaya.position)
	_shot(_lira.position + Vector3(-0.1, 0.45, 1.9), _lira.position + Vector3(0, 0.45, 0),
			_lira.position + Vector3(-0.05, 0.4, 1.6), 4.5)
	await _wait(0.2)
	if _done: return
	await _say("I_06_LIRA")
	if _done: return
	# shot 5: Mavren's voice fills the house; wide, rising, the lamps flicker
	var mid := (_kaya.position + _lira.position) * 0.5
	_shot(mid + Vector3(0, 3.5, 11), mid + Vector3(0, 1.5, 0), mid + Vector3(0, 8.5, 13.5), 7.0)
	_flicker = 6.5
	_thunder.stream = load("res://audio/sfx/thunder_2.ogg")
	_thunder.volume_db = -10.0
	_thunder.play()
	await _wait(0.6)
	if _done: return
	await _say("I_07_MAVREN")
	if _done: return
	# shot 6: Kaya
	_shot(_kaya.position + Vector3(1.5, 4.0, 6.0), _kaya.position + Vector3(0, 3.6, 0),
			_kaya.position + Vector3(1.3, 4.1, 5.4), 3.0)
	await _say("I_08_KAYA")
	if _done: return
	# shot 7: Lira turns away
	_face(_lira, _lira.position + Vector3(1, 0, -0.3))
	_shot(_lira.position + Vector3(-0.3, 0.55, 2.0), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.25, 0.5, 1.7), 3.0)
	await _say("I_09_LIRA")
	if _done: return
	# shot 8: the house answers; slow push in from above, lights go down
	_shot(mid + Vector3(0, 11, 14), mid + Vector3(0, 1, 0), mid + Vector3(0, 9, 12), 6.0)
	_dim_lamps(0.25, 4.0)
	await _wait(0.3)
	if _done: return
	await _say("I_10_MAVREN")
	if _done: return
	await _fade_to(1.0, 1.5)
	if _done: return
	_drone.stop()
	# title card
	_sub.visible = false
	_title.visible = true
	_title.modulate.a = 0.0
	var tt := create_tween()
	tt.tween_property(_title, "modulate:a", 1.0, 1.0)
	_thunder.stream = load("res://audio/sfx/thunder_1.ogg")
	_thunder.volume_db = -6.0
	_thunder.play()
	await _wait(3.5)
	if _done: return
	_finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip := false
	if event is InputEventJoypadButton and event.pressed:
		skip = event.button_index in [JOY_BUTTON_START, JOY_BUTTON_A]
	elif event is InputEventKey and event.pressed and not event.echo:
		skip = event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE]
	if skip:
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	for p in [_voice, _rain, _drone, _thunder]:
		p.stop()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _cam:
		_cam.look_at(_look)
	if _flicker > 0.0:
		_flicker -= delta
		for i in _lamps.size():
			_lamps[i].light_energy = _lamp_energy[i] * (randf_range(0.15, 1.0) if _flicker > 0.0 else 1.0)


# ---------------------------------------------------------------- helpers

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _fade_to(alpha: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, seconds)
	await t.finished


## Plays one line with its subtitle and waits until it ends.
func _say(id: String) -> void:
	var who := id.get_slice("_", 2)
	var text: String = LINES[id][1 if Settings.language == "en" else 0]
	_sub.text = "[center][color=#%s]%s[/color]\n%s[/center]" % [COLORS[who].to_html(false), NAMES[who], text]
	_sub.visible = true
	_voice.stream = load(VOICE % id)
	_voice.play()
	await _wait(_voice.stream.get_length())   # by length, not `finished`: works with any audio driver
	await _wait(0.35)
	if not _done:
		_sub.visible = false


## Camera: jumps to `from`, looks at `target`, then glides to `to` over `seconds`
## (the look point glides to `target_to` if given, e.g. to follow someone standing up).
func _shot(from: Vector3, target: Vector3, to: Vector3, seconds: float, target_to = null) -> void:
	if _cam_tween:
		_cam_tween.kill()               # a shot that ran long must not drag the next one back
	_cam.position = from
	_look = target
	var t := create_tween().set_parallel()
	_cam_tween = t
	t.tween_property(_cam, "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if target_to != null:
		t.tween_property(self, "_look", target_to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Turns a character to look at a point (same rule as player.gd: rotation 0 faces -Z).
func _face(body: Node3D, point: Vector3) -> void:
	var d := point - body.position
	var t := create_tween()
	t.tween_property(body, "rotation:y", atan2(-d.x, -d.z), 0.6)


func _kaya_anim() -> Node:
	return _kaya.get_node("Animator")


func _lightning(n: int) -> void:
	_thunder.stream = load("res://audio/sfx/thunder_%d.ogg" % n)
	_thunder.volume_db = 0.0
	_thunder.play()
	var t := create_tween()
	for i in 2:
		t.tween_property(_flash, "color:a", 0.85, 0.05)
		t.tween_property(_flash, "color:a", 0.0, 0.18)


func _dim_lamps(to: float, seconds: float) -> void:
	var t := create_tween().set_parallel()
	for i in _lamps.size():
		t.tween_property(_lamps[i], "light_energy", _lamp_energy[i] * to, seconds)


# ---------------------------------------------------------------- building

func _player(path: String, bus_db := 0.0, loop := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if path != "":
		var s: AudioStream = load(path)
		if loop and s is AudioStreamOggVorbis:
			s = s.duplicate()
			s.loop = true
		p.stream = s
	p.volume_db = bus_db
	add_child(p)
	return p


func _build_audio() -> void:
	_voice = _player("", 2.0)
	_rain = _player("res://audio/sfx/rain_loop.ogg", -12.0, true)
	_drone = _player("res://audio/sfx/drone_loop.ogg", -14.0, true)
	_thunder = _player("")


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 4
	add_child(_ui)
	var size := Vector2(1920, 1080)

	# storm: sky, mountains, rain, the light that takes them
	_storm = Control.new()
	_storm.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_storm)
	var sky := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.02, 0.05), Color(0.08, 0.09, 0.16), Color(0.03, 0.03, 0.06)])
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	sky.texture = gt
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_storm.add_child(sky)
	for layer in [[0.55, Color(0.06, 0.06, 0.1), 7], [0.68, Color(0.025, 0.025, 0.045), 11]]:
		var poly := Polygon2D.new()
		var pts := PackedVector2Array([Vector2(0, size.y)])
		var rng := RandomNumberGenerator.new()
		rng.seed = layer[2]
		var x := 0.0
		while x <= size.x + 200:
			pts.append(Vector2(x, size.y * layer[0] + rng.randf_range(-130, 60)))
			x += rng.randf_range(120, 260)
		pts.append(Vector2(size.x + 200, size.y))
		poly.polygon = pts
		poly.color = layer[1]
		_storm.add_child(poly)
	# the strange light
	_orb = Control.new()
	_orb.position = Vector2(size.x * 0.2, size.y * 0.42)
	_storm.add_child(_orb)
	var glow := TextureRect.new()
	var og := Gradient.new()
	og.colors = PackedColorArray([Color(0.85, 0.8, 1.0, 1.0), Color(0.55, 0.45, 1.0, 0.0)])
	var ot := GradientTexture2D.new()
	ot.gradient = og
	ot.fill = GradientTexture2D.FILL_RADIAL
	ot.fill_from = Vector2(0.5, 0.5)
	ot.fill_to = Vector2(0.5, 0.0)
	ot.width = 256
	ot.height = 256
	glow.texture = ot
	glow.position = Vector2(-128, -128)
	_orb.add_child(glow)
	_rain_drops = CPUParticles2D.new()
	_rain_drops.amount = 600
	_rain_drops.lifetime = 0.6
	_rain_drops.preprocess = 1.0
	_rain_drops.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain_drops.emission_rect_extents = Vector2(size.x * 0.65, 10)
	_rain_drops.position = Vector2(size.x * 0.5, -40)
	_rain_drops.direction = Vector2(-0.25, 1)
	_rain_drops.spread = 2.0
	_rain_drops.gravity = Vector2.ZERO
	_rain_drops.initial_velocity_min = 1900
	_rain_drops.initial_velocity_max = 2300
	_rain_drops.scale_amount_min = 1.0
	_rain_drops.scale_amount_max = 2.0
	_rain_drops.color = Color(0.6, 0.65, 0.85, 0.35)
	var tex := GradientTexture2D.new()
	tex.width = 2
	tex.height = 28
	var tg := Gradient.new()
	tg.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
	tex.gradient = tg
	tex.fill_to = Vector2(0, 1)
	_rain_drops.texture = tex
	_rain_drops.particle_flag_align_y = true
	_storm.add_child(_rain_drops)

	# letterbox
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 110
		if not top:
			bar.offset_top = -110
		_ui.add_child(bar)

	_flash = ColorRect.new()
	_flash.color = Color(0.92, 0.92, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash)

	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.custom_minimum_size = Vector2(1500, 0)
	_sub.offset_left = -750
	_sub.offset_right = 750
	_sub.offset_top = -230
	_sub.offset_bottom = -120
	_sub.add_theme_font_size_override("normal_font_size", 34)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	_ui.add_child(_sub)

	var hint := Label.new()
	hint.text = "Atla: Options / Esc" if Settings.language != "en" else "Skip: Options / Esc"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -360
	hint.offset_top = -90
	hint.offset_right = -40
	hint.offset_bottom = -50
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.add_theme_font_size_override("font_size", 22)
	_ui.add_child(hint)

	_title = CenterContainer.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.visible = false
	var logo := TextureRect.new()
	if ResourceLoader.exists(LOGO):
		logo.texture = load(LOGO)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.custom_minimum_size = Vector2(900, 500)
		_title.add_child(logo)
	else:
		var l := Label.new()
		l.text = Settings.t("title")
		l.add_theme_font_size_override("font_size", 96)
		_title.add_child(l)

	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	_ui.add_child(_title)   # above the fade, so it shows on black
	_ui.move_child(_sub, -1)
	_ui.move_child(hint, -1)


## The real Room 1, frozen: nobody can move, the intro drives the camera and the two characters.
func _load_room() -> void:
	_room = load(ROOM).instantiate()
	add_child(_room)
	for n in get_tree().get_nodes_in_group("cutaway"):
		if _room.is_ancestor_of(n):
			n.visible = false
	_kaya = _room.get_node("Kaya")
	_lira = _room.get_node("Lira")
	for p in [_kaya, _lira]:
		p.device = 99                       # no controller drives them
		p.set_physics_process(false)
		p.set_process_unhandled_input(false)
	for n in ["Exit", "Page"]:
		var node := _room.get_node_or_null(n)
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	var anim := _kaya_anim()
	anim.death_impact_time = 0.0
	anim.die()
	var ap: AnimationPlayer = _kaya.get_node("Model").find_child("AnimationPlayer", true, false)
	ap.advance(10.0)                        # already lying on the floor
	_face(_kaya, _kaya.position + Vector3(0, 0, 1))
	for n in ["Lamp", "CageGlow", "CorridorLamp"]:
		var l := _room.get_node_or_null(n) as OmniLight3D
		if l:
			_lamps.append(l)
			_lamp_energy.append(l.light_energy)
	_cam = Camera3D.new()
	_cam.fov = 50
	_room.add_child(_cam)
	_cam.current = true
