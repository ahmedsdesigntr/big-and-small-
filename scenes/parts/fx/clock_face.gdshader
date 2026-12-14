shader_type spatial;
// A clock face of milky glass with the moon behind it: a ring, twelve marks and sixty minutes, dark iron.
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec3 glass : source_color = vec3(0.62, 0.74, 0.95);
uniform vec3 iron : source_color = vec3(0.03, 0.03, 0.045);
uniform float bright = 0.8;

float mark(float angle, float count, float width, float r, float from, float to) {
	float a = abs(fract(angle / TAU * count + 0.5) - 0.5) * TAU / count * r;
	return step(a, width) * step(from, r) * step(r, to);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.x, -p.y);
	float light = mix(1.0, 0.45, r) + 0.06 * sin(p.x * 9.0 + p.y * 5.0);
	float dark = max(mark(a, 12.0, 0.035, r, 0.62, 0.84), mark(a, 60.0, 0.01, r, 0.78, 0.84));
	dark = max(dark, smoothstep(0.9, 0.92, r));
	dark = max(dark, smoothstep(0.018, 0.012, abs(r - 0.56)));
	dark = max(dark, step(r, 0.06));
	ALBEDO = mix(glass * light * bright, iron, dark);
}
