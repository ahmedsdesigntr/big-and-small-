extends Node3D
## Pages frozen in mid-air by the stopped hour. When the seal box breaks, time moves again:
## each page flutters down to the spot stored in its "land" meta (local position) and lies flat.

@export var box: NodePath


func _ready() -> void:
	var b := get_node_or_null(box)
	if b and b.has_signal("smashed"):
		b.smashed.connect(_fall)


func _fall() -> void:
	for c in get_children():
		var p := c as Node3D
		if p == null:
			continue
		var land: Vector3 = p.get_meta("land", Vector3(p.position.x, 0.01, p.position.z))
		var dur := randf_range(1.8, 3.0)
		var sway := Vector3(randf_range(-0.6, 0.6), 0.0, randf_range(-0.6, 0.6))
		var mid: Vector3 = (p.position + land) * 0.5 + sway
		var t := create_tween()
		t.tween_property(p, "position", mid, dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(p, "position", land, dur * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var r := create_tween()
		r.tween_property(p, "rotation", Vector3(-PI / 2, randf() * TAU, 0.0), dur).set_trans(Tween.TRANS_SINE)
