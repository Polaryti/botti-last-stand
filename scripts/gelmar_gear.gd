class_name GelmarGear
extends RefCounted
## What the armies under Gelmar's ice wear (docs/GELMAR.md), on the shared humanoid bodies (Zombie.BODY_FILES),
## hung by bone through SelvaGear.gear_for, which says how. All of them come out of the ice: rime on every edge,
## the same cold light in every eye, and under it four peoples nobody would mistake for one another.
##   legionary, legate          the Bronze Legion: verdigris and crimson, a crest, a shield as tall as its man
##   steppe_rider, steppe_khan  the Horse Lords: a spired helm, felt and lamellar, a bent bow, a wolf's pelt
##   draugr, jarl               the Longships: fur, a round painted shield, an axe; the Jarl under a bear's skull
##   frost_thrall               the Winter King's own: no colours left, only ice, grown through their mail

const KINDS := ["legionary", "legate", "steppe_rider", "steppe_khan", "draugr", "jarl", "frost_thrall"]
const RIME := Color(0.74, 0.84, 0.94)
const ICE := Color(0.5, 0.76, 0.9)
const ICE_DARK := Color(0.26, 0.48, 0.64)
const COLD := Color(0.55, 0.92, 1.0)
const DARK := Color(0.03, 0.04, 0.06)
const BRONZE := Color(0.6, 0.43, 0.22)
const BRONZE_DARK := Color(0.36, 0.26, 0.15)
const VERDIGRIS := Color(0.3, 0.5, 0.44)
const CRIMSON := Color(0.5, 0.12, 0.13)
const CRIMSON_DARK := Color(0.28, 0.07, 0.09)
const LEATHER := Color(0.3, 0.2, 0.13)
const LEATHER_DARK := Color(0.17, 0.11, 0.08)
const WOOD := Color(0.4, 0.27, 0.16)
const FELT := Color(0.56, 0.2, 0.14)
const FELT_BLUE := Color(0.16, 0.28, 0.42)
const LAMELLAR := Color(0.42, 0.36, 0.3)
const FUR := Color(0.36, 0.3, 0.27)
const FUR_DARK := Color(0.2, 0.17, 0.17)
const WOLF := Color(0.5, 0.5, 0.54)
const MAIL := Color(0.34, 0.37, 0.42)
const IRON := Color(0.24, 0.26, 0.3)
const STEEL := Color(0.56, 0.6, 0.67)
const BONE := Color(0.84, 0.8, 0.7)
const GOLD := Color(0.86, 0.62, 0.24)


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	return SelvaGear._mesh("gelmar_" + key, build)


static func gear_for(model: String) -> Dictionary:
	match model:
		"legionary": return legionary(false)
		"legate": return legionary(true)
		"steppe_rider": return steppe(false)
		"steppe_khan": return steppe(true)
		"draugr": return north(false)
		"jarl": return north(true)
		"frost_thrall": return thrall()
	return {}


static func _eyes(high := 0.38, deep := 0.53, wide := 0.16) -> ArrayMesh:
	return _mesh("eyes_%.2f_%.2f_%.2f" % [high, deep, wide], func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * wide, high, deep), Vector3(0.055, 0.03, 0.02), COLD, COLD, 3, 6))


## Icicles along a line, hanging or standing.
static func _icicles(l: LowPoly, a: Vector3, b: Vector3, way: Vector3, count: int, long: float, seed := 1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	for k in count:
		var p := a.lerp(b, (k + 0.5) / count)
		l.prism(p, p + way * long * r.randf_range(0.5, 1.2), 0.03, 0.0, 4, RIME if k % 2 else ICE)


static func _strips(l: LowPoly, count: int, y: float, r: Vector2, size: Vector3, a: Color, b: Color, from := 0.0, to := TAU) -> void:
	for k in count:
		var t := lerpf(from, to, (k + 0.5) / count)
		l.turned_box(Vector3(sin(t) * r.x, y, cos(t) * r.y), size, a if k % 2 else b, Basis(Vector3.UP, t) * Basis(Vector3.RIGHT, -0.1))


# --- The Bronze Legion ---------------------------------------------------------------------------------

static func legionary(chief: bool) -> Dictionary:
	var k := "legate_" if chief else "leg_"
	var gear := {
		"head": _mesh(k + "helm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.5, -0.02), Vector3(0.54, 0.53, 0.54), VERDIGRIS.lerp(BRONZE, 0.55), BRONZE_DARK, 6, 16)
			CultGear._band(l, 0.56, 0.5, Vector2(0.57, 0.57), Vector2(0.58, 0.58), BRONZE, BRONZE_DARK)
			l.box(Vector3(0, 0.61, 0.55), Vector3(0.62, 0.08, 0.13), BRONZE) # the brow
			for s: float in [-1.0, 1.0]:
				l.turned_box(Vector3(s * 0.4, 0.18, 0.3), Vector3(0.1, 0.56, 0.4), BRONZE.lerp(VERDIGRIS, 0.3), Basis(Vector3.UP, s * -0.35))
				l.turned_box(Vector3(s * 0.27, 0.05, 0.47), Vector3(0.22, 0.26, 0.07), BRONZE, Basis(Vector3.UP, s * 0.5))
			l.turned_box(Vector3(0, 0.05, -0.5), Vector3(0.74, 0.06, 0.3), BRONZE_DARK, Basis(Vector3.RIGHT, 0.45)) # the neck guard
			l.box(Vector3(0, 0.33, 0.44), Vector3(0.6, 0.34, 0.06), DARK)
			# The crest: fore and aft for a legionary, across for the Legate.
			for q in 13:
				var t := (q - 6) / 6.0
				var o := Vector3(t * 0.6, 1.02 - t * t * 0.36, -0.04) if chief else Vector3(0, 1.04 - t * t * 0.3, -t * 0.5 - 0.03)
				l.prism(o, o + Vector3(t * 0.12 if chief else 0.0, 0.42 if chief else 0.3, 0.0 if chief else -t * 0.1), 0.07, 0.045, 5, CRIMSON if q % 2 else CRIMSON.lightened(0.08))
				if q % 3 == 0:
					l.prism(o + Vector3.UP * (0.4 if chief else 0.28), o + Vector3.UP * (0.55 if chief else 0.42), 0.035, 0.0, 4, RIME)
			_icicles(l, Vector3(-0.3, 0.57, 0.6), Vector3(0.3, 0.57, 0.6), Vector3.DOWN, 5, 0.12, 3)),
		"head:glow": _eyes(0.36, 0.48),
		"chest": _mesh(k + "chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.5, Vector2(0.38, 0.32), Vector2(0.42, 0.36), GOLD.lerp(BRONZE, 0.4) if chief else BRONZE, BRONZE_DARK)
			for q in 5: # the hoops of the cuirass
				var y := 0.18 - q * 0.14
				CultGear._band(l, y, y - 0.1, Vector2(0.41, 0.35), Vector2(0.435, 0.375), VERDIGRIS.lerp(BRONZE, 0.4 + 0.12 * (q % 2)), BRONZE_DARK)
			for s: float in [-1.0, 1.0]:
				for q in 3:
					l.turned_box(Vector3(s * (0.3 + q * 0.07), 0.25 - q * 0.05, 0.0), Vector3(0.12, 0.05, 0.5), BRONZE.darkened(0.08 * q), Basis(Vector3.BACK, s * -0.45))
			CultGear._cape(l, 0.24, 1.0, 1.7, CRIMSON, GOLD if chief else CRIMSON, not chief)
			CultGear._band(l, 0.33, 0.2, Vector2(0.4, 0.34), Vector2(0.45, 0.39), CRIMSON, CRIMSON_DARK)
			_icicles(l, Vector3(-0.34, -0.78, -0.5), Vector3(0.34, -0.78, -0.5), Vector3.DOWN, 7, 0.16, 4)
			if chief: # a gorgon's face in gold, and medals on their straps
				l.ovoid(Vector3(0, -0.02, 0.4), Vector3(0.14, 0.15, 0.06), GOLD, BRONZE_DARK, 4, 8)
				for q in 8:
					var a := TAU * q / 8.0
					l.prism(Vector3(sin(a) * 0.13, -0.02 + cos(a) * 0.14, 0.41), Vector3(sin(a) * 0.23, -0.02 + cos(a) * 0.24, 0.42), 0.03, 0.0, 4, GOLD)),
		"hips": _mesh(k + "hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.2, Vector2(0.43, 0.37), Vector2(0.5, 0.43), CRIMSON, CRIMSON_DARK)
			CultGear._band(l, 0.09, 0.0, Vector2(0.445, 0.385), Vector2(0.445, 0.385), LEATHER, LEATHER_DARK)
			_strips(l, 14, -0.1, Vector2(0.48, 0.42), Vector3(0.12, 0.24, 0.025), LEATHER, LEATHER.lightened(0.08))
			for q in 14:
				var a := TAU * (q + 0.5) / 14.0
				l.box(Vector3(sin(a) * 0.51, -0.18, cos(a) * 0.45), Vector3(0.05, 0.05, 0.04), BRONZE)),
		"lowerleg.l": _mesh(k + "greave", _greave),
		"lowerleg.r": _mesh(k + "greave", _greave),
		"handslot.l": _mesh(k + "shield", func(l: LowPoly) -> void:
			# The tower shield: a third of a barrel, as tall as its man, its boss and its wings in bronze.
			var tall := 1.42 if not chief else 1.1
			for q in 5:
				var a := (q - 2) * 0.24
				l.turned_box(Vector3(sin(a) * 0.95, 0.1, cos(a) * 0.95 - 0.8), Vector3(0.24, tall, 0.045), CRIMSON.lerp(DARK, 0.1 * (q % 2)), Basis(Vector3.UP, a))
				for e: float in [-1.0, 1.0]:
					l.turned_box(Vector3(sin(a) * 0.96, 0.1 + e * tall * 0.49, cos(a) * 0.96 - 0.8), Vector3(0.25, 0.07, 0.07), BRONZE, Basis(Vector3.UP, a))
			for s: float in [-1.0, 1.0]:
				l.turned_box(Vector3(s * 0.5, 0.1, 0.03), Vector3(0.05, tall, 0.07), BRONZE, Basis(Vector3.UP, s * 0.55))
				for q in 3:
					l.turned_box(Vector3(s * (0.2 + q * 0.04), 0.28 + q * 0.13, 0.17 - q * 0.015), Vector3(0.28 - q * 0.05, 0.045, 0.03), GOLD, Basis(Vector3.BACK, s * (0.5 + q * 0.12)))
			l.ovoid(Vector3(0, 0.1, 0.17), Vector3(0.14, 0.14, 0.1), BRONZE, BRONZE_DARK, 4, 9)
			l.box(Vector3(0, -0.22, 0.17), Vector3(0.05, 0.44, 0.03), GOLD)
			_icicles(l, Vector3(-0.42, 0.1 - tall * 0.5, 0.06), Vector3(0.42, 0.1 - tall * 0.5, 0.06), Vector3.DOWN, 7, 0.2, 6)),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh(k + "shoulder", func(l: LowPoly) -> void:
			for q in 3:
				l.ovoid(Vector3(0, 0.0 + q * 0.07, 0), Vector3(0.175 - q * 0.012, 0.07, 0.175 - q * 0.012), VERDIGRIS.lerp(BRONZE, 0.3 + 0.25 * (q % 2)), BRONZE_DARK, 3, 10)
			CultGear._sleeve(l, 0.24, 0.1, 0.12, CRIMSON, CRIMSON_DARK))
		gear["lowerarm." + side] = _mesh(k + "bracer", func(l: LowPoly) -> void: l.prism(Vector3(0, 0.04, 0), Vector3(0, 0.22, 0), 0.105, 0.115, 8, LEATHER))
	gear["handslot.r"] = _mesh(k + "arm", func(l: LowPoly) -> void:
		if chief: # his standard is his weapon: a sword-headed staff under the eagle
			l.prism(Vector3(0, -0.8, 0), Vector3(0, 1.5, 0), 0.034, 0.03, 6, WOOD)
			for q in 3:
				l.prism(Vector3(0, 0.78 + q * 0.2, -0.02), Vector3(0, 0.78 + q * 0.2, 0.04), 0.12 - q * 0.012, 0.12 - q * 0.012, 10, GOLD)
			l.box(Vector3(0, 1.44, 0), Vector3(0.5, 0.05, 0.05), GOLD)
			l.box(Vector3(0, 1.22, 0.02), Vector3(0.42, 0.4, 0.02), CRIMSON)
			l.ovoid(Vector3(0, 1.63, 0), Vector3(0.08, 0.13, 0.1), GOLD, BRONZE_DARK, 4, 7)
			for s: float in [-1.0, 1.0]:
				for q in 4:
					l.turned_box(Vector3(s * (0.14 + q * 0.075), 1.68 + q * 0.05, -0.02), Vector3(0.1, 0.3 - q * 0.03, 0.03), GOLD.darkened(0.06 * (q % 2)), Basis(Vector3.BACK, s * (-0.35 - q * 0.12)))
			l.prism(Vector3(0, 1.72, 0.04), Vector3(0, 1.8, 0.16), 0.06, 0.02, 5, GOLD)
		else: # a pilum: wood, a pyramid of iron, a long thin neck and a barbed point
			l.prism(Vector3(0, -0.72, 0), Vector3(0, 0.72, 0), 0.032, 0.03, 6, WOOD)
			l.prism(Vector3(0, 0.68, 0), Vector3(0, 0.84, 0), 0.055, 0.03, 4, BRONZE_DARK)
			l.prism(Vector3(0, 0.84, 0), Vector3(0, 1.4, 0), 0.016, 0.014, 5, STEEL)
			l.prism(Vector3(0, 1.38, 0), Vector3(0, 1.58, 0), 0.045, 0.0, 4, STEEL.lightened(0.2))
			_icicles(l, Vector3(0, -0.4, 0.03), Vector3(0, 0.5, 0.03), Vector3(0, -0.8, 0.3), 4, 0.1, 8))
	return gear


static func _greave(l: LowPoly) -> void:
	l.prism(Vector3(0, -0.05, 0), Vector3(0, 0.13, 0), 0.115, 0.1, 8, BRONZE)
	l.ovoid(Vector3(0, -0.03, -0.09), Vector3(0.085, 0.07, 0.045), VERDIGRIS, BRONZE_DARK, 3, 8)


# --- The Horse Lords -----------------------------------------------------------------------------------

static func steppe(chief: bool) -> Dictionary:
	var k := "khan_" if chief else "ste_"
	var cloth := FELT_BLUE if chief else FELT
	var gear := {
		"head": _mesh(k + "helm", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.55, -0.02), Vector3(0, 0.98, -0.03), 0.55, 0.26, 10, IRON.lightened(0.1))
			l.prism(Vector3(0, 0.98, -0.03), Vector3(0, 1.28, -0.03), 0.26, 0.03, 10, GOLD if chief else BRONZE)
			for q in 5:
				var a := TAU * q / 5.0
				l.prism(Vector3(sin(a) * 0.555, 0.55, cos(a) * 0.555 - 0.02), Vector3(sin(a) * 0.265, 0.99, cos(a) * 0.265 - 0.03), 0.028, 0.02, 4, BRONZE)
			# A roll of fur round it, and felt down over the ears and the neck.
			for q in 14:
				var a := TAU * q / 14.0
				l.ovoid(Vector3(sin(a) * 0.53, 0.53, cos(a) * 0.53 - 0.02), Vector3(0.15, 0.11, 0.13), (WOLF if chief else FUR).lightened(0.05 * (q % 3)), FUR_DARK, 3, 6)
			for q in 7:
				var a := PI + (q - 3) * 0.42
				l.turned_box(Vector3(sin(a) * 0.52, 0.18, cos(a) * 0.52), Vector3(0.26, 0.62, 0.05), cloth.darkened(0.08 * (q % 2)), Basis(Vector3.UP, a))
			l.box(Vector3(0, 0.36, 0.44), Vector3(0.62, 0.22, 0.05), DARK)
			l.ovoid(Vector3(0, 0.12, 0.42), Vector3(0.36, 0.2, 0.14), cloth.darkened(0.15), cloth.darkened(0.4), 3, 9) # a scarf over the mouth, stiff with breath
			_icicles(l, Vector3(-0.2, 0.0, 0.52), Vector3(0.2, 0.0, 0.52), Vector3.DOWN, 5, 0.16, 11)
			# The plume: horsehair, and for the Khan three of them.
			for s: float in ([0.0, -1.0, 1.0] if chief else [0.0]):
				var top := Vector3(s * 0.14, 1.3 - absf(s) * 0.14, -0.04)
				for q in 4:
					l.prism(top, top + Vector3(s * 0.12 + (q - 1.5) * 0.05, -0.12 - q * 0.1, -0.34 - q * 0.06), 0.045, 0.01, 4, CRIMSON if chief else DARK.lightened(0.14))),
		"head:glow": _eyes(0.37, 0.485),
		"chest": _mesh(k + "chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.52, Vector2(0.38, 0.33), Vector2(0.44, 0.38), cloth, cloth.darkened(0.35))
			for row in 5: # lamellar: rows of little plates laced over one another
				_strips(l, 13, 0.14 - row * 0.13, Vector2(0.4 + row * 0.01, 0.35 + row * 0.01), Vector3(0.17, 0.15, 0.03), LAMELLAR.lerp(BRONZE, 0.25 if chief else 0.0), LAMELLAR.darkened(0.14))
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 0.36, 0.24, -0.02), Vector3(0.2, 0.1, 0.26), WOLF if chief else FUR, FUR_DARK, 3, 8)
			# The quiver at its back.
			l.prism(Vector3(0.2, -0.45, -0.42), Vector3(-0.2, 0.32, -0.46), 0.09, 0.11, 7, LEATHER)
			for q in 5:
				var o := Vector3(-0.2 + (q % 3 - 1) * 0.05, 0.32, -0.46 + (q / 3) * 0.05)
				l.prism(o, o + Vector3(-0.08, 0.24, -0.01), 0.012, 0.012, 4, WOOD)
				l.box(o + Vector3(-0.07, 0.21, -0.01), Vector3(0.05, 0.09, 0.012), RIME if q % 2 else CRIMSON)
			if chief: # the wolf whose pelt he wears, its jaw on his shoulder, its hide down his back
				CultGear._cape(l, 0.26, 1.05, 1.9, WOLF, WOLF, true)
				l.ovoid(Vector3(0.4, 0.4, 0.14), Vector3(0.15, 0.13, 0.24), WOLF, FUR_DARK, 4, 8)
				l.prism(Vector3(0.4, 0.37, 0.32), Vector3(0.4, 0.34, 0.5), 0.08, 0.045, 6, WOLF.darkened(0.1))
				for s: float in [-1.0, 1.0]:
					l.prism(Vector3(0.4 + s * 0.09, 0.5, 0.06), Vector3(0.4 + s * 0.12, 0.64, 0.02), 0.045, 0.0, 4, FUR_DARK)
					l.prism(Vector3(0.4 + s * 0.04, 0.31, 0.46), Vector3(0.4 + s * 0.04, 0.24, 0.47), 0.015, 0.0, 4, BONE)),
		"hips": _mesh(k + "hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.26, Vector2(0.44, 0.38), Vector2(0.54, 0.46), cloth, cloth.darkened(0.35))
			CultGear._band(l, 0.09, 0.0, Vector2(0.455, 0.395), Vector2(0.455, 0.395), GOLD if chief else LEATHER, LEATHER_DARK)
			_strips(l, 10, -0.12, Vector2(0.5, 0.43), Vector3(0.2, 0.26, 0.03), LAMELLAR, LAMELLAR.darkened(0.14), 0.5, TAU - 0.5)
			for q in 12:
				var a := TAU * q / 12.0
				l.prism(Vector3(sin(a) * 0.53, -0.24, cos(a) * 0.45), Vector3(sin(a) * 0.55, -0.34, cos(a) * 0.47), 0.05, 0.0, 4, FUR)),
		"handslot.l": _mesh(k + "bow", func(l: LowPoly) -> void:
			# The bent bow of horn and sinew, short, its tips turned forward.
			var points := [Vector3(0, -0.62, 0.2), Vector3(0, -0.56, 0.02), Vector3(0, -0.36, -0.1), Vector3(0, -0.12, 0.02), Vector3(0, 0, 0.06), Vector3(0, 0.12, 0.02), Vector3(0, 0.36, -0.1), Vector3(0, 0.56, 0.02), Vector3(0, 0.62, 0.2)]
			for q in points.size() - 1:
				l.prism(points[q], points[q + 1], 0.026 if q in [2, 3, 4, 5] else 0.02, 0.026 if q in [1, 2, 3, 4] else 0.02, 5, BONE if q % 2 else WOOD.darkened(0.2))
			l.prism(points[1] + Vector3(0, 0, -0.02), points[7] + Vector3(0, 0, -0.02) + Vector3.ZERO, 0.006, 0.006, 3, RIME)),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh(k + "shoulder", func(l: LowPoly) -> void:
			CultGear._sleeve(l, 0.25, 0.12, 0.13, cloth, cloth.darkened(0.3))
			for q in 3:
				l.prism(Vector3(0, 0.0 + q * 0.07, 0), Vector3(0, 0.08 + q * 0.07, 0), 0.15, 0.165, 7, LAMELLAR.darkened(0.12 * (q % 2))))
		gear["lowerarm." + side] = _mesh(k + "bracer", func(l: LowPoly) -> void:
			CultGear._sleeve(l, 0.2, 0.12, 0.13, cloth.darkened(0.1), FUR)
			l.prism(Vector3(0, 0.17, 0), Vector3(0, 0.23, 0), 0.15, 0.15, 8, FUR))
		gear["upperleg." + side] = _mesh(k + "breeches", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.04, 0), Vector3(0, 0.27, 0), 0.165, 0.135, 8, cloth.darkened(0.42)))
		gear["lowerleg." + side] = _mesh(k + "boot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.14, 0), 0.145, 0.115, 8, LEATHER)
			l.prism(Vector3(0, -0.09, 0), Vector3(0, -0.02, 0), 0.165, 0.165, 8, FUR))
	gear["handslot.r"] = _mesh(k + "sabre", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.1, 0), 0.028, 0.026, 6, LEATHER_DARK)
		l.box(Vector3(0, 0.11, 0), Vector3(0.05, 0.04, 0.2), GOLD if chief else BRONZE)
		var last := Vector3(0, 0.12, 0)
		for q in 7:
			var t := (q + 1) / 7.0
			var p := Vector3(0, 0.12 + t * (0.98 if chief else 0.8), -t * t * 0.24)
			l.turned_box((last + p) * 0.5, Vector3(0.022, last.distance_to(p) + 0.02, 0.085 - 0.03 * t), STEEL.lightened(0.1 * t), Basis(Vector3.RIGHT, atan2(last.z - p.z, p.y - last.y) * -1.0))
			last = p)
	return gear


# --- The Longships -------------------------------------------------------------------------------------

static func north(chief: bool) -> Dictionary:
	var k := "jarl_" if chief else "nor_"
	var gear := {
		"head": _mesh(k + "helm", func(l: LowPoly) -> void:
			if chief: # a bear's skull and skin over his helm, its teeth on his brow
				l.ovoid(Vector3(0, 0.62, -0.08), Vector3(0.6, 0.5, 0.62), FUR, FUR_DARK, 6, 12)
				l.ovoid(Vector3(0, 0.82, 0.3), Vector3(0.34, 0.24, 0.36), BONE, BONE.darkened(0.25), 5, 10)
				l.prism(Vector3(0, 0.76, 0.5), Vector3(0, 0.66, 0.84), 0.2, 0.12, 7, BONE)
				for s: float in [-1.0, 1.0]:
					l.ovoid(Vector3(s * 0.17, 0.86, 0.55), Vector3(0.075, 0.07, 0.05), DARK, DARK, 3, 6)
					l.prism(Vector3(s * 0.09, 0.6, 0.82), Vector3(s * 0.1, 0.4, 0.8), 0.035, 0.0, 5, BONE)
					l.ovoid(Vector3(s * 0.4, 1.02, -0.05), Vector3(0.12, 0.13, 0.07), FUR, FUR_DARK, 3, 7)
				for q in 14:
					var a := PI + (q - 6.5) * 0.3
					l.prism(Vector3(sin(a) * 0.5, 0.3, cos(a) * 0.5), Vector3(sin(a) * 0.62, -0.2 - 0.08 * (q % 2), cos(a) * 0.62), 0.12, 0.0, 4, FUR.darkened(0.08 * (q % 3)))
			else:
				l.ovoid(Vector3(0, 0.58, -0.02), Vector3(0.54, 0.46, 0.54), IRON.lightened(0.08), IRON, 6, 14)
				CultGear._band(l, 0.58, 0.48, Vector2(0.56, 0.56), Vector2(0.57, 0.57), STEEL.darkened(0.2), IRON)
				for q in 11: # the comb over its crown, and the band across
					var a := (q - 5) * 0.29
					l.turned_box(Vector3(0, 0.6 + cos(a) * 0.45, sin(a) * 0.53 - 0.02), Vector3(0.075, 0.07, 0.17), STEEL.darkened(0.2), Basis(Vector3.RIGHT, a))
					l.turned_box(Vector3(sin(a) * 0.53, 0.6 + cos(a) * 0.45, -0.02), Vector3(0.17, 0.05, 0.075), STEEL.darkened(0.28), Basis(Vector3.BACK, -a))
				for q in 9:
					var a := PI + (q - 4) * 0.36
					l.prism(Vector3(sin(a) * 0.5, 0.42, cos(a) * 0.5), Vector3(sin(a) * 0.58, -0.06, cos(a) * 0.58), 0.12, 0.02, 4, FUR.darkened(0.08 * (q % 3)))
			# The spectacles of iron, and the beard under them gone to ice.
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 0.17, 0.37, 0.46), Vector3(s * 0.17, 0.37, 0.52), 0.15, 0.13, 9, STEEL.darkened(0.15))
				l.prism(Vector3(s * 0.17, 0.37, 0.5), Vector3(s * 0.17, 0.37, 0.525), 0.09, 0.09, 9, DARK)
			l.box(Vector3(0, 0.3, 0.53), Vector3(0.07, 0.3, 0.05), STEEL.darkened(0.15))
			for q in 11:
				var a := (q - 5) * 0.2
				var from := Vector3(sin(a) * 0.4, 0.14, cos(a) * 0.44)
				l.prism(from, from + Vector3(0, -0.34 - 0.2 * cos(a * 1.6) - 0.06 * (q % 2), 0.08), 0.08, 0.0, 5, (FUR.lightened(0.1) if q % 2 else FUR).lerp(RIME, 0.45))),
		"head:glow": _eyes(0.37, 0.53, 0.17),
		"chest": _mesh(k + "chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.54, Vector2(0.39, 0.33), Vector2(0.45, 0.39), MAIL, MAIL.darkened(0.3))
			for row in 7:
				CultGear._band(l, 0.2 - row * 0.1, 0.17 - row * 0.1, Vector2(0.405 + row * 0.006, 0.345 + row * 0.006), Vector2(0.41 + row * 0.006, 0.35 + row * 0.006), MAIL.lightened(0.12), MAIL)
			l.turned_box(Vector3(0, -0.12, 0.38), Vector3(0.1, 0.95, 0.05), LEATHER, Basis(Vector3.BACK, 0.65))
			for q in 18: # a collar of fur over the shoulders
				var a := TAU * q / 18.0
				var o := Vector3(sin(a) * 0.4, 0.28, cos(a) * 0.32)
				l.prism(o, o + Vector3(sin(a) * 0.24, -0.2 - 0.05 * (q % 2), cos(a) * 0.22), 0.13, 0.0, 5, FUR.lightened(0.05 * (q % 3)))
			CultGear._cape(l, 0.12, 1.0 if chief else 0.72, 1.7, FUR if chief else Color(0.24, 0.3, 0.36), FUR_DARK, true)
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 0.2, 0.2, 0.37), Vector3(s * 0.2, 0.2, 0.42), 0.07, 0.06, 8, GOLD if chief else STEEL)),
		"hips": _mesh(k + "hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.24, Vector2(0.44, 0.38), Vector2(0.52, 0.45), MAIL, MAIL.darkened(0.3))
			CultGear._band(l, 0.09, -0.01, Vector2(0.46, 0.4), Vector2(0.46, 0.4), LEATHER, LEATHER_DARK)
			l.prism(Vector3(0, 0.04, 0.39), Vector3(0, 0.04, 0.45), 0.085, 0.07, 6, GOLD if chief else STEEL)
			_icicles(l, Vector3(-0.4, -0.22, 0.34), Vector3(0.4, -0.22, 0.34), Vector3.DOWN, 8, 0.14, 12)),
		"handslot.l": _mesh(k + "shield", func(l: LowPoly) -> void:
			for q in 7: # planks, painted in quarters, a boss and a rim
				var x := (q - 3) * 0.145
				var tall := 2.0 * sqrt(maxf(0.02, 0.27 - x * x))
				l.box(Vector3(x, 0, 0), Vector3(0.14, tall, 0.045), (Color(0.42, 0.14, 0.13) if q % 2 else Color(0.7, 0.62, 0.44)).darkened(0.05 * (q % 3)))
			for q in 18:
				var a := TAU * q / 18.0
				l.turned_box(Vector3(cos(a) * 0.52, sin(a) * 0.52, 0), Vector3(0.05, 0.19, 0.075), IRON, Basis(Vector3.BACK, a))
			l.ovoid(Vector3(0, 0, 0.05), Vector3(0.14, 0.14, 0.11), STEEL, IRON, 4, 9)
			for q in 4:
				var a := TAU * q / 4.0 + 0.6
				l.turned_box(Vector3(cos(a) * 0.3, sin(a) * 0.3, 0.03), Vector3(0.3, 0.035, 0.02), IRON, Basis(Vector3.BACK, a))
			l.ovoid(Vector3(0.12, 0.42, 0.03), Vector3(0.26, 0.07, 0.05), RIME, RIME, 3, 7)),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh(k + "sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.24, 0.125, 0.13, MAIL, MAIL.lightened(0.1)))
		gear["lowerarm." + side] = _mesh(k + "wrap", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, 0), Vector3(0, 0.22, 0), 0.105, 0.11, 8, LEATHER)
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.15, 0), 0.12, 0.12, 8, GOLD if chief else IRON))
		gear["lowerleg." + side] = _mesh(k + "boot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.05, 0), Vector3(0, 0.14, 0), 0.13, 0.11, 8, FUR)
			for q in 3:
				l.prism(Vector3(0, -0.02 + q * 0.05, 0), Vector3(0, q * 0.05, 0), 0.135, 0.13, 8, LEATHER_DARK))
	gear["handslot.r"] = _mesh(k + "axe", func(l: LowPoly) -> void:
		var tall := 1.1 if chief else 0.62
		l.prism(Vector3(0, -0.14 - tall * 0.25, 0), Vector3(0, tall, 0), 0.03, 0.026, 6, WOOD)
		for s: float in ([1.0, -1.0] if chief else [1.0]):
			l.turned_box(Vector3(0, tall - 0.08, s * 0.08), Vector3(0.045, 0.11, 0.14), IRON, Basis.IDENTITY)
			l.gable(Vector3(0, tall - 0.04, s * 0.12), Vector3(0, tall - 0.12, s * 0.12), Vector3(0, tall + 0.14, s * 0.36), STEEL)
			l.gable(Vector3(0, tall - 0.12, s * 0.12), Vector3(0, tall + 0.14, s * 0.36), Vector3(0, tall - 0.34, s * 0.34), STEEL.lightened(0.15))
		l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.12, 0), 0.036, 0.036, 6, LEATHER_DARK))
	return gear


# --- The Winter King's own -----------------------------------------------------------------------------

static func thrall() -> Dictionary:
	var gear := {
		"head": _mesh("thr_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.48, 0.0), Vector3(0.5, 0.53, 0.51), ICE_DARK, ICE_DARK.darkened(0.35), 5, 9)
			l.box(Vector3(0, 0.38, 0.45), Vector3(0.58, 0.17, 0.08), DARK)
			for q in 15: # a crown of ice that nobody gave it, grown up out of the skull
				var a := TAU * q / 15.0
				var o := Vector3(sin(a) * 0.42, 0.72, cos(a) * 0.42)
				l.prism(o, o + Vector3(sin(a) * 0.16, 0.3 + 0.26 * (q % 3) * 0.5, cos(a) * 0.16), 0.1, 0.0, 5, ICE.lerp(RIME, 0.4 * (q % 2)))
			for q in 5:
				l.prism(Vector3(-0.24 + q * 0.12, 0.16, 0.42), Vector3(-0.24 + q * 0.12, -0.08 - 0.06 * (q % 2), 0.46), 0.05, 0.0, 4, RIME)),
		"head:glow": _eyes(0.38, 0.5, 0.15),
		"chest": _mesh("thr_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.52, Vector2(0.37, 0.32), Vector2(0.42, 0.36), IRON, IRON.darkened(0.3))
			var r := RandomNumberGenerator.new()
			r.seed = 21
			for q in 11: # slabs grown through the mail
				var a := r.randf() * TAU
				l.turned_box(Vector3(sin(a) * 0.36, r.randf_range(-0.42, 0.18), cos(a) * 0.31), Vector3(r.randf_range(0.18, 0.32), r.randf_range(0.16, 0.34), 0.12), ICE.lerp(ICE_DARK, r.randf()), Basis(Vector3.UP, a) * Basis(Vector3.BACK, r.randf_range(-0.5, 0.5)))
			for q in 9:
				var s := -1.0 if q % 2 else 1.0
				var o := Vector3(s * r.randf_range(0.16, 0.42), 0.24, r.randf_range(-0.26, 0.04))
				l.prism(o, o + Vector3(s * 0.2, r.randf_range(0.26, 0.6), -0.18), 0.08, 0.0, 5, ICE if q % 3 else RIME)),
		"chest:glow": _mesh("thr_heart", func(l: LowPoly) -> void: l.prism(Vector3(0.06, -0.06, 0.33), Vector3(0.06, 0.1, 0.38), 0.06, 0.0, 5, COLD)),
		"hips": _mesh("thr_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.16, Vector2(0.43, 0.37), Vector2(0.48, 0.42), IRON, IRON.darkened(0.3))
			_icicles(l, Vector3(-0.42, -0.14, 0.2), Vector3(0.42, -0.14, 0.2), Vector3.DOWN, 9, 0.26, 22)
			_icicles(l, Vector3(-0.42, -0.14, -0.3), Vector3(0.42, -0.14, -0.3), Vector3.DOWN, 9, 0.26, 23)),
		"handslot.r": _mesh("thr_blade", func(l: LowPoly) -> void:
			# Its hand has grown into the blade.
			l.ovoid(Vector3(0, 0.02, 0), Vector3(0.11, 0.13, 0.11), ICE_DARK, ICE_DARK, 3, 7)
			l.prism(Vector3(0, 0.06, 0), Vector3(0, 0.95, -0.06), 0.085, 0.0, 4, ICE)
			for q in 3:
				l.prism(Vector3(0, 0.2 + q * 0.17, 0.03), Vector3(0, 0.36 + q * 0.17, 0.17 - q * 0.03), 0.045, 0.0, 4, RIME)),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh("thr_shoulder", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.03, 0), Vector3(0.17, 0.14, 0.17), ICE_DARK, IRON, 3, 7)
			l.prism(Vector3(0, 0.0, 0), Vector3(0, -0.2, -0.12), 0.09, 0.0, 5, ICE))
		gear["lowerarm." + side] = _mesh("thr_bracer", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, 0), Vector3(0, 0.22, 0), 0.11, 0.12, 6, IRON)
			for q in 3:
				l.prism(Vector3(0, 0.04 + q * 0.06, -0.08), Vector3(0, q * 0.06 - 0.04, -0.24), 0.04, 0.0, 4, ICE))
		gear["lowerleg." + side] = _mesh("thr_leg", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.05, 0), Vector3(0, 0.13, 0), 0.125, 0.11, 6, ICE_DARK)
			l.prism(Vector3(0, 0.0, -0.08), Vector3(0, -0.14, -0.2), 0.05, 0.0, 4, RIME))
	return gear
