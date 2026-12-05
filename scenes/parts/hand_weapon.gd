extends Node3D
## A legendary weapon in a player's hand, from the secret scrolls (story page 4):
##   "punch"  the old Giant King's Steel Gloves: armoured fists over both of Kaya's hands, a gold cuff
##            with three amber rune stones, engravings that light up when he strikes
##   "bolt"   the Fairy Queen's Light Wand: a dark wood staff wound with gold wire, three gold claws
##            holding a glowing crystal, a slow halo and sparkles around it
## The look follows Muraad's spirit effects (fresnel rims, glow, additive sparkles): fx/weapon_metal and
## fx/crystal shaders. Each piece rides a BoneAttachment3D on the hand bone; the wand stands upright in
## her hand and points ahead along her arm while she casts. flare() lights the weapon up on a hit, and a
## trail of light follows the fist / crystal during a swing (arm_swing.gd).
## player.gd makes it with make() and shows it while equipped.

const METAL := preload("res://scenes/parts/fx/weapon_metal.gdshader")
const CRYSTAL := preload("res://scenes/parts/fx/crystal.gdshader")
const STEEL := Color(0.74, 0.77, 0.84)
const GOLD := Color(0.86, 0.64, 0.24)
const WOOD := Color(0.33, 0.2, 0.12)
const AMBER := Color(1.0, 0.62, 0.22)
const LIGHT := Color(0.55, 0.92, 1.0)
const FIST_REACH := 0.075         ## the middle of a fist: this share of the height past the wrist

var kind := ""
var _sk: Skeleton3D
var _swing: Node                  ## arm_swing.gd on the same skeleton
var _height := 1.0                ## the character's height in metres: sizes are a share of it
var _pieces := []                 ## see _add()
var _mats: Array[ShaderMaterial] = []   ## every shader material: flare() raises their `power`
var _lights: Array[OmniLight3D] = []
var _flare: Tween


## what "punch" or "bolt"; skeleton of the player's model; height of the player in metres.
static func make(what: String, sk: Skeleton3D, swing: Node, height: float) -> Node3D:
	var w: Node3D = load("res://scenes/parts/hand_weapon.gd").new()
	w.kind = what
	w._sk = sk
	w._swing = swing
	w._height = height
	if what == "punch":
		for side in ["L", "R"]:
			w._add(w._glove(), side, false, AMBER)
	else:
		w._add(w._wand(), "R", true, LIGHT)
	return w


func _ready() -> void:
	top_level = true


## The weapon lights up for a moment (a hit or a cast).
func flare() -> void:
	if _flare:
		_flare.kill()
	_flare = create_tween()
	_flare.tween_method(_set_power, 1.0, 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _set_power(p: float) -> void:
	for m in _mats:
		m.set_shader_parameter("power", p)
	for l in _lights:
		l.light_energy = 0.6 + p * 3.0


## Where this side's weapon strikes from now (the fist, or the crystal at the wand's tip).
func tip(side := "R") -> Vector3:
	for p in _pieces:
		if p[4] == side:
			return (p[0] as Node3D).to_global(p[5])
	if _pieces.is_empty():
		return global_position
	return (_pieces[0][0] as Node3D).to_global(_pieces[0][5])


## The piece rides a BoneAttachment3D on the hand bone (it follows the final pose, arm_swing.gd included).
func _add(piece: Node3D, side: String, upright: bool, trail_color: Color) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_" + side
	_sk.add_child(att)
	add_child(piece)
	var tip_at := Vector3(0, 0.74 * _height, 0) if upright else Vector3.ZERO
	var trail := _trail(trail_color)
	add_child(trail)
	# [node, the hand's attachment, upright?, how far past the wrist its middle sits (share of height),
	#  side, the striking point in the piece's own space, its trail]
	_pieces.append([piece, att, upright, 0.0 if upright else FIST_REACH, side, tip_at, trail])


func _exit_tree() -> void:
	for p in _pieces:
		if is_instance_valid(p[1]):
			p[1].queue_free()


func _process(_delta: float) -> void:
	var swinging: bool = _swing != null and _swing.is_swinging()
	for p in _pieces:
		var piece: Node3D = p[0]
		var att: BoneAttachment3D = p[1]
		if not is_instance_valid(att):
			continue
		var along := att.global_basis.y.normalized()   # the hand bone runs from the wrist to the fingers
		var dir := along
		if p[2] and not swinging:
			dir = Vector3.UP   # the wand stands upright in her hand until she casts
		piece.global_transform = Transform3D(_basis_y(dir), att.global_position + along * float(p[3]) * _height)
		var trail: GPUParticles3D = p[6]
		trail.global_position = piece.to_global(p[5])
		trail.emitting = visible and swinging and _swing.side() == p[4]


## A basis whose Y axis is `y` (the weapons are built along +Y).
func _basis_y(y: Vector3) -> Basis:
	var side := y.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = y.cross(Vector3.RIGHT)
	side = side.normalized()
	return Basis(side, y, side.cross(y).normalized())


# --- the Steel Gloves ---------------------------------------------------------------------------

func _glove() -> Node3D:
	var g := Node3D.new()
	var s := _height
	var steel := _metal(STEEL, GOLD, 0.55, 0.28, 1.0)
	var gold := _metal(GOLD, AMBER, 0.75, 0.25, 0.0)
	# the armoured fist: a rounded block, a little flat front to back
	g.add_child(_mesh(_sphere(0.11 * s), steel, Vector3.ZERO, Vector3(1.05, 1.0, 0.85)))
	# a ridge of four knuckle plates over the front of the fist
	for k in 4:
		var a := lerpf(-0.75, 0.75, k / 3.0)
		var plate := _mesh(_capsule(0.028 * s, 0.09 * s), steel, Vector3(sin(a) * 0.1 * s, 0.075 * s, cos(a) * 0.08 * s))
		plate.rotation = Vector3(PI / 2.0, a, 0)
		g.add_child(plate)
	# the cuff: steel, a gold rim at each end, three amber rune stones around it
	g.add_child(_mesh(_cylinder(0.085 * s, 0.095 * s, 0.1 * s), steel, Vector3(0, -0.12 * s, 0)))
	for y in [-0.075, -0.165]:
		g.add_child(_mesh(_torus(0.08 * s, 0.1 * s), gold, Vector3(0, y * s, 0)))
	for k in 3:
		var a := TAU * k / 3.0
		var gem := _mesh(_gem(0.02 * s, 0.045 * s), _crystal(AMBER, 0.6), Vector3(cos(a), 0, sin(a)) * 0.096 * s + Vector3(0, -0.12 * s, 0))
		gem.rotation = Vector3(0, -a, PI / 2.0)
		g.add_child(gem)
	var light := OmniLight3D.new()
	light.light_color = AMBER
	light.omni_range = 0.6 * s
	light.light_energy = 0.6
	g.add_child(light)
	_lights.append(light)
	return g


# --- the Light Wand -----------------------------------------------------------------------------

func _wand() -> Node3D:
	var w := Node3D.new()
	var s := _height
	var wood := _metal(WOOD, LIGHT, 0.0, 0.7, 0.0)
	var gold := _metal(GOLD, LIGHT, 0.8, 0.25, 0.0)
	# the shaft, a little thicker toward the head, with a gold foot
	w.add_child(_mesh(_cylinder(0.016 * s, 0.022 * s, 0.82 * s), wood, Vector3(0, 0.24 * s, 0)))
	w.add_child(_mesh(_sphere(0.026 * s), gold, Vector3(0, -0.17 * s, 0)))
	# gold wire wound up the shaft
	for k in 26:
		var t := k / 25.0
		var a := t * TAU * 3.0
		var r := lerpf(0.018, 0.024, t) * s
		w.add_child(_mesh(_sphere(0.008 * s), gold, Vector3(cos(a) * r, lerpf(0.02, 0.5, t) * s, sin(a) * r)))
	# the head: a gold collar, three claws curling up around the crystal
	w.add_child(_mesh(_torus(0.02 * s, 0.034 * s), gold, Vector3(0, 0.63 * s, 0)))
	for k in 3:
		var a := TAU * k / 3.0
		var claw := _mesh(_capsule(0.008 * s, 0.11 * s), gold, Vector3(cos(a) * 0.03 * s, 0.7 * s, sin(a) * 0.03 * s))
		claw.rotation = Vector3(0, -a, 0.35)
		w.add_child(claw)
	# the crystal, a slow halo around it, sparkles and its light
	w.add_child(_mesh(_gem(0.045 * s, 0.17 * s), _crystal(LIGHT, 0.55), Vector3(0, 0.74 * s, 0)))
	var halo := _mesh(_torus(0.075 * s, 0.082 * s), _crystal(LIGHT, 0.35), Vector3(0, 0.74 * s, 0))
	halo.rotation = Vector3(0.5, 0, 0.3)
	w.add_child(halo)
	var sparkles := _sparkles(LIGHT, 0.12 * s)
	sparkles.position = Vector3(0, 0.74 * s, 0)
	w.add_child(sparkles)
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.omni_range = 1.4 * s
	light.light_energy = 0.6
	light.position = Vector3(0, 0.74 * s, 0)
	w.add_child(light)
	_lights.append(light)
	_spin(halo)
	return w


## The halo turns slowly around the crystal.
func _spin(halo: Node3D) -> void:
	var t := halo.create_tween().set_loops()
	t.tween_property(halo, "rotation:y", TAU, 3.0).from(0.0)


# --- building blocks ----------------------------------------------------------------------------

func _metal(albedo: Color, rim: Color, metallic: float, roughness: float, engrave: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = METAL
	m.set_shader_parameter("albedo", albedo)
	m.set_shader_parameter("rim_color", rim)
	m.set_shader_parameter("metallic", metallic)
	m.set_shader_parameter("roughness", roughness)
	m.set_shader_parameter("engrave", engrave)
	_mats.append(m)
	return m


func _crystal(color: Color, alpha: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CRYSTAL
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("base_alpha", alpha)
	_mats.append(m)
	return m


func _mesh(m: Mesh, mat: Material, at: Vector3, scale_by := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = at
	mi.scale = scale_by
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


## A cut gem: a sphere with only a few faces is a double pyramid.
func _gem(r: float, h: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = h
	m.radial_segments = 6
	m.rings = 2
	return m


func _cylinder(bottom: float, top: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	return m


func _capsule(r: float, h: float) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = h
	return m


func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	return m


## Sparkles drifting around the crystal.
func _sparkles(color: Color, radius: float) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	m.emission_sphere_radius = radius
	m.gravity = Vector3(0, radius * 0.6, 0)
	m.scale_min = 0.4
	m.scale_max = 1.0
	m.color_ramp = AttackFx.fade_ramp(color)
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 1.2
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(color, radius * 0.35)
	p.visibility_aabb = AABB(Vector3.ONE * -radius * 3.0, Vector3.ONE * radius * 6.0)
	return p


## A streak of light left behind the fist / crystal while it swings (world space, so it trails).
func _trail(color: Color) -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.gravity = Vector3.ZERO
	m.scale_min = 0.6
	m.scale_max = 1.0
	m.color_ramp = AttackFx.fade_ramp(color)
	m.scale_curve = AttackFx.shrink_curve()
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.22
	p.local_coords = false
	p.emitting = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(color, 0.12 * _height)
	p.visibility_aabb = AABB(Vector3.ONE * -_height, Vector3.ONE * _height * 2.0)
	p.top_level = true
	return p
