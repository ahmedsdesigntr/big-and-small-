extends Node
## Intro cinematic, under 60 s. Built in code so it needs no editor work.
##   1. The old page (about 17 s): thunder and a battle cry as the war is drawn in ink, embers fly, the page shakes;
##      whispers as the giants and fairies speak badly of each other; then the whole page, and it burns away.
##   2. Room 1 (the real level): Kaya gets up, Lira is in the cage, they argue, Mavren's voice answers. Title.
## Then `finished` is emitted (main.gd starts Room 1). Skip: Options / Esc / Enter / Cross.
## Voices: audio/voice/intro (Turkish), sounds: audio/sfx (intro_war, intro_whisper, intro_burn), art: scenes/intro/art.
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
const RED := "#8b1a10"
## Drawings on the page: file, cell, wide (16:9) or square.
const DRAWINGS := {
	"battle": [Vector2i(2, 0), true], "elders": [Vector2i(1, 0), true],
	"peoples": [Vector2i(0, 0), false], "ruin": [Vector2i(2, 1), false], "book": [Vector2i(1, 1), false],
}
## The three lines: words written on the page [Turkish, English] (bbcode, the hateful words in red).
const WORDS := {
	"N_01_NARRATOR": ["Zamanın başlangıcından beri… devler ve periler [color=%s]savaştı[/color]." % RED,
			"Since the beginning of time… giants and fairies have been at [color=%s]war[/color]." % RED],
	"N_02_NARRATOR": ["Devler, perilere [color=%s]haşere[/color] dedi… Periler, devlere [color=%s]vahşi[/color]." % [RED, RED],
			"Giants called the fairies [color=%s]pests[/color]… Fairies called the giants [color=%s]brutes[/color]." % [RED, RED]],
	"N_03_NARRATOR": ["Ve bu [color=%s]nefret[/color]…\nhiç bitmedi." % RED, "And this [color=%s]hatred[/color]…\nnever ended." % RED],
}

const LINES := {
	"I_03_KAYA": ["Neredeyim ben? Burası benim dağım değil.", "Where... where am I? This is not my mountain."],
	"I_04_LIRA": ["Bir dev. Tabii ya. Kilitlenecek onca yaratık varken...", "A giant. Of course. Of all the creatures to be locked up with..."],
	"I_05_KAYA": ["Bir peri mi? Bunu sen mi yaptın, küçük böcek?", "A fairy? Did you do this, little bug?"],
	"I_06_LIRA": ["Kuş kafesindeyim, dâhi. Bunu ben yapmışım gibi mi duruyor?", "I'm in a birdcage, genius. Does it look like I did this?"],
	"I_07_MAVREN": ["Kitabımdan dört sayfa koparıldı. Onları birlikte bulun, kapılar açılsın.",
			"Four pages were torn from my book. Find them, together, and the doors will open."],
	"I_08_KAYA": ["Birlikte mi? Onunla mı?", "Together? With HER?"],
	"I_09_LIRA": ["Kafeste kalmayı tercih ederim.", "I'd rather stay in the cage."],
	"I_10_MAVREN": ["O zaman ikiniz de sonsuza dek burada kalırsınız.", "Then you will both stay here forever."],
}
const NAMES := {"MAVREN": "Mavren", "KAYA": "Kaya", "LIRA": "Lira"}
const COLORS := {"MAVREN": Color(0.78, 0.68, 1.0), "KAYA": Color(1.0, 0.72, 0.45), "LIRA": Color(0.55, 0.8, 1.0)}

## Ink appears with a ragged edge sweeping left to right.
## Ink appears with a ragged edge sweeping left to right, glowing like hot embers as it is drawn.
const INK_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, UV * 1.7).r;
	float edge = UV.x * 0.55 + n * 0.45;
	float p = progress * 1.12;
	float shown = smoothstep(edge - 0.06, edge, p);
	float hot = smoothstep(edge - 0.12, edge - 0.02, p) * (1.0 - smoothstep(edge - 0.02, edge + 0.04, p - 0.1));
	vec3 col = mix(c.rgb, vec3(1.0, 0.45, 0.08), clamp(hot * (1.0 - progress), 0.0, 1.0));
	COLOR = vec4(col, c.a * shown);
}
"""

## The page burns away from its edges: black where burned, a glowing band at the fire's edge.
const BURN_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec2 uv = SCREEN_UV;
	float n = texture(noise_tex, uv * vec2(2.4, 1.35)).r;
	float d = min(min(uv.x, 1.0 - uv.x) * 1.6, min(uv.y, 1.0 - uv.y));
	float v = d * 1.6 + n * 0.55;
	float burned = 1.0 - smoothstep(progress - 0.015, progress, v);
	float band = smoothstep(progress - 0.0, progress + 0.05, v) * (1.0 - smoothstep(progress + 0.05, progress + 0.11, v));
	vec3 fire = mix(vec3(1.0, 0.25, 0.02), vec3(1.0, 0.85, 0.35), band);
	COLOR = vec4(mix(fire * band * 2.2, vec3(0.0), burned), max(burned, band));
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


# ---------------------------------------------------------------- 1. the old page
func _page_scene() -> void:
	_music_play("res://audio/music/epic_orchestral.mp3", -20.0)
	var p := _build_page()
	var rig: Control = p.rig
	var page: Control = p.page
	_ui.add_child(rig)
	_ui.move_child(rig, 0)
	var embers: CPUParticles2D = p.embers
	# the war: thunder, a battle cry, the drawing burns into the page, the page shakes
	_view_cell(page, Vector2i(2, 0), 0.0, 1.12)
	_fade.color.a = 0.0
	_sfx("res://audio/sfx/intro_war.ogg", -3.0)
	_flash_screen(Color(1.0, 0.95, 0.85), 0.9, 0.5)
	_shake_rig(rig, 0.9, 26.0)
	_ink_in(p.ink.battle, 1.3)
	embers.emitting = true
	_view_cell(page, Vector2i(2, 0), 5.6, 1.0)
	await _wait(0.8)
	if _done: return
	_flash_screen(Color(0.9, 0.2, 0.05), 0.45, 0.6)
	var n1 := _play_voice("N_01_NARRATOR")
	_write(p.words, "N_01_NARRATOR", n1)
	await _wait(n1 + 0.15)
	if _done: return
	# the whispers: cold, dark, the page closes in
	embers.emitting = false
	var ash: CPUParticles2D = p.ash
	ash.emitting = true
	_sfx("res://audio/sfx/intro_whisper.ogg", -4.0)
	create_tween().tween_property(page, "modulate", Color(0.72, 0.7, 0.86), 1.2)
	create_tween().tween_property(p.vignette, "modulate:a", 1.0, 1.2)
	_view_cell(page, Vector2i(1, 0), 0.8, 1.0)
	await _wait(0.6)
	if _done: return
	_ink_in(p.ink.elders, 1.6)
	_drift(page, Vector2i(1, 0), 6.5)
	var n2 := _play_voice("N_02_NARRATOR")
	_write(p.words, "N_02_NARRATOR", n2)
	await _wait(n2 + 0.1)
	if _done: return
	# the whole page: every drawing at once, the hatred that never ended, then it burns
	ash.emitting = false
	embers.emitting = true
	create_tween().tween_property(page, "modulate", Color(1, 0.92, 0.85), 1.0)
	var s := 1920.0 / PAGE.x
	if _page_tween:
		_page_tween.kill()
	_page_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_page_tween.tween_property(page, "scale", Vector2(s, s), 1.4)
	_page_tween.tween_property(page, "position", Vector2(0, (1080.0 - PAGE.y * s) * 0.5), 1.4)
	for n in ["peoples", "ruin", "book"]:
		_ink_in(p.ink[n], 1.0)
	for c in p.corners:
		_ink_in(c, 1.2)
	var n3 := _play_voice("N_03_NARRATOR")
	_write(p.words, "N_03_NARRATOR", n3)
	await _wait(n3 - 0.6)
	if _done: return
	_sfx("res://audio/sfx/intro_burn.ogg", -2.0)
	var burn: ColorRect = p.burn
	var m: ShaderMaterial = burn.material
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), -0.2, 1.35, 2.2).set_ease(Tween.EASE_IN)
	create_tween().tween_property(_music, "volume_db", -34.0, 2.0)
	await _wait(2.2)
	if _done: return
	_fade.color.a = 1.0
	rig.queue_free()


## Writes a line's words in ink as it is read (the words sit in their own spot on the page).
func _write(words: Dictionary, id: String, seconds: float) -> void:
	var label: RichTextLabel = words[id]
	label.visible_ratio = 0.0
	create_tween().tween_property(label, "visible_ratio", 1.0, seconds * 0.85)


func _flash_screen(color: Color, alpha: float, seconds: float) -> void:
	var f := ColorRect.new()
	f.color = Color(color, alpha)
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(f)
	_ui.move_child(f, 1)
	var t := create_tween()
	t.tween_property(f, "color:a", 0.0, seconds)
	t.tween_callback(f.queue_free)


## Shakes the page's frame (not the page, so the camera moves on it are untouched).
func _shake_rig(rig: Control, seconds: float, strength: float) -> void:
	var t := create_tween()
	var steps := int(seconds / 0.04)
	for i in steps:
		var k := strength * (1.0 - float(i) / steps)
		t.tween_property(rig, "position", Vector2(randf_range(-k, k), randf_range(-k, k)), 0.04)
	t.tween_property(rig, "position", Vector2.ZERO, 0.05)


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
	await _wait(0.25)
	if _done or not is_instance_valid(page):
		return
	var s := 1920.0 / CELL.x * 1.08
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
	await _fade_to(0.0, 0.8)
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
	_shot(two + Vector3(-0.5, 5.2, 7.8), two + Vector3(0, 1.6, 0), two + Vector3(0.3, 4.8, 7.2), 4.0)   # inside the front wall (z 11), over the rocking chair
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
	_shot(mid + Vector3(0, 3.5, 7.6), mid + Vector3(0, 1.5, 0), mid + Vector3(0, 8.2, 8.0), 6.5)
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
	_shot(mid + Vector3(0, 8.8, 8.2), mid + Vector3(0, 1, 0), mid + Vector3(0, 7.4, 7.6), 6.0)   # under the ceiling (y 10), inside the front wall (z 11)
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
	await _wait(1.8)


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


func _noise_tex(freq: float) -> NoiseTexture2D:
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	var fnl := FastNoiseLite.new()
	fnl.frequency = freq
	noise.noise = fnl
	noise.seamless = true
	return noise


func _dot(color: Color, soft: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([color, Color(color, 0.0)])
	if not soft:
		g.offsets = PackedFloat32Array([0.35, 1.0])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## Rising particles over the page: glowing embers (war) or grey ash (whispers).
func _particles(ember: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 140 if ember else 90
	p.lifetime = 3.5 if ember else 5.0
	p.preprocess = 0.0
	p.emitting = false
	p.position = Vector2(960, 1140)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(1100, 30)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2(0, -40 if ember else -10)
	p.initial_velocity_min = 220.0 if ember else 60.0
	p.initial_velocity_max = 480.0 if ember else 140.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.scale_amount_min = 0.25 if ember else 0.6
	p.scale_amount_max = 0.9 if ember else 1.6
	p.texture = _dot(Color(1.0, 0.55, 0.15) if ember else Color(0.3, 0.28, 0.34, 0.55), ember)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	p.color_ramp = ramp
	if ember:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = m
	return p


func _build_page() -> Dictionary:
	var rig := Control.new()           # shaken; holds the page and everything drawn over it
	rig.size = Vector2(1920, 1080)
	rig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var table := ColorRect.new()       # the dark table around the page
	table.color = Color(0.04, 0.025, 0.02)
	table.position = Vector2(-200, -200)
	table.size = Vector2(2320, 1480)
	rig.add_child(table)
	var page := Control.new()
	page.size = PAGE
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rig.add_child(page)
	var paper := TextureRect.new()
	paper.texture = load(ART + "paper.jpg")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = PAGE
	page.add_child(paper)
	var noise := _noise_tex(0.02)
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
	var inks := {}
	for n in DRAWINGS:
		var origin := Vector2(DRAWINGS[n][0]) * CELL
		if DRAWINGS[n][1]:   # wide drawing on top, its words below
			inks[n] = make_ink.call("ink_%s.png" % n, origin + Vector2(250, 55), Vector2(940, 524))
		else:
			inks[n] = make_ink.call("ink_%s.png" % n, origin + Vector2(380, 60), Vector2(680, 680))
	var en := 1 if Settings.language == "en" else 0
	var words := {}
	var spots := {   # where each line is written: position, size, font size
		"N_01_NARRATOR": [Vector2(2, 0) * CELL + Vector2(120, 560), Vector2(1200, 170), 50],
		"N_02_NARRATOR": [Vector2(1, 0) * CELL + Vector2(120, 560), Vector2(1200, 170), 50],
		"N_03_NARRATOR": [Vector2(0, 1) * CELL + Vector2(100, 120), CELL - Vector2(200, 240), 150],
	}
	for id in spots:
		var spot: Array = spots[id]
		var label := RichTextLabel.new()
		label.bbcode_enabled = true
		label.scroll_active = false
		label.position = spot[0]
		label.size = spot[1]
		label.text = "[center]%s[/center]" % WORDS[id][en]
		label.add_theme_font_override("normal_font", _font(600))
		label.add_theme_font_size_override("normal_font_size", spot[2])
		label.add_theme_color_override("default_color", ink_color)
		label.add_theme_constant_override("line_separation", 4)
		label.visible_ratio = 0.0
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(label)
		words[id] = label
	var corners := []
	var c := Vector2(520, 520)
	corners.append(make_ink.call("ink_corner.png", Vector2(60, 50), c))
	corners.append(make_ink.call("ink_corner.png", Vector2(PAGE.x - 60 - c.x, 50), c, Vector2(-1, 1)))
	corners.append(make_ink.call("ink_corner.png", Vector2(60, PAGE.y - 50 - c.y), c, Vector2(1, -1)))
	corners.append(make_ink.call("ink_corner.png", PAGE - Vector2(60, 50) - c, c, Vector2(-1, -1)))
	# candlelight vignette, darker during the whispers
	var vignette := TextureRect.new()
	var vg := Gradient.new()
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.25), Color(0.02, 0.0, 0.04, 0.92)])
	vg.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.05, 0.5)
	vignette.texture = vt
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.size = Vector2(1920, 1080)
	vignette.modulate.a = 0.55
	rig.add_child(vignette)
	var embers := _particles(true)
	rig.add_child(embers)
	var ash := _particles(false)
	rig.add_child(ash)
	var burn := ColorRect.new()
	burn.size = Vector2(1920, 1080)
	burn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bm := ShaderMaterial.new()
	var bs := Shader.new()
	bs.code = BURN_SHADER
	bm.shader = bs
	bm.set_shader_parameter("noise_tex", _noise_tex(0.012))
	bm.set_shader_parameter("progress", -0.2)
	burn.material = bm
	rig.add_child(burn)
	return {"rig": rig, "page": page, "ink": inks, "words": words, "corners": corners,
			"vignette": vignette, "embers": embers, "ash": ash, "burn": burn}


## The real Room 1, frozen: nobody can move, the intro drives the camera and the two characters.
func _load_room() -> void:
	_room = load(ROOM).instantiate()
	add_child(_room)
	if Settings.touch and get_parent().get("polish"):
		get_parent().polish.apply_quality(_room)   # the phone's lighter drawing for the film's room too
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
	_hint.visible = not Settings.touch   # the phone has a Skip button
	_ui.add_child(_hint)
