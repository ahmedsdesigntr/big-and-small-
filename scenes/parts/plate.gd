extends Area3D
## Pressure plate: sends toggled(true) while pressed and toggled(false) when released.
## Light plate: any player or crate. Heavy plate: only things in the group "heavy" (Kaya, crates).

signal toggled(on: bool)

@export var heavy := false

var pressed := false


func _physics_process(_delta: float) -> void:
	var now := false
	for b in get_overlapping_bodies():
		if b.is_in_group("heavy") or (not heavy and b.is_in_group("player")):
			now = true
	if now != pressed:
		pressed = now
		Sound.play_at("plate_press" if now else "plate_release", global_position, -4.0)
		$Pad.position.y = -0.08 if now else 0.0
		toggled.emit(now)
