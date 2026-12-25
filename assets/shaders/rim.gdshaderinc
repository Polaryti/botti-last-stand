// The night's light along the edge of a body: from the moon's side most, so that whoever comes out of the
// dark is seen against it. Set for each map (World._apply_sky).
global uniform highp vec3 rim_light; // its colour and strength

vec3 rim_of(vec3 normal, vec3 view, vec3 skyward) {
	float edge = 1.0 - clamp(dot(normal, view), 0.0, 1.0);
	return rim_light * edge * edge * edge * (0.45 + 0.55 * clamp(dot(normal, skyward), -0.6, 1.0));
}
