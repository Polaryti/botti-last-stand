shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, shadows_disabled;
// The stars: little boxes on the dome, each going out behind the clouds and flickering in its own time.
#include "res://assets/shaders/clouds.gdshaderinc"

uniform float shown = 1.0;

varying vec4 shine;

void vertex() {
	vec3 d = normalize(VERTEX);
	float own = fract(dot(floor(VERTEX * 0.7), vec3(0.37, 0.73, 0.19)));
	float flicker = 0.78 + 0.22 * sin(TIME * (1.2 + own * 2.6) + own * 40.0);
	shine = vec4(COLOR.rgb * flicker, shown * (1.0 - cloud_cover(cloud_place(d), d.y)));
}

void fragment() {
	ALBEDO = shine.rgb;
	ALPHA = shine.a;
}
