shader_type spatial;
// A ghost: glowing teal edges (fresnel), faint body, slow scanline shimmer and flicker. Additive, so it never
// hides what is behind it.
render_mode blend_add, unshaded, cull_back, depth_draw_never;

uniform vec3 tint : source_color = vec3(0.35, 0.95, 0.9);
uniform float strength = 1.0;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float seed = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	float scan = 0.75 + 0.25 * sin(wp.y * 14.0 - TIME * 3.0 + seed);
	float flick = 0.82 + 0.18 * sin(TIME * 1.7 + seed * 3.1);
	float hem = smoothstep(0.0, 0.9, wp.y - NODE_POSITION_WORLD.y + 0.2);   // fades out toward the floor
	ALBEDO = tint * (0.03 + 0.75 * f) * scan * flick * strength * hem;
}
