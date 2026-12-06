extends Node3D
## The Demon's death, right after the final strike (demon.gd _final_strike calls it, then emits `defeated`):
##   he reels back with the sword of light in his heart: "HAYIR! Hayır… bu imkânsız!"
##   the ballroom starts to fall apart: the hall shakes, stones rain from the ceiling, pieces of the vault
##     crash down beside him, the columns crack and topple, the mirrors burst, the rune circle flickers red:
##     "Bütün gücüm…"
##   light bursts out of the cracks in his armour, he screams ("AAAAAGHHH!"), sinks and crumbles into ash;
##   a white flash, then black. (main.gd play_ending goes on from the black into the ending film.)
## Seen through its own camera, letterboxed, with subtitles; the split screens and the HUD hide meanwhile.
## Skip: Esc / Enter / Space / Cross / Options (straight to the black).

signal finished

const VOICE := "res://audio/voice/boss/%s.ogg"
const FONT := "res://ui/fonts/EBGaramond.ttf"
const STONE := "res://art/environment/polyhaven/textures/castle_wall_varriation/castle_wall_varriation_diff_1k.jpg"
const CEILING := 23.0          ## metres: where the stones fall from
const LINES := {
	"B_NO": ["İblis", "HAYIR! Hayır… bu imkânsız!", "NO! No… this is impossible!"],
	"B_POWER": ["İblis", "Bütün gücüm…", "All my power…"],
	"B_SCREAM": ["İblis", "AAAAAAGHHH!", "AAAAAAGHHH!"],
}

var demon: Node3D              ## set by demon.gd
var _main: Node
var _room: Node3D
var _cam: Camera3D
var _ui: CanvasLayer
var _sub: RichTextLabel
var _fade: ColorRect
var _voice: AudioStreamPlayer
var _done := false
var _shake := 0.0
var _cam_base := Transform3D()
var _stone: StandardMaterial3D
var _red: OmniLight3D
var _thuds := 0                ## landing stones heard in the last moment (not every one makes a sound)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 1.0
	add_to_group("boss_death")
	_room = demon.get_parent()
	_main = get_tree().get_first_node_in_group("hud")   # main.gd (the game: screens, HUDs, cards)
	if _main and "cinematic" in _main:
		_main.cinematic = self
		for layer in [_main.get("_screens"), _main.get("_huds")]:
			if layer:
				layer.visible = false
		for n in ["parchment", "_card"]:
			if _main.get(n):
				_main.get(n).visible = false
		if "_card_left" in _main:
			_main._card_left = 0.0   # the fight's last hint stays hidden
	var shield_node: Node = demon.get_node_or_null(demon.shield) if not demon.shield.is_empty() else null
	if shield_node is Node3D:
		shield_node.visible = false   # (already broken in the fury phase; never let its bubble into the shot)
	_stone = StandardMaterial3D.new()
	_stone.albedo_texture = load(STONE)
	_stone.uv1_triplanar = true
	_stone.uv1_scale = Vector3.ONE * 0.6
	_stone.albedo_color = Color(0.8, 0.76, 0.72)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(_voice)
	_build_ui()
	_cam = Camera3D.new()
	_cam.set_cull_mask_value(2, false)   # like the rooms' cameras: layer 2 is the players' front wall
	_cam.far = 300.0
	add_child(_cam)
	_cam.current = true
	_run()


func _run() -> void:
	var heart: Vector3 = demon.heart_point()
	var face := heart + Vector3(0, 2.6, -0.2)
	var body: Node3D = demon.get_node("Body")
	Sound.loop_on("boss_death_rumble", "amb_boss_loop", -6.0)
	# 1. He reels back: "HAYIR! Hayır… bu imkânsız!"
	_shot(heart + Vector3(-6.0, -2.2, 10.5), face, heart + Vector3(-4.6, -1.6, 8.6), face + Vector3(0, -0.3, 0), 3.0, 50.0)
	var reel := create_tween().set_trans(Tween.TRANS_SINE)
	reel.tween_property(body, "rotation:x", -0.16, 0.5)
	reel.tween_property(body, "rotation:x", -0.08, 1.4)
	_shake = 0.35
	await _say("B_NO", 0.1)
	if _done:
		return
	# 2. The hall falls apart: "Bütün gücüm…"
	_shot(demon.global_position + Vector3(-12.0, 12.5, 21.0), demon.global_position + Vector3(0, 5.0, -2.0),
			demon.global_position + Vector3(-10.5, 11.0, 18.5), demon.global_position + Vector3(0, 4.5, -2.0), 3.6, 64.0)
	Sound.play("crack_floor_collapse", 0.0)
	_shake = 0.6
	_red_light()
	_collapse()
	if await _wait(0.9):
		return
	_say("B_POWER", 0.0)
	var sag := create_tween().set_trans(Tween.TRANS_SINE)
	sag.tween_property(body, "rotation:x", 0.1, 1.6)
	if await _wait(2.4):
		return
	# 3. Light bursts out of him; he screams, sinks and crumbles.
	_shot(heart + Vector3(-6.2, -0.8, 4.6), face + Vector3(0, -0.8, 0), heart + Vector3(-7.6, 0.2, 6.2), face + Vector3(0, -1.8, 0), 4.6, 55.0)
	_voice_line("B_SCREAM")
	_sub_line("B_SCREAM")
	_shake = 1.0
	_beams(heart)
	demon._ash(heart)
	if await _wait(1.6):
		return
	demon._heart.visible = false
	Sound.play("chandelier_fall", -4.0)
	Sound.play("wall_break", -2.0)
	var sink := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sink.tween_property(body, "position:y", body.position.y - 3.2, 2.0)
	sink.tween_property(body, "scale", Vector3(1.1, 0.45, 1.1), 2.0)
	sink.tween_property(body, "rotation:x", -0.5, 2.0)
	if is_instance_valid(demon.final_sword):
		sink.tween_property(demon.final_sword, "global_position", demon.final_sword.global_position + Vector3.DOWN * 3.0, 2.0)
	demon._fade(1.0, 2.2)
	demon._ash(heart + Vector3(0, -1.5, 0))
	if await _wait(2.0):
		return
	# A white flash, then black.
	_sub.visible = false
	_fade.color = Color(1, 0.97, 0.9, 0)
	var flash := create_tween()
	flash.tween_property(_fade, "color:a", 1.0, 0.35)
	flash.tween_property(_fade, "color", Color(0, 0, 0, 1), 0.9)
	await flash.finished
	if is_instance_valid(demon.final_sword):
		demon.final_sword.queue_free()
	_shake = 0.0
	Sound.loop_off("boss_death_rumble")
	await _wait(0.6)
	_finish()


func end() -> void:
	_fade.color = Color.BLACK
	_finish()


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip := event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]:
		skip = true
	if skip:
		get_viewport().set_input_as_handled()
		end()


func _finish() -> void:
	if _done:
		return
	_done = true
	_voice.stop()
	Sound.loop_off("boss_death_rumble")
	if is_instance_valid(demon):
		demon._heart.visible = false
		if is_instance_valid(demon.final_sword):
			demon.final_sword.queue_free()
	if _main and "cinematic" in _main and _main.cinematic == self:
		_main.cinematic = null
	finished.emit()
	# the black stays on screen (this node stays) until main.gd frees the room for the ending


func _process(delta: float) -> void:
	if _done or not is_instance_valid(_cam):
		return
	_thuds = maxi(0, _thuds - 1) if Engine.get_process_frames() % 6 == 0 else _thuds
	var k := 0.0 if Settings.get("reduce_motion") else _shake
	_cam.global_transform = _cam_base
	if k > 0.0:
		_cam.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.12 * k
		_cam.rotate_object_local(Vector3.FORWARD, randf_range(-1, 1) * 0.012 * k)
	if is_instance_valid(_red):
		_red.light_energy = 3.0 + sin(Time.get_ticks_msec() * 0.018) * 1.5 + randf() * 1.2


# ---------------------------------------------------------------- the hall falls apart

func _collapse() -> void:
	var c: Vector3 = demon.global_position
	# stones raining from the ceiling, all over the hall, for the rest of the scene
	for i in 60:
		var at := Vector3(randf_range(-16.0, 16.0), 0, randf_range(-11.0, 24.0)) + Vector3(c.x, 0, c.z)
		get_tree().create_timer(randf_range(0.0, 6.5), true, false, true).timeout.connect(func() -> void:
			if not _done:
				_falling_stone(at, randf_range(0.6, 2.4)))
	# big pieces of the vault crash down right beside him
	for big in [[0.4, Vector3(6.5, 0, 3.0), 3.6], [1.6, Vector3(-7.0, 0, -1.5), 4.2], [3.0, Vector3(4.0, 0, -6.0), 3.2]]:
		get_tree().create_timer(big[0], true, false, true).timeout.connect(func() -> void:
			if not _done:
				_falling_stone(Vector3(c.x, 0, c.z) + big[1], big[2], true))
	var light: Node3D = _room.get_node_or_null("ChandelierLight")
	if light:
		create_tween().tween_property(light, "light_energy", 0.0, 1.4)
	# the columns crack and topple, one after another
	var decor: Node3D = _room.get_node_or_null("Decor")
	if decor:
		var k := 0
		for n in decor.get_children():
			if not (n is Node3D):
				continue
			var name_s := String(n.name)
			if name_s.begins_with("Column"):
				_topple(n, 1.2 + k * 0.55, (1.0 if k % 2 == 0 else -1.0))
				k += 1
			elif name_s.begins_with("Mirror"):
				_burst_glass(n, randf_range(0.3, 2.5))
			elif name_s.begins_with("Cornice") or name_s.begins_with("Corbel"):
				_drop_piece(n, randf_range(0.8, 4.5))
			elif name_s.begins_with("Rune") or name_s.begins_with("Glyph"):
				_flicker(n)


func _falling_stone(at: Vector3, size: float, heavy := false) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(size, size * randf_range(0.5, 0.9), size * randf_range(0.6, 1.0))
	var m := MeshInstance3D.new()
	m.mesh = box
	m.material_override = _stone
	add_child(m)
	m.global_position = Vector3(at.x, CEILING, at.z)
	m.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	var t := create_tween()
	t.tween_property(m, "global_position:y", box.size.y * 0.5, sqrt(2.0 * (CEILING - box.size.y * 0.5) / 18.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(m, "rotation", m.rotation + Vector3(randf_range(-4, 4), randf_range(-4, 4), 0), 1.4)
	t.tween_callback(func() -> void:
		if _done:
			return
		_dust(m.global_position, size)
		if heavy:
			Sound.play("chandelier_fall", 0.0)
			Sound.play("ground_slam", -2.0)
			_shake = maxf(_shake, 1.0)
		elif _thuds < 3:
			_thuds += 1
			Sound.play("thud" if randf() < 0.5 else "surf_stone", -8.0 + size * 3.0))


## A column cracks at its foot and topples over, along its wall (never across the hall).
func _topple(n: Node3D, delay: float, side: float) -> void:
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_callback(func() -> void:
		if not _done:
			Sound.play("wall_break", -6.0)
			_dust(n.global_position + Vector3(0, 1, 0), 2.5))
	t.tween_property(n, "rotation:x", side * 0.12, 0.35).set_trans(Tween.TRANS_SINE)
	t.tween_property(n, "rotation:x", side * 1.5, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		if not _done:
			Sound.play("ground_slam", -4.0)
			_shake = maxf(_shake, 0.9)
			_dust(n.global_position + Vector3(0, 0.5, side * 6.0), 4.0))


func _drop_piece(n: Node3D, delay: float) -> void:
	var t := create_tween()
	t.tween_interval(delay)
	t.tween_property(n, "position:y", n.position.y - 30.0, 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(n, "rotation:x", randf_range(-0.8, 0.8), 1.6)


## A mirror bursts: shards of glass fly, the mirror is gone.
func _burst_glass(n: Node3D, delay: float) -> void:
	get_tree().create_timer(delay, true, false, true).timeout.connect(func() -> void:
		if _done or not is_instance_valid(n):
			return
		var p := _particles(n.global_position + Vector3(0, 5, 0), Color(0.8, 0.9, 1.0, 0.9), 0.12, 60, 1.4, false)
		p.one_shot = true
		p.explosiveness = 0.9
		p.direction = Vector3.UP
		p.spread = 80.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 8.0
		p.gravity = Vector3(0, -14, 0)
		p.emitting = true
		Sound.play("crystal_break", -8.0)
		n.visible = false)


## The rune circle on the floor flickers red and dies.
func _flicker(n: Node3D) -> void:
	var t := create_tween().set_loops(6)
	t.tween_property(n, "visible", false, 0.0).set_delay(randf_range(0.05, 0.3))
	t.tween_property(n, "visible", true, 0.0).set_delay(randf_range(0.05, 0.25))
	var off := create_tween()
	off.tween_interval(4.5)
	off.tween_property(n, "visible", false, 0.0)


func _red_light() -> void:
	_red = OmniLight3D.new()
	_red.light_color = Color(1.0, 0.25, 0.12)
	_red.light_energy = 3.0
	_red.omni_range = 40.0
	add_child(_red)
	_red.global_position = demon.global_position + Vector3(0, 8.0, 6.0)


## Light bursting out of the cracks in his armour: rays and a growing glow.
func _beams(at: Vector3) -> void:
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.92, 0.7)
	glow.light_energy = 0.0
	glow.omni_range = 30.0
	add_child(glow)
	glow.global_position = at
	create_tween().tween_property(glow, "light_energy", 16.0, 3.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(1.0, 0.85, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 12:
		var ray := CylinderMesh.new()
		ray.top_radius = 0.02
		ray.bottom_radius = 0.35
		ray.height = 1.0
		var r := MeshInstance3D.new()
		r.mesh = ray
		r.material_override = mat
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pivot := Node3D.new()
		add_child(pivot)
		pivot.global_position = at + Vector3(randf_range(-1.2, 1.2), randf_range(-1.5, 2.5), randf_range(-0.4, 0.6))
		pivot.rotation = Vector3(randf_range(-1.4, 1.4), randf() * TAU, randf_range(-1.4, 1.4))
		pivot.add_child(r)
		r.position = Vector3(0, 0.5, 0)
		pivot.scale = Vector3(1, 0.01, 1)
		var grow := create_tween()
		grow.tween_interval(i * 0.18)
		grow.tween_property(pivot, "scale", Vector3(1.0, randf_range(6.0, 14.0), 1.0), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if i % 4 == 0:
			Sound.play("crystal_break", -12.0)


func _dust(at: Vector3, size: float) -> void:
	var p := _particles(at, Color(0.55, 0.5, 0.45, 0.55), 0.6 * size, int(14 + size * 6), 1.8, false)
	p.one_shot = true
	p.explosiveness = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = size * 0.5
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -1.0, 0)
	p.emitting = true
	get_tree().create_timer(3.0, true, false, true).timeout.connect(p.queue_free)


func _particles(at: Vector3, color: Color, size: float, amount: int, life: float, add: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = color
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var tex := GradientTexture2D.new()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = tex
	q.material = m
	p.mesh = q
	add_child(p)
	p.global_position = at
	return p


# ---------------------------------------------------------------- camera, words

func _shot(from: Vector3, look: Vector3, to: Vector3, look_to: Vector3, seconds: float, fov: float) -> void:
	_cam.fov = fov
	var move := func(v: float) -> void:
		var t := Transform3D(Basis(), from.lerp(to, v))
		_cam_base = t.looking_at(look.lerp(look_to, v), Vector3.UP)
	move.call(0.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(move, 0.0, 1.0, seconds)


func _say(id: String, gap: float) -> void:
	var length := _voice_line(id)
	_sub_line(id)
	await _wait(length + gap)


func _voice_line(id: String) -> float:
	_voice.stream = load(VOICE % id)
	_voice.play()
	return _voice.stream.get_length()


func _sub_line(id: String) -> void:
	var line: Array = LINES[id]
	var en := Settings.language == "en"
	_sub.text = "[center][color=#ff5a3c]%s[/color]\n%s[/center]" % [line[0], line[2] if en else line[1]]
	_sub.visible = true


func _wait(seconds: float) -> bool:
	if _done:
		return true
	await get_tree().create_timer(seconds, true, false, true).timeout
	return _done


func _build_ui() -> void:
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 90
		if not top:
			bar.offset_top = -90
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(bar)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -760
	_sub.offset_right = 760
	_sub.offset_top = -215
	_sub.offset_bottom = -105
	_sub.add_theme_font_override("normal_font", load(FONT))
	_sub.add_theme_font_size_override("normal_font_size", 44)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub.visible = false
	_ui.add_child(_sub)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
