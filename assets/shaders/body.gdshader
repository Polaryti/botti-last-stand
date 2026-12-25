shader_type spatial;
render_mode diffuse_lambert, specular_disabled, vertex_lighting;
// Creatures and what bodies wear, in the colours of their meshes (LowPoly.body_material): lit at the
// corners, which on faces this small looks the same as at every pixel, with the night's rim of light.
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/light_bake.gdshaderinc"
global uniform bool fine_picture; // on Low no lamp is live, so bodies take their light from the bake

const vec3 NIGHT_SHOWS = vec3(0.17, 0.19, 0.27); // of a body where the Eyelid is shut: what fights you has to be seen

varying vec3 lamps;
varying float day;

void vertex() {
	day = day_at(MODEL_MATRIX[3].xyz);
	lamps = fine_picture ? vec3(0.0) : lamp_light(baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + normalize(MODEL_NORMAL_MATRIX * NORMAL) * 0.4));
}

void fragment() {
	ALBEDO = COLOR.rgb + vec3(0.018, 0.022, 0.029);
	EMISSION = rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (0.95 + COLOR.rgb);
	EMISSION += ALBEDO * lamps * lamps_by(day);
	EMISSION += COLOR.rgb * NIGHT_SHOWS * (1.0 - day);
	ALBEDO *= by_day(day);
	ROUGHNESS = 1.0;
}
