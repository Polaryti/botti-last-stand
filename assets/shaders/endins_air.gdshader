shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;
// What drifts in the air of Endins (EndinsLife), a drawing for all of a kind: `kind` 0, smoke that rises from a chimney;
// 1, spray over broken water; 2, fireflies where it is night. INSTANCE_CUSTOM: its own number, 0 to 1; how big; how far it
// goes; how fast. It turns to face whoever looks.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

uniform int kind = 0;
varying float shown;
varying float day;
varying float mist;
varying vec3 lamps;

void vertex() {
	highp vec3 foot = MODEL_MATRIX[3].xyz;
	float own = INSTANCE_CUSTOM.x;
	day = day_at(foot);
	vec3 off = vec3(0.0);
	float size = INSTANCE_CUSTOM.y;
	if (kind == 2) {
		float t = TIME * INSTANCE_CUSTOM.w + own * 60.0;
		off = vec3(sin(t * 0.7 + own * 9.0) + 0.4 * sin(t * 1.9), 0.45 * sin(t * 1.1 + own * 5.0), cos(t * 0.6 + own * 17.0) + 0.4 * cos(t * 1.7)) * INSTANCE_CUSTOM.z;
		shown = (1.0 - day) * smoothstep(0.1, 0.8, sin(t * 2.3 + own * 40.0) * 0.5 + 0.5);
	} else {
		float age = fract(own + TIME * INSTANCE_CUSTOM.w);
		float wind = sin(TIME * 0.31 + foot.x * 0.05) * 0.4 + 0.75;
		off = kind == 0 ? vec3(age * age * wind * 2.2 + sin(age * 9.0 + own * 20.0) * 0.16 * age, age * INSTANCE_CUSTOM.z, age * age * 0.8)
			: vec3(sin(own * 31.0) * age, (age - age * age) * 1.6 + 0.1, cos(own * 57.0) * age) * INSTANCE_CUSTOM.z;
		size *= kind == 0 ? 0.35 + age * 1.5 : 0.5 + age;
		shown = smoothstep(0.0, 0.12, age) * (1.0 - age) * (kind == 0 ? 0.42 : 0.5);
	}
	highp vec3 at = foot + off;
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	shown *= 1.0 - mist;
	lamps = lamp_light(baked_place(at)) * lamps_by(day);
	if (shown < 0.01) {
		size = 0.0;
	}
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].xyz));
	vec3 up = normalize(vec3(INV_VIEW_MATRIX[1].xyz));
	at += (right * VERTEX.x + up * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (kind == 2) {
		float core = smoothstep(0.34, 0.1, r);
		ALBEDO = mix(vec3(0.72, 0.92, 0.3), vec3(1.0, 1.0, 0.8), core);
		ALPHA = shown * (core + 0.35 * pow(max(1.0 - r, 0.0), 2.0));
	} else {
		vec3 tone = kind == 0 ? vec3(0.62, 0.6, 0.58) : vec3(0.9, 0.96, 1.0);
		ALBEDO = tone * by_day(day) * 1.05 + tone * lamps * 0.6;
		ALPHA = shown * smoothstep(1.0, 0.25, r);
	}
}
