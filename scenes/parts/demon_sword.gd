extends StaticBody3D
## The Demon's sword stuck in the floor (fury phase, demon.gd): a long blade from where it struck up to
## his glowing heart. Lira runs up it; Kaya holds it down at the bottom with Circle (it is in the group
## "iron_gate", so kaya.gd brace() / stop_bracing() work on it like on a gate), and while he holds it the
## Demon can't pull it out. demon.gd builds it with setup() and frees it when he pulls it out.
## Look: a dark steel blade with bright edges, a red rune channel glowing down its middle, a gold
## crossguard, grip and pommel at the top (in his hand); dust and sparks burst where it pierces the floor.
## While Kaya holds it the runes burn brighter.
## Climbing: Lira grabs the blade when she touches it (player.gd `carrier` is the sword, like Kaya's
## shoulder) and goes up one hand-over-hand move per Cross (climb_step). Before every tug of the King
## the runes flash and the pad rumbles (warn()): she must hold Square to grip, or the tug shakes her off.
## Gripping, her hands are busy: no climbing. At the top (at_top) she is at his heart and hits it with L2.
## The final strike (TOGETHER): lie() lays it on the floor in front of the kneeling King; Kaya picks it
## up with Circle (it is still in "iron_gate") and carries it upright; demon.gd drives it into his heart.

const WIDTH := 1.8            ## wide enough for Lira to run up
const THICK := 0.5
const GRIP_REACH := 3.5       ## metres from where it pierces the floor that Kaya can grab it
const CLIMB_STEP := 1.3       ## metres up the blade for every Cross press
const CLIMB_REACH := 1.3      ## Lira this close to the blade grabs it
const CLIMB_REGRAB := 1.2     ## seconds after falling off before she grabs it again
const CARRY_SCALE := 0.5      ## the final strike: the sword Kaya carries is this size

var base: Vector3             ## where it pierces the floor
var top: Vector3              ## the end near his heart
var held := false
var _runes: ShaderMaterial
var _bar_mat: ShaderMaterial
var _label: Label3D
var _look: Node3D              ## everything you see of it (shake() moves this, not the body)
var climber: Node3D = null    ## Lira while she climbs it
var climb_at := 0.0           ## how far up the blade she is, in metres from the floor
var warning := false          ## a tug is coming: grip! (demon.gd warn())
var loose := false            ## the final strike: lying on the floor, for Kaya to pick up
var carried_by: Node3D = null ## Kaya carrying it to the heart
var _length := 0.0
var _regrab := 0.0
var _light: OmniLight3D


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
	_length = length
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
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.25, 0.15)
	_light.omni_range = length * 0.6
	_light.light_energy = 1.0
	_look.add_child(_light)


## The bar and the word over the sword: how long until he pulls it out (1 -> 0), and whether Kaya holds it.
func show_timer(left: float, holding: bool) -> void:
	if _bar_mat == null:
		return
	_bar_mat.set_shader_parameter("fill", left)
	_bar_mat.set_shader_parameter("fill_color", Color(0.45, 0.9, 1.0) if holding else Color(1.0, 0.3, 0.2))
	_label.text = String(Settings.t("sword_pull" if holding else "sword_hold"))
	_label.modulate = Color(0.75, 0.95, 1.0) if holding else Color(1.0, 0.85, 0.5)


## A tug is coming (demon.gd, a moment before it): the runes flare, the climber's pad rumbles.
func warn() -> void:
	warning = true
	if climber:
		Input.start_joy_vibration(climber.device, 0.3, 0.3, 0.2)
		Sound.play("crystal_shield_hit", -12.0)


## The King tugs: the blade jolts and settles; Lira, if she isn't gripping, is shaken off.
func shake() -> void:
	warning = false
	if climber and not gripping(climber):
		fall_off()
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
	if _runes and not loose and carried_by == null:
		var flare := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
		_runes.set_shader_parameter("power", 1.6 * flare if warning else (0.8 if held else 0.0))   # burn while held, flare before a tug


func _physics_process(delta: float) -> void:
	_regrab = maxf(_regrab - delta, 0.0)
	if loose or carried_by:
		return
	if climber:
		if not is_instance_valid(climber) or climber.dead or climber.carrier != self:
			climber = null
			return
		var to := _climb_point(climb_at)
		climber.global_position = climber.global_position.lerp(to, minf(14.0 * delta, 1.0))
		climber.velocity = Vector3.ZERO
		var up := (top - base)
		climber.rotation = Vector3(0, atan2(-up.x, -up.z), 0)   # facing up the blade
		return
	if _regrab > 0.0:
		return
	for p in get_tree().get_nodes_in_group("player"):
		if not p.can_push_heavy and not p.dead and not p.frozen and not p.launched and p.carrier == null \
				and _distance_to_blade(p.global_position) <= CLIMB_REACH:
			take_climber(p)


# ---------------------------------------------------------------- climbing

## Lira grabs the blade where she touches it.
func take_climber(p: Node3D) -> void:
	climber = p
	p.carrier = self
	p.velocity = Vector3.ZERO
	var line := top - base
	climb_at = clampf((p.global_position - base).dot(line.normalized()), 0.5, _length - 0.4)
	Input.start_joy_vibration(p.device, 0.3, 0.2, 0.15)
	Sound.play("land_crate_a", -12.0)


## One move up (Cross): not while she grips.
func climb_step(p: Node3D) -> void:
	if p != climber or gripping(p):
		return
	climb_at = minf(climb_at + CLIMB_STEP, _length - 0.4)
	p.play_press()   # reaches up
	Sound.play("wing_flap_a", -10.0)


## Square held down: she grips the blade (survives a tug, can't climb).
func gripping(p: Node3D) -> bool:
	return p._held(JOY_BUTTON_X, "use")


## At the top, by his heart.
func at_top(p: Node3D) -> bool:
	return p == climber and climb_at >= _length - CLIMB_STEP


## She lets go (Circle, a hit, the end of the fight): drops from where she is.
func let_go(p: Node3D) -> void:
	if p != climber:
		return
	climber = null
	p.carrier = null
	_regrab = CLIMB_REGRAB


## The tug shook her off: she is flung to the side and falls.
func fall_off() -> void:
	var p := climber
	if p == null:
		return
	let_go(p)
	var side := (top - base).cross(Vector3.UP).normalized()
	p.launch(side * (3.0 if randf() < 0.5 else -3.0) + Vector3.UP * 3.0)
	Input.start_joy_vibration(p.device, 0.7, 0.7, 0.3)
	Sound.play("hurt_lira", -6.0)


func _climb_point(at: float) -> Vector3:
	var dir := (top - base).normalized()
	return base + dir * at + global_basis.y * 0.35


func _distance_to_blade(at: Vector3) -> float:
	var line := top - base
	var t := clampf((at - base).dot(line) / maxf(line.length_squared(), 0.001), 0.0, 1.0)
	return at.distance_to(base + line * t)


func _exit_tree() -> void:
	if climber and is_instance_valid(climber):
		let_go(climber)


# ---------------------------------------------------------------- the final strike

## The King let it go: it lies on the floor at `at`, pointing along `along`, for Kaya to pick up.
func lie(at: Vector3, along: Vector3) -> void:
	loose = true
	setup(at - along.normalized() * 4.5 + Vector3.UP * 0.25, at + along.normalized() * 4.5 + Vector3.UP * 0.25)
	scale = Vector3.ONE * CARRY_SCALE
	base = at
	collision_layer = 0
	_bar_mat = null
	for c in get_children():
		if c is Node3D and c.top_level:
			c.queue_free()   # no timer bar over it
	_runes.set_shader_parameter("power", 0.5)


## Kaya's Circle next to it (kaya.gd brace() asks every "iron_gate").
func can_brace(pos: Vector3) -> bool:
	if loose:
		return carried_by == null and Vector2(pos.x - base.x, pos.z - base.z).length() <= GRIP_REACH
	return Vector2(pos.x - base.x, pos.z - base.z).length() <= GRIP_REACH


## Kaya lifts it and carries it upright in front of him, the point up.
func _pick_up(kaya: Node3D) -> void:
	carried_by = kaya
	kaya.stop_bracing.call_deferred()   # he is not holding a gate: his hands carry the sword, he walks
	reparent(kaya, false)
	var hands := Vector3(0, kaya._height() * 0.45, -1.1)
	transform = Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)).scaled(Vector3.ONE * CARRY_SCALE),
			hands + Vector3.UP * _length * 0.5 * CARRY_SCALE)
	Sound.play("lift_a")
	Input.start_joy_vibration(kaya.device, 0.5, 0.5, 0.3)


## Lira's light fills the blade: it burns white-gold.
func ignite() -> void:
	_runes.set_shader_parameter("color", Color(1.0, 0.92, 0.6))
	_runes.set_shader_parameter("power", 2.5)
	_light.light_color = Color(1.0, 0.9, 0.6)
	create_tween().tween_property(_light, "light_energy", 6.0, 0.4)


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


func hold() -> void:
	if loose:
		for p in get_tree().get_nodes_in_group("player"):
			if p.get("bracing") == self:
				_pick_up(p)
		return
	held = true


func release() -> void:
	held = false
