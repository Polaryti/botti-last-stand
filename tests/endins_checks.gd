extends RefCounted
## Endins (docs/ENDINS.md): the day that goes round, and what it does to the war and to whoever fights it. Run by
## tests/two_lands_checks.gd, whose land(), foe(), stand() and gone() it uses. The hour is set by hand.

var two: RefCounted
var t: Node
var w: World
var war: EndinsWar


func _init(lands: RefCounted) -> void:
	two = lands
	t = lands.t


func check(yes: bool, what: String) -> void:
	t.check(yes, what)


## Turns the Eyelid so that a region's standard is in the middle of its day, or of its night, and holds it there.
func hour(i: int, day: bool) -> void:
	var at := war.standard_at(i)
	war._set_lid(0.0)
	war.lid_from = fposmod(atan2(at.x, at.z) + (0.0 if day else PI), TAU)
	war.lid_since = war.elapsed()
	war.blink_until = 0.0
	war._turn_lid()


func mind(z: Zombie) -> EndinsMind:
	return z.mesenlla_mind as EndinsMind


## Its mind made to look again, now.
func look(z: Zombie) -> void:
	mind(z)._look = 0.0
	mind(z).rest(z, 0.05)


func clear() -> void:
	for z: Zombie in w.zombies.duplicate():
		z.release()


func run() -> void:
	var was := Game.conquest
	Game.conquest = true
	var land_was := Game.conquest_map
	Game.conquest_map = "endins"
	w = two.land("endins", Game.Mode.NIGHT)
	war = w.astra_war as EndinsWar
	war.set_physics_process(false)
	w.director.set_process(false) # (its clock stands still: `running` only says the match is on)
	w.director.running = true
	check(war != null and w.inner_sun != null and w.light_bridges.is_empty() and war.land.walked and war.land.count == 7, "Endins: seven regions with nothing shut between them, and a sun")
	_ground()
	_day()
	await _stone()
	await _war()
	_keeper()
	await _gear()
	await _aid()
	await two.gone(w)
	Game.conquest = was
	Game.conquest_map = land_was


## Everything one has to reach can be walked to from every landing, and every statue stands on ground of its own.
func _ground() -> void:
	var bad: Array[String] = []
	for i in war.land.count:
		var goals := {"its standard": war.standard_at(i)}
		for k in 3:
			if i != war.land.capital:
				goals["sun-stone %d" % k] = war.ward_at(i, k)
		for from: int in war.land.landfall:
			var begin := war.land.spot(from, war.land.landings[from].x, war.land.landings[from].y)
			for what: String in goals:
				var to: Vector3 = goals[what]
				var way := w.grid.path(begin, to)
				if way.is_empty() or Vector2(way[-1].x - to.x, way[-1].z - to.z).length() > 2.2:
					bad.append("%s of %s from %s" % [what, war.land.short[i], war.land.short[from]])
	check(bad.is_empty(), "every standard and sun-stone can be walked to from every landing (%s)" % ", ".join(bad.slice(0, 6)))
	var apart := 0
	for p: Dictionary in war.statues.places: # (some of the town's cats are on its roofs)
		if p["kind"] != "roof_runner" and absf(w.ground_at(p["at"] as Vector3) - (p["at"] as Vector3).y) > 0.6:
			apart += 1
	check(apart == 0 and war.statues.places.size() >= 70 and war.statues.by_region.all(func(l: PackedInt32Array) -> bool: return l.size() <= 30), "%d statues stand on the ground, no more than 30 a region" % war.statues.places.size())


func _day() -> void:
	war.phase = AstraWar.Phase.WAR
	w.player.aboard = -1
	hour(0, true)
	var lit := range(6).filter(func(i: int) -> bool: return war.light(i))
	check(lit.has(0) and lit.has(1) and lit.has(5) and lit.size() == 3, "half of the land is in the day (%s)" % [lit])
	var here := war.standard_at(0)
	war._set_lid(InnerSun.PACE)
	war._turn_lid()
	var until := war.hours(here)
	check(until.x < 0.0 and absf(until.y - InnerSun.ROUND * 0.25) < 2.0, "in the middle of its day a region has a quarter of a round left (%.0f s)" % until.y)
	until = war.hours(war.standard_at(3))
	check(until.y < 0.0 or until.x >= 0.0 and absf(until.x - InnerSun.ROUND * 0.25) < 2.0, "and the one across from it as long to wait (%.0f s)" % until.x)
	check(not war.apart(here, war.standard_at(3)) and war.waypoint(here, war.standard_at(3)) == war.standard_at(3), "nobody is ever cut off")


## By day they are stone, and a sun-stone is open; by night they are awake, and it is shut.
func _stone() -> void:
	clear()
	hour(1, true)
	var near := war.standard_at(1) + Vector3(-5, 0, 3)
	var z: Zombie = two.foe(w, "sleeper", near)
	var stone: Zombie = two.foe(w, "sun_stone", near + Vector3(3, 0, 0))
	look(z)
	look(stone)
	check(mind(z).sleeps and is_equal_approx(mind(z).absorb(z, 10.0), 10.0 * EndinsMind.STONE_TAKES), "by day a Sleeper is stone, and takes %d times the damage" % int(EndinsMind.STONE_TAKES))
	check(not mind(stone).sleeps and is_equal_approx(mind(stone).absorb(stone, 10.0), 10.0), "and a sun-stone is open")
	var bearer: Zombie = two.foe(w, "lampbearer", near + Vector3(0, 0, 5))
	look(bearer)
	war._lamps.assign([bearer])
	look(z)
	check(not mind(z).sleeps and not mind(bearer).sleeps, "a dark lamp within %d m wakes it" % int(EndinsMind.LAMP_REACH))
	look(stone)
	check(not mind(stone).sleeps, "but shuts no sun-stone")
	war.show_broadside(PackedVector3Array([near]))
	look(z)
	look(bearer)
	check(mind(z).sleeps and mind(bearer).sleeps and absf(float(war.beams[-1][1]) - war.elapsed() - EndinsWar.BEAM_TIME) < 0.1, "in a beam of day both are stone, for %d s" % int(EndinsWar.BEAM_TIME))
	war.beams.clear()
	war._lamps.clear()
	hour(1, false)
	look(z)
	look(stone)
	check(not mind(z).sleeps and mind(stone).sleeps and mind(stone).absorb(stone, 500.0) == 0.0, "by night it is awake, and nothing gets through a sun-stone")
	war.show_broadside(PackedVector3Array([near]))
	look(z)
	look(stone)
	check(mind(z).sleeps and not mind(stone).sleeps, "a beam of day turns it to stone in the night too, and opens a sun-stone it falls on")
	war.show_broadside(PackedVector3Array([war.standard_at(1)]))
	check(not war.light(1), "but it is still night in the region")
	war.beams.clear()
	war._turn_lid()
	# The heron is caught flying, and it falls.
	hour(1, true)
	var heron: Zombie = two.foe(w, "rice_heron", near)
	heron.position.y += 6.0
	look(heron)
	check(not heron.is_alive(), "a heron the day catches falls out of the air")
	clear()
	await t.frames(2)


func _war() -> void:
	# Its garrison is on its plinths: near one there is a body, in stone; far from it, it is a statue again.
	hour(1, true)
	war.stirred[1] = true
	two.stand(w, war.standard_at(1))
	war._look_wait = 0.0
	for k in 12:
		war._look_wait = 0.0
		war._tick_statues(0.3)
	var up := war.bodies.size()
	check(up > 0 and up <= EndinsWar.MOST_STONE + 1, "statues near you have a body to be struck (%d)" % up)
	var z: Zombie = war.bodies.keys()[0]
	var k: int = war.bodies[z]
	var bit := 1 << int(war.statues.places[k]["n"])
	z.take_damage(99999.0, Vector3.FORWARD, 0.0, z.centre())
	check(war.stands[1] & bit == 0 and war.up[1] & bit == 0, "one that is broken is gone for good")
	var other: Zombie = war.bodies.keys()[0]
	k = war.bodies[other]
	bit = 1 << int(war.statues.places[k]["n"])
	other.release()
	war._tick_statues(0.3)
	check(war.stands[1] & bit != 0, "and one that was only let go stands again")
	hour(1, false)
	for n in 40:
		war._look_wait = 0.0
		war._tick_statues(0.4)
	var walks := war.bodies.keys().filter(func(o: Zombie) -> bool: return is_instance_valid(o) and o.is_alive()).size()
	check(walks > up, "when the night comes the rest get up (%d, from %d)" % [walks, up])
	clear()
	war._tick_statues(0.1)
	# A sun-stone is never tidied away, and one that found no body is asked for again (or that region could not be taken).
	war._wards_up[1] = war._raise_wards(1)
	var stones := w.zombies.filter(func(o: Zombie) -> bool: return o.type_id == "sun_stone" and o.is_alive())
	check(war._wards_up[1] and stones.size() == 3, "a region has its three sun-stones")
	two.stand(w, war.standard_at(4))
	w.director._clear_far_zombies()
	check(stones.all(func(o: Zombie) -> bool: return o.active), "and they are still there when everyone is far away")
	(stones[0] as Zombie).release()
	war._raise_wards(1)
	check(w.zombies.filter(func(o: Zombie) -> bool: return o.type_id == "sun_stone" and o.is_alive()).size() == 3, "one that is missing is set down again, and the others not twice")
	clear()
	# What each region gives.
	hour(0, true)
	for i in war.land.ring:
		war.owned[i] = false
	two.stand(w, war.standard_at(0))
	check(war.button(w.player).is_empty() and not war.has("guns"), "with nothing taken there is no winch and no beam")
	war.take(EndinsLand.WINCH)
	war.winch_ready = 0.0
	check(not war.button(w.player).is_empty() and war.button_ready(w.player), "with the Winch one can hold the Eyelid")
	war._set_lid(InnerSun.PACE)
	var before := war.lid_at(war.elapsed() + 5.0)
	war.press(w.player)
	check(is_equal_approx(war.lid_at(war.elapsed() + EndinsWar.WINCH_TIME - 1.0), war.lid_at(war.elapsed())) and not is_equal_approx(before, war.lid_at(war.elapsed() + 5.0)), "it stands still for %d s" % int(EndinsWar.WINCH_TIME))
	check(not war.button_ready(w.player), "and then the winch has to be wound")
	war.take(EndinsLand.RICE)
	check(war.has("guns") and war.guns_button()[0] == "day_beam", "the Rice Mirrors call a beam of day")
	war.take(EndinsLand.SUNFLOWERS)
	w.player.guard_left = 0.0
	w.player.hp = 20.0
	war.lid_held = 0.0
	hour(0, true)
	for n in 20:
		war._physics_process(0.1)
	var healed := w.player.hp
	hour(0, false)
	for n in 20:
		war._physics_process(0.1)
	check(healed > 20.0 and is_equal_approx(w.player.hp, healed), "with the Sunflowers you mend in the day (%.1f), and not in the night" % healed)
	w.player.guard_left = 99999.0
	war.phase = AstraWar.Phase.WAR
	# What a phone that joins is told is what it shows.
	var told: Array = bytes_to_var(var_to_bytes(war.state()))
	var had := [war.stands.duplicate(), war.owned.duplicate(), war.lid_from, war.lid_pace, war.winch_ready]
	war.stands[2] = 0
	war.lid_from = 0.0
	war.lid_pace = 0.0
	war.owned[EndinsLand.WINCH] = false
	war.follow(told)
	check(had[0] == war.stands and had[1] == war.owned and is_equal_approx(had[2], war.lid_from) and is_equal_approx(had[3], war.lid_pace) and is_equal_approx(had[4], war.winch_ready), "a phone that joins is told the hour, the statues and the regions")
	clear()
	await t.frames(2)


func _keeper() -> void:
	war.sun.be(InnerSun.HALF)
	var c := war.land.capital
	war._set_lid(0.0)
	war.lid_from = 0.0 # day to the north of the tower (+Z)
	war.lid_since = war.elapsed()
	war._turn_lid()
	for i in AstraWar.OPEN_AT:
		war.owned[i] = true
	var z: Zombie = two.foe(w, "lidkeeper", Vector3(0, 0, 25))
	war.boss = z
	war._boss_called = true
	mind(z).phase = ""
	look(z)
	check(mind(z).sleeps and mind(z).absorb(z, 400.0) == 0.0, "in the light the Lidkeeper is stone, and nothing hurts it")
	check(war.day_soon(z.position) and not war.day_soon(Vector3(0, 0, -25)), "it knows where the day is about to come")
	for n in int(EndinsMind.CAUGHT_FOR / 0.1) + 2:
		mind(z).rest(z, 0.1)
	check(war.elapsed() < war.blink_until and w.day_at(z.position) < 0.5, "caught in it, it shuts the lid to get out")
	look(z)
	check(not mind(z).sleeps, "and gets up in the dark")
	mind(z).phase = ""
	check(is_equal_approx(mind(z).absorb(z, 100.0), 100.0), "where it can be hurt")
	war.blink_until = 0.0
	war._turn_lid()
	z.take_damage(999999.0, Vector3.FORWARD, 0.0, z.centre())
	war.phase = AstraWar.Phase.WAR
	war._tick_orrery(0.1)
	check(war.opened and war.sun.how == InnerSun.OPEN and w.day_at(Vector3(0, 0, -60)) > 0.5, "when it falls the Eyelid is open for good, and it is day everywhere")
	war.opened = false
	war.phase = AstraWar.Phase.WAR
	war.owned[c] = false
	war.sun.be(InnerSun.HALF)
	clear()


## The Sun Sickle, and the Magitechian's Eyelid.
func _gear() -> void:
	var p := w.player
	var held: Array = p.slots.duplicate()
	var d: Dictionary = WeaponDefs.ALL["sun_sickle"]
	check(d["maps"] == ["endins"] and WeaponDefs.mesh("sun_sickle").get_surface_count() == 2 and Icons.weapon("sun_sickle") == "sun_sickle", "the Sun Sickle is found on Endins, with its model and icon")
	p.slots = ["sun_sickle", null]
	p.current = 0
	p._equip()
	hour(1, false)
	var here := war.standard_at(1)
	two.stand(w, here)
	var one: Zombie = two.foe(w, "sleeper", here + Vector3(1.4, 0, 0))
	var beside: Zombie = two.foe(w, "sleeper", here + Vector3(3.6, 0, 1.0))
	var far: Zombie = two.foe(w, "sleeper", here + Vector3(9.0, 0, 0))
	for z: Zombie in [one, beside, far]:
		look(z)
	one.hp = 1.0
	var hp := beside.hp
	var burst: Vector2 = d["sunset"]
	var was := w.begin_act(p)
	w.damage_zombie(one, 30.0, Vector3.RIGHT, 1.0, one.centre(), false)
	w.end_act(was)
	check(not one.is_alive() and one.stone and is_equal_approx(hp - beside.hp, burst.y * p.damage_multiplier()) and is_equal_approx(far.hp, far.max_hp), "what falls to it bursts as stone: %d to whoever is within %d m, and nobody farther (%.0f)" % [int(burst.y), int(burst.x), hp - beside.hp])
	clear()
	await t.frames(2)
	p.slots = held
	p.current = 0
	p._equip()
	var ox: Zombie = two.foe(w, "sleeper", here + Vector3(4, 0, 0))
	look(ox)
	ox.petrify(2.0)
	check(ox.petrified and ox._stun > 0.0 and ox._frozen > 0.0, "the Eyelid holds an enemy in stone")
	ox._show_frozen(0.0)
	check(not ox.petrified, "and lets it go")
	var z2: Zombie = two.foe(w, "lidkeeper", here + Vector3(6, 0, 0))
	z2.petrify(2.0)
	check(not z2.petrified, "but not a boss")
	clear()


## The Lamplighters, level by level.
func _aid() -> void:
	var level := w.aid_level
	w.aid_level = 0
	check(war.lamp_reach() == EndinsMind.LAMP_REACH and war.beam_time() == EndinsWar.BEAM_TIME and war.squad_size() == AstraWar.SQUAD, "without the Lamplighters nothing changes")
	w.aid_level = 1
	check(war.lamp_reach() == IslandAid.LAMP_WAKES and war.squad_size() == AstraWar.SQUAD, "Level 1: a dark lamp wakes fewer")
	w.aid_level = 2
	check(war.squad_size() == AstraWar.SQUAD + 1 and war.beam_time() == EndinsWar.BEAM_TIME, "Level 2: one more soldier")
	w.aid_level = 3
	check(war.beam_time() == IslandAid.BEAM_LASTS, "Level 3: a longer beam")
	var plain: float = ZombieDefs.ALL["sun_stone"]["hp"]
	w.aid_level = 4
	war.broken[2] = 0
	war._raise_wards(2)
	var stones := w.zombies.filter(func(o: Zombie) -> bool: return o.type_id == "sun_stone" and o.is_alive())
	check(stones.size() == 3 and stones.all(func(o: Zombie) -> bool: return is_equal_approx(o.hp, o.max_hp)), "Level 4: its sun-stones have less health (%.0f of %.0f)" % [stones[0].hp if not stones.is_empty() else 0.0, plain])
	w.aid_level = level
	clear()
	await t.frames(1)
