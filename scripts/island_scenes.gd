class_name IslandScenes
extends RefCounted
## The Store's scenes for the Archipelagos' Map Upgrades (IslandAid), each on an UpgradeShowcase's stage: an archer
## stands with somebody and shoots at what comes, by the thing its island is known for. The springs, the hearth and
## the bell are the ones a night has.

const LOOP := {"altar_keepers": 4.0, "harvest_militia": 4.0, "lodge_wardens": 4.2, "founders_guild": 4.0, "harbour_watch": 4.0, "keepers_of_hours": 4.0, "the_carriers": 4.4, "the_lamplighters": 5.0, "the_tram_drivers": 4.8}
const ARCHER := {"altar_keepers": Vector2(1.35, -0.55), "harvest_militia": Vector2(0.0, -0.95), "lodge_wardens": Vector2(1.45, -0.6), "founders_guild": Vector2(1.45, -0.35), "harbour_watch": Vector2(1.45, -0.2), "keepers_of_hours": Vector2(1.45, -0.35)}
const FOE_FROM := Vector2(-2.5, 1.5)
const FOE_TO := Vector2(-0.75, 0.95)
const PROP := {"altar_keepers": Vector2(-0.75, -0.75), "harvest_militia": Vector2(0.0, -0.95), "lodge_wardens": Vector2(-0.7, -0.75), "founders_guild": Vector2(-0.55, -0.85), "harbour_watch": Vector2(0.1, -1.35), "keepers_of_hours": Vector2(-0.45, -0.95)}
const SHOTS := [0.7, 1.5, 2.3, 3.1]
const WALL := 2.2
const HEAL := Color(0.45, 0.95, 0.55)
const TIMBER := Color(0.45, 0.31, 0.18)


static func stage_height(id: String) -> float:
	return {"harvest_militia": 4.9, "the_carriers": 4.0, "the_lamplighters": 3.9, "the_tram_drivers": 4.3}.get(id, 4.3)


static func build(s: UpgradeShowcase, id: String) -> void:
	match id:
		"the_carriers":
			_build_carriers(s)
			return
		"the_lamplighters":
			_build_lamplighters(s)
			return
		"the_tram_drivers":
			_build_trams(s)
			return
	s._ground_shadow(0.7)
	var navy := id in ["founders_guild", "harbour_watch", "keepers_of_hours"]
	var archer := PathScenes._person_at(s, "armada_musketeer" if navy else "lodge_hunter", "bow" if not navy else "", ARCHER[id], FOE_TO)
	if navy:
		var gun := MeshInstance3D.new()
		gun.mesh = NavyLook.arm("armada_musketeer")
		gun.rotation = WeaponDefs.hand_rotation("musket")
		gun.scale = Vector3.ONE * 0.8 / (archer["node"] as Node3D).scale.x
		(archer["hand"] as Node3D).get_parent().add_child(gun)
	s._person = archer
	s._parts["foe"] = PathScenes._zombie_at(s, FOE_FROM, {"harbour_watch": "draugr", "keepers_of_hours": "sandbound"}.get(id, "normal_a"), ARCHER[id])
	var arrows: Array[MeshInstance3D] = []
	for i in SHOTS.size():
		arrows.append(PathScenes._bar(s, MagitechLook.CRYSTAL if navy else Color(0.85, 0.78, 0.6), 0.05 if navy else 0.035))
	s._parts["arrows"] = arrows
	var at := PathScenes._sp(s, PROP[id])
	match id:
		"altar_keepers":
			var bowl := s._piece(IslandAid.spring_mesh())
			bowl.position = at
			var water := s._piece(s._mesh(func(l: LowPoly) -> void:
				l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.14, 0), 1.1, 1.1, 12, Color(0.3, 0.75, 0.85))
				l.prism(Vector3(0, 0.5, 0), Vector3(0, 1.5, 0), 0.08, 0.04, 5, Color(0.85, 1.0, 1.0))
				for k in 6:
					var a := TAU * k / 6.0
					l.prism(Vector3(0, 1.45, 0), Vector3(cos(a) * 0.42, 0.55, sin(a) * 0.42), 0.035, 0.05, 4, Color(0.6, 0.95, 1.0))), MesenllaBuilder.glow_material())
			water.position = at
			s._parts["water"] = water
			var friend := PathScenes._person_at(s, "ascendant", "ruin_greataxe", Vector2(0.4, 0.35), FOE_TO)
			s._parts["friend"] = friend
			_motes(s)
		"harvest_militia":
			var wall := s._piece(s._mesh(func(l: LowPoly) -> void:
				var stone := Color(0.72, 0.66, 0.54)
				for x: float in [-1.75, 1.75]:
					for y in 4:
						l.box(Vector3(x, 0.28 + y * 0.55, 0), Vector3(1.4, 0.53, 0.9), stone.darkened(0.06 * ((y + int(x)) % 2)))
				l.box(Vector3(0, WALL - 0.2, 0), Vector3(2.2, 0.42, 0.9), stone.darkened(0.08))
				for k in 7:
					l.box(Vector3(-2.2 + k * 0.73, WALL + 0.17, 0.34), Vector3(0.42, 0.34, 0.2), stone.lightened(0.04))
				for k in 4: # the gate, and its bands
					l.box(Vector3(-0.8 + k * 0.53, (WALL - 0.4) * 0.5, 0.12), Vector3(0.5, WALL - 0.42, 0.22), TIMBER.lightened(0.06 * (k % 2)))
				for y: float in [0.4, 1.3]:
					l.box(Vector3(0, y, 0.26), Vector3(2.1, 0.12, 0.05), Color(0.8, 0.6, 0.25))
				for k in 5: # a sheaf over the lintel
					l.prism(Vector3(0, WALL - 0.45, 0.5), Vector3((k - 2) * 0.13, WALL - 0.02, 0.52), 0.03, 0.06, 4, Color(0.96, 0.78, 0.36))))
			wall.position = at
			wall.rotation.y = -s.rotation.y
			(archer["holder"] as Node3D).position += Vector3.UP * WALL
			var friend := PathScenes._person_at(s, "lodge_hunter", "mace", Vector2(0.85, 0.05), PROP[id])
			s._parts["friend"] = friend
			s._parts["knock"] = s._puff(Color(1.0, 0.85, 0.5), 6)
		"lodge_wardens":
			var camp := TrappersGuild.camp_model()
			camp.scale = Vector3.ONE * 0.75
			s.add_child(camp)
			camp.position = at
			camp.rotation.y = -s.rotation.y + 0.5
			s._parts["camp"] = camp
			s._parts["caught"] = s._puff(Color(1.0, 0.7, 0.35), 8)
			var friend := PathScenes._person_at(s, "ranger", "bow", Vector2(0.35, 0.2), PROP[id])
			s._parts["friend"] = friend
			_motes(s)
		"founders_guild":
			var frame := s._piece(s._mesh(func(l: LowPoly) -> void:
				for x: float in [-1.0, 1.0]:
					l.prism(Vector3(x * 1.15, 0, 0.35), Vector3(x * 0.95, 2.9, 0), 0.1, 0.09, 6, TIMBER)
					l.prism(Vector3(x * 1.15, 0, -0.35), Vector3(x * 0.95, 2.9, 0), 0.1, 0.09, 6, TIMBER.darkened(0.1))
				l.box(Vector3(0, 2.95, 0), Vector3(2.3, 0.2, 0.26), TIMBER.darkened(0.15))
				l.box(Vector3(0, 3.08, 0), Vector3(2.4, 0.06, 0.32), MagitechLook.GOLD)))
			frame.position = at
			frame.rotation.y = -s.rotation.y + 0.25
			var bell := s._piece(CampanaBuilder.bell_mesh(1.25))
			bell.position = at + Vector3.UP * 2.85
			bell.rotation.y = frame.rotation.y
			s._parts["bell"] = bell
			var waves: Array[MeshInstance3D] = []
			for k in 2:
				waves.append(s._ring(Color(1.0, 0.82, 0.4), 0.7, 0.03))
			s._parts["waves"] = waves
			s._parts["stars"] = PathScenes._stars(s)
		"harbour_watch":
			# A great gun on its ring, run out over a piece of the wall.
			var gun_node := Node3D.new()
			s.add_child(gun_node)
			gun_node.position = at
			gun_node.rotation.y = -s.rotation.y - 0.35
			gun_node.scale = Vector3.ONE * 0.62
			var gun_mesh := MeshInstance3D.new()
			gun_mesh.mesh = s._mesh(func(l: LowPoly) -> void:
				l.box(Vector3(0, 0.22, 0), Vector3(3.0, 0.44, 2.4), Color(0.5, 0.52, 0.6))
				for x: float in [-1.15, 1.15]:
					l.box(Vector3(x, 0.72, 1.05), Vector3(0.6, 0.56, 0.3), Color(0.42, 0.44, 0.52))
					l.box(Vector3(x, 1.04, 1.05), Vector3(0.66, 0.1, 0.36), Color(0.92, 0.96, 1.0))
				MapGelmar._great_gun(l, Vector3(0, 0.44, -0.3)))
			gun_node.add_child(gun_mesh)
			s._parts["gun"] = gun_node
			s._parts["fire"] = s._puff(Color(1.0, 0.8, 0.45), 9)
			s._parts["ice"] = s._puff(Color(0.7, 0.93, 1.0), 10)
		"keepers_of_hours":
			# The water clock: a face of blue tile in a brass ring, its hands going back.
			var clock := Node3D.new()
			s.add_child(clock)
			clock.position = at + Vector3.UP * 1.75
			clock.rotation.y = -s.rotation.y + 0.2
			var face := MeshInstance3D.new()
			face.mesh = s._mesh(func(l: LowPoly) -> void:
				# the tower it is set in, behind the face: a shaft, a band of tile, a foot
				l.box(Vector3(0, -0.85, -0.47), Vector3(1.4, 1.6, 0.5), Color(0.64, 0.56, 0.44))
				l.box(Vector3(0, -1.36, -0.45), Vector3(1.5, 0.12, 0.56), Color(0.1, 0.32, 0.48))
				l.box(Vector3(0, -1.65, -0.42), Vector3(1.75, 0.2, 0.7), Color(0.5, 0.43, 0.34))
				l.prism(Vector3(0, 0, -0.2), Vector3(0, 0, 0.0), 1.18, 1.18, 24, Color(0.8, 0.6, 0.28))
				l.prism(Vector3(0, 0, 0.0), Vector3(0, 0, 0.05), 1.02, 1.02, 24, Color(0.1, 0.32, 0.48))
				for k in 12:
					var a := TAU * k / 12.0
					l.box(Vector3(sin(a) * 0.86, cos(a) * 0.86, 0.07), Vector3(0.07, 0.07 if k % 3 else 0.2, 0.04), Color(1.0, 0.86, 0.55), Vector3(0, 0, -rad_to_deg(a))))
			clock.add_child(face)
			var hands: Array[MeshInstance3D] = []
			for k in 2:
				var hand := MeshInstance3D.new()
				hand.mesh = s._mesh(func(l: LowPoly) -> void:
					l.box(Vector3(0, 0.3 if k else 0.4, 0.1 + 0.03 * k), Vector3(0.09 if k else 0.06, 0.6 if k else 0.8, 0.03), Color(1.0, 0.95, 0.8)))
				clock.add_child(hand)
				hands.append(hand)
			s._parts["hands"] = hands
			_motes(s)
			s._parts["friend"] = archer


static func _motes(s: UpgradeShowcase) -> void:
	var out: Array[MeshInstance3D] = []
	for i in 6:
		out.append(PathScenes._dot(s, HEAL, 0.05))
	s._parts["motes"] = out


# --- The Carriers: the beast itself on its way with the fort on its back, and one of them at the gong -----------

const BEAST := 0.054 # how small it is on the stage

static func _build_carriers(s: UpgradeShowcase) -> void:
	s._ground_shadow(0.5)
	var beast := RodamonBeast.new()
	var hold := Node3D.new()
	s.add_child(hold)
	hold.scale = Vector3.ONE * BEAST
	hold.position = PathScenes._sp(s, Vector2(-0.38, -2.2)) - Vector3.UP * RodamonLand.GROUND * BEAST
	hold.rotation.y = -s.rotation.y - PI * 0.5 + 0.3 # side on, its head to the right
	hold.add_child(beast)
	s._parts["beast"] = beast
	var town := MeshInstance3D.new()
	town.mesh = s._mesh(func(l: LowPoly) -> void:
		var f := RodamonLand.FLOOR
		var size := RodamonLand.RIM * 0.74
		for k in 26: # the wall of stakes
			var a := TAU * k / 26.0
			var at := Vector3(sin(a) * size.x, f, cos(a) * size.y)
			l.turned_box(at + Vector3.UP * 1.1, Vector3(TAU * (size.x + size.y) * 0.5 / 26.0, 2.8, 0.7), TIMBER.darkened(0.1 * (k % 3)), Basis(Vector3.UP, a))
			if k % 6 == 1: # a lamp on it, and a flag
				l.prism(at + Vector3.UP * 4.0, at + Vector3.UP * 9.0, 0.22, 0.16, 5, TIMBER.darkened(0.3))
				l.box(at + Vector3(0, 8.0, 1.3), Vector3(0.14, 1.5, 2.6), [Color(0.72, 0.16, 0.14), Color(0.9, 0.7, 0.26)][(k / 6) % 2])
		for h: Vector3 in [Vector3(-5, 0, -19), Vector3(6, 0, -13), Vector3(-7, 0, -8), Vector3(5, 0, -2), Vector3(-6, 0, 4), Vector3(7, 0, 9), Vector3(-5, 0, 16), Vector3(3, 0, 21)]: # their houses, white under thatch
			var at := Vector3(h.x, f, h.z)
			l.box(at + Vector3.UP * 1.7, Vector3(4.2, 3.4, 5.2), Color(0.9, 0.86, 0.76))
			for side: float in [-1.0, 1.0]:
				l.turned_box(at + Vector3(side * 1.35, 5.0, 0), Vector3(0.6, 5.0, 6.0), Color(0.72, 0.56, 0.3).darkened(0.08 if side > 0.0 else 0.0), Basis(Vector3.BACK, side * 0.62))
			l.box(at + Vector3(0, 1.3, 2.62), Vector3(1.2, 2.2, 0.1), Color(1.0, 0.8, 0.4)))
	beast.add_child(town)
	# The gong, before it, and who strikes it.
	var at := PathScenes._sp(s, Vector2(-0.95, 0.5))
	var gong := Node3D.new()
	s.add_child(gong)
	gong.position = at
	gong.rotation.y = -s.rotation.y + 0.45
	gong.scale = Vector3.ONE * 0.62
	var frame := MeshInstance3D.new()
	frame.mesh = s._mesh(func(l: LowPoly) -> void:
		for x: float in [-1.35, 1.35]:
			l.prism(Vector3(x, 0, 0), Vector3(x, 3.1, 0), 0.16, 0.13, 6, TIMBER.darkened(0.25))
			l.prism(Vector3(x, 0, -0.5), Vector3(x, 0, 0.5), 0.13, 0.13, 5, TIMBER.darkened(0.3))
		l.box(Vector3(0, 3.05, 0), Vector3(3.3, 0.24, 0.26), TIMBER))
	gong.add_child(frame)
	var disc := MeshInstance3D.new()
	disc.position = Vector3(0, 2.75, 0)
	disc.mesh = s._mesh(func(l: LowPoly) -> void:
		for x: float in [-0.6, 0.6]:
			l.prism(Vector3(x, 0.25, 0), Vector3(x * 0.8, -0.3, 0), 0.03, 0.03, 4, Color(0.3, 0.3, 0.32))
		l.prism(Vector3(0, -1.2, -0.06), Vector3(0, -1.2, 0.06), 1.12, 1.12, 20, MapGelmar.BRASS)
		l.prism(Vector3(0, -1.2, 0.05), Vector3(0, -1.2, 0.12), 0.86, 0.8, 18, MapGelmar.BRASS.darkened(0.3))
		l.ovoid(Vector3(0, -1.2, 0.14), Vector3(0.36, 0.36, 0.16), MapGelmar.BRASS, MapGelmar.BRASS.darkened(0.2), 4, 10))
	gong.add_child(disc)
	s._parts["disc"] = disc
	s._person = PathScenes._person_at(s, "lodge_hunter", "mace", Vector2(-0.1, 0.95), Vector2(-0.95, 0.5))
	s._parts["gong_at"] = at + Vector3.UP * 0.96
	var waves: Array[MeshInstance3D] = []
	for k in 3:
		waves.append(s._ring(Color(1.0, 0.82, 0.4), 0.7, 0.025))
	s._parts["waves"] = waves


static func _play_carriers(s: UpgradeShowcase, t: float) -> void:
	var beast: RodamonBeast = s._parts["beast"]
	var before := float(s._parts.get("t", t))
	s._parts["t"] = t
	var step := t - before if t >= before else 0.016
	beast.walk(step)
	beast.position.y = beast.bob
	const BEAT := 1.1
	s._play(s._person["anim"], "1H_Melee_Attack_Chop" if t < 1.9 else "Idle", 1.0)
	var rung := t - BEAT
	if before < BEAT and t >= BEAT:
		beast.call_out()
	(s._parts["disc"] as Node3D).rotation.x = sin(rung * 9.0) * 0.24 * exp(-rung * 1.1) if rung > 0.0 else 0.0
	for k in 3:
		var age := (rung - k * 0.32) / 1.5
		var wave: MeshInstance3D = s._parts["waves"][k]
		wave.visible = age > 0.0 and age < 1.0
		wave.position = (s._parts["gong_at"] as Vector3)
		wave.basis = Basis(Vector3.UP, -s.rotation.y + 0.45) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (0.7 + age * 1.7))
		(wave.material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - age)


# --- The Lamplighters: a street lamp lit with a long pole, and what walks in the dark turned to stone by it -----

static func _build_lamplighters(s: UpgradeShowcase) -> void:
	s._ground_shadow(0.6)
	var post := s._piece(s._mesh(func(l: LowPoly) -> void:
		var iron := Color(0.2, 0.22, 0.28)
		l.prism(Vector3.ZERO, Vector3(0, 0.3, 0), 0.26, 0.2, 8, Color(0.62, 0.55, 0.44))
		l.prism(Vector3(0, 0.3, 0), Vector3(0, 2.7, 0), 0.075, 0.05, 7, iron)
		for y: float in [0.5, 1.5, 2.55]:
			l.prism(Vector3(0, y, 0), Vector3(0, y + 0.07, 0), 0.11, 0.11, 8, MapGelmar.BRASS)
		for x: float in [-1.0, 1.0]:
			l.prism(Vector3(0, 2.4, 0), Vector3(x * 0.26, 2.62, 0), 0.025, 0.02, 4, iron)
		l.prism(Vector3(0, 2.72, 0), Vector3(0, 2.78, 0), 0.17, 0.2, 6, iron)
		for k in 6:
			var a := TAU * k / 6.0
			l.prism(Vector3(sin(a) * 0.19, 2.78, cos(a) * 0.19), Vector3(sin(a) * 0.25, 3.2, cos(a) * 0.25), 0.016, 0.016, 4, iron)
		l.prism(Vector3(0, 3.2, 0), Vector3(0, 3.42, 0), 0.31, 0.06, 6, iron)
		l.ovoid(Vector3(0, 3.48, 0), Vector3.ONE * 0.07, MapGelmar.BRASS, MapGelmar.BRASS, 3, 6)))
	post.position = PathScenes._sp(s, Vector2(0.15, -0.5))
	s._parts["lamp_at"] = post.position + Vector3.UP * 2.98
	var flame := s._piece(s._mesh(func(l: LowPoly) -> void: l.ovoid(Vector3.ZERO, Vector3(0.12, 0.17, 0.12), Color(1.0, 0.92, 0.66), Color(1.0, 0.7, 0.3), 5, 8)), MesenllaBuilder.glow_material())
	flame.position = s._parts["lamp_at"]
	s._parts["flame"] = flame
	var halo := PathScenes._dot(s, Color(1.0, 0.8, 0.45), 0.42, 0.3)
	halo.position = s._parts["lamp_at"]
	s._parts["halo"] = halo
	s._parts["pool"] = s._ring(Color(1.0, 0.82, 0.45), 0.8, 0.035)
	# The lamplighter, and the pole with its own small flame.
	s._person = PathScenes._person_at(s, "lodge_hunter", "", Vector2(1.15, 0.05), Vector2(0.15, -0.5))
	s._parts["pole"] = s._piece(s._mesh(func(l: LowPoly) -> void:
		l.prism(Vector3(0, 0, 0.4), Vector3(0, 0, -2.1), 0.03, 0.022, 6, TIMBER)
		l.prism(Vector3(0, 0, -2.0), Vector3(0, 0, -2.16), 0.045, 0.045, 6, MapGelmar.BRASS)))
	var tip := s._piece(s._mesh(func(l: LowPoly) -> void: l.ovoid(Vector3.ZERO, Vector3(0.055, 0.09, 0.055), Color(1.0, 0.92, 0.66), Color(1.0, 0.6, 0.2), 4, 6)), MesenllaBuilder.glow_material())
	s._parts["tip"] = tip
	# A Sleeper of Endins, awake in the dark.
	var clay := EndinsModels.build("sleeper")
	clay.scale = Vector3.ONE * 0.95
	s.add_child(clay)
	s._parts["clay"] = clay
	var marble := StandardMaterial3D.new()
	marble.albedo_color = Color(0.72, 0.68, 0.6)
	marble.roughness = 1.0
	s._parts["marble"] = marble
	s._parts["dust"] = s._puff(Color(0.86, 0.8, 0.68), 9)


const LIT_AT := 1.9
static func _play_lamplighters(s: UpgradeShowcase, t: float) -> void:
	var on := UpgradeShowcase._window(t, LIT_AT, LIT_AT + 0.18) * (1.0 - UpgradeShowcase._window(t, 4.7, 5.0))
	var flicker := 1.0 + 0.06 * sin(t * 17.0) + 0.04 * sin(t * 29.0)
	(s._parts["flame"] as Node3D).visible = on > 0.02
	(s._parts["flame"] as Node3D).scale = Vector3.ONE * maxf(0.05, on) * flicker
	(s._parts["halo"] as Node3D).visible = on > 0.02
	(s._parts["halo"] as Node3D).scale = Vector3.ONE * (0.6 + 0.4 * on) * flicker
	var pool: MeshInstance3D = s._parts["pool"]
	var foot := (s._parts["lamp_at"] as Vector3) * Vector3(1, 0, 1)
	pool.position = foot + Vector3.UP * 0.03
	pool.visible = on > 0.02
	pool.scale = Vector3.ONE * (0.3 + 1.9 * UpgradeShowcase._ease_out(UpgradeShowcase._window(t, LIT_AT, LIT_AT + 0.5)))
	(pool.material_override as StandardMaterial3D).albedo_color.a = 0.6 * on
	# The pole, up to the lamp and down again.
	var who: Node3D = s._person["holder"]
	s._play(s._person["anim"], "Idle")
	var hand := who.position + Vector3.UP * 1.0 + (foot - who.position * Vector3(1, 0, 1)).normalized() * 0.32
	var rest := hand + ((foot - hand * Vector3(1, 0, 1)).normalized() * 0.5 + Vector3.UP).normalized() * 2.1
	var up := UpgradeShowcase._window(t, 0.7, LIT_AT) * (1.0 - UpgradeShowcase._window(t, 2.4, 3.2))
	var end := rest.lerp((s._parts["lamp_at"] as Vector3) + Vector3.DOWN * 0.12, smoothstep(0.0, 1.0, up))
	var pole: Node3D = s._parts["pole"]
	pole.basis = Basis.looking_at((end - hand).normalized(), Vector3.UP) * Basis.from_scale(Vector3(1, 1, hand.distance_to(end) / 2.12))
	pole.position = hand
	(s._parts["tip"] as Node3D).position = end + Vector3.UP * 0.05
	(s._parts["tip"] as Node3D).scale = Vector3(1, flicker * 1.05, 1)
	# It comes for them; the light falls on it, and it is a statue again.
	var clay: Node3D = s._parts["clay"]
	var from := PathScenes._sp(s, Vector2(-2.3, 0.9))
	var to := PathScenes._sp(s, Vector2(-0.95, 0.35))
	var k := UpgradeShowcase._window(t, 0.0, LIT_AT + 0.1)
	clay.position = from.lerp(to, k)
	clay.rotation.y = UpgradeShowcase._facing(from, who.position) + PI
	if t < LIT_AT + 0.1:
		BigRig.pose(clay, "chase", false, 0.0, t, from.distance_to(to) / (LIT_AT + 0.1), 0.016)
	var stone := t >= LIT_AT + 0.1 and t < 4.8
	if stone != bool(s._parts.get("stone", false)):
		s._parts["stone"] = stone
		for part: MeshInstance3D in clay.find_children("*", "MeshInstance3D", true, false):
			if not part.has_meta("own"):
				part.set_meta("own", part.material_override)
			part.material_override = s._parts["marble"] if stone else part.get_meta("own")
	s._show_puff(s._parts["dust"], t - LIT_AT - 0.1, 0.8, 0.8)
	(s._parts["dust"] as Node3D).position = clay.position + Vector3.UP * 0.9


# --- The Tram Drivers: a car comes in along its line, and whoever of the Ferrals stood under it goes out the other side ----

const TRAM_SIZE := 0.56
const TRAM_LINE := 2.75
const TRAM_HITS := 1.0

static func _build_trams(s: UpgradeShowcase) -> void:
	s._ground_shadow(0.7)
	s._parts["way"] = (PathScenes._sp(s, Vector2(3.4, -0.5)) - PathScenes._sp(s, Vector2(-3.4, -0.5))).normalized()
	s._parts["mid"] = PathScenes._sp(s, Vector2(0.0, -0.45))
	var line := PathScenes._bar(s, Color(0.62, 0.9, 1.0), 0.035)
	PathScenes._lay(line, (s._parts["mid"] as Vector3) + Vector3.UP * TRAM_LINE - (s._parts["way"] as Vector3) * 3.6, (s._parts["mid"] as Vector3) + Vector3.UP * TRAM_LINE + (s._parts["way"] as Vector3) * 3.6)
	var car := TornadaTram.make()
	car.scale = Vector3.ONE * TRAM_SIZE
	s.add_child(car)
	s._parts["car"] = car
	var hyena := FerralModels.build("hyena_grenadier")
	hyena.scale = Vector3.ONE * 0.86
	s.add_child(hyena)
	s._parts["hyena"] = hyena
	s._parts["bang"] = s._puff(Color(0.95, 0.85, 0.65), 9)
	s._person = PathScenes._person_at(s, "lodge_hunter", "", Vector2(1.3, 0.75), Vector2(-0.4, 0.9))
	var waves: Array[MeshInstance3D] = []
	for k in 2:
		waves.append(s._ring(Color(1.0, 0.86, 0.45), 0.7, 0.03))
	s._parts["waves"] = waves


static func _play_trams(s: UpgradeShowcase, t: float) -> void:
	var way: Vector3 = s._parts["way"]
	var mid: Vector3 = s._parts["mid"]
	var car: Node3D = s._parts["car"]
	# In from one side, a halt in the middle for whoever is getting on, and away.
	var k := -4.4 + 4.4 * UpgradeShowcase._ease_out(UpgradeShowcase._window(t, 0.3, 2.4)) + 4.6 * pow(UpgradeShowcase._window(t, 3.6, 4.8), 2.0)
	car.position = mid + Vector3.UP * TRAM_LINE + way * k
	car.basis = Basis.looking_at(way, Vector3.UP).scaled(Vector3.ONE * TRAM_SIZE) * Basis(Vector3.BACK, sin(t * 2.3) * 0.02)
	var hyena: Node3D = s._parts["hyena"]
	var stood := mid + way * -0.2
	var off := clampf((t - TRAM_HITS) / 0.9, 0.0, 1.0)
	hyena.visible = t < TRAM_HITS + 0.95
	hyena.position = stood + (way * 2.6 + Vector3(0, 0, 0)) * off + Vector3.UP * (4.0 * off * (1.0 - off) * 1.3)
	hyena.basis = (Basis(Vector3.UP, atan2(-way.x, -way.z)) * Basis(Vector3.RIGHT, off * 7.0)).scaled(Vector3.ONE * 0.86 * (1.0 - 0.6 * smoothstep(0.7, 1.0, off)))
	FerralModels.drive(hyena, "hyena_grenadier", "stagger" if off > 0.0 else "m_laugh", false, t, t, 0.0, 0.016)
	s._show_puff(s._parts["bang"], t - TRAM_HITS, 0.7, 0.8)
	(s._parts["bang"] as Node3D).position = stood + Vector3.UP * 1.1
	for n in 2: # its bell
		var age := (t - 0.55 - n * 0.28) / 0.8
		var wave: MeshInstance3D = s._parts["waves"][n]
		wave.visible = age > 0.0 and age < 1.0
		wave.position = car.position + Vector3.DOWN * 0.5 + way * 1.4
		wave.scale = Vector3.ONE * (0.3 + age * 1.3)
		(wave.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - age)
	s._play(s._person["anim"], "Idle" if t < 2.6 else "1H_Melee_Attack_Chop" if t < 3.2 else "Idle", 0.7)


static func play(s: UpgradeShowcase, id: String, t: float) -> void:
	match id:
		"the_carriers":
			_play_carriers(s, t)
			return
		"the_lamplighters":
			_play_lamplighters(s, t)
			return
		"the_tram_drivers":
			_play_trams(s, t)
			return
	var archer: Dictionary = s._person
	var ah: Node3D = archer["holder"]
	var foe: Dictionary = s._parts["foe"]
	var fh: Node3D = foe["holder"]
	var from := PathScenes._sp(s, FOE_FROM)
	var to := PathScenes._sp(s, FOE_TO)
	var held := id == "founders_guild" and t > 1.5 and t < 2.9 # staggered by the peal
	fh.position = from.lerp(to, UpgradeShowcase._window(t, 0.0, 2.0))
	fh.rotation.y = UpgradeShowcase._facing(from, to)
	s._play(foe["anim"], "Hit_A" if held else "Walking_A" if t < 2.0 else "Death_A" if t > 3.3 else "1H_Melee_Attack_Chop", 0.5 if held else 1.0)
	ah.rotation.y = UpgradeShowcase._facing(ah.position, fh.position)
	var drawing := false
	for at: float in SHOTS:
		drawing = drawing or (t > at - 0.35 and t < at + 0.15)
	s._play(archer["anim"], "2H_Ranged_Shoot" if drawing else "Idle", 1.3)
	var bow := ah.position + Vector3.UP * 1.3
	for i in SHOTS.size():
		var k := UpgradeShowcase._window(t, SHOTS[i], SHOTS[i] + 0.2)
		var aim := fh.position + Vector3.UP
		var head := bow.lerp(aim, k)
		PathScenes._lay(s._parts["arrows"][i], head - (aim - bow).normalized() * 0.5, head)
		(s._parts["arrows"][i] as MeshInstance3D).visible = k > 0.0 and k < 1.0
		if not held:
			PathScenes._struck(s, foe, t, SHOTS[i] + 0.2)
	var at := PathScenes._sp(s, PROP[id])
	match id:
		"altar_keepers":
			(s._parts["water"] as Node3D).scale = Vector3(1, 1.0 + 0.07 * sin(t * 7.0), 1)
			(s._parts["water"] as Node3D).rotation.y = t
		"harvest_militia":
			var friend: Dictionary = s._parts["friend"]
			s._play(friend["anim"], "1H_Melee_Attack_Chop", 0.9)
			var beat := fmod(t + 0.35, 1.0)
			s._show_puff(s._parts["knock"], beat, 0.3, 0.22)
			(s._parts["knock"] as Node3D).position = at + PathScenes._sp(s, Vector2(0.45, 0.45)) + Vector3.UP * 1.1
		"lodge_wardens":
			var grown := UpgradeShowcase._ease_out(UpgradeShowcase._window(t, 0.2, 1.2)) * (1.0 - UpgradeShowcase._window(t, 3.95, 4.2))
			var flame := (s._parts["camp"] as Node3D).get_node("Flame") as Node3D
			flame.scale = Vector3(1.0 + 0.08 * sin(t * 13.0), 0.9 + 0.2 * sin(t * 9.0) * sin(t * 5.3), 1.0 + 0.08 * cos(t * 11.0)) * maxf(0.12, grown * 1.25)
			s._show_puff(s._parts["caught"], t - 1.1, 0.6, 0.7)
			(s._parts["caught"] as Node3D).position = at + Vector3.UP * 0.6
		"founders_guild":
			var bell := s._parts["bell"] as Node3D
			bell.rotation.x = sin(t * 5.2) * 0.42 * (1.0 - UpgradeShowcase._window(t, 2.6, 4.0) * 0.75)
			for k in 2:
				var age := fmod(t + k * 0.6, 1.2) / 1.2
				var wave: MeshInstance3D = s._parts["waves"][k]
				wave.position = at + Vector3.UP * 0.05
				wave.scale = Vector3.ONE * (0.4 + age * 2.6)
				(wave.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - age)
			PathScenes._show_stars(s._parts["stars"], fh.position, t, held)
		"harbour_watch":
			var kick := UpgradeShowcase._window(t, 1.2, 1.26) * (1.0 - UpgradeShowcase._window(t, 1.3, 2.1))
			var gun := s._parts["gun"] as Node3D
			gun.position = at - gun.basis.z.normalized() * 0.16 * kick
			s._show_puff(s._parts["fire"], t - 1.2, 0.7, 0.9)
			(s._parts["fire"] as Node3D).position = at + gun.basis.z.normalized() * 1.9 + Vector3.UP * 1.35
			s._show_puff(s._parts["ice"], t - 1.55, 0.9, 1.1)
			(s._parts["ice"] as Node3D).position = to + Vector3(0.0, 0.3, 0.5)
		"keepers_of_hours":
			for k in 2:
				(s._parts["hands"][k] as Node3D).rotation.z = t * (TAU / 4.0 if k == 0 else TAU / 4.0 * 0.0) + (1.9 if k else 0.0) + (sin(t * TAU / 4.0) * 0.12 if k else 0.0)
	if s._parts.has("motes"):
		var who: Vector3 = (s._parts["friend"]["holder"] as Node3D).position
		for i in 6:
			var age := fmod(t * 0.9 + i * 0.17, 1.0)
			var a := TAU * i / 6.0 + t
			var mote: MeshInstance3D = s._parts["motes"][i]
			mote.visible = id != "lodge_wardens" or t > 1.2
			mote.position = who + Vector3(cos(a) * 0.42, 0.3 + age * 1.7, sin(a) * 0.42)
			mote.scale = Vector3.ONE * (1.0 - age * 0.6)
