shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Where a beam of day falls (EndinsWar.show_broadside): the ground is lit, and its edge is sharp enough to stand by.
uniform float shown = 1.0;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float edge = smoothstep(1.0, 0.95, r);
	float rim = smoothstep(0.86, 0.97, r) * edge;
	ALBEDO = vec3(1.0, 0.84, 0.5) * shown * (edge * (0.34 + 0.05 * sin(r * 24.0 - TIME * 2.0)) + rim * 0.6);
}
