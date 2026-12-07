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
##   white_hart Venadora's sacred stag: a tall white hart, its coat pale as frost, great silver antlers
##              with many tines, dark eyes with a glint in them, a white flag of a tail, and fireflies
##              drifting about it. Grazing ("" standing: head down, ears flicking), walking (""), startled
##              ("m_rear": head high, ears forward, a forefoot stamping), bolting ("m_beast": a bounding
##              gallop, head low). Its death: its legs fold, it lies down on its side, and it goes up in
##              motes of light.

const KINDS := ["bloodtick", "white_hart"]
const HART_DEATH := 3.6
const HART_COAT := Color(0.93, 0.93, 0.9)
const HART_SHADE := Color(0.7, 0.72, 0.72)
const HART_ANTLER := Color(0.86, 0.88, 0.92)
const HART_HOOF := Color(0.2, 0.18, 0.17)
const HART_EYE := Color(0.82, 0.9, 1.0)
const HART_LIGHT := Color(0.85, 1.0, 0.75)
## Its measure: back height, half its body's length, legs apart, upper leg and shank.
const HART := {"back": 1.2, "long": 0.75, "wide": 0.2, "leg": 0.56, "shin": 0.6}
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


static func build(id: String) -> Node3D:
	if id == "white_hart":
		return _hart()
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


static func animate(z: Zombie, root: Node3D, delta: float, moving: float, clock: float, act: float) -> void:
	if z.model_id == "white_hart":
		_animate_hart(z, root, delta, moving, clock, act)
		return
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


static func death_time(id: String) -> float:
	return HART_DEATH if id == "white_hart" else TICK_DEATH


static func begin_death(z: Zombie, root: Node3D) -> void:
	if z.model_id == "white_hart":
		for n in root.find_children("*", "Node3D", true, false):
			if n.has_meta("rest"):
				(n as Node3D).transform = n.get_meta("rest")
		return
	var rig := root.get_node("Rig") as Node3D
	rig.rotation = Vector3.ZERO
	rig.position = Vector3.ZERO


## Its death, `t` seconds in: it falls flat, flips onto its back with its legs curling in, and a full one
## bursts; then it shrivels away.
static func fall(z: Zombie, root: Node3D, t: float) -> void:
	if z.model_id == "white_hart":
		_hart_falls(z, root, t)
		return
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



# --- The White Hart ------------------------------------------------------------------------------------

static func _hart() -> Node3D:
	var root := Node3D.new()
	var rig := _pivot(root, "Rig", Vector3.ZERO)
	var m := HART
	var body := _pivot(rig, "Body", Vector3(0, float(m["back"]), 0))
	var b := LowPoly.new()
	# A deep chest, a slim waist, round haunches, the pale belly under.
	b.ovoid(Vector3(0, -0.02, 0.32), Vector3(0.26, 0.34, 0.42), HART_COAT, HART_SHADE, 5, 12)
	b.ovoid(Vector3(0, 0.0, -0.05), Vector3(0.22, 0.27, 0.5), HART_COAT, HART_SHADE, 5, 12)
	b.ovoid(Vector3(0, 0.02, -0.45), Vector3(0.25, 0.3, 0.32), HART_COAT, HART_SHADE, 5, 12)
	b.ovoid(Vector3(0, -0.2, 0.0), Vector3(0.18, 0.12, 0.5), HART_COAT.lightened(0.05), HART_SHADE, 3, 10)
	_mesh(body, b)
	var neck := _pivot(body, "Neck", Vector3(0, 0.18, 0.62))
	var n := LowPoly.new()
	n.prism(Vector3(0, -0.05, -0.05), Vector3(0, 0.5, 0.2), 0.17, 0.11, 8, HART_COAT)
	# A ruff of longer hair at the throat.
	for k in 5:
		n.prism(Vector3((k - 2) * 0.04, 0.05, 0.08), Vector3((k - 2) * 0.05, -0.15, 0.16), 0.04, 0.0, 3, HART_COAT.lightened(0.04))
	_mesh(neck, n)
	var head := _pivot(neck, "Head", Vector3(0, 0.52, 0.22))
	var h := LowPoly.new()
	h.ovoid(Vector3(0, 0.03, 0.02), Vector3(0.11, 0.12, 0.14), HART_COAT, HART_SHADE, 4, 8)
	h.prism(Vector3(0, 0.0, 0.08), Vector3(0, -0.07, 0.34), 0.085, 0.045, 7, HART_COAT)
	h.ovoid(Vector3(0, -0.07, 0.35), Vector3(0.04, 0.035, 0.025), Color(0.12, 0.1, 0.1), Color(0.08, 0.07, 0.07), 2, 6)
	for sx: float in [-1.0, 1.0]:
		h.ovoid(Vector3(sx * 0.095, 0.05, 0.08), Vector3(0.025, 0.028, 0.02), Color(0.08, 0.07, 0.07), Color(0.05, 0.05, 0.05), 2, 6)
		# The antlers: a long beam back and out and up, tines forward off it, a crown of points at the top.
		var burr := Vector3(sx * 0.06, 0.13, -0.02)
		var mid := Vector3(sx * 0.3, 0.5, -0.14)
		var top := Vector3(sx * 0.42, 0.92, -0.08)
		h.prism(burr, mid, 0.032, 0.025, 6, HART_ANTLER)
		h.prism(mid, top, 0.025, 0.014, 6, HART_ANTLER)
		h.prism(burr.lerp(mid, 0.15), burr.lerp(mid, 0.15) + Vector3(sx * 0.04, 0.06, 0.24), 0.02, 0.006, 4, HART_ANTLER)
		h.prism(burr.lerp(mid, 0.4), burr.lerp(mid, 0.4) + Vector3(sx * 0.02, 0.1, 0.24), 0.018, 0.006, 4, HART_ANTLER)
		h.prism(mid, mid + Vector3(sx * -0.04, 0.22, 0.18), 0.018, 0.006, 4, HART_ANTLER)
		for q in 3:
			var a := (q - 1) * 0.6
			h.prism(top, top + Vector3(sx * (0.06 + q * 0.04), 0.16 + (1 - absf(q - 1)) * 0.06, sin(a) * 0.12), 0.013, 0.004, 4, HART_ANTLER.lightened(0.05))
	_mesh(head, h)
	var eyes := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		eyes.ovoid(Vector3(sx * 0.105, 0.058, 0.09), Vector3(0.008, 0.008, 0.006), HART_EYE, HART_EYE, 2, 4)
	var glints := _mesh(head, eyes, MesenllaModels.glow_material())
	glints.name = "Eyes"
	glints.set_meta("no_flash", true)
	for sx: float in [-1.0, 1.0]:
		var ear := _pivot(head, "Ear" + ("L" if sx < 0 else "R"), Vector3(sx * 0.09, 0.12, -0.04))
		var e := LowPoly.new()
		e.ovoid(Vector3(sx * 0.07, 0.02, 0.0), Vector3(0.07, 0.025, 0.035), HART_COAT, HART_SHADE, 2, 6)
		_mesh(ear, e)
		ear.rotation = Vector3(0.0, 0.0, sx * 0.3)
		ear.set_meta("rest", ear.transform)
	var tail := _pivot(body, "Tail", Vector3(0, 0.18, -0.74))
	var t := LowPoly.new()
	t.ovoid(Vector3(0, -0.08, -0.03), Vector3(0.06, 0.12, 0.04), HART_COAT.lightened(0.08), HART_COAT, 2, 6)
	_mesh(tail, t)
	for front: bool in [true, false]:
		for sx: float in [-1.0, 1.0]:
			var leg := _pivot(body, "Leg%s%s" % ["F" if front else "B", "L" if sx < 0 else "R"], Vector3(sx * float(m["wide"]), -0.12, 0.42 if front else -0.48))
			var u := LowPoly.new()
			u.ovoid(Vector3(0, -0.12, 0), Vector3(0.09 if front else 0.12, 0.2, 0.11 if front else 0.15), HART_COAT, HART_SHADE, 3, 7)
			u.prism(Vector3(0, 0, 0), Vector3(0, -float(m["leg"]), 0), 0.06, 0.04, 6, HART_COAT)
			_mesh(leg, u)
			var knee := _pivot(leg, "Knee", Vector3(0, -float(m["leg"]), 0))
			var k := LowPoly.new()
			k.prism(Vector3.ZERO, Vector3(0, -float(m["shin"]), 0.02), 0.035, 0.028, 6, HART_SHADE.lightened(0.15))
			k.ovoid(Vector3(0, -float(m["shin"]) - 0.02, 0.04), Vector3(0.035, 0.035, 0.05), HART_HOOF, HART_HOOF, 2, 5)
			_mesh(knee, k)
	# Fireflies drifting about it.
	var motes := CPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = 14
	motes.lifetime = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 1.3
	motes.position = Vector3(0, 1.4, 0)
	motes.gravity = Vector3(0, 0.12, 0)
	motes.direction = Vector3(0, 1, 0)
	motes.spread = 180.0
	motes.initial_velocity_min = 0.05
	motes.initial_velocity_max = 0.25
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.0
	var dot := SphereMesh.new()
	dot.radius = 0.025
	dot.height = 0.05
	dot.radial_segments = 4
	dot.rings = 2
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color = HART_LIGHT
	dot.material = lit
	motes.mesh = dot
	root.add_child(motes)
	return root


static func _animate_hart(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var head := neck.get_node("Head") as Node3D
	var state := z._current_anim
	var back := float(HART["back"])
	var legs := {}
	var neck_x := 0.0
	var head_x := 0.0
	var ears := 0.0 # 1 pricked forward
	body.rotation = Vector3.ZERO
	body.position = Vector3(0, back, 0)
	match state:
		"m_beast":
			# Bounding away: the forelegs reach out together, the hind ones drive, the back rocking.
			var p := fmod(clock * 2.6, 1.0) * TAU
			for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
				var front := leg_name.begins_with("LegF")
				var off := 0.15 if leg_name.ends_with("R") else 0.0
				var s := sin(p + off + (0.0 if front else PI))
				legs[leg_name] = Vector2(s * (0.9 if front else 0.75), maxf(0.0, -s) * (1.2 if front else -1.0))
			body.rotation = Vector3(sin(p) * 0.12, 0.0, 0.0)
			body.position.y = back + maxf(0.0, sin(p + PI * 0.5)) * 0.25
			neck_x = 0.55 + sin(p) * 0.1
			head_x = -0.4
			ears = -0.6
		"m_rear":
			# Startled: head high, ears forward, a forefoot stamping.
			neck_x = -0.25
			head_x = 0.15
			ears = 1.0
			var stamp := maxf(0.0, sin(clock * 9.0)) * (1.0 - smoothstep(0.4, 0.8, act))
			legs["LegFR"] = Vector2(-0.4 * stamp, 0.9 * stamp)
		_:
			if moving > 0.2:
				var p := clock * lerpf(5.0, 8.0, clampf(moving / 3.0, 0.0, 1.0))
				for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
					var pair := 0.0 if leg_name in ["LegFL", "LegBR"] else PI
					var s := sin(p + pair)
					legs[leg_name] = Vector2(s * 0.35, maxf(0.0, cos(p + pair)) * (0.6 if leg_name.begins_with("LegF") else -0.5))
				neck_x = 0.1
			else:
				# Grazing: head down in the grass, cropping; ears flicking.
				var look := sin(clock * 0.31) > 0.75 # now and then it lifts its head to look about
				neck_x = 0.0 if look else 1.05
				head_x = 0.0 if look else 0.25 + sin(clock * 7.0) * 0.06
				ears = 0.6 if look else 0.0
	for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		var leg := body.get_node(leg_name) as Node3D
		var v: Vector2 = legs.get(leg_name, Vector2.ZERO)
		leg.rotation = Vector3(v.x, 0.0, 0.0)
		(leg.get_node("Knee") as Node3D).rotation = Vector3(v.y, 0.0, 0.0)
	neck.rotation = Vector3(neck_x, sin(clock * 0.4) * 0.1, 0.0)
	head.rotation = Vector3(head_x, 0.0, 0.0)
	for sx: float in [-1.0, 1.0]:
		var ear := head.get_node("Ear" + ("L" if sx < 0 else "R")) as Node3D
		var flick := maxf(0.0, sin(clock * 1.9 + sx * 1.7) - 0.92) * 6.0
		ear.rotation = Vector3(-0.4 * ears, 0.0, sx * (0.3 + 0.3 * flick))
	(body.get_node("Tail") as Node3D).rotation = Vector3(0.9 if state in ["m_beast", "m_rear"] else 0.1, 0.0, 0.0) # the white flag up as it runs
	(root.get_node("Motes") as CPUParticles3D).emitting = true


## Its death, `t` seconds in: its legs fold, it sinks and lies on its side, its head last; then it goes
## up in motes of light.
static func _hart_falls(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var neck := body.get_node("Neck") as Node3D
	var back := float(HART["back"])
	var fold := smoothstep(0.0, 0.9, t)
	var over := smoothstep(0.7, 1.6, t)
	for leg_name: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		var leg := body.get_node(leg_name) as Node3D
		var front := leg_name.begins_with("LegF")
		leg.rotation = Vector3((-0.9 if front else 0.9) * fold * (1.0 - over) + (0.3 if front else -0.3) * over, 0.0, 0.0)
		(leg.get_node("Knee") as Node3D).rotation = Vector3((1.9 if front else -1.9) * fold * (1.0 - over), 0.0, 0.0)
	body.position = Vector3(0.15 * over, lerpf(back, back * 0.3, fold), 0)
	body.rotation = Vector3(0.0, 0.0, 1.35 * over)
	neck.rotation = Vector3(lerpf(0.0, 0.9, smoothstep(1.2, 2.0, t)), 0.0, 0.0)
	var light := smoothstep(2.0, HART_DEATH - 0.2, t)
	rig.scale = Vector3.ONE * (1.0 - light * 0.15)
	rig.visible = light < 0.97
	for k in 3:
		var mark := "did_light_%d" % k
		if t >= 2.0 + k * 0.45 and not root.has_meta(mark):
			root.set_meta(mark, true)
			z.world.fx_mist(z.position + Vector3.UP * (0.5 + k * 0.4), 1.6)
			z.world.fx_blast(z.position + Vector3.UP * (0.6 + k * 0.4), 0.8, Color(HART_LIGHT, 0.7))
	var motes := root.get_node_or_null("Motes") as CPUParticles3D
	if motes:
		motes.emitting = t < 3.0
