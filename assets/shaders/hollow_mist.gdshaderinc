// Low mist lying in the hollows of the land and drifting in thin banks over the fields. No sheets of it
// are drawn: what stands in it is coloured by it, worked out at the corners, so it costs next to nothing.
global uniform highp vec4 mist_colour; // and how thick it lies tonight (a); 0 is none
global uniform highp sampler2D mist_floor; // the height the land has round about each place, every 2 m
// (light_bake.gdshaderinc is included first: baked_half, eyelid)

// (On Endins it is the air itself, thin and everywhere, with the day of the place it lies in: mist_tone.)
vec3 mist_tone(float day) {
	return mix(SHUT_AIR, mist_colour.rgb, day);
}

float mist_at(vec3 at, vec3 eye) {
	if (eyelid.w > 0.5) {
		return 1.0 - exp(-max(length(at - eye) - 14.0, 0.0) * mist_colour.a);
	}
	if (mist_colour.a <= 0.0 || baked_half < 1.0) {
		return 0.0;
	}
	float round_about = textureLod(mist_floor, at.xz / (2.0 * baked_half) + 0.5, 0.0).r;
	vec2 p = at.xz * 0.055 + vec2(TIME * 0.021, TIME * 0.013);
	float bank = sin(p.x + sin(p.y * 1.3) * 1.4) * sin(p.y * 1.1 - sin(p.x * 0.7) * 1.7) + 0.4 * sin(p.x * 2.3 + p.y * 1.9);
	float top = round_about - 0.15 + bank * 0.85;
	float deep = smoothstep(0.0, 1.5, top - at.y);
	float far = length(at - eye);
	return mist_colour.a * deep * (1.0 - exp(-far * 0.075)) * (1.0 - smoothstep(70.0, 110.0, far) * 0.6);
}
