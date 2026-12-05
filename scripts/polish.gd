extends Node
## Game feel and presentation on top of main.gd (main.gd makes one, group "polish"):
##   - fades: every room fades in from black, and out before the next room
##   - hit-stop: the game freezes for a blink on a hit or a ground pound, so impacts land
##   - hurt flash: red edges on the hurt player's half of the screen
##   - Kaya and Lira's short lines during play (getting hurt, a throw, a death, a room done): cold at first,
##     warmer room by room, like the story
##   - the run's numbers (time, deaths, pages, choice) for the end screen
##   - graphics: always the highest (apply_quality); fullscreen is saved
##     in user://graphics.cfg. F11 = fullscreen.
##   - presenter key for showing the game: F9 = this room is done, on to the next one
##   - F3: frames per second on screen
##   - the final blow: slow motion, a white flash, the cameras close in (demon.gd calls final_blow)
##   - a title card as each new room fades in: its name and one line of the story
##   - badges on the end screen: no falls, under 10 minutes, all six pages, the hard road
## Texts here are its own (TR / EN, Settings.language) so the shared settings file stays as it is.

const FADE_IN := 0.6
const FADE_OUT := 0.5
const QUIP_TIME := 3.2
const QUIP_GAP := 4.0            ## seconds before another line of the same kind
const GRAPHICS_PATH := "user://graphics.cfg"
const SHADOW_LIGHTS := 6        ## how many of a room's lamps / candles cast shadows (the strongest)
## The floor of each room, for the footsteps (Sound.surface): "" = wood (the steps as they are).
const SURFACES := ["", "", "stone", "grass", "stone", "", "marble"]
const KAYA_COLOR := Color("#ffd27a")
const LIRA_COLOR := Color("#8eeaff")
const SLOW_MO := 0.2             ## the final blow: game speed
const SLOW_MO_TIME := 1.8        ## real seconds of slow motion
const CARD_HOLD := 2.4           ## real seconds a room's title card stays
const FAST_RUN := 600.0          ## seconds: the "under 10 minutes" badge

const TEXTS := {
	"tr": {
		"continue": "Devam et",
		"fullscreen_on": "Tam ekran: Açık", "fullscreen_off": "Tam ekran: Kapalı",
		"journey": "Yolculuğunuz", "time": "Süre: %s", "deaths": "Düşüşler: %d", "pages": "Bulunan sayfalar: %d / 6",
		"choice_fight": "Seçim: doğrudan İblis'e", "choice_weapons": "Seçim: önce efsanevi silahlar",
		"together": "Dev ve Peri. Birlikte.",
		"badges": "Rozetler",
		"badge_no_falls": "Hiç düşmeden", "badge_fast": "10 dakikanın altında",
		"badge_pages": "Altı sayfanın hepsi", "badge_hard": "Zor yolu seçtiniz",
		"room_lines": [
			"Kilitli bir kapının ardında, iki düşman ilk kez aynı odada.",
			"Kütüphane, kralların unuttuğunu hatırlar.",
			"Yağmur, eski bir savaşın izlerini yıkıyor.",
			"Bir zamanlar devler ve periler burada yan yana çiçek ekerdi.",
			"Demir, perinin büyüsüne direnir. Devin gücüne değil.",
			"Mavren'in sırları tozlu rafların arasında bekliyor.",
			"Son vals. İblis bekliyor.",
		],
	},
	"en": {
		"continue": "Continue",
		"fullscreen_on": "Fullscreen: On", "fullscreen_off": "Fullscreen: Off",
		"journey": "Your journey", "time": "Time: %s", "deaths": "Falls: %d", "pages": "Pages found: %d / 6",
		"choice_fight": "Choice: straight to the Demon", "choice_weapons": "Choice: the legendary weapons first",
		"together": "A Giant and a Fairy. Together.",
		"badges": "Badges",
		"badge_no_falls": "Not a single fall", "badge_fast": "Under 10 minutes",
		"badge_pages": "All six pages", "badge_hard": "You chose the hard road",
		"room_lines": [
			"Behind a locked door, two enemies share a room for the first time.",
			"The library remembers what the kings forgot.",
			"The rain washes over the scars of an old war.",
			"Giants and fairies once planted flowers here, side by side.",
			"Iron resists a fairy's magic. Not a giant's strength.",
			"Mavren's secrets wait between the dusty shelves.",
			"The last waltz. The Demon is waiting.",
		],
	},
}
## Lines during play: event -> [who speaks, [early TR, early EN], [late TR, late EN]].
## Early = rooms 1-3 (still enemies), late = from the greenhouse on (a team).
const QUIPS := {
	"kaya_hurt": ["Lira", ["Ha! Koca dev de acıyormuş demek.", "Ha! So the big giant can feel pain."],
			["Kaya! İyi misin?", "Kaya! Are you all right?"]],
	"lira_hurt": ["Kaya", ["Ayağımın altından çekil, böcek.", "Out from under my feet, bug."],
			["Lira! Arkamda kal!", "Lira! Stay behind me!"]],
	"throw_lira": ["Lira", ["Beni bir daha fırlatırsan...!", "Throw me one more time and...!"],
			["Yine fırlat! Hazırım!", "Again! I'm ready!"]],
	"death": ["", ["Harika. Baştan başlıyoruz.", "Great. From the top."],
			["Bir daha deneyelim. Birlikte.", "Let's try again. Together."]],
	"room_done": ["", ["Bu hiçbir şeyi değiştirmez.", "This changes nothing."],
			["Seninle iyi bir takımız.", "We make a good team."]],
}

var main: Node
var fullscreen := false
var deaths := 0
var play_time := 0.0              ## seconds actually playing (not paused, not in the menu)
var _layer: CanvasLayer
var _fade: ColorRect
var _flash: Array[TextureRect] = []   ## red edges: [left half, right half, whole screen]
var _quip: Label
var _quip_left := 0.0
var _quip_last := {}              ## event -> time it was last said
var _stop_left := 0.0
var _fps: Label                   ## F3
var _white: ColorRect             ## the final blow's flash
var _card: PanelContainer          ## a room's title card
var _card_title: Label
var _card_line: Label
var _card_room := -1              ## the room whose card was shown last (no card again on a restart)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("polish")
	_layer = CanvasLayer.new()
	_layer.layer = 5               # over the rooms and HUD, under nothing the players must read through
	add_child(_layer)
	for i in 3:
		var f := TextureRect.new()
		f.texture = _edge_texture()
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_SCALE
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.anchor_left = [0.0, 0.5, 0.0][i]
		f.anchor_right = [0.5, 1.0, 1.0][i]
		f.anchor_bottom = 1.0
		f.modulate.a = 0.0
		_layer.add_child(f)
		_flash.append(f)
	_quip = Label.new()
	_quip.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_quip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_quip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_quip.offset_bottom = -150
	_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quip.add_theme_font_size_override("font_size", 30)
	_quip.add_theme_color_override("font_outline_color", Color.BLACK)
	_quip.add_theme_constant_override("outline_size", 10)
	_quip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quip.visible = false
	_layer.add_child(_quip)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)
	_white = ColorRect.new()
	_white.color = Color(1, 1, 1, 0)
	_white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_white)
	_make_card()
	_fps = Label.new()
	_fps.position = Vector2(12, 8)
	_fps.add_theme_font_size_override("font_size", 22)
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 6)
	_fps.visible = false
	_layer.add_child(_fps)
	_load_graphics()


func t(key: String) -> String:
	return TEXTS[Settings.language if Settings.language in TEXTS else "en"].get(key, key)


## A text list (room_lines) in the menu's language.
func t_list(key: String) -> Array:
	return TEXTS[Settings.language if Settings.language in TEXTS else "en"].get(key, [])


func _process(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if _fps.visible:
		_fps.text = "%d FPS" % fps
		_fps.add_theme_color_override("font_color", Color.LIGHT_GREEN if fps >= 50 else (Color.YELLOW if fps >= 35 else Color.TOMATO))
	if main and main.room and not get_tree().paused and not main.cinematic:
		play_time += delta
	if _quip_left > 0.0:
		_quip_left -= delta
		_quip.modulate.a = clampf(_quip_left / 0.4, 0.0, 1.0)
		_quip.visible = _quip_left > 0.0


# ---------------------------------------------------------------- rooms and fades

## main.load_room: a new room is in. Fade in, apply the graphics quality, save the game.
func room_loaded() -> void:
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, FADE_IN)
	Sound.surface = SURFACES[main.room_index] if main.room_index < SURFACES.size() else ""
	apply_quality()
	preload("res://scripts/progress.gd").save(main)
	if main.room_index != _card_room:   # a new room (not a restart of the same one): its title card
		_card_room = main.room_index
		_show_card(main.room_index)


## Before the next room: the screen goes black (main waits out the same time it always did).
func fade_out() -> void:
	create_tween().tween_property(_fade, "color:a", 1.0, FADE_OUT)


func new_run() -> void:
	deaths = 0
	play_time = 0.0
	_card_room = -1   # the first room of a run always gets its card


func player_died() -> void:
	deaths += 1
	quip("death")


# ---------------------------------------------------------------- impacts

## Freezes the game for `seconds` (real time): a hit or a ground pound lands harder.
func hit_stop(seconds: float) -> void:
	if Settings.reduce_motion or _stop_left > 0.0:
		return
	_stop_left = seconds
	Engine.time_scale = 0.05
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0
	_stop_left = 0.0


## Red edges on the hurt player's half of the screen (the whole screen when it is shared).
func hurt_flash(player: Node) -> void:
	var f := _flash[2]
	if Settings.split_screen:
		var order := ["Lira", "Kaya"] if Settings.swapped else ["Kaya", "Lira"]
		f = _flash[order.find(String(player.name))] if String(player.name) in order else _flash[2]
	f.modulate.a = 0.85
	create_tween().tween_property(f, "modulate:a", 0.0, 0.55)


# ---------------------------------------------------------------- Kaya and Lira's lines

## A short line for `event` (QUIPS); `who` speaks it when the table leaves it open.
func quip(event: String, who := "") -> void:
	if not QUIPS.has(event) or not main or not main.room or main.cinematic:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_quip_last.get(event, -100.0)) < QUIP_GAP:
		return
	_quip_last[event] = now
	var q: Array = QUIPS[event]
	var speaker: String = q[0] if q[0] != "" else (who if who != "" else ["Kaya", "Lira"].pick_random())
	var lines: Array = q[2] if main.room_index >= 3 else q[1]
	_quip.text = "%s: %s" % [speaker, lines[1 if Settings.language == "en" else 0]]
	_quip.add_theme_color_override("font_color", KAYA_COLOR if speaker == "Kaya" else LIRA_COLOR)
	_quip.visible = true
	_quip_left = QUIP_TIME


# ---------------------------------------------------------------- the end screen

## After the ending's lines: the run in numbers, until a button or 9 seconds.
func end_screen() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 18)
	layer.add_child(box)
	var secs := int(play_time)
	var rows := [[t("journey"), 64, Color("#ffe2a0")],
		[t("time") % ("%d:%02d" % [secs / 60, secs % 60]), 38, Color("#f4e9d2")],
		[t("deaths") % deaths, 38, Color("#f4e9d2")],
		[t("pages") % main.pages.size(), 38, Color("#f4e9d2")]]
	if main.story_choice != "":
		rows.append([t("choice_" + main.story_choice), 38, Color("#f4e9d2")])
	# badges: the earned ones shine gold, the others stay dim (something to come back for)
	rows.append([t("badges"), 40, Color("#ffe2a0")])
	for b in badges():
		rows.append([t(b[0]), 32, Color("#ffd27a") if b[1] else Color(0.6, 0.56, 0.68, 0.45)])
	rows.append([t("together"), 44, Color("#8eeaff")])
	for i in rows.size():
		var l := Label.new()
		l.text = rows[i][0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", rows[i][1])
		l.add_theme_color_override("font_color", rows[i][2])
		l.modulate.a = 0.0
		box.add_child(l)
		create_tween().tween_property(l, "modulate:a", 1.0, 0.6).set_delay(0.35 * i)
	var left := 9.0
	await get_tree().create_timer(0.8).timeout
	while left > 0.0:
		if Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel"):
			break
		await get_tree().process_frame
		left -= get_process_delta_time()
	layer.queue_free()


# ---------------------------------------------------------------- graphics

func toggle_fullscreen() -> void:
	fullscreen = not fullscreen
	_apply_window()
	_save_graphics()


## The game always runs at its highest graphics (the team's choice for the competition). project.godot
## sets the engine side (4x MSAA + SMAA, 8K shadows, full-size AO / SSIL, 16x texture filtering, finer
## volumetric fog, no LOD pop); this adds what a split-screen half (a SubViewport) does not take from the
## project, and the room's own upgrades:
##   - every 3D view: full resolution, MSAA 4x + SMAA, debanding, an 8K shadow atlas, no mesh LOD
##   - every room: light bounce (SSIL) and contact shadows (SSAO) on
##   - the room's strongest lamps and candles cast soft shadows (up to SHADOW_LIGHTS of them)
func apply_quality() -> void:
	get_tree().root.scaling_3d_scale = 1.0
	if not main or not main.room:
		return
	for v: SubViewport in main.find_children("*", "SubViewport", true, false):
		v.scaling_3d_scale = 1.0
		v.msaa_3d = Viewport.MSAA_4X
		v.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		v.use_debanding = true
		v.mesh_lod_threshold = 0.0
		v.positional_shadow_atlas_size = 8192
	for we: WorldEnvironment in main.room.find_children("*", "WorldEnvironment", true, false):
		var env := we.environment
		if env:
			env.ssao_enabled = true
			env.ssil_enabled = true
	_light_shadows()


## Soft shadows from the room's brightest lamps and candles: the strongest SHADOW_LIGHTS omni / spot
## lights (by brightness x reach) that don't cast one yet.
func _light_shadows() -> void:
	var lights: Array = main.room.find_children("*", "Light3D", true, false).filter(func(l):
		return (l is OmniLight3D or l is SpotLight3D) and l.visible)
	var shadowed := lights.filter(func(l): return l.shadow_enabled).size()
	lights = lights.filter(func(l): return not l.shadow_enabled and l.light_energy > 0.2)
	lights.sort_custom(func(a, b): return _reach(a) > _reach(b))
	for l in lights.slice(0, maxi(SHADOW_LIGHTS - shadowed, 0)):
		l.shadow_enabled = true
		l.shadow_blur = 1.5   # soft, like candlelight


func _reach(l: Light3D) -> float:
	return l.light_energy * (l.omni_range if l is OmniLight3D else (l as SpotLight3D).spot_range)


func _apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func _load_graphics() -> void:
	var cfg := ConfigFile.new()
	if Settings.persist and cfg.load(GRAPHICS_PATH) == OK:
		fullscreen = cfg.get_value("graphics", "fullscreen", fullscreen)
	if fullscreen:
		_apply_window()


func _save_graphics() -> void:
	if not Settings.persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.save(GRAPHICS_PATH)


# ---------------------------------------------------------------- keys

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_F3:
		_fps.visible = not _fps.visible
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_F9 and main and main.room and not main.cinematic and not get_tree().paused:
		get_viewport().set_input_as_handled()
		main._on_room_done()   # presenting the game: this room counts as done


## The end screen's badges: [text key, earned].
func badges() -> Array:
	return [
		["badge_no_falls", deaths == 0],
		["badge_fast", play_time < FAST_RUN],
		["badge_pages", main.pages.size() >= 6],
		["badge_hard", main.story_choice == "fight"],   # page 4's red door: the Demon without the legendary weapons
	]




# ---------------------------------------------------------------- the final blow

## The Demon's final strike (demon.gd): the world slows down, a white flash, both cameras close in;
## then the game runs on at full speed into the ending.
func final_blow() -> void:
	_stop_left = 99.0   # no hit-stop in the middle of it
	_white.color.a = 0.9
	var flash := create_tween().set_ignore_time_scale(true)
	flash.tween_property(_white, "color:a", 0.0, 0.7)
	Engine.time_scale = SLOW_MO
	var cams: Array[Camera3D] = []
	for rig in get_tree().get_nodes_in_group("camera_rigs"):
		if rig.camera:
			cams.append(rig.camera)
	for c in cams:
		var zoom := create_tween().set_ignore_time_scale(true)
		zoom.tween_property(c, "fov", c.fov * 0.72, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		zoom.tween_interval(SLOW_MO_TIME - 0.8)
		zoom.tween_property(c, "fov", c.fov, 0.6).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(SLOW_MO_TIME, true, false, true).timeout
	var back := create_tween().set_ignore_time_scale(true)
	back.tween_property(Engine, "time_scale", 1.0, 0.4)
	await back.finished
	Engine.time_scale = 1.0
	_stop_left = 0.0


# ---------------------------------------------------------------- a room's title card

func _make_card() -> void:
	_card = PanelContainer.new()
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.02, 0.015, 0.035, 0.6)
	panel.set_corner_radius_all(16)
	panel.content_margin_left = 40
	panel.content_margin_right = 40
	panel.content_margin_top = 14
	panel.content_margin_bottom = 18
	_card.add_theme_stylebox_override("panel", panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(rows)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.offset_top = -180

	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.modulate.a = 0.0
	var font := load("res://ui/fonts/EBGaramond.ttf") as Font
	_card_title = Label.new()
	_card_line = Label.new()
	for l in [_card_title, _card_line]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		l.add_theme_constant_override("outline_size", 10)
		if font:
			l.add_theme_font_override("font", font)
		rows.add_child(l)
	_card_title.add_theme_font_size_override("font_size", 64)
	_card_title.add_theme_color_override("font_color", Color("#ffe2a0"))
	_card_line.add_theme_font_size_override("font_size", 30)
	_card_line.add_theme_color_override("font_color", Color("#f4e9d2"))
	_layer.add_child(_card)


## The room's name and one line of the story, over the fade-in; it leaves by itself.
func _show_card(index: int) -> void:
	var names: Array = Settings.t("room_names")
	var lines := t_list("room_lines")
	if index >= names.size():
		return
	_card_title.text = names[index]
	_card_line.text = lines[index] if index < lines.size() else ""
	_card.modulate.a = 0.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_card, "modulate:a", 1.0, 0.5).set_delay(0.2)
	tw.tween_interval(CARD_HOLD)
	tw.tween_property(_card, "modulate:a", 0.0, 0.7)


## A soft red edge, clear in the middle.
func _edge_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.02, 0.02, 0.0), Color(0.75, 0.02, 0.02, 0.0), Color(0.8, 0.0, 0.0, 0.85)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex
