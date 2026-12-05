shader_type spatial;
// Polished marble with veins (from a noise texture, cheap), in world space (pieces line up across meshes). tile > 0 makes a two-colour
// checkerboard of `tile`-metre slabs with thin grout lines (the ballroom's dance floor).

uniform vec3 color_a : source_color = vec3(0.86, 0.84, 0.8);
uniform vec3 color_b : source_color = vec3(0.07, 0.06, 0.07);
uniform vec3 vein_a : source_color = vec3(0.45, 0.4, 0.36);
uniform vec3 vein_b : source_color = vec3(0.55, 0.45, 0.3);
uniform float tile = 0.0;
uniform float scale = 0.6;
uniform float rough = 0.16;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;

varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = abs((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 p = wp * scale;
	vec2 uv = wn.y > 0.5 ? p.xz : (wn.x > 0.5 ? p.zy : p.xy);
	float t = texture(noise_tex, uv * 0.12).r;
	float v = abs(sin((p.x * 0.7 + p.y * 0.4 + p.z * 0.5 + t * 5.0) * 3.0));
	float veins = 1.0 - smoothstep(0.0, 0.07, v);
	vec3 base = color_a;
	vec3 vein = vein_a;
	float grout = 0.0;
	if (tile > 0.0) {
		vec2 c = floor(wp.xz / tile);
		bool dark = mod(c.x + c.y, 2.0) >= 1.0;
		base = dark ? color_b : color_a;
		vein = dark ? vein_b : vein_a;
		vec2 e = abs(fract(wp.xz / tile) - 0.5);
		grout = smoothstep(0.485, 0.495, max(e.x, e.y));
	}
	base *= 0.88 + 0.24 * t;
	ALBEDO = mix(mix(base, vein, veins * 0.5), vec3(0.03), grout * 0.8);
	ROUGHNESS = rough + 0.12 * t + grout * 0.5;
	SPECULAR = 0.6;
}
