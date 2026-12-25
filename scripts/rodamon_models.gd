class_name RodamonModels
extends RefCounted
## The great creatures of Rodamón's roads (docs/RODAMON.md), built from parts on pivots and facing +Z:
##   ram_rider     a mountain ram and the masked drover who grew up on its back, his lance along its neck (QuadRig)
##   ibex_king     the lord of the Gorge: an ibex as tall as a house door, its horns ringed with the gold of herds
##   mudback       a river beast as long as a cart, reeds growing in the mud of its back
##   marrow_hound  a hound that has eaten nothing but bones, and wears them
##   thunder_bull  what lightning leaves on the Storm Steppe: a bull of cloud, its horns still lit
##   bonepicker    the vulture of the Boneyard, bald and collared, with wings to shade a house (a rig of its own)
##   great_drover  the master of the Chained One, under the skull of an ox (BigRig)

const KINDS := ["ram_rider", "ibex_king", "mudback", "marrow_hound", "thunder_bull", "bonepicker", "great_drover"]
const DEATH_TIMES := {"ram_rider": 1.9, "ibex_king": 3.0, "mudback": 2.2, "marrow_hound": 1.5, "thunder_bull": 2.0, "bonepicker": 2.8, "great_drover": 3.8}
const BONE := Color(0.8, 0.75, 0.62)
const BONE_DARK := Color(0.5, 0.44, 0.35)
const HORN := Color(0.46, 0.37, 0.26)
const HORN_DARK := Color(0.26, 0.2, 0.15)
const WOOL := Color(0.56, 0.48, 0.36)
const WOOL_DARK := Color(0.31, 0.25, 0.19)
const IRON := Color(0.2, 0.2, 0.24)
const STEEL := Color(0.55, 0.57, 0.62)
const GOLD := Color(0.86, 0.6, 0.22)
const LEATHER := Color(0.36, 0.22, 0.13)
const LEATHER_DARK := Color(0.19, 0.12, 0.08)
const RED := Color(0.56, 0.13, 0.09)
const DARK := Color(0.04, 0.035, 0.035)

const RAM := {"tall": 1.02, "fore": 0.46, "hind": -0.5, "stance": 0.24, "thigh": 0.56, "shank": 0.54, "neck": Vector3(0, 0.28, 0.6), "head": Vector3(0, 0.44, 0.3), "tail": 1, "tail_at": Vector3(0, 0.2, -0.78), "tail_long": 0.2, "stride": 1.15, "weight": 1.6}
const IBEX := {"tall": 1.92, "fore": 0.88, "hind": -0.95, "stance": 0.46, "thigh": 1.04, "shank": 1.02, "neck": Vector3(0, 0.55, 1.12), "head": Vector3(0, 0.86, 0.56), "tail": 1, "tail_at": Vector3(0, 0.36, -1.46), "tail_long": 0.4, "stride": 2.2, "weight": 2.4}
const MUD := {"tall": 0.62, "fore": 0.95, "hind": -0.9, "stance": 0.72, "thigh": 0.38, "shank": 0.4, "neck": Vector3(0, 0.02, 1.35), "head": Vector3(0, 0.05, 0.4), "jaw": Vector3(0, -0.12, 0.0), "tail": 4, "tail_at": Vector3(0, 0.0, -1.4), "tail_long": 0.72, "tail_down": 0.12, "stride": 0.95, "weight": 2.6}
const HOUND := {"tall": 0.84, "fore": 0.42, "hind": -0.44, "stance": 0.18, "thigh": 0.44, "shank": 0.46, "neck": Vector3(0, 0.14, 0.5), "head": Vector3(0, 0.2, 0.3), "jaw": Vector3(0, -0.08, 0.02), "tail": 3, "tail_at": Vector3(0, 0.1, -0.6), "tail_long": 0.24, "tail_down": 0.7, "stride": 1.05, "weight": 1.0}
const BULL := {"tall": 1.42, "fore": 0.72, "hind": -0.8, "stance": 0.4, "thigh": 0.74, "shank": 0.76, "neck": Vector3(0, 0.3, 1.0), "head": Vector3(0, 0.02, 0.62), "jaw": Vector3(0, -0.24, 0.1), "tail": 2, "tail_at": Vector3(0, 0.3, -1.24), "tail_long": 0.5, "tail_down": 1.0, "stride": 1.6, "weight": 2.8}
const DROVER := {"hip": 1.72, "thigh": 0.86, "shank": 0.88, "stance": 0.4, "chest": 0.62, "head": 1.12, "head_on": 0.18, "shoulder": Vector2(0.78, 0.82), "upper": 0.78, "fore": 0.82, "weight": 2.4}


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	return GelmarModels._part(parent, "rod_" + key, build, look, at)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"ram_rider": _ram(root, false)
		"ibex_king": _ram(root, true)
		"mudback": _mudback(root)
		"marrow_hound": _hound(root)
		"thunder_bull": _bull(root)
		"bonepicker": _vulture(root)
		"great_drover": _drover(root)
	return root


# --- The ram and its rider, and the Ibex King -------------------------------------------------------------------

static func _ram(root: Node3D, king: bool) -> void:
	QuadRig.build(root, IBEX if king else RAM)
	var g := 1.9 if king else 1.0 # everything is told for the ram
	var k := "ibex_" if king else "ram_"
	var coat := Color(0.4, 0.34, 0.3) if king else WOOL
	var under := Color(0.2, 0.165, 0.15) if king else WOOL_DARK
	_part(QuadRig.body(root), k + "body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.08, -0.32) * g, Vector3(0.37, 0.4, 0.5) * g, coat, under, 6, 11)
		l.ovoid(Vector3(0, 0.14, 0.34) * g, Vector3(0.4, 0.46, 0.44) * g, coat.lightened(0.04), under, 6, 11)
		var r := RandomNumberGenerator.new()
		r.seed = 21
		for q in 64: # its fleece, in locks
			var a := r.randf_range(-2.0, 2.0)
			var z := r.randf_range(-0.76, 0.66)
			var from := Vector3(sin(a) * 0.38, 0.1 + cos(a) * 0.4, z) * g
			var c := coat.lerp(under, r.randf() * 0.8)
			c.a = 0.55
			l.prism(from, from + Vector3(sin(a) * 0.1, -0.2 - 0.06 * absf(a), r.randf_range(-0.08, 0.02)) * g, 0.075 * g, 0.01 * g, 4, c)
		if king: # what was left in him by those who tried
			for q in 5:
				var s := 1.0 if q % 2 else -1.0
				var from := Vector3(s * 0.24, 0.42, -0.5 + q * 0.2) * g
				l.prism(from, from + Vector3(s * 0.22, 0.5 + 0.1 * (q % 3), -0.2) * g, 0.018 * g, 0.018 * g, 5, LEATHER)
				if q % 2 == 0:
					l.gable(from + Vector3(s * 0.2, 0.46, -0.18) * g, from + Vector3(s * 0.19, 0.3, -0.16) * g, from + Vector3(s * 0.24, 0.34, -0.42) * g, RED), "fur")
	_part(root.get_node("Rig/Body/Neck"), k + "neck", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, -0.12) * g, Vector3(0, 0.44, 0.24) * g, 0.27 * g, 0.17 * g, 9, coat)
		for q in 14:
			var a := (q - 6.5) * 0.3
			var from := Vector3(sin(a) * 0.2, 0.12 + 0.1 * (q % 3), 0.12 + cos(a) * 0.12) * g
			var c := coat.lerp(under, 0.2 * (q % 4))
			c.a = 0.55
			l.prism(from, from + Vector3(sin(a) * 0.06, -0.34, 0.1) * g, 0.07 * g, 0.01 * g, 4, c)
		if king: # collars of gold: one for each herd
			for q in 3:
				l.prism(Vector3(0, 0.06 + q * 0.13, 0.0 + q * 0.085) * g, Vector3(0, 0.1 + q * 0.13, 0.026 + q * 0.085) * g, (0.27 - q * 0.028) * g, (0.262 - q * 0.028) * g, 12, GOLD), "fur")
	_part(QuadRig.head(root), k + "head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.02) * g, Vector3(0.16, 0.18, 0.2) * g, coat, under, 5, 9)
		l.prism(Vector3(0, 0.0, 0.1) * g, Vector3(0, -0.1, 0.44) * g, 0.14 * g, 0.085 * g, 8, under.lightened(0.08))
		l.ovoid(Vector3(0, -0.1, 0.44) * g, Vector3(0.085, 0.07, 0.06) * g, DARK, DARK, 3, 7)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.2, 0.06, -0.06) * g, Vector3(0.12, 0.03, 0.055) * g, coat, under, 3, 6, Basis(Vector3.BACK, -s * 0.3))
			if king: # an ibex's: up, and back over its shoulders, ridged, tipped with gold
				var p := MapAstra.bend(Vector3(s * 0.08, 0.14, -0.02) * g, Vector3(s * 0.34, 1.35, 0.1) * g, Vector3(s * 0.62, 0.72, -1.05) * g, 12)
				MapAstra.rib(l, p, 0.115 * g, 0.03 * g, HORN, HORN_DARK, 7)
				for q in 4:
					l.prism(p[2 + q * 2], (p[2 + q * 2] as Vector3).lerp(p[3 + q * 2], 0.35), (0.128 - q * 0.016) * g, (0.126 - q * 0.016) * g, 8, GOLD)
				l.prism(p[11], (p[12] as Vector3) + ((p[12] as Vector3) - (p[11] as Vector3)), 0.045 * g, 0.0, 6, GOLD)
			else: # a ram's: once round, and out
				var p := []
				for q in 13:
					var a := -0.6 + q * 0.47
					var rr := 0.25 - q * 0.011
					p.append(Vector3(s * (0.13 + q * 0.018), 0.08 + cos(a) * rr, -0.14 - sin(a) * rr))
				MapAstra.rib(l, p, 0.085, 0.022, HORN, HORN_DARK, 6)
				l.prism(p[11], (p[12] as Vector3) + ((p[12] as Vector3) - (p[11] as Vector3)) * 0.8, 0.035, 0.0, 5, STEEL)
		if not king: # a plate of iron on its brow
			l.turned_box(Vector3(0, 0.12, 0.16), Vector3(0.2, 0.2, 0.04), IRON, Basis(Vector3.RIGHT, -0.5)), "fur")
	_part(QuadRig.head(root), k + "eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.135, 0.06, 0.1) * g, Vector3(0.02, 0.025, 0.035) * g, Color(1.0, 0.75, 0.2), Color(1.0, 0.5, 0.1), 3, 6), "glow")
	_part(root.get_node("Rig/Body/Neck/Head/Jaw"), k + "jaw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.03, 0.02) * g, Vector3(0, -0.09, 0.32) * g, 0.075 * g, 0.045 * g, 6, under)
		for q in 5:
			l.prism(Vector3((q - 2) * 0.02, -0.08, 0.2) * g, Vector3((q - 2) * 0.03, -0.34 - 0.05 * (q % 2) - (0.2 if king else 0.0), 0.2) * g, 0.035 * g, 0.004 * g, 4, coat.lightened(0.15)), "fur")
	_part(root.get_node("Rig/Body/Tail0"), k + "tail", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, -0.05, -0.05) * g, Vector3(0.06, 0.14, 0.07) * g, coat.lightened(0.1), under, 4, 6), "fur")
	_legs(root, k, coat.darkened(0.12), under, g, 0.13, 0.062, DARK)
	if not king:
		_rider(root)


static func _legs(root: Node3D, key: String, col: Color, under: Color, g: float, thick: float, thin: float, hoof: Color, claws := 0) -> void:
	var d: Dictionary = root.get_meta("quad")
	for i in 4:
		var fore := i < 2
		var leg := QuadRig.leg(root, i)
		_part(leg, key + ("fore" if fore else "hind"), func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -float(d["thigh"]) * 0.2, 0), Vector3(thick * 1.25, float(d["thigh"]) * 0.56, thick * (1.5 if fore else 2.0)) * Vector3(g, 1, g), col, under, 5, 8)
			l.prism(Vector3(0, -float(d["thigh"]) * 0.4, 0), Vector3(0, -float(d["thigh"]), 0), thick * g, thin * 1.2 * g, 7, col))
		_part(leg.get_node("Shank"), key + "shank", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3.ONE * thin * 1.35 * g, col, under, 4, 7)
			l.prism(Vector3.ZERO, Vector3(0, -float(d["shank"]) + thin * g, 0), thin * 1.1 * g, thin * 0.85 * g, 7, under))
		_part(leg.get_node("Shank/Foot"), key + "foot", func(l: LowPoly) -> void:
			if claws == 0:
				for s: float in [-1.0, 1.0]:
					l.prism(Vector3(s * thin * 0.5, thin * 1.1, 0) * g, Vector3(s * thin * 0.6, 0.0, thin * 0.5) * g, thin * 0.72 * g, thin * 0.8 * g, 5, hoof)
			else:
				l.ovoid(Vector3(0, thin * 0.6, thin * 0.7) * g, Vector3(thin * 1.6, thin * 0.75, thin * 2.1) * g, under, under.darkened(0.2), 3, 7)
				for q in claws:
					var x := (q - (claws - 1) * 0.5) * thin * 1.0
					l.prism(Vector3(x, thin * 0.5, thin * 2.0) * g, Vector3(x * 1.2, 0.0, thin * 3.4) * g, thin * 0.36 * g, 0.0, 4, hoof))


static func _rider(root: Node3D) -> void:
	var seat := BigRig.pivot(QuadRig.body(root), Vector3(0, 0.5, 0.02), "Rider")
	_part(seat, "rr_body", func(l: LowPoly) -> void:
		CultGear._band(l, 0.42, -0.04, Vector2(0.24, 0.17), Vector2(0.22, 0.19), LEATHER, LEATHER_DARK)
		l.ovoid(Vector3(0, 0.44, 0), Vector3(0.27, 0.12, 0.18), RED, RED.darkened(0.4), 4, 9)
		CultGear._band(l, 0.06, -0.02, Vector2(0.235, 0.205), Vector2(0.235, 0.205), IRON, IRON)
		for s: float in [-1.0, 1.0]: # his legs hold it
			l.prism(Vector3(s * 0.16, -0.02, 0.02), Vector3(s * 0.45, -0.3, 0.22), 0.1, 0.075, 7, LEATHER_DARK.lightened(0.06))
			l.prism(Vector3(s * 0.45, -0.3, 0.22), Vector3(s * 0.42, -0.68, 0.04), 0.075, 0.055, 7, LEATHER)
			l.box(Vector3(s * 0.42, -0.72, 0.12), Vector3(0.1, 0.09, 0.24), LEATHER_DARK)
			l.ovoid(Vector3(s * 0.29, 0.46, 0), Vector3(0.12, 0.09, 0.12), BONE, BONE_DARK, 3, 7) # the blade bone of a ram, for a shoulder
		l.ovoid(Vector3(0, -0.04, -0.02), Vector3(0.36, 0.07, 0.38), RED.darkened(0.2), LEATHER_DARK, 3, 9) # the saddle cloth
		for q in 5:
			l.turned_box(Vector3((q - 2) * 0.09, 0.2, -0.2), Vector3(0.1, 0.62, 0.03), RED.darkened(0.12 * (q % 2)), Basis(Vector3.RIGHT, 0.32)))
	var head := BigRig.pivot(seat, Vector3(0, 0.62, 0.02), "RiderHead")
	_part(head, "rr_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.1, 0), Vector3(0.15, 0.19, 0.16), LEATHER_DARK, DARK, 5, 9)
		l.ovoid(Vector3(0, 0.09, 0.09), Vector3(0.13, 0.17, 0.1), BONE, BONE_DARK, 5, 9) # the mask
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.052, 0.13, 0.17), Vector3(0.03, 0.022, 0.03), DARK, DARK, 3, 6)
			MapAstra.rib(l, MapAstra.bend(Vector3(s * 0.1, 0.24, 0.02), Vector3(s * 0.34, 0.3, 0.02), Vector3(s * 0.26, 0.5, 0.14), 5), 0.034, 0.008, HORN, HORN_DARK, 5)
		for q in 7:
			var a := PI + (q - 3) * 0.36
			l.prism(Vector3(sin(a) * 0.13, 0.14, cos(a) * 0.13), Vector3(sin(a) * 0.2, -0.16, cos(a) * 0.22), 0.05, 0.01, 4, WOOL_DARK))
	var arm := BigRig.pivot(seat, Vector3(-0.3, 0.42, 0.02), "Lance")
	_part(arm, "rr_lance", func(l: LowPoly) -> void:
		l.prism(Vector3.ZERO, Vector3(-0.06, -0.24, 0.12), 0.06, 0.05, 6, LEATHER)
		l.prism(Vector3(-0.06, -0.24, 0.12), Vector3(-0.04, -0.16, 0.36), 0.05, 0.045, 6, LEATHER_DARK)
		l.prism(Vector3(-0.05, -0.2, -0.7), Vector3(-0.02, -0.06, 1.75), 0.026, 0.022, 6, HORN)
		l.prism(Vector3(-0.022, -0.065, 1.7), Vector3(-0.016, -0.04, 2.12), 0.055, 0.0, 4, STEEL)
		for q in 3:
			l.gable(Vector3(-0.026, -0.1, 1.5 - q * 0.1), Vector3(-0.027, -0.12, 1.42 - q * 0.1), Vector3(-0.03 + 0.05 * (q - 1), -0.36, 1.4 - q * 0.12), RED))
	var off := BigRig.pivot(seat, Vector3(0.3, 0.42, 0.02), "Rein")
	_part(off, "rr_rein", func(l: LowPoly) -> void:
		l.prism(Vector3.ZERO, Vector3(0.05, -0.24, 0.1), 0.06, 0.05, 6, LEATHER)
		l.prism(Vector3(0.05, -0.24, 0.1), Vector3(-0.08, -0.16, 0.36), 0.05, 0.045, 6, LEATHER_DARK)
		l.prism(Vector3(-0.08, -0.16, 0.36), Vector3(-0.2, 0.1, 0.78), 0.012, 0.012, 4, LEATHER_DARK))


# --- The Mudback ---------------------------------------------------------------------------------------------------

static func _mudback(root: Node3D) -> void:
	QuadRig.build(root, MUD)
	var hide := Color(0.27, 0.27, 0.17)
	var dark := Color(0.14, 0.14, 0.1)
	var mud := Color(0.31, 0.24, 0.16)
	_part(QuadRig.body(root), "mud_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.06, 0.0), Vector3(0.78, 0.42, 1.5), hide, Color(0.42, 0.4, 0.28), 6, 13)
		var r := RandomNumberGenerator.new()
		r.seed = 9
		for row in 3: # plates down its back, mud between them
			for q in 9:
				var x := (row - 1) * 0.34
				var z := 1.15 - q * 0.29
				var y := 0.42 - x * x * 0.55 - absf(z) * 0.06
				l.prism(Vector3(x, y, z), Vector3(x * 1.1, y + 0.17 - 0.05 * absf(row - 1), z - 0.12), 0.15, 0.03, 5, hide.lerp(dark, 0.3 + 0.4 * r.randf()))
		for q in 9:
			l.ovoid(Vector3(r.randf_range(-0.55, 0.55), 0.36, r.randf_range(-1.2, 1.1)), Vector3(0.24, 0.1, 0.3), mud, mud.darkened(0.3), 3, 7)
		for q in 22: # reeds, taken root there
			var from := Vector3(r.randf_range(-0.45, 0.45), 0.42, r.randf_range(-1.1, 0.7))
			l.prism(from, from + Vector3(r.randf_range(-0.16, 0.16), r.randf_range(0.45, 0.95), r.randf_range(-0.3, 0.05)), 0.018, 0.004, 3, Color(0.35, 0.43, 0.18).lightened(r.randf() * 0.1))
			if q % 5 == 0:
				l.prism(from + Vector3(0, 0.72, -0.12), from + Vector3(0, 0.95, -0.16), 0.04, 0.035, 5, Color(0.32, 0.2, 0.11)))
	_part(root.get_node("Rig/Body/Neck"), "mud_neck", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.02, -0.3), Vector3(0, 0.02, 0.45), 0.56, 0.42, 10, hide))
	_part(QuadRig.head(root), "mud_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.06, 0.1), Vector3(0.46, 0.24, 0.46), hide, dark, 5, 10)
		l.prism(Vector3(0, 0.03, 0.3), Vector3(0, -0.02, 1.35), 0.36, 0.22, 8, hide.lightened(0.03))
		l.ovoid(Vector3(0, 0.03, 1.36), Vector3(0.24, 0.13, 0.17), hide, dark, 4, 8)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.24, 0.26, 0.16), Vector3(0.13, 0.11, 0.15), hide.lightened(0.05), dark, 4, 7)
			l.prism(Vector3(s * 0.08, 0.12, 1.42), Vector3(s * 0.08, 0.2, 1.4), 0.05, 0.04, 5, dark)
			for q in 9: # teeth outside its lips
				l.prism(Vector3(s * (0.31 - q * 0.013), -0.06, 0.42 + q * 0.105), Vector3(s * (0.33 - q * 0.013), -0.19 - 0.05 * (q % 2), 0.43 + q * 0.105), 0.03, 0.0, 4, BONE))
	_part(QuadRig.head(root), "mud_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.31, 0.29, 0.22), Vector3(0.05, 0.045, 0.06), Color(0.8, 1.0, 0.3), Color(0.5, 0.8, 0.1), 3, 6), "glow")
	_part(root.get_node("Rig/Body/Neck/Head/Jaw"), "mud_jaw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.06, 0.0), Vector3(0, -0.06, 1.3), 0.32, 0.17, 7, Color(0.4, 0.38, 0.27))
		l.box(Vector3(0, 0.03, 0.6), Vector3(0.36, 0.05, 1.1), Color(0.5, 0.2, 0.17))
		for s: float in [-1.0, 1.0]:
			for q in 8:
				l.prism(Vector3(s * (0.27 - q * 0.014), 0.02, 0.4 + q * 0.11), Vector3(s * (0.28 - q * 0.014), 0.14, 0.41 + q * 0.11), 0.026, 0.0, 4, BONE))
	for k in 4:
		var r0 := 0.5 - k * 0.115
		_part(root.get_node("Rig/Body/Tail0" + "/Tail1/Tail2/Tail3".left(6 * k)), "mud_tail%d" % k, func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0, 0.1), Vector3(0, 0, -0.76), r0, r0 - 0.115, 9, hide)
			for q in 3:
				l.prism(Vector3(0, r0 * 0.9 - q * 0.03, -0.1 - q * 0.24), Vector3(0, r0 * 0.9 + 0.24 - q * 0.03, -0.24 - q * 0.24), 0.1, 0.0, 4, dark))
	_legs(root, "mud_", hide.darkened(0.08), dark, 1.0, 0.2, 0.115, BONE, 4)


# --- The Marrow Hound ------------------------------------------------------------------------------------------------

static func _hound(root: Node3D) -> void:
	QuadRig.build(root, HOUND)
	var hide := Color(0.19, 0.165, 0.17)
	var dark := Color(0.1, 0.085, 0.09)
	_part(QuadRig.body(root), "hou_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.26), Vector3(0.2, 0.27, 0.36), hide, dark, 5, 9)
		l.ovoid(Vector3(0, 0.06, -0.3), Vector3(0.14, 0.16, 0.36), hide, dark, 5, 9)
		for q in 7: # somebody else's ribs, worn over its own
			for s: float in [-1.0, 1.0]:
				MapAstra.rib(l, MapAstra.bend(Vector3(0, 0.27, 0.5 - q * 0.12), Vector3(s * 0.36, 0.2, 0.5 - q * 0.12), Vector3(s * 0.16, -0.22 + q * 0.02, 0.52 - q * 0.12), 5), 0.024, 0.012, BONE, Color(0, 0, 0, 0), 5)
		for q in 11: # and a spine
			l.prism(Vector3(0, 0.26 - 0.004 * q, 0.55 - q * 0.115), Vector3(0, 0.4 - 0.01 * q, 0.5 - q * 0.115), 0.035, 0.008, 4, BONE.darkened(0.06 * (q % 2))))
	_part(root.get_node("Rig/Body/Neck"), "hou_neck", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.04, -0.08), Vector3(0, 0.19, 0.28), 0.16, 0.1, 8, hide)
		for q in 4:
			l.prism(Vector3(0, 0.12 + q * 0.055, -0.06 + q * 0.09), Vector3(0, 0.26 + q * 0.05, -0.12 + q * 0.09), 0.034, 0.008, 4, BONE))
	_part(QuadRig.head(root), "hou_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.02), Vector3(0.12, 0.12, 0.15), BONE, BONE_DARK, 5, 9)
		l.prism(Vector3(0, 0.0, 0.1), Vector3(0, -0.03, 0.38), 0.09, 0.05, 7, BONE)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.075, 0.04, 0.11), Vector3(0.036, 0.034, 0.04), DARK, DARK, 3, 6)
			l.prism(Vector3(s * 0.07, 0.1, -0.05), Vector3(s * 0.16, 0.24, -0.16), 0.045, 0.0, 4, hide)
			for q in 4:
				l.prism(Vector3(s * (0.065 - q * 0.007), -0.05, 0.16 + q * 0.055), Vector3(s * (0.068 - q * 0.007), -0.12 - (0.05 if q == 3 else 0.0), 0.17 + q * 0.055), 0.014, 0.0, 4, BONE.lightened(0.1)))
	_part(QuadRig.head(root), "hou_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.08, 0.04, 0.13), Vector3(0.018, 0.018, 0.02), Color(1.0, 0.86, 0.6), Color(1.0, 0.6, 0.2), 3, 5), "glow")
	_part(root.get_node("Rig/Body/Neck/Head/Jaw"), "hou_jaw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.02, 0.02), Vector3(0, -0.04, 0.32), 0.055, 0.03, 6, BONE_DARK.lightened(0.15))
		for s: float in [-1.0, 1.0]:
			for q in 4:
				l.prism(Vector3(s * 0.04, -0.01, 0.13 + q * 0.055), Vector3(s * 0.042, 0.06, 0.14 + q * 0.055), 0.011, 0.0, 4, BONE))
	for k in 3:
		_part(root.get_node("Rig/Body/Tail0" + "/Tail1/Tail2".left(6 * k)), "hou_tail%d" % k, func(l: LowPoly) -> void:
			for q in 3:
				l.ovoid(Vector3(0, 0, -0.04 - q * 0.08), Vector3(0.036 - k * 0.008, 0.036 - k * 0.008, 0.036), BONE.darkened(0.05 * q), BONE_DARK, 3, 6))
	_legs(root, "hou_", hide, BONE_DARK, 1.0, 0.09, 0.042, BONE, 3)


# --- The Thunder Bull ---------------------------------------------------------------------------------------------------

static func _bull(root: Node3D) -> void:
	QuadRig.build(root, BULL)
	var hide := Color(0.2, 0.21, 0.29)
	var dark := Color(0.09, 0.095, 0.15)
	var light := Color(0.75, 0.86, 1.0)
	_part(QuadRig.body(root), "bul_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, -0.5), Vector3(0.52, 0.56, 0.86), hide, dark, 6, 11)
		l.ovoid(Vector3(0, 0.26, 0.5), Vector3(0.64, 0.78, 0.74), hide.lightened(0.03), dark, 6, 11)
		var r := RandomNumberGenerator.new()
		r.seed = 33
		for q in 34: # the storm it was made of, still rolling off its hump
			var a := r.randf_range(-1.5, 1.5)
			var at := Vector3(sin(a) * 0.58, 0.42 + cos(a) * 0.6, r.randf_range(0.0, 0.95))
			l.ovoid(at, Vector3.ONE * r.randf_range(0.14, 0.28), Color(0.3, 0.32, 0.42).lerp(hide, r.randf()), dark, 3, 6), "fur")
	_part(QuadRig.body(root), "bul_veins", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			for q in 3:
				var p := [Vector3(s * 0.55, 0.5 - q * 0.14, 0.62 - q * 0.42), Vector3(s * 0.64, 0.3 - q * 0.1, 0.44 - q * 0.42), Vector3(s * 0.57, 0.16 - q * 0.1, 0.5 - q * 0.42), Vector3(s * 0.55, -0.12 - q * 0.06, 0.3 - q * 0.42)]
				for i in 3:
					l.prism(p[i], p[i + 1], 0.024, 0.016, 4, light), "glow")
	_part(root.get_node("Rig/Body/Neck"), "bul_neck", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.02, -0.3), Vector3(0, 0.0, 0.5), 0.46, 0.3, 9, hide)
		for q in 12:
			var a := (q - 5.5) * 0.34
			l.prism(Vector3(sin(a) * 0.34, -0.1, 0.06 + 0.05 * (q % 3)), Vector3(sin(a) * 0.36, -0.52 - 0.1 * (q % 2), 0.0), 0.1, 0.01, 4, dark.lightened(0.05 * (q % 3))), "fur")
	_part(QuadRig.head(root), "bul_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.04, 0.05), Vector3(0.29, 0.3, 0.32), hide, dark, 5, 9)
		l.prism(Vector3(0, -0.02, 0.18), Vector3(0, -0.24, 0.56), 0.24, 0.17, 8, dark.lightened(0.05))
		l.ovoid(Vector3(0, -0.24, 0.58), Vector3(0.17, 0.12, 0.09), DARK, DARK, 4, 8)
		for s: float in [-1.0, 1.0]:
			l.prism(Vector3(s * 0.2, 0.18, 0.02), Vector3(s * 0.64, 0.26, 0.08), 0.12, 0.09, 7, Color(0.42, 0.44, 0.54)), "fur")
	_part(QuadRig.head(root), "bul_horns", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			var p := MapAstra.bend(Vector3(s * 0.62, 0.26, 0.08), Vector3(s * 0.98, 0.32, 0.14), Vector3(s * 0.84, 0.86, 0.36), 6)
			for q in 6:
				l.prism(p[q], p[q + 1], lerpf(0.085, 0.0, q / 6.0), lerpf(0.085, 0.0, (q + 1) / 6.0), 6, light)
			l.ovoid(Vector3(s * 0.22, 0.08, 0.27), Vector3(0.04, 0.05, 0.05), light, light, 3, 6), "glow")
	_part(root.get_node("Rig/Body/Neck/Head/Jaw"), "bul_jaw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.04, 0.0), Vector3(0, -0.14, 0.38), 0.14, 0.1, 6, dark))
	for k in 2:
		_part(root.get_node("Rig/Body/Tail0" + "/Tail1".left(6 * k)), "bul_tail%d" % k, func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(0, 0, -0.5), 0.05, 0.035, 5, dark)
			if k == 1:
				l.ovoid(Vector3(0, 0, -0.58), Vector3(0.09, 0.09, 0.2), Color(0.32, 0.35, 0.46), dark, 4, 6), "fur")
	_legs(root, "bul_", hide.darkened(0.1), dark, 1.0, 0.2, 0.1, Color(0.5, 0.55, 0.7))


# --- The Bonepicker --------------------------------------------------------------------------------------------------------

static func _vulture(root: Node3D) -> void:
	var feather := Color(0.17, 0.14, 0.15)
	var dark := Color(0.09, 0.075, 0.085)
	var skin := Color(0.62, 0.32, 0.27)
	var rig := BigRig.pivot(root, Vector3.ZERO, "Rig")
	var body := BigRig.pivot(rig, Vector3(0, 1.75, 0), "Body")
	_part(body, "vul_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.05, 0.1), Vector3(0.72, 0.78, 1.05), feather, dark, 7, 12)
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for q in 56:
			var a := r.randf_range(-2.4, 2.4)
			var z := r.randf_range(-0.8, 0.8)
			var w := sqrt(1.0 - pow(z / 1.08, 2.0))
			var from := Vector3(sin(a) * 0.72 * w, 0.05 + cos(a) * 0.78 * w, z + 0.1)
			l.turned_box(from, Vector3(0.24, 0.05, 0.46), feather.lerp(dark, r.randf()), Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, 0.3))
		for q in 7: # its tail
			var a := (q - 3) * 0.17
			l.turned_box(Vector3(sin(a) * 1.4, -0.15, -0.5 - cos(a) * 1.1), Vector3(0.28, 0.05, 1.3), feather.darkened(0.1 * (q % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12))
		for q in 13: # a ruff of white down
			var a := TAU * q / 13.0
			l.ovoid(Vector3(sin(a) * 0.38, 0.52 + cos(a) * 0.3, 0.86), Vector3(0.18, 0.18, 0.15), Color(0.78, 0.74, 0.68), Color(0.5, 0.46, 0.43), 3, 6))
	var neck := BigRig.pivot(body, Vector3(0, 0.6, 0.86), "Neck")
	_part(neck, "vul_neck", func(l: LowPoly) -> void:
		var p := MapAstra.bend(Vector3(0, -0.1, 0), Vector3(0, 0.55, 0.62), Vector3(0, 1.02, 0.42), 6)
		for q in 6:
			l.prism(p[q], p[q + 1], 0.2 - q * 0.014, 0.186 - q * 0.014, 8, skin.darkened(0.1 * (q % 2)))
		for q in 8: # a necklace of what it has picked
			var a := (q - 3.5) * 0.42
			l.prism(Vector3(sin(a) * 0.34, 0.12, 0.2 + cos(a) * 0.3), Vector3(sin(a) * 0.4, -0.34 - 0.08 * (q % 2), 0.26 + cos(a) * 0.36), 0.045, 0.03, 5, BONE))
	var head := BigRig.pivot(neck, Vector3(0, 1.04, 0.46), "Head")
	_part(head, "vul_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.02, 0.08), Vector3(0.21, 0.21, 0.3), skin, skin.darkened(0.3), 5, 9)
		var p := MapAstra.bend(Vector3(0, 0.02, 0.32), Vector3(0, 0.04, 0.84), Vector3(0, -0.32, 0.86), 5)
		for q in 5:
			l.prism(p[q], p[q + 1], 0.13 - q * 0.024, 0.106 - q * 0.024, 7, BONE.darkened(0.08 * (q % 2)))
		for q in 6:
			l.prism(Vector3((q - 2.5) * 0.05, 0.18, -0.08), Vector3((q - 2.5) * 0.1, 0.4, -0.26), 0.03, 0.0, 4, dark))
	_part(head, "vul_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.185, 0.07, 0.17), Vector3(0.03, 0.05, 0.05), Color(1.0, 0.55, 0.15), Color(1.0, 0.3, 0.05), 3, 6), "glow")
	var jaw := BigRig.pivot(head, Vector3(0, -0.07, 0.28), "Jaw")
	_part(jaw, "vul_jaw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0, 0), Vector3(0, -0.05, 0.44), 0.09, 0.03, 6, BONE_DARK))
	for s: float in [1.0, -1.0]:
		var side := "L" if s > 0.0 else "R"
		var wing := BigRig.pivot(body, Vector3(s * 0.55, 0.42, 0.35), "Wing" + side)
		_part(wing, "vul_wing" + side, func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(s * 1.75, 0.0, 0.1), 0.17, 0.12, 6, feather)
			for q in 8:
				l.turned_box(Vector3(s * (0.15 + q * 0.23), -0.02, -0.52), Vector3(0.27, 0.05, 1.15), feather.lerp(dark, 0.3 + 0.3 * (q % 2)), Basis(Vector3.UP, s * -0.06))
				l.turned_box(Vector3(s * (0.15 + q * 0.23), 0.05, -0.16), Vector3(0.25, 0.05, 0.5), feather.lightened(0.05), Basis.IDENTITY))
		var tip := BigRig.pivot(wing, Vector3(s * 1.75, 0, 0.1), "Tip")
		_part(tip, "vul_tip" + side, func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(s * 1.0, 0, -0.1), 0.12, 0.05, 6, feather)
			for q in 9: # the long fingers of it
				var a := s * (0.1 + q * 0.17)
				l.turned_box(Vector3(s * (0.1 + q * 0.13), 0, -0.1) + Vector3(sin(a), 0, -cos(a)) * 0.95, Vector3(0.2, 0.04, 1.9 - 0.06 * absf(q - 5)), feather.lerp(dark, 0.25 + 0.4 * (q % 2)), Basis(Vector3.UP, -a)))
		var leg := BigRig.pivot(rig, Vector3(s * 0.36, 1.2, -0.05), "Leg" + side)
		_part(leg, "vul_leg", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, -0.12, 0), Vector3(0.26, 0.42, 0.3), feather, dark, 5, 8)
			l.prism(Vector3(0, -0.4, 0), Vector3(0, -1.12, 0.06), 0.09, 0.07, 6, BONE_DARK)
			for q in 4:
				var a: float = [-0.5, 0.0, 0.5, PI][q]
				l.prism(Vector3(0, -1.12, 0.06), Vector3(sin(a) * 0.3, -1.17, 0.06 + cos(a) * 0.42), 0.06, 0.045, 5, BONE_DARK)
				l.prism(Vector3(sin(a) * 0.3, -1.15, 0.06 + cos(a) * 0.42), Vector3(sin(a) * 0.36, -1.2, 0.06 + cos(a) * 0.58), 0.045, 0.0, 4, DARK))


## `aloft` 0 on the ground, 1 in the air: from how high it is over what lies under it.
static func _pose_vulture(root: Node3D, z: Zombie, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var under := z.world.ground_at(z.position)
	var high := z.position.y - (under if under > Terrain.VOID_Y + 1.0 else RodamonLand.LOW)
	var aloft := move_toward(float(root.get_meta("aloft", 1.0 if high > 1.5 else 0.0)), 1.0 if high > 0.9 else 0.0, delta * 2.4)
	root.set_meta("aloft", aloft)
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * (speed / 2.0 if aloft < 0.5 else 0.0), 1.0)
	root.set_meta("step", step)
	var beat := fposmod(float(root.get_meta("beat", 0.0)) + delta * (0.55 if state != "m_dive" else 0.12), 1.0)
	root.set_meta("beat", beat)
	var k := minf(1.0, delta * 10.0)
	var body := root.get_node("Rig/Body") as Node3D
	var dive := 1.0 if state == "m_dive" else 0.0
	var flap := sin(beat * TAU) * (1.0 - dive)
	body.position = body.position.lerp(Vector3(0, 1.75 - 0.14 * flap * aloft + absf(sin(step * TAU)) * 0.06 * (1.0 - aloft), 0), k)
	AstraModels._ease(body, Vector3(lerpf(-0.34, 0.05 + dive * 0.75, aloft), 0, sin(step * TAU) * 0.08 * (1.0 - aloft)), k)
	var neck := root.get_node("Rig/Body/Neck") as Node3D
	var head := root.get_node("Rig/Body/Neck/Head") as Node3D
	var bend := lerpf(0.34 + 0.08 * sin(t * 1.4), 0.75, aloft)
	var nod := 0.0
	if state == "m_swipe":
		bend = -0.35 if warning else lerpf(1.5, 0.3, smoothstep(0.12, 0.6, act_t))
		nod = 0.2 if warning else 0.5
	elif state == "m_roar":
		bend = -0.4
		nod = -0.7
	AstraModels._ease(neck, Vector3(bend, sin(t * 0.8) * 0.12 * (1.0 - aloft), 0), minf(1.0, delta * (20.0 if state == "m_swipe" and not warning else 9.0)))
	AstraModels._ease(head, Vector3(-bend * 0.75 + nod, sin(t * 1.1 + 1.0) * 0.16 * (1.0 - aloft), 0), k)
	(root.get_node("Rig/Body/Neck/Head/Jaw") as Node3D).rotation.x = 0.55 if state == "m_roar" or (state == "m_swipe" and warning) else 0.08
	for s: float in [1.0, -1.0]:
		var side := "L" if s > 0.0 else "R"
		var wing := root.get_node("Rig/Body/Wing" + side) as Node3D
		var tip := wing.get_node("Tip") as Node3D
		# Folded along its sides on the ground; spread, half open for a threat, or drawn back in the dive.
		var open := maxf(aloft, 0.75 if state == "m_roar" or (state == "m_slam" and warning) else 0.0)
		var spread := Vector3(0, s * dive * 0.95, s * (0.12 + 0.5 * flap) * (1.0 - dive))
		AstraModels._ease(wing, Vector3(-1.15, s * 1.5, s * 0.12).lerp(spread, open), minf(1.0, delta * 9.0))
		AstraModels._ease(tip, Vector3(0, s * -0.25, 0).lerp(Vector3(0, s * (0.1 + dive * 0.5), s * (0.45 * sin(beat * TAU - 0.9)) * (1.0 - dive)), open), minf(1.0, delta * 9.0))
		tip.scale = Vector3.ONE * lerpf(0.55, 1.0, open)
		var leg := root.get_node("Rig/Leg" + side) as Node3D
		var swing := sin(step * TAU + (0.0 if s > 0.0 else PI)) * 0.5 * clampf(speed, 0.0, 1.0)
		var stoop := -0.8 if state == "m_dive" and high < 7.0 else 1.1
		AstraModels._ease(leg, Vector3(lerpf(swing, stoop, aloft), 0, 0), k)


# --- The Great Drover -----------------------------------------------------------------------------------------------------------

static func _drover(root: Node3D) -> void:
	BigRig.build(root, DROVER)
	var hide := Color(0.4, 0.27, 0.17)
	var skin := Color(0.47, 0.33, 0.25)
	_part(BigRig.at(root, "hips"), "gd_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.1, 0), Vector3(0.6, 0.42, 0.48), LEATHER, LEATHER_DARK, 5, 10)
		CultGear._band(l, 0.36, 0.14, Vector2(0.64, 0.52), Vector2(0.66, 0.54), LEATHER_DARK, DARK)
		l.prism(Vector3(0, 0.25, 0.5), Vector3(0, 0.25, 0.6), 0.2, 0.16, 8, GOLD)
		for q in 11: # an apron of hides, and tails
			var a := -1.6 + q * 0.32
			l.turned_box(Vector3(sin(a) * 0.68, -0.28, cos(a) * 0.54), Vector3(0.26, 0.95 + 0.12 * (q % 3), 0.05), hide.darkened(0.12 * (q % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.1))
		for q in 6:
			var a := PI + (q - 2.5) * 0.4
			l.turned_box(Vector3(sin(a) * 0.68, -0.3, cos(a) * 0.54), Vector3(0.3, 1.05, 0.05), RED.darkened(0.1 * (q % 2)), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.1))
		for q in 5: # the bells of herds long eaten
			var a := -0.9 + q * 0.45
			l.prism(Vector3(sin(a) * 0.7, 0.08, cos(a) * 0.57), Vector3(sin(a) * 0.72, -0.14, cos(a) * 0.59), 0.05, 0.1, 7, GOLD.darkened(0.15 * (q % 2))))
	_part(BigRig.at(root, "chest"), "gd_chest", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.08, 0.08), Vector3(0.66, 0.6, 0.56), skin, skin.darkened(0.35), 5, 10)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.38, 0.72, 0.06), Vector3(0.52, 0.52, 0.5), skin, skin.darkened(0.3), 6, 10)
			l.turned_box(Vector3(s * 0.2, 0.42, 0.52), Vector3(0.2, 1.5, 0.07), LEATHER_DARK, Basis(Vector3.BACK, s * 0.55))
		l.ovoid(Vector3(0, 0.88, -0.24), Vector3(0.78, 0.6, 0.46), hide, LEATHER_DARK, 5, 9)
		l.ovoid(Vector3(0, 0.42, 0.56), Vector3(0.18, 0.2, 0.1), BONE, BONE_DARK, 4, 8) # a beast's tooth, as big as a head
		var r := RandomNumberGenerator.new()
		r.seed = 8
		for q in 46: # a cloak of a whole ox's hide
			var a := r.randf_range(1.5, 4.8)
			var from := Vector3(sin(a) * r.randf_range(0.6, 0.98), r.randf_range(0.75, 1.32), cos(a) * 0.55 - 0.05)
			var c := hide.lerp(LEATHER_DARK, r.randf())
			l.prism(from, from + Vector3(sin(a) * 0.16, -0.52, cos(a) * 0.16), 0.11, 0.015, 4, c)
		for q in 7:
			var x := (q - 3) * 0.26
			l.turned_box(Vector3(x, -0.05, -0.62 + absf(x) * 0.1), Vector3(0.3, 2.1, 0.06), hide.darkened(0.1 * (q % 2)), Basis(Vector3.RIGHT, 0.13)), "fur")
	_part(BigRig.at(root, "head"), "gd_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.2, 0.02), Vector3(0.32, 0.38, 0.34), LEATHER_DARK, DARK, 6, 10)
		# The skull of an ox for a helm, its horns a man's height across.
		l.ovoid(Vector3(0, 0.42, 0.1), Vector3(0.36, 0.3, 0.36), BONE, BONE_DARK, 6, 10)
		l.prism(Vector3(0, 0.36, 0.28), Vector3(0, -0.04, 0.72), 0.27, 0.16, 8, BONE)
		l.ovoid(Vector3(0, -0.06, 0.72), Vector3(0.17, 0.1, 0.1), BONE_DARK, DARK, 4, 8)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.21, 0.32, 0.37), Vector3(0.1, 0.09, 0.1), DARK, DARK, 4, 7)
			var p := MapAstra.bend(Vector3(s * 0.3, 0.52, 0.04), Vector3(s * 1.15, 0.46, 0.05), Vector3(s * 1.12, 1.18, 0.34), 8)
			MapAstra.rib(l, p, 0.12, 0.03, HORN, HORN_DARK, 7)
			l.prism(p[7], (p[8] as Vector3) + ((p[8] as Vector3) - (p[7] as Vector3)) * 0.8, 0.05, 0.0, 6, STEEL)
			for q in 2:
				l.prism(p[2 + q * 3], (p[2 + q * 3] as Vector3).lerp(p[3 + q * 3], 0.4), 0.13 - q * 0.03, 0.128 - q * 0.03, 8, GOLD)
		for q in 9: # his beard, plaited, under it
			var x := (q - 4) * 0.07
			l.prism(Vector3(x, -0.02, 0.26), Vector3(x * 1.4, -0.62 - 0.12 * (q % 3), 0.36), 0.07, 0.015, 5, Color(0.32, 0.17, 0.1).lightened(0.05 * (q % 2))))
	_part(BigRig.at(root, "head"), "gd_eyes", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.2, 0.32, 0.41), Vector3(0.035, 0.03, 0.03), Color(1.0, 0.42, 0.14), Color(1.0, 0.2, 0.05), 3, 6), "glow")
	GelmarModels._limbs(root, "rod_gd_", skin, skin.darkened(0.35), 0.86)
	for side: String in ["l", "r"]:
		_part(BigRig.at(root, "arm_" + side), "gd_shoulder", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.05, 0), Vector3(0.34, 0.24, 0.34), BONE, BONE_DARK, 4, 9)
			for q in 3:
				l.prism(Vector3(0, 0.18, (q - 1) * 0.18), Vector3(0, 0.46, (q - 1) * 0.24), 0.07, 0.0, 5, BONE.darkened(0.1)))
		_part(BigRig.at(root, "fore_" + side), "gd_bracer", func(l: LowPoly) -> void:
			for q in 4:
				l.prism(Vector3(0, -0.24 - q * 0.13, 0), Vector3(0, -0.34 - q * 0.13, 0), 0.25 - q * 0.012, 0.24 - q * 0.012, 9, IRON if q % 2 else LEATHER_DARK))
	_part(BigRig.at(root, "hand_r"), "gd_hook", func(l: LowPoly) -> void:
		# His hook: a goad as long as a boat's mast, with the claw that turned the first of them.
		l.prism(Vector3(0, -0.1, -1.5), Vector3(0, -0.1, 2.3), 0.07, 0.06, 7, LEATHER_DARK)
		for q in 5:
			l.prism(Vector3(0, -0.1, -0.9 + q * 0.62), Vector3(0, -0.1, -0.8 + q * 0.62), 0.09, 0.09, 8, IRON)
		var p := MapAstra.bend(Vector3(0, -0.1, 2.2), Vector3(0, 0.62, 3.3), Vector3(0, -0.85, 3.0), 8)
		for q in 8:
			l.prism(p[q], p[q + 1], lerpf(0.13, 0.0, q / 8.0), lerpf(0.13, 0.0, (q + 1) / 8.0), 6, STEEL if q > 3 else IRON)
		l.prism(Vector3(0, -0.1, 2.3), Vector3(0, -0.1, 3.1), 0.1, 0.0, 5, STEEL)
		for q in 6:
			l.prism(Vector3(0, -0.16 - q * 0.14, -1.45 - 0.05 * sin(q * 2.0)), Vector3(0.05 * (1.0 if q % 2 else -1.0), -0.3 - q * 0.14, -1.45), 0.05, 0.05, 5, IRON))
	_part(BigRig.at(root, "hand_l"), "gd_lamp", func(l: LowPoly) -> void:
		for q in 5:
			l.prism(Vector3(0.04 * (1.0 if q % 2 else -1.0), -0.1 - q * 0.13, 0.05), Vector3(-0.04 * (1.0 if q % 2 else -1.0), -0.23 - q * 0.13, 0.05), 0.035, 0.035, 5, IRON)
		l.prism(Vector3(0, -0.76, 0.05), Vector3(0, -0.86, 0.05), 0.05, 0.2, 8, GOLD.darkened(0.2))
		l.prism(Vector3(0, -1.24, 0.05), Vector3(0, -1.32, 0.05), 0.2, 0.14, 8, GOLD.darkened(0.2))
		for q in 4:
			var a := TAU * q / 4.0
			l.prism(Vector3(sin(a) * 0.17, -0.86, 0.05 + cos(a) * 0.17), Vector3(sin(a) * 0.17, -1.24, 0.05 + cos(a) * 0.17), 0.02, 0.02, 4, IRON))
	_part(BigRig.at(root, "hand_l"), "gd_flame", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, -1.05, 0.05), Vector3(0.12, 0.17, 0.12), Color(1.0, 0.6, 0.2), Color(1.0, 0.3, 0.06), 4, 7), "glow")


# --- Moving ------------------------------------------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	var warning := z.is_warning()
	var speed := moving if moving > 0.05 else 0.0
	match z.model_id:
		"great_drover": BigRig.pose(root, state, warning, act_t, t, speed, delta)
		"bonepicker": _pose_vulture(root, z, state, warning, act_t, t, speed, delta)
		_:
			QuadRig.pose(root, state, warning, act_t, t, speed, delta)
			var rider := root.get_node_or_null("Rig/Body/Rider") as Node3D
			if rider: # he sits upright whatever it does, and brings the lance down for the charge
				var pitch := QuadRig.body(root).rotation.x
				rider.rotation.x = -pitch * 0.7 + (0.35 if state == "m_charge" else 0.0)
				var down := 0.12 if state == "m_charge" or state == "m_lunge" else -0.75
				AstraModels._ease(rider.get_node("Lance"), Vector3(down, 0, 0), minf(1.0, delta * 8.0))


static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(_z: Zombie, root: Node3D) -> void:
	root.set_meta("side", 1.0 if randf() < 0.5 else -1.0)


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var f := clampf(k / death_time(z.model_id), 0.0, 1.0)
	match z.model_id:
		"great_drover": BigRig.fall(z, root, f, delta)
		"bonepicker":
			# It spreads its wings once more, goes over on its back, and folds.
			_pose_vulture(root, z, "m_roar" if f < 0.3 else "", false, k, z.world.now, 0.0, delta)
			var rig := root.get_node("Rig") as Node3D
			var over := smoothstep(0.22, 0.55, f)
			rig.rotation = Vector3(-over * over * 1.5, 0, 0.2 * over)
			rig.position.y = 0.55 * over - smoothstep(0.8, 1.0, f) * 1.8
			if over > 0.95 and not root.has_meta("landed"):
				root.set_meta("landed", true)
				z.world.fx_dust(z.position, 3.0)
				z.world.sfx_at("earth_slam", z.position, 0.0)
		_: QuadRig.fall(z, root, f, delta)


static func restore(root: Node3D) -> void:
	if root.has_meta("quad"):
		QuadRig.restore(root)
		return
	if root.has_meta("dims"):
		BigRig.restore(root)
	if root.has_meta("landed"):
		root.remove_meta("landed")
	if root.has_meta("aloft"):
		root.remove_meta("aloft")
	var rig := root.get_node_or_null("Rig") as Node3D
	if rig:
		rig.rotation = Vector3.ZERO
		rig.position = Vector3.ZERO
