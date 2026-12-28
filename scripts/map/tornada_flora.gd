@tool
class_name TornadaFlora
## What grows in Tornada, a city that was built round a tree (docs/TORNADA.md): the Mother Fig on Crown Hill, and along
## every street what Valencia plants along hers. All of it is part of the squares of the map it stands in (MapBuilder.
## cell), its leaves of Grain.LEAF, which the wind moves (still.gdshaderinc). Whatever the Ferrals hold is burnt to the
## limb: a tree is drawn twice, alive in one face of its district and charred in the other (TornadaFaces).

const BARK := Color(0.27, 0.22, 0.18)
const BARK_PALE := Color(0.52, 0.47, 0.38)
const CHAR := Color(0.07, 0.06, 0.06)
const EMBER := Color(1.0, 0.34, 0.1)
const GREENS := {"plane": Color(0.24, 0.42, 0.15), "orange": Color(0.12, 0.31, 0.11), "palm": Color(0.25, 0.4, 0.14), "cypress": Color(0.1, 0.24, 0.12), "jacaranda": Color(0.5, 0.36, 0.78),
	"pine": Color(0.13, 0.3, 0.13), "fig": Color(0.15, 0.36, 0.16), "willow": Color(0.34, 0.46, 0.17), "almond": Color(0.92, 0.66, 0.74)}
const TALL := {"plane": 9.5, "orange": 3.9, "palm": 10.0, "cypress": 9.0, "jacaranda": 7.6, "pine": 9.6, "fig": 7.6, "willow": 7.0, "almond": 5.0}


## A lump of leaves, `sides` round: light above, dark beneath.
static func clump(l: LowPoly, at: Vector3, radius: float, squash: float, col: Color, r: RandomNumberGenerator, sides := 5, under := Color(0, 0, 0, 0)) -> void:
	var top := at + Vector3(r.randf_range(-0.2, 0.2) * radius, radius * squash, r.randf_range(-0.2, 0.2) * radius)
	var bottom := at + Vector3.DOWN * radius * squash * 0.55
	var hi: Array[Vector3] = []
	var lo: Array[Vector3] = []
	var turn := r.randf() * TAU
	for k in sides:
		var a := turn + TAU * k / sides
		var j := r.randf_range(0.82, 1.14)
		hi.append(at + Vector3(cos(a) * radius * 0.78 * j, radius * squash * 0.5, sin(a) * radius * 0.78 * j))
		var a2 := a + PI / sides
		var j2 := r.randf_range(0.88, 1.12)
		lo.append(at + Vector3(cos(a2) * radius * j2, -radius * squash * 0.12, sin(a2) * radius * j2))
	var shade := col.darkened(0.36) if under.a == 0.0 else under
	for k in sides:
		var n := (k + 1) % sides
		l._tri(top, hi[k], hi[n], at, col.lightened(0.16))
		l._tri(hi[k], lo[k], hi[n], at, col.lightened(0.03 * (k % 2)))
		l._tri(hi[n], lo[k], lo[n], at, col.darkened(0.1))
		l._tri(lo[k], bottom, lo[n], at, shade)


static func limb(l: LowPoly, points: Array, r0: float, r1: float, col: Color, sides := 5) -> void:
	for i in points.size() - 1:
		l.prism(points[i], points[i + 1], lerpf(r0, r1, float(i) / (points.size() - 1)), lerpf(r0, r1, float(i + 1) / (points.size() - 1)), sides, col.darkened(0.05 * i), 0)


## A tree at the origin of `l.base`. l: what is seen from afar; f: what only from near.
static func tree(l: LowPoly, f: LowPoly, kind: String, size: float, seed_: int, burnt := false) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var s := size / float(TALL[kind])
	var was := l.base
	var turn := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s)
	l.base = was * Transform3D(turn, Vector3.ZERO)
	f.base = l.base
	var bark := CHAR if burnt else BARK
	var ends: Array[Vector3] = []
	match kind:
		"palm":
			_palm(l, f, r, burnt)
		"cypress":
			_cypress(l, r, burnt)
		_:
			var fork := float({"plane": 3.6, "orange": 1.3, "jacaranda": 2.4, "pine": 6.2, "fig": 1.9, "willow": 2.6, "almond": 1.5}[kind])
			var thick := float({"plane": 0.3, "orange": 0.11, "jacaranda": 0.2, "pine": 0.26, "fig": 0.55, "willow": 0.28, "almond": 0.16}[kind])
			var wide := float({"plane": 2.6, "orange": 0.5, "jacaranda": 2.3, "pine": 2.4, "fig": 3.0, "willow": 1.9, "almond": 1.3}[kind])
			var high := float({"plane": 7.0, "orange": 2.4, "jacaranda": 5.6, "pine": 8.4, "fig": 4.9, "willow": 5.4, "almond": 3.6}[kind])
			if not burnt and kind == "plane":
				bark = BARK_PALE
			var lean := Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))
			limb(l, [Vector3(0, -0.5, 0), lean * 0.5 + Vector3(0, fork * 0.55, 0), lean + Vector3(0, fork, 0)], thick * 1.25, thick * 0.8, bark, 7)
			if kind == "fig": # roots that stand out of the ground, and roots let down from its boughs
				for k in 5:
					var a := TAU * k / 5.0 + r.randf() * 0.5
					var d := Vector3(cos(a), 0, sin(a))
					limb(l, [d * 0.35 + Vector3(0, 1.1, 0), d * 0.95 + Vector3(0, 0.3, 0), d * 1.6 + Vector3(0, -0.2, 0)], 0.3, 0.1, bark, 4)
					limb(f, [d * 2.1 + Vector3(0, 3.6, 0), d * 2.2 + Vector3(0, -0.2, 0)], 0.05, 0.07, bark, 3)
			var n := 3 if kind == "orange" else 4 if kind == "almond" else 5
			for k in n:
				var a := TAU * k / n + r.randf_range(-0.3, 0.3)
				var d := Vector3(cos(a), 0, sin(a))
				var end := lean + d * wide * r.randf_range(0.8, 1.1) + Vector3(0, high + r.randf_range(-0.5, 0.4), 0)
				limb(l, [lean + Vector3(0, fork - 0.1, 0), lean + d * wide * 0.5 + Vector3(0, lerpf(fork, high, 0.55), 0), end], thick * 0.55, thick * 0.16, bark, 4)
				ends.append(end)
				if burnt: # what is left of its boughs
					for q in 2:
						var e: Vector3 = d.rotated(Vector3.UP, [0.8, -0.7][q])
						limb(l, [lean + d * wide * 0.55 + Vector3(0, lerpf(fork, high, 0.6), 0), lean + d * wide * 0.7 + e * wide * 0.45 + Vector3(0, high * [0.98, 0.86][q], 0)], thick * 0.24, 0.02, bark, 3)
			if burnt:
				f.stuff = Grain.LIT # it is still alight, inside
				for k in 5:
					var at := lean + Vector3(r.randf_range(-0.6, 0.6) * thick, fork * r.randf_range(0.3, 1.0), thick * 0.85)
					f.box(at, Vector3(0.035, r.randf_range(0.18, 0.5), 0.05) / s, EMBER.darkened(0.12 * k), Vector3(0, 0, r.randf_range(-24, 24)))
				f.stuff = Grain.PLAIN
			else:
				_crown(l, f, kind, ends, lean, high, wide, r)
	l.base = was


static func _crown(l: LowPoly, f: LowPoly, kind: String, ends: Array[Vector3], lean: Vector3, high: float, wide: float, r: RandomNumberGenerator) -> void:
	var leaf: Color = GREENS[kind]
	l.stuff = Grain.LEAF
	f.stuff = Grain.LEAF
	var tone := func() -> Color: return leaf.lerp(leaf.lightened(0.2), r.randf()).lerp(Color(0.5, 0.5, 0.14), r.randf() * 0.16 if leaf.g > leaf.r and leaf.g > leaf.b else 0.0)
	var fat := float({"plane": 2.3, "orange": 0.95, "jacaranda": 1.9, "pine": 2.1, "fig": 2.4, "willow": 1.6, "almond": 1.25}[kind])
	var flat := float({"plane": 0.72, "orange": 0.85, "jacaranda": 0.5, "pine": 0.36, "fig": 0.55, "willow": 0.62, "almond": 0.6}[kind])
	for e in ends: # not one lump to a bough, but one and two smaller beside it
		clump(l, e + Vector3(0, fat * 0.2, 0), fat * r.randf_range(0.72, 0.92), flat * 1.15, tone.call(), r)
		var beside := Vector3(e.x - lean.x, 0, e.z - lean.z).normalized().rotated(Vector3.UP, r.randf_range(0.7, 1.1))
		clump(l, e + beside * fat * 0.75 + Vector3(0, fat * r.randf_range(-0.25, 0.35), 0), fat * r.randf_range(0.5, 0.66), flat * 1.2, (tone.call() as Color).darkened(0.06), r, 4)
	clump(l, lean + Vector3(0, high + fat * 0.75, 0), fat * 1.15, flat, (tone.call() as Color).lightened(0.05), r, 6)
	if kind in ["plane", "fig"]: # a second storey of leaves, lower and outside the first
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			clump(l, lean + Vector3(cos(a) * wide * 1.15, high - fat * 0.55, sin(a) * wide * 1.15), fat * 0.72, flat, (tone.call() as Color).darkened(0.1), r)
	if kind == "willow":
		for k in 9:
			var a := TAU * k / 9.0 + r.randf() * 0.3
			var top := Vector3(cos(a) * wide * 1.35, high + 0.1, sin(a) * wide * 1.35)
			var side := Vector3(-sin(a), 0, cos(a)) * 0.55
			var foot := top + Vector3(cos(a) * 0.5, -r.randf_range(2.6, 3.8), sin(a) * 0.5)
			for back: float in [-1.0, 1.0]:
				l._tri(top - side, top + side, foot, top + Vector3(cos(a), 0, sin(a)) * back, leaf.darkened(0.08 * (k % 3)))
	if kind == "orange":
		f.stuff = Grain.PLAIN
		for k in 10:
			var a := k * 2.4
			var y := 0.55 - k * 0.12
			f.ovoid(lean + Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - y * y)) * 1.25, high + 0.35 + y * 0.8, sin(a) * sqrt(maxf(0.0, 1.0 - y * y)) * 1.25), Vector3.ONE * 0.115, Color(1.0, 0.52, 0.08), Color(0.7, 0.3, 0.05), 3, 5)
	elif kind in ["jacaranda", "almond"]: # what it has let fall
		for k in 14:
			var a := r.randf() * TAU
			var d := r.randf_range(0.4, wide * 1.7)
			f.box(Vector3(cos(a) * d, 0.0, sin(a) * d), Vector3(0.16, 0.05, 0.12), leaf.lightened(r.randf() * 0.25), Vector3(0, r.randf() * 180.0, 0))
	l.stuff = Grain.PLAIN
	f.stuff = Grain.PLAIN


static func _palm(l: LowPoly, f: LowPoly, r: RandomNumberGenerator, burnt: bool) -> void:
	var lean := Vector3(r.randf_range(-0.9, 0.9), 0, r.randf_range(-0.9, 0.9))
	var top := lean + Vector3(0, 8.0, 0)
	limb(l, [Vector3(0, -0.4, 0), lean * 0.25 + Vector3(0, 2.6, 0), lean * 0.6 + Vector3(0, 5.4, 0), top], 0.3, 0.19, CHAR if burnt else Color(0.36, 0.28, 0.2), 6)
	if burnt:
		for k in 5:
			var a := TAU * k / 5.0
			limb(l, [top, top + Vector3(cos(a) * 0.5, 0.4, sin(a) * 0.5), top + Vector3(cos(a) * 0.9, -0.9, sin(a) * 0.9)], 0.05, 0.02, CHAR, 3)
		return
	l.stuff = Grain.LEAF
	var leaf: Color = GREENS["palm"]
	for k in 13:
		var low := k % 3 == 2
		var a := TAU * k / 13.0 + r.randf_range(-0.12, 0.12)
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.42
		var p0 := top + Vector3(0, 0.1, 0)
		var p1 := top + d * 1.5 + Vector3(0, 0.75 if not low else -0.1, 0)
		var p2 := top + d * (3.1 if not low else 2.2) + Vector3(0, -0.5 if not low else -1.9, 0)
		var c := leaf.lightened(0.1 * (k % 2)) if not low else Color(0.42, 0.36, 0.17)
		for back: float in [1.0, -1.0]: # a roof of two slopes along its rib
			var away := Vector3.UP * back
			l._tri(p0, p1 + side - Vector3(0, 0.22, 0), p1 + Vector3(0, 0.05, 0), p1 + away * -5.0, c)
			l._tri(p0, p1 + Vector3(0, 0.05, 0), p1 - side - Vector3(0, 0.22, 0), p1 + away * -5.0, c.darkened(0.12))
			l._tri(p1 + side - Vector3(0, 0.22, 0), p2, p1 + Vector3(0, 0.05, 0), p1 + away * -5.0, c.darkened(0.05))
			l._tri(p1 + Vector3(0, 0.05, 0), p2, p1 - side - Vector3(0, 0.22, 0), p1 + away * -5.0, c.darkened(0.18))
	l.stuff = Grain.PLAIN
	for k in 6: # dates
		var a := TAU * k / 6.0 + 0.3
		f.ovoid(top + Vector3(cos(a) * 0.45, -0.45, sin(a) * 0.45), Vector3(0.17, 0.34, 0.17), Color(0.85, 0.5, 0.14), Color(0.5, 0.24, 0.06), 3, 5)


static func _cypress(l: LowPoly, r: RandomNumberGenerator, burnt: bool) -> void:
	l.prism(Vector3(0, -0.5, 0), Vector3(0, 1.0 if not burnt else 7.2, 0), 0.2, 0.15 if not burnt else 0.03, 5, CHAR if burnt else BARK, 0)
	if burnt:
		for k in 7:
			var a := k * 2.4
			l.prism(Vector3(0, 1.4 + k * 0.7, 0), Vector3(cos(a) * 0.7, 2.0 + k * 0.7, sin(a) * 0.7), 0.05, 0.01, 3, CHAR, 0)
		return
	l.stuff = Grain.LEAF
	var leaf: Color = GREENS["cypress"]
	const ROWS := 5
	var last: Array[Vector3] = []
	for i in ROWS + 1:
		var t := float(i) / ROWS
		var fat := 0.95 * (lerpf(0.6, 1.0, t / 0.3) if t < 0.3 else pow(1.0 - (t - 0.3) / 0.7, 0.8)) + 0.02
		var row: Array[Vector3] = []
		for j in 6:
			var a := TAU * j / 6.0 + (PI / 6.0 if i % 2 else 0.0)
			var tuft := fat * r.randf_range(0.86, 1.14)
			row.append(Vector3(cos(a) * tuft, 0.6 + t * 8.4, sin(a) * tuft))
		for j in 6:
			if i > 0:
				var n := (j + 1) % 6
				var mid := Vector3(0, row[0].y - 0.8, 0)
				l._tri(last[j], last[n], row[j], mid, leaf.lightened(0.07 * (j % 2)))
				l._tri(last[n], row[n], row[j], mid, leaf.lightened(0.07 * ((j + 1) % 2)))
		last = row
	l.stuff = Grain.PLAIN


## What hangs down a wall, or climbs it: from the origin of l.base, z out of the wall. wide, and how far down.
static func cascade(l: LowPoly, f: LowPoly, wide: float, long: float, bloom: Color, seed_: int, burnt := false) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	if burnt:
		for k in 5:
			var x := r.randf_range(-0.5, 0.5) * wide
			l.prism(Vector3(x, 0.1, 0.08), Vector3(x + r.randf_range(-0.5, 0.5), -long * r.randf_range(0.5, 1.0), 0.06), 0.05, 0.02, 3, CHAR, 0)
		return
	var leaf := Color(0.16, 0.34, 0.13)
	l.stuff = Grain.LEAF
	var was := l.base
	var rows := maxi(3, int(long / 1.15))
	for k in rows:
		var t := float(k) / (rows - 1)
		var n := 2 if t < 0.55 else 1
		for q in n:
			var x := (q - (n - 1) * 0.5) * wide * 0.55 + r.randf_range(-0.16, 0.16) * wide
			l.base = was * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, -t * long, 0.1))
			var c := leaf.lerp(bloom, 0.75 if (k + q * 2) % 3 == 0 else 0.1).darkened(0.12 * t)
			clump(l, Vector3.ZERO, wide * lerpf(0.42, 0.24, t) * r.randf_range(0.85, 1.15), 0.42, c, r, 5 if t < 0.4 else 4)
	l.base = was
	l.stuff = Grain.PLAIN
	f.base = was
	for k in rows:
		f.ovoid(Vector3(r.randf_range(-0.45, 0.45) * wide, -r.randf() * long * 0.85, r.randf_range(0.2, 0.42)), Vector3.ONE * 0.1, bloom.lightened(0.15), bloom.darkened(0.2), 3, 4)


## The Mother Fig: older than the city, and what the city was built round. y: where it comes out of the palace.
static func mother(l: LowPoly, fruit: LowPoly, y: float) -> Array[Vector3]:
	var r := RandomNumberGenerator.new()
	r.seed = 1238
	var bark := Color(0.42, 0.35, 0.28)
	var hung: Array[Vector3] = []
	# Its trunk is many, grown together.
	for k in 9:
		var a := TAU * k / 9.0
		var d := Vector3(cos(a), 0, sin(a))
		var e := d.rotated(Vector3.UP, 0.5)
		limb(l, [d * 7.6 + Vector3(0, y - 1.0, 0), d * 7.2 + Vector3(0, y + 1.5, 0), e * 5.2 + Vector3(0, y + 7.0, 0), e * 4.2 + Vector3(0, y + 13.0, 0), e.rotated(Vector3.UP, 0.4) * 4.4 + Vector3(0, y + 18.0, 0)], 2.0, 1.7, bark.lightened(0.05 * (k % 2)), 7)
	l.prism(Vector3(0, y - 3.0, 0), Vector3(0, y + 17.5, 0), 6.6, 4.4, 10, bark.darkened(0.16), 0)
	var spread: Array[Vector3] = []
	for k in 8:
		var a := TAU * k / 8.0 + r.randf_range(-0.16, 0.16)
		var d := Vector3(cos(a), 0, sin(a))
		var far := r.randf_range(25.0, 31.0)
		var end := d * far + Vector3(0, y + r.randf_range(27.0, 33.0), 0)
		limb(l, [d * 2.6 + Vector3(0, y + 15.0, 0), d * 9.0 + Vector3(0, y + 21.0, 0), d * 18.0 + Vector3(0, y + 26.0, 0), end], 2.3, 0.7, bark, 7)
		spread.append(end)
		for q in 3:
			var from: Vector3 = d * [11.0, 18.0, 24.0][q] + Vector3(0, y + [22.2, 26.0, 28.0][q], 0)
			var e: Vector3 = d.rotated(Vector3.UP, [0.75, -0.8, 0.6][q])
			var tip: Vector3 = from + e * r.randf_range(10.0, 15.0) + Vector3(0, r.randf_range(4.0, 8.0), 0)
			limb(l, [from, from.lerp(tip, 0.5) + Vector3(0, 1.0, 0), tip], 0.9, 0.28, bark, 5)
			spread.append(tip)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var tip := Vector3(cos(a) * 9.0, y + 38.0, sin(a) * 9.0)
		limb(l, [Vector3(cos(a) * 1.5, y + 16.0, sin(a) * 1.5), Vector3(cos(a) * 5.0, y + 28.0, sin(a) * 5.0), tip], 1.9, 0.6, bark, 6)
		spread.append(tip)
	l.stuff = Grain.LEAF
	var leaf := Color(0.17, 0.36, 0.15)
	var warm := Color(0.36, 0.33, 0.12) # lit from beneath by its own fruit
	for p in spread:
		for q in 3:
			var at := p + Vector3(r.randf_range(-5.0, 5.0), r.randf_range(-0.6, 4.2), r.randf_range(-5.0, 5.0))
			var fat := r.randf_range(4.6, 7.0)
			clump(l, at, fat, 0.46, leaf.lerp(Color(0.34, 0.47, 0.16), r.randf()).darkened(0.1 * (q % 2)), r, 7, warm)
			if q < 2:
				hung.append(at + Vector3(r.randf_range(-0.5, 0.5) * fat, -fat * 0.26 - r.randf_range(0.8, 3.4), r.randf_range(-0.5, 0.5) * fat))
	for k in 7:
		var a := TAU * k / 7.0
		clump(l, Vector3(cos(a) * 11.0, y + 41.0 + r.randf_range(-1.0, 1.5), sin(a) * 11.0), 7.0, 0.5, leaf.lightened(0.12), r, 7, warm)
	clump(l, Vector3(0, y + 45.0, 0), 9.0, 0.5, leaf.lightened(0.16), r, 8, warm)
	l.stuff = Grain.PLAIN
	for p in hung: # its fruit, that has always given light
		l.prism(p + Vector3(0, 3.0, 0), p + Vector3(0, 0.5, 0), 0.05, 0.05, 3, BARK, 0)
		fruit.ovoid(p, Vector3(0.62, 0.8, 0.62), Color(1.0, 0.9, 0.55), Color(1.0, 0.58, 0.2), 5, 8)
	return hung
