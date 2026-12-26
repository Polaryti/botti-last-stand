@tool
class_name MapTitella
extends MapPiece
## Titella (docs/TITELLA.md): an opera house whose roof fell in on the night of its last play. Everything is where
## TitellaLand says. What moves in it (the great cross, the footlights, the lamps of the scene) is PuppetNight's.

const PLASTER := Color(0.5, 0.44, 0.38)
const PLASTER_DARK := Color(0.29, 0.25, 0.23)
const BRICK := Color(0.33, 0.2, 0.17)
const GILT := Color(0.78, 0.56, 0.2)
const GILT_DARK := Color(0.44, 0.29, 0.1)
const VELVET := Color(0.5, 0.05, 0.08)
const VELVET_DARK := Color(0.27, 0.02, 0.05)
const OAK := Color(0.36, 0.23, 0.14)
const OAK_DARK := Color(0.2, 0.12, 0.08)
const PALE_WOOD := Color(0.72, 0.55, 0.37)
const IRON := Color(0.16, 0.16, 0.19)
const LAMP := Color(1.0, 0.72, 0.36)

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	on_ground = false


func shapes_land() -> bool:
	return true


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = TitellaLand.height
	t.paint = TitellaLand.colour


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 51215
	for n in 4:
		w.start_spots.append(TitellaLand.start(n))
	for at: Vector3 in [Vector3(-24, 0, -13), Vector3(24, 0, -13), Vector3(-20, 0, -28), Vector3(20, 0, -28), Vector3(0, 0, 0.5), Vector3(-14.7, 0, 12), Vector3(14.7, 0, 12),
			Vector3(-23, 0, 18), Vector3(23, 0, 18), Vector3(-10, 0, 27), Vector3(10, 0, 27), Vector3(-22, 0, 35), Vector3(22, 0, 35), Vector3(0, 0, 22.4)]:
		w.loot_spots.append(Vector3(at.x, w.ground_at(at), at.z))
		w.pois.append(Vector3(at.x, w.ground_at(at), at.z))
	_shell(b)
	_floors(b)
	_arch(b)
	_stage(b)
	_pit(b)
	_stalls(b)
	for side: float in [-1.0, 1.0]:
		_gallery(b, side)
	_back_wall(b)
	_foyer(b)
	_workshop(b)
	_wardrobe(b)
	_garden(b)


# --- Helpers ------------------------------------------------------------------------------------------------

func _put(b: MapBuilder, frame := Transform3D.IDENTITY) -> LowPoly:
	b.xf = frame
	return b.mesh()


func _keep(b: MapBuilder, l: LowPoly) -> void:
	b.add(l)
	b.xf = Transform3D.IDENTITY


func _lamp(b: MapBuilder, at: Vector3, energy := 2.2, reach := 9.0, tone := LAMP) -> void:
	b.w.add_lamp(at, tone, energy, reach, 1.3)
	b.w.add_glow(at, tone, 1.3, 70.0)


func _bulb(b: MapBuilder, at: Vector3, r := 0.14) -> void:
	var g := LowPoly.new()
	g.ovoid(at, Vector3(r, r * 1.25, r), LAMP, LAMP, 4, 7)
	b.shine(g)


## A cloth hanging in folds from a to c, `drop` long, its foot swung `out`.
static func drape(l: LowPoly, a: Vector3, c: Vector3, drop: float, folds: int, depth: float, tone: Color, ragged := 0.0, out := Vector3.ZERO) -> void:
	var along := (c - a) / folds
	var front := along.cross(Vector3.UP).normalized()
	for k in folds:
		var p := a + along * k
		var q := p + along
		var m := (p + q) * 0.5 + front * depth
		var low := Vector3.DOWN * (drop - ragged * absf(sin(k * 2.3))) + out
		var next := Vector3.DOWN * (drop - ragged * absf(sin((k + 1) * 2.3))) + out
		for turn: Array in [[p, m, tone, low, (low + next) * 0.5], [m, q, tone.darkened(0.28), (low + next) * 0.5, next]]:
			var u: Vector3 = turn[0]
			var v: Vector3 = turn[1]
			for flip in 2: # seen from both sides
				if flip == 0:
					l.leaf(u, v, v + (turn[4] as Vector3), turn[2])
					l.leaf(u, v + (turn[4] as Vector3), u + (turn[3] as Vector3), turn[2])
				else:
					l.leaf(v, u, v + (turn[4] as Vector3), (turn[2] as Color).darkened(0.2))
					l.leaf(v + (turn[4] as Vector3), u, u + (turn[3] as Vector3), (turn[2] as Color).darkened(0.2))


## A straight wall along x or z, its top fallen away unevenly; `gaps` along it: [from, to, how high]. `fine`: the
## house's own face, with a dado, pilasters, a cornice and painted panels; else bare brick.
func _wall(b: MapBuilder, a: Vector3, c: Vector3, foot: float, tall: float, thick: float, gaps: Array, tone: Color, ruin := 2.0, fine := false) -> void:
	var along := (c - a).normalized()
	var long := a.distance_to(c)
	var l := _put(b, Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), Vector3(a.x, 0, a.z)))
	l.stuff = Grain.PLASTER if fine else Grain.BRICK
	var cursor := 0.0
	var spans: Array[Vector2] = []
	for g: Array in gaps:
		spans.append(Vector2(cursor, g[0]))
		cursor = g[1]
	spans.append(Vector2(cursor, long))
	var broken := 0.0
	for s in spans:
		var wide := s.y - s.x
		if wide < 0.05:
			continue
		b.solid(Vector3((s.x + s.y) * 0.5, (foot + tall) * 0.5, 0), Vector3(wide, tall - foot, thick))
		# Course by course at the top: how much has come away goes up and down along it, and never in even steps.
		var piers := maxi(1, roundi(wide / 1.3))
		var each := wide / piers
		for k in piers:
			var x := s.x + each * (k + 0.5)
			broken = clampf(broken + _rng.randf_range(-0.5, 0.5) * ruin * 0.42, -0.45 * ruin, 0.55 * ruin)
			var top := tall + broken + ruin * 0.5 * sin(x * 0.23 + a.x)
			l.box(Vector3(x, (foot + top) * 0.5, 0), Vector3(each + 0.01, top - foot, thick), tone)
			if ruin > 0.5 and _rng.randf() < 0.7:
				l.box(Vector3(x + _rng.randf_range(-0.3, 0.3), top + 0.12, _rng.randf_range(-0.15, 0.15) * thick), Vector3(_rng.randf_range(0.4, 0.9), _rng.randf_range(0.25, 0.5), thick * 0.8), tone.darkened(0.12), Vector3(_rng.randf_range(-6, 6), _rng.randf_range(-14, 14), _rng.randf_range(-9, 9)))
		if fine:
			_dress(l, s, foot, tall, thick)
	l.stuff = Grain.PLASTER if fine else Grain.BRICK
	for g: Array in gaps:
		var mid := (float(g[0]) + float(g[1])) * 0.5
		var wide := float(g[1]) - float(g[0])
		var high := foot + float(g[2])
		l.box(Vector3(mid, (high + tall) * 0.5, 0), Vector3(wide, tall - high, thick), tone)
		b.collider(Vector3(mid, (high + tall) * 0.5, 0), Vector3(wide, tall - high, thick))
	l.stuff = Grain.NONE
	for g: Array in gaps:
		var mid := (float(g[0]) + float(g[1])) * 0.5
		var wide := float(g[1]) - float(g[0])
		var high := foot + float(g[2])
		for side: float in [-1.0, 1.0]:
			for x: float in [float(g[0]), float(g[1])]:
				l.box(Vector3(x, (foot + high) * 0.5, side * thick * 0.52), Vector3(0.34, high - foot, 0.16), GILT_DARK)
			l.box(Vector3(mid, high + 0.14, side * thick * 0.54), Vector3(wide + 0.7, 0.32, 0.2), GILT)
			l.ovoid(Vector3(mid, high + 0.62, side * thick * 0.56), Vector3(0.5, 0.42, 0.12), GILT, GILT_DARK, 5, 10)
	l.stuff = Grain.PLAIN
	_keep(b, l)


## What the plaster is modelled with, on both faces: from the floor up, a dado, pilasters, panels between them with a
## faded garland or a mask, and a cornice, with pieces of it gone.
func _dress(l: LowPoly, s: Vector2, foot: float, tall: float, thick: float) -> void:
	var wide := s.y - s.x
	if wide < 1.5:
		return
	s = Vector2(s.x + 0.03, s.y - 0.03) # (a hair short of the wall's ends, or the two faces flicker)
	wide -= 0.06
	var bays := maxi(1, roundi(wide / 3.6))
	var each := wide / bays
	for face: float in [-1.0, 1.0]:
		var z := face * thick * 0.5
		l.stuff = Grain.PLASTER
		l.box(Vector3((s.x + s.y) * 0.5, foot + 0.55, z), Vector3(wide, 1.1, 0.16), Color(0.27, 0.12, 0.12))
		l.stuff = Grain.NONE
		l.box(Vector3((s.x + s.y) * 0.5, foot + 1.14, z), Vector3(wide, 0.12, 0.26), GILT_DARK)
		for k in bays + 1:
			var x := s.x + each * k
			x = clampf(x, s.x + 0.25, s.y - 0.25)
			l.stuff = Grain.PLASTER
			l.box(Vector3(x, (foot + 1.2 + tall - 1.7) * 0.5, z), Vector3(0.5, tall - foot - 2.9, 0.24), PLASTER.lightened(0.14))
			l.stuff = Grain.NONE
			l.box(Vector3(x, tall - 1.6, z), Vector3(0.74, 0.34, 0.4), GILT)
			l.box(Vector3(x, foot + 1.42, z), Vector3(0.68, 0.3, 0.34), GILT_DARK)
		for k in bays:
			var x := s.x + each * (k + 0.5)
			l.stuff = Grain.PLASTER
			if (k * 5 + int(s.x)) % 4 != 1: # (some of it has fallen)
				l.box(Vector3(x, tall - 1.2, z), Vector3(each, 0.42, 0.52), PLASTER.lightened(0.08))
				l.box(Vector3(x, tall - 0.92, z), Vector3(each, 0.18, 0.7), PLASTER.lightened(0.16))
			var low := foot + 1.75
			var high := tall - 2.2
			if high - low < 1.4 or each < 2.2:
				continue
			var half := each * 0.5 - 0.62
			var hue: Color = [Color(0.34, 0.1, 0.12), Color(0.12, 0.2, 0.24), Color(0.3, 0.24, 0.12)][(k + int(face + 1.0) + int(absf(s.x))) % 3]
			l.box(Vector3(x, (low + high) * 0.5, z + face * 0.02), Vector3(half * 2.0, high - low, 0.08), hue)
			l.stuff = Grain.NONE
			for e: float in [-1.0, 1.0]:
				l.box(Vector3(x + e * half, (low + high) * 0.5, z + face * 0.05), Vector3(0.09, high - low + 0.09, 0.1), GILT_DARK)
				l.box(Vector3(x, low if e < 0.0 else high, z + face * 0.05), Vector3(half * 2.0, 0.09, 0.1), GILT_DARK)
			var mid := Vector3(x, (low + high) * 0.5, z + face * 0.1)
			if k % 2 == 0: # a lyre
				for e: float in [-1.0, 1.0]:
					var was := mid + Vector3(e * 0.12, -0.6, 0)
					for q in 5:
						var u := (q + 1) / 5.0
						var next := mid + Vector3(e * (0.12 + 0.34 * sin(u * PI * 0.8)), -0.6 + 1.15 * u, 0)
						l.prism(was, next, 0.055, 0.05, 5, GILT)
						was = next
				for q in 4:
					l.box(mid + Vector3(-0.12 + q * 0.08, -0.02, 0), Vector3(0.016, 0.95, 0.02), GILT_DARK)
				l.box(mid + Vector3(0, 0.45, 0), Vector3(0.72, 0.06, 0.06), GILT)
				l.box(mid + Vector3(0, -0.62, 0), Vector3(0.44, 0.12, 0.09), GILT)
			else: # a sun
				l.ovoid(mid, Vector3(0.26, 0.26, 0.07), GILT, GILT_DARK, 5, 10)
				for q in 12:
					var a := TAU * q / 12.0
					l.box(mid + Vector3(sin(a), cos(a), 0) * 0.46, Vector3(0.05, 0.24, 0.04), GILT_DARK, Vector3(0, 0, -rad_to_deg(a)))
	l.stuff = Grain.PLASTER


## A floor laid over the ground, following it: boards, tiles in a check, or a carpet.
func _floor(b: MapBuilder, r: Rect2, cell: float, tone: Color, kind: int, check := Color.TRANSPARENT) -> void:
	var l := _put(b)
	l.stuff = kind
	var nx := maxi(1, roundi(r.size.x / cell))
	var nz := maxi(1, roundi(r.size.y / cell))
	for i in nx:
		for k in nz:
			var p: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var at := Vector3(r.position.x + r.size.x * (i + c.x) / nx, 0, r.position.y + r.size.y * (k + c.y) / nz)
				at.y = float(b.w.ground_at(at)) + (0.035 if r.size.x > 0.5 else 0.05)
				p.append(at)
			var worn := 0.5 + 0.5 * sin(i * 12.9898 + k * 78.233)
			var col := check if check.a > 0.0 and (i + k) % 2 == 1 else tone
			col = col.darkened(0.16 * worn)
			if kind == Grain.STONE and worn > 0.93:
				continue # a tile gone
			l.leaf(p[0], p[2], p[1], col)
			l.leaf(p[0], p[3], p[2], col)
	l.stuff = Grain.PLAIN
	_keep(b, l)


# --- The shell ----------------------------------------------------------------------------------------------

func _floors(b: MapBuilder) -> void:
	const PLANK := Color(0.3, 0.19, 0.12)
	const CARPET := Color(0.36, 0.05, 0.08)
	for side: float in [-1.0, 1.0]:
		var x0 := -30.0 if side < 0.0 else 17.4
		_floor(b, Rect2(x0, -32.0, 12.6, 26.0), 2.1, PLANK.lerp(PLASTER_DARK, 0.25), Grain.BOARDS) # the wings
		_floor(b, Rect2(18.0 if side > 0.0 else -30.0, -6.0, 12.0, 30.0), 1.0, CARPET.darkened(0.1), Grain.NONE) # the galleries
		_floor(b, Rect2(1.8 if side > 0.0 else -13.8, 2.0, 12.0, 22.0), 2.0, PLANK, Grain.BOARDS)
		_floor(b, Rect2(13.8 if side > 0.0 else -16.3, 0.0, 2.5, 24.0), 1.0, CARPET, Grain.NONE)
	_floor(b, Rect2(-1.8, 2.0, 3.6, 22.0), 1.0, CARPET.lightened(0.05), Grain.NONE)
	for side: float in [-1.0, 1.0]: # its border
		_floor(b, Rect2(side * 1.6 - 0.09, 2.0, 0.18, 22.0), 1.0, GILT_DARK, Grain.NONE)
	_floor(b, Rect2(-14.0, -1.0, 28.0, 3.0), 1.0, CARPET, Grain.NONE)
	_floor(b, Rect2(-14.0, -6.0, 28.0, 5.0), 1.0, PLANK.darkened(0.25), Grain.BOARDS) # the pit
	_floor(b, Rect2(-30.0, 24.0, 60.0, 16.0), 2.0, Color(0.56, 0.52, 0.47), Grain.STONE, Color(0.17, 0.14, 0.16))



func _shell(b: MapBuilder) -> void:
	var x := TitellaLand.HALF.x + 0.6
	var z := TitellaLand.HALF.y + 0.6
	_wall(b, Vector3(-x, 0, TitellaLand.BACK - 0.6), Vector3(x, 0, TitellaLand.BACK - 0.6), -0.6, 15.0, 1.2, [], BRICK, 3.0)
	_wall(b, Vector3(x, 0, z), Vector3(-x, 0, z), TitellaLand.FOYER, 10.5, 1.2, [], PLASTER_DARK, 2.0, true)
	for side: float in [-1.0, 1.0]:
		_wall(b, Vector3(side * x, 0, TitellaLand.BACK), Vector3(side * x, 0, z), -0.6, 12.0, 1.2, [], BRICK if side < 0.0 else BRICK.lerp(PLASTER_DARK, 0.3), 3.0)
		# Tall windows with nothing left in them but the moon.
		var l := _put(b)
		for k in 6:
			var at := Vector3(side * (TitellaLand.HALF.x - 0.02), 7.6, -26.0 + k * 11.5)
			l.box(at, Vector3(0.12, 4.2, 2.2), Color(0.16, 0.2, 0.3))
			for q: float in [-1.0, 1.0]:
				l.box(at + Vector3(0, 0, q * 1.2), Vector3(0.3, 4.8, 0.24), PLASTER)
			l.box(at + Vector3(0, 2.5, 0), Vector3(0.36, 0.3, 3.0), PLASTER)
			l.box(at + Vector3(0, -2.3, 0), Vector3(0.42, 0.24, 2.9), PLASTER)
			l.box(at, Vector3(0.16, 4.2, 0.08), IRON)
			for q in 3:
				l.box(at + Vector3(0, -1.4 + q * 1.4, 0), Vector3(0.16, 0.08, 2.2), IRON)
		_keep(b, l)
	# What is left of the roof: a few of its great beams, broken off.
	var l := _put(b)
	for k: Array in [[-27.0, -9.0, 9.0, -1.0], [14.0, -11.0, 5.0, 1.0], [27.0, -12.0, 13.0, 1.0], [36.0, -13.0, 2.0, -1.0]]:
		var from := Vector3(float(k[3]) * TitellaLand.HALF.x, 13.0, k[0])
		var to := Vector3(float(k[3]) * TitellaLand.HALF.x * 0.35, 15.6 + sin(float(k[0])) * 0.8, float(k[0]) + 1.5)
		l.prism(from, to, 0.42, 0.34, 4, OAK_DARK)
		for q in 4:
			var at := from.lerp(to, 0.2 + q * 0.2)
			l.prism(at, at + Vector3(0, -1.1 - 0.4 * (q % 2), 0.2), 0.09, 0.03, 4, OAK_DARK)
	_keep(b, l)


## The great arch the stage is seen through, its curtain torn, the two masks over it.
func _arch(b: MapBuilder) -> void:
	var z := TitellaLand.STAGE_TO
	const OPEN := 12.6 # half of the opening
	const TALL := 13.5
	# The wall it stands in, with a way through to the wings at each side.
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * OPEN, 0, z) if side > 0.0 else Vector3(-TitellaLand.HALF.x, 0, z)
		var to := Vector3(TitellaLand.HALF.x, 0, z) if side > 0.0 else Vector3(-OPEN, 0, z)
		var gap: Array = [14.6 - OPEN, 17.8 - OPEN, 3.6] if side > 0.0 else [TitellaLand.HALF.x - 17.8, TitellaLand.HALF.x - 14.6, 3.6]
		_wall(b, from, to, 0.0, 12.0, 1.0, [gap], PLASTER, 2.0, true)
	var l := _put(b, Transform3D(Basis.IDENTITY, Vector3(0, 0, z)))
	for side: float in [-1.0, 1.0]:
		var x := side * (OPEN - 0.1)
		l.box(Vector3(x, 1.0, 0.3), Vector3(2.0, 2.0, 1.9), GILT_DARK)
		l.prism(Vector3(x, 2.0, 0.3), Vector3(x, TALL - 2.2, 0.3), 0.78, 0.66, 12, PLASTER.lightened(0.16))
		for k in 10: # flutes, and a vine of gilt winding up it
			var a := TAU * k / 10.0
			l.prism(Vector3(x + cos(a) * 0.74, 2.2, 0.3 + sin(a) * 0.74), Vector3(x + cos(a) * 0.65, TALL - 2.4, 0.3 + sin(a) * 0.65), 0.07, 0.06, 4, GILT_DARK)
		for k in 22:
			var a := k * 0.75
			var y := 2.4 + k * 0.4
			l.ovoid(Vector3(x + cos(a) * 0.82, y, 0.3 + sin(a) * 0.82), Vector3(0.2, 0.14, 0.2), GILT, GILT_DARK, 3, 5)
		l.box(Vector3(x, TALL - 1.9, 0.3), Vector3(2.1, 0.6, 1.9), GILT)
		b.solid(Vector3(x, TALL * 0.5, 0.3), Vector3(1.9, TALL, 1.7))
	# The arch itself: a band of plaster between two ribs of gilt, a boss on every stone; a stretch of it is gone.
	const STONES := 26
	for k in STONES:
		var a0 := PI * k / STONES
		var a1 := PI * (k + 1) / STONES
		if k in [17, 18]:
			continue # fallen
		var on := func(a: float, out: float, deep: float) -> Vector3:
			return Vector3(-cos(a) * (OPEN - 0.1 + out), TALL - 1.7 + sin(a) * (4.6 + out), 0.25 + deep)
		l.stuff = Grain.PLASTER
		l.prism(on.call(a0, 0.0, 0.0), on.call(a1 + 0.012, 0.0, 0.0), 1.05, 1.05, 6, PLASTER.lightened(0.1) if k % 2 == 0 else PLASTER)
		l.stuff = Grain.NONE
		l.prism(on.call(a0, -0.85, 0.55), on.call(a1 + 0.01, -0.85, 0.55), 0.24, 0.24, 7, GILT)
		l.prism(on.call(a0, 0.9, 0.5), on.call(a1 + 0.01, 0.9, 0.5), 0.3, 0.3, 7, GILT_DARK)
		l.ovoid(on.call((a0 + a1) * 0.5, 0.0, 0.98), Vector3(0.34, 0.34, 0.16), GILT, GILT_DARK, 4, 8)
	l.stuff = Grain.PLAIN
	b.collider(Vector3(0, TALL + 2.6, 0.2), Vector3(12.0, 1.2, 1.2))
	# Comedy and tragedy.
	for side: float in [-1.0, 1.0]:
		_mask(l, Vector3(side * 1.75, TALL + 3.1, 1.3), 1.75, side > 0.0)
	l.stuff = Grain.NONE
	for k in 9: # rays behind the two of them
		var a := -1.2 + k * 0.3
		l.box(Vector3(sin(a) * 2.9, TALL + 3.4 + cos(a) * 1.9, 0.7), Vector3(0.2, 1.9, 0.16), GILT if k % 2 == 0 else GILT_DARK, Vector3(0, 0, -rad_to_deg(a)))
	l.stuff = Grain.PLAIN
	_keep(b, l)
	# The curtain, drawn up at each side and torn in the middle.
	var cloth := _put(b)
	for side: float in [-1.0, 1.0]:
		drape(cloth, Vector3(side * 12.0, 13.2, z - 0.7), Vector3(side * 7.4, 13.8, z - 0.8), 9.2, 8, 0.34 * side, VELVET, 2.6, Vector3(side * 1.6, 0, 0))
		cloth.prism(Vector3(side * 11.6, 7.4, z - 0.5), Vector3(side * 8.8, 7.0, z - 0.5), 0.12, 0.12, 6, GILT)
	drape(cloth, Vector3(-11.0, 15.0, z - 0.4), Vector3(11.0, 15.0, z - 0.4), 2.6, 26, 0.3, VELVET_DARK, 0.9)
	for k in 14:
		cloth.prism(Vector3(-10.4 + k * 1.6, 12.4, z - 0.3), Vector3(-10.4 + k * 1.6, 11.8, z - 0.3), 0.1, 0.16, 5, GILT)
	_keep(b, cloth)
	for side: float in [-1.0, 1.0]:
		_lamp(b, Vector3(side * 11.2, 4.6, z + 1.6), 2.6, 11.0)
		_bulb(b, Vector3(side * 11.3, 4.6, z + 1.35), 0.2)


## A face of plaster as big as a door: laughing, or not.
static func _mask(l: LowPoly, at: Vector3, r: float, glad: bool) -> void:
	l.ovoid(at, Vector3(r * 0.82, r, r * 0.42), Color(0.78, 0.72, 0.6), PLASTER_DARK, 7, 12)
	for s: float in [-1.0, 1.0]:
		l.turned_box(at + Vector3(s * r * 0.34, r * 0.2, r * 0.36), Vector3(r * 0.36, r * 0.13, r * 0.16), Color(0.06, 0.04, 0.05), Basis(Vector3.BACK, (0.32 if glad else -0.42) * -s))
		l.turned_box(at + Vector3(s * r * 0.34, r * 0.42, r * 0.38), Vector3(r * 0.42, r * 0.07, r * 0.14), GILT, Basis(Vector3.BACK, (0.2 if glad else -0.5) * -s))
	l.prism(at + Vector3(0, r * 0.2, r * 0.4), at + Vector3(0, -r * 0.1, r * 0.56), r * 0.05, r * 0.11, 5, Color(0.7, 0.63, 0.52))
	for k in 7:
		var u := (k - 3) / 3.0
		var y := (u * u * 0.26 - 0.5) if glad else (-u * u * 0.26 - 0.32)
		l.box(at + Vector3(u * r * 0.42, y * r, r * (0.42 - absf(u) * 0.1)), Vector3(r * 0.17, r * 0.13, r * 0.12), Color(0.06, 0.04, 0.05))


# --- The stage ----------------------------------------------------------------------------------------------

func _stage(b: MapBuilder) -> void:
	var l := _put(b)
	var y := TitellaLand.STAGE
	# Boards, laid front to back.
	for k in 28:
		var x := -TitellaLand.STAGE_HALF + 0.5 + k
		var cut := -18.0 + 5.0 * sin(k * 1.9)
		for part: Array in [[TitellaLand.STAGE_FROM + 0.1, cut], [cut + 0.04, TitellaLand.STAGE_TO - 0.02]]:
			var long: float = float(part[1]) - float(part[0])
			l.box(Vector3(x, y + 0.02, (float(part[0]) + float(part[1])) * 0.5), Vector3(0.95, 0.05, long), PALE_WOOD.lerp(OAK, 0.35 + 0.35 * absf(sin(k * 3.7 + long))).darkened(0.12), Vector3.ZERO, Grain.BOARDS)
	# Its front, towards the pit, and the shell-shaped hoods of the footlights along the edge.
	l.box(Vector3(0, y * 0.5 - 0.55, TitellaLand.STAGE_TO + 0.08), Vector3(25.0, y + 1.1, 0.3), OAK_DARK)
	b.collider(Vector3(0, y * 0.5 - 0.55, TitellaLand.STAGE_TO + 0.05), Vector3(25.0, y + 1.0, 0.3))
	for k in 9:
		l.box(Vector3(-10.4 + k * 2.6, y * 0.5 - 0.4, TitellaLand.STAGE_TO + 0.26), Vector3(1.9, y + 0.4, 0.1), VELVET_DARK)
	l.box(Vector3(0, y + 0.03, TitellaLand.STAGE_TO - 0.02), Vector3(25.0, 0.16, 0.34), GILT_DARK)
	# A star painted where the play begins.
	for k in 8:
		var a := TAU * k / 8.0
		l.gable(TitellaLand.CALL + Vector3(sin(a), 0, cos(a)) * 3.4 + Vector3.UP * 0.055, TitellaLand.CALL + Vector3(sin(a + 0.39), 0, cos(a + 0.39)) * 1.3 + Vector3.UP * 0.055, TitellaLand.CALL + Vector3(sin(a - 0.39), 0, cos(a - 0.39)) * 1.3 + Vector3.UP * 0.055, Color(0.62, 0.5, 0.28))
	_keep(b, l)
	# Three painted scenes, still hanging: a wood, a sea, a city.
	_flat(b, Vector3(-6.6, y, -26.6), 0.12, 0)
	_flat(b, Vector3(6.2, y, -27.4), -0.1, 1)
	_flat(b, Vector3(0.0, y, -29.4), 0.0, 2)
	# The bars they hang from, high up, with the ropes and the bags of sand: somewhere for a Puppeteer to stand.
	var up := _put(b)
	for k in 4:
		var z := -28.0 + k * 6.0
		up.box(Vector3(0, 12.4, z), Vector3(27.0, 0.26, 0.5), OAK_DARK)
		b.collider(Vector3(0, 12.4, z), Vector3(27.0, 0.26, 0.9))
		for side: float in [-1.0, 1.0]:
			up.box(Vector3(side * 13.7, 6.4, z), Vector3(0.5, 12.4, 0.5), OAK_DARK)
			b.solid(Vector3(side * 13.7, 6.4, z), Vector3(0.6, 12.4, 0.6))
		for q in 5:
			var x := -10.0 + q * 5.0 + (k % 2) * 1.4
			up.prism(Vector3(x, 12.3, z), Vector3(x, 9.4 - (q + k) % 3, z), 0.03, 0.03, 4, Color(0.5, 0.42, 0.3))
			up.ovoid(Vector3(x, 9.0 - (q + k) % 3, z), Vector3(0.3, 0.46, 0.3), Color(0.44, 0.36, 0.25), Color(0.3, 0.24, 0.17), 4, 7)
	up.box(Vector3(0, 12.5, -19.0), Vector3(1.3, 0.12, 18.0), OAK)
	b.collider(Vector3(0, 12.5, -19.0), Vector3(1.4, 0.16, 18.0))
	_keep(b, up)


## A painted flat on its frame: a cloth with what it shows, a brace behind it.
func _flat(b: MapBuilder, at: Vector3, turn: float, scene: int) -> void:
	var l := _put(b, Transform3D(Basis(Vector3.UP, turn), at))
	var size := Vector3(6.4, 6.4, 0.12) if scene < 2 else Vector3(13.0, 7.6, 0.12)
	var sky: Color = [Color(0.2, 0.3, 0.34), Color(0.36, 0.42, 0.5), Color(0.42, 0.24, 0.26)][scene]
	l.box(Vector3(0, size.y * 0.5, 0), size, sky)
	var face := 0.08
	match scene:
		0:
			for k in 7:
				var x := -2.7 + k * 0.9
				l.box(Vector3(x, 1.6, face), Vector3(0.24, 3.2, 0.05), Color(0.13, 0.1, 0.09))
				l.ovoid(Vector3(x, 3.6 + (k % 3) * 0.7, face), Vector3(0.85, 0.9, 0.06), Color(0.12, 0.26, 0.17).lightened(0.05 * (k % 3)), Color(0.08, 0.17, 0.12), 5, 9)
			l.ovoid(Vector3(1.9, 5.4, face - 0.01), Vector3(0.5, 0.5, 0.05), Color(0.86, 0.82, 0.62), Color(0.86, 0.82, 0.62), 5, 12)
		1:
			for row in 5:
				for k in 8:
					l.ovoid(Vector3(-2.9 + k * 0.84 + (row % 2) * 0.4, 0.5 + row * 0.62, face + 0.02 * (5 - row)), Vector3(0.5, 0.36, 0.05), Color(0.1, 0.28, 0.42).lightened(0.07 * row), Color(0.08, 0.2, 0.32), 4, 8)
			l.gable(Vector3(-0.9, 3.6, face), Vector3(1.2, 3.6, face), Vector3(0.2, 5.6, face), Color(0.82, 0.76, 0.64))
			l.box(Vector3(0.1, 3.4, face), Vector3(2.4, 0.36, 0.06), Color(0.3, 0.16, 0.1))
		2:
			for k in 11:
				var x := -5.6 + k * 1.12
				var tall := 2.6 + 1.8 * absf(sin(k * 2.1))
				l.box(Vector3(x, tall * 0.5, face), Vector3(1.0, tall, 0.05), Color(0.2, 0.13, 0.2).lightened(0.05 * (k % 4)))
				l.gable(Vector3(x - 0.6, tall, face), Vector3(x + 0.6, tall, face), Vector3(x, tall + 1.0, face), Color(0.32, 0.12, 0.12))
				for q in 3:
					l.box(Vector3(x - 0.2 + 0.4 * (q % 2), 0.7 + q * 0.8, face + 0.03), Vector3(0.18, 0.3, 0.03), Color(0.9, 0.7, 0.34))
	for side: float in [-1.0, 1.0]:
		l.box(Vector3(side * size.x * 0.5, size.y * 0.5, 0), Vector3(0.18, size.y, 0.24), OAK)
		l.prism(Vector3(side * size.x * 0.36, size.y * 0.75, -0.1), Vector3(side * size.x * 0.36, 0, -1.5), 0.06, 0.06, 4, OAK_DARK)
	l.box(Vector3(0, size.y, 0), Vector3(size.x + 0.24, 0.18, 0.3), OAK)
	b.solid(Vector3(0, size.y * 0.5, -0.05), Vector3(size.x, size.y, 0.4))
	_keep(b, l)


func _pit(b: MapBuilder) -> void:
	var l := _put(b)
	var y := TitellaLand.PIT_DEEP
	# The rail between it and the stalls, with a way in at each end.
	for k in 19:
		var x := -9.0 + k
		l.prism(Vector3(x, 0.0, -0.9), Vector3(x, 0.92, -0.9), 0.07, 0.05, 6, GILT_DARK)
	l.box(Vector3(0, 0.98, -0.9), Vector3(18.6, 0.14, 0.26), GILT)
	b.solid(Vector3(0, 0.0, -0.9), Vector3(18.6, 2.1, 0.24))
	# What the musicians left: chairs, stands, a double bass, a piano with its lid up.
	for k in 9:
		var at := Vector3(-8.0 + k * 1.7, y, -3.6 + 0.5 * sin(k * 2.0))
		if k == 4:
			continue
		l.box(at + Vector3(0, 0.45, 0), Vector3(0.44, 0.07, 0.44), OAK)
		l.box(at + Vector3(0, 0.8, -0.2), Vector3(0.44, 0.7, 0.06), VELVET_DARK, Vector3(-8, 0, 0))
		for q in 4:
			l.prism(at + Vector3(-0.18 + 0.36 * (q % 2), 0, -0.18 + 0.36 * (q / 2)), at + Vector3(-0.18 + 0.36 * (q % 2), 0.43, -0.18 + 0.36 * (q / 2)), 0.03, 0.03, 4, OAK_DARK)
		if k % 2 == 0:
			l.prism(at + Vector3(0.3, 0, 0.7), at + Vector3(0.3, 1.1, 0.7), 0.03, 0.02, 4, IRON)
			l.box(at + Vector3(0.3, 1.2, 0.7), Vector3(0.5, 0.36, 0.04), Color(0.74, 0.68, 0.55), Vector3(-24, 0, 0))
	var bass := Vector3(7.2, y, -4.3)
	l.ovoid(bass + Vector3(0, 0.62, 0), Vector3(0.46, 0.56, 0.2), Color(0.45, 0.2, 0.08), OAK_DARK, 6, 10)
	l.ovoid(bass + Vector3(0, 1.22, 0), Vector3(0.34, 0.4, 0.18), Color(0.45, 0.2, 0.08), OAK_DARK, 5, 10)
	l.box(bass + Vector3(0, 1.85, 0.05), Vector3(0.1, 1.0, 0.09), OAK_DARK)
	var piano := Vector3(-7.4, y, -4.0)
	l.box(piano + Vector3(0, 0.75, 0), Vector3(1.6, 0.36, 1.5), Color(0.07, 0.06, 0.07))
	l.box(piano + Vector3(0.1, 1.42, 0.3), Vector3(1.5, 1.2, 0.06), Color(0.09, 0.08, 0.09), Vector3(38, 0, 0))
	l.box(piano + Vector3(-0.86, 0.82, 0), Vector3(0.22, 0.08, 1.4), Color(0.8, 0.78, 0.7))
	b.solid(piano + Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 1.5))
	_keep(b, l)


# --- The stalls ---------------------------------------------------------------------------------------------

func _stalls(b: MapBuilder) -> void:
	for row in 6:
		var z := 4.6 + row * 3.1
		var l := _put(b)
		for block: Array in [[2.2, 7.0], [8.6, 13.4]]:
			for side: float in [-1.0, 1.0]:
				var a: float = side * float(block[0])
				var c: float = side * float(block[1])
				var mid := (a + c) * 0.5
				var y: float = b.w.ground_at(Vector3(mid, 0, z))
				if (row == 2 and side > 0.0 and float(block[0]) > 5.0) or (row == 4 and side < 0.0 and float(block[0]) < 5.0):
					_wreck(l, Vector3(mid, y, z)) # torn out
					continue
				var seats := int(absf(c - a) / 0.8)
				for k in seats:
					var x := lerpf(a, c, (k + 0.5) / seats)
					var worn := _rng.randf()
					l.box(Vector3(x, y + 0.42, z - 0.12), Vector3(0.66, 0.16, 0.56), VELVET.lerp(VELVET_DARK, worn), Vector3(0 if worn < 0.7 else -50, 0, 0))
					l.box(Vector3(x, y + 0.82, z + 0.2), Vector3(0.68, 0.86, 0.13), VELVET.lerp(VELVET_DARK, worn * 0.8), Vector3(9, 0, 0))
					l.box(Vector3(x, y + 1.28, z + 0.28), Vector3(0.72, 0.1, 0.16), GILT_DARK)
				for k in seats + 1:
					var x := lerpf(a, c, float(k) / seats)
					l.box(Vector3(x, y + 0.4, z), Vector3(0.09, 0.8, 0.6), OAK_DARK)
				b.solid(Vector3(mid, y + 0.5, z + 0.05), Vector3(absf(c - a), 1.0, 0.7))
		_keep(b, l)
	_chandelier(b)
	for side: float in [-1.0, 1.0]:
		for z: float in [7.0, 17.0]:
			_post(b, Vector3(side * 15.6, b.w.ground_at(Vector3(side * 15.6, 0, z)), z))


## It hung over the middle of the house. It lies where it fell, and some of its candles have never gone out.
func _chandelier(b: MapBuilder) -> void:
	var at := Vector3(0.0, float(b.w.ground_at(Vector3(0, 0, 13.4))) + 0.05, 13.4)
	var l := _put(b, Transform3D(Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, 0.14), at))
	l.stuff = Grain.NONE
	l.prism(Vector3(0, 0.3, 0), Vector3(0, 2.5, 0), 0.2, 0.12, 9, GILT_DARK)
	l.ovoid(Vector3(0, 1.1, 0), Vector3(0.5, 0.42, 0.5), GILT, GILT_DARK, 5, 10)
	l.ovoid(Vector3(0, 2.0, 0), Vector3(0.3, 0.3, 0.3), GILT, GILT_DARK, 5, 9)
	for ring: Array in [[1.75, 0.75, 14], [1.05, 1.75, 8]]:
		var r: float = ring[0]
		var y: float = ring[1]
		var count: int = ring[2]
		for k in 20:
			var a := TAU * k / 20.0
			var c := TAU * (k + 1) / 20.0
			l.prism(Vector3(sin(a) * r, y, cos(a) * r), Vector3(sin(c) * r, y, cos(c) * r), 0.07, 0.07, 5, GILT, 0)
		for k in count:
			var a := TAU * k / count
			var out := Vector3(sin(a), 0, cos(a))
			var cup := out * r + Vector3.UP * (y + 0.1)
			if k % 2 == 0:
				l.prism(Vector3(0, y + 0.45, 0), out * r * 0.55 + Vector3.UP * (y - 0.12), 0.045, 0.04, 5, GILT_DARK, 0)
				l.prism(out * r * 0.55 + Vector3.UP * (y - 0.12), out * r + Vector3.UP * y, 0.04, 0.04, 5, GILT_DARK, 0)
			if (k * 7) % 5 != 0:
				l.prism(cup, cup + Vector3.UP * 0.07, 0.1, 0.12, 7, GILT)
				l.prism(cup + Vector3.UP * 0.07, cup + Vector3.UP * 0.34, 0.04, 0.036, 6, Color(0.86, 0.8, 0.66))
			for q in 2: # drops of glass
				l.prism(out.rotated(Vector3.UP, 0.14 + 0.16 * q) * r + Vector3.UP * (y - 0.06), out.rotated(Vector3.UP, 0.14 + 0.16 * q) * r + Vector3.UP * (y - 0.34), 0.04, 0.004, 4, Color(0.6, 0.74, 0.86))
	for k in 12: # its chain, run out across the seats
		var a := Vector3(0.3 + k * 0.3, 2.45 - k * 0.2 if k < 11 else 0.1, 0.2 * sin(k * 0.8))
		l.ovoid(a, Vector3(0.13, 0.06, 0.09), IRON, IRON, 3, 6)
	l.stuff = Grain.PLAIN
	b.solid(Vector3(0, 1.0, 0), Vector3(3.0, 2.0, 3.0))
	var frame := b.xf
	_keep(b, l)
	for k in 6:
		var a := TAU * (k * 2 + 1) / 14.0 if k < 4 else TAU * k / 8.0
		_bulb(b, frame * (Vector3(sin(a) * 1.75, 1.28, cos(a) * 1.75) if k < 4 else Vector3(sin(a) * 1.05, 2.25, cos(a) * 1.05)), 0.075)
	_lamp(b, at + Vector3.UP * 2.0, 3.0, 12.0)


func _wreck(l: LowPoly, at: Vector3) -> void:
	for k in 9:
		l.box(at + Vector3(_rng.randf_range(-2.0, 2.0), 0.1 + _rng.randf() * 0.12, _rng.randf_range(-0.7, 0.7)), Vector3(_rng.randf_range(0.3, 0.9), 0.12, _rng.randf_range(0.2, 0.6)), VELVET_DARK if k % 3 == 0 else OAK_DARK, Vector3(_rng.randf_range(-20, 20), _rng.randf() * 180.0, 0))


func _post(b: MapBuilder, at: Vector3) -> void:
	var l := _put(b)
	l.prism(at, at + Vector3.UP * 0.2, 0.26, 0.2, 8, GILT_DARK)
	l.prism(at + Vector3.UP * 0.2, at + Vector3.UP * 2.3, 0.06, 0.05, 6, GILT)
	for k in 3:
		var a := TAU * k / 3.0
		var arm := at + Vector3(cos(a) * 0.34, 2.45, sin(a) * 0.34)
		l.prism(at + Vector3.UP * 2.2, arm, 0.035, 0.03, 5, GILT)
		l.prism(arm, arm + Vector3.UP * 0.08, 0.09, 0.05, 6, GILT)
	b.solid(at + Vector3.UP * 1.1, Vector3(0.34, 2.2, 0.34))
	_keep(b, l)
	for k in 3:
		var a := TAU * k / 3.0
		_bulb(b, at + Vector3(cos(a) * 0.34, 2.66, sin(a) * 0.34), 0.09)
	_lamp(b, at + Vector3.UP * 2.7, 2.3, 9.5)


## A gallery of boxes along one side: its gilded front, the rail with gaps to jump from, pillars that hold nothing up.
func _gallery(b: MapBuilder, side: float) -> void:
	var x := side * TitellaLand.GALLERY_FRONT
	var l := _put(b)
	# Its floor from the front to where the land is level again.
	var slab := Vector3(side * (TitellaLand.GALLERY_FRONT + TitellaLand.GALLERY_IN) * 0.5, TitellaLand.GALLERY - 0.1, 14.75)
	l.stuff = Grain.NONE
	l.box(slab + Vector3(0, 0.035, 0), Vector3(1.6, 0.2, 19.5), Color(0.32, 0.045, 0.07))
	l.stuff = Grain.PLAIN
	b.collider(slab, Vector3(1.6, 0.2, 19.5))
	b.no_walk(slab, Vector3(1.8, 1.0, 19.5))
	# The ramp up to it: its side closed, and a rail along it.
	l.stuff = Grain.PLASTER
	var line := side * 16.35
	l.gable(Vector3(line, -0.1, -4.6), Vector3(line, -0.1, 5.1), Vector3(line, TitellaLand.GALLERY, 5.1), PLASTER)
	l.stuff = Grain.NONE
	for k in 5:
		var from := Vector3(side * 17.2, 0, -4.5 + k * 1.9)
		var to := from + Vector3(0, 0, 1.9)
		from.y = TitellaLand.GALLERY * clampf((from.z + 4.5) / 9.5, 0.0, 1.0)
		to.y = TitellaLand.GALLERY * clampf((to.z + 4.5) / 9.5, 0.0, 1.0)
		# What lies between the wall's edge and the way up.
		var a := Vector3(line, from.y, from.z)
		var c := Vector3(side * 18.05, to.y + 0.03, to.z)
		l.gable(a, Vector3(line, to.y, to.z), c, VELVET_DARK)
		l.gable(a, c, Vector3(side * 18.05, from.y + 0.03, from.z), VELVET_DARK)
		l.prism(from + Vector3.UP * 0.95, to + Vector3.UP * 0.95, 0.1, 0.1, 6, GILT)
		l.prism(Vector3(line, from.y, from.z), Vector3(line, to.y, to.z), 0.14, 0.14, 6, GILT_DARK)
		for q in 3:
			var foot := from.lerp(to, (q + 0.5) / 3.0)
			l.prism(foot, foot + Vector3.UP * 0.95, 0.06, 0.045, 6, GILT_DARK)
		b.collider(Vector3(side * 17.2, (from.y + to.y) * 0.5 + 0.2, (from.z + to.z) * 0.5), Vector3(1.6, 1.9, 1.9))
	b.no_walk(Vector3(side * 17.2, 1.0, 0.3), Vector3(1.8, 1.0, 9.6))
	l.stuff = Grain.PLAIN
	for k in 5:
		var z := 6.9 + k * 3.7
		var low: float = b.w.ground_at(Vector3(side * 15.8, 0, z))
		var tall: float = TitellaLand.GALLERY - low
		l.stuff = Grain.PLASTER
		l.box(Vector3(x - side * 0.42, low + tall * 0.5, z), Vector3(0.5, tall + 0.3, 3.74), PLASTER)
		l.box(Vector3(x - side * 0.7, low + 0.3, z), Vector3(0.14, 0.9, 3.72), Color(0.27, 0.12, 0.12))
		l.box(Vector3(x - side * 0.7, low + tall * 0.5, z - 1.85), Vector3(0.2, tall, 0.5), PLASTER.lightened(0.14))
		l.stuff = Grain.NONE
		var arch := Vector3(x - side * 0.7, low + 1.1, z) # a blind arch, and a face in it
		if tall > 2.4:
			for q in 9:
				var a0 := PI * q / 9.0
				var a1 := PI * (q + 1) / 9.0
				l.prism(arch + Vector3(0, sin(a0) * 0.75 + 0.35, cos(a0) * 1.05), arch + Vector3(0, sin(a1) * 0.75 + 0.35, cos(a1) * 1.05), 0.075, 0.075, 5, GILT_DARK, 0)
			l.ovoid(arch + Vector3(-side * 0.03, 0.5, 0), Vector3(0.12, 0.32, 0.26), GILT, GILT_DARK, 5, 8)
		l.box(Vector3(x - side * 0.72, TitellaLand.GALLERY - 0.2, z), Vector3(0.2, 0.5, 3.74), GILT)
		l.ovoid(Vector3(x - side * 0.72, TitellaLand.GALLERY - 0.75, z), Vector3(0.12, 0.34, 0.9), GILT_DARK, GILT_DARK, 4, 8)
		l.stuff = Grain.PLAIN
		b.collider(Vector3(x - side * 0.42, low + tall * 0.5, z), Vector3(0.5, tall, 3.74))
		if k != 2: # (one is broken away: a way down for whoever dares)
			l.box(Vector3(x - side * 0.3, TitellaLand.GALLERY + 0.86, z), Vector3(0.34, 0.14, 3.6), GILT)
			l.box(Vector3(x - side * 0.3, TitellaLand.GALLERY + 0.4, z), Vector3(0.14, 0.8, 3.6), VELVET_DARK if k % 2 else VELVET)
			b.collider(Vector3(x - side * 0.3, TitellaLand.GALLERY + 0.46, z), Vector3(0.3, 0.92, 3.6))
		# Between one box and the next: a pillar, a curtain tied to it.
		var at := Vector3(x + side * 0.1, TitellaLand.GALLERY, z - 1.85)
		l.prism(at, at + Vector3.UP * (3.4 - 1.2 * absf(sin(k * 1.7))), 0.2, 0.16, 8, PLASTER.lightened(0.1))
		b.solid(at + Vector3.UP * 1.3, Vector3(0.4, 2.6, 0.4))
		if k % 2 == 0:
			drape(l, at + Vector3(side * 0.3, 2.8, 0), at + Vector3(side * 3.4, 2.7, 0), 2.6, 6, 0.16, VELVET, 0.7)
	for k in 6: # chairs, some over
		var at := Vector3(side * (20.4 + 1.6 * (k % 3)), TitellaLand.GALLERY, 7.5 + k * 3.0)
		var over := k % 3 == 1
		l.box(at + Vector3(0, 0.2 if over else 0.45, 0), Vector3(0.5, 0.09, 0.5), VELVET, Vector3(0, k * 40, 70 if over else 0))
		l.box(at + Vector3(0, 0.24 if over else 0.85, 0.22), Vector3(0.5, 0.75, 0.07), GILT_DARK, Vector3(0, k * 40, 70 if over else 0))
	_keep(b, l)
	for z: float in [8.7, 16.2]:
		_lamp(b, Vector3(side * 26.6, TitellaLand.GALLERY + 2.4, z), 2.2, 9.0)
		_bulb(b, Vector3(side * 26.8, TitellaLand.GALLERY + 2.4, z), 0.15)


## Between the stalls and the foyer.
func _back_wall(b: MapBuilder) -> void:
	_wall(b, Vector3(-TitellaLand.GALLERY_IN - 0.4, 0, 24.6), Vector3(TitellaLand.GALLERY_IN + 0.4, 0, 24.6), 2.3, 8.8, 0.8, [[3.4, 6.6, 3.9], [16.0, 20.8, 4.6], [30.2, 33.4, 3.9]], PLASTER, 1.4, true)
	var l := _put(b)
	for side: float in [-1.0, 1.0]:
		drape(l, Vector3(side * 2.5, 6.1, 24.1), Vector3(side * 0.9, 6.1, 24.1), 3.4, 4, 0.16 * side, VELVET, 0.5, Vector3(side * 0.7, 0, 0))
	_keep(b, l)


# --- Round it -----------------------------------------------------------------------------------------------

func _foyer(b: MapBuilder) -> void:
	var l := _put(b)
	var y := TitellaLand.FOYER
	for at: Array in [[-7.0, 30.0], [7.0, 30.0], [-7.0, 36.5], [7.0, 36.5], [-15.0, 33.0], [15.0, 33.0]]:
		var p := Vector3(at[0], y, at[1])
		var tall := 5.4 - 1.6 * absf(sin(p.x))
		l.stuff = Grain.PLASTER
		l.box(p + Vector3.UP * 0.2, Vector3(1.5, 0.4, 1.5), PLASTER_DARK)
		l.prism(p + Vector3.UP * 0.4, p + Vector3.UP * tall, 0.55, 0.46, 12, Color(0.4, 0.2, 0.18))
		l.prism(p + Vector3.UP * tall, p + Vector3.UP * (tall + 0.5), 0.5, 0.8, 12, GILT)
		l.stuff = Grain.PLAIN
		b.solid(p + Vector3.UP * 1.6, Vector3(1.1, 3.2, 1.1))
	# The street doors, chained from outside.
	for k in 3:
		var x := -7.0 + k * 7.0
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(x + side * 0.95, y + 1.9, TitellaLand.HALF.y - 0.1), Vector3(1.8, 3.8, 0.2), OAK)
			for q in 2:
				l.box(Vector3(x + side * 0.95, y + 1.1 + q * 1.7, TitellaLand.HALF.y - 0.24), Vector3(1.2, 1.2, 0.1), OAK_DARK)
		l.box(Vector3(x, y + 4.0, TitellaLand.HALF.y - 0.15), Vector3(4.4, 0.4, 0.4), GILT)
		l.prism(Vector3(x - 0.7, y + 1.7, TitellaLand.HALF.y - 0.3), Vector3(x + 0.7, y + 1.5, TitellaLand.HALF.y - 0.3), 0.06, 0.06, 5, IRON)
	# The box office, its window still lit; and old bills of the last play.
	var booth := Vector3(-20.0, y, 37.0)
	l.box(booth + Vector3.UP * 1.5, Vector3(3.4, 3.0, 2.6), OAK)
	l.box(booth + Vector3(0, 3.1, 0), Vector3(3.9, 0.3, 3.1), GILT_DARK)
	l.box(booth + Vector3(0, 1.75, -1.32), Vector3(1.5, 1.1, 0.08), Color(0.1, 0.07, 0.06))
	b.solid(booth + Vector3.UP * 1.5, Vector3(3.4, 3.0, 2.6))
	for k in 5:
		var at := Vector3(12.0 + k * 2.2, y + 2.0, TitellaLand.HALF.y - 0.08)
		l.box(at, Vector3(1.4, 2.0, 0.06), Color(0.66, 0.56, 0.4).darkened(0.1 * (k % 2)), Vector3(0, 0, _rng.randf_range(-7, 7)))
		_mask(l, at + Vector3(0, 0.2, -0.06), 0.42, k % 2 == 0)
	_keep(b, l)
	_lamp(b, booth + Vector3(0, 1.8, -1.7), 2.4, 8.0)
	var g := LowPoly.new()
	g.box(booth + Vector3(0, 1.75, -1.37), Vector3(1.3, 0.9, 0.03), Color(1.0, 0.74, 0.4))
	b.shine(g)
	for side: float in [-1.0, 1.0]:
		_post(b, Vector3(side * 11.0, y, 28.4))
		_lamp(b, Vector3(side * 3.4, y + 3.2, 38.6), 2.6, 10.0)
		_bulb(b, Vector3(side * 3.4, y + 3.2, 39.0), 0.2)
		_post(b, Vector3(side * 22.0, b.w.ground_at(Vector3(side * 22.0, 0, 32.0)), 32.0))


## West of the stage, where they were made: benches, limbs on the wall, a row of them hanging, not yet strung.
func _workshop(b: MapBuilder) -> void:
	var l := _put(b)
	for at: Array in [[-27.6, -14.0, 1.4, 4.0], [-27.6, -25.5, 1.4, 4.0], [-20.5, -28.6, 5.0, 1.4]]:
		var p := Vector3(at[0], 0, at[1])
		l.box(p + Vector3.UP * 0.92, Vector3(at[2], 0.14, at[3]), PALE_WOOD.darkened(0.2))
		for q in 4:
			l.box(p + Vector3((-0.42 + 0.84 * (q % 2)) * float(at[2]), 0.43, (-0.42 + 0.84 * (q / 2)) * float(at[3])), Vector3(0.16, 0.86, 0.16), OAK_DARK)
		for q in 5:
			var on := p + Vector3(_rng.randf_range(-0.35, 0.35) * float(at[2]), 1.08, _rng.randf_range(-0.4, 0.4) * float(at[3]))
			if q % 2 == 0:
				l.ovoid(on, Vector3(0.16, 0.2, 0.16), PALE_WOOD, OAK, 5, 8) # a head
			else:
				l.prism(on, on + Vector3(0.5, 0.0, 0.1).rotated(Vector3.UP, _rng.randf() * TAU), 0.06, 0.045, 6, PALE_WOOD.darkened(0.1)) # an arm
		b.solid(p + Vector3.UP * 0.5, Vector3(at[2], 1.0, at[3]))
	for k in 8:
		_hung_doll(l, Vector3(-28.7, 4.4 + 0.3 * (k % 2), -29.0 + k * 2.3), k)
	l.prism(Vector3(-28.7, 6.6, -30.0), Vector3(-28.7, 6.6, -12.0), 0.08, 0.08, 5, IRON)
	_keep(b, l)
	_post(b, Vector3(-25.0, 0, -10.0))
	_post(b, Vector3(-18.8, 0, -27.4))
	_lamp(b, Vector3(-27.0, 2.6, -20.0), 1.8, 8.0)


static func _hung_doll(l: LowPoly, at: Vector3, k: int) -> void:
	var tone: Color = [Color(0.42, 0.12, 0.12), Color(0.16, 0.24, 0.36), Color(0.44, 0.36, 0.16), Color(0.2, 0.3, 0.2)][k % 4]
	l.prism(at + Vector3.UP * 0.2, at + Vector3.UP * 2.1, 0.012, 0.012, 3, Color(0.7, 0.66, 0.58))
	l.ovoid(at, Vector3(0.2, 0.25, 0.2), PALE_WOOD, OAK, 5, 8)
	l.prism(at + Vector3.DOWN * 0.26, at + Vector3.DOWN * 1.0, 0.24, 0.17, 7, tone)
	for s: float in [-1.0, 1.0]:
		l.prism(at + Vector3(0, -0.34, s * 0.24), at + Vector3(0.05, -1.05, s * 0.32), 0.06, 0.05, 5, PALE_WOOD.darkened(0.12))
		l.prism(at + Vector3(0, -1.0, s * 0.1), at + Vector3(0.03, -1.85, s * 0.13), 0.075, 0.06, 5, PALE_WOOD.darkened(0.2))


## East of it, what they wore: racks of costumes, looking glasses with lamps round them.
func _wardrobe(b: MapBuilder) -> void:
	var l := _put(b)
	for k in 3:
		var at := Vector3(20.5 + 0.2 * k, 0, -27.6 + k * 1.9) if k < 2 else Vector3(26.0, 0, -14.0)
		for side: float in [-1.0, 1.0]:
			l.prism(at + Vector3(side * 2.0, 0, 0), at + Vector3(side * 2.0, 2.1, 0), 0.05, 0.05, 5, IRON)
		l.prism(at + Vector3(-2.0, 2.1, 0), at + Vector3(2.0, 2.1, 0), 0.05, 0.05, 5, IRON)
		for q in 8:
			var tone: Color = [Color(0.5, 0.08, 0.12), Color(0.14, 0.2, 0.42), Color(0.6, 0.46, 0.14), Color(0.16, 0.34, 0.24), Color(0.36, 0.16, 0.4)][(q + k) % 5]
			var on := at + Vector3(-1.75 + q * 0.5, 2.0, 0)
			l.prism(on, on + Vector3(0, -1.5, 0), 0.12, 0.32, 5, tone)
			l.box(on + Vector3(0, -0.12, 0), Vector3(0.12, 0.1, 0.62), tone.darkened(0.15))
		b.solid(at + Vector3.UP * 1.0, Vector3(4.2, 2.0, 0.7))
	for k in 3:
		var at := Vector3(28.9, 1.7, -25.5 + k * 3.4)
		l.box(at, Vector3(0.12, 1.9, 1.3), Color(0.32, 0.4, 0.46))
		l.box(at + Vector3(0.03, 1.05, 0), Vector3(0.16, 0.2, 1.6), GILT)
		for side: float in [-1.0, 1.0]:
			l.box(at + Vector3(0.03, 0, side * 0.72), Vector3(0.16, 2.1, 0.16), GILT)
		l.box(at + Vector3(-0.5, -0.95, 0), Vector3(0.9, 0.12, 1.7), OAK)
		b.solid(at + Vector3(-0.45, -1.0, 0), Vector3(1.0, 1.4, 1.7))
		for q in 6:
			_bulb(b, at + Vector3(-0.1, -0.7 + (q % 3) * 0.7, -0.72 + 1.44 * (q / 3)), 0.07)
	_keep(b, l)
	_lamp(b, Vector3(28.0, 2.0, -22.0), 2.4, 9.0)
	_post(b, Vector3(25.0, 0, -10.0))
	_post(b, Vector3(18.8, 0, -24.0))


## What has grown round the house since: black water-willows, seen over the broken walls.
func _garden(b: MapBuilder) -> void:
	var l := _put(b)
	for k in 34:
		var a := TAU * k / 34.0 + 0.05 * sin(k * 5.0)
		var at := Vector3(sin(a) * (44.0 + 6.0 * absf(sin(k * 2.7))), -0.5, 4.0 + cos(a) * (50.0 + 5.0 * absf(cos(k * 1.9))))
		var tall := 13.0 + 6.0 * absf(sin(k * 1.3))
		var lean := Vector3(sin(k * 4.0), 0, cos(k * 3.0)) * 1.6
		l.prism(at, at + Vector3.UP * tall * 0.7 + lean, 0.7, 0.28, 6, Color(0.07, 0.06, 0.07))
		for q in 5:
			var from := at + Vector3.UP * tall * (0.38 + q * 0.08) + lean * 0.7
			var way := Vector3(sin(q * 2.4 + k), 0.8, cos(q * 2.4 + k)).normalized()
			l.prism(from, from + way * tall * 0.36, 0.2, 0.03, 4, Color(0.08, 0.07, 0.08))
			for r in 3:
				var tip := from + way * tall * (0.2 + 0.08 * r)
				l.leaf(tip, tip + Vector3(0.5, 0, 0.2), tip + Vector3(0.1, -tall * 0.3, 0), Color(0.09, 0.13, 0.12))
	_keep(b, l)
