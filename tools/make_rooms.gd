extends SceneTree
## Builds the observatory (room_08) and the clock tower (room_09) from boxes, the team's textures and models.
## Change a number here and run it again; the two scenes are written over.
##   <godot console exe> --headless --path . --script res://tools/make_rooms.gd

const TEX := "res://art/environment/polyhaven/textures/%s/%s_%s_1k.jpg"
const MODEL := "res://art/environment/polyhaven/models/%s/%s_1k.gltf"

var room: Node3D
var build: Node3D
var decor: Node3D
var wall: StandardMaterial3D
var brass: StandardMaterial3D
var iron: StandardMaterial3D


func _initialize() -> void:
	await process_frame
	brass = _plain(Color(0.74, 0.56, 0.27), 0.9, 0.35)
	iron = _plain(Color(0.16, 0.155, 0.18), 0.8, 0.45)
	_crate()
	_observatory()
	_tower()
	quit()


# ---------------------------------------------------------------- rooms

## x -14..21, z -14..4. The moonbeam comes in at the west wall. Kaya's room | bars and door | far room | exit.
func _observatory() -> void:
	_start("Room08Observatory", Color(0.02, 0.025, 0.06), Color(0.5, 0.54, 0.78), 0.95)
	wall = _tex("dark_paneled_wood", 0.35, Color(0.95, 1.9, 2.7))
	var floor_mat := _tex("herringbone_parquet", 0.3, Color(0.6, 0.55, 0.6))
	_box("Floor", Vector3(35, 1, 18), Vector3(3.5, -0.5, -5), floor_mat)
	_box("WallBack0", Vector3(35, 10, 0.4), Vector3(3.5, 5, -14), wall)
	_box("WallFront0", Vector3(35, 10, 0.4), Vector3(3.5, 5, 4), wall, ["cutaway"])
	_box("WallLeft0", Vector3(0.4, 10, 18), Vector3(-14, 5, -5), wall)
	_box("WallRight0", Vector3(0.4, 10, 18), Vector3(21, 5, -5), wall)
	_span("PartitionA", 0.0, [[-14, -10.5, 0, 10], [-10.5, -7.5, 2.5, 10], [-7.5, -1, 0, 10], [-1, 3, 6, 10], [3, 4, 0, 10]])
	_span("PartitionB", 14.0, [[-14, -11, 0, 10], [-11, -7, 6, 10], [-7, 4, 0, 10]])
	_ceiling(Vector3(35, 0.4, 18), Vector3(3.5, 10.2, -5))
	_inside(Vector3(35, 10, 0.1), Vector3(3.5, 5, 3.85), wall)
	for x in [-14, -7, 0, 7, 14, 21]:   # the ribs of the glass roof
		_inside(Vector3(0.3, 0.3, 18), Vector3(x, 9.8, -5), brass)
	for z in [-11, -5, 1]:
		_inside(Vector3(35, 0.2, 0.2), Vector3(3.5, 9.85, z), brass)
	_sky("Dome", Vector2(35, 18), Vector3(3.5, 9.95, -5), Vector3(PI * 0.5, 0, 0), {"stars": 16.0, "stretch": 1.95, "low": Color(0.03, 0.045, 0.13)}, 2)
	_sky("MoonWindow", Vector2(5, 5), Vector3(-13.77, 6, -3), Vector3(0, PI * 0.5, 0), {"stars": 7.0, "moon": 0.17, "moon_at": Vector2(0.5, 0.42)}, 1)
	for s in [-1, 1]:
		_look(Vector3(0.3, 5.6, 0.3), Vector3(-13.7, 6, -3 + s * 2.6), brass)
		_look(Vector3(0.3, 0.3, 5.5), Vector3(-13.7, 6 + s * 2.6, -3), brass)
		_look(Vector3(0.12, 5, 0.06), Vector3(-13.72, 6, -3 + s * 0.85), iron)
	# the telescope that brings the moon down to the mirrors
	var tube := _node(decor, "Telescope", Vector3(-12.7, 1.6, -3))
	tube.rotation.z = 0.32
	for part in [[0.42, 0.36, 2.6, 1.5], [0.52, 0.52, 0.2, 2.8], [0.3, 0.24, 0.9, 0.0], [0.46, 0.46, 0.14, 0.4]]:
		_cylinder(tube, part[0], part[1], part[2], Vector3(0, part[3], 0), brass)
	_cylinder(decor, 0.1, 0.5, 1.3, Vector3(-12.9, 0.65, -3), iron)

	var beam := _part("Moonbeam", "moonbeam.gd", Vector3(-12.4, 1.6, -3))
	beam.name = "Moonbeam"
	_mirror("Mirror1", "Kaya", true, Vector3(-6, 0, -3))
	_mirror("Mirror2", "Lira", true, Vector3(-6, 0, -9))
	_mirror("Mirror3", "Lira", true, Vector3(6, 0, -9))
	_mirror("Mirror4", "Kaya", false, Vector3(6, 0, -3))
	_part("Lens1", "moon_lens.gd", Vector3(6, 0, -12.6))
	_part("Lens2", "moon_lens.gd", Vector3(13.6, 0, -3)).set("on_wall", true)
	_scene("Crate", "res://scenes/parts/crate_planks.tscn", Vector3(-6, 0.1, -6.2))
	var bars := _scene("Bars", "res://scenes/parts/bars.tscn", Vector3(0, 0, -9))
	bars.rotation.y = PI * 0.5
	for d in [["Door", Vector3(0, 0, 1), "../Lens1"], ["ExitDoor", Vector3(14, 0, -9), "../Lens2"]]:
		_door(d[0], d[1], d[2])
	_exit(Vector3(17.5, 0, -9), "Ay ışığı yolu gösterdi. Oda tamam.", "The moonlight showed the way. Room done.")

	_orrery(Vector3(-6, 7.4, -8.5), 1.0)
	_orrery(Vector3(7, 7.4, -5), 1.25)
	for x in [-11.5, -8.6]:
		_model("wooden_bookshelf_worn", 3.6, Vector3(x, 0, -13.3), 0)
	_model("WoodenTable_03", 1.1, Vector3(-11.4, 0, 2.4), PI * 0.5)
	_model("book_encyclopedia_set_01", 0.35, Vector3(-11.6, 1.1, 2.5), 0.4)
	_model("vintage_oil_lamp", 0.5, Vector3(-11, 1.1, 2.2), 0)
	_model("vintage_grandfather_clock_01", 3.4, Vector3(-2.2, 0, -13.4), 0)
	_model("GothicCabinet_01", 3.4, Vector3(11, 0, -13.2), 0)
	_model("wooden_bookshelf_worn", 3.6, Vector3(2.4, 0, -13.3), 0)
	_model("marble_bust_01", 1.1, Vector3(12.9, 0, -12.6), -0.6)
	_model("Rockingchair_01", 1.6, Vector3(2.2, 0, -5.4), 2.2)
	_model("gothic_statue", 3.6, Vector3(19.8, 0, -13), -0.7)
	_model("gothic_statue", 3.6, Vector3(19.8, 0, -5), -2.2)
	_model("fancy_picture_frame_01", 1.7, Vector3(-4.6, 4.2, -13.72), 0)
	_light("Moon0", Vector3(-11, 6, -3), Color(0.55, 0.7, 1), 1.3, 11, true)
	_light("Moon1", Vector3(-5, 6, -11), Color(1, 0.8, 0.6), 1.0, 11)
	_light("Lamp0", Vector3(-9.5, 5, 1), Color(1, 0.74, 0.46), 1.6, 12)
	_light("Moon2", Vector3(7, 6.2, -9), Color(0.5, 0.62, 1), 1.0, 11, true)
	_light("Lamp1", Vector3(9, 5.5, 0.5), Color(1, 0.74, 0.46), 1.5, 12)
	_light("ExitLight", Vector3(17.5, 5, -7), Color(0.55, 0.7, 1), 0.9, 10)
	_players(Vector3(-10, 0, 0), Vector3(-3, 0, -0.5))
	_camera(Vector3(3.5, 19.5, 17), 62)
	_save("res://scenes/rooms/room_08.tscn")


## x -14..14, z -10..4, 14.5 m high. Store with the crates | weight plate | lift | bridge with the pendulum | exit.
func _tower() -> void:
	_start("Room09ClockTower", Color(0.015, 0.018, 0.03), Color(0.5, 0.48, 0.55), 0.7)
	wall = _tex("castle_wall_varriation", 0.4, Color(0.6, 0.57, 0.58))
	var planks := _tex("dark_wooden_planks", 0.4, Color(0.75, 0.66, 0.58))
	_box("Floor", Vector3(28, 1, 14), Vector3(0, -0.5, -3), _tex("cobblestone_floor_04", 0.28, Color(0.6, 0.58, 0.6)))
	_box("WallBack0", Vector3(28, 14.5, 0.4), Vector3(0, 7.25, -10), wall)
	_box("WallFront0", Vector3(28, 14.5, 0.4), Vector3(0, 7.25, 4), wall, ["cutaway"])
	_box("WallLeft0", Vector3(0.4, 14.5, 14), Vector3(-14, 7.25, -3), wall)
	_box("WallRight0", Vector3(0.4, 14.5, 14), Vector3(14, 7.25, -3), wall)
	_span("Partition", -10.0, [[-10, -1, 0, 14.5], [-1, 3, 7.5, 14.5], [3, 4, 0, 14.5]])
	_ceiling(Vector3(28, 0.4, 14), Vector3(0, 14.7, -3))
	_inside(Vector3(28, 14.5, 0.1), Vector3(0, 7.25, 3.85), wall)
	_inside(Vector3(28, 0.2, 14), Vector3(0, 14.45, -3), planks)
	for x in [-9, -3, 3, 9]:
		_inside(Vector3(0.5, 0.6, 14), Vector3(x, 14.1, -3), planks)
	_box("Landing", Vector3(5, 6.5, 4.3), Vector3(0, 3.25, -7.7), wall)
	_box("ExitBlock", Vector3(5, 6.5, 14), Vector3(11.5, 3.25, -3), wall)
	_box("Bridge", Vector3(6.4, 0.5, 4), Vector3(5.8, 6.25, -3), planks)
	for s in [-1, 1]:
		_look(Vector3(6.4, 0.3, 0.24), Vector3(5.8, 6.35, -3 + s * 2.0), brass)
		_look(Vector3(6.4, 0.5, 0.3), Vector3(5.8, 5.8, -3 + s * 1.4), iron)
	_look(Vector3(5.1, 0.25, 0.2), Vector3(0, 6.4, -5.5), brass)
	_look(Vector3(0.2, 0.25, 14), Vector3(8.95, 6.4, -3), brass)

	_part("Lift", "lift.gd", Vector3.ZERO)
	var lift := room.get_node("Lift")
	lift.set("plate_at", Vector3(-7, 0, -3))
	lift.set("car_at", Vector3(0, 0, -3))
	lift.set("dial_at", Vector3(0, 3.6, -5.46))
	_part("Pendulum", "pendulum.gd", Vector3(5.8, 14.0, -3)).set("length", 6.3)
	_scene("Lever", "res://scenes/parts/lever.tscn", Vector3(-1, 6.5, -9.6))
	_door("Door", Vector3(-10, 0, 1), "../Lever")
	var bars := _scene("DoorTop", "res://scenes/parts/bars.tscn", Vector3(-10, 6, 1))
	bars.rotation.y = PI * 0.5
	bars.set("width", 4.0)
	bars.set("height", 1.5)
	_scene("CrateA", "res://scenes/parts/crate_planks.tscn", Vector3(-12.2, 0.1, -3.4))
	_scene("CrateB", "res://scenes/parts/crate_planks.tscn", Vector3(-12.2, 0.1, -7))
	_exit(Vector3(11.4, 6.5, 0.6), "Saat yeniden ikisi için çalıyor. Oda tamam.", "The clock strikes for both of them again. Room done.")

	# the great clock face in the back wall, the moon behind it, and its gears
	var face := MeshInstance3D.new()
	face.mesh = QuadMesh.new()
	(face.mesh as QuadMesh).size = Vector2(7.6, 7.6)
	var glass := ShaderMaterial.new()
	glass.shader = load("res://scenes/parts/fx/clock_face.gdshader")
	face.material_override = glass
	face.position = Vector3(-6, 9.2, -9.76)
	_add(decor, face, "ClockFace")
	for h in [[1.9, 0.22, -0.7], [2.9, 0.15, 0.5]]:
		var hand := _node(decor, "Hand", Vector3(-6, 9.2, -9.68))
		hand.rotation.z = h[2]
		var m := _look(Vector3(h[1], h[0], 0.06), Vector3(0, h[0] * 0.4, 0), iron, hand)
		m.name = "Pointer"
	for g in [[Vector3(5.2, 10.8, -9.6), 2.1, 20, 0.22], [Vector3(8.45, 9.4, -9.6), 1.35, 13, -0.34], [Vector3(2.5, 12.6, -9.5), 1.1, 11, -0.42],
			[Vector3(11.3, 11.2, -9.6), 1.9, 18, 0.24], [Vector3(-11.8, 10.5, -9.6), 1.6, 16, 0.3]]:
		_gear(g[0], g[1], g[2], g[3])
	_model("wine_barrel_01", 1.5, Vector3(7.6, 0, -8.8), 0.3)
	_model("wine_barrel_01", 1.5, Vector3(5.9, 0, -9.1), 1.2)
	_model("wooden_bucket_01", 0.6, Vector3(6.4, 0, -7.6), 0)
	_model("wooden_stool_01", 0.8, Vector3(-8.8, 0, -8.9), 0.5)
	_model("drawer_cabinet", 1.6, Vector3(-6.6, 0, -9.3), 0)
	_model("wooden_broom", 1.8, Vector3(-4.4, 0, -9.6), 0.2)
	_model("gothic_statue", 3.4, Vector3(12.6, 6.5, -8.6), -0.5)
	for x in [-5.5, 4.5]:
		_model("lantern_chandelier_01", 1.6, Vector3(x, 11.2, 1.6), 0)
	_light("ClockGlow", Vector3(-6, 9, -7.2), Color(0.6, 0.75, 1), 1.6, 12, true)
	_light("Warm0", Vector3(-5.5, 9.6, 1.4), Color(1, 0.7, 0.4), 1.2, 12)
	_light("Warm1", Vector3(4.5, 9.6, 1.4), Color(1, 0.7, 0.4), 1.2, 12, true)
	_light("Low0", Vector3(3.5, 3.4, 1.5), Color(1, 0.72, 0.45), 0.7, 9)
	_light("Store", Vector3(-12, 5, -5), Color(0.6, 0.72, 1), 0.8, 9)
	_light("ExitLight", Vector3(11.4, 10, -3), Color(0.65, 0.78, 1), 0.9, 10)
	_players(Vector3(-2.5, 0, 1.6), Vector3(4, 0, 0.6))
	_camera(Vector3(0, 18.5, 15.5), 60)
	_save("res://scenes/rooms/room_09.tscn")


# ---------------------------------------------------------------- pieces

func _start(title: String, sky: Color, ambient: Color, energy: float) -> void:
	room = Node3D.new()
	room.name = title
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.2)
	env.fog_density = 0.006
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.4
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.008
	env.volumetric_fog_albedo = Color(0.7, 0.75, 0.95)
	env.volumetric_fog_length = 40.0
	var world := WorldEnvironment.new()
	world.environment = env
	_add(room, world, "WorldEnvironment")
	build = _node(room, "Build", Vector3.ZERO)
	decor = _node(room, "Decor", Vector3.ZERO)


func _box(title: String, size: Vector3, at: Vector3, mat: Material, groups := []) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 5
	body.collision_mask = 0
	body.position = at
	_add(build, body, title)
	for g in groups:
		body.add_to_group(g, true)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	_add(body, shape, "Shape")
	if mat:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		m.mesh.size = size
		m.mesh.material = mat
		_add(body, m, "Mesh")
	return body


## A wall across the room at x, in pieces: [from z, to z, from y, to y].
func _span(title: String, x: float, pieces: Array) -> void:
	for i in pieces.size():
		var p: Array = pieces[i]
		_box(title + str(i), Vector3(0.4, p[3] - p[2], p[1] - p[0]), Vector3(x, (p[2] + p[3]) * 0.5, (p[0] + p[1]) * 0.5), wall)


## Seen only by the players' cameras (layer 2): the room camera looks in through the front and from above.
func _inside(size: Vector3, at: Vector3, mat: Material) -> void:
	_look(size, at, mat).layers = 2


func _ceiling(size: Vector3, at: Vector3) -> void:
	_box("CameraCeiling", size, at, null).collision_layer = 4


func _look(size: Vector3, at: Vector3, mat: Material, parent: Node = null) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.mesh.material = mat
	m.position = at
	_add(parent if parent else decor, m, "Trim")
	return m


func _cylinder(parent: Node, top: float, bottom: float, height: float, at: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 28
	c.rings = 1
	c.material = mat
	m.mesh = c
	m.position = at
	_add(parent, m, "Round")
	return m


func _sky(title: String, size: Vector2, at: Vector3, turn: Vector3, values: Dictionary, layer: int) -> void:
	var m := MeshInstance3D.new()
	m.mesh = QuadMesh.new()
	(m.mesh as QuadMesh).size = size
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scenes/parts/fx/night_sky.gdshader")
	for k in values:
		mat.set_shader_parameter(k, values[k])
	m.material_override = mat
	m.position = at
	m.rotation = turn
	m.layers = layer   # layer 2: hidden from the room camera, which looks in from above
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add(decor, m, title)


func _orrery(at: Vector3, s: float) -> void:
	var hub := _node(decor, "Orrery", at)
	hub.scale = Vector3.ONE * s
	_cylinder(hub, 0.04, 0.04, 2.6, Vector3(0, 1.3, 0), brass)
	var sun := _plain(Color(1, 0.8, 0.45), 0.0, 0.4)
	sun.emission_enabled = true
	sun.emission = Color(1, 0.7, 0.3)
	sun.emission_energy_multiplier = 1.6
	_ball(hub, 0.42, Vector3.ZERO, sun)
	var k := 0
	for planet in [[1.1, 0.16, Color(0.75, 0.5, 0.35), 0.5], [1.7, 0.24, Color(0.35, 0.55, 0.85), 0.32], [2.4, 0.34, Color(0.8, 0.68, 0.45), -0.2]]:
		var arm := _node(hub, "Arm", Vector3.ZERO)
		arm.rotation = Vector3(0.12 * (k - 1), k * 2.1, 0.1 * (k - 1))
		arm.set_script(load("res://scenes/parts/spin.gd"))
		arm.set("speed", planet[3])
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = planet[0] - 0.025
		torus.outer_radius = planet[0] + 0.025
		torus.rings = 48
		torus.ring_segments = 6
		torus.material = brass
		ring.mesh = torus
		_add(arm, ring, "Ring")
		_ball(arm, planet[1], Vector3(planet[0], 0, 0), _plain(planet[2], 0.2, 0.4))
		k += 1


func _ball(parent: Node, r: float, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 24
	s.rings = 12
	s.material = mat
	m.mesh = s
	m.position = at
	_add(parent, m, "Ball")


func _gear(at: Vector3, r: float, teeth: int, speed: float) -> void:
	var g := _node(decor, "Gear", at)
	g.rotation.x = PI * 0.5
	g.set_script(load("res://scenes/parts/spin.gd"))
	g.set("speed", speed)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = r * 0.72
	torus.outer_radius = r
	torus.rings = 40
	torus.ring_segments = 4
	torus.material = brass
	ring.mesh = torus
	_add(g, ring, "Rim")
	_cylinder(g, r * 0.2, r * 0.2, 0.4, Vector3.ZERO, iron)
	for i in 5:
		var a := i * TAU / 5.0
		_look(Vector3(0.16, 0.14, r * 0.75), Vector3(sin(a), 0, cos(a)) * r * 0.42, brass, g).rotation.y = a
	for i in teeth:
		var a := i * TAU / teeth
		_look(Vector3(r * 0.15, 0.22, r * 0.2), Vector3(sin(a), 0, cos(a)) * r * 1.02, brass, g).rotation.y = a


## A model of the team's, made `size` metres at its longest, standing on `at`.
func _model(id: String, size: float, at: Vector3, turn: float) -> void:
	var n: Node3D = load(MODEL % [id, id]).instantiate()
	root.add_child(n)
	var box := AABB()
	var first := true
	for m: VisualInstance3D in n.find_children("*", "VisualInstance3D", true, false):
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	root.remove_child(n)
	var s := size / maxf(box.size.x, maxf(box.size.y, box.size.z))
	n.scale = Vector3.ONE * s
	n.rotation.y = turn
	n.position = at + Vector3(0, -box.position.y * s, 0)
	_add(decor, n, id)
	if box.size.y * s > 1.0 and at.y < 7.0 and id != "fancy_picture_frame_01":   # big things are solid
		var b := _box(id.to_pascal_case(), box.size * s, at + Vector3(0, box.size.y * s * 0.5, 0), null)
		b.rotation.y = turn
		b.collision_layer = 1


func _light(title: String, at: Vector3, color: Color, energy: float, reach: float, shadow := false) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = shadow
	l.position = at
	_add(room, l, title)


func _part(title: String, script: String, at: Vector3) -> Node3D:
	var n: Node3D = Area3D.new() if script == "mirror.gd" else Node3D.new()
	n.set_script(load("res://scenes/parts/" + script))
	n.position = at
	_add(room, n, title)
	return n


func _mirror(title: String, who: String, back: bool, at: Vector3) -> void:
	var m := _part(title, "mirror.gd", at)
	m.set("who", who)
	m.set("back", back)


func _scene(title: String, path: String, at: Vector3) -> Node3D:
	var n: Node3D = load(path).instantiate()
	n.position = at
	_add(room, n, title)
	return n


func _door(title: String, at: Vector3, trigger: String) -> void:
	var d := _scene(title, "res://scenes/parts/door.tscn", at)
	d.rotation.y = PI * 0.5
	d.set("trigger", NodePath(trigger))
	(d.get_node("BodyMesh") as MeshInstance3D).material_override = _tex("dark_wooden_planks", 0.4, Color(0.95, 0.8, 0.66))
	room.set_editable_instance(d, true)
	for i in 3:   # iron bands, so it reads as a door
		for s in [-1, 1]:
			_look(Vector3(3.9, 0.22, 0.06), Vector3(0, 1.0 + i * 2.0, s * 0.21), iron, d)


func _exit(at: Vector3, tr: String, en: String) -> void:
	var e := _scene("Exit", "res://scenes/parts/exit.tscn", at)
	e.set("message", tr)
	e.set("message_en", en)


func _players(kaya: Vector3, lira: Vector3) -> void:
	_scene("Kaya", "res://scenes/characters/kaya.tscn", kaya).set("collision_mask", 11)
	_scene("Lira", "res://scenes/characters/lira_nox.tscn", lira)


func _camera(at: Vector3, fov: float) -> void:
	var c := Camera3D.new()
	c.position = at
	c.rotation.x = -PI * 0.27
	c.fov = fov
	c.cull_mask = 1048573
	_add(room, c, "RoomCamera")


## The library's plank crate as a part of its own.
func _crate() -> void:
	var library: Node = load("res://scenes/rooms/room_02.tscn").instantiate()
	var crate: Node3D = library.get_node("CrateA")
	library.remove_child(crate)
	crate.scene_file_path = ""
	crate.name = "Crate"
	crate.position = Vector3.ZERO
	for n in crate.find_children("*", "", true, false):
		n.owner = crate
	for g in ["heavy", "blocks_shaft", "liftable"]:
		crate.add_to_group(g, true)
	var packed := PackedScene.new()
	packed.pack(crate)
	ResourceSaver.save(packed, "res://scenes/parts/crate_planks.tscn")
	crate.free()
	library.free()


func _tex(id: String, size: float, color: Color) -> StandardMaterial3D:
	var m := _plain(color, 0.0, 0.9)
	m.albedo_texture = load(TEX % [id, id, "diff"])
	m.normal_enabled = true
	m.normal_texture = load(TEX % [id, id, "nor_gl"])
	m.roughness_texture = load(TEX % [id, id, "rough"])
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * size
	return m


func _plain(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m


func _node(parent: Node, title: String, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	_add(parent, n, title)
	return n


func _add(parent: Node, n: Node, title: String) -> void:
	n.name = title
	parent.add_child(n, true)
	n.owner = room


func _save(path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(room)
	if err == OK:
		err = ResourceSaver.save(packed, path)
	print(path, " ", error_string(err))
	room.free()
