class_name WildModels
## More of Selvaria's wild things, on rigs of their own, moved through MesenllaModels:
##   bloodtick  a tick the size of a fist: a flat bark-grey body under a hard mottled shield, eight banded
##              legs, a small red head of mouthparts with a barbed beak, two dull red eye-spots; behind
##              the shield a soft belly that swells dark and glossy as it drinks.
##              On its trunk ("m_rise": head down, belly to the bark, legs twitching now and then).
##              Questing ("m_paw"): its forelegs reach out and wave, feeling for whoever passes under.
##              Dropping ("m_dive"): legs flung wide as it falls. Latched ("m_bite"): clamped on a back,
##              legs gripping, its belly pulsing and swelling the longer it drinks. On the ground (""
##              crawling, "m_lunge" climbing back onto someone). Its death: it flips onto its back, legs
##              curling in; a full one bursts. (Every phone sees all of this from the state alone.)

const KINDS := ["bloodtick"]
const TICK_DEATH := 1.6
const SHIELD := Color(0.36, 0.3, 0.24)
const SHIELD_DARK := Color(0.2, 0.16, 0.12)
const BODY := Color(0.48, 0.43, 0.36)
const MOTTLE := Color(0.62, 0.56, 0.46)
const LEG := Color(0.3, 0.24, 0.19)
const BAND := Color(0.66, 0.6, 0.5)
const MOUTH := Color(0.55, 0.22, 0.16)
const GORGED := Color(0.32, 0.14, 0.17)
const EYE := Color(1.0, 0.32, 0.22)
const DRINK_FULL := 30.0 # seconds of drinking until its belly is at its fullest
const UPRIGHT := ["m_rise", "m_paw", "m_bite"] # on a trunk or a back, head down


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


static func build(_id: String) -> Node3D:
	var root := Node3D.new()
	var rig := _pivot(root, "Rig", Vector3.ZERO)
	var body := _pivot(rig, "Body", Vector3(0, 0.1, 0))
	var b := LowPoly.new()
	# The flat body, facing +Z, its back up.
	b.ovoid(Vector3(0, 0, -0.02), Vector3(0.19, 0.07, 0.24), BODY, BODY.darkened(0.35), 4, 12)
	# The hard shield over its front half, mottled pale, its edges ridged.
	b.ovoid(Vector3(0, 0.045, 0.07), Vector3(0.145, 0.04, 0.13), SHIELD, SHIELD_DARK, 3, 12)
	for spot: Vector3 in [Vector3(-0.06, 0.08, 0.1), Vector3(0.06, 0.08, 0.1), Vector3(0, 0.083, 0.03), Vector3(-0.05, 0.076, 0.0), Vector3(0.05, 0.076, 0.0)]:
		b.ovoid(spot, Vector3(0.025, 0.008, 0.02), MOTTLE, MOTTLE.darkened(0.2), 2, 6)
	# The grooves of its back behind the shield, and the scalloped rim (festoons) round its rear.
	for k in 3:
		b.turned_box(Vector3((k - 1) * 0.06, 0.058, -0.1), Vector3(0.012, 0.01, 0.13), SHIELD_DARK, Basis(Vector3.UP, (k - 1) * 0.15))
	for k in 9:
		var a := PI * 0.62 + k * (PI * 0.76 / 8.0)
		b.ovoid(Vector3(sin(a) * 0.18, 0.0, cos(a) * 0.23 - 0.02), Vector3(0.025, 0.02, 0.02), SHIELD_DARK, SHIELD_DARK, 2, 5)
	_mesh(body, b)
	# The soft belly behind the shield: swollen as it drinks (animate scales it).
	var belly := _pivot(body, "Belly", Vector3(0, 0.01, -0.07))
	var g := LowPoly.new()
	g.ovoid(Vector3.ZERO, Vector3(0.17, 0.08, 0.18), GORGED, GORGED.darkened(0.4), 4, 12)
	_mesh(belly, g)
	belly.scale = Vector3.ONE * 0.85
	# Its head: the mouthparts, a barbed beak between two palps.
	var head := _pivot(body, "Head", Vector3(0, 0.02, 0.22))
	var h := LowPoly.new()
	h.box(Vector3(0, 0, 0.02), Vector3(0.08, 0.04, 0.05), MOUTH.darkened(0.2))
	for sx: float in [-1.0, 1.0]:
		h.prism(Vector3(sx * 0.025, 0, 0.03), Vector3(sx * 0.03, -0.01, 0.11), 0.018, 0.012, 4, MOUTH)
	h.prism(Vector3(0, -0.005, 0.03), Vector3(0, -0.015, 0.12), 0.012, 0.003, 4, MOUTH.lightened(0.2))
	_mesh(head, h)
	var eyes := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		eyes.ovoid(Vector3(sx * 0.12, 0.07, 0.11), Vector3(0.014, 0.01, 0.012), EYE, EYE, 2, 5)
	var glints := _mesh(body, eyes, MesenllaModels.glow_material())
	glints.name = "Eyes"
	glints.set_meta("no_flash", true)
	# Eight banded legs, four a side, out from under the shield.
	for k in 4:
		for sx: float in [-1.0, 1.0]:
			var z := 0.14 - k * 0.07
			var leg := _pivot(body, "Leg%d%s" % [k, "L" if sx < 0 else "R"], Vector3(sx * 0.15, -0.01, z))
			var l := LowPoly.new()
			var spread := (0.55 - k * 0.37) * sx
			var out := Vector3(sx * 0.16, 0.08, 0.0).rotated(Vector3.UP, spread)
			l.prism(Vector3.ZERO, out, 0.018, 0.014, 4, LEG)
			l.ovoid(out, Vector3(0.016, 0.016, 0.016), BAND, BAND, 2, 4)
			_mesh(leg, l)
			var knee := _pivot(leg, "Knee", out)
			var m := LowPoly.new()
			var down := Vector3(sx * 0.1, -0.16, 0.0).rotated(Vector3.UP, spread)
			m.prism(Vector3.ZERO, down, 0.014, 0.006, 4, LEG)
			m.ovoid(down * 0.5, Vector3(0.013, 0.013, 0.013), BAND, BAND, 2, 4)
			_mesh(knee, m)
	return root


static func animate(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var belly := body.get_node("Belly") as Node3D
	var state := z._current_anim
	# How it lies: flat on the ground, or head down against a trunk or a back.
	var upright := state in UPRIGHT
	rig.rotation = Vector3(PI * 0.5 if upright else 0.0, 0.0, 0.0)
	rig.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	# How full it is: as long as it has been drinking (kept for its death once it lets go).
	if state == "m_bite":
		root.set_meta("fall_drink", act) # (fall_: cleared when the body is used again)
	var full := clampf(float(root.get_meta("fall_drink", 0.0)) / DRINK_FULL, 0.0, 1.0)
	belly.scale = Vector3(0.85 + full * 0.9, 0.85 + full * 1.6, 0.85 + full * 1.1)
	var crawl := moving > 0.1
	for k in 4:
		for sx: float in [-1.0, 1.0]:
			var leg := body.get_node("Leg%d%s" % [k, "L" if sx < 0 else "R"]) as Node3D
			var knee := leg.get_node("Knee") as Node3D
			var phase := clock * 14.0 + k * 1.6 + (PI if sx > 0 else 0.0)
			var lift := 0.0
			var swing := 0.0
			var curl := 0.0
			match state:
				"m_paw":
					# Questing: the forelegs reach out and wave; the rest grip.
					if k == 0:
						lift = 0.9 + sin(clock * 6.0 + sx) * 0.35
						swing = sin(clock * 4.0 + sx * 1.3) * 0.4 * sx
						curl = -0.6
				"m_dive":
					lift = 0.5
					curl = -0.5
				"m_bite":
					# Gripping, a twitch through the legs now and then as it drinks.
					curl = 0.35 + maxf(0.0, sin(clock * 2.3 + k) - 0.85) * 2.0
				"m_lunge":
					if k <= 1:
						lift = 0.7 * sin(PI * clampf(act / 0.5, 0.0, 1.0))
				_:
					if crawl:
						lift = maxf(0.0, sin(phase)) * 0.35
						swing = cos(phase) * 0.3 * sx
					elif upright:
						lift = maxf(0.0, sin(clock * 0.9 + k * 2.1) - 0.92) * 3.0 # a twitch now and then
			leg.rotation = Vector3(0.0, swing, -lift * sx)
			knee.rotation = Vector3(0.0, 0.0, curl * sx)
	if state == "m_bite":
		# Its body pulsing as it drinks.
		body.scale = Vector3.ONE * (1.0 + sin(clock * 5.0) * 0.03)
	else:
		body.scale = Vector3.ONE


static func death_time(_id: String) -> float:
	return TICK_DEATH


static func begin_death(_z: Zombie, root: Node3D) -> void:
	var rig := root.get_node("Rig") as Node3D
	rig.rotation = Vector3.ZERO
	rig.position = Vector3.ZERO


## Its death, `t` seconds in: it falls flat, flips onto its back with its legs curling in, and a full one
## bursts; then it shrivels away.
static func fall(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var belly := body.get_node("Belly") as Node3D
	var flip := smoothstep(0.0, 0.35, t)
	rig.rotation = Vector3(0.0, 0.0, PI * flip)
	rig.position = Vector3(0, 0.2 * flip, 0)
	var curl := smoothstep(0.1, 0.8, t)
	for k in 4:
		for sx: float in [-1.0, 1.0]:
			var leg := body.get_node("Leg%d%s" % [k, "L" if sx < 0 else "R"]) as Node3D
			leg.rotation = Vector3(0.0, 0.0, (-0.4 + sin(t * 30.0 + k) * 0.25 * (1.0 - curl)) * sx)
			(leg.get_node("Knee") as Node3D).rotation = Vector3(0.0, 0.0, 1.2 * curl * sx)
	var full := clampf(float(root.get_meta("fall_drink", 0.0)) / DRINK_FULL, 0.0, 1.0)
	if full > 0.3 and t >= 0.3 and not root.has_meta("did_burst"):
		root.set_meta("did_burst", true)
		z.world.fx_gore(z.position + Vector3.UP * 0.2, Color(0.5, 0.06, 0.08))
		belly.scale = Vector3.ONE * 0.4
	var gone := smoothstep(TICK_DEATH - 0.6, TICK_DEATH, t)
	rig.scale = Vector3.ONE * (1.0 - gone * 0.9)
	rig.visible = gone < 0.98
