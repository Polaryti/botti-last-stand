class_name FerralModels
extends RefCounted
## The Ferrals (docs/TORNADA.md): a nation of many beasts, each with its trade, who never had magic and are proud of it.
## Fur, leather, iron and black powder; everything they carry is loud. All on pivots, facing +Z. What they do is
## FerralMind. They stand on two feet (BigRig) but for the Otter, who rides, the Rook, who flies, and the Land-Crawler.
##   hyena_grenadier  spotted, stooped, a mane like a brush and a belt of bombs
##   boar_bulwark     as wide as a door, and carries one: a shield of boiler plate that lets off steam
##   hare_marksman    long ears, long rifle, one eye behind a glass
##   badger_engineer  a striped face under a welder's mask, and a workshop on its back
##   weasel_sapper    small, quick, and a keg alight on its back
##   ox_breacher      a ram of iron on its brow, for walls and gates
##   otter_rider      on a motor of two wheels
##   iron_rook        a crow in goggles with a bomb in its claws
##   ferral_gun       what the badgers put up      ferral_pylon  a damper: magic goes out round it
##   land_crawler     a tank, and who drives it    quartermistress  a she-bear with a cannon for an arm
##   overture_boiler  what feeds the train         marshal_karrag   an old rhinoceros in a suit of steam

const KINDS := ["hyena_grenadier", "boar_bulwark", "hare_marksman", "badger_engineer", "weasel_sapper", "ox_breacher", "otter_rider", "iron_rook",
	"ferral_gun", "ferral_pylon", "land_crawler", "quartermistress", "overture_boiler", "marshal_karrag"]
const DEATH_TIMES := {"hyena_grenadier": 2.4, "boar_bulwark": 2.6, "hare_marksman": 2.3, "badger_engineer": 2.3, "weasel_sapper": 1.9, "ox_breacher": 3.0, "otter_rider": 2.4, "iron_rook": 1.8,
	"ferral_gun": 2.0, "ferral_pylon": 2.6, "land_crawler": 4.4, "quartermistress": 4.0, "overture_boiler": 3.0, "marshal_karrag": 7.0}
const MACHINES := ["ferral_gun", "ferral_pylon", "land_crawler", "overture_boiler"]

const IRON := Color(0.2, 0.195, 0.21)
const IRON_PALE := Color(0.36, 0.35, 0.37)
const COAL := Color(0.09, 0.085, 0.09)
const RUST := Color(0.42, 0.21, 0.11)
const BRASS := Color(0.82, 0.57, 0.22)
const BRASS_DARK := Color(0.46, 0.3, 0.12)
const LEATHER := Color(0.32, 0.18, 0.1)
const LEATHER_DARK := Color(0.19, 0.11, 0.07)
const CLOTH := Color(0.5, 0.09, 0.065) # the red they all wear somewhere
const CLOTH_DARK := Color(0.3, 0.055, 0.045)
const BONE := Color(0.88, 0.82, 0.68)
const FIRE := Color(1.0, 0.5, 0.16)
const EYE := Color(1.0, 0.78, 0.25)
const NOSE := Color(0.07, 0.05, 0.05)
const WOOD := Color(0.36, 0.22, 0.13)

const HYENA := {"hip": 0.98, "thigh": 0.5, "shank": 0.48, "stance": 0.19, "chest": 0.24, "head": 0.62, "head_on": 0.26, "shoulder": Vector2(0.36, 0.42), "upper": 0.42, "fore": 0.42, "weight": 1.0}
const BOAR := {"hip": 0.96, "thigh": 0.48, "shank": 0.48, "stance": 0.27, "chest": 0.3, "head": 0.72, "head_on": 0.3, "shoulder": Vector2(0.56, 0.5), "upper": 0.46, "fore": 0.44, "weight": 1.8}
const HARE := {"hip": 1.1, "thigh": 0.6, "shank": 0.52, "stance": 0.16, "chest": 0.22, "head": 0.62, "head_on": 0.06, "shoulder": Vector2(0.28, 0.44), "upper": 0.42, "fore": 0.42, "weight": 0.9}
const BADGER := {"hip": 0.74, "thigh": 0.38, "shank": 0.36, "stance": 0.21, "chest": 0.24, "head": 0.56, "head_on": 0.16, "shoulder": Vector2(0.4, 0.4), "upper": 0.38, "fore": 0.38, "weight": 1.1}
const WEASEL := {"hip": 0.62, "thigh": 0.32, "shank": 0.3, "stance": 0.12, "chest": 0.22, "head": 0.52, "head_on": 0.14, "shoulder": Vector2(0.21, 0.36), "upper": 0.3, "fore": 0.3, "weight": 0.7}
const OX := {"hip": 1.38, "thigh": 0.7, "shank": 0.68, "stance": 0.38, "chest": 0.42, "head": 0.86, "head_on": 0.5, "shoulder": Vector2(0.86, 0.66), "upper": 0.66, "fore": 0.62, "weight": 2.3}
const BEAR := {"hip": 1.62, "thigh": 0.82, "shank": 0.8, "stance": 0.5, "chest": 0.5, "head": 1.36, "head_on": 0.4, "shoulder": Vector2(1.04, 1.0), "upper": 0.84, "fore": 0.8, "weight": 2.6}
const RHINO := {"hip": 2.2, "thigh": 1.1, "shank": 1.1, "stance": 0.68, "chest": 0.74, "head": 1.62, "head_on": 0.82, "shoulder": Vector2(1.46, 1.2), "upper": 1.12, "fore": 1.08, "weight": 3.2}


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	return GelmarModels._part(parent, "fer_" + key, build, look, at)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"hyena_grenadier": _hyena(root)
		"boar_bulwark": _boar(root)
		"hare_marksman": _hare(root)
		"badger_engineer": _badger(root)
		"weasel_sapper": _weasel(root)
		"ox_breacher": _ox(root)
		"otter_rider": _otter(root)
		"iron_rook": _rook(root)
		"ferral_gun": _gun(root)
		"ferral_pylon": _pylon(root)
		"land_crawler": _crawler(root)
		"quartermistress": _bear(root)
		"overture_boiler": _boiler(root)
		"marshal_karrag": _rhino(root)
	return root


# --- What they all have --------------------------------------------------------------------------------------------------

## Fur that stands out along a line: tufts, each a little its own way.
static func _tufts(l: LowPoly, from: Vector3, to: Vector3, count: int, long: float, way: Vector3, col: Color, thick := 0.05) -> void:
	for k in count:
		var f := (k + 0.5) / count
		var p := from.lerp(to, f)
		var side := (to - from).normalized().cross(way).normalized() * sin(k * 2.3) * 0.35
		l.prism(p - way * long * 0.15, p + (way + side).normalized() * long * (0.8 + 0.3 * float((k * 7) % 5) / 4.0), thick, 0.004, 4, col.darkened(0.12 * (k % 2)))


## Limbs of fur over muscle: sleeves to the elbow, straps, and a paw with claws, or a hoof.
static func _limbs(root: Node3D, key: String, thick: float, fur: Color, under: Color, sleeve: Color, hoof := false) -> void:
	var d: Dictionary = root.get_meta("dims")
	var up: float = d["upper"]
	var fo: float = d["fore"]
	var th: float = d["thigh"]
	var sh: float = d["shank"]
	for side: String in ["l", "r"]:
		var s := 1.0 if side == "l" else -1.0
		_part(BigRig.at(root, "arm_" + side), key + "_arm" + side, func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.02, 0) * thick, Vector3(0.2, 0.2, 0.19) * thick, sleeve, sleeve.darkened(0.35), 5, 9)
			l.prism(Vector3(0, 0.02, 0), Vector3(0, -up * 0.72, 0), 0.17 * thick, 0.13 * thick, 9, sleeve)
			l.prism(Vector3(0, -up * 0.66, 0), Vector3(0, -up * 0.78, 0), 0.155 * thick, 0.155 * thick, 9, LEATHER_DARK)
			l.prism(Vector3(0, -up * 0.72, 0), Vector3(0, -up, 0), 0.12 * thick, 0.1 * thick, 8, fur)
			l.turned_box(Vector3(s * 0.15, 0.1, 0) * thick, Vector3(0.24, 0.06, 0.34) * thick, IRON, Basis(Vector3.BACK, s * -0.5)) # a plate on the shoulder
			for q: float in [-0.1, 0.1]:
				l.box(Vector3(s * 0.2, 0.12, q) * thick, Vector3.ONE * 0.045 * thick, BRASS))
		_part(BigRig.at(root, "fore_" + side), key + "_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -fo * 0.3, 0.01), Vector3(0.135 * thick, fo * 0.42, 0.13 * thick), fur, under, 5, 8)
			l.prism(Vector3(0, -fo * 0.52, 0), Vector3(0, -fo * 0.92, 0), 0.115 * thick, 0.1 * thick, 8, LEATHER)
			for q in 3:
				l.prism(Vector3(0, -fo * (0.58 + q * 0.13), 0), Vector3(0, -fo * (0.61 + q * 0.13), 0), 0.122 * thick, 0.12 * thick, 8, BRASS_DARK if q == 1 else LEATHER_DARK)
			_tufts(l, Vector3(0, -fo * 0.12, -0.1 * thick), Vector3(0, -fo * 0.48, -0.11 * thick), 4, 0.16 * thick, Vector3(0, -0.8, -0.6), fur, 0.045 * thick))
		_part(BigRig.at(root, "hand_" + side), key + "_hand", func(l: LowPoly) -> void:
			l.box(Vector3(0, -0.06, 0.01) * thick, Vector3(0.15, 0.17, 0.19) * thick, under)
			for k in 3:
				var z := (k - 1) * 0.07
				l.prism(Vector3(0.02, -0.13, z) * thick, Vector3(-0.02, -0.24, z + 0.02) * thick, 0.038 * thick, 0.03 * thick, 5, fur)
				l.prism(Vector3(-0.02, -0.23, z + 0.02) * thick, Vector3(-0.055, -0.31, z + 0.03) * thick, 0.024 * thick, 0.003, 4, BONE.darkened(0.2))
			l.prism(Vector3(0, -0.05, 0.1) * thick, Vector3(-0.02, -0.16, 0.17) * thick, 0.036 * thick, 0.026 * thick, 5, fur))
		_part(BigRig.at(root, "thigh_" + side), key + "_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -th * 0.34, 0.0), Vector3(0.2 * thick, th * 0.5, 0.21 * thick), LEATHER_DARK.lightened(0.05), LEATHER_DARK, 5, 9)
			l.prism(Vector3(0, -th * 0.6, 0), Vector3(0, -th, 0), 0.15 * thick, 0.11 * thick, 8, LEATHER_DARK.lightened(0.05))
			l.box(Vector3(s * 0.17 * thick, -th * 0.4, 0.02), Vector3(0.08, 0.22, 0.2) * thick, LEATHER))
		_part(BigRig.at(root, "shank_" + side), key + "_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0.03 * thick), Vector3.ONE * 0.115 * thick, IRON_PALE, IRON, 4, 7) # a cap on the knee
			l.prism(Vector3(0, 0, 0), Vector3(0, -sh * 0.96, 0), 0.115 * thick, 0.075 * thick, 8, fur)
			_tufts(l, Vector3(0, -sh * 0.12, -0.08 * thick), Vector3(0, -sh * 0.6, -0.08 * thick), 5, 0.15 * thick, Vector3(0, -0.85, -0.5), fur, 0.045 * thick)
			for q in 3:
				l.prism(Vector3(0, -sh * (0.62 + q * 0.12), 0), Vector3(0, -sh * (0.67 + q * 0.12), 0), 0.1 * thick, 0.098 * thick, 7, CLOTH if q % 2 == 0 else CLOTH_DARK))
		_part(BigRig.at(root, "foot_" + side), key + "_foot", func(l: LowPoly) -> void:
			if hoof:
				l.prism(Vector3(0, 0.08, 0.03) * thick, Vector3(0, -0.05, 0.05) * thick, 0.1 * thick, 0.15 * thick, 8, COAL)
				l.box(Vector3(0, -0.02, 0.17) * thick, Vector3(0.02, 0.1, 0.1) * thick, BONE.darkened(0.5))
				l.prism(Vector3(0, -0.02, 0.05) * thick, Vector3(0, -0.055, 0.05) * thick, 0.16 * thick, 0.16 * thick, 8, IRON_PALE)
			else:
				l.ovoid(Vector3(0, 0.01, 0.08) * thick, Vector3(0.11, 0.075, 0.2) * thick, fur, under, 4, 8)
				for k in 3:
					l.ovoid(Vector3((k - 1) * 0.07, -0.01, 0.24) * thick, Vector3(0.045, 0.045, 0.07) * thick, fur, under, 3, 6)
					l.prism(Vector3((k - 1) * 0.07, 0.0, 0.28) * thick, Vector3((k - 1) * 0.075, -0.04, 0.37) * thick, 0.022 * thick, 0.003, 4, BONE.darkened(0.3)))


## Hips under a belt with what a soldier carries, and the ends of a red sash.
static func _hips(root: Node3D, key: String, w: float, fur: Color) -> void:
	_part(BigRig.at(root, "hips"), key + "_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0), Vector3(0.24, 0.2, 0.2) * w, LEATHER_DARK.lightened(0.05), LEATHER_DARK, 5, 10)
		l.prism(Vector3(0, 0.08, 0) * w, Vector3(0, 0.18, 0) * w, 0.25 * w, 0.24 * w, 10, LEATHER)
		l.box(Vector3(0, 0.13, 0.24) * w, Vector3(0.13, 0.12, 0.04) * w, BRASS)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 0.2, 0.08, 0.13) * w, Vector3(0.11, 0.13, 0.09) * w, LEATHER, Vector3(0, s * 40.0, 0))
			l.box(Vector3(s * 0.2, 0.13, 0.17) * w, Vector3(0.12, 0.04, 0.1) * w, LEATHER_DARK, Vector3(0, s * 40.0, 0))
		for k in 2: # the sash
			l.turned_box(Vector3(0.05 - k * 0.12, -0.2, 0.2 - k * 0.38) * w, Vector3(0.17, 0.5, 0.03) * w, CLOTH if k == 0 else CLOTH_DARK, Basis(Vector3.RIGHT, -0.12 + k * 0.3) * Basis(Vector3.BACK, 0.06 - k * 0.1)))


static func _tail(root: Node3D, key: String, at: Vector3, points: Array, thick: float, col: Color, tip: Color, brush := false) -> void:
	var tail := BigRig.pivot(BigRig.at(root, "hips"), at, "Tail")
	_part(tail, key + "_tail", func(l: LowPoly) -> void:
		var n := points.size() - 1
		for k in n:
			var f := float(k) / n
			var a := thick * (1.0 - f * 0.6) if not brush else thick * (0.6 + 0.9 * sin(f * PI))
			var c := thick * (1.0 - (f + 1.0 / n) * 0.6) if not brush else thick * (0.6 + 0.9 * sin((f + 1.0 / n) * PI))
			l.prism(points[k], points[k + 1], a, maxf(0.01, c), 7, col.lerp(tip, smoothstep(0.5, 1.0, f)))
		if not brush:
			_tufts(l, points[n - 1], points[n], 4, thick * 2.6, ((points[n] as Vector3) - (points[n - 1] as Vector3)).normalized(), tip, thick * 0.6))


static func _eyes(root: Node3D, key: String, at: Vector3, s: float, wide: float, col := EYE) -> void:
	_part(BigRig.at(root, "head"), key + "_eyes", func(l: LowPoly) -> void:
		for e: float in [-1.0, 1.0]:
			l.ovoid(Vector3(e * wide, at.y, at.z), Vector3(0.036, 0.03, 0.03) * s, col.lightened(0.25), col, 3, 6), "glow")


## Goggles of brass on a strap, up on the brow or over the eyes.
static func _goggles(l: LowPoly, at: Vector3, s: float, wide: float, glass := Color(0.24, 0.1, 0.05)) -> void:
	for e: float in [-1.0, 1.0]:
		l.prism(at + Vector3(e * wide, 0, -0.03) * s, at + Vector3(e * wide, 0, 0.05) * s, 0.075 * s, 0.07 * s, 9, BRASS)
		l.prism(at + Vector3(e * wide, 0, 0.045) * s, at + Vector3(e * wide, 0, 0.06) * s, 0.055 * s, 0.05 * s, 9, glass)
	l.box(at + Vector3(0, 0, 0.0) * s, Vector3(wide * 1.2, 0.04, 0.04) * s, LEATHER_DARK)


# --- The Hyena -----------------------------------------------------------------------------------------------------------

static func _bomb(l: LowPoly, at: Vector3, s: float) -> void:
	l.ovoid(at, Vector3.ONE * 0.13 * s, IRON, COAL, 5, 8)
	l.prism(at + Vector3(0, 0.1, 0) * s, at + Vector3(0, 0.17, 0) * s, 0.045 * s, 0.045 * s, 6, BRASS)
	l.prism(at + Vector3(0, 0.17, 0) * s, at + Vector3(0.05, 0.27, 0) * s, 0.012 * s, 0.01 * s, 4, BONE.darkened(0.3))
	l.prism(at + Vector3(-0.131, 0, 0) * s, at + Vector3(0.131, 0, 0) * s, 0.05 * s, 0.05 * s, 6, CLOTH)


static func _hyena(root: Node3D) -> void:
	BigRig.build(root, HYENA)
	var fur := Color(0.6, 0.45, 0.28)
	var dark := Color(0.24, 0.16, 0.11)
	_hips(root, "hy", 1.0, fur)
	_part(BigRig.at(root, "chest"), "hy_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.2, 0.02), Vector3(0.32, 0.36, 0.27), fur, dark, 6, 11)
		l.ovoid(Vector3(0, 0.12, 0.13), Vector3(0.22, 0.28, 0.18), Color(0.72, 0.6, 0.42), fur, 5, 9)
		for k in 14: # spots
			var a := k * 2.4
			var y := 0.44 - k * 0.035
			var r := sqrt(maxf(0.05, 1.0 - pow((y - 0.2) / 0.36, 2.0)))
			if cos(a) < 0.35:
				l.ovoid(Vector3(sin(a) * 0.315 * r, y, 0.02 + cos(a) * 0.265 * r), Vector3(0.05, 0.045, 0.05), dark, dark, 3, 6)
		# A waistcoat of leather with its buttons, and across it the belt it takes its bombs from.
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.24, 0.2, 0.17), Vector3(0.2, 0.5, 0.05), LEATHER, Basis(Vector3.UP, s * 0.9) * Basis(Vector3.RIGHT, 0.08))
			for k in 3:
				l.box(Vector3(s * 0.15, 0.36 - k * 0.13, 0.27), Vector3.ONE * 0.035, BRASS)
		for k in 6:
			var f := k / 5.0
			l.turned_box(Vector3(lerpf(-0.27, 0.26, f), lerpf(0.5, 0.0, f), 0.2 + 0.1 * sin(f * PI)), Vector3(0.13, 0.13, 0.05), LEATHER_DARK, Basis(Vector3.BACK, -0.76))
		for k in 3:
			var f := 0.2 + k * 0.28
			_bomb(l, Vector3(lerpf(-0.27, 0.26, f), lerpf(0.5, 0.0, f) - 0.03, 0.34 + 0.05 * sin(f * PI)), 0.72)
		_tufts(l, Vector3(0, 0.56, -0.08), Vector3(0, 0.0, -0.27), 9, 0.26, Vector3(0, 0.55, -0.9), dark, 0.05)
		l.prism(Vector3(0, 0.44, 0.06), Vector3(0, 0.62, 0.22), 0.19, 0.15, 9, fur)
		l.prism(Vector3(0, 0.46, 0.07), Vector3(0, 0.55, 0.15), 0.23, 0.2, 9, CLOTH)) # a neckerchief
	_part(BigRig.at(root, "head"), "hy_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.08, 0.0), Vector3(0.17, 0.17, 0.19), fur, dark, 6, 10)
		l.prism(Vector3(0, 0.05, 0.1), Vector3(0, 0.0, 0.34), 0.12, 0.075, 8, dark)
		l.ovoid(Vector3(0, 0.035, 0.35), Vector3(0.05, 0.04, 0.04), NOSE, NOSE, 4, 7)
		l.box(Vector3(0, -0.075, 0.2), Vector3(0.13, 0.03, 0.22), dark, Vector3(14, 0, 0))
		for s: float in [-1.0, 1.0]:
			for k in 4:
				l.prism(Vector3(s * 0.055, -0.02, 0.2 + k * 0.035), Vector3(s * 0.055, -0.065, 0.2 + k * 0.035), 0.013, 0.002, 4, BONE)
			l.ovoid(Vector3(s * 0.15, 0.25, -0.03), Vector3(0.075, 0.1, 0.03), dark, dark, 4, 8) # round ears
			l.ovoid(Vector3(s * 0.15, 0.25, -0.005), Vector3(0.045, 0.065, 0.02), Color(0.6, 0.36, 0.3), dark, 4, 7)
			l.box(Vector3(s * 0.085, 0.155, 0.155), Vector3(0.1, 0.03, 0.04), dark, Vector3(0, 0, s * 18.0))
		_tufts(l, Vector3(0, 0.24, 0.08), Vector3(0, 0.1, -0.2), 7, 0.25, Vector3(0, 0.9, -0.35), dark, 0.045)
		_goggles(l, Vector3(0, 0.235, 0.1), 0.9, 0.085))
	_eyes(root, "hy", Vector3(0, 0.115, 0.165), 1.0, 0.085)
	_limbs(root, "hy", 0.92, fur, dark, LEATHER.lightened(0.05))
	_tail(root, "hy", Vector3(0, 0.08, -0.17), [Vector3.ZERO, Vector3(0, -0.12, -0.14), Vector3(0, -0.34, -0.2), Vector3(0, -0.5, -0.16)], 0.06, fur, dark)
	_part(BigRig.at(root, "hand_r"), "hy_bomb", func(l: LowPoly) -> void: _bomb(l, Vector3(0, -0.28, 0.06), 1.15))


# --- The Boar ------------------------------------------------------------------------------------------------------------

static func _boar(root: Node3D) -> void:
	BigRig.build(root, BOAR)
	var fur := Color(0.33, 0.235, 0.18)
	var dark := Color(0.17, 0.12, 0.1)
	_hips(root, "bo", 1.45, fur)
	_part(BigRig.at(root, "chest"), "bo_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.2, 0.0), Vector3(0.5, 0.44, 0.4), fur, dark, 6, 12)
		l.ovoid(Vector3(0, 0.02, 0.12), Vector3(0.44, 0.36, 0.36), LEATHER, LEATHER_DARK, 6, 11) # an apron over the belly
		for k in 3:
			l.prism(Vector3(0, -0.12 + k * 0.17, 0.0), Vector3(0, -0.06 + k * 0.17, 0.0), 0.47, 0.47, 14, IRON if k != 1 else BRASS_DARK)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.34, 0.5, -0.02), Vector3(0.4, 0.09, 0.5), IRON, Basis(Vector3.BACK, s * -0.32))
			for k in 3:
				l.prism(Vector3(s * (0.26 + k * 0.1), 0.56 - k * 0.03, -0.02), Vector3(s * (0.28 + k * 0.11), 0.72 - k * 0.04, -0.06), 0.045, 0.005, 5, IRON_PALE)
		_tufts(l, Vector3(0, 0.62, 0.0), Vector3(0, 0.1, -0.4), 10, 0.3, Vector3(0, 0.75, -0.75), dark, 0.06)
		# What makes its steam: a small boiler on its back.
		l.prism(Vector3(-0.2, 0.2, -0.46), Vector3(0.2, 0.2, -0.46), 0.17, 0.17, 10, RUST)
		for x: float in [-0.12, 0.12]:
			l.prism(Vector3(x, 0.34, -0.48), Vector3(x, 0.72, -0.52), 0.04, 0.05, 6, COAL)
			l.prism(Vector3(x - 0.02, 0.2, -0.46), Vector3(x + 0.02, 0.2, -0.46), 0.18, 0.18, 10, BRASS))
	_part(BigRig.at(root, "head"), "bo_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.0), Vector3(0.25, 0.24, 0.27), fur, dark, 6, 11)
		l.prism(Vector3(0, -0.03, 0.14), Vector3(0, -0.09, 0.44), 0.17, 0.115, 9, fur.lightened(0.05))
		l.prism(Vector3(0, -0.085, 0.42), Vector3(0, -0.095, 0.48), 0.135, 0.13, 10, Color(0.56, 0.33, 0.28))
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.05, -0.09, 0.478), Vector3(0.025, 0.035, 0.015), NOSE, NOSE, 3, 6)
			var p := MapAstra.bend(Vector3(s * 0.12, -0.14, 0.32), Vector3(s * 0.25, -0.17, 0.42), Vector3(s * 0.23, 0.1, 0.46), 4)
			for k in 4:
				l.prism(p[k], p[k + 1], 0.04 - k * 0.009, maxf(0.004, 0.031 - k * 0.009), 6, BONE)
			l.prism(Vector3(s * 0.17, 0.16, -0.04), Vector3(s * 0.31, 0.28, -0.08), 0.085, 0.01, 5, dark)
			l.box(Vector3(s * 0.12, 0.13, 0.2), Vector3(0.13, 0.04, 0.05), dark, Vector3(0, 0, s * 16.0))
		l.prism(Vector3(0, 0.12, -0.03), Vector3(0, 0.24, -0.05), 0.26, 0.17, 10, IRON) # a cap of iron
		l.prism(Vector3(0, 0.23, -0.05), Vector3(0, 0.38, -0.06), 0.05, 0.005, 6, IRON_PALE)
		l.prism(Vector3(0, 0.11, -0.03), Vector3(0, 0.14, -0.03), 0.275, 0.275, 10, BRASS_DARK)
		_tufts(l, Vector3(0, 0.1, -0.2), Vector3(0, -0.1, -0.24), 4, 0.24, Vector3(0, 0.3, -1.0), dark, 0.06))
	_eyes(root, "bo", Vector3(0, 0.07, 0.225), 1.0, 0.115)
	_limbs(root, "bo", 1.3, fur, dark, LEATHER_DARK.lightened(0.08), true)
	var shield := BigRig.pivot(BigRig.at(root, "chest"), Vector3(0.22, 0.16, 0.72), "Shield")
	_part(shield, "bo_shield", func(l: LowPoly) -> void:
		l.base = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, 0.3, -0.2)) # its face to +Z
		# A door off a boiler: plates, rivets, a wheel in the middle of it, and slits it lets its steam out by.
		var x := 0.2
		l.box(Vector3(x, -0.3, 0.0), Vector3(0.09, 1.7, 1.16), IRON)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(x + 0.03, -0.3, s * 0.5), Vector3(0.12, 1.74, 0.14), RUST)
			l.box(Vector3(x + 0.03, -0.3 + s * 0.78, 0), Vector3(0.12, 0.16, 1.16), RUST)
			for k in 6:
				l.box(Vector3(x + 0.1, -0.3 + (k - 2.5) * 0.28, s * 0.5), Vector3(0.05, 0.07, 0.07), BRASS)
		l.prism(Vector3(x + 0.04, -0.3, 0), Vector3(x + 0.16, -0.3, 0), 0.26, 0.22, 12, IRON_PALE)
		for k in 6:
			var a := TAU * k / 6.0
			l.prism(Vector3(x + 0.18, -0.3, 0), Vector3(x + 0.18, -0.3 + sin(a) * 0.24, cos(a) * 0.24), 0.022, 0.022, 4, BRASS)
			l.prism(Vector3(x + 0.18, -0.3 + sin(a) * 0.24, cos(a) * 0.24), Vector3(x + 0.18, -0.3 + sin(a + TAU / 6.0) * 0.24, cos(a + TAU / 6.0) * 0.24), 0.025, 0.025, 4, BRASS)
		for k in 3:
			l.box(Vector3(x + 0.05, 0.28 + k * 0.07, 0), Vector3(0.05, 0.03, 0.5), COAL))
	_part(BigRig.at(root, "hand_r"), "bo_maul", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.14, -0.3), Vector3(0, -0.14, 0.72), 0.04, 0.045, 6, WOOD)
		l.box(Vector3(0, -0.14, 0.78), Vector3(0.24, 0.46, 0.26), IRON)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(0, -0.14 + s * 0.23, 0.78), Vector3(0.28, 0.07, 0.3), RUST))


# --- The Hare ------------------------------------------------------------------------------------------------------------

static func _hare(root: Node3D) -> void:
	BigRig.build(root, HARE)
	var fur := Color(0.62, 0.52, 0.42)
	var dark := Color(0.34, 0.26, 0.21)
	_hips(root, "ha", 0.86, fur)
	_part(BigRig.at(root, "chest"), "ha_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.18, 0.0), Vector3(0.24, 0.34, 0.2), fur, dark, 6, 10)
		# A long coat, split behind, its collar up.
		l.prism(Vector3(0, -0.14, 0), Vector3(0, 0.44, 0), 0.26, 0.25, 10, CLOTH)
		l.box(Vector3(0, 0.16, 0.225), Vector3(0.12, 0.6, 0.06), LEATHER_DARK)
		for k in 4:
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * 0.09, 0.38 - k * 0.14, 0.25), Vector3.ONE * 0.034, BRASS)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.13, 0.5, 0.08), Vector3(0.17, 0.2, 0.05), CLOTH_DARK, Basis(Vector3.UP, s * 0.7) * Basis(Vector3.BACK, s * -0.25))
			l.turned_box(Vector3(s * 0.12, -0.44, -0.15), Vector3(0.23, 0.72, 0.03), CLOTH, Basis(Vector3.RIGHT, 0.16) * Basis(Vector3.UP, s * 0.35))
		for k in 5: # cartridges across it
			l.prism(Vector3(-0.16 + k * 0.075, 0.38 - k * 0.09, 0.235), Vector3(-0.14 + k * 0.075, 0.46 - k * 0.09, 0.235), 0.022, 0.022, 5, BRASS)
		l.box(Vector3(0.02, 0.15, -0.26), Vector3(0.28, 0.34, 0.14), LEATHER))
	_part(BigRig.at(root, "head"), "ha_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.14, 0.0), Vector3(0, 0.0, 0.03), 0.1, 0.1, 8, fur)
		l.ovoid(Vector3(0, 0.09, 0.03), Vector3(0.135, 0.15, 0.17), fur, dark, 6, 10)
		l.ovoid(Vector3(0, 0.03, 0.16), Vector3(0.085, 0.075, 0.09), Color(0.78, 0.7, 0.6), fur, 5, 8)
		l.ovoid(Vector3(0, 0.07, 0.245), Vector3(0.024, 0.018, 0.018), Color(0.5, 0.26, 0.24), NOSE, 3, 6)
		for s: float in [-1.0, 1.0]:
			for w in 2:
				l.prism(Vector3(s * 0.05, 0.03 - w * 0.02, 0.22), Vector3(s * 0.22, 0.05 - w * 0.06, 0.24), 0.005, 0.002, 3, BONE)
			l.box(Vector3(s * 0.025, -0.045, 0.225), Vector3(0.03, 0.05, 0.02), BONE)
		# Over one eye, a glass with too many lenses.
		l.prism(Vector3(-0.075, 0.13, 0.12), Vector3(-0.075, 0.13, 0.3), 0.055, 0.042, 9, BRASS)
		l.prism(Vector3(-0.075, 0.13, 0.29), Vector3(-0.075, 0.13, 0.32), 0.06, 0.06, 9, BRASS_DARK)
		l.prism(Vector3(-0.14, 0.17, 0.16), Vector3(-0.14, 0.17, 0.24), 0.026, 0.026, 7, IRON_PALE)
		l.prism(Vector3(0, 0.14, 0.02), Vector3(0, 0.17, 0.02), 0.16, 0.16, 10, LEATHER_DARK))
	_part(BigRig.at(root, "head"), "ha_eyes", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0.095, 0.125, 0.14), Vector3(0.032, 0.036, 0.03), EYE.lightened(0.2), EYE, 4, 7)
		l.prism(Vector3(-0.075, 0.13, 0.315), Vector3(-0.075, 0.13, 0.33), 0.042, 0.04, 8, Color(1.0, 0.3, 0.18)), "glow")
	for s: float in [-1.0, 1.0]:
		var ear := BigRig.pivot(BigRig.at(root, "head"), Vector3(s * 0.065, 0.21, -0.02), "EarL" if s > 0.0 else "EarR")
		_part(ear, "ha_ear" + ("l" if s > 0.0 else "r"), func(l: LowPoly) -> void:
			var p := [Vector3.ZERO, Vector3(s * 0.05, 0.2, -0.02), Vector3(s * 0.08, 0.42, -0.05), Vector3(s * 0.1, 0.62, -0.13)]
			for k in 3:
				l.prism(p[k], p[k + 1], [0.045, 0.075, 0.066][k], [0.075, 0.066, 0.01][k], 6, fur if k < 2 else dark)
				l.prism((p[k] as Vector3) + Vector3(0, 0, 0.03), (p[k + 1] as Vector3) + Vector3(0, 0, 0.03), [0.02, 0.045, 0.04][k], [0.045, 0.04, 0.005][k], 5, Color(0.68, 0.45, 0.4))
			if s < 0.0: # a ring through it
				l.prism(Vector3(-0.08, 0.3, 0.02), Vector3(-0.08, 0.3, 0.05), 0.05, 0.05, 8, BRASS))
	_limbs(root, "ha", 0.76, fur, dark, CLOTH)
	_tail(root, "ha", Vector3(0, 0.06, -0.17), [Vector3.ZERO, Vector3(0, 0.05, -0.07), Vector3(0, 0.07, -0.13)], 0.075, BONE, BONE, true)
	var gun := BigRig.pivot(BigRig.at(root, "hand_r"), Vector3.ZERO, "Gun")
	gun.rotation.x = PI * 0.5 # along the arm that points it
	_part(gun, "ha_rifle", func(l: LowPoly) -> void:
		var y := -0.12
		l.box(Vector3(0, y - 0.03, -0.34), Vector3(0.07, 0.2, 0.36), WOOD, Vector3(-12, 0, 0))
		l.box(Vector3(0, y, 0.12), Vector3(0.075, 0.11, 0.62), WOOD)
		l.prism(Vector3(0, y + 0.05, 0.0), Vector3(0, y + 0.06, 1.5), 0.036, 0.028, 8, IRON)
		l.prism(Vector3(0, y + 0.06, 1.46), Vector3(0, y + 0.06, 1.62), 0.05, 0.05, 8, BRASS)
		l.prism(Vector3(0, y + 0.17, -0.08), Vector3(0, y + 0.17, 0.38), 0.04, 0.05, 8, BRASS)
		for z: float in [0.0, 0.26]:
			l.box(Vector3(0, y + 0.11, z), Vector3(0.03, 0.08, 0.04), IRON)
		l.prism(Vector3(0.05, y, -0.02), Vector3(0.12, y + 0.04, -0.1), 0.018, 0.022, 5, IRON_PALE)
		for s: float in [-1.0, 1.0]: # its feet, folded
			l.prism(Vector3(0, y, 1.1), Vector3(s * 0.1, y - 0.12, 0.7), 0.014, 0.014, 4, IRON))


# --- The Badger ----------------------------------------------------------------------------------------------------------

static func _badger(root: Node3D) -> void:
	BigRig.build(root, BADGER)
	var fur := Color(0.4, 0.38, 0.38)
	var dark := Color(0.1, 0.09, 0.1)
	_hips(root, "ba", 1.12, fur)
	_part(BigRig.at(root, "chest"), "ba_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.16, 0.0), Vector3(0.36, 0.34, 0.31), fur, dark, 6, 11)
		l.box(Vector3(0, 0.02, 0.29), Vector3(0.5, 0.64, 0.05), LEATHER, Vector3(-8, 0, 0)) # an apron, with its pocket
		l.box(Vector3(0, 0.08, 0.33), Vector3(0.28, 0.16, 0.04), LEATHER_DARK, Vector3(-8, 0, 0))
		for k in 3:
			l.prism(Vector3(-0.08 + k * 0.08, 0.14, 0.35), Vector3(-0.08 + k * 0.08, 0.28, 0.35), 0.014, 0.018, 5, [IRON_PALE, WOOD, BRASS][k])
		# The workshop: a chest of drawers, a rolled sheet of iron, a pipe that smokes, a lamp on an arm.
		l.box(Vector3(0, 0.22, -0.42), Vector3(0.56, 0.62, 0.3), RUST)
		for k in 3:
			l.box(Vector3(0, 0.04 + k * 0.19, -0.58), Vector3(0.48, 0.15, 0.04), IRON)
			l.box(Vector3(0, 0.04 + k * 0.19, -0.61), Vector3(0.1, 0.03, 0.03), BRASS)
		l.prism(Vector3(-0.42, 0.62, -0.42), Vector3(0.42, 0.62, -0.42), 0.12, 0.12, 9, IRON_PALE)
		l.prism(Vector3(0.24, 0.5, -0.36), Vector3(0.28, 1.02, -0.42), 0.05, 0.06, 7, COAL)
		l.prism(Vector3(-0.26, 0.5, -0.36), Vector3(-0.34, 0.98, -0.2), 0.022, 0.022, 5, BRASS)
		l.prism(Vector3(-0.34, 0.98, -0.2), Vector3(-0.32, 0.93, 0.0), 0.05, 0.08, 7, BRASS_DARK))
	_part(BigRig.at(root, "chest"), "ba_lamp", func(l: LowPoly) -> void: l.prism(Vector3(-0.32, 0.93, 0.0), Vector3(-0.32, 0.925, 0.02), 0.07, 0.06, 8, FIRE.lightened(0.4)), "glow")
	_part(BigRig.at(root, "head"), "ba_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.0), Vector3(0.19, 0.18, 0.2), BONE, fur, 6, 10)
		l.prism(Vector3(0, 0.03, 0.1), Vector3(0, -0.03, 0.34), 0.13, 0.065, 9, BONE)
		l.ovoid(Vector3(0, -0.005, 0.35), Vector3(0.045, 0.036, 0.035), NOSE, NOSE, 4, 7)
		for s: float in [-1.0, 1.0]: # the two stripes, through the eyes from nose to nape
			l.turned_box(Vector3(s * 0.1, 0.1, 0.12), Vector3(0.075, 0.04, 0.3), dark, Basis(Vector3.UP, s * 0.24) * Basis(Vector3.RIGHT, 0.34))
			l.ovoid(Vector3(s * 0.12, 0.14, -0.05), Vector3(0.065, 0.09, 0.14), dark, dark, 4, 7)
			l.ovoid(Vector3(s * 0.18, 0.17, -0.05), Vector3(0.05, 0.05, 0.03), dark, BONE, 4, 7)
		l.prism(Vector3(0, 0.16, -0.02), Vector3(0, 0.2, -0.02), 0.2, 0.2, 10, LEATHER_DARK)
		l.turned_box(Vector3(0, 0.33, 0.1), Vector3(0.32, 0.34, 0.06), IRON, Basis(Vector3.RIGHT, -1.05)) # the mask, up
		l.turned_box(Vector3(0, 0.38, 0.12), Vector3(0.22, 0.09, 0.05), Color(0.05, 0.12, 0.1), Basis(Vector3.RIGHT, -1.05)))
	_eyes(root, "ba", Vector3(0, 0.1, 0.17), 0.85, 0.095)
	_limbs(root, "ba", 1.08, dark.lightened(0.05), dark, LEATHER_DARK.lightened(0.1))
	_tail(root, "ba", Vector3(0, 0.04, -0.22), [Vector3.ZERO, Vector3(0, -0.06, -0.14), Vector3(0, -0.16, -0.24)], 0.07, fur, BONE, true)
	_part(BigRig.at(root, "hand_r"), "ba_wrench", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.12, -0.2), Vector3(0, -0.12, 0.62), 0.036, 0.042, 6, IRON_PALE)
		l.box(Vector3(0, -0.12, 0.7), Vector3(0.09, 0.26, 0.16), IRON_PALE)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(0, -0.12 + s * 0.12, 0.85), Vector3(0.09, 0.09, 0.2), IRON_PALE, Vector3(s * 12.0, 0, 0))
		l.prism(Vector3(-0.07, -0.12, 0.58), Vector3(0.07, -0.12, 0.58), 0.07, 0.07, 8, BRASS))


# --- The Weasel ----------------------------------------------------------------------------------------------------------

static func _weasel(root: Node3D) -> void:
	BigRig.build(root, WEASEL)
	var fur := Color(0.58, 0.32, 0.17)
	var pale := Color(0.86, 0.76, 0.58)
	_hips(root, "we", 0.7, fur)
	_part(BigRig.at(root, "chest"), "we_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.12, 0.0), Vector3(0.17, 0.3, 0.16), fur, fur.darkened(0.3), 6, 9)
		l.ovoid(Vector3(0, 0.14, 0.06), Vector3(0.12, 0.26, 0.12), pale, pale.darkened(0.2), 5, 8)
		l.prism(Vector3(0, 0.34, 0.02), Vector3(0, 0.54, 0.1), 0.115, 0.095, 8, pale)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.1, 0.18, 0.13), Vector3(0.05, 0.46, 0.04), LEATHER, Basis(Vector3.BACK, s * -0.1))
		# The keg: as big as whoever carries it.
		l.prism(Vector3(0, -0.02, -0.33), Vector3(0, 0.24, -0.33), 0.2, 0.25, 11, WOOD)
		l.prism(Vector3(0, 0.24, -0.33), Vector3(0, 0.5, -0.33), 0.25, 0.2, 11, WOOD)
		for y: float in [0.04, 0.2, 0.3, 0.44]:
			l.prism(Vector3(0, y, -0.33), Vector3(0, y + 0.035, -0.33), 0.25, 0.25, 11, IRON)
		l.box(Vector3(0, 0.24, -0.585), Vector3(0.2, 0.2, 0.02), BONE)
		l.box(Vector3(0, 0.27, -0.6), Vector3(0.1, 0.08, 0.02), COAL) # (a skull, for whoever cannot read)
		l.box(Vector3(0, 0.2, -0.6), Vector3(0.06, 0.05, 0.02), COAL)
		l.prism(Vector3(0, 0.5, -0.33), Vector3(0.05, 0.68, -0.38), 0.015, 0.012, 4, BONE.darkened(0.2)))
	_part(BigRig.at(root, "chest"), "we_fuse", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0.05, 0.7, -0.38), Vector3.ONE * 0.045, Color(1.0, 0.9, 0.5), FIRE, 4, 6)
		for k in 5:
			var a := TAU * k / 5.0
			l.prism(Vector3(0.05, 0.7, -0.38), Vector3(0.05 + cos(a) * 0.11, 0.74 + sin(a * 2.0) * 0.05, -0.38 + sin(a) * 0.11), 0.016, 0.002, 3, FIRE), "glow")
	_part(BigRig.at(root, "head"), "we_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.02), Vector3(0.11, 0.1, 0.14), fur, fur.darkened(0.2), 5, 9)
		l.prism(Vector3(0, 0.03, 0.09), Vector3(0, 0.0, 0.24), 0.075, 0.035, 7, fur)
		l.ovoid(Vector3(0, -0.015, 0.14), Vector3(0.055, 0.035, 0.08), pale, pale, 4, 7)
		l.ovoid(Vector3(0, 0.01, 0.245), Vector3(0.022, 0.018, 0.018), NOSE, NOSE, 3, 6)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.09, 0.13, -0.02), Vector3(0.042, 0.045, 0.02), fur, pale, 4, 7)
			l.prism(Vector3(s * 0.018, -0.03, 0.2), Vector3(s * 0.018, -0.07, 0.205), 0.009, 0.002, 4, BONE)
			for w in 2:
				l.prism(Vector3(s * 0.03, 0.0, 0.21), Vector3(s * 0.15, 0.02 - w * 0.05, 0.22), 0.004, 0.001, 3, BONE)
		l.prism(Vector3(0, 0.1, 0.0), Vector3(0, 0.17, -0.02), 0.115, 0.07, 8, LEATHER) # a flying cap
		_goggles(l, Vector3(0, 0.125, 0.1), 0.62, 0.075))
	_eyes(root, "we", Vector3(0, 0.07, 0.135), 0.7, 0.062)
	_limbs(root, "we", 0.6, fur, fur.darkened(0.35), LEATHER)
	_tail(root, "we", Vector3(0, 0.04, -0.12), [Vector3.ZERO, Vector3(0, -0.02, -0.16), Vector3(0, 0.05, -0.34), Vector3(0, 0.18, -0.5)], 0.05, fur, COAL, true)


# --- The Ox --------------------------------------------------------------------------------------------------------------

static func _horns(l: LowPoly, at: Vector3, s: float, tone: Color, caps := true) -> void:
	for e: float in [-1.0, 1.0]:
		var p := MapAstra.bend(at + Vector3(e * 0.16, 0, 0) * s, at + Vector3(e * 0.62, -0.06, 0.05) * s, at + Vector3(e * 0.6, 0.42, 0.24) * s, 6)
		for k in 6:
			l.prism(p[k], p[k + 1], (0.095 - k * 0.013) * s, maxf(0.006, 0.082 - k * 0.013) * s, 7, tone.darkened(0.06 * (k % 2)) if k < 4 or not caps else BRASS)


static func _ox(root: Node3D) -> void:
	BigRig.build(root, OX)
	var fur := Color(0.35, 0.21, 0.14)
	var dark := Color(0.18, 0.11, 0.08)
	_hips(root, "ox", 1.95, fur)
	_part(BigRig.at(root, "chest"), "ox_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.32, -0.02), Vector3(0.78, 0.6, 0.56), fur, dark, 7, 13)
		l.ovoid(Vector3(0, 0.62, -0.18), Vector3(0.52, 0.38, 0.44), dark, dark, 5, 10) # the hump
		l.prism(Vector3(0, -0.2, 0.05), Vector3(0, 0.12, 0.05), 0.58, 0.64, 13, LEATHER)
		for k in 4:
			l.box(Vector3((k - 1.5) * 0.24, -0.04, 0.64), Vector3(0.18, 0.3, 0.06), IRON, Vector3(-6, 0, 0))
		l.turned_box(Vector3(0, 0.42, 0.5), Vector3(0.92, 0.52, 0.09), IRON, Basis(Vector3.RIGHT, -0.12)) # a breastplate, dented
		l.turned_box(Vector3(0, 0.42, 0.55), Vector3(0.2, 0.56, 0.06), RUST, Basis(Vector3.RIGHT, -0.12))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				l.box(Vector3(s * 0.38, 0.26 + k * 0.17, 0.555), Vector3.ONE * 0.06, BRASS)
			l.prism(Vector3(s * 0.4, 0.75, 0.36), Vector3(s * 0.5, -0.1, 0.42), 0.05, 0.05, 6, LEATHER_DARK)
		_tufts(l, Vector3(-0.34, 0.92, -0.12), Vector3(0.34, 0.92, -0.12), 9, 0.32, Vector3(0, 0.8, -0.5), dark, 0.08)
		_tufts(l, Vector3(0, 0.95, 0.05), Vector3(0, 0.2, -0.56), 9, 0.34, Vector3(0, 0.6, -0.85), dark, 0.09)
		l.prism(Vector3(0, 0.55, 0.12), Vector3(0, 0.78, 0.44), 0.4, 0.3, 10, fur))
	_part(BigRig.at(root, "head"), "ox_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.0), Vector3(0.28, 0.27, 0.31), fur, dark, 6, 11)
		l.prism(Vector3(0, -0.04, 0.16), Vector3(0, -0.2, 0.46), 0.21, 0.165, 9, fur)
		l.ovoid(Vector3(0, -0.21, 0.47), Vector3(0.18, 0.13, 0.1), Color(0.5, 0.36, 0.3), dark, 5, 9)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.08, -0.18, 0.55), Vector3(0.035, 0.045, 0.02), NOSE, NOSE, 3, 6)
			l.prism(Vector3(s * 0.24, 0.02, -0.06), Vector3(s * 0.5, -0.04, -0.1), 0.09, 0.03, 6, fur)
		l.prism(Vector3(-0.07, -0.3, 0.53), Vector3(0.07, -0.3, 0.53), 0.022, 0.022, 5, BRASS) # the ring
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.07, -0.3, 0.53), Vector3(s * 0.05, -0.21, 0.56), 0.02, 0.02, 5, BRASS)
		_horns(l, Vector3(0, 0.16, -0.02), 1.0, BONE)
		# The ram: a head of iron over its own.
		l.turned_box(Vector3(0, 0.14, 0.24), Vector3(0.5, 0.34, 0.12), IRON, Basis(Vector3.RIGHT, -0.5))
		l.turned_box(Vector3(0, 0.2, 0.31), Vector3(0.34, 0.22, 0.12), IRON_PALE, Basis(Vector3.RIGHT, -0.5))
		for k in 3:
			l.prism(Vector3((k - 1) * 0.12, 0.2, 0.34), Vector3((k - 1) * 0.12, 0.27, 0.47), 0.05, 0.01, 5, IRON_PALE)
		_tufts(l, Vector3(-0.12, 0.27, 0.0), Vector3(0.12, 0.27, 0.0), 5, 0.22, Vector3(0, 0.6, 0.5), dark, 0.05)
		_tufts(l, Vector3(0, -0.24, 0.2), Vector3(0, -0.3, 0.4), 5, 0.26, Vector3(0, -1.0, 0.1), dark, 0.05))
	_eyes(root, "ox", Vector3(0, 0.0, 0.26), 1.2, 0.17)
	_limbs(root, "ox", 1.95, fur, dark, LEATHER_DARK.lightened(0.05), true)
	_tail(root, "ox", Vector3(0, 0.1, -0.36), [Vector3.ZERO, Vector3(0, -0.2, -0.16), Vector3(0, -0.52, -0.16), Vector3(0, -0.76, -0.08)], 0.045, fur, dark)


# --- The Otter, and what it rides ----------------------------------------------------------------------------------------

const WHEEL := 0.46

static func _wheel(l: LowPoly, r: float, thick: float) -> void:
	l.prism(Vector3(-thick * 0.5, 0, 0), Vector3(thick * 0.5, 0, 0), r, r, 16, COAL)
	l.prism(Vector3(-thick * 0.56, 0, 0), Vector3(thick * 0.56, 0, 0), r * 0.74, r * 0.74, 14, IRON_PALE)
	l.prism(Vector3(-thick * 0.62, 0, 0), Vector3(thick * 0.62, 0, 0), r * 0.62, r * 0.62, 14, COAL)
	for k in 7:
		var a := TAU * k / 7.0
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * thick * 0.6, 0, 0), Vector3(s * thick * 0.6, sin(a) * r * 0.68, cos(a) * r * 0.68), 0.022, 0.022, 4, BRASS)
	l.prism(Vector3(-thick * 0.9, 0, 0), Vector3(thick * 0.9, 0, 0), 0.075, 0.075, 7, BRASS)
	for k in 12: # studs
		var a := TAU * k / 12.0
		l.box(Vector3(0, sin(a) * r, cos(a) * r), Vector3(thick * 0.7, 0.05, 0.05), IRON_PALE, Vector3(-rad_to_deg(a), 0, 0))


static func _otter(root: Node3D) -> void:
	root.set_meta("bike", true)
	var bike := BigRig.pivot(root, Vector3.ZERO, "Bike")
	_part(bike, "ot_frame", func(l: LowPoly) -> void:
		l.prism(Vector3(0, WHEEL, -0.72), Vector3(0, 0.92, -0.1), 0.05, 0.06, 6, RUST)
		l.prism(Vector3(0, 0.92, -0.1), Vector3(0, 0.98, 0.5), 0.07, 0.06, 6, RUST)
		l.prism(Vector3(0, WHEEL * 0.8, -0.4), Vector3(0, WHEEL * 0.8, 0.3), 0.06, 0.06, 6, IRON)
		l.box(Vector3(0, 0.62, -0.05), Vector3(0.34, 0.36, 0.5), IRON) # the engine: two cylinders in a V
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(0, 0.62, -0.05), Vector3(0, 0.98, -0.05 + s * 0.24), 0.12, 0.12, 8, IRON_PALE)
			for k in 4:
				l.prism(Vector3(0, 0.72 + k * 0.06, -0.05 + s * (0.07 + k * 0.04)), Vector3(0, 0.74 + k * 0.06, -0.05 + s * (0.08 + k * 0.04)), 0.15, 0.15, 8, IRON)
			l.prism(Vector3(s * 0.2, 0.5, 0.1), Vector3(s * 0.24, 0.46, -0.95), 0.05, 0.06, 7, BRASS) # pipes
			l.prism(Vector3(s * 0.24, 0.46, -0.95), Vector3(s * 0.25, 0.56, -1.15), 0.06, 0.09, 7, BRASS_DARK)
		l.ovoid(Vector3(0, 1.02, 0.2), Vector3(0.17, 0.14, 0.32), CLOTH, CLOTH_DARK, 5, 9) # the tank
		l.box(Vector3(0, 0.98, -0.32), Vector3(0.26, 0.09, 0.44), LEATHER)
		l.box(Vector3(0, 0.8, -0.72), Vector3(0.22, 0.05, 0.6), IRON, Vector3(14, 0, 0))
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 0.28, 0.72, -0.66), Vector3(0.18, 0.34, 0.42), LEATHER_DARK)
			l.box(Vector3(s * 0.38, 0.76, -0.66), Vector3(0.03, 0.08, 0.08), BRASS))
	var fork := BigRig.pivot(bike, Vector3(0, 0.98, 0.5), "Fork")
	_part(fork, "ot_fork", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.1, 0.04, 0.0), Vector3(s * 0.1, WHEEL - 0.98, 0.36), 0.032, 0.032, 6, IRON_PALE)
			l.prism(Vector3(0, 0.1, 0.0), Vector3(s * 0.36, 0.24, -0.16), 0.026, 0.026, 5, IRON_PALE)
			l.prism(Vector3(s * 0.28, 0.21, -0.12), Vector3(s * 0.42, 0.25, -0.18), 0.036, 0.036, 6, LEATHER_DARK)
		l.prism(Vector3(0, 0.02, 0.1), Vector3(0, 0.02, 0.26), 0.13, 0.15, 10, BRASS) # the lamp
		l.turned_box(Vector3(0, -0.08, 0.38), Vector3(0.2, 0.04, 0.6), IRON, Basis(Vector3.RIGHT, 0.5)) # a guard, sharpened
		for k in 3:
			l.prism(Vector3((k - 1) * 0.08, -0.16, 0.64), Vector3((k - 1) * 0.1, -0.12, 0.98), 0.04, 0.004, 5, IRON_PALE))
	_part(fork, "ot_lamp", func(l: LowPoly) -> void: l.prism(Vector3(0, 0.02, 0.25), Vector3(0, 0.02, 0.275), 0.125, 0.11, 10, Color(1.0, 0.86, 0.55)), "glow")
	var front := BigRig.pivot(fork, Vector3(0, WHEEL - 0.98, 0.36), "Wheel")
	_part(front, "ot_wheel", func(l: LowPoly) -> void: _wheel(l, WHEEL, 0.14))
	var back := BigRig.pivot(bike, Vector3(0, WHEEL, -0.72), "Wheel")
	_part(back, "ot_wheel_b", func(l: LowPoly) -> void: _wheel(l, WHEEL, 0.22))
	# Who rides it: low over the tank, its tail out behind.
	var fur := Color(0.36, 0.24, 0.17)
	var pale := Color(0.78, 0.66, 0.5)
	var rider := BigRig.pivot(bike, Vector3(0, 1.05, -0.32), "Rider")
	_part(rider, "ot_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.04, -0.04), Vector3(0.2, 0.17, 0.22), LEATHER, LEATHER_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.3, 0.12), Vector3(0.21, 0.32, 0.2), LEATHER, LEATHER_DARK, 6, 10)
		l.ovoid(Vector3(0, 0.32, 0.2), Vector3(0.13, 0.24, 0.14), pale, fur, 5, 8)
		l.prism(Vector3(0, 0.5, 0.2), Vector3(0, 0.6, 0.26), 0.17, 0.14, 9, CLOTH)
		l.turned_box(Vector3(0.08, 0.5, -0.12), Vector3(0.13, 0.05, 0.6), CLOTH, Basis(Vector3.RIGHT, -0.1) * Basis(Vector3.UP, 0.1)) # a scarf in the wind
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.2, 0.42, 0.16), Vector3(s * 0.32, 0.22, 0.42), 0.075, 0.06, 7, LEATHER)
			l.prism(Vector3(s * 0.32, 0.22, 0.42), Vector3(s * 0.34, 0.16, 0.66), 0.06, 0.05, 7, fur)
			l.ovoid(Vector3(s * 0.34, 0.16, 0.68), Vector3(0.055, 0.05, 0.06), LEATHER_DARK, LEATHER_DARK, 4, 6)
			l.prism(Vector3(s * 0.13, 0.0, 0.02), Vector3(s * 0.26, -0.24, 0.34), 0.1, 0.07, 7, LEATHER_DARK)
			l.prism(Vector3(s * 0.26, -0.24, 0.34), Vector3(s * 0.25, -0.54, 0.18), 0.065, 0.05, 7, fur)
			l.ovoid(Vector3(s * 0.25, -0.57, 0.26), Vector3(0.06, 0.04, 0.13), fur, LEATHER_DARK, 4, 7)
		var p := [Vector3(0, 0.0, -0.2), Vector3(0, 0.02, -0.46), Vector3(0, 0.12, -0.72), Vector3(0, 0.26, -0.92)]
		for k in 3:
			l.prism(p[k], p[k + 1], 0.12 - k * 0.032, 0.09 - k * 0.032, 7, fur))
	var head := BigRig.pivot(rider, Vector3(0, 0.66, 0.3), "Head")
	_part(head, "ot_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.04, 0.02), Vector3(0.16, 0.135, 0.18), fur, fur.darkened(0.3), 6, 10)
		l.ovoid(Vector3(0, -0.01, 0.15), Vector3(0.115, 0.075, 0.09), pale, pale.darkened(0.2), 5, 9)
		l.ovoid(Vector3(0, 0.035, 0.235), Vector3(0.036, 0.028, 0.02), NOSE, NOSE, 3, 6)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.15, 0.09, -0.04), Vector3(0.03, 0.036, 0.02), fur, pale, 3, 6)
			for w in 3:
				l.prism(Vector3(s * 0.07, 0.0 - w * 0.015, 0.21), Vector3(s * 0.23, 0.03 - w * 0.045, 0.22), 0.005, 0.001, 3, BONE)
		l.prism(Vector3(0, 0.08, 0.0), Vector3(0, 0.18, -0.02), 0.17, 0.1, 9, LEATHER)
		_goggles(l, Vector3(0, 0.075, 0.15), 0.95, 0.075, Color(0.9, 0.5, 0.15)))
	var hand := BigRig.pivot(rider, Vector3(-0.34, 0.2, 0.5), "Blade")
	_part(hand, "ot_blade", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0, 0), Vector3(-0.35, 0.05, 0.02), 0.028, 0.028, 5, WOOD)
		EndinsModels._blade(l, [Vector3(-0.3, 0.05, 0.02), Vector3(-0.62, 0.08, 0.1), Vector3(-0.9, 0.04, 0.3), Vector3(-1.0, 0.0, 0.52)], 0.1, 0.02), "")


# --- The Rook ------------------------------------------------------------------------------------------------------------

static func _rook(root: Node3D) -> void:
	var bird := BirdRig.new("rook")
	root.add_child(bird)
	if bird.head:
		_part(bird.head, "rk_goggles", func(l: LowPoly) -> void:
			_goggles(l, Vector3(0, 0.035, 0.07), 0.42, 0.12, Color(1.0, 0.4, 0.12))
			l.prism(Vector3(0, 0.05, 0.0), Vector3(0, 0.1, -0.02), 0.07, 0.04, 7, LEATHER))
	_part(bird.body, "rk_bomb", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.2, -0.16), Vector3(0, -0.2, 0.16), 0.075, 0.075, 8, IRON)
		l.prism(Vector3(0, -0.2, 0.16), Vector3(0, -0.2, 0.27), 0.075, 0.01, 8, CLOTH)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			l.prism(Vector3(0, -0.2, -0.12), Vector3(cos(a) * 0.1, -0.2 + sin(a) * 0.1, -0.26), 0.02, 0.03, 4, BRASS)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.05, -0.1, 0.0), Vector3(s * 0.06, -0.2, 0.02), 0.012, 0.012, 4, COAL))


# --- What the badgers build ----------------------------------------------------------------------------------------------

static func _gun(root: Node3D) -> void:
	_part(root, "gu_feet", func(l: LowPoly) -> void:
		for k in 3:
			var a := TAU * k / 3.0
			l.prism(Vector3(0, 0.75, 0), Vector3(sin(a) * 0.8, 0.0, cos(a) * 0.8), 0.06, 0.05, 5, IRON)
			l.box(Vector3(sin(a) * 0.8, 0.03, cos(a) * 0.8), Vector3(0.24, 0.08, 0.24), RUST)
		l.prism(Vector3(0, 0.62, 0), Vector3(0, 0.9, 0), 0.2, 0.17, 9, BRASS_DARK)
		l.box(Vector3(0.5, 0.2, -0.3), Vector3(0.4, 0.36, 0.3), WOOD))
	var top := BigRig.pivot(root, Vector3(0, 1.05, 0), "Top")
	_part(top, "gu_top", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.06, -0.12), Vector3(0.42, 0.42, 0.62), IRON)
		l.prism(Vector3(-0.24, 0.1, -0.1), Vector3(-0.42, 0.1, -0.1), 0.24, 0.24, 12, BRASS)
		l.prism(Vector3(0, 0.36, -0.2), Vector3(0, 0.72, -0.26), 0.05, 0.06, 6, COAL)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.36, 0.12, 0.26), Vector3(0.42, 0.72, 0.05), RUST, Basis(Vector3.UP, s * 0.45))
			for k in 3:
				l.box(Vector3(s * 0.36, -0.12 + k * 0.24, 0.31), Vector3.ONE * 0.05, BRASS)
		for k in 6: # six barrels
			var a := TAU * k / 6.0
			l.prism(Vector3(cos(a) * 0.075, 0.08 + sin(a) * 0.075, 0.18), Vector3(cos(a) * 0.075, 0.08 + sin(a) * 0.075, 0.98), 0.034, 0.03, 6, IRON_PALE)
		for z: float in [0.4, 0.86]:
			l.prism(Vector3(0, 0.08, z), Vector3(0, 0.08, z + 0.06), 0.14, 0.14, 10, BRASS))
	_part(top, "gu_eye", func(l: LowPoly) -> void: l.ovoid(Vector3(0.13, 0.32, 0.2), Vector3(0.05, 0.05, 0.03), Color(1.0, 0.5, 0.3), Color(1.0, 0.2, 0.1), 3, 6), "glow")


## A damper: an iron fork as tall as a house's first floor, that never stops ringing.
static func _pylon(root: Node3D) -> void:
	_part(root, "py_base", func(l: LowPoly) -> void:
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			l.prism(d * 1.05 + Vector3.UP * 0.1, d * 0.42 + Vector3.UP * 1.3, 0.13, 0.1, 6, RUST)
			l.box(d * 1.05 + Vector3.UP * 0.1, Vector3(0.44, 0.3, 0.44), IRON, Vector3(0, rad_to_deg(a), 0))
			l.prism(d * 1.05 + Vector3.UP * 0.2, d * 1.05 + Vector3.UP * 0.5, 0.07, 0.07, 6, BRASS)
		l.prism(Vector3(0, 0.9, 0), Vector3(0, 1.5, 0), 0.5, 0.4, 10, IRON)
		l.prism(Vector3(0, 1.16, 0), Vector3(0, 1.28, 0), 0.52, 0.52, 10, BRASS)
		for k in 5: # the coils
			l.prism(Vector3(0, 1.5 + k * 0.17, 0), Vector3(0, 1.61 + k * 0.17, 0), 0.36 - k * 0.02, 0.36 - k * 0.02, 11, Color(0.6, 0.27, 0.13) if k % 2 == 0 else COAL)
		l.prism(Vector3(0, 2.36, 0), Vector3(0, 2.5, 0), 0.34, 0.3, 10, IRON_PALE))
	var fork := BigRig.pivot(root, Vector3(0, 2.46, 0), "Fork")
	_part(fork, "py_fork", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			var p := MapAstra.bend(Vector3.ZERO, Vector3(s * 0.52, 0.1, 0), Vector3(s * 0.4, 0.7, 0), 4)
			for k in 4:
				l.prism(p[k], p[k + 1], 0.14, 0.13, 6, IRON_PALE)
			l.prism(Vector3(s * 0.4, 0.66, 0), Vector3(s * 0.36, 1.9, 0), 0.13, 0.1, 6, IRON_PALE)
			l.box(Vector3(s * 0.36, 1.94, 0), Vector3(0.3, 0.12, 0.3), BRASS))
	_part(fork, "py_heart", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.95, 0), Vector3(0.13, 0.26, 0.13), Color(1.0, 0.7, 0.35), Color(1.0, 0.3, 0.1), 5, 8), "glow")


# --- The Land-Crawler ----------------------------------------------------------------------------------------------------

static func _crawler(root: Node3D) -> void:
	root.set_meta("tank", true)
	var hull := BigRig.pivot(root, Vector3(0, 0.0, 0), "Hull")
	_part(hull, "cr_hull", func(l: LowPoly) -> void:
		l.box(Vector3(0, 1.15, 0), Vector3(2.0, 1.1, 4.2), IRON)
		l.box(Vector3(0, 1.72, -0.5), Vector3(2.5, 0.3, 3.2), RUST)
		l.turned_box(Vector3(0, 1.4, 2.0), Vector3(2.0, 1.3, 0.24), IRON, Basis(Vector3.RIGHT, -0.62))
		for s: float in [-1.0, 1.0]:
			# Its treads: a loop of plates round two wheels.
			for k in 16:
				var f := k / 16.0
				var p := _loop(f)
				var q := _loop(f + 0.01)
				l.turned_box(Vector3(s * 1.35, p.y, p.x), Vector3(0.62, 0.12, 0.62), COAL, Basis(Vector3.RIGHT, -atan2(q.y - p.y, q.x - p.x)))
			for z: float in [-1.7, -0.6, 0.55, 1.7]:
				l.prism(Vector3(s * 1.1, 0.62, z), Vector3(s * 1.6, 0.62, z), 0.42, 0.42, 10, RUST)
				l.prism(Vector3(s * 1.58, 0.62, z), Vector3(s * 1.7, 0.62, z), 0.16, 0.16, 7, BRASS)
			l.prism(Vector3(s * 0.8, 1.8, -1.8), Vector3(s * 0.9, 3.1, -2.1), 0.15, 0.18, 8, COAL) # pipes
			l.box(Vector3(s * 1.36, 1.5, 0.0), Vector3(0.7, 0.1, 4.4), IRON)
			for k in 5:
				l.box(Vector3(s * 1.02, 1.55, (k - 2) * 0.8), Vector3(0.06, 0.1, 0.1), BRASS)
		for k in 5: # teeth before it
			l.prism(Vector3((k - 2) * 0.42, 0.75, 2.3), Vector3((k - 2) * 0.46, 0.85, 2.95), 0.14, 0.01, 5, IRON_PALE)
		l.box(Vector3(0, 1.0, 2.36), Vector3(1.9, 0.3, 0.2), CLOTH))
	_part(hull, "cr_glow", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.7, 1.62, 2.02), Vector3(s * 0.7, 1.62, 2.12), 0.17, 0.15, 9, Color(1.0, 0.8, 0.45))
		for k in 3:
			l.box(Vector3((k - 1) * 0.4, 1.3, -2.12), Vector3(0.26, 0.36, 0.04), FIRE), "glow")
	var top := BigRig.pivot(hull, Vector3(0, 1.9, -0.3), "Turret")
	_part(top, "cr_turret", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.86, 0), 1.05, 0.82, 11, IRON)
		l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.24, 0), 1.1, 1.1, 11, BRASS_DARK)
		l.prism(Vector3(0.3, 0.84, -0.2), Vector3(0.3, 1.1, -0.2), 0.36, 0.34, 9, RUST)
		for k in 9:
			var a := TAU * k / 9.0
			l.box(Vector3(sin(a) * 0.98, 0.42, cos(a) * 0.98), Vector3.ONE * 0.08, BRASS)
		l.box(Vector3(0, 0.45, 0.92), Vector3(0.7, 0.55, 0.3), IRON_PALE))
	var gun := BigRig.pivot(top, Vector3(0, 0.45, 0.9), "Gun")
	_part(gun, "cr_gun", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0, 0), Vector3(0, 0, 1.9), 0.2, 0.15, 10, IRON)
		l.prism(Vector3(0, 0, 1.75), Vector3(0, 0, 2.15), 0.25, 0.25, 10, BRASS)
		l.prism(Vector3(0, 0, 2.13), Vector3(0, 0, 2.17), 0.16, 0.16, 9, COAL))
	# Whoever drives it, head and shoulders out of the hatch: a boar with a pipe.
	var crew := BigRig.pivot(top, Vector3(0.3, 1.0, -0.2), "Crew")
	_part(crew, "cr_crew", func(l: LowPoly) -> void:
		var fur := Color(0.36, 0.25, 0.19)
		l.ovoid(Vector3(0, 0.05, 0), Vector3(0.3, 0.26, 0.24), CLOTH, CLOTH_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.42, 0.03), Vector3(0.2, 0.19, 0.21), fur, fur.darkened(0.4), 6, 10)
		l.prism(Vector3(0, 0.38, 0.14), Vector3(0, 0.34, 0.36), 0.13, 0.09, 8, fur)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.1, 0.32, 0.26), Vector3(s * 0.15, 0.46, 0.35), 0.03, 0.004, 5, BONE)
		l.prism(Vector3(0, 0.52, 0.0), Vector3(0, 0.63, -0.02), 0.2, 0.12, 9, LEATHER)
		_goggles(l, Vector3(0, 0.48, 0.18), 0.9, 0.09, Color(1.0, 0.5, 0.2)))


## Where a tread goes: x along the tank, y up.
static func _loop(f: float) -> Vector2:
	f = fposmod(f, 1.0)
	var half := 1.85
	var r := 0.56
	if f < 0.34:
		return Vector2(lerpf(-half, half, f / 0.34), 0.06)
	if f < 0.5:
		var a := (f - 0.34) / 0.16 * PI
		return Vector2(half + sin(a) * r, 0.06 + r - cos(a) * r)
	if f < 0.84:
		return Vector2(lerpf(half, -half, (f - 0.5) / 0.34), 0.06 + r * 2.0)
	var b := (f - 0.84) / 0.16 * PI
	return Vector2(-half - sin(b) * r, 0.06 + r + cos(b) * r)


# --- The Quartermistress -------------------------------------------------------------------------------------------------

static func _bear(root: Node3D) -> void:
	BigRig.build(root, BEAR)
	var fur := Color(0.31, 0.2, 0.14)
	var dark := Color(0.17, 0.11, 0.08)
	_hips(root, "qm", 2.5, fur)
	_part(BigRig.at(root, "chest"), "qm_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.5, -0.02), Vector3(1.0, 0.82, 0.76), fur, dark, 7, 14)
		l.ovoid(Vector3(0, 0.1, 0.14), Vector3(0.88, 0.62, 0.74), LEATHER, LEATHER_DARK, 6, 13) # her apron
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.4, 1.1, 0.42), Vector3(s * 0.5, 0.2, 0.78), 0.08, 0.08, 6, LEATHER_DARK)
		for k in 7: # medals, more than one breast can hold
			l.box(Vector3(0.14 + (k % 4) * 0.14, 0.78 - (k / 4) * 0.2, 0.74 - 0.04 * (k % 4)), Vector3(0.09, 0.11, 0.03), CLOTH if k % 2 else Color(0.14, 0.24, 0.42))
			l.prism(Vector3(0.14 + (k % 4) * 0.14, 0.69 - (k / 4) * 0.2, 0.75 - 0.04 * (k % 4)), Vector3(0.14 + (k % 4) * 0.14, 0.69 - (k / 4) * 0.2, 0.78 - 0.04 * (k % 4)), 0.055, 0.055, 7, BRASS)
		l.prism(Vector3(0, 1.0, 0.1), Vector3(0, 1.32, 0.34), 0.52, 0.42, 11, fur)
		_tufts(l, Vector3(-0.5, 1.22, -0.1), Vector3(0.5, 1.22, -0.1), 12, 0.34, Vector3(0, 0.75, -0.6), dark, 0.1)
		# Shells for the arm, racked on her back.
		l.box(Vector3(0, 0.55, -0.86), Vector3(1.1, 1.1, 0.24), WOOD)
		for k in 6:
			var at := Vector3((k % 3 - 1) * 0.34, 0.3 + (k / 3) * 0.52, -1.04)
			l.prism(at, at + Vector3.UP * 0.34, 0.12, 0.12, 8, BRASS)
			l.prism(at + Vector3.UP * 0.34, at + Vector3.UP * 0.52, 0.12, 0.02, 8, RUST))
	_part(BigRig.at(root, "head"), "qm_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.0), Vector3(0.38, 0.36, 0.38), fur, dark, 7, 12)
		l.prism(Vector3(0, -0.04, 0.24), Vector3(0, -0.1, 0.6), 0.2, 0.145, 9, fur.lightened(0.12))
		l.ovoid(Vector3(0, -0.02, 0.61), Vector3(0.09, 0.07, 0.05), NOSE, NOSE, 4, 8)
		l.box(Vector3(0, -0.2, 0.42), Vector3(0.24, 0.05, 0.3), dark)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.3, 0.36, -0.04), Vector3(0.12, 0.13, 0.06), fur, dark, 4, 8)
			l.prism(Vector3(s * 0.09, -0.13, 0.55), Vector3(s * 0.09, -0.24, 0.56), 0.026, 0.004, 5, BONE)
			l.box(Vector3(s * 0.17, 0.17, 0.31), Vector3(0.2, 0.05, 0.08), dark, Vector3(0, 0, s * 16.0))
		l.prism(Vector3(0, 0.28, -0.02), Vector3(0, 0.36, -0.02), 0.42, 0.42, 12, CLOTH) # a cap with a peak, too small for her
		l.prism(Vector3(0, 0.36, -0.02), Vector3(0, 0.52, -0.06), 0.36, 0.42, 12, CLOTH)
		l.turned_box(Vector3(0, 0.29, 0.42), Vector3(0.5, 0.04, 0.24), COAL, Basis(Vector3.RIGHT, 0.25))
		l.prism(Vector3(0, 0.42, 0.37), Vector3(0, 0.43, 0.42), 0.075, 0.07, 8, BRASS)
		l.prism(Vector3(-0.12, -0.17, 0.5), Vector3(-0.2, -0.2, 0.78), 0.035, 0.04, 6, Color(0.3, 0.17, 0.09))) # a cigar
	_part(BigRig.at(root, "head"), "qm_ash", func(l: LowPoly) -> void: l.ovoid(Vector3(-0.2, -0.2, 0.79), Vector3.ONE * 0.036, Color(1.0, 0.7, 0.3), FIRE, 3, 6), "glow")
	_eyes(root, "qm", Vector3(0, 0.09, 0.335), 1.4, 0.16)
	_limbs(root, "qm", 2.35, fur, dark, LEATHER_DARK.lightened(0.05))
	_part(BigRig.at(root, "fore_r"), "qm_cannon", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.1, 0), Vector3(0, -0.24, 0), 0.4, 0.46, 12, BRASS)
		l.prism(Vector3(0, -0.2, 0), Vector3(0, -1.5, 0), 0.4, 0.31, 12, IRON)
		for y: float in [-0.5, -0.86, -1.2]:
			l.prism(Vector3(0, y, 0), Vector3(0, y - 0.09, 0), 0.43, 0.42, 12, BRASS_DARK)
		l.prism(Vector3(0, -1.42, 0), Vector3(0, -1.64, 0), 0.42, 0.44, 12, BRASS)
		l.prism(Vector3(0, -1.62, 0), Vector3(0, -1.66, 0), 0.29, 0.29, 11, COAL)
		for k in 4:
			var a := TAU * k / 4.0
			l.prism(Vector3(cos(a) * 0.42, 0.05, sin(a) * 0.42), Vector3(cos(a) * 0.5, -0.8, sin(a) * 0.5), 0.05, 0.05, 6, IRON_PALE))
	_part(BigRig.at(root, "fore_r"), "qm_muzzle", func(l: LowPoly) -> void: l.prism(Vector3(0, -1.655, 0), Vector3(0, -1.665, 0), 0.2, 0.2, 10, Color(0.9, 0.3, 0.1)), "glow")


# --- What feeds the Overture ---------------------------------------------------------------------------------------------

static func _boiler(root: Node3D) -> void:
	_part(root, "bl_tank", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 1.9, -1.5), Vector3(0, 1.9, 1.5), 1.25, 1.25, 14, RUST)
		for z: float in [-1.45, -0.72, 0.0, 0.72, 1.33]:
			l.prism(Vector3(0, 1.9, z), Vector3(0, 1.9, z + 0.12), 1.33, 1.33, 14, IRON)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(0, 1.9, s * 1.5), Vector3(1.22, 1.22, 0.4), RUST, IRON, 6, 14)
			l.box(Vector3(s * 0.8, 0.45, 0), Vector3(0.3, 1.0, 2.4), IRON)
			for z: float in [-0.9, 0.9]:
				l.prism(Vector3(s * 0.5, 3.0, z), Vector3(s * 0.5, 3.8, z), 0.12, 0.14, 7, BRASS)
				l.prism(Vector3(s * 0.5, 3.76, z), Vector3(s * 0.5, 3.9, z), 0.22, 0.2, 7, BRASS_DARK)
		l.prism(Vector3(0, 3.1, 0), Vector3(0, 3.7, 0), 0.4, 0.3, 9, BRASS)
		for k in 8:
			var a := TAU * k / 8.0
			l.box(Vector3(cos(a) * 1.0, 1.9 + sin(a) * 1.0, 1.86), Vector3.ONE * 0.12, BRASS)
		l.prism(Vector3(-1.28, 2.3, 0.4), Vector3(-1.42, 2.3, 0.4), 0.32, 0.3, 11, BONE) # its gauge
		l.box(Vector3(-1.44, 2.38, 0.46), Vector3(0.03, 0.24, 0.04), CLOTH, Vector3(-40, 0, 0)))
	_part(root, "bl_fire", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			for k in 4:
				l.box(Vector3(s * 1.27, 1.45 - k * 0.0, (k - 1.5) * 0.34 - 0.5), Vector3(0.06, 0.6, 0.16), FIRE.lightened(0.15 * (k % 2))), "glow")


# --- Marshal Karrag ------------------------------------------------------------------------------------------------------

static func _rhino(root: Node3D) -> void:
	BigRig.build(root, RHINO)
	var hide := Color(0.4, 0.375, 0.375)
	var dark := Color(0.24, 0.215, 0.22)
	_hips(root, "kg", 3.4, hide)
	_part(BigRig.at(root, "chest"), "kg_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.6, -0.04), Vector3(1.38, 1.05, 1.0), hide, dark, 8, 16)
		l.ovoid(Vector3(0, 1.1, -0.4), Vector3(0.94, 0.62, 0.72), hide, dark, 6, 12)
		# The suit: a breastplate with a furnace door in it, ribs of brass, pistons down his sides.
		l.prism(Vector3(0, -0.24, 0.1), Vector3(0, 0.42, 0.12), 1.1, 1.26, 16, IRON)
		l.turned_box(Vector3(0, 0.74, 0.86), Vector3(1.7, 1.1, 0.24), IRON, Basis(Vector3.RIGHT, -0.16))
		l.prism(Vector3(0, 0.6, 0.94), Vector3(0, 0.58, 1.16), 0.46, 0.42, 14, BRASS)
		for k in 5:
			l.box(Vector3((k - 2) * 0.16, 0.59, 1.18), Vector3(0.05, 0.66 - absf(k - 2) * 0.12, 0.05), COAL)
		for k in 4:
			l.prism(Vector3(0, -0.2 + k * 0.2, 0.1), Vector3(0, -0.13 + k * 0.2, 0.1), 1.2 + k * 0.03, 1.2 + k * 0.03, 16, BRASS if k % 2 == 0 else COAL)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 1.16, -0.2, 0.3), Vector3(s * 1.2, 0.9, 0.24), 0.12, 0.12, 8, IRON_PALE)
			l.prism(Vector3(s * 1.18, 0.3, 0.27), Vector3(s * 1.2, 0.95, 0.24), 0.17, 0.17, 8, BRASS_DARK)
			l.turned_box(Vector3(s * 1.15, 1.42, -0.05), Vector3(1.0, 0.22, 1.26), CLOTH, Basis(Vector3.BACK, s * -0.3)) # epaulettes
			for k in 6:
				l.prism(Vector3(s * 1.5, 1.24, -0.55 + k * 0.2), Vector3(s * 1.58, 0.98, -0.55 + k * 0.2), 0.06, 0.05, 5, BRASS)
			# Two chimneys over his shoulders.
			l.prism(Vector3(s * 0.52, 0.9, -0.92), Vector3(s * 0.62, 2.6, -1.12), 0.2, 0.26, 10, COAL)
			l.prism(Vector3(s * 0.62, 2.5, -1.11), Vector3(s * 0.63, 2.74, -1.14), 0.34, 0.34, 10, BRASS)
		l.prism(Vector3(-0.66, 0.6, -1.0), Vector3(0.66, 0.6, -1.0), 0.46, 0.46, 13, RUST)
		for x: float in [-0.42, 0.0, 0.42]:
			l.prism(Vector3(x - 0.05, 0.6, -1.0), Vector3(x + 0.05, 0.6, -1.0), 0.5, 0.5, 13, IRON)
		for k in 6:
			l.prism(Vector3(-0.62 + k * 0.1, 1.16 - k * 0.13, 1.0), Vector3(-0.62 + k * 0.1, 1.16 - k * 0.13, 1.05), 0.075, 0.075, 8, BRASS if k % 2 == 0 else CLOTH))
	_part(BigRig.at(root, "chest"), "kg_fire", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.6, 1.1), Vector3(0, 0.6, 1.15), 0.36, 0.36, 12, FIRE)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.63, 2.7, -1.13), Vector3(s * 0.63, 2.75, -1.14), 0.24, 0.24, 8, FIRE.darkened(0.2)), "glow")
	# A cloak, torn by a long life of not turning round.
	var cloak := BigRig.pivot(BigRig.at(root, "chest"), Vector3(0, 1.1, -1.3), "Cloak")
	_part(cloak, "kg_cloak", func(l: LowPoly) -> void:
		for k in 7:
			var x := (k - 3) * 0.3
			var long := 2.7 - 0.3 * absf(k - 3) * 0.5 - 0.35 * float((k * 5) % 3)
			l.turned_box(Vector3(x, -long * 0.5, -0.06 - 0.05 * absf(k - 3)), Vector3(0.33, long, 0.05), CLOTH.darkened(0.12 * (k % 2)), Basis(Vector3.BACK, (k - 3) * 0.03)))
	_part(BigRig.at(root, "head"), "kg_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, -0.5), Vector3(0, 0.0, 0.02), 0.7, 0.5, 12, hide)
		l.ovoid(Vector3(0, 0.02, 0.1), Vector3(0.48, 0.44, 0.56), hide, dark, 7, 13)
		l.prism(Vector3(0, -0.08, 0.4), Vector3(0, -0.24, 0.98), 0.36, 0.27, 10, hide)
		l.ovoid(Vector3(0, -0.26, 1.0), Vector3(0.28, 0.2, 0.16), hide.lightened(0.06), dark, 5, 10)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.13, -0.18, 1.13), Vector3(0.045, 0.06, 0.03), NOSE, NOSE, 3, 6)
			l.prism(Vector3(s * 0.32, 0.36, -0.1), Vector3(s * 0.52, 0.76, -0.2), 0.14, 0.03, 7, hide)
			l.box(Vector3(s * 0.27, 0.2, 0.46), Vector3(0.24, 0.08, 0.16), dark, Vector3(0, 0, s * 20.0))
			for k in 3: # folds
				l.prism(Vector3(s * 0.46, 0.2 - k * 0.2, -0.2 - k * 0.05), Vector3(s * 0.36, -0.3 - k * 0.05, 0.02), 0.05, 0.05, 5, dark)
		# The great horn, broken once and shod with brass; the small one behind it.
		var p := MapAstra.bend(Vector3(0, 0.0, 0.92), Vector3(0, 0.34, 1.2), Vector3(0, 0.98, 1.16), 6)
		for k in 6:
			l.prism(p[k], p[k + 1], 0.2 - k * 0.03, maxf(0.012, 0.17 - k * 0.03), 8, BONE.darkened(0.1 * (k % 2)) if k < 3 else BRASS)
		l.prism(Vector3(0, 0.16, 0.6), Vector3(0, 0.56, 0.74), 0.13, 0.02, 7, BONE)
		# A monocle, and what is left of a moustache of wire.
		l.prism(Vector3(-0.3, 0.09, 0.56), Vector3(-0.31, 0.09, 0.6), 0.12, 0.12, 10, BRASS)
		for s: float in [-1.0, 1.0]:
			_tufts(l, Vector3(s * 0.08, -0.32, 1.08), Vector3(s * 0.26, -0.34, 0.98), 5, 0.36, Vector3(s * 0.8, -0.5, 0.2), IRON_PALE, 0.04))
	_eyes(root, "kg", Vector3(0, 0.08, 0.55), 1.9, 0.29)
	_limbs(root, "kg", 3.1, hide, dark, IRON, true)
	_part(BigRig.at(root, "fore_r"), "kg_fist", func(l: LowPoly) -> void:
		# A steam hammer where the right hand was: a piston that goes home.
		l.prism(Vector3(0, 0.0, 0), Vector3(0, -0.7, 0), 0.46, 0.5, 13, IRON)
		for y: float in [-0.1, -0.36, -0.6]:
			l.prism(Vector3(0, y, 0), Vector3(0, y - 0.09, 0), 0.54, 0.54, 13, BRASS)
		l.prism(Vector3(0, -0.6, 0), Vector3(0, -1.0, 0), 0.28, 0.28, 10, IRON_PALE)
		l.box(Vector3(0, -1.34, 0), Vector3(0.96, 0.72, 0.96), IRON)
		for x: float in [-1.0, 1.0]:
			l.box(Vector3(x * 0.42, -1.34, 0), Vector3(0.16, 0.8, 1.04), RUST)
			for k in 4:
				l.prism(Vector3(x * 0.24, -1.68, (k - 1.5) * 0.22), Vector3(x * 0.24, -1.84, (k - 1.5) * 0.22), 0.09, 0.02, 5, IRON_PALE))


# --- How they move -------------------------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := str(root.get_meta("act", ""))
	var warning := z.mesenlla_warning
	var speed := moving
	drive(root, z.model_id, state, warning, act_t, t, speed, delta, z)


## The same without a Zombie, for whoever shows one standing (the Codex, the reviews).
static func drive(root: Node3D, id: String, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float, z: Zombie = null) -> void:
	var k := minf(1.0, delta * 9.0)
	if root.has_meta("bike"):
		_ride(root, state, warning, act_t, t, speed, delta)
		return
	if root.has_meta("tank"):
		_roll(root, state, warning, act_t, t, speed, delta)
		return
	match id:
		"iron_rook":
			for n in root.get_children():
				if n is BirdRig and z:
					(n as BirdRig).drive(z, delta)
			return
		"ferral_gun":
			var top := root.get_node("Top") as Node3D
			top.rotation.x = lerpf(top.rotation.x, 0.1 if state == "" else 0.0, k)
			top.position.z = lerpf(top.position.z, -0.14 * maxf(0.0, sin(t * 40.0)) if state == "m_throw" and not warning else 0.0, minf(1.0, delta * 20.0))
			return
		"ferral_pylon":
			var fork := root.get_node("Fork") as Node3D
			fork.scale = Vector3(1.0 + sin(t * 47.0) * 0.012, 1, 1)
			fork.rotation.y += delta * 0.6
			return
		"overture_boiler":
			root.scale = Vector3.ONE * (1.0 + sin(t * 9.0) * 0.004)
			return
	root.set_meta("holds", _holds(root, id, state, warning, act_t, t, speed))
	BigRig.pose(root, state, warning, act_t, t, speed, delta)
	if id == "boar_bulwark":
		var shield := BigRig.at(root, "chest").get_node("Shield") as Node3D
		var down := 1.0 if state == "m_vent" else 0.0
		var bash := 0.42 * smoothstep(0.0, 0.14, act_t) * (1.0 - smoothstep(0.25, 0.6, act_t)) if state == "m_swipe" and not warning else 0.0
		shield.position = shield.position.lerp(Vector3(0.22 + 0.62 * down, 0.16 - 0.5 * down, 0.72 - 0.3 * down + bash), k)
		AstraModels._ease(shield, Vector3(0.05 + 0.35 * down, 0.12 + 0.95 * down, -0.1 * down), k)
	elif id == "hare_marksman":
		for s: String in ["EarL", "EarR"]:
			var ear := BigRig.at(root, "head").get_node(s) as Node3D
			var e := -1.0 if s == "EarL" else 1.0
			ear.rotation = ear.rotation.lerp(Vector3(-0.15 - minf(speed, 5.0) * 0.18 + sin(t * 2.3 + e) * 0.05, 0, e * (0.1 + 0.05 * sin(t * 1.7 + e * 2.0)) + (0.3 if s == "EarR" and fposmod(t, 4.0) < 0.3 else 0.0)), k)
	if id == "marshal_karrag":
		var cloak := root.get_node("Hips/Chest/Cloak") as Node3D
		cloak.rotation.x = lerpf(cloak.rotation.x, 0.12 + minf(speed, 9.0) * 0.06 + sin(t * 1.6) * 0.03, minf(1.0, delta * 4.0))
	if BigRig.at(root, "hips").has_node("Tail"):
		var tail := BigRig.at(root, "hips").get_node("Tail") as Node3D
		tail.rotation = Vector3(-minf(speed, 5.0) * 0.12 + sin(t * 1.9) * 0.06, sin(t * (2.4 if speed < 0.5 else 6.0)) * 0.28, 0)


## What their hands are about, where it is not what any big body's would be (BigRig.pose, "holds").
static func _holds(_root: Node3D, id: String, state: String, _warning: bool, act_t: float, t: float, speed: float) -> Dictionary:
	var swing := sin(t * 1.2) * 0.03
	match id:
		"boar_bulwark":
			if state in ["", "m_shield", "m_swipe"]:
				var out := {"arm_l": Vector3(-0.2, -0.35, 0.1), "fore_l": Vector3(-0.75, 0, 0)}
				if state != "m_swipe":
					out["arm_r"] = Vector3(0.1 + swing, 0, -0.35)
				return out
			if state == "m_vent": # the shield down, all its steam going up
				return {"arm_l": Vector3(-0.1, 0.0, 0.8), "fore_l": Vector3(-0.3, -0.3, 0), "arm_r": Vector3(0.15, 0, -0.4), "fore_r": Vector3(-0.5, 0, 0), "lean": 0.4 + sin(t * 8.0) * 0.04}
		"hare_marksman":
			if state in ["m_aim", "m_shot"]:
				var kick := 0.3 * (1.0 - smoothstep(0.0, 0.35, act_t)) if state == "m_shot" else 0.0
				return {"arm_r": Vector3(-1.25 - kick, 0.12, -0.12), "fore_r": Vector3(-0.32, 0, 0), "arm_l": Vector3(-1.32 - kick, -0.5, 0.1), "fore_l": Vector3(-0.35, 0, 0), "head": Vector3(0.08, 0, -0.16), "lean": 0.1 - kick * 0.4}
			if state == "": # across him, ready
				return {"arm_r": Vector3(-0.35 + swing, 0.5, -0.12), "fore_r": Vector3(-1.75, 0, 0), "arm_l": Vector3(-0.75 - swing, -0.42, 0.1), "fore_l": Vector3(-1.15, 0, 0), "lean": 0.06 + minf(speed, 5.0) * 0.03}
		"badger_engineer":
			if state == "m_mend":
				return {"arm_r": Vector3(-1.0 + sin(t * 11.0) * 0.45, 0, -0.1), "fore_r": Vector3(-0.4, 0, 0), "arm_l": Vector3(-0.8, 0, 0.1), "fore_l": Vector3(-0.6, 0, 0), "lean": 0.55}
		"hyena_grenadier":
			if state == "m_laugh": # head back, shoulders shaking
				return {"arm_l": Vector3(-0.3, 0, 0.5), "arm_r": Vector3(-0.3, 0, -0.5), "fore_l": Vector3(-1.2, 0, 0), "fore_r": Vector3(-1.2, 0, 0), "lean": -0.3 + sin(t * 22.0) * 0.06, "head": Vector3(-0.45 + sin(t * 22.0) * 0.08, 0, 0.1)}
		"quartermistress":
			if state == "m_aim": # the arm that is a cannon, levelled
				return {"arm_r": Vector3(-1.5, 0.05, -0.12), "fore_r": Vector3(-0.08, 0, 0), "arm_l": Vector3(-1.1, -0.55, 0.1), "fore_l": Vector3(-0.7, 0, 0), "lean": 0.12}
			if state == "m_shot":
				var kick := 0.5 * (1.0 - smoothstep(0.0, 0.5, act_t))
				return {"arm_r": Vector3(-1.5 - kick, 0.05, -0.12), "fore_r": Vector3(-0.08, 0, 0), "arm_l": Vector3(-0.9, -0.4, 0.3), "lean": -kick * 0.5}
		"marshal_karrag":
			if state == "m_aim":
				return {"arm_l": Vector3(-1.5, 0.1, 0.1), "fore_l": Vector3(-0.1, 0, 0), "lean": 0.05} # that way
	return {}


## The motor and who rides it: it leans into its turns, its fork shakes, its front comes up as it sets off.
static func _ride(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var bike := root.get_node("Bike") as Node3D
	var turn := angle_difference(float(root.get_meta("yaw", root.global_rotation.y if root.is_inside_tree() else 0.0)), root.global_rotation.y if root.is_inside_tree() else 0.0) / maxf(delta, 0.001)
	root.set_meta("yaw", root.global_rotation.y if root.is_inside_tree() else 0.0)
	var k := minf(1.0, delta * 7.0)
	var up := 0.0
	if state == "m_charge":
		up = -0.34 if warning else -0.4 * (1.0 - smoothstep(0.0, 0.5, act_t))
	bike.rotation.z = lerpf(bike.rotation.z, clampf(turn * 0.12, -0.5, 0.5), k)
	bike.rotation.x = lerpf(bike.rotation.x, up, k)
	bike.position.y = absf(sin(t * 31.0)) * 0.012 * (1.0 + speed * 0.2) + maxf(0.0, -bike.rotation.x) * 0.62
	var fork := bike.get_node("Fork") as Node3D
	fork.rotation.y = lerpf(fork.rotation.y, clampf(turn * 0.12, -0.5, 0.5), k)
	for w: Node3D in [fork.get_node("Wheel"), bike.get_node("Wheel")]:
		w.rotate_object_local(Vector3.RIGHT, delta * (speed / WHEEL + (30.0 if state == "m_charge" and warning and w.get_parent() == bike else 0.0)))
	var rider := bike.get_node("Rider") as Node3D
	rider.rotation.x = lerpf(rider.rotation.x, 0.08 + minf(speed, 12.0) * 0.035, k)
	(rider.get_node("Head") as Node3D).rotation = Vector3(-rider.rotation.x + sin(t * 2.1) * 0.04, sin(t * 0.9) * 0.3 * (1.0 if speed < 2.0 else 0.2), 0)
	(rider.get_node("Blade") as Node3D).rotation.y = lerpf((rider.get_node("Blade") as Node3D).rotation.y, 0.0 if state == "m_charge" else 1.1, k)


static func _roll(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var hull := root.get_node("Hull") as Node3D
	hull.position.y = absf(sin(t * 19.0)) * 0.012
	hull.rotation.x = lerpf(hull.rotation.x, 0.05 * (1.0 - smoothstep(0.0, 0.5, act_t)) if state == "m_throw" and not warning else 0.0, minf(1.0, delta * 6.0))
	var top := hull.get_node("Turret") as Node3D
	var want := float(root.get_meta("aim", 0.0))
	top.rotation.y = lerp_angle(top.rotation.y, want, minf(1.0, delta * 4.0))
	var gun := top.get_node("Gun") as Node3D
	gun.position.z = lerpf(gun.position.z, 0.9 - (0.5 * (1.0 - smoothstep(0.0, 0.4, act_t)) if state == "m_throw" and not warning else 0.0), minf(1.0, delta * 22.0))
	gun.rotation.x = lerpf(gun.rotation.x, -0.2 if state == "m_throw" else -0.05, minf(1.0, delta * 5.0))
	(top.get_node("Crew") as Node3D).rotation.y = sin(t * 0.8) * 0.4


# --- The end of them -----------------------------------------------------------------------------------------------------

static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(z: Zombie, root: Node3D) -> void:
	if z.model_id in MACHINES or z.model_id == "otter_rider":
		AstraModels.break_up(z, root, 2.4 if z.model_id in ["land_crawler", "overture_boiler"] else 1.1)
		z.world.fx_blast(z.centre(), 3.4 if z.model_id in ["land_crawler", "overture_boiler"] else 1.3, Color(1.0, 0.6, 0.25, 0.8))


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	if z.model_id in MACHINES or z.model_id == "otter_rider":
		AstraModels.pieces_fall(z, root, k, delta, death_time(z.model_id), "ferral_clank")
	elif z.model_id == "iron_rook":
		root.rotation.z += delta * 9.0
		root.position.y = -smoothstep(0.0, 0.6, k) * maxf(0.0, z.position.y - z.world.ground_at(z.position) - 0.2)
	else:
		BigRig.fall(z, root, k / death_time(z.model_id), delta)


static func restore(root: Node3D) -> void:
	if root.has_meta("dims"):
		BigRig.restore(root)
	root.rotation.z = 0.0
	root.position.y = 0.0
	root.scale = Vector3.ONE
	for n in root.get_children():
		if n is BirdRig:
			(n as BirdRig).restart()
