@tool
class_name MapTornada
extends TornadaKit
## Tornada (docs/TORNADA.md), the Empire's capital the night the Ferrals came: six districts round Crown Hill, each known
## from afar by what stands over it, and each with two faces (TornadaFaces), the Empire's and theirs.

var _cloths: SurfaceTool # of the face being built, what hangs in it


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 1910
	for i in TornadaLand.COUNT:
		w.map_marks.append({"at": TornadaLand.centre(i), "name": TornadaLand.NAMES[i], "label_offset": 0.0})
	_begin(TornadaLand.AVENUE)
	for n in 4:
		w.start_spots.append(_p(b, -8.0 + (n % 2) * 2.0, 6.0 + (n / 2) * 2.4))
	_ramparts(b)
	_canal(b)
	_avenues(b)
	for h: Array in TornadaLand.houses():
		_finca(b, h)
	for i in TornadaLand.RING:
		_plaza(b, i)
	_station(b)
	_market(b)
	_works(b)
	_docks(b)
	_arsenal(b)
	_academy(b)
	_crown(b)
	_city_wall(b)
	_beyond(b)
	_rng.seed = 1911
	_loot(b)
	_lay_works(b)
	_lay_details(b)
	w.faces = TornadaFaces.new(w)
	w.add_child(w.faces)
	for i in TornadaLand.COUNT:
		for face in 2:
			_rng.seed = 1920 + i * 2 + face
			w.faces.part(b, i, face, _face.bind(b, i, face))


func _mesh_at(b: MapBuilder, i: int, u: float, v: float, turn := 0.0) -> LowPoly:
	_begin(i)
	return _stand(b, u, v, turn)


# --- The land's edges ---------------------------------------------------------------------------------------------------

## The walls between one town and the next, and down to the canal, from the lines the ground was cut along (LandCut).
func _ramparts(b: MapBuilder) -> void:
	var c := b.terrain.borders
	for k in range(0, c.size(), LandCut.FLOATS):
		var mid := Vector3((c[k] + c[k + 2]) * 0.5, 0, (c[k + 1] + c[k + 3]) * 0.5)
		var faces := LandCut.faces(c, k)
		if faces.is_empty():
			continue
		var wet := minf(c[k + 4], c[k + 6]) < -0.5
		var tone := (STONE_DARK if wet else STONE.lerp(STONE_DARK, 0.5)).lightened(0.04 * sin(mid.x * 0.3 + mid.z * 0.2))
		b.xf = Transform3D(Basis.IDENTITY, mid)
		var l := b.cell()
		l.base = Transform3D.IDENTITY
		for f: Array in faces:
			_flat(l, f[0], f[1], tone, Grain.BLOCKS)
		var tall := minf(absf(c[k + 4] - c[k + 6]), absf(c[k + 5] - c[k + 7]))
		if tall < 0.6 or (c[k + 4] - c[k + 6]) * (c[k + 5] - c[k + 7]) < 0.0:
			continue
		var out2 := Vector2(c[k + 8], c[k + 9]) * signf(c[k + 4] - c[k + 6])
		var out := Vector3(out2.x, 0, out2.y).normalized()
		var top0 := Vector3(c[k], maxf(c[k + 4], c[k + 6]), c[k + 1])
		var top1 := Vector3(c[k + 2], maxf(c[k + 5], c[k + 7]), c[k + 3])
		var cap := STONE_PALE if not wet else STONE
		var lift := Vector3.UP * 0.2
		var f0 := top0 + out * 0.14 + lift
		var f1 := top1 + out * 0.14 + lift
		var b0 := top0 - out * 0.5 + lift
		var b1 := top1 - out * 0.5 + lift
		_flat(l, [f0, f1, b1, f0, b1, b0], Vector3.UP, cap, Grain.STONE)
		_flat(l, [f0, f1, f1 - lift * 1.9, f0, f1 - lift * 1.9, f0 - lift * 1.9], out, cap.darkened(0.1), Grain.STONE)
		_flat(l, [b0, b1, b1 - lift * 1.2, b0, b1 - lift * 1.2, b0 - lift * 1.2], -out, cap.darkened(0.12), Grain.STONE)
		if tall > 2.6:
			# Balusters along the great walls, and blind arches in their feet.
			var way := (top1 - top0)
			var fine := _fine(b)
			fine.base = Transform3D.IDENTITY
			var n := maxi(1, int(way.length() / 0.5))
			for q in n:
				var p := top0.lerp(top1, (q + 0.5) / n) - out * 0.2 + lift
				fine.prism(p, p + Vector3.UP * 0.3, 0.1, 0.05, 5, STONE_PALE, 0)
				fine.prism(p + Vector3.UP * 0.3, p + Vector3.UP * 0.62, 0.05, 0.1, 5, STONE_PALE, 0)
			var r0 := top0 - out * 0.2 + lift + Vector3.UP * 0.68
			var r1 := top1 - out * 0.2 + lift + Vector3.UP * 0.68
			_flat(l, [r0 + out * 0.16, r1 + out * 0.16, r1 - out * 0.16, r0 + out * 0.16, r1 - out * 0.16, r0 - out * 0.16], Vector3.UP, STONE_PALE, Grain.STONE)
			_flat(l, [r0 + out * 0.16, r1 + out * 0.16, r1 + out * 0.16 - Vector3.UP * 0.14, r0 + out * 0.16, r1 + out * 0.16 - Vector3.UP * 0.14, r0 + out * 0.16 - Vector3.UP * 0.14], out, STONE, Grain.STONE)
			_flat(l, [r0 - out * 0.16, r1 - out * 0.16, r1 - out * 0.16 - Vector3.UP * 0.14, r0 - out * 0.16, r1 - out * 0.16 - Vector3.UP * 0.14, r0 - out * 0.16 - Vector3.UP * 0.14], -out, STONE, Grain.STONE)
	b.xf = Transform3D.IDENTITY
	# Pilasters down the two great walls, with a lamp over every third.
	for wall: Array in [[TornadaLand.WALL, TornadaLand.LOW, TornadaLand.HIGH, 84], [TornadaLand.CORE, TornadaLand.HIGH, TornadaLand.CROWN, 42]]:
		for q in int(wall[3]):
			var a := TAU * (q + 0.5) / int(wall[3])
			var r: float = float(wall[0]) + 0.14
			var at := Vector3(sin(a) * r, 0, cos(a) * r)
			var into := Vector3(sin(a), 0, cos(a))
			var which := TornadaLand.tier(at.x + into.x * 0.4, at.z + into.z * 0.4)
			if which in [TornadaLand.ROAD, TornadaLand.STAIR_UP, TornadaLand.STAIR_DOWN] or TornadaLand.off_road(at.x, at.z) < TornadaLand.ROAD_HALF + 1.0:
				continue
			var i := TornadaLand.sector(at.x, at.z)
			var v := TornadaLand.within(i, at.x, at.z).y
			if absf(v) < TornadaLand.DOWN_HALF + 0.6:
				continue
			b.xf = Transform3D(Basis(Vector3.UP, a), at)
			var l := b.cell()
			l.box(Vector3(0, (float(wall[1]) + float(wall[2])) * 0.5, 0), Vector3(0.8, float(wall[2]) - float(wall[1]), 0.34), STONE)
			l.box(Vector3(0, float(wall[2]) - 0.3, 0.06), Vector3(1.1, 0.3, 0.5), STONE_PALE)
			if q % 4 == 1:
				l.stuff = Grain.LIT
				l.ovoid(Vector3(0, float(wall[1]) + 2.6, 0.46), Vector3(0.15, 0.22, 0.15), Color(1.0, 0.88, 0.62), WARM, 4, 7)
				l.stuff = Grain.PLAIN
				l.prism(Vector3(0, float(wall[1]) + 2.3, 0.1), Vector3(0, float(wall[1]) + 2.35, 0.46), 0.05, 0.05, 4, GREEN_IRON)
				_lamp(b, b.xf * Vector3(0, float(wall[1]) + 2.6, 0.7), 1.7, 8.0, 0.9)
	b.xf = Transform3D.IDENTITY


## The canal: its water, the stones along it, boats, and the parapets of its bridges.
func _canal(b: MapBuilder) -> void:
	var r := (TornadaLand.CANAL.x + TornadaLand.CANAL.y) * 0.5
	for i: int in [TornadaLand.MARKET, TornadaLand.WORKS, TornadaLand.DOCKS]:
		_begin(i)
		var a := TornadaLand.bearing(i)
		var edge := (TornadaLand.ROAD_HALF + 1.2) / r
		var mid := TornadaLand.DOWN_HALF / r
		for run: Array in [[a - TAU / 12.0 + edge, a - mid], [a + mid, a + TAU / 12.0 - edge]]:
			var p: Array[Vector3] = []
			for k in 15:
				var t := lerpf(run[0], run[1], k / 14.0)
				p.append(Vector3(sin(t) * r, TornadaLand.CANAL_WATER, cos(t) * r))
			_run_water(p, 7.0, 0.12, 0.1)
			for k: int in [3, 8, 12]: # boats
				var t := lerpf(run[0], run[1], k / 14.0)
				var side := 2.1 if k % 2 else -2.2
				b.xf = Transform3D(Basis(Vector3.UP, t + PI * 0.5 + _rng.randf_range(-0.1, 0.1)), Vector3(sin(t) * (r + side), TornadaLand.CANAL_WATER, cos(t) * (r + side)))
				var l := _fine(b)
				var col: Color = [TILES[0], TILES[4], TILES[1], STONE_PALE][(k + i) % 4]
				for s: float in [-1.0, 1.0]:
					l.box(Vector3(s * 0.55, 0.16, 0), Vector3(0.09, 0.42, 3.0), col, Vector3(0, 0, s * -14.0))
					l.box(Vector3(s * 0.3, 0.16, 1.9), Vector3(0.09, 0.42, 1.1), col, Vector3(0, s * -28.0, s * -14.0))
				l.box(Vector3(0, 0.0, 0.1), Vector3(1.0, 0.08, 3.4), OAK)
				l.box(Vector3(0, 0.26, -0.6), Vector3(1.1, 0.06, 0.3), OAK_DARK)
				l.box(Vector3(0, 0.26, 0.6), Vector3(1.1, 0.06, 0.3), OAK_DARK)
		# The bridge in the middle of the district, and rings of iron in the quay.
		for s: float in [-1.0, 1.0]:
			_begin(i)
			var from := TornadaLand.place(i, TornadaLand.CANAL.x - TornadaLand.OUT[i], s * (TornadaLand.DOWN_HALF - 0.2))
			var to := TornadaLand.place(i, TornadaLand.CANAL.y - TornadaLand.OUT[i], s * (TornadaLand.DOWN_HALF - 0.2))
			_rail(b, Vector3(from.x, 0.0, from.y), Vector3(to.x, 0.0, to.y))
	b.xf = Transform3D.IDENTITY


## A parapet of iron between posts of stone, that nobody falls over.
func _rail(b: MapBuilder, a: Vector3, c: Vector3) -> void:
	var way := c - a
	b.xf = Transform3D(Basis.looking_at(-way.normalized(), Vector3.UP), (a + c) * 0.5)
	var long := way.length()
	var l := b.cell()
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(0, 0.6, s * long * 0.5), Vector3(0.5, 1.4, 0.5), STONE)
		l.prism(Vector3(0, 1.3, s * long * 0.5), Vector3(0, 1.75, s * long * 0.5), 0.3, 0.05, 6, TILES[0])
	l.box(Vector3(0, 1.0, 0), Vector3(0.09, 0.09, long), GREEN_IRON)
	l.box(Vector3(0, 0.14, 0), Vector3(0.09, 0.09, long), GREEN_IRON)
	var f := _fine(b)
	var n := int(long / 0.32)
	for k in n:
		f.prism(Vector3(0, 0.14, (k + 0.5) * long / n - long * 0.5), Vector3(0, 1.0, (k + 0.5) * long / n - long * 0.5), 0.02, 0.02, 3, GREEN_IRON, 0)
	b.solid(Vector3(0, 0.55, 0), Vector3(0.3, 1.1, long))
	b.xf = Transform3D.IDENTITY


## Six ways up from the gates to the crown: lamps and orange trees along them, and at the end of each a gate.
func _avenues(b: MapBuilder) -> void:
	for q in TornadaLand.RING:
		var a := TAU * q / TornadaLand.RING
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		_r = q
		for k in 7:
			var r := 46.0 + k * 12.2
			for s: float in [-1.0, 1.0]:
				var at := out * r + side * s * (TornadaLand.ROAD_HALF - 0.7)
				at.y = b.terrain.ground_height(at.x, at.z)
				if (k + int(s > 0.0)) % 2 == 0:
					b.xf = Transform3D(Basis(Vector3.UP, a), at)
					_fanal_at(b)
				elif r > 94.0 or r < 60.0 and r > 59.0:
					b.xf = Transform3D(Basis(Vector3.UP, a), at)
					var l := _fine(b)
					l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.62, 0), 0.62, 0.72, 6, STONE_PALE)
					_orange_tree_(l, Vector3(0, 0.6, 0))
					b.solid(Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 1.1))
		_gate(b, a)
	b.xf = Transform3D.IDENTITY


func _fanal_at(b: MapBuilder) -> void:
	var at := b.xf
	var l := _fine(b)
	l.prism(Vector3(0, -0.4, 0), Vector3(0, 0.5, 0), 0.5, 0.34, 8, STONE_PALE)
	l.prism(Vector3(0, 0.5, 0), Vector3(0, 3.6, 0), 0.085, 0.055, 6, GREEN_IRON)
	l.prism(Vector3(0, 2.0, 0), Vector3(0, 2.12, 0), 0.14, 0.14, 6, GOLD_)
	for s: float in [-1.0, 1.0]:
		var stem := bend(Vector3(0, 3.4, 0), Vector3(s * 0.85, 3.4, 0), Vector3(s * 0.8, 4.1, 0), 4)
		for n in 4:
			l.prism(stem[n], stem[n + 1], 0.045, 0.035, 4, GREEN_IRON)
		l.stuff = Grain.LIT
		l.ovoid(Vector3(s * 0.8, 4.3, 0), Vector3.ONE * 0.2, Color(1.0, 0.9, 0.7), WARM, 4, 7)
		l.stuff = Grain.PLAIN
	b.solid(Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))
	_lamp(b, at * Vector3(0, 4.2, 0), 2.6, 13.0, 1.8)


func _orange_tree_(l: LowPoly, at: Vector3) -> void:
	var leaf := Color(0.12, 0.26, 0.1)
	l.prism(at, at + Vector3(0.04, 1.4, 0), 0.1, 0.07, 5, OAK, 0)
	l.ovoid(at + Vector3(0, 2.2, 0), Vector3(0.95, 0.9, 0.95), leaf, leaf.darkened(0.4), 4, 8)
	for k in 7:
		var a := k * 2.4
		var y := 0.5 - k * 0.15
		l.ovoid(at + Vector3(cos(a) * sqrt(1.0 - y * y) * 0.93, 2.2 + y * 0.88, sin(a) * sqrt(1.0 - y * y) * 0.93), Vector3.ONE * 0.1, Color(0.95, 0.5, 0.1), Color(0.6, 0.28, 0.05), 3, 5)


## The gate at the end of an avenue, shut and barred: two towers after Valencia's own, and a door of iron.
func _gate(b: MapBuilder, a: float) -> void:
	b.xf = Transform3D(Basis(Vector3.UP, a + PI), Vector3(sin(a), 0, cos(a)) * 129.0)
	var l := b.mesh()
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 6.4, -1.0, 0), Vector3(s * 6.4, 11.0, 0), 3.4, 3.1, 8, STONE.lerp(STONE_DARK, 0.4))
		l.prism(Vector3(s * 6.4, 10.4, 0), Vector3(s * 6.4, 11.4, 0), 3.2, 3.8, 8, STONE)
		l.prism(Vector3(s * 6.4, 11.4, 0), Vector3(s * 6.4, 12.4, 0), 3.7, 3.7, 8, STONE)
		for k in 8:
			var t := TAU * (k + 0.5) / 8.0
			l.box(Vector3(s * 6.4 + sin(t) * 3.4, 12.8, cos(t) * 3.4), Vector3(1.1, 1.0, 0.8), STONE, Vector3(0, rad_to_deg(t), 0))
		l.prism(Vector3(s * 6.4, 5.4, 0), Vector3(s * 6.4, 5.9, 0), 3.4, 3.4, 8, STONE_PALE)
		b.solid(Vector3(s * 6.4, 5.0, 0), Vector3(6.4, 11.0, 6.4))
		l.stuff = Grain.LIT
		l.box(Vector3(s * 6.4, 7.6, 3.05), Vector3(0.6, 1.5, 0.2), Color(1.0, 0.8, 0.45))
		l.stuff = Grain.PLAIN
	l.box(Vector3(0, 8.2, 0), Vector3(8.0, 3.4, 3.4), STONE)
	l.box(Vector3(0, 10.1, 0), Vector3(8.0, 0.5, 4.0), STONE_PALE)
	l.box(Vector3(0, 3.2, -0.3), Vector3(7.4, 7.0, 0.9), BLACK_IRON)
	for y in 5:
		l.box(Vector3(0, 0.7 + y * 1.35, 0.22), Vector3(7.2, 0.22, 0.2), GOLD_.darkened(0.35))
	l.box(Vector3(0, 3.2, 0.3), Vector3(0.24, 7.0, 0.2), GOLD_.darkened(0.2))
	b.solid(Vector3(0, 4.0, 0), Vector3(7.4, 8.0, 2.4))
	var f := _fine(b)
	_trencadis(f, Vector3(0, 8.4, 1.76), 1.3, Basis.IDENTITY, [TILES[0], TILES[2], TILES[3]], 3)
	_done(b, l)


## The wall round the city, between its gates.
func _city_wall(b: MapBuilder) -> void:
	const N := 156 # (short enough that none leaves a gap beside a gate's towers)
	for k in N:
		var a := TAU * (k + 0.5) / N
		var r := TornadaLand.EDGE + 2.6
		var at := Vector3(sin(a) * r, 0, cos(a) * r)
		var i := TornadaLand.sector(at.x, at.z)
		if TornadaLand.off_road(at.x, at.z) < 6.0 or i == TornadaLand.AVENUE and absf(TornadaLand.within(i, at.x, at.z).y) < 47.5:
			continue
		var long := TAU * r / N + 0.3
		b.xf = Transform3D(Basis(Vector3.UP, a + PI), at)
		var l := b.cell()
		l.box(Vector3(0, 2.6, 0), Vector3(long, 6.4, 1.8), STONE_DARK)
		l.box(Vector3(0, 5.9, 0.1), Vector3(long, 0.4, 2.3), STONE)
		for q in 2:
			l.box(Vector3((q - 0.5) * long / 2.0, 6.5, 0.8), Vector3(long / 3.5, 0.9, 0.5), STONE)
		b.solid(Vector3(0, 5.0, 0), Vector3(long, 12.0, 1.8))
	b.xf = Transform3D.IDENTITY


# --- The squares --------------------------------------------------------------------------------------------------------

## Each district's square: a great star of broken tile in its own colour about the standard, seats, lamps, trees.
func _plaza(b: MapBuilder, i: int) -> void:
	_begin(i)
	var st := TornadaLand.STANDARDS[i]
	var c := _p(b, st.x, st.y)
	var hue: Color = TornadaLand.LIGHTS[i]
	var l := LowPoly.built()
	l.stuff = Grain.STONE
	_paving(b, l, c, 0.0, 6.0, STONE_DARK.lightened(0.05), STONE.darkened(0.12), 24, 0.05)
	_paving(b, l, c, 6.0, 7.0, hue.lerp(STONE_DARK, 0.55), STONE_PALE.darkened(0.08), 48, 0.06)
	l.stuff = Grain.PLAIN
	for k in 16: # the star
		var a := TAU * k / 16.0
		var long := 5.6 if k % 2 == 0 else 3.6
		var d := Vector3(sin(a), 0, cos(a))
		var s := d.cross(Vector3.UP)
		var up := Vector3.UP * (0.08 + 0.012 * (k % 4)) # (their feet overlap: each at a height of its own)
		l._tri(c + d * 1.2 + s * 0.55 + up, c + d * 1.2 - s * 0.55 + up, c + d * long + up, c + Vector3.DOWN, hue.lerp(TILES[(k * 3) % 7], 0.35).darkened(0.12))
	b.w.add_child(_mesh_of(l))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		var u := st.x + cos(a) * 9.4
		var v := st.y + sin(a) * 9.4
		if _free(u, v, 0.6) and TornadaLand.within(i, _p(b, u, v).x, _p(b, u, v).z).length() < TornadaLand.SQUARE[i]:
			_fanal(b, u, v)
			_take(u, v, 0.8)
	for k in 6: # seats that bend, with a back of tile
		var a := TAU * (k + 0.25) / 6.0
		var u := st.x + cos(a) * 11.0
		var v := st.y + sin(a) * 11.0
		if not _free(u, v, 1.4) or Vector2(u, v).length() > TornadaLand.SQUARE[i] - 0.6:
			continue
		_take(u, v, 1.7)
		var m := _small(b, u, v, atan2(-(v - st.y), -(u - st.x)))
		for n in 5:
			var t := (n - 2) * 0.24
			m.box(Vector3(sin(t) * 3.2, 0.24, 3.2 - cos(t) * 3.2), Vector3(0.8, 0.5, 0.55), STONE_PALE, Vector3(0, -rad_to_deg(t), 0))
			m.box(Vector3(sin(t) * 3.2, 0.66, 2.9 - cos(t) * 3.2), Vector3(0.8, 0.5, 0.14), TILES[(n * 2 + k) % 7], Vector3(-10, -rad_to_deg(t), 0))
		b.solid(Vector3(0, 0.45, 0.15), Vector3(3.0, 0.9, 0.9))
	b.xf = Transform3D.IDENTITY


# --- The Avenue: the station -------------------------------------------------------------------------------------------

## The great station, with half its roof brought down by the Lauds, which lies where it stopped.
func _station(b: MapBuilder) -> void:
	_begin(TornadaLand.AVENUE)
	const LONG := 92.0
	var back := TornadaLand.STATION_U
	b.xf = Transform3D(_f.basis, _p(b, back + 3.6, 0.0))
	var l := b.mesh()
	var f := _fine(b)
	# The wall behind the rails: arches the height of it, each with a picture in tile, and over them a frieze of oranges.
	l.box(Vector3(0, 6.2, 0), Vector3(LONG, 14.4, 6.6), RENDERS[3])
	l.box(Vector3(0, 0.4, -3.36), Vector3(LONG, 1.6, 0.3), STONE_DARK)
	l.box(Vector3(0, 13.2, -0.2), Vector3(LONG + 0.8, 0.6, 7.4), STONE_PALE)
	b.solid(Vector3(0, 6.0, 0), Vector3(LONG, 13.0, 6.6))
	for k in 13:
		var x := (k - 6) * 7.0
		l.box(Vector3(x + 3.5, 6.4, -3.4), Vector3(0.9, 13.0, 0.5), STONE)
		l.prism(Vector3(x + 3.5, 13.4, -3.2), Vector3(x + 3.5, 15.4, -3.2), 0.5, 0.05, 6, TILES[1])
		for n in 8:
			var t0 := PI * n / 8.0
			var t1 := PI * (n + 1) / 8.0
			var c := Vector3(x, 6.6, -3.36)
			l._tri(c, c + Vector3(cos(t0) * 2.5, sin(t0) * 2.4, 0), c + Vector3(cos(t1) * 2.5, sin(t1) * 2.4, 0), c + Vector3(0, 0, 1), PANE.lightened(0.02))
			f.prism(c + Vector3(cos(t0) * 2.7, sin(t0) * 2.6, -0.05), c + Vector3(cos(t1) * 2.7, sin(t1) * 2.6, -0.05), 0.2, 0.2, 4, STONE_PALE)
		_pane(l, b.xf * Transform3D(Basis(Vector3.UP, PI), Vector3(x, 4.4, -3.35)), Vector2(4.9, 4.3))
		for n in 4:
			f.box(Vector3(x + (n - 1.5) * 1.22, 5.4, -3.42), Vector3(0.1, 6.0, 0.06), GREEN_IRON)
		f.box(Vector3(x, 6.6, -3.42), Vector3(5.0, 0.14, 0.08), GREEN_IRON)
		f.box(Vector3(x, 1.7, -3.4), Vector3(5.2, 1.0, 0.16), TILES[k % 3])
		for n in 5:
			f.ovoid(Vector3(x + (n - 2) * 0.95, 1.7, -3.5), Vector3(0.24, 0.24, 0.08), TILES[2], TILES[4], 3, 6)
			f.box(Vector3(x + (n - 2) * 1.3, 10.6, -3.36), Vector3(1.1, 0.9, 0.12), [TILES[3], TILES[6], TILES[3], TILES[2]][(n + k) % 4])
	# The clock over the middle of it, between two towers.
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 7.0, 10.0, -1.4), Vector3(4.4, 21.0, 5.6), STONE)
		l.box(Vector3(s * 7.0, 20.6, -1.4), Vector3(5.0, 0.5, 6.2), STONE_PALE)
		_dome(l, Vector3(s * 7.0, 20.8, -1.4), 2.3, 2.8, TILES[0])
		for y: float in [15.6, 18.2]:
			_pane(l, b.xf * Transform3D(Basis(Vector3.UP, PI), Vector3(s * 7.0, y, -4.22)), Vector2(1.4, 1.7))
	l.box(Vector3(0, 15.6, -1.4), Vector3(9.8, 6.0, 4.6), RENDERS[3].lightened(0.1))
	for k in 10:
		var t0 := PI * k / 10.0
		var t1 := PI * (k + 1) / 10.0
		l.prism(Vector3(cos(t0) * 4.9, 18.5 + sin(t0) * 2.4, -1.4), Vector3(cos(t1) * 4.9, 18.5 + sin(t1) * 2.4, -1.4), 0.5, 0.5, 5, STONE_PALE)
		l._tri(Vector3(0, 18.5, -3.68), Vector3(cos(t0) * 4.9, 18.5 + sin(t0) * 2.4, -3.68), Vector3(cos(t1) * 4.9, 18.5 + sin(t1) * 2.4, -3.68), Vector3(0, 18.5, 0), RENDERS[3].lightened(0.1))
	l.stuff = Grain.LIT
	l.prism(Vector3(0, 16.0, -3.6), Vector3(0, 16.0, -3.84), 2.1, 2.1, 20, Color(1.0, 0.93, 0.76))
	l.stuff = Grain.PLAIN
	for k in 12:
		var t := TAU * k / 12.0
		f.box(Vector3(sin(t) * 1.75, 16.0 + cos(t) * 1.75, -3.88), Vector3(0.12, 0.4, 0.05), BLACK_IRON, Vector3(0, 0, -rad_to_deg(t)))
	f.box(Vector3(0.35, 16.5, -3.92), Vector3(0.14, 1.3, 0.04), BLACK_IRON, Vector3(0, 0, -34))
	f.box(Vector3(-0.5, 16.1, -3.92), Vector3(0.18, 1.0, 0.04), BLACK_IRON, Vector3(0, 0, 78))
	_lamp(b, b.xf * Vector3(0, 16.0, -5.5), 2.4, 14.0, 4.0)
	_done(b, l)
	# The roof over the rails: whole to one side, and to the other only ribs, down to where the ship came through.
	b.xf = Transform3D.IDENTITY
	var iron := b.mesh()
	var glass := LowPoly.built()
	glass.stuff = Grain.LIT
	var tones := [Color(0.98, 0.86, 0.6), Color(0.56, 0.78, 0.86), Color(0.95, 0.72, 0.4), Color(0.82, 0.9, 0.86)]
	var span := back - 11.4
	var mid := 11.4 + span * 0.5
	var c1 := _p(b, mid, 26.0)
	var spine := Transform3D(Basis(_f.basis.z, Vector3.UP, -_f.basis.x), c1) # its X out from the middle of the land, its Z along the rails
	_vault(iron, glass, spine, span, 40.0, 7.0, 4.6, 8, tones)
	spine.origin = _p(b, mid, -4.0)
	_vault(iron, null, spine, span, 20.0, 7.0, 4.6, 4, tones)
	spine.origin = _p(b, mid, -34.0)
	_vault(iron, null, spine, span, 24.0, 7.0, 4.6, 4, tones, 0.52, 1.0)
	b.w.add_child(_mesh_of(glass))
	iron.base = Transform3D.IDENTITY
	b.add(iron)
	for k in 14:
		var v := -44.0 + k * 6.8
		if v < -20.0 and v > -44.0:
			continue
		var p := _stand(b, 11.4, v)
		p.prism(Vector3(0, -0.3, 0), Vector3(0, 0.7, 0), 0.46, 0.36, 8, STONE_PALE)
		p.prism(Vector3(0, 0.7, 0), Vector3(0, 7.1, 0), 0.17, 0.13, 8, GREEN_IRON)
		for s: float in [-1.0, 1.0]:
			var stem := bend(Vector3(0, 5.6, 0), Vector3(s * 0.3, 7.0, 0), Vector3(s * 1.7, 7.0, 0), 4)
			for n in 4:
				p.prism(stem[n], stem[n + 1], 0.08, 0.06, 4, GREEN_IRON)
		b.solid(Vector3(0, 2.0, 0), Vector3(0.6, 4.0, 0.6))
		if k % 2 == 0:
			p.stuff = Grain.LIT
			p.ovoid(Vector3(0, 3.6, -0.44), Vector3.ONE * 0.2, Color(1.0, 0.9, 0.7), WARM, 4, 7)
			p.stuff = Grain.PLAIN
			_lamp(b, b.xf * Vector3(0, 3.6, -0.7), 2.2, 11.0, 1.4)
		_done(b, p)
	# The rails, and out past the wall towards the hole they come from.
	_rails(b, -60.0, 60.0)
	for s: float in [-1.0, 1.0]: # where they leave the station
		var p := _stand(b, TornadaLand.TRACK_U, s * 47.5, 0.0)
		for q: float in [-1.0, 1.0]:
			p.box(Vector3(0, 4.0, q * 4.2), Vector3(2.4, 9.0, 1.8), STONE)
			b.solid(Vector3(0, 4.0, q * 4.2), Vector3(2.4, 9.0, 1.8))
		p.box(Vector3(0, 8.4, 0), Vector3(2.6, 1.6, 10.2), STONE)
		p.box(Vector3(0, 9.4, 0), Vector3(3.0, 0.4, 10.8), STONE_PALE)
		_done(b, p)
		b.xf = Transform3D(_f.basis, _p(b, TornadaLand.TRACK_U, s * 48.6))
		b.collider(Vector3(0, 4.0, 0), Vector3(0.6, 8.0, 7.0)) # (nobody walks out along them)
		b.xf = Transform3D.IDENTITY
	_wreck(b)


## Sleepers and two rails, along v.
func _rails(b: MapBuilder, from: float, to: float) -> void:
	var u := TornadaLand.TRACK_U
	for k in int((to - from) / 8.0):
		var v := from + k * 8.0 + 4.0
		b.xf = Transform3D(_f.basis, _p(b, u, v))
		b.xf.origin.y = TornadaLand.LOW
		var l := b.cell()
		l.box(Vector3(0, 0.03, 0), Vector3(8.0, 0.1, 4.0), Color(0.24, 0.23, 0.22))
		for n in 9:
			l.box(Vector3((n - 4) * 0.9, 0.1, 0), Vector3(0.3, 0.12, 2.9), OAK_DARK)
		for s: float in [-0.85, 0.85]:
			l.box(Vector3(0, 0.22, s), Vector3(8.02, 0.14, 0.12), IRON.lightened(0.25))
	b.xf = Transform3D.IDENTITY


## The Lauds, on her side across the paving with her back broken: what you came home in.
func _wreck(b: MapBuilder) -> void:
	var at := TornadaLand.WRECK
	var where := _p(b, at.x, at.z)
	var turn := _f.basis * Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.BACK, -0.5)
	var hull := MeshInstance3D.new()
	hull.name = "Wreck"
	hull.mesh = Airship.hull_mesh(Airship.KIND_FLAG)
	hull.scale = Vector3.ONE
	hull.transform = Transform3D(turn, where + Vector3.UP * 1.1)
	b.w.add_child(hull)
	# What is solid of her, and the way in under her side.
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, 0.42), where)
	b.solid(Vector3(0.6, 3.0, 0), Vector3(9.0, 6.0, 30.0))
	var l := b.cell()
	for k in 26: # planks, glass and brass all about
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(7.0, 13.0)
		var p := Vector3(cos(a) * r * 0.8, 0.1, sin(a) * r * 1.5)
		l.box(p, Vector3(_rng.randf_range(0.2, 0.5), 0.12, _rng.randf_range(1.0, 2.6)), [OAK, STONE_PALE, GOLD_, OAK_DARK][k % 4], Vector3(_rng.randf_range(-14, 14), _rng.randf() * 180.0, 0))
	for k in 6: # a furrow of broken paving where she slid
		l.box(Vector3(5.4 + _rng.randf(), 0.2, -14.0 + k * 5.0), Vector3(1.6, 0.7, 2.2), STONE_DARK, Vector3(_rng.randf_range(-18, 18), _rng.randf() * 90.0, 16))
	b.xf = Transform3D.IDENTITY
	_smoke(where + Vector3(1.0, 6.0, 2.0), 2.2, 9.0, 9)
	for k in 3:
		var p := where + _f.basis * Vector3([-7.0, 6.5, -3.0][k], 0.2, [5.5, -4.0, -13.0][k])
		b.xf = Transform3D(Basis.IDENTITY, _ground(b, p))
		b.flame(Vector3(0, 0.2, 0), 1.2 + 0.4 * k)
		_lamp(b, b.xf * Vector3(0, 0.9, 0), 2.4, 10.0, 1.8)
	b.xf = Transform3D.IDENTITY


# --- The Glass Market ----------------------------------------------------------------------------------------------------

## A hall of iron and coloured glass one walks through, between two fronts of brick and tile, and a dome in its middle.
func _market(b: MapBuilder) -> void:
	_begin(TornadaLand.MARKET)
	var h: Rect2 = TornadaLand.HALLS[_r]
	var mid := h.get_center()
	var brick := Color(0.58, 0.3, 0.2)
	b.xf = Transform3D.IDENTITY
	var iron := b.mesh()
	var spine := Transform3D(Basis(_f.basis.z, Vector3.UP, -_f.basis.x), _p(b, mid.x, 0.0))
	_vault(iron, null, spine, h.size.x, h.size.y, 5.6, 4.8, 8, [])
	iron.base = Transform3D.IDENTITY
	b.add(iron)
	for s: float in [-1.0, 1.0]:
		for k in 9:
			var v := (k - 4) * h.size.y / 8.0
			if absf(v) < 1.0:
				continue
			var p := _stand(b, mid.x + s * h.size.x * 0.5, v)
			p.prism(Vector3(0, -0.2, 0), Vector3(0, 0.9, 0), 0.42, 0.3, 8, TILES[1])
			p.prism(Vector3(0, 0.9, 0), Vector3(0, 5.8, 0), 0.15, 0.12, 7, GREEN_IRON)
			p.prism(Vector3(0, 5.3, 0), Vector3(0, 5.8, 0), 0.14, 0.4, 7, GOLD_)
			b.solid(Vector3(0, 2.0, 0), Vector3(0.6, 4.0, 0.6))
			_done(b, p)
		# The fronts: three arches under a stepped gable, a rose of glass over the middle one.
		var l := _stand(b, mid.x, s * (h.size.y * 0.5 + 0.8), 0.0 if s > 0.0 else PI)
		l.base = b.xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO)
		var f := _fine(b)
		f.base = l.base
		for q: float in [-1.0, 1.0]:
			l.box(Vector3(q * 5.7, 4.6, 0), Vector3(3.6, 10.0, 1.7), brick, Vector3.ZERO, Grain.BRICK)
			l.box(Vector3(q * 7.6, 5.6, 0), Vector3(1.3, 12.0, 2.1), STONE)
			_dome(l, Vector3(q * 7.6, 11.6, 0), 0.95, 1.3, TILES[2], 6)
			_pane(l, l.base * Transform3D(Basis.IDENTITY, Vector3(q * 5.4, 4.4, 0.88)), Vector2(1.5, 3.2))
			_pane(l, l.base * Transform3D(Basis(Vector3.UP, PI), Vector3(q * 5.4, 4.4, -0.88)), Vector2(1.5, 3.2))
			_trencadis(f, Vector3(q * 5.4, 7.6, 0.88), 0.8, Basis.IDENTITY, [TILES[2], TILES[4], TILES[3]], 2)
		l.box(Vector3(0, 8.4, 0), Vector3(8.0, 3.2, 1.5), brick, Vector3.ZERO, Grain.BRICK)
		for n in 9:
			var t0 := PI * n / 9.0
			var t1 := PI * (n + 1) / 9.0
			l.prism(Vector3(cos(t0) * 3.9, 3.6 + sin(t0) * 3.4, 0), Vector3(cos(t1) * 3.9, 3.6 + sin(t1) * 3.4, 0), 0.5, 0.5, 5, STONE_PALE if n % 2 else TILES[0])
		for n in 5: # the steps of the gable
			l.box(Vector3(0, 10.4 + n * 1.0, 0), Vector3(12.0 - n * 2.6, 1.0, 1.5), brick.lightened(0.04 * (n % 2)), Vector3.ZERO, Grain.BRICK)
			l.box(Vector3(0, 10.95 + n * 1.0, 0), Vector3(12.3 - n * 2.6, 0.18, 1.8), STONE_PALE)
		_trencadis(f, Vector3(0, 11.4, 0.82), 1.6, Basis.IDENTITY, [TILES[1], TILES[2], TILES[5], TILES[3], TILES[4]], 4)
		l.prism(Vector3(0, 15.2, 0), Vector3(0, 17.4, 0), 0.08, 0.02, 4, GOLD_)
		b.xf = l.base
		for q: float in [-1.0, 1.0]:
			b.solid(Vector3(q * 6.1, 4.0, 0), Vector3(4.4, 8.0, 1.8))
		_done(b, l)
	# The dome over the crossing, on four piers, a weathercock over it as Valencia's market has its parrot.
	var d := _stand(b, mid.x, 0.0)
	d.prism(Vector3(0, 9.8, 0), Vector3(0, 11.8, 0), 4.6, 4.4, 16, STONE_PALE)
	for q in 16:
		var a := TAU * (q + 0.5) / 16.0
		_pane(d, b.xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 4.5, 10.8, cos(a) * 4.5)), Vector2(1.1, 1.4))
	_dome(d, Vector3(0, 11.8, 0), 4.7, 4.9, TILES[1], 12)
	d.ovoid(Vector3(0, 19.6, 0.1), Vector3(0.14, 0.3, 0.5), TILES[6], TILES[2], 4, 6)
	d.prism(Vector3(0, 19.6, -0.3), Vector3(0, 19.3, -1.0), 0.12, 0.02, 4, TILES[4])
	_done(b, d)
	for at: Array in [[mid.x - 3.4, -11.0, 0.0], [mid.x + 3.4, -6.0, PI], [mid.x - 3.4, 6.5, 0.0], [mid.x + 3.4, 11.5, PI]]:
		_counter(b, at[0], at[1], at[2])
	for k: float in [-9.0, 9.0]:
		var p := _p(b, mid.x, k, 5.2)
		b.xf = Transform3D(Basis.IDENTITY, p)
		var l := _fine(b)
		l.prism(Vector3(0, 4.4, 0), Vector3(0, 0.3, 0), 0.025, 0.025, 3, BLACK_IRON)
		l.stuff = Grain.LIT
		l.ovoid(Vector3.ZERO, Vector3(0.42, 0.3, 0.42), Color(1.0, 0.86, 0.56), WARM, 5, 9)
		l.stuff = Grain.PLAIN
		b.xf = Transform3D.IDENTITY
		_lamp(b, p, 2.8, 14.0, 2.4)


## A stall of marble with its boxes, that nobody has had time to clear.
func _counter(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 1.8)
	var l := _small(b, u, v, turn)
	l.box(Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 3.4), TILES[3])
	l.box(Vector3(0, 0.94, 0), Vector3(1.6, 0.1, 3.7), STONE_PALE)
	for k in 4:
		var col: Color = [Color(0.95, 0.5, 0.1), Color(0.75, 0.12, 0.08), Color(0.3, 0.5, 0.14), Color(0.9, 0.8, 0.3)][(k + int(absf(v))) % 4]
		l.box(Vector3(0.1, 1.12, (k - 1.5) * 0.85), Vector3(0.95, 0.26, 0.74), OAK)
		for n in 5:
			l.ovoid(Vector3(0.1 + ((n % 3) - 1) * 0.26, 1.28, (k - 1.5) * 0.85 + ((n / 2) - 0.5) * 0.3), Vector3.ONE * 0.14, col, col.darkened(0.3), 3, 5)
	b.solid(Vector3(0, 0.6, 0), Vector3(1.5, 1.2, 3.6))
	b.xf = Transform3D.IDENTITY


# --- The Crystal Works ---------------------------------------------------------------------------------------------------

## Where the Empire grew its crystals: a hall with a saw for a roof, a furnace as tall as a bell tower, and what grew.
func _works(b: MapBuilder) -> void:
	_begin(TornadaLand.WORKS)
	var h: Rect2 = TornadaLand.HALLS[_r]
	var mid := h.get_center()
	var brick := Color(0.5, 0.27, 0.19)
	var l := _stand(b, mid.x, mid.y)
	var f := _fine(b)
	var x := h.size.y # along v
	var z := h.size.x
	l.box(Vector3(0, 4.0, 0), Vector3(x, 9.0, z), brick, Vector3.ZERO, Grain.BRICK)
	l.box(Vector3(0, 0.4, 0), Vector3(x + 0.2, 1.4, z + 0.2), STONE_DARK)
	l.box(Vector3(0, 8.5, 0), Vector3(x + 0.4, 0.4, z + 0.4), STONE)
	b.solid(Vector3(0, 4.5, 0), Vector3(x, 9.0, z))
	l.stuff = Grain.BRICK
	for k in 5: # the saw
		var z0 := (k - 2.5) * z / 5.0
		var z1 := z0 + z / 5.0
		for s: float in [-1.0, 1.0]:
			l.gable(Vector3(s * x * 0.5, 8.6, z0) , Vector3(s * x * 0.5, 8.6, z1), Vector3(s * x * 0.5, 11.4, z0), brick)
			l.gable(Vector3(s * x * 0.5, 8.6, z1) , Vector3(s * x * 0.5, 8.6, z0), Vector3(s * x * 0.5, 11.4, z0), brick)
		l._tri(Vector3(-x * 0.5, 11.4, z0), Vector3(x * 0.5, 11.4, z0), Vector3(x * 0.5, 8.6, z1), Vector3(0, 0, z0), ROOFS[3])
		l._tri(Vector3(-x * 0.5, 11.4, z0), Vector3(x * 0.5, 8.6, z1), Vector3(-x * 0.5, 8.6, z1), Vector3(0, 0, z0), ROOFS[3])
		for n in 4:
			_pane(l, b.xf * Transform3D(Basis(Vector3.UP, PI), Vector3((n - 1.5) * x / 4.0, 10.0, z0 - 0.03)), Vector2(x / 4.0 - 0.3, 2.4))
	l.stuff = Grain.PLAIN
	for s: float in [-1.0, 1.0]:
		for k in 5:
			_pane(l, b.xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (x * 0.5 + 0.03), 4.4, (k - 2) * 3.5)), Vector2(1.9, 4.2))
			f.box(Vector3(s * (x * 0.5 + 0.06), 6.8, (k - 2) * 3.5), Vector3(0.2, 0.5, 2.4), STONE_PALE)
			f.box(Vector3(s * (x * 0.5 + 0.06), 4.4, (k - 2) * 3.5), Vector3(0.1, 4.2, 0.1), GREEN_IRON)
	# The furnace.
	var c := Vector3(-x * 0.5 + 3.0, 0, z * 0.5 - 3.4)
	l.prism(c, c + Vector3.UP * 12.0, 2.5, 2.1, 10, brick.darkened(0.1))
	for k in 5:
		l.prism(c + Vector3.UP * (11.0 + k * 4.2), c + Vector3.UP * (15.2 + k * 4.2), 1.7 - k * 0.14, 1.56 - k * 0.14, 10, brick if k % 2 else STONE_PALE.darkened(0.1))
	l.prism(c + Vector3.UP * 32.0, c + Vector3.UP * 33.0, 1.1, 1.6, 10, STONE)
	for k in 4:
		l.prism(c + Vector3.UP * (3.0 + k * 2.4), c + Vector3.UP * (3.35 + k * 2.4), 2.62 - k * 0.07, 2.62 - k * 0.07, 10, GOLD_.darkened(0.2))
	_done(b, l)
	b.xf = Transform3D(_f.basis, _p(b, mid.x, mid.y))
	# What grew: through the roof, and on a carriage before the door.
	var gem := MagitechLook.fine()
	gem.base = b.xf
	for k in 9:
		var at := Vector3(_rng.randf_range(-1.0, 6.0), 8.0, _rng.randf_range(-6.0, 5.0))
		var way := Vector3(_rng.randf_range(-0.35, 0.35), 1, _rng.randf_range(-0.35, 0.35)).normalized()
		MagitechLook.gem(gem, at, way, _rng.randf_range(5.0, 12.0), _rng.randf_range(0.6, 1.3), Color(0.72, 0.5, 1.0).lerp(Color(0.5, 0.8, 1.0), _rng.randf() * 0.5))
	var grown_ := MeshInstance3D.new()
	grown_.name = "Crystals"
	grown_.mesh = gem.commit()
	grown_.material_override = MagitechLook.crystal_material()
	grown_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(grown_)
	_lamp(b, b.xf * Vector3(2.0, 13.0, 0), 2.0, 24.0, 7.0)
	b.xf = Transform3D.IDENTITY


# --- The Air Docks -------------------------------------------------------------------------------------------------------

## Two masts of iron as high as the Lauds rode, a hangar between them, and a ship still at her moorings.
func _docks(b: MapBuilder) -> void:
	_begin(TornadaLand.DOCKS)
	for s: float in [-1.0, 1.0]:
		var l := _stand(b, 19.0, s * 14.0)
		const HIGH_ := 30.0
		for q in 4:
			var d := Vector3(1 if q % 2 else -1, 0, 1 if q / 2 else -1)
			l.box(d * 2.6 + Vector3.UP * 0.4, Vector3(1.4, 1.6, 1.4), STONE)
			for k in 7:
				var y0 := k / 7.0 * HIGH_
				var y1 := (k + 1) / 7.0 * HIGH_
				l.prism(d * lerpf(2.6, 0.6, k / 7.0) + Vector3.UP * y0, d * lerpf(2.6, 0.6, (k + 1) / 7.0) + Vector3.UP * y1, 0.2, 0.18, 4, GREEN_IRON)
				var e := Vector3(-d.z, 0, d.x)
				l.prism(d * lerpf(2.6, 0.6, k / 7.0) + Vector3.UP * y0, e * lerpf(2.6, 0.6, (k + 1) / 7.0) + Vector3.UP * y1, 0.07, 0.07, 3, GREEN_IRON, 0)
				l.prism(d * lerpf(2.6, 0.6, k / 7.0) + Vector3.UP * y0, e * lerpf(2.6, 0.6, k / 7.0) + Vector3.UP * y0, 0.09, 0.09, 3, GREEN_IRON, 0)
		l.prism(Vector3(0, HIGH_, 0), Vector3(0, HIGH_ + 0.5, 0), 2.8, 2.8, 10, OAK)
		for q in 10:
			var a := TAU * q / 10.0
			l.prism(Vector3(cos(a) * 2.7, HIGH_ + 0.5, sin(a) * 2.7), Vector3(cos(a) * 2.7, HIGH_ + 1.5, sin(a) * 2.7), 0.05, 0.05, 4, GREEN_IRON)
		l.prism(Vector3(0, HIGH_ + 0.4, 0), Vector3(0, HIGH_ + 5.0, 0), 0.4, 0.1, 6, GREEN_IRON)
		l.stuff = Grain.LIT
		l.ovoid(Vector3(0, HIGH_ + 5.3, 0), Vector3.ONE * 0.5, Color(0.7, 0.9, 1.0), Color(0.4, 0.7, 1.0), 5, 9)
		l.stuff = Grain.PLAIN
		for q in 4:
			var d := Vector3(1 if q % 2 else -1, 0, 1 if q / 2 else -1)
			b.solid(d * 2.6 + Vector3.UP * 2.0, Vector3(1.3, 4.0, 1.3))
		b.w.add_glow(b.xf * Vector3(0, HIGH_ + 5.3, 0), Color(0.5, 0.78, 1.0), 5.0, 260.0)
		_lamp(b, b.xf * Vector3(0, 6.0, 0), 1.6, 12.0, 0.0)
		_done(b, l)
	# The hangar, its door half open.
	var h := _stand(b, 20.0, 0.0)
	for k in 9:
		var t0 := PI * k / 9.0
		var t1 := PI * (k + 1) / 9.0
		var a := Vector3(-cos(t0) * 8.4, sin(t0) * 8.6, 0)
		var e := Vector3(-cos(t1) * 8.4, sin(t1) * 8.6, 0)
		var deep := Vector3(0, 0, 4.8)
		h._tri(a - deep, e - deep, e + deep, Vector3.ZERO, ROOFS[0].lightened(0.06 * (k % 2)))
		h._tri(a - deep, e + deep, a + deep, Vector3.ZERO, ROOFS[0].lightened(0.06 * (k % 2)))
		h.prism(a - deep, e - deep, 0.4, 0.4, 5, STONE_PALE)
	h.box(Vector3(0, 3.6, 3.4), Vector3(15.4, 8.0, 0.6), STONE_DARK)
	for s: float in [-1.0, 1.0]:
		h.box(Vector3(s * 5.6, 3.2, -4.4), Vector3(4.4, 6.6, 0.4), OAK)
		h.box(Vector3(s * 5.6, 3.2, -4.64), Vector3(0.3, 6.4, 0.1), BLACK_IRON)
		b.solid(Vector3(s * 5.6, 3.2, -4.4), Vector3(4.4, 6.6, 0.6))
		b.solid(Vector3(s * 8.0, 3.0, 0), Vector3(0.8, 6.0, 9.6))
	b.solid(Vector3(0, 3.6, 3.4), Vector3(15.4, 8.0, 0.8))
	h.box(Vector3(0, 1.0, 1.4), Vector3(5.0, 2.0, 1.8), OAK)
	b.solid(Vector3(0, 1.0, 1.4), Vector3(5.0, 2.0, 1.8))
	_lamp(b, b.xf * Vector3(0, 5.4, -1.0), 2.4, 13.0, 1.6)
	_done(b, h)
	_sky_ship(b, _p(b, 24.0, 0.0, 41.0), _f.basis.x, 1.7)


# --- The Arsenal ---------------------------------------------------------------------------------------------------------

## Three naves of pointed arches, as the old shipyards had; guns in a row, and the great crane over them all.
func _arsenal(b: MapBuilder) -> void:
	_begin(TornadaLand.ARSENAL)
	var h: Rect2 = TornadaLand.HALLS[_r]
	for n in 3:
		var l := _stand(b, h.get_center().x, (n - 1) * 11.6)
		var f := _fine(b)
		var x := 10.6
		var z := h.size.x
		l.box(Vector3(0, 3.0, 0), Vector3(x, 7.0, z), STONE.lerp(STONE_DARK, 0.35))
		b.solid(Vector3(0, 4.0, 0), Vector3(x, 8.0, z))
		for s: float in [-1.0, 1.0]:
			l.gable(Vector3(-x * 0.5, 6.4, s * z * 0.5), Vector3(x * 0.5, 6.4, s * z * 0.5), Vector3(0, 11.2, s * z * 0.5), STONE.lerp(STONE_DARK, 0.35))
			l.gable(Vector3(x * 0.5, 6.4, s * z * 0.5), Vector3(-x * 0.5, 6.4, s * z * 0.5), Vector3(0, 11.2, s * z * 0.5), STONE.lerp(STONE_DARK, 0.35))
			var a := Vector3(s * (x * 0.5 + 0.4), 6.1, -z * 0.5 - 0.3)
			var e := Vector3(0, 11.5, -z * 0.5 - 0.3)
			var deep := Vector3(0, 0, z + 0.6)
			l._tri(a, e, e + deep, Vector3.ZERO, ROOFS[2])
			l._tri(a, e + deep, a + deep, Vector3.ZERO, ROOFS[2])
			l.prism(a, e, 0.26, 0.26, 5, STONE_PALE)
		# The arch in its front, and what is behind it.
		_pane(l, b.xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 2.2, -z * 0.5 - 0.03)), Vector2(5.4, 4.4))
		l.gable(Vector3(2.7, 4.4, -z * 0.5 - 0.04), Vector3(-2.7, 4.4, -z * 0.5 - 0.04), Vector3(0, 7.8, -z * 0.5 - 0.04), PANE)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 2.95, 2.0, -z * 0.5 - 0.1), Vector3(0.6, 5.0, 0.6), STONE_PALE)
			l.prism(Vector3(s * 2.95, 4.4, -z * 0.5 - 0.1), Vector3(0, 8.1, -z * 0.5 - 0.1), 0.34, 0.34, 5, STONE_PALE)
		for k in 5:
			f.box(Vector3((k - 2) * 1.05, 2.3, -z * 0.5 - 0.1), Vector3(0.1, 4.6, 0.08), BLACK_IRON)
		f.box(Vector3(0, 4.4, -z * 0.5 - 0.1), Vector3(5.6, 0.2, 0.1), BLACK_IRON)
		_trencadis(f, Vector3(0, 9.4, -z * 0.5 - 0.05), 0.7, Basis(Vector3.UP, PI), [TILES[4], TILES[2], TILES[3]], 2)
		_done(b, l)
	for k in 4:
		var v := [-16.5, -8.0, 8.0, 16.5][k] as float
		if _free(9.2, v, 1.4):
			_take(9.2, v, 1.8)
			_cannon(b, 9.2, v)
	# The hammer crane, over the roofs.
	var c := _stand(b, 21.0, 24.0)
	for q in 4:
		var d := Vector3(1 if q % 2 else -1, 0, 1 if q / 2 else -1)
		for k in 6:
			c.prism(d * 1.6 + Vector3.UP * k * 4.0, d * 1.6 + Vector3.UP * (k + 1) * 4.0, 0.2, 0.2, 4, RUST)
			var e := Vector3(-d.z, 0, d.x)
			c.prism(d * 1.6 + Vector3.UP * k * 4.0, e * 1.6 + Vector3.UP * (k + 1) * 4.0, 0.08, 0.08, 3, RUST, 0)
	b.solid(Vector3(0, 3.0, 0), Vector3(4.0, 6.0, 4.0))
	for s: float in [-1.0, 1.0]:
		c.prism(Vector3(s * 0.8, 24.6, 9.0), Vector3(s * 0.8, 24.6, -20.0), 0.22, 0.22, 4, RUST)
		c.prism(Vector3(s * 0.8, 27.4, 0.0), Vector3(s * 0.8, 24.6, -20.0), 0.12, 0.12, 4, RUST)
		c.prism(Vector3(s * 0.8, 27.4, 0.0), Vector3(s * 0.8, 24.6, 9.0), 0.12, 0.12, 4, RUST)
	for k in 14:
		c.box(Vector3(0, 24.6, 8.0 - k * 2.0), Vector3(1.6, 0.16, 0.16), RUST)
	c.box(Vector3(0, 23.6, 7.4), Vector3(3.0, 2.6, 2.6), IRON)
	c.box(Vector3(0, 26.4, 0.4), Vector3(2.4, 2.2, 2.6), TILES[2].darkened(0.3))
	c.prism(Vector3(0, 24.4, -15.0), Vector3(0, 14.0, -15.0), 0.05, 0.05, 3, BLACK_IRON)
	c.prism(Vector3(-2.4, 13.4, -15.0), Vector3(2.4, 13.4, -15.0), 0.55, 0.4, 8, IRON.lightened(0.1)) # a gun on its hook
	_done(b, c)


func _cannon(b: MapBuilder, u: float, v: float) -> void:
	var l := _small(b, u, v, PI)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.62, 0.62, 0), Vector3(s * 0.76, 0.62, 0), 0.62, 0.62, 12, OAK)
		l.prism(Vector3(s * 0.6, 0.62, 0), Vector3(s * 0.8, 0.62, 0), 0.16, 0.16, 7, GOLD_)
		l.box(Vector3(s * 0.34, 0.6, -0.7), Vector3(0.14, 0.34, 2.2), OAK_DARK, Vector3(16, 0, 0))
	l.prism(Vector3(0, 0.95, -0.8), Vector3(0, 1.15, 1.5), 0.32, 0.2, 10, IRON)
	l.prism(Vector3(0, 1.14, 1.4), Vector3(0, 1.17, 1.66), 0.26, 0.26, 10, GOLD_)
	l.ovoid(Vector3(0, 0.93, -0.95), Vector3.ONE * 0.17, GOLD_, GOLD_.darkened(0.3), 4, 7)
	for k in 4:
		l.ovoid(Vector3(1.4 + (k % 2) * 0.3, 0.16 + 0.24 * (k / 3), -0.4 + (k / 2) * 0.3), Vector3.ONE * 0.16, IRON.lightened(0.08), IRON, 4, 6)
	b.solid(Vector3(0, 0.7, 0), Vector3(1.7, 1.4, 2.2))
	b.xf = Transform3D.IDENTITY


# --- The Academy ---------------------------------------------------------------------------------------------------------

## A front of columns between two towers, and over it the dome they looked at the star through.
func _academy(b: MapBuilder) -> void:
	_begin(TornadaLand.ACADEMY)
	var h: Rect2 = TornadaLand.HALLS[_r]
	var mid := h.get_center()
	# Its front looks at the square, along -v.
	var l := _stand(b, mid.x, mid.y, -PI * 0.5)
	var f := _fine(b)
	var x := h.size.x
	var z := h.size.y
	l.box(Vector3(0, 5.0, -1.0), Vector3(x, 11.0, z - 2.0), STONE_PALE)
	l.box(Vector3(0, 0.4, 0), Vector3(x + 0.4, 1.4, z + 0.2), STONE_DARK)
	l.box(Vector3(0, 10.6, 0), Vector3(x + 0.6, 0.6, z + 0.4), STONE)
	b.solid(Vector3(0, 5.0, 0), Vector3(x, 11.0, z))
	for k in 6:
		var at := Vector3((k - 2.5) * 2.5, 0.9, z * 0.5 - 0.5)
		pillar(l, at, 8.6, 0.42, STONE_PALE, 4)
	l.box(Vector3(0, 10.0, z * 0.5 - 0.6), Vector3(15.0, 1.0, 1.46), STONE_PALE)
	l.gable(Vector3(-7.6, 10.8, z * 0.5 + 0.13), Vector3(7.6, 10.8, z * 0.5 + 0.13), Vector3(0, 14.2, z * 0.5 + 0.13), STONE)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 7.8, 10.8, z * 0.5 + 0.1), Vector3(0, 14.3, z * 0.5 + 0.1), 0.3, 0.3, 5, STONE_PALE)
	_trencadis(f, Vector3(0, 12.0, z * 0.5 + 0.17), 1.0, Basis.IDENTITY, [TILES[0], TILES[2], TILES[5]], 3)
	for k in 5:
		_pane(l, b.xf * Transform3D(Basis.IDENTITY, Vector3((k - 2) * 2.5, 4.6, z * 0.5 - 1.96)), Vector2(1.3, 5.6))
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * (x * 0.5 - 1.6), 0, z * 0.5 - 1.7)
		l.box(c + Vector3.UP * 8.0, Vector3(3.6, 17.0, 3.6), STONE)
		l.box(c + Vector3.UP * 16.6, Vector3(4.2, 0.5, 4.2), STONE_PALE)
		l.prism(c + Vector3.UP * 16.8, c + Vector3.UP * 20.4, 1.7, 1.6, 8, STONE_PALE)
		_dome(l, c + Vector3.UP * 20.4, 1.8, 2.2, TILES[0])
		for y: float in [5.0, 9.6, 14.0]:
			_pane(l, b.xf * Transform3D(Basis.IDENTITY, c + Vector3(0, y, 1.83)), Vector2(1.1, 2.4))
	# The observatory: a slit in it, and the brass eye that looks out.
	l.prism(Vector3(0, 10.8, -3.0), Vector3(0, 13.6, -3.0), 5.6, 5.5, 18, STONE)
	_dome(l, Vector3(0, 13.6, -3.0), 5.6, 5.8, ROOFS[1], 12, false)
	l.box(Vector3(0, 17.6, 0.4), Vector3(1.5, 5.0, 4.6), BLACK_IRON, Vector3(-42, 0, 0))
	l.prism(Vector3(0, 16.0, -1.5), Vector3(0, 20.8, 4.0), 0.75, 0.95, 12, GOLD_)
	l.prism(Vector3(0, 20.6, 3.8), Vector3(0, 21.0, 4.24), 1.1, 1.1, 12, GOLD_.lightened(0.1))
	_lamp(b, b.xf * Vector3(0, 6.0, z * 0.5 + 1.6), 2.4, 14.0, 0.0)
	_done(b, l)


# --- Crown Hill ----------------------------------------------------------------------------------------------------------

## The palace of the Empire, white, with the crown over it that the whole city is lit by: nine horns of gold about a star.
func _crown(b: MapBuilder) -> void:
	_begin(TornadaLand.HILL)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(0, TornadaLand.CROWN, 0))
	var l := b.mesh()
	var f := _fine(b)
	for k in 3:
		l.prism(Vector3(0, k * 0.3 - 0.5, 0), Vector3(0, k * 0.3 + 0.1, 0), 15.4 - k * 0.8, 15.3 - k * 0.8, 24, STONE.darkened(0.05 * k))
	l.prism(Vector3(0, 0.5, 0), Vector3(0, 10.0, 0), 12.4, 12.0, 24, STONE_PALE)
	l.prism(Vector3(0, 9.8, 0), Vector3(0, 10.7, 0), 12.8, 13.1, 24, STONE)
	l.prism(Vector3(0, 10.6, 0), Vector3(0, 17.4, 0), 9.4, 9.0, 24, STONE_PALE)
	l.prism(Vector3(0, 17.2, 0), Vector3(0, 18.0, 0), 9.6, 9.8, 24, STONE)
	l.prism(Vector3(0, 18.0, 0), Vector3(0, 22.6, 0), 6.8, 6.4, 18, STONE_PALE)
	_dome(l, Vector3(0, 22.6, 0), 6.6, 6.2, TILES[0], 18, false)
	b.solid(Vector3(0, 6.0, 0), Vector3(23.4, 12.0, 11.0))
	b.solid(Vector3(0, 6.0, 0), Vector3(11.0, 12.0, 23.4))
	b.w.add_solid_xf(Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, TornadaLand.CROWN + 6.0, 0)), Vector3(17.6, 12.0, 17.6))
	for tier_: Array in [[12.25, 4.8, 24, 1.5, 5.4], [9.2, 14.0, 18, 1.3, 3.8], [6.6, 20.2, 12, 1.2, 2.4]]:
		for q in int(tier_[2]):
			var a := TAU * (q + 0.5) / int(tier_[2])
			var out := Vector3(sin(a), 0, cos(a))
			_pane(l, b.xf * Transform3D(Basis(Vector3.UP, a), out * (float(tier_[0]) + 0.03) + Vector3.UP * float(tier_[1])), Vector2(tier_[3], tier_[4]))
			var a2 := TAU * q / int(tier_[2])
			var o2 := Vector3(sin(a2), 0, cos(a2))
			l.prism(o2 * (float(tier_[0]) + 0.16) + Vector3.UP * (float(tier_[1]) - float(tier_[4]) * 0.68), o2 * (float(tier_[0]) + 0.1) + Vector3.UP * (float(tier_[1]) + float(tier_[4]) * 0.72), 0.24, 0.2, 6, STONE)
	for q in 24:
		var a := TAU * q / 24.0
		f.prism(Vector3(sin(a) * 12.9, 10.7, cos(a) * 12.9), Vector3(sin(a) * 12.9, 12.6, cos(a) * 12.9), 0.24, 0.03, 5, GOLD_)
	# Four doors, and over each a fan of glass.
	for q in 4:
		var a := TAU * q / 4.0 + PI / 6.0
		var turn := Basis(Vector3.UP, a)
		l.base = b.xf * Transform3D(turn, Vector3.ZERO)
		f.base = l.base
		l.box(Vector3(0, 3.4, 12.2), Vector3(6.4, 7.4, 2.4), STONE)
		l.box(Vector3(0, 7.3, 12.3), Vector3(7.0, 0.5, 3.0), STONE_PALE)
		l.box(Vector3(0, 2.4, 13.42), Vector3(2.9, 4.6, 0.12), OAK)
		for k in 7:
			var t0 := PI * k / 7.0
			var t1 := PI * (k + 1) / 7.0
			l.prism(Vector3(cos(t0) * 2.0, 4.6 + sin(t0) * 1.9, 13.45), Vector3(cos(t1) * 2.0, 4.6 + sin(t1) * 1.9, 13.45), 0.26, 0.26, 5, GOLD_)
		f.box(Vector3(0, 2.4, 13.5), Vector3(0.1, 4.6, 0.06), GOLD_)
		for k in 8:
			f.box(Vector3((k % 2) * 1.4 - 0.7, 0.9 + (k / 2) * 1.1, 13.5), Vector3(1.0, 0.8, 0.06), OAK_DARK)
	l.base = b.xf
	# The crown.
	for q in 9:
		var a := TAU * q / 9.0
		var out := Vector3(sin(a), 0, cos(a))
		var p := bend(out * 5.6 + Vector3.UP * 25.5, out * 10.6 + Vector3.UP * 34.0, out * 6.0 + Vector3.UP * 43.0, 8)
		for k in 8:
			l.prism(p[k], p[k + 1], lerpf(0.62, 0.12, k / 8.0), lerpf(0.62, 0.12, (k + 1) / 8.0), 6, GOLD_.lightened(0.05 * (k % 2)))
		l.ovoid(p[8] + Vector3.UP * 0.3, Vector3.ONE * 0.42, GOLD_.lightened(0.15), GOLD_, 4, 7)
	for k in 27:
		var a0 := TAU * k / 27.0
		var a1 := TAU * (k + 1) / 27.0
		l.prism(Vector3(sin(a0) * 7.4, 30.0, cos(a0) * 7.4), Vector3(sin(a1) * 7.4, 30.0, cos(a1) * 7.4), 0.3, 0.3, 5, GOLD_)
	b.add(l)
	var gem := MagitechLook.fine()
	gem.base = Transform3D(Basis.IDENTITY, Vector3(0, TornadaLand.CROWN + 36.0, 0))
	MagitechLook.gem(gem, Vector3.ZERO, Vector3.UP, 9.5, 2.0, Color(1.0, 0.9, 0.66), 8)
	for k in 8:
		var a := TAU * k / 8.0
		MagitechLook.gem(gem, Vector3(sin(a) * 1.6, -0.6, cos(a) * 1.6), Vector3(sin(a), 0.5, cos(a)), 3.0, 0.5, Color(1.0, 0.8, 0.5), 5)
	var star_ := MeshInstance3D.new()
	star_.name = "CrownStar"
	star_.mesh = gem.commit()
	star_.material_override = MagitechLook.crystal_material()
	star_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.w.add_child(star_)
	b.w.add_glow(Vector3(0, TornadaLand.CROWN + 36.0, 0), Color(1.0, 0.86, 0.58), 26.0, 0.0)
	_lamp(b, Vector3(0, TornadaLand.CROWN + 26.0, 0), 3.0, 60.0, 0.0)
	b.xf = Transform3D.IDENTITY
	# Its garden: beds in a ring, basins, lamps.
	for q in 6:
		var a := TAU * q / 6.0 + PI / 6.0
		var at := Vector3(sin(a) * 33.0, TornadaLand.CROWN, cos(a) * 33.0)
		b.xf = Transform3D(Basis(Vector3.UP, a), at)
		var m := _fine(b)
		if TornadaLand.WARDS[TornadaLand.HILL].any(func(p: Vector3) -> bool: return Vector2(p.y, p.x).distance_to(Vector2(at.x, at.z)) < 7.0):
			continue
		m.box(Vector3(0, 0.2, 0), Vector3(9.0, 0.7, 3.4), STONE_PALE)
		m.box(Vector3(0, 0.5, 0), Vector3(8.4, 0.3, 2.8), Color(0.14, 0.28, 0.1))
		for k in 22:
			var x := (k % 11 - 5) * 0.72
			var col: Color = [Color(0.9, 0.2, 0.2), Color(1.0, 0.8, 0.3), Color(0.92, 0.9, 0.95)][k % 3]
			m.ovoid(Vector3(x, 0.78, (k / 11 - 0.5) * 1.3), Vector3(0.22, 0.16, 0.22), col, col.darkened(0.3), 3, 5)
		b.solid(Vector3(0, 0.3, 0), Vector3(9.0, 0.9, 3.4))
	for q in 12:
		var a := TAU * (q + 0.5) / 12.0
		var at := Vector3(sin(a) * 22.0, TornadaLand.CROWN, cos(a) * 22.0)
		if TornadaLand.WARDS[TornadaLand.HILL].any(func(p: Vector3) -> bool: return Vector2(p.y, p.x).distance_to(Vector2(at.x, at.z)) < 3.4):
			continue
		b.xf = Transform3D(Basis(Vector3.UP, a), at)
		_fanal_at(b)
	b.xf = Transform3D.IDENTITY


# --- Out of reach ----------------------------------------------------------------------------------------------------------

## The sea the city looks on, hills with a farm's light here and there, and ships at anchor in the sky.
func _beyond(b: MapBuilder) -> void:
	var w: World = b.w
	_sea(w)
	var l := LowPoly.new()
	for ring in 2:
		var n := 30
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			var r := 330.0 + ring * 130.0
			var h0 := (16.0 + ring * 26.0) * (1.0 + 0.7 * sin(k * 1.9 + ring) + 0.3 * sin(k * 4.7))
			var h1 := (16.0 + ring * 26.0) * (1.0 + 0.7 * sin((k + 1) % n * 1.9 + ring) + 0.3 * sin((k + 1) % n * 4.7))
			var p0 := Vector3(sin(a0) * r, 0, cos(a0) * r)
			var p1 := Vector3(sin(a1) * r, 0, cos(a1) * r)
			var tone := Color(0.075, 0.09, 0.14).lerp(Color(0.12, 0.13, 0.2), ring * 0.8)
			l._tri(p0 + Vector3.DOWN * 20.0, p1 + Vector3.DOWN * 20.0, p1 + Vector3.UP * h1, p0 * 2.0, tone)
			l._tri(p0 + Vector3.DOWN * 20.0, p1 + Vector3.UP * h1, p0 + Vector3.UP * h0, p0 * 2.0, tone)
	var hills := MeshInstance3D.new()
	hills.name = "Hills"
	hills.mesh = l.commit()
	hills.material_override = b.no_fog()
	hills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(hills)
	for q in 3:
		var a := [2.3, 3.6, 4.9][q] as float
		_sky_ship(b, Vector3(sin(a) * 215.0, 62.0 + q * 11.0, cos(a) * 215.0), Vector3(cos(a), 0, -sin(a)), 2.2)


func _loot(b: MapBuilder) -> void:
	for i in TornadaLand.RING:
		_begin(i)
		var placed := 0
		for tries in 90:
			if placed >= 6:
				break
			var u := _rng.randf_range(-44.0 if TornadaLand.OUT[i] > TornadaLand.WALL else -12.0, 16.0 if TornadaLand.OUT[i] > TornadaLand.WALL else 54.0)
			var v := _rng.randf_range(-34.0, 34.0)
			var at := _p(b, u, v)
			if TornadaLand.sector(at.x, at.z) != i or not TornadaLand.tier(at.x, at.z) in [TornadaLand.GROUND, TornadaLand.UPPER] or Vector2(at.x, at.z).length() < TornadaLand.CORE + 4.0:
				continue
			if not _free(u, v, 1.0) or not b.w.grid.is_free(b.w.grid.to_cell(at)) or b.w.loot_spots.any(func(p: Vector3) -> bool: return p.distance_to(at) < 13.0):
				continue
			b.w.loot_spots.append(at)
			placed += 1
		b.w.pois.append(_p(b, TornadaLand.STANDARDS[i].x, TornadaLand.STANDARDS[i].y))
	for q in 6:
		var a := TAU * (q + 0.5) / 6.0
		b.w.loot_spots.append(Vector3(sin(a) * 19.0, TornadaLand.CROWN, cos(a) * 19.0))


## Water, smoke: one mesh or one swarm to a district.
func _lay_works(b: MapBuilder) -> void:
	var stream := look_of("endins_stream")
	for i: int in _streams:
		var mi := MeshInstance3D.new()
		mi.name = "water%d" % i
		mi.mesh = (_streams[i] as SurfaceTool).commit()
		mi.material_override = stream
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.w.add_child(mi)
	_streams.clear()
	_lay_smoke(b)


func _lay_smoke(b: MapBuilder) -> void:
	if not _smokes.is_empty():
		_swarm(b, quad(), look_of("endins_air", 0), _smokes.duplicate(), AABB(Vector3(-2, 0, -2), Vector3(8, 14, 8)), [90.0, 130.0, 190.0][b.quality], "smoke")
	_smokes.clear()


# --- The two faces ---------------------------------------------------------------------------------------------------------

func _face(b: MapBuilder, i: int, face: int) -> void:
	_begin(i)
	_cloths = SurfaceTool.new()
	_cloths.begin(Mesh.PRIMITIVE_TRIANGLES)
	b.xf = Transform3D.IDENTITY
	if face == TornadaFaces.OURS:
		_ours(b, i)
	else:
		_theirs(b, i)
	b.xf = Transform3D.IDENTITY
	_lay_details(b)
	var hung := _cloths.commit()
	if hung.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.name = "cloth"
		mi.mesh = hung
		mi.material_override = look_of("endins_cloth")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = [80.0, 110.0, 160.0][b.quality]
		b.w.add_child(mi)


## The panes of a district that have somebody behind them, `part` of them, in these colours.
func _light_panes(b: MapBuilder, i: int, part: float, tones: Array) -> void:
	var l := b.mesh()
	l.base = Transform3D.IDENTITY
	l.stuff = Grain.LIT
	for p: Array in panes.get(i, []):
		if _rng.randf() < part:
			var f: Transform3D = p[0]
			f.origin += f.basis.z * 0.02
			_quad(l, f, p[1], tones[_rng.randi() % tones.size()])
	b.add(l)


## A long cloth from a wall, its upper edge pinned.
func _banner(at: Vector3, turn: Basis, wide: float, long: float, tone: Color, sign_: Color) -> void:
	var x := turn.x * wide * 0.5
	var steps := 4
	for k in steps:
		var y0 := Vector3.DOWN * long * k / steps
		var y1 := Vector3.DOWN * long * (k + 1) / steps
		var f0 := 0.5 * k / steps
		var f1 := 0.5 * (k + 1.0) / steps
		_hang(_cloths, [at - x + y0, at + x + y0, at + x + y1, at - x + y1], [f0, f0, f1, f1], tone.darkened(0.05 * (k % 2)))
	var c := at + Vector3.DOWN * long * 0.42 + turn.z * 0.03
	for k in 8: # a star, or a claw's four strokes
		var a := TAU * k / 8.0
		var d := turn.x * sin(a) + Vector3.UP * cos(a)
		var s := turn.x * cos(a) - Vector3.UP * sin(a)
		_hang(_cloths, [c + s * 0.08 * wide, c - s * 0.08 * wide, c + d * wide * (0.36 if k % 2 == 0 else 0.22)], [0.2, 0.2, 0.2], sign_)


func _ours(b: MapBuilder, i: int) -> void:
	_light_panes(b, i, 0.62, LIT_PANES)
	# Cloth in the Navy's blue from the fronts of the square, awnings over the shops, a string of lamps across the streets.
	var near := TornadaLand.houses().filter(func(h: Array) -> bool: return h[6] == i)
	for k in near.size():
		var h: Array = near[k]
		var at: Vector2 = h[0]
		var frame := Transform3D(Basis(Vector3.UP, float(h[1])), Vector3(at.x, b.terrain.ground_height(at.x, at.y), at.y))
		var zf := float(h[3]) * 0.5
		var tall := GROUND_FLOOR + (int(h[4]) - 1) * FLOOR_TALL
		if k % 3 == 0:
			for s: float in [-1.0, 1.0]:
				_banner(frame * Vector3(s * (float(h[2]) * 0.5 - 0.7), tall - 0.7, zf + 0.35), frame.basis, 1.0, minf(4.6, tall - 4.0), NAVY_CLOTH, GOLD_.lightened(0.2))
		if k % 2 == 1:
			var tone: Color = CLOTHS[k % 4]
			var w := float(h[2]) - 1.6
			for n in 4:
				var x0 := (n / 4.0 - 0.5) * w
				var x1 := ((n + 1) / 4.0 - 0.5) * w
				_hang(_cloths, [frame * Vector3(x0, 3.4, zf + 0.12), frame * Vector3(x1, 3.4, zf + 0.12), frame * Vector3(x1, 2.75, zf + 1.6), frame * Vector3(x0, 2.75, zf + 1.6)], [0.0, 0.0, 0.12, 0.12], tone if n % 2 else Color(0.9, 0.87, 0.78))
		b.xf = frame
		var f := _fine(b)
		for n in 3: # flowers on a sill
			if (k + n) % 2 == 0:
				var x := (n - 1) * float(h[2]) * 0.3
				f.box(Vector3(x, GROUND_FLOOR + 0.5, zf + 0.72), Vector3(0.9, 0.2, 0.2), CLAY)
				for q in 4:
					f.ovoid(Vector3(x + (q - 1.5) * 0.22, GROUND_FLOOR + 0.68, zf + 0.72), Vector3.ONE * 0.14, [Color(0.9, 0.2, 0.26), Color(0.95, 0.6, 0.75), Color(1.0, 0.8, 0.3)][(q + k) % 3], Color(0.2, 0.34, 0.12), 3, 5)
	b.xf = Transform3D.IDENTITY
	if i == TornadaLand.HILL:
		return
	_begin(i)
	# The line the tram runs on, lit from end to end of the district.
	for r: float in ([111.5] if TornadaLand.OUT[i] > TornadaLand.WALL else [66.0]):
		var l := b.mesh()
		l.base = Transform3D.IDENTITY
		l.stuff = Grain.LIT
		var a := TornadaLand.bearing(i)
		const N := 18
		var half := TAU / 12.0 - 7.0 / r
		var y := (TornadaLand.LOW if r > TornadaLand.WALL else TornadaLand.HIGH) + 5.6
		for k in N:
			var t0 := a + lerpf(-half, half, float(k) / N)
			var t1 := a + lerpf(-half, half, float(k + 1) / N)
			l.prism(Vector3(sin(t0) * r, y, cos(t0) * r), Vector3(sin(t1) * r, y, cos(t1) * r), 0.045, 0.045, 4, Color(0.62, 0.9, 1.0), 0)
		l.stuff = Grain.PLAIN
		b.add(l)
	match i:
		TornadaLand.MARKET:
			var h: Rect2 = TornadaLand.HALLS[i]
			var glass := b.mesh()
			glass.base = Transform3D.IDENTITY
			glass.stuff = Grain.LIT
			var iron := LowPoly.new()
			var spine := Transform3D(Basis(_f.basis.z, Vector3.UP, -_f.basis.x), _p(b, h.get_center().x, 0.0))
			_vault(iron, glass, spine, h.size.x - 0.1, h.size.y, 5.55, 4.75, 8, [Color(1.0, 0.86, 0.55), Color(0.4, 0.72, 0.6), Color(0.95, 0.66, 0.32), Color(0.6, 0.82, 0.88), Color(0.9, 0.42, 0.32)])
			glass.base = Transform3D.IDENTITY
			b.add(glass)
			for at: Array in [[-6.5, -7.5, 0.5], [-6.0, 9.4, 2.4], [6.8, -9.0, 1.2]]:
				if _free(at[0], at[1], 1.4):
					_stall(b, at[0], at[1], at[2], CLOTHS[int(at[2]) % 4])
		TornadaLand.ARSENAL, TornadaLand.DOCKS:
			for s: float in [-1.0, 1.0]:
				_banner(_p(b, 11.9, s * 5.8, 8.4), _f.basis * Basis(Vector3.UP, PI), 2.0, 6.4, NAVY_CLOTH, GOLD_.lightened(0.2))
		TornadaLand.ACADEMY:
			for s: float in [-1.0, 1.0]:
				_banner(_p(b, 8.5 + s * 7.9, 12.6, 13.6), _f.basis * Basis(Vector3.UP, -PI * 0.5), 1.6, 7.0, NAVY_CLOTH, GOLD_.lightened(0.2))


func _theirs(b: MapBuilder, i: int) -> void:
	_light_panes(b, i, 0.13, [RED, Color(1.0, 0.4, 0.14)])
	var near := TornadaLand.houses().filter(func(h: Array) -> bool: return h[6] == i)
	for k in near.size():
		var h: Array = near[k]
		var at: Vector2 = h[0]
		var frame := Transform3D(Basis(Vector3.UP, float(h[1])), Vector3(at.x, b.terrain.ground_height(at.x, at.y), at.y))
		var zf := float(h[3]) * 0.5
		var wide: float = h[2]
		var tall := GROUND_FLOOR + (int(h[4]) - 1) * FLOOR_TALL
		b.xf = frame
		if k % 3 == 1:
			_scaffold(b, wide, zf, tall)
		elif k % 3 == 2:
			for n in 4: # plates of iron over its windows
				var p := Vector3(_rng.randf_range(-0.36, 0.36) * wide, _rng.randf_range(1.2, tall - 1.0), zf + 0.14)
				var l := b.cell()
				l.box(p, Vector3(1.5, 1.7, 0.08), BLACK_IRON.lerp(RUST, _rng.randf() * 0.7), Vector3(0, 0, _rng.randf_range(-9, 9)))
				for q in 4:
					l.box(p + Vector3((q % 2 - 0.5) * 1.2, (q / 2 - 0.5) * 1.3, 0.06), Vector3(0.12, 0.12, 0.06), IRON.lightened(0.3))
			_banner(frame * Vector3(0, tall - 0.4, zf + 0.4), frame.basis, 1.7, minf(5.4, tall - 3.0), THEIR_CLOTH, Color(0.86, 0.78, 0.6))
		if k % 4 == 0: # their stove pipes, out through the roof
			var l := b.cell()
			var x := wide * 0.22
			l.prism(Vector3(x, tall - 1.0, 0), Vector3(x, tall + 4.6, 0), 0.5, 0.42, 8, BLACK_IRON)
			l.prism(Vector3(x, tall + 2.0, 0), Vector3(x, tall + 2.3, 0), 0.56, 0.56, 8, RUST)
			l.prism(Vector3(x, tall + 4.5, 0), Vector3(x, tall + 4.9, 0), 0.62, 0.62, 8, RUST)
			for q in 7:
				_smokes.append([frame * Vector3(x, tall + 4.8, 0), 2.3, 11.0, 0.12, (q + 0.3) / 7.0])
	b.xf = Transform3D.IDENTITY
	_begin(i)
	# On the ground: barricades that leave a way through, red lamps on hooks, coal, shells, drums of cable, a gun under sacks.
	var reach := 30.0
	var kinds := ["barricade", "lamp", "coal", "shells", "drum", "lamp", "barricade", "pipes", "shells", "lamp", "coal", "barricade", "drum", "lamp"]
	for n in kinds.size():
		for tries in 24:
			var a := _rng.randf() * TAU
			var r := _rng.randf_range(8.0, reach)
			var u := cos(a) * r
			var v := sin(a) * r
			var at := _p(b, u, v)
			if i == TornadaLand.HILL and (Vector2(at.x, at.z).length() < 18.0 or Vector2(at.x, at.z).length() > 36.0):
				continue
			if TornadaLand.region(at.x, at.z) != i or not TornadaLand.tier(at.x, at.z) in [TornadaLand.GROUND, TornadaLand.UPPER, TornadaLand.TOP] or not _free(u, v, 2.6) or TornadaLand.off_road(at.x, at.z) < 8.0:
				continue
			if not _clear_round(b, at, 3.2):
				continue
			_take(u, v, 2.6)
			_their_thing(b, kinds[n], u, v, atan2(v, u) + PI * 0.5)
			break
	if not _smokes.is_empty():
		_swarm_here(b)


## Whether there is nothing solid within so much of a place, in the city as it always is.
func _clear_round(b: MapBuilder, at: Vector3, room: float) -> bool:
	for k in 8:
		var p := at + Vector3(cos(k * TAU / 8.0), 0, sin(k * TAU / 8.0)) * room
		if absf(b.terrain.ground_height(p.x, p.z) - at.y) > 0.3 or b.w.loot_spots.any(func(q: Vector3) -> bool: return q.distance_to(at) < 3.0):
			return false
		for h: Array in TornadaLand.houses():
			var d := (Vector2(p.x, p.z) - (h[0] as Vector2)).rotated(float(h[1]))
			if absf(d.x) < float(h[2]) * 0.5 + 0.6 and absf(d.y) < float(h[3]) * 0.5 + 0.6:
				return false
	for i in TornadaLand.RING:
		var uv := TornadaLand.within(i, at.x, at.z)
		if TornadaLand.HALLS[i].grow(room).has_point(uv):
			return false
	return true


## Smoke that belongs to a face: on a node of its own under it.
func _swarm_here(b: MapBuilder) -> void:
	var life: EndinsLife = b.w.endins_life
	var before := life.get_child_count() if life else 0
	_swarm(b, quad(), look_of("endins_air", 0), _smokes.duplicate(), AABB(Vector3(-3, 0, -3), Vector3(10, 16, 10)), 0.0, "their_smoke")
	_smokes.clear()
	life = b.w.endins_life
	while life.get_child_count() > before:
		var n := life.get_child(before)
		life.remove_child(n)
		b.w.add_child(n)


func _scaffold(b: MapBuilder, wide: float, zf: float, tall: float) -> void:
	var l := b.cell()
	var pole := Color(0.3, 0.2, 0.13)
	var n := 3
	for k in n + 1:
		var x := (float(k) / n - 0.5) * (wide - 0.8)
		l.prism(Vector3(x, -0.2, zf + 1.5), Vector3(x, tall + 0.8, zf + 1.5), 0.08, 0.07, 5, pole)
	var y := 3.3
	while y < tall:
		l.box(Vector3(0, y, zf + 0.95), Vector3(wide - 0.4, 0.1, 1.2), OAK)
		l.prism(Vector3(-wide * 0.5 + 0.2, y + 0.95, zf + 1.5), Vector3(wide * 0.5 - 0.2, y + 0.95, zf + 1.5), 0.05, 0.05, 4, pole)
		var s := 1.0 if int(y) % 2 else -1.0
		l.prism(Vector3(-s * wide * 0.4, y - 3.0, zf + 1.52), Vector3(s * wide * 0.1, y, zf + 1.52), 0.05, 0.05, 4, pole)
		y += 2.9
	l.box(Vector3(wide * 0.2, 4.1, zf + 0.8), Vector3(0.9, 0.9, 0.8), OAK_DARK)
	l.ovoid(Vector3(-wide * 0.25, 3.7, zf + 0.9), Vector3(0.5, 0.34, 0.4), Color(0.44, 0.38, 0.26), Color(0.3, 0.25, 0.16), 4, 7)


func _their_thing(b: MapBuilder, kind: String, u: float, v: float, turn: float) -> void:
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, turn), _p(b, u, v))
	var l := b.cell()
	match kind:
		"barricade": # doors, a cart, rails, all of it spiked
			for k in 5:
				var x := (k - 2) * 1.05
				l.box(Vector3(x, 0.75, 0), Vector3(1.0, 1.5 + 0.3 * (k % 2), 0.16), [OAK, OAK_DARK, BLACK_IRON, OAK, RUST][k], Vector3(-14, 0, _rng.randf_range(-7, 7)))
				l.prism(Vector3(x, 0.2, 0.3), Vector3(x + 0.2, 1.5, -1.0), 0.09, 0.015, 5, OAK)
			l.box(Vector3(0, 0.4, 0.4), Vector3(5.2, 0.7, 0.6), Color(0.42, 0.36, 0.25))
			b.solid(Vector3(0, 0.8, 0.1), Vector3(5.2, 1.6, 0.9))
		"lamp":
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 3.1, 0), 0.09, 0.07, 5, BLACK_IRON)
			l.prism(Vector3(0, 3.05, 0), Vector3(0.7, 3.15, 0), 0.05, 0.04, 4, BLACK_IRON)
			l.stuff = Grain.LIT
			l.ovoid(Vector3(0.7, 2.75, 0), Vector3(0.2, 0.26, 0.2), Color(1.0, 0.36, 0.14), RED, 4, 7)
			l.stuff = Grain.PLAIN
			for k in 4:
				l.prism(Vector3(0.7 + cos(k * PI * 0.5) * 0.22, 2.45, sin(k * PI * 0.5) * 0.22), Vector3(0.7 + cos(k * PI * 0.5) * 0.22, 3.05, sin(k * PI * 0.5) * 0.22), 0.02, 0.02, 3, BLACK_IRON)
			b.solid(Vector3(0, 1.4, 0), Vector3(0.3, 2.8, 0.3))
			b.w.add_glow(b.xf * Vector3(0.7, 2.75, 0), RED, 2.0, 90.0, true)
		"coal":
			for k in 12:
				var a := k * 2.4
				var r := 0.3 * sqrt(k)
				l.ovoid(Vector3(cos(a) * r, 0.5 - r * 0.3, sin(a) * r), Vector3(0.5, 0.42, 0.46), Color(0.07, 0.07, 0.08), Color(0.03, 0.03, 0.035), 3, 6)
			b.solid(Vector3(0, 0.4, 0), Vector3(2.0, 0.9, 2.0))
		"shells":
			for k in 6:
				var x := (k % 3 - 1) * 0.42
				var z := (k / 3 - 0.5) * 0.46
				l.prism(Vector3(x, 0, z), Vector3(x, 0.75, z), 0.17, 0.17, 8, GOLD_.darkened(0.25))
				l.prism(Vector3(x, 0.75, z), Vector3(x, 1.15, z), 0.17, 0.02, 8, RUST)
			l.box(Vector3(1.4, 0.35, 0), Vector3(1.0, 0.7, 0.8), OAK_DARK)
			b.solid(Vector3(0.5, 0.5, 0), Vector3(2.4, 1.0, 1.0))
		"drum":
			l.prism(Vector3(-0.5, 0.85, 0), Vector3(-0.4, 0.85, 0), 0.85, 0.85, 14, OAK)
			l.prism(Vector3(0.4, 0.85, 0), Vector3(0.5, 0.85, 0), 0.85, 0.85, 14, OAK)
			l.prism(Vector3(-0.4, 0.85, 0), Vector3(0.4, 0.85, 0), 0.58, 0.58, 12, BLACK_IRON)
			b.solid(Vector3(0, 0.85, 0), Vector3(1.1, 1.7, 1.5))
		"pipes":
			for k in 3:
				l.prism(Vector3((k - 1) * 0.6, 0.34 + (0.5 if k == 1 else 0.0), -1.8), Vector3((k - 1) * 0.6, 0.34 + (0.5 if k == 1 else 0.0), 1.8), 0.32, 0.32, 9, RUST if k == 1 else BLACK_IRON)
			b.solid(Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 3.6))
	b.xf = Transform3D.IDENTITY
