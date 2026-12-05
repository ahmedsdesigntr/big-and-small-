shader_type spatial;
// Storm clouds far above room 3: drifting noise, dark; lightning.gd raises `flash` to light them up.
render_mode unshaded, cull_back, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
instance uniform float flash = 0.0;

void fragment() {
	vec2 uv = UV * 3.0 + vec2(TIME * 0.006, TIME * 0.002);
	float n = texture(noise, uv).r * 0.65 + texture(noise, uv * 2.3 + vec2(0.31, TIME * 0.004)).r * 0.35;
	vec3 c = mix(vec3(0.012, 0.015, 0.022), vec3(0.06, 0.068, 0.085), smoothstep(0.3, 0.75, n));
	ALBEDO = c + flash * vec3(0.5, 0.56, 0.72) * (0.25 + n);
}
