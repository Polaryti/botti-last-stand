shader_type spatial;
render_mode ambient_light_disabled, diffuse_lambert, specular_disabled;
// What the player holds, and the hand that holds it (HeldLook). It takes the light of the place it is
// in: the sky and the moon as far as they reach there, and the lamps near by from their own side. Pale
// grey is taken for metal: it shows the sky, the moon and the lamps back, with a keen edge worn bright.
#include "res://assets/shaders/rim.gdshaderinc"
uniform vec3 held_sky = vec3(0.2, 0.25, 0.35); // the light of the open sky where the player stands
uniform vec4 held_moon = vec4(-0.354, 0.743, 0.567, 1.0); // towards the moon, and how much of it reaches there
uniform vec3 held_lamp = vec3(0.0); // the lamps' light there
uniform vec3 held_lamp_from = vec3(0.0, 1.0, 0.0); // and the way it mostly comes

uniform bool textured = false;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tone : source_color = vec4(1.0);
uniform bool coloured = true;
uniform float wet : hint_range(0.0, 1.0) = 0.0;

varying vec3 own_at;
varying float is_metal;

void vertex() {
	own_at = VERTEX;
}

void fragment() {
	vec3 c = tone.rgb;
	if (textured) {
		c *= texture(tex, UV).rgb;
	}
	if (coloured) {
		c *= COLOR.rgb;
	}
	float most = max(c.r, max(c.g, c.b));
	float least = min(c.r, min(c.g, c.b));
	is_metal = smoothstep(0.42, 0.22, (most - least) / max(most, 0.02)) * smoothstep(0.1, 0.24, most);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 to_eye = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	// Scratches along it, and edges worn where two faces meet.
	float scratch = sin(own_at.y * 37.0 + own_at.x * 21.0) * sin(own_at.y * 11.0 - own_at.x * 9.0 + 1.3);
	float edge = clamp(length(fwidth(NORMAL)) * 1.2, 0.0, 1.0);
	c = mix(c, c * (0.96 + 0.05 * scratch) + edge * vec3(0.3, 0.31, 0.33), is_metal);
	c = mix(c * (1.0 + edge * 0.35), c, is_metal);
	vec3 bounce = normalize(reflect(-to_eye, n) + vec3(0.0, 0.0001, 0.0));
	float sky_side = 0.62 + 0.38 * n.y;
	float lamp_side = 0.45 + 0.55 * max(dot(n, held_lamp_from), 0.0);
	vec3 lit = held_sky * sky_side + held_lamp * lamp_side + vec3(0.05, 0.043, 0.036);
	vec3 shine = mix(held_sky * 0.35, held_sky * 1.5, smoothstep(-0.25, 0.75, bounce.y));
	shine += held_lamp * (0.3 + 2.6 * pow(max(dot(bounce, held_lamp_from), 0.0), 9.0));
	shine += rim_light * held_moon.w * 1.7 * pow(max(dot(bounce, held_moon.xyz), 0.0), 26.0);
	float glance = pow(1.0 - clamp(dot(n, to_eye), 0.0, 1.0), 4.0);
	ALBEDO = c * mix(1.0, 0.55, is_metal);
	EMISSION = c * lit * mix(1.0, 0.55, is_metal) + shine * mix(vec3(0.03 + glance * 0.12 + wet * 0.12), c * 0.75 + glance * 0.35, is_metal);
	EMISSION += rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(held_moon.xyz, 0.0)).xyz) * 0.35 * held_moon.w * (0.3 + c);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? held_moon.w : 1.0) / PI);
}
