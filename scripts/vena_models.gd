class_name VenaModels
extends RefCounted
## Venadora, the Huntress, Selvaria's god (VenaMind), on a rig of her own moved through MesenllaModels.
## A huntress twice a man's height on the legs of a deer, crowned with great antlers: a pale face half
## hidden by a mask of white bone, green light for eyes, long dark braids; a bodice of leather under a
## cloak of leaves and pelts that falls to her hocks; bronze at her throat and arms. A longbow taller than
## a man in her left hand, a quiver and a hunting spear on her back, her horn at her hip.
##
## Her moves (Zombie._current_anim; see VenaMind for what each does):
##   ""        standing, walking, running on her deer legs, her cloak swinging
##   m_rise    rising out of the undergrowth as she comes; kneeling in light at the Heart Oak as she heals
##   m_cast    the Volley: bow raised to the sky, drawn (while she warns), loosed
##   m_rear    lowering her antlers, pawing the ground: the Antler Charge's tell
##   m_charge  charging head down
##   m_stag    stunned against a tree: reeling back, shaking her head
##   m_slam    the Snare Ring: down on one knee, her palm on the earth
##   m_howl    the Horn Call: standing tall, the horn at her lips
##   m_sink    Into the Green: sinking down into the undergrowth and gone, but for her eyes
##   m_lunge   the pounce out of it
##   m_beast   her flight to the Heart Oak, running flat out, leaving a trail of light
## Her death: down on her knees, her head bowed under the antlers, then she comes apart into leaves.

const KINDS := ["venadora"]
const DEATH_TIME := 5.4
const SKIN := Color(0.86, 0.8, 0.7)
const SKIN_DARK := Color(0.6, 0.52, 0.44)
const BONE := Color(0.95, 0.93, 0.86)
const BONE_DARK := Color(0.66, 0.62, 0.52)
const HAIR := Color(0.24, 0.13, 0.08)
const FUR := Color(0.52, 0.36, 0.22)
const FUR_DARK := Color(0.3, 0.2, 0.12)
const FUR_PALE := Color(0.8, 0.72, 0.58)
const LEATHER := Color(0.34, 0.24, 0.15)
const LEAF := Color(0.26, 0.42, 0.18)
const LEAF_DARK := Color(0.14, 0.26, 0.1)
const LEAF_GOLD := Color(0.62, 0.52, 0.2)
const BRONZE := Color(0.82, 0.6, 0.28)
const HOOF := Color(0.12, 0.1, 0.09)
const WOOD := Color(0.42, 0.28, 0.16)
const EYE := Color(0.72, 1.0, 0.6)
## Her measure (metres, from the ground): where her hips sit standing, her thigh, shank and cannon bones.
const HIP := 2.05
const THIGH := 0.92
const SHANK := 0.86
const CANNON := 0.55
const UPPER_ARM := 0.78
const FOREARM := 0.72
const RISE_TIME := 2.2
const HEAL_GLOW := Color(0.8, 1.0, 0.6)
const TRAIL_STEP := 1.6 # metres between the marks of light she leaves as she flees


## A mark of her trail: a soft patch of light on the ground and a few hoofprints glowing in it, fading.
static func trail_mark(w: World, at: Vector3, life: float) -> void:
	var mark := MeshInstance3D.new()
	var disc := QuadMesh.new()
	disc.size = Vector2(1.4, 1.4)
	disc.orientation = PlaneMesh.FACE_Y
	mark.mesh = disc
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.disable_fog = true
	look.albedo_texture = _trail_texture()
	look.albedo_color = Color(0.75, 1.0, 0.55, 0.9)
	mark.material_override = look
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(mark)
	mark.global_position = Vector3(at.x, w.ground_at(at) + 0.06, at.z)
	mark.rotation.y = randf() * TAU
	var t := mark.create_tween()
	t.tween_interval(life * 0.7)
	t.tween_property(look, "albedo_color:a", 0.0, life * 0.3)
	t.tween_callback(mark.queue_free)


static var _trail_tex: Texture2D
static func _trail_texture() -> Texture2D:
	if _trail_tex == null:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := clampf(1.0 - d, 0.0, 1.0) * 0.45
				# Two cloven hoofprints, brighter, in the middle.
				for hp: Vector2 in [Vector2(-7, -6), Vector2(-3, -6), Vector2(4, 7), Vector2(8, 7)]:
					var e := Vector2((x - 31.5 - hp.x) / 2.2, (y - 31.5 - hp.y) / 4.0).length()
					if e < 1.0:
						a = maxf(a, 0.95 - e * 0.3)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_trail_tex = ImageTexture.create_from_image(img)
	return _trail_tex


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
	var r := RandomNumberGenerator.new()
	r.seed = 1817
	var hips := _pivot(rig, "Hips", Vector3(0, HIP, 0))
	# The pelvis: a belt of leather and bronze over a skirt of leaves and pelt strips.
	var p := LowPoly.new()
	p.ovoid(Vector3(0, 0.05, 0), Vector3(0.44, 0.28, 0.32), LEATHER, LEATHER.darkened(0.3), 4, 10)
	p.prism(Vector3(0, 0.12, 0), Vector3(0, 0.2, 0), 0.47, 0.45, 12, LEATHER.darkened(0.2))
	p.box(Vector3(0, 0.16, 0.37), Vector3(0.16, 0.12, 0.04), BRONZE)
	for k in 12:
		var a := TAU * k / 12.0
		var at := Vector3(sin(a) * 0.43, 0.05, cos(a) * 0.32)
		var col := FUR if k % 3 == 0 else LEAF.lerp(LEAF_DARK, r.randf() * 0.6)
		p.turned_box(at + Vector3(0, -0.28, 0) + Vector3(sin(a), 0, cos(a)) * 0.05, Vector3(0.14, 0.62, 0.03), col, Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.15))
	_mesh(hips, p)
	# Her horn at her right hip: an aurochs horn bound in bronze, on a strap.
	var hh := LowPoly.new()
	SelvaGear.great_horn(hh)
	var horn_at := _pivot(hips, "HipHorn", Vector3(0.42, -0.05, 0.05))
	horn_at.rotation = Vector3(0.3, 0, 0.5)
	_mesh(horn_at, hh)
	_legs(hips)
	var chest := _pivot(hips, "Chest", Vector3(0, 0.2, 0))
	_torso(chest, r)
	var neck := _pivot(chest, "Neck", Vector3(0, 1.12, 0.02))
	var head := _pivot(neck, "Head", Vector3(0, 0.18, 0.02))
	_head(head, r)
	_arms(chest)
	_cloak(chest, r)
	return root


static func _legs(hips: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var leg := _pivot(hips, "Leg%s" % ("L" if side < 0 else "R"), Vector3(side * 0.27, -0.05, 0))
		var t := LowPoly.new()
		# The thigh, heavy and furred, running down and forward to the stifle.
		t.prism(Vector3(0, 0.05, 0), Vector3(0, -THIGH, 0), 0.26, 0.16, 8, FUR)
		t.ovoid(Vector3(0, -0.28, 0.02), Vector3(0.27, 0.4, 0.26), FUR, FUR_DARK, 3, 8)
		_mesh(leg, t)
		var shank := _pivot(leg, "Shank", Vector3(0, -THIGH, 0))
		var s := LowPoly.new()
		s.prism(Vector3.ZERO, Vector3(0, -SHANK, 0), 0.15, 0.085, 7, FUR.lerp(FUR_PALE, 0.3))
		_mesh(shank, s)
		var cannon := _pivot(shank, "Cannon", Vector3(0, -SHANK, 0))
		var c := LowPoly.new()
		c.prism(Vector3.ZERO, Vector3(0, -CANNON, 0), 0.085, 0.07, 6, FUR_PALE)
		# The cloven hoof, and the dew-claws behind.
		for k: float in [-1.0, 1.0]:
			c.prism(Vector3(k * 0.035, -CANNON + 0.02, 0.0), Vector3(k * 0.045, -CANNON - 0.04, 0.13), 0.05, 0.035, 5, HOOF)
			c.prism(Vector3(k * 0.04, -CANNON + 0.12, -0.05), Vector3(k * 0.05, -CANNON + 0.06, -0.1), 0.02, 0.01, 4, HOOF)
		_mesh(cannon, c)


static func _torso(chest: Node3D, r: RandomNumberGenerator) -> void:
	var b := LowPoly.new()
	# Waist to shoulders: a bodice of laced leather, her collarbones, a torc of bronze.
	b.prism(Vector3(0, 0.0, 0), Vector3(0, 0.55, 0), 0.36, 0.4, 10, LEATHER)
	b.ovoid(Vector3(0, 0.8, 0.02), Vector3(0.53, 0.36, 0.32), SKIN, SKIN_DARK, 4, 12)
	b.ovoid(Vector3(0, 0.62, 0.06), Vector3(0.45, 0.24, 0.3), LEATHER.lightened(0.05), LEATHER.darkened(0.2), 3, 10)
	for k in 5:
		b.box(Vector3(0, 0.12 + k * 0.1, 0.33), Vector3(0.14, 0.015, 0.015), BONE_DARK)
	b.prism(Vector3(0, 1.0, 0.0), Vector3(0, 1.06, 0.0), 0.22, 0.2, 12, BRONZE)
	b.ovoid(Vector3(0, 1.03, 0.2), Vector3(0.05, 0.05, 0.03), EYE, EYE, 2, 6) # a green stone at the torc
	# The quiver on her back, arrows in it, and her hunting spear slung across.
	b.prism(Vector3(-0.15, 0.2, -0.32), Vector3(0.12, 1.0, -0.36), 0.11, 0.12, 8, LEATHER.darkened(0.15))
	for k in 7:
		var x := -0.08 + k * 0.035 + (k % 2) * 0.01
		b.prism(Vector3(0.12 + x * 0.3, 0.95, -0.36), Vector3(0.18 + x * 0.6, 1.3, -0.38), 0.008, 0.008, 3, WOOD.lightened(0.2))
		b.turned_box(Vector3(0.18 + x * 0.6, 1.3, -0.38), Vector3(0.04, 0.09, 0.01), BONE if k % 2 else LEAF_GOLD, Basis(Vector3.FORWARD, 0.3))
	b.prism(Vector3(0.6, -0.4, -0.4), Vector3(-0.55, 1.45, -0.42), 0.025, 0.025, 6, WOOD)
	b.turned_box(Vector3(-0.62, 1.58, -0.42), Vector3(0.09, 0.32, 0.02), BONE.darkened(0.1), Basis(Vector3.FORWARD, -0.56))
	_mesh(chest, b)


static func _head(head: Node3D, r: RandomNumberGenerator) -> void:
	var h := LowPoly.new()
	h.prism(Vector3(0, -0.2, 0), Vector3(0, 0.05, 0.02), 0.13, 0.13, 8, SKIN) # her neck
	h.ovoid(Vector3(0, 0.2, 0.04), Vector3(0.19, 0.25, 0.21), SKIN, SKIN_DARK, 5, 12)
	# The mask of white bone over her brow, cheeks and nose, two hollows for the eyes.
	h.ovoid(Vector3(0, 0.27, 0.13), Vector3(0.2, 0.15, 0.13), BONE, BONE_DARK, 4, 12)
	h.prism(Vector3(0, 0.22, 0.24), Vector3(0, 0.12, 0.27), 0.04, 0.025, 5, BONE)
	for sx: float in [-1.0, 1.0]:
		h.ovoid(Vector3(sx * 0.075, 0.25, 0.235), Vector3(0.05, 0.03, 0.02), Color(0.04, 0.04, 0.03), Color(0.02, 0.02, 0.02), 2, 6)
	h.box(Vector3(0, 0.06, 0.22), Vector3(0.08, 0.012, 0.01), SKIN_DARK.darkened(0.3)) # her mouth
	# Her hair, dark and long, in braids down her back, bound with bronze.
	h.ovoid(Vector3(0, 0.3, -0.05), Vector3(0.21, 0.22, 0.2), HAIR, HAIR.darkened(0.3), 4, 10)
	for sx: float in [-0.08, 0.0, 0.08]:
		var top := Vector3(sx, 0.18, -0.16)
		for k in 6:
			h.ovoid(top + Vector3(sx * 0.3 * k, -0.12 * k, -0.04 * k), Vector3(0.045, 0.07, 0.045), HAIR.lightened(0.06 * (k % 2)), HAIR.darkened(0.3), 2, 6)
		h.prism(top + Vector3(sx * 1.8, -0.72, -0.24), top + Vector3(sx * 1.8, -0.78, -0.25), 0.04, 0.04, 6, BRONZE)
	# Her ears, long and a little pointed, as a deer's lie back.
	for sx: float in [-1.0, 1.0]:
		h.prism(Vector3(sx * 0.17, 0.25, 0.0), Vector3(sx * 0.32, 0.36, -0.12), 0.05, 0.01, 4, SKIN)
	# The antlers: a great crown, each beam sweeping up and out and back, tines forward off it, gold at
	# their tips. Wider than she is.
	for sx: float in [-1.0, 1.0]:
		var base := Vector3(sx * 0.1, 0.42, 0.02)
		var pts := [base, base + Vector3(sx * 0.22, 0.32, -0.08), base + Vector3(sx * 0.55, 0.62, -0.2), base + Vector3(sx * 0.78, 1.0, -0.22), base + Vector3(sx * 0.82, 1.38, -0.12)]
		for k in pts.size() - 1:
			h.prism(pts[k], pts[k + 1], 0.06 - k * 0.011, 0.05 - k * 0.011, 6, BONE.lerp(BONE_DARK, 0.15 * k))
		h.prism(base + Vector3(0, 0.02, 0), base + Vector3(sx * 0.04, 0.1, 0), 0.08, 0.065, 7, BONE_DARK) # the burr
		var tines := [[1, Vector3(sx * 0.05, 0.28, 0.3)], [2, Vector3(sx * 0.1, 0.34, 0.28)], [3, Vector3(sx * 0.14, 0.3, 0.22)], [2, Vector3(sx * 0.3, 0.12, -0.18)], [3, Vector3(-sx * 0.12, 0.32, 0.06)]]
		for tine: Array in tines:
			var from: Vector3 = pts[tine[0]]
			var tip: Vector3 = from + (tine[1] as Vector3)
			h.prism(from, tip, 0.032, 0.008, 5, BONE)
			h.prism(tip.lerp(from, 0.18), tip, 0.014, 0.004, 4, LEAF_GOLD.lightened(0.2))
		# A garland of leaves caught in the beams.
		for k in 4:
			FontaFlora.clump(h, pts[1].lerp(pts[2], k / 3.0) + Vector3(0, -0.03, 0.04), r.randf_range(0.08, 0.12), 0.6, LEAF.lerp(LEAF_GOLD, r.randf() * 0.4), r, 5)
	_mesh(head, h)
	var eyes := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		eyes.ovoid(Vector3(sx * 0.075, 0.25, 0.25), Vector3(0.03, 0.018, 0.01), EYE, EYE, 2, 6)
	var lit := _mesh(head, eyes, MesenllaModels.glow_material())
	lit.name = "Eyes"
	lit.set_meta("no_flash", true)
	# In the green: only her eyes, low in the undergrowth, and the ferns moving over her (animate).
	var root := head.get_parent().get_parent().get_parent().get_parent().get_parent() as Node3D
	var glint := _pivot(root, "Glint", Vector3(0, 1.0, 0.3))
	var g := LowPoly.new()
	for sx: float in [-1.0, 1.0]:
		g.ovoid(Vector3(sx * 0.14, 0, 0), Vector3(0.085, 0.04, 0.03), EYE, EYE, 2, 6)
	var shine := _mesh(glint, g, MesenllaModels.glow_material())
	shine.set_meta("no_flash", true)
	# A soft glow round each, so the eyes can be followed through the ferns at night.
	var halo := QuadMesh.new()
	halo.size = Vector2(0.55, 0.55)
	halo.material = Flare._glow(Color(EYE.r, EYE.g, EYE.b, 0.55))
	for sx: float in [-1.0, 1.0]:
		var soft := MeshInstance3D.new()
		soft.mesh = halo
		soft.position = Vector3(sx * 0.14, 0, 0.05)
		soft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		soft.set_meta("no_flash", true)
		glint.add_child(soft)
	glint.visible = false
	var rustle := CPUParticles3D.new()
	rustle.name = "Rustle"
	rustle.amount = 14
	rustle.lifetime = 1.1
	rustle.emitting = false
	rustle.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	rustle.emission_sphere_radius = 0.9
	rustle.gravity = Vector3(0, -2.0, 0)
	rustle.initial_velocity_min = 0.6
	rustle.initial_velocity_max = 1.4
	rustle.direction = Vector3.UP
	rustle.spread = 60.0
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.16, 0.1)
	var look := StandardMaterial3D.new()
	look.albedo_color = LEAF.lightened(0.15)
	look.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf.material = look
	rustle.mesh = leaf
	rustle.position = Vector3(0, 0.5, 0)
	root.add_child(rustle)


static func _arms(chest: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		var label := "L" if side < 0 else "R"
		var shoulder := _pivot(chest, "Arm" + label, Vector3(side * 0.56, 0.9, 0))
		var u := LowPoly.new()
		u.ovoid(Vector3(0, -0.02, 0), Vector3(0.18, 0.15, 0.17), FUR_PALE, FUR, 3, 8) # a pelt at the shoulder
		u.prism(Vector3.ZERO, Vector3(0, -UPPER_ARM, 0), 0.115, 0.09, 7, SKIN)
		u.prism(Vector3(0, -UPPER_ARM * 0.35, 0), Vector3(0, -UPPER_ARM * 0.45, 0), 0.125, 0.115, 8, BRONZE)
		_mesh(shoulder, u)
		var elbow := _pivot(shoulder, "Elbow", Vector3(0, -UPPER_ARM, 0))
		var f := LowPoly.new()
		f.prism(Vector3.ZERO, Vector3(0, -FOREARM, 0), 0.09, 0.07, 7, SKIN)
		f.prism(Vector3(0, -FOREARM * 0.45, 0), Vector3(0, -FOREARM * 0.95, 0), 0.1, 0.085, 8, LEATHER) # a bracer
		f.ovoid(Vector3(0, -FOREARM - 0.06, 0.02), Vector3(0.075, 0.1, 0.05), SKIN, SKIN_DARK, 2, 6) # the hand
		_mesh(elbow, f)
		var hand := _pivot(elbow, "Hand", Vector3(0, -FOREARM - 0.06, 0.02))
		if side < 0:
			# The longbow: ash, recurved at its tips, a grip of leather, a string of gut, taller than a man.
			var bow := LowPoly.new()
			var pts: Array[Vector3] = []
			for k in 9:
				var v := -1.0 + k / 4.0
				pts.append(Vector3(0, v * 1.1, 0.22 * (1.0 - v * v) - 0.04 * pow(absf(v), 6) * 4.0))
			for k in 8:
				bow.prism(pts[k], pts[k + 1], 0.04 - absf(k - 3.5) * 0.004, 0.04 - absf(k - 2.5) * 0.004, 6, WOOD.lerp(WOOD.darkened(0.3), (k % 2) * 0.3))
			bow.prism(Vector3(0, -0.1, 0.22), Vector3(0, 0.1, 0.22), 0.05, 0.05, 7, LEATHER)
			_mesh(hand, bow)
			var string := _pivot(hand, "String", Vector3.ZERO)
			var s := LowPoly.new()
			s.prism(Vector3(0, 1.1, -0.04), Vector3(0, -1.1, -0.04), 0.006, 0.006, 3, BONE)
			_mesh(string, s)


static func _cloak(chest: Node3D, r: RandomNumberGenerator) -> void:
	# Three falls of it from her shoulders to her hocks: pelts sewn over with leaves, each its own pivot
	# so it swings as she runs.
	for k in 3:
		var x := (k - 1) * 0.3
		var fall := _pivot(chest, "Cloak%d" % k, Vector3(x * 1.2, 0.98, -0.36))
		var c := LowPoly.new()
		c.turned_box(Vector3(0, -0.95, -0.02), Vector3(0.46, 1.9, 0.04), FUR if k != 1 else FUR_DARK, Basis(Vector3.UP, (k - 1) * -0.25))
		for q in 9:
			var at := Vector3(r.randf_range(-0.16, 0.16), -r.randf_range(0.1, 1.8), -0.06)
			FontaFlora.clump(c, at, r.randf_range(0.11, 0.17), 0.45, LEAF.lerp(LEAF_DARK, r.randf()).lerp(LEAF_GOLD, r.randf() * 0.25), r, 5)
		for q in 3:
			c.prism(Vector3((q - 1) * 0.12, -1.85, -0.03), Vector3((q - 1) * 0.14, -2.12, -0.05), 0.05, 0.01, 4, FUR_DARK)
		_mesh(fall, c)


# --- Moving ----------------------------------------------------------------------------------------

static func _set_leg(rig: Node3D, label: String, thigh: float, shank: float, cannon: float) -> void:
	var leg := rig.get_node("Hips/Leg" + label) as Node3D
	leg.rotation.x = thigh
	(leg.get_node("Shank") as Node3D).rotation.x = shank
	(leg.get_node("Shank/Cannon") as Node3D).rotation.x = cannon


static func _set_arm(rig: Node3D, label: String, up: Vector3, elbow: float) -> void:
	var arm := rig.get_node("Hips/Chest/Arm" + label) as Node3D
	arm.rotation = up
	(arm.get_node("Elbow") as Node3D).rotation.x = elbow


## Each frame: her gait from how fast she moves, and over it whatever she is doing.
static func animate(z: Zombie, root: Node3D, _delta: float, moving: float, clock: float, act: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var hips := rig.get_node("Hips") as Node3D
	var chest := hips.get_node("Chest") as Node3D
	var head := chest.get_node("Neck/Head") as Node3D
	var state := z._current_anim
	var warn := z.is_warning()
	var run := clampf(moving / 6.0, 0.0, 1.0)
	if state in ["m_charge", "m_beast"]:
		run = 1.0
	# The gait: a deer's legs (the stifle forward, the hock back), a long stride, her body rising and
	# falling with it.
	var stride := clock * lerpf(4.0, 7.5, run)
	var swing := sin(stride) * lerpf(0.0, 0.75, minf(1.0, run * 3.0))
	for side: float in [-1.0, 1.0]:
		var s := swing * side
		var lift := maxf(0.0, -sin(stride) * side) * run
		_set_leg(rig, "L" if side < 0 else "R", -0.35 + s * 0.9, 0.8 + lift * 0.7, -0.62 - lift * 0.35 + s * 0.15)
	hips.position.y = HIP - 0.12 + absf(cos(stride)) * 0.1 * run + sin(clock * 1.4) * 0.015
	hips.rotation = Vector3(0.0, swing * 0.12, 0.0)
	chest.rotation = Vector3(0.08 * run + sin(clock * 1.4) * 0.02, -swing * 0.18, 0.0)
	head.rotation = Vector3(-0.05 * run, swing * 0.08, 0.0)
	_set_arm(rig, "L", Vector3(-swing * 0.5 * run + 0.1, 0.0, -0.18), -0.25 - 0.3 * run)
	_set_arm(rig, "R", Vector3(swing * 0.5 * run + 0.05, 0.0, 0.18), -0.3 - 0.3 * run)
	(rig.get_node("Hips/Chest/ArmL/Elbow/Hand") as Node3D).rotation = Vector3(-0.2, 0.0, 0.0)
	for k in 3:
		(chest.get_node("Cloak%d" % k) as Node3D).rotation = Vector3(0.12 + 0.6 * run + sin(clock * 3.0 + k) * (0.04 + 0.08 * run), 0.0, (k - 1) * 0.08 * run)
	rig.position = Vector3.ZERO
	rig.rotation = Vector3.ZERO
	rig.visible = true
	match state:
		"m_rise":
			# Out of the undergrowth: up from a crouch, the head last. At the Heart Oak, the same kneel
			# held, in light.
			var up := smoothstep(0.2, RISE_TIME, act) if not warn else 0.0
			_kneel(rig, 1.0 - up)
			head.rotation.x = 0.6 * (1.0 - up)
		"m_cast":
			# The Volley: the bow raised to the sky in her left hand, her right drawing to her cheek; then
			# loosed, the right hand flung back.
			var draw := smoothstep(0.0, 0.6, act) if warn else 1.0
			var loosed := smoothstep(0.0, 0.15, act) if not warn else 0.0
			_set_arm(rig, "L", Vector3(-2.2 * draw - 0.2, -0.3 * draw, -0.25), -0.05)
			_set_arm(rig, "R", Vector3(-2.0 * draw + 0.6 * loosed, 0.5 * draw, 0.35 + 0.4 * loosed), -2.0 * draw * (1.0 - loosed) - 0.2)
			chest.rotation.x = -0.35 * draw
			head.rotation.x = -0.45 * draw
			(rig.get_node("Hips/Chest/ArmL/Elbow/Hand/String") as Node3D).position.z = -0.28 * draw * (1.0 - loosed)
		"m_rear":
			# Head lowered, antlers forward, crouched, a fore-hoof pawing.
			var low := smoothstep(0.0, 0.4, act)
			chest.rotation.x = 0.55 * low
			head.rotation.x = 0.75 * low
			hips.position.y -= 0.25 * low
			_set_leg(rig, "R", -0.6 - absf(sin(act * 9.0)) * 0.5 * low, 1.1, -0.8)
			_set_arm(rig, "L", Vector3(0.5 * low, 0.0, -0.3), -0.6)
			_set_arm(rig, "R", Vector3(0.5 * low, 0.0, 0.3), -0.6)
		"m_charge":
			chest.rotation.x = 0.6
			head.rotation.x = 0.8
			_set_arm(rig, "L", Vector3(0.9, 0.0, -0.4), -0.9)
			_set_arm(rig, "R", Vector3(0.9, 0.0, 0.4), -0.9)
		"m_stag":
			# Struck against a trunk: rocked back, her head shaking, stumbling.
			chest.rotation.x = -0.35 + sin(act * 3.0) * 0.1
			head.rotation = Vector3(-0.3, sin(act * 13.0) * 0.35 * exp(-act * 0.8), sin(act * 9.0) * 0.2)
			hips.rotation.z = sin(act * 4.0) * 0.08
			_set_arm(rig, "R", Vector3(-1.4, 0.4, 0.3), -1.5) # a hand to her brow
		"m_slam":
			# Down on one knee, her right palm on the earth.
			var down := smoothstep(0.0, 0.5, act)
			_kneel(rig, down)
			chest.rotation.x = 0.45 * down
			_set_arm(rig, "R", Vector3(0.9 * down, 0.0, 0.25), -0.15)
		"m_howl":
			# Tall, the horn raised to her lips in her right hand, her left arm out with the bow.
			var up := smoothstep(0.0, 0.5, act)
			chest.rotation.x = -0.22 * up
			head.rotation.x = -0.35 * up
			_set_arm(rig, "R", Vector3(-1.5 * up, 0.55 * up, 0.2), -1.9 * up)
			_set_arm(rig, "L", Vector3(-0.4 * up, 0.0, -0.9 * up), -0.1)
			if warn:
				chest.rotation.z = sin(act * 23.0) * 0.012 # the breath shaking in her
		"m_sink":
			# Down into the undergrowth, and gone (VenaMind keeps her there; only her eyes show).
			var low := smoothstep(0.0, 0.6, act)
			_kneel(rig, low)
			rig.position.y = -2.4 * smoothstep(0.35, 0.9, act)
			rig.visible = act < 0.9
		"m_lunge":
			# The pounce: low, then flung forward and up, arms out.
			var spring := smoothstep(0.0, 0.25, act)
			chest.rotation.x = 0.7 * spring
			head.rotation.x = 0.3 * spring
			_set_arm(rig, "L", Vector3(-1.2 * spring, 0.0, -0.5), -0.3)
			_set_arm(rig, "R", Vector3(-1.2 * spring, 0.0, 0.5), -0.3)
			rig.position.y = sin(clampf(act / 0.55, 0.0, 1.0) * PI) * 1.4
		"m_beast":
			chest.rotation.x = 0.45
			for k in 3:
				(chest.get_node("Cloak%d" % k) as Node3D).rotation.x = 1.0 + sin(clock * 9.0 + k) * 0.12
	# Her eyes glint, brighter as she warns.
	var eyes := head.get_node("Eyes") as Node3D
	eyes.scale = Vector3.ONE * (1.0 + (0.5 if warn else 0.0) + 0.1 * sin(clock * 4.0))
	# Gone into the green: her eyes low in the ferns, blinking now and then, and the ferns moving.
	var hidden := state == "m_sink" and act >= 0.9
	var glint := root.get_node("Glint") as Node3D
	glint.visible = hidden and fmod(clock, 2.7) > 0.18
	# (She goes under the ferns without walking: whether she moves is seen from where she was.)
	var was: Vector3 = root.get_meta("green_at", z.position)
	root.set_meta("green_at", z.position)
	(root.get_node("Rustle") as CPUParticles3D).emitting = hidden and (moving > 0.5 or was.distance_to(z.position) > 0.01)
	# Fleeing: she leaves a trail of light on the ground behind her, on every phone (World.selva_trail).
	if state == "m_beast" and z.world:
		var last: Vector3 = root.get_meta("trail_at", Vector3.INF)
		if last == Vector3.INF or last.distance_to(z.position) > TRAIL_STEP:
			root.set_meta("trail_at", z.position)
			z.world.selva_trail(z.position)


## Down on one knee (`k` from 0 standing to 1 kneeling): the left leg folded under, the right planted.
static func _kneel(rig: Node3D, k: float) -> void:
	var hips := rig.get_node("Hips") as Node3D
	hips.position.y = lerpf(hips.position.y, HIP - 0.95, k)
	_set_leg(rig, "L", lerpf(-0.35, 0.35, k), lerpf(0.8, 2.3, k), lerpf(-0.62, -1.4, k))
	_set_leg(rig, "R", lerpf(-0.35, -1.3, k), lerpf(0.8, 1.6, k), lerpf(-0.62, -0.5, k))


## Every joint back to where it was built (a flight's flung cloak, a lowered head), so her fall starts
## from standing.
static func begin_death(_z: Zombie, root: Node3D) -> void:
	for n in root.find_children("*", "Node3D", true, false):
		if n.has_meta("rest"):
			(n as Node3D).transform = n.get_meta("rest")
	(root.get_node("Glint") as Node3D).visible = false
	(root.get_node("Rustle") as CPUParticles3D).emitting = false


## Her death, `t` seconds in: she staggers, sinks to her knees, her head bows under the antlers and she
## falls on her side; she lies still a moment, and then the forest takes her back: she sinks into the
## floor in a swirl of green and golden leaves.
static func fall(z: Zombie, root: Node3D, t: float) -> void:
	var rig := root.get_node("Rig") as Node3D
	var chest := rig.get_node("Hips/Chest") as Node3D
	var head := chest.get_node("Neck/Head") as Node3D
	# A stagger back, then down on her knees.
	var reel := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.35, 0.8, t))
	var down := smoothstep(0.4, 1.4, t)
	_kneel(rig, down)
	_set_leg(rig, "R", lerpf(-0.35, 0.4, down), lerpf(0.8, 2.3, down), -1.4 * down)
	(rig.get_node("Hips") as Node3D).position.y = lerpf(HIP - 0.12, HIP - 1.15, down)
	chest.rotation.x = -0.4 * reel + 0.5 * down
	head.rotation.x = -0.5 * reel + 0.7 * smoothstep(1.0, 2.0, t)
	_set_arm(rig, "L", Vector3(0.3 * down, 0.0, -0.2 - 0.6 * reel), -0.2)
	_set_arm(rig, "R", Vector3(0.3 * down, 0.0, 0.2 + 0.6 * reel), -0.2)
	# Over on her side, slowly, the way something heavy goes down.
	var over := ease(smoothstep(1.6, 2.6, t), 1.6)
	rig.rotation.z = -1.3 * over
	rig.position = Vector3(0.55 * over, 0.25 * over, 0.0)
	_set_arm(rig, "L", Vector3(0.3 * down - 0.9 * over, 0.0, -0.2 - 0.9 * over), -0.2)
	# Taken back into the forest floor.
	var sink := smoothstep(3.3, DEATH_TIME - 0.2, t)
	rig.position.y -= 3.4 * sink
	rig.visible = sink < 0.99
	for k in 5:
		var mark := "did_leaves_%d" % k
		if t >= 3.1 + k * 0.42 and not root.has_meta(mark):
			root.set_meta(mark, true)
			var spot := z.position + z.global_basis * Vector3(0.6 - k * 0.35, 0.4 + k * 0.15, 0.0)
			z.world.fx_gore(spot, LEAF_GOLD if k % 2 else LEAF)
			z.world.fx_gore(spot + Vector3.UP * 0.5, LEAF if k % 2 else LEAF_GOLD)
