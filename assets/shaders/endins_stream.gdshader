shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;
// Running water on Endins: channels, races, basins and what runs out of them. UV.x: how far along, in metres, the way it
// runs; UV.y: across it, 0 to 1. COLOR.r: how white it is there (under a fall, over a sill); COLOR.g: how fast it runs.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

uniform float dusk = 0.0; // how dark a water of the night it is (Tornada's canal)
varying highp vec3 at;
varying float mist;
varying float day;
varying vec3 lamps;

float cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7)), dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 4375.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	day = day_at(at);
	lamps = lamp_light(baked_place(at + vec3(0.0, 0.5, 0.0))) * lamps_by(day);
}

void fragment() {
	highp float run = UV.x - TIME * (0.35 + 2.4 * COLOR.g);
	float side = abs(UV.y - 0.5) * 2.0;
	// Two sheets of ripples drawn out along the way it runs, the middle ahead of the sides.
	float slow = side * side * 0.35;
	float a = cells(vec2((run + slow) * 1.5, UV.y * 7.0));
	float b = cells(vec2((run * 1.35 + slow) * 3.1 + 7.0, UV.y * 13.0 + sin(run) * 0.4));
	float ripple = a * 0.6 + b * 0.4;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec3 n = normalize(vec3((a - 0.5) * 0.5, 1.0, (b - 0.5) * 0.5));
	float glance = pow(1.0 - clamp(dot(to_eye, n), 0.0, 1.0), 3.0);
	vec3 deep = mix(vec3(0.06, 0.2, 0.22), vec3(0.16, 0.36, 0.36), ripple);
	vec3 over = mix(vec3(0.09, 0.12, 0.26), vec3(0.72, 0.76, 0.66), day);
	deep = mix(deep, mix(vec3(0.012, 0.05, 0.075), vec3(0.03, 0.12, 0.15), ripple), dusk);
	over = mix(over, vec3(0.1, 0.14, 0.27) + vec3(0.2, 0.13, 0.04) * smoothstep(0.62, 0.8, b), dusk);
	vec3 to_sun = normalize(vec3(0.0, eyelid.z, 0.0) - at);
	float spark = smoothstep(0.93, 0.995, dot(reflect(-to_eye, n), to_sun)) * day;
	float foam = (1.0 - dusk * 0.85) * smoothstep(0.62 - 0.5 * COLOR.r, 0.86 - 0.42 * COLOR.r, ripple + 0.16 * smoothstep(0.7, 1.0, side));
	vec3 seen = mix(deep, vec3(0.88, 0.95, 0.95), foam * (0.4 + 0.6 * COLOR.r)) * by_day(day);
	seen += seen * lamps * 1.4;
	seen = mix(seen, over, (0.14 + 0.62 * glance) * (1.0 - 0.7 * foam * COLOR.r)) + vec3(1.0, 0.88, 0.62) * spark * 0.9;
	ALBEDO = mix(seen, mist_tone(day), mist);
}
