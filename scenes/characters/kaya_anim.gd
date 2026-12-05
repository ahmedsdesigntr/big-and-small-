extends Node
## Plays a character's animations (Kaya, Nox/Lira: any glb with the same animation names). It only reads the parent CharacterBody3D (velocity, is_on_floor),
## so player.gd needs no change. Add it as a child of any scene that instances kaya.glb.
##
## Automatic: idle, walk, run (fast), jump, fall, long_jump (second jump in the air),
## flap and glide (Lira: wing beat / holding jump while falling).
## Called from other scripts (e.g. kaya.get_node("Animator").press_button()):
##   press_button()  open_door()   one-shot, then back to normal
##   crouch(true/false)            hold the crouch pose
##   die()  revive()               dead pose stays until revive()
##   play_move("haymaker_R")       a whole-body one-shot from the glb (Kaya: haymaker_R/L, charge, clap)
##   charged = true                stands in the charged pose (power in his hands) instead of idle
##   pushing = true                Kaya: walks bent into a push, both hands on the thing (push clip)
##   hold_gate(true/false)         Kaya: squats, grips and lifts an iron gate, then holds it up (lift_gate, hold_gate)
## footstep(side) is emitted when a foot lands in the walk / run / push / knee-walk cycles (FOOTFALLS).
## Test keys (debug_keys): B button, O door, C hold crouch, K die/revive, Shift run.

const FADE := 0.15        ## seconds of blending between animations
const JUMP_KEYS := [KEY_SPACE, KEY_ENTER]

@export var walk_stride := 1.8        ## metres per walk cycle; speed_scale = speed / this, so feet don't slide
@export var run_stride := 2.4         ## metres per run cycle
@export var max_anim_speed := 3.0     ## cap for speed_scale (very fast characters would blur)
@export var gravity := 20.0           ## used by the double jump (player.gd's GRAVITY)
@export var run_speed := 3.6          ## above this horizontal speed (m/s) the run animation plays
@export var walk_cycle := 1.0         ## seconds of the walk clip (Kaya's heavy walk: 44 frames = 1.467 s)
@export var push_stride := 1.0        ## metres per push cycle
@export var sprint := false           ## true forces the run animation (e.g. a sprint button)
@export var double_jump := false      ## true: a second jump press in the air (extra hop + long_jump animation)
@export var double_jump_height := 0.8 ## metres of the second hop
@export var death_impact_time := 0.0   ## seconds after die() when the body hits the ground: a dust ring puffs (0 = none; Kaya: 1.85)
@export var debug_keys := true        ## B / O / C / K / Shift test keys; turn off for the real game

signal died                                  ## die() was called (nox_spirit.gd turns Nox into dust on it)
signal revived                               ## revive() was called
signal footstep(side: String)                ## a foot landed (kaya.gd: the giant's stomp, dust, a dent)

## Where the feet land in each looping clip, as shares of the clip (right foot, left foot).
const FOOTFALLS := {"walk": [0.25, 0.75], "run": [0.25, 0.75], "push": [0.25, 0.75], "crouch_walk": [0.25, 0.75]}

@onready var _body := get_parent() as CharacterBody3D
@onready var _size: float = _body.get_node("Model").scale.x  ## the model is scaled up to 5 m; strides grow with it
@onready var _anim: AnimationPlayer = _body.get_node("Model").find_child("AnimationPlayer", true, false)

var _names := {}          ## "walk" -> real animation name in the glb
var _current := ""
var _one_shot := ""       ## "press_button" / "open_door" while it plays
var _crouching := false
var _dead := false
var _long_jump := false
var _used_double := false
var _last_flaps := 99
var _flap_time := 0.0
var _air_time := 0.0          ## seconds in the air; a real fall ends with the 'land' knee bend
var _shift_speed := 0.0
var charged := false          ## Kaya holds the power in his hands: charged_loop replaces idle
var pushing := false          ## Kaya leans into something heavy: push replaces walk
var _gate := false            ## Kaya holds an iron gate up
var _last_share := -1.0       ## where the looping clip was last frame (FOOTFALLS)
var _prev_pos := Vector3.ZERO  ## body position last physics frame (pushing speed)


func _ready() -> void:
	for n in _anim.get_animation_list():
		var key := String(n).trim_suffix("_loop").trim_suffix("-loop")
		_names[key] = n
		if key != String(n):
			_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_anim.animation_finished.connect(_on_finished)
	_play("idle")


func press_button() -> void:
	_start_one_shot("press_button")


func open_door() -> void:
	_start_one_shot("open_door")


func play_move(key: String) -> void:
	if _dead or not _names.has(key):
		return
	_one_shot = key
	_play(key, true)


func hold_gate(on: bool) -> void:
	_gate = on
	if on:
		play_move("lift_gate")
	elif _one_shot == "lift_gate":
		_one_shot = ""


func crouch(on: bool) -> void:
	_crouching = on


func die() -> void:
	if _dead:
		return
	_dead = true
	_one_shot = ""
	_anim.speed_scale = 1.0
	_play("dead", true)
	died.emit()
	if death_impact_time > 0.0:
		get_tree().create_timer(death_impact_time).timeout.connect(_impact_dust)


func revive() -> void:
	if not _dead:
		return
	_dead = false
	_long_jump = false
	_one_shot = ""
	if _names.has("get_up"):
		_one_shot = "get_up"        # Kaya pushes himself up; _on_finished hands back to normal
		_play("get_up", true)
	else:
		_play("idle", true)
	revived.emit()


## A ring of dust thrown out where the body lands.
func _impact_dust() -> void:
	if not _dead:
		return
	var size: float = _body.get_node("Model").scale.x
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.28, 0.28) * size
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.vertex_color_use_as_albedo = true
	qm.albedo_texture = tex
	q.material = qm
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_height = 0.05
	m.emission_ring_radius = 0.7 * size
	m.emission_ring_inner_radius = 0.35 * size
	m.direction = Vector3.UP
	m.spread = 25.0
	m.initial_velocity_min = 0.1 * size
	m.initial_velocity_max = 0.5 * size
	m.radial_accel_min = 2.5 * size
	m.radial_accel_max = 4.5 * size
	m.gravity = Vector3(0, 0.15 * size, 0)
	m.damping_min = 2.0
	m.damping_max = 3.5
	m.scale_min = 0.7
	m.scale_max = 1.6
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.75, 0.68, 0.58, 0.0), Color(0.75, 0.68, 0.58, 0.55), Color(0.7, 0.65, 0.58, 0.0)])
	gr.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	var p := GPUParticles3D.new()
	p.amount = 70
	p.lifetime = 1.1
	p.one_shot = true
	p.explosiveness = 0.95
	p.process_material = m
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3(-6, -1, -6) * size, Vector3(12, 4, 12) * size)
	_body.get_parent().add_child(p)
	p.global_position = _body.global_position + Vector3(0, 0.05, 0)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)


func _start_one_shot(key: String) -> void:
	if _dead or not _body.is_on_floor():
		return
	_one_shot = key
	_play(key, true)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.echo:
		return
	if event.pressed and double_jump and not _body.is_on_floor() and not _used_double and not _dead \
			and event.physical_keycode == JUMP_KEYS[mini(_body.device, JUMP_KEYS.size() - 1)]:
		_used_double = true
		_long_jump = true
		_body.velocity.y = sqrt(2.0 * gravity * double_jump_height)
	if not debug_keys:
		return
	match event.physical_keycode:
		KEY_B:
			if event.pressed:
				press_button()
		KEY_O:
			if event.pressed:
				open_door()
		KEY_C:
			crouch(event.pressed)
		KEY_K:
			if event.pressed:
				if _dead:
					revive()
				else:
					die()
		KEY_SHIFT:
			sprint = event.pressed
			if event.pressed:
				_shift_speed = _body.speed
				_body.speed = _shift_speed * 1.7
			elif _shift_speed > 0.0:
				_body.speed = _shift_speed


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var horizontal := Vector2(_body.velocity.x, _body.velocity.z).length()
	var step := _body.global_position - _prev_pos
	_prev_pos = _body.global_position
	if pushing and delta > 0.0:
		# move_and_slide() cancels the velocity into the crate, but he still walks it along: use how far he went
		horizontal = maxf(horizontal, Vector2(step.x, step.z).length() / delta)
	var air := not _body.is_on_floor()
	if air:
		_air_time += delta
		if _one_shot == "land":
			_one_shot = ""                  # jumped again before the knees straightened
	else:
		_used_double = false
		_long_jump = false
		if _air_time > 0.25 and _one_shot == "" and _names.has("land"):
			_start_one_shot("land")          # touched down: bend the knees, then straighten
		_air_time = 0.0
	if _one_shot != "":
		_anim.speed_scale = 1.0
		return
	# Lira only: a wing beat (flaps_left went down) and gliding (hold jump while falling).
	var flaps = _body.get("flaps_left")
	if flaps != null:
		if flaps < _last_flaps:
			_flap_time = 0.4
		_last_flaps = flaps
	_flap_time = maxf(_flap_time - delta, 0.0)
	var want := "charged" if charged and _names.has("charged") else "idle"
	if _gate and _names.has("hold_gate"):
		_play("hold_gate")
		_anim.speed_scale = 1.0
		return
	if air:
		if _flap_time > 0.0 and _names.has("flap"):
			want = "flap"
		elif _body.has_method("is_gliding") and _body.is_gliding() and _names.has("glide"):
			want = "glide"
		else:
			want = "long_jump" if _long_jump else ("jump" if _body.velocity.y > 0.5 else "fall")
	elif _crouching:
		want = "crouch_walk" if horizontal > 0.3 and _names.has("crouch_walk") else "crouch"   # on the knees when moving
	elif horizontal > 0.3 and pushing and _names.has("push"):
		want = "push"
	elif horizontal > 0.3:
		want = "run" if (sprint or horizontal > run_speed) else "walk"
	_play(want)
	match want:
		"walk":
			_anim.speed_scale = minf(horizontal / (walk_stride * _size) * walk_cycle, max_anim_speed)
		"push":
			_anim.speed_scale = minf(horizontal / (push_stride * _size) * _anim.current_animation_length, max_anim_speed)
		"run":
			_anim.speed_scale = minf(horizontal / (run_stride * _size), max_anim_speed)
		"crouch_walk":
			_anim.speed_scale = minf(horizontal / (walk_stride * 0.35 * _size), max_anim_speed)
		_:
			_anim.speed_scale = 1.0
	_footfalls(want)


## Emits footstep when the looping clip passes a FOOTFALLS share since the last frame.
func _footfalls(key: String) -> void:
	if not FOOTFALLS.has(key) or _anim.current_animation_length <= 0.0:
		_last_share = -1.0
		return
	var share := _anim.current_animation_position / _anim.current_animation_length
	if _last_share >= 0.0:
		var marks: Array = FOOTFALLS[key]
		for i in marks.size():
			var m: float = marks[i]
			var crossed := (_last_share < m and share >= m) if share >= _last_share else (_last_share < m or share >= m)
			if crossed:
				footstep.emit("R" if i == 0 else "L")
	_last_share = share


func _on_finished(anim_name: StringName) -> void:
	if _one_shot != "" and anim_name == _names.get(_one_shot):
		_one_shot = ""
		_current = ""     # next physics frame picks the right animation again


func _play(key: String, force := false) -> void:
	if (key == _current and not force) or not _names.has(key):
		return
	_current = key
	_anim.play(_names[key], FADE)
