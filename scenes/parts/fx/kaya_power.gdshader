shader_type spatial;
// The power gathering in Kaya's hands (kaya_power.gd): a ball of light with a bright fresnel rim and
// waves of energy rolling over it. The surface wobbles so it looks alive. `power` (0..1) grows it in.
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.62, 0.2, 1.0);
uniform float power : hint_range(0.0, 1.0) = 1.0;

varying vec3 p;

void vertex() {
	p = VERTEX;
	float wob = sin(VERTEX.y * 9.0 + TIME * 7.0) * sin(VERTEX.x * 8.0 - TIME * 5.0) * 0.08;
	VERTEX += NORMAL * wob * power;
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.8);
	float waves = 0.5 + 0.5 * sin(length(p) * 30.0 - TIME * 9.0 + atan(p.x, p.z) * 3.0);
	float bands = smoothstep(0.55, 1.0, waves);
	float glow = fres * 1.6 + bands * 0.55 + 0.12;
	vec3 hot = mix(color.rgb, vec3(1.0, 0.95, 0.8), fres * 0.6);
	ALBEDO = hot * glow;
	ALPHA = clamp(glow * 0.7, 0.0, 1.0) * power;
}
