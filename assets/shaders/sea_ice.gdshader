shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Gelmar's frozen sea (GelmarIce, MapGelmar): ice one looks into, with the armies that tried to take it dark
// under it (under_ice.png, tools/make_ice.py), white cracks, and snow drifted over it. A field of it breaks
// into floes that tip, sink and come back: UV is the floe's middle, UV2.x when it goes (0 to 1), UV2.y a number
// of its own. COLOR.r is how much snow lies there; COLOR.a: 1 ice, 0 the black water under it.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/water_light.gdshaderinc"

uniform sampler2D under : filter_linear_mipmap, repeat_enable;
uniform float broken = 0.0; // 0 whole, 1 open water
uniform float cracking = 0.0; // how near it is to going
uniform vec3 deep : source_color = vec3(0.17, 0.4, 0.53);
uniform vec3 pale : source_color = vec3(0.55, 0.78, 0.88);
uniform vec3 snow : source_color = vec3(0.74, 0.79, 0.88);

varying vec3 at;
varying float gone;
varying float edge;

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gone = 0.0;
	edge = COLOR.g;
	if (COLOR.a > 0.5 && broken > 0.0) {
		gone = smoothstep(UV2.x * 0.55, UV2.x * 0.55 + 0.45, broken);
		vec2 off = p.xz - UV;
		float turn = (UV2.y - 0.5) * 2.0;
		vec2 lean = vec2(cos(UV2.y * 39.0), sin(UV2.y * 39.0));
		float tip = sin(gone * 3.14159) * 0.85 + gone * 0.25;
		float ca = cos(turn * gone * 1.3);
		float sa = sin(turn * gone * 1.3);
		off = mat2(vec2(ca, sa), vec2(-sa, ca)) * off * (1.0 - 0.42 * gone);
		p.xz = UV + off + lean * gone * 0.7;
		p.y += dot(off, lean) * tip * 0.55 - gone * gone * (0.55 + 1.9 * step(0.34, fract(UV2.y * 7.7)));
		p.y += sin(TIME * (0.9 + UV2.y) + UV2.y * 40.0) * 0.07 * gone;
		VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
	}
	at = p;
}

void fragment() {
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - at);
	vec2 open = vec2(1.0);
	if (baked_half > 1.0) {
		vec2 there = at.xz / (2.0 * baked_half) + 0.5;
		vec2 rim = abs(there - 0.5);
		open = mix(texture(baked_ground, there).rg, vec2(1.0), smoothstep(0.47, 0.5, max(rim.x, rim.y)));
	}
	float moon = 1.0 - (1.0 - open.x) * baked_moon * 0.8;
	vec3 lamps = vec3(0.0);
	if (lamp_level > 0.0 && baked_half > 1.0) {
		vec3 kept = texture(baked_lamps_ground, clamp(at.xz / (2.0 * baked_half) + 0.5, 0.0, 1.0)).rgb;
		lamps = kept * kept * (4.0 * LAMP_GAIN * lamp_level * LAMP_WAVER);
	}
	if (COLOR.a < 0.5) {
		vec3 sea = water_light(vec3(0.008, 0.022, 0.035), at.xz, to_eye, vec2(TIME * 0.012, TIME * 0.009), 0.55, 0.0);
		ALBEDO = vec3(0.0);
		EMISSION = sea * (0.6 + 0.4 * moon) + lamps * 0.05;
	} else {
		vec3 here = texture(under, at.xz / 24.0).rgb;
		// What is under the ice lies a metre and a half down, and slides as one walks over it.
		vec2 sunk = at.xz - to_eye.xz / max(to_eye.y, 0.22) * 1.1;
		float body = texture(under, sunk / 24.0).r;
		float wide = textureLod(under, at.xz / 151.0, 2.0).b;
		float drift = smoothstep(0.5, 0.66, here.b * 0.62 + wide * 0.5 + COLOR.r * 0.75 - 0.2);
		float clear = clamp(here.b * 0.5 + wide * 0.6, 0.0, 1.0);
		vec3 ice = mix(deep, pale, clear * 0.7 + 0.24);
		ice = mix(ice, deep * 0.3, body * (0.88 - 0.4 * clear));
		ice += vec3(0.24, 0.33, 0.37) * here.g * 0.8;
		vec3 land = mix(ice, snow * (0.86 + here.b * 0.2), drift);
		land = mix(land, pale * 1.5, edge * (0.25 + 0.75 * step(0.001, broken)));
		ALBEDO = land * (0.45 + 0.55 * moon);
		// The sky in it, more the lower one looks, and the moon's path; none where snow lies.
		float bare_ice = 1.0 - drift;
		float glance = pow(1.0 - clamp(to_eye.y, 0.0, 1.0), 4.0);
		vec3 back = reflect(-to_eye, normalize(vec3((here.b - 0.5) * 0.12, 1.0, (wide - 0.5) * 0.1)));
		float path = max(dot(back, MOON_AT), 0.0);
		EMISSION = land * lamps + bare_ice * (rim_light * vec3(0.2, 0.25, 0.32) * glance * 0.7 + rim_light * (pow(path, 90.0) * 1.1 + pow(path, 9.0) * 0.13) * moon);
		// About to go: light runs along the breaks, faster and faster.
		float beat = 0.55 + 0.45 * sin(TIME * (5.0 + 12.0 * cracking) + UV2.y * 6.0);
		EMISSION += vec3(0.62, 0.92, 1.0) * edge * step(0.001, cracking) * (0.35 + cracking * 0.9) * beat;
		EMISSION += vec3(0.5, 0.8, 0.95) * here.g * cracking * 0.7;
	}
	ROUGHNESS = 1.0;
}
