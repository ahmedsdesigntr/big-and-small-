shader_type spatial;
// Low drifting mist: a flat plane whose noise scrolls slowly. Soft where it meets the floor or
// a wall (depth fade), so no hard line shows. Unshaded, cheap: one plane per area.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform vec4 tint : source_color = vec4(0.62, 0.72, 0.7, 1.0);
uniform float density = 0.35;
uniform float scale = 0.06;
uniform vec2 drift = vec2(0.012, 0.007);
uniform float fade = 1.2;   // metres over which it fades in front of solid things

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float a = texture(noise, wp.xz * scale + TIME * drift).r;
	float b = texture(noise, wp.xz * scale * 2.3 - TIME * drift * 1.7).r;
	float m = smoothstep(0.35, 0.85, a * 0.65 + b * 0.45);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene = -v.z / v.w;
	float soft = clamp((scene + VERTEX.z) / fade, 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = m * density * soft;
}
