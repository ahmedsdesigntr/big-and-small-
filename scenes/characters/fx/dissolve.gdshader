shader_type spatial;
// Body -> dust. progress 0 = whole, 1 = gone. It eats the body from the feet up through a noise mask,
// leaving a glowing edge. Played backwards (1 -> 0) the body forms again.
render_mode cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform sampler2D normal_tex : hint_roughness_normal;
uniform sampler2D noise_tex;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(0.45, 0.95, 1.0, 1.0);
uniform vec4 edge_color2 : source_color = vec4(1.0, 0.85, 0.5, 1.0);
uniform float edge_width = 0.12;
uniform float body_height = 0.62;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float n = texture(noise_tex, lpos.xz * 3.0 + lpos.yy * 2.0).r;
	float up = clamp(lpos.y / body_height, 0.0, 1.0);        // 0 at the feet, 1 at the head
	float order = up * 0.55 + n * 0.45;                       // small = disappears first
	float front = progress * (1.0 + edge_width);
	if (order < front - edge_width) {
		discard;
	}
	float edge = 1.0 - smoothstep(0.0, edge_width, order - (front - edge_width));
	vec3 tex = texture(albedo_tex, UV).rgb;
	ALBEDO = tex;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = 0.6;
	EMISSION = mix(edge_color.rgb, edge_color2.rgb, n) * edge * 0.9 * step(0.0001, progress);
}
