shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// A well that lifts whoever steps into it: a wall of light, threads of it always climbing.
uniform vec3 hue = vec3(0.5, 0.88, 1.0);
uniform float high = 20.0;

void fragment() {
	float up = (1.0 - UV.y) * high;
	float turn = UV.x * 6.2831853;
	float thread = pow(0.5 + 0.5 * sin(turn * 7.0 + up * 0.5 - TIME * 2.2), 14.0);
	float bead = pow(0.5 + 0.5 * sin(up * 2.3 - TIME * 5.0 + sin(turn * 3.0) * 2.0), 18.0);
	float ends = smoothstep(0.0, 1.5, up) * (1.0 - smoothstep(high - 3.0, high, up));
	ALBEDO = hue * (0.13 + thread * 0.5 + bead * 0.22) * ends;
}
