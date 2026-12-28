class_name TornadaLand
## Tornada (docs/TORNADA.md): the Empire's capital, a round city on a hill. Three levels, one inside another: the lower
## town by its canal, the upper town behind a wall, and Crown Hill. Six avenues climb from the edge to the crown, and
## between each two lies a district. A place in a district is (u, v): u metres out from the middle of the land, v along
## the ring, from the middle of its square.

const EDGE := 130.0 # as far as one walks
const BEYOND := 158.0 # and as far as there is land under one
const CORE := 40.0 # Crown Hill
const WALL := 82.0 # where the upper town ends, over the lower
const LOW := 0.0
const HIGH := 4.2
const CROWN := 10.2
const ROAD_HALF := 5.0
const CANAL := Vector2(WALL, 91.0) # from the foot of the upper town's wall, out to where its bank begins
const BANK := 95.2 # and that comes up, one long flight of low steps from end to end: whoever is in the water walks out of it anywhere
## The barges, moored with their sterns on the bank: how far round from the middle of a district (radians), and how far
## out from the middle each lies, from bow to stern. One walks aboard over the stern, or steps up out of the water.
const BARGES: Array[float] = [-0.37, -0.19, 0.19, 0.37]
const BARGE := Vector2(85.2, 93.9)
const BARGE_HALF := 2.05
const CANAL_FLOOR := -1.5
const CANAL_WATER := -0.85
const RING := 6
const COUNT := 7
const CAPITAL := 6

enum { AVENUE, MARKET, WORKS, DOCKS, ARSENAL, ACADEMY, HILL }
const OUT: Array[float] = [106.0, 106.0, 61.0, 106.0, 106.0, 61.0] # how far out each square is
const SQUARE: Array[float] = [13.0, 12.5, 11.5, 12.5, 12.5, 11.5]
const NAMES := ["The Avenue of Triumph", "The Glass Market", "The Crystal Works", "The Air Docks", "The Arsenal", "The Academy", "Crown Hill"]
const SHORT := ["Avenue", "Glass Market", "Crystal Works", "Air Docks", "Arsenal", "Academy", "Crown Hill"]
const LIGHTS := [Color(1.0, 0.8, 0.42), Color(0.44, 0.92, 0.62), Color(0.74, 0.52, 1.0), Color(0.42, 0.74, 1.0), Color(1.0, 0.5, 0.34), Color(1.0, 0.66, 0.86), Color(1.0, 0.93, 0.74)]
## What the campaign begins with: what is still the Empire's (docs/TORNADA.md).
const HELD_AT_FIRST: Array[int] = [ARSENAL, ACADEMY]

## Where each district's three dampers stand, and its standard.
const WARDS := [
	[Vector3(-5, 21, 0), Vector3(-40, 14, 0), Vector3(-9, 43, 0)],
	[Vector3(3, -21, 0), Vector3(-41, -13, 0), Vector3(5, 23, 0)],
	[Vector3(6, 19, 0), Vector3(45, 14, 0), Vector3(44, -30, 0)],
	[Vector3(3, 21, 0), Vector3(-41, 14, 0), Vector3(4, -24, 0)],
	[Vector3(-7, 22, 0), Vector3(-41, -14, 0), Vector3(2, -23, 0)],
	[Vector3(6, -19, 0), Vector3(44, -15, 0), Vector3(45, 28, 0)],
	[Vector3(26, 0, 0), Vector3(-13, 22.5, 0), Vector3(-13, -22.5, 0)],
]
const STANDARDS: Array[Vector2] = [Vector2(-3, 1), Vector2(-3, 0), Vector2(3, 0), Vector2(-3, 0), Vector2(-3, 0), Vector2(3, 0), Vector2(27, 0)]
const LANDINGS: Array[Vector2] = [Vector2(-8, 8), Vector2(-8, 7), Vector2(-3, 7), Vector2(-8, -7), Vector2(-8, -7), Vector2(-3, -7), Vector2(24, 12)]

## The railway: a straight line across the Avenue's outer end, under the roof of the station. (Along v, in the Avenue.)
const TRACK_U := 17.0
const TRACK_HALF := 2.6
const TRACK_LONG := 46.0
const STATION_U := 22.6 # the station's back wall
## The hole the Ferrals came through, in the sky beyond the station.
const PORTAL_OUT := 236.0
const PORTAL_ALONG := 96.0
const PORTAL_HIGH := 58.0
const PORTAL_R := 44.0
const WRECK := Vector3(-6.0, 0.0, -33.0) # of the Lauds: u, how high, v

enum { GROUND, UPPER, TOP, ROAD, STAIR_UP, STAIR_DOWN, DITCH, SLOPE, DECK, SKIRT }
const UP_HALF := 3.2
const UP := Vector2(CORE - 0.5, 52.0)
const DOWN_HALF := 4.4
const DOWN := Vector2(73.0, WALL)


static func bearing(i: int) -> float:
	return TAU / RING * (i + 0.5)


static func sector(x: float, z: float) -> int:
	return posmod(floori(atan2(x, z) / (TAU / RING)), RING)


static func region(x: float, z: float) -> int:
	return CAPITAL if x * x + z * z < (CORE + 1.0) * (CORE + 1.0) else sector(x, z)


static func outward(i: int) -> Vector2:
	return Vector2(0, 1) if i == CAPITAL else Vector2(sin(bearing(i)), cos(bearing(i)))


static func centre(i: int) -> Vector2:
	return Vector2.ZERO if i == CAPITAL else outward(i) * OUT[i]


static func level(i: int) -> float:
	return CROWN if i == CAPITAL else LOW if OUT[i] > WALL else HIGH


## From a place on the map to (u, v) in a district.
static func within(i: int, x: float, z: float) -> Vector2:
	var out := outward(i)
	var from := Vector2(x, z) - centre(i)
	return Vector2(from.dot(out), from.x * out.y - from.y * out.x)


## And back.
static func place(i: int, u: float, v: float) -> Vector2:
	var out := outward(i)
	return centre(i) + out * u + Vector2(out.y, -out.x) * v


## How far off the middle of its nearest avenue a place is, in metres.
static func off_road(x: float, z: float) -> float:
	var each := TAU / RING
	var d := fposmod(atan2(x, z) + each * 0.5, each) - each * 0.5
	return absf(sin(d)) * Vector2(x, z).length()


## An avenue's height, so far out.
static func climb(r: float) -> float:
	if r > 60.0:
		return lerpf(HIGH, LOW, clampf((r - 73.0) / 22.0, 0.0, 1.0))
	return lerpf(CROWN, HIGH, clampf((r - CORE) / 18.0, 0.0, 1.0))


static func has_canal(i: int) -> bool:
	return i in [MARKET, WORKS, DOCKS]


static func tier(x: float, z: float) -> int:
	var r := Vector2(x, z).length()
	if r > BEYOND:
		return -1
	if r > EDGE + 6.0:
		return SKIRT
	if r < CORE:
		return TOP
	if r > 97.0:
		return GROUND
	var i := sector(x, z)
	var road := off_road(x, z)
	if road < ROAD_HALF and r < 95.0:
		return ROAD
	var a := bearing(i)
	var u := x * sin(a) + z * cos(a) # out from the middle of the land, along the district's own way
	var v := x * cos(a) - z * sin(a)
	if r < WALL:
		if absf(v) < UP_HALF and u < UP.y and not i in [WORKS, ACADEMY]:
			return STAIR_UP
		if absf(v) < DOWN_HALF and u > DOWN.x:
			return STAIR_DOWN
		return UPPER
	if not has_canal(i) or absf(v) < DOWN_HALF or road < ROAD_HALF + 1.2:
		return GROUND
	if r >= BANK:
		return GROUND
	if aboard(x, z, a) >= 0:
		return DECK
	return DITCH if r < CANAL.y else SLOPE


## Which of a district's barges a place is on, or -1.
static func aboard(x: float, z: float, a: float) -> int:
	for k in BARGES.size():
		var t := a + BARGES[k]
		var out := x * sin(t) + z * cos(t)
		if out > BARGE.x and out < BARGE.y and absf(x * cos(t) - z * sin(t)) < BARGE_HALF:
			return k
	return -1


## The bank's height, so far out.
static func bank(r: float) -> float:
	return lerpf(CANAL_FLOOR, LOW, clampf((r - CANAL.y) / (BANK - CANAL.y), 0.0, 1.0))


static func tier_height(which: int, x: float, z: float) -> float:
	match which:
		-1: return -40.0
		GROUND: return LOW
		UPPER: return HIGH
		TOP: return CROWN
		DITCH: return CANAL_FLOOR
		ROAD: return climb(Vector2(x, z).length())
		STAIR_UP: return lerpf(CROWN, HIGH, clampf((_along(x, z) - UP.x - 0.9) / (UP.y - UP.x - 1.8), 0.0, 1.0))
		STAIR_DOWN: return lerpf(HIGH, LOW, clampf((_along(x, z) - DOWN.x - 0.9) / (DOWN.y - DOWN.x - 1.8), 0.0, 1.0))
		SLOPE: return bank(Vector2(x, z).length())
		DECK: return bank(BARGE.y)
	var past := Vector2(x, z).length() - EDGE - 6.0
	return LOW - 13.0 * smoothstep(0.0, 14.0, past)


static func _along(x: float, z: float) -> float:
	var a := bearing(sector(x, z))
	return x * sin(a) + z * cos(a)


static func height(x: float, z: float, _n: float) -> float:
	return tier_height(tier(x, z), x, z)


static func seen(_x: float, _z: float, h: float) -> float:
	return h


## Flags of pale stone; the avenues of darker setts, with a pale kerb; mud in the canal.
static func colour(x: float, z: float, _h: float, fine: float, broad: float, _steep: float) -> Color:
	var r := Vector2(x, z).length()
	var flags := Color(0.5, 0.47, 0.44).lerp(Color(0.39, 0.37, 0.36), fine * 0.8).lerp(Color(0.44, 0.38, 0.34), broad * 0.5)
	var setts := Color(0.33, 0.31, 0.32).lerp(Color(0.25, 0.24, 0.26), fine)
	if r > EDGE + 5.0:
		return Color(0.2, 0.23, 0.17).lerp(Color(0.27, 0.25, 0.2), fine)
	if r < CORE:
		return flags.lightened(0.1)
	var which := tier(x, z)
	if which == DITCH:
		return Color(0.2, 0.2, 0.17).lerp(Color(0.14, 0.15, 0.13), fine)
	if which == SLOPE or which == DECK: # steps, each with a worn pale edge; green where the water has been
		var step := fposmod((r - CANAL.y) / 0.6, 1.0)
		var tone := Color(0.5, 0.48, 0.45).lerp(Color(0.33, 0.32, 0.31), smoothstep(0.7, 0.95, step) * 0.9).lerp(Color(0.42, 0.4, 0.37), fine * 0.5)
		return tone.lerp(Color(0.2, 0.26, 0.16), smoothstep(93.2, 92.0, r) * 0.7)
	var off := off_road(x, z)
	if off < ROAD_HALF + 0.4:
		return setts.lerp(flags.lightened(0.12), smoothstep(ROAD_HALF - 1.4, ROAD_HALF - 0.9, off))
	# The streets that go round: one in each town.
	var round := minf(absf(r - 111.5), absf(r - 66.0))
	return setts.lerp(flags, smoothstep(2.6, 3.4, round))


## Whether something set down here would stand on what a match needs clear.
static func in_the_way(i: int, u: float, v: float, room := 2.0) -> bool:
	var at := Vector2(u, v)
	if i == CAPITAL:
		return at.length() < 15.0 + room or at.length() > CORE - room
	if at.distance_to(STANDARDS[i]) < 5.0 + room or at.distance_to(LANDINGS[i]) < 1.5 + room:
		return true
	for w: Vector3 in WARDS[i]:
		if at.distance_to(Vector2(w.x, w.y)) < 2.6 + room:
			return true
	return i == AVENUE and u > TRACK_U - TRACK_HALF - room and u < TRACK_U + TRACK_HALF + room


## Whether a place in the world is on the railway, or near enough for a train to take it with it.
static func on_track(at: Vector3, room := 1.2) -> bool:
	var i := region(at.x, at.z)
	var uv := within(i, at.x, at.z)
	return i == AVENUE and absf(uv.x - TRACK_U) < TRACK_HALF + room


## The houses, in four rows: along the edge with their backs to the open, along the quays, and either side of the street
## of the upper town. [where, which way the front looks, wide, deep, floors, which of its kind, district]
const ROWS := [
	{"r": 124.5, "deep": 11.0, "face": -1.0, "floors": Vector2i(3, 5)},
	{"r": 100.4, "deep": 9.0, "face": 1.0, "floors": Vector2i(2, 4)},
	{"r": 76.6, "deep": 8.4, "face": -1.0, "floors": Vector2i(2, 4)},
	{"r": 55.6, "deep": 9.0, "face": 1.0, "floors": Vector2i(2, 3)},
]
static var _houses: Array = []

static func houses() -> Array:
	if not _houses.is_empty():
		return _houses
	var rng := RandomNumberGenerator.new()
	rng.seed = 1909
	var made := []
	for row in ROWS.size():
		var line: Dictionary = ROWS[row]
		var r: float = line["r"]
		var deep: float = line["deep"]
		for i in RING:
			var along := -r * TAU / 12.0 + ROAD_HALF + 1.4 # in metres of arc, from one avenue to the next
			var end := -along
			while along < end - 7.0:
				var wide := minf(rng.randf_range(8.6, 12.4), end - along)
				if end - along - wide < 7.0:
					wide = minf(end - along, 14.0)
				var a := bearing(i) + (along + wide * 0.5) / r
				var at := Vector2(sin(a), cos(a)) * r
				var uv := within(i, at.x, at.y)
				var alley := 0.35 if rng.randf() < 0.55 else rng.randf_range(2.8, 3.6)
				if _house_fits(i, row, uv, wide, deep):
					made.append([at, a + (0.0 if float(line["face"]) > 0.0 else PI), wide, deep, rng.randi_range((line["floors"] as Vector2i).x, (line["floors"] as Vector2i).y), rng.randi() % 6, i, row])
				along += wide + alley
	_houses = made
	return _houses


static func _house_fits(i: int, row: int, uv: Vector2, wide: float, deep: float) -> bool:
	var half := Vector2(deep, wide).length() * 0.5
	if uv.length() < SQUARE[i] + deep * 0.5 + 1.0 and row != 0:
		return false
	if in_the_way(i, uv.x, uv.y, half - 1.8):
		return false
	# What stands in the row along the edge behind each square: the station, the market's hall, the docks' towers.
	if row == 0 and OUT[i] > WALL and absf(uv.y) < ([64.0, 24.0, 0.0, 26.0, 26.0, 0.0][i] as float):
		return false
	if row == 2 and absf(uv.y) < DOWN_HALF + wide * 0.5 + 1.2: # the stair down
		return false
	if row == 3 and absf(uv.y) < UP_HALF + wide * 0.5 + 1.2 and not i in [WORKS, ACADEMY]:
		return false
	if row == 1 and has_canal(i) and absf(uv.y) < DOWN_HALF + wide * 0.5 + 0.8: # what the bridge leads to
		return false
	if i == AVENUE and row == 1 and uv.y < 0.0: # what the Lauds came down on
		return false
	# The halls each district is known by.
	var hall: Rect2 = HALLS[i]
	return not hall.grow_individual(deep * 0.5 + 0.6, wide * 0.5 + 0.6, deep * 0.5 + 0.6, wide * 0.5 + 0.6).has_point(uv)


## The ground each district's own building stands on (u, v from, and how far): what is solid of it is in MapTornada.
const HALLS: Array[Rect2] = [Rect2(20, -46, 9, 92), Rect2(12.5, -17, 13, 34), Rect2(-1, -28.5, 19, 15.5), Rect2(13, -19, 12, 38), Rect2(12.5, -18, 13, 36), Rect2(-1, 13, 19, 15.5)]


## Which of the six are neighbours, round the ring.
static func beside(i: int) -> Array[int]:
	return [(i + 1) % RING, (i + RING - 1) % RING]


# --- The railway that comes out of the sky -------------------------------------------------------------------------------

const RAIL_STEP := 1.0
static var _rail := PackedVector3Array()
static var _rail_long := 0.0

## The way of the Overture: out of the hole, down on trestles through the air, in under the arch and along the station.
static func rail() -> PackedVector3Array:
	if not _rail.is_empty():
		return _rail
	var at := func(out: float, along: float, y: float) -> Vector3:
		var p := place(AVENUE, out - OUT[AVENUE], along)
		return Vector3(p.x, y, p.y)
	var track := OUT[AVENUE] + TRACK_U
	var bend: Array = [at.call(PORTAL_OUT + 26.0, PORTAL_ALONG + 26.0, PORTAL_HIGH - 24.0), at.call(PORTAL_OUT - 40.0, PORTAL_ALONG - 8.0, PORTAL_HIGH - 34.0), at.call(track, PORTAL_ALONG + 38.0, 6.0), at.call(track, 62.0, 0.32)]
	var raw := PackedVector3Array()
	for k in 200:
		raw.append((bend[0] as Vector3).bezier_interpolate(bend[1], bend[2], bend[3], k / 200.0))
	raw.append(at.call(track, 62.0, 0.32))
	raw.append(at.call(track, -62.0, 0.32))
	# Even steps along it.
	var out := PackedVector3Array([raw[0]])
	var left := RAIL_STEP
	for k in raw.size() - 1:
		var a := raw[k]
		var c := raw[k + 1]
		var d := a.distance_to(c)
		while d >= left:
			a = a.move_toward(c, left)
			d -= left
			out.append(a)
			left = RAIL_STEP
		left -= d
	_rail = out
	_rail_long = (out.size() - 1) * RAIL_STEP
	return _rail


static func rail_long() -> float:
	rail()
	return _rail_long


## Where something this far along it stands, its front (+Z) the way it goes.
static func on_rail(s: float) -> Transform3D:
	var r := rail()
	var f := clampf(s / RAIL_STEP, 0.0, r.size() - 1.001)
	var k := int(f)
	var here := r[k].lerp(r[k + 1], f - k)
	var a := r[maxi(0, k - 2)]
	var c := r[mini(r.size() - 1, k + 3)]
	return Transform3D(Basis.looking_at(-(c - a).normalized(), Vector3.UP), here)


static func portal() -> Transform3D:
	var p := place(AVENUE, PORTAL_OUT - OUT[AVENUE], PORTAL_ALONG)
	var at := Vector3(p.x, PORTAL_HIGH, p.y)
	return Transform3D(Basis.looking_at(at * Vector3(1, 0.25, 1), Vector3.UP), at) # (its face to the city)
