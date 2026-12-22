// What still or flowing water gives back at night: the sky it lies under, with its clouds, more of it the
// lower one looks across the water; and the moon, broken into glitter by the ripples. No reflection is
// drawn: it is the same sky worked out again (clouds.gdshaderinc), so it costs three readings of a
// small picture.
#include "res://assets/shaders/clouds.gdshaderinc"
#include "res://assets/shaders/rim.gdshaderinc"

const vec3 MOON_AT = vec3(-0.3546, 0.7431, 0.5675); // World.MOON_DIR

// `water` seen at a place on it from a direction (both of the world), its ripples carried by `run`.
vec3 water_light(vec3 water, vec2 at, vec3 to_eye, vec2 run, float rough, float dawn) {
	float far = 1.0 - smoothstep(18.0, 70.0, max(length(dFdx(at)), length(dFdy(at))) * 260.0);
	vec2 ripple = textureLod(clouds, at * 0.19 + run, 0.0).bg - textureLod(clouds, at * 0.31 - run * 0.7 + 0.37, 0.0).bg;
	vec3 up = normalize(vec3(ripple.x * rough * (0.25 + 0.75 * far), 1.0, ripple.y * rough * (0.25 + 0.75 * far)));
	float facing = clamp(dot(up, to_eye), 0.0, 1.0);
	float mirror = 0.03 + 0.75 * pow(1.0 - facing, 4.0);
	vec3 back = reflect(-to_eye, up);
	back.y = abs(back.y);
	vec3 above = mix(vec3(0.085, 0.135, 0.22), vec3(0.022, 0.042, 0.11), sqrt(back.y));
	if (fine_picture) {
		above += rim_light * vec3(0.16, 0.18, 0.22) * cloud_cover(cloud_place(back), back.y);
	}
	above = mix(above, mix(vec3(0.95, 0.66, 0.45), vec3(0.42, 0.5, 0.62), smoothstep(0.0, 0.5, back.y)), dawn);
	// The water keeps something of its own colour however low the eye.
	vec3 seen = mix(water, above + water * 0.35, mirror);
	// The moon's path: bright grains near its reflection, thinning out to either side.
	float path = max(dot(back, MOON_AT), 0.0);
	float grain = smoothstep(0.1, 0.34, ripple.x * ripple.y * 2.0 + abs(ripple.x));
	seen += rim_light * (pow(path, 60.0) * 1.5 + pow(path, 7.0) * grain * 0.34 * (0.4 + 0.6 * far)) * (1.0 - dawn * 0.6);
	return seen;
}
