class_name AstraLand
## Astravale (docs/ASTRAVALE.md): where everything on its seven floating regions is. Six in a ring round the
## seventh, under a star that broke and never finished falling. The map (MapAstra), the war (AstraWar), the
## map screen and the bots all read it from here. A place in a region is given as (u, v): u metres out from
## the middle of the land, v along the ring; for the Orrery, in the middle, u is south and v is east.

enum { QUAY, ORCHARD, LAKE, OBSERVATORY, COURT, FOUNDRY, ORRERY }
const COUNT := 7
const RING := 6

## x, z, radius and height of each.
const REGIONS: Array[Vector4] = [
	Vector4(0, 118, 34, 12), Vector4(102, 59, 36, 18), Vector4(102, -59, 36, 26), Vector4(0, -118, 32, 34),
	Vector4(-102, -59, 35, 28), Vector4(-102, 59, 35, 16), Vector4(0, 0, 44, 24),
]
const NAMES := ["The Sky Quay", "The Singing Orchard", "The Mirror Lake", "The Observatory", "The Sleeping Court", "The Rune Foundry", "The Orrery"]
const SHORT := ["Sky Quay", "Orchard", "Mirror Lake", "Observatory", "Sleeping Court", "Foundry", "Orrery"]
const WOBBLE: Array[float] = [0.05, 0.07, 0.06, 0.06, 0.05, 0.06, 0.03]
const ROUGH: Array[float] = [0.0, 1.5, 0.35, 0.7, 0.12, 0.25, 0.0]
## Each region's own light, for its standards, its marks on the map and its bridges.
const LIGHTS := [Color(1.0, 0.78, 0.42), Color(0.86, 0.56, 1.0), Color(0.5, 0.86, 1.0), Color(0.52, 0.62, 1.0), Color(0.62, 1.0, 0.78), Color(1.0, 0.52, 0.3), Color(1.0, 0.92, 0.72)]

const BRIDGE_HALF := 2.6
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
	[Vector3(27, 0, 0), Vector3(-7, -23, 0), Vector3(-7, 23, 0)],
	[Vector3(25, 6, 0), Vector3(3, -26, 0), Vector3(4, 25, 0)],
	[Vector3(5, -9, 10.2), Vector3(24, 18, 0), Vector3(-2, -27, 0)],
	[Vector3(7, -5.2, 19.0), Vector3(17, 18, 0), Vector3(12, -21, 0)],
	[Vector3(23, -14, 0), Vector3(23, 14, 0), Vector3(-6, 24, 0)],
	[Vector3(25, -14, 0), Vector3(25, 15, 0), Vector3(-10, -22, 0)],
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


## Which region a place is on (or over, within `margin` of its rim), or -1.
static func region_at(p: Vector3, margin := 3.0) -> int:
	for i in COUNT:
		if Vector2(p.x - REGIONS[i].x, p.z - REGIONS[i].y).length() < REGIONS[i].z * (1.0 + WOBBLE[i]) + margin:
			return i
	return -1


static func nearest_region(p: Vector3) -> int:
	var best := 0
	var least := INF
	for i in COUNT:
		var d := Vector2(p.x - REGIONS[i].x, p.z - REGIONS[i].y).length() - REGIONS[i].z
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
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2.ZERO, turn * 40.0)) < BRIDGE_HALF + room:
				return true
	if at.distance_to(STANDARDS[i]) < 4.0 + room or at.distance_to(LANDINGS[i]) < 1.5 + room:
		return true
	for w: Vector3 in WARDS[i]:
		if at.distance_to(Vector2(w.x, w.y)) < 1.6 + room:
			return true
	return false


## The colour of the ground: each region has its own.
static func floor_colour(x: float, z: float, n: float, far: float, steep: float) -> Color:
	var i := nearest_region(Vector3(x, 0, z))
	var base := Color(0.6, 0.55, 0.56)
	var other := Color(0.7, 0.62, 0.55)
	match i:
		QUAY:
			base = Color(0.56, 0.5, 0.52)
			other = Color(0.68, 0.58, 0.47)
		ORCHARD:
			base = Color(0.12, 0.42, 0.44)
			other = Color(0.36, 0.3, 0.66)
		LAKE:
			base = Color(0.38, 0.56, 0.7)
			other = Color(0.68, 0.64, 0.76)
		OBSERVATORY:
			base = Color(0.16, 0.28, 0.56)
			other = Color(0.38, 0.32, 0.68)
		COURT:
			base = Color(0.26, 0.5, 0.42)
			other = Color(0.5, 0.62, 0.52)
		FOUNDRY:
			base = Color(0.23, 0.17, 0.28)
			other = Color(0.42, 0.24, 0.24)
	var c := base.lerp(other, far * 0.75).lerp(base.lightened(0.16), n * 0.6)
	return c.lerp(Color(0.4, 0.36, 0.48), smoothstep(0.5, 0.9, steep) * (0.0 if steep > 2.5 else 0.8))
