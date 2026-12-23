shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix, fog_disabled;
// The light a region's standard stands in, seen from the others: whose it is, by its colour.
uniform vec3 hue = vec3(1.0, 0.3, 0.4);
uniform float strong = 1.0;
// It is for whoever is far off: by the standard itself it would fill half the view.
varying float far;

void vertex() {
	far = smoothstep(9.0, 34.0, distance(CAMERA_POSITION_WORLD.xz, (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xz));
}

void fragment() {
	float up = 1.0 - UV.y;
	float facing = abs(dot(NORMAL, VIEW));
	float pulse = 0.75 + 0.25 * sin(up * 40.0 - TIME * 3.0);
	ALBEDO = mix(hue, vec3(1.0), 0.12 * facing); // (mixed, not added: it stands against a bright sky)
	ALPHA = pow(1.0 - up, 1.4) * facing * pulse * 0.72 * strong * far * smoothstep(0.0, 0.04, up);
}
