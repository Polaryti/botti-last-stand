shader_type spatial;
render_mode world_vertex_coords, specular_disabled, cull_disabled, diffuse_lambert, vertex_lighting;
// The plants of Fontanova in the wind, as plants move: rooted where they stand, the stem or trunk
// stiff at the foot, bending more towards the tip (as the square of the height), the tips nodding
// gently back and forth, the leaves fluttering a little. A windy night bends them further and quicker,
// all leaning one way. Each plant moves in its own time, so a meadow never moves as one.
//   Trees are drawn as instances: the height is measured from the instance's own root.
//   Merged plants store their root in UV, height above it in UV2.y, and in UV2.x how soon they leave (LowPoly.rooted).
//   The grass carpet has that last in its colour's alpha (CarpetSight).
//   Trees far off, many in one mesh, store their root's height in UV2.x (StaticBatch.fuse).
#include "res://assets/shaders/light_bake.gdshaderinc"
#include "res://assets/shaders/hollow_mist.gdshaderinc"
#include "res://assets/shaders/rim.gdshaderinc"
#include "res://assets/shaders/vanish.gdshaderinc"

uniform float foot = 0.0; // how much of a plant takes the ground's colour, from its foot up (metres)
uniform bool rooted_in_uv2 = false;
// A tree is drawn in full near by and with fewer faces further off. Each changes at its own moment, one form growing to
// size inside the other, and that one then shrinking inside it: x, from where this form is drawn; y, up to where.
uniform highp vec2 shown = vec2(0.0);
const float CHANGE = 7.0; // metres it takes
uniform bool rigid = false; // trees far off, many in one mesh: nothing moves
uniform float reach = 6.0; // the height at which a plant's tip moves by sway (metres)
uniform float sway = 0.06; // how far the tip moves on a still night (metres, at reach)
uniform float gust_sway = 0.16; // and how much further on a windy one
uniform float flutter = 0.012; // leaves trembling (metres)
uniform float pace = 1.0; // how quickly it nods: grasses quicker than trees
uniform float gust = 0.0; // 0 a still night, 1 a windy one
uniform vec2 wind = vec2(0.95, 0.3);
// Selvaria's torn thickets (SelvaHunt): discs (x, z, radius, how far down) in which the plants lie
// flattened outwards from the middle, as if rooted through.
uniform vec4 flattened[8];

varying vec3 silver; // the moon along the edges of a crown
varying float mist;
varying float day;
varying vec3 lamps; // what the map's lamps give it
varying vec4 lit; // its colour in the light it stands in; a: how open its place is

void vertex() {
	vec3 root = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float h = rigid ? 0.0 : rooted_in_uv2 ? UV2.y : max(VERTEX.y - root.y, 0.0);
	vec2 at = rooted_in_uv2 || rigid ? UV : root.xz;
	vec3 stem = vec3(at.x, rigid ? UV2.x : rooted_in_uv2 ? VERTEX.y - h : root.y, at.y);
	float stands = 1.0;
	if (vanish > 0.0 || shown.x + shown.y > 0.0) {
		highp float away = distance(stem, THE_EYE);
		if (vanish > 0.0) {
			stands = left_of(away, vanish * (rooted_in_uv2 ? UV2.x : COLOR.a));
		}
		away += sin(at.x * 0.7) * sin(at.y * 0.9) * 3.0;
		if (shown.x > 0.0) {
			stands *= step(shown.x, away) * mix(0.84, 1.0, smoothstep(0.0, CHANGE * 0.5, away - shown.x));
		}
		if (shown.y > 0.0) {
			stands *= step(away, shown.y + CHANGE) * mix(1.0, 0.84, smoothstep(CHANGE * 0.5, CHANGE, away - shown.y));
		}
	}
	if (stands <= 0.0) {
		VERTEX = stem; // not there: nothing more to work out
		silver = vec3(0.0);
		mist = 0.0;
		day = 1.0;
		lamps = vec3(0.0);
		lit = vec4(0.0);
	} else {
	VERTEX = stem + (VERTEX - stem) * stands;
	h *= stands;
	vec3 tone = COLOR.rgb;
	vec2 light;
	silver = vec3(0.0);
	if (foot > 0.0) {
		vec4 land = baked_root(vec3(at.x, VERTEX.y - h, at.y), light);
		tone = mix(tone, land.rgb, land.a * 0.8 * (1.0 - smoothstep(0.0, foot, h)));
		NORMAL = normalize(NORMAL * 0.4 + vec3(0.0, 1.0, 0.0)); // lit like the ground it stands on, from either side
	} else {
		light = baked_light(baked_place(VERTEX + NORMAL * 0.6), NORMAL.y);
		silver = rim_of(NORMAL, normalize(CAMERA_POSITION_WORLD - VERTEX), vec3(-0.35, 0.85, 0.4)) * (0.08 + COLOR.rgb * 0.7) * light.x;
	}
	// Leaves over leaves: a face looking down sees less of the sky.
	lit = vec4(tone * mix(0.66, 1.0, light.x), light.y * (0.8 + 0.2 * NORMAL.y));
	mist = mist_at(VERTEX, CAMERA_POSITION_WORLD);
	day = day_at(stem);
	lamps = tone * lamp_light(baked_place(VERTEX + NORMAL * 0.4)) * lamps_by(day);
	for (int i = 0; i < 8; i++) {
		vec4 f = flattened[i];
		if (f.w > 0.0 && h > 0.0) {
			vec2 out_dir = at - f.xy;
			float d = length(out_dir);
			if (d < f.z) {
				float amount = f.w * (1.0 - smoothstep(f.z * 0.75, f.z, d));
				vec2 away = d > 0.01 ? out_dir / d : vec2(1.0, 0.0);
				VERTEX.xz += away * h * 0.6 * amount;
				VERTEX.y -= h * 0.75 * amount;
			}
		}
	}
	vec2 to_eye = at - CAMERA_POSITION_WORLD.xz;
	float distance_sq = dot(to_eye, to_eye);
	float motion = 1.0 - smoothstep(1225.0, 4225.0, distance_sq);
	if (motion > 0.0 && h > 0.0) {
		float phase = dot(floor(at * 0.7), vec2(1.37, 2.11));
		float t = TIME * pace * (1.0 + gust * 0.6);
		float bend = min(h / reach, 1.5);
		bend *= bend;
		float nod = sin(t * 1.1 + phase) * 0.7 + sin(t * 2.3 + phase * 1.9) * 0.3;
		float lean = motion * bend * (sway * nod + gust_sway * gust * (0.65 + 0.35 * nod));
		vec2 dir = normalize(wind);
		VERTEX.xz += dir * lean;
		// Near the viewer, give each plant a second, quicker motion across the wind.
		float tremble = sin(t * 7.0 + phase * 2.7 + h * 2.0) * flutter * (0.5 + gust) * min(bend * 4.0, 1.0);
		VERTEX.xz += vec2(-dir.y, dir.x) * tremble * motion * motion;
		VERTEX.y -= lean * lean / max(h, 0.05) * 0.5;
	}
	}
}

void fragment() {
	ALBEDO = lit.rgb + NIGHT_SHEEN * 1.7; // (bark and leaves are the darkest things there are)
	AO = 0.35 + 0.65 * lit.a;
	ALBEDO *= by_day(day) * (1.0 - mist);
	EMISSION = mix(silver + lamps, mist_tone(day), mist);
	ROUGHNESS = 1.0;
}
