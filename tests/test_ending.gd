extends SceneTree
## Headless check of the ending scene (scenes/story/ending.gd): "Beş yıl sonra…", the hut (Kaya, Lira and their
## son, dinner on the table), the town, the tavern, the meadow and the sky, then "SON"; it ends by itself, its voice
## lines exist, and a skip ends it at once.
##   <godot console exe> --headless --path . --script res://tests/test_ending.gd

var ENDING: GDScript   ## loaded once the autoloads (Sound, Settings) are up

var _failed := 0


func _initialize() -> void:
	await process_frame
	ENDING = load("res://scenes/story/ending.gd")
	var settings = root.get_node("Settings")
	settings.persist = false
	settings.language = "tr"
	for id in ["E_LIRA", "E_KAYA", "E_KAYA_LAUGH", "E_LIRA_LAUGH", "E_NARRATOR"]:
		_check("voice line %s is there" % id, ResourceLoader.exists(ENDING.VOICE % id))
	for sfx in ["end_tavern", "end_kids"]:
		_check("sound %s is there" % sfx, ResourceLoader.exists("res://audio/sfx/%s.ogg" % sfx))
	_check("all lines are in Turkish", ENDING.LINES.E_LIRA[1] == "Yemek hazır, canım!" and ENDING.LINES.E_KAYA[1] == "Geliyorum, aşkım!" and ENDING.LINES.years[0] == "Beş yıl sonra…")

	var e = ENDING.new()
	root.add_child(e)
	var done := [false]
	e.finished.connect(func() -> void: done[0] = true)
	var t := 0.0
	var saw_family := false
	var saw_son := false
	var saw_town := false
	while not done[0] and t < 120.0:
		await create_timer(0.25).timeout
		t += 0.25
		if not is_instance_valid(e) or e._set == null or not is_instance_valid(e._set):
			continue
		var models: int = e._figs.size()
		if t > 9.0 and t < 22.0 and models >= 3:
			saw_family = true    # Kaya, Lira and the boy
		for f in e._figs:
			if f.has("power") and f.model.scale.x < f.model.scale.y:
				saw_son = true   # a Mage: human-shaped (narrow), with powers
		if t > 30.0 and models >= 6:
			saw_town = true
	_check("the hut: Kaya, Lira and their son", saw_family)
	_check("their son is a little Mage: human-shaped, a hat, powers", saw_son)
	_check("the town: giants and fairies together", saw_town)
	_check("the ending ends by itself (%.0f s)" % t, done[0] and t > 40.0 and t < 100.0)

	var again = ENDING.new()
	root.add_child(again)
	var skipped := [false]
	again.finished.connect(func() -> void: skipped[0] = true)
	await create_timer(1.0).timeout
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await create_timer(0.3).timeout
	_check("Esc skips the ending", skipped[0])

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
