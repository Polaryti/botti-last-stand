class_name PuppetModels
extends RefCounted
## The troupe of Titella (docs/TITELLA.md), carved, jointed and painted; and the Puppeteer, who is one of the
## players. All on BigRig's pivots, facing +Z, hung from threads that PuppetStage draws. What they do is PuppetMind.
##   nutcracker   the heavy one: a soldier of blocks under a tall bearskin, with a jaw for cracking
##   harlequin    the quick one: lozenges, two horns with a bell on each, a black mask
##   ballerina    turns on the point of one foot, a blade in each hand where a fan was
##   understudy   a lay figure with no face, wearing the colour of whoever it stands in for
##   string_knot  one of the three knots that hold the great cross up, on its iron capstan
##   puppeteer    a mask that laughs on one side, a coat with tails, and very long fingers

const KINDS := ["nutcracker", "harlequin", "ballerina", "understudy", "string_knot"]
const DEATH_TIMES := {"nutcracker": 2.5, "harlequin": 2.1, "ballerina": 2.2, "understudy": 2.3, "string_knot": 3.0}
const WOOD := Color(0.78, 0.58, 0.38)
const WOOD_DARK := Color(0.46, 0.3, 0.18)
const FACE := Color(0.93, 0.8, 0.66)
const RED := Color(0.72, 0.09, 0.1)
const RED_DARK := Color(0.38, 0.04, 0.07)
const BLUE := Color(0.13, 0.2, 0.42)
const WHITE := Color(0.9, 0.87, 0.8)
const BLACK := Color(0.07, 0.06, 0.08)
const GOLD := Color(0.93, 0.68, 0.24)
const GOLD_DARK := Color(0.55, 0.36, 0.12)
const ROSE := Color(0.92, 0.62, 0.66)
const TEAL := Color(0.1, 0.44, 0.44)
const STEEL := Color(0.66, 0.7, 0.76)
const ROPE := Color(0.72, 0.56, 0.36)
const LIT := Color(1.0, 0.42, 0.3) # the light in the knots, and in the Puppeteer's threads
const EYE := Color(1.0, 0.82, 0.4)

const NUT := {"hip": 1.02, "thigh": 0.5, "shank": 0.52, "stance": 0.24, "chest": 0.2, "head": 0.92, "shoulder": Vector2(0.52, 0.66), "upper": 0.44, "fore": 0.44, "weight": 1.8}
const HARL := {"hip": 0.98, "thigh": 0.5, "shank": 0.5, "stance": 0.15, "chest": 0.18, "head": 0.68, "shoulder": Vector2(0.3, 0.5), "upper": 0.42, "fore": 0.42, "weight": 0.6}
const DANCER := {"hip": 1.12, "thigh": 0.58, "shank": 0.58, "stance": 0.1, "chest": 0.2, "head": 0.7, "shoulder": Vector2(0.26, 0.5), "upper": 0.44, "fore": 0.44, "weight": 0.6}
const LAY := {"hip": 1.0, "thigh": 0.5, "shank": 0.5, "stance": 0.17, "chest": 0.2, "head": 0.74, "shoulder": Vector2(0.34, 0.54), "upper": 0.44, "fore": 0.44, "weight": 0.9}
const MASTER := {"hip": 1.24, "thigh": 0.64, "shank": 0.62, "stance": 0.16, "chest": 0.24, "head": 0.86, "head_on": 0.06, "shoulder": Vector2(0.38, 0.64), "upper": 0.56, "fore": 0.58, "weight": 0.9}


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	return GelmarModels._part(parent, "pup_" + key, build, look, at)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"nutcracker": _nutcracker(root)
		"harlequin": _harlequin(root)
		"ballerina": _ballerina(root)
		"understudy": _understudy(root)
		"string_knot": _knot(root)
		"puppeteer": _puppeteer(root)
	return root


# --- What they are made of ----------------------------------------------------------------------------------

## Turned limbs between balls: `tones` = [upper arm, forearm, thigh, shank, joint].
static func _limbs(root: Node3D, key: String, thick: float, tones: Array, feet := BLACK, hands := WOOD) -> void:
	var d: Dictionary = root.get_meta("dims")
	var up: float = d["upper"]
	var fo: float = d["fore"]
	var th: float = d["thigh"]
	var sh: float = d["shank"]
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), key + "_up", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * thick * 1.5, tones[4], (tones[4] as Color).darkened(0.35), 5, 8)
			l.prism(Vector3(0, -thick, 0), Vector3(0, -up * 0.55, 0), thick * 0.95, thick * 1.2, 7, tones[0])
			l.prism(Vector3(0, -up * 0.55, 0), Vector3(0, -up + thick * 0.8, 0), thick * 1.2, thick * 0.75, 7, (tones[0] as Color).darkened(0.12)))
		_part(BigRig.at(root, "fore_" + side), key + "_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * thick * 1.15, tones[4], (tones[4] as Color).darkened(0.35), 5, 8)
			l.prism(Vector3(0, -thick * 0.8, 0), Vector3(0, -fo + 0.05, 0), thick * 1.05, thick * 0.7, 7, tones[1])
			l.prism(Vector3(0, -fo + 0.12, 0), Vector3(0, -fo + 0.04, 0), thick * 1.1, thick * 1.15, 7, GOLD_DARK))
		_part(BigRig.at(root, "hand_" + side), key + "_hand", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.03, 0), Vector3(thick * 0.85, thick * 1.2, thick * 0.95), hands, hands.darkened(0.3), 4, 7)
			l.prism(Vector3(0, 0, thick * 0.6), Vector3(0, -0.07, thick * 1.2), 0.02, 0.015, 4, hands))
		_part(BigRig.at(root, "thigh_" + side), key + "_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * thick * 1.55, tones[4], (tones[4] as Color).darkened(0.35), 5, 8)
			l.prism(Vector3(0, -thick, 0), Vector3(0, -th + thick * 0.8, 0), thick * 1.5, thick * 1.05, 8, tones[2]))
		_part(BigRig.at(root, "shank_" + side), key + "_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * thick * 1.3, tones[4], (tones[4] as Color).darkened(0.35), 5, 8)
			l.prism(Vector3(0, -thick, 0), Vector3(0, -sh * 0.5, 0), thick * 1.0, thick * 1.25, 8, tones[3])
			l.prism(Vector3(0, -sh * 0.5, 0), Vector3(0, -sh + 0.05, 0), thick * 1.25, thick * 0.8, 8, tones[3]))
		_part(BigRig.at(root, "foot_" + side), key + "_foot", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.02, 0.07), Vector3(thick * 1.1, 0.07, thick * 2.1), feet, feet.darkened(0.3), 4, 8))


## The hooks its threads are tied to: at the wrists and the crown (PuppetStage asks where they are).
static func ties(root: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if root.has_meta("dims"):
		for side: String in ["hand_l", "hand_r", "head"]:
			out.append(BigRig.at(root, side).global_position + (Vector3.UP * 0.3 if side == "head" else Vector3.ZERO))
	return out


# --- The Nutcracker -----------------------------------------------------------------------------------------

static func _nutcracker(root: Node3D) -> void:
	BigRig.build(root, NUT)
	_limbs(root, "nut", 0.088, [RED, RED, WHITE, BLACK, GOLD], BLACK, WHITE)
	_part(BigRig.at(root, "hips"), "nut_hips", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.16, 0), 0.3, 0.28, 10, WHITE)
		l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.24, 0), 0.33, 0.33, 10, BLACK)
		l.box(Vector3(0, 0.18, 0.33), Vector3(0.15, 0.12, 0.04), GOLD)
		for s: float in [-1.0, 1.0]: # the tails of his coat
			l.box(Vector3(s * 0.15, -0.16, -0.22), Vector3(0.24, 0.5, 0.07), RED, Vector3(8, 0, s * 5))
			l.box(Vector3(s * 0.15, -0.38, -0.26), Vector3(0.25, 0.05, 0.08), GOLD, Vector3(8, 0, s * 5)))
	_part(BigRig.at(root, "chest"), "nut_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.42, 0), 0.32, 0.4, 12, RED)
		l.prism(Vector3(0, 0.42, 0), Vector3(0, 0.74, 0), 0.4, 0.27, 12, RED)
		l.box(Vector3(0, 0.36, 0.33), Vector3(0.3, 0.62, 0.09), WHITE, Vector3(-3, 0, 0))
		for k in 4:
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 0.11, 0.14 + k * 0.15, 0.4), Vector3(0.034, 0.034, 0.03), GOLD, GOLD_DARK, 4, 7)
			l.box(Vector3(0, 0.14 + k * 0.15, 0.385), Vector3(0.2, 0.026, 0.02), GOLD_DARK)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.4, 0.68, 0), Vector3(s * 0.62, 0.64, 0), 0.17, 0.2, 9, GOLD)
			for k in 7: # the fringe of an epaulette
				var a := PI * k / 6.0
				l.box(Vector3(s * (0.56 + 0.07 * sin(a)), 0.53, cos(a) * 0.17), Vector3(0.04, 0.15, 0.04), GOLD_DARK)
		l.prism(Vector3(-0.3, 0.7, 0.24), Vector3(0.3, 0.08, 0.34), 0.05, 0.05, 4, WHITE)
		# The lever behind that works his jaw.
		l.box(Vector3(0, 0.45, -0.42), Vector3(0.11, 0.86, 0.1), WOOD_DARK, Vector3(12, 0, 0))
		l.ovoid(Vector3(0, 0.0, -0.52), Vector3(0.09, 0.09, 0.09), GOLD, GOLD_DARK, 4, 7))
	var head := BigRig.at(root, "head")
	_part(head, "nut_head", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.26, 0), Vector3(0.44, 0.3, 0.38), FACE)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.11, 0.29, 0.19), Vector3(0.062, 0.07, 0.03), WHITE, WHITE, 5, 8)
			l.ovoid(Vector3(s * 0.11, 0.285, 0.213), Vector3(0.028, 0.034, 0.018), BLACK, BLACK, 4, 6)
			l.box(Vector3(s * 0.12, 0.385, 0.2), Vector3(0.14, 0.035, 0.04), BLACK, Vector3(0, 0, -s * 16))
			l.box(Vector3(s * 0.12, 0.155, 0.215), Vector3(0.2, 0.05, 0.05), BLACK, Vector3(0, 0, s * 14)) # moustaches
			l.box(Vector3(s * 0.235, 0.24, 0.0), Vector3(0.05, 0.36, 0.3), WHITE) # whiskers, and hair
			l.box(Vector3(s * 0.13, 0.2, 0.2), Vector3(0.09, 0.06, 0.02), ROSE)
		l.ovoid(Vector3(0, 0.215, 0.23), Vector3(0.045, 0.05, 0.06), ROSE, FACE.darkened(0.2), 4, 6)
		l.box(Vector3(0, 0.22, -0.2), Vector3(0.44, 0.42, 0.08), WHITE)
		for k in 5: # his upper teeth
			l.box(Vector3(-0.12 + k * 0.06, 0.1, 0.18), Vector3(0.048, 0.06, 0.04), WHITE.lightened(0.05))
		# The bearskin, its cords and its plate.
		l.prism(Vector3(0, 0.42, 0), Vector3(0, 0.62, 0), 0.26, 0.3, 11, BLACK)
		l.prism(Vector3(0, 0.62, 0), Vector3(0, 1.02, 0), 0.3, 0.25, 11, BLACK)
		l.prism(Vector3(0, 1.02, 0), Vector3(0, 1.1, 0), 0.25, 0.14, 11, BLACK)
		l.box(Vector3(0, 0.66, 0.29), Vector3(0.2, 0.22, 0.04), GOLD, Vector3(0, 0, 45))
		l.box(Vector3(0, 0.44, 0.22), Vector3(0.42, 0.04, 0.2), BLACK, Vector3(14, 0, 0))
		l.prism(Vector3(0.24, 0.8, 0.1), Vector3(0.32, 1.24, 0.06), 0.05, 0.02, 6, RED)
		for k in 9:
			var u := k / 8.0
			var a := lerpf(-1.25, 1.25, u)
			l.ovoid(Vector3(sin(a) * 0.285, 0.92 - 0.2 * sin(u * PI), cos(a) * 0.285), Vector3(0.026, 0.026, 0.026), GOLD, GOLD, 3, 5))
	var jaw := BigRig.pivot(head, Vector3(0, 0.1, -0.06), "Jaw")
	_part(jaw, "nut_jaw", func(l: LowPoly) -> void:
		l.box(Vector3(0, -0.08, 0.13), Vector3(0.28, 0.13, 0.28), FACE.darkened(0.06))
		for k in 5:
			l.box(Vector3(-0.12 + k * 0.06, 0.0, 0.24), Vector3(0.048, 0.06, 0.04), WHITE)
		for k in 5: # a beard of wool
			l.prism(Vector3(-0.12 + k * 0.06, -0.12, 0.2), Vector3(-0.1 + k * 0.05, -0.4 + 0.05 * absf(k - 2.0), 0.24), 0.05, 0.014, 5, WHITE))
	_part(BigRig.at(root, "hand_r"), "nut_sabre", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.02, -0.1), Vector3(0, -0.02, 0.1), 0.03, 0.03, 6, BLACK)
		MagitechLook.ring(l, Vector3(0, -0.02, 0.1), Vector3.BACK, 0.085, 0.018, GOLD, 10)
		var was := Vector3(0, -0.01, 0.1)
		for k in 9: # a curved blade
			var u := (k + 1) / 9.0
			var next := Vector3(0, -0.01 + 0.24 * u * u, 0.1 + 1.12 * u)
			var way := (next - was).normalized()
			l.turned_box((was + next) * 0.5, Vector3(0.024, 0.1 * (1.0 - 0.55 * u * u), was.distance_to(next) + 0.01), STEEL, Basis(Vector3.RIGHT, way.cross(Vector3.BACK).normalized().cross(way), way))
			was = next
		l.gable(was + Vector3(0, 0.03, 0), was - Vector3(0, 0.03, 0), was + Vector3(0, 0.08, 0.14), STEEL))


# --- The Harlequin ------------------------------------------------------------------------------------------

static func _harlequin(root: Node3D) -> void:
	BigRig.build(root, HARL)
	_limbs(root, "harl", 0.058, [TEAL, RED, RED, TEAL, GOLD], RED, WHITE)
	_part(BigRig.at(root, "hips"), "harl_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0), Vector3(0.18, 0.15, 0.15), TEAL, RED_DARK, 5, 9)
		for k in 8: # a skirt of points, each with a bell
			var a := TAU * k / 8.0
			var out := Vector3(sin(a), 0, cos(a))
			var side := Vector3(out.z, 0, -out.x) * 0.08
			var tip := out * 0.27 + Vector3.DOWN * 0.2
			var c := RED if k % 2 else GOLD
			l.leaf(out * 0.17 + side + Vector3.UP * 0.08, out * 0.17 - side + Vector3.UP * 0.08, tip, c)
			l.leaf(out * 0.165 - side + Vector3.UP * 0.08, out * 0.165 + side + Vector3.UP * 0.08, tip, c.darkened(0.4))
			l.ovoid(tip, Vector3.ONE * 0.026, GOLD, GOLD_DARK, 3, 5))
	_part(BigRig.at(root, "chest"), "harl_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.34, 0), 0.14, 0.21, 8, WHITE)
		l.prism(Vector3(0, 0.34, 0), Vector3(0, 0.54, 0), 0.21, 0.14, 8, WHITE)
		for row in 4: # lozenges
			for k in 8:
				var a := TAU * (k + 0.5 * (row % 2)) / 8.0
				var r := [0.165, 0.195, 0.212, 0.178][row] as float
				l.turned_box(Vector3(sin(a) * r, 0.06 + row * 0.135, cos(a) * r), Vector3(0.1, 0.1, 0.024), [RED, TEAL, GOLD, BLUE][(k + row * 3) % 4], Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.25))
		for k in 12: # a ruff
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			var y := 0.6 + (0.035 if k % 2 else -0.02)
			l.leaf(Vector3(0, 0.56, 0), Vector3(sin(a) * 0.27, y, cos(a) * 0.27), Vector3(sin(b) * 0.27, 1.2 - y, cos(b) * 0.27), WHITE if k % 2 else ROSE)
			l.leaf(Vector3(0, 0.54, 0), Vector3(sin(b) * 0.27, 1.2 - y, cos(b) * 0.27), Vector3(sin(a) * 0.27, y, cos(a) * 0.27), WHITE.darkened(0.3)))
	_part(BigRig.at(root, "head"), "harl_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.12, 0), Vector3(0.13, 0.17, 0.14), WHITE, FACE.darkened(0.2), 7, 10)
		l.ovoid(Vector3(0, 0.155, 0.05), Vector3(0.128, 0.055, 0.105), BLACK, BLACK, 4, 9) # half a mask, with a beak of a nose
		l.prism(Vector3(0, 0.13, 0.13), Vector3(0, 0.08, 0.25), 0.03, 0.006, 5, BLACK)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.05, 0.16, 0.135), Vector3(0.022, 0.014, 0.016), EYE, EYE, 3, 6)
			l.box(Vector3(s * 0.045, 0.035, 0.12), Vector3(0.075, 0.014, 0.02), RED, Vector3(0, 0, s * 26)) # its grin
			# The two horns of its cap, over and down, a bell on each.
			var pts := [Vector3(s * 0.04, 0.25, -0.02), Vector3(s * 0.16, 0.4, -0.04), Vector3(s * 0.32, 0.4, -0.05), Vector3(s * 0.4, 0.26, -0.03)]
			for k in 3:
				l.prism(pts[k], pts[k + 1], [0.12, 0.085, 0.052][k], [0.085, 0.052, 0.02][k], 7, (RED if s > 0.0 else TEAL).darkened(0.08 * k))
			l.ovoid(pts[3], Vector3.ONE * 0.042, GOLD, GOLD_DARK, 4, 7))
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "hand_" + side), "harl_blade", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.04, -0.06), Vector3(0, -0.04, 0.05), 0.018, 0.018, 5, GOLD_DARK)
			l.gable(Vector3(0, 0.0, 0.05), Vector3(0, -0.085, 0.05), Vector3(0, -0.03, 0.42), STEEL)
			l.gable(Vector3(0, -0.085, 0.05), Vector3(0, 0.0, 0.05), Vector3(0, -0.03, 0.42), STEEL.darkened(0.2)))


# --- The Ballerina ------------------------------------------------------------------------------------------

static func _ballerina(root: Node3D) -> void:
	BigRig.build(root, DANCER)
	_limbs(root, "dan", 0.048, [WHITE, WHITE, ROSE, ROSE, GOLD], ROSE, WHITE)
	_part(BigRig.at(root, "hips"), "dan_tutu", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.04, 0), Vector3(0.15, 0.13, 0.13), ROSE, RED_DARK, 5, 9)
		for ring: Array in [[0.6, 0.02, WHITE], [0.54, 0.055, ROSE], [0.44, 0.085, WHITE]]:
			var r: float = ring[0]
			for k in 24: # pleats, up and down
				var a := TAU * k / 24.0
				var b := TAU * (k + 1) / 24.0
				var ya := float(ring[1]) + (0.035 if k % 2 else -0.03)
				var yb := float(ring[1]) + (-0.03 if k % 2 else 0.035)
				var p := Vector3(sin(a) * r, ya, cos(a) * r)
				var q := Vector3(sin(b) * r, yb, cos(b) * r)
				var c: Color = ring[2]
				l.leaf(Vector3(sin(a) * 0.13, 0.08, cos(a) * 0.13), p, q, c.darkened(0.16 * (k % 2)))
				l.leaf(Vector3(sin(a) * 0.13, 0.07, cos(a) * 0.13), q, p, c.darkened(0.35)))
	_part(BigRig.at(root, "chest"), "dan_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.26, 0), 0.105, 0.155, 9, RED)
		l.prism(Vector3(0, 0.26, 0), Vector3(0, 0.42, 0), 0.155, 0.14, 9, RED)
		l.prism(Vector3(0, 0.42, 0), Vector3(0, 0.55, 0), 0.14, 0.05, 9, WHITE)
		for k in 5:
			l.ovoid(Vector3(0, 0.02 + k * 0.085, 0.13 + 0.01 * k), Vector3(0.017, 0.017, 0.014), GOLD, GOLD, 3, 5)
		MagitechLook.ring(l, Vector3(0, 0.425, 0), Vector3.UP, 0.145, 0.014, GOLD, 16)
		# The key in its back.
		l.prism(Vector3(0, 0.24, -0.13), Vector3(0, 0.24, -0.27), 0.02, 0.02, 6, GOLD_DARK)
		for s: float in [-1.0, 1.0]:
			MagitechLook.ring(l, Vector3(0, 0.24 + s * 0.085, -0.28), Vector3.BACK, 0.07, 0.018, GOLD, 12))
	_part(BigRig.at(root, "head"), "dan_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.16, 0), Vector3(0, 0.02, 0), 0.036, 0.042, 7, WHITE)
		l.ovoid(Vector3(0, 0.13, 0), Vector3(0.115, 0.15, 0.125), WHITE, WHITE.darkened(0.15), 8, 11)
		l.ovoid(Vector3(0, 0.19, -0.035), Vector3(0.125, 0.12, 0.12), Color(0.2, 0.1, 0.08), Color(0.12, 0.06, 0.05), 6, 10)
		l.ovoid(Vector3(0, 0.33, -0.05), Vector3(0.06, 0.055, 0.06), Color(0.2, 0.1, 0.08), Color(0.12, 0.06, 0.05), 5, 8)
		for k in 7: # a coronet
			var a := -1.2 + k * 0.4
			l.prism(Vector3(sin(a) * 0.12, 0.23, cos(a) * 0.11), Vector3(sin(a) * 0.14, 0.31 - 0.015 * absf(k - 3.0), cos(a) * 0.13), 0.016, 0.003, 4, GOLD)
		for s: float in [-1.0, 1.0]: # one eye is cracked across
			l.ovoid(Vector3(s * 0.045, 0.135, 0.108), Vector3(0.024, 0.014, 0.014), BLACK, BLACK, 4, 7)
			l.ovoid(Vector3(s * 0.045, 0.135, 0.12), Vector3(0.009, 0.009, 0.007), EYE, EYE, 3, 5)
			l.ovoid(Vector3(s * 0.068, 0.095, 0.098), Vector3(0.024, 0.016, 0.01), ROSE, ROSE, 3, 6)
		l.box(Vector3(0, 0.052, 0.112), Vector3(0.036, 0.016, 0.016), RED)
		for k in 3:
			l.box(Vector3(0.05 + 0.016 * k, 0.175 - 0.045 * k, 0.112 - 0.006 * k), Vector3(0.007, 0.05, 0.012), BLACK, Vector3(0, 0, 24 if k % 2 else -14)))
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "hand_" + side), "dan_fan", func(l: LowPoly) -> void:
			for k in 6: # a fan, and every stick of it a blade
				var a := -0.7 + k * 0.28
				var tip := Vector3(0, -0.05 + sin(a) * 0.4, 0.04 + cos(a) * 0.4)
				l.gable(Vector3(0.012, -0.05, 0.04), Vector3(0.012, -0.05, 0.04) + (tip - Vector3(0, -0.05, 0.04)).rotated(Vector3.RIGHT, 0.17) * 0.82, tip, STEEL if k % 2 else ROSE)
				l.gable(Vector3(-0.012, -0.05, 0.04) + (tip - Vector3(0, -0.05, 0.04)).rotated(Vector3.RIGHT, 0.17) * 0.82, Vector3(-0.012, -0.05, 0.04), tip, STEEL.darkened(0.2)))


# --- The Understudy -----------------------------------------------------------------------------------------

static func _understudy(root: Node3D) -> void:
	BigRig.build(root, LAY)
	_limbs(root, "lay", 0.066, [WOOD, WOOD, WOOD, WOOD, WOOD_DARK], WOOD_DARK, WOOD)
	_part(BigRig.at(root, "hips"), "lay_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.0, 0), Vector3(0.19, 0.16, 0.15), WOOD, WOOD_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.15, 0), Vector3(0.1, 0.08, 0.1), WOOD_DARK, WOOD_DARK, 4, 8))
	_part(BigRig.at(root, "chest"), "lay_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.02, 0), Vector3(0, 0.36, 0), 0.15, 0.23, 9, WOOD)
		l.prism(Vector3(0, 0.36, 0), Vector3(0, 0.58, 0), 0.23, 0.12, 9, WOOD)
		l.prism(Vector3(0, 0.56, 0), Vector3(0, 0.68, 0), 0.05, 0.05, 7, WOOD_DARK))
	_part(BigRig.at(root, "head"), "lay_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.14, 0), Vector3(0.13, 0.19, 0.15), WOOD.lightened(0.08), WOOD_DARK, 7, 11)
		l.box(Vector3(0, 0.15, 0.145), Vector3(0.014, 0.26, 0.012), WOOD_DARK) # the lines a painter draws a face on
		l.box(Vector3(0, 0.17, 0.142), Vector3(0.19, 0.012, 0.014), WOOD_DARK))
	_part(BigRig.at(root, "hand_r"), "lay_sword", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.03, -0.1), Vector3(0, -0.03, 0.08), 0.022, 0.022, 6, WOOD_DARK)
		l.box(Vector3(0, -0.03, 0.09), Vector3(0.22, 0.03, 0.035), GOLD_DARK)
		l.box(Vector3(0, -0.03, 0.46), Vector3(0.02, 0.07, 0.72), STEEL)
		l.gable(Vector3(0, 0.005, 0.82), Vector3(0, -0.065, 0.82), Vector3(0, -0.03, 0.96), STEEL)
		l.gable(Vector3(0, -0.065, 0.82), Vector3(0, 0.005, 0.82), Vector3(0, -0.03, 0.96), STEEL))


## Whose place it takes: a tabard, a cape and a hood in their class's colour. Put on as it comes on, and not at the
## carving: the pieces a body is carved with are drawn as one (RigFuse), and may never be taken away.
static func dress(root: Node3D, cls: String) -> void:
	if str(root.get_meta("as", "")) == cls:
		return
	root.set_meta("as", cls)
	var col := ClassDefs.color(cls)
	var chest := BigRig.at(root, "chest")
	_undress(root)
	var cloth := _part(chest, "lay_dress_" + cls, func(l: LowPoly) -> void:
		for s: float in [1.0, -1.0]:
			var z := 0.235 * s
			for k in 4:
				var x := -0.18 + k * 0.12
				var low := -0.62 - 0.07 * (k % 2)
				for back in 2:
					var a := Vector3(x, 0.52, z * 0.72)
					var b := Vector3(x + 0.12, 0.52, z * 0.72)
					var c := Vector3(x + 0.13, low, z * 1.25)
					var d := Vector3(x - 0.01, low + 0.05, z * 1.25)
					var tone := col.darkened(0.1 * (k % 2) + 0.18 * back)
					if (back == 0) == (s > 0.0):
						l.leaf(a, d, c, tone)
						l.leaf(a, c, b, tone)
					else:
						l.leaf(a, c, d, tone)
						l.leaf(a, b, c, tone)
		MagitechLook.ring(l, Vector3(0, 0.55, 0), Vector3.UP, 0.17, 0.045, col.lightened(0.15), 14)
		l.box(Vector3(0, 0.02, 0), Vector3(0.42, 0.07, 0.4), col.darkened(0.45)))
	cloth.name = "Dress"
	var hood := _part(BigRig.at(root, "head"), "lay_hood_" + cls, func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.16, -0.045), Vector3(0.165, 0.21, 0.15), col, col.darkened(0.3), 6, 10)
		l.prism(Vector3(0, 0.28, -0.1), Vector3(0, 0.2, -0.32), 0.1, 0.015, 6, col.darkened(0.15)))
	hood.name = "Hood"


static func _undress(root: Node3D) -> void:
	for old: Node in [BigRig.at(root, "chest").get_node_or_null("Dress"), BigRig.at(root, "head").get_node_or_null("Hood")]:
		if old:
			old.name = "Gone"
			old.queue_free()


# --- A knot -------------------------------------------------------------------------------------------------

## A capstan of iron let into the floor, and round it the knot itself, as tall as two men, with a light in the heart.
static func _knot(root: Node3D) -> void:
	_part(root, "knot_base", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.25, 0), 1.25, 1.1, 12, Color(0.2, 0.2, 0.23))
		l.prism(Vector3(0, 0.25, 0), Vector3(0, 0.42, 0), 0.62, 0.5, 12, GOLD_DARK)
		for k in 8:
			var a := TAU * k / 8.0
			l.ovoid(Vector3(sin(a) * 1.0, 0.27, cos(a) * 1.0), Vector3(0.09, 0.07, 0.09), GOLD_DARK, GOLD_DARK, 3, 6)
		for k in 4: # the arms it was wound by
			var a := TAU * k / 4.0 + 0.4
			var out := Vector3(sin(a), 0, cos(a))
			l.prism(out * 0.4 + Vector3.UP * 0.52, out * 1.5 + Vector3.UP * 0.62, 0.075, 0.06, 6, WOOD_DARK)
			l.prism(out * 1.42 + Vector3.UP * 0.61, out * 1.56 + Vector3.UP * 0.625, 0.085, 0.085, 6, GOLD_DARK))
	var tied := BigRig.pivot(root, Vector3(0, 1.5, 0), "Tied")
	for n in 3: # three strands, each its own piece, so that they give way one by one
		_part(tied, "knot_strand%d" % n, func(l: LowPoly) -> void:
			const STEPS := 34
			var was := Vector3.ZERO
			for k in STEPS + 1:
				var u := TAU * k / STEPS
				# A trefoil, turned a third for each strand.
				var a := u * 2.0 + TAU * n / 3.0
				var r := 0.62 + 0.3 * cos(u * 3.0)
				var p := Vector3(sin(a) * r, 0.42 * sin(u * 3.0) + 0.24 * sin(a), cos(a) * r)
				if k > 0:
					l.prism(was, p, 0.115, 0.115, 6, ROPE.darkened(0.14 * ((k + n) % 2)), 0)
				was = p).name = "Strand%d" % n
	_part(tied, "knot_heart", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -0.02, 0), Vector3.UP, 1.05, 0.3, LIT, 8), "crystal").name = "Heart"
	_part(root, "knot_rope", func(l: LowPoly) -> void:
		for s: float in [0.0, 1.0, 2.0]:
			var a := TAU * s / 3.0
			l.prism(Vector3(sin(a) * 0.3, 1.9, cos(a) * 0.3), Vector3(sin(a + 1.0) * 0.07, 3.3, cos(a + 1.0) * 0.07), 0.08, 0.06, 6, ROPE.darkened(0.1 * s))
			l.prism(Vector3(sin(a) * 0.34, 1.1, cos(a) * 0.34), Vector3(sin(a + 1.0) * 0.5, 0.4, cos(a + 1.0) * 0.5), 0.09, 0.1, 6, ROPE.darkened(0.1 * s)))


# --- The Puppeteer ------------------------------------------------------------------------------------------

static func _puppeteer(root: Node3D) -> void:
	BigRig.build(root, MASTER)
	const COAT := Color(0.46, 0.05, 0.12)
	const LINING := Color(0.86, 0.62, 0.24)
	_limbs(root, "mas", 0.056, [COAT, COAT, BLACK, BLACK, COAT], BLACK, WHITE)
	_part(BigRig.at(root, "hips"), "mas_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0), Vector3(0.17, 0.17, 0.14), BLACK, BLACK, 5, 9)
		l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.26, 0), 0.17, 0.155, 10, GOLD_DARK))
	var tails := BigRig.pivot(BigRig.at(root, "hips"), Vector3(0, 0.2, -0.1), "Tails")
	_part(tails, "mas_tails", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]: # two long tails, lined with gold, ragged at the ends
			var rows := [[0.05, 0.15, 0.0], [0.06, 0.2, -0.36], [0.09, 0.24, -0.78], [0.14, 0.22, -1.2]]
			for r in 3:
				var a := Vector3(s * float(rows[r][0]), rows[r][2], -0.06 - 0.06 * r)
				var b := Vector3(s * (float(rows[r][0]) + float(rows[r][1])), float(rows[r][2]), 0.0 - 0.05 * r)
				var c := Vector3(s * (float(rows[r + 1][0]) + float(rows[r + 1][1])), float(rows[r + 1][2]) + 0.1 * (r % 2), -0.06 - 0.06 * r)
				var d := Vector3(s * float(rows[r + 1][0]), rows[r + 1][2], -0.13 - 0.07 * r)
				for face: Array in [[a, b, c], [a, c, d]]:
					l.leaf(face[0], face[1], face[2], COAT.lightened(0.04 * r) if s > 0.0 else LINING.darkened(0.25))
					l.leaf(face[0], face[2], face[1], LINING.darkened(0.25) if s > 0.0 else COAT.lightened(0.04 * r)))
	_part(BigRig.at(root, "chest"), "mas_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.4, 0), 0.155, 0.25, 11, COAT)
		l.prism(Vector3(0, 0.4, 0), Vector3(0, 0.7, 0), 0.25, 0.14, 11, COAT)
		l.box(Vector3(0, 0.33, 0.19), Vector3(0.15, 0.58, 0.09), WHITE.darkened(0.1), Vector3(-7, 0, 0))
		for s: float in [-1.0, 1.0]:
			l.gable(Vector3(s * 0.05, 0.06, 0.24), Vector3(s * 0.2, 0.5, 0.21), Vector3(s * 0.05, 0.66, 0.2), LINING)
			l.gable(Vector3(s * 0.05, 0.66, 0.2), Vector3(s * 0.2, 0.5, 0.21), Vector3(s * 0.05, 0.06, 0.24), LINING)
			l.prism(Vector3(s * 0.27, 0.66, 0), Vector3(s * 0.46, 0.74, -0.03), 0.1, 0.05, 7, GOLD)
			for k in 3: # a collar that stands up behind the head like a hand
				l.gable(Vector3(s * (0.05 + k * 0.08), 0.66, -0.13 + 0.03 * k), Vector3(s * (0.16 + k * 0.08), 0.66, -0.08 + 0.05 * k), Vector3(s * (0.16 + k * 0.13), 1.06 - 0.08 * k, -0.24 + 0.05 * k), COAT.lightened(0.05))
				l.gable(Vector3(s * (0.16 + k * 0.08), 0.66, -0.08 + 0.05 * k), Vector3(s * (0.05 + k * 0.08), 0.66, -0.13 + 0.03 * k), Vector3(s * (0.16 + k * 0.13), 1.06 - 0.08 * k, -0.24 + 0.05 * k), LINING)
		for k in 4:
			l.ovoid(Vector3(0, 0.1 + k * 0.13, 0.245 - 0.01 * k), Vector3(0.022, 0.022, 0.018), GOLD, GOLD, 4, 6)
		l.ovoid(Vector3(0, 0.68, 0.16), Vector3(0.1, 0.06, 0.06), RED, RED_DARK, 4, 7))
	_part(BigRig.at(root, "head"), "mas_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.14, 0), Vector3(0, 0.03, 0), 0.05, 0.055, 7, BLACK)
		l.ovoid(Vector3(0, 0.17, -0.03), Vector3(0.155, 0.21, 0.16), BLACK, BLACK, 6, 10)
		# The mask: white and glad on its right, black and gold and weeping on its left.
		for s: float in [-1.0, 1.0]:
			var tone := WHITE if s < 0.0 else GOLD
			l.ovoid(Vector3(s * 0.068, 0.17, 0.05), Vector3(0.085, 0.215, 0.12), tone, tone.darkened(0.25), 7, 9)
			l.turned_box(Vector3(s * 0.07, 0.205, 0.158), Vector3(0.076, 0.03, 0.03), BLACK, Basis(Vector3.BACK, -s * (0.35 if s < 0.0 else -0.45)))
			for k in 4: # half a smile, half a grief
				var u := 0.015 + k * 0.024
				l.box(Vector3(s * u, 0.06 + (u * u * 9.0 if s < 0.0 else -u * u * 9.0 + 0.015), 0.158 - u * 0.25), Vector3(0.03, 0.02, 0.02), BLACK)
		l.prism(Vector3(0, 0.2, 0.155), Vector3(0, 0.12, 0.2), 0.012, 0.024, 5, WHITE)
		for k in 3:
			l.ovoid(Vector3(0.075, 0.15 - 0.045 * k, 0.165 - 0.008 * k), Vector3(0.011, 0.018, 0.008), BLACK, BLACK, 3, 5)
		# A tall hat, a little to one side, a needle through its band.
		var was := l.base
		l.base = was * Transform3D(Basis(Vector3.BACK, 0.16) * Basis(Vector3.RIGHT, -0.12), Vector3(-0.02, 0.35, -0.02))
		l.prism(Vector3(0, 0, 0), Vector3(0, 0.025, 0), 0.27, 0.27, 14, BLACK)
		l.prism(Vector3(0, 0.02, 0), Vector3(0, 0.42, 0), 0.155, 0.18, 14, BLACK)
		l.prism(Vector3(0, 0.03, 0), Vector3(0, 0.1, 0), 0.165, 0.168, 14, RED)
		l.prism(Vector3(-0.24, 0.2, 0.1), Vector3(0.2, 0.02, 0.16), 0.006, 0.012, 5, STEEL)
		l.base = was)
	_part(BigRig.at(root, "head"), "mas_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.07, 0.205, 0.172), Vector3(0.018, 0.012, 0.012), LIT, LIT, 3, 6), "glow")
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "hand_" + side), "mas_fingers", func(l: LowPoly) -> void:
			for k in 5: # too long, and one joint too many
				var x := -0.052 + k * 0.026
				var a := Vector3(x, -0.06, 0.01)
				var b := Vector3(x * 1.7, -0.19 - 0.02 * (2 - absi(k - 2)), 0.05)
				var c := Vector3(x * 2.1, -0.33 - 0.03 * (2 - absi(k - 2)), 0.02)
				l.prism(a, b, 0.014, 0.012, 5, WHITE)
				l.prism(b, c, 0.013, 0.006, 5, WHITE.darkened(0.08))
				l.ovoid(b, Vector3.ONE * 0.016, GOLD, GOLD_DARK, 3, 5))
	# In its left hand, the cross they all hang from, in small.
	_part(BigRig.at(root, "hand_l"), "mas_cross", func(l: LowPoly) -> void:
		l.box(Vector3(0, -0.14, 0.05), Vector3(0.05, 0.035, 0.62), OAK_RED)
		l.box(Vector3(0, -0.12, 0.18), Vector3(0.46, 0.03, 0.05), OAK_RED)
		l.box(Vector3(0, -0.12, -0.1), Vector3(0.3, 0.03, 0.05), OAK_RED)
		for at: Vector3 in [Vector3(0.23, -0.12, 0.18), Vector3(-0.23, -0.12, 0.18), Vector3(0.15, -0.12, -0.1), Vector3(-0.15, -0.12, -0.1), Vector3(0, -0.14, 0.37), Vector3(0, -0.14, -0.27)]:
			l.ovoid(at, Vector3.ONE * 0.034, GOLD, GOLD_DARK, 4, 6))


const OAK_RED := Color(0.42, 0.18, 0.1)


# --- How they move ------------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	if z.model_id == "string_knot":
		_pose_knot(z, root, t, delta)
		return
	var speed := moving if moving > 0.05 else 0.0
	var own := t + float(z.net_id % 13) * 0.7
	var warning := z.is_warning()
	var held := "m_float" if state == "m_rise" else state
	BigRig.pose(root, held, warning, act_t, own, speed, delta)
	_hang(root, own, speed)
	match state:
		"m_rise": # let down on its threads, legs trailing, and set on its feet
			var k := clampf(act_t / PuppetMind.DROP_TIME, 0.0, 1.0)
			root.position.y = PuppetMind.DROP_FROM * (1.0 - k) * (1.0 - k)
			root.rotation.y = (1.0 - k) * 2.4
		"m_charge":
			if z.model_id == "ballerina":
				root.rotation.y = fposmod(root.rotation.y + delta * 19.0, TAU)
				var on := minf(1.0, delta * 14.0)
				AstraModels._ease(BigRig.at(root, "arm_l"), Vector3(0, 0, 1.5), on)
				AstraModels._ease(BigRig.at(root, "arm_r"), Vector3(0, 0, -1.5), on)
				for side: String in ["fore_l", "fore_r"]:
					AstraModels._ease(BigRig.at(root, side), Vector3(-0.2, 0, 0), on)
				# On the point of one foot, the other leg drawn up.
				(BigRig.at(root, "thigh_r") as Node3D).rotation = Vector3(-1.0, 0, -0.5)
				(BigRig.at(root, "shank_r") as Node3D).rotation = Vector3(1.75, 0, 0)
		"m_lunge":
			if z.model_id == "harlequin": # head over heels
				root.rotation.x = clampf(act_t / PuppetMind.LEAP_TIME, 0.0, 1.0) * TAU
				root.position.y = sin(clampf(act_t / PuppetMind.LEAP_TIME, 0.0, 1.0) * PI) * 0.3
	if state != "m_charge" and state != "m_rise" and absf(root.rotation.y) > 0.01:
		root.rotation.y = lerp_angle(root.rotation.y, 0.0, minf(1.0, delta * 8.0))
	if z.model_id == "nutcracker":
		var open := 0.42 if state in ["m_throw", "m_slam"] and warning else 0.32 * maxf(0.0, sin(own * 6.0)) if speed > 0.4 else 0.0
		var jaw := BigRig.at(root, "head").get_node("Jaw") as Node3D
		jaw.rotation.x = lerpf(jaw.rotation.x, open, minf(1.0, delta * 20.0))
	elif z.model_id == "understudy" and z.world.land is PuppetNight:
		dress(root, (z.world.land as PuppetNight).stands_in(z.net_id))


## Held from above, not standing: it sways under its threads, its head nods late, and it comes down on each step.
static func _hang(root: Node3D, t: float, speed: float) -> void:
	var pace := clampf(speed / 3.0, 0.0, 1.0)
	root.rotation.z = sin(t * 2.1) * (0.03 + 0.05 * pace)
	root.rotation.x = 0.04 * pace + sin(t * 1.7) * 0.02
	root.position.y = absf(sin(float(root.get_meta("step", 0.0)) * TAU)) * 0.1 * pace + 0.02
	var head := BigRig.at(root, "head")
	head.rotation.z = sin(t * 2.1 - 0.9) * (0.1 + 0.16 * pace)


static func _pose_knot(z: Zombie, root: Node3D, t: float, delta: float) -> void:
	var tied := root.get_node("Tied") as Node3D
	var left := clampf(z.hp / maxf(1.0, z.max_hp), 0.0, 1.0)
	var was := float(root.get_meta("left", 1.0))
	left = lerpf(was, left, minf(1.0, delta * 6.0))
	root.set_meta("left", left)
	tied.rotation.y = t * 0.12
	tied.scale = Vector3.ONE * (1.0 + 0.03 * sin(t * 2.6) + 0.12 * (1.0 - left))
	for n in 3: # they fray, and hang loose
		var strand := tied.get_node("Strand%d" % n) as Node3D
		var slack := clampf(1.0 - (left * 3.0 - (2 - n)), 0.0, 1.0)
		strand.scale = Vector3(1.0 + 0.5 * slack, 1.0 - 0.35 * slack, 1.0 + 0.5 * slack)
		strand.position.y = -0.62 * slack
		strand.rotation = Vector3(0.24 * slack * sin(t * 3.0 + n), 0, 0.3 * slack)
	(tied.get_node("Heart") as Node3D).scale = Vector3.ONE * (0.85 + 0.18 * sin(t * (2.6 + 6.0 * (1.0 - left))))


static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(z: Zombie, root: Node3D) -> void:
	AstraModels.break_up(z, root, 1.6 if z.model_id == "string_knot" else 1.0)


## The threads let go, and it is only wood.
static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	AstraModels.pieces_fall(z, root, k, delta, death_time(z.model_id), "puppet_tick")


static func restore(root: Node3D) -> void:
	for key: StringName in [&"rang", &"left"]:
		if root.has_meta(key):
			root.remove_meta(key)
	root.rotation = Vector3.ZERO
	if root.has_meta("dims"):
		BigRig.restore(root)
	if root.has_meta("as"):
		root.remove_meta("as")
		_undress(root)


## The Puppeteer as the others see them (Avatar): `state` one of BigRig's.
static func pose_master(root: Node3D, state: String, act_t: float, t: float, speed: float, delta: float) -> void:
	BigRig.pose(root, state, false, act_t, t, 0.0 if state == "m_float" else speed, delta)
	var tails := BigRig.at(root, "hips").get_node("Tails") as Node3D
	tails.rotation.x = lerpf(tails.rotation.x, 0.12 + minf(speed * 0.11, 0.95) + sin(t * 2.0) * 0.08, minf(1.0, delta * 6.0))
	root.rotation.z = sin(t * 1.3) * 0.05 if state == "m_float" else 0.0
	root.rotation.x = clampf(speed * 0.035, 0.0, 0.5) if state == "m_float" else 0.0
