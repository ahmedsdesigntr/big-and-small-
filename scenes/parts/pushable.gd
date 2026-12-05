extends CharacterBody3D
## A heavy thing only Kaya can push (wardrobe, crate). player.gd calls push() while
## a player with can_push_heavy walks into it. It slides, falls, and stops when let go.
## Crates are also in the group "liftable": Kaya lifts and throws them (kaya.gd calls launch()).

const GRAVITY := 20.0
const STOP := 12.0   ## how quickly it stops once nobody pushes


func launch(v: Vector3) -> void:
	velocity = v


func push(v: Vector3, _delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z


var _flying := false


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	var fall := -velocity.y
	move_and_slide()
	if is_on_floor() and _flying and fall > 4.0:
		Sound.play_at("land_crate", global_position)   # a thrown crate hits the ground
	_flying = not is_on_floor()
	if not is_on_floor():
		return  # thrown: keeps its speed until it lands
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, STOP * delta)
	velocity.x = flat.x
	velocity.z = flat.y
