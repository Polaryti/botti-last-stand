shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Everything built that stands still: walls, roofs, rocks, trunks, props (StaticBatch). Matt, with the
// moon's shadows and the dark of corners and eaves from the map's baked light.
#include "res://assets/shaders/light_bake.gdshaderinc"
global uniform bool fine_picture; // on Low the light is read at the corners

varying vec3 baked_at;
varying vec2 at_corner;
varying float moonlit;
varying float upward;
varying float faces_up;

void vertex() {
	vec3 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	faces_up = out_of.y;
	upward = 0.88 + 0.12 * out_of.y; // the sky lights a roof more than a wall, and a wall more than an eave
	// Read a little off the face, in the air in front of it.
	baked_at = baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + out_of * 0.6);
	at_corner = fine_picture ? vec2(1.0) : baked_light(baked_at, faces_up);
}

void fragment() {
	vec2 light = fine_picture ? baked_light(baked_at, faces_up) : at_corner;
	moonlit = light.x;
	ALBEDO = COLOR.rgb + NIGHT_SHEEN;
	AO = light.y * upward;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? moonlit : 1.0) / PI);
}
