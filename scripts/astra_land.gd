class_name AstraLand
## Astravale (docs/ASTRAVALE.md): where everything on its seven regions is. It was one land: the star broke it
## into seven plates, six round the seventh, their broken faces still fitting across the rifts between them
## (`rim`). The map (MapAstra), the war (AstraWar), the
## map screen and the bots all read it from here. A place in a region is given as (u, v): u metres out from
## the middle of the land, v along the ring; for the Orrery, in the middle, u is south and v is east.

enum { QUAY, ORCHARD, LAKE, OBSERVATORY, COURT, FOUNDRY, ORRERY }
const COUNT := 7
const RING := 6

## x, z, how far out its people built, and height of each. The land goes on past that, to its rim.
const REGIONS: Array[Vector4] = [
	Vector4(0, 118, 36, 14), Vector4(102, 59, 40, 17), Vector4(102, -59, 40, 21), Vector4(0, -118, 40, 25),
	Vector4(-102, -59, 40, 22), Vector4(-102, 59, 40, 17), Vector4(0, 0, 44, 22),
]
const RIFT := 11.5 # from one plate to the next
const MOAT := 19.0 # and from them to the Orrery
const REACH := 76.0 # the furthest any plate goes from its middle
const COAST := 173.0 # and from the middle of the land
const QUAY_FRONT := 30.0 # the Sky Quay ends in a straight front, for its ships
const WILD_FROM := 31.0 # past this the ground rises and falls, and grows as it likes
const HILLS: Array[float] = [1.0, 3.8, 3.0, 5.6, 2.2, 3.8, 0.0] # by so much
const NAMES := ["The Sky Quay", "The Singing Orchard", "The Mirror Lake", "The Observatory", "The Sleeping Court", "The Rune Foundry", "The Orrery"]
const SHORT := ["Sky Quay", "Orchard", "Mirror Lake", "Observatory", "Sleeping Court", "Foundry", "Orrery"]
const WOBBLE: Array[float] = [0.05, 0.07, 0.06, 0.06, 0.05, 0.06, 0.03]
const ROUGH: Array[float] = [0.0, 1.5, 0.35, 0.7, 0.12, 0.25, 0.0]
## Each region's own light, for its standards, its marks on the map and its bridges.
const LIGHTS := [Color(1.0, 0.76, 0.3), Color(1.0, 0.5, 0.62), Color(0.3, 0.84, 0.95), Color(0.36, 0.56, 1.0), Color(0.45, 0.95, 0.6), Color(1.0, 0.44, 0.2), Color(1.0, 0.92, 0.72)]

const BRIDGE_HALF := 3.2
const VOID_SEA := -34.0 # the cloud everything hangs over
const STAR := Vector3(0, 168, 0) # the broken star

const FORGE := Vector2(5, 0) # the great hammer, in the Foundry
const MAST := Vector2(9, 0) # of the Sky Quay
const TOWER := Vector2(7, 0) # of the Observatory
const TOWER_R := 8.4
const TOWER_FLOORS: Array[float] = [9.5, 19.0] # over the ground round its foot
const WELL_R := 2.1
const LAKE_AT := Vector2(4, 0)
const LAKE_R := 19.0
const LAKE_TOP := 0.32 # how deep it stands over its bed
## The Mirror Lake's floating stones: u, v, height over the water, radius.
const LAKE_STONES: Array[Vector4] = [Vector4(-4, 7, 2.6, 2.6), Vector4(6, 11, 5.2, 2.4), Vector4(13, 2, 7.8, 2.6), Vector4(5, -9, 10.2, 3.6)]
## The Foundry's hammers of light: u, v, reach. The first is the great one.
const HAMMERS: Array[Vector3] = [Vector3(5, 0, 4.6), Vector3(17, 11, 3.0), Vector3(17, -11, 3.0), Vector3(-6, 13, 3.0), Vector3(-6, -13, 3.0)]
## Its moving floors: from (u, v), to (u, v): what stands on them is carried that way.
const BELTS := [[Vector2(12, -17), Vector2(12, 17)], [Vector2(-2, 19), Vector2(-2, -19)], [Vector2(24, 8), Vector2(24, -8)]]
const BELT_HALF := 1.7
const JETTIES := [[Vector2(24, 0), Vector2(55, 0)], [Vector2(16, 17), Vector2(42, 32)], [Vector2(16, -17), Vector2(42, -32)]]
const JETTY_HALF := 2.8

## Where each region's three ward-stones stand (u, v), and how high over its ground the third number says
## (the Lake's on its last floating stone, the Observatory's on top of its tower).
const WARDS := [
	[Vector3(26, 0, 0), Vector3(-10, -36, 0), Vector3(-10, 36, 0)],
	[Vector3(38, 9, 0), Vector3(6, -40, 0), Vector3(4, 25, 0)],
	[Vector3(5, -9, 10.2), Vector3(35, 23, 0), Vector3(-2, -27, 0)],
	[Vector3(7, -5.2, 19.0), Vector3(29, 30, 0), Vector3(14, -39, 0)],
	[Vector3(33, -27, 0), Vector3(23, 14, 0), Vector3(-3, 38, 0)],
	[Vector3(25, -14, 0), Vector3(32, 28, 0), Vector3(-5, -40, 0)],
	[Vector3(-26, 0, 0), Vector3(13, 22.5, 0), Vector3(13, -22.5, 0)],
]
## Where its standard is raised, and where those who come down under a canopy land.
const STANDARDS: Array[Vector2] = [Vector2(-9, 0), Vector2(-10, 0), Vector2(-22, 0), Vector2(-15, 0), Vector2(-2, 0), Vector2(-14, 0), Vector2(0, 0)]
const LANDINGS: Array[Vector2] = [Vector2(17, 9), Vector2(14, -9), Vector2(27, -4), Vector2(23, 6), Vector2(8, 0), Vector2(27, 1), Vector2(26, 0)]
## The three the first landing may be made on.
const LANDFALL := [QUAY, ORCHARD, FOUNDRY]


## The regions joined to this one by a bridge.
static func neighbours(i: int) -> Array[int]:
	if i == ORRERY:
		return [0, 1, 2, 3, 4, 5]
	return [(i + 1) % RING, (i + RING - 1) % RING, ORRERY]


## Every bridge: [from, to]. The ring's six first, then the six that go in to the Orrery.
static func bridges() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in RING:
		out.append(Vector2i(i, (i + 1) % RING))
	for i in RING:
		out.append(Vector2i(i, ORRERY))
	return out


static func bridge_between(a: int, b: int) -> int:
	var all := bridges()
	for i in all.size():
		if (all[i].x == a and all[i].y == b) or (all[i].x == b and all[i].y == a):
			return i
	return -1


static func centre(i: int) -> Vector2:
	return Vector2(REGIONS[i].x, REGIONS[i].y)


static func outward(i: int) -> Vector2:
	return Vector2(0, 1) if i == ORRERY else centre(i).normalized()


## A region's own frame: +Z out from the middle of the land, +X along the ring, its origin on its ground.
static func frame(i: int) -> Transform3D:
	var o := outward(i)
	var z := Vector3(o.x, 0, o.y)
	return Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(REGIONS[i].x, REGIONS[i].w, REGIONS[i].y))


static func spot(i: int, u: float, v: float) -> Vector3:
	return frame(i) * Vector3(v, 0, u)


static func flat(i: int, u: float, v: float) -> Vector2:
	var p := spot(i, u, v)
	return Vector2(p.x, p.z)


const RIM_STEPS := 360
static var _rims: Array[PackedFloat32Array] = []


## How far a plate goes from its middle, that way (radians, from +X towards +Z): to the rift, the moat or the
## coast, whichever is nearest, its corners worn and its faces splintered.
static func rim(i: int, bearing: float) -> float:
	if _rims.is_empty():
		for n in COUNT:
			_rims.append(_cut(n))
	var at := fposmod(bearing / TAU, 1.0) * RIM_STEPS
	var k := int(at)
	return lerpf(_rims[i][k % RIM_STEPS], _rims[i][(k + 1) % RIM_STEPS], at - k)


static func _cut(i: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(RIM_STEPS)
	var c := centre(i)
	for k in RIM_STEPS:
		var a := TAU * k / RIM_STEPS
		var d := Vector2(cos(a), sin(a))
		if i == ORRERY:
			out[k] = REGIONS[i].z + 0.7 * sin(a * 7.0)
			continue
		var limits: Array[float] = [REACH]
		for n: int in [(i + 1) % RING, (i + RING - 1) % RING]:
			var across := centre(n) - c
			var lean := d.dot(across.normalized())
			if lean > 0.02:
				limits.append((across.length() * 0.5 - RIFT * 0.5) / lean)
		# The moat round the Orrery, and the coast.
		var b := c.dot(d)
		var near := b * b - c.length_squared() + pow(REGIONS[ORRERY].z + MOAT, 2.0)
		if near > 0.0 and b < 0.0:
			limits.append(-b - sqrt(near))
		limits.append(-b + sqrt(b * b - c.length_squared() + COAST * COAST))
		if i == QUAY and d.dot(outward(i)) > 0.02:
			limits.append(QUAY_FRONT / d.dot(outward(i)))
		var sum := 0.0
		for m in limits:
			sum += exp(-m / 1.5)
		var worn := -log(sum) * 1.5
		# Splinters: long straight bites, not waves.
		var tooth := absf(fposmod(k / 11.0 + i * 0.37, 1.0) - 0.42) * 3.4 + absf(fposmod(k / 29.0 + i * 0.61, 1.0) - 0.6) * 4.6
		out[k] = worn - tooth * (0.12 if i == QUAY and d.dot(outward(i)) > 0.45 else 1.0)
	return out


## How far past its rim a place is (less than nothing: on it).
static func past_rim(i: int, x: float, z: float) -> float:
	var from := Vector2(x - REGIONS[i].x, z - REGIONS[i].y)
	return from.length() - rim(i, from.angle())


## Which region a place is on (or over, within `margin` of its rim), or -1.
static func region_at(p: Vector3, margin := 3.0) -> int:
	var best := -1
	var least := margin
	for i in COUNT:
		if absf(p.x - REGIONS[i].x) > REACH + margin + 4.0 or absf(p.z - REGIONS[i].y) > REACH + margin + 4.0:
			continue
		var past := past_rim(i, p.x, p.z)
		if past < least:
			least = past
			best = i
	return best


## The hills of the open land: nothing where its people built, on the ways to the bridges and at the ward-
## stones; most of it between them and the rim.
static func relief(i: int, x: float, z: float, low: float, fine: float) -> float:
	if HILLS[i] <= 0.0:
		return 0.0
	var from := Vector2(x - REGIONS[i].x, z - REGIONS[i].y)
	var wild := smoothstep(WILD_FROM, WILD_FROM + 13.0, from.length())
	if wild <= 0.0:
		return 0.0
	wild *= off_the_ways(i, from, 12.0)
	for w: Vector3 in WARDS[i]:
		wild *= smoothstep(4.0, 11.0, from.distance_to(flat(i, w.x, w.y) - centre(i)))
	if i == QUAY:
		wild *= smoothstep(8.0, -6.0, from.dot(outward(i)))
	return wild * HILLS[i] * (0.62 + low * 1.1 + fine * 0.16)


## 0 on the ways to a region's bridges, whose ground is dead level the width of a bridge's splayed curbs
## (LL-099), to 1 clear of them. `from` is from its middle.
static func off_the_ways(i: int, from: Vector2, over: float) -> float:
	var out := 1.0
	for n: int in neighbours(i):
		if n != i:
			var off := from.distance_to(Geometry2D.get_closest_point_to_segment(from, Vector2.ZERO, (centre(n) - centre(i)).normalized() * 80.0))
			out *= smoothstep(BRIDGE_HALF + 3.0, BRIDGE_HALF + over, off)
	return out


static func nearest_region(p: Vector3) -> int:
	var best := 0
	var least := INF
	for i in COUNT:
		var d := past_rim(i, p.x, p.z)
		if d < least:
			least = d
			best = i
	return best


## Kept clear of anything solid: the ways from the bridges to the middle of each region, its standard, its
## landing and its ward-stones.
static func in_the_way(i: int, u: float, v: float, room := 2.5) -> bool:
	var at := Vector2(u, v)
	if i != ORRERY:
		for turn: Vector2 in [Vector2(-1, 0), Vector2(-0.5, 0.866), Vector2(-0.5, -0.866)]:
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2.ZERO, turn * 62.0)) < BRIDGE_HALF + room:
				return true
	if at.distance_to(STANDARDS[i]) < 4.0 + room or at.distance_to(LANDINGS[i]) < 1.5 + room:
		return true
	for w: Vector3 in WARDS[i]:
		if at.distance_to(Vector2(w.x, w.y)) < 1.6 + room:
			return true
	return false


## The colour of the ground: what each region's people laid or grew, then the open grass, bare pale stone where
## it is steep and at the broken edges.
static func floor_colour(x: float, z: float, n: float, far: float, steep: float) -> Color:
	var i := nearest_region(Vector3(x, 0, z))
	var base := Color(0.62, 0.56, 0.46)
	var other := Color(0.7, 0.62, 0.48)
	match i:
		QUAY:
			base = Color(0.6, 0.52, 0.4)
			other = Color(0.68, 0.6, 0.46)
		ORCHARD:
			base = Color(0.24, 0.42, 0.12)
			other = Color(0.42, 0.47, 0.15)
		LAKE:
			base = Color(0.2, 0.42, 0.2)
			other = Color(0.36, 0.5, 0.24)
		OBSERVATORY:
			base = Color(0.4, 0.44, 0.2)
			other = Color(0.54, 0.5, 0.27)
		COURT:
			base = Color(0.17, 0.4, 0.16)
			other = Color(0.26, 0.48, 0.2)
		FOUNDRY:
			base = Color(0.42, 0.24, 0.15)
			other = Color(0.52, 0.33, 0.2)
	var out := Vector2(x - REGIONS[i].x, z - REGIONS[i].y).length()
	if i != ORRERY:
		var open := Color(0.26, 0.42, 0.13).lerp(Color(0.5, 0.5, 0.2), far * 0.8) if i != FOUNDRY else Color(0.44, 0.33, 0.18).lerp(Color(0.36, 0.38, 0.17), far)
		var wild := smoothstep(WILD_FROM - 4.0, WILD_FROM + 7.0, out + (n - 0.5) * 9.0)
		base = base.lerp(open, wild)
		other = other.lerp(open.lightened(0.07), wild)
	var c := base.lerp(other, far * 0.75).lerp(base.lightened(0.12), n * 0.6)
	var stone := Color(0.72, 0.65, 0.53)
	c = c.lerp(stone, smoothstep(0.42, 0.8, steep) * (0.0 if steep > 2.5 else 0.85))
	return c.lerp(stone.darkened(0.08), smoothstep(-4.5, -0.8, past_rim(i, x, z) + (n - 0.5) * 3.0) * 0.8)
