class_name AlhoraLand
## Where everything is in Alhora (docs/ALHORA.md): a walled city on the desert's edge, laid out round two
## avenues and a square, with the palace of the water clock at its north end. The same places in both times:
## what stands on them is MapAlhora's, once as it was and once as the sand has left it. South is +Z.

const HALF := 96
const PLAY := 88.0
const NOW := 0
const THEN := 1

const SQUARE := Vector3(0, 0, 0)
const SQUARE_R := 15.0
const AVENUE := 4.5 # half as wide
const CITY := Vector2(62.0, 52.0) # the walls: how far east and west, and south
const NORTH := -44.0 # and the palace's front

## The houses: middle (x, z), size (x, z), how tall, and which way the front looks (0 south, 1 east, 2 north, 3 west).
const HOUSES := [
	[24.0, -10.0, 11.0, 10.0, 6.0, 0], [39.0, -11.0, 12.0, 11.0, 7.4, 0], [53.5, -10.0, 11.0, 10.0, 5.4, 0],
	[12.0, -24.0, 13.0, 12.0, 7.0, 3], [29.0, -26.0, 13.0, 12.0, 6.0, 0], [46.0, -27.0, 13.0, 12.0, 8.0, 0],
	[-12.0, -24.0, 13.0, 12.0, 6.4, 1], [-20.5, -10.0, 9.0, 10.0, 7.4, 0], [-30.0, -33.0, 12.0, 9.0, 7.0, 1], [-48.0, -33.0, 14.0, 10.0, 5.4, 0],
	[22.0, 11.5, 11.0, 12.0, 6.4, 2], [12.0, 26.0, 13.0, 12.0, 7.6, 3], [25.5, 27.0, 8.0, 12.0, 6.0, 1], [12.0, 41.0, 13.0, 11.0, 6.0, 3],
	[28.0, 41.0, 13.0, 11.0, 8.0, 2], [46.0, 39.0, 14.0, 13.0, 5.4, 2],
	[-24.0, 11.5, 13.0, 12.0, 7.0, 2], [-40.5, 11.5, 13.0, 12.0, 5.4, 2], [-55.0, 12.0, 9.0, 13.0, 7.0, 2], [-12.0, 26.0, 13.0, 12.0, 6.0, 1],
	[-28.5, 27.0, 13.0, 12.0, 8.0, 1], [-45.5, 28.0, 14.0, 12.0, 6.0, 1], [-12.0, 41.0, 13.0, 11.0, 7.4, 1], [-29.0, 42.0, 13.0, 11.0, 5.4, 2], [-47.0, 43.0, 13.0, 11.0, 6.4, 1]]
## Lanes the sand has shut: middle, reach (x, z), how high.
const HEAPS := [[31.4, -10.5, 2.4, 6.4, 2.6], [20.5, -26.0, 2.8, 6.8, 2.8], [-20.4, -24.0, 3.0, 7.2, 2.7], [19.6, 34.0, 3.4, 4.0, 2.4],
	[-32.2, 10.0, 2.6, 7.0, 2.8], [-20.2, 34.5, 3.2, 4.4, 2.5], [-37.4, 36.0, 3.4, 4.0, 2.6], [37.0, 30.5, 5.0, 2.8, 2.5]]

const WATER := Rect2(-55, -25, 27, 20) # the House of Water
const CARAVAN := Rect2(32, 5, 26, 22) # the caravanserai
const HALL := Rect2(-20, -78, 40, 34) # the palace of the clock
const HALL_MID := Vector3(0, 0, -61)
const CLOCK := Vector3(0, 0, -83) # its tower
const FACE_Y := 21.0
const FACE_R := 5.4
const CRYPTS := Vector3(0, 0, 66)
const MIRROR := Vector3(-10.5, 0, -10.5)
const WELL := Vector3(10.5, 0, 10.5)
const FIRE := Vector3(10.5, 0, -9.0)
## Where water runs, once the sluices are open.
const FOUNTAINS: Array[Vector3] = [Vector3(0, 0, 0), Vector3(0, 0, -37), Vector3(-41.5, 0, -15)]
const FOUNTAIN_R := 3.4

const SLUICES: Array[Vector3] = [Vector3(-51.5, 0, -21.5), Vector3(-31.5, 0, -21.5)]
const CHEST := Vector3(51.5, 0, 21.0)
const DOOR := Vector3(0, 0, 60.5) # of the crypts, where one stands to bar it
const LIGHTING := Vector3(-8.0, 0, -8.0) # where one stands to light the mirror
const START := Vector3(0, 0, 21)


# --- The land's rules (Terrain.shape, seen, paint) -----------------------------------------------------

static func height(x: float, z: float, n: float) -> float:
	var out := maxf(absf(x) / 1.02 - 4.0, maxf(z + 2.0, -z - 28.0)) # flat to the walls
	var edge := smoothstep(60.0, 78.0, out)
	var dunes := sin(x * 0.075 + sin(z * 0.05) * 1.6) * 1.5 + sin(z * 0.11 + x * 0.04 + 1.0) * 1.1 + 1.5 + n * 0.5
	var low := n * 0.05 * smoothstep(12.0, 30.0, Vector2(x, z).length())
	var mound := 5.2 * (1.0 - smoothstep(3.0, 13.0, Vector2(x, (z - 73.0) * 0.9).length()))
	# The way to the crypts' door stays level.
	edge *= smoothstep(5.0, 13.0, Vector2(x, maxf(0.0, z - 66.0) * 1.6).length()) if z > 40.0 else 1.0
	return low * (1.0 - edge) + dunes * edge + mound


static func seen(_x: float, _z: float, h: float) -> float:
	return h


static func colour(x: float, z: float, _h: float, fine: float, broad: float, steep: float) -> Color:
	var sand := Color(0.56, 0.42, 0.27).lerp(Color(0.66, 0.51, 0.34), fine * 0.8).lerp(Color(0.44, 0.32, 0.22), broad * 0.5)
	# Ripples across the wind.
	sand = sand.lerp(Color(0.4, 0.29, 0.2), 0.22 * pow(0.5 + 0.5 * sin(x * 0.9 + z * 0.35 + sin(z * 0.2) * 2.0), 3.0))
	if absf(x) < CITY.x and z > NORTH - 36.0 and z < CITY.y:
		sand = sand.lerp(Color(0.47, 0.4, 0.33), 0.35 + 0.25 * broad) # lime and dust, in the city
	return sand.lerp(Color(0.38, 0.27, 0.19), smoothstep(0.45, 0.8, steep))


static func in_rect(r: Rect2, p: Vector3, margin := 0.0) -> bool:
	return r.grow(margin).has_point(Vector2(p.x, p.z))


## The name of the part of the city a place is in.
static func quarter(p: Vector3) -> String:
	if in_rect(HALL, p, 3.0): return "the Palace"
	if in_rect(WATER, p, 3.0): return "the House of Water"
	if in_rect(CARAVAN, p, 3.0): return "the Caravanserai"
	if Vector2(p.x, p.z).length() < SQUARE_R + 2.0: return "the Square"
	if p.z > CITY.y: return "the Crypts"
	return ""
