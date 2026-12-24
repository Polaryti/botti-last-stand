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
##   glowcap      a shuffling mound of earth and moss on root-feet, crowded with pale mushrooms whose gills
##                glow green. It shuffles on its roots, its caps nodding ("" in Zombie._current_anim).
##                Swelling to burst ("m_swell", while it warns), its caps swell and brighten and it shakes.
##                Its death is its burst: the caps blow off and spin away, the mound sags and splits, and it
##                sinks.

const KINDS := ["springbough", "glowcap"]
const DEATH_TIMES := {"springbough": 2.4, "glowcap": 1.8}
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
	# (Every part is on a pivot of its own: MesenllaModels flashes and rests them all.)
	var node := MeshInstance3D.new()
	node.mesh = geometry.commit()
	parent.add_child(node)
	return node


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var rig := _pivot(root, "Rig", Vector3.ZERO)
	match id:
		"springbough": _springbough(rig)
		"glowcap": _glowcap(rig)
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


# --- Glowcap ---------------------------------------------------------------------------------------

const EARTH := Color(0.3, 0.24, 0.17)
const EARTH_DARK := Color(0.17, 0.13, 0.09)
const ROOT := Color(0.42, 0.33, 0.24)
const CAP := Color(0.9, 0.86, 0.74)
const CAP_DARK := Color(0.66, 0.6, 0.48)
const CAP_SPOT := Color(0.98, 0.96, 0.9)
const STEM := Color(0.86, 0.84, 0.76)
const GILL := Color(0.5, 1.0, 0.72)
const GILL_DIM := 0.55 # how bright its gills glow at rest, of their full light
const FEET := 5
## Its caps: where each stands on the mound, its stem's lean, its height and the cap's radius.
const CAPS := [[Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0, 0.05), 0.5, 0.42], [Vector3(0.28, 0.5, 0.12), Vector3(0.0, 0, -0.45), 0.36, 0.28],
	[Vector3(-0.3, 0.5, 0.05), Vector3(0.1, 0, 0.5), 0.4, 0.3], [Vector3(0.08, 0.48, -0.3), Vector3(-0.5, 0, 0.0), 0.3, 0.24],
	[Vector3(-0.12, 0.46, 0.32), Vector3(0.55, 0, 0.1), 0.26, 0.2], [Vector3(0.34, 0.36, -0.18), Vector3(-0.3, 0, -0.7), 0.2, 0.15],
	[Vector3(-0.36, 0.34, -0.22), Vector3(-0.35, 0, 0.75), 0.18, 0.13]]


static func _glowcap(rig: Node3D) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4242
	var body := _pivot(rig, "Body", Vector3(0, 0.42, 0))
	# The mound: a heap of dark earth, moss over its top, roots and stones showing through.
	var mound := LowPoly.new()
	mound.ovoid(Vector3(0, 0.05, 0), Vector3(0.55, 0.38, 0.5), EARTH, EARTH_DARK, 4, 10)
	mound.ovoid(Vector3(0.05, 0.3, 0.0), Vector3(0.44, 0.16, 0.4), MOSS, MOSS.darkened(0.35), 3, 9)
	for k in 7:
		var a := TAU * k / 7.0 + r.randf_range(-0.3, 0.3)
		var out := Vector3(sin(a), 0, cos(a))
		mound.prism(out * 0.3 + Vector3.UP * 0.12, out * 0.58 + Vector3.DOWN * 0.15, 0.05, 0.025, 5, ROOT.darkened(0.2))
	for k in 4:
		var a := r.randf() * TAU
		mound.ovoid(Vector3(sin(a) * 0.45, r.randf_range(-0.15, 0.1), cos(a) * 0.42), Vector3.ONE * r.randf_range(0.06, 0.1), Color(0.46, 0.44, 0.4), Color(0.3, 0.29, 0.27), 2, 5)
	# Fine pale threads of mycelium over the earth.
	for k in 10:
		var a := r.randf() * TAU
		var from := Vector3(sin(a) * 0.5, r.randf_range(-0.2, 0.15), cos(a) * 0.46)
		mound.prism(from, from + Vector3(r.randf_range(-0.15, 0.15), 0.12, r.randf_range(-0.15, 0.15)), 0.012, 0.006, 3, STEM.darkened(0.15))
	_mesh(body, mound)
	# The caps: each a stem and a cap on its own pivot, gills underneath glowing on a material of its own
	# (every Glowcap brightens alone as it swells; SelvaModels.animate).
	var gills := StandardMaterial3D.new()
	gills.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gills.vertex_color_use_as_albedo = true
	gills.disable_fog = true
	gills.albedo_color = Color.WHITE * GILL_DIM
	rig.set_meta("gills", gills)
	for i in CAPS.size():
		var c: Array = CAPS[i]
		var stalk := _pivot(body, "Cap%d" % i, c[0])
		stalk.rotation = c[1]
		var h: float = c[2]
		var cr: float = c[3]
		var stem := LowPoly.new()
		stem.prism(Vector3.ZERO, Vector3(0, h, 0), cr * 0.28, cr * 0.22, 6, STEM)
		stem.prism(Vector3(0, h * 0.62, 0), Vector3(0, h * 0.68, 0), cr * 0.34, cr * 0.3, 6, STEM.darkened(0.08)) # the ring
		_mesh(stalk, stem)
		var top := _pivot(stalk, "Top%d" % i, Vector3(0, h, 0))
		var cap := LowPoly.new()
		# A broad dome, flattened, its rim curled under (a lower, wider ring of the same pale flesh).
		cap.ovoid(Vector3(0, cr * 0.16, 0), Vector3(cr, cr * 0.48, cr), CAP, CAP_DARK, 4, 14)
		cap.ovoid(Vector3(0, cr * 0.1, 0), Vector3(cr * 1.04, cr * 0.14, cr * 1.04), CAP_DARK, CAP_DARK.darkened(0.2), 2, 14)
		for k in 3 + i % 3:
			var a := r.randf() * TAU
			var up := r.randf_range(0.4, 0.75)
			# Flat flecks lying on the dome (pale scales left by the veil it broke out of).
			cap.ovoid(Vector3(sin(a) * cr * up, cr * (0.16 + 0.47 * sqrt(1.0 - up * up)), cos(a) * cr * up), Vector3(cr * 0.15, cr * 0.04, cr * 0.15), CAP_SPOT, CAP_SPOT, 2, 7, Basis.looking_at(Vector3(sin(a) * up, sqrt(1.0 - up * up) * 2.0, cos(a) * up).normalized(), Vector3.FORWARD if up < 0.9 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI * 0.5))
		_mesh(top, cap)
		var under := LowPoly.new()
		under.ovoid(Vector3(0, cr * 0.06, 0), Vector3(cr * 0.96, cr * 0.1, cr * 0.96), GILL, GILL.darkened(0.3), 2, 14)
		var lit := _mesh(top, under)
		lit.material_override = gills
	for f in FEET:
		var a := TAU * (f + 0.5) / FEET
		var foot := _pivot(rig, "Foot%d" % f, Vector3(sin(a) * 0.32, 0.38, cos(a) * 0.3))
		foot.rotation.y = a
		var l := LowPoly.new()
		l.prism(Vector3.ZERO, Vector3(0, -0.22, 0.22), 0.07, 0.05, 5, ROOT)
		l.prism(Vector3(0, -0.22, 0.22), Vector3(0, -0.38, 0.32), 0.05, 0.02, 5, ROOT.darkened(0.15))
		l.prism(Vector3(0, -0.3, 0.27), Vector3(0.08, -0.39, 0.38), 0.025, 0.01, 4, ROOT.darkened(0.25))
		_mesh(foot, l)


static func _animate_glowcap(z: Zombie, rig: Node3D, moving: float, clock: float, act: float) -> void:
	var body := rig.get_node("Body") as Node3D
	var swell := smoothstep(0.0, SelvaMind.SWELL_TIME, act) if z._current_anim == "m_swell" and z.is_warning() else 0.0
	var step := clock * 6.5
	body.position.y = 0.42 + absf(sin(step)) * 0.05 * moving + sin(clock * 1.6) * 0.015
	body.rotation.z = sin(step) * 0.07 * moving + sin(clock * 37.0) * 0.06 * swell
	body.rotation.x = sin(clock * 29.0) * 0.05 * swell
	body.scale = Vector3(1.0 + 0.12 * swell, 1.0 + 0.06 * swell, 1.0 + 0.12 * swell)
	for i in CAPS.size():
		var stalk := body.get_node("Cap%d" % i) as Node3D
		var lean: Vector3 = CAPS[i][1]
		# They nod as it shuffles, each a beat behind the body; swelling, they stand up and grow.
		stalk.rotation = lean * (1.0 - 0.5 * swell) + Vector3(sin(step - 0.6 - i * 0.3) * 0.12 * moving, 0, cos(step - i * 0.5) * 0.08 * moving)
		(stalk.get_node("Top%d" % i) as Node3D).scale = Vector3.ONE * (1.0 + 0.55 * swell * (1.0 + 0.2 * sin(clock * 18.0 + i)))
	var gills: StandardMaterial3D = rig.get_meta("gills")
	gills.albedo_color = Color.WHITE * lerpf(GILL_DIM + 0.08 * sin(clock * 2.0), 1.0, swell)
	for f in FEET:
		var foot := rig.get_node("Foot%d" % f) as Node3D
		var lift := maxf(0.0, sin(step + PI * f * 2.0 / FEET * 2.0)) * moving
		foot.position.y = 0.38 + lift * 0.08
		foot.rotation.x = -lift * 0.45 + 0.1 * swell


## Its burst, `t` seconds in: the caps blow off and spin away, the mound sags and splits, and it sinks.
static func _burst(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var body := rig.get_node("Body") as Node3D
	var blow := smoothstep(0.0, 0.5, t)
	for i in CAPS.size():
		var top := body.find_child("Top%d" % i, true, false) as Node3D
		var stalk := body.get_node("Cap%d" % i) as Node3D
		var out: Vector3 = (CAPS[i][0] as Vector3) * Vector3(1, 0, 1)
		out = (out.normalized() if out.length() > 0.05 else Vector3.FORWARD) * 1.4
		# Thrown up and out, tumbling, then lying where they fall.
		var fly := clampf(t / 0.7, 0.0, 1.0)
		top.position = Vector3(0, float(CAPS[i][2]), 0) + out * fly + Vector3.UP * (sin(fly * PI) * 0.8 - fly * (float(CAPS[i][0].y) + float(CAPS[i][2]) + 0.25))
		top.rotation = Vector3(fly * (5.0 + i), fly * 3.0, fly * 2.0) * (1.0 - smoothstep(0.6, 0.8, t))
		top.scale = Vector3.ONE * lerpf(1.5, 0.8, fly)
		stalk.rotation = (CAPS[i][1] as Vector3) * (1.0 + 1.6 * blow)
	body.scale = Vector3(1.0 + 0.35 * blow, lerpf(1.0, 0.3, smoothstep(0.1, 0.9, t)), 1.0 + 0.35 * blow)
	body.rotation = Vector3.ZERO
	var gills: StandardMaterial3D = rig.get_meta("gills")
	gills.albedo_color = Color.WHITE * lerpf(1.0, 0.15, smoothstep(0.0, 1.2, t))
	for f in FEET:
		(rig.get_node("Foot%d" % f) as Node3D).rotation.x = lerpf(0.0, -1.1, blow)
	rig.position.y = -0.35 * smoothstep(1.1, DEATH_TIMES["glowcap"], t)
	if not root.has_meta("did_burst"):
		root.set_meta("did_burst", true)
		z.world.fx_mist(z.position + Vector3.UP * 0.7, 1.6)
		z.world.fx_gore(z.position + Vector3.UP * 0.6, GILL)


# --- The Hunted: the spectral herd of the beasts Venadora has killed (SelvaStampede) ----------------

const SPIRIT := Color(0.78, 0.93, 1.0)
const SPIRIT_DEEP := Color(0.45, 0.72, 0.86)
const SPIRIT_BRIGHT := Color(0.95, 1.0, 1.0)
## Each kind: body length, shoulder height, and how many strides a second at the herd's pace.
const BEASTS := {"great_stag": [1.9, 1.5, 2.1], "stag": [1.5, 1.2, 2.4], "hind": [1.35, 1.05, 2.6], "boar": [1.0, 0.7, 3.6]}
## When each leg strikes in a stride (a rotary gallop: forelegs then hind, each pair a beat apart).
const GALLOP := {"LegFL": 0.0, "LegFR": 0.12, "LegHL": 0.52, "LegHR": 0.64}


## A beast of light (`kind` in BEASTS), on joints: Body, Neck, Head, and for each leg an upper and a lower
## pivot (LegFL/Knee...). Every part shares `look`, so the herd fades as one.
static func beast(kind: String, look: Material) -> Node3D:
	if not _beasts.has(kind):
		var made := _make_beast(kind)
		for n in made.find_children("*", "", true, false):
			n.owner = made
		var kept := PackedScene.new()
		kept.pack(made)
		made.free()
		_beasts[kind] = kept
	var b := (_beasts[kind] as PackedScene).instantiate() as Node3D
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = look
	return b


static var _beasts := {} # kind -> PackedScene: a herd of nine made anew stopped the picture for 40 ms at every stampede (LL-130)

static func _make_beast(kind: String) -> Node3D:
	var size: Array = BEASTS[kind]
	var length: float = size[0]
	var high: float = size[1]
	var root := Node3D.new()
	root.set_meta("beast", kind) # (its name may change: several of a kind run together)
	var body := _pivot(root, "Body", Vector3(0, high - 0.05, 0))
	var b := LowPoly.new()
	if kind == "boar":
		# A heavy wedge: high shoulders and a bristling crest, a short back sloping down to the rump.
		b.ovoid(Vector3(0, 0, 0.1), Vector3(0.34, 0.34, length * 0.55), SPIRIT, SPIRIT_DEEP, 4, 10)
		b.ovoid(Vector3(0, 0.12, 0.3), Vector3(0.3, 0.3, 0.32), SPIRIT_BRIGHT, SPIRIT, 3, 8)
		for k in 6:
			b.prism(Vector3(0, 0.36, 0.45 - k * 0.14), Vector3(0, 0.5 - k * 0.02, 0.4 - k * 0.14), 0.04, 0.0, 3, SPIRIT_BRIGHT)
	else:
		b.ovoid(Vector3(0, 0, 0), Vector3(length * 0.18, high * 0.2, length * 0.5), SPIRIT, SPIRIT_DEEP, 4, 10)
		b.ovoid(Vector3(0, 0.05, length * 0.3), Vector3(length * 0.17, high * 0.21, length * 0.2), SPIRIT_BRIGHT, SPIRIT, 3, 8)
		b.ovoid(Vector3(0, 0.05, -length * 0.42), Vector3(length * 0.07, high * 0.06, 0.08), SPIRIT_BRIGHT, SPIRIT, 2, 6) # the scut
	_mesh(body, b)
	var neck := _pivot(body, "Neck", Vector3(0, 0.1 if kind == "boar" else high * 0.12, length * (0.5 if kind == "boar" else 0.42)))
	var n := LowPoly.new()
	var head_at := Vector3(0, 0.05, 0.22) if kind == "boar" else Vector3(0, high * 0.42, length * 0.2)
	if kind != "boar":
		n.prism(Vector3.ZERO, head_at, length * 0.1, length * 0.065, 7, SPIRIT)
	_mesh(neck, n)
	var head := _pivot(neck, "Head", head_at)
	var h := LowPoly.new()
	if kind == "boar":
		h.prism(Vector3(0, 0, 0), Vector3(0, -0.12, 0.42), 0.2, 0.09, 7, SPIRIT)
		h.ovoid(Vector3(0, -0.13, 0.43), Vector3(0.09, 0.07, 0.04), SPIRIT_DEEP, SPIRIT_DEEP, 2, 6) # the snout
		for sx in [-1.0, 1.0]:
			h.prism(Vector3(sx * 0.08, -0.12, 0.34), Vector3(sx * 0.14, 0.0, 0.38), 0.025, 0.005, 4, SPIRIT_BRIGHT) # tusks
			h.prism(Vector3(sx * 0.1, 0.12, 0.02), Vector3(sx * 0.16, 0.24, -0.04), 0.05, 0.01, 3, SPIRIT) # ears
	else:
		var muzzle := length * 0.24
		h.ovoid(Vector3(0, 0, 0.02), Vector3(length * 0.07, length * 0.075, length * 0.09), SPIRIT_BRIGHT, SPIRIT, 3, 8)
		h.prism(Vector3(0, -0.01, 0.04), Vector3(0, -0.06, muzzle), length * 0.06, length * 0.035, 6, SPIRIT)
		for sx in [-1.0, 1.0]:
			h.prism(Vector3(sx * length * 0.05, length * 0.06, -0.02), Vector3(sx * length * 0.13, length * 0.12, -0.08), 0.045, 0.01, 4, SPIRIT) # ears
		if kind in ["stag", "great_stag"]:
			# Antlers: a beam sweeping up and back from each side, tines off it.
			var span := 1.0 if kind == "stag" else 1.5
			for sx in [-1.0, 1.0]:
				var base := Vector3(sx * length * 0.035, length * 0.07, 0.0)
				var mid := base + Vector3(sx * 0.18, 0.3, -0.1) * span
				var top := mid + Vector3(sx * 0.12, 0.32, -0.12) * span
				h.prism(base, mid, 0.04 * span, 0.032 * span, 5, SPIRIT_BRIGHT)
				h.prism(mid, top, 0.032 * span, 0.012, 5, SPIRIT_BRIGHT)
				h.prism(base + (mid - base) * 0.3, base + (mid - base) * 0.3 + Vector3(sx * 0.02, 0.1, 0.18) * span, 0.025 * span, 0.008, 4, SPIRIT_BRIGHT)
				h.prism(mid, mid + Vector3(sx * 0.02, 0.16, 0.16) * span, 0.022 * span, 0.006, 4, SPIRIT_BRIGHT)
				h.prism(top + (mid - top) * 0.3, top + Vector3(sx * 0.16, 0.12, 0.04) * span, 0.018 * span, 0.005, 4, SPIRIT_BRIGHT)
				if kind == "great_stag":
					h.prism(top + (mid - top) * 0.55, top + Vector3(-sx * 0.04, 0.2, -0.02) * span, 0.018 * span, 0.005, 4, SPIRIT_BRIGHT)
	_mesh(head, h)
	for leg_name: String in GALLOP:
		var front := leg_name.begins_with("LegF")
		var sx := -1.0 if leg_name.ends_with("L") else 1.0
		var width := 0.17 if kind == "boar" else length * 0.11
		var hip := _pivot(body, leg_name, Vector3(sx * width, -high * 0.08, (length * 0.32) * (1.0 if front else -1.0)))
		var u := LowPoly.new()
		var thick := 0.09 if kind == "boar" else length * 0.05
		u.prism(Vector3.ZERO, Vector3(0, -(high - 0.05) * 0.52, 0), thick * (1.4 if not front else 1.1), thick * 0.8, 6, SPIRIT)
		_mesh(hip, u)
		var knee := _pivot(hip, "Knee", Vector3(0, -(high - 0.05) * 0.52, 0))
		var l := LowPoly.new()
		l.prism(Vector3.ZERO, Vector3(0, -(high - 0.05) * 0.48, 0), thick * 0.7, thick * 0.5, 5, SPIRIT)
		l.ovoid(Vector3(0, -(high - 0.05) * 0.48, 0.02), Vector3(thick * 0.6, thick * 0.4, thick * 0.8), SPIRIT_DEEP, SPIRIT_DEEP, 2, 5) # the hoof
		_mesh(knee, l)
	return root


## A beast `t` seconds into its gallop: legs reaching and folding, its back rocking, its head pumping.
static func gallop(b: Node3D, t: float) -> void:
	var kind: String = b.get_meta("beast")
	var size: Array = BEASTS[kind]
	var stride: float = size[2]
	var body := b.get_node("Body") as Node3D
	var cycle := t * stride
	for leg_name: String in GALLOP:
		var front := leg_name.begins_with("LegF")
		var phase := TAU * (cycle + float(GALLOP[leg_name]))
		var hip := body.get_node(leg_name) as Node3D
		# Reaching forward, then sweeping back under the body; the lower leg folds on the way forward.
		hip.rotation.x = -sin(phase) * (0.75 if front else 0.65)
		(hip.get_node("Knee") as Node3D).rotation.x = (maxf(0.0, cos(phase)) * (1.1 if front else -0.9)) + (0.1 if front else -0.15)
	var rock := sin(TAU * cycle)
	body.rotation.x = rock * 0.1
	body.position.y = float(size[1]) - 0.05 + absf(sin(TAU * cycle + 0.4)) * float(size[1]) * 0.1
	var neck := body.get_node("Neck") as Node3D
	neck.rotation.x = -rock * 0.18 + (0.25 if kind == "boar" else 0.0)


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


static func animate(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	if z.model_id == "glowcap":
		_animate_glowcap(z, rig, moving, clock, act)
		return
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
	if z.model_id == "glowcap":
		_burst(z, root, t)
		return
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
