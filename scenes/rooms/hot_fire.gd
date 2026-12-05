extends Area3D
## The fireplace is hot: whoever walks into it burns a hand, gets thrown back and sparks fly.
## It crackles while the room is loaded, louder the closer a player is.

@export var push := 7.0
@export var hop := 4.0
@export var light_path: NodePath
@export var sparks_path: NodePath
@export var crackle_db := -8.0   ## the fire's volume right in front of it


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	Sound.loop_on("fire", "fire_crackle_loop", crackle_db + Sound.falloff(global_position))


func _process(_delta: float) -> void:
	Sound.loop_on("fire", "fire_crackle_loop", crackle_db)   # again after a page scene stopped every loop
	Sound.loop_volume("fire", crackle_db + Sound.falloff(global_position))


func _exit_tree() -> void:
	Sound.loop_off("fire")


func _on_body_entered(body: Node3D) -> void:
	if not body.has_method("launch"):
		return
	var away := global_basis.z  # the side the room is on
	away.y = 0.0
	body.launch(away.normalized() * push + Vector3.UP * hop)
	Sound.play("fire_burn", -2.0)
	var sparks := get_node_or_null(sparks_path) as GPUParticles3D
	if sparks:
		sparks.restart()
	var light := get_node_or_null(light_path) as Light3D
	if light:
		var t := create_tween()
		t.tween_property(light, "light_energy", 6.0, 0.06)
		t.tween_property(light, "light_energy", 0.0, 0.5)
