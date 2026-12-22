shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert, vertex_lighting;
// Crops and grass moving in the wind. Everything is in the vertex stage, so it costs next to nothing.
#include "res://assets/shaders/light_bake.gdshaderinc"

uniform float strength = 0.09;

varying vec4 lit; // the light it stands in, over its colour; a: how open its place is

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	vec2 light;
	vec4 land = baked_root(world, light);
	// Its foot has the colour of the ground it grows from.
	vec3 tone = mix(COLOR.rgb, land.rgb, land.a * 0.75 * (1.0 - smoothstep(0.0, 0.42, h)));
	lit = vec4(tone * mix(0.66, 1.0, light.x), light.y);
	NORMAL = normalize(NORMAL * 0.4 + vec3(0.0, 1.0, 0.0)); // lit like the ground it stands on, from either side
	float wave = sin(TIME * 1.5 + world.x * 0.6 + world.z * 0.45) + sin(TIME * 2.9 + world.x * 1.7) * 0.35;
	VERTEX.x += wave * strength * h * h;
	VERTEX.z += wave * strength * 0.5 * h * h;
}

void fragment() {
	ALBEDO = lit.rgb + NIGHT_SHEEN;
	AO = lit.a;
	ROUGHNESS = 1.0;
}
