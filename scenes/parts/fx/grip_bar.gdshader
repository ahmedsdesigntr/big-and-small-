shader_type spatial;
// The bar over the Demon's stuck sword (demon_sword.gd show_timer()): it always faces the camera (each
// split-screen camera sees it square on), a dark frame, a fill from the left that drains as his pull
// comes, red while nobody holds the sword, cyan while Kaya holds it.
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled;

uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(1.0, 0.3, 0.2, 1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	float edge = step(0.06, uv.y) * step(uv.y, 0.94) * step(0.015, uv.x) * step(uv.x, 0.985);
	float inside = step(uv.x, 0.015 + fill * 0.97);
	vec3 c = mix(vec3(0.05, 0.04, 0.08), fill_color.rgb * (0.85 + 0.15 * (1.0 - uv.y)), inside * edge);
	ALBEDO = c;
	ALPHA = mix(0.9, 1.0, inside * edge);
}
