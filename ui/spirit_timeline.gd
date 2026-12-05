extends Control
## Lira's spirit-walk time as a race to a finish line, at the top of her half of the screen.
## Opens when the spirit leaves her body, a glowing marker runs from the start toward the chequered
## finish line as the seconds pass, and it closes when time is up or the spirit returns.
## The last 1.2 s the trail turns orange and blinks. nox_spirit.gd drives it: run(fraction_left, seconds_left).

const WIDTH := 460.0
const HEIGHT := 50.0
const TRACK_Y := 30.0
const CYAN := Color(0.55, 0.92, 1.0)
const ORANGE := Color(1.0, 0.5, 0.25)
const OPEN_TIME := 0.15
const CLOSE_TIME := 0.25
const URGENT_SHARE := 0.24        ## the last 24 % of the time (1.2 s of 5 s)

var _left := 1.0                  ## share of the time still left, 1 -> 0
var _seconds := 0.0
var _open := false
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size
	pivot_offset = size / 2.0
	modulate.a = 0.0
	visible = false


## Called every frame while the spirit is out: share of time left (1 -> 0) and seconds left.
func run(fraction_left: float, seconds_left: float) -> void:
	_left = clampf(fraction_left, 0.0, 1.0)
	_seconds = seconds_left
	if not _open:
		_open = true
		visible = true
		_animate(1.0, Vector2.ONE, OPEN_TIME, false)
		scale = Vector2(0.6, 0.3)
	queue_redraw()


## The spirit is back (or time ran out): fade the line away.
func stop() -> void:
	if not _open:
		return
	_open = false
	_animate(0.0, Vector2(1.0, 0.6), CLOSE_TIME, true)


func is_open() -> bool:
	return _open


func _animate(alpha: float, to_scale: Vector2, time: float, hide_after: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", alpha, time)
	_tween.tween_property(self, "scale", to_scale, time)
	if hide_after:
		_tween.chain().tween_callback(func() -> void: visible = false)


func _draw() -> void:
	var font := get_theme_default_font()
	var start := 18.0
	var finish := WIDTH - 34.0
	var done := 1.0 - _left
	var x := lerpf(start, finish, done)
	var urgency := clampf(1.0 - _left / URGENT_SHARE, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.025)
	var color := CYAN.lerp(ORANGE, urgency)
	if urgency > 0.0:
		color = color.lerp(Color.WHITE, 0.35 * blink)
	# track
	draw_line(Vector2(start, TRACK_Y), Vector2(finish, TRACK_Y), Color(0, 0, 0, 0.55), 12.0, true)
	draw_line(Vector2(start, TRACK_Y), Vector2(finish, TRACK_Y), Color(1, 1, 1, 0.16), 6.0, true)
	# distance markers every second
	for i in range(1, 5):
		var mx := lerpf(start, finish, i / 5.0)
		draw_line(Vector2(mx, TRACK_Y - 6), Vector2(mx, TRACK_Y + 6), Color(1, 1, 1, 0.25), 2.0)
	# the trail already run
	draw_line(Vector2(start, TRACK_Y), Vector2(x, TRACK_Y), color, 6.0, true)
	# finish line: a chequered flag post
	var cell := 5.0
	for row in 6:
		for col in 2:
			var dark := (row + col) % 2 == 0
			draw_rect(Rect2(finish + 4 + col * cell, TRACK_Y - 15 + row * cell, cell, cell), Color(0.1, 0.1, 0.12) if dark else Color(0.95, 0.95, 0.95))
	draw_line(Vector2(finish + 4, TRACK_Y - 15), Vector2(finish + 4, TRACK_Y + 15), Color(0.95, 0.95, 0.95), 2.0)
	# the runner: a glowing spirit dot
	draw_circle(Vector2(x, TRACK_Y), 13.0, Color(color, 0.25))
	draw_circle(Vector2(x, TRACK_Y), 8.0, color)
	draw_circle(Vector2(x - 2, TRACK_Y - 2), 3.0, Color(1, 1, 1, 0.9))
	# labels: SPIRIT at the start, seconds left above the runner
	draw_string(font, Vector2(start - 4, 12), String(Settings.t("spirit_time")), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 0.95, 1.0))
	draw_string(font, Vector2(x - 20, 14), "%.1f" % _seconds, HORIZONTAL_ALIGNMENT_CENTER, 40, 16, color)
