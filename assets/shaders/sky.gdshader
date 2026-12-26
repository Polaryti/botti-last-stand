// Gradient sky that moves from deep night to a warm sunrise, with a moon and its halo, clouds that the
// moon and then the sun light from their side, and a sun disc and glow.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_front, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/clouds.gdshaderinc"

uniform vec3 moon_dir = vec3(-0.354, 0.743, 0.567); // where the moonlight comes from (World.MOON_DIR)
uniform vec3 moon_colour = vec3(0.8, 0.88, 1.0);
uniform bool streaks = true; // the high second layer of cloud (not on Low)

uniform float dawn = 0.0;
uniform vec3 sun_dir = vec3(0.0, -0.2, -1.0);
uniform float cloud = 0.0; // how overcast it is
uniform float flash = 0.0; // lightning
uniform vec3 tint = vec3(1.0); // the Mists are teal
uniform float dusk = 0.0; // Mesenlla: a luminous twilight, still glowing where the sun went down
uniform float highland_dusk = 0.0; // twilight carried down from Mesenlla
uniform float sea = 0.0; // the drowned kingdom of Vael: the Mists glowing green over the sea, and its veil in the sky
uniform float aurora = 0.0;
uniform float aurora_round = 0.0; // over Gelmar: all round the sky, and lower
uniform float first_light = 0.0; // the title over Astravale: the sun just up behind the land
uniform float astra = 0.0; // Astravale: high noon for ever, lit by the broken star
uniform vec3 star_dir = vec3(0.0, 1.0, 0.0); // where that star is from here
uniform vec3 sea_dir = vec3(0.0, 0.0, 1.0);

varying vec3 dir;

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = clamp(d.y, -0.05, 1.0);
	float moonward = max(dot(d, moon_dir), 0.0);
	vec3 night_top = vec3(0.016, 0.031, 0.088);
	vec3 night_low = vec3(0.082, 0.13, 0.215);
	vec3 night = mix(night_low, night_top, pow(max(h, 0.0), 0.55)) * tint;
	vec3 flat_d = normalize(vec3(d.x, 0.0, d.z) + vec3(0.0001));
	float mountainward = highland_dusk * smoothstep(-0.32, 0.82, dot(flat_d, -sea_dir));
	if (dusk > 0.0 || mountainward > 0.0) {
		// Indigo overhead, violet in the middle, rose and amber along the horizon, brightest in the west.
		vec3 west = normalize(vec3(-0.9, 0.0, 0.35));
		float glow_side = 0.55 + 0.45 * max(dot(flat_d, west), 0.0);
		glow_side = mix(glow_side, 0.86, mountainward);
		vec3 top = vec3(0.05, 0.05, 0.16);
		vec3 mid = vec3(0.24, 0.15, 0.34);
		vec3 low = mix(vec3(0.42, 0.24, 0.38), vec3(0.98, 0.58, 0.36), glow_side);
		float higher_dusk = h * (1.0 - mountainward * 0.27);
		vec3 twilight = mix(low, mid, smoothstep(0.0, 0.22, higher_dusk));
		twilight = mix(twilight, top, smoothstep(0.18, 0.75, higher_dusk));
		night = mix(night, twilight, max(dusk, mountainward));
	}
	if (sea > 0.0) {
		// Over the sea, the Mists glow: a cold green light low along the horizon, strongest out to sea,
		// and above it a veil hanging in the sky, slow folds of it drifting along.
		float seaward = (0.35 + 0.65 * max(dot(flat_d, sea_dir), 0.0)) * (1.0 - mountainward * 0.85);
		float band = exp(-h * 9.0) * seaward;
		night += vec3(0.06, 0.24, 0.22) * band * sea;
		float az = atan(d.x, d.z);
		float folds = 0.5 + 0.5 * sin(az * 7.0 + TIME * 0.05 + sin(az * 3.0 - TIME * 0.03) * 2.0);
		folds *= 0.6 + 0.4 * sin(az * 17.0 - TIME * 0.08);
		float veil = smoothstep(0.08, 0.2, h) * (1.0 - smoothstep(0.32, 0.62, h)) * seaward;
		night += mix(vec3(0.05, 0.3, 0.22), vec3(0.12, 0.2, 0.36), smoothstep(0.15, 0.5, h)) * veil * folds * 0.55 * sea;
	}
	if (aurora > 0.0) {
		float az = atan(d.x, d.z);
		float drift = TIME * 0.06;
		float facing = max(smoothstep(-0.45, 0.7, d.z), aurora_round * (0.62 + 0.38 * sin(az * 2.0 + 0.8)));
		float arc = 0.24 - 0.09 * aurora_round + 0.10 * sin(az * 2.0 + drift) + 0.035 * sin(az * 6.0 - drift);
		float height = h - arc;
		float curtains = 0.54 + 0.28 * sin(az * 26.0 + sin(az * 8.0 + drift) * 2.7) + 0.18 * sin(az * 43.0 - drift);
		float ribbon = smoothstep(-0.018, 0.006, height) * (1.0 - smoothstep(0.018, 0.2, height));
		float echo_height = h - (0.37 + 0.064 * sin(az * 3.0 - drift + 1.2));
		float echo = smoothstep(-0.02, 0.018, echo_height) * (1.0 - smoothstep(0.03, 0.18, echo_height));
		vec3 light = mix(vec3(0.09, 0.64, 0.52), vec3(0.28, 0.18, 0.48), smoothstep(0.0, 0.19, height));
		night += facing * aurora * (light * ribbon * curtains * 0.76 + vec3(0.17, 0.25, 0.52) * echo * (1.0 - curtains) * 0.36);
	}
	if (astra > 0.0) {
		// The sky of great heights: deep blue overhead, paling to a warm haze where the cloud meets it all round;
		// from the star, long broken shafts of its light; and high combed cloud.
		float starward = max(dot(d, star_dir), 0.0);
		vec3 top = vec3(0.035, 0.2, 0.52);
		vec3 mid = vec3(0.2, 0.5, 0.8);
		vec3 low = mix(vec3(0.8, 0.88, 0.93), vec3(0.95, 0.92, 0.82), smoothstep(-0.12, 0.04, h) * (1.0 - smoothstep(0.04, 0.16, h)) * 0.8);
		if (first_light > 0.0) {
			float sunward = max(dot(d, normalize(vec3(-0.55, 0.1, -0.83))), 0.0);
			top = vec3(0.05, 0.11, 0.33);
			mid = mix(vec3(0.3, 0.3, 0.55), vec3(0.78, 0.44, 0.42), pow(sunward, 2.0));
			low = mix(vec3(0.86, 0.6, 0.55), vec3(1.0, 0.72, 0.38), pow(sunward, 2.0));
		}
		vec3 heavens = mix(low, mid, smoothstep(-0.05, 0.26, h));
		heavens = mix(heavens, top, smoothstep(0.2, 0.8, h));
		vec2 comb = d.xz / (d.y + 0.22);
		float cirrus = smoothstep(0.5, 0.86, textureLod(clouds, comb * vec2(0.09, 0.26) + vec2(TIME * 0.0004, 0.0), 0.0).r) * smoothstep(0.03, 0.24, h);
		heavens = mix(heavens, mix(vec3(0.97, 0.96, 0.93), vec3(1.0, 0.7, 0.52), first_light), cirrus * 0.62);
		if (first_light > 0.0) {
			float s = max(dot(d, normalize(vec3(-0.55, 0.1, -0.83))), 0.0);
			heavens += vec3(1.0, 0.62, 0.28) * (pow(s, 8.0) * 0.34 + pow(s, 60.0) * 0.5);
			heavens = mix(heavens, vec3(2.6, 2.3, 1.7), smoothstep(0.9978, 0.9988, s));
		}
		vec3 east = normalize(cross(star_dir, vec3(0.0, 0.0, 1.0)));
		vec3 north = cross(east, star_dir);
		float turn = atan(dot(d, east), dot(d, north));
		float shafts = pow(0.5 + 0.5 * sin(turn * 11.0 + sin(turn * 4.0) * 1.7 + TIME * 0.02), 5.0) * 0.6
			+ pow(0.5 + 0.5 * sin(turn * 23.0 - TIME * 0.03), 9.0) * 0.4;
		heavens += vec3(0.8, 0.66, 0.42) * (pow(starward, 3.0) * 0.12 + pow(starward, 14.0) * 0.34);
		heavens += vec3(0.8, 0.7, 0.5) * shafts * smoothstep(0.35, 0.95, starward) * 0.24;
		night = mix(night, heavens, astra);
	}
	// The moon: a disc with its seas on it, a tight halo and a wide one.
	float moon_shown = (1.0 - smoothstep(0.1, 0.55, dawn)) * (1.0 - astra);
	vec3 halo = moon_colour * (pow(moonward, 9.0) * 0.075 + pow(moonward, 160.0) * 0.3);
	float disc = smoothstep(0.99872, 0.9989, moonward);
	vec3 across = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
	vec2 face = vec2(dot(d, across), dot(d, cross(across, moon_dir)));
	float seas = disc > 0.0 ? smoothstep(0.52, 0.74, textureLod(clouds, face * 2.6 + 0.13, 0.0).b) : 0.0;
	night += halo * moon_shown;
	night = mix(night, moon_colour * mix(1.12, 0.74, seas), disc * moon_shown);
	vec3 day_top = vec3(0.28, 0.44, 0.68);
	vec3 day_mid = vec3(0.74, 0.62, 0.62);
	vec3 day_low = vec3(1.0, 0.62, 0.34);
	vec3 morning = mix(day_low, day_mid, smoothstep(0.0, 0.16, h));
	morning = mix(morning, day_top, smoothstep(0.1, 0.62, h));
	vec3 c = mix(night, morning, smoothstep(0.0, 0.9, dawn));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	float presence = smoothstep(0.15, 0.7, dawn);
	c += vec3(1.0, 0.56, 0.24) * pow(s, 9.0) * 0.5 * presence;
	c += vec3(1.0, 0.8, 0.52) * pow(s, 90.0) * 0.8 * presence;
	// (Never less than the glow about it, which is brighter than white: it would be a dark ball. Behind rain it is not seen.)
	c = mix(c, max(c, vec3(1.0, 0.95, 0.78)) + vec3(0.5, 0.42, 0.26), smoothstep(0.9988, 0.9994, s) * presence * (1.0 - 0.8 * cloud));
	// Clouds. Each point of a bank is lit by how much less cloud there is towards the light.
	vec2 p = cloud_place(d);
	vec3 light_dir = mix(moon_dir, sun_dir, step(0.35, dawn));
	float toward = dot(d, light_dir) * 0.5 + 0.5;
	float bank = cloud_cover(p, d.y);
	if (bank > 0.0) {
		vec2 step_to = normalize(light_dir.xz * (d.y + 0.16) - d.xz * light_dir.y + 0.0001) * 0.028;
		float lit = clamp((cloud_bank(p) - cloud_bank(p + step_to)) * 3.4 + 0.34, 0.0, 1.0);
		vec3 shadow_side = c * 0.72 + mix(vec3(0.012, 0.017, 0.03), vec3(0.06, 0.05, 0.07), dawn);
		vec3 light_side = c * 0.9 + mix(moon_colour * vec3(0.12, 0.13, 0.17) * (0.5 + 1.5 * pow(toward, 5.0)), vec3(0.62, 0.36, 0.24) * (0.4 + 0.8 * toward), smoothstep(0.2, 0.75, dawn));
		c = mix(c, mix(shadow_side, light_side, lit), bank * 0.93);
	}
	if (streaks) {
		float high = smoothstep(0.56, 0.98, textureLod(clouds, p * 0.55 + vec2(0.4, TIME * 0.0003), 0.0).g) * smoothstep(0.05, 0.3, d.y) * (1.0 - bank);
		c += mix(moon_colour * 0.05 * (0.4 + 1.6 * pow(toward, 4.0)), vec3(0.3, 0.17, 0.12) * toward, smoothstep(0.2, 0.75, dawn)) * high;
	}
	// A wet night: one low ceiling of cloud, its folds still to be seen, taking some of the sky's own colour.
	vec3 overcast = mix(vec3(0.1, 0.125, 0.18), vec3(0.3, 0.32, 0.36), smoothstep(0.1, 0.9, dawn));
	overcast = mix(overcast, c * 0.8, 0.35) * (0.72 + 0.6 * textureLod(clouds, p * 0.8 + 0.2, 0.0).r) * mix(1.25, 0.8, smoothstep(0.0, 0.5, h));
	c = mix(c, overcast, cloud * 0.85);
	c += vec3(0.55, 0.62, 0.8) * flash * (0.35 + 0.65 * (1.0 - h));
	ALBEDO = c;
}
