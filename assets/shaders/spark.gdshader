shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A Magitechian's spark: a streak of light from its head (the instance's origin) back along the instance's
// Z, always facing the eye, round at both ends. The instance's X is as long as the streak is wide.

varying vec2 along; // across it (-1 to 1), and along it in widths, from the head
varying float longness;
varying float near;

void vertex() {
	vec3 head = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec3 tail = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + MODEL_MATRIX[2].xyz, 1.0)).xyz;
	tail.z = min(tail.z, -0.12); // (a tail behind the eye would turn the streak inside out)
	float wide = length(MODEL_MATRIX[0].xyz);
	wide = min(wide, 0.012 - head.z * mix(0.045, 0.3, step(0.9, wide))); // never large on the screen: it leaves from beside the eye
	near = smoothstep(0.3, 2.6, -head.z);
	vec2 line = tail.xy - head.xy;
	float run = length(line);
	vec2 way = run > 0.0001 ? line / run : vec2(0.0, 1.0);
	vec2 side = vec2(-way.y, way.x);
	bool at_tail = UV.y > 0.5;
	vec3 at = at_tail ? tail : head;
	at.xy += side * (UV.x * 2.0 - 1.0) * wide + way * (at_tail ? wide : -wide);
	longness = run / max(wide, 0.0001);
	along = vec2(UV.x * 2.0 - 1.0, at_tail ? longness + 1.0 : -1.0);
	VERTEX = at;
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float past = max(0.0, max(-along.y, along.y - longness));
	float glow = clamp(1.0 - length(vec2(along.x, past)), 0.0, 1.0);
	float down = clamp(along.y / max(longness, 0.001), 0.0, 1.0) * step(0.5, longness); // 0 at the head, 1 at the tail
	float show = COLOR.a * mix(0.35, 1.0, near) * (1.0 - down * 0.85);
	float core = smoothstep(0.6, 0.95, glow) * COLOR.a * (1.0 - down);
	ALBEDO = (COLOR.rgb * glow * glow + mix(COLOR.rgb, vec3(1.0), 0.55) * core * 0.4) * show;
	ALPHA = clamp(glow * glow * 0.8 + core * 0.2, 0.0, 1.0) * show; // it covers what is behind it a little, so many together do not burn white
}
