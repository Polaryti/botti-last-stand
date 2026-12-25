class_name IslandScenes
extends RefCounted
## The Store's scenes for the Archipelagos' Map Upgrades (IslandAid), each on an UpgradeShowcase's stage: an archer
## stands with somebody and shoots at what comes, by the thing its island is known for. The springs, the hearth and
## the bell are the ones a night has.

const LOOP := {"altar_keepers": 4.0, "harvest_militia": 4.0, "lodge_wardens": 4.2, "founders_guild": 4.0, "harbour_watch": 4.0, "keepers_of_hours": 4.0}
const ARCHER := {"altar_keepers": Vector2(1.35, -0.55), "harvest_militia": Vector2(0.0, -0.95), "lodge_wardens": Vector2(1.45, -0.6), "founders_guild": Vector2(1.45, -0.35), "harbour_watch": Vector2(1.45, -0.2), "keepers_of_hours": Vector2(1.45, -0.35)}
const FOE_FROM := Vector2(-2.5, 1.5)
const FOE_TO := Vector2(-0.75, 0.95)
const PROP := {"altar_keepers": Vector2(-0.75, -0.75), "harvest_militia": Vector2(0.0, -0.95), "lodge_wardens": Vector2(-0.7, -0.75), "founders_guild": Vector2(-0.55, -0.85), "harbour_watch": Vector2(0.1, -1.35), "keepers_of_hours": Vector2(-0.45, -0.95)}
const SHOTS := [0.7, 1.5, 2.3, 3.1]
const WALL := 2.2
const HEAL := Color(0.45, 0.95, 0.55)
const TIMBER := Color(0.45, 0.31, 0.18)


static func stage_height(id: String) -> float:
	return 4.9 if id == "harvest_militia" else 4.3


static func build(s: UpgradeShowcase, id: String) -> void:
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


static func play(s: UpgradeShowcase, id: String, t: float) -> void:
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
