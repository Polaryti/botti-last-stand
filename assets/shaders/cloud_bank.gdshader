shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, blend_mix;
// A bank of cloud the title's fleet flies through (TitleFleet): it faces the eye, is torn at its edges, gold where the
// light comes from and mauve under it, and thins away as it reaches the eye.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying float show_;
varying vec2 seed;
varying float off;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	show_ = length(MODEL_MATRIX[2].xyz);
	seed = INSTANCE_CUSTOM.xy;
	vec3 v = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	off = -v.z;
	VERTEX = v + vec3(VERTEX.xy * size, 0.0);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float body = texture(clouds, UV * vec2(0.3, 0.2) + seed + vec2(TIME * 0.002, 0.0)).r * 0.65 + texture(clouds, UV * vec2(0.9, 0.6) + seed.yx - vec2(TIME * 0.006, 0.0)).g * 0.45;
	float round_ = 1.0 - smoothstep(0.15, 1.0, length(p * vec2(1.0, 1.15)));
	float a = smoothstep(0.28, 0.75, body * (0.45 + round_ * 0.85)) * round_;
	float lit = clamp(0.55 - p.y * 0.55 + (body - 0.5) * 0.9, 0.0, 1.0);
	ALBEDO = mix(vec3(0.62, 0.5, 0.62), vec3(1.0, 0.86, 0.66), lit);
	ALPHA = a * 0.85 * show_ * smoothstep(4.0, 34.0, off);
}
