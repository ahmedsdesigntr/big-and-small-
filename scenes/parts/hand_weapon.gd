extends Node3D
## A legendary weapon in a player's hand, from the secret scrolls (story page 4):
##   "punch"  the old Giant King's Steel Gloves: steel fists over both of Kaya's hands
##   "bolt"   the Fairy Queen's Light Wand: a staff with a glowing crystal in Lira's right hand
## Follows the hand bones every frame. The wand stands upright in her hand, and points ahead along her
## arm while she casts (arm_swing.gd). player.gd makes it with make() and shows it while equipped.
# shortcut: built from simple meshes; Murat's weapon models can replace _glove() / _wand().

const GOLD := Color(0.85, 0.66, 0.25)
const STEEL := Color(0.78, 0.8, 0.86)
const LIGHT := Color(0.55, 0.92, 1.0)
const FIST_REACH := 0.075         ## the middle of a fist: this share of the height past the wrist

var _sk: Skeleton3D
var _swing: Node                  ## arm_swing.gd on the same skeleton
var _height := 1.0                ## the character's height in metres: sizes are a share of it
var _pieces := []                 ## see _add()


## kind "punch" or "bolt"; skeleton of the player's model; height of the player in metres.
static func make(kind: String, sk: Skeleton3D, swing: Node, height: float) -> Node3D:
	var w: Node3D = load("res://scenes/parts/hand_weapon.gd").new()
	w._sk = sk
	w._swing = swing
	w._height = height
	if kind == "punch":
		for side in ["L", "R"]:
			w._add(w._glove(), side, false)
	else:
		w._add(w._wand(), "R", true)
	return w


func _ready() -> void:
	top_level = true


## The piece rides a BoneAttachment3D on the hand bone (it follows the final pose, arm_swing.gd included).
func _add(piece: Node3D, side: String, upright: bool) -> void:
	var att := BoneAttachment3D.new()
	att.bone_name = "hand_" + side
	_sk.add_child(att)
	add_child(piece)
	# [node, the hand's attachment, upright?, how far past the wrist its middle sits (share of height)]
	_pieces.append([piece, att, upright, 0.0 if upright else FIST_REACH])


func _exit_tree() -> void:
	for p in _pieces:
		if is_instance_valid(p[1]):
			p[1].queue_free()


func _process(_delta: float) -> void:
	for p in _pieces:
		var piece: Node3D = p[0]
		var att: BoneAttachment3D = p[1]
		if not is_instance_valid(att):
			continue
		att.visible = visible
		var along := att.global_basis.y.normalized()   # the hand bone runs from the wrist to the fingers
		var dir := along
		if p[2] and not (_swing and _swing.is_swinging()):
			dir = Vector3.UP   # the wand stands upright in her hand until she casts
		piece.global_transform = Transform3D(_basis_y(dir), att.global_position + along * float(p[3]) * _height)


## A basis whose Y axis is `y` (the weapons are built along +Y).
func _basis_y(y: Vector3) -> Basis:
	var side := y.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = y.cross(Vector3.RIGHT)
	side = side.normalized()
	return Basis(side, y, side.cross(y).normalized())


func _glove() -> Node3D:
	var g := Node3D.new()
	var s := _height
	g.add_child(_mesh(_sphere(0.115 * s), STEEL, 0.35, Vector3.ZERO))                   # the steel fist
	g.add_child(_mesh(_cylinder(0.08 * s, 0.07 * s), GOLD, 0.35, Vector3(0, -0.1 * s, 0)))   # gold cuff
	for k in 4:   # gold knuckle studs around the fist
		var a := TAU * k / 4.0
		g.add_child(_mesh(_sphere(0.03 * s), GOLD, 0.35, Vector3(cos(a), 0.8, sin(a)) * 0.1 * s))
	return g


func _wand() -> Node3D:
	var w := Node3D.new()
	var s := _height
	w.add_child(_mesh(_cylinder(0.022 * s, 0.75 * s), Color(0.52, 0.34, 0.2), 0.0, Vector3(0, 0.2 * s, 0)))
	w.add_child(_mesh(_cylinder(0.034 * s, 0.035 * s), GOLD, 0.8, Vector3(0, 0.56 * s, 0)))
	var crystal := _mesh(_sphere(0.06 * s), LIGHT, 0.0, Vector3(0, 0.62 * s, 0))
	var mat: StandardMaterial3D = crystal.mesh.material
	mat.emission_enabled = true
	mat.emission = LIGHT
	mat.emission_energy_multiplier = 3.0
	w.add_child(crystal)
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.omni_range = 1.2 * s
	light.light_energy = 0.8
	light.position = Vector3(0, 0.62 * s, 0)
	w.add_child(light)
	return w


func _mesh(m: PrimitiveMesh, color: Color, metal: float, at: Vector3) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metal
	mat.roughness = 0.35
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	return mi


func _sphere(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	return m


func _cylinder(r: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	return m
