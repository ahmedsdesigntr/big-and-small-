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
				elif player.carrier == sword:   # climbing it (demon_sword.gd)
					if sword.warning:
						rows = [["use", "p_grip_now"]]
					elif sword.at_top(player):
						rows = [["attack", "p_hit_heart"], ["use", "p_grip"]]
					else:
						rows = [["jump", "p_climb_up"], ["use", "p_grip"]]
				else:
					rows = [["jump", "p_run_blade"], ["attack", "p_hit_heart"]]
			else:
				if kaya:
					rows = [["attack", "p_hit"], ["use", "p_lift_lira"]]
				else:
					rows = [["attack", "p_shield_kaya"], ["jump", "p_flap"]]
		demon.Phase.TOGETHER:
			var blade: Node = demon.final_sword if is_instance_valid(demon.final_sword) else null
			var ready: bool = demon.strike_ready(player)
			if kaya:
				if blade and blade.carried_by == player:
					rows = [["gesture", "p_final"]] if ready else [["", "p_carry_heart"]]
				else:
					rows = [["action", "p_take_sword"]]
			else:
				rows = [["gesture", "p_final"]] if ready else [["", "p_near_kaya"]]
	rows.append(["lock", "p_lock_off" if player.lock_on else "p_lock_on"])
	return rows


## The rows on one dark card framed in the player's colour (the same look as the guide's prompt cards):
## the first row (the move that matters now) bigger and brighter, then the rest; each with its
## PlayStation glyph (ui/icons/glyph_*.png) or, on the keyboard, a key cap.
func _build(rows: Array) -> void:
	for c in get_children():
		c.queue_free()
	var accent := Color("#e8b04a") if player.can_push_heavy else Color("#7fe6f7")
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.06, 0.045, 0.11, 0.82)
	box.border_color = Color(accent, 0.85)
	box.set_border_width_all(2)
	box.border_width_left = 4
	box.set_corner_radius_all(12)
	box.content_margin_left = 12
	box.content_margin_right = 16
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	box.shadow_color = Color(0, 0, 0, 0.4)
	box.shadow_size = 6
	card.add_theme_stylebox_override("panel", box)
	add_child(card)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 5)
	card.add_child(list)
	var first := true
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var size := 34.0 if first else 28.0
		if r[0] != "":
			row.add_child(_button_picture(r[0], size))
		else:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(size, size)
			row.add_child(gap)
		var l := Label.new()
		l.text = String(Settings.t(r[1]))
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 21 if first else 17)
		l.add_theme_color_override("font_color", Color("#fff3d6") if first else Color("#d9cfe6"))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("outline_size", 3)
		row.add_child(l)
		if first and rows.size() > 1:
			var line := ColorRect.new()   # a thin line under the main move
			line.color = Color(accent, 0.35)
			line.custom_minimum_size = Vector2(0, 1)
			list.add_child(line)
		first = false


## The button as the glyph picture (controller) or a key cap (keyboard).
func _button_picture(button: String, size: float) -> Control:
	if _on_pad() and GLYPH.has(button):
		var t := TextureRect.new()
		var file: String = {"jump": "cross", "action": "circle", "use": "square", "gesture": "triangle",
				"back": "r1", "attack": "l2", "lock": "r3"}.get(button, "")
		if file != "":
			t.texture = load("res://ui/icons/glyph_%s.png" % file)
		t.custom_minimum_size = Vector2(size, size)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		return t
	var cap := Label.new()
	cap.text = _key_name(button)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.9, 0.98)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_bottom = 2
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_offset = Vector2(0, 2)
	sb.shadow_size = 1
	cap.add_theme_stylebox_override("normal", sb)
	cap.add_theme_color_override("font_color", Color(0.1, 0.08, 0.16))
	cap.add_theme_font_size_override("font_size", 16)
	cap.custom_minimum_size = Vector2(size, size * 0.8)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return cap


func _on_pad() -> bool:
	return player.device in Input.get_connected_joypads()


## The keyboard key for this button (when this player has no controller).
func _key_name(button: String) -> String:
	if _on_pad() or player.device >= player.KEYS.size():
		return String(GLYPH.get(button, ""))
	var keys: Dictionary = player.KEYS[player.device]
	if not keys.has(button):
		return ""
	var name := OS.get_keycode_string(keys[button])
	return {"Period": ".", "Slash": "/", "Comma": ",", "Space": "Boşluk" if Settings.language == "tr" else "Space"}.get(name, name)
