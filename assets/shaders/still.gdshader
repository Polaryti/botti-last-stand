shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Everything built that stands still: walls, roofs, rocks, trunks, props (StaticBatch). Matt, with the
// moon's shadows and the dark of corners and eaves from the map's baked light.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"
global uniform highp float wetness; // how wet the rain has made everything: 0 dry, 1 soaked
global uniform bool fine_picture; // on Low the light is read at the corners

varying vec3 baked_at;
varying vec2 at_corner;
varying vec3 lamp_corner;
varying vec3 further_out;
varying float moonlit;
varying float mist;
varying float upward;
varying float faces_up;

void vertex() {
	vec3 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	faces_up = out_of.y;
	upward = 0.88 + 0.12 * out_of.y; // the sky lights a roof more than a wall, and a wall more than an eave
	// Read a little off the face, in the air in front of it.
	baked_at = baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + out_of * 0.6);
	mist = mist_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
	further_out = baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + out_of * 1.5);
	lamp_corner = fine_picture ? vec3(0.0) : lamp_light(baked_at) * 0.8;
	at_corner = fine_picture ? vec2(1.0) : baked_light(baked_at, faces_up);
}

void fragment() {
	vec2 light = fine_picture ? baked_light(baked_at, faces_up) : at_corner;
	moonlit = light.x;
	ALBEDO = COLOR.rgb + NIGHT_SHEEN;
	vec3 lamps = lamp_corner;
	if (fine_picture && lamp_level > 0.0) {
		// Brighter further out: the lamp is in front of this face; darker: behind it.
		lamps = lamp_light(baked_at);
		float here = dot(lamps, vec3(0.34));
		if (here > 0.004) {
			lamps *= clamp(0.72 + (dot(lamp_light(further_out), vec3(0.34)) / here - 1.0) * 0.9, 0.18, 1.35);
		}
	}
	EMISSION = ALBEDO * lamps * LAMP_WAVER;
	// Moonlight along the edges of crowns and roofs, as on the forest's leaves.
	EMISSION += rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (0.05 + COLOR.rgb * 0.5) * light.x;
	// Rain darkens what it can reach, and leaves a shine on it.
	float wet = wetness * smoothstep(0.35, 0.75, light.y) * (0.35 + 0.65 * max(faces_up, 0.0));
	ALBEDO *= 1.0 - 0.25 * wet;
	float glance = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION += wet * glance * glance * (vec3(0.03, 0.042, 0.065) + lamps * 0.12);
	ALBEDO *= 1.0 - mist;
	EMISSION = mix(EMISSION, mist_colour.rgb, mist);
	AO = light.y * upward;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? moonlit : 1.0) / PI);
}
