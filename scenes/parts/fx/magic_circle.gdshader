shader_type spatial;
// The rune circle that opens under Lira's feet when she casts (attack_fx.gd magic_circle()):
// two thin rings, a ring of small rune marks between them and a six-pointed star, all glowing.
render_mode blend_add, unshaded, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float alpha : hint_range(0.0, 1.0) = 1.0;

float band(float v, float at, float w) {
	return 1.0 - smoothstep(0.0, w, abs(v - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rings = band(r, 0.95, 0.03) + band(r, 0.78, 0.02) + band(r, 0.42, 0.02);
	// rune marks: short dashes between the two outer rings
	float marks = band(r, 0.865, 0.035) * step(0.55, fract(a * 24.0 / 6.2832));
	// a six-pointed star: two triangles, drawn as lines at the right distance per angle
	float star = 0.0;
	for (int k = 0; k < 2; k++) {
		float off = float(k) * 3.14159 / 3.0;
		float seg = mod(a + off, 2.0944) - 1.0472;
		float d = 0.78 * 0.5 / cos(seg);
		star += band(r, d, 0.02);
	}
	float glow = (rings + marks * 0.8 + star * 0.7) * smoothstep(1.0, 0.92, r);
	ALBEDO = color.rgb * glow * 1.6;
	ALPHA = clamp(glow, 0.0, 1.0) * alpha;
}
