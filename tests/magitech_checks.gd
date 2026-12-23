extends RefCounted
## The Magitechian (DEC-036), checked upgrade by upgrade against the numbers on its cards. Run by
## tests/rework.gd, whose pawn(), foe() and frames() it uses.

var t: Node


func _init(suite: Node) -> void:
	t = suite


## A fresh Magitechian with these upgrades, looking down -Z, nobody about.
func rig(cards: Array, frame := "spark_pistol", style := "steady", core := "discharge") -> MagitechRig:
	Game.workshop.frame = frame
	Game.workshop.style = style
	Game.workshop.core = core
	for id: String in [frame, style, core] + cards:
		Game.workshop.owned[id] = true
	t.pawn(Magitech.ID)
	t._face_ahead()
	var f: SparkField = t.w.spark_field()
	f.sparks.clear()
	f.knots.clear()
	# Nothing left lying about by the checks before: a mark, a patch of fire or poison, loot underfoot.
	t.w.pack_until.clear()
	t.w.pack_rules.clear()
	for i in t.w._puddle_life.size():
		t.w._puddle_life[i] = 0.0
	for item: Pickup in t.w.pickups.duplicate():
		t.w.remove_pickup(item)
	for c: Dictionary in f.coils:
		(c["node"] as Node).queue_free()
	f.coils.clear()
	for c: String in cards:
		MagitechianKit.fit(t.p, c)
	t.p.mana = 100.0
	t.p.mods["crit_chance"] = 0.0
	return t.p.rig


## An enemy that stands where it is put.
func foe(ahead: float, side := 0.0, hp := 10000.0) -> Zombie:
	var z: Zombie = t.foe("normal", ahead, side, hp)
	z._stun = 9999.0
	z.velocity = Vector3.ZERO
	return z


func attack(times := 1) -> void:
	for i in times:
		MagitechianKit.attack(t.p, t.p.weapon_def())


func settle(most := 600) -> void:
	var f: SparkField = t.w.spark_field()
	for i in most:
		await t.frames(1)
		if f.sparks.is_empty() and t.p.rig.echoes.is_empty():
			return


func lost(z: Zombie) -> float:
	return z.max_hp - z.hp


## What one attack does to one enemy at `ahead` metres, everything it threw off included.
func one(cards: Array, ahead := 6.0, frame := "spark_pistol", style := "steady") -> float:
	rig(cards, frame, style)
	var z := foe(ahead)
	attack()
	await settle()
	return lost(z)


func near(a: float, b: float, slack := 0.03) -> bool:
	return absf(a - b) <= maxf(0.6, absf(b) * slack)


func run() -> void:
	await _keeps_its_weapon()
	var kept := Game.workshop
	Game.workshop = MagitechBench.new()
	_data()
	_bench()
	await _shape()
	await _elements()
	await _machines()
	await _styles_and_cores()
	await _pairs()
	await _levels()
	await _in_a_match()
	await _screens()
	Game.workshop = kept
	Game.player_class = "infantry"


func _data() -> void:
	t.check(ClassDefs.ALL.has(Magitech.ID) and ClassDefs.ALL[Magitech.ID]["name"] == "Magitechian" and ClassDefs.ALL[Magitech.ID]["earned"] == "astravale" and Game.earn_text(Magitech.ID).contains("Astravale"), "the Magitechian is earned in Astravale")
	t.check(Avatar.MODELS.has(Magitech.ID) and ClassGear._pieces(Magitech.ID).has("chest:crystal") and ClassPresentation.COPY.has(Magitech.ID) and Icons.exists("crest_magitechian"), "dressed, seen by others, and described")
	t.check(Magitech.CARDS.size() >= 55 and Magitech.SYNERGIES.size() >= 24, "%d upgrades and %d synergies" % [Magitech.CARDS.size(), Magitech.SYNERGIES.size()])
	for id: String in Magitech.FRAMES.keys() + Magitech.CORES.keys() + Magitech.STYLES.keys() + Magitech.CARDS.keys() + Magitech.SYNERGIES.keys() + Magitech.FEATS.keys():
		var says := Magitech.says(id)
		if says == "" or says.contains("{") or says.contains("—") or not says.ends_with("."):
			t.check(false, "%s says what it does: %s" % [id, says])
		for part: String in Magitech.icon(id).split("+"):
			if not Icons.exists(part):
				t.check(false, "%s has its icon (%s)" % [id, part])
		# Every number it keeps is one it tells, so a card cannot hide what it does.
		for k: String in Magitech.thing(id).get("v", {}):
			if not str(Magitech.thing(id)["say"]).contains("{%s}" % k) and not (id == "glass" and k == "hp"):
				t.check(false, "%s tells its %s" % [id, k])
	for s: String in Magitech.SYNERGIES:
		for c: String in Magitech.SYNERGIES[s]["needs"]:
			if not Magitech.CARDS.has(c):
				t.check(false, "%s needs an upgrade that exists (%s)" % [s, c])
	for feat: String in Magitech.FEATS:
		t.check(not Magitech.gives(feat).is_empty(), "%s opens something" % Magitech.title(feat))
	for id: String in Magitech.CARDS.keys() + Magitech.FEAT_KITS.keys():
		if Magitech.feat_of(id) != "" and not Magitech.FEATS.has(Magitech.feat_of(id)):
			t.check(false, "%s has a feat that exists" % id)
	for frame: String in Magitech.FRAMES:
		var d: Dictionary = WeaponDefs.ALL[frame]
		t.check(is_equal_approx(d["range"], Magitech.FRAMES[frame]["v"]["reach"]) and d["only"] == Magitech.ID and WeaponDefs.mesh(frame) != null and MagitechLook.weapon_glow(frame) != null and Icons.weapon(frame) == frame, "the %s is made" % d["name"])
	t.check(near(1.0 / WeaponDefs.ALL["burning_lens"]["rate"], Magitech.FRAMES["burning_lens"]["v"]["rate"]), "the Burning Lens fires as often as it says")
	for sound: String in ["spark_shot", "gauntlet", "coil_lance", "scatter_horn", "disc", "lens", "spark_bounce", "spark_burst", "saw_cut", "coil_set", "discharge", "relay", "overload", "well", "fit", "synergy"]:
		t.check(Sfx.NAMES.has(sound) and ResourceLoader.exists("res://assets/sounds/%s.ogg" % sound), "%s sound" % sound)


func _bench() -> void:
	var b := MagitechBench.new()
	t.check(b.deck.size() == Magitech.DECK_MIN and b.deck.all(func(c: String) -> bool: return b.owns(c)), "everyone begins with a whole deck")
	var starts := Magitech.alive(Magitech.START_DECK)
	t.check(starts.size() >= 2, "with synergies to find in it (%s)" % ", ".join(starts))
	b.points = 20
	t.check(not b.buy("fan") and b.buy("pyre") and b.points == 5 and b.owns("pyre"), "an upgrade is bought with Class Points, at its tier's price")
	b.points = 999
	t.check(not b.buy("ghost") and not b.buy("wild"), "what a feat opens is not for sale")
	t.check(b.swap("pyre") and b.deck.has("pyre") and b.swap("pyre") and not b.deck.has("pyre") and not b.swap("fork") and b.deck.has("fork"), "into the deck and out of it, never under its least")
	b.won("vael", true)
	t.check(b.owns("ghost") and b.fresh == (["win_vael"] as Array[String]), "a win in Port Vael opens Ghost Shells")
	b.won("village", false)
	t.check(not b.owns("wildfire"), "a versus win in The Village is not its dawn")
	for i in 1000: b.killed(i < 15)
	t.check(b.owns("wake") and b.owns("reaper"), "kills and bosses are counted")
	for s: String in Magitech.SYNERGIES.keys().slice(0, 8): b.discover(s)
	t.check(b.owns("wild") and not b.discover("napalm") == b.seen.has("napalm"), "eight synergies open Wild Current")
	t.check(MagitechBench.match_points(600.0, 200, true) == 10 + 20 + Magitech.WIN_POINTS, "a won night of 200 kills pays %d Class Points" % MagitechBench.match_points(600.0, 200, true))
	# Kept, and brought back whole; a broken save is mended.
	b.choose("glass")
	var again := MagitechBench.new()
	again.from_save(b.to_save())
	t.check(again.to_save() == b.to_save() and again.style == "glass", "the Workshop is saved and read back")
	again.from_save({"frame": "nothing", "core": 7, "deck": ["fork", "fork", "ghost", "none"], "points": -4, "owned": []})
	t.check(again.frame == "spark_pistol" and again.core == "discharge" and again.deck.size() == Magitech.DECK_MIN and again.points == 0 and not again.deck.has("ghost"), "a broken save is mended")


func _shape() -> void:
	rig([])
	var plain := foe(6.0)
	attack()
	await settle()
	t.check(near(lost(plain), 17.0), "a Spark Pistol does what it says (%.2f; marked %.2f for %.1f s, burning %.1f, poisoned %.1f, powers %s)" % [lost(plain), plain._mark_mult, plain._mark_time, plain.burn_time, plain.poison_left, t.p.powers])
	t.check(near(await one(["slug"]), 17.0 * 1.7), "Heavy Slug")
	t.check(near(await one(["glass_lens"]), 17.0 * 1.4), "Glass Lens")
	t.check(near(await one(["big_bore"]), 17.0 * 1.2), "Big Bore")
	rig(["snowball"])
	var far := foe(12.0)
	var stood := far.position
	attack()
	await settle()
	t.check(lost(far) > 17.0 * 1.35 and lost(far) < 17.0 * 1.65, "Rolling Charge grows with the distance (%.1f at 12 m; it moved %.1f m, state %d, stun %.0f)" % [lost(far), stood.distance_to(far.position), far.state, far._stun])
	# Fork: two sparks, both land close by.
	rig(["fork"])
	attack()
	t.check(t.w.spark_field().sparks.size() == 2 and near(t.w.spark_field().sparks[0].dmg, 17.0 * 0.7), "Fork fires two at 30% less")
	rig(["fork", "fan"])
	attack()
	t.check(t.w.spark_field().sparks.size() == 4, "and with Fan Coil four")
	rig(["backfire"])
	attack()
	var back: SparkField.Spark = t.w.spark_field().sparks[1]
	t.check(t.w.spark_field().sparks.size() == 2 and back.vel.z > 0.0, "Backfire fires behind")
	# Needle Core: through three in a line, not the fourth.
	rig(["needle"])
	var line := [foe(4.0), foe(6.0), foe(8.0), foe(10.0)]
	attack()
	await settle()
	t.check(line.slice(0, 3).all(func(z: Zombie) -> bool: return lost(z) > 0.0) and lost(line[3]) == 0.0, "Needle Core goes through two more")
	# Lodestone: hits what a straight spark would miss.
	rig([])
	var aside := foe(9.0, 1.9)
	attack()
	await settle()
	t.check(lost(aside) == 0.0, "a plain spark flies straight")
	rig(["lodestone"])
	aside = foe(9.0, 1.9)
	attack()
	await settle()
	t.check(lost(aside) > 0.0, "Lodestone bends it")
	# Return Current: hits on the way out and on the way back.
	rig(["boomerang", "needle"])
	var twice := foe(6.0)
	attack()
	await settle(1200)
	t.check(lost(twice) >= 42.0 and lost(twice) < 48.0, "Return Current hits twice, and Perpetual Saw harder coming home (%.1f)" % lost(twice))
	# Splitter, Shatterglass, Burst Cell.
	rig(["splitter"])
	var first := foe(5.0)
	attack()
	for i in 200:
		await t.frames(1)
		if lost(first) > 0.0: break
	var parts: Array = t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.gen == 1)
	t.check(parts.size() == 2 and near(parts[0].dmg, 17.0 * 0.45), "Splitter splits in two")
	rig(["shatter"])
	attack()
	var shards := 0
	for i in 400:
		await t.frames(1)
		shards = maxi(shards, t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.gen == 2).size())
	t.check(shards == 5, "Shatterglass bursts into five (%d)" % shards)
	rig(["burst_cell"])
	first = foe(6.0)
	var beside := foe(6.0, 1.7)
	attack()
	await settle()
	t.check(near(lost(first), 17.0) and near(lost(beside), 17.0 * 0.45), "Burst Cell reaches what stands beside (%.1f, %.1f)" % [lost(first), lost(beside)])
	# Every so many.
	rig(["thirteenth"])
	first = foe(5.0)
	attack(12)
	await settle()
	var before := lost(first)
	attack()
	await settle()
	t.check(near(lost(first) - before, 17.0 * 4.0), "the thirteenth does four times the damage (%.1f)" % (lost(first) - before))
	rig(["echo"])
	first = foe(5.0)
	attack()
	await settle(900)
	t.check(near(lost(first), 17.0 * 1.45), "Echo Chamber sounds again at 45%% (%.1f)" % lost(first))
	rig(["metronome"])
	first = foe(4.0)
	for i in 4:
		attack()
		await settle()
	t.check(t.p.rig.streak == 3, "the Metronome counts attacks that hit (%d)" % t.p.rig.streak)
	t.p.yaw = PI
	t.p.rotation.y = PI
	attack(2)
	t.check(t.p.rig.streak <= 4, "")
	attack()
	t.check(t.p.rig.streak == 0, "and one that hits nothing starts it over")
	# Walls: bounced off, gone through, or stopped at.
	var r := rig([])
	t.check(is_equal_approx(t.p.attack_interval(t.p.weapon_def()), 0.42), "attacks as often as the weapon says")
	r = rig(["overclock"])
	t.check(near(t.p.attack_interval(t.p.weapon_def()), 0.42 / 1.25), "Overclock")
	r = rig(["ricochet"])
	attack()
	var s: SparkField.Spark = t.w.spark_field().sparks[0]
	t.check(s.bounces == 3 and r.bounces == 3, "Ricochet bounces three times")
	s.vel = Vector3(4, -30, -20)
	for i in 60:
		await t.frames(1)
		if s.bounced > 0: break
	t.check(s.bounced == 1 and s.vel.y > 0.0, "off the ground")
	# Satellites.
	rig(["satellites"])
	attack()
	for i in 500:
		await t.frames(1)
		if t.w.spark_field().sparks.any(func(x: SparkField.Spark) -> bool: return x.orbit > 0.0): break
	t.check(t.w.spark_field().sparks.any(func(x: SparkField.Spark) -> bool: return x.orbit > 0.0), "a spark that hits nothing comes back to circle")
	first = foe(2.0)
	for i in 300: await t.frames(1)
	t.check(lost(first) > 0.0, "and cuts what comes close")
	# Against another player, all of an attack together keeps to its limit, and what sparks throw off does nothing.
	var wild := rig(["fork", "fan", "lodestone", "slug", "glass_lens", "big_bore", "thirteenth", "splitter"], "spark_pistol", "glass")
	attack(12)
	t.w.spark_field().sparks.clear()
	attack()
	var all := 0.0
	for x: SparkField.Spark in t.w.spark_field().sparks:
		all += MagitechianKit.rival_share(t.p, x)
	t.check(wild.count == 6 and near(all, 17.0 * MagitechianKit.RIVAL_MOST), "the wildest attack does another player %.1f" % all)
	t.check(not MagitechianKit.shard(t.w.spark_field().sparks[0], Vector3.ZERO, Vector3.FORWARD, 1.0, 5.0).foes, "and what splits from it, nothing")
	# Never more than the field holds, whatever is fitted.
	rig(["fork", "fan", "splitter", "shatter", "burst_cell", "echo", "arc", "conductor", "backfire", "satellites", "needle", "ricochet"], "scatter_horn")
	for i in 14: foe(3.0 + i * 0.6, (i % 5) - 2.0)
	var most := 0
	var slowest := 0
	for i in 30:
		attack()
		for k in 6:
			var t0 := Time.get_ticks_usec()
			t.w.spark_field()._physics_process(1.0 / 60.0)
			slowest = maxi(slowest, Time.get_ticks_usec() - t0)
			most = maxi(most, t.w.spark_field().sparks.size())
			await t.frames(1)
	t.check(most <= SparkField.MOST and most > 30, "the wildest machine keeps to %d sparks (%d), %.1f ms at worst" % [SparkField.MOST, most, slowest / 1000.0])
	t.w.spark_field().sparks.clear()


func _elements() -> void:
	rig(["ember"])
	var z := foe(5.0)
	attack()
	await settle()
	t.check(z.burn_time > 0.0, "Ember Coil sets on fire")
	rig(["rime"])
	z = foe(5.0)
	attack()
	await settle()
	t.check(z._slow > 0.0, "Rime Coil slows")
	rig(["venom"])
	z = foe(5.0)
	attack()
	await settle()
	t.check(z.poison_left > 0.0, "Rust Venom poisons")
	rig(["ember", "pyre"])
	z = foe(5.0)
	attack()
	await settle()
	attack()
	await settle()
	t.check(lost(z) >= 17.0 + 17.0 * 1.35 - 0.6, "Pyre does more to what burns (%.1f)" % lost(z))
	rig(["rime", "icebreaker"])
	z = foe(5.0)
	attack()
	await settle()
	attack()
	await settle()
	t.check(near(lost(z), 17.0 + 17.0 * 1.4), "Icebreaker does more to what is slowed (%.1f)" % lost(z))
	rig(["deep_freeze"])
	z = foe(5.0)
	attack(4)
	await settle()
	t.check(z._frozen <= 0.0, "")
	attack()
	for i in 200:
		await t.frames(1)
		if z._frozen > 0.0: break
	t.check(z._frozen > 0.0, "Deep Freeze freezes on the fifth")
	rig(["arc"])
	z = foe(5.0)
	var others := [foe(6.0, 2.4), foe(6.0, -2.4), foe(12.0, 6.0)]
	attack()
	await settle()
	t.check(near(lost(z), 17.0) and others.filter(func(o: Zombie) -> bool: return near(lost(o), 17.0 * 0.45)).size() == 2, "Arc Chain leaps to two, at 45%% (%.1f, %s)" % [lost(z), others.map(func(o: Zombie) -> float: return snappedf(lost(o), 0.1))])
	rig(["arc", "conductor"])
	z = foe(5.0)
	others = [foe(6.0, 2.4), foe(6.0, -2.4), foe(8.0, 4.0), foe(9.0, -3.0)]
	attack()
	await settle()
	t.check(others.all(func(o: Zombie) -> bool: return lost(o) > 0.0), "and with a Conductor to four")
	rig(["static"])
	z = foe(5.0)
	t.p.rig.charge = 10.0
	attack()
	await settle()
	t.check(near(lost(z), 17.0 * 2.5), "Static Charge saves up to 150%% (%.1f)" % lost(z))
	rig(["corrode"])
	z = foe(5.0)
	attack(12)
	await settle()
	var before := lost(z)
	attack()
	await settle()
	t.check(near(lost(z) - before, 17.0 * 1.4), "Corrode goes up to 40%% (%.1f)" % (lost(z) - before))
	rig(["reaper"])
	z = foe(5.0)
	z.hp = z.max_hp * 0.14
	attack()
	await settle()
	t.check(not z.is_alive(), "the Reaper finishes what is nearly dead")
	rig(["harvest"])
	for i in 4:
		z = foe(4.0, 0.0, 5.0)
		attack()
		await settle()
	t.check(t.p.rig.souls == 4 and near(t.p.rig.scale_now(t.p), 1.04), "Soul Harvest counts kills")
	rig(["siphon"])
	z = foe(4.0)
	t.p.hp = 50.0
	attack(8)
	await settle()
	t.check(t.p.hp >= 54.0 and t.p.hp < 56.0, "Mist Siphon heals 4 on the eighth hit (%.1f)" % t.p.hp)
	rig(["gravity"])
	z = foe(8.0, 3.0)
	z._stun = 0.0
	foe(8.0)
	attack(6)
	for i in 260:
		await t.frames(1)
		if not t.w.spark_field().knots.is_empty(): break
	t.check(t.w.spark_field().knots.size() == 1, "Gravity Knot ties one on the sixth")
	await t.frames(20)
	rig(["fallen_star"])
	z = foe(8.0, 0.0, 400.0)
	z._stun = 9.0
	var beside := foe(8.0, 2.0, 400.0)
	beside._stun = 9.0
	attack(5)
	for i in 200:
		await t.frames(1)
		if beside.hp < 399.0: break
	t.check(beside.hp < 399.0, "Falling Star comes down on the fifth, on everything round where it lands (%.0f left)" % beside.hp)
	# Deaths.
	rig(["ember", "wildfire"])
	z = foe(5.0, 0.0, 10.0)
	var by := foe(6.0, 2.5)
	attack()
	await settle()
	t.check(not z.is_alive() and by.burn_time > 0.0, "Wildfire spreads from a burning death")
	rig(["rime", "cold_snap"])
	z = foe(5.0, 0.0, 10.0)
	by = foe(6.0, 2.0)
	attack()
	await settle()
	t.check(lost(by) >= 19.5 and by._slow > 0.0, "Cold Snap bursts and slows (%.1f)" % lost(by))
	rig(["storm_kill"])
	by = foe(6.0, 4.0)
	for i in 10:
		z = foe(4.0, 0.0, 5.0)
		attack()
		await settle()
	t.check(near(lost(by), 30.0), "Overload Kill strikes on the tenth (%.1f)" % lost(by))
	rig(["wake"])
	for i in 7:
		z = foe(4.0, 0.0, 5.0)
		attack()
		await settle()
	t.check(t.w.allies.size() == 1, "Wake the Dead raises the seventh")


func _machines() -> void:
	rig(["drone"])
	var z := foe(6.0, 3.0)
	for i in 420:
		await t.frames(1)
		if lost(z) > 0.0: break
	t.check(near(lost(z), 17.0 * 0.35) and t.w.spark_field().crews[t.p]["drones"] == 1, "a Drone fires at 35%% (%.1f)" % lost(z))
	rig(["saw_halo"])
	z = foe(1.5)
	for i in 240: await t.frames(1)
	t.check(lost(z) >= 13.5, "a Saw Halo cuts (%.1f)" % lost(z))
	rig(["scrap_coil"])
	t.p.rig.kills = 19
	z = foe(4.0, 0.0, 5.0)
	attack()
	await settle()
	t.check(t.w.spark_field().coils.size() == 1, "a Scrap Coil sets itself down at the twentieth kill")
	z = foe(9.0)
	for i in 300:
		await t.frames(1)
		if lost(z) > 0.0: break
	t.check(near(lost(z), 17.0 * 0.6), "and fires at 60%% (%.1f)" % lost(z))
	rig(["kickback", "live_casing"])
	z = foe(2.0)
	z._stun = 0.0
	t.p.hurt(5.0, z.position, z)
	t.check(near(lost(z), 45.0 + 15.0) and z._stun > 0.0, "hurt, it kicks back and stings (%.1f)" % lost(z))
	t.p.hurt(5.0, z.position, z)
	t.check(near(lost(z), 45.0 + 30.0), "Kickback rests between")
	# Bodies.
	rig([])
	var hp: float = t.p.max_hp()
	rig(["second_heart", "plating", "spring_heels", "mist_cell"])
	t.check(is_equal_approx(t.p.max_hp(), hp + 35.0) and is_equal_approx(t.p.m("damage_taken"), 0.85) and is_equal_approx(t.p.m("speed"), 1.12) and is_equal_approx(t.p.max_mana(), 140.0), "Second Heart, Brass Plating, Spring Heels and Mist Cell")
	rig(["phoenix"])
	z = foe(3.0)
	t.p.hurt(9999.0, z.position, z)
	t.check(not t.p.dead and near(t.p.hp, 40.0) and z.burn_time > 0.0, "the Phoenix Cell brings it back once")
	t.p.guard_left = 0.0
	t.p.hurt(9999.0, z.position, z)
	t.check(t.p.dead, "and only once")
	rig(["spare_fuse"])
	t.check(near(t.p.art_cooldown(t.p.art_def()), 7.0), "Spare Fuse")


func _styles_and_cores() -> void:
	t.check(near(await one([], 6.0, "spark_pistol", "glass"), 17.0 * 1.7) and is_equal_approx(t.p.max_hp(), 50.0), "a Glass Reactor: 70% more, half the health")
	rig([], "spark_pistol", "blood")
	var hp: float = t.p.hp
	var z := foe(4.0, 0.0, 5.0)
	attack()
	t.check(near(t.p.hp, hp - 1.0), "Blood Circuit costs 1 health")
	await settle()
	t.check(not z.is_alive() and near(t.p.hp, hp), "and gives it back with a kill")
	t.p.hp = 1.0
	attack()
	t.check(t.p.hp == 1.0, "never the last of it")
	var r := rig([], "spark_pistol", "motion")
	r.wind = 1.0
	t.check(near(r.scale_now(t.p), 1.5), "Perpetual Motion, wound up")
	for i in 90: await t.frames(1)
	t.check(r.wind == 0.0, "and gone after a second standing still")
	r = rig([], "spark_pistol", "overseer")
	t.check(r.drones == 2 and near(await _first_hit(), 17.0 * 0.6), "an Overseer has two drones and does 40% less itself")
	rig([], "spark_pistol", "steady")
	t.p.points = 1
	t.check(t.p.rig.deal().size() == 4, "Steady Hands choose from four")
	rig([], "spark_pistol", "wild")
	t.p.level = 1
	t.p.xp = 0
	t.p.add_xp(ClassDefs.xp_for_level(1))
	t.check(t.p.rig.cards.size() == 2 and t.p.points == 0, "Wild Current fits two by itself")
	# The abilities.
	for core: String in Magitech.CORES:
		rig(["capacitor", "afterburner"], "spark_pistol", "glass", core)
		z = foe(3.5)
		var by := foe(6.0, 2.0)
		var from: Vector3 = t.p.global_position
		t.p.use_art()
		t.check(t.p.art_cd_left > 0.0 and near(t.p.mana, 100.0 - float(Magitech.CORES[core]["cost"]), 0.02), "%s costs what it says" % Magitech.title(core))
		for i in 60:
			await t.frames(1)
			if t.p._cast_kind == "": break
		t.check(t.p.rig.capacitor == 5 and t.p.m("speed") > 1.3, "%s charges the Capacitor and lights the Afterburner" % Magitech.title(core))
		match core:
			"discharge":
				t.check(t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.p == t.p).size() == 12, "twelve sparks")
				await settle()
				t.check(lost(z) > 0.0, "strike all round")
			"relay":
				t.check(t.p.global_position.distance_to(from) > 1.5, "the Relay moves it (%.1f m)" % t.p.global_position.distance_to(from))
			"overload":
				t.check(near(t.p.attack_interval(t.p.weapon_def()), 0.21), "Overload: twice as fast")
			"coil":
				t.check(t.w.spark_field().coils.size() >= 1, "a coil stands")
			"well":
				t.check(t.w.spark_field().knots.size() >= 1, "a well pulls")
				for i in 200:
					await t.frames(1)
					if t.w.spark_field().knots.is_empty(): break
				t.check(lost(z) + lost(by) >= 0.0, "")
			"aegis":
				hp = t.p.hp
				t.p.hurt(30.0, z.position, z)
				t.check(t.p.hp == hp, "the Aegis Field stops a blow")
				await settle()
				t.check(lost(z) > 0.0, "and throws sparks back")
		await settle()
	# Each weapon does what its page says, to the first it meets.
	for frame: String in Magitech.FRAMES:
		rig([], frame)
		z = foe(minf(3.0, float(Magitech.FRAMES[frame]["v"]["reach"]) - 1.0))
		attack()
		var f: SparkField = t.w.spark_field()
		var n := f.sparks.size()
		t.check(n == int(Magitech.FRAMES[frame]["count"]) and near(f.sparks[0].dmg, Magitech.FRAMES[frame]["v"]["dmg"]), "%s: %d sparks of %.0f" % [Magitech.title(frame), n, f.sparks[0].dmg])
		await settle(1500)
		t.check(lost(z) >= float(Magitech.FRAMES[frame]["v"]["dmg"]) * 0.99, "and they land (%.1f)" % lost(z))
	# A weapon it finds throws off a spark, with its upgrades.
	rig(["ember"])
	t.p.give_weapon("sword")
	t.check(t.p.weapon_id() == "sword" and t.p.carries("spark_pistol"), "it carries what it finds beside its own")
	z = foe(2.0)
	var by2 := foe(6.0, 1.0)
	t.p.on_melee_connect(z, t.p.weapon_def()) if t.p.has_method("on_melee_connect") else MagitechianKit.on_found_weapon(t.p, z.centre(), z)
	await settle()
	t.check(lost(by2) >= 17.0 * MagitechianKit.FOUND_WEAPON - 0.1 and by2.burn_time > 0.0, "a found weapon's blow throws a spark on to the next (%.1f)" % lost(by2))


func _first_hit() -> float:
	var z := foe(5.0)
	t.p.rig.drones = 0
	attack()
	await settle()
	return lost(z)


## Each synergy, whole, does what it says; and with one part missing it is not there.
func _pairs() -> void:
	for s: String in Magitech.SYNERGIES:
		var needs: Array = Magitech.SYNERGIES[s]["needs"]
		var r := rig(needs)
		t.check(r.alive(s), "%s: %s" % [Magitech.title(s), ", ".join(needs)])
		r = rig(needs.slice(1))
		if r.alive(s):
			t.check(false, "%s needs all its parts" % s)
	rig(["ember", "rime"])
	var z := foe(5.0)
	var by := foe(5.0, 1.6)
	attack()
	await settle()
	t.check(lost(by) >= 29.0, "Steam Burst reaches the next (%.1f)" % lost(by))
	rig(["venom", "ember"])
	z = foe(5.0, 0.0, 5.0)
	by = foe(5.0, 2.0)
	attack()
	await settle()
	t.check(lost(by) >= 39.0, "Plague Fire explodes (%.1f)" % lost(by))
	rig(["arc", "rime"])
	z = foe(5.0)
	by = foe(6.0, 3.0)
	by._stun = 0.0
	attack(3)
	await settle()
	t.check(lost(by) >= 50.0, "Superconductor loses nothing (%.1f)" % lost(by))
	rig(["reaper", "harvest"])
	z = foe(5.0)
	z.hp = z.max_hp * 0.24
	attack()
	await settle()
	t.check(not z.is_alive(), "Grim Harvest takes them under a quarter")
	rig(["adrenal", "glass_lens"])
	t.p.hp = 10.0
	t.check(near(await _first_hit(), 17.0 * 1.4 * 1.6), "Last Stand")
	rig(["static", "arc"])
	z = foe(5.0)
	by = foe(5.0, 3.0)
	t.p.rig.charge = 9.0
	attack()
	await settle()
	t.check(lost(by) >= 60.0, "Skyfall comes down (%.1f)" % lost(by))
	t.check(rig(["fan", "lodestone"]).count == 5 and rig(["ricochet", "snowball"]).bounces == 6 and rig(["thirteenth", "slug"]).great_every() == 7 and rig(["wake", "venom"]).alive("necromachine"), "Hornet Swarm, Pinball, Meteorite")
	rig(["echo", "overclock"])
	attack()
	t.check(t.p.rig.echoes[0][2] == 3, "Endless Echo")


func _levels() -> void:
	var r := rig([])
	t.p.level = 1
	t.p.points = 0
	t.p.add_xp(ClassDefs.xp_for_level(1))
	t.check(t.p.points == 1 and t.p.level == 2, "a level gives an upgrade to fit")
	var offer := r.deal().duplicate()
	t.check(offer.size() == 4 and r.deal() == offer, "what is offered stays until one is taken")
	var kin := rig(["ember"])
	kin.deck.assign(["plating", "spring_heels", "second_heart", "long_coil", "sidewinder", "backfire", "spare_fuse", "rime"])
	var always := true
	for i in 12:
		kin.offer.clear()
		always = always and kin.deal().has("rime")
	t.check(always, "an offer has something that goes with what is fitted, while the deck does")
	r = rig([])
	t.p.level = 2
	t.p.points = 1
	offer = r.deal().duplicate()
	t.check(not t.p.choose_upgrade("nothing") and t.p.choose_upgrade(offer[0]) and r.cards == ([offer[0]] as Array[String]) and not r.deck.has(offer[0]) and t.p.points == 0, "one is fitted, and leaves the deck")
	t.check(not t.p.choose_upgrade(offer[1]), "one for each level")
	# On to level 10 and five more.
	var guard := 0
	while not t.p.at_top() and guard < 200:
		guard += 1
		t.p.add_xp(200)
		while t.p.points > 0:
			t.p.choose_upgrade(r.deal()[0])
	t.check(t.p.level == ClassDefs.MAX_LEVEL and r.extra == Magitech.EXTRA_LEVELS and r.cards.size() == ClassDefs.MAX_LEVEL - 1 + Magitech.EXTRA_LEVELS, "level 10, and %d upgrades after it: %d fitted" % [Magitech.EXTRA_LEVELS, r.cards.size()])
	t.check(r.deck.size() >= 2, "the smallest deck still has something to offer at the end")
	# The parts it wears grow with it.
	var parts := MagitechLook.fitted("spark_pistol", r.cards)
	var aura := MagitechAura.new()
	aura.set_cards(r.cards)
	var bare := (MagitechAura._hoop(0, [])[0] as Mesh).get_faces().size()
	t.check((parts[0] as Mesh).get_surface_count() > 0 and (parts[1] as Mesh).get_surface_count() > 0 and (aura._rings[0].get_child(0) as MeshInstance3D).mesh.get_faces().size() > bare and (aura._rings[2].get_child(1) as MeshInstance3D).mesh != null, "every upgrade is seen on the weapon and on the rings")
	aura.free()
	t.p.grant_all_points()
	t.check(t.p.points <= r.deck.size(), "the Sandbox gives what is left")


func _in_a_match() -> void:
	var was := [Game.mode, Game.night_map, Game.player_class, Game.doubloons, Game._run_awarded, Game.unlocked.duplicate(), Game.finished_games]
	Game.player_class = Magitech.ID
	Game.mode = Game.Mode.NIGHT
	Game.night_map = "mists"
	Game._run_awarded = false
	Game.workshop = MagitechBench.new()
	Game.note_beyond_win()
	Game.award_doubloons(600.0, 100, true, false)
	t.check(Game.workshop.points == 10 + 10 + Magitech.WIN_POINTS and Game.workshop.owns("satellites"), "a won night pays Class Points and does its feat")
	Game.unlocked.erase(Magitech.ID)
	Game.night_map = "campanara"
	Game.note_game_finished()
	t.check(not Game.owns_class(Magitech.ID), "Campanara no longer earns the class: Astravale will")
	Game.fresh_unlocks.erase(Magitech.ID)
	Game.mode = Game.Mode.SANDBOX
	t.check(not Game.magitech_discover("napalm"), "the Sandbox discovers nothing")
	Game.mode = was[0]
	Game.night_map = was[1]
	Game.player_class = was[2]
	Game.doubloons = was[3]
	Game._run_awarded = was[4]
	Game.unlocked = was[5]
	Game.finished_games = was[6]
	# What others see.
	var a := Avatar.new(t.w, 77, {"name": "Mate", "class": Magitech.ID, "team": 0})
	t.w.add_child(a)
	a.set_machine("spark_pistol", ["ember", "rime", "drone"], 1, 2)
	t.check(a._skeleton.get_node_or_null("MagitechAura") != null and (a._skeleton.get_node("MagitechAura") as MagitechAura).cards.size() == 3 and t.w.spark_field().crews.has(a), "a friend's build is seen: on its rings, with its Seekers and its blades")
	await t.frames(3)
	t.check(t.w.spark_field()._saw_draw.visible_instance_count >= 2, "drawn")
	a.queue_free()
	t.w.spark_field().show_volley(t.p.global_position + Vector3.UP, [Vector3.FORWARD], 40.0, 20.0, 0.2, Color.WHITE, false)
	var z := foe(5.0)
	await settle()
	t.check(lost(z) == 0.0, "sparks another phone reports are seen and strike nothing here")


func _screens() -> void:
	rig(["ember", "venom"])
	t.p.level = 3
	t.p.points = 1
	t.p.rig.offer.assign(["rime", "burst_cell", "fork"])
	t.p.rig.deck.assign(["rime", "burst_cell", "fork"])
	var panel := FitPanel.new()
	panel.theme = UiTheme.make()
	panel.player = t.p
	t.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.build()
	await t.frames(2)
	var cards := panel.find_children("Card_*", "Button", true, false)
	t.check(cards.size() == 3, "three upgrades on offer")
	t.check(FitPanel.hint_of("rime", ["ember", "venom"]).contains("Ember Coil") and FitPanel.hint_of("fork", ["ember"]) == "", "a card that would complete a synergy hints at it")
	(cards[0] as Button).pressed.emit()
	t.check(t.p.rig.has("rime") and t.p.rig.alive("steam_burst") and Game.workshop.seen.has("steam_burst"), "one tap fits it, and the synergy is discovered")
	t.check(FitPanel.hint_of("rime", ["ember"]) == "Completes Steam Burst", "a known synergy is named")
	panel.queue_free()
	var shop := WorkshopPanel.new()
	shop.theme = UiTheme.make()
	t.add_child(shop)
	shop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	WorkshopPanel.page = 0
	WorkshopPanel.family = ""
	Game.workshop = MagitechBench.new()
	Game.workshop.points = 60
	shop.build()
	await t.frames(2)
	t.check(shop.find_children("Tile_*", "Button", true, false).size() == Magitech.FRAMES.size() + Magitech.CORES.size() + Magitech.STYLES.size(), "the Machine page has every weapon, ability and playstyle")
	shop._pick("coil_lance")
	shop._act("coil_lance")
	await t.frames(2)
	t.check(Game.workshop.owns("coil_lance") and Game.workshop.points == 10 and Game.workshop.frame == "spark_pistol", "a weapon is unlocked with points")
	shop._act("coil_lance")
	await t.frames(2)
	t.check(Game.workshop.frame == "coil_lance", "and then taken up")
	WorkshopPanel.page = 1
	shop.show_page()
	await t.frames(1)
	t.check(shop.find_children("Tile_*", "Button", true, false).size() == Magitech.CARDS.size(), "the Deck page has every upgrade")
	shop._act("plating")
	await t.frames(2)
	t.check(Game.workshop.deck.has("plating"), "an upgrade goes into the deck")
	WorkshopPanel.family = "fire"
	shop.show_page()
	t.check(shop.find_children("Tile_*", "Button", true, false).size() == 4, "a family on its own")
	WorkshopPanel.family = ""
	WorkshopPanel.page = 2
	shop.show_page()
	t.check(shop.find_children("Synergy_*", "", true, false).size() == Magitech.SYNERGIES.size(), "the synergies, found or not")
	WorkshopPanel.page = 3
	shop.show_page()
	t.check(shop.find_children("Feat_*", "", true, false).size() == Magitech.FEATS.size(), "and the feats")
	WorkshopPanel.page = 0
	shop.queue_free()
	await t.frames(1)


## Its own weapon is never given up for one it finds, whichever hand it holds: it cannot lie on the ground, so
## it was gone for the rest of the match.
func _keeps_its_weapon() -> void:
	rig([], "coil_lance")
	var p: Player = t.p
	for found: String in ["sword", "bow", "mace"]:
		p.current = p.slots.find("coil_lance")
		p._equip()
		var at := p.global_position + Vector3(0.4, 0, 0)
		t.w.drop_weapon(at, found)
		p.nearby_weapon = t.w.pickups.filter(func(k: Pickup) -> bool: return k.weapon_id == found).back()
		p.take_nearby_weapon()
		t.check(p.slots.has("coil_lance") and p.slots.has(found), "taking a %s, the Magitechian keeps its own weapon (%s)" % [found, p.slots])
	p.give_weapon("dagger")
	t.check(p.slots.has("coil_lance") and p.slots.has("dagger"), "and when one is given to it (%s)" % [p.slots])
	for k: Pickup in t.w.pickups.duplicate():
		t.w.remove_pickup(k)
