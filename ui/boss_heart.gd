extends Control
## The Wraith King's heart at the top middle of the screen (main.gd `_boss_bar`, it keeps the old bar's
## `value` / `max_value`): a red crystal heart like the one in his chest. It beats, faster as he weakens.
##   shield phase   a violet shield bubble around it: nothing hurts him yet
##   every hit      a new glowing crack opens on it, it flashes white, shakes, and chips fly off it
##   at 0           it shatters into pieces that fly apart, then it is gone (he kneels)
## Under it: his name and one small diamond per point of health.
## It reads the fight itself (the node in the group "boss"); main.gd sets value / max_value on hits.

const RED := Color(0.86, 0.1, 0.14)
const RED_DARK := Color(0.32, 0.02, 0.06)
const EMBER := Color(1.0, 0.55, 0.2)
const SHIELD := Color(0.72, 0.42, 1.0)
const GOLD := Color("#e8b04a")
const R := 46.0                   ## the heart's half width in pixels

var value := 0.0:
	set(v):
		if v < value and _ready_done:
			_on_hit(int(value - v))
		value = v
var max_value := 10.0

var _ready_done := false
var _cracks := []                 ## one crack per point of health: PackedVector2Array polylines, heart space (-1..1)
var _chips := []                  ## [pos, vel, angle, spin, life] flying in screen space
var _shards := []                 ## the shatter at 0: [poly, offset, vel, angle, spin]
var _shake := 0.0
var _flash := 0.0
var _shattered := false
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(560, 170)
	_make_cracks(24)
	_ready_done = true


func _process(delta: float) -> void:
	_t += delta
	var demon := _demon()
	var showing: bool = demon != null and (demon.phase == demon.Phase.SHIELD or demon.phase == demon.Phase.FURY \
			or (demon.phase == demon.Phase.TOGETHER and not _shards_done()))
	visible = showing
	if demon == null:
		return
	if demon.phase == demon.Phase.SHIELD:
		max_value = demon.FURY_HP
		_set_quiet(demon.FURY_HP)
		_shattered = false
		_shards.clear()
	elif demon.phase == demon.Phase.TOGETHER and not _shattered:
		_shatter()
	_shake = maxf(_shake - delta, 0.0)
	_flash = maxf(_flash - delta * 2.5, 0.0)
	for c in _chips:
		c[1].y += 900.0 * delta
		c[0] += c[1] * delta
		c[2] += c[3] * delta
		c[4] -= delta
	_chips = _chips.filter(func(c): return c[4] > 0.0)
	for s in _shards:
		s[2].y += 700.0 * delta
		s[1] += s[2] * delta
		s[3] += s[4] * delta
	queue_redraw()


func _demon() -> Node:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.has_method("fighting") and b.fighting():
			return b
	return null


## Sets the value without the hit effects (a new phase).
func _set_quiet(v: float) -> void:
	_ready_done = false
	value = v
	_ready_done = true


func _shards_done() -> bool:
	return _shattered and (_shards.is_empty() or _shards[0][1].y > 400.0)


func _on_hit(amount: int) -> void:
	_shake = 0.4
	_flash = 1.0
	var c := _center()
	for i in 6 + amount * 4:
		var a := randf_range(-PI, 0.0)
		_chips.append([c + Vector2(randf_range(-R, R) * 0.6, randf_range(-R, R) * 0.4),
				Vector2(cos(a), sin(a)) * randf_range(140.0, 320.0), randf() * TAU, randf_range(-8.0, 8.0), randf_range(0.6, 1.0)])


func _shatter() -> void:
	_shattered = true
	_shards.clear()
	for i in 9:
		var a0 := TAU * i / 9.0
		var a1 := TAU * (i + 1) / 9.0
		var poly := PackedVector2Array([Vector2.ZERO, Vector2(cos(a0), sin(a0)) * R * 0.9, Vector2(cos(a1), sin(a1)) * R * 0.9])
		var mid := (a0 + a1) * 0.5
		_shards.append([poly, Vector2.ZERO, Vector2(cos(mid), sin(mid)) * randf_range(180.0, 320.0) + Vector2(0, -200),
				0.0, randf_range(-6.0, 6.0)])


func _center() -> Vector2:
	return Vector2(size.x * 0.5, 70.0)


func _draw() -> void:
	var c := _center() + Vector2(sin(_t * 60.0) * 7.0 * _shake / 0.4, 0)
	var demon := _demon()
	var shield: bool = demon != null and demon.phase == demon.Phase.SHIELD
	var hp := value / maxf(max_value, 1.0)
	if _shattered:
		for s in _shards:
			var pts := PackedVector2Array()
			for p: Vector2 in s[0]:
				pts.append(c + s[1] + p.rotated(s[3]))
			draw_colored_polygon(pts, RED)
			draw_polyline(pts + PackedVector2Array([pts[0]]), EMBER, 2.0, true)
	else:
		# the beat: lub-dub, faster as he weakens
		var rate := lerpf(5.5, 2.2, hp)
		var ph := fmod(_t * rate, TAU)
		var beat := 1.0 + 0.07 * maxf(sin(ph * 2.0), 0.0) * (1.0 if ph < PI else 0.0)
		var r := R * beat
		for k in 4:   # glow
			_heart(c, r + 14.0 - k * 3.0, Color(RED, 0.08 + k * 0.04))
		_heart(c, r + 3.0, Color(0, 0, 0, 0.7))
		_heart(c, r, RED_DARK)
		_heart(c + Vector2(0, -r * 0.06), r * 0.86, RED.lerp(Color.WHITE, _flash * 0.8))
		_heart(c + Vector2(-r * 0.3, -r * 0.38), r * 0.22, Color(1, 1, 1, 0.35))   # highlight
		var open := int(round(max_value - value))
		for i in mini(open, _cracks.size()):
			var line: PackedVector2Array = _cracks[i]
			var pts := PackedVector2Array()
			for p in line:
				pts.append(c + p * r)
			draw_polyline(pts, Color(0.12, 0.0, 0.02), 5.0, true)
			draw_polyline(pts, EMBER.lerp(Color(1, 0.9, 0.5), 0.5 + 0.5 * sin(_t * 6.0 + i)), 2.0, true)
		if shield:
			draw_arc(c, R * 1.55, 0.0, TAU, 64, Color(SHIELD, 0.25), 18.0, true)
			draw_arc(c, R * 1.55, 0.0, TAU, 64, Color(SHIELD, 0.85), 3.0, true)
			for k in 6:
				var a := _t * 0.8 + TAU * k / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * R * 1.55, 4.0, Color(1, 0.9, 1, 0.9))
	for ch in _chips:
		var tri := PackedVector2Array()
		for k in 3:
			tri.append(ch[0] + Vector2(cos(ch[2] + k * 2.1), sin(ch[2] + k * 2.1)) * 6.0)
		draw_colored_polygon(tri, Color(RED.lerp(EMBER, 0.4), clampf(ch[4], 0.0, 1.0)))
	# name and one diamond per point of health
	var font := get_theme_default_font()
	var name_y := c.y + R + 38.0
	draw_string_outline(font, Vector2(0, name_y), String(Settings.t("boss_name")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, 6, Color(0, 0, 0, 0.85))
	draw_string(font, Vector2(0, name_y), String(Settings.t("boss_name")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, GOLD)
	var n := int(max_value)
	var gap := 16.0
	var x0 := size.x * 0.5 - (n - 1) * gap * 0.5
	for i in n:
		var p := Vector2(x0 + i * gap, name_y + 16.0)
		var d := PackedVector2Array([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)])
		var full := i < int(value)
		draw_colored_polygon(d, RED if full else Color(0.15, 0.08, 0.1, 0.8))
		draw_polyline(d + PackedVector2Array([d[0]]), GOLD if full else Color(GOLD, 0.35), 1.2, true)


## A heart of half-width r centred on c (the shape of the players' hearts, bigger).
func _heart(c: Vector2, r: float, color: Color) -> void:
	var lobe := r * 0.55
	draw_circle(c + Vector2(-r * 0.45, -r * 0.2), lobe, color)
	draw_circle(c + Vector2(r * 0.45, -r * 0.2), lobe, color)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-r * 0.98, -r * 0.05), c + Vector2(r * 0.98, -r * 0.05), c + Vector2(0, r * 0.95)]), color)


## Crack lines, the same every fight: each starts at the heart's edge and zigzags inward.
func _make_cracks(count: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in count:
		var a := TAU * i / float(count) + rng.randf_range(-0.2, 0.2)
		var p := Vector2(cos(a) * 0.75, sin(a) * 0.55 - 0.1)
		var line := PackedVector2Array([p])
		for k in 3:
			p = p.lerp(Vector2(0, 0.05), 0.3) + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12))
			line.append(p)
		_cracks.append(line)
	# spread them so the first ones are far apart
	var order := []
	for i in count:
		order.append(_cracks[(i * 7) % count])
	_cracks = order
