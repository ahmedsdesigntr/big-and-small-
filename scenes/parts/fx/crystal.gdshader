shader_type spatial;
// Glowing crystal (the Light Wand's head, the Steel Gloves' rune gems): see-through, a bright rim and a
// slow inner shimmer, like Nox's spirit (fx/ghost.gdshader). `power` flares it when it strikes.
render_mode blend_add, depth_draw_opaque, cull_back, unshaded;

uniform vec4 color : source_color = vec4(0.55, 0.92, 1.0, 1.0);
uniform float base_alpha : hint_range(0.0, 1.0) = 0.55;
uniform float rim_power = 1.6;
uniform float power : hint_range(0.0, 1.0) = 0.0;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float shimmer = 0.5 + 0.5 * sin(TIME * 3.0 + local_pos.y * 40.0 + local_pos.x * 25.0);
	vec3 c = color.rgb * (0.6 + 0.4 * shimmer + fres * 1.8) * (1.0 + power * 2.5);
	ALBEDO = c;
	ALPHA = clamp(base_alpha + fres * 0.4 + power * 0.3, 0.0, 1.0);
}
