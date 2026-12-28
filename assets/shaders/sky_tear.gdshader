shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, blend_mix, depth_draw_never;
// The hole in the sky over Tornada (TornadaPortal): a rent whose edge burns, and through it the country the Ferrals come
// from: a red evening under smoke, chimneys row behind row, and fires at their feet.
uniform float open_ : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying vec3 eye_in; // where one looks from, in the hole's own frame

void vertex() {
	eye_in = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float stacks(vec2 p, float wide, float seed) {
	float n = floor(p.x / wide);
	float r = fract(sin(n * 91.7 + seed) * 4375.5);
	float x = abs(fract(p.x / wide) - 0.5);
	float roof = 0.10 + 0.13 * fract(r * 7.3) + 0.03 * step(0.5, fract(p.x / wide * 3.0));
	float top = r > 0.45 ? 0.24 + 0.34 * r : 0.0;
	float stack = step(x, 0.07 + 0.03 * step(p.y, top * 0.5)) * step(p.y, top);
	return max(step(p.y, roof), stack);
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	at.y = -at.y;
	float turn = atan(at.y, at.x);
	float rough = texture(clouds, vec2(turn * 0.32, TIME * 0.016)).r * 0.6 + texture(clouds, vec2(turn * 0.95 + 0.3, TIME * 0.045)).g * 0.4;
	float r = length(at) + (rough - 0.45) * 0.3;
	float rim = 0.86 * open_;
	if (r > rim + 0.12) {
		discard;
	}
	// Further in than its face: what is seen goes with where one looks from.
	vec2 off = clamp(eye_in.xy / max(abs(eye_in.z), 1.0), vec2(-1.2), vec2(1.2));
	vec2 far = at - off * 0.4;
	float smoke = texture(clouds, far * 0.35 + vec2(TIME * 0.006, 0.0)).r;
	float smoke2 = texture(clouds, far * vec2(0.7, 0.4) + vec2(TIME * 0.011, 0.4)).g;
	vec3 sky = mix(vec3(1.0, 0.42, 0.12), vec3(0.2, 0.045, 0.05), smoothstep(-0.55, 0.65, far.y + smoke * 0.35));
	sky = mix(sky, vec3(0.07, 0.03, 0.04), smoothstep(0.45, 0.8, smoke2) * 0.75);
	float sun = length(far - vec2(0.24, 0.02));
	sky += vec3(1.0, 0.5, 0.2) * smoothstep(0.5, 0.0, sun) * 0.5;
	vec3 c = sky;
	for (int k = 0; k < 3; k++) {
		float d = float(k);
		vec2 q = at - off * (0.34 - 0.1 * d) + vec2(d * 0.37, 0.62 - d * 0.1);
		float town = stacks(q, 0.17 + d * 0.06, d * 13.0);
		vec3 tone = mix(vec3(0.42, 0.13, 0.07), vec3(0.035, 0.02, 0.028), (d + 0.6) / 2.6);
		tone += vec3(1.0, 0.42, 0.1) * step(0.87, fract(sin(dot(floor(q * vec2(46.0, 40.0)), vec2(12.9, 78.2))) * 43758.5)) * step(q.y, 0.13) * 0.9;
		c = mix(c, tone, town);
	}
	float edge = smoothstep(rim - 0.2, rim, r);
	c = mix(c, vec3(1.0, 0.5, 0.16) * 1.5, edge * edge);
	c += vec3(1.0, 0.85, 0.6) * smoothstep(0.045, 0.0, abs(r - rim)) * 1.3;
	ALBEDO = c;
	ALPHA = 1.0 - smoothstep(rim, rim + 0.11, r);
}
