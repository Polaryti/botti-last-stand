extends RefCounted
## The Magitechian (DEC-036), checked upgrade by upgrade against the numbers on its cards. Run by
## tests/rework.gd, whose pawn(), foe() and frames() it uses.

var t: Node
var P: float = Magitech.FRAMES["spark_pistol"]["v"]["dmg"] # what a bare spark does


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
	f.later.clear()
	for g: Dictionary in f.greats.going:
		for part: String in ["node", "haze"]:
			if g.has(part) and is_instance_valid(g[part]):
				(g[part] as Node).queue_free()
	f.greats.going.clear()
	for m: Dictionary in f.mines:
		(m["node"] as Node).queue_free()
	f.mines.clear()
	for c: String in cards:
		MagitechianKit.fit(t.p, c)
	t.p.mana = 100.0
	t.p.mods["crit_chance"] = 0.0
	return t.p.rig


## The same with whatever a synergy needs, be it an upgrade, a weapon, what one became, an ability or a playstyle.
## `without`: something it must not have by chance.
func of_parts(needs: Array, without := "") -> MagitechRig:
	var cards: Array = needs.filter(func(c: String) -> bool: return Magitech.CARDS.has(c))
	var kit := ["spark_pistol" if without != "spark_pistol" else "coil_lance", "glass" if without == "steady" else "steady", "discharge" if without != "discharge" else "relay"]
	var evo := ""
	for c: String in needs:
		if Magitech.FRAMES.has(c): kit[0] = c
		elif Magitech.STYLES.has(c): kit[1] = c
		elif Magitech.CORES.has(c): kit[2] = c
		elif Magitech.EVOLUTIONS.has(c):
			evo = c
			kit[0] = Magitech.EVOLUTIONS[c]["of"]
	var r := rig(cards, kit[0], kit[1], kit[2])
	if evo != "":
		MagitechianKit.evolve(t.p, evo)
	return r


## An enemy that stands where it is put.
func foe(ahead: float, side := 0.0, hp := 10000.0) -> Zombie:
	var z: Zombie = t.foe("normal", ahead, side, hp)
	z._stun = 9999.0
	z.velocity = Vector3.ZERO
	return z


func attack(times := 1) -> void:
	for i in times:
		t.p.mana = t.p.max_mana() # (what it costs is _mist's to check)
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


## What it fires draws on its Mist, and without any it is weak; and what makes it hit harder adds up (DEC-062).
func _mist() -> void:
	for frame: String in Magitech.FRAMES:
		var r := rig([], frame)
		var cost: float = Magitech.FRAMES[frame]["mist"]
		var a_second: float = cost / t.p.attack_interval(t.p.weapon_def())
		t.check(a_second > Player.MANA_REGEN * 1.2 and a_second < Player.MANA_REGEN * 1.55, "%s draws more Mist than comes back while it fires (%.1f a second)" % [frame, a_second])
		MagitechianKit.attack(t.p, t.p.weapon_def())
		t.check(near(t.p.mana, 100.0 - cost, 0.001) and not r.dry, "%s draws %s Mist" % [frame, cost])
		t.p.mana = cost - 0.1
		MagitechianKit.attack(t.p, t.p.weapon_def())
		t.check(r.dry and near(t.p.mana, cost - 0.1, 0.001), "and fires without it")
		await settle()
	rig([])
	var z := foe(6.0)
	t.p.mana = 0.0
	MagitechianKit.attack(t.p, t.p.weapon_def())
	await settle()
	t.check(near(lost(z), P * Magitech.DRY * 0.01, 0.12), "a spark without Mist does %d%% of its damage (%.1f)" % [Magitech.DRY, lost(z)])
	var bare := await one([], 6.0)
	var both := await one(["glass_lens", "blindfold", "slug"], 2.0)
	t.check(near(both / bare, 1.0 + q("glass_lens", "dmg") + q("blindfold", "dmg") + q("slug", "dmg"), 0.05), "three upgrades that do more damage add up (%.2f times)" % (both / bare))
	var r := rig(["overclock", "open_wound"])
	t.check(near(r.pace(t.p), 1.0 + q("overclock", "fast") + q("open_wound", "fast"), 0.001), "and so with how fast it attacks (%.2f)" % r.pace(t.p))


## A number off a card, as a share of one, and as it is.
func q(id: String, key: String) -> float:
	return float(Magitech.thing(id)["v"][key]) * 0.01


func num(id: String, key: String) -> float:
	return float(Magitech.thing(id)["v"][key])


## What a weapon does, before anything is fitted.
func base(frame: String) -> float:
	return float(Magitech.FRAMES[frame]["v"]["dmg"])


func near(a: float, b: float, slack := 0.03) -> bool:
	return absf(a - b) <= maxf(0.6, absf(b) * slack)


func run() -> void:
	await _keeps_its_weapon()
	var kept := Game.workshop
	Game.workshop = MagitechBench.new()
	_data()
	_bench()
	await _mist()
	await _shape()
	await _elements()
	await _machines()
	await _styles_and_cores()
	await _pairs()
	await _more_shapes()
	await _more_elements()
	await _more_parts()
	await _curses()
	await _attunements()
	await _legacies()
	await _evolutions()
	await _greats()
	await _more_kits()
	_a_full_deck()
	await _levels()
	await _in_a_match()
	await _screens()
	Game.workshop = kept
	Game.player_class = "infantry"


func _data() -> void:
	t.check(ClassDefs.ALL.has(Magitech.ID) and ClassDefs.ALL[Magitech.ID]["name"] == "Magitechian" and ClassDefs.ALL[Magitech.ID]["earned"] == "conquest" and Game.earn_text(Magitech.ID).contains("Times of Conquest") and Game.CONQUEST_MAPS.has("astravale"), "the Magitechian is earned on any map of its expansion")
	t.check(Avatar.MODELS.has(Magitech.ID) and ClassGear._pieces(Magitech.ID).has("chest:crystal") and ClassPresentation.COPY.has(Magitech.ID) and Icons.exists("crest_magitechian"), "dressed, seen by others, and described")
	t.check(Magitech.CARDS.size() >= 200 and Magitech.SYNERGIES.size() >= 190 and Magitech.FORMS.size() == Magitech.TAGS.size(), "%d upgrades and %d synergies" % [Magitech.CARDS.size(), Magitech.SYNERGIES.size()])
	for id: String in Magitech.FRAMES.keys() + Magitech.CORES.keys() + Magitech.STYLES.keys() + Magitech.CARDS.keys() + Magitech.SYNERGIES.keys() + Magitech.FORMS.keys() + Magitech.FEATS.keys() + Magitech.EVOLUTIONS.keys() + Magitech.GREATS.keys():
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
			if Magitech.thing(c).is_empty():
				t.check(false, "%s needs a part that exists (%s)" % [s, c])
		var over := str(Magitech.SYNERGIES[s].get("over", ""))
		if over != "" and (not Magitech.SYNERGIES[s]["needs"].has(over) or not (Magitech.SYNERGIES[s]["v"] as Dictionary).keys().all(func(k: String) -> bool: return (Magitech.thing(over)["v"] as Dictionary).has(k))):
			t.check(false, "%s betters a part of its own, in numbers it has" % s)
	for feat: String in Magitech.FEATS:
		t.check(not Magitech.gives(feat).is_empty(), "%s opens something" % Magitech.title(feat))
	# Every place leaves him something of its own (DEC-068): a new map without it fails here.
	for place: String in Places.ORDER:
		t.check(Magitech.FEATS.keys().any(func(f: String) -> bool: return Magitech.FEATS[f].get("map", "") == place and not Magitech.gives(f).is_empty()), "winning on %s opens something for the Magitechian" % Places.ALL[place]["name"])
	for id: String in Magitech.CARDS.keys() + Magitech.FEAT_KITS.keys():
		if Magitech.feat_of(id) != "" and not Magitech.FEATS.has(Magitech.feat_of(id)):
			t.check(false, "%s has a feat that exists" % id)
	for frame: String in Magitech.FRAMES:
		var d: Dictionary = WeaponDefs.ALL[frame]
		t.check(is_equal_approx(d["range"], Magitech.FRAMES[frame]["v"]["reach"]) and d["only"] == Magitech.ID and WeaponDefs.mesh(frame) != null and MagitechLook.weapon_glow(frame) != null and Icons.weapon(frame) == frame, "the %s is made" % d["name"])
	t.check(near(1.0 / WeaponDefs.ALL["burning_lens"]["rate"], Magitech.FRAMES["burning_lens"]["v"]["rate"]), "the Burning Lens fires as often as it says")
	for sound: String in ["spark_shot", "gauntlet", "coil_lance", "scatter_horn", "disc", "lens", "star_mortar", "mist_pipe", "storm_harp", "spark_bounce", "spark_burst", "saw_cut", "coil_set", "discharge", "relay", "overload", "well", "fit", "synergy"]:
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
	t.check(near(lost(plain), P), "a Spark Pistol does what it says (%.2f; marked %.2f for %.1f s, burning %.1f, poisoned %.1f, powers %s)" % [lost(plain), plain._mark_mult, plain._mark_time, plain.burn_time, plain.poison_left, t.p.powers])
	t.check(near(await one(["slug"]), P * (1.0 + q("slug", "dmg"))), "Heavy Slug")
	t.check(near(await one(["glass_lens"]), P * (1.0 + q("glass_lens", "dmg"))), "Glass Lens")
	t.check(near(await one(["big_bore"]), P * (1.0 + q("big_bore", "dmg"))), "Big Bore")
	rig(["snowball"])
	var far := foe(12.0)
	var stood := far.position
	attack()
	await settle()
	t.check(lost(far) > P * 1.35 and lost(far) < P * 1.65, "Rolling Charge grows with the distance (%.1f at 12 m; it moved %.1f m, state %d, stun %.0f)" % [lost(far), stood.distance_to(far.position), far.state, far._stun])
	# Fork: two sparks, both land close by.
	rig(["fork"])
	attack()
	t.check(t.w.spark_field().sparks.size() == 2 and near(t.w.spark_field().sparks[0].dmg + t.w.spark_field().sparks[1].dmg, P * (1.0 + q("fork", "share"))), "Fork fires one more, and weaker")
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
	t.check(near(lost(twice), P * (2.0 + q("perpetual_saw", "dmg")), 0.06), "Return Current hits twice, and Perpetual Saw harder coming home (%.1f)" % lost(twice))
	# Splitter, Shatterglass, Burst Cell.
	rig(["splitter"])
	var first := foe(5.0)
	attack()
	for i in 200:
		await t.frames(1)
		if lost(first) > 0.0: break
	var parts: Array = t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.gen == 1)
	t.check(parts.size() == 2 and near(parts[0].dmg, P * q("splitter", "share")), "Splitter splits in two")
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
	t.check(near(lost(first), P) and near(lost(beside), P * q("burst_cell", "share")), "Burst Cell reaches what stands beside (%.1f, %.1f)" % [lost(first), lost(beside)])
	# Every so many.
	rig(["thirteenth"])
	first = foe(5.0)
	attack(12)
	await settle()
	var before := lost(first)
	attack()
	await settle()
	t.check(near(lost(first) - before, P * num("thirteenth", "times")), "the thirteenth does three times the damage (%.1f)" % (lost(first) - before))
	rig(["echo"])
	first = foe(5.0)
	attack()
	await settle(900)
	t.check(near(lost(first), P * (1.0 + q("echo", "share"))), "Echo Chamber sounds again, weaker (%.1f)" % lost(first))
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
	t.check(wild.count == 7 and near(all, P * MagitechianKit.RIVAL_MOST), "the wildest attack does another player %.1f" % all)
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
	t.check(lost(z) >= P + P * 1.35 - 0.6, "Pyre does more to what burns (%.1f)" % lost(z))
	rig(["rime", "icebreaker"])
	z = foe(5.0)
	attack()
	await settle()
	attack()
	await settle()
	t.check(near(lost(z), P + P * (1.0 + q("icebreaker", "dmg"))), "Icebreaker does more to what is slowed (%.1f)" % lost(z))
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
	t.check(near(lost(z), P) and others.filter(func(o: Zombie) -> bool: return near(lost(o), P * q("arc", "share"))).size() == 2, "Arc Chain leaps to two, weaker (%.1f, %s)" % [lost(z), others.map(func(o: Zombie) -> float: return snappedf(lost(o), 0.1))])
	rig(["arc", "conductor"])
	z = foe(5.0)
	others = [foe(6.0, 2.4), foe(6.0, -2.4), foe(8.0, 4.0), foe(9.0, -3.0)]
	attack()
	await settle()
	t.check(others.filter(func(o: Zombie) -> bool: return lost(o) > 0.0).size() == int(num("arc", "n") + num("conductor", "n")), "and with a Conductor to one more")
	rig(["static"])
	z = foe(5.0)
	t.p.rig.charge = 10.0
	attack()
	await settle()
	t.check(near(lost(z), P * (1.0 + q("static", "most"))), "Static Charge saves up (%.1f)" % lost(z))
	rig(["corrode"])
	z = foe(5.0)
	attack(12)
	await settle()
	var before := lost(z)
	attack()
	await settle()
	t.check(near(lost(z) - before, P * (1.0 + q("corrode", "most"))), "Corrode goes up to its most (%.1f)" % (lost(z) - before))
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
	attack(11)
	await settle()
	t.check(t.p.hp < 51.0, "Mist Siphon waits for the twelfth hit")
	attack()
	await settle()
	t.check(t.p.hp >= 54.0 and t.p.hp < 56.0, "and heals 4 on it (%.1f)" % t.p.hp)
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
	t.check(near(lost(z), P * 0.35) and t.w.spark_field().crews[t.p]["drones"] == 1, "a Drone fires at 35%% (%.1f)" % lost(z))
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
	t.check(near(lost(z), P * 0.6), "and fires at 60%% (%.1f)" % lost(z))
	rig(["eyelid"])
	z = foe(8.0)
	var beside := foe(8.0, 4.0)
	var looked := 0
	while z._frozen <= 0.0 and looked < 300:
		looked += 1
		await t.frames(1)
	t.check(z.petrified and near(looked / 60.0, num("eyelid", "hold"), 0.35) and beside._frozen <= 0.0, "the Eyelid turns what is kept in sight to stone, and only that (after %.1f s)" % (looked / 60.0))
	t.check(is_equal_approx(t.p.rig.more_against(t.p, z), q("eyelid", "dmg")) and t.p.rig.more_against(t.p, beside) == 0.0, "and it takes more damage")
	t.check(t.p.rig.eye_rest > 0.0 and t.p.rig.eye_held == 0.0, "then it rests")
	# Titella's two (DEC-068).
	rig(["golden_scissors"])
	z = foe(6.0)
	attack()
	await settle()
	t.check(lost(z) >= z.max_hp * q("golden_scissors", "share") and t.p.rig.snip > 0.0, "the Golden Scissors cut a share of the whole (%.1f of %.0f)" % [lost(z), z.max_hp])
	rig(["tangled_threads"])
	z = foe(6.0)
	var tied := foe(6.0, 5.0)
	MagitechianKit._tie_up(t.w.spark_field(), t.p)
	t.check(t.p.rig.tied.has(z) and t.p.rig.tied.has(tied), "Tangled Threads tie up the nearest")
	attack()
	await settle()
	t.check(lost(z) > 0.0 and near(lost(tied) / maxf(lost(z), 0.01), q("tangled_threads", "share"), 0.06), "and what one suffers, the other feels (%.1f, %.1f)" % [lost(z), lost(tied)])
	# Tornada's two.
	rig(["black_powder"])
	z = foe(6.0)
	attack(3)
	await settle()
	var shot := lost(z)
	var laid := int(t.p.rig.touched.get(z.get_instance_id(), {}).get("powder", 0))
	MagitechianKit._powder(t.w.spark_field(), t.p)
	t.check(laid == 3 and near(lost(z) - shot, laid * num("black_powder", "dmg") * t.p.damage_multiplier()), "Black Powder: what %d sparks have left goes off at once (%.1f)" % [laid, lost(z) - shot])
	MagitechianKit._powder(t.w.spark_field(), t.p)
	t.check(int(t.p.rig.touched[z.get_instance_id()]["powder"]) == 0, "and once only")
	rig(["damper_core"])
	z = foe(5.0)
	z._stun = 0.0
	t.p.mana = 10.0
	t.check(not MagitechianKit._damp(t.p, t.p.rig) and t.p.mana == 10.0, "the Damper leaves alone who is doing nothing")
	z.mesenlla_warning = true
	t.check(MagitechianKit._damp(t.p, t.p.rig) and z._stun > 0.0 and near(t.p.mana, 10.0 + num("damper_core", "mist")), "and breaks off a blow that was coming, for its Mist (%.0f)" % t.p.mana)
	# He does less to the big ones (Magitech.against).
	rig([])
	for kind: Array in [["warden", Magitech.MINIBOSS_LESS], ["winter_king", Magitech.BOSS_LESS]]:
		var big: Zombie = foe(6.0, 0.0, 9000.0)
		var was: Dictionary = big.def
		big.def = big.def.duplicate()
		big.def["miniboss" if kind[1] == Magitech.MINIBOSS_LESS else "mist_boss"] = true
		var before := big.hp
		var acted: Player = t.w.begin_act(t.p)
		t.w.damage_zombie(big, 100.0, Vector3.ZERO, 0.0, big.centre(), false)
		t.w.end_act(acted)
		t.check(near(before - big.hp, 100.0 - float(kind[1]), 0.6), "he does %d%% less to a %s (%.1f)" % [kind[1], "miniboss" if kind[1] == Magitech.MINIBOSS_LESS else "boss", before - big.hp])
		big.def = was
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
	rig(["mist_cell"])
	var mist := is_equal_approx(t.p.max_mana(), 140.0)
	rig(["second_heart", "plating", "spring_heels"])
	t.check(mist and is_equal_approx(t.p.max_hp(), hp + 35.0) and is_equal_approx(t.p.m("damage_taken"), 0.85) and is_equal_approx(t.p.m("speed"), 1.12), "Second Heart, Brass Plating, Spring Heels and Mist Cell")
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
	t.check(near(await one([], 6.0, "spark_pistol", "glass"), P * (1.0 + q("glass", "dmg"))) and is_equal_approx(t.p.max_hp(), 50.0), "a Glass Reactor: more, half the health")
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
	t.check(r.drones == 2 and near(await _first_hit(), P * 0.6), "an Overseer has two drones and does 40% less itself")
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
		var r := of_parts(needs)
		t.check(r.alive(s), "%s: %s" % [Magitech.title(s), ", ".join(needs)])
		var d: Dictionary = Magitech.SYNERGIES[s]
		if d.has("over"): # a number of one of them is better now, as it says
			for k: String in d["v"]:
				if not is_equal_approx(r.v(d["over"], k), float(d["v"][k])) or is_equal_approx(float(d["v"][k]), float(Magitech.thing(d["over"])["v"][k])):
					t.check(false, "%s makes the %s of %s %s" % [Magitech.title(s), k, d["over"], d["v"][k]])
		r = of_parts(needs.slice(1), needs[0])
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
	t.check(near(lost(by), P * 3.0 * q("superconductor", "share"), 0.06), "Superconductor leaps stronger (%.1f)" % lost(by))
	rig(["reaper", "harvest"])
	z = foe(5.0)
	z.hp = z.max_hp * (q("grim_harvest", "below") - 0.01)
	attack()
	await settle()
	t.check(not z.is_alive(), "Grim Harvest takes them sooner")
	rig(["adrenal", "glass_lens"])
	t.p.hp = 10.0
	t.check(near(await _first_hit(), P * (1.0 + q("glass_lens", "dmg") + q("last_stand", "dmg"))), "Last Stand")
	rig(["static", "arc"])
	z = foe(5.0)
	by = foe(5.0, 3.0)
	t.p.rig.charge = 9.0
	attack()
	await settle()
	t.check(lost(by) >= 60.0, "Skyfall comes down (%.1f)" % lost(by))
	t.check(rig(["fan", "lodestone"]).count == 5 and rig(["ricochet", "snowball"]).bounces == 6 and rig(["thirteenth", "slug"]).great_every() == int(num("meteorite", "every")) and rig(["wake", "venom"]).alive("necromachine"), "Hornet Swarm, Pinball, Meteorite")
	await _springs()
	rig(["echo", "overclock"])
	attack()
	t.check(t.p.rig.echoes[0][2] == int(num("endless_echo", "n")), "Endless Echo")


## Mist that comes back in `secs`, with these upgrades and whatever `first` arranges, over what anyone gets.
func _comes_back(cards: Array, secs: float, first := Callable()) -> float:
	var r := rig(cards)
	r.charge = 0.0
	t.p.mana = 5.0
	if first.is_valid():
		first.call(r)
	for i in int(secs * 60.0):
		await t.frames(1)
	return (t.p.mana - 5.0) / (Player.MANA_REGEN * t.p.m("mana_regen") * secs)


## Where Mist comes from: a way to it for every family (DEC-064).
func _springs() -> void:
	var plain := await _comes_back([], 0.5)
	t.check(near(plain * 100.0, 100.0, 0.1), "Mist comes back as anyone's does (%.2f)" % plain)
	# Deep Well, at full health too.
	var r := rig(["siphon", "spare_fuse"])
	foe(5.0)
	r.hits = int(num("siphon", "every")) - 1
	attack()
	t.p.mana = 20.0
	await settle()
	t.check(t.p.mana >= 20.0 + num("deep_well", "mist") and t.p.mana < 30.0 + num("deep_well", "mist"), "Deep Well (%.1f)" % t.p.mana)
	# Clean Through: three in a line, and not two.
	for many: int in [3, 2]:
		r = rig(["needle", "overclock"])
		for i in many: foe(3.0 + i * 1.5)
		attack()
		var left: float = t.p.mana
		t.p.mana = 20.0
		await settle()
		var back: float = t.p.mana - 20.0
		var drew: float = t.p.max_mana() - left
		t.check((back >= drew) == (many == 3) or back < drew + 6.0 and many == 2 and r.drew.size() == 1, "Clean Through with %d (%.1f of %.1f)" % [many, back, drew])
		t.check(r.drew.is_empty() == (many == 3), "and it is paid once, for %d" % many)
	# Soul Tide, Rich Soil and Between Worlds: what a kill brings.
	for c: Array in [[["harvest", "recycler"], num("soul_tide", "mist")], [["venom", "leech"], num("rich_soil", "mist")], [["gravity", "reaper", "siphon", "wisps"], num("form_mist", "mist")]]:
		r = rig(c[0])
		var z := foe(5.0)
		r.touch(z.get_instance_id(), "venom", r.now + 5.0)
		t.p.mana = 20.0
		MagitechianKit.on_kill(t.p, z)
		t.check(near(t.p.mana, 20.0 + float(c[1]), 0.001), "a kill gives back %d Mist with %s" % [c[1], ", ".join(c[0])])
	r = rig(["open_wound", "siphon"])
	t.p.mana = 20.0
	MagitechianKit.on_hurt(t.p, null)
	t.check(near(t.p.mana, 20.0 + num("bitter_cup", "mist"), 0.001), "Bitter Cup")
	# Morning Fog: two enemies within its breath.
	var fog := await _comes_back(["winter", "rime"], 0.2, func(it: MagitechRig) -> void:
		foe(3.0); foe(3.0, 2.0)
		it.clocks["winter"] = 0.05)
	t.check(near(fog * Player.MANA_REGEN * 0.2, Player.MANA_REGEN * 0.2 + 2.0 * num("morning_fog", "mist"), 0.08), "Morning Fog (%.1f)" % (fog * Player.MANA_REGEN * 0.2))
	var carried := await _comes_back(["drone", "mist_cell"], 0.5)
	t.check(near(carried * 100.0, 100.0 * (1.0 + num("water_carriers", "mist") / (Player.MANA_REGEN * t.p.m("mana_regen"))), 0.05), "Water Carriers (%.2f)" % carried)
	var waited := await _comes_back(["static", "capacitor"], 0.5, func(it: MagitechRig) -> void: it.charge = 5.0)
	t.check(near(waited * 100.0, 100.0 * num("dynamo", "times"), 0.1), "Dynamo (%.2f)" % waited)
	var firing := await _comes_back(["static", "capacitor"], 0.5)
	t.check(near(firing * 100.0, 100.0, 0.1), "and not before (%.2f)" % firing)
	r = rig(["ember", "mist_cell"])
	r.burning = 2
	t.check(near(r.spring(t.p) * 10.0, Player.MANA_REGEN * t.p.m("mana_regen") * 2.0 * q("boiler", "per") * 10.0, 0.01), "Boiler, with two burning")
	r.burning = 50
	t.check(near(r.spring(t.p) * 10.0, Player.MANA_REGEN * t.p.m("mana_regen") * q("boiler", "most") * 10.0, 0.01), "and its most")
	r = rig(["spring_heels", "mist_cell"])
	var stood := r.spring(t.p)
	t.p.velocity = Vector3(4.0, 0.0, 0.0)
	t.check(stood == 0.0 and near(r.spring(t.p) * 10.0, Player.MANA_REGEN * t.p.m("mana_regen") * q("windmill", "fast") * 10.0, 0.01), "Windmill")
	t.p.velocity = Vector3.ZERO


# --- The second box of parts (DEC-042)

func ticks(n: int) -> void:
	for i in n: await t.frames(1)


func _more_shapes() -> void:
	rig(["hop"])
	var by := foe(6.5, 1.4)
	t.p.pitch = -0.2
	t.p.head.rotation.x = -0.2
	attack()
	await settle()
	t._face_ahead()
	t.check(lost(by) > base("spark_pistol") * 0.28, "Skipping Stone bursts where it touches the ground (%.1f)" % lost(by))
	t.check(near(await one(["stutter"]), P * (1.0 - q("stutter", "less")) * 3.0, 0.05), "Stutter Coil: three times, each weaker")
	rig(["fuse"])
	var z := foe(6.0)
	by = foe(6.0, 1.6)
	attack()
	await settle()
	t.check(near(lost(z), P) and lost(by) == 0.0, "Slow Fuse: nothing yet")
	await ticks(280)
	t.check(near(lost(by), P * q("fuse", "share")), "and a second later it bursts (%.1f)" % lost(by))
	rig(["light_mine"])
	t.p.pitch = -0.5
	t.p.head.rotation.x = -0.5
	attack()
	await settle()
	t._face_ahead()
	t.check(t.w.spark_field().mines.size() == 1, "Light Mine: a spark that hits nobody leaves one")
	z = foe(3.0)
	z.global_position = t.w.spark_field().mines[0]["at"]
	await ticks(260)
	t.check(near(lost(z), 30.0) and t.w.spark_field().mines.is_empty(), "and it goes off once (%.1f)" % lost(z))
	rig(["firework"])
	attack(7)
	t.w.spark_field().sparks.clear()
	attack()
	t.check(t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.p == t.p).size() == 11, "Firework: ten more on the eighth")
	t.check(near(await one(["far_sight"], 6.0), P) and near(await one(["far_sight"], 14.0), P * (1.0 + q("far_sight", "dmg"))), "Far Sight, from 12 m")
	t.check(near(await one(["point_blank"], 9.0), P) and near(await one(["point_blank"], 3.0), P * (1.0 + q("point_blank", "dmg"))), "Point Blank, to 5 m")
	rig(["opening_note"])
	z = foe(5.0)
	attack()
	await settle()
	attack()
	await settle()
	t.check(near(lost(z), P * (1.0 + q("opening_note", "dmg")) + P), "Opening Note: the first hit only (%.1f)" % lost(z))
	rig(["dice"])
	var rolls: Array = []
	for i in 60:
		attack()
		rolls.append(t.w.spark_field().sparks.back().dmg / P)
		t.w.spark_field().sparks.clear()
	t.check(rolls.min() >= 0.6 and rolls.max() <= 2.1 and rolls.max() - rolls.min() > 0.7, "Loaded Die rolls from %.2f to %.2f" % [rolls.min(), rolls.max()])
	rig(["dice", "bad_penny"])
	rolls.clear()
	for i in 60:
		attack()
		if not t.w.spark_field().sparks.is_empty(): rolls.append(t.w.spark_field().sparks.back().dmg / P)
		t.w.spark_field().sparks.clear()
	t.check(rolls.size() > 12 and rolls.size() < 48 and rolls.min() >= q("high_roller", "least") * num("bad_penny", "times") - 0.01, "Bad Penny fizzles half the time, and a High Roller never rolls low (%d of 60)" % rolls.size())
	rig(["hook"])
	t.check(t.p.rig.knock < 0.0 and near(t.p.rig.dmg, P * 1.15), "Hook Line pulls")
	rig(["prism"])
	var kinds := {}
	for i in 40:
		attack()
		kinds[t.w.spark_field().sparks.back().whim[0]] = true
		t.w.spark_field().sparks.clear()
	t.check(kinds.size() == 4, "Fickle Prism: four elements")
	rig(["prism", "jack"])
	attack()
	t.check(t.w.spark_field().sparks.back().whim.size() == 2, "Chameleon: two at once")


func _more_elements() -> void:
	rig(["ember", "flare"])
	var z := foe(5.0)
	var by := foe(5.0, 1.6)
	attack()
	await settle()
	attack()
	await settle()
	t.check(near(lost(by), 16.0) or lost(by) > 16.0, "Flare reaches the next (%.1f)" % lost(by))
	rig(["ember", "kindling"])
	z = foe(5.0)
	attack()
	await settle()
	await ticks(80)
	t.check(t.p.rig.burning >= 1 and near(t.p.rig.scale_now(t.p), 1.0 + 0.06 * t.p.rig.burning), "Kindling counts what burns (%d)" % t.p.rig.burning)
	rig(["dragon_breath"])
	z = foe(4.0)
	by = foe(-4.0)
	attack(6)
	t.check(lost(z) >= 34.0 and z.burn_time > 0.0 and lost(by) == 0.0, "Dragon's Breath: ahead, not behind (%.1f)" % lost(z))
	await settle()
	var r := rig(["forge_heat"])
	for i in 40:
		attack()
		await ticks(8)
	t.check(r.heat > 0.1, "Forge Heat builds (%.2f)" % r.heat)
	await ticks(700)
	t.check(r.heat == 0.0, "and cools")
	r = rig(["hot_soles", "thunder_boots"])
	await ticks(30)
	var fires := (t.w._puddle_life as Array).filter(func(l: float) -> bool: return l > 0.0).size()
	r.walked = 1.89
	t.p.velocity = Vector3(5, 0, 0)
	MagitechianKit._tick_parts(t.p, r, 0.05)
	t.check((t.w._puddle_life as Array).filter(func(l: float) -> bool: return l > 0.0).size() > fires, "Hot Soles leave fire")
	var ember: int = (t.w._next_puddle + World.PATCHES - 1) % World.PATCHES
	t.check(t.w._puddle_size[ember] == MagitechianKit.EMBER_SIZE and (t.w._puddles[ember].get_child(0) as Node3D).scale.y < 0.3, "embers, not a wall of flame")
	t.p.velocity = Vector3.ZERO
	z = foe(2.5)
	r.aloft = 0.6
	MagitechianKit._tick_parts(t.p, r, 0.01)
	t.check(near(lost(z), 25.0) and r.marked(z.get_instance_id(), "stunned"), "Thunder Boots land (%.1f)" % lost(z))
	r = rig(["winter"])
	z = foe(5.0)
	r.clocks["winter"] = 0.01
	await ticks(6)
	t.check(z._slow > 0.0, "Winter's Breath slows")
	rig(["rime", "brittle"])
	z = foe(5.0)
	attack()
	await settle()
	attack()
	var shards := 0
	for i in 200:
		await t.frames(1)
		shards = maxi(shards, t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.gen == 2).size())
	t.check(shards == 2, "Brittle: two splinters (%d)" % shards)
	rig(["rime", "numb"])
	z = foe(5.0)
	attack()
	await settle()
	attack(3)
	await settle()
	t.check(z._frozen <= 0.0, "")
	attack()
	for i in 200:
		await t.frames(1)
		if z._frozen > 0.0: break
	t.check(z._frozen > 0.0, "Numbing Cold freezes on the fourth hit of a slowed enemy")
	r = rig(["snow_globe"])
	z = foe(2.5)
	await ticks(400)
	t.check(r.globe and z._slow > 0.0 and near(r.hurt_scale(t.p, z) * 100.0, 65.0), "Snow Globe closes")
	rig(["ball_lightning"])
	z = foe(6.0, 2.5)
	attack(6)
	for i in 500:
		await t.frames(1)
		if lost(z) >= 23.0: break
	t.check(lost(z) >= 23.0, "Ball Lightning strikes as it goes (%.1f)" % lost(z))
	rig(["late_thunder"])
	z = foe(6.0)
	attack()
	await settle()
	await ticks(240)
	t.check(near(lost(z), P * (1.0 + q("late_thunder", "share"))), "Late Thunder (%.1f)" % lost(z))
	rig(["short_circuit"])
	z = foe(5.0)
	await ticks(2)
	MagitechianKit.daze(t.p, z, 5.0)
	attack()
	await settle()
	t.check(near(lost(z), P * (1.0 + q("short_circuit", "dmg"))), "Short Circuit (%.1f)" % lost(z))
	rig(["venom", "contagion", "leech"])
	t.p.hp = 50.0
	z = foe(5.0, 0.0, 10.0)
	by = foe(6.0, 3.0)
	attack()
	await settle()
	t.check(by.poison_left > 0.0 and t.p.hp >= 54.0 and t.p.hp < 56.0, "Contagion passes it on, and Leech Bloom heals (%.1f)" % t.p.hp)
	rig(["venom", "virulence"])
	z = foe(5.0)
	attack()
	await settle()
	t.check(near(z._poison_dps, num("venom", "dps") * (1.0 + q("virulence", "more"))) and z.poison_left > 4.5, "Virulence (%.1f a second)" % z._poison_dps)
	rig(["venom", "spores"])
	z = foe(5.0)
	by = foe(9.0, 4.0)
	attack()
	await settle()
	attack()
	await settle(1500)
	t.check(lost(by) >= P * 0.3 - 0.2, "Spore Burst hunts another (%.1f)" % lost(by))


func _more_parts() -> void:
	rig(["trapdoor"])
	var z := foe(21.0, 6.0)
	attack()
	await settle(1500)
	t.check(lost(z) >= base("spark_pistol") - 0.5, "Trapdoor: a miss comes out above somebody (%.1f)" % lost(z))
	rig(["doom"])
	z = foe(5.0)
	attack(3)
	await settle()
	await ticks(800)
	t.check(near(lost(z), P * 3.0 * (1.0 + q("doom", "share"))), "Doom Clock (%.1f)" % lost(z))
	var r := rig(["soul_jar"])
	r.souls_kept = 5
	z = foe(9.0)
	MagitechianKit.cast(t.p)
	t.check(r.souls_kept == 0, "")
	await settle(1500)
	t.check(lost(z) >= 28.0 * 5.0 - 1.0, "Soul Jar: five souls find it (%.1f)" % lost(z))
	r = rig(["wisps"])
	for i in 2:
		z = foe(4.0, 0.0, 5.0)
		attack()
		for k in 200:
			await t.frames(1)
			if not z.is_alive(): break
	t.check(t.w.spark_field().wisps_of(t.p).size() >= 1, "a wisp for a kill")
	z = foe(8.0, -4.0)
	attack()
	for i in 900:
		await t.frames(1)
		if lost(z) > 0.0: break
	t.check(near(lost(z), 22.0), "and it goes after the next (%.1f)" % lost(z))
	r = rig(["stolen_second"])
	r.kills = 11
	var by := foe(7.0, 3.0)
	z = foe(4.0, 0.0, 5.0)
	attack()
	await settle()
	t.check(by._frozen > 0.0, "Stolen Second on the twelfth kill")
	r = rig(["half_here"])
	z = foe(2.0)
	var got := 0
	for i in 10:
		t.p.hp = 100.0
		t.p.guard_left = 0.0
		t.p.hurt(5.0, z.position, z)
		if t.p.hp < 100.0: got += 1
	t.check(got == 8, "Half Here: two blows in ten go through (%d landed)" % got)
	r = rig(["guardian"])
	t.p.hurt(20.0, z.position, z)
	t.check(t.p.hp == t.p.max_hp() and near(r.disc_rest, 10.0), "Guardian Disc stops one")
	t.p.hurt(20.0, z.position, z)
	t.check(t.p.hp < t.p.max_hp(), "and then rests")
	r = rig(["bombardier", "mender", "mines"])
	await ticks(30)
	t.p.hp = 50.0
	z = foe(6.0)
	for what: String in ["bomb", "mend", "mine"]: r.clocks[what] = 0.01
	await ticks(4)
	t.check(near(lost(z), 40.0) and near(t.p.hp, 54.0) and t.w.spark_field().mines.size() == 1 and MagitechianKit.seen_drones(r) == 2, "Bombardier, Mender Moth and Clockwork Mines (%.1f, %.1f)" % [lost(z), t.p.hp])
	t.check(near(rig(["master_key", "drone"]).helper_dmg, 1.5), "Master Key")
	rig(["loose_blade"])
	attack(4)
	t.check(t.w.spark_field().sparks.any(func(s: SparkField.Spark) -> bool: return s.disc and near(s.dmg, base("spark_pistol") * 0.8)), "Loose Blade")
	r = rig(["red_mist"])
	z = foe(2.0)
	t.p.hurt(3.0, z.position, z)
	t.check(near(r.scale_now(t.p), 1.12), "Red Mist rises")
	r.fury_left = 0.01
	await ticks(4)
	t.check(near(r.scale_now(t.p), 1.0), "and fades")
	r = rig(["short_count", "thirteenth", "deep_freeze"])
	t.check(r.great_every() == 12 and r.freeze_every() == 4, "Short Count")
	r = rig(["full_heart", "compound", "jack"])
	t.check(near(r.scale_now(t.p), 1.0 + 0.35 + 0.09 + 0.06 * r.families(), 0.001), "Full Heart, Compound Interest and Jack of All Trades add up (%.3f)" % r.scale_now(t.p))
	rig(["red_thirst"])
	t.p.hp = 50.0
	z = foe(3.0, 0.0, 5.0)
	attack()
	await settle()
	t.check(near(t.p.hp, 53.0), "Red Thirst")


func _curses() -> void:
	var r := rig(["cracked_core"])
	var z := foe(2.0)
	t.p._cooldown = 0.0
	t.p.hurt(3.0, z.position, z)
	t.check(near(r.dmg, P * (1.0 + q("cracked_core", "dmg"))) and t.p._cooldown > 0.9, "Cracked Core jams")
	var speed: float = rig([]).v("leaden", "slow") * 0.0 + float(t.p.m("speed"))
	rig(["leaden"])
	t.check(near(t.p.m("damage_taken") * 100.0, 65.0) and near((speed - float(t.p.m("speed"))) * 100.0, 15.0), "Leaden Heart")
	r = rig(["open_wound"])
	t.check(near(r.hurt_scale(t.p, null) * 100.0, 125.0) and near(r.rate, 1.45), "Open Wound")
	r = rig(["pact"])
	t.check(r.count == 2 and near(t.p.max_hp(), 60.0), "Black Pact")
	r = rig(["hungry"])
	r.hunger = 2.99
	await ticks(6)
	t.check(near(t.p.hp, 98.0), "the Hungry Rune feeds (%.1f)" % t.p.hp)
	rig(["blindfold"])
	var wide := 0.0
	for i in 30:
		attack()
		wide = maxf(wide, absf(rad_to_deg(Vector2(t.w.spark_field().sparks.back().vel.z, t.w.spark_field().sparks.back().vel.x).angle_to(Vector2(-1, 0)))))
		t.w.spark_field().sparks.clear()
	t.check(wide > 3.0 and wide <= 8.5, "Blindfold: up to 8 degrees off (%.1f)" % wide)
	# Hexed: everything but the price.
	r = rig(["pact", "leaden", "open_wound", "cracked_core"], "spark_pistol", "hexed")
	t.p._cooldown = 0.0
	t.p.guard_left = 0.0
	t.p.hurt(3.0, z.position, z)
	t.check(near(t.p.max_hp(), 70.0) and near(t.p.m("speed"), speed) and near(r.hurt_scale(t.p, null), 1.0) and t.p._cooldown == 0.0 and r.count == 2 + int(num("signed_in_blood", "more")), "Hexed pays none of it")


func _attunements() -> void:
	for f: String in Magitech.FORMS:
		var tag: String = Magitech.FORMS[f]["tag"]
		var four: Array = Magitech.CARDS.keys().filter(func(c: String) -> bool: return Magitech.CARDS[c]["tag"] == tag).slice(0, Magitech.ATTUNE)
		t.check(rig(four).attuned(f) and not rig(four.slice(1)).attuned(f), "%s, with %d of its family" % [Magitech.title(f), Magitech.ATTUNE])
	var r := rig(["plating", "second_heart", "spring_heels", "red_thirst"])
	t.check(near(t.p.max_hp(), 175.0) and near(r.hurt_scale(t.p, null) * 100.0, 85.0), "a Titan's body (%.0f)" % t.p.max_hp())
	MagitechianKit.unfit(t.p, "second_heart")
	t.check(near(t.p.max_hp(), 100.0) and not r.attuned("form_body") and r.deck.has("second_heart"), "and not without its fourth (%.0f)" % t.p.max_hp())
	r = rig(["arc", "conductor", "static", "rod"])
	var z := foe(8.0, 3.0)
	r.clocks["thunder"] = 0.01
	await ticks(4)
	t.check(near(lost(z), 40.0), "a Thunderhead strikes (%.1f)" % lost(z))
	r = rig(["ember", "scorch", "pyre", "kindling"])
	z = foe(2.0)
	r.clocks["flame"] = 0.01
	await ticks(4)
	t.check(z.burn_time > 0.0, "a Living Flame lights what is near")
	r = rig(["rime", "deep_freeze", "icebreaker", "winter"])
	MagitechianKit.chill(t.p, z, 5.0)
	t.check(near(r.hurt_scale(t.p, z) * 100.0, 60.0), "the Heart of Winter")
	rig(["siphon", "harvest", "wisps", "soul_jar"])
	t.p.guard_left = 0.0
	MagitechianKit.cast(t.p)
	t.check(t.p.guard_left >= 1.4, "Between Worlds")
	t.check(Game.workshop.forms.size() == Magitech.FORMS.size() and Game.workshop.feats.has("attune_all") and Game.workshop.owns("die"), "every attunement reached opens the Die of Fates")
	t.check(FitPanel.hint_of("pyre", ["ember", "scorch", "kindling"]).contains("Living Flame"), "and the fourth of a family says so")


## The upgrades the other classes give, bought with the points earned playing them (DEC-054).
func _legacies() -> void:
	var b := MagitechBench.new()
	for cls: String in ClassDefs.ALL:
		var gives := Magitech.legacies_of(cls)
		if gives.size() != (0 if cls == Magitech.ID or ClassDefs.ALL[cls].get("disabled", false) else 3):
			t.check(false, "%s has three upgrades of its own to give (%d)" % [cls, gives.size()])
	t.check(b.pay("monk", 600.0, 100, true) == 10 + 10 + Magitech.WIN_POINTS and b.points == 0 and b.purse("open_palm") == 35 and b.purse("ruin") == 0, "a night as a Monk earns Monk points, and no others")
	t.check(not b.buy("open_palm"), "not enough yet")
	b.pay("monk", 600.0, 300, true)
	b.points = 500
	t.check(b.purse("open_palm") == 90 and not b.buy("ruin") and b.buy("open_palm") and b.owns("open_palm") and b.points == 500 and b.purse("open_palm") == 90 - Magitech.LEGACY_COST[3], "its upgrade is bought with them, and only with them")
	b.pay("monk", 600.0, 900, true)
	t.check(b.wanted("monk").size() == 2 and b.buy("inner_peace") and b.buy("pressure_points"), "and the other two the same way")
	t.check(b.pay("monk", 600.0, 100, true) == 0, "a class with nothing left to buy earns no more")
	var again := MagitechBench.new()
	b.pay("ranger", 600.0, 0, false)
	again.from_save(b.to_save())
	t.check(again.purse("arrow_rain") == 10 and again.owns("open_palm"), "and all of it is kept")
	# Infantry.
	var r := rig(["hold_the_line"])
	var z := foe(4.0)
	foe(3.0, 3.0)
	await ticks(20)
	t.check(r.crowd == 2 and near(r.scale_now(t.p), 1.16), "Hold the Line: 8%% for each of two (%.2f)" % r.scale_now(t.p))
	# Ranger.
	r = rig(["arrow_rain"])
	r.attacks = 4
	z = foe(10.0)
	attack()
	await settle()
	t.check(near(lost(z), P + 4 * 18.0, 0.06), "Arrows of the Wood: four more find it (%.1f)" % lost(z))
	# Heavy Infantry.
	r = rig(["shield_wall"])
	z = foe(2.0)
	t.p.guard_left = 0.0
	t.check(near(r.hurt_scale(t.p, z), 0.65), "Wall of Iron: a blow from in front")
	var hidden := foe(-2.0)
	t.check(near(r.hurt_scale(t.p, hidden), 1.0), "and not one from behind")
	t.p.hurt(3.0, z.position, z)
	t.check(near(lost(z), 20.0), "who struck pays for it (%.1f)" % lost(z))
	# Chivalry.
	r = rig(["cavalry_charge"])
	r.ridden = 9.0
	t.check(near(await _next_hit(), P * (1.0 + q("cavalry_charge", "dmg"))) and r.ridden == 0.0, "a Cavalry Charge")
	# Magician.
	r = rig(["spellbook"], "spark_pistol", "steady", "overload")
	z = foe(8.0)
	MagitechianKit.cast(t.p)
	t.check(near(lost(z), 50.0), "an Open Spellbook (%.1f)" % lost(z))
	# Revenant.
	r = rig(["not_done"])
	z = foe(3.0, 0.0, 5.0)
	t.p.guard_left = 0.0
	t.p.hurt(5000.0, z.position, z)
	t.check(not t.p.dead and r.last_breath > 3.5, "Not Done Yet: seconds to kill something in")
	await ticks(3)
	t.w.damage_zombie(z, 50.0, Vector3.ZERO, 0.0, z.centre(), false)
	MagitechianKit.on_kill(t.p, z)
	t.check(r.last_breath == 0.0 and near(t.p.hp, t.p.max_hp() * 0.35, 0.05), "and it lives (%.0f)" % t.p.hp)
	t.p.guard_left = 0.0
	t.check(not MagitechianKit._last_breath(t.p), "but not twice in a minute and a half")
	t.p.hp = t.p.max_hp()
	# Monk.
	r = rig(["open_palm"])
	r.attacks = 5
	var beside := foe(0.0, 3.0)
	attack()
	await settle()
	t.check(near(lost(beside), 35.0), "an Open Palm (%.1f)" % lost(beside))
	# Adept.
	r = rig(["three_stances"])
	t.check(near(r.pace(t.p), 1.4) and r.stance() == MagitechRig.Stance.WIND, "Wind")
	r.attacks = 8
	t.check(near(r.hurt_scale(t.p, null), 0.6) and near(r.pace(t.p), 1.0), "Stone")
	r.attacks = 16
	t.check(near(r.scale_now(t.p), 1.45), "Flame")
	r.attacks = 24
	t.check(r.stance() == MagitechRig.Stance.WIND, "and round again")
	# Plague Doctor.
	r = rig(["miasma"])
	z = foe(4.0)
	r.clocks["miasma"] = 0.01
	await ticks(4)
	t.check(z.poison_left > 0.0 and r.marked(z.get_instance_id(), "venom"), "Miasma")
	# Artificer.
	r = rig(["powder_charge"])
	r.kills = 3
	z = foe(6.0)
	var close := foe(6.0, 2.0)
	MagitechianKit.on_kill(t.p, z)
	t.check(near(lost(close), 60.0), "a Powder Charge (%.1f)" % lost(close))
	# Bandit.
	r = rig(["in_the_back"])
	z = foe(6.0)
	z.rotation.y = atan2(t.p.global_position.x - z.position.x, t.p.global_position.z - z.position.z)
	t.check(near(1.0 + r.more_against(t.p, z), 1.0), "Knife in the Dark: not to its face")
	z.rotation.y += PI
	t.check(near(1.0 + r.more_against(t.p, z), 1.75), "but in its back")
	# Cartographer.
	r = rig(["marked_map"])
	foe(5.0, 1.0, 100.0)
	z = foe(8.0, 0.0, 20000.0)
	r.clocks["map"] = 0.01
	await ticks(4)
	t.check(near(z._mark_mult, 1.4) and z._mark_time > 5.0, "X marks the strongest")
	z._mark_time = 0.0
	# Tidecaller.
	r = rig(["rising_tide"])
	r.tide = 13
	z = foe(5.0)
	attack()
	await settle()
	t.check(near(lost(z), 57.0, 0.05) and r.marked(z.get_instance_id(), "slow"), "a Rising Tide (%.1f)" % lost(z))
	# Ascendant.
	r = rig(["ruin"])
	z = foe(6.0)
	for i in 6:
		attack()
		await settle()
	t.check(near(lost(z), P * 6 + 55.0, 0.05), "the sixth spark breaks it open (%.1f)" % lost(z))
	# Commander.
	r = rig(["covering_fire"], "spark_pistol", "steady", "overload")
	z = foe(14.0)
	MagitechianKit.cast(t.p)
	await ticks(90)
	t.check(lost(z) >= 45.0, "Covering Fire falls (%.1f)" % lost(z))
	r = rig(["hold_the_line", "arrow_rain", "shield_wall", "ruin"])
	t.check(near(r.scale_now(t.p), 1.12) and near(r.pace(t.p), 1.12) and near(r.hurt_scale(t.p, null), 0.88), "Every Road Walked")


## What the next attack does, without setting the machine up again.
func _next_hit() -> float:
	var z := foe(6.0)
	attack()
	await settle()
	return lost(z)


func _more_kits() -> void:
	var r := rig([], "spark_pistol", "steady", "rewind")
	r.trail = [[0.0, t.p.global_position + Vector3(3, 0, 0), 90.0]]
	var from: Vector3 = t.p.global_position
	t.p.hp = 40.0
	MagitechianKit.cast(t.p)
	t.check(near(t.p.global_position.distance_to(from), 3.0) and near(t.p.hp, 90.0), "Rewind")
	t.p.global_position = from
	rig([], "spark_pistol", "steady", "star_rain")
	var z := foe(8.0)
	t.p.pitch = -0.2
	t.p.head.rotation.x = -0.2
	MagitechianKit.cast(t.p)
	for i in 800: await t.frames(1)
	t._face_ahead()
	t.check(lost(z) >= 34.0, "Star Rain (%.1f)" % lost(z))
	r = rig(["plating", "second_heart"], "spark_pistol", "steady", "die")
	MagitechianKit.cast(t.p)
	t.check(r.cards.size() == 2 and not r.has("second_heart") and r.deck.has("second_heart"), "the Die of Fates changes the newest (%s)" % r.cards.back())
	Game.workshop.style = "tinker"
	t.pawn(Magitech.ID)
	t.check(t.p.rig.cards.size() == 3 and t.p.rig.deal().size() == 2, "a Tinkerer begins with three, and chooses from two")
	rig([], "spark_pistol", "conduit")
	var d: Dictionary = t.p.art_def()
	t.check(d["cost"] == 0.0 and near(d["cd"], 5.0), "a Conduit's ability is free, and ready in half the time")
	attack()
	t.check(near(t.w.spark_field().sparks[0].dmg, P * 0.7), "for 30% off its weapon")
	rig([], "storm_harp")
	z = foe(5.0)
	var others := [foe(6.0, 2.4), foe(6.0, -2.4)]
	attack()
	await settle()
	t.check(others.all(func(o: Zombie) -> bool: return lost(o) > 0.0), "the Storm Harp leaps to two by itself")
	# An enemy that died while something drew it leaves its body to the next one, which nothing draws (LL-154).
	z = foe(6.0)
	z.pull_to(t.p.global_position)
	z._drift = Vector3.FORWARD * 5.0
	z._drift_left = 0.35
	var rises := z.position
	z.spawn("normal", rises)
	z._stun = 9999.0
	await ticks(20)
	t.check(z.position.distance_to(rises) < 0.1, "a body used again is not drawn to where the last one was pulled (%.1f m)" % z.position.distance_to(rises))
	rig([], "star_mortar")
	z = foe(4.0)
	others = [foe(4.0, 2.0)]
	attack()
	await settle()
	t.check(near(lost(others[0]), float(Magitech.FRAMES["star_mortar"]["v"]["dmg"]) * float(Magitech.FRAMES["star_mortar"]["v"]["share"]) * 0.01, 0.05), "the Star Mortar bursts (%.1f; what it struck %.1f at %s, its neighbour alive %s at %s, moving %s)" % [lost(others[0]), lost(z), z.position, others[0].is_alive(), others[0].position, others[0].velocity])


## One attack of a weapon that has become something else, on one enemy.
func _as(evo: String, ahead := 5.0, hp := 10000.0) -> Zombie:
	var r := rig([], Magitech.EVOLUTIONS[evo]["of"])
	r.evo = evo
	r.tune()
	return foe(ahead, 0.0, hp)


## What a weapon may become (DEC-065): two ways each, at one level, once; and each does what it says.
func _evolutions() -> void:
	for frame: String in Magitech.FRAMES:
		var two := Magitech.evolutions_of(frame)
		t.check(two.size() == 2 and Magitech.great_of(frame) != "", "the %s may become %s, and has %s" % [Magitech.title(frame), " or ".join(two.map(func(e: String) -> String: return Magitech.title(e))), Magitech.title(Magitech.great_of(frame))])
		for evo: String in two:
			var made := MagitechForms.meshes(evo)
			t.check(made.all(func(m: Mesh) -> bool: return m.get_surface_count() > 0) and MagitechRig.new().v(evo, Magitech.EVOLUTIONS[evo]["v"].keys()[0]) > 0.0, "%s is drawn" % Magitech.title(evo))
	var r := rig([])
	t.p.level = Magitech.EVOLVES - 1
	t.check(not r.may_evolve(t.p) and not t.p.choose_evolution("twin_sparks"), "not before level %d" % Magitech.EVOLVES)
	t.p.level = Magitech.EVOLVES
	t.p.points = 0
	t.check(r.may_evolve(t.p) and t.p.waiting() == 1 and not t.p.choose_evolution("comet"), "then it waits to be chosen, and only its own two")
	t.check(t.p.choose_evolution("twin_sparks") and r.evo == "twin_sparks" and t.p.waiting() == 0 and not t.p.choose_evolution("star_rifle"), "one, and once")
	t.check(near(r.rate, 1.0 + q("twin_sparks", "fast"), 0.001) and near(r.dmg, P * (1.0 - q("twin_sparks", "less")), 0.001), "Twin Sparks")
	MagitechianKit.fit(t.p, "slug")
	t.check(near(r.dmg, P * (1.0 - q("twin_sparks", "less")) * (1.0 + q("slug", "dmg")), 0.001) and r.evo == "twin_sparks", "and upgrades come over it")
	var z := _as("star_rifle")
	var behind: Array[Zombie] = [foe(7.0), foe(9.0), foe(11.0)]
	attack()
	await settle()
	t.check(near(lost(z), P * (1.0 + q("star_rifle", "dmg"))) and lost(behind[1]) > 0.0 and lost(behind[2]) == 0.0 and t.p.rig.reach == num("star_rifle", "reach"), "Star Rifle, through three (%.1f)" % lost(z))
	z = _as("titan_fist", 3.0)
	z._stun = 0.0
	attack()
	await settle()
	t.check(near(lost(z), base("thunder_gauntlet") * 3.0 * q("titan_fist", "share")), "Titan Fist (%.1f)" % lost(z))
	r = of_parts(["titan_fist", "fork", "fan", "pact"])
	t.check(r.count == 1 and near(r.dmg, base("thunder_gauntlet") * (3.0 + q("pact", "share") + q("fork", "share") + 2.0 * q("fan", "share")) * q("titan_fist", "share")), "and every spark an upgrade gives goes into it (%.1f)" % r.dmg)
	z = _as("hundred_hands", 3.0)
	t.p.hp = 50.0
	attack()
	await settle()
	t.check(near(t.p.hp, 50.0 + num("hundred_hands", "heal"), 0.02), "Hundred Hands heals once an attack (%.1f)" % t.p.hp)
	z = _as("skybreaker")
	behind = [foe(7.0), foe(9.0)]
	attack()
	await settle()
	var first := base("coil_lance") * (1.0 + q("skybreaker", "dmg"))
	t.check(near(lost(z), first) and near(lost(behind[1]), first * (1.0 + 2.0 * q("skybreaker", "per"))), "Skybreaker grows (%.1f, %.1f)" % [lost(z), lost(behind[1])])
	z = _as("star_nail")
	attack()
	await settle()
	t.check(near(z._mark_mult, 1.0 + q("star_nail", "more"), 0.001), "Star Nail marks what it nails")
	z = _as("dragon_horn")
	attack()
	await settle()
	t.check(z.burn_time > 0.0 and t.p.rig.count == 6 + int(num("dragon_horn", "more")), "Dragon Horn burns")
	r = rig([], "scatter_horn")
	r.evo = "long_horn"
	r.tune()
	t.check(r.reach == num("long_horn", "reach") and near(r.dmg, base("scatter_horn") * (1.0 + q("long_horn", "dmg")), 0.001) and r.spread < 3.0, "Long Horn")
	z = _as("twin_discs")
	attack()
	t.check(t.w.spark_field().sparks.size() == 2, "Twin Discs")
	z = _as("moon_disc", 7.0)
	attack()
	await settle(900)
	var cut := 14.0
	var hung := cut * q("moon_disc", "share") * num("moon_disc", "secs") * num("moon_disc", "n")
	t.check(lost(z) > cut + hung * 0.7 and lost(z) < cut * 2.0 + hung * 1.3, "Moon Disc hangs and cuts (%.1f)" % lost(z))
	z = _as("prism_lens")
	attack()
	t.check(t.w.spark_field().sparks.size() == 3 and near(t.p.rig.dmg, base("burning_lens") * q("prism_lens", "share"), 0.001), "Prism Lens")
	z = _as("sun_glass")
	for i in 3:
		attack()
		await settle()
	t.check(near(lost(z), base("burning_lens") * (3.0 + 3.0 * q("sun_glass", "per")), 0.02), "Sun Glass warms to one enemy (%.1f)" % lost(z))
	z = _as("cluster_mortar", 6.0)
	attack()
	await settle()
	await t.frames(40)
	t.check(lost(z) > base("star_mortar") * (1.0 + q("cluster_mortar", "share")), "Cluster Mortar (%.1f)" % lost(z))
	z = _as("comet", 8.0)
	var by := foe(8.0, num("comet", "r") - 0.6)
	attack()
	await settle()
	t.check(near(lost(by), base("star_mortar") * q("comet", "share"), 0.05) and t.p.rig.lob == 0.0, "Comet bursts wide (%.1f)" % lost(by))
	r = rig([], "mist_pipe")
	r.evo = "swarm_pipe"
	r.tune()
	t.check(r.count == 3 + int(num("swarm_pipe", "more")) and near(r.speed, 16.0, 0.001), "Swarm Pipe")
	z = _as("great_pipe", 4.0)
	by = foe(4.0, 1.6)
	attack()
	await settle(900)
	var whole := base("mist_pipe") * 3.0
	t.check(lost(z) >= whole and near(lost(by), whole * q("great_pipe", "share"), 0.05), "Great Pipe (%.1f, %.1f)" % [lost(z), lost(by)])
	z = _as("grand_harp")
	by = foe(5.0, 2.0)
	attack()
	await settle()
	t.check(near(lost(by), base("storm_harp") * q("grand_harp", "share"), 0.05) and t.p.rig.chain == 2 + int(num("grand_harp", "n")), "Grand Harp (%.1f)" % lost(by))
	z = _as("war_harp")
	attack()
	t.check(t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.arc <= 0.0).size() == 3 and near(t.p.rig.dmg, base("storm_harp") * q("war_harp", "share"), 0.001), "War Harp")


## Fires its big shot, and waits until all of it is over.
func _great(frame: String, cards := []) -> void:
	t.p.path_art_cd_left = 0.0
	t.p.mana = 100.0
	t.p.use_path_art()
	for i in 700:
		await t.frames(1)
		if t.p._cast_kind == "" and t.w.spark_field().greats.going.is_empty() and t.w.spark_field().sparks.is_empty():
			return


## The big shot of each weapon does what it says, costs what it says, and waits as long.
func _greats() -> void:
	for frame: String in Magitech.FRAMES:
		var what := Magitech.great_of(frame)
		rig([], frame)
		var them: Array[Zombie] = [foe(4.0), foe(4.6, 1.2), foe(5.2, -1.2)]
		t.p.path_art_cd_left = 0.0
		t.p.mana = Magitech.GREAT_COST - 1.0
		t.p.use_path_art()
		t.check(t.p._cast_kind == "" and AbilityGate.need(t.p, "path_art") == "Not enough Mist", "%s is not for want of Mist" % Magitech.title(what))
		var before: float = t.p.max_mana()
		await _great(frame)
		var hurt := them.filter(func(z: Zombie) -> bool: return lost(z) > 0.0 or not z.is_alive()).size()
		var sum := 0.0
		for z in them:
			sum += lost(z)
		t.check((hurt == 3 or what == "horizon" and hurt > 0) and sum < 1300.0, "%s strikes %d of three (%.0f in all)" % [Magitech.title(what), hurt, sum])
		t.check(t.p.path_art_cd_left > 0.5 and t.p.path_art_cd_left < Magitech.GREAT_CD and before > 0.0, "and is not ready again at once")
	# As hard as its sparks are made to hit, and with what they carry.
	rig([], "coil_lance")
	var plain := foe(6.0)
	await _great("coil_lance")
	t.check(near(lost(plain), num("horizon", "dmg")), "Horizon does what it says (%.1f)" % lost(plain))
	rig(["glass_lens", "ember"], "coil_lance")
	var harder := foe(6.0)
	await _great("coil_lance")
	t.check(lost(harder) >= num("horizon", "dmg") * (1.0 + q("glass_lens", "dmg")) - 1.0 and t.p.rig.touched.size() > 0, "harder with what makes sparks harder, and it burns (%.1f)" % lost(harder))
	rig([], "storm_harp")
	t.check(AbilityGate.need(t.p, "path_art") == "Nothing in reach", "Crescendo needs somebody")
	var alone := foe(6.0)
	await _great("storm_harp")
	t.check(near(lost(alone), num("crescendo", "dmg") * (3.0 + 3.0 * q("crescendo", "per"))), "and strikes one alone three times (%.1f)" % lost(alone))
	# Seen from another phone: it is played, and strikes nobody.
	rig([])
	var safe := foe(5.0)
	var greats: GreatShots = t.w.spark_field().greats
	for what: String in Magitech.GREATS:
		if what not in ["deadeye", "crescendo"]:
			greats.show_great(what, null, t.p.global_position + Vector3.UP, safe.global_position)
	await t.frames(360)
	t.check(lost(safe) == 0.0 and greats.going.is_empty(), "another phone's are only seen")


func _a_full_deck() -> void:
	var b := MagitechBench.new()
	for c: String in Magitech.CARDS: b.owned[c] = true
	for c: String in Magitech.CARDS:
		if b.deck.size() < Magitech.DECK_MAX and not b.deck.has(c): b.swap(c)
	var spare: Array = Magitech.CARDS.keys().filter(func(c: String) -> bool: return not b.deck.has(c))
	t.check(b.deck.size() == Magitech.DECK_MAX and not b.swap(spare[0]) and b.deck.size() == Magitech.DECK_MAX, "a deck holds %d and no more" % Magitech.DECK_MAX)
	# A deck from before, when it held more, is cut to what one may hold now.
	var kept := b.to_save()
	kept["deck"] = Magitech.CARDS.keys().slice(0, 24)
	b.from_save(kept)
	t.check(b.deck.size() == Magitech.DECK_MAX, "an older, larger deck is cut to it")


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
	a.set_machine("spark_pistol", "", ["ember", "rime", "drone"], 1, 2)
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
	t.check(shop.find_children("Tile_*", "Button", true, false).size() == Magitech.CARDS.keys().filter(Magitech.shown).size(), "the Deck page has every upgrade")
	shop._act("plating")
	await t.frames(2)
	t.check(Game.workshop.deck.has("plating"), "an upgrade goes into the deck")
	WorkshopPanel.family = "fire"
	shop.show_page()
	t.check(shop.find_children("Tile_*", "Button", true, false).size() == Magitech.CARDS.keys().filter(func(c: String) -> bool: return Magitech.CARDS[c]["tag"] == "fire").size(), "a family on its own")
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
	for found: String in ["sword", "bow", "mace", "greatsword"]:
		t.w.drop_weapon(p.global_position + Vector3(0.4, 0, 0), found)
		p.nearby_weapon = t.w.pickups.filter(func(k: Pickup) -> bool: return k.weapon_id == found).back()
		p.take_nearby_weapon()
		p.give_weapon(found)
		t.check(not p.can_use(found) and p.slots == ["coil_lance", null] and p.weapon_id() == "coil_lance", "a Magitechian leaves a %s where it lies (%s)" % [found, p.slots])
	p.switch_weapon()
	p.drop_current_weapon()
	t.check(p.slots == ["coil_lance", null] and not p.can_use("storm_harp") and not p.can_use_arrows() and ClassDefs.weapon_categories(Magitech.ID) == (["exclusive"] as Array[String]), "it has its own weapon and no other")
	for k: Pickup in t.w.pickups.duplicate():
		t.w.remove_pickup(k)
