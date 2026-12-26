shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// The threads of Titella (PuppetStage): a unit ribbon stood between two points, turned to the eye, never thinner
// than what a screen can show, with a light that runs up it. INSTANCE_CUSTOM: how thick, how bright, how fast.
varying float along;
varying float fine;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	vec3 way = MODEL_MATRIX[1].xyz;
	vec3 at = foot + way * UV.y;
	vec3 eye = CAMERA_POSITION_WORLD - at;
	float far = length(eye);
	vec3 side = normalize(cross(way, eye));
	float least = far * 0.0011;
	float wide = max(INSTANCE_CUSTOM.x, least);
	fine = clamp(INSTANCE_CUSTOM.x / least, 0.3, 1.0);
	at += side * (UV.x - 0.5) * wide;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	along = UV.y * length(way);
	COLOR.a *= INSTANCE_CUSTOM.y;
	UV2.x = INSTANCE_CUSTOM.z;
}

void fragment() {
	float run = pow(0.5 + 0.5 * sin(along * 0.9 - TIME * UV2.x * 9.0), 8.0);
	float edge = 1.0 - pow(abs(UV.x - 0.5) * 2.0, 2.0);
	ALBEDO = COLOR.rgb * (0.85 + 1.1 * run);
	ALPHA = COLOR.a * fine * mix(0.55, 1.0, run) * mix(0.6, 1.0, edge);
}
