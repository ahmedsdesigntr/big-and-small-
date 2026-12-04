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
## Test keys (debug_keys): B button, O door, C hold crouch, K die/revive, Shift run.

const FADE := 0.15        ## seconds of blending between animations
const JUMP_KEYS := [KEY_SPACE, KEY_ENTER]

@export var walk_stride := 1.8        ## metres per walk cycle; speed_scale = speed / this, so feet don't slide
@export var run_stride := 2.4         ## metres per run cycle
@export var max_anim_speed := 3.0     ## cap for speed_scale (very fast characters would blur)
@export var gravity := 20.0           ## used by the double jump (player.gd's GRAVITY)
@export var run_speed := 3.6          ## above this horizontal speed (m/s) the run animation plays
@export var sprint := false           ## true forces the run animation (e.g. a sprint button)
@export var double_jump := false      ## true: a second jump press in the air (extra hop + long_jump animation)
@export var double_jump_height := 0.8 ## metres of the second hop
@export var debug_keys := true        ## B / O / C / K / Shift test keys; turn off for the real game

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
var _shift_speed := 0.0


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


func crouch(on: bool) -> void:
	_crouching = on


func die() -> void:
	if _dead:
		return
	_dead = true
	_one_shot = ""
	_anim.speed_scale = 1.0
	_play("dead", true)


func revive() -> void:
	_dead = false
	_long_jump = false
	_one_shot = ""
	_play("idle", true)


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
	var air := not _body.is_on_floor()
	if not air:
		_used_double = false
		_long_jump = false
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
	var want := "idle"
	if air:
		if _flap_time > 0.0 and _names.has("flap"):
			want = "flap"
		elif _body.has_method("is_gliding") and _body.is_gliding() and _names.has("glide"):
			want = "glide"
		else:
			want = "long_jump" if _long_jump else ("jump" if _body.velocity.y > 0.5 else "fall")
	elif _crouching:
		want = "crouch"
	elif horizontal > 0.3:
		want = "run" if (sprint or horizontal > run_speed) else "walk"
	_play(want)
	match want:
		"walk":
			_anim.speed_scale = minf(horizontal / (walk_stride * _size), max_anim_speed)
		"run":
			_anim.speed_scale = minf(horizontal / (run_stride * _size), max_anim_speed)
		_:
			_anim.speed_scale = 1.0


func _on_finished(anim_name: StringName) -> void:
	if _one_shot != "" and anim_name == _names.get(_one_shot):
		_one_shot = ""
		_current = ""     # next physics frame picks the right animation again


func _play(key: String, force := false) -> void:
	if (key == _current and not force) or not _names.has(key):
		return
	_current = key
	_anim.play(_names[key], FADE)
