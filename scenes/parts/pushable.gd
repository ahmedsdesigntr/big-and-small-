extends CharacterBody3D
## A heavy thing only Kaya can push (wardrobe, crate). player.gd calls push() while
## a player with can_push_heavy walks into it. It slides, falls, and stops when let go.

const GRAVITY := 20.0
const STOP := 12.0   ## how quickly it stops once nobody pushes


func push(v: Vector3, _delta: float) -> void:
	velocity.x = v.x
	velocity.z = v.z


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	move_and_slide()
	var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, STOP * delta)
	velocity.x = flat.x
	velocity.z = flat.y
