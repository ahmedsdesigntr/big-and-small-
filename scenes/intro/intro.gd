extends Node
## Intro cinematic, about 75 s. Built in code so it needs no editor work.
##   1. The manuscript: a full-screen old page. A storyteller reads the lost history; the camera travels across
##      the page while each drawing and its words appear in ink. At the end the whole page is seen at once.
##   2. Room 1 (the real level): Kaya gets up, Lira is in the cage, they argue, Mavren's voice answers. Title.
## Then `finished` is emitted (main.gd starts Room 1). Skip: Options / Esc / Enter / Cross.
## Voices: audio/voice/intro (Turkish), sounds: audio/sfx, music: audio/music, art: scenes/intro/art.
## Subtitles and the words on the page follow Settings.language.

signal finished

const VOICE := "res://audio/voice/intro/%s.ogg"
const ART := "res://scenes/intro/art/"
const ROOM := "res://scenes/rooms/room_01.tscn"
const LOGO := "res://ui/logo.png"
const FONT := "res://ui/fonts/EBGaramond.ttf"

## The page: 3 x 2 cells of 1440 x 810; the camera shows one cell full screen, then the whole page.
const CELL := Vector2(1440, 810)
const PAGE := Vector2(4320, 1620)
## Each beat of the story: the voice line, the cell, the drawing, and the words written beside it [Turkish, English].
## "until": the beat ends part-way through its line; the next beat (no voice of its own) gets the rest of it.
const BEATS := [
	{"voice": "N_01_NARRATOR", "cell": Vector2i(0, 0), "ink": "peoples",
		"text": ["Çok eski zamanlarda dünya iki halkındı: dağların gölgesinde yaşayan devlerin… ve ormanların ışığında yaşayan perilerin.",
			"Long ago, the world belonged to two peoples: the giants, in the shadow of the mountains… and the fairies, in the light of the forests."]},
	{"voice": "N_02_NARRATOR", "cell": Vector2i(1, 0), "ink": "elders",
		"text": ["Ama aralarında barış hiç olmadı. Her dev, perilerin birer haşere olduğunu duyarak büyüdü… her peri de devlerin birer vahşi olduğunu.",
			"But there was never peace between them. Every giant grew up hearing that fairies were pests… every fairy, that giants were brutes."]},
	{"voice": "N_03_NARRATOR", "cell": Vector2i(2, 0), "ink": "battle", "until": 0.5,
		"text": ["Nesiller boyu savaştılar.", "For generations they fought."]},
	{"voice": "", "cell": Vector2i(2, 1), "ink": "ruin",
		"text": ["Ormanlar yandı… dağlar yıkıldı.", "Forests burned… mountains fell."]},
	{"voice": "N_04_NARRATOR", "cell": Vector2i(1, 1), "ink": "book",
		"text": ["Ve kimse bu savaşın nasıl başladığını hatırlamadı… Çünkü gerçeği anlatan sayfalar çoktan koparılmıştı.",
			"And no one remembered how the war began… because the pages that told the truth had long been torn away."]},
]
const PAGE_TITLE := ["Devlerin ve Perilerin\nKayıp Tarihi", "The Lost History of\nGiants and Fairies"]

const LINES := {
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

## Ink appears with a ragged edge sweeping left to right.
const INK_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, UV * 1.7).r;
	float edge = UV.x * 0.55 + n * 0.45;
	float shown = smoothstep(edge - 0.06, edge, progress * 1.12);
	COLOR = vec4(c.rgb, c.a * shown);
}
"""

var _done := false
var _ui: CanvasLayer
var _fade: ColorRect
var _sub: RichTextLabel
var _title: Control
var _hint: Label
var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _cam: Camera3D
var _cam_tween: Tween
var _page_tween: Tween
var _look := Vector3.ZERO
# the room
var _room: Node3D
var _kaya: CharacterBody3D
var _lira: CharacterBody3D
var _lamps: Array[OmniLight3D] = []
var _lamp_energy: Array[float] = []
var _flicker := 0.0


func _ready() -> void:
	_build_audio()
	_build_ui()
	_cam = Camera3D.new()
	_cam.fov = 50
	add_child(_cam)
	_run()


# ================================================================ timeline

func _run() -> void:
	await _page_scene()
	if _done: return
	await _room_scene()
	if _done: return
	_finish()


# ---------------------------------------------------------------- 1. the manuscript
func _page_scene() -> void:
	_music_play("res://audio/music/epic_orchestral.mp3", -18.0)
	var p := _build_page()
	var page: Control = p.page
	_ui.add_child(page)
	_ui.move_child(page, 0)
	_view_cell(page, Vector2i(0, 0), 0.0, 1.0)
	await _fade_to(0.0, 1.2)
	if _done: return
	var rest := 0.0
	for i in BEATS.size():
		var beat: Dictionary = BEATS[i]
		var item: Dictionary = p.items[i]
		if i > 0:
			_view_cell(page, beat.cell, 0.7, 1.0)
			await _wait(0.4)
			if _done: return
		var length := rest
		if beat.voice != "":
			length = _play_voice(beat.voice)
		_drift(page, beat.cell, length + 0.6)
		_ink_in(item.ink, 2.6)
		var words: Label = item.text
		create_tween().tween_property(words, "visible_ratio", 1.0, length * 0.88)
		var hold := length
		if beat.has("until"):
			hold = length * float(beat.until)
			rest = length - hold
		else:
			hold += 0.35
		await _wait(hold)
		if _done: return
	# the whole page at once, with its title
	var s := 1920.0 / PAGE.x
	if _page_tween:
		_page_tween.kill()
	_page_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_page_tween.tween_property(page, "scale", Vector2(s, s), 2.2)
	_page_tween.tween_property(page, "position", Vector2(0, (1080.0 - PAGE.y * s) * 0.5), 2.2)
	var title: Label = p.title
	create_tween().tween_property(title, "visible_ratio", 1.0, 1.6).set_delay(0.6)
	for c in p.corners:
		_ink_in(c, 1.6)
	await _wait(3.0)
	if _done: return
	create_tween().tween_property(_music, "volume_db", -30.0, 1.0)
	await _fade_to(1.0, 1.0)
	page.queue_free()


## Camera on one cell of the page (the page Control is moved and scaled; zoom 1 = the cell fills the screen).
func _view_cell(page: Control, cell: Vector2i, seconds: float, zoom: float) -> void:
	var s := 1920.0 / CELL.x * zoom
	var pos := Vector2(960, 540) - (Vector2(cell) + Vector2(0.5, 0.5)) * CELL * s
	if _page_tween:
		_page_tween.kill()
	if seconds <= 0.0:
		page.scale = Vector2(s, s)
		page.position = pos
		return
	_page_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_page_tween.tween_property(page, "scale", Vector2(s, s), seconds)
	_page_tween.tween_property(page, "position", pos, seconds)


## A slow push-in on the cell while it is read (starts once the pan to it has ended).
func _drift(page: Control, cell: Vector2i, seconds: float) -> void:
	await _wait(0.45)
	if _done or not is_instance_valid(page):
		return
	var s := 1920.0 / CELL.x * 1.04
	if _page_tween:
		_page_tween.kill()
	_page_tween = create_tween().set_parallel()
	_page_tween.tween_property(page, "scale", Vector2(s, s), seconds)
	_page_tween.tween_property(page, "position", Vector2(960, 540) - (Vector2(cell) + Vector2(0.5, 0.5)) * CELL * s, seconds)


func _ink_in(ink: CanvasItem, seconds: float) -> void:
	var m: ShaderMaterial = ink.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), 0.0, 1.0, seconds)


# ---------------------------------------------------------------- 2. Room 1
func _room_scene() -> void:
	_load_room()
	_music_crossfade("res://audio/music/dark_melodic.mp3", -18.0, 2.0)
	# Kaya on the floor, waking up; the camera follows him as he stands
	_shot(_kaya.position + Vector3(5.5, 1.6, 2.5), _kaya.position + Vector3(0, 0.8, 0),
			_kaya.position + Vector3(6.5, 2.6, 3.5), 4.0, _kaya.position + Vector3(0, 3.8, 0))
	await _fade_to(0.0, 1.2)
	if _done: return
	_kaya_anim().revive()                  # plays get_up
	await _wait(0.9)
	if _done: return
	await _say("I_03_KAYA", 0.15)
	if _done: return
	# Lira in the cage
	_face(_lira, _lira.position + Vector3(-0.6, 0, 1))
	_shot(_lira.position + Vector3(-0.25, 0.5, 1.75), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.18, 0.48, 1.55), 5.0)
	await _say("I_04_LIRA", 0.15)
	if _done: return
	# both of them; the giant turns to the cage and walks a step closer
	_face(_kaya, _lira.position)
	var two := (_kaya.position + _lira.position) * 0.5
	_shot(two + Vector3(-0.5, 3.0, 9.5), two + Vector3(0, 2.0, 0), two + Vector3(0.3, 2.8, 8.5), 4.0)
	_step(_kaya, _lira.position, 1.6, 1.2)
	await _say("I_05_KAYA", 0.15)
	if _done: return
	_face(_lira, _kaya.position)
	_shot(_lira.position + Vector3(-0.1, 0.45, 1.9), _lira.position + Vector3(0, 0.45, 0),
			_lira.position + Vector3(-0.05, 0.4, 1.6), 4.5)
	await _say("I_06_LIRA", 0.15)
	if _done: return
	# Mavren's voice fills the house: wide, rising, the lamps flicker
	var mid := (_kaya.position + _lira.position) * 0.5
	_shot(mid + Vector3(0, 3.5, 11), mid + Vector3(0, 1.5, 0), mid + Vector3(0, 8.5, 13.5), 6.5)
	_flicker = 6.0
	_sfx("res://audio/sfx/thunder_2.ogg", -10.0)
	await _wait(0.2)
	if _done: return
	await _say("I_07_MAVREN", 0.15)
	if _done: return
	_shot(_kaya.position + Vector3(1.5, 4.0, 6.0), _kaya.position + Vector3(0, 3.6, 0),
			_kaya.position + Vector3(1.3, 4.1, 5.4), 3.0)
	_anim_node(_kaya, "open_door", 1.3)    # throws his arms out: "with HER?"
	await _say("I_08_KAYA", 0.15)
	if _done: return
	_face(_lira, _lira.position + Vector3(1, 0, -0.3))
	_shot(_lira.position + Vector3(-0.22, 0.5, 1.7), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.18, 0.48, 1.55), 3.0)
	await _say("I_09_LIRA", 0.15)
	if _done: return
	_shot(mid + Vector3(0, 8.8, 15), mid + Vector3(0, 1, 0), mid + Vector3(0, 7.4, 12.5), 6.0)   # stays under the ceiling (y 10)
	_dim_lamps(0.25, 4.0)
	await _say("I_10_MAVREN", 0.0)
	if _done: return
	create_tween().tween_property(_music, "volume_db", -40.0, 1.6)
	await _fade_to(1.0, 1.2)
	if _done: return
	_sub.visible = false
	_title.visible = true
	_title.modulate.a = 0.0
	create_tween().tween_property(_title, "modulate:a", 1.0, 0.8)
	_sfx("res://audio/sfx/thunder_1.ogg", -6.0)
	await _wait(2.2)


# ================================================================ input, end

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
	for p in [_voice, _music]:
		if is_instance_valid(p):
			p.stop()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	if _cam and _cam.is_inside_tree() and _cam.position != _look:
		_cam.look_at(_look)
	if _flicker > 0.0:
		_flicker -= delta
		for i in _lamps.size():
			_lamps[i].light_energy = _lamp_energy[i] * (randf_range(0.15, 1.0) if _flicker > 0.0 else 1.0)


# ================================================================ helpers: time, sound, text

func _wait(seconds: float) -> void:
	await get_tree().create_timer(maxf(seconds, 0.0)).timeout


func _fade_to(alpha: float, seconds: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", alpha, seconds)
	await t.finished


## Starts a voice line and returns its length (by length, not `finished`: works with any audio driver).
func _play_voice(id: String) -> float:
	_voice.stream = load(VOICE % id)
	_voice.play()
	return _voice.stream.get_length()


func _show_sub(id: String) -> void:
	var who := id.get_slice("_", 2)
	var text: String = LINES[id][1 if Settings.language == "en" else 0]
	_sub.text = "[center][color=#%s]%s[/color]\n%s[/center]" % [COLORS[who].to_html(false), NAMES[who], text]
	_sub.visible = true


## Plays one line with its subtitle and waits until it ends (plus `gap`).
func _say(id: String, gap: float) -> void:
	_show_sub(id)
	var length := _play_voice(id)
	await _wait(length + gap)
	if not _done:
		_sub.visible = false


## The game's buses (scripts/sound.gd), so the volume setting applies; Master if a bus is missing.
func _bus(name: String) -> StringName:
	return StringName(name) if AudioServer.get_bus_index(name) != -1 else &"Master"


func _sfx(path: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	p.bus = _bus("SFX")
	add_child(p)
	p.play()
	get_tree().create_timer(p.stream.get_length() + 0.5).timeout.connect(p.queue_free)


func _looped(path: String) -> AudioStream:
	var s: AudioStream = load(path).duplicate()
	if "loop" in s:
		s.loop = true
	return s


func _music_play(path: String, db: float) -> void:
	_music.stream = _looped(path)
	_music.volume_db = db
	_music.play()


func _music_crossfade(path: String, db: float, seconds: float) -> void:
	var old := _music
	_music = AudioStreamPlayer.new()
	_music.bus = _bus("Music")
	add_child(_music)
	_music.stream = _looped(path)
	_music.volume_db = -40.0
	_music.play()
	var t := create_tween().set_parallel()
	t.tween_property(old, "volume_db", -40.0, seconds)
	t.tween_property(_music, "volume_db", db, seconds)
	t.chain().tween_callback(old.queue_free)


# ================================================================ helpers: camera, characters

## Camera: jumps to `from`, looks at `target`, then glides to `to` over `seconds`
## (the look point glides to `target_to` if given, e.g. to follow someone standing up).
func _shot(from: Vector3, target: Vector3, to: Vector3, seconds: float, target_to = null) -> void:
	if _cam_tween:
		_cam_tween.kill()               # a shot that ran long must not drag the next one back
	_cam.current = true
	_cam.position = from
	_look = target
	var t := create_tween().set_parallel()
	_cam_tween = t
	t.tween_property(_cam, "position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if target_to != null:
		t.tween_property(self, "_look", target_to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Turns something to look at a point (same rule as player.gd: rotation 0 faces -Z).
func _face(body: Node3D, point: Vector3, seconds := 0.6) -> void:
	var d := point - body.position
	create_tween().tween_property(body, "rotation:y", atan2(-d.x, -d.z), seconds)


## A one-shot on the room's characters (through their own AnimationPlayer), then back to idle.
func _anim_node(body: Node3D, name: String, speed := 1.0) -> void:
	var ap: AnimationPlayer = body.get_node("Model").find_child("AnimationPlayer", true, false)
	if ap.has_animation(name):
		ap.play(name, 0.2, speed)
		get_tree().create_timer(ap.get_animation(name).length / speed).timeout.connect(func() -> void:
			if is_instance_valid(ap) and ap.current_animation == name:
				ap.play("idle", 0.3))


## Kaya walks `distance` metres toward a point (walk animation, then idle).
func _step(body: Node3D, toward: Vector3, distance: float, seconds: float) -> void:
	var ap: AnimationPlayer = body.get_node("Model").find_child("AnimationPlayer", true, false)
	var dir := toward - body.position
	dir.y = 0
	var target := body.position + dir.normalized() * distance
	ap.play("walk", 0.25, 0.8)
	var t := create_tween()
	t.tween_property(body, "position", target, seconds)
	t.tween_callback(func() -> void: ap.play("idle", 0.3))


func _kaya_anim() -> Node:
	return _kaya.get_node("Animator")


func _dim_lamps(to: float, seconds: float) -> void:
	var t := create_tween().set_parallel()
	for i in _lamps.size():
		t.tween_property(_lamps[i], "light_energy", _lamp_energy[i] * to, seconds)


# ================================================================ builders

func _font(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(FONT)
	f.variation_opentype = {"wght": weight}
	return f


func _build_page() -> Dictionary:
	var page := Control.new()
	page.size = PAGE
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var table := ColorRect.new()   # the dark table around the page, seen when the whole page shows
	table.color = Color(0.05, 0.035, 0.025)
	table.position = -PAGE
	table.size = PAGE * 3.0
	page.add_child(table)
	var paper := TextureRect.new()
	paper.texture = load(ART + "paper.jpg")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = PAGE
	page.add_child(paper)
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.02
	noise.noise = fnl
	noise.seamless = true
	var shader := Shader.new()
	shader.code = INK_SHADER
	var ink_color := Color(0.22, 0.12, 0.04, 0.95)
	var make_ink := func(file: String, pos: Vector2, size: Vector2, flip := Vector2.ONE) -> TextureRect:
		var t := TextureRect.new()
		t.texture = load(ART + file)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = size
		t.position = pos
		t.flip_h = flip.x < 0
		t.flip_v = flip.y < 0
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("noise_tex", noise)
		m.set_shader_parameter("progress", 0.0)
		t.material = m
		page.add_child(t)
		return t
	var en := 1 if Settings.language == "en" else 0
	var items := []
	for beat in BEATS:
		var origin := Vector2(beat.cell) * CELL
		var wide: bool = beat.ink in ["battle", "elders"]
		var ink: TextureRect
		var text := Label.new()
		if wide:   # wide drawing on top, words below
			ink = make_ink.call("ink_%s.png" % beat.ink, origin + Vector2(310, 50), Vector2(820, 457))
			text.position = origin + Vector2(170, 515)
			text.size = Vector2(1100, 190)
		else:      # square drawing on the left, words beside it
			ink = make_ink.call("ink_%s.png" % beat.ink, origin + Vector2(110, 95), Vector2(620, 620))
			text.position = origin + Vector2(780, 150)
			text.size = Vector2(560, 520)
		text.text = beat.text[en]
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_override("font", _font(560))
		text.add_theme_font_size_override("font_size", 40 if wide else 44)
		text.add_theme_constant_override("line_spacing", 6)
		text.add_theme_color_override("font_color", ink_color)
		text.visible_ratio = 0.0
		page.add_child(text)
		items.append({"ink": ink, "text": text})
	# the empty cell holds the page's title, written when the whole page is seen
	var title := Label.new()
	title.text = PAGE_TITLE[en]
	title.position = Vector2(0, 1) * CELL + Vector2(120, 140)
	title.size = CELL - Vector2(240, 280)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", _font(700))
	title.add_theme_font_size_override("font_size", 104)
	title.add_theme_color_override("font_color", ink_color)
	title.visible_ratio = 0.0
	page.add_child(title)
	# vine flourishes in the four corners
	var corners := []
	var c := Vector2(520, 520)
	corners.append(make_ink.call("ink_corner.png", Vector2(60, 50), c))
	corners.append(make_ink.call("ink_corner.png", Vector2(PAGE.x - 60 - c.x, 50), c, Vector2(-1, 1)))
	corners.append(make_ink.call("ink_corner.png", Vector2(60, PAGE.y - 50 - c.y), c, Vector2(1, -1)))
	corners.append(make_ink.call("ink_corner.png", PAGE - Vector2(60, 50) - c, c, Vector2(-1, -1)))
	return {"page": page, "items": items, "title": title, "corners": corners}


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
	for n in ["Lamp", "CageGlow", "CorridorLamp"]:
		var l := _room.get_node_or_null(n) as OmniLight3D
		if l:
			_lamps.append(l)
			_lamp_energy.append(l.light_energy)
	_cam.current = true


func _build_audio() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = 2.0
	_voice.bus = _bus("SFX")
	add_child(_voice)
	_music = AudioStreamPlayer.new()
	_music.bus = _bus("Music")
	add_child(_music)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 4
	add_child(_ui)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 70
		if not top:
			bar.offset_top = -70
		_ui.add_child(bar)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	_title = CenterContainer.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.visible = false
	if ResourceLoader.exists(LOGO):
		var logo := TextureRect.new()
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
	_ui.add_child(_title)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -760
	_sub.offset_right = 760
	_sub.offset_top = -195
	_sub.offset_bottom = -90
	_sub.add_theme_font_size_override("normal_font_size", 34)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	_ui.add_child(_sub)
	_hint = Label.new()
	_hint.text = "Atla: Options / Esc" if Settings.language != "en" else "Skip: Options / Esc"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -360
	_hint.offset_top = -58
	_hint.offset_right = -40
	_hint.offset_bottom = -24
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_hint.add_theme_font_size_override("font_size", 22)
	_ui.add_child(_hint)
