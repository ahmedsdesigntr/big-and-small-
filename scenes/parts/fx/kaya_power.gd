class_name KayaPower
extends Node3D
## Kaya's heavy punches and his power clap (the glb clips haymaker_R/L, charge, charged_loop, clap):
##   trail(side)          a streak of sparks follows the swinging fist through the drive
##   punch(side, fwd, big)  the fist lands: a flash, a ring of air thrown forward, sparks, a dust puff where his
##                        front foot plants, a camera jolt and a hit-stop (the game freezes for a few frames)
##   charge(true/false)   both hands fill with shock waves: rings of force keep bursting out of each hand
##                        around a hot ball of light, sparks crawl over them, the hands glow, a humming loop
##   clap(forward)        the straight arms slam the palms together: a white flash, then a wall of force (an
##                        arc, ARC_DEG to each side) runs forward RANGE metres over the ground, tearing up dust;
##                        `wave` is emitted every frame with its front so the game can hit what it reaches
## It sits in the world (top_level) and follows the hand bones (BoneAttachment3D sees the animated pose).

signal wave(origin: Vector3, forward: Vector3, radius: float)   ## the clap wave's front, every frame while it runs
signal wave_done

const COLOR := Color(1.0, 0.62, 0.2)          ## the power's orange-gold
const WHITE := Color(1.0, 0.95, 0.85)
const RANGE := 12.0                           ## metres the clap wave runs
const ARC_DEG := 50.0                         ## half-width of the wave's arc (the clap hits inside it)
const WAVE_TIME := 0.7                        ## seconds it takes to run RANGE
const TRAIL_TIME := 0.25
const HIT_STOP_FRAMES := 4                    ## frames the game freezes when a heavy blow lands
const RINGS := 3                              ## shock rings per hand while charged

var _sk: Skeleton3D
var _size := 5.0                              ## Kaya's height
var _hands := {}                              ## "R"/"L" -> BoneAttachment3D on the hand
var _trails := {}                             ## "R"/"L" -> GPUParticles3D
var _trail_left := {"R": 0.0, "L": 0.0}
var _orbs := {}                               ## "R"/"L" -> Node3D (ball, rings, sparks, light)
var _power := 0.0
var _charged := false
var _t := 0.0
var _stop := 0                                ## hit-stop frames left
var _waves: Array[Dictionary] = []            ## running clap waves


func setup(sk: Skeleton3D, size: float) -> void:
	_sk = sk
	_size = size
	top_level = true
	for side in ["R", "L"]:
		var ba := BoneAttachment3D.new()
		ba.bone_name = "hand_" + side
		sk.add_child(ba)
		_hands[side] = ba
		_trails[side] = _make_trail()
		add_child(_trails[side])
		_orbs[side] = _make_orb()
		add_child(_orbs[side])
		_orbs[side].visible = false


func hand(side: String) -> Vector3:
	var ba: Node3D = _hands.get(side)
	return ba.global_position if ba else global_position


func feet() -> Vector3:
	return _sk.global_position if _sk else global_position


func trail(side: String) -> void:
	_trail_left[side] = TRAIL_TIME
	var p: GPUParticles3D = _trails[side]
	p.global_position = hand(side)
	p.emitting = true


## A heavy fist lands. `big` (the third swing) hits harder: a bigger ring, more dust, a longer freeze.
func punch(side: String, forward: Vector3, big := false) -> void:
	var f := _flat(forward)
	var at := hand(side)
	var parent := get_parent()
	var k := 1.35 if big else 1.0
	AttackFx._flash(parent, at, WHITE, 0.32 * _size * k, 0.14)
	AttackFx._ring(parent, at + f * 0.3, f, WHITE, 0.32 * _size * k, 0.22)
	AttackFx._ring(parent, at + f * 0.9, f, Color(0.95, 0.88, 0.75), 0.22 * _size * k, 0.3)
	AttackFx._burst(parent, at, f, Color(1.0, 0.85, 0.6), _size * k, 22 if big else 14, 0.4, 1.0)
	_dust_ring(parent, feet() + f * 0.6 * _size * 0.25, 0.35 * _size * k, 30 if big else 18)
	_shake(0.12 * k, 0.18)
	hit_stop(HIT_STOP_FRAMES + (2 if big else 0))
	Sound.play("thud", 2.0 if big else 0.0)


## Freezes the game for a few frames so a blow reads as heavy.
func hit_stop(frames: int) -> void:
	_stop = maxi(_stop, frames)
	Engine.time_scale = 0.02


func charge(on: bool) -> void:
	if on == _charged:
		return
	_charged = on
	if on:
		Sound.play("story_magic", -4.0)
		Sound.loop_on("kaya_power", "spirit_loop", -6.0)
		for side in _orbs:
			AttackFx._flash(get_parent(), hand(side), COLOR, 0.2 * _size, 0.25)
			AttackFx._ring(get_parent(), hand(side), Vector3.UP, COLOR, 0.25 * _size, 0.35)
	else:
		Sound.loop_off("kaya_power")


func is_charged() -> bool:
	return _charged


## The clap: a flash where the palms meet, then the wave runs out along `forward` (flat).
func clap(forward: Vector3) -> void:
	charge(false)
	_power = 0.0
	var f := _flat(forward)
	var at := (hand("R") + hand("L")) * 0.5
	var parent := get_parent()
	AttackFx._flash(parent, at, WHITE, 0.7 * _size, 0.25)
	AttackFx._ring(parent, at, f, WHITE, 0.5 * _size, 0.3)
	AttackFx._ring(parent, at + f * 0.8, f, COLOR, 0.8 * _size, 0.4)
	AttackFx._burst(parent, at, f, COLOR, _size * 1.4, 46, 0.6, 1.3)
	_dust_ring(parent, feet(), 0.5 * _size, 40)
	_start_wave(parent, Vector3(at.x, feet().y, at.z), f)
	_shake(0.45, 0.35)
	hit_stop(HIT_STOP_FRAMES + 2)
	Sound.play("final_blow", -2.0)
	Sound.play("thunder_1", -10.0)


func _exit_tree() -> void:
	for side in _hands:
		if is_instance_valid(_hands[side]):
			_hands[side].queue_free()
	if _charged:
		Sound.loop_off("kaya_power")
	if _stop > 0:
		Engine.time_scale = 1.0


func _process(delta: float) -> void:
	if _stop > 0:
		_stop -= 1
		if _stop == 0:
			Engine.time_scale = 1.0
	if _sk == null:
		return
	_t += delta
	for side in _trails:
		var p: GPUParticles3D = _trails[side]
		if _trail_left[side] > 0.0:
			_trail_left[side] -= delta
			p.global_position = hand(side)
			if _trail_left[side] <= 0.0:
				p.emitting = false
	_power = move_toward(_power, 1.0 if _charged else 0.0, delta * 2.5)
	for side in _orbs:
		_update_orb(_orbs[side], side)
	for w in _waves.duplicate():
		_update_wave(w, delta)


func _flat(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


# ------------------------------------------------------------------ hands full of shock waves

func _update_orb(o: Node3D, side: String) -> void:
	if _power <= 0.001:
		o.visible = false
		return
	o.visible = true
	o.global_position = hand(side)
	var off := 0.0 if side == "R" else 0.37
	var pulse := 1.0 + 0.1 * sin(_t * 13.0 + off * 9.0)
	var ball: MeshInstance3D = o.get_node("Ball")
	ball.scale = Vector3.ONE * _power * pulse
	(ball.material_override as ShaderMaterial).set_shader_parameter("power", _power)
	o.get_node("Light").light_energy = 3.0 * _power * pulse
	for i in RINGS:
		var r: MeshInstance3D = o.get_node("Ring%d" % i)
		var ph := fposmod(_t * 1.8 + float(i) / RINGS + off, 1.0)        # each ring bursts out and fades, again and again
		var size := (0.05 + 0.2 * ph) * _size * _power
		var tilt := Basis(Vector3.UP, _t * (1.3 + i) + i * 2.1) * Basis(Vector3.RIGHT, 0.9 + i * 0.7 + sin(_t * 2.0 + i))
		r.global_transform = Transform3D(tilt.scaled(Vector3.ONE * size), o.global_position)
		(r.material_override as StandardMaterial3D).albedo_color = Color(COLOR.lerp(WHITE, 1.0 - ph), (1.0 - ph) * 0.9 * _power)


## One hand's power: a hot wavy ball, rings of force bursting out of it, sparks crawling round it and a light.
func _make_orb() -> Node3D:
	var o := Node3D.new()
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	var sm := SphereMesh.new()
	sm.radius = 0.06 * _size
	sm.height = 0.12 * _size
	sm.radial_segments = 32
	sm.rings = 16
	ball.mesh = sm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/kaya_power.gdshader")
	mat.set_shader_parameter("color", COLOR)
	ball.material_override = mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.add_child(ball)
	for i in RINGS:
		var r := MeshInstance3D.new()
		r.name = "Ring%d" % i
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		tm.rings = 48
		r.mesh = tm
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		r.material_override = rm
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.top_level = true
		o.add_child(r)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	m.emission_sphere_radius = 0.08 * _size
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 0.05 * _size
	m.initial_velocity_max = 0.15 * _size
	m.orbit_velocity_min = 0.6
	m.orbit_velocity_max = 1.4
	m.gravity = Vector3(0, 0.05 * _size, 0)
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.color_ramp = AttackFx.fade_ramp(Color(1.0, 0.8, 0.45))
	m.scale_curve = AttackFx.shrink_curve()
	var sparks := GPUParticles3D.new()
	sparks.amount = 32
	sparks.lifetime = 0.45
	sparks.local_coords = false
	sparks.process_material = m
	sparks.draw_pass_1 = AttackFx.glow_quad(COLOR, 0.03 * _size)
	sparks.visibility_aabb = AABB(Vector3.ONE * -_size, Vector3.ONE * _size * 2.0)
	o.add_child(sparks)
	var light := OmniLight3D.new()
	light.name = "Light"
	light.light_color = COLOR
	light.omni_range = 0.9 * _size
	light.light_energy = 0.0
	o.add_child(light)
	return o


func _make_trail() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = 180.0
	m.initial_velocity_min = 0.02 * _size
	m.initial_velocity_max = 0.08 * _size
	m.gravity = Vector3.ZERO
	m.damping_min = 2.0
	m.damping_max = 4.0
	m.scale_min = 0.7
	m.scale_max = 1.3
	m.color_ramp = AttackFx.fade_ramp(Color(1.0, 0.9, 0.75, 0.8))
	m.scale_curve = AttackFx.shrink_curve()
	var p := GPUParticles3D.new()
	p.amount = 80
	p.lifetime = 0.25
	p.local_coords = false
	p.emitting = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(Color(1.0, 0.9, 0.75), 0.08 * _size)
	p.visibility_aabb = AABB(Vector3.ONE * -_size * 2.0, Vector3.ONE * _size * 4.0)
	return p


# ------------------------------------------------------------------ the clap wave

## A wall of force (part of a cylinder, ARC_DEG each side) that grows out from the clap, with a bright line on
## the ground under its front and a dust curtain torn up behind it.
func _start_wave(parent: Node, origin: Vector3, f: Vector3) -> void:
	var basis := Basis.looking_at(f, Vector3.UP)
	var wall := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 1.0
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 96
	wall.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = _shader("wall")
	wm.set_shader_parameter("color", COLOR)
	wm.set_shader_parameter("half_arc", deg_to_rad(ARC_DEG + 10.0))
	wall.material_override = wm
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wall)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * 2.0
	ground.mesh = pm
	var gm := ShaderMaterial.new()
	gm.shader = _shader("ground")
	gm.set_shader_parameter("color", COLOR)
	gm.set_shader_parameter("half_arc", deg_to_rad(ARC_DEG + 10.0))
	ground.material_override = gm
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ground)
	var dust := _dust_curtain()
	parent.add_child(dust)
	_waves.append({"wall": wall, "wm": wm, "ground": ground, "gm": gm, "dust": dust, "basis": basis,
		"origin": origin, "f": f, "time": 0.0})
	_update_wave(_waves[-1], 0.0)


func _update_wave(w: Dictionary, delta: float) -> void:
	w.time += delta
	var k: float = clampf(w.time / WAVE_TIME, 0.0, 1.0)
	var r: float = lerpf(1.2, RANGE, 1.0 - pow(1.0 - k, 1.6))          # fast out, easing as it spends itself
	var fade: float = 1.0 - smoothstep(0.65, 1.0, k)
	var h: float = lerpf(0.55, 0.32, k) * _size                         # the wall is tall at first, then sinks
	var origin: Vector3 = w.origin
	var basis: Basis = w.basis
	(w.wall as Node3D).global_transform = Transform3D(basis.scaled(Vector3(r, h, r)), origin + Vector3.UP * h * 0.5)
	(w.wm as ShaderMaterial).set_shader_parameter("alpha", fade)
	(w.ground as Node3D).global_transform = Transform3D(basis.scaled(Vector3(r + 0.6, 1.0, r + 0.6)), origin + Vector3.UP * 0.04)
	(w.gm as ShaderMaterial).set_shader_parameter("alpha", fade)
	(w.gm as ShaderMaterial).set_shader_parameter("edge", r / (r + 0.6))
	var d: GPUParticles3D = w.dust
	d.global_transform = Transform3D(basis, origin + (w.f as Vector3) * r)
	(d.process_material as ParticleProcessMaterial).emission_box_extents = Vector3(r * sin(deg_to_rad(ARC_DEG)), 0.1, 0.4)
	d.emitting = k < 0.85
	if k < 1.0:
		wave.emit(origin, w.f, r)
	if w.time > WAVE_TIME + 1.2:
		for n in ["wall", "ground", "dust"]:
			(w[n] as Node).queue_free()
		_waves.erase(w)
		wave_done.emit()
	elif k >= 1.0:
		(w.wall as Node3D).visible = false
		(w.ground as Node3D).visible = false


func _dust_curtain() -> GPUParticles3D:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(1, 0.1, 0.4)
	m.direction = Vector3.UP
	m.spread = 25.0
	m.initial_velocity_min = 0.15 * _size
	m.initial_velocity_max = 0.45 * _size
	m.gravity = Vector3(0, -0.06 * _size, 0)
	m.damping_min = 1.5
	m.damping_max = 3.0
	m.scale_min = 0.8
	m.scale_max = 1.8
	m.color_ramp = AttackFx.fade_ramp(Color(0.75, 0.68, 0.58, 0.5))
	var p := GPUParticles3D.new()
	p.amount = 160
	p.lifetime = 1.1
	p.local_coords = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(Color(0.75, 0.68, 0.58, 0.5), 0.28 * _size, false)
	p.visibility_aabb = AABB(Vector3.ONE * -RANGE * 2.0, Vector3.ONE * RANGE * 4.0)
	return p


## A ring of dust thrown out along the ground (a foot planting, the clap's blast).
func _dust_ring(parent: Node, at: Vector3, radius: float, amount: int) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_height = 0.05
	m.emission_ring_radius = radius * 0.5
	m.emission_ring_inner_radius = radius * 0.2
	m.direction = Vector3.UP
	m.spread = 30.0
	m.initial_velocity_min = 0.05 * _size
	m.initial_velocity_max = 0.2 * _size
	m.radial_accel_min = radius * 2.0
	m.radial_accel_max = radius * 4.0
	m.damping_min = 2.0
	m.damping_max = 3.5
	m.scale_min = 0.7
	m.scale_max = 1.5
	m.color_ramp = AttackFx.fade_ramp(Color(0.75, 0.68, 0.58, 0.55))
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.process_material = m
	p.draw_pass_1 = AttackFx.glow_quad(Color(0.75, 0.68, 0.58, 0.55), 0.18 * _size, false)
	p.visibility_aabb = AABB(Vector3.ONE * -_size * 2.0, Vector3.ONE * _size * 4.0)
	parent.add_child(p)
	p.global_position = at + Vector3.UP * 0.05
	p.emitting = true
	get_tree().create_timer(1.3, false).timeout.connect(p.queue_free)


static var _shaders := {}
static func _shader(kind: String) -> Shader:
	if not _shaders.has(kind):
		var s := Shader.new()
		s.code = WALL_SHADER if kind == "wall" else GROUND_SHADER
		_shaders[kind] = s
	return _shaders[kind]


const WALL_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color;
uniform float alpha = 1.0;
uniform float half_arc = 1.0;
varying vec3 p;
void vertex() { p = VERTEX; }
void fragment() {
	float ang = atan(p.x, -p.z);                        // 0 straight ahead (local -Z)
	float side = smoothstep(half_arc, half_arc * 0.55, abs(ang));
	float h = p.y + 0.5;                                // 0 at the ground, 1 at the top
	float body = pow(1.0 - h, 1.6) * smoothstep(0.0, 0.04, h);
	float streaks = 0.55 + 0.45 * sin(ang * 46.0 + h * 9.0 - TIME * 30.0) * sin(ang * 17.0 + TIME * 11.0);
	float g = body * side * (0.55 + 0.6 * streaks) * alpha;
	ALBEDO = mix(color.rgb, vec3(1.0, 0.95, 0.85), pow(1.0 - h, 4.0)) * g * 1.6;
	ALPHA = clamp(g, 0.0, 1.0);
}
"""

const GROUND_SHADER := """
shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec4 color : source_color;
uniform float alpha = 1.0;
uniform float half_arc = 1.0;
uniform float edge = 0.9;
void fragment() {
	vec2 v = (UV - 0.5) * 2.0;                          // the plane is 2x2, scaled to the wave's radius
	float d = length(v);
	float ang = atan(v.x, -v.y);
	float side = smoothstep(half_arc, half_arc * 0.55, abs(ang));
	float line = smoothstep(0.06, 0.0, abs(d - edge)) * 1.6 + smoothstep(0.012, 0.0, abs(d - edge)) * 2.0;
	float wake = smoothstep(edge * 0.4, edge, d) * step(d, edge) * 0.35;
	float g = (line + wake) * side * alpha;
	ALBEDO = mix(color.rgb, vec3(1.0, 0.95, 0.85), smoothstep(0.02, 0.0, abs(d - edge))) * g;
	ALPHA = clamp(g, 0.0, 1.0);
}
"""


## Jolts the camera for a moment.
func _shake(strength: float, time: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var t := cam.create_tween().set_ignore_time_scale(true)
	var steps := 8
	for i in steps:
		var k := strength * (1.0 - float(i) / steps)
		t.tween_property(cam, "h_offset", randf_range(-k, k), time / steps)
		t.parallel().tween_property(cam, "v_offset", randf_range(-k, k), time / steps)
	t.tween_property(cam, "h_offset", 0.0, 0.05)
	t.parallel().tween_property(cam, "v_offset", 0.0, 0.05)
