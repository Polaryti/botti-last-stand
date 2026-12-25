@tool
class_name MapRodamon
extends MapGelmar
## Rodamón's back (docs/RODAMON.md): a town inside a wall of oak and painted shields, barraques of white plaster and
## thatch, orange trees in tubs, a windmill that grinds as it walks, and the star's splinter in the middle; round
## the walls a ledge of shell, a gallery hung low on each side by the leg that is climbed, and over the prow the
## stage with its horn, its gong and its trough. Where everything is comes from RodamonLand. The beast is
## RodamonBeast, and the land it walks through RodamonRoad: neither is here.

const PLASTER := Color(0.74, 0.7, 0.6)
const THATCH := Color(0.46, 0.35, 0.18)
const THATCH_DARK := Color(0.33, 0.245, 0.13)
const TILE := Color(0.15, 0.3, 0.46)
const CLOTHS := [Color(0.62, 0.2, 0.14), Color(0.82, 0.6, 0.2), Color(0.16, 0.26, 0.5), Color(0.72, 0.68, 0.56)]


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = RodamonLand.height
	t.seen = RodamonLand.seen
	t.paint = RodamonLand.colour


func _gate_name(g: int) -> String:
	return RodamonLand.NAMES[g]


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 5150
	w.start_fort()
	w.fort.set_region(RodamonLand.outline(), RodamonLand.FLOOR)
	var F := RodamonLand.FLOOR
	for n in 4:
		w.start_spots.append(Vector3(-4 + n * 2.6, F, 13))
	for s: Array in [[-12, 7], [12, 8], [-6, -10], [7, -12], [0, 22], [-13, 20], [13, 21], [0, -20], [-21.5, -8], [21.5, -10], [-21.5, 14], [21.5, 13]]:
		w.loot_spots.append(Vector3(s[0], F, s[1]))
	for side: float in [-1.0, 1.0]:
		w.loot_spots.append(Vector3(side * 31, RodamonLand.LOW, -9))
		w.pois.append(Vector3(side * 13, F, 2))
		w.pois.append(Vector3(side * 21.5, F, 4))
	w.pois.append(Vector3(0, F, 24))
	var o := RodamonLand.outline()
	var n := o.size()
	for i in n:
		var a := Vector3(o[i].x, F, o[i].y)
		var c := Vector3(o[(i + 1) % n].x, F, o[(i + 1) % n].y)
		var half := a.distance_to(c) * 0.5
		var gaps: Array = []
		if i == 0:
			gaps = [Vector3(half - Fort.GATE_W * 0.5, half + Fort.GATE_W * 0.5, Fort.GATE_H)]
		elif i in [3, 9]: # the gate stands a little towards the tail, and a small door towards the head
			var gate := half + (-2.0 if i == 3 else 2.0)
			var door := half + (4.6 if i == 3 else -4.6) # (further along, a house stands behind it)
			gaps = [Vector3(gate - Fort.GATE_W * 0.5, gate + Fort.GATE_W * 0.5, Fort.GATE_H), Vector3(door - 0.95, door + 0.95, 2.5)]
			if i == 9:
				gaps.reverse()
		_oak_wall(b, a, c, gaps)
		_post(b, a)
	for g in 3:
		_gate(b, g, facing(RodamonLand.GATES[g], RodamonLand.OUTS[g]), RodamonLand.OUTS[g])
	for side: float in [-1.0, 1.0]:
		b.xf = Transform3D(Basis.IDENTITY, Vector3(side * 15.6, F, 13.8))
		b.stairs(8.6, TOP, 2.4, OAK, Grain.PLAIN)
	b.xf = Transform3D.IDENTITY
	_ledge(b)
	_tail_stage(b)
	for side: float in [-1.0, 1.0]:
		_gallery(b, side)
	_splinter(b)
	_stage(b)
	_town(b)


func _oak_wall(b: MapBuilder, a: Vector3, c: Vector3, gaps: Array) -> void:
	var along := (c - a).normalized()
	var out := along.cross(Vector3.UP)
	var long := a.distance_to(c)
	var frame := Transform3D(Basis(along, Vector3.UP, out), a)
	var l := _put(b, frame)
	var t := Fort.WALL_T
	var spans: Array[Vector2] = []
	var cursor := 0.0
	for g: Vector3 in gaps:
		spans.append(Vector2(cursor, g.x))
		cursor = g.y
	spans.append(Vector2(cursor, long))
	for s in spans:
		var wide := s.y - s.x
		if wide < 0.1:
			continue
		var mid := (s.x + s.y) * 0.5
		l.box(Vector3(mid, (TOP - 1.0) * 0.5, 0), Vector3(wide, TOP + 1.0, t - 0.5), OAK_DARK)
		b.solid(Vector3(mid, (TOP - 1.0) * 0.5, 0), Vector3(wide, TOP + 1.0, t))
		var logs := maxi(1, roundi(wide / 0.72))
		for k in logs:
			var x := s.x + wide * (k + 0.5) / logs
			var tone := OAK.lerp(OAK_DARK, _rng.randf() * 0.6)
			l.prism(Vector3(x, -1.6, t * 0.5 - 0.1), Vector3(x, TOP - 0.1 + _rng.randf() * 0.1, t * 0.5 - 0.1), 0.4, 0.36, 6, tone)
			if k % 2 == 0:
				l.box(Vector3(x, TOP * 0.5, -t * 0.5 + 0.16), Vector3(0.24, TOP, 0.2), tone.darkened(0.1))
		for y: float in [1.4, 4.4]:
			l.box(Vector3(mid, y, t * 0.5 + 0.3), Vector3(wide, 0.24, 0.16), IRON)
		# Shields of painted leather hung along it.
		var shields := int(wide / 3.0)
		for k in shields:
			var x := s.x + wide * (k + 0.5) / shields
			var tone: Color = CLOTHS[_rng.randi() % CLOTHS.size()]
			l.prism(Vector3(x, 3.0, t * 0.5 + 0.28), Vector3(x, 3.0, t * 0.5 + 0.46), 1.0, 0.9, 12, tone.darkened(0.25))
			l.prism(Vector3(x, 3.0, t * 0.5 + 0.44), Vector3(x, 3.0, t * 0.5 + 0.62), 0.3, 0.16, 8, BRASS)
	l.box(Vector3(long * 0.5, TOP - 0.1, 0), Vector3(long, 0.22, t + 0.3), OAK.lightened(0.06))
	for g: Vector3 in gaps:
		var mid := (g.x + g.y) * 0.5
		var over := Vector3(g.y - g.x, TOP - g.z, t)
		l.box(Vector3(mid, g.z + over.y * 0.5, 0), over, OAK_DARK)
		b.collider(Vector3(mid, g.z + over.y * 0.5, 0), over)
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(mid, g.z + 0.14, side * t * 0.54), Vector3(g.y - g.x + 0.5, 0.28, 0.2), OAK.lightened(0.05))
			for x: float in [g.x - 0.12, g.y + 0.12]:
				l.box(Vector3(x, g.z * 0.5, side * t * 0.54), Vector3(0.26, g.z, 0.18), OAK.lightened(0.05))
		if g.z < Fort.GATE_H - 0.01: # the small door: nobody but a player fits through it
			b.w.add_enemy_block_xf(frame.translated_local(Vector3(mid, g.z * 0.5, 0)), Vector3(g.y - g.x, g.z, t))
			b.w.fort.add_door(frame * Vector3(mid, 0, 0), out)
	var count := int((long - 1.4) / 2.2)
	for k in count:
		var x := long * 0.5 + (k - (count - 1) * 0.5) * 2.2
		var at := Vector3(x, TOP + 0.46, t * 0.5 - 0.16)
		var size := Vector3(1.15, 0.92, 0.22)
		l.box(at, size, OAK.lerp(OAK_DARK, 0.4 * (k % 2)))
		l.box(at + Vector3(0, 0.47, 0), Vector3(1.25, 0.1, 0.32), BRASS_DARK)
		b.collider(at, size)
		b.w.fort.merlons.append(frame * Vector3(x, TOP, 0))
	_keep(b, l)


func _post(b: MapBuilder, at: Vector3) -> void:
	var out := Vector3(at.x, 0, at.z).normalized()
	var l := _put(b, facing(at, out))
	l.prism(Vector3(0, -1.6, 0), Vector3(0, TOP - 0.05, 0), 1.55, 1.45, 9, OAK)
	l.prism(Vector3(0, TOP - 0.06, 0), Vector3(0, TOP + 0.04, 0), 1.7, 1.7, 9, OAK.lightened(0.06))
	for y: float in [1.3, 4.3]:
		l.prism(Vector3(0, y, 0), Vector3(0, y + 0.24, 0), 1.62, 1.62, 9, IRON)
	b.solid(Vector3(0, (TOP - 1.6) * 0.5, 0), Vector3(2.6, TOP + 1.6, 2.6))
	l.prism(Vector3(0, TOP, 1.1), Vector3(0, TOP + 5.2, 1.1), 0.1, 0.06, 6, OAK_DARK)
	var tone: Color = CLOTHS[_rng.randi() % CLOTHS.size()]
	l.base = b.xf * Transform3D(Basis(Vector3.UP, -b.xf.basis.get_euler().y), Vector3(0, TOP + 4.6, 1.1))
	for k in 5: # a pennant, blown back towards the tail: each length begins where the last ended
		var from := Vector3(sin(k * 1.1) * 0.12, -0.1 * k, k * 0.62)
		var to := Vector3(sin((k + 1) * 1.1) * 0.12, -0.1 * (k + 1), (k + 1) * 0.62)
		l.turned_box((from + to) * 0.5, Vector3(0.05, 0.95 - k * 0.16, from.distance_to(to) + 0.03), tone.darkened(0.1 * (k % 2)), Basis.looking_at(from - to))
	l.base = b.xf
	var g := LowPoly.built()
	g.base = b.xf
	g.prism(Vector3(0, TOP + 2.4, 1.1), Vector3(0, TOP + 2.9, 1.1), 0.16, 0.22, 7, LAMP)
	b.shine(g)
	_lamp(b, b.xf * Vector3(0, TOP + 2.6, 0.7), 2.4, 10.0)
	_keep(b, l)


## The rail along the ledge's edge: posts and two ropes, open where a way comes up. A jump goes over it.
func _ledge(b: MapBuilder) -> void:
	var l := _put(b, Transform3D(Basis.IDENTITY, Vector3(0, RodamonLand.FLOOR, 0)))
	const STEPS := 84
	for k in STEPS:
		var a := RodamonLand.rim(TAU * k / STEPS, -RodamonLand.RAIL)
		var c := RodamonLand.rim(TAU * (k + 1) / STEPS, -RodamonLand.RAIL)
		var mid := (a + c) * 0.5
		if not RodamonLand.rail_open(mid):
			var way := (c - a).normalized()
			b.collider_turned(mid + Vector3.UP * 0.55, Vector3(a.distance_to(c) + 0.1, 1.1, 0.24), atan2(-way.z, way.x))
			for y: float in [0.5, 0.95]:
				l.prism(a + Vector3.UP * y, mid + Vector3.UP * (y - 0.07), 0.035, 0.035, 4, OAK.lightened(0.22))
				l.prism(mid + Vector3.UP * (y - 0.07), c + Vector3.UP * y, 0.035, 0.035, 4, OAK.lightened(0.22))
		l.prism(a + Vector3.DOWN * 0.3, a + Vector3.UP * 1.12, 0.1, 0.08, 6, OAK_DARK)
		l.prism(a + Vector3.UP * 1.1, a + Vector3.UP * 1.2, 0.12, 0.1, 6, BRASS_DARK)
	_keep(b, l)
	for a: float in [0.55, -0.55, 1.62, -1.62, 2.4, -2.4, 2.92, -2.92]: # lamps on it, and what is stowed out here
		var at := RodamonLand.rim(a, -1.2) + Vector3.UP * RodamonLand.FLOOR
		b.xf = facing(at, Vector3(at.x, 0, at.z).normalized())
		var c := b.cell()
		c.prism(Vector3.ZERO, Vector3(0, 2.5, 0), 0.08, 0.06, 6, OAK_DARK)
		c.prism(Vector3(0, 2.4, 0), Vector3(0, 2.46, 0.5), 0.04, 0.03, 5, IRON)
		_hung_lamp(b, Vector3(0, 2.1, 0.5))
	# (At its corners, where it is wide: along its sides there is room for a beast to go by, and no more.)
	for s: Array in [[-18.4, -28.6, 0.75], [20.6, 23.6, 0.25], [-14.6, 34.0, 0.5], [13.0, -34.0, 0.1], [18.8, -28.2, -0.75]]:
		b.xf = Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], RodamonLand.FLOOR, s[1]))
		_crates(b)
	b.xf = Transform3D.IDENTITY


func _hung_lamp(b: MapBuilder, at: Vector3) -> void:
	var c := b.cell()
	c.prism(at + Vector3.UP * 0.22, at + Vector3.UP * 0.36, 0.17, 0.04, 6, BRASS_DARK)
	c.prism(at + Vector3.DOWN * 0.26, at + Vector3.DOWN * 0.2, 0.12, 0.14, 6, BRASS_DARK)
	var g := LowPoly.built()
	g.base = b.xf
	g.prism(at + Vector3.DOWN * 0.2, at + Vector3.UP * 0.22, 0.1, 0.13, 6, LAMP)
	b.shine(g)
	_lamp(b, b.xf * at, 2.2, 9.0)


## Before the tail gate: planks out over the shell's edge, with the long ladder that is the way up from the ground.
func _tail_stage(b: MapBuilder) -> void:
	var l := _put(b, Transform3D(Basis.IDENTITY, Vector3(0, RodamonLand.FLOOR, 39.0)))
	for k in 8:
		l.box(Vector3(-3.4 + k * 0.97, 0.06, 0.4), Vector3(0.9, 0.14, 4.6), OAK.lerp(OAK_DARK, _rng.randf() * 0.6))
	for x: float in [-3.9, 3.9]:
		l.prism(Vector3(x, -0.4, 1.8), Vector3(x, 4.6, 1.8), 0.2, 0.16, 6, OAK_DARK)
		l.prism(Vector3(x, 4.4, 0.8), Vector3(x, 4.9, 4.4), 0.14, 0.1, 6, OAK)
		l.prism(Vector3(x, 4.8, 4.3), Vector3(x, -17.0, 4.3), 0.045, 0.045, 4, OAK.lightened(0.2))
	for k in 20:
		l.box(Vector3(0, -0.3 - k * 0.9, 2.9), Vector3(1.7, 0.12, 0.16), OAK)
	for x: float in [-0.85, 0.85]:
		l.prism(Vector3(x, 0.4, 2.7), Vector3(x, -18.0, 2.9), 0.07, 0.07, 4, OAK.lightened(0.2))
	b.xf = Transform3D(Basis.IDENTITY, Vector3(0, RodamonLand.FLOOR, 39.0))
	for x: float in [-3.9, 3.9]:
		_hung_lamp(b, Vector3(x, 3.6, 1.4))
	b.collider(Vector3(-3.9, 1.0, 1.8), Vector3(0.4, 2.8, 0.4))
	b.collider(Vector3(3.9, 1.0, 1.8), Vector3(0.4, 2.8, 0.4))
	_keep(b, l)


## A gallery: a walk of planks hung by chains from the shell, level by the middle leg, and climbing to the ledge
## towards the tail. Whoever climbs that leg comes up here.
func _gallery(b: MapBuilder, side: float) -> void:
	var l := _put(b, Transform3D(Basis(Vector3(side, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3.ZERO))
	var x0 := RodamonLand.HALL.x
	var x1 := RodamonLand.HALL.y
	var z := -RodamonLand.HALL_HALF
	var wide := x1 - x0
	while z < RodamonLand.LANDING - 0.1:
		var a := RodamonLand.hall_at(z)
		var c := RodamonLand.hall_at(minf(z + 0.95, RodamonLand.LANDING))
		var from := x0
		if z >= RodamonLand.HALL_UP - 0.5: # the landing goes right in to the ledge
			from = RodamonLand.rim(atan2(20.0, z)).x - 1.5
			from = minf(from, x0)
		var by_leg := absf(z + 0.45 - RodamonLand.LEGS[3].y) < 4.4 and z < RodamonLand.HALL_HALF - 2.0
		if by_leg:
			from = x0 + 1.1 # (the leg passes here)
		var turn := Basis(Vector3.RIGHT, -atan2(c - a, 0.95))
		l.turned_box(Vector3((from + x1) * 0.5, (a + c) * 0.5 + 0.02, z + 0.47), Vector3(x1 - from, 0.14, 0.9), OAK.lerp(OAK_DARK, _rng.randf() * 0.7), turn)
		z += 0.95
	# Beams under it, posts and ropes along its outer edge, chains up to booms in the shell.
	for k in 13:
		var at := -RodamonLand.HALL_HALF + 0.2 + k * 3.72
		var y := RodamonLand.hall_at(minf(at, RodamonLand.LANDING - 0.05))
		l.box(Vector3((x0 + x1) * 0.5 + 0.3, y - 0.18, at), Vector3(wide - 0.4, 0.26, 0.3), OAK_DARK)
		l.prism(Vector3(x1 - 0.15, y - 0.3, at), Vector3(x1 - 0.15, y + 1.15, at), 0.1, 0.08, 6, OAK_DARK)
		l.prism(Vector3(x1 - 0.15, y + 1.12, at), Vector3(x1 - 0.15, y + 1.22, at), 0.12, 0.1, 6, BRASS_DARK)
		if k < 12:
			var at2 := at + 3.72
			var y2 := RodamonLand.hall_at(minf(at2, RodamonLand.LANDING - 0.05))
			for h: float in [0.5, 0.98]:
				l.prism(Vector3(x1 - 0.15, y + h, at), Vector3(x1 - 0.15, (y + y2) * 0.5 + h - 0.08, (at + at2) * 0.5), 0.035, 0.035, 4, OAK.lightened(0.22))
				l.prism(Vector3(x1 - 0.15, (y + y2) * 0.5 + h - 0.08, (at + at2) * 0.5), Vector3(x1 - 0.15, y2 + h, at2), 0.035, 0.035, 4, OAK.lightened(0.22))
			var run := Vector2(at2 - at, y2 - y)
			b.w.add_collider_xf(Transform3D(Basis(Vector3.RIGHT, -run.angle()), Vector3(side * (x1 - 0.15), (y + y2) * 0.5 + 0.6, (at + at2) * 0.5)), Vector3(0.24, 1.3, run.length() + 0.1))
		if k % 2 == 0 and at < RodamonLand.HALL_UP:
			var boom := Vector3(x1 - 0.4, RodamonLand.FLOOR + 2.7, at)
			var foot := RodamonLand.rim(atan2(24.0, at), -1.0).x # (just inside the rail: the ledge is for walking)
			l.prism(Vector3(foot, RodamonLand.FLOOR - 0.3, at), boom, 0.24, 0.15, 6, OAK_DARK)
			l.prism(boom, Vector3(x1 - 0.15, y + 1.1, at), 0.045, 0.045, 4, IRON)
			l.prism(boom + Vector3(-3.6, -1.0, 0), Vector3(x0 + 0.4, y, at), 0.045, 0.045, 4, IRON)
	# Its head end is closed, and stowed with what a beast needs: hides, coils of rope, spare chain.
	var y := RodamonLand.LOW
	l.box(Vector3((x0 + x1) * 0.5, y + 0.55, -RodamonLand.HALL_HALF - 0.1), Vector3(wide, 1.1, 0.2), OAK_DARK)
	b.w.add_collider_xf(Transform3D(Basis.IDENTITY, Vector3(side * (x0 + x1) * 0.5, y + 0.6, -RodamonLand.HALL_HALF - 0.1)), Vector3(wide + 0.6, 1.3, 0.3))
	for k in 3:
		l.prism(Vector3(x1 - 1.3, y + 0.08 + k * 0.24, -11.4), Vector3(x1 - 1.3, y + 0.3 + k * 0.24, -11.4), 0.7 - k * 0.06, 0.7 - k * 0.06, 12, OAK.lightened(0.25 - 0.06 * k))
	l.ovoid(Vector3(x0 + 1.5, y + 0.45, -11.6), Vector3(1.0, 0.5, 0.7), CLOTHS[2], CLOTHS[2].darkened(0.4), 4, 9)
	_keep(b, l)
	b.xf = Transform3D(Basis(Vector3(side, 0, 0), Vector3.UP, Vector3(0, 0, 1)), Vector3.ZERO)
	for at: float in [-9.0, 9.5, 20.0]:
		_hung_lamp(b, Vector3(x1 - 0.4, RodamonLand.hall_at(at) + 2.7, at + 0.5))
	b.xf = Transform3D.IDENTITY


## The prow: a stage at the height of the walls over the neck. The horn on the right turns the beast, the gong on the
## left makes it stamp, and at the trough in front it eats.
func _stage(b: MapBuilder) -> void:
	var F := RodamonLand.FLOOR
	var r := RodamonLand.STAGE
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	var l := _put(b, Transform3D(Basis.IDENTITY, Vector3(0, F, 0)))
	var rows := int(r.size.y / 0.8)
	for k in rows:
		l.box(mid + Vector3(0, TOP - 0.08, (k + 0.5 - rows * 0.5) * r.size.y / rows), Vector3(r.size.x, 0.2, r.size.y / rows - 0.04), OAK.lerp(OAK_DARK, _rng.randf() * 0.6))
	b.collider(mid + Vector3.UP * (TOP - 0.13), Vector3(r.size.x, 0.26, r.size.y))
	for x: float in [r.position.x + 0.5, -1.2, r.end.x - 0.5]:
		l.prism(Vector3(x, -0.4, r.end.y - 0.4), Vector3(x, TOP - 0.2, r.end.y - 0.4), 0.3, 0.26, 7, OAK_DARK)
		b.solid(Vector3(x, TOP * 0.5, r.end.y - 0.4), Vector3(0.6, TOP, 0.6))
		l.prism(Vector3(x, TOP - 1.4, r.end.y - 0.4), Vector3(x, TOP - 0.2, r.end.y - 1.8), 0.14, 0.14, 5, OAK)
	# Its back rail, open where the stair comes up on the right.
	for s: Array in [[r.position.x + 0.1, 2.7], [5.7, r.end.x - 0.1]]:
		var a := Vector3(s[0], TOP, r.end.y - 0.1)
		var c := Vector3(s[1], TOP, r.end.y - 0.1)
		l.prism(a + Vector3.UP * 0.95, c + Vector3.UP * 0.95, 0.07, 0.07, 5, OAK)
		l.prism(a + Vector3.UP * 0.5, c + Vector3.UP * 0.5, 0.05, 0.05, 5, OAK_DARK)
		var posts := maxi(1, int(a.distance_to(c) / 1.6))
		for k in posts + 1:
			l.prism(a.lerp(c, float(k) / posts), a.lerp(c, float(k) / posts) + Vector3.UP * 1.0, 0.07, 0.07, 5, OAK_DARK)
		b.collider((a + c) * 0.5 + Vector3.UP * 0.5, Vector3(a.distance_to(c), 1.0, 0.16))
	# The horn: a coil of brass longer than a man, its mouth out over the neck.
	var h := RodamonLand.HORN - Vector3(0, F, 0)
	var p := MapAstra.bend(h + Vector3(0.1, 0.9, 1.7), h + Vector3(0.5, -0.1, -2.6), h + Vector3(0.3, 2.9, -4.8), 10)
	for k in p.size() - 1:
		l.prism(p[k], p[k + 1], lerpf(0.1, 0.56, k / 10.0), lerpf(0.1, 0.56, (k + 1) / 10.0), 10, BRASS.darkened(0.12 * (k % 2)))
		if k % 3 == 1:
			l.prism(p[k], (p[k] as Vector3).lerp(p[k + 1], 0.3), lerpf(0.16, 0.66, k / 10.0), lerpf(0.16, 0.66, k / 10.0), 10, BRASS_DARK)
	l.prism(p[-1], p[-1] + (p[-1] - p[-2]).normalized() * 0.9, 0.56, 1.3, 12, BRASS)
	for at: Vector3 in [h + Vector3(0.12, 0, 0.7), h + Vector3(0.3, 0, -1.6)]:
		l.prism(at, at + Vector3.UP * 0.75, 0.14, 0.1, 6, OAK_DARK)
	b.collider(h + Vector3(0.3, 0.6, -0.8), Vector3(0.9, 1.2, 3.0))
	# The gong, in a frame of oak, a face on it: the beast's own.
	var g := RodamonLand.GONG - Vector3(0, F, 0)
	for x: float in [-1.35, 1.35]:
		l.prism(g + Vector3(x, 0, -0.5), g + Vector3(x, 3.1, -0.5), 0.16, 0.13, 6, OAK_DARK)
		l.prism(g + Vector3(x, 0, -0.5), g + Vector3(x * 1.5, 0, -0.5), 0.12, 0.12, 5, OAK_DARK)
	l.box(g + Vector3(0, 3.05, -0.5), Vector3(3.3, 0.24, 0.26), OAK)
	for x: float in [-0.7, 0.7]:
		l.prism(g + Vector3(x, 3.0, -0.5), g + Vector3(x * 0.8, 2.55, -0.5), 0.03, 0.03, 4, IRON)
	l.prism(g + Vector3(0, 1.55, -0.56), g + Vector3(0, 1.55, -0.44), 1.12, 1.12, 20, BRASS)
	l.prism(g + Vector3(0, 1.55, -0.45), g + Vector3(0, 1.55, -0.38), 0.86, 0.8, 18, BRASS_DARK)
	l.ovoid(g + Vector3(0, 1.55, -0.36), Vector3(0.36, 0.36, 0.16), BRASS, BRASS_DARK, 4, 10)
	for s: float in [-1.0, 1.0]:
		MapAstra.rib(l, MapAstra.bend(g + Vector3(s * 0.3, 1.8, -0.34), g + Vector3(s * 0.9, 1.95, -0.34), g + Vector3(s * 0.72, 1.35, -0.34), 6), 0.07, 0.03, BRASS, Color(0, 0, 0, 0), 5)
	l.prism(g + Vector3(1.6, 0, 0.1), g + Vector3(1.35, 1.5, -0.2), 0.05, 0.05, 5, OAK)
	l.ovoid(g + Vector3(1.33, 1.6, -0.22), Vector3(0.17, 0.2, 0.17), CLOTHS[0], CLOTHS[0].darkened(0.3), 4, 8)
	b.collider(g + Vector3(0, 1.5, -0.5), Vector3(3.2, 3.0, 0.4))
	# The trough: half a hollowed trunk.
	var t := RodamonLand.TROUGH - Vector3(0, F, 0)
	l.box(t + Vector3(0, 0.32, 0), Vector3(2.5, 0.34, 1.0), OAK_DARK)
	for s: float in [-1.0, 1.0]:
		l.box(t + Vector3(0, 0.6, s * 0.46), Vector3(2.6, 0.5, 0.14), OAK)
		l.box(t + Vector3(s * 1.24, 0.6, 0), Vector3(0.14, 0.5, 0.96), OAK)
		l.prism(t + Vector3(s * 0.9, 0, 0), t + Vector3(s * 0.9, 0.2, 0), 0.2, 0.2, 6, OAK_DARK)
	for k in 9:
		l.ovoid(t + Vector3(-1.0 + k * 0.25, 0.6, 0.2 * sin(k * 2.1)), Vector3(0.24, 0.16, 0.24), THATCH.lightened(0.08 * (k % 3)), THATCH_DARK, 3, 6)
	b.collider(t + Vector3(0, 0.45, 0), Vector3(2.7, 0.9, 1.1))
	_keep(b, l)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(4.2, F, -16.0))
	b.stairs(8.8, TOP, 2.4, OAK, Grain.PLAIN)
	b.xf = Transform3D(Basis.IDENTITY, Vector3(0, RodamonLand.TOP, 0))
	for x: float in [-5.9, 5.9]:
		var c := b.cell()
		c.prism(Vector3(x, 0, -26.0), Vector3(x, 2.7, -26.0), 0.08, 0.06, 6, OAK_DARK)
		_hung_lamp(b, Vector3(x, 2.4, -26.4))
	b.xf = Transform3D.IDENTITY


func _town(b: MapBuilder) -> void:
	var F := RodamonLand.FLOOR
	for s: Array in [[-10.2, 17.6, 1.4], [10.3, 13.4, -1.62], [-11.2, -9.4, 1.72], [11.2, -7.6, -1.52], [-7.6, -20.4, 0.5]]:
		b.xf = Transform3D(Basis(Vector3.UP, s[2]), Vector3(s[0], F, s[1]))
		_barraca(b)
	b.xf = Transform3D(Basis(Vector3.UP, -0.5), Vector3(-3.4, F, 25.2))
	b.windmill()
	for s: Array in [[-4.6, -7.0], [4.8, -8.2], [-4.4, -11.6], [4.9, -12.6], [7.2, 6.4], [-6.8, 7.6], [5.2, 20.6], [13.0, 20.0], [-13.6, 9.6]]:
		_orange(b, Vector3(s[0], F, s[1]))
	for s: Array in [[6.7, 2.6], [-6.7, 2.2], [0.2, -15.0], [4.2, 15.6], [-14.2, 3.6], [14.2, 6.0], [2.8, 29.6]]:
		b.xf = Transform3D(Basis.IDENTITY, Vector3(s[0], F, s[1]))
		b.torch()
	for at in RodamonLand.STACKS:
		_stack(b, at)
	b.xf = Transform3D(Basis(Vector3.UP, 0.3), Vector3(-9.4, F, 3.6))
	b.stall(CLOTHS[0])
	b.xf = Transform3D(Basis(Vector3.UP, 2.7), Vector3(9.8, F, 1.0))
	b.stall(CLOTHS[2])
	b.xf = Transform3D(Basis(Vector3.UP, 0.2), Vector3(-3.2, F, 16.6))
	b.small_well()
	b.xf = Transform3D(Basis(Vector3.UP, 2.2), Vector3(7.6, F, 27.4))
	b.cart()
	b.xf = Transform3D.IDENTITY
	# Lines of washing across the street.
	var l := _put(b, Transform3D(Basis.IDENTITY, Vector3(0, F, 0)))
	for s: Array in [[Vector3(-7.4, 4.5, 14.6), Vector3(8.2, 4.7, 11.4)], [Vector3(-8.6, 4.6, -8.0), Vector3(8.4, 4.8, -5.6)], [Vector3(-6.0, 4.4, -17.6), Vector3(3.0, 5.4, -24.4)]]:
		var pts := MapAstra.bend(s[0], ((s[0] as Vector3) + (s[1] as Vector3)) * 0.5 + Vector3.DOWN * 1.7, s[1], 11)
		for q in pts.size() - 1:
			l.prism(pts[q], pts[q + 1], 0.025, 0.025, 4, OAK_DARK)
			if q in [2, 3, 5, 7, 8]:
				var turn := atan2(-((pts[q + 1] as Vector3).z - (pts[q] as Vector3).z), (pts[q + 1] as Vector3).x - (pts[q] as Vector3).x)
				l.box((pts[q] as Vector3) + Vector3(0, -0.5, 0), Vector3(0.85, 0.95, 0.04), CLOTHS[q % 4].lightened(0.05), Vector3(0, rad_to_deg(turn), 0))
	_keep(b, l)
	b.xf = Transform3D.IDENTITY


## Fodder: a stook of hay as tall as two men, a fork in it, bales at its foot ready to be carried.
func _stack(b: MapBuilder, at: Vector3) -> void:
	b.xf = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), at)
	var l := b.cell()
	l.prism(Vector3(0, -0.1, 0), Vector3(0, 1.7, 0), 1.75, 1.95, 11, THATCH)
	l.prism(Vector3(0, 1.7, 0), Vector3(0, 3.6, 0), 2.0, 0.22, 11, THATCH.lightened(0.07))
	l.prism(Vector3(0, 3.4, 0), Vector3(0, 4.1, 0), 0.07, 0.05, 5, OAK_DARK)
	for k in 16:
		var a := k * 2.4
		l.prism(Vector3(sin(a) * 1.85, 0.3 + (k % 5) * 0.32, cos(a) * 1.85), Vector3(sin(a + 0.1) * 2.2, 0.05 + (k % 5) * 0.32, cos(a + 0.1) * 2.2), 0.06, 0.0, 3, THATCH_DARK.lightened(0.2))
	l.prism(Vector3(1.9, 0.0, 0.8), Vector3(1.2, 2.5, 0.5), 0.05, 0.05, 5, OAK)
	b.solid(Vector3(0, 1.3, 0), Vector3(3.2, 2.6, 3.2))
	for s: Array in [[2.5, -0.9, 0.3], [-2.4, 0.6, 1.2], [0.4, 2.6, 0.7]]:
		l.box(Vector3(s[0], 0.32, s[1]), Vector3(1.05, 0.62, 0.66), THATCH.lightened(0.05), Vector3(0, rad_to_deg(s[2]), 0))
		for x: float in [-0.25, 0.25]:
			l.box(Vector3(s[0], 0.32, s[1]), Vector3(0.05, 0.65, 0.69), OAK_DARK, Vector3(0, rad_to_deg(s[2] + x * 0.05), 0))
	b.xf = Transform3D.IDENTITY


## A barraca of the Valencian fields: white walls, a steep roof of thatch to the ground, a small cross.
func _barraca(b: MapBuilder) -> void:
	var l := b.mesh()
	const W := 5.0
	const L := 7.0
	const H := 2.3
	const R := 6.0
	l.box(Vector3(0, H * 0.5, 0), Vector3(W, H, L), PLASTER)
	b.solid(Vector3(0, H * 0.5, 0), Vector3(W, H, L))
	for s: float in [-1.0, 1.0]:
		l.gable(Vector3(-W * 0.5, H, s * L * 0.5), Vector3(W * 0.5, H, s * L * 0.5), Vector3(0, R - 0.25, s * L * 0.5), PLASTER.darkened(0.04))
		var rows := 5
		for k in rows:
			var t0 := float(k) / rows
			var t1 := float(k + 1) / rows
			var a := Vector3(s * (W * 0.5 + 0.55) * (1.0 - t0), lerpf(H - 0.55, R, t0) + 0.12, 0)
			var c := Vector3(s * (W * 0.5 + 0.55) * (1.0 - t1), lerpf(H - 0.55, R, t1) + 0.02, 0)
			var mid := (a + c) * 0.5
			var way := (c - a).normalized()
			l.turned_box(mid, Vector3(a.distance_to(c) + 0.12, 0.34, L + 0.9 - 0.05 * (k % 2)), THATCH.lerp(THATCH_DARK, 0.5 * (k % 2) + _rng.randf() * 0.2), Basis(way, way.cross(Vector3.BACK).normalized() * -1.0, Vector3.BACK))
	l.prism(Vector3(0, R + 0.1, -L * 0.5 - 0.5), Vector3(0, R + 0.1, L * 0.5 + 0.5), 0.26, 0.26, 6, THATCH_DARK)
	var z := L * 0.5
	l.box(Vector3(0, 1.0, z + 0.02), Vector3(1.05, 2.0, 0.12), TILE)
	l.box(Vector3(0, 2.1, z + 0.05), Vector3(1.4, 0.18, 0.16), OAK)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 1.55, 1.35, z + 0.03), Vector3(0.62, 0.7, 0.1), Color(1.0, 0.72, 0.34))
		l.box(Vector3(s * 1.55, 0.9, z + 0.14), Vector3(0.8, 0.18, 0.24), OAK)
		l.ovoid(Vector3(s * 1.55, 1.08, z + 0.18), Vector3(0.34, 0.16, 0.14), Color(0.62, 0.22, 0.14), Color(0.2, 0.3, 0.12), 3, 6)
	l.box(Vector3(0, R + 0.75, z), Vector3(0.09, 1.0, 0.09), OAK_DARK)
	l.box(Vector3(0, R + 0.95, z), Vector3(0.5, 0.09, 0.09), OAK_DARK)
	b.add(l)
	b.w.add_lamp(b.xf * Vector3(0, 2.2, z + 1.2), LAMP, 2.0, 7.0, 1.3)


func _orange(b: MapBuilder, at: Vector3) -> void:
	b.xf = Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), at)
	var l := b.cell()
	l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.8, 0), 0.62, 0.78, 9, Color(0.52, 0.27, 0.16))
	l.prism(Vector3(0, 0.76, 0), Vector3(0, 0.88, 0), 0.84, 0.84, 9, Color(0.6, 0.33, 0.2))
	l.prism(Vector3(0, 0.8, 0), Vector3(0, 2.0, 0), 0.12, 0.09, 6, OAK)
	l.ovoid(Vector3(0, 2.7, 0), Vector3(1.15, 1.05, 1.15), Color(0.17, 0.3, 0.1), Color(0.08, 0.16, 0.07), 5, 9)
	for k in 11:
		var a := k * 2.4
		var y := -0.55 + k * 0.11
		var r := sqrt(maxf(0.0, 1.0 - y * y)) * 1.12
		l.ovoid(Vector3(sin(a) * r, 2.7 + y, cos(a) * r), Vector3.ONE * 0.15, Color(0.95, 0.5, 0.1), Color(0.75, 0.32, 0.06), 3, 6)
	b.solid(Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 1.1))


## Crates, as Gelmar's, and no snow on them.
func _crates(b: MapBuilder) -> void:
	var l := b.mesh()
	for c: Array in [[Vector3(0, 0.55, 0), 1.1, 0.1], [Vector3(1.25, 0.45, 0.2), 0.9, -0.3], [Vector3(0.25, 1.45, 0.05), 0.75, 0.5], [Vector3(-1.1, 0.4, -0.2), 0.8, 0.25]]:
		var s := Vector3.ONE * (c[1] as float)
		l.turned_box(c[0], s, OAK, Basis(Vector3.UP, c[2]))
		l.turned_box(c[0], s * Vector3(1.03, 0.14, 1.03), BRASS_DARK, Basis(Vector3.UP, c[2]))
	b.add(l)
	b.solid(Vector3(0.05, 0.6, 0), Vector3(3.2, 1.2, 1.3))
