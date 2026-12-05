extends Control
## Lira's spirit-walk time as her wing: a fan of glowing feathers, one per second, at the top of her
## half of the screen. Opens when the spirit leaves her body; every second one feather dims out and
## falls, swaying; it closes when time is up or the spirit returns.
## The last 1.2 s the feathers turn orange and blink. nox_spirit.gd drives it: run(fraction_left, seconds_left).

const WIDTH := 260.0
const HEIGHT := 160.0
const PIVOT := Vector2(130, 112)       ## where the feathers meet (Lira's little head)
const SPREAD := 0.45                   ## radians between feathers
const CYAN := Color(0.55, 0.92, 1.0)
const ORANGE := Color(1.0, 0.5, 0.25)
const SKIN := Color(1.0, 0.85, 0.75)
const OPEN_TIME := 0.15
const CLOSE_TIME := 0.25
const URGENT_SHARE := 0.24             ## the last 24 % of the time (1.2 s of 5 s)

var _left := 1.0                       ## share of the time still left, 1 -> 0
var _seconds := 0.0
var _total := 5.0                      ## whole spirit time, worked out from the two numbers run() gets
var _open := false
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HEIGHT)
	size = custom_minimum_size
	pivot_offset = PIVOT
	modulate.a = 0.0
	visible = false


## Called every frame while the spirit is out: share of time left (1 -> 0) and seconds left.
func run(fraction_left: float, seconds_left: float) -> void:
	_left = clampf(fraction_left, 0.0, 1.0)
	_seconds = maxf(seconds_left, 0.0)
	if _left > 0.05:
		_total = _seconds / _left
	if not _open:
		_open = true
		visible = true
		_animate(1.0, Vector2.ONE, OPEN_TIME, false)
		scale = Vector2(0.4, 0.4)
	queue_redraw()


## The spirit is back (or time ran out): fade the wing away.
func stop() -> void:
	if not _open:
		return
	_open = false
	_animate(0.0, Vector2(0.7, 0.7), CLOSE_TIME, true)


func is_open() -> bool:
	return _open


func feather_count() -> int:
	return maxi(1, roundi(_total))


## Feathers still on the wing (the one now dimming counts).
func feathers_left() -> int:
	return ceili(_seconds - 0.001)


func _animate(alpha: float, to_scale: Vector2, time: float, hide_after: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", alpha, time)
	_tween.tween_property(self, "scale", to_scale, time)
	if hide_after:
		_tween.chain().tween_callback(func() -> void: visible = false)


func _draw() -> void:
	var n := feather_count()
	var left := feathers_left()
	var urgency := clampf(1.0 - _left / URGENT_SHARE, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.025)
	var color := CYAN.lerp(ORANGE, urgency)
	if urgency > 0.0:
		color = color.lerp(Color.WHITE, 0.35 * blink)
	var first := -SPREAD * (n - 1) / 2.0
	for i in n:
		var angle := first + i * SPREAD
		if i < left:
			var part := clampf(_seconds - i, 0.0, 1.0)   # the last feather dims through its second
			_feather(PIVOT, angle, Color(color, 0.35 + 0.65 * part), part)
		else:
			_feather(PIVOT, angle, Color(1, 1, 1, 0.1), 0.0)   # gone: a faint outline of where it was
	# the feather that just came off falls and sways during the next second
	if left < n:
		var p := 1.0 - (_seconds - floorf(_seconds)) if _seconds > 0.0 else 1.0
		var angle := first + left * SPREAD
		var at := PIVOT + Vector2.UP.rotated(angle) * 44.0 + Vector2(sin(p * 9.0) * 14.0, p * 46.0)
		_feather_shape(at, angle + p * 2.0, Vector2(7, 22), Color(1, 1, 1, 1.0 - p))
	# Lira's little head where the feathers meet
	draw_circle(PIVOT, 10.0, SKIN)
	draw_circle(PIVOT + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.6))
	var font := get_theme_default_font()
	draw_string(font, Vector2(PIVOT.x - 30, HEIGHT - 6), "%.1f" % _seconds, HORIZONTAL_ALIGNMENT_CENTER, 60, 18, color)


## One feather fanned out from the head: a soft glow behind, the vane, and a white quill.
func _feather(root: Vector2, angle: float, color: Color, glow: float) -> void:
	var dir := Vector2.UP.rotated(angle)
	var center := root + dir * 46.0
	if glow > 0.0:
		_feather_shape(center, angle, Vector2(17, 46), Color(color, 0.25 * glow))
	_feather_shape(center, angle, Vector2(11, 38), color)
	draw_line(root + dir * 12.0, root + dir * 82.0, Color(1, 1, 1, 0.7 * color.a), 2.0, true)


func _feather_shape(center: Vector2, angle: float, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for k in 24:
		var t := TAU * k / 24.0
		points.append(center + Vector2(cos(t) * radii.x, sin(t) * radii.y).rotated(angle))
	draw_colored_polygon(points, color)
