shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Light held in a shape: a Warden's shield, a Cantor's halo, the veil over the Orrery. Its colour is each
// corner's own; brightest where it is seen edge on, with a net of seams, flaring where `struck` says.
instance uniform float struck = 0.0;
instance uniform float gone = 0.0; // 0 whole, 1 out
varying vec3 at;

void vertex() {
	at = VERTEX;
}

float hex(vec2 p) {
	vec2 r = vec2(1.0, 1.7320508);
	vec2 a = mod(p, r) - r * 0.5;
	vec2 b = mod(p - r * 0.5, r) - r * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return max(g.x, g.x * 0.5 + g.y * 0.8660254);
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float seam = smoothstep(0.4, 0.49, hex(at.xy * 4.2));
	float wave = pow(0.5 + 0.5 * sin(at.y * 5.0 - TIME * 3.0), 6.0);
	vec3 col = mix(COLOR.rgb, vec3(1.0), clamp(seam * 0.35 + pow(1.0 - facing, 3.0) * 0.6 + struck * 0.8, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(0.34 + seam * 0.3 + wave * 0.16 + pow(1.0 - facing, 2.0) * 0.4 + struck * 0.5, 0.0, 0.95) * (1.0 - gone);
}
