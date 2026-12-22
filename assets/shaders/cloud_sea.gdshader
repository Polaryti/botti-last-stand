shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// The sea of cloud under Astravale: banks lit gold from the broken star above, violet in their hollows,
// thin enough in places to see the dark a long way under them.
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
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
	vec3 deep = vec3(0.13, 0.08, 0.27);
	vec3 hollow = vec3(0.4, 0.27, 0.56);
	vec3 crest = mix(vec3(0.78, 0.55, 0.72), vec3(1.0, 0.78, 0.55), near * 0.7 + lit * 0.3);
	vec3 col = mix(deep, hollow, smoothstep(0.28, 0.5, high));
	col = mix(col, crest, smoothstep(0.42, 0.78, high) * (0.35 + 0.65 * lit));
	float far = smoothstep(260.0, 700.0, length(p));
	ALBEDO = mix(col, vec3(0.86, 0.55, 0.55), far * 0.85);
}
