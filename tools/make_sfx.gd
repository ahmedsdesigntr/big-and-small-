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
	quit()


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
