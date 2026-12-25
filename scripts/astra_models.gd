class_name AstraModels
## Those who hold Astravale (docs/ASTRAVALE.md): porcelain, gold and light, made by nobody living, never a
## body and never a clockwork. Plates that do not touch, a dark between them, a light at the heart. All on
## pivots, facing +Z, their legs planted by where the foot is going rather than swung; what each does is in
## Zombie._current_anim (AstraMind), the same on every phone. They do not fall: they break (shatter).
##   warden    the line: a tower shield of light on one arm, a glaive in the other hand
##   lumen     the archer: no legs, a skirt of petals, a hoop of gold taller than itself for a bow
##   glasswing a bird of cut glass, in flocks
##   prism     a duellist folded out of three-sided glass, two blades for arms
##   cantor    a bell with a face, a halo, and notes that go round it
##   colossus  the region itself, stood up: boulders and pillars with light in the joints
##   skyray    a manta of glass and gold that hunts ships
##   ward_stone  what holds a region: a stone of light in a gold claw
##   astrarch  the last ruler (AstrarchModel)

const KINDS := ["warden", "lumen", "glasswing", "prism", "cantor", "colossus", "skyray", "ward_stone", "astrarch"]
const DEATH_TIMES := {"warden": 2.4, "lumen": 2.3, "glasswing": 1.4, "prism": 2.2, "cantor": 2.4, "colossus": 4.2, "skyray": 3.2, "ward_stone": 2.6, "astrarch": 6.0}
const PORCELAIN := Color(0.8, 0.78, 0.84)
const SHADE := Color(0.54, 0.5, 0.68)
const GOLD := Color(0.9, 0.67, 0.3)
const PALE_GOLD := Color(1.0, 0.86, 0.56)
const NIGHT := Color(0.1, 0.1, 0.24)
const HEAT := Color(1.0, 0.28, 0.42) # the light in everything that is against you
const OURS := Color(0.42, 1.0, 0.7) # and in what has woken for you
const THIGH := 0.56
const SHANK := 0.6
const HIP := 1.1

static var _meshes := {}
static var _light: ShaderMaterial


static func light_material() -> ShaderMaterial:
	if _light == null:
		_light = ShaderMaterial.new()
		_light.shader = load("res://assets/shaders/ward_light.gdshader")
	return _light


## Held light has a look of its own for each body, told only of what changes. (Not an instance's parameters: those
## live in the block all shaders share, which must not be written every frame, LL-108.)
static func _lit(light: Node, what: String, value: float) -> void:
	var m := (light as GeometryInstance3D).material_override as ShaderMaterial
	if m == null:
		return
	if m == _light:
		m = _light.duplicate() as ShaderMaterial
		(light as GeometryInstance3D).material_override = m
	if absf(float(m.get_meta(what, 0.0)) - value) >= 0.01:
		m.set_meta(what, value)
		m.set_shader_parameter(what, value)


static func _mesh(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		var l := MagitechLook.fine()
		build.call(l)
		var m := l.commit()
		_meshes[key] = m
	return _meshes[key]


## `look`: "body" (lit), "crystal" (its own light) or "light" (a shape of held light).
static func _part(parent: Node3D, key: String, build: Callable, look := "body", at := Vector3.ZERO, label := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(key, build)
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = MagitechLook.crystal_material() if look == "crystal" else light_material() if look == "light" else LowPoly.body_material()
	if label != "":
		mi.name = label
	if look == "light":
		mi.set_meta("no_flash", true)
	parent.add_child(mi)
	return mi


static func _pivot(parent: Node3D, at: Vector3, label: String) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.name = label
	parent.add_child(n)
	return n


## A plate: a shell of porcelain with a gold edge below it.
static func _plate(l: LowPoly, at: Vector3, size: Vector3, turn := Basis.IDENTITY, col := PORCELAIN) -> void:
	l.ovoid(at, size, col, SHADE, 5, 9, turn)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"warden": _build_warden(root, HEAT)
		"lumen": _build_lumen(root)
		"glasswing": _build_glasswing(root)
		"prism": _build_prism(root)
		"cantor": _build_cantor(root)
		"colossus": _build_colossus(root)
		"skyray": _build_skyray(root)
		"ward_stone": _build_ward(root)
		"astrarch": AstrarchModel.build(root)
	return root


# --- The Warden -----------------------------------------------------------------------------------------

static func _build_warden(root: Node3D, heat: Color) -> void:
	var hue := heat.to_html(false)
	var hips := _pivot(root, Vector3(0, HIP, 0), "Hips")
	_part(hips, "w_hips", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.03, 0), Vector3(0.2, 0.15, 0.16), NIGHT, NIGHT.darkened(0.3), 4, 8)
		l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.17, 0), 0.23, 0.24, 9, GOLD)
		for k in 5: # tassets, hung from the belt
			var a := -1.2 + k * 0.6
			var out := Vector3(sin(a), 0, cos(a))
			l.leaf(out * 0.24 + Vector3(-out.z, 0, out.x) * -0.09 + Vector3.UP * 0.1, out * 0.24 + Vector3(-out.z, 0, out.x) * 0.09 + Vector3.UP * 0.1, out * 0.36 + Vector3.DOWN * 0.3, PORCELAIN if k % 2 == 0 else SHADE)
			l.leaf(out * 0.23 + Vector3(-out.z, 0, out.x) * 0.09 + Vector3.UP * 0.1, out * 0.23 + Vector3(-out.z, 0, out.x) * -0.09 + Vector3.UP * 0.1, out * 0.35 + Vector3.DOWN * 0.3, SHADE)
			l.prism(out * 0.36 + Vector3.DOWN * 0.26, out * 0.37 + Vector3.DOWN * 0.36, 0.018, 0.0, 4, GOLD)
		pass)
	var chest := _pivot(hips, Vector3(0, 0.2, 0), "Chest")
	_part(chest, "w_chest", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.24, 0), 0.13, 0.17, 8, NIGHT)
		for s: float in [-1.0, 1.0]: # the cuirass, in two halves that do not meet
			l.ovoid(Vector3(s * 0.15, 0.44, 0.03), Vector3(0.2, 0.27, 0.21), PORCELAIN, SHADE, 6, 9)
			MagitechLook.vane(l, [Vector3(s * 0.06, 0.2, 0.2), Vector3(s * 0.19, 0.36, 0.25), Vector3(s * 0.26, 0.62, 0.14)], 0.026, GOLD)
			MagitechLook.vane(l, [Vector3(s * 0.08, 0.3, -0.18), Vector3(s * 0.2, 0.62, -0.28), Vector3(s * 0.3, 1.0, -0.3)], 0.04, GOLD)
		l.ovoid(Vector3(0, 0.42, -0.09), Vector3(0.24, 0.26, 0.14), SHADE, NIGHT, 5, 8)
		l.prism(Vector3(0, 0.66, 0), Vector3(0, 0.73, 0), 0.2, 0.13, 9, GOLD))
	_part(chest, "w_core_" + hue, func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0.44, 0.2), Vector3.UP, 0.34, 0.055, heat)
		l.box(Vector3(0, 0.42, 0.02), Vector3(0.05, 0.4, 0.3), heat.darkened(0.25)), "crystal")
	var head := _pivot(chest, Vector3(0, 0.83, 0.02), "Head")
	_part(head, "w_head", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.0, 0), 0.06, 0.07, 6, NIGHT)
		for s: float in [-1.0, 1.0]: # a helm split down the face, the light behind it
			l.ovoid(Vector3(s * 0.065, 0.13, 0.0), Vector3(0.105, 0.21, 0.17), PORCELAIN, SHADE, 6, 8)
			MagitechLook.vane(l, [Vector3(s * 0.05, 0.27, 0.12), Vector3(s * 0.13, 0.4, -0.02), Vector3(s * 0.22, 0.5, -0.24)], 0.03, GOLD)
		MagitechLook.vane(l, [Vector3(0, 0.22, 0.19), Vector3(0, 0.42, 0.06), Vector3(0, 0.5, -0.18)], 0.035, GOLD)
		MagitechLook.ring(l, Vector3(0, 0.16, -0.16), Vector3.BACK, 0.3, 0.014, PALE_GOLD, 20))
	_part(head, "w_eyes_" + hue, func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.13, 0.1), Vector3(0.03, 0.26, 0.12), heat.lightened(0.35))
		l.box(Vector3(0, 0.16, 0.12), Vector3(0.13, 0.026, 0.08), heat.lightened(0.35)), "crystal")
	for s: float in [-1.0, 1.0]:
		var side := "L" if s > 0.0 else "R"
		var arm := _pivot(chest, Vector3(s * 0.36, 0.6, 0), "Arm" + side)
		_part(arm, "w_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.03, 0), Vector3(0.16, 0.15, 0.17), PORCELAIN, SHADE, 5, 9)
			l.prism(Vector3(0, -0.05, 0), Vector3(0, -0.1, 0), 0.155, 0.13, 9, GOLD)
			l.prism(Vector3(0, -0.06, 0), Vector3(0, -0.36, 0), 0.062, 0.05, 6, NIGHT))
		var fore := _pivot(arm, Vector3(0, -0.38, 0), "Fore")
		_part(fore, "w_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0, 0), Vector3(0.065, 0.065, 0.065), GOLD, GOLD.darkened(0.3), 4, 7)
			l.prism(Vector3(0, -0.04, 0), Vector3(0, -0.33, 0), 0.05, 0.085, 7, PORCELAIN)
			l.prism(Vector3(0, -0.33, 0), Vector3(0, -0.36, 0), 0.095, 0.08, 7, GOLD)
			l.box(Vector3(0, -0.41, 0), Vector3(0.07, 0.1, 0.09), NIGHT))
		var hand := _pivot(fore, Vector3(0, -0.4, 0), "Hand")
		if s > 0.0:
			var shield := _pivot(hand, Vector3(0.05, 0.0, 0.12), "Shield")
			_part(shield, "w_shield_frame", func(l: LowPoly) -> void:
				MagitechLook.vane(l, [Vector3(0, -0.2, 0.0), Vector3(0, 0.5, 0.05), Vector3(0, 1.12, 0.0)], 0.04, GOLD)
				MagitechLook.vane(l, [Vector3(0, 0.1, 0.02), Vector3(0, -0.5, 0.04), Vector3(0, -1.02, -0.02)], 0.045, GOLD)
				for g: float in [-1.0, 1.0]:
					MagitechLook.vane(l, [Vector3(g * 0.05, 0.0, 0.04), Vector3(g * 0.3, 0.14, 0.02), Vector3(g * 0.52, 0.5, -0.08)], 0.036, GOLD)
					MagitechLook.vane(l, [Vector3(g * 0.05, -0.06, 0.04), Vector3(g * 0.28, -0.24, 0.02), Vector3(g * 0.46, -0.5, -0.08)], 0.032, GOLD)
				pass)
			_part(shield, "w_shield_" + hue, func(l: LowPoly) -> void:
				var rows := [[1.0, 0.16], [0.78, 0.46], [0.3, 0.55], [-0.3, 0.5], [-0.7, 0.32], [-0.98, 0.04]]
				for r in rows.size() - 1:
					for q in 4:
						var x0 := lerpf(-1.0, 1.0, q / 4.0)
						var x1 := lerpf(-1.0, 1.0, (q + 1) / 4.0)
						var a := Vector3(x0 * float(rows[r][1]), rows[r][0], 0.07 - x0 * x0 * 0.13)
						var b := Vector3(x1 * float(rows[r][1]), rows[r][0], 0.07 - x1 * x1 * 0.13)
						var c := Vector3(x1 * float(rows[r + 1][1]), rows[r + 1][0], 0.07 - x1 * x1 * 0.13)
						var d := Vector3(x0 * float(rows[r + 1][1]), rows[r + 1][0], 0.07 - x0 * x0 * 0.13)
						l._tri(a, b, c, Vector3(0, 0, -5), heat.lightened(0.25))
						l._tri(a, c, d, Vector3(0, 0, -5), heat.lightened(0.25))
				pass, "light", Vector3.ZERO, "Light")
		else:
			var glaive := _pivot(hand, Vector3.ZERO, "Glaive")
			_part(glaive, "w_glaive", func(l: LowPoly) -> void:
				l.prism(Vector3(0, 0, -0.75), Vector3(0, 0, 0.72), 0.022, 0.022, 6, GOLD)
				l.prism(Vector3(0, 0, -0.75), Vector3(0, 0, -0.92), 0.035, 0.0, 5, GOLD)
				MagitechLook.vane(l, [Vector3(0, 0.02, 0.62), Vector3(0, 0.14, 0.76), Vector3(0, 0.13, 0.96)], 0.03, GOLD)
				MagitechLook.vane(l, [Vector3(0, -0.02, 0.62), Vector3(0, -0.12, 0.74), Vector3(0, -0.07, 0.9)], 0.026, GOLD))
			_part(glaive, "w_blade_" + hue, func(l: LowPoly) -> void:
				l.gable(Vector3(0, 0.1, 0.8), Vector3(0, -0.06, 0.74), Vector3(0, 0.02, 1.62), heat.lightened(0.3))
				MagitechLook.gem(l, Vector3(0, 0.03, 1.05), Vector3.BACK, 1.05, 0.045, heat, 4), "crystal")
	for s: float in [-1.0, 1.0]:
		_leg(root, "L" if s > 0.0 else "R", s * 0.15)


static func _leg(root: Node3D, side: String, x: float) -> void:
	var thigh := _pivot(root, Vector3(x, HIP - 0.04, 0), "Thigh" + side)
	_part(thigh, "w_thigh", func(l: LowPoly) -> void:
		l.prism(Vector3.ZERO, Vector3(0, -THIGH, 0), 0.07, 0.05, 6, NIGHT)
		l.ovoid(Vector3(0, -0.24, 0.035), Vector3(0.1, 0.25, 0.1), PORCELAIN, SHADE, 5, 8)
		l.prism(Vector3(0, -0.45, 0.02), Vector3(0, -0.48, 0.02), 0.085, 0.075, 8, GOLD))
	var shank := _pivot(thigh, Vector3(0, -THIGH, 0), "Shank")
	_part(shank, "w_shank", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0, 0.03), Vector3(0.075, 0.085, 0.08), GOLD, GOLD.darkened(0.3), 4, 7)
		l.prism(Vector3.ZERO, Vector3(0, -SHANK + 0.05, 0), 0.05, 0.04, 6, NIGHT)
		l.ovoid(Vector3(0, -0.27, 0.03), Vector3(0.09, 0.27, 0.1), PORCELAIN, SHADE, 5, 8))
	var foot := _pivot(shank, Vector3(0, -SHANK, 0), "Foot")
	_part(foot, "w_foot", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.05, -0.08), Vector3(0, 0.03, 0.2), 0.065, 0.045, 6, PORCELAIN)
		l.prism(Vector3(0, 0.03, 0.2), Vector3(0, 0.015, 0.3), 0.045, 0.0, 6, GOLD)
		l.prism(Vector3(0, 0.03, -0.06), Vector3(0, 0.02, -0.19), 0.04, 0.0, 5, GOLD))


## Puts a leg's foot at (forward, up) under its hip: thigh and shank bent to reach it, the knee ahead.
static func reach_leg(root: Node3D, side: String, foot: Vector2, toe: float, hip := HIP - 0.04, thigh_l := THIGH, shank_l := SHANK) -> void:
	var thigh := root.get_node("Thigh" + side) as Node3D
	var shank := thigh.get_node("Shank") as Node3D
	var drop := Vector2(foot.x, foot.y - (thigh.position.y if thigh.position.y > 0.0 else hip))
	var d := clampf(drop.length(), 0.12, thigh_l + shank_l - 0.004)
	var lean := atan2(drop.x, -drop.y)
	var at_hip := acos(clampf((thigh_l * thigh_l + d * d - shank_l * shank_l) / (2.0 * thigh_l * d), -1.0, 1.0))
	var at_knee := acos(clampf((thigh_l * thigh_l + shank_l * shank_l - d * d) / (2.0 * thigh_l * shank_l), -1.0, 1.0))
	thigh.rotation.x = -(lean + at_hip)
	shank.rotation.x = PI - at_knee
	(shank.get_node("Foot") as Node3D).rotation.x = -(thigh.rotation.x + shank.rotation.x) + toe


## A stride: where a foot is, `phase` of the way through its step (0 to 1): on the ground for the first
## part, going back with it, then lifted and carried forward.
static func stride(phase: float, long: float, high: float) -> Vector3: # forward, up, toe
	const DOWN := 0.58
	var p := fposmod(phase, 1.0)
	if p < DOWN:
		return Vector3(lerpf(long * 0.5, -long * 0.5, p / DOWN), 0.0, 0.0)
	var t := (p - DOWN) / (1.0 - DOWN)
	return Vector3(lerpf(-long * 0.5, long * 0.5, t * t * (3.0 - 2.0 * t)), sin(t * PI) * high, sin(t * PI) * 0.5 - (1.0 - t) * 0.3)


static func _ease(n: Node3D, turn: Vector3, k: float) -> void:
	n.rotation = Vector3(lerp_angle(n.rotation.x, turn.x, k), lerp_angle(n.rotation.y, turn.y, k), lerp_angle(n.rotation.z, turn.z, k))


## How a Warden stands and moves. `state`: "" (by `speed`, metres a second), "m_rear" (glaive drawn back),
## "m_swipe" (the blow), "m_slam" (the shield planted), "m_charge" (behind the shield), "m_stag"
## (its shield just broken), "m_sink" (asleep: a statue).
static func pose_warden(root: Node3D, state: String, act_t: float, t: float, speed: float, delta: float) -> void:
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / 1.5, 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / 3.2, 0.0, 1.0)
	var hips := root.get_node("Hips") as Node3D
	var chest := hips.get_node("Chest") as Node3D
	var head := chest.get_node("Head") as Node3D
	var arm_l := chest.get_node("ArmL") as Node3D
	var arm_r := chest.get_node("ArmR") as Node3D
	var fore_l := arm_l.get_node("Fore") as Node3D
	var fore_r := arm_r.get_node("Fore") as Node3D
	var shield := fore_l.get_node("Hand/Shield") as Node3D
	var glaive := fore_r.get_node("Hand/Glaive") as Node3D
	var breath := sin(t * 1.4) * 0.02
	var crouch := 0.05 + 0.03 * pace + absf(sin(step * TAU)) * 0.035 * pace
	var lean := Vector3(0.1 + 0.16 * pace, 0.0, 0.0)
	var k := minf(1.0, delta * 11.0)
	# At rest: the shield before it, the glaive upright at its side.
	var up_l := Vector3(-0.75, 0.0, -0.12)
	var bend_l := Vector3(-0.95, 0.0, -0.45)
	var up_r := Vector3(0.1 - sin(step * TAU) * 0.3 * pace, 0.0, -0.22)
	var bend_r := Vector3(-1.15, 0.0, 0.0)
	var blade := Vector3(-0.35, 0.0, 0.0)
	var split := 0.0
	var turn := 0.0
	match state:
		"m_rear":
			up_r = Vector3(-1.9, -0.5, -0.7)
			bend_r = Vector3(-1.5, 0, 0)
			blade = Vector3(-0.9, 0, 0)
			turn = -0.55
			lean = Vector3(-0.05, 0, 0)
			split = 0.24
			crouch = 0.12
		"m_swipe":
			var s := clampf(act_t / 0.22, 0.0, 1.0)
			up_r = Vector3(lerpf(-1.9, -0.55, s), lerpf(-0.5, 0.7, s), lerpf(-0.7, 0.1, s))
			bend_r = Vector3(lerpf(-1.5, -0.15, s), 0, 0)
			blade = Vector3(lerpf(-0.9, -0.15, s), 0, 0)
			turn = lerpf(-0.55, 0.6, s)
			lean = Vector3(0.38, 0, 0)
			split = 0.34
			crouch = 0.2
			k = minf(1.0, delta * 26.0)
		"m_slam":
			var s := clampf(act_t / 0.7, 0.0, 1.0)
			up_l = Vector3(lerpf(-2.4, -0.9, smoothstep(0.75, 1.0, s)), 0.1, 0.1)
			bend_l = Vector3(lerpf(-1.4, -0.55, smoothstep(0.75, 1.0, s)), 0.1, 0)
			crouch = lerpf(0.02, 0.34, smoothstep(0.75, 1.0, s))
			lean = Vector3(lerpf(-0.2, 0.4, smoothstep(0.75, 1.0, s)), 0, 0)
			split = 0.3
		"m_charge":
			up_l = Vector3(-1.15, 0.05, 0.05)
			bend_l = Vector3(-0.7, 0.1, 0)
			lean = Vector3(0.52, 0, 0)
			up_r = Vector3(0.6, 0, -0.35)
			crouch = 0.16
		"m_stag":
			var s := sin(act_t * 17.0) * exp(-act_t * 3.0)
			up_l = Vector3(-0.2, 0.9, 0.9)
			bend_l = Vector3(-0.3, 0, 0)
			up_r = Vector3(0.4, 0, -0.7)
			lean = Vector3(-0.38, 0.0, s * 0.3)
			crouch = 0.18
			split = -0.3
		"m_sink":
			up_l = Vector3(-0.35, 0.1, 0.1)
			bend_l = Vector3(-0.85, 0.3, 0)
			up_r = Vector3(-0.35, 0, -0.1)
			bend_r = Vector3(-1.0, 0, 0)
			blade = Vector3(-0.22, 0, 0)
			lean = Vector3(0.06, 0, 0)
			crouch = 0.03
			breath = 0.0
	hips.position = hips.position.lerp(Vector3(sin(step * TAU) * 0.03 * pace, HIP - crouch, 0.0), k)
	_ease(hips, Vector3(lean.x * 0.35, sin(step * TAU) * 0.12 * pace + turn * 0.4, lean.z), k)
	_ease(chest, Vector3(lean.x * 0.65 + breath, turn * 0.6 - sin(step * TAU) * 0.16 * pace, 0), k)
	_ease(head, Vector3(-lean.x * 0.75 + (0.34 if state == "m_sink" else 0.0), -turn * 0.8, sin(t * 0.7) * 0.03), k)
	_ease(arm_l, up_l, k)
	_ease(fore_l, bend_l, k)
	_ease(arm_r, up_r, k)
	_ease(fore_r, bend_r, k)
	# The shield stays upright and square to the front whatever the arm does.
	var held := (hips.basis * chest.basis * arm_l.basis * fore_l.basis).orthonormalized()
	shield.basis = held.inverse() * Basis.from_euler(Vector3(lean.x * 0.3 + (0.5 if state == "m_stag" else 0.0), 0, 0))
	shield.position = held.inverse() * Vector3(-0.1, -0.05, 0.2) # held across the body, clear of the hand
	_ease(glaive, blade + Vector3(-0.0, 0, 0), k)
	if state in ["", "m_sink", "m_charge", "m_slam"]:
		var hand := (hips.basis * chest.basis * arm_r.basis * fore_r.basis).orthonormalized()
		glaive.basis = glaive.basis.slerp((hand.inverse() * Basis.from_euler(Vector3(-PI * 0.5 + 0.12 + 0.35 * pace, 0, 0))).orthonormalized(), k)
	for n in 2:
		var side := "L" if n == 0 else "R"
		var thigh := root.get_node("Thigh" + side) as Node3D
		thigh.position = Vector3(thigh.position.x, hips.position.y - 0.04, 0)
		var foot := stride(step + 0.5 * n, minf(speed * 0.42, 1.15), 0.24) if speed > 0.15 else Vector3((0.1 + split) * (1.0 if n == 0 else -1.0), 0, 0)
		var was: Vector3 = root.get_meta("foot" + side, foot)
		foot = was.lerp(foot, 1.0 if speed > 0.15 else minf(1.0, delta * 9.0))
		root.set_meta("foot" + side, foot)
		reach_leg(root, side, Vector2(foot.x, foot.y + 0.04), foot.z)


## The same body carved and asleep, on a plinth: one mesh, for the Court's files.
static func statue_mesh() -> ArrayMesh:
	if not _meshes.has("statue"):
		var root := Node3D.new()
		_build_warden(root, HEAT)
		for i in 40:
			pose_warden(root, "m_sink", 1.0, 0.0, 0.0, 0.1)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			if mi.has_meta("no_flash") or mi.material_override == MagitechLook.crystal_material():
				continue # no light in it
			var xf := mi.transform
			var up := mi.get_parent() as Node3D
			while up != null and up != root:
				xf = up.transform * xf
				up = up.get_parent() as Node3D
			st.append_from(mi.mesh, 0, xf)
		var m := st.commit()
		m.surface_set_material(0, LowPoly.material())
		_meshes["statue"] = m
		root.free()
	return _meshes["statue"]


# --- The Lumen ------------------------------------------------------------------------------------------

static func _build_lumen(root: Node3D) -> void:
	var body := _pivot(root, Vector3(0, 1.25, 0), "Body")
	_part(body, "l_body", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.2, 0), 0.08, 0.13, 8, NIGHT)
		l.ovoid(Vector3(0, 0.42, 0), Vector3(0.21, 0.28, 0.16), PORCELAIN, SHADE, 6, 9)
		l.prism(Vector3(0, 0.05, 0), Vector3(0, 0.1, 0), 0.15, 0.15, 9, GOLD)
		l.prism(Vector3(0, 0.66, 0), Vector3(0, 0.84, 0), 0.05, 0.045, 6, NIGHT)
		for s: float in [-1.0, 1.0]:
			MagitechLook.vane(l, [Vector3(s * 0.06, 0.2, 0.16), Vector3(s * 0.2, 0.46, 0.14), Vector3(s * 0.3, 0.74, -0.06), Vector3(s * 0.34, 1.0, -0.24)], 0.03, GOLD)
		pass)
	_part(body, "l_core", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0.42, 0.14), Vector3.UP, 0.3, 0.05, HEAT), "crystal")
	var head := _pivot(body, Vector3(0, 0.9, 0.02), "Head")
	_part(head, "l_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.13, 0), Vector3(0.11, 0.2, 0.13), PORCELAIN, SHADE, 7, 9)
		for s: float in [-1.0, 0.0, 1.0]:
			MagitechLook.vane(l, [Vector3(s * 0.06, 0.24, 0.02), Vector3(s * 0.13, 0.42, -0.08), Vector3(s * 0.15, 0.66 - absf(s) * 0.12, -0.2)], 0.024, GOLD)
		MagitechLook.ring(l, Vector3(0, 0.14, -0.1), Vector3.BACK, 0.24, 0.01, PALE_GOLD, 18))
	_part(head, "l_eye", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.13, 0.115), Vector3(0.14, 0.028, 0.05), HEAT.lightened(0.4)), "crystal")
	# The skirt: two rows of petals that breathe, and under them only light.
	for ring in 2:
		for k in 7:
			var a := TAU * (k + ring * 0.5) / 7.0
			var petal := _pivot(body, Vector3(sin(a), 0, cos(a)) * (0.13 - ring * 0.03) + Vector3.UP * (0.02 - ring * 0.12), "Petal%d_%d" % [ring, k])
			petal.rotation = Vector3(0, a, 0)
			petal.set_meta("yaw", a)
			_part(petal, "l_petal%d" % ring, func(l: LowPoly) -> void:
				var long := 0.72 if ring == 0 else 1.02
				var wide := 0.13 if ring == 0 else 0.11
				var tone := PORCELAIN if ring == 0 else SHADE
				l.gable(Vector3(-wide * 0.5, 0, 0), Vector3(wide * 0.5, 0, 0), Vector3(-wide, -long * 0.5, 0.05), tone)
				l.gable(Vector3(wide * 0.5, 0, 0), Vector3(wide, -long * 0.5, 0.05), Vector3(-wide, -long * 0.5, 0.05), tone.darkened(0.04))
				l.gable(Vector3(-wide, -long * 0.5, 0.05), Vector3(wide, -long * 0.5, 0.05), Vector3(0, -long, 0.0), tone.darkened(0.08))
				l.prism(Vector3(0, 0, 0.012), Vector3(0, -long * 0.96, 0.02), 0.013, 0.004, 4, GOLD))
	_part(body, "l_flame", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -0.45, 0), Vector3.DOWN, 1.0, 0.09, HEAT), "crystal", Vector3.ZERO, "Flame")
	for s: float in [-1.0, 1.0]:
		var side := "L" if s > 0.0 else "R"
		var arm := _pivot(body, Vector3(s * 0.25, 0.58, 0), "Arm" + side)
		_part(arm, "l_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3(0, 0.02, 0), Vector3(0.1, 0.09, 0.1), PORCELAIN, SHADE, 4, 8)
			l.prism(Vector3(0, -0.03, 0), Vector3(0, -0.42, 0), 0.04, 0.03, 6, NIGHT)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, -0.4, 0), 0.055, 0.045, 7, PORCELAIN))
		var fore := _pivot(arm, Vector3(0, -0.44, 0), "Fore")
		_part(fore, "l_fore", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3(0.045, 0.045, 0.045), GOLD, GOLD.darkened(0.3), 4, 6)
			l.prism(Vector3(0, -0.03, 0), Vector3(0, -0.4, 0), 0.034, 0.055, 7, PORCELAIN)
			for q in 3:
				l.prism(Vector3((q - 1) * 0.025, -0.4, 0), Vector3((q - 1) * 0.035, -0.55, 0.02), 0.012, 0.004, 4, GOLD)
			pass)
	# The bow: a hoop of gold it holds before it, a drop of light strung across.
	var bow := _pivot(body, Vector3(0, 0.45, 0.75), "Bow")
	_part(bow, "l_bow", func(l: LowPoly) -> void:
		MagitechLook.ring(l, Vector3.ZERO, Vector3.BACK, 0.86, 0.026, GOLD, 34, 0.04, 0.46)
		MagitechLook.ring(l, Vector3.ZERO, Vector3.BACK, 0.86, 0.026, GOLD, 34, 0.54, 0.96)
		MagitechLook.ring(l, Vector3(0, 0, -0.04), Vector3.BACK, 0.72, 0.012, PORCELAIN, 30)
		for q in 4:
			var a := TAU * (q + 0.5) / 4.0
			MagitechLook.vane(l, [Vector3(cos(a), sin(a), 0) * 0.74, Vector3(cos(a), sin(a), 0.05) * 0.95, Vector3(cos(a + 0.12), sin(a + 0.12), 0.0) * 1.16], 0.03, GOLD)
		pass)
	_part(bow, "l_bead", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3.ZERO, Vector3.BACK, 0.5, 0.09, HEAT.lightened(0.2)), "crystal", Vector3.ZERO, "Bead")
	_part(bow, "l_web", func(l: LowPoly) -> void:
		for q in 8:
			var a := TAU * q / 8.0
			var b := TAU * (q + 1) / 8.0
			l.gable(Vector3.ZERO, Vector3(cos(a), sin(a), 0) * 0.7, Vector3(cos(b), sin(b), 0) * 0.7, HEAT.lightened(0.15))
		pass, "light", Vector3.ZERO, "Light")


static func pose_lumen(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var k := minf(1.0, delta * 8.0)
	var body := root.get_node("Body") as Node3D
	var drawn := smoothstep(0.0, 0.8, act_t) if state == "m_cast" and warning else 0.0
	var loosed := exp(-act_t * 5.0) if state == "m_cast" and not warning else 0.0
	body.position.y = lerpf(body.position.y, 1.32 + sin(t * 1.6) * 0.07 + drawn * 0.15, k)
	_ease(body, Vector3(0.12 * clampf(speed / 3.0, 0.0, 1.0) - loosed * 0.3, 0, sin(t * 0.9) * 0.04), k)
	for ring in 2:
		for q in 7:
			var petal := body.get_node("Petal%d_%d" % [ring, q]) as Node3D
			var open := 0.24 + ring * 0.05 + sin(t * 1.8 + q * 0.9 + ring) * 0.07 + drawn * 0.45 + clampf(speed / 4.0, 0.0, 1.0) * 0.2
			petal.rotation = Vector3(-open, float(petal.get_meta("yaw")), 0)
	var bow := body.get_node("Bow") as Node3D
	bow.position = bow.position.lerp(Vector3(0, 0.55 + drawn * 0.18, 0.72 + drawn * 0.22 - loosed * 0.3), k)
	bow.rotation.z += delta * (0.4 + drawn * 9.0)
	bow.scale = Vector3.ONE * lerpf(bow.scale.x, 0.72 + drawn * 0.4, k)
	(bow.get_node("Bead") as Node3D).scale = Vector3.ONE * (0.5 + drawn * 1.6 + loosed * 1.5)
	_lit(bow.get_node("Light"), "gone", 1.0 - clampf(drawn * 0.9 + loosed, 0.0, 1.0))
	for s: float in [-1.0, 1.0]:
		var arm := body.get_node("ArmL" if s > 0.0 else "ArmR") as Node3D
		_ease(arm, Vector3(-1.15 - drawn * 0.35, s * (0.1 - drawn * 0.5), s * (0.35 + drawn * 0.5)), k)
		_ease(arm.get_node("Fore") as Node3D, Vector3(-0.75 + drawn * 0.5, 0, s * -0.4), k)
	_ease(body.get_node("Head") as Node3D, Vector3(0.05 - drawn * 0.2, sin(t * 0.6) * 0.15 * (1.0 - drawn), 0), k)


# --- The Glasswing --------------------------------------------------------------------------------------

static func _build_glasswing(root: Node3D) -> void:
	var body := _pivot(root, Vector3.ZERO, "Body")
	_part(body, "g_body", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0, -0.05), Vector3.BACK, 0.62, 0.1, Color(0.62, 0.86, 1.0), 6)
		MagitechLook.gem(l, Vector3(0, 0.05, 0.34), Vector3(0, -0.1, 1), 0.26, 0.06, Color(0.9, 0.95, 1.0), 5)
		for s: float in [-1.0, 0.0, 1.0]:
			MagitechLook.gem(l, Vector3(s * 0.07, 0.0, -0.46), Vector3(s * 0.35, 0.05, -1), 0.5, 0.032, Color(0.74, 0.62, 1.0), 4)
		l.box(Vector3(0, 0.02, 0.0), Vector3(0.05, 0.05, 0.12), HEAT), "crystal")
	_part(body, "g_beak", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0.03, 0.44), Vector3(0, -0.02, 0.62), 0.025, 0.0, 4, GOLD)
		MagitechLook.ring(l, Vector3(0, 0.01, 0.18), Vector3.BACK, 0.105, 0.011, GOLD, 10))
	for s: float in [-1.0, 1.0]:
		var wing := _pivot(body, Vector3(s * 0.07, 0.04, 0.08), "WingL" if s > 0.0 else "WingR")
		_part(wing, "g_wing%d" % int(s), func(l: LowPoly) -> void:
			for q in 3:
				var root_at := Vector3(s * 0.02, 0, 0.06 - q * 0.08)
				l.gable(root_at, root_at + Vector3(0, 0, -0.1), Vector3(s * (0.5 - q * 0.05), 0.02, -0.08 - q * 0.1), Color(0.55 + q * 0.12, 0.8, 1.0))
			pass, "crystal")
		var tip := _pivot(wing, Vector3(s * 0.46, 0.02, -0.02), "Tip")
		_part(tip, "g_tip%d" % int(s), func(l: LowPoly) -> void:
			for q in 4:
				var a := 0.15 + q * 0.32
				l.gable(Vector3(0, 0, 0.05 - q * 0.05), Vector3(0, 0, -0.04 - q * 0.06), Vector3(s * cos(a) * (0.56 - q * 0.05), 0, -sin(a) * 0.62), Color(0.8, 0.66 + q * 0.06, 1.0))
			pass, "crystal")


static func pose_glasswing(z: Zombie, root: Node3D, t: float, delta: float) -> void:
	var body := root.get_node("Body") as Node3D
	var dive := z._dive > 0.0 or (z.puppet and z.is_warning() and z.velocity.y < -2.0)
	var wind := z.is_warning() and not dive
	var beat := float(root.get_meta("beat", 0.0)) + delta * (5.0 if dive else 17.0 if wind else 10.5)
	root.set_meta("beat", beat)
	var up := sin(beat)
	var late := sin(beat - 0.9)
	var amp := 0.12 if dive else 0.95 if wind else 0.72
	for s: float in [-1.0, 1.0]:
		var wing := body.get_node("WingL" if s > 0.0 else "WingR") as Node3D
		var fold := 0.95 if dive else 0.0
		wing.rotation = Vector3(0.0, s * fold, s * (up * amp + 0.12))
		(wing.get_node("Tip") as Node3D).rotation = Vector3(0, s * fold * 0.6, s * (late * amp * 0.8 - 0.1))
	var climb := clampf(z.velocity.y / 9.0, -1.0, 1.0)
	body.rotation.x = lerp_angle(body.rotation.x, -climb * 1.1, minf(1.0, delta * 7.0))
	var yaw := root.get_meta("yaw", z.rotation.y) as float
	var turning := clampf(wrapf(z.rotation.y - yaw, -PI, PI) / maxf(delta, 0.001) * 0.22, -0.9, 0.9)
	root.set_meta("yaw", z.rotation.y)
	body.rotation.z = lerp_angle(body.rotation.z, -turning, minf(1.0, delta * 5.0))
	body.position.y = -up * 0.05


# --- The Prism ------------------------------------------------------------------------------------------

const FACETS := [Color(0.62, 0.84, 1.0), Color(0.86, 0.66, 1.0), Color(1.0, 0.72, 0.86)]

static func _build_prism(root: Node3D) -> void:
	for n in 3: # itself, and the two that are not there
		var body := _pivot(root, Vector3.ZERO, ["Body", "Image1", "Image2"][n])
		_prism_body(body)
		body.visible = n == 0


static func _prism_body(root: Node3D) -> void:
	var body := _pivot(root, Vector3(0, 1.0, 0), "Trunk")
	_part(body, "p_robe", func(l: LowPoly) -> void:
		for k in 3: # a robe folded out of three long facets, standing on its point
			var a := TAU * k / 3.0 + PI / 6.0
			var b := TAU * (k + 1) / 3.0 + PI / 6.0
			var p := Vector3(cos(a), 0, sin(a))
			var q := Vector3(cos(b), 0, sin(b))
			l._tri(p * 0.36 + Vector3.UP * 0.1, q * 0.36 + Vector3.UP * 0.1, Vector3(0, -0.92, 0), Vector3.ZERO, FACETS[k])
			l._tri(p * 0.36 + Vector3.UP * 0.1, q * 0.36 + Vector3.UP * 0.1, q * 0.14 + Vector3.UP * 0.4, Vector3.ZERO, (FACETS[k] as Color).darkened(0.12))
			l._tri(p * 0.36 + Vector3.UP * 0.1, q * 0.14 + Vector3.UP * 0.4, p * 0.14 + Vector3.UP * 0.4, Vector3.ZERO, (FACETS[k] as Color).darkened(0.12))
			l._tri(p * 0.14 + Vector3.UP * 0.4, q * 0.14 + Vector3.UP * 0.4, q * 0.34 + Vector3.UP * 0.86, Vector3(0, 0.6, 0), (FACETS[k] as Color).lightened(0.12))
			l._tri(p * 0.14 + Vector3.UP * 0.4, q * 0.34 + Vector3.UP * 0.86, p * 0.34 + Vector3.UP * 0.86, Vector3(0, 0.6, 0), (FACETS[k] as Color).lightened(0.12))
			l._tri(p * 0.34 + Vector3.UP * 0.86, q * 0.34 + Vector3.UP * 0.86, Vector3(0, 1.02, 0), Vector3(0, 0.6, 0), (FACETS[k] as Color).lightened(0.25))
		MagitechLook.gem(l, Vector3(0, 0.62, 0.16), Vector3.UP, 0.3, 0.05, HEAT), "crystal")
	_part(body, "p_trim", func(l: LowPoly) -> void:
		MagitechLook.ring(l, Vector3(0, 0.4, 0), Vector3.UP, 0.17, 0.018, GOLD, 9)
		for k in 3:
			var a := TAU * k / 3.0 + PI / 6.0
			var p := Vector3(cos(a), 0, sin(a))
			MagitechLook.vane(l, [p * 0.37 + Vector3.UP * 0.1, p * 0.2 + Vector3.DOWN * 0.4, Vector3(0, -0.95, 0)], 0.02, GOLD)
			MagitechLook.vane(l, [p * 0.36 + Vector3.UP * 0.84, p * 0.5 + Vector3.UP * 1.0, p * 0.5 + Vector3.UP * 1.2], 0.025, GOLD)
		pass)
	var head := _pivot(body, Vector3(0, 1.2, 0), "Head")
	_part(head, "p_head", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0.08, 0), Vector3.UP, 0.56, 0.13, Color(0.92, 0.95, 1.0), 3)
		l.box(Vector3(0, 0.06, 0.07), Vector3(0.03, 0.16, 0.05), HEAT.lightened(0.3)), "crystal")
	for s: float in [-1.0, 1.0]:
		var arm := _pivot(body, Vector3(s * 0.4, 0.82, 0), "ArmL" if s > 0.0 else "ArmR")
		_part(arm, "p_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3(0.09, 0.09, 0.09), GOLD, GOLD.darkened(0.3), 4, 7)
			l.prism(Vector3(0, -0.06, 0), Vector3(0, -0.34, 0), 0.03, 0.045, 3, NIGHT)
			l.prism(Vector3(0, -0.34, 0), Vector3(0, -0.4, 0), 0.075, 0.06, 6, GOLD))
		_part(arm, "p_blade", func(l: LowPoly) -> void:
			l._tri(Vector3(0, -0.38, 0.09), Vector3(0.035, -0.42, -0.03), Vector3(0, -1.5, 0.12), Vector3(-1, -0.8, 0), FACETS[0])
			l._tri(Vector3(0, -0.38, 0.09), Vector3(-0.035, -0.42, -0.03), Vector3(0, -1.5, 0.12), Vector3(1, -0.8, 0), FACETS[1])
			l._tri(Vector3(0.035, -0.42, -0.03), Vector3(-0.035, -0.42, -0.03), Vector3(0, -1.5, 0.12), Vector3(0, -0.8, 1), FACETS[2]), "crystal")


static func pose_prism(z: Zombie, root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var around: Dictionary = root.get_meta("images", {})
	var split := not around.is_empty() and z.world.now < float(around["until"])
	for n in 3:
		var holder := root.get_node(["Body", "Image1", "Image2"][n]) as Node3D
		if n > 0:
			holder.visible = split
			if split: # the same place turned a third of a circle round what they were thrown about
				var pivot: Vector3 = around["at"]
				var turn := Basis(Vector3.UP, TAU * n / 3.0)
				var there := pivot + turn * Vector3(z.position.x - pivot.x, 0, z.position.z - pivot.z)
				there.y = z.world.ground_at(Vector3(there.x, z.position.y + 1.0, there.z))
				holder.global_transform = Transform3D(turn * z.global_basis, there)
		_pose_prism_body(holder, state, warning, act_t, t + n * 0.2, speed, delta)


static func _pose_prism_body(holder: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var k := minf(1.0, delta * 12.0)
	var body := holder.get_node("Trunk") as Node3D
	var pace := clampf(speed / 5.0, 0.0, 1.0)
	body.position.y = 1.0 + sin(t * 2.0) * 0.05
	var up_l := Vector3(0.15, 0, 0.25)
	var up_r := Vector3(0.15, 0, -0.25)
	var lean := Vector3(0.3 * pace, sin(t * 1.3) * 0.1, 0)
	if state == "m_swipe" or state == "m_rear":
		if warning:
			up_l = Vector3(-2.6, 0, 0.7)
			up_r = Vector3(-2.6, 0, -0.7)
			lean = Vector3(-0.25, 0, 0)
		else:
			var s := clampf(act_t / 0.18, 0.0, 1.0)
			up_l = Vector3(lerpf(-2.6, -0.5, s), 0, lerpf(0.7, -0.5, s))
			up_r = Vector3(lerpf(-2.6, -0.5, s), 0, lerpf(-0.7, 0.5, s))
			lean = Vector3(0.45, 0, 0)
			k = minf(1.0, delta * 30.0)
	elif state == "m_blink":
		lean = Vector3(0, act_t * 26.0, 0)
		up_l = Vector3(0, 0, 1.5)
		up_r = Vector3(0, 0, -1.5)
	elif pace > 0.2:
		up_l = Vector3(0.9, 0, 0.4)
		up_r = Vector3(0.9, 0, -0.4)
	_ease(body, lean, k)
	_ease(body.get_node("ArmL") as Node3D, up_l, k)
	_ease(body.get_node("ArmR") as Node3D, up_r, k)
	_ease(body.get_node("Head") as Node3D, Vector3(-lean.x * 0.8, sin(t * 0.8) * 0.2, 0), k)


# --- The Cantor -----------------------------------------------------------------------------------------

static func _build_cantor(root: Node3D) -> void:
	var body := _pivot(root, Vector3(0, 1.1, 0), "Body")
	_part(body, "c_bell", func(l: LowPoly) -> void:
		var rows := [[0.62, 0.1], [0.55, 0.24], [0.2, 0.33], [-0.3, 0.42], [-0.62, 0.62], [-0.72, 0.7]]
		for r in rows.size() - 1:
			l.prism(Vector3(0, rows[r + 1][0], 0), Vector3(0, rows[r][0], 0), rows[r + 1][1], rows[r][1], 12, PORCELAIN.darkened(0.03 * (r % 2)))
		l.prism(Vector3(0, -0.76, 0), Vector3(0, -0.69, 0), 0.74, 0.74, 14, GOLD)
		l.prism(Vector3(0, 0.17, 0), Vector3(0, 0.23, 0), 0.36, 0.35, 12, GOLD)
		for k in 8:
			var a := TAU * k / 8.0
			MagitechLook.vane(l, [Vector3(cos(a), 0, sin(a)) * 0.35 + Vector3.UP * 0.15, Vector3(cos(a), 0, sin(a)) * 0.46 + Vector3.DOWN * 0.3, Vector3(cos(a), 0, sin(a)) * 0.69 + Vector3.DOWN * 0.66], 0.022, GOLD)
		pass)
	_part(body, "c_heart", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -0.55, 0), Vector3.DOWN, 0.9, 0.16, HEAT)
		l.box(Vector3(0, 0.4, 0.28), Vector3(0.04, 0.12, 0.05), HEAT), "crystal", Vector3.ZERO, "Heart")
	var head := _pivot(body, Vector3(0, 0.74, 0), "Head")
	_part(head, "c_head", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.16, 0), Vector3(0.16, 0.23, 0.16), PORCELAIN, SHADE, 7, 10)
		for s: float in [-1.0, 1.0]:
			l.box(Vector3(s * 0.065, 0.2, 0.145), Vector3(0.055, 0.012, 0.03), NIGHT) # eyes shut
			MagitechLook.vane(l, [Vector3(s * 0.09, 0.32, 0.02), Vector3(s * 0.24, 0.4, -0.04), Vector3(s * 0.34, 0.6, -0.08)], 0.026, GOLD)
		pass)
	_part(head, "c_mouth", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.06, 0.135), Vector3(0.035, 0.055, 0.03), HEAT.lightened(0.3), HEAT, 4, 7), "crystal", Vector3.ZERO, "Mouth")
	var halo := _pivot(body, Vector3(0, 0.95, -0.12), "Halo")
	_part(halo, "c_halo", func(l: LowPoly) -> void:
		MagitechLook.ring(l, Vector3.ZERO, Vector3.BACK, 0.62, 0.028, GOLD, 32)
		MagitechLook.ring(l, Vector3.ZERO, Vector3.BACK, 0.5, 0.012, PALE_GOLD, 28)
		for k in 12:
			var a := TAU * k / 12.0
			l.prism(Vector3(cos(a), sin(a), 0) * 0.62, Vector3(cos(a), sin(a), 0) * (0.86 if k % 3 == 0 else 0.74), 0.024, 0.0, 4, GOLD)
		pass)
	_part(halo, "c_disc", func(l: LowPoly) -> void:
		for k in 16:
			var a := TAU * k / 16.0
			var b := TAU * (k + 1) / 16.0
			l.gable(Vector3(cos(a), sin(a), 0) * 0.5, Vector3(cos(b), sin(b), 0) * 0.5, Vector3(cos(a), sin(a), 0) * 0.2, HEAT.lightened(0.3))
			l.gable(Vector3(cos(b), sin(b), 0) * 0.5, Vector3(cos(b), sin(b), 0) * 0.2, Vector3(cos(a), sin(a), 0) * 0.2, HEAT.lightened(0.3))
		pass, "light", Vector3.ZERO, "Light")
	for s: float in [-1.0, 1.0]:
		var arm := _pivot(body, Vector3(s * 0.27, 0.46, 0.04), "ArmL" if s > 0.0 else "ArmR")
		_part(arm, "c_arm", func(l: LowPoly) -> void:
			l.ovoid(Vector3.ZERO, Vector3(0.1, 0.09, 0.1), PORCELAIN, SHADE, 4, 8)
			l.prism(Vector3(0, -0.04, 0), Vector3(0, -0.34, 0.06), 0.035, 0.05, 6, PORCELAIN)
			l.prism(Vector3(0, -0.34, 0.06), Vector3(0, -0.62, 0.02), 0.035, 0.05, 6, NIGHT)
			for q in 3:
				l.prism(Vector3((q - 1) * 0.025, -0.62, 0.02), Vector3((q - 1) * 0.05, -0.78, 0.05), 0.012, 0.003, 4, GOLD)
			pass)
	for k in 5:
		_part(body, "c_note", func(l: LowPoly) -> void:
			MagitechLook.gem(l, Vector3.ZERO, Vector3.UP, 0.3, 0.05, HEAT.lightened(0.25), 4), "crystal", Vector3.ZERO, "Note%d" % k)


static func pose_cantor(root: Node3D, state: String, act_t: float, t: float, speed: float, delta: float) -> void:
	var k := minf(1.0, delta * 5.0)
	var body := root.get_node("Body") as Node3D
	var sings := state == "m_song"
	body.position.y = lerpf(body.position.y, 1.15 + sin(t * 1.3) * 0.08 + (0.3 if sings else 0.0), k)
	_ease(body, Vector3(0.12 * clampf(speed / 2.0, 0.0, 1.0), 0, sin(t * (2.6 if sings else 1.1)) * (0.1 if sings else 0.05)), k)
	var halo := body.get_node("Halo") as Node3D
	halo.rotation.z += delta * (1.6 if sings else 0.25)
	halo.scale = Vector3.ONE * lerpf(halo.scale.x, 1.35 + sin(t * 6.0) * 0.06 if sings else 1.0, k)
	_lit(halo.get_node("Light"), "gone", 0.0 if sings else 0.75)
	(body.get_node("Head/Mouth") as Node3D).scale = Vector3(1.0, 1.0 + (0.8 + 0.5 * sin(t * 9.0)) * (1.0 if sings else 0.0), 1.0)
	_ease(body.get_node("Head") as Node3D, Vector3(-0.35 if sings else 0.1, sin(t * 0.5) * 0.2, 0), k)
	for s: float in [-1.0, 1.0]:
		_ease(body.get_node("ArmL" if s > 0.0 else "ArmR") as Node3D, Vector3(-1.9, 0, s * (0.7 + sin(t * 2.6) * 0.15)) if sings else Vector3(-0.55, s * -0.5, s * 0.15), k)
	for n in 5:
		var a := TAU * n / 5.0 + t * (1.9 if sings else 0.6)
		var r := 1.05 if sings else 0.72
		(body.get_node("Note%d" % n) as Node3D).position = Vector3(cos(a) * r, 0.25 + sin(t * 2.0 + n * 1.3) * 0.28, sin(a) * r)


# --- The Colossus ---------------------------------------------------------------------------------------

static func _rock(l: LowPoly, at: Vector3, size: Vector3, col: Color, seed: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var turn := Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.4, 0.4)))
	l.ovoid(at, size, col.lightened(r.randf() * 0.1), col.darkened(0.25), 4, 7, turn)
	for k in 2:
		var off := Vector3(r.randf_range(-0.6, 0.6) * size.x, r.randf_range(-0.4, 0.6) * size.y, r.randf_range(-0.5, 0.7) * size.z)
		l.ovoid(at + off, size * r.randf_range(0.4, 0.6), col.darkened(r.randf() * 0.15), col.darkened(0.3), 3, 6, turn)


## Its joints, where a blow counts in full (AstraMind.JOINTS holds the same places).
static func _joint(parent: Node3D, r: float, at := Vector3.ZERO) -> void:
	_part(parent, "k_joint%.2f" % r, func(l: LowPoly) -> void:
		l.ovoid(Vector3.ZERO, Vector3.ONE * r, HEAT.lightened(0.3), HEAT.darkened(0.2), 5, 8)
		for q in 5:
			var a := TAU * q / 5.0
			MagitechLook.gem(l, Vector3(cos(a), sin(a), 0) * r * 0.8, Vector3(cos(a), sin(a), 0.3), r * 1.4, r * 0.2, HEAT.lightened(0.15), 4)
		pass, "crystal", at)


static func _build_colossus(root: Node3D) -> void:
	const STONE := Color(0.62, 0.55, 0.72)
	var hips := _pivot(root, Vector3(0, 2.5, 0), "Hips")
	_part(hips, "k_hips", func(l: LowPoly) -> void:
		_rock(l, Vector3(0, 0, 0), Vector3(0.95, 0.5, 0.7), STONE, 3)
		l.prism(Vector3(-1.0, 0.1, 0.0), Vector3(1.0, 0.1, 0.0), 0.16, 0.16, 7, GOLD))
	var chest := _pivot(hips, Vector3(0, 0.75, 0), "Chest")
	_joint(chest, 0.42, Vector3(0, -0.1, 0.1))
	_part(chest, "k_chest", func(l: LowPoly) -> void:
		_rock(l, Vector3(0, 1.15, 0), Vector3(1.55, 0.95, 1.0), STONE, 11)
		_rock(l, Vector3(0.75, 1.75, -0.2), Vector3(0.75, 0.6, 0.7), STONE.lightened(0.06), 12)
		_rock(l, Vector3(-0.8, 1.6, -0.1), Vector3(0.8, 0.65, 0.75), STONE.darkened(0.05), 13)
		# What it was built out of: a pillar across its back, half an arch at its shoulder, a paving stone.
		l.prism(Vector3(-1.5, 2.3, -0.75), Vector3(1.0, 1.2, -1.0), 0.3, 0.26, 8, PORCELAIN)
		for q in 3:
			var p := Vector3(-1.5, 2.3, -0.75).lerp(Vector3(1.0, 1.2, -1.0), 0.15 + q * 0.35)
			l.prism(p, p + Vector3(0.1, -0.045, -0.01), 0.35, 0.35, 8, GOLD)
		MagitechLook.vane(l, [Vector3(1.0, 1.9, -0.3), Vector3(1.6, 2.9, -0.4), Vector3(1.1, 3.7, -0.3)], 0.3, PORCELAIN)
		l.box(Vector3(-0.3, 1.2, 0.95), Vector3(1.3, 0.9, 0.2), PORCELAIN, Vector3(-12, 8, 6)))
	_part(chest, "k_core", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0.1, 1.2, 1.12), Vector3.UP, 1.0, 0.2, HEAT.lightened(0.1)), "crystal")
	var head := _pivot(chest, Vector3(0, 2.15, 0.35), "Head")
	_part(head, "k_head", func(l: LowPoly) -> void:
		_rock(l, Vector3(0, 0.15, 0), Vector3(0.42, 0.36, 0.4), STONE.lightened(0.1), 21)
		MagitechLook.vane(l, [Vector3(-0.3, 0.4, 0), Vector3(-0.6, 0.8, -0.1), Vector3(-0.5, 1.2, -0.2)], 0.1, GOLD)
		MagitechLook.vane(l, [Vector3(0.3, 0.4, 0), Vector3(0.55, 0.7, -0.1), Vector3(0.6, 0.95, -0.2)], 0.1, GOLD))
	_part(head, "k_eye", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.15, 0.36), Vector3(0.44, 0.09, 0.16), HEAT.lightened(0.4)), "crystal")
	for s: float in [-1.0, 1.0]:
		var side := "L" if s > 0.0 else "R"
		var arm := _pivot(chest, Vector3(s * 1.75, 1.55, 0), "Arm" + side)
		_joint(arm, 0.38)
		_part(arm, "k_arm%d" % int(s), func(l: LowPoly) -> void:
			_rock(l, Vector3(s * 0.12, -0.75, 0), Vector3(0.5, 0.62, 0.52), STONE, 31 + int(s))
			l.prism(Vector3(s * 0.1, -0.2, 0), Vector3(s * 0.1, -1.4, 0), 0.24, 0.2, 7, PORCELAIN))
		var fore := _pivot(arm, Vector3(s * 0.12, -1.5, 0), "Fore")
		_joint(fore, 0.32)
		_part(fore, "k_fore%d" % int(s), func(l: LowPoly) -> void:
			_rock(l, Vector3(0, -0.75, 0), Vector3(0.55, 0.7, 0.55), STONE.darkened(0.04), 41 + int(s))
			_rock(l, Vector3(0, -1.55, 0.1), Vector3(0.72, 0.55, 0.7), STONE.lightened(0.05), 43 + int(s))
			l.prism(Vector3(0, -1.0, 0), Vector3(0, -1.16, 0), 0.62, 0.62, 9, GOLD))
		var thigh := _pivot(root, Vector3(s * 0.62, 2.4, 0), "Thigh" + side)
		_joint(thigh, 0.3)
		_part(thigh, "k_thigh", func(l: LowPoly) -> void:
			_rock(l, Vector3(0, -0.6, 0.05), Vector3(0.45, 0.55, 0.48), STONE, 51))
		var shank := _pivot(thigh, Vector3(0, -1.2, 0), "Shank")
		_joint(shank, 0.28)
		_part(shank, "k_shank", func(l: LowPoly) -> void:
			_rock(l, Vector3(0, -0.6, 0), Vector3(0.44, 0.55, 0.44), STONE.darkened(0.05), 61)
			l.prism(Vector3(0, -0.35, 0), Vector3(0, -0.5, 0), 0.5, 0.5, 8, GOLD))
		var foot := _pivot(shank, Vector3(0, -1.2, 0), "Foot")
		_part(foot, "k_foot", func(l: LowPoly) -> void:
			_rock(l, Vector3(0, 0.12, 0.2), Vector3(0.52, 0.28, 0.74), STONE.darkened(0.1), 71))


static func pose_colossus(root: Node3D, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var rise := float(root.get_meta("rise", 1.0))
	var k := minf(1.0, delta * 6.0)
	var step := fposmod(float(root.get_meta("step", 0.0)) + delta * speed / 3.4, 1.0)
	root.set_meta("step", step)
	var pace := clampf(speed / 2.0, 0.0, 1.0)
	var hips := root.get_node("Hips") as Node3D
	var chest := hips.get_node("Chest") as Node3D
	var crouch := 0.12 + absf(sin(step * TAU)) * 0.12 * pace
	var arms := [Vector3(0.1 + sin(step * TAU) * 0.45 * pace, 0, 0.16), Vector3(0.1 - sin(step * TAU) * 0.45 * pace, 0, -0.16)]
	var bends := [Vector3(-0.35, 0, 0), Vector3(-0.35, 0, 0)]
	var lean := Vector3(0.14 + 0.1 * pace, sin(step * TAU) * 0.12 * pace, sin(t * 0.8) * 0.02)
	match state:
		"m_slam":
			if warning:
				arms = [Vector3(-2.8, 0, 0.3), Vector3(-2.8, 0, -0.3)]
				lean = Vector3(-0.32, 0, 0)
				crouch = -0.02
			else:
				arms = [Vector3(-0.75, 0, 0.1), Vector3(-0.75, 0, -0.1)]
				bends = [Vector3(-0.1, 0, 0), Vector3(-0.1, 0, 0)]
				lean = Vector3(0.75, 0, 0)
				crouch = 0.7
				k = minf(1.0, delta * 18.0)
		"m_throw":
			if warning:
				arms[1] = Vector3(-2.5, 0, -0.5)
				bends[1] = Vector3(-1.2, 0, 0)
				lean = Vector3(-0.2, -0.6, 0)
			else:
				arms[1] = Vector3(-0.9, 0, 0.1)
				bends[1] = Vector3(-0.1, 0, 0)
				lean = Vector3(0.4, 0.6, 0)
				k = minf(1.0, delta * 16.0)
		"m_sweep":
			if warning:
				arms[0] = Vector3(-1.3, 0.9, 1.3)
				lean = Vector3(0.1, 0.8, 0)
			else:
				var s := clampf(act_t / 0.35, 0.0, 1.0)
				arms[0] = Vector3(-1.3, lerpf(0.9, -1.0, s), lerpf(1.3, -0.4, s))
				lean = Vector3(0.3, lerpf(0.8, -0.7, s), 0)
				k = minf(1.0, delta * 18.0)
		"m_stag":
			arms = [Vector3(0.6, 0, 0.5), Vector3(0.6, 0, -0.5)]
			lean = Vector3(0.6 + sin(act_t * 3.0) * 0.06, 0, sin(act_t * 2.0) * 0.1)
			crouch = 0.95
	hips.position = hips.position.lerp(Vector3(sin(step * TAU) * 0.12 * pace, 2.5 - crouch, 0), k)
	_ease(hips, lean * 0.35, k)
	_ease(chest, lean * 0.65 + Vector3(sin(t * 1.1) * 0.015, 0, 0), k)
	_ease(chest.get_node("Head") as Node3D, Vector3(-lean.x * 0.7, -lean.y * 0.6, 0), k)
	for n in 2:
		var side := "L" if n == 0 else "R"
		var arm := chest.get_node("Arm" + side) as Node3D
		_ease(arm, arms[n], k)
		_ease(arm.get_node("Fore") as Node3D, bends[n], k)
		var thigh := root.get_node("Thigh" + side) as Node3D
		thigh.position.y = hips.position.y - 0.1
		var foot := stride(step + 0.5 * n, minf(speed * 0.9, 1.9), 0.5) if speed > 0.1 else Vector3(0.25 if n == 0 else -0.25, 0, 0)
		reach_leg(root, side, Vector2(foot.x, foot.y + 0.1), foot.z * 0.5, 2.4, 1.2, 1.2)
	if rise < 1.0: # climbing together out of the ground's own pieces
		root.set_meta("rise", minf(1.0, rise + delta / 2.6))
		var n := 0
		for piece in root.find_children("*", "MeshInstance3D", true, false):
			var mi := piece as MeshInstance3D
			if mi.has_meta("fused"):
				continue
			var own := clampf(rise * 1.7 - fmod(n * 0.37, 0.7), 0.0, 1.0)
			own = own * own * (3.0 - 2.0 * own)
			var way := Vector3(sin(n * 2.4), 0.2, cos(n * 2.4)) * 3.4
			mi.position = (mi.get_meta("at", mi.position) as Vector3) + (way + Vector3.DOWN * 2.6) * (1.0 - own)
			mi.rotation = Vector3(1, 2, 0.6) * (1.0 - own) * 2.0
			n += 1


# --- The Skyray -----------------------------------------------------------------------------------------

static func _build_skyray(root: Node3D) -> void:
	var body := _pivot(root, Vector3.ZERO, "Body")
	_part(body, "s_body", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0, 0.6), Vector3(1.0, 0.5, 2.3), PORCELAIN, SHADE, 6, 10)
		l.prism(Vector3(0, 0.45, -1.6), Vector3(0, 0.55, 2.0), 0.08, 0.12, 5, GOLD)
		for s: float in [-1.0, 1.0]:
			MagitechLook.vane(l, [Vector3(s * 0.5, 0, 2.4), Vector3(s * 1.0, -0.1, 3.4), Vector3(s * 0.5, -0.2, 4.1)], 0.2, GOLD)
		pass)
	_part(body, "s_heart", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, -0.4, 0.9), Vector3.BACK, 2.0, 0.42, HEAT)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(s * 0.6, 0.15, 2.3), Vector3(0.14, 0.14, 0.2), HEAT.lightened(0.4), HEAT, 4, 6)
		pass, "crystal")
	for s: float in [-1.0, 1.0]:
		var wing := _pivot(body, Vector3(s * 0.8, 0, 0.6), "WingL" if s > 0.0 else "WingR")
		_part(wing, "s_wing%d" % int(s), func(l: LowPoly) -> void:
			l.gable(Vector3(0, 0, 1.7), Vector3(0, 0, -1.7), Vector3(s * 3.0, 0, -0.1), Color(0.6, 0.8, 1.0))
			l.gable(Vector3(0, 0, 1.7), Vector3(s * 3.0, 0, 0.9), Vector3(s * 3.0, 0, -0.1), Color(0.74, 0.7, 1.0))
			l.gable(Vector3(0, 0, -1.7), Vector3(s * 3.0, 0, -0.1), Vector3(s * 2.6, 0, -1.4), Color(0.9, 0.68, 0.96)), "crystal")
		_part(wing, "s_spar%d" % int(s), func(l: LowPoly) -> void:
			MagitechLook.vane(l, [Vector3(0, 0.05, 1.7), Vector3(s * 1.6, 0.05, 1.45), Vector3(s * 3.1, 0.04, 0.9)], 0.13, GOLD))
		var tip := _pivot(wing, Vector3(s * 3.0, 0, 0.2), "Tip")
		_part(tip, "s_tip%d" % int(s), func(l: LowPoly) -> void:
			l.gable(Vector3(0, 0, 0.7), Vector3(0, 0, -0.9), Vector3(s * 2.6, 0, -1.5), Color(0.86, 0.72, 1.0))
			l.gable(Vector3(0, 0, -0.9), Vector3(-s * 0.4, 0, -1.6), Vector3(s * 1.2, 0, -1.9), Color(0.68, 0.84, 1.0)), "crystal")
	var tail := _pivot(body, Vector3(0, 0, -1.6), "Tail0")
	for n in 4:
		_part(tail, "s_tail%d" % n, func(l: LowPoly) -> void:
			l.prism(Vector3.ZERO, Vector3(0, 0, -1.25), 0.24 - n * 0.05, 0.19 - n * 0.05, 6, PORCELAIN if n % 2 == 0 else NIGHT)
			l.prism(Vector3(0, 0, -0.05), Vector3(0, 0, 0.05), 0.27 - n * 0.05, 0.27 - n * 0.05, 6, GOLD))
		if n < 3:
			tail = _pivot(tail, Vector3(0, 0, -1.25), "Tail%d" % (n + 1))
	_part(tail, "s_sting", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3(0, 0, -1.6), Vector3.FORWARD, 1.2, 0.2, HEAT), "crystal")


static func pose_skyray(z: Zombie, root: Node3D, state: String, warning: bool, t: float, delta: float) -> void:
	var body := root.get_node("Body") as Node3D
	var beat := t * 2.3
	var amp := 0.18 if state == "m_cast" and warning else 0.42
	for s: float in [-1.0, 1.0]:
		var wing := body.get_node("WingL" if s > 0.0 else "WingR") as Node3D
		wing.rotation.z = s * (sin(beat) * amp + 0.08)
		(wing.get_node("Tip") as Node3D).rotation.z = s * sin(beat - 1.0) * amp * 1.3
	var tail := body.get_node("Tail0") as Node3D
	for n in 4:
		tail.rotation = Vector3(sin(beat * 0.5 - n * 0.7) * 0.16, sin(t * 0.9 - n * 0.6) * 0.2, 0)
		if n < 3:
			tail = tail.get_node("Tail%d" % (n + 1)) as Node3D
	var yaw := root.get_meta("yaw", z.rotation.y) as float
	var turning := clampf(wrapf(z.rotation.y - yaw, -PI, PI) / maxf(delta, 0.001) * 0.7, -0.8, 0.8)
	root.set_meta("yaw", z.rotation.y)
	body.rotation = Vector3(lerp_angle(body.rotation.x, -clampf(z.velocity.y / 14.0, -0.6, 0.6) - (0.35 if warning else 0.0), minf(1.0, delta * 3.0)), 0, lerp_angle(body.rotation.z, -turning, minf(1.0, delta * 2.0)))
	body.position.y = sin(beat) * -0.15


# --- The ward-stone -------------------------------------------------------------------------------------

static func _build_ward(root: Node3D) -> void:
	_part(root, "o_claw", func(l: LowPoly) -> void:
		l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.35, 0), 1.25, 1.0, 8, NIGHT.lightened(0.12))
		l.prism(Vector3(0, 0.35, 0), Vector3(0, 0.5, 0), 1.08, 1.02, 8, GOLD)
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var out := Vector3(cos(a), 0, sin(a))
			MagitechLook.vane(l, [out * 0.95 + Vector3.UP * 0.4, out * 1.3 + Vector3.UP * 1.3, out * 1.05 + Vector3.UP * 2.3, out * 0.6 + Vector3.UP * 2.8], 0.17, GOLD)
			l.prism(out * 0.98 + Vector3.UP * 0.2, out * 1.12 + Vector3.UP * 0.75, 0.22, 0.17, 6, PORCELAIN)
		pass)
	var stone := _pivot(root, Vector3(0, 2.05, 0), "Stone")
	_part(stone, "o_stone", func(l: LowPoly) -> void:
		MagitechLook.gem(l, Vector3.ZERO, Vector3.UP, 2.5, 0.52, HEAT, 6)
		for k in 6:
			var a := TAU * k / 6.0
			var out := Vector3(cos(a), 0.2, sin(a))
			MagitechLook.gem(l, out * 0.42 + Vector3.DOWN * 0.3, out + Vector3.UP * 0.7, 0.7, 0.12, HEAT.lightened(0.2), 4)
		pass, "crystal")
	for k in 2:
		var ring := _pivot(root, Vector3(0, 2.05, 0), "Ring%d" % k)
		_part(ring, "o_ring%d" % k, func(l: LowPoly) -> void:
			MagitechLook.ring(l, Vector3.ZERO, Vector3.UP, 1.05 + k * 0.28, 0.035, PALE_GOLD, 26)
			for q in 3:
				var a := TAU * q / 3.0
				MagitechLook.gem(l, Vector3(cos(a), 0, sin(a)) * (1.05 + k * 0.28), Vector3(cos(a), 0, sin(a)), 0.3, 0.07, GOLD, 4)
			pass)
	_part(root, "o_veil", func(l: LowPoly) -> void:
		for k in 12:
			var a := TAU * k / 12.0
			var b := TAU * (k + 1) / 12.0
			for r in 4:
				var y0 := PI * r / 4.0
				var y1 := PI * (r + 1) / 4.0
				var p := func(u: float, v: float) -> Vector3: return Vector3(cos(u) * sin(v), cos(v) * 1.25, sin(u) * sin(v)) * 1.5
				l._tri(p.call(a, y0), p.call(b, y0), p.call(b, y1), Vector3.ZERO, HEAT.lightened(0.35))
				l._tri(p.call(a, y0), p.call(b, y1), p.call(a, y1), Vector3.ZERO, HEAT.lightened(0.35))
		pass, "light", Vector3(0, 2.05, 0), "Light")


static func pose_ward(z: Zombie, root: Node3D, t: float, delta: float) -> void:
	var worn := 1.0 - clampf(z.hp / maxf(z.max_hp, 1.0), 0.0, 1.0)
	var stone := root.get_node("Stone") as Node3D
	stone.rotation.y += delta * (0.5 + worn * 4.0)
	stone.position = Vector3(sin(t * 40.0) * 0.03, 2.05 + sin(t * 1.5) * 0.09 + cos(t * 37.0) * 0.0, cos(t * 43.0) * 0.03) if z.bar_time > 2.2 else Vector3(0, 2.05 + sin(t * 1.5) * 0.09, 0)
	stone.scale = Vector3.ONE * (1.0 - worn * 0.25)
	for k in 2:
		var ring := root.get_node("Ring%d" % k) as Node3D
		ring.rotation = Vector3(sin(t * 0.7 + k) * 0.5 + worn * 0.6, t * (0.8 + worn * 2.0) * (1.0 if k == 0 else -1.0), cos(t * 0.6 + k * 2.0) * 0.4)
	var veil := root.get_node("Light") as GeometryInstance3D
	var struck := maxf(0.0, float(root.get_meta("struck", 0.0)) - delta * 3.0)
	if z.bar_time > 2.42:
		struck = 1.0
	root.set_meta("struck", struck)
	_lit(veil, "struck", struck)
	_lit(veil, "gone", clampf(0.45 + worn * 0.55 - struck * 0.3, 0.0, 1.0))


# --- All of them ----------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	var state := z._current_anim
	var warning := z.is_warning()
	var speed := moving if moving > 0.05 else 0.0
	match z.model_id:
		"warden":
			if state == "m_swipe" and warning:
				state = "m_rear" # (an ordinary blow: drawn back while it warns, let go as the warning ends)
			pose_warden(root, state, act_t, t, speed, delta)
			var shield := root.get_node("Hips/Chest/ArmL/Fore/Hand/Shield") as Node3D
			var whole := not bool(root.get_meta("bare", false))
			if shield.visible != whole:
				shield.visible = whole
			if whole:
				var struck := maxf(0.0, float(root.get_meta("struck", 0.0)) - delta * 4.0)
				root.set_meta("struck", struck)
				_lit(shield.get_node("Light"), "struck", struck)
		"lumen": pose_lumen(root, state, warning, act_t, t, speed, delta)
		"glasswing": pose_glasswing(z, root, t, delta)
		"prism":
			pose_prism(z, root, state, warning, act_t, t, speed, delta)
		"cantor": pose_cantor(root, state, act_t, t, speed, delta)
		"colossus": pose_colossus(root, state, warning, act_t, t, speed, delta)
		"skyray": pose_skyray(z, root, state, warning, t, delta)
		"ward_stone": pose_ward(z, root, t, delta)
		"astrarch": AstrarchModel.pose(z, root, state, warning, act_t, t, speed, delta)


static func death_time(id: String) -> float:
	return float(DEATH_TIMES.get(id, 2.4))


## Struck down, each comes apart where it stands: its plates thrown off by their own light going out, falling
## each its own way, ringing as they land, and gone to dust.
static func begin_death(z: Zombie, root: Node3D) -> void:
	if z.model_id == "astrarch":
		AstrarchModel.begin_death(z, root)
		return
	break_up(z, root, 3.0 if z.model_id in ["colossus", "skyray"] else 1.5 if z.model_id == "ward_stone" else 1.0)


## Every piece of a body let go at once, out and up from its middle (also Endins's: EndinsModels).
static func break_up(z: Zombie, root: Node3D, size: float) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.has_meta("fused"):
			continue # (drawn from the pieces: thrown as a piece itself, it was gone for good, LL-101)
		if mi.has_meta("no_flash") or not mi.is_visible_in_tree():
			mi.visible = false
			continue
		var at := mi.global_position - root.global_position + mi.global_basis * mi.mesh.get_aabb().get_center()
		var out := Vector3(at.x, 0, at.z)
		out = out.normalized() if out.length() > 0.05 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		mi.set_meta("fall", {"xf": mi.global_transform, "v": (out * randf_range(0.8, 2.6) + Vector3.UP * randf_range(1.0, 3.6)) * sqrt(size),
			"spin": Vector3(randf_range(-7, 7), randf_range(-5, 5), randf_range(-7, 7)) / size, "at": mi.global_transform * mi.mesh.get_aabb().get_center(), "rest": false})
	z.world.fx_mist(z.centre(), 1.2 * size)


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	if z.model_id == "astrarch":
		AstrarchModel.fall(z, root, k, delta)
		return
	pieces_fall(z, root, k, delta, death_time(z.model_id), "porcelain_tick")


## And each of them falls, bounces and lies, ringing as it does, until they all go.
static func pieces_fall(z: Zombie, root: Node3D, k: float, delta: float, total: float, tick: String) -> void:
	var gone := clampf((k - total + 0.8) / 0.8, 0.0, 1.0)
	var rang := false
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.has_meta("fall"):
			continue
		var f: Dictionary = mi.get_meta("fall")
		var xf: Transform3D = f["xf"]
		var at: Vector3 = f["at"]
		if not bool(f["rest"]):
			var v: Vector3 = f["v"]
			v.y -= 13.0 * delta
			var next := at + v * delta
			var spin: Vector3 = f["spin"]
			var turn := Basis.from_euler(spin * delta)
			var floor_y := z.world.ground_at(at) + 0.08
			if z.world.map_id == "astravale" and z.world.terrain.island_at(at.x, at.z) < 0 and not z.world.terrain.on_deck(at.x, at.z):
				floor_y = -1000.0 # over the edge: down into the cloud
			if next.y < floor_y:
				next.y = floor_y
				rang = rang or v.y < -2.5
				v = Vector3(v.x * 0.45, -v.y * 0.28, v.z * 0.45)
				spin *= 0.4
				if v.length() < 0.5:
					f["rest"] = true
			xf = Transform3D(turn * xf.basis, next + turn * (xf.origin - at))
			f["v"] = v
			f["spin"] = spin
			f["at"] = next
			f["xf"] = xf
		mi.global_transform = Transform3D(xf.basis.scaled(Vector3.ONE * maxf(0.01, 1.0 - gone)), (f["at"] as Vector3) + (xf.origin - (f["at"] as Vector3)) * (1.0 - gone))
	if rang and k < 1.6 and z.world.now - float(root.get_meta("rang", -9.0)) > 0.16:
		root.set_meta("rang", z.world.now)
		AstraBeam.hear(z.world, tick, z.position, -6.0)


## The body whole again, for the next time it is sent out.
static func restore(root: Node3D) -> void:
	for key: StringName in [&"bare", &"images", &"struck", &"rang", &"rise"]:
		if root.has_meta(key):
			root.remove_meta(key)
	for label: String in ["Image1", "Image2"]:
		if root.has_node(label):
			(root.get_node(label) as Node3D).visible = false
