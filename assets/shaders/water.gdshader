shader_type spatial;
render_mode unshaded, cull_disabled;
// A dark river that catches the moon, and at sunrise the sky. Costs one opaque surface.
#include "res://assets/shaders/water_light.gdshaderinc"
uniform float dawn = 0.0;
uniform vec3 deep = vec3(0.016, 0.042, 0.075);
uniform vec3 glint = vec3(0.2, 0.3, 0.42);
uniform float ripple = 0.0; // Soft bands under the bright streaks, for water seen by daylight.

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float across = min(abs(UV.x - 0.5) * 2.0, 1.0);
	float s = UV.y * 0.55 - TIME * 0.42;
	float streak = sin(s + sin(UV.x * 17.0) * 1.3) * sin(s * 0.37 + UV.x * 31.0);
	// Pixel-width filtering keeps moon glints stable at shallow viewing angles.
	float aa = min(fwidth(streak), 0.18);
	streak = smoothstep(0.55 - aa, 0.96 + aa, streak) * (1.0 - across * 0.55);
	float band = sin(UV.y * 1.7 - TIME * 0.7 + sin(UV.x * 5.0) * 1.6) * 0.5 + 0.5;
	vec3 night = mix(deep + (glint - deep) * band * ripple, glint, streak);
	vec3 morning = mix(vec3(0.3, 0.33, 0.38), vec3(0.98, 0.72, 0.5), streak);
	night = water_light(mix(deep, night, 0.5), at, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), vec2(TIME * 0.012, -TIME * 0.009), 0.32, 0.0);
	// White water along the banks, breaking up and closing again as it runs.
	float bank = smoothstep(0.8, 0.97, across + (textureLod(clouds, at * 0.13 + vec2(0.0, TIME * 0.05), 0.0).b - 0.5) * 0.3);
	night = mix(night, vec3(0.34, 0.43, 0.5), bank * 0.45);
	morning = mix(morning, vec3(0.95, 0.9, 0.85), bank * 0.45);
	ALBEDO = mix(night, morning, dawn);
}
