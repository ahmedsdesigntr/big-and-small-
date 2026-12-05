extends SceneTree
## Headless check of the story page cinematics (scenes/story/page_cinematic.gd):
##   taking page 1-4 pauses the game and plays its cinematic, which ends by itself and gives the parchment piece;
##   Esc skips a page; page 4 ends with the choice: "fight" goes from the greenhouse straight to the ballroom,
##   "weapons" goes on to the iron gallery; the choice screen works with the keys.
##   <godot console exe> --headless --path . --script res://tests/test_story.gd

var _failed := 0
var main


func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	settings.swapped = false
	settings.split_screen = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	main.start_game(0)
	await _frames(20)

	# Page 1 plays to the end by itself.
	await _take_page()
	_check("page 1: the cinematic starts", main.cinematic != null and main.cinematic.number == 1)
	_check("the game is paused under it", paused)
	_check("the parchment piece waits for the end", main.parchment.found.is_empty())
	var waited := await _until_reaction(40.0)
	_check("after the page: the room scene, Kaya and Lira react", main.cinematic != null and main.cinematic.get_script().resource_path.ends_with("page_reaction.gd"))
	_check("the game runs under it, the players are frozen", not paused and not main.room.get_node("Kaya").is_physics_processing())
	_check("the page is in Kaya's hand", main.room.get_node("Kaya").find_child("HeldPage", true, false) != null)
	waited += await _until_done(20.0)
	_check("page 1 and its room scene end by themselves (%.1f s)" % waited, main.cinematic == null and waited < 45.0)
	_check("the players move again", main.room.get_node("Kaya").is_physics_processing() and main.room.get_node("Lira").is_physics_processing())
	_check("the page left his hand", main.room.get_node("Kaya").find_child("HeldPage", true, false) == null)
	_check("the game runs again", not paused)
	await _frames(5)
	_check("then the parchment piece comes", main.parchment.found.size() == 1 or main.parchment._busy)
	_check("the page text stays under the parchment", "Sayfa 1/4" in main._note_text)
	_check("the exit can open now", main.room.get_node("Page").is_taken)

	# Pages 2 and 3 can be skipped with Esc.
	for i in [1, 2]:
		main.load_room(i)
		await _frames(20)
		await _take_page()
		_check("page %d: the cinematic starts" % (i + 1), main.cinematic != null and main.cinematic.number == i + 1)
		await _frames(30)
		await _key(KEY_ESCAPE)
		await _frames(3)
		if i in [1, 2]:   # pages 2 and 3: Kaya and Lira's lines play while the game goes on
			var banter: Array = main.room.find_children("*", "Node", false, false).filter(func(c): return c.get_script() == main.PAGE_BANTER)
			_check("page %d: their lines play in the game, no cutscene" % (i + 1), banter.size() == 1 and main.cinematic == null and not paused)
		_check("page %d: Esc skips it" % (i + 1), main.cinematic == null and not paused)

	# Page 4: the cinematic, then two doors rise in the garden. The red one goes to the ballroom.
	main.load_room(3)
	await _frames(20)
	await _take_page()
	var cine = main.cinematic
	_check("page 4: the cinematic starts", cine != null and cine.number == 4)
	await _frames(60)
	_check("page 4: its video plays", cine._video != null and cine._video.is_playing())
	await _key(KEY_ESCAPE)
	await _frames(5)
	_check("page 4: Esc skips it, then the doors rise", main.cinematic != null and main.cinematic.get_script() == main.STORY_DOORS)
	await _until_done(8.0)
	var doors = main.room.get_node_or_null("StoryDoors")
	_check("the scene ends, the game runs", main.cinematic == null and not paused)
	_check("two doors stand in the garden", doors != null and doors.get_node("Door_fight").position.y == 0.0 and doors.get_node("Door_weapons").position.y == 0.0)
	_check("the red door is an exit too", main.room.get_node_or_null("DemonDoor") != null)
	_check("the card says which door is which", "Kırmızı kapı" in main.card_text())
	main.room.get_node("DemonDoor").completed.emit()
	_check("the red door: fight", main.story_choice == "fight")
	await create_timer(main.NEXT_ROOM_DELAY + 0.5).timeout
	await _frames(5)
	_check("fight: from the greenhouse straight to the ballroom", main.room_index == 6)

	# A page taken again (room restarted) shows its card, no second cinematic.
	main.load_room(0)
	await _frames(20)
	await _take_page()
	_check("a page found again shows its card instead", main.cinematic == null and "Sayfa 1/4" in main.card_text())

	# The other way: the gold door, the legendary weapons first.
	main.start_game(3)
	await _frames(20)
	_check("a new game forgets the choice", main.story_choice == "")
	_check("no doors before page 4", main.room.get_node_or_null("StoryDoors") == null)
	await _take_page()
	while main.cinematic:
		main.cinematic.end()
		await _frames(3)
	main.load_room(3)                          # the greenhouse started again after page 4
	await _frames(20)
	_check("after page 4 the doors are already there", main.room.get_node_or_null("StoryDoors") != null and main.room.get_node_or_null("DemonDoor") != null)
	main.room.get_node("Exit").completed.emit()
	_check("the gold door: weapons", main.story_choice == "weapons")
	await create_timer(main.NEXT_ROOM_DELAY + 0.5).timeout
	await _frames(5)
	_check("weapons: from the greenhouse to the iron gallery", main.room_index == 4)
	_check("the iron gallery's scroll is a secret scroll", main.room.get_node("Page").number == 5)

	# Scroll 5: a short scroll scene, then the scroll turns into the steel gloves in Kaya's hand.
	var kaya = main.room.get_node("Kaya")
	_check("no gloves before the scroll", kaya.ability == "")
	await _take_page()
	_check("scroll 5: its scene starts", main.cinematic != null and main.cinematic.number == 5)
	var short := await _until_reaction(20.0)
	_check("then Kaya holds it in the room", main.cinematic != null and kaya.find_child("HeldPage", true, false) != null)
	short += await _until_done(20.0)
	_check("scroll 5 is short and ends by itself (%.1f s)" % short, main.cinematic == null and short < 14.0)
	_check("the scroll became the steel gloves on his fists", kaya.ability == "punch" and kaya.equipped and kaya.get("_weapon") != null)
	_check("no floating gloves left behind", main.room.get_node_or_null("FloatingGloves") == null)
	_check("the card says what they do", "Çelik Eldivenler" in main.card_text())

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _take_page() -> void:
	var page = main.room.get_node("Page")
	if not page.visible:
		page.show()
	var lira = main.room.get_node("Lira")
	lira.global_position = page.global_position + Vector3(0, 0.2, 0.8)
	await _frames(3)
	page.try_use(lira)
	await _frames(2)


## Waits (real time) until the page cinematic hands over to the room scene; returns how long it took.
func _until_reaction(limit: float) -> float:
	var t := 0.0
	while main.cinematic != null and main.cinematic.get_script().resource_path.ends_with("page_cinematic.gd") and t < limit:
		await create_timer(0.25).timeout
		t += 0.25
	return t


## Waits (real time) until the cinematic is over; returns how long it took.
func _until_done(limit: float) -> float:
	var t := 0.0
	while main.cinematic != null and t < limit:
		await create_timer(0.25).timeout
		t += 0.25
	return t


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
