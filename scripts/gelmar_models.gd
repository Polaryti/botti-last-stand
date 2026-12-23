class_name GelmarModels
extends RefCounted
## Gelmar's great creatures (docs/GELMAR.md), built from parts on pivots like those of MesenllaModels, facing +Z:
##   mammoth      the Winter King's ram: a hill of frozen wool, its tusks shod in iron, a war-tower's frame
##                of bones lashed on its back. It walks one leg at a time, lowers its head, and drives.
##   frost_giant  a man of the first ice, five metres tall (BigRig): blue skin, a beard of icicles, plates of
##                ice grown over the shoulders, and a boulder of ice in its hand.
##   ice_borer    a worm of the deep sea, ringed in plates of ice, its mouth a drill of teeth.
##   winter_king  the last who came for this sea (BigRig): black iron rimed white, a crown of antlers and
##                ice, a cloak of frozen banners, a sword as long as a man.
## And the steppe pony the Horse Lords ride (mount "pony", Zombie).

const KINDS := ["mammoth", "frost_giant", "ice_borer", "winter_king"]
const DEATH_TIMES := {"mammoth": 3.4, "frost_giant": 3.0, "ice_borer": 1.8, "winter_king": 4.0}
const WOOL := Color(0.3, 0.23, 0.2)
const WOOL_DARK := Color(0.17, 0.13, 0.13)
const RIME := Color(0.72, 0.82, 0.92)
const TUSK := Color(0.82, 0.78, 0.66)
const IRON := Color(0.17, 0.18, 0.22)
const IRON_PALE := Color(0.36, 0.39, 0.46)
const SKIN := Color(0.4, 0.56, 0.68)
const SKIN_DARK := Color(0.23, 0.35, 0.48)
const ICE := Color(0.5, 0.76, 0.9)
const ICE_DARK := Color(0.24, 0.47, 0.64)
const ICE_PALE := Color(0.76, 0.91, 0.98)
const COLD := Color(0.55, 0.92, 1.0)
const HIDE := Color(0.3, 0.24, 0.22)
const BANNERS := [Color(0.4, 0.14, 0.14), Color(0.42, 0.34, 0.14), Color(0.13, 0.2, 0.36)]


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MesenllaModels._part(parent, MesenllaModels._mesh("gel_" + key, build), at)
	match look:
		"glow": mi.material_override = MesenllaModels.glow_material()
		"fur": mi.material_override = MesenllaModels.fur_material(false)
		"crystal": mi.material_override = MagitechLook.crystal_material()
	return mi


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"mammoth": _mammoth(root)
		"frost_giant": _giant(root)
		"ice_borer": _borer(root)
		"winter_king": _king(root)
	return root


# --- The mammoth ----------------------------------------------------------------------------------------

const TALL := 2.35 # its hip and shoulder

static func _mammoth(root: Node3D) -> void:
	var rig := BigRig.pivot(root, Vector3.ZERO, "Rig")
	var body := BigRig.pivot(rig, Vector3(0, TALL, 0), "Body")
	_part(body, "mam_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.35, -0.75), Vector3(1.12, 1.15, 1.5), WOOL, WOOL_DARK, 7, 12)
		l.ovoid(Vector3(0, 0.75, 0.75), Vector3(1.2, 1.35, 1.25), WOOL.lightened(0.04), WOOL_DARK, 7, 12)
		var r := RandomNumberGenerator.new()
		r.seed = 77
		# The long coat, hanging in locks to its knees, rimed at the tips.
		for k in 74:
			var side := 1.0 if k % 2 else -1.0
			var z := r.randf_range(-2.0, 1.75)
			var y := r.randf_range(-0.35, 0.75)
			var x := side * (1.08 - 0.1 * absf(z)) * (1.0 - 0.12 * maxf(0.0, y))
			var from := Vector3(x, y, z)
			var to := from + Vector3(side * r.randf_range(0.02, 0.16), -r.randf_range(0.7, 1.25), r.randf_range(-0.2, 0.1))
			var c := WOOL.lerp(WOOL_DARK, r.randf())
			c.a = 0.55
			l.prism(from, to, r.randf_range(0.13, 0.2), 0.02, 4, c)
			if r.randf() < 0.3:
				l.prism(to + Vector3.UP * 0.14, to + Vector3.DOWN * 0.12, 0.05, 0.0, 4, RIME)
		for k in 40:
			var z := r.randf_range(-1.9, 1.8)
			var a := r.randf_range(-1.1, 1.1)
			var from := Vector3(sin(a) * 1.05, 0.5 + cos(a) * (1.0 if z < 0.0 else 1.45), z)
			var c := WOOL.lightened(r.randf() * 0.08)
			c.a = 0.55
			l.prism(from, from + Vector3(sin(a) * 0.12, -0.05, -0.5), 0.15, 0.02, 4, c)
		for k in 7: # snow lying on its back
			l.ovoid(Vector3(r.randf_range(-0.4, 0.4), 1.5 + (0.45 if k > 3 else 0.0), -1.4 + k * 0.4), Vector3(0.42, 0.12, 0.36), RIME, RIME.darkened(0.15), 2, 6)
		l.prism(Vector3(0, 0.5, -2.1), Vector3(0, -0.6, -2.5), 0.12, 0.05, 5, WOOL_DARK), "fur")
	# The frame of bones on its back, with the banners of those it has trodden down.
	_part(body, "mam_tower", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			for z: float in [-1.3, 0.1]:
				MapAstra.rib(l, MapAstra.bend(Vector3(s * 1.05, 0.3, z), Vector3(s * 1.35, 1.9, z), Vector3(s * 0.55, 3.0, z), 6), 0.11, 0.05, TUSK, Color(0, 0, 0, 0), 5)
			l.prism(Vector3(s * 1.2, 1.75, -1.5), Vector3(s * 1.2, 1.75, 0.35), 0.07, 0.07, 5, HIDE)
			l.prism(Vector3(s * 0.6, 2.95, -1.4), Vector3(s * 0.6, 2.95, 0.2), 0.06, 0.06, 5, HIDE)
		l.box(Vector3(0, 1.72, -0.6), Vector3(2.3, 0.1, 1.9), HIDE)
		for k in 3:
			var x := -0.75 + k * 0.75
			l.prism(Vector3(x, 1.75, -1.4), Vector3(x * 1.2, 4.1, -1.55), 0.045, 0.03, 5, TUSK.darkened(0.3))
			l.gable(Vector3(x * 1.2, 4.05, -1.55), Vector3(x * 1.13, 2.95, -1.5), Vector3(x * 1.3 + 0.1, 3.3, -2.5), BANNERS[k])
		l.box(Vector3(0, -0.2, 0.2), Vector3(2.42, 0.16, 0.22), HIDE)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 1.2, 0.75, 0.2), Vector3(0.08, 2.0, 0.24), HIDE))
	var head := BigRig.pivot(body, Vector3(0, 1.05, 1.75), "Head")
	_part(head, "mam_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.15, 0.3), Vector3(0.72, 0.92, 0.75), WOOL, WOOL_DARK, 6, 10)
		l.ovoid(Vector3(0, 0.82, 0.05), Vector3(0.45, 0.42, 0.45), WOOL.lightened(0.06), WOOL, 4, 8)
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for k in 26:
			var a := r.randf_range(-1.5, 1.5)
			var from := Vector3(sin(a) * 0.62, r.randf_range(0.2, 1.05), 0.25 + cos(a) * 0.45)
			var c := WOOL.lerp(WOOL_DARK, r.randf() * 0.7)
			c.a = 0.55
			l.prism(from, from + Vector3(sin(a) * 0.12, -0.42, 0.06), 0.09, 0.015, 4, c)
		for s: float in [-1.0, 1.0]: # small ears, wool over them
			l.ovoid(Vector3(s * 0.78, 0.3, -0.1), Vector3(0.12, 0.36, 0.28), WOOL_DARK, WOOL_DARK, 4, 7, Basis(Vector3.UP, s * 0.5)), "fur")
	_part(head, "mam_tusks", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			var points := []
			for k in 10:
				var q := k / 9.0
				points.append(Vector3(s * (0.34 + sin(q * 2.6) * 0.62), -0.45 - sin(q * 2.2) * 0.85 + q * q * 1.35, 0.72 + q * 2.0 - q * q * 0.55))
			MapAstra.rib(l, points, 0.17, 0.05, TUSK, Color(0, 0, 0, 0), 7)
			for k in 3:
				var p: Vector3 = points[3 + k * 2]
				var n: Vector3 = points[4 + k * 2]
				l.prism(p, p.lerp(n, 0.5), 0.17 - k * 0.022, 0.165 - k * 0.022, 7, IRON)
			l.prism(points[8], (points[9] as Vector3) + ((points[9] as Vector3) - (points[8] as Vector3)) * 1.1, 0.1, 0.0, 6, IRON_PALE)
		# An iron brow, hammered from shields.
		l.turned_box(Vector3(0, 0.42, 0.98), Vector3(0.85, 0.78, 0.09), IRON, Basis(Vector3.RIGHT, -0.28))
		l.turned_box(Vector3(0, 0.45, 1.04), Vector3(0.16, 0.85, 0.08), IRON_PALE, Basis(Vector3.RIGHT, -0.28))
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.28, 0.6, 1.0), Vector3(s * 0.3, 0.66, 1.26), 0.08, 0.0, 6, IRON_PALE))
	_part(head, "mam_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.56, 0.2, 0.8), Vector3(0.05, 0.07, 0.06), COLD, COLD, 3, 6), "glow")
	var up: Node3D = head
	for k in 4: # the trunk, in four joints
		var joint := BigRig.pivot(up, Vector3(0, -0.12, 0.9) if k == 0 else Vector3(0, -0.52, 0), "Trunk")
		_part(joint, "mam_trunk%d" % k, func(l: LowPoly) -> void:
			var r := 0.27 - k * 0.045
			l.prism(Vector3(0, 0.06, 0), Vector3(0, -0.54, 0), r, r - 0.045, 8, WOOL_DARK.lightened(0.05))
			for q in 3:
				l.prism(Vector3(0, -0.08 - q * 0.17, 0), Vector3(0, -0.12 - q * 0.17, 0), r + 0.005 - q * 0.013, r - q * 0.013, 8, WOOL_DARK), "fur")
		up = joint
	for s: float in [-1.0, 1.0]:
		for front: bool in [true, false]:
			var leg := BigRig.pivot(rig, Vector3(s * 0.72, TALL, 1.05 if front else -1.35), "Leg%s%s" % ["F" if front else "B", "L" if s > 0.0 else "R"])
			_part(leg, "mam_leg", func(l: LowPoly) -> void:
				l.prism(Vector3(0, 0.3, 0), Vector3(0, -1.2, 0), 0.5, 0.36, 8, WOOL_DARK.lightened(0.04))
				for k in 10:
					var a := TAU * k / 10.0
					var c := WOOL.darkened(0.1 * (k % 3))
					c.a = 0.55
					l.prism(Vector3(sin(a) * 0.4, -0.5, cos(a) * 0.4), Vector3(sin(a) * 0.42, -1.3, cos(a) * 0.42), 0.15, 0.02, 4, c), "fur")
			var knee := BigRig.pivot(leg, Vector3(0, -1.2, 0), "Knee")
			_part(knee, "mam_shin", func(l: LowPoly) -> void:
				l.prism(Vector3(0, 0.1, 0), Vector3(0, -0.95, 0), 0.35, 0.36, 8, WOOL_DARK)
				l.prism(Vector3(0, -0.95, 0.02), Vector3(0, -1.15, 0.04), 0.4, 0.43, 9, WOOL_DARK.darkened(0.2))
				for k in 4:
					var a := -0.75 + k * 0.5
					l.ovoid(Vector3(sin(a) * 0.38, -1.06, 0.04 + cos(a) * 0.38), Vector3(0.09, 0.08, 0.06), TUSK.darkened(0.25), TUSK.darkened(0.4), 3, 5), "fur")


static func _pose_mammoth(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / 2.6, 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / 2.2, 0.0, 1.0)
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var head := body.get_node("Head") as Node3D
	var k := minf(1.0, delta * 7.0)
	var nod := 0.1 + sin(step * TAU * 2.0) * 0.05 * pace + sin(t * 0.8) * 0.03
	var back := 0.0
	var curl := 0.16 + sin(t * 1.1) * 0.1
	var rise := 0.0
	match state:
		"m_charge", "m_swipe": # drawn back, then the whole hill of it driven forward
			if warning:
				nod = 0.62
				back = -0.65
				curl = 0.75
			else:
				nod = -0.32
				back = 0.75
				curl = -0.2
				k = minf(1.0, delta * 20.0)
		"m_slam": # up on its hind legs, and down
			if warning:
				rise = -0.42
				nod = -0.4
				curl = -0.7
			else:
				nod = 0.35
				k = minf(1.0, delta * 18.0)
		"m_call":
			nod = -0.55
			curl = -0.95
	body.position = body.position.lerp(Vector3(sin(step * TAU) * 0.08 * pace, TALL - absf(sin(step * TAU * 2.0)) * 0.05 * pace, back), k)
	AstraModels._ease(rig, Vector3(rise, 0, 0), k)
	AstraModels._ease(body, Vector3(sin(step * TAU * 2.0) * 0.015 * pace, 0, sin(step * TAU) * 0.035 * pace), k)
	AstraModels._ease(head, Vector3(nod, sin(t * 0.5) * 0.08, sin(step * TAU) * 0.04 * pace), k)
	var trunk := head.get_node("Trunk") as Node3D
	for j in 4:
		AstraModels._ease(trunk, Vector3((-0.32 if j == 0 else 0.0) - curl * (0.5 + j * 0.28), 0, sin(t * 0.9 + j * 0.7) * 0.07), k)
		trunk = trunk.get_node_or_null("Trunk") as Node3D
	# One leg at a time, as elephants walk: hind, fore, hind, fore.
	for n in 4:
		var leg := rig.get_node(["LegBL", "LegFL", "LegBR", "LegFR"][n]) as Node3D
		var foot := AstraModels.stride(step + n * 0.25, 1.35 * pace, 0.3)
		var front := n % 2 == 1
		var lift := foot.y
		if state == "m_slam" and warning and front:
			foot.x = 0.5
			lift = 0.55
		var drop := Vector2(foot.x + (back if state in ["m_charge", "m_swipe"] else 0.0) * -0.3, lift - TALL + 0.05)
		var d := clampf(drop.length(), 0.4, 2.33)
		var lean := atan2(drop.x, -drop.y)
		var at_hip := acos(clampf((1.2 * 1.2 + d * d - 1.15 * 1.15) / (2.4 * d), -1.0, 1.0))
		var at_knee := acos(clampf((1.2 * 1.2 + 1.15 * 1.15 - d * d) / (2.0 * 1.2 * 1.15), -1.0, 1.0))
		var bend := -1.0 if front else 1.0
		AstraModels._ease(leg, Vector3(-(lean + at_hip * -bend), 0, 0), minf(1.0, delta * 16.0))
		AstraModels._ease(leg.get_node("Knee") as Node3D, Vector3((PI - at_knee) * -bend, 0, 0), minf(1.0, delta * 16.0))


# --- The Frost Giant ------------------------------------------------------------------------------------

const GIANT := {"hip": 2.35, "thigh": 1.16, "shank": 1.1, "stance": 0.42, "chest": 0.72, "head": 1.5, "head_on": 0.16, "shoulder": Vector2(1.0, 1.12), "upper": 1.12, "fore": 1.05, "weight": 5.0, "sole": 0.05}

static func _giant(root: Node3D) -> void:
	BigRig.build(root, GIANT)
	_part(BigRig.at(root, "hips"), "gi_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.12, 0), Vector3(0.66, 0.46, 0.5), SKIN, SKIN_DARK, 5, 10)
		CultGear._band(l, 0.42, 0.18, Vector2(0.72, 0.56), Vector2(0.74, 0.58), HIDE, HIDE.darkened(0.3))
		l.prism(Vector3(0, 0.3, 0.5), Vector3(0, 0.3, 0.62), 0.2, 0.17, 8, IRON_PALE)
		for k in 9: # a kilt of hides, ragged
			var a := -1.45 + k * 0.36
			var o := Vector3(sin(a) * 0.72, 0.2, cos(a) * 0.56)
			l.turned_box(o + Vector3(sin(a) * 0.06, -0.42, cos(a) * 0.06), Vector3(0.3, 0.9 + 0.14 * (k % 3), 0.05), HIDE.lightened(0.05 * (k % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12))
		for k in 6:
			var a := PI + (k - 2.5) * 0.4
			l.turned_box(Vector3(sin(a) * 0.74, -0.22, cos(a) * 0.58), Vector3(0.32, 0.95, 0.05), HIDE.darkened(0.08 * (k % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12)))
	_part(BigRig.at(root, "chest"), "gi_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.08), Vector3(0.68, 0.6, 0.56), SKIN, SKIN_DARK, 5, 10)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.4, 0.78, 0.08), Vector3(0.6, 0.6, 0.56), SKIN, SKIN_DARK, 6, 10)
			l.ovoid(Vector3(s * 0.34, 0.72, 0.46), Vector3(0.38, 0.28, 0.2), SKIN.lightened(0.06), SKIN_DARK, 4, 8)
		l.ovoid(Vector3(0, 0.95, -0.3), Vector3(0.75, 0.62, 0.42), SKIN_DARK, SKIN_DARK.darkened(0.2), 5, 9)
		var r := RandomNumberGenerator.new()
		r.seed = 12
		for k in 20: # ice grown over its back and shoulders
			var s := -1.0 if k % 2 else 1.0
			var from := Vector3(s * r.randf_range(0.2, 1.05), r.randf_range(0.8, 1.45), r.randf_range(-0.55, 0.05))
			l.prism(from, from + Vector3(s * r.randf_range(0.1, 0.42), r.randf_range(0.35, 0.95), r.randf_range(-0.5, -0.05)), r.randf_range(0.12, 0.24), 0.0, 5, ICE.lerp(ICE_DARK, r.randf()))
		l.turned_box(Vector3(0, 0.45, 0.5), Vector3(0.16, 1.7, 0.07), HIDE, Basis(Vector3.BACK, 0.75)))
	_part(BigRig.at(root, "head"), "gi_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.25, -0.05), Vector3(0, 0.1, 0.02), 0.34, 0.27, 8, SKIN_DARK)
		l.ovoid(Vector3(0, 0.32, 0.08), Vector3(0.36, 0.44, 0.4), SKIN, SKIN_DARK, 6, 10)
		l.box(Vector3(0, 0.46, 0.42), Vector3(0.56, 0.13, 0.16), SKIN_DARK)
		l.prism(Vector3(0, 0.42, 0.44), Vector3(0, 0.22, 0.58), 0.07, 0.1, 5, SKIN.lightened(0.05))
		for k in 11: # a beard of icicles
			var a := (k - 5) * 0.24
			var from := Vector3(sin(a) * 0.32, 0.12 - absf(a) * -0.05, 0.12 + cos(a) * 0.3)
			l.prism(from, from + Vector3(sin(a) * 0.05, -0.42 - 0.26 * cos(a) - 0.1 * (k % 2), 0.08), 0.075, 0.0, 5, ICE_PALE if k % 2 else ICE)
		for k in 9: # and hair
			var a := PI + (k - 4) * 0.34
			var from := Vector3(sin(a) * 0.3, 0.62, 0.05 + cos(a) * 0.32)
			l.prism(from, from + Vector3(sin(a) * 0.2, -0.6, cos(a) * 0.2), 0.1, 0.0, 5, RIME.darkened(0.06 * (k % 3)))
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.26, 0.62, 0.12), Vector3(s * 0.62, 0.95, 0.2), 0.1, 0.05, 6, ICE_DARK)
			l.prism(Vector3(s * 0.62, 0.95, 0.2), Vector3(s * 0.55, 1.3, 0.38), 0.05, 0.0, 6, ICE_PALE))
	_part(BigRig.at(root, "head"), "gi_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.15, 0.37, 0.45), Vector3(0.06, 0.035, 0.03), COLD, COLD, 3, 6), "glow")
	_limbs(root, "gi", SKIN, SKIN_DARK, 1.0)
	_part(BigRig.at(root, "hand_r"), "gi_boulder", func(l: LowPoly) -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 3
		for k in 5:
			l.turned_box(Vector3(r.randf_range(-0.2, 0.2), -0.5 + r.randf_range(-0.2, 0.2), 0.15 + r.randf_range(-0.2, 0.2)), Vector3.ONE * r.randf_range(0.5, 0.85), ICE.lerp(ICE_DARK, r.randf()), Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * 3.0))).name = "Boulder"


## Arms and legs of a giant in bare skin or mail, by its measures.
static func _limbs(root: Node3D, key: String, col: Color, under: Color, thick: float) -> void:
	var d: Dictionary = root.get_meta("dims")
	var up: float = d["upper"]
	var fo: float = d["fore"]
	var th: float = d["thigh"]
	var sh: float = d["shank"]
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), key + "_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0), Vector3(0.36, 0.34, 0.36) * thick, col, under, 5, 8)
			l.ovoid(Vector3(0, -up * 0.45, 0.03), Vector3(0.27 * thick, up * 0.52, 0.27 * thick), col, under, 5, 8))
		_part(BigRig.at(root, "fore_" + side), key + "_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -fo * 0.32, 0), Vector3(0.25 * thick, fo * 0.42, 0.25 * thick), col, under, 5, 8)
			l.prism(Vector3(0, -fo * 0.45, 0), Vector3(0, -fo * 0.96, 0), 0.2 * thick, 0.16 * thick, 7, col)
			l.prism(Vector3(0, -fo * 0.55, 0), Vector3(0, -fo * 0.86, 0), 0.24 * thick, 0.22 * thick, 7, IRON))
		_part(BigRig.at(root, "hand_" + side), key + "_hand", func(l: LowPoly) -> void:
			l.box(Vector3(0, -0.12 * thick, 0.02), Vector3(0.24, 0.3, 0.3) * thick, col)
			for k in 4:
				l.prism(Vector3(0.02, -0.24, -0.11 + k * 0.08) * thick, Vector3(-0.02, -0.42, -0.08 + k * 0.08) * thick, 0.05 * thick, 0.035 * thick, 5, under)
			l.prism(Vector3(0, -0.08, 0.14) * thick, Vector3(0, -0.24, 0.27) * thick, 0.05 * thick, 0.035 * thick, 5, under))
		_part(BigRig.at(root, "thigh_" + side), key + "_thigh", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -th * 0.42, 0.03), Vector3(0.34 * thick, th * 0.6, 0.36 * thick), col, under, 5, 8))
		_part(BigRig.at(root, "shank_" + side), key + "_shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0.06), Vector3(0.22, 0.22, 0.22) * thick, col.lightened(0.05), under, 4, 7)
			l.ovoid(Vector3(0, -sh * 0.38, -0.03), Vector3(0.25 * thick, sh * 0.48, 0.27 * thick), col, under, 5, 8)
			l.prism(Vector3(0, -sh * 0.45, 0), Vector3(0, -sh * 0.98, 0), 0.24 * thick, 0.22 * thick, 7, HIDE)
			for k in 3:
				l.prism(Vector3(0, -sh * (0.52 + k * 0.15), 0), Vector3(0, -sh * (0.555 + k * 0.15), 0), 0.255 * thick, 0.255 * thick, 7, HIDE.darkened(0.35)))
		_part(BigRig.at(root, "foot_" + side), key + "_foot", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.0, 0.16) * thick, Vector3(0.23, 0.17, 0.42) * thick, HIDE, HIDE.darkened(0.3), 4, 8))


# --- The ice borer --------------------------------------------------------------------------------------

const RINGS := 9

static func _borer(root: Node3D) -> void:
	for k in RINGS:
		var seg := BigRig.pivot(root, Vector3(0, 0.45, -k * 0.42), "Ring%d" % k)
		_part(seg, "bo_ring%d" % k, func(l: LowPoly) -> void:
			var r := 0.52 - k * 0.042
			l.prism(Vector3(0, 0, 0.27), Vector3(0, 0, -0.2), r * 0.86, r, 9, Color(0.5, 0.42, 0.5))
			for q in 6: # plates of ice, lapping back like tiles
				var a := TAU * q / 6.0 + k * 0.52
				var o := Vector3(sin(a), cos(a), 0)
				l.turned_box(o * r * 0.96 + Vector3(0, 0, -0.04), Vector3(r * 0.95, 0.1, 0.5), ICE.lerp(ICE_DARK, 0.25 + 0.25 * (q % 3)), Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, -0.24))
			if k % 2 == 0:
				l.prism(Vector3(0, r * 0.95, 0), Vector3(0, r * 1.75, -0.3), 0.1, 0.0, 5, ICE_PALE))
	var head := root.get_node("Ring0") as Node3D
	_part(head, "bo_mouth", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0, 0.24), Vector3(0, 0, 0.42), 0.5, 0.46, 10, Color(0.36, 0.2, 0.28))
		l.prism(Vector3(0, 0, 0.36), Vector3(0, 0, 0.44), 0.36, 0.1, 10, Color(0.1, 0.03, 0.06)))
	var drill := BigRig.pivot(head, Vector3(0, 0, 0.4), "Drill")
	_part(drill, "bo_teeth", func(l: LowPoly) -> void:
		for ring in 3:
			for q in 9 - ring * 2:
				var a := TAU * q / (9 - ring * 2) + ring * 0.3
				var o := Vector3(sin(a), cos(a), 0) * (0.42 - ring * 0.13)
				l.prism(o, o * 0.5 + Vector3(0, 0, 0.36 - ring * 0.05), 0.07 - ring * 0.012, 0.0, 4, TUSK if ring != 1 else ICE_PALE))
	_part(head, "bo_lights", func(l: LowPoly) -> void:
		for q in 5:
			var a := (q - 2) * 0.42
			l.ovoid(Vector3(sin(a) * 0.46, cos(a) * 0.46, 0.2), Vector3.ONE * 0.05, COLD, COLD, 3, 5), "glow")


static func _pose_borer(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var go := float(root.get_meta("step", 0.0)) + delta * (1.2 + speed * 1.5)
	root.set_meta("step", go)
	var k := minf(1.0, delta * 11.0)
	var under := 0.0
	var up := 0.0
	match state:
		"m_sink": under = smoothstep(0.0, 0.8, act_t)
		"m_rise":
			under = 1.0 - smoothstep(0.0, 0.7, act_t)
			up = sin(clampf(act_t / 0.9, 0.0, 1.0) * PI)
		"m_swipe": up = 1.0 if warning else -0.25
		"m_slam": up = 1.25 if warning else -0.2
	for n in RINGS:
		var seg := root.get_node("Ring%d" % n) as Node3D
		var wave := sin(go * 2.6 - n * 0.75)
		var rear := maxf(0.0, up) * maxf(0.0, 1.0 - n / 4.5)
		var y := 0.42 + maxf(0.0, wave) * 0.34 * (0.3 + 0.7 * clampf(speed / 3.0, 0.0, 1.0)) + rear * 1.35 - (0.15 if up < 0.0 and n == 0 else 0.0)
		var at := Vector3(cos(go * 1.7 - n * 0.6) * 0.13, y - under * (2.2 + 0.1 * n), -n * 0.42 + rear * n * 0.12 + (0.55 if up < 0.0 else 0.0) * maxf(0.0, 1.0 - n / 5.0))
		seg.position = seg.position.lerp(at, k)
		AstraModels._ease(seg, Vector3(-rear * (0.55 if n > 0 else 0.1) + cos(go * 2.6 - n * 0.75) * 0.2, sin(go * 1.7 - n * 0.6) * 0.16, 0), k)
	(root.get_node("Ring0/Drill") as Node3D).rotation.z += delta * (3.0 + 16.0 * (1.0 if warning or under > 0.0 else 0.0))


# --- The Winter King ------------------------------------------------------------------------------------

const KING := {"hip": 1.72, "thigh": 0.86, "shank": 0.8, "stance": 0.3, "chest": 0.5, "head": 1.16, "head_on": 0.06, "shoulder": Vector2(0.72, 0.86), "upper": 0.8, "fore": 0.76, "weight": 3.0, "sole": 0.05}

static func _king(root: Node3D) -> void:
	BigRig.build(root, KING)
	_part(BigRig.at(root, "hips"), "ki_hips", func(l: LowPoly) -> void:
		CultGear._band(l, 0.42, -0.1, Vector2(0.42, 0.34), Vector2(0.52, 0.42), IRON, IRON.darkened(0.3))
		l.prism(Vector3(0, 0.22, 0.38), Vector3(0, 0.22, 0.48), 0.15, 0.12, 6, ICE)
		for k in 8:
			var a := TAU * k / 8.0
			l.turned_box(Vector3(sin(a) * 0.52, -0.3, cos(a) * 0.43), Vector3(0.32, 0.66, 0.06), IRON.lightened(0.05 * (k % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.16))
			l.prism(Vector3(sin(a) * 0.57, -0.6, cos(a) * 0.49), Vector3(sin(a) * 0.58, -0.82, cos(a) * 0.5), 0.05, 0.0, 4, ICE_PALE))
	_part(BigRig.at(root, "chest"), "ki_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.5, 0.02), Vector3(0.6, 0.62, 0.44), IRON, IRON.darkened(0.35), 6, 10)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.24, 0.58, 0.4), Vector3(0.44, 0.62, 0.1), IRON_PALE, Basis(Vector3.UP, s * 0.42))
			for k in 3:
				l.turned_box(Vector3(s * 0.2, 0.1 - k * 0.14, 0.42 - k * 0.02), Vector3(0.36, 0.1, 0.07), IRON.lightened(0.09), Basis(Vector3.UP, s * 0.3))
		l.prism(Vector3(0, 0.92, 0), Vector3(0, 1.08, 0), 0.36, 0.26, 9, IRON_PALE)
		var r := RandomNumberGenerator.new()
		r.seed = 8
		for k in 22: # a mantle of ice standing up off the shoulders
			var a := lerpf(1.1, TAU - 1.1, k / 21.0)
			var from := Vector3(sin(a) * 0.55, 0.92, cos(a) * 0.36)
			l.prism(from, from + Vector3(sin(a) * 0.3, r.randf_range(0.35, 0.8), cos(a) * 0.3 - 0.05), 0.1, 0.0, 5, ICE.lerp(ICE_DARK, r.randf()))
		for k in 7: # the cloak: the banners of those who came before him, frozen stiff
			var x := (k - 3) * 0.24
			l.turned_box(Vector3(x, -0.25 - 0.06 * (k % 2), -0.48 - 0.05 * (3 - absi(k - 3))), Vector3(0.25, 2.3 - 0.12 * absi(k - 3), 0.04), (BANNERS[k % 3] as Color).lerp(RIME, 0.18), Basis(Vector3.UP, x * -0.6) * Basis(Vector3.RIGHT, 0.12))
			l.prism(Vector3(x, -1.32, -0.62), Vector3(x, -1.62, -0.66), 0.08, 0.0, 4, ICE_PALE))
	_part(BigRig.at(root, "chest"), "ki_heart", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.56, 0.4), Vector3(0, 0.82, 0.46), 0.1, 0.0, 6, COLD)
		l.prism(Vector3(0, 0.56, 0.4), Vector3(0, 0.3, 0.46), 0.1, 0.0, 6, COLD), "crystal")
	_part(BigRig.at(root, "head"), "ki_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.22, 0.02), Vector3(0.27, 0.34, 0.3), IRON, IRON.darkened(0.3), 6, 10)
		l.box(Vector3(0, 0.24, 0.29), Vector3(0.34, 0.07, 0.05), Color(0.02, 0.03, 0.05))
		l.box(Vector3(0, 0.1, 0.3), Vector3(0.07, 0.3, 0.06), IRON_PALE)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.17, 0.06, 0.24), Vector3(0.2, 0.32, 0.07), IRON_PALE, Basis(Vector3.UP, s * 0.5))
			# The antlers of his crown, ice where they fork.
			var root_at := Vector3(s * 0.2, 0.42, 0.0)
			var mid := Vector3(s * 0.58, 0.86, -0.08)
			var tip := Vector3(s * 0.62, 1.42, 0.08)
			MapAstra.rib(l, MapAstra.bend(root_at, mid, tip, 6), 0.065, 0.025, TUSK.darkened(0.1), Color(0, 0, 0, 0), 5)
			for q: Array in [[0.35, Vector3(0.12, 0.34, 0.24)], [0.6, Vector3(0.34, 0.24, 0.05)], [0.8, Vector3(-0.1, 0.32, 0.26)]]:
				var o := root_at.lerp(mid, q[0]).lerp(mid.lerp(tip, q[0]), q[0])
				l.prism(o, o + Vector3(s * (q[1] as Vector3).x, (q[1] as Vector3).y, (q[1] as Vector3).z), 0.035, 0.0, 5, ICE)
		for k in 9:
			var a := TAU * k / 9.0
			l.prism(Vector3(sin(a) * 0.27, 0.42, cos(a) * 0.29), Vector3(sin(a) * 0.32, 0.72 + 0.12 * (k % 2), cos(a) * 0.34), 0.05, 0.0, 4, ICE_PALE)
		for k in 7:
			var a := (k - 3) * 0.26
			l.prism(Vector3(sin(a) * 0.2, -0.06, 0.12 + cos(a) * 0.17), Vector3(sin(a) * 0.24, -0.42 - 0.08 * (k % 2), 0.2 + cos(a) * 0.17), 0.05, 0.0, 4, RIME))
	_part(BigRig.at(root, "head"), "ki_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.1, 0.25, 0.31), Vector3(0.05, 0.025, 0.02), COLD, COLD, 3, 6), "glow")
	_limbs(root, "ki", IRON.lightened(0.05), IRON.darkened(0.25), 0.74)
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "ki_pauldron_" + side, func(l: LowPoly) -> void:
			var s := 1.0 if side == "l" else -1.0
			for k in 3:
				l.ovoid(Vector3(s * (0.05 + k * 0.03), 0.1 - k * 0.13, 0), Vector3(0.34 - k * 0.03, 0.16, 0.34 - k * 0.02), IRON_PALE.darkened(0.12 * k), IRON, 4, 9)
			for k in 3:
				l.prism(Vector3(s * 0.12, 0.2, -0.14 + k * 0.14), Vector3(s * (0.42 + 0.06 * (k % 2)), 0.56, -0.2 + k * 0.18), 0.06, 0.0, 5, ICE))
	_part(BigRig.at(root, "hand_r"), "ki_sword", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, -0.42), Vector3(0, -0.1, 0.24), 0.045, 0.045, 6, HIDE)
		l.ovoid(Vector3(0, -0.1, -0.48), Vector3(0.09, 0.09, 0.09), IRON_PALE, IRON, 3, 6)
		l.box(Vector3(0, -0.1, 0.28), Vector3(0.12, 0.72, 0.1), IRON_PALE)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(0, -0.1 + s * 0.34, 0.28), Vector3(0, -0.1 + s * 0.44, 0.46), 0.05, 0.0, 5, ICE))
	_part(BigRig.at(root, "hand_r"), "ki_blade", func(l: LowPoly) -> void:
		l.gable(Vector3(0, 0.06, 0.32), Vector3(0, -0.26, 0.32), Vector3(0, 0.03, 2.35), ICE_PALE)
		l.gable(Vector3(0, -0.26, 0.32), Vector3(0, -0.2, 2.1), Vector3(0, 0.03, 2.35), ICE)
		l.prism(Vector3(0, -0.1, 0.32), Vector3(0, -0.08, 2.7), 0.09, 0.0, 4, ICE.lightened(0.15))
		for k in 5:
			l.prism(Vector3(0, -0.24, 0.6 + k * 0.32), Vector3(0, -0.36 - 0.04 * (k % 2), 0.78 + k * 0.32), 0.05, 0.0, 4, ICE_PALE), "crystal")


# --- The steppe pony --------------------------------------------------------------------------------------

const PONY_SIZE := 1.12

## A shaggy horse of the steppe in felt and bronze, on the bear's joints (MesenllaModels._quadruped), so its
## rider sits it as the Woodland Cavalry sit theirs.
static func pony() -> Node3D:
	var root := Node3D.new()
	root.name = "SteppePony"
	const COAT := Color(0.5, 0.4, 0.32)
	const DARK := Color(0.2, 0.15, 0.14)
	const FELT := Color(0.52, 0.15, 0.13)
	const BRONZE := Color(0.7, 0.5, 0.22)
	MesenllaModels._quadruped(root, "steppe_pony", {
		"hip": Vector3(0, 1.0, -0.52), "neck": Vector3(0, 1.28, 0.55), "shoulder": Vector3(0, 0.98, 0.42), "width": 0.19, "upper_len": 0.46, "lower_len": 0.42,
		"torso": func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 1.08, -0.38), Vector3(0.31, 0.33, 0.44), COAT, DARK.lightened(0.12), 6, 10)
			l.ovoid(Vector3(0, 1.08, 0.22), Vector3(0.3, 0.34, 0.5), COAT, DARK.lightened(0.12), 6, 10)
			l.prism(Vector3(0, 1.12, 0.4), Vector3(0, 1.45, 0.72), 0.24, 0.16, 8, COAT)
			# The felt under the saddle, its fringe, the high wooden saddle and the girth.
			l.box(Vector3(0, 1.38, -0.12), Vector3(0.52, 0.05, 0.78), FELT)
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * 0.31, 1.16, -0.12), Vector3(0.04, 0.44, 0.76), FELT, Vector3(0, 0, s * -8.0))
				l.box(Vector3(s * 0.335, 1.02, -0.12), Vector3(0.035, 0.07, 0.78), BRONZE)
				for k in 6:
					l.prism(Vector3(s * 0.34, 0.96, -0.44 + k * 0.13), Vector3(s * 0.35, 0.82, -0.44 + k * 0.13), 0.02, 0.0, 3, FELT.darkened(0.3))
			l.box(Vector3(0, 1.44, -0.12), Vector3(0.36, 0.08, 0.46), Color(0.34, 0.2, 0.12))
			l.box(Vector3(0, 1.55, -0.34), Vector3(0.34, 0.2, 0.06), Color(0.34, 0.2, 0.12), Vector3(-14, 0, 0))
			l.box(Vector3(0, 1.54, 0.1), Vector3(0.22, 0.2, 0.06), Color(0.34, 0.2, 0.12), Vector3(14, 0, 0)),
		"head": func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.0, 0.0), Vector3(0, 0.42, 0.24), 0.18, 0.13, 8, COAT)
			l.prism(Vector3(0, 0.44, 0.16), Vector3(0, 0.2, 0.62), 0.14, 0.09, 8, COAT)
			l.ovoid(Vector3(0, 0.19, 0.62), Vector3(0.09, 0.08, 0.08), DARK, DARK, 3, 7)
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 0.07, 0.52, 0.16), Vector3(s * 0.1, 0.68, 0.14), 0.04, 0.0, 4, COAT)
				l.prism(Vector3(s * 0.13, 0.34, 0.34), Vector3(s * 0.12, 0.22, 0.52), 0.018, 0.018, 4, BRONZE)
			for k in 7:
				var q := k / 6.0
				l.prism(Vector3(0, 0.02 + q * 0.5, -0.16 + q * 0.26), Vector3(0.05 * (1 if k % 2 else -1), 0.0 + q * 0.42, -0.36 + q * 0.2), 0.055, 0.0, 4, DARK)
			l.prism(Vector3(0, 0.56, 0.2), Vector3(0, 0.36, 0.4), 0.05, 0.0, 4, DARK)
			l.box(Vector3(0, 0.36, 0.42), Vector3(0.26, 0.05, 0.05), BRONZE),
		"jaw_at": Vector3(0, 0.2, 0.36),
		"jaw": func(l: LowPoly) -> void: l.prism(Vector3(0, -0.02, 0), Vector3(0, -0.06, 0.22), 0.07, 0.05, 6, COAT.darkened(0.15)),
		"eyes": func(l: LowPoly) -> void:
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 0.115, 0.39, 0.32), Vector3(0.02, 0.025, 0.025), COLD, COLD, 3, 5),
		"tail_at": Vector3(0, 1.2, -0.74), # (in the rump: it hung in the air behind it)
		"tail": func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, 0.05), Vector3(0, -0.06, -0.14), 0.065, 0.055, 6, COAT.darkened(0.25)) # the dock
			for k in 7:
				var side := (k - 3) * 0.028
				var fall := 0.5 + 0.09 * (3 - absi(k - 3)) + 0.05 * (k % 2)
				l.prism(Vector3(side * 0.6, -0.03, -0.12), Vector3(side * 1.5, -0.32, -0.21), 0.05, 0.055, 4, DARK)
				l.prism(Vector3(side * 1.5, -0.3, -0.21), Vector3(side * 2.4, -0.3 - fall, -0.16 - 0.02 * (k % 3)), 0.055, 0.008, 4, DARK.lightened(0.04 * (k % 2))),
		"upper_front": func(l: LowPoly) -> void: l.prism(Vector3(0, 0.12, 0), Vector3(0, -0.46, 0), 0.13, 0.075, 7, COAT),
		"upper_hind": func(l: LowPoly) -> void: l.prism(Vector3(0, 0.12, 0), Vector3(0, -0.46, 0), 0.17, 0.08, 7, COAT),
		"lower": func(l: LowPoly) -> void: l.prism(Vector3(0, 0.02, 0), Vector3(0, -0.42, 0), 0.07, 0.045, 6, COAT.darkened(0.3)),
		"paw": func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.05, -0.01), Vector3(0, -0.05, 0.01), 0.07, 0.085, 7, DARK)
			for k in 5:
				var a := TAU * k / 5.0
				l.prism(Vector3(sin(a) * 0.05, 0.08, cos(a) * 0.05), Vector3(sin(a) * 0.1, -0.03, cos(a) * 0.1), 0.03, 0.0, 3, COAT.lightened(0.15))})
	BigRig.pivot(root.get_node("Rig/Hind/Torso") as Node3D, Vector3(0, 0.5, 0.4), "Saddle")
	root.scale = Vector3.ONE * PONY_SIZE
	return root


## A horse's gaits, by how fast it goes: a walk of four beats, a trot of two, a gallop of three and a moment with
## no foot on the ground. When each leg comes down (hind left, hind right, fore left, fore right; of a stride), how
## much of the stride a hoof stays down, how far a leg reaches, how high it folds.
const GAITS := [
	{"at": 1.4, "beats": [0.0, 0.5, 0.25, 0.75], "down": 0.62, "reach": 0.36, "fold": 0.75},
	{"at": 3.8, "beats": [0.0, 0.5, 0.5, 1.0], "down": 0.46, "reach": 0.48, "fold": 1.15},
	{"at": 6.6, "beats": [0.0, 0.14, 0.42, 0.58], "down": 0.32, "reach": 0.66, "fold": 1.65}]
const PONY_LEGS := ["LegBL", "LegBR", "LegFL", "LegFR"]
const PONY_UPPER := 0.46
const PONY_LOWER := 0.47 # with its hoof


## The steppe pony under its rider. Its stride is as long as the ground it covers, so no hoof slides, and the
## lowest hoof is always on the ground; it leans to the slope it is on.
static func ride_pony(z: Zombie, mount: Node3D, delta: float, pace: float, rider_anim: String) -> void:
	var rig := mount.get_node("Rig") as Node3D
	var hind := rig.get_node("Hind") as Node3D
	var torso := hind.get_node("Torso") as Node3D
	var head := torso.get_node("Head") as Node3D
	var tail := torso.get_node("Tail") as Node3D
	var now := z.world.now + float(z.net_id) * 0.37
	var going := float(mount.get_meta("going", 0.0))
	going = lerpf(going, pace, minf(1.0, delta * 5.0))
	mount.set_meta("going", going)
	# The gait between the two it is nearest to.
	var n := 0 if going < (GAITS[1]["at"] as float) else 1
	var k := smoothstep(0.0, 1.0, clampf((going - (GAITS[n]["at"] as float)) / ((GAITS[n + 1]["at"] as float) - (GAITS[n]["at"] as float)), 0.0, 1.0))
	var down := lerpf(GAITS[n]["down"], GAITS[n + 1]["down"], k)
	var move := smoothstep(0.1, 0.9, going)
	var reach := lerpf(GAITS[n]["reach"], GAITS[n + 1]["reach"], k) * move
	var fold := lerpf(GAITS[n]["fold"], GAITS[n + 1]["fold"], k) * move
	var gallop := clampf((going - 4.2) / 2.2, 0.0, 1.0)
	var long := (PONY_UPPER + PONY_LOWER) * PONY_SIZE * z._scale
	var strides := going * down / maxf(0.2, 2.0 * long * sin(maxf(reach, 0.2)))
	var phase := fmod(float(mount.get_meta("phase", randf())) + delta * strides, 1.0)
	mount.set_meta("phase", phase)
	var beat := TAU * phase
	var rear := 1.0 if rider_anim == "RideBrandish" else 0.0
	rear = lerpf(float(mount.get_meta("rear", 0.0)), rear, minf(1.0, delta * 6.0))
	mount.set_meta("rear", rear)
	var rock := 0.085 * gallop * sin(beat + 0.9) + 0.02 * move * sin(beat * 2.0)
	var lowest := -INF
	for i in 4:
		var leg := rig.get_node(PONY_LEGS[i]) as Node3D if i < 2 else torso.get_node(PONY_LEGS[i]) as Node3D
		var u := fposmod(phase - lerpf(GAITS[n]["beats"][i], GAITS[n + 1]["beats"][i], k), 1.0)
		var swing := 0.0
		var knee := 0.0
		var hoof := 0.0
		if u < down: # on the ground, carried back under it
			var s := u / down
			swing = lerpf(-reach, reach, s)
			knee = 0.1 * reach * sin(PI * s)
			hoof = 0.5 * reach * s
		else: # folded, brought forward, and put down
			var s := (u - down) / (1.0 - down)
			swing = lerpf(reach, -reach, smoothstep(0.05, 0.95, s))
			knee = fold * sin(PI * pow(s, 0.8)) * (1.0 if i > 1 else 0.85)
			hoof = 0.9 * fold * sin(PI * minf(1.0, s * 1.15)) * 0.6
		if move < 0.5: # standing: a hind hoof rested on its toe, a foreleg that paws now and then
			var idle := 1.0 - move
			if i == int(now * 0.13) % 2:
				knee += 0.4 * idle
				swing -= 0.2 * idle
				hoof += 0.55 * idle
			elif i == 3 and fmod(now, 7.0) < 1.0:
				swing -= 0.5 * idle * sin(PI * fmod(now, 7.0))
				knee += 0.9 * idle * sin(PI * fmod(now, 7.0))
		if i > 1 and rear > 0.01: # up, its forelegs striking at the air
			var strike := sin(now * 7.0 + i * 1.9)
			swing = lerpf(swing, -0.9 + 0.35 * strike, rear)
			knee = lerpf(knee, 1.35 - 0.5 * strike, rear)
			hoof = lerpf(hoof, 0.7, rear)
		elif rear > 0.01:
			swing = lerpf(swing, 0.18 if i == 0 else -0.12, rear)
			knee = lerpf(knee, 0.25, rear)
		leg.rotation = Vector3(swing, 0, 0)
		(leg.get_node("Knee") as Node3D).rotation.x = knee
		(leg.get_node("Knee/Paw") as Node3D).rotation.x = hoof
		var tip := rock if i > 1 else 0.0
		lowest = maxf(lowest, PONY_UPPER * cos(swing + tip) + PONY_LOWER * cos(swing + knee + tip) - tip * 0.94 if i > 1 else PONY_UPPER * cos(swing) + PONY_LOWER * cos(swing + knee))
	# The lowest hoof stands on the ground; at a gallop, once in a stride, none does.
	var leap := 0.1 * gallop * maxf(0.0, sin(TAU * (phase - 0.78) * 1.6)) if phase > 0.78 else 0.0
	rig.position.y = lowest - (PONY_UPPER + PONY_LOWER) + leap
	hind.rotation.x = rock - 0.62 * rear
	torso.rotation.z = 0.02 * move * sin(beat)
	head.rotation.x = lerpf(0.16 * sin(now * 0.7) * (1.0 - move), 0.3 * gallop - rock * 1.3 + 0.07 * move * sin(beat * 2.0 + 0.6), move) + 0.35 * rear
	head.rotation.y = 0.22 * sin(now * 0.43) * (1.0 - move)
	tail.rotation = Vector3(0.18 * move + 0.75 * gallop + 0.12 * sin(beat), 0, 0.12 * sin(now * 2.1) + 0.1 * move * sin(beat))
	# It lies along the slope, up and down hill, and a little across it.
	var out := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 0.7
	var side := Vector3(out.z, 0, -out.x)
	var climb := atan2(z.world.ground_at(z.position + out) - z.world.ground_at(z.position - out), 1.4)
	var bank := atan2(z.world.ground_at(z.position + side) - z.world.ground_at(z.position - side), 1.4)
	mount.rotation.x = lerp_angle(mount.rotation.x, clampf(-climb, -0.6, 0.6), minf(1.0, delta * 9.0))
	mount.rotation.z = lerp_angle(mount.rotation.z, clampf(bank, -0.4, 0.4) * 0.45, minf(1.0, delta * 9.0))


# --- All of them ------------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	var warning := z.is_warning()
	var speed := moving if moving > 0.05 else 0.0
	match z.model_id:
		"mammoth": _pose_mammoth(root, state, warning, act_t, t, speed, delta)
		"ice_borer": _pose_borer(root, state, warning, act_t, t, speed, delta)
		"frost_giant":
			BigRig.pose(root, state, warning, act_t, t, speed, delta)
			# Its boulder leaves with the throw, and another has grown there before the next.
			(BigRig.at(root, "hand_r").get_node("Boulder") as Node3D).scale = Vector3.ONE * (0.01 if state == "m_throw" and not warning else minf(1.0, act_t * 1.2 + (0.0 if state == "m_throw" else 0.4)))
		"winter_king": BigRig.pose(root, state, warning, act_t, t, speed, delta)


static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(_z: Zombie, _root: Node3D) -> void:
	pass


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var f := clampf(k / death_time(z.model_id), 0.0, 1.0)
	match z.model_id:
		"mammoth":
			# Its forelegs go first; then it rolls on its side, and the ground knows it.
			var rig := root.get_node("Rig") as Node3D
			_pose_mammoth(root, "", false, k, 0.0, 0.0, delta * 0.3)
			var kneel := smoothstep(0.0, 0.28, f)
			var roll := smoothstep(0.3, 0.6, f)
			rig.rotation = Vector3(0.24 * kneel * (1.0 - roll), 0, float(root.get_meta("side", 1.0)) * roll * roll * 1.35)
			rig.position.y = -0.55 * kneel * (1.0 - roll) - smoothstep(0.82, 1.0, f) * 2.2
			if roll > 0.95 and not root.has_meta("landed"):
				root.set_meta("landed", true)
				z.world.fx_dust(z.position, 4.0)
				z.world.sfx_at("earth_slam", z.position, 3.0)
		"ice_borer":
			_pose_borer(root, "", false, k, 0.0, 0.0, delta * 0.2)
			for n in RINGS:
				var seg := root.get_node("Ring%d" % n) as Node3D
				seg.position.y = lerpf(seg.position.y, 0.2 - smoothstep(0.7, 1.0, f), minf(1.0, delta * 8.0))
				seg.rotation.z = lerpf(seg.rotation.z, 1.4 * (1.0 if n % 2 else 0.6), minf(1.0, delta * 5.0))
		_: BigRig.fall(z, root, f, delta)


static func restore(root: Node3D) -> void:
	if root.has_meta("dims"):
		BigRig.restore(root)
	if root.has_meta("landed"):
		root.remove_meta("landed")
	var rig := root.get_node_or_null("Rig") as Node3D
	if rig:
		rig.rotation = Vector3.ZERO
		rig.position = Vector3.ZERO
