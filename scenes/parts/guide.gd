extends Node3D
## Player guidance in every room (main.gd adds one to each room it loads). Nothing in the room files
## changes: it finds the room's parts by their scripts when the room starts.
##   prompts   when a player comes near something they can act on, a card with its button and a word
##             points at it (□ Pull, ◯ Hold the gate, R1 Break it...), drawn on that player's own screen
##   targets   where something has to go (the wardrobe's stone, the crate's plate): a gold ring turning on
##             the floor with an arrow bobbing over it, until it is pressed
##   doors     a door or gate that opens gets a column of light for a few seconds: go this way
## Which part gets which prompt is in _scan(); room-specific targets in TARGETS.

const NEAR_KAYA := 5.5              ## metres from Kaya to a part for its prompt
const NEAR_LIRA := 3.5
## room index -> heavy plates that need something put on them
const TARGETS := {0: ["WardrobePlate"], 3: ["HeavyPlate"]}
## room index -> places a player has to reach (a gold ring until they have stood there once);
## "after": a lever that must be pulled before the ring shows
const SPOTS := {
	1: [{"node": "Build/Balcony", "who": "Lira"}],
	2: [{"node": "Build/WindowLedge", "who": "Lira"}, {"node": "Build/Landing", "who": "Kaya", "after": "LedgePlate"}],
	6: [{"node": "Build/HighLedge", "who": "Lira"}],
}
## rooms where Kaya has to lift and throw Lira (his prompt next to her)
const LIFT_LIRA := [1, 6]
## rooms where Lira rides on Kaya's shoulder (her prompt next to him)
const SHOULDER := [5, 6]
## a lever this high above the floor needs Lira on Kaya's shoulder
const SHOULDER_HEIGHT := 4.5
const GLYPH := {"jump": "cross", "action": "circle", "use": "square", "gesture": "triangle",
		"back": "r1", "attack": "l2", "lock": "r3", "move": "stick"}

var _room: Node3D
var _entries := []                  ## {node, who, button, text, active: Callable, top}
var _prompts := {}                  ## player -> Prompt
var _markers := {}                  ## plate -> Marker
var _doors := {}                    ## door / gate -> was open last frame
var _spots := []                    ## [marker, who, reached?, lever that must be pulled first or null]
var _spirit_used := false           ## Lira has used her spirit (and its sight) in this room


func _ready() -> void:
	_room = get_parent()
	_scan.call_deferred()


func _scan() -> void:
	if not is_inside_tree():
		return   # the room was replaced in the same frame
	var game := get_tree().get_first_node_in_group("hud")
	var room_index: int = int(game.get("room_index")) if game and game.get("room_index") != null else -1
	for n in _room.find_children("*", "", true, false):
		if _in_decor(n):
			continue
		var path := _script_path(n)
		if String(n.scene_file_path).ends_with("safe_tile.tscn"):
			_pit_tile(n)
		match path.get_file():
			"lever.gd":
				if String(n.scene_file_path).ends_with("book_lever.tscn"):
					# a book on the library's shelf: first look with the spirit's sight (the right one has a rune)
					_add(n, "Lira", func() -> String: return "use" if _spirit_used else "action",
							func() -> String: return "g_pull_book" if _spirit_used else "g_spirit_sight",
							func() -> bool: return not n.pulled)
				elif room_index in SHOULDER and _height_over_ground(n) > SHOULDER_HEIGHT:
					# out of her reach even flapping: from Kaya's shoulder
					_add(n, "Lira", func() -> String: return "use" if _riding() else "gesture",
							func() -> String: return "g_pull" if _riding() else "g_shoulder_lever",
							func() -> bool: return not n.pulled, 8.0)
					var m := Marker.new()   # where Kaya carries her: under the lever
					add_child(m)
					m.global_position = Vector3(n.global_position.x, _floor_y(), n.global_position.z) + n.global_basis.z * 1.5
					_spots.append([m, "Kaya", false, null, n])
				elif _height_over_ground(n) > 1.5:
					# up on a wall: Lira jumps and flaps to reach it
					_add(n, n.who, "use", "g_pull_high", func() -> bool: return not n.pulled)
				else:
					_add(n, n.who, "use", "g_pull", func() -> bool: return not n.pulled)
			"plate.gd":
				if not n.heavy:
					# a light plate held down by Lira (room 3: the bridge stays down only while she stands on it)
					var kaya_p := _room.get_node_or_null("Kaya")
					_add(n, "Lira", "move", func() -> String: return "g_stay_plate" if n.pressed else "g_stand_plate",
							func() -> bool: return kaya_p == null or kaya_p.global_position.y < n.global_position.y - 3.5)
			"mirror.gd":
				_add(n, n.who, "use", "g_turn_mirror", func() -> bool: return true)
			"lift.gd":
				_add(n.plate, "Kaya", "move", "g_weight", func() -> bool: return n.counter == 0)
				_add(n.car, "any", "move", "g_lift_ride", func() -> bool: return n.load_on_car == 0 and n.car.position.y < 0.5)
			"relic.gd":
				_add(n, "any", "use", "g_take", func() -> bool: return not n.is_taken and n.get_overlapping_bodies().size() > 0)
			"page.gd":
				_add(n, "any", "use", "g_take", func() -> bool: return not n.is_taken and n.visible)
			"pushable.gd":
				if n.is_in_group("liftable"):
					_add(n, "Kaya", "use", func() -> String: return "g_lift_off_shaft" if _on_shaft(n) else "g_lift",
							func() -> bool: return not _held(n))
				else:
					_add(n, "Kaya", "move", "g_push_plate" if TARGETS.has(room_index) else "g_push",
							func() -> bool: return not _targets_done())
			"cracked.gd":
				_add(n, "Kaya", "back", "g_pound", func() -> bool: return is_instance_valid(n) and n.visible)
			"iron_gate.gd":
				_add(n, "Kaya", "action", "g_hold_gate", func() -> bool: return not n.locked and not n.is_open)
				_add(n, "Lira", "move", "g_under_gate", func() -> bool: return not n.locked and n.is_open)
				_doors[n] = false
			"bars.gd":
				_add(n, "Lira", "action", "g_spirit_bars", func() -> bool: return true)
			"shaft.gd":
				_add(n, "Lira", "jump", "g_glide", func() -> bool: return not n.blocked)
			"door.gd":
				_doors[n] = n.is_open
			"fragile.gd":
				_pit_tile(n)
			"crystal.gd":
				# the boss room's crystals: each only for its breaker (crystal.gd)
				if n.breaker == "kaya":
					_add(n, "Kaya", "back", "g_break_giant", func() -> bool: return not n.broken)
				else:
					_add(n, "Lira", "use", "g_break_fairy", func() -> bool: return not n.broken)
	if room_index in SHOULDER:
		var kaya_n := _room.get_node_or_null("Kaya")
		if kaya_n:
			_add(kaya_n, "Lira", "gesture", "g_climb_shoulder", func() -> bool: return not _riding() and kaya_n.rider == null and not kaya_n.held 					and _boss_phase("TOGETHER", true))
	if room_index in LIFT_LIRA:
		var lira := _room.get_node_or_null("Lira")
		if lira:
			_add(lira, "Kaya", "use", "g_lift_lira", func() -> bool: return not lira.carrier and not lira.frozen and lira.is_on_floor() 					and _boss_phase("SHIELD", true))
	for sp in SPOTS.get(room_index, []):
		var spot := _room.get_node_or_null(sp.node) as Node3D
		if spot:
			var m := Marker.new()
			m.arrow_height = 1.3   # up on a balcony or a ledge: a low arrow, clear of the cameras below
			add_child(m)
			m.global_position = _top(spot) - Vector3.UP * 0.45
			var after: Node = _room.get_node_or_null(sp.after) if sp.has("after") else null
			_spots.append([m, sp.who, false, after])
	for p in get_tree().get_nodes_in_group("player"):
		if p.has_signal("spirit_changed"):
			p.spirit_changed.connect(func(out: bool) -> void:
				if out:
					_spirit_used = true)
	for name in TARGETS.get(room_index, []):
		var plate := _room.get_node_or_null(name)
		if plate:
			var m := Marker.new()
			add_child(m)
			m.global_position = plate.global_position
			_markers[plate] = m
	for p in get_tree().get_nodes_in_group("player"):
		_make_prompt(p)


## This player's prompt card lives on their own screen: a CanvasLayer in the viewport of their camera
## (main.gd gives each player a SubViewport in split screen), so the other player never sees it.
func _make_prompt(p: Node) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()   # one shared screen
	for rig in get_tree().root.find_children("*Camera*", "", true, false):
		if rig.get("target") == p and rig.get("camera") and not rig.is_queued_for_deletion():
			cam = rig.camera   # split screen: this player's own view
	var layer := CanvasLayer.new()
	layer.layer = 1
	cam.get_viewport().add_child(layer)
	tree_exiting.connect(layer.queue_free)
	var pr := Prompt.new()
	var main := get_parent()   # main.gd (has the parchment): the card keeps clear of it
	while main and main.get("parchment") == null:
		main = main.get_parent()
	pr.main = main
	pr.split = Settings.split_screen
	pr.player = p
	pr.camera = cam
	pr.accent = Color("#e8b04a") if p.can_push_heavy else Color("#7fe6f7")
	layer.add_child(pr)
	_prompts[p] = pr


func _process(_delta: float) -> void:
	for plate in _markers:
		if is_instance_valid(plate):
			_markers[plate].visible = not plate.pressed
	for door in _doors:
		if not is_instance_valid(door):
			continue
		var open: bool = door.is_open
		if open and not _doors[door]:
			_beam(door)
		_doors[door] = open
	for sp in _spots:
		if sp[2]:
			continue
		var waiting: bool = sp[3] != null and is_instance_valid(sp[3]) and not _on(sp[3])
		var done: bool = sp.size() > 4 and is_instance_valid(sp[4]) and sp[4].pulled
		if done:
			sp[2] = true
			sp[0].visible = false
			continue
		sp[0].visible = not waiting
		if waiting or sp.size() > 4:
			continue   # (a spot with a lever stays until the lever is pulled, not until someone stands on it)
		for p in get_tree().get_nodes_in_group("player"):
			if p.name == sp[1] and absf(p.global_position.y - sp[0].global_position.y) < 1.5 					and Vector2(p.global_position.x - sp[0].global_position.x, p.global_position.z - sp[0].global_position.z).length() < 9.0:
				sp[2] = true
				sp[0].visible = false
	for p in _prompts:
		if not is_instance_valid(p):
			continue
		var old = _prompts[p]
		if not is_instance_valid(old) or not is_instance_valid(old.camera) or old.camera.is_queued_for_deletion() 				or old.split != Settings.split_screen or (old.split and old.camera.get_parent().get("target") != p):
			if is_instance_valid(old):
				old.get_parent().queue_free()
			_make_prompt(p)   # the screens were rebuilt (split screen on/off)
		var pr0: Prompt = _prompts[p]
		if p.get("bracing") != null and not p.dead:
			# holding a gate up: he can't move; say how to let go
			var gate: Node3D = p.bracing
			pr0.show_prompt(gate, p.global_position + Vector3.UP * 5.6, "circle", _key_text(p, "action"), String(Settings.t("g_holding")))
			continue
		var spirit = p.get("spirit")
		if spirit != null and spirit.visible and not p.dead:
			# Lira's spirit is out: her body can jump to it, or call it back
			pr0.show_prompt(spirit, spirit.global_position + Vector3.UP * 0.9, "circle", _key_text(p, "action"), String(Settings.t("g_spirit_out")))
			continue
		var held = p.get("held")
		if held != null and is_instance_valid(held) and not p.dead:
			# carrying something: throw it, or put it down
			pr0.show_prompt(held, held.global_position + Vector3.UP * 2.2, "circle", _key_text(p, "action"), String(Settings.t("g_throw")))
			continue
		var best = null
		var best_d := INF
		if not (p.dead or p.frozen):
			for e in _entries:
				var d := _reach(p, e)
				if d < best_d:
					best = e
					best_d = d
		var pr: Prompt = _prompts[p]
		if best == null:
			pr.hide_prompt()
		else:
			var at := _top(best.node)
			# no higher than this player's camera shows (Lira's camera is close and low)
			at.y = minf(at.y, p.global_position.y + (6.5 if p.can_push_heavy else 1.2))
			var button := _val(best.button)
			var glyph := "" if Settings.touch and button != "move" else String(GLYPH.get(button, ""))
			pr.show_prompt(best.node, at, glyph, _key_text(p, button), String(Settings.t(_val(best.text))))


## The word on the button this player's prompt asks for now ("" = none): the phone lights that button up.
func wanted(p: Node) -> String:
	var pr = _prompts.get(p)
	return pr._key.text if is_instance_valid(pr) and pr._shown else ""


## Distance from the player to this entry's part if the player can act on it now, else INF.
func _reach(p: Node3D, e: Dictionary) -> float:
	if not is_instance_valid(e.node) or not e.node.is_inside_tree():
		return INF
	var kaya: bool = p.can_push_heavy
	if e.who == "Kaya" and not kaya or e.who == "Lira" and kaya:
		return INF
	if not e.active.call():
		return INF
	var at: Vector3 = e.node.global_position
	var flat := Vector2(at.x - p.global_position.x, at.z - p.global_position.z).length()
	var up := absf(at.y - p.global_position.y)
	var max_up: float = e.up if e.up > 0.0 else (6.0 if kaya else 4.5)   # Lira jumps and flaps up to 4.5 m
	if flat > (NEAR_KAYA if kaya else NEAR_LIRA) or up > max_up:
		return INF
	return flat


## button and text: a String, or a Callable that gives one (when it depends on what happened).
## reach_up: how far above or below the player it may be (default: Kaya 6 m, Lira 4.5 m).
func _add(node: Node, who: String, button: Variant, text: Variant, active: Callable, reach_up := 0.0) -> void:
	_entries.append({"node": node, "who": who, "button": button, "text": text, "active": active, "up": reach_up})


## In the boss room: whether the fight is in this phase (no fight in this room: `otherwise`).
## Keeps Lira's shoulder prompt for the final strike and Kaya's lift prompt for the shield's crystals.
func _boss_phase(phase: String, otherwise: bool) -> bool:
	for b in get_tree().get_nodes_in_group("boss"):
		if b.has_method("fighting") and _room.is_ancestor_of(b):
			return b.phase == b.Phase[phase]
	return otherwise


## Lira rides on Kaya's shoulder (or in his hands).
func _riding() -> bool:
	var lira := _room.get_node_or_null("Lira")
	return lira != null and lira.carrier != null


func _val(v: Variant) -> String:
	return String(v.call()) if v is Callable else String(v)


## The top middle of the part's visible meshes, a little above it: where its prompt floats.
func _top(node: Node3D) -> Vector3:
	var box := AABB()
	var first := true
	for v in node.find_children("*", "VisualInstance3D", true, false):
		if not v.is_visible_in_tree() or v is Light3D:
			continue
		var b: AABB = v.global_transform * v.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return node.global_position + Vector3.UP * 2.0
	var c := box.get_center()
	return Vector3(c.x, box.end.y + 0.5, c.z)


## A tile over the greenhouse pit (fragile or safe, they look alike): Lira is told to look with her
## spirit's sight; Kaya to step only on the tiles with runes (the guide never says which).
func _pit_tile(n: Node3D) -> void:
	_add(n, "Lira", "action", "g_spirit_tiles", func() -> bool: return not _spirit_used)
	_add(n, "Kaya", "move", "g_safe_tiles", func() -> bool: return not _targets_done())


## Whether this crate sits on a hot-air shaft's grate (it blocks it).
func _on_shaft(n: Node3D) -> bool:
	for s in _room.find_children("*", "", true, false):
		if _script_path(s).get_file() == "shaft.gd" and s.blocked 				and Vector2(s.global_position.x - n.global_position.x, s.global_position.z - n.global_position.z).length() < 1.5:
			return true
	return false


func _floor_y() -> float:
	return _room.global_position.y


## How high a part is over whatever is under it (a ledge counts: a lever on a ledge is not high).
func _height_over_ground(n: Node3D) -> float:
	var from := n.global_position + Vector3.UP * 0.1
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 30.0, 1)
	var hit := n.get_world_3d().direct_space_state.intersect_ray(q)
	return n.global_position.y - (hit.position.y if not hit.is_empty() else _floor_y())


func _held(n: Node) -> bool:
	for p in get_tree().get_nodes_in_group("player"):
		if p.get("held") == n:
			return true
	return false


func _targets_done() -> bool:
	for plate in _markers:
		if is_instance_valid(plate) and not plate.pressed:
			return false
	return true


## The keyboard key for this button when the player has no controller ("" on a pad: the glyph shows).
## A lever pulled, or a plate held down right now.
func _on(n: Node) -> bool:
	return bool(n.get("pulled")) if n.get("pulled") != null else bool(n.get("pressed"))


func _key_text(p: Node, button: String) -> String:
	if button == "move":
		return ""
	if Settings.touch:
		return String(Settings.t(p.button_word(button)))
	if p.device in Input.get_connected_joypads() or p.device >= p.KEYS.size():
		return ""
	var keys: Dictionary = p.KEYS[p.device]
	if not keys.has(button):
		return ""
	var name := OS.get_keycode_string(keys[button])
	return {"Period": ".", "Slash": "/", "Comma": ",", "Space": "Boşluk" if Settings.language == "tr" else "Space"}.get(name, name)


func _in_decor(n: Node) -> bool:
	var x := n
	while x and x != _room:
		if String(x.name) == "Decor":
			return true
		x = x.get_parent()
	return false


func _script_path(n: Node) -> String:
	var s: Script = n.get_script()
	return s.resource_path if s else ""


## A door or gate opened: a column of light on it for a few seconds.
func _beam(door: Node3D) -> void:
	var b := Beam.new()
	add_child(b)
	b.global_position = Vector3(door.global_position.x, _room.global_position.y, door.global_position.z)


# ------------------------------------------------------------------------------------------------

## One player's prompt card, on their own screen, pointing at the part: a dark rounded card framed in the
## player's colour (amber Kaya, cyan Lira) with the button (PlayStation glyph, or a key cap on the keyboard)
## and the word, a little pointer under it down to the part. It pops in, floats gently, the button pulses;
## it stays inside the screen and hides when the part is behind the camera.
class Prompt extends Control:
	const THUMB := Vector2(620, 480)   ## phone: the corner its buttons fill (scripts/touch.gd), kept clear
	var player: Node
	var main: Node
	var split := false   ## made for split screen (two views) or one shared screen
	var camera: Camera3D
	var accent := Color.WHITE
	var _panel: PanelContainer
	var _glyph: TextureRect
	var _key: Label
	var _label: Label
	var _for: Node
	var _text := ""
	var _shown := false
	var _at := Vector3.ZERO
	var _box: StyleBoxFlat

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		_panel = PanelContainer.new()
		_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box = StyleBoxFlat.new()
		_box.bg_color = Color(0.06, 0.045, 0.11, 0.9)
		_box.border_color = accent
		_box.set_border_width_all(2)
		_box.set_corner_radius_all(14)
		_box.content_margin_left = 10
		_box.content_margin_right = 16
		_box.content_margin_top = 6
		_box.content_margin_bottom = 6
		_box.shadow_color = Color(accent, 0.35)
		_box.shadow_size = 8
		_panel.add_theme_stylebox_override("panel", _box)
		add_child(_panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		_panel.add_child(row)
		_glyph = TextureRect.new()
		_glyph.custom_minimum_size = Vector2.ONE * (56 if Settings.touch else 38)
		_glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_glyph.pivot_offset = _glyph.custom_minimum_size * 0.5
		row.add_child(_glyph)
		_key = Label.new()   # a key cap for the keyboard
		var cap := StyleBoxFlat.new()
		cap.bg_color = Color(0.93, 0.9, 0.98)
		cap.set_corner_radius_all(7)
		cap.content_margin_left = 9
		cap.content_margin_right = 9
		cap.content_margin_top = 1
		cap.content_margin_bottom = 3
		cap.shadow_color = Color(0, 0, 0, 0.5)
		cap.shadow_offset = Vector2(0, 3)
		cap.shadow_size = 1
		_key.add_theme_stylebox_override("normal", cap)
		_key.add_theme_color_override("font_color", Color(0.1, 0.08, 0.16))
		_key.add_theme_font_size_override("font_size", 30 if Settings.touch else 20)
		_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(_key)
		_label = Label.new()
		_label.add_theme_font_size_override("font_size", 33 if Settings.touch else 22)
		_label.add_theme_color_override("font_color", Color("#fff3d6"))
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		_label.add_theme_constant_override("outline_size", 3)
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(_label)

	func show_prompt(node: Node, at: Vector3, glyph: String, key: String, text: String) -> void:
		_at = at
		if node == _for and _shown and text == _text:
			return
		_text = text
		_for = node
		_shown = true
		visible = true
		var pad := key == "" and glyph != ""
		_glyph.visible = pad
		_key.visible = not pad and key != ""
		if pad:
			_glyph.texture = load("res://ui/icons/glyph_%s.png" % glyph)
		_key.text = key
		_label.text = text
		_panel.reset_size()
		modulate.a = 0.0
		_panel.scale = Vector2.ONE * 0.75
		var t := create_tween().set_parallel(true)
		t.tween_property(self, "modulate:a", 1.0, 0.15)
		t.tween_property(_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func hide_prompt() -> void:
		if _shown:
			_shown = false
			_for = null
			visible = false

	func _process(_delta: float) -> void:
		if not _shown or camera == null or not is_instance_valid(camera):
			return
		if camera.is_position_behind(_at):
			_panel.visible = false
			return
		_panel.visible = true
		var view := get_viewport().get_visible_rect().size
		var spot := camera.unproject_position(_at)
		var t := Time.get_ticks_msec() * 0.001
		var sz := _panel.size
		_panel.pivot_offset = Vector2(sz.x * 0.5, sz.y)
		var pos := spot - Vector2(sz.x * 0.5, sz.y + 18.0 + 4.0 * sin(t * 2.4))
		pos.y = clampf(pos.y, 12.0, view.y - sz.y - 40.0)
		var under_thumb: bool = Settings.touch and pos.y + sz.y > view.y - THUMB.y
		pos.x = clampf(pos.x, 12.0, view.x - sz.x - (THUMB.x if under_thumb else 12.0))
		var keep := _keep_out()
		if keep.has_area() and Rect2(pos, sz).grow(6.0).intersects(keep):
			if keep.end.x + 10.0 + sz.x <= view.x - 12.0:
				pos.x = keep.end.x + 10.0
			else:
				pos.y = keep.end.y + 10.0
		_panel.position = pos
		_tip = Vector2(clampf(spot.x, pos.x + 16.0, pos.x + sz.x - 16.0), pos.y + sz.y)
		var beat := 1.0 + 0.08 * maxf(sin(t * 5.0), 0.0)
		_glyph.scale = Vector2.ONE * beat
		queue_redraw()

	var _tip := Vector2.ZERO

	## The small parchment and the last page's note (top left of the whole window), in this viewport's pixels.
	func _keep_out() -> Rect2:
		if main == null or not is_instance_valid(main.parchment) or not main.parchment.visible:
			return Rect2()
		var r: Rect2 = main.parchment._hud_rect()
		var note: Label = main._note
		if note and note.visible and note.text != "":
			r = r.merge(note.get_global_rect())
		var vp := get_viewport()
		var box := vp.get_parent() as SubViewportContainer
		if box:
			var k := Vector2(vp.get_visible_rect().size) / box.size
			r = Rect2((r.position - box.global_position) * k, r.size * k)
		return r

	## The little pointer under the card, toward the part.
	func _draw() -> void:
		if not _shown or not _panel.visible:
			return
		var a := _tip + Vector2(-9, -1)
		var b := _tip + Vector2(9, -1)
		var c := _tip + Vector2(0, 12)
		draw_colored_polygon(PackedVector2Array([a, b, c]), Color(0.06, 0.045, 0.11, 0.9))
		draw_polyline(PackedVector2Array([a, c, b]), accent, 2.0, true)


## Where something has to go: a gold ring turning on the floor, an arrow bobbing over it, a warm light.
class Marker extends Node3D:
	const GOLD := Color(1.0, 0.8, 0.35)
	var arrow_height := 3.2
	var _ring: MeshInstance3D
	var _arrow: MeshInstance3D
	var _mat: ShaderMaterial

	func _ready() -> void:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://scenes/parts/fx/magic_circle.gdshader")
		_mat.set_shader_parameter("color", GOLD)
		var q := QuadMesh.new()
		q.size = Vector2(3.4, 3.4)
		q.orientation = PlaneMesh.FACE_Y
		_ring = MeshInstance3D.new()
		_ring.mesh = q
		_ring.material_override = _mat
		_ring.position = Vector3.UP * 0.08
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
		var arrow := PrismMesh.new()
		arrow.size = Vector3(0.9, 0.9, 0.25)
		var am := StandardMaterial3D.new()
		am.albedo_color = GOLD
		am.emission_enabled = true
		am.emission = GOLD
		am.emission_energy_multiplier = 2.5
		arrow.material = am
		_arrow = MeshInstance3D.new()
		_arrow.mesh = arrow
		_arrow.rotation = Vector3(PI, 0, 0)   # pointing down
		add_child(_arrow)
		var light := OmniLight3D.new()
		light.light_color = GOLD
		light.omni_range = 4.0
		light.light_energy = 1.2
		light.position = Vector3.UP * 1.0
		add_child(light)

	func _process(delta: float) -> void:
		_ring.rotate_y(delta * 0.6)
		var t := Time.get_ticks_msec() * 0.004
		_arrow.position = Vector3(0, arrow_height + 0.35 * absf(sin(t)), 0)
		_arrow.rotate_y(delta * 1.5)
		_mat.set_shader_parameter("alpha", 0.65 + 0.3 * sin(t * 0.8))


## A column of light on a door that just opened: rises, glows, fades after a few seconds.
class Beam extends Node3D:
	func _ready() -> void:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scenes/parts/fx/exit_beam.gdshader")
		mat.set_shader_parameter("color", Color(1.0, 0.85, 0.5))
		var tube := CylinderMesh.new()
		tube.top_radius = 2.2
		tube.bottom_radius = 2.4
		tube.height = 9.0
		tube.cap_top = false
		tube.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = tube
		mi.material_override = mat
		mi.position = Vector3.UP * 4.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.5)
		light.omni_range = 9.0
		light.light_energy = 2.5
		light.position = Vector3.UP * 2.0
		add_child(light)
		var t := create_tween()
		t.tween_method(func(v: float) -> void: mat.set_shader_parameter("glow", v), 0.0, 1.6, 0.4)
		t.tween_interval(4.0)
		t.tween_method(func(v: float) -> void:
			mat.set_shader_parameter("glow", v)
			light.light_energy = v * 1.5, 1.6, 0.0, 1.2)
		t.tween_callback(queue_free)
