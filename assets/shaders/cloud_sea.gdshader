shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The sea of cloud under Astravale: banks white and cream under the broken star, blue in their hollows, thin
// enough in places to see the real sea a long way under them.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float first_light = 0.0; // for the title: gold on the crests, mauve in the hollows
uniform vec3 star = vec3(0.0, 168.0, 0.0);
varying vec3 at;

void vertex() {
	vec2 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float bank = textureLod(clouds, p * 0.0011 + vec2(TIME * 0.0006, 0.0), 0.0).r;
	VERTEX.y += (bank - 0.5) * 17.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float wide = texture(clouds, p * 0.0011 + vec2(TIME * 0.0006, 0.0)).r;
	float bank = texture(clouds, p * 0.0042 + vec2(TIME * 0.0011, TIME * 0.0005)).r;
	float fine = texture(clouds, p * 0.017 - vec2(TIME * 0.0016, 0.0)).g;
	float high = wide * 0.55 + bank * 0.4 + fine * 0.16;
	vec2 lean = normalize(p + vec2(0.01)) * 9.0;
	float toward = texture(clouds, (p - lean) * 0.0042 + vec2(TIME * 0.0011, TIME * 0.0005)).r;
	float lit = clamp((bank - toward) * 3.2 + 0.45, 0.0, 1.0);
	float near = exp(-dot(p, p) * 0.000022);
	vec3 deep = vec3(0.3, 0.55, 0.76);
	vec3 hollow = vec3(0.66, 0.79, 0.91);
	vec3 crest = mix(vec3(0.86, 0.9, 0.95), vec3(1.0, 0.95, 0.84), near * 0.5 + lit * 0.5);
	deep = mix(deep, vec3(0.26, 0.25, 0.46), first_light);
	hollow = mix(hollow, vec3(0.6, 0.47, 0.62), first_light);
	crest = mix(crest, mix(vec3(0.93, 0.66, 0.58), vec3(1.0, 0.82, 0.58), lit), first_light);
	vec3 col = mix(deep, hollow, smoothstep(0.24, 0.42, high));
	col = mix(col, crest, smoothstep(0.36, 0.66, high) * (0.45 + 0.55 * lit));
	float far = smoothstep(260.0, 1150.0, length(p));
	ALBEDO = mix(col, mix(vec3(0.8, 0.88, 0.93), vec3(0.95, 0.68, 0.52), first_light), far * 0.94);
}
