shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// The sea off Tornada by night: near black, the sky in it at a glance, and a road of fire over it to the hole in the sky.
uniform vec3 fire = vec3(0.0); // where the hole hangs
uniform float open = 1.0;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
varying highp vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 to_eye = CAMERA_POSITION_WORLD - at;
	float far = length(to_eye);
	to_eye /= far;
	float swell = texture(clouds, at.xz * 0.004 + vec2(TIME * 0.003, 0.0)).r * 2.0 - 1.0;
	float one = texture(clouds, at.xz * vec2(0.031, 0.047) + vec2(TIME * 0.011, TIME * 0.006)).b;
	float two = texture(clouds, at.xz * vec2(0.043, 0.029) - vec2(TIME * 0.008, TIME * 0.012) + 0.4).b;
	float chop = clamp((one + two - 1.0) * 2.3, -1.0, 1.0);
	float calm = smoothstep(260.0, 60.0, far);
	vec3 n = normalize(vec3(swell * 0.05 + chop * 0.07 * calm, 1.0, chop * 0.05 * calm - swell * 0.045));
	float glance = pow(1.0 - clamp(dot(to_eye, n), 0.0, 1.0), 4.0);
	vec3 seen = mix(vec3(0.028, 0.062, 0.11), vec3(0.07, 0.1, 0.27), clamp(glance * 1.2 + 0.05 + 0.16 * chop * calm + 0.06 * swell * calm, 0.0, 1.0));
	seen += vec3(0.16, 0.2, 0.26) * smoothstep(0.72, 1.0, chop * 0.75 + 0.3 * swell) * calm * 0.3; // the moon on a crest
	vec3 r = reflect(-to_eye, n);
	vec3 to_fire = normalize(fire - at);
	// Drawn out towards whoever looks, as every light is on water.
	float aside = length(normalize(r.xz) - normalize(to_fire.xz));
	float road = exp(-aside * aside * 9.0) * smoothstep(0.98, 0.5, r.y);
	seen += vec3(0.95, 0.3, 0.05) * road * (0.3 + 0.85 * smoothstep(-0.1, 0.9, chop * 0.6 + swell * 0.4)) * open;
	ALBEDO = seen;
}
