@tool
class_name MapGelmar
extends MapPiece
## Gelmar (docs/GELMAR.md): the Magitechian Navy's winter harbour, a star-shaped fort of blue granite and brass
## on a rock in a frozen sea, a great gun over each of its three gates, and a splinter of Astravale's star
## burning in the middle of it. Where everything is comes from GelmarLand; the ice that breaks is GelmarIce's.

const GRANITE := Color(0.29, 0.265, 0.27)
const GRANITE_DARK := Color(0.185, 0.17, 0.185)
const GRANITE_PALE := Color(0.42, 0.385, 0.365)
const SNOW := Color(0.7, 0.75, 0.84)
const BRASS := Color(0.72, 0.5, 0.2)
const BRASS_DARK := Color(0.42, 0.28, 0.12)
const OAK := Color(0.32, 0.21, 0.13)
const OAK_DARK := Color(0.19, 0.12, 0.08)
const IRON := Color(0.17, 0.18, 0.21)
const NAVY := Color(0.1, 0.17, 0.36)
const ICE := Color(0.42, 0.66, 0.78)
const ICE_DEEP := Color(0.2, 0.42, 0.56)
const ICE_PALE := Color(0.62, 0.79, 0.87)
const LAMP := Color(1.0, 0.72, 0.36)
const STAR := Color(1.0, 0.78, 0.42)
const TOP := Fort.WALL_H

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	on_ground = false


func shapes_land() -> bool:
	return true


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = GelmarLand.height
	t.seen = GelmarLand.seen
	t.paint = GelmarLand.colour


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 90210
	w.start_fort()
	w.fort.set_region(GelmarLand.outline(), GelmarLand.FLOOR)
	for n in 4:
		w.start_spots.append(GelmarLand.at(n * TAU / 4.0 + 0.4, 8.5, GelmarLand.FLOOR))
	for k in 9: # supplies lie in the court, and out along the shore
		w.loot_spots.append(GelmarLand.at(TAU * (k + 0.5) / 9.0, 15.5 + 5.0 * (k % 2), GelmarLand.FLOOR))
		if k % 3 != 1:
			w.loot_spots.append(GelmarLand.at(TAU * k / 9.0, 50.0, GelmarLand.FLOOR))
	for g in 3:
		w.pois.append(GelmarLand.by_gate(g, 14.0, 0.0))
		w.pois.append(GelmarLand.by_gate(g, 42.0, 0.0))
	_walls(b)
	for g in 3:
		_gatehouse(b, g)
	_splinter(b)
	_courtyard(b)
	_moored(b)
	_ridges(b)
	_shore(b)
	_beyond(b)
	var ice := GelmarIce.new(w)
	w.add_child(ice)
	w.gelmar_ice = ice


# --- Helpers -------------------------------------------------------------------------------------------

## A frame standing at a place, its +Z looking along `out`.
static func facing(at: Vector3, out: Vector3) -> Transform3D:
	return Transform3D(Basis(out.cross(Vector3.UP) * -1.0, Vector3.UP, out), at)


func _put(b: MapBuilder, frame: Transform3D) -> LowPoly:
	b.xf = frame
	return b.mesh()


func _keep(b: MapBuilder, l: LowPoly) -> void:
	b.add(l)
	b.xf = Transform3D.IDENTITY


## A cap of snow over a box's top.
static func snow_on(l: LowPoly, centre: Vector3, size: Vector3, thick := 0.14) -> void:
	l.box(centre + Vector3.UP * (size.y * 0.5 + thick * 0.5), Vector3(size.x * 0.96, thick, size.z * 0.94), SNOW)


func _lamp(b: MapBuilder, at: Vector3, energy := 2.4, reach := 9.0) -> void:
	b.w.add_lamp(at, LAMP, energy, reach, 1.3)
	b.w.add_glow(at, LAMP, 1.7, 110.0)


# --- The fort ------------------------------------------------------------------------------------------

func _walls(b: MapBuilder) -> void:
	var o := GelmarLand.outline()
	var n := o.size()
	for i in n:
		var a := Vector3(o[i].x, GelmarLand.FLOOR, o[i].y)
		var c := Vector3(o[(i + 1) % n].x, GelmarLand.FLOOR, o[(i + 1) % n].y)
		var gaps: Array = []
		if i % 5 == 0:
			var half := GelmarLand.CURTAIN_HALF
			gaps = [Vector3(half + GelmarLand.DOOR - 0.95, half + GelmarLand.DOOR + 0.95, 2.5), Vector3(half - Fort.GATE_W * 0.5, half + Fort.GATE_W * 0.5, Fort.GATE_H)]
		_wall(b, a, c, gaps)
		_corner(b, a, i % 5 == 3)


## One straight wall from a to c, the outside on its left as one looks from a to c turned to face out (+Z of
## its frame), its openings as [from, to, how high] along it.
func _wall(b: MapBuilder, a: Vector3, c: Vector3, gaps: Array) -> void:
	var along := (c - a).normalized()
	var out := along.cross(Vector3.UP)
	var long := a.distance_to(c)
	var frame := Transform3D(Basis(along, Vector3.UP, out), a)
	var l := _put(b, frame)
	var t := Fort.WALL_T
	const SINK := 1.6
	var cursor := 0.0
	var spans: Array[Vector2] = []
	for g: Vector3 in gaps:
		spans.append(Vector2(cursor, g.x))
		cursor = g.y
	spans.append(Vector2(cursor, long))
	for s in spans:
		var wide := s.y - s.x
		if wide < 0.1:
			continue
		var mid := (s.x + s.y) * 0.5
		l.box(Vector3(mid, (TOP - SINK) * 0.5, 0), Vector3(wide, TOP + SINK, t), GRANITE)
		b.solid(Vector3(mid, (TOP - SINK) * 0.5, 0), Vector3(wide, TOP + SINK, t))
		# The outer face leans: a sloping foot of darker blocks, courses of dressed stone, a band of brass.
		var blocks := maxi(1, roundi(wide / 2.4))
		for k in blocks:
			var x := s.x + wide * (k + 0.5) / blocks
			var each := wide / blocks - 0.06
			var tone := GRANITE_DARK.lerp(GRANITE, _rng.randf() * 0.5)
			l.box(Vector3(x, 0.5, t * 0.5 + 0.24), Vector3(each, 3.4, 0.62), tone, Vector3(-9, 0, 0))
			l.box(Vector3(x, 3.3, t * 0.5 + 0.03), Vector3(each * (0.75 + 0.2 * _rng.randf()), 0.9, 0.12), GRANITE.lerp(GRANITE_PALE, _rng.randf() * 0.5))
		for face: float in [1.0, -1.0]:
			l.box(Vector3(mid, TOP - 0.75, face * (t * 0.5 + 0.05)), Vector3(wide, 0.16, 0.14), BRASS_DARK) # (inside too: the drums' bands were left in pieces on a bare wall)
		# Snow drifted against the foot, inside.
		if _rng.randf() < 0.8 and wide > 3.0:
			var at := s.x + wide * _rng.randf_range(0.2, 0.8)
			l.ovoid(Vector3(at, 0.0, -t * 0.5 - 0.2), Vector3(minf(2.2, wide * 0.3), 0.55, 0.8), SNOW, SNOW.darkened(0.12), 3, 8)
	l.box(Vector3(long * 0.5, TOP - 0.12, 0), Vector3(long, 0.26, t + 0.34), GRANITE_PALE) # the walk, over the openings too
	for g: Vector3 in gaps:
		var mid := (g.x + g.y) * 0.5
		var over := Vector3(g.y - g.x, TOP - g.z, t)
		l.box(Vector3(mid, g.z + over.y * 0.5, 0), over, GRANITE_DARK)
		b.collider(Vector3(mid, g.z + over.y * 0.5, 0), over)
		if g.z < Fort.GATE_H - 0.01: # the small door: nobody but a player fits through it
			b.w.add_enemy_block_xf(frame.translated_local(Vector3(mid, g.z * 0.5, 0)), Vector3(g.y - g.x, g.z, t))
			b.w.fort.add_door(frame * Vector3(mid, 0, 0), out)
			for side: float in [-1.0, 1.0]:
				for x: float in [g.x - 0.1, g.y + 0.1]:
					l.box(Vector3(x, g.z * 0.5, side * (t * 0.52)), Vector3(0.22, g.z, 0.16), BRASS_DARK)
				l.box(Vector3(mid, g.z + 0.1, side * t * 0.52), Vector3(g.y - g.x + 0.5, 0.2, 0.16), BRASS)
	# Merlons along the outer edge, a gap between each two to shoot through, snow on every one.
	var count := int((long - 1.6) / 2.3)
	for k in count:
		var x := long * 0.5 + (k - (count - 1) * 0.5) * 2.3
		var at := Vector3(x, TOP + 0.44, t * 0.5 - 0.18)
		var size := Vector3(1.1, 0.88, 0.42)
		l.box(at, size, GRANITE_DARK.lightened(0.05))
		snow_on(l, at, size, 0.16)
		b.collider(at, size)
		b.w.add_barrier_xf(frame.translated_local(at + Vector3.UP * 1.24), Vector3(1.1, 1.6, 0.42))
		b.w.fort.merlons.append(frame * Vector3(x, TOP, 0))
	_keep(b, l)


## Where two walls meet: a drum of stone that makes one walk of them. At the star's points it is wider, with a
## brass beacon on a post.
func _corner(b: MapBuilder, at: Vector3, point: bool) -> void:
	var l := _put(b, facing(at, Vector3(at.x, 0, at.z).normalized()))
	var r := 3.3 if point else 1.75
	l.prism(Vector3(0, -1.6, 0), Vector3(0, TOP - 0.25, 0), r + 0.5, r, 10, GRANITE.darkened(0.06))
	l.prism(Vector3(0, TOP - 0.27, 0), Vector3(0, TOP + 0.03, 0), r + 0.16, r + 0.16, 10, GRANITE_PALE)
	l.prism(Vector3(0, TOP - 0.85, 0), Vector3(0, TOP - 0.68, 0), r + 0.09, r + 0.09, 10, BRASS_DARK)
	var wide := r * 1.72
	b.solid(Vector3(0, (TOP - 1.6) * 0.5, 0), Vector3(wide, TOP + 1.6, wide))
	if point:
		for k in 5:
			var a := (k - 2) * 0.52
			var m := Vector3(sin(a) * (r - 0.22), TOP + 0.44, cos(a) * (r - 0.22))
			l.box(m, Vector3(1.05, 0.88, 0.42), GRANITE_DARK.lightened(0.05), Vector3(0, rad_to_deg(a), 0))
			l.box(m + Vector3.UP * 0.52, Vector3(1.0, 0.16, 0.4), SNOW, Vector3(0, rad_to_deg(a), 0))
			b.w.add_collider_xf(b.xf * Transform3D(Basis(Vector3.UP, a), m), Vector3(1.05, 2.4, 0.42))
		# The beacon.
		l.prism(Vector3(0, TOP, 0.6), Vector3(0, TOP + 3.86, 0.6), 0.16, 0.09, 6, IRON)
		for k in 3:
			var y := TOP + 3.2 + k * 0.28
			l.prism(Vector3(0, y, 0.6), Vector3(0, y + 0.07, 0.6), 0.44 - k * 0.09, 0.44 - k * 0.09, 10, BRASS)
		l.prism(Vector3(0, TOP + 4.5, 0.6), Vector3(0, TOP + 5.2, 0.6), 0.42, 0.0, 8, BRASS_DARK)
		b.collider(Vector3(0, TOP + 1.4, 0.6), Vector3(0.36, 2.8, 0.36))
		var g := LowPoly.built()
		g.base = b.xf
		g.prism(Vector3(0, TOP + 3.82, 0.6), Vector3(0, TOP + 4.51, 0.6), 0.26, 0.3, 8, LAMP)
		b.shine(g)
		_lamp(b, b.xf * Vector3(0, TOP + 4.2, 0.6), 3.2, 15.0)
		b.w.perches.append(b.xf * Vector3(0, TOP + 5.2, 0.6))
	_keep(b, l)


## Over each gate, a deck built back from the wall with one of the Navy's great guns on its turning ring; two
## stout towers beside the gateway; the stair up to it from the court.
func _gatehouse(b: MapBuilder, g: int) -> void:
	var out := GelmarLand.way(GelmarLand.GATES[g])
	var frame := facing(GelmarLand.by_gate(g, GelmarLand.CURTAIN, 0), out)
	var l := _put(b, frame)
	var half := GelmarLand.DECK.x * 0.5
	var deep := GelmarLand.DECK.y
	var t := Fort.WALL_T
	# The deck, on beams and four pillars.
	var mid := Vector3(0, TOP - 0.2, -t * 0.5 - (deep - t) * 0.5)
	l.box(mid + Vector3.DOWN * 0.03, Vector3(half * 2.0, 0.4, deep - t), OAK) # (a finger lower than the walk it meets)
	for k in 7:
		l.box(Vector3(-half + 0.6 + k * (half * 2.0 - 1.2) / 6.0, TOP - 0.5, mid.z), Vector3(0.22, 0.24, deep - t), OAK_DARK)
	b.collider(mid, Vector3(half * 2.0, 0.4, deep - t))
	for x: float in [-half + 0.35, half - 0.35]:
		l.prism(Vector3(x, -0.4, -deep + 0.35), Vector3(x, TOP - 0.4, -deep + 0.35), 0.34, 0.28, 6, GRANITE_DARK)
		b.solid(Vector3(x, (TOP - 0.8) * 0.5, -deep + 0.35), Vector3(0.6, TOP - 0.4, 0.6))
	# Its rail of brass round the back, open where the stair comes up (+X).
	for s: Array in [[Vector3(-half + 0.08, 0, -deep + t * 0.5 - 0.6), Vector3(-half + 0.08, 0, -t * 0.5)], [Vector3(-half, 0, -deep + 0.5), Vector3(half, 0, -deep + 0.5)]]:
		var a: Vector3 = s[0]
		var c: Vector3 = s[1]
		var posts := maxi(2, int(a.distance_to(c) / 1.4))
		for k in posts + 1:
			var p := a.lerp(c, float(k) / posts)
			l.prism(p + Vector3.UP * TOP, p + Vector3.UP * (TOP + 1.0), 0.05, 0.05, 5, BRASS_DARK)
		l.prism(a + Vector3.UP * (TOP + 1.0), c + Vector3.UP * (TOP + 1.0), 0.06, 0.06, 5, BRASS)
		l.prism(a + Vector3.UP * (TOP + 0.55), c + Vector3.UP * (TOP + 0.55), 0.035, 0.035, 5, BRASS_DARK)
		var size := Vector3(maxf(absf(a.x - c.x), 0.12), 1.0, maxf(absf(a.z - c.z), 0.12))
		b.collider((a + c) * 0.5 + Vector3.UP * (TOP + 0.5), size)
	# The towers beside the gateway, outside: pilasters with a lamp each, and the arch between.
	for side: float in [-1.0, 1.0]:
		var x := side * (Fort.GATE_W * 0.5 + 0.95)
		l.box(Vector3(x, (TOP + 0.1) * 0.5 - 0.8, t * 0.5 + 0.55), Vector3(1.7, TOP + 0.1 + 1.6, 1.3), GRANITE_PALE.darkened(0.12))
		l.box(Vector3(x, TOP + 0.02, t * 0.5 + 0.55), Vector3(2.0, 0.3, 1.6), GRANITE_PALE)
		snow_on(l, Vector3(x, TOP + 0.02, t * 0.5 + 0.55), Vector3(2.0, 0.3, 1.6), 0.2)
		for k in 3:
			l.box(Vector3(x, 1.2 + k * 1.9, t * 0.5 + 1.2), Vector3(1.8, 0.22, 0.1), BRASS_DARK)
		b.solid(Vector3(x, (TOP + 0.1) * 0.5, t * 0.5 + 0.55), Vector3(1.7, TOP + 0.1, 1.3))
		l.prism(Vector3(x, 3.6, t * 0.5 + 1.2), Vector3(x, 3.75, t * 0.5 + 1.75), 0.06, 0.05, 5, IRON)
		l.prism(Vector3(x, 3.5, t * 0.5 + 1.75), Vector3(x, 3.66, t * 0.5 + 1.75), 0.24, 0.1, 6, BRASS)
		var glow := LowPoly.new()
		glow.base = b.xf
		glow.prism(Vector3(x, 2.98, t * 0.5 + 1.75), Vector3(x, 3.5, t * 0.5 + 1.75), 0.14, 0.2, 6, LAMP)
		b.shine(glow)
		_lamp(b, b.xf * Vector3(x, 3.2, t * 0.5 + 1.9), 2.6, 10.0)
	# The Navy's colours down the inside of the wall, on the side the stair leaves free: a rod let into the
	# stone, the cloth against it, and the star sewn on.
	l.box(Vector3(-6.2, 5.25, -t * 0.5 - 0.06), Vector3(1.5, 0.12, 0.2), BRASS)
	l.box(Vector3(-6.2, 3.4, -t * 0.5 - 0.02), Vector3(1.3, 3.6, 0.1), NAVY)
	for k in 4:
		l.turned_box(Vector3(-6.2, 3.9, -t * 0.5 - 0.075), Vector3(0.11, 1.0, 0.03 + 0.008 * k), STAR.darkened(0.25), Basis(Vector3.BACK, k * PI / 4.0))
	l.box(Vector3(0, Fort.GATE_H + 0.4, t * 0.5 + 0.2), Vector3(Fort.GATE_W + 0.6, 0.8, 0.4), GRANITE_PALE)
	_great_gun(l, Vector3(0, TOP, -0.35))
	b.collider(Vector3(0, TOP + 0.8, -0.3), Vector3(1.7, 1.6, 2.4))
	_keep(b, l)
	_gate(b, g, frame, out)
	# The stair.
	var side_way := GelmarLand.side(GelmarLand.GATES[g])
	var long := 8.8
	var foot := GelmarLand.by_gate(g, GelmarLand.CURTAIN - 2.5, half + long)
	b.xf = Transform3D(Basis(out * -1.0, Vector3.UP, side_way), foot)
	b.stairs(long, TOP, 2.4)
	b.xf = Transform3D.IDENTITY


## A great gun of the Navy: a long barrel of blued iron hooped in brass, on a carriage that turns on a ring, a
## star's glow in its breech.
static func _great_gun(l: LowPoly, at: Vector3) -> void:
	l.prism(at, at + Vector3.UP * 0.16, 1.5, 1.5, 16, BRASS_DARK)
	l.prism(at + Vector3.UP * 0.16, at + Vector3.UP * 0.34, 1.25, 1.2, 16, IRON)
	for side: float in [-1.0, 1.0]:
		l.box(at + Vector3(side * 0.52, 0.85, -0.1), Vector3(0.2, 1.1, 1.9), OAK_DARK)
		l.prism(at + Vector3(side * 0.42, 1.2, 0), at + Vector3(side * 0.7, 1.2, 0), 0.24, 0.24, 10, BRASS)
	var breech := at + Vector3(0, 1.12, -1.25)
	var mouth := at + Vector3(0, 1.5, 3.0)
	var way := (mouth - breech).normalized()
	l.prism(breech, breech + way * 1.7, 0.42, 0.38, 12, IRON.lightened(0.05))
	l.prism(breech + way * 1.7, mouth, 0.33, 0.25, 12, IRON.lightened(0.1))
	for k: Array in [[0.0, 0.47], [0.55, 0.45], [1.65, 0.42], [2.4, 0.36], [3.2, 0.33], [4.15, 0.36]]:
		l.prism(breech + way * (k[0] as float), breech + way * ((k[0] as float) + 0.16), k[1], k[1], 12, BRASS)
	l.ovoid(breech - way * 0.15, Vector3(0.3, 0.3, 0.26), BRASS, BRASS_DARK, 4, 10)
	l.prism(breech - way * 0.4 + Vector3(-0.3, 0, 0), breech - way * 0.4 + Vector3(0.3, 0, 0), 0.05, 0.05, 6, BRASS)


func _gate_name(g: int) -> String:
	return GelmarLand.NAMES[g]


func _gate(b: MapBuilder, g: int, frame: Transform3D, out: Vector3) -> void:
	var node := Node3D.new()
	node.name = "Gate%d" % g
	node.transform = frame
	b.w.add_child(node)
	var rows: Array[Node3D] = []
	const ROWS := 5
	for r in ROWS:
		var row := LowPoly.built()
		var y := (r + 0.5) * Fort.GATE_H / ROWS
		var x := -Fort.GATE_W * 0.5 + 0.34
		var k := 0
		while x < Fort.GATE_W * 0.5:
			row.box(Vector3(x, y, 0), Vector3(0.62, Fort.GATE_H / ROWS, 0.36), OAK.lightened(0.05 * (k % 3)).darkened(0.05 * (r % 2)))
			x += 0.68
			k += 1
		for side: float in [0.21, -0.21]:
			row.box(Vector3(0, y, side), Vector3(Fort.GATE_W, 0.14, 0.08), BRASS_DARK)
			for q in 5:
				row.prism(Vector3(-2.2 + q * 1.1, y, side), Vector3(-2.2 + q * 1.1, y, side + signf(side) * 0.09), 0.09, 0.05, 6, BRASS)
		var mi := MeshInstance3D.new()
		mi.mesh = row.commit()
		StaticBatch.wear(mi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mi)
		rows.append(mi)
	b.w.fort.add_gate_at(_gate_name(g), frame.origin, out, node, rows, 4.4, 0.47) # (its name over the great gun, not in it; the wood it needs before the lintel, not behind it)


## The splinter of Astravale's star, held in a cradle of brass over a stepped plinth, two rings turning round
## it: what the whole fort is built to keep, and what is waking the sea.
func _splinter(b: MapBuilder) -> void:
	var l := _put(b, Transform3D(Basis.IDENTITY, GelmarLand.HEART))
	for k in 3:
		l.prism(Vector3(0, k * 0.3 - 0.3, 0), Vector3(0, k * 0.3 + 0.12, 0), 3.7 - k * 0.7, 3.6 - k * 0.7, 18, GRANITE_PALE.darkened(0.08 * k))
		l.prism(Vector3(0, k * 0.3 + 0.1, 0), Vector3(0, k * 0.3 + 0.15, 0), 3.64 - k * 0.7, 3.64 - k * 0.7, 18, BRASS_DARK)
	for k in 6:
		var a := TAU * k / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		MapAstra.rib(l, MapAstra.bend(d * 2.3 + Vector3.UP * 0.5, d * 3.1 + Vector3.UP * 3.4, d * 1.1 + Vector3.UP * 6.4, 7), 0.2, 0.07, BRASS_DARK, BRASS, 6)
	l.prism(Vector3(0, 6.3, 0), Vector3(0, 6.5, 0), 1.2, 1.2, 14, BRASS)
	l.prism(Vector3(0, 6.5, 0), Vector3(0, 7.6, 0), 0.7, 0.02, 10, BRASS_DARK)
	b.solid(Vector3(0, 0.6, 0), Vector3(3.6, 1.2, 3.6))
	_keep(b, l)
	var holder := Node3D.new()
	holder.name = "StarSplinter"
	holder.position = GelmarLand.HEART + Vector3.UP * 3.5
	b.w.add_child(holder)
	var gem := LowPoly.new()
	gem.prism(Vector3(0, -0.25, 0), Vector3(0.12, 1.75, 0.05), 0.82, 0.0, 6, STAR)
	gem.prism(Vector3(0, -0.25, 0), Vector3(-0.1, -1.7, 0), 0.82, 0.0, 6, STAR.darkened(0.12))
	gem.prism(Vector3(0.3, -0.1, 0.3), Vector3(0.9, 1.0, 0.7), 0.3, 0.0, 5, STAR.lightened(0.2))
	gem.prism(Vector3(-0.3, 0.0, -0.2), Vector3(-0.95, 0.7, -0.6), 0.28, 0.0, 5, STAR)
	var spin := Node3D.new()
	holder.add_child(spin)
	var star := MeshInstance3D.new()
	star.mesh = gem.commit()
	star.material_override = MagitechLook.crystal_material()
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(star)
	b.w.add_spinner(spin, Vector3.UP, 0.35)
	for k in 2:
		var ring := LowPoly.new()
		NavyLook._hoop(ring, Vector3.ZERO, Vector3.UP, 1.75 + k * 0.4, 0.06, BRASS, 28)
		for q in 3 + k:
			var a := TAU * q / (3 + k)
			ring.ovoid(Vector3(sin(a), 0, cos(a)) * (1.75 + k * 0.4), Vector3.ONE * 0.13, STAR, BRASS, 3, 6)
		var turning := Node3D.new()
		turning.rotation = Vector3(0.5 - k * 0.9, 0, 0.35 + k * 0.3)
		holder.add_child(turning)
		var mi := MeshInstance3D.new()
		mi.mesh = ring.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		turning.add_child(mi)
		b.w.add_spinner(mi, Vector3.UP, 0.7 - k * 1.3)
	b.w.add_glow(GelmarLand.HEART + Vector3.UP * 3.6, STAR, 9.0, 260.0)
	b.w.add_lamp(GelmarLand.HEART + Vector3.UP * 4.6, Color(1.0, 0.72, 0.4), 7.0, 30.0, 1.0)
	b.w.fort.set_heart(GelmarLand.HEART, holder, "Star Splinter", 4.4)


## What the garrison lives among: a longhouse in each arrowhead, tents, lamps, guns under canvas, sledges.
func _courtyard(b: MapBuilder) -> void:
	for n in 3:
		var a := GelmarLand.ridge(n)
		var out := GelmarLand.way(a)
		_longhouse(b, facing(GelmarLand.at(a, 33.5, GelmarLand.FLOOR), -out), n)
		for side: float in [-1.0, 1.0]:
			b.xf = facing(GelmarLand.at(a, 19.0, GelmarLand.FLOOR) + GelmarLand.side(a) * side * 6.5, -out)
			CampanaBuilder.gas_lamp(b)
			b.w.add_lamp(b.xf * Vector3(0, 3.3, 0), LAMP, 2.4, 9.0, 1.3)
			b.solid(Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 0.3))
	# Tents, sledges and stores, each in a place of its own clear of the ways from gates to splinter.
	for s: Array in [[0.62, 19.5, "sledge"], [-0.62, 20.0, "tent"], [2.72, 20.0, "crates"], [1.5, 20.5, "tent"], [3.58, 20.5, "sledge"], [4.85, 20.0, "crates"], [0.98, 41.0, "gun"], [1.12, 41.0, "gun"], [3.08, 41.0, "gun"], [3.21, 41.0, "gun"], [5.17, 41.0, "gun"], [5.3, 41.0, "gun"]]:
		var at := GelmarLand.at(s[0], s[1], GelmarLand.FLOOR)
		b.xf = facing(at, GelmarLand.way(s[0]) * (1.0 if s[2] == "gun" else -1.0))
		match s[2]:
			"tent":
				CampanaBuilder.tent(b, 3.4)
			"gun":
				CampanaBuilder.field_gun(b)
			"crates":
				_crates(b)
			"sledge":
				_sledge(b)
	b.xf = Transform3D.IDENTITY
	b.stand_at(Transform3D(Basis.IDENTITY, GelmarLand.at(3.95, 13.0, GelmarLand.FLOOR)))
	b.bonfire()
	b.xf = Transform3D.IDENTITY


## The ship that brought the splinter, moored to its mast over the north of the court and frozen there, its
## lamps still lit: what one sees first from anywhere on the ice.
func _moored(b: MapBuilder) -> void:
	b.xf = Transform3D(Basis.IDENTITY, GelmarLand.at(PI + 0.2, 20.5, GelmarLand.FLOOR))
	CampanaBuilder.mooring_mast(b, 17.0)
	b.xf = Transform3D.IDENTITY
	var out := GelmarLand.way(PI + 0.12)
	var at := GelmarLand.at(PI + 0.14, 37.0, GelmarLand.FLOOR + 14.5)
	var ship := Node3D.new()
	ship.name = "Moored"
	ship.transform = Transform3D(Basis.looking_at(out, Vector3.UP), at)
	b.w.add_child(ship)
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = Airship.hull_mesh(Airship.KIND_GUN) if k == 0 else Airship.lamps_mesh(Airship.KIND_GUN)
		if k == 1:
			mi.material_override = MesenllaModels.glow_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ship.add_child(mi)
	# Frost on it: snow along the top of its envelope, icicles from its keel as long as a man.
	var l := LowPoly.built()
	var top: float = Airship.ENVELOPE_UP[Airship.KIND_GUN]
	for k in 26:
		var z := -11.0 + k * 0.88
		l.prism(Vector3(sin(k * 2.4) * 1.1, -0.4 - 0.3 * absf(sin(k)), z), Vector3(sin(k * 2.4) * 1.1, -1.6 - 1.2 * absf(sin(k * 1.7)), z), 0.12, 0.0, 4, ICE_PALE)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * (2.6 + 0.4 * sin(k * 1.3)), top - 1.6, z), Vector3(s * (2.6 + 0.4 * sin(k * 1.3)), top - 2.6 - 0.7 * absf(sin(k * 2.1)), z), 0.1, 0.0, 4, ICE_PALE)
	var rime := MeshInstance3D.new()
	rime.mesh = l.commit()
	rime.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(rime)
	b.w.add_glow(at + Vector3.UP * 1.0, LAMP, 5.0, 260.0)


func _longhouse(b: MapBuilder, frame: Transform3D, n: int) -> void:
	var l := _put(b, frame)
	var w := 9.0
	var d := 5.2
	var h := 2.7
	l.box(Vector3(0, h * 0.5 - 0.2, 0), Vector3(w, h + 0.4, d), OAK)
	for k in 9:
		l.box(Vector3(-w * 0.5 + k * w / 8.0, h * 0.5, d * 0.5 + 0.03), Vector3(0.16, h, 0.1), OAK_DARK)
	l.box(Vector3(0, 0.25, 0), Vector3(w + 0.3, 0.9, d + 0.3), GRANITE_DARK)
	b.solid(Vector3(0, h * 0.5 + 0.6, 0), Vector3(w, h + 1.6, d))
	# A steep roof deep in snow, its ridge beam brass-shod, a chimney smoking.
	for side: float in [-1.0, 1.0]:
		l.turned_box(Vector3(0, h + 1.05, side * d * 0.29), Vector3(w + 0.9, 0.2, d * 0.78), OAK_DARK, Basis(Vector3.RIGHT, side * 0.72))
		l.turned_box(Vector3(0, h + 1.24, side * d * 0.29), Vector3(w + 0.7, 0.26, d * 0.74), SNOW, Basis(Vector3.RIGHT, side * 0.72))
		l.gable(Vector3(side * w * 0.5, h, -d * 0.5), Vector3(side * w * 0.5, h, d * 0.5), Vector3(side * w * 0.5, h + 2.0, 0), OAK.darkened(0.12))
	l.prism(Vector3(-w * 0.5 - 0.6, h + 2.15, 0), Vector3(w * 0.5 + 0.6, h + 2.15, 0), 0.15, 0.15, 6, BRASS_DARK)
	l.box(Vector3(w * 0.28, h + 2.1, -1.0), Vector3(0.8, 2.2, 0.8), GRANITE_DARK)
	l.box(Vector3(w * 0.28, h + 3.25, -1.0), Vector3(0.95, 0.16, 0.95), SNOW)
	# The door, and lit windows with brass frames.
	l.box(Vector3(0, 1.1, d * 0.5 + 0.13), Vector3(1.3, 2.2, 0.14), OAK_DARK.lightened(0.08))
	l.box(Vector3(0, 2.3, d * 0.5 + 0.12), Vector3(1.7, 0.18, 0.24), BRASS)
	var g := LowPoly.built()
	g.base = b.xf
	for x: float in [-3.1, -1.7, 1.7, 3.1]:
		l.box(Vector3(x, 1.65, d * 0.5 + 0.06), Vector3(0.95, 0.95, 0.1), BRASS_DARK)
		g.box(Vector3(x, 1.65, d * 0.5 + 0.12), Vector3(0.74, 0.74, 0.03), LAMP.darkened(0.12))
		l.box(Vector3(x, 1.65, d * 0.5 + 0.14), Vector3(0.05, 0.74, 0.03), BRASS_DARK)
		l.box(Vector3(x, 1.65, d * 0.5 + 0.14), Vector3(0.74, 0.05, 0.03), BRASS_DARK)
	b.shine(g)
	b.w.add_lamp(frame * Vector3(0, 1.8, d * 0.5 + 1.2), LAMP, 2.6, 8.0, 1.3)
	# Firewood stacked by the wall: what gates are mended with.
	for k in 11:
		l.prism(Vector3(-w * 0.5 - 0.5, 0.14 + (k / 4) * 0.28, -1.5 + (k % 4) * 0.3 + (k / 4) * 0.12), Vector3(-w * 0.5 - 0.5 + 0.02, 0.14 + (k / 4) * 0.28, -1.5 + (k % 4) * 0.3 + (k / 4) * 0.12) + Vector3(-1.0, 0, 0), 0.165, 0.165, 6, OAK.lightened(0.12))
	_keep(b, l)
	if n < 3:
		b.w.wood_spots.append(frame * Vector3(-w * 0.5 - 1.4, 0, 0.6))


func _crates(b: MapBuilder) -> void:
	var l := b.mesh()
	for c: Array in [[Vector3(0, 0.55, 0), 1.1, 0.1], [Vector3(1.25, 0.45, 0.2), 0.9, -0.3], [Vector3(0.25, 1.45, 0.05), 0.75, 0.5], [Vector3(-1.1, 0.4, -0.2), 0.8, 0.25]]:
		var s := Vector3.ONE * (c[1] as float)
		l.turned_box(c[0], s, OAK, Basis(Vector3.UP, c[2]))
		l.turned_box(c[0], s * Vector3(1.03, 0.14, 1.03), BRASS_DARK, Basis(Vector3.UP, c[2]))
		l.turned_box((c[0] as Vector3) + Vector3.UP * (s.y * 0.5 + 0.05), Vector3(s.x * 0.95, 0.1, s.z * 0.95), SNOW, Basis(Vector3.UP, c[2]))
	b.add(l)
	b.solid(Vector3(0.05, 0.6, 0), Vector3(3.2, 1.2, 1.3))


func _sledge(b: MapBuilder) -> void:
	var l := b.mesh()
	for side: float in [-0.6, 0.6]:
		MapAstra.rib(l, MapAstra.bend(Vector3(side, 0.08, -1.7), Vector3(side, 0.04, 1.0), Vector3(side, 0.9, 1.9), 6), 0.07, 0.05, IRON, Color(0, 0, 0, 0), 5)
		for z: float in [-1.2, 0.0, 1.0]:
			l.prism(Vector3(side, 0.1, z), Vector3(side * 0.9, 0.5, z), 0.05, 0.05, 5, OAK_DARK)
	for k in 5:
		l.box(Vector3(-0.56 + k * 0.28, 0.54, -0.2), Vector3(0.24, 0.07, 2.9), OAK.lightened(0.05 * (k % 2)))
	l.box(Vector3(0, 0.95, -0.5), Vector3(1.1, 0.75, 1.5), NAVY.lightened(0.05))
	l.box(Vector3(0, 1.36, -0.5), Vector3(1.05, 0.1, 1.45), SNOW)
	for z: float in [-0.95, -0.05]:
		l.box(Vector3(0, 0.96, z), Vector3(1.16, 0.8, 0.09), BRASS_DARK)
	b.add(l)
	b.solid(Vector3(0, 0.7, -0.1), Vector3(1.5, 1.4, 3.2))


# --- The sea -------------------------------------------------------------------------------------------

## A slab of ice stood on end or thrown down.
func _slab(l: LowPoly, at: Vector3, size: Vector3, turn: Basis) -> void:
	var col := ICE.lerp(ICE_DEEP, _rng.randf() * 0.7).lerp(ICE_PALE, _rng.randf() * 0.5)
	l.turned_box(at, size, col, turn)
	if turn.y.y > 0.72:
		l.turned_box(at + turn.y * (size.y * 0.5 + 0.05), Vector3(size.x * 0.96, 0.14, size.z * 0.96), SNOW, turn)


## The ridges that part the three fields: slabs the sea has pushed up on one another, higher than a house in
## places, with men of the four armies still half in them.
func _ridges(b: MapBuilder) -> void:
	for n in 3:
		var a := GelmarLand.ridge(n)
		var out := GelmarLand.way(a)
		var side := GelmarLand.side(a)
		var l := b.mesh()
		l.reads = {Grain.STONE: Grain.ROCK, Grain.IRON: Grain.ROCK}
		var far := GelmarLand.RIDGE_NEAR
		while far < GelmarLand.RIDGE_FAR:
			var k := (far - GelmarLand.RIDGE_NEAR) / (GelmarLand.RIDGE_FAR - GelmarLand.RIDGE_NEAR)
			var ground := GelmarLand.height(out.x * far, out.z * far, 0.0)
			var high := lerpf(2.4, 5.6, sin(k * PI)) * _rng.randf_range(0.75, 1.3)
			for q in 4:
				var off := side * _rng.randf_range(-1.0, 1.0) * GelmarLand.RIDGE_HALF * 0.72 + out * _rng.randf_range(-1.1, 1.1)
				var lean := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.85, 0.85))
				var tall := high * _rng.randf_range(0.45, 1.05)
				_slab(l, out * far + off + Vector3.UP * (ground + tall * 0.34), Vector3(_rng.randf_range(1.6, 3.4), tall, _rng.randf_range(0.5, 1.1)), lean)
			_slab(l, out * far + side * _rng.randf_range(-3.0, 3.0) + Vector3.UP * (ground + 0.2), Vector3(_rng.randf_range(2.0, 3.6), 0.5, _rng.randf_range(1.8, 3.0)), Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.2, 0.2)))
			l.ovoid(out * far + side * _rng.randf_range(-2.6, 2.6) + Vector3.UP * ground, Vector3(_rng.randf_range(1.4, 2.6), 0.6, _rng.randf_range(1.0, 1.8)), SNOW, SNOW.darkened(0.15), 3, 8)
			far += 2.3
		b.add(l)
		# Solid all along, and shut to every way over it.
		far = GelmarLand.RIDGE_NEAR + 1.5
		while far < GelmarLand.RIDGE_FAR:
			var ground := GelmarLand.height(out.x * far, out.z * far, 0.0)
			b.w.add_solid_xf(facing(out * far + Vector3.UP * (ground + 1.7), out), Vector3(GelmarLand.RIDGE_HALF * 2.0, 3.4, 3.2))
			far += 3.0
		b.w.add_barrier_xf(facing(out * (GelmarLand.RIDGE_NEAR + GelmarLand.RIDGE_FAR) * 0.5 + Vector3.UP * 5.0, out), Vector3(GelmarLand.RIDGE_HALF * 1.6, 9.0, GelmarLand.RIDGE_FAR - GelmarLand.RIDGE_NEAR))
		for k in 5:
			var one := b.mesh()
			var at := out * (58.0 + k * 8.0) + side * (GelmarLand.RIDGE_HALF + 0.35) * (1.0 if k % 2 else -1.0)
			_frozen_man(one, Transform3D(Basis(Vector3.UP, atan2(side.x, side.z) + (0.0 if k % 2 else PI) + _rng.randf_range(-0.4, 0.4)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.3, 0.1)), at + Vector3.UP * (GelmarLand.height(at.x, at.z, 0.0) - _rng.randf_range(0.2, 0.7))), (n + k) % 3)
			b.add(one)


## Someone of an old army, standing in the ice as it took him.
func _frozen_man(l: LowPoly, frame: Transform3D, army: int) -> void:
	l.base = frame
	var body := ICE_DEEP.darkened(0.25)
	var pale := ICE.darkened(0.1)
	l.prism(Vector3(-0.17, 0, 0), Vector3(-0.14, 0.85, 0), 0.12, 0.14, 6, body)
	l.prism(Vector3(0.17, 0, 0.12), Vector3(0.14, 0.85, 0), 0.12, 0.14, 6, body)
	l.prism(Vector3(0, 0.8, 0), Vector3(0, 1.5, 0.04), 0.27, 0.34, 7, body)
	l.prism(Vector3(0, 1.42, 0.03), Vector3(0, 1.66, 0.06), 0.1, 0.09, 6, body)
	l.ovoid(Vector3(0, 1.78, 0.06), Vector3(0.2, 0.24, 0.21), pale, body, 4, 8)
	l.prism(Vector3(0.33, 1.42, 0), Vector3(0.55, 1.75, 0.35), 0.1, 0.07, 5, body)
	l.prism(Vector3(-0.33, 1.42, 0), Vector3(-0.5, 1.05, 0.4), 0.1, 0.07, 5, body)
	match army:
		0: # the Bronze Legion
			l.box(Vector3(-0.42, 0.95, 0.42), Vector3(0.75, 1.15, 0.08), Color(0.36, 0.42, 0.4))
			l.box(Vector3(0, 2.08, 0.02), Vector3(0.07, 0.2, 0.5), Color(0.38, 0.3, 0.36))
			l.prism(Vector3(0.56, 0.4, 0.38), Vector3(0.56, 3.0, 0.38), 0.025, 0.02, 5, pale)
		1: # the north
			l.prism(Vector3(-0.45, 1.05, 0.38), Vector3(-0.45, 1.05, 0.46), 0.46, 0.46, 12, Color(0.32, 0.38, 0.46))
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 0.17, 1.9, 0.06), Vector3(s * 0.38, 2.2, 0.06), 0.06, 0.0, 5, ICE_PALE)
			l.prism(Vector3(0.56, 1.2, 0.38), Vector3(0.56, 2.4, 0.38), 0.03, 0.03, 5, pale)
			l.box(Vector3(0.56, 2.25, 0.52), Vector3(0.05, 0.36, 0.3), pale)
		2: # the steppe
			l.prism(Vector3(0, 1.93, 0.05), Vector3(0, 2.3, 0.02), 0.24, 0.02, 8, Color(0.36, 0.34, 0.4))
			l.prism(Vector3(0.56, 1.0, 0.14), Vector3(0.58, 1.75, 0.38), 0.03, 0.02, 5, pale)
			l.prism(Vector3(0.58, 1.75, 0.38), Vector3(0.56, 2.5, 0.14), 0.02, 0.02, 5, pale)
	l.base = Transform3D.IDENTITY


## Wood from the ships that tried, on the rock's shore; snow-buried stones.
func _shore(b: MapBuilder) -> void:
	for n in 9:
		var a: float = GelmarLand.GATES[n / 3] + [0.37, 0.93, -0.37][n % 3] # clear of ships, riders and ridges
		var far := 56.2 # (where the shore falls evenly: at its brow a keel hangs in the air)
		var at := GelmarLand.at(a, far)
		at.y = b.terrain.ground_height(at.x, at.z)
		var l := _put(b, _lying(b.terrain, at + Vector3.DOWN * (0.3 if n % 3 == 0 else 0.08), a + PI * 0.5 + _rng.randf_range(-0.2, 0.2)))
		if n % 3 == 0:
			_ribs(l, 5, 1.0)
			b.solid(Vector3(0, 0.6, 0), Vector3(1.2, 1.2, 4.6))
		else:
			for k in 6:
				l.turned_box(Vector3(_rng.randf_range(-0.45, 0.45), -0.04 + k * 0.07, _rng.randf_range(-0.4, 0.4)), Vector3(0.28, 0.1, _rng.randf_range(1.8, 3.0)), OAK.darkened(_rng.randf() * 0.3), Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.12, 0.12)))
			l.ovoid(Vector3(0.2, 0.0, 0.1), Vector3(1.35, 0.32, 1.15), SNOW, SNOW.darkened(0.1), 3, 7)
		_keep(b, l)
		b.w.wood_spots.append(at + GelmarLand.way(a) * 1.8)
	var stones := b.mesh()
	for n in 70:
		var a := _rng.randf() * TAU
		var near_gate := INF
		for g: float in GelmarLand.GATES:
			near_gate = minf(near_gate, absf(angle_difference(a, g)))
		if near_gate < 0.22:
			continue
		var at := GelmarLand.at(a, _rng.randf_range(51.0, 58.5))
		at.y = b.terrain.ground_height(at.x, at.z)
		var r := _rng.randf_range(0.5, 1.5)
		if GelmarLand.in_a_lane(at, 1.9 + r): # (ships and riders went through them)
			continue
		stones.ovoid(at + Vector3.UP * r * 0.1, Vector3(r, r * 0.8, r * 0.85), GRANITE.lerp(SNOW, 0.35), GRANITE_DARK, 3, 7, Basis(Vector3.UP, a))
		stones.ovoid(at + Vector3.UP * r * 0.55, Vector3(r * 0.8, r * 0.38, r * 0.66), SNOW, SNOW.darkened(0.08), 3, 7, Basis(Vector3.UP, a))
		if r > 0.9:
			b.w.add_solid(at + Vector3.UP * 0.5, Vector3(r * 1.3, 1.2, r * 1.3))
	b.add(stones)


## A frame lying on the land as the land lies, turned by `turn`.
static func _lying(t: Terrain, at: Vector3, turn: float) -> Transform3D:
	var up := Vector3(t.ground_height(at.x - 1.0, at.z) - t.ground_height(at.x + 1.0, at.z), 2.0, t.ground_height(at.x, at.z - 1.0) - t.ground_height(at.x, at.z + 1.0)).normalized()
	return Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, turn), at)


## The ribs of a longship, its planks gone.
func _ribs(l: LowPoly, count: int, size: float) -> void:
	l.prism(Vector3(0, 0.1, -count * 0.55 * size), Vector3(0, 0.1, count * 0.55 * size), 0.16 * size, 0.16 * size, 5, OAK_DARK)
	for k in count:
		var z := (k - (count - 1) * 0.5) * 1.0 * size
		var wide := (1.5 - absf(k - (count - 1) * 0.5) * 0.28) * size
		for side: float in [-1.0, 1.0]:
			MapAstra.rib(l, MapAstra.bend(Vector3(0, 0.1, z), Vector3(side * wide, 0.3 * size, z), Vector3(side * wide * 0.95, 1.7 * size, z), 5), 0.11 * size, 0.05 * size, OAK.darkened(0.1), Color(0, 0, 0, 0), 5)


## What lies out on the sea: the hulls of three fleets where the ice took them, each behind a ridge, and past
## them the great bergs, blue in the fog.
func _beyond(b: MapBuilder) -> void:
	for n in 3:
		var a := GelmarLand.ridge(n)
		var out := GelmarLand.way(a)
		var at := out * 123.0
		var l := _put(b, Transform3D(Basis(Vector3.UP, a + 1.2) * Basis(Vector3.BACK, 0.32), at + Vector3.DOWN * 0.6))
		_ribs(l, 9, 2.3)
		l.prism(Vector3(0, 0.6, 0), Vector3(0.6, 11.5, 0.8), 0.34, 0.18, 7, OAK_DARK)
		l.prism(Vector3(-3.4, 8.4, 0.4), Vector3(4.2, 9.4, 0.9), 0.16, 0.12, 6, OAK_DARK)
		for k in 5: # what is left of its sail, stiff with frost
			var yard := func(x: float) -> Vector3: return Vector3(-3.4, 8.36, 0.4).lerp(Vector3(4.2, 9.36, 0.9), (x + 3.4) / 7.6)
			l.gable(yard.call(-2.8 + k * 1.4), yard.call(-1.5 + k * 1.4), Vector3(-2.4 + k * 1.4, 5.0 + (k * 7 % 3), 0.9), ICE_PALE.lerp(Color(0.5, 0.2, 0.2), 0.35))
		_keep(b, l)
		b.w.add_solid(at + Vector3.UP * 2.0, Vector3(9.0, 5.0, 9.0))
	var far := b.mesh()
	for n in 46:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(118.0, 235.0)
		var size := _rng.randf_range(4.0, 13.0) * (0.7 + d / 240.0)
		var at := GelmarLand.at(a, d)
		for k in 3:
			var turn := Basis(Vector3.UP, _rng.randf() * TAU)
			var o := turn * Vector3(size * 0.45 * k, 0, 0)
			var tall := size * _rng.randf_range(0.5, 1.15) / (1 + k * 0.6)
			far.prism(at + o + Vector3.DOWN, at + o + Vector3(size * 0.12, tall, 0), size * 0.62 / (1 + k * 0.4), size * 0.16, 5 + k, ICE.lerp(ICE_DEEP, _rng.randf() * 0.6))
			far.ovoid(at + o + Vector3(size * 0.11, tall, 0), Vector3(size * 0.22, size * 0.06, size * 0.22), SNOW, SNOW.darkened(0.2), 2, 6)
	b.add(far)
	# Low drifts and broken pieces where the armies gather, none of them in the way.
	var near := b.mesh()
	for n in 60:
		var at := GelmarLand.at(_rng.randf() * TAU, _rng.randf_range(90.0, 116.0))
		if _rng.randf() < 0.5:
			near.ovoid(at, Vector3(_rng.randf_range(1.5, 4.0), 0.35, _rng.randf_range(1.0, 2.6)), SNOW, SNOW.darkened(0.12), 3, 8, Basis(Vector3.UP, _rng.randf() * TAU))
		else:
			_slab(near, at + Vector3.UP * 0.1, Vector3(_rng.randf_range(1.0, 2.4), 0.35, _rng.randf_range(0.8, 1.6)), Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.RIGHT, _rng.randf_range(-0.3, 0.3)))
	b.add(near)
