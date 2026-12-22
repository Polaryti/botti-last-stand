class_name MagitechLook
## What the Magitechian's machines look like: its six weapons, the part every upgrade adds to the one in
## hand and to the pack on its back, its drones, saws and Sentry Coils. All of it built here from a few
## shapes, in brass, copper and mist-glass.

const BRASS := Color(0.8, 0.58, 0.24)
const PALE := Color(0.95, 0.78, 0.42)
const COPPER := Color(0.72, 0.4, 0.22)
const IRON := Color(0.24, 0.26, 0.31)
const WALNUT := Color(0.36, 0.2, 0.11)
const HIDE := Color(0.3, 0.18, 0.11)
const GLASS := Color(0.45, 0.98, 0.9)

## Where a weapon's upgrades sit: along its barrel from `a` to `b` (metres down -Z), this far from its middle.
const BARRELS := {"spark_pistol": [-0.02, 0.2, 0.04], "thunder_gauntlet": [-0.14, 0.1, 0.085], "coil_lance": [0.0, 0.52, 0.045],
	"scatter_horn": [-0.02, 0.24, 0.05], "disc_thrower": [-0.06, 0.16, 0.06], "burning_lens": [-0.02, 0.24, 0.05]}

static var _weapons := {}
static var _glows := {}
static var _drone: Mesh
static var _saw: Mesh
static var _coil: Mesh


static func _fine() -> LowPoly:
	var l := LowPoly.new()
	l.fine = true
	return l


static func weapon(id: String) -> Mesh:
	if not _weapons.has(id):
		var l := _fine()
		match id:
			"spark_pistol": _pistol(l)
			"thunder_gauntlet": _gauntlet(l)
			"coil_lance": _lance(l)
			"scatter_horn": _horn(l)
			"disc_thrower": _discs(l)
			"burning_lens": _lens(l)
		_weapons[id] = l.commit()
	return _weapons[id]


static func _grip(l: LowPoly, lean := 0.0) -> void:
	l.box(Vector3(0, -0.035, 0.03), Vector3(0.05, 0.055, 0.1), BRASS.darkened(0.15))
	l.prism(Vector3(0, -0.04, 0.055), Vector3(0, -0.15, 0.115 + lean), 0.031, 0.035, 6, WALNUT)
	l.prism(Vector3(0, -0.15, 0.115 + lean), Vector3(0, -0.195, 0.14 + lean), 0.035, 0.039, 6, WALNUT.lightened(0.07))
	l.box(Vector3(0, -0.205, 0.145 + lean), Vector3(0.05, 0.018, 0.06), BRASS)
	l.prism(Vector3(0, -0.045, -0.02), Vector3(0, -0.095, 0.01), 0.007, 0.007, 4, BRASS)
	l.prism(Vector3(0, -0.095, 0.01), Vector3(0, -0.075, 0.06), 0.007, 0.007, 4, BRASS)


## Copper wound round a line, in `turns` rings.
static func _winding(l: LowPoly, a: float, b: float, r: float, turns: int, col := COPPER, thick := 0.011) -> void:
	for i in turns:
		var z := lerpf(a, b, (i + 0.5) / turns)
		l.prism(Vector3(0, 0, -z + thick * 0.5), Vector3(0, 0, -z - thick * 0.5), r, r, 10, col.lightened(0.1 * (i % 2)))


static func _pistol(l: LowPoly) -> void:
	_grip(l)
	l.prism(Vector3(0, 0, 0.03), Vector3(0, 0, -0.05), 0.036, 0.038, 8, BRASS)
	l.prism(Vector3(0, 0, -0.05), Vector3(0, 0, -0.2), 0.02, 0.018, 8, IRON)
	_winding(l, 0.065, 0.16, 0.031, 5)
	l.prism(Vector3(0, 0, -0.2), Vector3(0, 0, -0.225), 0.026, 0.034, 8, PALE)
	for k in 3: # the prongs the spark jumps from
		var a := TAU * k / 3.0 + PI * 0.5
		l.prism(Vector3(cos(a) * 0.028, sin(a) * 0.028, -0.222), Vector3(cos(a) * 0.012, sin(a) * 0.012, -0.262), 0.007, 0.002, 4, PALE)
	l.prism(Vector3(0, 0.028, 0.0), Vector3(0, 0.064, 0.0), 0.017, 0.017, 8, BRASS.darkened(0.2)) # the cell's cup
	l.prism(Vector3(0, 0.112, 0.0), Vector3(0, 0.122, 0.0), 0.017, 0.01, 8, BRASS)


static func _gauntlet(l: LowPoly) -> void:
	# A fist in plates, seen from behind: cuff, back of the hand, four knuckles, and the coil under them.
	l.prism(Vector3(0, -0.02, 0.24), Vector3(0, -0.005, 0.1), 0.078, 0.066, 8, HIDE)
	l.prism(Vector3(0, -0.012, 0.17), Vector3(0, -0.008, 0.13), 0.083, 0.079, 8, BRASS.darkened(0.1))
	l.prism(Vector3(0, -0.005, 0.11), Vector3(0, 0.0, 0.085), 0.075, 0.075, 8, PALE)
	l.box(Vector3(0, 0.0, 0.03), Vector3(0.115, 0.085, 0.12), BRASS.darkened(0.05))
	l.box(Vector3(0, 0.046, 0.025), Vector3(0.095, 0.014, 0.1), PALE.darkened(0.08))
	for i in 4:
		var x := -0.042 + i * 0.028
		l.box(Vector3(x, 0.022, -0.05), Vector3(0.025, 0.045, 0.05), BRASS.lightened(0.05 * (i % 2)))
		l.box(Vector3(x, -0.025, -0.035), Vector3(0.024, 0.042, 0.05), COPPER)
		l.prism(Vector3(x, 0.024, -0.074), Vector3(x, 0.024, -0.092), 0.011, 0.004, 5, PALE)
	l.box(Vector3(-0.066, -0.015, 0.0), Vector3(0.026, 0.04, 0.085), COPPER, Vector3(0, 18, 0)) # the thumb
	for side: float in [-1.0, 1.0]:
		l.prism(Vector3(side * 0.05, 0.05, 0.075), Vector3(side * 0.05, 0.085, 0.09), 0.012, 0.012, 6, IRON)


static func _lance(l: LowPoly) -> void:
	_grip(l, 0.01)
	l.box(Vector3(0, -0.01, 0.16), Vector3(0.042, 0.06, 0.2), WALNUT)
	l.box(Vector3(0, -0.025, 0.27), Vector3(0.046, 0.1, 0.035), BRASS)
	l.prism(Vector3(0, 0, 0.05), Vector3(0, 0, -0.08), 0.042, 0.042, 8, BRASS)
	for side: float in [-1.0, 1.0]: # two rails, the bolt runs between them
		l.box(Vector3(side * 0.021, 0, -0.33), Vector3(0.012, 0.03, 0.5), IRON)
		l.box(Vector3(side * 0.021, 0, -0.59), Vector3(0.01, 0.022, 0.03), PALE)
	for i in 4:
		var z := -0.13 - i * 0.115
		l.box(Vector3(0, 0.026, z), Vector3(0.062, 0.012, 0.03), COPPER)
		l.box(Vector3(0, -0.026, z), Vector3(0.062, 0.012, 0.03), COPPER)
		for side: float in [-1.0, 1.0]:
			l.box(Vector3(side * 0.034, 0, z), Vector3(0.012, 0.058, 0.03), COPPER.lightened(0.08))
	l.prism(Vector3(0, 0.042, 0.02), Vector3(0, 0.042, -0.07), 0.013, 0.013, 6, IRON) # a sight


static func _horn(l: LowPoly) -> void:
	_grip(l)
	l.box(Vector3(0, -0.012, 0.13), Vector3(0.05, 0.06, 0.14), WALNUT)
	l.box(Vector3(0, -0.02, 0.21), Vector3(0.054, 0.09, 0.03), BRASS)
	l.prism(Vector3(0, 0, 0.05), Vector3(0, 0, -0.06), 0.042, 0.04, 8, BRASS)
	l.prism(Vector3(0, 0, -0.06), Vector3(0, 0, -0.17), 0.034, 0.04, 10, COPPER)
	l.prism(Vector3(0, 0, -0.17), Vector3(0, 0, -0.27), 0.04, 0.088, 10, BRASS.lightened(0.06)) # the bell of the horn
	l.prism(Vector3(0, 0, -0.27), Vector3(0, 0, -0.282), 0.094, 0.094, 10, PALE)
	l.prism(Vector3(0, 0, -0.281), Vector3(0, 0, -0.286), 0.076, 0.076, 10, Color(0.05, 0.05, 0.07))
	_winding(l, 0.075, 0.16, 0.046, 4, COPPER.darkened(0.15), 0.012)


static func _discs(l: LowPoly) -> void:
	_grip(l)
	l.prism(Vector3(0, 0, 0.05), Vector3(0, 0, -0.04), 0.036, 0.036, 8, BRASS)
	l.box(Vector3(0, 0.0, -0.12), Vector3(0.05, 0.022, 0.2), IRON)
	for side: float in [-1.0, 1.0]: # the arms that hold the disc by its edge
		l.box(Vector3(side * 0.075, 0.012, -0.13), Vector3(0.016, 0.028, 0.17), BRASS)
		l.box(Vector3(side * 0.05, 0.012, -0.05), Vector3(0.06, 0.02, 0.018), BRASS.darkened(0.15))
		l.prism(Vector3(side * 0.075, 0.0, -0.21), Vector3(side * 0.075, 0.034, -0.21), 0.013, 0.013, 6, PALE)
	var disc := Vector3(0, 0.03, -0.14)
	l.prism(disc - Vector3.UP * 0.005, disc + Vector3.UP * 0.005, 0.062, 0.062, 12, IRON.lightened(0.35))
	l.prism(disc - Vector3.UP * 0.008, disc + Vector3.UP * 0.01, 0.024, 0.02, 8, PALE)
	for i in 8:
		var a := TAU * i / 8.0
		l.box(disc + Vector3(cos(a) * 0.064, 0, sin(a) * 0.064), Vector3(0.016, 0.007, 0.012), IRON.lightened(0.5), Vector3(0, -rad_to_deg(a) + 28.0, 0))


static func _lens(l: LowPoly) -> void:
	_grip(l)
	l.prism(Vector3(0, 0, 0.05), Vector3(0, 0, -0.05), 0.04, 0.034, 8, BRASS)
	l.prism(Vector3(0, 0, -0.05), Vector3(0, 0, -0.2), 0.024, 0.024, 8, IRON)
	for i in 3: # three lenses in brass hoops, each larger than the last
		var z := -0.1 - i * 0.07
		var r := 0.036 + i * 0.013
		l.prism(Vector3(0, 0, z), Vector3(0, 0, z - 0.014), r, r, 12, PALE if i == 2 else BRASS)
		l.prism(Vector3(0, -r, z - 0.007), Vector3(0, -r - 0.018, z - 0.007), 0.008, 0.005, 5, IRON)
	l.box(Vector3(0, -0.06, -0.15), Vector3(0.014, 0.012, 0.2), BRASS.darkened(0.2)) # the rail they slide on


## What shines on a weapon, drawn apart so that it glows in the dark.
static func weapon_glow(id: String) -> Mesh:
	if not _glows.has(id):
		var l := _fine()
		match id:
			"spark_pistol":
				l.prism(Vector3(0, 0.062, 0.0), Vector3(0, 0.113, 0.0), 0.0135, 0.0135, 6, GLASS)
				l.prism(Vector3(0, 0, -0.226), Vector3(0, 0, -0.236), 0.011, 0.004, 6, Color.WHITE)
			"thunder_gauntlet":
				l.box(Vector3(0, 0.055, 0.025), Vector3(0.05, 0.008, 0.055), GLASS)
				for i in 4:
					l.prism(Vector3(-0.042 + i * 0.028, 0.024, -0.09), Vector3(-0.042 + i * 0.028, 0.024, -0.1), 0.0065, 0.002, 5, Color(0.85, 1.0, 1.0))
			"coil_lance":
				l.box(Vector3(0, 0, -0.33), Vector3(0.008, 0.01, 0.48), GLASS)
				l.prism(Vector3(0, 0.0, 0.052), Vector3(0, 0, 0.06), 0.026, 0.026, 8, GLASS)
			"scatter_horn":
				l.prism(Vector3(0, 0, -0.284), Vector3(0, 0, -0.289), 0.03, 0.03, 8, GLASS)
				for side: float in [-1.0, 1.0]:
					l.prism(Vector3(side * 0.04, 0.012, 0.03), Vector3(side * 0.04, 0.012, -0.03), 0.009, 0.009, 6, GLASS)
			"disc_thrower":
				l.prism(Vector3(0, 0.038, -0.14), Vector3(0, 0.044, -0.14), 0.012, 0.008, 6, GLASS)
				l.box(Vector3(0, 0.013, -0.19), Vector3(0.012, 0.006, 0.05), GLASS)
			"burning_lens":
				for i in 3:
					var r := 0.028 + i * 0.013
					l.prism(Vector3(0, 0, -0.106 - i * 0.07), Vector3(0, 0, -0.109 - i * 0.07), r, r, 10, Color(1.0, 0.78, 0.4).lerp(GLASS, 0.35))
		_glows[id] = l.commit()
	return _glows[id]


## The upgrades fitted, as parts: [the solid ones, the ones that shine]. `place` gives where each sits and
## which way is out.
static func _parts(cards: Array, place: Callable, big: float) -> Array:
	var solid := _fine()
	var bright := _fine()
	for i in cards.size():
		if not Magitech.CARDS.has(cards[i]):
			continue
		var c: Dictionary = Magitech.CARDS[cards[i]]
		var spot: Array = place.call(i)
		var at: Vector3 = spot[0]
		var out: Vector3 = (spot[1] as Vector3).normalized()
		var along: Vector3 = spot[2]
		var side := out.cross(along).normalized()
		var s := big * (0.85 + 0.15 * int(c["tier"]))
		var glow: Color = Magitech.TAG_COLOURS[c["tag"]]
		solid.prism(at - out * 0.2 * s, at + out * 0.3 * s, 0.42 * s, 0.36 * s, 6, BRASS.darkened(0.25)) # the socket
		match str(c["tag"]):
			"shape": # a prong in a brass collar
				solid.prism(at + out * 0.3 * s, at + out * 0.95 * s + along * 0.3 * s, 0.2 * s, 0.13 * s, 5, PALE)
				bright.prism(at + out * 0.95 * s + along * 0.3 * s, at + out * 1.35 * s + along * 0.5 * s, 0.13 * s, 0.0, 5, glow)
			"fire": # a copper burner, alight
				solid.prism(at + out * 0.3 * s, at + out * 0.9 * s, 0.3 * s, 0.36 * s, 7, COPPER)
				bright.prism(at + out * 0.85 * s, at + out * 1.6 * s, 0.24 * s, 0.0, 5, glow)
			"frost": # a crystal
				bright.prism(at + out * 0.25 * s, at + out * 0.8 * s, 0.14 * s, 0.24 * s, 5, glow.darkened(0.15))
				bright.prism(at + out * 0.8 * s, at + out * 1.55 * s, 0.24 * s, 0.0, 5, glow)
			"storm": # a coil with a bead on it
				for k in 3:
					solid.prism(at + out * (0.35 + k * 0.24) * s, at + out * (0.47 + k * 0.24) * s, (0.32 - k * 0.05) * s, (0.32 - k * 0.05) * s, 7, COPPER.lightened(0.1 * (k % 2)))
				bright.prism(at + out * 1.02 * s, at + out * 1.2 * s, 0.12 * s, 0.2 * s, 6, glow)
				bright.prism(at + out * 1.2 * s, at + out * 1.38 * s, 0.2 * s, 0.05 * s, 6, glow)
			"rust": # a corked vial, lying along it
				bright.prism(at + out * 0.55 * s - along * 0.55 * s, at + out * 0.55 * s + along * 0.4 * s, 0.22 * s, 0.22 * s, 6, glow.darkened(0.1))
				solid.prism(at + out * 0.55 * s + along * 0.4 * s, at + out * 0.55 * s + along * 0.72 * s, 0.14 * s, 0.12 * s, 6, WALNUT.lightened(0.15))
			"mist": # a tube of mist held in two clasps
				bright.prism(at + out * 0.5 * s - along * 0.7 * s, at + out * 0.5 * s + along * 0.7 * s, 0.15 * s, 0.15 * s, 6, glow)
				for k: float in [-0.7, 0.7]:
					solid.prism(at + out * 0.5 * s + along * (k - 0.1) * s, at + out * 0.5 * s + along * (k + 0.1) * s, 0.23 * s, 0.23 * s, 6, PALE)
			"machine": # a gear on its axle
				solid.prism(at + out * 0.3 * s, at + out * 0.5 * s, 0.4 * s, 0.4 * s, 9, IRON.lightened(0.2))
				for k in 6:
					var a := TAU * k / 6.0
					var tooth := (side * cos(a) + along * sin(a)) * 0.44 * s
					solid.prism(at + out * 0.33 * s + tooth, at + out * 0.47 * s + tooth, 0.11 * s, 0.11 * s, 4, IRON.lightened(0.3))
				bright.prism(at + out * 0.5 * s, at + out * 0.62 * s, 0.13 * s, 0.09 * s, 6, glow)
			"body": # a riveted plate
				solid.prism(at + out * 0.3 * s, at + out * 0.48 * s, 0.55 * s, 0.48 * s, 6, PALE.darkened(0.1))
				bright.prism(at + out * 0.48 * s, at + out * 0.66 * s, 0.17 * s, 0.1 * s, 6, glow)
	return [solid.commit(), bright.commit()]


static func fitted(frame: String, cards: Array) -> Array:
	var barrel: Array = BARRELS[frame]
	var on_fist := frame == "thunder_gauntlet"
	return _parts(cards, func(i: int) -> Array:
		var row := i / 3
		var a: float = [PI * 0.5, PI * 0.93, PI * 0.07][i % 3] + (0.35 if row % 2 == 1 else -0.1) * (1.0 if i % 3 != 0 else 0.6)
		var out := Vector3(cos(a), sin(a), 0)
		var z := lerpf(float(barrel[0]), float(barrel[1]), clampf((row + 0.5 + (i % 3) * 0.2) / 5.0, 0.0, 1.0))
		return [Vector3(0, 0, -z if not on_fist else -z + 0.02) + out * float(barrel[2]), out, Vector3.FORWARD], 0.021)


## The same upgrades, on the pack its back carries (the chest bone's own coordinates).
static func pack(cards: Array) -> Array:
	return _parts(cards, func(i: int) -> Array:
		var row := i / 4
		var col := i % 4
		var a := deg_to_rad(-60.0 + col * 40.0 + (14.0 if row % 2 == 1 else 0.0))
		var out := Vector3(sin(a), 0.0, -cos(a))
		return [Vector3(0, -0.28 + row * 0.27, -0.6) + out * 0.42, out, Vector3.UP], 0.14)


static func drone_mesh() -> Mesh:
	if _drone == null:
		var l := _fine()
		l.ovoid(Vector3.ZERO, Vector3(0.12, 0.1, 0.12), BRASS, COPPER, 5, 9)
		l.prism(Vector3(0, 0.0, -0.09), Vector3(0, 0.0, -0.14), 0.065, 0.05, 8, IRON)
		l.prism(Vector3(0, 0.09, 0), Vector3(0, 0.16, 0), 0.02, 0.015, 5, IRON)
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			l.box(Vector3(cos(a) * 0.1, 0.165, sin(a) * 0.1), Vector3(0.16, 0.008, 0.045), PALE, Vector3(12, -rad_to_deg(a), 0))
		for side: float in [-1.0, 1.0]:
			l.prism(Vector3(side * 0.1, -0.04, 0), Vector3(side * 0.13, -0.13, -0.05), 0.012, 0.004, 4, IRON)
		_drone = l.commit()
		var eye := _fine()
		eye.prism(Vector3(0, 0, -0.138), Vector3(0, 0, -0.152), 0.034, 0.024, 8, GLASS)
		_join(_drone, eye.commit())
	return _drone


static func saw_mesh() -> Mesh:
	if _saw == null:
		var l := _fine()
		l.prism(Vector3(0, -0.012, 0), Vector3(0, 0.012, 0), 0.25, 0.25, 14, IRON.lightened(0.35))
		l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.02, 0), 0.09, 0.09, 8, BRASS)
		for i in 10:
			var a := TAU * i / 10.0
			l.box(Vector3(cos(a) * 0.255, 0, sin(a) * 0.255), Vector3(0.075, 0.016, 0.05), IRON.lightened(0.55), Vector3(0, -rad_to_deg(a) + 32.0, 0))
		_saw = l.commit()
	return _saw


## The Sentry Coil: three legs, a wound mast, a ring at its head and the light it fires from.
static func coil_mesh() -> Mesh:
	if _coil == null:
		var l := _fine()
		for k in 3:
			var a := TAU * k / 3.0
			l.prism(Vector3(0, 0.5, 0), Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), 0.04, 0.03, 5, IRON)
			l.prism(Vector3(cos(a) * 0.42, 0.0, sin(a) * 0.42), Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), 0.07, 0.05, 6, BRASS)
		l.prism(Vector3(0, 0.4, 0), Vector3(0, 0.56, 0), 0.12, 0.1, 8, BRASS)
		l.prism(Vector3(0, 0.56, 0), Vector3(0, 1.28, 0), 0.05, 0.04, 8, WALNUT)
		for i in 9:
			var y := 0.6 + i * 0.07
			l.prism(Vector3(0, y, 0), Vector3(0, y + 0.04, 0), 0.095 - i * 0.004, 0.095 - i * 0.004, 9, COPPER.lightened(0.1 * (i % 2)))
		for i in 12:
			var a0 := TAU * i / 12.0
			var a1 := TAU * (i + 1) / 12.0
			l.prism(Vector3(cos(a0) * 0.2, 1.34, sin(a0) * 0.2), Vector3(cos(a1) * 0.2, 1.34, sin(a1) * 0.2), 0.035, 0.035, 5, PALE)
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			l.prism(Vector3(0, 1.27, 0), Vector3(cos(a) * 0.19, 1.34, sin(a) * 0.19), 0.018, 0.018, 4, BRASS)
		_coil = l.commit()
		var g := _fine()
		g.ovoid(Vector3(0, 1.46, 0), Vector3(0.1, 0.1, 0.1), GLASS, Color(0.8, 1.0, 1.0), 4, 8)
		_join(_coil, g.commit())
	return _coil


## A mesh's shining pieces, as a second surface of it.
static func _join(solid: ArrayMesh, bright: ArrayMesh) -> void:
	solid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, bright.surface_get_arrays(0))
	solid.surface_set_material(solid.get_surface_count() - 1, MesenllaBuilder.glow_material())


## The parts, as two nodes under a held weapon or a bone; asked again, they are changed in place.
static func put_on(under: Node3D, meshes: Array, layers := 1) -> void:
	for i in 2:
		var part := under.get_node_or_null("Fitted%d" % i) as MeshInstance3D
		if part == null:
			part = MeshInstance3D.new()
			part.name = "Fitted%d" % i
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			under.add_child(part)
		part.layers = layers
		part.mesh = meshes[i] if meshes.size() > i and (meshes[i] as Mesh).get_surface_count() > 0 else null
		if i == 1:
			part.material_override = MesenllaBuilder.glow_material()


## The upgrades on the pack a body wears.
static func wear(skeleton: Skeleton3D, cards: Array) -> void:
	if skeleton == null or skeleton.find_bone("chest") < 0:
		return
	var at := skeleton.get_node_or_null("MagitechPack") as BoneAttachment3D
	if at == null:
		at = BoneAttachment3D.new()
		at.name = "MagitechPack"
		at.bone_name = "chest"
		skeleton.add_child(at)
	put_on(at, pack(cards))


static func take_off(under: Node3D) -> void:
	for i in 2:
		var part := under.get_node_or_null("Fitted%d" % i) as MeshInstance3D
		if part:
			part.mesh = null


## The weapon's own light and every upgrade on it, for the hand that holds it.
static func arm(under: Node3D, frame: String, cards: Array, layers := 1) -> void:
	var glow := under.get_node_or_null("Shine") as MeshInstance3D
	if glow == null:
		glow = MeshInstance3D.new()
		glow.name = "Shine"
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.material_override = MesenllaBuilder.glow_material()
		under.add_child(glow)
	glow.layers = layers
	glow.mesh = weapon_glow(frame) if Magitech.FRAMES.has(frame) else null
	if Magitech.FRAMES.has(frame):
		put_on(under, fitted(frame, cards), layers)
	else:
		take_off(under)


## The class's clothes (ClassGear): a cap with goggles, a coil on one shoulder, an apron of pockets, and on
## its back the pack that every upgrade is bolted to.
static func clothes() -> Dictionary:
	var head := _fine()
	head.prism(Vector3(0, 0.62, -0.02), Vector3(0, 0.95, -0.06), 0.62, 0.5, 10, HIDE)
	head.prism(Vector3(0, 0.95, -0.06), Vector3(0, 1.08, -0.08), 0.5, 0.26, 10, HIDE.lightened(0.05))
	head.prism(Vector3(0, 0.6, -0.02), Vector3(0, 0.68, -0.02), 0.635, 0.635, 12, BRASS.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		head.prism(Vector3(side * 0.56, 0.6, -0.05), Vector3(side * 0.6, 0.18, -0.05), 0.15, 0.1, 6, HIDE.darkened(0.1)) # ear flaps
	# One round lens and one long one, over the brow.
	head.prism(Vector3(-0.23, 0.8, 0.46), Vector3(-0.23, 0.8, 0.66), 0.2, 0.18, 9, BRASS)
	head.prism(Vector3(0.23, 0.8, 0.46), Vector3(0.23, 0.82, 0.86), 0.17, 0.13, 9, BRASS)
	head.prism(Vector3(0.23, 0.82, 0.86), Vector3(0.23, 0.82, 0.92), 0.17, 0.17, 9, PALE)
	head.box(Vector3(0, 0.8, 0.58), Vector3(0.12, 0.06, 0.06), IRON)
	# An aerial at the back, with a loop to its tip.
	head.prism(Vector3(-0.42, 0.9, -0.3), Vector3(-0.5, 1.5, -0.42), 0.028, 0.014, 5, IRON)
	head.prism(Vector3(-0.5, 1.5, -0.42), Vector3(-0.5, 1.56, -0.43), 0.05, 0.05, 6, BRASS)
	var lenses := _fine()
	lenses.prism(Vector3(-0.23, 0.8, 0.66), Vector3(-0.23, 0.8, 0.675), 0.14, 0.14, 9, GLASS)
	lenses.prism(Vector3(0.23, 0.82, 0.92), Vector3(0.23, 0.82, 0.935), 0.12, 0.12, 9, Color(1.0, 0.72, 0.36))
	lenses.prism(Vector3(-0.5, 1.56, -0.43), Vector3(-0.5, 1.64, -0.44), 0.05, 0.0, 6, GLASS)
	var chest := _fine()
	# The pack: a barrel of brass staves about a tube of mist, on two straps.
	chest.prism(Vector3(0, -0.46, -0.6), Vector3(0, -0.36, -0.6), 0.3, 0.42, 10, IRON)
	chest.prism(Vector3(0, -0.36, -0.6), Vector3(0, -0.2, -0.6), 0.42, 0.42, 10, COPPER)
	chest.prism(Vector3(0, 0.42, -0.6), Vector3(0, 0.56, -0.6), 0.42, 0.42, 10, COPPER)
	chest.prism(Vector3(0, 0.56, -0.6), Vector3(0, 0.7, -0.6), 0.42, 0.2, 10, BRASS)
	for k in 6:
		var a := TAU * k / 6.0 + 0.3
		chest.prism(Vector3(sin(a) * 0.39, -0.22, -0.6 + cos(a) * 0.39), Vector3(sin(a) * 0.39, 0.44, -0.6 + cos(a) * 0.39), 0.045, 0.045, 5, BRASS)
	for side: float in [-1.0, 1.0]:
		chest.box(Vector3(side * 0.27, 0.02, 0.35), Vector3(0.1, 0.86, 0.04), HIDE.lightened(0.06), Vector3(0, 0, side * 7.0))
		chest.box(Vector3(side * 0.27, 0.2, 0.38), Vector3(0.14, 0.1, 0.03), BRASS)
		chest.prism(Vector3(side * 0.2, 0.6, -0.72), Vector3(side * 0.26, 0.98, -0.8), 0.06, 0.07, 6, IRON) # vents
	# The coil on the left shoulder, and a hose from it to the pack.
	chest.prism(Vector3(0.46, 0.2, 0.0), Vector3(0.62, 0.32, 0.0), 0.2, 0.16, 8, BRASS)
	for k in 3:
		chest.prism(Vector3(0.6 + k * 0.03, 0.33 + k * 0.07, 0), Vector3(0.615 + k * 0.03, 0.37 + k * 0.07, 0), 0.13 - k * 0.025, 0.13 - k * 0.025, 8, COPPER.lightened(0.08 * k))
	chest.prism(Vector3(0.52, 0.3, -0.14), Vector3(0.38, 0.42, -0.44), 0.04, 0.04, 5, HIDE.darkened(0.2))
	var core := _fine()
	core.prism(Vector3(0, -0.2, -0.6), Vector3(0, 0.42, -0.6), 0.27, 0.27, 9, GLASS.darkened(0.12))
	core.prism(Vector3(0.7, 0.54, 0), Vector3(0.72, 0.62, 0), 0.06, 0.03, 6, Color(0.72, 0.66, 1.0))
	core.prism(Vector3(0, 0.02, 0.36), Vector3(0, 0.02, 0.4), 0.07, 0.05, 7, GLASS) # a gauge at the breastbone
	var hips := _fine()
	hips.box(Vector3(0, -0.08, 0.36), Vector3(0.56, 0.4, 0.04), HIDE.lightened(0.1)) # the apron
	hips.box(Vector3(0, 0.12, 0.34), Vector3(0.98, 0.1, 0.1), HIDE.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		hips.box(Vector3(side * 0.15, -0.08, 0.395), Vector3(0.2, 0.18, 0.03), HIDE)
	hips.prism(Vector3(-0.15, 0.0, 0.41), Vector3(-0.15, 0.14, 0.41), 0.02, 0.02, 5, IRON.lightened(0.3))
	hips.box(Vector3(-0.15, 0.16, 0.41), Vector3(0.07, 0.05, 0.03), IRON.lightened(0.3))
	hips.prism(Vector3(0.46, 0.1, 0.08), Vector3(0.46, -0.16, 0.08), 0.09, 0.09, 7, COPPER)
	return {"head": head.commit(), "head:glow": lenses.commit(), "chest": chest.commit(), "chest:glow": core.commit(), "hips": hips.commit()}
