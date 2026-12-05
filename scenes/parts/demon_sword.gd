extends StaticBody3D
## The Demon's sword stuck in the floor (fury phase, demon.gd): a long blade from where it struck up to
## his glowing heart. Lira runs up it; Kaya holds it down at the bottom with Circle (it is in the group
## "iron_gate", so kaya.gd brace() / stop_bracing() work on it like on a gate), and while he holds it the
## Demon can't pull it out. demon.gd builds it with setup() and frees it when he pulls it out.
## Look: a dark steel blade with bright edges, a red rune channel glowing down its middle, a gold
## crossguard, grip and pommel at the top (in his hand); dust and sparks burst where it pierces the floor.
## While Kaya holds it the runes burn brighter.

const WIDTH := 1.8            ## wide enough for Lira to run up
const THICK := 0.5
const GRIP_REACH := 3.5       ## metres from where it pierces the floor that Kaya can grab it

var base: Vector3             ## where it pierces the floor
var top: Vector3              ## the end near his heart
var held := false
var _runes: ShaderMaterial
var _bar_mat: ShaderMaterial
var _label: Label3D
var _look: Node3D              ## everything you see of it (shake() moves this, not the body)


func _ready() -> void:
	add_to_group("iron_gate")
	add_to_group("camera_pass")   # the cameras look past it
	collision_layer = 1           # bodies walk on it
	collision_mask = 0


## Lays the blade from `from` (on the floor) up to `to`, its flat top running along that line.
func setup(from: Vector3, to: Vector3) -> void:
	base = from
	top = to
	var length := from.distance_to(to)
	var b := Basis.looking_at((to - from).normalized(), Vector3.UP)
	global_transform = Transform3D(b, (from + to) * 0.5 - b.y * THICK * 0.5)
	var box := BoxShape3D.new()
	box.size = Vector3(WIDTH, THICK, length)
	var shape := CollisionShape3D.new()
	shape.shape = box
	add_child(shape)
	_look = Node3D.new()
	add_child(_look)
	_build_look(length)
	_build_timer()
	AttackFx.impact(get_parent(), from + Vector3.UP * 0.3, Vector3.UP, Color(0.75, 0.68, 0.58), 4.0, true)


## The blade along local -Z (from the floor at +length/2 to his hand at -length/2), built from
## simple meshes with the weapons' shaders (fx/weapon_metal, fx/crystal).
func _build_look(length: float) -> void:
	var steel := _metal(Color(0.22, 0.23, 0.27), Color(1.0, 0.25, 0.18), 0.8, 0.3)
	var edge := _metal(Color(0.7, 0.72, 0.78), Color(1.0, 0.4, 0.3), 0.9, 0.15)
	var gold := _metal(Color(0.72, 0.52, 0.2), Color(1.0, 0.3, 0.2), 0.8, 0.25)
	_runes = ShaderMaterial.new()
	_runes.shader = preload("res://scenes/parts/fx/crystal.gdshader")
	_runes.set_shader_parameter("color", Color(1.0, 0.2, 0.12))
	_runes.set_shader_parameter("base_alpha", 0.8)
	_look.add_child(_box(Vector3(WIDTH * 0.8, THICK, length), steel, Vector3.ZERO))                  # the flat
	for x in [-1.0, 1.0]:                                                                       # the edges
		_look.add_child(_box(Vector3(WIDTH * 0.14, THICK * 0.6, length), edge, Vector3(x * WIDTH * 0.45, 0, 0)))
	_look.add_child(_box(Vector3(WIDTH * 0.12, 0.04, length * 0.92), _runes, Vector3(0, THICK * 0.5 + 0.02, 0)))   # rune channel
	var tip := PrismMesh.new()                                                                  # the point, in the floor
	tip.size = Vector3(WIDTH * 0.9, 1.6, THICK)
	var tip_mi := _mesh(tip, edge, Vector3(0, 0, length * 0.5 + 0.6))
	tip_mi.rotation = Vector3(-PI / 2.0, 0, 0)
	_look.add_child(tip_mi)
	var hilt := -length * 0.5
	_look.add_child(_box(Vector3(WIDTH * 2.6, 0.45, 0.5), gold, Vector3(0, 0, hilt)))                  # crossguard
	var grip := CylinderMesh.new()
	grip.top_radius = 0.18
	grip.bottom_radius = 0.2
	grip.height = 1.4
	var grip_mi := _mesh(grip, _metal(Color(0.2, 0.1, 0.08), Color(1.0, 0.3, 0.2), 0.1, 0.7), Vector3(0, 0, hilt - 0.95))
	grip_mi.rotation = Vector3(PI / 2.0, 0, 0)
	_look.add_child(grip_mi)
	var pommel := SphereMesh.new()
	pommel.radius = 0.3
	pommel.height = 0.6
	_look.add_child(_mesh(pommel, gold, Vector3(0, 0, hilt - 1.8)))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.25, 0.15)
	glow.omni_range = length * 0.6
	glow.light_energy = 1.0
	_look.add_child(glow)


## The bar and the word over the sword: how long until he pulls it out (1 -> 0), and whether Kaya holds it.
func show_timer(left: float, holding: bool) -> void:
	if _bar_mat == null:
		return
	_bar_mat.set_shader_parameter("fill", left)
	_bar_mat.set_shader_parameter("fill_color", Color(0.45, 0.9, 1.0) if holding else Color(1.0, 0.3, 0.2))
	_label.text = String(Settings.t("sword_pull" if holding else "sword_hold"))
	_label.modulate = Color(0.75, 0.95, 1.0) if holding else Color(1.0, 0.85, 0.5)


## The King tugs: the blade jolts and settles.
func shake() -> void:
	if _look == null:
		return
	var t := create_tween()
	for k in 4:
		t.tween_property(_look, "position", Vector3(randf_range(-0.12, 0.12), randf_range(0.0, 0.18), randf_range(-0.12, 0.12)), 0.04)
	t.tween_property(_look, "position", Vector3.ZERO, 0.08)


## Over the sword's foot, above Kaya's head: the bar and "Circle: HOLD!".
func _build_timer() -> void:
	var holder := Node3D.new()
	holder.top_level = true
	add_child(holder)
	holder.global_position = base + Vector3.UP * 6.4
	_bar_mat = ShaderMaterial.new()
	_bar_mat.shader = preload("res://scenes/parts/fx/grip_bar.gdshader")
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 0.32)
	var bar := MeshInstance3D.new()
	bar.mesh = quad
	bar.material_override = _bar_mat
	bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(bar)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 48
	_label.outline_size = 16
	_label.pixel_size = 0.005
	_label.position = Vector3.UP * 0.55
	holder.add_child(_label)
	show_timer(1.0, false)


func _process(_delta: float) -> void:
	if _runes:
		_runes.set_shader_parameter("power", 0.8 if held else 0.0)   # the runes burn while Kaya holds it


func _metal(albedo: Color, rim: Color, metallic: float, roughness: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/parts/fx/weapon_metal.gdshader")
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("metallic", metallic)
	m.set_shader_parameter("roughness", roughness)
	return m


func _box(size: Vector3, mat: Material, at: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, mat, at)


func _mesh(m: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	return mi


func can_brace(pos: Vector3) -> bool:
	return Vector2(pos.x - base.x, pos.z - base.z).length() <= GRIP_REACH


func hold() -> void:
	held = true


func release() -> void:
	held = false
