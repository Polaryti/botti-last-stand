class_name GelmarLand
## Where everything is on Gelmar (docs/GELMAR.md): a star-shaped fort on a rock in a frozen sea. Everything is
## told from the fort's middle, by bearing (0 is south, +Z, turning towards +X) and distance. The three gates
## face GATES; the arrowheads of the star, and the ridges of broken ice that part the fields, stand between.

const GATES: Array[float] = [0.0, TAU / 3.0, TAU * 2.0 / 3.0]
const NAMES := ["south", "east", "west"]
const CURTAIN := 27.0 # from the middle to the wall with the gate
const CURTAIN_HALF := 13.5
const NECK_TURN := 0.62 # radians from the gate's bearing to the star's inner corner on each side
const NECK_FAR := 34.0
const TIP_FAR := 47.0
const FLOOR := 2.6 # the rock's height; the ice is at 0
const ROCK := 52.0 # to here the rock is level, and by SHORE it is down at the ice
const SHORE := 60.0
const FIELD_NEAR := 61.0 # a field of ice, from here
const FIELD_FAR := 88.0 # to here
const RIDGE_NEAR := 49.0
const RIDGE_FAR := 91.0 # past it, and before the old fleets, whoever goes round to another gate has 20 m of ice
const RIDGE_HALF := 3.4
const MUSTER := Vector2(95.0, 107.0) # where the armies gather
const HALF := 116.0
const DOOR := -9.4 # along the curtain, from its gate, the small door
const DECK := Vector2(8.4, 5.6) # the gun deck over a gate: along the wall, and how deep it goes back from it


static func way(bearing: float) -> Vector3:
	return Vector3(sin(bearing), 0, cos(bearing))


static func side(bearing: float) -> Vector3:
	return Vector3(cos(bearing), 0, -sin(bearing))


static func at(bearing: float, far: float, y := 0.0) -> Vector3:
	return way(bearing) * far + Vector3.UP * y


## A place told from a gate: `out` from the middle, `along` the wall to its right.
static func by_gate(gate: int, out: float, along: float, y := FLOOR) -> Vector3:
	return way(GATES[gate]) * out + side(GATES[gate]) * along + Vector3.UP * y


static func bearing_of(p: Vector3) -> float:
	return fposmod(atan2(p.x, p.z), TAU)


## The walls' corners, anticlockwise seen from the south: for each gate its curtain, then the arrowhead after it.
static func outline() -> PackedVector2Array:
	var out := PackedVector2Array()
	for g in 3:
		var a := GATES[g]
		for p: Vector3 in [by_gate(g, CURTAIN, -CURTAIN_HALF), by_gate(g, CURTAIN, CURTAIN_HALF), at(a + NECK_TURN, NECK_FAR), at(a + PI / 3.0, TIP_FAR), at(a + PI * 2.0 / 3.0 - NECK_TURN, NECK_FAR)]:
			out.append(Vector2(p.x, p.z))
	return out


## Which gate's third of the sea a place is in.
static func third(p: Vector3) -> int:
	return posmod(roundi(bearing_of(p) / (TAU / 3.0)), 3)


## Which field of ice a place is on, or -1.
static func field_at(p: Vector3, margin := 0.0) -> int:
	var far := Vector2(p.x, p.z).length()
	if far < FIELD_NEAR + margin or far > FIELD_FAR - margin:
		return -1
	return third(p)


## Where the star's splinter burns.
const HEART := Vector3(0, FLOOR, 0)


## The ridges between the fields: along these bearings.
static func ridge(n: int) -> float:
	return GATES[n] + PI / 3.0


## Where a longship comes to the wall (n of 6): on each side of each arrowhead, against its long face.
static func berth(n: int) -> Dictionary:
	var g := n / 2
	var right := n % 2 == 0
	var a := GATES[g]
	var neck := at(a + (NECK_TURN if right else -NECK_TURN), NECK_FAR, FLOOR)
	var tip := at(a + (PI / 3.0 if right else -PI / 3.0), TIP_FAR, FLOOR)
	var mid := neck.lerp(tip, 0.42)
	var along := (tip - neck).normalized()
	var out := along.cross(Vector3.UP)
	if out.dot(way(a)) < 0.0:
		out = -out
	return {"gate": g, "wall": mid, "out": out, "along": along}


## Whether a place is in the way of something `wide` across: of a ship from its field to its berth, or of the riders'
## round before a gate.
static func in_a_lane(p: Vector3, wide: float) -> bool:
	var at := Vector2(p.x, p.z)
	for n in 6:
		var b := berth(n)
		var stop: Vector3 = (b["wall"] as Vector3) + (b["out"] as Vector3) * 4.0
		var mid := GelmarLand.at(GATES[b["gate"]] + (0.6 if n % 2 == 0 else -0.6), 74.0)
		if Geometry2D.get_closest_point_to_segment(at, Vector2(stop.x, stop.z), Vector2(mid.x, mid.z)).distance_to(at) < wide:
			return true
	for g in 3:
		var own := Vector2(p.dot(side(GATES[g])), p.dot(way(GATES[g])))
		if own.y > 0.0 and absf(own.x) < 11.0 + wide * 0.6:
			return true
	return false


## Where one stands to fire the gun over a gate.
static func gun(g: int) -> Vector3:
	return by_gate(g, CURTAIN - 2.6, 0.0, FLOOR + Fort.WALL_H)


# --- The land's rules (Terrain.shape, seen, paint) -----------------------------------------------------

static func height(x: float, z: float, n: float) -> float:
	var far := Vector2(x, z).length()
	if far >= SHORE:
		return 0.0
	var rough := n * 0.55 * smoothstep(48.0, 52.0, far) * (1.0 - smoothstep(56.0, SHORE, far))
	return FLOOR * (1.0 - smoothstep(ROCK, SHORE - 0.5, far)) + rough


## Under the ice the sea's floor is drawn, far down, where a field can open.
static func seen(x: float, z: float, h: float) -> float:
	var far := Vector2(x, z).length()
	if far < SHORE:
		return h
	return -3.2 if far > FIELD_NEAR - 1.0 and far < FIELD_FAR + 1.0 else -0.25


static func colour(x: float, z: float, _h: float, fine: float, broad: float, steep: float) -> Color:
	var far := Vector2(x, z).length()
	var snow := Color(0.56, 0.61, 0.71).lerp(Color(0.66, 0.71, 0.79), fine * 0.7).lerp(Color(0.47, 0.54, 0.66), broad * 0.45)
	if far < 40.0:
		snow = snow.lerp(Color(0.42, 0.4, 0.41), clampf(1.25 - far / 34.0, 0.0, 0.75) * (0.55 + 0.45 * fine)) # trodden, and warm by the splinter
	if far > SHORE + 3.0:
		return Color(0.03, 0.07, 0.11)
	return snow.lerp(Color(0.3, 0.33, 0.4), smoothstep(0.3, 0.6, steep))
