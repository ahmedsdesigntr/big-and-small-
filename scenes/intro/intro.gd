extends Node
## Intro cinematic, about 85 s. Built in code so it needs no editor work; every scene is a function below.
##   1. The scroll: a storyteller reads the old history; drawings and words appear in ink on a parchment.
##   2. The giants' tavern: Kaya and his friends laugh; Kaya calls for the last attack; the giants cheer.
##   3. The fairies' garden: Lira, among fireflies, says the giants must be stopped; the fairies cheer.
##   4. Split screen: Kaya and Lira walk an empty road, a purple light flashes, both faint.
##   5. Room 1 (the real level): Kaya gets up, Lira is in the cage, they argue, Mavren's voice answers. Title.
## Then `finished` is emitted (main.gd starts Room 1). Skip: Options / Esc / Enter / Cross.
## Voices: audio/voice/intro (Turkish), sounds: audio/sfx, music: audio/music, art: scenes/intro/art.
## Subtitles and the scroll text follow Settings.language.

signal finished

const VOICE := "res://audio/voice/intro/%s.ogg"
const ART := "res://scenes/intro/art/"
const PH := "res://art/environment/polyhaven/"
const ROOM := "res://scenes/rooms/room_01.tscn"
const LOGO := "res://ui/logo.png"
const KAYA_GLB := "res://scenes/characters/kaya.glb"
const NOX_GLB := "res://scenes/characters/nox.glb"
const FONT := "res://ui/fonts/EBGaramond.ttf"

## id: [Turkish, English]
const LINES := {
	"S_01_NARRATOR": [
		["Bir zamanlar, kadim çağlarda, devler ve periler bitmek bilmeyen bir savaş ve nefret içinde yaşardı.",
		"Her dev, perilerin birer haşere olduğunu duyarak büyür; her peri ise devlerin birer vahşi olduğunu.",
		"Bu savaş, zamanın başlangıcından beri vardı."],
		["Once upon a time, in the ancient ages, giants and fairies lived in endless war and hatred.",
		"Every giant grows up hearing that fairies are pests; every fairy, that giants are brutes.",
		"This war has existed since the beginning of time."]],
	"T_01_KAYA": ["Ha ha! Bu periler sonlarına geldi! Bir sonraki saldırıda işlerini bitirmeliyiz!",
			"Ha ha! These fairies have reached their end! We finish them in the next attack!"],
	"G_01_LIRA": ["Devler bize her seferinde zorbalık edemez! Buna artık bir son vermeliyiz!",
			"The giants can't keep bullying us every time! We have to put a stop to this!"],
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
## Narrator: when each of the three sentences starts and ends in S_01 (seconds, from the voice file)
const NARRATION_TIMES := [[0.1, 8.1], [8.2, 15.3], [15.35, 18.5]]
const NAMES := {"MAVREN": "Mavren", "KAYA": "Kaya", "LIRA": "Lira"}
const COLORS := {"MAVREN": Color(0.78, 0.68, 1.0), "KAYA": Color(1.0, 0.72, 0.45), "LIRA": Color(0.55, 0.8, 1.0)}
const SCROLL_SCALE := 1920.0 / 1376.0     ## the parchment art is 1376 px wide

const INK_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform float fade = 1.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float n = texture(noise_tex, UV * 1.7).r;
	float edge = UV.x * 0.55 + n * 0.45;
	float shown = smoothstep(edge - 0.06, edge, progress * 1.12);
	vec2 e = min(UV, 1.0 - UV);
	float vig = smoothstep(0.0, 0.07, min(e.x, e.y));
	COLOR = vec4(c.rgb, c.a * shown * vig * fade);
}
"""

var _done := false
var _ui: CanvasLayer
var _fade: ColorRect
var _flash: ColorRect
var _sub: RichTextLabel
var _title: Control
var _hint: Label
var _voice: AudioStreamPlayer
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _cam: Camera3D
var _cam_tween: Tween
var _look := Vector3.ZERO
var _set: Node3D                         ## the 3D set on screen now (tavern, garden, road); freed when the next starts
var _bobbers: Array[Dictionary] = []     ## {node, base, amp, freq, phase}: laughing bodies, hovering fairies
var _time := 0.0
var _shake := 0.0
var _split: Control
var _track: Array[Dictionary] = []       ## {cam, target, offset, look}: split-screen cameras follow the walkers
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
	await _scroll_scene()
	if _done: return
	await _tavern_scene()
	if _done: return
	await _garden_scene()
	if _done: return
	await _road_scene()
	if _done: return
	await _room_scene()
	if _done: return
	_finish()


# ---------------------------------------------------------------- 1. the scroll
func _scroll_scene() -> void:
	_music_play("res://audio/music/epic_orchestral.mp3", -17.0)
	var scroll := _build_scroll()
	_ui.add_child(scroll.root)
	_ui.move_child(scroll.root, 0)
	await _fade_to(0.0, 1.0)
	if _done: return
	# unroll from the middle
	var t := create_tween()
	t.tween_method(scroll.unroll, 0.0, 1.0, 1.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await _wait(1.3)
	if _done: return
	_play_voice("S_01_NARRATOR")
	var text: Label = scroll.text
	var sentences: Array = LINES["S_01_NARRATOR"][1 if Settings.language == "en" else 0]
	var inks: Array = [scroll.battle, scroll.elders, scroll.elders]
	var start := _time
	var text_fade: Tween
	for i in 3:
		var span: Array = NARRATION_TIMES[i]
		await _wait(start + span[0] - _time)
		if _done: return
		if text_fade:
			text_fade.kill()
		text.text = sentences[i]
		text.visible_ratio = 0.0
		text.modulate.a = 1.0
		var w := create_tween()
		w.tween_property(text, "visible_ratio", 1.0, (span[1] - span[0]) * 0.9)
		var ink: TextureRect = inks[i]
		if i < 2:
			ink.material.set_shader_parameter("fade", 1.0)
			var r := create_tween()
			r.tween_method(func(v: float) -> void: ink.material.set_shader_parameter("progress", v), 0.0, 1.0, 3.0)
		await _wait(start + span[1] - _time)
		if _done: return
		if i < 2:   # wipe the words for the next sentence (and the battle for the elders)
			var f := create_tween().set_parallel()
			text_fade = f
			f.tween_property(text, "modulate:a", 0.0, 0.1)
			if i == 0:
				var battle: TextureRect = scroll.battle
				create_tween().tween_method(func(v: float) -> void: battle.material.set_shader_parameter("fade", v), 1.0, 0.0, 0.5)
	await _wait(0.6)
	if _done: return
	# into the present: the scroll grows and the screen goes dark
	var root: Control = scroll.root
	var z := create_tween().set_parallel()
	z.tween_property(root, "scale", Vector2(1.25, 1.25), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	z.tween_property(root, "position", Vector2(-240, -135), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	z.tween_property(_fade, "color:a", 1.0, 1.0).set_delay(0.2)
	await z.finished
	root.queue_free()


# ---------------------------------------------------------------- 2. the giants' tavern
func _tavern_scene() -> void:
	var t := _build_tavern()
	_ambience_play("res://audio/sfx/fire_loop.ogg", -8.0)
	for a in t.giants:
		_laugh(a, true)
	_laugh(t.kaya, true)
	_shot(Vector3(-1.5, 6.8, 13.5), Vector3(0, 3.6, -1), Vector3(0.5, 6.0, 11.0), 2.6)
	_sfx("res://audio/sfx/giants_laugh.ogg", -4.0)
	await _fade_to(0.0, 0.5)
	if _done: return
	await _wait(1.0)
	if _done: return
	# Kaya calls for the attack
	var kaya: Dictionary = t.kaya
	_laugh(kaya, false)
	_shot(Vector3(1.8, 5.2, 3.4), Vector3(0, 4.5, -2.6), Vector3(1.2, 5.0, 2.4), 6.5)
	var length := _play_voice("T_01_KAYA")
	_show_sub("T_01_KAYA")
	await _wait(1.9)
	if _done: return
	_anim(kaya, "press_button", 1.2)       # fist down on the table
	await _wait(0.45)
	if _done: return
	_sfx("res://audio/sfx/thud.ogg", -2.0)
	_shake = 0.35
	await _wait(length - 2.35 - 0.3)
	if _done: return
	# the giants roar
	_sub.visible = false
	_shot(Vector3(-4.0, 2.4, 9.5), Vector3(0, 4.2, -1), Vector3(-2.5, 2.8, 8.0), 3.0)
	_sfx("res://audio/sfx/giants_cheer.ogg", -1.0)
	for a in t.giants + [kaya]:
		_anim(a, "long_jump", 1.1)
		_bob(a, 0.12, 2.2)
	await _wait(2.6)


# ---------------------------------------------------------------- 3. the fairies' garden
func _garden_scene() -> void:
	var g := _build_garden()
	_ambience_play("res://audio/sfx/crickets_loop.ogg", -6.0)
	_shot(Vector3(-0.6, 1.0, 2.8), Vector3(0, 0.35, 0), Vector3(-0.2, 0.75, 2.2), 2.2)
	await _wait(1.1)
	if _done: return
	var lira: Dictionary = g.lira
	_shot(Vector3(0.35, 0.62, 1.05), Vector3(0, 0.55, 0), Vector3(0.22, 0.6, 0.85), 5.5)
	var length := _play_voice("G_01_LIRA")
	_show_sub("G_01_LIRA")
	await _wait(2.9)
	if _done: return
	_anim(lira, "press_button", 1.0)
	await _wait(length - 2.9 - 0.25)
	if _done: return
	_sub.visible = false
	_shot(Vector3(0.4, 0.55, 2.3), Vector3(0, 0.45, 0), Vector3(0.1, 0.7, 1.9), 3.0)
	_sfx("res://audio/sfx/fairies_cheer.ogg", 0.0)
	for f in g.fairies:
		_anim(f, "flap", 1.0, true)
		_bob(f, 0.08, 3.0)
	await _wait(2.9)


# ---------------------------------------------------------------- 4. the empty road, split screen
func _road_scene() -> void:
	_fade.color.a = 1.0
	var r := _build_road()
	_ambience_play("res://audio/sfx/drone_loop.ogg", -12.0)
	_music_crossfade("res://audio/music/dark_melodic.mp3", -18.0, 1.5)
	var kaya: Dictionary = r.kaya
	var lira: Dictionary = r.lira
	_anim(kaya, "walk", 0.9, true)
	_anim(lira, "walk", 1.0, true)
	var kr: Node3D = kaya.root
	var lr: Node3D = lira.root
	var walk := create_tween().set_parallel()
	walk.tween_property(kr, "position:z", kr.position.z - 9.0, 4.2)
	walk.tween_property(lr, "position:z", lr.position.z - 2.6, 4.2)
	_flash.color = Color(0.6, 0.35, 1.0, 0.0)
	await _fade_to(0.0, 0.5)
	if _done: return
	await _wait(2.3)
	if _done: return
	# the mage's light takes them
	walk.kill()
	var f := create_tween()
	f.tween_property(_flash, "color:a", 0.55, 0.12)
	f.tween_property(_flash, "color:a", 0.0, 0.7)
	for l in r.lights:
		var lt := create_tween()
		lt.tween_property(l, "light_energy", 6.0, 0.15)
		lt.tween_property(l, "light_energy", 0.0, 1.2)
	_anim(kaya, "dead", 1.0)
	_faint(lira)
	await _wait(1.7)
	if _done: return
	_sfx("res://audio/sfx/thud.ogg", 0.0)
	_shake = 0.2
	await _wait(0.6)
	if _done: return
	await _fade_to(1.0, 0.8)
	_track.clear()
	_split.queue_free()
	_split = null


# ---------------------------------------------------------------- 5. Room 1
func _room_scene() -> void:
	_clear_set()
	_ambience.stop()
	_load_room()
	_flash.color = Color(0.92, 0.92, 1.0, 0.0)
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
	_shot(_lira.position + Vector3(-0.3, 0.55, 2.0), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.2, 0.5, 1.6), 5.0)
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
	_shot(_lira.position + Vector3(-0.3, 0.55, 2.0), _lira.position + Vector3(0, 0.35, 0),
			_lira.position + Vector3(-0.25, 0.5, 1.7), 3.0)
	await _say("I_09_LIRA", 0.15)
	if _done: return
	_shot(mid + Vector3(0, 11, 14), mid + Vector3(0, 1, 0), mid + Vector3(0, 9, 12), 6.0)
	_dim_lamps(0.25, 4.0)
	await _say("I_10_MAVREN", 0.0)
	if _done: return
	var m := create_tween()
	m.tween_property(_music, "volume_db", -40.0, 1.6)
	await _fade_to(1.0, 1.2)
	if _done: return
	_sub.visible = false
	_title.visible = true
	_title.modulate.a = 0.0
	var tt := create_tween()
	tt.tween_property(_title, "modulate:a", 1.0, 0.8)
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
	for p in [_voice, _music, _ambience]:
		if is_instance_valid(p):
			p.stop()
	finished.emit()
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	if _cam and _cam.is_inside_tree() and _cam.position != _look:
		_cam.look_at(_look)
		if _shake > 0.0:
			_shake = maxf(0.0, _shake - delta)
			_cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.25
	for b in _bobbers:
		var n: Node3D = b.node
		if is_instance_valid(n):
			n.position.y = b.base + sin(_time * b.freq * TAU + b.phase) * b.amp
	for tr in _track:
		var c: Camera3D = tr.cam
		var target: Node3D = tr.target
		if is_instance_valid(c) and is_instance_valid(target):
			c.position = target.position + tr.offset
			c.look_at(target.position + tr.look)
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


func _ambience_play(path: String, db: float) -> void:
	_ambience.stop()
	_ambience.stream = _looped(path)
	_ambience.volume_db = db
	_ambience.play()


# ================================================================ helpers: camera, actors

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
	var t := create_tween()
	t.tween_property(body, "rotation:y", atan2(-d.x, -d.z), seconds)


## An actor: a character glb with its AnimationPlayer, placed and turned; `tint` recolours a copy of its materials.
func _actor(glb: String, scale: float, pos: Vector3, look_at_point: Vector3, tint := Color.WHITE) -> Dictionary:
	var root := Node3D.new()
	_set.add_child(root)
	root.position = pos
	var model: Node3D = load(glb).instantiate()
	model.scale = Vector3.ONE * scale
	root.add_child(model)
	var d := look_at_point - pos
	root.rotation.y = atan2(-d.x, -d.z)
	if tint != Color.WHITE:
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = mi.mesh
			for s in mesh.get_surface_count():
				var mat := mesh.surface_get_material(s)
				if mat is StandardMaterial3D:
					var m: StandardMaterial3D = mat.duplicate()
					m.albedo_color = m.albedo_color * tint
					mi.set_surface_override_material(s, m)
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	for n in ap.get_animation_list():
		if String(n) in ["idle", "walk", "flap", "glide", "spirit_idle"]:
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	ap.play("idle")
	ap.seek(randf() * 2.0, true)
	return {"root": root, "model": model, "anim": ap}


## Plays an animation on an actor; one-shots go back to idle when they end.
func _anim(a: Dictionary, name: String, speed := 1.0, loop := false) -> void:
	var ap: AnimationPlayer = a.anim
	if not ap.has_animation(name):
		return
	ap.play(name, 0.2, speed)
	if not loop and name != "dead":
		var length: float = ap.get_animation(name).length / speed
		get_tree().create_timer(length).timeout.connect(func() -> void:
			if is_instance_valid(ap) and ap.current_animation == name:
				ap.play("idle", 0.3))


## Nox's own death animation rises like a spirit, so Lira faints by hand: knees give, she tips over on her side.
func _faint(a: Dictionary) -> void:
	_anim(a, "crouch", 1.4)
	var model: Node3D = a.model
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_property(model, "rotation:z", deg_to_rad(84), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(model, "position:y", 0.06, 0.45)


## A laughing giant: faster idle and a shaking body.
func _laugh(a: Dictionary, on: bool) -> void:
	var ap: AnimationPlayer = a.anim
	ap.speed_scale = 1.7 if on else 1.0
	_bob(a, 0.06 if on else 0.0, 3.2)


func _bob(a: Dictionary, amp: float, freq: float) -> void:
	var n: Node3D = a.model
	for b in _bobbers:
		if b.node == n:
			b.amp = amp
			b.freq = freq
			return
	_bobbers.append({"node": n, "base": n.position.y, "amp": amp, "freq": freq, "phase": randf() * TAU})


## A one-shot on the room's real characters (through their own AnimationPlayer).
func _anim_node(body: Node3D, name: String, speed := 1.0) -> void:
	var ap: AnimationPlayer = body.get_node("Model").find_child("AnimationPlayer", true, false)
	if ap.has_animation(name):
		ap.play(name, 0.2, speed)
		get_tree().create_timer(ap.get_animation(name).length / speed).timeout.connect(func() -> void:
			if is_instance_valid(ap) and ap.current_animation == name:
				ap.play("idle", 0.3))


## The room's Kaya walks `distance` metres toward a point (walk animation, then idle).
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


func _clear_set() -> void:
	_bobbers.clear()
	if _set:
		remove_child(_set)
		_set.queue_free()
		_set = null


func _new_set(name: String) -> Node3D:
	_clear_set()
	_set = Node3D.new()
	_set.name = name
	add_child(_set)
	return _set


# ================================================================ builders: props and materials

func _prop(model: String, scale: float, pos: Vector3, rot_y := 0.0) -> Node3D:
	var n: Node3D = load(PH + "models/%s/%s_1k.gltf" % [model, model]).instantiate()
	n.scale = Vector3.ONE * scale
	n.position = pos
	n.rotation.y = rot_y
	_set.add_child(n)
	return n


func _tex_mat(tex: String, uv: Vector2, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var base := PH + "textures/%s/%s_" % [tex, tex]
	m.albedo_texture = load(base + "diff_1k.jpg")
	m.normal_enabled = true
	m.normal_texture = load(base + "nor_gl_1k.jpg")
	if ResourceLoader.exists(base + "rough_1k.jpg"):
		m.roughness_texture = load(base + "rough_1k.jpg")
	m.albedo_color = tint
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	return m


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	_set.add_child(mi)
	return mi


func _plane(size: Vector2, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	mi.mesh = p
	mi.material_override = mat
	mi.position = pos
	_set.add_child(mi)
	return mi


func _light(pos: Vector3, color: Color, energy: float, rng: float, shadow := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	_set.add_child(l)
	return l


func _environment(bg: Color, ambient: Color, ambient_energy: float, fog: Color, fog_density: float, sky: Sky = null) -> void:
	var env := Environment.new()
	if sky:
		env.background_mode = Environment.BG_SKY
		env.sky = sky
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = bg
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.08
	env.fog_enabled = fog_density > 0.0
	env.fog_light_color = fog
	env.fog_density = fog_density
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	_set.add_child(we)


func _glow_mat(color: Color, energy: float, billboard := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if billboard:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	return m


## Glowing motes: fireflies in the garden, sparks in the fireplace.
func _motes(pos: Vector3, extents: Vector3, amount: int, size: float, color: Color, up: float, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, up, 0)
	p.initial_velocity_min = size * 2.0
	p.initial_velocity_max = size * 6.0
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := _glow_mat(color, 4.0)
	var dot := GradientTexture2D.new()   # a soft round dot, not a square
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	dot.gradient = g
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = dot
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	p.color_ramp = ramp
	_set.add_child(p)
	return p


# ================================================================ builders: the sets

func _build_scroll() -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := TextureRect.new()
	wood.texture = load(ART + "wood.jpg")
	wood.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wood.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wood.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(wood)
	var s := SCROLL_SCALE
	var top := (1080.0 - 768.0 * s) * 0.5
	var mid_w := 852.0 * s
	var left_w := 268.0 * s
	# the paper: a clipped window that opens from the middle
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(left_w, top)
	clip.size = Vector2(mid_w, 768.0 * s)
	root.add_child(clip)
	var paper := TextureRect.new()
	paper.texture = load(ART + "scroll_middle.png")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.size = Vector2(mid_w, 768.0 * s)
	clip.add_child(paper)
	# ink drawings and the text, written on the paper
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.02
	noise.noise = fnl
	noise.seamless = true
	var shader := Shader.new()
	shader.code = INK_SHADER
	var inks := {}
	for n in ["battle", "elders"]:
		var ink := TextureRect.new()
		ink.texture = load(ART + "ink_%s.png" % n)
		ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ink.size = Vector2(800, 446)
		ink.position = Vector2((mid_w - 800) * 0.5, 125)
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("noise_tex", noise)
		m.set_shader_parameter("progress", 0.0)
		ink.material = m
		paper.add_child(ink)
		inks[n] = ink
	var text := Label.new()
	text.position = Vector2(110, 580)
	text.size = Vector2(mid_w - 220, 170)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var font := FontVariation.new()
	font.base_font = load(FONT)
	font.variation_opentype = {"wght": 560}
	text.add_theme_font_override("font", font)
	text.add_theme_font_size_override("font_size", 44)
	text.add_theme_color_override("font_color", Color(0.24, 0.13, 0.05, 0.92))
	text.visible_ratio = 0.0
	paper.add_child(text)
	var left := TextureRect.new()
	left.texture = load(ART + "scroll_left.png")
	left.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left.size = Vector2(left_w, 768.0 * s)
	root.add_child(left)
	var right := TextureRect.new()
	right.texture = load(ART + "scroll_right.png")
	right.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right.size = Vector2(256.0 * s, 768.0 * s)
	root.add_child(right)
	var unroll := func(p: float) -> void:
		var w := mid_w * p
		clip.position.x = left_w + (mid_w - w) * 0.5
		clip.size.x = w
		paper.position.x = -(mid_w - w) * 0.5
		left.position = Vector2(clip.position.x - left_w, top)
		right.position = Vector2(clip.position.x + w, top)
	unroll.call(0.0)
	return {"root": root, "unroll": unroll, "text": text, "battle": inks.battle, "elders": inks.elders}


func _build_tavern() -> Dictionary:
	_new_set("Tavern")
	_environment(Color(0.02, 0.012, 0.008), Color(0.42, 0.36, 0.32), 0.5, Color(0.16, 0.11, 0.08), 0.01)
	_plane(Vector2(44, 34), Vector3.ZERO, _tex_mat("dark_wooden_planks", Vector2(10, 8)))
	var wall_mat := _tex_mat("dark_wooden_planks", Vector2(10, 3), Color(0.75, 0.62, 0.5))
	_box(Vector3(44, 16, 0.6), Vector3(0, 8, -9), wall_mat)
	_box(Vector3(0.6, 16, 34), Vector3(-15, 8, 0), wall_mat)
	_box(Vector3(0.6, 16, 34), Vector3(15, 8, 0), wall_mat)
	_box(Vector3(44, 0.8, 34), Vector3(0, 13.5, 0), wall_mat)
	var beam_mat := _tex_mat("dark_wooden_planks", Vector2(1, 6), Color(0.5, 0.4, 0.32))
	for x in [-10.0, -3.5, 3.5, 10.0]:   # roof beams
		_box(Vector3(0.7, 0.9, 34), Vector3(x, 12.8, 0), beam_mat)
	# the giants' table
	var table_mat := _tex_mat("dark_wooden_planks", Vector2(4, 1.4), Color(1.1, 0.9, 0.75))
	_box(Vector3(10, 0.35, 3.4), Vector3(0, 2.15, -0.6), table_mat)
	for x in [-4.4, 4.4]:
		for z in [-1.9, 0.7]:
			_box(Vector3(0.45, 2.0, 0.45), Vector3(x, 1.0, z), table_mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 6:   # goblets, bowls and candles on the table
		_prop("brass_goblets", 3.0, Vector3(-3.8 + i * 1.5, 2.33, -0.2 + (i % 2) * 0.6), rng.randf() * TAU)
	_prop("wooden_bowl_01", 4.0, Vector3(-1.2, 2.33, -0.9))
	_prop("wooden_bowl_01", 4.0, Vector3(1.6, 2.33, -1.0))
	for x in [-2.5, 2.5]:
		_prop("wooden_candlestick", 3.0, Vector3(x, 2.33, -0.7))
		_light(Vector3(x, 3.2, -0.7), Color(1.0, 0.7, 0.35), 1.2, 6.0)
	# barrels along the back wall, lanterns, the fireplace
	for i in 5:
		_prop("wine_barrel_01", 2.8, Vector3(-12 + i * 2.2, 0, -7.4), rng.randf() * TAU)
	_prop("wine_barrel_01", 2.8, Vector3(-10.9, 2.45, -7.4), 0.5)
	_prop("barrel_03", 2.8, Vector3(11, 0, -6), 0.3)
	_prop("barrel_03", 2.8, Vector3(12.4, 0, -4), 1.2)
	for x in [-7.0, 0.0, 7.0]:
		_prop("Lantern_01", 4.0, Vector3(x, 8.6, 1.5))
		_light(Vector3(x, 8.4, 1.5), Color(1.0, 0.85, 0.65), 1.8, 14.0, x == 0.0)
	_box(Vector3(6, 6, 1.2), Vector3(9, 3, -8.6), _tex_mat("dark_wooden_planks", Vector2(2, 2), Color(0.25, 0.2, 0.18)))
	_box(Vector3(4, 3, 0.4), Vector3(9, 1.6, -7.9), _glow_mat(Color(1.0, 0.45, 0.1), 2.5, false))
	_motes(Vector3(9, 1.5, -7.6), Vector3(1.6, 0.4, 0.2), 60, 0.12, Color(1.0, 0.55, 0.15), 2.2, 1.6)
	var fire := _light(Vector3(9, 2.5, -6.5), Color(1.0, 0.5, 0.2), 3.5, 16.0)
	var ft := create_tween().set_loops(40)
	ft.tween_property(fire, "light_energy", 2.6, 0.13)
	ft.tween_property(fire, "light_energy", 3.8, 0.17)
	ft.tween_property(fire, "light_energy", 3.1, 0.11)
	# the giants: Kaya behind the table, his friends around it
	var kaya := _actor(KAYA_GLB, 1.634, Vector3(0, 0, -2.6), Vector3(0, 0, 5))
	var giants := [
		_actor(KAYA_GLB, 1.5, Vector3(-5.9, 0, -0.6), Vector3(0, 0, -0.6), Color(0.75, 0.9, 0.75)),
		_actor(KAYA_GLB, 1.75, Vector3(5.9, 0, -0.4), Vector3(0, 0, -0.8), Color(0.95, 0.75, 0.7)),
		_actor(KAYA_GLB, 1.55, Vector3(-2.8, 0, 1.9), Vector3(-0.5, 0, -1.5), Color(0.8, 0.8, 1.0)),
		_actor(KAYA_GLB, 1.6, Vector3(3.2, 0, -2.6), Vector3(0, 0, 5), Color(0.9, 0.85, 0.7)),
	]
	return {"kaya": kaya, "giants": giants}


func _build_garden() -> Dictionary:
	_new_set("Garden")
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.02, 0.025, 0.09)
	sm.sky_horizon_color = Color(0.22, 0.14, 0.32)
	sm.ground_bottom_color = Color(0.02, 0.03, 0.02)
	sm.ground_horizon_color = Color(0.2, 0.15, 0.3)
	sky.sky_material = sm
	_environment(Color.BLACK, Color(0.45, 0.5, 0.75), 0.55, Color(0.15, 0.2, 0.3), 0.04, sky)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-35, 30, 0)
	moon.light_color = Color(0.65, 0.7, 1.0)
	moon.light_energy = 0.55
	moon.shadow_enabled = true
	_set.add_child(moon)
	_plane(Vector2(16, 16), Vector3.ZERO, _tex_mat("grass_path_2", Vector2(6, 6), Color(0.75, 0.9, 0.7)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var kinds := [["flower_ursinia", 2.6], ["periwinkle_plant", 1.4], ["fern_02", 1.0], ["grass_medium_01", 1.6], ["flower_ursinia", 2.0]]
	for i in 70:
		var ang := rng.randf() * TAU
		var dist := rng.randf_range(0.55, 3.6)
		if absf(ang - PI * 0.5) < 0.45 and dist < 1.8:   # keep the camera's side open
			continue
		var k: Array = kinds[i % kinds.size()]
		_prop(k[0], k[1] * rng.randf_range(0.8, 1.25), Vector3(cos(ang) * dist, 0, sin(ang) * dist - 0.4), rng.randf() * TAU)
	_prop("flower_gazania", 0.7, Vector3(-1.6, 0, -1.5), 0.4)
	_prop("flower_gazania", 0.6, Vector3(1.8, 0, -1.2), 2.0)
	_prop("shrub_01", 1.0, Vector3(1.2, 0, -2.6), 0.2)
	_prop("tree_stump_01", 0.32, Vector3(0, 0.05, 0), 0.0)
	_motes(Vector3(0, 0.7, -0.4), Vector3(3, 0.7, 2.5), 140, 0.025, Color(0.85, 1.0, 0.45), 0.0, 6.0)
	_light(Vector3(0, 0.9, 0.6), Color(0.75, 0.9, 1.0), 0.8, 3.5)
	_light(Vector3(0, 0.3, -0.8), Color(1.0, 0.85, 0.5), 0.6, 2.5)
	var lira := _actor(NOX_GLB, 1.0, Vector3(0, 0.18, 0), Vector3(0, 0.18, 3))
	var fairies := [
		_actor(NOX_GLB, 0.95, Vector3(-0.75, 0.32, 0.35), Vector3(0, 0.3, 0), Color(1.0, 0.8, 0.9)),
		_actor(NOX_GLB, 0.9, Vector3(0.8, 0.45, 0.25), Vector3(0, 0.3, 0), Color(0.8, 0.95, 1.0)),
		_actor(NOX_GLB, 1.0, Vector3(-0.5, 0.0, -0.8), Vector3(0, 0.3, 0), Color(0.9, 1.0, 0.8)),
		_actor(NOX_GLB, 0.92, Vector3(0.55, 0.0, -0.75), Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.75)),
		_actor(NOX_GLB, 0.88, Vector3(1.1, 0.0, 0.9), Vector3(0, 0.3, 0), Color(0.85, 0.85, 1.0)),
	]
	for i in 2:   # two hover beside her the whole time
		_anim(fairies[i], "flap", 1.0, true)
		_bob(fairies[i], 0.05, 0.7)
	return {"lira": lira, "fairies": fairies + [lira]}


func _build_road() -> Dictionary:
	_new_set("Road")
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.12, 0.1, 0.25)
	sm.sky_horizon_color = Color(0.85, 0.45, 0.3)
	sm.ground_horizon_color = Color(0.3, 0.2, 0.2)
	sm.ground_bottom_color = Color(0.05, 0.04, 0.04)
	sky.sky_material = sm
	_environment(Color.BLACK, Color(0.55, 0.5, 0.6), 0.5, Color(0.45, 0.35, 0.45), 0.004, sky)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-8, 150, 0)
	sun.light_color = Color(1.0, 0.6, 0.4)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	_set.add_child(sun)
	_plane(Vector2(400, 400), Vector3(0, -0.02, 0), _tex_mat("forest_ground_04", Vector2(120, 120), Color(0.55, 0.6, 0.5)))
	var lights: Array[OmniLight3D] = []
	# the giant's road (x = 0) and the fairy's road (x = 60), both empty and long
	for x in [0.0, 60.0]:
		var w: float = 7.0 if x == 0.0 else 1.6
		_plane(Vector2(w, 300), Vector3(x, 0.0, -100), _tex_mat("dirt", Vector2(w / 3.0, 100)))
		lights.append(_light(Vector3(x, 3.0 if x == 0.0 else 0.6, -12 if x == 0.0 else -3), Color(0.7, 0.4, 1.0), 0.0, 40.0 if x == 0.0 else 8.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 16:   # dead trunks and rocks along the giant's road
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -i * 6.0 + rng.randf_range(-2, 2) + 10.0
		if i % 3 == 0:
			_prop("dead_tree_trunk", 3.0, Vector3(side * rng.randf_range(7, 12), 0, z), rng.randf() * TAU)
		else:
			_prop("rock_moss_set_01", rng.randf_range(0.8, 1.6), Vector3(side * rng.randf_range(6, 11), 0, z), rng.randf() * TAU)
	for i in 14:   # stumps, rocks and grass along the fairy's road
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -i * 1.2 + rng.randf_range(-0.4, 0.4) + 3.0
		var p := Vector3(60 + side * rng.randf_range(1.2, 2.4), 0, z)
		match i % 3:
			0: _prop("tree_stump_01", 0.4, p, rng.randf() * TAU)
			1: _prop("rock_moss_set_01", 0.25, p, rng.randf() * TAU)
			_: _prop("grass_medium_01", 2.0, p, rng.randf() * TAU)
	var kaya := _actor(KAYA_GLB, 1.634, Vector3(0, 0, 0), Vector3(0, 0, -10))
	var lira := _actor(NOX_GLB, 1.0, Vector3(60, 0, 0), Vector3(60, 0, -10))
	# split screen: two views of the same world, each camera follows one walker from the front
	_split = HBoxContainer.new()
	_split.set_anchors_preset(Control.PRESET_FULL_RECT)
	_split.add_theme_constant_override("separation", 6)
	_ui.add_child(_split)
	_ui.move_child(_split, 0)
	for who in [[kaya, Vector3(2.5, 3.6, -9.5), Vector3(0, 3.6, 0)], [lira, Vector3(0.6, 0.45, -2.2), Vector3(0, 0.38, 0)]]:
		var box := SubViewportContainer.new()
		box.stretch = true
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_split.add_child(box)
		var vp := SubViewport.new()
		vp.world_3d = get_viewport().find_world_3d()
		box.add_child(vp)
		var c := Camera3D.new()
		c.fov = 50
		vp.add_child(c)
		c.current = true
		var actor: Dictionary = who[0]
		_track.append({"cam": c, "target": actor.root, "offset": who[1], "look": who[2]})
	return {"kaya": kaya, "lira": lira, "lights": lights}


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


# ================================================================ builders: screen and sound

func _build_audio() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.volume_db = 2.0
	_voice.bus = _bus("SFX")
	add_child(_voice)
	_music = AudioStreamPlayer.new()
	_music.bus = _bus("Music")
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = _bus("SFX")
	add_child(_ambience)


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 4
	add_child(_ui)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 90
		if not top:
			bar.offset_top = -90
		_ui.add_child(bar)
	_flash = ColorRect.new()
	_flash.color = Color(0.92, 0.92, 1.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_flash)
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
	_sub.offset_top = -205
	_sub.offset_bottom = -100
	_sub.add_theme_font_size_override("normal_font_size", 34)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	_ui.add_child(_sub)
	_hint = Label.new()
	_hint.text = "Atla: Options / Esc" if Settings.language != "en" else "Skip: Options / Esc"
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.offset_left = -360
	_hint.offset_top = -70
	_hint.offset_right = -40
	_hint.offset_bottom = -35
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_hint.add_theme_font_size_override("font_size", 22)
	_ui.add_child(_hint)
