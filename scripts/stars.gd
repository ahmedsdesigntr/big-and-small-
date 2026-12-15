extends RefCounted
## What the players have earned for good, whatever game they start: the best stars of every room and the hidden
## keepsakes they found. One star for finishing a room, one for doing it without a fall, one for doing it in
## PAR seconds. Kept in its own file: the saved game (progress.gd) is cleared by the ending, this is not.

const PAR := {0: 180, 1: 240, 2: 240, 3: 240, 4: 240, 5: 240, 6: 420, 7: 240, 8: 240}   ## room -> seconds

static var path := "user://stars.cfg"   ## tests point this elsewhere
static var _rooms := {}                  ## room -> best stars
static var _relics := {}                 ## room -> true
static var _tug := {"Kaya": 0, "Lira": 0}  ## tug of war wins (scenes/parts/tug.gd)
static var _read := false


static func of(room: int) -> int:
	_load()
	return _rooms.get(room, 0)


static func has_relic(room: int) -> bool:
	_load()
	return _relics.has(room)


static func total() -> int:
	_load()
	return _rooms.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


static func relics() -> int:
	_load()
	return _relics.size()


static func earned(room: int, seconds: float, falls: int) -> int:
	return 1 + int(falls == 0) + int(seconds <= PAR[room])


static func finish(room: int, stars: int) -> void:
	_load()
	_rooms[room] = maxi(stars, _rooms.get(room, 0))
	_save()


static func tug_wins() -> Dictionary:
	_load()
	return _tug


static func tug_won(who: String) -> void:
	_load()
	_tug[who] = int(_tug.get(who, 0)) + 1
	_save()


static func found(room: int) -> void:
	_load()
	_relics[room] = true
	_save()


## Tests: back to nothing earned, read again from `path`.
static func forget() -> void:
	_rooms = {}
	_relics = {}
	_tug = {"Kaya": 0, "Lira": 0}
	_read = false


static func _load() -> void:
	if _read:
		return
	_read = true
	var cfg := ConfigFile.new()
	if _persist() and cfg.load(path) == OK:
		_rooms = cfg.get_value("earned", "stars", {})
		_relics = cfg.get_value("earned", "relics", {})
		_tug = cfg.get_value("earned", "tug", {"Kaya": 0, "Lira": 0})


static func _save() -> void:
	if not _persist():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("earned", "stars", _rooms)
	cfg.set_value("earned", "relics", _relics)
	cfg.set_value("earned", "tug", _tug)
	cfg.save(path)


## Settings.persist, looked up at run time (see progress.gd).
static func _persist() -> bool:
	var settings := (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Settings")
	return settings == null or settings.persist
