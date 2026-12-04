shader_type spatial;
// Translucent spirit look for Nox: her own texture tinted teal, glowing rim, the legs fade into mist.
render_mode blend_mix, depth_prepass_alpha, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float tint_mix : hint_range(0.0, 1.0) = 0.7;
uniform float alpha : hint_range(0.0, 1.0) = 0.42;   // base transparency of the whole spirit
uniform float rim_power = 2.0;
uniform float rim_strength = 1.5;
uniform float glow = 0.7;
uniform float fade_top = 0.30;      // model height (m) where the legs start to fade
uniform float fade_bottom = 0.05;   // and where they are gone
uniform float wobble = 0.004;

varying float h;

void vertex() {
	h = VERTEX.y;
	VERTEX.x += sin(TIME * 3.0 + VERTEX.y * 18.0) * wobble;
	VERTEX.z += cos(TIME * 2.3 + VERTEX.y * 14.0) * wobble;
}

void fragment() {
	vec3 tex = texture(albedo_tex, UV).rgb;
	float lum = dot(tex, vec3(0.3, 0.59, 0.11));
	vec3 base = mix(tex, tint.rgb * (0.45 + lum * 1.6), tint_mix);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float fade = smoothstep(fade_bottom, fade_top, h);
	ALBEDO = base;
	EMISSION = tint.rgb * (glow + fres * rim_strength);
	ALPHA = clamp((alpha + fres * 0.45) * fade, 0.0, 1.0);
	ROUGHNESS = 0.4;
}
