extends Node
## Plays Kaya's idle / walk / jump / fall animations.
## Read-only helper: it only looks at the parent CharacterBody3D (velocity, is_on_floor),
## so player.gd needs no change. Add it as a child of any scene that instances kaya.glb.

const WALK_STRIDE := 1.8  ## metres Kaya covers per walk cycle; speed_scale = speed / this, so feet don't slide
const FADE := 0.15        ## seconds of blending between animations

@onready var _body := get_parent() as CharacterBody3D
@onready var _anim: AnimationPlayer = _body.get_node("Model").find_child("AnimationPlayer", true, false)

var _names := {}          ## "walk" -> real animation name in the glb ("walk_loop")
var _current := ""


func _ready() -> void:
	for n in _anim.get_animation_list():
		var key := String(n).trim_suffix("_loop").trim_suffix("-loop")
		_names[key] = n
		if key != String(n):
			_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_play("idle")


func _physics_process(_delta: float) -> void:
	var horizontal := Vector2(_body.velocity.x, _body.velocity.z).length()
	var want := "idle"
	if not _body.is_on_floor():
		want = "jump" if _body.velocity.y > 0.5 else "fall"
	elif horizontal > 0.3:
		want = "walk"
	_play(want)
	_anim.speed_scale = horizontal / WALK_STRIDE if want == "walk" else 1.0


func _play(key: String) -> void:
	if key == _current or not _names.has(key):
		return
	_current = key
	_anim.play(_names[key], FADE)
