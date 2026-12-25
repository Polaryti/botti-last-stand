class_name Smithy
## The oldest weapons of the game, forged again to stand beside the newest (DEC-058): blades with a bright edge and
## a shaded body, hafts bound in hide, iron with gold on it. Each keeps the place of its grip and its length, so it
## sits in the hand and strikes as it always did. What points forward (-Z) is drawn standing up and laid down (LAID).

const STEEL := Color(0.6, 0.64, 0.71)
const BRIGHT := Color(0.87, 0.9, 0.94)
const SHADE := Color(0.41, 0.45, 0.53)
const IRON := Color(0.26, 0.29, 0.35)
const GOLD := Color(0.86, 0.64, 0.28)
const OAK := Color(0.37, 0.23, 0.14)
const ASH := Color(0.6, 0.43, 0.26)
const HIDE := Color(0.31, 0.19, 0.13)
const RED := Color(0.64, 0.15, 0.13)
const BONE := Color(0.9, 0.86, 0.75)
const LAID := Transform3D(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3.ZERO)
const IDS := ["greatsword", "battleaxe", "machete", "spear", "mace", "lance", "scythe", "flail", "bell_hammer", "pitchfork", "bow", "longbow",
	"crossbow", "axes", "javelins", "blowgun", "fists", "bo", "staff", "war_staff", "musket", "bolas"]


static func forge(id: String) -> ArrayMesh:
	var l := MagitechLook.fine()
	var c := MagitechLook.fine() # what is made of light
	match id:
		"greatsword": _greatsword(l)
		"battleaxe": _battleaxe(l)
		"machete": _machete(l)
		"spear": _spear(l)
		"mace": _mace(l)
		"lance": _lance(l)
		"scythe": _scythe(l)
		"flail": _flail(l)
		"bell_hammer": _bell_hammer(l)
		"pitchfork": _pitchfork(l)
		"bow": _bow(l, 0.45, 0.17, OAK.lightened(0.08))
		"longbow": _bow(l, 0.72, 0.16, ASH)
		"crossbow": _crossbow(l)
		"axes": _axe(l)
		"javelins": _javelin(l)
		"blowgun": _blowgun(l)
		"fists": _fist(l)
		"bo": _bo(l)
		"staff": _staff(l, c, false)
		"war_staff": _staff(l, c, true)
		"musket": _musket(l)
		"bolas": _bolas(l)
	return MagitechLook.join(l.commit(), c.commit()) if id in ["staff", "war_staff"] else l.commit()


# --- What they are made of ----------------------------------------------------------------------------------

static func _y(y: float) -> Vector3:
	return Vector3(0, y, 0)


static func _tube(l: LowPoly, from: float, to: float, a: float, b: float, col: Color, sides := 8) -> void:
	l.prism(_y(from), _y(to), a, b, sides, col)


## Hide, wound: every other turn a little darker.
static func _wound(l: LowPoly, from: float, to: float, r: float, turns: int, col := HIDE) -> void:
	var step := (to - from) / turns
	for k in turns:
		_tube(l, from + step * k, from + step * (k + 0.9), r, r * 0.93, col.lightened(0.1) if k % 2 else col)


static func _band(l: LowPoly, at: float, r: float, col := GOLD, tall := 0.022) -> void:
	_tube(l, at, at + tall, r, r, col)


static func _side(l: LowPoly, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, outward: Vector3) -> void:
	var inside := (a + b + c + d) * 0.25 - outward
	l._tri(a, b, c, inside, col)
	l._tri(a, c, d, inside, col)


## A blade with two edges: rows of [height, half its width], up to a point, a ridge down the middle.
static func _blade(l: LowPoly, rows: Array, tip: float, thick: float, fuller := 0.0) -> void:
	var all := rows.duplicate()
	all.append([tip, 0.0])
	for k in all.size() - 1:
		var y0: float = all[k][0]
		var y1: float = all[k + 1][0]
		var t0 := thick * (1.0 if k < all.size() - 2 else 0.8)
		var t1 := thick if k < all.size() - 2 else 0.0
		for face: float in [-1.0, 1.0]:
			for s: float in [-1.0, 1.0]:
				_side(l, Vector3(0, y0, face * t0), Vector3(s * float(all[k][1]), y0, 0), Vector3(s * float(all[k + 1][1]), y1, 0), Vector3(0, y1, face * t1),
					BRIGHT if s * face > 0.0 else STEEL, Vector3(s * 0.3, 0, face))
			if fuller > 0.0 and y1 < tip * 0.8:
				_side(l, Vector3(-fuller, y0, face * (thick + 0.002)), Vector3(fuller, y0, face * (thick + 0.002)), Vector3(fuller, y1, face * (thick + 0.002)), Vector3(-fuller, y1, face * (thick + 0.002)), SHADE, Vector3(0, 0, face))


## A blade with one edge, given by its edge and its back: the ground part bright, the body darker, the back flat.
static func _plate(l: LowPoly, edge: Array, back: Array, thick: float, normal: Vector3, body := STEEL, ground := 0.62) -> void:
	for k in edge.size() - 1:
		var e0: Vector3 = edge[k]
		var e1: Vector3 = edge[k + 1]
		var b0: Vector3 = back[k]
		var b1: Vector3 = back[k + 1]
		for s: float in [-1.0, 1.0]:
			var off := normal * thick * s
			var m0 := b0.lerp(e0, ground) + off
			var m1 := b1.lerp(e1, ground) + off
			_side(l, e0, e1, m1, m0, BRIGHT, normal * s)
			_side(l, m0, m1, b1 + off, b0 + off, body if k % 2 else body.darkened(0.06), normal * s)
		var out := ((b0 + b1) - (e0 + e1)).normalized()
		_side(l, b0 - normal * thick, b1 - normal * thick, b1 + normal * thick, b0 + normal * thick, SHADE, out)
	for end: int in [0, edge.size() - 1]: # its two ends, closed
		var e: Vector3 = edge[end]
		var b: Vector3 = back[end]
		var m := b.lerp(e, ground)
		var out := (e - (edge[1 if end == 0 else end - 1] as Vector3)).normalized()
		_side(l, e, m + normal * thick, b + normal * thick, b, SHADE, out)
		_side(l, e, m - normal * thick, b - normal * thick, b, SHADE, out)


static func _stud(l: LowPoly, at: Vector3, r: float, col := GOLD) -> void:
	l.ovoid(at, Vector3.ONE * r, col, col.darkened(0.25), 4, 6)


# --- Blades -------------------------------------------------------------------------------------------------

static func _greatsword(l: LowPoly) -> void:
	_tube(l, -0.43, -0.06, 0.024, 0.026, HIDE)
	_wound(l, -0.41, -0.09, 0.031, 9)
	_band(l, -0.265, 0.035)
	l.ovoid(_y(-0.46), Vector3(0.046, 0.042, 0.032), GOLD, GOLD.darkened(0.25), 6, 10)
	_stud(l, Vector3(0, -0.46, 0.028), 0.016, RED)
	_stud(l, Vector3(0, -0.46, -0.028), 0.016, RED)
	l.box(_y(-0.035), Vector3(0.11, 0.075, 0.062), GOLD)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.04, -0.035, 0), Vector3(s * 0.19, -0.01, 0), 0.026, 0.018, 6, GOLD.darkened(0.12))
		_stud(l, Vector3(s * 0.2, -0.006, 0), 0.028)
		l.prism(Vector3(s * 0.045, 0.13, 0), Vector3(s * 0.115, 0.2, 0), 0.018, 0.0, 4, STEEL) # the hooks that hold another's blade
		_stud(l, Vector3(0, -0.035, s * 0.032), 0.02, RED)
	_blade(l, [[0.0, 0.05], [0.12, 0.06], [0.45, 0.058], [0.8, 0.054], [1.08, 0.05], [1.24, 0.044]], 1.42, 0.014, 0.013)


static func _machete(l: LowPoly) -> void:
	_tube(l, -0.29, -0.01, 0.024, 0.027, HIDE)
	_wound(l, -0.27, -0.04, 0.031, 7, ASH.darkened(0.3))
	l.ovoid(Vector3(-0.012, -0.3, 0), Vector3(0.04, 0.03, 0.03), IRON, IRON.darkened(0.3), 5, 8)
	l.box(_y(-0.012), Vector3(0.125, 0.032, 0.05), GOLD.darkened(0.12))
	for s: float in [-1.0, 1.0]:
		_stud(l, Vector3(s * 0.066, -0.012, 0), 0.018)
	_plate(l, [Vector3(0.034, 0.0, 0), Vector3(0.04, 0.2, 0), Vector3(0.052, 0.36, 0), Vector3(0.076, 0.49, 0), Vector3(0.066, 0.59, 0), Vector3(-0.012, 0.67, 0)],
		[Vector3(-0.034, 0.0, 0), Vector3(-0.036, 0.2, 0), Vector3(-0.037, 0.36, 0), Vector3(-0.036, 0.49, 0), Vector3(-0.035, 0.57, 0), Vector3(-0.034, 0.62, 0)], 0.009, Vector3.BACK)
	for y: float in [0.06, 0.12]:
		_stud(l, Vector3(-0.012, y, 0.009), 0.009)


static func _scythe(l: LowPoly) -> void:
	l.prism(Vector3(0, -0.35, 0), Vector3(0.012, 0.25, 0), 0.021, 0.021, 8, OAK)
	l.prism(Vector3(0.012, 0.25, 0), Vector3(0.05, 0.95, 0), 0.021, 0.018, 8, OAK.lightened(0.05))
	l.prism(Vector3(0, -0.35, 0), Vector3(0, -0.4, 0), 0.026, 0.012, 8, IRON)
	_wound(l, -0.22, -0.06, 0.027, 5)
	l.prism(Vector3(0.0, 0.0, 0), Vector3(0.11, 0.015, 0), 0.016, 0.02, 6, ASH) # the handle on its side
	l.prism(Vector3(0.11, 0.015, 0), Vector3(0.12, 0.016, 0), 0.024, 0.02, 6, IRON)
	l.box(Vector3(0.045, 0.92, 0), Vector3(0.07, 0.13, 0.055), IRON)
	for y: float in [0.86, 0.96]:
		l.box(Vector3(0.045, y, 0), Vector3(0.078, 0.02, 0.062), GOLD)
	var edge: Array = []
	var back: Array = []
	for k in 9:
		var t := k / 8.0
		var p := Vector3(0.05 - t * 0.73, 0.94 + sin(t * 1.7) * 0.17 - t * t * 0.17, 0)
		var on := Vector3(-0.73, cos(t * 1.7) * 0.289 - 0.34 * t, 0).normalized()
		var up := Vector3(on.y, -on.x, 0) # (the back, above)
		var w := 0.1 * (1.0 - pow(t, 1.6)) + 0.004
		back.append(p + up * w * 0.35)
		edge.append(p - up * w * 0.65)
	_plate(l, edge, back, 0.008, Vector3.BACK)


static func _battleaxe(l: LowPoly) -> void:
	_tube(l, -0.75, 0.68, 0.029, 0.025, OAK)
	_wound(l, -0.62, -0.26, 0.035, 9)
	for y: float in [-0.65, -0.25, 0.36]:
		_band(l, y, 0.038)
	_tube(l, -0.8, -0.74, 0.02, 0.036, IRON)
	l.box(_y(0.55), Vector3(0.07, 0.25, 0.085), IRON)
	for y: float in [0.44, 0.65]:
		l.box(_y(y), Vector3(0.076, 0.022, 0.092), GOLD)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.03, 0.38, 0), Vector3(0.012, 0.2, 0.034), STEEL) # the straps down the haft
		_stud(l, Vector3(s * 0.037, 0.33, 0), 0.012)
		_stud(l, Vector3(s * 0.037, 0.55, 0.0), 0.02, RED)
	var edge: Array = [Vector3(0, 0.9, 0.2), Vector3(0, 0.82, 0.29), Vector3(0, 0.68, 0.345), Vector3(0, 0.52, 0.355), Vector3(0, 0.36, 0.32), Vector3(0, 0.2, 0.21)]
	var back: Array = [Vector3(0, 0.72, 0.08), Vector3(0, 0.67, 0.04), Vector3(0, 0.6, 0.04), Vector3(0, 0.52, 0.04), Vector3(0, 0.45, 0.06), Vector3(0, 0.37, 0.15)]
	_plate(l, edge, back, 0.02, Vector3.RIGHT)
	l.prism(Vector3(0, 0.55, -0.04), Vector3(0, 0.57, -0.13), 0.045, 0.03, 6, STEEL)
	l.prism(Vector3(0, 0.57, -0.13), Vector3(0, 0.55, -0.26), 0.03, 0.0, 6, BRIGHT)
	_tube(l, 0.68, 0.78, 0.03, 0.0, STEEL, 6)


static func _axe(l: LowPoly) -> void:
	_tube(l, -0.2, 0.32, 0.017, 0.016, ASH)
	_wound(l, -0.17, -0.02, 0.021, 5)
	_band(l, 0.14, 0.021)
	l.ovoid(_y(-0.21), Vector3(0.022, 0.016, 0.022), IRON, IRON, 4, 7)
	l.box(Vector3(0.008, 0.24, 0), Vector3(0.05, 0.115, 0.036), IRON)
	_plate(l, [Vector3(0.155, 0.38, 0), Vector3(0.195, 0.31, 0), Vector3(0.205, 0.23, 0), Vector3(0.185, 0.15, 0), Vector3(0.13, 0.09, 0)],
		[Vector3(0.035, 0.29, 0), Vector3(0.03, 0.265, 0), Vector3(0.03, 0.235, 0), Vector3(0.03, 0.21, 0), Vector3(0.045, 0.185, 0)], 0.01, Vector3.BACK)
	l.prism(Vector3(-0.015, 0.24, 0), Vector3(-0.055, 0.245, 0), 0.022, 0.014, 5, STEEL)
	for s: float in [-1.0, 1.0]:
		_stud(l, Vector3(0.008, 0.24, s * 0.018), 0.012)


# --- What crushes ---------------------------------------------------------------------------------------------

static func _mace(l: LowPoly) -> void:
	_tube(l, -0.2, 0.44, 0.021, 0.021, OAK)
	_wound(l, -0.19, -0.02, 0.027, 6)
	_band(l, -0.01, 0.031)
	_band(l, 0.38, 0.03)
	l.ovoid(_y(-0.225), Vector3(0.034, 0.028, 0.034), GOLD, GOLD.darkened(0.25), 5, 8)
	_tube(l, 0.41, 0.71, 0.046, 0.042, IRON)
	for k in 6:
		var way := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0))
		var across := way.cross(Vector3.UP)
		var edge: Array = []
		var back: Array = []
		for one: Vector2 in [Vector2(0.06, 0.425), Vector2(0.125, 0.5), Vector2(0.142, 0.56), Vector2(0.115, 0.64), Vector2(0.055, 0.7)]:
			edge.append(way * one.x + _y(one.y))
			back.append(way * 0.03 + _y(one.y))
		_plate(l, edge, back, 0.012, across, SHADE, 0.7)
	_band(l, 0.7, 0.05)
	_tube(l, 0.72, 0.82, 0.032, 0.0, BRIGHT, 6)


static func _flail(l: LowPoly) -> void:
	_tube(l, -0.2, 0.33, 0.027, 0.023, OAK)
	_wound(l, -0.18, 0.05, 0.033, 7)
	_band(l, 0.06, 0.036)
	_band(l, 0.22, 0.031, IRON, 0.05)
	l.ovoid(_y(-0.215), Vector3(0.038, 0.03, 0.038), IRON, IRON.darkened(0.3), 5, 8)
	_tube(l, 0.31, 0.35, 0.034, 0.026, GOLD)
	MagitechLook.ring(l, _y(0.37), Vector3.BACK, 0.022, 0.007, IRON, 12)


## The spiked ball at the end of its chain (WeaponDefs.flail_chain), hung from the middle of `at`.
static func spiked_ball(l: LowPoly, at: Vector3) -> void:
	l.ovoid(at, Vector3.ONE * 0.128, IRON.lightened(0.05), IRON.darkened(0.2), 7, 12)
	l.prism(at + Vector3.UP * 0.014, at - Vector3.UP * 0.014, 0.133, 0.133, 14, GOLD)
	var ways: Array[Vector3] = [Vector3.UP, Vector3.DOWN]
	for k in 6:
		var a := TAU * k / 6.0
		ways.append(Vector3(cos(a), 0, sin(a)))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		ways.append(Vector3(cos(a) * 0.72, 0.7, sin(a) * 0.72))
		ways.append(Vector3(cos(a) * 0.72, -0.7, sin(a) * 0.72))
	for way in ways:
		var d := way.normalized()
		l.prism(at + d * 0.112, at + d * 0.14, 0.036, 0.03, 6, SHADE)
		l.prism(at + d * 0.14, at + d * 0.235, 0.026, 0.0, 6, BRIGHT)


static func _bell_hammer(l: LowPoly) -> void:
	_tube(l, -0.5, 0.7, 0.034, 0.03, OAK)
	_wound(l, -0.42, -0.02, 0.041, 9)
	for y: float in [-0.44, 0.0, 0.52]:
		_band(l, y, 0.044)
	_tube(l, -0.56, -0.49, 0.022, 0.042, IRON)
	l.box(_y(0.8), Vector3(0.2, 0.25, 0.22), IRON)
	for s: float in [-1.0, 1.0]:
		l.box(Vector3(s * 0.036, 0.58, 0), Vector3(0.014, 0.26, 0.04), STEEL)
		_stud(l, Vector3(s * 0.045, 0.5, 0), 0.013)
		l.prism(Vector3(s * 0.098, 0.8, 0), Vector3(s * 0.112, 0.8, 0), 0.062, 0.05, 8, GOLD)
		_stud(l, Vector3(s * 0.113, 0.8, 0), 0.03, RED)
	# The face it strikes with: eight-sided, between two gold bands.
	l.prism(Vector3(0, 0.8, 0.1), Vector3(0, 0.8, 0.29), 0.13, 0.165, 8, IRON.lightened(0.07))
	l.prism(Vector3(0, 0.8, 0.13), Vector3(0, 0.8, 0.15), 0.15, 0.152, 8, GOLD)
	l.prism(Vector3(0, 0.8, 0.255), Vector3(0, 0.8, 0.285), 0.174, 0.178, 8, GOLD)
	l.prism(Vector3(0, 0.8, 0.285), Vector3(0, 0.8, 0.335), 0.18, 0.165, 8, STEEL)
	l.prism(Vector3(0, 0.8, 0.335), Vector3(0, 0.8, 0.355), 0.165, 0.13, 8, BRIGHT)
	# The beak behind.
	l.prism(Vector3(0, 0.81, -0.1), Vector3(0, 0.84, -0.25), 0.085, 0.052, 6, STEEL)
	l.prism(Vector3(0, 0.84, -0.25), Vector3(0, 0.8, -0.46), 0.052, 0.0, 6, BRIGHT)
	l.box(_y(0.935), Vector3(0.215, 0.026, 0.235), GOLD)
	_tube(l, 0.945, 1.03, 0.045, 0.0, STEEL, 6)


# --- What reaches ----------------------------------------------------------------------------------------------

static func _spear(l: LowPoly) -> void:
	l.base = LAID
	_tube(l, -0.5, 1.6, 0.018, 0.0165, ASH)
	_tube(l, -0.56, -0.48, 0.0, 0.022, IRON)
	_wound(l, -0.22, 0.12, 0.022, 9)
	_wound(l, 0.5, 0.62, 0.0215, 4)
	_wound(l, 1.42, 1.54, 0.022, 5, RED)
	for k in 5: # a tuft under the head
		var a := TAU * k / 5.0
		l.prism(Vector3(cos(a) * 0.016, 1.5, sin(a) * 0.016), Vector3(cos(a) * 0.05, 1.36, sin(a) * 0.05), 0.014, 0.0, 4, RED.lightened(0.08 * (k % 2)))
	_tube(l, 1.54, 1.68, 0.023, 0.03, IRON)
	_band(l, 1.655, 0.034)
	_blade(l, [[1.67, 0.02], [1.72, 0.05], [1.78, 0.056], [1.87, 0.036]], 1.98, 0.013)


static func _javelin(l: LowPoly) -> void:
	l.base = LAID
	_tube(l, -0.45, 0.76, 0.015, 0.0145, ASH)
	_wound(l, -0.1, 0.1, 0.0195, 7)
	_band(l, 0.11, 0.0205)
	_tube(l, 0.72, 0.82, 0.019, 0.023, IRON)
	_blade(l, [[0.81, 0.016], [0.845, 0.038], [0.9, 0.03]], 1.01, 0.01)
	for s: float in [-1.0, 1.0]:
		l.prism(Vector3(s * 0.03, 0.86, 0), Vector3(s * 0.05, 0.79, 0), 0.008, 0.0, 4, STEEL)
	for k in 3: # what keeps it straight in the air
		var way := Vector3(cos(TAU * k / 3.0), 0, sin(TAU * k / 3.0))
		l.prism(way * 0.014 + _y(-0.3), way * 0.034 + _y(-0.43), 0.012, 0.003, 4, BONE)


static func _pitchfork(l: LowPoly) -> void:
	l.base = LAID
	_tube(l, -0.5, 1.22, 0.018, 0.0165, ASH)
	_wound(l, -0.2, 0.0, 0.022, 6)
	_wound(l, 0.45, 0.57, 0.022, 4)
	_tube(l, 1.16, 1.3, 0.022, 0.026, IRON)
	_band(l, 1.17, 0.027, GOLD.darkened(0.2))
	_tube(l, 1.28, 1.55, 0.014, 0.011, STEEL, 6)
	_tube(l, 1.55, 1.7, 0.011, 0.0, BRIGHT, 6)
	for s: float in [-1.0, 1.0]:
		var bend: Array[Vector3] = [_y(1.28), Vector3(s * 0.07, 1.285, 0), Vector3(s * 0.125, 1.32, 0), Vector3(s * 0.145, 1.39, 0), Vector3(s * 0.143, 1.54, 0)]
		for k in 4:
			l.prism(bend[k], bend[k + 1], 0.0145 - k * 0.001, 0.0135 - k * 0.001, 6, STEEL if k % 2 else SHADE)
		l.prism(bend[4], Vector3(s * 0.138, 1.69, 0), 0.0105, 0.0, 6, BRIGHT)


static func _lance(l: LowPoly) -> void:
	l.base = LAID
	_tube(l, -0.45, 0.1, 0.027, 0.032, HIDE)
	_wound(l, -0.36, 0.05, 0.034, 10)
	l.ovoid(_y(-0.46), Vector3(0.042, 0.036, 0.042), GOLD, GOLD.darkened(0.25), 5, 8)
	# The guard for the hand: a steel cone hemmed in gold.
	_tube(l, 0.085, 0.11, 0.108, 0.108, GOLD, 12)
	_tube(l, 0.11, 0.2, 0.102, 0.07, STEEL, 12)
	_tube(l, 0.2, 0.32, 0.07, 0.038, SHADE, 12)
	_band(l, 0.315, 0.043)
	var from := 0.33 # painted red, ringed in cream and gold
	for k in 8:
		var t0 := k / 8.0
		var t1 := t0 + 0.8 / 8.0
		_tube(l, from + 1.95 * t0, from + 1.95 * t1, lerpf(0.034, 0.016, t0), lerpf(0.034, 0.016, t1), RED.darkened(0.12 * (k % 2)))
		_tube(l, from + 1.95 * t1, from + 1.95 * (k + 1.0) / 8.0, lerpf(0.0355, 0.0175, t1), lerpf(0.0355, 0.0175, (k + 1.0) / 8.0), Color(0.86, 0.81, 0.7) if k % 2 else GOLD)
	_band(l, 2.27, 0.024, GOLD, 0.04)
	_tube(l, 2.31, 2.36, 0.022, 0.03, STEEL, 6)
	_tube(l, 2.36, 2.62, 0.03, 0.0, BRIGHT, 6)


static func _bo(l: LowPoly) -> void:
	_tube(l, -0.98, 0.98, 0.026, 0.026, ASH.darkened(0.12), 8)
	_wound(l, -0.2, 0.2, 0.031, 11, RED.darkened(0.25))
	for s: float in [-1.0, 1.0]:
		_tube(l, s * 0.8, s * 1.0, 0.031, 0.033, IRON)
		for y: float in [0.79, 0.97]:
			_tube(l, s * y, s * (y + 0.024), 0.036, 0.036, GOLD)
		_band(l, s * 0.23 - 0.011, 0.034)
		for k in 3:
			_tube(l, s * (0.42 + k * 0.05), s * (0.43 + k * 0.05), 0.0275, 0.0275, HIDE)


static func _staff(l: LowPoly, c: LowPoly, war: bool) -> void:
	var wood := OAK.darkened(0.3) if war else OAK
	var metal := GOLD if war else GOLD.darkened(0.1)
	var stone := Color(0.72, 0.42, 1.0) if war else Color(0.45, 0.78, 1.0)
	l.prism(_y(-0.4), Vector3(0.012, -0.02, 0.004), 0.018, 0.021, 7, wood)
	l.prism(Vector3(0.012, -0.02, 0.004), Vector3(-0.01, 0.34, -0.004), 0.021, 0.018, 7, wood.lightened(0.05))
	l.prism(Vector3(-0.01, 0.34, -0.004), _y(0.66), 0.018, 0.021, 7, wood)
	_tube(l, -0.43, -0.38, 0.012, 0.023, IRON)
	for k in 7:
		var y := -0.12 + k * 0.03
		var x := lerpf(0.012, 0.0, clampf((y + 0.02) / 0.3, 0.0, 1.0))
		l.prism(Vector3(x, y, 0), Vector3(x, y + 0.026, 0), 0.0255, 0.024, 7, (RED.darkened(0.25) if war else HIDE).lightened(0.1 * (k % 2)))
	_band(l, 0.6, 0.027, metal, 0.03)
	_band(l, 0.655, 0.033, metal, 0.02)
	# Three roots of it close over the stone.
	for k in 3:
		var a := TAU * k / 3.0 + 0.5
		var way := Vector3(cos(a), 0, sin(a))
		MagitechLook.vane(l, [way * 0.012 + _y(0.65), way * 0.06 + _y(0.71), way * 0.078 + _y(0.79), way * 0.062 + _y(0.87), way * 0.022 + _y(0.93)], 0.019, metal if war else wood.lightened(0.08))
	MagitechLook.gem(c, _y(0.79), Vector3.UP, 0.19, 0.044, stone, 7)


# --- What shoots --------------------------------------------------------------------------------------------------

static func _bow(l: LowPoly, half: float, depth: float, wood: Color) -> void:
	var last := Vector3.ZERO
	const PARTS := 14
	for i in PARTS + 1:
		var t := float(i) / PARTS * 2.0 - 1.0
		var p := Vector3(0, t * half, -depth * (1.0 - t * t))
		if i > 0:
			var r := lerpf(0.0195, 0.0095, absf(t))
			l.prism(last, p, lerpf(0.0195, 0.0095, absf(t - 2.0 / PARTS)), r, 6, BONE.darkened(0.08) if absf(t) > 0.92 or i == 1 else wood.lightened(0.07 * (i % 2)))
		last = p
	for s: float in [-1.0, 1.0]:
		var at := half * 0.42
		var z := -depth * (1.0 - 0.42 * 0.42)
		l.prism(Vector3(0, s * at - 0.012, z), Vector3(0, s * at + 0.012, z), 0.0205, 0.0205, 7, GOLD)
		l.prism(Vector3(0, s * half, 0), Vector3(0, s * (half + 0.025), 0.018), 0.011, 0.004, 5, BONE)
	for k in 6:
		l.prism(Vector3(0, -0.06 + k * 0.02, -depth), Vector3(0, -0.042 + k * 0.02, -depth), 0.0265, 0.025, 7, HIDE.lightened(0.1 * (k % 2)))
	for y: float in [-0.075, 0.06]:
		l.prism(Vector3(0, y, -depth), Vector3(0, y + 0.014, -depth), 0.028, 0.028, 7, GOLD)
	var string_ := Color(0.92, 0.9, 0.83)
	l.prism(Vector3(0, half, 0), Vector3(0, 0, 0.1), 0.004, 0.004, 3, string_)
	l.prism(Vector3(0, -half, 0), Vector3(0, 0, 0.1), 0.004, 0.004, 3, string_)
	l.prism(Vector3(0, half * 0.08, 0.092), Vector3(0, 0, 0.1), 0.006, 0.006, 4, RED)
	l.prism(Vector3(0, -half * 0.08, 0.092), Vector3(0, 0, 0.1), 0.006, 0.006, 4, RED)


## Its stock points down -Z, like what it shoots; the bolt is a mesh of its own, that moves.
static func _crossbow(l: LowPoly) -> void:
	l.box(Vector3(0, 0, -0.1), Vector3(0.17, 0.2, 1.72), OAK)
	l.box(Vector3(0, -0.04, 0.85), Vector3(0.16, 0.3, 0.3), OAK.lightened(0.05))
	l.box(Vector3(0, -0.04, 0.995), Vector3(0.175, 0.32, 0.03), IRON)
	l.box(Vector3(0, 0.115, -0.1), Vector3(0.12, 0.03, 1.66), IRON)
	l.box(Vector3(0, 0.138, -0.1), Vector3(0.05, 0.03, 1.6), GOLD.darkened(0.15))
	l.box(Vector3(0, -0.23, 0.35), Vector3(0.13, 0.4, 0.2), HIDE, Vector3(-10, 0, 0))
	for y: float in [-0.12, -0.24, -0.36]:
		l.box(Vector3(0, y, 0.35 - (y + 0.23) * 0.17), Vector3(0.14, 0.03, 0.21), HIDE.lightened(0.12), Vector3(-10, 0, 0))
	MagitechLook.ring(l, Vector3(0, -0.13, 0.12), Vector3.RIGHT, 0.09, 0.014, GOLD, 12, 0.0, 1.0)
	for side: float in [-1.0, 1.0]:
		l.box(Vector3(side * 0.088, 0.0, -0.05), Vector3(0.014, 0.11, 0.5), GOLD.darkened(0.1))
		_stud(l, Vector3(side * 0.096, 0, 0.14), 0.02, RED)
		_stud(l, Vector3(side * 0.096, 0, -0.24), 0.02, RED)
		var arm: Array[Vector3] = [Vector3(0, 0, -0.76), Vector3(side * 0.3, 0, -0.75), Vector3(side * 0.6, 0, -0.65), Vector3(side * 0.8, 0, -0.52), Vector3(side * 0.9, 0, -0.4)]
		for k in 4:
			l.prism(arm[k], arm[k + 1], 0.072 - k * 0.012, 0.06 - k * 0.012, 6, STEEL if k % 2 else SHADE)
		l.ovoid(arm[4], Vector3(0.036, 0.036, 0.036), GOLD, GOLD.darkened(0.25), 4, 7)
		l.prism(arm[4], Vector3(0, 0.12, 0.5), 0.012, 0.012, 4, Color(0.92, 0.9, 0.83))
		l.prism(Vector3(side * 0.05, 0.02, -0.9), Vector3(side * 0.16, 0.0, -0.66), 0.018, 0.018, 5, HIDE)
	MagitechLook.ring(l, Vector3(0, -0.02, -0.98), Vector3.FORWARD, 0.1, 0.018, IRON, 12)


static func _musket(l: LowPoly) -> void:
	l.box(Vector3(0, -0.045, 0.42), Vector3(0.085, 0.17, 0.24), OAK, Vector3(7, 0, 0))
	l.box(Vector3(0, -0.06, 0.545), Vector3(0.09, 0.19, 0.022), GOLD, Vector3(7, 0, 0))
	l.prism(Vector3(0, -0.02, 0.33), Vector3(0, 0.015, 0.12), 0.058, 0.05, 8, OAK.lightened(0.05))
	l.box(Vector3(0, 0.012, -0.32), Vector3(0.078, 0.075, 0.96), OAK)
	l.prism(Vector3(0, 0.07, 0.1), Vector3(0, 0.07, -0.25), 0.045, 0.04, 8, IRON)
	l.prism(Vector3(0, 0.07, -0.25), Vector3(0, 0.07, -1.15), 0.038, 0.034, 8, IRON.lightened(0.08))
	l.prism(Vector3(0, 0.07, -1.12), Vector3(0, 0.07, -1.17), 0.045, 0.045, 8, GOLD)
	for z: float in [-0.22, -0.52, -0.78]:
		l.box(Vector3(0, 0.035, z), Vector3(0.1, 0.13, 0.036), GOLD)
	l.prism(Vector3(0, -0.032, -0.18), Vector3(0, -0.032, -0.86), 0.01, 0.01, 5, ASH) # the ramrod
	l.box(Vector3(0.045, 0.055, 0.02), Vector3(0.02, 0.06, 0.16), STEEL) # the lock, its cock and pan
	l.prism(Vector3(0.056, 0.08, 0.07), Vector3(0.056, 0.145, 0.03), 0.014, 0.008, 5, STEEL)
	l.box(Vector3(0.056, 0.1, -0.04), Vector3(0.016, 0.05, 0.02), SHADE, Vector3(20, 0, 0))
	MagitechLook.ring(l, Vector3(0, -0.055, 0.1), Vector3.RIGHT, 0.036, 0.007, GOLD, 10)
	# The bayonet, beside the muzzle.
	l.prism(Vector3(0, 0.07, -1.0), Vector3(0, 0.07, -1.08), 0.048, 0.048, 8, STEEL)
	l.prism(Vector3(0.05, 0.07, -1.04), Vector3(0.072, 0.07, -1.14), 0.014, 0.018, 5, STEEL)
	l.prism(Vector3(0.072, 0.07, -1.14), Vector3(0.072, 0.07, -1.56), 0.026, 0.0, 3, BRIGHT)


static func _blowgun(l: LowPoly) -> void:
	l.base = LAID
	var cane := Color(0.55, 0.57, 0.28)
	for k in 5:
		var y := -0.2 + k * 0.165
		_tube(l, y, y + 0.165, 0.0155 - k * 0.0007, 0.0145 - k * 0.0007, cane.lightened(0.07 * (k % 2)), 7)
		_tube(l, y + 0.158, y + 0.17, 0.018 - k * 0.0007, 0.018 - k * 0.0007, cane.darkened(0.25), 7)
	_tube(l, -0.225, -0.185, 0.021, 0.017, BONE, 7)
	_wound(l, -0.02, 0.09, 0.0195, 5)
	_band(l, 0.1, 0.0205, GOLD.darkened(0.15), 0.012)
	for k in 2:
		l.prism(Vector3(0.014, 0.44, 0.0), Vector3(0.045 + k * 0.02, 0.33 - k * 0.02, -0.03), 0.011, 0.0, 4, Color(0.3, 0.62, 0.5) if k else BONE)
	_wound(l, 0.42, 0.46, 0.0165, 2, RED.darkened(0.2))


# --- What is thrown, and the bare hand ------------------------------------------------------------------------------

static func _bolas(l: LowPoly) -> void:
	var cord := Color(0.8, 0.7, 0.5)
	var stone := Color(0.52, 0.5, 0.47)
	l.ovoid(Vector3.ZERO, Vector3(0.042, 0.036, 0.042), HIDE, HIDE.darkened(0.25), 4, 7)
	MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, 0.042, 0.007, GOLD, 10)
	for i in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0))
		var at := way * 0.235
		l.prism(Vector3.ZERO, at, 0.0085, 0.0085, 5, cord)
		l.ovoid(at, Vector3(0.054, 0.05, 0.054), stone.lightened(0.1 if i == 0 else 0.0), stone.darkened(0.25), 5, 8)
		MagitechLook.ring(l, at, way.cross(Vector3.UP), 0.053, 0.006, cord, 10) # the cord that holds the stone
		MagitechLook.ring(l, at, Vector3.UP, 0.055, 0.006, cord.darkened(0.12), 10)


static func _fist(l: LowPoly) -> void:
	var skin := Color(0.84, 0.63, 0.47)
	var linen := Color(0.9, 0.86, 0.76)
	_tube(l, -0.7, -0.4, 0.108, 0.095, skin.darkened(0.05), 9)
	_tube(l, -0.4, -0.1, 0.095, 0.07, skin, 9)
	for k in 8:
		l.prism(_y(-0.42 + k * 0.043), _y(-0.38 + k * 0.043) + Vector3(0.004 * (k % 2), 0, 0), 0.104 - k * 0.0034, 0.101 - k * 0.0034, 9, linen.darkened(0.07 * (k % 2)))
	l.ovoid(Vector3(0, 0.03, 0), Vector3(0.112, 0.125, 0.098), skin, skin.darkened(0.12), 6, 10)
	for k in 2: # bound across the palm
		l.ovoid(Vector3(0, 0.012 + k * 0.034, 0), Vector3(0.119 - k * 0.002, 0.03, 0.105), linen.darkened(0.06 * k), linen.darkened(0.16), 4, 12)
	for k in 4: # four fingers, closed
		var x := -0.078 + k * 0.053
		var long := 0.012 if k == 1 or k == 2 else 0.0
		l.ovoid(Vector3(x, 0.135 + long, -0.03), Vector3(0.029, 0.048, 0.072), skin.lightened(0.1), skin.darkened(0.06), 5, 8)
		l.ovoid(Vector3(x, 0.115 + long, 0.062), Vector3(0.027, 0.06, 0.042), skin.lightened(0.03), skin.darkened(0.12), 5, 8)
	l.prism(Vector3(-0.125, 0.0, 0.03), Vector3(-0.118, 0.085, 0.085), 0.034, 0.032, 7, skin)
	l.prism(Vector3(-0.118, 0.085, 0.085), Vector3(-0.03, 0.095, 0.118), 0.031, 0.024, 7, skin.darkened(0.05))
