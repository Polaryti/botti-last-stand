shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The big shots of the Magitechian: a beam and a pillar (bright along the middle), a bubble (bright along its rim)
// and a wave (bright where it ends). Its mesh is a metre across and a metre high, whatever its node's scale.
uniform vec3 colour : source_color = vec3(0.4, 0.9, 1.0);
uniform float show = 1.0;
uniform float rim = 0.0; // 0 a shaft of light, 1 a bubble
uniform float flow = 3.0; // how fast its light runs along it
uniform float waves = 9.0;
uniform vec2 ends = vec2(0.02, 0.1); // how far in from its foot and its head it fades out

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float facing = abs(dot(normalize(NORMAL), VIEW));
	// A shaft is as bright across from any side, from along it too: whoever fired a beam looks down its length.
	float along = dot(VIEW, normalize((VIEW_MATRIX * vec4(MODEL_MATRIX[1].xyz, 0.0)).xyz));
	facing = mix(min(1.0, facing / sqrt(max(1.0 - along * along, 0.0004))), facing, step(0.01, rim));
	float turn = atan(local.x, local.z);
	float run = sin(local.y * waves * 6.283 - TIME * flow * 6.283 + sin(turn * 3.0 + TIME * 2.1) * 1.4);
	float shaft = facing * facing * (0.72 + 0.28 * run);
	float skin = pow(1.0 - facing, 2.2) * 1.15 + 0.05 + 0.1 * smoothstep(0.7, 1.0, run);
	float glow = mix(shaft, skin, rim);
	float h = local.y + 0.5;
	glow *= mix(smoothstep(0.0, ends.x, h) * smoothstep(0.0, ends.y, 1.0 - h), 1.0, rim);
	glow *= show;
	ALBEDO = mix(colour, vec3(1.0), clamp(glow * glow * 0.7, 0.0, 0.85)) * glow;
	ALPHA = clamp(glow * 0.6, 0.0, 1.0);
}
