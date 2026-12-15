extends Node
## The game: menus, the rooms in order, page counter, on-screen cards and the cameras.
## Starts on the main menu (ui/menu.gd). Options / Esc pauses and opens the pause menu.
## Two camera modes (menu setting, or Tab while playing):
##   split (default): each player gets half the screen and a camera behind them (camera_rig.gd), like It Takes Two
##   shared: each room's own RoomCamera, both players on one screen
## Walls in the group "cutaway" (the room's front side) are always hidden, so cameras can look in from outside.
## Touchpad / Backspace restarts the room. H / D-pad up: a hint. Test keys while playing: 1-9 jump to that room.
## Settings (language, sound, who plays whom) live in the autoload Settings (scripts/settings.gd).
# shortcut: this is a minimal GameManager; Person 2's GameManager (fades, page drawings, voice) replaces it.

const ROOMS := [
	"res://scenes/rooms/room_01.tscn",  # bedroom
	"res://scenes/rooms/room_02.tscn",  # library
	"res://scenes/rooms/room_03.tscn",  # courtyard (interlude)
	"res://scenes/rooms/room_04.tscn",  # greenhouse
	"res://scenes/rooms/room_05.tscn",  # iron gallery
	"res://scenes/rooms/room_06.tscn",  # Mavren's study
	"res://scenes/rooms/room_07.tscn",  # ballroom
	"res://scenes/rooms/room_08.tscn",  # observatory
	"res://scenes/rooms/room_09.tscn",  # clock tower
]
## The order they are played in (a room's number in ROOMS never changes: saves, stars and its story hang on it).
const ORDER := [0, 1, 7, 2, 3, 4, 5, 8, 6]
## Music per room (Sound.MUSIC): the house, then darker from the greenhouse on, then the boss.
const ROOM_MUSIC := ["villa", "villa", "villa", "tension", "tension", "tension", "boss", "villa", "tension"]
## A quiet background loop per room under the music (audio/sfx, made by tools/make_sfx.gd): [sound, volume dB].
## The courtyard has its rain (scenes/rooms/lightning.gd) instead.
const ROOM_AMBIENCE := [
	["amb_house_loop", -14.0], ["amb_house_loop", -14.0], ["", 0.0], ["amb_greenhouse_loop", -12.0],
	["amb_dungeon_loop", -11.0], ["amb_house_loop", -15.0], ["amb_boss_loop", -10.0],
	["amb_house_loop", -16.0], ["amb_dungeon_loop", -15.0],
]
## The exit gesture and its sound grow warmer: cold nod, fist bump, high five (the plan's arc).
const ROOM_END_SOUNDS := [
	["gesture_nod", "room_complete_cold"], ["gesture_nod", "room_complete_cold"],
	["gesture_fistbump", "room_complete_warm"], ["gesture_fistbump", "room_complete_warm"],
	["gesture_fistbump", "room_complete_warm"], ["gesture_highfive", "room_complete_joy"],
	["gesture_highfive", "room_complete_joy"], ["gesture_nod", "room_complete_cold"],
	["gesture_highfive", "room_complete_joy"],
]
const ENDING_LINES := ["ending_1", "ending_2", "ending_3", "ending_4", "ending_5", "ending_credits"]
const ENDING_LINE_TIME := 4.5
const CARD_TIME := 6.0
const EQUIP_HUD := preload("res://ui/equip_hud.gd")
const NOTE_TIME := 20.0        ## seconds the last page's note stays under the small parchment
const NOTE_CHARS := 110        ## the note shows this much of the page's text
const PAGE_CARD_TIME := 10.0  ## a found page stays this long at the bottom, then its text stays small at the top left
const NEXT_ROOM_DELAY := 3.0
const PAGE_REACTION := preload("res://scenes/story/page_reaction.gd")
const SCROLL_CINEMATIC := preload("res://scenes/story/scroll_cinematic.gd")
const VIDEO_CLIP := preload("res://scenes/story/video_clip.gd")
## Finished video clips (scenes/story/video_clip.gd): scroll 6's and the ending.
## A clip that is missing falls back to the drawn scene (scroll_cinematic.gd) or the ending's lines.
const SCROLL_VIDEOS := {6: "res://scenes/story/scroll6.ogv"}
const ENDING_VIDEO := "res://scenes/story/ending.ogv"
const PAGE_BANTER := preload("res://scenes/story/page_banter.gd")
const STORY_DOORS := preload("res://scenes/story/story_doors.gd")

@export var debug_keys := true

var room: Node3D
var room_index := 0
var pages: Array[int] = []
var menu: Control
var _screens: CanvasLayer
var _card: Label
var _card_left := 0.0
var parchment: Control
var piece_order: Array[int] = [0, 1, 2, 3, 4, 5]   ## page number - 1 -> which parchment piece it gives (shuffled each game)
var _note: Label               ## the last page found, small, under the parchment
var _note_text := ""
var _note_left := 0.0
var _paper := false   ## the card is a page (tall paper): the weapon slots hide behind it meanwhile
var _ending := false
var _huds: CanvasLayer
var touch: CanvasLayer            ## phone controls (scripts/touch.gd), null on a computer
var net: Node                     ## two phones on one Wi-Fi (scripts/net.gd), null on a computer
var _boss_bar: Control   ## ui/boss_heart.gd (value / max_value like the old bar)
var _skip_line := false
var _from_host := false          ## load_room was asked by the host phone
var cinematic: Node             ## the story page cinematic playing now (scenes/story/page_cinematic.gd), or null
var story_choice := ""          ## after page 4: "fight" (straight to the ballroom) or "weapons" (rooms 5-6 first)
var polish: Node                ## scripts/polish.gd: fades, hit-stop, hurt flash, lines, end screen, graphics
var hints: Node                 ## scripts/hints.gd: help when the players are stuck
const PROGRESS := preload("res://scripts/progress.gd")   ## the saved game (Continue)
const STARS := preload("res://scripts/stars.gd")         ## stars and keepsakes, kept for good
const RELIC := preload("res://scenes/parts/relic.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # keeps listening for Options while the game is paused
	add_to_group("hud")
	polish = preload("res://scripts/polish.gd").new()
	polish.main = self
	add_child(polish)
	hints = preload("res://scripts/hints.gd").new()
	hints.main = self
	add_child(hints)
	if Settings.touch:
		var face := FontVariation.new()
		face.base_font = preload("res://ui/fonts/EBGaramond.ttf")
		face.variation_opentype = {"wght": 600}
		ThemeDB.get_default_theme().default_font = face
		ThemeDB.fallback_font = face
		touch = preload("res://scripts/touch.gd").new()
		touch.main = self
		add_child(touch)
		net = preload("res://scripts/net.gd").new()
		net.name = "Net"
		net.main = self
		add_child(net)
		polish.apply_quality()   # the phone's settings from the first frame, not only once a room is up
		ResourceLoader.load_threaded_request(ROOMS[0])   # read the first room while the menu and the intro play
	_make_parchment()
	_make_card()                  # after the parchment: the text card is drawn over the flying piece
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	menu = preload("res://ui/menu.gd").new()
	menu.main = self
	layer.add_child(menu)
	menu.open("main")
	Sound.music("menu")
	Input.joy_connection_changed.connect(func(_id: int, _on: bool) -> void:
		if room:
			show_controllers())


## Menu "Start": the intro cinematic (scenes/intro), then Room 1. Skippable with Options / Esc.
func play_intro(from_host := false) -> void:
	if net and net.client() and not from_host:
		return
	if net:
		net.sync_intro()
	menu.close()
	Sound.music("")   # the intro has its own music, sounds and voices
	var intro: Node = preload("res://scenes/intro/intro.tscn").instantiate()
	add_child(intro)
	intro.finished.connect(func() -> void: start_game(0))


## From the menus: a new game from this room.
func start_game(index: int) -> void:
	pages.clear()
	story_choice = ""
	piece_order.shuffle()                      # the pieces come in a random order, not room by room
	parchment.reset()
	parchment.visible = true
	_note_text = ""
	_update_note()
	polish.new_run()
	load_room(index)
	Sound.play("game_start")
	show_controllers()


## Main menu "Continue": the saved room, with the pages, parchment pieces and choice found so far.
func continue_game() -> void:
	parchment.reset()
	parchment.visible = true
	var at := PROGRESS.load_into(self)
	if at < 0:
		start_game(0)
		return
	for number in pages:   # the pieces already found sit in their places, no fly-in
		var piece := piece_for(number)
		parchment.found.append(piece)
		parchment._slots[piece].self_modulate = Color.WHITE
	parchment._layout()
	_note_text = ""
	_update_note()
	polish.new_run()
	load_room(at)
	Sound.play("game_start")
	show_controllers()


func resume(from_net := false) -> void:
	if net and not from_net:
		net.sync_pause(false)
	get_tree().paused = false
	menu.close()
	Sound.play("pause_out")


func to_main_menu() -> void:
	if room:
		room.queue_free()
		remove_child(room)
		room = null
	if net and net.linked:
		net.stop()
	_clear_screens()
	parchment.visible = false
	_update_note()
	get_tree().paused = false
	_card.visible = false
	_card_left = 0.0
	Sound.loops_off()
	Sound.music("menu")
	menu.open("main")


## Which controller drives whom; shown at start and whenever a controller is plugged in or out.
func show_controllers() -> void:
	if touch:
		show_card(Settings.t("touch_help"), 9.0)
		return
	var pads := Input.get_connected_joypads()
	var lines: Array[String] = []
	for who in ["Kaya", "Lira"]:
		var device := Settings.device_for(who)
		var pad: String = Settings.t("pad") % [device + 1, Input.get_joy_name(device)] if device in pads else Settings.t("no_pad")
		lines.append("%s: %s" % [who, pad])
	show_card("\n".join(lines))


## Two phones, the other one: only the host says which room is loaded (net.gd).
func follow_host(index: int) -> void:
	if not room:   # the host started a game while this phone sat in the menu
		parchment.reset()
		parchment.visible = true
		polish.new_run()
	_from_host = true
	load_room(index)
	_from_host = false


func load_room(index: int) -> void:
	if net and net.client() and not _from_host:
		return
	if room:
		room.queue_free()
		remove_child(room)
	room_index = clampi(index, 0, ROOMS.size() - 1)
	if cinematic and cinematic.get_script() == VIDEO_CLIP:
		cinematic.end()   # another room while a clip plays (presenter key, menus): the clip stops
	get_tree().paused = false
	menu.close()
	Sound.loops_off()
	Sound.music(ROOM_MUSIC[room_index])
	room_ambience()
	room = load(ROOMS[room_index]).instantiate()
	room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(room)
	var exit := room.get_node_or_null("Exit")
	if exit:
		exit.completed.connect(_on_room_done)
	var demon := room.get_node_or_null("Demon")
	_boss_bar.visible = false
	if demon:
		demon.defeated.connect(play_ending)
		demon.hp_changed.connect(_on_boss_hp)
	apply_players()
	var guide := preload("res://scenes/parts/guide.gd").new()   # prompts over parts, targets, door lights
	guide.name = "Guide"
	var relic := RELIC.of(room_index)
	if relic:
		room.add_child(relic)
	preload("res://scenes/parts/toy.gd").spawn_all(room, room_index)   # things to kick about
	var tug := preload("res://scenes/parts/tug.gd").of(room_index)      # the tug of war mini game
	if tug:
		room.add_child(tug)
	room.add_child(guide)
	if room_index == 3 and 4 in pages:
		_raise_story_doors(false)   # the greenhouse again after page 4: the two doors are already there
	polish.room_loaded()   # fade in, the room's title card, graphics quality, save the game
	if net:
		net.sync_room()


## The room's quiet background loop (ROOM_AMBIENCE).
func room_ambience() -> void:
	var amb: Array = ROOM_AMBIENCE[room_index]
	if amb[0] != "":
		Sound.loop_on("ambience", amb[0], amb[1])


## Gives each character its controller (character choice) and rebuilds the cameras.
func apply_players() -> void:
	if not room:
		return
	for who in ["Kaya", "Lira"]:
		room.get_node(who).device = Settings.device_for(who)
		_set_role(who)
	if 5 in pages:
		room.get_node("Kaya").learn("punch")   # page 5: the giants' magic
	if 6 in pages:
		room.get_node("Lira").learn("bolt")    # page 6: the fairies' magic
	_apply_camera()
	_make_equip_huds()


## A player died (pit, fall, the Demon's slam, Share). In the boss fight only the current
## phase starts over; anywhere else the whole room does.
func player_died(player: Node3D) -> void:
	if not player.dead or not room:
		return   # already revived by the other player's death
	polish.player_died()
	var demon := room.get_node_or_null("Demon")
	if demon and demon.fighting():
		demon.restart_phase()
		Sound.play("room_restart")
		show_card(Settings.t("boss_retry"))
	else:
		restart_room(Settings.t("fell"))


## The ending: the Demon is gone. The ending clip (ENDING_VIDEO; without it, lines on a dark screen),
## the end screen, then the main menu. Any of Cross / Options / Enter / Esc skips.
func play_ending() -> void:
	_ending = true
	polish.room_done()
	Sound.loops_off()
	Sound.music("ending")
	await get_tree().create_timer(1.5).timeout
	if room:
		room.queue_free()
		remove_child(room)
		room = null
	_clear_screens()
	_card.visible = false
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.015, 0.04)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	if ResourceLoader.exists(ENDING_VIDEO):
		Sound.music("")   # the ending clip has its own sound
		var clip: Node = VIDEO_CLIP.new()
		clip.path = ENDING_VIDEO
		add_child(clip)
		var over := [false]
		clip.finished.connect(func() -> void: over[0] = true)
		_skip_line = false
		while not over[0]:
			if _skip_line:
				clip.end()   # a skip from outside the clip (the tests)
			await get_tree().process_frame
		Sound.music("ending")
	else:
		await _ending_lines(layer)
	await polish.end_screen()   # the run in numbers: time, falls, pages, the choice
	layer.queue_free()
	_ending = false
	PROGRESS.clear()            # the story is over: Continue goes away
	to_main_menu()


## The ending's lines on the dark screen, when there is no ending clip.
func _ending_lines(layer: CanvasLayer) -> void:
	var line := Label.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 46)
	line.add_theme_color_override("font_color", Color("#f4e9d2"))
	layer.add_child(line)
	for key in ENDING_LINES:
		_skip_line = false
		line.text = Settings.t(key)
		line.modulate.a = 0.0
		create_tween().tween_property(line, "modulate:a", 1.0, 0.8)
		var left := ENDING_LINE_TIME
		while left > 0.0 and not _skip_line:
			await get_tree().process_frame
			left -= get_process_delta_time()


## Touchpad: the room starts over (its page has to be found again).
func restart_room(message := "") -> void:
	if message == "":
		polish.fresh_try()   # their own choice, not a fall: the room's time and falls count from zero
	load_room(room_index)
	Sound.play("room_restart")
	show_card(message if message != "" else Settings.t("restarted"))


func toggle_pause(from_net := false) -> void:
	if net and not from_net and room and not cinematic:
		net.sync_pause(not get_tree().paused)
	if cinematic:
		return   # a story cinematic holds the game paused; it ends by itself or is skipped
	if get_tree().paused:
		resume()
	elif room:
		get_tree().paused = true
		_card.visible = false
		_card_left = 0.0
		Sound.play("pause_in")
		menu.open("pause")


func set_split_screen(on: bool) -> void:
	Settings.set_split_screen(on)
	if room:
		_apply_camera()


## Which parchment piece (0..5) the page with this number gives in this game.
func piece_for(number: int) -> int:
	return piece_order[(number - 1) % piece_order.size()]


## A page or secret scroll was taken. Pages 1-4 (the story) play their cinematic the first time;
## scroll 6 plays its short cinematic (scroll_cinematic.gd) the first time, then shows the paper card like
## scroll 5 and pages found again.
func page_found(number: int, text: String) -> void:
	Sound.play("clue_pickup")
	if number <= 4 and number not in pages:
		pages.append(number)
		_play_page_story(number, text)
		return
	var first := number not in pages
	if first:
		pages.append(number)
	var title: String = Settings.t("page") % number if number <= 4 else Settings.t("scroll")
	var card: String = title + "\n" + text
	if number == 5 or number == 6:
		var who := "Kaya" if number == 5 else "Lira"
		room.get_node(who).learn("punch" if number == 5 else "bolt")
		card += "\n\n" + Settings.t("learned_punch" if number == 5 else "learned_bolt")
	if first and number in SCROLL_CINEMATIC.TEXTS:
		await _play_scroll_story(number)   # the scroll's own short cinematic, then its card
		if not room:
			return
	elif number == 5 or number == 6:
		Sound.play("game_start", -6.0)
	if first:
		parchment.add_piece(piece_for(number))
	Sound.play("clue_card_open", -4.0)
	_set_note(card)
	show_card(card + "
" + String(Settings.t("close_hint")), PAGE_CARD_TIME, true)


## Pages 1-4: the story cinematic (scenes/story) with the game paused under it; then the parchment piece
## flies in and the page's text stays small under the parchment. Page 4 ends with the choice of route.
func _play_page_story(number: int, text: String) -> void:
	get_tree().paused = true
	Sound.loops_off()
	Sound.music("")
	_card.visible = false
	_card_left = 0.0
	var reaction := number in PAGE_REACTION.SCENES
	cinematic = preload("res://scenes/story/page_cinematic.gd").new()
	cinematic.number = number
	cinematic.hold_black = reaction or number == 4   # a room scene follows on black
	add_child(cinematic)
	await cinematic.finished
	cinematic = null
	if not room:
		return
	get_tree().paused = false
	if reaction:
		await _play_page_reaction(number)
		if not room:
			return
	if number == 4:
		await _raise_story_doors(true)   # the choice: the Demon's door or the legendary weapons' door
		if not room:
			return
	Sound.music(ROOM_MUSIC[room_index])
	room_ambience()   # the page's cinematic stopped every loop
	if number in PAGE_BANTER.LINES:   # Kaya and Lira react while the game goes on (no cutscene)
		var banter: Node = PAGE_BANTER.new()
		banter.number = number
		banter.room = room
		room.add_child(banter)
	parchment.add_piece(piece_for(number))
	_set_note((Settings.t("page") % number) + "\n" + text)


## A secret scroll's first pickup: its short cinematic (scenes/story/scroll_cinematic.gd): the paper with
## its ink drawing, then the weapon forming in the room. The split screens, slots and parchment hide meanwhile.
func _play_scroll_story(number: int) -> void:
	Sound.loops_off()
	Sound.music("")
	_card.visible = false
	_card_left = 0.0
	for layer in [_screens, _huds]:
		if layer:
			layer.visible = false
	parchment.visible = false
	_update_note()
	var c: Node
	if SCROLL_VIDEOS.has(number) and ResourceLoader.exists(SCROLL_VIDEOS[number]):
		get_tree().paused = true   # the scroll's finished clip instead of the drawn scene
		c = VIDEO_CLIP.new()
		c.path = SCROLL_VIDEOS[number]
	else:
		c = SCROLL_CINEMATIC.new()
		c.number = number
		c.room = room
		c.paper_texture = load("res://ui/parchment/piece_%d.png" % piece_for(number))
	cinematic = c
	add_child(c)
	await c.finished
	cinematic = null
	if not room:
		return
	get_tree().paused = false
	parchment.visible = true
	apply_players()   # devices, cameras, split screens and slots back as they were
	Sound.music(ROOM_MUSIC[room_index])
	room_ambience()


## After page 4: two doors rise in the greenhouse garden (scenes/story/story_doors.gd). The red one leads
## straight to the ballroom ("fight"), the gold one (the room's Exit) to the legendary weapons ("weapons").
## `scene`: the short rise scene with its own camera; false when Room 4 starts again after page 4.
func _raise_story_doors(scene: bool) -> void:
	var doors: Node3D = STORY_DOORS.new()
	doors.room = room
	room.add_child(doors)
	doors.chosen.connect(func(which: String) -> void: story_choice = which)
	doors.demon_door.completed.connect(_on_room_done)   # the gold door is the Exit, already connected
	if scene:
		for layer in [_screens, _huds]:
			if layer:
				layer.visible = false
		parchment.visible = false
		_update_note()
		cinematic = doors
		doors.rise(true)
		await doors.finished
		cinematic = null
		if not room:
			return
		parchment.visible = true
		apply_players()
	else:
		doors.rise(false)
	show_card(Settings.t("doors_hint"), 8.0)


## After a page's cinematic: Kaya and Lira react in the room (scenes/story/page_reaction.gd), seen through
## its own camera; the split screens, slots and parchment hide meanwhile and come back after.
func _play_page_reaction(number: int) -> void:
	var r: Node = PAGE_REACTION.new()
	r.number = number
	r.room = room
	r.paper_texture = load("res://ui/parchment/piece_%d.png" % piece_for(number))
	for layer in [_screens, _huds]:
		if layer:
			layer.visible = false
	parchment.visible = false
	_update_note()
	cinematic = r
	add_child(r)
	await r.finished
	cinematic = null
	if not room:
		return
	parchment.visible = true
	apply_players()   # devices, cameras, split screens and slots back as they were


## A hidden keepsake was taken (scenes/parts/relic.gd).
func relic_found(text: String) -> void:
	show_card(String(Settings.t("relic")) + "\n" + text, 9.0)


func show_card(text: String, time := CARD_TIME, paper := false) -> void:
	_style_card(paper)
	_card.text = text
	_card.visible = true
	_card_left = time


## The close key (X / R3): hides the big page card at once and sends the flying parchment piece to its place.
func close_card() -> void:
	_card_left = 0.0
	_card.visible = false
	if parchment:
		parchment.skip()


func card_text() -> String:
	return _card.text if _card.visible else ""


func _process(delta: float) -> void:
	_keep_clear()
	if _card_left > 0.0:
		_card_left -= delta
		_card.visible = _card_left > 0.0
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note_text = ""
			_update_note()


func _unhandled_input(event: InputEvent) -> void:
	if cinematic:
		return   # the cinematic reads its own buttons
	if _ending:
		var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]) \
				or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_ESCAPE])
		if skip:
			_skip_line = true
			get_viewport().set_input_as_handled()
		return
	var pause_pressed: bool = (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE)
	if pause_pressed:
		get_viewport().set_input_as_handled()
		if menu.visible:
			menu.back()   # pause screen: back to the game; settings: back to the pause screen
		else:
			toggle_pause()
		return
	if menu.visible or not room:
		return
	var close_pressed: bool = (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_RIGHT_STICK) 			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_X)
	if close_pressed:
		close_card()
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_TOUCHPAD:
		restart_room()
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_DPAD_UP:
		hints.ask()
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_BACKSPACE:
		restart_room()
	elif event.physical_keycode == KEY_TAB:
		set_split_screen(not Settings.split_screen)
	elif event.physical_keycode == KEY_H:
		hints.ask()
	elif debug_keys and event.physical_keycode >= KEY_1 and event.physical_keycode <= KEY_9:
		load_room(ORDER[event.physical_keycode - KEY_1])


func _on_room_done() -> void:
	for s in ROOM_END_SOUNDS[room_index]:
		Sound.play(s)
	polish.quip("room_done")
	polish.room_done()
	var done_room := room
	var at := ORDER.find(room_index)
	var next: int = ORDER[at + 1] if at + 1 < ORDER.size() else -1
	if room_index == 3 and story_choice == "fight":
		next = 6   # page 4's choice: straight to the ballroom, without the legendary weapons
	await get_tree().create_timer(NEXT_ROOM_DELAY - polish.FADE_OUT, false).timeout  # waits while paused
	if room == done_room and next >= 0:
		polish.fade_out()   # black for the last moment, the next room fades in
	await get_tree().create_timer(polish.FADE_OUT, false).timeout
	if room == done_room and next >= 0:  # not if someone jumped rooms meanwhile
		load_room(next)


func _apply_camera() -> void:
	_clear_screens()
	for wall in get_tree().get_nodes_in_group("cutaway"):
		wall.visible = false
	var room_cam: Camera3D = room.get_node("RoomCamera")
	room_cam.current = not Settings.split_screen
	if not Settings.split_screen:
		for player_name in ["Kaya", "Lira"]:
			room.get_node(player_name).view_yaw = room_cam.global_rotation.y
		return
	_screens = CanvasLayer.new()
	_screens.process_mode = Node.PROCESS_MODE_PAUSABLE  # cameras stop turning while paused
	add_child(_screens)
	var split := HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 6)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screens.add_child(split)
	var order := ["Lira", "Kaya"] if Settings.swapped else ["Kaya", "Lira"]   # player 1 on the left
	for player_name in order:
		var screen := _make_screen(room.get_node(player_name))
		screen.set_meta("who", player_name)
		split.add_child(screen)
		_show_screen(screen)


## Phone: only the character being played has a screen and a HUD.
func _on_screen(player_name: String) -> bool:
	return touch == null or Settings.device_for(player_name) == touch.device


## The other character's view is not drawn, and gives its memory back (hidden, it would keep its full size).
func _show_screen(screen: SubViewportContainer) -> void:
	var on := _on_screen(screen.get_meta("who"))
	screen.visible = on
	screen.stretch = on
	if not on:
		(screen.get_child(0) as SubViewport).size = Vector2i(2, 2)


## The character not played here waits, or is the other phone's.
func _set_role(who: String) -> void:
	var p: Node = room.get_node(who)
	if not p.has_node("OwnGlow"):
		p.add_child(_glow_for(who))
	var other := not _on_screen(who)
	p.remote = other and net != null and net.linked
	p.waiting = other and not p.remote


## A dark character gets lost in a dark room, most of all on a small screen in daylight: each carries a soft light of their colour
## (Lira also a pool of it on the floor under her, she is half a metre tall).
func _glow_for(who: String) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = "OwnGlow"
	var kaya := who == "Kaya"
	light.light_color = Color(1.0, 0.86, 0.62) if kaya else Color(0.55, 0.92, 1.0)
	light.light_energy = 0.9 if kaya else 1.2
	light.omni_range = 5.5 if kaya else 3.0
	light.omni_attenuation = 1.4
	light.light_specular = 0.2
	light.position = Vector3(0, 3.6, 1.6) if kaya else Vector3(0, 0.9, 0.5)
	return light


## touch.gd swapped characters.
func show_focus() -> void:
	if not room:
		return
	for screen in _screens.get_child(0).get_children():
		var who: String = screen.get_meta("who")
		_show_screen(screen)
		_set_role(who)
	_make_equip_huds()


func _clear_screens() -> void:
	if _screens:
		_screens.queue_free()
		_screens = null
	if _huds:
		_huds.queue_free()
		_huds = null


## The weapon / spell slot of each player, on the right of that player's half (stacked in shared mode).
func _make_equip_huds() -> void:
	if _huds:
		_huds.queue_free()
	_huds = CanvasLayer.new()
	_huds.layer = 2
	add_child(_huds)
	var order := ["Lira", "Kaya"] if Settings.swapped else ["Kaya", "Lira"]   # player 1 first (left)
	for i in order.size():
		if not _on_screen(order[i]):
			continue
		if touch:   # the thumbs need the corners: no weapon slot, and the hearts and prompts go under the parchment
			for script in [preload("res://ui/health_hearts.gd"), preload("res://ui/boss_prompts.gd")]:
				var part: Control = script.new()
				part.player = room.get_node(order[i])
				part.scale = Vector2.ONE * 1.45
				_huds.add_child(part)   # (_keep_clear puts them in place)
			continue
		var hud := EQUIP_HUD.new()
		hud.player = room.get_node(order[i])
		_huds.add_child(hud)
		var right := (0.5 if i == 0 else 1.0) if Settings.split_screen else 1.0
		hud.anchor_left = right
		hud.anchor_right = right
		var high := 0.66 if (Settings.split_screen or i == 1) else 0.52   # above the cards at the bottom
		hud.anchor_top = high
		hud.anchor_bottom = high
		hud.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		hud.grow_vertical = Control.GROW_DIRECTION_BEGIN
		hud.offset_right = -18
		# the boss fight's hearts (ui/health_hearts.gd): bottom left of the same half, hidden elsewhere
		var hearts := preload("res://ui/health_hearts.gd").new()
		hearts.player = hud.player
		_huds.add_child(hearts)
		var left := (0.0 if i == 0 else 0.5) if Settings.split_screen else 0.0
		hearts.anchor_left = left
		hearts.anchor_right = left
		var bottom := 0.8 if (Settings.split_screen or i == 0) else 0.74   # above the cards at the bottom
		hearts.anchor_top = bottom
		hearts.anchor_bottom = bottom
		hearts.grow_vertical = Control.GROW_DIRECTION_BEGIN
		hearts.offset_left = 24
		# the boss fight's button prompts (ui/boss_prompts.gd): left of the same half, just above the hearts
		var prompts := preload("res://ui/boss_prompts.gd").new()
		prompts.player = hud.player
		_huds.add_child(prompts)
		var own_half: bool = Settings.split_screen or i == 0
		prompts.anchor_left = left if own_half else 1.0
		prompts.anchor_right = prompts.anchor_left
		prompts.anchor_top = bottom - 0.06 if own_half else 0.8
		prompts.anchor_bottom = prompts.anchor_top
		prompts.grow_vertical = Control.GROW_DIRECTION_BEGIN
		if own_half:
			prompts.offset_left = 24
		else:   # one shared screen: player 2's prompts go to the bottom right, clear of player 1's
			prompts.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			prompts.offset_right = -24


func _on_boss_hp(hp: int, max_hp: int) -> void:
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp
	_boss_bar.visible = hp > 0


func _make_screen(player: CharacterBody3D) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := SubViewport.new()
	box.add_child(view)
	var rig := preload("res://scripts/camera_rig.gd").new()
	rig.name = player.name + "Camera"
	rig.target = player
	view.add_child(rig)
	return box


func _make_card() -> void:
	var top := CanvasLayer.new()
	top.layer = 2
	add_child(top)
	_boss_bar = preload("res://ui/boss_heart.gd").new()   # the Wraith King's crystal heart (it reads the fight)
	_boss_bar.anchor_left = 0.5
	_boss_bar.anchor_right = 0.5
	_boss_bar.offset_left = -280
	_boss_bar.offset_right = 280
	_boss_bar.offset_top = 6
	_boss_bar.offset_bottom = 176
	_boss_bar.visible = false
	top.add_child(_boss_bar)
	_card = Label.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_card.offset_bottom = -50
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.custom_minimum_size.x = 1400
	_card.add_theme_font_size_override("font_size", 30)
	_card.add_theme_color_override("font_outline_color", Color.BLACK)
	_card.add_theme_constant_override("outline_size", 10)
	_card.visible = false
	top.add_child(_card)
	_note = Label.new()
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_color_override("font_color", Color(0.97, 0.93, 0.85))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.045, 0.035, 0.75)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(8)
	_note.add_theme_stylebox_override("normal", box)
	_note.visible = false
	top.add_child(_note)
	get_viewport().size_changed.connect(_update_note)


# ---------------------------------------------------------------- the parchment, page card and last-page note
func _make_parchment() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	parchment = preload("res://ui/parchment.gd").new()
	parchment.visible = false
	layer.add_child(parchment)


## A found page is shown big on a paper-coloured card; other messages stay plain white text.
func _style_card(paper: bool) -> void:
	_paper = paper
	if paper:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.93, 0.86, 0.68, 0.96)
		sb.border_color = Color(0.45, 0.3, 0.14)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(18)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 10
		_card.add_theme_stylebox_override("normal", sb)
		_card.add_theme_font_size_override("font_size", 21)
		_card.add_theme_color_override("font_color", Color(0.14, 0.09, 0.05))
		_card.add_theme_constant_override("outline_size", 0)
		_card.custom_minimum_size.x = 880   # narrow and low: clear of the weapon slots and the middle of the views
		if touch:
			_card.add_theme_font_size_override("font_size", 30)
	else:
		_card.remove_theme_stylebox_override("normal")
		if touch:
			var dark := StyleBoxFlat.new()
			dark.bg_color = Color(0.05, 0.035, 0.09, 0.82)
			dark.border_color = Color(0.91, 0.69, 0.29, 0.55)
			dark.set_border_width_all(2)
			dark.set_corner_radius_all(16)
			dark.set_content_margin_all(16)
			_card.add_theme_stylebox_override("normal", dark)
		_card.add_theme_font_size_override("font_size", 30)
		_card.remove_theme_color_override("font_color")
		_card.add_theme_constant_override("outline_size", 10)
		_card.custom_minimum_size.x = 780 if touch else 1400   # a phone: between the thumbs


## Nothing covers anything: the weapon slots step aside while a page card is read, and the boss heart
## fades while a parchment piece flies in over the top middle.
func _keep_clear() -> void:
	if _huds:
		var reading := _card.visible and _paper
		for c in _huds.get_children():
			if c.get_script() == EQUIP_HUD:
				c.visible = not reading
		if touch:
			for i in _huds.get_child_count():   # the hearts, then the prompts
				_huds.get_child(i).position = parchment.note_rect().position + Vector2(0, 68 * i)
	_card.modulate.a = 0.0 if parchment._dim.color.a > 0.05 else 1.0   # the big parchment's own text is below it
	if _boss_bar.visible:
		_boss_bar.modulate.a = move_toward(_boss_bar.modulate.a, 0.12 if parchment._busy else 1.0, 0.08)


## The last page's text stays small under the parchment (top left) so it can be read again.
## The last page under the small parchment: its title and the start of its text, for NOTE_TIME seconds
## (the whole text was on the big card; a long note covered the left of the screen).
func _set_note(full: String) -> void:
	var lines := full.split("\n", false)
	var title: String = lines[0] if lines.size() > 0 else ""
	var rest := " ".join(lines.slice(1)).strip_edges()
	if rest.length() > NOTE_CHARS:
		rest = rest.substr(0, NOTE_CHARS).rstrip(" ,;:") + "…"
	_note_text = title + ("\n" + rest if rest != "" else "")
	_note_left = NOTE_TIME
	_update_note()


func _update_note() -> void:
	if not _note:
		return
	_note.visible = _note_text != "" and parchment != null and parchment.visible and not touch   # too small on a phone
	if not _note.visible:
		return
	var r: Rect2 = parchment.note_rect()
	var s := clampf(get_viewport().get_visible_rect().size.y / 1080.0, 0.55, 1.8)
	_note.add_theme_font_size_override("font_size", int(17 * s))
	_note.custom_minimum_size = Vector2(r.size.x, 0.0)
	_note.size = Vector2(r.size.x, 0.0)      # the width first, so the wrapped height is right
	_note.text = _note_text
	_note.position = r.position
	_note.size = Vector2(r.size.x, 0.0)
