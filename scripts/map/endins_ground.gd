@tool
class_name EndinsGround
extends MapAstra
## What all of Endins shares (docs/ENDINS.md): the dry walls of its terraces, the walls that hold up each region's level,
## stairs, roads, the aqueduct where the land ends, and the houses, trees and lamps its regions are made of (MapEndins).
## Places are said as everywhere in EndinsLand: u metres out from the middle of a region's level, v along the ring.

const LIME := Color(0.955, 0.93, 0.88)
const LIME_SHADE := Color(0.7, 0.66, 0.58)
const TILE := Color(0.13, 0.34, 0.6)
const TILE_PALE := Color(0.3, 0.55, 0.74)
const DRY := Color(0.55, 0.45, 0.32)
const DRY_DARK := Color(0.4, 0.32, 0.225)
const WARM := Color(1.0, 0.72, 0.36)
const BRASS := Color(0.78, 0.55, 0.22)
const OAK := Color(0.34, 0.225, 0.14)
const OAK_DARK := Color(0.21, 0.135, 0.085)
const IRON := Color(0.18, 0.18, 0.21)
const ROOF := Color(0.62, 0.31, 0.19)
const CLAY := Color(0.66, 0.36, 0.22)
const CLOTHS := [Color(0.72, 0.24, 0.16), Color(0.86, 0.62, 0.2), Color(0.16, 0.36, 0.56), Color(0.86, 0.82, 0.7)]

var _taken: Array[Vector3] = [] # what stands on the level being built already: u, v, how wide


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = EndinsLand.height
	t.seen = EndinsLand.seen
	t.paint = EndinsLand.colour


func _begin(i: int) -> void:
	_r = i
	_taken.clear()
	var c := EndinsLand.centre(i)
	var a := EndinsLand.bearing(i) if i != EndinsLand.CAPITAL else 0.0
	var z := Vector3(sin(a), 0, cos(a))
	_f = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(c.x, EndinsLand.level(i), c.y))


# --- Setting things down ----------------------------------------------------------------------------------

## A mesh of its own standing at (u, v) on the region's level, its front (+Z) turned from "outwards" by `turn`.
func _stand(b: MapBuilder, u: float, v: float, turn := 0.0, up := 0.0) -> LowPoly:
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, turn), _p(b, u, v, up))
	return b.mesh()


## The same, sharing the mesh of its square: for small things.
func _small(b: MapBuilder, u: float, v: float, turn := 0.0, up := 0.0) -> LowPoly:
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, turn), _p(b, u, v, up))
	return _fine(b)


## What is seen from near: shutters, the ribs of a roof, flags, jars. The whole bowl is in sight from anywhere in it, so
## the small of it is kept in meshes of its own, one a square, that are not drawn from the far side (StaticBatch, TILL).
const DETAIL_SIGHT: Array[float] = [60.0, 85.0, 130.0] # by Game.quality
var _details := {}

func _fine(b: MapBuilder) -> LowPoly:
	var key := Vector2i(floori(b.xf.origin.x / 24.0), floori(b.xf.origin.z / 24.0))
	if not _details.has(key):
		_details[key] = LowPoly.built()
	(_details[key] as LowPoly).base = b.xf
	return _details[key]


func _lay_details(b: MapBuilder) -> void:
	b.xf = Transform3D.IDENTITY
	for key: Vector2i in _details:
		b.add(_details[key]).set_meta(StaticBatch.TILL, DETAIL_SIGHT[clampi(Game.quality, 0, 2)])
	_details.clear()


func _done(b: MapBuilder, l: LowPoly) -> void:
	b.add(l)
	b.xf = Transform3D.IDENTITY


func _free(u: float, v: float, wide: float) -> bool:
	if EndinsLand.in_the_way(_r, u, v, wide) or Vector2(u, v).length() > EndinsLand.LEVEL - 1.0 - wide * 0.6:
		return false
	return not _taken.any(func(t: Vector3) -> bool: return Vector2(t.x - u, t.y - v).length() < t.z + wide)


func _take(u: float, v: float, wide: float) -> void:
	_taken.append(Vector3(u, v, wide))


## How far out the terrace `k` begins (part 0) and its wall starts to rise (part 1), at a bearing.
static func ring(k: int, a: float, part := 0.0) -> float:
	var up := (k + part * EndinsLand.RISE) * EndinsLand.STEP + EndinsLand.SINK
	return sqrt(EndinsLand.RADIUS * EndinsLand.RADIUS - pow(EndinsLand.RADIUS - up, 2.0)) - EndinsLand.warp(a)


## Whether a place of the high or low terraces is only that: no level, stair, ramp or road, and its ground flat.
func _on_tread(x: float, z: float, room: float) -> bool:
	if EndinsLand.off_road(x, z) < EndinsLand.ROAD_HALF + room:
		return false
	var i := EndinsLand.sector(x, z)
	var at := EndinsLand.within(i, x, z)
	if at.length() < EndinsLand.LEVEL + 4.0 + room or EndinsLand.in_the_way(i, at.x, at.y, room):
		return false
	var h := EndinsLand.height(x, z, 0.0)
	for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		if absf(EndinsLand.height(x + d.x * room, z + d.y * room, 0.0) - h) > 0.35:
			return false
	return true


func _lamp(b: MapBuilder, at: Vector3, energy := 2.2, reach := 9.0, halo := 1.3) -> void:
	b.w.add_lamp(at, WARM, energy, reach, 1.3)
	if halo > 0.0:
		b.w.add_glow(at, WARM, halo, 90.0)


## A lamp on a post of iron, its glass a small sun under a lid.
func _post_lamp(b: MapBuilder, u: float, v: float, turn := 0.0) -> void:
	var l := _small(b, u, v, turn)
	l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.35, 0), 0.26, 0.2, 8, LIME_SHADE)
	l.prism(Vector3(0, 0.3, 0), Vector3(0, 2.9, 0), 0.07, 0.05, 6, IRON)
	l.prism(Vector3(0, 2.9, 0), Vector3(0, 3.0, 0), 0.2, 0.2, 8, BRASS)
	l.stuff = Grain.LIT
	l.ovoid(Vector3(0, 3.24, 0), Vector3.ONE * 0.21, Color(1.0, 0.84, 0.5), WARM, 5, 8)
	l.stuff = Grain.PLAIN
	for k in 5: # the lid over it, half shut, as over theirs
		var a0 := PI * k / 5.0
		var a1 := PI * (k + 1) / 5.0
		l.prism(Vector3(cos(a0) * 0.27, 3.24 + sin(a0) * 0.27, -0.03), Vector3(cos(a1) * 0.27, 3.24 + sin(a1) * 0.27, -0.03), 0.045, 0.045, 5, BRASS)
	b.collider(Vector3(0, 1.4, 0), Vector3(0.24, 2.8, 0.24))
	_lamp(b, b.xf * Vector3(0, 3.24, 0))
	b.xf = Transform3D.IDENTITY


## A tree of Fontanova's kinds (FontaFlora), so many metres tall, where it may stand.
func _tree(b: MapBuilder, at: Vector3, kind: String, tall: float) -> void:
	b.xf = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), at)
	FontaFlora.tree(b, kind, tall)
	b.xf = Transform3D.IDENTITY


func _herb(b: MapBuilder, at: Vector3, kind: String) -> void:
	b.xf = Transform3D(Basis.IDENTITY, at)
	var l := FontaFlora.herb_cell(b)
	l.base = Transform3D.IDENTITY
	l.plant_root = at
	FontaFlora.herb(l, kind, at, _rng)
	b.xf = Transform3D.IDENTITY


# --- The walls of the terraces ----------------------------------------------------------------------------

const THICK := 3.0 # of a terrace's wall and the slabs on it: over all of the slope the land makes of a step

## One length of dry wall from `a` to `c` (its foot), so high at each end, its face towards `out`: laid in courses, with
## through-stones standing out of it, slabs over it that one walks on, and here and there something growing.
func _dry_wall(b: MapBuilder, a: Vector3, c: Vector3, ha: float, hc: float, out: Vector3, tone: Color, thick := THICK) -> void:
	var mid := (a + c) * 0.5
	b.xf = Transform3D(Basis.IDENTITY, mid)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	var lean := out * 0.22
	var a1 := a + Vector3.UP * ha - lean
	var c1 := c + Vector3.UP * hc - lean
	var under := mid - out * 8.0
	var foot := Vector3.DOWN * 0.7
	var way := (c - a).normalized()
	l.stuff = Grain.BLOCKS
	l._tri(a + foot, c + foot, c1, under, tone)
	l._tri(a + foot, c1, a1, under, tone)
	l.stuff = Grain.PLAIN
	var long := a.distance_to(c)
	var along := (c1 - a1).normalized()
	var turn := Basis(along, along.cross(out).normalized() * signf(along.cross(out).y), Vector3.ZERO)
	turn.z = turn.x.cross(turn.y)
	# Over it, flags one walks on, set deep enough that no daylight shows under them where the ground dips.
	var over := (a1 + c1) * 0.5
	var half := along * (a1.distance_to(c1) * 0.5 + 0.03)
	l.stuff = Grain.BLOCKS
	_shelf(l, over + turn.y * 0.05, half, out * 0.1, out * (0.2 - thick), 0.74, DRY.lightened(0.02 + 0.07 * _rng.randf()), under)
	l.stuff = Grain.PLAIN
	_shelf(l, over + turn.y * 0.15, half, out * 0.17, out * -0.5, 0.2, DRY.lightened(0.14 + 0.08 * _rng.randf()), under) # and its coping
	var tall := maxf(ha, hc)
	b.w.add_collider_xf(Transform3D(turn, (a1 + c1) * 0.5 - out * (thick * 0.5 - 0.2) - turn.y * (tall * 0.5 - 0.05)), Vector3(a1.distance_to(c1) + 0.1, tall, thick))
	# To whoever finds their way it is a line along its face: what is behind that is ground to walk on.
	var flat := Vector3(way.x, 0, way.z).normalized()
	b.w.grid.block_turned(Transform3D(Basis(flat, Vector3.UP, flat.cross(Vector3.UP)), mid - out * 0.4), Vector3(long, 1.0, 0.4))
	if _rng.randf() < 0.45:
		var at := a.lerp(c, _rng.randf_range(0.2, 0.8)) + Vector3.UP * ha * _rng.randf_range(0.2, 0.7) - lean * 0.4
		l.turned_box(at, Vector3(_rng.randf_range(0.4, 0.8), 0.2, 0.5), DRY.lightened(0.05), Basis(way, Vector3.UP, way.cross(Vector3.UP)))
	if _rng.randf() < 0.16 and long > 2.0:
		_herb(b, a.lerp(c, _rng.randf()) + Vector3.UP * (ha + 0.15) - out * 0.4, ["rosemary", "lentisk", "thyme", "rockrose"][_rng.randi() % 4])


## The faces of a slab that are ever seen: its top, its two long edges, and what overhangs the wall from below.
func _shelf(l: LowPoly, mid: Vector3, half: Vector3, front: Vector3, back: Vector3, deep: float, col: Color, under: Vector3) -> void:
	var down := Vector3.DOWN * deep
	for f: Array in [[mid + front, mid + back, col], [mid + front, mid + front + down, col.darkened(0.06)], [mid + back, mid + back + down, col.darkened(0.06)]]:
		var from := under if f[0] == mid + front else mid - Vector3.UP * 4.0 + (front - back) * 6.0
		l._tri(f[0] - half, f[0] + half, f[1] + half, from, f[2])
		l._tri(f[0] - half, f[1] + half, f[1] - half, from, f[2])


## Whether a place is on one of the stairs up to the high terraces, or before its top: no wall crosses those.
func _on_stair(at: Vector3) -> bool:
	var i := EndinsLand.sector(at.x, at.z)
	var uv := EndinsLand.within(i, at.x, at.z)
	var s: Array = EndinsLand.STAIRS[i]
	return uv.distance_to(Geometry2D.get_closest_point_to_segment(uv, s[0], (s[0] as Vector2).lerp(s[1], 1.12))) < EndinsLand.STAIR_HALF + 0.3


func _terrace_walls(b: MapBuilder) -> void:
	for k in 10:
		var n := int(TAU * ring(k, 0.0, 1.0) / 4.2)
		var foot: Array[Vector3] = []
		var tall := PackedFloat32Array()
		for i in n:
			var a := TAU * i / n
			var way := Vector3(sin(a), 0, cos(a))
			var at := way * (ring(k, a, 1.0) - 1.15)
			var low := EndinsLand.height(at.x - way.x * 0.5, at.z - way.z * 0.5, 0.0)
			var top := way * (ring(k + 1, a) + 0.6)
			tall.append(EndinsLand.height(top.x, top.z, 0.0) - low)
			foot.append(Vector3(at.x, low, at.z))
		for i in n:
			var j := (i + 1) % n
			var mid := (foot[i] + foot[j]) * 0.5
			if minf(tall[i], tall[j]) < 1.3 or absf(foot[i].y - foot[j].y) > 1.2 or absf(tall[i] - tall[j]) > 1.6:
				continue
			var at := EndinsLand.within(EndinsLand.sector(mid.x, mid.z), mid.x, mid.z)
			if at.length() < EndinsLand.LEVEL + 2.2 or _on_stair(foot[i]) or _on_stair(foot[j]) or _on_stair(mid):
				continue
			_dry_wall(b, foot[i], foot[j], tall[i], tall[j], -Vector3(mid.x, 0, mid.z).normalized(), DRY.lerp(DRY_DARK, _rng.randf() * 0.6))


## Where a region's level was cut into the terraces: above it a tall wall of blind arches, below it one that holds it up.
func _level_walls(b: MapBuilder, i: int) -> void:
	_begin(i)
	const N := 46
	var g := EndinsLand.level(i)
	var foot: Array[Vector3] = []
	var tall := PackedFloat32Array()
	var c := _f.origin
	for k in N:
		var a := TAU * k / N
		var wob := 1.6 * sin(a * 5.0 + i) + 1.1 * sin(a * 9.0 + i * 2.0)
		var way := (_f.basis * Vector3(sin(a), 0, cos(a))) # (within() is (u, v): its angle is from +u towards +v)
		var r0 := EndinsLand.LEVEL - wob
		var out := c + way * (r0 + 1.9)
		var h := EndinsLand.height(out.x, out.z, 0.0) - g
		var at := c + way * (r0 + (-1.0 if h > 0.0 else 2.2))
		foot.append(Vector3(at.x, g if h > 0.0 else g + h, at.z))
		tall.append(h)
	var open_pier := false # the last arch has nothing under its other end yet
	for k in N:
		var j := (k + 1) % N
		var stood := open_pier
		if open_pier:
			_pier(b, foot[k], tall[k], (foot[k] - foot[k - 1]).normalized())
			open_pier = false
		# Where it runs out, or the land beside it steps up a terrace, it is finished low rather than left open.
		if signf(tall[k]) != signf(tall[j]) or maxf(absf(tall[k]), absf(tall[j])) < 0.9 or absf(tall[k] - tall[j]) > 5.0:
			continue
		var mid := (foot[k] + foot[j]) * 0.5
		var out := Vector3(c.x - mid.x, 0, c.z - mid.z).normalized() * signf(tall[k])
		var uv := EndinsLand.within(i, mid.x, mid.z)
		var s: Array = EndinsLand.STAIRS[i]
		if uv.distance_to(Geometry2D.get_closest_point_to_segment(uv, s[0], s[1])) < EndinsLand.STAIR_HALF + 1.6 or (uv.x < -EndinsLand.DOWN + 6.0 and absf(uv.y) < 4.4):
			continue
		_dry_wall(b, foot[k], foot[j], absf(tall[k]), absf(tall[j]), out, LIME_SHADE.lerp(DRY, 0.35 + 0.3 * _rng.randf()))
		if tall[k] < 5.0:
			continue
		# A blind arch between two buttresses in each length of the tall ones.
		var way := (foot[j] - foot[k]).normalized()
		var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		b.xf = Transform3D(Basis.IDENTITY, mid)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		var high := minf(tall[k], tall[j])
		if not stood:
			_pier(b, foot[k], high, way)
		b.xf = Transform3D(Basis.IDENTITY, mid)
		l = b.cell()
		l.base = Transform3D.IDENTITY
		open_pier = true
		var wide := foot[k].distance_to(foot[j]) - 0.9
		var spring := minf(high - wide * 0.5 - 1.1, 3.4)
		for q in 6:
			var t0 := PI * q / 6.0
			var t1 := PI * (q + 1) / 6.0
			l.prism(mid + way * cos(t0) * wide * 0.5 + Vector3.UP * (spring + sin(t0) * wide * 0.5) + out * 0.1, mid + way * cos(t1) * wide * 0.5 + Vector3.UP * (spring + sin(t1) * wide * 0.5) + out * 0.1, 0.24, 0.24, 4, LIME.darkened(0.06 * (q % 2)))
		if k % 3 == 1: # and in some, a window: they lived behind these
			l.stuff = Grain.LIT
			l.turned_box(mid + Vector3.UP * (spring + 0.2) + out * 0.02, Vector3(1.0, 1.5, 0.24), Color(1.0, 0.76, 0.42), turn)
			l.stuff = Grain.PLAIN
			l.turned_box(mid + Vector3.UP * (spring + 0.2) + out * 0.1, Vector3(0.1, 1.5, 0.24), OAK_DARK, turn)
			l.turned_box(mid + Vector3.UP * (spring - 0.65) + out * 0.24, Vector3(1.4, 0.14, 0.5), LIME, turn)
			_lamp(b, mid + Vector3.UP * (spring + 0.2) + out * 1.0, 1.6, 7.0, 0.0)
	b.xf = Transform3D.IDENTITY


## A buttress between two blind arches, at the foot of a wall that runs `way`.
func _pier(b: MapBuilder, foot: Vector3, high: float, way: Vector3) -> void:
	b.xf = Transform3D(Basis.IDENTITY, foot)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	var out := Vector3(_f.origin.x - foot.x, 0, _f.origin.z - foot.z).normalized()
	l.turned_box(foot + Vector3.UP * high * 0.5 + out * 0.12, Vector3(0.7, high + 0.8, 0.9), LIME.darkened(0.1), turn)
	l.turned_box(foot + Vector3.UP * (high + 0.35) + out * 0.12, Vector3(0.95, 0.3, 1.15), LIME, turn)


## The stair of a region up to its high terraces, and the paved way down to the square.
func _ways(b: MapBuilder, i: int) -> void:
	_begin(i)
	var s: Array = EndinsLand.STAIRS[i]
	var from: Vector2 = s[0]
	var to: Vector2 = s[1]
	var top := float(s[2]) * EndinsLand.STEP
	var long := from.distance_to(to)
	var steps := int(top / 0.34)
	var a := _f * Vector3(from.y, 0, from.x)
	var c := _f * Vector3(to.y, 0, to.x)
	var way := (c - a).normalized()
	var turn := Basis(way.cross(Vector3.UP), Vector3.UP, -way)
	for k in steps:
		var f := (k + 0.5) / steps
		var at := a.lerp(c, f)
		b.xf = Transform3D(Basis.IDENTITY, at)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		var tall := f * top
		l.turned_box(at + Vector3.UP * (tall - 0.35), Vector3(EndinsLand.STAIR_HALF * 2.0 + 0.5, 1.1, long / steps + 0.03), LIME_SHADE.lightened(0.05 * (k % 2)), turn)
		l.turned_box(at + Vector3.UP * (tall + 0.1) - way * (long / steps * 0.5 - 0.05), Vector3(EndinsLand.STAIR_HALF * 2.0 + 0.55, 0.1, 0.12), TILE if k % 4 == 0 else LIME, turn)
	# The bank it was cut into, and what holds it up on the other side, walled as everything here is.
	for side: float in [-1.0, 1.0]:
		var off := way.cross(Vector3.UP) * side
		var feet: Array[Vector3] = []
		var rise := PackedFloat32Array()
		const CUTS := 9
		for k in CUTS + 1:
			var f := lerpf(0.02, 1.02, float(k) / CUTS)
			var at := a.lerp(c, f)
			var here := EndinsLand.level(i) + minf(1.0, f) * top
			var far := at + off * (EndinsLand.STAIR_HALF + 2.7)
			var there := EndinsLand.height(far.x, far.z, 0.0)
			rise.append(there - here)
			var foot := at + off * (EndinsLand.STAIR_HALF + (0.75 if there > here else 1.7))
			feet.append(Vector3(foot.x, minf(here, there), foot.z))
		for k in CUTS:
			if signf(rise[k]) != signf(rise[k + 1]) or maxf(absf(rise[k]), absf(rise[k + 1])) < 0.9:
				continue
			var up := rise[k] > 0.0
			_dry_wall(b, feet[k], feet[k + 1], maxf(0.3, absf(rise[k])), maxf(0.3, absf(rise[k + 1])), -off if up else off, LIME_SHADE.lerp(DRY, 0.45 + 0.3 * _rng.randf()), 2.4 if up else 1.4)
	for side: float in [-1.0, 1.0]: # its parapets, a pot on every pillar
		for k in 6:
			var f := (k + 0.5) / 6.0
			var at := a.lerp(c, f) + way.cross(Vector3.UP) * side * (EndinsLand.STAIR_HALF + 0.45)
			var y := f * top
			b.xf = Transform3D(Basis.IDENTITY, at)
			var l := b.cell()
			l.base = Transform3D.IDENTITY
			var pitch := (turn * Basis(Vector3.RIGHT, atan2(top, long))).orthonormalized()
			l.turned_box(at + Vector3.UP * (y + 0.3), Vector3(0.36, 0.95, sqrt(long * long + top * top) / 6.0), LIME.darkened(0.05), pitch)
			l.turned_box(at + Vector3.UP * (y + 0.82), Vector3(0.5, 0.12, sqrt(long * long + top * top) / 6.0), LIME, pitch)
			var end := a.lerp(c, float(k + 1) / 6.0) + way.cross(Vector3.UP) * side * (EndinsLand.STAIR_HALF + 0.45)
			var ey := (k + 1) / 6.0 * top
			l.box(end + Vector3.UP * (ey + 0.3), Vector3(0.62, 1.6, 0.62), LIME.darkened(0.03))
			l.prism(end + Vector3.UP * (ey + 1.1), end + Vector3.UP * (ey + 1.5), 0.2, 0.32, 8, CLAY)
			_herb(b, end + Vector3.UP * (ey + 1.45), ["rosemary", "thyme", "borage"][k % 3])
			b.w.add_solid_xf(Transform3D(pitch, at + Vector3.UP * (y + 0.35)), Vector3(0.4, 1.15, sqrt(long * long + top * top) / 6.0))
	# Down to the square: flags between two kerbs, and lamps.
	var foot := -(EndinsLand.OUT[i] - EndinsLand.CORE - 1.0)
	var many := int((-EndinsLand.DOWN - foot) / 1.1)
	for k in many:
		var u := lerpf(foot, -EndinsLand.DOWN, (k + 0.5) / many)
		for q in 3:
			var l := _small(b, u, (q - 1) * 2.0 + _rng.randf_range(-0.08, 0.08), _rng.randf_range(-0.05, 0.05))
			var lean := atan2(EndinsLand.level(i), -EndinsLand.DOWN - foot)
			l.stuff = Grain.STONE
			l.box(Vector3(0, 0.0, 0), Vector3(1.86, 0.14, 1.0), LIME_SHADE.lerp(DRY, _rng.randf() * 0.5), Vector3(-rad_to_deg(lean), 0, 0))
			l.stuff = Grain.PLAIN
	for side: float in [-1.0, 1.0]:
		for f: float in [0.12, 0.88]:
			_post_lamp(b, lerpf(foot, -EndinsLand.DOWN + 1.0, f), side * 3.9)


## A way of flags across a region's level, laid by hand.
func _path(b: MapBuilder, points: Array[Vector2], wide := 2.6) -> void:
	for i in points.size() - 1:
		var a := points[i]
		var c := points[i + 1]
		var n := int(a.distance_to(c) / 0.95)
		var way := (c - a).normalized()
		var side := Vector2(-way.y, way.x)
		for k in n:
			var at := a.lerp(c, (k + 0.5) / n)
			for q in 3:
				var p := at + side * ((q - 1) * wide / 3.0 + _rng.randf_range(-0.1, 0.1))
				var l := _small(b, p.x, p.y, atan2(way.y, way.x) + _rng.randf_range(-0.12, 0.12), 0.0)
				l.stuff = Grain.STONE
				l.box(Vector3(0, 0.0, 0), Vector3(wide / 3.0 * _rng.randf_range(0.84, 0.97), 0.1, _rng.randf_range(0.7, 0.9)), LIME_SHADE.lerp(DRY, _rng.randf() * 0.7))
				l.stuff = Grain.PLAIN
	b.xf = Transform3D.IDENTITY


# --- The roads and the edge -------------------------------------------------------------------------------

func _roads(b: MapBuilder) -> void:
	for q in EndinsLand.RING:
		var a0 := TAU * q / EndinsLand.RING
		for k in 11:
			var r := 49.0 + k * 8.8
			var a := a0 - 0.05 * sin(r * 0.05)
			var way := Vector3(sin(a), 0, cos(a))
			var side := way.cross(Vector3.UP)
			for s: float in [-1.0, 1.0]:
				var at := way * r + side * s * (EndinsLand.ROAD_HALF + 1.5)
				at.y = EndinsLand.height(at.x, at.z, 0.0)
				var off := EndinsLand.within(EndinsLand.sector(at.x, at.z), at.x, at.z)
				if off.length() < EndinsLand.LEVEL + 2.0:
					continue
				if k % 3 == 1:
					b.xf = Transform3D(Basis(side * -s, Vector3.UP, (side * -s).cross(Vector3.UP)), at)
					var l := b.cell()
					l.prism(Vector3(0, -0.5, 0), Vector3(0, 1.25, 0), 0.3, 0.24, 6, LIME_SHADE)
					l.prism(Vector3(0, 1.25, 0), Vector3(0, 1.5, 0), 0.24, 0.05, 6, TILE)
				elif (k + q) % 3 == 0:
					_tree(b, at, "cypress", _rng.randf_range(7.5, 10.5))
				elif k % 2 == 0:
					_herb(b, at, "oleander" if q % 2 == 0 else "broom")


## The aqueduct that brings the water round, on arches, where the land one can walk ends.
func _aqueduct(b: MapBuilder) -> void:
	const BAYS := 104
	const R := EndinsLand.EDGE + 1.6
	const HIGH := 8.6
	var feet: Array[Vector3] = []
	for k in BAYS:
		var a := TAU * k / BAYS
		var p := Vector3(sin(a), 0, cos(a)) * R
		p.y = EndinsLand.height(p.x * 0.985, p.z * 0.985, 0.0)
		feet.append(p)
	var top := 0.0
	for p in feet:
		top = maxf(top, p.y)
	top += HIGH
	for k in BAYS:
		var a: Vector3 = feet[k]
		var c: Vector3 = feet[(k + 1) % BAYS]
		var mid := (a + c) * 0.5
		var way := Vector3(c.x - a.x, 0, c.z - a.z).normalized()
		var out := way.cross(Vector3.UP)
		var long := Vector2(c.x - a.x, c.z - a.z).length()
		var turn := Basis(way, Vector3.UP, out)
		b.xf = Transform3D(Basis.IDENTITY, mid)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		var low := a.y - 2.0
		l.turned_box(Vector3(a.x, (low + top - 1.0) * 0.5, a.z), Vector3(1.7, top - 1.0 - low, 2.2), LIME_SHADE.lerp(DRY, _rng.randf() * 0.5), turn)
		l.turned_box(Vector3(a.x, top - 3.9, a.z), Vector3(2.1, 0.4, 2.6), LIME, turn)
		var wide := long - 1.7
		var spring := top - 1.6 - wide * 0.5
		for q in 5:
			var t0 := PI * q / 5.0
			var t1 := PI * (q + 1) / 5.0
			var p0 := Vector3(mid.x, spring, mid.z) + way * cos(t0) * wide * 0.5 + Vector3.UP * sin(t0) * wide * 0.5
			var p1 := Vector3(mid.x, spring, mid.z) + way * cos(t1) * wide * 0.5 + Vector3.UP * sin(t1) * wide * 0.5
			var up := (p0 + p1) * 0.5 - Vector3(mid.x, spring, mid.z)
			var lay := Basis((p1 - p0).normalized(), up.normalized(), out)
			l.turned_box((p0 + p1) * 0.5 + up.normalized() * 0.45, Vector3(p0.distance_to(p1) + 0.5, 1.0, 2.0), LIME_SHADE.darkened(0.06 * (q % 2)), lay)
		l.turned_box(Vector3(mid.x, top - 0.45, mid.z), Vector3(long + 0.2, 1.1, 2.3), LIME_SHADE, turn)
		l.turned_box(Vector3(mid.x, top + 0.2, mid.z) - out * 0.95, Vector3(long + 0.2, 0.3, 0.45), TILE if k % 2 else TILE_PALE, turn)
		# The wall between its piers: dry stone, breast high at the gates of the six roads, more elsewhere.
		var base := minf(a.y, c.y) - 1.2
		var wall_top := maxf(a.y, c.y) + 4.4
		l.turned_box(Vector3(mid.x, (base + wall_top) * 0.5, mid.z) + out * 0.5, Vector3(wide + 0.1, wall_top - base, 0.9), DRY.lerp(DRY_DARK, _rng.randf() * 0.7), turn)
		l.turned_box(Vector3(mid.x, wall_top + 0.12, mid.z) + out * 0.5, Vector3(wide + 0.1, 0.26, 1.15), DRY.lightened(0.12), turn)
		b.w.add_solid_xf(Transform3D(turn, Vector3(mid.x, mid.y + 5.0, mid.z)), Vector3(long + 0.6, 14.0, 2.4))
		b.w.add_barrier_xf(Transform3D(turn, Vector3(mid.x, mid.y + 25.0, mid.z)), Vector3(long + 1.4, 74.0, 2.8)) # (the highest terraces come near its top)
	b.xf = Transform3D.IDENTITY


# --- Houses -------------------------------------------------------------------------------------------------

## A house of the white town, its front to +Z: [flat roof one can stand on, tiled roof, blue dome], so wide and deep and high.
func _casa(b: MapBuilder, l: LowPoly, wide: float, deep: float, tall: float, kind: int, lamp := true) -> void:
	var lime := LIME if _rng.randf() < 0.7 else [Color(0.9, 0.78, 0.55), Color(0.86, 0.66, 0.55), Color(0.78, 0.84, 0.86)][_rng.randi() % 3] as Color
	l.box(Vector3(0, tall * 0.5 - 0.6, 0), Vector3(wide, tall + 1.2, deep), lime)
	l.box(Vector3(0, 0.35, 0), Vector3(wide + 0.08, 0.8, deep + 0.08), TILE.lerp(LIME, 0.12) if kind != 1 else CLAY.lerp(LIME, 0.3))
	b.solid(Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep))
	match kind:
		0:
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * (wide * 0.5 - 0.12), tall + 0.35, 0), Vector3(0.26, 0.75, deep + 0.02), lime.darkened(0.04))
				l.box(Vector3(0, tall + 0.35, s * (deep * 0.5 - 0.12)), Vector3(wide + 0.02, 0.75, 0.26), lime.darkened(0.04))
			l.box(Vector3(0, tall + 0.02, 0), Vector3(wide - 0.4, 0.08, deep - 0.4), CLAY.lerp(LIME, 0.25))
		1:
			var rise := wide * 0.24
			for s: float in [-1.0, 1.0]:
				var slope := atan2(rise, wide * 0.5)
				l.box(Vector3(s * wide * 0.27, tall + rise * 0.5 + 0.02, 0), Vector3(wide * 0.5 / cos(slope) + 0.45, 0.2, deep + 0.7), ROOF.darkened(0.06 if s > 0.0 else 0.0), Vector3(0, 0, -s * rad_to_deg(slope)))
				l.gable(Vector3(-wide * 0.5, tall, s * deep * 0.5), Vector3(wide * 0.5, tall, s * deep * 0.5), Vector3(0, tall + rise, s * deep * 0.5), lime)
			for k in int(deep / 0.55): # its tiles, in ribs down the slope
				for s: float in [-1.0, 1.0]:
					_fine(b).prism(Vector3(s * 0.15, tall + rise + 0.1, -deep * 0.5 + 0.28 + k * 0.55), Vector3(s * (wide * 0.5 + 0.22), tall + 0.06, -deep * 0.5 + 0.28 + k * 0.55), 0.09, 0.09, 4, ROOF.lightened(0.05), 2)
			l.prism(Vector3(0, tall + rise + 0.12, -deep * 0.5 - 0.3), Vector3(0, tall + rise + 0.12, deep * 0.5 + 0.3), 0.15, 0.15, 6, ROOF.darkened(0.15))
		2:
			l.box(Vector3(0, tall + 0.14, 0), Vector3(wide + 0.36, 0.32, deep + 0.36), LIME)
			var r := minf(wide, deep) * 0.44
			l.prism(Vector3(0, tall + 0.2, 0), Vector3(0, tall + 0.9, 0), r * 1.02, r * 1.02, 12, lime)
			l.ovoid(Vector3(0, tall + 0.9, 0), Vector3(r, r * 1.05, r), TILE, TILE.darkened(0.25), 7, 12)
			for k in 12:
				var t := TAU * k / 12.0
				_fine(b).prism(Vector3(cos(t) * r * 1.01, tall + 0.95, sin(t) * r * 1.01), Vector3(cos(t) * r * 0.7, tall + 0.9 + r * 0.76, sin(t) * r * 0.7), 0.05, 0.05, 4, LIME)
			l.prism(Vector3(0, tall + 0.85 + r, 0), Vector3(0, tall + 1.9 + r, 0), 0.16, 0.03, 6, BRASS)
	# A door under a lintel of tile, windows with shutters and pots, and a lamp by the door.
	var z := deep * 0.5
	l.box(Vector3(0, 1.1, z + 0.02), Vector3(1.2, 2.2, 0.16), OAK.lerp(TILE, 0.6 if kind != 1 else 0.0))
	var d := _fine(b)
	d.box(Vector3(0, 1.1, z + 0.06), Vector3(0.07, 2.1, 0.16), OAK_DARK)
	d.box(Vector3(0, 2.36, z + 0.05), Vector3(1.7, 0.3, 0.24), TILE_PALE if kind != 1 else LIME_SHADE)
	d.box(Vector3(0, 0.08, z + 0.45), Vector3(1.6, 0.24, 0.8), LIME_SHADE)
	var rows := 2 if tall > 5.2 else 1
	for row in rows:
		var y := 1.75 + row * 2.75
		for s: float in [-1.0, 1.0]:
			var x := s * wide * 0.32
			if absf(x) < 1.35 and row == 0:
				continue
			_window(b, l, Vector3(x, y, z), 0.0, row == 1)
		for s: float in [-1.0, 1.0]:
			_window(b, l, Vector3(s * wide * 0.5, y, _rng.randf_range(-0.2, 0.2) * deep), s * PI * 0.5, false)
		if row == 1:
			_window(b, l, Vector3(0, y, z), 0.0, true)
	if lamp:
		l.prism(Vector3(1.05, 2.5, z), Vector3(1.05, 2.62, z + 0.45), 0.03, 0.03, 4, IRON)
		l.stuff = Grain.LIT
		l.ovoid(Vector3(1.05, 2.4, z + 0.45), Vector3(0.12, 0.17, 0.12), Color(1.0, 0.84, 0.5), WARM, 4, 7)
		l.stuff = Grain.PLAIN
		_lamp(b, b.xf * Vector3(1.05, 2.4, z + 0.6), 2.0, 8.0, 0.9)


## A window with its shutters open, and on some a rail with geraniums.
## Its pane is part of the house, for its light is seen across the whole land; the rest of it is not.
func _window(b: MapBuilder, l: LowPoly, at: Vector3, turn: float, rail: bool) -> void:
	var f := Basis(Vector3.UP, turn)
	l.stuff = Grain.LIT
	var pane := Color(1.0, 0.76, 0.42)
	var q: Array[Vector3] = []
	for c: Vector2 in [Vector2(-0.39, -0.55), Vector2(0.39, -0.55), Vector2(0.39, 0.55), Vector2(-0.39, 0.55)]:
		q.append(at + f * Vector3(c.x, c.y, 0.05))
	l._tri(q[0], q[1], q[2], at - f.z, pane)
	l._tri(q[0], q[2], q[3], at - f.z, pane)
	l.stuff = Grain.PLAIN
	l = _fine(b)
	l.turned_box(at + f * Vector3(0, 0, 0.03), Vector3(0.07, 1.1, 0.1), OAK_DARK, f)
	l.turned_box(at + f * Vector3(0, 0.0, 0.03), Vector3(0.78, 0.07, 0.1), OAK_DARK, f)
	for s: float in [-1.0, 1.0]:
		l.turned_box(at + f * Vector3(s * 0.62, 0, 0.08), Vector3(0.42, 1.16, 0.07), TILE.lightened(0.06), f * Basis(Vector3.UP, s * 0.25))
	l.turned_box(at + f * Vector3(0, -0.62, 0.12), Vector3(1.1, 0.1, 0.32), LIME, f)
	if rail:
		l.turned_box(at + f * Vector3(0, -0.46, 0.22), Vector3(1.0, 0.2, 0.24), CLAY, f)
		for k in 4:
			l.ovoid(at + f * Vector3(-0.36 + k * 0.24, -0.3 + 0.04 * (k % 2), 0.24), Vector3(0.12, 0.11, 0.12), [Color(0.86, 0.2, 0.2), Color(0.28, 0.42, 0.16)][k % 2], Color(0.2, 0.3, 0.12), 3, 5)


## An awning of cloth on two poles, over a table of what was sold there.
func _stall(b: MapBuilder, u: float, v: float, turn: float, cloth: Color) -> void:
	var l := _small(b, u, v, turn)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 1.4, 0, 0.9), Vector3(s * 1.4, 2.1, 0.9), 0.05, 0.04, 5, OAK)
		l.prism(Vector3(s * 1.4, 0, -0.9), Vector3(s * 1.4, 2.7, -0.9), 0.05, 0.04, 5, OAK)
	for k in 6:
		l.box(Vector3(-1.25 + k * 0.5, 2.4, 0), Vector3(0.5, 0.05, 2.1), cloth if k % 2 else LIME, Vector3(18, 0, 0))
	l.box(Vector3(0, 0.8, -0.1), Vector3(2.6, 0.1, 1.1), OAK)
	l.box(Vector3(0, 0.4, -0.1), Vector3(2.4, 0.75, 0.9), OAK_DARK)
	for k in 7:
		var c: Color = [Color(0.95, 0.55, 0.12), Color(0.78, 0.2, 0.14), Color(0.5, 0.62, 0.2), Color(0.9, 0.76, 0.3)][k % 4]
		l.ovoid(Vector3(-1.05 + k * 0.35, 0.98, -0.1 + 0.2 * (k % 2)), Vector3(0.17, 0.13, 0.17), c, c.darkened(0.3), 3, 6)
	b.solid(Vector3(0, 0.5, -0.1), Vector3(2.6, 1.0, 1.1))
	b.xf = Transform3D.IDENTITY


func _jar(l: LowPoly, at: Vector3, s: float) -> void:
	l.prism(at, at + Vector3(0, 0.5, 0) * s, 0.26 * s, 0.5 * s, 9, CLAY.darkened(0.12))
	l.prism(at + Vector3(0, 0.5, 0) * s, at + Vector3(0, 1.0, 0) * s, 0.5 * s, 0.42 * s, 9, CLAY)
	l.prism(at + Vector3(0, 1.0, 0) * s, at + Vector3(0, 1.24, 0) * s, 0.42 * s, 0.2 * s, 9, CLAY.lightened(0.05))
	l.prism(at + Vector3(0, 1.24, 0) * s, at + Vector3(0, 1.36, 0) * s, 0.2 * s, 0.27 * s, 9, CLAY.lightened(0.1))


func _cart(b: MapBuilder, u: float, v: float, turn: float, load: Color) -> void:
	var l := _small(b, u, v, turn)
	l.box(Vector3(0, 0.85, 0), Vector3(1.5, 0.14, 2.6), OAK)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.75, 1.15, 0), Vector3(0.08, 0.5, 2.6), OAK_DARK)
		for k in 10:
			var t0 := TAU * k / 10.0
			var t1 := TAU * (k + 1) / 10.0
			l.prism(Vector3(s * 0.95, 0.75 + cos(t0) * 0.75, sin(t0) * 0.75), Vector3(s * 0.95, 0.75 + cos(t1) * 0.75, sin(t1) * 0.75), 0.07, 0.07, 4, OAK_DARK)
			if k % 2 == 0:
				l.prism(Vector3(s * 0.95, 0.75, 0), Vector3(s * 0.95, 0.75 + cos(t0) * 0.72, sin(t0) * 0.72), 0.04, 0.04, 4, OAK)
		l.prism(Vector3(s * 0.45, 0.85, 1.3), Vector3(s * 0.4, 0.35, 3.0), 0.05, 0.04, 5, OAK)
	l.ovoid(Vector3(0, 1.3, 0), Vector3(0.72, 0.5, 1.2), load, load.darkened(0.25), 4, 8)
	b.solid(Vector3(0, 0.8, 0), Vector3(1.9, 1.6, 2.6))
	b.xf = Transform3D.IDENTITY


# --- What is sown -------------------------------------------------------------------------------------------

## Rows along the terraces of a region, from terrace `k0` to `k1`: a transform for each plant, facing the middle of the land.
func _rows(i: int, k0: int, k1: int, along: float, across: float, room: float, scale_: Vector2) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var mid := EndinsLand.bearing(i)
	var half := TAU / EndinsLand.RING * 0.5
	for k in range(k0, k1 + 1):
		var r0 := ring(k, mid) + 1.5
		var r1 := ring(k, mid, 1.0) - 1.3
		var rows := maxi(1, int((r1 - r0) / across) + 1)
		for q in rows:
			var f := (q + 0.5) / rows
			var n := int(half * 2.0 * (r0 + r1) * 0.5 / along)
			for s in n:
				var a := mid - half + half * 2.0 * (s + 0.5 * (q % 2) + _rng.randf_range(-0.15, 0.15)) / n
				var r := lerpf(ring(k, a) + 1.5, ring(k, a, 1.0) - 1.3, f) + _rng.randf_range(-0.12, 0.12)
				var x := sin(a) * r
				var z := cos(a) * r
				if not _on_tread(x, z, room):
					continue
				var size := _rng.randf_range(scale_.x, scale_.y)
				out.append(Transform3D(Basis(Vector3.UP, a + PI + _rng.randf_range(-0.2, 0.2)).scaled(Vector3.ONE * size), Vector3(x, EndinsLand.height(x, z, 0.0) - 0.04, z)))
	return out


## Plants of one kind, a drawing of them for each square of land: near by in full, further off with fewer faces.
func _sow(b: MapBuilder, near: Mesh, far: Mesh, list: Array[Transform3D], look: Material, near_to: float, far_to: float) -> void:
	var squares := {}
	for t in list:
		var key := Vector2i(floori(t.origin.x / 26.0), floori(t.origin.z / 26.0))
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(t)
	for key: Vector2i in squares:
		for level in (2 if far else 1):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = near if level == 0 else far
			var here: Array = squares[key]
			mm.instance_count = here.size()
			for n in here.size():
				mm.set_instance_transform(n, here[n])
			var node := MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = look
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.extra_cull_margin = 0.6
			node.set_meta("herbs", true)
			if far:
				node.visibility_range_begin = near_to if level == 1 else 0.0
				node.visibility_range_end = near_to if level == 0 else far_to
			else:
				node.visibility_range_end = far_to
			b.w.add_child(node)
