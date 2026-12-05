extends Node
## The ending, after the Demon falls (scripts/main.gd play_ending): a short film.
##   "Beş yıl sonra…" on black
##   the hut at dinner time, sunlight through the window: Lira calls "Yemek hazır, canım!", Kaya answers
##     "Geliyorum, aşkım!" and comes in with their little Mage son on his shoulder, sparks at the boy's fingertips;
##     at the table the boy floats an apple over to his fairy mother with magic, and the three of them laugh
##   the town (giant houses and fairy mushroom houses, a fairy on a giant's shoulder), a tavern where giants and
##     fairies toast together, little Mages (human children in robes and pointed hats) playing with their powers
##     in a meadow, their son rising in a beam of light
##   up into the sky: the storyteller ends the story; "SON"
## The picture is video/ending.ogv (AI-made clips cut together); its sound is audio/music/ending_film.ogg (the music,
## the voices of audio/voice/ending and the sounds, mixed to the picture, title card included). Subtitles are drawn
## here (Turkish or English, by Settings.language). Skip: Esc / Enter / Space / Cross / Options.

signal finished

const FILM := "res://video/ending.ogv"
const SOUND := "res://audio/music/ending_film.ogg"
const VOICE := "res://audio/voice/ending/%s.ogg"   ## the lines inside the mix (kept for a re-mix)
const FONT := "res://ui/fonts/EBGaramond.ttf"
const TITLE := 3.0           ## seconds of "Beş yıl sonra…" before the film
const FILM_LENGTH := 51.25
const HOLD := 3.2            ## "SON" on warm white, to the end of the sound
const WHITE := Color("#fbf4e4")
const WHO_COLOR := {"Kaya": "#ffb873", "Lira": "#8cccff"}
const LINES := {
	"years": ["Beş yıl sonra…", "Five years later…"],
	"E_LIRA": ["Lira", "Yemek hazır, canım!", "Dinner is ready, honey!"],
	"E_KAYA": ["Kaya", "Geliyorum, aşkım!", "I'm coming, babe!"],
	"E_NARRATOR": ["", "O günden beri… devler ve periler, sonsuza dek barış ve uyum içinde, birlikte yaşadılar.",
			"Since then… giants and fairies lived together in peace and harmony, forever."],
	"end": ["SON", "THE END"],
}
## When each line is heard, in seconds of the film (the sound is TITLE seconds ahead of it).
const SUBS := [[4.2, 6.0, "E_LIRA"], [7.7, 9.6, "E_KAYA"], [44.4, 50.6, "E_NARRATOR"]]

var _done := false
var _film: VideoStreamPlayer
var _sound: AudioStreamPlayer
var _title: Label
var _sub: RichTextLabel
var _back: ColorRect
var _clock := 0.0            ## seconds since the start (title card included)
var _film_started := false
var _shown := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sound.music("")                       # the film has its own music
	_build()
	_sound.play()
	_title.text = LINES.years[_en()]
	var t := create_tween()
	t.tween_interval(0.3)
	t.tween_property(_title, "modulate:a", 1.0, 0.9)
	t.tween_interval(1.1)
	t.tween_property(_title, "modulate:a", 0.0, 0.7)


func _process(delta: float) -> void:
	if _done:
		return
	_clock += delta
	if not _film_started and _clock >= TITLE:
		_film_started = true
		_film.play()
	var film_time := _clock - TITLE
	var id := ""
	for s in SUBS:
		if film_time >= s[0] and film_time < s[1]:
			id = s[2]
	if id != _shown:
		_shown = id
		_show_line(id)
	if film_time >= FILM_LENGTH and _back.color.a == 0.0:
		_film.visible = false
		_back.color = WHITE
		_title.text = LINES.end[_en()]
		_title.add_theme_font_size_override("font_size", 150)
		_title.add_theme_color_override("font_color", Color("#7a5320"))
		create_tween().tween_property(_title, "modulate:a", 1.0, 1.0).from(0.0)
	if film_time >= FILM_LENGTH + HOLD:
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
	_sound.stop()
	_film.stop()
	finished.emit()
	queue_free()


func _show_line(id: String) -> void:
	if id == "":
		_sub.visible = false
		return
	var line: Array = LINES[id]
	var words: String = line[2] if _en() == 1 else line[1]
	if line[0] == "":
		_sub.text = "[center][i]%s[/i][/center]" % words
	else:
		_sub.text = "[center][color=%s]%s[/color]\n%s[/center]" % [WHO_COLOR.get(line[0], "#ffffff"), line[0], words]
	_sub.visible = true


func _en() -> int:
	return 1 if Settings.language == "en" else 0


func _build() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 8
	add_child(ui)
	var font: FontFile = load(FONT)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(black)
	_film = VideoStreamPlayer.new()
	_film.stream = load(FILM)
	_film.expand = true
	_film.set_anchors_preset(Control.PRESET_FULL_RECT)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_film.volume_db = -80.0
	ui.add_child(_film)
	_back = ColorRect.new()
	_back.color = Color(WHITE, 0.0)
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_back)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -880
	_sub.offset_right = 880
	_sub.offset_top = -200
	_sub.offset_bottom = -60
	_sub.add_theme_font_override("normal_font", font)
	_sub.add_theme_font_override("italics_font", font)
	_sub.add_theme_font_size_override("normal_font_size", 44)
	_sub.add_theme_font_size_override("italics_font_size", 46)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 12)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false
	ui.add_child(_sub)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", font)
	_title.add_theme_font_size_override("font_size", 64)
	_title.add_theme_color_override("font_color", Color("#f4e9d2"))
	_title.modulate.a = 0.0
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(_title)
	_sound = AudioStreamPlayer.new()
	_sound.stream = load(SOUND)
	_sound.bus = "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	add_child(_sound)
