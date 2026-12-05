extends SceneTree
## Headless check of the ending (scenes/story/ending.gd): "Beş yıl sonra…", the film with its sound and the
## subtitles, "SON"; it ends by itself, its voice lines exist, and a skip ends it at once.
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

	_check("the film is there", ResourceLoader.exists(ENDING.FILM))
	_check("its sound is there", ResourceLoader.exists(ENDING.SOUND))
	var e = ENDING.new()
	root.add_child(e)
	var done := [false]
	e.finished.connect(func() -> void: done[0] = true)
	var t := 0.0
	var title_shown := false
	var film_played := false
	var lira_sub := false
	var son_shown := false
	var credits_rolled := false
	var names_ok := false
	while not done[0] and t < 130.0:
		await create_timer(0.25).timeout
		t += 0.25
		if not is_instance_valid(e):
			continue
		if t < 2.5 and e._title.text == "Beş yıl sonra…":
			title_shown = true
		if e._film.is_playing():
			film_played = true
		if e._sub.visible and "Yemek hazır" in e._sub.text:
			lira_sub = true
		if e._title.text == "SON":
			son_shown = true
		if e._rolling and e._roll:
			credits_rolled = true
			var texts := []
			for c in e._roll.get_children():
				if c is Label:
					texts.append(c.text)
			names_ok = ["Zeyd Masri", "Murad Alsalom", "Ahmet Watfe", "Muhammet Haj Othman", "Abdulrahman Jabouli"].all(func(n): return n in texts) \
					and "Hikâye ve Animasyonlar" in texts and "Test ve İnceleme" in texts
	_check("first \"Beş yıl sonra…\"", title_shown)
	_check("then the film plays", film_played)
	_check("Lira's line is shown as she calls", lira_sub)
	_check("SON at the end", son_shown)
	_check("then the credits roll", credits_rolled)
	_check("the credits: the five of the team, each under their role", names_ok)
	_check("the ending ends by itself (%.0f s)" % t, done[0] and t > 75.0 and t < 100.0)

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
	_check("Esc in the film skips to the credits", not skipped[0] and is_instance_valid(again) and again._rolling)
	await create_timer(0.5).timeout
	Input.parse_input_event(esc)
	await create_timer(0.3).timeout
	_check("Esc in the credits ends it", skipped[0])

	print("ALL PASSED" if _failed == 0 else "%d FAILED" % _failed)
	quit(1 if _failed else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failed += 1
