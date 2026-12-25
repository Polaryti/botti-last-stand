shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;
// Water falling on Endins: off a sill, out of a spout, from bucket to trough. UV.x: across it, 0 to 1; UV.y: how far it has
// fallen, in metres. COLOR.r: how broken it is; COLOR.a: how much of it there is.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

varying float mist;
varying float day;
varying vec3 lamps;

void vertex() {
	highp vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at.x += sin(TIME * 3.0 + UV.y * 2.0) * 0.02 * UV.y;
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	day = day_at(at);
	lamps = lamp_light(baked_place(at)) * lamps_by(day);
}

float streak(float x, float y) {
	return 0.5 + 0.5 * sin(x * 19.0 + sin(x * 11.0) * 3.0) * sin(y * 2.1 + sin(x * 17.0) * 6.0);
}

void fragment() {
	// (It falls faster the further it has come: the streaks are drawn out by the root of the way.)
	highp float y = sqrt(max(UV.y, 0.0) + 0.05) * 5.0 - TIME * 9.0;
	float s = streak(UV.x, y) * 0.6 + streak(UV.x * 2.3 + 3.0, y * 1.7) * 0.4;
	float edge = smoothstep(0.0, 0.16, UV.x) * (1.0 - smoothstep(0.84, 1.0, UV.x));
	vec3 seen = mix(vec3(0.3, 0.5, 0.54), vec3(0.93, 0.98, 1.0), clamp(s * s + COLOR.r * 0.5, 0.0, 1.0)) * by_day(day);
	seen += seen * lamps * 1.4;
	ALBEDO = mix(seen, mist_tone(day), mist);
	ALPHA = clamp(edge * (0.42 + 0.5 * s) * mix(1.0, smoothstep(0.25, 0.6, s), COLOR.r) * COLOR.a, 0.0, 0.94);
}
