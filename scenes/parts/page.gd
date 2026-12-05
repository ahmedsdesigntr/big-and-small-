extends Area3D
## A torn page of the book: a player next to it presses Square (use) to take it.
## Tells the game (group "hud") which page it was; the game shows the old man's line.
## revealed_by: a cracked piece (e.g. the iron box) that hides the page until it is smashed.

signal taken

@export var number := 1
@export_multiline var text := ""
@export_multiline var text_en := ""   ## the same page in English (menu language); empty = the Turkish text
@export var revealed_by: NodePath

var is_taken := false
var _t := 0.0
@onready var _paper: Sprite3D = $Paper


## The page's text in the menu's language.
func shown_text() -> String:
	return text_en if Settings.language == "en" and text_en != "" else text


func _ready() -> void:
	add_to_group("usable")
	_show_piece()
	_make_glow()
	if not revealed_by.is_empty():
		hide()
		get_node(revealed_by).smashed.connect(show)


## The pickup is the parchment piece this page gives (main.gd picks the piece per game), cut out of its sheet.
func _show_piece() -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud == null or not hud.has_method("piece_for"):
		return
	var tex: Texture2D = load("res://ui/parchment/piece_%d.png" % hud.piece_for(number))
	_paper.texture = tex
	_paper.region_enabled = true
	_paper.region_rect = Rect2(tex.get_image().get_used_rect()).grow(4.0)


func _process(delta: float) -> void:
	_t += delta
	_paper.position.y = 0.9 + 0.08 * sin(_t * 2.0)       # a gentle float
	if _glow:
		_glow.light_energy = 1.1 + 0.5 * sin(_t * 2.6)   # a slow warm pulse, so it is seen across the room


var _glow: OmniLight3D

## A warm light and golden sparkles rising around the page, so players spot it from across the room.
func _make_glow() -> void:
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.78, 0.42)
	_glow.omni_range = 2.6
	_glow.position = Vector3(0, 0.9, 0)
	_glow.shadow_enabled = false
	add_child(_glow)
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 32
	tex.height = 32
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.15, 0.15)
	mesh.material = mat
	var sparks := CPUParticles3D.new()
	sparks.mesh = mesh
	sparks.amount = 24
	sparks.lifetime = 1.8
	sparks.position = Vector3(0, 0.55, 0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.45
	sparks.direction = Vector3.UP
	sparks.spread = 20.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.15
	sparks.initial_velocity_max = 0.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1.0, 0.85, 0.45, 0.0), Color(1.0, 0.85, 0.45, 1.0), Color(1.0, 0.7, 0.3, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	sparks.color_ramp = fade
	add_child(sparks)


func try_use(player: Node3D) -> void:
	if is_taken or not visible or not overlaps_body(player):
		return
	is_taken = true
	if player.has_method("play_press"):
		player.play_press()
	hide()
	set_deferred("monitoring", false)
	get_tree().call_group("hud", "page_found", number, shown_text())
	taken.emit()
