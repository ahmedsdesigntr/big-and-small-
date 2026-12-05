shader_type spatial;
// The Demon's breath where it lands (demon_breath.gd): a pool of violet spirit fire on the floor.
// mode 0 = the warning while the fireball flies (a thin ring that fills in), 1 = the burning pool:
// licking flame tongues that crawl outward, a hot pink core, a bright rim, embers flickering.
render_mode blend_add, unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec4 color : source_color = vec4(0.62, 0.22, 1.0, 1.0);
uniform vec4 core : source_color = vec4(1.0, 0.45, 0.85, 1.0);
uniform float mode = 1.0;
uniform float fill : hint_range(0.0, 1.0) = 1.0;   // warning: how far it has filled in; pool: its strength
uniform float seed = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0; float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; }
	return v;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME + seed * 13.0;
	vec3 col;
	float glow;
	if (mode < 0.5) {
		// warning: a ring at the edge and a disc that grows from the middle as the fireball comes
		float ring = 1.0 - smoothstep(0.0, 0.035, abs(r - 0.96));
		float disc = (1.0 - smoothstep(fill - 0.04, fill, r)) * 0.35;
		float pulse = 0.75 + 0.25 * sin(TIME * 14.0);
		glow = (ring * pulse + disc) * smoothstep(1.0, 0.97, r);
		col = mix(color.rgb, core.rgb, 0.3);
	} else {
		// flames: noise stretched along the radius and pushed outward over time
		vec2 q = vec2(a * 2.2, r * 3.0 - t * 1.6);
		float n = fbm(q + seed) * 0.65 + fbm(p * 3.5 + vec2(t * 0.4, -t * 0.7)) * 0.55;
		float body = smoothstep(1.02, 0.55, r + (n - 0.5) * 0.45);
		float tongues = smoothstep(0.42, 0.9, n) * body;
		float rim = (1.0 - smoothstep(0.0, 0.1, abs(r - 0.9 - (n - 0.5) * 0.12))) * 0.7;
		float hot = smoothstep(0.55, 0.0, r) * (0.5 + 0.5 * n);
		float embers = step(0.985, hash(floor(p * 26.0) + floor(t * 6.0))) * body;
		glow = (body * 0.32 + tongues * 1.1 + rim + hot * 0.6 + embers * 2.0) * fill;
		col = mix(color.rgb, core.rgb, clamp(tongues * 0.6 + hot, 0.0, 1.0));
	}
	ALBEDO = col * glow * 1.7;
	ALPHA = clamp(glow, 0.0, 1.0);
}
