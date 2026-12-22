shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
// A moving floor of the Rune Foundry: chevrons of light running the way it carries you.
uniform vec3 hue = vec3(1.0, 0.56, 0.24);
varying float whole;

void vertex() {
	whole = UV2.x;
}

void fragment() {
	float s = UV.y - TIME * 2.6 + abs(UV.x) * 0.9;
	float mark = smoothstep(0.72, 0.78, fract(s * 0.45)) * (1.0 - smoothstep(0.94, 1.0, fract(s * 0.45)));
	float ends = smoothstep(0.0, 2.0, UV.y) * (1.0 - smoothstep(whole - 2.0, whole, UV.y));
	ALBEDO = hue;
	ALPHA = (mark * 0.75 + 0.06) * ends * (1.0 - smoothstep(0.85, 1.0, abs(UV.x)));
}
