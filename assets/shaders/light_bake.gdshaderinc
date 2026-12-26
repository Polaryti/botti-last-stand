// A map's baked light (scripts/light_bake.gd): how much of the moon and of the open sky reaches each
// place. The ground reads a picture of it from above; everything standing on the ground, a block of air
// eight layers deep, thin near the ground and thick higher up. Set for the whole game by LightBake.use.
global uniform highp sampler3D baked_volume;
global uniform highp sampler2D baked_land; // the ground every 2 m: its grass's colour, and its height (a)
global uniform highp sampler2D baked_ground;
global uniform highp float baked_half; // metres from the middle of the map to its edge; 0 is no baked light
global uniform highp float baked_moon; // how much of the moon a shadow takes: less and less as dawn comes
global uniform highp float baked_dark; // and how much the corners darken

global uniform highp sampler3D baked_lamps; // the light of the map's lamps and fires in that block of air
global uniform highp sampler2D baked_lamps_ground; // and on the ground
global uniform highp float lamp_level; // how brightly they burn; 0 is a map without

// Endins (InnerSun): a sun that hangs in the middle of the land under an eyelid of iron, so that half of the land has
// day and half has night, and the line between them goes round. x: the bearing it is open to at TIME 0; y: how fast
// that turns, in radians a second; z: how high it hangs; w: whether there is one, 1 half open, 2 shut whole, 3 open for good. (Turned here and not by writing it
// every frame: SharedLook.)
global uniform highp vec4 eyelid;
const vec3 SHUT_OFF = vec3(0.225, 0.3, 0.56); // what is left of a colour where the sun does not reach
const vec3 SHUT_AIR = vec3(0.04, 0.062, 0.135); // and the air there

global uniform highp vec4 dawn_back; // what the morning gives back to every wall (World._apply_sky)
const float DUSK = 0.32; // how wide the evening is: the sine of it, either side (InnerSun.EDGE is the same)
const vec3 LOW_SUN = vec3(1.24, 0.87, 0.64); // the colour of a sun that is half behind the lid

// 1 by day, 0 by night. (InnerSun.day_at is the same.)
float day_at(highp vec3 at) {
	if (eyelid.w < 0.5 || eyelid.w > 2.5) {
		return 1.0;
	}
	if (eyelid.w > 1.5) {
		return 0.0;
	}
	highp float open_to = eyelid.x + eyelid.y * TIME;
	highp vec3 out_of = normalize(at - vec3(0.0, eyelid.z, 0.0));
	return smoothstep(-DUSK, DUSK, out_of.x * sin(open_to) + out_of.z * cos(open_to));
}

vec3 by_day(float day) {
	return mix(SHUT_OFF, vec3(1.0), day) * mix(vec3(1.0), LOW_SUN, 3.2 * day * (1.0 - day));
}

// By day in Endins, what a face has over what the one light of the map gives it. That light comes from where the sun is
// seen from the eye, and leaves a wall that looks the other way grey; but the sun hangs in the middle of everything, and
// a lit land all round gives its light back on every wall (Mario, 26 Dec: "the stone walls aren't lit up").
const vec3 SUN_LIGHT = vec3(1.3, 1.17, 0.91); // World._endins_look
const vec3 GIVEN_BACK = vec3(0.42, 0.355, 0.25);
vec3 day_fill(vec3 out_of, highp vec3 at, highp vec3 eye, float day) {
	if (eyelid.w < 0.5) {
		return dawn_back.rgb * (1.0 - 0.75 * max(out_of.y, 0.0));
	}
	highp vec3 sun = vec3(0.0, eyelid.z, 0.0);
	float own = max(dot(out_of, normalize(sun - at)), 0.0);
	float given = max(dot(out_of, normalize(sun - eye)), 0.0);
	return (SUN_LIGHT * max(own - given, 0.0) + GIVEN_BACK * (1.0 - 0.8 * max(out_of.y, 0.0))) * day;
}

// Its lamps are lit where it is night.
float lamps_by(float day) {
	return eyelid.w > 0.5 ? 1.0 - 0.85 * day : 1.0;
}

const float LAMP_GAIN = 2.1; // over what the live light gave, which also had halos of warmth painted round it
const float BAKED_TOP = 14.0; // metres over the ground (LightBake.TOP)
const float BAKED_LAYERS = 8.0;
const vec3 NIGHT_SHEEN = vec3(0.018, 0.022, 0.029); // what even the darkest thing gives back, seen by the moon

// The lamps waver a little together. Here and not in lamp_level, which must not be written every frame (SharedLook).
#define LAMP_WAVER (0.97 + 0.03 * sin(TIME * 8.3) * sin(TIME * 5.1 + 1.7))

// Where a point of the world is in the block of air.
vec3 baked_place(vec3 at) {
	if (baked_half < 1.0) {
		return vec3(-1.0);
	}
	float side = float(textureSize(baked_land, 0).x);
	float land = textureLod(baked_land, ((at.xz + baked_half) * 0.5 + 0.5) / side, 0.0).a;
	return vec3(at.xz / (2.0 * baked_half) + 0.5, sqrt(max(at.y - land, 0.0) / BAKED_TOP));
}

// The moon (x) and the sky (y) there: 1 is all that a face looking `upward` that much (its normal's y)
// could have. A wall never sees more than half of the sky, so half of it is no shade.
vec2 baked_light(vec3 place, float upward) {
	vec2 rim = abs(place.xy - 0.5);
	float past = max(smoothstep(0.49, 0.5, max(rim.x, rim.y)), smoothstep(1.0, 1.2, place.z));
	if (past >= 1.0) {
		return vec2(1.0);
	}
	vec2 light = textureLod(baked_volume, vec3(place.xy, (place.z * (BAKED_LAYERS - 1.0) + 0.5) / BAKED_LAYERS), 0.0).rg;
	light.y = min(light.y / mix(0.56, 0.94, max(upward, 0.0)), 1.0);
	light = mix(light, vec2(1.0), past);
	return vec2(1.0 - (1.0 - light.x) * baked_moon, 1.0 - (1.0 - light.y) * baked_dark);
}

// The lamps' light at a place in the block of air. Kept as the square root of a quarter of it.
vec3 lamp_light(vec3 place) {
	if (lamp_level <= 0.0 || place.x < 0.0) {
		return vec3(0.0);
	}
	vec3 kept = textureLod(baked_lamps, vec3(place.xy, (place.z * (BAKED_LAYERS - 1.0) + 0.5) / BAKED_LAYERS), 0.0).rgb;
	vec3 light = kept * kept * (4.0 * LAMP_GAIN * lamp_level * (1.0 - smoothstep(1.0, 1.2, place.z)));
	return light * min(1.0, 1.1 / max(max(light.r, max(light.g, light.b)), 0.001)); // the lamp's own glass keeps its colour
}

// Wide, slow patches of deeper and paler grass, so no field is one flat colour.
float ground_patches(vec2 at) {
	float a = sin(at.x * 0.071 + sin(at.y * 0.043) * 2.1) * sin(at.y * 0.083 + sin(at.x * 0.037) * 1.7);
	float b = sin(at.x * 0.23 + at.y * 0.17 + 1.3) * sin(at.y * 0.29 - at.x * 0.11);
	return 1.0 + a * 0.17 + b * 0.07;
}

// A plant rooted at a place: the light it stands in (a), and the colour of the ground under it (rgb),
// which its foot takes. Without a bake, white and nothing to take.
vec4 baked_root(vec3 root, out vec2 light) {
	light = vec2(1.0);
	if (baked_half < 1.0) {
		return vec4(0.0);
	}
	float side = float(textureSize(baked_land, 0).x);
	vec4 land = textureLod(baked_land, ((root.xz + baked_half) * 0.5 + 0.5) / side, 0.0);
	light = baked_light(vec3(root.xz / (2.0 * baked_half) + 0.5, sqrt(max(root.y + 0.5 - land.a, 0.0) / BAKED_TOP)), 1.0);
	return vec4(land.rgb * ground_patches(root.xz), 1.0);
}
