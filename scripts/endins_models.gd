class_name EndinsModels
extends RefCounted
## Those who were left to keep Endins (docs/ENDINS.md): jars, roof tiles, brass and iron, fired by a people who made
## pots before they made guards. All on pivots, facing +Z. By day they are stone where they stand; by night there is a
## light in the jar. What they do is EndinsMind; they do not fall, they break.
##   sleeper      the line: a jar on two legs under a hat of tiles, the bar of a door in its hands (BigRig)
##   lampbearer   tall and thin, a cage of dark on a crook: where its lamp hangs it is night (BigRig)
##   reaper       a waist of straw and two sickles for hands (BigRig)
##   roof_runner  the cat off a roof ridge, scaled in tiles (QuadRig)
##   rice_heron   a white bird of glazed clay, its beak a spear (BirdRig)
##   millstone    a store jar as big as a cart, and the stone it pushes before it (BigRig)
##   sun_stone    what holds a region: a standing stone with a small sun in it, under an eyelid of its own
##   lidkeeper    who turned the great eyelid, and wears what was left of the iron (BigRig)

const KINDS := ["sleeper", "lampbearer", "reaper", "roof_runner", "rice_heron", "millstone", "sun_stone", "lidkeeper"]
const DEATH_TIMES := {"sleeper": 2.3, "lampbearer": 2.4, "reaper": 2.2, "roof_runner": 1.9, "rice_heron": 1.7, "millstone": 3.0, "sun_stone": 2.6, "lidkeeper": 6.5}
const CLAY := Color(0.66, 0.35, 0.21)
const CLAY_DARK := Color(0.4, 0.2, 0.13)
const CLAY_PALE := Color(0.8, 0.52, 0.34)
const TILE := Color(0.12, 0.33, 0.6)
const TILE_PALE := Color(0.42, 0.66, 0.82)
const LIME := Color(0.88, 0.85, 0.78)
const LIME_DARK := Color(0.6, 0.56, 0.5)
const BRASS := Color(0.86, 0.6, 0.22)
const BRASS_DARK := Color(0.5, 0.33, 0.12)
const IRON := Color(0.17, 0.17, 0.2)
const IRON_PALE := Color(0.3, 0.3, 0.35)
const STRAW := Color(0.78, 0.61, 0.27)
const DARK := Color(0.045, 0.04, 0.05)
const EMBER := Color(1.0, 0.62, 0.2) # the light in the jar
const NIGHT := Color(0.42, 0.34, 1.0) # and the light of a dark lamp

const SLEEPER := {"hip": 1.06, "thigh": 0.53, "shank": 0.54, "stance": 0.2, "chest": 0.2, "head": 0.86, "head_on": 0.02, "shoulder": Vector2(0.47, 0.56), "upper": 0.44, "fore": 0.45, "weight": 1.3}
const BEARER := {"hip": 1.32, "thigh": 0.68, "shank": 0.66, "stance": 0.17, "chest": 0.24, "head": 0.98, "head_on": 0.14, "shoulder": Vector2(0.36, 0.72), "upper": 0.54, "fore": 0.58, "weight": 1.1}
const REAPER := {"hip": 1.12, "thigh": 0.58, "shank": 0.56, "stance": 0.19, "chest": 0.22, "head": 0.7, "head_on": 0.12, "shoulder": Vector2(0.38, 0.5), "upper": 0.5, "fore": 0.5, "weight": 0.9}
const RUNNER := {"tall": 0.62, "fore": 0.36, "hind": -0.4, "stance": 0.17, "thigh": 0.34, "shank": 0.33, "neck": Vector3(0, 0.12, 0.46), "head": Vector3(0, 0.16, 0.2), "jaw": Vector3(0, -0.08, 0.04), "tail": 4, "tail_at": Vector3(0, 0.1, -0.52), "tail_long": 0.2, "weight": 0.6, "stride": 0.9}
const STONE := {"hip": 1.5, "thigh": 0.74, "shank": 0.76, "stance": 0.46, "chest": 0.34, "head": 1.62, "head_on": 0.3, "shoulder": Vector2(0.98, 1.0), "upper": 0.74, "fore": 0.76, "weight": 2.6}
const KEEPER := {"hip": 2.7, "thigh": 1.36, "shank": 1.36, "stance": 0.62, "chest": 0.86, "head": 1.72, "head_on": 0.24, "shoulder": Vector2(1.2, 1.3), "upper": 1.26, "fore": 1.32, "weight": 3.0}
const WHEEL_R := 0.98

static var _stone: ShaderMaterial
static var _statues := {}


static func stone_material() -> ShaderMaterial:
	if _stone == null:
		_stone = ShaderMaterial.new()
		_stone.shader = load("res://assets/shaders/turned_stone.gdshader")
	return _stone


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	return GelmarModels._part(parent, "end_" + key, build, look, at)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"sleeper": _sleeper(root)
		"lampbearer": _bearer(root)
		"reaper": _reaper(root)
		"roof_runner": _runner(root)
		"rice_heron": root.add_child(BirdRig.new("heron"))
		"millstone": _millstone(root)
		"sun_stone": _sun_stone(root)
		"lidkeeper": _keeper(root)
	return root


# --- What they are made of ----------------------------------------------------------------------------------

## Thrown on a wheel: rings of [height, how wide], each in its colour.
static func _pot(l: LowPoly, rings: Array, col: Color, at := Vector3.ZERO, sides := 10, deep := 1.0) -> void:
	var was := l.base
	l.base = was * Transform3D(Basis.from_scale(Vector3(1, 1, deep)), at)
	for k in rings.size() - 1:
		var a: Array = rings[k]
		var b: Array = rings[k + 1]
		l.prism(Vector3(0, a[0], 0), Vector3(0, b[0], 0), a[1], b[1], sides, (a[2] if a.size() > 2 else col.darkened(0.05 * (k % 2))) as Color, (1 if k == 0 else 0) | (2 if k == rings.size() - 2 else 0))
	l.base = was


## A band of glazed tiles set round a jar.
static func _glaze(l: LowPoly, y: float, r: float, count: int, size: float, deep := 1.0) -> void:
	for k in count:
		var a := TAU * k / count
		var at := Vector3(sin(a) * r, y, cos(a) * r * deep)
		l.turned_box(at, Vector3(size, size, 0.03), TILE if k % 2 else LIME, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.25))


## Tiles hung in rows, each over the joint of the two below it.
static func _tiles(l: LowPoly, y: float, r: float, rows: int, count: int, long: float, out := 0.25, col := CLAY, deep := 1.0) -> void:
	for row in rows:
		for k in count:
			var a := TAU * (k + 0.5 * (row % 2)) / count
			var d := Vector3(sin(a), 0, cos(a) * deep)
			var top := d * (r + out * 0.35 * row) + Vector3.UP * (y - long * 0.62 * row)
			var foot := top + d * out * 0.55 + Vector3.DOWN * long
			var c := col.lerp(CLAY_DARK, 0.35 * float((k * 7 + row * 3) % 5) / 4.0)
			l.prism(top, foot, r * PI / count * 0.86, r * PI / count * 1.06, 5, c)


## Limbs of clay between joints of brass.
static func _limbs(root: Node3D, key: String, thick: float, col: Color, bare_hands := true) -> void:
	var d: Dictionary = root.get_meta("dims")
	var up: float = d["upper"]
	var fo: float = d["fore"]
	var th: float = d["thigh"]
	var sh: float = d["shank"]
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), key + "_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * 0.2 * thick, BRASS, BRASS_DARK, 4, 8)
			_pot(l, [[-0.12 * thick, 0.1 * thick], [-up * 0.34, 0.17 * thick], [-up * 0.8, 0.13 * thick], [-up * 0.92, 0.09 * thick]], col, Vector3.ZERO, 8))
		_part(BigRig.at(root, "fore_" + side), key + "_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * 0.125 * thick, BRASS, BRASS_DARK, 4, 7)
			_pot(l, [[-0.08 * thick, 0.09 * thick], [-fo * 0.3, 0.16 * thick], [-fo * 0.72, 0.15 * thick], [-fo * 0.76, 0.18 * thick, TILE], [-fo * 0.86, 0.17 * thick, TILE], [-fo * 0.94, 0.1 * thick, BRASS]], col, Vector3.ZERO, 8))
		if bare_hands:
			_part(BigRig.at(root, "hand_" + side), key + "_hand", func(l: LowPoly) -> void:
				l.box(Vector3(0, -0.08 * thick, 0.01), Vector3(0.16, 0.2, 0.2) * thick, col.darkened(0.2))
				for k in 3:
					l.prism(Vector3(0.02, -0.17, -0.06 + k * 0.07) * thick, Vector3(-0.03, -0.28, -0.03 + k * 0.07) * thick, 0.036 * thick, 0.024 * thick, 5, BRASS_DARK)
				l.prism(Vector3(0, -0.06, 0.1) * thick, Vector3(0, -0.16, 0.18) * thick, 0.036 * thick, 0.024 * thick, 5, BRASS_DARK))
		_part(BigRig.at(root, "thigh_" + side), key + "_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * 0.16 * thick, BRASS, BRASS_DARK, 4, 7)
			_pot(l, [[-0.08 * thick, 0.11 * thick], [-th * 0.35, 0.2 * thick], [-th * 0.8, 0.15 * thick], [-th * 0.93, 0.1 * thick]], col, Vector3.ZERO, 8))
		_part(BigRig.at(root, "shank_" + side), key + "_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0.02), Vector3.ONE * 0.14 * thick, BRASS, BRASS_DARK, 4, 7)
			_pot(l, [[-0.08 * thick, 0.1 * thick], [-sh * 0.28, 0.18 * thick], [-sh * 0.7, 0.13 * thick], [-sh * 0.74, 0.17 * thick, TILE], [-sh * 0.86, 0.16 * thick, TILE], [-sh * 0.95, 0.11 * thick, BRASS_DARK]], col, Vector3.ZERO, 8))
		_part(BigRig.at(root, "foot_" + side), key + "_foot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, -0.1) * thick, Vector3(0, 0.0, 0.22) * thick, 0.13 * thick, 0.15 * thick, 7, col.darkened(0.12))
			l.prism(Vector3(0, 0.0, 0.22) * thick, Vector3(0, -0.03, 0.34) * thick, 0.15 * thick, 0.06 * thick, 7, BRASS_DARK))


## A face of pale clay, asleep: heavy lids over two slits, and what shows under them is lit only while it is awake.
static func _face(l: LowPoly, at: Vector3, s: float) -> void:
	l.ovoid(at, Vector3(0.2, 0.25, 0.09) * s, LIME, LIME_DARK, 6, 10)
	for e: float in [-1.0, 1.0]:
		l.ovoid(at + Vector3(e * 0.085, 0.045, 0.075) * s, Vector3(0.068, 0.045, 0.04) * s, BRASS, BRASS_DARK, 4, 7)
		l.box(at + Vector3(e * 0.085, 0.118, 0.07) * s, Vector3(0.14, 0.022, 0.04) * s, CLAY_DARK, Vector3(0, 0, e * 7.0))
	l.prism(at + Vector3(0, 0.07, 0.08) * s, at + Vector3(0, -0.04, 0.125) * s, 0.018 * s, 0.03 * s, 4, LIME)
	l.box(at + Vector3(0, -0.11, 0.075) * s, Vector3(0.1, 0.014, 0.03) * s, CLAY_DARK)


static func _eyes(l: LowPoly, at: Vector3, s: float, col := EMBER) -> void:
	for e: float in [-1.0, 1.0]:
		l.box(at + Vector3(e * 0.085, 0.008, 0.108) * s, Vector3(0.1, 0.024, 0.02) * s, col.lightened(0.3))


## A curved blade along these points, its edge on the inside of the curve, its back a rib.
static func _blade(l: LowPoly, p: Array, wide: float, thick: float, back := IRON_PALE) -> void:
	var n := p.size() - 1
	var heart := ((p[0] as Vector3) + (p[n] as Vector3)) * 0.5
	var edge: Array[Vector3] = []
	for k in n + 1:
		var way := ((p[mini(k + 1, n)] as Vector3) - (p[maxi(k - 1, 0)] as Vector3)).normalized()
		var side := Vector3(0, -way.z, way.y)
		if side.dot(heart - (p[k] as Vector3)) < 0.0:
			side = -side
		edge.append((p[k] as Vector3) + side * wide * sin(PI * (k + 0.8) / (n + 1.2)))
	for k in n:
		for s: float in [-1.0, 1.0]:
			var tone := IRON_PALE.lightened(0.34 if s > 0.0 else 0.22)
			var from := ((p[k] as Vector3) + edge[k + 1]) * 0.5 - Vector3(s, 0, 0)
			l._tri(p[k], p[k + 1], edge[k + 1], from, tone)
			l._tri(p[k], edge[k + 1], edge[k], from, tone.lightened(0.08))
		l.prism(p[k], p[k + 1], thick * (1.0 - 0.8 * k / n), thick * (1.0 - 0.8 * (k + 1.0) / n), 5, back)


# --- The Sleeper --------------------------------------------------------------------------------------------

static func _sleeper(root: Node3D) -> void:
	BigRig.build(root, SLEEPER)
	_part(BigRig.at(root, "hips"), "sl_hips", func(l: LowPoly) -> void:
		_pot(l, [[-0.1, 0.13, CLAY_DARK], [0.04, 0.22, CLAY_DARK], [0.12, 0.27, BRASS], [0.18, 0.26, BRASS_DARK]], CLAY)
		_tiles(l, 0.1, 0.24, 2, 9, 0.24, 0.16))
	_part(BigRig.at(root, "chest"), "sl_chest", func(l: LowPoly) -> void:
		_pot(l, [[-0.04, 0.23], [0.1, 0.34], [0.3, 0.42], [0.46, 0.43], [0.62, 0.36], [0.72, 0.24], [0.76, 0.2, BRASS], [0.82, 0.23, BRASS]], CLAY, Vector3.ZERO, 12, 0.86)
		_glaze(l, 0.38, 0.435, 14, 0.12, 0.86)
		for s: float in [-1.0, 1.0]: # its handles
			var p := MapAstra.bend(Vector3(s * 0.2, 0.78, -0.05), Vector3(s * 0.52, 0.98, -0.08), Vector3(s * 0.4, 0.5, -0.08), 5)
			for k in 5:
				l.prism(p[k], p[k + 1], 0.045, 0.045, 5, CLAY.lightened(0.06))
		l.prism(Vector3(-0.1, 0.2, 0.36), Vector3(0.02, 0.62, 0.33), 0.008, 0.012, 3, DARK) # it has been dropped, once
		l.prism(Vector3(0.02, 0.62, 0.33), Vector3(0.14, 0.5, 0.36), 0.01, 0.004, 3, DARK)
		for k in 3: # and mended, with staples
			l.box(Vector3(-0.07 + k * 0.035, 0.3 + k * 0.12, 0.37), Vector3(0.09, 0.02, 0.02), BRASS, Vector3(0, 0, -15)))
	_part(BigRig.at(root, "head"), "sl_head", func(l: LowPoly) -> void:
		_pot(l, [[-0.02, 0.15], [0.14, 0.2], [0.32, 0.17], [0.38, 0.1]], CLAY)
		_face(l, Vector3(0, 0.17, 0.15), 1.0)
		for k in 3: # a hat of roof tiles, ring over ring
			_tiles(l, 0.36 + k * 0.085, 0.27 - k * 0.09, 1, 10 - k * 2, 0.15, 0.24)
		l.prism(Vector3(0, 0.44, 0), Vector3(0, 0.66, 0), 0.09, 0.02, 6, BRASS))
	_part(BigRig.at(root, "head"), "sl_eyes", func(l: LowPoly) -> void: _eyes(l, Vector3(0, 0.17, 0.15), 1.0), "glow")
	_limbs(root, "sl", 1.0, CLAY)
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "sl_tile", func(l: LowPoly) -> void:
			for k in 3:
				l.prism(Vector3((k - 1) * 0.11, 0.17 - absf(k - 1) * 0.04, -0.17), Vector3((k - 1) * 0.12, 0.13 - absf(k - 1) * 0.04, 0.2), 0.085, 0.095, 5, CLAY.darkened(0.08 * (k % 2))))
	_part(BigRig.at(root, "hand_r"), "sl_bar", func(l: LowPoly) -> void:
		# The bar of the door it stood behind, a sun of brass at its end.
		l.prism(Vector3(0, -0.1, -0.5), Vector3(0, -0.1, 0.95), 0.045, 0.055, 6, Color(0.3, 0.19, 0.11))
		for k in 3:
			l.prism(Vector3(0, -0.1, 0.1 + k * 0.32), Vector3(0, -0.1, 0.16 + k * 0.32), 0.075, 0.075, 7, IRON_PALE)
		l.prism(Vector3(-0.05, -0.1, 1.06), Vector3(0.05, -0.1, 1.06), 0.17, 0.17, 10, BRASS)
		for k in 8:
			var a := TAU * k / 8.0
			l.prism(Vector3(0, -0.1 + cos(a) * 0.15, 1.06 + sin(a) * 0.15), Vector3(0, -0.1 + cos(a) * 0.3, 1.06 + sin(a) * 0.3), 0.045, 0.0, 4, BRASS.lightened(0.08)))


# --- The Lampbearer -----------------------------------------------------------------------------------------

static func _bearer(root: Node3D) -> void:
	BigRig.build(root, BEARER)
	var glaze := Color(0.16, 0.24, 0.42)
	_part(BigRig.at(root, "hips"), "lb_hips", func(l: LowPoly) -> void:
		_pot(l, [[-0.12, 0.1, CLAY_DARK], [0.02, 0.2, glaze], [0.12, 0.17, BRASS]], glaze, Vector3.ZERO, 9)
		for k in 9: # long skirts of tile, glazed near black
			var a := TAU * k / 9.0
			var d := Vector3(sin(a), 0, cos(a))
			l.turned_box(d * 0.24 + Vector3.DOWN * 0.26, Vector3(0.17, 0.62, 0.03), glaze.lightened(0.06 * (k % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12))
			l.turned_box(d * 0.285 + Vector3.DOWN * 0.56, Vector3(0.17, 0.05, 0.04), BRASS, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12)))
	_part(BigRig.at(root, "chest"), "lb_chest", func(l: LowPoly) -> void:
		_pot(l, [[-0.06, 0.12], [0.1, 0.2], [0.42, 0.26], [0.66, 0.31], [0.82, 0.24], [0.9, 0.12, BRASS]], glaze, Vector3.ZERO, 10, 0.84)
		_glaze(l, 0.56, 0.3, 12, 0.09, 0.84)
		for k in 4: # small lamps that have gone out, hung from its shoulders
			var s := -1.0 if k % 2 else 1.0
			var at := Vector3(s * (0.36 + 0.1 * (k / 2)), 0.52 - 0.16 * (k / 2), -0.18)
			l.prism(at + Vector3.UP * 0.22, at + Vector3.UP * 0.08, 0.01, 0.01, 3, IRON)
			_pot(l, [[-0.09, 0.05, IRON], [-0.06, 0.07, IRON_PALE], [0.05, 0.06, IRON_PALE], [0.08, 0.015, IRON]], IRON, at, 6))
	_part(BigRig.at(root, "head"), "lb_head", func(l: LowPoly) -> void:
		_pot(l, [[-0.04, 0.1], [0.1, 0.15], [0.34, 0.13], [0.42, 0.07]], glaze)
		_face(l, Vector3(0, 0.17, 0.11), 0.92)
		l.prism(Vector3(0, 0.34, 0), Vector3(0, 0.4, 0), 0.5, 0.42, 12, IRON) # a hat as wide as its shoulders, against the sun
		l.prism(Vector3(0, 0.4, 0), Vector3(0, 0.62, 0), 0.2, 0.06, 9, IRON_PALE)
		l.prism(Vector3(0, 0.345, 0), Vector3(0, 0.37, 0), 0.52, 0.52, 12, BRASS_DARK))
	_part(BigRig.at(root, "head"), "lb_eyes", func(l: LowPoly) -> void: _eyes(l, Vector3(0, 0.17, 0.11), 0.92, NIGHT), "glow")
	_limbs(root, "lb", 0.82, glaze)
	_part(BigRig.at(root, "hand_r"), "lb_crook", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, -0.9), Vector3(0, -0.1, 1.5), 0.035, 0.03, 6, Color(0.24, 0.15, 0.09))
		var p := MapAstra.bend(Vector3(0, -0.1, 1.5), Vector3(0, 0.6, 1.9), Vector3(0, 0.05, 2.05), 6)
		for k in 6:
			l.prism(p[k], p[k + 1], 0.034, 0.03, 6, BRASS)
		for k in 3:
			l.prism(Vector3(0, -0.1, 0.2 + k * 0.4), Vector3(0, -0.1, 0.25 + k * 0.4), 0.055, 0.055, 6, BRASS_DARK))
	# The cage hangs plumb, whatever the crook does (EndinsModels.animate).
	var lamp := BigRig.pivot(BigRig.at(root, "hand_r"), Vector3(0, 0.05, 2.05), "Lamp")
	_part(lamp, "lb_cage", func(l: LowPoly) -> void:
		l.prism(Vector3.ZERO, Vector3(0, -0.2, 0), 0.012, 0.012, 4, IRON)
		_pot(l, [[-0.3, 0.17, IRON], [-0.2, 0.06, IRON_PALE]], IRON, Vector3.ZERO, 8)
		_pot(l, [[-0.78, 0.07, IRON], [-0.68, 0.19, IRON]], IRON, Vector3.ZERO, 8)
		for k in 8:
			var a := TAU * k / 8.0
			var d := Vector3(sin(a), 0, cos(a))
			l.prism(d * 0.17 + Vector3.DOWN * 0.3, d * 0.22 + Vector3.DOWN * 0.5, 0.013, 0.013, 4, IRON)
			l.prism(d * 0.22 + Vector3.DOWN * 0.5, d * 0.18 + Vector3.DOWN * 0.68, 0.013, 0.013, 4, IRON))
	_part(lamp, "lb_dark", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, -0.49, 0), Vector3.ONE * 0.13, NIGHT.lightened(0.35), NIGHT, 5, 8)
		for k in 6:
			var a := k * 2.4
			l.prism(Vector3(0, -0.49, 0), Vector3(cos(a) * 0.17, -0.49 + sin(k * 1.7) * 0.15, sin(a) * 0.17), 0.06, 0.0, 4, NIGHT), "glow")


# --- The Reaper --------------------------------------------------------------------------------------------

static func _reaper(root: Node3D) -> void:
	BigRig.build(root, REAPER)
	_part(BigRig.at(root, "hips"), "rp_hips", func(l: LowPoly) -> void:
		_pot(l, [[-0.12, 0.09, CLAY_DARK], [0.02, 0.2], [0.1, 0.13, BRASS_DARK]], CLAY_PALE, Vector3.ZERO, 9)
		for k in 16: # a skirt of straw
			var a := TAU * k / 16.0
			var d := Vector3(sin(a), 0, cos(a))
			l.prism(d * 0.17 + Vector3.UP * 0.05, d * (0.27 + 0.03 * (k % 2)) + Vector3.DOWN * (0.3 + 0.06 * (k % 3)), 0.055, 0.015, 4, STRAW.darkened(0.1 * (k % 3))))
	_part(BigRig.at(root, "chest"), "rp_chest", func(l: LowPoly) -> void:
		for k in 5: # a waist one could close a hand round: a sheaf, tied
			l.prism(Vector3(0, -0.1 + k * 0.05, 0), Vector3(0, -0.05 + k * 0.05, 0), 0.09 + 0.012 * absf(k - 2), 0.09 + 0.012 * absf(k - 1.5), 8, STRAW.darkened(0.08 * (k % 2)))
		_pot(l, [[0.14, 0.11], [0.3, 0.25], [0.48, 0.31], [0.6, 0.24], [0.66, 0.12, BRASS]], CLAY_PALE, Vector3.ZERO, 11, 0.8)
		_glaze(l, 0.42, 0.3, 12, 0.08, 0.8)
		for k in 9: # and a sheaf on its back, ears up
			var x := (k - 4) * 0.055
			l.prism(Vector3(x * 0.6, 0.1, -0.26), Vector3(x * 2.0, 1.0 + 0.09 * (k % 3), -0.42), 0.03, 0.02, 4, STRAW)
			l.prism(Vector3(x * 2.0, 0.98 + 0.09 * (k % 3), -0.42), Vector3(x * 2.3, 1.2 + 0.09 * (k % 3), -0.47), 0.05, 0.01, 5, STRAW.lightened(0.1))
		l.prism(Vector3(-0.19, 0.36, -0.29), Vector3(0.19, 0.36, -0.29), 0.05, 0.05, 5, CLAY_DARK))
	_part(BigRig.at(root, "head"), "rp_head", func(l: LowPoly) -> void:
		_pot(l, [[-0.02, 0.09], [0.1, 0.15], [0.28, 0.14], [0.36, 0.06]], CLAY_PALE, Vector3.ZERO, 9)
		_face(l, Vector3(0, 0.14, 0.1), 0.86)
		for k in 7: # a comb of brass ears of wheat
			var a := (k - 3) * 0.3
			l.prism(Vector3(sin(a) * 0.1, 0.32, -0.02), Vector3(sin(a) * 0.34, 0.36 + cos(a) * 0.26, -0.08), 0.03, 0.012, 4, BRASS.darkened(0.1 * (k % 2))))
	_part(BigRig.at(root, "head"), "rp_eyes", func(l: LowPoly) -> void: _eyes(l, Vector3(0, 0.14, 0.1), 0.86), "glow")
	_limbs(root, "rp", 0.78, CLAY_PALE, false)
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "hand_" + side), "rp_sickle", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, 0), Vector3(0, -0.16, 0.04), 0.07, 0.05, 6, BRASS_DARK)
			var p := MapAstra.bend(Vector3(0, -0.14, 0.02), Vector3(0, -0.72, 0.42), Vector3(0, -0.12, 1.12), 9)
			_blade(l, p, 0.16, 0.03))


# --- The Roof Runner ---------------------------------------------------------------------------------------

static func _runner(root: Node3D) -> void:
	QuadRig.build(root, RUNNER)
	_part(QuadRig.body(root), "rr_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.26), Vector3(0.19, 0.22, 0.28), CLAY, CLAY_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.0, -0.26), Vector3(0.18, 0.21, 0.32), CLAY, CLAY_DARK, 5, 9)
		for k in 8: # roofed, from neck to tail
			var z := 0.5 - k * 0.14
			for s in 3:
				var x := (s - 1) * 0.15
				l.prism(Vector3(x, 0.24 - absf(x) * 0.6 + 0.02 * (k % 2), z), Vector3(x * 1.25, 0.2 - absf(x) * 0.75, z - 0.2), 0.075, 0.095, 5, CLAY.lerp(CLAY_DARK, 0.3 * float((k + s) % 3)).lightened(0.05))
		for k in 7:
			l.prism(Vector3(0, 0.28, 0.42 - k * 0.15), Vector3(0, 0.4 - 0.02 * absf(k - 3), 0.36 - k * 0.15), 0.035, 0.0, 4, BRASS))
	_part(root.get_node("Rig/Body/Neck") as Node3D, "rr_neck", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.08, -0.12), Vector3(0, 0.14, 0.16), 0.13, 0.1, 8, CLAY)
		l.prism(Vector3(0, 0.08, 0.06), Vector3(0, 0.12, 0.1), 0.125, 0.12, 8, TILE))
	_part(QuadRig.head(root), "rr_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.08), Vector3(0.15, 0.14, 0.17), CLAY, CLAY_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.0, 0.23), Vector3(0.075, 0.055, 0.06), LIME, LIME_DARK, 4, 7)
		for s: float in [-1.0, 1.0]:
			l.gable(Vector3(s * 0.05, 0.16, 0.05), Vector3(s * 0.15, 0.12, 0.05), Vector3(s * 0.14, 0.31, 0.0), CLAY)
			l.gable(Vector3(s * 0.15, 0.12, 0.05), Vector3(s * 0.05, 0.16, 0.05), Vector3(s * 0.14, 0.31, 0.0), CLAY_DARK)
			for w in 2:
				l.prism(Vector3(s * 0.06, 0.0 - w * 0.02, 0.25), Vector3(s * 0.26, 0.03 - w * 0.06, 0.27), 0.006, 0.002, 3, BRASS))
	_part(QuadRig.head(root), "rr_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.075, 0.085, 0.205), Vector3(0.035, 0.026, 0.02), EMBER.lightened(0.3), EMBER, 3, 6), "glow")
	_part(root.get_node("Rig/Body/Neck/Head/Jaw") as Node3D, "rr_jaw", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.0, 0.12), Vector3(0.1, 0.03, 0.16), CLAY_DARK)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.035, 0.01, 0.18), Vector3(s * 0.035, 0.07, 0.19), 0.012, 0.0, 4, LIME))
	var parent: Node3D = QuadRig.body(root)
	for k in 4:
		parent = parent.get_node("Tail%d" % k) as Node3D
		_part(parent, "rr_tail%d" % k, func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0, 0.02), Vector3(0, 0, -0.22), 0.06 - k * 0.011, 0.05 - k * 0.011, 6, CLAY if k % 2 == 0 else TILE))
	for i in 4:
		var leg := root.get_node("Rig/Leg%d" % i) as Node3D
		_part(leg, "rr_leg", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.06, 0), Vector3(0.085, 0.14, 0.11), CLAY, CLAY_DARK, 4, 7)
			l.prism(Vector3(0, -0.12, 0), Vector3(0, -0.34, 0), 0.06, 0.045, 6, CLAY))
		_part(leg.get_node("Shank") as Node3D, "rr_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * 0.05, BRASS, BRASS_DARK, 3, 6)
			l.prism(Vector3(0, -0.02, 0), Vector3(0, -0.31, 0), 0.045, 0.036, 6, CLAY_DARK))
		_part(leg.get_node("Shank/Foot") as Node3D, "rr_paw", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.0, 0.04), Vector3(0.06, 0.04, 0.085), LIME, LIME_DARK, 3, 7)
			for c in 3:
				l.prism(Vector3((c - 1) * 0.035, 0.0, 0.1), Vector3((c - 1) * 0.04, -0.02, 0.17), 0.014, 0.0, 4, BRASS))


# --- The Millstone -----------------------------------------------------------------------------------------

static func _millstone(root: Node3D) -> void:
	BigRig.build(root, STONE)
	_part(BigRig.at(root, "hips"), "ms_hips", func(l: LowPoly) -> void:
		_pot(l, [[-0.22, 0.26, CLAY_DARK], [0.0, 0.52, CLAY], [0.16, 0.6, IRON], [0.28, 0.58, IRON]], CLAY, Vector3.ZERO, 12)
		_tiles(l, 0.1, 0.52, 2, 11, 0.42, 0.24))
	_part(BigRig.at(root, "chest"), "ms_chest", func(l: LowPoly) -> void:
		_pot(l, [[-0.1, 0.5], [0.16, 0.78], [0.52, 0.98], [0.86, 0.98], [1.18, 0.8], [1.4, 0.5], [1.46, 0.46, CLAY_DARK], [1.6, 0.54, CLAY_PALE], [1.68, 0.52, CLAY_PALE]], CLAY, Vector3.ZERO, 14, 0.9)
		l.prism(Vector3(0, 1.63, 0), Vector3(0, 1.66, 0), 0.45, 0.45, 12, DARK)
		_glaze(l, 0.94, 0.99, 20, 0.2, 0.9)
		for y: float in [0.34, 1.16]: # hoops of iron, or it would have gone long ago
			l.prism(Vector3(0, y, 0), Vector3(0, y + 0.08, 0), 0.92 if y < 0.5 else 0.84, 0.95 if y < 0.5 else 0.8, 16, IRON)
		for s: float in [-1.0, 1.0]:
			var p := MapAstra.bend(Vector3(s * 0.55, 1.42, -0.1), Vector3(s * 1.1, 1.6, -0.15), Vector3(s * 0.86, 1.02, -0.15), 5)
			for k in 5:
				l.prism(p[k], p[k + 1], 0.1, 0.1, 6, CLAY.lightened(0.05)))
	_part(BigRig.at(root, "chest"), "ms_cracks", func(l: LowPoly) -> void: # what is banked up inside shows where it has cracked
		for c: Array in [[Vector3(0.25, 0.22, 0.8), Vector3(0.42, 0.62, 0.84), Vector3(0.3, 1.0, 0.78)], [Vector3(-0.5, 0.5, 0.74), Vector3(-0.3, 0.8, 0.86), Vector3(-0.44, 1.1, 0.66)]]:
			l.prism(c[0], c[1], 0.012, 0.035, 4, EMBER)
			l.prism(c[1], c[2], 0.035, 0.008, 4, EMBER.lightened(0.2)), "glow")
	_part(BigRig.at(root, "head"), "ms_head", func(l: LowPoly) -> void:
		_pot(l, [[-0.06, 0.24], [0.14, 0.3], [0.38, 0.24], [0.46, 0.12]], CLAY_DARK)
		_face(l, Vector3(0, 0.16, 0.22), 1.35)
		_tiles(l, 0.42, 0.3, 1, 10, 0.2, 0.3)
		_tiles(l, 0.52, 0.16, 1, 7, 0.18, 0.3))
	_part(BigRig.at(root, "head"), "ms_eyes", func(l: LowPoly) -> void: _eyes(l, Vector3(0, 0.16, 0.22), 1.35), "glow")
	_limbs(root, "ms", 1.72, CLAY)
	# The stone goes before it on its axle, and turns as far as it is pushed (EndinsModels.animate).
	var wheel := BigRig.pivot(root, Vector3(0, WHEEL_R, 1.5), "Wheel")
	_part(wheel, "ms_wheel", func(l: LowPoly) -> void:
		l.prism(Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0), WHEEL_R, WHEEL_R, 22, LIME_DARK)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.3, 0, 0), Vector3(s * 0.33, 0, 0), WHEEL_R * 0.94, WHEEL_R * 0.9, 22, LIME_DARK.lightened(0.12))
			l.prism(Vector3(s * 0.3, 0, 0), Vector3(s * 0.4, 0, 0), 0.24, 0.2, 9, IRON)
			for k in 10: # furrowed, as a stone that grinds is
				var a := TAU * k / 10.0
				var d := Vector3(0, cos(a), sin(a))
				l.prism(d * 0.28 + Vector3(s * 0.335, 0, 0), d.rotated(Vector3.RIGHT, 0.35) * WHEEL_R * 0.88 + Vector3(s * 0.335, 0, 0), 0.02, 0.03, 4, CLAY_DARK))
	_part(BigRig.pivot(root, Vector3(0, WHEEL_R, 1.5), "Axle"), "ms_axle", func(l: LowPoly) -> void:
		l.prism(Vector3(-1.0, 0, 0), Vector3(1.0, 0, 0), 0.075, 0.075, 7, Color(0.28, 0.18, 0.1))
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.96, 0, 0), Vector3(s * 0.8, 0.1, -1.0), 0.07, 0.06, 6, Color(0.28, 0.18, 0.1))
			l.prism(Vector3(s * 0.9, 0, 0), Vector3(s * 1.03, 0, 0), 0.12, 0.12, 8, BRASS))


# --- What holds a region -----------------------------------------------------------------------------------

static func _sun_stone(root: Node3D) -> void:
	_part(root, "ss_stone", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.4, 0), Vector3(0, 0.22, 0), 1.25, 1.1, 8, LIME_DARK)
		l.prism(Vector3(0, 0.22, 0), Vector3(0, 0.36, 0), 0.98, 0.94, 8, TILE)
		l.prism(Vector3(0, 0.36, 0), Vector3(0, 1.5, 0.0), 0.66, 0.5, 7, LIME)
		_glaze(l, 0.95, 0.59, 12, 0.17)
		for s: float in [-1.0, 1.0]: # two horns of stone hold the ring
			var p := MapAstra.bend(Vector3(s * 0.36, 1.4, 0), Vector3(s * 1.2, 2.0, 0), Vector3(s * 0.66, 3.1, 0), 7)
			for k in 7:
				l.prism(p[k], p[k + 1], lerpf(0.26, 0.09, k / 7.0), lerpf(0.26, 0.09, (k + 1) / 7.0), 6, LIME.darkened(0.05 * (k % 2)))
		for k in 16:
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			l.prism(Vector3(cos(a0) * 0.62, 2.3 + sin(a0) * 0.62, 0), Vector3(cos(a1) * 0.62, 2.3 + sin(a1) * 0.62, 0), 0.075, 0.075, 6, BRASS))
	_part(root, "ss_sun", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 2.3, 0), Vector3.ONE * 0.36, Color(1.0, 0.86, 0.5), EMBER, 6, 10)
		for k in 8:
			var a := TAU * k / 8.0
			l.prism(Vector3(cos(a) * 0.3, 2.3 + sin(a) * 0.3, 0), Vector3(cos(a) * 0.54, 2.3 + sin(a) * 0.54, 0), 0.07, 0.0, 4, EMBER.lightened(0.3)), "glow")
	for s: float in [-1.0, 1.0]: # its lids, over and under
		var lid := BigRig.pivot(root, Vector3(0, 2.3, 0), "LidT" if s > 0.0 else "LidB")
		_part(lid, "ss_lid", func(l: LowPoly) -> void:
			for k in 7:
				for j in 4:
					var q: Array[Vector3] = []
					for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var a := PI * (k + o.x) / 7.0
						var t := PI * 0.5 * (j + o.y) / 4.0
						q.append(Vector3(cos(a) * cos(t), sin(t), sin(a) * cos(t)) * 0.56) # (half a dome over it; both halves of it, front and back, are one lid)
					for back: float in [1.0, -1.0]:
						var f := Basis.from_scale(Vector3(1, 1, back))
						l._tri(f * q[0], f * q[1], f * q[2], Vector3.ZERO, IRON_PALE.darkened(0.12 * ((k + j) % 2)))
						l._tri(f * q[0], f * q[2], f * q[3], Vector3.ZERO, IRON_PALE.darkened(0.12 * ((k + j) % 2)))
			for k in 12:
				var a := TAU * k / 12.0
				l.prism(Vector3(cos(a), 0, sin(a)) * 0.57, Vector3(cos(a + TAU / 12.0), 0, sin(a + TAU / 12.0)) * 0.57, 0.035, 0.035, 4, BRASS))


# --- The Lidkeeper -----------------------------------------------------------------------------------------

static func _keeper(root: Node3D) -> void:
	BigRig.build(root, KEEPER)
	_part(BigRig.at(root, "hips"), "lk_hips", func(l: LowPoly) -> void:
		_pot(l, [[-0.3, 0.34, IRON], [0.06, 0.74, IRON_PALE], [0.24, 0.8, BRASS], [0.42, 0.7, BRASS_DARK]], IRON, Vector3.ZERO, 12, 0.86)
		for k in 11: # plates of the old lid, hung for a skirt
			var a := TAU * k / 11.0
			var d := Vector3(sin(a), 0, cos(a) * 0.86)
			for j in 3:
				l.turned_box(d * (0.84 + j * 0.1) + Vector3.DOWN * (0.05 + j * 0.42), Vector3(0.5, 0.5, 0.05), TILE.darkened(0.35 - 0.07 * ((k + j) % 3)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.2))
				l.turned_box(d * (0.88 + j * 0.1) + Vector3.DOWN * (0.27 + j * 0.42), Vector3(0.5, 0.05, 0.07), BRASS_DARK, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.2)))
	_part(BigRig.at(root, "chest"), "lk_chest", func(l: LowPoly) -> void:
		_pot(l, [[-0.3, 0.5, IRON], [0.0, 0.72, CLAY_DARK], [0.5, 0.98, CLAY], [1.0, 1.06, CLAY], [1.36, 0.84, CLAY_DARK], [1.56, 0.42, BRASS]], CLAY, Vector3.ZERO, 14, 0.82)
		_glaze(l, 0.98, 1.07, 22, 0.2, 0.82)
		for k in 6: # ribs of brass over the jar, and between them the light of it
			var a := -1.25 + k * 0.5
			var p: Array = []
			for j in 6:
				var y := -0.1 + j * 0.3
				var r: float = [0.7, 0.92, 1.06, 1.12, 1.02, 0.72][j]
				p.append(Vector3(sin(a) * r, y, cos(a) * r * 0.84 + 0.03))
			for j in 5:
				l.prism(p[j], p[j + 1], 0.06, 0.06, 5, BRASS.darkened(0.12 * (j % 2))))
	_part(BigRig.at(root, "chest"), "lk_ember", func(l: LowPoly) -> void:
		for k in 5:
			var a := -1.0 + k * 0.5
			l.prism(Vector3(sin(a) * 1.0, 0.34, cos(a) * 0.86), Vector3(sin(a) * 1.05, 0.86, cos(a) * 0.9), 0.05, 0.09, 4, EMBER)
			l.prism(Vector3(sin(a) * 1.05, 0.86, cos(a) * 0.9), Vector3(sin(a) * 0.96, 1.24, cos(a) * 0.82), 0.09, 0.02, 4, EMBER.lightened(0.2)), "glow")
	# On its back, half of an eyelid: plates on ribs, a mantle that opens as it strikes (EndinsModels.animate).
	for s: float in [-1.0, 1.0]:
		var wing := BigRig.pivot(BigRig.at(root, "chest"), Vector3(s * 0.3, 0.9, -0.75), "Mantle" + ("L" if s > 0.0 else "R"))
		_part(wing, "lk_mantle%d" % int(s), func(l: LowPoly) -> void:
			for i in 5:
				for j in 5:
					var q: Array[Vector3] = []
					for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var a := lerpf(0.0, 1.45, (i + o.x) / 5.0)
						var t := lerpf(1.25, -1.05, (j + o.y) / 5.0)
						q.append(Vector3(s * sin(a) * cos(t) * 2.1, sin(t) * 2.5, -cos(a) * cos(t) * 1.1 + 0.55))
					var tone := TILE.darkened(0.28).lerp(IRON_PALE, 0.35 * ((i * 3 + j * 2) % 4) / 3.0) # enamelled as the night it brings
					l._tri(q[0], q[1], q[2], Vector3(0, 0, 3), tone)
					l._tri(q[0], q[2], q[3], Vector3(0, 0, 3), tone)
					l._tri(q[0], q[1], q[2], Vector3(0, 0, -9), tone.darkened(0.3))
					l._tri(q[0], q[2], q[3], Vector3(0, 0, -9), tone.darkened(0.3))
				var last := Vector3.INF
				for j in 6:
					var a := lerpf(0.0, 1.45, (i + 1.0) / 5.0)
					var t := lerpf(1.25, -1.05, j / 5.0)
					var p := Vector3(s * sin(a) * cos(t) * 2.13, sin(t) * 2.53, -cos(a) * cos(t) * 1.13 + 0.55)
					if last != Vector3.INF:
						l.prism(last, p, 0.055, 0.055, 5, BRASS.darkened(0.1 * (i % 2)))
					last = p
				if i > 0: # its lashes
					var a := lerpf(0.0, 1.45, (i + 0.5) / 5.0)
					l.prism(Vector3(s * sin(a) * cos(1.25) * 2.1, sin(1.25) * 2.5, -cos(a) * cos(1.25) * 1.1 + 0.55), Vector3(s * sin(a) * 1.3, 3.5, -cos(a) * 0.5 - 0.1), 0.06, 0.0, 5, BRASS))
		# Along its edge, the line of light that goes round the land with it.
		_part(wing, "lk_dusk%d" % int(s), func(l: LowPoly) -> void:
			var last := Vector3.INF
			for j in 9:
				var t := lerpf(1.25, -1.05, j / 8.0)
				var p := Vector3(s * sin(1.47) * cos(t) * 2.17, sin(t) * 2.56, -cos(1.47) * cos(t) * 1.13 + 0.56)
				if last != Vector3.INF:
					l.prism(last, p, 0.05, 0.05, 4, EMBER.lightened(0.15))
				last = p, "glow")
	_part(BigRig.at(root, "head"), "lk_head", func(l: LowPoly) -> void:
		_pot(l, [[-0.3, 0.3, IRON], [-0.1, 0.36, BRASS], [0.0, 0.34, IRON]], IRON)
		l.ovoid(Vector3(0, 0.44, -0.06), Vector3(0.6, 0.6, 0.54), IRON_PALE, IRON, 7, 12)
		for k in 16: # the socket
			var a0 := TAU * k / 16.0
			var a1 := TAU * (k + 1) / 16.0
			l.prism(Vector3(cos(a0) * 0.45, 0.46 + sin(a0) * 0.45, 0.36), Vector3(cos(a1) * 0.45, 0.46 + sin(a1) * 0.45, 0.36), 0.08, 0.08, 6, BRASS)
		for k in 9: # a crown of lashes
			var a := PI * (k + 0.5) / 9.0
			l.prism(Vector3(cos(a) * 0.5, 0.52 + sin(a) * 0.46, 0.2), Vector3(cos(a) * 1.02, 0.66 + sin(a) * 1.05, 0.42), 0.06, 0.0, 5, BRASS.lightened(0.05 * (k % 2))))
	_part(BigRig.at(root, "head"), "lk_eye", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.46, 0.2), Vector3(0.4, 0.4, 0.34), Color(1.0, 0.86, 0.5), EMBER, 7, 12)
		l.ovoid(Vector3(0, 0.46, 0.5), Vector3(0.12, 0.2, 0.06), Color(0.35, 0.05, 0.02), Color(0.2, 0.02, 0.0), 5, 8), "glow")
	var lid := BigRig.pivot(BigRig.at(root, "head"), Vector3(0, 0.46, 0.18), "Lid")
	_part(lid, "lk_lid", func(l: LowPoly) -> void:
		for i in 8:
			for j in 4:
				var q: Array[Vector3] = []
				for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					var a := PI * (i + o.x) / 8.0
					var t := PI * 0.5 * (j + o.y) / 4.0
					q.append(Vector3(cos(a), sin(a) * sin(t), sin(a) * cos(t)) * 0.45)
				l._tri(q[0], q[1], q[2], Vector3.ZERO, IRON_PALE.darkened(0.14 * ((i + j) % 2)))
				l._tri(q[0], q[2], q[3], Vector3.ZERO, IRON_PALE.darkened(0.14 * ((i + j) % 2)))
			l.prism(Vector3(cos(PI * i / 8.0), 0, sin(PI * i / 8.0)) * 0.46, Vector3(cos(PI * (i + 1) / 8.0), 0, sin(PI * (i + 1) / 8.0)) * 0.46, 0.035, 0.035, 4, BRASS))
	_limbs(root, "lk", 2.35, CLAY_DARK)
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "lk_plate", func(l: LowPoly) -> void:
			for k in 3:
				l.ovoid(Vector3(0, 0.12 - k * 0.2, 0), Vector3(0.62 - k * 0.07, 0.24, 0.62 - k * 0.07), IRON_PALE.darkened(0.1 * k), IRON, 3, 10)
			for k in 3:
				l.prism(Vector3(0, 0.26, (k - 1) * 0.26), Vector3(0, 0.62, (k - 1) * 0.36), 0.07, 0.0, 5, BRASS))
	_part(BigRig.at(root, "hand_r"), "lk_lash", func(l: LowPoly) -> void:
		# A lash of the great eyelid, torn off: its pole, and its edge.
		l.prism(Vector3(0, -0.2, -2.4), Vector3(0, -0.2, 2.6), 0.1, 0.085, 7, IRON)
		for k in 6:
			l.prism(Vector3(0, -0.2, -2.0 + k * 0.8), Vector3(0, -0.2, -1.88 + k * 0.8), 0.14, 0.14, 8, BRASS_DARK)
		var p := MapAstra.bend(Vector3(0, -0.5, 2.3), Vector3(0, -0.2, 4.6), Vector3(0, 1.5, 4.0), 9)
		_blade(l, p, 0.5, 0.09, BRASS))
	_part(BigRig.at(root, "hand_l"), "lk_chain", func(l: LowPoly) -> void:
		for k in 6:
			var y := -0.24 - k * 0.26
			for s: float in [-1.0, 1.0]:
				var side := Vector3(s * 0.07, 0, 0) if k % 2 else Vector3(0, 0, s * 0.07)
				l.prism(Vector3(0, y, 0) + side, Vector3(0, y - 0.28, 0) + side, 0.035, 0.035, 5, IRON_PALE)
		l.ovoid(Vector3(0, -2.05, 0), Vector3(0.34, 0.36, 0.34), IRON, DARK, 5, 9)
		for k in 10:
			var a := k * 2.4
			var y := 1.0 - 2.0 * (k + 0.5) / 10.0
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			l.prism(Vector3(0, -2.05, 0) + d * 0.3, Vector3(0, -2.05, 0) + d * 0.54, 0.07, 0.0, 5, BRASS))


# --- Moving ------------------------------------------------------------------------------------------------

## Asleep ("m_sink") one stands as it was caught, in stone. One that was never seen awake stands as it was set down.
static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	var warning := z.is_warning()
	var speed := moving if moving > 0.05 else 0.0
	var asleep := state == "m_sink" and z.model_id != "sun_stone"
	if asleep != z.stone:
		if asleep and not root.has_meta("awake"): # set down as it stood on its plinth
			for n in 12:
				_pose(z, root, "", false, 1.0, 0.7 + float(z.net_id % 7) * 0.4, 0.0, 0.12)
		z.be_stone(asleep)
	if asleep:
		return
	root.set_meta("awake", true)
	_pose(z, root, state, warning, act_t, t, speed, delta)


static func _pose(z: Zombie, root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	match z.model_id:
		"sleeper", "lampbearer", "reaper", "lidkeeper":
			BigRig.pose(root, state, warning, act_t, t, speed, delta)
			if z.model_id == "lampbearer":
				var lamp := root.get_node("Hips/Chest/ArmR/Fore/Hand/Lamp") as Node3D
				var plumb := root.global_basis.orthonormalized() * Basis(Vector3.RIGHT, sin(t * 1.7) * 0.12 + speed * 0.05) * Basis(Vector3.BACK, sin(t * 1.3) * 0.1)
				if root.is_inside_tree():
					lamp.global_basis = plumb.scaled(root.global_basis.get_scale())
				if state in ["", "m_roar"]: # the crook is held up before it
					AstraModels._ease(BigRig.at(root, "arm_r"), Vector3(-0.95, 0.15, -0.1), minf(1.0, delta * 9.0))
					AstraModels._ease(BigRig.at(root, "fore_r"), Vector3(-1.05, 0, 0), minf(1.0, delta * 9.0))
			elif z.model_id == "reaper" and state == "m_charge": # turning like a flail, both arms out
				(root.get_node("Hips") as Node3D).rotation.y += act_t * 15.0
				AstraModels._ease(BigRig.at(root, "arm_l"), Vector3(-0.2, 0, 1.45), minf(1.0, delta * 14.0))
				AstraModels._ease(BigRig.at(root, "arm_r"), Vector3(-0.2, 0, -1.45), minf(1.0, delta * 14.0))
			elif z.model_id == "lidkeeper":
				_pose_keeper(root, state, warning, t, delta)
		"millstone":
			BigRig.pose(root, "" if state == "m_charge" else state, warning, act_t, t, speed, delta)
			var wheel := root.get_node("Wheel") as Node3D
			var axle := root.get_node("Axle") as Node3D
			var high := 0.0
			if state == "m_slam":
				high = 2.6 * smoothstep(0.0, 0.6, act_t) if warning else 0.0
			var k := minf(1.0, delta * (20.0 if state == "m_slam" and not warning else 7.0))
			wheel.position = wheel.position.lerp(Vector3(0, WHEEL_R + high, 1.5 - high * 0.3), k)
			axle.position = wheel.position
			axle.rotation.x = lerpf(axle.rotation.x, -high * 0.45, k)
			wheel.rotation.x = fposmod(wheel.rotation.x + speed / WHEEL_R * delta + (6.0 * delta if state == "m_charge" and warning else 0.0), TAU)
			if state != "m_slam": # its hands on the shafts
				var push := 0.35 if state == "m_charge" else 0.0
				for side: String in ["l", "r"]:
					AstraModels._ease(BigRig.at(root, "arm_" + side), Vector3(-0.72 - push * 0.5, 0, 0.12 if side == "l" else -0.12), minf(1.0, delta * 10.0))
					AstraModels._ease(BigRig.at(root, "fore_" + side), Vector3(-0.45 + push * 0.4, 0, 0), minf(1.0, delta * 10.0))
				AstraModels._ease(BigRig.at(root, "chest"), Vector3(0.12 + push, sin(t * 1.1) * 0.03, 0), minf(1.0, delta * 8.0))
		"roof_runner":
			QuadRig.pose(root, state, warning, act_t, t, speed, delta)
		"rice_heron":
			for n in root.get_children():
				if n is BirdRig:
					(n as BirdRig).drive(z, delta)
		"sun_stone":
			var shut := 1.0 if state == "m_sink" else 0.0
			for s: float in [-1.0, 1.0]:
				var lid := root.get_node("LidT" if s > 0.0 else "LidB") as Node3D
				lid.rotation.x = lerp_angle(lid.rotation.x, (0.0 if s > 0.0 else PI) + (1.0 - shut) * 0.0, minf(1.0, delta * 3.0))
				lid.position.y = lerpf(lid.position.y, 2.3 + s * (1.0 - shut) * 0.62, minf(1.0, delta * 3.0))
				lid.scale = lid.scale.lerp(Vector3.ONE * lerpf(0.6, 1.0, shut), minf(1.0, delta * 3.0))


static func _pose_keeper(root: Node3D, state: String, warning: bool, t: float, delta: float) -> void:
	var open := 0.2 + sin(t * 0.8) * 0.05
	var eye := 0.45 + 0.1 * sin(t * 0.9)
	if warning:
		open = 0.75
		eye = 1.0
	if state == "m_roar":
		open = 1.15
		eye = 1.2 if warning else 0.0
	elif state == "m_charge":
		open = -0.15
	if fposmod(t, 5.3) < 0.14 and not warning:
		eye = 0.0 # it blinks
	for s: float in [-1.0, 1.0]:
		AstraModels._ease(root.get_node("Hips/Chest/Mantle" + ("L" if s > 0.0 else "R")) as Node3D, Vector3(-0.05, s * open, s * open * 0.3), minf(1.0, delta * 5.0))
	var lid := root.get_node("Hips/Chest/Head/Lid") as Node3D
	lid.rotation.x = lerpf(lid.rotation.x, lerpf(0.95, -0.72, clampf(eye, 0.0, 1.2)), minf(1.0, delta * 14.0))


# --- The end of them ---------------------------------------------------------------------------------------

static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(z: Zombie, root: Node3D) -> void:
	z.stone = false
	if z.model_id == "lidkeeper":
		root.set_meta("side", 1.0 if randf() < 0.5 else -1.0)
		return
	AstraModels.break_up(z, root, 2.0 if z.model_id == "millstone" else 1.5 if z.model_id == "sun_stone" else 1.0)


## They go to pieces, as pots do. The Lidkeeper goes down on its knees first: its eye opens as wide as it goes, and only
## then does the jar give.
static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	if z.model_id == "lidkeeper":
		if k < 3.2:
			BigRig.pose(root, "m_kneel", false, 1.0, z.world.now, 0.0, delta)
			_pose_keeper(root, "m_roar", true, z.world.now, delta)
			return
		if not root.has_meta("landed"):
			root.set_meta("landed", true)
			z.world.fx_dust(z.position, 4.0)
			z.world.sfx_at("clay_break", z.position, 8.0)
			AstraModels.break_up(z, root, 3.0)
	AstraModels.pieces_fall(z, root, k, delta, death_time(z.model_id), "clay_tick")


static func restore(root: Node3D) -> void:
	for key: StringName in [&"awake", &"rang", &"landed"]:
		if root.has_meta(key):
			root.remove_meta(key)
	if root.has_meta("quad"):
		QuadRig.restore(root)
	elif root.has_meta("dims"):
		BigRig.restore(root)
	if root.has_node("Wheel"):
		(root.get_node("Wheel") as Node3D).position = Vector3(0, WHEEL_R, 1.5)
		(root.get_node("Axle") as Node3D).position = Vector3(0, WHEEL_R, 1.5)
	for n in root.get_children():
		if n is BirdRig:
			(n as BirdRig).restart()


# --- As a statue -------------------------------------------------------------------------------------------

## One of them as it stands on its plinth, all in one mesh of stone: for those nobody is near (EndinsStatues).
static func statue(id: String) -> Mesh:
	if _statues.has(id):
		return _statues[id]
	var root := build(id)
	if root.has_meta("quad"):
		for n in 20:
			QuadRig.pose(root, "", false, 1.0, 1.4, 0.0, 0.12)
	elif root.has_meta("dims"):
		for n in 20:
			BigRig.pose(root, "", false, 1.0, 1.4, 0.0, 0.12)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_gather(root, Transform3D.IDENTITY, st)
	root.free()
	_statues[id] = st.commit()
	return _statues[id]


static func _gather(node: Node, at: Transform3D, st: SurfaceTool) -> void:
	for c in node.get_children():
		if not c is Node3D:
			continue
		var xf := at * (c as Node3D).transform
		if c is MeshInstance3D and (c as MeshInstance3D).mesh and (c as MeshInstance3D).visible:
			var arrays := (c as MeshInstance3D).mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var order: Variant = arrays[Mesh.ARRAY_INDEX]
			for i in (order.size() if order else points.size()):
				var v: int = order[i] if order else i
				st.set_color(tones[v] if not tones.is_empty() else Color.WHITE)
				st.set_normal((xf.basis * normals[v]).normalized())
				st.add_vertex(xf * points[v])
		_gather(c, xf, st)
