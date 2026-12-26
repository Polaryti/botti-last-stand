shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The land: grass, bare soil and rock, each with its own grain (ground_detail.png, from
// tools/make_ground_detail.py), worn into one another, with the roads painted on it. "roads" holds how
// far each spot is from the nearest road's edge, so a road follows the ground exactly and has a clean
// edge at any distance. The moon's shadows and the dark under trees and walls are baked (LightBake).
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/water_light.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"
global uniform highp float wetness; // how wet the rain has made everything: 0 dry, 1 soaked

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
uniform float smooth_land = 0.0; // snow and sand: their grain fine and even, with no soil showing through
uniform float cliffs = 0.0; // on the islands, the steep faces are rock
uniform vec3 rock_tint = vec3(1.0); // that rock's colour, for each land (Selvaria's dark and mossy)
uniform float highland = 0.0;
uniform float paved = 0.0; // a city's ground (Tornada): flags of stone, their joints and their wear
uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable; // (Grain's own pictures, for those)
uniform float shore = -1000.0; // below this height the land is the seabed: sand, then wet sand, mud and weed

varying vec3 world_at;
varying float flat_ground;
varying float patches;
varying float moonlit;
varying float mist;
varying float day;
varying float blotch; // wide soft blotches, read at the corners of the land (2 m apart): fine enough for them

void vertex() {
	world_at = VERTEX;
	flat_ground = NORMAL.y;
	patches = ground_patches(VERTEX.xz);
	mist = mist_at(VERTEX, CAMERA_POSITION_WORLD);
	day = day_at(VERTEX);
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
	vec3 land = grass * mix(0.52 + near.r * 0.96, 0.84 + near.g * 0.24 + near.b * 0.08, smooth_land);
	if (paved > 0.0) {
		float flags = texture(grain, vec3(at * 0.36, 2.0)).r - 0.5;
		land *= 1.0 + (flags * 1.5 + (texture(grain, vec3(at * 0.05 + 0.3, 0.0)).r - 0.5) * 0.7) * paved;
	}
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
	// Rain: soaked ground is darker, and it stands in puddles where the land is level and worn, but not
	// under a roof. The puddles have the sky and the lamps in them, and rings where the drops fall.
	float wet = wetness * smoothstep(0.3, 0.7, open.y);
	float pool = 0.0;
	if (wet > 0.0) {
		land *= 1.0 - 0.28 * wet;
		float low = blotch * 0.5 + textureLod(detail, at * 0.045 + 0.21, 0.0).b * 0.5 + (0.5 - near.g) * 0.16 + (edge < 0.0 ? 0.07 : 0.0);
		pool = smoothstep(0.585, 0.625, low) * smoothstep(0.985, 0.996, flat_ground) * smoothstep(0.35, 0.9, wet);
	}
	ALBEDO = land + NIGHT_SHEEN;
	float warmth = 0.0;
	for (int i = 0; i < hearth_count; i++) {
		vec3 delta = world_at - hearths[i].xyz;
		float falloff = max(0.0, 1.0 - dot(delta, delta) * hearths[i].w);
		warmth += falloff * falloff;
	}
	EMISSION = land * vec3(0.9, 0.45, 0.12) * min(warmth, 1.5);
	if (lamp_level > 0.0 && baked_half > 1.0) {
		vec3 kept = texture(baked_lamps_ground, at / (2.0 * baked_half) + 0.5).rgb;
		EMISSION += land * kept * kept * (4.0 * LAMP_GAIN * lamp_level * LAMP_WAVER * lamps_by(day));
	}
	if (wet > 0.0) {
		vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
		vec3 kept = lamp_level > 0.0 ? texture(baked_lamps_ground, at / (2.0 * baked_half) + 0.5).rgb : vec3(0.0);
		vec3 lamps = kept * kept * (4.0 * LAMP_GAIN * lamp_level * LAMP_WAVER);
		float glance = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 3.0);
		EMISSION += (wet * (1.0 - pool)) * (0.25 + 0.75 * near.g) * glance * (vec3(0.035, 0.05, 0.08) + lamps * 0.3);
		if (pool > 0.0) {
			vec2 run = vec2(0.0);
			if (fine_picture) {
				// A ring in every square metre, each in its own time.
				vec2 square = at * 1.6;
				vec2 own = fract(sin(vec2(dot(floor(square), vec2(127.1, 311.7)), dot(floor(square), vec2(269.5, 183.3)))) * 43758.5);
				vec2 out_of = fract(square) - 0.3 - own * 0.4;
				float age = fract(TIME * 1.3 + own.x * 7.0);
				float away = length(out_of);
				run = out_of / max(away, 0.01) * sin((away - age * 0.45) * 60.0) * smoothstep(0.07, 0.0, abs(away - age * 0.45)) * (1.0 - age) * 0.05;
			}
			vec3 sky_in_it = water_light(land * 0.5, at, to_eye, run + TIME * 0.002, 0.05, 0.0);
			ALBEDO = mix(ALBEDO, land * 0.35, pool);
			EMISSION = mix(EMISSION, sky_in_it + lamps * (0.05 + 0.35 * glance), pool);
		}
	}
	ALBEDO *= by_day(day) * (1.0 - mist);
	EMISSION = mix(EMISSION, mist_tone(day), mist);
	moonlit = 1.0 - (1.0 - open.x) * baked_moon;
	AO = 1.0 - (1.0 - open.y) * baked_dark;
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? moonlit : 1.0) / PI);
}
