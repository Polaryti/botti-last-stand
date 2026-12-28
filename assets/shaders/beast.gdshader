shader_type spatial;
render_mode specular_schlick_ggx;
// The sculpted bodies of the Ferrals (BeastRig): one skin on bones. Its colours and shade are in the mesh;
// here come the strands of its fur, the cold shine of its iron, and the night's light along its edges.
// CUSTOM0: a point's place on the body at rest, and what it is made of (0 fur, 1 iron, 2 bare hide).
#include "res://assets/shaders/fur.gdshaderinc"
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/light_bake.gdshaderinc"
global uniform bool fine_picture;

const vec3 NIGHT_SHOWS = vec3(0.17, 0.19, 0.27); // (as in body.gdshader)

varying vec4 rest;
varying vec3 rest_normal;
varying vec3 lamps;
varying float day;

void vertex() {
	rest = CUSTOM0;
	rest_normal = CUSTOM1.xyz;
	day = day_at(MODEL_MATRIX[3].xyz);
	lamps = fine_picture ? vec3(0.0) : lamp_light(baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + normalize(MODEL_NORMAL_MATRIX * NORMAL) * 0.4));
}

void fragment() {
	float iron = clamp(1.0 - abs(rest.w - 1.0) * 2.0, 0.0, 1.0);
	float fur = clamp(1.0 - rest.w * 2.0, 0.0, 1.0);
	vec3 base = COLOR.rgb * 1.3;
	if (fur > 0.0) {
		float strands = mix(fur_strands(rest.xyz, rest_normal, 88.0), fur_strands(rest.xyz, rest_normal, 27.0), 0.4);
		base *= mix(1.0, 0.42 + 1.16 * strands, fur);
	}
	ALBEDO = base + vec3(0.012, 0.014, 0.018);
	ROUGHNESS = mix(0.95, 0.42, iron);
	METALLIC = iron * 0.35;
	SPECULAR = mix(0.12, 0.6, iron);
	EMISSION = rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (1.15 + base);
	EMISSION += ALBEDO * lamps * lamps_by(day);
	EMISSION += base * NIGHT_SHOWS * (1.0 - day);
	ALBEDO *= by_day(day);
}
