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
##   the credits: golden tavern lettering rolling up over dark tavern planks, gold dust drifting; the team, then
##     "Oynadığınız için teşekkürler!" stops in the middle
## The picture is video/ending.ogv (AI-made clips cut together); its sound is audio/music/ending_film.ogg (the music,
## the voices of audio/voice/ending and the sounds, mixed to the picture, title card included). Subtitles are drawn
## here (Turkish or English, by Settings.language). Skip (Esc / Enter / Space / Cross / Options): during the film,
## to the credits; during the credits, the end.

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
const SIGN_FONT := "res://ui/fonts/PirataOne-Regular.ttf"           ## tavern-sign lettering (SIL OFL)
const ROLE_FONT := "res://ui/fonts/CinzelDecorative-Bold.ttf"       ## engraved capitals for the roles (SIL OFL)
const GOLD := Color("#f2c75c")
const GOLD_DIM := Color("#c39a4e")
const ROLL_TIME := 26.0      ## seconds for the credits to roll up to the last line
const CREDITS := [            ## [role TR, role EN, name]
	["Hikâye ve Animasyonlar", "Story Writing & Animations", "Zeyd Masri"],
	["Karakter Tasarımları", "Character Designs", "Murad Alsalom"],
	["Koordinasyon ve Görevler", "Coordination & Tasks", "Ahmet Watfe"],
	["Oda Dekorasyonu", "Room Decoration", "Muhammet Haj Othman"],
	["Test ve İnceleme", "Testing & Review", "Abdulrahman Jabouli"],
]
const MUSIC_CREDIT := ["Müzik ve Ses Efektleri", "Music & Sound Effects", "ElevenLabs"]
const TEAM := ["Marajel Takımı", "Team Marajel"]
const THANKS := ["Oynadığınız için teşekkürler!", "Thank you for playing!"]

var _done := false
var _film: VideoStreamPlayer
var _sound: AudioStreamPlayer
var _title: Label
var _sub: RichTextLabel
var _back: ColorRect
var _clock := 0.0            ## seconds since the start (title card included)
var _film_started := false
var _shown := ""
var _rolling := false         ## the credits are on
var _roll: Control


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
	if _done or _rolling:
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
	if film_time >= FILM_LENGTH + HOLD and not _rolling:
		_credits()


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
		if _rolling:
			_finish()
		else:
			_credits()


func _finish() -> void:
	if _done:
		return
	_done = true
	_sound.stop()
	_film.stop()
	finished.emit()
	queue_free()


## The credits: the team in golden tavern lettering rolling up over dark planks; the thanks stop in the middle.
func _credits() -> void:
	if _rolling or _done:
		return
	_rolling = true
	_sound.stop()
	_film.stop()
	_film.visible = false
	_sub.visible = false
	_title.visible = false
	Sound.music("ending")
	var en := _en()
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.modulate.a = 0.0
	layer.add_child(root)
	# dark tavern planks, lit from the middle
	var planks := TextureRect.new()
	planks.texture = load("res://art/environment/polyhaven/textures/dark_wooden_planks/dark_wooden_planks_diff_1k.jpg")
	planks.stretch_mode = TextureRect.STRETCH_TILE
	planks.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	planks.set_anchors_preset(Control.PRESET_FULL_RECT)
	planks.modulate = Color(0.5, 0.38, 0.28)
	planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(planks)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.2, 0.1, 0.02, 0.0), Color(0, 0, 0, 0.88)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	root.add_child(_gold_dust())
	# the roll
	_roll = VBoxContainer.new()
	_roll.alignment = BoxContainer.ALIGNMENT_CENTER
	_roll.add_theme_constant_override("separation", 0)
	_roll.size = Vector2(1920, 0)
	_roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_roll)
	_line(Settings.t("title"), SIGN_FONT, 150, GOLD, true)
	_line(TEAM[en], ROLE_FONT, 34, GOLD_DIM)
	_gap(70)
	_divider()
	_gap(90)
	for c in CREDITS:
		_line(c[en], ROLE_FONT, 36, GOLD_DIM)
		_gap(6)
		_line(c[2], SIGN_FONT, 92, GOLD, true)
		_gap(110)
	_divider()
	_gap(90)
	_line(MUSIC_CREDIT[en], ROLE_FONT, 30, GOLD_DIM)
	_gap(4)
	_line(MUSIC_CREDIT[2], SIGN_FONT, 64, GOLD, true)
	_gap(420)
	var thanks := _line(THANKS[en], SIGN_FONT, 96, GOLD, true)
	_gap(480)
	await get_tree().process_frame
	_roll.reset_size()
	_roll.position = Vector2(0, 1080)
	# roll until the thanks sit in the middle of the screen, then hold and fade
	var stop_y := 540.0 - (thanks.position.y + thanks.size.y / 2.0)
	var t := create_tween()
	t.tween_property(root, "modulate:a", 1.0, 1.2)
	t.parallel().tween_property(_roll, "position:y", stop_y, ROLL_TIME)
	t.tween_property(thanks, "scale", Vector2.ONE * 1.06, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_property(thanks, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	t.tween_interval(2.2)
	t.tween_property(root, "modulate:a", 0.0, 1.4)
	t.tween_callback(_finish)


## One centred line of the roll; the gold ones glow.
func _line(text: String, font_path: String, size: int, color: Color, glow := false) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(1920, 0)
	l.add_theme_font_override("font", load(font_path))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("#3a2008"))
	l.add_theme_constant_override("outline_size", maxi(4, size / 14))
	if glow:
		l.add_theme_color_override("font_shadow_color", Color(1.0, 0.7, 0.25, 0.35))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
		l.add_theme_constant_override("shadow_outline_size", maxi(10, size / 5))
	l.pivot_offset = Vector2(960, size * 0.6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.add_child(l)
	return l


func _gap(height: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.add_child(c)


## A golden divider: two thin lines and a diamond.
func _divider() -> void:
	var row := Control.new()
	row.custom_minimum_size = Vector2(1920, 24)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roll.add_child(row)
	for side in [-1.0, 1.0]:
		var line := ColorRect.new()
		line.color = GOLD_DIM
		line.size = Vector2(260, 2)
		line.position = Vector2(960 + (30 if side > 0 else -290), 11)
		row.add_child(line)
	var gem := ColorRect.new()
	gem.color = GOLD
	gem.size = Vector2(14, 14)
	gem.pivot_offset = Vector2(7, 7)
	gem.position = Vector2(953, 5)
	gem.rotation = PI / 4
	row.add_child(gem)


## Gold dust drifting up through the dark, glowing softly.
func _gold_dust() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector2(960, 1120)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(980, 20)
	p.direction = Vector2.UP
	p.spread = 18.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 150.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.9
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			img.set_pixel(x, y, Color(1.0, 0.8, 0.4, clampf(1.0 - d, 0.0, 1.0) ** 2))
	p.texture = ImageTexture.create_from_image(img)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.85, 0.45, 0), Color(1, 0.8, 0.4, 0.9), Color(1, 0.75, 0.35, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	p.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	return p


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
