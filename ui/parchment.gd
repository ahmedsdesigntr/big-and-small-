extends Control
## The torn parchment (top-left of the screen). There are 6 pieces, one for each page found, but which piece you get
## is random (main.gd shuffles piece_order at the start of a game): it flies in big, then settles into its place.
## When all 6 are there the pieces join, the parchment grows to the middle and tells the secret and what the
## Kings' secret (texts: Settings "seal_title" / "seal_full"). Under it: pieces found n / 6. Art: tools/make_parchment.py.
signal completed

const PIECES := 6
const DIR := "res://ui/parchment/"
const HUD_W := 240.0           ## size of the small parchment at 1080p (3:2 like the art)
const HUD_H := 160.0
const MARGIN := 24.0
const GOLD := Color(1.0, 0.82, 0.45)

var found: Array[int] = []
var _tex: Array[Texture2D] = []
var _full_tex: Texture2D
var _plate: Panel
var _slots: Array[TextureRect] = []
var _count: Label
var _full: TextureRect
var _dim: ColorRect
var _title: Label
var _body: Label
var _queue: Array[int] = []
var _busy := false
var _tween: Tween
var _revealed := false
var _dismiss := false
var _skip := false
var _scratch: Array[Node] = []
var _glow_tex: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in PIECES:
		_tex.append(load(DIR + "piece_%d.png" % i))
	_full_tex = load(DIR + "full.png")
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	_glow_tex = GradientTexture2D.new()
	_glow_tex.gradient = g
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(0.5, 0.0)
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_plate = Panel.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.045, 0.035, 0.62)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.75, 0.58, 0.32, 0.8)
	_plate.add_theme_stylebox_override("panel", sb)
	add_child(_plate)
	for i in PIECES:
		var r := _piece_rect(_tex[i])
		r.self_modulate = Color(0.1, 0.08, 0.06, 0.5)        # a dark hole where the piece will go
		add_child(r)
		_slots.append(r)
	_full = _piece_rect(_full_tex)
	_full.modulate.a = 0.0
	add_child(_full)
	_count = Label.new()
	_count.add_theme_font_size_override("font_size", 18)
	_count.add_theme_color_override("font_color", GOLD)
	_count.add_theme_color_override("font_outline_color", Color.BLACK)
	_count.add_theme_constant_override("outline_size", 5)
	add_child(_count)
	_title = _label(46, GOLD)
	_body = _label(26, Color(0.97, 0.93, 0.85))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	get_viewport().size_changed.connect(_layout)
	reset()


## New game: all pieces gone.
func reset() -> void:
	_kill()
	found.clear()
	_queue.clear()
	_busy = false
	_revealed = false
	for n in _scratch:
		if is_instance_valid(n):
			n.queue_free()
	_scratch.clear()
	for s in _slots:
		s.self_modulate = Color(0.1, 0.08, 0.06, 0.5)
		s.modulate = Color.WHITE
	_full.modulate.a = 0.0
	_dim.color.a = 0.0
	_title.modulate.a = 0.0
	_body.modulate.a = 0.0
	_plate.modulate.a = 1.0
	_count.modulate.a = 1.0
	_layout()


## A page was found: this piece (0..5) comes in.
func add_piece(index: int) -> void:
	if index in found or index < 0 or index >= PIECES:
		return
	found.append(index)
	_queue.append(index)
	if not _busy:
		_run()


func _run() -> void:
	_busy = true
	while not _queue.is_empty():
		await _fly_in(_queue.pop_front())
	if found.size() >= PIECES and not _revealed:
		_revealed = true
		await _merge_and_reveal()
	_busy = false


func _caption() -> String:
	return "%d / %d" % [found.size(), PIECES]


# ---------------------------------------------------------------- layout
func _scale() -> float:
	return clampf(size.y / 1080.0, 0.55, 1.8)


func _hud_rect() -> Rect2:
	var s := _scale()
	return Rect2(Vector2(MARGIN, MARGIN) * s + Vector2(8, 8) * s, Vector2(HUD_W, HUD_H) * s)


## Free space under the small parchment and its caption: main.gd puts the last page's text here.
func note_rect() -> Rect2:
	var s := _scale()
	var r := _hud_rect()
	return Rect2(Vector2(r.position.x - 8.0 * s, r.end.y + 44.0 * s), Vector2(r.size.x + 16.0 * s, 0.0))


## The whole parchment shown big while its text is read (the middle of the screen, room for text below).
func _big_rect() -> Rect2:
	var w := minf(size.x * 0.6, size.y * 0.72 * 1.5)
	var sz := Vector2(w, w / 1.5)
	return Rect2((size - sz) * 0.5 - Vector2(0, size.y * 0.06), sz)


## Where the flying piece shows: top middle, clear of the weapon slots (middle) and the page card (bottom).
func _piece_spot() -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.2)


## The same parchment, larger, for the moment one piece is shown: that piece is centred on `_piece_spot()`.
func _piece_rect_big(i: int) -> Rect2:
	var w := minf(size.x * 0.33, size.y * 0.45 * 1.5)
	var sz := Vector2(w, w / 1.5)
	var cell := Vector2((i % 3 + 0.5) / 3.0, (i / 3 + 0.5) / 2.0)           # where the piece sits in the whole
	return Rect2(_piece_spot() - cell * sz, sz)


func _layout() -> void:
	if _revealed and _full.modulate.a > 0.5 and _dim.color.a > 0.1:
		return                                           # the reveal is on screen: leave it
	var r := _hud_rect(); var s := _scale()
	_plate.position = r.position - Vector2(8, 8) * s
	_plate.size = r.size + Vector2(16, 16) * s
	for t in _slots:
		t.position = r.position
		t.size = r.size
	_full.position = r.position
	_full.size = r.size
	_count.position = Vector2(r.position.x, r.end.y + 12 * s)
	_count.text = _caption()
	_count.add_theme_font_size_override("font_size", int(18 * s))


func _piece_rect(t: Texture2D) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _label(font: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	add_child(l)
	return l


func _kill() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


# ---------------------------------------------------------------- one piece: big in the middle, then into its place
func _fly_in(i: int) -> void:
	var big_r := _piece_rect_big(i)
	var glow := TextureRect.new()
	glow.texture = _glow_tex
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.material = _add_material()
	glow.modulate = Color(1.0, 0.8, 0.4, 0.0)
	glow.size = Vector2(big_r.size.x * 0.5, big_r.size.x * 0.4)
	glow.position = _piece_spot() - glow.size * 0.5
	add_child(glow)
	var big := _piece_rect(_tex[i])
	big.position = big_r.position
	big.size = big_r.size
	big.pivot_offset = _piece_spot() - big_r.position           # grows out of its spot
	big.scale = Vector2(0.55, 0.55)
	big.rotation = deg_to_rad(randf_range(-6.0, 6.0))
	big.modulate.a = 0.0
	add_child(big)
	_scratch.append(glow)
	_scratch.append(big)
	var t := create_tween().set_parallel(true)
	_tween = t
	t.tween_property(big, "modulate:a", 1.0, 0.3)
	t.tween_property(big, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(big, "rotation", 0.0, 0.5)
	t.tween_property(glow, "modulate:a", 0.55, 0.4)
	await t.finished
	_skip = false
	var hold := 1.0
	while hold > 0.0 and not _skip:
		await get_tree().process_frame
		hold -= get_process_delta_time()
	if not is_instance_valid(big):
		return   # a new game started meanwhile (reset)
	var r := _hud_rect()
	big.pivot_offset = Vector2.ZERO
	big.scale = Vector2.ONE
	var m := create_tween().set_parallel(true)
	_tween = m
	m.tween_property(big, "position", r.position, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	m.tween_property(big, "size", r.size, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	m.tween_property(glow, "modulate:a", 0.0, 0.8)
	await m.finished
	if not is_instance_valid(big):
		return
	big.queue_free()
	glow.queue_free()
	_scratch.erase(big)
	_scratch.erase(glow)
	_slots[i].self_modulate = Color.WHITE
	_slots[i].modulate = Color(2.2, 1.9, 1.3)
	create_tween().tween_property(_slots[i], "modulate", Color.WHITE, 0.5)
	Sound.play("ui_click")
	_layout()


# ---------------------------------------------------------------- all six: join, grow, tell the secret
func _merge_and_reveal() -> void:
	Sound.play("room_complete_joy")
	for s in _slots:
		var f := create_tween()
		f.tween_property(s, "modulate", Color(2.0, 1.7, 1.1), 0.25)
		f.tween_property(s, "modulate", Color.WHITE, 0.4)
	await get_tree().create_timer(0.55).timeout
	var j := create_tween().set_parallel(true)       # the torn seams heal: the whole parchment fades in over the pieces
	_tween = j
	j.tween_property(_full, "modulate:a", 1.0, 0.7)
	for s in _slots:
		j.tween_property(s, "modulate:a", 0.0, 0.7)
	await j.finished
	var was_paused := get_tree().paused
	get_tree().paused = true   # the game waits while the secret is read (the boss room never starts under it)
	var big := _big_rect()
	_dim.color.a = 0.0
	_title.text = String(Settings.t("seal_title"))
	_body.text = String(Settings.t("seal_full"))
	_body.custom_minimum_size.x = big.size.x
	_body.size = Vector2(big.size.x, 10)
	var g := create_tween().set_parallel(true)
	_tween = g
	g.tween_property(_full, "position", big.position, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	g.tween_property(_full, "size", big.size, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	g.tween_property(_dim, "color:a", 0.62, 0.9)
	g.tween_property(_plate, "modulate:a", 0.0, 0.5)
	g.tween_property(_count, "modulate:a", 0.0, 0.5)
	await g.finished
	_sparkle(big)
	_title.position = Vector2((size.x - _title.size.x) * 0.5, big.end.y + 14)
	_body.position = Vector2(big.position.x, big.end.y + 14 + _title.size.y + 4)
	create_tween().tween_property(_title, "modulate:a", 1.0, 0.6)
	await get_tree().create_timer(0.6).timeout
	create_tween().tween_property(_body, "modulate:a", 1.0, 0.8)
	_dismiss = false
	await get_tree().create_timer(1.5).timeout
	var left := 12.0
	while not _dismiss and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
	var r := _hud_rect()
	var back := create_tween().set_parallel(true)
	_tween = back
	back.tween_property(_title, "modulate:a", 0.0, 0.4)
	back.tween_property(_body, "modulate:a", 0.0, 0.4)
	back.tween_property(_dim, "color:a", 0.0, 0.7)
	back.tween_property(_full, "position", r.position, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(_full, "size", r.size, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	back.tween_property(_plate, "modulate:a", 1.0, 0.6)
	back.tween_property(_count, "modulate:a", 1.0, 0.6)
	await back.finished
	get_tree().paused = was_paused
	_layout()
	var pulse := create_tween().set_loops()           # the finished parchment keeps a faint golden breath
	pulse.tween_property(_full, "modulate", Color(1.25, 1.12, 0.9), 1.6).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_full, "modulate", Color.WHITE, 1.6).set_trans(Tween.TRANS_SINE)
	completed.emit()


## The close key (main.gd): the flying piece goes to its place at once.
func skip() -> void:
	_skip = true


func _unhandled_input(event: InputEvent) -> void:
	if not _revealed:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed):
		_dismiss = true


func _sparkle(rect: Rect2) -> void:
	var p := CPUParticles2D.new()
	p.position = rect.get_center()
	p.amount = 90
	p.lifetime = 1.6
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0, -30)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = Color(1.0, 0.85, 0.5, 0.9)
	p.material = _add_material()
	add_child(p)
	p.emitting = true
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)


func _add_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
