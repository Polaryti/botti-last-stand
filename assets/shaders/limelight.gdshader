shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A follow-spot's light in dusty air (PuppetStage): a cone from its lamp to whoever it is on. UV.y runs down it.
uniform vec3 tone : source_color = vec3(1.0, 0.86, 0.6);
uniform float power = 1.0;

varying float near;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	near = smoothstep(0.6, 3.5, length(at - CAMERA_POSITION_WORLD)); // not a wall of light to whoever stands in it
}

void fragment() {
	float through = abs(dot(normalize(NORMAL), VIEW));
	float dust = 0.82 + 0.18 * sin(UV.y * 46.0 - TIME * 1.1 + UV.x * 6.0) * sin(UV.x * 19.0 + TIME * 0.7);
	ALBEDO = tone * pow(through, 1.6) * mix(0.42, 0.13, UV.y) * dust * power * near;
}
