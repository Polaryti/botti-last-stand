shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert, vertex_lighting;
// The sunflowers of Endins (EndinsGrown.sunflower): by day they look up at the sun, by night their heads hang and
// their petals shut. UV2.x: 1 on the head, which turns about the top of the stem; UV2.y: 1 on its petals.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"

varying float mist;
varying float day;
varying vec2 lit;

const vec3 NECK = vec3(0.0, 3.4, 0.05);
const vec3 HEART = vec3(0.0, 0.34, 0.36);

void vertex() {
	highp vec3 root = MODEL_MATRIX[3].xyz;
	day = day_at(root);
	float own = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 4375.5);
	float awake = smoothstep(0.15 * own, 0.6 + 0.4 * own, day);
	if (UV2.x > 0.5) {
		vec3 p = VERTEX;
		if (UV2.y > 0.5) { // petals fold in over the heart
			vec3 from = p - HEART;
			float out_ = length(from.xy);
			from.xy *= mix(0.55, 1.0, awake);
			from.z += (1.0 - awake) * out_ * 0.75;
			p = HEART + from;
		}
		float nod = mix(1.75, -0.72, awake); // from looking at its own foot to looking at the sun
		float c = cos(nod);
		float s = sin(nod);
		VERTEX = NECK + vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
	float wave = sin(TIME * 1.1 + root.x * 0.5 + root.z * 0.4) + 0.35 * sin(TIME * 2.3 + own * 6.0);
	float h = VERTEX.y;
	VERTEX.x += wave * 0.006 * h * h;
	vec2 light;
	vec4 land = baked_root(root, light);
	lit = light;
	NORMAL = normalize(NORMAL * 0.7 + vec3(0.0, 0.7, 0.0));
	mist = mist_at(root + vec3(0.0, 1.5, 0.0), CAMERA_POSITION_WORLD);
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(0.62, 1.0, lit.x) * by_day(day) * (1.0 - mist);
	AO = 0.4 + 0.6 * lit.y;
	EMISSION = mix(vec3(0.0), mist_tone(day), mist);
	ROUGHNESS = 1.0;
}
