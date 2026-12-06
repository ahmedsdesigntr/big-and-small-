extends Node
## A finished video clip, full screen on black with its own sound, over the game (which is paused under it).
## Used for scroll 6 (scroll6.ogv), the boss room's entrance (boss_entrance.ogv) and the ending (ending.ogv).
## Clips are Ogg Theora: ffmpeg -i in.mp4 -c:v libtheora -q:v 9 -c:a libvorbis -q:a 6 out.ogv
## Emits finished when it ends or is skipped (Cross / Options / Enter / Space / Esc), then frees itself.

signal finished

var path := ""
var _video: VideoStreamPlayer
var _done := false
var _age := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(black)
	_video = VideoStreamPlayer.new()
	_video.stream = load(path)
	_video.expand = true
	_video.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.bus = &"SFX" if AudioServer.get_bus_index("SFX") != -1 else &"Master"
	layer.add_child(_video)
	_video.finished.connect(end)
	_video.play()


func _process(delta: float) -> void:
	_age += delta
	if not _done and _age > 1.0 and _video and not _video.is_playing():
		end()   # headless / a stream that cannot play: never get stuck


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_ESCAPE])
	if skip:
		get_viewport().set_input_as_handled()
		end()


func end(_which := "") -> void:
	if _done:
		return
	_done = true
	if _video:
		_video.stop()
	finished.emit()
	queue_free()
