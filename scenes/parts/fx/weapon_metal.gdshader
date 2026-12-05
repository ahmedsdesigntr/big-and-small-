shader_type spatial;
// The legendary weapons' metal (Steel Gloves, the wand's gold): lit metal with a coloured rim, in the
// same spirit as Nox's ghost look (fx/ghost.gdshader). `power` flares the rim and engravings when the
// weapon strikes (hand_weapon.gd flare()).

uniform vec4 albedo : source_color = vec4(0.78, 0.8, 0.86, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.55;
uniform float roughness : hint_range(0.0, 1.0) = 0.3;
uniform vec4 rim_color : source_color = vec4(1.0, 0.72, 0.3, 1.0);
uniform float rim_power = 2.5;
uniform float rim_strength = 0.6;
uniform float power : hint_range(0.0, 1.0) = 0.0;
uniform float engrave = 0.0;       // 1: thin glowing bands run around the piece (runes)

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	// a few thin rune bands: faint at rest, bright on a strike
	float bands = engrave * smoothstep(0.94, 1.0, sin(local_pos.y * 30.0 + TIME * 1.5) * 0.5 + 0.5) * (0.25 + power);
	ALBEDO = albedo.rgb;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	// metal reflects nothing in a dark room: a soft fill keeps it readable, the rim gives it shape
	EMISSION = albedo.rgb * 0.12 + rim_color.rgb * (fres * (rim_strength + power * 2.5) + bands * 2.5);
}
