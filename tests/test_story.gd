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

	# Page 4: the choice. Esc skips the reading to the choice, the keys pick, Enter confirms.
	main.load_room(3)
	await _frames(20)
	await _take_page()
	var cine = main.cinematic
	_check("page 4: the cinematic starts", cine != null and cine.number == 4)
	await _frames(60)
	await _key(KEY_ESCAPE)
	await _frames(60)
	_check("page 4: Esc skips to the choice", is_instance_valid(cine) and cine._choosing)
	await _key(KEY_RIGHT)
	_check("right picks the legendary weapons", cine._pick == 1)
	await _key(KEY_LEFT)
	_check("left picks the fight", cine._pick == 0)
	await _key(KEY_ENTER)
	await _until_done(10.0)
	_check("Enter confirms: fight", main.story_choice == "fight" and main.cinematic == null)
	_check("the card says where to go", "Balo" in main.card_text())
	main._on_room_done()
	await create_timer(main.NEXT_ROOM_DELAY + 0.5).timeout
	await _frames(5)
	_check("fight: from the greenhouse straight to the ballroom", main.room_index == 6)

	# A page taken again (room restarted) shows its card, no second cinematic.
	main.load_room(0)
	await _frames(20)
	await _take_page()
	_check("a page found again shows its card instead", main.cinematic == null and "Sayfa 1/4" in main.card_text())

	# The other way: the legendary weapons first.
	main.start_game(3)
	await _frames(20)
	_check("a new game forgets the choice", main.story_choice == "")
	await _take_page()
	while main.cinematic:
		main.cinematic.end("weapons")
		await _frames(3)
	_check("weapons is kept", main.story_choice == "weapons")
	main._on_room_done()
	await create_timer(main.NEXT_ROOM_DELAY + 0.5).timeout
	await _frames(5)
	_check("weapons: from the greenhouse to the iron gallery", main.room_index == 4)
	_check("the iron gallery's scroll is a secret scroll", main.room.get_node("Page").number == 5)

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
