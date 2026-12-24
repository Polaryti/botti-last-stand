class_name AbilityData
## Every class's tree: 3 shared choices, then 1 of 3 specializations, then 4 either/or choices on that
## branch, then its final ability. Nine picks in a night, so each one should change how you play.
## "add" changes a stat, "on" reacts to events through Player._act, and "banner" switches on a rule coded
## elsewhere. Icons are "shape" or "shape+corner badge".

static var _cache := {}


static func a(id: String, name: String, desc: String, icon: String, add := {}, on := [], flag := "") -> Dictionary:
	return {"id": id, "name": name, "desc": desc, "icon": icon, "add": add, "on": on, "flag": flag}


static func t(when: String, action: String, params := {}) -> Dictionary:
	var d := {"when": when, "do": action}
	d.merge(params)
	return d


## `earned`: a profession that has to be earned before it can be taken (Game.earn_spec); its card says how.
static func _spec(id: String, name: String, desc: String, color: Color, entry: Dictionary, path: Array, final: Dictionary, earned := "") -> Dictionary:
	ProfessionMastery.attach(id, final)
	final["final"] = true
	entry["icon"] = "spec_%s" % id
	final["icon"] = "spec_%s+crown" % id
	var spec := {"id": id, "name": name, "desc": desc, "color": color, "entry": entry, "path": path, "final": final}
	if earned != "":
		spec["earned"] = earned
	return spec


static func tree(class_id: String) -> Dictionary:
	if not _cache.has(class_id):
		match class_id:
			"infantry": _cache[class_id] = _infantry()
			"ranger": _cache[class_id] = _ranger()
			"heavy": _cache[class_id] = _heavy()
			"chivalry": _cache[class_id] = _chivalry()
			"magician": _cache[class_id] = _magician()
			"revenant": _cache[class_id] = _revenant()
			"artificer": _cache[class_id] = _artificer()
			"monk": _cache[class_id] = _monk()
			"adept": _cache[class_id] = _adept()
			"plague_doctor": _cache[class_id] = _plague_doctor()
			"commander": _cache[class_id] = _commander()
			"bandit": _cache[class_id] = _bandit()
			"cartographer": _cache[class_id] = _cartographer()
			"harpooner": _cache[class_id] = _harpooner()
			"tidecaller": _cache[class_id] = _tidecaller()
			"ferryman": _cache[class_id] = _ferryman()
			"ascendant": _cache[class_id] = _ascendant()
			"magitechian": _cache[class_id] = {"core": [], "specs": []} # it has a deck instead (Magitech, DEC-036)
	return _cache[class_id]


static func _monk() -> Dictionary:
	return {"core": [
		[a("ki_focus", "Ki Focus", "Hits give 50% more Ki", "ki+up", {"ki_gain": 0.5}),
		a("swift_soles", "Swift Soles", "+12% move speed", "boot+wind", {"speed": 0.12})],
		[a("meditation", "Meditation", "Heal 3 per kill", "lotus+heart", {}, [t("kill", "heal", {"n": 3.0})]),
		a("hardened", "Hardened Body", "+30 max health", "heart+up", {"max_hp": 30.0})],
		[a("patience", "Patience", "15% chance to avoid any hit", "wind+shield", {"dodge": 0.15}),
		a("trained_hands", "Trained Hands", "+20% melee damage", "hand+up", {"melee_damage": 0.2})],
	], "specs": [
		_spec("bo_master", "Bo Master", "Fight only with the Bo. Repeated hits sweep around you, and Pole Vault lands in a sweep", Color(0.62, 0.42, 0.18),
			a("bo_master", "Bo Master", "Your weapon becomes a Bo Staff, for good. Every third hit sweeps all around you. Unlocks Pole Vault: spend Ki to leap 9 m, over enemies, and land in a sweep", "bo", {}, [t("take", "give_weapon", {"id": "bo"})], "bo_master"),
			[[a("long_reach", "Long Reach", "+1 m reach", "bo+plus", {"melee_reach": 1.0}),
			a("flowing", "Flowing Strikes", "+25% attack speed", "wind+bo", {"melee_rate": 0.25})],
			[a("wide_sweep", "Wide Sweep", "Sweeps reach 1.5 m further", "spiral+bo", {}, [], "wide_sweep"),
			a("stun_sweep", "Staggering Sweep", "Sweeps stun for 0.8 s", "star+bo", {}, [], "stun_sweep")],
			[a("ki_flow", "Ki Flow", "Hits give 50% more Ki", "ki+bo", {"ki_gain": 0.5}),
			a("deflect", "Deflect", "20% chance to avoid any hit", "shield_round+bo", {"dodge": 0.2})],
			[a("high_vault", "High Vault", "Pole Vault goes 50% further and comes back 30% sooner", "leap+bo", {"art_cd": -0.3}, [], "high_vault"),
			a("crushing", "Crushing Landing", "Pole Vault's sweep does double damage and stuns for 1.5 s", "quake+bo", {}, [], "crushing")]],
			a("hundred_hands", "Hundred Hands", "Every second hit sweeps, and +30% attack speed", "", {"melee_rate": 0.3}, [], "hundred_hands")),
		_spec("spirit_walker", "Spirit Walker", "Leave your body as a decoy, walk unseen and heal when you return", Color(0.5, 0.82, 0.86),
			a("spirit_walker", "Spirit Walker", "Unlocks Leave Your Body: for 4 s your spirit walks free and unseen while your body stays and draws enemies. Coming back heals 10, plus what the body took. Your Ki also fills by 2 per second", "body_out", {"mana_regen": 0.25}, [], "spirit_walker"),
			[[a("longer_journey", "Longer Journey", "The spirit stays out 2 s longer", "clock+ghost", {}, [], "longer_journey"),
			a("swift_spirit", "Swift Spirit", "The spirit moves 30% faster again", "boot+ghost", {}, [], "swift_spirit")],
			[a("empty_body", "Empty Body", "Your body takes half the damage while you are out", "shield+ghost", {}, [], "empty_body"),
			a("mended", "Mended Flesh", "Coming back heals 20 more", "heart+ghost", {}, [], "mended")],
			[a("deep_calm", "Deep Calm", "Heal 1 per second", "lotus+clock", {"regen": 1.0}),
			a("still_mind", "Still Mind", "Every 10 s, slow enemies within 5 m for 3 s", "lotus+wind", {}, [t("every", "slow_around", {"secs_every": 10.0, "r": 5.0, "secs": 3.0})])],
			[a("haunting", "Haunting", "Enemies your spirit passes through are slowed for 3 s", "wind+ghost", {}, [], "haunting"),
			a("spirit_strike", "Spirit Strike", "Your first blow after coming back does triple damage", "star+ghost", {}, [], "spirit_strike")]],
			a("enlightenment", "Enlightenment", "Coming back bursts out of your body: 80 damage and a 1.5 s stun within 6 m", "", {}, [], "enlightened")),
		_spec("iron_mountain", "Iron Mountain", "Land blows or stand still to gain Stone Skin. Spend it on a stronger Mountain Stomp", Color(0.5, 0.48, 0.44),
			a("iron_mountain", "Iron Mountain", "Stand still to grow Stone Skin, up to 60% less damage; each blow you land grows it by 5%. Walking slowly wears it away. Unlocks Mountain Stomp: spend Ki and all your Stone Skin on a shockwave, the more skin the wider and harder", "mountain", {}, [], "iron_mountain"),
			[[a("deep_roots", "Deep Roots", "Stone Skin grows twice as fast", "clock+mountain", {}, [], "deep_roots"),
			a("walking_mountain", "Walking Mountain", "Walking wears Stone Skin away half as fast", "boot+mountain", {}, [], "walking_mountain")],
			[a("iron_body", "Iron Body", "+40 max health", "heart+mountain", {"max_hp": 40.0}),
			a("recoil", "Recoil", "With 30% or more Stone Skin, what hits you takes 15 damage", "spikes+mountain", {}, [], "recoil")],
			[a("aftershock", "Aftershock", "Mountain Stomp slows what it hits for 3 s", "wave+clock", {}, [], "aftershock"),
			a("landslide", "Landslide", "Mountain Stomp throws enemies twice as far", "wave+up", {}, [], "landslide")],
			[a("stone_ki", "Ki of Stone", "Hits give 50% more Ki", "ki+mountain", {"ki_gain": 0.5}),
			a("rooted", "Rooted Blows", "+35% melee damage with 30% or more Stone Skin", "hand+mountain", {}, [], "rooted")]],
			a("unmoved", "The Unmoved", "Stone Skin reaches 80%, and at its fullest Mountain Stomp costs no Ki", "", {}, [], "unmoved")),
	]}


static func _adept() -> Dictionary:
	return {"core": [
		[a("discipline", "Discipline", "+15% melee damage", "sword+up", {"melee_damage": 0.15}),
		a("balance", "Balance", "10% chance to avoid any hit", "wind+shield", {"dodge": 0.1})],
		[a("breath_control", "Breath Control", "+20 max health", "heart+wind", {"max_hp": 20.0}),
		a("quick_change", "Quick Change", "Stances change 20% sooner (minimum 3.5 s)", "swap+clock", {"art_cd": -0.2})],
		[a("sure_footing", "Sure Footing", "+8% move speed", "boot+up", {"speed": 0.08}),
		a("clean_cuts", "Clean Cuts", "10% crit chance", "target+sword", {"crit_chance": 0.1})],
	], "specs": [
		_spec("blade_dancer", "Blade Dancer", "Changing stance sweeps around you and heals you for enemies hit", Color(0.74, 0.32, 0.5),
			a("blade_dancer", "Blade Dancer", "Changing stance sweeps within 3.4 m and heals 2 for each enemy it hits, up to 10. Land three blows first for a 60% stronger sweep", "spiral", {}, [], "blade_dancer"),
			[[a("wide_arc", "Wide Arc", "The sweep reaches 1.5 m further", "spiral+plus", {}, [], "wide_sweep"),
			a("quick_feet", "Quick Feet", "Stances change 20% sooner (minimum 3.5 s)", "boot+clock", {"art_cd": -0.2})],
			[a("stance_echo", "Stance Echo", "The sweep brings what you change to: Wind slows, Stone stuns, Flame burns", "wave+star", {}, [], "stance_echo"),
			a("dance_on", "Dance On", "Each sweep that hits: +15% attack speed for 4 s, up to 3 times", "wind+sword", {}, [], "dance_on")],
			[a("focused_edge", "Focused Edge", "+30% melee damage", "sword+star", {"melee_damage": 0.3}),
			a("long_steel", "Long Steel", "+0.8 m reach", "sword+plus", {"melee_reach": 0.8})],
			[a("flowing_health", "Flowing Health", "Each sweep that hits heals 6 more", "heart+spiral", {}, [], "flowing_health"),
			a("whirl", "Whirl", "The sweep does 50% more damage", "spiral+up", {}, [], "whirl")]],
			a("storm_of_steel", "Storm of Steel", "Every sweep comes around a second time", "", {}, [], "storm_of_steel")),
		_spec("mirror_step", "Mirror Step", "Change stance just after a hit to undo it. Transitions reduce incoming damage and strengthen your next strike", Color(0.5, 0.72, 0.9),
			a("mirror_step", "Mirror Step", "Changing stance within 1 s of a hit undoes it and heals 15. Each transition heals 8 and grants 70% protection for 1.2 s and a 50% stronger next blow; three blows extend protection to 1.8 s. +20% melee damage", "mirror", {"melee_damage": 0.2}, [], "mirror_step"),
			[[a("long_mirror", "Long Mirror", "You have 1.5 s to change after a hit", "mirror+clock", {}, [], "long_mirror"),
			a("still_water", "Still Reflection", "Undoing a hit heals 10 more", "mirror+heart", {}, [], "still_reflection")],
			[a("tempered_skin", "Tempered Skin", "+30 max health", "heart+up", {"max_hp": 30.0}),
			a("light_step", "Light Step", "+15% move speed", "boot+wind", {"speed": 0.15})],
			[a("counterstep", "Counterstep", "After undoing a hit, your next blow does double damage", "sword+mirror", {}, [], "counterstep"),
			a("blinding_step", "Blinding Step", "Undoing a hit stuns everything within 4 m for 1 s", "star+mirror", {}, [], "blinding_step")],
			[a("thin_air", "Thin Air", "15% chance to avoid any hit", "wind+ghost", {"dodge": 0.15}),
			a("patient_blade", "Patient Blade", "Undoing a hit: +25% melee damage for 4 s", "clock+sword", {}, [], "patient_blade")]],
			a("perfect_reflection", "Perfect Reflection", "Undoing a hit throws back three times that damage at everything within 5 m", "", {}, [], "perfect_reflection")),
		_spec("void_walker", "Void Walker", "Hit an enemy in each stance to unlock Void on your next change. Void heals you, turns you invisible and doubles damage", Color(0.42, 0.26, 0.72),
			a("void_walker", "Void Walker", "Land a hit in each of the three stances, and the next change opens Void stance: heal 25, then 6 s invisible, with double damage. +15% melee damage", "moon", {"melee_damage": 0.15}, [], "void_walker"),
			[[a("deeper_void", "Deeper Void", "Void stance lasts 2 s longer", "moon+clock", {}, [], "deeper_void"),
			a("quick_emptiness", "Quick Emptiness", "A hit in two stances is enough", "moon+wind", {}, [], "quick_emptiness")],
			[a("hungry_void", "Hungry Void", "Each kill in Void stance heals 12", "moon+heart", {}, [], "hungry_void"),
			a("void_appetite", "Void Appetite", "Kills: +15% melee damage for 5 s, up to 3 times", "moon+sword", {}, [t("kill", "buff", {"stat": "melee_damage", "val": 0.15, "secs": 5.0, "max": 3, "key": "void_appetite"})])],
			[a("cold_edge", "Cold Edge", "20% crit chance", "target+moon", {"crit_chance": 0.2}),
			a("void_cut", "Void Cut", "Hits 2 more enemies at a time", "sword+moon", {"melee_hits": 2})],
			[a("long_stride", "Long Stride", "+15% move speed", "boot+moon", {"speed": 0.15}),
			a("aftermath", "Aftermath", "Leaving Void stance stuns everything within 6 m for 1.5 s", "star+moon", {}, [], "aftermath")]],
			a("walker_between", "Walker Between", "Each kill in Void stance adds 1 s, up to six extra seconds per opening", "", {}, [], "walker_between")),
	]}


static func _plague_doctor() -> Dictionary:
	return {"core": [
		[a("steady_hand", "Steady Hand", "+25% ranged damage", "poison+up", {"ranged_damage": 0.25}),
		a("long_breath_pd", "Long Breath", "+25% range and dart speed", "wind+arrow", {"ranged_power": 0.25})],
		[a("thick_cloak", "Waxed Cloak", "Take 15% less damage", "mask+shield", {"damage_taken": -0.15}),
		a("bird_mask", "Bird Mask", "Herbs in the beak: heal 1 health per second", "mask+heart", {"regen": 1.0})],
		[a("bandolier", "Bandolier", "Carry 30 more darts, and get 20 now", "arrows+plus", {"max_arrows": 30}, [t("take", "arrows", {"n": 20})]),
		a("cheap_darts", "Cheap Darts", "35% of shots use no dart", "arrows+clock", {"arrow_save": 0.35})],
	], "specs": [
		_spec("apothecary", "Apothecary", "Drink Healing Tonic to heal yourself and nearby allies", Color(0.3, 0.56, 0.36),
			a("apothecary", "Apothecary", "Unlocks Healing Tonic: heal 30, and friends near you 25", "potion+heart", {}),
			[[a("strong_tonic", "Strong Tonic", "The Tonic heals 15 more", "potion+up", {}, [], "strong_tonic"),
			a("quick_brew", "Quick Brew", "The Tonic comes back 30% sooner", "potion+clock", {"art_cd": -0.3})],
			[a("bedside", "Bedside Manner", "Heal 1 health per second", "heart+clock", {"regen": 1.0}),
			a("field_medic", "Field Medic", "+40 max health", "cross+up", {"max_hp": 40.0})],
			[a("antidote", "Antidote", "Poison and bleeding do nothing to you", "drop+shield", {}, [], "antidote"),
			a("salts", "Smelling Salts", "Every 15 s, stun enemies within 5 m", "star+potion", {}, [t("every", "stun_around", {"secs_every": 15.0, "r": 5.0, "secs": 1.0})])],
			[a("last_rites", "Last Rites", "Heal 4 per kill", "cross+skull", {}, [t("kill", "heal", {"n": 4.0})]),
			a("sanitize", "Sanitize", "Every 8 s, burn enemies within 4.5 m", "flame+cross", {}, [t("every", "burn_around", {"secs_every": 8.0, "r": 4.5})])]],
			a("miracle_cure", "Miracle Cure", "The Tonic also makes you and those friends untouchable for 2 s", "potion+crown", {}, [], "miracle_cure")),
		_spec("pestilence", "Pestilence", "Poison enemies with melee and ranged hits", Color(0.44, 0.56, 0.14),
			a("pestilence", "Pestilence", "Every hit, near or far, poisons for 10 per second, 4 s", "poison+skull", {}, [t("hit", "dot", {"dps": 10.0, "secs": 4.0}), t("shot", "dot", {"dps": 10.0, "secs": 4.0})]),
			[[a("virulence", "Virulence", "Poison does 18 per second, for 5 s", "poison+star", {}, [t("hit", "dot", {"dps": 18.0, "secs": 5.0}), t("shot", "dot", {"dps": 18.0, "secs": 5.0})]),
			a("rotting", "Rotting Touch", "Darts mark enemies: +25% damage for 4 s", "target+poison", {}, [t("shot", "mark", {"mult": 1.25, "secs": 4.0})])],
			[a("miasma", "Miasma", "Every 4 s, you leave a pool of poison behind you", "wind+poison", {}, [t("every", "miasma", {"secs_every": 4.0})]),
			a("contagion", "Contagious Darts", "Darts pass through 1 enemy", "arrow+poison", {"pierce": 1})],
			[a("sickly_air", "Sickly Air", "Every 8 s, slow enemies within 5 m", "wind+skull", {}, [t("every", "slow_around", {"secs_every": 8.0, "r": 5.0, "secs": 3.0})]),
			a("feed", "Feed on Sickness", "Heal 3 per kill", "heart+poison", {}, [t("kill", "heal", {"n": 3.0})])],
			[a("plague_bearer", "Plague Bearer", "Poisoned enemies leave a pool of poison when they die", "skull+drop", {}, [], "plague_burst"),
			a("dose", "The Right Dose", "+30% ranged damage", "drop+up", {"ranged_damage": 0.3})]],
			a("black_death", "Black Death", "When a poisoned enemy dies, everything within 6 m is poisoned", "skull+crown", {}, [], "black_death")),
		_spec("rat_king", "Rat King", "Periodically summon rats that fight beside you", Color(0.38, 0.32, 0.28),
			a("rat_king", "Rat King", "Every 18 s, 2 rats come to fight for you for 14 s", "tooth+plus", {"ally_cap": 3}, [t("every", "summon", {"secs_every": 18.0, "kind": "rat", "n": 2, "secs": 14.0})]),
			[[a("litter", "Big Litter", "One more rat each time", "tooth+up", {"summon_extra": 1}),
			a("fat_rats", "Fat Rats", "Rats have 60% more health", "tooth+heart", {"ally_hp": 0.6})],
			[a("sharp_teeth", "Sharp Teeth", "Rats do 40% more damage", "tooth+star", {"ally_damage": 0.4}),
			a("long_lived", "Long Lived", "Rats stay 50% longer", "tooth+clock", {"ally_time": 0.5})],
			[a("fleas", "Fleas", "Heal 5 whenever a rat kills", "heart+tooth", {}, [], "bond"),
			a("filth", "Filth", "Half of all rat bites poison", "drop+tooth", {}, [], "rat_poison")],
			[a("scurry", "Scurry", "+15% move speed", "boot+tooth", {"speed": 0.15}),
			a("vermin_cloak", "Vermin Cloak", "Take 15% less damage", "shield+tooth", {"damage_taken": -0.15})]],
			a("the_swarm", "The Swarm", "Every 30 s, 5 more rats pour out for 10 s", "tooth+crown", {"ally_cap": 5}, [t("every", "summon", {"secs_every": 30.0, "kind": "rat", "n": 5, "secs": 10.0})])),
	]}


static func _revenant() -> Dictionary:
	var teal := Color(0.16, 0.48, 0.5)
	return {"core": [
		[a("cold_hands", "Cold Hands", "+25% claw damage", "claw+up", {"melee_damage": 0.25}),
		a("long_claws", "Long Claws", "+1 m reach, and claws hit one more", "claw+plus", {"melee_reach": 1.0, "melee_hits": 1})],
		[a("thick_mist", "Thick Mist", "+40 max Mist, and Mist refills 15% faster", "mist+plus", {"mana": 40.0, "mana_regen": 0.11}),
		a("deep_breath", "Deep Breath", "Mist refills 60% faster", "mist+clock", {"mana_regen": 0.45})],
		[a("hungry_dead", "Hungry Dead", "Kills give 4 more Mist, and heal 2", "skull+mist", {}, [t("kill", "mana", {"n": 4.0}), t("kill", "heal", {"n": 2.0})]),
		a("restless", "Restless", "+15% move speed", "boot+mist", {"speed": 0.15})],
	], "specs": [
		_spec("leaper", "Mist Leaper", "Mist Leap makes you untouchable in the air, damages enemies on landing and heals you", teal,
			a("mist_leaper", "Mist Leaper", "Unlocks Mist Leap: bound 9 m forward, untouchable in the air. Landing deals 20 damage around you and heals 5", "leap+mist", {"leap_damage": 20.0}, [], "art_leaper"),
			[[a("long_stride", "Long Stride", "Leap 4 m further", "leap+up", {"leap_range": 4.0}),
			a("quick_hop", "Quick Hop", "Leap comes back 40% sooner", "leap+clock", {"art_cd": -0.4})],
			[a("hard_landing", "Hard Landing", "Landing deals 40 damage around you", "quake+leap", {"leap_damage": 40.0}),
			a("soft_landing", "Soft Landing", "Take 20% less damage", "mist+shield", {"damage_taken": -0.2})],
			[a("light_feet", "Light Feet", "Leap comes back 25% sooner, and costs 20% less Mist", "boot+clock", {"art_cd": -0.25, "art_cost": -0.2}),
			a("thin_air", "Thin Air", "Leap costs 40% less Mist", "wind+leap", {"art_cost": -0.4})],
			[a("stunning_fall", "Stunning Fall", "Landing stuns what is close", "star+leap", {}, [], "leap_stun"),
			a("mist_landing", "Mist Landing", "Each landing heals 10 more and gives back 8 Mist", "mist+heart", {}, [], "leap_mend")]],
			a("sky_rend", "Sky Rend", "Landing freezes everything close, and deals 40 more", "snow+leap", {"leap_damage": 40.0}, [], "leap_freeze")),
		_spec("rift", "Rift Traveller", "Rift Jump strikes successive enemies while you are untouchable", teal,
			a("rift_traveller", "Rift Traveller", "Unlocks Rift Jump: hop between 3 enemies, untouchable, dealing 40 to each", "rift+mist", {}, [], "art_rift"),
			[[a("long_chain", "Long Chain", "One more hop", "chain+rift", {"rift_hops": 1.0}),
			a("rift_scar", "Rift Scar", "+10 damage per hop, and ready 20% sooner", "rift+up", {"rift_damage": 10.0, "art_cd": -0.2})],
			[a("cutting", "Cutting Through", "+20 damage per hop", "claw+rift", {"rift_damage": 20.0}),
			a("rift_feast", "Rift Feast", "Each hop heals 5", "heart+rift", {}, [], "rift_feast")],
			[a("mist_thief", "Mist Thief", "Each hop gives 6 Mist", "mist+rift", {}, [], "rift_mist"),
			a("cheap_passage", "Cheap Passage", "Rift Jump costs 35% less Mist", "rift+clock", {"art_cost": -0.35})],
			[a("wide_chain", "Wide Chain", "One more hop, ready 20% sooner, and 20% less Mist", "spiral+rift", {"rift_hops": 1.0, "art_cost": -0.2, "art_cd": -0.2}),
			a("cold_way", "Cold Way", "Heal 1 health per second", "heart+rift", {"regen": 1.0})]],
			a("between_worlds", "Between Worlds", "3 more hops, and each one leaves the enemy frozen", "snow+rift", {"rift_hops": 3.0}, [], "rift_freeze")),
		_spec("summoner", "Summoner", "Call a Revenant to fight at your side", teal,
			a("summoner_entry", "Summoner", "Unlocks Call Revenant: another Revenant fights by your side for 14 s, and hits 20% harder", "ghost+mist", {"ally_damage": 0.2}, [], "art_summoner"),
			[[a("long_stay", "Long Stay", "Revenants stay 5 s longer", "ghost+clock", {"summon_time": 5.0}),
			a("quick_call", "Quick Call", "Call comes back 20% sooner", "horn+up", {"art_cd": -0.2})],
			[a("two_from_mist", "Two from the Mist", "Call one more", "ghost+plus", {"summon_n": 1.0}),
			a("strong_call", "Strong Call", "Revenants hit 35% harder", "ghost+up", {"ally_damage": 0.35})],
			[a("dead_claws", "Claws of the Dead", "Revenants hit 20% harder and have 20% more health", "claw+ghost", {"ally_damage": 0.2, "ally_hp": 0.2}),
			a("thick_ghosts", "Thick Ghosts", "Revenants have 50% more health", "ghost+heart", {"ally_hp": 0.5})],
			[a("swift_call", "Swift Call", "Call comes back 25% sooner", "horn+clock", {"art_cd": -0.25}),
			a("cheap_call", "Cheap Call", "Call costs 30% less Mist", "mist+ghost", {"art_cost": -0.3})]],
			a("the_host", "The Host", "Each Revenant lets go a weak Mist Burst when it falls, and stays 2 s longer", "burst+ghost", {"summon_time": 2.0}, [], "host_burst")),
	]}


## One weapon at a time, and everything else is built. Each path adds something to make, and the tree
## improves it. The Inventor's steps mostly add new devices to the bag, or improve ones already in it.
static func _artificer() -> Dictionary:
	var copper := Color(0.62, 0.34, 0.16)
	var iron := Color(0.34, 0.38, 0.44)
	var brass := Color(0.6, 0.48, 0.14)
	return {"core": [
		[a("steady_hands", "Steady Hands", "+30% damage with any weapon", "hand+up", {"melee_damage": 0.3, "ranged_damage": 0.3}),
		a("greased_boots", "Greased Boots", "+18% move speed", "boot+up", {"speed": 0.18})],
		[a("leather_apron", "Leather Apron", "+40 max health", "heart+plus", {"max_hp": 40.0}),
		a("soot_and_ash", "Soot and Ash", "Fire cannot set you alight, and +15 max health", "flame+shield_round", {"max_hp": 15.0}, [], "fire_proof")],
		[a("scavenger", "Scavenger", "Heal 5 per kill", "drop+heart", {}, [t("kill", "heal", {"n": 5.0})]),
		a("quick_fingers", "Quick Fingers", "+30% attack speed with any weapon", "hand+clock", {"melee_rate": 0.3, "ranged_rate": 0.3})],
	], "specs": [
		_spec("pyromaniac", "Pyromaniac", "Throw Incendiary Bombs that set the ground on fire", copper,
			a("pyromaniac", "Pyromaniac", "Unlocks Incendiary Bomb: throw a bomb that bursts into flame and sets the ground alight", "bomb+flame"),
			[[a("bigger_charge", "Bigger Charge", "Bombs reach 2 m further", "bomb+up", {"bomb_radius": 2.0}),
			a("pitch_mix", "Pitch Mix", "The ground burns 4 s longer", "flame+clock", {"bomb_fire": 4.0})],
			[a("quick_fuse", "Quick Fuse", "The next bomb is ready 25% sooner", "bomb+clock", {"art_cd": -0.25}),
			a("heavy_powder", "Heavy Powder", "+50 bomb damage", "bomb+plus", {"bomb_damage": 50.0})],
			[a("two_in_hand", "Two in Hand", "Throw two bombs at once", "bomb+swap", {"bomb_count": 1.0}),
			a("shrapnel", "Shrapnel", "Bombs stun what they hit for 1.5 s", "star+flame", {}, [], "bomb_stun")],
			[a("white_fire", "White Fire", "Burning enemies take 60% more", "flame+up", {"burn_damage": 0.6}),
			a("blast_shield", "Blast Shield", "Take 30% less damage for 3 s after a throw", "shield_round+flame", {}, [t("throw", "buff", {"stat": "damage_taken", "val": -0.3, "secs": 3.0, "key": "blast_shield"})])]],
			a("chaotic", "Chaotic", "Every bomb throws off 6 bomblets that bounce away at random, each with its own effect: fire, frost, thunder or poison", "spiral+flame", {}, [], "chaotic")),
		_spec("mechanic", "Mechanic", "Kills earn a chariot that crushes enemies, reduces incoming damage, heals you and seats an ally", iron,
			a("mechanic", "Mechanic", "6 kills build the War Chariot: it crawls, takes half of each hit off you, mends you 2 health a second, crushes what it rolls over, and seats a friend", "chariot+plus", {"riding_armor": -0.5, "horse_kills": -4, "riding_regen": 2.0}),
			[[a("mounted_ballista", "Mounted Ballista", "A turret on the chariot shoots the nearest enemy", "turret+plus", {}, [], "chariot_turret"),
			a("scythed_wheels", "Scythed Wheels", "Spikes on the wheels cut whatever comes close", "spikes+plus", {}, [], "chariot_spikes")],
			[a("iron_plates", "Iron Plates", "The chariot takes 20% more of each hit", "shield_rect+chariot", {"riding_armor": -0.2}),
			a("repair_kit", "Repair Kit", "Heal 6 health a second while riding", "heart+chariot", {"riding_regen": 6.0})],
			[a("twin_bolts", "Twin Mechanisms", "Turret and spikes work twice as fast", "turret+up", {"turret_rate": 1.0}),
			a("long_haul", "Long Haul", "The chariot lasts 20 s longer", "chariot+clock", {"horse_time": 20.0})],
			[a("caltrops", "Caltrops", "Drops a trap behind the chariot every 4 s", "trap+chariot", {}, [t("every", "trap", {"secs_every": 4.0, "riding": true})]),
			a("better_axles", "Better Axles", "The chariot is 30% faster, and tramples twice as hard", "chariot+up", {"horse_speed": 0.3, "trample": 1.0})]],
			a("war_machine", "War Machine", "Both turret and spikes. Bolts burst into flame, and the chariot lasts 15 s longer", "turret+flame", {"horse_time": 15.0}, [], "war_machine")),
		_spec("inventor", "Inventor", "Use a different device each cast. The ability button shows which one comes next", brass,
			a("inventor", "Inventor", "Unlocks Invention: a random device each use, and the button shows the next one. Starts with Electric Volley and Cryo Flask; devices deal 15% more damage", "gear+star", {"inv_damage": 0.15}),
			[[a("sentry_plans", "Clockwork Sentry", "New invention: a turret that shoots for 14 s", "turret+gear", {}, [], "inv_sentry"),
			a("overcharge", "Overcharge", "Electric Volley: 3 more darts, and each spark jumps twice more", "dart+up", {"volley_darts": 3.0, "volley_jumps": 2.0})],
			[a("boots_plans", "Steam Boots", "New invention: a burst of speed, untouchable for 2 s", "steam+plus", {}, [], "inv_boots"),
			a("deep_freeze", "Deep Freeze", "Cryo Flask: freezes 1.5 s longer and reaches 2 m further", "flask+up", {"flask_time": 1.5, "flask_radius": 2.0})],
			[a("noise_plans", "Noise Box", "New invention: draws everything close to it, then bursts", "noisebox+plus", {}, [], "inv_noise"),
			a("better_bench", "Better Workbench", "Invention is ready 30% sooner", "gear+clock", {"art_cd": -0.3})],
			[a("magnet_plans", "Lodestone", "New invention: drags enemies together and holds them for 3 s", "magnet+plus", {}, [], "inv_magnet"),
			a("fine_gears", "Fine Gears", "Inventions do 50% more damage, and each one heals you 10", "gear+up", {"inv_damage": 0.5, "inv_heal": 10.0})]],
			a("eureka", "Eureka!", "Every invention goes off twice", "bolt+gear", {}, [], "eureka")),
	]}


static func _infantry() -> Dictionary:
	return {"core": [
		[a("keen_edge", "Heavy Hand", "+40% melee damage, but swings 10% slower", "sword+up", {"melee_damage": 0.4, "melee_rate": -0.1}),
		a("quick_hands", "Quick Hands", "+35% melee speed, but 10% less damage", "hand+clock", {"melee_rate": 0.35, "melee_damage": -0.1})],
		[a("sprinter", "Sprinter", "+20% move speed, but 15 less health", "boot+up", {"speed": 0.2, "max_hp": -15.0}),
		a("thick_skin", "Thick Skin", "+40 max health, but 8% slower", "heart+plus", {"max_hp": 40.0, "speed": -0.08})],
		[a("bloodlust", "Bloodlust", "Heal 5 per kill", "drop+heart", {}, [t("kill", "heal", {"n": 5.0})]),
		a("whirl", "Whirl", "Wide swings that hit 3 more", "spiral+sword", {"melee_cone": 60.0, "melee_hits": 3})],
	], "specs": [
		_spec("duelist", "Duelist", "Land critical strikes more often and deal double damage with them", Color(0.2, 0.42, 0.72),
			a("duelist", "Duelist", "20% crit chance, and crits do double", "sword+star", {"crit_chance": 0.2}),
			[[a("footwork", "Footwork", "Each hit: +25% speed for 2 s", "boot+wind", {}, [t("hit", "buff", {"stat": "speed", "val": 0.25, "secs": 2.0, "key": "footwork"})]),
			a("measure", "Measure", "+1 m melee reach", "target+up", {"melee_reach": 1.0})],
			[a("bleeding_cut", "Bleeding Cut", "Hits bleed for 12 per second, 3 s", "drop+dagger", {}, [t("hit", "dot", {"dps": 12.0, "secs": 3.0, "bleed": true})]),
			a("feint", "Feint", "Crits stun for 1.2 s", "mask+star", {}, [t("crit", "stun", {"secs": 1.2})])],
			[a("parry", "Parry Stance", "30% chance to avoid any hit", "shield_round+sword", {"dodge": 0.3}),
			a("counterstroke", "Counterstroke", "When hit: +70% damage for 3 s", "swap+sword", {}, [t("hurt", "buff", {"stat": "melee_damage", "val": 0.7, "secs": 3.0, "key": "counter"})])],
			[a("blade_dance", "Blade Dance", "+25% crit chance", "star+sword", {"crit_chance": 0.25}),
			a("coup_de_grace", "Coup de Grace", "Melee finishes regular enemies below 30% health", "skull+dagger", {}, [], "execution")]],
			a("perfect_riposte", "Perfect Riposte", "Every 8 s, the next blow is blocked and stuns all around you", "shield_round+crown", {}, [], "perfect_riposte")),
		_spec("berserker", "Berserker", "Deal more damage as your health falls", Color(0.68, 0.14, 0.1),
			a("berserker", "Berserker", "Up to +60% damage as your health falls", "axe+drop", {}, [], "rage"),
			[[a("thirst", "Thirst", "Heal 7 per kill", "drop+plus", {}, [t("kill", "heal", {"n": 7.0})]),
			a("thick_blood", "Thick Blood", "+60 max health", "heart+drop", {"max_hp": 60.0})],
			[a("savage", "Savage", "+45% melee damage, but take 20% more", "claw+up", {"melee_damage": 0.45, "damage_taken": 0.2}),
			a("reckless", "Reckless Swing", "Much wider swings that hit 4 more", "axe+spiral", {"melee_cone": 80.0, "melee_hits": 4})],
			[a("frenzy", "Frenzy", "Kills: +12% attack speed for 6 s, up to 5", "flame+wind", {}, [t("kill", "buff", {"stat": "melee_rate", "val": 0.12, "secs": 6.0, "max": 5, "key": "frenzy"})]),
			a("undying", "Undying", "Under 30% health: heal 50, once per 30 s", "cross+heart", {}, [t("low", "heal", {"n": 50.0, "cd": 30.0})])],
			[a("cleaver", "Cleaver", "Every 4th hit makes a small blast", "axe+flame", {}, [t("hit", "blast", {"nth": 4, "r": 3.2, "dmg": 45.0})]),
			a("war_cry", "War Cry", "Every 15 s, stun everything near you", "shout+up", {}, [t("every", "stun_around", {"secs_every": 15.0, "r": 7.0, "secs": 1.2, "sound": "attack"})])]],
			a("blood_frenzy", "Blood Frenzy", "Under 50% health: +50% attack speed and heal from every hit", "drop+crown", {}, [], "blood_frenzy")),
		_spec("shadow", "Shadow Blade", "Deal more melee damage, hit harder from behind or against unaware enemies and sometimes dodge hits", Color(0.3, 0.2, 0.5),
			a("shadow", "Shadow Blade", "+30% melee damage, +80% on unaware enemies or from behind, and 25% chance to avoid any hit. Each backstab heals 3", "dagger+eye_closed", {"melee_damage": 0.3, "backstab": 0.8, "dodge": 0.25}, [t("backstab", "heal", {"n": 3.0})]),
			[[a("cutthroat", "Cutthroat", "Each backstab heals 6 more", "dagger+heart", {}, [t("backstab", "heal", {"n": 6.0})]),
			a("shadowstep", "Shadowstep", "Each backstab: +35% speed for 2 s", "boot+dagger", {}, [t("backstab", "buff", {"stat": "speed", "val": 0.35, "secs": 2.0, "key": "shadowstep"})])],
			[a("venom_blade", "Venom Blade", "Hits poison for 14 per second, 4 s", "poison+dagger", {}, [t("hit", "dot", {"dps": 14.0, "secs": 4.0})]),
			a("ambush", "Ambush", "+70% more backstab damage", "eye_closed+dagger", {"backstab": 0.7})],
			[a("smoke", "Smoke", "When hit: vanish for 3 s, every 20 s", "wind+invisible", {}, [t("hurt", "invis", {"secs": 3.0, "cd": 20.0})]),
			a("slip_away", "Slip Away", "+20% move speed", "wind+boot", {"speed": 0.2})],
			[a("throat_cut", "Throat Cut", "Backstabs stun for 1.5 s", "dagger+tooth", {}, [t("backstab", "stun", {"secs": 1.5})]),
			a("vanish", "Vanish", "Kills have a 25% chance to hide you for 3 s", "moon+skull", {}, [t("kill", "invis", {"chance": 0.25, "secs": 3.0})])]],
			a("death_dark", "Death from the Dark", "Unaware regular enemies die in one hit and those kills hide you for 3 s", "skull+crown", {}, [], "assassin")),
	]}


static func _ranger() -> Dictionary:
	return {"core": [
		[a("steady_aim", "Steady Aim", "+35% arrow damage, but 10% slower shots", "arrow+up", {"ranged_damage": 0.35, "ranged_rate": -0.1}),
		a("quick_draw", "Quick Draw", "+35% firing speed, but 10% less damage", "bow+clock", {"ranged_rate": 0.35, "ranged_damage": -0.1})],
		[a("deep_quiver", "Deep Quiver", "Carry 30 more arrows, get 20 now, and 25% of shots use none", "arrows+plus", {"max_arrows": 30, "arrow_save": 0.25}, [t("take", "arrows", {"n": 20})]),
		a("light_feet", "Light Feet", "+18% move speed", "boot+feather", {"speed": 0.18})],
		[a("piercing", "Piercing", "Arrows pass through 2 enemies", "arrow+plus", {"pierce": 2}),
		a("twin_shot", "Twin Shot", "Each shot fires a second arrow", "arrows+star", {}, [], "twin_shot")],
	], "specs": [
		_spec("sharpshooter", "Sharpshooter", "Deal double damage with headshots and land critical strikes more often", Color(0.18, 0.46, 0.34),
			a("sharpshooter", "Sharpshooter", "Headshots do double damage, +15% crit", "target+arrow", {"crit_chance": 0.15}, [], "sharpshooter"),
			[[a("eagle_eye", "Eagle Eye", "+50% arrow range and speed", "eye+up", {"ranged_power": 0.5}),
			a("still_aim", "Still Aim", "+50% ranged damage while standing still", "target+clock", {}, [], "still_aim")],
			[a("stopping_power", "Stopping Power", "Arrows have a 40% chance to stun for 0.8 s", "arrow+star", {}, [t("shot", "stun", {"chance": 0.4, "secs": 0.8})]),
			a("marked", "Marked Prey", "Arrows mark enemies: +35% damage for 4 s", "target+eye", {}, [t("shot", "mark", {"mult": 1.35, "secs": 4.0})])],
			[a("ricochet", "Ricochet", "Arrows bounce to 2 more enemies", "swap+arrow", {"bounces": 2}),
			a("overdraw", "Overdraw", "Every 3rd arrow does double damage", "bow+up", {}, [], "overdraw")],
			[a("deadeye", "Deadeye", "Crits do triple damage", "skull+target", {"crit_mult": 1.0}),
			a("long_breath", "Long Breath", "+25% crit chance", "wind+star", {"crit_chance": 0.25})]],
			a("killing_shot", "Killing Shot", "Every 6 s, your next arrow does 300 damage", "arrow+crown", {}, [], "killing_shot")),
		_spec("trapper", "Trapper", "Automatically drop traps that damage and stun enemies", Color(0.5, 0.36, 0.14),
			a("trapper", "Trapper", "Every 7 s a trap drops at your feet: 90 damage and a 2 s stun, and what it catches takes 35% more damage for 4 s", "trap+plus", {"trap_damage": 40.0}, [t("every", "trap", {"secs_every": 7.0})]),
			[[a("barbed", "Barbed Traps", "Traps bleed 16 per second for 4 s", "trap+drop", {}, [], "trap_bleed"),
			a("burning_tar", "Burning Tar", "Traps set enemies on fire", "trap+flame", {}, [], "trap_fire")],
			[a("spare_parts", "Spare Parts", "Keep 3 more traps on the ground, and carry 3 more in the Trap Satchel", "trap+up", {"trap_cap": 3, "trap_carry": 3}),
			a("quick_setup", "Quick Setup", "Traps come 2 s sooner", "trap+clock", {"trap_cd": -2.0})],
			[a("snare_net", "Snare Net", "Traps hold enemies 2 s longer", "net+trap", {"trap_stun": 2.0}),
			a("great_keg", "Powder Keg", "Traps also explode in a blast", "flame+trap", {}, [], "trap_blast")],
			[a("lure", "Lure", "Every trap also pulls roaming zombies to it", "horn+trap", {}, [], "trap_lure"),
			a("fletcher", "Fletcher", "Every kill gives an arrow back", "arrows+trap", {}, [t("kill", "arrows", {"n": 1})])]],
			a("field_snares", "Field of Snares", "Up to 8 traps on the ground and 8 in the Trap Satchel, and each trap kill drops a new one", "net+crown", {"trap_cap": 5, "trap_carry": 3}, [], "field_snares")),
		_spec("beastmaster", "Beastmaster", "Fight with a pet that returns after falling. Choose your pet in the Armory", Color(0.34, 0.5, 0.2),
			a("beastmaster", "Beastmaster", "Your pet fights beside you and returns 15 s after falling. Choose it in the Armory.", "wolf+plus", {"wolves": 1}),
			[[a("alpha", "Alpha", "Allies do 30% more damage", "wolf+up", {"ally_damage": 0.3}),
			a("thick_fur", "Thick Fur", "Allies have 75% more health", "wolf+heart", {"ally_hp": 0.75})],
			[a("savage_bite", "Savage Bite", "Your pet's attacks stun for 0.7 s.", "tooth+star", {}, [], "wolf_stun"),
			a("scent", "Scent", "Enemies within 15 m are always marked", "wolf+eye", {}, [], "scent")],
			[a("second_wolf", "Second Beast", "One more pet at your side.", "wolf+star", {"wolves": 1}),
			a("hawk", "Hunting Hawk", "Every 2.5 s a hawk strikes a nearby enemy", "feather+arrow", {}, [t("every", "hawk", {"secs_every": 2.5})])],
			[a("pack_tactics", "Pack Tactics", "+30% damage to enemies near your allies", "claw+plus", {}, [], "pack_tactics"),
			a("bond", "Blood Bond", "Heal 5 whenever one of your allies kills", "heart+wolf", {}, [], "bond")]],
			a("wolf_pack", "The Pack", "One more pet joins you. Every 20 s, your pets use their ability.", "moon+crown", {"wolves": 1}, [t("every", "pack_call", {"secs_every": 20.0})])),
	]}


static func _heavy() -> Dictionary:
	return {"core": [
		[a("banded", "Banded Shield", "Iron bands: blocks 25% more", "shield_round+up", {"shield": 0.25}, [t("take", "shield_up")]),
		a("heavy_swing", "Heavy Swing", "+35% melee damage", "mace+up", {"melee_damage": 0.35})],
		[a("thick_hide", "Thick Hide", "+45 max health", "heart+shield", {"max_hp": 45.0}),
		a("shockwave", "Shockwave", "Double knockback, and 20% chance to stun", "quake+mace", {"knock": 1.0}, [t("hit", "stun", {"chance": 0.2, "secs": 1.0})])],
		[a("thorns", "Thorns", "Melee attackers take 20 damage", "claw+shield", {"thorns": 20.0}),
		a("second_wind", "Second Wind", "Heal 5 per kill", "wind+heart", {}, [t("kill", "heal", {"n": 5.0})])],
	], "specs": [
		_spec("guardian", "Guardian", "Shield Dome reduces damage for you and nearby allies. You also share damage taken by allies close to you", Color(0.34, 0.38, 0.46),
			a("guardian", "Guardian", "Iron shield, and Shield Dome: you and nearby allies take 60% less damage for 3 s. Friends near you take 25% less, and you bear part of it", "shield_rect+up", {"shield": 0.2, "cover": 0.25, "cover_radius": 8.0}, [t("take", "shield_max")]),
			[[a("take_the_blow", "Take the Blow", "Friends near you take 20% less, and get back up twice as fast", "shield_rect+heart", {"cover": 0.2}, [], "rescuer"),
			a("second_skin", "Second Skin", "+60 max health", "helm+heart", {"max_hp": 60.0})],
			[a("long_dome", "Long Dome", "The dome lasts 3 s longer", "shield_rect+clock", {"dome_time": 3.0}),
			a("wide_dome", "Wide Dome", "The dome reaches 4 m further", "shield_rect+plus", {"dome_radius": 4.0})],
			[a("challenge", "Challenge", "Raising the dome draws every enemy around to you", "shout+shield", {}, [], "dome_taunt"),
			a("hold_line", "Hold the Line", "Take 25% less damage, but 5% slower", "banner+helm", {"damage_taken": -0.25, "speed": -0.05})],
			[a("block_stuns", "Crushing Block", "Blocking stuns the attacker for 0.8 s", "shield+star", {}, [t("block", "stun_attacker", {"secs": 0.8})]),
			a("block_heals", "Faith in Iron", "Blocking heals 4", "shield+heart", {}, [t("block", "heal", {"n": 4.0})])]],
			a("aegis", "Aegis", "The dome also heals everyone inside by 30, and comes back 25% sooner", "helm+crown", {"art_cd": -0.25}, [], "aegis")),
		_spec("warpriest", "Warpriest", "Regenerate health throughout the fight", Color(0.76, 0.6, 0.2),
			a("warpriest", "Warpriest", "Heal 1 health per second", "cross+heart", {"regen": 1.0}),
			[[a("blessing", "Blessing", "Heal 0.5 more per second", "sun+heart", {"regen": 0.5}),
			a("healing_hands", "Healing Hands", "Heal 3 per kill", "hand+heart", {}, [t("kill", "heal", {"n": 3.0})])],
			[a("holy_fire", "Holy Fire", "Melee sets enemies on fire", "flame+cross", {}, [t("hit", "ignite")]),
			a("smite", "Smite", "Every 5th hit calls lightning", "bolt+cross", {}, [t("hit", "thunder", {"nth": 5})])],
			[a("consecrate", "Consecrate", "Every 6 s, burn enemies within 4.5 m", "sun+flame", {}, [t("every", "burn_around", {"secs_every": 6.0, "r": 4.5})]),
			a("shield_faith", "Shield of Faith", "Under 30% health: no damage for 3 s, every 50 s", "shield+cross", {}, [t("low", "guard", {"secs": 3.0, "cd": 50.0})])],
			[a("prayer", "Prayer", "Every 30 s, an Angel joins you for 10 s", "wings+cross", {}, [t("every", "power", {"secs_every": 30.0, "id": "angel", "time": 10.0})]),
			a("zeal", "Zeal", "+30% melee speed", "cross+wind", {"melee_rate": 0.3})]],
			a("divine_wrath", "Divine Wrath", "Every 15 s, lightning strikes and ignites all enemies within 12 m", "bolt+crown", {}, [t("every", "thunder_all", {"secs_every": 15.0, "r": 12.0, "ignite": true})])),
		_spec("warlord", "Warlord", "Swing in a wider arc and strike more enemies with each blow", Color(0.56, 0.24, 0.14),
			a("warlord", "Warlord", "Swings are much wider and hit 2 more", "mace+spiral", {"melee_cone": 40.0, "melee_hits": 2, "knock": 0.5}),
			[[a("great_swing", "Great Swing", "+35% melee damage", "hammer+up", {"melee_damage": 0.35}),
			a("swift_arm", "Swift Arm", "+30% melee speed", "hammer+clock", {"melee_rate": 0.3})],
			[a("aftershock", "Aftershock", "Every 3rd hit makes a shockwave", "quake+plus", {}, [t("hit", "blast", {"nth": 3, "r": 3.2, "dmg": 35.0})]),
			a("stomp", "Stomp", "Every 10 s, slow all around you for 3 s", "boot+quake", {}, [t("every", "slow_around", {"secs_every": 10.0, "r": 6.0, "secs": 3.0})])],
			[a("war_horn", "War Horn", "Every 15 s, stun enemies within 6 m", "horn+up", {}, [t("every", "stun_around", {"secs_every": 15.0, "r": 6.0, "secs": 1.5, "sound": "hammer"})]),
			a("crush", "Crush", "30% chance to stun on hit", "hammer+star", {}, [t("hit", "stun", {"chance": 0.3, "secs": 1.0})])],
			[a("war_banner", "War Banner", "Every 30 s, a spirit soldier fights with you for 15 s", "banner+ghost", {}, [t("every", "summon", {"secs_every": 30.0, "kind": "ghost", "n": 1, "secs": 15.0})]),
			a("sunder", "Sunder", "Hits mark enemies: +30% damage for 4 s", "axe+target", {}, [t("hit", "mark", {"mult": 1.3, "secs": 4.0})])]],
			a("earthbreaker", "Earthbreaker", "Every fifth connecting swing shakes the ground: 60 damage and stun in 7 m", "quake+crown", {}, [t("melee_swing", "quake", {"nth": 5, "r": 7.0, "dmg": 60.0})])),
	]}


static func _chivalry() -> Dictionary:
	return {"core": [
		[a("lance_mastery", "Lance Mastery", "+30% melee damage", "lance+up", {"melee_damage": 0.3}),
		a("swift_steed", "Swift Steed", "+25% riding speed", "horse+wind", {"horse_speed": 0.25})],
		[a("stable_bond", "Stable Bond", "Horse needs 4 fewer kills", "horseshoe+skull", {"horse_kills": -4}),
		a("long_ride", "Long Ride", "+12 s of riding", "horseshoe+clock", {"horse_time": 12.0})],
		[a("couched", "Couched Lance", "Double melee damage while riding", "lance+horse", {}, [], "couched"),
		a("barding", "Armored Barding", "Take 40% less damage while riding", "horse+shield", {"riding_armor": -0.4})],
	], "specs": [
		_spec("lancer", "Lancer", "Gain lance reach and deal more melee damage while mounted", Color(0.6, 0.16, 0.14),
			a("lancer", "Lancer", "+1 m lance reach, +40% melee damage while riding, and kills heal 2", "lance+star", {"melee_reach": 1.0, "riding_damage": 0.4}, [t("kill", "heal", {"n": 2.0})]),
			[[a("spur", "Spur", "+20% riding speed", "horse+up", {"horse_speed": 0.2}),
			a("long_lance", "Long Lance", "+1 m melee reach", "lance+plus", {"melee_reach": 1.0})],
			[a("impale", "Impale", "Thrusts hit 3 more enemies", "lance+skull", {"melee_hits": 3}),
			a("joust", "Joust", "+35% crit chance while riding", "target+lance", {"riding_crit": 0.35})],
			[a("bowl_over", "Bowl Over", "Trampled enemies are stunned for 1.5 s", "horseshoe+star", {}, [t("trample", "stun", {"secs": 1.5})]),
			a("heavy_hooves", "Heavy Hooves", "Trample twice as hard", "horseshoe+up", {"trample": 1.0})],
			[a("charge", "Charge", "Mounting: +50% speed for 4 s", "wind+horse", {}, [t("mount", "buff", {"stat": "horse_speed", "val": 0.5, "secs": 4.0, "key": "charge"})]),
			a("run_down", "Run Them Down", "Riding kills normal zombies outright, and each kill adds 1 s", "skull+horse", {}, [], "war_horse")]],
			a("unstoppable", "Unstoppable Charge", "While riding you take no damage, and trampling kills regular enemies except Beasts", "horse+crown", {}, [], "unstoppable")),
		_spec("paladin", "Paladin", "Regenerate health, heal faster in the saddle and heal again when mounting", Color(0.8, 0.66, 0.26),
			a("paladin", "Paladin", "Heal 1 per second, twice that while riding, and 10 on mounting", "sun+horse", {"regen": 1.0, "riding_regen": 1.0}, [t("mount", "heal", {"n": 10.0})]),
			[[a("lay_hands", "Lay on Hands", "Heal 2 per kill", "hand+cross", {}, [t("kill", "heal", {"n": 2.0})]),
			a("holy_armor", "Holy Armor", "Take 15% less damage", "helm+cross", {"damage_taken": -0.15})],
			[a("smite_undead", "Smite the Undead", "Melee sets enemies on fire", "flame+lance", {}, [t("hit", "ignite")]),
			a("aura", "Aura of Dread", "Every 8 s, slow enemies within 6 m", "sun+skull", {}, [t("every", "slow_around", {"secs_every": 8.0, "r": 6.0, "secs": 3.0})])],
			[a("blessed_rally", "Blessed Rally", "Mounting and dismounting stun all around you", "horn+cross", {}, [t("mount", "stun_around", {"r": 7.0, "secs": 1.5}), t("dismount", "stun_around", {"r": 7.0, "secs": 1.5})]),
			a("flaming_trail", "Flaming Trail", "While riding, you leave burning ground", "flame+horseshoe", {}, [t("every", "poison", {"secs_every": 0.7, "riding": true})])],
			[a("spirit_knight", "Spirit Knight", "Under 30% health: a spirit knight fights for you, every 45 s", "ghost+cross", {}, [t("low", "summon", {"kind": "ghost", "n": 1, "secs": 15.0, "cd": 45.0})]),
			a("endurance", "Endurance", "+12 s of riding", "horse+clock", {"horse_time": 12.0})]],
			a("sacred_steed", "Sacred Steed", "The horse comes 60 s after your last ride, without kills, and heals 2 per second", "sun+crown", {"riding_regen": 2.0}, [], "sacred_steed")),
		_spec("horse_archer", "Horse Archer", "Unlock ranged weapons. Gain ranged damage and deal even more while riding", Color(0.22, 0.46, 0.3),
			a("horse_archer", "Horse Archer", "Unlocks ranged weapons: a Short Bow, 30 arrows, 2 arrows back per kill, +20% ranged damage, and 20% more while riding", "bow+horse", {"ranged_damage": 0.2, "riding_ranged": 0.2}, [t("take", "arrows", {"n": 30}), t("take", "weapon", {"id": "bow"}), t("kill", "arrows", {"n": 2})], "ranged_ok"),
			[[a("swift_quiver", "Swift Quiver", "+25% firing speed", "arrows+clock", {"ranged_rate": 0.25}),
			a("saddle_bags", "Saddle Bags", "Carry 30 more arrows, and get 20 now", "arrows+horseshoe", {"max_arrows": 30}, [t("take", "arrows", {"n": 20})])],
			[a("mounted_aim", "Mounted Aim", "+50% ranged damage while riding", "target+horse", {"riding_ranged": 0.5}),
			a("dismounted", "Skirmisher", "+30% ranged damage", "bow+up", {"ranged_damage": 0.3})],
			[a("horse_pierce", "Piercing Bolts", "Arrows pass through 2 enemies", "arrow+horse", {"pierce": 2}),
			a("horse_twin", "Double Nock", "Each shot fires a second arrow", "arrows+star", {}, [], "twin_shot")],
			[a("fire_quiver", "Fire Quiver", "Arrows shot while riding set enemies on fire", "flame+arrow", {}, [], "riding_fire"),
			a("skip_shot", "Skip Shot", "Arrows bounce to 2 more enemies", "swap+horse", {"bounces": 2})]],
			a("parthian", "Parthian Volley", "While riding, every 3 s a volley of 5 arrows hits nearby enemies", "arrows+crown", {}, [t("every", "volley", {"secs_every": 3.0, "n": 5, "riding": true})])),
	]}


static func _magician() -> Dictionary:
	return {"core": [
		[a("deep_well", "Deep Well", "+60 max mana", "orb+plus", {"mana": 60.0}),
		a("flow", "Flow", "Mana refills 50% faster", "drop+clock", {"mana_regen": 0.5})],
		[a("arcane_focus", "Arcane Focus", "+30% spell damage, but bolts cost 15% more", "staff+up", {"spell_damage": 0.3, "spell_cost": 0.15}),
		a("quick_cast", "Quick Cast", "+30% casting speed", "staff+clock", {"spell_rate": 0.3})],
		[a("mana_shield", "Mana Shield", "Half of the damage drains mana instead", "orb+shield", {}, [], "mana_shield"),
		a("blink_step", "Light Step", "+18% move speed", "blink+boot", {"speed": 0.18})],
	], "specs": [
		_spec("necromancer", "Necromancer", "Periodically summon a skeleton to fight beside you", Color(0.26, 0.42, 0.22),
			a("necromancer", "Necromancer", "Every 30 s, a skeleton fights for you for 20 s", "skull+plus", {}, [t("every", "summon", {"secs_every": 30.0, "kind": "skeleton", "n": 1, "secs": 20.0, "soon": true})]),
			[[a("bone_armor", "Bone Armor", "+20 health, and allies have 30% more", "bones+shield", {"max_hp": 20.0, "ally_hp": 0.3}),
			a("reanimate", "Reanimate", "15% of your kills rise as skeletons", "skull+up", {}, [t("kill", "raise", {"chance": 0.15, "secs": 12.0})])],
			[a("legion", "Bone Legion", "Skeletons come in pairs", "bones+plus", {"summon_extra": 1}),
			a("long_unlife", "Long Unlife", "Allies last 50% longer", "skull+clock", {"ally_time": 0.5})],
			[a("corpse_blast", "Corpse Blast", "Your fallen skeletons burst for a little damage", "flame+bones", {}, [], "corpse_blast"),
			a("dark_pact", "Dark Pact", "Allies do 25% more damage", "book+skull", {"ally_damage": 0.25})],
			[a("life_tap", "Life Tap", "Kills give 3 health and 5 mana", "drop+orb", {}, [t("kill", "heal", {"n": 3.0}), t("kill", "mana", {"n": 5.0})]),
			a("bone_cage", "Bone Cage", "Every 15 s, stun enemies within 5 m", "bones+net", {}, [t("every", "stun_around", {"secs_every": 15.0, "r": 5.0, "secs": 1.0})])]],
			a("army_dead", "Army of the Dead", "Every 35 s, 3 skeletons rise around you. Up to 6 allies", "bones+crown", {"ally_cap": 2}, [t("every", "summon", {"secs_every": 35.0, "kind": "skeleton", "n": 3, "secs": 20.0})])),
		_spec("elementalist", "Elementalist", "Staff bolts cycle through fire, frost and lightning", Color(0.2, 0.42, 0.74),
			a("elementalist", "Elementalist", "Bolts cycle through fire, frost and lightning", "flame+snow", {}, [], "elements"),
			[[a("scorch", "Scorch", "Burns do double damage", "flame+up", {"burn_damage": 1.0}),
			a("deep_freeze", "Deep Freeze", "Bolts have a 25% chance to freeze for 1 s", "snow+star", {}, [t("shot", "stun", {"chance": 0.25, "secs": 1.0})])],
			[a("meteor", "Meteor", "Every 4th bolt is a large blast", "orb+flame", {}, [], "meteor"),
			a("chain", "Chain Lightning", "All bolts jump to 2 more enemies", "bolt+chain", {"bounces": 2})],
			[a("surge", "Mana Surge", "Kills give 8 mana", "orb+skull", {}, [t("kill", "mana", {"n": 8.0})]),
			a("focus_lens", "Focus Lens", "Bolts cost 35% less", "eye+orb", {"spell_cost": -0.35})],
			[a("storm_caller", "Storm Caller", "Every 6 s, lightning strikes near you", "bolt+clock", {}, [t("every", "thunder", {"secs_every": 6.0})]),
			a("overload", "Overload", "+40% spell damage, but bolts cost 25% more", "bolt+up", {"spell_damage": 0.4, "spell_cost": 0.25})]],
			a("cataclysm", "Cataclysm", "Every 20 s, a firestorm hits all enemies within 18 m", "sun+crown", {}, [t("every", "cataclysm", {"secs_every": 20.0, "r": 18.0, "dmg": 70.0})])),
		_spec("illusionist", "Illusionist", "Mirror Swap moves you forward and leaves a decoy that draws enemies before bursting", Color(0.5, 0.26, 0.62),
			a("illusionist", "Illusionist", "Unlocks Mirror Swap: vanish and reappear 9 m ahead. A decoy stays behind, draws enemies, then bursts", "mirror+blink", {}, [], "art_swap"),
			[[a("twin_decoy", "Twin Image", "Each swap leaves two decoys", "mirror+star", {"swap_decoys": 1.0}),
			a("long_step", "Long Step", "Swap reaches 6 m further", "blink+up", {"swap_range": 6.0})],
			[a("bigger_burst", "Bigger Burst", "Decoys burst for 60 more, and further", "flame+mirror", {"swap_burst": 60.0, "swap_radius": 1.5}),
			a("lasting_image", "Lasting Image", "Decoys last 3 s longer, and take twice as much to break", "mirror+clock", {"swap_decoy_time": 3.0, "ally_hp": 1.0})],
			[a("quick_mirror", "Quick Mirror", "Swap is ready 35% sooner", "mirror+wind", {"art_cd": -0.35}),
			a("fade", "Fade", "After a swap, nothing sees you for 2.5 s", "ghost+invisible", {}, [], "swap_fade")],
			[a("stunning_burst", "Stunning Burst", "Bursts stun what they hit for 1.5 s", "star+mirror", {}, [], "swap_stun"),
			a("dazzle", "Dazzle", "Each swap makes enemies within 10 m forget you", "star+spiral", {}, [], "swap_forget")]],
			a("mirror_legion", "Mirror Legion", "Each swap also calls 3 mirror images that cast bolts at enemies for 8 s", "mirror+crown", {"ally_cap": 3}, [], "swap_legion")),
	]}


static func _commander() -> Dictionary:
	return {"core": [
		[a("command_training", "Drilled Strikes", "+15% melee, ranged and spell damage", "sword+up", {"melee_damage": 0.15, "ranged_damage": 0.15, "spell_damage": 0.15}),
		a("officers_boots", "Officer's Boots", "+10% movement speed", "boot+up", {"speed": 0.1})],
		[a("officers_coat", "Officer's Coat", "+25 max health", "heart+up", {"max_hp": 25.0}),
		a("composure", "Composure", "Take 8% less damage; Command is ready 20% sooner before Last Command", "shield+up", {"damage_taken": -0.08}, [], "quick_command")],
		[a("supply_lines", "Supply Lines", "Heal 3 per kill", "heart+horn", {}, [t("kill", "heal", {"n": 3.0})]),
		a("trained_retinue", "Trained Retinue", "Summons have 25% more health and damage", "ghost+up", {"ally_hp": 0.25, "ally_damage": 0.25})]
	], "specs": [
		_spec("warlock", "Warlock", "Fight with a War Staff that periodically fires a piercing bolt. Command summons a Magician", Color(0.55, 0.32, 0.85),
			a("warlock", "Warlock", "Your only weapon becomes a War Staff. Every fifth attack fires an empowered bolt instead of striking: 45 base damage, pierces one enemy and staggers for 0.8 s. Command summons a Magician for 16 s", "staff", {}, [], "warlock"),
			[[a("war_channel", "War Channel", "+25% War Staff and bolt damage", "staff+up", {"melee_damage": 0.25, "spell_damage": 0.25}),
			a("war_cadence", "War Cadence", "+20% attack speed", "staff+clock", {"melee_rate": 0.2})],
			[a("arcane_retinue", "Arcane Retinue", "Magicians deal 35% more damage", "ghost+bolt", {"ally_damage": 0.35}),
			a("long_retinue", "Long Retinue", "Summons stay 25% longer", "ghost+clock", {"ally_time": 0.25})],
			[a("war_ward", "War Ward", "Take 12% less damage", "shield+staff", {"damage_taken": -0.12}),
			a("arcane_reach", "Spellbreaker", "+0.7 m staff reach; fifth-hit bolts pierce two enemies", "staff+plus", {"melee_reach": 0.7}, [], "war_shatter")],
			[a("storm_training", "Storm Conductor", "Fifth-hit bolts chain to two nearby enemies for 70% damage", "bolt+up", {}, [], "war_echo"),
			a("arcane_recovery", "Arcane Recovery", "Heal 1 per second", "heart+clock", {"regen": 1.0})]],
			a("last_command_warlock", "Last Command", "Replaces Command: an 8 s storm follows you within 11 m. Every enemy inside takes 12 damage a second and is slowed, lightning strikes one of them twice a second for 35 around it, and a Magician joins you for 16 s. 35 s cooldown", "", {}, [], "last_command")),
		_spec("gunner", "Gunner", "Shoot a Musket or strike with its bayonet. Command summons an Artificer", Color(0.64, 0.46, 0.23),
			a("gunner", "Gunner", "Your only weapon becomes a Musket. Fire shoots; the melee button thrusts its bayonet. Command summons a torch-wielding Artificer for 16 s", "crossbow", {}, [], "gunner"),
			[[a("powder_charge", "Powder Charge", "+25% musket damage", "crossbow+up", {"ranged_damage": 0.25}),
			a("quick_reload", "Quick Reload", "+20% shooting rate", "crossbow+clock", {"ranged_rate": 0.2})],
			[a("bayonet_drill", "Bayonet Drill", "+20% melee damage; bayonet hits stagger for 0.6 s", "spear+up", {"melee_damage": 0.2}, [], "bayonet_stagger"),
			a("gun_coat", "Padded Coat", "+25 max health", "heart+up", {"max_hp": 25.0})],
			[a("veteran_gunners", "Veteran Artificers", "Summons deal 35% more damage and last 25% longer", "ghost+up", {"ally_damage": 0.35, "ally_time": 0.25}),
			a("steady_barrel", "Steady Barrel", "+20% range and shot speed", "target+up", {"ranged_power": 0.2})],
			[a("powder_reserve", "Piercing Powder", "+10% shooting rate; musket shots pierce one extra enemy", "arrows+clock", {"ranged_rate": 0.1, "pierce": 1.0}),
			a("field_rations", "Field Rations", "Heal 1 per second", "heart+clock", {"regen": 1.0})]],
			a("last_command_gunner", "Last Command", "Replaces Command: choose an 18 m radius. Warns everyone for 4 s, bombards enemies for 5 s, leaving 8 s fire zones (10 damage/s; no stacking), and an Artificer joins you for 16 s. 35 s cooldown", "", {}, [], "last_command")),
		_spec("vanguard", "Vanguard", "Gain health and take less damage. Command summons Infantry and grants nearby allies speed", Color(0.78, 0.57, 0.18),
			a("vanguard", "Vanguard", "+30 max health, take 10% less damage. Carry an off-hand banner. Command gives nearby allies +25% speed for 6 s and calls an Infantry for 16 s", "banner", {"max_hp": 30.0, "damage_taken": -0.1}, [], "vanguard"),
			[[a("hold_line", "Hold the Line", "Take 12% less damage", "shield+banner", {"damage_taken": -0.12}),
			a("forward", "Forward", "+12% speed", "boot+banner", {"speed": 0.12})],
			[a("banner_reach", "Close Ranks", "Rally reaches 16 m instead of 12 m", "banner+plus", {}, [], "banner_reach"),
			a("iron_retinue", "Iron Retinue", "Summons have 40% more health and last 25% longer", "ghost+heart", {"ally_hp": 0.4, "ally_time": 0.25})],
			[a("vanguard_steel", "Vanguard Steel", "+25% melee damage", "sword+up", {"melee_damage": 0.25}),
			a("vanguard_vigor", "Vanguard Vigor", "+30 max health", "heart+up", {"max_hp": 30.0})],
			[a("rally_recovery", "Rally Recovery", "Command and Last Command also heal living allies within rally range by 20", "heart+clock", {}, [], "rally_recovery"),
			a("infantry_drill", "Infantry Drill", "Summons deal 30% more damage", "ghost+sword", {"ally_damage": 0.3})]],
			a("last_command_vanguard", "Last Command", "Replaces Command: revive nearby allies with lives remaining, heal 35, grant speed and 20% damage for 8 s, and summon two Infantry and a Ranger for 20 s. 35 s cooldown", "", {}, [], "last_command"))
	]}


## The Bandit vanishes before it does anything else. Into the Shadows is its ability from the start and
## stays; each path adds something of its own on a second button (BanditKit), and the tree sharpens that.
static func _bandit() -> Dictionary:
	var plum := Color(0.48, 0.23, 0.36)
	return {"core": [
		[a("sly_hands", "Sly Hands", "Attack 15% faster", "hand+clock", {"melee_rate": 0.15, "ranged_rate": 0.15}),
		a("light_purse", "Light Purse", "+10% move speed", "boot+up", {"speed": 0.1})],
		[a("long_shadows", "Long Shadows", "All your invisibility lasts 2 s longer, and Dagger Fan hides you for 2 s", "moon+clock", {"shadow_time": 2.0}),
		a("ambusher", "Ambusher", "+60% damage on unaware enemies or from behind", "dagger+up", {"backstab": 0.6})],
		[a("cutpurse", "Cutpurse", "Each kill heals 3", "heart+dagger", {}, [t("kill", "heal", {"n": 3.0})]),
		a("slippery", "Slippery", "15% chance to avoid any hit", "boot+eye_closed", {"dodge": 0.15})],
	], "specs": [
		_spec("thief", "Thief", "Steal takes you to the nearest foe, turns you invisible and disarms them with a strike", plum,
			a("thief_entry", "Thief", "Unlocks Steal, a second ability beside Into the Shadows: appear in front of the nearest foe within 14 m, turn invisible, strike, and knock their weapon to the ground", "hand+dagger", {}, [], "art_steal"),
			[[a("long_reach", "Long Reach", "Steal reaches 6 m further", "hand+up", {"steal_range": 6.0}),
			a("nimble", "Nimble", "Steal comes back 25% sooner", "hand+clock", {"art_cd": -0.25})],
			[a("heavy_hand", "Heavy Hand", "Steal strikes 60% harder", "hand+up", {"steal_damage": 0.6}),
			a("pocket_sand", "Pocket Sand", "Steal stuns its target for 1.5 s", "star+hand", {}, [], "steal_stun")],
			[a("slip_away", "Slip Away", "After a Steal, +35% speed for 3 s", "boot+hand", {}, [], "steal_dash"),
			a("light_step", "Light Step", "Invisibility after a Steal lasts 2 s longer", "moon+hand", {"steal_hide": 2.0})],
			[a("unseen_blade", "Unseen Blade", "+40% damage on unaware enemies or from behind", "dagger+eye_closed", {"backstab": 0.4}),
			a("fence", "Fence", "A weapon stolen from a creature goes straight to your hand, even when both are full: the one you hold drops", "hand+plus", {}, [], "steal_keep")]],
			a("grand_larceny", "Grand Larceny", "Steal also strikes and disarms every foe within 4 m of its target", "hand+crown", {}, [], "steal_all")),
		_spec("mercenary", "Mercenary", "Nightfall turns allies invisible and blinds enemies inside its dome", plum,
			a("mercenary_entry", "Mercenary", "Unlocks Nightfall, a second ability beside Into the Shadows: a dome of night for 8 s. You and friends inside are invisible, and stay so 1.5 s after leaving; enemies inside barely see", "moon+shield", {}, [], "art_nightfall"),
			[[a("wide_night", "Wide Night", "The dome is 2 m wider", "moon+up", {"night_radius": 2.0}),
			a("long_night", "Long Night", "The dome lasts 3 s longer", "moon+clock", {"night_time": 3.0})],
			[a("paid_in_full", "Paid in Full", "+25% damage while inside your dome", "sword+moon", {}, [], "night_damage"),
			a("hired_blades", "Hired Blades", "Friends inside your dome take 20% less damage", "shield+moon", {}, [], "night_guard")],
			[a("pitch_black", "Pitch Black", "Enemies inside your dome are slowed", "wind+moon", {}, [], "night_slow"),
			a("on_contract", "On Contract", "Nightfall comes back 25% sooner", "moon+clock", {"art_cd": -0.25})],
			[a("night_watch", "Night Watch", "You and friends inside heal 2 health a second", "heart+moon", {}, [], "night_heal"),
			a("cover_of_dark", "Cover of Dark", "Invisibility lingers 2 s longer after leaving the dome", "invisible+moon", {"night_linger": 2.0})]],
			a("endless_night", "Endless Night", "Your dome follows you, and lasts 4 s longer", "moon+crown", {"night_time": 4.0}, [], "night_follow")),
		_spec("highwayman", "Highwayman", "Dagger Fan throws knives in an arc. Kills can drop supplies", plum,
			a("highwayman_entry", "Highwayman", "Unlocks Dagger Fan, a second ability beside Into the Shadows: throw five knives in a fan. Plunder: 15% of your kills leave food, arrows or a potion", "dagger+burst", {"plunder": 0.15}, [], "art_fan"),
			[[a("more_blades", "More Blades", "Two more knives in each fan", "dagger+plus", {"fan_knives": 2.0}),
			a("honed", "Honed", "Knives hit 30% harder", "dagger+up", {"fan_damage": 0.3})],
			[a("serrated", "Serrated", "Knives make enemies bleed", "drop+dagger", {}, [], "fan_bleed"),
			a("quick_draw", "Quick Draw", "Dagger Fan comes back 25% sooner", "dagger+clock", {"art_cd": -0.25})],
			[a("rich_pickings", "Rich Pickings", "Plunder from 10% more of your kills", "crown+plus", {"plunder": 0.1}),
			a("stand_deliver", "Stand and Deliver", "Knives slow what they hit for 2 s", "wind+dagger", {}, [], "fan_slow")],
			[a("ricochet_knives", "Ricochet", "Each knife bounces on to one more enemy", "swap+dagger", {"fan_bounces": 1.0}),
			a("point_blank", "Point Blank", "Knives hit 50% harder within 6 m", "target+dagger", {}, [], "fan_close")]],
			a("dead_or_alive", "Dead or Alive", "Every Dagger Fan throws a second fan a moment later", "dagger+crown", {}, [], "fan_twice")),
	]}

static func _cartographer() -> Dictionary:
	var azure := Color(0.25, 0.56, 0.82)
	return {"core": [
		[a("good_boots", "Good Boots", "+10% move speed", "boot+up", {"speed": 0.1}),
		a("field_kit", "Field Kit", "+20 max health", "heart+up", {"max_hp": 20.0})],
		[a("fourth_marker", "Fourth Marker", "One more beacon at a time", "beacon+plus", {"beacons": 1.0}),
		a("long_lines", "Long Lines", "Beacons link 8 m further apart", "link+up", {"link_range": 8.0})],
		[a("bright_lamps", "Bright Lamps", "Beacon light reaches 2 m further", "beacon+up", {"beacon_radius": 2.0}),
		a("mending_paths", "Mending Paths", "The lines heal 2 more health a second", "heart+link", {"line_heal": 2.0})],
	], "specs": [
		_spec("star_reader", "Star Reader", "Link Star Stones into a constellation that boosts allied damage and strikes enemies inside", azure,
			a("star_reader_entry", "Star Reader", "Your beacons are Star Stones. Three stones linked to each other hold a constellation: you and friends inside deal 20% more damage, and every 2 s starlight strikes each enemy inside for 22, and each within 5 m of any stone", "star+beacon", {}, [], "art_stars"),
			[[a("bright_signs", "Bright Signs", "Friends inside deal 15% more damage again", "sword+star", {"star_bonus": 0.15}),
			a("quick_stars", "Quick Stars", "Starlight strikes every 1.5 s", "star+clock", {}, [], "quick_stars")],
			[a("guiding_star", "Guiding Star", "Friends inside take 15% less damage", "shield+star", {}, [], "stars_guard"),
			a("heavy_light", "Heavy Light", "Starlight strikes 60% harder", "star+up", {"star_power": 0.6})],
			[a("north_star", "North Star", "Friends inside heal 2 health a second", "heart+star", {}, [], "stars_heal"),
			a("dazzle", "Dazzle", "Starlight slows what it strikes for 1 s", "wind+star", {}, [], "star_slow")],
			[a("star_lines", "Star Lines", "Starlight also strikes enemies on the line between any two linked stones", "link+star", {}, [], "star_lines"),
			a("astrolabe", "Astrolabe", "Star Stones come back 30% sooner", "compass+clock", {"art_cd": -0.3})]],
			a("falling_star", "Falling Star", "Every 6 s a star falls on the toughest enemy inside: 120 damage within 3 m and a 1 s stun", "star+crown", {}, [], "falling_star")),
		_spec("worlds_traveler", "Worlds Traveler", "Link Waygates so allies can teleport between them and gain speed on arrival", azure,
			a("worlds_traveler_entry", "Worlds Traveler", "Your beacons are Waygates. You and friends step into one to come out of the next linked gate with 30% more speed for 2 s, striking what is within 3 m for 25. Each traveller can pass again after 3 s. Every 2 s each linked gate lashes the nearest enemy within 8 m for 30", "waygate", {}, [], "art_gates"),
			[[a("light_luggage", "Light Luggage", "Travel gives 50% more speed instead", "boot+waygate", {"gate_speed": 0.2}),
			a("open_roads", "Open Roads", "Pass again after 1.5 s", "waygate+clock", {"gate_rest": -1.5})],
			[a("grand_arrival", "Grand Arrival", "Arriving strikes 30 harder, and everything within 4.5 m", "burst+waygate", {}, [], "gate_burst"),
			a("veiled_passage", "Veiled Passage", "Arriving turns you invisible for 2 s", "invisible+waygate", {}, [], "gate_hide")],
			[a("restful_road", "Restful Road", "Each passage heals 15", "heart+waygate", {"gate_heal": 15.0}),
			a("many_doors", "Many Doors", "One more gate at a time", "waygate+plus", {"beacons": 1.0})],
			[a("far_gates", "Far Gates", "Gates link 12 m further apart", "link+up", {"link_range": 12.0}),
			a("gatewright", "Gatewright", "Waygates come back 30% sooner", "waygate+clock", {"art_cd": -0.3})]],
			a("rift_road", "Rift Road", "Enemies that step into a gate are thrown out of the farthest one, stunned for 2 s", "waygate+crown", {}, [], "rift_road")),
		_spec("pathfinder", "Pathfinder", "Place beacons on new ground to uncover equipment only you can use", azure,
			a("pathfinder_entry", "Pathfinder", "A beacon planted 15 m or more from your last find unearths a Pathfinder find, once every 30 s: the Machete, the Bolas or the Wayfinder's Lantern. Only Pathfinders can use them. +20% melee damage", "compass+beacon", {"melee_damage": CartographerKit.PATH_DAMAGE}, [], "art_finds"),
			[[a("keen_eye", "Keen Eye", "A find every 22 s", "eye+clock", {"find_rest": -8.0}),
			a("wanderer", "Wanderer", "Finds need only 8 m of new ground", "boot+compass", {"find_gap": -7.0})],
			[a("trail_hardened", "Trail-Hardened", "+25 max health", "heart+up", {"max_hp": 25.0}),
			a("light_pack", "Light Pack", "+12% move speed", "boot+up", {"speed": 0.12})],
			[a("wild_lore", "Wild Lore", "Beacons mark enemies 6 m further", "eye+beacon", {"mark_range": 6.0}),
			a("trail_rations", "Trail Rations", "Each find comes with food", "heart+compass", {}, [], "find_food")],
			[a("old_steel", "Old Steel", "The Machete and Bolas hit 25% harder", "machete+up", {"find_damage": 0.25}),
			a("long_wick", "Long Wick", "The Lantern burns 10 s longer", "lantern+clock", {"lantern_time": 10.0})]],
			a("lost_wonders", "Lost Wonders", "Every find unearths two", "compass+crown", {}, [], "find_twice")),
	]}


## The Harpooner keeps Haul on its ability button whatever its path; each path adds an ability of its
## own on a second button (HarpoonerKit), and the tree sharpens both.
static func _harpooner() -> Dictionary:
	var navy := Color(0.14, 0.3, 0.46)
	return {"core": [
		[a("salt_hardened", "Salt-Hardened", "+25 max health", "heart+up", {"max_hp": 25.0}),
		a("deckhands_stride", "Deckhand's Stride", "+10% move speed", "boot+up", {"speed": 0.1})],
		[a("long_line", "Long Line", "Haul reaches 8 m further", "chain+up", {"haul_range": 8.0}),
		a("quick_reel", "Quick Reel", "Haul comes back 25% sooner", "chain+clock", {"haul_cd": -0.25})],
		[a("barbed_irons", "Barbed Irons", "Your harpoons and Haul make what they strike bleed", "drop+harpoon", {}, [], "barbed"),
		a("whalers_eye", "Whaler's Eye", "+20% ranged damage", "harpoon+up", {"ranged_damage": 0.2})],
	], "specs": [
		_spec("reaver", "Reaver", "Boards the fight: hauls them in, and the smell of blood keeps the Reaver on its feet.", navy,
			a("reaver_entry", "Reaver", "Unlocks Blood in the Water, a second ability beside Haul: for 6 s every blow you land heals you 3, and you move 15% faster. What you Haul takes 30% more damage for 4 s", "drop+cutlass", {}, [], "art_blood"),
			[[a("reaver_frenzy", "Frenzy", "Blood in the Water lasts 3 s longer", "drop+clock", {"blood_time": 3.0}),
			a("red_sails", "Red Sails", "Blood in the Water comes back 25% sooner", "drop+wind", {"path_cd": -0.25})],
			[a("reaver_cutthroat", "Cutthroat", "+20% melee damage", "cutlass+up", {"melee_damage": 0.2}),
			a("sea_dog", "Sea Dog", "In Blood in the Water you take 15% less damage", "shield+drop", {}, [], "blood_guard")],
			[a("keelhaul", "Keelhaul", "What you Haul in is stunned 1 s longer", "star+chain", {"haul_stun": 1.0}),
			a("grapple_slam", "Grapple Slam", "Hauled to something too big to move, you land in a slam: 40 damage within 3 m", "quake+chain", {}, [], "haul_slam")],
			[a("no_quarter", "No Quarter", "Killing something you hauled takes 4 s off Haul", "skull+chain", {}, [], "haul_refund"),
			a("plunderer", "Plunderer", "12% of your kills leave food, arrows or a potion", "crown+plus", {"plunder": 0.12})]],
			a("red_tide", "Red Tide", "In Blood in the Water, every kill hauls the nearest enemy within 12 m to you", "drop+crown", {}, [], "red_tide")),
		_spec("rigger", "Rigger", "Strings the shore with rope: lines staked across the ground trip whatever crosses them.", navy,
			a("rigger_entry", "Rigger", "Unlocks Rig a Line, a second ability beside Haul: a rope staked from your feet to a point up to 14 m ahead, for 12 s. Enemies that cross it trip, stunned for 1 s and slowed for 2 s. Up to 2 lines at a time", "rope+chain", {}, [], "art_rig"),
			[[a("tarred_rope", "Tarred Rope", "Lines stand 6 s longer", "rope+clock", {"line_time": 6.0}),
			a("spare_spool", "Spare Spool", "One more line at a time", "rope+plus", {"lines": 1.0})],
			[a("barbed_line", "Barbed Line", "What trips takes 25 damage and bleeds", "drop+rope", {}, [], "line_barbs"),
			a("snare_knot", "Snare Knot", "What trips is held where it fell 1.5 s longer", "net+rope", {}, [], "line_snare")],
			[a("riggers_hands", "Rigger's Hands", "Rig a Line comes back 30% sooner", "hand+rope", {"path_cd": -0.3}),
			a("long_spool", "Long Spool", "Lines reach 8 m further", "rope+up", {"line_reach": 8.0})],
			[a("lifeline", "Lifeline", "Friends who cross one of your lines run 25% faster for 3 s", "boot+rope", {}, [], "line_speed"),
			a("crows_nest", "Crow's Nest", "+25% ranged damage within 4 m of one of your lines", "eye+rope", {}, [], "crows_nest")]],
			a("cats_cradle", "Cat's Cradle", "Each new line also ties itself to the far ends of your other lines", "rope+crown", {}, [], "cats_cradle")),
		_spec("leviathan_hunter", "Leviathan Hunter", "Hunts the biggest things in the sea: marks its quarry for everyone, and throws the Great Harpoon.", navy,
			a("leviathan_hunter_entry", "Leviathan Hunter", "Unlocks Great Harpoon, a second ability beside Haul: a heavy iron that flies through everything in its way for 90 damage, pinning each for 1.5 s, half as long for bosses. What your harpoons strike is marked for 8 s: it takes 20% more damage from everyone", "harpoon+target", {}, [], "art_great"),
			[[a("whale_oil", "Whale Oil", "+30% damage to bosses and minibosses", "skull+up", {}, [], "big_game"),
			a("hunter_steady_hands", "Steady Hands", "Your Whaler's Harpoon comes back 2 s sooner", "harpoon+clock", {"harpoon_back": -2.0})],
			[a("deep_wound", "Deep Wound", "What you mark bleeds for as long as the mark lasts", "drop+target", {}, [], "mark_bleed"),
			a("long_mark", "Long Mark", "Marks last 4 s longer", "target+clock", {"mark_time": 4.0})],
			[a("second_iron", "Second Iron", "Great Harpoon comes back 30% sooner", "harpoon+wind", {"path_cd": -0.3}),
			a("heavy_iron", "Heavy Iron", "Great Harpoon strikes 50% harder", "harpoon+plus", {"great_damage": 0.5})],
			[a("flensing", "Flensing", "Each marked enemy you kill heals you 10", "heart+target", {}, [], "flensing"),
			a("spotter", "Spotter", "You see what you mark through anything, hidden or not", "eye+target", {}, [], "mark_reveal")]],
			a("leviathans_bane", "Leviathan's Bane", "Bosses and minibosses you mark take 40% more damage instead", "harpoon+crown", {}, [], "bane")),
	]}


## The Tidecaller has one ability, fed by tide; each path makes the call its own (TidecallerKit).
static func _tidecaller() -> Dictionary:
	var sea := Color(0.18, 0.66, 0.62)
	return {"core": [
		[a("long_haft", "Long Haft", "The Trident reaches 1 m further and strikes 1 more in a line", "trident+up", {"trident_reach": TidecallerKit.LONG_HAFT_REACH, "trident_hits": float(TidecallerKit.LONG_HAFT_HITS)}),
		a("salt_skin", "Salt Skin", "+20 max health", "heart+up", {"max_hp": 20.0})],
		[a("skewer", "Skewer", "Every third Trident thrust that lands skewers: it strikes twice as hard, holds what it strikes for 0.8 s and draws 10 more tide", "trident+star", {}, [], "skewer"),
		a("tide_deep_breath", "Deep Breath", "+25 tide, and each Trident blow that lands draws 3 more tide", "wave+plus", {"mana": 25.0, "trident_tide": TidecallerKit.DEEP_BREATH_TIDE})],
		[a("brine", "Brine", "Trident blows slow what they strike for 1.5 s, and strike what is slowed 20% harder", "trident+drop", {}, [], "brine"),
		a("wave_rider", "Wave Rider", "+10% move speed", "boot+up", {"speed": 0.1})],
	], "specs": [
		_spec("tidewarden", "Tidewarden", "Tide Shell absorbs damage, refills with Trident hits and bursts when it ends", sea,
			a("tidewarden_entry", "Tidewarden", "Call the Tide becomes Tide Shell: seawater wraps you for 10 s and takes 40 harm, and a quarter of your max health more, before it breaks. Each Trident blow that lands fills it by 6. When it breaks or runs out it bursts, striking everything within 3.5 m for 35 and throwing it back", "shell", {}, [], "art_shell"),
			[[a("thick_shell", "Thick Shell", "The shell takes 25 more harm", "shell+up", {"shell_hp": TidecallerKit.SHELL_THICK}),
			a("coral_barbs", "Coral Barbs", "While the shell holds, whatever strikes you takes 8 damage", "shell+skull", {}, [], "coral_barbs")],
			[a("steady_footing", "Steady Footing", "While the shell holds, nothing can stun you, hold you, drag you or knock you back", "shell+boot", {}, [], "steady_footing"),
			a("salt_mend", "Salt Mend", "While the shell holds, each Trident blow that lands heals you 3", "heart+trident", {}, [], "salt_mend")],
			[a("breakwater", "Breakwater", "The burst stuns what it strikes for 1 s", "wave+star", {}, [], "breakwater"),
			a("high_surge", "High Surge", "The burst reaches 2 m further and strikes 50% harder", "wave+up", {}, [], "high_surge")],
			[a("quick_tide", "Quick Tide", "Tide Shell comes back 30% sooner", "shell+clock", {"art_cd": -0.3}),
			a("tidal_ward", "Tidal Ward", "Friends within 6 m when you raise it get a shell of their own, half as strong", "shell+hand", {}, [], "tidal_ward")]],
			a("unbroken_sea", "Unbroken Sea", "Once a minute, a blow that would fell you passes through water instead: you are untouchable for 2 s, heal 30% of your health, and your shell rises again", "shell+crown", {}, [], "unbroken_sea")),
		_spec("stormcaller", "Stormcaller", "Trident hits soak enemies. Stormspear chains to soaked enemies and stuns them", sea,
			a("stormcaller_entry", "Stormcaller", "Trident blows soak what they strike for 6 s. Call the Tide becomes Stormspear: hurled lightning that flies 18 m, strikes the first enemy for 45, then leaps to up to 3 soaked enemies within 6 m of each other for 35 each, stunning each one it leaps to for 0.4 s", "bolt", {}, [], "art_storm"),
			[[a("charged_tines", "Charged Tines", "Trident blows strike soaked enemies 25% harder", "trident+bolt", {}, [], "charged_tines"),
			a("long_throw", "Long Throw", "Stormspear flies 8 m further", "bolt+up", {"spear_range": TidecallerKit.LONG_THROW})],
			[a("conductor", "Conductor", "The lightning leaps to 2 more", "bolt+chain", {"chains": float(TidecallerKit.CONDUCTOR)}),
			a("static_charge", "Static", "The lightning slows what it strikes for 2 s", "bolt+drop", {}, [], "static")],
			[a("squall_step", "Squall Step", "Throwing Stormspear carries you 4 m back on the wind", "boot+bolt", {}, [], "squall_step"),
			a("rain_cloak", "Rain Cloak", "With 3 soaked enemies within 8 m of you, you take 15% less harm", "rain+shield", {}, [], "rain_cloak")],
			[a("thunderhead", "Thunderhead", "Stormspear costs 30% less tide", "bolt+feather", {"art_cost": -0.3}),
			a("downpour", "Downpour", "A Trident blow soaks everything within 2.5 m of what it strikes", "rain+trident", {}, [], "downpour")]],
			a("maelstrom", "Maelstrom", "Every third Stormspear leaves a storm where it ends for 6 s: every 0.6 s a bolt falls on an enemy within 7 m of its eye, a soaked one first, for 30, and soaks it", "storm+crown", {}, [], "maelstrom")),
		_spec("deepcaller", "Deepcaller", "Summon a sea serpent that attacks and draws nearby enemies away from you", sea,
			a("deepcaller_entry", "Deepcaller", "Call the Tide becomes Call of the Deep: a sea serpent with 260 health rises beside you for 20 s and bites what is near, and everything within 8 m turns on it. While it lives you take 15% less damage. Called again, it rises anew and whole", "serpent", {}, [], "art_deep"),
			[[a("thick_scales", "Thick Scales", "The serpent has 50% more health", "serpent+heart", {}, [], "thick_scales"),
			a("long_tide", "Long Tide", "The serpent stays 10 s longer", "serpent+clock", {"serpent_time": TidecallerKit.LONG_TIDE})],
			[a("pack_hunter", "Pack Hunter", "The serpent goes for what your Trident struck last, and bites it 30% harder", "serpent+target", {}, [], "pack_hunter"),
			a("venom_of_the_deep", "Venom of the Deep", "Its bites poison: 6 damage a second for 3 s", "serpent+drop", {}, [], "venom_of_the_deep")],
			[a("coil", "Coil", "Its bites hold what they catch for 0.8 s", "serpent+chain", {}, [], "coil"),
			a("bond_of_salt", "Bond of Salt", "A quarter of the harm you take goes to the serpent instead", "serpent+shield", {}, [], "bond_of_salt")],
			[a("deep_tide", "Deep Tide", "Call of the Deep costs 30% less tide", "serpent+feather", {"art_cost": -0.3}),
			a("shed_skin", "Shed Skin", "When the serpent falls you heal 30, and your next call is ready 50% sooner", "serpent+plus", {}, [], "shed_skin")]],
			a("leviathans_child", "Leviathan's Child", "The serpent grows, with 50% more health, and lashes whatever your Trident strikes within 12 m of it for half the blow", "serpent+crown", {}, [], "leviathans_child")),
	]}


## The Ascendant has one ability button, Ascend, which each profession makes its own (AscendantKit). A
## Godslayer can always be taken; an Adorer of Al'quimelea has to be earned.
static func _ascendant() -> Dictionary:
	var ichor := Color(0.62, 0.66, 0.24)
	var change := Color(0.5, 0.78, 0.36)
	return {"core": [
		[a("marble_skin", "Marble Skin", "+25 max health", "heart+up", {"max_hp": 25.0}),
		a("pilgrims_stride", "Pilgrim's Stride", "+10% move speed", "boot+up", {"speed": 0.1})],
		[a("heavy_hand", "Heavy Hand", "+15% melee damage", "ruin_greataxe+up", {"melee_damage": 0.15}),
		a("restless", "Restless", "Your class ability comes back 20% sooner", "ascend+clock", {"art_cd": -0.2})],
		[a("divine_bane", "Divine Bane", "Strike bosses, minibosses and mutants 20% harder again", "skull+up", {"divine_bane": AscendantKit.DIVINE_BANE}),
		a("ichor", "Ichor", "Each kill heals you 3", "heart+skull", {}, [], "ichor")],
	], "specs": [
		_spec("godslayer", "Godslayer", "Deicide leaps at a target, interrupts attacks and finishes weakened enemies below miniboss rank", ichor,
			a("godslayer_entry", "Godslayer", "Ascend becomes Deicide: you leap on the enemy you face, up to 10 m away, and strike it for 85. It ends anything but a boss or miniboss below 25% health, and an enemy it kills gives back 4 s of its wait. Strike something as it readies an attack and the attack is broken, even a god's", "deicide", {}, [], "art_deicide"),
			[[a("long_leap", "Long Leap", "Deicide reaches 4 m further", "deicide+up", {"deicide_reach": AscendantKit.LONG_LEAP}),
			a("heavy_fall", "Heavy Fall", "Deicide's landing strikes everything else within 3 m for 35", "quake+deicide", {}, [], "heavy_fall")],
			[a("headsman", "Headsman", "Deicide ends anything but a boss or miniboss below 40% health instead", "skull+deicide", {}, [], "headsman"),
			a("godmark", "Godmark", "What Deicide strikes takes 20% more damage from everyone for 8 s", "target+deicide", {}, [], "godmark")],
			[a("hunters_rhythm", "Hunter's Rhythm", "Deicide comes back 30% sooner", "deicide+clock", {"art_cd": -0.3}),
			a("trophy", "Trophy", "Each boss, miniboss or mutant you kill heals you 15 and takes 3 s off Deicide", "heart+crown", {}, [], "trophy")],
			[a("unbowed", "Unbowed", "While a boss or miniboss is within 20 m, you take 15% less damage", "shield+skull", {}, [], "unbowed"),
			a("faith_breaker", "Faith-Breaker", "Breaking an attack gives back half of Deicide's wait", "rite_break+clock", {}, [], "faith_breaker")]],
			a("twilight", "Twilight of the Gods", "Deicide strikes bosses and minibosses for 5% of their max health more, and breaks every attack being readied within 8 m of where you land", "", {}, [], "twilight")),
		_spec("adorer", "Adorer of Al'quimelea", "Drink the Elixir of Change to move faster and poison with your attacks. It leaves a field that poisons and roots enemies", change,
			a("adorer_entry", "Adorer of Al'quimelea", "Ascend becomes Elixir of Change: you drink and are Changed for 10 s: 20% faster, and your blows poison for 9 a second over 3 s. A field of change opens where you stand: enemies still in it 0.8 s later are poisoned for 12 a second over 3 s and held fast for 1.2 s", "elixir", {}, [], "art_elixir"),
			[[a("long_draught", "Long Draught", "You stay Changed 4 s longer", "elixir+clock", {"changed_time": AscendantKit.LONG_DRAUGHT}),
			a("wide_field", "Wide Field", "The field of change reaches 2 m further", "elixir+up", {"field_reach": AscendantKit.WIDE_FIELD})],
			[a("mutagen", "Mutagen", "Changed, everything you do strikes 20% harder", "elixir+star", {}, [], "mutagen"),
			a("thick_hide", "Thick Hide", "Changed, you take 20% less damage", "shield+elixir", {}, [], "thick_hide")],
			[a("quick_change", "Quick Change", "Elixir of Change comes back 30% sooner", "elixir+wind", {"art_cd": -0.3}),
			a("transmute", "Transmute", "Changed, each kill heals you 8", "heart+elixir", {}, [], "transmute")],
			[a("alembic", "Alembic", "Changed, each kill keeps you Changed 1 s longer", "elixir+plus", {}, [], "alembic"),
			a("spreading_change", "Spreading Change", "Changed, a poisoned enemy you kill opens a field of change where it falls", "elixir+skull", {}, [], "spreading")]],
			a("crucible_heart", "Crucible Heart", "When the change ends, light bursts from you: 60 damage within 6 m, throwing enemies back and setting them burning for 2 s", "", {}, [], "crucible"),
			"adorer"),
		_spec("adorer_pelagros", "Adorer of Pelagros", "Feast of Embers heals you and nearby allies and damages enemies in the same area", Color("f5b960"),
			a("adorer_pelagros_entry", "Adorer of Pelagros", "Ascend becomes Feast of Embers. Within 7 m, heal yourself and allies for 25 and strike enemies for 50.", "spec_adorer_pelagros", {}, [], "art_feast"),
			[[a("open_table", "Open Table", "Feast of Embers reaches 2 m further.", "spec_adorer_pelagros+up", {"feast_radius": 2.0}),
			a("second_helping", "Second Helping", "Feast of Embers heals 10 more.", "heart+up", {"feast_heal": 10.0})],
			[a("hearth_guard", "Hearth Guard", "Feast gives everyone it heals 1.1 s of protection from damage.", "shield+flame", {}, [], "feast_ward"),
			a("kindle", "Kindle", "Feast of Embers deals 16 more damage.", "flame+up", {"feast_damage": 16.0})],
			[a("turn_tables", "Turn the Tables", "Feast of Embers comes back 25% sooner.", "clock+wind", {"art_cd": -0.25}),
			a("clean_plate", "Clean Plate", "Feast of Embers clears your poison and bleeding.", "heart+star", {}, [], "feast_cleanse")],
			[a("host_reward", "The Host's Reward", "Hitting an enemy with Feast takes 2 s off its cooldown.", "clock+flame", {}, [], "feast_refund"),
			a("stout_guest", "Stout Guest", "+25 max health.", "heart+shield", {"max_hp": 25.0})]],
			a("last_course", "The Last Course", "Feast of Embers heals 12 more and deals 26 more damage.", "", {}, [], "last_course"),
			"adorer_pelagros"),
		_spec("adorer_venadora", "Adorer of Venadora", "Venadora's Horn makes you and nearby allies the Pack. Hit the same enemy together to bring it down", Color("b4d46a"),
			a("adorer_venadora_entry", "Adorer of Venadora", "Ascend becomes Venadora's Horn. You and allies within 10 m join the Pack for 8 s, moving 20% faster and striking 25% faster. Each Pack hit marks an enemy Harried, 2 marks when the last was another member's. At 3 marks it is Brought Down: knocked down for 1 s and struck for 60. Bosses and minibosses are only struck.", "spec_adorer_venadora", {}, [], "art_horn"),
			[[a("long_call", "Long Call", "Venadora's Horn reaches 4 m further.", "spec_adorer_venadora+up", {"horn_reach": AscendantKit.LONG_CALL}),
			a("swift_pack", "Swift Pack", "The Pack moves 15% faster again.", "boot+up", {"pack_speed": AscendantKit.SWIFT_PACK})],
			[a("blood_scent", "Blood Scent", "Harried enemies take 15% more damage from everyone.", "target+drop", {}, [], "blood_scent"),
			a("share_of_kill", "Share of the Kill", "Each enemy Brought Down heals every Pack member 8.", "heart+antlers", {}, [], "share_of_kill")],
			[a("long_hunt", "Long Hunt", "The Pack lasts 3 s longer.", "spec_adorer_venadora+clock", {"pack_time": AscendantKit.LONG_HUNT}),
			a("rallying_horn", "Rallying Horn", "Venadora's Horn comes back 25% sooner.", "clock+wind", {"art_cd": -0.25})],
			[a("brought_low", "Brought Low", "Brought Down holds enemies down 0.6 s longer and strikes them for 15 more.", "skull+quake", {}, [], "brought_low"),
			a("second_wind", "Second Wind", "Venadora's Horn heals you and the allies it reaches 10.", "heart+wind", {}, [], "second_wind")]],
			a("turned_hunt", "The Turned Hunt", "Brought Down strikes for 20 more.", "", {}, [], "turned_hunt"),
			"adorer_venadora"),
	]}


## The Ferryman has one ability button: Crossing, which a Tollkeeper and a Psychopomp trade for their
## own and a Boatman makes greater (FerrymanKit).
static func _ferryman() -> Dictionary:
	var bone := Color(0.72, 0.68, 0.56)
	return {"core": [
		[a("grave_calm", "Grave Calm", "+25 max health", "heart+up", {"max_hp": 25.0}),
		a("steady_oar", "Steady Oar", "+15% melee damage", "oar+up", {"melee_damage": 0.15})],
		[a("far_shore", "Far Shore", "Crossing travels 4 m further. Demand the Toll and Guide the Souls reach 2 m further", "skiff+up", {"cross_reach": 4.0, "ferry_cast_reach": 2.0}),
		a("quick_oars", "Quick Oars", "Your class ability recharges 25% sooner", "skiff+clock", {"art_cd": -0.25})],
		[a("toll_bell", "Toll Bell", "Your class ability stuns enemies it hits for at least 0.5 s", "bell+skiff", {}, [], "cross_stun"),
		a("ferrymans_due", "Ferryman's Due", "Each kill heals you 4", "heart+skull", {}, [], "ferry_due")],
	], "specs": [
		_spec("tollkeeper", "Tollkeeper", "Every soul pays for its passage: the Tollkeeper puts enemies in debt and collects from the dead.", bone,
			a("tollkeeper_entry", "Tollkeeper", "Your ability becomes Demand the Toll: enemies within 7 m in front of you fall in debt for 9 s and take 25% more damage. Each that dies in debt pays you an obol: you heal 10, and each obol you hold makes your blows 5% harder, up to 5. You lose them when you fall", "coin", {"debt_time": 1.0}, [], "art_toll"),
			[[a("heavy_purse", "Heavy Purse", "Hold up to 3 more obols", "coin+plus", {"obols": 3.0}),
			a("bright_coin", "Bright Coin", "Each obol paid heals 6 more", "heart+coin", {"obol_heal": 6.0})],
			[a("interest", "Interest", "Debt grows: enemies in debt take 4 damage a second", "coin+drop", {}, [], "interest"),
			a("long_debt", "Long Debt", "Debts last 4 s longer", "coin+clock", {"debt_time": 4.0})],
			[a("all_must_pay", "All Must Pay", "Demand the Toll reaches 3 m further, and all round you", "coin+up", {}, [], "toll_round"),
			a("prompt_payment", "Prompt Payment", "Demand the Toll comes back 30% sooner", "bell+clock", {"art_cd": -0.3})],
			[a("ledger", "The Ledger", "You see enemies in debt through anything", "eye+coin", {}, [], "debt_reveal"),
			a("silver_tongue", "Silver Tongue", "Each obol you hold makes you 3% faster", "boot+coin", {}, [], "obol_speed")]],
			a("debt_collector", "Debt Collector", "Your blows end anything in debt below 20% health", "coin+crown", {}, [], "debt_collector")),
		_spec("boatman", "Boatman", "The skiff itself: it carries friends across, knocks enemies down and leaves black water behind.", bone,
			a("boatman_entry", "Boatman", "Crossing carries friends within 3 m of you along with you. The skiff strikes 0.4 m further on each side and knocks enemies down for 1 s", "skiff+plus", {"cross_width": 0.4}, [], "carry"),
			[[a("wide_hull", "Wide Hull", "The skiff strikes 1 m further either side of its path", "skiff+wind", {"cross_width": 1.0}),
			a("ram", "Ram", "The skiff strikes 50% harder", "skiff+star", {"cross_damage": 0.5})],
			[a("black_water", "Black Water", "The skiff leaves a wake of black water for 4 s: enemies in it are slowed", "skiff+drop", {}, [], "wake"),
			a("ferry_fare", "Ferry Fare", "Each enemy the skiff passes heals you 4", "heart+skiff", {}, [], "cross_leech")],
			[a("oarlock", "Oarlock", "After a Crossing, your next melee blow strikes twice as hard", "oar+star", {}, [], "oarlock"),
			a("swift_current", "Swift Current", "Crossing comes back 30% sooner", "skiff+clock", {"art_cd": -0.3})],
			[a("safe_passage", "Safe Passage", "After a Crossing you take 30% less damage for 2 s", "shield+skiff", {}, [], "safe_passage"),
			a("long_pole", "Long Pole", "Crossing goes 4 m further", "skiff+up", {"cross_reach": 4.0})]],
			a("the_last_ferry", "The Last Ferry", "After a Crossing, you may cross again at once, within 4 s", "skiff+crown", {}, [], "last_ferry")),
		_spec("psychopomp", "Psychopomp", "Guides the dead: gathers the souls of those who fall nearby, and sends them on.", bone,
			a("psychopomp_entry", "Psychopomp", "Every enemy that dies within 8 m of you leaves its soul circling you, up to 6. Your ability becomes Guide the Souls: they fly out at enemies within 18 m for 20 damage each. With no enemies in range, each soul restores 12 health", "soul", {"ferry_cast_reach": 2.0}, [], "art_souls"),
			[[a("many_souls", "Many Souls", "Up to 3 more souls", "soul+plus", {"souls": 3.0}),
			a("bright_souls", "Bright Souls", "Souls strike 50% harder", "soul+star", {"soul_damage": 0.5})],
			[a("soul_ward", "Soul Ward", "Each soul circling you takes 3% off the damage you take", "shield+soul", {}, [], "soul_ward"),
			a("restless_dead", "Restless Dead", "The souls about you strike enemies within 2 m for 8 damage every second", "skull+soul", {}, [], "soul_aura")],
			[a("reaping", "Reaping", "Your own kills leave 2 souls", "soul+skull", {}, [], "reaping"),
			a("quick_release", "Quick Release", "Guide the Souls comes back 30% sooner", "soul+clock", {"art_cd": -0.3})],
			[a("soul_last_rites", "Last Rites", "Souls that mend you also cure bleeding, poison and burning", "heart+soul", {}, [], "soul_cure"),
			a("lantern_of_the_dead", "Lantern of the Dead", "+20 max health", "lantern+up", {"max_hp": 20.0})]],
			a("gate_of_the_dead", "Gate of the Dead", "Falling with 6 souls about you, you come back at half health instead and they are spent. Once a minute", "soul+crown", {}, [], "gate")),
	]}
