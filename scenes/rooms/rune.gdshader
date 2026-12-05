shader_type spatial;
// The dance floor's rune circle: unshaded gold that glows, with a slow wave running round the circle.
render_mode unshaded, cull_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.7, 0.28);
uniform vec2 center = vec2(14.0, -18.0);
uniform float energy = 2.2;

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 d = wp.xz - center;
	float a = atan(d.y, d.x);
	float r = length(d);
	float wave = 0.55 + 0.45 * sin(a * 3.0 - TIME * 0.8);
	float pulse = 0.85 + 0.15 * sin(TIME * 1.3 - r * 0.6);
	ALBEDO = color * energy * (0.45 + 0.55 * wave) * pulse;
}
