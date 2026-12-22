shader_type spatial;
render_mode diffuse_lambert, specular_disabled, vertex_lighting;
// Creatures and what bodies wear, in the colours of their meshes (LowPoly.body_material): lit at the
// corners, which on faces this small looks the same as at every pixel, with the night's rim of light.
#include "res://assets/shaders/rim.gdshaderinc"

void fragment() {
	ALBEDO = COLOR.rgb + vec3(0.018, 0.022, 0.029);
	EMISSION = rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (0.95 + COLOR.rgb);
	ROUGHNESS = 1.0;
}
