extends Node
## Spirit mode visuals for Nox (Lira). A child node of lira_nox.tscn; it only listens to lira.gd's
## spirit_changed signal and reads her state, so lira.gd needs no change.
##
## Spirit out:   the body dissolves into dust that evaporates, a translucent ghost Nox hovers where
##               the spirit is (hover / fly animations, tilts toward where it moves, mist trail).
## Spirit back:  the ghost flies home and shrinks, the dust gathers and the body forms again.
## Spirit jump:  (body "jumps to the spirit") the dust streams to the spirit's spot, gathers and the
##               body forms there.
## While the dust gathers and the body forms again (about 2 s) the body can't move (speed and jump_height are
## set to 0 meanwhile) and pressing the spirit button again is refused.

const NOX_SCENE := preload("res://scenes/characters/nox.glb")
const GHOST_SHADER := preload("res://scenes/characters/fx/ghost.gdshader")
const DISSOLVE_SHADER := preload("res://scenes/characters/fx/dissolve.gdshader")

@export var dissolve_time := 1.1       ## body -> dust
@export var gather_time := 0.75        ## dust flies together
@export var reform_time := 0.7         ## body forms again
@export var move_threshold := 0.6      ## spirit speed (m/s) that switches hover -> fly
@export var moved_distance := 0.5      ## body ended further than this from where it left = it "jumped"
@export var ghost_alpha := 0.45
@export var lean_max := 0.5            ## radians (about 29 degrees): how far she leans toward where she moves
@export var spin_speed := 1.4          ## turns per second while she rises or sinks
@export var vanish_after := 0.3        ## seconds after Nox's death animation starts: the body starts turning to smoke and dust
@export var death_dissolve_time := 1.6 ## how long she takes to disappear (revive() gathers the dust and forms her again)

enum State { BODY, DISSOLVING, SPIRIT, RETURNING }

var _state := State.BODY
var _lira: CharacterBody3D
var _model: Node3D
var _meshes: Array[MeshInstance3D] = []
var _tex := {}                 ## mesh -> [albedo, normal] of the original material (read once, before any override)
var _origin := Vector3.ZERO
var _vanished := false
var _saved_layer := 1
var _saved_speed := 0.0
var _saved_jump := 0.0
var _tween: Tween
var _noise: NoiseTexture2D
var _dust_tex: GradientTexture2D
var _pivot: Node3D
var _rig: Node3D
var _base_yaw := 0.0
var _spin := 0.0
var _anim: AnimationPlayer
var _anim_names := {}
var _anim_current := ""
var _mist: GPUParticles3D
var _ghost_mats: Array[ShaderMaterial] = []
var _ring: MeshInstance3D
var _timer_box: PanelContainer
var _timer_label: Label
var _timer_bar: ProgressBar
var _timer_style: StyleBoxFlat


func _ready() -> void:
	_lira = get_parent() as CharacterBody3D
	_model = _lira.get_node("Model")
	_collect(_model, _meshes)
	for m in _meshes:
		var src := m.get_active_material(0) as BaseMaterial3D
		if src:
			_tex[m] = [src.albedo_texture, src.normal_texture]
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	_noise = NoiseTexture2D.new()
	_noise.noise = fn
	_noise.seamless = true
	_noise.width = 256
	_noise.height = 256
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_dust_tex = GradientTexture2D.new()
	_dust_tex.gradient = g
	_dust_tex.fill = GradientTexture2D.FILL_RADIAL
	_dust_tex.fill_from = Vector2(0.5, 0.5)
	_dust_tex.fill_to = Vector2(0.5, 0.0)
	_dust_tex.width = 64
	_dust_tex.height = 64
	await get_tree().process_frame           # lira.gd builds `spirit` in her own _ready
	_build_spirit_visual()
	_lira.spirit_changed.connect(_on_spirit_changed)
	var animator := _lira.get_node_or_null("Animator")
	if animator and animator.has_signal("died"):
		animator.died.connect(_on_died)
		animator.revived.connect(_on_revived)


func _process(delta: float) -> void:
	if _pivot == null or not (_state == State.DISSOLVING or _state == State.SPIRIT):
		return
	var vel: Vector3 = _lira.spirit.velocity
	var moving := vel.length() > move_threshold
	# She keeps facing the way her body faced and leans toward where she drifts (forward/back/left/right).
	var local := Basis(Vector3.UP, _base_yaw).inverse() * vel
	var top: float = _lira.SPIRIT_SPEED
	var pitch := -clampf(-local.z / top, -1.0, 1.0) * lean_max     # forward = lean forward
	var roll := -clampf(local.x / top, -1.0, 1.0) * lean_max       # right = lean right
	_pivot.rotation.y = _base_yaw
	_pivot.rotation.x = lerpf(_pivot.rotation.x, pitch, 1.0 - exp(-7.0 * delta))
	_pivot.rotation.z = lerpf(_pivot.rotation.z, roll, 1.0 - exp(-7.0 * delta))
	# Going up or down she spins on her own axis; when she stops she finishes the turn.
	if absf(vel.y) > 0.5:
		_spin += TAU * spin_speed * delta * signf(vel.y)
	else:
		_spin = lerpf(_spin, roundf(_spin / TAU) * TAU, 1.0 - exp(-5.0 * delta))
	_rig.rotation.y = _spin
	_update_countdown()
	if _anim_current != "spirit_emerge" or not _anim.is_playing():
		_play("spirit_idle")
	_mist.emitting = moving


# ---------------------------------------------------------------- spirit visual
func _build_spirit_visual() -> void:
	var spirit: Node3D = _lira.spirit
	for c in spirit.get_children():
		if c is MeshInstance3D:
			c.visible = false                  # lira.gd's placeholder capsule
	_pivot = Node3D.new()
	_pivot.name = "SpiritVisual"
	spirit.add_child(_pivot)
	var rig := NOX_SCENE.instantiate()
	rig.position = Vector3(0, -0.30, 0)        # her hips sit on the spirit's centre
	_pivot.add_child(rig)
	_rig = rig
	var ghost: Array[MeshInstance3D] = []
	_collect(rig, ghost)
	for m in ghost:
		var gm := _ghost_material(m)
		_ghost_mats.append(gm)
		m.material_override = gm
	_ring = _make_ring()
	spirit.add_child(_ring)
	_build_timer_ui()
	_anim = rig.find_child("AnimationPlayer", true, false)
	for n in _anim.get_animation_list():
		var key := String(n).trim_suffix("_loop")
		_anim_names[key] = n
		if key != String(n):
			_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_mist = _make_mist()
	_mist.position = Vector3(0, -0.05, 0)
	_pivot.add_child(_mist)


## Countdown: a ring around the spirit shrinks with the time left; the last 1.2 s the ghost turns orange and blinks.
func _update_countdown() -> void:
	var f: float = _lira.spirit_fraction()
	_update_timer_ui(f)
	_ring.visible = true
	_ring.scale = Vector3.ONE * lerpf(0.2, 1.0, f)
	var urgency := clampf(1.0 - f / 0.24, 0.0, 1.0)          # 0.24 of 5 s = the last 1.2 s
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02 * (1.0 + urgency))
	var tint := Color(0.55, 0.92, 1.0).lerp(Color(1.0, 0.5, 0.25), urgency)
	for gm in _ghost_mats:
		gm.set_shader_parameter("tint", tint)
		gm.set_shader_parameter("alpha", ghost_alpha + urgency * 0.25 * blink)
	(_ring.material_override as StandardMaterial3D).albedo_color = Color(tint.r, tint.g, tint.b, 0.55 + 0.3 * urgency * blink)


## Small panel in Lira's half of the screen while the spirit is out: seconds left and a bar.
func _build_timer_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	_timer_box = PanelContainer.new()
	_timer_box.visible = false
	_timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_style = StyleBoxFlat.new()
	_timer_style.bg_color = Color(0.04, 0.07, 0.12, 0.72)
	_timer_style.set_corner_radius_all(12)
	_timer_style.set_border_width_all(2)
	_timer_style.border_color = Color(0.55, 0.92, 1.0, 0.9)
	_timer_style.content_margin_left = 16
	_timer_style.content_margin_right = 16
	_timer_style.content_margin_top = 8
	_timer_style.content_margin_bottom = 10
	_timer_box.add_theme_stylebox_override("panel", _timer_style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_box.add_child(col)
	var title := Label.new()
	title.text = String(Settings.t("spirit_time"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.65, 0.95, 1.0))
	col.add_child(title)
	_timer_label = Label.new()
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 40)
	_timer_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_timer_label.add_theme_constant_override("outline_size", 6)
	col.add_child(_timer_label)
	_timer_bar = ProgressBar.new()
	_timer_bar.show_percentage = false
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = 1.0
	_timer_bar.custom_minimum_size = Vector2(150, 10)
	col.add_child(_timer_bar)
	layer.add_child(_timer_box)


func _update_timer_ui(f: float) -> void:
	if _timer_box == null:
		return
	var out := _state == State.DISSOLVING or _state == State.SPIRIT
	_timer_box.visible = out
	if not out:
		return
	var seconds: float = f * float(_lira.SPIRIT_TIME)
	var urgency := clampf(1.0 - f / 0.24, 0.0, 1.0)
	var blink := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02)
	var c := Color(0.65, 0.95, 1.0).lerp(Color(1.0, 0.5, 0.25), urgency)
	_timer_label.text = "%.1f" % seconds
	_timer_label.add_theme_color_override("font_color", c)
	_timer_bar.value = f
	_timer_style.border_color = Color(c.r, c.g, c.b, 0.55 + 0.4 * urgency * blink)
	# sits at the top of Lira's half of the screen (or the middle when the screen isn't split)
	var win := _timer_box.get_viewport().get_visible_rect().size
	var cx := win.x * 0.5
	if Settings.split_screen:
		cx = win.x * (0.25 if Settings.swapped else 0.75)
	_timer_box.position = Vector2(cx - _timer_box.size.x * 0.5, 24.0)


func _make_ring() -> MeshInstance3D:
	var r := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.46
	tm.outer_radius = 0.5
	r.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(0.55, 0.92, 1.0, 0.55)
	mat.disable_receive_shadows = true
	r.material_override = mat
	r.visible = false
	return r


func _ghost_material(m: MeshInstance3D) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	var src := m.get_active_material(0) as BaseMaterial3D
	if src:
		mat.set_shader_parameter("albedo_tex", src.albedo_texture)
	mat.set_shader_parameter("alpha", ghost_alpha)
	mat.set_shader_parameter("tint_mix", 0.55)
	mat.set_shader_parameter("glow", 0.4)
	return mat


func _play(key: String) -> void:
	if key == _anim_current or not _anim_names.has(key):
		return
	_anim_current = key
	_anim.play(_anim_names[key], 0.2)


# ---------------------------------------------------------------- spirit out: body -> dust
func _on_spirit_changed(is_out: bool) -> void:
	if is_out:
		if _state == State.RETURNING:
			_lira.recall_spirit.call_deferred()      # still forming: refuse
			return
		_start_dissolve()
	else:
		_start_return()


func _start_dissolve() -> void:
	_kill_tween()
	_origin = _lira.global_position
	_state = State.DISSOLVING
	_base_yaw = _lira.global_rotation.y
	_spin = 0.0
	_rig.rotation.y = 0.0
	_pivot.rotation = Vector3(0.0, _base_yaw, 0.0)
	_pivot.scale = Vector3.ONE * 0.4
	_anim_current = ""
	_play("spirit_emerge")
	create_tween().tween_property(_pivot, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_set_dissolve_materials(0.0)
	_dust_burst(_origin + Vector3.UP * 0.3, 380, 2.6)
	_tween = create_tween()
	_tween.tween_method(_set_progress, 0.0, 1.0, dissolve_time)
	_tween.tween_callback(_on_dissolved)


func _on_dissolved() -> void:
	_model.visible = false
	_saved_layer = _lira.collision_layer if _lira.collision_layer != 0 else _saved_layer
	_lira.collision_layer = 0
	if _state == State.DISSOLVING:
		_state = State.SPIRIT


# ---------------------------------------------------------------- spirit back: dust -> body
func _start_return() -> void:
	if _state == State.BODY or _state == State.RETURNING:
		return
	_kill_tween()
	_ring.visible = false
	var target := _lira.global_position
	var moved := target.distance_to(_origin) > moved_distance
	var ghost_from: Vector3 = _lira.spirit.global_position
	_state = State.RETURNING
	_saved_speed = _lira.speed
	_saved_jump = _lira.jump_height
	_lira.speed = 0.0                           # she is still forming
	_lira.jump_height = 0.0
	_return_sequence(moved, ghost_from, target)


func _return_sequence(moved: bool, ghost_from: Vector3, target: Vector3) -> void:
	var ghost := _spawn_ghost(ghost_from)
	var hips := Vector3.UP * 0.3
	var t := create_tween().set_parallel(true)
	var dur := 0.3 if moved else 0.45
	t.tween_property(ghost, "global_position", target + hips, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(ghost, "scale", Vector3.ONE * 0.05, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	ghost.queue_free()
	if moved:
		await _dust_stream(_origin + hips, target + hips, 0.7)
	await _reform_at(target)
	_lira.speed = _saved_speed
	_lira.jump_height = _saved_jump
	_state = State.BODY


## The dust gathers at `target` and the body forms out of it.
func _reform_at(target: Vector3) -> void:
	var hips := Vector3.UP * 0.3
	_dust_gather(target + hips)
	await get_tree().create_timer(gather_time).timeout
	_model.visible = true
	_set_dissolve_materials(1.0)
	_flash(target + hips)
	_dust_burst(target + hips, 90, 1.0, true)
	var r := create_tween()
	r.tween_method(_set_progress, 1.0, 0.0, reform_time)
	await r.finished
	_clear_dissolve_materials()
	_lira.collision_layer = _saved_layer


# ---------------------------------------------------------------- death: the body turns to smoke and dust
func _on_died() -> void:
	if _state != State.BODY:
		return
	await get_tree().create_timer(vanish_after).timeout
	var animator := _lira.get_node("Animator")
	if not animator._dead or _vanished:
		return
	_vanished = true
	var pos := _lira.global_position
	_set_dissolve_materials(0.0)
	for m in _meshes:                                   # embers at the edge instead of the cyan teleport glow
		var mat := m.material_override as ShaderMaterial
		mat.set_shader_parameter("edge_color", Color(1.0, 0.5, 0.22))
		mat.set_shader_parameter("edge_color2", Color(0.55, 0.5, 0.75))
	_dust_burst(pos + Vector3.UP * 0.3, 420, 2.4)
	_smoke(pos + Vector3.UP * 0.4, 140, 2.6)
	var t := create_tween()
	t.tween_method(_set_progress, 0.0, 1.0, death_dissolve_time)
	await t.finished
	_model.visible = false
	_saved_layer = _lira.collision_layer if _lira.collision_layer != 0 else _saved_layer
	_lira.collision_layer = 0


## Soft grey-violet smoke puffs that grow and drift up.
func _smoke(pos: Vector3, amount: int, life: float) -> void:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.14, 0.32, 0.14)
	m.direction = Vector3.UP
	m.spread = 60.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.3
	m.gravity = Vector3(0, 0.35, 0)
	m.damping_min = 0.3
	m.damping_max = 0.8
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.9
	m.turbulence_noise_scale = 2.0
	m.scale_min = 0.8
	m.scale_max = 1.6
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.25))
	sc.add_point(Vector2(1, 1.8))
	var sct := CurveTexture.new()
	sct.curve = sc
	m.scale_curve = sct
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.4, 0.34, 0.5, 0.0), Color(0.42, 0.36, 0.52, 0.5), Color(0.25, 0.24, 0.32, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = _dust_tex
	q.material = qm
	var p := _particles(amount, life, true, m)
	p.explosiveness = 0.3
	p.draw_pass_1 = q
	_spawn(p, pos, life + 0.6)


func _on_revived() -> void:
	if not _vanished:
		return
	_vanished = false
	_saved_speed = _lira.speed
	_saved_jump = _lira.jump_height
	_lira.speed = 0.0
	_lira.jump_height = 0.0
	await _reform_at(_lira.global_position)
	_lira.speed = _saved_speed
	_lira.jump_height = _saved_jump


func _spawn_ghost(pos: Vector3) -> Node3D:
	var root := Node3D.new()
	var rig := NOX_SCENE.instantiate()
	rig.position = Vector3(0, -0.30, 0)
	root.add_child(rig)
	var ms: Array[MeshInstance3D] = []
	_collect(rig, ms)
	for m in ms:
		m.material_override = _ghost_material(m)
	var ap: AnimationPlayer = rig.find_child("AnimationPlayer", true, false)
	for n in ap.get_animation_list():
		if String(n).begins_with("spirit_land"):
			ap.play(n)
	_lira.get_parent().add_child(root)
	root.global_position = pos
	root.scale = _pivot.scale
	root.rotation.y = _pivot.rotation.y
	return root


# ---------------------------------------------------------------- dissolve material helpers
func _set_dissolve_materials(progress: float) -> void:
	for m in _meshes:
		var mat := ShaderMaterial.new()
		mat.shader = DISSOLVE_SHADER
		if _tex.has(m):
			mat.set_shader_parameter("albedo_tex", _tex[m][0])
			mat.set_shader_parameter("normal_tex", _tex[m][1])
		mat.set_shader_parameter("noise_tex", _noise)
		mat.set_shader_parameter("progress", progress)
		m.material_override = mat


func _set_progress(p: float) -> void:
	for m in _meshes:
		if m.material_override:
			(m.material_override as ShaderMaterial).set_shader_parameter("progress", p)


func _clear_dissolve_materials() -> void:
	for m in _meshes:
		m.material_override = null


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()


func _collect(n: Node, out: Array[MeshInstance3D]) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_collect(c, out)


# ---------------------------------------------------------------- particles
func _dust_material(shape: int, radius: Vector3, gather := false) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.emission_shape = shape
	if shape == ParticleProcessMaterial.EMISSION_SHAPE_BOX:
		m.emission_box_extents = radius
	else:
		m.emission_sphere_radius = radius.x
	m.direction = Vector3.UP
	m.spread = 180.0
	if gather:
		m.initial_velocity_min = 0.0
		m.initial_velocity_max = 0.2
		m.radial_accel_min = -5.5
		m.radial_accel_max = -8.0
		m.damping_min = 0.5
		m.damping_max = 1.5
	else:
		m.initial_velocity_min = 0.05
		m.initial_velocity_max = 0.5
		m.gravity = Vector3(0, 0.55, 0)         # dust rises: it evaporates
		m.damping_min = 0.4
		m.damping_max = 1.2
		m.turbulence_enabled = true
		m.turbulence_noise_strength = 0.8
		m.turbulence_noise_scale = 2.5
	m.scale_min = 0.6
	m.scale_max = 1.4
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.0))
	sc.add_point(Vector2(0.15, 1.0))
	sc.add_point(Vector2(1, 0.0))
	var sct := CurveTexture.new()
	sct.curve = sc
	m.scale_curve = sct
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.5, 0.95, 1.0, 0.0), Color(0.5, 0.9, 1.0, 0.55), Color(0.95, 0.8, 0.5, 0.4), Color(1.0, 0.9, 0.7, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	return m


func _dust_mesh() -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(0.032, 0.032)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _dust_tex
	mat.disable_receive_shadows = true
	q.material = mat
	return q


func _particles(amount: int, lifetime: float, one_shot: bool, mat: ParticleProcessMaterial) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.7 if one_shot else 0.0
	p.local_coords = false
	p.process_material = mat
	p.draw_pass_1 = _dust_mesh()
	p.visibility_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	p.emitting = false
	return p


func _spawn(p: GPUParticles3D, pos: Vector3, free_after: float) -> void:
	_lira.get_parent().add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(free_after).timeout.connect(p.queue_free)


func _dust_burst(pos: Vector3, amount: int, life: float, sparkle := false) -> void:
	var m := _dust_material(ParticleProcessMaterial.EMISSION_SHAPE_BOX, Vector3(0.12, 0.3, 0.12))
	if sparkle:
		m.initial_velocity_min = 0.6
		m.initial_velocity_max = 1.6
		m.gravity = Vector3(0, -0.2, 0)
	_spawn(_particles(amount, life, true, m), pos, life + 0.5)


func _dust_gather(pos: Vector3) -> void:
	var m := _dust_material(ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE, Vector3(0.95, 0, 0), true)
	var p := _particles(300, gather_time + 0.1, true, m)
	p.explosiveness = 0.35
	_spawn(p, pos, gather_time + 0.8)


func _dust_stream(from: Vector3, to: Vector3, time: float) -> void:
	var m := _dust_material(ParticleProcessMaterial.EMISSION_SHAPE_SPHERE, Vector3(0.1, 0, 0))
	m.gravity = Vector3.ZERO
	var p := _particles(160, 0.6, false, m)
	p.explosiveness = 0.0
	_lira.get_parent().add_child(p)
	p.global_position = from
	p.emitting = true
	var t := create_tween()
	t.tween_property(p, "global_position", to, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await t.finished
	p.emitting = false
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _make_mist() -> GPUParticles3D:
	var m := _dust_material(ParticleProcessMaterial.EMISSION_SHAPE_SPHERE, Vector3(0.08, 0, 0))
	m.gravity = Vector3(0, 0.1, 0)
	m.initial_velocity_max = 0.15
	var p := _particles(50, 0.9, false, m)
	p.explosiveness = 0.0
	p.emitting = false
	return p


func _flash(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.95, 1.0)
	l.omni_range = 3.0
	l.light_energy = 0.0
	_lira.get_parent().add_child(l)
	l.global_position = pos
	var t := create_tween()
	t.tween_property(l, "light_energy", 4.0, 0.15)
	t.tween_property(l, "light_energy", 0.0, 0.6)
	t.tween_callback(l.queue_free)
