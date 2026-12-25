shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A beam of day thrown down by the mirrors of the Rice (EndinsWar.show_broadside).
uniform float shown = 1.0;
varying float up;

void vertex() {
	up = VERTEX.y / 90.0 + 0.5;
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float dust = 0.8 + 0.2 * sin(UV.x * 60.0 + TIME * 0.7) * sin(UV.y * 9.0 - TIME * 1.3);
	ALBEDO = vec3(1.0, 0.85, 0.52) * (0.34 * shown * facing * facing * dust * (1.0 - up * 0.7));
}
