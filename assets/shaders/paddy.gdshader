shader_type spatial;
render_mode unshaded, fog_disabled, cull_back, shadows_disabled;
// The flooded fields and pools of Endins: still water with the land overhead in it, its day and its night, and the sun
// where it hangs.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

uniform vec3 tint = vec3(0.1, 0.15, 0.08); // what one sees through it, looking down
const float RADIUS = 292.0; // EndinsLand.RADIUS
varying highp vec3 at;
varying float mist;
varying float day;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	day = day_at(at);
}

void fragment() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec2 run = vec2(sin(at.x * 1.3 + TIME * 0.9) + sin(at.z * 2.1 - TIME * 0.7), cos(at.z * 1.5 + TIME * 0.8) + sin(at.x * 2.7 + at.z + TIME * 1.1)) * 0.011;
	vec3 n = normalize(vec3(run.x, 1.0, run.y));
	vec3 way = reflect(-to_eye, n);
	// Where that way meets the inside of the world.
	vec3 from = at - vec3(0.0, RADIUS - 2.0, 0.0);
	float b = dot(from, way);
	float far = -b + sqrt(max(b * b - dot(from, from) + RADIUS * RADIUS, 0.0));
	highp vec3 there = at + way * far;
	float their_day = day_at(there);
	vec3 cell = floor(there * 0.045);
	float own = fract(sin(dot(cell, vec3(12.99, 78.23, 37.72))) * 4375.5);
	vec3 fields = mix(mix(vec3(0.56, 0.47, 0.2), vec3(0.28, 0.42, 0.15), smoothstep(0.3, 0.7, own)), vec3(0.8, 0.8, 0.76), step(0.93, own));
	vec3 over = mix(fields * vec3(0.12, 0.16, 0.33), fields * 0.95, their_day);
	over = mix(over, mist_tone(their_day), 1.0 - exp(-far / 620.0));
	over += (1.0 - their_day) * vec3(1.0, 0.66, 0.3) * step(0.988, fract(own * 91.7 + dot(floor(there * 0.4), vec3(0.37, 0.71, 0.13)))) * 0.8;
	vec3 to_sun = normalize(vec3(0.0, eyelid.z, 0.0) - at);
	float near_sun = max(dot(way, to_sun), 0.0);
	float open_here = 0.12 + 0.88 * day;
	over += vec3(1.0, 0.86, 0.58) * (smoothstep(0.9965, 0.998, near_sun) * 2.2 + pow(near_sun, 60.0) * 0.45) * open_here;
	float glance = 0.32 + 0.68 * pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 2.5);
	vec3 seen = mix(tint * (0.2 + 0.8 * day) * mix(vec3(0.5, 0.65, 1.0), vec3(1.0), day), over, glance);
	ALBEDO = mix(seen, mist_tone(day), mist);
}
