class_name RodamonLand
## Where everything is on Rodamón (docs/RODAMON.md): the back of a beast that walks towards -Z, a walled town on it,
## a ledge of shell round the walls, a gallery hung low on each side by its middle leg, and, once it is alongside,
## the deck of the Chained One. The fort never moves: the land goes past below (RodamonRoad). Where nothing is
## written here there is nothing to stand on.

const FLOOR := 2.6
const GROUND := -24.0 # where its feet come down
const RIM := Vector2(25.0, 40.5) # the ledge's edge, from the middle
const FOOTING := Vector2(2.5, 2.5) # and how far past an edge the land still holds: it is told every 2 m
const NAMES := ["tail", "left", "right"]
const GATES: Array[Vector3] = [Vector3(0, FLOOR, 33), Vector3(-18, FLOOR, 2), Vector3(18, FLOOR, 2)]
const OUTS: Array[Vector3] = [Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)]
const HEART := Vector3(0, FLOOR, 0)

const LOW := -5.2 # the galleries' floor
const HALL := Vector2(27.6, 34.0) # they lie from here to here, out to each side
const HALL_HALF := 13.0 # level, before and behind the middle leg
const HALL_UP := 27.0 # and from there they climb to the ledge, towards the tail
const LANDING := 32.0

const TOP := FLOOR + Fort.WALL_H
const STAGE := Rect2(-6.4, -33.0, 12.8, 8.2) # the prow's, at the walls' height
const HORN := Vector3(3.4, TOP, -30.2)
const GONG := Vector3(-3.6, TOP, -30.2)
const TROUGH := Vector3(0, TOP, -31.4)
const STACKS: Array[Vector3] = [Vector3(9.6, FLOOR, 24.6), Vector3(-10.6, FLOOR, 25.4)] # the fodder

const LEGS: Array[Vector2] = [Vector2(-19.5, -25.0), Vector2(19.5, -25.0), Vector2(-24.4, 1.0), Vector2(24.4, 1.0), Vector2(-19.5, 27.0), Vector2(19.5, 27.0)]
const HARNESS := Vector3(28.4, LOW + 0.5, 4.6) # where a side's leg is hacked at: out, up, and towards the tail (and before it)

const OTHER := Vector3(66, 0, -6) # the middle of the Chained One, alongside on the right
const OTHER_RIM := Vector2(20.0, 33.0)
const PLANKS: Array[float] = [-26.0, -16.0] # its two planks, along the beast
const PLANK_HALF := 2.2
const PLANK := Vector2(20.0, 51.0) # from here to here
const CHAINS: Array[Vector3] = [Vector3(64, FLOOR, -31.5), Vector3(80.5, FLOOR, -4), Vector3(65, FLOOR, 19)]
const HALF := 90


static func outline() -> PackedVector2Array: # the walls' corners, the outside to one's left going round
	return PackedVector2Array([Vector2(-6, 33), Vector2(6, 33), Vector2(14, 26), Vector2(18, 14), Vector2(18, -14), Vector2(14, -26),
		Vector2(6, -33), Vector2(-6, -33), Vector2(-14, -26), Vector2(-18, -14), Vector2(-18, 14), Vector2(-14, 26)])


## How far out a place is in a rounded oblong: 1 at its edge.
static func out_in(p: Vector2, size: Vector2) -> float:
	return pow(pow(absf(p.x) / size.x, 2.6) + pow(absf(p.y) / size.y, 2.6), 1.0 / 2.6)


## A place on that edge, by bearing (0 is the tail, +Z), and `off` metres out from it.
static func rim(a: float, off := 0.0, size := RIM) -> Vector3:
	var d := Vector2(sin(a), cos(a))
	var p := d / out_in(d, size)
	var n := Vector2(signf(p.x) * pow(absf(p.x) / size.x, 1.6) / size.x, signf(p.y) * pow(absf(p.y) / size.y, 1.6) / size.y).normalized()
	p += n * off
	return Vector3(p.x, 0, p.y)


const RAIL := 0.5 # how far in from the edge the ledge's rail stands


## Where that rail is open: at the head of each gallery's stair, at the tail's ladder and at the two planks.
static func rail_open(p: Vector3) -> bool:
	if absf(p.x) > 17.0 and p.z > 26.2 and p.z < 32.4 or absf(p.x) < 4.2 and p.z > 30.0:
		return true
	return p.x > 0.0 and minf(absf(p.z - PLANKS[0]), absf(p.z - PLANKS[1])) < 2.5


## Past the rail, or against it: half a metre to stand on, and no way on from there but over the rail or the edge. On
## the other deck, outside its stakes or against them, but where the planks come in.
static func past_rail(p: Vector3) -> bool:
	if on_other(p.x, p.z):
		if p.x < OTHER.x and minf(absf(p.z - PLANKS[0]), absf(p.z - PLANKS[1])) < PLANK_HALF - 0.5:
			return false
		var within := PackedVector2Array()
		for q in RodamonFort.outline():
			within.append(q * Vector2(0.93, 0.95))
		return not Geometry2D.is_point_in_polygon(Vector2(p.x - OTHER.x, p.z - OTHER.z), within)
	return out_in(Vector2(p.x, p.z), RIM - Vector2.ONE * (RAIL + 0.45)) > 1.0 and out_in(Vector2(p.x, p.z), RIM + FOOTING) < 1.05 and not rail_open(p)


## Whether there is something under one here. The land is told every two metres, so it is level a little further out
## than the shell one sees: there is nothing there, and whoever steps on it goes over (RodamonWalk).
static func holds(p: Vector3) -> bool:
	if out_in(Vector2(p.x, p.z), RIM + Vector2.ONE * 0.35) < 1.0 or on_plank(p.x, p.z):
		return true
	if out_in(Vector2(p.x - OTHER.x, p.z - OTHER.z), OTHER_RIM + Vector2.ONE * 0.35) < 1.0:
		return true
	var out := absf(p.x)
	return out < HALL.y + 0.6 and not is_nan(hall_at(p.z)) and (out > HALL.x - 0.3 or out > 17.0 and p.z > 26.0)


## The way off, from a place past an edge.
static func outward(p: Vector3) -> Vector3:
	var from := OTHER if on_other(p.x, p.z) else Vector3.ZERO
	var size := OTHER_RIM if from != Vector3.ZERO else RIM
	return Vector3((p.x - from.x) / (size.x * size.x), 0.0, (p.z - from.z) / (size.y * size.y)).normalized()


## The gallery's floor at this distance along the beast, or NAN past its ends.
static func hall_at(z: float) -> float:
	if z < -HALL_HALF or z > LANDING:
		return NAN
	return lerpf(LOW, FLOOR, clampf((z - HALL_HALF) / (HALL_UP - HALL_HALF), 0.0, 1.0))


static func on_plank(x: float, z: float) -> bool:
	return x > PLANK.x and x < PLANK.y and minf(absf(z - PLANKS[0]), absf(z - PLANKS[1])) < PLANK_HALF


static func on_other(x: float, z: float) -> bool:
	return out_in(Vector2(x - OTHER.x, z - OTHER.z), OTHER_RIM + FOOTING) < 1.0


static func height(x: float, z: float, n: float) -> float:
	var e := out_in(Vector2(x, z), RIM + FOOTING)
	if e < 1.0:
		return FLOOR + n * 0.09 * smoothstep(0.1, 0.3, e) * (1.0 - smoothstep(0.5, 0.6, e))
	var out := absf(x)
	if out < HALL.y + 0.6 and out > 18.0:
		var low := hall_at(z)
		if not is_nan(low):
			return low
	if on_plank(x, z) or on_other(x, z):
		return FLOOR
	return Terrain.VOID_Y


## Drawn only where it is the beast's own back: planks, gallery and the other deck have floors of their own.
static func seen(x: float, z: float, h: float) -> float:
	return h if out_in(Vector2(x, z), RIM) < 1.02 else Terrain.VOID_Y


static func colour(x: float, z: float, _h: float, fine: float, broad: float, _steep: float) -> Color:
	var e := out_in(Vector2(x, z), RIM)
	var moss := Color(0.2, 0.27, 0.13).lerp(Color(0.31, 0.36, 0.16), fine).lerp(Color(0.33, 0.29, 0.19), broad * 0.55)
	var trodden := Color(0.37, 0.3, 0.2)
	var town := clampf(1.55 - minf(absf(x), absf(z - 2.0) * 0.8) / 4.4, 0.0, 0.85) * (1.0 - smoothstep(0.62, 0.72, e))
	var shell := Color(0.36, 0.29, 0.2).lerp(Color(0.24, 0.27, 0.14), fine)
	return moss.lerp(trodden, town * (0.55 + 0.45 * fine)).lerp(shell, smoothstep(0.74, 0.86, e) * 0.75)


## Which side of the beast a place is on: 0 the left (-X), 1 the right.
static func side_of(p: Vector3) -> int:
	return 0 if p.x < 0.0 else 1


static func void_at(p: Vector3) -> bool:
	return is_equal_approx(height(p.x, p.z, 0.0), Terrain.VOID_Y)


## The nearest place on the ledge to this one, a little in from its edge.
static func back_on(p: Vector3) -> Vector3:
	if on_other(p.x, p.z) or p.x > 46.0:
		var d := Vector2(p.x - OTHER.x, p.z - OTHER.z)
		return OTHER + rim(atan2(d.x, d.y), -3.0, OTHER_RIM) + Vector3.UP * FLOOR
	return rim(atan2(p.x, p.z), -2.6) + Vector3.UP * FLOOR
