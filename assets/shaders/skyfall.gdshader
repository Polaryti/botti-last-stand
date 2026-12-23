shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Astravale's water: a stream over the grass and then a long way down off the edge of the land, white where it
// breaks and gone to spray before it meets the cloud. UV.x across (0 to 1), UV.y metres along; COLOR.r how
// much of it is falling, COLOR.a how much of it is left.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;

void fragment() {
	float falling = COLOR.r;
	float run = UV.y - TIME * mix(2.2, 11.0, falling);
	float broad = texture(clouds, vec2(UV.x * 0.55 + UV.y * 0.002, run * mix(0.05, 0.018, falling))).r;
	float fine = texture(clouds, vec2(UV.x * 2.3 + 0.3, run * mix(0.12, 0.035, falling))).g;
	float foam = smoothstep(0.42, 0.72, broad * 0.6 + fine * 0.5);
	float side = smoothstep(0.0, mix(0.06, 0.2, falling), UV.x) * (1.0 - smoothstep(1.0 - mix(0.06, 0.2, falling), 1.0, UV.x));
	vec3 water = mix(vec3(0.16, 0.5, 0.62), vec3(0.62, 0.84, 0.92), falling);
	ALBEDO = mix(water, vec3(0.98, 0.99, 0.97), foam * mix(0.55, 0.95, falling));
	ALPHA = clamp(side * COLOR.a * mix(0.82, 0.34 + 0.66 * foam, falling), 0.0, 1.0);
}
