extends RefCounted
## The saved game: which room the players reached, the pages found, page 4's choice and the order of the
## parchment pieces. main.gd saves on every room start; the main menu's Continue loads it; the ending clears it.
## Tests (Settings.persist off) never write it.

static var path := "user://progress.cfg"   ## tests point this elsewhere


static func save(main: Node) -> void:
	if not _persist():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("game", "room", main.room_index)
	cfg.set_value("game", "pages", Array(main.pages))
	cfg.set_value("game", "choice", main.story_choice)
	cfg.set_value("game", "pieces", Array(main.piece_order))
	cfg.save(path)


static func has_save() -> bool:
	if not _persist():
		return false
	var cfg := ConfigFile.new()
	return cfg.load(path) == OK and int(cfg.get_value("game", "room", 0)) > 0


static func clear() -> void:
	if _persist() and FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## Loads the save into main (pages, choice, pieces) and returns the room to start in, or -1.
static func load_into(main: Node) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return -1
	main.pages.clear()
	for p in cfg.get_value("game", "pages", []):
		main.pages.append(int(p))
	main.story_choice = str(cfg.get_value("game", "choice", ""))
	var pieces: Array = cfg.get_value("game", "pieces", [])
	if pieces.size() == main.piece_order.size():
		for i in pieces.size():
			main.piece_order[i] = int(pieces[i])
	return int(cfg.get_value("game", "room", 0))


## Settings.persist, looked up at run time (a script loaded before the autoloads can't name Settings).
static func _persist() -> bool:
	var settings := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return settings == null or settings.persist
