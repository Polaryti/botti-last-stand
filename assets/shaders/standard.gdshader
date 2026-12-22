shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;
// The Armada's standard: deep blue, a brass bell on it under three stars, a fringe of gold, moving in the wind.
void vertex() {
	float loose = UV.y;
	float w = sin(TIME * 2.6 + UV.x * 3.0 + UV.y * 2.2) * 0.16 + sin(TIME * 4.3 - UV.y * 5.0) * 0.05;
	VERTEX.z += w * loose;
	VERTEX.x += sin(TIME * 1.7 + UV.y * 3.0) * 0.05 * loose;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, UV.y);
	vec3 blue = mix(vec3(0.1, 0.17, 0.42), vec3(0.16, 0.27, 0.58), 0.5 + 0.5 * sin(UV.x * 9.0 + TIME));
	vec3 gold = vec3(0.95, 0.7, 0.3);
	float notch = step(abs(p.x) * 0.7, UV.y - 0.86) * step(0.86, UV.y);
	if (notch > 0.5) discard;
	float edge = step(0.45, abs(p.x)) + step(UV.y, 0.025) + step(0.94 - abs(p.x) * 0.0, UV.y);
	// The bell.
	float y = (UV.y - 0.28) / 0.34;
	float wide = 0.09 + 0.17 * pow(clamp(y, 0.0, 1.0), 1.7);
	float bell = step(0.0, y) * step(y, 1.0) * step(abs(p.x), wide);
	bell += step(length(vec2(p.x, (UV.y - 0.655) * 1.4)), 0.045);
	bell += step(length(vec2(p.x, (UV.y - 0.265) * 1.4)), 0.04);
	float star = 0.0;
	for (int k = -1; k <= 1; k++) {
		vec2 q = vec2(p.x - float(k) * 0.19, (UV.y - 0.15 - 0.03 * abs(float(k))) * 1.4);
		star += step(abs(q.x) + abs(q.y), 0.045);
	}
	float on = clamp(edge + bell + star, 0.0, 1.0);
	ALBEDO = mix(blue, gold, on);
	EMISSION = mix(blue * 0.12, gold * 0.1, on);
}
