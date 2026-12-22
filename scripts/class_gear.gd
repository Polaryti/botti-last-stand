class_name ClassGear
## What each class wears over its body, so that it can be told from the others at a glance and from
## any side. Each piece is low-poly and hangs from a bone, so it moves with the character.
## Coordinates are the bone's: +Y up, +Z the way the character faces, +X its left.

const STEEL := Color(0.72, 0.75, 0.8)
const DARK_STEEL := Color(0.3, 0.32, 0.38)
const GOLD := Color(0.95, 0.72, 0.22)
const BRASS := Color(0.8, 0.58, 0.24)
const COPPER := Color(0.72, 0.4, 0.22)
const BRASS_DARK := Color(0.5, 0.36, 0.15)
const ARMADA_BRONZE := Color(0.55, 0.38, 0.2)
const LEATHER := Color(0.42, 0.26, 0.15)
const DARK_LEATHER := Color(0.2, 0.13, 0.09)
const WOOD := Color(0.5, 0.31, 0.15)
const WHITE := Color(0.95, 0.94, 0.9)
const BONE := Color(0.88, 0.82, 0.66)
const BLACK := Color(0.06, 0.06, 0.08)
const RED := Color(0.75, 0.13, 0.12)

## Robe colours for the bodies that can be recoloured: how green cloth turns to theirs.
const ROBES := {"commander": Vector3(0.52, 0.22, 0.72), "infantry": Vector3(1.05, 0.2, 0.16), "monk": Vector3(1.2, 0.62, 0.2), "adept": Vector3(0.3, 0.38, 0.95), "artificer": Vector3(0.68, 0.42, 0.22),
	"bandit": Vector3(0.36, 0.16, 0.28), "cartographer": Vector3(0.26, 0.56, 1.0), "harpooner": Vector3(0.2, 0.36, 0.64), "tidecaller": Vector3(0.24, 0.8, 0.74), "ferryman": Vector3(0.86, 0.84, 0.76), "ascendant": Vector3(0.7, 0.72, 0.3),
	"mist_infantry": Vector3(0.2, 0.74, 0.78), "mist_ranger": Vector3(0.16, 0.42, 0.6), "lodge_hunter": Vector3(0.36, 0.48, 0.22),
	"armada_musketeer": Vector3(0.24, 0.32, 0.74), "armada_halberdier": Vector3(0.26, 0.34, 0.7), "armada_bellringer": Vector3(0.58, 0.4, 0.24)}
## How the bare steel of an armoured body is tinted.
const PLATES := {"heavy": Vector3(0.62, 0.68, 0.82), "chivalry": Vector3(1.25, 0.98, 0.5), "mist_heavy": Vector3(0.66, 0.92, 0.98), "steam_grenadier": Vector3(1.15, 0.88, 0.5)}
## Mist-glass on the Mist Soldiers, which glows in the dark. Pieces named "bone:glow" are made of it.
const MIST_GLASS := Color(0.45, 0.95, 0.92)
const MIST_STEEL := Color(0.5, 0.6, 0.66)

static var _made := {}


## Dresses a body: new colours first, then what goes on top.
static func wear(body: Node3D, id: String) -> void:
	_tint(body, id)
	var skeleton: Skeleton3D = null
	var found := body.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		skeleton = found[0]
	if skeleton == null:
		return
	var pieces := _pieces(id)
	var worn: Array[MeshInstance3D] = []
	for key: String in pieces:
		var bone := key.get_slice(":", 0)
		if skeleton.find_bone(bone) < 0:
			continue
		var at := BoneAttachment3D.new()
		at.bone_name = bone
		skeleton.add_child(at)
		var part := MeshInstance3D.new()
		part.mesh = pieces[key]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 1.0
		if key.ends_with(":glow"):
			part.material_override = MesenllaBuilder.glow_material()
		elif key.ends_with(":crystal"):
			part.material_override = MagitechLook.crystal_material()
		at.add_child(part)
		worn.append(part)
	if id == "revenant":
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = Ally._ghost()
	RigFuse.wear(skeleton, worn, "class_" + id)
	if id == Magitech.ID:
		MagitechLook.wear(skeleton, [])


static func _tint(body: Node3D, id: String) -> void:
	if id == Magitech.ID:
		for mi in body.find_children("*", "MeshInstance3D", true, false):
			if (mi as MeshInstance3D).mesh and (mi as MeshInstance3D).mesh.get_surface_count() > 0:
				MagitechLook.colour_body(mi)
		return
	var robe: Variant = ROBES.get(id)
	var plate: Variant = PLATES.get(id)
	if robe == null and plate == null and id != "plague_doctor":
		return
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var part := mi as MeshInstance3D
		if part.mesh == null or part.mesh.get_surface_count() == 0:
			continue
		var look: Material = part.mesh.surface_get_material(0)
		if not look is BaseMaterial3D:
			continue
		if id == "plague_doctor":
			var worn: BaseMaterial3D = look.duplicate()
			worn.albedo_color = Color(0.32, 0.32, 0.36)
			part.material_override = worn
			continue
		var cloth := ShaderMaterial.new()
		cloth.shader = load("res://assets/shaders/recolour.gdshader")
		cloth.set_shader_parameter("tex", (look as BaseMaterial3D).albedo_texture)
		if robe != null:
			cloth.set_shader_parameter("robe", robe)
		else:
			cloth.set_shader_parameter("robe", Vector3(0.0, 1.0, 0.0))
			cloth.set_shader_parameter("plate", plate)
		part.material_override = cloth


static func _pieces(id: String) -> Dictionary:
	if not _made.has(id):
		var built := {}
		match id:
			"commander": built = _commander()
			"infantry": built = _infantry()
			"ranger": built = _ranger()
			"heavy": built = _heavy()
			"chivalry": built = _chivalry()
			"magician": built = _magician()
			"revenant": built = _revenant()
			"monk": built = _monk()
			"adept": built = _adept()
			"plague_doctor": built = _plague_doctor()
			"artificer": built = _artificer()
			"bandit": built = _bandit()
			"cartographer": built = _cartographer()
			"harpooner": built = _harpooner()
			"tidecaller": built = _tidecaller()
			"ferryman": built = _ferryman()
			"ascendant": built = _ascendant()
			"magitechian": built = MagitechLook.clothes()
			"mist_infantry": built = _mist_infantry()
			"mist_ranger": built = _mist_ranger()
			"mist_heavy": built = _mist_heavy()
			"lodge_hunter": built = _lodge_hunter()
			"armada_musketeer": built = _armada_musketeer()
			"armada_halberdier": built = _armada_halberdier()
			"steam_grenadier": built = _steam_grenadier()
			"armada_bellringer": built = _armada_bellringer()
		_made[id] = built
	return _made[id]


## A short, flat cylinder facing along the line from a to b.
static func _disc(l: LowPoly, centre: Vector3, normal: Vector3, r: float, thick: float, col: Color, sides := 10) -> void:
	var half := normal.normalized() * thick * 0.5
	l.prism(centre - half, centre + half, r, r, sides, col)


## Infantry: an iron kettle hat with a wide brim, and a round shield on the back.
static func _infantry() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.74, 0), Vector3(0, 1.1, 0), 0.68, 0.34, 8, Color(0.40, 0.47, 0.55))
	head.prism(Vector3(0, 1.1, 0), Vector3(0, 1.22, 0), 0.34, 0.0, 8, DARK_STEEL)
	head.prism(Vector3(0, 0.7, 0), Vector3(0, 0.8, 0), 0.9, 0.72, 10, DARK_STEEL)
	var chest := LowPoly.new()
	_disc(chest, Vector3(0, 0.0, -0.46), Vector3.BACK, 0.6, 0.06, DARK_STEEL, 12)
	_disc(chest, Vector3(0, 0.0, -0.5), Vector3.BACK, 0.54, 0.06, WOOD, 12)
	_disc(chest, Vector3(0, 0.0, -0.56), Vector3.BACK, 0.17, 0.1, STEEL, 8)
	chest.box(Vector3(0, -0.02, 0.34), Vector3(0.14, 0.82, 0.04), LEATHER, Vector3(0, 0, 32))
	return {"head": head.commit(), "chest": chest.commit()}


## Ranger: a quiver standing over the shoulder and a long feather in the hood.
static func _ranger() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0.34, 0.74, -0.38), Vector3(0.82, 1.5, -0.72), 0.09, 0.0, 4, RED)
	head.prism(Vector3(0.42, 0.72, -0.4), Vector3(0.98, 1.3, -0.66), 0.07, 0.0, 4, WHITE)
	var chest := LowPoly.new()
	chest.prism(Vector3(-0.26, -0.36, -0.38), Vector3(0.24, 0.52, -0.46), 0.15, 0.18, 8, LEATHER)
	for i in 4:
		var off := Vector3(0.06 * i, 0.0, 0.03 * (i % 2))
		var top := Vector3(0.28, 1.06, -0.46) + off
		chest.prism(Vector3(0.2, 0.5, -0.46) + off, top, 0.018, 0.018, 4, Color(0.8, 0.68, 0.45))
		chest.box(top + Vector3(0.015, 0.04, 0), Vector3(0.11, 0.2, 0.02), WHITE)
	# A leaf-green mantle across the shoulders.
	chest.prism(Vector3(0, 0.34, -0.02), Vector3(0, -0.02, -0.12), 0.34, 0.6, 8, Color(0.08, 0.3, 0.17))
	return {"head": head.commit(), "chest": chest.commit()}


## Heavy Infantry: a closed great helm with a red plume, and huge shoulder plates.
static func _heavy() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.02, 0), Vector3(0, 0.98, 0), 0.68, 0.7, 8, DARK_STEEL)
	head.prism(Vector3(0, 0.98, 0), Vector3(0, 1.14, 0), 0.7, 0.42, 8, Color(0.40, 0.47, 0.55))
	head.box(Vector3(0, 0.56, 0.66), Vector3(0.88, 0.1, 0.08), BLACK)
	head.box(Vector3(0, 0.42, 0.67), Vector3(0.14, 0.74, 0.07), GOLD)
	head.box(Vector3(0, 0.58, 0.68), Vector3(0.92, 0.04, 0.05), STEEL)
	head.prism(Vector3(0, 1.14, 0.06), Vector3(0, 1.72, -0.26), 0.2, 0.08, 6, RED)
	head.prism(Vector3(0, 1.72, -0.26), Vector3(0, 1.72, -0.86), 0.09, 0.0, 6, RED)
	var chest := LowPoly.new()
	for side: float in [-1.0, 1.0]:
		chest.prism(Vector3(side * 0.34, 0.14, 0), Vector3(side * 0.8, 0.14, 0), 0.24, 0.34, 8, Color(0.40, 0.47, 0.55))
		chest.prism(Vector3(side * 0.8, 0.14, 0), Vector3(side * 0.9, 0.14, 0), 0.34, 0.16, 8, DARK_STEEL)
		chest.prism(Vector3(side * 0.58, 0.44, 0), Vector3(side * 0.58, 0.76, 0), 0.08, 0.0, 5, DARK_STEEL)
	chest.box(Vector3(0, -0.26, 0.36), Vector3(0.6, 0.8, 0.04), Color(0.14, 0.17, 0.3))
	chest.box(Vector3(0, -0.2, 0.39), Vector3(0.12, 0.62, 0.03), WHITE)
	chest.box(Vector3(0, -0.04, 0.39), Vector3(0.42, 0.12, 0.03), WHITE)
	return {"head": head.commit(), "chest": chest.commit()}


## Chivalry: gilded, a horsehair crest over the helmet, and a long blue cape.
static func _chivalry() -> Dictionary:
	const BLUE := Color(0.1, 0.2, 0.62)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.69, 0), Vector3(0, 1.22, 0), 0.82, 0.45, 8, GOLD)
	head.prism(Vector3(0, 0.56, 0), Vector3(0, 0.68, 0), 0.9, 0.86, 8, BRASS)
	head.box(Vector3(0, 0.46, 0.74), Vector3(0.1, 0.42, 0.05), BRASS)
	for i in 9:
		var a := lerpf(-0.45, 2.2, float(i) / 8.0)
		var at := Vector3(0, 0.62 + sin(a + 0.55) * 0.68, cos(a + 0.55) * 0.82)
		head.box(at, Vector3(0.1, 0.28, 0.14), Color(0.85, 0.12, 0.1) if i % 2 == 0 else WHITE, Vector3(rad_to_deg(0.55 + a) - 90.0, 0, 0))
	var chest := LowPoly.new()
	# The cape falls from the shoulders and widens down to the heels.
	chest.prism(Vector3(0, 0.34, -0.04), Vector3(0, 0.1, -0.1), 0.44, 0.66, 8, BLUE)
	chest.box(Vector3(0, -0.28, -0.42), Vector3(1.0, 0.9, 0.05), BLUE, Vector3(-8, 0, 0))
	chest.box(Vector3(0, -0.68, -0.5), Vector3(1.16, 0.36, 0.05), BLUE, Vector3(-14, 0, 0))
	chest.box(Vector3(0, -0.86, -0.55), Vector3(1.2, 0.06, 0.07), GOLD, Vector3(-14, 0, 0))
	# And a tabard in the same colours.
	chest.box(Vector3(0, -0.3, 0.36), Vector3(0.56, 0.86, 0.04), BLUE)
	chest.box(Vector3(0, -0.2, 0.39), Vector3(0.24, 0.34, 0.03), GOLD)
	return {"head": head.commit(), "chest": chest.commit()}


## Magician: a long white beard, stars on the hat, and a book on the belt.
static func _magician() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.26, 0.42), Vector3(0, -0.62, 0.6), 0.36, 0.02, 7, WHITE)
	head.box(Vector3(-0.2, 0.3, 0.6), Vector3(0.34, 0.08, 0.12), WHITE, Vector3(0, 0, 18))
	head.box(Vector3(0.2, 0.3, 0.6), Vector3(0.34, 0.08, 0.12), WHITE, Vector3(0, 0, -18))
	for s: Array in [[Vector3(0.0, 1.32, 0.36), 0.14], [Vector3(0.3, 1.1, 0.42), 0.09], [Vector3(-0.28, 1.56, 0.1), 0.09]]:
		head.box(s[0], Vector3.ONE * float(s[1]) * Vector3(1.0, 1.0, 0.4), GOLD, Vector3(0, 0, 45))
		head.box(s[0], Vector3.ONE * float(s[1]) * Vector3(1.0, 1.0, 0.4), GOLD)
	var hips := LowPoly.new()
	hips.box(Vector3(0.42, 0.12, 0.2), Vector3(0.1, 0.44, 0.34), Color(0.6, 0.12, 0.14), Vector3(0, 0, -6))
	hips.box(Vector3(0.43, 0.12, 0.2), Vector3(0.12, 0.38, 0.28), WHITE, Vector3(0, 0, -6))
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.32, 0), Vector3(0, 0.06, 0), 0.34, 0.6, 8, Color(0.2, 0.14, 0.42))
	_disc(chest, Vector3(0, -0.02, 0.44), Vector3.BACK, 0.13, 0.06, GOLD, 8)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Revenant: no legs, only a torn shroud, and a crown of spikes of mist. All of it is pale and half there.
static func _revenant() -> Dictionary:
	var head := LowPoly.new()
	for i in 7:
		var a := TAU * i / 7.0
		var out := Vector3(sin(a), 0, cos(a))
		head.prism(out * 0.52 + Vector3.UP * 0.92, out * 0.82 + Vector3.UP * (1.44 + (0.26 if i % 2 == 0 else 0.0)), 0.1, 0.0, 4, WHITE)
	var hips := LowPoly.new()
	hips.prism(Vector3(0, 0.26, 0), Vector3(0, -0.2, 0), 0.5, 0.72, 8, WHITE)
	for i in 8:
		var a := TAU * i / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		hips.prism(out * 0.56 + Vector3.UP * -0.14, out * 0.86 + Vector3.UP * (-0.42 if i % 2 == 0 else -0.3), 0.2, 0.0, 4, WHITE)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.34, -0.02), Vector3(0, -0.5, -0.16), 0.46, 0.68, 8, WHITE)
	return {"head": head.commit(), "hips": hips.commit(), "chest": chest.commit()}


## Monk: a wide straw hat, large prayer beads, and a sash across the robe.
static func _monk() -> Dictionary:
	const STRAW := Color(0.86, 0.71, 0.38)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.72, 0), Vector3(0, 1.36, 0), 1.2, 0.04, 14, STRAW)
	head.prism(Vector3(0, 0.66, 0), Vector3(0, 0.72, 0), 1.16, 1.2, 14, Color(0.6, 0.46, 0.2))
	head.prism(Vector3(0, 1.0, 0), Vector3(0, 1.06, 0), 0.72, 0.62, 14, RED)
	var chest := LowPoly.new()
	const BEADS := 15
	for i in BEADS:
		var a := lerpf(-1.75, 1.75, float(i) / (BEADS - 1))
		var at := Vector3(sin(a) * 0.42, 0.3 - cos(a * 0.5) * 0.46, cos(a) * 0.38 + 0.02)
		var big := i == BEADS / 2
		chest.prism(at + Vector3.BACK * -0.06, at + Vector3.BACK * 0.06, 0.1 if big else 0.065, 0.1 if big else 0.065, 6, GOLD if big else Color(0.3, 0.14, 0.07))
	chest.box(Vector3(0, -0.04, 0.33), Vector3(0.2, 0.92, 0.04), Color(0.55, 0.1, 0.1), Vector3(0, 0, -38))
	return {"head": head.commit(), "chest": chest.commit()}


## Adept: a dark helmet with a golden crescent, wide shoulder plates, and a sword sheathed across the back.
static func _adept() -> Dictionary:
	const NAVY := Color(0.09, 0.11, 0.26)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.66, 0), Vector3(0, 1.14, 0), 0.74, 0.34, 8, NAVY)
	head.prism(Vector3(0, 1.14, 0), Vector3(0, 1.24, 0), 0.2, 0.08, 6, GOLD)
	head.box(Vector3(0, 0.46, -0.66), Vector3(1.3, 0.42, 0.12), NAVY, Vector3(-28, 0, 0))
	for side: float in [-1.0, 1.0]:
		head.box(Vector3(side * 0.82, 0.62, 0.18), Vector3(0.1, 0.34, 0.5), GOLD, Vector3(0, side * 20.0, 0))
		# The crescent: three pieces rising from the brow, each further out.
		head.prism(Vector3(side * 0.05, 0.88, 0.72), Vector3(side * 0.42, 1.14, 0.74), 0.09, 0.07, 5, GOLD)
		head.prism(Vector3(side * 0.42, 1.14, 0.74), Vector3(side * 0.64, 1.56, 0.74), 0.07, 0.04, 5, GOLD)
		head.prism(Vector3(side * 0.64, 1.56, 0.74), Vector3(side * 0.56, 1.92, 0.74), 0.04, 0.0, 5, GOLD)
	var chest := LowPoly.new()
	for side: float in [-1.0, 1.0]:
		chest.box(Vector3(side * 0.74, 0.0, 0), Vector3(0.12, 0.66, 0.54), NAVY, Vector3(0, 0, side * 22.0))
		chest.box(Vector3(side * 0.62, 0.3, 0), Vector3(0.14, 0.05, 0.56), GOLD, Vector3(0, 0, side * 22.0))
	chest.prism(Vector3(-0.72, -0.44, -0.4), Vector3(0.72, 0.5, -0.44), 0.05, 0.05, 6, BLACK)
	chest.prism(Vector3(0.72, 0.5, -0.44), Vector3(0.98, 0.67, -0.45), 0.035, 0.035, 6, GOLD)
	var hips := LowPoly.new()
	for x: float in [-0.3, 0.0, 0.3]:
		hips.box(Vector3(x, -0.08, 0.38), Vector3(0.28, 0.42, 0.04), NAVY)
		hips.box(Vector3(x, -0.26, 0.4), Vector3(0.28, 0.05, 0.04), GOLD)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Plague Doctor: a bone beak with red glass eyes, a black shoulder cape, a coat to the ground, and a smoking censer.
static func _plague_doctor() -> Dictionary:
	var head := LowPoly.new()
	head.box(Vector3(0, 0.26, 0.5), Vector3(0.88, 0.62, 0.34), BONE)
	head.prism(Vector3(0, 0.22, 0.62), Vector3(0, 0.02, 1.08), 0.3, 0.18, 6, BONE)
	head.prism(Vector3(0, 0.02, 1.08), Vector3(0, -0.24, 1.6), 0.18, 0.02, 6, BONE)
	for side: float in [-1.0, 1.0]:
		_disc(head, Vector3(side * 0.24, 0.38, 0.68), Vector3.BACK, 0.17, 0.05, BRASS, 8)
		_disc(head, Vector3(side * 0.24, 0.38, 0.71), Vector3.BACK, 0.12, 0.04, Color(0.9, 0.08, 0.06), 8)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.3, 0), Vector3(0, -0.28, -0.02), 0.32, 0.72, 8, BLACK)
	var hips := LowPoly.new()
	hips.prism(Vector3(0, 0.26, 0), Vector3(0, -0.36, -0.03), 0.5, 0.66, 8, Color(0.1, 0.1, 0.12))
	hips.prism(Vector3(0.46, 0.14, 0.2), Vector3(0.46, -0.18, 0.2), 0.04, 0.12, 6, BRASS)
	hips.prism(Vector3(0.46, -0.18, 0.2), Vector3(0.46, -0.28, 0.2), 0.12, 0.06, 6, Color(0.5, 0.95, 0.25))
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Bandit: a deep plum hood with a black cloth mask over the nose, a short ragged cape, a belt of
## knives across the chest and a coin purse at the hip.
static func _bandit() -> Dictionary:
	const PLUM := Color(0.3, 0.12, 0.22)
	const DEEP := Color(0.17, 0.07, 0.13)
	var head := LowPoly.new()
	# The hood: round over the crown and falling to a point behind; its front edge frames the face.
	head.prism(Vector3(0, 0.34, -0.08), Vector3(0, 1.02, -0.16), 0.7, 0.46, 8, PLUM)
	head.prism(Vector3(0, 1.02, -0.16), Vector3(0, 1.0, -0.62), 0.4, 0.04, 6, PLUM)
	head.box(Vector3(0, 0.86, 0.46), Vector3(0.86, 0.16, 0.12), DEEP, Vector3(12, 0, 0))
	# Black cloth over the nose and mouth, knotted behind; the eyes stay clear.
	head.box(Vector3(0, 0.1, 0.6), Vector3(0.9, 0.2, 0.12), BLACK)
	head.prism(Vector3(0, 0.02, 0.64), Vector3(0, -0.2, 0.7), 0.24, 0.04, 5, BLACK)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.36, -0.04), Vector3(0, -0.06, -0.12), 0.4, 0.62, 8, DEEP)
	# A short cape to the small of the back, torn into points at the hem.
	chest.box(Vector3(0, -0.2, -0.36), Vector3(0.92, 0.66, 0.05), PLUM, Vector3(-4, 0, 0))
	for i in 4:
		var x := -0.33 + i * 0.22
		chest.prism(Vector3(x, -0.5, -0.38), Vector3(x + 0.02, -0.72, -0.4), 0.1, 0.0, 4, PLUM)
	chest.box(Vector3(0, -0.02, 0.36), Vector3(0.14, 0.92, 0.04), DARK_LEATHER, Vector3(0, 0, -34))
	for i in 3:
		var along := Vector3(-0.15 + i * 0.15, 0.22 - i * 0.22, 0.4)
		chest.prism(along, along + Vector3(0.04, 0.2, 0.0), 0.025, 0.0, 4, STEEL)
		chest.box(along - Vector3(0.0, 0.05, 0.0), Vector3(0.05, 0.08, 0.04), BLACK)
	var hips := LowPoly.new()
	hips.prism(Vector3(-0.44, 0.16, 0.2), Vector3(-0.44, -0.16, 0.2), 0.08, 0.15, 7, LEATHER)
	hips.prism(Vector3(-0.44, 0.16, 0.2), Vector3(-0.44, 0.22, 0.2), 0.06, 0.03, 7, GOLD)
	hips.box(Vector3(0.46, 0.0, 0.14), Vector3(0.05, 0.36, 0.08), DARK_LEATHER)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Cartographer: a broad traveller's hat with an azure band and a brass compass at the front, a
## map case slung across the back, a compass on the chest strap, and a spyglass at the hip.
static func _cartographer() -> Dictionary:
	const AZURE := Color(0.2, 0.46, 0.78)
	const FELT := Color(0.33, 0.25, 0.18)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.7, 0.02), Vector3(0, 0.8, 0.02), 0.84, 0.8, 12, FELT)
	head.prism(Vector3(0, 0.8, 0.0), Vector3(0, 1.14, -0.02), 0.56, 0.48, 10, FELT.lightened(0.06))
	head.prism(Vector3(0, 0.8, 0.0), Vector3(0, 0.92, 0.0), 0.575, 0.565, 10, AZURE)
	_disc(head, Vector3(0, 0.88, 0.57), Vector3.BACK, 0.11, 0.05, BRASS, 8)
	head.box(Vector3(0, 0.88, 0.6), Vector3(0.025, 0.12, 0.02), RED)
	var chest := LowPoly.new()
	# The map case, corner to corner across the back, capped in leather.
	chest.prism(Vector3(-0.42, -0.42, -0.5), Vector3(0.38, 0.62, -0.52), 0.16, 0.16, 8, AZURE.darkened(0.2))
	chest.prism(Vector3(-0.48, -0.5, -0.5), Vector3(-0.42, -0.42, -0.5), 0.18, 0.18, 8, LEATHER)
	chest.prism(Vector3(0.38, 0.62, -0.52), Vector3(0.44, 0.7, -0.52), 0.18, 0.18, 8, LEATHER)
	chest.prism(Vector3(0.44, 0.7, -0.52), Vector3(0.5, 0.78, -0.52), 0.1, 0.1, 6, Color(0.92, 0.86, 0.68))
	# The strap that holds it, and a brass compass hung on it.
	chest.box(Vector3(0, -0.02, 0.36), Vector3(0.12, 0.94, 0.04), DARK_LEATHER, Vector3(0, 0, 32))
	_disc(chest, Vector3(-0.08, 0.1, 0.42), Vector3.BACK, 0.13, 0.05, BRASS, 10)
	_disc(chest, Vector3(-0.08, 0.1, 0.45), Vector3.BACK, 0.09, 0.02, WHITE, 10)
	chest.box(Vector3(-0.08, 0.13, 0.465), Vector3(0.02, 0.08, 0.01), RED)
	var hips := LowPoly.new()
	hips.prism(Vector3(0.46, 0.2, 0.1), Vector3(0.46, -0.3, 0.16), 0.06, 0.05, 8, BRASS)
	hips.prism(Vector3(0.46, -0.3, 0.16), Vector3(0.46, -0.36, 0.17), 0.065, 0.065, 8, DARK_STEEL)
	hips.box(Vector3(-0.44, 0.06, 0.12), Vector3(0.14, 0.3, 0.26), LEATHER)
	hips.box(Vector3(-0.44, 0.2, 0.12), Vector3(0.16, 0.06, 0.28), DARK_LEATHER)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## A loop of rope: `rings` turns of it round `centre`, across the plane of `u` and `v` (their lengths are
## the loop's two half-widths), each turn a little further along `step`.
static func _coil(l: LowPoly, centre: Vector3, u: Vector3, v: Vector3, rings: int, step: Vector3, thick: float, col: Color, sides := 14) -> void:
	for r in rings:
		var c := centre + step * r
		for i in sides:
			var a0 := TAU * i / sides
			var a1 := TAU * (i + 1) / sides
			l.prism(c + u * cos(a0) + v * sin(a0), c + u * cos(a1) + v * sin(a1), thick, thick, 5, col.darkened(0.06 * ((r + i) % 2)))


## Harpooner: a whaler's knitted watch cap with a turned-up brim and a gold ring in one ear, a coil of
## line worn across the chest like a bandolier, a bigger coil on the back, and at the hips a cork float
## and a flensing knife in its sheath.
static func _harpooner() -> Dictionary:
	const WOOL := Color(0.6, 0.2, 0.15)
	const LINE := Color(0.66, 0.54, 0.34)
	const CORK := Color(0.72, 0.56, 0.36)
	var head := LowPoly.new()
	# The crown of the cap, rounded over the head and a little slouched to the back.
	var rings := [[0.64, 0.64, 0.0], [0.86, 0.6, -0.02], [1.0, 0.54, -0.05], [1.08, 0.36, -0.08], [1.11, 0.0, -0.1]]
	for i in rings.size() - 1:
		head.prism(Vector3(0, rings[i][0], rings[i][2]), Vector3(0, rings[i + 1][0], rings[i + 1][2]), rings[i][1], rings[i + 1][1], 12, WOOL.darkened(0.04 * i))
	# The turned-up brim, and the ribs of the knit round it.
	head.prism(Vector3(0, 0.6, 0.0), Vector3(0, 0.75, 0.0), 0.67, 0.66, 12, WOOL.darkened(0.2))
	for i in 7:
		var a := -1.2 + i * 0.4
		head.box(Vector3(sin(a) * 0.67, 0.675, cos(a) * 0.67), Vector3(0.025, 0.14, 0.02), WOOL.darkened(0.32), Vector3(0, rad_to_deg(a), 0))
	_disc(head, Vector3(0.62, 0.36, 0.06), Vector3.RIGHT, 0.07, 0.025, GOLD, 8)
	var chest := LowPoly.new()
	# The bandolier coil: two turns of line from the right shoulder down across the chest to the left hip.
	var across := Vector3(0.56, 0.83, 0.0)
	_coil(chest, Vector3(0, 0.04, -0.02), across * 0.62, Vector3(0, 0, 0.44), 2, Vector3(0.03, -0.02, 0), 0.045, LINE)
	# The big coil on the back, flat against it, and a lashing round it.
	_coil(chest, Vector3(0.06, -0.08, -0.5), Vector3(0.22, 0, 0), Vector3(0, 0.22, 0), 3, Vector3(0, 0, -0.035), 0.04, LINE.darkened(0.06))
	chest.box(Vector3(0.06, -0.08, -0.55), Vector3(0.05, 0.5, 0.13), DARK_LEATHER)
	var hips := LowPoly.new()
	hips.prism(Vector3(0, 0.08, 0), Vector3(0, 0.2, 0), 0.6, 0.6, 12, DARK_LEATHER)
	hips.box(Vector3(0, 0.14, 0.58), Vector3(0.16, 0.14, 0.04), BRASS)
	# The cork float, hanging by a short line.
	hips.prism(Vector3(0.5, 0.1, 0.1), Vector3(0.52, -0.08, 0.12), 0.012, 0.012, 4, LINE)
	hips.prism(Vector3(0.52, -0.08, 0.12), Vector3(0.52, -0.3, 0.12), 0.1, 0.1, 8, CORK)
	hips.prism(Vector3(0.52, -0.17, 0.12), Vector3(0.52, -0.21, 0.12), 0.105, 0.105, 8, RED)
	# The flensing knife: a broad curved blade in a leather sheath, its handle up.
	hips.box(Vector3(-0.5, -0.06, 0.16), Vector3(0.07, 0.36, 0.14), LEATHER, Vector3(0, 0, -10))
	hips.prism(Vector3(-0.47, 0.12, 0.16), Vector3(-0.45, 0.3, 0.16), 0.035, 0.035, 6, WOOD)
	hips.prism(Vector3(-0.45, 0.3, 0.16), Vector3(-0.45, 0.33, 0.16), 0.045, 0.045, 6, BRASS)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Tidecaller: a circlet of shells and branching coral with a pearl at the brow, a mantle of kelp over
## the shoulders hanging in ragged strips, and at the hips a sash of fishing net with a conch horn.
static func _tidecaller() -> Dictionary:
	const CORAL := Color(0.94, 0.48, 0.42)
	const SHELL := Color(0.95, 0.9, 0.8)
	const KELP := Color(0.24, 0.42, 0.22)
	const PEARL := Color(0.9, 0.96, 1.0)
	var head := LowPoly.new()
	# The circlet: a band of twisted cord round the brow of the hood, low over the forehead.
	head.prism(Vector3(0, 0.6, 0.0), Vector3(0, 0.65, 0.0), 0.575, 0.57, 16, Color(0.44, 0.36, 0.26))
	for i in 7:
		var a := -1.5 + i * 0.5
		var at := Vector3(sin(a) * 0.58, 0.62, cos(a) * 0.58)
		var turned := Vector3(0, rad_to_deg(a), 0)
		if i % 2 == 1:
			# A scallop shell standing on the band, ribs fanning up from its hinge.
			for k in 3:
				head.box(at + Vector3(0, 0.05 + k * 0.025, 0), Vector3(0.11 - k * 0.025, 0.03, 0.025), SHELL.darkened(0.06 * k), turned)
		else:
			# A little branch of coral, forking.
			var up := at + Vector3(0, 0.14, 0)
			head.prism(at, up, 0.02, 0.012, 4, CORAL)
			head.prism(at + Vector3(0, 0.07, 0), at + Vector3(cos(a) * 0.05, 0.13, -sin(a) * 0.05), 0.013, 0.008, 4, CORAL.lightened(0.12))
	# A pearl at the brow, in a little bronze setting.
	head.prism(Vector3(0, 0.625, 0.57), Vector3(0, 0.625, 0.6), 0.05, 0.05, 8, Color(0.62, 0.5, 0.26))
	head.prism(Vector3(0, 0.625, 0.59), Vector3(0, 0.625, 0.63), 0.035, 0.015, 8, PEARL)
	var chest := LowPoly.new()
	# The kelp mantle: a collar round the shoulders, ragged strips hanging from it, longer at the back.
	chest.prism(Vector3(0, 0.1, -0.02), Vector3(0, 0.2, -0.02), 0.62, 0.56, 12, KELP)
	for i in 14:
		var a := TAU * i / 14.0
		var front := cos(a) > 0.3
		var length := (0.14 if front else 0.3) + 0.08 * ((i * 7) % 3)
		var top := Vector3(sin(a) * 0.6, 0.12, cos(a) * 0.54 - 0.02)
		chest.box(top + Vector3(0, -length * 0.5, 0), Vector3(0.1, length, 0.025), KELP.lightened(0.06 * (i % 3)), Vector3(0, rad_to_deg(a), 0))
	# A pair of ribbed scallop pauldrons and a sea-glass clasp.
	for side: float in [-1.0, 1.0]:
		var hinge := Vector3(side * 0.48, 0.17, 0.15)
		for i in 5:
			var rim := Vector3(side * (0.60 + i * 0.055), 0.30 - i * 0.045, 0.19 - i * 0.034)
			chest.prism(hinge, rim, 0.043, 0.073, 5, SHELL.darkened(i * 0.035))
		chest.prism(hinge, Vector3(side * 0.68, 0.21, 0.2), 0.055, 0.035, 6, CORAL)
	var glass := LowPoly.new()
	_disc(chest, Vector3(0, 0.13, 0.54), Vector3.BACK, 0.12, 0.04, BRASS, 8)
	glass.prism(Vector3(0, 0.034, 0.58), Vector3(0, 0.22, 0.58), 0.025, 0.065, 5, MIST_GLASS)
	var hips := LowPoly.new()
	# A sash of netting, knotted at the side.
	hips.prism(Vector3(0, 0.06, 0), Vector3(0, 0.18, 0), 0.6, 0.6, 12, Color(0.62, 0.56, 0.42))
	for i in 6:
		var a := -1.2 + i * 0.48
		hips.box(Vector3(sin(a) * 0.61, 0.12, cos(a) * 0.61), Vector3(0.02, 0.13, 0.02), Color(0.4, 0.34, 0.24), Vector3(0, rad_to_deg(a), 0))
	# The conch horn, hanging by a cord.
	hips.prism(Vector3(-0.52, 0.1, 0.18), Vector3(-0.56, -0.06, 0.2), 0.012, 0.012, 4, Color(0.4, 0.34, 0.24))
	hips.prism(Vector3(-0.62, -0.08, 0.2), Vector3(-0.48, -0.16, 0.2), 0.04, 0.1, 7, SHELL)
	hips.prism(Vector3(-0.48, -0.16, 0.2), Vector3(-0.42, -0.24, 0.2), 0.1, 0.0, 7, CORAL.lightened(0.3))
	return {"head": head.commit(), "chest": chest.commit(), "chest:glow": glass.commit(), "hips": hips.commit()}


## Ascendant: a circlet of bronze laurel round the hood with a broken halo standing behind the head, a
## white sash over one shoulder, a ribbed bronze pauldron on the other, a cracked golden god-mask hung on
## the chest as a trophy, and a belt with a vial of ichor that glows at the hip.
static func _ascendant() -> Dictionary:
	const BRONZE := Color(0.72, 0.5, 0.24)
	const LAUREL := Color(0.56, 0.6, 0.26)
	const HALO := Color(1.0, 0.86, 0.46)
	const LINEN := Color(0.93, 0.9, 0.82)
	var head := LowPoly.new()
	# The circlet: a bronze band, laurel leaves along it pointing back to a knot behind.
	head.prism(Vector3(0, 0.6, 0.0), Vector3(0, 0.64, 0.0), 0.578, 0.572, 16, BRONZE)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			var a := side * (0.25 + i * 0.42)
			var at := Vector3(sin(a) * 0.6, 0.64 + 0.02 * (i % 2), cos(a) * 0.6)
			head.box(at + Vector3(0, 0.02, 0), Vector3(0.035, 0.03, 0.11), LAUREL.lightened(0.08 * (i % 2)), Vector3(-25.0, rad_to_deg(a) + side * 35.0, side * 10.0))
	head.box(Vector3(0, 0.63, 0.6), Vector3(0.09, 0.07, 0.03), Color(0.95, 0.78, 0.36)) # a gold boss at the brow
	# The broken halo: rays round an arc behind the head, a gap where it was cracked.
	var hub := Vector3(0, 0.82, -0.46)
	for i in 13:
		if i == 4 or i == 5:
			continue # the break
		var a := -1.7 + i * (3.4 / 12.0)
		var inner := hub + Vector3(sin(a) * 0.42, cos(a) * 0.42, 0)
		var outer := hub + Vector3(sin(a) * (0.62 if i % 2 == 0 else 0.54), cos(a) * (0.62 if i % 2 == 0 else 0.54), 0)
		head.prism(inner, outer, 0.035, 0.0, 4, HALO.darkened(0.08 * (i % 2)))
	for i in 12:
		if i in [3, 4]:
			continue
		var a0 := -1.7 + i * (3.4 / 12.0)
		var a1 := a0 + 3.4 / 12.0
		head.prism(hub + Vector3(sin(a0) * 0.42, cos(a0) * 0.42, 0), hub + Vector3(sin(a1) * 0.42, cos(a1) * 0.42, 0), 0.03, 0.03, 4, HALO)
	head.prism(Vector3(0, 0.62, -0.56), hub + Vector3(0, -0.36, 0), 0.025, 0.02, 4, BRONZE) # the rod that holds it
	var chest := LowPoly.new()
	# The sash: white linen from the left shoulder across the chest and back to the right hip, lying on
	# the body all the way round.
	for side: float in [1.0, -1.0]:
		var prev := Vector3.INF
		for i in 11:
			var t := i / 10.0
			var x := lerpf(0.36, -0.38, t)
			var y := lerpf(0.22, -0.36, t)
			var depth := 0.52 * sqrt(maxf(0.05, 1.0 - pow(x / 0.62, 2)))
			var at := Vector3(x, y, side * depth)
			if prev != Vector3.INF:
				chest.prism(prev, at, 0.075, 0.075, 4, LINEN.darkened(0.06 * (i % 2)))
			prev = at
	chest.prism(Vector3(0.36, 0.22, 0.48), Vector3(0.4, 0.3, 0.0), 0.075, 0.075, 4, LINEN)
	chest.prism(Vector3(0.4, 0.3, 0.0), Vector3(0.36, 0.22, -0.48), 0.075, 0.075, 4, LINEN)
	chest.box(Vector3(-0.38, -0.36, 0.3), Vector3(0.1, 0.16, 0.03), LINEN.darkened(0.08), Vector3(0, -30, 10)) # its knotted end
	# A ribbed bronze pauldron on the right shoulder, a gold rim at its edge.
	var hinge := Vector3(-0.44, 0.18, 0.0)
	for i in 4:
		var rim := Vector3(-(0.54 + i * 0.04), 0.26 - i * 0.045, 0.0)
		chest.prism(hinge, rim, 0.04, 0.15 - i * 0.012, 7, BRONZE.darkened(i * 0.05))
	chest.prism(Vector3(-0.68, 0.1, 0.0), Vector3(-0.7, 0.07, 0.0), 0.14, 0.14, 7, Color(0.95, 0.78, 0.36))
	# The trophy: a cracked golden god-mask on a cord over the heart, a violet glint in one eye.
	chest.prism(Vector3(0.22, 0.26, 0.52), Vector3(0.12, 0.02, 0.58), 0.012, 0.012, 4, Color(0.3, 0.2, 0.14))
	chest.prism(Vector3(-0.02, 0.26, 0.52), Vector3(0.08, 0.02, 0.58), 0.012, 0.012, 4, Color(0.3, 0.2, 0.14))
	chest.box(Vector3(0.1, -0.06, 0.6), Vector3(0.16, 0.2, 0.035), Color(0.95, 0.78, 0.36))
	chest.box(Vector3(0.1, 0.06, 0.6), Vector3(0.12, 0.05, 0.03), Color(0.95, 0.78, 0.36))
	chest.box(Vector3(0.06, -0.04, 0.62), Vector3(0.035, 0.02, 0.01), Color(0.1, 0.05, 0.1))
	chest.box(Vector3(0.14, -0.04, 0.62), Vector3(0.035, 0.02, 0.01), Color(0.7, 0.4, 1.0))
	chest.box(Vector3(0.12, -0.1, 0.62), Vector3(0.012, 0.12, 0.01), Color(0.12, 0.06, 0.06), Vector3(0, 0, 18)) # the crack
	var hips := LowPoly.new()
	var vial := LowPoly.new()
	# A broad belt with a bronze buckle, and a vial of ichor at the left hip.
	hips.prism(Vector3(0, 0.08, 0), Vector3(0, 0.17, 0), 0.56, 0.56, 14, LEATHER)
	hips.box(Vector3(0, 0.125, 0.56), Vector3(0.15, 0.13, 0.04), BRONZE)
	hips.box(Vector3(0, 0.125, 0.585), Vector3(0.07, 0.05, 0.02), Color(0.95, 0.78, 0.36))
	hips.prism(Vector3(0.6, 0.1, 0.18), Vector3(0.62, -0.04, 0.2), 0.012, 0.012, 4, LEATHER)
	hips.prism(Vector3(0.62, -0.04, 0.2), Vector3(0.62, -0.08, 0.2), 0.05, 0.05, 6, BRONZE)
	vial.prism(Vector3(0.62, -0.08, 0.2), Vector3(0.62, -0.26, 0.2), 0.045, 0.07, 7, Color(0.62, 0.95, 0.42))
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit(), "hips:glow": vial.commit()}


## Ferryman: a broad, flat-brimmed boatman's hat of grey felt over the hood, a ragged black mantle over
## the shoulders with a string of obols across the chest, a lantern hung from a hook on the back, and a
## rope belt with a coin purse.
static func _ferryman() -> Dictionary:
	const FELT := Color(0.32, 0.31, 0.3)
	const CLOTH := Color(0.1, 0.1, 0.12)
	const COIN := Color(0.82, 0.84, 0.88)
	const ROPE := Color(0.56, 0.48, 0.34)
	var head := LowPoly.new()
	# The hat: a wide brim, tipped a little forward, and a low round crown with a band.
	head.prism(Vector3(0, 0.84, 0.04), Vector3(0, 0.88, 0.04), 0.94, 0.92, 16, FELT)
	head.prism(Vector3(0, 0.88, 0.0), Vector3(0, 1.12, -0.02), 0.62, 0.5, 12, FELT.lightened(0.06))
	head.prism(Vector3(0, 0.88, 0.0), Vector3(0, 0.95, 0.0), 0.63, 0.63, 12, CLOTH)
	head.prism(Vector3(0, 0.836, 0.04), Vector3(0, 0.851, 0.04), 0.95, 0.94, 16, ROPE)
	_disc(head, Vector3(0.22, 0.92, 0.58), Vector3.BACK, 0.084, 0.035, COIN, 8)
	for side: float in [-1.0, 1.0]:
		head.box(Vector3(side * 0.43, 0.53, 0.32), Vector3(0.12, 0.55, 0.24), CLOTH, Vector3(0, side * 16.0, side * 12.0))
	var chest := LowPoly.new()
	# The mantle: a short cape over the shoulders, its hem cut ragged.
	chest.prism(Vector3(0, 0.3, -0.02), Vector3(0, 0.12, -0.04), 0.58, 0.66, 12, CLOTH)
	for i in 12:
		var a := TAU * i / 12.0
		var length := 0.16 + 0.1 * ((i * 5) % 3)
		chest.box(Vector3(sin(a) * 0.64, 0.12 - length * 0.5, cos(a) * 0.6 - 0.04), Vector3(0.18, length, 0.02), CLOTH.lightened(0.04 * (i % 2)), Vector3(0, rad_to_deg(a), 0))
	# The string of obols across the chest.
	for k in 7:
		var x := -0.3 + k * 0.1
		var y := 0.06 - (0.3 * 0.3 - x * x) * 0.6
		_disc(chest, Vector3(x, y, 0.5), Vector3.BACK, 0.05, 0.015, COIN.darkened(0.08 * (k % 2)), 8)
	# The lantern on the back, hanging from an iron hook.
	chest.prism(Vector3(0.18, 0.28, -0.52), Vector3(0.18, 0.1, -0.6), 0.015, 0.015, 4, Color(0.2, 0.2, 0.22))
	var iron := Color(0.19, 0.20, 0.22)
	chest.box(Vector3(0.18, -0.23, -0.66), Vector3(0.27, 0.055, 0.26), iron)
	chest.prism(Vector3(0.18, 0.07, -0.66), Vector3(0.18, 0.14, -0.66), 0.18, 0.025, 4, iron)
	for dx: float in [-0.105, 0.105]:
		for dz: float in [-0.105, 0.105]:
			chest.box(Vector3(0.18 + dx, -0.08, -0.66 + dz), Vector3(0.025, 0.32, 0.025), iron)
	var light := LowPoly.new()
	light.prism(Vector3(0.18, -0.21, -0.66), Vector3(0.18, 0.07, -0.66), 0.12, 0.095, 6, Color(1.0, 0.78, 0.38))
	var hips := LowPoly.new()
	hips.prism(Vector3(0, 0.08, 0), Vector3(0, 0.16, 0), 0.6, 0.6, 12, ROPE)
	hips.prism(Vector3(0.18, 0.12, 0.58), Vector3(0.22, -0.16, 0.6), 0.025, 0.02, 4, ROPE)
	# The coin purse.
	hips.prism(Vector3(-0.48, 0.08, 0.26), Vector3(-0.5, -0.16, 0.28), 0.1, 0.13, 7, LEATHER)
	hips.prism(Vector3(-0.48, 0.08, 0.26), Vector3(-0.48, 0.13, 0.26), 0.06, 0.08, 7, LEATHER.darkened(0.2))
	return {"head": head.commit(), "chest": chest.commit(), "chest:glow": light.commit(), "hips": hips.commit()}


## The Brass Armada of Campanara (DEC-030): navy coats and brass, steam and the old arms together.
const ARMADA_NAVY := Color(0.14, 0.2, 0.4)
const ARMADA_GLASS := Color(1.0, 0.78, 0.4)

## Brass goggles: two rings and their lit lenses, a strap round the head, facing +Z at `y`, `z`.
static func _goggles(l: LowPoly, glass: LowPoly, y: float, z: float, r := 0.1, apart := 0.18) -> void:
	for sx: float in [-1.0, 1.0]:
		_disc(l, Vector3(sx * apart, y, z), Vector3.BACK, r + 0.03, 0.07, BRASS, 10)
		_disc(glass, Vector3(sx * apart, y, z + 0.04), Vector3.BACK, r * 0.78, 0.02, ARMADA_GLASS, 10)
	l.box(Vector3(0, y, z), Vector3(apart * 2.0 - r * 2.0, 0.04, 0.05), BRASS_DARK)


## A pressure tank: a copper cylinder, upright, with brass caps and bands.
static func _tank(l: LowPoly, at: Vector3, r: float, high: float) -> void:
	l.prism(at - Vector3(0, high * 0.5, 0), at + Vector3(0, high * 0.5, 0), r, r, 10, COPPER)
	l.prism(at + Vector3(0, high * 0.5, 0), at + Vector3(0, high * 0.5 + r * 0.4, 0), r, r * 0.35, 10, BRASS)
	l.prism(at - Vector3(0, high * 0.5, 0), at - Vector3(0, high * 0.5 + r * 0.3, 0), r, r * 0.5, 10, BRASS)
	for f: float in [-0.25, 0.25]:
		l.prism(at + Vector3(0, high * f - 0.02, 0), at + Vector3(0, high * f + 0.02, 0), r + 0.015, r + 0.015, 10, BRASS_DARK)


## A gauge on a face looking along `normal`: a brass rim, a pale face and its needle.
static func _gauge(l: LowPoly, at: Vector3, normal: Vector3, r: float) -> void:
	_disc(l, at, normal, r, 0.04, BRASS, 10)
	_disc(l, at + normal * 0.022, normal, r * 0.78, 0.01, Color(0.93, 0.88, 0.72), 10)


## Armada Rifleman (DEC-030, made steampunk on Mario's word): a tall navy hat banded in brass with its
## goggles pushed up on the band, a gear at its side; a harness of leather straps and brass buckles over
## the coat, twin copper air tanks on the back feeding the steam rifle by a hose; brass epaulettes.
static func _armada_musketeer() -> Dictionary:
	var head := LowPoly.new()
	var glass := LowPoly.new()
	head.prism(Vector3(0, 0.84, 0), Vector3(0, 0.88, 0), 0.8, 0.8, 14, ARMADA_NAVY.darkened(0.35))
	head.prism(Vector3(0, 0.88, 0), Vector3(0, 1.46, -0.02), 0.5, 0.54, 12, ARMADA_NAVY)
	head.prism(Vector3(0, 1.46, -0.02), Vector3(0, 1.49, -0.02), 0.54, 0.5, 12, ARMADA_NAVY.darkened(0.25))
	head.prism(Vector3(0, 0.9, 0), Vector3(0, 1.02, 0), 0.52, 0.53, 12, BRASS)
	_goggles(head, glass, 1.06, 0.5, 0.1, 0.17)
	_disc(head, Vector3(0.54, 0.96, 0.08), Vector3.RIGHT, 0.14, 0.04, BRASS_DARK, 9)
	_disc(head, Vector3(0.56, 0.96, 0.08), Vector3.RIGHT, 0.05, 0.05, COPPER, 6)
	var chest := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		chest.box(Vector3(0, -0.02, 0.37), Vector3(0.09, 0.84, 0.04), DARK_LEATHER, Vector3(0, 0, sx * 32.0))
		# Epaulettes: brass, fringed.
		chest.prism(Vector3(sx * 0.42, 0.36, 0.0), Vector3(sx * 0.42, 0.42, 0.0), 0.2, 0.17, 10, BRASS)
		for k in 4:
			chest.box(Vector3(sx * (0.3 + k * 0.08), 0.3, 0.16), Vector3(0.03, 0.1, 0.03), BRASS_DARK)
		_tank(chest, Vector3(sx * 0.16, 0.04, -0.47), 0.14, 0.58)
	_disc(chest, Vector3(0, -0.02, 0.4), Vector3.BACK, 0.08, 0.04, BRASS, 8)
	_gauge(chest, Vector3(0.16, 0.42, -0.47), Vector3.UP, 0.07)
	chest.prism(Vector3(0.24, -0.26, -0.44), Vector3(0.46, -0.36, -0.1), 0.028, 0.028, 5, COPPER)
	var hips := LowPoly.new()
	hips.box(Vector3(0.38, -0.08, 0.24), Vector3(0.18, 0.2, 0.12), LEATHER)
	hips.box(Vector3(0.38, 0.03, 0.3), Vector3(0.12, 0.04, 0.02), BRASS)
	for k in 6:
		hips.prism(Vector3(-0.34 + k * 0.08, -0.02, 0.36), Vector3(-0.34 + k * 0.08, 0.08, 0.36), 0.022, 0.016, 5, BRASS)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Armada Lancer: a brass diving-helm with a lit porthole for a face, little portholes at its sides and a
## valve wheel on top; a riveted brass breastplate, copper pauldrons, and a small boiler on the back with
## its funnel, the fire showing at its grate.
static func _armada_halberdier() -> Dictionary:
	var head := LowPoly.new()
	var glass := LowPoly.new()
	head.ovoid(Vector3(0, 0.8, 0), Vector3(0.7, 0.66, 0.7), BRASS, COPPER, 5, 14)
	head.prism(Vector3(0, 0.22, 0), Vector3(0, 0.34, 0), 0.62, 0.66, 14, BRASS_DARK)
	_disc(head, Vector3(0, 0.76, 0.64), Vector3.BACK, 0.3, 0.1, DARK_STEEL, 12)
	_disc(glass, Vector3(0, 0.76, 0.7), Vector3.BACK, 0.24, 0.02, ARMADA_GLASS, 12)
	for k in 6:
		var a := TAU * k / 6.0
		head.box(Vector3(cos(a) * 0.27, 0.76 + sin(a) * 0.27, 0.7), Vector3(0.05, 0.05, 0.03), BRASS)
	for sx: float in [-1.0, 1.0]:
		_disc(head, Vector3(sx * 0.66, 0.8, 0), Vector3(sx, 0, 0), 0.14, 0.06, DARK_STEEL, 10)
		_disc(glass, Vector3(sx * 0.69, 0.8, 0), Vector3(sx, 0, 0), 0.1, 0.02, ARMADA_GLASS, 10)
	head.prism(Vector3(0, 1.4, 0), Vector3(0, 1.52, 0), 0.04, 0.04, 6, BRASS_DARK)
	_disc(head, Vector3(0, 1.54, 0), Vector3.UP, 0.16, 0.03, COPPER, 8)
	var chest := LowPoly.new()
	chest.ovoid(Vector3(0, 0.02, 0.12), Vector3(0.44, 0.4, 0.3), BRASS, BRASS_DARK, 4, 12)
	chest.box(Vector3(0, 0.02, 0.41), Vector3(0.05, 0.6, 0.03), BRASS_DARK)
	for row in 3:
		for sx: float in [-1.0, 1.0]:
			chest.box(Vector3(sx * 0.2, 0.24 - row * 0.22, 0.39), Vector3(0.04, 0.04, 0.03), DARK_STEEL)
	for sx: float in [-1.0, 1.0]:
		chest.ovoid(Vector3(sx * 0.5, 0.32, 0.0), Vector3(0.26, 0.17, 0.3), COPPER, BRASS_DARK, 3, 10)
	chest.prism(Vector3(0, -0.32, -0.5), Vector3(0, 0.36, -0.5), 0.22, 0.22, 10, COPPER)
	chest.prism(Vector3(0, 0.36, -0.5), Vector3(0, 0.42, -0.5), 0.22, 0.1, 10, BRASS)
	chest.prism(Vector3(0.1, 0.4, -0.52), Vector3(0.12, 0.74, -0.56), 0.05, 0.06, 8, DARK_STEEL)
	chest.prism(Vector3(0.12, 0.74, -0.56), Vector3(0.12, 0.78, -0.56), 0.08, 0.08, 8, BRASS_DARK)
	var fire := LowPoly.new()
	fire.box(Vector3(0, -0.14, -0.72), Vector3(0.16, 0.08, 0.02), Color(1.0, 0.5, 0.15))
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "chest:glow": fire.commit()}


## Steam Grenadier: a brass helmet over a leather gas-mask with two copper filters and amber goggles; a
## copper boiler on its back with twin funnels and a gauge, pipes to the gauntlets; bell-grenades at its
## belt.
static func _steam_grenadier() -> Dictionary:
	var head := LowPoly.new()
	var glass := LowPoly.new()
	head.ovoid(Vector3(0, 1.0, -0.02), Vector3(0.66, 0.46, 0.66), BRASS, COPPER, 4, 12)
	head.prism(Vector3(0, 0.84, 0), Vector3(0, 0.9, 0), 0.74, 0.72, 12, BRASS_DARK)
	head.ovoid(Vector3(0, 0.62, 0.42), Vector3(0.42, 0.34, 0.26), DARK_LEATHER, LEATHER, 3, 10)
	head.prism(Vector3(0, 0.56, 0.62), Vector3(0, 0.5, 0.76), 0.13, 0.1, 8, DARK_STEEL)
	for sx: float in [-1.0, 1.0]:
		head.prism(Vector3(sx * 0.22, 0.5, 0.6), Vector3(sx * 0.42, 0.4, 0.7), 0.1, 0.11, 8, COPPER)
		_disc(head, Vector3(sx * 0.43, 0.39, 0.71), Vector3(sx, -0.3, 0.3).normalized(), 0.1, 0.03, BRASS, 8)
	_goggles(head, glass, 0.8, 0.6, 0.11, 0.19)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.44, -0.56), Vector3(0, -0.4, -0.56), 0.3, 0.3, 12, COPPER)
	chest.prism(Vector3(0, 0.44, -0.56), Vector3(0, 0.52, -0.56), 0.3, 0.18, 12, BRASS)
	for f: float in [-0.2, 0.15]:
		chest.prism(Vector3(0, f - 0.02, -0.56), Vector3(0, f + 0.02, -0.56), 0.315, 0.315, 12, BRASS_DARK)
	for sx: float in [-1.0, 1.0]:
		chest.prism(Vector3(sx * 0.14, 0.5, -0.58), Vector3(sx * 0.16, 0.92, -0.62), 0.06, 0.07, 8, DARK_STEEL)
		chest.prism(Vector3(sx * 0.16, 0.92, -0.62), Vector3(sx * 0.16, 0.96, -0.62), 0.09, 0.09, 8, BRASS_DARK)
		chest.prism(Vector3(sx * 0.28, 0.3, -0.42), Vector3(sx * 0.6, 0.0, 0.0), 0.035, 0.035, 6, COPPER)
	_gauge(chest, Vector3(-0.2, 0.1, -0.86), Vector3.FORWARD, 0.1)
	chest.ovoid(Vector3(0, 0.02, 0.12), Vector3(0.46, 0.4, 0.3), BRASS, BRASS_DARK, 4, 12)
	for k in 3:
		chest.box(Vector3(0, 0.2 - k * 0.16, 0.4), Vector3(0.6 - absf(k - 1) * 0.16, 0.03, 0.03), BRASS_DARK)
	var fire := LowPoly.new()
	fire.box(Vector3(0, -0.22, -0.87), Vector3(0.2, 0.1, 0.02), Color(1.0, 0.5, 0.15))
	var hips := LowPoly.new()
	for k in 3:
		var a := -0.6 + k * 0.6
		var at := Vector3(sin(a) * 0.5, -0.12, cos(a) * 0.45)
		hips.prism(at + Vector3(0, 0.08, 0), at + Vector3(0, -0.14, 0), 0.06, 0.12, 8, ARMADA_BRONZE)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "chest:glow": fire.commit(), "hips": hips.commit()}


## Armada Bell-Engineer: a leather flying cap, goggles pushed up on it and brass ear-trumpets (the bells
## are loud); a leather apron and tool harness; a clockwork pack on the back, a great gear turning on it
## and a little bell over it; a handbell and a spanner at the belt.
static func _armada_bellringer() -> Dictionary:
	var head := LowPoly.new()
	var glass := LowPoly.new()
	head.ovoid(Vector3(0, 0.98, -0.02), Vector3(0.64, 0.42, 0.64), LEATHER, DARK_LEATHER, 4, 12)
	_goggles(head, glass, 1.12, 0.46, 0.1, 0.18)
	for sx: float in [-1.0, 1.0]:
		head.prism(Vector3(sx * 0.6, 0.78, 0), Vector3(sx * 0.7, 0.82, 0.02), 0.1, 0.07, 8, BRASS_DARK)
		head.prism(Vector3(sx * 0.7, 0.82, 0.02), Vector3(sx * 0.9, 0.92, 0.06), 0.07, 0.2, 10, BRASS)
	var chest := LowPoly.new()
	chest.box(Vector3(0, -0.14, 0.39), Vector3(0.62, 0.8, 0.04), LEATHER)
	chest.box(Vector3(0, 0.1, 0.42), Vector3(0.3, 0.2, 0.02), DARK_LEATHER)
	for sx: float in [-1.0, 1.0]:
		chest.box(Vector3(sx * 0.24, 0.12, 0.36), Vector3(0.06, 0.6, 0.04), DARK_LEATHER)
	chest.box(Vector3(0, 0.02, -0.52), Vector3(0.62, 0.62, 0.26), BRASS_DARK)
	chest.box(Vector3(0, 0.02, -0.66), Vector3(0.56, 0.56, 0.04), DARK_STEEL)
	_disc(chest, Vector3(0, 0.04, -0.7), Vector3.FORWARD, 0.22, 0.04, BRASS, 12)
	for k in 10:
		var a := TAU * k / 10.0
		chest.box(Vector3(cos(a) * 0.25, 0.04 + sin(a) * 0.25, -0.7), Vector3(0.06, 0.06, 0.04), BRASS)
	_disc(chest, Vector3(0.16, -0.18, -0.7), Vector3.FORWARD, 0.1, 0.04, COPPER, 8)
	CampanaBuilder.bell(chest, Vector3(0, 0.52, -0.52), 0.18, BRASS)
	var hips := LowPoly.new()
	CampanaBuilder.bell(hips, Vector3(0.48, -0.02, 0.15), 0.22, BRASS)
	hips.box(Vector3(-0.44, -0.1, 0.18), Vector3(0.06, 0.34, 0.05), STEEL)
	hips.box(Vector3(-0.44, 0.08, 0.18), Vector3(0.14, 0.06, 0.05), STEEL)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Mist Infantry: a rounded sallet with a crest of three mist-glass fins and a glowing eye-slit, a kite
## shield on the back with the Great Portal's ring on it, and a pauldron on the shield arm.
static func _mist_infantry() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.72, 0.02), Vector3(0, 1.08, 0), 0.7, 0.42, 10, MIST_STEEL)
	head.prism(Vector3(0, 1.08, 0), Vector3(0, 1.16, 0), 0.42, 0.18, 10, MIST_STEEL.darkened(0.15))
	head.prism(Vector3(0, 0.74, -0.2), Vector3(0, 0.62, -0.78), 0.44, 0.12, 8, MIST_STEEL.darkened(0.1)) # the tail at the neck
	head.box(Vector3(0, 0.82, 0.62), Vector3(0.9, 0.2, 0.1), DARK_STEEL)
	var glass := LowPoly.new()
	glass.box(Vector3(0, 0.84, 0.68), Vector3(0.7, 0.05, 0.02), MIST_GLASS)
	for i in 3:
		var z := 0.18 - i * 0.22
		glass.prism(Vector3(0, 1.1 - i * 0.03, z), Vector3(0, 1.38 - i * 0.07, z - 0.1), 0.07, 0.0, 4, MIST_GLASS)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, 0.42, -0.5), Vector3(0, -0.5, -0.5), 0.5, 0.06, 4, MIST_STEEL.darkened(0.25))
	chest.prism(Vector3(0, 0.4, -0.54), Vector3(0, -0.44, -0.54), 0.44, 0.05, 4, Color(0.12, 0.3, 0.33))
	chest.prism(Vector3(-0.5, 0.2, 0), Vector3(-0.78, 0.18, 0), 0.26, 0.32, 8, MIST_STEEL)
	chest.box(Vector3(0, -0.02, 0.34), Vector3(0.14, 0.82, 0.04), DARK_LEATHER, Vector3(0, 0, -32))
	var emblem := LowPoly.new()
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 0.7) / 8.0
		emblem.prism(Vector3(cos(a0) * 0.18, 0.04 + sin(a0) * 0.18, -0.6), Vector3(cos(a1) * 0.18, 0.04 + sin(a1) * 0.18, -0.6), 0.03, 0.03, 4, MIST_GLASS)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "chest:glow": emblem.commit()}


## Mist Ranger: a deep hood held by a circlet of mist-glass, a long quiver whose fletchings glow, and a
## short cloak of the portal's teal.
static func _mist_ranger() -> Dictionary:
	const HOOD := Color(0.12, 0.26, 0.3)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.6, -0.08), Vector3(0, 1.12, -0.12), 0.74, 0.3, 8, HOOD)
	head.prism(Vector3(0, 1.1, -0.14), Vector3(0, 1.32, -0.42), 0.3, 0.0, 6, HOOD.darkened(0.15))
	var glass := LowPoly.new()
	glass.prism(Vector3(0, 0.9, 0.0), Vector3(0, 0.95, 0.0), 0.66, 0.66, 12, MIST_GLASS)
	glass.prism(Vector3(0, 0.92, 0.66), Vector3(0, 1.08, 0.7), 0.06, 0.0, 4, MIST_GLASS)
	var chest := LowPoly.new()
	chest.prism(Vector3(0.24, -0.42, -0.42), Vector3(0.3, 0.56, -0.5), 0.15, 0.18, 8, DARK_LEATHER)
	chest.prism(Vector3(0, 0.36, -0.02), Vector3(0, -0.36, -0.2), 0.36, 0.66, 8, Color(0.1, 0.32, 0.34))
	chest.box(Vector3(0, -0.02, 0.34), Vector3(0.12, 0.84, 0.04), LEATHER, Vector3(0, 0, 32))
	var glints := LowPoly.new()
	for i in 4:
		var off := Vector3(0.05 * i, 0.0, 0.03 * (i % 2))
		var top := Vector3(0.34, 1.02, -0.52) + off
		chest.prism(Vector3(0.28, 0.5, -0.5) + off, top, 0.018, 0.018, 4, Color(0.8, 0.8, 0.82))
		glints.box(top + Vector3(0, 0.05, 0), Vector3(0.1, 0.18, 0.02), MIST_GLASS)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "chest:glow": glints.commit()}


## A Lodge hunter of the Valleys (the Trappers' Guild): a moss-green hood with a ruff of pale fur round
## its edge, a fur mantle over the shoulders, a quiver of grey-fletched arrows, a hunting horn slung on a
## strap across the chest, and a coil of snare-cord at the belt.
static func _lodge_hunter() -> Dictionary:
	const HOOD := Color(0.24, 0.32, 0.15)
	const FUR := Color(0.78, 0.7, 0.55)
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.6, -0.08), Vector3(0, 1.12, -0.12), 0.74, 0.3, 8, HOOD)
	head.prism(Vector3(0, 1.1, -0.14), Vector3(0, 1.3, -0.4), 0.3, 0.0, 6, HOOD.darkened(0.15))
	head.prism(Vector3(0, 0.6, 0.02), Vector3(0, 0.72, 0.02), 0.8, 0.76, 10, FUR)
	var chest := LowPoly.new()
	# The fur mantle, and the quiver on the back with its arrows.
	chest.prism(Vector3(0, 0.38, -0.02), Vector3(0, 0.0, -0.1), 0.4, 0.7, 9, FUR.darkened(0.25))
	chest.prism(Vector3(0.24, -0.42, -0.42), Vector3(0.3, 0.56, -0.5), 0.15, 0.18, 8, DARK_LEATHER)
	for i in 4:
		var off := Vector3(0.05 * i, 0.0, 0.03 * (i % 2))
		var top := Vector3(0.34, 1.02, -0.52) + off
		chest.prism(Vector3(0.28, 0.5, -0.5) + off, top, 0.018, 0.018, 4, Color(0.8, 0.68, 0.45))
		chest.box(top + Vector3(0, 0.05, 0), Vector3(0.1, 0.18, 0.02), Color(0.55, 0.55, 0.58))
	# The horn: a curved cone of pale horn with brass bands, on a strap across the chest.
	chest.box(Vector3(0, -0.02, 0.36), Vector3(0.1, 0.9, 0.04), LEATHER, Vector3(0, 0, -32))
	chest.prism(Vector3(-0.3, -0.34, 0.42), Vector3(-0.04, -0.2, 0.46), 0.03, 0.07, 6, Color(0.92, 0.86, 0.7))
	chest.prism(Vector3(-0.04, -0.2, 0.46), Vector3(0.14, -0.04, 0.44), 0.07, 0.13, 6, Color(0.95, 0.9, 0.76))
	chest.prism(Vector3(-0.16, -0.28, 0.44), Vector3(-0.13, -0.26, 0.44), 0.06, 0.06, 6, BRASS)
	var hips := LowPoly.new()
	hips.prism(Vector3(-0.42, 0.1, 0.0), Vector3(-0.42, 0.26, 0.0), 0.16, 0.16, 8, Color(0.66, 0.56, 0.38))
	hips.prism(Vector3(-0.42, 0.14, 0.0), Vector3(-0.42, 0.22, 0.0), 0.1, 0.1, 8, Color(0.5, 0.4, 0.26))
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


## Mist Heavy: a closed great helm crowned by two curved mist-glass horns, round pauldrons rimmed with
## light, and a tabard bearing the Great Portal's ring.
static func _mist_heavy() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.02, 0), Vector3(0, 1.0, 0), 0.7, 0.68, 8, MIST_STEEL.darkened(0.1))
	head.prism(Vector3(0, 1.0, 0), Vector3(0, 1.16, 0), 0.68, 0.36, 8, MIST_STEEL)
	head.box(Vector3(0, 0.56, 0.66), Vector3(0.86, 0.12, 0.08), BLACK)
	head.box(Vector3(0, 0.4, 0.67), Vector3(0.12, 0.42, 0.06), MIST_STEEL.lightened(0.2))
	var glass := LowPoly.new()
	glass.box(Vector3(0, 0.57, 0.71), Vector3(0.66, 0.04, 0.02), MIST_GLASS)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(side * 0.5, 0.92, 0)
		var b := Vector3(side * 0.82, 1.3, -0.1)
		var c := Vector3(side * 0.7, 1.72, -0.28)
		glass.prism(a, b, 0.11, 0.08, 5, MIST_GLASS)
		glass.prism(b, c, 0.08, 0.0, 5, MIST_GLASS)
	var chest := LowPoly.new()
	var rims := LowPoly.new()
	for side: float in [-1.0, 1.0]:
		chest.prism(Vector3(side * 0.34, 0.16, 0), Vector3(side * 0.86, 0.16, 0), 0.3, 0.4, 10, MIST_STEEL)
		rims.prism(Vector3(side * 0.86, 0.16, 0), Vector3(side * 0.9, 0.16, 0), 0.41, 0.41, 10, MIST_GLASS)
	chest.box(Vector3(0, -0.28, 0.36), Vector3(0.62, 0.84, 0.04), Color(0.1, 0.24, 0.28))
	chest.prism(Vector3(0, 0.3, -0.2), Vector3(0, -0.6, -0.42), 0.5, 0.74, 8, Color(0.08, 0.2, 0.24))
	for i in 8:
		var a0 := TAU * i / 8.0
		var a1 := TAU * (i + 0.7) / 8.0
		rims.prism(Vector3(cos(a0) * 0.16, -0.2 + sin(a0) * 0.16, 0.39), Vector3(cos(a1) * 0.16, -0.2 + sin(a1) * 0.16, 0.39), 0.03, 0.03, 4, MIST_GLASS)
	return {"head": head.commit(), "head:glow": glass.commit(), "chest": chest.commit(), "chest:glow": rims.commit()}


## Artificer: a leather cap with brass goggles, and a boiler on the back with a chimney and a gear.
static func _artificer() -> Dictionary:
	var head := LowPoly.new()
	head.prism(Vector3(0, 0.66, 0), Vector3(0, 1.08, 0), 0.72, 0.42, 8, DARK_LEATHER)
	head.box(Vector3(0, 0.82, 0.58), Vector3(1.16, 0.1, 0.14), LEATHER)
	for side: float in [-1.0, 1.0]:
		_disc(head, Vector3(side * 0.26, 0.84, 0.64), Vector3.BACK, 0.22, 0.12, BRASS, 8)
		_disc(head, Vector3(side * 0.26, 0.84, 0.7), Vector3.BACK, 0.16, 0.04, Color(0.5, 0.85, 1.0), 8)
	var chest := LowPoly.new()
	chest.prism(Vector3(0, -0.46, -0.62), Vector3(0, 0.54, -0.62), 0.42, 0.42, 10, COPPER)
	chest.prism(Vector3(0, 0.54, -0.62), Vector3(0, 0.66, -0.62), 0.42, 0.26, 10, BRASS)
	chest.prism(Vector3(0, -0.56, -0.62), Vector3(0, -0.46, -0.62), 0.26, 0.42, 10, BRASS)
	chest.prism(Vector3(-0.2, 0.6, -0.68), Vector3(-0.2, 1.42, -0.72), 0.09, 0.1, 6, DARK_STEEL)
	chest.prism(Vector3(-0.2, 1.42, -0.72), Vector3(-0.2, 1.54, -0.72), 0.1, 0.18, 6, BLACK)
	_disc(chest, Vector3(0.5, 0.1, -0.62), Vector3.RIGHT, 0.26, 0.06, GOLD, 8)
	for i in 8:
		var a := TAU * i / 8.0
		chest.box(Vector3(0.5, 0.1 + sin(a) * 0.3, -0.62 + cos(a) * 0.3), Vector3(0.06, 0.1, 0.1), GOLD, Vector3(rad_to_deg(a), 0, 0))
	_disc(chest, Vector3(0.53, 0.1, -0.62), Vector3.RIGHT, 0.08, 0.04, BLACK, 6)
	chest.box(Vector3(-0.25, 0.0, 0.34), Vector3(0.1, 0.84, 0.04), LEATHER, Vector3(0, 0, 8))
	chest.box(Vector3(0.25, 0.0, 0.34), Vector3(0.1, 0.84, 0.04), LEATHER, Vector3(0, 0, -8))
	var hips := LowPoly.new()
	hips.box(Vector3(-0.44, 0.12, 0.18), Vector3(0.14, 0.26, 0.22), DARK_LEATHER)
	hips.box(Vector3(0.46, 0.04, 0.12), Vector3(0.05, 0.44, 0.07), STEEL)
	hips.box(Vector3(0.46, -0.2, 0.12), Vector3(0.1, 0.1, 0.13), STEEL)
	return {"head": head.commit(), "chest": chest.commit(), "hips": hips.commit()}


static func _commander() -> Dictionary:
	var helm := LowPoly.new()
	# Enclosed officer's sallet with a swept crest and split cheek guards.
	helm.prism(Vector3(0, 0.64, 0), Vector3(0, 1.16, 0.06), 0.63, 0.43, 8, Color(0.40, 0.47, 0.55))
	helm.box(Vector3(0, 0.80, -0.57), Vector3(0.85, 0.07, 0.08), Color(0.06, 0.07, 0.10))
	for side: float in [-1.0, 1.0]:
		helm.box(Vector3(side * 0.43, 0.52, -0.32), Vector3(0.16, 0.38, 0.32), Color(0.40, 0.47, 0.55))
	helm.prism(Vector3(0, 1.06, -0.3), Vector3(0, 1.40, 0.48), 0.12, 0.035, 4, Color(0.46, 0.16, 0.58))
	helm.box(Vector3(0, 0.68, -0.62), Vector3(0.08, 0.23, 0.06), GOLD)
	var chest := LowPoly.new()
	chest.box(Vector3(0, -0.3, -0.38), Vector3(1.1, 1.1, 0.06), Color(0.38, 0.12, 0.55))
	for side: float in [-1.0, 1.0]:
		chest.box(Vector3(side * 0.55, 0.18, 0), Vector3(0.36, 0.2, 0.5), GOLD)
	_disc(chest, Vector3(0, 0.16, 0.38), Vector3.BACK, 0.12, 0.05, GOLD, 6)
	return {"head": helm.commit(), "chest": chest.commit()}
