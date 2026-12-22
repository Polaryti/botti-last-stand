shader_type spatial;
// The Magitechian's body: a townsman's model with every patch of its colour chart given another colour, so
// that its clothes, hair and boots are its own. `chart` is the 8 by 8 chart; black keeps what was there.

uniform sampler2D tex : source_color, filter_nearest;
uniform vec3 chart[64] : source_color;

void fragment() {
	vec3 was = texture(tex, UV).rgb;
	ivec2 cell = clamp(ivec2(UV * 8.0), ivec2(0), ivec2(7));
	vec3 now = chart[cell.y * 8 + cell.x];
	// Each patch shades from light to dark: that is kept.
	float shade = 0.86 + 0.28 * (1.0 - fract(UV.y * 8.0));
	ALBEDO = now.r + now.g + now.b > 0.001 ? now * shade : was;
	ROUGHNESS = 1.0;
}
