extends Node3D
## Tug of war: a mini game off the path (It Takes Two hides little contests between the two players in its
## rooms). It stands in the first room, where Kaya and Lira are still rivals. Both step into their own ring;
## 3-2-1; then every button press pulls the knot a step toward whoever pressed. Pull it WIN metres to your side
## and you win; after TIME seconds the side the knot is on wins. Wins are kept for good (stars.gd tug_wins).
## Strength does not count: a press is a press, the giant's and the fairy's alike.
## On one phone the character that waits pulls on its own (CPU_EVERY), so a single player can play too.
## Two phones: the presses travel as button presses (net.gd), so both phones count the same pulls.

const STARS := preload("res://scripts/stars.gd")
const FONT := preload("res://ui/fonts/EBGaramond.ttf")
const ALL := {0: Vector3(-1.0, 0, 9.0)}   ## room -> middle of the game (Kaya pulls toward -X)
const KAYA_RING := Vector3(-2.6, 0, 0)    ## from the middle
const LIRA_RING := Vector3(2.2, 0, 0)
const RING := {true: 1.6, false: 0.6}     ## giant? -> ring radius
const STEP := 0.05                       ## metres the knot moves per press
const WIN := 1.0                          ## knot this far from the middle wins
const TIME := 20.0                        ## seconds of pulling at most
const READY := 0.6                        ## both stand in their rings this long, then it starts
const COUNT := 3                          ## 3-2-1
const HOLD := 1.5                         ## seconds the two stay put after the end (late presses do nothing)
const CPU_EVERY := 0.16                   ## seconds between the waiting character's own pulls
const PULL_BUTTONS := ["jump", "action", "attack", "use", "back"]
const KAYA_COLOR := Color("#ffd27a")
const LIRA_COLOR := Color("#8eeaff")
const TEXTS := {
	"tr": {"title": "Halat Çekme", "join": "İkiniz de kendi halkanıza girin", "go": "ÇEK!",
		"press_pad": "Tuşlara hızlı hızlı basın!", "press_touch": "Zıpla tuşuna hızlı hızlı bas!",
		"won": "%s kazandı!", "tie": "Berabere!"},
	"en": {"title": "Tug of War", "join": "Both of you, step into your ring", "go": "PULL!",
		"press_pad": "Mash the buttons!", "press_touch": "Mash the jump button!",
		"won": "%s wins!", "tie": "A draw!"},
}

enum { IDLE, COUNTING, PULLING, DONE }

var state := IDLE
var knot := 0.0                ## metres from the middle; < 0 toward Kaya
var _ready_for := 0.0
var _left := 0.0               ## seconds left of the count or the pull
var _cpu_left := 0.0
var _kaya: Node3D
var _lira: Node3D
var _rope: MeshInstance3D
var _knot: MeshInstance3D
var _sign: Label3D
var _big: Label3D


static func of(index: int) -> Node3D:
	if not ALL.has(index):
		return null
	var t: Node3D = load("res://scenes/parts/tug.gd").new()
	t.name = "TugOfWar"
	t.position = ALL[index]
	return t


func _ready() -> void:
	add_to_group("minigame")
	_ring(KAYA_RING, RING[true], KAYA_COLOR)
	_ring(LIRA_RING, RING[false], LIRA_COLOR)
	var line := MeshInstance3D.new()    # the middle line on the floor
	line.mesh = BoxMesh.new()
	line.mesh.size = Vector3(0.08, 0.02, 1.8)
	line.material_override = _glow(Color(1, 1, 1, 0.7))
	line.position.y = 0.02
	add_child(line)
	_rope = MeshInstance3D.new()
	_rope.mesh = CylinderMesh.new()
	_rope.mesh.top_radius = 0.045
	_rope.mesh.bottom_radius = 0.045
	_rope.mesh.height = 1.0
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color("#a07a4a")
	hemp.roughness = 0.9
	_rope.material_override = hemp
	add_child(_rope)
	_knot = MeshInstance3D.new()
	_knot.mesh = SphereMesh.new()
	_knot.mesh.radius = 0.14
	_knot.mesh.height = 0.28
	_knot.material_override = _glow(Color("#ff5a4a"))
	add_child(_knot)
	_sign = _label(40, Vector3(0, 3.6, -0.6))
	_big = _label(90, Vector3(0, 2.6, 0))
	_show()


func _exit_tree() -> void:
	_release()


func _ring(at: Vector3, radius: float, color: Color) -> void:
	var r := MeshInstance3D.new()
	r.mesh = TorusMesh.new()
	r.mesh.inner_radius = radius - 0.1
	r.mesh.outer_radius = radius
	r.mesh.rings = 48
	r.material_override = _glow(color)
	r.position = at + Vector3.UP * 0.03
	r.scale.y = 0.15
	add_child(r)


func _glow(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _label(size: int, at: Vector3) -> Label3D:
	var l := Label3D.new()
	l.font = FONT
	l.font_size = size
	l.outline_size = size / 6
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = at
	add_child(l)
	return l


func t(key: String) -> String:
	return TEXTS["en" if Settings.language == "en" else "tr"][key]


## The sign: the name, the wins so far, and what to do now.
func _show(line := "") -> void:
	var w := STARS.tug_wins()
	if line == "":
		line = t("join")
	_sign.text = "%s\nKaya %d  ·  %d Lira\n%s" % [t("title"), w.get("Kaya", 0), w.get("Lira", 0), line]


func _players() -> void:
	_kaya = null
	_lira = null
	for p in get_tree().get_nodes_in_group("player"):
		if p.can_push_heavy:
			_kaya = p
		else:
			_lira = p


func _in_ring(p: Node3D, ring: Vector3) -> bool:
	if p == null or p.dead or p.carrier or not p.is_on_floor():
		return false
	var d := p.global_position - to_global(ring)
	return Vector2(d.x, d.z).length() < RING[p.can_push_heavy]


## Still at the ring (a jump in it counts too).
func _near(p: Node3D, ring: Vector3) -> bool:
	if p == null:
		return false
	var d := p.global_position - to_global(ring)
	return Vector2(d.x, d.z).length() < RING[p.can_push_heavy] + 0.4


func _process(delta: float) -> void:
	_players()
	_draw_rope()
	var both := _in_ring(_kaya, KAYA_RING) and _in_ring(_lira, LIRA_RING)
	match state:
		IDLE:
			_ready_for = _ready_for + delta if both else 0.0
			if _ready_for >= READY:
				_begin()
		COUNTING:
			var was := ceili(_left)
			_left -= delta
			if ceili(_left) != was and _left > 0.0:
				_big.text = str(ceili(_left))
				Sound.play("ui_click")
			if _left <= 0.0:
				state = PULLING
				_left = TIME
				_big.text = t("go")
				Sound.play("game_start", -4.0)
				_show(t("press_touch") if Settings.touch else t("press_pad"))
		PULLING:
			_left -= delta
			if _left < TIME - 0.8:
				_big.text = ""
			_cpu_left -= delta
			if _cpu_left <= 0.0:
				_cpu_left = CPU_EVERY
				for p in [_kaya, _lira]:
					if p and p.waiting:
						pressed(p, "jump")
			if absf(knot) >= WIN or _left <= 0.0:
				_end()
		DONE:
			_left -= delta
			if _left <= 0.0:
				_release()
			var near := _near(_kaya, KAYA_RING) and _near(_lira, LIRA_RING)
			if _left <= 0.0 and not near:   # step out (either of you) to play again
				state = IDLE
				_big.text = ""
				_big.modulate = Color.WHITE
				knot = 0.0
				_show()


func _begin() -> void:
	state = COUNTING
	_left = float(COUNT)
	knot = 0.0
	_big.text = str(COUNT)
	Sound.play("ui_click")
	_show(" ")
	for p in [_kaya, _lira]:
		var ring: Vector3 = KAYA_RING if p == _kaya else LIRA_RING
		p.minigame = self
		p.frozen = true
		p.velocity = Vector3.ZERO
		var spot := to_global(ring)
		spot.y = p.global_position.y
		create_tween().tween_property(p, "global_position", spot, 0.25)
		var face := global_position - spot   # turn to the middle
		p.rotation.y = atan2(-face.x, -face.z)


## A player's button during the game (player.gd sends every press here while `minigame` is this).
func pressed(p: Node3D, button: String) -> void:
	if state != PULLING or not button in PULL_BUTTONS:
		return
	knot += -STEP if p == _kaya else STEP
	p.squash(Vector3(1.06, 0.94, 1.06))
	Sound.play("step_" + p.voice(), -8.0)


func _end() -> void:
	state = DONE
	var who := "" if absf(knot) < 0.001 else ("Kaya" if knot < 0.0 else "Lira")
	if who == "":
		_big.text = t("tie")
		get_tree().call_group("polish", "quip", "tug_tie")
	else:
		STARS.tug_won(who)
		_big.text = t("won") % who
		_big.modulate = KAYA_COLOR if who == "Kaya" else LIRA_COLOR
		get_tree().call_group("polish", "quip", "tug_" + who.to_lower())
		_confetti(_kaya if who == "Kaya" else _lira, KAYA_COLOR if who == "Kaya" else LIRA_COLOR)
	Sound.play("room_complete_joy", -6.0)
	_show(" ")
	_left = HOLD


func _release() -> void:
	for p in [_kaya, _lira]:
		if is_instance_valid(p) and p.minigame == self:
			p.minigame = null
			p.frozen = false


func _confetti(p: Node3D, color: Color) -> void:
	if p == null:
		return
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.amount = 60
	c.lifetime = 1.6
	c.explosiveness = 0.9
	c.direction = Vector3.UP
	c.spread = 50.0
	c.initial_velocity_min = 3.0
	c.initial_velocity_max = 6.0
	c.gravity = Vector3(0, -6, 0)
	var bit := BoxMesh.new()
	bit.size = Vector3(0.08, 0.02, 0.05)
	c.mesh = bit
	c.material_override = _glow(color)
	add_child(c)
	c.global_position = p.global_position + Vector3.UP * p._height()
	c.emitting = true
	get_tree().create_timer(2.5).timeout.connect(c.queue_free)


## The rope from the giant's hands to the fairy's, the knot on it.
func _draw_rope() -> void:
	var a := KAYA_RING + Vector3(0.9, 2.6, 0)
	var b := LIRA_RING + Vector3(-0.15, 0.3, 0)
	if state != IDLE and _kaya and _lira:
		a = to_local(_kaya.global_position) + Vector3(0.9, 2.6, 0)
		b = to_local(_lira.global_position) + Vector3(-0.15, 0.3, 0)
	var mid := (a + b) * 0.5
	_rope.position = mid
	_rope.mesh.height = a.distance_to(b)
	var dir := (b - a).normalized()
	_rope.basis = Basis(Quaternion(Vector3.UP, dir))
	var at := clampf(0.5 + knot / (LIRA_RING.x - KAYA_RING.x), 0.05, 0.95)
	_knot.position = a.lerp(b, at)
