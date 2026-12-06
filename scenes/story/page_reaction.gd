extends Node
## After a story page's cinematic: a short scene in the room itself. Kaya holds the torn page in his hand,
## Lira hovers over it, and they react. Then it fades back to the game.
##   page 1 (bedroom): a shock; she darts up to his face; both at once: "Bu… gerçek mi?"
##   scroll 5 (iron gallery): the scroll in his hand burns into the old Giant King's steel gloves
##     (scenes/parts/hand_weapon.gd), they fly onto his fists and he learns the steel punch.
## Kept short; pages whose reaction can be played instead of watched use scenes/story/page_banter.gd.
## main.gd starts it when the page cinematic ends (only pages listed in SCENES).
## The players are frozen meanwhile and stay where the scene put them. Skip: Options / Esc / Enter / Cross.

signal finished

const VOICE := "res://audio/voice/pages/%s.ogg"
const SFX := "res://audio/sfx/%s.ogg"
## Per page: where Kaya stands and which way he faces (degrees around Y: 0 = toward the back wall,
## 180 = toward the open front); Lira hovers in front of him.
const SCENES := {
	1: {"kaya": Vector3(-2.0, 0, 3.0), "facing": 0.0},
	5: {"kaya": Vector3(8.0, 0, -2.5), "facing": 180.0},
}
## Subtitles: who, Turkish, English (the voice files have the same names).
const LINES := {
	"R1_KAYA": ["Kaya & Lira", "Bu… gerçek mi?", "Is that… real?"],
}
const WHO_COLOR := {"Kaya": "#ffb873", "Lira": "#8cccff", "Kaya & Lira": "#ffd27a"}
const HOLD_POSE := 0.45       ## Kaya's press_button animation frozen here: his hand held out in front of his chest
const PAPER_WIDTH := 0.95     ## metres: a page of a human-sized book is small in a giant's hand

@export var number := 1
var room: Node3D
var paper_texture: Texture2D   ## the parchment piece this page gives (main.gd)

var _done := false
var _ui: CanvasLayer
var _fade: ColorRect
var _sub: RichTextLabel
var _cam: Camera3D
var _cam_tween: Tween
var _look := Vector3.ZERO
var _kaya: CharacterBody3D
var _lira: CharacterBody3D
var _paper: Node3D
var _glow: OmniLight3D
var _sheet: Sprite3D          ## the page itself, in his hand
var _voices: Array[AudioStreamPlayer] = []
var _shake := 0.0
var _hand := Vector3.ZERO
var _head := Vector3.ZERO
var _gloves: Node3D           ## scroll 5: the two gloves floating out of the burning scroll


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kaya = room.get_node("Kaya")
	_lira = room.get_node("Lira")
	_build_ui()
	_run()


func _run() -> void:
	var data: Dictionary = SCENES[number]
	_freeze(true)
	_stage(data.kaya, deg_to_rad(data.facing))
	await get_tree().process_frame          # the held pose is applied: find his hand and head
	await get_tree().process_frame
	_hand = _bone("hand_R")
	_head = _bone("head_2")
	_lira.global_position = _hand + _local(-0.3, 0.4, 0.0)       # hovering just over the page
	# Shot 1: the page in his hand, Lira over it, his face behind.
	_shot(_hand + _local(-4.2, 1.3, 2.8), _hand + _local(-0.6, 0.7, -0.4), _hand + _local(-3.6, 1.2, 2.4), 2.0, 44.0)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.3)
	if await _wait(1.0):
		return
	if await call("_scene_%d" % number):
		return
	_sub.visible = false
	# A beat of silence, then he lowers the page.
	_anim(_kaya).play("idle", 0.4)
	if await _wait(0.4):
		return
	_end()


## Page 1: a shock; she darts up in front of his face, he flinches; they look at each other and say it together.
func _scene_1() -> bool:
	_sfx("story_shock", -2.0)
	var face := _head + _local(0, -0.25, 1.25)
	_jolt(face)
	_shake = 0.35
	if await _wait(0.25):
		return true
	var her := face + Vector3(0, 0.2, 0)
	_shot(her + _local(-1.5, 0.3, -1.1), her, her + _local(-1.3, 0.25, -0.95), 0.6, 40.0)   # her, startled
	if await _wait(0.5):
		return true
	var mid := (_head + face) * 0.5
	_shot(mid + _local(4.4, 1.1, 2.6), mid + Vector3(0, -0.1, 0), mid + _local(3.8, 0.95, 2.2), 2.8, 42.0)   # both faces
	return await _say(["R1_KAYA", "R1_LIRA"], "R1_KAYA", 0.2)


## Scroll 5: the scroll glows and burns away in his hand; the steel gloves form out of the fire in front of
## him, fly onto his fists, and he strikes once with them.
func _scene_5() -> bool:
	_sfx("story_magic", -2.0)
	var paper := _sheet
	var heat := create_tween().set_parallel()
	if _glow:
		heat.tween_property(_glow, "light_color", Color(1.0, 0.45, 0.12), 0.7)
		heat.tween_property(_glow, "light_energy", 7.0, 0.7)
	if paper:
		heat.tween_property(paper, "modulate", Color(1.0, 0.55, 0.25), 0.7)
	var sparks := _embers(_hand + _local(0, 0.25, 0.3))
	var front := _hand + _local(0, 0.35, 1.0)        # where the gloves form: in front of his chest
	_shot(front + _local(2.6, 1.0, 4.3), front, front + _local(2.2, 0.9, 3.7), 1.5, 44.0)
	if await _wait(0.75):
		return true
	# The scroll burns away; the gloves form out of the fire.
	_sfx("intro_burn", -2.0)
	_flash_light(_hand + _local(0, 0.4, 0.6))
	if paper:
		var burn := create_tween().set_parallel()
		burn.tween_property(paper, "modulate:a", 0.0, 0.3)
		burn.tween_property(paper, "scale", Vector3(0.3, 0.3, 0.3), 0.3)
	_gloves = _make_gloves(front)
	if await _wait(0.85):
		return true
	# They fly onto his fists.
	_sfx("ground_slam", -6.0)
	var fly := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	for g in _gloves.get_children():
		fly.tween_property(g, "global_position", _bone("hand_" + String(g.name)), 0.32)
		fly.tween_property(g, "scale", Vector3.ONE * 0.85, 0.32)
	if await _wait(0.32):
		return true
	_gloves.queue_free()
	_gloves = null
	if is_instance_valid(sparks):
		sparks.emitting = false
	if is_instance_valid(_paper):
		_paper.queue_free()
	_kaya.learn("punch")
	_anim(_kaya).play("idle", 0.15)
	_shake = 0.35
	_sfx("final_blow", -6.0)
	var w: Node = _kaya.get("_weapon")
	if w and w.has_method("flare"):
		w.flare()
	var chest := _bone("head_2") + Vector3(0, -1.3, 0)   # the whole giant, head to fists
	_shot(chest + _local(-3.0, 0.4, 6.2), chest, chest + _local(-2.6, 0.3, 5.6), 1.6, 52.0)
	if await _wait(0.35):
		return true
	_kaya.play_attack("heavy", "R")                   # one strike with the King's fists
	return await _wait(1.1)


## The two gloves (the same models as in his hands, hand_weapon.gd), floating and turning in front of him.
func _make_gloves(at: Vector3) -> Node3D:
	var shape: CollisionShape3D = _kaya.get_node_or_null("Collision")
	var height: float = shape.shape.height if shape and shape.shape is CapsuleShape3D else 5.0
	var maker: Node3D = load("res://scenes/parts/hand_weapon.gd").new()
	maker.set("_height", height)
	maker.name = "FloatingGloves"
	room.add_child(maker)
	for side in ["L", "R"]:
		var g: Node3D = maker.call("_glove")
		g.name = side
		maker.add_child(g)
		var sign := -1.0 if side == "L" else 1.0
		g.global_position = at + _local(sign * 0.55, 0, 0)
		g.rotation = Vector3(0.3, 0, sign * -0.4)
		g.scale = Vector3.ONE * 0.01
		var grow := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		grow.tween_property(g, "scale", Vector3.ONE, 0.45)
		var spin := create_tween().set_loops(4)
		spin.tween_property(g, "rotation:y", g.rotation.y + TAU, 1.2).from(g.rotation.y)
	maker.call("_set_power", 0.4)                     # the steel glows as it forms
	return maker


## A short burst of warm light at `at`.
func _flash_light(at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.25)
	l.omni_range = 5.0
	l.light_energy = 9.0
	room.add_child(l)
	l.global_position = at
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.6)
	t.tween_callback(l.queue_free)


## Embers rising from the burning scroll.
func _embers(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 1.1
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 0.55, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.1)
	mat.emission_energy_multiplier = 3.0
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mesh.material = mat
	p.mesh = mesh
	room.add_child(p)
	p.global_position = at
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)
	return p


## Plays voice lines together, shows the subtitle; true if the scene was ended meanwhile.
func _say(ids: Array, subtitle: String, gap: float) -> bool:
	var length := 0.0
	for id in ids:
		length = maxf(length, _voice(id))
	var line: Array = LINES[subtitle]
	var en := Settings.language == "en"
	_sub.text = "[center][color=%s]%s[/color]\n%s[/center]" % [WHO_COLOR.get(line[0], "#ffffff"), line[0], line[2] if en else line[1]]
	_sub.visible = true
	return await _wait(length + gap)


## A point relative to Kaya: metres to his right, up, and forward.
func _local(right: float, up: float, forward: float) -> Vector3:
	var b := _kaya.global_transform.basis.orthonormalized()
	return b.x * right + Vector3.UP * up - b.z * forward


## A bone's position in the world (Kaya's skeleton).
func _bone(name: String) -> Vector3:
	var skel := _kaya.find_child("Skeleton3D", true, false) as Skeleton3D
	var i := skel.find_bone(name)
	if i < 0:
		return _kaya.global_position + Vector3(0.8, 3.0 if name.begins_with("hand") else 4.4, 0)
	return skel.global_transform * skel.get_bone_global_pose(i).origin


## The players stop reading the controllers; their animators stop driving the models.
func _freeze(on: bool) -> void:
	for body in [_kaya, _lira]:
		body.set_physics_process(not on)
		body.set_process_unhandled_input(not on)
		body.velocity = Vector3.ZERO
		var animator: Node = body.get_node_or_null("Animator")
		if animator:
			animator.set_process(not on)
			animator.set_physics_process(not on)
			animator.set_process_unhandled_input(not on)


## Kaya stands with the page held out; Lira hovers in front of him at the height of his hand.
func _stage(kaya_at: Vector3, facing: float) -> void:
	if _lira.get("spirit") != null and is_instance_valid(_lira.spirit) and _lira.has_method("recall_spirit"):
		_lira.recall_spirit(true)
	if _lira.get("carrier") != null and _kaya.has_method("let_go"):
		_kaya.let_go(_lira)
	_kaya.global_position = kaya_at
	_kaya.rotation = Vector3(0, facing, 0)
	_lira.rotation = Vector3(0, facing + PI, 0)              # faces him
	var ap := _anim(_kaya)
	ap.play("press_button")
	ap.seek(HOLD_POSE, true)
	ap.pause()
	var lp := _anim(_lira)
	if lp.has_animation("glide"):                              # wings spread, hovering in place
		lp.play("glide")
		lp.get_animation("glide").loop_mode = Animation.LOOP_LINEAR
	_hold_paper()


## The torn page (its parchment piece) in Kaya's right hand.
func _hold_paper() -> void:
	var skel := _kaya.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or paper_texture == null:
		return
	var hand := BoneAttachment3D.new()
	hand.name = "HeldPage"
	hand.bone_name = "hand_R"
	skel.add_child(hand)
	var holder := Node3D.new()
	hand.add_child(holder)
	var s := 1.0 / maxf(skel.global_transform.basis.get_scale().x, 0.001)
	holder.scale = Vector3(s, s, s)                         # undo the model's scale: sizes below are in metres
	var sprite := Sprite3D.new()
	sprite.texture = paper_texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(paper_texture.get_image().get_used_rect())
	sprite.pixel_size = PAPER_WIDTH / maxf(sprite.region_rect.size.x, 1.0)
	sprite.shaded = false
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED       # always readable from the camera
	sprite.position = Vector3(0, 0.25, 0.3)
	holder.add_child(sprite)
	_sheet = sprite
	var glow := OmniLight3D.new()                             # the page glows faintly, like in the cinematic
	glow.light_color = Color(1.0, 0.8, 0.45)
	glow.light_energy = 1.6
	glow.omni_range = 2.2
	glow.position = Vector3(0, 0.4, 0.25)
	holder.add_child(glow)
	_glow = glow
	_paper = hand


## He flinches back from the page; she darts up to his face. Then they face each other.
func _jolt(face: Vector3) -> void:
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_kaya, "global_position", _kaya.global_position - _local(0, 0, 0.3), 0.25)
	t.tween_property(_lira, "global_position", face, 0.35)
	var lp := _anim(_lira)
	lp.speed_scale = 2.2                                       # her wings beat fast from the fright
	get_tree().create_timer(1.4).timeout.connect(func() -> void: lp.speed_scale = 1.0)


## Ends at once, without the fade (tests).
func end(_which := "") -> void:
	if _done:
		return
	_done = true
	_cleanup()
	finished.emit()
	queue_free()


func _cleanup() -> void:
	for p in _voices:
		p.stop()
	if is_instance_valid(_paper):
		_paper.queue_free()
	if is_instance_valid(_gloves):
		_gloves.queue_free()
	_anim(_kaya).play("idle")
	_anim(_lira).speed_scale = 1.0
	_freeze(false)
	if is_instance_valid(_cam):
		_cam.queue_free()


func _end() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25)
	await t.finished
	_cleanup()
	finished.emit()                                           # main.gd puts its cameras back here
	_sub.visible = false
	var out := create_tween()
	out.tween_property(_fade, "color:a", 0.0, 0.3)
	await out.finished
	queue_free()


func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_START, JOY_BUTTON_A]) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_SPACE])
	if skip:
		get_viewport().set_input_as_handled()
		_end()


func _process(delta: float) -> void:
	if not is_instance_valid(_cam):
		return
	var jitter := Vector3.ZERO
	if _shake > 0.0:
		_shake -= delta
		jitter = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.12 * (_shake / 0.35)
		if Settings.reduce_motion:
			jitter *= 0.25
	_cam.look_at(_look + jitter)


# ---------------------------------------------------------------- helpers

func _wait(seconds: float) -> bool:
	await get_tree().create_timer(seconds).timeout
	return _done


## Camera: jumps to `from` looking at `target`, then glides to `to` (fov eases to `fov`).
func _shot(from: Vector3, target: Vector3, to: Vector3, seconds: float, fov: float) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.set_cull_mask_value(2, false)   # like the rooms' own cameras: layer 2 is the front wall only the players' cameras see
		room.add_child(_cam)
		_cam.current = true
		_cam.fov = 52.0
	if _cam_tween:
		_cam_tween.kill()
	_cam.global_position = from
	_look = target
	_cam.look_at(_look)
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(_cam, "global_position", to, seconds)
	_cam_tween.tween_property(_cam, "fov", fov, minf(seconds, 0.4))


func _anim(body: Node3D) -> AnimationPlayer:
	return body.get_node("Model").find_child("AnimationPlayer", true, false)


func _bus(name: String) -> StringName:
	return StringName(name) if AudioServer.get_bus_index(name) != -1 else &"Master"


func _voice(id: String) -> float:
	var p := AudioStreamPlayer.new()
	p.stream = load(VOICE % id)
	p.bus = _bus("SFX")
	p.volume_db = 1.0
	add_child(p)
	p.play()
	_voices.append(p)
	return p.stream.get_length()


func _sfx(name: String, db := 0.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load(SFX % name)
	p.volume_db = db
	p.bus = _bus("SFX")
	add_child(p)
	p.play()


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
		_ui.add_child(bar)
	_sub = RichTextLabel.new()
	_sub.bbcode_enabled = true
	_sub.fit_content = true
	_sub.scroll_active = false
	_sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub.offset_left = -760
	_sub.offset_right = 760
	_sub.offset_top = -215
	_sub.offset_bottom = -110
	_sub.add_theme_font_size_override("normal_font_size", 40)
	_sub.add_theme_color_override("font_outline_color", Color.BLACK)
	_sub.add_theme_constant_override("outline_size", 10)
	_sub.visible = false
	_ui.add_child(_sub)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
