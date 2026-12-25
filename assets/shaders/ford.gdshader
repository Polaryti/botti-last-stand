shader_type spatial;
render_mode unshaded, shadows_disabled;
// The river Rodamón wades (docs/RODAMON.md): dark water sliding down under the moon, white where the legs part it.
// Everything is told in the world, so that it stands still under the fort while the land goes past.
uniform vec3 deep = vec3(0.03, 0.07, 0.09);
uniform vec3 sky = vec3(0.2, 0.28, 0.4);
global uniform float baked_moon;
varying vec3 there;
void vertex() {
	there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 at = UV * vec2(420.0, 72.0);
	float t = TIME;
	float a = sin(at.x * 0.55 + sin(at.y * 0.31 + t * 0.7) * 1.6 - t * 1.5);
	float b = sin(at.y * 0.8 + sin(at.x * 0.23 - t * 0.5) * 2.0 + t * 0.9);
	float lines = smoothstep(0.86, 1.0, a * 0.5 + b * 0.5 + 0.12);
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - there);
	float glance = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 2.2);
	vec3 c = mix(deep, sky, 0.18 + glance * 0.72) + vec3(0.5, 0.56, 0.62) * lines * 0.22;
	// Foam round where its legs and belly part the stream, and trailing down from them.
	vec2 off = vec2(max(abs(there.x) - 24.0, 0.0), max(abs(there.z) - 30.0, 0.0));
	float wake = smoothstep(16.0, 0.0, length(off) + sin(there.z * 0.7 + there.x * 0.4 + t * 2.0) * 2.0);
	c = mix(c, vec3(0.5, 0.58, 0.64), wake * (0.35 + 0.65 * smoothstep(0.1, 0.8, a * b + 0.3)) * 0.7);
	ALBEDO = c;
}
