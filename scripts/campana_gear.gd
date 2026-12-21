class_name CampanaGear
extends RefCounted
## What the tribes wear on Campanara for the battle of the bells (docs/CAMPANARA.md), on the shared
## humanoid bodies (Zombie.BODY_FILES), keyed by bone like SelvaGear (which hangs them on: SelvaGear.gear_for).
##   bell_silencer  a sapper of the tribes, sent to silence the towers: a hood of tarred sacking wound
##                  round the head, two ember glints in the slit; a bundle of tar-soaked wool on its back
##                  bound with rope, a coil of rope over the shoulder; a cracked handbell hung at its
##                  chest, the trophy of a tower already silenced; a heavy oak mallet in its right hand.
##   kite_raider    a raider of the tribes who glides down under a war kite: a cap of leather and bone
##                  goggles, a harness of straps over a padded jerkin, the kite's spars of bone and its
##                  sail of patched sailcloth on its back; a hooked axe in its right hand.
## Their mallet and axe drop from their hands when they fall (SelvaGear.drop_on_death).

const TAR := Color(0.08, 0.07, 0.06)
const TAR_SHINE := Color(0.16, 0.14, 0.12)
const SACK := Color(0.42, 0.36, 0.26)
const SACK_DARK := Color(0.28, 0.23, 0.16)
const ROPE := Color(0.62, 0.52, 0.34)
const WOOL := Color(0.2, 0.18, 0.15)
const OAK := Color(0.42, 0.28, 0.16)
const OAK_DARK := Color(0.24, 0.16, 0.09)
const BRONZE := Color(0.55, 0.38, 0.2)
const IRON := Color(0.32, 0.32, 0.34)
const EMBER := Color(1.0, 0.55, 0.2)
const LEATHER := Color(0.36, 0.24, 0.14)
const LEATHER_DARK := Color(0.2, 0.13, 0.08)
const BONE := Color(0.86, 0.82, 0.7)
const BONE_DARK := Color(0.6, 0.55, 0.44)
const SAIL := Color(0.62, 0.56, 0.44)
const SAIL_PATCH := Color(0.5, 0.26, 0.2)
const GLASS := Color(0.95, 0.75, 0.35)

static var _meshes := {}


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var l := LowPoly.new()
		build.call(l)
		_meshes[key] = l.commit()
	return _meshes[key]


static func silencer() -> Dictionary:
	return {
		"head": _mesh("silencer_hood", func(l: LowPoly) -> void:
			# Tarred sacking wound round and round the head, the turns showing, a slit left for the eyes.
			l.ovoid(Vector3(0, 0.46, -0.02), Vector3(0.52, 0.56, 0.52), SACK, SACK_DARK, 6, 12)
			for k in 6:
				var y := 0.16 + k * 0.11
				var r := 0.52 * sqrt(maxf(0.05, 1.0 - pow((y - 0.46) / 0.58, 2.0))) + 0.02
				l.prism(Vector3(0, y - 0.02, 0), Vector3(0, y + 0.03, 0), r, r, 12, TAR if k % 2 == 0 else TAR_SHINE)
			l.box(Vector3(0, 0.52, 0.46), Vector3(0.44, 0.09, 0.08), Color(0.02, 0.02, 0.02))
			# The end of the wrapping hanging down the back.
			l.turned_box(Vector3(0.08, 0.2, -0.48), Vector3(0.14, 0.5, 0.04), TAR_SHINE, Basis(Vector3.RIGHT, 0.3))),
		"head:glow": _mesh("silencer_eyes", func(l: LowPoly) -> void:
			for sx: float in [-1.0, 1.0]:
				l.ovoid(Vector3(sx * 0.12, 0.52, 0.5), Vector3(0.035, 0.022, 0.015), EMBER, EMBER, 2, 6)),
		"chest": _mesh("silencer_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.52, Vector2(0.38, 0.33), Vector2(0.44, 0.38), SACK, SACK_DARK)
			# The bundle of tarred wool on its back, lumpy, bound with rope.
			l.ovoid(Vector3(0, 0.02, -0.5), Vector3(0.36, 0.42, 0.24), WOOL, TAR, 4, 10)
			l.ovoid(Vector3(0.14, -0.22, -0.56), Vector3(0.2, 0.2, 0.16), TAR_SHINE, TAR, 3, 8)
			l.ovoid(Vector3(-0.16, 0.24, -0.55), Vector3(0.18, 0.18, 0.14), WOOL, TAR, 3, 8)
			for y: float in [-0.2, 0.2]:
				l.prism(Vector3(-0.38, y, -0.5), Vector3(0.38, y, -0.5), 0.03, 0.03, 4, ROPE)
			# Straps over the shoulders, a coil of rope over one of them.
			for sx: float in [-1.0, 1.0]:
				l.turned_box(Vector3(sx * 0.2, 0.1, 0.0), Vector3(0.08, 0.9, 0.82), ROPE.darkened(0.3), Basis(Vector3.FORWARD, sx * 0.12))
			l.prism(Vector3(-0.3, 0.16, 0.05), Vector3(-0.3, 0.3, 0.05), 0.24, 0.24, 10, ROPE)
			# The cracked handbell hung at its chest.
			CampanaBuilder.bell(l, Vector3(0, 0.08, 0.42), 0.2, BRONZE)
			l.box(Vector3(0.03, -0.02, 0.52), Vector3(0.015, 0.12, 0.02), Color(0.05, 0.05, 0.05))),
		"upperarm.l": _mesh("silencer_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, SACK, TAR)),
		"upperarm.r": _mesh("silencer_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, SACK, TAR)),
		"lowerarm.l": _mesh("silencer_wrap", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.115, TAR_SHINE, TAR)),
		"lowerarm.r": _mesh("silencer_wrap", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.115, TAR_SHINE, TAR)),
		"hips": _mesh("silencer_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.2, Vector2(0.45, 0.39), Vector2(0.5, 0.43), SACK_DARK, TAR)
			CultGear._band(l, 0.08, 0.02, Vector2(0.465, 0.405), Vector2(0.465, 0.405), ROPE.darkened(0.2), ROPE.darkened(0.4))
			# A pot of tar at its belt.
			l.prism(Vector3(0.42, -0.2, 0.12), Vector3(0.42, 0.04, 0.12), 0.11, 0.13, 8, IRON)
			l.prism(Vector3(0.42, 0.04, 0.12), Vector3(0.42, 0.06, 0.12), 0.1, 0.1, 8, TAR_SHINE)),
		"upperleg.l": _mesh("silencer_leg_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, SACK, SACK_DARK, 0.24, 0.27)),
		"upperleg.r": _mesh("silencer_leg_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, SACK, SACK_DARK, 0.24, 0.27)),
		"handslot.r": _mesh("silencer_mallet", func(l: LowPoly) -> void:
			# A heavy oak mallet, upright along +Y as the hand holds it, its head bound in iron.
			l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.42, 0), 0.03, 0.026, 6, OAK)
			l.turned_box(Vector3(0, 0.5, 0), Vector3(0.32, 0.17, 0.17), OAK_DARK, Basis.IDENTITY)
			for sx: float in [-0.12, 0.12]:
				l.turned_box(Vector3(sx, 0.5, 0), Vector3(0.03, 0.19, 0.19), IRON, Basis.IDENTITY)),
	}


static func raider() -> Dictionary:
	return {
		"head": _mesh("raider_cap", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.56, -0.02), Vector3(0.5, 0.42, 0.5), LEATHER, LEATHER_DARK, 5, 12)
			l.prism(Vector3(0, 0.48, 0), Vector3(0, 0.52, 0), 0.54, 0.54, 12, LEATHER_DARK)
			# Goggles of bone rims and amber glass, pushed up on the brow.
			for sx: float in [-1.0, 1.0]:
				l.prism(Vector3(sx * 0.15, 0.7, 0.4), Vector3(sx * 0.15, 0.7, 0.48), 0.11, 0.11, 8, BONE)
			l.box(Vector3(0, 0.7, 0.42), Vector3(0.12, 0.04, 0.04), BONE_DARK)
			l.prism(Vector3(-0.5, 0.62, 0), Vector3(0.5, 0.62, 0), 0.03, 0.03, 4, LEATHER_DARK)),
		"head:glow": _mesh("raider_lenses", func(l: LowPoly) -> void:
			for sx: float in [-1.0, 1.0]:
				l.prism(Vector3(sx * 0.15, 0.7, 0.48), Vector3(sx * 0.15, 0.7, 0.5), 0.08, 0.08, 8, GLASS)),
		"chest": _mesh("raider_chest", func(l: LowPoly) -> void:
			CultGear._band(l, 0.27, -0.52, Vector2(0.38, 0.33), Vector2(0.44, 0.38), LEATHER, LEATHER_DARK)
			for sx: float in [-1.0, 1.0]:
				l.turned_box(Vector3(sx * 0.18, 0.0, 0.02), Vector3(0.07, 1.0, 0.84), LEATHER_DARK, Basis(Vector3.FORWARD, sx * 0.2))
			l.box(Vector3(0, -0.1, 0.39), Vector3(0.3, 0.1, 0.06), BONE_DARK)
			# The war kite folded on its back: a cross of bone spars, the sail furled along them.
			l.prism(Vector3(0, -0.4, -0.45), Vector3(0, 1.1, -0.5), 0.03, 0.025, 5, BONE)
			l.prism(Vector3(-0.9, 0.62, -0.48), Vector3(0.9, 0.62, -0.48), 0.03, 0.03, 5, BONE)
			l.gable(Vector3(-0.9, 0.62, -0.5), Vector3(0, 1.1, -0.52), Vector3(0, -0.2, -0.47), SAIL)
			l.gable(Vector3(0.9, 0.62, -0.5), Vector3(0, 1.1, -0.52), Vector3(0, -0.2, -0.47), SAIL_PATCH)),
		"upperarm.l": _mesh("raider_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, LEATHER, LEATHER_DARK)),
		"upperarm.r": _mesh("raider_sleeve", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, LEATHER, LEATHER_DARK)),
		"hips": _mesh("raider_hips", func(l: LowPoly) -> void:
			CultGear._band(l, 0.08, -0.16, Vector2(0.45, 0.39), Vector2(0.5, 0.43), LEATHER, LEATHER_DARK)
			l.prism(Vector3(-0.42, -0.08, 0.1), Vector3(-0.42, -0.3, 0.1), 0.06, 0.06, 6, BONE)),
		"upperleg.l": _mesh("raider_leg_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, LEATHER, LEATHER_DARK, 0.24, 0.27)),
		"upperleg.r": _mesh("raider_leg_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, LEATHER, LEATHER_DARK, 0.24, 0.27)),
		"handslot.r": _mesh("raider_axe", func(l: LowPoly) -> void:
			l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.5, 0), 0.026, 0.022, 6, OAK)
			l.turned_box(Vector3(0, 0.44, 0.1), Vector3(0.02, 0.2, 0.18), IRON, Basis.IDENTITY)
			l.turned_box(Vector3(0, 0.36, 0.2), Vector3(0.02, 0.1, 0.06), IRON, Basis(Vector3.RIGHT, 0.6))),
	}


## The kite opened over a gliding raider: a wide diamond of patched sailcloth on bone spars.
static func open_kite_mesh() -> Mesh:
	return _mesh("raider_kite_open", func(l: LowPoly) -> void:
		var top := Vector3(0, 2.6, -0.2)
		var low := Vector3(0, 0.6, 0.6)
		var left := Vector3(-2.2, 1.7, 0.0)
		var right := Vector3(2.2, 1.7, 0.0)
		l.gable(left, top, low, SAIL)
		l.gable(right, top, low, SAIL_PATCH)
		l.prism(top, low, 0.04, 0.04, 5, BONE)
		l.prism(left, right, 0.04, 0.04, 5, BONE)
		for p: Vector3 in [left, right, top]:
			l.prism(p, Vector3(0, 1.4, 0), 0.012, 0.012, 3, ROPE))
