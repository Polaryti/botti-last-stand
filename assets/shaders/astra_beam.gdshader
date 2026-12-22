shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// A beam of Astravale (AstraBeam): a hair of light while it is drawn, a white-hot rod with a red edge as it
// burns.
uniform float live = 0.0;
uniform float drawn = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float run = 0.5 + 0.5 * sin(at.z * 60.0 + TIME * 40.0);
	vec3 hair = mix(vec3(1.0, 0.25, 0.4), vec3(1.0, 0.75, 0.7), drawn);
	vec3 hot = mix(vec3(1.0, 0.35, 0.45), vec3(1.0, 0.97, 0.9), smoothstep(0.25, 0.9, facing));
	ALBEDO = mix(hair, hot, live);
	ALPHA = mix(0.35 + 0.45 * drawn + 0.2 * run * drawn, 0.6 + 0.4 * facing, live);
}
