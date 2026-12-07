class_name SowModels
## Selvaria's wild swine, on rigs of their own, moved through MesenllaModels:
##   bristle_sow  a great wild sow: high, heavy shoulders sloping to narrower hams, a grizzled coat caked
##                with mud along the flanks, a sagging belly, a long wedge of a snout with a pale disc of
##                a nose and two short tusks, floppy ears, a thin tail, and down her spine a ridge of
##                long bristles that lies flat while she is calm.
##                Grazing ("" standing): snout down, rooting, ears flicking. Bristling ("m_paw"): the ridge
##                stands up, head low, ears pinned, a forefoot pawing the ground, grunting (her warning,
##                and with a marked line in front of her, her charge's tell). Charging ("m_charge"):
##                flat-out gallop, ridge up, head low. Dazed ("m_stag"): head shaking, legs splayed.
##                Her death: her forelegs buckle, she goes down onto her side, one last heave, and she
##                sinks into the leaves.
##   tuskling     a wild piglet, striped lengthways cream and brown, big-eared, quick on little legs, tail
##                going. Rooting ("m_boar"): snout down and shoving, rump up, earth flying. Nipping
##                ("m_bite"): a quick lunge and snap. Its death: it flops onto its side, kicks, and sinks.

const KINDS := ["bristle_sow", "tuskling"]
const SOW_DEATH := 3.4
const PIGLET_DEATH := 2.0
const COAT := Color(0.3, 0.25, 0.2)
const COAT_DARK := Color(0.16, 0.13, 0.1)
const GRIZZLE := Color(0.55, 0.5, 0.42)
const MUD := Color(0.24, 0.17, 0.1)
const BELLY := Color(0.42, 0.33, 0.28)
const TEAT := Color(0.56, 0.42, 0.38)
const NOSE := Color(0.44, 0.32, 0.3)
const TUSK := Color(0.9, 0.84, 0.66)
const HOOF := Color(0.12, 0.1, 0.08)
const EYE := Color(1.0, 0.62, 0.3)
const STRIPE := Color(0.82, 0.72, 0.52)
const PIGLET := Color(0.48, 0.34, 0.2)
## Each kind's measure: how high its back is, how long its body, how far apart its legs stand.
const SOW := {"back": 0.7, "long": 0.95, "wide": 0.27, "leg": 0.3, "shin": 0.27}
const PIG := {"back": 0.26, "long": 0.3, "wide": 0.09, "leg": 0.12, "shin": 0.11}


static func _pivot(parent: Node3D, label: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = at
	node.set_meta("rest", node.transform)
	parent.add_child(node)
	return node


static func _mesh(parent: Node3D, geometry: LowPoly, look: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = geometry.commit()
	if look:
		node.material_override = look
	parent.add_child(node)
	return node


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var rig := _pivot(root, "Rig", Vector3.ZERO)
	if id == "bristle_sow":
		_sow(rig)
	else:
		_piglet(rig)
	return root


## A leg on its two joints: the upper part, the knee, the shin and the hoof; `m` the kind's measure.
static func _leg(body: Node3D, label: String, at: Vector3, m: Dictionary, thick: float, coat: Color) -> void:
	var leg := _pivot(body, label, at)
	var upper := LowPoly.new()
	# A heavy thigh or shoulder where it meets the body, tapering down to the knee.
	upper.ovoid(Vector3(0, -float(m["leg"]) * 0.2, 0), Vector3(thick * 1.9, float(m["leg"]) * 0.5, thick * 2.2), coat, coat.darkened(0.2), 3, 7)
	upper.prism(Vector3(0, 0.0, 0), Vector3(0, -float(m["leg"]), 0), thick * 1.4, thick * 0.95, 6, coat)
	_mesh(leg, upper)
	var knee := _pivot(leg, "Knee", Vector3(0, -float(m["leg"]), 0))
	var shin := LowPoly.new()
	shin.prism(Vector3.ZERO, Vector3(0, -float(m["shin"]), 0.01), thick * 0.9, thick * 0.7, 6, coat.darkened(0.15))
	# The cloven hoof: two toes, dark.
	for sx: float in [-1.0, 1.0]:
		shin.ovoid(Vector3(sx * thick * 0.35, -float(m["shin"]) - thick * 0.15, thick * 0.35), Vector3(thick * 0.45, thick * 0.5, thick * 0.8), HOOF, HOOF, 2, 5)
	_mesh(knee, shin)


static func _sow(rig: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4417
	var m := SOW
	var body := _pivot(rig, "Body", Vector3(0, float(m["back"]), 0))
	var b := LowPoly.new()
	# The barrel, the high heavy shoulders over the forelegs, the narrower hams behind.
	b.ovoid(Vector3(0, 0.0, -0.05), Vector3(0.42, 0.42, 0.9), COAT, BELLY, 6, 14)
	b.ovoid(Vector3(0, 0.12, 0.42), Vector3(0.47, 0.5, 0.5), COAT, COAT_DARK, 5, 12)
	b.ovoid(Vector3(0, 0.02, -0.55), Vector3(0.38, 0.38, 0.42), COAT, COAT_DARK, 5, 12)
	# The sagging belly, and two rows of teats along it.
	b.ovoid(Vector3(0, -0.28, -0.1), Vector3(0.34, 0.2, 0.6), BELLY, BELLY.darkened(0.2), 4, 10)
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			b.ovoid(Vector3(sx * 0.12, -0.46, -0.45 + k * 0.2), Vector3(0.035, 0.04, 0.035), TEAT, TEAT.darkened(0.2), 2, 5)
	# Grizzled tips through the coat, and dried mud caked along the flanks and legs.
	for k in 46:
		var a := r.randf_range(-1.2, 1.2) + (PI if r.randf() < 0.5 else 0.0)
		var z := r.randf_range(-0.9, 0.8)
		var at := Vector3(sin(a) * 0.43, cos(a) * 0.42 + 0.06, z)
		b.prism(at, at + Vector3(sin(a) * 0.06, 0.05, -0.08), 0.03, 0.0, 3, GRIZZLE.darkened(r.randf_range(0.0, 0.25)))
	for k in 9:
		var sx := 1.0 if k % 2 else -1.0
		b.ovoid(Vector3(sx * 0.37, r.randf_range(-0.32, -0.1), r.randf_range(-0.7, 0.6)), Vector3(0.08, r.randf_range(0.08, 0.14), r.randf_range(0.12, 0.22)), MUD, MUD.darkened(0.3), 2, 6)
	_mesh(body, b)
	# The ridge of bristles down her spine, in segments that lie back flat and stand up when she bristles.
	for k in 7:
		var z := 0.72 - k * 0.22
		var seg := _pivot(body, "Ridge%d" % k, Vector3(0, 0.5 + 0.12 * (1.0 - absf(z - 0.3)), z))
		var s := LowPoly.new()
		for j in 4:
			var x := (j - 1.5) * 0.045
			var tall := 0.24 - absf(k - 2.0) * 0.022 + r.randf_range(-0.03, 0.03)
			s.prism(Vector3(x, -0.04, j * 0.03 - 0.05), Vector3(x * 1.4, tall, j * 0.03 - 0.08), 0.03, 0.004, 3, COAT_DARK if j % 2 else GRIZZLE)
		_mesh(seg, s)
		seg.rotation.x = -1.25 # (lying back, while she is calm)
		seg.set_meta("rest", seg.transform)
	# Her head on its neck: the wedge of a skull, the long snout, the nose disc, the tusks, the ears.
	var neck := _pivot(body, "Neck", Vector3(0, 0.12, 0.85))
	var head := _pivot(neck, "Head", Vector3(0, 0.0, 0.1))
	var h := LowPoly.new()
	h.ovoid(Vector3(0, 0.02, 0.08), Vector3(0.26, 0.3, 0.3), COAT, COAT_DARK, 5, 10)
	h.prism(Vector3(0, -0.04, 0.25), Vector3(0, -0.2, 0.72), 0.2, 0.11, 8, COAT)
	h.ovoid(Vector3(0, -0.21, 0.74), Vector3(0.115, 0.1, 0.04), NOSE, NOSE.darkened(0.3), 3, 8)
	for sx: float in [-1.0, 1.0]:
		h.ovoid(Vector3(sx * 0.04, -0.21, 0.775), Vector3(0.025, 0.035, 0.01), COAT_DARK, COAT_DARK, 2, 5) # nostrils
		h.prism(Vector3(sx * 0.1, -0.21, 0.52), Vector3(sx * 0.17, -0.08, 0.58), 0.026, 0.006, 4, TUSK) # tusks
		h.ovoid(Vector3(sx * 0.17, 0.08, 0.26), Vector3(0.035, 0.03, 0.03), COAT_DARK, COAT_DARK, 2, 5) # eye-sockets
		h.prism(Vector3(sx * 0.12, -0.24, 0.3), Vector3(sx * 0.1, -0.26, 0.62), 0.05, 0.03, 4, COAT_DARK) # the lip line
	# A beard of grizzled bristle under the jaw, and a tuft on the crown.
	for k in 6:
		h.prism(Vector3((k - 2.5) * 0.06, -0.22, 0.16), Vector3((k - 2.5) * 0.08, -0.38, 0.12), 0.03, 0.0, 3, GRIZZLE)
	_mesh(head, h)
	var eyes := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		eyes.ovoid(Vector3(sx * 0.19, 0.08, 0.28), Vector3(0.022, 0.018, 0.015), EYE, EYE, 2, 5)
	var glints := _mesh(head, eyes, MesenllaModels.glow_material())
	glints.name = "Eyes"
	glints.set_meta("no_flash", true)
	for sx: float in [-1.0, 1.0]:
		var ear := _pivot(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(sx * 0.17, 0.24, 0.0))
		var e := LowPoly.new()
		e.turned_box(Vector3(sx * 0.08, 0.04, 0.1), Vector3(0.16, 0.03, 0.24), COAT_DARK, Basis(Vector3.FORWARD, sx * 0.5))
		e.turned_box(Vector3(sx * 0.08, 0.055, 0.1), Vector3(0.11, 0.01, 0.17), BELLY, Basis(Vector3.FORWARD, sx * 0.5))
		_mesh(ear, e)
		ear.rotation = Vector3(0.6, 0.0, sx * 0.3)
		ear.set_meta("rest", ear.transform)
	# The thin tail, with its tuft.
	var tail := _pivot(body, "Tail", Vector3(0, 0.18, -0.95))
	var t := LowPoly.new()
	t.prism(Vector3.ZERO, Vector3(0, -0.3, -0.05), 0.025, 0.015, 4, COAT)
	t.prism(Vector3(0, -0.28, -0.05), Vector3(0, -0.4, -0.07), 0.04, 0.0, 4, COAT_DARK)
	_mesh(tail, t)
	for front: bool in [true, false]:
		for sx: float in [-1.0, 1.0]:
			var at := Vector3(sx * float(m["wide"]), -0.08, 0.5 if front else -0.58)
			_leg(body, "Leg%s%s" % ["F" if front else "B", "L" if sx < 0 else "R"], at, m, 0.085, COAT)


static func _piglet(rig: Node3D) -> void:
	var m := PIG
	var body := _pivot(rig, "Body", Vector3(0, float(m["back"]), 0))
	var b := LowPoly.new()
	b.ovoid(Vector3(0, 0.0, 0.0), Vector3(0.13, 0.13, 0.3), PIGLET, PIGLET.darkened(0.15), 5, 12)
	b.ovoid(Vector3(0, -0.04, 0.0), Vector3(0.11, 0.1, 0.25), STRIPE.darkened(0.25), STRIPE.darkened(0.35), 3, 8)
	# Its stripes, lengthways down its back and sides, cream between brown, following its curve.
	for sx: float in [-1.0, 1.0]:
		for j in 3:
			var a := sx * (0.32 + j * 0.44)
			for k in 7:
				var z0 := -0.21 + k * 0.07
				var ring := sqrt(maxf(0.0, 1.0 - pow(z0 / 0.3, 2)))
				var at := Vector3(sin(a) * 0.124 * ring, cos(a) * 0.124 * ring, z0)
				b.ovoid(at, Vector3(0.024, 0.01, 0.05), STRIPE, STRIPE.darkened(0.1), 2, 6, Basis(Vector3.FORWARD, -a))
	_mesh(body, b)
	var neck := _pivot(body, "Neck", Vector3(0, 0.03, 0.26))
	var head := _pivot(neck, "Head", Vector3(0, 0.0, 0.03))
	var h := LowPoly.new()
	h.ovoid(Vector3(0, 0.0, 0.04), Vector3(0.09, 0.1, 0.1), PIGLET, PIGLET.darkened(0.15), 4, 8)
	h.prism(Vector3(0, -0.02, 0.1), Vector3(0, -0.06, 0.23), 0.06, 0.04, 6, PIGLET)
	h.ovoid(Vector3(0, -0.06, 0.235), Vector3(0.04, 0.035, 0.015), NOSE.lightened(0.1), NOSE, 2, 6)
	for sx: float in [-1.0, 1.0]:
		h.ovoid(Vector3(sx * 0.06, 0.03, 0.1), Vector3(0.015, 0.015, 0.01), COAT_DARK, COAT_DARK, 2, 4)
		h.turned_box(Vector3(sx * 0.05, -0.0, 0.05), Vector3(0.02, 0.06, 0.12), STRIPE, Basis.IDENTITY) # a stripe to the eye
	_mesh(head, h)
	for sx: float in [-1.0, 1.0]:
		var ear := _pivot(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(sx * 0.06, 0.08, 0.0))
		var e := LowPoly.new()
		e.turned_box(Vector3(sx * 0.035, 0.03, 0.0), Vector3(0.07, 0.09, 0.015), PIGLET.darkened(0.2), Basis(Vector3.FORWARD, sx * 0.5))
		_mesh(ear, e)
	var tail := _pivot(body, "Tail", Vector3(0, 0.05, -0.3))
	var t := LowPoly.new()
	t.prism(Vector3.ZERO, Vector3(0, -0.06, -0.08), 0.012, 0.006, 4, PIGLET.darkened(0.2))
	_mesh(tail, t)
	# Earth thrown up as it roots (animate).
	var dirt := CPUParticles3D.new()
	dirt.name = "Dirt"
	dirt.amount = 10
	dirt.lifetime = 0.7
	dirt.emitting = false
	dirt.position = Vector3(0, 0.03, 0.55)
	dirt.direction = Vector3(0, 1, -0.6)
	dirt.spread = 35.0
	dirt.gravity = Vector3(0, -9.0, 0)
	dirt.initial_velocity_min = 1.4
	dirt.initial_velocity_max = 2.6
	dirt.scale_amount_min = 0.5
	dirt.scale_amount_max = 1.0
	var clod := BoxMesh.new()
	clod.size = Vector3.ONE * 0.04
	var clod_look := StandardMaterial3D.new()
	clod_look.albedo_color = MUD
	clod.material = clod_look
	dirt.mesh = clod
	rig.add_child(dirt)
	for front: bool in [true, false]:
		for sx: float in [-1.0, 1.0]:
			var at := Vector3(sx * float(m["wide"]), -0.04, 0.17 if front else -0.18)
			_leg(body, "Leg%s%s" % ["F" if front else "B", "L" if sx < 0 else "R"], at, m, 0.024, PIGLET.darkened(0.25))


## The legs at a trot: diagonal pairs together (`stride` in radians); `reach` how far they swing.
static func _trot(body: Node3D, stride: float, reach: float) -> void:
	for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		var leg := body.get_node(leg_name) as Node3D
		var knee := leg.get_node("Knee") as Node3D
		var pair := 0.0 if leg_name in ["LegFL", "LegBR"] else PI
		var s := sin(stride + pair)
		leg.rotation = Vector3(s * reach, 0.0, 0.0)
		var lift := maxf(0.0, cos(stride + pair))
		knee.rotation = Vector3((-0.9 if leg_name.begins_with("LegF") else 0.9) * lift * minf(1.0, reach * 2.0), 0.0, 0.0)


static func animate(z: Zombie, root: Node3D, delta: float, moving: float, clock: float, act: float) -> void:
	if z.model_id == "bristle_sow":
		_animate_sow(z, root, delta, moving, clock, act)
	else:
		_animate_piglet(z, root, delta, moving, clock, act)


static func _animate_sow(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var head := neck.get_node("Head") as Node3D
	var state := z._current_anim
	var run := clampf(moving / 9.0, 0.0, 1.0)
	if state == "m_charge":
		run = 1.0
	var walking := moving > 0.25 or state == "m_charge"
	var stride := clock * lerpf(5.0, 13.0, run)
	_trot(body, stride, (lerpf(0.3, 0.75, run)) if walking else 0.0)
	body.position = Vector3(0, float(SOW["back"]) + (absf(sin(stride)) * 0.06 * run if walking else 0.0), 0)
	body.rotation = Vector3(sin(stride * 2.0) * 0.03 * run, 0.0, sin(stride) * 0.04 * (1.0 - run) * float(walking))
	var ridge := 0.0 # 0 lying back, 1 standing up
	var low := 0.0 # how low her head is
	var snuffle := 0.0
	var pin := 0.0 # ears pinned back
	match state:
		"m_paw":
			# Bristling: the ridge up, head low, ears back, a forefoot pawing at the ground, grunting.
			ridge = smoothstep(0.0, 0.35, act)
			low = 0.35
			pin = 1.0
			var paw := fmod(clock * 2.6, 1.0)
			var fr := body.get_node("LegFR") as Node3D
			fr.rotation = Vector3(lerpf(0.5, -0.45, paw / 0.4) if paw < 0.4 else lerpf(-0.45, 0.5, (paw - 0.4) / 0.6), 0.0, 0.0)
			(fr.get_node("Knee") as Node3D).rotation = Vector3(-0.9 * sin(PI * minf(1.0, paw / 0.4)), 0.0, 0.0)
			body.rotation = Vector3(0.08 + sin(clock * 22.0) * 0.012, 0.0, 0.0) # nose down, a shudder through her
		"m_charge":
			ridge = 1.0
			low = 0.5
			pin = 1.0
		"m_stag":
			# Dazed: head shaking, legs splayed.
			ridge = 0.3
			low = 0.2
			head.rotation = Vector3(0.2, sin(clock * 14.0) * 0.4 * (1.0 - minf(1.0, act * 0.6)), sin(clock * 9.0) * 0.2)
			for leg_name: String in ["LegFL", "LegFR"]:
				(body.get_node(leg_name) as Node3D).rotation = Vector3(-0.3, 0.0, 0.25 if leg_name == "LegFL" else -0.25)
		_:
			if not walking:
				# Grazing: snout down in the leaves, rooting, ears flicking.
				low = 0.75
				snuffle = 1.0
	neck.rotation = Vector3(low * 0.6 + snuffle * sin(clock * 5.0) * 0.08, sin(clock * 0.7) * 0.2 * snuffle, 0.0)
	if state != "m_stag":
		head.rotation = Vector3(low * 0.25 + snuffle * sin(clock * 9.0 + 1.0) * 0.1, snuffle * sin(clock * 3.1) * 0.15, 0.0)
	for k in 7:
		var seg := body.get_node("Ridge%d" % k) as Node3D
		seg.rotation = Vector3(lerpf(-1.25, -0.05 + sin(clock * 6.0 + k) * 0.06, ridge), 0.0, 0.0)
	for sx: float in [-1.0, 1.0]:
		var ear := head.get_node("Ear" + ("L" if sx < 0 else "R")) as Node3D
		var flick := maxf(0.0, sin(clock * 1.7 + sx * 2.0) - 0.9) * 8.0 * (1.0 - pin)
		ear.rotation = Vector3(lerpf(0.6, -0.5, pin) + flick * 0.3, 0.0, sx * lerpf(0.3, 0.7, pin))
	(body.get_node("Tail") as Node3D).rotation = Vector3(0.3 + 0.4 * ridge, sin(clock * (8.0 if walking else 2.0)) * 0.3, 0.0)


static func _animate_piglet(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var head := neck.get_node("Head") as Node3D
	var state := z._current_anim
	var run := clampf(moving / 6.0, 0.0, 1.0)
	var walking := moving > 0.2
	var stride := clock * lerpf(9.0, 20.0, run)
	_trot(body, stride, lerpf(0.4, 0.8, run) if walking else 0.0)
	body.position = Vector3(0, float(PIG["back"]) + (absf(sin(stride)) * 0.03 if walking else 0.0), 0)
	body.rotation = Vector3.ZERO
	neck.rotation = Vector3(0.1 + sin(clock * 2.0) * 0.05, sin(clock * 1.3) * 0.2, 0.0)
	head.rotation = Vector3.ZERO
	var rooting := state == "m_boar"
	(rig.get_node("Dirt") as CPUParticles3D).emitting = rooting
	match state:
		"m_boar":
			# Rooting: snout down and shoving, rump up and wiggling.
			body.rotation = Vector3(0.35, 0.0, sin(clock * 11.0) * 0.08)
			body.position.y = float(PIG["back"]) - 0.03
			neck.rotation = Vector3(0.6 + sin(clock * 16.0) * 0.18, sin(clock * 7.0) * 0.2, 0.0)
			for leg_name: String in ["LegBL", "LegBR"]:
				(body.get_node(leg_name) as Node3D).rotation = Vector3(-0.35, 0.0, 0.0)
		"m_bite":
			var snap := sin(PI * clampf(act / 0.35, 0.0, 1.0))
			neck.rotation = Vector3(-0.3 * snap, 0.0, 0.0)
			body.position.z = 0.08 * snap
	for sx: float in [-1.0, 1.0]:
		var ear := head.get_node("Ear" + ("L" if sx < 0 else "R")) as Node3D
		ear.rotation = Vector3(0.2 + sin(clock * 9.0 + sx) * 0.15 * (1.0 + run), 0.0, sx * 0.2)
	(body.get_node("Tail") as Node3D).rotation = Vector3(0.0, sin(clock * 24.0) * 0.6, 0.0)


static func death_time(id: String) -> float:
	return SOW_DEATH if id == "bristle_sow" else PIGLET_DEATH


static func begin_death(_z: Zombie, root: Node3D) -> void:
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("rest"):
			(n as Node3D).transform = n.get_meta("rest")
	var dirt := root.get_node_or_null("Rig/Dirt") as CPUParticles3D
	if dirt:
		dirt.emitting = false


## Her death (or its), `t` seconds in: down onto the side, a last heave or kick, and into the leaves.
static func fall(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var sow := z.model_id == "bristle_sow"
	var m: Dictionary = SOW if sow else PIG
	var total := SOW_DEATH if sow else PIGLET_DEATH
	var side := float(root.get_meta("fall_side", 1.0 if randf() < 0.5 else -1.0))
	root.set_meta("fall_side", side)
	# The forelegs buckle first (the sow), then over onto the side.
	var buckle := smoothstep(0.0, 0.5, t) if sow else 1.0
	var over := smoothstep(0.35 if sow else 0.0, 1.1 if sow else 0.35, t)
	for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		var leg := body.get_node(leg_name) as Node3D
		var front := leg_name.begins_with("LegF")
		var kick := sin(t * 18.0) * 0.35 * (1.0 - smoothstep(0.4, 1.0 if sow else 0.9, t)) * float(not sow or t > 1.0) * float(t < 1.6)
		leg.rotation = Vector3((0.9 * buckle if front else 0.0) * (1.0 - over) + (0.25 if front else -0.25) * over + kick, 0.0, 0.0)
		(leg.get_node("Knee") as Node3D).rotation = Vector3((-1.6 * buckle if front else 0.0) * (1.0 - over), 0.0, 0.0)
	var back := float(m["back"])
	var sink := smoothstep(total - (1.0 if sow else 0.6), total, t)
	body.position = Vector3(side * back * 0.15 * over, lerpf(back, back * 0.55, maxf(buckle * 0.5, over)) - back * 0.7 * sink, 0.0)
	body.rotation = Vector3(-0.25 * buckle * (1.0 - over), 0.0, side * PI * 0.47 * over)
	neck.rotation = Vector3(-0.2 * over, 0.0, 0.0)
	if sow:
		# One last heave of her flank, then still.
		var heave := sin(PI * clampf((t - 1.3) / 0.7, 0.0, 1.0)) * 0.05
		body.scale = Vector3(1.0 + heave, 1.0 + heave, 1.0)
		for k in 7:
			(body.get_node("Ridge%d" % k) as Node3D).rotation = Vector3(-1.25, 0.0, 0.0)
		var eyes := body.get_node_or_null("Neck/Head/Eyes") as Node3D
		if eyes:
			eyes.visible = t < 1.8
	rig.visible = sink < 0.98
