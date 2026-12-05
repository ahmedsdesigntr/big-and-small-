shader_type spatial;
// Overlay on every mesh of the Demon King (demon.gd):
//   flash   a hit lights his whole body up for a moment (flash_color)
//   cracks  the Kings' secret (all 6 parchment pieces): while giant and fairy stand together his armour
//           cracks, glowing seams spread over it and pulse
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;

uniform vec4 flash_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 crack_color : source_color = vec4(1.0, 0.62, 0.22, 1.0);
uniform float cracks : hint_range(0.0, 1.0) = 0.0;
uniform float crack_scale = 0.9;   // cells per metre: cracks about a metre apart on the 10 m King

varying vec3 p;

vec3 hash3(vec3 q) {
	q = vec3(dot(q, vec3(127.1, 311.7, 74.7)), dot(q, vec3(269.5, 183.3, 246.1)), dot(q, vec3(113.5, 271.9, 124.6)));
	return fract(sin(q) * 43758.5453);
}

// distance between the nearest and second nearest cell points: small on the seams between cells
float seams(vec3 x) {
	vec3 cell = floor(x);
	vec3 f = fract(x);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int i = -1; i <= 1; i++)
	for (int j = -1; j <= 1; j++)
	for (int k = -1; k <= 1; k++) {
		vec3 g = vec3(float(i), float(j), float(k));
		vec3 r = g + hash3(cell + g) - f;
		float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return sqrt(d2) - sqrt(d1);
}

void vertex() {
	p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;   // metres: the model's own units are tiny
}

void fragment() {
	float seam = 1.0 - smoothstep(0.0, 0.05, seams(p * crack_scale));
	float pulse = 0.65 + 0.35 * sin(TIME * 4.0 + p.y * 1.5);
	vec3 c = flash_color.rgb * flash + crack_color.rgb * seam * cracks * pulse * 2.2;
	ALBEDO = c;
	ALPHA = clamp(flash * 0.6 + seam * cracks, 0.0, 1.0);
}
