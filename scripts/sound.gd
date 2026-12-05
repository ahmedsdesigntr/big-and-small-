extends Node
## Autoload "Sound": every sound effect and the music. Files: audio/sfx/*.ogg, audio/music/*.
##   Sound.play("lever_pull")          one-shot; names with _a/_b/_c variations pick one at random
##   Sound.loop_on("glide", "glide_loop") / Sound.loop_off("glide")   held sounds (glide, spirit…)
##   Sound.music("villa")              crossfades to another track (see MUSIC)
## Effects play on the "SFX" bus, music on "Music"; both feed Master (Settings: volume, mute).
## World sounds (doors, levers, crates...) use play_at(): quieter with distance from the nearer player.

const SFX_DIR := "res://audio/sfx/"
const VARIATIONS := {
	"step_kaya": ["a", "b", "c"], "step_lira": ["a", "b", "c"], "land_crate": ["a", "b", "c"],
	"jump_kaya": ["a", "b"], "jump_lira": ["a", "b"], "wing_flap": ["a", "b"], "lift": ["a", "b"],
	"throw": ["a", "b"], "giant_stomp": ["a", "b", "c"], "floor_creak": ["a", "b"],
	"surf_stone": ["a", "b", "c"], "surf_marble": ["a", "b", "c"], "surf_grass": ["a", "b", "c"],
}
## Which track plays where. The team can swap files here.
const MUSIC := {
	"menu": "res://audio/music/gentle_mysterious.mp3",
	"villa": "res://audio/music/music_villa.ogg",
	"tension": "res://audio/music/music_tension.ogg",
	"boss": "res://audio/music/music_boss.ogg",
	"ending": "res://audio/music/music_ending.ogg",
}
const MUSIC_FADE := 1.2
const PITCH_JITTER := 0.08     ## random pitch +- for every effect, so repeats sound less alike
const NEAR := 6.0                ## metres: closer than this a world sound plays at full volume
const FAR := 40.0                ## metres: this far it is FALLOFF_DB quieter
const FALLOFF_DB := 28.0
const VOICES := 16             ## effects that can sound at the same time

var played: Array[String] = []   ## names played so far (tests read it)
var surface := ""                ## the room's floor ("stone", "grass", "marble"; "" = wood): footsteps add "surf_" + it
var current_music := ""
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _loops := {}                 ## key -> AudioStreamPlayer
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # menu sounds still play while the game is paused
	_bus("Music")
	_bus("SFX")
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_voices.append(p)
	_music_a = _music_player()
	_music_b = _music_player()


func play(name: String, volume_db := 0.0) -> void:
	var stream := _stream(name)
	if stream == null:
		return
	played.append(name)
	var p := _voices[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-PITCH_JITTER, PITCH_JITTER)
	p.play()


## A sound from a place in the world (a door, a lever, a crate landing): quieter the farther it is from
## the nearer of the two players. Godot's own 3D audio hears from one listener only, and split screen has
## two cameras, so the distance is worked out here: full volume within NEAR, down by FALLOFF_DB at FAR.
func play_at(name: String, at: Vector3, volume_db := 0.0) -> void:
	play(name, volume_db + falloff(at))


func falloff(at: Vector3) -> float:
	var nearest := INF
	for p in get_tree().get_nodes_in_group("player"):
		if p.is_inside_tree():
			nearest = minf(nearest, (p as Node3D).global_position.distance_to(at))
	if nearest == INF:
		return 0.0
	return -clampf((nearest - NEAR) / (FAR - NEAR), 0.0, 1.0) * FALLOFF_DB


func loop_on(key: String, name: String, volume_db := 0.0) -> void:
	if _loops.has(key):
		return
	var stream := _stream(name)
	if stream == null:
		return
	played.append(name)
	stream = stream.duplicate()
	if stream is AudioStreamWAV:   # made by tools/make_sfx.gd
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2   # 16-bit mono: bytes / 2 = frames
	else:
		stream.loop = true
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	p.play()
	_loops[key] = p


func loop_off(key: String) -> void:
	if _loops.has(key):
		_loops[key].queue_free()
		_loops.erase(key)


## Change a held sound's volume while it plays (a fire getting louder as you walk up to it).
func loop_volume(key: String, volume_db: float) -> void:
	if _loops.has(key):
		_loops[key].volume_db = volume_db


func loops_off() -> void:
	for key in _loops.keys():
		loop_off(key)


## Crossfade to a track from MUSIC ("" = silence).
func music(track: String) -> void:
	if track == current_music:
		return
	current_music = track
	var old := _music_a if _music_a.playing else _music_b
	var new := _music_b if old == _music_a else _music_a
	if old.playing:
		var out := create_tween()
		out.tween_property(old, "volume_db", -40.0, MUSIC_FADE)
		out.tween_callback(old.stop)
	if track == "":
		return
	var stream: AudioStream = load(MUSIC[track]).duplicate()
	stream.loop = track != "ending"
	new.stream = stream
	new.volume_db = -40.0
	new.play()
	create_tween().tween_property(new, "volume_db", 0.0, MUSIC_FADE)


func set_music_volume(v: float) -> void:
	var bus := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(v, 0.0001)))


func _stream(name: String) -> AudioStream:
	var file := name
	if VARIATIONS.has(name):
		file = "%s_%s" % [name, VARIATIONS[name].pick_random()]
	if not _cache.has(file):
		var path := SFX_DIR + file + ".ogg"
		if not ResourceLoader.exists(path) and ResourceLoader.exists(SFX_DIR + file + ".wav"):
			path = SFX_DIR + file + ".wav"   # made by tools/make_sfx.gd
		_cache[file] = load(path) if ResourceLoader.exists(path) else null
		if _cache[file] == null:
			push_warning("Sound: no file " + path)
	return _cache[file]


func _bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, bus_name)
	AudioServer.set_bus_send(i, "Master")


func _music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	add_child(p)
	return p
