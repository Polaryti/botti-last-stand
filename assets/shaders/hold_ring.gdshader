shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Where to stand to raise a standard: a ring filling round as it goes up.
uniform vec3 hue = vec3(1.0, 0.85, 0.45);
uniform float done = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.x, -p.y) / 6.2831853 + 0.5;
	float band = smoothstep(0.9, 0.92, r) * (1.0 - smoothstep(0.97, 0.99, r));
	float fill = step(a, done);
	float sweep = pow(0.5 + 0.5 * sin(r * 18.0 - TIME * 3.0), 8.0) * step(r, 0.9) * 0.22;
	ALBEDO = mix(hue, vec3(1.0), fill * band * 0.6);
	ALPHA = clamp(band * (0.35 + 0.65 * fill) + sweep + step(r, 0.9) * 0.05, 0.0, 1.0);
}
