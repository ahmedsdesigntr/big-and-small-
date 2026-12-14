shader_type spatial;
// The night sky: deep blue, stars of different sizes that twinkle a little, a band of haze and (moon > 0) the moon.
render_mode unshaded, cull_disabled;

uniform vec3 low : source_color = vec3(0.05, 0.07, 0.17);
uniform vec3 high : source_color = vec3(0.012, 0.016, 0.05);
uniform float stars = 14.0;      // cells across
uniform float moon = 0.0;        // its radius, in UV
uniform vec2 moon_at = vec2(0.5, 0.45);
uniform float stretch = 1.0;     // width / height of the surface

vec2 hash(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec2 uv = vec2(UV.x * stretch, UV.y);
	vec3 c = mix(high, low, UV.y);
	c += vec3(0.06, 0.07, 0.13) * exp(-pow((uv.x * 0.6 + uv.y - 0.75) * 3.0, 2.0));
	for (int layer = 0; layer < 2; layer++) {
		vec2 g = uv * stars * (1.0 + float(layer) * 1.3);
		vec2 cell = floor(g);
		vec2 h = hash(cell + float(layer) * 17.0);
		float d = length(fract(g) - 0.2 - 0.6 * h);
		float size = 0.03 + 0.07 * h.x * h.x;
		c += vec3(0.85, 0.9, 1.0) * smoothstep(size, 0.0, d) * (0.6 + 0.4 * sin(TIME * (1.0 + h.y * 2.0) + h.x * 40.0)) * step(0.35, h.y);
	}
	if (moon > 0.0) {
		float d = length(uv - vec2(moon_at.x * stretch, moon_at.y));
		c += vec3(0.4, 0.5, 0.75) * exp(-d / moon * 1.3) * 0.7;
		c = mix(c, vec3(0.95, 0.97, 1.0), smoothstep(moon, moon * 0.94, d));
	}
	ALBEDO = c;
}
