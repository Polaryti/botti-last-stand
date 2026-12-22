shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A bridge of light (LightBridge): a tread of long hexagons with bright seams, laid from both ends as `lit`
// goes from 0 to 1, the last of it still sparking where it meets.
uniform float lit = 0.0;
uniform vec3 hue = vec3(1.0, 0.86, 0.6);
uniform vec3 other = vec3(0.62, 0.55, 1.0);

varying vec2 across_along;
varying vec2 far_curb;

void vertex() {
	across_along = UV;
	far_curb = UV2;
}

float hex(vec2 p) { // 0 in the middle of a hexagon, 0.5 on its edge
	vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return max(g.x, g.x * 0.5 + g.y * 0.8660254);
}

void fragment() {
	float laid = lit * 1.06;
	if (far_curb.x > laid) discard;
	float front = smoothstep(laid - 0.07, laid, far_curb.x) * step(lit, 0.995);
	float x = across_along.x;
	float y = across_along.y;
	vec3 col;
	float a;
	if (far_curb.y > 0.5) {
		col = hue;
		a = 0.75 * (1.0 - smoothstep(-0.4, 1.0, x)) + 0.1;
	} else {
		float seam = smoothstep(0.42, 0.49, hex(vec2(x * 2.2, y * 0.8)));
		float edge = smoothstep(0.8, 1.0, abs(x));
		float pulse = pow(0.5 + 0.5 * sin(y * 0.32 - TIME * 1.6), 10.0);
		col = mix(other, hue, 0.35 + 0.4 * abs(x)) * (0.62 + 0.25 * pulse);
		col = mix(col, vec3(1.0, 0.97, 0.88), max(seam * 0.5, edge * 0.8));
		a = 0.46 + seam * 0.22 + edge * 0.4 + pulse * 0.12;
	}
	col = mix(col, vec3(1.0), front);
	ALBEDO = col;
	ALPHA = clamp(max(a, front), 0.0, 0.94) * smoothstep(0.0, 0.05, lit);
}
