shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The light a lantern throws through damp night air: a soft cone under it, thicker in mist and rain.
// One mesh for each lantern, many at a time (World.flush_beams).
global uniform highp float lamp_level;
global uniform highp vec4 mist_colour;
global uniform highp float wetness;

varying float down;
varying float shown;

void vertex() {
	down = UV.y;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = length(at - CAMERA_POSITION_WORLD);
	shown = smoothstep(1.2, 4.0, far) * (1.0 - smoothstep(28.0, 44.0, far)) * lamp_level;
}

void fragment() {
	// Full where the eye looks through the middle of the cone, nothing at its sides.
	float through = abs(dot(normalize(NORMAL), VIEW));
	float fade = (1.0 - down) * (1.0 - down) * smoothstep(0.0, 0.08, down);
	ALBEDO = COLOR.rgb * through * through * fade * shown * (0.1 + mist_colour.a * 0.16 + wetness * 0.12);
}
