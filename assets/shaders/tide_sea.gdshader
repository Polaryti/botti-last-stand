shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
// The Mist Tide: grey-green water with mist moving over it, foam where it meets the land, clearer in
// the shallows and darker in the deep. Each vertex carries the height of the ground under it (UV2.x),
// so the water knows how deep it is without reading the depth buffer (too costly on a phone).
#include "res://assets/shaders/water_light.gdshaderinc"
uniform float level = 0.0;
uniform float dawn = 0.0;
uniform vec3 deep = vec3(0.03, 0.08, 0.1);
uniform vec3 shallow = vec3(0.16, 0.3, 0.3);
uniform vec3 mist = vec3(0.42, 0.62, 0.6);
uniform float coastal = 0.0;
uniform vec3 foam = vec3(0.78, 0.9, 0.86);

varying vec2 at;
varying float ground;

void vertex() {
	VERTEX.y = level;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	ground = UV2.x;
}

float wave(vec2 p, float t) {
	return sin(p.x * 0.11 + t * 0.5) * sin(p.y * 0.09 - t * 0.37)
		+ 0.5 * sin((p.x + p.y) * 0.27 + t * 0.8) * sin((p.x - p.y) * 0.21 - t * 0.6);
}

void fragment() {
	float depth = level - ground;
	float shore_aa = clamp(fwidth(depth) * 0.5, 0.002, 0.075);
	float ripple_step = max(length(dFdx(at)), length(dFdy(at)));
	if (depth <= -shore_aa) {
		discard;
	}
	// Fine ripples dissolve into the broad swell when they become smaller than a pixel.
	float detail = 1.0 - smoothstep(0.1, 0.7, ripple_step);
	float n = wave(at, TIME);
	if (detail > 0.0) {
		n += detail * 0.4 * wave(at * 2.3 + 17.0, TIME * 1.3);
	}
	float threads = 0.5 + 0.5 * sin(n * 4.0 + at.x * 0.05 - TIME * 0.3);
	threads *= threads;
	threads = threads * threads * threads;
	vec3 water = deep;
	float edge = 0.0;
	float froth = 0.6;
	float alpha = 0.9;
	if (depth < 1.6) {
		water = mix(shallow, deep, smoothstep(0.0, 1.6, depth));
		// How far off the water's edge is, not how deep it is: over a flat ford a hand's depth reaches
		// for metres, and all of it was white.
		float slope = fwidth(depth) / max(ripple_step, 0.0001);
		float off = depth / clamp(slope, 0.05, 0.6);
		float lap = 0.35 + 0.22 * sin(TIME * 1.4 + at.x * 0.35 + at.y * 0.2) + 0.3 * (textureLod(clouds, at * 0.09 + TIME * 0.004, 0.0).b - 0.5);
		edge = 1.0 - smoothstep(lap * 0.35, lap + 0.45 + ripple_step, off);
		// A second line of foam comes in behind the first and fades as it reaches it.
		float come = fract(TIME * 0.11 + textureLod(clouds, at * 0.02, 0.0).b * 0.7);
		float second = 1.0 - smoothstep(0.0, 0.32 + ripple_step, abs(off - mix(3.4, 0.7, come)));
		edge = max(edge, second * come * (1.0 - come) * 1.9);
		if (detail > 0.0 && edge > 0.0) {
			froth += detail * 0.4 * sin(at.x * 3.1 + TIME * 2.0) * sin(at.y * 2.7 - TIME * 1.6);
		}
		if (coastal > 0.0) {
			float wash = depth - (0.27 + 0.09 * n + 0.08 * sin(TIME * 1.1 + at.y * 0.19));
			float receding = 1.0 - smoothstep(0.03, 0.15 + shore_aa, abs(wash));
			water = mix(water, vec3(0.12, 0.38, 0.37), 0.32 * (1.0 - smoothstep(0.25, 1.55, depth)));
			water = mix(water, foam, receding * (0.17 + 0.16 * threads));
		}
		water = mix(water, foam, edge * froth);
		alpha = clamp(0.45 + depth * 0.5, 0.0, 0.9) * mix(1.0, 0.55, edge * 0.6) + edge * froth * 0.3;
	}
	water += mist * threads * 0.22;
	if (edge * froth < 0.95) {
		water = mix(water_light(water, at, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz), vec2(TIME * 0.006, TIME * 0.004), 0.38, 0.0), water, edge * froth);
	}
	vec3 morning = mix(vec3(0.42, 0.46, 0.5), vec3(0.96, 0.74, 0.55), threads * 0.6 + edge * 0.4);
	ALBEDO = mix(water, morning, dawn * 0.6);
	ALPHA = alpha * smoothstep(-shore_aa, shore_aa, depth);
}
