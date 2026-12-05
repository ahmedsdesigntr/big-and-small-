extends Node3D
## Kaya's hands swing ~2.2 m from his centre but his capsule is only 1.3 m wide, so his arms went into
## pillars, shelves, walls and furniture. At start this copies every tall static solid of the room into a
## giant-only body (layer value 2: only Kaya's mask 3 hits it), grown sideways by `margin`.
## Skipped: the floor, low things (his hands pass above), high things, gameplay parts (doors, bars,
## levers: instanced scenes) and the names in `skip` (partitions by the doors and the wardrobe push).

@export var margin := 0.9      ## his hands reach ~2.1 m sideways, his capsule 1.3 m
@export var wall_margin := 0.5  ## room walls (layer 3): less, so the wardrobe push along the wall still fits
@export var min_top := 1.5      ## things lower than this stay under his hands
@export var max_bottom := 4.0   ## things higher than this stay above his hands
@export var skip: PackedStringArray = ["Floor", "Partition"]  ## name prefixes


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	var room := get_parent().get_parent()
	var giant := StaticBody3D.new()
	giant.name = "GiantMargins"
	giant.collision_layer = 2
	giant.collision_mask = 0
	add_child(giant)
	for b in room.find_children("*", "StaticBody3D", true, false):
		if b is AnimatableBody3D or b == giant or _skipped(b, room):
			continue
		if b.collision_layer & 5 == 0:
			continue
		for s in b.get_children():
			if s is CollisionShape3D and not s.disabled:
				_grow(giant, s, wall_margin if b.collision_layer & 4 else margin, b.name + "_" + s.name)


func _skipped(b: Node, room: Node) -> bool:
	var n := b
	while n and n != room:
		for prefix in skip:
			if String(n.name).begins_with(prefix):
				return true
		if n.get_parent() == room and n.scene_file_path != "" and n != get_parent():
			return true  # a gameplay part (door, bars, lever, wardrobe...)
		n = n.get_parent()
	return false


func _grow(giant: StaticBody3D, s: CollisionShape3D, m: float, from: String) -> void:
	var t := s.global_transform
	var size := Vector3.ZERO
	if s.shape is BoxShape3D:
		size = s.shape.size * t.basis.get_scale()
	elif s.shape is CylinderShape3D:
		size = Vector3(s.shape.radius * 2.0, s.shape.height, s.shape.radius * 2.0) * t.basis.get_scale()
	else:
		return
	var up := t.basis.orthonormalized().y
	if absf(up.y) < 0.99:
		return  # tilted: leaning books and such are low anyway
	var top := t.origin.y + size.y * 0.5
	var bottom := t.origin.y - size.y * 0.5
	if top < min_top or bottom > max_bottom:
		return
	var box := BoxShape3D.new()
	box.size = Vector3(size.x + m * 2.0, size.y, size.z + m * 2.0)
	var c := CollisionShape3D.new()
	c.name = from   # which solid it grows (shows up when someone asks what stops Kaya)
	c.shape = box
	giant.add_child(c)
	c.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
