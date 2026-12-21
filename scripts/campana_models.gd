class_name CampanaModels
extends RefCounted
## Campanara's built creatures (docs/CAMPANARA.md), on the rigs of MesenllaModels (parts on pivots,
## facing +Z, animated from Zombie._current_anim, the same on every phone):
##   godsbreaker_ram  the tribes' siege ram: a great log slung on chains under a roof of hides on an
##                    oak frame, its head cast in bronze with the faces of every forgotten god, the gods'
##                    colours daubed on the hides, on four solid wheels; eight warriors of the tribes
##                    heaving at its poles, four a side. As it is hurt its pushers fall one by one
##                    (PUSHERS, by the health it has left); when the last falls it breaks apart.

const KINDS := ["godsbreaker_ram"]
const PUSHERS := 8
const DEATH_TIME := 2.6
const OAK := Color(0.4, 0.27, 0.15)
const OAK_DARK := Color(0.22, 0.14, 0.08)
const HIDE := Color(0.52, 0.4, 0.28)
const HIDE_DARK := Color(0.36, 0.26, 0.17)
const BRONZE := Color(0.62, 0.44, 0.22)
const IRON := Color(0.26, 0.26, 0.28)
const SKIN := Color(0.52, 0.42, 0.34)
const TRIBES := [Color(0.3, 0.42, 0.38), Color(0.5, 0.28, 0.6), Color(0.78, 0.56, 0.22), Color(0.32, 0.44, 0.24)]

static var _meshes := {}


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var l := LowPoly.new()
		build.call(l)
		_meshes[key] = l.commit()
	return _meshes[key]


static func _part(parent: Node3D, mesh: Mesh, at: Vector3, label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.name = label
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func build(_id: String) -> Node3D:
	var root := Node3D.new()
	_part(root, _frame_mesh(), Vector3.ZERO, "Frame")
	# The ram itself, slung on its chains: it swings back and forward as it goes.
	var sling := Node3D.new()
	sling.name = "Sling"
	sling.position = Vector3(0, 2.6, 0)
	root.add_child(sling)
	_part(sling, _log_mesh(), Vector3.ZERO, "Log")
	for side in 2:
		for k in 2:
			var w := _part(root, _wheel_mesh(), Vector3(1.45 if side == 0 else -1.45, 0.75, 2.0 if k == 0 else -2.0), "Wheel%d%d" % [side, k])
			w.set_meta("wheel", true)
	var pusher_mesh := _pusher_mesh()
	for k in PUSHERS:
		var side := 1.0 if k < PUSHERS / 2 else -1.0
		var row := k % (PUSHERS / 2)
		var p := _part(root, pusher_mesh, Vector3(side * 2.15, 0.0, 1.6 - row * 1.3), "Pusher%d" % k)
		p.rotation.y = PI if side < 0.0 else 0.0
		p.set_meta("pusher", k)
		p.set_meta("tribe", k % 4)
	return root


## The frame: the bed on its axles, the A-frame of oak, the hides lashed over it with the gods' colours
## daubed on them, and the poles the pushers heave at.
static func _frame_mesh() -> Mesh:
	return _mesh("ram_frame", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.9, 0), Vector3(2.6, 0.35, 6.4), OAK)
		for z: float in [-2.0, 2.0]:
			l.prism(Vector3(-1.6, 0.75, z), Vector3(1.6, 0.75, z), 0.12, 0.12, 6, IRON)
		for z: float in [-2.8, -0.9, 0.9, 2.8]:
			for sx: float in [-1.0, 1.0]:
				l.prism(Vector3(sx * 1.2, 1.05, z), Vector3(0, 3.6, z), 0.1, 0.09, 5, OAK_DARK)
		l.prism(Vector3(0, 3.6, -3.1), Vector3(0, 3.6, 3.1), 0.12, 0.12, 5, OAK_DARK)
		# The hides, in panels, the tribes' marks on them.
		for k in 4:
			var z0 := -3.2 + k * 1.6
			var z1 := z0 + 1.6
			for sx: float in [-1.0, 1.0]:
				var col := HIDE if (k + int(sx > 0)) % 2 == 0 else HIDE_DARK
				l.gable(Vector3(sx * 1.45, 1.2, z0), Vector3(sx * 1.45, 1.2, z1), Vector3(0, 3.75, z1), col)
				l.gable(Vector3(sx * 1.45, 1.2, z0), Vector3(0, 3.75, z1), Vector3(0, 3.75, z0), col)
				var mark: Color = TRIBES[k]
				var mid := Vector3(sx * 0.8, 2.5, (z0 + z1) * 0.5)
				l.box(mid + Vector3(sx * 0.06, 0, 0), Vector3(0.05, 0.5, 0.5), mark, Vector3(0, 0, -sx * 55.0))
		# The pushers' poles along each side.
		for sx: float in [-1.0, 1.0]:
			l.prism(Vector3(sx * 1.5, 1.15, -2.8), Vector3(sx * 1.85, 1.15, 2.4), 0.06, 0.06, 5, OAK_DARK))


## The ram: a trunk bound in iron bands, its head of bronze with the faces of the gods round it.
static func _log_mesh() -> Mesh:
	return _mesh("ram_log", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.9, -3.4), Vector3(0, -0.9, 3.0), 0.42, 0.38, 8, OAK)
		for k in 5:
			var z := -3.0 + k * 1.4
			l.prism(Vector3(0, -0.9, z - 0.06), Vector3(0, -0.9, z + 0.06), 0.45, 0.45, 8, IRON)
		# The bronze head: a heavy cap and, round it, four faces staring out.
		l.prism(Vector3(0, -0.9, 3.0), Vector3(0, -0.9, 3.9), 0.5, 0.42, 10, BRONZE)
		l.ovoid(Vector3(0, -0.9, 4.0), Vector3(0.42, 0.42, 0.3), BRONZE, BRONZE.darkened(0.3), 4, 10)
		for k in 4:
			var a := TAU * k / 4.0 + PI * 0.25
			var c := Vector3(cos(a) * 0.48, -0.9 + sin(a) * 0.48, 3.4)
			l.ovoid(c, Vector3(0.14, 0.17, 0.1), BRONZE.lightened(0.1), BRONZE.darkened(0.2), 3, 6)
			l.box(c + Vector3(cos(a) * 0.12, sin(a) * 0.12, 0.02), Vector3(0.12, 0.03, 0.04), Color(0.1, 0.08, 0.05))
		# Its chains up to the ridge.
		for z: float in [-2.0, 1.6]:
			l.prism(Vector3(0, -0.5, z), Vector3(0, 0.9, z), 0.04, 0.04, 4, IRON))


static func _wheel_mesh() -> Mesh:
	return _mesh("ram_wheel", func(l: LowPoly) -> void:
		l.prism(Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), 0.75, 0.75, 12, OAK_DARK)
		l.prism(Vector3(-0.16, 0, 0), Vector3(0.16, 0, 0), 0.2, 0.2, 8, IRON)
		for k in 4:
			l.box(Vector3(0, 0, 0), Vector3(0.3, 1.4, 0.1), OAK, Vector3(rad_to_deg(TAU * k / 8.0), 0, 0)))


## A warrior of the tribes heaving at a pole: leaning into it, arms out to it, a tribal cloak.
static func _pusher_mesh() -> Mesh:
	return _mesh("ram_pusher", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.42, 0), Vector3(0.36, 0.84, 0.26), Color(0.22, 0.19, 0.16))
		l.turned_box(Vector3(0, 1.1, 0.15), Vector3(0.5, 0.62, 0.32), Color(0.4, 0.32, 0.24), Basis(Vector3(1, 0, 0), 0.4))
		l.ovoid(Vector3(0, 1.48, 0.38), Vector3(0.15, 0.17, 0.15), SKIN, SKIN.darkened(0.3), 3, 7)
		for sx: float in [-1.0, 1.0]:
			l.prism(Vector3(sx * 0.24, 1.3, 0.25), Vector3(sx * 0.08 - 0.3, 1.15, 0.7), 0.06, 0.05, 5, Color(0.4, 0.32, 0.24))
		l.turned_box(Vector3(0, 1.0, -0.2), Vector3(0.6, 0.8, 0.06), Color(0.3, 0.26, 0.2), Basis(Vector3(1, 0, 0), 0.2)))


## Rolling: its wheels turn with its speed, the ram swings, the pushers heave in time; the fallen ones
## lie where they fell, by the health the Ram has left.
static func animate(z: Zombie, root: Node3D, delta: float, moving: float, clock: float, _act: float) -> void:
	var left := clampf(z.hp / maxf(z.max_hp, 1.0), 0.0, 1.0) if z.is_alive() else 0.0
	var standing := int(ceil(left * PUSHERS))
	for c in root.get_children():
		if c.has_meta("wheel"):
			(c as Node3D).rotation.x += moving * delta / 0.75
		elif c.has_meta("pusher"):
			var k: int = c.get_meta("pusher")
			var up := k < standing
			var heave := sin(clock * 5.0 + k * 0.7)
			(c as Node3D).rotation.x = 0.0 if up else -1.5
			(c as Node3D).position.y = (absf(heave) * 0.06 if moving > 0.1 else 0.0) if up else -0.2
	var sling: Node3D = root.get_node_or_null("Sling")
	if sling:
		var crash := z._current_anim == "m_charge"
		sling.rotation.x = sin(clock * 1.6) * (0.1 if moving > 0.1 else 0.03) + (-0.35 if crash else 0.0)


## Broken: its roof falls in, its wheels go, the log drops.
static func fall(_z: Zombie, root: Node3D, t: float) -> void:
	var k := clampf(t / DEATH_TIME, 0.0, 1.0)
	for c in root.get_children():
		if c.name == "Frame":
			(c as Node3D).rotation.z = k * 0.25
			(c as Node3D).position.y = -k * 0.6
		elif c.has_meta("wheel"):
			(c as Node3D).position.x *= 1.0 + k * 0.01
			(c as Node3D).rotation.z = k * 1.2 * (1.0 if (c as Node3D).position.x > 0.0 else -1.0)
		elif c.name == "Sling":
			(c as Node3D).position.y = 2.6 - k * 1.7
		elif c.has_meta("pusher"):
			(c as Node3D).rotation.x = -1.5
