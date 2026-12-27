extends "res://tests/magitech_checks.gd"
## The Magitechian's newer upgrades (MagitechDeeds, DEC-075): each does what its text says, by the numbers it says it with.

func run() -> void:
	var kept := Game.workshop
	Game.workshop = MagitechBench.new()
	_never_less()
	_finds()
	await _shapes()
	await _elements_two()
	await _mist_and_machines()
	await _bodies()
	await _curses_two()
	await _from_classes()
	await _with_weapons()
	Game.workshop = kept
	Game.player_class = "infantry"


func lands(z: Zombie) -> float:
	attack()
	await settle()
	return lost(z)


func hurt_by(z: Zombie, much := 10.0) -> void:
	t.p.guard_left = 0.0
	t.p.hurt(much, z.position if z else t.p.global_position + Vector3.FORWARD, z)


## No upgrade that gives more sparks, and nothing a weapon becomes, makes an attack do less than it did (Mario, 27 Dec).
func _never_less() -> void:
	for frame: String in Magitech.FRAMES:
		var r := rig([], frame)
		var whole := r.dmg * r.count
		for card: String in ["fork", "fan", "pact"]:
			r = rig([card], frame)
			var sum: float = r.weights.reduce(func(a: float, b: float) -> float: return a + b, 0.0) * r.dmg
			if sum <= whole:
				t.check(false, "%s with %s hits harder (%.1f, %.1f)" % [frame, card, sum, whole])
		for evo: String in Magitech.evolutions_of(frame):
			var bare := of_parts([evo])
			var arc: float = bare.spread * maxf(0.0, bare.count - 1.0)
			var did: float = bare.dmg * bare.weights.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
			var more := of_parts([evo, "fork", "fan", "pact"])
			var does: float = more.dmg * more.weights.reduce(func(a: float, b: float) -> float: return a + b, 0.0)
			t.check(does > did * 1.12 and more.spread * maxf(0.0, more.count - 1.0) <= maxf(50.0, arc * 1.35), "%s keeps every spark it is given (%.1f to %.1f)" % [Magitech.title(evo), did, does])


## What only comes by winning.
func _finds() -> void:
	var b := MagitechBench.new()
	var all := Magitech.all_found()
	t.check(all.size() >= 15 and all.all(func(c: String) -> bool: return not b.for_points(c) and Magitech.feat_of(c) == "" and Magitech.class_of(c) == ""), "%d upgrades only come by winning" % all.size())
	var got := {}
	for i in all.size():
		var id := b.find(2)
		got[id] = true
		if not b.owns(id):
			t.check(false, "what is found is owned (%s)" % id)
	t.check(got.size() == all.size() and b.hidden().is_empty(), "on Hard every win brings one, and never the same twice")
	b.points = 0
	t.check(b.find(2) == "" and b.points == Magitech.FIND_POINTS and b.windfall, "with none left it pays points")
	b = MagitechBench.new()
	var dry := 0
	var longest := 0
	for i in 26:
		dry = 0 if b.find(0) != "" else dry + 1
		longest = maxi(longest, dry)
		if b.hidden().is_empty(): break
	t.check(longest <= 1, "never two wins in a row without one")
	b.unlucky = 1
	var again := MagitechBench.new()
	again.from_save(b.to_save())
	t.check(again.unlucky == 1 and again.hidden().size() == b.hidden().size(), "and it is kept")


func _shapes() -> void:
	# Second Try.
	var r := rig(["second_try"])
	attack()
	await settle()
	t.check(r.missed, "an attack at nobody is a miss")
	var z := foe(5.0)
	t.check(near(await lands(z), P * (1.0 + q("second_try", "dmg"))) and not r.missed, "Second Try (%.1f)" % lost(z))
	# Chord: two sparks of one attack in the same enemy.
	rig(["chord", "pact"])
	z = foe(5.0)
	var by := foe(5.0, 2.2)
	await lands(z)
	t.check(lost(by) >= P * (1.0 + q("pact", "share")) * q("chord", "share") * 0.7, "Chord reaches the next (%.1f)" % lost(by))
	# Held Breath.
	r = rig(["held_breath"])
	r.still = 0.0
	t.check(near(r.scale_now(t.p), 1.0), "Held Breath: not at once")
	r.still = 2.0
	z = foe(5.0)
	attack()
	t.check(near(t.w.spark_field().sparks[0].vel.length(), r.speed * 2.0), "and then twice as fast")
	await settle()
	t.check(near(lost(z), P * (1.0 + q("held_breath", "dmg"))), "and harder (%.1f)" % lost(z))
	# Overflow.
	rig(["overflow", "slug"], "coil_lance")
	z = foe(5.0, 0.0, 10.0)
	by = foe(5.0, 4.0)
	await lands(z)
	t.check(not z.is_alive() and lost(by) > 20.0, "Overflow goes on to the next (%.1f)" % lost(by))
	# Crankshaft.
	r = rig(["crank"], "scatter_horn")
	t.check(near(r.pace(t.p), 1.0 + minf(num("crank", "most"), 5 * num("crank", "per")) * 0.01, 0.001), "Crankshaft (%.2f)" % r.pace(t.p))
	# Unison.
	r = rig(["unison"], "scatter_horn")
	t.check(r.count == 1 and near(r.dmg, base("scatter_horn") * 6.0 * q("unison", "share"), 0.001), "Unison")
	# Rising Scale.
	r = rig(["scales"])
	r.scale_step = 3
	z = foe(5.0)
	t.check(near(await lands(z), P * (1.0 + 3.0 * q("scales", "per"))), "Rising Scale, three steps up (%.1f)" % lost(z))
	r.scale_step = int(num("scales", "n")) - 1
	attack()
	t.check(r.scale_step == 0 and t.w.spark_field().sparks.size() >= int(num("scales", "k")), "and down again, with a burst")
	await settle()


func _elements_two() -> void:
	# Ashes.
	var r := rig(["ember", "ashes"])
	t.p.mana = 20.0
	t.p.hp = 50.0
	var z := foe(4.0, 0.0, 100.0)
	z.ignite(3.0)
	MagitechianKit.on_kill(t.p, z)
	t.check(near(t.p.mana, 20.0 + num("ashes", "mist")) and near(t.p.hp, 50.0 + num("phoenix_nest", "heal")), "Ashes, and its Phoenix Nest (%.1f, %.1f)" % [t.p.mana, t.p.hp])
	# Backdraft.
	r = rig(["backdraft"])
	z = foe(5.0)
	r.touch(z.get_instance_id(), "burn", t.w.now + 0.1)
	await ticks(40)
	t.check(near(lost(z), num("backdraft", "dmg"), 0.05), "Backdraft (%.1f)" % lost(z))
	# Slow Burn.
	r = rig(["slow_burn"])
	var was: float = t.w.director.elapsed
	t.w.director.elapsed = 305.0
	t.check(near(r.scale_now(t.p), 1.0 + 5.0 * q("slow_burn", "per"), 0.001), "Slow Burn after five minutes")
	t.w.director.elapsed = was
	# Ring of Fire.
	rig(["fire_ring"], "spark_pistol", "steady", "overload")
	z = foe(2.7)
	MagitechianKit.cast(t.p)
	await ticks(40)
	t.check(z.burn_time > 0.0 or lost(z) > 0.0, "Ring of Fire")
	# Icicles.
	r = rig(["icicles"])
	for i in int(num("icicles", "n")):
		r.clocks["icicle"] = 0.01
		await ticks(2)
	t.check(t.w.spark_field().wisps_of(t.p, "icicle").size() == int(num("icicles", "n")) and t.w.spark_field().wisps_of(t.p).is_empty(), "Icicles form")
	z = foe(9.0)
	await lands(z)
	t.check(near(lost(z), P + num("icicles", "n") * num("icicles", "dmg"), 0.06) and r.marked(z.get_instance_id(), "slow"), "and fly, all at once (%.1f)" % lost(z))
	# Rime Armour.
	r = rig(["frost_armour"])
	z = foe(5.0)
	MagitechianKit.freeze(t.p, z, 1.0)
	t.p.hp = t.p.max_hp()
	hurt_by(z)
	t.check(near(t.p.max_hp() - t.p.hp, 10.0 * (1.0 - q("frost_armour", "less")) * t.p.m("damage_taken"), 0.05) and not r.iced, "Rime Armour (%.1f)" % (t.p.max_hp() - t.p.hp))
	# Shatter Point.
	r = rig(["shatter_point"])
	z = foe(5.0)
	await ticks(2)
	MagitechianKit.freeze(t.p, z, 9.0)
	t.check(near(await lands(z), P * num("shatter_point", "times")), "Shatter Point (%.1f)" % lost(z))
	t.check(near(await lands(z), P * (num("shatter_point", "times") + 1.0)), "only the first (%.1f)" % lost(z))
	# Cold Feet.
	r = rig(["cold_feet"])
	z = foe(5.0)
	MagitechianKit.chill(t.p, z, 5.0)
	await ticks(24)
	t.check(near(t.p.m("speed"), 1.0 + q("cold_feet", "per"), 0.001) or t.p.m("speed") > 1.0, "Cold Feet (%.2f)" % t.p.m("speed"))
	# Magnetised, with Magnetar.
	r = rig(["arc", "magnetised"])
	z = foe(5.0)
	var by := foe(5.0, 4.0)
	await lands(z)
	t.check(by._pull_at != Vector3.INF and lost(by) > num("magnetar", "dmg"), "Magnetised (%.1f)" % lost(by))
	# Kite.
	r = rig(["kite"])
	r.flown_left = 1.0
	t.check(near(r.scale_now(t.p), 1.0 + q("kite", "dmg"), 0.001), "Kite")
	# Battery.
	r = rig(["battery"])
	r.leaps = int(num("battery", "n"))
	z = foe(5.0)
	t.check(near(await lands(z), P * num("battery", "times")) and r.leaps == 0, "Battery (%.1f)" % lost(z))
	# Pet Cloud.
	r = rig(["cloud"])
	z = foe(5.0)
	await lands(z)
	var first := lost(z)
	r.clocks["cloud"] = 0.01
	await ticks(3)
	t.check(near(lost(z) - first, num("cloud", "dmg")), "Pet Cloud (%.1f)" % (lost(z) - first))
	# Toadstools.
	r = rig(["toadstools"])
	z = foe(5.0)
	r.touch(z.get_instance_id(), "venom", t.w.now + 9.0)
	MagitechianKit.on_kill(t.p, z)
	t.check(t.w.spark_field().mines.size() == 1 and t.w.spark_field().mines[0].has("toxic"), "a toadstool grows")
	by = foe(5.0, 0.5)
	await ticks(60)
	t.check(lost(by) >= num("toadstools", "dmg") and by.poison_left > 0.0, "and bursts (%.1f)" % lost(by))
	# Antidote.
	r = rig(["antidote"])
	for i in 3:
		z = foe(4.0 + i)
		r.touch(z.get_instance_id(), "venom", t.w.now + 9.0)
	t.p.hp = 40.0
	r.clocks["antidote"] = 0.01
	await ticks(3)
	t.check(near(t.p.hp, 43.0), "Antidote (%.1f)" % t.p.hp)
	# Slow Poison.
	r = rig(["slow_poison"])
	z = foe(5.0, 0.0, 1000.0)
	z.max_hp = 1000.0
	await ticks(2)
	MagitechianKit._sicken(t.p, z, 20.0)
	r.touched[z.get_instance_id()]["sick_since"] = t.w.now - num("slow_poison", "secs")
	await ticks(30)
	t.check(near(lost(z), 10.0 * num("slow_poison", "share"), 0.03), "Slow Poison (%.1f)" % lost(z))
	# Parasite.
	r = rig(["parasite"])
	foe(5.0, 1.0, 100.0)
	z = foe(6.0, 0.0, 20000.0)
	r.clocks["parasite"] = 0.01
	await ticks(3)
	t.check(r.host == z, "a Parasite chooses the strongest")
	MagitechianKit.on_kill(t.p, z)
	t.check(near(r.scale_now(t.p), 1.0 + q("parasite", "dmg"), 0.001) and near(r.gift_left, num("parasite", "secs")), "and pays when it dies")


func _mist_and_machines() -> void:
	var r := rig(["brim", "dregs"])
	t.p.mana = t.p.max_mana()
	t.check(near(r.scale_now(t.p), 1.0 + q("brim", "dmg") + q("half_full", "dmg"), 0.001), "Brimming, and Half Full")
	t.p.mana = 0.0
	t.check(near(r.scale_now(t.p), 1.0 + q("dregs", "most") + q("half_full", "dmg"), 0.001), "Dregs")
	# Borrowed Time.
	r = rig(["borrowed"])
	t.p.hp = t.p.max_hp()
	hurt_by(foe(20.0), 20.0)
	var paid: float = t.p.max_hp() - t.p.hp
	var whole: float = 20.0 * t.p.m("damage_taken")
	t.check(near(paid, whole * (1.0 - q("borrowed", "share")), 0.06) and near(r.owed, whole * q("borrowed", "share"), 0.06), "Borrowed Time (%.1f now, %.1f owed)" % [paid, r.owed])
	r.owed = 9.0
	MagitechianKit.on_kill(t.p, foe(5.0))
	t.check(near(r.owed, 9.0 - num("borrowed", "off")), "a kill strikes some of it off")
	t.p.hp = 1.0
	r.owed = 50.0
	r.owed_pace = 50.0
	t.p.guard_left = 0.0
	await ticks(30)
	t.check(not t.p.dead and t.p.hp >= 1.0, "and it never takes the last of it")
	# Shadow Twin and Offering.
	r = rig([], "coil_lance")
	var z := foe(6.0)
	await _great("coil_lance")
	var once := lost(z)
	r = rig(["offering"], "coil_lance")
	z = foe(6.0)
	t.p.hp = 50.0
	await _great("coil_lance")
	t.check(near(lost(z), once * (1.0 + q("offering", "dmg"))) and near(t.p.hp, 50.0 + num("offering", "heal")), "Offering (%.1f of %.1f)" % [lost(z), once])
	r = rig(["second_bell"], "coil_lance")
	z = foe(6.0)
	await _great("coil_lance")
	await ticks(int(num("second_bell", "wait") * 60.0) + 30)
	t.check(near(lost(z), once * (1.0 + q("second_bell", "share"))), "Shadow Twin (%.1f of %.1f)" % [lost(z), once])
	# Foreman.
	r = rig(["foreman", "drone"])
	t.check(r.drones == 2, "a Foreman brings a Seeker")
	foe(6.0)
	r.drone_left = 9.0
	attack()
	attack()
	t.check(t.w.spark_field().sparks.size() >= 4, "and they fire together (%d)" % t.w.spark_field().sparks.size())
	await settle()
	# Wound Spring.
	r = rig(["wound_spring"], "spark_pistol", "steady", "overload")
	MagitechDeeds._walk(t.p, r, 1.0, num("wound_spring", "far") + 1.0)
	t.p.mana = 10.0
	t.check(r.sprung, "a spring wound by walking")
	MagitechianKit.cast(t.p)
	t.check(not r.sprung and near(t.p.mana, 10.0 + float(Magitech.CORES["overload"]["cost"])), "pays for the ability")
	# Cuckoo Clock: every special attack at once.
	r = rig(["cuckoo", "firework", "deep_freeze", "ball_lightning"])
	r.clocks["cuckoo"] = 0.01
	await ticks(2)
	t.check(r.cuckoo, "the cuckoo calls")
	z = foe(6.0)
	attack()
	var sent: Array = t.w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.arc <= 0.0)
	t.check(sent.size() >= 12 and sent.any(func(s: SparkField.Spark) -> bool: return s.freeze) and sent.any(func(s: SparkField.Spark) -> bool: return s.ball > 0.0) and not r.all_now and not r.cuckoo, "and everything comes at once (%d)" % sent.size())
	await settle()
	# One-Armed Bandit, all of it.
	r = rig(["reels"])
	r.kills = int(num("reels", "every")) - 1
	t.p.hp = 20.0
	t.p.mana = 0.0
	z = foe(5.0)
	var by := foe(5.0, 2.0)
	MagitechianKit.on_kill(t.p, z)
	t.check(near(t.p.hp, 20.0 + num("reels", "heal")) or t.p.mana > 50.0 or not t.w.spark_field().later.is_empty() or r.marked(by.get_instance_id(), "frozen"), "the reels pay something")
	# Clockwork Guard.
	r = rig(["tin_guard"])
	var had: int = t.w.allies.size()
	r.clocks["tin_guard"] = 0.01
	await ticks(3)
	t.check(t.w.allies.size() == had + 1, "a Clockwork Guard steps out")
	# Spilt Mist.
	r = rig(["overbrim"])
	t.p.mana = t.p.max_mana()
	r.clocks["brim"] = 0.01
	await ticks(3)
	t.check(t.w.spark_field().wisps_of(t.p).size() == 1, "Spilt Mist becomes a wisp")
	z = foe(8.0)
	await lands(z)
	t.check(near(lost(z), P + num("overbrim", "dmg"), 0.06), "and hunts (%.1f)" % lost(z))


func _bodies() -> void:
	var r := rig(["grudge"])
	var z := foe(5.0)
	hurt_by(z, 5.0)
	t.p.hp = 60.0
	t.check(near(1.0 + r.more_against(t.p, z), 1.0 + q("grudge", "dmg"), 0.001), "Grudge")
	MagitechianKit.on_kill(t.p, z)
	t.check(near(t.p.hp, 60.0 + num("grudge", "heal")), "and what its death gives")
	r = rig(["unread"])
	r.deck.assign(["fork", "fan", "ember", "rime"])
	t.check(near(r.scale_now(t.p), 1.0 + 4.0 * q("unread", "per"), 0.001), "Unread Pages")
	rig(["stubborn"])
	t.p.hp = t.p.max_hp()
	hurt_by(foe(5.0), 500.0)
	t.check(near(t.p.hp, t.p.max_hp() * (1.0 - q("stubborn", "most"))), "Stubborn (%.0f)" % t.p.hp)
	r = rig(["purist"])
	t.check(near(r.scale_now(t.p), 1.0 + q("purist", "dmg"), 0.001), "Purist")
	r = rig(["purist", "ember", "rime", "fork"])
	t.check(near(r.scale_now(t.p), 1.0, 0.001), "but not of four families")
	r = rig(["odd", "ember", "rime", "pyre"])
	t.check(near(r.scale_now(t.p), 1.0 + 2.0 * q("odd", "per"), 0.001), "Odd One Out (%.2f)" % r.scale_now(t.p))
	r = rig(["wild_card", "ember", "pyre", "scorch"])
	t.check(r.attuned("form_fire"), "a Wild Card is one more of any family")
	r = rig(["wild_card", "jack", "ember", "pyre"])
	t.check(r.attuned("form_fire"), "and with Masquerade three are enough")
	r = rig(["lucky"])
	r.deck.assign(["fork", "ember", "rime", "venom", "arc", "siphon"])
	seed(3)
	r.cards.assign(["lucky"])
	for card: String in ["plating", "second_heart", "spring_heels", "spare_fuse", "needle", "ricochet", "snowball", "overclock"]:
		MagitechianKit.fit(t.p, card)
	t.check(r.cards.size() > 9 and r.cards.size() + r.deck.size() == 9 + 6, "a Lucky Coin brings others (%d)" % (r.cards.size() - 9))


func _curses_two() -> void:
	var r := rig(["candle"])
	t.check(near(r.dmg, P * (1.0 + q("candle", "dmg"))) and is_equal_approx(r.thirst, 2.0), "a Candle at Both Ends")
	r = rig(["candle"], "spark_pistol", "hexed")
	t.check(is_equal_approx(r.thirst, 1.0), "which Hexed does not pay")
	r = rig(["overdraft"])
	t.p.mana = 0.0
	t.p.hp = 50.0
	MagitechianKit.attack(t.p, t.p.weapon_def())
	t.check(near(t.w.spark_field().sparks[0].dmg, P) and near(t.p.hp, 50.0 - num("overdraft", "hp"), 0.001), "an Overdraft")
	await settle()
	r = rig(["house_of_cards"])
	var z := foe(5.0)
	for i in 3:
		MagitechianKit.on_kill(t.p, z)
	t.check(near(r.scale_now(t.p), 1.0 + 3.0 * q("house_of_cards", "per"), 0.001), "a House of Cards")
	hurt_by(z, 3.0)
	t.check(r.tower == 0.0, "falls")
	r = rig(["vow"])
	t.p.art_cd_left = 0.0
	t.p.mana = 100.0
	t.p.use_art()
	t.check(near(r.dmg, P * (1.0 + q("vow", "dmg"))) and near(r.pace(t.p), 1.0 + q("vow", "fast"), 0.001) and t.p._cast_kind == "" and AbilityGate.need(t.p, "art") == "You are silent", "a Vow of Silence")


func _from_classes() -> void:
	# Infantry.
	var r := rig(["riposte"])
	hurt_by(foe(20.0), 3.0)
	var z := foe(5.0)
	t.check(near(await lands(z), P * (1.0 + q("riposte", "dmg"))) and r.stung_left == 0.0, "Riposte (%.1f)" % lost(z))
	r = rig(["shoulder", "twin_drones"])
	r.clocks["company"] = 0.01
	await ticks(3)
	t.check(r.company >= 2 and near(r.scale_now(t.p), 1.0 + minf(num("shoulder", "most"), r.company * num("shoulder", "per")) * 0.01, 0.001), "Shoulder to Shoulder (%d)" % r.company)
	# Ranger.
	rig(["fletching"])
	z = foe(12.0)
	var by := foe(14.0)
	await lands(z)
	t.check(near(lost(z), P * (1.0 + q("fletching", "dmg"))) and lost(by) > 0.0, "Fletching (%.1f)" % lost(z))
	r = rig(["snares"])
	r.clocks["snare"] = 0.01
	await ticks(12)
	t.check(t.w.spark_field().mines.size() == 1 and t.w.spark_field().mines[0].has("snare"), "a snare is left")
	z = foe(0.6)
	z._stun = 0.0
	await ticks(60)
	t.check(t.w.spark_field().mines.is_empty() and r.marked(z.get_instance_id(), "stunned"), "and holds whoever treads on it")
	# Heavy Infantry.
	r = rig(["hammer_blow"])
	r.attacks = int(num("hammer_blow", "every")) - 1
	z = foe(5.0)
	t.check(near(await lands(z), P * (1.0 + q("hammer_blow", "dmg"))) and r.marked(z.get_instance_id(), "stunned"), "a Hammer Blow (%.1f)" % lost(z))
	r = rig(["juggernaut"])
	z = foe(1.0)
	MagitechDeeds._bump(t.p, r)
	MagitechDeeds._bump(t.p, r)
	t.check(near(lost(z), num("juggernaut", "dmg")), "Juggernaut, once (%.1f)" % lost(z))
	# Chivalry.
	r = rig(["spurs"])
	MagitechianKit.on_kill(t.p, foe(5.0))
	t.check(near(r.pace(t.p), 1.0 + q("spurs", "fast"), 0.001) and near(t.p.m("speed"), 1.0 + q("spurs", "move"), 0.01) or t.p.m("speed") > 1.1, "Spurs")
	r = rig(["phantom"])
	r.kills = int(num("phantom", "every")) - 1
	z = foe(9.0)
	MagitechianKit.on_kill(t.p, foe(4.0, 6.0))
	await settle()
	t.check(lost(z) >= num("phantom", "dmg") * 0.95, "Phantom Riders (%.1f)" % lost(z))
	# Magician.
	rig(["quick_study"], "spark_pistol", "steady", "overload")
	var again := 0
	for i in 200:
		t.p.art_cd_left = 9.0
		MagitechDeeds.cast(t.p)
		again += int(t.p.art_cd_left == 0.0)
	t.check(again > 28 and again < 75, "Quick Study: %d of 200" % again)
	# Revenant.
	r = rig(["last_light"])
	t.p.hp = t.p.max_hp() * 0.5
	t.check(near(r.scale_now(t.p), 1.0 + q("last_light", "most") * 0.5, 0.001), "Near Death")
	rig(["vengeful"])
	z = foe(8.0)
	hurt_by(z, 3.0)
	await settle()
	t.check(near(lost(z), num("vengeful", "n") * num("vengeful", "dmg"), 0.06), "Vengeful Spirits (%.1f)" % lost(z))
	# Monk.
	r = rig(["inner_peace"])
	t.p.hp = 40.0
	r.calm = 99.0
	r.clocks["peace"] = 0.01
	await ticks(3)
	t.check(near(t.p.hp, 40.0 + num("inner_peace", "heal")), "Inner Peace (%.1f)" % t.p.hp)
	r = rig(["pressure_points"])
	z = foe(5.0)
	r.count_on(z.get_instance_id(), "points")
	r.touched[z.get_instance_id()]["points"] = int(num("pressure_points", "n")) - 1
	await lands(z)
	t.check(r.marked(z.get_instance_id(), "stunned") and near(z._mark_mult, 1.0 + q("pressure_points", "more"), 0.001), "Pressure Points")
	z._mark_time = 0.0
	# Adept.
	r = rig(["footwork"])
	z = foe(5.0)
	r.last_hit = 12345
	t.check(near(await lands(z), P * (1.0 + q("footwork", "dmg"))), "Footwork (%.1f)" % lost(z))
	t.check(near(await lands(z), P * (2.0 + q("footwork", "dmg"))), "not twice on the same one")
	rig(["reflection"])
	z = foe(3.0)
	t.p.hp = t.p.max_hp()
	hurt_by(z, 10.0)
	t.check(near(lost(z), (t.p.max_hp() - t.p.hp) * num("reflection", "times"), 0.05), "Reflection (%.1f)" % lost(z))
	# Plague Doctor.
	rig(["bad_medicine"])
	z = foe(5.0)
	t.p.hp = 50.0
	t.p.heal(8.0)
	await ticks(2)
	t.check(lost(z) >= 8.0 * num("bad_medicine", "times") * 0.95 and z.poison_left > 0.0, "Bad Medicine (%.1f)" % lost(z))
	r = rig(["quarantine"])
	z = foe(5.0)
	MagitechianKit.poison(t.p, z)
	t.check(r.marked(z.get_instance_id(), "slow") and near(r.hurt_scale(t.p, z), 1.0 - q("quarantine", "less"), 0.001), "Quarantine")
	# Artificer.
	rig(["blueprint"], "coil_lance")
	foe(6.0)
	MagitechianKit.cast_great(t.p)
	t.check(t.w.spark_field().coils.size() == 1, "a Blueprint sets down a coil")
	for i in 5:
		MagitechianKit._coil(t.p, 9.0)
	t.check(t.w.spark_field().coils.size() == int(Magitech.CORES["coil"]["v"]["most"]) + int(num("blueprint", "n")), "and allows one more")
	rig(["master_blaster"])
	z = foe(5.0)
	by = foe(5.0, 2.8)
	MagitechianKit.burst(t.w.spark_field(), t.p, z.centre(), 2.0, 40.0, Color.WHITE)
	t.check(near(lost(z), 40.0 * (1.0 + q("master_blaster", "dmg"))) and lost(by) > 0.0, "Master Blaster (%.1f)" % lost(z))
	# Bandit.
	r = rig(["pickpocket"])
	z = foe(5.0)
	t.p.mana = 40.0
	MagitechianKit.attack(t.p, t.p.weapon_def())
	await settle()
	t.check(r.met.size() == 1, "Pickpocket")
	r = rig(["smoke"])
	t.p.hp = t.p.max_hp() * 0.45
	hurt_by(foe(5.0), t.p.max_hp() * 0.1)
	t.check(near(t.p.invis_left, num("smoke", "secs"), 0.05) and r.smoke_rest > 9.0, "a Smoke Bomb")
	t.p.invis_left = 0.0
	# Cartographer.
	r = rig(["shortcut"])
	t.p.art_cd_left = 5.0
	MagitechDeeds._walk(t.p, r, 1.0, num("shortcut", "far"))
	t.check(near(t.p.art_cd_left, 5.0 - num("shortcut", "secs"), 0.01), "a Shortcut")
	r = rig(["known_ground"])
	await ticks(2)
	r.known = 5.2
	t.check(near(r.scale_now(t.p), 1.0 + 5.0 * q("known_ground", "per"), 0.001), "Known Ground")
	r.home += Vector3(num("known_ground", "r") + 1.0, 0, 0)
	await ticks(2)
	t.check(r.known < 0.1, "left behind")
	# Tidecaller.
	r = rig(["ebb_flow"])
	r.now = num("ebb_flow", "secs") * 2.0 + 0.5
	t.check(near(r.scale_now(t.p), 1.0 + q("ebb_flow", "dmg"), 0.001) and r.spring(t.p) == 0.0, "the tide in")
	r.now = num("ebb_flow", "secs") * 3.0 + 0.5
	t.check(near(r.scale_now(t.p), 1.0, 0.001) and near(r.spring(t.p), Player.MANA_REGEN * t.p.m("mana_regen") * (num("ebb_flow", "times") - 1.0)), "and out")
	r = rig(["sea_shell"])
	r.clocks["sea_shell"] = 0.01
	await ticks(2)
	t.check(near(t.p.ward_hp, num("sea_shell", "hp"), 0.001), "a Sea Shell")
	t.p.ward_hp = 0.0
	# Ascendant.
	r = rig(["small_god"])
	r.kills = int(num("small_god", "every")) - 1
	MagitechianKit.on_kill(t.p, foe(5.0))
	t.check(near(r.scale_now(t.p), 1.0 + q("small_god", "dmg"), 0.001), "a Small God")
	attack()
	t.check(near(t.w.spark_field().sparks[0].size, r.size * 2.0, 0.001), "with great sparks")
	await settle()
	# Commander.
	r = rig(["war_drums"])
	r.now = num("war_drums", "every") * 3.0 + 1.0
	t.check(near(r.pace(t.p), 1.0 + q("war_drums", "fast"), 0.001), "War Drums")
	r.now += num("war_drums", "secs")
	t.check(near(r.pace(t.p), 1.0, 0.001), "and silence")
	rig(["reserves"])
	var had: int = t.w.allies.size()
	t.p.hp = t.p.max_hp() * 0.52
	hurt_by(foe(5.0), t.p.max_hp() * 0.1)
	t.check(t.w.allies.size() == had + int(num("reserves", "n")), "the Reserves come")
	t.p.hp = t.p.max_hp()


## Synergies with a weapon, what it becomes, an ability or a playstyle, that are more than a better number.
func _with_weapons() -> void:
	var r := of_parts(["spark_pistol", "metronome"])
	r.streak = 99
	r.landed[r.attacks] = true
	attack()
	t.check(r.echoes.size() == 1, "High Noon fires twice")
	await settle()
	r = of_parts(["thunder_gauntlet", "thunder_boots"])
	r.attacks = int(num("earthquake", "every")) - 1
	var by := foe(-3.0)
	attack()
	t.check(lost(by) >= num("thunder_boots", "dmg"), "Earthquake (%.1f)" % lost(by))
	await settle()
	r = of_parts(["star_mortar", "big_bore"])
	t.check(near(r.shell_r, float(Magitech.FRAMES["star_mortar"]["v"]["r"]) + num("supernova", "more"), 0.001), "Supernova")
	r = of_parts(["disc_thrower", "overclock"])
	attack()
	await settle(900)
	t.check(r.caught, "a Juggler catches")
	r = of_parts(["storm_harp", "conductor"])
	var z := foe(5.0)
	await lands(z)
	t.check(lost(z) > base("storm_harp") * 1.25, "a Power Chord comes back to the same enemy (%.1f)" % lost(z))
	r = of_parts(["great_pipe", "winter"])
	z = foe(4.0)
	await lands(z)
	t.check(r.marked(z.get_instance_id(), "frozen"), "a Winter Bubble freezes")
	r = of_parts(["prism_lens", "prism"])
	attack()
	t.check(t.w.spark_field().sparks[0].whim.size() == 3, "a Rainbow")
	await settle()
	r = of_parts(["hexed", "pact"])
	t.check(r.count == 3, "Signed in Blood")
	r = of_parts(["swarm_pipe", "spores"])
	t.check(r.count == 3 + int(num("swarm_pipe", "more")) + int(num("beehive", "more")), "a Beehive")
	r = of_parts(["relay", "afterburner"])
	t.check(near(float(MagitechianKit.art(t.p)["cd"]), float(Magitech.CORES["relay"]["cd"]) * (1.0 - q("slip_away", "less")), 0.001), "Slip Away")
	r = of_parts(["overload", "adrenal"])
	MagitechianKit.cast(t.p)
	t.check(near(r.overload_left, num("meltdown", "secs"), 0.001), "a Meltdown")
	r = of_parts(["discharge", "shatter"])
	MagitechianKit.cast(t.p)
	t.check(t.w.spark_field().sparks.size() >= int(num("big_bang", "n")), "a Big Bang")
	await settle()
	r = of_parts(["blood", "red_thirst"])
	t.p.hp = 50.0
	attack()
	t.check(near(t.p.hp, 50.0, 0.001), "an Open Vein costs nothing")
	await settle()
	# Evolving is what completes some of them, and it is told and found.
	Game.workshop.seen.erase("symphony")
	r = rig(["late_thunder"], "storm_harp")
	t.p.level = Magitech.EVOLVES
	t.check(FitPanel.hint_of("grand_harp", r.parts()).contains("Late Thunder") and t.p.choose_evolution("grand_harp") and r.alive("symphony") and Game.workshop.seen.has("symphony"), "what a weapon becomes completes a synergy")
