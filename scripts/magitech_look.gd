class_name MagitechLook
## What the Magitechian looks like (DEC-037): not a tinkerer with tools but a Ringbearer, whose machines are
## half drawn in light. Ivory, gold and night blue; nothing is bolted, a crystal hangs at the heart of each
## thing and the gold is only there to hold it. Its nine weapons, the setting every upgrade adds to the one
## in hand and to the rings behind its shoulders (MagitechAura), its Seekers, blades and Sentry Coils.

const GOLD := Color(0.86, 0.66, 0.3)
const PALE := Color(0.98, 0.86, 0.56)
const DEEP_GOLD := Color(0.58, 0.4, 0.17)
const IVORY := Color(0.93, 0.9, 0.84)
const NIGHT := Color(0.1, 0.16, 0.36)
const DUSK := Color(0.17, 0.26, 0.54)
const CRYSTAL := Color(0.32, 0.86, 1.0)
const VIOLET := Color(0.66, 0.5, 1.0)

## The body's colour chart (ringbearer.gdshader): which patch of the model's own is what.
const CHART := {Vector2i(1, 0): Color(0.86, 0.9, 0.98), Vector2i(1, 1): Color(0.66, 0.73, 0.9), # the hair: silver, blue in its shade
	Vector2i(0, 2): Color(0.92, 0.89, 0.83), Vector2i(0, 3): Color(0.8, 0.78, 0.76), Vector2i(1, 2): Color(0.17, 0.26, 0.54), Vector2i(1, 3): Color(0.11, 0.17, 0.38), # coat, and its collar and cuffs
	Vector2i(5, 0): Color(0.17, 0.26, 0.54), Vector2i(5, 1): Color(0.12, 0.19, 0.42), Vector2i(5, 4): Color(0.12, 0.19, 0.42), Vector2i(5, 5): Color(0.1, 0.16, 0.36), # facings and gloves
	Vector2i(6, 0): Color(0.86, 0.66, 0.3), Vector2i(6, 1): Color(0.62, 0.44, 0.19), Vector2i(3, 0): Color(0.98, 0.86, 0.56), Vector2i(3, 1): Color(0.86, 0.66, 0.3), # the belt
	Vector2i(7, 3): Color(0.1, 0.13, 0.27), Vector2i(3, 4): Color(0.9, 0.87, 0.8), Vector2i(3, 5): Color(0.86, 0.66, 0.3), # legs and boots
	Vector2i(2, 0): Color(0.13, 0.36, 0.62)} # its eyes

## Where a weapon's upgrades sit: along it from `a` to `b` (metres down -Z), this far from its middle.
const BARRELS := {"spark_pistol": [0.0, 0.2, 0.05], "thunder_gauntlet": [-0.16, 0.06, 0.09], "coil_lance": [0.02, 0.5, 0.055],
	"scatter_horn": [-0.02, 0.2, 0.06], "disc_thrower": [-0.06, 0.14, 0.06], "burning_lens": [-0.04, 0.2, 0.05], "star_mortar": [-0.02, 0.16, 0.085], "mist_pipe": [0.0, 0.2, 0.05], "storm_harp": [-0.02, 0.16, 0.05]}

static var _weapons := {}
static var _glows := {}
static var _drone: Mesh
static var _saw: Mesh
static var _coil: Mesh
static var _mine: Mesh
static var _crystal: ShaderMaterial
static var _bodies := {}


static func fine() -> LowPoly:
	var l := LowPoly.new()
	l.fine = true
	return l


static func crystal_material() -> ShaderMaterial:
	if _crystal == null:
		_crystal = ShaderMaterial.new()
		_crystal.shader = load("res://assets/shaders/crystal.gdshader")
	return _crystal


## The clothes on the model itself: its patches in the colours of a chart (this class's, or the Navy's, NavyLook).
static func colour_body(part: MeshInstance3D, colours := CHART) -> void:
	var look := part.mesh.surface_get_material(0) as BaseMaterial3D
	if look == null:
		return
	var key := [look, colours.hash()]
	if not _bodies.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/ringbearer.gdshader")
		m.set_shader_parameter("tex", look.albedo_texture)
		var chart := PackedVector3Array()
		chart.resize(64)
		for cell: Vector2i in colours:
			var c: Color = colours[cell]
			chart[cell.y * 8 + cell.x] = Vector3(c.r, c.g, c.b)
		m.set_shader_parameter("chart", chart)
		_bodies[key] = m
	part.material_override = _bodies[key]


# --- Shapes

## A cut crystal along a line: a long point one way, a short one the other.
static func gem(l: LowPoly, at: Vector3, axis: Vector3, length: float, r: float, col: Color, sides := 6) -> void:
	var a := axis.normalized()
	var waist := at - a * length * 0.12
	l.prism(waist, at + a * length * 0.62, r, 0.0, sides, col)
	l.prism(at - a * length * 0.38, waist, 0.0, r, sides, col.darkened(0.12))


## A ring round an axis, thin and flat-sided. `from` and `to`: only part of the way round, in turns.
static func ring(l: LowPoly, centre: Vector3, normal: Vector3, r: float, thick: float, col: Color, sides := 18, from := 0.0, to := 1.0) -> void:
	var n := normal.normalized()
	var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := n.cross(x)
	var last := Vector3.INF
	var steps := maxi(2, roundi(sides * (to - from)))
	for i in steps + 1:
		var a := TAU * lerpf(from, to, float(i) / steps)
		var at := centre + (x * cos(a) + y * sin(a)) * r
		if last != Vector3.INF:
			l.prism(last, at, thick, thick, 4, col.lightened(0.06 * (i % 2)))
		last = at


## A swept blade of gold: from a root, along a curve, to a point.
static func vane(l: LowPoly, points: Array, r: float, col: Color) -> void:
	for i in points.size() - 1:
		var a := r * (1.0 - float(i) / (points.size() - 1))
		var b := r * (1.0 - float(i + 1) / (points.size() - 1))
		l.prism(points[i], points[i + 1], a, b, 4, col)


# --- The weapons: gold and enamel, and a gap in the middle of each where the crystal hangs

static func weapon(id: String) -> Mesh:
	if not _weapons.has(id):
		var l := fine()
		match id:
			"spark_pistol": _pistol(l)
			"thunder_gauntlet": _gauntlet(l)
			"coil_lance": _lance(l)
			"scatter_horn": _horn(l)
			"disc_thrower": _discs(l)
			"burning_lens": _lens(l)
			"star_mortar": _mortar(l)
			"mist_pipe": _pipe(l)
			"storm_harp": _harp(l)
		_weapons[id] = l.commit()
	return _weapons[id]


## An ivory grip with a gold spine, curving down and back into a swallow's tail.
static func _grip(l: LowPoly) -> void:
	vane(l, [Vector3(0, 0.0, 0.07), Vector3(0, -0.02, 0.12), Vector3(0, 0.02, 0.19), Vector3(0, 0.05, 0.24)], 0.022, GOLD)
	l.prism(Vector3(0, -0.02, 0.05), Vector3(0, -0.12, 0.085), 0.027, 0.031, 6, IVORY)
	l.prism(Vector3(0, -0.12, 0.085), Vector3(0, -0.18, 0.125), 0.031, 0.022, 6, IVORY.darkened(0.06))
	l.prism(Vector3(0, -0.18, 0.125), Vector3(0, -0.205, 0.155), 0.026, 0.004, 5, GOLD)
	vane(l, [Vector3(0, -0.01, -0.01), Vector3(0, -0.07, -0.02), Vector3(0, -0.09, 0.03), Vector3(0, -0.07, 0.07)], 0.009, PALE)
	l.box(Vector3(0, -0.012, 0.035), Vector3(0.042, 0.04, 0.08), NIGHT)
	l.box(Vector3(0, 0.012, 0.035), Vector3(0.046, 0.012, 0.086), GOLD)


static func _pistol(l: LowPoly) -> void:
	_grip(l)
	# Two gold arms, one each side, with nothing between them but the crystal.
	for s: float in [1.0, -1.0]:
		vane(l, [Vector3(0.01 * s, 0.006, 0.0), Vector3(0.052 * s, 0.01, -0.05), Vector3(0.056 * s, 0.008, -0.13), Vector3(0.03 * s, 0.004, -0.21), Vector3(0.012 * s, 0, -0.27)], 0.017, GOLD)
		l.box(Vector3(0.056 * s, 0.01, -0.09), Vector3(0.012, 0.028, 0.07), IVORY)
	ring(l, Vector3(0, 0, -0.205), Vector3.BACK, 0.036, 0.005, PALE, 12)


static func _gauntlet(l: LowPoly) -> void:
	# A hand of gold plates that do not touch, seen from behind.
	l.prism(Vector3(0, -0.012, 0.27), Vector3(0, -0.006, 0.12), 0.082, 0.062, 8, NIGHT)
	for i in 3:
		var z := 0.22 - i * 0.05
		ring(l, Vector3(0, -0.01, z), Vector3.BACK, 0.086 - i * 0.006, 0.008, GOLD if i != 1 else IVORY, 12)
	l.box(Vector3(0, 0.04, 0.03), Vector3(0.1, 0.014, 0.1), IVORY)
	l.box(Vector3(0, 0.05, 0.03), Vector3(0.05, 0.012, 0.11), GOLD)
	l.box(Vector3(0, -0.012, 0.03), Vector3(0.088, 0.06, 0.085), NIGHT)
	for i in 4:
		var x := -0.042 + i * 0.028
		l.box(Vector3(x, 0.022, -0.048), Vector3(0.022, 0.04, 0.04), GOLD.lightened(0.05 * (i % 2)))
		l.box(Vector3(x, -0.022, -0.04), Vector3(0.021, 0.034, 0.045), IVORY)
		l.prism(Vector3(x, 0.03, -0.068), Vector3(x, 0.022, -0.1), 0.009, 0.0, 4, PALE)
	l.box(Vector3(-0.064, -0.012, 0.0), Vector3(0.022, 0.034, 0.08), GOLD, Vector3(0, 18, 0))
	for s: float in [-1.0, 1.0]: # wings from the wrist
		vane(l, [Vector3(s * 0.066, 0.02, 0.1), Vector3(s * 0.1, 0.05, 0.14), Vector3(s * 0.112, 0.09, 0.21)], 0.014, GOLD)


static func _lance(l: LowPoly) -> void:
	_grip(l)
	vane(l, [Vector3(0, 0.0, 0.08), Vector3(0, 0.0, 0.2), Vector3(0, -0.04, 0.3)], 0.026, IVORY)
	for k in 3: # three long blades about the line of the bolt, drawing in to a point
		var a := TAU * k / 3.0 + PI * 0.5
		var out := Vector3(cos(a), sin(a), 0)
		vane(l, [out * 0.02, out * 0.052 + Vector3(0, 0, -0.1), out * 0.042 + Vector3(0, 0, -0.3), out * 0.026 + Vector3(0, 0, -0.5), out * 0.01 + Vector3(0, 0, -0.66)], 0.016, GOLD if k != 0 else IVORY)
	for z: float in [-0.12, -0.28, -0.42]:
		ring(l, Vector3(0, 0, z), Vector3.BACK, 0.05 + z * 0.04, 0.006, PALE, 12)


static func _horn(l: LowPoly) -> void:
	_grip(l)
	vane(l, [Vector3(0, 0.0, 0.08), Vector3(0, 0.0, 0.17), Vector3(0, -0.03, 0.24)], 0.026, IVORY)
	for k in 6: # a flower of six petals, open
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), sin(a), 0)
		vane(l, [out * 0.02 + Vector3(0, 0, -0.02), out * 0.042 + Vector3(0, 0, -0.1), out * 0.066 + Vector3(0, 0, -0.18), out * 0.115 + Vector3(0, 0, -0.245)], 0.02, GOLD if k % 2 == 0 else IVORY)
	ring(l, Vector3(0, 0, -0.1), Vector3.BACK, 0.046, 0.007, PALE, 12)
	ring(l, Vector3(0, 0, -0.17), Vector3.BACK, 0.066, 0.006, GOLD, 12)


static func _discs(l: LowPoly) -> void:
	_grip(l)
	for s: float in [-1.0, 1.0]: # a gold crescent, open to the front
		vane(l, [Vector3(s * 0.014, 0.012, 0.0), Vector3(s * 0.075, 0.018, -0.04), Vector3(s * 0.108, 0.022, -0.12), Vector3(s * 0.088, 0.024, -0.215)], 0.017, GOLD)
		l.prism(Vector3(s * 0.1, 0.02, -0.09), Vector3(s * 0.108, 0.02, -0.15), 0.019, 0.017, 5, IVORY)
	ring(l, Vector3(0, 0.024, -0.13), Vector3.UP, 0.024, 0.006, PALE, 10)


static func _lens(l: LowPoly) -> void:
	_grip(l)
	vane(l, [Vector3(0, -0.012, 0.0), Vector3(0, -0.058, -0.08), Vector3(0, -0.07, -0.2)], 0.015, GOLD)
	for i in 3: # three hoops, each wider, each tilted a little more
		var r := 0.03 + i * 0.016
		ring(l, Vector3(0, 0.0, -0.07 - i * 0.075), Vector3(0, 0.18 * (i - 1), 1), r, 0.006, [PALE, IVORY, GOLD][i], 14)
		l.prism(Vector3(0, -r, -0.07 - i * 0.075), Vector3(0, -0.056 - i * 0.006, -0.08 - i * 0.055), 0.006, 0.006, 4, DEEP_GOLD)


static func _mortar(l: LowPoly) -> void:
	_grip(l)
	vane(l, [Vector3(0, 0.0, 0.08), Vector3(0, 0.0, 0.18), Vector3(0, -0.05, 0.27)], 0.03, IVORY)
	# A short, wide bell of eight staves, open at the mouth, the star held in it by three claws.
	for k in 8:
		var a := TAU * k / 8.0
		var out := Vector3(cos(a), sin(a), 0)
		vane(l, [out * 0.03 + Vector3(0, 0, 0.0), out * 0.072 + Vector3(0, 0, -0.05), out * 0.08 + Vector3(0, 0, -0.14), out * 0.1 + Vector3(0, 0, -0.215)], 0.026, GOLD if k % 2 == 0 else IVORY)
	ring(l, Vector3(0, 0, -0.06), Vector3.BACK, 0.077, 0.009, PALE, 14)
	ring(l, Vector3(0, 0, -0.165), Vector3.BACK, 0.09, 0.008, DEEP_GOLD, 14)
	for s: float in [-1.0, 1.0]: # trunnions, like a gun's on its carriage
		l.prism(Vector3(s * 0.07, 0, -0.09), Vector3(s * 0.118, 0, -0.09), 0.018, 0.014, 6, GOLD)


static func _pipe(l: LowPoly) -> void:
	_grip(l)
	# A long pipe that curls down and up again into a bowl, with a gold leaf along its back.
	vane(l, [Vector3(0, 0.006, 0.03), Vector3(0, -0.02, -0.06), Vector3(0, -0.05, -0.13)], 0.03, IVORY)
	vane(l, [Vector3(0, -0.05, -0.12), Vector3(0, -0.055, -0.18), Vector3(0, -0.02, -0.225)], 0.024, GOLD)
	for k in 6: # the bowl: six petals round nothing
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), 0.25 * sin(a), sin(a) * 0.9)
		vane(l, [Vector3(0, -0.035, -0.225) + out * 0.014, Vector3(0, 0.0, -0.23) + out * 0.046, Vector3(0, 0.05, -0.235) + out * 0.05, Vector3(0, 0.085, -0.24) + out * 0.068], 0.015, GOLD if k % 2 == 0 else PALE)
	for s: float in [-1.0, 1.0]:
		vane(l, [Vector3(s * 0.012, 0.012, -0.02), Vector3(s * 0.05, 0.03, -0.08), Vector3(s * 0.034, 0.03, -0.15)], 0.012, GOLD)
	ring(l, Vector3(0, -0.012, -0.045), Vector3(0, 0.3, 1), 0.034, 0.006, PALE, 12)


static func _harp(l: LowPoly) -> void:
	_grip(l)
	# Two arms sweeping up and out, a yoke across them, and between the two only strings of light.
	for s: float in [-1.0, 1.0]:
		vane(l, [Vector3(s * 0.012, 0.0, 0.0), Vector3(s * 0.062, -0.012, -0.05), Vector3(s * 0.088, 0.01, -0.13), Vector3(s * 0.07, 0.05, -0.2), Vector3(s * 0.108, 0.085, -0.245)], 0.019, GOLD)
		l.prism(Vector3(s * 0.086, 0.004, -0.1), Vector3(s * 0.08, 0.028, -0.16), 0.02, 0.016, 5, IVORY)
	l.prism(Vector3(-0.078, 0.046, -0.196), Vector3(0.078, 0.046, -0.196), 0.011, 0.011, 5, IVORY)
	for i in 5:
		l.box(Vector3(-0.048 + i * 0.024, 0.056, -0.196), Vector3(0.007, 0.016, 0.01), PALE)
	ring(l, Vector3(0, -0.004, -0.03), Vector3.BACK, 0.03, 0.006, PALE, 12)


## What is crystal or light on a weapon.
static func weapon_glow(id: String) -> Mesh:
	if not _glows.has(id):
		var l := fine()
		match id:
			"spark_pistol":
				gem(l, Vector3(0, 0.004, -0.105), Vector3.FORWARD, 0.15, 0.031, CRYSTAL)
				gem(l, Vector3(0, 0, -0.262), Vector3.FORWARD, 0.03, 0.007, Color.WHITE, 4)
			"thunder_gauntlet":
				gem(l, Vector3(0, 0.082, 0.03), Vector3(0, 0.5, -1), 0.09, 0.022, CRYSTAL)
				for i in 4:
					gem(l, Vector3(-0.042 + i * 0.028, 0.0, -0.066), Vector3.FORWARD, 0.026, 0.006, VIOLET, 4)
				ring(l, Vector3(0, -0.01, 0.195), Vector3.BACK, 0.09, 0.004, CRYSTAL, 12)
			"coil_lance":
				gem(l, Vector3(0, 0, -0.2), Vector3.FORWARD, 0.34, 0.024, CRYSTAL)
				gem(l, Vector3(0, 0, -0.5), Vector3.FORWARD, 0.16, 0.011, VIOLET)
			"scatter_horn":
				gem(l, Vector3(0, 0, -0.13), Vector3.FORWARD, 0.13, 0.032, VIOLET)
				for k in 6:
					var a := TAU * k / 6.0 + PI / 6.0
					gem(l, Vector3(cos(a) * 0.07, sin(a) * 0.07, -0.225), Vector3(cos(a) * 0.4, sin(a) * 0.4, -1), 0.04, 0.009, CRYSTAL, 4)
			"disc_thrower":
				var hub := Vector3(0, 0.024, -0.13)
				ring(l, hub, Vector3.UP, 0.062, 0.007, CRYSTAL, 16)
				for k in 6:
					var a := TAU * k / 6.0
					gem(l, hub + Vector3(cos(a), 0, sin(a)) * 0.07, Vector3(cos(a + 0.7), 0, sin(a + 0.7)), 0.05, 0.009, VIOLET, 4)
			"burning_lens":
				for i in 3:
					var r := 0.024 + i * 0.015
					l.prism(Vector3(0, 0, -0.068 - i * 0.075), Vector3(0, 0, -0.072 - i * 0.075), r * 0.9, r * 0.9, 10, [Color(1.0, 0.9, 0.62), CRYSTAL, VIOLET][i])
				gem(l, Vector3(0, 0, -0.02), Vector3.FORWARD, 0.06, 0.016, Color(1.0, 0.86, 0.5))
			"star_mortar":
				for k in 5: # the star itself, five points in the mouth of the bell
					var a := TAU * k / 5.0 + PI * 0.5
					gem(l, Vector3(cos(a), sin(a), 0) * 0.03 + Vector3(0, 0, -0.18), Vector3(cos(a), sin(a), -0.25), 0.075, 0.018, Color(1.0, 0.86, 0.5), 4)
				gem(l, Vector3(0, 0, -0.17), Vector3.FORWARD, 0.09, 0.026, Color(1.0, 0.95, 0.8))
			"mist_pipe":
				l.ovoid(Vector3(0, 0.088, -0.242), Vector3.ONE * 0.034, CRYSTAL, VIOLET, 5, 8)
				l.ovoid(Vector3(0.036, 0.136, -0.25), Vector3.ONE * 0.017, VIOLET, CRYSTAL, 4, 7)
				gem(l, Vector3(0, 0.012, -0.075), Vector3(0, -0.3, -1), 0.09, 0.016, CRYSTAL)
			"storm_harp":
				for i in 5:
					var x := -0.048 + i * 0.024
					l.prism(Vector3(x * 0.35, -0.004, -0.036), Vector3(x, 0.05, -0.194), 0.0028, 0.0028, 4, [VIOLET, CRYSTAL, Color.WHITE, CRYSTAL, VIOLET][i])
				gem(l, Vector3(0, -0.004, -0.03), Vector3.FORWARD, 0.05, 0.016, VIOLET)
		_glows[id] = l.commit()
	return _glows[id]


## The upgrades fitted, each a crystal cut its family's way in a gold setting: [the gold, the crystal].
## `place` gives where each sits, which way is out and which way is along.
static func settings(cards: Array, place: Callable, big: float) -> Array:
	var gold := fine()
	var light := fine()
	for i in cards.size():
		if not Magitech.CARDS.has(cards[i]):
			continue
		var c: Dictionary = Magitech.CARDS[cards[i]]
		var spot: Array = place.call(i)
		var at: Vector3 = spot[0]
		var out: Vector3 = (spot[1] as Vector3).normalized()
		var along: Vector3 = (spot[2] as Vector3).normalized()
		var side := out.cross(along).normalized()
		var s := big * (0.85 + 0.15 * int(c["tier"]))
		var col := Magitech.colour(cards[i])
		var heart := at + out * 0.95 * s # it does not touch its setting
		gold.prism(at - out * 0.15 * s, at + out * 0.18 * s, 0.3 * s, 0.38 * s, 6, GOLD)
		for k: float in [-1.0, 1.0]:
			vane(gold, [at + side * k * 0.3 * s, at + side * k * 0.56 * s + out * 0.45 * s, at + side * k * 0.42 * s + out * 0.95 * s], 0.1 * s, PALE)
		match str(c["tag"]):
			"shape": # an arrowhead
				gem(light, heart, along, 1.5 * s, 0.3 * s, col, 4)
			"fire": # a flame, standing
				gem(light, heart + out * 0.15 * s, out, 1.5 * s, 0.32 * s, col, 5)
				gem(light, heart + along * 0.25 * s, out + along * 0.4, 0.8 * s, 0.16 * s, Color(1.0, 0.8, 0.35), 4)
			"frost": # three splinters
				for k in 3:
					gem(light, heart, out + side * (k - 1) * 0.75, (1.4 if k == 1 else 0.95) * s, 0.18 * s, col, 6)
			"storm": # a bolt, broken in the middle
				gem(light, heart - along * 0.3 * s + side * 0.14 * s, along + side * 0.5, 0.8 * s, 0.2 * s, col, 4)
				gem(light, heart + along * 0.3 * s - side * 0.14 * s, along + side * 0.5, 0.8 * s, 0.2 * s, col, 4)
			"rust": # a drop
				light.ovoid(heart, Vector3.ONE * 0.36 * s, col, col.darkened(0.3), 4, 7)
				light.prism(heart + out * 0.25 * s, heart + out * 0.75 * s, 0.24 * s, 0.0, 6, col)
			"mist": # a ring of light with a seed in it
				ring(light, heart, side, 0.46 * s, 0.09 * s, col, 9)
				gem(light, heart, out, 0.5 * s, 0.14 * s, Color.WHITE, 4)
			"legacy": # a medal, in the colour of the class that gave it
				ring(light, heart, out, 0.5 * s, 0.1 * s, col, 8)
				gem(light, heart, along, 0.9 * s, 0.24 * s, col.lightened(0.25), 4)
			"machine": # an eight-pointed star
				for k in 4:
					var a := PI * k / 4.0
					var ray := side * cos(a) + along * sin(a)
					light.prism(heart - ray * 0.55 * s, heart, 0.0, 0.13 * s, 4, col)
					light.prism(heart, heart + ray * 0.55 * s, 0.13 * s, 0.0, 4, col)
			"curse": # a thorn, crooked, and a smaller one growing out of it
				gem(light, heart, out + along * 0.7, 1.3 * s, 0.2 * s, col, 3)
				gem(light, heart + out * 0.1 * s, out - along * 0.9 + side * 0.4, 0.8 * s, 0.13 * s, col.darkened(0.35), 3)
			"body": # a shield-shaped plate
				light.prism(heart - out * 0.1 * s, heart + out * 0.12 * s, 0.48 * s, 0.36 * s, 6, col)
	return [gold.commit(), light.commit()]


static func fitted(frame: String, cards: Array) -> Array:
	var barrel: Array = BARRELS[frame]
	return settings(cards, func(i: int) -> Array:
		var row := i / 3
		var a: float = [PI * 0.5, PI * 0.9, PI * 0.1][i % 3] + (0.3 if row % 2 == 1 else -0.1) * (1.0 if i % 3 != 0 else 0.8)
		var out := Vector3(cos(a), sin(a), 0)
		var z := lerpf(float(barrel[0]), float(barrel[1]), clampf((row + 0.5 + (i % 3) * 0.2) / 5.0, 0.0, 1.0))
		return [Vector3(0, 0, -z) + out * float(barrel[2]), out, Vector3.FORWARD], 0.021)


## Its own hand, as it sees it: gold plates over a crystal, and a forearm of light with two gold shells about
## it. [fist, forearm], in the measure of HeldLook.hand.
static var _hand: Array = []


static func hand() -> Array:
	if _hand.is_empty():
		var f := fine()
		f.box(Vector3(0.016, 0, 0.012), Vector3(0.05, 0.08, 0.06), GOLD)
		f.box(Vector3(0.048, 0.006, 0.008), Vector3(0.012, 0.074, 0.056), IVORY)
		for i in 4:
			var y := 0.036 - i * 0.024
			f.box(Vector3(-0.004, y, -0.036), Vector3(0.068 - i * 0.004, 0.019, 0.022), PALE if i % 2 == 0 else GOLD, Vector3(0, 6, 0))
			f.box(Vector3(-0.036, y, -0.014), Vector3(0.018, 0.018, 0.038), IVORY, Vector3(0, -10, 0))
		f.box(Vector3(-0.018, 0.05, 0.004), Vector3(0.052, 0.022, 0.028), GOLD, Vector3(0, 24, 14))
		var fc := fine()
		fc.box(Vector3(0.012, 0, 0.012), Vector3(0.06, 0.088, 0.05), CRYSTAL)
		gem(fc, Vector3(0.056, 0.006, 0.008), Vector3(0, 1, 0), 0.05, 0.012, VIOLET, 5)
		var a := fine()
		ring(a, Vector3(0, 0, 0.05), Vector3.BACK, 0.048, 0.007, PALE, 12)
		a.prism(Vector3(0, 0, 0.09), Vector3(0, 0, 0.13), 0.054, 0.058, 8, IVORY)
		a.prism(Vector3(0, 0, 0.17), Vector3(0, 0, 0.27), 0.058, 0.066, 8, GOLD)
		ring(a, Vector3(0, 0, 0.32), Vector3.BACK, 0.068, 0.007, PALE, 12)
		a.prism(Vector3(0, 0, 0.37), Vector3(0, 0, 0.62), 0.064, 0.08, 8, NIGHT)
		vane(a, [Vector3(0, 0.056, 0.14), Vector3(0, 0.085, 0.25), Vector3(0, 0.1, 0.38)], 0.02, GOLD)
		var ac := fine()
		ac.prism(Vector3(0, 0, 0.02), Vector3(0, 0, 0.38), 0.034, 0.054, 6, CRYSTAL)
		_hand = [join(f.commit(), fc.commit()), join(a.commit(), ac.commit())]
	return _hand


# --- What fights beside it

## A Seeker: a crystal in a gold cage with two swept wings, looking down -Z.
static func drone_mesh() -> Mesh:
	if _drone == null:
		var l := fine()
		ring(l, Vector3.ZERO, Vector3(0, 1, 0.25), 0.15, 0.012, GOLD, 14)
		ring(l, Vector3.ZERO, Vector3(1, 0, 0.2), 0.13, 0.01, PALE, 14, 0.08, 0.92)
		for s: float in [-1.0, 1.0]:
			vane(l, [Vector3(s * 0.15, 0.0, 0.0), Vector3(s * 0.24, 0.06, 0.05), Vector3(s * 0.3, 0.16, 0.16)], 0.03, IVORY)
			vane(l, [Vector3(s * 0.14, -0.02, 0.03), Vector3(s * 0.2, -0.02, 0.1), Vector3(s * 0.22, 0.02, 0.2)], 0.022, GOLD)
		var c := fine()
		gem(c, Vector3.ZERO, Vector3.FORWARD, 0.26, 0.07, CRYSTAL)
		_drone = join(l.commit(), c.commit())
	return _drone


## A blade of light in a gold hoop: the Saw Halo's, and the Disc Thrower's in flight.
static func saw_mesh() -> Mesh:
	if _saw == null:
		var l := fine()
		ring(l, Vector3.ZERO, Vector3.UP, 0.19, 0.016, GOLD, 16)
		l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.02, 0), 0.05, 0.05, 8, PALE)
		for k in 4:
			var a := TAU * k / 4.0
			l.prism(Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * 0.19, 0.012, 0.012, 4, IVORY)
		var c := fine()
		for k in 8:
			var a := TAU * k / 8.0
			gem(c, Vector3(cos(a), 0, sin(a)) * 0.22, Vector3(cos(a + 1.0), 0, sin(a + 1.0)), 0.16, 0.03, CRYSTAL if k % 2 == 0 else VIOLET, 4)
		_saw = join(l.commit(), c.commit())
	return _saw


## The Sentry Coil: three gold petals rooted in the ground, open round a tall crystal that touches none of them.
static func coil_mesh() -> Mesh:
	if _coil == null:
		var l := fine()
		for k in 3:
			var a := TAU * k / 3.0
			var out := Vector3(cos(a), 0, sin(a))
			vane(l, [out * 0.12 + Vector3(0, 0.02, 0), out * 0.36 + Vector3(0, 0.3, 0), out * 0.34 + Vector3(0, 0.72, 0), out * 0.17 + Vector3(0, 1.12, 0), out * 0.1 + Vector3(0, 1.3, 0)], 0.075, GOLD)
			l.prism(out * 0.355 + Vector3(0, 0.34, 0), out * 0.34 + Vector3(0, 0.7, 0), 0.085, 0.07, 5, IVORY)
			l.prism(out * 0.02, out * 0.42 + Vector3(0, 0.03, 0), 0.06, 0.03, 4, DEEP_GOLD)
		ring(l, Vector3(0, 0.98, 0), Vector3.UP, 0.27, 0.022, PALE, 16)
		var c := fine()
		gem(c, Vector3(0, 0.66, 0), Vector3.UP, 0.86, 0.13, CRYSTAL)
		gem(c, Vector3(0, 1.45, 0), Vector3.UP, 0.26, 0.06, VIOLET)
		ring(c, Vector3(0, 0.36, 0), Vector3.UP, 0.24, 0.012, CRYSTAL, 14)
		_coil = join(l.commit(), c.commit())
	return _coil


## A mine of light: a gold clasp flat on the ground, open like a flower, and a crystal asleep in it.
static func mine_mesh() -> Mesh:
	if _mine == null:
		var l := fine()
		ring(l, Vector3(0, 0.03, 0), Vector3.UP, 0.2, 0.018, GOLD, 14)
		for k in 6:
			var a := TAU * k / 6.0
			var out := Vector3(cos(a), 0, sin(a))
			vane(l, [out * 0.1 + Vector3(0, 0.02, 0), out * 0.24 + Vector3(0, 0.05, 0), out * 0.27 + Vector3(0, 0.13, 0)], 0.03, IVORY if k % 2 == 0 else GOLD)
		var c := fine()
		gem(c, Vector3(0, 0.12, 0), Vector3.UP, 0.22, 0.07, CRYSTAL)
		_mine = join(l.commit(), c.commit())
	return _mine


## A mesh's crystal, as a second surface of it.
static func join(solid: ArrayMesh, light: ArrayMesh) -> ArrayMesh:
	solid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, light.surface_get_arrays(0))
	solid.surface_set_material(solid.get_surface_count() - 1, crystal_material())
	return solid


# --- Putting them on

## Two meshes (the gold and the crystal) as nodes under something; asked again, they are changed in place.
static func put_on(under: Node3D, meshes: Array, layers := 1, called := "Fitted") -> void:
	for i in 2:
		var part := under.get_node_or_null("%s%d" % [called, i]) as MeshInstance3D
		if part == null:
			part = MeshInstance3D.new()
			part.name = "%s%d" % [called, i]
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			under.add_child(part)
		part.layers = layers
		part.mesh = meshes[i] if meshes.size() > i and meshes[i] != null and (meshes[i] as Mesh).get_surface_count() > 0 else null
		if i == 1:
			part.material_override = crystal_material()


## The weapon's own crystal and every upgrade on it, for the hand that holds it.
static func arm(under: Node3D, frame: String, cards: Array, layers := 1, evo := "") -> void:
	var glow := under.get_node_or_null("Shine") as MeshInstance3D
	if glow == null:
		glow = MeshInstance3D.new()
		glow.name = "Shine"
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.material_override = crystal_material()
		under.add_child(glow)
	glow.layers = layers
	var mine := Magitech.FRAMES.has(frame)
	glow.mesh = weapon_glow(frame) if mine else null
	put_on(under, fitted(frame, cards) if mine else [], layers)
	if evo != "" or under.has_node("Grown0"): # what the weapon has become, about it
		put_on(under, MagitechForms.meshes(evo) if mine and evo != "" else [], layers, "Grown")


## The rings behind its shoulders, with every upgrade set on them. Asked again, they take the new ones.
static func wear(skeleton: Skeleton3D, cards: Array) -> void:
	if skeleton == null or skeleton.find_bone("chest") < 0:
		return
	var aura := skeleton.get_node_or_null("MagitechAura") as MagitechAura
	if aura == null:
		aura = MagitechAura.new()
		aura.name = "MagitechAura"
		aura.bone_name = "chest"
		skeleton.add_child(aura)
	aura.set_cards(cards)


## The class's clothes (ClassGear), in each bone's own metres: a circlet with a crystal at the brow and gold
## feathers swept back from it, a high collar, half a cape from one shoulder, coat tails, and the right arm,
## which is not an arm any more: gold shells about a crystal. Pieces named ":crystal" are cut crystal.
static func clothes() -> Dictionary:
	var head := fine()
	ring(head, Vector3(0, 0.62, 0.0), Vector3.UP, 0.525, 0.028, GOLD, 20)
	vane(head, [Vector3(-0.2, 0.62, 0.49), Vector3(0, 0.56, 0.55), Vector3(0.2, 0.62, 0.49)], 0.03, PALE)
	for s: float in [-1.0, 1.0]:
		for k in 3: # three feathers over each ear
			vane(head, [Vector3(s * 0.5, 0.6 + k * 0.05, 0.08 - k * 0.06), Vector3(s * (0.64 + k * 0.02), 0.72 + k * 0.1, -0.14 - k * 0.03), Vector3(s * (0.66 + k * 0.03), 0.86 + k * 0.17, -0.42 - k * 0.06)], 0.055 - k * 0.006, [GOLD, IVORY, PALE][k])
	var brow := fine()
	gem(brow, Vector3(0, 0.72, 0.56), Vector3(0, 1, 0.05), 0.3, 0.065, CRYSTAL)
	for s: float in [-1.0, 1.0]:
		gem(brow, Vector3(s * 0.56, 0.6, 0.06), Vector3(0, 1, -0.3), 0.18, 0.045, VIOLET)
		gem(brow, Vector3(s * 0.54, 0.26, 0.04), Vector3.DOWN, 0.17, 0.03, CRYSTAL, 4) # earrings
	var chest := fine()
	# The collar: five stiff petals, ivory without and gold along the edge.
	for k in 5:
		var a := PI + (k - 2) * 0.62
		var out := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a))
		var foot := out * 0.36 + Vector3(0, 0.17, 0)
		var tip := out * 0.74 + Vector3(0, 0.44 - absf(k - 2) * 0.05, 0) # clear of the hair
		chest.prism(foot, tip, 0.14, 0.05, 4, IVORY if k % 2 == 0 else DUSK)
		vane(chest, [foot + side * 0.13, tip + side * 0.02, tip + Vector3(0, 0.06, 0)], 0.022, GOLD)
	# Gold drawn over the breast, meeting at the crystal.
	for s: float in [-1.0, 1.0]:
		vane(chest, [Vector3(s * 0.3, 0.2, 0.27), Vector3(s * 0.2, 0.06, 0.37), Vector3(s * 0.05, -0.04, 0.4)], 0.03, GOLD)
		vane(chest, [Vector3(s * 0.05, -0.08, 0.4), Vector3(s * 0.17, -0.2, 0.37), Vector3(s * 0.28, -0.3, 0.3)], 0.022, PALE)
	ring(chest, Vector3(0, -0.04, 0.39), Vector3(0, 0.1, 1), 0.105, 0.02, GOLD, 12)
	# Half a cape, night blue with a gold hem, from the left shoulder down the back.
	var top: Array[Vector3] = [Vector3(0.52, 0.16, 0.16), Vector3(0.56, 0.18, -0.1), Vector3(0.34, 0.2, -0.32), Vector3(0.04, 0.18, -0.37)]
	var hem: Array[Vector3] = [Vector3(0.74, -0.42, 0.14), Vector3(0.78, -0.66, -0.24), Vector3(0.5, -0.82, -0.58), Vector3(0.1, -0.64, -0.56)]
	for k in 3:
		var mid := (top[k] + top[k + 1] + hem[k] + hem[k + 1]) * 0.25 - Vector3(0, 0, -0.3) - Vector3(0.3, 0, 0)
		chest._tri(top[k], top[k + 1], hem[k + 1], mid, NIGHT if k % 2 == 0 else DUSK)
		chest._tri(top[k], hem[k + 1], hem[k], mid, NIGHT if k % 2 == 0 else DUSK)
		chest._tri(top[k + 1], top[k], hem[k + 1], mid + Vector3(2, 0, -3), IVORY.darkened(0.1)) # its lining
		chest._tri(hem[k + 1], top[k], hem[k], mid + Vector3(2, 0, -3), IVORY.darkened(0.1))
		chest.prism(hem[k], hem[k + 1], 0.026, 0.026, 4, GOLD)
		chest.prism(top[k], top[k + 1], 0.03, 0.03, 4, PALE)
	# The right shoulder: three gold plates fanned over the arm of light.
	for k in 3:
		vane(chest, [Vector3(-0.3, 0.2 + k * 0.05, 0.02), Vector3(-0.52, 0.27 + k * 0.08, 0.0), Vector3(-0.74 - k * 0.02, 0.2 + k * 0.14, -0.04 - k * 0.05)], 0.12 - k * 0.02, [GOLD, IVORY, PALE][k])
	var heart := fine()
	gem(heart, Vector3(0, -0.04, 0.41), Vector3(0, 1, 0), 0.24, 0.075, CRYSTAL)
	gem(heart, Vector3(-0.6, 0.52, -0.04), Vector3(-0.3, 1, 0), 0.26, 0.055, VIOLET)
	var hips := fine()
	# Coat tails, open in front.
	for k in 5:
		var a := PI + (k - 2) * 0.72
		var out := Vector3(sin(a), 0, cos(a))
		var foot := out * 0.34 + Vector3(0, 0.14, 0)
		var end := out * (0.52 + 0.03 * (k % 2)) + Vector3(0, -0.24 - 0.05 * (k % 2), 0)
		hips.prism(foot, end, 0.17, 0.13, 4, IVORY if k % 2 == 0 else DUSK)
		hips.prism(end, end + Vector3(0, -0.035, 0) + out * 0.01, 0.135, 0.12, 4, GOLD)
	ring(hips, Vector3(0, 0.2, 0.02), Vector3.UP, 0.4, 0.035, GOLD, 16)
	var clasp := fine()
	gem(clasp, Vector3(0, 0.18, 0.41), Vector3.RIGHT, 0.2, 0.045, VIOLET)
	# The arm: along each bone's own length, gold shells that stand clear of a core of crystal.
	var upper := fine()
	upper.prism(Vector3(0, 0.02, 0), Vector3(0, 0.1, 0), 0.195, 0.21, 7, GOLD)
	upper.prism(Vector3(0, 0.17, 0), Vector3(0, 0.21, 0), 0.185, 0.195, 7, IVORY)
	var upper_core := fine()
	upper_core.prism(Vector3(0, 0.0, 0), Vector3(0, 0.26, 0), 0.165, 0.165, 6, CRYSTAL)
	var lower := fine()
	lower.prism(Vector3(0, 0.0, 0), Vector3(0, 0.05, 0), 0.19, 0.2, 7, IVORY)
	lower.prism(Vector3(0, 0.15, 0), Vector3(0, 0.22, 0), 0.2, 0.225, 7, GOLD)
	ring(lower, Vector3(0, 0.27, 0), Vector3.UP, 0.2, 0.02, PALE, 12)
	vane(lower, [Vector3(0, 0.2, -0.17), Vector3(0, 0.08, -0.26), Vector3(0, -0.08, -0.32)], 0.05, GOLD) # a fin from the elbow
	var lower_core := fine()
	lower_core.prism(Vector3(0, -0.02, 0), Vector3(0, 0.27, 0), 0.172, 0.182, 6, CRYSTAL)
	var hand := fine()
	hand.box(Vector3(0, 0.06, 0), Vector3(0.24, 0.12, 0.25), GOLD)
	hand.box(Vector3(0, 0.15, 0), Vector3(0.2, 0.07, 0.22), IVORY)
	return {"head": head.commit(), "head:crystal": brow.commit(), "chest": chest.commit(), "chest:crystal": heart.commit(), "hips": hips.commit(), "hips:crystal": clasp.commit(),
		"upperarm.r": upper.commit(), "upperarm.r:crystal": upper_core.commit(), "lowerarm.r": lower.commit(), "lowerarm.r:crystal": lower_core.commit(), "hand.r": hand.commit()}
