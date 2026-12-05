shader_type spatial;
// The energy line from a crystal to the Demon's shield (shield.gd): it glows in the crystal's colour and
// bright pulses run along it toward the shield (the crystal feeding it). `fade` lets it snap out.
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float fade : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	float along = UV.y;                                       // 0 at the shield, 1 at the crystal
	float pulse = smoothstep(0.75, 1.0, fract(along * 5.0 + TIME * 1.6));
	float core = 1.0 - abs(UV.x * 2.0 - 1.0);                 // brighter down the middle of the strip
	float a = (0.25 + pulse * 0.9) * core * fade;
	ALBEDO = color.rgb * a * 1.8;
	ALPHA = clamp(a, 0.0, 1.0);
}
