shader_type spatial;
render_mode unshaded, shadows_disabled;
// The Mirror Lake: still water with the wrong sky in it. The day overhead is in it at a glance; look down into
// it and there is a deep night full of stars, and a whole star where the one overhead is broken. Read by the way the eye's line turns
// off the water, so it moves as a mirror does.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform vec3 centre;
uniform float reach = 19.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5);
}

void fragment() {
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec2 rip = (texture(clouds, at.xz * 0.05 + TIME * 0.006).rg - 0.5) * 0.035;
	vec3 up = normalize(vec3(look.x + rip.x, abs(look.y) + 0.0001, look.z + rip.y));
	vec2 dome = up.xz / (up.y + 0.55);
	float cloud = texture(clouds, dome * 0.32 + vec2(TIME * 0.0012, 0.3)).r;
	vec3 sky = mix(vec3(0.05, 0.12, 0.3), vec3(0.01, 0.02, 0.09), clamp(up.y * 1.4, 0.0, 1.0));
	sky += vec3(0.1, 0.32, 0.42) * smoothstep(0.45, 0.85, cloud) * 0.7;
	vec2 cell = floor(dome * 46.0);
	vec2 in_cell = fract(dome * 46.0) - 0.5;
	float s = hash(cell);
	float twinkle = 0.65 + 0.35 * sin(TIME * (1.0 + s * 2.0) + s * 40.0);
	sky += vec3(0.85, 0.95, 1.0) * step(0.9, s) * smoothstep(0.28, 0.02, length(in_cell)) * twinkle;
	// The star, whole.
	vec3 star_way = normalize(vec3(0.0, 168.0, 0.0) - at);
	float nearly = max(dot(up, star_way), 0.0);
	sky += vec3(0.7, 0.95, 1.0) * (pow(nearly, 60.0) * 0.5 + smoothstep(0.9965, 0.9985, nearly) * 1.3);
	float glance = pow(1.0 - abs(look.y), 3.0);
	float r = length(at.xz - centre.xz);
	float ring = pow(0.5 + 0.5 * sin(r * 1.7 - TIME * 0.7), 24.0) * 0.12;
	float shore = smoothstep(reach - 2.4, reach + 0.4, r);
	vec3 day = mix(vec3(0.72, 0.86, 0.95), vec3(0.16, 0.5, 0.82), clamp(up.y * 1.7, 0.0, 1.0));
	day = mix(day, vec3(0.97, 0.97, 0.95), smoothstep(0.45, 0.72, cloud) * 0.8);
	vec3 col = mix(sky, day, smoothstep(0.86, 0.38, abs(look.y))) + vec3(0.4, 0.8, 1.0) * ring;
	col = mix(col, vec3(0.86, 0.93, 0.97), glance * 0.3);
	ALBEDO = mix(col, vec3(0.62, 0.82, 0.92), shore * 0.35);
}
