extends CharacterBody3D
## A heavy thing only Kaya can push (wardrobe, crate). player.gd calls push() while
## a player with can_push_heavy walks into it. It slides, falls, and stops when let go.
## Crates are also in the group "liftable": Kaya lifts and throws them (kaya.gd calls launch()).

const GRAVITY := 20.0
const STOP := 12.0   ## how quickly it stops once nobody pushes
const LOST_BELOW := -10.0   ## fell out of the world (pit, thrown over a wall): back to where it started

var _home := Vector3.ZERO
var _home_basis := Basis.IDENTITY


func _ready() -> void:
	_home = global_position
	_home_basis = global_basis


func launch(v: Vector3) -> void:
	velocity = v


func push(v: Vector3, _delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z


var _flying := false


func _physics_process(delta: float) -> void:
	if global_position.y < LOST_BELOW or absf(global_position.x - _home.x) > 60.0 \
			or absf(global_position.z - _home.z) > 60.0:
		global_transform = Transform3D(_home_basis, _home)
		velocity = Vector3.ZERO
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var fall := -velocity.y
	move_and_slide()
	if is_on_floor() and _flying and fall > 4.0:
		Sound.play("land_crate")   # a thrown crate hits the ground
	_flying = not is_on_floor()
	if not is_on_floor():
		return  # thrown: keeps its speed until it lands
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, STOP * delta)
	velocity.x = flat.x
	velocity.z = flat.y
