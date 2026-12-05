shader_type spatial;
// Old greenhouse glass at night, seen from inside: misty moonlit haze beyond (brighter higher up),
// a grid of small panes in thin dark leading, dirt streaks running down, a few cracked panes darker.
// World-space, so it works on the team's plain wall boxes without UVs.
render_mode cull_back;

uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.025, 0.04, 0.045);
uniform vec3 haze : source_color = vec3(0.16, 0.22, 0.24);
uniform float pane_w = 1.0;
uniform float pane_h = 1.25;
uniform float bottom = 2.5;   // below this the brick knee wall covers the glass

void fragment() {
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float along = abs(n.x) > 0.5 ? wp.z : wp.x;
	float h = clamp((wp.y - bottom) / 8.0, 0.0, 1.0);
	// haze: brighter toward the top, drifting a little
	float mist = texture(noise, vec2(along * 0.04 + TIME * 0.004, wp.y * 0.05)).r;
	vec3 c = mix(deep, haze, h * 0.8 + mist * 0.35);
	// dirt streaks running down from the leading
	float streak = texture(noise, vec2(along * 0.9, wp.y * 0.06)).r;
	c *= mix(0.55, 1.0, smoothstep(0.25, 0.7, streak));
	// pane leading
	vec2 g = vec2(along / pane_w, (wp.y - bottom) / pane_h);
	vec2 f = abs(fract(g) - 0.5);
	float lead = step(0.47, max(f.x * 1.0, f.y * pane_w / pane_h));
	// some panes cracked / blacked out
	float pane = texture(noise, (floor(g) + 0.5) * 0.173).r;
	c *= pane > 0.66 ? 0.45 : 1.0;
	c = mix(c, vec3(0.02, 0.025, 0.022), lead);
	ALBEDO = c * 0.35;
	EMISSION = c * 0.55;   // the night outside glows faintly through the glass
	ROUGHNESS = mix(0.45, 0.7, lead);
	METALLIC = 0.25;
	SPECULAR = 0.3;
}
