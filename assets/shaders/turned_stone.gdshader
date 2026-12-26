shader_type spatial;
render_mode diffuse_lambert, specular_disabled, vertex_lighting;
// A creature of Endins by day (EndinsModels.stone_material): body.gdshader, with its colours gone to limestone.
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/light_bake.gdshaderinc"

varying float day;
varying vec3 stone;
varying vec3 fill;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	day = day_at(at);
	float light = dot(min(COLOR.rgb, vec3(1.0)), vec3(0.34, 0.5, 0.16));
	float stain = sin(at.x * 3.1 + at.y * 5.3) * sin(at.z * 3.7 - at.y * 4.1);
	fill = day_fill(normalize(MODEL_NORMAL_MATRIX * NORMAL), at, CAMERA_POSITION_WORLD, day);
	stone = mix(vec3(0.3, 0.27, 0.225), vec3(0.72, 0.675, 0.58), clamp(light * 1.25 + 0.12, 0.0, 1.0)) * (1.0 + stain * 0.07);
}

void fragment() {
	ALBEDO = stone;
	EMISSION = rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * 0.4;
	EMISSION += ALBEDO * fill * by_day(day) * 0.85;
	ALBEDO *= by_day(day);
	ROUGHNESS = 1.0;
}
