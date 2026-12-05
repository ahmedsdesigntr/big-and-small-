extends Node3D
## The choice after page 4: two doors rise in the greenhouse garden (Room 4), one on each side of the graves.
##   red, the Demon's door ("İBLİS"): straight to the ballroom (main.gd: story_choice "fight")
##   gold, the legendary weapons' door: the room's own Exit, on to the iron gallery and the study ("weapons")
## Each works like any exit: both players stand on its glowing floor and press Triangle together.
## rise(true): a short scene, the doors rise out of the ground with a rumble while the camera watches, then the game.
## rise(false): they are simply there (Room 4 started again after page 4).

signal finished                  ## the rise scene is over (main.gd puts its cameras back)
signal chosen(which: String)     ## "fight" or "weapons": a door was taken

const EXIT_SCENE := preload("res://scenes/parts/exit.tscn")
const ART := "res://scenes/story/art/ink_%s.png"
const FONT := "res://ui/fonts/EBGaramond.ttf"
const ARCH_X := 20.9             ## the arches stand at the back of the garden, facing the gate (-x)
const DOORS := {
	"fight": {"pad": Vector3(19, 0, -5.5), "color": Color(1.0, 0.22, 0.1), "stone": Color(0.2, 0.11, 0.1),
			"art": "demon", "title": ["İBLİS", "THE DEMON"], "sub": ["balo salonu", "the ballroom"]},
	"weapons": {"pad": Vector3(19, 0, 5.5), "color": Color(1.0, 0.78, 0.3), "stone": Color(0.55, 0.47, 0.34),
			"art": "scrolls", "title": ["EFSANEVİ SİLAHLAR", "THE LEGENDARY WEAPONS"], "sub": ["demir galeri · çalışma odası", "the iron gallery · the study"]},
}
const PORTAL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform sampler2D noise_tex : repeat_enable;
uniform float power = 1.0;
void fragment() {
	float t = TIME * 0.25;
	float n = texture(noise_tex, UV * vec2(1.0, 1.6) + vec2(t, -t * 1.3)).r;
	float n2 = texture(noise_tex, UV * 2.3 - vec2(t * 0.7, t)).r;
	float edge = smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x) * smoothstep(0.0, 0.08, UV.y) * smoothstep(1.0, 0.9, UV.y);
	float glow = (n * 0.6 + n2 * 0.6) * edge;
	ALBEDO = tint.rgb * (0.2 + glow * 1.1) * power;
	ALPHA = clamp(glow * 0.5 + 0.05 * edge, 0.0, 1.0) * power;
}
"""

var room: Node3D
var demon_door: Area3D           ## the new exit in front of the red door
var weapons_door: Area3D         ## the room's own Exit, in front of the gold door
var _arches := {}                ## which -> Node3D
var _done := false
var _ui: CanvasLayer
var _fade: ColorRect
var _sub: Label
var _cam: Camera3D
var _shake := 0.0
var _look := Vector3.ZERO


func _ready() -> void:
	name = "StoryDoors"
	process_mode = Node.PROCESS_MODE_ALWAYS
	weapons_door = room.get_node("Exit")
	weapons_door.message = Settings.t("chose_weapons")
	weapons_door.completed.connect(func() -> void: chosen.emit("weapons"))
	demon_door = EXIT_SCENE.instantiate()
	demon_door.name = "DemonDoor"
	demon_door.page_required = false
	demon_door.message = Settings.t("chose_fight")
	room.add_child.call_deferred(demon_door)
	demon_door.position = DOORS.fight.pad
	demon_door.completed.connect(func() -> void: chosen.emit("fight"))
	var noise := NoiseTexture2D.new()
	noise.seamless = true
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.02
	noise.noise = fnl
	for which in DOORS:
		_arches[which] = _build_arch(which, noise)
	_tint_pad(weapons_door, DOORS.weapons.color)
	_tint_pad(demon_door, DOORS.fight.color)


## The doors appear: with the short scene (after page 4) or at once (the room started again).
func rise(scene: bool) -> void:
	if not scene:
		for which in _arches:
			_arches[which].position.y = 0.0
			_arches[which].get_node("Light").light_energy = 4.0
		finished.emit()
		return
	_build_ui()
	_freeze(true)
	var kaya: Node3D = room.get_node("Kaya")
	var lira: Node3D = room.get_node("Lira")
	kaya.global_position = Vector3(17.6, 0, 0)
	kaya.rotation = Vector3(0, -PI / 2, 0)                 # toward the graves and the doors
	lira.global_position = Vector3(17.2, 5.4, -1.6)          # over his shoulder, between him and the red door
	lira.rotation = Vector3(0, -PI / 2, 0)
	_cam = Camera3D.new()
	_cam.set_cull_mask_value(2, false)   # like the rooms' own cameras: layer 2 is the front wall only the players' cameras see
	room.add_child(_cam)
	_cam.current = true
	_cam.fov = 60.0
	_cam.global_position = Vector3(10.0, 9.6, 0.8)           # high in the room, over the garden gate: both doors along the back
	_look = Vector3(20.4, 4.0, 0.0)
	_cam.look_at(_look)
	create_tween().tween_property(_cam, "global_position", Vector3(10.9, 9.2, 0.5), 3.4).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.3)
	Sound.play("crack_floor_collapse", -4.0)
	_shake = 1.6
	var order := ["fight", "weapons"]
	for k in order.size():
		var which: String = order[k]
		var arch: Node3D = _arches[which]
		var t := create_tween()
		t.tween_interval(0.15 + k * 0.35)
		t.tween_property(arch, "position:y", 0.0, 1.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(arch.get_node("Light"), "light_energy", 4.0, 1.3)
		t.tween_callback(func() -> void:
			Sound.play("ground_slam", -10.0)
			arch.get_node("Sparks").emitting = true)
	if await _wait(1.9):
		return
	_sub.text = Settings.t("doors_hint")
	_sub.visible = true
	if await _wait(2.4):
		return
	_end()


## Ends the rise scene at once, the doors standing (tests).
func end(_which := "") -> void:
	if _done:
		return
	_done = true
	for which in _arches:
		_arches[which].position.y = 0.0
	_cleanup()
	finished.emit()


func _end() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25)
	await t.finished
	_cleanup()
	finished.emit()
	var out := create_tween()
	out.tween_property(_fade, "color:a", 0.0, 0.3)
	await out.finished
	if is_instance_valid(_ui):
		_ui.queue_free()


func _cleanup() -> void:
	_freeze(false)
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(_sub):
		_sub.visible = false
	if is_instance_valid(_ui) and _fade.color.a < 0.5:
		_ui.queue_free()


func _input(event: InputEvent) -> void:
	if _done or _ui == null:
		return
	var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_A]) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE])
	if skip:
		get_viewport().set_input_as_handled()
		for which in _arches:
			_arches[which].position.y = 0.0
		_end()


func _process(delta: float) -> void:
	if not is_instance_valid(_cam):
		return
	var jitter := Vector3.ZERO
	if _shake > 0.0:
		_shake -= delta
		jitter = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.1 * minf(_shake, 1.0)
		if Settings.reduce_motion:
			jitter *= 0.25
	_cam.look_at(_look + jitter)


func _wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return _done


## The players stop reading the controllers meanwhile.
func _freeze(on: bool) -> void:
	for who in ["Kaya", "Lira"]:
		var body: CharacterBody3D = room.get_node(who)
		body.set_physics_process(not on)
		body.set_process_unhandled_input(not on)
		body.velocity = Vector3.ZERO
		var animator: Node = body.get_node_or_null("Animator")
		if animator:
			animator.set_process(not on)
			animator.set_physics_process(not on)


# ---------------------------------------------------------------- building the doors

func _build_arch(which: String, noise: Texture2D) -> Node3D:
	var d: Dictionary = DOORS[which]
	var color: Color = d.color
	var arch := Node3D.new()
	arch.name = "Door_" + which
	add_child(arch)
	arch.global_position = Vector3(ARCH_X, -9.5, d.pad.z)   # under the ground until it rises
	arch.rotation.y = -PI / 2                               # faces the gate (-x)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = d.stone
	stone.roughness = 0.85
	stone.emission_enabled = true
	stone.emission = color
	stone.emission_energy_multiplier = 0.35
	for side in [-1, 1]:                                     # posts (local x = across the door)
		_box(arch, Vector3(0.75, 7.4, 0.9), Vector3(side * 2.25, 3.7, 0), stone)
	_box(arch, Vector3(5.4, 0.9, 1.0), Vector3(0, 7.85, 0), stone)   # lintel
	_box(arch, Vector3(6.0, 0.25, 1.2), Vector3(0, 0.12, 0), stone)  # threshold
	var portal := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(3.75, 7.3)
	portal.mesh = quad
	portal.position = Vector3(0, 3.75, 0)
	var shader := Shader.new()
	shader.code = PORTAL_SHADER
	var pm := ShaderMaterial.new()
	pm.shader = shader
	pm.set_shader_parameter("tint", color)
	pm.set_shader_parameter("noise_tex", noise)
	portal.material_override = pm
	arch.add_child(portal)
	var emblem := Sprite3D.new()                           # the page's drawing glowing inside the door
	emblem.texture = load(ART % d.art)
	emblem.pixel_size = 2.9 / 900.0
	emblem.position = Vector3(0, 4.1, 0.05)
	emblem.shaded = false
	emblem.modulate = Color(color.r * 6.0, color.g * 6.0, color.b * 6.0, 1.0)
	arch.add_child(emblem)
	var en := 1 if Settings.language == "en" else 0
	var title := _label(d.title[en], 150 if d.title[en].length() < 10 else 92, Vector3(0, 8.05, 0.56), color)
	arch.add_child(title)
	var sub := _label(d.sub[en], 70, Vector3(0, 7.55, 0.56), Color(1, 0.95, 0.85))
	arch.add_child(sub)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = color
	light.light_energy = 0.0
	light.omni_range = 9.0
	light.position = Vector3(0, 3.5, 1.4)
	arch.add_child(light)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.emitting = false
	sparks.amount = 60
	sparks.lifetime = 2.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(1.8, 3.4, 0.3)
	sparks.position = Vector3(0, 3.7, 0.4)
	sparks.direction = Vector3(0, 1, 0)
	sparks.spread = 25.0
	sparks.gravity = Vector3(0, 0.6, 0)
	sparks.initial_velocity_min = 0.3
	sparks.initial_velocity_max = 1.2
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.2
	var dot := SphereMesh.new()
	dot.radius = 0.04
	dot.height = 0.08
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.albedo_color = color
	dm.emission_enabled = true
	dm.emission = color
	dm.emission_energy_multiplier = 3.0
	dot.material = dm
	sparks.mesh = dot
	arch.add_child(sparks)
	return arch


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	m.material_override = mat
	parent.add_child(m)


func _label(text: String, size: int, pos: Vector3, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(FONT)
	l.font_size = size
	l.pixel_size = 0.006
	l.position = pos
	l.modulate = color
	l.outline_size = 18
	l.outline_modulate = Color(0, 0, 0, 0.85)
	l.shaded = false
	return l


## The exit's floor glows in the door's colour.
func _tint_pad(exit: Node, color: Color) -> void:
	var glow := exit.get_node_or_null("Glow") as MeshInstance3D
	if glow == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.emission_enabled = true
	m.emission = color
	glow.material_override = m


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 90
		if not top:
			bar.offset_top = -90
		_ui.add_child(bar)
	_sub = Label.new()
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -820
	_sub.offset_right = 820
	_sub.offset_top = -210
	_sub.offset_bottom = -105
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.add_theme_font_size_override("font_size", 34)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	_ui.add_child(_sub)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
