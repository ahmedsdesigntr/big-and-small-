extends SceneTree
## Makes the synthesized sound effects in audio/sfx/ (giant stomps, floor creaks, fire). No downloads, no
## extra programs: run it again after changing a recipe.
##   <Godot console exe> --headless --path . --script res://tools/make_sfx.gd
##   then once: <Godot console exe> --headless --path . --import

const RATE := 44100
const OUT := "res://audio/sfx/"


func _init() -> void:
	_save("giant_stomp_a", _stomp(11, 44.0, 1.0))
	_save("giant_stomp_b", _stomp(23, 39.0, 1.1))
	_save("giant_stomp_c", _stomp(37, 48.0, 0.95))
	_save("giant_land", _stomp(51, 34.0, 1.9))
	_save("floor_creak_a", _creak(5, 0.55, 520.0))
	_save("floor_creak_b", _creak(9, 0.7, 430.0))
	_save("fire_crackle_loop", _fire_loop(3, 8.0))
	_save("fire_burn", _fire_burn(7))
	_save("hurt_kaya", _hurt_kaya(13))
	_save("hurt_lira", _hurt_lira(17))
	_save("death_kaya", _death_kaya(19))
	_save("death_lira", _death_lira(29))
	_save("amb_house_loop", _loop(41, 14.0, _amb_house))
	_save("amb_greenhouse_loop", _loop(43, 14.0, _amb_greenhouse))
	_save("amb_dungeon_loop", _loop(47, 14.0, _amb_dungeon))
	_save("amb_boss_loop", _loop(53, 14.0, _amb_boss))
	for i in 3:
		var v := "abc"[i]
		_save("surf_stone_" + v, _step_hard(61 + i, 0.06, 0.0))
		_save("surf_marble_" + v, _step_hard(71 + i, 0.05, 0.35))
		_save("surf_grass_" + v, _step_grass(81 + i))
	quit()


# ---------------------------------------------------------------- footsteps by floor (layered over each step)

## A shoe on stone: a hard short click and a little grit. `ring` > 0: a polished floor in a big hall
## (the ballroom's marble) rings on with a short echo.
func _step_hard(seed: int, click: float, ring: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * (0.25 + ring * 1.5))
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	var body := _Resonator.new(rng.randf_range(1600.0, 2300.0), 0.96)
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		var hp := w - prev
		prev = w
		var hit := hp * exp(-t / click * 6.0) * 0.8
		var grit := hp * 0.12 * exp(-t * 30.0) * (1.0 if rng.randf() < 0.3 else 0.0)
		out[i] = hit + grit + body.tick(hit) * 3.0
	if ring > 0.0:   # the hall answers: two quieter, softer repeats
		for rep in [[0.11, 0.35], [0.23, 0.15]]:
			var d := int(RATE * rep[0])
			for i in range(n - 1, d - 1, -1):
				out[i] += out[i - d] * rep[1] * ring * 2.0
	return _finish(out, 1.2, 0.9)


## A foot in grass and soft earth: a rustle of leaves and a dull soft thud.
func _step_grass(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * 0.35)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		var hp := w - prev
		prev = w
		lp += 0.05 * (w - lp)
		var crackle := 1.0 if rng.randf() < 0.25 else 0.25   # leaves: uneven, crackly
		var rustle := hp * crackle * 0.4 * sin(PI * minf(t / 0.22, 1.0)) * exp(-t * 6.0)
		out[i] = rustle + lp * 1.2 * exp(-t * 25.0)
	return _finish(out, 1.3, 0.85)


# ---------------------------------------------------------------- hurt and death

## Kaya takes a hit: a heavy body blow (a deep punch and a dull crack) and a short groan of the ground.
func _hurt_kaya(seed: int) -> PackedFloat32Array:
	var s := _stomp(seed, 70.0, 0.35)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var res := _Resonator.new(180.0, 0.985)
	for i in mini(s.size(), int(RATE * 0.25)):
		var t := float(i) / RATE
		s[i] += res.tick(rng.randf_range(-1.0, 1.0)) * 0.35 * exp(-t * 14.0)   # the dull crack of the blow
	return _finish(s, 1.6)


## Lira takes a hit: her light cracks like thin glass, a bright falling chime and a puff of air.
func _hurt_lira(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * 0.8)
	var out := PackedFloat32Array()
	out.resize(n)
	var tones := [2350.0, 2980.0, 3710.0, 4420.0]
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for k in tones.size():
			var f: float = tones[k] * (1.0 - 0.18 * t)   # falls a little, like a sob
			v += sin(TAU * f * t + k) * exp(-t * (7.0 + k * 3.0)) / (k + 1.0)
		var w := rng.randf_range(-1.0, 1.0)
		lp += 0.3 * (w - lp)
		out[i] = v * 0.5 + (w - lp) * 0.5 * exp(-t * 40.0) + lp * 0.15 * exp(-t * 9.0)
	return _finish(out, 1.2)


## Kaya falls: the biggest boom, a long sinking rumble and the room's things crashing down.
func _death_kaya(seed: int) -> PackedFloat32Array:
	var s := _stomp(seed, 30.0, 2.8)
	var phase := 0.0
	for i in s.size():
		var t := float(i) / RATE
		phase += TAU * (60.0 * exp(-t * 0.9) + 22.0) / RATE   # a groan sinking into the floor
		s[i] += sin(phase) * 0.25 * minf(t * 4.0, 1.0) * exp(-t * 1.1)
	return _finish(s, 1.8)


## Lira fades: her sparkle falls apart, pings sinking from high to low, and a last soft breath of air.
func _death_lira(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * 2.4)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in 34:
		var at := pow(float(k) / 34.0, 1.3) * 1.8
		var f := lerpf(3600.0, 520.0, at / 1.8) * rng.randf_range(0.94, 1.06)
		var amp := 0.25 * (1.0 - at / 2.2)
		var start := int(at * RATE)
		for j in int(RATE * 0.35):
			if start + j >= n:
				break
			var t := float(j) / RATE
			out[start + j] += sin(TAU * f * t) * amp * exp(-t * 14.0)
	var res := _Resonator.new(900.0, 0.97)
	for i in n:
		var t := float(i) / RATE
		res.set_hz(lerpf(1400.0, 300.0, minf(t / 2.0, 1.0)))
		out[i] += res.tick(rng.randf_range(-1.0, 1.0)) * 0.08 * sin(PI * minf(t / 2.3, 1.0))
	return _finish(out, 1.1)


# ---------------------------------------------------------------- room ambience (quiet loops)

## Makes `seconds` of a loop with `recipe` (rng, frames) and crossfades its extra tail into the start.
func _loop(seed: int, seconds: float, recipe: Callable) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var fade := 1.0
	var raw: PackedFloat32Array = recipe.call(rng, int(RATE * (seconds + fade)))
	var m := int(RATE * seconds)
	var f := raw.size() - m
	var out := PackedFloat32Array()
	out.resize(m)
	for i in m:
		out[i] = raw[i]
	for i in f:
		var a := float(i) / f
		out[i] = raw[i] * a + raw[m + i] * (1.0 - a)
	return _finish(out, 1.0, 0.7, false)


## The old house: wind gusting behind the windows, a low room tone and wood creaking now and then.
func _amb_house(rng: RandomNumberGenerator, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var wind := _Resonator.new(300.0, 0.985)
	var brown := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		var gust := 0.5 + 0.5 * sin(t * 0.45) * sin(t * 0.17 + 1.0)
		wind.set_hz(220.0 + 260.0 * gust)
		brown = brown * 0.996 + w * 0.04
		low += 0.01 * (brown - low)
		out[i] = wind.tick(w) * 0.5 * (0.25 + gust) + low * 1.2
	for k in 4:   # creaks
		var c := _creak(rng.randi(), rng.randf_range(0.5, 0.9), rng.randf_range(330.0, 600.0))
		var at := rng.randi_range(0, n - c.size() - 1)
		var amp := rng.randf_range(0.12, 0.3)
		for j in c.size():
			out[at + j] += c[j] * amp
	return out


## The greenhouse: birds outside, insects buzzing, water dripping from the leaves.
func _amb_greenhouse(rng: RandomNumberGenerator, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var air := 0.0
	var bug := _Resonator.new(5200.0, 0.99)
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		air += 0.05 * (w - air)
		var buzz := bug.tick(w) * (0.5 + 0.5 * sin(TAU * 31.0 * t)) * (0.4 + 0.6 * pow(sin(t * 0.35), 2.0))
		out[i] = air * 0.12 + buzz * 0.25
	for k in 9:   # bird calls: little groups of quick up-and-down chirps
		var at := rng.randf_range(0.0, float(n) / RATE - 1.5)
		var base := rng.randf_range(2600.0, 4200.0)
		var notes := rng.randi_range(2, 5)
		var amp := rng.randf_range(0.15, 0.35)
		for c in notes:
			var start := int((at + c * rng.randf_range(0.09, 0.16)) * RATE)
			var len := int(RATE * rng.randf_range(0.05, 0.1))
			var phase := 0.0
			for j in len:
				if start + j >= n:
					break
				var u := float(j) / len
				phase += TAU * base * (1.0 + 0.35 * sin(PI * u)) / RATE
				out[start + j] += sin(phase) * amp * sin(PI * u)
	for k in 14:   # drips
		_drip(out, rng, rng.randi_range(0, n - RATE), rng.randf_range(1100.0, 2200.0), 0.25, 0.0)
	return out


## The iron gallery / dungeon: a deep hum, water dripping with an echo, a chain clinking far away.
func _amb_dungeon(rng: RandomNumberGenerator, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var brown := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / RATE
		brown = brown * 0.997 + rng.randf_range(-1.0, 1.0) * 0.03
		low += 0.006 * (brown - low)
		out[i] = (sin(TAU * 55.0 * t) * 0.6 + sin(TAU * 110.3 * t) * 0.25) * 0.12 + low * 1.6
	for k in 10:
		_drip(out, rng, rng.randi_range(0, n - RATE * 2), rng.randf_range(900.0, 1700.0), 0.35, 0.6)
	for k in 2:   # a chain: metal rings that don't belong to one note
		var start := rng.randi_range(0, n - RATE)
		for hit in rng.randi_range(2, 4):
			var s0 := start + int(hit * RATE * rng.randf_range(0.08, 0.14))
			for j in int(RATE * 0.4):
				if s0 + j >= n:
					break
				var t := float(j) / RATE
				out[s0 + j] += (sin(TAU * 910.0 * t) + 0.7 * sin(TAU * 1437.0 * t) + 0.5 * sin(TAU * 2213.0 * t)) \
						* 0.05 * exp(-t * 9.0)
	return out


## The ballroom with the Demon: a dark drone, a slow heavy heartbeat under it, a breath of cold air.
func _amb_boss(rng: RandomNumberGenerator, n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var dark := _Resonator.new(140.0, 0.99)
	var p1 := 0.0
	var p2 := 0.0
	var p3 := 0.0
	for i in n:
		var t := float(i) / RATE
		p1 += TAU * 41.2 / RATE
		p2 += TAU * 41.9 / RATE
		p3 += TAU * 61.8 / RATE
		var drone := (sin(p1) + sin(p2) + 0.5 * sin(p3) + 0.3 * sin(2.0 * p1)) * 0.18
		var swell := 0.6 + 0.4 * sin(t * 0.4)
		out[i] = drone * swell + dark.tick(rng.randf_range(-1.0, 1.0)) * 0.35 * (1.2 - swell)
	var beat := 1.4   # seconds between heartbeats
	var at := 0.3
	while at < float(n) / RATE - 0.6:
		for b in 2:   # lub-dub
			var start := int((at + b * 0.28) * RATE)
			for j in int(RATE * 0.3):
				if start + j >= n:
					break
				var t := float(j) / RATE
				out[start + j] += sin(TAU * (48.0 if b == 0 else 40.0) * t) * (0.5 if b == 0 else 0.35) * exp(-t * 16.0)
		at += beat
	return out


## A water drop: a quick rising ping; `echo` > 0 adds two fainter repeats (stone rooms).
func _drip(out: PackedFloat32Array, rng: RandomNumberGenerator, start: int, hz: float, amp: float, echo: float) -> void:
	var len := int(RATE * 0.12)
	var phase := 0.0
	for rep in (3 if echo > 0.0 else 1):
		var s0 := start + int(rep * RATE * 0.21)
		var a := amp * pow(echo, rep) if rep > 0 else amp
		phase = 0.0
		for j in len:
			if s0 + j >= out.size():
				break
			var t := float(j) / RATE
			phase += TAU * hz * (1.0 + 1.5 * t / 0.12) / RATE
			out[s0 + j] += sin(phase) * a * exp(-t * 45.0)


## A giant's footstep: a deep falling thump, the hit of the foot, a long ground rumble and
## things in the room rattling. size > 1 = bigger, longer, lower (landing from a jump).
func _stomp(seed: int, base_hz: float, size: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * (1.4 + 0.8 * size))
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp1 := 0.0
	var brown := 0.0
	var r1 := 0.0
	var r2 := 0.0
	for i in n:
		var t := float(i) / RATE
		# 1. the thump: a sine that drops in pitch, like a huge drum
		var f := base_hz * (1.0 + 1.4 * exp(-t * 16.0))
		phase += TAU * f / RATE
		var env := (1.0 - exp(-t * 500.0)) * exp(-t * 4.2 / size)
		var thump := (sin(phase) + 0.35 * sin(2.0 * phase) * exp(-t * 10.0)) * env
		# 2. the foot hitting the floor: a short dull burst of noise
		var w := rng.randf_range(-1.0, 1.0)
		lp1 += 0.07 * (w - lp1)
		var hit := lp1 * 3.0 * exp(-t * 28.0)
		# 3. the ground rumbling on: very low noise that fades slowly
		brown = brown * 0.997 + w * 0.03
		r1 += 0.012 * (brown - r1)
		r2 += 0.012 * (r1 - r2)
		var rumble := r2 * 9.0 * (1.0 - exp(-t * 40.0)) * exp(-t * 2.0 / size)
		out[i] = thump * 0.9 + hit + rumble
	# 4. debris: cups, frames and planks rattling for a moment after the hit
	var clicks := int(26 * size)
	for k in clicks:
		var at := 0.02 + pow(rng.randf(), 1.8) * 0.7 * size
		var amp := 0.22 * exp(-at * 3.0) * rng.randf_range(0.3, 1.0)
		var len := int(RATE * rng.randf_range(0.003, 0.012))
		var start := int(at * RATE)
		var prev := 0.0
		for j in len:
			if start + j >= n:
				break
			var x := rng.randf_range(-1.0, 1.0)
			var hp := x - prev   # high-passed: a click, not a thud
			prev = x
			out[start + j] += hp * amp * exp(-float(j) / len * 4.0)
	return _finish(out, 1.8)


## A wooden floorboard creaking under the weight: a slow, uneven pulse through two wood resonances.
func _creak(seed: int, seconds: float, body_hz: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * seconds)
	var out := PackedFloat32Array()
	out.resize(n)
	var res_a := _Resonator.new(body_hz, 0.996)
	var res_b := _Resonator.new(body_hz * 2.3, 0.994)
	var next_pulse := 0.0
	for i in n:
		var t := float(i) / RATE
		var x := 0.0
		if t >= next_pulse:
			x = rng.randf_range(0.6, 1.0)
			var rate := lerpf(22.0, 48.0, t / seconds) * rng.randf_range(0.8, 1.25)   # the creak rises
			next_pulse = t + 1.0 / rate
		var env := clampf(t / 0.08, 0.0, 1.0) * clampf((seconds - t) / 0.15, 0.0, 1.0)
		out[i] = (res_a.tick(x) + 0.6 * res_b.tick(x)) * env
	return _finish(out, 1.2, 0.6)


## A fireplace burning: a soft roar, a hiss and random crackles and snaps. Loops without a seam.
func _fire_loop(seed: int, seconds: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var fade := 0.6
	var n := int(RATE * (seconds + fade))
	var raw := PackedFloat32Array()
	raw.resize(n)
	var lp := 0.0
	var brown := 0.0
	var low := 0.0
	var flicker := 0.0
	for i in n:
		var w := rng.randf_range(-1.0, 1.0)
		lp += 0.25 * (w - lp)
		brown = brown * 0.995 + w * 0.05
		low += 0.02 * (brown - low)
		flicker += 0.0004 * (rng.randf_range(0.4, 1.0) - flicker)   # the fire breathes
		raw[i] = lp * 0.05 + low * 1.6 * (0.6 + flicker)
	var pops := int((seconds + fade) * 14.0)
	for k in pops:
		var start := rng.randi_range(0, n - 1)
		var big := rng.randf() < 0.12
		var amp := (0.6 if big else 0.25) * pow(rng.randf(), 1.5)
		var len := int(RATE * (rng.randf_range(0.006, 0.02) if big else rng.randf_range(0.001, 0.005)))
		var prev := 0.0
		for j in len:
			if start + j >= n:
				break
			var x := rng.randf_range(-1.0, 1.0)
			raw[start + j] += (x - prev) * amp * exp(-float(j) / len * 5.0)
			prev = x
	# crossfade the extra tail into the start, so the loop point can't be heard
	var m := int(RATE * seconds)
	var f := n - m
	var out := PackedFloat32Array()
	out.resize(m)
	for i in m:
		out[i] = raw[i]
	for i in f:
		var a := float(i) / f
		out[i] = raw[i] * a + raw[m + i] * (1.0 - a)
	return _finish(out, 1.0, 0.5, false)


## Touching the hot fireplace: a whoosh of flame and a sizzle.
func _fire_burn(seed: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := int(RATE * 1.1)
	var out := PackedFloat32Array()
	out.resize(n)
	var res := _Resonator.new(300.0, 0.97)
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var w := rng.randf_range(-1.0, 1.0)
		res.set_hz(lerpf(250.0, 1400.0, minf(t / 0.35, 1.0)))   # the flame flares up
		var whoosh := res.tick(w) * 0.12 * (1.0 - exp(-t * 30.0)) * exp(-t * 3.5)
		var hiss := (w - prev) * 0.18 * exp(-t * 2.5) * (0.5 + 0.5 * absf(sin(t * 90.0 + w)))
		prev = w
		out[i] = whoosh + hiss * clampf((t - 0.05) * 8.0, 0.0, 1.0)
	return _finish(out, 1.3)


## Soft-clip for weight, normalise, fade the very end.
func _finish(s: PackedFloat32Array, drive: float, peak := 0.95, fade_out := true) -> PackedFloat32Array:
	var top := 0.0
	for i in s.size():
		s[i] = tanh(s[i] * drive)
		top = maxf(top, absf(s[i]))
	var gain := peak / maxf(top, 0.0001)
	var tail := int(RATE * 0.05)
	for i in s.size():
		s[i] *= gain
		if fade_out and i > s.size() - tail:
			s[i] *= float(s.size() - i) / tail
	return s


func _save(name: String, s: PackedFloat32Array) -> void:
	var bytes := PackedByteArray()
	bytes.resize(s.size() * 2)
	for i in s.size():
		bytes.encode_s16(i * 2, int(clampf(s[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = bytes
	var err := wav.save_to_wav(OUT + name + ".wav")
	print("%s %s (%.2f s)" % ["saved" if err == OK else "FAILED", name, float(s.size()) / RATE])


## Two-pole band-pass filter: rings at one frequency (wood, a flame's roar).
class _Resonator:
	var r: float
	var c := 0.0
	var y1 := 0.0
	var y2 := 0.0

	func _init(hz: float, radius: float) -> void:
		r = radius
		set_hz(hz)

	func set_hz(hz: float) -> void:
		c = 2.0 * r * cos(TAU * hz / RATE)

	func tick(x: float) -> float:
		var y := (1.0 - r) * x + c * y1 - r * r * y2
		y2 = y1
		y1 = y
		return y
