extends Node
## A secret scroll's short cinematic (scroll 6, the Fairy Queen's Light Wand), in the style of scroll 5's:
##   1. The scroll on the old paper, game paused: a heart drawn in ink, flowers growing out of it and
##      blooming, while the line is written: "Bir perinin gücü… kalbinden gelir." Then the drawing lights up
##      and the paper burns away from its edges.
##   2. In the room: Lira hovers with the scroll in front of her over a rune circle; the scroll glows, thins
##      into a sliver of light and becomes the Light Wand, which flies into her hand.
## main.gd starts it the first time scroll 6 is taken (after learn("bolt"), which this scene hides until
## she catches the wand). Emits finished; main.gd then shows the scroll's card. Skip: Options / Esc / Enter / Cross.
## Voice: audio/voice/pages/SC6.ogg, the Fairy Queen saying the line (Turkish), over part 1; the line is
## written in time with it.

signal finished

const SFX := "res://audio/sfx/%s.ogg"
const VOICE := "res://audio/voice/pages/SC%d.ogg"
const FONT := "res://ui/fonts/EBGaramond.ttf"
const PAPER := "res://scenes/intro/art/paper.jpg"
const HAND_WEAPON := preload("res://scenes/parts/hand_weapon.gd")
const RED := "#8b1a10"
const LIGHT := Color(0.55, 0.92, 1.0)        ## the wand's light (hand_weapon.gd)
## Per scroll: the caption (top left), the title (top right) and the line [Turkish, English] (bbcode).
const TEXTS := {
	6: {"caption": ["Peri Kraliçesi'nin mührüyle kapalı gizli bir parşömen.",
				"A secret scroll, closed with the Fairy Queen's seal."],
		"title": ["Gizli parşömen · Işık Asası", "Secret scroll · The Light Wand"],
		"line": ["Bir perinin gücü… [color=%s]kalbinden gelir.[/color]" % RED,
				"A fairy's strength… [color=%s]comes from her heart.[/color]" % RED]},
}

## The paper burns away from its edges; a pale blue-white band of fire at the edge (scroll 5: gold).
const BURN_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform sampler2D noise_tex : repeat_enable;
void fragment() {
	vec2 uv = SCREEN_UV;
	float n = texture(noise_tex, uv * vec2(2.4, 1.35)).r;
	float d = min(min(uv.x, 1.0 - uv.x) * 1.6, min(uv.y, 1.0 - uv.y));
	float v = d * 1.6 + n * 0.55;
	float burned = 1.0 - smoothstep(progress - 0.015, progress, v);
	float band = smoothstep(progress, progress + 0.05, v) * (1.0 - smoothstep(progress + 0.05, progress + 0.11, v));
	vec3 fire = mix(vec3(0.35, 0.75, 1.0), vec3(1.0, 1.0, 0.92), band);
	COLOR = vec4(mix(fire * band * 2.2, vec3(0.0), burned), max(burned, band));
}
"""


## The ink drawing: a heart, and flowers that grow out of it and bloom. Drawn by hand each frame
## (stems as curves, petals as outlines, a little hatching), so it really grows instead of fading in.
## glow_pass: the same lines, wide and soft, drawn additive under the ink when it lights up.
class Bloom extends Control:
	var heart := 0.0         ## 0..1: the heart's outline being drawn
	var grow := 0.0          ## 0..1: the stems growing (each starts a little after the one before)
	var bloom := 0.0         ## 0..1: the flowers opening
	var glow := 0.0          ## 0..1: the ink lights up
	var glow_pass := false
	const INK := Color(0.24, 0.13, 0.05, 0.95)
	const PETAL_LIT := Color(0.32, 0.66, 1.0)
	const HEART_LIT := Color(0.95, 0.3, 0.32)
	## The flowers: head position, petals, size. The first ones are big, the last two are buds that only swell.
	const HEADS := [
		[Vector2(330, 105), 8, 62.0], [Vector2(200, 185), 7, 52.0], [Vector2(468, 200), 6, 50.0],
		[Vector2(100, 330), 6, 40.0], [Vector2(570, 340), 7, 42.0], [Vector2(60, 520), 0, 16.0],
		[Vector2(600, 540), 0, 16.0],
	]
	const BASE := Vector2(330, 640)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _col(lit: Color) -> Color:
		if glow_pass:
			return Color(lit.lerp(Color.WHITE, 0.35), 0.22 * glow)
		return INK.lerp(lit, glow * 0.85)

	func _w(w: float) -> float:
		return w * 5.0 if glow_pass else w

	func _draw() -> void:
		if glow_pass and glow <= 0.0:
			return
		_draw_heart()
		for i in HEADS.size():
			var start := i * 0.09
			var g := clampf((grow - start) / (1.0 - start * 1.2), 0.0, 1.0)
			var b := clampf((bloom - i * 0.07) / 0.6, 0.0, 1.0)
			_draw_flower(HEADS[i], g, b, i)

	func _draw_heart() -> void:
		var rng := RandomNumberGenerator.new()   # the same numbers every frame: the lines stay put
		rng.seed = 6
		if heart <= 0.0:
			return
		var pts := PackedVector2Array()
		var n := int(64 * heart)
		for k in n + 1:
			var t := PI + TAU * float(k) / 64.0   # from the dip at the top, around
			var x := 16.0 * pow(sin(t), 3.0)
			var y := -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
			pts.append(BASE + Vector2(x, y + 2.0) * 5.2)
		var c := _col(HEART_LIT)
		if pts.size() > 1:
			draw_polyline(pts, c, _w(4.2), true)
			var rough := PackedVector2Array()   # a second, thinner stroke beside it: drawn by hand
			for p in pts:
				rough.append(p + Vector2(1.6, -1.2))
			draw_polyline(rough, Color(c, c.a * 0.6), _w(1.2), true)
		if heart >= 1.0 and not glow_pass:   # hatching inside, on the left of the heart
			for k in 12:
				var y := -34.0 + k * 8.0
				var a := BASE + Vector2(-62.0 + absf(y) * 0.45 + rng.randf_range(0, 6), y)
				draw_line(a, a + Vector2(22 + rng.randf_range(0, 12), -12), Color(c, c.a * 0.55), 1.3, true)

	## A stem from the heart to its flower: a curve, drawn up to `g`; leaves on it; the flower at the top.
	func _draw_flower(head: Array, g: float, b: float, i: int) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 60 + i
		var to: Vector2 = head[0]
		var p0 := BASE + Vector2((to.x - BASE.x) * 0.08, -22.0)
		var p1 := BASE + Vector2((to.x - BASE.x) * 0.15, -170.0)
		var p2 := to + Vector2((BASE.x - to.x) * 0.25 + (18.0 if i % 2 == 0 else -18.0), 150.0)
		var stem := PackedVector2Array()
		var steps := 40
		for k in steps + 1:
			var t := float(k) / steps
			if t > g:
				break
			stem.append(_bez(p0, p1, p2, to, t))
		var c := _col(Color(0.4, 0.8, 0.55))
		var lr := rng.randf()
		if stem.size() > 1:
			draw_polyline(stem, c, _w(3.6), true)
			var rough := PackedVector2Array()   # a second, thinner stroke beside it: drawn by hand
			for k in stem.size():
				rough.append(stem[k] + Vector2(2.2, 0.6 * sin(k * 1.7)))
			draw_polyline(rough, Color(c, c.a * 0.55), _w(1.2), true)
		for leaf_t in [0.38, 0.62]:
			if g > leaf_t + 0.05:
				var at := _bez(p0, p1, p2, to, leaf_t)
				var along := (_bez(p0, p1, p2, to, leaf_t + 0.02) - at).normalized()
				var side := 1.0 if (leaf_t < 0.5) == (lr < 0.5) else -1.0
				var size := clampf((g - leaf_t - 0.05) / 0.25, 0.0, 1.0) * (34.0 if head[1] > 0 else 22.0)
				_draw_leaf(at, along.rotated(side * 0.95), size, c)
		if g < 1.0:
			return
		var petals: int = head[1]
		var r: float = head[2]
		var dir := (to - _bez(p0, p1, p2, to, 0.95)).normalized()
		if petals == 0:   # a bud: a closed teardrop that swells
			_draw_petal(to, dir, r * (0.7 + 0.5 * b), r * 0.55, _col(PETAL_LIT))
			return
		var open := _ease_back(b)
		var pc := _col(PETAL_LIT)
		if open <= 0.02:
			_draw_petal(to, dir, r * 0.55, r * 0.35, pc)   # still a bud
			return
		var twist := (1.0 - b) * 0.9
		for k in petals:
			var a := dir.angle() + TAU * k / petals + twist
			var d := Vector2.from_angle(a).lerp(dir, (1.0 - open) * 0.7).normalized()
			_draw_petal(to + d * 4.0, d, r * open, r * 0.42 * open, pc)
		var cc := _col(Color(1.0, 0.78, 0.3))
		draw_arc(to, 11.0 * open, 0.0, TAU, 24, cc, _w(2.6), true)
		draw_arc(to, 6.0 * open, 0.0, TAU, 16, Color(cc, cc.a * 0.7), _w(1.4), true)
		if not glow_pass:
			for k in 14:   # stippled centre
				var s := Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 10.0 * open
				draw_circle(to + s, 1.3, cc)

	## A petal (or a leaf): a teardrop outline from `at` along `d`, with a vein down the middle.
	func _draw_petal(at: Vector2, d: Vector2, length: float, width: float, c: Color) -> void:
		var side := Vector2(-d.y, d.x)
		var pts := PackedVector2Array()
		for k in 17:
			var t := float(k) / 16.0
			var s := sin(t * PI) * pow(1.0 - t * 0.55, 1.2)   # widest near the base third
			pts.append(at + d * length * t + side * width * 0.5 * s)
		for k in range(15, -1, -1):
			var t := float(k) / 16.0
			var s := sin(t * PI) * pow(1.0 - t * 0.55, 1.2)
			pts.append(at + d * length * t - side * width * 0.5 * s)
		draw_polyline(pts, c, _w(2.8), true)
		if glow_pass or length < 14.0:
			return
		# engraved look: a vein down the middle and fine hatching on one side
		draw_line(at + d * length * 0.12, at + d * length * 0.8, Color(c, c.a * 0.7), 1.3, true)
		for k in 5:
			var t := 0.2 + k * 0.13
			var s := sin(t * PI) * pow(1.0 - t * 0.55, 1.2) * width * 0.42
			var a := at + d * length * t
			draw_line(a + side * s * 0.15, a + side * s - d * length * 0.06, Color(c, c.a * 0.5), 1.0, true)

	func _draw_leaf(at: Vector2, d: Vector2, size: float, c: Color) -> void:
		if size < 2.0:
			return
		_draw_petal(at, d, size, size * 0.45, c)
		if not glow_pass:
			var side := Vector2(-d.y, d.x)
			for k in 3:
				var p := at + d * size * (0.3 + k * 0.18)
				draw_line(p, p + (d + side * 0.8).normalized() * size * 0.14, Color(c, c.a * 0.5), 1.0, true)

	func _bez(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
		var u := 1.0 - t
		return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t

	func _ease_back(t: float) -> float:
		var c := 1.70158
		return 1.0 + (c + 1.0) * pow(t - 1.0, 3.0) + c * pow(t - 1.0, 2.0) if t > 0.0 else 0.0


@export var number := 6
var room: Node3D
var paper_texture: Texture2D   ## the parchment piece this scroll gives (main.gd)

var _done := false
var _ui: CanvasLayer
var _sheet: Control            ## the paper and everything drawn on it (part 1)
var _ink: Bloom
var _glow: Bloom
var _line: RichTextLabel
var _motes: CPUParticles2D
var _burn: ColorRect
var _fade: ColorRect
var _bars: Array[ColorRect] = []
var _players: Array[AudioStreamPlayer] = []
var _cam: Camera3D
var _cam_tween: Tween
var _look := Vector3.ZERO
var _kaya: CharacterBody3D
var _lira: CharacterBody3D
var _temp: Array[Node] = []    ## room nodes made for part 2, freed at the end


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # part 1 runs while the game is paused under it
	if room:
		_kaya = room.get_node_or_null("Kaya")
		_lira = room.get_node_or_null("Lira")
	_build_ui()
	_run()


func _run() -> void:
	get_tree().paused = true
	if await _paper_part():
		return
	if _lira and await _room_part():
		return
	_end()


## Ends at once (tests).
func end(_which := "") -> void:
	if _done:
		return
	_done = true
	_cleanup()
	finished.emit()
	queue_free()


# ---------------------------------------------------------------- part 1: the paper

func _paper_part() -> bool:
	var data: Dictionary = TEXTS[number]
	var en := 1 if Settings.language == "en" else 0
	_tween(_fade, "color:a", 0.0, 0.45)
	if await _wait(0.3):
		return true
	var voice := VOICE % number
	if ResourceLoader.exists(voice):
		_play(load(voice), 3.0)
	_line.text = data.line[en]
	var write := create_tween()
	write.tween_property(_line, "visible_ratio", 0.55, 1.15)     # "Bir perinin gücü…" (with the voice)
	write.tween_interval(0.55)
	write.tween_property(_line, "visible_ratio", 1.0, 1.2)       # "kalbinden gelir."
	_sfx("story_magic", -16.0)
	_tween_method(func(v: float) -> void: _set_ink("heart", v), 0.0, 1.0, 0.8)
	if await _wait(0.6):
		return true
	_tween_method(func(v: float) -> void: _set_ink("grow", v), 0.0, 1.0, 1.7)
	if await _wait(1.3):
		return true
	_tween_method(func(v: float) -> void: _set_ink("bloom", v), 0.0, 1.0, 1.7)
	if await _wait(1.6):
		return true
	# The drawing lights up: petals blue, the heart red, the light rising off the paper.
	_sfx("story_magic", -6.0)
	_tween_method(func(v: float) -> void: _set_ink("glow", v), 0.0, 1.0, 0.7)
	_motes.emitting = true
	var flash := ColorRect.new()
	flash.color = Color(0.75, 0.9, 1.0, 0.0)
	flash.size = Vector2(1920, 1080)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	flash.material = add
	_sheet.add_child(flash)
	var f := create_tween()
	f.tween_property(flash, "color:a", 0.35, 0.15)
	f.tween_property(flash, "color:a", 0.0, 0.8)
	if await _wait(1.7):
		return true
	# The paper burns away from its edges.
	_sfx("intro_burn", -5.0)
	var m: ShaderMaterial = _burn.material
	_tween_method(func(v: float) -> void: m.set_shader_parameter("progress", v), -0.2, 1.35, 1.0)
	if await _wait(1.0):
		return true
	_fade.color.a = 1.0
	_sheet.visible = false
	return false


func _set_ink(what: String, v: float) -> void:
	_ink.set(what, v)
	_glow.set(what, v)


# ---------------------------------------------------------------- part 2: in the room

## Lira hovers with the scroll over a rune circle; it thins into a sliver of light and becomes the wand,
## which flies into her hand. True if the scene was skipped meanwhile.
func _room_part() -> bool:
	get_tree().paused = false   # the room's animations and particles run; the players are frozen
	_freeze(true)
	_lira.equipped = false      # learn("bolt") already gave it: it shows when she catches it
	if _lira.get("spirit") != null and is_instance_valid(_lira.spirit) and _lira.has_method("recall_spirit"):
		_lira.recall_spirit(true)
	if _lira.get("carrier") != null and _lira.carrier and _kaya and _kaya.has_method("let_go"):
		_kaya.let_go(_lira)
	var h := 0.5
	var feet := _lira.global_position
	_lira.global_position = feet + Vector3.UP * 0.45          # hovering
	_lira.rotation = Vector3(0, PI, 0)                         # facing the open front of the room
	var fwd := Vector3(0, 0, 1)
	var lp := _anim(_lira)
	if lp and lp.has_animation("glide"):
		lp.get_animation("glide").loop_mode = Animation.LOOP_LINEAR
		lp.play("glide")
	var chest := _lira.global_position + Vector3.UP * 0.32
	var paper_at := chest + Vector3(0.28, -0.02, 0.25)          # at her side, not over her face
	# The scroll in front of her, glowing; the rune circle under her.
	var paper := Sprite3D.new()
	if paper_texture:
		paper.texture = paper_texture
		paper.region_enabled = true
		paper.region_rect = Rect2(paper_texture.get_image().get_used_rect())
		paper.pixel_size = 0.22 / maxf(paper.region_rect.size.x, 1.0)
	paper.shaded = false
	paper.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_add_temp(paper)
	paper.global_position = paper_at
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.light_energy = 0.8
	light.omni_range = 2.0
	_add_temp(light)
	light.global_position = paper_at + fwd * 0.15
	var circle := _rune_circle(feet, 1.3)
	_shot(chest + Vector3(0.55, 0.42, 2.0), chest + fwd * 0.2, chest + Vector3(0.35, 0.3, 1.45), 2.4, 40.0)
	_tween(_fade, "color:a", 0.0, 0.3)
	_sfx("story_magic", -8.0)
	_tween(light, "light_energy", 2.4, 1.0)
	_tween(paper, "modulate", Color(1.6, 1.75, 2.0), 1.0)
	if await _wait(1.1):
		return true
	# The scroll thins into a sliver of light...
	var thin := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	thin.tween_property(paper, "scale", Vector3(0.04, 1.5, 1.0), 0.45)
	thin.tween_property(paper, "modulate", Color(2.5, 3.0, 3.5), 0.45)
	if await _wait(0.45):
		return true
	# ...and becomes the Light Wand, a little bigger than in her hand, turning slowly.
	paper.visible = false
	AttackFx.cast_burst(room, paper_at, Vector3.UP, LIGHT, h * 1.6)
	_sfx("clue_pickup", -4.0)
	var wand: Node3D = HAND_WEAPON.new()
	wand.kind = "bolt"
	wand._height = h
	wand.add_child(wand._wand())
	_add_temp(wand)
	var big := 1.3
	var wand_at := paper_at - Vector3.UP * 0.28 * h * big    # its middle where the scroll was
	wand.global_position = wand_at
	wand.scale = Vector3.ONE * 0.05
	var pop := create_tween().set_parallel()
	pop.tween_property(wand, "scale", Vector3.ONE * big, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(wand, "rotation:y", TAU * 1.5, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wand.flare()
	if await _wait(0.9):
		return true
	# She reaches out; it flies into her hand.
	if lp and lp.has_animation("press_button"):
		lp.play("press_button", 0.15)
	_shot(_cam.global_position, chest, chest + Vector3(0.75, 0.25, 1.65), 1.2, 44.0)
	if await _wait(0.25):
		return true
	var hand := _bone(_lira, "hand_R", chest + Vector3(0.12, 0, 0.1))
	var fly := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.tween_property(wand, "global_position", hand, 0.35)
	fly.tween_property(wand, "scale", Vector3.ONE, 0.35)
	fly.tween_property(wand, "rotation:y", 0.0, 0.35)
	if await _wait(0.35):
		return true
	# Caught: the wand is hers now (player.gd shows it in her hand), a ring of light bursts out.
	wand.visible = false
	_lira.equipped = true
	var w: Node3D = _lira.get("_weapon")
	if w and w.has_method("flare"):
		w.flare()
	AttackFx._ring(room, hand, (_cam.global_position - hand).normalized(), LIGHT, h * 0.8, 0.45)
	AttackFx._flash(room, hand, LIGHT, h * 0.9, 0.3)
	_sfx("game_start", -6.0)
	_tween(light, "light_energy", 0.9, 0.8)   # she stays lit a moment longer
	if lp and lp.has_animation("flap"):
		lp.play("flap", 0.1)
		lp.queue("glide")
	var fade_circle := create_tween()
	fade_circle.tween_method(func(a: float) -> void: (circle.material_override as ShaderMaterial).set_shader_parameter("alpha", a), 1.0, 0.0, 1.2).set_delay(0.4)
	return await _wait(1.5)


## A big rune circle on the floor under her that opens, turns and stays until the wand is caught.
func _rune_circle(feet: Vector3, size: float) -> MeshInstance3D:
	var circle := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.orientation = PlaneMesh.FACE_Y
	circle.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scenes/parts/fx/magic_circle.gdshader")
	mat.set_shader_parameter("color", LIGHT)
	mat.set_shader_parameter("alpha", 1.0)
	circle.material_override = mat
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_temp(circle)
	circle.global_position = feet + Vector3.UP * 0.03
	circle.scale = Vector3.ONE * 0.2
	var t := create_tween().set_parallel()
	t.tween_property(circle, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(circle, "rotation:y", 2.4, 4.5)
	return circle


func _add_temp(n: Node) -> void:
	room.add_child(n)
	_temp.append(n)


## The players stop reading the controllers; their animators stop driving the models.
func _freeze(on: bool) -> void:
	for body in [_kaya, _lira]:
		if body == null:
			continue
		body.set_physics_process(not on)
		body.set_process_unhandled_input(not on)
		body.velocity = Vector3.ZERO
		var animator: Node = body.get_node_or_null("Animator")
		if animator:
			animator.set_process(not on)
			animator.set_physics_process(not on)
			animator.set_process_unhandled_input(not on)


func _bone(body: Node3D, name: String, fallback: Vector3) -> Vector3:
	var skel := body.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or skel.find_bone(name) < 0:
		return fallback
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(name)).origin


func _anim(body: Node3D) -> AnimationPlayer:
	var model := body.get_node_or_null("Model")
	return model.find_child("AnimationPlayer", true, false) if model else null


## Camera: jumps to `from` looking at `target`, then glides to `to` (fov eases to `fov`).
func _shot(from: Vector3, target: Vector3, to: Vector3, seconds: float, fov: float) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_add_temp(_cam)
		_cam.fov = fov
		_cam.current = true
	if _cam_tween:
		_cam_tween.kill()
	_cam.global_position = from
	_look = target
	_cam.look_at(_look)
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(_cam, "global_position", to, seconds)
	_cam_tween.tween_property(_cam, "fov", fov, minf(seconds, 0.5))


func _process(_delta: float) -> void:
	if is_instance_valid(_cam) and not _cam.global_position.is_equal_approx(_look):
		_cam.look_at(_look)


# ---------------------------------------------------------------- the end, skipping

func _input(event: InputEvent) -> void:
	if _done:
		return
	var skip: bool = (event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A, JOY_BUTTON_START]) \
			or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER, KEY_ESCAPE])
	if skip:
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if _done:
		return
	_done = true
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25)
	await t.finished
	_cleanup()
	finished.emit()                    # main.gd puts its cameras back here and shows the card
	for bar in _bars:
		bar.visible = false
	var out := create_tween()
	out.tween_property(_fade, "color:a", 0.0, 0.3)
	await out.finished
	queue_free()


func _cleanup() -> void:
	get_tree().paused = false
	for p in _players:
		if is_instance_valid(p):
			p.stop()
	for n in _temp:
		if is_instance_valid(n):
			n.queue_free()
	if _lira:
		_lira.equipped = true
		var lp := _anim(_lira)
		if lp and lp.has_animation("idle"):
			lp.play("idle")
	_freeze(false)
	if is_instance_valid(_sheet):
		_sheet.visible = false


# ---------------------------------------------------------------- helpers

func _wait(seconds: float) -> bool:
	if seconds > 0.0:
		await get_tree().create_timer(seconds, true).timeout
	return _done


func _tween(obj: Object, prop: String, value: Variant, seconds: float) -> void:
	create_tween().tween_property(obj, prop, value, seconds)


func _tween_method(f: Callable, from: float, to: float, seconds: float) -> void:
	create_tween().tween_method(f, from, to, seconds)


func _bus(name: String) -> StringName:
	return StringName(name) if AudioServer.get_bus_index(name) != -1 else &"Master"


func _play(stream: AudioStream, db: float) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = db
	p.bus = _bus("SFX")
	add_child(p)
	p.play()
	_players.append(p)


func _sfx(name: String, db := 0.0) -> void:
	if ResourceLoader.exists(SFX % name):
		_play(load(SFX % name), db)


func _font(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(FONT)
	f.variation_opentype = {"wght": weight}
	return f


func _label(text: String, size: int, color: Color, weight: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_ui() -> void:
	var data: Dictionary = TEXTS[number]
	var en := 1 if Settings.language == "en" else 0
	_ui = CanvasLayer.new()
	_ui.layer = 6
	add_child(_ui)
	_sheet = Control.new()
	_sheet.size = Vector2(1920, 1080)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_sheet)
	var paper := TextureRect.new()
	paper.texture = load(PAPER)
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	paper.size = _sheet.size
	_sheet.add_child(paper)
	var shade := TextureRect.new()   # darker towards the edges, like scroll 5's paper
	var vg := Gradient.new()
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.1, 0.05, 0.0, 0.08), Color(0.08, 0.03, 0.0, 0.38)])
	vg.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	var vt := GradientTexture2D.new()
	vt.gradient = vg
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.05, 0.5)
	shade.texture = vt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.size = _sheet.size
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(shade)
	var caption := _label(data.caption[en], 26, Color(0.24, 0.12, 0.05, 0.9), 500)
	caption.position = Vector2(110, 82)
	_sheet.add_child(caption)
	var title := _label(data.title[en], 36, Color(0.26, 0.14, 0.06, 1.0), 520)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title.position = Vector2(960, 100)
	title.size = Vector2(860, 50)
	_sheet.add_child(title)
	_line = RichTextLabel.new()
	_line.bbcode_enabled = true
	_line.fit_content = true
	_line.scroll_active = false
	_line.position = Vector2(940, 222)
	_line.size = Vector2(900, 160)
	_line.add_theme_font_override("normal_font", _font(560))
	_line.add_theme_font_size_override("normal_font_size", 48)
	_line.add_theme_color_override("default_color", Color(0.22, 0.12, 0.04, 0.95))
	_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_line.visible_ratio = 0.0
	_sheet.add_child(_line)
	# The drawing on the left: the glow under the ink, drawn additive.
	for glow in [true, false]:
		var b := Bloom.new()
		b.glow_pass = glow
		b.position = Vector2(150, 70)
		b.size = Vector2(680, 760)
		b.scale = Vector2(1.25, 1.25)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if glow:
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			b.material = add
			_glow = b
		else:
			_ink = b
		_sheet.add_child(b)
	_motes = _make_motes()
	_sheet.add_child(_motes)
	_burn = ColorRect.new()
	_burn.size = _sheet.size
	_burn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bm := ShaderMaterial.new()
	var bs := Shader.new()
	bs.code = BURN_SHADER
	bm.shader = bs
	var noise := NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.012
	noise.noise = fnl
	bm.set_shader_parameter("noise_tex", noise)
	bm.set_shader_parameter("progress", -0.2)
	_burn.material = bm
	_sheet.add_child(_burn)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fade)
	for top in [true, false]:   # letterbox
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 60
		if not top:
			bar.offset_top = -60
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ui.add_child(bar)
		_bars.append(bar)
	var hint := Label.new()
	hint.text = "Skip: Options / Esc" if en == 1 else "Atla: Options / Esc"
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -520
	hint.offset_top = -48
	hint.offset_right = -40
	hint.offset_bottom = -16
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	hint.add_theme_font_size_override("font_size", 22)
	hint.visible = not Settings.touch   # the phone has a Skip button
	_ui.add_child(hint)


## Motes of light rising off the paper when the drawing lights up (scroll 5: embers): blue and gold.
func _make_motes() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emitting = false
	p.amount = 90
	p.lifetime = 4.0
	p.position = Vector2(960, 1100)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(980, 40)
	p.direction = Vector2(0, -1)
	p.spread = 30.0
	p.gravity = Vector2(0, -20)
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 260.0
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.9
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	p.color_ramp = ramp
	var hues := Gradient.new()
	hues.colors = PackedColorArray([Color(0.55, 0.85, 1.0), Color(1.0, 0.82, 0.45)])
	p.color_initial_ramp = hues
	var g := Gradient.new()
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	p.texture = t
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = add
	return p
