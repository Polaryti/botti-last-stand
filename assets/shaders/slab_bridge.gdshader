shader_type spatial;
render_mode cull_back, diffuse_lambert, specular_disabled;
// A bridge of Astravale (LightBridge): slabs of the broken road. While the way is shut they hang loose under
// the rift, tilted, as they fell; when it opens they rise from both ends to the middle and lock, and the light
// runs along their seams. UV: where the slab turns about, from this point (across, up); UV2.x how far the slab
// is from the nearer end (0 to 1), UV2.y a number of its own; COLOR.a under a half: a seam.
uniform float lit = 0.0;
uniform vec3 hue : source_color = vec3(1.0, 0.8, 0.4);
varying float up;

void vertex() {
	float mine = smoothstep(UV2.x * 0.72, UV2.x * 0.72 + 0.28, lit);
	mine = mine < 1.0 ? mine + sin(mine * 3.14159) * 0.05 : 1.0;
	float down = 1.0 - mine;
	float turn = (UV2.y - 0.5) * 1.5 * down;
	vec3 out_ = vec3(NORMAL.x, 0.0, NORMAL.z);
	VERTEX.y += UV.x * sin(turn) + UV.y * (cos(turn) - 1.0);
	VERTEX.y -= down * (5.0 + 8.0 * fract(UV2.y * 7.3)) - down * sin(TIME * 0.5 + UV2.y * 20.0) * 0.5;
	up = mine;
}

void fragment() {
	float seam = step(COLOR.a, 0.5);
	ALBEDO = mix(COLOR.rgb, vec3(0.0), seam);
	EMISSION = seam * hue * (0.12 + 0.95 * smoothstep(0.9, 1.0, up)) * (0.85 + 0.15 * sin(TIME * 2.0 + UV2.x * 9.0));
	ROUGHNESS = 1.0;
}
