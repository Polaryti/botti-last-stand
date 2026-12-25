// How things leave with distance (LL-123). Our renderer cannot fade them, and to hide a square of the land at once is
// seen. So each plant and each small thing goes by itself: it shrinks to its own foot, at a distance of its own.
uniform highp float vanish = 0.0; // metres at which the last of them are gone; 0: never

// The eye of the picture itself, also while the moon's shadows are drawn.
#define THE_EYE (MAIN_CAM_INV_VIEW_MATRIX[3].xyz)

// A number for each place, 0 to 1.
highp float own_number(highp vec2 at) {
	highp vec2 p = fract(at * vec2(0.1031, 0.1137));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.31);
}

// What is left of a thing whose own distance is `own`: 1 all of it, 0 none.
float left_of(highp float away, highp float own) {
	return 1.0 - smoothstep(own * 0.8, own, away);
}
