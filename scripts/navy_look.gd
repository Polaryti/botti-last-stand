class_name NavyLook
## The soldiers of the Magitechian Navy (Mario, 23 Dec: "more high-tech, similar but not identical to the
## Magitechian"). They come out of the same workshops as the Ringbearer: gold holds, crystal works, nothing is
## bolted. But he is one of a kind and they are issued: closed navy helms with a line of light for a face, plates
## cut alike and edged in gold, a cell of light on the back that says from behind what each of them is.
##   armada_musketeer   a Fusilier: a prow-crested helm, half a mantle, one cell between two sails. A rail rifle.
##   armada_halberdier  a Lancer: a halo behind the helm, great layered shoulders. A halberd whose blade is light.
##   steam_grenadier    a Grenadier: a low helm of three eyes sunk in a collar of plates, two mortars of ember on
##                      the back. A hammer in two halves that do not touch.
##   armada_bellringer  a Resonator (it silences and wakes bells): a bare face, one lens, a ring of tines and a
##                      bell hung in light on the back. A tuning staff.
## Clothes go on through ClassGear, in each bone's own metres; arms through Ally.

const NAVY := Color(0.15, 0.22, 0.43)
const DEEP := Color(0.07, 0.1, 0.22)
const STEEL := Color(0.4, 0.46, 0.6)
const GOLD := MagitechLook.GOLD
const PALE := MagitechLook.PALE
const IVORY := MagitechLook.IVORY
const LIGHT := MagitechLook.CRYSTAL
const EMBER := Color(1.0, 0.6, 0.26)
const DAWN := Color(1.0, 0.86, 0.52)

## Each model's patches of colour in the Navy's (ringbearer.gdshader): cloth navy, facings ivory, belts gold.
const HOODED := {Vector2i(1, 2): DEEP, Vector2i(1, 3): DEEP, Vector2i(0, 2): NAVY, Vector2i(0, 3): DEEP, Vector2i(5, 0): IVORY, Vector2i(5, 1): STEEL,
	Vector2i(5, 5): NAVY, Vector2i(5, 4): GOLD, Vector2i(6, 0): GOLD, Vector2i(6, 1): Color(0.5, 0.36, 0.17), Vector2i(3, 0): PALE, Vector2i(3, 1): GOLD,
	Vector2i(7, 3): DEEP, Vector2i(3, 4): IVORY, Vector2i(3, 5): GOLD}
const BEARDED := {Vector2i(6, 1): DEEP, Vector2i(6, 0): NAVY, Vector2i(1, 2): IVORY, Vector2i(2, 2): NAVY, Vector2i(2, 3): DEEP, Vector2i(1, 3): STEEL, Vector2i(7, 3): DEEP,
	Vector2i(3, 1): GOLD, Vector2i(3, 0): PALE, Vector2i(0, 3): NAVY, Vector2i(0, 2): NAVY, Vector2i(7, 4): GOLD, Vector2i(7, 5): NAVY, Vector2i(7, 1): DEEP, Vector2i(7, 0): NAVY,
	Vector2i(3, 5): STEEL, Vector2i(3, 4): IVORY, Vector2i(7, 2): GOLD}
const BROAD := {Vector2i(6, 0): NAVY, Vector2i(6, 1): DEEP, Vector2i(3, 1): Color(0.12, 0.19, 0.42), Vector2i(3, 0): NAVY, Vector2i(7, 3): DEEP, Vector2i(7, 0): IVORY, Vector2i(7, 1): STEEL,
	Vector2i(0, 2): GOLD, Vector2i(0, 3): GOLD, Vector2i(1, 2): PALE, Vector2i(1, 3): GOLD, Vector2i(4, 0): GOLD, Vector2i(4, 1): DEEP, Vector2i(2, 2): PALE, Vector2i(2, 3): GOLD, Vector2i(7, 2): GOLD}
const TOWNSMAN := {Vector2i(0, 2): NAVY, Vector2i(0, 3): DEEP, Vector2i(1, 2): IVORY, Vector2i(1, 3): STEEL, Vector2i(5, 0): NAVY, Vector2i(5, 1): DEEP, Vector2i(5, 5): NAVY, Vector2i(5, 4): GOLD,
	Vector2i(6, 0): GOLD, Vector2i(6, 1): Color(0.5, 0.36, 0.17), Vector2i(3, 0): PALE, Vector2i(3, 1): GOLD, Vector2i(7, 3): DEEP, Vector2i(3, 4): IVORY, Vector2i(3, 5): GOLD}
const CHARTS := {"armada_musketeer": HOODED, "armada_halberdier": BEARDED, "steam_grenadier": BROAD, "armada_bellringer": TOWNSMAN}


static func is_one(kind: String) -> bool:
	return CHARTS.has(kind)


# --- Shapes

## A rod of three sides and no ends: for the hundred little edges nobody sees the end of.
static func _rod(l: LowPoly, a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized() * r
	var y := way.cross(x)
	var mid := (a + b) * 0.5
	for k in 3:
		var p := x * cos(TAU * k / 3.0) + y * sin(TAU * k / 3.0)
		var q := x * cos(TAU * (k + 1) / 3.0) + y * sin(TAU * (k + 1) / 3.0)
		var tone := col.lightened(0.05 * k)
		l._tri(a + p, b + p, b + q, mid, tone)
		l._tri(a + p, b + q, a + q, mid, tone)


## A ring round an axis, thin; `from` and `to`: only part of the way round, in turns.
static func _hoop(l: LowPoly, centre: Vector3, normal: Vector3, r: float, thick: float, col: Color, sides := 18, from := 0.0, to := 1.0) -> void:
	var n := normal.normalized()
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x)
	var steps := maxi(2, roundi(sides * (to - from)))
	var last := Vector3.INF
	for i in steps + 1:
		var a := TAU * lerpf(from, to, float(i) / steps)
		var at := centre + (x * cos(a) + y * sin(a)) * r
		if last != Vector3.INF:
			_rod(l, last, at, thick * 1.15, col)
		last = at


## A plate cut from an egg: from one bearing to another (0 is ahead, a quarter turn is its left) and one height to
## another (degrees), with a lining, and an edge of gold if `lip` is more than nothing.
static func plate(l: LowPoly, centre: Vector3, radii: Vector3, az0: float, az1: float, el0: float, el1: float, col: Color, lip := 0.0, edge := GOLD, na := 6, ne := 3) -> void:
	var rows: Array = []
	for j in ne + 1:
		var el := deg_to_rad(lerpf(el0, el1, float(j) / ne))
		var row: Array[Vector3] = []
		for i in na + 1:
			var az := deg_to_rad(lerpf(az0, az1, float(i) / na))
			row.append(centre + Vector3(sin(az) * cos(el) * radii.x, sin(el) * radii.y, cos(az) * cos(el) * radii.z))
		rows.append(row)
	for j in ne:
		for i in na:
			var a: Vector3 = rows[j][i]
			var b: Vector3 = rows[j][i + 1]
			var c: Vector3 = rows[j + 1][i + 1]
			var d: Vector3 = rows[j + 1][i]
			var tone := col.lightened(0.05 * j) if (i + j) % 2 == 0 else col.darkened(0.03)
			l._tri(a, b, c, centre, tone)
			l._tri(a, c, d, centre, tone)
			if lip > 0.0 and absf(az1 - az0) < 200.0: # (a plate that stands clear shows its back)
				var beyond := (a + c) * 0.5 + ((a + c) * 0.5 - centre) * 4.0
				l._tri(a, b, c, beyond, DEEP)
				l._tri(a, c, d, beyond, DEEP)
	if lip <= 0.0:
		return
	for i in na:
		for row: Array in [rows[0], rows[ne]]:
			if (row[i] as Vector3).distance_to(row[i + 1]) > 0.02:
				_rod(l, row[i], row[i + 1], lip * 1.15, edge)
	if absf(az1 - az0) < 350.0:
		for j in ne:
			for i: int in [0, na]:
				_rod(l, rows[j][i], rows[j + 1][i], lip * 1.15, edge)


## A band of light across a face.
static func _visor(l: LowPoly, y: float, radii: Vector3, wide: float, half: float, col := LIGHT) -> void:
	plate(l, Vector3(0, y, 0), radii, -wide, wide, -half, half, col, 0.0, col, 8, 1)


## A flat blade standing on edge: a sail, a fin, a crest. `points` along its foot and `tops` over them.
static func _sail(l: LowPoly, points: Array, tops: Array, thick: float, col: Color, edge := GOLD, lip := 0.016) -> void:
	for i in points.size() - 1:
		var a: Vector3 = points[i]
		var b: Vector3 = points[i + 1]
		var c: Vector3 = tops[i + 1]
		var d: Vector3 = tops[i]
		var n := (b - a).cross(d - a)
		if n.length() < 0.000001:
			n = (b - a).cross(c - a)
		n = n.normalized() * thick
		for s: float in [-1.0, 1.0]:
			var off := n * s
			var from := (a + b + c + d) * 0.25 - off * 50.0
			l._tri(a + off, b + off, c + off, from, col if s > 0.0 else col.darkened(0.12))
			l._tri(a + off, c + off, d + off, from, col if s > 0.0 else col.darkened(0.12))
		_rod(l, d, c, lip * 1.15, edge)
	_rod(l, points[0], tops[0], lip * 1.15, edge)
	_rod(l, points[points.size() - 1], tops[tops.size() - 1], lip, edge)


# --- Clothes

static func clothes(kind: String) -> Dictionary:
	match kind:
		"armada_musketeer": return _fusilier()
		"armada_halberdier": return _lancer()
		"steam_grenadier": return _grenadier()
	return _resonator()


## What all of them wear alike: greaves, cuffs, a belt with a cell of light in it, and hanging plates.
static func _issue(out: Dictionary, light: Color, broad := 1.0) -> void:
	var hips := MagitechLook.fine()
	for s: float in [-1.0, 1.0]:
		plate(hips, Vector3(0, 0.1, 0), Vector3(0.47 * broad, 0.5, 0.46 * broad), s * 18.0, s * 62.0, -44.0, 6.0, NAVY, 0.02, GOLD, 3, 2)
		plate(hips, Vector3(0, 0.1, 0), Vector3(0.5 * broad, 0.5, 0.48 * broad), s * 72.0, s * 112.0, -36.0, 8.0, IVORY, 0.018, GOLD, 3, 2)
	for s: float in [-1.0, 1.0]: # and behind, parted like a coat's tails
		plate(hips, Vector3(0, 0.1, 0), Vector3(0.48 * broad, 0.62, 0.48 * broad), 180.0 + s * 5.0, 180.0 + s * 58.0, -40.0, 6.0, NAVY, 0.018, GOLD, 3, 2)
	_hoop(hips, Vector3(0, 0.2, 0.02), Vector3.UP, 0.41 * broad, 0.036, GOLD, 16)
	var clasp := MagitechLook.fine()
	MagitechLook.gem(clasp, Vector3(0, 0.19, 0.43 * broad), Vector3.UP, 0.17, 0.045, light)
	out["hips"] = hips.commit()
	out["hips:crystal"] = clasp.commit()
	for side: String in ["l", "r"]:
		var cuff := MagitechLook.fine()
		cuff.prism(Vector3(0, 0.05, 0), Vector3(0, 0.23, 0), 0.175 * broad, 0.215 * broad, 8, NAVY)
		cuff.prism(Vector3(0, 0.225, 0), Vector3(0, 0.255, 0), 0.225 * broad, 0.225 * broad, 8, GOLD)
		cuff.prism(Vector3(0, 0.03, 0), Vector3(0, 0.055, 0), 0.18 * broad, 0.185 * broad, 8, PALE)
		out["lowerarm." + side] = cuff.commit()
		var greave := MagitechLook.fine()
		greave.prism(Vector3(0, 0.02, 0), Vector3(0, 0.2, 0), 0.19 * broad, 0.165 * broad, 7, NAVY)
		greave.prism(Vector3(0, 0.0, 0), Vector3(0, 0.03, 0), 0.2 * broad, 0.2 * broad, 7, GOLD)
		out["lowerleg." + side] = greave.commit()


static func _fusilier() -> Dictionary:
	var out := {}
	_issue(out, LIGHT)
	var head := MagitechLook.fine()
	var c := Vector3(0, 0.6, 0)
	plate(head, c, Vector3(0.66, 0.66, 0.66), 0.0, 360.0, 14.0, 90.0, NAVY, 0.0, GOLD, 12, 4) # the skull of the helm
	plate(head, c, Vector3(0.64, 0.66, 0.64), 62.0, 298.0, -34.0, 14.0, NAVY.darkened(0.1), 0.02, GOLD, 9, 2) # its neck
	plate(head, c, Vector3(0.635, 0.66, 0.645), -66.0, 66.0, -46.0, 16.0, DEEP, 0.0, GOLD, 8, 3) # what is behind the light: no face
	for s: float in [-1.0, 1.0]: # two cheeks that meet at the chin
		plate(head, c, Vector3(0.68, 0.7, 0.7), s * 3.0, s * 66.0, -42.0, -7.0, IVORY, 0.018, GOLD, 4, 2)
	_hoop(head, Vector3(0, 0.77, 0), Vector3.UP, 0.66, 0.03, GOLD, 18)
	# The crest: a ship's prow that rises from the brow and runs back.
	_sail(head, [Vector3(0, 0.82, 0.64), Vector3(0, 1.12, 0.38), Vector3(0, 1.27, 0.0), Vector3(0, 1.12, -0.4), Vector3(0, 0.84, -0.64)],
		[Vector3(0, 1.0, 0.8), Vector3(0, 1.42, 0.46), Vector3(0, 1.62, -0.06), Vector3(0, 1.5, -0.56), Vector3(0, 1.2, -0.92)], 0.022, IVORY, GOLD, 0.022)
	for s: float in [-1.0, 1.0]:
		_hoop(head, Vector3(s * 0.67, 0.62, 0.02), Vector3(s, 0, 0), 0.13, 0.024, GOLD, 10)
		MagitechLook.vane(head, [Vector3(s * 0.67, 0.72, -0.06), Vector3(s * 0.76, 0.98, -0.3), Vector3(s * 0.74, 1.18, -0.62)], 0.045, PALE)
	var face := MagitechLook.fine()
	_visor(face, 0.6, Vector3(0.665, 0.66, 0.685), 64.0, 7.5)
	for s: float in [-1.0, 1.0]:
		MagitechLook.gem(face, Vector3(s * 0.69, 0.62, 0.02), Vector3(0, 1, 0), 0.17, 0.05, LIGHT)
	MagitechLook.gem(face, Vector3(0, 0.95, 0.68), Vector3(0, 1, 0.1), 0.2, 0.05, MagitechLook.VIOLET)
	out["head"] = head.commit()
	out["head:crystal"] = face.commit()
	var chest := MagitechLook.fine()
	var heart := MagitechLook.fine()
	_cuirass(chest, heart, LIGHT)
	# The left shoulder in ivory, with a rank on it; the right in navy, smaller, clear of the rifle's stock.
	plate(chest, Vector3(0.5, 0.2, 0.0), Vector3(0.3, 0.28, 0.34), 0.0, 180.0, 0.0, 78.0, IVORY, 0.024, GOLD, 7, 3)
	plate(chest, Vector3(0.54, 0.1, 0.0), Vector3(0.3, 0.22, 0.32), 10.0, 170.0, -14.0, 28.0, NAVY, 0.02, GOLD, 6, 2)
	plate(chest, Vector3(-0.48, 0.2, 0.0), Vector3(0.27, 0.23, 0.3), 180.0, 360.0, 0.0, 78.0, NAVY, 0.022, GOLD, 6, 2)
	# The back: a cell of light held off the plate by a gold hoop, between two sails.
	_hoop(chest, Vector3(0, 0.12, -0.56), Vector3(0, 0, 1), 0.24, 0.028, GOLD, 14, 0.08, 0.92)
	chest.box(Vector3(0, 0.12, -0.42), Vector3(0.3, 0.4, 0.12), DEEP)
	for s: float in [-1.0, 1.0]:
		_sail(chest, [Vector3(s * 0.16, -0.3, -0.42), Vector3(s * 0.22, 0.1, -0.48), Vector3(s * 0.24, 0.36, -0.46)],
			[Vector3(s * 0.26, -0.56, -0.7), Vector3(s * 0.52, 0.06, -0.94), Vector3(s * 0.6, 0.62, -0.92)], 0.014, NAVY.lightened(0.06), GOLD, 0.018)
	MagitechLook.gem(heart, Vector3(0, 0.1, -0.58), Vector3.UP, 0.62, 0.11, LIGHT)
	out["chest"] = chest.commit()
	out["chest:crystal"] = heart.commit()
	return out


## The breastplate all of them but the Resonator wear: two plates that meet at a keel, and a heart of light.
static func _cuirass(chest: LowPoly, heart: LowPoly, light: Color, wide := 1.0) -> void:
	for s: float in [-1.0, 1.0]:
		plate(chest, Vector3(0, 0.0, -0.02), Vector3(0.45 * wide, 0.46, 0.45), s * 5.0, s * 88.0, -40.0, 42.0, NAVY, 0.02, GOLD, 5, 3)
		MagitechLook.vane(chest, [Vector3(s * 0.07, -0.08, 0.46), Vector3(s * 0.2, 0.08, 0.42), Vector3(s * 0.32, 0.2, 0.32)], 0.03, IVORY)
	plate(chest, Vector3(0, 0.0, -0.02), Vector3(0.44 * wide, 0.46, 0.42), 100.0, 260.0, -40.0, 42.0, NAVY.darkened(0.1), 0.02, GOLD, 6, 3)
	_hoop(chest, Vector3(0, 0.0, 0.45), Vector3(0, 0.1, 1), 0.105, 0.022, GOLD, 12)
	MagitechLook.gem(heart, Vector3(0, -0.01, 0.47), Vector3.UP, 0.2, 0.066, light)


static func _lancer() -> Dictionary:
	var out := {}
	_issue(out, DAWN, 1.04)
	var head := MagitechLook.fine()
	var c := Vector3(0, 0.6, 0)
	plate(head, c, Vector3(0.68, 0.7, 0.68), 0.0, 360.0, 16.0, 90.0, IVORY, 0.0, GOLD, 12, 4)
	plate(head, c, Vector3(0.66, 0.7, 0.66), 58.0, 302.0, -36.0, 16.0, NAVY, 0.022, GOLD, 9, 2)
	plate(head, c, Vector3(0.655, 0.72, 0.665), -62.0, 62.0, -50.0, 18.0, DEEP, 0.0, GOLD, 8, 3)
	for s: float in [-1.0, 1.0]: # the face: two long plates with a line of light between and across them
		plate(head, c, Vector3(0.7, 0.78, 0.74), s * 7.0, s * 62.0, -46.0, -3.0, NAVY, 0.02, GOLD, 4, 3)
	_hoop(head, Vector3(0, 0.8, 0), Vector3.UP, 0.69, 0.034, GOLD, 18)
	# A comb over the skull, and the halo that stands behind it touching nothing.
	MagitechLook.vane(head, [Vector3(0, 0.84, 0.7), Vector3(0, 1.22, 0.4), Vector3(0, 1.36, 0.0), Vector3(0, 1.2, -0.42), Vector3(0, 0.86, -0.7)], 0.07, GOLD)
	_hoop(head, Vector3(0, 0.78, -0.86), Vector3(0, 0.12, 1), 0.78, 0.04, GOLD, 24, 0.0, 1.0)
	for k in 7: # rays, longest at the top
		var a := PI * 0.5 + (k - 3) * 0.46
		var way := Vector3(cos(a), sin(a), 0)
		MagitechLook.vane(head, [Vector3(0, 0.78, -0.86) + way * 0.79, Vector3(0, 0.78, -0.88) + way * (1.16 - absf(k - 3) * 0.07)], 0.05, PALE if k % 2 == 0 else IVORY)
	var face := MagitechLook.fine()
	_visor(face, 0.6, Vector3(0.685, 0.68, 0.71), 58.0, 7.0)
	face.box(Vector3(0, 0.4, 0.68), Vector3(0.07, 0.36, 0.05), LIGHT)
	_hoop(face, Vector3(0, 0.78, -0.86), Vector3(0, 0.12, 1), 0.64, 0.016, LIGHT, 20)
	MagitechLook.gem(face, Vector3(0, 1.0, 0.7), Vector3(0, 1, 0), 0.22, 0.06, LIGHT)
	out["head"] = head.commit()
	out["head:crystal"] = face.commit()
	var chest := MagitechLook.fine()
	var heart := MagitechLook.fine()
	_cuirass(chest, heart, DAWN, 1.06)
	for s: float in [-1.0, 1.0]: # three plates down each shoulder, each standing clear of the last
		var from := 0.0 if s > 0.0 else 180.0
		for k in 3:
			plate(chest, Vector3(s * (0.5 + k * 0.05), 0.24 - k * 0.12, 0.0), Vector3(0.38, 0.32, 0.42) * (1.0 - k * 0.06), from + 4.0, from + 176.0, 2.0 - k * 6.0, 76.0 - k * 36.0,
				[IVORY, NAVY, NAVY.darkened(0.12)][k], 0.026, GOLD, 7, 2)
		MagitechLook.gem(heart, Vector3(s * 0.6, 0.6, 0.0), Vector3(s * 0.25, 1, 0), 0.24, 0.055, LIGHT)
	# A keel down the back, with a row of three cells set in it.
	_sail(chest, [Vector3(0, -0.36, -0.4), Vector3(0, 0.0, -0.44), Vector3(0, 0.36, -0.42)], [Vector3(0, -0.6, -0.62), Vector3(0, -0.02, -0.74), Vector3(0, 0.5, -0.62)], 0.05, NAVY, GOLD, 0.022)
	for k in 3:
		_hoop(chest, Vector3(0, 0.26 - k * 0.24, -0.66), Vector3.BACK, 0.1, 0.018, GOLD, 10)
		MagitechLook.gem(heart, Vector3(0, 0.25 - k * 0.24, -0.72), Vector3.FORWARD, 0.2, 0.075, DAWN if k != 1 else LIGHT)
	out["chest"] = chest.commit()
	out["chest:crystal"] = heart.commit()
	return out


static func _grenadier() -> Dictionary:
	var out := {}
	_issue(out, EMBER, 1.12)
	var head := MagitechLook.fine()
	var c := Vector3(0, 0.58, 0)
	plate(head, c, Vector3(0.72, 0.62, 0.7), 0.0, 360.0, 10.0, 90.0, NAVY, 0.0, GOLD, 12, 4)
	plate(head, c, Vector3(0.7, 0.66, 0.68), 0.0, 360.0, -40.0, 10.0, DEEP, 0.0, GOLD, 14, 2)
	plate(head, c, Vector3(0.75, 0.7, 0.75), -52.0, 52.0, -44.0, -16.0, IVORY, 0.022, GOLD, 6, 2) # the jaw
	_hoop(head, Vector3(0, 0.7, 0), Vector3.UP, 0.715, 0.036, GOLD, 18)
	for k in 5: # ribs over the top, front to back
		var x := (k - 2) * 0.2
		var high := 1.2 - absf(k - 2) * 0.07
		MagitechLook.vane(head, [Vector3(x, 0.74, 0.66 - absf(x) * 0.3), Vector3(x, high, 0.22), Vector3(x, high - 0.03, -0.24), Vector3(x, 0.74, -0.68)], 0.045 if k != 2 else 0.065, GOLD if k % 2 == 0 else IVORY)
	var face := MagitechLook.fine()
	for k in 3: # three eyes, the middle one over the others
		var at := Vector3((k - 1) * 0.27, 0.6 if k != 1 else 0.86, 0.66 if k != 1 else 0.62)
		var out_way := Vector3((k - 1) * 0.34, 0.0 if k != 1 else 0.3, 1).normalized()
		_hoop(head, at, out_way, 0.125, 0.03, GOLD, 12)
		face.prism(at - out_way * 0.02, at + out_way * 0.05, 0.115, 0.07, 10, EMBER if k != 1 else LIGHT)
	out["head"] = head.commit()
	out["head:crystal"] = face.commit()
	var chest := MagitechLook.fine()
	var heart := MagitechLook.fine()
	_cuirass(chest, heart, EMBER, 1.14)
	for k in 6: # the collar the helm sits down into: six stiff plates, open in front
		var a := 58.0 + k * 41.0
		plate(chest, Vector3(0, 0.12, -0.02), Vector3(0.72, 0.62, 0.7), a + 2.0, a + 38.0, 14.0, 44.0, NAVY if k % 2 == 0 else IVORY, 0.022, GOLD, 2, 2)
	for s: float in [-1.0, 1.0]:
		var from := 0.0 if s > 0.0 else 180.0
		plate(chest, Vector3(s * 0.56, 0.14, 0.0), Vector3(0.36, 0.32, 0.4), from, from + 180.0, -20.0, 74.0, NAVY, 0.03, GOLD, 7, 3)
		_hoop(chest, Vector3(s * 0.88, 0.2, 0.0), Vector3(s, 0.3, 0), 0.12, 0.024, PALE, 10)
		MagitechLook.gem(heart, Vector3(s * 0.88, 0.2, 0.0), Vector3(s, 0.3, 0), 0.16, 0.07, EMBER)
		# The mortars: two bells of staves on the back, mouths up, a star of ember in each.
		var foot := Vector3(s * 0.24, -0.3, -0.52)
		var mouth := Vector3(s * 0.36, 0.72, -0.82)
		var up := (mouth - foot).normalized()
		var side := up.cross(Vector3.BACK).normalized()
		var fore := side.cross(up)
		for k in 6:
			var a := TAU * k / 6.0
			var way := side * cos(a) + fore * sin(a)
			MagitechLook.vane(chest, [foot + way * 0.08, foot + up * 0.3 + way * 0.19, foot + up * 0.75 + way * 0.17, mouth + way * 0.25], 0.075, NAVY.lightened(0.05) if k % 2 == 0 else GOLD)
		for t: float in [0.28, 0.62, 0.92]:
			_hoop(chest, foot.lerp(mouth, t), up, 0.2, 0.024, GOLD if t != 0.62 else IVORY, 12)
		MagitechLook.gem(heart, foot.lerp(mouth, 0.55), up, 0.8, 0.12, EMBER)
	out["chest"] = chest.commit()
	out["chest:crystal"] = heart.commit()
	return out


static func _resonator() -> Dictionary:
	var out := {}
	_issue(out, DAWN)
	var head := MagitechLook.fine()
	# No helm: a close cap swept back off the brow, a circlet, and one lens held before the eye.
	plate(head, Vector3(0, 0.56, -0.03), Vector3(0.62, 0.62, 0.62), 0.0, 360.0, 34.0, 90.0, NAVY, 0.0, GOLD, 14, 3)
	plate(head, Vector3(0, 0.56, -0.03), Vector3(0.62, 0.62, 0.62), 78.0, 282.0, -18.0, 34.0, NAVY.darkened(0.08), 0.02, GOLD, 8, 2)
	_hoop(head, Vector3(0, 0.9, -0.03), Vector3(0, 1, 0.08), 0.53, 0.032, GOLD, 18)
	_hoop(head, Vector3(0.22, 0.42, 0.68), Vector3(0.18, 0, 1), 0.14, 0.022, GOLD, 12)
	MagitechLook.vane(head, [Vector3(0.6, 0.56, 0.1), Vector3(0.52, 0.5, 0.48), Vector3(0.34, 0.44, 0.66)], 0.035, PALE)
	for s: float in [-1.0, 1.0]: # what it listens with: three open hoops a side, each wider than the last
		for k in 3:
			_hoop(head, Vector3(s * (0.63 + k * 0.09), 0.5, -0.02), Vector3(s, 0.1, 0), 0.1 + k * 0.05, 0.018, [GOLD, IVORY, PALE][k], 12)
	var face := MagitechLook.fine()
	face.prism(Vector3(0.22, 0.42, 0.675), Vector3(0.223, 0.42, 0.69), 0.125, 0.125, 10, LIGHT)
	MagitechLook.gem(face, Vector3(0, 0.94, 0.54), Vector3(0, 1, 0.1), 0.24, 0.055, DAWN)
	for s: float in [-1.0, 1.0]:
		MagitechLook.gem(face, Vector3(s * 0.74, 0.5, -0.02), Vector3(s, 0.1, 0), 0.26, 0.04, LIGHT)
	out["head"] = head.commit()
	out["head:crystal"] = face.commit()
	var chest := MagitechLook.fine()
	var heart := MagitechLook.fine()
	# A long coat's collar and lapels in ivory over navy, no breastplate.
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(chest, [Vector3(s * 0.34, 0.32, 0.2), Vector3(s * 0.2, 0.08, 0.4), Vector3(s * 0.08, -0.3, 0.4)], 0.07, IVORY)
		plate(chest, Vector3(0, 0.06, -0.02), Vector3(0.6, 0.6, 0.56), s * 70.0, s * 176.0, 16.0, 40.0, NAVY, 0.022, GOLD, 5, 2)
		plate(chest, Vector3(s * 0.46, 0.2, 0.0), Vector3(0.26, 0.22, 0.28), 0.0 if s > 0.0 else 180.0, 180.0 if s > 0.0 else 360.0, 0.0, 78.0, IVORY, 0.02, GOLD, 6, 2)
	_hoop(chest, Vector3(0, 0.02, 0.42), Vector3(0, 0.1, 1), 0.1, 0.02, GOLD, 12)
	MagitechLook.gem(heart, Vector3(0, 0.02, 0.44), Vector3.UP, 0.2, 0.06, DAWN)
	# The back: a gold bell with nothing to hang it from but light, and eight tines round it, each its own note.
	var at := Vector3(0, 0.12, -0.66)
	_hoop(chest, at, Vector3.BACK, 0.44, 0.03, GOLD, 20)
	for k in 8:
		var a := TAU * k / 8.0
		var way := Vector3(cos(a), sin(a), 0)
		var long := 0.2 + 0.05 * (k % 4)
		for t: float in [-1.0, 1.0]:
			var off := Vector3(-way.y, way.x, 0) * 0.032 * t
			chest.prism(at + way * 0.46 + off, at + way * (0.48 + long) + off, 0.014, 0.011, 4, PALE if k % 2 == 0 else IVORY)
	chest.prism(at + Vector3(0, 0.16, 0), at + Vector3(0, 0.02, 0), 0.07, 0.13, 10, GOLD)
	chest.prism(at + Vector3(0, 0.02, 0), at + Vector3(0, -0.14, 0), 0.13, 0.2, 10, GOLD.lightened(0.05))
	_hoop(chest, at + Vector3(0, -0.14, 0), Vector3.UP, 0.2, 0.022, PALE, 14)
	MagitechLook.gem(heart, at + Vector3(0, -0.22, 0), Vector3.DOWN, 0.22, 0.06, DAWN)
	MagitechLook.gem(heart, at + Vector3(0, 0.27, 0), Vector3.UP, 0.18, 0.045, LIGHT)
	_hoop(heart, at, Vector3.BACK, 0.36, 0.013, LIGHT, 18)
	out["chest"] = chest.commit()
	out["chest:crystal"] = heart.commit()
	return out


# --- Arms: the gold and enamel, and the light, as one mesh of two surfaces

static var _arms := {}

static func arm(kind: String) -> Mesh:
	if not _arms.has(kind):
		_arms[kind] = _make_arm(kind)
	return _arms[kind]


static func _make_arm(kind: String) -> Mesh:
	var l := MagitechLook.fine()
	var g := MagitechLook.fine()
	match kind:
		"armada_musketeer": _rail_rifle(l, g)
		"armada_halberdier": _halberd(l, g)
		"steam_grenadier": _hammer(l, g)
		_: _tuning_staff(l, g)
	return MagitechLook.join(l.commit(), g.commit())


## Held along -Z. Two rails and a bolt of light between them; nothing for a barrel.
static func _rail_rifle(l: LowPoly, g: LowPoly) -> void:
	_sail(l, [Vector3(0, -0.12, 0.5), Vector3(0, -0.07, 0.22), Vector3(0, -0.03, 0.04)], [Vector3(0, 0.05, 0.52), Vector3(0, 0.05, 0.22), Vector3(0, 0.06, 0.04)], 0.03, NAVY, GOLD, 0.014)
	l.box(Vector3(0, -0.035, 0.52), Vector3(0.08, 0.19, 0.03), IVORY)
	l.prism(Vector3(0, -0.02, 0.05), Vector3(0, -0.17, 0.1), 0.034, 0.03, 6, IVORY)
	l.box(Vector3(0, 0.02, -0.07), Vector3(0.09, 0.12, 0.24), NAVY)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.05, 0.02, -0.07), Vector3(0.012, 0.05, 0.19), GOLD)
	for s: float in [-1.0, 1.0]: # the rails, over and under
		MagitechLook.vane(l, [Vector3(0, 0.02 + s * 0.05, -0.12), Vector3(0, 0.02 + s * 0.085, -0.34), Vector3(0, 0.02 + s * 0.078, -0.8), Vector3(0, 0.02 + s * 0.05, -1.18), Vector3(0, 0.02 + s * 0.02, -1.4)], 0.036, GOLD if s > 0.0 else IVORY)
	for z: float in [-0.42, -0.68, -0.94]:
		_hoop(l, Vector3(0, 0.02, z), Vector3.BACK, 0.092 + (z + 0.42) * 0.03, 0.013, PALE, 12)
	_hoop(l, Vector3(0, 0.17, -0.12), Vector3.BACK, 0.045, 0.01, GOLD, 12) # a sight that is only a hoop
	l.box(Vector3(0, 0.11, -0.12), Vector3(0.02, 0.05, 0.03), GOLD)
	MagitechLook.gem(g, Vector3(0, 0.02, -0.5), Vector3.FORWARD, 0.92, 0.04, LIGHT)
	MagitechLook.gem(g, Vector3(0, 0.02, -1.22), Vector3.FORWARD, 0.24, 0.022, MagitechLook.VIOLET, 5)
	MagitechLook.gem(g, Vector3(0, -0.1, -0.24), Vector3.FORWARD, 0.2, 0.035, LIGHT)
	g.prism(Vector3(0, 0.17, -0.118), Vector3(0, 0.17, -0.124), 0.038, 0.038, 10, LIGHT)


## Held along -Z. The haft is real; the axe is a crescent of light that stands off a gold bow.
static func _halberd(l: LowPoly, g: LowPoly) -> void:
	l.prism(Vector3(0, 0, 0.52), Vector3(0, 0, -1.5), 0.026, 0.026, 6, NAVY)
	for z: float in [0.46, 0.05, -0.35, -1.1]:
		l.prism(Vector3(0, 0, z), Vector3(0, 0, z - 0.05), 0.038, 0.038, 6, GOLD)
	l.prism(Vector3(0, 0, 0.52), Vector3(0, 0, 0.62), 0.034, 0.0, 6, GOLD)
	MagitechLook.vane(l, [Vector3(0, 0.0, -1.16), Vector3(0, 0.16, -1.24), Vector3(0, 0.22, -1.5), Vector3(0, 0.14, -1.78)], 0.045, GOLD)
	MagitechLook.vane(l, [Vector3(0, 0.0, -1.3), Vector3(0, -0.14, -1.42), Vector3(0, -0.3, -1.38)], 0.045, IVORY)
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.03, 0.0, -1.44), Vector3(s * 0.05, 0, -1.6), Vector3(0, 0, -1.76)], 0.03, PALE)
	# The blade: a crescent, thin at its edge.
	var last: Array = []
	for i in 9:
		var a := lerpf(-1.05, 1.05, i / 8.0)
		var inner := Vector3(0, 0.27 + cos(a) * 0.06, -1.48 - sin(a) * 0.36)
		var outer := inner + Vector3(0, cos(a) * 0.2, -sin(a) * 0.16) * maxf(0.0, cos(a * 1.45))
		if not last.is_empty():
			var mid := (inner + outer) * 0.5
			for s: float in [-1.0, 1.0]:
				var from := mid - Vector3(s, 0, 0)
				var off := Vector3(0.022 * s, 0, 0)
				g._tri(last[0] + off, inner + off, outer, from, LIGHT)
				g._tri(last[0] + off, outer, last[1], from, LIGHT.lightened(0.15))
		last = [inner, outer]
	MagitechLook.gem(g, Vector3(0, 0, -1.86), Vector3.FORWARD, 0.46, 0.045, DAWN)
	MagitechLook.gem(g, Vector3(0, 0, -1.5), Vector3.FORWARD, 0.16, 0.034, LIGHT)


## Held along +Y. Two halves of a hammer, and what throws them apart between.
static func _hammer(l: LowPoly, g: LowPoly) -> void:
	l.prism(Vector3(0, -0.24, 0), Vector3(0, 0.42, 0), 0.028, 0.028, 6, NAVY)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.03, 0), 0.036, 0.036, 6, IVORY)
	for y: float in [-0.22, 0.04, 0.4]:
		l.prism(Vector3(0, y, 0), Vector3(0, y + 0.03, 0), 0.044, 0.044, 6, GOLD)
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(0, 0.42, 0), Vector3(s * 0.07, 0.47, 0), Vector3(s * 0.12, 0.6, 0.0)], 0.036, GOLD)
		l.prism(Vector3(s * 0.12, 0.62, 0), Vector3(s * 0.24, 0.62, 0), 0.11, 0.145, 8, NAVY)
		l.prism(Vector3(s * 0.24, 0.62, 0), Vector3(s * 0.31, 0.62, 0), 0.155, 0.135, 8, GOLD)
		l.prism(Vector3(s * 0.31, 0.62, 0), Vector3(s * 0.325, 0.62, 0), 0.1, 0.09, 8, IVORY)
		_hoop(l, Vector3(s * 0.17, 0.62, 0), Vector3.RIGHT, 0.135, 0.014, PALE, 12)
		for k in 4: # claws, reaching in for the ember and not holding it
			var a := TAU * k / 4.0 + PI * 0.25
			MagitechLook.vane(l, [Vector3(s * 0.12, 0.62 + sin(a) * 0.1, cos(a) * 0.1), Vector3(s * 0.05, 0.62 + sin(a) * 0.115, cos(a) * 0.115)], 0.02, GOLD)
	MagitechLook.gem(g, Vector3(-0.015, 0.62, 0), Vector3.RIGHT, 0.24, 0.085, EMBER)
	_hoop(g, Vector3(0, 0.62, 0), Vector3.RIGHT, 0.125, 0.009, DAWN, 14)
	MagitechLook.gem(g, Vector3(0, -0.29, 0), Vector3.DOWN, 0.1, 0.024, EMBER, 5)


## Held along +Y. A tuning fork as long as an arm, singing to a splinter between its tines.
static func _tuning_staff(l: LowPoly, g: LowPoly) -> void:
	l.prism(Vector3(0, -0.24, 0), Vector3(0, 0.36, 0), 0.024, 0.024, 6, NAVY)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.02, 0), 0.032, 0.032, 6, IVORY)
	for y: float in [-0.23, 0.03, 0.33]:
		l.prism(Vector3(0, y, 0), Vector3(0, y + 0.03, 0), 0.04, 0.04, 6, GOLD)
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(0, 0.36, 0), Vector3(s * 0.09, 0.42, 0), Vector3(s * 0.105, 0.52, 0)], 0.04, GOLD)
		l.prism(Vector3(s * 0.1, 0.47, 0), Vector3(s * 0.1, 0.92, 0), 0.024, 0.018, 5, GOLD.lightened(0.05))
		l.prism(Vector3(s * 0.1, 0.92, 0), Vector3(s * 0.1, 0.96, 0), 0.03, 0.02, 5, PALE)
	_hoop(l, Vector3(0, 0.56, 0), Vector3.UP, 0.13, 0.012, IVORY, 14)
	MagitechLook.gem(g, Vector3(0, 0.62, 0), Vector3.UP, 0.34, 0.04, LIGHT)
	_hoop(g, Vector3(0, 0.74, 0), Vector3.UP, 0.15, 0.008, DAWN, 14)
	_hoop(g, Vector3(0, 0.86, 0), Vector3.UP, 0.18, 0.007, DAWN, 14)
