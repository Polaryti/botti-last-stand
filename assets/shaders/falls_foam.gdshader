shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// White water pouring down a drop (Selvaria's falls, MapSelva "falls"): ragged streaks of foam racing
// down the sheet (UV.y runs down it, UV.x across), each lane at its own pace and length, thicker at the
// lip and the foot, the dark water showing between.

uniform vec3 foam = vec3(0.86, 0.93, 0.95);
uniform float speed = 1.5;
uniform float strength = 0.8;

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float streaks(vec2 uv, float lanes, float seed) {
	float x = uv.x * lanes + seed;
	float lane = floor(x);
	float pace = 0.7 + hash(lane + seed) * 0.8;
	float len = 0.25 + hash(lane * 1.7 + seed) * 0.45;
	float wobble = sin(uv.y * 9.0 + lane * 2.3) * 0.12;
	float across = abs(fract(x + wobble) - 0.5) * 2.0;
	float y = fract(uv.y * 1.6 - TIME * speed * pace + hash(lane * 3.1 + seed));
	float body = smoothstep(0.0, 0.12, y) * (1.0 - smoothstep(len, len + 0.25, y));
	return body * (1.0 - smoothstep(0.2, 0.85, across));
}

void fragment() {
	float s = max(streaks(UV, 13.0, 0.0), streaks(UV, 7.0, 4.7) * 0.7);
	s = max(s, streaks(UV, 21.0, 9.3) * 0.5);
	float lip = 1.0 - smoothstep(0.0, 0.14, UV.y);
	float foot = smoothstep(0.82, 1.0, UV.y);
	float edge = smoothstep(0.0, 0.1, UV.x) * (1.0 - smoothstep(0.9, 1.0, UV.x));
	ALBEDO = foam;
	ALPHA = clamp(max(s * 0.75, max(lip, foot) * 0.85) * strength * edge, 0.0, 1.0);
}
