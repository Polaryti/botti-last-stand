class_name AlhoraGear
extends RefCounted
## What those of Alhora wear (docs/ALHORA.md), on the shared humanoid bodies, hung by bone through
## SelvaGear.gear_for. Two of them are of the city now, sand and what was left in it; two of the city then, in
## blue, gold and white.
##   sandbound    rags of linen over sand, and a mask of blue tile that holds it together
##   mirage       a rider's long robe and veil with nobody much in it, a curved knife
##   lamp_guard   a helm like a dome, scales of gold on blue, a halberd, and the lantern they see by
##   astrologer   a tall hat of stars, a mantle of night, an astrolabe, a staff with a turning ring

const KINDS := ["sandbound", "mirage", "lamp_guard", "astrologer"]
const SAND := Color(0.56, 0.42, 0.26)
const SAND_DARK := Color(0.36, 0.26, 0.17)
const LINEN := Color(0.64, 0.56, 0.42)
const LINEN_DARK := Color(0.42, 0.35, 0.26)
const TILE := Color(0.07, 0.3, 0.46)
const TILE_PALE := Color(0.2, 0.56, 0.64)
const WHITE := Color(0.8, 0.8, 0.76)
const GOLD := Color(0.86, 0.62, 0.24)
const BRONZE := Color(0.44, 0.29, 0.13)
const STEEL := Color(0.6, 0.64, 0.7)
const NIGHT := Color(0.09, 0.08, 0.26)
const NIGHT_DARK := Color(0.05, 0.04, 0.14)
const ROBE := Color(0.2, 0.28, 0.42)
const ROBE_DARK := Color(0.1, 0.15, 0.25)
const SHADOW := Color(0.02, 0.02, 0.03)
const EMBER := Color(1.0, 0.72, 0.3)


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	return SelvaGear._mesh("alhora_" + key, build)


static func gear_for(model: String) -> Dictionary:
	match model:
		"sandbound": return sandbound()
		"mirage": return mirage()
		"lamp_guard": return lamp_guard()
		"astrologer": return astrologer()
	return {}


static func _eyes(high: float, deep: float, wide: float, col := EMBER) -> ArrayMesh:
	return _mesh("eyes_%.2f_%.2f_%.2f_%s" % [high, deep, wide, col.to_html()], func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * wide, high, deep), Vector3(0.055, 0.03, 0.02), col, col, 3, 6))


## Strips hung round a waist or a hood, each its own length.
static func _rags(l: LowPoly, count: int, y: float, r: Vector2, long: float, a: Color, b: Color, seed: int, from := 0.0, to := TAU) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed
	for k in count:
		var t := lerpf(from, to, (k + 0.5) / count)
		var h := long * g.randf_range(0.6, 1.25)
		l.turned_box(Vector3(sin(t) * r.x, y - h * 0.5, cos(t) * r.y), Vector3(TAU * r.x / count * 1.05, h, 0.03), a if k % 2 else b, Basis(Vector3.UP, t) * Basis(Vector3.RIGHT, g.randf_range(-0.2, 0.05)))


static func sandbound() -> Dictionary:
	var gear := {
		"head": _mesh("sand_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.42, -0.03), Vector3(0.56, 0.52, 0.54), SAND, SAND_DARK, 6, 13)
			# A hood of old linen, wound.
			for q in 3:
				CultGear._band(l, 0.92 - q * 0.11, 0.78 - q * 0.11, Vector2(0.42 + q * 0.06, 0.42 + q * 0.06), Vector2(0.5 + q * 0.045, 0.5 + q * 0.045), LINEN if q % 2 else LINEN_DARK, LINEN_DARK)
			l.ovoid(Vector3(0, 0.88, -0.04), Vector3(0.42, 0.16, 0.42), LINEN, LINEN_DARK, 4, 10)
			_rags(l, 7, 0.3, Vector2(0.56, 0.54), 0.46, LINEN, LINEN_DARK, 5, 1.3, TAU - 1.3)
			# The mask: an eight-pointed star of glazed tile, cracked across.
			for k in 2:
				l.turned_box(Vector3(0, 0.4, 0.5 + k * 0.012), Vector3(0.62, 0.62, 0.07), TILE, Basis(Vector3.BACK, k * PI * 0.25))
			l.turned_box(Vector3(0, 0.4, 0.55), Vector3(0.36, 0.36, 0.05), WHITE, Basis(Vector3.BACK, PI * 0.25))
			for k in 8:
				var a := TAU * k / 8.0
				l.turned_box(Vector3(sin(a) * 0.29, 0.4 + cos(a) * 0.29, 0.555), Vector3(0.09, 0.09, 0.03), GOLD if k % 2 else TILE_PALE, Basis(Vector3.BACK, PI * 0.25 - a))
			l.prism(Vector3(-0.2, 0.66, 0.59), Vector3(0.02, 0.42, 0.6), 0.014, 0.02, 3, SHADOW)
			l.prism(Vector3(0.02, 0.42, 0.6), Vector3(0.1, 0.14, 0.59), 0.02, 0.01, 3, SHADOW)
			for s: float in [-1.0, 1.0]:
				l.box(Vector3(s * 0.15, 0.43, 0.565), Vector3(0.17, 0.09, 0.05), SHADOW)),
		"head:glow": _eyes(0.43, 0.6, 0.15),
		"chest": _mesh("sand_chest", func(l: LowPoly) -> void:
			for q in 6: # wound in strips, sand between
				CultGear._band(l, 0.24 - q * 0.13, 0.15 - q * 0.13, Vector2(0.4, 0.34), Vector2(0.42, 0.36), LINEN if q % 2 else LINEN_DARK, LINEN_DARK)
			l.ovoid(Vector3(0, -0.12, 0), Vector3(0.39, 0.42, 0.33), SAND, SAND_DARK, 5, 10)
			for k in 4:
				l.turned_box(Vector3(-0.2 + k * 0.13, 0.05 - (k % 2) * 0.2, 0.37), Vector3(0.15, 0.15, 0.04), TILE if k % 2 else TILE_PALE, Basis(Vector3.BACK, 0.4 * k))
			CultGear._band(l, 0.34, 0.2, Vector2(0.32, 0.28), Vector2(0.45, 0.39), LINEN_DARK, SAND_DARK)),
		"hips": _mesh("sand_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.1, 0.0, Vector2(0.42, 0.36), Vector2(0.44, 0.38), TILE, SHADOW)
			_rags(l, 13, 0.02, Vector2(0.45, 0.39), 0.42, LINEN, LINEN_DARK, 9)
			for k in 9:
				var a := TAU * k / 9.0
				l.prism(Vector3(sin(a) * 0.3, -0.34, cos(a) * 0.26), Vector3(sin(a) * 0.36, -0.52, cos(a) * 0.32), 0.12, 0.0, 5, SAND)),
		"handslot.r": _mesh("sand_arm", func(l: LowPoly) -> void:
			# What it picked up: a shard of the city, edged like a cleaver.
			l.prism(Vector3(0, -0.24, 0), Vector3(0, 0.12, 0), 0.04, 0.04, 6, LINEN_DARK)
			l.turned_box(Vector3(0, 0.4, 0.02), Vector3(0.05, 0.62, 0.3), TILE.lerp(SAND, 0.3), Basis(Vector3.RIGHT, 0.12))
			l.turned_box(Vector3(0, 0.62, 0.1), Vector3(0.045, 0.4, 0.22), TILE_PALE.lerp(SAND, 0.2), Basis(Vector3.RIGHT, 0.5))
			l.box(Vector3(0, 0.14, 0), Vector3(0.08, 0.08, 0.2), GOLD.darkened(0.3))),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh("sand_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.26, 0.13, 0.12, LINEN, LINEN_DARK))
		gear["lowerarm." + side] = _mesh("sand_wrap", func(l: LowPoly) -> void:
			for q in 3:
				l.prism(Vector3(0, 0.02 + q * 0.07, 0), Vector3(0, 0.07 + q * 0.07, 0), 0.12, 0.125, 7, LINEN if q % 2 else LINEN_DARK)
			l.prism(Vector3(0, 0.22, 0), Vector3(0, 0.34, 0), 0.1, 0.15, 6, SAND))
		gear["lowerleg." + side] = _mesh("sand_foot", func(l: LowPoly) -> void: l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.14, 0), 0.19, 0.1, 7, SAND))
	return gear


static func mirage() -> Dictionary:
	var gear := {
		"head": _mesh("mir_head", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.44, -0.02), Vector3(0.55, 0.52, 0.54), ROBE_DARK, NIGHT_DARK, 6, 13)
			for q in 4: # the turban
				var t := Basis(Vector3.BACK, 0.12 if q % 2 else -0.12)
				CultGear._band(l, 0.98 - q * 0.12, 0.84 - q * 0.12, Vector2(0.36 + q * 0.07, 0.36 + q * 0.07), Vector2(0.45 + q * 0.055, 0.45 + q * 0.055), ROBE.lightened(0.12) if q % 2 else ROBE, ROBE_DARK)
				l.turned_box(Vector3(0, 0.76 + q * 0.05, 0.5 - q * 0.05), Vector3(0.7 - q * 0.1, 0.06, 0.08), ROBE.lightened(0.2), t)
			l.ovoid(Vector3(0, 0.72, 0.53), Vector3(0.07, 0.09, 0.05), TILE_PALE, TILE, 4, 7)
			l.prism(Vector3(0, 0.78, 0.5), Vector3(0.02, 1.16, 0.42), 0.05, 0.0, 5, WHITE)
			l.box(Vector3(0, 0.46, 0.47), Vector3(0.66, 0.16, 0.12), SHADOW)
			l.turned_box(Vector3(0, 0.2, 0.47), Vector3(0.72, 0.42, 0.09), ROBE, Basis(Vector3.RIGHT, 0.1)) # the veil
			_rags(l, 6, 0.06, Vector2(0.5, 0.52), 0.34, ROBE, ROBE_DARK, 3, -0.8, 0.8)
			_rags(l, 6, 0.4, Vector2(0.52, 0.52), 0.8, ROBE, ROBE_DARK, 4, PI - 0.9, PI + 0.9)),
		"head:glow": _eyes(0.46, 0.55, 0.15, Color(0.75, 0.95, 1.0)),
		"chest": _mesh("mir_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.3, -0.5, Vector2(0.38, 0.32), Vector2(0.46, 0.4), ROBE, ROBE_DARK)
			for s: float in [-1.0, 1.0]: # its crossed belts, and the powder-horn between
				l.turned_box(Vector3(0, -0.08, 0.36), Vector3(0.1, 0.86, 0.04), GOLD.darkened(0.25), Basis(Vector3.BACK, s * 0.62) * Basis(Vector3.RIGHT, -0.06))
			l.ovoid(Vector3(0, -0.08, 0.4), Vector3(0.11, 0.11, 0.06), GOLD, BRONZE, 4, 8)
			CultGear._band(l, 0.36, 0.22, Vector2(0.34, 0.3), Vector2(0.46, 0.4), ROBE.lightened(0.14), ROBE)
			CultGear._cape(l, 0.24, 1.35, 2.0, ROBE, ROBE.lightened(0.2), true)),
		"hips": _mesh("mir_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.12, -0.02, Vector2(0.44, 0.38), Vector2(0.45, 0.39), Color(0.5, 0.14, 0.12), Color(0.28, 0.07, 0.07))
			CultGear._band(l, 0.0, -0.5, Vector2(0.44, 0.38), Vector2(0.62, 0.56), ROBE, ROBE_DARK)
			_rags(l, 16, -0.46, Vector2(0.62, 0.56), 0.16, ROBE.lightened(0.1), ROBE, 8)),
		"handslot.r": _mesh("mir_knife", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.14, 0), Vector3(0, 0.1, 0), 0.032, 0.028, 6, SHADOW)
			l.box(Vector3(0, 0.11, 0), Vector3(0.05, 0.04, 0.18), GOLD)
			var last := Vector3(0, 0.12, 0)
			for q in 6:
				var t := (q + 1) / 6.0
				var p := Vector3(0, 0.12 + t * 0.66, t * t * 0.34)
				l.turned_box((last + p) * 0.5, Vector3(0.02, last.distance_to(p) + 0.02, 0.1 - 0.06 * t), Color(0.7, 0.88, 0.95), Basis(Vector3.RIGHT, atan2(p.z - last.z, p.y - last.y)))
				last = p),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh("mir_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.27, 0.12, 0.15, ROBE, ROBE_DARK))
		gear["lowerarm." + side] = _mesh("mir_cuff", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.13, 0.21, ROBE.lightened(0.06), ROBE_DARK))
	return gear


static func lamp_guard() -> Dictionary:
	var gear := {
		"head": _mesh("lg_helm", func(l: LowPoly) -> void:
			# The helm: a dome in ribs, drawn up to a spike like the city's own.
			for q in 12:
				var a0 := TAU * q / 12.0
				var a1 := TAU * (q + 1) / 12.0
				for n in 4:
					var p := func(a: float, t: float) -> Vector3: return Vector3(sin(a) * cos(t) * 0.58, 0.55 + sin(t) * 0.62, cos(a) * cos(t) * 0.58)
					var t0 := n / 4.0 * PI * 0.5
					var t1 := (n + 1) / 4.0 * PI * 0.5
					var col := TILE if q % 2 else GOLD
					l._tri(p.call(a0, t0), p.call(a1, t0), p.call(a1, t1), Vector3(0, 0.55, 0), col)
					l._tri(p.call(a0, t0), p.call(a1, t1), p.call(a0, t1), Vector3(0, 0.55, 0), col)
			CultGear._band(l, 0.62, 0.48, Vector2(0.6, 0.6), Vector2(0.61, 0.61), WHITE, BRONZE)
			l.prism(Vector3(0, 1.14, 0), Vector3(0, 1.6, 0), 0.07, 0.0, 6, GOLD)
			l.ovoid(Vector3(0, 1.2, 0), Vector3(0.1, 0.08, 0.1), GOLD, BRONZE, 3, 7)
			l.box(Vector3(0, 0.36, 0.45), Vector3(0.62, 0.26, 0.08), SHADOW)
			l.box(Vector3(0, 0.36, 0.56), Vector3(0.07, 0.44, 0.05), GOLD) # the nasal
			for q in 11: # mail, hung from the rim all round but the face
				var a := lerpf(0.85, TAU - 0.85, (q + 0.5) / 11.0)
				l.turned_box(Vector3(sin(a) * 0.57, 0.2, cos(a) * 0.55), Vector3(0.3, 0.56, 0.04), STEEL.darkened(0.25 + 0.1 * (q % 2)), Basis(Vector3.UP, a))
			l.turned_box(Vector3(0, 0.08, 0.5), Vector3(0.62, 0.26, 0.05), STEEL.darkened(0.3), Basis(Vector3.RIGHT, 0.12))),
		"head:glow": _eyes(0.38, 0.5, 0.16, Color(1.0, 0.86, 0.5)),
		"chest": _mesh("lg_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.28, -0.5, Vector2(0.38, 0.32), Vector2(0.44, 0.38), TILE, ROBE_DARK)
			for row in 4: # scales
				for q in 12:
					var a := TAU * (q + 0.5 * (row % 2)) / 12.0
					l.turned_box(Vector3(sin(a) * (0.415 + row * 0.012), 0.14 - row * 0.15, cos(a) * (0.355 + row * 0.012)), Vector3(0.2, 0.2, 0.03), GOLD if (q + row) % 2 else GOLD.darkened(0.18), Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.12))
			l.turned_box(Vector3(0, 0.02, 0.4), Vector3(0.26, 0.26, 0.05), WHITE, Basis(Vector3.BACK, PI * 0.25))
			l.box(Vector3(0, 0.02, 0.41), Vector3(0.24, 0.24, 0.05), TILE)
			CultGear._cape(l, 0.24, 1.08, 1.9, WHITE, TILE)
			l.box(Vector3(0, 0.27, -0.36), Vector3(0.5, 0.06, 0.05), GOLD)),
		"hips": _mesh("lg_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.1, -0.02, Vector2(0.45, 0.39), Vector2(0.46, 0.4), Color(0.55, 0.14, 0.1), Color(0.3, 0.07, 0.06))
			CultGear._band(l, 0.0, -0.34, Vector2(0.44, 0.38), Vector2(0.55, 0.49), WHITE, LINEN_DARK)
			CultGear._band(l, -0.28, -0.36, Vector2(0.545, 0.485), Vector2(0.57, 0.51), TILE, SHADOW)),
		"handslot.r": _mesh("lg_halberd", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.9, 0), Vector3(0, 1.3, 0), 0.034, 0.03, 6, Color(0.2, 0.12, 0.08))
			l.prism(Vector3(0, 1.3, 0), Vector3(0, 1.86, 0), 0.05, 0.0, 4, STEEL)
			for q in 5: # a crescent blade
				var a := lerpf(-1.1, 1.1, q / 4.0)
				l.turned_box(Vector3(0, 1.16 + sin(a) * 0.3, 0.12 + cos(a) * 0.22), Vector3(0.03, 0.2, 0.15), STEEL.lightened(0.08 * (q % 2)), Basis(Vector3.RIGHT, -a))
			l.box(Vector3(0, 1.16, 0.08), Vector3(0.06, 0.2, 0.2), GOLD)
			for q in 4:
				l.prism(Vector3(0, 0.92, 0), Vector3(sin(q * 1.6) * 0.1, 0.68, cos(q * 1.6) * 0.1), 0.03, 0.0, 4, Color(0.6, 0.12, 0.1))),
		"handslot.l": _mesh("lg_lantern", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.0, 0), Vector3(0, -0.2, 0), 0.015, 0.015, 4, BRONZE)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, -0.34, 0), 0.04, 0.2, 6, GOLD)
			l.prism(Vector3(0, -0.72, 0), Vector3(0, -0.8, 0), 0.2, 0.16, 6, GOLD)
			for q in 6:
				var a := TAU * q / 6.0
				l.prism(Vector3(sin(a) * 0.19, -0.34, cos(a) * 0.19), Vector3(sin(a) * 0.19, -0.72, cos(a) * 0.19), 0.014, 0.014, 4, BRONZE)),
		"handslot.l:glow": _mesh("lg_flame", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.71, 0), Vector3(0, -0.36, 0), 0.15, 0.17, 6, EMBER)),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh("lg_shoulder", func(l: LowPoly) -> void:
			CultGear._sleeve(l, 0.26, 0.12, 0.13, WHITE, LINEN_DARK)
			for q in 3:
				l.ovoid(Vector3(0, q * 0.07, 0), Vector3(0.18 - q * 0.012, 0.07, 0.18 - q * 0.012), GOLD if q % 2 else TILE, BRONZE, 3, 9))
		gear["lowerarm." + side] = _mesh("lg_vambrace", func(l: LowPoly) -> void:
			l.prism(Vector3(0, 0.03, 0), Vector3(0, 0.24, 0), 0.115, 0.125, 8, GOLD.darkened(0.1))
			l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.16, 0), 0.13, 0.13, 8, TILE))
		gear["lowerleg." + side] = _mesh("lg_boot", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.14, 0), 0.125, 0.105, 8, Color(0.4, 0.12, 0.09))
			l.prism(Vector3(0, -0.04, -0.12), Vector3(0, 0.06, -0.24), 0.06, 0.0, 5, Color(0.4, 0.12, 0.09)))
	return gear


static func astrologer() -> Dictionary:
	var gear := {
		"head": _mesh("ast_hat", func(l: LowPoly) -> void:
			for q in 5: # the hat, tall and a little bent
				var y := 0.62 + q * 0.28
				var r := 0.5 - q * 0.085
				l.prism(Vector3(sin(q * 0.5) * 0.03, y, -q * 0.03), Vector3(sin((q + 1) * 0.5) * 0.03, y + 0.29, -(q + 1) * 0.03), r, r - 0.08, 11, NIGHT if q % 2 else NIGHT.lightened(0.04))
			l.prism(Vector3(0, 0.55, 0), Vector3(0, 0.66, 0), 0.66, 0.6, 14, GOLD)
			for q in 9:
				var a := q * 2.4
				var y := 0.8 + q * 0.12
				var r := 0.5 - (y - 0.62) * 0.3
				l.turned_box(Vector3(sin(a) * r, y, cos(a) * r - 0.05), Vector3(0.1, 0.1, 0.03), GOLD if q % 3 else WHITE, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.25))
			l.ovoid(Vector3(0, 0.38, 0.38), Vector3(0.42, 0.34, 0.2), Color(0.42, 0.29, 0.2), Color(0.26, 0.17, 0.12), 5, 9)
			l.box(Vector3(0, 0.46, 0.52), Vector3(0.62, 0.1, 0.1), SHADOW)
			for q in 9: # a beard combed to a point
				var x := (q - 4) * 0.075
				l.prism(Vector3(x, 0.24, 0.52), Vector3(x * 0.3, -0.42 + absf(x) * 0.9, 0.6), 0.065, 0.0, 4, WHITE.darkened(0.06 * (q % 2)))
			_rags(l, 8, 0.46, Vector2(0.53, 0.5), 0.5, WHITE.darkened(0.1), WHITE.darkened(0.18), 2, 1.5, TAU - 1.5)),
		"head:glow": _eyes(0.47, 0.57, 0.15, Color(0.7, 0.85, 1.0)),
		"chest": _mesh("ast_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.3, -0.5, Vector2(0.38, 0.32), Vector2(0.47, 0.41), NIGHT, NIGHT_DARK)
			CultGear._band(l, 0.38, 0.16, Vector2(0.34, 0.3), Vector2(0.52, 0.46), NIGHT.lightened(0.08), NIGHT_DARK)
			for q in 14:
				var a := TAU * q / 14.0
				l.turned_box(Vector3(sin(a) * 0.53, 0.17, cos(a) * 0.47), Vector3(0.1, 0.1, 0.03), GOLD, Basis(Vector3.UP, a) * Basis(Vector3.BACK, PI * 0.25))
			# The astrolabe on its chain.
			l.prism(Vector3(0, -0.1, 0.4), Vector3(0, -0.1, 0.44), 0.18, 0.18, 14, GOLD)
			l.prism(Vector3(0, -0.1, 0.44), Vector3(0, -0.1, 0.46), 0.13, 0.13, 12, TILE)
			l.turned_box(Vector3(0, -0.1, 0.47), Vector3(0.03, 0.3, 0.02), WHITE, Basis(Vector3.BACK, 0.7))
			CultGear._cape(l, 0.24, 1.38, 2.1, NIGHT, GOLD)
			for q in 7:
				l.turned_box(Vector3(-0.3 + (q % 3) * 0.3, -0.1 - (q / 3) * 0.4, -0.4 - (q / 3) * 0.06 - 0.03), Vector3(0.09, 0.09, 0.03), GOLD if q % 2 else WHITE, Basis(Vector3.BACK, PI * 0.25))),
		"hips": _mesh("ast_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.1, -0.02, Vector2(0.45, 0.39), Vector2(0.46, 0.4), GOLD, BRONZE)
			CultGear._band(l, 0.0, -0.52, Vector2(0.44, 0.38), Vector2(0.63, 0.57), NIGHT, NIGHT_DARK)
			CultGear._band(l, -0.46, -0.54, Vector2(0.62, 0.56), Vector2(0.65, 0.59), GOLD, BRONZE)),
		"handslot.r": _mesh("ast_staff", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.9, 0), Vector3(0, 1.1, 0), 0.03, 0.026, 6, Color(0.2, 0.13, 0.1))
			for q in 3:
				var t := Basis(Vector3.UP, q * 1.05) * Basis(Vector3.RIGHT, 0.4 * q)
				for n in 14:
					var a := TAU * n / 14.0
					l.turned_box(Vector3(0, 1.42, 0) + t * Vector3(sin(a), cos(a), 0) * (0.34 - q * 0.05), Vector3(0.17, 0.03, 0.04), GOLD if q % 2 == 0 else BRONZE, t * Basis(Vector3.BACK, -a))),
		"handslot.r:glow": _mesh("ast_star", func(l: LowPoly) -> void:
			for s: float in [-1.0, 1.0]:
				l.prism(Vector3(0, 1.42, 0), Vector3(0, 1.42 + s * 0.17, 0), 0.09, 0.0, 6, Color(0.62, 0.82, 1.0))),
	}
	for side: String in ["l", "r"]:
		gear["upperarm." + side] = _mesh("ast_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.27, 0.12, 0.15, NIGHT, NIGHT_DARK))
		gear["lowerarm." + side] = _mesh("ast_cuff", func(l: LowPoly) -> void:
			CultGear._sleeve(l, 0.24, 0.13, 0.24, NIGHT.lightened(0.05), NIGHT_DARK)
			l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.04, 0), 0.25, 0.25, 9, GOLD))
	return gear
