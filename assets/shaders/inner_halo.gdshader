shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
// The glow round the sun of Endins, always turned to whoever looks: full from where it is open, a thin ring of light
// from behind its eyelid.
#include "res://assets/shaders/light_bake.gdshaderinc"
varying float open_here;

void vertex() {
	highp vec3 centre = MODEL_MATRIX[3].xyz;
	highp vec3 ahead = normalize(CAMERA_POSITION_WORLD - centre);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.001), ahead));
	vec3 up = cross(ahead, side);
	VERTEX = side * VERTEX.x + up * VERTEX.y + ahead * 10.0;
	float open_to = eyelid.x + eyelid.y * TIME;
	open_here = smoothstep(-0.25, 0.35, ahead.x * sin(open_to) + ahead.z * cos(open_to));
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float wide = pow(max(1.0 - r, 0.0), 2.6);
	float close = pow(max(1.0 - r * 1.7, 0.0), 2.0);
	float ring = smoothstep(0.05, 0.0, abs(r - 0.31)) * 0.35;
	ALBEDO = vec3(1.0, 0.86, 0.6) * (mix(wide * 0.12 + ring * wide * 2.0, wide * 0.55 + close * 0.35, open_here));
}
