shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert, vertex_lighting;
// Cloth hung out on Endins: washing, bunting, awnings' edges and the pennants of the stairs. UV.x: how free that corner is
// to move, 0 where it is pinned; UV.y: its own number, so that no two move together.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

varying float day;
varying float mist;
varying vec3 lamps;
varying vec2 light;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.55 + 0.45 * sin(TIME * 0.37 + at.x * 0.04 + at.z * 0.05);
	float wave = sin(TIME * 2.6 + UV.y * 40.0 + at.x * 0.9 + at.y * 1.6) + 0.45 * sin(TIME * 5.3 + UV.y * 71.0 + at.z * 1.7);
	vec3 push = NORMAL * (0.35 + wave * 0.55) * gust * UV.x;
	VERTEX += push * 0.42;
	VERTEX.y += UV.x * gust * 0.05 * wave;
	day = day_at(at);
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	vec3 place = baked_place(at);
	light = baked_light(place, 0.6);
	lamps = lamp_light(place) * lamps_by(day);
	NORMAL = normalize(NORMAL * 0.5 + vec3(wave * 0.12, 0.7, 0.0));
}

void fragment() {
	vec3 made = COLOR.rgb * mix(0.7, 1.0, light.x);
	ALBEDO = made * by_day(day) * (1.0 - mist);
	EMISSION = mix(made * lamps, mist_tone(day), mist);
	ROUGHNESS = 1.0;
}
