class_name SelvaGear
extends RefCounted
## What Venadora's people wear on Selvaria, on the shared humanoid bodies (Zombie.BODY_FILES), keyed by
## bone like CultGear; pieces keyed "bone:glow" are lit from inside.
##   selva_beater  the hunt's beaters, who drive the game towards the hunters: a mask of woven wicker
##                 over the whole head, a crown of bare twigs in it and two pale eye-holes; a smock of
##                 undyed wool belted with a hide strap hung with knuckle-bones; bark-cloth wrapped round
##                 the shins; a gourd rattle on a stick in the right hand, and in the left a clapper of
##                 bone discs strung on a short ash handle.
##   selva_master  the Master of the Horn, Venadora's huntsman (on "normal_a", tall): a wolf's pelt for a
##                 hood, the wolf's head over his brow, his face lost in its shadow but for two glints and a
##                 braided grey beard; a mantle of pelts in layers down to his calves; a leather jerkin
##                 under a baldric, three spare boar spears across his back; bolas at his belt; a boar
##                 spear in his right hand and the great hunting horn, bound in bronze, in his left.
##   trophy_thrall a hunter Venadora took as a trophy (on "normal_b"): a hood of moss over the head, its
##                 face a dark hollow, and nailed over it a trophy board with a deer's skull mounted on it,
##                 antlers spreading, two glints deep in the sockets; old hunting leathers gone green, a
##                 baldric, three broken arrows still in its back; moss-wrapped arms; a skinning knife with
##                 an antler grip in its right hand.
##   selva_archer  an Archer of the Hunt (on "normal_b"): a deep cowl shingled with leaves, its face a dark
##                 hollow with two green glints in it; a cloak of leaves over the shoulders and down the back;
##                 a quiver on its back, fletchings standing out of it; a bracer on the bow arm; a yew
##                 longbow in its left hand.
## When one falls, the glints go out and what it held drops from its hands and bounces (drop_on_death).
## A Thrall's trophy falls from its head too, and there is nothing under the moss.
## A Beater's mask stays on: nobody sees what is under it.

const WICKER := Color(0.66, 0.52, 0.3)
const WICKER_DARK := Color(0.4, 0.29, 0.15)
const TWIG := Color(0.3, 0.24, 0.18)
const WOOL := Color(0.56, 0.52, 0.42)
const WOOL_DARK := Color(0.38, 0.35, 0.28)
const HIDE := Color(0.42, 0.3, 0.2)
const BARK := Color(0.33, 0.27, 0.21)
const BONE := Color(0.86, 0.82, 0.7)
const GOURD := Color(0.74, 0.58, 0.28)
const GOURD_DARK := Color(0.46, 0.32, 0.14)
const ASH := Color(0.62, 0.55, 0.44)
const OCHRE_RED := Color(0.55, 0.22, 0.14)
const GLOW_EYE := Color(0.86, 1.0, 0.6)
const WOLF := Color(0.42, 0.4, 0.36)
const WOLF_DARK := Color(0.22, 0.21, 0.19)
const PELT_RED := Color(0.48, 0.3, 0.18)
const PELT_PALE := Color(0.62, 0.56, 0.46)
const LEATHER := Color(0.3, 0.21, 0.14)
const LEATHER_DARK := Color(0.18, 0.12, 0.08)
const HORN := Color(0.82, 0.74, 0.58)
const HORN_DARK := Color(0.3, 0.24, 0.17)
const BRONZE := Color(0.7, 0.5, 0.24)
const IRON := Color(0.42, 0.42, 0.44)
const BEARD := Color(0.6, 0.58, 0.54)

const MOSS := Color(0.3, 0.4, 0.22)
const MOSS_DARK := Color(0.16, 0.22, 0.12)
const BOARD := Color(0.36, 0.24, 0.14)
const BOARD_DARK := Color(0.2, 0.13, 0.07)
const SKULL := Color(0.88, 0.85, 0.74)
const SKULL_DARK := Color(0.56, 0.52, 0.42)

const TROPHY_MIDDLE := Vector3(0, 0.5, 0.47) # the trophy board's middle, in its own measure (thrall)
const TROPHY_LIES := 10.0 # how long a fallen Thrall's trophy lies on the ground, once it is no use
## While the Trophy Hall is shut, a fallen trophy is wanted: the host leaves a trophy to take up
## (Pickup.Kind.TROPHY) TROPHY_RISE seconds after the fall, and the one that fell goes as it comes.
const TROPHY_STAYS := 0.95
const TROPHY_RISE := 1.3

const GEARED := ["selva_beater", "selva_master", "trophy_thrall", "selva_archer", "bell_silencer", "kite_raider", # (these two are Campanara's: CampanaGear)
	"legionary", "legate", "steppe_rider", "steppe_khan", "draugr", "jarl", "frost_thrall", # Gelmar's: GelmarGear
	"sandbound", "mirage", "lamp_guard", "astrologer", # Alhora's: AlhoraGear
	"drover", "hookclimber", "bough_raider", "salt_baron", "herdmistress"] # Rodamón's: RodamonGear
## Pieces that come off when it falls (drop_on_death): what it held drops from its hands (an Archer's
## bow, in its left, falls as a Beater's clapper does).
const DROPS := {"handslot.r": "rattle", "handslot.l": "clapper", "head:skull": "skull"}

const LEAF := Color(0.25, 0.34, 0.16)
const LEAF_DARK := Color(0.13, 0.19, 0.09)
const LEAF_DRY := Color(0.42, 0.33, 0.17)
const YEW := Color(0.5, 0.3, 0.17)
const YEW_PALE := Color(0.78, 0.62, 0.4) # the sapwood, on the bow's back
const FLETCH := Color(0.7, 0.68, 0.6)

static var _meshes := {}


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var l := LowPoly.new()
		build.call(l)
		_meshes[key] = l.commit()
	return _meshes[key]


static func gear_for(model: String) -> Dictionary:
	match model:
		"selva_beater": return beater()
		"selva_master": return master()
		"trophy_thrall": return thrall()
		"selva_archer": return archer()
		"bell_silencer": return CampanaGear.silencer()
		"kite_raider": return CampanaGear.raider()
	if model in GelmarGear.KINDS:
		return GelmarGear.gear_for(model)
	if model in AlhoraGear.KINDS:
		return AlhoraGear.gear_for(model)
	if model in RodamonGear.KINDS:
		return RodamonGear.gear_for(model)
	return {}


## Wicker: strips woven over and under round an ellipsoid, from `lo` to `hi` of its height (-1 to 1),
## `ribs` uprights and `rows` rounds between them. Each strip is a thin flat box, so the weave reads
## as weave from any side and the light falls through the gaps between rounds.
static func _weave(l: LowPoly, centre: Vector3, radii: Vector3, lo: float, hi: float, ribs: int, rows: int, skip: Callable) -> void:
	for i in ribs:
		var a := TAU * i / ribs
		var last := Vector3.INF
		for k in rows + 1:
			var v := lerpf(lo, hi, float(k) / rows)
			var ring := sqrt(maxf(0.0, 1.0 - v * v))
			var at := centre + Vector3(sin(a) * radii.x * ring, v * radii.y, cos(a) * radii.z * ring)
			if last != Vector3.INF and not skip.call(a, v):
				l.prism(last, at, 0.018, 0.018, 4, WICKER_DARK)
			last = at
	for k in rows:
		var v := lerpf(lo, hi, (k + 0.5) / rows)
		var ring := sqrt(maxf(0.0, 1.0 - v * v))
		for i in ribs:
			var a0 := TAU * i / ribs
			var a1 := TAU * (i + 1) / ribs
			if skip.call((a0 + a1) * 0.5, v):
				continue
			# Over one rib and under the next: the round bulges out a little, then in.
			var out := 1.0 + (0.035 if (i + k) % 2 == 0 else -0.01)
			var p0 := centre + Vector3(sin(a0) * radii.x * ring * out, v * radii.y, cos(a0) * radii.z * ring * out)
			var p1 := centre + Vector3(sin(a1) * radii.x * ring * out, v * radii.y, cos(a1) * radii.z * ring * out)
			var col := WICKER.darkened(0.06 * ((i * 7 + k * 3) % 4))
			var along := p1 - p0
			var mid := (p0 + p1) * 0.5
			var flat := Basis.looking_at(along.normalized(), (mid - centre).normalized()) if along.length() > 0.001 else Basis.IDENTITY
			l.turned_box(mid, Vector3(0.07, 0.016, along.length() + 0.02), col, flat)


# The body, in its bones' own measure (Zombie.BODY_FILES "normal_b"; see CultGear): the head bone sits
# at the neck, the head above it 0.93 tall and 0.96 wide, its face at z 0.46, the eyes at y 0.36; the
# chest bone 0.27 below the neck, the torso 0.75 wide and 0.6 deep down to the hips 0.5 below it.

static func beater() -> Dictionary:
	return {
		"head": _mesh("beater_mask", func(l: LowPoly) -> void:
			# The wicker mask: a tall woven egg over the whole head, open in two holes for the eyes and a
			# slot for the mouth, a rim of thicker withy at its foot.
			var c := Vector3(0, 0.44, 0.0)
			var r := Vector3(0.57, 0.64, 0.57)
			_weave(l, c, r, -0.78, 0.86, 16, 9, func(a: float, v: float) -> bool:
				# The eye-holes and the mouth, on the face (+Z, angle near 0).
				var face := wrapf(a, -PI, PI)
				return (absf(face) < 0.75 and v > -0.12 and v < 0.12 and absf(absf(face) - 0.38) < 0.2) or (absf(face) < 0.22 and v > -0.5 and v < -0.36))
			l.prism(Vector3(0, -0.1, 0), Vector3(0, -0.04, 0), 0.4, 0.42, 14, WICKER_DARK)
			# Inside the weave, the dark of a face: nobody sees what is under it.
			l.ovoid(c, r * 0.96, Color(0.05, 0.05, 0.05), Color(0.02, 0.02, 0.02), 6, 14)
			# A crown of bare twigs pushed through the weave, forking, leaning back.
			for k in 7:
				var a := -1.2 + k * 0.4
				var foot := c + Vector3(sin(a) * r.x * 0.55, r.y * 0.72, cos(a) * r.z * 0.4 - 0.08)
				var tip := foot + Vector3(sin(a) * 0.22, 0.52 + (k % 3) * 0.08, -0.16 - absf(a) * 0.08)
				l.prism(foot, tip, 0.025, 0.008, 4, TWIG)
				var fork := foot.lerp(tip, 0.55)
				l.prism(fork, fork + Vector3(sin(a + 0.8) * 0.14, 0.16, -0.06), 0.012, 0.005, 3, TWIG)
			# A smear of red ochre across the brow: the hunt's mark.
			l.turned_box(c + Vector3(0, 0.26, r.z * 0.88), Vector3(0.5, 0.06, 0.03), OCHRE_RED, Basis(Vector3.RIGHT, -0.4))),
		"head:glow": _mesh("beater_eyes", func(l: LowPoly) -> void:
			# Two pale glints far back in the eye-holes.
			for x: float in [-0.21, 0.21]:
				l.ovoid(Vector3(x, 0.44, 0.44), Vector3(0.045, 0.035, 0.02), GLOW_EYE, GLOW_EYE, 2, 6)),
		"chest": _mesh("beater_chest", func(l: LowPoly) -> void:
			# A smock of undyed wool over the torso, loose, its neck laced with hide.
			CultGear._band(l, 0.27, -0.52, Vector2(0.36, 0.31), Vector2(0.44, 0.37), WOOL, WOOL_DARK)
			for k in 3:
				l.box(Vector3(0, 0.18 - k * 0.07, 0.33), Vector3(0.14, 0.02, 0.02), HIDE)
			# A pelt over one shoulder.
			l.turned_box(Vector3(-0.22, 0.12, 0.0), Vector3(0.34, 0.08, 0.66), HIDE.lightened(0.1), Basis(Vector3.FORWARD, 0.35))),
		"upperarm.l": _mesh("beater_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.13, WOOL)),
		"upperarm.r": _mesh("beater_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.13, WOOL)),
		"lowerarm.l": _mesh("beater_wrap_arm", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.12, BARK, HIDE)),
		"lowerarm.r": _mesh("beater_wrap_arm", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.12, BARK, HIDE)),
		"hips": _mesh("beater_hips", func(l: LowPoly) -> void:
			# A hide strap, the smock's skirt under it, and knuckle-bones on thongs that knock together.
			CultGear._band(l, 0.08, -0.16, Vector2(0.45, 0.39), Vector2(0.49, 0.42), WOOL, WOOL_DARK)
			CultGear._band(l, 0.08, 0.02, Vector2(0.465, 0.405), Vector2(0.465, 0.405), HIDE, HIDE.darkened(0.2))
			for k in 5:
				var a := -1.1 + k * 0.55
				var at := Vector3(sin(a) * 0.47, 0.0, cos(a) * 0.41)
				l.prism(at, at + Vector3(0, -0.12, 0), 0.008, 0.008, 3, HIDE)
				l.ovoid(at + Vector3(0, -0.15, 0), Vector3(0.03, 0.045, 0.025), BONE, BONE.darkened(0.3), 2, 5)),
		"upperleg.l": _mesh("beater_skirt_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, WOOL, WOOL_DARK, 0.24, 0.27)),
		"upperleg.r": _mesh("beater_skirt_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, WOOL, WOOL_DARK, 0.24, 0.27)),
		"lowerleg.l": _mesh("beater_shin", func(l: LowPoly) -> void: _shin(l)),
		"lowerleg.r": _mesh("beater_shin", func(l: LowPoly) -> void: _shin(l)),
		"handslot.r": _mesh("beater_rattle", func(l: LowPoly) -> void: _rattle(l)),
		"handslot.l": _mesh("beater_clapper", func(l: LowPoly) -> void:
			# A clapper: bone discs strung loose on a short ash handle, a thong at its foot.
			l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.42, 0), 0.024, 0.02, 6, ASH)
			l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.1, 0), 0.03, 0.03, 6, HIDE)
			for k in 5:
				var y := 0.2 + k * 0.045
				var tilt := Basis(Vector3.RIGHT, 0.35 * (1 if k % 2 else -1))
				l.turned_box(Vector3(0, y, 0), Vector3(0.13, 0.014, 0.13), BONE.darkened(0.05 * k), tilt)
			l.prism(Vector3(0, -0.06, 0), Vector3(0.04, -0.2, 0.02), 0.008, 0.005, 3, HIDE)),
	}


static func master() -> Dictionary:
	return {
		"head": _mesh("master_hood", func(l: LowPoly) -> void:
			# The hood: a wolf's pelt over the whole head, its face in deep shadow.
			l.ovoid(Vector3(0, 0.5, -0.06), Vector3(0.6, 0.58, 0.58), WOLF, WOLF_DARK, 6, 14)
			l.ovoid(Vector3(0, 0.36, 0.3), Vector3(0.4, 0.4, 0.22), Color(0.04, 0.04, 0.04), Color(0.02, 0.02, 0.02), 4, 12)
			# The wolf's head over his brow: its skull-cap, a long snout reaching out over his face, its
			# upper fangs hanging, its ears up, two dead dark eye-sockets.
			l.ovoid(Vector3(0, 0.86, 0.18), Vector3(0.34, 0.2, 0.34), WOLF, WOLF_DARK, 4, 10)
			l.prism(Vector3(0, 0.84, 0.36), Vector3(0, 0.74, 0.78), 0.18, 0.08, 7, WOLF)
			l.ovoid(Vector3(0, 0.75, 0.79), Vector3(0.07, 0.05, 0.05), WOLF_DARK.darkened(0.5), WOLF_DARK, 2, 6) # nose
			for sx: float in [-1.0, 1.0]:
				l.prism(Vector3(sx * 0.07, 0.68, 0.66), Vector3(sx * 0.06, 0.56, 0.68), 0.022, 0.003, 4, BONE) # fangs
				l.prism(Vector3(sx * 0.18, 0.98, 0.1), Vector3(sx * 0.24, 1.2, 0.02), 0.08, 0.01, 4, WOLF_DARK) # ears
				l.ovoid(Vector3(sx * 0.13, 0.88, 0.44), Vector3(0.045, 0.03, 0.03), Color(0.03, 0.03, 0.03), Color(0.03, 0.03, 0.03), 2, 5)
				# The forelegs, knotted under his chin.
				l.prism(Vector3(sx * 0.42, 0.3, 0.1), Vector3(sx * 0.12, -0.06, 0.4), 0.07, 0.05, 6, WOLF)
				l.prism(Vector3(sx * 0.12, -0.06, 0.4), Vector3(sx * 0.02, -0.08, 0.44), 0.05, 0.04, 5, WOLF_DARK)
			# The pelt falling down his back, ragged at the hem.
			l.turned_box(Vector3(0, 0.0, -0.42), Vector3(0.7, 0.8, 0.06), WOLF, Basis(Vector3.RIGHT, 0.2))
			for k in 5:
				l.prism(Vector3(-0.28 + k * 0.14, -0.38, -0.5), Vector3(-0.3 + k * 0.15, -0.56, -0.54), 0.06, 0.01, 4, WOLF_DARK)
			# His beard, grey and braided, out of the dark under the snout.
			l.ovoid(Vector3(0, 0.12, 0.42), Vector3(0.22, 0.16, 0.1), BEARD, BEARD.darkened(0.25), 3, 8)
			for sx: float in [-0.09, 0.09]:
				for k in 4:
					l.ovoid(Vector3(sx, 0.0 - k * 0.08, 0.45 - k * 0.012), Vector3(0.045, 0.05, 0.04), BEARD.darkened(0.05 * (k % 2)), BEARD.darkened(0.3), 2, 6)
				l.prism(Vector3(sx, -0.31, 0.41), Vector3(sx, -0.35, 0.41), 0.035, 0.035, 6, BRONZE)),
		"head:glow": _mesh("master_eyes", func(l: LowPoly) -> void:
			for x: float in [-0.15, 0.15]:
				l.ovoid(Vector3(x, 0.4, 0.5), Vector3(0.05, 0.03, 0.02), GLOW_EYE, GLOW_EYE, 2, 6)),
		"chest": _mesh("master_chest", func(l: LowPoly) -> void:
			# A leather jerkin, laced; the hunt's red mark across it.
			CultGear._band(l, 0.27, -0.52, Vector2(0.4, 0.34), Vector2(0.44, 0.38), LEATHER, LEATHER_DARK)
			for k in 4:
				l.box(Vector3(0, 0.15 - k * 0.12, 0.37), Vector3(0.12, 0.02, 0.02), HIDE)
			l.turned_box(Vector3(0.12, -0.1, 0.38), Vector3(0.06, 0.4, 0.02), OCHRE_RED, Basis(Vector3.FORWARD, 0.4))
			# The mantle of pelts: layer on layer over his shoulders and down his back to his calves, a
			# wolf's grey, a hind's red, a pale one, each ragged at its hem.
			for sx: float in [-1.0, 1.0]:
				l.turned_box(Vector3(sx * 0.34, 0.24, -0.02), Vector3(0.36, 0.12, 0.72), WOLF.lightened(0.05), Basis(Vector3.FORWARD, sx * 0.4))
				l.turned_box(Vector3(sx * 0.42, 0.04, 0.0), Vector3(0.2, 0.36, 0.66), PELT_RED, Basis(Vector3.FORWARD, sx * 0.18))
			var layers := [[0.1, 1.0, WOLF], [-0.4, 1.3, PELT_RED], [-0.85, 1.4, PELT_PALE], [-1.2, 1.2, WOLF_DARK]]
			for i in layers.size():
				var y: float = layers[i][0]
				var wide: float = layers[i][1]
				var col: Color = layers[i][2]
				l.turned_box(Vector3(0, y, -0.4 - i * 0.03), Vector3(wide * 1.02, 0.62, 0.05), col, Basis(Vector3.RIGHT, -0.12))
				for sx: float in [-1.0, 1.0]:
					# Its sides wrap forward round him a little, as a heavy mantle hangs.
					l.turned_box(Vector3(sx * wide * 0.5, y, -0.28 - i * 0.03), Vector3(0.05, 0.62, 0.26), col.darkened(0.08), Basis(Vector3.UP, sx * 0.3))
				for k in 7:
					var x := (-0.5 + k / 6.0) * wide * 0.95
					l.prism(Vector3(x, y - 0.28, -0.44 - i * 0.03), Vector3(x * 1.05, y - 0.42 - (k % 2) * 0.08, -0.48 - i * 0.03), 0.07, 0.01, 4, col.darkened(0.25))
			# A tail hanging from the mantle's edge.
			l.prism(Vector3(0.36, -0.7, -0.4), Vector3(0.42, -1.25, -0.46), 0.07, 0.02, 6, PELT_RED.darkened(0.1))
			# The baldric, bronze-ringed, and three spare boar spears across his back.
			l.turned_box(Vector3(0, -0.1, 0.0), Vector3(0.07, 1.0, 0.86), LEATHER_DARK, Basis(Vector3.FORWARD, 0.75))
			for k in 3:
				l.prism(Vector3(-0.18 + k * 0.08, -0.25, 0.38), Vector3(-0.18 + k * 0.08, -0.25, 0.4), 0.04, 0.04, 6, BRONZE)
			for k in 3:
				var base := Vector3(-0.35 + k * 0.1, -0.7, -0.52)
				var tip := Vector3(0.45 + k * 0.08, 1.15 - k * 0.05, -0.5)
				l.prism(base, tip, 0.028, 0.026, 5, ASH.darkened(0.15))
				l.prism(tip, tip + (tip - base).normalized() * 0.28, 0.06, 0.0, 4, IRON)
				var lug := tip - (tip - base).normalized() * 0.02
				l.prism(lug + Vector3(-0.08, 0, 0), lug + Vector3(0.08, 0, 0), 0.016, 0.016, 4, IRON.darkened(0.2))),
		"upperarm.l": _mesh("master_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.14, 0.15, WOLF, WOLF_DARK)),
		"upperarm.r": _mesh("master_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.14, 0.15, WOLF, WOLF_DARK)),
		"lowerarm.l": _mesh("master_bracer", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.22, 0.12, 0.13, LEATHER, BRONZE)),
		"lowerarm.r": _mesh("master_bracer", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.22, 0.12, 0.13, LEATHER, BRONZE)),
		"hips": _mesh("master_hips", func(l: LowPoly) -> void:
			# A broad belt with a bronze buckle; hanging from it, a skinning knife and a set of bolas, three
			# stones on cords.
			CultGear._band(l, 0.1, -0.2, Vector2(0.47, 0.41), Vector2(0.5, 0.44), LEATHER, LEATHER_DARK)
			CultGear._band(l, 0.1, 0.0, Vector2(0.49, 0.43), Vector2(0.49, 0.43), LEATHER_DARK, LEATHER_DARK.darkened(0.3))
			l.box(Vector3(0, 0.05, 0.44), Vector3(0.14, 0.12, 0.03), BRONZE)
			l.turned_box(Vector3(0.34, -0.1, 0.3), Vector3(0.05, 0.3, 0.03), IRON, Basis(Vector3.FORWARD, 0.2))
			l.prism(Vector3(0.36, 0.06, 0.3), Vector3(0.38, 0.16, 0.3), 0.03, 0.03, 5, HORN_DARK)
			for k in 3:
				var a := -0.9 + k * 0.25
				var top := Vector3(sin(a) * 0.5, 0.0, cos(a) * 0.43)
				var stone := top + Vector3(0, -0.24 - k * 0.04, 0.02)
				l.prism(top, stone, 0.008, 0.008, 3, HIDE)
				l.ovoid(stone, Vector3(0.05, 0.055, 0.05), Color(0.46, 0.44, 0.4), Color(0.28, 0.27, 0.25), 2, 6)),
		"upperleg.l": _mesh("master_leg_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, LEATHER, LEATHER_DARK, 0.26, 0.28)),
		"upperleg.r": _mesh("master_leg_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, LEATHER, LEATHER_DARK, 0.26, 0.28)),
		"lowerleg.l": _mesh("master_shin", func(l: LowPoly) -> void: _master_shin(l)),
		"lowerleg.r": _mesh("master_shin", func(l: LowPoly) -> void: _master_shin(l)),
		"handslot.r": _mesh("master_spear", func(l: LowPoly) -> void: boar_spear(l)),
		"handslot.l": _mesh("master_horn", func(l: LowPoly) -> void: great_horn(l)),
	}


## Hide wrapped up a shin and cross-strapped, a fur cuff at the top.
static func _master_shin(l: LowPoly) -> void:
	l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.15, 0), 0.115, 0.11, 8, HIDE)
	for k in 3:
		l.turned_box(Vector3(0, 0.03 + k * 0.045, 0.1), Vector3(0.2, 0.018, 0.02), LEATHER_DARK, Basis(Vector3.FORWARD, 0.5 * (1 if k % 2 else -1)))
	l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.04, 0), 0.13, 0.125, 8, WOLF)


## A boar spear, built upright along +Y as the hand holds it: an ash shaft wrapped in hide at the grip,
## a broad leaf blade and the two lugs below it that stop a charging boar running up the shaft.
static func boar_spear(l: LowPoly) -> void:
	l.prism(Vector3(0, -0.9, 0), Vector3(0, 1.6, 0), 0.035, 0.032, 6, ASH.darkened(0.1))
	l.prism(Vector3(0, -0.1, 0), Vector3(0, 0.25, 0), 0.045, 0.045, 6, HIDE)
	l.prism(Vector3(0, 1.58, 0), Vector3(0, 1.7, 0), 0.045, 0.04, 6, IRON.darkened(0.15)) # the socket
	l.prism(Vector3(-0.13, 1.66, 0), Vector3(0.13, 1.66, 0), 0.025, 0.025, 5, IRON.darkened(0.2)) # the lugs
	l.turned_box(Vector3(0, 1.95, 0), Vector3(0.16, 0.48, 0.025), IRON.lightened(0.15), Basis.IDENTITY)
	l.prism(Vector3(0, 2.19, 0), Vector3(0, 2.36, 0), 0.08, 0.0, 4, IRON.lightened(0.25))
	for k in 2:
		l.prism(Vector3(0, 1.5 - k * 0.05, 0), Vector3(0.03, 1.3 - k * 0.08, 0.02), 0.012, 0.006, 3, OCHRE_RED) # red ribbons


## The great hunting horn, an aurochs horn bound in bronze, held in the hand by its middle along +Y:
## the mouthpiece up at the end of the narrow tip, the horn curving down and out to the wide bell.
static func great_horn(l: LowPoly) -> void:
	var pts: Array[Vector3] = []
	for k in 9:
		var t := k / 8.0
		pts.append(Vector3(0.0, 0.45 - t * 0.95, sin(t * PI * 0.85) * 0.28 + t * 0.12))
	for k in 8:
		var r0 := lerpf(0.03, 0.17, pow(k / 8.0, 1.6))
		var r1 := lerpf(0.03, 0.17, pow((k + 1) / 8.0, 1.6))
		l.prism(pts[k], pts[k + 1], r0, r1, 9, HORN.lerp(HORN_DARK, (k % 2) * 0.15 + k * 0.04))
		if k in [1, 4, 7]:
			l.prism(pts[k] + (pts[k + 1] - pts[k]) * 0.4, pts[k] + (pts[k + 1] - pts[k]) * 0.6, r0 + 0.012, r1 + 0.012, 9, BRONZE)
	l.prism(pts[8], pts[8] + (pts[8] - pts[7]).normalized() * 0.03, 0.18, 0.19, 10, BRONZE) # the bell's rim
	l.prism(pts[0] + Vector3(0, 0.06, 0), pts[0], 0.04, 0.03, 7, BRONZE) # the mouthpiece
	# A strap of hide from mouthpiece to bell, to carry it.
	l.prism(pts[0], pts[0] + Vector3(0, -0.2, -0.12), 0.012, 0.012, 3, HIDE)


## Bark-cloth wrapped round a shin (+Y runs down the leg), in turns, a thong tied over it.
static func _shin(l: LowPoly) -> void:
	for k in 4:
		var y := 0.02 + k * 0.05
		l.prism(Vector3(0, y, 0), Vector3(0, y + 0.055, 0), 0.105 - k * 0.006, 0.1 - k * 0.006, 8, BARK.darkened(0.05 * (k % 2)))
	l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.135, 0), 0.11, 0.11, 8, HIDE)


## A gourd rattle on a stick, built upright along +Y as the hand holds it: the dried gourd, lashed on,
## with seed-holes round it and a tassel of hide.
static func _rattle(l: LowPoly) -> void:
	l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.28, 0), 0.026, 0.022, 6, ASH)
	l.ovoid(Vector3(0, 0.4, 0), Vector3(0.11, 0.14, 0.11), GOURD, GOURD_DARK, 5, 10)
	for k in 6:
		var a := TAU * k / 6.0
		l.box(Vector3(sin(a) * 0.105, 0.42, cos(a) * 0.105), Vector3(0.025, 0.025, 0.025), GOURD_DARK.darkened(0.4))
	l.prism(Vector3(0, 0.25, 0), Vector3(0, 0.3, 0), 0.04, 0.04, 6, HIDE)
	for k in 3:
		var a := TAU * k / 3.0
		l.prism(Vector3(0, 0.27, 0), Vector3(sin(a) * 0.05, 0.12, cos(a) * 0.05), 0.01, 0.006, 3, HIDE)


static func thrall() -> Dictionary:
	return {
		"head": _mesh("thrall_hood", func(l: LowPoly) -> void:
			# A hood of moss over the whole head, ragged strands hanging from it; its face a dark hollow.
			l.ovoid(Vector3(0, 0.46, -0.04), Vector3(0.56, 0.6, 0.56), MOSS, MOSS_DARK, 6, 14)
			l.ovoid(Vector3(0, 0.4, 0.3), Vector3(0.4, 0.42, 0.26), Color(0.03, 0.03, 0.025), Color(0.02, 0.02, 0.02), 4, 12)
			for k in 11:
				var a := PI * 0.35 + k * (PI * 1.3 / 10.0)
				var top := Vector3(sin(a) * 0.5, 0.0 + (k % 3) * 0.05, cos(a) * 0.5)
				l.prism(top, top + Vector3(sin(a) * 0.08, -0.28 - (k % 4) * 0.07, cos(a) * 0.08), 0.06, 0.012, 4, MOSS.darkened(0.08 * (k % 3)))),
		"head:skull": _mesh("thrall_trophy", func(l: LowPoly) -> void:
			# The trophy board: a shield of dark wood with a bevelled rim, nailed over the face.
			l.ovoid(Vector3(0, 0.5, 0.5), Vector3(0.33, 0.4, 0.045), BOARD, BOARD_DARK, 3, 14)
			l.ovoid(Vector3(0, 0.5, 0.47), Vector3(0.37, 0.44, 0.035), BOARD_DARK, BOARD_DARK, 3, 14)
			for spot: Vector3 in [Vector3(-0.24, 0.74, 0.54), Vector3(0.24, 0.74, 0.54), Vector3(-0.24, 0.27, 0.54), Vector3(0.24, 0.27, 0.54)]:
				l.ovoid(spot, Vector3(0.03, 0.03, 0.02), IRON, IRON.darkened(0.4), 2, 5)
			l.ovoid(Vector3(-0.25, 0.16, 0.5), Vector3(0.1, 0.07, 0.06), MOSS, MOSS_DARK, 2, 6) # moss on the rim
			# The deer's skull mounted on it, its long face pointing down and out.
			l.ovoid(Vector3(0, 0.64, 0.64), Vector3(0.21, 0.17, 0.17), SKULL, SKULL_DARK, 4, 10)
			l.prism(Vector3(0, 0.58, 0.72), Vector3(0, 0.22, 0.96), 0.14, 0.06, 7, SKULL)
			l.ovoid(Vector3(0, 0.2, 0.97), Vector3(0.065, 0.06, 0.05), SKULL, SKULL_DARK, 2, 6)
			l.ovoid(Vector3(0, 0.2, 1.01), Vector3(0.04, 0.025, 0.02), Color(0.06, 0.05, 0.04), Color(0.04, 0.03, 0.02), 2, 5) # nostrils
			l.turned_box(Vector3(0, 0.66, 0.79), Vector3(0.18, 0.05, 0.03), OCHRE_RED, Basis(Vector3.RIGHT, -0.5)) # the hunt's mark
			for sx: float in [-1.0, 1.0]:
				# Dark sockets, set to the sides as a deer's are; the cheekbones under them.
				l.ovoid(Vector3(sx * 0.15, 0.56, 0.74), Vector3(0.06, 0.055, 0.04), Color(0.04, 0.035, 0.03), Color(0.03, 0.03, 0.02), 2, 6)
				l.prism(Vector3(sx * 0.15, 0.48, 0.72), Vector3(sx * 0.07, 0.3, 0.9), 0.035, 0.02, 4, SKULL_DARK)
				# The antlers: a beam from each burr, back and out and up, with tines forward off it.
				var burr := Vector3(sx * 0.12, 0.76, 0.62)
				var bend := Vector3(sx * 0.5, 1.18, 0.54)
				var tip := Vector3(sx * 0.74, 1.66, 0.3)
				l.ovoid(burr, Vector3(0.07, 0.05, 0.07), SKULL_DARK, SKULL_DARK.darkened(0.3), 2, 6)
				l.prism(burr, bend, 0.07, 0.055, 6, SKULL)
				l.prism(bend, tip, 0.055, 0.025, 6, SKULL)
				l.prism(burr.lerp(bend, 0.3), burr.lerp(bend, 0.3) + Vector3(sx * 0.02, 0.16, 0.36), 0.045, 0.014, 5, SKULL)
				l.prism(bend, bend + Vector3(sx * -0.05, 0.38, 0.24), 0.042, 0.014, 5, SKULL)
				l.prism(bend.lerp(tip, 0.55), bend.lerp(tip, 0.55) + Vector3(sx * 0.15, 0.32, 0.08), 0.036, 0.012, 5, SKULL)
				l.prism(tip, tip + Vector3(sx * 0.12, 0.1, -0.2), 0.025, 0.008, 4, SKULL)),
		"head:glow": _mesh("thrall_eyes", func(l: LowPoly) -> void:
			for sx: float in [-1.0, 1.0]:
				l.ovoid(Vector3(sx * 0.155, 0.56, 0.77), Vector3(0.03, 0.025, 0.015), GLOW_EYE, GLOW_EYE, 2, 6)),
		"chest": _mesh("thrall_chest", func(l: LowPoly) -> void:
			# Hunting leathers gone green, a baldric across them, moss on the shoulders.
			CultGear._band(l, 0.27, -0.52, Vector2(0.37, 0.32), Vector2(0.43, 0.37), LEATHER, LEATHER_DARK)
			l.turned_box(Vector3(0, -0.12, 0.0), Vector3(0.1, 1.0, 0.78), LEATHER_DARK, Basis(Vector3.FORWARD, 0.65))
			for sx: float in [-1.0, 1.0]:
				l.ovoid(Vector3(sx * 0.3, 0.2, 0.0), Vector3(0.18, 0.1, 0.24), MOSS, MOSS_DARK, 3, 8)
			l.ovoid(Vector3(0.1, -0.3, 0.34), Vector3(0.16, 0.12, 0.06), MOSS, MOSS_DARK, 2, 7)
			# Three broken arrows still in its back, from the hunt that took it.
			for spot: Array in [[Vector3(-0.14, 0.02, -0.34), Vector3(-0.1, 0.3, -0.42)], [Vector3(0.16, -0.18, -0.35), Vector3(0.14, 0.16, -0.46)], [Vector3(0.0, -0.34, -0.36), Vector3(-0.2, -0.04, -0.4)]]:
				var at: Vector3 = spot[0]
				var tip: Vector3 = at + spot[1]
				l.prism(at, tip, 0.014, 0.012, 4, ASH)
				for k in 3:
					var a := TAU * k / 3.0
					var off := Vector3(cos(a), 0, sin(a)) * 0.03
					l.prism(tip - (tip - at).normalized() * 0.12 + off, tip + off * 1.4, 0.006, 0.02, 3, PELT_PALE)),
		"upperarm.l": _mesh("thrall_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, LEATHER, MOSS_DARK)),
		"upperarm.r": _mesh("thrall_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.12, 0.125, LEATHER, MOSS_DARK)),
		"lowerarm.l": _mesh("thrall_wrap_arm", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.115, MOSS, MOSS_DARK)),
		"lowerarm.r": _mesh("thrall_wrap_arm", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.11, 0.115, MOSS, MOSS_DARK)),
		"hips": _mesh("thrall_hips", func(l: LowPoly) -> void:
			# A belt with an empty sheath, and leather strips hanging under it.
			CultGear._band(l, 0.08, -0.16, Vector2(0.45, 0.39), Vector2(0.5, 0.43), LEATHER, LEATHER_DARK)
			CultGear._band(l, 0.08, 0.02, Vector2(0.465, 0.405), Vector2(0.465, 0.405), HIDE, HIDE.darkened(0.2))
			l.turned_box(Vector3(0.4, -0.12, 0.2), Vector3(0.06, 0.32, 0.1), LEATHER_DARK, Basis(Vector3.FORWARD, 0.25))
			for k in 7:
				var a := -1.4 + k * 0.47
				var at := Vector3(sin(a) * 0.48, -0.12, cos(a) * 0.42)
				l.turned_box(at + Vector3(0, -0.14, 0), Vector3(0.1, 0.3, 0.02), LEATHER.darkened(0.05 * (k % 3)), Basis(Vector3.UP, a))),
		"upperleg.l": _mesh("thrall_leg_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, LEATHER, LEATHER_DARK, 0.24, 0.27)),
		"upperleg.r": _mesh("thrall_leg_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, LEATHER, LEATHER_DARK, 0.24, 0.27)),
		"lowerleg.l": _mesh("thrall_shin", func(l: LowPoly) -> void: _shin(l)),
		"lowerleg.r": _mesh("thrall_shin", func(l: LowPoly) -> void: _shin(l)),
		"handslot.r": _mesh("thrall_knife", func(l: LowPoly) -> void:
			# A skinning knife, upright along +Y as the hand holds it: a curved antler grip, a brass collar,
			# a broad blade sweeping up to a point.
			l.prism(Vector3(0, -0.08, 0), Vector3(0.01, 0.1, 0.0), 0.028, 0.024, 6, SKULL_DARK)
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.13, 0), 0.034, 0.034, 6, BRONZE)
			l.turned_box(Vector3(0, 0.24, 0.015), Vector3(0.012, 0.22, 0.075), IRON.lightened(0.2), Basis.IDENTITY)
			l.turned_box(Vector3(0, 0.38, 0.03), Vector3(0.012, 0.1, 0.05), IRON.lightened(0.2), Basis(Vector3.RIGHT, 0.35))),
	}


## Leaves laid like shingles over a round of the body: rows of small flat leaves, each tipped down and out,
## from `y0` to `y1`, `r` wide and deep, on the arc of angles `a0` to `a1` (0 the front). Each is a little
## off its place, turned and sized, so they read as a cloak of leaves rather than a pattern of tiles.
static func _leaves(l: LowPoly, centre: Vector3, r: Vector2, y0: float, y1: float, a0: float, a1: float, rows: int, per_row: int, size := 0.13) -> void:
	for k in rows:
		var y := lerpf(y0, y1, float(k) / maxf(rows - 1, 1))
		for i in per_row:
			var h := float((i * 37 + k * 61) % 100) / 100.0 # a fixed scatter, the same each build
			var a := lerpf(a0, a1, (i + 0.5 * (k % 2) + (h - 0.5) * 0.5) / per_row)
			var at := centre + Vector3(sin(a) * r.x, y + (h - 0.5) * size * 0.4, cos(a) * r.y)
			var col := LEAF.lerp(LEAF_DARK, 0.15 + 0.5 * h)
			if (i * 7 + k * 3) % 9 == 0:
				col = LEAF_DRY.darkened(0.15) # here and there a leaf gone brown
			var lay := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.32 + 0.2 * h) * Basis(Vector3.BACK, (h - 0.5) * 0.9)
			l.ovoid(at, Vector3(size * (0.42 + 0.12 * h), size * (0.62 + 0.1 * h), 0.012), col, col.darkened(0.25), 2, 6, lay)


static func archer() -> Dictionary:
	return {
		"head": _mesh("archer_cowl", func(l: LowPoly) -> void:
			# A deep cowl, its peak drawn back, shingled with leaves; the face a dark hollow well inside it.
			l.ovoid(Vector3(0, 0.5, -0.06), Vector3(0.58, 0.68, 0.6), LEAF_DARK, LEAF_DARK.darkened(0.3), 6, 14)
			# Its peak, drooping back over the neck.
			l.prism(Vector3(0, 0.95, -0.18), Vector3(0, 1.2, -0.55), 0.3, 0.1, 7, LEAF_DARK)
			l.prism(Vector3(0, 1.2, -0.55), Vector3(0, 1.02, -0.88), 0.1, 0.015, 6, LEAF_DARK)
			l.ovoid(Vector3(0, 0.36, 0.3), Vector3(0.36, 0.38, 0.26), Color(0.025, 0.03, 0.02), Color(0.015, 0.02, 0.015), 4, 12)
			_leaves(l, Vector3(0, 0.12, -0.05), Vector2(0.6, 0.62), 0.0, 0.7, 0.9, TAU - 0.9, 4, 9, 0.2)
			# Its rim, a thick roll of leaves round the face.
			for k in 9:
				var a := -1.0 + k * 0.25
				l.ovoid(Vector3(sin(a) * 0.4, 0.38 + cos(a * 1.4) * 0.36, 0.38), Vector3(0.09, 0.09, 0.06), LEAF if k % 2 else LEAF_DRY, LEAF_DARK, 2, 6)),
		"head:glow": _mesh("archer_eyes", func(l: LowPoly) -> void:
			for sx: float in [-1.0, 1.0]:
				l.ovoid(Vector3(sx * 0.12, 0.38, 0.5), Vector3(0.035, 0.022, 0.015), GLOW_EYE, GLOW_EYE, 2, 6)),
		"chest": _mesh("archer_chest", func(l: LowPoly) -> void:
			# A jerkin of dark leather, a strap across it to the quiver, and a cloak of leaves from the
			# shoulders down the back.
			CultGear._band(l, 0.27, -0.52, Vector2(0.37, 0.32), Vector2(0.42, 0.36), LEATHER, LEATHER_DARK)
			l.turned_box(Vector3(0, -0.12, 0.02), Vector3(0.08, 1.0, 0.76), LEATHER_DARK, Basis(Vector3.FORWARD, -0.6))
			_leaves(l, Vector3(0, 0, 0), Vector2(0.44, 0.4), -0.55, 0.28, PI * 0.42, PI * 1.58, 6, 10, 0.16)
			for sx: float in [-1.0, 1.0]:
				_leaves(l, Vector3(sx * 0.3, 0.2, 0.0), Vector2(0.16, 0.22), -0.02, 0.06, 0.0, TAU, 2, 7, 0.12)
			# The quiver, slung across the back, and the arrows standing out of it over the right shoulder.
			var foot := Vector3(0.16, -0.5, -0.4)
			var mouth := Vector3(-0.2, 0.36, -0.46)
			l.prism(foot, mouth, 0.085, 0.1, 8, LEATHER)
			l.prism(mouth - (mouth - foot).normalized() * 0.04, mouth + (mouth - foot).normalized() * 0.02, 0.112, 0.112, 8, LEATHER_DARK)
			var up := (mouth - foot).normalized()
			for k in 5:
				var off := Vector3((k - 2) * 0.032, 0, (k % 2) * 0.03)
				var shaft := mouth + off
				var tip := shaft + up * (0.22 + (k % 3) * 0.03)
				l.prism(shaft, tip, 0.01, 0.01, 4, ASH)
				for f in 3:
					var a := TAU * f / 3.0 + k
					var fin := Vector3(cos(a), 0, sin(a)) * 0.028
					l.prism(tip - up * 0.12 + fin * 0.4, tip + fin, 0.004, 0.018, 3, FLETCH if k != 2 else OCHRE_RED)),
		"upperarm.l": _mesh("archer_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.115, 0.12, LEATHER_DARK, LEAF_DARK)),
		"upperarm.r": _mesh("archer_sleeve_up", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.25, 0.115, 0.12, LEATHER_DARK, LEAF_DARK)),
		"lowerarm.l": _mesh("archer_bracer", func(l: LowPoly) -> void:
			# The bow arm's bracer: stiff hide, laced.
			CultGear._sleeve(l, 0.2, 0.108, 0.112, LEATHER_DARK)
			l.prism(Vector3(0, 0.03, 0), Vector3(0, 0.19, 0), 0.125, 0.13, 8, HIDE)
			for k in 3:
				l.prism(Vector3(0, 0.06 + k * 0.05, 0), Vector3(0, 0.07 + k * 0.05, 0), 0.134, 0.134, 8, LEATHER_DARK)),
		"lowerarm.r": _mesh("archer_wrap", func(l: LowPoly) -> void: CultGear._sleeve(l, 0.2, 0.105, 0.11, LEATHER, LEATHER_DARK)),
		"hips": _mesh("archer_hips", func(l: LowPoly) -> void:
			# A belt, and a skirt of leaves under it to the knee.
			CultGear._band(l, 0.08, -0.14, Vector2(0.45, 0.39), Vector2(0.49, 0.42), LEATHER, LEATHER_DARK)
			_leaves(l, Vector3(0, 0, 0), Vector2(0.5, 0.44), -0.36, -0.1, 0.0, TAU, 3, 12, 0.15)),
		"upperleg.l": _mesh("archer_leg_l", func(l: LowPoly) -> void: CultGear._leg_panels(l, 1.0, LEATHER_DARK, LEAF_DARK, 0.24, 0.26)),
		"upperleg.r": _mesh("archer_leg_r", func(l: LowPoly) -> void: CultGear._leg_panels(l, -1.0, LEATHER_DARK, LEAF_DARK, 0.24, 0.26)),
		"lowerleg.l": _mesh("thrall_shin", func(l: LowPoly) -> void: _shin(l)),
		"lowerleg.r": _mesh("thrall_shin", func(l: LowPoly) -> void: _shin(l)),
		"handslot.l": _mesh("archer_bow", func(l: LowPoly) -> void: longbow(l)),
	}


## A yew longbow, upright along +Y as the hand holds it, its back (pale sapwood) away from the archer
## (+Z) and the string on the near side: a leather grip, limbs tapering and curving back to horn nocks.
static func longbow(l: LowPoly) -> void:
	l.prism(Vector3(0, -0.09, 0), Vector3(0, 0.09, 0), 0.03, 0.03, 6, LEATHER_DARK)
	var tips: Array[Vector3] = []
	for sy: float in [-1.0, 1.0]:
		var last := Vector3(0, sy * 0.09, 0)
		for k in 5:
			var f := (k + 1) / 5.0
			var at := Vector3(0, sy * (0.09 + f * 0.72), 0.02 + f * f * 0.11)
			l.prism(last, at, 0.026 - k * 0.0035, 0.024 - (k + 1) * 0.0035, 5, YEW if k % 2 else YEW.darkened(0.08))
			l.prism(last + Vector3(0, 0, 0.012), at + Vector3(0, 0, 0.012), 0.012, 0.01, 4, YEW_PALE)
			last = at
		l.ovoid(last, Vector3(0.016, 0.03, 0.016), HORN, HORN_DARK, 2, 5)
		tips.append(last)
	# The string, from nock to nock, on the near side.
	l.prism(tips[0] + Vector3(0, 0, -0.012), tips[1] + Vector3(0, 0, -0.012), 0.004, 0.004, 3, Color(0.82, 0.78, 0.66))


## A Thrall's trophy falls from its head: it tumbles off forward and comes to rest on the ground on its
## back, the board flat, the skull looking up, the antlers spread over the leaves; it lies there a while.
static func _drop_trophy(z: Zombie, loose: MeshInstance3D, from: Transform3D) -> void:
	var w := z.world
	var size := from.basis.get_scale()
	var ahead := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	var spot := from.origin + ahead * 0.9 * size.y
	spot.y = w.ground_at(spot)
	var lie := (Basis(Vector3.UP, z.rotation.y + randf_range(-0.6, 0.6)) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.12)).scaled(size)
	# Its board's middle (TROPHY_MIDDLE in the trophy's own measure) comes to rest on the ground there.
	var rest := Transform3D(lie, spot + Vector3.UP * 0.06 - lie * TROPHY_MIDDLE)
	var high := from.interpolate_with(rest, 0.45)
	high.origin.y = maxf(from.origin.y, rest.origin.y) + 0.35
	var t := loose.create_tween()
	t.tween_property(loose, "global_transform", high, 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(loose, "global_transform", rest, 0.28).set_ease(Tween.EASE_IN)
	t.tween_property(loose, "global_transform", rest.translated(Vector3.UP * 0.1), 0.1).set_ease(Tween.EASE_OUT)
	t.tween_property(loose, "global_transform", rest, 0.12).set_ease(Tween.EASE_IN)
	var wanted := w.selva_hall != null and not w.selva_hall.open
	t.tween_interval(TROPHY_STAYS if wanted else TROPHY_LIES)
	t.tween_property(loose, "scale", Vector3.ONE * 0.01, 0.6).set_ease(Tween.EASE_IN)
	t.tween_callback(loose.queue_free)


## A Thrall's trophy, alone: a pickup's (Pickup.Kind.TROPHY) and the Trophy Hall's pegs' (SelvaHall).
static func trophy_mesh() -> Mesh:
	return thrall()["head:skull"]


static func eyes(_model: String) -> Mesh:
	return null


## When a Beater falls: the glints in its mask go out, and its rattle and clapper drop from its hands and
## bounce while the body plays its fall. They go after a while; nothing is left lying for good.
static func drop_on_death(z: Zombie, pieces: Array) -> void:
	var w := z.world
	var away := -z.global_basis.z
	for piece: MeshInstance3D in pieces:
		var kind: String = piece.get_meta("selva_drop", "")
		if kind == "" or not piece.visible:
			continue
		if kind == "hide":
			piece.visible = false
			continue
		var from := piece.global_transform
		piece.visible = false
		var loose := MeshInstance3D.new()
		loose.mesh = piece.mesh
		loose.material_override = (piece.get_meta("own_material") if piece.has_meta("own_material") else null) # not a hit's flash it was wearing
		loose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(loose)
		loose.global_transform = from
		if kind == "skull":
			_drop_trophy(z, loose, from)
			continue
		var ground := w.ground_at(from.origin)
		var side := Vector3(-away.z, 0, away.x) * (0.5 if kind == "rattle" else -0.5)
		var land := from.origin + away * (0.8 if kind == "rattle" else 0.5) + side
		land.y = w.ground_at(land) + 0.08
		var t := loose.create_tween()
		var up := from.origin + (land - from.origin) * 0.4 + Vector3.UP * 0.5
		up.y = maxf(up.y, ground + 0.6)
		t.tween_property(loose, "global_position", up, 0.22).set_ease(Tween.EASE_OUT)
		t.tween_property(loose, "global_position", land, 0.3).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(loose, "rotation", loose.rotation + Vector3(PI * 0.5, 0.4, PI * 0.5), 0.52)
		# It bounces once, lower, and lies still.
		var bounce := land + away * 0.25 + Vector3.UP * 0.18
		t.tween_property(loose, "global_position", bounce, 0.12).set_ease(Tween.EASE_OUT)
		t.tween_property(loose, "global_position", land + away * 0.4, 0.14).set_ease(Tween.EASE_IN)
		t.tween_interval(6.0)
		t.tween_callback(loose.queue_free)
