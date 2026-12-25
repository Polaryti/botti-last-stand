shader_type spatial;
render_mode diffuse_lambert, specular_disabled, vertex_lighting;
// The horse everyone rides (HorseModel), its head towards -Z. A leg (its corners say so in UV.x: 1 fore, 2 hind)
// swings from the hip and folds at the knee as it comes forward, each at its own moment of the stride (UV.y), by as
// much as gait says: 0 stands, 1 gallops. The neck nods, the body rocks, the tail lifts. Lit like every other body.
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/light_bake.gdshaderinc"
global uniform bool fine_picture;

uniform float gait = 1.0;

varying vec3 lamps;
varying float day;

const float HIP = 1.0;
const float KNEE = 0.52;

vec2 turned(vec2 p, vec2 round_, float a) { // (z, y)
	vec2 d = p - round_;
	return round_ + vec2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float seed = fract(world.x * 0.0477 + world.z * 0.0477);
	float beat = TIME * 1.85 + seed * 0.0;
	float rock = sin(TAU * beat) * gait;
	if (UV.x > 0.5) {
		bool hind = UV.x > 1.5;
		float at = TAU * (beat - UV.y);
		float swing = sin(at) * 0.62 * gait;
		float fold = max(0.0, cos(at + 0.35)) * (hind ? 1.0 : 1.25) * gait;
		vec2 hip = vec2(hind ? 0.84 : -0.5, HIP);
		vec2 p = vec2(VERTEX.z, VERTEX.y);
		vec2 n = vec2(NORMAL.z, NORMAL.y);
		if (p.y < KNEE + 0.02) {
			p = turned(p, vec2(hip.x + (hind ? 0.05 : 0.0), KNEE), fold);
			n = turned(n, vec2(0.0), fold);
		}
		p = turned(p, hip, swing);
		n = turned(n, vec2(0.0), swing);
		VERTEX.z = p.x;
		VERTEX.y = p.y;
		NORMAL.z = n.x;
		NORMAL.y = n.y;
	} else {
		float neck = clamp(-0.62 - VERTEX.z, 0.0, 1.2);
		VERTEX.y += (sin(TIME * 1.6 + seed * 6.0) * 0.04 * (1.0 - gait) - rock * 0.09) * neck;
		VERTEX.z -= neck * neck * 0.12 * gait;
		float tail = clamp(VERTEX.z - 1.14, 0.0, 1.0) * clamp(1.5 - VERTEX.y, 0.0, 1.0);
		VERTEX.x += sin(TIME * mix(2.2, 9.0, gait) + seed * 9.0) * tail * 1.1;
		VERTEX.z += tail * gait * 2.0;
		VERTEX.y += tail * gait * 1.2;
	}
	// The whole of it rocks from the forehand to the quarters, and has a moment off the ground.
	float lean = rock * 0.05;
	VERTEX.y += (VERTEX.z - 0.15) * lean + max(0.0, sin(TAU * (beat - 0.2))) * 0.09 * gait;
	day = day_at(MODEL_MATRIX[3].xyz);
	lamps = fine_picture ? vec3(0.0) : lamp_light(baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + normalize(MODEL_NORMAL_MATRIX * NORMAL) * 0.4));
}

void fragment() {
	ALBEDO = COLOR.rgb + vec3(0.018, 0.022, 0.029);
	EMISSION = rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (0.95 + COLOR.rgb);
	EMISSION += ALBEDO * lamps * lamps_by(day);
	ALBEDO *= by_day(day);
	ROUGHNESS = 1.0;
}
