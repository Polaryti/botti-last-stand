// The clouds over every map, for the sky that shows them, the stars they hide and the water they pass
// over: heaped banks drifting under high thin streaks (clouds.png, from tools/make_clouds.py).
global uniform bool fine_picture; // not on Low (Game.apply_quality): the clouds lose their small folds, the water its clouds
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform float covered = 0.36; // how much of the sky the banks cover: 0 none, 1 all

vec2 cloud_place(vec3 d) {
	return d.xz / (max(d.y, 0.0) + 0.16) * 0.105 + TIME * vec2(0.0011, 0.0004);
}

float cloud_bank(vec2 p) {
	float heap = textureLod(clouds, p, 0.0).r;
	return fine_picture ? heap * 0.78 + textureLod(clouds, p * 2.7 + 0.31, 0.0).r * 0.22 : heap * 0.88 + 0.06;
}

float cloud_cover(vec2 p, float high) {
	float edge = 1.0 - covered;
	return smoothstep(edge, edge + 0.2, cloud_bank(p)) * smoothstep(0.0, 0.14, high);
}
