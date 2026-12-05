extends StaticBody3D
## A crystal feeding the Demon's shield (room 7). Two kinds, each broken by one player only, and shaped
## so you can tell them apart at a glance (cyan = Lira, amber = Kaya, like their hearts and slots):
##   "lira"  a fairy crystal: three slim cyan-violet spires floating over a small rune stone, turning
##           slowly, sparkles around them, the Light Wand's picture above. Lira breaks it: Square next to
##           it, or her light (spark or Light Wand).
##   "kaya"  a giant's crystal: a heavy rock boulder sunk in the floor, thick amber shards bursting out of
##           it, embers in its cracks, the Steel Gloves' picture above. Kaya breaks it: ground pound,
##           punch, or Square next to it.
## The wrong player's hit glances off: it flares, rings, and a card says who can break it (once each).
## Sends toggled(true) when broken; shield.gd draws its energy line to the shield.
## Callers: kaya.gd (pound, punch), fairy_bolt.gd, try_use() (Square); tests may call smash() directly.

signal toggled(on: bool)

const CYAN := Color(0.55, 0.92, 1.0)
const VIOLET := Color(0.78, 0.55, 1.0)
const AMBER := Color(1.0, 0.62, 0.22)
const STONE := Color(0.27, 0.24, 0.24)

@export_enum("lira", "kaya") var breaker := "lira"

var broken := false
var _look: Node3D
var _spin: Node3D
var _mats: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _told := {}                   ## player -> already told who breaks this one


func _ready() -> void:
	add_to_group("usable")
	add_to_group("smashable")
	add_to_group("crystal")
	var old := get_node_or_null("BodyMesh")
	if old:
		old.visible = false   # the old purple box
	_look = Node3D.new()
	add_child(_look)
	if breaker == "kaya":
		_build_giant()
	else:
		_build_fairy()
	_add_emblem()


func color() -> Color:
	return AMBER if breaker == "kaya" else CYAN


## Square next to it: breaks it if this player is its breaker.
func try_use(player: Node3D) -> void:
	if player.global_position.distance_to(global_position) < (3.2 if breaker == "kaya" else 2.0):
		hit_by(player)


## A hit from this player (pound, punch, light, Square): breaks it, or glances off.
func hit_by(player: Node) -> void:
	if broken or player == null:
		return
	var is_kaya: bool = player.get("can_push_heavy") == true
	if is_kaya == (breaker == "kaya"):
		smash()
	else:
		_glance(player)


func smash() -> void:
	if broken:
		return
	broken = true
	Sound.play_at("crystal_break", global_position)
	var at := global_position + Vector3.UP * (1.0 if breaker == "kaya" else 1.6)
	AttackFx.impact(get_parent(), at, Vector3.UP, color(), 4.0, true)
	AttackFx.cast_burst(get_parent(), at, Vector3.UP, color().lerp(Color.WHITE, 0.4), 3.0)
	toggled.emit(true)
	hide()
	collision_layer = 0


## The wrong player: it flares and rings, and the card says who can break it (once per player).
func _glance(player: Node) -> void:
	Sound.play_at("crystal_shield_hit", global_position, -4.0)
	_flare()
	if not _told.has(player):
		_told[player] = true
		get_tree().call_group("hud", "show_card", Settings.t("crystal_for_lira" if breaker == "lira" else "crystal_for_kaya"))


func _flare() -> void:
	var t := create_tween()
	t.tween_method(func(v: float) -> void:
		for m in _mats:
			m.set_shader_parameter("power", v), 1.0, 0.0, 0.5)


func _process(delta: float) -> void:
	if _spin:
		_spin.rotate_y(delta * 0.6)
		_spin.position.y = 1.55 + 0.12 * sin(Time.get_ticks_msec() * 0.002)
	if _light:
		_light.light_energy = 1.2 + 0.3 * sin(Time.get_ticks_msec() * 0.003)


# --- the fairy crystal ---------------------------------------------------------------------------

func _build_fairy() -> void:
	# a small round rune stone it floats over
	var stone := _metal(Color(0.32, 0.3, 0.36), CYAN, 0.1, 0.8)
	_look.add_child(_mesh(_cylinder(0.55, 0.65, 0.3), stone, Vector3(0, 0.15, 0)))
	_look.add_child(_mesh(_torus(0.5, 0.58), _crystal(CYAN, 0.5), Vector3(0, 0.32, 0)))
	# three slim spires, the middle one tall, the others leaning out a little
	_spin = Node3D.new()
	_look.add_child(_spin)
	var spires := [[Vector3.ZERO, 0.0, 1.5, CYAN], [Vector3(0.28, -0.25, 0.05), 0.35, 0.95, VIOLET],
			[Vector3(-0.24, -0.3, -0.12), -0.4, 0.85, CYAN]]
	for sp in spires:
		var gem := _mesh(_gem(0.16, sp[2]), _crystal(sp[3], 0.75), sp[0])
		gem.rotation = Vector3(0, 0, sp[1])
		_spin.add_child(gem)
	_spin.add_child(_sparkles(CYAN, 0.7))
	_light = _make_light(CYAN, 6.0)
	_light.position = Vector3(0, 1.6, 0)
	_look.add_child(_light)


# --- the giant's crystal -------------------------------------------------------------------------

func _build_giant() -> void:
	var rock := _metal(STONE, AMBER, 0.0, 0.95)
	# a heavy boulder: a few rough lumps sunk in the floor
	var lumps := [[Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 1.15), Vector3(0.2, 0.3, 0.1)],
			[Vector3(0.55, 0.3, 0.35), Vector3(0.8, 0.6, 0.75), Vector3(-0.1, 1.3, 0.2)],
			[Vector3(-0.55, 0.28, -0.3), Vector3(0.85, 0.55, 0.8), Vector3(0.15, 2.4, -0.1)],
			[Vector3(0.1, 0.25, -0.65), Vector3(0.7, 0.5, 0.6), Vector3(-0.2, 4.0, 0.15)]]
	for l in lumps:
		var lump := _mesh(_rough(0.5), rock, l[0])
		lump.scale = l[1]
		lump.rotation = l[2]
		_look.add_child(lump)
	# thick amber shards bursting out of it at angles
	var shards := [[Vector3(0, 0.95, 0), Vector3.ZERO, 1.5, 0.32], [Vector3(0.45, 0.75, 0.2), Vector3(0.3, 0, -0.55), 1.0, 0.25],
			[Vector3(-0.45, 0.7, -0.15), Vector3(-0.2, 0, 0.6), 1.1, 0.26], [Vector3(0.1, 0.65, -0.5), Vector3(-0.6, 0, -0.1), 0.8, 0.22],
			[Vector3(-0.15, 0.6, 0.5), Vector3(0.55, 0, 0.2), 0.75, 0.2]]
	for sh in shards:
		var shard := _mesh(_gem(sh[3], sh[2]), _crystal(AMBER, 0.85), sh[0])
		shard.rotation = sh[1]
		_look.add_child(shard)
	# embers rising out of its cracks
	var embers := _sparkles(AMBER, 0.8)
	embers.position = Vector3(0, 0.8, 0)
	(embers.process_material as ParticleProcessMaterial).gravity = Vector3(0, 0.8, 0)
	_look.add_child(embers)
	_light = _make_light(AMBER, 7.0)
	_light.position = Vector3(0, 1.4, 0)
	_look.add_child(_light)
	var shape := get_node_or_null("BodyShape") as CollisionShape3D
	if shape:   # the boulder is wider and lower than the old box
		var box := BoxShape3D.new()
		box.size = Vector3(1.8, 1.6, 1.6)
		shape.shape = box
		shape.position = Vector3(0, 0.8, 0)


## Who breaks it: the Steel Gloves or the Light Wand picture floating above it.
func _add_emblem() -> void:
	var sprite := Sprite3D.new()
	sprite.texture = load("res://ui/icons/stone_fist.png" if breaker == "kaya" else "res://ui/icons/light_staff.png")
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = 0.004
	sprite.shaded = false
	sprite.modulate = Color(1, 1, 1, 0.9)
	var y := 3.0 if breaker == "kaya" else 2.9
	sprite.position = Vector3(0, y, 0)
	_look.add_child(sprite)
	var t := sprite.create_tween().set_loops()
	t.tween_property(sprite, "position:y", y + 0.2, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(sprite, "position:y", y, 1.2).set_trans(Tween.TRANS_SINE)


# --- building blocks (the same shaders as the weapons) -------------------------------------------

func _crystal(c: Color, alpha: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/parts/fx/crystal.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("base_alpha", alpha)
	_mats.append(m)
	return m


func _metal(albedo: Color, rim: Color, metallic: float, roughness: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scenes/parts/fx/weapon_metal.gdshader")
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("metallic", metallic)
	m.set_shader_parameter("roughness", roughness)
	m.set_shader_parameter("rim_strength", 0.35)
	_mats.append(m)
	return m


func _mesh(m: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	return mi


func _gem(r: float, h: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 6
	m.rings = 2
	return m


## A rough rock lump: a sphere with very few faces.
func _rough(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 7
	m.rings = 4
	return m


func _cylinder(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m


func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	return m


func _make_light(c: Color, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = reach
	l.light_energy = 1.2
	return l


func _sparkles(c: Color, radius: float) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = radius
	m.gravity = Vector3(0, 0.3, 0)
	m.scale_min = 0.5
	m.scale_max = 1.0
	m.color_ramp = AttackFx.fade_ramp(c)
	var p := GPUParticles3D.new()
	p.amount = 20
	p.lifetime = 1.6
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(c, 0.16)
	p.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	return p
