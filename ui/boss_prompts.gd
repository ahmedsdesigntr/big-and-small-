extends VBoxContainer
## In the boss fight: what this player can do right now, as controller buttons with a word each, at the
## left of their half of the screen, above the hearts (main.gd makes one per player). It follows the fight:
## the shield's crystals, the stuck sword (Kaya: hold it; Lira: run up it, hit the heart), the final
## strike from Kaya's shoulder, and always R3 to lock on. A key's name stands in for the PlayStation
## button when this player plays on the keyboard. Hidden outside the fight.

const GLYPH := {"jump": "cross", "action": "circle", "use": "square", "gesture": "triangle",
		"back": "R1", "attack": "L2", "lock": "R3", "equip": "→"}

var player: Node
var _shown := []                  ## the rows as last built: [[button, text key], ...]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override("separation", 6)


func _process(_delta: float) -> void:
	var rows := _rows()
	visible = not rows.is_empty()
	if rows != _shown:
		_shown = rows
		_build(rows)


## What to show now, from the fight's state.
func _rows() -> Array:
	if not is_instance_valid(player) or player.dead:
		return []
	var demon: Node = null
	for b in get_tree().get_nodes_in_group("boss"):
		if b.has_method("fighting") and b.fighting():
			demon = b
	if demon == null:
		return []
	var kaya: bool = player.can_push_heavy
	var rows := []
	var sword: Node = demon._sword if is_instance_valid(demon._sword) else null
	match demon.phase:
		demon.Phase.SHIELD:
			if kaya:
				rows = [["back", "p_pound_crystal"], ["use", "p_lift_lira"], ["action", "p_throw"]]
			else:
				rows = [["action", "p_spirit_crystal"], ["use", "p_break_crystal"], ["jump", "p_flap"]]
		demon.Phase.FURY:
			if sword and demon.dazed:
				if kaya:
					rows = [["action", "p_let_go"]] if player.bracing == sword else [["action", "p_hold_sword"], ["attack", "p_hit"]]
				else:
					rows = [["jump", "p_run_blade"], ["attack", "p_hit_heart"]]
			else:
				if kaya:
					rows = [["attack", "p_hit"], ["use", "p_lift_lira"]]
				else:
					rows = [["attack", "p_shield_kaya"], ["jump", "p_flap"]]
		demon.Phase.TOGETHER:
			if kaya:
				rows = [["gesture", "p_final"]] if player.rider != null else [["", "p_wait_lira"]]
			else:
				rows = [["gesture", "p_final"]] if player.carrier != null else [["gesture", "p_climb"]]
	rows.append(["lock", "p_lock_off" if player.lock_on else "p_lock_on"])
	return rows


func _build(rows: Array) -> void:
	for c in get_children():
		c.queue_free()
	var first := true
	for r in rows:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_theme_constant_override("separation", 8)
		add_child(row)
		if r[0] != "":
			var g := Glyph.new()
			g.label = _key_name(r[0])
			g.kind = String(GLYPH.get(r[0], "")) if _on_pad() else "key"
			row.add_child(g)
		var l := Label.new()
		l.text = String(Settings.t(r[1]))
		l.add_theme_font_size_override("font_size", 22 if first else 18)
		l.add_theme_color_override("font_color", Color("#fff3d6") if first else Color("#e6dcf2"))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 5)
		row.add_child(l)
		first = false


func _on_pad() -> bool:
	return player.device in Input.get_connected_joypads()


## The keyboard key for this button (when this player has no controller).
func _key_name(button: String) -> String:
	if _on_pad() or player.device >= player.KEYS.size():
		return String(GLYPH.get(button, ""))
	var keys: Dictionary = player.KEYS[player.device]
	if not keys.has(button):
		return ""
	return OS.get_keycode_string(keys[button])


## A controller button drawn in code: the PlayStation shapes in their colours, or a pill with a word
## (R1, R3, L2, or a keyboard key).
class Glyph extends Control:
	const COLORS := {"cross": Color("#7cb2ff"), "circle": Color("#ff6b6b"), "square": Color("#f08fd6"),
			"triangle": Color("#5fe0b0")}
	var kind := ""
	var label := ""

	func _ready() -> void:
		custom_minimum_size = Vector2(maxf(36.0, 14.0 + label.length() * 13.0) if kind in ["key", "R1", "R3", "L2", "→"] else 36.0, 36.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		if COLORS.has(kind):
			draw_circle(c, 17.0, Color(0.08, 0.06, 0.12, 0.9))
			draw_arc(c, 17.0, 0.0, TAU, 32, Color(1, 1, 1, 0.35), 1.5, true)
			var col: Color = COLORS[kind]
			match kind:
				"cross":
					draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), col, 3.5, true)
					draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), col, 3.5, true)
				"circle":
					draw_arc(c, 8.0, 0.0, TAU, 24, col, 3.0, true)
				"square":
					draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), col, false, 3.0)
				"triangle":
					var pts := PackedVector2Array([c + Vector2(0, -8), c + Vector2(8, 6), c + Vector2(-8, 6), c + Vector2(0, -8)])
					draw_polyline(pts, col, 3.0, true)
			return
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.08, 0.06, 0.12, 0.9)
		box.border_color = Color(1, 1, 1, 0.5)
		box.set_border_width_all(2)
		box.set_corner_radius_all(9)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var font := get_theme_default_font()
		draw_string(font, Vector2(0, c.y + 7), label, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)
