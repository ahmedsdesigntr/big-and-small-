shader_type spatial;
// Lira's light shield around Kaya (light_shield.gd): a bubble of light with a bright fresnel rim, a
// faint honeycomb of light over it and ripples running up, like Nox's ghost look (fx/ghost.gdshader).
// `fade` dims it (it flickers when it is about to run out), `hit` lights it up as it breaks.
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float hit : hint_range(0.0, 1.0) = 0.0;

varying vec3 p;

// distance to the nearest edge of a honeycomb cell
float hex_edge(vec2 uv) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 q = abs(g);
	return 0.5 - max(dot(q, normalize(vec2(1.0, 1.7320508))), q.x);
}

void vertex() {
	p = VERTEX;
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	vec2 uv = vec2(atan(p.x, p.z) * 3.0, p.y * 4.0);
	float cells = 1.0 - smoothstep(0.0, 0.06, hex_edge(uv));
	float ripple = 0.5 + 0.5 * sin(p.y * 6.0 - TIME * 4.0);
	float glow = fres * 1.4 + cells * (0.18 + 0.25 * ripple) + hit * 1.5;
	ALBEDO = color.rgb * glow;
	ALPHA = clamp(glow * 0.6, 0.0, 1.0) * fade;
}
