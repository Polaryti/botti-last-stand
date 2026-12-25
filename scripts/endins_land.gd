class_name EndinsLand
## Endins (docs/ENDINS.md): where everything is on the floor of the inside of the world. A hollow ball of land, RADIUS
## from its middle to the ground: what is walked on is the bottom of it, a bowl of terraces out to EDGE, and the rest
## climbs up round one and closes overhead (InnerWorld). Six roads go up from the square in the middle, where the tower
## holds the sun; between each two lies a region, with a level place cut into the terraces, a ramp down to the square
## and a stair up to the high terraces. A place in a region is (u, v): u metres out from the middle of the land, v along
## the ring, from the middle of its level.

const RADIUS := 292.0
const EDGE := 146.0 # as far as one walks
const BEYOND := 160.0 # and as far as there is land under one
const STEP := 3.4 # a terrace
const CORE := 40.0 # the square
const SUN := Vector3(0, 112, 0)
const RING := 6
const COUNT := 7
const CAPITAL := 6
const ROAD_HALF := 4.2
const RISE := 0.955 # of each terrace is level; the rest is its wall (EndinsGround dresses it, and stands in front of it)
const LEVEL := 25.0 # how far a region's level place goes from its middle
const SINK := 1.9933 # the bowl where the square ends: from there up is counted

enum { SUNFLOWERS, TOWN, RICE, OLIVES, LAVENDER, WINCH, TOWER }
const STORIES: Array[int] = [3, 2, 4, 3, 2, 4] # which terrace each region's level is
const OUT: Array[float] = [88.5, 76.9, 98.5, 88.5, 76.9, 98.5] # and how far out that is
const NAMES := ["The Sunflowers", "The White Town", "The Rice Mirrors", "The Olive Stairs", "The Lavender Springs", "The Winch", "The Tower of the Sun"]
const SHORT := ["Sunflowers", "White Town", "Rice Mirrors", "Olive Stairs", "Lavender", "Winch", "Tower"]
const LIGHTS := [Color(1.0, 0.74, 0.16), Color(0.42, 0.68, 1.0), Color(0.4, 0.92, 0.72), Color(0.72, 0.84, 0.36), Color(0.78, 0.56, 1.0), Color(1.0, 0.54, 0.26), Color(1.0, 0.9, 0.62)]

## The ramps cut into the terraces: from (u, v) at a height to (u, v) at another, in metres over the square; half as wide.
const DOWN := 23.0 # a region's own ramp down to the square leaves its level here
## The stair up to the high terraces of each region: from (u, v) on its level to (u, v), so many terraces higher.
const STAIRS := [[Vector2(14, -20), Vector2(35, 13), 4], [Vector2(12, 21), Vector2(34, -10), 3], [Vector2(12, 21), Vector2(33, -12), 4], [Vector2(14, -20), Vector2(35, 13), 4], [Vector2(12, -21), Vector2(34, 10), 3], [Vector2(12, -21), Vector2(33, 12), 4]]
const STAIR_HALF := 2.6

## Where each region's three ward-stones stand: one on its level, one on the high terrace, one below.
const WARDS := [
	[Vector3(2.5, 19.5, 0), Vector3(36, 27, 0), Vector3(-29, -26, 0)],
	[Vector3(-8, -18, 0), Vector3(36, -26, 0), Vector3(-22, 27, 0)],
	[Vector3(4, -19, 0), Vector3(26.5, -28, 0), Vector3(-33, 28, 0)],
	[Vector3(-6, 19, 0), Vector3(36, 28, 0), Vector3(-29, -27, 0)],
	[Vector3(11, 17, 0), Vector3(36, 25, 0), Vector3(-22, -27, 0)],
	[Vector3(-9, 18, 0), Vector3(34, 30, 0), Vector3(-33, -28, 0)],
	[Vector3(-26, 0, 0), Vector3(13, 22.5, 0), Vector3(13, -22.5, 0)],
]
const STANDARDS: Array[Vector2] = [Vector2(-4, 0), Vector2(-2, 2), Vector2(-3, 0), Vector2(-4, 2), Vector2(-3, 0), Vector2(-5, 0), Vector2(27, 0)]
const LANDINGS: Array[Vector2] = [Vector2(4, -10), Vector2(6, 8), Vector2(6, 8), Vector2(5, -9), Vector2(5, -10), Vector2(5, -8), Vector2(30, 6)]
const LANDFALL := [SUNFLOWERS, OLIVES, LAVENDER]


## The terraces wander: nobody laid them with a compass.
static func warp(a: float) -> float:
	return 5.0 * sin(a * 3.0 + 1.0) + 3.2 * sin(a * 5.0 + 2.2) + 1.8 * sin(a * 11.0)


static func bowl(r: float) -> float:
	r = clampf(r, 0.0, RADIUS - 1.0)
	return RADIUS - sqrt(RADIUS * RADIUS - r * r)


## The bearing of the middle of a region, from +Z towards +X; its roads are half a sixth to either side.
static func bearing(i: int) -> float:
	return TAU / RING * (i + 0.5)


## Which of the six a bearing belongs to.
static func sector(x: float, z: float) -> int:
	return posmod(floori(atan2(x, z) / (TAU / RING)), RING)


static func level(i: int) -> float:
	return 0.0 if i == CAPITAL else STORIES[i] * STEP


static func centre(i: int) -> Vector2:
	return Vector2.ZERO if i == CAPITAL else Vector2(sin(bearing(i)), cos(bearing(i))) * OUT[i]


## From a place on the map to (u, v) in a region.
static func within(i: int, x: float, z: float) -> Vector2:
	var a := bearing(i)
	var out := Vector2(sin(a), cos(a))
	var from := Vector2(x, z) - centre(i)
	return Vector2(from.dot(out), from.x * out.y - from.y * out.x)


## How far off the middle of its nearest road a place is, in metres.
static func off_road(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	var a := atan2(x, z) + 0.05 * sin(r * 0.05)
	var each := TAU / RING
	return absf(fposmod(a + each * 0.5, each) - each * 0.5) * r


## How far up the bowl a place is, over the square: a road is this and nothing else, and terraces are cut into it.
static func bank(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	return maxf(0.0, bowl(maxf(0.0, r + warp(atan2(x, z)) * smoothstep(CORE, CORE + 14.0, r))) - SINK)


## The surfaces the land is made of (LandCut): each place lies on one, and where two meet at different heights there is
## a wall. Terraces are TERRACE and up, the lowest first.
enum { SQUARE, ROAD, YARD, SLOPE, STAIR, FLIGHT, TERRACE }
const VERGE := 3.4 # how far onto a terrace the road beside it is levelled out, where they are nearly level
const STAIR_EDGE := STAIR_HALF + 0.5
## The flights: short stairs from one terrace to the next, two ways up each region from the square to the top.
const FLIGHT_HALF := 1.9
const FLIGHT_LONG := 8.2
const LANDING := 0.9 # so much of either end of a stair is level: the land is cut in squares of two metres, and a corner may be that far out
const FLIGHTS_UP := 11 # terraces


static func tier(x: float, z: float) -> int:
	var r := Vector2(x, z).length()
	if r > BEYOND:
		return -1
	if r > CORE - 6.0 and r < EDGE - 4.0:
		var i := sector(x, z)
		var at := within(i, x, z)
		var s := stair(i)
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		var along := (at - a).dot(b - a) / (b - a).length_squared()
		if along < 1.0 and absf((at - a).cross((b - a).normalized())) < STAIR_EDGE:
			if along > 0.0:
				return STAIR
			if along * (b - a).length() > -4.6: # room to stand before it, between the same walls
				return YARD
		if at.x < -DOWN + 6.0 and at.x > -(OUT[i] - CORE - 1.0) and absf(at.y) < 4.4:
			return SLOPE
		var inside := at.length() + 1.6 * sin(at.angle() * 5.0 + i) + 1.1 * sin(at.angle() * 9.0 + i * 2.0) < LEVEL
		# What the stair cuts off behind it would be a pit between two walls, or a blade of wall where the terrace there is
		# no higher than the level: it is one terrace up, a bastion at the stair's foot.
		if along > 0.0 and along < 1.0 and at.length() < LEVEL + 7.0 and (at - a).cross(b - a) * (-a).cross(b - a) < 0.0:
			var there := int(bank(x, z) / STEP)
			if inside or there <= STORIES[i] and there >= STORIES[i] - 1:
				return TERRACE + maxi(STORIES[i] + 1, there)
		if inside:
			return YARD
		if flight_at(x, z) >= 0:
			return FLIGHT
	var up := bank(x, z)
	if up <= 0.0:
		return SQUARE
	if off_road(x, z) < ROAD_HALF:
		return ROAD
	return TERRACE + int(up / STEP)


static func tier_height(which: int, x: float, z: float) -> float:
	match which:
		-1: return -40.0
		SQUARE: return 0.0
		ROAD: return bank(x, z)
		YARD: return level(sector(x, z))
		SLOPE:
			var i := sector(x, z)
			var foot := -(OUT[i] - CORE - 1.0)
			return level(i) * clampf((within(i, x, z).x - foot) / (-DOWN - foot), 0.0, 1.0)
		STAIR:
			var i := sector(x, z)
			var s := stair(i)
			var way := (s[1] as Vector2) - (s[0] as Vector2)
			return level(i) + float(s[2]) * STEP * clampf(((within(i, x, z) - (s[0] as Vector2)).dot(way.normalized()) - LANDING) / (way.length() - 2.0 * LANDING), 0.0, 1.0)
		FLIGHT:
			var n := flight_at(x, z)
			for room: float in [0.4, 1.2, 3.0]: # (asked of the corner of a square it only touches: the slope goes on)
				if n < 0:
					n = flight_at(x, z, room)
			if n < 0:
				return bank(x, z)
			var f := flights()[n]
			return (f[1] + clampf((x * sin(f[0]) + z * cos(f[0]) - f[2] - LANDING) / (FLIGHT_LONG - 2.0 * LANDING), 0.0, 1.0)) * STEP
	var here := (which - TERRACE) * STEP
	# Beside a road, where a terrace begins, the two run into one another: that is the way onto it.
	var off := off_road(x, z) - ROAD_HALF
	if off < VERGE:
		var over := bank(x, z) - here
		here += over * (1.0 - smoothstep(1.3, 2.1, over)) * (1.0 - smoothstep(0.0, VERGE, off))
	return here


static func height(x: float, z: float, _n: float) -> float:
	return tier_height(tier(x, z), x, z)


## A region's stair up to the high terraces, its top drawn on until it stands on the terrace it goes to: where that
## begins is the land's to say, and a stair that ends short of it ends in the air. [foot, top, terraces up, how high]
static var _stairs: Array = []

static func stair(i: int) -> Array:
	if _stairs.is_empty():
		var made := []
		for q in RING:
			var s: Array = STAIRS[q]
			var a: Vector2 = s[0]
			var way := ((s[1] as Vector2) - a).normalized()
			var out := Vector2(sin(bearing(q)), cos(bearing(q)))
			var best: Array = []
			for more: int in [0, 1, -1]: # as many terraces as it was to climb, or one more or less
				var climbs := int(s[2]) + more
				var far := maxf(20.0, climbs * STEP / 0.56)
				while far < 46.0 and best.is_empty():
					var good := true
					for side: float in [-STAIR_EDGE, 0.0, STAIR_EDGE]:
						for on_: float in [0.0, 1.8]:
							var at := a + way * (far + on_) + Vector2(-way.y, way.x) * side
							var on := centre(q) + out * at.x + Vector2(out.y, -out.x) * at.y
							# On its terrace, and not where the level's own cut would leave a drop beside whoever comes up.
							good = good and int(bank(on.x, on.y) / STEP + 0.0001) == STORIES[q] + climbs and at.length() > LEVEL + 3.2
					if good:
						best = [a, a + way * (far + 0.3), climbs, (STORIES[q] + climbs) * STEP]
					far += 0.25
			made.append(best)
		_stairs = made
	return _stairs[i]


## Each flight: [its bearing, the terrace it goes up from, how far out its foot is, its region].
static var _flights: Array[PackedFloat32Array] = []
static var _flight_of := PackedInt32Array() # region, side and terrace -> which that is, or -1

static func flights() -> Array[PackedFloat32Array]:
	if _flight_of.is_empty():
		var found: Array[PackedFloat32Array] = []
		var of := PackedInt32Array()
		of.resize(RING * 2 * FLIGHTS_UP)
		of.fill(-1)
		for i in RING:
			for side in 2:
				for k in FLIGHTS_UP:
					# To and fro as they climb, clear of the level, its stair, the stones and the road.
					for tries in 9:
						var off := (0.375 if k % 2 == 0 else 0.425) + 0.012 * (tries - 4) * (1.0 if k % 2 == 0 else -1.0)
						var a := bearing(i) + off * (1.0 if side == 0 else -1.0)
						var r := edge_of(k + 1, a)
						if _flight_fits(i, a, r):
							of[(i * 2 + side) * FLIGHTS_UP + k] = found.size()
							found.append(PackedFloat32Array([a, k, r - FLIGHT_LONG * 0.5, i]))
							break
		_flights = found
		_flight_of = of
	return _flights


## How far out terrace `k` begins at a bearing.
static func edge_of(k: int, a: float) -> float:
	var lo := CORE
	var hi := BEYOND
	for n in 16:
		var mid := (lo + hi) * 0.5
		if bank(sin(a) * mid, cos(a) * mid) < k * STEP:
			lo = mid
		else:
			hi = mid
	return hi


static func _flight_fits(i: int, a: float, r: float) -> bool:
	if r - FLIGHT_LONG * 0.5 < CORE + 2.0 or r + FLIGHT_LONG * 0.5 > EDGE - 3.0:
		return false
	for along: float in [-0.85, 0.0, 0.85]:
		var x := sin(a) * (r + along * FLIGHT_LONG)
		var z := cos(a) * (r + along * FLIGHT_LONG)
		var at := within(i, x, z)
		if sector(x, z) != i or at.length() < LEVEL + 4.6 or off_road(x, z) < ROAD_HALF + VERGE + FLIGHT_HALF + 0.4 or in_the_way(i, at.x, at.y, FLIGHT_HALF + 1.2):
			return false
	return true


## Which flight a place is on, or -1.
static func flight_at(x: float, z: float, room := 0.0) -> int:
	if _flight_of.is_empty():
		flights()
	var i := sector(x, z)
	var off := absf(atan2(x, z) - bearing(i) + (TAU if atan2(x, z) < 0.0 else 0.0))
	if off < 0.29 - room * 0.02: # (they are all near a region's sides: _flights)
		return -1
	var up := int(bank(x, z) / STEP)
	for k: int in [up - 1, up]:
		if k < 0 or k >= FLIGHTS_UP:
			continue
		for side in 2:
			var n := _flight_of[(i * 2 + side) * FLIGHTS_UP + k]
			if n < 0:
				continue
			var f := _flights[n]
			var s := sin(f[0])
			var c := cos(f[0])
			var along := x * s + z * c - f[2]
			if absf(x * c - z * s) < FLIGHT_HALF + room and along > -room and along < FLIGHT_LONG + room:
				return n
	return -1


## Which region a place is in: the square and its tower, else the sixth it lies in.
static func region(x: float, z: float) -> int:
	return CAPITAL if Vector2(x, z).length() < CORE + 1.0 else sector(x, z)


## What is grown where: the ground itself says which region one is in.
static func colour(x: float, z: float, h: float, fine: float, broad: float, steep: float) -> Color:
	var r := Vector2(x, z).length()
	var grass := Color(0.2, 0.33, 0.09).lerp(Color(0.34, 0.42, 0.12), fine).lerp(Color(0.42, 0.32, 0.14), broad * 0.45)
	var road := Color(0.5, 0.4, 0.26).lerp(Color(0.42, 0.33, 0.21), fine)
	if r < CORE + 1.0:
		return Color(0.6, 0.51, 0.36).lerp(Color(0.47, 0.39, 0.27), fine * 0.8)
	var i := sector(x, z)
	var at := within(i, x, z)
	var k := int(h / STEP + 0.4)
	match i:
		SUNFLOWERS: grass = grass.lerp([Color(0.56, 0.42, 0.13), Color(0.3, 0.35, 0.1)][k % 2], 0.8)
		TOWN: grass = grass.lerp(Color(0.5, 0.42, 0.29), 0.6)
		RICE: grass = grass.lerp(Color(0.22, 0.34, 0.15), 0.7)
		OLIVES: grass = grass.lerp([Color(0.45, 0.24, 0.12), Color(0.3, 0.32, 0.13)][k % 2], 0.7)
		LAVENDER: grass = grass.lerp([Color(0.3, 0.21, 0.4), Color(0.24, 0.35, 0.13)][k % 2], 0.65)
		WINCH: grass = grass.lerp(Color(0.38, 0.33, 0.26), 0.7)
	var floor_ := smoothstep(LEVEL + 1.0, LEVEL - 5.0, at.length())
	var paved: Color = [Color(0.62, 0.5, 0.27), Color(0.68, 0.61, 0.48), Color(0.36, 0.36, 0.21), Color(0.5, 0.31, 0.18), Color(0.4, 0.38, 0.24), Color(0.4, 0.35, 0.29)][i]
	grass = grass.lerp(paved.lerp(paved.darkened(0.2), fine), floor_ * 0.8)
	var way := 1.0 - smoothstep(2.4, 4.0, absf(at.y)) if at.x < -DOWN + 5.0 else 0.0
	var s := stair(i)
	var off_it := absf((at - (s[0] as Vector2)).cross(((s[1] as Vector2) - (s[0] as Vector2)).normalized()))
	var along := (at - (s[0] as Vector2)).dot((s[1] as Vector2) - (s[0] as Vector2)) / ((s[1] as Vector2) - (s[0] as Vector2)).length_squared()
	if along > -0.05 and along < 1.05:
		way = maxf(way, 1.0 - smoothstep(STAIR_HALF - 0.8, STAIR_HALF + 0.6, off_it))
	way = maxf(way, 1.0 - smoothstep(ROAD_HALF - 1.6, ROAD_HALF, off_road(x, z)))
	if flight_at(x, z, 1.4) >= 0:
		way = maxf(way, 0.75)
	return grass.lerp(Color(0.58, 0.49, 0.36), smoothstep(0.35, 0.7, steep)).lerp(road, way)


static func seen(_x: float, _z: float, h: float) -> float:
	return h


## The steepest one walks without a stair is the end of a road.
static func in_the_way(i: int, u: float, v: float, room := 2.0) -> bool:
	var at := Vector2(u, v)
	if i == CAPITAL:
		return at.length() < 17.0 + room or at.length() > CORE - room
	if at.distance_to(STANDARDS[i]) < 4.5 + room or at.distance_to(LANDINGS[i]) < 1.5 + room:
		return true
	for w: Vector3 in WARDS[i]:
		if at.distance_to(Vector2(w.x, w.y)) < 2.4 + room:
			return true
	if u < -DOWN + 8.0 and absf(v) < 4.0 + room:
		return true
	var s := stair(i)
	return at.distance_to(Geometry2D.get_closest_point_to_segment(at, (s[0] as Vector2).lerp(s[1], -0.12), (s[0] as Vector2).lerp(s[1], 1.1))) < STAIR_HALF + room
