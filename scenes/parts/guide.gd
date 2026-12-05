extends Node3D
## Player guidance in every room (main.gd adds one to each room it loads). Nothing in the room files
## changes: it finds the room's parts by their scripts when the room starts.
##   prompts   when a player comes near something they can act on, its button and a word float over
##             it (□ Pull, ◯ Hold the gate, R1 Break it...), on that player's screen only (Kaya's prompts
##             are on render layer 11, Lira's on 12; camera_rig.gd hides the other player's layer)
##   targets   where something has to go (the wardrobe's stone, the crate's plate): a gold ring turning on
##             the floor with an arrow bobbing over it, until it is pressed
##   doors     a door or gate that opens gets a column of light for a few seconds: go this way
## Which part gets which prompt is in _scan(); room-specific targets in TARGETS.

const KAYA_LAYER := 1 << 10        ## render layer 11
const LIRA_LAYER := 1 << 11        ## render layer 12
const NEAR_KAYA := 5.5              ## metres from Kaya to a part for its prompt
const NEAR_LIRA := 3.5
## room index -> heavy plates that need something put on them
const TARGETS := {0: ["WardrobePlate"], 3: ["HeavyPlate"]}
## room index -> places a player has to reach (a gold ring until they have stood there once);
## "after": a lever that must be pulled before the ring shows
const SPOTS := {
	1: [{"node": "Build/Balcony", "who": "Lira"}],
	2: [{"node": "Build/WindowLedge", "who": "Lira"}, {"node": "Build/Landing", "who": "Kaya", "after": "Lever"}],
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
		var pr := Prompt.new()
		pr.layer = KAYA_LAYER if p.can_push_heavy else LIRA_LAYER
		pr.player = p
		add_child(pr)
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
		var waiting: bool = sp[3] != null and is_instance_valid(sp[3]) and not sp[3].pulled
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
		var pr0: Prompt = _prompts[p]
		if p.get("bracing") != null and not p.dead:
			# holding a gate (or the Demon's sword) up: he can't move; say how to let go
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
			pr.show_prompt(best.node, at, String(GLYPH.get(button, "")), _key_text(p, button), String(Settings.t(_val(best.text))))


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
func _key_text(p: Node, button: String) -> String:
	if p.device in Input.get_connected_joypads() or p.device >= p.KEYS.size():
		return ""
	if button == "move":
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

## One player's prompt: the button picture and a word over the part, seen only by that player's camera.
class Prompt extends Node3D:
	var layer := 1
	var player: Node
	var _glyph: Sprite3D
	var _label: Label3D
	var _for: Node
	var _text := ""
	var _shown := false

	func _ready() -> void:
		top_level = true
		_glyph = Sprite3D.new()
		_glyph.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_glyph.no_depth_test = true
		_glyph.fixed_size = true
		_glyph.pixel_size = 0.0011
		_glyph.render_priority = 10
		_glyph.layers = layer
		_glyph.shaded = false
		add_child(_glyph)
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.fixed_size = true
		_label.pixel_size = 0.0011
		_label.font_size = 40
		_label.outline_size = 12
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.render_priority = 11
		_label.outline_render_priority = 10
		_label.layers = layer
		_label.modulate = Color("#fff3d6")
		add_child(_label)
		visible = false

	func show_prompt(node: Node, at: Vector3, glyph: String, key: String, text: String) -> void:
		global_position = at + Vector3.UP * 0.12 * sin(Time.get_ticks_msec() * 0.004)
		if node == _for and _shown and text == _text:
			return
		_text = text
		_for = node
		_shown = true
		visible = true
		# the button above, the word centred under it
		if key == "" and glyph != "":
			_glyph.texture = load("res://ui/icons/glyph_%s.png" % glyph)
			_glyph.visible = true
			_glyph.offset = Vector2(0, 62)
			_label.text = text
		else:
			_glyph.visible = false
			_label.text = ("[%s]  " % key if key != "" else "") + text
		scale = Vector3.ONE * 0.6
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func hide_prompt() -> void:
		if _shown:
			_shown = false
			_for = null
			visible = false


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
