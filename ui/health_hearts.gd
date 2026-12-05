extends Control
## One player's hearts in the boss fight, at the top of that player's half of the screen
## (main.gd makes one per player and sets `player`). Hidden while the player has no hearts (every other
## room). Full hearts glow in the player's colour, lost ones are dark outlines; a lost heart pops and the
## row shakes. Drawn in code: two circles and a point, like the heart shape in the King's chest.

const KAYA := Color("#e8b04a")
const LIRA := Color("#7fe6f7")
const HEART := 30.0               ## pixels across
const GAP := 8.0

var player: Node
var _shown := 0                   ## hearts as last drawn (to notice a loss)
var _shake := 0.0
var _pop := {}                    ## heart index -> seconds of its pop left


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_instance_valid(player):
		visible = false
		return
	var max_hp: int = player.max_hp
	visible = max_hp > 0
	if not visible:
		return
	var hp: int = player.hp
	if hp < _shown:
		_shake = 0.35
		for i in range(hp, _shown):
			_pop[i] = 0.35
	_shown = hp
	_shake = maxf(_shake - delta, 0.0)
	for k in _pop.keys():
		_pop[k] -= delta
		if _pop[k] <= 0.0:
			_pop.erase(k)
	custom_minimum_size = Vector2(max_hp * (HEART + GAP), HEART + 10.0)
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(player) or player.max_hp <= 0:
		return
	var color := KAYA if player.can_push_heavy else LIRA
	var jolt := Vector2(sin(Time.get_ticks_msec() * 0.09) * 6.0 * _shake / 0.35, 0)
	var low: bool = player.hp == 1
	for i in player.max_hp:
		var c := Vector2(i * (HEART + GAP) + HEART * 0.5, HEART * 0.5 + 4.0) + jolt
		var scale := 1.0
		if _pop.has(i):
			scale = 1.0 + 0.6 * (_pop[i] / 0.35)
		if i < player.hp:
			var beat := 1.0 + (0.12 * absf(sin(Time.get_ticks_msec() * 0.008)) if low else 0.0)   # the last heart beats
			_heart(c, HEART * scale * beat * 0.5 + 3.0, Color(0, 0, 0, 0.55))
			_heart(c, HEART * scale * beat * 0.5, color)
			_heart(c + Vector2(-HEART * 0.12, -HEART * 0.12), HEART * 0.16, Color(1, 1, 1, 0.55))
		else:
			_heart(c, HEART * scale * 0.5, Color(0, 0, 0, 0.45))
			_heart(c, HEART * scale * 0.5 - 2.0, Color(color, 0.18 if not _pop.has(i) else 0.6))


## A heart of half-width r centred on c: two round lobes and a point below.
func _heart(c: Vector2, r: float, color: Color) -> void:
	var lobe := r * 0.55
	draw_circle(c + Vector2(-r * 0.45, -r * 0.2), lobe, color)
	draw_circle(c + Vector2(r * 0.45, -r * 0.2), lobe, color)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(-r * 0.98, -r * 0.05), c + Vector2(r * 0.98, -r * 0.05), c + Vector2(0, r * 0.95)]), color)
