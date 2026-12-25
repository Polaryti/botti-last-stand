@tool
class_name MapEndins
extends EndinsWorks
## Endins (docs/ENDINS.md): the floor of the inside of the world. In the middle a square that is a sundial, and on it the
## tower that holds the sun; round it six regions cut into terraces of dry stone: sunflowers taller than a man, a white
## town, flooded rice that mirrors the land overhead, olives, lavender and springs, and the winch that turned the
## eyelid. What every region shares is EndinsGround; what is out of reach is InnerSun.


var _gaps: Array[Vector3] = [] # where a channel goes through the bank of a field


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 616
	for i in EndinsLand.COUNT:
		w.map_marks.append({"at": EndinsLand.centre(i), "name": EndinsLand.NAMES[i], "label_offset": 0.0})
	_begin(EndinsLand.SUNFLOWERS)
	for n in 4:
		w.start_spots.append(_p(b, 4.0 + n * 1.5, -10.0 + n * 1.5))
	_walls(b)
	for i in EndinsLand.RING:
		_ways(b, i)
	_aqueduct(b)
	_square(b)
	_tower(b)
	_sunflowers(b)
	_yard(b)
	_town(b)
	_yard(b)
	_rice(b)
	_yard(b)
	_olives(b)
	_yard(b)
	_lavender(b)
	_yard(b)
	_winch(b)
	_yard(b)
	for i in EndinsLand.RING:
		_level_walls(b, i)
	_roads(b)
	_road_stones(b)
	# What is solid, picked up or stands guard is in the same place on every phone, whatever its graphics: so nothing whose
	# number goes by them may draw from the same lot before it.
	_rng.seed = 617
	_about(b)
	_wild(b)
	_rng.seed = 618
	_scatter(b)
	_guardians(b)
	_lay_works(b)
	_lay_details(b)


# --- The square and the tower -------------------------------------------------------------------------------

## The square is a sundial: the line of the day goes round it, over the signs of the six regions and four and twenty hours.
func _square(b: MapBuilder) -> void:
	_begin(EndinsLand.CAPITAL)
	var l := LowPoly.built()
	var c := Vector3.ZERO
	_paving(b, l, c, 14.0, 19.0, LIME_SHADE, LIME.darkened(0.12), 36, 0.05)
	_paving(b, l, c, 19.0, 19.9, TILE, TILE_PALE, 72, 0.06)
	for r: Array in [[19.9, 24.6], [24.6, 29.6], [31.4, 37.4]]:
		_paving(b, l, c, r[0], r[1], LIME_SHADE.lerp(DRY, 0.25), LIME_SHADE.darkened(0.05), 48, 0.05)
	_paving(b, l, c, 29.6, 31.4, TILE.darkened(0.12), TILE, 72, 0.06)
	b.w.add_child(_mesh_of(l))
	var s := LowPoly.built()
	for n in 24:
		var a := TAU * n / 24.0
		var out := Vector3(cos(a), 0, sin(a))
		_inlay(b, s, [out * 20.4, out * (29.2 if n % 2 == 0 else 24.2)], 0.22 if n % 6 == 0 else 0.12, BRASS)
	_inlay_ring(b, s, c, 30.5, 0.14, BRASS)
	_inlay_ring(b, s, c, 24.6, 0.1, BRASS)
	_signs(b, s, c, 30.5, 36, BRASS.lightened(0.15), 0.9)
	b.w.add_child(_mesh_of(s))
	# Its hand goes round with the day, over the stones: a sun of brass at the one end, at the other the moon.
	var hand := LowPoly.new()
	hand.box(Vector3(0, 0, 24.6), Vector3(0.34, 0.05, 9.2), BRASS.lightened(0.1))
	hand.prism(Vector3(0, -0.03, 30.5), Vector3(0, 0.07, 30.5), 0.95, 0.9, 16, Color(1.0, 0.8, 0.36))
	for k in 16:
		var t := TAU * k / 16.0
		var d := Vector3(sin(t), 0, cos(t))
		hand.gable(Vector3(0, 0.05, 30.5) + d * 1.02 + d.cross(Vector3.UP) * 0.2, Vector3(0, 0.05, 30.5) + d * 1.02 - d.cross(Vector3.UP) * 0.2, Vector3(0, 0.05, 30.5) + d * (1.75 if k % 2 else 1.4), Color(1.0, 0.76, 0.3))
	hand.box(Vector3(0, 0, -24.6), Vector3(0.2, 0.05, 9.2), Color(0.5, 0.56, 0.7))
	for k in 9:
		var t := lerpf(-0.5, PI + 0.5, k / 8.0)
		var wide := 0.42 * sin(PI * (k + 0.5) / 9.0) + 0.06
		hand.box(Vector3(cos(t) * 0.8, 0.02, -30.5 - sin(t) * 0.8), Vector3(wide, 0.07, 0.42), Color(0.72, 0.8, 0.95), Vector3(0, rad_to_deg(t), 0))
	_moving(b, hand, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), EndinsLife.HAND, Vector3.UP, 0.0).visibility_range_end = 0.0
	# At each road, its arch; between them, orange trees in tubs, seats, and a basin the water never stops falling into.
	for q in EndinsLand.RING:
		var a := TAU * q / EndinsLand.RING
		var d := Vector3(sin(a), 0, cos(a))
		b.xf = MapGelmar.facing(d * 38.4, d)
		var m := b.mesh()
		_gate_arch(b, m, 8.6, 8.0)
		_done(b, m)
		for f: float in [-0.29, 0.29]:
			var a2 := a + f * TAU / EndinsLand.RING * 2.0 * 0.5
			var at := Vector3(sin(a2), 0, cos(a2)) * 35.4
			b.xf = MapGelmar.facing(at, -at.normalized())
			var t := b.cell()
			t.prism(Vector3(0, 0, 0), Vector3(0, 0.75, 0), 0.62, 0.8, 8, TILE.lerp(LIME, 0.15))
			t.prism(Vector3(0, 0.72, 0), Vector3(0, 0.84, 0), 0.9, 0.9, 8, LIME)
			_orange_tree(t, Vector3(0, 0.75, 0), 0.95)
			b.solid(Vector3(0, 0.5, 0), Vector3(1.4, 1.0, 1.4))
	for i in EndinsLand.RING:
		var a := EndinsLand.bearing(i)
		var d := Vector3(sin(a), 0, cos(a))
		for s2: float in [-1.0, 1.0]:
			var at := d * 33.6 + d.cross(Vector3.UP) * s2 * 7.6
			b.xf = MapGelmar.facing(at, -at.normalized())
			var t := b.cell()
			t.box(Vector3(0, 0.42, 0), Vector3(3.0, 0.16, 0.8), LIME)
			t.box(Vector3(0, 0.95, -0.42), Vector3(3.0, 1.0, 0.18), TILE.lerp(LIME, 0.1))
			t.box(Vector3(0, 1.5, -0.42), Vector3(3.2, 0.14, 0.3), LIME)
			for x: float in [-1.2, 1.2]:
				t.box(Vector3(x, 0.18, 0), Vector3(0.3, 0.4, 0.7), LIME_SHADE)
			b.solid(Vector3(0, 0.75, -0.1), Vector3(3.1, 1.5, 0.9))
		b.xf = Transform3D.IDENTITY
	for q in 6: # lamps between the hours
		var a := TAU * (q + 0.25) / 6.0
		_post_lamp(b, cos(a) * 27.2, sin(a) * 27.2, a)
	for n in 6:
		var a := TAU * (n + 0.5) / 6.0
		b.w.loot_spots.append(Vector3(sin(a) * 26.0, 0, cos(a) * 26.0))
	b.w.pois.append(Vector3(0, 0, 27))


func _mesh_of(l: LowPoly) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	return mi


func _orange_tree(l: LowPoly, at: Vector3, size := 1.0) -> void:
	var leaf := Color(0.16, 0.34, 0.12)
	l.prism(at, at + Vector3(0.05, 1.5, 0) * size, 0.11 * size, 0.08 * size, 6, OAK)
	l.ovoid(at + Vector3(0.05, 2.35, 0) * size, Vector3(1.05, 0.95, 1.05) * size, leaf, leaf.darkened(0.35), 5, 9)
	l.ovoid(at + Vector3(0.5, 1.95, 0.3) * size, Vector3(0.6, 0.5, 0.6) * size, leaf.lightened(0.05), leaf.darkened(0.35), 4, 7)
	for k in 9:
		var a := k * 2.39996
		var y := 0.55 - k * 0.12
		l.ovoid(at + (Vector3(0.05, 2.35, 0) + Vector3(cos(a) * sqrt(1.0 - y * y) * 1.02, y * 0.93, sin(a) * sqrt(1.0 - y * y) * 1.02)) * size, Vector3.ONE * 0.11 * size, Color(0.95, 0.5, 0.1), Color(0.7, 0.32, 0.06), 3, 5)


## An arch over a road, white and blue: two piers, a round of stones in two colours, and over it a sun of brass.
func _gate_arch(b: MapBuilder, l: LowPoly, wide: float, spring: float) -> void:
	for s: float in [-1.0, 1.0]:
		var x := s * (wide * 0.5 + 0.9)
		l.box(Vector3(x, spring * 0.5 - 0.5, 0), Vector3(1.8, spring + 1.0, 1.8), LIME)
		l.box(Vector3(x, 0.4, 0), Vector3(2.1, 1.1, 2.1), TILE.lerp(LIME, 0.1))
		l.box(Vector3(x, spring + 0.1, 0), Vector3(2.3, 0.34, 2.3), LIME_SHADE)
		l.prism(Vector3(x, spring + 0.25, 0), Vector3(x, spring + 1.9, 0), 0.7, 0.1, 8, TILE)
		l.prism(Vector3(x, spring + 1.85, 0), Vector3(x, spring + 2.5, 0), 0.09, 0.02, 5, BRASS)
		b.solid(Vector3(x, spring * 0.5, 0), Vector3(1.8, spring, 1.8))
	var r := wide * 0.5 + 0.35
	for k in 13:
		var t := PI * (k + 0.5) / 13.0
		var way := Vector3(cos(t), sin(t) * 0.8, 0)
		l.turned_box(Vector3(0, spring, 0) + way * r, Vector3(PI * r / 13.0 * 1.12, 0.8, 1.3), LIME if k % 2 else TILE, Basis(Vector3.BACK, t - PI * 0.5))
	var top := Vector3(0, spring + r * 0.8 + 1.4, 0)
	l.prism(top - Vector3(0, 1.0, 0), top, 0.14, 0.1, 6, BRASS)
	l.prism(top + Vector3(0, 0.45, -0.1), top + Vector3(0, 0.45, 0.1), 0.5, 0.5, 12, Color(1.0, 0.8, 0.4))
	for k in 12:
		var t := TAU * k / 12.0
		var d := Vector3(cos(t), sin(t), 0)
		l.prism(top + Vector3(0, 0.45, 0) + d * 0.55, top + Vector3(0, 0.45, 0) + d * (1.05 if k % 2 else 0.8), 0.07, 0.01, 4, BRASS)


## The tower that holds the sun: white drums, each narrower, banded in tile and brass, and from its top five hands of gold.
func _tower(b: MapBuilder) -> void:
	_begin(EndinsLand.CAPITAL)
	b.xf = Transform3D.IDENTITY
	var l := b.mesh()
	for k in 4:
		l.prism(Vector3(0, k * 0.42 - 0.4, 0), Vector3(0, k * 0.42 + 0.06, 0), 14.0 - k * 1.3, 13.9 - k * 1.3, 28, LIME.darkened(0.12 + 0.03 * k))
	var y := 1.3
	var r := 8.4
	for k in 7:
		var tall := 13.0 - k * 0.9
		l.prism(Vector3(0, y, 0), Vector3(0, y + tall, 0), r, r * 0.86, 18, LIME.darkened(0.03 * (k % 2)))
		l.prism(Vector3(0, y + tall - 0.7, 0), Vector3(0, y + tall + 0.5, 0), r * 0.9, r * 0.96, 18, TILE)
		l.prism(Vector3(0, y + tall + 0.45, 0), Vector3(0, y + tall + 0.8, 0), r * 1.0, r * 1.0, 18, BRASS)
		for q in 9: # tall windows, lit, each under a round of tile
			var a := TAU * q / 9.0 + k * 0.35
			var d := Vector3(sin(a), 0, cos(a))
			var at := d * r * 0.915 + Vector3.UP * (y + tall * 0.5)
			var f := Basis(Vector3.UP, a)
			l.stuff = Grain.LIT
			l.turned_box(at, Vector3(1.0, 3.2, 0.7), Color(1.0, 0.78, 0.42), f)
			l.stuff = Grain.PLAIN
			l.turned_box(at + d * 0.06, Vector3(0.1, 3.2, 0.7), OAK_DARK, f)
			for s: float in [-1.0, 1.0]:
				l.turned_box(at + f * Vector3(s * 0.62, 0, 0.14), Vector3(0.22, 3.5, 0.7), LIME, f)
			for t in 4:
				var t0 := PI * t / 4.0
				var t1 := PI * (t + 1) / 4.0
				l.prism(at + f * Vector3(cos(t0) * 0.62, 1.7 + sin(t0) * 0.62, 0.36), at + f * Vector3(cos(t1) * 0.62, 1.7 + sin(t1) * 0.62, 0.36), 0.16, 0.16, 4, TILE_PALE)
		if k in [1, 3, 5]: # a gallery on corbels
			l.prism(Vector3(0, y + 0.1, 0), Vector3(0, y + 0.45, 0), r * 1.2, r * 1.22, 18, LIME_SHADE)
			for q in 18:
				var a := TAU * q / 18.0
				var d := Vector3(sin(a), 0, cos(a))
				l.prism(d * r * 1.17 + Vector3.UP * (y + 0.4), d * r * 1.17 + Vector3.UP * (y + 1.3), 0.08, 0.08, 4, BRASS)
				var e := Vector3(sin(a + TAU / 18.0), 0, cos(a + TAU / 18.0))
				l.prism(d * r * 1.17 + Vector3.UP * (y + 1.3), e * r * 1.17 + Vector3.UP * (y + 1.3), 0.07, 0.07, 4, BRASS)
		y += tall + 0.8
		r *= 0.84
	for q in 5:
		var a := TAU * q / 5.0
		var d := Vector3(sin(a), 0, cos(a))
		var p := bend(d * r * 0.9 + Vector3.UP * (y - 2.0), d * 28.0 + Vector3.UP * (y + 8.0), d * 21.5 + Vector3.UP * (EndinsLand.SUN.y - 2.0), 10)
		for i in p.size() - 1:
			l.prism(p[i], p[i + 1], lerpf(1.6, 0.4, i / 10.0), lerpf(1.6, 0.4, (i + 1) / 10.0), 7, BRASS.darkened(0.1 * (i % 2)))
		for f in 3: # its fingers
			var tip: Vector3 = p[-1]
			var side := d.cross(Vector3.UP) * (f - 1) * 1.7
			l.prism(tip, tip + side + Vector3.UP * 3.2 - d * 0.5, 0.4, 0.26, 6, BRASS.lightened(0.06))
			l.prism(tip + side + Vector3.UP * 3.2 - d * 0.5, tip + side * 1.2 + Vector3.UP * 5.4 - d * 3.0, 0.26, 0.05, 6, BRASS.lightened(0.12))
	# Its door, shut for good, and the lids of iron over it.
	for q in 3:
		var a := TAU * q / 3.0
		var f := MapGelmar.facing(Vector3(sin(a), 0, cos(a)) * 8.1 + Vector3.UP * 1.3, Vector3(sin(a), 0, cos(a)))
		l.base = f
		l.box(Vector3(0, 2.2, 0), Vector3(3.6, 4.6, 1.6), LIME_SHADE)
		l.box(Vector3(0, 1.9, 0.75), Vector3(2.4, 3.8, 0.3), IRON)
		for k in 5:
			l.prism(Vector3(-1.1, 0.4 + k * 0.8, 0.92), Vector3(1.1, 0.4 + k * 0.8, 0.92), 0.08, 0.08, 5, BRASS)
		l.prism(Vector3(0, 2.4, 0.9), Vector3(0, 2.4, 1.1), 0.6, 0.55, 10, BRASS)
		l.ovoid(Vector3(0, 4.7, 0.2), Vector3(1.9, 1.1, 0.9), TILE, TILE.darkened(0.2), 5, 10)
	l.base = Transform3D.IDENTITY
	b.add(l)
	for k in 4: # a round tower needs more than one box
		b.w.add_solid_xf(Transform3D(Basis(Vector3.UP, PI * 0.25 * k * 0.5), Vector3(0, 7.0, 0)), Vector3(14.9, 16.0, 14.9) if k == 0 else Vector3(15.2, 16.0, 13.4))
	for q in 6:
		var a := TAU * (q + 0.5) / 6.0
		_lamp(b, Vector3(sin(a), 0, cos(a)) * 11.0 + Vector3.UP * 5.0, 2.4, 12.0, 0.0)


# --- The Sunflowers -----------------------------------------------------------------------------------------

func _sunflowers(b: MapBuilder) -> void:
	_begin(EndinsLand.SUNFLOWERS)
	var w: World = b.w
	# The threshing floor, of flags, where the standard goes; its roller stands where it was left.
	var st := EndinsLand.STANDARDS[_r]
	var l := LowPoly.built()
	l.stuff = Grain.STONE
	_paving(b, l, _p(b, st.x, st.y), 0.0, 5.6, LIME_SHADE.lerp(DRY, 0.4), DRY.lightened(0.1), 24, 0.06)
	_paving(b, l, _p(b, st.x, st.y), 5.6, 6.3, DRY_DARK, DRY, 40, 0.09)
	w.add_child(_mesh_of(l))
	var roller := _small(b, st.x + 6.8, st.y - 3.4, 0.5)
	roller.prism(Vector3(-0.9, 0.5, 0), Vector3(0.9, 0.5, 0), 0.5, 0.42, 10, LIME_SHADE)
	b.solid(Vector3(0, 0.5, 0), Vector3(1.8, 1.0, 1.0))
	_path(b, [Vector2(-23, 0), Vector2(-10.4, 0)])
	_path(b, [Vector2(-0.5, -5.4), Vector2(8, -13), Vector2(13, -19)], 2.0)
	# The farm: a long house of two floors with an arcade, its barn, and a mill to press the oil.
	_take(12, 1, 7.5)
	var h := _stand(b, 14.5, 1.0, PI)
	_casa(b, h, 13.0, 6.4, 6.4, 1)
	for k in 5:
		var x := -5.2 + k * 2.6
		h.box(Vector3(x, 1.4, 5.6), Vector3(0.5, 2.9, 0.5), LIME)
		b.solid(Vector3(x, 1.4, 5.6), Vector3(0.5, 2.8, 0.5))
		if k < 4:
			for q in 5:
				var t0 := PI * q / 5.0
				var t1 := PI * (q + 1) / 5.0
				h.prism(Vector3(x + 1.3 + cos(t0) * 1.15, 2.7 + sin(t0) * 0.8, 5.6), Vector3(x + 1.3 + cos(t1) * 1.15, 2.7 + sin(t1) * 0.8, 5.6), 0.2, 0.2, 4, LIME.darkened(0.05 * (q % 2)))
	h.box(Vector3(0, 3.75, 4.6), Vector3(12.4, 0.2, 3.0), ROOF, Vector3(12, 0, 0))
	_done(b, h)
	_take(2, -17, 4.0)
	h = _stand(b, 2.0, -17.0, 0.8)
	_casa(b, h, 7.0, 5.2, 3.8, 1)
	_done(b, h)
	_watermill(b)
	_windmill(b, -9.5, 10.5)
	for at: Array in [[-13, -13, 1.5], [-17, -8, 1.2], [-7, -14, 1.3], [18, -9, 1.4]]:
		if _free(at[0], at[1], at[2] + 0.3):
			_rick(b, at[0], at[1], at[2])
			_take(at[0], at[1], at[2])
	for k in 5:
		_hive(b, -16.5 + k * 1.5, -18.2 + 0.2 * (k % 2), 0.4)
	_cart(b, 3.5, 5.2, 0.7, Color(0.85, 0.62, 0.2))
	for at: Array in [[-9, 6.5], [7.5, -9.5], [-15, -4.5]]:
		_post_lamp(b, at[0], at[1])
	var head := EndinsGrown.sunflower_look()
	_sow(b, EndinsGrown.distant("sunflower"), EndinsGrown.sunflower(true), EndinsGrown.sunflower(false), _rows(_r, 1, 9, 2.1, 2.3, 0.9, Vector2(0.72, 1.12)), head, [18.0, 22.0, 34.0][b.quality], [80.0, 112.0, 150.0][b.quality])
	for k in 16:
		var a := EndinsLand.bearing(_r) + _rng.randf_range(-0.44, 0.44)
		var t := _tread(1 + k % 8, a, 0.5)
		if t != Vector3.INF and k % 2 == 0:
			_tree(b, t, "almond", _rng.randf_range(4.2, 5.6))


## Whether a sun-stone stands this near (EndinsPlan's wards).
func _by_a_ward(at: Vector3, room: float) -> bool:
	var uv := EndinsLand.within(_r, at.x, at.z)
	return EndinsLand.WARDS[_r].any(func(q: Vector3) -> bool: return Vector2(q.x - uv.x, q.y - uv.y).length() < room)


## The middle of terrace `k` at a bearing (part: how far across it), or INF where that is not only terrace.
func _tread(k: int, a: float, part := 0.5, room := 1.2) -> Vector3:
	var r := lerpf(ring(k, a) + 0.6, ring(k, a, 1.0) - 0.6, part)
	var x := sin(a) * r
	var z := cos(a) * r
	if not _on_tread(x, z, room):
		return Vector3.INF
	return Vector3(x, EndinsLand.height(x, z, 0.0), z)


func _windmill(b: MapBuilder, u: float, v: float) -> void:
	_take(u, v, 3.4)
	var l := _stand(b, u, v, PI * 0.8)
	l.prism(Vector3(0, -0.6, 0), Vector3(0, 9.0, 0), 3.0, 2.3, 14, LIME)
	l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.6, 0), 3.12, 3.1, 14, TILE.lerp(LIME, 0.1))
	l.prism(Vector3(0, 9.0, 0), Vector3(0, 9.3, 0), 2.6, 2.6, 14, OAK)
	l.prism(Vector3(0, 9.3, 0), Vector3(0, 11.7, 0), 2.7, 0.1, 14, ROOF.darkened(0.3))
	l.box(Vector3(0, 1.2, 2.95), Vector3(1.2, 2.4, 0.44), OAK)
	for k in 3:
		_window(b, l, Vector3(sin(k * 1.9 + 0.9), 0, cos(k * 1.9 + 0.9)) * 2.55 + Vector3.UP * (4.2 + k * 1.3), k * 1.9 + 0.9, false)
	l.prism(Vector3(0, 9.2, 1.0), Vector3(0, 9.2, 2.75), 0.26, 0.24, 8, OAK_DARK)
	var sails := LowPoly.new()
	sails.prism(Vector3(0, 0, -0.35), Vector3(0, 0, 0.5), 0.36, 0.2, 10, OAK_DARK)
	for k in 8:
		var a := TAU * k / 8.0
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0)
		sails.prism(Vector3.ZERO, d * 5.6, 0.1, 0.05, 5, OAK)
		sails.prism(d * 5.3, Vector3(cos(a + TAU / 8.0), sin(a + TAU / 8.0), 0) * 5.3, 0.025, 0.025, 3, OAK_DARK) # the rope round their ends
		if k % 2 == 0: # set, each full of the wind; the others furled along their poles
			var c := d * 3.4 + s * 1.0 - Vector3(0, 0, 0.55)
			for q: Array in [[d * 0.9, d * 5.4], [d * 5.4, d * 4.9 + s * 2.1 - Vector3(0, 0, 0.2)], [d * 4.9 + s * 2.1 - Vector3(0, 0, 0.2), d * 1.5 + s * 0.8 - Vector3(0, 0, 0.1)], [d * 1.5 + s * 0.8 - Vector3(0, 0, 0.1), d * 0.9]]:
				sails.gable(q[0], q[1], c, CLOTHS[3].darkened(0.03 * (k % 4)))
		else:
			sails.prism(d * 1.2 + s * 0.12, d * 5.2 + s * 0.1, 0.16, 0.1, 5, CLOTHS[3].darkened(0.1))
	_moving(b, sails, b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 9.2, 3.1)), EndinsLife.TURN, Vector3.BACK, -0.55)
	b.solid(Vector3(0, 5.0, 0), Vector3(4.6, 10.0, 4.6))
	_lamp(b, b.xf * Vector3(1.0, 2.6, 3.4), 2.0, 8.0, 0.9)
	_done(b, l)


## The mill: water comes down the terraces from the aqueduct and along a flume on trestles, and falls on a wheel as tall as
## two men; what it has done with runs off across the farm and over the edge.
func _watermill(b: MapBuilder) -> void:
	const V := 12.6
	const U := 11.6
	const R := 2.95
	const AXLE := 3.2
	_take(U, V + 1.6, 5.4)
	var a := EndinsLand.bearing(_r) + atan2(V + 2.2, EndinsLand.OUT[_r] + 22.0)
	var brink := _cascade(b, a, 8, 1.2)
	var g := EndinsLand.level(_r)
	# The flume, a little down from the brink to over the wheel's shoulder.
	var lip := _p(b, U + 1.1, V, 0.0)
	lip.y = g + AXLE + R + 0.55
	var way := ((lip - brink) * Vector3(1, 0, 1)).normalized()
	brink.y -= 0.12
	brink += way * 0.1
	b.xf = Transform3D(Basis.IDENTITY, (brink + lip) * 0.5)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	var run := (lip - brink).normalized()
	var side := run.cross(Vector3.UP).normalized()
	var turn := Basis(side, side.cross(run) * -1.0, -run).orthonormalized()
	var long := brink.distance_to(lip)
	var mid := (brink + lip) * 0.5
	l.turned_box(mid - Vector3.UP * 0.2, Vector3(1.3, 0.1, long), OAK, turn)
	for s: float in [-1.0, 1.0]:
		l.turned_box(mid + side * s * 0.62 + Vector3.UP * 0.05, Vector3(0.1, 0.5, long), OAK_DARK.lightened(0.05), turn)
	for k in int(long / 1.1):
		l.turned_box(brink + run * (0.5 + k * 1.1) + Vector3.UP * 0.32, Vector3(1.5, 0.09, 0.12), OAK_DARK, turn)
	_run_water([brink + Vector3.UP * 0.1, brink.lerp(lip, 0.5) + Vector3.UP * 0.08, lip + Vector3.UP * 0.06], 1.12, 0.8, 0.0)
	for k in 3: # the trestles
		var top := brink.lerp(lip, [0.3, 0.6, 0.9][k])
		var down := Vector3(top.x, g, top.z)
		for s: float in [-1.0, 1.0]:
			l.prism(down + side * s * 1.35 - Vector3.UP * 0.2, top + side * s * 0.55 - Vector3.UP * 0.2, 0.13, 0.11, 6, OAK_DARK)
			b.w.add_solid_xf(Transform3D(turn, down + side * s * 1.2 + Vector3.UP * 1.0), Vector3(0.35, 2.0, 0.35))
		l.turned_box(top - Vector3.UP * 0.32, Vector3(1.7, 0.18, 0.2), OAK, turn)
		for s: float in [-1.0, 1.0]:
			l.prism(down.lerp(top, 0.15) + side * s * 1.2, down.lerp(top, 0.78) - side * s * 0.72, 0.06, 0.06, 4, OAK)
	# The wheel and the pit it stands in.
	b.xf = Transform3D(_f.basis, _p(b, U, V))
	l = b.mesh()
	l.stuff = Grain.BLOCKS
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.15, 0.3, -0.2), Vector3(0.45, 1.5, 8.0), LIME_SHADE.lerp(DRY, 0.3))
		b.solid(Vector3(s * 1.15, 0.4, -0.2), Vector3(0.5, 1.3, 8.0))
	l.box(Vector3(0, 0.3, 3.9), Vector3(2.6, 1.5, 0.45), LIME_SHADE.lerp(DRY, 0.3))
	b.solid(Vector3(0, 0.4, 0), Vector3(2.2, 1.3, 7.6))
	l.box(Vector3(-1.15, 2.0, 0), Vector3(0.6, 2.3, 1.1), LIME_SHADE)
	l.stuff = Grain.STONE
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.15, 1.09, -0.2), Vector3(0.62, 0.12, 8.1), LIME_SHADE.lightened(0.08))
	l.box(Vector3(0, 0.5, -4.05), Vector3(1.9, 0.22, 0.3), LIME_SHADE)
	l.stuff = Grain.PLAIN
	_done(b, l)
	var at := Transform3D(_f.basis, _p(b, U, V, AXLE))
	_moving(b, water_wheel(R, 1.35), at, EndinsLife.TURN, Vector3.RIGHT, -0.75)
	var pit := func(u: float, up: float) -> Vector3: return _p(b, U + u, V, up)
	_run_water([pit.call(3.6, 0.62), pit.call(1.5, 0.62), pit.call(-1.6, 0.62), pit.call(-4.1, 0.63)] as Array[Vector3], 1.85, 0.6, 0.5)
	_spill(lip + Vector3.UP * 0.04 + way * 0.1, _p(b, U - 1.5, V, AXLE + R * 0.82), 1.1, 0.25)
	_spill(_p(b, U - 2.75, V, AXLE + 0.9), _p(b, U - 3.1, V, 0.62), 1.15, 0.9, 0.75) # what the buckets spill as they come round
	_spill(_p(b, U - 1.7, V, 1.4), _p(b, U - 2.0, V, 0.62), 1.15, 1.0, 0.6)
	_splash(_p(b, U - 2.9, V, 0.65), 0.92, 9)
	_spill(_p(b, U - 4.12, V, 0.64), _p(b, U - 4.55, V, 0.1), 1.6, 0.4)
	_splash(_p(b, U - 4.7, V, 0.1), 0.75, 4)
	_runnel(b, [Vector2(U - 4.5, V), Vector2(3.0, V), Vector2(-2.0, 16.2), Vector2(-10.0, 17.6), Vector2(-16.6, 17.8)], 1.15, 0.5, false, 1.0)
	_over_the_edge(b, Vector2(-16.6, 17.8), Vector2(-1, 0.03), 1.05)
	for u in [6.0, 4.0, 1.0, -2.0, -5.0, -8.0, -11.0, -14.0]:
		_take(u, V if u > 2.0 else 17.0, 0.9)
	# The house beside it, its axle going in at the wall; in front, sacks and the stones it wore out.
	var h := _stand(b, U, V + 4.2, PI)
	_casa(b, h, 4.6, 5.6, 5.4, 1)
	h.stuff = Grain.STONE
	h.box(Vector3(2.32, 2.6, 0), Vector3(0.2, 1.6, 1.6), LIME_SHADE)
	h.stuff = Grain.PLAIN
	for k in 2:
		var x := -2.9 + k * 0.5
		h.prism(Vector3(x, 0.72, 3.2 + k * 0.4), Vector3(x + 0.26, 0.76, 3.2 + k * 0.4), 0.75, 0.75, 14, DRY.lightened(0.18))
	_done(b, h)
	for k in 6:
		_sack(b, U - 3.5 - 0.5 * (k % 3), V + 5.6 + 0.62 * (k / 3), 0.5 if k == 5 else 0.0)


## Where a channel comes to the brink of a level: a lip in the coping, and the water over it to whatever lies below.
func _over_the_edge(b: MapBuilder, from: Vector2, way: Vector2, wide: float) -> void:
	way = way.normalized()
	var at := from
	for k in 80: # on to where the level ends
		var p := _p(b, at.x, at.y)
		if EndinsLand.tier(p.x, p.z) != EndinsLand.YARD:
			break
		at += way * 0.1
	var brink := _f * Vector3(at.y, 0, at.x) + Vector3.UP * 0.2
	_outs.append(brink)
	var out := _f.basis * Vector3(way.y, 0, way.x)
	var side := out.cross(Vector3.UP).normalized()
	var near: Array[Vector3] = [_p(b, from.x, from.y, 0.075), brink - out * 0.5 - Vector3.UP * 0.02, brink + out * 0.3]
	_run_water(near, wide, 0.6)
	var turn := Basis(side, Vector3.UP, -out)
	b.xf = Transform3D(Basis.IDENTITY, brink)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	l.stuff = Grain.STONE
	l.turned_box(brink + out * 0.02 - Vector3.UP * 0.12, Vector3(wide + 0.5, 0.2, 0.7), LIME_SHADE, turn)
	for s: float in [-1.0, 1.0]:
		l.turned_box(brink + side * s * (wide * 0.5 + 0.22) - out * 0.1 + Vector3.UP * 0.3, Vector3(0.36, 1.0, 0.9), LIME_SHADE.lightened(0.08), turn)
	l.stuff = Grain.PLAIN
	var low := brink + out * 1.1
	low.y = EndinsLand.height(low.x, low.z, 0.0) + 0.1
	_spill(brink + out * 0.3, low, wide * 0.92)
	_splash(low, 1.0, 6)
	# A trough of rough stones to take it.
	for k in 9:
		var t := TAU * k / 9.0
		var p := low + Vector3(cos(t), 0, sin(t)) * _rng.randf_range(1.05, 1.25)
		if absf(EndinsLand.height(p.x, p.z, 0.0) + 0.1 - low.y) > 0.3:
			continue
		l.stuff = Grain.STONE
		l.ovoid(p, Vector3(0.36, 0.3, 0.36) * _rng.randf_range(0.8, 1.2), LIME_SHADE.lerp(DRY, _rng.randf()), DRY_DARK, 4, 6)
		l.stuff = Grain.PLAIN
	b.xf = Transform3D.IDENTITY


func _rick(b: MapBuilder, u: float, v: float, s: float) -> void:
	var l := _small(b, u, v)
	var straw := Color(0.78, 0.6, 0.26)
	l.prism(Vector3(0, -0.1, 0), Vector3(0, 1.7, 0) * s, 1.1 * s, 1.35 * s, 10, straw.darkened(0.12))
	l.prism(Vector3(0, 1.7, 0) * s, Vector3(0, 2.9, 0) * s, 1.45 * s, 0.5 * s, 10, straw)
	l.prism(Vector3(0, 2.9, 0) * s, Vector3(0, 3.6, 0) * s, 0.5 * s, 0.05, 8, straw.lightened(0.08))
	b.solid(Vector3(0, 1.4 * s, 0), Vector3(2.1 * s, 2.8 * s, 2.1 * s))
	b.xf = Transform3D.IDENTITY


func _hive(b: MapBuilder, u: float, v: float, turn: float) -> void:
	if not _free(u, v, 0.5):
		return
	var l := _small(b, u, v, turn)
	l.box(Vector3(0, 0.2, 0), Vector3(0.9, 0.36, 0.9), LIME_SHADE)
	for k in 4:
		l.prism(Vector3(0, 0.36 + k * 0.2, 0), Vector3(0, 0.56 + k * 0.2, 0), 0.4 - k * 0.07, 0.38 - k * 0.09, 9, Color(0.8, 0.62, 0.3).darkened(0.08 * (k % 2)))
	l.box(Vector3(0, 0.46, 0.36), Vector3(0.18, 0.08, 0.14), OAK_DARK)
	b.solid(Vector3(0, 0.5, 0), Vector3(0.9, 1.0, 0.9))
	b.xf = Transform3D.IDENTITY


# --- The White Town -----------------------------------------------------------------------------------------

## Houses round a little square, narrow streets between, and flat roofs one can climb to and cross.
const TOWN := [ # u, v, turn, wide, deep, tall, kind
	[-13.5, -11.0, 0.6, 6.0, 5.6, 3.6, 0], [-14.5, 9.6, 2.4, 6.2, 5.6, 3.6, 0], [-5.5, 17.5, 2.9, 6.4, 5.4, 6.2, 1], [3.4, -15.5, 0.25, 6.6, 5.4, 6.2, 1],
	[11.5, -13.0, -0.35, 5.6, 5.6, 3.6, 0], [4.5, 19.0, -2.9, 5.6, 5.4, 3.6, 2], [14.8, 4.6, -1.7, 5.4, 5.4, 3.6, 0]]

func _town(b: MapBuilder) -> void:
	_begin(EndinsLand.TOWN)
	var w: World = b.w
	var l := LowPoly.built()
	var st := EndinsLand.STANDARDS[_r]
	_paving(b, l, _p(b, st.x, st.y), 0.0, 3.0, TILE, TILE_PALE, 16, 0.06)
	_paving(b, l, _p(b, st.x, st.y), 3.0, 7.4, LIME_SHADE, LIME.darkened(0.12), 32, 0.05)
	_paving(b, l, _p(b, st.x, st.y), 7.4, 8.3, TILE_PALE, LIME_SHADE, 44, 0.045)
	w.add_child(_mesh_of(l))
	_path(b, [Vector2(-23, 0), Vector2(-10.4, 1.4)], 3.4)
	_path(b, [Vector2(-9.0, 7.0), Vector2(-14, 13.6)], 2.0)
	_path(b, [Vector2(-8.0, -5.4), Vector2(-14, -14.6)], 2.0)
	_path(b, [Vector2(3.6, 9.4), Vector2(8, 14.6), Vector2(11.4, 20)], 2.6)
	_path(b, [Vector2(5.4, -4.6), Vector2(8.6, -8.6)], 2.4)
	for t: Array in TOWN:
		if not _free(t[0], t[1], 3.0):
			continue
		_take(t[0], t[1], 3.4)
		var h := _stand(b, t[0], t[1], float(t[2]) + PI)
		_casa(b, h, t[3], t[4], t[5], t[6])
		if int(t[6]) == 0: # a stair of its own up to the roof, along its side
			var at := b.xf
			b.xf = at * Transform3D(Basis.IDENTITY, Vector3(float(t[3]) * 0.5 + 0.62, 0, float(t[4]) * 0.5 + 0.6))
			b.stairs(float(t[4]) + 0.4, float(t[5]), 1.2, LIME_SHADE, Grain.PLAIN)
			b.xf = at
		_done(b, h)
	_belfry(b, 16.5, -6.0)
	# A fountain where the streets meet, stalls under their awnings, lines of washing from roof to roof.
	_fountain(b, 6.6, -5.4, 1.7)
	_stall(b, -9.5, -3.2, 1.2, CLOTHS[0])
	_stall(b, -8.8, 7.6, 2.2, CLOTHS[1])
	_stall(b, 5.2, 10.8, -2.4, CLOTHS[2])
	for at: Array in [[-10.0, -7.6], [8.5, 1.2], [-4.5, 10.6]]:
		_post_lamp(b, at[0], at[1])
	_washing(b, Vector3(-11.0, 4.6, -8.4), Vector3(-12.0, 4.6, 7.2))
	_washing(b, Vector3(1.4, 5.6, -12.8), Vector3(9.4, 4.2, -11.2))
	for s: Array in [[Vector3(-11.6, 4.2, -9.0), Vector3(0.4, 5.6, -14.2)], [Vector3(-12.4, 4.2, 8.2), Vector3(-7.6, 5.8, 15.4)], [Vector3(3.4, 4.2, 16.4), Vector3(12.4, 4.2, 6.6)], [Vector3(-3.4, 5.8, 14.8), Vector3(2.4, 4.2, 16.8)]]:
		_bunting(b, s[0], s[1])
	# The fountain runs over into a gutter that goes down the street, past the square, and out under the edge.
	_runnel(b, [Vector2(4.9, -6.0), Vector2(1.0, -8.8), Vector2(-7.0, -8.2), Vector2(-10.6, -6.0), Vector2(-20.4, -5.2)], 0.6, 0.45, true, 0.6)
	_over_the_edge(b, Vector2(-20.4, -5.2), Vector2(-1, 0), 0.6)
	for k in 6:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(8.0, 20.0)
		if _free(cos(a) * d, sin(a) * d, 0.7):
			var j := _small(b, cos(a) * d, sin(a) * d, a)
			for q in 2 + k % 2:
				_jar(j, Vector3(q * 0.7, 0, 0.2 * (q % 2)), 0.8 - 0.15 * q)
			b.solid(Vector3(0.5, 0.5, 0.1), Vector3(1.8, 1.0, 0.9))
			b.xf = Transform3D.IDENTITY
	# And up the terraces round it, more of the town, house over house.
	var mid := EndinsLand.bearing(_r)
	for k in range(1, 9):
		for q in 9:
			var a := mid + lerpf(-0.44, 0.44, (q + 0.5 * (k % 2)) / 8.5) + _rng.randf_range(-0.02, 0.02)
			# Each with its back in the wall behind it, its roof a yard for the house above, and room to walk past its door.
			var deep := minf(5.0, (ring(k, a, 1.0) - ring(k, a)) - 3.6)
			var at := _tread(k, a, 0.5, 2.2)
			var r := ring(k, a, 1.0) + 0.4 - deep * 0.5
			var spot := Vector3(sin(a) * r, at.y, cos(a) * r)
			if at == Vector3.INF or deep < 2.6 or _by_a_ward(spot, 6.0):
				continue
			if _rng.randf() < 0.22:
				_tree(b, at, ["fig", "pomegranate", "cypress"][(k + q) % 3], _rng.randf_range(3.6, 5.0) if (k + q) % 3 != 2 else 9.0)
				continue
			b.xf = Transform3D(Basis(Vector3.UP, a + PI + _rng.randf_range(-0.04, 0.04)), spot)
			var h := b.mesh()
			_casa(b, h, _rng.randf_range(4.4, 5.6), deep, 3.4 if (k * 3 + q) % 4 else 6.0, [0, 1, 1, 2, 1][(k * 2 + q) % 5], (k + q) % 2 == 0)
			_done(b, h)


## The town's bell tower, blue-domed like its church, seen from every region.
func _belfry(b: MapBuilder, u: float, v: float) -> void:
	_take(u, v, 4.6)
	var l := _stand(b, u, v, PI + 0.25)
	_casa(b, l, 7.4, 7.4, 6.6, 2, false)
	var x := -4.9
	for k in 3:
		var y := k * 5.0
		var s := 3.0 - k * 0.25
		l.box(Vector3(x, y + 2.3, -1.6), Vector3(s, 5.4, s), LIME.darkened(0.03 * k))
		l.box(Vector3(x, y + 4.95, -1.6), Vector3(s + 0.4, 0.34, s + 0.4), TILE)
	b.solid(Vector3(x, 7.0, -1.6), Vector3(3.0, 14.0, 3.0))
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			l.box(Vector3(x + s * 0.95, 16.7, -1.6 + t * 0.95), Vector3(0.45, 3.4, 0.45), LIME)
	l.box(Vector3(x, 18.5, -1.6), Vector3(3.0, 0.4, 3.0), LIME_SHADE)
	l.ovoid(Vector3(x, 18.7, -1.6), Vector3(1.4, 1.9, 1.4), TILE, TILE.darkened(0.2), 6, 10)
	l.prism(Vector3(x, 20.4, -1.6), Vector3(x, 21.8, -1.6), 0.12, 0.02, 5, BRASS)
	var bell := LowPoly.new()
	bell.prism(Vector3(0, -1.45, 0), Vector3(0, -1.3, 0), 0.82, 0.76, 12, BRASS.lightened(0.05))
	bell.prism(Vector3(0, -1.32, 0), Vector3(0, -0.45, 0), 0.72, 0.42, 12, BRASS.darkened(0.2))
	bell.prism(Vector3(0, -0.45, 0), Vector3(0, -0.12, 0), 0.42, 0.18, 12, BRASS.darkened(0.1))
	bell.box(Vector3(0, 0, 0), Vector3(1.7, 0.24, 0.24), OAK_DARK)
	bell.prism(Vector3(0, -0.6, 0), Vector3(0, -1.62, 0), 0.05, 0.13, 6, IRON)
	_moving(b, bell, b.xf * Transform3D(Basis.IDENTITY, Vector3(x, 17.6, -1.6)), EndinsLife.BELL, Vector3.RIGHT, 2.5)
	# The hours, on its face: a sun that is half shut.
	l.prism(Vector3(x, 12.6, -0.36), Vector3(x, 12.6, -0.16), 1.0, 1.0, 16, TILE_PALE)
	for k in 12:
		var t := TAU * k / 12.0
		l.prism(Vector3(x + cos(t) * 0.82, 12.6 + sin(t) * 0.82, -0.14), Vector3(x + cos(t) * 0.94, 12.6 + sin(t) * 0.94, -0.14), 0.06, 0.06, 4, BRASS)
	l.prism(Vector3(x, 12.6, -0.14), Vector3(x + 0.35, 13.2, -0.12), 0.06, 0.03, 4, IRON)
	_lamp(b, b.xf * Vector3(0, 3.4, 4.6), 2.6, 11.0, 1.2)
	_done(b, l)


func _fountain(b: MapBuilder, u: float, v: float, r: float) -> void:
	_take(u, v, r + 0.6)
	var l := _small(b, u, v)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.62, 0), r, r, 8, TILE.lerp(LIME, 0.1))
	l.prism(Vector3(0, 0.6, 0), Vector3(0, 0.74, 0), r + 0.16, r + 0.16, 8, LIME)
	l.prism(Vector3(0, 0.6, 0), Vector3(0, 1.9, 0), 0.26, 0.18, 8, LIME)
	l.prism(Vector3(0, 1.85, 0), Vector3(0, 2.05, 0), 0.4, 0.85, 8, LIME)
	l.prism(Vector3(0, 2.05, 0), Vector3(0, 2.7, 0), 0.12, 0.02, 6, BRASS)
	b.solid(Vector3(0, 0.5, 0), Vector3(r * 1.75, 1.0, r * 1.75))
	var c := b.xf.origin
	_basin(c + Vector3.UP * 0.66, r - 0.1, 0.5, 0.16)
	_basin(c + Vector3.UP * 2.07, 0.8, 0.8, 0.2, 9)
	for k in 6: # over the rim of the cup, in as many threads
		var d := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
		_spill(c + d * 0.82 + Vector3.UP * 2.05, c + d * 1.12 + Vector3.UP * 0.68, 0.34, 0.35)
	for k in 4: # and up out of the brass, and down again
		var d := Vector3(cos(TAU * k / 4.0 + 0.4), 0, sin(TAU * k / 4.0 + 0.4))
		_spill(c + d * 0.05 + Vector3.UP * 2.95, c + d * 0.5 + Vector3.UP * 2.08, 0.14, 0.7)
	for k in 5:
		_sprays.append([c + Vector3(_rng.randf_range(-0.9, 0.9), 0.7, _rng.randf_range(-0.9, 0.9)), 0.4, 0.6, _rng.randf_range(0.7, 1.0)])
	b.xf = Transform3D.IDENTITY


# --- The Rice Mirrors ---------------------------------------------------------------------------------------

func _rice(b: MapBuilder) -> void:
	_begin(EndinsLand.RICE)
	var w: World = b.w
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shoots: Array[Transform3D] = []
	_path(b, [Vector2(-23, 0), Vector2(-7.4, 0)])
	_path(b, [Vector2(-0.6, 5.6), Vector2(1.6, 13), Vector2(10.6, 20)], 2.0)
	# The water for all of it comes over the wall behind, four terraces high, and goes from field to field by its own weight.
	var a_fall := EndinsLand.bearing(_r) + atan2(-14.4, EndinsLand.OUT[_r] + 24.0)
	var brink := _cascade(b, a_fall, 9, 1.8)
	var foot := EndinsLand.within(_r, brink.x, brink.z) - Vector2(1.1, -0.2)
	_spill(brink, _p(b, foot.x, foot.y, 0.1), 1.75)
	_splash(_p(b, foot.x, foot.y, 0.12), 1.7, 14)
	_gaps.assign([_p(b, 18.4, -10.4), _p(b, 9.8, -8.4), _p(b, -8.9, -9.4), _p(b, -17.2, -12.4)])
	_runnel(b, [foot, Vector2(18.2, -10.2)], 1.3, 0.6, false, 1.0)
	_runnel(b, [Vector2(10.4, -8.2), Vector2(4.6, -10.6), Vector2(-4.6, -8.4), Vector2(-9.4, -9.6)], 1.0, 0.4)
	_runnel(b, [Vector2(-16.6, -12.4), Vector2(-21.0, -13.2)], 1.0, 0.45)
	_over_the_edge(b, Vector2(-21.0, -13.2), Vector2(-1, -0.1), 1.0)
	for q: Vector2 in [Vector2(foot.x - 1.0, foot.y), Vector2(20.0, -11.6), Vector2(7.5, -9.4), Vector2(4.6, -10.6), Vector2(1.0, -9.7), Vector2(-3.0, -8.8), Vector2(-6.5, -8.8)]:
		_take(q.x, q.y, 0.8)
	_little_noria(b, Vector2(0.6, -9.65), Vector2(-9.2, 2.2).normalized())
	# Four fields on the level, a bank between each, and strips of them up every terrace.
	for f: Array in [[-13.0, -11.0, 4.6], [-14.0, 9.5, 5.2], [6.5, 11.5, 4.4], [14.5, -7.0, 5.0], [8.4, -15.8, 3.1], [-6.6, 15.6, 2.9]]:
		_paddy(b, water, shoots, f[0], f[1], f[2])
	var mid := EndinsLand.bearing(_r)
	for k in range(1, 9):
		if k == EndinsLand.STORIES[_r]:
			continue
		var n := 40
		for q in n:
			var a0 := mid + lerpf(-0.47, 0.47, float(q) / n)
			var a1 := mid + lerpf(-0.47, 0.47, float(q + 1) / n)
			var good := true
			var p: Array[Vector3] = []
			for c: Vector2 in [Vector2(a0, 0.0), Vector2(a1, 0.0), Vector2(a1, 1.0), Vector2(a0, 1.0)]:
				var r := lerpf(ring(k, c.x) + 1.7, ring(k, c.x, 1.0) - 1.5, c.y)
				var at := Vector3(sin(c.x) * r, 0, cos(c.x) * r)
				good = good and _on_tread(at.x, at.z, 0.9)
				at.y = k * EndinsLand.STEP + 0.1
				p.append(at)
			if not good or (q + k * 3) % 9 == 0:
				continue
			_water(water, p)
			_bank(b, p[0], p[1])
			_bank(b, p[3], p[2])
			if (q + k * 3) % 9 == 1:
				_bank(b, p[0], p[3])
			if (q + k * 3) % 9 == 8:
				_bank(b, p[1], p[2])
			for s in 5:
				var at := p[0].lerp(p[1], _rng.randf()).lerp(p[3].lerp(p[2], _rng.randf()), _rng.randf_range(0.1, 0.9))
				shoots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.5)), at - Vector3.UP * 0.12))
	var mi := MeshInstance3D.new()
	mi.name = "Paddies"
	mi.mesh = water.commit()
	var look := ShaderMaterial.new()
	look.shader = load("res://assets/shaders/paddy.gdshader")
	mi.material_override = look
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mi)
	_sow(b, EndinsGrown.distant("rice"), EndinsGrown.rice(), null, shoots, EndinsGrown.sway_look(), 0.0, [55.0, 75.0, 95.0][b.quality])
	# Houses of reed and white plaster, steep as hands in prayer.
	for h: Array in [[13.5, 3.8, -1.75], [0.5, 19.0, 3.0], [-3.0, -13.5, 0.2]]:
		_take(h[0], h[1], 3.6)
		_barraca(b, h[0], h[1], float(h[2]) + PI)
	# The three mirrors that throw the sun where they are turned to, and the boats of the fields.
	for h: Array in [[-6.5, 7.5, 0.5], [2.6, -7.0, -0.8], [4.5, 5.0, 2.1]]:
		_heliostat(b, h[0], h[1], h[2])
	_boat(b, -13.0, -11.0, 0.5, true)
	_boat(b, 14.5, -7.0, 2.0, false)
	for at: Array in [[-8.0, -6.6], [8.6, 0.8], [-9.5, 3.2]]:
		_post_lamp(b, at[0], at[1])
	for k in 60:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(12.0, 23.0)
		if _free(cos(a) * d, sin(a) * d, 0.2):
			_herb(b, _p(b, cos(a) * d, sin(a) * d), "green_grass" if k % 3 else "golden_grass")


## A round-cornered field of water behind its bank, on the level. One wades it; a gap in the bank lets one in.
func _paddy(b: MapBuilder, water: SurfaceTool, shoots: Array[Transform3D], u: float, v: float, r: float) -> void:
	const N := 14
	_take(u, v, r + 0.3)
	var at := _p(b, u, v, 0.1)
	var rim: Array[Vector3] = []
	for k in N:
		var a := TAU * k / N
		rim.append(at + Vector3(cos(a), 0, sin(a)) * (r + 0.5 * sin(a * 3.0 + u)))
	for k in N:
		var j := (k + 1) % N
		_tri(water, at, rim[k], rim[j])
		if k % 5 != 2:
			_bank(b, rim[k], rim[j])
	for k in int(r * r * 2.6):
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * (r - 0.4)
		shoots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.5)), at + Vector3(cos(a) * d, -0.12, sin(a) * d)))


static func _tri(st: SurfaceTool, a: Vector3, c: Vector3, d: Vector3) -> void:
	var up := (c - a).cross(d - a).y < 0.0
	st.set_normal(Vector3.UP)
	for p: Vector3 in ([a, c, d] if up else [a, d, c]):
		st.set_normal(Vector3.UP)
		st.add_vertex(p)


static func _water(st: SurfaceTool, p: Array[Vector3]) -> void:
	_tri(st, p[0], p[1], p[2])
	_tri(st, p[0], p[2], p[3])


## A wheel the runnel turns by itself, and its cups that fill a trough on a post: for whoever was thirsty.
func _little_noria(b: MapBuilder, at: Vector2, way: Vector2) -> void:
	var run := _f.basis * Vector3(way.y, 0, way.x)
	var side := run.cross(Vector3.UP)
	b.xf = Transform3D(Basis(side, Vector3.UP, -run), _p(b, at.x, at.y))
	var l := _fine(b)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.95, 0.85, 0), Vector3(0.22, 2.1, 0.3), OAK_DARK)
		l.prism(Vector3(s * 0.95, 0.1, 0.9), Vector3(s * 0.95, 1.5, 0.05), 0.07, 0.07, 4, OAK)
		b.solid(Vector3(s * 0.95, 0.9, 0), Vector3(0.3, 1.8, 0.5))
	_moving(b, water_wheel(1.5, 0.8, 8), b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.55, 0)), EndinsLife.TURN, Vector3.RIGHT, 0.9)
	b.xf = Transform3D.IDENTITY


func _bank(b: MapBuilder, a: Vector3, c: Vector3) -> void:
	if _gaps.any(func(g: Vector3) -> bool: return g.distance_to((a + c) * 0.5) < 1.5):
		return
	b.xf = Transform3D(Basis.IDENTITY, (a + c) * 0.5)
	var l := b.cell()
	l.base = Transform3D.IDENTITY
	var way := (c - a).normalized()
	var turn := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	l.turned_box((a + c) * 0.5 - Vector3.UP * 0.02, Vector3(a.distance_to(c) + 0.35, 0.36, 0.55), Color(0.3, 0.24, 0.13), turn)
	l.turned_box((a + c) * 0.5 + Vector3.UP * 0.17, Vector3(a.distance_to(c) + 0.3, 0.06, 0.5), Color(0.3, 0.42, 0.14), turn)
	b.xf = Transform3D.IDENTITY


func _barraca(b: MapBuilder, u: float, v: float, turn: float) -> void:
	var l := _stand(b, u, v, turn)
	var wide := 4.8
	var deep := 7.0
	l.box(Vector3(0, 0.8, 0), Vector3(wide, 2.8, deep), LIME)
	b.solid(Vector3(0, 1.4, 0), Vector3(wide, 2.8, deep))
	var straw := Color(0.52, 0.41, 0.2)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.42, 3.9, 0), Vector3(0.34, 4.9, deep + 0.9), straw.darkened(0.05 if s > 0 else 0.0), Vector3(0, 0, s * 31.0))
		l.gable(Vector3(-wide * 0.5, 2.1, s * deep * 0.5), Vector3(wide * 0.5, 2.1, s * deep * 0.5), Vector3(0, 6.0, s * deep * 0.5), LIME)
		l.prism(Vector3(0, 5.9, s * (deep * 0.5 + 0.3)), Vector3(0, 7.2, s * (deep * 0.5 + 0.3)), 0.06, 0.05, 4, OAK)
		l.prism(Vector3(-0.35, 6.8, s * (deep * 0.5 + 0.3)), Vector3(0.35, 6.8, s * (deep * 0.5 + 0.3)), 0.05, 0.05, 4, OAK)
		for k in 5:
			l.prism(Vector3(s * 0.3, 5.75, -deep * 0.5 + 0.3 + k * 1.6), Vector3(s * 2.6, 1.95, -deep * 0.5 + 0.3 + k * 1.6), 0.07, 0.07, 4, straw.darkened(0.2))
	l.box(Vector3(0.9, 1.1, deep * 0.5 + 0.02), Vector3(1.1, 2.2, 0.14), TILE)
	_window(b, l, Vector3(-1.1, 1.5, deep * 0.5), 0.0, true)
	_lamp(b, b.xf * Vector3(0, 2.4, deep * 0.5 + 0.7), 2.0, 8.0, 0.9)
	_done(b, l)


## A great dish of polished brass on a turning frame.
func _heliostat(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 1.8)
	var l := _stand(b, u, v, turn)
	l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.6, 0), 1.3, 1.1, 10, LIME_SHADE)
	l.prism(Vector3(0, 0.6, 0), Vector3(0, 0.78, 0), 1.2, 1.2, 12, BRASS)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.4, 0.7, 0), Vector3(s * 1.65, 2.9, 0), 0.13, 0.1, 6, BRASS.darkened(0.15))
		l.prism(Vector3(s * 1.65, 2.9, 0), Vector3(s * 1.3, 2.9, 0), 0.16, 0.16, 6, IRON)
	var dish := LowPoly.new() # it follows the day (EndinsLife.MIRROR), its face to +Z
	for k in 16:
		var t0 := TAU * k / 16.0
		var t1 := TAU * (k + 1) / 16.0
		var last := [Vector3.ZERO, Vector3.ZERO]
		for ring_ in 2:
			var r := [0.72, 1.36][ring_] as float
			var p := [Vector3(cos(t0) * r, sin(t0) * r, r * r * 0.19), Vector3(cos(t1) * r, sin(t1) * r, r * r * 0.19)]
			var tone := Color(1.0, 0.87, 0.6).lightened(0.12 * ((k + ring_) % 2))
			dish.gable(last[0], p[0], p[1], tone)
			if ring_:
				dish.gable(last[0], p[1], last[1], tone)
				dish.prism(p[0], p[1], 0.08, 0.08, 5, BRASS.darkened(0.2))
			last = p
	dish.prism(Vector3(0, 0, -0.3), Vector3(0, 0, 0.02), 0.2, 0.34, 8, BRASS.darkened(0.25))
	dish.prism(Vector3(-1.5, 0, -0.1), Vector3(1.5, 0, -0.1), 0.07, 0.07, 6, IRON)
	_moving(b, dish, b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 2.9, 0)), EndinsLife.MIRROR)
	b.solid(Vector3(0, 1.6, 0), Vector3(2.0, 3.2, 2.0))
	_done(b, l)


func _boat(b: MapBuilder, u: float, v: float, turn: float, sail: bool) -> void:
	b.xf = Transform3D(_f.basis * Basis(Vector3.UP, turn), _p(b, u, v, 0.1))
	var l := LowPoly.new()
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var z0 := -2.6 + k * 0.87
			var w0 := 0.75 * sqrt(maxf(0.05, 1.0 - pow(z0 / 2.75, 2.0)))
			var w1 := 0.75 * sqrt(maxf(0.02, 1.0 - pow((z0 + 0.87) / 2.75, 2.0)))
			l.prism(Vector3(s * w0, 0.3 + 0.1 * absf(z0) / 2.6, z0), Vector3(s * w1, 0.3 + 0.1 * absf(z0 + 0.87) / 2.6, z0 + 0.87), 0.09, 0.09, 5, OAK)
			l.box(Vector3(s * w0 * 0.5, 0.06, z0 + 0.4), Vector3(w0, 0.08, 0.9), OAK_DARK)
	l.box(Vector3(0, 0.32, 0.6), Vector3(1.3, 0.07, 0.3), OAK)
	if sail:
		l.prism(Vector3(0, 0.1, -0.5), Vector3(0, 4.2, -0.5), 0.07, 0.04, 6, OAK)
		l.prism(Vector3(0, 1.4, -2.4), Vector3(0, 5.4, 1.6), 0.05, 0.03, 5, OAK_DARK)
		l.gable(Vector3(0, 1.5, -2.3), Vector3(0, 5.3, 1.5), Vector3(0.35, 1.0, 1.9), CLOTHS[3])
	b.solid(Vector3(0, 0.4, 0), Vector3(1.4, 0.8, 5.0))
	_moving(b, l, b.xf, EndinsLife.BOB, Vector3.BACK, 0.035, u)
	b.xf = Transform3D.IDENTITY


# --- The Olive Stairs ---------------------------------------------------------------------------------------

func _olives(b: MapBuilder) -> void:
	_begin(EndinsLand.OLIVES)
	var l := LowPoly.built()
	var st := EndinsLand.STANDARDS[_r]
	l.stuff = Grain.STONE
	_paving(b, l, _p(b, st.x, st.y), 0.0, 6.4, DRY.lightened(0.08), DRY_DARK.lightened(0.06), 28, 0.05)
	b.w.add_child(_mesh_of(l))
	_path(b, [Vector2(-23, 0), Vector2(-10.4, 1.4)])
	_path(b, [Vector2(-0.5, -3.4), Vector2(7, -14), Vector2(13, -19)], 2.0)
	# The oil mill: the house, its press under a roof on pillars, and the round trough with the stones that ground.
	_take(14, 0, 6.6)
	var h := _stand(b, 15.0, 1.0, PI)
	_casa(b, h, 10.0, 6.0, 4.2, 1)
	_done(b, h)
	_mill_stones(b, 5.0, 11.0)
	_press(b, 5.5, -8.5, -0.5)
	_stone_hut(b, -12.5, -11.0, 0.7)
	_stone_hut(b, -14.0, 11.0, 2.4)
	_cart(b, -7.5, 9.5, 0.4, Color(0.28, 0.32, 0.12))
	for at: Array in [[-9.0, -5.0], [9.5, 7.5], [-6.0, 13.0]]:
		_post_lamp(b, at[0], at[1])
	for k in 9:
		var a := TAU * k / 9.0 + 0.3
		var d := 9.5 + 9.0 * _rng.randf()
		if _free(cos(a) * d, sin(a) * d, 0.8):
			var j := _small(b, cos(a) * d, sin(a) * d, a)
			for q in 1 + k % 3:
				_jar(j, Vector3(q * 0.9, 0, 0.25 * (q % 2)), 1.1 - 0.2 * q)
			b.solid(Vector3(0.45, 0.6, 0.1), Vector3(1.9, 1.2, 1.1))
			_take(cos(a) * d, sin(a) * d, 1.0)
			b.xf = Transform3D.IDENTITY
	for at: Array in [[18.0, -10.0], [-3.0, -17.5], [-18.5, 2.5], [2.0, 18.0]]:
		if _free(at[0], at[1], 1.3):
			_tree(b, _p(b, at[0], at[1]), "olive", 5.6)
			_take(at[0], at[1], 1.5)
	var mid := EndinsLand.bearing(_r)
	for k in range(1, 10):
		for q in 12:
			var at := _tread(k, mid + lerpf(-0.46, 0.46, (q + 0.5 * (k % 2)) / 11.5) + _rng.randf_range(-0.012, 0.012), _rng.randf_range(0.42, 0.62), 1.3)
			if at != Vector3.INF:
				_tree(b, at, "olive", _rng.randf_range(4.0, 6.0))
	for t in _rows(_r, 1, 9, 5.0, 3.0, 0.5, Vector2.ONE):
		if _rng.randf() < 0.5:
			_herb(b, t.origin, ["golden_grass", "golden_grass", "thyme", "poppy"][_rng.randi() % 4])


func _mill_stones(b: MapBuilder, u: float, v: float) -> void:
	_take(u, v, 3.0)
	var l := _stand(b, u, v, 0.4)
	l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.75, 0), 2.3, 2.2, 14, LIME_SHADE)
	l.prism(Vector3(0, 0.73, 0), Vector3(0, 0.8, 0), 1.9, 1.9, 14, Color(0.3, 0.3, 0.12))
	var stones := LowPoly.new() # they go round by themselves, and have since the men left
	stones.prism(Vector3(0, -0.8, 0), Vector3(0, 1.3, 0), 0.16, 0.12, 7, OAK_DARK)
	for k in 3:
		var f := Basis(Vector3.UP, TAU * k / 3.0)
		stones.prism(f * Vector3(0.75, 0.05, 0), f * Vector3(1.75, -0.1, 0), 0.35, 0.68, 12, DRY.lightened(0.15))
		stones.prism(f * Vector3(0.1, 0.1, 0), f * Vector3(1.95, -0.1, 0), 0.07, 0.07, 5, OAK)
	stones.prism(Vector3(0, 1.2, 0), Vector3(0, 1.34, 0), 0.62, 0.62, 14, OAK)
	for k in 14:
		var d := Vector3(cos(TAU * k / 14.0), 0, sin(TAU * k / 14.0))
		stones.prism(d * 0.56 + Vector3.UP * 1.3, d * 0.56 + Vector3.UP * 1.52, 0.045, 0.045, 4, OAK_DARK)
	_moving(b, stones, b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0)), EndinsLife.TURN, Vector3.UP, 0.42)
	# What turns them: a cage of pegs on a shaft from the wall, and a frame that holds it.
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 2.75, 1.9, 0), Vector3(0.24, 4.4, 0.24), OAK_DARK)
	l.box(Vector3(0, 4.1, 0), Vector3(5.8, 0.26, 0.26), OAK)
	l.prism(Vector3(0, 2.6, 0), Vector3(0, 4.05, 0), 0.09, 0.09, 6, IRON)
	b.solid(Vector3(0, 0.9, 0), Vector3(3.9, 1.8, 3.9))
	_done(b, l)


func _press(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 3.4)
	var l := _stand(b, u, v, turn)
	for x: float in [-2.2, 2.2]:
		for z: float in [-1.7, 1.7]:
			l.box(Vector3(x, 1.5, z), Vector3(0.45, 3.2, 0.45), LIME)
			b.solid(Vector3(x, 1.5, z), Vector3(0.45, 3.0, 0.45))
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(0, 3.55, s * 1.15), Vector3(5.4, 0.18, 2.6), ROOF, Vector3(s * 20.0, 0, 0))
	l.box(Vector3(0, 0.3, 0), Vector3(1.7, 0.7, 1.7), LIME_SHADE)
	for k in 5: # the mats the paste was pressed between
		l.prism(Vector3(0, 0.65 + k * 0.17, 0), Vector3(0, 0.79 + k * 0.17, 0), 0.6, 0.6, 12, [OAK_DARK, Color(0.45, 0.38, 0.2)][k % 2])
	l.prism(Vector3(0, 1.5, 0), Vector3(0, 3.2, 0), 0.12, 0.12, 7, IRON)
	l.box(Vector3(0, 1.62, 0), Vector3(1.6, 0.24, 0.5), OAK)
	b.solid(Vector3(0, 0.8, 0), Vector3(1.7, 1.6, 1.7))
	_done(b, l)


## A shepherd's hut of dry stone, laid in rings that close overhead.
func _stone_hut(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 2.8)
	var l := _stand(b, u, v, turn + PI)
	for k in 8:
		var y := k * 0.46
		var r := 2.3 * sqrt(1.0 - pow(maxf(0.0, k - 1.5) / 7.0, 2.0) * 1.05)
		l.prism(Vector3(0, y - 0.2 * float(k == 0), 0), Vector3(0, y + 0.48, 0), r, r * 0.95, 12, DRY.lerp(DRY_DARK, 0.25 + 0.4 * (k % 2)))
	l.prism(Vector3(0, 3.6, 0), Vector3(0, 4.1, 0), 0.5, 0.1, 7, DRY.lightened(0.1))
	l.box(Vector3(0, 0.95, 2.05), Vector3(1.0, 1.9, 0.6), Color(0.07, 0.06, 0.06))
	l.box(Vector3(0, 2.0, 2.05), Vector3(1.6, 0.26, 0.8), DRY.lightened(0.12))
	b.solid(Vector3(0, 1.8, 0), Vector3(3.6, 3.6, 3.6))
	_done(b, l)


# --- The Lavender Springs -----------------------------------------------------------------------------------

func _lavender(b: MapBuilder) -> void:
	_begin(EndinsLand.LAVENDER)
	var w: World = b.w
	var l := LowPoly.built()
	var st := EndinsLand.STANDARDS[_r]
	_paving(b, l, _p(b, st.x, st.y), 0.0, 6.4, LIME_SHADE, TILE_PALE.lerp(LIME, 0.5), 24, 0.05)
	w.add_child(_mesh_of(l))
	_path(b, [Vector2(-23, 0), Vector2(-9.4, 0)])
	_path(b, [Vector2(0.6, -5.4), Vector2(6.4, -15), Vector2(11, -20)], 2.0)
	# The baths: three domes in a row behind an arcade, and the pool the water comes out into.
	_take(14.5, 0, 6.4)
	var h := _stand(b, 16.0, 0.0, PI)
	for k in 3:
		var x := (k - 1) * 4.6
		h.box(Vector3(x, 1.6, 0), Vector3(4.5, 4.4, 5.0), LIME.darkened(0.03 * (k % 2)))
		h.prism(Vector3(x, 3.7, 0), Vector3(x, 4.3, 0), 2.05, 2.05, 10, LIME)
		h.ovoid(Vector3(x, 4.3, 0), Vector3(1.95, 1.9, 1.95), TILE, TILE.darkened(0.2), 6, 11)
		h.prism(Vector3(x, 6.1, 0), Vector3(x, 6.9, 0), 0.12, 0.02, 5, BRASS)
		for s: float in [-1.0, 1.0]:
			h.box(Vector3(x + s * 1.6, 1.6, 2.7), Vector3(0.42, 3.4, 0.42), TILE.lerp(LIME, 0.2))
		MapAlhora.arch(h, Vector3(x, 0, 2.52), 2.2, 2.0, 0.3, LIME, TILE, 0.3)
		h.box(Vector3(x, 1.3, 2.45), Vector3(2.0, 2.6, 0.14), Color(1.0, 0.76, 0.42) if k == 1 else Color(0.1, 0.12, 0.16))
	h.box(Vector3(0, 0.2, 3.2), Vector3(14.4, 0.5, 1.4), LIME_SHADE)
	b.solid(Vector3(0, 2.0, 0.2), Vector3(13.8, 4.4, 5.6))
	_lamp(b, b.xf * Vector3(0, 2.6, 3.6), 2.6, 11.0, 1.2)
	_done(b, h)
	# Where the aqueduct breaks over them, the water comes down the terraces, over the wall, and to the pool; and out of it
	# by a channel of tile, past the standard, to the edge.
	var a_fall := EndinsLand.bearing(_r) + 0.19
	var brink := _cascade(b, a_fall, 9, 1.9)
	var foot := EndinsLand.within(_r, brink.x, brink.z) - Vector2(0.95, 0.35)
	_spill(brink, _p(b, foot.x, foot.y, 0.1), 1.8)
	_splash(_p(b, foot.x, foot.y, 0.12), 1.5, 12)
	_runnel(b, [foot, Vector2(9.6, 13.8), Vector2(8.0, 12.7)], 1.2, 0.6, false, 1.0)
	for q: Vector2 in [foot, foot.lerp(Vector2(9.6, 13.8), 0.5), Vector2(9.6, 13.8)]:
		_take(q.x, q.y, 1.0)
	_pool(b, 4.0, 11.0, 4.2)
	_splash(_p(b, 7.4, 12.3, 0.49), 0.8, 5)
	_fountain(b, 3.0, -9.5, 1.9)
	_runnel(b, [Vector2(-0.3, 10.2), Vector2(-3.4, 8.4), Vector2(-22.0, 7.4)], 0.9, 0.35, true)
	_over_the_edge(b, Vector2(-22.0, 7.4), Vector2(-1, 0), 0.9)
	_still(b, -10.5, -10.0, 0.6)
	for k in 6:
		_hive(b, -16.0 + k * 1.4, -4.6, 0.0)
	_cart(b, -8.0, 12.5, -0.5, Color(0.5, 0.38, 0.7))
	for at: Array in [[-10.0, 3.0], [9.0, -5.0], [8.6, 6.2], [-15.0, 14.0]]:
		_post_lamp(b, at[0], at[1])
	for at: Array in [[19.0, -9.5], [19.5, 9.5], [9.0, 16.5], [-5.0, -17.0], [-19.0, -9.0]]:
		if _free(at[0], at[1], 0.8):
			_tree(b, _p(b, at[0], at[1]), "cypress", _rng.randf_range(9.0, 12.0))
			_take(at[0], at[1], 0.9)
	_sow(b, EndinsGrown.distant("lavender"), EndinsGrown.lavender(true), EndinsGrown.lavender(false), _rows(_r, 1, 9, 1.35, 1.7, 0.6, Vector2(0.85, 1.25)), EndinsGrown.sway_look(), 34.0, [70.0, 100.0, 130.0][b.quality])
	var beds: Array[Transform3D] = []
	for k in 260:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(9.0, 23.5)
		if _free(cos(a) * d, sin(a) * d, 0.5):
			beds.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.1)), _p(b, cos(a) * d, sin(a) * d, -0.04)))
	_sow(b, EndinsGrown.distant("lavender"), EndinsGrown.lavender(true), EndinsGrown.lavender(false), beds, EndinsGrown.sway_look(), 34.0, 90.0)


func _pool(b: MapBuilder, u: float, v: float, r: float) -> void:
	_take(u, v, r + 0.8)
	var at := _p(b, u, v, 0.0)
	b.xf = Transform3D(_f.basis, at)
	var l := b.mesh()
	const N := 12
	for k in N:
		var a0 := TAU * k / N
		var a1 := TAU * (k + 1) / N
		var p0 := Vector3(cos(a0), 0, sin(a0)) * r
		var p1 := Vector3(cos(a1), 0, sin(a1)) * r
		var way := (p1 - p0).normalized()
		l.turned_box((p0 + p1) * 0.5 + Vector3.UP * 0.2, Vector3(p0.distance_to(p1) + 0.3, 0.8, 0.5), TILE if k % 2 else TILE_PALE, Basis(way, Vector3.UP, way.cross(Vector3.UP)))
		l.turned_box((p0 + p1) * 0.5 + Vector3.UP * 0.63, Vector3(p0.distance_to(p1) + 0.4, 0.12, 0.72), LIME, Basis(way, Vector3.UP, way.cross(Vector3.UP)))
		b.solid((p0 + p1) * 0.5 + Vector3.UP * 0.3, Vector3(0.9, 0.7, 0.9))
		if k % 3 == 0:
			l.prism(p0 * 1.12, p0 * 1.12 + Vector3.UP * 3.0, 0.2, 0.16, 7, LIME)
			l.prism(p0 * 1.12 + Vector3.UP * 2.95, p0 * 1.12 + Vector3.UP * 3.2, 0.32, 0.32, 7, TILE)
			b.solid(p0 * 1.12 + Vector3.UP * 1.5, Vector3(0.4, 3.0, 0.4))
	b.solid(Vector3(0, 0.2, 0), Vector3(r * 1.5, 0.4, r * 1.5))
	_done(b, l)
	_basin(at + Vector3.UP * 0.46, r - 0.1, 0.0, 0.1, 16)


## The copper they drew the oil of the flowers in.
func _still(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 2.6)
	var copper := Color(0.72, 0.4, 0.24)
	var l := _stand(b, u, v, turn)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.9, 0), 1.2, 1.1, 10, LIME_SHADE)
	l.box(Vector3(0, 0.4, 1.0), Vector3(0.7, 0.6, 0.4), Color(1.0, 0.5, 0.2))
	l.ovoid(Vector3(0, 1.6, 0), Vector3(1.1, 0.95, 1.1), copper, copper.darkened(0.3), 6, 12)
	l.prism(Vector3(0, 2.3, 0), Vector3(0, 2.9, 0), 0.5, 0.34, 10, copper.lightened(0.1))
	l.ovoid(Vector3(0, 3.0, 0), Vector3(0.6, 0.45, 0.6), copper.lightened(0.05), copper.darkened(0.2), 5, 10)
	var p := bend(Vector3(0, 3.3, 0), Vector3(1.8, 4.2, 0), Vector3(2.6, 1.7, 0), 6)
	for k in 6:
		l.prism(p[k], p[k + 1], 0.2 - 0.02 * k, 0.18 - 0.02 * k, 7, copper)
	l.prism(Vector3(2.6, -0.1, 0), Vector3(2.6, 1.7, 0), 0.62, 0.62, 10, OAK)
	for y: float in [0.3, 1.3]:
		l.prism(Vector3(2.6, y, 0), Vector3(2.6, y + 0.12, 0), 0.66, 0.66, 10, IRON)
	b.solid(Vector3(0, 1.2, 0), Vector3(2.0, 2.4, 2.0))
	b.solid(Vector3(2.6, 0.8, 0), Vector3(1.2, 1.7, 1.2))
	_lamp(b, b.xf * Vector3(0, 0.6, 1.6), 1.6, 6.0, 0.0)
	_done(b, l)


# --- The Winch ----------------------------------------------------------------------------------------------

func _winch(b: MapBuilder) -> void:
	_begin(EndinsLand.WINCH)
	var w: World = b.w
	var l := LowPoly.built()
	var st := EndinsLand.STANDARDS[_r]
	_paving(b, l, _p(b, st.x, st.y), 0.0, 6.6, IRON.lightened(0.12), LIME_SHADE.darkened(0.2), 24, 0.05)
	_paving(b, l, _p(b, 0, 0), 15.0, 16.2, BRASS.darkened(0.25), IRON.lightened(0.1), 60, 0.06)
	w.add_child(_mesh_of(l))
	_path(b, [Vector2(-23, 0), Vector2(-11.6, 0)], 3.4)
	_path(b, [Vector2(-1, -5.4), Vector2(4, -17), Vector2(11, -20.4)], 2.2)
	# The machine: a drum between two houses of stone, wheels taller than a mill, and the chain that goes up to the sun.
	_take(14.5, 0, 7.4)
	var m := _stand(b, 15.0, 0.0, PI)
	for s: float in [-1.0, 1.0]:
		m.box(Vector3(s * 5.4, 3.4, 0), Vector3(2.8, 7.8, 5.6), LIME_SHADE)
		m.box(Vector3(s * 5.4, 7.5, 0), Vector3(3.3, 0.5, 6.1), LIME)
		m.box(Vector3(s * 5.4, 0.4, 0), Vector3(3.1, 1.2, 5.9), DRY)
		b.solid(Vector3(s * 5.4, 3.6, 0), Vector3(2.8, 7.6, 5.6))
		for k in 3:
			m.prism(Vector3(s * 5.4, 7.7, (k - 1) * 1.8), Vector3(s * 5.4, 9.4, (k - 1) * 1.8), 0.5, 0.14, 8, TILE)
		_window(b, m, Vector3(s * 5.4, 4.6, 2.8), 0.0, false)
	var drum := LowPoly.new()
	drum.prism(Vector3(-4.4, 0, 0), Vector3(4.4, 0, 0), 0.5, 0.5, 10, IRON)
	drum.prism(Vector3(-2.4, 0, 0), Vector3(2.4, 0, 0), 1.7, 1.7, 16, OAK_DARK)
	for x: float in [-2.6, 2.6]:
		for k in 18:
			var a := TAU * (k + 0.5) / 18.0
			drum.turned_box(Vector3(x, cos(a) * 2.2, sin(a) * 2.2), Vector3(0.4, 0.7, 0.82), BRASS.darkened(0.1 * (k % 2)), Basis(Vector3.RIGHT, a))
		for k in 6:
			var a := TAU * k / 6.0
			drum.turned_box(Vector3(x, cos(a) * 1.2, sin(a) * 1.2), Vector3(0.3, 1.7, 0.3), BRASS.darkened(0.25), Basis(Vector3.RIGHT, a))
	for k in 7: # the chain, lying in turns round it, link after link
		for q in 14:
			var a := TAU * (q + 0.5 * (k % 2)) / 14.0
			drum.turned_box(Vector3(-1.85 + k * 0.62, cos(a) * 1.84, sin(a) * 1.84), Vector3(0.3, 0.26, 0.62), IRON.lightened(0.12 * ((q + k) % 2)), Basis(Vector3.RIGHT, a))
	_moving(b, drum, b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 0)), EndinsLife.LID, Vector3.RIGHT, 0.32)
	# On the axle's end, before each house, what drives it.
	for s: float in [-1.0, 1.0]:
		var g := b.xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 7.05, 4.6, 0))
		_gears(b, g, [[1.7, 13, 0], [0.95, 7, -128.0 if s > 0.0 else -52.0]], EndinsLife.LID, 0.32 * s, 0.34)
	_done(b, m)
	_works(b, Vector2(8.6, -12.4), 0.62, [[2.9, 18, 0], [1.6, 10, 12.0], [2.2, 14, 58.0]], 0.42)
	_works(b, Vector2(9.0, 12.2), PI - 0.62, [[2.6, 16, 0], [1.45, 9, 168.0]], 0.5)
	var g := _f.affine_inverse() * Vector3(0, EndinsLand.SUN.y - 20.0, 0)
	_chain(b, _p(b, 15.0, 0.0, 6.4), Vector3(0, EndinsLand.SUN.y - 19.0, 0) + _f.basis * Vector3(0, 0, 3.0), 7.0, 2.3, g != Vector3.ZERO)
	# The yard: spare links as tall as a man, weights, cables on their drums, and the capstan men once pushed.
	for h: Array in [[-13.5, -9.5, 0.4], [-15.0, 10.0, 1.4], [2.0, 17.0, 0.9]]:
		_link(b, h[0], h[1], h[2])
	_capstan(b, -8.5, 13.0)
	for h: Array in [[-6.0, -13.5], [16.0, 14.0], [-17.0, -3.0], [18.5, -12.5]]:
		if _free(h[0], h[1], 1.5):
			_drum_of_cable(b, h[0], h[1], _rng.randf() * TAU)
			_take(h[0], h[1], 1.5)
	for at: Array in [[-10.0, -6.0], [4.5, 8.0], [5.0, -8.5]]:
		_post_lamp(b, at[0], at[1])
	var mid := EndinsLand.bearing(_r)
	for k in range(1, 9): # sheds, more wheels and pylons up the terraces
		for q in 6:
			var a := mid + lerpf(-0.42, 0.42, (q + 0.5 * (k % 2)) / 5.5)
			var at := _tread(k, a, 0.55, 2.2)
			if at == Vector3.INF:
				continue
			b.xf = Transform3D(Basis(Vector3.UP, a + PI), at)
			match (k * 2 + q) % 5:
				0, 3:
					var h := b.mesh()
					_casa(b, h, 5.0, minf(4.6, ring(k, a, 1.0) - ring(k, a) - 2.4), 3.4, 1, q % 2 == 0)
					_done(b, h)
				1:
					_pylon(b)
				2:
					_tree(b, at, "stone_pine", _rng.randf_range(6.0, 8.0))
				4:
					var c := b.cell()
					for n in 5:
						c.box(Vector3((n % 3) * 0.95 - 0.95, 0.4 + (n / 3) * 0.8, 0), Vector3(0.85, 0.8, 1.2), [OAK, IRON.lightened(0.1), DRY][n % 3], Vector3(0, n * 7.0, 0))
					b.solid(Vector3(0, 0.7, 0), Vector3(2.8, 1.4, 1.2))
			b.xf = Transform3D.IDENTITY


## A train of wheels standing in the yard, still turning, in the frame that bears them: [radius, teeth, which way from the
## last], as in _gears.
func _works(b: MapBuilder, at: Vector2, turn: float, train: Array, rate: float) -> void:
	_take(at.x, at.y, 3.6)
	var l := _stand(b, at.x, at.y, turn)
	var r: float = train[0][0]
	var hub := Vector3(0, r + 0.75, 0)
	var low := b.xf
	var centres := _gears(b, b.xf * Transform3D(Basis.IDENTITY, hub), train, EndinsLife.LID, rate)
	var back := low.affine_inverse()
	for c in centres:
		var p := back * c
		for s: float in [-1.0, 1.0]: # a post on either side of each, and its bearing
			l.box(Vector3(p.x, p.y * 0.5 - 0.1, s * 0.78), Vector3(0.42, p.y + 0.5, 0.34), IRON.lightened(0.05))
			l.box(Vector3(p.x, p.y, s * 0.74), Vector3(0.75, 0.75, 0.3), BRASS.darkened(0.3))
			l.box(Vector3(p.x, 0.1, s * 0.78), Vector3(1.1, 0.5, 0.75), LIME_SHADE)
		b.solid(Vector3(p.x, 1.5, 0), Vector3(1.0, 3.2, 2.1))
	var far := back * centres[-1]
	var near_ := back * centres[0]
	b.solid(Vector3((far.x + near_.x) * 0.5, 1.4, 0), Vector3(absf(far.x - near_.x) + r * 1.5, 3.0, 0.9))
	l.box(Vector3((far.x + near_.x) * 0.5, 0.02, 0), Vector3(absf(far.x - near_.x) + r * 2.2, 0.3, 2.3), LIME_SHADE.darkened(0.15))
	_done(b, l)


func _chain(b: MapBuilder, from: Vector3, to: Vector3, sag: float, size: float, _up: bool) -> void:
	var l := LowPoly.new()
	var n := int(from.distance_to(to) / (size * 0.78))
	var last := from
	for k in n:
		var t := (k + 1.0) / n
		var p := from.lerp(to, t) - Vector3.UP * sin(t * PI) * sag
		var way := (p - last).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var up := side.cross(way)
		var flat := side if k % 2 else up
		var mid := (p + last) * 0.5
		for s: float in [-1.0, 1.0]:
			l.prism(mid + flat * s * size * 0.26 - way * size * 0.36, mid + flat * s * size * 0.26 + way * size * 0.36, size * 0.09, size * 0.09, 5, IRON.lightened(0.05 * (k % 2)))
			l.prism(mid + flat * size * 0.26 + way * s * size * 0.38, mid - flat * size * 0.26 + way * s * size * 0.38, size * 0.09, size * 0.09, 5, IRON.lightened(0.1))
		last = p
	b.w.add_child(_mesh_of(l))


func _link(b: MapBuilder, u: float, v: float, turn: float) -> void:
	_take(u, v, 1.9)
	var l := _stand(b, u, v, turn)
	for k in 12:
		var t0 := TAU * k / 12.0
		var t1 := TAU * (k + 1) / 12.0
		l.prism(Vector3(cos(t0) * 1.7, 0.95 + sin(t0) * 0.85, sin(t0) * 0.5), Vector3(cos(t1) * 1.7, 0.95 + sin(t1) * 0.85, sin(t1) * 0.5), 0.3, 0.3, 6, IRON.lightened(0.06 * (k % 2)))
	b.solid(Vector3(0, 0.9, 0), Vector3(3.6, 1.8, 1.2))
	_done(b, l)


func _capstan(b: MapBuilder, u: float, v: float) -> void:
	_take(u, v, 2.8)
	var l := _stand(b, u, v)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.3, 0), 2.6, 2.5, 16, LIME_SHADE)
	var m := LowPoly.new()
	m.prism(Vector3(0, 0, 0), Vector3(0, 1.4, 0), 0.55, 0.42, 10, OAK_DARK)
	m.prism(Vector3(0, 0.8, 0), Vector3(0, 1.1, 0), 0.7, 0.7, 10, BRASS)
	for k in 6:
		var a := TAU * k / 6.0
		m.prism(Vector3(cos(a) * 0.4, 0.95, sin(a) * 0.4), Vector3(cos(a) * 2.3, 0.85, sin(a) * 2.3), 0.08, 0.06, 5, OAK)
	_moving(b, m, b.xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), EndinsLife.LID, Vector3.UP, 0.12)
	b.solid(Vector3(0, 0.8, 0), Vector3(1.6, 1.8, 1.6))
	_done(b, l)


func _drum_of_cable(b: MapBuilder, u: float, v: float, turn: float) -> void:
	var l := _small(b, u, v, turn)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.8 - 0.09, 1.05, 0), Vector3(s * 0.8 + 0.09, 1.05, 0), 1.1, 1.1, 12, OAK)
	l.prism(Vector3(-0.75, 1.05, 0), Vector3(0.75, 1.05, 0), 0.8, 0.8, 12, IRON.lightened(0.12))
	b.solid(Vector3(0, 1.0, 0), Vector3(2.0, 2.1, 2.0))
	b.xf = Transform3D.IDENTITY


func _pylon(b: MapBuilder) -> void:
	var l := b.mesh()
	l.box(Vector3(0, 0.6, 0), Vector3(2.2, 1.8, 2.2), LIME_SHADE)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.9, 1.4, t * 0.9), Vector3(s * 0.25, 8.0, t * 0.25), 0.13, 0.1, 5, IRON)
	for k in 3:
		var y := 2.8 + k * 1.8
		var r := lerpf(0.78, 0.35, k / 2.5)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			var c := TAU * (q + 1.5) / 4.0
			l.prism(Vector3(cos(a), 0, sin(a)) * r * 1.35 + Vector3.UP * y, Vector3(cos(c), 0, sin(c)) * r * 1.35 + Vector3.UP * (y + 0.9), 0.07, 0.07, 4, IRON.lightened(0.08))
	l.prism(Vector3(-0.3, 8.3, 0), Vector3(0.3, 8.3, 0), 0.8, 0.8, 12, BRASS)
	b.solid(Vector3(0, 3.0, 0), Vector3(2.0, 6.0, 2.0))
	_done(b, l)


# --- All over -----------------------------------------------------------------------------------------------

## What grows by itself: grass and flowers at the feet of the walls, and trees by the roads.
func _wild(b: MapBuilder) -> void:
	var many: int = [500, 850, 1300][b.quality]
	for k in many:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf_range(pow(43.0, 2.0), pow(144.0, 2.0)))
		var x := sin(a) * r
		var z := cos(a) * r
		if not _on_tread(x, z, 0.4):
			continue
		var kind: String = ["golden_grass", "green_grass", "golden_grass", "poppy", "daisy", "thyme", "chamomile", "green_grass", "borage"][_rng.randi() % 9]
		_herb(b, Vector3(x, EndinsLand.height(x, z, 0.0), z), kind)


## Who stands in each region by day: some round its standard, the rest about its level, its ramp and the terraces over it,
## each on a plinth; in the White Town, a clay cat on every flat roof. And a ring of them on the square.
const GUARDS := [
	["sleeper", "reaper", "sleeper", "reaper", "sleeper", "sleeper", "reaper", "sleeper", "reaper", "sleeper", "sleeper"],
	["sleeper", "sleeper", "reaper", "sleeper", "sleeper", "sleeper", "roof_runner", "sleeper"],
	["sleeper", "sleeper", "reaper", "sleeper", "reaper", "sleeper", "sleeper", "sleeper", "reaper", "sleeper"],
	["sleeper", "reaper", "sleeper", "reaper", "millstone", "sleeper", "roof_runner", "reaper", "sleeper", "reaper", "sleeper"],
	["sleeper", "roof_runner", "sleeper", "reaper", "sleeper", "roof_runner", "sleeper", "sleeper", "roof_runner", "sleeper"],
	["sleeper", "sleeper", "sleeper", "reaper", "sleeper", "millstone", "sleeper", "roof_runner", "millstone", "sleeper", "sleeper", "reaper"],
]

func _guardians(b: MapBuilder) -> void:
	var w: World = b.w
	var all := EndinsStatues.new(w)
	for i in EndinsLand.RING:
		_begin(i)
		if i == EndinsLand.TOWN:
			for t: Array in TOWN:
				if int(t[6]) == 0:
					all.add(i, "roof_runner", _p(b, t[0], t[1], float(t[5]) + 0.06), EndinsLand.bearing(i) + _rng.randf_range(-1.0, 1.0) + PI)
		var st := EndinsLand.STANDARDS[i]
		var set_down: Array[Vector2] = []
		for k in (GUARDS[i] as Array).size():
			var kind: String = GUARDS[i][k]
			for tries in 70:
				var u := 0.0
				var v := 0.0
				if k < 4: # about its standard, one to each side
					var a := TAU * (k + 0.5) / 4.0 + _rng.randf_range(-0.4, 0.4)
					var d := _rng.randf_range(8.0, 11.5)
					u = st.x + cos(a) * d
					v = st.y + sin(a) * d
				else:
					u = _rng.randf_range(-22.0, 40.0)
					v = _rng.randf_range(-28.0, 28.0)
				var at := _p(b, u, v)
				var room := 1.6 if kind == "millstone" else 0.8
				if EndinsLand.region(at.x, at.z) != i or Vector2(u, v).distance_to(EndinsLand.LANDINGS[i]) < 5.0 or b.terrain.slope(at.x, at.z) > 0.1 or not _clear(w, at, room):
					continue
				if absf(v) < 2.6 and u < st.x or EndinsLand.WARDS[i].any(func(q: Vector3) -> bool: return Vector2(q.x - u, q.y - v).length() < 3.4) or set_down.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(u, v)) < 4.6):
					continue
				set_down.append(Vector2(u, v))
				_plinth(b, all, i, kind, at, atan2(-at.x, -at.z) + _rng.randf_range(-0.5, 0.5))
				break
	_begin(EndinsLand.CAPITAL)
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		_plinth(b, all, EndinsLand.CAPITAL, "reaper" if k % 3 == 1 else "sleeper", _ground(b, Vector3(sin(a) * 30.5, 0, cos(a) * 30.5)), a + PI)
	w.endins_statues = all
	w.add_child(all)


func _clear(w: World, at: Vector3, room: float) -> bool:
	for d: Vector3 in [Vector3.ZERO, Vector3(room, 0, 0), Vector3(-room, 0, 0), Vector3(0, 0, room), Vector3(0, 0, -room)]:
		if not w.grid.is_free(w.grid.to_cell(at + d)):
			return false
	return true


func _plinth(b: MapBuilder, all: EndinsStatues, i: int, kind: String, at: Vector3, yaw: float) -> void:
	var r := 1.5 if kind == "millstone" else 0.72
	b.xf = Transform3D(Basis(Vector3.UP, yaw), at)
	var l := b.cell()
	l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.12, 0), r, r * 0.96, 8, LIME_SHADE)
	l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.2, 0), r * 0.9, r * 0.88, 8, TILE if kind != "millstone" else DRY)
	b.xf = Transform3D.IDENTITY
	all.add(i, kind, at + Vector3.UP * 0.2, yaw)


func _scatter(b: MapBuilder) -> void:
	var w: World = b.w
	for i in EndinsLand.RING:
		_begin(i)
		var wanted := 11
		for tries in 260:
			if wanted <= 0:
				break
			var u := _rng.randf_range(-30.0, 48.0)
			var v := _rng.randf_range(-36.0, 36.0)
			var at := _f * Vector3(v, 0, u)
			if EndinsLand.region(at.x, at.z) != i or not w.grid.is_free(w.grid.to_cell(at)) or b.terrain.slope(at.x, at.z) > 0.25:
				continue
			if w.loot_spots.any(func(o: Vector3) -> bool: return Vector2(o.x - at.x, o.z - at.z).length() < 8.0):
				continue
			w.loot_spots.append(_ground(b, at))
			wanted -= 1
