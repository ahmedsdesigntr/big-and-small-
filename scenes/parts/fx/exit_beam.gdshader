shader_type spatial;
// The light column of a room's exit (exit_glow.gd): an open cylinder of light that fades out going up,
// with streaks of light drifting upward and a bright band at the floor. `glow` brightens it (open,
// both players inside).
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 color : source_color = vec4(1.0, 0.82, 0.45, 1.0);
uniform float glow : hint_range(0.0, 2.0) = 1.0;

void fragment() {
	float up = UV.y;                                   // 0 at the top of the cylinder, 1 at the floor
	float fade = pow(up, 2.2);                         // brightest at the floor, gone at the top
	float streaks = smoothstep(0.75, 1.0, sin(UV.x * 6.2832 * 14.0 + sin(UV.x * 40.0) * 0.6) * 0.5 + 0.5);
	float drift = fract(UV.y * 3.0 + TIME * 0.35);
	float rising = streaks * smoothstep(0.0, 0.2, drift) * (1.0 - smoothstep(0.6, 1.0, drift));
	float base = smoothstep(0.9, 1.0, up);             // a bright band where it meets the floor
	float a = (0.3 + rising * 0.7 + base * 0.6) * fade * glow;
	ALBEDO = color.rgb * a * 1.6;
	ALPHA = clamp(a, 0.0, 1.0);
}
