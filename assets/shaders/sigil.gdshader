shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// The disc of light a standard carries (AstraWar._build_standard): the sign of the region it flies over, in a ring
// that fills as the standard goes up. It turns to face whoever looks.

uniform sampler2D sign_ : source_color, filter_linear_mipmap;
uniform vec3 hue = vec3(0.42, 0.62, 1.0);
uniform float done = 1.0;

void vertex() {
	vec3 to_eye = CAMERA_POSITION_WORLD - MODEL_MATRIX[3].xyz;
	vec3 side = normalize(vec3(to_eye.z, 0.0, -to_eye.x) + vec3(0.0001, 0.0, 0.0));
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(cross(side, vec3(0.0, 1.0, 0.0)) * size, 0.0),
		MODEL_MATRIX[3] + vec4(normalize(vec3(to_eye.x, 0.0, to_eye.z)) * 0.75, 0.0)); // clear of the sails
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.x, -p.y) / 6.2831853 + 0.5;
	vec3 gold = vec3(1.0, 0.8, 0.42);
	vec4 mark = texture(sign_, (p / 0.62) * 0.5 + 0.5);
	float inside = step(max(abs(p.x), abs(p.y)), 0.61);
	float on = mark.a * inside;
	float turning = step(0.5, fract(a * 24.0 + TIME * 0.12));
	float ticks = step(0.7, r) * step(r, 0.76) * turning;
	float fill = step(0.8, r) * step(r, 0.9) * step(fract(a + 0.5), done);
	float bed = step(0.8, r) * step(r, 0.9);
	float rim = step(0.93, r);
	vec3 c = mix(vec3(0.05, 0.08, 0.2), vec3(0.12, 0.2, 0.44), 1.0 - r);
	c = mix(c, vec3(0.03, 0.05, 0.13), bed);
	c = mix(c, hue * 1.15 + 0.12, clamp(fill + ticks * 0.7, 0.0, 1.0));
	c = mix(c, gold, rim);
	c = mix(c, vec3(1.0, 0.96, 0.86), on);
	ALBEDO = c;
	ALPHA = mix(0.86, 1.0, clamp(on + fill + rim, 0.0, 1.0));
}
