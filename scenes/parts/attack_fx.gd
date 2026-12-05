class_name AttackFx
extends RefCounted
## One-shot effects for the attacks, in the style of Muraad's dust and mist (soft additive dots,
## gradient fades, tweens that ease out):
##   impact(...)       a punch lands: a flash, a shock ring and sparks flying forward, a puff of dust
##   cast_burst(...)   a spell leaves the wand: a burst of light and sparkles at the crystal
##   magic_circle(...) a glowing rune circle opens under Lira's feet and fades
## Sizes are a share of `size` (the caster's height), so the same effect fits Kaya and little Lira.
## player.gd calls them when arm_swing.gd reaches the strike.


static func impact(parent: Node, at: Vector3, forward: Vector3, color: Color, size: float, heavy := false) -> void:
	var k := 1.5 if heavy else 1.0
	_flash(parent, at, color, 0.35 * size * k, 0.16)
	_ring(parent, at, forward, color, 0.3 * size * k, 0.28)
	_burst(parent, at, forward, color, size * k, 26 if heavy else 16, 0.45, 0.9)
	if heavy:
		_burst(parent, at, forward, Color(0.75, 0.68, 0.58, 0.6), size, 18, 0.8, 0.35, false)   # dust


static func cast_burst(parent: Node, at: Vector3, forward: Vector3, color: Color, size: float) -> void:
	_flash(parent, at, color, 0.5 * size, 0.22)
	_burst(parent, at, forward, color, size, 22, 0.6, 0.6)


static func magic_circle(parent: Node, feet: Vector3, color: Color, size: float) -> void:
	var circle := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size * 1.6
	q.orientation = PlaneMesh.FACE_Y
	circle.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/magic_circle.gdshader")
	mat.set_shader_parameter("color", color)
	circle.material_override = mat
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(circle)
	circle.global_position = feet + Vector3.UP * 0.02
	circle.scale = Vector3.ONE * 0.3
	var t := circle.create_tween()
	t.set_parallel(true)
	t.tween_property(circle, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_method(func(a: float) -> void: mat.set_shader_parameter("alpha", a), 1.0, 0.0, 0.7).set_delay(0.2)
	t.tween_property(circle, "rotation:y", 1.2, 0.9)
	t.chain().tween_callback(circle.queue_free)


## A bright dot that pops and fades.
static func _flash(parent: Node, at: Vector3, color: Color, size: float, time: float) -> void:
	var f := MeshInstance3D.new()
	f.mesh = glow_quad(Color(color.lerp(Color.WHITE, 0.5), 1.0), size)
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(f)
	f.global_position = at
	f.scale = Vector3.ONE * 0.4
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = size * 4.0
	light.light_energy = 3.0
	f.add_child(light)
	var t := f.create_tween().set_parallel(true)
	t.tween_property(f, "scale", Vector3.ONE * 1.4, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(light, "light_energy", 0.0, time * 1.5)
	t.tween_property(f, "transparency", 1.0, time).set_delay(time * 0.4)
	t.chain().tween_callback(f.queue_free)


## A thin ring that grows out from the hit, facing the way the hit goes.
static func _ring(parent: Node, at: Vector3, forward: Vector3, color: Color, size: float, time: float) -> void:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	r.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(color, 0.8)
	r.material_override = mat
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(r)
	var f := forward.normalized() if forward.length() > 0.01 else Vector3.FORWARD
	var side := f.cross(Vector3.UP)
	if side.length() < 0.01:
		side = Vector3.RIGHT
	side = side.normalized()
	r.global_transform = Transform3D(Basis(side, f, side.cross(f)).scaled(Vector3.ONE * size * 0.2), at)
	var t := r.create_tween().set_parallel(true)
	t.tween_property(r, "scale", Vector3.ONE * size, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(mat, "albedo_color:a", 0.0, time)
	t.chain().tween_callback(r.queue_free)


## Sparks (or dust) thrown out from a point, mostly along `forward`.
static func _burst(parent: Node, at: Vector3, forward: Vector3, color: Color, size: float, amount: int, life: float, speed: float, additive := true) -> void:
	var m := ParticleProcessMaterial.new()
	var f := forward.normalized() if forward.length() > 0.01 else Vector3.UP
	m.direction = f
	m.spread = 55.0
	m.initial_velocity_min = speed * size * 0.6
	m.initial_velocity_max = speed * size * 1.4
	m.gravity = Vector3(0, -speed * size * 1.2, 0)
	m.damping_min = 1.5
	m.damping_max = 3.0
	m.scale_min = 0.5
	m.scale_max = 1.2
	m.color_ramp = fade_ramp(color)
	m.scale_curve = shrink_curve()
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 0.95
	p.local_coords = false
	p.process_material = m
	p.draw_pass_1 = glow_quad(color, 0.06 * size * (1.0 if additive else 2.5), additive)
	p.visibility_aabb = AABB(Vector3.ONE * -size, Vector3.ONE * size * 2.0)
	parent.add_child(p)
	p.global_position = at
	p.emitting = true
	p.get_tree().create_timer(life + 0.3, false).timeout.connect(p.queue_free)


## A soft round dot: a billboard quad with a radial fade, drawn additive (light) or blended (dust, smoke).
static func glow_quad(color: Color, size: float, additive := true) -> QuadMesh:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = tex
	mat.albedo_color = color
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	q.material = mat
	return q


## Fades in fast, then out over the particle's life.
static func fade_ramp(color: Color) -> GradientTexture1D:
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(color, 0.0), Color(color, 1.0), Color(color, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	return gt


static func shrink_curve() -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	return ct
