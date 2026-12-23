@tool
class_name MapAlhora
extends MapPiece
## Alhora (docs/ALHORA.md): a city of white lime and blue tile on the desert's edge, built twice over. First what
## is there in both times (the palace's walls, the clock, the square's basin, the mirror, the well, the crypts'
## mound); then each time's own, gathered by AlhoraTimes so that one or the other stands. Where everything is
## comes from AlhoraLand.

const LIME := Color(0.7, 0.65, 0.56)
const LIME_DARK := Color(0.47, 0.42, 0.35)
const LIME_PALE := Color(0.82, 0.78, 0.69)
const OCHRE := Color(0.55, 0.38, 0.22)
const CLAY := Color(0.5, 0.25, 0.15)
const TILE := Color(0.07, 0.3, 0.44)
const TILE_PALE := Color(0.18, 0.52, 0.6)
const WHITE := Color(0.76, 0.76, 0.72)
const GOLD := Color(0.78, 0.55, 0.2)
const BRONZE := Color(0.44, 0.29, 0.13)
const CEDAR := Color(0.27, 0.16, 0.09)
const CEDAR_DARK := Color(0.16, 0.095, 0.06)
const SAND := Color(0.6, 0.46, 0.3)
const SAND_DARK := Color(0.42, 0.31, 0.2)
const LEAF := Color(0.13, 0.24, 0.1)
const LEAF_DARK := Color(0.07, 0.14, 0.07)
const ORANGE := Color(0.95, 0.45, 0.08)
const WATER := Color(0.03, 0.2, 0.28)
const LAMP := Color(1.0, 0.7, 0.34)
const CLOTHS := [Color(0.55, 0.13, 0.1), Color(0.1, 0.3, 0.42), Color(0.62, 0.42, 0.12), Color(0.24, 0.32, 0.16)]
const WALK := 0.06 # the paving's height

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	on_ground = false


func shapes_land() -> bool:
	return true


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = AlhoraLand.height
	t.seen = AlhoraLand.seen
	t.paint = AlhoraLand.colour


func build(b: MapBuilder) -> void:
	if b.is_preview:
		return
	var w: World = b.w
	_rng.seed = 4242
	for n in 4:
		w.start_spots.append(AlhoraLand.START + Vector3((n % 2) * 3.0 - 1.5, 0, (n / 2) * 2.6))
	_always(b)
	var times := AlhoraTimes.new(w)
	times.part(b, AlhoraLand.NOW, func() -> void: _now(b))
	times.part(b, AlhoraLand.THEN, func() -> void: _then(b))
	w.add_child(times)
	w.times = times


# --- Helpers ----------------------------------------------------------------------------------------------

func _put(b: MapBuilder, at: Vector3, turn := 0.0) -> LowPoly:
	b.xf = Transform3D(Basis(Vector3.UP, turn), at)
	return b.mesh()


func _keep(b: MapBuilder, l: LowPoly) -> void:
	b.add(l)
	b.xf = Transform3D.IDENTITY


func _glow(b: MapBuilder) -> LowPoly:
	var l := LowPoly.new()
	l.base = b.xf
	return l


func _lamp(b: MapBuilder, local: Vector3, energy := 2.2, reach := 9.0, halo := 1.5) -> void:
	var at := b.xf * local
	b.w.add_lamp(at, LAMP, energy, reach, 1.3)
	b.w.add_glow(at, LAMP, halo, 90.0)


## A horseshoe arch standing at `at` (the middle of its foot), facing +Z: its ring of stones in two colours,
## curving in again under its spring, over an opening `wide` across that springs at `high`.
static func arch(l: LowPoly, at: Vector3, wide: float, high: float, deep: float, a := LIME_PALE, b := CLAY, thick := 0.32) -> void:
	var r := wide * 0.5
	const STONES := 13
	for k in STONES:
		var t := lerpf(-0.36, PI + 0.36, (k + 0.5) / STONES)
		var way := Vector3(cos(t), sin(t), 0)
		l.turned_box(at + Vector3(0, high + r * 0.25, 0) + way * (r + thick * 0.5), Vector3((PI + 0.72) * (r + thick) / STONES * 1.02, thick, deep), a if k % 2 else b, Basis(Vector3.BACK, t - PI * 0.5))
	for s: float in [-1.0, 1.0]:
		l.box(at + Vector3(s * (r + thick * 0.5), high * 0.5, 0), Vector3(thick, high, deep), a)
		l.box(at + Vector3(s * (r + thick * 0.35), high, 0), Vector3(thick * 1.7, 0.16, deep + 0.12), b)


## An eight-pointed star of tile lying on the ground (or, turned, on a wall).
static func star(l: LowPoly, at: Vector3, r: float, a: Color, b: Color, turn := Basis.IDENTITY) -> void:
	for k in 2:
		l.turned_box(at + turn * Vector3(0, 0.006 * k, 0), Vector3(r * 1.42, 0.05, r * 1.42), a, turn * Basis(Vector3.UP, k * PI * 0.25))
	l.turned_box(at + turn * Vector3(0, 0.03, 0), Vector3(r * 0.62, 0.05, r * 0.62), b, turn * Basis(Vector3.UP, PI * 0.25))


func _orange_tree(l: LowPoly, at: Vector3, size := 1.0) -> void:
	l.prism(at, at + Vector3(0.05, 1.5, 0) * size, 0.11 * size, 0.08 * size, 6, CEDAR)
	l.ovoid(at + Vector3(0.05, 2.35, 0) * size, Vector3(1.05, 0.95, 1.05) * size, LEAF, LEAF_DARK, 5, 9)
	l.ovoid(at + Vector3(0.5, 1.95, 0.3) * size, Vector3(0.6, 0.5, 0.6) * size, LEAF.lightened(0.05), LEAF_DARK, 4, 7)
	for k in 11:
		var a := k * 2.39996
		var y := 0.55 - k * 0.1
		l.ovoid(at + (Vector3(0.05, 2.35, 0) + Vector3(cos(a) * sqrt(1.0 - y * y) * 1.02, y * 0.93, sin(a) * sqrt(1.0 - y * y) * 1.02)) * size, Vector3.ONE * 0.105 * size, ORANGE, ORANGE.darkened(0.35), 3, 5)


func _palm(l: LowPoly, at: Vector3, tall: float, dead := false) -> void:
	var lean := Vector3(_rng.randf_range(-0.12, 0.12), 1.0, _rng.randf_range(-0.12, 0.12))
	var last := at
	for k in 6:
		var p := at + lean * tall * (k + 1) / 6.0 + Vector3(sin(k * 0.8) * 0.12, 0, 0)
		l.prism(last, p, 0.24 - k * 0.018, 0.2 - k * 0.016, 7, Color(0.33, 0.23, 0.14).darkened(0.14 * (k % 2)))
		last = p
	if dead:
		for k in 5:
			var a := k * 1.3
			l.prism(last, last + Vector3(cos(a) * 0.9, -0.5, sin(a) * 0.9), 0.05, 0.0, 4, Color(0.36, 0.27, 0.16))
		return
	for k in 11:
		var a := TAU * k / 11.0
		var out := Vector3(cos(a), 0, sin(a))
		var droop := 0.25 + 0.5 * (k % 2)
		var from := last
		for n in 3:
			var to := last + out * (1.05 * (n + 1)) + Vector3.UP * (0.75 * (n + 1) - droop * (n + 1) * (n + 1) * 0.42)
			var side := out.cross(Vector3.UP) * (0.3 - 0.09 * n)
			for s: float in [-1.0, 1.0]:
				var tip := (from + to) * 0.5 + side * s + Vector3.DOWN * 0.12
				l.leaf(from, to, tip, LEAF.lightened(0.1 + 0.03 * n))
				l.leaf(to, from, tip, LEAF)
			from = to
	for k in 5:
		l.ovoid(last + Vector3(cos(k * 1.26) * 0.28, -0.2, sin(k * 1.26) * 0.28), Vector3(0.12, 0.2, 0.12), Color(0.5, 0.26, 0.1), Color(0.3, 0.15, 0.07), 3, 5)


## Sand banked up: a long soft heap, its lee side steeper.
static func drift(l: LowPoly, at: Vector3, size: Vector3, turn := 0.0) -> void:
	l.ovoid(at, size, SAND, SAND_DARK, 5, 13, Basis(Vector3.UP, turn))


# --- There in both times ----------------------------------------------------------------------------------

func _always(b: MapBuilder) -> void:
	# The basin in the middle of the square: eight-sided, a stepped kerb, and a stem with two bowls.
	for f in AlhoraLand.FOUNTAINS.size():
		_basin(b, AlhoraLand.FOUNTAINS[f], f)
	_mirror(b)
	_well(b)
	_palace(b)
	_clock(b)
	_crypts(b)
	b.stand_at(Transform3D(Basis.IDENTITY, AlhoraLand.FIRE))
	b.bonfire()
	b.xf = Transform3D.IDENTITY
	for h: Array in AlhoraLand.HOUSES:
		var front := _front(h, 1.8)
		b.w.loot_spots.append(front)
	for at: Vector3 in [Vector3(0, 0, 10), Vector3(0, 0, -20), Vector3(0, 0, 34), Vector3(0, 0, 46), Vector3(30, 0, 0), Vector3(50, 0, 0), Vector3(-30, 0, 0), Vector3(-52, 0, 0), Vector3(14, 0, -48), Vector3(-14, 0, -48), Vector3(6, 0, 57)]:
		b.w.loot_spots.append(at)
		b.w.pois.append(at)
	for mark: Array in [["The Square", Vector2(0, 0)], ["House of Water", Vector2(-41, -15)], ["Caravanserai", Vector2(45, 16)], ["Palace of the Clock", Vector2(0, -61)], ["Crypts", Vector2(0, 68)]]:
		b.w.map_marks.append({"name": mark[0], "at": mark[1], "big": true})


static func _front(h: Array, out: float) -> Vector3:
	var turn: float = [0.0, PI * 0.5, PI, -PI * 0.5][int(h[5])]
	var way := Vector3(sin(turn), 0, cos(turn))
	return Vector3(h[0], 0, h[1]) + way * ((float(h[3]) if int(h[5]) % 2 == 0 else float(h[2])) * 0.5 + out)


func _basin(b: MapBuilder, at: Vector3, n: int) -> void:
	var l := _put(b, at)
	var r := 2.3 if n == 0 else 1.7
	l.prism(Vector3.ZERO, Vector3(0, 0.16, 0), r + 0.55, r + 0.55, 8, LIME)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var long := r * 0.83
		l.turned_box(Vector3(sin(a) * r * 0.95, 0.4, cos(a) * r * 0.95), Vector3(long, 0.56, 0.3), LIME_PALE, Basis(Vector3.UP, a))
		l.turned_box(Vector3(sin(a) * r * 1.03, 0.42, cos(a) * r * 1.03), Vector3(long * 0.9, 0.3, 0.2), TILE if k % 2 else TILE_PALE, Basis(Vector3.UP, a))
	l.prism(Vector3(0, 0.16, 0), Vector3(0, 0.2, 0), r * 0.88, r * 0.88, 8, TILE.darkened(0.35))
	l.prism(Vector3(0, 0.16, 0), Vector3(0, 1.2, 0), 0.24, 0.17, 8, LIME_PALE)
	l.prism(Vector3(0, 1.2, 0), Vector3(0, 1.42, 0), 0.2, 0.82, 8, LIME_PALE)
	l.prism(Vector3(0, 1.4, 0), Vector3(0, 1.98, 0), 0.12, 0.09, 6, LIME_PALE)
	l.prism(Vector3(0, 1.98, 0), Vector3(0, 2.12, 0), 0.1, 0.4, 8, LIME_PALE)
	_keep(b, l)
	b.w.add_round_solid(at + Vector3.UP * 0.6, r + 0.1, 1.2)
	b.w.grid.block_box(at, Vector3(r * 2.0, 1.0, r * 2.0))


func _mirror(b: MapBuilder) -> void:
	# The great mirror on its steps: a dish of bronze as tall as two men, on an arm that turns.
	var l := _put(b, AlhoraLand.MIRROR)
	for k in 3:
		var s := 4.2 - k * 0.8
		l.box(Vector3(0, 0.16 + k * 0.32, 0), Vector3(s, 0.32, s), LIME.darkened(0.06 * k))
		for q in 4:
			var a := q * PI * 0.5
			l.turned_box(Vector3(sin(a) * s * 0.5, 0.2 + k * 0.32, cos(a) * s * 0.5), Vector3(s * 0.9, 0.12, 0.05), TILE if k % 2 else TILE_PALE, Basis(Vector3.UP, a))
	b.solid(Vector3(0, 0.5, 0), Vector3(3.8, 1.0, 3.8))
	b.collider(Vector3(0, 2.6, 0), Vector3(1.0, 4.0, 1.0))
	l.prism(Vector3(0, 0.96, 0), Vector3(0, 2.0, 0), 0.4, 0.26, 8, BRONZE)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(0, 1.8, 0), Vector3(s * 1.9, 2.5, 0), 0.15, 0.13, 6, GOLD)
		l.prism(Vector3(s * 1.9, 2.4, 0), Vector3(s * 1.9, 3.7, 0), 0.13, 0.11, 6, GOLD)
	_keep(b, l)


func _well(b: MapBuilder) -> void:
	var l := _put(b, AlhoraLand.WELL)
	l.prism(Vector3.ZERO, Vector3(0, 0.95, 0), 1.25, 1.12, 10, LIME)
	l.prism(Vector3(0, 0.95, 0), Vector3(0, 1.1, 0), 1.3, 1.3, 10, LIME_PALE)
	l.prism(Vector3(0, 1.08, 0), Vector3(0, 1.12, 0), 0.92, 0.92, 10, Color(0.03, 0.05, 0.07))
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 1.12, 0.9, 0), Vector3(s * 0.95, 2.7, 0), 0.1, 0.08, 6, CEDAR)
	l.prism(Vector3(-1.1, 2.6, 0), Vector3(1.1, 2.6, 0), 0.1, 0.1, 6, CEDAR_DARK)
	_keep(b, l)
	b.w.add_round_solid(AlhoraLand.WELL + Vector3.UP * 0.6, 1.3, 1.4)
	b.w.grid.block_box(AlhoraLand.WELL, Vector3(2.2, 1.0, 2.2))


## The palace's hall: four walls with a great arch to the south and a door each side, two rows of columns, the
## dais at the north end, and round the middle of its floor the hours in tile.
func _palace(b: MapBuilder) -> void:
	var r := AlhoraLand.HALL
	const TALL := 7.6
	const T := 1.2
	var l := _put(b, Vector3.ZERO)
	var wall := func(a: Vector2, c: Vector2, from: float, to: float) -> void:
		# A stretch of wall between two places along the line a-c.
		var long := a.distance_to(c)
		var p := a.lerp(c, from / long)
		var q := a.lerp(c, to / long)
		var mid := (p + q) * 0.5
		var size := Vector3(absf(q.x - p.x) + T, TALL, absf(q.y - p.y) + T)
		l.box(Vector3(mid.x, TALL * 0.5, mid.y), size, LIME)
		l.box(Vector3(mid.x, 0.5, mid.y), size * Vector3(1, 0, 1) + Vector3(0.24, 1.0, 0.24), LIME_DARK)
		l.box(Vector3(mid.x, 1.55, mid.y), size * Vector3(1, 0, 1) + Vector3(0.1, 1.0, 0.1), TILE)
		l.box(Vector3(mid.x, 2.12, mid.y), size * Vector3(1, 0, 1) + Vector3(0.14, 0.12, 0.14), GOLD)
		b.solid(Vector3(mid.x, TALL * 0.5, mid.y), size)
	var nw := r.position
	var ne := Vector2(r.end.x, r.position.y)
	var sw := Vector2(r.position.x, r.end.y)
	var se := r.end
	wall.call(sw, se, 0.0, 15.6)
	wall.call(sw, se, 24.4, 40.0)
	wall.call(nw, ne, 0.0, 40.0)
	for side: Array in [[sw, nw], [se, ne]]:
		wall.call(side[0], side[1], 0.0, 15.0)
		wall.call(side[0], side[1], 19.0, 34.0)
	# Over the arch, and over the side doors.
	l.box(Vector3(0, TALL - 0.89, se.y), Vector3(9.4, 1.8, T + 0.06), LIME)
	b.collider(Vector3(0, TALL - 0.9, se.y), Vector3(9.4, 1.8, T))
	arch(l, Vector3(0, 0, se.y + 0.1), 6.6, 3.0, T + 0.5, LIME_PALE, CLAY, 0.62)
	for s: float in [-1.0, 1.0]:
		var x := r.end.x * s
		l.box(Vector3(x, TALL - 2.19, r.end.y - 17.0), Vector3(T + 0.06, 4.4, 4.2), LIME)
		b.collider(Vector3(x, TALL - 2.2, r.end.y - 17.0), Vector3(T, 4.4, 4.2))
		b.xf = Transform3D.IDENTITY
	for x: float in [-9.5, 9.5]:
		for k in 4:
			var at := Vector3(x, 0, r.end.y - 6.0 - k * 6.8)
			l.prism(at, at + Vector3.UP * 0.5, 0.95, 0.8, 8, LIME_DARK)
			l.prism(at + Vector3.UP * 0.5, at + Vector3.UP * 4.3, 0.52, 0.44, 10, LIME_PALE)
			l.prism(at + Vector3.UP * 4.3, at + Vector3.UP * 4.9, 0.5, 0.86, 8, GOLD if k % 2 else TILE)
			b.w.add_round_solid(at + Vector3.UP * 2.4, 0.6, 4.8)
			b.w.grid.block_box(at, Vector3(1.0, 1.0, 1.0))
	# The dais and the throne: a seat under a shell of tile.
	for k in 3:
		l.box(Vector3(0, 0.12 + k * 0.24, r.position.y + 3.6 - k * 0.3), Vector3(12.0 - k * 1.6, 0.24, 6.0 - k * 1.0), LIME_PALE.darkened(0.07 * k))
		b.collider(Vector3(0, 0.12 + k * 0.24, r.position.y + 3.6 - k * 0.3), Vector3(12.0 - k * 1.6, 0.24, 6.0 - k * 1.0))
	var seat := Vector3(0, 0.72, r.position.y + 1.9)
	l.box(seat + Vector3(0, 0.4, 0), Vector3(1.9, 0.8, 1.2), GOLD)
	for k in 7:
		var a := lerpf(-1.15, 1.15, k / 6.0)
		l.turned_box(seat + Vector3(sin(a) * 1.5, 1.4 + cos(a) * 1.5, -0.5), Vector3(0.62, 1.9, 0.16), TILE if k % 2 else TILE_PALE, Basis(Vector3.BACK, -a))
		l.ovoid(seat + Vector3(sin(a) * 2.45, 1.4 + cos(a) * 2.45, -0.5), Vector3(0.2, 0.2, 0.14), GOLD, BRONZE, 3, 7)
	b.solid(seat + Vector3(0, 1.2, -0.2), Vector3(2.6, 2.4, 1.6))
	# The floor: the hours, round a star.
	var mid := AlhoraLand.HALL_MID
	star(l, mid + Vector3.UP * 0.02, 2.4, TILE, GOLD)
	for k in 12:
		var a := TAU * k / 12.0
		var at := mid + Vector3(sin(a), 0, -cos(a)) * 8.4
		star(l, at + Vector3.UP * 0.02, 0.62 if k % 3 else 1.0, TILE_PALE if k % 3 else GOLD, WHITE, Basis(Vector3.UP, -a))
	for k in 48:
		var a := TAU * (k + 0.5) / 48.0
		l.turned_box(mid + Vector3(sin(a) * 10.0, 0.02, cos(a) * 10.0), Vector3(1.22, 0.05, 0.3), TILE if k % 2 else WHITE, Basis(Vector3.UP, a))
	_keep(b, l)


## The tower of the water clock: square, tile and lime, its great face to the south under a dome.
func _clock(b: MapBuilder) -> void:
	var l := _put(b, AlhoraLand.CLOCK)
	var y := AlhoraLand.FACE_Y
	var r := AlhoraLand.FACE_R
	l.box(Vector3(0, 7.0, 0), Vector3(10.4, 14.0, 7.6), LIME_DARK)
	l.box(Vector3(0, 1.5, 0), Vector3(11.4, 3.0, 8.6), LIME_DARK.darkened(0.15))
	l.box(Vector3(0, y, 0), Vector3(12.4, 14.0, 7.0), LIME)
	for band: float in [14.2, 27.8]:
		l.box(Vector3(0, band, 0), Vector3(13.2, 0.7, 8.0), GOLD)
		l.box(Vector3(0, band - 0.7, 0), Vector3(12.8, 0.7, 7.6), TILE)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 6.0, 14.0, 3.4), Vector3(s * 6.0, 30.5, 3.4), 0.6, 0.5, 8, LIME_PALE)
		l.ovoid(Vector3(s * 6.0, 31.0, 3.4), Vector3(0.75, 0.9, 0.75), TILE_PALE, TILE, 5, 9)
		l.prism(Vector3(s * 6.0, 31.8, 3.4), Vector3(s * 6.0, 33.2, 3.4), 0.09, 0.0, 5, GOLD)
	l.prism(Vector3(0, 28.0, 0), Vector3(0, 30.2, 0), 4.3, 4.1, 12, LIME_PALE)
	for k in 12:
		var a := TAU * k / 12.0
		l.turned_box(Vector3(sin(a) * 4.15, 29.1, cos(a) * 4.15), Vector3(0.8, 1.4, 0.2), TILE if k % 2 else GOLD, Basis(Vector3.UP, a))
	# The dome, in ribs of two blues.
	for k in 12:
		var a := TAU * k / 12.0
		for q in 6:
			var t0 := q / 6.0 * PI * 0.5
			var t1 := (q + 1) / 6.0 * PI * 0.5
			for h in 2:
				var a0 := a + h * PI / 12.0
				var a1 := a + (h + 1) * PI / 12.0
				var p := func(ang: float, t: float) -> Vector3: return Vector3(sin(ang) * cos(t) * 4.5, 30.2 + sin(t) * 5.4, cos(ang) * cos(t) * 4.5)
				var col := (TILE if h == 0 else TILE_PALE).darkened(0.05 * (q % 2))
				l._tri(p.call(a0, t0), p.call(a1, t0), p.call(a1, t1), Vector3(0, 30, 0), col)
				l._tri(p.call(a0, t0), p.call(a1, t1), p.call(a0, t1), Vector3(0, 30, 0), col)
	l.prism(Vector3(0, 35.4, 0), Vector3(0, 38.4, 0), 0.24, 0.05, 6, GOLD)
	for k in 3:
		l.ovoid(Vector3(0, 35.9 + k * 0.75, 0), Vector3.ONE * (0.44 - k * 0.1), GOLD, BRONZE, 4, 8)
	# The face: a dish of blue in a ring of gold.
	l.prism(Vector3(0, y, 3.4), Vector3(0, y, 3.9), r + 0.8, r + 0.7, 32, GOLD)
	l.prism(Vector3(0, y, 3.9), Vector3(0, y, 4.0), r + 0.1, r + 0.1, 32, TILE.lerp(TILE_PALE, 0.25))
	for k in 60:
		var a := TAU * k / 60.0
		var big := k % 5 == 0
		l.turned_box(Vector3(sin(a) * (r - 0.4), y + cos(a) * (r - 0.4), 4.02), Vector3(0.16 if big else 0.07, 0.7 if big else 0.3, 0.05), GOLD if big else TILE_PALE, Basis(Vector3.BACK, -a))
	for k in 8:
		var a := TAU * k / 8.0
		l.turned_box(Vector3(sin(a) * 1.7, y + cos(a) * 1.7, 4.01), Vector3(0.8, 0.8, 0.05), TILE_PALE.darkened(0.2), Basis(Vector3.BACK, -a + PI * 0.25))
	b.solid(Vector3(0, 5.0, 0), Vector3(11.0, 10.0, 8.2))
	_keep(b, l)
	b.w.perches.append(AlhoraLand.CLOCK + Vector3(6.0, 33.2, 3.4))


## The crypts: a door of black stone in the side of a mound, wings of wall holding the sand off it.
func _crypts(b: MapBuilder) -> void:
	var l := _put(b, AlhoraLand.CRYPTS, PI) # (its front to the north)
	var dark := Color(0.2, 0.16, 0.14)
	l.box(Vector3(0, 2.6, -0.6), Vector3(9.0, 5.2, 2.4), dark)
	l.box(Vector3(0, 5.4, -0.4), Vector3(9.8, 0.6, 3.0), dark.lightened(0.08))
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 5.6, 1.8, 1.9), Vector3(1.2, 3.6, 6.4), dark.lightened(0.05))
		b.solid(Vector3(s * 5.6, 1.8, 1.9), Vector3(1.2, 3.6, 6.4))
		l.prism(Vector3(s * 3.1, 0, 1.0), Vector3(s * 3.1, 4.2, 1.0), 0.5, 0.42, 8, dark.lightened(0.14))
		for k in 3:
			l.box(Vector3(s * 3.1, 1.0 + k * 1.3, 1.0), Vector3(1.1, 0.14, 1.1), GOLD.darkened(0.3))
		b.solid(Vector3(s * 3.1, 2.0, 1.0), Vector3(0.9, 4.0, 0.9))
	arch(l, Vector3(0, 0, 0.62), 3.4, 1.9, 0.3, dark.lightened(0.2), GOLD.darkened(0.35), 0.4)
	l.box(Vector3(0, 1.9, 0.61), Vector3(3.3, 3.8, 0.06), Color(0.015, 0.013, 0.02))
	b.solid(Vector3(0, 2.6, -0.4), Vector3(9.0, 5.2, 2.2))
	_keep(b, l)
	var mound := _put(b, Vector3.ZERO)
	for k in 5:
		var at := Vector3(-9.0 + k * 4.5, 0, 70.0 + (k % 2) * 2.0)
		at.y = AlhoraLand.height(at.x, at.z, 0.0)
		mound.turned_box(at, Vector3(0.7, 2.2 + 0.5 * (k % 3), 0.35), dark.lightened(0.12), Basis(Vector3.UP, k * 0.9) * Basis(Vector3.BACK, 0.16 * (k % 3 - 1)))
	_keep(b, mound)


# --- As the sand has left it ------------------------------------------------------------------------------

func _now(b: MapBuilder) -> void:
	for i in AlhoraLand.HOUSES.size():
		_rng.seed = 700 + i
		_ruin(b, AlhoraLand.HOUSES[i], i)
	_rng.seed = 801
	for h: Array in AlhoraLand.HEAPS:
		var l := _put(b, Vector3(h[0], 0, h[1]))
		drift(l, Vector3(0, -0.2, 0), Vector3(h[2], h[4], h[3]), 0.0)
		drift(l, Vector3(float(h[2]) * 0.3, -0.3, float(h[3]) * 0.2), Vector3(float(h[2]) * 0.9, float(h[4]) * 0.72, float(h[3]) * 0.8), 0.5)
		for k in 3:
			l.turned_box(Vector3(_rng.randf_range(-1, 1) * h[2] * 0.4, float(h[4]) * 0.75, _rng.randf_range(-1, 1) * h[3] * 0.4), Vector3(0.9, 0.5, 0.6), LIME_DARK, Basis.from_euler(Vector3(_rng.randf() * 2.0, _rng.randf() * 3.0, 0.4)))
		b.solid(Vector3(0, float(h[4]) * 0.36, 0), Vector3(float(h[2]) * 1.5, float(h[4]) * 0.9, float(h[3]) * 1.55))
		_keep(b, l)
	_ruined_walls(b)
	_dry_house_of_water(b)
	_fallen_caravanserai(b)
	_fallen_palace(b)
	var l := _put(b, Vector3.ZERO)
	# What still shows of the paving, and sand lying against whatever stands.
	for k in 46:
		var along := _rng.randf_range(-40.0, 50.0)
		var across := _rng.randf_range(-3.6, 3.6)
		var at := Vector3(across, 0.0, along) if k % 2 else Vector3(along * 1.15, 0.0, across)
		if Vector2(at.x, at.z).length() < 5.0:
			continue
		l.turned_box(at, Vector3(_rng.randf_range(1.0, 2.0), 0.12, _rng.randf_range(1.0, 2.0)), LIME_DARK.lerp(SAND, _rng.randf() * 0.4), Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05)))
	for k in 9:
		var a := TAU * k / 9.0
		drift(l, Vector3(sin(a) * 2.9, -0.1, cos(a) * 2.9), Vector3(1.1, 0.42, 0.8), a)
	drift(l, AlhoraLand.WELL + Vector3(0.9, -0.1, 0.9), Vector3(1.6, 0.7, 1.4), 0.6)
	drift(l, AlhoraLand.MIRROR + Vector3(1.6, -0.1, 2.0), Vector3(2.6, 0.75, 1.6), 0.3)
	for at: Vector3 in [Vector3(-14, 0, 6), Vector3(14, 0, -4), Vector3(-58, 0, -2), Vector3(59, 0, 3), Vector3(7, 0, 56)]:
		_palm(l, at, _rng.randf_range(4.0, 6.5), true)
		b.w.add_round_solid(at + Vector3.UP * 1.5, 0.35, 3.0)
	_keep(b, l)
	# The Navy's landing: a tent and its crates, by the fire.
	b.stand_at(Transform3D(Basis(Vector3.UP, -0.8), Vector3(13.2, 0, -5.6)))
	CampanaBuilder.tent(b, 3.0)
	b.xf = Transform3D.IDENTITY


## One of the houses as it is: what is left of its four walls, gaps wide enough to walk through on two sides at
## least, sand in the rooms, a beam or two come down.
func _ruin(b: MapBuilder, h: Array, i: int) -> void:
	var turn: float = [0.0, PI * 0.5, PI, -PI * 0.5][int(h[5])]
	var wide: float = h[2] if int(h[5]) % 2 == 0 else h[3]
	var deep: float = h[3] if int(h[5]) % 2 == 0 else h[2]
	var tall: float = h[4]
	var l := _put(b, Vector3(h[0], 0, h[1]), turn)
	const T := 0.7
	var stone := LIME.lerp(OCHRE, 0.25 + 0.2 * _rng.randf()).darkened(0.12)
	var open := 0
	for side in 4: # 0 the front (+Z), then round
		var long := wide if side % 2 == 0 else deep
		var off := (deep if side % 2 == 0 else wide) * 0.5 - T * 0.5
		var frame := Basis(Vector3.UP, side * PI * 0.5)
		var gap := -1
		var pieces := 4
		if side == 0 or side == 2 or _rng.randf() < 0.45:
			gap = _rng.randi_range(1, 2)
			open += 1
		var step := long / pieces
		for k in pieces:
			var x := -long * 0.5 + (k + 0.5) * step
			if k == gap:
				# The gap, with a sill of rubble one walks over.
				for q in 3:
					l.turned_box(frame * Vector3(x + (q - 1) * step * 0.3, 0.08, off), Vector3(0.7, 0.26, 0.6), stone.darkened(0.1 * q), Basis.from_euler(Vector3(0.2 * q, _rng.randf() * 3.0, 0.15)))
				continue
			var up := tall * _rng.randf_range(0.28, 0.8) if k in [0, 3] else tall * _rng.randf_range(0.18, 0.55)
			up = maxf(up, 1.6)
			var size := Vector3(step + 0.02, up, T)
			l.turned_box(frame * Vector3(x, up * 0.5 - 0.1, off), size, stone.darkened(0.05 * (k % 2)), frame)
			b.solid(frame * Vector3(x, up * 0.5, off), Vector3(size.x, size.y, size.z) if side % 2 == 0 else Vector3(size.z, size.y, size.x))
			# Its broken top, in lumps; the tile that is left, low down.
			for q in 3:
				var lump := _rng.randf_range(0.35, 1.0)
				l.turned_box(frame * Vector3(x + (q - 1) * step * 0.32, up - 0.1 + lump * 0.32, off), Vector3(step * 0.36, lump, T * 0.92), stone.lightened(0.03 * q), frame * Basis(Vector3.BACK, _rng.randf_range(-0.3, 0.3)))
			if _rng.randf() < 0.5:
				l.turned_box(frame * Vector3(x, 1.0, off + T * 0.52), Vector3(step * 0.8, 0.42, 0.06), TILE.lerp(SAND, 0.25), frame)
			if _rng.randf() < 0.7:
				drift(l, frame * Vector3(x, -0.05, off + T * 0.7), Vector3(step * 0.6, _rng.randf_range(0.35, 0.9), 0.9), side * PI * 0.5)
	drift(l, Vector3(_rng.randf_range(-1.5, 1.5), -0.25, _rng.randf_range(-1.5, 1.5)), Vector3(wide * 0.36, 0.7, deep * 0.34), _rng.randf())
	for k in 2:
		var x := _rng.randf_range(-wide * 0.3, wide * 0.3)
		var a := Vector3(x, 0.1, _rng.randf_range(-0.4, 0.3) * deep)
		l.prism(a, a + Vector3(_rng.randf_range(-2.0, 2.0), _rng.randf_range(1.0, 2.4), 3.0 * (1.0 if k else -1.0)), 0.14, 0.12, 6, CEDAR_DARK)
	if i % 3 == 0: # a doorway still standing by itself
		arch(l, Vector3(-wide * 0.18, -0.2, 0.0), 2.4, 1.9, 0.6, stone.lightened(0.05), CLAY.lerp(stone, 0.4), 0.36)
		for s: float in [-1.0, 1.0]:
			b.solid(Vector3(-wide * 0.18 + s * 1.38, 1.4, 0.0), Vector3(0.4, 2.8, 0.6))
	_keep(b, l)
	if i % 4 == 1:
		b.w.cache_spots.append(Vector3(h[0], 0.1, h[1]))


## The city's wall, in the stumps the wind has left of it.
func _ruined_walls(b: MapBuilder) -> void:
	for run: Array in _wall_runs():
		var a: Vector3 = run[0]
		var c: Vector3 = run[1]
		var long := a.distance_to(c)
		var way := (c - a) / long
		var at := 3.0
		while at < long - 3.0:
			var piece := _rng.randf_range(4.0, 8.0)
			var tall := _rng.randf_range(1.4, 4.6)
			var l := _put(b, a + way * (at + piece * 0.5), atan2(-way.z, way.x))
			l.box(Vector3(0, tall * 0.5 - 0.3, 0), Vector3(piece, tall + 0.6, 1.5), OCHRE.darkened(0.12))
			for q in int(piece):
				l.turned_box(Vector3(-piece * 0.5 + q + 0.5, tall + 0.1, 0), Vector3(0.9, _rng.randf_range(0.3, 1.3), 1.3), OCHRE.darkened(_rng.randf() * 0.2), Basis(Vector3.BACK, _rng.randf_range(-0.3, 0.3)))
			drift(l, Vector3(0, -0.1, 1.2), Vector3(piece * 0.6, tall * 0.5, 1.7), 0.0)
			b.solid(Vector3(0, tall * 0.5, 0), Vector3(piece, tall, 1.5))
			_keep(b, l)
			at += piece + _rng.randf_range(4.0, 9.0)


## The wall's four stretches and the gates in it: [from, to].
static func _wall_runs() -> Array:
	var c := AlhoraLand.CITY
	return [[Vector3(-c.x, 0, c.y), Vector3(-5.5, 0, c.y)], [Vector3(5.5, 0, c.y), Vector3(c.x, 0, c.y)],
		[Vector3(-c.x, 0, -42.0), Vector3(-c.x, 0, -5.0)], [Vector3(-c.x, 0, 5.0), Vector3(-c.x, 0, c.y)],
		[Vector3(c.x, 0, -42.0), Vector3(c.x, 0, -5.0)], [Vector3(c.x, 0, 5.0), Vector3(c.x, 0, c.y)],
		[Vector3(-c.x, 0, -42.0), Vector3(-26.0, 0, -42.0)], [Vector3(26.0, 0, -42.0), Vector3(c.x, 0, -42.0)]]


func _dry_house_of_water(b: MapBuilder) -> void:
	var r := AlhoraLand.WATER
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	var l := _put(b, mid)
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var at := Vector3(-r.size.x * 0.5 + 1.4 + k * (r.size.x - 2.8) / 5.0, 0, side * (r.size.y * 0.5 - 2.6))
			var tall := _rng.randf_range(0.7, 3.4)
			l.prism(at - Vector3.UP * 0.2, at + Vector3.UP * tall, 0.42, 0.38, 9, LIME_PALE.lerp(SAND, 0.2))
			if tall < 2.0:
				l.turned_box(at + Vector3(0.9, 0.2, 0.5 * side), Vector3(2.2, 0.62, 0.62), LIME_PALE.lerp(SAND, 0.3), Basis(Vector3.UP, _rng.randf() * 2.0))
			b.w.add_round_solid(b.xf * (at + Vector3.UP), 0.48, 2.4)
			b.w.grid.block_box(b.xf * at, Vector3(0.9, 1, 0.9))
	# The great wheel, off its axle.
	var hub := Vector3(-r.size.x * 0.5 + 3.4, 2.2, 0.6)
	var lean := Basis(Vector3.BACK, 1.02)
	_noria(l, hub, lean, true)
	b.solid(hub - Vector3(0, 1.0, 0), Vector3(3.6, 2.6, 6.0))
	for k in 4:
		drift(l, Vector3(_rng.randf_range(-9.0, 9.0), -0.2, _rng.randf_range(-6.0, 6.0)), Vector3(3.0, 0.8, 2.0), _rng.randf() * 3.0)
	_keep(b, l)
	b.w.cache_spots.append(mid + Vector3(8.0, 0.1, 5.0))


## The wheel that lifted the river: rims, spokes and pots, round an axle along X.
static func _noria(l: LowPoly, hub: Vector3, turn: Basis, broken := false) -> void:
	const R := 3.3
	for side: float in [-0.55, 0.55]:
		for k in 16:
			if broken and k in [3, 4, 9]:
				continue
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			l.prism(hub + turn * Vector3(side, cos(a0) * R, sin(a0) * R), hub + turn * Vector3(side, cos(a1) * R, sin(a1) * R), 0.11, 0.11, 4, CEDAR)
			if k % 2 == 0:
				l.prism(hub + turn * Vector3(side * 0.6, 0, 0), hub + turn * Vector3(side, cos(a0) * R, sin(a0) * R), 0.09, 0.08, 4, CEDAR_DARK)
	for k in 16:
		if broken and k % 3 == 0:
			continue
		var a := TAU * k / 16.0
		l.turned_box(hub + turn * Vector3(0, cos(a) * R, sin(a) * R), Vector3(1.2, 0.36, 0.42), CLAY.darkened(0.1 * (k % 2)), turn * Basis(Vector3.RIGHT, a))
	l.prism(hub + turn * Vector3(-1.0, 0, 0), hub + turn * Vector3(1.0, 0, 0), 0.2, 0.2, 8, CEDAR_DARK)


func _fallen_caravanserai(b: MapBuilder) -> void:
	var r := AlhoraLand.CARAVAN
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	var l := _put(b, mid)
	for side: float in [-1.0, 1.0]:
		for k in 5:
			if (k * 3 + int(side)) % 4 == 0:
				continue
			var x := -r.size.x * 0.5 + 2.6 + k * (r.size.x - 5.2) / 4.0
			var tall := _rng.randf_range(1.6, 3.6)
			l.box(Vector3(x, tall * 0.5 - 0.1, side * (r.size.y * 0.5 - 0.5)), Vector3(3.4, tall, 0.8), OCHRE.darkened(0.1))
			b.solid(Vector3(x, tall * 0.5, side * (r.size.y * 0.5 - 0.5)), Vector3(3.4, tall, 0.8))
			drift(l, Vector3(x, -0.1, side * (r.size.y * 0.5 - 1.6)), Vector3(2.4, 0.9, 1.3), 0.0)
	for at: Vector3 in [Vector3(-6.0, 0, -4.0), Vector3(6.4, 0, 3.0)]: # what is left of a caravan
		for k in 6:
			l.prism(at + Vector3(k * 0.42, 0.0, -0.7), at + Vector3(k * 0.42, 1.1 - absf(k - 2.5) * 0.18, 0.0), 0.05, 0.05, 4, Color(0.7, 0.65, 0.54))
			l.prism(at + Vector3(k * 0.42, 1.1 - absf(k - 2.5) * 0.18, 0.0), at + Vector3(k * 0.42, 0.0, 0.7), 0.05, 0.05, 4, Color(0.7, 0.65, 0.54))
	_keep(b, l)
	b.w.cache_spots.append(mid + Vector3(0.0, 0.1, 5.0))


## The palace: its roof gone, its walls' tops broken, sand across the hours.
func _fallen_palace(b: MapBuilder) -> void:
	var r := AlhoraLand.HALL
	var l := _put(b, Vector3.ZERO)
	for k in 34:
		var side := k % 4
		var t := _rng.randf()
		var at := Vector3(lerpf(r.position.x, r.end.x, t), 7.6, r.position.y if side == 0 else r.end.y) if side < 2 else Vector3(r.position.x if side == 2 else r.end.x, 7.6, lerpf(r.position.y, r.end.y, t))
		if side == 1 and absf(at.x) < 5.5:
			continue
		l.turned_box(at + Vector3.UP * 0.2, Vector3(_rng.randf_range(1.0, 2.6), _rng.randf_range(0.5, 1.8), 1.15), LIME.darkened(0.1 + 0.1 * _rng.randf()), Basis(Vector3.UP, 0.0 if side < 2 else PI * 0.5) * Basis(Vector3.BACK, _rng.randf_range(-0.25, 0.25)))
	for k in 5:
		var at := Vector3(_rng.randf_range(-17.0, 17.0), 0.1, _rng.randf_range(-74.0, -48.0))
		if Vector2(at.x, at.z + 61.0).length() < 11.0:
			at.x = signf(at.x) * 15.5
		drift(l, at, Vector3(2.8, 0.55, 1.8), _rng.randf() * 3.0)
	for s: float in [-1.0, 1.0]:
		drift(l, Vector3(s * 18.4, -0.1, -72.0), Vector3(1.6, 2.4, 4.5), 0.0)
	_keep(b, l)
	# Upon the clock: its face cracked, sand down from it.
	var c := _put(b, AlhoraLand.CLOCK)
	for k in 5:
		var a := 0.5 + k * 1.2
		var from := Vector3(sin(a) * 0.6, AlhoraLand.FACE_Y + cos(a) * 0.6, 4.06)
		var mid := from + Vector3(sin(a + 0.2), cos(a + 0.2), 0) * 2.3
		var to := mid + Vector3(sin(a - 0.3), cos(a - 0.3), 0) * 2.2
		c.prism(from, mid, 0.03, 0.07, 4, Color(0.02, 0.02, 0.03))
		c.prism(mid, to, 0.07, 0.02, 4, Color(0.02, 0.02, 0.03))
	drift(c, Vector3(0, -0.3, 5.6), Vector3(6.0, 1.4, 2.2), 0.0)
	_keep(b, c)


# --- As it was on its last night -------------------------------------------------------------------------

func _then(b: MapBuilder) -> void:
	_paving(b)
	for i in AlhoraLand.HOUSES.size():
		_rng.seed = 300 + i
		_house(b, AlhoraLand.HOUSES[i], i)
	_rng.seed = 401
	_city_walls(b)
	_house_of_water(b)
	_caravanserai(b)
	_palace_dressed(b)
	_square_dressed(b)


func _paving(b: MapBuilder) -> void:
	var l := _put(b, Vector3.ZERO)
	const S := 2.5
	for i in range(-28, 29):
		for j in range(-18, 24):
			var at := Vector3(i * S, 0, j * S)
			var far := Vector2(at.x, at.z).length()
			var street := absf(at.x) < AlhoraLand.AVENUE and at.z > -44.0 and at.z < 58.0 or absf(at.z) < AlhoraLand.AVENUE and absf(at.x) < 66.0
			if not street and far > AlhoraLand.SQUARE_R + 1.0 or far < 3.4:
				continue
			var square := far < AlhoraLand.SQUARE_R + 1.0
			var tone := LIME_DARK.lerp(LIME, 0.2 + 0.25 * _rng.randf())
			if square and (i + j) % 2 == 0:
				tone = tone.lerp(CLAY, 0.35)
			l.box(at + Vector3(0, WALK - 0.1, 0), Vector3(S - 0.07, 0.2, S - 0.07), tone)
	for k in 8: # a ring of stars round the basin
		var a := TAU * k / 8.0
		star(l, Vector3(sin(a) * 7.4, WALK, cos(a) * 7.4), 0.95, TILE, WHITE, Basis(Vector3.UP, a))
	# A runnel of water down the middle of each avenue, between kerbs of tile.
	for run: Array in [[Vector3(0, 0, 8.0), Vector3(0, 0, 50.0)], [Vector3(0, 0, -8.0), Vector3(0, 0, -34.0)], [Vector3(9.5, 0, 0), Vector3(58.0, 0, 0)], [Vector3(-9.5, 0, 0), Vector3(-58.0, 0, 0)]]:
		var mid: Vector3 = ((run[0] as Vector3) + (run[1] as Vector3)) * 0.5
		var along := (run[1] as Vector3) - (run[0] as Vector3)
		var size := Vector3(maxf(absf(along.x), 0.5), 0.06, maxf(absf(along.z), 0.5))
		l.box(mid + Vector3.UP * (WALK + 0.015), size + (Vector3(0, 0, 0.36) if absf(along.x) > 1.0 else Vector3(0.36, 0, 0)), TILE)
		l.box(mid + Vector3.UP * (WALK + 0.03), size, WATER)
	_keep(b, l)


## A house as it was: lime over brick on a dark foot, a band of tile, a stepped parapet, a horseshoe door with
## its lamp, lit lattices, a balcony of cedar, and on some a room more, a dome or a tower to catch the wind.
func _house(b: MapBuilder, h: Array, i: int) -> void:
	var turn: float = [0.0, PI * 0.5, PI, -PI * 0.5][int(h[5])]
	var wide: float = h[2] if int(h[5]) % 2 == 0 else h[3]
	var deep: float = h[3] if int(h[5]) % 2 == 0 else h[2]
	var tall: float = h[4]
	var l := _put(b, Vector3(h[0], 0, h[1]), turn)
	var g := _glow(b)
	var lime: Color = [LIME, LIME_PALE, LIME.lerp(OCHRE, 0.45), LIME.lerp(CLAY, 0.2)][i % 4]
	l.box(Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep), lime)
	l.box(Vector3(0, 0.45, 0), Vector3(wide + 0.2, 0.9, deep + 0.2), LIME_DARK)
	l.box(Vector3(0, tall - 0.75, 0), Vector3(wide + 0.08, 0.42, deep + 0.08), TILE if i % 3 else TILE_PALE)
	l.box(Vector3(0, tall - 0.48, 0), Vector3(wide + 0.3, 0.14, deep + 0.3), LIME_PALE)
	b.solid(Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep))
	# The parapet: stepped teeth.
	for side in 4:
		var long := (wide if side % 2 == 0 else deep) - 0.6
		var off := (deep if side % 2 == 0 else wide) * 0.5 - 0.16
		var frame := Basis(Vector3.UP, side * PI * 0.5)
		var teeth := int(long / 1.5)
		for k in teeth:
			var x := -long * 0.5 + (k + 0.5) * long / teeth
			l.turned_box(frame * Vector3(x, tall + 0.18, off), Vector3(0.95, 0.36, 0.3), lime, frame)
			l.turned_box(frame * Vector3(x, tall + 0.5, off), Vector3(0.45, 0.3, 0.3), lime, frame)
	var face := deep * 0.5
	# The door.
	var dx := wide * (0.2 if i % 2 else -0.2)
	arch(l, Vector3(dx, 0, face + 0.06), 1.7, 1.75, 0.3, LIME_PALE, [CLAY, TILE, OCHRE][i % 3], 0.26)
	l.box(Vector3(dx, 1.3, face + 0.03), Vector3(1.66, 2.6, 0.12), CEDAR if i % 2 else Color(0.08, 0.24, 0.3))
	for k in 6:
		l.ovoid(Vector3(dx - 0.45 + 0.9 * (k % 2), 0.7 + 0.6 * (k / 2), face + 0.1), Vector3(0.07, 0.07, 0.04), GOLD, BRONZE, 3, 6)
	l.prism(Vector3(dx + 1.35, 2.75, face), Vector3(dx + 1.35, 2.85, face + 0.6), 0.04, 0.03, 5, BRONZE)
	l.prism(Vector3(dx + 1.35, 2.62, face + 0.6), Vector3(dx + 1.35, 2.78, face + 0.6), 0.2, 0.04, 6, GOLD)
	g.prism(Vector3(dx + 1.35, 2.24, face + 0.6), Vector3(dx + 1.35, 2.62, face + 0.6), 0.1, 0.19, 6, LAMP)
	_lamp(b, Vector3(dx + 1.35, 2.4, face + 0.85))
	# Windows, lit behind their lattice, on the front and round.
	for side in 4:
		var long := wide if side % 2 == 0 else deep
		var off := (deep if side % 2 == 0 else wide) * 0.5
		var frame := Basis(Vector3.UP, side * PI * 0.5)
		for k in int(long / 3.6):
			var x := -long * 0.5 + 1.9 + k * 3.6
			if side == 0 and absf(x - dx) < 1.8:
				continue
			for y: float in ([1.9, tall - 2.2] if tall > 6.4 else [minf(2.4, tall - 1.9)]):
				if _rng.randf() < 0.22:
					continue
				var lit := _rng.randf() < 0.55
				l.turned_box(frame * Vector3(x, y, off + 0.03), Vector3(1.0, 1.3, 0.14), LIME_PALE, frame)
				if lit:
					g.turned_box(frame * Vector3(x, y, off + 0.1), Vector3(0.74, 1.04, 0.04), LAMP.darkened(0.12 + 0.2 * _rng.randf()), frame)
				else:
					l.turned_box(frame * Vector3(x, y, off + 0.1), Vector3(0.74, 1.04, 0.04), Color(0.05, 0.05, 0.07), frame)
				for q in 3:
					l.turned_box(frame * Vector3(x - 0.24 + q * 0.24, y, off + 0.13), Vector3(0.05, 1.04, 0.04), CEDAR_DARK, frame)
					l.turned_box(frame * Vector3(x, y - 0.32 + q * 0.32, off + 0.13), Vector3(0.74, 0.05, 0.04), CEDAR_DARK, frame)
	# A balcony of cedar lattice over the street, or an awning.
	var bx := -dx * 1.1
	if tall > 6.8:
		l.box(Vector3(bx, tall * 0.62, face + 0.55), Vector3(2.8, 2.3, 1.1), CEDAR)
		for k in 7:
			l.box(Vector3(bx - 1.2 + k * 0.4, tall * 0.62, face + 1.12), Vector3(0.09, 2.0, 0.05), CEDAR_DARK)
		for k in 4:
			l.box(Vector3(bx, tall * 0.62 - 0.8 + k * 0.5, face + 1.13), Vector3(2.7, 0.07, 0.05), CEDAR_DARK)
			g.box(Vector3(bx, tall * 0.62 - 0.55 + k * 0.4, face + 1.105), Vector3(2.4, 0.2, 0.01), LAMP.darkened(0.45))
		l.box(Vector3(bx, tall * 0.62 + 1.25, face + 0.6), Vector3(3.1, 0.16, 1.4), TILE)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(bx + s * 1.1, tall * 0.62 - 1.9, face), Vector3(bx + s * 1.1, tall * 0.62 - 1.1, face + 0.9), 0.09, 0.11, 5, CEDAR_DARK)
	else:
		var cloth: Color = CLOTHS[i % 4]
		for k in 6:
			l.turned_box(Vector3(bx - 1.25 + k * 0.5, 2.75, face + 0.85), Vector3(0.5, 0.05, 1.9), cloth if k % 2 else LIME_PALE, Basis(Vector3.RIGHT, 0.32))
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(bx + s * 1.4, 0, face + 1.72), Vector3(bx + s * 1.4, 2.5, face + 1.72), 0.05, 0.05, 5, CEDAR)
		for k in 3: # wares under it: jars, a basket of oranges
			l.ovoid(Vector3(bx - 0.9 + k * 0.8, 0.42, face + 0.6), Vector3(0.28, 0.42, 0.28), [CLAY, OCHRE, TILE][(i + k) % 3], CLAY.darkened(0.4), 5, 8)
	# On the roof.
	match i % 5:
		0:
			l.box(Vector3(wide * 0.2, tall + 1.3, -deep * 0.18), Vector3(wide * 0.45, 2.6, deep * 0.45), lime.darkened(0.05))
			l.box(Vector3(wide * 0.2, tall + 2.5, -deep * 0.18), Vector3(wide * 0.47, 0.24, deep * 0.47), TILE)
		1:
			l.prism(Vector3(-wide * 0.15, tall, 0), Vector3(-wide * 0.15, tall + 0.8, 0), 2.3, 2.2, 10, LIME_PALE)
			l.ovoid(Vector3(-wide * 0.15, tall + 0.8, 0), Vector3(2.15, 2.1, 2.15), TILE_PALE, TILE, 7, 12)
			l.prism(Vector3(-wide * 0.15, tall + 2.8, 0), Vector3(-wide * 0.15, tall + 3.8, 0), 0.08, 0.0, 5, GOLD)
		2:
			var at := Vector3(-wide * 0.3, tall, -deep * 0.28)
			l.box(at + Vector3.UP * 1.8, Vector3(1.8, 3.6, 1.8), lime.darkened(0.06))
			for k in 3:
				l.box(at + Vector3(-0.5 + k * 0.5, 2.9, 0.91), Vector3(0.24, 1.0, 0.06), CEDAR_DARK)
			l.box(at + Vector3.UP * 3.7, Vector3(2.1, 0.22, 2.1), LIME_PALE)
		3:
			for k in 4:
				l.prism(Vector3(-wide * 0.3 + (k % 2) * wide * 0.55, tall, -deep * 0.25 + (k / 2) * deep * 0.45), Vector3(-wide * 0.3 + (k % 2) * wide * 0.55, tall + 2.1, -deep * 0.25 + (k / 2) * deep * 0.45), 0.06, 0.06, 5, CEDAR)
			l.box(Vector3(-wide * 0.025, tall + 2.1, -deep * 0.025), Vector3(wide * 0.62, 0.06, deep * 0.52), CLOTHS[(i + 1) % 4])
	if i % 2 == 0:
		l.prism(Vector3(dx - 1.6, 0, face + 0.8), Vector3(dx - 1.6, 0.6, face + 0.8), 0.3, 0.42, 8, CLAY)
		_orange_tree(l, Vector3(dx - 1.6, 0.4, face + 0.8), 0.62)
	b.shine(g)
	_keep(b, l)


func _city_walls(b: MapBuilder) -> void:
	for run: Array in _wall_runs():
		var a: Vector3 = run[0]
		var c: Vector3 = run[1]
		var long := a.distance_to(c)
		var way := (c - a) / long
		var l := _put(b, (a + c) * 0.5, atan2(-way.z, way.x))
		l.box(Vector3(0, 2.6, 0), Vector3(long, 5.2, 1.7), OCHRE)
		l.box(Vector3(0, 0.6, 0), Vector3(long, 1.2, 2.1), OCHRE.darkened(0.2))
		l.box(Vector3(0, 4.7, 0), Vector3(long, 0.3, 1.86), LIME_PALE)
		var teeth := int(long / 1.7)
		for k in teeth:
			var x := -long * 0.5 + (k + 0.5) * long / teeth
			l.box(Vector3(x, 5.55, 0), Vector3(0.95, 0.7, 1.5), OCHRE)
			l.gable(Vector3(x - 0.47, 5.9, 0), Vector3(x + 0.47, 5.9, 0), Vector3(x, 6.4, 0), OCHRE.lightened(0.05))
		b.solid(Vector3(0, 2.8, 0), Vector3(long, 5.6, 1.7))
		_keep(b, l)
		for end: Vector3 in [a, c]:
			if absf(end.x) > 60.0 and (absf(end.z) > 41.0):
				continue
			var t := _put(b, end)
			t.box(Vector3(0, 3.6, 0), Vector3(3.2, 7.2, 3.2), OCHRE.darkened(0.06))
			t.box(Vector3(0, 7.0, 0), Vector3(3.7, 0.5, 3.7), LIME_PALE)
			for k in 8:
				var q := TAU * k / 8.0
				t.box(Vector3(signf(sin(q + 0.2)) * 1.5 if absf(sin(q)) > 0.4 else 0.0, 7.6, signf(cos(q + 0.2)) * 1.5 if absf(cos(q)) > 0.4 else 0.0), Vector3(0.8, 0.7, 0.8), OCHRE)
			t.box(Vector3(0, 5.2, 0), Vector3(3.3, 0.6, 3.3), TILE)
			b.solid(Vector3(0, 3.6, 0), Vector3(3.2, 7.2, 3.2))
			var g := _glow(b)
			g.prism(Vector3(0, 7.7, 0), Vector3(0, 8.3, 0), 0.3, 0.42, 6, LAMP)
			b.shine(g)
			_lamp(b, Vector3(0, 8.1, 0), 2.6, 13.0, 2.0)
			_keep(b, t)
	# Over the south gate.
	var l := _put(b, Vector3(0, 0, AlhoraLand.CITY.y))
	arch(l, Vector3(0, 0, 0), 6.4, 3.2, 1.5, LIME_PALE, CLAY, 0.7)
	l.box(Vector3(0, 7.9, 0), Vector3(8.4, 1.0, 1.5), OCHRE)
	_keep(b, l)


func _house_of_water(b: MapBuilder) -> void:
	var r := AlhoraLand.WATER
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	var l := _put(b, mid)
	var g := _glow(b)
	l.box(Vector3(0, WALK - 0.1, 0), Vector3(r.size.x, 0.2, r.size.y), LIME_DARK)
	for side: float in [-1.0, 1.0]:
		var z := side * (r.size.y * 0.5 - 2.6)
		for k in 6:
			var x := -r.size.x * 0.5 + 1.4 + k * (r.size.x - 2.8) / 5.0
			l.prism(Vector3(x, 0, z), Vector3(x, 3.0, z), 0.36, 0.3, 9, LIME_PALE)
			l.prism(Vector3(x, 3.0, z), Vector3(x, 3.4, z), 0.34, 0.6, 8, GOLD if k % 2 else TILE)
			b.w.add_round_solid(b.xf * Vector3(x, 1.6, z), 0.45, 3.2)
			b.w.grid.block_box(b.xf * Vector3(x, 0, z), Vector3(0.9, 1, 0.9))
			if k < 5:
				var gap := (r.size.x - 2.8) / 5.0
				for q in 9:
					var a := PI * (q + 0.5) / 9.0
					l.turned_box(Vector3(x + gap * 0.5 + cos(a) * gap * 0.42, 3.4 + sin(a) * gap * 0.3, z), Vector3(gap * 0.2, 0.34, 0.5), LIME_PALE if q % 2 else CLAY, Basis(Vector3.BACK, a - PI * 0.5))
		l.box(Vector3(0, 5.3, z), Vector3(r.size.x, 0.9, 0.7), LIME)
		l.box(Vector3(0, 5.5, z), Vector3(r.size.x + 0.1, 0.3, 0.78), TILE)
		l.turned_box(Vector3(0, 6.1, side * (r.size.y * 0.5 - 1.1)), Vector3(r.size.x + 0.8, 0.24, 4.0), CLAY, Basis(Vector3.RIGHT, side * 0.24))
		for k in 3:
			var at := Vector3(-r.size.x * 0.32 + k * r.size.x * 0.32, 4.4, z)
			g.prism(at + Vector3.DOWN * 0.35, at, 0.12, 0.2, 6, LAMP)
			l.prism(at, at + Vector3.UP * 0.7, 0.02, 0.02, 4, BRONZE)
			_lamp(b, at, 2.2, 8.0)
	# The long pool, and the channel the wheel feeds.
	l.box(Vector3(2.0, 0.22, 0), Vector3(17.0, 0.44, 0.5) + Vector3(0, 0, 6.6), LIME_PALE)
	l.box(Vector3(2.0, 0.3, 0), Vector3(16.2, 0.36, 6.3), WATER)
	b.solid(Vector3(2.0, 0.3, 2.0) + Vector3(0, 0, 1.4), Vector3(17.0, 0.6, 0.4))
	b.solid(Vector3(2.0, 0.3, -3.4), Vector3(17.0, 0.6, 0.4))
	b.no_walk(Vector3(2.0, 0, 0), Vector3(17.0, 1, 6.8))
	b.shine(g)
	_keep(b, l)
	# The two sluices: a gate in its frame, and the hand-wheel that lifts it.
	for at: Vector3 in AlhoraLand.SLUICES:
		var q := _put(b, at + Vector3(0, 0, -1.5))
		for s: float in [-1.0, 1.0]:
			q.box(Vector3(s * 1.1, 1.1, 0), Vector3(0.3, 2.2, 0.4), LIME_PALE)
		q.box(Vector3(0, 2.2, 0), Vector3(2.7, 0.3, 0.5), TILE)
		q.box(Vector3(0, 0.8, 0), Vector3(1.9, 1.5, 0.16), CEDAR)
		for k in 3:
			q.box(Vector3(0, 0.35 + k * 0.45, 0.09), Vector3(1.9, 0.1, 0.05), GOLD)
		q.prism(Vector3(0, 1.4, 0.1), Vector3(0, 2.05, 0.1), 0.05, 0.05, 6, BRONZE)
		for k in 10:
			var a := TAU * k / 10.0
			q.turned_box(Vector3(sin(a) * 0.5, 1.5 + cos(a) * 0.5, 0.42), Vector3(0.34, 0.08, 0.08), GOLD, Basis(Vector3.BACK, -a))
			if k % 2 == 0:
				q.prism(Vector3(0, 1.5, 0.42), Vector3(sin(a) * 0.5, 1.5 + cos(a) * 0.5, 0.42), 0.035, 0.03, 5, BRONZE)
		q.prism(Vector3(0, 1.5, 0.1), Vector3(0, 1.5, 0.48), 0.09, 0.09, 8, GOLD)
		b.solid(Vector3(0, 1.1, 0), Vector3(2.6, 2.2, 0.5))
		_keep(b, q)
	# The wheel turns: it is a thing by itself.
	var hub := mid + Vector3(-r.size.x * 0.5 + 3.4, 3.2, 0.0)
	var wheel := MeshInstance3D.new()
	var n := LowPoly.new()
	_noria(n, Vector3.ZERO, Basis.IDENTITY)
	wheel.mesh = n.commit()
	wheel.position = hub
	wheel.name = "Noria"
	b.w.add_child(wheel)
	b.xf = Transform3D(Basis.IDENTITY, hub)
	b.solid(Vector3(0, -1.6, 0), Vector3(1.6, 3.2, 5.6))
	b.xf = Transform3D.IDENTITY


func _caravanserai(b: MapBuilder) -> void:
	var r := AlhoraLand.CARAVAN
	var mid := Vector3(r.get_center().x, 0, r.get_center().y)
	var l := _put(b, mid)
	var g := _glow(b)
	var hx := r.size.x * 0.5
	var hz := r.size.y * 0.5
	l.box(Vector3(0, WALK - 0.1, 0), Vector3(r.size.x, 0.2, r.size.y), OCHRE.darkened(0.25))
	# Its wall, open to the west and the south; an arcade inside with a floor above.
	var walls := [[Vector3(0, 0, -hz + 0.4), Vector3(r.size.x, 5.6, 0.8)], [Vector3(hx - 0.4, 0, 0), Vector3(0.8, 5.6, r.size.y)],
		[Vector3(-hx + 0.4, 0, -6.6), Vector3(0.8, 5.6, 8.8)], [Vector3(-hx + 0.4, 0, 6.6), Vector3(0.8, 5.6, 8.8)],
		[Vector3(-7.6, 0, hz - 0.4), Vector3(10.8, 5.6, 0.8)], [Vector3(7.6, 0, hz - 0.4), Vector3(10.8, 5.6, 0.8)]]
	for one: Array in walls:
		l.box((one[0] as Vector3) + Vector3.UP * 2.8, one[1], LIME.lerp(OCHRE, 0.4))
		l.box((one[0] as Vector3) + Vector3.UP * 4.9, (one[1] as Vector3) * Vector3(1, 0, 1) + Vector3(0.12, 0.4, 0.12), TILE)
		b.solid((one[0] as Vector3) + Vector3.UP * 2.8, one[1])
	arch(l, Vector3(0, 0, hz - 0.4), 3.6, 2.1, 0.9, LIME_PALE, CLAY, 0.45)
	for s: float in [-1.0, 1.0]:
		for k in 5:
			var at := Vector3(-hx + 3.4 + k * 4.8, 0, s * (hz - 3.4))
			if absf(at.x) < 3.0 and s > 0.0:
				continue
			l.box(at + Vector3.UP * 1.5, Vector3(0.7, 3.0, 0.7), LIME_PALE)
			b.solid(at + Vector3.UP * 1.5, Vector3(0.7, 3.0, 0.7))
			if k % 2 == 0:
				g.prism(at + Vector3(0, 2.3, -s * 0.6), at + Vector3(0, 2.62, -s * 0.6), 0.1, 0.18, 6, LAMP)
				_lamp(b, at + Vector3(0, 2.5, -s * 0.8), 2.0, 8.0)
		l.box(Vector3(0 if s < 0 else 7.6, 3.2, s * (hz - 2.0)), Vector3(r.size.x - 1.6 if s < 0 else 9.0, 0.3, 3.4), CEDAR)
	# Bales, saddles, and three camels lying down.
	for k in 9:
		var at := Vector3(-8.0 + (k % 5) * 1.3, 0.45, -hz + 2.0 + (k / 5) * 1.0)
		l.turned_box(at, Vector3(1.0, 0.8, 0.8), CLOTHS[k % 4], Basis(Vector3.UP, 0.2 * (k % 3)))
		l.box(at, Vector3(1.04, 0.1, 0.84), CEDAR_DARK)
	for k in 3:
		var at := Vector3(7.0 - k * 3.4, 0, -2.4 + (k % 2) * 3.2)
		_camel(l, at, 0.6 + k * 1.3)
		b.solid(at + Vector3.UP * 0.6, Vector3(1.8, 1.2, 1.8))
	b.shine(g)
	_keep(b, l)


func _camel(l: LowPoly, at: Vector3, turn: float) -> void:
	var t := Basis(Vector3.UP, turn)
	var coat := Color(0.5, 0.35, 0.2)
	l.ovoid(at + Vector3.UP * 0.62, Vector3(0.55, 0.5, 1.0), coat, coat.darkened(0.3), 6, 10, t)
	l.ovoid(at + Vector3.UP * 1.12, Vector3(0.3, 0.42, 0.42), coat.lightened(0.04), coat, 5, 8, t)
	l.prism(at + t * Vector3(0, 0.6, 0.8), at + t * Vector3(0, 0.75, 1.45), 0.2, 0.16, 7, coat)
	l.prism(at + t * Vector3(0, 0.7, 1.4), at + t * Vector3(0, 1.75, 1.6), 0.17, 0.12, 7, coat)
	l.ovoid(at + t * Vector3(0, 1.82, 1.78), Vector3(0.14, 0.15, 0.32), coat, coat.darkened(0.25), 5, 8, t)
	for s: float in [-1.0, 1.0]:
		l.prism(at + t * Vector3(s * 0.45, 0.14, 0.5), at + t * Vector3(s * 0.45, 0.14, -0.3), 0.12, 0.09, 6, coat.darkened(0.1))
		l.prism(at + t * Vector3(s * 0.08, 1.95, 1.62), at + t * Vector3(s * 0.13, 2.08, 1.56), 0.04, 0.0, 4, coat)
	l.turned_box(at + Vector3.UP * 0.95, Vector3(1.14, 0.1, 0.8), CLOTHS[0], t)


## The hall on that night: hung with lamps, its floor swept, a roof of cedar over the sides, banners.
func _palace_dressed(b: MapBuilder) -> void:
	var r := AlhoraLand.HALL
	var l := _put(b, Vector3.ZERO)
	var g := _glow(b)
	l.box(Vector3(0, 0.0, r.get_center().y), Vector3(r.size.x - 1.2, 0.03, r.size.y - 1.2), LIME_DARK.lerp(TILE, 0.12))
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 14.6, 7.5, r.get_center().y), Vector3(10.6, 0.3, r.size.y), CEDAR_DARK)
		l.box(Vector3(s * 9.5, 6.4, r.get_center().y), Vector3(0.8, 1.9, r.size.y - 2.0), LIME)
		l.box(Vector3(s * 9.5, 6.4, r.get_center().y), Vector3(0.9, 0.5, r.size.y - 2.0), TILE)
		for k in 4:
			var z := r.end.y - 6.0 - k * 6.8
			var at := Vector3(s * 9.5, 0, z)
			g.prism(at + Vector3(-s * 1.0, 3.1, 0), at + Vector3(-s * 1.0, 3.5, 0), 0.14, 0.24, 6, LAMP)
			l.prism(at + Vector3(-s * 0.5, 3.6, 0), at + Vector3(-s * 1.0, 3.6, 0), 0.04, 0.04, 4, GOLD)
			_lamp(b, at + Vector3(-s * 1.2, 3.3, 0), 2.4, 10.0)
			l.box(Vector3(s * 19.3, 4.2, z), Vector3(0.08, 4.2, 2.4), CLOTHS[(k + (1 if s > 0 else 0)) % 2])
			star(l, Vector3(s * 19.24, 4.6, z), 0.5, GOLD, WHITE, Basis(Vector3.BACK, PI * 0.5))
		for k in 11:
			l.box(Vector3(s * (r.end.x - 0.3), 8.1, r.position.y + 1.6 + k * 3.1), Vector3(1.0, 1.0, 1.4), LIME)
			l.box(Vector3(s * (r.end.x - 0.3), 8.8, r.position.y + 1.6 + k * 3.1), Vector3(1.0, 0.5, 0.6), LIME)
	for k in 12:
		if absf(-18.0 + k * 3.27) > 5.0:
			l.box(Vector3(-18.0 + k * 3.27, 8.1, r.end.y), Vector3(1.4, 1.0, 1.0), LIME)
	# Two braziers before the throne, and rows of oranges in the forecourt.
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 5.0, 0.0, -71.0), Vector3(s * 5.0, 1.1, -71.0), 0.16, 0.5, 8, GOLD)
		g.ovoid(Vector3(s * 5.0, 1.3, -71.0), Vector3(0.36, 0.45, 0.36), LAMP, Color(1.0, 0.4, 0.1), 4, 7)
		_lamp(b, Vector3(s * 5.0, 1.8, -71.0), 3.2, 13.0, 2.4)
		for k in 3:
			_orange_tree(l, Vector3(s * (8.0 + k * 4.4), 0, -39.5), 0.95)
			b.w.add_round_solid(Vector3(s * (8.0 + k * 4.4), 0.8, -39.5), 0.3, 1.6)
	b.shine(g)
	_keep(b, l)
	# The face of the clock, lit from behind.
	var c := _put(b, AlhoraLand.CLOCK)
	var cg := _glow(b)
	for k in 12:
		var a := TAU * k / 12.0
		cg.ovoid(Vector3(sin(a) * (AlhoraLand.FACE_R - 1.15), AlhoraLand.FACE_Y + cos(a) * (AlhoraLand.FACE_R - 1.15), 4.1), Vector3(0.2, 0.2, 0.06), LAMP, LAMP, 3, 7)
	for x: float in [-3.4, 0.0, 3.4]:
		cg.box(Vector3(x, 10.4, 3.84), Vector3(1.0, 2.4, 0.04), LAMP.darkened(0.15))
		arch(c, Vector3(x, 9.0, 3.86), 1.2, 1.5, 0.2, LIME_PALE, TILE, 0.2)
	_lamp(b, Vector3(0, AlhoraLand.FACE_Y, 6.5), 3.6, 18.0, 5.0)
	b.shine(cg)
	_keep(b, c)


## The cord a string of lamps hangs from, from half-way to its neighbour on each side.
static func _cord(l: LowPoly, at: Vector3, step: Vector3, k: int) -> void:
	var y := func(f: float) -> float: return 5.0 - sin(clampf(f, 0.0, 1.0) * PI) * 0.9 + 0.36
	var a := at - step * 0.5
	var b := at + step * 0.5
	a.y = y.call(k / 7.0)
	b.y = y.call((k + 1) / 7.0)
	l.prism(a, b, 0.018, 0.018, 3, CEDAR_DARK)


## The square: orange trees, lamps on posts, stalls, the water playing.
func _square_dressed(b: MapBuilder) -> void:
	var l := _put(b, Vector3.ZERO)
	var g := _glow(b)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var at := Vector3(sin(a), 0, cos(a)) * 11.6
		if at.distance_to(AlhoraLand.MIRROR) < 4.5 or at.distance_to(AlhoraLand.WELL) < 3.6 or at.distance_to(AlhoraLand.FIRE) < 3.6:
			continue
		l.prism(at, at + Vector3.UP * 0.5, 1.0, 1.0, 8, LIME_PALE)
		l.prism(at + Vector3.UP * 0.5, at + Vector3.UP * 0.54, 0.86, 0.86, 8, CEDAR_DARK)
		_orange_tree(l, at + Vector3.UP * 0.4, 1.15)
		b.solid(at + Vector3.UP * 0.5, Vector3(1.7, 1.0, 1.7))
	for k in 4:
		var a := TAU * k / 4.0 + PI * 0.25
		var at := Vector3(sin(a), 0, cos(a)) * 6.2
		l.prism(at, at + Vector3.UP * 0.4, 0.3, 0.2, 8, BRONZE)
		l.prism(at + Vector3.UP * 0.4, at + Vector3.UP * 2.9, 0.07, 0.06, 6, BRONZE)
		l.prism(at + Vector3.UP * 3.42, at + Vector3.UP * 3.72, 0.3, 0.0, 6, GOLD)
		g.prism(at + Vector3.UP * 2.9, at + Vector3.UP * 3.42, 0.16, 0.28, 6, LAMP)
		_lamp(b, at + Vector3.UP * 3.2, 2.8, 12.0, 2.0)
		b.solid(at + Vector3.UP, Vector3(0.4, 2.0, 0.4))
	# Strings of lamps across the avenues.
	for z: float in [18.0, 32.0, 46.0, -20.0]:
		for k in 7:
			var f := (k + 0.5) / 7.0
			var at := Vector3(lerpf(-5.4, 5.4, f), 5.0 - sin(f * PI) * 0.9, z)
			_cord(l, at, Vector3(10.8 / 7.0, 0, 0), k)
			g.prism(at, at + Vector3.UP * 0.34, 0.08, 0.15, 6, LAMP if k % 2 else Color(0.4, 0.85, 1.0))
		_lamp(b, Vector3(0, 4.0, z), 2.0, 10.0, 0.0)
	for x: float in [24.0, 40.0, 54.0, -24.0, -44.0]:
		for k in 7:
			var f := (k + 0.5) / 7.0
			var at := Vector3(x, 5.0 - sin(f * PI) * 0.9, lerpf(-5.0, 5.0, f))
			_cord(l, at, Vector3(0, 0, 10.0 / 7.0), k)
			g.prism(at, at + Vector3.UP * 0.34, 0.08, 0.15, 6, LAMP if k % 2 else Color(1.0, 0.45, 0.3))
		_lamp(b, Vector3(x, 4.0, 0), 2.0, 10.0, 0.0)
	for at: Vector3 in [Vector3(-14, 0, 6), Vector3(14.6, 0, -2.0), Vector3(-58, 0, -2.4), Vector3(59, 0, 2.6), Vector3(7, 0, 56), Vector3(-7, 0, 56)]:
		_palm(l, at, 6.4)
		b.w.add_round_solid(at + Vector3.UP * 1.5, 0.35, 3.0)
	b.shine(g)
	_keep(b, l)
