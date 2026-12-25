class_name RodamonGear
extends RefCounted
## What the Drovers wear (docs/RODAMON.md), on the shared humanoid bodies, hung by bone through SelvaGear.gear_for:
## undyed wool, ox leather, bells off the herds, and something red on every one of them.
##   drover        a hat as wide as a wheel with cords hung from its brim, a fleece, a hooked goad taller than he is
##   hookclimber   a wound face, rope over the shoulder, an iron claw in each hand, spikes on the boots
##   bough_raider  a hawk's mask of painted wood, a mantle of pine boughs, a belt of knives
##   salt_baron    a tall hat gone white, a coat sewn with mirrors, a cane, a sack of what the road is made of
##   herdmistress  a crown of horns with copper rods, a storm-blue mantle, a staff with a bull's brow

const KINDS := ["drover", "hookclimber", "bough_raider", "salt_baron", "herdmistress"]
const FLEECE := Color(0.7, 0.64, 0.52)
const FLEECE_DARK := Color(0.46, 0.4, 0.31)
const WOOL := Color(0.45, 0.37, 0.28)
const WOOL_DARK := Color(0.26, 0.21, 0.16)
const HIDE := Color(0.42, 0.28, 0.17)
const HIDE_DARK := Color(0.23, 0.15, 0.1)
const RED := Color(0.6, 0.14, 0.1)
const RED_DARK := Color(0.34, 0.08, 0.07)
const BONE := Color(0.84, 0.79, 0.66)
const HORN := Color(0.48, 0.39, 0.28)
const IRON := Color(0.22, 0.22, 0.26)
const STEEL := Color(0.58, 0.6, 0.66)
const BRASS := Color(0.78, 0.56, 0.24)
const WOOD := Color(0.4, 0.28, 0.17)
const PINE := Color(0.17, 0.3, 0.16)
const PINE_DARK := Color(0.09, 0.17, 0.1)
const SALT := Color(0.66, 0.65, 0.62)
const SALT_GREY := Color(0.42, 0.42, 0.44)
const MIRROR := Color(0.72, 0.86, 0.98)
const STORM := Color(0.2, 0.24, 0.33)
const STORM_DARK := Color(0.1, 0.12, 0.18)
const COPPER := Color(0.76, 0.42, 0.24)
const DARK := Color(0.03, 0.03, 0.035)
const SPARK := Color(0.72, 0.86, 1.0)
const EMBER := Color(1.0, 0.62, 0.28)


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	return SelvaGear._mesh("rodamon_" + key, build)


static func gear_for(model: String) -> Dictionary:
	match model:
		"drover": return drover()
		"hookclimber": return hookclimber()
		"bough_raider": return raider()
		"salt_baron": return baron()
		"herdmistress": return mistress()
	return {}


static func _eyes(col := EMBER, high := 0.37, deep := 0.5, wide := 0.16) -> ArrayMesh:
	return _mesh("eyes_%s_%.2f_%.2f" % [col.to_html(), high, deep], func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * wide, high, deep), Vector3(0.05, 0.032, 0.02), col, col, 3, 6))


## Locks of fleece round the shoulders and down the chest.
static func _fleece(l: LowPoly, rows: int, from: float, step: float, r: Vector2, long: float, a: Color, b: Color) -> void:
	for row in rows:
		for q in 15:
			var t := TAU * (q + 0.5 * (row % 2)) / 15.0
			var o := Vector3(sin(t) * (r.x + 0.012 * row), from - row * step, cos(t) * (r.y + 0.012 * row))
			l.prism(o, o + Vector3(sin(t) * 0.1, -long, cos(t) * 0.09), 0.105, 0.03, 5, a.lerp(b, 0.25 * ((q * 7 + row * 3) % 4)))


static func _bell(l: LowPoly, at: Vector3, size := 1.0) -> void:
	l.prism(at, at + Vector3(0, -0.07, 0) * size, 0.03 * size, 0.055 * size, 7, BRASS)
	l.prism(at + Vector3(0, -0.07, 0) * size, at + Vector3(0, -0.09, 0) * size, 0.062 * size, 0.062 * size, 7, BRASS.darkened(0.2))


static func _limbs(gear: Dictionary, k: String, sleeve: Color, cuff: Color, wrap: Color, boot: Color) -> void:
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh(k + "sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.135, 0.145, sleeve, cuff))
		gear["lowerarm." + side] = _mesh(k + "wrap", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.22, 0), 0.1, 0.112, 8, wrap)
			for q in 3:
				l.prism(Vector3(0, 0.03 + q * 0.065, 0), Vector3(0, 0.055 + q * 0.065, 0), 0.118, 0.12, 8, wrap.darkened(0.35)))
		gear["lowerleg." + side] = _mesh(k + "boot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.15, 0), 0.135, 0.115, 8, boot)
			for q in 3:
				l.prism(Vector3(0, -0.03 + q * 0.055, 0), Vector3(0, -0.005 + q * 0.055, 0), 0.142, 0.138, 8, boot.darkened(0.35)))


# --- The Drover -----------------------------------------------------------------------------------------------------

static func drover() -> Dictionary:
	var gear := {
		"head": _mesh("dro_head", func(l: LowPoly) -> void:
			# The hat: leather, wide as a wheel, turned up nowhere; a crown bound in red.
			l.ovoid(Vector3(0, 0.42, -0.04), Vector3(0.5, 0.5, 0.5), WOOL_DARK, DARK, 5, 11)
			l.prism(Vector3(0, 0.6, -0.02), Vector3(0, 0.72, -0.02), 0.96, 0.5, 14, HIDE)
			l.prism(Vector3(0, 0.57, -0.02), Vector3(0, 0.605, -0.02), 0.93, 0.97, 14, HIDE_DARK)
			l.prism(Vector3(0, 0.7, -0.02), Vector3(0, 1.02, -0.05), 0.5, 0.38, 11, HIDE.lightened(0.04))
			l.prism(Vector3(0, 0.71, -0.02), Vector3(0, 0.8, -0.03), 0.515, 0.49, 11, RED)
			for q in 21: # cords from the brim: one sees him, and not what he looks like
				var a := (q - 10) * 0.29
				var from := Vector3(sin(a) * 0.9, 0.58, cos(a) * 0.9 - 0.02)
				var long := 0.3 + 0.07 * (q % 3)
				l.prism(from, from + Vector3(0, -long, 0), 0.018, 0.014, 4, FLEECE if q % 2 else FLEECE_DARK)
				if q % 3 == 0:
					l.ovoid(from + Vector3(0, -long, 0), Vector3(0.035, 0.045, 0.035), RED, RED_DARK, 3, 5)
			CultGear._band(l, 0.36, 0.08, Vector2(0.5, 0.49), Vector2(0.47, 0.44), RED, RED_DARK)),
		"head:glow": _eyes(EMBER, 0.44, 0.47),
		"chest": _mesh("dro_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.26, -0.52, Vector2(0.38, 0.32), Vector2(0.43, 0.37), WOOL, WOOL_DARK)
			_fleece(l, 4, 0.27, 0.13, Vector2(0.38, 0.31), 0.2, FLEECE, FLEECE_DARK)
			l.turned_box(Vector3(0, -0.12, 0.41), Vector3(0.11, 1.0, 0.05), HIDE_DARK, Basis(Vector3.BACK, -0.6))
			for q in 3:
				_bell(l, Vector3(0.18 - q * 0.16, 0.0 - q * 0.23, 0.45))),
		"hips": _mesh("dro_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.3, Vector2(0.43, 0.37), Vector2(0.54, 0.47), WOOL, WOOL_DARK)
			CultGear._band(l, 0.1, -0.02, Vector2(0.455, 0.395), Vector2(0.46, 0.4), RED, RED_DARK)
			l.turned_box(Vector3(0.26, -0.26, 0.4), Vector3(0.15, 0.46, 0.035), RED, Basis(Vector3.UP, 0.5))
			_bell(l, Vector3(-0.3, -0.02, 0.33), 1.3)),
		"handslot.r": _mesh("dro_goad", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.75, 0), Vector3(0, 1.25, 0), 0.03, 0.026, 6, WOOD)
			var p := MapAstra.bend(Vector3(0, 1.2, 0), Vector3(0, 1.72, 0.06), Vector3(0, 1.34, 0.36), 6)
			for q in 6:
				l.prism(p[q], p[q + 1], lerpf(0.045, 0.0, q / 6.0), lerpf(0.045, 0.0, (q + 1) / 6.0), 5, STEEL if q > 2 else IRON)
			l.prism(Vector3(0, 1.22, 0), Vector3(0, 1.62, -0.03), 0.035, 0.0, 4, STEEL)
			l.prism(Vector3(0, 1.1, 0), Vector3(0, 1.22, 0), 0.045, 0.045, 6, RED)
			l.gable(Vector3(0, 1.14, -0.02), Vector3(0, 1.06, -0.02), Vector3(0.03, 0.82, -0.2), RED)),
	}
	_limbs(gear, "dro_", FLEECE_DARK, WOOL_DARK, HIDE, HIDE_DARK)
	return gear


# --- The Hookclimber --------------------------------------------------------------------------------------------------

static func hookclimber() -> Dictionary:
	var gear := {
		"head": _mesh("hoo_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.44, -0.02), Vector3(0.51, 0.52, 0.51), WOOL, WOOL_DARK, 6, 13)
			for q in 5: # wound in strips, a slit for the eyes
				if q != 2:
					CultGear._band(l, 0.86 - q * 0.17, 0.72 - q * 0.17, Vector2(0.36 + 0.09 * minf(q, 2.0), 0.36 + 0.09 * minf(q, 2.0)), Vector2(0.44 + 0.05 * minf(q, 2.0), 0.44 + 0.05 * minf(q, 2.0)), FLEECE if q % 2 else FLEECE_DARK, WOOL_DARK)
			l.box(Vector3(0, 0.4, 0.46), Vector3(0.62, 0.13, 0.08), DARK)
			for s: float in [-1.0, 1.0]: # the ends of it, flying behind
				l.turned_box(Vector3(s * 0.13, 0.34, -0.62), Vector3(0.15, 0.05, 0.5), RED, Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, s * 0.25))
			l.prism(Vector3(0, 0.94, -0.02), Vector3(0, 1.16, -0.16), 0.09, 0.05, 6, DARK) # a knot of hair
			l.ovoid(Vector3(0, 1.18, -0.2), Vector3(0.1, 0.1, 0.12), WOOL_DARK, DARK, 3, 6)),
		"head:glow": _eyes(EMBER, 0.4, 0.51),
		"chest": _mesh("hoo_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.26, -0.52, Vector2(0.365, 0.31), Vector2(0.4, 0.34), HIDE, HIDE_DARK)
			for q in 4:
				CultGear._band(l, 0.12 - q * 0.17, 0.08 - q * 0.17, Vector2(0.385, 0.33), Vector2(0.39, 0.335), HIDE_DARK, DARK)
			for q in 9: # forty metres of rope, over one shoulder
				for turn in 3:
					var a := q / 9.0 * TAU
					var c := (q + 1) / 9.0 * TAU
					var r := 0.5 + turn * 0.045
					var at := func(t: float) -> Vector3: return Vector3(cos(t) * r * 0.86, sin(t) * r * 0.9 - 0.12, 0.0).rotated(Vector3.BACK, 0.7) + Vector3(0, 0, sin(t * 2.0) * 0.12 + signf(sin(t)) * 0.0 + (0.3 if cos(t) < 0.4 else 0.1) * (1.0 if turn < 2 else 0.9))
					l.prism(at.call(a), at.call(c), 0.034, 0.034, 5, FLEECE.darkened(0.08 * turn))
			l.ovoid(Vector3(0, 0.27, 0), Vector3(0.44, 0.1, 0.36), RED, RED_DARK, 3, 11)),
		"hips": _mesh("hoo_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.2, Vector2(0.42, 0.36), Vector2(0.47, 0.41), WOOL_DARK, DARK)
			CultGear._band(l, 0.1, 0.0, Vector2(0.44, 0.38), Vector2(0.44, 0.38), IRON, DARK)
			for q in 6: # spare claws
				var a := -1.2 + q * 0.48
				var o := Vector3(sin(a) * 0.46, 0.03, cos(a) * 0.4)
				l.prism(o, o + Vector3(sin(a) * 0.04, -0.16, cos(a) * 0.04), 0.025, 0.02, 4, IRON)
				l.prism(o + Vector3(sin(a) * 0.04, -0.16, cos(a) * 0.04), o + Vector3(sin(a) * 0.14, -0.13, cos(a) * 0.14), 0.02, 0.0, 4, STEEL)),
	}
	for side: String in ["l", "r"]:
		gear["handslot." + side] = _mesh("hoo_claw", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.2, 0), 0.035, 0.035, 6, HIDE_DARK)
			l.prism(Vector3(0, 0.18, 0), Vector3(0, 0.42, 0.02), 0.045, 0.04, 6, IRON)
			var p := MapAstra.bend(Vector3(0, 0.4, 0.02), Vector3(0, 0.72, 0.3), Vector3(0, 0.28, 0.6), 6)
			for q in 6:
				l.prism(p[q], p[q + 1], lerpf(0.05, 0.0, q / 6.0), lerpf(0.05, 0.0, (q + 1) / 6.0), 5, STEEL if q > 1 else IRON)
			l.prism(Vector3(0, 0.36, 0), Vector3(0, 0.44, -0.16), 0.035, 0.0, 4, IRON))
	_limbs(gear, "hoo_", WOOL, RED_DARK, FLEECE_DARK, HIDE_DARK)
	for side: String in ["l", "r"]:
		gear["lowerleg." + side] = _mesh("hoo_boot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.05, 0), Vector3(0, 0.14, 0), 0.13, 0.11, 8, HIDE_DARK)
			CultGear._band(l, 0.06, 0.02, Vector2(0.135, 0.135), Vector2(0.135, 0.135), IRON, DARK, 0.0, 8)
			for q in 3:
				l.prism(Vector3((q - 1) * 0.06, 0.09, 0.12), Vector3((q - 1) * 0.08, 0.14, 0.27), 0.022, 0.0, 4, STEEL))
	return gear


# --- The Bough Raider ---------------------------------------------------------------------------------------------------

static func raider() -> Dictionary:
	var gear := {
		"head": _mesh("bou_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.45, -0.05), Vector3(0.52, 0.53, 0.5), PINE_DARK, DARK, 6, 12)
			# A hawk of painted wood: brow, beak, and the white bars down its cheeks.
			l.ovoid(Vector3(0, 0.44, 0.2), Vector3(0.44, 0.42, 0.3), WOOD, HIDE_DARK, 6, 11)
			l.prism(Vector3(0, 0.42, 0.42), Vector3(0, 0.3, 0.74), 0.15, 0.08, 6, BRASS)
			l.prism(Vector3(0, 0.3, 0.72), Vector3(0, 0.1, 0.72), 0.08, 0.0, 5, BRASS.darkened(0.2))
			for s: float in [-1.0, 1.0]:
				l.turned_box(Vector3(s * 0.2, 0.55, 0.44), Vector3(0.32, 0.08, 0.13), BONE, Basis(Vector3.BACK, s * 0.38))
				for q in 3:
					l.turned_box(Vector3(s * (0.26 + q * 0.055), 0.25 - q * 0.05, 0.4 - q * 0.05), Vector3(0.05, 0.22, 0.05), BONE if q % 2 == 0 else RED, Basis(Vector3.BACK, s * 0.4))
				l.ovoid(Vector3(s * 0.17, 0.42, 0.45), Vector3(0.09, 0.075, 0.06), DARK, DARK, 3, 7)
				for q in 5: # and its crest: feathers and pine
					var from := Vector3(s * (0.08 + q * 0.07), 0.9 - q * 0.05, -0.02 - q * 0.05)
					l.prism(from, from + Vector3(s * (0.1 + 0.06 * q), 0.42 - 0.05 * q, -0.3), 0.055, 0.0, 4, PINE if q % 2 else RED)),
		"head:glow": _eyes(Color(1.0, 0.82, 0.3), 0.42, 0.51, 0.17),
		"chest": _mesh("bou_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.26, -0.52, Vector2(0.365, 0.31), Vector2(0.4, 0.345), HIDE, HIDE_DARK)
			for row in 5: # boughs, laid like tiles
				for q in 13:
					var a := 0.75 + (q + 0.5 * (row % 2)) / 13.0 * (TAU - 1.5)
					var o := Vector3(sin(a) * (0.42 + row * 0.035), 0.32 - row * 0.19, cos(a) * (0.35 + row * 0.04))
					l.prism(o, o + Vector3(sin(a) * 0.14, -0.33, cos(a) * 0.14), 0.1, 0.0, 4, PINE.lerp(PINE_DARK, 0.3 * ((q + row) % 3)))
			l.turned_box(Vector3(0, -0.1, 0.36), Vector3(0.12, 0.95, 0.05), HIDE_DARK, Basis(Vector3.BACK, 0.62))
			for q in 5:
				var at := Vector3(-0.24 + q * 0.12, -0.27 + q * 0.17, 0.4)
				l.prism(at, at + Vector3(0.05, 0.13, 0.02), 0.024, 0.02, 4, WOOD)
				l.prism(at, at + Vector3(-0.05, -0.15, 0.0), 0.03, 0.0, 4, STEEL)),
		"hips": _mesh("bou_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.16, Vector2(0.42, 0.36), Vector2(0.47, 0.41), HIDE_DARK, DARK)
			for q in 14:
				var a := TAU * q / 14.0
				var o := Vector3(sin(a) * 0.45, 0.02, cos(a) * 0.39)
				l.prism(o, o + Vector3(sin(a) * 0.1, -0.36 - 0.06 * (q % 3), cos(a) * 0.1), 0.1, 0.0, 4, PINE if q % 3 else RED_DARK)),
		"handslot.r": _mesh("bou_knife", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.1, 0), 0.03, 0.03, 5, WOOD)
			l.turned_box(Vector3(0, 0.12, 0), Vector3(0.05, 0.04, 0.16), BRASS, Basis.IDENTITY)
			l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.42, 0.03), 0.055, 0.045, 4, STEEL)
			l.prism(Vector3(0, 0.42, 0.03), Vector3(0, 0.62, 0.12), 0.045, 0.0, 4, STEEL.lightened(0.1))),
	}
	_limbs(gear, "bou_", PINE_DARK, PINE, HIDE, HIDE_DARK)
	return gear


# --- The Salt Baron ---------------------------------------------------------------------------------------------------------

static func baron() -> Dictionary:
	var gear := {
		"head": _mesh("sal_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.42, -0.02), Vector3(0.49, 0.5, 0.49), SALT_GREY, SALT_GREY.darkened(0.4), 6, 13)
			# A tall hat of felt, white with the road, a mirror on its band.
			l.prism(Vector3(0, 0.66, -0.02), Vector3(0, 0.71, -0.02), 0.74, 0.76, 15, SALT_GREY)
			l.prism(Vector3(0, 0.7, -0.02), Vector3(0, 1.42, -0.12), 0.45, 0.52, 12, SALT)
			l.prism(Vector3(0, 1.4, -0.12), Vector3(0, 1.45, -0.125), 0.56, 0.55, 12, SALT_GREY)
			l.prism(Vector3(0, 0.71, -0.02), Vector3(0, 0.88, -0.04), 0.465, 0.475, 12, RED)
			l.prism(Vector3(0, 0.8, 0.4), Vector3(0, 0.8, 0.48), 0.12, 0.1, 9, BRASS)
			l.prism(Vector3(0, 0.8, 0.47), Vector3(0, 0.8, 0.492), 0.08, 0.08, 9, MIRROR)
			var r := RandomNumberGenerator.new()
			r.seed = 15
			for q in 16: # salt has grown on it
				var a := r.randf() * TAU
				var o := Vector3(sin(a) * 0.6, 0.71, cos(a) * 0.6)
				l.prism(o, o + Vector3(sin(a) * 0.05, r.randf_range(0.08, 0.2), cos(a) * 0.05), 0.045, 0.0, 4, SALT)
			# Smoked spectacles, and a beard waxed to two points.
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(s * 0.17, 0.38, 0.44), Vector3(s * 0.17, 0.38, 0.52), 0.14, 0.13, 10, BRASS)
				l.prism(Vector3(s * 0.17, 0.38, 0.5), Vector3(s * 0.17, 0.38, 0.53), 0.1, 0.1, 10, DARK)
				var p := MapAstra.bend(Vector3(s * 0.05, 0.16, 0.46), Vector3(s * 0.34, 0.06, 0.6), Vector3(s * 0.42, 0.3, 0.6), 5)
				MapAstra.rib(l, p, 0.05, 0.008, SALT, SALT_GREY, 5)
				l.prism(Vector3(s * 0.09, 0.06, 0.42), Vector3(s * 0.15, -0.34, 0.54), 0.11, 0.0, 5, SALT)),
		"head:glow": _eyes(Color(0.8, 0.95, 1.0), 0.38, 0.535, 0.17),
		"chest": _mesh("sal_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.54, Vector2(0.41, 0.35), Vector2(0.49, 0.42), SALT, SALT_GREY)
			l.box(Vector3(0, -0.12, 0.36), Vector3(0.2, 0.72, 0.1), RED)
			for s: float in [-1.0, 1.0]:
				l.turned_box(Vector3(s * 0.17, -0.02, 0.4), Vector3(0.12, 0.7, 0.06), SALT_GREY, Basis(Vector3.BACK, s * 0.12))
				l.ovoid(Vector3(s * 0.42, 0.24, 0), Vector3(0.19, 0.1, 0.24), SALT, SALT_GREY, 3, 8)
			for q in 4:
				l.prism(Vector3(0, 0.12 - q * 0.16, 0.41), Vector3(0, 0.12 - q * 0.16, 0.44), 0.03, 0.03, 7, BRASS)
			# The mirrors, sewn all over it: whatever is thrown at him he has seen coming.
			for row in 4:
				for q in 11:
					var a := 0.62 + (q + 0.5 * (row % 2)) / 11.0 * (TAU - 1.24)
					var o := Vector3(sin(a) * (0.44 + row * 0.02), 0.12 - row * 0.17, cos(a) * (0.375 + row * 0.018))
					var out := Vector3(sin(a), 0, cos(a))
					l.prism(o, o + out * 0.03, 0.06, 0.05, 6, BRASS)
					l.prism(o + out * 0.026, o + out * 0.036, 0.038, 0.038, 6, MIRROR)),
		"hips": _mesh("sal_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.1, -0.5, Vector2(0.47, 0.41), Vector2(0.66, 0.6), SALT, SALT_GREY)
			CultGear._band(l, 0.1, -0.02, Vector2(0.485, 0.425), Vector2(0.5, 0.44), RED, RED_DARK)
			for q in 13:
				var a := TAU * q / 13.0
				var o := Vector3(sin(a) * 0.63, -0.42, cos(a) * 0.57)
				l.prism(o, o + Vector3(sin(a), 0, cos(a)) * 0.04, 0.055, 0.045, 6, BRASS if q % 2 else MIRROR)),
		"handslot.r": _mesh("sal_cane", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.72, 0), Vector3(0, 0.66, 0), 0.032, 0.036, 7, DARK.lightened(0.1))
			l.prism(Vector3(0, 0.6, 0), Vector3(0, 0.68, 0), 0.055, 0.06, 8, BRASS)
			for q in 9: # a crystal as big as a fist, and what it does to a skull
				var a := q * 2.4
				var out := Vector3(sin(a) * 0.75, 0.35 + 0.1 * q, cos(a) * 0.75).normalized()
				l.prism(Vector3(0, 0.78, 0), Vector3(0, 0.78, 0) + out * (0.2 + 0.03 * (q % 3)), 0.075, 0.0, 5, SALT.lerp(MIRROR, 0.3 * (q % 3)))
			l.prism(Vector3(0, -0.72, 0), Vector3(0, -0.8, 0), 0.036, 0.02, 7, BRASS)),
		"handslot.l": _mesh("sal_sack", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.02, 0), Vector3(0, -0.12, 0.02), 0.05, 0.08, 7, FLEECE_DARK)
			l.ovoid(Vector3(0, -0.34, 0.03), Vector3(0.2, 0.25, 0.19), FLEECE, FLEECE_DARK, 5, 9)
			l.prism(Vector3(0, -0.1, 0.02), Vector3(0, -0.13, 0.02), 0.085, 0.085, 7, RED)),
	}
	_limbs(gear, "sal_", SALT, BRASS, SALT_GREY, DARK.lightened(0.08))
	return gear


# --- The Herdmistress ----------------------------------------------------------------------------------------------------------

static func mistress() -> Dictionary:
	var gear := {
		"head": _mesh("her_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.44, -0.02), Vector3(0.5, 0.52, 0.5), STORM, STORM_DARK, 6, 13)
			# A bull's brow over hers; horns, with copper run along them to where the sky is.
			l.ovoid(Vector3(0, 0.72, 0.14), Vector3(0.44, 0.24, 0.4), BONE, BONE.darkened(0.35), 5, 11)
			l.prism(Vector3(0, 0.7, 0.36), Vector3(0, 0.44, 0.62), 0.2, 0.11, 7, BONE)
			for s: float in [-1.0, 1.0]:
				var p := MapAstra.bend(Vector3(s * 0.36, 0.78, 0.02), Vector3(s * 0.98, 0.72, 0.02), Vector3(s * 0.82, 1.42, 0.08), 7)
				MapAstra.rib(l, p, 0.1, 0.025, HORN, HORN.darkened(0.4), 6)
				for q in 3:
					l.prism(p[1 + q * 2], (p[1 + q * 2] as Vector3).lerp(p[2 + q * 2], 0.5), 0.112 - q * 0.02, 0.11 - q * 0.02, 7, COPPER)
				l.prism(p[7], (p[7] as Vector3) + Vector3(0, 0.36, 0), 0.02, 0.008, 5, COPPER)
				l.ovoid(Vector3(s * 0.17, 0.5, 0.44), Vector3(0.09, 0.075, 0.07), DARK, DARK, 3, 7)
				for q in 4: # her plaits, bells in them
					var a := s * (1.5 + q * 0.32)
					var from := Vector3(sin(a) * 0.46, 0.36, cos(a) * 0.46)
					l.prism(from, from + Vector3(sin(a) * 0.1, -0.62 - 0.08 * q, cos(a) * 0.08), 0.07, 0.035, 5, SALT_GREY.lerp(STORM, 0.3 * (q % 2)))
					if q % 2 == 0:
						_bell(l, from + Vector3(sin(a) * 0.1, -0.62 - 0.08 * q, cos(a) * 0.08), 0.9)
			CultGear._band(l, 0.34, 0.08, Vector2(0.505, 0.5), Vector2(0.47, 0.45), RED, RED_DARK)),
		"head:glow": _mesh("her_glow", func(l: LowPoly) -> void:
			for s: float in [-1.0, 1.0]:
				l.ovoid(Vector3(s * 0.17, 0.5, 0.5), Vector3(0.055, 0.04, 0.02), SPARK, SPARK, 3, 6)
				l.ovoid(Vector3(s * 0.82, 1.8, 0.08), Vector3(0.05, 0.07, 0.05), SPARK, SPARK, 3, 6)),
		"chest": _mesh("her_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.54, Vector2(0.37, 0.31), Vector2(0.41, 0.35), STORM, STORM_DARK)
			CultGear._cape(l, 0.24, 1.25, 2.6, STORM, COPPER, false)
			for q in 17:
				var a := TAU * q / 17.0
				var o := Vector3(sin(a) * 0.4, 0.27, cos(a) * 0.33)
				l.prism(o, o + Vector3(sin(a) * 0.2, -0.2, cos(a) * 0.17), 0.11, 0.02, 5, Color(0.36, 0.38, 0.46).darkened(0.12 * (q % 3)))
			for q in 5:
				var x := (q - 2) * 0.11
				l.prism(Vector3(x, 0.08 - absf(x) * -0.4, 0.36), Vector3(x, -0.16 + absf(x) * 0.5, 0.39), 0.035, 0.05, 4, COPPER if q % 2 else BONE)),
		"hips": _mesh("her_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.1, -0.56, Vector2(0.43, 0.37), Vector2(0.62, 0.56), STORM, STORM_DARK)
			CultGear._band(l, 0.1, 0.0, Vector2(0.445, 0.385), Vector2(0.45, 0.39), COPPER, COPPER.darkened(0.4))
			for q in 9:
				var a := -1.3 + q * 0.32
				var o := Vector3(sin(a) * 0.5, -0.02, cos(a) * 0.44)
				l.turned_box(o + Vector3(sin(a) * 0.05, -0.24, cos(a) * 0.05), Vector3(0.09, 0.46, 0.025), RED if q % 2 else BONE.darkened(0.25), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.15))),
		"handslot.r": _mesh("her_staff", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.8, 0), Vector3(0, 1.05, 0), 0.032, 0.03, 6, WOOD)
			for q in 6:
				l.prism(Vector3(0, 0.3 + q * 0.12, 0), Vector3(0, 0.33 + q * 0.12, 0), 0.043, 0.043, 7, COPPER)
			l.ovoid(Vector3(0, 1.16, 0), Vector3(0.13, 0.12, 0.13), BONE, BONE.darkened(0.3), 4, 8)
			l.prism(Vector3(0, 1.14, 0.08), Vector3(0, 0.98, 0.2), 0.09, 0.05, 6, BONE)
			for s: float in [-1.0, 1.0]:
				MapAstra.rib(l, MapAstra.bend(Vector3(s * 0.1, 1.2, 0), Vector3(s * 0.42, 1.18, 0), Vector3(s * 0.3, 1.56, 0.04), 5), 0.045, 0.01, HORN, HORN.darkened(0.4), 5)
			l.prism(Vector3(0, 1.26, 0), Vector3(0, 1.62, 0), 0.016, 0.01, 5, COPPER)),
		"handslot.r:glow": _mesh("her_spark", func(l: LowPoly) -> void: l.ovoid(Vector3(0, 1.66, 0), Vector3(0.07, 0.09, 0.07), SPARK, SPARK, 4, 7)),
	}
	_limbs(gear, "her_", STORM, COPPER, HIDE, HIDE_DARK)
	return gear
