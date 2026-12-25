shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// What is about to stand here (AlhoraTimes.warn): the other time's walls, seen through this one as lines of light
// rising up them.
uniform float shown = 0.0;
uniform vec3 hue = vec3(1.0, 0.74, 0.36);

varying highp vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0);
	float lines = smoothstep(0.86, 1.0, abs(fract(at.y * 0.8 - TIME * 0.5) * 2.0 - 1.0));
	float far = 1.0 - smoothstep(26.0, 60.0, length(VERTEX));
	ALBEDO = hue * (edge * 0.24 + lines * 0.3 + 0.03) * shown * far;
}
