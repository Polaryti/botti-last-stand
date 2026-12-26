extends RefCounted
## Gelmar and Alhora (docs/GELMAR.md, docs/ALHORA.md): the rules of each land, asked of the land itself. Run by
## tests/dev_features.gd, whose check() and frames() it uses.

var t: Node


func _init(suite: Node) -> void:
	t = suite


func run() -> void:
	var was := [Game.night_map, Game.fort_map, Game.mode, Game.player_class]
	Game.player_class = "infantry"
	await _gelmar()
	await _alhora()
	await preload("res://tests/rodamon_checks.gd").new(self).run()
	await preload("res://tests/endins_checks.gd").new(self).run()
	await preload("res://tests/tornada_checks.gd").new(self).run()
	await preload("res://tests/titella_checks.gd").new(self).run()
	await _clothed()
	await _away()
	Game.night_map = was[0]
	Game.fort_map = was[1]
	Game.mode = was[2]
	Game.player_class = was[3]


func land(map: String, mode: int) -> World:
	Game.mode = mode
	Game.night_map = map if mode == Game.Mode.NIGHT else "village"
	Game.fort_map = map if mode == Game.Mode.FORT else "fort"
	var space := SubViewport.new()
	space.own_world_3d = true
	t.add_child(space)
	var w := World.new()
	space.add_child(w)
	w.setup(mode)
	w.player.guard_left = 99999.0
	w.player.set_physics_process(false)
	for z: Zombie in w.zombies.duplicate():
		z.release()
	return w


func gone(w: World) -> void:
	var space := w.get_parent()
	w.queue_free()
	space.queue_free()
	await t.frames(3)


func foe(w: World, id: String, at: Vector3) -> Zombie:
	at.y = w.ground_at(at)
	w.spawn_zombie(id, at)
	var z: Zombie = w.zombies.back()
	z.set_physics_process(false)
	return z


func stand(w: World, at: Vector3) -> void:
	w.player.global_position = Vector3(at.x, at.y if at.y > 0.5 else w.ground_at(at), at.z)
	w.player.reset_physics_interpolation()


func _gelmar() -> void:
	var w := land("gelmar", Game.Mode.FORT)
	w.director.running = false
	w.land.set_process(false)
	var s := w.land as GelmarSiege
	t.check(s != null and w.fort.gates.size() == 3 and w.times == null, "Gelmar: a fort of three gates, with a siege of its own")
	t.check(is_equal_approx(GelmarSiege.ARMY_TIME * GelmarSiege.ARMIES.size(), w.director.match_length()), "four armies fill the night to its dawn")
	for g in 3:
		var on_ice := GelmarLand.at(GelmarLand.GATES[g], 74.0)
		t.check(GelmarLand.field_at(on_ice) == g and w.grid.is_free(w.grid.to_cell(on_ice)), "before the %s gate lies ice one can walk on" % GelmarLand.NAMES[g])
	# The great gun, the crack and the water.
	var gun := GelmarLand.gun(0)
	stand(w, gun)
	t.check(GelmarSiege.gun_by(w.player) == 0 and not s.button(w.player).is_empty() and s.button_ready(w.player), "a player by a great gun can fire it")
	var ice := GelmarLand.at(GelmarLand.GATES[0], 74.0)
	var thrall := foe(w, "draugr", ice)
	var giant := foe(w, "frost_giant", ice + Vector3(3, 0, 0))
	var elsewhere := foe(w, "draugr", GelmarLand.at(GelmarLand.GATES[1], 74.0))
	var had := giant.hp
	s.press(w.player)
	t.check(is_equal_approx(s.crack_left[0], GelmarSiege.CRACK) and is_equal_approx(s.reload[0], GelmarSiege.RELOAD) and not s.button_ready(w.player), "fired once: the ice cracks, and the gun is empty")
	stand(w, GelmarLand.gun(1))
	t.check(not s.button_ready(w.player), "and no other gun fires until its powder comes")
	s.said("break", [0])
	s.ice.broken[0] = 1.0
	t.check(s.ice.open[0] and is_equal_approx(s.open_left[0], GelmarSiege.OPEN), "the ice opens, and stays open its time")
	s._swim()
	t.check(not thrall.is_alive() and s.drowned == 1 and elsewhere.is_alive(), "whoever stood on it drowns, and nobody on whole ice does")
	t.check(giant.is_alive() and is_equal_approx(giant.hp, had * GelmarSiege.CAPTAIN_KEEPS) and GelmarLand.field_at(giant.position) < 0, "a giant climbs out on the far shore, hurt (%.0f of %.0f)" % [giant.hp, had])
	t.check(range(30).all(func(_n: int) -> bool: return s._way_in() != 0), "the next come at another gate")
	# A player on it goes in too, and out again.
	w.player.guard_left = 0.0
	w.player.hp = w.player.max_hp()
	stand(w, GelmarLand.at(GelmarLand.GATES[0], 70.0))
	w.player.global_position.y = 0.1
	s._plunge(w.player)
	t.check(GelmarLand.field_at(w.player.global_position) < 0 and w.player.hp < w.player.max_hp(), "a player on opening ice comes out on the shore, hurt")
	w.player.guard_left = 99999.0
	s.said("knit", [0])
	t.check(not s.ice.open[0], "and it freezes over again")
	# What a phone that joined is told is what it shows.
	s.said("break", [2])
	s.powder = 3.0
	var told: Array = bytes_to_var(var_to_bytes(s.state())) # (as the network carries it)
	s.ice.set_open(2, false)
	s.open_left[2] = 0.0
	s.powder = 0.0
	s.follow(told)
	t.check(s.ice.open[2] and is_equal_approx(s.powder, 3.0), "a phone that joins finds the ice as it is")
	s.said("knit", [2])
	# Between a ridge and the old fleet there is a way round from field to field.
	for g in 3:
		var clear := 0
		for k in 13:
			var at := GelmarLand.at(GelmarLand.ridge(g) + (k - 6) * 0.03, 99.0)
			clear += int(w.grid.is_free(w.grid.to_cell(at)) and not w.walled(at + Vector3.UP, at + GelmarLand.side(GelmarLand.ridge(g)) * 2.0 + Vector3.UP, 1))
		t.check(clear == 13, "past ridge %d one can go round to the next gate (%d of 13)" % [g, clear])
	# The riders: in from the ice, up the ramp to the rock before their gate and round again, their horses' legs going.
	var horse := foe(w, "steppe_rider", GelmarLand.at(GelmarLand.GATES[1], 96.0)) # (gate 0's ice is about to break: a shot fired above)
	horse.fort_gate = 1
	horse.set_physics_process(true)
	var highest := 0.0
	var rounds := 0
	var still := 0
	var up := false
	var was_at := horse.position
	var legs := {}
	for n in 60 * 40:
		await t.get_tree().physics_frame
		highest = maxf(highest, horse.position.y)
		if up != (horse.position.y > GelmarLand.FLOOR - 0.6):
			up = not up
			rounds += int(up)
		if n % 30 == 0:
			still += int(n > 0 and horse.position.distance_to(was_at) < 0.8)
			was_at = horse.position
			var leg := horse.find_child("Hind", true, false) as Node3D
			for joint: Node in leg.find_children("*", "Node3D", true, false) if leg else []:
				legs[Vector2i(joint.get_index(), roundi((joint as Node3D).rotation.x * 50.0))] = true
	t.check(highest > GelmarLand.FLOOR - 0.3 and rounds >= 2 and still <= 3, "a Horse Lord gallops up the ramp and round again (%.1f m, %d times, stood %d)" % [highest, rounds, still])
	t.check(legs.size() > 20, "and its horse moves as it goes (%d poses)" % legs.size())
	horse.release()
	# Every ship goes on the ice and the land, never under them, and nothing stands in its way or the riders'.
	for n in 6:
		var sail := GelmarShip.new(w, n)
		w.add_child(sail)
		var sunk := 0.0
		for k in 41:
			sail.come = k / 40.0
			sail._stand()
			var keel := sail._hull.position
			sunk = maxf(sunk, w.ground_at(keel) - keel.y)
		t.check(sunk < 0.05, "longship %d never goes under what it is hauled over (%.2f m)" % [n, sunk])
		sail.free()
	# Ships: moored, two ropes, both cut, and she goes down.
	s.said("ship", [0])
	s.said("moored", [0])
	var ship := s._ship(0)
	t.check(ship != null and ship.at_wall() and ship.ropes == 3, "a longship at the wall throws two ropes")
	s.asked("cut", [0, 0], 1)
	t.check(ship.ropes == 2 and s.ships.has(0), "one is cut")
	s.asked("cut", [0, 1], 1)
	t.check(not s.ships.has(0) and ship.sinking > 0.0, "with both cut the ship is lost")
	s.said("ship", [3]) # one that is gone altogether, however it went, is forgotten and trips nobody
	(s.ships[3] as Node).free()
	s.tick(0.02)
	s._tick_ships(0.02)
	t.check(not s.ships.has(3), "a ship that is no more is forgotten")
	for z: Zombie in w.zombies.duplicate():
		z.release()
	# A new army finds room.
	for n in 14:
		foe(w, "legionary", GelmarLand.at(GelmarLand.GATES[1] + n * 0.03, 90.0))
	s._call_back()
	t.check(w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).size() == GelmarSiege.STAY, "of an army that has had its time, a few stay")
	for z: Zombie in w.zombies.duplicate():
		z.release()
	# The Legate shelters his legion.
	var legate := foe(w, "legate", Vector3(0, 0, 30))
	var soldier := foe(w, "legionary", Vector3(3, 0, 30))
	var far := foe(w, "legionary", Vector3(-34, 0, 14))
	for z: Zombie in [soldier, far]:
		z.take_damage(20.0, Vector3.ZERO, 0.0, z.centre())
	t.check(soldier.hp > far.hp, "the Legate's legion is harder to hurt near him (%.0f against %.0f)" % [soldier.hp, far.hp])
	legate.release()
	# The Frost Axe.
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var axe: Dictionary = WeaponDefs.ALL["frost_axe"]
	var found := {"gelmar": {}, "alhora": {}, "village": {}}
	for map: String in found:
		for k in 600:
			found[map][WeaponDefs.pick_random(map)] = true
	t.check(axe["maps"] == ["gelmar"] and found["gelmar"].has("frost_axe") and found["alhora"].has("scimitar_queen"), "the Frost Axe lies about on Gelmar, the Queen's Scimitar on Alhora")
	t.check(not found["gelmar"].has("scimitar_queen") and not found["alhora"].has("frost_axe") and not found["village"].has("frost_axe") and not found["village"].has("scimitar_queen"), "and nowhere else")
	await gone(w)


func _alhora() -> void:
	var w := land("alhora", Game.Mode.NIGHT)
	w.director.running = false
	w.land.set_process(false)
	var n := w.land as AlhoraNight
	var now := AlhoraLand.NOW
	var then := AlhoraLand.THEN
	t.check(n != null and w.times != null and n.time_at(0.0) == then, "Alhora: the city shows itself alive before it falls")
	t.check(n.time_at(AlhoraNight.INTRO + 1.0) == now and n.time_at(AlhoraNight.NOW_TIME + 1.0) == then and n.time_at(AlhoraNight.NOW_TIME + AlhoraNight.THEN_TIME + 1.0) == now, "the clock turns it, there and back")
	var turns := 0
	var last := n.time_at(AlhoraNight.INTRO + 1.0)
	for sec in range(8, int(AlhoraNight.FINALE)):
		if n.time_at(sec) != last:
			last = n.time_at(sec)
			turns += 1
	t.check(turns == 6 and n.turns_in(AlhoraNight.NOW_TIME - 5.0) == 5.0, "six times in the night, and it is known when (%d)" % turns)
	# The two times differ where one walks, and each has its light.
	for time in 2:
		w.times.stand(time)
		var file := "res://maps/%s.tscn" % ("alhora" if time == now else "alhora_then")
		var bake := load(LightBake.path_of(file)) as LightBake
		t.check(bake != null and bake.fits(w, time) and LightBake.current == bake, "its light in time %d is of the city as it stands (else run: python3 tools/bake_light.py alhora)" % time)
		for at: Vector3 in [AlhoraLand.START, AlhoraLand.WELL + Vector3(3, 0, 0), AlhoraLand.HALL_MID, AlhoraLand.SLUICES[0], AlhoraLand.SLUICES[1], AlhoraLand.LIGHTING]:
			t.check(w.grid.is_free(w.grid.nearest_free(w.grid.to_cell(at))) and w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(at))).distance_to(Vector3(at.x, 0, at.z)) < 4.0, "in time %d one can stand by %s" % [time, at])
	var differ := 0
	for x in range(-60, 61, 2):
		for z in range(-70, 71, 2):
			if w.times.would_wall(now, Vector3(x, 0, z)) != w.times.would_wall(then, Vector3(x, 0, z)):
				differ += 1
	t.check(differ > 60, "walls that stood lie fallen, and heaps lie where one walked (%d places)" % differ)
	# A turn: those of the other time go, those of both stay.
	n.said("turn", [now])
	var sand := foe(w, "sandbound", AlhoraLand.SQUARE + Vector3(9, 0, 4))
	var eater := foe(w, "hour_eater", AlhoraLand.SQUARE + Vector3(-9, 0, 6))
	n.said("turn", [then])
	n._turned()
	t.check((not sand.active or not sand.is_alive()) and eater.active and eater.is_alive(), "the dead of the sand go with their time; the Hour-Eater is in both")
	eater.release()
	t.check(n.roamer() == "" or n.roamer() in AlhoraNight.THEN_KINDS, "in the living city, its guards and astrologers")
	# The deeds: work done in peace, by one who stands there.
	w.director.elapsed = 100.0
	stand(w, AlhoraNight.place_of(0))
	n._labour(AlhoraNight.SLUICE_TIME * 0.5)
	t.check(is_equal_approx(n.work[0], 0.5) and not n.done(AlhoraNight.Deed.SLUICES), "a sluice takes its time")
	var guard := foe(w, "lamp_guard", AlhoraNight.place_of(0) + Vector3(2.0, 0, 0))
	n._labour(1.0)
	t.check(is_equal_approx(n.work[0], 0.5), "and peace: not with an enemy beside it")
	guard.release()
	n._labour(AlhoraNight.SLUICE_TIME)
	t.check(n.work[0] >= 1.0 and not n.done(AlhoraNight.Deed.SLUICES), "one sluice is not both")
	stand(w, AlhoraNight.place_of(1))
	n._labour(AlhoraNight.SLUICE_TIME)
	t.check(n.done(AlhoraNight.Deed.SLUICES), "the second opens the water")
	w.player.guard_left = 0.0
	w.player.hp = 40.0
	stand(w, AlhoraLand.FOUNTAINS[0] + Vector3(2, 0, 0))
	n._heal_in = 0.0
	n.tick(0.01)
	t.check(is_equal_approx(w.player.hp, 40.0 + AlhoraNight.FOUNTAIN_HEAL * 0.25), "and the fountains mend, in both times (%.1f)" % w.player.hp)
	w.player.guard_left = 99999.0
	# The chest: hidden then, dug up now.
	stand(w, AlhoraLand.CHEST + Vector3(1, 0, 0))
	t.check(not n.button(w.player).is_empty(), "the caravan's chest can be taken")
	n.press(w.player)
	t.check(n.carrier == w.player.net_id(), "and is carried")
	stand(w, AlhoraLand.WELL + Vector3(2.4, 0, 0))
	n.press(w.player)
	t.check(n.done(AlhoraNight.Deed.CHEST) and n.carrier == 0, "it is hidden by the well")
	n.said("turn", [now])
	var there := w.pickups.size()
	n.press(w.player)
	t.check(n.opened and w.pickups.size() == there + 4 and w.pickups.any(func(k: Pickup) -> bool: return k.weapon_id == "scimitar_queen"), "and found in the sand, with the Queen's Scimitar in it")
	# The crypts and the mirror.
	var crowd := n.crowd()
	n.said("deed", [AlhoraNight.Deed.CRYPTS])
	t.check(n.crowd() < crowd, "the crypts barred, fewer rise")
	n.said("deed", [AlhoraNight.Deed.MIRROR])
	n.tick(0.01)
	t.check(n._beam.visible, "the mirror lit burns over the square")
	# As a joined phone sees it.
	var told := n.state()
	n.made = 0
	n.opened = false
	n.follow(told)
	t.check(n.made == 15 and n.opened, "a phone that joins finds the deeds done")
	# Called to the Palace: nobody new on the way, and something to eat when one comes.
	w.director.elapsed = AlhoraNight.CALLED_AT + 0.1
	there = w.pickups.size()
	n.direct(0.1)
	t.check(n._called and n.roamer() == "" and w.pickups.size() == there + 4, "the clock calls: a breath, and supplies in the hall (%d)" % (w.pickups.size() - there))
	# The Queen: three acts, and the dawn when she falls.
	w.director.elapsed = AlhoraNight.FINALE
	n.direct(0.1)
	var queen := n._queen()
	t.check(n.act == 1 and queen != null and w.times.shown == then and n.spawn_point("sandbound") is Vector3, "she waits in her hall, in her own time")
	t.check(not n.over(), "and no dawn comes while she stands")
	n.said("act", [2])
	t.check(w.times.shown == now and queen.is_alive(), "her hall falls about her, and she fights on")
	n.said("act", [3])
	stand(w, AlhoraLand.HALL_MID + Vector3(6, 0, 0.5))
	w.player.guard_left = 0.0
	w.player.hp = w.player.max_hp()
	n.hand_at = 1.4
	n._sweep()
	n.hand_at = 1.75
	n._sweep()
	t.check(w.player.hp < w.player.max_hp(), "in the last act the clock's hand strikes who does not jump it")
	n._side.clear()
	n.hand_at = 1.4
	n._sweep()
	w.player.hp = w.player.max_hp()
	w.player.global_position.y += 0.9
	n.hand_at = 1.75
	n._sweep()
	t.check(is_equal_approx(w.player.hp, w.player.max_hp()), "and passes under who does")
	w.player.guard_left = 99999.0
	n.asked("fallen", [], 1)
	t.check(n.act == 4 and n.over() and w.director.elapsed >= w.director.match_length() - 9.0, "she falls, and the dawn comes")
	# Her sword cuts twice.
	for z: Zombie in w.zombies.duplicate():
		z.release()
	var struck := foe(w, "hour_eater", AlhoraLand.SQUARE)
	struck.hp = 1000.0
	var again: Vector2 = WeaponDefs.ALL["scimitar_queen"]["again"]
	w._cut_again(w.player, struck, 40.0, again)
	await t.get_tree().create_timer(again.x + 0.25).timeout
	t.check(struck.hp < 1000.0, "the Queen's Scimitar cuts again from the other time")
	await gone(w)


## Whoever wears clothes over a skeleton keeps a pose the skeleton has, in every land: the name of it is all the other
## phones are told, and a name their body does not have leaves it sliding along with its legs still.
func _clothed() -> void:
	var w := land("village", Game.Mode.SANDBOX)
	if w.director:
		w.director.running = false
	w.player.guard_left = INF
	var wrong: PackedStringArray = []
	var seen := 0
	for id: String in ZombieDefs.ALL:
		var from := w.player.global_position + Vector3(0, 0, 14.0)
		from = w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(from)))
		from.y = w.ground_at(from)
		if not w.spawn_zombie(id, from):
			continue
		var z: Zombie = w.zombies.back()
		if z._custom or z._anim == null or z.mesenlla_mind == null or z._mounted or z.dormant:
			z.release()
			continue
		seen += 1
		z._start_chase(w.player.global_position)
		var none := 0
		var odd := ""
		for n in 90:
			await t.get_tree().physics_frame
			if not is_instance_valid(z) or not z.is_alive() or z.type_id != id:
				break
			if z._current_anim == "":
				none += 1
			elif not z._anim.has_animation(z._current_anim):
				odd = z._current_anim
		if none > 20 or odd != "":
			wrong.append("%s (%d of 90 without a pose%s)" % [id, none, ", " + odd if odd != "" else ""])
		if is_instance_valid(z):
			z.release()
	t.check(wrong.is_empty() and seen > 20, "%d clothed foes with a mind of their own keep a pose their body has: %s" % [seen, ", ".join(wrong)])
	await gone(w)


## Away from their own land (the Sandbox has them all) every one of them still goes for whoever is there.
func _away() -> void:
	var w := land("village", Game.Mode.SANDBOX)
	if w.director:
		w.director.running = false
	w.player.guard_left = INF
	for id: String in ZombieDefs.ALL:
		var maps: Array = ZombieDefs.ALL[id].get("maps", [])
		if not maps.has("gelmar") and not maps.has("alhora") and not maps.has("rodamon"):
			continue
		var from := w.player.global_position + Vector3(0, 0, 17.0)
		from = w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(from)))
		from.y = w.ground_at(from)
		w.spawn_zombie(id, from)
		var z: Zombie = w.zombies.back()
		z._start_chase(w.player.global_position)
		var moved := 0.0
		for n in 400:
			await t.get_tree().physics_frame
			moved = maxf(moved, z.position.distance_to(from))
		t.check(z.type_id == id and z.is_alive() and moved > 0.8, "%s hunts away from its own land (%.1f m)" % [id, moved])
		for other: Zombie in w.zombies.duplicate():
			other.release()
	await gone(w)
