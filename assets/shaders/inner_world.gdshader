shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// The rest of Endins (InnerSun): the land up its sides and over one's head, too far to be reached. Lit by the sun in the
// middle, but for the half its eyelid shuts off; there the windows of its towns are lit, and its waters shine.
// COLOR.a: 1 land, 0.5 water, 0 a window.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

varying vec3 tone;

void vertex() {
	highp vec3 there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float day = day_at(there);
	vec3 to_sun = normalize(vec3(0.0, eyelid.z, 0.0) - there);
	float air = 1.0 - exp(-distance(CAMERA_POSITION_WORLD, there) / 760.0);
	if (COLOR.a < 0.25) {
		float own = fract(dot(floor(there * 0.7), vec3(12.99, 78.23, 37.72)) * 0.31);
		tone = mix(COLOR.rgb * (1.25 + 0.5 * own), vec3(0.42, 0.36, 0.3), smoothstep(0.0, 0.35 + 0.5 * own, day));
	} else {
		vec3 out_of = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
		float faces = 0.42 + 0.58 * max(dot(out_of, to_sun), 0.0);
		vec3 lit = COLOR.rgb * mix(vec3(0.13, 0.18, 0.36), vec3(1.2, 1.07, 0.85) * faces, day) * mix(vec3(1.0), LOW_SUN, 2.0 * day * (1.0 - day));
		if (COLOR.a < 0.75) {
			vec3 to_eye = normalize(CAMERA_POSITION_WORLD - there);
			lit += vec3(1.0, 0.88, 0.6) * pow(max(dot(reflect(-to_sun, out_of), to_eye), 0.0), 14.0) * (0.12 + 0.7 * day);
		}
		tone = mix(lit, mist_tone(day), air);
	}
}

void fragment() {
	ALBEDO = tone;
}
