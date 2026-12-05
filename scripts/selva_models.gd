class_name SelvaModels
extends RefCounted
## Selvaria's creatures that are not people, built on rigs of their own and moved through MesenllaModels.
##   springbough  a creature of three bent saplings grown from one knot of root and bound with cord, the
##                spring-pole snare it grew from. Set, it lies bent to the ground beside a trail, its
##                noose of pale cord laid on the path at the saplings' tips ("" in Zombie._current_anim).
##                Sprung ("m_spring"), the saplings whip upright, overshoot and settle, the noose hanging
##                from their tips. Lashing ("m_swipe"), they draw back, then whip round. Setting itself
##                again ("m_reset"), they bend slowly back down to the ground.
##                Its death: the saplings split at the knot and fall apart to either side, the cord
##                goes slack, and the knot sinks into the leaves.

const KINDS := ["springbough"]
const DEATH_TIMES := {"springbough": 2.4}
const BARK := Color(0.38, 0.3, 0.22)
const BARK_DARK := Color(0.22, 0.17, 0.12)
const GREEN_WOOD := Color(0.5, 0.48, 0.3)
const MOSS := Color(0.26, 0.38, 0.16)
const LEAF := Color(0.24, 0.38, 0.14)
const LEAF_DRY := Color(0.48, 0.36, 0.16)
const CORD := Color(0.9, 0.85, 0.68)
const SAPLINGS := 3
const SEGMENTS := 4
const SEGMENT := 0.75 # each sapling is SEGMENTS of these, from the knot to its tip
## How each segment bends, set and sprung (radians towards the trail, +Z). Set, they add up to lying
## along the ground; sprung, the tips lean out over the trail a little, so the noose hangs in front.
const SET_BEND := [0.62, 0.48, 0.3, 0.12]
const SPRUNG_BEND := [0.03, 0.08, 0.14, 0.2]
const SPLAY := [-0.34, 0.0, 0.34] # how each sapling leans out to the side
const SPRING_TIME := 0.35
const RESET_TIME := 1.6
const LASH_COIL := 0.6 # (SelvaMind.LASH_TELL is the coil's whole length)
const LASH_WHIP := 0.22


static func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	node.set_meta("rest", node.transform)
	parent.add_child(node)
	return node


static func _mesh(parent: Node3D, geometry: LowPoly) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geometry.commit()
	parent.add_child(node)
	return node


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var rig := _pivot(root, "Rig", Vector3.ZERO)
	match id:
		"springbough": _springbough(rig)
	return root


static func _springbough(rig: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 31337
	# The knot: a gnarl of root and bark where the saplings grow from, mossed over, roots gripping the ground.
	var knot := LowPoly.new()
	knot.ovoid(Vector3(0, 0.22, 0), Vector3(0.42, 0.3, 0.38), BARK, BARK_DARK, 4, 9)
	knot.ovoid(Vector3(0.05, 0.4, -0.05), Vector3(0.28, 0.14, 0.26), MOSS, MOSS.darkened(0.3), 3, 8)
	for k in 6:
		var a := TAU * k / 6.0 + r.randf_range(-0.2, 0.2)
		var out := Vector3(sin(a), 0, cos(a))
		knot.prism(out * 0.2 + Vector3.UP * 0.18, out * r.randf_range(0.7, 0.95) + Vector3.DOWN * 0.08, 0.09, 0.03, 5, BARK_DARK)
	# Cord bound round the knot, where the snare was first tied.
	for k in 3:
		knot.prism(Vector3(0, 0.3 + k * 0.06, 0), Vector3(0, 0.33 + k * 0.06, 0), 0.4 - k * 0.04, 0.4 - k * 0.04, 10, CORD.darkened(0.15 * k))
	# Dead leaves banked round it, so that set it is one more low heap in the undergrowth.
	for k in 9:
		var a := TAU * k / 9.0 + r.randf()
		FontaFlora.clump(knot, Vector3(sin(a) * r.randf_range(0.4, 0.8), 0.06, cos(a) * r.randf_range(0.4, 0.8)), r.randf_range(0.18, 0.3), 0.35, LEAF_DRY.lerp(LEAF, r.randf() * 0.5), r, 5)
	_mesh(rig, knot)
	for s in SAPLINGS:
		var stem := _pivot(rig, "Sap%d" % s, Vector3((s - 1) * 0.2, 0.42, (s % 2) * 0.06))
		stem.rotation.z = -SPLAY[s]
		var parent := stem
		for k in SEGMENTS:
			var seg := parent if k == 0 else _pivot(parent, "Sap%d_%d" % [s, k], Vector3(0, SEGMENT, 0))
			var l := LowPoly.new()
			var r0 := 0.13 * (1.0 - k * 0.18)
			l.prism(Vector3.ZERO, Vector3(0, SEGMENT + 0.03, 0), r0, r0 * 0.82, 7, GREEN_WOOD.darkened(0.07 * (SEGMENTS - k)))
			# Bark scars, a band of cord where the hunter lashed it, the stubs of lopped twigs.
			l.box(Vector3(r0 * 0.85, SEGMENT * 0.5, 0), Vector3(0.03, 0.14, 0.07), BARK_DARK)
			l.box(Vector3(-r0 * 0.6, SEGMENT * 0.2, r0 * 0.5), Vector3(0.03, 0.1, 0.05), BARK_DARK)
			if k == 1:
				l.prism(Vector3(0, SEGMENT * 0.45, 0), Vector3(0, SEGMENT * 0.53, 0), r0 * 1.12, r0 * 1.12, 8, CORD.darkened(0.1))
			if k >= 1:
				for q in 2:
					var a := r.randf() * TAU
					var from := Vector3(0, SEGMENT * r.randf_range(0.4, 0.8), 0)
					l.prism(from, from + Vector3(sin(a) * 0.32, 0.18, cos(a) * 0.32), 0.03, 0.01, 4, BARK)
			# A crown of leaves along its top half, sprays out to every side.
			if k >= 2:
				for q in 4 if k == 3 else 3:
					var a := TAU * q / 4.0 + r.randf_range(-0.4, 0.4)
					var out := Vector3(sin(a), 0, cos(a)) * r.randf_range(0.14, 0.3)
					FontaFlora.clump(l, out + Vector3.UP * SEGMENT * r.randf_range(0.2, 1.0), r.randf_range(0.26, 0.38), 0.6, LEAF.lerp(LEAF.darkened(0.25), r.randf()).lerp(LEAF_DRY, r.randf() * 0.2), r, 7)
			_mesh(seg, l)
			parent = seg
		_pivot(parent, "Tip%d" % s, Vector3(0, SEGMENT, 0))
	# The noose: cord from the tips to a loop, placed each frame where the tips are (animate).
	var noose := _pivot(rig, "Noose", Vector3.ZERO)
	var cord := LowPoly.new()
	cord.prism(Vector3.ZERO, Vector3(0, -1.0, 0), 0.018, 0.018, 4, CORD)
	var line := _mesh(_pivot(noose, "Cord", Vector3.ZERO), cord)
	line.name = "CordLine"
	var loop := LowPoly.new()
	const AROUND := 14
	for k in AROUND:
		var a0 := TAU * k / AROUND
		var a1 := TAU * (k + 1) / AROUND
		loop.prism(Vector3(cos(a0) * 0.48, 0, sin(a0) * 0.42), Vector3(cos(a1) * 0.48, 0, sin(a1) * 0.42), 0.024, 0.024, 4, CORD)
	loop.box(Vector3(0.48, 0.02, 0), Vector3(0.08, 0.06, 0.08), CORD.darkened(0.25)) # the slip knot
	_mesh(_pivot(noose, "Loop", Vector3.ZERO), loop)


## How far it is sprung: 0 set flat, 1 upright, with the overshoot of green wood let go.
static func _sprung(state: String, act: float, warning: bool, from_state: String) -> float:
	match state:
		"m_spring", "m_swipe":
			if state == "m_swipe" or from_state == "m_swipe":
				return 1.0 # (already upright: a lash, or a lash cut short)
			var k := clampf(act / SPRING_TIME, 0.0, 4.0)
			return 1.0 - exp(-k * 3.2) * cos(k * 5.5)
		"m_reset":
			return 1.0 - smoothstep(0.0, RESET_TIME, act)
	return 0.0 if not warning else 0.04


static func animate(z: Zombie, root: Node3D, _delta: float, _moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var state := z._current_anim
	var up := _sprung(state, act, z.is_warning(), str(root.get_meta("from_state", "")))
	# Lashing: while it warns the saplings coil, twisting back and leaning away, quivering under the
	# strain; then they whip round in a full sweep, out over the ground about it, and spring back.
	var coil := smoothstep(0.0, LASH_COIL, act) if state == "m_swipe" and z.is_warning() else 0.0
	var whip := clampf(act / LASH_WHIP, 0.0, 1.0) if state == "m_swipe" and not z.is_warning() else 1.0
	var sweep := 0.0
	var reach := 0.0
	if state == "m_swipe" and not z.is_warning() and act < LASH_WHIP * 2.0:
		sweep = lerpf(-1.1, 1.6, smoothstep(0.0, 1.0, whip)) * (1.0 - smoothstep(LASH_WHIP, LASH_WHIP * 2.0, act))
		reach = sin(whip * PI)
	var quiver := sin(clock * 47.0) * 0.04 * coil
	var breeze := sin(clock * 1.3) * 0.03
	for s in SAPLINGS:
		var stem := rig.get_node("Sap%d" % s) as Node3D
		stem.rotation.y = -1.1 * coil + sweep + float(s - 1) * 0.12 * reach
		stem.rotation.z = -SPLAY[s] * (1.0 + up * 0.4) * (1.0 - reach * 0.5) + quiver
		for k in SEGMENTS:
			var seg := (stem if k == 0 else stem.find_child("Sap%d_%d" % [s, k], true, false)) as Node3D
			seg.rotation.x = lerpf(SET_BEND[k], SPRUNG_BEND[k], up) - coil * 0.12 + reach * (0.5 if k == 0 else 0.22) + breeze * (k + 1) * (0.3 + up)
	# The noose follows the middle sapling's tip: laid on the ground there when set, hanging when sprung.
	var tip := (rig.find_child("Tip1", true, false) as Node3D).global_position
	var noose := rig.get_node("Noose") as Node3D
	var ground := z.world.ground_at(tip) if z.world else 0.0
	# Set, the loop lies on the path under the tips. Sprung, it swings out to where a snared one's ankles
	# hang (SelvaMind.HANG_AHEAD, HANG_HIGH), the cord running taut from the tips down to it.
	var lift := smoothstep(0.3, 1.0, up)
	var hang := z.position + z.global_basis.z * SelvaMind.HANG_AHEAD
	hang.y = ground + SelvaMind.HANG_HIGH + Avatar.HANG_BODY # their ankle, upside down as everyone else sees them
	var laid := Vector3(tip.x, ground + 0.04, tip.z)
	var loop_at := laid.lerp(hang, lift)
	noose.global_position = loop_at
	noose.global_rotation = Vector3(0.0, z.rotation.y, 0.0)
	(noose.get_node("Loop") as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.32, lift) # pulled tight round an ankle
	var line := noose.get_node("Cord") as Node3D
	var along := tip - loop_at
	line.visible = along.length() > 0.08
	if line.visible:
		# The cord's mesh runs one metre down its own -Y: point that from the tip to the loop.
		var down := -along.normalized()
		var side := down.cross(Vector3.FORWARD if absf(down.z) < 0.9 else Vector3.RIGHT).normalized()
		line.global_transform = Transform3D(Basis(side, -down * along.length(), side.cross(-down)), tip)


static func begin_death(_z: Zombie, root: Node3D) -> void:
	var rig := root.get_node("Rig") as Node3D
	var poses := {}
	for node: Node in rig.find_children("*", "Node3D", true, false):
		if node.has_meta("rest"):
			poses[node.name] = (node as Node3D).rotation
	root.set_meta("fall_pose", poses)


## Its death, `t` seconds in: the knot splits and the saplings crash down flat in a fan, each one
## cracking at its middle as it lands; the cord goes slack; the knot sinks into the leaves.
static func fall(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var pose: Dictionary = root.get_meta("fall_pose", {})
	var crack := smoothstep(0.0, 0.2, t)
	var settle := smoothstep(1.6, DEATH_TIMES["springbough"], t)
	for s in SAPLINGS:
		var stem := rig.get_node("Sap%d" % s) as Node3D
		# Each falls in its own time, a beat after the one before, and bounces once on landing.
		var start := 0.12 + s * 0.14
		var k := clampf((t - start) / 0.55, 0.0, 1.0)
		var drop := k * k
		var bounce := sin(clampf((t - start - 0.55) / 0.3, 0.0, 1.0) * PI) * 0.12 if k >= 1.0 else 0.0
		var from: Vector3 = pose.get(stem.name, stem.rotation)
		var flat := Vector3(1.5 - bounce, (float(s) - 1.0) * 0.75, -SPLAY[s])
		stem.rotation = from.lerp(flat, drop) + Vector3(sin(t * 40.0) * 0.05 * crack * (1.0 - drop), 0, 0)
		for q in range(1, SEGMENTS):
			var seg := stem.find_child("Sap%d_%d" % [s, q], true, false) as Node3D
			var rest: Vector3 = pose.get(seg.name, seg.rotation)
			# Lying on the ground: straight, but broken at the middle, the top half kinked down.
			var lie := Vector3(0.06 if q != 2 else -0.5, 0.0, 0.25 * (1.0 if s != 1 else 0.0) * (q - 1) * 0.3)
			seg.rotation = rest.lerp(lie, drop)
	var noose := rig.get_node("Noose") as Node3D
	noose.global_position.y = lerpf(noose.global_position.y, z.world.ground_at(noose.global_position) + 0.03, smoothstep(0.05, 0.4, t))
	noose.global_rotation = Vector3(0, z.rotation.y, 0)
	(noose.get_node("Cord") as Node3D).visible = false
	rig.position.y = -0.45 * settle
	if t >= 0.1 and not root.has_meta("did_split"):
		root.set_meta("did_split", true)
		z.world.fx_gore(z.position + Vector3.UP * 0.5, LEAF_DRY)
		z.world.fx_gore(z.position + Vector3.UP * 0.4, BARK)
	if t >= 0.7 and not root.has_meta("did_land"):
		root.set_meta("did_land", true)
		z.world.fx_gore(z.position + z.global_basis.z * 2.0 + Vector3.UP * 0.2, LEAF)
