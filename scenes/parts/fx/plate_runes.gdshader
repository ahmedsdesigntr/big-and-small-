shader_type spatial;
// The rune inlay of a pressure plate (scenes/parts/plate.gd): two carved rings, a ring of rune marks
// between them and a four-pointed star in the middle, lit from inside. glow 0 = faint, 1 = pressed.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.72, 0.3, 1.0);
uniform float glow : hint_range(0.0, 1.0) = 0.0;

float band(float x, float at, float w) {
	return smoothstep(w, 0.0, abs(x - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rings = band(r, 0.86, 0.025) + band(r, 0.62, 0.02);
	// rune marks between the rings: 12 short strokes, every other one with a cross bar
	float k = a / 6.28318 * 12.0;
	float cell = fract(k) - 0.5;
	float stroke = smoothstep(0.09, 0.03, abs(cell)) * smoothstep(0.66, 0.68, r) * smoothstep(0.82, 0.80, r);
	float bar = smoothstep(0.32, 0.2, abs(cell)) * band(r, 0.74, 0.012) * step(0.5, fract(floor(k) * 0.5));
	// a four-pointed star in the middle
	float star = smoothstep(0.03, 0.0, abs(p.x) * abs(p.y) * 6.0 + r * 0.55 - 0.18) ;
	float m = clamp(rings + stroke + bar + star, 0.0, 1.0) * smoothstep(1.0, 0.95, r);
	float pulse = 0.85 + 0.15 * sin(TIME * 3.0);
	ALBEDO = color.rgb * m * mix(0.35, 2.4 * pulse, glow);
	ALPHA = m;
}
