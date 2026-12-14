extends Node3D
## İblis, the puppeteer: the shadow who made giants and fairies fight. Built in code (rounded, toy-like, like
## Kaya and Lira) and moved in code: he floats, breathes, his smoke tail curls, his eyes follow a player and
## his two loose hands do the fighting, red strings hanging from their fingers. demon.gd tells him what to do:
##   set_mode("idle" | "channel" | "chase" | "raise" | "daze" | "kneel"), slam(spot), smash(spot, warn),
##   flinch(), `rear` (breath: > 0 head back, < 0 lunge). Faces +Z. About 10 m tall.

const SKIN := Color(0.24, 0.17, 0.34)
const SKIN_LIGHT := Color(0.42, 0.29, 0.56)
const CLOTH := Color(0.36, 0.13, 0.55)
const HORN := Color(0.36, 0.28, 0.42)
const GOLD := Color(0.95, 0.72, 0.25)
const STRING := Color(1.0, 0.18, 0.25)
const EYE := Color(1.0, 0.82, 0.2)

var mode := "idle"
var rear := 0.0
var look_point := Vector3.INF
var mouth: Node3D          ## where the breath fire gathers
var hand_r: Node3D         ## the hand that strikes (demon.gd puts its red glow on it)
var crown: Node3D
var heart: Node3D          ## the cracked heart in his chest (hidden while demon_heart.gd's is shown)

var _t := 0.0
var _core := Node3D.new()  ## the body: bobs and leans; the hands move on their own
var _head := Node3D.new()
var _hands: Array[Node3D] = []      ## [left, right]
var _fingers: Array = [[], []]      ## per hand: finger pivots
var _tips: Array = [[], []]         ## per hand: fingertip markers (the strings hang from them)
var _eyes: Array[Node3D] = []
var _tail := MeshInstance3D.new()
var _strings := MeshInstance3D.new()
var _string_mesh := ImmediateMesh.new()
var _strike := {}                   ## side -> [spot (local), seconds left]
var _flinch := 0.0
var _blink := 2.0
var _mats := {}


func _ready() -> void:
	add_child(_core)
	_build_body()
	_build_head()
	for side: float in [-1.0, 1.0]:
		_build_hand(side)
	hand_r = _hands[1]
	_tail.material_override = _mat(CLOTH.darkened(0.3))
	add_child(_tail)
	_strings.mesh = _string_mesh
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.albedo_color = STRING
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strings.material_override = sm
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_strings)
	for i in 2:
		_hands[i].position = _rest(i)
	var glow := OmniLight3D.new()   # the ballroom is dark: he carries his own light
	glow.light_color = Color(0.75, 0.5, 1.0)
	glow.light_energy = 2.6
	glow.omni_range = 9.0
	glow.position = Vector3(1.5, 8.5, 4.5)
	_core.add_child(glow)
	_animate(0.0)


# ------------------------------------------------------------------ what demon.gd asks

func set_mode(to: String) -> void:
	mode = to
	if to != "raise":
		_strike.clear()


## The raised right hand comes down on `spot`.
func slam(spot: Vector3) -> void:
	_strike[1] = [to_local(spot) + Vector3(0, 0.6, 0), 0.9]


## Both hands rise for `warn` seconds and clap down on `spot` (someone came close).
func smash(spot: Vector3, warn: float) -> void:
	set_mode("raise")
	await get_tree().create_timer(maxf(warn - 0.25, 0.05), false).timeout
	var at := to_local(spot)
	_strike[0] = [at + Vector3(-1.1, 0.7, 0), 0.8]
	_strike[1] = [at + Vector3(1.1, 0.7, 0), 0.8]


func flinch() -> void:
	_flinch = 0.35


# ------------------------------------------------------------------ moving

func _process(delta: float) -> void:
	_animate(delta)


func _animate(delta: float) -> void:
	_t += delta
	_flinch = maxf(_flinch - delta, 0.0)
	var k := minf(delta * 6.0, 1.0)
	var down := 1.0 if mode == "kneel" else 0.0
	var daze := 1.0 if mode == "daze" else 0.0
	# the body: floats and breathes; leans into the chase, sags when dazed, sinks when beaten
	var bob := sin(_t * 1.7) * 0.28 * (1.0 - down)
	var lean := 0.0
	if mode == "chase":
		lean = 0.3
	elif mode == "raise":
		lean = -0.16
	elif daze > 0.0:
		lean = 0.34
	elif down > 0.0:
		lean = 0.42
	lean += -0.3 * rear - _flinch * 0.7
	_core.position = _core.position.lerp(Vector3(0, bob - down * 1.5 - daze * 0.7, -rear * 0.5), k)
	_core.rotation.x = lerp_angle(_core.rotation.x, lean, k)
	_core.rotation.z = sin(_t * 0.9) * 0.04 + daze * sin(_t * 6.0) * 0.1
	var breath := 1.0 + sin(_t * 2.4) * 0.018 + _flinch * 0.12
	_core.scale = Vector3(breath, 2.0 - breath, breath)
	# the head: watches its prey
	var yaw := sin(_t * 0.7) * 0.18
	var pitch := -rear * 0.55 + (0.35 if down > 0.0 else 0.0) + daze * 0.25
	if look_point != Vector3.INF and down + daze == 0.0:
		var to := to_local(look_point) - Vector3(0, 8, 0)
		yaw = clampf(atan2(to.x, to.z), -0.75, 0.75)
		pitch += clampf(atan2(-to.y, Vector2(to.x, to.z).length()), -0.1, 0.5)
	_head.rotation.y = lerp_angle(_head.rotation.y, yaw, k * 0.6)
	_head.rotation.x = lerp_angle(_head.rotation.x, pitch, k * 0.6)
	_head.rotation.z = sin(_t * 1.1) * 0.05 + daze * sin(_t * 5.0) * 0.16
	_blink -= delta
	if _blink < -0.14:
		_blink = randf_range(1.6, 4.0)
	var open := 0.12 if _blink < 0.0 else (0.35 if daze + down > 0.0 else 1.0)
	for e in _eyes:
		e.scale.y = lerpf(e.scale.y, open, minf(delta * 25.0, 1.0))
	for i in 2:
		_move_hand(i, delta)
	_build_tail(down)
	_draw_strings(down + daze)


func _side(i: int) -> float:
	return -1.0 if i == 0 else 1.0


## Where hand `i` floats when nothing else moves it.
func _rest(i: int) -> Vector3:
	var s := _side(i)
	return Vector3(s * 3.3 + sin(_t * 1.3 + i * 2.0) * 0.18, 4.7 + sin(_t * 1.9 + i * PI) * 0.35, 0.9 + cos(_t * 1.1 + i) * 0.2)


func _move_hand(i: int, delta: float) -> void:
	var s := _side(i)
	var h := _hands[i]
	var at := _rest(i)
	var pitch := 0.15    # fingers hang a little forward
	var curl := 0.35 + sin(_t * 2.2 + i * 1.7) * 0.12
	var roll := s * 0.12
	var speed := 5.0
	match mode:
		"channel":   # pulling the strings: fingers play, hands weave
			at = Vector3(s * 3.0 + sin(_t * 2.0 + i * PI) * 0.6, 5.8 + cos(_t * 2.0 + i * PI) * 0.7, 2.0)
			pitch = -0.2
		"chase":
			at = Vector3(s * 3.6, 4.6 + sin(_t * 5.0 + i * PI) * 0.4, -0.4 + sin(_t * 5.0 + i * PI) * 0.8)
			pitch = 0.6
			curl = 0.6
		"raise":
			at = Vector3(s * 2.6, 10.2 + sin(_t * 30.0) * 0.06, 0.6)
			pitch = -1.5
			roll = -s * 0.25
			curl = 1.0 if i == 1 else 0.5
		"daze":
			at = Vector3(s * 3.4, 1.0, 2.0)
			pitch = 1.4
			curl = 0.15
		"kneel":
			at = Vector3(s * 3.9, 0.45, 2.4)
			pitch = 1.55
			curl = 0.05
	if _flinch > 0.0:
		at += Vector3(s * 0.8, 0.4, -0.8) * (_flinch / 0.35)
	if _strike.has(i):
		var st: Array = _strike[i]
		at = st[0]
		pitch = 1.35
		curl = 0.9
		roll = 0.0
		speed = 16.0
		st[1] -= delta
		if st[1] <= 0.0:
			_strike.erase(i)
	var k := minf(delta * speed, 1.0)
	h.position = h.position.lerp(at, k)
	h.rotation.x = lerp_angle(h.rotation.x, pitch, k)
	h.rotation.z = lerp_angle(h.rotation.z, roll, k)
	for f in _fingers[i].size():
		var finger: Node3D = _fingers[i][f]
		var wave := sin(_t * 6.0 + f * 1.4) * 0.3 if mode == "channel" else sin(_t * 2.6 + f) * 0.07
		finger.rotation.x = lerp_angle(finger.rotation.x, -(curl + wave) * 0.8, k)
		(finger.get_child(1) as Node3D).rotation.x = -(curl + wave) * 0.9


## The smoke tail: a tapering tube from under the robe that curls like a slow whip.
func _build_tail(down: float) -> void:
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var top := _core.transform * Vector3(0, 3.7, 0)
	for i in 15:
		var u := i / 14.0
		var wave := sin(_t * 2.0 - u * 5.0) * u * 0.9
		var curl := maxf(u - 0.45, 0.0) / 0.55
		# down, then a sweep out to his left and up into a hook
		var p := top.lerp(Vector3(0, 0.7, 0), minf(u * 1.7, 1.0))
		p.x += sin(curl * PI * 0.85) * 3.0 + wave
		p.y += curl * curl * 2.6 * (1.0 - down)
		p.z += sin(_t * 1.4 - u * 4.0) * u * 0.5 + curl * 0.8 - (u * 1.6 if mode == "chase" else 0.0)
		pts.append(p)
		radii.append(lerpf(1.3, 0.07, pow(u, 0.7)))
	_tail.mesh = _tube(pts, radii, 12)


## Red strings from every fingertip down to the floor: the war he keeps pulling.
func _draw_strings(limp: float) -> void:
	_string_mesh.clear_surfaces()
	if limp > 0.0:
		return
	_string_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		for f in _tips[i].size():
			var a := to_local((_tips[i][f] as Node3D).global_position)
			var sway := Vector3(sin(_t * 2.3 + f * 1.9 + i * 3.0) * 0.45, 0, cos(_t * 1.8 + f * 1.3) * 0.35)
			var b := Vector3(a.x, maxf(a.y - 3.6 - 0.5 * sin(_t + f), 0.15), a.z) + sway
			var across := Vector3(0.028, 0, 0.0)
			for v: Vector3 in [a - across, a + across, b + across, a - across, b + across, b - across]:
				_string_mesh.surface_add_vertex(v)
			var deep := Vector3(0, 0, 0.028)
			for v: Vector3 in [a - deep, a + deep, b + deep, a - deep, b + deep, b - deep]:
				_string_mesh.surface_add_vertex(v)
	_string_mesh.surface_end()


# ------------------------------------------------------------------ building him

func _mat(color: Color, glow := 0.0, outline := true) -> StandardMaterial3D:
	var key := [color, glow, outline]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.75
	m.rim_enabled = true
	m.rim = 0.55
	m.rim_tint = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	if outline:   # the dark line Kaya has around him
		var line := StandardMaterial3D.new()
		line.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.albedo_color = Color(0.03, 0.01, 0.06)
		line.cull_mode = BaseMaterial3D.CULL_FRONT
		line.grow = true
		line.grow_amount = 0.07
		m.next_pass = line
	_mats[key] = m
	return m


func _part(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = at
	m.scale = scale
	m.rotation = rot
	parent.add_child(m)
	return m


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 14
	return s


## A tube along `pts`, `radii` thick at each, closed at both ends.
func _tube(pts: PackedVector3Array, radii: PackedFloat32Array, sides: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	var n := pts.size()
	var side := Vector3.RIGHT
	for i in n:
		var along := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		side = (side - along * side.dot(along)).normalized()
		if side.length() < 0.5:
			side = along.cross(Vector3.UP).normalized()
		var other := along.cross(side)
		for j in sides:
			var a := TAU * j / sides
			var dir := side * cos(a) + other * sin(a)
			verts.append(pts[i] + dir * radii[i])
			normals.append(dir)
	for i in n - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			index.append_array([a, a + sides, b, b, a + sides, b + sides])
	for end: int in [0, n - 1]:   # caps
		var centre := verts.size()
		verts.append(pts[end])
		normals.append((pts[end] - pts[1 if end == 0 else n - 2]).normalized())
		for j in sides:
			var a := end * sides + j
			var b := end * sides + (j + 1) % sides
			index.append_array([centre, a, b] if end == 0 else [centre, b, a])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## A turned shape: `profile` is [height, radius] from bottom to top; `ragged` tears the lowest ring into points.
func _turned(profile: Array, ragged := 0.0, depth := 0.85) -> ArrayMesh:
	var sides := 40
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	for i in profile.size():
		for j in sides:
			var a := TAU * j / sides
			var y: float = profile[i][0]
			var r: float = profile[i][1]
			if i == 0 and ragged > 0.0 and j % 4 < 2:
				y -= ragged * (1.0 if j % 8 < 4 else 0.6)
			verts.append(Vector3(sin(a) * r, y, cos(a) * r * depth))
	for i in profile.size() - 1:
		for j in sides:
			var a := i * sides + j
			var b := i * sides + (j + 1) % sides
			index.append_array([a, a + sides, b, b, a + sides, b + sides])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in index:
		st.add_vertex(verts[i])
	st.index()
	st.generate_normals()
	return st.commit()


func _build_body() -> void:
	var robe := _mat(SKIN)
	robe.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(_core, _turned([[3.3, 2.05], [4.2, 1.7], [5.2, 1.75], [6.2, 1.95], [6.9, 1.5], [7.3, 0.7]], 0.9), robe, Vector3.ZERO)
	_part(_core, _turned([[6.0, 2.35], [6.55, 2.2], [7.05, 1.45], [7.35, 0.75]], 0.55, 0.9), _mat(CLOTH), Vector3.ZERO)
	# the hole in his chest and the cracked heart in it
	_part(_core, _sphere(0.95), _mat(Color(0.02, 0.0, 0.03), 0.0, false), Vector3(0, 5.55, 1.28), Vector3(1.0, 1.0, 0.42))
	var rim := TorusMesh.new()
	rim.inner_radius = 0.9
	rim.outer_radius = 1.12
	rim.rings = 14
	rim.ring_segments = 6
	_part(_core, rim, _mat(SKIN_LIGHT), Vector3(0, 5.55, 1.55), Vector3.ONE, Vector3(PI / 2.0, 0, 0))
	heart = Node3D.new()
	heart.position = Vector3(0, 5.5, 1.72)
	_core.add_child(heart)
	var pink := _mat(Color(1.0, 0.22, 0.55), 1.4)
	for s: float in [-1.0, 1.0]:
		_part(heart, _sphere(0.34), pink, Vector3(s * 0.25, 0.18, 0), Vector3(1, 1, 0.6))
	var tip := CylinderMesh.new()
	tip.top_radius = 0.55
	tip.bottom_radius = 0.0
	tip.height = 0.68
	tip.radial_segments = 24
	_part(heart, tip, pink, Vector3(0, -0.22, 0), Vector3(1, 1, 0.36))
	var crack := _mat(Color(0.12, 0.0, 0.05), 0.0, false)
	var shard := BoxMesh.new()
	shard.size = Vector3(0.07, 0.34, 0.05)
	for c: Array in [[Vector3(0.02, 0.24, 0.23), 0.5], [Vector3(-0.05, -0.02, 0.23), -0.6], [Vector3(0.05, -0.27, 0.23), 0.45]]:
		_part(heart, shard, crack, c[0], Vector3.ONE, Vector3(0, 0, c[1]))


func _build_head() -> void:
	_head.position = Vector3(0, 8.0, 0.25)
	_core.add_child(_head)
	_part(_head, _sphere(1.35), _mat(CLOTH.darkened(0.45)), Vector3(0, 0.05, -0.15), Vector3(1.05, 1.12, 1.0))
	_part(_head, _sphere(1.0), _mat(Color(0.015, 0.005, 0.02), 0.0, false), Vector3(0, -0.12, 0.6), Vector3(1.0, 1.08, 0.72))
	var brim := TorusMesh.new()   # the hood's edge
	brim.inner_radius = 0.92
	brim.outer_radius = 1.2
	brim.rings = 28
	brim.ring_segments = 8
	_part(_head, brim, _mat(CLOTH), Vector3(0, -0.1, 0.98), Vector3(1.0, 1.0, 1.1), Vector3(PI / 2.0, 0, 0))
	for s: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(s * 0.4, 0.05, 1.34)
		eye.rotation.z = s * 0.42
		_head.add_child(eye)
		_part(eye, _sphere(0.24), _mat(EYE, 2.6, false), Vector3.ZERO, Vector3(1.25, 0.62, 0.35))
		_eyes.append(eye)
		# ram's horns: out, back, down and curling forward again, ringed
		var pts := PackedVector3Array()
		var radii := PackedFloat32Array()
		for i in 34:
			var u := i / 33.0
			var a := u * PI * 1.75
			var r := 1.15 * (1.0 - u * 0.45)
			pts.append(Vector3(s * (0.8 + 1.05 * sin(minf(u * 2.2, 1.0) * PI / 2.0) + u * 0.35), 0.75 + cos(a) * r - 0.55 * u, -0.35 - sin(a) * r))
			radii.append(lerpf(0.5, 0.08, u) * (1.0 + 0.14 * float(i % 3 == 0)))
		_part(_head, _tube(pts, radii, 12), _mat(HORN), Vector3.ZERO)
	mouth = Node3D.new()
	mouth.position = Vector3(0, -0.6, 1.6)
	_head.add_child(mouth)
	# the stolen crown, sitting crooked
	crown = Node3D.new()
	crown.position = Vector3(0.28, 1.45, 0.1)
	crown.rotation.z = -0.3
	_head.add_child(crown)
	var gold := _mat(GOLD, 0.25)
	_part(crown, _turned([[0.0, 0.66], [0.34, 0.74]], 0.0, 1.0), gold, Vector3.ZERO)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.17
	spike.height = 0.52
	spike.radial_segments = 10
	for i in 6:
		var a := TAU * i / 6.0
		_part(crown, spike, gold, Vector3(sin(a) * 0.68, 0.56, cos(a) * 0.68))
		_part(crown, _sphere(0.09), gold, Vector3(sin(a) * 0.68, 0.86, cos(a) * 0.68))


func _build_hand(s: float) -> void:
	var i := 0 if s < 0.0 else 1
	var h := Node3D.new()
	h.scale = Vector3.ONE * 1.3
	add_child(h)
	_hands.append(h)
	var skin := _mat(SKIN_LIGHT)
	var claw := _mat(HORN)
	_part(h, _sphere(0.8), skin, Vector3.ZERO, Vector3(1.05, 1.0, 0.62))
	var sleeve := _mat(CLOTH)
	sleeve.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(h, _turned([[0.45, 0.78], [0.9, 0.5], [1.25, 0.12]], 0.3, 0.8), sleeve, Vector3.ZERO)
	var seg := CapsuleMesh.new()
	seg.radius = 0.22
	seg.height = 0.8
	seg.radial_segments = 12
	var nail := CylinderMesh.new()
	nail.top_radius = 0.16
	nail.bottom_radius = 0.0
	nail.height = 0.46
	nail.radial_segments = 8
	for f in 4:   # three fingers and a thumb
		var finger := Node3D.new()
		if f < 3:
			finger.position = Vector3((f - 1) * 0.5, -0.58, 0.05)
			finger.rotation.z = (f - 1) * 0.16
		else:
			finger.position = Vector3(-s * 0.74, -0.15, 0.1)
			finger.rotation.z = -s * 0.85
		h.add_child(finger)
		_part(finger, seg, skin, Vector3(0, -0.3, 0))
		var joint := Node3D.new()
		joint.position = Vector3(0, -0.62, 0)
		finger.add_child(joint)
		_part(joint, seg, skin, Vector3(0, -0.28, 0), Vector3(0.88, 0.88, 0.88))
		_part(joint, nail, claw, Vector3(0, -0.78, 0))
		var tip := Node3D.new()
		tip.position = Vector3(0, -0.98, 0)
		joint.add_child(tip)
		_fingers[i].append(finger)
		_tips[i].append(tip)
