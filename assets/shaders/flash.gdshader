shader_type spatial;
render_mode unshaded, fog_disabled;
// A body the moment it is struck: white-hot where it faces you, ember at its edges, so that the blow
// lights its shape and does not paint it out.
uniform vec3 hot : source_color = vec3(1.0, 0.96, 0.88);
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.2);

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(ember, hot, smoothstep(0.15, 0.75, facing));
}
