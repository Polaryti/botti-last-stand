shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Cut crystal and drawn light: each facet is as bright as it is turned to the eye, its edge burns pale, and
// a slow gleam travels through it. Colour by corner; needs no lamp, so it reads in the dark.

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float side = clamp(dot(NORMAL, normalize(vec3(-0.5, 0.75, 0.45))) * 0.5 + 0.5, 0.0, 1.0);
	float gleam = pow(0.5 + 0.5 * sin(dot(at, vec3(3.1, 5.3, 2.7)) - TIME * 1.9), 6.0);
	vec3 body = COLOR.rgb * mix(0.42, 1.08, side) + COLOR.rgb * gleam * 0.25;
	ALBEDO = mix(body, vec3(0.93, 1.0, 1.0), pow(1.0 - facing, 3.0) * 0.55 + pow(side, 9.0) * 0.35);
}
