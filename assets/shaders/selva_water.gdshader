shader_type spatial;
render_mode unshaded, cull_disabled;
// Selvaria's lake and stream: peaty forest water, ripples drawn in world space so the stream runs
// into the lake without a seam, carried downstream along the stream's run (UV.y, metres) at
// `flow` metres a second; the sky caught at a low angle, moonlit at night, warm at dawn.
#include "res://assets/shaders/water_light.gdshaderinc"
uniform float dawn = 0.0;
uniform float flow = 0.0;
varying vec2 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	float t = TIME;
	float drift = UV.y * step(0.001, flow) - t * flow;
	vec2 p = at;
	float w1 = sin(p.x * 0.83 + p.y * 0.51 + drift * 1.2 - t * 0.45);
	float w2 = sin(p.y * 1.27 - p.x * 0.43 + drift * 1.9 + t * 0.31) * 0.55;
	float w3 = sin((p.x - p.y) * 2.6 + drift * 3.1 - t * 0.9) * 0.3;
	float wave = (w1 + w2 + w3) / 1.85;
	float glint = pow(max(0.0, wave), 7.0);
	float facing = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float sky_in = facing * facing;
	vec3 deep = mix(vec3(0.018, 0.04, 0.045), vec3(0.08, 0.17, 0.15), dawn);
	vec3 sky = mix(vec3(0.08, 0.14, 0.22), vec3(0.62, 0.58, 0.52), dawn);
	vec3 col = mix(deep, sky, clamp(sky_in * mix(0.75, 0.55, dawn) + wave * 0.05, 0.0, 1.0));
	col += glint * mix(vec3(0.28, 0.4, 0.52), vec3(1.0, 0.82, 0.6), dawn) * 0.55;
	ALBEDO = water_light(mix(deep, col, 0.45), at, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), vec2(0.0, drift * 0.02) + t * 0.004, 0.32, dawn);
}
