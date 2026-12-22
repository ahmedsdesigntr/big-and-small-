extends Node
## Game feel and presentation on top of main.gd (main.gd makes one, group "polish"):
##   - fades: every room fades in from black, and out before the next room
##   - hit-stop: the game freezes for a blink on a hit or a ground pound, so impacts land
##   - hurt flash: red edges on the hurt player's half of the screen
##   - Kaya and Lira's short lines during play (getting hurt, a throw, a death, a room done): cold at first,
##     warmer room by room, like the story
##   - the run's numbers (time, deaths, pages, choice) for the end screen
##   - graphics: the highest by default (apply_quality, PERF_STEPS); fullscreen and the step are saved
##     in user://graphics.cfg. F11 = fullscreen.
##   - presenter key for showing the game: F9 = this room is done, on to the next one
##   - F3: frames per second on screen (and the speed step, Q0 = the highest)
##   - when the game runs slowly for a few seconds during play it steps its graphics down, one step at a
##     time (PERF_STEPS), until it is smooth; the step is saved, so a slow computer starts smooth next time.
##     A fast computer never leaves the highest.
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
const SLOW_FPS := 55             ## below this many frames per second...
const SLOW_AFTER := 3.0          ## ...for this many seconds of play, the graphics go one step down
const LOD_FROM := 20000          ## a still mesh with more triangles than this gets distance detail levels
const CHUNK := 4.0               ## a room-wide MultiMesh is cut into pieces this many metres wide
const SETTLE := 2.5              ## seconds after a room loads or a step changes before fps counts again
## The graphics steps: 0 is the highest (the team's choice); each next one is lighter on the GPU.
##   scale: 3D resolution (FSR upscales the rest), lamps: extra lamp / candle shadows,
##   half: AO / light bounce at half size, atlas / sun: shadow map sizes,
##   lod: mesh detail falls off with distance (pixels of error; 0 = always full detail)
const PERF_STEPS := [
	{"scale": 1.0, "msaa": Viewport.MSAA_4X, "atlas": 8192, "sun": 8192, "lamps": 6, "half": false, "ssil": true, "ssao": true, "fog": true, "lod": 0.0},
	{"scale": 1.0, "msaa": Viewport.MSAA_2X, "atlas": 4096, "sun": 4096, "lamps": 2, "half": true, "ssil": true, "ssao": true, "fog": true, "lod": 1.0},
	{"scale": 0.77, "msaa": Viewport.MSAA_DISABLED, "atlas": 4096, "sun": 4096, "lamps": 0, "half": true, "ssil": false, "ssao": true, "fog": true, "lod": 2.0},
	{"scale": 0.6, "msaa": Viewport.MSAA_DISABLED, "atlas": 2048, "sun": 2048, "lamps": 0, "half": true, "ssil": false, "ssao": false, "fog": false, "lod": 4.0},
]
## A phone's steps: its renderer has no AO, light bounce or fog, 2x MSAA is nearly free on its GPU and the
## 3D resolution is what costs. The text and the buttons stay sharp at every step.
const PHONE_STEPS := [
	{"scale": 0.85, "msaa": Viewport.MSAA_2X, "atlas": 2048, "sun": 2048, "lamps": 0, "half": true, "ssil": false, "ssao": false, "fog": false, "lod": 4.0},
	{"scale": 0.7, "msaa": Viewport.MSAA_2X, "atlas": 2048, "sun": 2048, "lamps": 0, "half": true, "ssil": false, "ssao": false, "fog": false, "lod": 6.0},
	{"scale": 0.55, "msaa": Viewport.MSAA_DISABLED, "atlas": 1024, "sun": 1024, "lamps": 0, "half": true, "ssil": false, "ssao": false, "fog": false, "lod": 8.0},
]
const PhoneRoom := preload("res://scripts/phone_room.gd")
const PHONE_FPS := 60            ## no faster (heat, battery)...
const PHONE_SLOW_FPS := 40       ## ...and below this it steps down
## The floor of each room, for the footsteps (Sound.surface): "" = wood (the steps as they are).
const SURFACES := ["", "", "stone", "grass", "stone", "", "marble", "", "stone"]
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
		"badges": "Rozetler", "room_result": "Süre %s   ·   Düşme %d", "room_result_par": "Hiç düşmeden ve %s içinde: üç yıldız",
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
			"Mavren yıldızlara bakardı. Ay hâlâ ona cevap veriyor.",
			"Kule saati, barışın bozulduğu gece durmadı. Hâlâ sayıyor.",
		],
	},
	"en": {
		"continue": "Continue",
		"fullscreen_on": "Fullscreen: On", "fullscreen_off": "Fullscreen: Off",
		"journey": "Your journey", "time": "Time: %s", "deaths": "Falls: %d", "pages": "Pages found: %d / 6",
		"choice_fight": "Choice: straight to the Demon", "choice_weapons": "Choice: the legendary weapons first",
		"together": "A Giant and a Fairy. Together.",
		"badges": "Badges", "room_result": "Time %s   ·   Falls %d", "room_result_par": "Without a fall and within %s: three stars",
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
			"Mavren used to watch the stars. The moon still answers him.",
			"The tower clock did not stop the night the peace broke. It is still counting.",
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
	"tug_kaya": ["Kaya", ["Güç her zaman kazanır, böcek.", "Strength always wins, bug."],
			["Bu sefer ben kazandım. Rövanş ister misin?", "My win this time. Want a rematch?"]],
	"tug_lira": ["Lira", ["Koca kollar, küçük akıl!", "Big arms, little brain!"],
			["Büyü kaslardan güçlüdür, koca adam!", "Magic beats muscle, big guy!"]],
	"tug_tie": ["", ["Bu bitmedi.", "This isn't over."], ["Berabere. Bir daha?", "A draw. Again?"]],
	"toy_kick": ["Lira", ["Her şeyi devirmek zorunda mısın?", "Do you have to knock everything over?"],
			["Dikkat, koca ayak!", "Careful, big foot!"]],
}

var main: Node
var fullscreen := false
var deaths := 0
var room_time := 0.0              ## the same for this room, through its deaths (stars.gd)
var room_falls := 0
var play_time := 0.0              ## seconds actually playing (not paused, not in the menu)
var _layer: CanvasLayer
var _fade: ColorRect
var _flash: Array[TextureRect] = []   ## red edges: [left half, right half, whole screen]
var _quip: Label
var _quip_left := 0.0
var _quip_last := {}              ## event -> time it was last said
var _stop_left := 0.0
var _fps: Label                   ## F3
static var _lod_meshes := {}      ## mesh -> the same mesh with distance detail levels (made once)
var steps: Array = PHONE_STEPS if Settings.touch else PERF_STEPS
var perf_level := 0               ## index in steps
var _slow_for := 0.0              ## seconds of play below SLOW_FPS
var _settle := SETTLE             ## seconds before fps counts again
var _white: ColorRect             ## the final blow's flash
var _card: PanelContainer          ## a room's title card
var _card_title: Label
var _card_line: Label
var _card_room := -1              ## the room whose card was shown last (no card again on a restart)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("polish")
	var shade := CanvasLayer.new()   # a soft dark rim round the picture: the eye goes to the middle
	shade.layer = 1
	add_child(shade)
	var rim := TextureRect.new()
	rim.texture = _vignette()
	rim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rim.stretch_mode = TextureRect.STRETCH_SCALE
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(rim)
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
	_quip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quip.custom_minimum_size.x = 900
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


func _memory_report() -> void:
	var m := func(k: int) -> int: return RenderingServer.get_rendering_info(k) / 1048576
	print("MEMDBG room ", main.room_index, " texture ", m.call(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED), " MB buffer ",
		m.call(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED), " MB step ", perf_level, " fps ", Performance.get_monitor(Performance.TIME_FPS),
		" tris ", int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)), " draws ", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		" objects ", int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))


func t(key: String) -> String:
	return TEXTS[Settings.language if Settings.language in TEXTS else "en"].get(key, key)


## A text list (room_lines) in the menu's language.
func t_list(key: String) -> Array:
	return TEXTS[Settings.language if Settings.language in TEXTS else "en"].get(key, [])


func _process(delta: float) -> void:
	var fps := Engine.get_frames_per_second()
	if _fps.visible:
		_fps.text = "Q%d  %d FPS" % [perf_level, fps]
		_fps.add_theme_color_override("font_color", Color.LIGHT_GREEN if fps >= 50 else (Color.YELLOW if fps >= 35 else Color.TOMATO))
	if main and main.room and not get_tree().paused and not main.cinematic:
		play_time += delta
		room_time += delta
		_watch_speed(fps, delta)
	if _quip_left > 0.0:
		_quip_left -= delta
		_quip.modulate.a = clampf(_quip_left / 0.4, 0.0, 1.0)
		_quip.visible = _quip_left > 0.0


# ---------------------------------------------------------------- rooms and fades

## main.load_room: a new room is in. Fade in, apply the graphics quality, save the game.
func room_loaded() -> void:
	if Settings.touch:   # memory report for logcat (adb logcat -s godot)
		for k in 3:
			get_tree().create_timer(4.0 + 6.0 * k).timeout.connect(_memory_report)
	_fade.color.a = 1.0
	create_tween().tween_property(_fade, "color:a", 0.0, FADE_IN)
	Sound.surface = SURFACES[main.room_index] if main.room_index < SURFACES.size() else ""
	_settle = SETTLE
	apply_quality()
	preload("res://scripts/progress.gd").save(main)
	if main.room_index != _card_room:   # a new room (not a restart of the same one): its title card
		_card_room = main.room_index
		fresh_try()
		_show_card(main.room_index)


## Before the next room: the screen goes black (main waits out the same time it always did).
func fade_out() -> void:
	create_tween().tween_property(_fade, "color:a", 1.0, FADE_OUT)


func new_run() -> void:
	deaths = 0
	play_time = 0.0
	_card_room = -1   # the first room of a run always gets its card


## This room's time and falls start from zero.
func fresh_try() -> void:
	room_time = 0.0
	room_falls = 0


## The room is finished: its stars (stars.gd), kept if they are the best so far, and shown until the next room.
func room_done() -> void:
	var stars: int = main.STARS.earned(main.room_index, room_time, room_falls)
	main.STARS.finish(main.room_index, stars)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.offset_top = -180
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	_layer.move_child(box, _fade.get_index())   # under the fade to black
	var row: Control = preload("res://ui/star_row.gd").make(stars, -1, 52.0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	var lines := [t("room_result") % [_clock(room_time), room_falls]]
	if stars < 3:
		lines.append(t("room_result_par") % _clock(main.STARS.PAR[main.room_index]))
	for i in lines.size():
		var l := Label.new()
		l.text = lines[i]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 38 if i == 0 else 28)
		l.add_theme_color_override("font_color", Color("#ffe2a0") if i == 0 else Color("#f4e9d2"))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 10)
		box.add_child(l)
	box.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.3)
	tw.tween_interval(main.NEXT_ROOM_DELAY - 0.3)
	tw.tween_callback(box.queue_free)


func _clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func player_died() -> void:
	deaths += 1
	room_falls += 1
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
	if Settings.halves():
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
	var lines: Array = q[2] if main.ORDER.find(main.room_index) >= main.ORDER.find(3) else q[1]
	say(speaker, lines[1 if Settings.language == "en" else 0], QUIP_TIME)


## Kaya or Lira says this, at the bottom of the screen.
func say(speaker: String, text: String, time: float) -> void:
	_quip.text = "%s: %s" % [speaker, text]
	_quip.add_theme_color_override("font_color", KAYA_COLOR if speaker == "Kaya" else LIRA_COLOR)
	_quip.visible = true
	_quip_left = time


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
	var rows := [[t("journey"), 64, Color("#ffe2a0")],
		[t("time") % _clock(play_time), 38, Color("#f4e9d2")],
		[t("deaths") % deaths, 38, Color("#f4e9d2")],
		[t("pages") % main.pages.size(), 38, Color("#f4e9d2")]]
	rows.append([Settings.t("keepsakes") % [main.STARS.total(), main.ORDER.size() * 3, main.STARS.relics(), main.RELIC.ALL.size()], 38, Color("#f4e9d2")])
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


## The game runs at its highest graphics (the team's choice), stepping down only on a slow computer. project.godot
## sets the engine side (4x MSAA + SMAA, 8K shadows, full-size AO / SSIL, 16x texture filtering, finer
## volumetric fog, no LOD pop); this adds what a split-screen half (a SubViewport) does not take from the
## project, and the room's own upgrades:
##   - every 3D view: full resolution, MSAA 4x + SMAA, debanding, an 8K shadow atlas, no mesh LOD
##   - every room: light bounce (SSIL) and contact shadows (SSAO) on
##   - the room's strongest lamps and candles cast soft shadows (up to SHADOW_LIGHTS of them)
func apply_quality(of: Node3D = null) -> void:   # `of`: a room that is not main.room (the intro's)
	var q: Dictionary = steps[perf_level]
	var index: int = 0 if of else (main.room_index if main else 0)
	var root := get_tree().root
	root.scaling_3d_scale = q.scale
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if q.scale >= 1.0 or Settings.touch else Viewport.SCALING_3D_MODE_FSR
	root.msaa_3d = Viewport.MSAA_DISABLED if "nomsaa" in Settings.exp else q.msaa
	root.positional_shadow_atlas_size = q.atlas
	root.mesh_lod_threshold = q.lod
	RenderingServer.directional_shadow_atlas_set_size(q.sun, true)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, q.half, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH, q.half, 0.5, 4, 50.0, 300.0)
	var room: Node3D = of if of else (main.room if main else null)
	if not room:
		return
	for v: SubViewport in main.find_children("*", "SubViewport", true, false):
		v.scaling_3d_scale = q.scale
		v.scaling_3d_mode = root.scaling_3d_mode
		v.msaa_3d = Viewport.MSAA_DISABLED if "nomsaa" in Settings.exp else q.msaa
		v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if Settings.touch else Viewport.SCREEN_SPACE_AA_SMAA
		v.use_debanding = true
		v.mesh_lod_threshold = q.lod
		v.positional_shadow_atlas_size = q.atlas
	for we: WorldEnvironment in room.find_children("*", "WorldEnvironment", true, false):
		var env := we.environment
		if env:
			if not env.has_meta("made_fog"):   # the room's own fog, to give it back on a higher step
				env.set_meta("made_fog", env.volumetric_fog_enabled)
			env.ssao_enabled = q.ssao
			env.ssil_enabled = q.ssil
			env.volumetric_fog_enabled = env.get_meta("made_fog") and q.fog
			if Settings.touch and not env.has_meta("phone_light"):
				env.set_meta("phone_light", true)   # no bounced light in a phone's renderer, and a small screen in daylight
				env.tonemap_exposure *= 1.3
				env.ambient_light_energy *= 1.4
				if index == 6:           # the ballroom's black floor swallowed the fight
					env.tonemap_exposure *= 1.15
					env.ambient_light_energy *= 1.25
			if not env.has_meta("rich"):
				env.set_meta("rich", true)
				env.glow_enabled = not "noglow" in Settings.exp   # candles, runes and Lira's wings bloom a little
				env.glow_intensity = maxf(env.glow_intensity, 0.8)
				env.glow_bloom = maxf(env.glow_bloom, 0.04)
				env.adjustment_enabled = not "noadjust" in Settings.exp   # richer colour, deeper shadows
				env.adjustment_saturation = maxf(env.adjustment_saturation, 1.14)
				env.adjustment_contrast = maxf(env.adjustment_contrast, 1.06)
	_light_shadows(room, q.lamps)
	if "noshadows" in Settings.exp:
		for l: Light3D in room.find_children("*", "Light3D", true, false):
			l.shadow_enabled = false
	if Settings.touch:
		_phone_shadows(room)
		if not "nolight" in Settings.exp:
			PhoneRoom.lighten(room, index)
	_ambient(room, index)
	preload("res://scripts/room_art.gd").dress(room, index)
	_add_lods(room)   # at step 0 (lod 0) the meshes still draw at full detail; the pieces only cull better


## What floats in each room's air (room index -> [colour, size m, how many, rise m/s]): dust in the sunbeams,
## fireflies in the greenhouse, cold sparks under the stars. Cheap particles; made once per room.
const AMBIENT := {
	0: [Color(1.0, 0.85, 0.55, 0.5), 0.05, 50, 0.04], 1: [Color(1.0, 0.8, 0.45, 0.5), 0.05, 70, 0.05],
	2: [Color(0.7, 0.8, 1.0, 0.4), 0.04, 30, 0.1], 3: [Color(0.8, 1.0, 0.4, 0.9), 0.09, 36, 0.12],
	4: [Color(0.9, 0.55, 0.4, 0.5), 0.05, 40, 0.06], 5: [Color(0.85, 0.7, 0.5, 0.5), 0.05, 60, 0.04],
	6: [Color(0.8, 0.5, 1.0, 0.7), 0.08, 40, 0.1], 7: [Color(0.6, 0.85, 1.0, 0.9), 0.07, 60, 0.05],
	8: [Color(1.0, 0.75, 0.4, 0.6), 0.05, 50, 0.08],
}


func _ambient(room: Node3D, index: int) -> void:
	if room.has_meta("ambient") or not AMBIENT.has(index) or "noambient" in Settings.exp:
		return
	room.set_meta("ambient", true)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in room.get_node("Build").find_children("*", "MeshInstance3D", true, false):
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var a: Array = AMBIENT[index]
	var p := CPUParticles3D.new()
	p.name = "Ambient"
	p.amount = int(a[2] * (0.6 if Settings.touch else 1.0))
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(box.size.x * 0.5, minf(box.size.y, 7.0) * 0.5, box.size.z * 0.5)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = a[3] * 0.5
	p.initial_velocity_max = a[3] * 1.5
	p.gravity = Vector3.ZERO
	p.color = a[0]
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * a[1]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _soft_dot()
	quad.material = m
	p.mesh = quad
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.add_child(p)
	p.global_position = box.get_center()


static var _rim: Texture2D


func _vignette() -> Texture2D:
	if _rim == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(1.0, 0.5)
		g.width = 128
		g.height = 128
		var grad := Gradient.new()
		grad.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
		grad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.5)])
		g.gradient = grad
		_rim = g
	return _rim


static var _dot: Texture2D

## A soft round spot (white, fading to clear at the edge) for the particles.
func _soft_dot() -> Texture2D:
	if _dot == null:
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 64
		g.height = 64
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		g.gradient = grad
		_dot = g
	return _dot


## Distance detail levels for the room's heaviest still meshes (the library's book rows are 67 000
## triangles each, 116 of them; the candlesticks 213 000), which the art came without. Made once per mesh.
func _add_lods(room: Node3D) -> void:
	if room.has_meta("lods") or "nolods" in Settings.exp:
		return
	room.set_meta("lods", true)
	for mi: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is ArrayMesh and mi.skin == null and not mi.get_parent() is Skeleton3D:   # still meshes only
			mi.mesh = _with_lods(mi.mesh)
	for mm: MultiMeshInstance3D in room.find_children("*", "MultiMeshInstance3D", true, false):
		if mm.multimesh and mm.multimesh.mesh is ArrayMesh and mm.visible:
			_split(mm, _with_lods(mm.multimesh.mesh))


## A MultiMesh across the whole room is drawn (and put in every shadow) as one piece, always at full detail,
## since the camera is inside it: cut it into CHUNK-wide pieces, each seen, shadowed and detailed on its own.
## The original is hidden, not removed.
func _split(mm: MultiMeshInstance3D, mesh: ArrayMesh) -> void:
	var src := mm.multimesh
	if src.transform_format != MultiMesh.TRANSFORM_3D or src.instance_count < 8:
		src.mesh = mesh
		return
	var cells := {}
	for i in src.visible_instance_count if src.visible_instance_count >= 0 else src.instance_count:
		var at := src.get_instance_transform(i).origin
		var key := Vector3i(floori(at.x / CHUNK), floori(at.y / CHUNK), floori(at.z / CHUNK))
		if key not in cells:
			cells[key] = []
		cells[key].append(i)
	for key in cells:
		var ids: Array = cells[key]
		var part := MultiMesh.new()
		part.transform_format = MultiMesh.TRANSFORM_3D
		part.use_colors = src.use_colors
		part.use_custom_data = src.use_custom_data
		part.mesh = mesh
		part.instance_count = ids.size()
		for j in ids.size():
			part.set_instance_transform(j, src.get_instance_transform(ids[j]))
			if src.use_colors:
				part.set_instance_color(j, src.get_instance_color(ids[j]))
			if src.use_custom_data:
				part.set_instance_custom_data(j, src.get_instance_custom_data(ids[j]))
		var piece := MultiMeshInstance3D.new()
		piece.name = "%sPart" % mm.name
		piece.multimesh = part
		piece.material_override = mm.material_override
		piece.cast_shadow = mm.cast_shadow
		piece.layers = mm.layers
		mm.add_sibling(piece)
		piece.transform = mm.transform
	mm.visible = false


func _with_lods(m: ArrayMesh) -> ArrayMesh:
	if m in _lod_meshes:
		return _lod_meshes[m]
	var out := m
	var tris := 0
	for i in m.get_surface_count():
		tris += m.surface_get_array_index_len(i) / 3
	var has_lods: bool = m.get_surface_count() > 0 and not RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []).is_empty()
	if tris > LOD_FROM and m.get_blend_shape_count() == 0 and not has_lods:
		var im := ImporterMesh.new()
		for i in m.get_surface_count():
			im.add_surface(m.surface_get_primitive_type(i), m.surface_get_arrays(i), [], {},
					m.surface_get_material(i), m.surface_get_name(i), m.surface_get_format(i))
		im.generate_lods(25.0, 60.0, [])
		out = im.get_mesh()
		out.resource_name = m.resource_name
	_lod_meshes[m] = out
	_lod_meshes[out] = out
	return out


## Soft shadows from the room's brightest lamps and candles: the strongest omni / spot lights (by
## brightness x reach) that the room didn't give a shadow, until `count` lights cast one.
func _light_shadows(room: Node3D, count: int) -> void:
	var lights: Array = room.find_children("*", "Light3D", true, false).filter(func(l):
		return (l is OmniLight3D or l is SpotLight3D) and l.visible)
	for l in lights:   # take back the ones given before (the step may have changed)
		if l.has_meta("polish_shadow"):
			l.shadow_enabled = false
			l.remove_meta("polish_shadow")
	if count <= 0:
		return
	var shadowed := lights.filter(func(l): return l.shadow_enabled).size()
	lights = lights.filter(func(l): return not l.shadow_enabled and l.light_energy > 0.2)
	lights.sort_custom(func(a, b): return _reach(a) > _reach(b))
	for l in lights.slice(0, maxi(count - shadowed, 0)):
		l.shadow_enabled = true
		l.shadow_blur = 1.5   # soft, like candlelight
		l.set_meta("polish_shadow", true)


## Every shadow pass draws the room again, and that was most of a phone's work: the sun casts in one pass
## instead of four, and a lamp (six passes) casts only where no sun or spot light already grounds things.
func _phone_shadows(room: Node3D) -> void:
	var lights: Array = room.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled)
	var grounded := lights.any(func(l): return not l is OmniLight3D)
	for l in lights:
		if l is DirectionalLight3D:
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			l.directional_shadow_max_distance = 40.0
		elif l is OmniLight3D:
			l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
			l.shadow_enabled = not grounded


## One graphics step (0 = the highest); saved.
func set_perf_level(level: int) -> void:
	perf_level = clampi(level, 0, steps.size() - 1)
	_slow_for = 0.0
	_settle = SETTLE
	apply_quality()
	_save_graphics()


## A few seconds below SLOW_FPS during play: one graphics step down. Not right after a room loads (shaders
## warming up), never headless (tests).
func _watch_speed(fps: float, delta: float) -> void:
	if DisplayServer.get_name() == "headless" or perf_level >= steps.size() - 1 or "nostep" in Settings.exp:
		return
	if _settle > 0.0:
		_settle -= delta
		return
	_slow_for = _slow_for + delta if fps > 0 and fps < (PHONE_SLOW_FPS if Settings.touch else SLOW_FPS) else maxf(_slow_for - delta * 2.0, 0.0)
	if _slow_for >= SLOW_AFTER:
		set_perf_level(perf_level + 1)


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
		perf_level = clampi(cfg.get_value("graphics", "perf_level", 0), 0, steps.size() - 1)
	if Settings.touch:
		Engine.max_fps = PHONE_FPS
	if fullscreen:
		_apply_window()


func _save_graphics() -> void:
	if not Settings.persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "fullscreen", fullscreen)
	cfg.set_value("graphics", "perf_level", perf_level)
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
