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
	t.tier = EndinsLand.tier
	t.tier_height = EndinsLand.tier_height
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
const DETAIL_SIGHT: Array[float] = [52.0, 72.0, 130.0] # by Game.quality
var _details := {}

func _fine(b: MapBuilder) -> LowPoly:
	var key := Vector2i(floori(b.xf.origin.x / 24.0), floori(b.xf.origin.z / 24.0))
	if not _details.has(key):
		_details[key] = LowPoly.built()
	(_details[key] as LowPoly).base = b.xf
	return _details[key]


## And what is only seen from close by: what lies about, the stones of the roads, the back of a coping.
const CLOSE_SIGHT: Array[float] = [30.0, 44.0, 70.0]
var _closer := {}

func _close(b: MapBuilder) -> LowPoly:
	var key := Vector2i(floori(b.xf.origin.x / 24.0), floori(b.xf.origin.z / 24.0))
	if not _closer.has(key):
		_closer[key] = LowPoly.built()
	(_closer[key] as LowPoly).base = b.xf
	return _closer[key]


func _lay_details(b: MapBuilder) -> void:
	b.xf = Transform3D.IDENTITY
	for key: Vector2i in _details:
		b.add(_details[key]).set_meta(StaticBatch.TILL, DETAIL_SIGHT[clampi(Game.quality, 0, 2)])
	for key: Vector2i in _closer:
		var mi := b.add(_closer[key])
		mi.set_meta(StaticBatch.TILL, CLOSE_SIGHT[clampi(Game.quality, 0, 2)])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_details.clear()
	_closer.clear()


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
	if at.length() < EndinsLand.LEVEL + 4.0 + room or EndinsLand.in_the_way(i, at.x, at.y, room) or EndinsLand.flight_at(x, z, room + 1.0) >= 0:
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
	b.solid(Vector3(0, 1.4, 0), Vector3(0.24, 2.8, 0.24))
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


# --- The walls between one level and the next ----------------------------------------------------------------

const COPED := 0.6 # a wall as high as this has a coping along it

## Every wall of the land, from the borders its surfaces were cut along (LandCut): the same lines the ground ends at and
## a body is stopped by, so that none stands open at an end, or before a ditch (LL-149).
func _walls(b: MapBuilder) -> void:
	var c := b.terrain.borders
	var seams := {} # an end of a coping -> [which way the wall looks there, how many lengths of it meet there]
	for k in range(0, c.size(), LandCut.FLOATS):
		if minf(absf(c[k + 4] - c[k + 6]), absf(c[k + 5] - c[k + 7])) < COPED or (c[k + 4] - c[k + 6]) * (c[k + 5] - c[k + 7]) < 0.0:
			continue
		var out := Vector2(c[k + 8], c[k + 9]) * signf(c[k + 4] - c[k + 6])
		for q: Vector2 in [Vector2(c[k], c[k + 1]), Vector2(c[k + 2], c[k + 3])]:
			var key := Vector2i((q * 40.0).round())
			var had: Array = seams.get(key, [Vector2.ZERO, 0])
			seams[key] = [(had[0] as Vector2) + out, int(had[1]) + 1]
	for k in range(0, c.size(), LandCut.FLOATS):
		var a := int(c[k + 10])
		var d := int(c[k + 11])
		var mid := Vector3((c[k] + c[k + 2]) * 0.5, 0, (c[k + 1] + c[k + 3]) * 0.5)
		var i := EndinsLand.sector(mid.x, mid.z)
		# What people laid to walk on is walled in pale stone, the fields in what came out of them.
		var worked := mini(a, d) < EndinsLand.TERRACE and mini(a, d) != EndinsLand.ROAD
		var tone: Color = LIME_SHADE.lerp(DRY, 0.45) if worked else DRY.lerp([DRY_DARK, LIME_SHADE, DRY_DARK, Color(0.52, 0.36, 0.24), LIME_SHADE, IRON.lightened(0.3)][i], 0.32)
		tone = tone.lightened(0.05 * sin(mid.x * 0.21 + mid.z * 0.17))
		var faces := LandCut.faces(c, k)
		if faces.is_empty():
			continue
		b.xf = Transform3D(Basis.IDENTITY, mid)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		for f: Array in faces:
			_flat(l, f[0], f[1], tone, Grain.BLOCKS)
		var tall := minf(absf(c[k + 4] - c[k + 6]), absf(c[k + 5] - c[k + 7]))
		if tall < COPED or (c[k + 4] - c[k + 6]) * (c[k + 5] - c[k + 7]) < 0.0:
			continue
		if (a if c[k + 4] > c[k + 6] else d) == EndinsLand.STAIR: # (a parapet stands on it: _ways)
			continue
		# Its coping: flat stones along the edge, standing out a little over the face, one piece from end to end.
		var edge: Array = []
		for e in 2:
			var at := Vector2(c[k + e * 2], c[k + 1 + e * 2])
			var seam: Array = seams[Vector2i((at * 40.0).round())]
			var out := (seam[0] as Vector2).normalized()
			var up := 0.16 if int(seam[1]) > 1 else 0.02 # (its last stone sinks into the ground)
			edge.append([Vector3(at.x, maxf(c[k + 4 + e], c[k + 6 + e]), at.y), Vector3(out.x, 0, out.y), up])
		var cap := tone.lightened(0.16)
		var out: Vector3 = ((edge[0][1] as Vector3) + (edge[1][1] as Vector3)).normalized()
		var f0: Vector3 = edge[0][0] + edge[0][1] * 0.11 + Vector3.UP * edge[0][2]
		var f1: Vector3 = edge[1][0] + edge[1][1] * 0.11 + Vector3.UP * edge[1][2]
		var b0: Vector3 = edge[0][0] - edge[0][1] * 0.42 + Vector3.UP * edge[0][2]
		var b1: Vector3 = edge[1][0] - edge[1][1] * 0.42 + Vector3.UP * edge[1][2]
		var low := Vector3.DOWN * 0.24
		_flat(l, [f0, f1, b1, f0, b1, b0], Vector3.UP, cap, Grain.STONE)
		_flat(l, [f0, f1, f1 + low, f0, f1 + low, f0 + low], out, cap.darkened(0.12), Grain.STONE)
		var back := _close(b)
		back.base = Transform3D.IDENTITY
		var in0: Vector3 = edge[0][0] - edge[0][1] * 0.05 + low + Vector3.UP * edge[0][2]
		var in1: Vector3 = edge[1][0] - edge[1][1] * 0.05 + low + Vector3.UP * edge[1][2]
		_flat(back, [f0 + low, f1 + low, in1, f0 + low, in1, in0], Vector3.DOWN, cap.darkened(0.35), Grain.STONE)
		_flat(back, [b0, b1, b1 + low, b0, b1 + low, b0 + low], -out, cap.darkened(0.08), Grain.STONE)
		_on_wall(b, l, edge, minf(c[k + 4], c[k + 6]), tall, tone, worked)
	b.xf = Transform3D.IDENTITY


## Triangles in one plane, looking one way: what LowPoly does one by one, for the thousands of these.
static func _flat(l: LowPoly, points: Array, out: Vector3, tone: Color, stuff: int) -> void:
	var n := ((points[2] as Vector3) - (points[0] as Vector3)).cross((points[1] as Vector3) - (points[0] as Vector3))
	var over := n.dot(out) < 0.0
	l._st.set_color(Color(tone, Grain.code(stuff)))
	l._st.set_normal((-n if over else n).normalized())
	for k in range(0, points.size(), 3):
		l._st.add_vertex(points[k])
		l._st.add_vertex(points[k + 2] if over else points[k + 1])
		l._st.add_vertex(points[k + 1] if over else points[k + 2])


## What a wall has gathered in its time: stones left standing out to climb by, a spout with its stain under it, a niche
## with a light in it, capers and rosemary hanging from the joints.
func _on_wall(b: MapBuilder, l: LowPoly, edge: Array, foot: float, tall: float, tone: Color, worked: bool) -> void:
	var a: Vector3 = edge[0][0]
	var c: Vector3 = edge[1][0]
	if tall < 1.6 or a.distance_to(c) < 0.7:
		return
	var out := ((edge[0][1] as Vector3) + (edge[1][1] as Vector3)).normalized()
	var turn := Basis(Vector3.UP.cross(out), Vector3.UP, out)
	var at := (a + c) * 0.5
	var chance := _rng.randf()
	if chance < 0.05 and tall > 2.4:
		for n in int(tall / 0.62) - 1: # a farmer's way up: too narrow for boots and armour
			var f := lerpf(-0.6, 0.6, float(n) / maxf(1.0, int(tall / 0.62) - 2.0))
			l.turned_box(at + turn.x * f + out * 0.12 - Vector3.UP * (at.y - foot - 0.55 - n * 0.6), Vector3(0.5, 0.13, 0.34), tone.lightened(0.12), turn)
	elif chance < 0.09 and tall > 2.0:
		l.turned_box(at + out * 0.14 - Vector3.UP * 0.7, Vector3(0.24, 0.16, 0.5), tone.lightened(0.2), turn)
		l.stuff = Grain.BLOCKS # its stain is the wall's own stone, darker
		var high := at + out * 0.02 - Vector3.UP * 0.76
		var low := at + out * 0.02 - Vector3.UP * (tall - 0.05)
		l._tri_shaded(high - turn.x * 0.12, high + turn.x * 0.12, low + turn.x * 0.3, at - out * 5.0, tone.darkened(0.34), tone.darkened(0.34), tone.darkened(0.08))
		l._tri_shaded(high - turn.x * 0.12, low + turn.x * 0.3, low - turn.x * 0.3, at - out * 5.0, tone.darkened(0.34), tone.darkened(0.08), tone.darkened(0.08))
		l.stuff = Grain.PLAIN
	elif chance < 0.105 and tall > 2.6 and worked:
		l.turned_box(at + out * 0.02 - Vector3.UP * 1.3, Vector3(0.6, 0.85, 0.1), OAK_DARK.darkened(0.3), turn)
		l.turned_box(at + out * 0.1 - Vector3.UP * 1.78, Vector3(0.8, 0.1, 0.32), LIME, turn)
		l.stuff = Grain.LIT
		l.ovoid(at + out * 0.14 - Vector3.UP * 1.55, Vector3(0.1, 0.15, 0.1), Color(1.0, 0.84, 0.5), WARM, 4, 7)
		l.stuff = Grain.PLAIN
		_lamp(b, at + out * 0.5 - Vector3.UP * 1.4, 1.5, 6.0, 0.6)
	elif chance < 0.195:
		var fine := _fine(b)
		fine.base = Transform3D.IDENTITY
		var green := Color(0.24, 0.36, 0.14).lerp(Color(0.36, 0.42, 0.24), _rng.randf())
		var from := at + turn.x * _rng.randf_range(-0.4, 0.4)
		for n in 5: # hanging down its face
			var x := _rng.randf_range(-0.45, 0.45)
			var deep := _rng.randf_range(0.5, minf(1.9, tall - 0.4))
			fine.prism(from + turn.x * x + out * 0.16 + Vector3.UP * 0.12, from + turn.x * x * 1.4 + out * 0.2 - Vector3.UP * deep, 0.2, 0.02, 3, green.darkened(0.12 * (n % 2)), 0)
	elif chance < 0.25:
		_herb(b, at - out * 0.75 + Vector3.UP * 0.02, ["rosemary", "lentisk", "thyme", "rockrose"][_rng.randi() % 4])


## What adorns a region's level: blind arches in the tall wall behind it, and a balustrade where it stands high over the
## land below.
func _level_walls(b: MapBuilder, i: int) -> void:
	_begin(i)
	const N := 46
	var g := EndinsLand.level(i)
	var foot: Array[Vector3] = []
	var tall := PackedFloat32Array()
	var c := _f.origin
	for k in N:
		var a := TAU * k / N
		var way := (_f.basis * Vector3(sin(a), 0, cos(a))) # (within() is (u, v): its angle is from +u towards +v)
		var r := EndinsLand.LEVEL - 1.6 * sin(a * 5.0 + i) - 1.1 * sin(a * 9.0 + i * 2.0) # where the level ends (EndinsLand.tier)
		var out := c + way * (r + 0.5)
		foot.append(Vector3(c.x, g, c.z) + way * r)
		tall.append(-99.0 if EndinsLand.tier(out.x, out.z) < EndinsLand.TERRACE else EndinsLand.height(out.x, out.z, 0.0) - g)
	for k in N:
		var j := (k + 1) % N
		if minf(tall[k], tall[j]) < -90.0:
			continue
		if _open_at((foot[k] + foot[j]) * 0.5, foot[k].distance_to(foot[j]) * 0.5):
			continue
		if maxf(tall[k], tall[j]) < -1.5:
			_balustrade(b, foot[k], foot[j])
			continue
		if minf(tall[k], tall[j]) < 5.0 or _by_the_stair(i, foot[k]) or _by_the_stair(i, foot[j]):
			continue
		var mid := (foot[k] + foot[j]) * 0.5
		var out := Vector3(c.x - mid.x, 0, c.z - mid.z).normalized()
		var way := (foot[j] - foot[k]).normalized()
		var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
		var high := minf(tall[k], tall[j])
		if tall[posmod(k - 1, N)] < 5.0:
			_pier(b, foot[k], tall[k], way)
		_pier(b, foot[j], high, way)
		b.xf = Transform3D(Basis.IDENTITY, mid)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		var wide := foot[k].distance_to(foot[j]) - 0.9
		var spring := minf(high - wide * 0.5 - 1.1, 3.4)
		for q in 6:
			var t0 := PI * q / 6.0
			var t1 := PI * (q + 1) / 6.0
			l.prism(mid + way * cos(t0) * wide * 0.5 + Vector3.UP * (spring + sin(t0) * wide * 0.5) + out * 0.1, mid + way * cos(t1) * wide * 0.5 + Vector3.UP * (spring + sin(t1) * wide * 0.5) + out * 0.1, 0.24, 0.24, 4, LIME.darkened(0.06 * (q % 2)))
		if k % 3 == 1: # and in some, a window: they lived behind these
			l.stuff = Grain.LIT
			l.turned_box(mid + Vector3.UP * (spring + 0.2) + out * 0.06, Vector3(1.0, 1.5, 0.24), Color(1.0, 0.76, 0.42), turn)
			l.stuff = Grain.PLAIN
			l.turned_box(mid + Vector3.UP * (spring + 0.2) + out * 0.14, Vector3(0.1, 1.5, 0.24), OAK_DARK, turn)
			l.turned_box(mid + Vector3.UP * (spring - 0.65) + out * 0.28, Vector3(1.4, 0.14, 0.5), LIME, turn)
			_lamp(b, mid + Vector3.UP * (spring + 0.2) + out * 1.0, 1.6, 7.0, 0.0)
	b.xf = Transform3D.IDENTITY


func _by_the_stair(i: int, at: Vector3) -> bool:
	var s := EndinsLand.stair(i)
	var uv := EndinsLand.within(i, at.x, at.z)
	return uv.distance_to(Geometry2D.get_closest_point_to_segment(uv, s[0], s[1])) < EndinsLand.STAIR_EDGE + 1.2


## Whether something goes over the edge of the level here (EndinsWorks).
func _open_at(_at: Vector3, _room: float) -> bool:
	return false


## A length of balustrade along the edge of a level, just inside it: small pillars under a rail, breast high.
func _balustrade(b: MapBuilder, from: Vector3, to: Vector3) -> void:
	var c := Vector3(_f.origin.x, from.y, _f.origin.z)
	var a := from + (c - from).normalized() * 0.36
	var d := to + (c - to).normalized() * 0.36
	var way := (d - a).normalized()
	var long := a.distance_to(d)
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	var mid := (a + d) * 0.5
	b.xf = Transform3D(Basis.IDENTITY, mid)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	l.turned_box(mid + Vector3.UP * 0.1, Vector3(long + 0.12, 0.24, 0.42), LIME_SHADE, turn)
	l.turned_box(mid + Vector3.UP * 0.93, Vector3(long + 0.12, 0.14, 0.4), LIME, turn)
	l.turned_box(a + Vector3.UP * 0.55, Vector3(0.44, 1.12, 0.5), LIME.darkened(0.04), turn)
	var fine := _fine(b)
	fine.base = Transform3D.IDENTITY
	var many := int(long / 0.5)
	for k in many:
		var p := a.lerp(d, (k + 0.7) / (many + 0.4))
		fine.prism(p + Vector3.UP * 0.2, p + Vector3.UP * 0.5, 0.07, 0.12, 6, LIME)
		fine.prism(p + Vector3.UP * 0.5, p + Vector3.UP * 0.88, 0.12, 0.06, 6, LIME)
	b.w.add_solid_xf(Transform3D(turn, mid + Vector3.UP * 0.5), Vector3(long + 0.3, 1.0, 0.42))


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
	var s := EndinsLand.stair(i)
	var from: Vector2 = s[0]
	var to: Vector2 = s[1]
	var top := float(s[2]) * EndinsLand.STEP
	var long := from.distance_to(to)
	var steps := int(top / 0.3)
	var a := _f * Vector3(from.y, 0, from.x)
	var c := _f * Vector3(to.y, 0, to.x)
	var way := (c - a).normalized()
	a += way * EndinsLand.LANDING
	c -= way * EndinsLand.LANDING
	long -= 2.0 * EndinsLand.LANDING
	var beam := way.cross(Vector3.UP)
	var turn := Basis(beam, Vector3.UP, -way)
	var wide := EndinsLand.STAIR_EDGE * 2.0 - 0.03 # (inside the walls beside it, or its ends show through them)
	for k in steps: # each tread half over and half under the way one walks, from wall to wall
		var f := (k + 0.5) / steps
		var at := a.lerp(c, f) + Vector3.UP * f * top
		b.xf = Transform3D(Basis.IDENTITY, at)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		l.stuff = Grain.STONE
		l.turned_box(at - Vector3.UP * 0.12, Vector3(wide, 0.42, long / steps + 0.02), LIME_SHADE.lightened(0.05 * (k % 2)), turn)
		l.stuff = Grain.PLAIN
		if k % 4 == 0:
			_fine(b).turned_box(-way * (long / steps * 0.5 + 0.01) + Vector3.UP * 0.02, Vector3(wide - 0.9, 0.14, 0.03), TILE, turn)
	# Its parapets, where the land beside it falls away: solid from end to end, a pot on every pillar.
	const CUTS := 10
	var pitch := (turn * Basis(Vector3.RIGHT, atan2(top, long))).orthonormalized()
	var run := sqrt(long * long + top * top) / CUTS
	for q: float in [-1.0, 1.0]:
		var had := false
		for k in CUTS:
			var f := (k + 0.5) / CUTS
			var at := a.lerp(c, f) + Vector3.UP * f * top + beam * q * (EndinsLand.STAIR_EDGE - 0.15)
			var over := false # does it stand over what lies beside it, anywhere along this length?
			for e: float in [0.1, 0.5, 0.9]:
				var g := (k + e) / CUTS
				var beside := a.lerp(c, g) + beam * q * (EndinsLand.STAIR_EDGE + 0.4)
				over = over or EndinsLand.height(beside.x, beside.z, 0.0) < EndinsLand.level(i) + g * top - 0.45
			if over:
				b.xf = Transform3D(Basis.IDENTITY, at)
				var l := b.cell()
				l.base = Transform3D.IDENTITY
				l.turned_box(at + Vector3.UP * 0.35, Vector3(0.4, 1.3, run + 0.02), LIME.darkened(0.05), pitch)
				l.turned_box(at + Vector3.UP * 1.05, Vector3(0.52, 0.12, run + 0.02), LIME, pitch)
				b.w.add_solid_xf(Transform3D(pitch, at + Vector3.UP * 0.4), Vector3(0.42, 1.4, run + 0.05))
			for end: int in ([k, k + 1] if over and not had else [k + 1] if over else []):
				var e := float(end) / CUTS
				var p := a.lerp(c, e) + Vector3.UP * e * top + beam * q * (EndinsLand.STAIR_EDGE - 0.15)
				b.xf = Transform3D(Basis.IDENTITY, p)
				var l := b.cell()
				l.base = Transform3D.IDENTITY
				l.turned_box(p + Vector3.UP * 0.45, Vector3(0.62, 1.7, 0.62), LIME.darkened(0.03), turn)
				l.prism(p + Vector3.UP * 1.3, p + Vector3.UP * 1.7, 0.2, 0.32, 8, CLAY)
				_herb(b, p + Vector3.UP * 1.65, ["rosemary", "thyme", "borage"][end % 3])
			had = over
	b.xf = Transform3D.IDENTITY
	_flights_of(b, i)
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


## The short stairs from terrace to terrace (EndinsLand.flights): treads of rough stone between two low cheeks, with a
## stone set on end at the foot of each.
func _flights_of(b: MapBuilder, i: int) -> void:
	for f in EndinsLand.flights():
		if int(f[3]) != i:
			continue
		var way := Vector3(sin(f[0]), 0, cos(f[0]))
		var beam := way.cross(Vector3.UP)
		var turn := Basis(beam, Vector3.UP, -way)
		var foot := way * f[2] + Vector3.UP * f[1] * EndinsLand.STEP
		const STEPS := 11
		const RUN := (EndinsLand.FLIGHT_LONG - 2.0 * EndinsLand.LANDING) / STEPS
		b.xf = Transform3D(Basis.IDENTITY, foot + way * EndinsLand.FLIGHT_LONG * 0.5)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		var tone := LIME_SHADE.lerp(DRY, 0.4)
		l.stuff = Grain.STONE
		for k in STEPS:
			var g := (k + 0.5) / STEPS
			l.turned_box(foot + way * (EndinsLand.LANDING + RUN * STEPS * g) + Vector3.UP * (g * EndinsLand.STEP - 0.1), Vector3(EndinsLand.FLIGHT_HALF * 2.0 - 0.03, 0.4, RUN + 0.04), tone.lightened(0.07 * (k % 2) + _rng.randf_range(-0.03, 0.03)), turn)
		for s: float in [-1.0, 1.0]:
			var post := foot + beam * s * (EndinsLand.FLIGHT_HALF + 0.24) - way * 0.1
			l.turned_box(post + Vector3.UP * 0.55, Vector3(0.42, 1.5, 0.36), tone.lightened(0.12), turn * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05)))
			b.w.add_solid_xf(Transform3D(turn, post + Vector3.UP * 0.5), Vector3(0.42, 1.2, 0.36))
		l.stuff = Grain.PLAIN
		_herb(b, foot + beam * (EndinsLand.FLIGHT_HALF + 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0) - way * 0.7, ["rosemary", "thyme", "lentisk"][_rng.randi() % 3])
	b.xf = Transform3D.IDENTITY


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
				var on := _f * Vector3(p.y, 0, p.x)
				if EndinsLand.tier(on.x, on.z) != EndinsLand.YARD: # (not up the first steps)
					continue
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
				if off.length() < EndinsLand.LEVEL + 2.0 or absf(at.y - EndinsLand.height(way.x * r, way.z * r, 0.0)) > 0.8: # (no slot between a trunk and the road's wall)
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


## Plants of one kind, a drawing of them for each square of land: near by in full, further off with fewer faces, and
## from across the valley (`far_to` on) with the fewest that still make a field (EndinsGrown.distant).
func _sow(b: MapBuilder, distant: Mesh, near: Mesh, far: Mesh, list: Array[Transform3D], look: Material, near_to: float, far_to: float) -> void:
	var squares := {}
	for t in list:
		var key := Vector2i(floori(t.origin.x / 26.0), floori(t.origin.z / 26.0))
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(t)
	for key: Vector2i in squares:
		for level: int in ([0, 1, 2] if far else [0, 2]):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = [near, far, distant][level]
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
			node.visibility_range_begin = [0.0, near_to, far_to][level]
			node.visibility_range_end = [near_to if far else far_to, far_to, 0.0][level]
			b.w.add_child(node)
