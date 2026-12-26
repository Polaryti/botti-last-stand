// Everything built that stands still: walls, roofs, rocks, trunks, props (StaticBatch). Matt, with the
// moon's shadows and the dark of corners and eaves from the map's baked light.
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"
#include "res://assets/shaders/apart.gdshaderinc"
#include "res://assets/shaders/vanish.gdshaderinc"
// Small things (StaticBatch) have their foot in UV and UV2.x, and in UV2.y how far off they are seen; others, nothing.
global uniform highp float wetness; // how wet the rain has made everything: 0 dry, 1 soaked
global uniform bool fine_picture; // on Low the light is read at the corners

uniform sampler2DArray grain : filter_linear_mipmap, repeat_enable; // what things are made of (Grain, tools/make_wall_grain.py)
varying highp vec2 grain_at;
varying flat int grain_kind; // 0 none, or one more than its layer
// How many times a metre each picture comes round, along and across; and how much of it shows.
const vec2 GRAIN_SIZE[7] = { vec2(0.31), vec2(0.62), vec2(0.27), vec2(0.42, 0.95), vec2(0.27, 0.55), vec2(0.36, 0.36), vec2(0.5, 0.5) };
const float GRAIN_DEPTH[7] = { 1.0, 1.35, 1.25, 1.5, 1.3, 1.3, 1.1 };

varying vec3 baked_at;
varying vec2 at_corner;
varying vec3 lamp_corner;
varying vec3 further_out;
varying float moonlit;
varying float mist;
varying float day;
varying vec3 fill; // by day, the light on faces the one light does not reach (day_fill)
global uniform highp vec4 dawn_air; // the morning's haze, for what no fog takes by night, and how thick (times 20: World.HAZE_SCALE)
varying float pane; // glass with a light behind it (Grain.LIT)
varying float upward;
varying float faces_up;
#ifdef TURNING
// A turn of Alhora's clock (AlhoraTimes): what belongs to one time is there on its side of the line only,
// and burns along it. A round one spreading from `turn_at`, or the hand of a clock sweeping the hall.
uniform vec2 turn_at = vec2(0.0);
uniform float turn_reach = 0.0; // of the ring; or, with a hand, of the hall
uniform vec2 turn_hand = vec2(0.0); // across the hand; none is a ring
uniform float turn_side = 1.0; // 1: there where the new time has come; -1: where it has not
varying highp vec3 turn_place;

float turn_line(vec3 p) {
	vec2 off = p.xz - turn_at;
	float rough = sin(p.x * 1.7 + p.y * 2.3) * 0.22 + sin(p.z * 2.1 - p.y * 1.4) * 0.22;
	float line = turn_reach - length(off) + rough * 2.0;
	if (dot(turn_hand, turn_hand) > 0.1) {
		line = min(turn_reach - length(off), dot(off, turn_hand) + rough);
	}
	return line * turn_side;
}
#endif

void vertex() {
	if (UV2.y > 0.0) {
		vec3 stem = vec3(UV.x, UV2.x, UV.y);
		VERTEX = stem + (VERTEX - stem) * left_of(distance(stem, THE_EYE), UV2.y);
	}
	VERTEX = stood_apart(VERTEX, COLOR.rgb, MODEL_MATRIX, CAMERA_POSITION_WORLD);
#ifdef TURNING
	turn_place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
	vec3 out_of = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	faces_up = out_of.y;
	int stuff = int(COLOR.a * 255.0 + 0.5);
	grain_kind = stuff == 255 ? 0 : stuff >> 5;
	pane = stuff == 16 ? 1.0 : stuff == 17 ? -1.0 : 0.0;
	if (stuff == 17) { // leaves (Grain.LEAF): a crown sways as one, and each lump of it a little by itself
		highp vec2 there = VERTEX.xz;
		vec3 on = abs(NORMAL);
		grain_at = (on.y > 0.6 ? VERTEX.xz : on.x > on.z ? VERTEX.zy : VERTEX.xy) * 4.6;
		VERTEX.xz += vec2(0.95, 0.3) * (sin(TIME * 0.9 + dot(floor(there * 0.12), vec2(1.7, 2.3))) * 0.05 + sin(TIME * 2.1 + there.x * 0.9 + there.y * 0.7) * 0.035);
		VERTEX.y += sin(TIME * 1.7 + there.x * 1.1 - there.y * 0.8) * 0.03;
	}
	if (grain_kind > 0) {
		// Laid on in metres, in the frame every face has of its own (Grain.frame_u, frame_v): along the wall, and up.
		highp vec3 there = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		bool level = abs(out_of.y) > 0.98;
		vec3 along = level ? vec3(1.0, 0.0, 0.0) : normalize(vec3(out_of.z, 0.0, -out_of.x));
		vec3 up = level ? vec3(0.0, 0.0, 1.0) : cross(out_of, along);
		// (Up a leaning face by its height, so that the courses of a wall that bends meet at every corner.)
		highp vec2 on = vec2(dot(there, along), level ? there.z : there.y / up.y);
		vec2 size = GRAIN_SIZE[grain_kind - 1];
		if (grain_kind == 4 || grain_kind == 5) {
			float turn = float(stuff & 31) * (PI / 32.0);
			on = vec2(on.x * cos(turn) + on.y * sin(turn), on.y * cos(turn) - on.x * sin(turn));
		} else if ((stuff & 31) == 1) {
			size *= 0.3; // rock as it grew (Grain.ROCK)
		}
		grain_at = vec2(on.x, -on.y) * size;
	}
	upward = 0.88 + 0.12 * out_of.y; // the sky lights a roof more than a wall, and a wall more than an eave
	// Read a little off the face, in the air in front of it.
	baked_at = baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + out_of * 0.6);
#ifdef CLEAR
	mist = 0.0;
#else
	mist = mist_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD);
#endif
	day = day_at((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
	fill = day_fill(out_of, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD, day);
	further_out = baked_place((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz + out_of * 1.5);
	lamp_corner = fine_picture ? vec3(0.0) : lamp_light(baked_at) * 0.8;
	at_corner = fine_picture ? vec2(1.0) : baked_light(baked_at, faces_up);
}

// Leaves on a crown, two layers of them: how light it is there, dark between one leaf and the next.
float leaves(highp vec2 p) {
	float seen = 0.62;
	for (int k = 0; k < 2; k++) {
		highp vec2 cell = floor(p);
		highp float h = fract(sin(dot(cell, vec2(127.1, 311.7))) * 4375.5);
		vec2 f = p - cell - 0.5 - vec2(h - 0.5, fract(h * 7.3) - 0.5) * 0.5;
		float turn = h * 6.28;
		f = vec2(f.x * cos(turn) + f.y * sin(turn), f.y * cos(turn) - f.x * sin(turn));
		float leaf = 1.0 - smoothstep(0.3, 0.44, length(f * vec2(0.8, 1.5)));
		seen = mix(seen, 0.84 + 0.42 * fract(h * 13.7) - abs(f.y) * 0.6, leaf);
		p = p * 1.24 + vec2(7.3, 3.9);
	}
	return seen;
}

void fragment() {
#ifdef TURNING
	float line = turn_line(turn_place);
	if (line < 0.0) {
		discard;
	}
#endif
	vec2 light = fine_picture ? baked_light(baked_at, faces_up) : at_corner;
	moonlit = light.x;
	vec3 made = COLOR.rgb;
	if (grain_kind > 0) {
		float shows = texture(grain, vec3(grain_at, float(grain_kind - 1))).r - 0.5;
		if (fine_picture) {
			shows = shows * GRAIN_DEPTH[grain_kind - 1] + (texture(grain, vec3(grain_at * 0.137 + 0.3, 0.0)).r - 0.5) * 0.9; // weather, in wide stains
		}
		made *= 1.0 + shows;
	}
	if (pane < -0.5) {
		float far = length(VERTEX);
		if (far < 40.0) {
			made *= mix(leaves(grain_at), 0.93, smoothstep(12.0, 40.0, far));
		}
	}
	ALBEDO = made + NIGHT_SHEEN;
	vec3 lamps = lamp_corner;
	if (fine_picture && lamp_level > 0.0) {
		// Brighter further out: the lamp is in front of this face; darker: behind it.
		lamps = lamp_light(baked_at);
		float here = dot(lamps, vec3(0.34));
		if (here > 0.004) {
			lamps *= clamp(0.72 + (dot(lamp_light(further_out), vec3(0.34)) / here - 1.0) * 0.9, 0.18, 1.35);
		}
	}
	EMISSION = ALBEDO * lamps * (LAMP_WAVER * lamps_by(day)) + COLOR.rgb * (max(pane, 0.0) * (1.0 - day) * 1.5);
	// Moonlight along the edges of crowns and roofs, as on the forest's leaves.
	EMISSION += rim_of(NORMAL, VIEW, (VIEW_MATRIX * vec4(-0.35, 0.85, 0.4, 0.0)).xyz) * (0.05 + made * 0.5) * light.x;
	// Rain darkens what it can reach, and leaves a shine on it.
	float wet = wetness * smoothstep(0.35, 0.75, light.y) * (0.35 + 0.65 * max(faces_up, 0.0));
	ALBEDO *= 1.0 - 0.25 * wet;
	float glance = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	EMISSION += wet * glance * glance * (vec3(0.03, 0.042, 0.065) + lamps * 0.12);
	vec3 fill_here = fill;
#ifdef CLEAR
	fill_here *= 1.0 + 0.9 * step(0.001, dawn_air.a); // (great walls of dark stone, against a bright sky)
#endif
	EMISSION += ALBEDO * fill_here * (0.4 + 0.6 * light.y) * by_day(day);
	ALBEDO *= by_day(day) * (1.0 - mist);
	EMISSION = mix(EMISSION, mist_tone(day), mist);
#ifdef CLEAR
	float hazed = 1.0 - exp(-length(VERTEX) * dawn_air.a * 0.05);
	ALBEDO *= 1.0 - hazed;
	EMISSION = mix(EMISSION, dawn_air.rgb, hazed);
#endif
	AO = light.y * upward;
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = 1.0;
#ifdef TURNING
	EMISSION += vec3(1.0, 0.72, 0.3) * (pow(clamp(1.0 - line / 1.3, 0.0, 1.0), 2.0) * 2.4 + clamp(1.0 - line / 6.0, 0.0, 1.0) * 0.12);
#endif
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * (max(dot(NORMAL, LIGHT), 0.0) * ATTENUATION * (LIGHT_IS_DIRECTIONAL ? moonlit : 1.0) / PI);
}
