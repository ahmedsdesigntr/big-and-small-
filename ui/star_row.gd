extends Control
## Three stars, the earned ones gold, and the room's keepsake as a little cyan gem after them
## (`relic`: 1 found, 0 not yet, -1 = this room has none).

var stars := 0
var relic := -1
var radius := 16.0


static func make(earned: int, gem: int, r: float) -> Control:
	var row: Control = load("res://ui/star_row.gd").new()
	row.stars = earned
	row.relic = gem
	row.radius = r
	row.custom_minimum_size = Vector2(r * 2.4 * (3 if gem < 0 else 4), r * 2.2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _draw() -> void:
	for i in 3:
		var at := Vector2(radius * (1.2 + i * 2.4), size.y * 0.5)
		var points := PackedVector2Array()
		for k in 10:
			points.append(at + Vector2.UP.rotated(k * PI / 5.0) * radius * (1.0 if k % 2 == 0 else 0.45))
		_shape(points, Color("#ffd27a") if i < stars else Color(0, 0, 0, 0))
	if relic >= 0:
		var at := Vector2(radius * 8.6, size.y * 0.5)
		_shape(PackedVector2Array([at + Vector2.UP * radius, at + Vector2.RIGHT * radius * 0.7, at + Vector2.DOWN * radius, at + Vector2.LEFT * radius * 0.7]),
				Color("#7fe6f7") if relic else Color(0, 0, 0, 0))


func _shape(points: PackedVector2Array, fill: Color) -> void:
	if fill.a > 0.0:
		draw_colored_polygon(points, fill)
	points.append(points[0])
	draw_polyline(points, Color(fill.lightened(0.4), 1.0) if fill.a > 0.0 else Color(0.75, 0.7, 0.85, 0.5), 2.0, true)
