shader_type spatial;
// Torch flame: an upright billboard quad (turns only around Y) with scrolling noise licking upward.
// Additive and unshaded: cheap, glows over the dark stone.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float speed = 1.6;

void vertex() {
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	vec3 fwd = normalize(cross(side, vec3(0.0, 1.0, 0.0)));
	float sx = length(MODEL_MATRIX[0].xyz), sy = length(MODEL_MATRIX[1].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * sx, 0.0), vec4(0.0, sy, 0.0, 0.0), vec4(fwd, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float y = 1.0 - UV.y;   // 0 at the bottom, 1 at the tip
	float n = texture(noise, vec2(UV.x * 1.3 + NODE_POSITION_WORLD.x, UV.y * 1.1 + TIME * speed)).r;
	float x = (UV.x - 0.5) * 2.0 + (n - 0.5) * 0.7 * y;
	float w = mix(0.75, 0.05, y);
	float body = 1.0 - smoothstep(w * 0.45, w, abs(x));
	body *= 1.0 - smoothstep(0.55, 1.0, y + (n - 0.5) * 0.45);
	body *= smoothstep(0.0, 0.12, y);
	vec3 c = mix(vec3(1.0, 0.32, 0.05), vec3(1.0, 0.82, 0.45), (1.0 - y) * body);
	ALBEDO = c * body * 1.8;
	ALPHA = body;
}
