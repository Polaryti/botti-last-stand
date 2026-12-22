shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The land: grass, bare soil and rock, each with its own grain (ground_detail.png, from
// tools/make_ground_detail.py), worn into one another, with the roads painted on it. "roads" holds how
// far each spot is from the nearest road's edge, so a road follows the ground exactly and has a clean
// edge at any distance. The moon's shadows and the dark under trees and walls are baked (LightBake).
#include "res://assets/shaders/light_bake.gdshaderinc"

// xyz: fire centre; w: inverse squared radius, prepared once by MapBuilder.
uniform vec4 hearths[8];
uniform int hearth_count = 0;
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;
uniform sampler2D roads : hint_default_white, filter_linear, repeat_disable;
uniform vec3 dirt;
uniform float map_half = 110.0;
uniform float mask_reach = 3.0;
uniform vec3 tint = vec3(1.0); // the grass of other lands
uniform float bare = 0.35; // how much bare soil shows through the grass: 0 a lawn, 1 a dry hillside
uniform float cliffs = 0.0; // on the islands, the steep faces are rock
uniform vec3 rock_tint = vec3(1.0); // that rock's colour, for each land (Selvaria's dark and mossy)
uniform float highland = 0.0;
uniform float shore = -1000.0; // below this height the land is the seabed: sand, then wet sand, mud and weed

varying vec3 world_at;
varying float flat_ground;
varying float patches;
varying float moonlit;
varying float blotch; // wide soft blotches, read at the corners of the land (2 m apart): fine enough for them

void vertex() {
	world_at = VERTEX;
	flat_ground = NORMAL.y;
	patches = ground_patches(VERTEX.xz);
	blotch = textureLod(detail, VERTEX.xz * 0.0137, 0.0).b;
}

void fragment() {
	vec2 at = world_at.xz;
	vec4 near = texture(detail, at * 0.29);
	vec2 open = vec2(1.0);
	if (baked_half > 1.0) {
		vec2 there = at / (2.0 * baked_half) + 0.5;
		vec2 rim = abs(there - 0.5);
		open = mix(texture(baked_ground, there).rg, vec2(1.0), smoothstep(0.49, 0.5, max(rim.x, rim.y)));
	}
	vec3 grass = COLOR.rgb * tint * patches;
	vec3 land = grass * (0.52 + near.r * 0.96);
	vec3 earth = dirt * (0.55 + near.g * 1.2);
	// Bare soil: in worn blotches, on slopes, and where trees and walls keep the sky off.
	float worn = blotch * 0.75 + near.g * 0.25 + (1.0 - open.y) * 0.34 + (1.0 - flat_ground) * 0.9 + bare - 1.0;
	land = mix(land, mix(earth, grass * (0.4 + near.g * 0.6), 0.35), smoothstep(0.02, 0.2, worn - (near.r - 0.5) * 0.35));
	float edge = (texture(roads, at / (2.0 * map_half) + 0.5).r * 2.0 - 1.0) * mask_reach;
	if (edge < 2.1) {
		// A worn road edge can extend at most 2.1 m into the grass.
		float ragged = edge + (near.g - 0.5) * 1.6 + (blotch - 0.5) * 2.0 + (near.r - 0.5) * 0.7;
		vec3 surface = earth * mix(1.1, 0.94, smoothstep(-2.0, 0.0, edge));
		land = mix(land, surface, 1.0 - smoothstep(-0.25, 0.25, ragged));
	}
	if (cliffs > 0.5 && flat_ground < 0.8) {
		// Ledges run along the face, broken by the wide blotches so no line goes all the way round a hill.
		vec2 face = vec2(at.x * 0.8 + at.y * 0.62, -world_at.y + (blotch - 0.5) * 5.0);
		float ledge = texture(detail, face * vec2(0.05, 0.075)).a;
		vec3 rock = mix(vec3(0.24, 0.265, 0.31), vec3(0.5, 0.515, 0.54), clamp(ledge * 0.85 + blotch * 0.35 - 0.1, 0.0, 1.0));
		float inland = highland * smoothstep(68.0, 106.0, -world_at.z);
		rock = mix(rock, rock * vec3(1.15, 0.90, 1.05), inland);
		rock *= rock_tint;
		// Grass holds on wherever a ledge gives it room.
		land = mix(rock, land, smoothstep(0.42, 0.68, flat_ground + (ledge - 0.5) * 0.3 + (near.r - 0.5) * 0.14));
	}
	if (world_at.y < shore + 0.6) {
		float lump = blotch;
		float drift = texture(detail, at * 0.007 + 0.37).b;
		float y = world_at.y + (lump - 0.5) * 0.5;
		float shade = (0.82 + drift * 0.3) * (0.9 + near.g * 0.2);
		vec3 bed = mix(vec3(0.5, 0.46, 0.37), vec3(0.31, 0.3, 0.26), 1.0 - smoothstep(shore - 0.7, shore - 0.2, y));
		bed = mix(bed, vec3(0.2, 0.2, 0.18), 1.0 - smoothstep(shore - 1.6, shore - 0.9, y));
		float weed = smoothstep(0.6, 0.72, texture(detail, at * 0.021 + 7.0).b) * (1.0 - smoothstep(shore - 1.2, shore - 0.6, y));
		bed = mix(bed * shade, vec3(0.11, 0.17, 0.1) * shade, weed * 0.8);
		land = mix(bed, land, smoothstep(shore - 0.1, shore + 0.5, y));
	}
	ALBEDO = land + NIGHT_SHEEN;
	float warmth = 0.0;
	for (int i = 0; i < hearth_count; i++) {
		vec3 delta = world_at - hearths[i].xyz;
		float falloff = max(0.0, 1.0 - dot(delta, delta) * hearths[i].w);
		warmth += falloff * falloff;
	}
	EMISSION = land * vec3(0.9, 0.45, 0.12) * min(warmth, 1.5);
	moonlit = 1.0 - (1.0 - open.x) * baked_moon;
	AO = 1.0 - (1.0 - open.y) * baked_dark;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? moonlit : 1.0) / PI);
}
