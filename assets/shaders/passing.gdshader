shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The land that goes past under the beast: its colours, the beast's own shadow over it, mist in its hollows.
uniform vec3 mist_colour_of = vec3(0.2, 0.27, 0.37);
uniform float mist_top = -14.0;
uniform float mist_thick = 0.55;
varying vec3 there;
void vertex() {
	there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 under = (there.xz + vec2(-6.0, 9.0) * clamp((-there.y) / 24.0, 0.0, 1.0)) / vec2(25.0, 44.0);
	float shade = smoothstep(1.15, 0.7, length(under)) * smoothstep(-2.0, -8.0, there.y);
	float far_off = length(CAMERA_POSITION_WORLD - there);
	float low = smoothstep(mist_top, mist_top - 12.0, there.y) * mist_thick * smoothstep(20.0, 120.0, far_off);
	ALBEDO = (COLOR.rgb + vec3(0.018, 0.022, 0.029)) * (1.0 - 0.72 * shade) * (1.0 - low);
	EMISSION = mist_colour_of * low;
	ROUGHNESS = 1.0;
}
