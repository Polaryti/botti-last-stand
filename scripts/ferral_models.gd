class_name FerralModels
extends RefCounted
## The Ferrals (docs/TORNADA.md): beasts of many kinds that the Forge has been into. Iron grown through the hide, a furnace
## where there was a chest, and a glow behind the ribs that brightens before a blow. Those that live are sculpted, one
## skin on bones (tools/beasts, BeastRig), and moved by BeastMoves; what they build is made here, on pivots. All face
## +Z. What they do is FerralMind.
##   hyena_grenadier  stooped, laughing, on all fours when it runs; bombs, and claws
##   boar_bulwark     behind the door of a boiler, with a crankshaft for a club
##   hare_marksman    starved, half its face sewn under sacking, a red glass for an eye
##   badger_engineer  puts up guns, and burns whoever comes to stop it
##   weasel_sapper    never off its four feet, a keg alight on its back
##   ox_breacher      a ram bolted between its horns
##   wolf_reaver      goes round you with the others until it has its line; blades grown out of its arms
##   iron_rook        a carrion bird with an iron beak and a bomb
##   ferral_gun       what the badgers put up      ferral_pylon  a damper: magic goes out round it
##   land_crawler     an engine in the likeness of what drives it: treads, saws and a jaw
##   quartermistress  a she-bear, half her face iron, and a cannon from the elbow down
##   overture_boiler  what feeds the train         marshal_karrag   what is left of a rhinoceros

const KINDS := ["hyena_grenadier", "boar_bulwark", "hare_marksman", "badger_engineer", "weasel_sapper", "ox_breacher", "wolf_reaver", "iron_rook",
	"ferral_gun", "ferral_pylon", "land_crawler", "quartermistress", "overture_boiler", "marshal_karrag"]
const BEASTS := ["hyena_grenadier", "boar_bulwark", "hare_marksman", "badger_engineer", "weasel_sapper", "ox_breacher", "wolf_reaver", "quartermistress", "marshal_karrag"]
const DEATH_TIMES := {"hyena_grenadier": 3.2, "boar_bulwark": 3.4, "hare_marksman": 3.2, "badger_engineer": 3.2, "weasel_sapper": 1.2, "ox_breacher": 3.8, "wolf_reaver": 3.2, "iron_rook": 1.8,
	"ferral_gun": 2.0, "ferral_pylon": 2.6, "land_crawler": 5.0, "quartermistress": 5.0, "overture_boiler": 3.0, "marshal_karrag": 7.5}
const KNEELS := {"quartermistress": 1.3, "marshal_karrag": 2.6} # those who go down on their knees first, for so long
const MACHINES := ["ferral_gun", "ferral_pylon", "overture_boiler"]

const IRON := Color(0.2, 0.195, 0.21)
const IRON_PALE := Color(0.36, 0.35, 0.37)
const COAL := Color(0.09, 0.085, 0.09)
const RUST := Color(0.42, 0.21, 0.11)
const BRASS := Color(0.82, 0.57, 0.22)
const BRASS_DARK := Color(0.46, 0.3, 0.12)
const LEATHER := Color(0.32, 0.18, 0.1)
const LEATHER_DARK := Color(0.19, 0.11, 0.07)
const CLOTH := Color(0.5, 0.09, 0.065) # the red they all wear somewhere
const CLOTH_DARK := Color(0.3, 0.055, 0.045)
const BONE := Color(0.88, 0.82, 0.68)
const FIRE := Color(1.0, 0.5, 0.16)
const EYE := Color(1.0, 0.78, 0.25)
const NOSE := Color(0.07, 0.05, 0.05)
const WOOD := Color(0.36, 0.22, 0.13)


static func _part(parent: Node3D, key: String, build: Callable, look := "", at := Vector3.ZERO) -> MeshInstance3D:
	return GelmarModels._part(parent, "fer_" + key, build, look, at)


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"ferral_gun": _gun(root)
		"ferral_pylon": _pylon(root)
		"overture_boiler": _boiler(root)
		_:
			var rig := BeastRig.make(id)
			root.add_child(rig)
			root.set_meta("beast", rig)
			if id in ["badger_engineer", "marshal_karrag", "land_crawler"]:
				var jet := BeastJet.new()
				jet.name = "Jet"
				jet.size = 1.0 if id == "badger_engineer" else 2.0
				root.add_child(jet)
	return root


static func rig_of(root: Node3D) -> BeastRig:
	return root.get_meta("beast") as BeastRig if root.has_meta("beast") else null


# --- What they throw, and what they build ---------------------------------------------------------------------------------

static func _bomb(l: LowPoly, at: Vector3, s: float) -> void:
	l.ovoid(at, Vector3.ONE * 0.13 * s, IRON, COAL, 5, 8)
	l.prism(at + Vector3(0, 0.1, 0) * s, at + Vector3(0, 0.17, 0) * s, 0.045 * s, 0.045 * s, 6, BRASS)
	l.prism(at + Vector3(0, 0.17, 0) * s, at + Vector3(0.05, 0.27, 0) * s, 0.012 * s, 0.01 * s, 4, BONE.darkened(0.3))
	l.prism(at + Vector3(-0.131, 0, 0) * s, at + Vector3(0.131, 0, 0) * s, 0.05 * s, 0.05 * s, 6, CLOTH)


static func _gun(root: Node3D) -> void:
	_part(root, "gu_feet", func(l: LowPoly) -> void:
		for k in 3:
			var a := TAU * k / 3.0
			l.prism(Vector3(0, 0.75, 0), Vector3(sin(a) * 0.8, 0.0, cos(a) * 0.8), 0.06, 0.05, 5, IRON)
			l.box(Vector3(sin(a) * 0.8, 0.03, cos(a) * 0.8), Vector3(0.24, 0.08, 0.24), RUST)
		l.prism(Vector3(0, 0.62, 0), Vector3(0, 0.9, 0), 0.2, 0.17, 9, BRASS_DARK)
		l.box(Vector3(0.5, 0.2, -0.3), Vector3(0.4, 0.36, 0.3), WOOD))
	var top := BigRig.pivot(root, Vector3(0, 1.05, 0), "Top")
	_part(top, "gu_top", func(l: LowPoly) -> void:
		l.box(Vector3(0, 0.06, -0.12), Vector3(0.42, 0.42, 0.62), IRON)
		l.prism(Vector3(-0.24, 0.1, -0.1), Vector3(-0.42, 0.1, -0.1), 0.24, 0.24, 12, BRASS)
		l.prism(Vector3(0, 0.36, -0.2), Vector3(0, 0.72, -0.26), 0.05, 0.06, 6, COAL)
		for s: float in [-1.0, 1.0]:
			l.turned_box(Vector3(s * 0.36, 0.12, 0.26), Vector3(0.42, 0.72, 0.05), RUST, Basis(Vector3.UP, s * 0.45))
			for k in 3:
				l.box(Vector3(s * 0.36, -0.12 + k * 0.24, 0.31), Vector3.ONE * 0.05, BRASS)
		for k in 6: # six barrels
			var a := TAU * k / 6.0
			l.prism(Vector3(cos(a) * 0.075, 0.08 + sin(a) * 0.075, 0.18), Vector3(cos(a) * 0.075, 0.08 + sin(a) * 0.075, 0.98), 0.034, 0.03, 6, IRON_PALE)
		for z: float in [0.4, 0.86]:
			l.prism(Vector3(0, 0.08, z), Vector3(0, 0.08, z + 0.06), 0.14, 0.14, 10, BRASS))
	_part(top, "gu_eye", func(l: LowPoly) -> void: l.ovoid(Vector3(0.13, 0.32, 0.2), Vector3(0.05, 0.05, 0.03), Color(1.0, 0.5, 0.3), Color(1.0, 0.2, 0.1), 3, 6), "glow")


## A damper: an iron fork as tall as a house's first floor, that never stops ringing.
static func _pylon(root: Node3D) -> void:
	_part(root, "py_base", func(l: LowPoly) -> void:
		for k in 4:
			var a := TAU * (k + 0.5) / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			l.prism(d * 1.05 + Vector3.UP * 0.1, d * 0.42 + Vector3.UP * 1.3, 0.13, 0.1, 6, RUST)
			l.box(d * 1.05 + Vector3.UP * 0.1, Vector3(0.44, 0.3, 0.44), IRON, Vector3(0, rad_to_deg(a), 0))
			l.prism(d * 1.05 + Vector3.UP * 0.2, d * 1.05 + Vector3.UP * 0.5, 0.07, 0.07, 6, BRASS)
		l.prism(Vector3(0, 0.9, 0), Vector3(0, 1.5, 0), 0.5, 0.4, 10, IRON)
		l.prism(Vector3(0, 1.16, 0), Vector3(0, 1.28, 0), 0.52, 0.52, 10, BRASS)
		for k in 5: # the coils
			l.prism(Vector3(0, 1.5 + k * 0.17, 0), Vector3(0, 1.61 + k * 0.17, 0), 0.36 - k * 0.02, 0.36 - k * 0.02, 11, Color(0.6, 0.27, 0.13) if k % 2 == 0 else COAL)
		l.prism(Vector3(0, 2.36, 0), Vector3(0, 2.5, 0), 0.34, 0.3, 10, IRON_PALE))
	var fork := BigRig.pivot(root, Vector3(0, 2.46, 0), "Fork")
	_part(fork, "py_fork", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			var p := MapAstra.bend(Vector3.ZERO, Vector3(s * 0.52, 0.1, 0), Vector3(s * 0.4, 0.7, 0), 4)
			for k in 4:
				l.prism(p[k], p[k + 1], 0.14, 0.13, 6, IRON_PALE)
			l.prism(Vector3(s * 0.4, 0.66, 0), Vector3(s * 0.36, 1.9, 0), 0.13, 0.1, 6, IRON_PALE)
			l.box(Vector3(s * 0.36, 1.94, 0), Vector3(0.3, 0.12, 0.3), BRASS))
	_part(fork, "py_heart", func(l: LowPoly) -> void:
		l.ovoid(Vector3(0, 0.95, 0), Vector3(0.13, 0.26, 0.13), Color(1.0, 0.7, 0.35), Color(1.0, 0.3, 0.1), 5, 8), "glow")


static func _boiler(root: Node3D) -> void:
	_part(root, "bl_tank", func(l: LowPoly) -> void:
		l.prism(Vector3(0, 1.9, -1.5), Vector3(0, 1.9, 1.5), 1.25, 1.25, 14, RUST)
		for z: float in [-1.45, -0.72, 0.0, 0.72, 1.33]:
			l.prism(Vector3(0, 1.9, z), Vector3(0, 1.9, z + 0.12), 1.33, 1.33, 14, IRON)
		for s: float in [-1.0, 1.0]:
			l.ovoid(Vector3(0, 1.9, s * 1.5), Vector3(1.22, 1.22, 0.4), RUST, IRON, 6, 14)
			l.box(Vector3(s * 0.8, 0.45, 0), Vector3(0.3, 1.0, 2.4), IRON)
			for z: float in [-0.9, 0.9]:
				l.prism(Vector3(s * 0.5, 3.0, z), Vector3(s * 0.5, 3.8, z), 0.12, 0.14, 7, BRASS)
				l.prism(Vector3(s * 0.5, 3.76, z), Vector3(s * 0.5, 3.9, z), 0.22, 0.2, 7, BRASS_DARK)
		l.prism(Vector3(0, 3.1, 0), Vector3(0, 3.7, 0), 0.4, 0.3, 9, BRASS)
		for k in 8:
			var a := TAU * k / 8.0
			l.box(Vector3(cos(a) * 1.0, 1.9 + sin(a) * 1.0, 1.86), Vector3.ONE * 0.12, BRASS)
		l.prism(Vector3(-1.28, 2.3, 0.4), Vector3(-1.42, 2.3, 0.4), 0.32, 0.3, 11, BONE) # its gauge
		l.box(Vector3(-1.44, 2.38, 0.46), Vector3(0.03, 0.24, 0.04), CLOTH, Vector3(-40, 0, 0)))
	_part(root, "bl_fire", func(l: LowPoly) -> void:
		for s: float in [-1.0, 1.0]:
			for k in 4:
				l.box(Vector3(s * 1.27, 1.45 - k * 0.0, (k - 1.5) * 0.34 - 0.5), Vector3(0.06, 0.6, 0.16), FIRE.lightened(0.15 * (k % 2))), "glow")


# --- How they move -------------------------------------------------------------------------------------------------------

static func animate(z: Zombie, root: Node3D, delta: float, moving: float, t: float, act_t: float) -> void:
	drive(root, z.model_id, z._current_anim, z.is_warning(), act_t, t, moving, delta, z)


## The same without a Zombie, for whoever shows one standing (the Codex, the reviews).
static func drive(root: Node3D, id: String, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float, z: Zombie = null) -> void:
	var k := minf(1.0, delta * 9.0)
	match id:
		"ferral_gun":
			var top := root.get_node("Top") as Node3D
			top.rotation.x = lerpf(top.rotation.x, 0.1 if state == "" else 0.0, k)
			top.position.z = lerpf(top.position.z, -0.14 * maxf(0.0, sin(t * 40.0)) if state == "m_throw" and not warning else 0.0, minf(1.0, delta * 20.0))
			return
		"ferral_pylon":
			var fork := root.get_node("Fork") as Node3D
			fork.scale = Vector3(1.0 + sin(t * 47.0) * 0.012, 1, 1)
			fork.rotation.y += delta * 0.6
			return
		"overture_boiler":
			root.scale = Vector3.ONE * (1.0 + sin(t * 9.0) * 0.004)
			return
	var rig := rig_of(root)
	if z: # struck since the last time: it gives (every phone sees the flash, so every phone sees this)
		var lit := z._flash > 0.0
		if lit and not bool(root.get_meta("lit", false)):
			var from := z.world.player.global_position if z.world.player else z.position + Vector3.BACK
			rig.flinch(((z.position - from) * Vector3(1, 0, 1)).normalized(), 5.0 / maxf(5.0, rig.shape.tall * 6.0))
		root.set_meta("lit", lit)
	if not id in BEASTS:
		rig.look_after()
	match id:
		"iron_rook": _fly(rig, state, t, speed, delta)
		"land_crawler": _roll(rig, float(root.get_meta("aim", 0.0)), state, warning, act_t, t, speed, delta)
		_:
			_carry(rig, id, state, warning, act_t, delta)
			rig.drive(state, warning, act_t, speed, delta)
			if z and rig.step_done > 0:
				if id in ["ox_breacher", "quartermistress", "marshal_karrag"] and speed > 0.5:
					_tread(z, id)
				rig.step_done = 0
	var jet := root.get_node_or_null("Jet") as BeastJet
	if jet:
		var on := state == "m_breath" and not warning
		jet.blow(on, delta)
		if on or jet.visible:
			jet.global_transform = Transform3D(root.global_basis.orthonormalized(), rig.mark("muzzle" if id == "badger_engineer" else "mouth"))


## The heavy ones are felt coming.
static func _tread(z: Zombie, id: String) -> void:
	var big := id != "ox_breacher"
	z.world.sfx_at("mammoth_step", z.position, 0.0 if big else -9.0)
	if z.world.player:
		var far := z.world.player.global_position.distance_to(z.position)
		if big and far < 22.0:
			z.world.player.shake(0.05 * (1.0 - far / 22.0) * (1.6 if id == "marshal_karrag" else 1.0))


## What is held and what hangs.
static func _carry(rig: BeastRig, id: String, state: String, warning: bool, act_t: float, delta: float) -> void:
	var k := minf(1.0, delta * 10.0)
	match id:
		"hare_marksman":
			var aiming := state in ["m_cast", "m_sting"]
			var way := Basis.IDENTITY
			var firm := 0.0
			if aiming:
				var kick := 0.24 * (1.0 - smoothstep(0.0, 0.4, act_t)) if state == "m_sting" else 0.0
				way = Basis(Vector3.RIGHT, -kick)
				firm = 1.0
			elif state == "":
				way = Basis.from_euler(Vector3(-0.5, 0.85, 0.25)) # across it, ready
				firm = 1.0
			elif state == "m_gore":
				way = Basis(Vector3.RIGHT, 0.06)
				firm = 1.0
			rig.held["gun"] = (rig.held.get("gun", way) as Basis).slerp(way, k).orthonormalized()
			rig.hold = lerpf(rig.hold, firm, k)
		"badger_engineer":
			var way := Basis(Vector3.RIGHT, 0.5 if state == "" else 0.0)
			rig.held["torch"] = (rig.held.get("torch", way) as Basis).slerp(way, k).orthonormalized()
			rig.hold = lerpf(rig.hold, 0.0 if state == "m_sweep" else 1.0, k)
		"boar_bulwark": # upright, whatever the arm behind it does; but let hang while it lets off steam
			var way := Basis.from_euler(Vector3(0.05, deg_to_rad(rig._pose[BeastRig.CW]) * 0.6 - 0.25, 0.0))
			rig.held["shield"] = (rig.held.get("shield", way) as Basis).slerp(way, k).orthonormalized()
			rig.hold = lerpf(rig.hold, 0.0 if state in ["m_swell", "m_slam"] else 1.0, k * 0.7)
		"marshal_karrag":
			var out := 0.0
			if state in ["m_slam", "m_swipe"] and not warning:
				out = 0.62 * smoothstep(0.03, 0.1, act_t) * (1.0 - smoothstep(0.35, 0.9, act_t))
			rig.slid["piston"] = Vector3(0.0, -out, 0.25 * out)
			for i in 3:
				var sway := sin(rig.clock * 1.3 - i * 0.8) * 3.0
				rig.carried["cloak%d" % i] = Basis.from_euler(Vector3(deg_to_rad(clampf(-rig._tail.x * 0.3, -12.0, 26.0) + sway + 4.0), deg_to_rad(rig._tail.y * 0.25), 0.0))


## The Rook: its wings, its neck, and what it carries.
static func _fly(rig: BeastRig, state: String, t: float, speed: float, delta: float) -> void:
	var b := rig.shape.bone
	var s := rig.skeleton
	var stoop := clampf((speed - 8.5) / 4.0, 0.0, 1.0)
	rig.clock += delta * lerpf(1.0, 0.25, stoop) * (1.0 + 0.25 * sin(t * 0.7))
	var w := rig.clock * 9.5
	var glide := maxf(stoop, smoothstep(0.35, 0.8, sin(t * 0.63)))
	var up := lerpf(sin(w) * 38.0, 9.0 + sin(t * 2.0) * 3.0, glide)
	var lag := lerpf(sin(w - 0.9) * 32.0 - 10.0, -7.0, glide)
	var tip := lerpf(sin(w - 1.7) * 30.0 - 6.0, 12.0, glide)
	var fold := stoop * 46.0
	for k in 2:
		var n := "_l" if k == 0 else "_r"
		var side := 1.0 if k == 0 else -1.0
		s.set_bone_pose_rotation(b["wing" + n], Basis.from_euler(Vector3(0, deg_to_rad(fold * 0.5) * side, deg_to_rad(up) * side)).get_rotation_quaternion())
		s.set_bone_pose_rotation(b["wing2" + n], Basis.from_euler(Vector3(0, deg_to_rad(fold) * side, deg_to_rad(lag) * side)).get_rotation_quaternion())
		s.set_bone_pose_rotation(b["wing3" + n], Basis.from_euler(Vector3(0, deg_to_rad(fold * 0.6) * side, deg_to_rad(tip) * side)).get_rotation_quaternion())
	var pitch := deg_to_rad(lerpf(-8.0, 34.0, stoop))
	s.set_bone_pose_rotation(b.body, Basis.from_euler(Vector3(pitch, 0, 0)).get_rotation_quaternion())
	s.set_bone_pose_position(b.body, rig.shape.at[b.body] + Vector3(0, -sin(w) * 0.07 * (1.0 - glide), 0))
	s.set_bone_pose_rotation(b.neck, Basis.from_euler(Vector3(-pitch * 0.5, sin(t * 1.3) * 0.25, 0)).get_rotation_quaternion())
	s.set_bone_pose_rotation(b.head, Basis.from_euler(Vector3(-pitch * 0.4 + 0.1, sin(t * 1.3 + 0.4) * 0.3, sin(t * 0.9) * 0.2)).get_rotation_quaternion())
	s.set_bone_pose_rotation(b.jaw, Basis(Vector3.RIGHT, maxf(0.0, sin(t * 2.2) - 0.7) * 1.8 + stoop * 0.5).get_rotation_quaternion())
	s.set_bone_pose_rotation(b.tail, Basis.from_euler(Vector3(sin(t * 1.9) * 0.12 + 0.1, 0, sin(t * 1.1) * 0.25)).get_rotation_quaternion())


## The Land-Crawler: its turret, its wheels and its saws; and its jaw, which never stops.
static func _roll(rig: BeastRig, want: float, state: String, warning: bool, act_t: float, t: float, speed: float, delta: float) -> void:
	var b := rig.shape.bone
	var s := rig.skeleton
	rig.clock += delta * (1.0 + speed)
	var charging := state == "m_charge"
	var chew := sin(t * (22.0 if charging else 5.0))
	var gape := 0.5 if state == "m_breath" else 0.0
	s.set_bone_pose_position(b.hull, rig.shape.at[b.hull] + Vector3(0, absf(sin(t * 19.0)) * 0.014, -0.12 * (1.0 - smoothstep(0.0, 0.4, act_t)) if state == "m_throw" and not warning else 0.0))
	var pitch := lerpf(float(rig.get_meta("pitch", 0.0)), (-0.09 if warning else 0.05) if charging else 0.05 * (1.0 - smoothstep(0.0, 0.5, act_t)) if state == "m_throw" and not warning else 0.0, minf(1.0, delta * 5.0))
	rig.set_meta("pitch", pitch)
	s.set_bone_pose_rotation(b.hull, Quaternion(Vector3.RIGHT, pitch))
	s.set_bone_pose_rotation(b.jaw, Quaternion(Vector3.RIGHT, 0.16 + 0.12 * chew + gape))
	s.set_bone_pose_rotation(b.maw, Quaternion(Vector3.RIGHT, -0.05 - 0.05 * chew - gape * 0.4))
	var yaw := lerp_angle(float(rig.get_meta("yaw", 0.0)), want, minf(1.0, delta * 4.0))
	rig.set_meta("yaw", yaw)
	s.set_bone_pose_rotation(b.turret, Quaternion(Vector3.UP, yaw))
	s.set_bone_pose_rotation(b.gun, Quaternion(Vector3.RIGHT, -0.22 if state == "m_throw" else -0.05))
	var shot := 0.75 * (1.0 - smoothstep(0.0, 0.5, act_t)) if state == "m_throw" and not warning else 0.0
	s.set_bone_pose_position(b.gun, rig.shape.at[b.gun] - rig.shape.at[b.turret] + Vector3(0, 0, -shot))
	var spin := float(rig.get_meta("saw", 0.0)) + delta * (30.0 if charging or state == "m_sweep" else 9.0)
	rig.set_meta("saw", fmod(spin, TAU))
	var roll := float(rig.get_meta("roll", 0.0)) + delta * speed / 0.6
	rig.set_meta("roll", fmod(roll, TAU))
	for n: String in ["_l", "_r"]:
		s.set_bone_pose_rotation(b["saw" + n], Quaternion(Vector3.RIGHT, spin))
		for i in 4:
			s.set_bone_pose_rotation(b["wheel%d%s" % [i, n]], Quaternion(Vector3.RIGHT, roll))
	if rig.ember:
		var heat := 0.8 + 0.15 * sin(t * 6.0) + (0.8 if warning or state == "m_breath" else 0.0)
		rig.ember.albedo_color = Color(heat, heat, heat)


# --- The end of them -----------------------------------------------------------------------------------------------------

static func death_time(id: String) -> float:
	return DEATH_TIMES[id]


static func begin_death(z: Zombie, root: Node3D) -> void:
	if z.model_id in MACHINES:
		AstraModels.break_up(z, root, 2.4 if z.model_id == "overture_boiler" else 1.1)
		z.world.fx_blast(z.centre(), 3.4 if z.model_id == "overture_boiler" else 1.3, Color(1.0, 0.6, 0.25, 0.8))
		return
	if z.model_id in ["land_crawler", "weasel_sapper"]:
		z.world.fx_blast(z.centre(), 3.4 if z.model_id == "land_crawler" else 2.2, Color(1.0, 0.6, 0.25, 0.8))
	if z.model_id in BEASTS and not KNEELS.has(z.model_id):
		_let_go(z, root, 4.2 if z.model_id != "ox_breacher" else 2.4)


## What killed it throws it: away from whoever was nearest.
static func _let_go(z: Zombie, root: Node3D, hard: float) -> void:
	var from := z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	var p := z.world.nearest_player(z.position)
	if p and p.global_position.distance_to(z.position) < 40.0:
		from = p.global_position
	var way := (z.position - from) * Vector3(1, 0, 1)
	way = way.normalized() if way.length() > 0.01 else Vector3.BACK
	rig_of(root).let_go(way * hard * randf_range(0.7, 1.25), z.world.ground_at(z.position))


static func fall(z: Zombie, root: Node3D, k: float, delta: float) -> void:
	var total := death_time(z.model_id)
	if z.model_id in MACHINES:
		AstraModels.pieces_fall(z, root, k, delta, total, "ferral_clank")
		return
	var rig := rig_of(root)
	var jet := root.get_node_or_null("Jet") as BeastJet
	if jet:
		jet.blow(false, delta)
	if z.model_id == "iron_rook":
		root.rotation.z += delta * 9.0
		root.position.y = -smoothstep(0.0, 0.6, k) * maxf(0.0, z.position.y - z.world.ground_at(z.position) - 0.2)
		return
	if z.model_id == "land_crawler": # it goes on burning, and settles, and burns out
		if fposmod(k, 0.55) < delta and k < total - 1.4:
			z.world.fx_blast(z.centre() + Vector3(randf_range(-1.4, 1.4), randf_range(-0.2, 1.4), randf_range(-1.8, 1.8)), randf_range(0.9, 1.8), Color(1.0, 0.55, 0.2, 0.8))
			z.world.sfx_at("ferral_clank", z.position, 2.0)
		root.rotation.z = 0.12 * smoothstep(0.1, 0.5, k)
		root.position.y = -0.3 * smoothstep(0.2, 0.7, k) - smoothstep(total - 1.1, total, k) * 3.0
		var heat := maxf(0.0, 1.0 - k / total) * (0.7 + 0.3 * sin(k * 30.0))
		if rig.ember:
			rig.ember.albedo_color = Color(heat, heat, heat)
		return
	var kneels := float(KNEELS.get(z.model_id, 0.0))
	if kneels > 0.0 and rig.fallen == null:
		rig._count = 11
		rig.drive("m_stag", false, k, 0.0, delta)
		if k < kneels:
			return
		_let_go(z, root, 1.6)
	if rig.fallen:
		if rig.fallen.settled < 0.25:
			rig.fallen.step(delta)
		if rig.fallen.landed and not root.has_meta("fall_down"):
			root.set_meta("fall_down", true)
			var big := rig.shape.tall
			z.world.fx_dust(z.position, 0.8 * big)
			z.world.sfx_at("earth_slam" if big > 1.3 else "ferral_clank", z.position, 2.0 if big > 1.3 else -6.0)
	root.position.y = -smoothstep(total - 0.7, total, k) * rig.shape.tall * 0.75


static func restore(root: Node3D) -> void:
	root.rotation = Vector3.ZERO
	root.position.y = 0.0
	root.scale = Vector3.ONE
	var rig := rig_of(root)
	if rig:
		rig.get_up()
