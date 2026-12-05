extends Node
## Lines Kaya and Lira say after a story page WHILE THE GAME GOES ON (no cutscene: the players keep moving).
## Keeps the page cinematics short: the reaction is played, not watched.
##   page 2 (library): Lira can't believe the Mages were real; Kaya looks at the walls: is the old man one of them?
##     The room's lamps flicker and something whispers: Mavren is listening.
##   page 3 (courtyard): each was told the other's people killed their ruler; maybe neither was told the truth.
## main.gd starts it when the page cinematic ends (pages listed in LINES). Voices: audio/voice/pages.

const VOICE := "res://audio/voice/pages/%s.ogg"
const SFX := "res://audio/sfx/%s.ogg"
## Per page: the lines in order: [voice id, who, Turkish, English], and what happens with the last one.
const LINES := {
	2: [["R2_LIRA", "Lira", "Büyücüler… yarı dev, yarı peri mi? Bu gerçek olamaz.", "Mages… half giant, half fairy? That can't be real."],
		["R2_KAYA", "Kaya", "Duvarlardaki o ihtiyar… o da onlardan biri mi?", "The old man in the walls… is he one of them?"]],
	3: [["R3_KAYA_A", "Kaya", "Dev Kralı… dedem, perilerin onu zehirlediğini söylerdi.", "The Giant King… my grandfather said the fairies poisoned him."],
		["R3_LIRA", "Lira", "Bize de Kraliçemizi uykusunda bir devin ezdiği söylendi.", "We were told a giant crushed our Queen in her sleep."],
		["R3_KAYA_B", "Kaya", "Belki… ikimize de gerçek söylenmedi.", "Maybe… neither of us was told the truth."]],
}
const HOUSE_ANSWERS := [2]   ## pages where the last line makes the lamps flicker and something whisper
const WHO_COLOR := {"Kaya": "#ffb873", "Lira": "#8cccff"}
const GAP := 0.25

@export var number := 2
var room: Node3D

var _sub: RichTextLabel
var _voice: AudioStreamPlayer


func _ready() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -760
	_sub.offset_right = 760
	_sub.offset_top = -190
	_sub.offset_bottom = -90
	_sub.add_theme_font_size_override("normal_font_size", 34)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	ui.add_child(_sub)
	_voice = AudioStreamPlayer.new()
	_voice.bus = &"SFX" if AudioServer.get_bus_index("SFX") != -1 else &"Master"
	add_child(_voice)
	_run()


func _run() -> void:
	var lines: Array = LINES[number]
	await get_tree().create_timer(0.4).timeout
	for i in lines.size():
		if i == lines.size() - 1 and number in HOUSE_ANSWERS:   # the last line: the house answers
			_flicker(1.6)
			_sfx("intro_whisper", -14.0)
		var line: Array = lines[i]
		if not is_instance_valid(room):
			break
		_voice.stream = load(VOICE % line[0])
		_voice.play()
		var en := Settings.language == "en"
		_sub.text = "[center][color=%s]%s[/color]\n%s[/center]" % [WHO_COLOR.get(line[1], "#ffffff"), line[1], line[3] if en else line[2]]
		_sub.visible = true
		await get_tree().create_timer(_voice.stream.get_length() + GAP).timeout
	queue_free()


func _sfx(name: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SFX % name)
	p.volume_db = db
	p.bus = _voice.bus
	add_child(p)
	p.play()


## The room's lamps flicker for a moment (and come back as they were).
func _flicker(seconds: float) -> void:
	if not is_instance_valid(room):
		return
	var lamps: Array[OmniLight3D] = []
	for n in room.get_children():
		if n is OmniLight3D:
			lamps.append(n)
	var energy: Array = lamps.map(func(l: OmniLight3D) -> float: return l.light_energy)
	var t := create_tween()
	for k in int(seconds / 0.08):
		t.tween_callback(func() -> void:
			for i in lamps.size():
				if is_instance_valid(lamps[i]):
					lamps[i].light_energy = energy[i] * randf_range(0.1, 1.0))
		t.tween_interval(0.08)
	t.tween_callback(func() -> void:
		for i in lamps.size():
			if is_instance_valid(lamps[i]):
				lamps[i].light_energy = energy[i])
