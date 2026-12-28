extends RefCounted
## Tornada (docs/TORNADA.md): the front, the Ferrals, the Overture and what is given for it. Run by
## tests/two_lands_checks.gd, whose land(), foe(), stand() and gone() it uses.

var two: RefCounted
var t: Node
var w: World
var war: TornadaWar


func _init(lands: RefCounted) -> void:
	two = lands
	t = lands.t


func check(yes: bool, what: String) -> void:
	t.check(yes, what)


func mind(z: Zombie) -> FerralMind:
	return z.mesenlla_mind as FerralMind


func clear() -> void:
	for z: Zombie in w.zombies.duplicate():
		z.release()
	for m in w.find_children("*", "MistSeal", true, false):
		m.queue_free()


func run() -> void:
	var was := [Game.conquest, Game.conquest_map, Game.siege.duplicate()]
	Game.conquest = true
	Game.conquest_map = "tornada"
	Game.siege = {"held": Game.siege_begins(), "battle": 1, "round": 1, "seen": false}
	w = two.land("tornada", Game.Mode.NIGHT)
	war = w.astra_war as TornadaWar
	war.set_physics_process(false)
	w.director.set_process(false)
	w.director.running = true
	check(war != null and w.faces != null and war.land.walked and war.land.count == 7 and war.train != null, "Tornada: six districts round a hill, two faces to each, and a train")
	check(war.owned_count() == 2 and war.owned[TornadaLand.HILL] and war.phase == AstraWar.Phase.FLIGHT, "a siege begins aboard, with Crown Hill and two districts still yours (%d)" % war.owned_count())
	_ground()
	_canal_and_rails()
	_trams()
	await _front()
	await _ferrals()
	_overture()
	await _gear()
	_aid()
	_told()
	clear()
	await two.gone(w)
	Game.conquest = was[0]
	Game.conquest_map = was[1]
	Game.siege = was[2]


## Everything one has to reach can be walked to from every landing, whoever holds the city.
func _ground() -> void:
	for face in 2:
		var bad: Array[String] = []
		for i in war.land.count:
			w.faces.stand(i, face)
		for i in war.land.count:
			var goals := {"its standard": war.standard_at(i)}
			for k in 3:
				if i != war.land.capital:
					goals["damper %d" % k] = war.ward_at(i, k)
			if i == TornadaLand.AVENUE:
				for k in 3:
					goals["boiler %d" % k] = war.boiler_at(k)
				goals["the Marshal"] = war.marshal_at()
			for from in war.land.count:
				var begin := war.land.spot(from, war.land.landings[from].x, war.land.landings[from].y)
				for what: String in goals:
					var to: Vector3 = goals[what]
					var way := w.grid.path(begin, to)
					if way.is_empty() or Vector2(way[-1].x - to.x, way[-1].z - to.z).length() > (3.4 if what.begins_with("boiler") else 2.2):
						bad.append("%s of %s from %s" % [what, war.land.short[i], war.land.short[from]])
		check(bad.is_empty(), "%s: everything there is to reach can be walked to from every district (%s)" % [["held", "lost"][face], ", ".join(bad.slice(0, 12))])
	var off := 0
	for at in w.loot_spots:
		if not w.grid.is_free(w.grid.to_cell(at)) or absf(w.ground_at(at) - at.y) > 0.6:
			off += 1
	check(off == 0 and w.loot_spots.size() >= 30, "%d places for supplies, all on open ground" % w.loot_spots.size())


## Nothing stands where a tram goes by.
func _trams() -> void:
	for i in war.land.count:
		w.faces.stand(i, TornadaFaces.OURS)
	var space := w.get_world_3d().direct_space_state
	var bulk := BoxShape3D.new()
	bulk.size = Vector3(1.7, 2.0, 4.6)
	var struck := {}
	var low := INF
	for n in 400:
		war.trams.tick(n * 0.4, func(_i: int) -> bool: return true)
		for i in war.trams.cars.size():
			var car := war.trams.cars[i]
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = bulk
			q.collision_mask = 1 | Terrain.LAYER
			q.transform = Transform3D(car.basis, car.position + Vector3.DOWN * 1.55)
			low = minf(low, car.position.y - 2.6 - w.ground_at(car.position * Vector3(1, 0, 1)))
			if not space.intersect_shape(q, 1).is_empty():
				struck[war.land.short[i]] = true
	check(struck.is_empty() and low > 2.5, "the six trams go to and fro through nothing, %.1f m over the street (%s)" % [low, ", ".join(struck.keys())])


func _front() -> void:
	war._begin_war()
	war.phase = AstraWar.Phase.WAR
	clear()
	war._lay_front(0b001001) # the Avenue, and the Docks across from it
	check(war._strike_choices().all(func(i: int) -> bool: return i in [TornadaLand.AVENUE, TornadaLand.DOCKS]) and not war._strike_choices().is_empty(), "they march on a district of yours from the one beside it")
	war._lay_front(0b000001)
	check(war._strike_choices() == ([war.land.capital] as Array[int]), "with one district left they go for Crown Hill")
	war._lay_front(0b111111)
	check(war._strike_choices().is_empty(), "with all six yours there is nowhere to march from")
	war._lay_front(0b000011)
	war.resolve = 60.0
	war.lose(TornadaLand.MARKET)
	check(not war.owned[TornadaLand.MARKET] and war.phase == AstraWar.Phase.WAR and war.wards_left(TornadaLand.MARKET) == AstraWar.RETAKE_WARDS, "a district lost is theirs, with %d dampers up again" % AstraWar.RETAKE_WARDS)
	war._raise_wards(TornadaLand.MARKET)
	var pylons := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "ferral_pylon")
	check(pylons.size() == AstraWar.RETAKE_WARDS and war.near_damper(pylons[0].position + Vector3(4, 0, 0)) and not war.near_damper(pylons[0].position + Vector3(0, 0, 200)), "which are felt near them")
	w.player.burst_cd_left = 5.0
	w.player.dampen(0.5)
	check(is_equal_approx(w.player.burst_cd_left, 5.5), "near one what is on its way back comes slower")
	w.player.burst_cd_left = 0.0
	for z: Zombie in pylons:
		z.take_damage(99999.0, Vector3.FORWARD, 0.0, z.centre())
	check(war.wards_left(TornadaLand.MARKET) == 0, "broken, the standard can be raised")
	war.take(TornadaLand.MARKET)
	check(war.owned[TornadaLand.MARKET] and war.has("mends"), "and the district is yours, with what it gives")
	war.owned[TornadaLand.WORKS] = false
	two.stand(w, war.standard_at(TornadaLand.MARKET))
	check(war.button(w.player).is_empty(), "no tram runs while the Works are theirs")
	war.take(TornadaLand.WORKS)
	war.tram_ready = 0.0
	check(war.button(w.player).size() == 2 and war.button_ready(w.player), "with the Works taken, the tram stops at every standard of yours")
	war.press(w.player)
	check(war.tram_stop(w.player) >= 0 and war.tram_stop(w.player) != TornadaLand.MARKET and not war.button_ready(w.player), "one rides it to another of them, and it has to come back")
	clear()
	# A city lost: the match, and nothing else.
	var front: Dictionary = Game.siege.duplicate()
	war._lay_front(0)
	war.lose(war.land.capital)
	check(war.phase == AstraWar.Phase.LOST and Game.siege == front, "Crown Hill lost is the match lost, and the front is where it was")
	war.phase = AstraWar.Phase.WAR
	war.resolve = 100.0
	clear()
	await t.frames(2)


func _ferrals() -> void:
	war._lay_front(0b111111)
	var here := war.standard_at(TornadaLand.HILL)
	two.stand(w, here + Vector3(0, 0, 14))
	var boar: Zombie = two.foe(w, "boar_bulwark", here)
	boar.rotation.y = 0.0 # facing +Z
	check(is_equal_approx(mind(boar).absorb(boar, 100.0, Vector3(0, 0, -1)), 100.0 * FerralMind.SHIELD_TAKES) and is_equal_approx(mind(boar).absorb(boar, 100.0, Vector3(0, 0, 1)), 100.0), "a Boar's shield takes a blow from in front, and none from behind")
	mind(boar).phase = "valve"
	check(mind(boar).absorb(boar, 100.0, Vector3(0, 0, -1)) > 100.0, "letting off steam, it takes more")
	clear()
	var hare: Zombie = two.foe(w, "hare_marksman", here)
	mind(hare).cooldown = 0.0
	hare._sees = true
	mind(hare).tick(hare, w.player, Vector3.ZERO, 14.0, 0.05)
	check(mind(hare).phase == "aim" and hare.mesenlla_warning, "a Hare shows its thread before it shoots")
	hare.stun(0.5)
	check(mind(hare).phase == "" and not hare.mesenlla_warning, "and a blow that staggers it breaks the shot off")
	clear()
	var badger: Zombie = two.foe(w, "badger_engineer", here)
	mind(badger).cooldown_b = 0.0
	mind(badger).tick(badger, w.player, Vector3.ZERO, 14.0, 0.05)
	var building := mind(badger).phase == "build"
	for n in int(FerralMind.BUILD_TIME / 0.1) + 2:
		mind(badger).tick(badger, w.player, Vector3.ZERO, 14.0, 0.1)
	check(building and w.zombies.any(func(z: Zombie) -> bool: return z.type_id == "ferral_gun" and z.is_alive()), "a Badger puts up a gun")
	clear()
	var weasel: Zombie = two.foe(w, "weasel_sapper", here)
	var seals := w.find_children("*", "MistSeal", true, false).size()
	weasel.take_damage(99999.0, Vector3.FORWARD, 0.0, weasel.centre())
	await t.frames(1)
	check(w.find_children("*", "MistSeal", true, false).size() > seals, "a Weasel's keg goes off where it falls")
	clear()
	var ox: Zombie = two.foe(w, "ox_breacher", here)
	mind(ox).cooldown = 0.0
	ox._sees = true
	mind(ox).tick(ox, w.player, Vector3.ZERO, 14.0, 0.05)
	check(mind(ox).phase == "lower", "an Ox marks its line before it runs down it")
	clear()
	var m: Zombie = two.foe(w, "marshal_karrag", here)
	mind(m).phase = "enter"
	check(mind(m).absorb(m, 400.0, Vector3.FORWARD) == 0.0, "nothing hurts Marshal Karrag while he gets down from his train")
	mind(m).phase = ""
	war.boss = m
	war.overture_at = 0.0
	m.hp = m.max_hp * (FerralMind.ACT_TWO - 0.02)
	mind(m).tick(m, w.player, Vector3.ZERO, 14.0, 0.05)
	check(mind(m).act == 1 and mind(m).phase == "change", "at %d%% he opens the valves of his suit" % int(FerralMind.ACT_TWO * 100.0))
	mind(m).phase = ""
	m.hp = m.max_hp * (FerralMind.ACT_THREE - 0.02)
	mind(m).tick(m, w.player, Vector3.ZERO, 14.0, 0.05)
	check(mind(m).act == 2, "and at %d%% it burns" % int(FerralMind.ACT_THREE * 100.0))
	war.boss = null
	war.overture_at = -1.0
	clear()
	await t.frames(2)
	# What a mind shows, its body does, and every phone is told (it once did none of it: LL-167).
	var idle: Array[String] = []
	for id: String in FerralModels.BEASTS:
		var z: Zombie = two.foe(w, id, here)
		var rig := FerralModels.rig_of(z._visual)
		for state: String in ["", "m_swipe"] + ["m_howl", "m_charge", "m_cast"].filter(func(m_: String) -> bool: return BeastMoves.has(id, m_) or BeastMoves._find(id, m_, true) != null):
			z._current_anim = state
			z.mesenlla_warning = state != ""
			for n in 14:
				z._animate_custom(0.05, 0.0)
				rig._count = 11
			var now := ["hand_r", "hand_l", "head"].map(func(b_: String) -> Vector3: return rig.skeleton.get_bone_global_pose(rig.shape.bone[b_]).origin)
			if state == "":
				rig.set_meta("still", now)
			else:
				var was: Array = rig.get_meta("still")
				if range(3).all(func(k: int) -> bool: return (now[k] as Vector3).distance_to(was[k]) < 0.08 * rig.shape.tall):
					idle.append(id + " " + state)
			if not Net.ANIMS.has(state):
				idle.append(state + " is not sent")
		clear()
	check(idle.is_empty(), "every Ferral moves as its mind says (%s)" % ", ".join(idle))
	# Killed before anyone had looked at it, a beast falls from its feet and not from a point.
	var fresh := FerralModels.build("hyena_grenadier")
	w.add_child(fresh)
	var rig := FerralModels.rig_of(fresh)
	rig.let_go(Vector3(2, 0, 0), 0.0)
	check(rig.fallen._p[4].distance_to(rig.fallen._p[0]) > 0.3, "a beast killed at once falls whole")
	fresh.queue_free()
	var pack: Array[Zombie] = []
	for k in 6:
		pack.append(two.foe(w, "hyena_grenadier", here + Vector3(k * 1.2 - 3.0, 0, 9.0)))
	for z in pack:
		mind(z)._prey = w.player.get_instance_id()
	FerralMind._packed = -1.0
	var coming := pack.filter(func(z: Zombie) -> bool: return mind(z)._my_turn(z, w.player)).size()
	check(coming == FerralMind.COME_IN + 2, "of six Hyenas %d come in at once, and the rest go round" % coming)
	clear()
	for id: String in Game.TORNADA_POOLS:
		var d: Dictionary = ZombieDefs.ALL[id]
		var root := FerralModels.build(id)
		if root.get_child_count() == 0 or not Icons.exists(str(d["icon"]).split("+")[0]) or not Net.SOUNDS.has(str(Zombie.MESENLLA_DEATHS.get(id, ""))):
			check(false, "%s has a body, an icon and a death of its own" % id)
		root.free()


## Whoever is in the canal can walk out of it, and onto the barges; and nothing stands on the railway, in either face.
func _canal_and_rails() -> void:
	var stuck: Array[String] = []
	for i: int in [TornadaLand.MARKET, TornadaLand.WORKS, TornadaLand.DOCKS]:
		var goal := war.standard_at(i)
		for k in 26:
			var a := TornadaLand.bearing(i) + lerpf(-0.44, 0.44, k / 25.0)
			var d := Vector3(sin(a), 0, cos(a))
			for r: float in [84.0, 89.0]:
				var at := d * r
				if not w.grid.is_free(w.grid.to_cell(at)):
					continue
				if w.grid.route(Vector3(at.x, w.ground_at(at), at.z), goal).is_empty():
					stuck.append("%s %.0f, %.0f" % [war.land.short[i], at.x, at.z])
		for k in TornadaLand.BARGES.size():
			var a := TornadaLand.bearing(i) + TornadaLand.BARGES[k]
			var deck := Vector3(sin(a), 0, cos(a)) * 91.0
			var cell := w.grid.nearest_free(w.grid.to_cell(deck))
			var on := w.grid.to_world(cell)
			if TornadaLand.aboard(on.x, on.z, TornadaLand.bearing(i)) != k or w.grid.route(goal, Vector3(on.x, w.ground_at(on), on.z)).is_empty():
				stuck.append("barge %d of %s" % [k, war.land.short[i]])
	check(stuck.is_empty(), "one walks out of the canal anywhere along it, and aboard its barges (%s)" % ", ".join(stuck.slice(0, 4)))
	var space := w.get_world_3d().direct_space_state
	var bulk := BoxShape3D.new()
	bulk.size = Vector3(3.6, 3.2, 1.0)
	var on_it: Array[String] = []
	for face in 2:
		w.faces.stand(TornadaLand.AVENUE, face)
		w.faces.stand(TornadaLand.beside(TornadaLand.AVENUE)[0], face)
		for k in 93: # (past that something keeps anyone from walking out along it)
			var v := k - 46.0
			var p := TornadaLand.place(TornadaLand.AVENUE, TornadaLand.TRACK_U, v)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = bulk
			q.collision_mask = 1
			q.transform = Transform3D(Basis(Vector3.UP, TornadaLand.bearing(TornadaLand.AVENUE)), Vector3(p.x, 2.2, p.y))
			var there := space.intersect_shape(q, 1)
			if not there.is_empty():
				var owner_ := (there[0]["collider"] as CollisionObject3D)
				on_it.append("%d/%.0f %s" % [face, v, owner_.shape_owner_get_transform(owner_.shape_find_owner(int(there[0]["shape"]))).origin.round()])
	check(on_it.is_empty(), "nothing stands on the railway (%s)" % ", ".join(on_it.slice(0, 6)))


## The train: when it comes, what stops it, and what is left behind it.
func _overture() -> void:
	war._lay_front(0b011111)
	war.overture_at = -1.0
	war.gone_at = -1.0
	war.boilers = 0
	war._raised = 0
	war.war_from = 0.0
	w.director.elapsed = 20.0
	war._tick_orrery(0.05)
	check(war.overture_at < 0.0, "a battle begun with five districts leaves time to go for the last")
	w.director.elapsed = TornadaWar.OVERTURE_SOONEST + 1.0
	war._tick_orrery(0.05)
	check(war.overture_at > 0.0 and not war.train_here(), "and then the Overture whistles")
	w.director.elapsed = war.overture_at + TornadaWar.OVERTURE_WARN + TornadaTrain.RUN + 0.5
	war._shells = 99.0
	war._hands = 99.0
	war._tick_orrery(0.05)
	var three := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "overture_boiler" and z.is_alive())
	check(war.train_here() and three.size() == 3, "it stands in the station with its three boilers (%d)" % three.size())
	for z: Zombie in three:
		z.take_damage(99999.0, Vector3.FORWARD, 0.0, z.centre())
	check(war.boilers == 7, "broken, it is out of steam")
	war._tick_orrery(0.05)
	check(war.marshal_out and war.boss != null and war.boss.type_id == "marshal_karrag", "and Marshal Karrag gets down")
	mind(war.boss).phase = ""
	war.boss.take_damage(999999.0, Vector3.FORWARD, 0.0, war.boss.centre())
	check(war.phase == AstraWar.Phase.WON and war.gone_at > 0.0 and not war.freed(), "with him the battle is won")
	check(Game.siege["held"] == 0b011111 and Game.siege["battle"] == 2 and Game.siege["round"] == 1, "and the front stays where it stood (%s)" % Game.siege)
	war._lay_front(0b111111)
	war.phase = AstraWar.Phase.WAR
	var purse := Game.doubloons
	war.win()
	check(Game.doubloons == purse + TornadaWar.FREED_DOUBLOONS, "a city freed is paid for (%d)" % (Game.doubloons - purse))
	Game.doubloons = purse
	check(war.freed() and Game.siege["round"] == 2 and Game.siege["held"] == Game.siege_begins() and Game.siege["battle"] == 1, "won with all six, the city is free and the next siege is a new one")
	var easy := war.might()
	war.round_ = 3
	check(war.might().x > easy.x and war.might().y > easy.y, "and harder")
	war.round_ = 1
	war.phase = AstraWar.Phase.WAR
	war.overture_at = -1.0
	war.gone_at = -1.0
	war.marshal_out = false
	war.boilers = 0
	war._raised = 0
	war.boss = null
	clear()


## The Powder Maul, and the Magitechian's Black Powder and Damper (magitech_checks has their numbers).
func _gear() -> void:
	var p := w.player
	var held: Array = p.slots.duplicate()
	var d: Dictionary = WeaponDefs.ALL["powder_maul"]
	check(d["maps"] == ["tornada"] and WeaponDefs.mesh("powder_maul").get_surface_count() == 2 and Icons.weapon("powder_maul") == "powder_maul", "the Powder Maul is found on Tornada, with its model and icon")
	p.slots = ["powder_maul", null]
	p.current = 0
	p._equip()
	var here := war.standard_at(TornadaLand.HILL)
	two.stand(w, here)
	var keg: Vector3 = d["keg"]
	var one: Zombie = two.foe(w, "ox_breacher", here + Vector3(2, 0, 0))
	var far: Zombie = two.foe(w, "ox_breacher", here + Vector3(9, 0, 0))
	w.keg_off(p, one.centre(), keg)
	check(is_equal_approx(one.max_hp - one.hp, keg.z * p.damage_multiplier()) and is_equal_approx(far.hp, far.max_hp), "its charge does %d to whoever is within %.1f m, and nobody farther (%.0f)" % [int(keg.z), keg.y, one.max_hp - one.hp])
	p.slots = held
	p.current = 0
	p._equip()
	clear()
	await t.frames(2)


## The Tram Drivers, level by level.
func _aid() -> void:
	var level := w.aid_level
	war._lay_front(0b000011)
	war.phase = AstraWar.Phase.WAR
	two.stand(w, war.standard_at(TornadaLand.AVENUE))
	w.aid_level = 0
	check(not war.trams_run() and war.tram_every() == TornadaWar.TRAM_EVERY, "without the Tram Drivers nothing changes")
	w.aid_level = 1
	check(war.trams_run() and war.tram_every() == IslandAid.TRAM_READY and war.tram_stop(w.player) == TornadaLand.AVENUE, "Level 1: the trams run whoever has the Works, and oftener")
	w.aid_level = 3
	war.tram_ready = 0.0
	w.player.guard_left = 0.0
	w.player.hp = 10.0
	war.press(w.player)
	check(w.player.hp >= 10.0 + w.player.max_hp() * IslandAid.TRAM_MENDS - 0.5 or w.player.hp >= w.player.max_hp() - 0.5, "Level 3: a ride mends (%.0f)" % w.player.hp)
	w.player.guard_left = 99999.0
	w.aid_level = 4
	war.overture_at = -1.0
	war.boilers = 0
	war.call_overture()
	check(war.boilers_left() == 2, "Level 4: the Overture comes in with a boiler out")
	war.overture_at = -1.0
	war.boilers = 0
	w.aid_level = level


## What a phone that joins is told is what it shows.
func _told() -> void:
	war._lay_front(0b010110)
	war.overture_at = 200.0
	war.boilers = 5
	war.battle = 4
	war.round_ = 2
	var told: Array = bytes_to_var(var_to_bytes(war.state()))
	var had := [war.owned.duplicate(), war.broken.duplicate(), war.overture_at, war.boilers, war.battle, war.round_, war.war_from]
	war._lay_front(0)
	war.overture_at = -1.0
	war.boilers = 0
	war.battle = 1
	war.round_ = 1
	war.follow(told)
	check(had == [war.owned, war.broken, war.overture_at, war.boilers, war.battle, war.round_, war.war_from], "a phone that joins is told the front, the train and which battle it is")
	war.follow([1, 2, 3])
	check(war.boilers == 5, "and what is not a front is left alone")
	war.overture_at = -1.0
