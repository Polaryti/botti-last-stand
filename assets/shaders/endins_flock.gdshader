shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled;
// The small birds of Endins (EndinsLife), a drawing for all of a flock: swallows that wheel over a region while it has
// day, and are not there by night. VERTEX.x is out along the wing. INSTANCE_CUSTOM: its own number; how wide it wheels; how
// fast; how high over its place. By turns they beat their wings and glide.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

varying float day;
varying float mist;
varying float tone;

vec3 path(float t, float own, float wide) {
	return vec3(sin(t) * wide * (1.0 + 0.3 * sin(t * 0.37 + own * 5.0)) + sin(t * 1.7 + own * 30.0) * 1.6, sin(t * 0.9 + own * 11.0) * 2.4 + sin(t * 2.3 + own * 3.0) * 0.5, cos(t) * wide * 0.8 + cos(t * 1.3 + own * 21.0) * 1.8);
}

void vertex() {
	highp vec3 home = MODEL_MATRIX[3].xyz;
	float own = INSTANCE_CUSTOM.x;
	float t = TIME * INSTANCE_CUSTOM.z + own * 6.28318;
	vec3 here = path(t, own, INSTANCE_CUSTOM.y);
	vec3 way = normalize(path(t + 0.05, own, INSTANCE_CUSTOM.y) - here);
	vec3 bend = path(t + 0.1, own, INSTANCE_CUSTOM.y) - 2.0 * path(t + 0.05, own, INSTANCE_CUSTOM.y) + here;
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), way));
	float bank = clamp(dot(bend, side) * 14.0, -0.9, 0.9);
	vec3 up = normalize(cross(way, side) + side * bank);
	side = normalize(cross(up, way));
	highp vec3 at = home + here + vec3(0.0, INSTANCE_CUSTOM.w, 0.0);
	day = day_at(at);
	float beat = sin(TIME * 15.0 + own * 90.0) * smoothstep(-0.2, 0.5, sin(TIME * 0.9 + own * 50.0));
	vec3 v = VERTEX * step(0.5, day);
	v.y += abs(VERTEX.x) * (beat * 0.75 + 0.12);
	at += side * v.x + up * v.y + way * v.z;
	tone = 0.75 + 0.25 * up.y - 0.12 * beat;
	mist = mist_at(at, CAMERA_POSITION_WORLD);
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(at, 1.0));
}

void fragment() {
	ALBEDO = mix(COLOR.rgb * tone, mist_tone(day), mist);
}
