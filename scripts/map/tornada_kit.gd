@tool
class_name TornadaKit
extends EndinsWorks
## What Tornada is put together from (docs/TORNADA.md): town houses of white stone, plaster and broken tile, iron and
## coloured glass, as Valencia built its markets and stations in 1910. MapTornada says where each goes.
## Each district has two faces (TornadaFaces): what is only there while it is the Empire's, and what the Ferrals put
## up. A piece built while `face` is OURS or THEIRS belongs to that one; otherwise it is always there.

const STONE := Color(0.8, 0.775, 0.73)
const STONE_DARK := Color(0.6, 0.575, 0.54)
const STONE_PALE := Color(0.9, 0.88, 0.84)
const RENDERS := [Color(0.84, 0.78, 0.66), Color(0.8, 0.62, 0.54), Color(0.66, 0.74, 0.68), Color(0.82, 0.71, 0.5), Color(0.64, 0.7, 0.77), Color(0.83, 0.8, 0.76)]
const TILES := [Color(0.1, 0.32, 0.6), Color(0.14, 0.52, 0.5), Color(0.92, 0.6, 0.14), Color(0.94, 0.9, 0.8), Color(0.72, 0.2, 0.14), Color(0.3, 0.6, 0.8), Color(0.24, 0.5, 0.2)]
const ROOFS := [Color(0.12, 0.29, 0.44), Color(0.13, 0.37, 0.34), Color(0.5, 0.26, 0.17), Color(0.2, 0.22, 0.3)]
const GREEN_IRON := Color(0.09, 0.2, 0.18)
const BLACK_IRON := Color(0.115, 0.115, 0.135)
const RUST := Color(0.36, 0.19, 0.11)
const GOLD_ := Color(0.88, 0.66, 0.26)
const PANE := Color(0.07, 0.085, 0.12) # a window with nobody behind it
const LIT_PANES := [Color(1.0, 0.8, 0.48), Color(1.0, 0.72, 0.38), Color(1.0, 0.88, 0.62), Color(0.72, 0.9, 0.86)]
const RED := Color(1.0, 0.26, 0.1) # and their lamps
const NAVY_CLOTH := Color(0.1, 0.17, 0.38)
const THEIR_CLOTH := Color(0.42, 0.075, 0.055)

const GROUND_FLOOR := 3.7
const FLOOR_TALL := 3.15

var panes := {} # district -> [[where and how it faces, how big], …], for whoever lights them


func land(t: Terrain, _at: Transform3D) -> void:
	t.shape = TornadaLand.height
	t.tier = TornadaLand.tier
	t.tier_height = TornadaLand.tier_height
	t.seen = TornadaLand.seen
	t.paint = TornadaLand.colour


## (Endins' own way, but a street hides more than a terrace does: what is small is let go sooner, and what climbs the
## walls is kept in between.)
const SMALL_SEEN: Array[float] = [34.0, 48.0, 110.0]
const LEAFY_SEEN: Array[float] = [60.0, 84.0, 170.0]
var _leafy := {}

func _on_walls(b: MapBuilder) -> LowPoly:
	var key := Vector2i(floori(b.xf.origin.x / 48.0), floori(b.xf.origin.z / 48.0))
	if not _leafy.has(key):
		_leafy[key] = LowPoly.built()
	(_leafy[key] as LowPoly).base = b.xf
	return _leafy[key]


func _lay_details(b: MapBuilder) -> void:
	b.xf = Transform3D.IDENTITY
	for all: Array in [[_details, SMALL_SEEN], [_leafy, LEAFY_SEEN]]:
		for key: Vector2i in all[0]:
			var mi := b.add(all[0][key])
			mi.set_meta(StaticBatch.TILL, (all[1] as Array[float])[clampi(Game.quality, 0, 2)])
			if all[0] == _leafy:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(all[0] as Dictionary).clear()


func _begin(i: int) -> void:
	_r = i
	_taken.clear()
	var c := TornadaLand.centre(i)
	var o := TornadaLand.outward(i)
	var z := Vector3(o.x, 0, o.y)
	_f = Transform3D(Basis(Vector3.UP.cross(z), Vector3.UP, z), Vector3(c.x, TornadaLand.level(i), c.y))


func _free(u: float, v: float, wide: float) -> bool:
	return not TornadaLand.in_the_way(_r, u, v, wide) and not _taken.any(func(t: Vector3) -> bool: return Vector2(t.x - u, t.y - v).length() < t.z + wide)


## A pane, seen by whoever lights it and drawn dark here.
func _pane(l: LowPoly, frame: Transform3D, size: Vector2) -> void:
	if not panes.has(_r):
		panes[_r] = []
	(panes[_r] as Array).append([frame, size])
	_quad(l, frame, size, PANE)


func _mesh_of(l: LowPoly) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = l.commit()
	return mi


static func _quad(l: LowPoly, frame: Transform3D, size: Vector2, col: Color) -> void:
	var was := l.base
	l.base = Transform3D.IDENTITY
	var x := frame.basis.x * size.x * 0.5
	var y := frame.basis.y * size.y * 0.5
	var o := frame.origin
	var back := o - frame.basis.z
	l._tri(o - x - y, o + x - y, o + x + y, back, col)
	l._tri(o - x - y, o + x + y, o - x + y, back, col)
	l.base = was


## A round of broken tile, laid flat on a face: `turn`'s Z looks out of it.
func _trencadis(l: LowPoly, at: Vector3, r: float, turn: Basis, tones: Array, rings := 2) -> void:
	for ring in rings:
		var a0 := r * ring / rings
		var a1 := r * (ring + 1) / rings
		var n := 7 + ring * 6
		for k in n:
			var t0 := TAU * k / n + ring * 0.4
			var t1 := TAU * (k + 1) / n + ring * 0.4
			var tone: Color = tones[(k * 5 + ring * 3) % tones.size()]
			var lift := turn.z * (0.02 + 0.012 * ((k * 3) % 4))
			var p := [at + turn * Vector3(cos(t0) * a0, sin(t0) * a0, 0) + lift, at + turn * Vector3(cos(t0) * a1, sin(t0) * a1, 0) + lift, at + turn * Vector3(cos(t1) * a1, sin(t1) * a1, 0) + lift, at + turn * Vector3(cos(t1) * a0, sin(t1) * a0, 0) + lift]
			l._tri(p[0], p[1], p[2], at - turn.z, tone)
			if ring > 0:
				l._tri(p[0], p[2], p[3], at - turn.z, tone.darkened(0.1))


## A dome on a drum, in rows of glazed tile between ribs of gold, and a lantern over it.
func _dome(l: LowPoly, at: Vector3, r: float, high: float, tone: Color, ribs := 8, lantern := true) -> void:
	const ROWS := 6
	var was := l.base
	l.base = was * Transform3D(Basis.IDENTITY, at)
	for k in ROWS:
		var a := PI * 0.5 * k / ROWS
		var e := PI * 0.5 * (k + 1) / ROWS
		l.prism(Vector3(0, sin(a) * high, 0), Vector3(0, sin(e) * high, 0), cos(a) * r, maxf(0.06, cos(e) * r), ribs * 2, tone.lightened(0.07 * (k % 2)), 0)
	for q in ribs:
		var t := TAU * q / ribs
		for k in 4:
			var a := PI * 0.5 * k / 4.4
			var e := PI * 0.5 * (k + 1) / 4.4
			l.prism(Vector3(cos(t) * cos(a) * r, sin(a) * high, sin(t) * cos(a) * r) * 1.012, Vector3(cos(t) * cos(e) * r, sin(e) * high, sin(t) * cos(e) * r) * 1.012, r * 0.028 + 0.03, r * 0.022 + 0.025, 4, GOLD_)
	if lantern:
		var s := clampf(r * 0.16, 0.22, 0.8)
		l.prism(Vector3(0, high * 0.97, 0), Vector3(0, high + s * 1.8, 0), s, s * 0.85, 8, STONE_PALE)
		l.prism(Vector3(0, high + s * 1.8, 0), Vector3(0, high + s * 3.4, 0), s * 1.2, 0.03, 8, tone.lightened(0.05))
		l.prism(Vector3(0, high + s * 3.3, 0), Vector3(0, high + s * 5.2, 0), 0.05, 0.015, 4, GOLD_)
	l.base = was


## A row of arches in iron from one end of a hall to the other, and what lies between them.
##   spine  the frame of its floor, its middle; +Z along it.  `glass` gets the panes, if any
func _vault(l: LowPoly, glass: LowPoly, spine: Transform3D, span: float, long: float, spring: float, rise: float, bays: int, tones: Array, from := 0.0, to := 1.0) -> void:
	const N := 8
	var was := l.base
	l.base = spine
	if glass:
		glass.base = spine
	for bay in bays + 1:
		var z := (float(bay) / bays - 0.5) * long
		for k in N:
			var t0 := lerpf(from, to, float(k) / N)
			var t1 := lerpf(from, to, float(k + 1) / N)
			var a := Vector3(-cos(t0 * PI) * span * 0.5, spring + sin(t0 * PI) * rise, z)
			var e := Vector3(-cos(t1 * PI) * span * 0.5, spring + sin(t1 * PI) * rise, z)
			l.prism(a, e, 0.13, 0.13, 4, GREEN_IRON)
			if bay < bays:
				var next := Vector3(0, 0, long / bays)
				l.prism(a, a + next, 0.05, 0.05, 3, GREEN_IRON, 0)
				if glass:
					var tone: Color = tones[(k * 3 + bay * 5) % tones.size()]
					var under := Vector3(0, spring * 0.5, z + long / bays * 0.5)
					glass._tri(a, e, e + next, under, tone)
					glass._tri(a, e + next, a + next, under, tone)
	l.base = was


## A street lamp of the city: a foot of broken tile, a post of iron that opens into three stems.
func _fanal(b: MapBuilder, u: float, v: float, arms := 3) -> void:
	var l := _small(b, u, v, 0.0)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.5, 0), 0.5, 0.34, 8, STONE_PALE)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		l.turned_box(d * 0.41 + Vector3.UP * 0.2, Vector3(0.26, 0.3, 0.03), TILES[(k * 3) % 7], Basis(Vector3.UP, a))
	l.prism(Vector3(0, 0.5, 0), Vector3(0, 3.5, 0), 0.085, 0.055, 6, GREEN_IRON)
	l.prism(Vector3(0, 1.9, 0), Vector3(0, 2.02, 0), 0.13, 0.13, 6, GOLD_)
	for k in arms:
		var a := TAU * k / arms
		var d := Vector3(sin(a), 0, cos(a))
		var stem := bend(Vector3(0, 3.3, 0), d * 0.75 + Vector3.UP * 3.35, d * 0.72 + Vector3.UP * 4.0, 4)
		for n in 4:
			l.prism(stem[n], stem[n + 1], 0.04, 0.035, 4, GREEN_IRON)
		l.stuff = Grain.LIT
		l.ovoid(d * 0.72 + Vector3.UP * 4.2, Vector3.ONE * 0.19, Color(1.0, 0.9, 0.7), WARM, 4, 7)
		l.stuff = Grain.PLAIN
	b.solid(Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.5))
	_lamp(b, b.xf * Vector3(0, 4.1, 0), 2.5, 12.0, 1.7)
	b.xf = Transform3D.IDENTITY


# --- The houses --------------------------------------------------------------------------------------------------------

## A town house, its front to +Z: shops under arches, balconies of iron, a frieze of tile, and one of six tops.
func _finca(b: MapBuilder, h: Array) -> void:
	var at: Vector2 = h[0]
	var wide: float = h[2]
	var deep: float = h[3]
	var floors: int = h[4]
	var kind: int = h[5]
	_r = h[6]
	var row: int = h[7]
	b.xf = Transform3D(Basis(Vector3.UP, float(h[1])), Vector3(at.x, b.terrain.ground_height(at.x, at.y), at.y))
	var l := b.mesh()
	var f := _fine(b)
	var tone: Color = RENDERS[(kind * 5 + int(absf(at.x) * 3.0)) % 6]
	var tall := GROUND_FLOOR + floors * FLOOR_TALL - FLOOR_TALL
	var zf := deep * 0.5
	l.box(Vector3(0, tall * 0.5 - 0.5, 0), Vector3(wide, tall + 1.0, deep), tone)
	l.box(Vector3(0, 0.3, 0.02), Vector3(wide + 0.1, 0.9, deep + 0.1), STONE_DARK)
	l.box(Vector3(0, GROUND_FLOOR, 0.06), Vector3(wide + 0.16, 0.26, deep + 0.18), STONE)
	b.solid(Vector3(0, tall * 0.5, 0), Vector3(wide, tall, deep))
	for s: float in [-1.0, 1.0]: # quoins
		l.box(Vector3(s * (wide * 0.5 - 0.22), tall * 0.5, zf), Vector3(0.5, tall, 0.14), STONE)
	var bays := maxi(2, int(wide / 2.75))
	var each := (wide - 1.0) / bays
	# The shops.
	for k in bays:
		var x := (k - (bays - 1) * 0.5) * each
		var door := k == bays / 2
		var w := minf(1.9, each - 0.55)
		_pane(l, b.xf * Transform3D(Basis.IDENTITY, Vector3(x, 1.35, zf + 0.03)), Vector2(w, 2.3))
		var arch_ := 6
		for n in arch_:
			var t0 := PI * n / arch_
			var t1 := PI * (n + 1) / arch_
			var c := Vector3(x, 2.5, zf + 0.03)
			l._tri(c, c + Vector3(cos(t0) * w * 0.5, sin(t0) * w * 0.36, 0), c + Vector3(cos(t1) * w * 0.5, sin(t1) * w * 0.36, 0), c - Vector3(0, 0, 1), PANE.lightened(0.03))
			f.prism(c + Vector3(cos(t0) * w * 0.55, sin(t0) * w * 0.42, 0.02), c + Vector3(cos(t1) * w * 0.55, sin(t1) * w * 0.42, 0.02), 0.11, 0.11, 4, STONE_PALE)
		for s: float in [-1.0, 1.0]:
			f.box(Vector3(x + s * w * 0.55, 1.4, zf + 0.04), Vector3(0.2, 2.3, 0.14), STONE_PALE)
		if door:
			f.box(Vector3(x, 1.2, zf + 0.06), Vector3(w * 0.9, 2.3, 0.05), OAK)
			f.box(Vector3(x, 1.2, zf + 0.1), Vector3(0.05, 2.3, 0.04), OAK_DARK)
		else:
			for n in 3:
				f.box(Vector3(x + (n - 1) * w * 0.3, 1.35, zf + 0.06), Vector3(0.05, 2.3, 0.04), GREEN_IRON)
	# The floors over them.
	for n in floors - 1:
		var y := GROUND_FLOOR + n * FLOOR_TALL
		if n > 0:
			f.box(Vector3(0, y, zf + 0.03), Vector3(wide, 0.13, 0.12), STONE)
		for k in bays:
			var x := (k - (bays - 1) * 0.5) * each
			if kind == 1 and k == bays / 2 and n < floors - 1:
				continue
			var tall_ := 2.1 if n == 0 else 1.75
			var c := Vector3(x, y + 0.3 + tall_ * 0.5, zf + 0.03)
			_pane(l, b.xf * Transform3D(Basis.IDENTITY, c), Vector2(0.95, tall_))
			f.box(c + Vector3(0, tall_ * 0.5 + 0.1, 0.05), Vector3(1.35, 0.2, 0.16), STONE_PALE)
			for s: float in [-1.0, 1.0]:
				f.box(c + Vector3(s * 0.56, 0, 0.02), Vector3(0.15, tall_, 0.1), STONE_PALE)
			f.box(c + Vector3(0, 0, 0.03), Vector3(0.05, tall_, 0.03), STONE_PALE)
			f.box(c + Vector3(0, tall_ * 0.18, 0.03), Vector3(0.95, 0.05, 0.03), STONE_PALE)
			if n == 0 or (kind + k) % 3 == 0:
				_balcony(f, Vector3(x, y + 0.26, zf), 1.7, 0.62)
			else:
				f.box(c + Vector3(0, -tall_ * 0.5 - 0.05, 0.09), Vector3(1.3, 0.1, 0.24), STONE)
			if kind in [0, 4]:
				f.gable(c + Vector3(-0.75, tall_ * 0.5 + 0.2, 0.1), c + Vector3(0.75, tall_ * 0.5 + 0.2, 0.1), c + Vector3(0, tall_ * 0.5 + 0.55, 0.1), STONE)
	# Windows down the sides, where an alley shows them.
	for s: float in [-1.0, 1.0]:
		for n in floors - 1:
			for q: float in [-0.24, 0.2]:
				_pane(l, b.xf * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (wide * 0.5 + 0.02), GROUND_FLOOR + n * FLOOR_TALL + 1.4, q * deep)), Vector2(0.8, 1.5))
				f.box(Vector3(s * (wide * 0.5 + 0.06), GROUND_FLOOR + n * FLOOR_TALL + 2.24, q * deep), Vector3(0.14, 0.18, 1.1), STONE_PALE)
				f.box(Vector3(s * (wide * 0.5 + 0.09), GROUND_FLOOR + n * FLOOR_TALL + 0.6, q * deep), Vector3(0.22, 0.12, 1.1), STONE)
	# And its back, with a gallery of glass across it where the kitchens are.
	if row != 0:
		var back := Basis(Vector3.UP, PI)
		for n in floors - 1:
			var y := GROUND_FLOOR + n * FLOOR_TALL
			for k in bays:
				var x := (k - (bays - 1) * 0.5) * each
				if (k + n + kind) % 4 == 3:
					continue
				_pane(l, b.xf * Transform3D(back, Vector3(x, y + 1.4, -zf - 0.03)), Vector2(0.85, 1.5))
				f.box(Vector3(x, y + 2.26, -zf - 0.06), Vector3(1.15, 0.18, 0.14), STONE_PALE)
				f.box(Vector3(x, y + 0.6, -zf - 0.09), Vector3(1.15, 0.12, 0.22), STONE)
				for s: float in [-1.0, 1.0]: # shutters, laid back
					f.box(Vector3(x + s * 0.68, y + 1.4, -zf - 0.05), Vector3(0.44, 1.5, 0.07), [GREEN_IRON, ROOFS[0], ROOFS[2]][(kind + row) % 3])
		f.prism(Vector3(wide * 0.5 - 0.35, 0.2, -zf - 0.1), Vector3(wide * 0.5 - 0.35, tall, -zf - 0.1), 0.07, 0.07, 5, BLACK_IRON)
		_pane(l, b.xf * Transform3D(back, Vector3(-wide * 0.2, 1.25, -zf - 0.03)), Vector2(1.2, 2.2))
		f.box(Vector3(-wide * 0.2, 2.45, -zf - 0.06), Vector3(1.6, 0.24, 0.16), STONE_PALE)
	_top(b, l, f, kind, wide, deep, tall, zf, tone, row)
	_done(b, l)


func _balcony(f: LowPoly, at: Vector3, wide: float, out: float) -> void:
	f.box(at + Vector3(0, -0.06, out * 0.5), Vector3(wide, 0.12, out), STONE)
	for s: float in [-1.0, 1.0]:
		f.prism(at + Vector3(s * wide * 0.32, -0.1, 0.05), at + Vector3(s * wide * 0.32, -0.5, 0.02), 0.09, 0.03, 4, STONE_DARK)
		f.box(at + Vector3(s * wide * 0.48, 0.5, out * 0.5), Vector3(0.03, 0.04, out), BLACK_IRON)
	f.box(at + Vector3(0, 0.96, out - 0.03), Vector3(wide, 0.05, 0.06), BLACK_IRON)
	f.box(at + Vector3(0, 0.12, out - 0.03), Vector3(wide, 0.04, 0.04), BLACK_IRON)
	var n := int(wide / 0.24)
	for k in n + 1:
		var x := (float(k) / n - 0.5) * wide
		f.prism(at + Vector3(x, 0.1, out - 0.03), at + Vector3(x, 0.95, out - 0.03 + (0.06 if k % 2 else 0.0)), 0.014, 0.014, 3, BLACK_IRON, 0)


func _top(b: MapBuilder, l: LowPoly, f: LowPoly, kind: int, wide: float, deep: float, tall: float, zf: float, tone: Color, row: int) -> void:
	var roof: Color = ROOFS[(kind + row) % 4]
	l.box(Vector3(0, tall + 0.05, 0.1), Vector3(wide + 0.36, 0.3, deep + 0.36), STONE)
	for k in int(wide / 0.62): # brackets under the cornice
		f.box(Vector3((k + 0.5) * wide / int(wide / 0.62) - wide * 0.5, tall - 0.22, zf + 0.12), Vector3(0.16, 0.26, 0.24), STONE_PALE)
	match kind:
		0, 3: # a terrace with its parapet, urns, and a frieze of oranges in tile
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(0, tall + 0.6, s * (deep * 0.5 - 0.1)), Vector3(wide, 0.85, 0.24), tone.lightened(0.05))
				l.box(Vector3(s * (wide * 0.5 - 0.12), tall + 0.6, 0), Vector3(0.24, 0.85, deep), tone.lightened(0.05))
				f.prism(Vector3(s * (wide * 0.5 - 0.3), tall + 1.0, zf - 0.1), Vector3(s * (wide * 0.5 - 0.3), tall + 1.6, zf - 0.1), 0.12, 0.3, 7, STONE_PALE)
			l.box(Vector3(wide * 0.2, tall + 1.2, -deep * 0.2), Vector3(2.6, 2.3, 2.8), tone)
			l.box(Vector3(wide * 0.2, tall + 2.4, -deep * 0.2), Vector3(2.9, 0.16, 3.1), STONE)
			var n := int(wide / 0.7)
			for k in n:
				var x := (k + 0.5) * wide / n - wide * 0.5
				f.box(Vector3(x, tall - 0.62, zf + 0.041), Vector3(0.62, 0.5, 0.05), TILES[(k % 2) * 3 + (0 if kind == 0 else 1) * (1 - k % 2)])
				if k % 2:
					f.ovoid(Vector3(x, tall - 0.62, zf + 0.08), Vector3(0.16, 0.16, 0.06), TILES[2], TILES[2].darkened(0.3), 3, 6)
		1: # a glazed bay the height of the front, and a cupola over it
			var w := 2.3
			var foot := GROUND_FLOOR + 0.3
			var high := tall - foot + 0.8
			l.box(Vector3(0, foot - 0.12, zf + 0.62), Vector3(w + 0.3, 0.24, 1.3), STONE)
			l.prism(Vector3(0, foot - 0.2, zf + 0.5), Vector3(0, foot - 0.95, zf + 0.02), 0.95, 0.2, 7, STONE_DARK)
			for q in 5:
				var a0 := -PI * 0.5 + PI * q / 5.0
				var a1 := -PI * 0.5 + PI * (q + 1) / 5.0
				var p0 := Vector3(sin(a0) * w * 0.5, 0, zf + cos(a0) * 1.15)
				var p1 := Vector3(sin(a1) * w * 0.5, 0, zf + cos(a1) * 1.15)
				var mid := (p0 + p1) * 0.5
				var out := Vector3(p1.z - p0.z, 0, p0.x - p1.x).normalized() * -1.0
				var turn := Basis(Vector3.UP.cross(out), Vector3.UP, out)
				var levels := int(high / 1.55)
				for n in levels:
					_pane(l, b.xf * Transform3D(turn, mid + Vector3.UP * (foot + (n + 0.5) * high / levels) + out * 0.02), Vector2(p0.distance_to(p1) - 0.1, high / levels - 0.16))
					f.prism(p0 + Vector3.UP * (foot + n * high / levels), p1 + Vector3.UP * (foot + n * high / levels), 0.05, 0.05, 4, GREEN_IRON)
				l.prism(p0 + Vector3.UP * foot, p0 + Vector3.UP * (foot + high), 0.06, 0.06, 4, GREEN_IRON)
				l._tri(p0 + Vector3.UP * foot, p1 + Vector3.UP * foot, p1 + Vector3.UP * (foot + high), Vector3(0, foot, zf), STONE_DARK)
				l._tri(p0 + Vector3.UP * foot, p1 + Vector3.UP * (foot + high), p0 + Vector3.UP * (foot + high), Vector3(0, foot, zf), STONE_DARK)
			l.prism(Vector3(0, foot + high, zf + 0.2), Vector3(0, foot + high + 0.25, zf + 0.2), 1.45, 1.45, 12, STONE_PALE)
			_dome(l, Vector3(0, foot + high + 0.25, zf + 0.2), 1.3, 1.5, roof, 6)
			l.box(Vector3(0, tall + 0.5, -deep * 0.25), Vector3(wide - 0.6, 0.7, deep * 0.4), tone)
		2: # a front that ends in a wave, with an eye of broken tile in it
			const N := 12
			for k in N:
				var x0 := (float(k) / N - 0.5) * wide
				var x1 := (float(k + 1) / N - 0.5) * wide
				var y0 := 0.7 + 1.5 * pow(cos(x0 / wide * PI), 2.0) + 0.22 * sin(x0 * 2.6)
				var y1 := 0.7 + 1.5 * pow(cos(x1 / wide * PI), 2.0) + 0.22 * sin(x1 * 2.6)
				for s: float in [-1.0, 1.0]:
					var z := zf + 0.04 * s - 0.12
					var back := Vector3((x0 + x1) * 0.5, tall, z - s)
					l._tri(Vector3(x0, tall, z), Vector3(x1, tall, z), Vector3(x1, tall + y1, z), back, tone)
					l._tri(Vector3(x0, tall, z), Vector3(x1, tall + y1, z), Vector3(x0, tall + y0, z), back, tone)
				l.prism(Vector3(x0, tall + y0, zf - 0.12), Vector3(x1, tall + y1, zf - 0.12), 0.16, 0.16, 5, STONE_PALE)
			_trencadis(f, Vector3(0, tall + 1.15, zf + 0.01), 0.72, Basis.IDENTITY, [TILES[0], TILES[5], TILES[3], TILES[2]], 3)
			l.box(Vector3(0, tall + 0.5, -deep * 0.5 + 0.12), Vector3(wide, 0.7, 0.24), tone)
		4: # a turret at one corner
			var x := (wide * 0.5 - 0.9) * (1.0 if row % 2 else -1.0)
			l.prism(Vector3(x, tall - 3.4, zf - 0.5), Vector3(x, tall + 2.5, zf - 0.5), 1.25, 1.2, 10, tone.lightened(0.05))
			l.prism(Vector3(x, tall - 4.3, zf - 0.5), Vector3(x, tall - 3.4, zf - 0.5), 0.3, 1.25, 10, STONE_DARK)
			l.prism(Vector3(x, tall + 2.45, zf - 0.5), Vector3(x, tall + 2.7, zf - 0.5), 1.42, 1.42, 10, STONE_PALE)
			for q in 5:
				var a := -1.2 + q * 0.6
				var out := Vector3(sin(a), 0, cos(a))
				_pane(l, b.xf * Transform3D(Basis(Vector3.UP, a), Vector3(x, tall + 1.4, zf - 0.5) + out * 1.23), Vector2(0.46, 1.5))
			l.prism(Vector3(x, tall + 2.7, zf - 0.5), Vector3(x, tall + 6.0, zf - 0.5), 1.4, 0.04, 10, roof)
			f.prism(Vector3(x, tall + 5.8, zf - 0.5), Vector3(x, tall + 6.9, zf - 0.5), 0.05, 0.015, 4, GOLD_)
			_hip(l, tall + 0.2, wide, deep, 1.5, roof)
		5: # a roof of scales, with eyes in it
			var y := tall + 0.2
			for s: float in [-1.0, 1.0]:
				var a := Vector3(-wide * 0.5, y, s * deep * 0.5)
				var e := Vector3(wide * 0.5, y, s * deep * 0.5)
				var up := Vector3(0, 2.3, -s * 0.9)
				var under := Vector3(0, y, 0)
				for n in 3:
					var t: Color = roof.lightened(0.06 * (n % 2))
					l._tri(a + up * n / 3.0, e + up * n / 3.0, e + up * (n + 1) / 3.0, under, t)
					l._tri(a + up * n / 3.0, e + up * (n + 1) / 3.0, a + up * (n + 1) / 3.0, under, t)
				var side := Vector3(s * wide * 0.5, y, 0)
				l._tri(Vector3(s * wide * 0.5, y, -deep * 0.5), Vector3(s * wide * 0.5, y, deep * 0.5), side + Vector3(0, 2.3, deep * 0.5 - 0.9), under, tone)
				l._tri(Vector3(s * wide * 0.5, y, -deep * 0.5), side + Vector3(0, 2.3, deep * 0.5 - 0.9), side + Vector3(0, 2.3, -deep * 0.5 + 0.9), under, tone)
			l.box(Vector3(0, y + 2.3, 0), Vector3(wide + 0.1, 0.16, deep - 1.7), STONE_DARK)
			for k in maxi(1, int(wide / 3.6)):
				var x := (k - (maxi(1, int(wide / 3.6)) - 1) * 0.5) * 3.2
				l.box(Vector3(x, y + 0.95, zf - 0.5), Vector3(1.3, 1.5, 0.9), STONE)
				_pane(l, b.xf * Transform3D(Basis.IDENTITY, Vector3(x, y + 0.95, zf - 0.03)), Vector2(0.8, 1.1))
				l.gable(Vector3(x - 0.8, y + 1.7, zf - 0.02), Vector3(x + 0.8, y + 1.7, zf - 0.02), Vector3(x, y + 2.35, zf - 0.02), STONE_PALE)
	if kind in [0, 3, 5]:
		var c := Vector3(-wide * 0.28, tall + (0.2 if kind != 5 else 2.3), -deep * 0.12)
		l.box(c + Vector3(0, 0.7, 0), Vector3(0.8, 1.6, 0.6), RENDERS[1].darkened(0.25))
		for s: float in [-1.0, 1.0]:
			f.prism(c + Vector3(s * 0.2, 1.5, 0), c + Vector3(s * 0.2, 2.0, 0), 0.12, 0.09, 6, Color(0.5, 0.26, 0.17))
		if _rng.randf() < 0.3:
			_smoke(b.xf * (c + Vector3(0, 2.0, 0)), 0.9, 5.0)


## A low roof of four slopes.
static func _hip(l: LowPoly, y: float, wide: float, deep: float, rise: float, tone: Color) -> void:
	var half := Vector3(wide * 0.5 + 0.15, 0, deep * 0.5 + 0.15)
	var ridge := maxf(0.0, (wide - deep) * 0.5)
	var a := [Vector3(-half.x, y, half.z), Vector3(half.x, y, half.z), Vector3(half.x, y, -half.z), Vector3(-half.x, y, -half.z)]
	var p := Vector3(-ridge, y + rise, 0)
	var q := Vector3(ridge, y + rise, 0)
	var under := Vector3(0, y - 1.0, 0)
	l._tri(a[0], a[1], q, under, tone)
	l._tri(a[0], q, p, under, tone)
	l._tri(a[2], a[3], p, under, tone.darkened(0.06))
	l._tri(a[2], p, q, under, tone.darkened(0.06))
	l._tri(a[1], a[2], q, under, tone.lightened(0.05))
	l._tri(a[3], a[0], p, under, tone.lightened(0.05))
