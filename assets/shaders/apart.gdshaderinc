// Two faces in one plane fight for every pixel, and flicker as one walks: a box laid flush with a wall, a
// floor over a floor. Here each colour stands a hair nearer the eye than the next (at most 3 cm at a
// hundred metres), along the line one sees it by, so that nothing moves on the screen and one of the two always
// wins. The numbers part best the 4,300 pairs one can see that tools/map_faults.py found on the maps.
const float APART = 3e-4;

float rank_of(vec3 colour) {
	return fract(dot(colour, vec3(3.37, 8.85, 6.44)));
}

// A corner of a thing at `model`, told apart from others in its plane. Its scale must be the same each way.
vec3 stood_apart(vec3 corner, vec3 colour, mat4 model, vec3 eye) {
	vec3 to_eye = (eye - model[3].xyz) * mat3(model) / dot(model[0].xyz, model[0].xyz);
	return mix(corner, to_eye, APART * rank_of(colour));
}
