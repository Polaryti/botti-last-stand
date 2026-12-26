@tool
class_name Grain
extends RefCounted
## What each face of a building is made of, and which way it runs (DEC-055). It is written in the alpha of the
## face's colour, which nothing solid uses: the kind in the three high bits, and in the five low ones the way of
## the wood, a turn of half a circle in 32 steps, against the frame every face has of its own (frame_u, frame_v;
## still.gdshaderinc has the same). 255, a plain colour, is a face without grain. The pictures are
## tools/make_wall_grain.py's.
##
## A builder need not say anything: a face's colour tells wood, stone and plaster apart (of), and its size a wall of
## blocks from one hewn stone (LowPoly). What the colour cannot tell is said with LowPoly.stuff.

## ROCK is stone as it grew, drawn larger; IRON is a guess at a colour, and has no grain unless a builder reads it
## as something else (LowPoly.reads). LIT is glass with a light behind it, seen where it is night on Endins (InnerSun).
## LEAF has none either, and moves in the wind.
enum {NONE, PLASTER, STONE, BLOCKS, WOOD, BOARDS, SHINGLES, BRICK, ROCK, IRON, LIT, LEAF, PLAIN = -1}

const LEVEL := 0.98 # a face as level as this has the world's own axes for its frame

## Metals share their hue with wood and with pale stone: green and blue against red.
const METALS := [Vector2(0.694, 0.278), Vector2(0.667, 0.286), Vector2(0.756, 0.329), Vector2(0.72, 0.3), Vector2(0.69, 0.345), Vector2(0.556, 0.306),
	Vector2(0.711, 0.244), Vector2(0.633, 0.233), Vector2(0.791, 0.326), Vector2(0.769, 0.333), Vector2(0.769, 0.308), Vector2(0.705, 0.256), Vector2(0.659, 0.295), Vector2(0.889, 0.489)]

## Stone that would pass for plaster or wood: Campanara's ashlar, Fontanova's limestone and its ochre.
const STONES := [Vector2(0.892, 0.716), Vector2(0.875, 0.6625), Vector2(0.891, 0.745), Vector2(0.946, 0.838), Vector2(0.806, 0.581), Vector2(0.787, 0.574), Vector2(0.873, 0.727)]

## Earth, that would pass for wood: Alhora's ochre, clay and sand, terracotta; and brick.
const EARTHS := [Vector2(0.691, 0.4), Vector2(0.5, 0.302), Vector2(0.767, 0.5), Vector2(0.738, 0.476), Vector2(0.515, 0.303)]
const BRICKS := [Vector2(0.491, 0.327), Vector2(0.472, 0.306)]

static var _known := {}


## What a colour is taken for: wood, stone, plaster, or nothing (leaves, metal, cloth, glass, light).
static func of(col: Color) -> int:
	var known: Variant = _known.get(col)
	if known != null:
		return known
	var kind := _guess(col)
	if _known.size() > 6000:
		_known.clear()
	_known[col] = kind
	return kind


static func _guess(col: Color) -> int:
	var v := maxf(col.r, maxf(col.g, col.b))
	if col.a < 1.0 or v < 0.1 or v > 0.93:
		return NONE
	var s := 1.0 - minf(col.r, minf(col.g, col.b)) / v
	if v < 0.265 and s < 0.24 and col.b > col.r:
		return IRON
	if s < 0.3 and v < 0.64:
		return PLASTER if s >= 0.24 and v > 0.55 and col.r > col.b else STONE if s < 0.24 or col.b > col.r or s < 0.27 and v > 0.35 else WOOD if col.r > col.g and v < 0.5 else STONE
	if col.r < col.g or col.g < col.b * 0.92 or col.r <= col.b:
		return PLASTER if s < 0.1 else NONE # (greens, blues, purples)
	var hue := Vector2(col.g, col.b) / col.r
	if _near(hue, STONES):
		return STONE
	if s > 0.4:
		if _near(hue, METALS):
			return NONE
		if _near(hue, BRICKS):
			return BRICK
		if _near(hue, EARTHS):
			return PLASTER
	if s > 0.68 and v > 0.5:
		return NONE
	if v < 0.6 and s >= 0.27:
		return WOOD if hue.x > 0.44 else NONE
	return PLASTER if s < 0.55 else NONE


static func _near(hue: Vector2, those: Array) -> bool:
	for m: Vector2 in those:
		if absf(hue.x - m.x) < 0.0125 and absf(hue.y - m.y) < 0.0125:
			return true
	return false


static func frame_u(n: Vector3) -> Vector3:
	return Vector3.RIGHT if absf(n.y) > LEVEL else Vector3(n.z, 0, -n.x).normalized()


static func frame_v(n: Vector3, u: Vector3) -> Vector3:
	return Vector3.BACK if absf(n.y) > LEVEL else n.cross(u)


## The alpha of a face of this kind facing `n`, its wood running along `way`.
static func code(kind: int, n := Vector3.ZERO, way := Vector3.ZERO) -> float:
	if kind <= NONE or kind == IRON:
		return 1.0
	if kind == LIT:
		return 16.0 / 255.0
	if kind == LEAF:
		return 17.0 / 255.0
	if kind == ROCK:
		return (STONE * 32 + 1) / 255.0
	var turn := 0
	if kind == WOOD or kind == BOARDS:
		var u := frame_u(n)
		var angle := atan2(way.dot(frame_v(n, u)), way.dot(u))
		turn = posmod(roundi(angle / PI * 32.0), 32)
	return (kind * 32 + turn) / 255.0


## The way a triangle's wood runs: its second longest side, the longest being where its four corners were cut in two.
static func way_of(a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var sides: Array[Vector3] = [b - a, c - b, a - c]
	var longs := [sides[0].length_squared(), sides[1].length_squared(), sides[2].length_squared()]
	var most := 0 if longs[0] >= longs[1] and longs[0] >= longs[2] else 1 if longs[1] >= longs[2] else 2
	var x := (most + 1) % 3
	var y := (most + 2) % 3
	return sides[x] if longs[x] >= longs[y] else sides[y]
