class_name MagitechForms
## What a Magitechian's weapon grows when it becomes something else (Magitech.EVOLUTIONS, DEC-065): gold, ivory and
## crystal about the weapon it was, as large as the weapon itself, so that it is another one at a glance. In the
## weapon's own metres: the barrel runs down -Z, the grip hangs under the middle (MagitechLook).

const GOLD := MagitechLook.GOLD
const PALE := MagitechLook.PALE
const IVORY := MagitechLook.IVORY
const NIGHT := MagitechLook.NIGHT
const CRYSTAL := MagitechLook.CRYSTAL
const VIOLET := MagitechLook.VIOLET
const FLAME := Color(1.0, 0.5, 0.18)
const SUN := Color(1.0, 0.86, 0.5)

static var _made := {}
static var _star: Mesh


## [the gold, the crystal]
static func meshes(evo: String) -> Array:
	if not _made.has(evo):
		var l := MagitechLook.fine()
		var c := MagitechLook.fine()
		match evo:
			"twin_sparks": _twin(l, c)
			"star_rifle": _rifle(l, c)
			"titan_fist": _fist(l, c)
			"hundred_hands": _hands(l, c)
			"skybreaker": _skybreaker(l, c)
			"star_nail": _nail(l, c)
			"dragon_horn": _dragon(l, c)
			"long_horn": _long_horn(l, c)
			"twin_discs": _two_discs(l, c)
			"moon_disc": _moon(l, c)
			"prism_lens": _prism(l, c)
			"sun_glass": _sun(l, c)
			"cluster_mortar": _cluster(l, c)
			"comet": _comet(l, c)
			"swarm_pipe": _swarm(l, c)
			"great_pipe": _great_pipe(l, c)
			"grand_harp": _grand_harp(l, c)
			"war_harp": _war_harp(l, c)
		_made[evo] = [l.commit(), c.commit()]
	return _made[evo]


static func _round(k: int, of: int, turn := 0.0) -> Vector3:
	var a := TAU * k / of + turn
	return Vector3(cos(a), sin(a), 0)


# --- Spark Pistol

## A second barrel over the first, its own crystal in it, and a yoke that holds the two.
static func _twin(l: LowPoly, c: LowPoly) -> void:
	var up := Vector3(0, 0.082, 0)
	for s: float in [1.0, -1.0]:
		MagitechLook.vane(l, [up + Vector3(0.01 * s, 0.006, 0.02), up + Vector3(0.048 * s, 0.012, -0.05), up + Vector3(0.052 * s, 0.01, -0.13), up + Vector3(0.028 * s, 0.004, -0.21), up + Vector3(0.01 * s, 0, -0.28)], 0.016, IVORY)
		l.box(up + Vector3(0.054 * s, 0.01, -0.09), Vector3(0.012, 0.024, 0.07), GOLD)
		MagitechLook.vane(l, [Vector3(0.05 * s, 0.0, -0.02), Vector3(0.082 * s, 0.045, -0.03), Vector3(0.046 * s, 0.09, -0.02)], 0.014, PALE)
	MagitechLook.ring(l, up + Vector3(0, 0, -0.2), Vector3.BACK, 0.034, 0.005, PALE, 12)
	MagitechLook.gem(c, up + Vector3(0, 0.004, -0.105), Vector3.FORWARD, 0.15, 0.029, VIOLET)
	MagitechLook.gem(c, up + Vector3(0, 0, -0.268), Vector3.FORWARD, 0.03, 0.007, Color.WHITE, 4)


## Twice as long: two rails of ivory, hoops along them, a stock behind and a glass over the top.
static func _rifle(l: LowPoly, c: LowPoly) -> void:
	for s: float in [1.0, -1.0]:
		MagitechLook.vane(l, [Vector3(0.03 * s, 0.012, -0.16), Vector3(0.034 * s, 0.012, -0.34), Vector3(0.026 * s, 0.008, -0.52), Vector3(0.008 * s, 0, -0.7)], 0.017, IVORY)
		l.prism(Vector3(0.036 * s, 0.012, -0.24), Vector3(0.034 * s, 0.01, -0.44), 0.009, 0.009, 4, GOLD)
	for z: float in [-0.3, -0.42, -0.54]:
		MagitechLook.ring(l, Vector3(0, 0.006, z), Vector3.BACK, 0.04 + (z + 0.3) * 0.04, 0.006, PALE, 12)
	MagitechLook.vane(l, [Vector3(0, 0.0, 0.08), Vector3(0, -0.01, 0.2), Vector3(0, -0.07, 0.33)], 0.03, IVORY)
	l.prism(Vector3(0, -0.02, 0.3), Vector3(0, -0.12, 0.34), 0.022, 0.018, 5, GOLD)
	for z: float in [0.02, -0.14]: # the glass
		MagitechLook.ring(l, Vector3(0, 0.082, z), Vector3.BACK, 0.024, 0.006, GOLD, 12)
		l.prism(Vector3(0, 0.03, z), Vector3(0, 0.06, z), 0.007, 0.006, 4, GOLD)
	c.prism(Vector3(0, 0.082, 0.01), Vector3(0, 0.082, -0.13), 0.013, 0.018, 8, SUN)
	MagitechLook.gem(c, Vector3(0, 0.006, -0.4), Vector3.FORWARD, 0.34, 0.017, CRYSTAL)
	MagitechLook.gem(c, Vector3(0, 0, -0.69), Vector3.FORWARD, 0.09, 0.012, Color.WHITE, 4)


# --- Thunder Gauntlet

## A fist about the fist: four great knuckles of gold that hang a finger's breadth from the hand.
static func _fist(l: LowPoly, c: LowPoly) -> void:
	for i in 4:
		var x := -0.075 + i * 0.05
		l.box(Vector3(x, 0.034, -0.135), Vector3(0.044, 0.076, 0.07), GOLD.lightened(0.06 * (i % 2)))
		l.box(Vector3(x, -0.04, -0.115), Vector3(0.042, 0.058, 0.085), IVORY)
		l.prism(Vector3(x, 0.05, -0.165), Vector3(x, 0.036, -0.225), 0.021, 0.0, 4, PALE)
		MagitechLook.gem(c, Vector3(x, 0.0, -0.166), Vector3.FORWARD, 0.05, 0.013, SUN, 4)
	l.box(Vector3(-0.118, -0.02, -0.05), Vector3(0.04, 0.06, 0.13), GOLD, Vector3(0, 16, 0))
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.09, 0.0, 0.1), Vector3(s * 0.135, 0.055, 0.17), Vector3(s * 0.15, 0.13, 0.27)], 0.026, IVORY)
	MagitechLook.ring(l, Vector3(0, -0.01, 0.1), Vector3.BACK, 0.118, 0.014, GOLD, 14)
	MagitechLook.gem(c, Vector3(0, 0.11, 0.02), Vector3(0, 0.5, -1), 0.14, 0.036, SUN)


## Small hands of light, fanned behind the wrist like a peacock's tail.
static func _hands(l: LowPoly, c: LowPoly) -> void:
	for k in 7:
		var a := PI * (0.02 + 0.96 * k / 6.0)
		var out := Vector3(cos(a), sin(a), 0)
		var side := Vector3(-sin(a), cos(a), 0)
		var palm := out * 0.17 + Vector3(0, 0.0, 0.07)
		MagitechLook.vane(l, [out * 0.085 + Vector3(0, 0, 0.16), out * 0.135 + Vector3(0, 0, 0.12), palm], 0.012, GOLD if k % 2 == 0 else IVORY)
		MagitechLook.gem(c, palm + out * 0.012, out + Vector3(0, 0, -0.5), 0.05, 0.016, CRYSTAL if k % 2 == 0 else VIOLET, 5)
		for f in 3: # three fingers each
			MagitechLook.gem(c, palm + out * 0.045 + side * (f - 1) * 0.015 + Vector3(0, 0, -0.018), out + side * (f - 1) * 0.35 + Vector3(0, 0, -0.6), 0.045, 0.006, CRYSTAL if k % 2 == 0 else VIOLET, 4)
	MagitechLook.ring(l, Vector3(0, -0.005, 0.15), Vector3.BACK, 0.1, 0.008, PALE, 14)


# --- Coil Lance

## Longer by half, and wings of gold at the root of the point.
static func _skybreaker(l: LowPoly, c: LowPoly) -> void:
	for k in 3:
		var out := _round(k, 3, PI * 0.5 + PI / 3.0)
		MagitechLook.vane(l, [out * 0.03 + Vector3(0, 0, -0.26), out * 0.092 + Vector3(0, 0, -0.36), out * 0.085 + Vector3(0, 0, -0.55), out * 0.04 + Vector3(0, 0, -0.78), Vector3(0, 0, -0.98)], 0.02, IVORY if k == 0 else GOLD)
		MagitechLook.vane(l, [out * 0.085 + Vector3(0, 0, -0.4), out * 0.15 + Vector3(0, 0, -0.32), out * 0.185 + Vector3(0, 0, -0.18)], 0.017, PALE)
	for z: float in [-0.56, -0.68]:
		MagitechLook.ring(l, Vector3(0, 0, z), Vector3.BACK, 0.088 + (z + 0.56) * 0.2, 0.008, PALE, 14)
	MagitechLook.gem(c, Vector3(0, 0, -0.66), Vector3.FORWARD, 0.52, 0.03, CRYSTAL)
	for k in 3:
		MagitechLook.gem(c, _round(k, 3, PI * 0.5) * 0.075 + Vector3(0, 0, -0.5), Vector3.FORWARD, 0.2, 0.013, VIOLET, 5)


## A star at its end, four claws about a spike.
static func _nail(l: LowPoly, c: LowPoly) -> void:
	for k in 4:
		var out := _round(k, 4, PI * 0.25)
		MagitechLook.vane(l, [out * 0.02 + Vector3(0, 0, -0.46), out * 0.11 + Vector3(0, 0, -0.52), out * 0.13 + Vector3(0, 0, -0.62), out * 0.06 + Vector3(0, 0, -0.74)], 0.022, GOLD if k % 2 == 0 else IVORY)
		MagitechLook.gem(c, out * 0.125 + Vector3(0, 0, -0.56), out, 0.1, 0.015, VIOLET, 4)
	MagitechLook.ring(l, Vector3(0, 0, -0.52), Vector3.BACK, 0.1, 0.011, PALE, 16)
	l.prism(Vector3(0, 0, -0.44), Vector3(0, 0, -0.56), 0.03, 0.042, 6, NIGHT)
	MagitechLook.gem(c, Vector3(0, 0, -0.7), Vector3.FORWARD, 0.36, 0.03, SUN, 5)


# --- Scatter Horn

## A beast's head about the flower: two horns swept back, a jaw under it, and fire where its crystals were.
static func _dragon(l: LowPoly, c: LowPoly) -> void:
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.05, 0.06, -0.14), Vector3(s * 0.105, 0.13, -0.08), Vector3(s * 0.12, 0.18, 0.03), Vector3(s * 0.085, 0.2, 0.14)], 0.027, IVORY)
		MagitechLook.vane(l, [Vector3(s * 0.085, 0.03, -0.12), Vector3(s * 0.15, 0.05, -0.05), Vector3(s * 0.17, 0.045, 0.04)], 0.018, GOLD)
		for k in 3: # teeth
			l.prism(Vector3(s * (0.03 + k * 0.026), -0.085, -0.31 + k * 0.034), Vector3(s * (0.03 + k * 0.026), -0.045, -0.32 + k * 0.034), 0.01, 0.0, 4, IVORY)
		MagitechLook.gem(c, Vector3(s * 0.078, 0.072, -0.16), Vector3(s * 0.4, 0.2, -1), 0.05, 0.015, SUN, 4) # an eye
	MagitechLook.vane(l, [Vector3(0, -0.06, -0.04), Vector3(0, -0.115, -0.16), Vector3(0, -0.105, -0.34)], 0.042, GOLD)
	MagitechLook.vane(l, [Vector3(0, 0.07, -0.08), Vector3(0, 0.115, -0.19), Vector3(0, 0.085, -0.33)], 0.036, GOLD)
	for k in 5:
		MagitechLook.gem(c, Vector3(0, -0.01, -0.25) + _round(k, 5) * 0.035, Vector3(cos(TAU * k / 5.0) * 0.35, sin(TAU * k / 5.0) * 0.35, -1), 0.14, 0.02, FLAME if k % 2 == 0 else SUN, 4)


## The flower drawn out into a trumpet.
static func _long_horn(l: LowPoly, c: LowPoly) -> void:
	for k in 6:
		var out := _round(k, 6, PI / 6.0)
		MagitechLook.vane(l, [out * 0.05 + Vector3(0, 0, -0.2), out * 0.045 + Vector3(0, 0, -0.36), out * 0.06 + Vector3(0, 0, -0.5), out * 0.135 + Vector3(0, 0, -0.62)], 0.021, IVORY if k % 2 == 0 else GOLD)
		MagitechLook.gem(c, out * 0.115 + Vector3(0, 0, -0.6), out * 0.5 + Vector3.FORWARD, 0.06, 0.011, CRYSTAL, 4)
	for z: float in [-0.3, -0.4, -0.5]:
		MagitechLook.ring(l, Vector3(0, 0, z), Vector3.BACK, 0.052 + maxf(0.0, -0.4 - z) * 0.12, 0.007, PALE, 14)
	MagitechLook.gem(c, Vector3(0, 0, -0.42), Vector3.FORWARD, 0.36, 0.024, VIOLET)


# --- Disc Thrower

## A second crescent over the first, crossed on it, with a disc of its own.
static func _two_discs(l: LowPoly, c: LowPoly) -> void:
	var hub := Vector3(0, 0.105, -0.14)
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.014, 0.075, 0.0), Vector3(s * 0.09, 0.1, -0.03), Vector3(s * 0.125, 0.106, -0.13), Vector3(s * 0.1, 0.106, -0.245)], 0.018, IVORY)
		l.prism(Vector3(s * 0.114, 0.104, -0.09), Vector3(s * 0.124, 0.104, -0.16), 0.02, 0.018, 5, GOLD)
	l.prism(Vector3(0, 0.03, -0.01), Vector3(0, 0.085, -0.02), 0.02, 0.016, 5, GOLD)
	MagitechLook.ring(l, hub, Vector3.UP, 0.026, 0.007, PALE, 10)
	MagitechLook.ring(c, hub, Vector3.UP, 0.072, 0.008, SUN, 16)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		MagitechLook.gem(c, hub + Vector3(cos(a), 0, sin(a)) * 0.08, Vector3(cos(a - 0.7), 0, sin(a - 0.7)), 0.055, 0.01, SUN if k % 2 == 0 else CRYSTAL, 4)


## A half moon standing over the disc.
static func _moon(l: LowPoly, c: LowPoly) -> void:
	MagitechLook.ring(l, Vector3(0, 0.03, -0.16), Vector3.BACK, 0.142, 0.01, GOLD, 26, 0.46, 1.04)
	for k in 5: # rays at its back
		var out := _round(k, 8, 0.0)
		MagitechLook.vane(l, [Vector3(0, 0.03, -0.16) + out * 0.148, Vector3(0, 0.03, -0.14) + out * 0.195], 0.01, PALE)
	var last := Vector3.INF
	for k in 13: # the moon itself, thick in the middle
		var a := PI * (-0.04 + 1.08 * k / 12.0)
		var at := Vector3(0, 0.03, -0.16) + Vector3(cos(a), sin(a), 0) * 0.122
		if last != Vector3.INF:
			var thick := 0.024 * sin(PI * clampf((k - 0.5) / 12.0, 0.03, 0.97))
			c.prism(last, at, thick, thick, 5, Color(0.9, 0.95, 1.0) if k % 2 == 0 else CRYSTAL)
		last = at
	MagitechLook.gem(c, Vector3(0, 0.03, -0.16) + Vector3.UP * 0.075, Vector3.DOWN, 0.05, 0.01, VIOLET, 4)


# --- Burning Lens

## A three-sided glass before it, and a small lens on each side for the light it parts.
static func _prism(l: LowPoly, c: LowPoly) -> void:
	c.prism(Vector3(0, -0.075, -0.33), Vector3(0, 0.075, -0.33), 0.055, 0.055, 3, Color(0.9, 0.96, 1.0))
	for y: float in [-0.085, 0.085]:
		l.prism(Vector3(0, y - 0.012, -0.33), Vector3(0, y + 0.012, -0.33), 0.07, 0.062, 6, GOLD)
	for k in 3:
		var s: float = [-1.0, 0.0, 1.0][k]
		var at := Vector3(s * 0.12, 0.035 * absf(s) - 0.0, -0.4 - 0.03 * (1.0 - absf(s)))
		MagitechLook.ring(l, at, Vector3(s * 0.35, 0, 1), 0.045, 0.007, [PALE, IVORY, PALE][k], 14)
		c.prism(at + Vector3(0, 0, 0.003), at - Vector3(0, 0, 0.003), 0.038, 0.038, 10, [Color(1.0, 0.45, 0.4), Color(0.5, 1.0, 0.6), Color(0.5, 0.6, 1.0)][k])
		MagitechLook.vane(l, [Vector3(s * 0.05, -0.05, -0.2), Vector3(s * 0.12, -0.06, -0.3), at - Vector3(0, 0.045, 0)], 0.012, GOLD)


## The sun drawn round one great glass.
static func _sun(l: LowPoly, c: LowPoly) -> void:
	var at := Vector3(0, 0.01, -0.31)
	MagitechLook.ring(l, at, Vector3.BACK, 0.105, 0.012, GOLD, 22)
	for k in 12:
		var out := _round(k, 12)
		MagitechLook.vane(l, [at + out * 0.108, at + out * (0.175 if k % 2 == 0 else 0.145) + Vector3(0, 0, -0.015)], 0.018, GOLD if k % 2 == 0 else PALE)
	MagitechLook.vane(l, [Vector3(0, -0.07, -0.18), Vector3(0, -0.12, -0.24), at - Vector3(0, 0.1, 0)], 0.016, IVORY)
	c.prism(at + Vector3(0, 0, 0.012), at, 0.02, 0.092, 14, SUN)
	c.prism(at, at - Vector3(0, 0, 0.016), 0.092, 0.02, 14, Color(1.0, 0.72, 0.36))


# --- Star Mortar

## Four small bells about the great one, a star asleep in each.
static func _cluster(l: LowPoly, c: LowPoly) -> void:
	for k in 4:
		var out := _round(k, 4, PI * 0.25)
		var at := out * 0.15
		MagitechLook.ring(l, at + Vector3(0, 0, -0.06), Vector3.BACK, 0.034, 0.008, GOLD, 10)
		for j in 5:
			var o := _round(j, 5)
			MagitechLook.vane(l, [at + o * 0.03 + Vector3(0, 0, -0.03), at + o * 0.036 + Vector3(0, 0, -0.13), at + o * 0.054 + Vector3(0, 0, -0.2)], 0.014, IVORY if j % 2 == 0 else GOLD)
		MagitechLook.vane(l, [out * 0.075 + Vector3(0, 0, -0.05), out * 0.11 + Vector3(0, 0, -0.03), at + Vector3(0, 0, -0.03)], 0.014, PALE)
		MagitechLook.gem(c, at + Vector3(0, 0, -0.17), Vector3.FORWARD, 0.07, 0.022, SUN, 5)


## A star with a tail: a point thrust out before the bell, and long fins swept back from it.
static func _comet(l: LowPoly, c: LowPoly) -> void:
	for k in 5:
		var out := _round(k, 5, PI * 0.5)
		MagitechLook.vane(l, [out * 0.095 + Vector3(0, 0, -0.17), out * 0.15 + Vector3(0, 0, -0.06), out * 0.165 + Vector3(0, 0, 0.04), out * 0.15 + Vector3(0, 0, 0.13)], 0.026, IVORY if k % 2 == 0 else GOLD)
		MagitechLook.vane(l, [out * 0.09 + Vector3(0, 0, -0.2), out * 0.07 + Vector3(0, 0, -0.32), out * 0.02 + Vector3(0, 0, -0.42)], 0.017, PALE)
		MagitechLook.gem(c, out * 0.14 + Vector3(0, 0, -0.02), Vector3(0, 0, 1), 0.14, 0.013, FLAME, 4)
	MagitechLook.gem(c, Vector3(0, 0, -0.32), Vector3.FORWARD, 0.3, 0.045, SUN, 5)


# --- Mist Pipe

## A cluster of little bowls, like a honeycomb.
static func _swarm(l: LowPoly, c: LowPoly) -> void:
	for k in 5:
		var a := PI * (0.08 + 0.84 * k / 4.0)
		var at := Vector3(cos(a) * 0.12, 0.03 + sin(a) * 0.1, -0.21 - 0.03 * sin(a))
		MagitechLook.ring(l, at, Vector3(0, 0.8, -0.5), 0.03, 0.007, GOLD if k % 2 == 0 else IVORY, 6)
		MagitechLook.vane(l, [Vector3(0, -0.05, -0.15), at * Vector3(0.6, 0.0, 1.0) + Vector3(0, -0.03, 0.02), at - Vector3(0, 0.02, 0)], 0.013, PALE)
		c.ovoid(at + Vector3(0, 0.018, -0.01), Vector3.ONE * 0.026, CRYSTAL if k % 2 == 0 else VIOLET, VIOLET, 4, 7)
	for s: float in [-1.0, 1.0]:
		MagitechLook.gem(c, Vector3(s * 0.045, 0.03, -0.08), Vector3(s * 0.7, 0.6, 1), 0.12, 0.012, VIOLET, 4)


## One bowl as large as a head.
static func _great_pipe(l: LowPoly, c: LowPoly) -> void:
	var at := Vector3(0, 0.1, -0.33)
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(cos(a), 0, sin(a))
		MagitechLook.vane(l, [Vector3(0, -0.04, -0.29) + out * 0.02, at + Vector3(0, -0.095, 0) + out * 0.085, at + out * 0.125, at + Vector3(0, 0.05, 0) + out * 0.115], 0.021, GOLD if k % 2 == 0 else IVORY)
	MagitechLook.ring(l, at + Vector3(0, 0.0, 0), Vector3.UP, 0.128, 0.008, PALE, 20)
	MagitechLook.vane(l, [Vector3(0, -0.05, -0.16), Vector3(0, -0.085, -0.24), Vector3(0, -0.045, -0.31)], 0.034, GOLD)
	c.ovoid(at + Vector3(0, 0.015, 0), Vector3.ONE * 0.1, CRYSTAL, VIOLET, 8, 14)


# --- Storm Harp

## Its arms carried up and round until they nearly meet, and strings twice as long.
static func _grand_harp(l: LowPoly, c: LowPoly) -> void:
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.085, 0.0, -0.12), Vector3(s * 0.15, 0.05, -0.18), Vector3(s * 0.16, 0.125, -0.22), Vector3(s * 0.11, 0.185, -0.24), Vector3(s * 0.045, 0.2, -0.22)], 0.025, IVORY)
		MagitechLook.vane(l, [Vector3(s * 0.157, 0.1, -0.21), Vector3(s * 0.195, 0.145, -0.17), Vector3(s * 0.205, 0.2, -0.11)], 0.016, GOLD)
		MagitechLook.gem(c, Vector3(s * 0.04, 0.208, -0.22), Vector3(-s, 0.5, 0), 0.07, 0.016, SUN, 5)
	l.prism(Vector3(-0.11, 0.18, -0.238), Vector3(0.11, 0.18, -0.238), 0.01, 0.01, 5, GOLD)
	for i in 7:
		var x := -0.087 + i * 0.029
		c.prism(Vector3(x * 0.45, 0.01, -0.07), Vector3(x, 0.18, -0.238), 0.0034, 0.0034, 4, [VIOLET, CRYSTAL, Color.WHITE][i % 3])


## A bow of war: two swept blades, and three strings as thick as a finger.
static func _war_harp(l: LowPoly, c: LowPoly) -> void:
	for s: float in [-1.0, 1.0]:
		MagitechLook.vane(l, [Vector3(s * 0.07, -0.01, -0.08), Vector3(s * 0.17, 0.02, -0.17), Vector3(s * 0.25, 0.05, -0.2), Vector3(s * 0.33, 0.12, -0.14)], 0.03, GOLD)
		MagitechLook.vane(l, [Vector3(s * 0.16, 0.0, -0.15), Vector3(s * 0.21, -0.06, -0.13), Vector3(s * 0.23, -0.12, -0.06)], 0.019, IVORY)
		l.prism(Vector3(s * 0.2, 0.034, -0.19), Vector3(s * 0.26, 0.06, -0.195), 0.034, 0.022, 4, IVORY)
		MagitechLook.gem(c, Vector3(s * 0.315, 0.11, -0.15), Vector3(s, 1.0, 0.6), 0.1, 0.018, VIOLET, 4)
	for i in 3:
		var y := 0.02 + i * 0.03
		c.prism(Vector3(-0.235 + i * 0.03, y, -0.2), Vector3(0.235 - i * 0.03, y, -0.2), 0.0065, 0.0065, 5, [CRYSTAL, Color.WHITE, VIOLET][i])


# --- What the Star Mortar's big shot brings down

static func star_mesh() -> Mesh:
	if _star == null:
		var c := MagitechLook.fine()
		c.ovoid(Vector3.ZERO, Vector3.ONE * 0.42, Color(1.0, 0.94, 0.76), Color(1.0, 0.66, 0.3), 5, 9)
		for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			MagitechLook.gem(c, d * 0.45, d, 0.95, 0.2, Color(1.0, 0.84, 0.46), 4)
		for k in 8:
			var d := Vector3(1 if k & 1 else -1, 1 if k & 2 else -1, 1 if k & 4 else -1).normalized()
			MagitechLook.gem(c, d * 0.4, d, 0.5, 0.12, Color(1.0, 0.6, 0.26), 4)
		var m := c.commit()
		m.surface_set_material(0, MagitechLook.crystal_material())
		_star = m
	return _star
