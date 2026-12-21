class_name ArmadaArms
extends RefCounted
## The Brass Armada's own arms (Mario, 21 Dec: "the enemies and weapons must be steampunk"): what each
## of its soldiers carries, built here, held as the old arms they replace were (Ally._equip_retinue).
##   armada_musketeer   a steam rifle: a long barrel cooled by copper coils, a brass pressure chamber
##                      under it, a scope and a gauge, a stock of dark wood. Held as a musket (along -Z).
##   armada_halberdier  a piston halberd: a steel haft, a copper piston driving its axe blade, a gear at
##                      the head and a spike. Held as a spear (along -Z).
##   steam_grenadier    a steam hammer: a brass ram-head between two steel faces, its piston rods, a
##                      gauge, a copper pipe down the haft. Held as a mace (along +Y).
##   armada_bellringer  a bell-founder's wrench: steel jaws on a long haft, a brass adjusting screw, a
##                      little bell on a ring at its throat. Held as the bell hammer was (along +Y).

const BRASS := Color(0.84, 0.62, 0.26)
const BRASS_DARK := Color(0.52, 0.37, 0.16)
const COPPER := Color(0.74, 0.41, 0.22)
const STEEL := Color(0.68, 0.7, 0.75)
const DARK_STEEL := Color(0.24, 0.25, 0.29)
const WOOD := Color(0.3, 0.18, 0.1)
const LEATHER := Color(0.36, 0.22, 0.12)
## What each soldier held before, whose way of holding the new arm keeps (WeaponDefs.hand_rotation).
const HELD_AS := {"armada_musketeer": "musket", "armada_halberdier": "spear", "steam_grenadier": "mace", "armada_bellringer": "bell_hammer"}

static var _meshes := {}


static func mesh(kind: String) -> Mesh:
	if not _meshes.has(kind):
		match kind:
			"armada_musketeer": _meshes[kind] = _steam_rifle()
			"armada_halberdier": _meshes[kind] = _piston_halberd()
			"steam_grenadier": _meshes[kind] = _steam_hammer()
			_: _meshes[kind] = _founders_wrench()
	return _meshes[kind]


## A flat disc facing along `normal`: a gauge's face, a gear, a lens.
static func _disc(l: LowPoly, at: Vector3, normal: Vector3, r: float, thick: float, col: Color, sides := 10) -> void:
	l.prism(at - normal * thick * 0.5, at + normal * thick * 0.5, r, r, sides, col)


static func _steam_rifle() -> Mesh:
	var l := LowPoly.new()
	# The stock and the grip.
	l.box(Vector3(0, -0.03, 0.24), Vector3(0.08, 0.15, 0.42), WOOD)
	l.box(Vector3(0, -0.1, 0.05), Vector3(0.07, 0.16, 0.08), WOOD.darkened(0.2), Vector3(-20, 0, 0))
	l.box(Vector3(0, -0.02, 0.45), Vector3(0.09, 0.17, 0.04), BRASS_DARK)
	# The receiver, in brass, and the barrel.
	l.box(Vector3(0, 0.02, -0.06), Vector3(0.11, 0.13, 0.24), BRASS)
	l.prism(Vector3(0, 0.05, -0.17), Vector3(0, 0.05, -1.18), 0.032, 0.03, 8, DARK_STEEL)
	for k in 4:
		var z := -0.42 - k * 0.14
		l.prism(Vector3(0, 0.05, z), Vector3(0, 0.05, z - 0.05), 0.058, 0.058, 8, COPPER)
	l.prism(Vector3(0, 0.05, -1.16), Vector3(0, 0.05, -1.26), 0.048, 0.05, 8, BRASS)
	# The pressure chamber under the barrel, its valve, and a gauge on the side.
	l.prism(Vector3(0, -0.05, -0.18), Vector3(0, -0.05, -0.62), 0.058, 0.058, 8, BRASS)
	l.prism(Vector3(0, -0.05, -0.62), Vector3(0, -0.05, -0.68), 0.058, 0.03, 8, BRASS_DARK)
	l.prism(Vector3(0, -0.12, -0.3), Vector3(0, -0.17, -0.3), 0.02, 0.02, 6, DARK_STEEL)
	_disc(l, Vector3(0, -0.18, -0.3), Vector3.UP, 0.04, 0.015, COPPER, 8)
	_disc(l, Vector3(0.062, 0.03, -0.08), Vector3.RIGHT, 0.045, 0.02, BRASS_DARK, 10)
	_disc(l, Vector3(0.074, 0.03, -0.08), Vector3.RIGHT, 0.035, 0.008, Color(0.93, 0.88, 0.72), 10)
	# The scope.
	l.box(Vector3(0, 0.11, -0.1), Vector3(0.03, 0.05, 0.04), DARK_STEEL)
	l.prism(Vector3(0, 0.15, -0.0), Vector3(0, 0.15, -0.36), 0.026, 0.026, 8, BRASS)
	l.prism(Vector3(0, 0.15, -0.36), Vector3(0, 0.15, -0.4), 0.034, 0.034, 8, BRASS_DARK)
	return l.commit()


static func _piston_halberd() -> Mesh:
	var l := LowPoly.new()
	l.prism(Vector3(0, 0, 0.5), Vector3(0, 0, -1.56), 0.02, 0.02, 6, DARK_STEEL)
	for z: float in [0.42, 0.0, -0.4]:
		l.prism(Vector3(0, 0, z), Vector3(0, 0, z - 0.06), 0.03, 0.03, 6, BRASS)
	l.prism(Vector3(0, 0, 0.5), Vector3(0, 0, 0.56), 0.03, 0.0, 6, BRASS_DARK)
	# The piston: a copper cylinder along the haft, its rod into the blade's root.
	l.prism(Vector3(0, 0.05, -0.98), Vector3(0, 0.05, -1.36), 0.042, 0.042, 8, COPPER)
	l.prism(Vector3(0, 0.05, -1.36), Vector3(0, 0.05, -1.4), 0.046, 0.046, 8, BRASS)
	l.prism(Vector3(0, 0.05, -1.4), Vector3(0, 0.08, -1.56), 0.016, 0.016, 6, STEEL)
	# The head: a gear at the socket, the axe blade on one side, a hook behind, the spike on top.
	_disc(l, Vector3(0, 0, -1.58), Vector3.RIGHT, 0.1, 0.04, BRASS, 10)
	for k in 8:
		var a := TAU * k / 8.0
		l.box(Vector3(0, sin(a) * 0.11, -1.58 + cos(a) * 0.11), Vector3(0.04, 0.035, 0.035), BRASS_DARK)
	l.box(Vector3(0, 0.2, -1.62), Vector3(0.025, 0.22, 0.3), STEEL)
	l.box(Vector3(0, 0.33, -1.62), Vector3(0.022, 0.06, 0.36), STEEL.lightened(0.15))
	l.prism(Vector3(0, -0.06, -1.6), Vector3(0, -0.24, -1.54), 0.03, 0.0, 4, DARK_STEEL)
	l.prism(Vector3(0, 0, -1.64), Vector3(0, 0, -1.98), 0.035, 0.0, 4, STEEL)
	return l.commit()


static func _steam_hammer() -> Mesh:
	var l := LowPoly.new()
	l.prism(Vector3(0, -0.22, 0), Vector3(0, 0.52, 0), 0.024, 0.024, 6, DARK_STEEL)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.04, 0), 0.032, 0.032, 6, LEATHER)
	l.prism(Vector3(0, -0.22, 0), Vector3(0, -0.27, 0), 0.04, 0.0, 6, BRASS)
	# The copper pipe up the haft to the ram.
	l.prism(Vector3(0, 0.05, 0.045), Vector3(0, 0.52, 0.06), 0.014, 0.014, 5, COPPER)
	# The ram: a brass cylinder across, steel faces, piston rods over it, a gauge on the front.
	l.prism(Vector3(-0.2, 0.62, 0), Vector3(0.2, 0.62, 0), 0.1, 0.1, 10, BRASS)
	for sx: float in [-1.0, 1.0]:
		l.prism(Vector3(sx * 0.2, 0.62, 0), Vector3(sx * 0.27, 0.62, 0), 0.12, 0.13, 10, DARK_STEEL)
		l.prism(Vector3(sx * 0.1, 0.62, 0), Vector3(sx * 0.12, 0.62, 0), 0.112, 0.112, 10, COPPER)
	for sx: float in [-0.08, 0.08]:
		l.prism(Vector3(sx, 0.7, -0.04), Vector3(sx, 0.82, -0.04), 0.018, 0.018, 6, STEEL)
	l.box(Vector3(0, 0.83, -0.04), Vector3(0.22, 0.03, 0.04), STEEL)
	_disc(l, Vector3(0, 0.63, 0.1), Vector3.BACK, 0.05, 0.02, BRASS_DARK, 10)
	_disc(l, Vector3(0, 0.63, 0.112), Vector3.BACK, 0.04, 0.008, Color(0.93, 0.88, 0.72), 10)
	return l.commit()


static func _founders_wrench() -> Mesh:
	var l := LowPoly.new()
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.5, 0), 0.022, 0.022, 6, STEEL)
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.02, 0), 0.03, 0.03, 6, LEATHER)
	# The jaws: a fixed jaw and a sliding one, the adjusting screw between.
	l.box(Vector3(0, 0.54, 0), Vector3(0.16, 0.08, 0.05), STEEL)
	l.box(Vector3(0.07, 0.63, 0), Vector3(0.04, 0.16, 0.05), STEEL)
	l.box(Vector3(-0.05, 0.6, 0), Vector3(0.04, 0.1, 0.05), STEEL.darkened(0.15))
	l.prism(Vector3(-0.08, 0.49, 0), Vector3(0.06, 0.49, 0), 0.022, 0.022, 8, BRASS)
	# A little bell on a ring at its throat.
	l.prism(Vector3(0, 0.44, 0.03), Vector3(0, 0.44, 0.05), 0.03, 0.03, 8, BRASS_DARK)
	l.prism(Vector3(0, 0.42, 0.06), Vector3(0, 0.33, 0.06), 0.02, 0.045, 8, BRASS)
	return l.commit()
