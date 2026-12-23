shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert, specular_disabled;
// One sail of the Navy's standard (AstraWar._build_standard): hung from a curved yard, it lets itself down as the
// standard is raised (`out_`), and swells in the wind. UV.x runs from the mast to the yard's end, UV.y down the sail.
// Deep blue, edged in gold, with rays drawn on it in thread and a line in the colour of the region it flies over.

uniform float out_ = 1.0; // how much of it is let down, 0 to 1
uniform vec3 hue = vec3(0.42, 0.62, 1.0);

varying float down;

void vertex() {
	down = UV.y;
	// Furled, it is gathered in folds under the yard.
	float let_down = mix(0.1, 1.0, out_);
	float top = VERTEX.y + UV.y * UV2.y; // where this column hangs from: UV2.y is how long it is there
	VERTEX.y = top - UV.y * UV2.y * let_down;
	float loose = UV.y * let_down;
	VERTEX.z += (1.0 - out_) * 0.16 * sin(UV.y * 40.0) + 0.42 * sin(UV.x * 3.1416) * loose; // a full sail
	VERTEX.z += (sin(TIME * 2.3 + UV.x * 2.4 + UV.y * 3.1) * 0.13 + sin(TIME * 4.7 - UV.y * 6.0) * 0.04) * loose;
	VERTEX.x += sin(TIME * 1.6 + UV.y * 3.0) * 0.06 * loose * UV.x;
}

void fragment() {
	// Its foot is cut in two tails.
	float tail = 0.86 + 0.14 * abs(UV.x * 2.0 - 1.0);
	if (UV.y > tail) discard;
	vec3 blue = mix(vec3(0.13, 0.21, 0.5), vec3(0.06, 0.09, 0.25), UV.y);
	blue *= 0.9 + 0.2 * sin(UV.x * 26.0) * 0.5; // the seams of its cloths
	vec3 gold = vec3(0.96, 0.74, 0.34);
	float edge = 1.0 - smoothstep(0.035, 0.05, min(UV.x, 1.0 - UV.x)) * smoothstep(0.018, 0.026, tail - UV.y) * smoothstep(0.012, 0.02, UV.y);
	float line = smoothstep(0.022, 0.012, abs(min(min(UV.x, 1.0 - UV.x) * 1.0, (tail - UV.y) * 1.9) - 0.1));
	// Rays from the disc that hangs by the mast.
	vec2 from = vec2(UV.x * 2.0 + 0.1, (UV.y - 0.42) * 4.2);
	float a = atan(from.y, from.x) * 9.0;
	float far = length(from);
	float ray = smoothstep(0.985, 1.0, cos(a)) * step(1.05, far) * step(0.12, min(UV.x, 1.0 - UV.x)) * step(UV.y, tail - 0.08);
	float dots = smoothstep(0.9, 1.0, sin(a) * sin(far * 9.0)) * step(1.3, far) * step(0.14, min(UV.x, 1.0 - UV.x)) * step(UV.y, tail - 0.1);
	vec3 c = mix(blue, gold * 0.85, clamp(ray * 0.75 + dots, 0.0, 1.0));
	c = mix(c, gold, edge);
	float shine = 0.75 + 0.25 * sin(TIME * 2.0 - UV.y * 7.0);
	ALBEDO = mix(c, hue * 0.7, line);
	EMISSION = c * 0.16 + hue * line * 0.75 * shine;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
