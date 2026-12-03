class_name ProfessionMastery
extends RefCounted
## Each final node adds an interaction to the profession's existing combat loop.

const RULES := {
	"duelist": ["riposte", "A perfect riposte heals 12 and grants 2.5 s of Blade Flurry.", {"heal": 12.0, "flurry": 2.5}],
	"berserker": ["melee_swing", "Below 60% health, every third connecting swing drives a bleeding shockwave and guards you for 0.7 s (4 s cooldown).", {"nth": 3, "cd": 4.0, "need": "wounded", "health_below": 0.6, "radius": 4.5, "damage": 25.0, "status": "bleed", "guard": 0.7}],
	"shadow": ["backstab", "A backstab heals 10 and grants 30% movement speed for 3 s (5 s cooldown).", {"cd": 5.0, "heal": 10.0, "speed": 0.30, "duration": 3.0}],
	"sharpshooter": ["shot", "Every third arrow hit heals 8 and sends a slowing shock through enemies near the target (4 s cooldown).", {"nth": 3, "cd": 4.0, "heal": 8.0, "radius": 3.8, "damage": 24.0, "status": "slow", "at_target": true}],
	"trapper": ["trap_sprung", "Springing a trap slows enemies near it and heals you 10 if you are within 8 m (5 s cooldown).", {"cd": 5.0, "radius": 4.5, "status": "slow", "at_target": true, "heal": 10.0, "heal_reach": 8.0}],
	"beastmaster": ["shot", "Shoot an enemy within 5 m of your pet to call a pack attack, heal your nearby pets 12 and heal yourself 8 (8 s cooldown).", {"cd": 8.0, "need": "pet_near", "pet_reach": 5.0, "pack": true, "pets_heal": 12.0, "heal": 8.0}],
	"guardian": ["block", "Each shield block takes 2 s off the Dome and heals nearby allies and you for 6 (3 s cooldown).", {"cd": 3.0, "refund": 2.0, "party_heal": 6.0}],
	"warpriest": ["kill", "Burning enemies you kill heal you and nearby allies 8 and ignite other enemies near the body (4 s cooldown).", {"cd": 4.0, "need": "burned", "party_heal": 8.0, "radius": 4.0, "status": "burn", "at_target": true}],
	"warlord": ["melee_swing", "Every third connecting swing heals 9 and staggers enemies within 5 m (4 s cooldown).", {"nth": 3, "cd": 4.0, "heal": 9.0, "radius": 5.0, "status": "stun"}],
	"lancer": ["trample", "Trampling sends a shockwave from the enemy and heals you 8 (4 s cooldown).", {"cd": 4.0, "heal": 8.0, "radius": 4.0, "damage": 34.0, "at_target": true}],
	"paladin": ["mount", "Mounting heals you and nearby allies for 18 and repels enemies with a holy flare.", {"party_heal": 18.0, "radius": 5.0, "status": "stun", "damage": 22.0}],
	"horse_archer": ["shot", "Every third mounted arrow hit slows enemies around the target, restores 2 arrows and heals 8 (4 s cooldown).", {"nth": 3, "cd": 4.0, "need": "riding", "arrows": 2, "heal": 8.0, "radius": 4.5, "status": "slow", "at_target": true}],
	"necromancer": ["ally_kill", "Your summons' kills heal you 8 and rot enemies around the fallen target (4 s cooldown).", {"cd": 4.0, "heal": 8.0, "radius": 4.6, "status": "poison", "at_target": true}],
	"elementalist": ["shot", "Every fourth staff hit restores 15 mana and releases a frost pulse at the target (5 s cooldown).", {"nth": 4, "cd": 5.0, "need": "staff", "mana": 15.0, "guard": 0.5, "radius": 4.3, "damage": 32.0, "status": "slow", "at_target": true}],
	"illusionist": ["art_cast", "A Mirror Swap heals 12 and slows enemies at the decoy you left behind.", {"need": "cast_ready", "heal": 12.0, "radius": 5.0, "status": "slow", "at_target": true}],
	"leaper": ["mist_land", "Mist Leap leaves a frost pulse and refunds 10 Mist when it catches an enemy.", {"radius": 5.5, "status": "slow", "damage": 22.0, "mana_per_hit": 10.0}],
	"rift": ["rift_exit", "Your final Rift Jump hop heals 12 and leaves a slowing shockwave.", {"heal": 12.0, "radius": 4.0, "status": "slow", "damage": 30.0}],
	"summoner": ["ally_kill", "A summoned ally's kill heals you 6, returns 8 Mist and reduces Call Revenant's cooldown by 2 s (3 s cooldown).", {"cd": 3.0, "heal": 6.0, "mana": 8.0, "refund": 2.0}],
	"pyromaniac": ["hit", "Hitting a burning enemy in melee heals 6 and takes 2 s off your next bomb (4 s cooldown).", {"cd": 4.0, "need": "burning", "heal": 6.0, "refund": 2.0}],
	"mechanic": ["chariot_hit", "The chariot’s spikes kick up a fireburst and repair you for 10 when they catch an enemy (5 s cooldown).", {"cd": 5.0, "heal": 10.0, "radius": 4.0, "damage": 28.0, "status": "burn"}],
	"inventor": ["art_cast", "Using a device heals 8 and gives you a 25% speed boost and 25% damage reduction for 3 s.", {"heal": 8.0, "speed": 0.25, "armor": 0.25, "duration": 3.0}],
	"bo_master": ["vault_land", "Pole Vault's landing restores 14 Ki and heals 10 if it catches an enemy.", {"need": "connected", "heal": 10.0, "mana": 14.0}],
	"spirit_walker": ["spirit_return", "Returning to your body mends nearby allies and you for 12, and grants 1 s of protection.", {"party_heal": 12.0, "guard": 1.0}],
	"iron_mountain": ["mountain_stomp", "A Stomp at half Stone Skin or more heals 14 and preserves 25% Stone Skin.", {"need": "stone_ready", "heal": 14.0, "stone": 0.25}],
	"blade_dancer": ["stance_cast", "Changing a mastered stance heals 12 and grants 30% movement speed for 3 s.", {"need": "mastered", "heal": 12.0, "speed": 0.30, "duration": 3.0}],
	"mirror_step": ["undo_hit", "Undoing a hit grants 1 s of protection and takes 2 s off the next stance change.", {"guard": 1.0, "refund": 2.0}],
	"void_walker": ["void_exit", "Leaving the Void heals 12 and slows nearby enemies, giving you room to restart your stance chain.", {"heal": 12.0, "radius": 5.0, "status": "slow"}],
	"apothecary": ["art_cast", "After the Tonic, disinfect the area: enemies within 5 m are slowed and you gain 25% attack speed for 4 s.", {"radius": 5.0, "status": "slow", "rate": 0.25, "duration": 4.0}],
	"pestilence": ["kill", "A poisoned enemy's death heals you 8 and slows nearby enemies (4 s cooldown).", {"cd": 4.0, "need": "poisoned", "heal": 8.0, "radius": 5.0, "status": "slow", "at_target": true}],
	"rat_king": ["ally_kill", "The rats heal you 8 on a kill and leave a brief poison cloud (4 s cooldown).", {"cd": 4.0, "heal": 8.0, "radius": 3.8, "status": "poison", "at_target": true}],
	"warlock": ["shot", "A staff bolt impact heals 9 and trims 3 s off Last Command (5 s cooldown).", {"cd": 5.0, "heal": 9.0, "refund": 3.0}],
	"gunner": ["melee_swing", "A connecting bayonet sweep restores 2 rounds and protects you for 0.7 s (4 s cooldown).", {"cd": 4.0, "arrows": 2, "guard": 0.7}],
	"vanguard": ["art_cast", "Last Command briefly protects you and staggers enemies close to the banner.", {"guard": 1.25, "radius": 5.5, "status": "stun"}],
	"thief": ["path_cast", "A successful Steal heals 14 and grants 25% movement speed for 3 s.", {"need": "cast_ready", "heal": 14.0, "speed": 0.25, "duration": 3.0}],
	"mercenary": ["kill", "Kills made while unseen heal 8 and reduce Nightfall's cooldown by 2 s (4 s cooldown).", {"cd": 4.0, "need": "unseen", "heal": 8.0, "path_refund": 2.0}],
	"highwayman": ["path_cast", "Dagger Fan protects you for 0.7 s and speeds you up by 30% for 2.5 s to change positions.", {"guard": 0.7, "speed": 0.30, "duration": 2.5}],
	"star_reader": ["chart_star", "A falling star heals allies and you for 10 within 8 m of its impact.", {"party_heal": 10.0, "party_reach": 8.0, "at_target": true}],
	"worlds_traveler": ["waygate_exit", "Your own Waygates heal you 12 on arrival and slow enemies near the exit (5 s cooldown).", {"cd": 5.0, "heal": 12.0, "radius": 5.0, "status": "slow"}],
	"pathfinder": ["chart_find", "A new find heals 12, clears poison and bleeding, and grants 30% movement speed for 3 s.", {"heal": 12.0, "cleanse": true, "speed": 0.30, "duration": 3.0}],
	"reaver": ["kill", "Kills heal 8 and refund 2 s from Haul (4 s cooldown).", {"cd": 4.0, "heal": 8.0, "refund": 2.0}],
	"rigger": ["path_cast", "Setting a line heals 8 and grants 25% movement speed for 3 s.", {"heal": 8.0, "speed": 0.25, "duration": 3.0}],
	"leviathan_hunter": ["shot", "Hitting a marked enemy heals 8 and refunds 2 s from your path ability (5 s cooldown).", {"cd": 5.0, "need": "marked", "heal": 8.0, "path_refund": 2.0}],
	"tidewarden": ["hit", "Thrusting with the Trident while protected by Tide Shell returns 8 tide and heals 6 (3 s cooldown).", {"cd": 3.0, "need": "shell_trident", "mana": 8.0, "heal": 6.0}],
	"stormcaller": ["art_cast", "Throwing Stormspear briefly shields you from harm. Trident blows against soaked enemies return 7 tide and heal 5 (3 s cooldown).", {"guard": 0.65}],
	"deepcaller": ["ally_kill", "Your serpent's kills heal you 8 and return 10 tide (4 s cooldown).", {"cd": 4.0, "heal": 8.0, "mana": 10.0}],
	"godslayer": ["deicide_land", "Landing Deicide heals 12 and leaves a slowing shockwave.", {"heal": 12.0, "radius": 5.0, "status": "slow"}],
	"adorer": ["kill", "A poisoned enemy's death while you are Changed heals 10 and takes 2 s off your Elixir (4 s cooldown).", {"cd": 4.0, "need": "changed_poison", "heal": 10.0, "refund": 2.0}],
	"adorer_pelagros": ["feast", "When Feast hits, it ignites nearby enemies and gives you 25% attack speed for 4 s.", {"radius": 6.0, "status": "burn", "need": "connected", "rate": 0.25, "duration": 4.0}],
	"tollkeeper": ["kill", "Collecting from a tolled enemy heals you 8 and reduces your art's cooldown by 2 s (4 s cooldown).", {"cd": 4.0, "need": "tolled", "heal": 8.0, "refund": 2.0}],
	"boatman": ["art_cast", "Casting Crossing heals 8 and leaves a slowing wake at the starting point.", {"heal": 8.0, "radius": 4.5, "status": "slow", "at_target": true}],
	"psychopomp": ["art_cast", "Casting releases a pulse that heals allies and you for 12 and briefly slows attackers.", {"party_heal": 12.0, "radius": 4.5, "status": "slow"}],
}


static func attach(id: String, final: Dictionary) -> void:
	if ProfessionCapstone.DETAILS.has(id):
		final["desc"] += "\n" + ProfessionCapstone.DETAILS[id]
		final["capstone"] = true
		final["capstone_tuning"] = ProfessionCapstone.TUNING.get(id, {})
		return
	var rule: Array = RULES[id]
	final["desc"] += "\n" + str(rule[1])
	var reactions: Array = final["on"]
	reactions.append(AbilityData.t(rule[0], "mastery", rule[2]))
	MasteryBarrage.decorate(id, final, rule)
	if id == "stormcaller":
		reactions.append(AbilityData.t("hit", "mastery", {"need": "soaked_trident", "cd": 3.0, "mana": 7.0, "heal": 5.0}))


static func eligible(p: Player, effect: Dictionary, context: Dictionary) -> bool:
	var z: Zombie = context.get("z")
	match effect.get("need", ""):
		"wounded": return p.hp < p.max_hp() * float(effect["health_below"])
		"pet_near": return z != null and p.world.allies.any(func(ally: Ally) -> bool:
			return _own_pet(p, ally) and ally.position.distance_to(z.position) <= float(effect["pet_reach"]))
		"burned": return z != null and (z.death_flags & Zombie.DEATH_BURN != 0)
		"burning": return z != null and (z.burn_time > 0.0 or (z.death_flags & Zombie.DEATH_BURN != 0))
		"riding": return p.is_riding()
		"staff": return p.weapon_def().get("kind", -1) == WeaponDefs.Kind.SPELL
		"cast_ready": return context.get("success", false)
		"connected": return int(context.get("hits", 0)) > 0
		"stone_ready": return float(context.get("skin", 0.0)) >= 0.5
		"mastered": return context.get("mastered", false)
		"unseen": return p.is_unseen()
		"poisoned": return z != null and (z.death_flags & Zombie.DEATH_POISON) != 0
		"marked": return z != null and z._mark_time > 0.0
		"shell_trident": return p.weapon_id() == "trident" and p.shell_left > 0.0
		"soaked_trident": return p.weapon_id() == "trident" and context.get("was_soaked", false)
		"changed_poison": return p.changed_left > 0.0 and z != null and (z.death_flags & Zombie.DEATH_POISON) != 0
		"tolled": return z != null and FerrymanKit.in_debt(p, z)
	return true


static func apply(p: Player, effect: Dictionary, context: Dictionary) -> void:
	var w := p.world
	var here := p.global_position
	var at := here
	if effect.get("at_target", false):
		var z: Zombie = context.get("z")
		at = context.get("at", z.position if z else here)
		if context.has("rival") and not context.has("at"):
			var peer := int(context["rival"])
			var rival: Target = Net.avatar(peer)
			if rival == null:
				rival = Net.local_player(peer)
			if rival:
				at = rival.global_position
	var radius := float(effect.get("radius", 0.0))
	var colour: Color = p.spec_def().get("color", ClassDefs.color(p.class_id))
	colour = colour.lightened(0.45)
	var hits := _pulse(p, effect, at, radius, colour) if radius > 0.0 else 0
	if not effect.has("party_heal"):
		w.fx_ring(at + Vector3.UP * 0.08, maxf(2.0, radius), colour)
	p.sfx("chime", -9.0, 1.35, 0.13)
	if effect.has("heal") and at.distance_to(here) <= float(effect.get("heal_reach", INF)):
		p.heal(float(effect["heal"]))
	if effect.has("party_heal"):
		HeavyArts.heal_party(p, at, float(effect.get("party_reach", 6.0)), float(effect["party_heal"]))
	if effect.has("pets_heal"):
		for ally: Ally in w.allies:
			if _own_pet(p, ally) and ally.position.distance_squared_to(here) <= 144.0:
				var before := ally.hp
				ally.hp = minf(float(Ally.HEALTH[ally.kind]) * p.m("ally_hp"), ally.hp + float(effect["pets_heal"]))
				w.show_heal_on(ally, ally.hp - before)
	if effect.has("pack"):
		p._pack_call()
	if effect.has("cleanse"):
		p.poison_left = 0.0
		p.bleed_left = 0.0
	var mana := float(effect.get("mana", 0.0))
	if hits > 0:
		mana += float(effect.get("mana_per_hit", 0.0))
	p.mana = minf(p.max_mana(), p.mana + mana)
	p.add_arrows(int(effect.get("arrows", 0)))
	p.guard_left = maxf(p.guard_left, float(effect.get("guard", 0.0)))
	p.flurry_left = maxf(p.flurry_left, float(effect.get("flurry", 0.0)))
	p.stone_skin = maxf(p.stone_skin, float(effect.get("stone", 0.0)))
	p.art_cd_left = maxf(0.0, p.art_cd_left - float(effect.get("refund", 0.0)))
	p.path_art_cd_left = maxf(0.0, p.path_art_cd_left - float(effect.get("path_refund", 0.0)))
	for kind: String in ["speed", "armor", "rate"]:
		if effect.has(kind):
			var stats := ["melee_rate", "ranged_rate"] if kind == "rate" else ["damage_taken"] if kind == "armor" else ["speed"]
			for stat: String in stats:
				p._act({"do": "buff", "key": "mastery_" + stat, "stat": stat, "val": float(effect[kind]) * (-1.0 if kind == "armor" else 1.0), "secs": effect["duration"]}, {})


static func _own_pet(p: Player, ally: Ally) -> bool:
	return ally.master == p and ally.remote_owner == 0 and not ally.dead and ally.kind == p.pet_kind()


static func _pulse(p: Player, effect: Dictionary, at: Vector3, radius: float, colour: Color) -> int:
	var w := p.world
	var damage := float(effect.get("damage", 0.0)) * p.damage_multiplier()
	var status: String = effect.get("status", "")
	var centre := at + Vector3.UP * 0.65
	var hits := 0
	w.fx_blast(centre, radius * 0.64, Color(colour, 0.32))
	if Net.active():
		Net.blast_fx(centre, radius * 0.64, Color(colour, 0.32))
	for z: Zombie in w.zombies_near(at, radius, 14):
		if not w.has_line_of_sight(centre, z.centre()):
			continue
		hits += 1
		if not z.is_boss():
			match status:
				"slow": z.slow(2.0)
				"stun": z.stun(0.65)
				"burn": z.ignite(3.0)
				"bleed": z.add_dot(8.0, 3.0, true)
				"poison": z.add_dot(8.0, 3.0)
		if damage > 0.0:
			z.take_damage(damage, z.position - at, 0.0, z.centre())
	for r: Target in w.rivals_near(at, radius):
		if not w.has_line_of_sight(centre, r.eye_position()):
			continue
		hits += 1
		match status:
			"slow", "stun": w.status_rival(r, Net.Status.SLOW, 0.8)
			"burn": w.status_rival(r, Net.Status.BURN, 1.5)
			"bleed": w.status_rival(r, Net.Status.BLEED, 1.5)
			"poison": w.status_rival(r, Net.Status.POISON, 1.5)
		if damage > 0.0:
			w.hit_rival(r, damage * 0.45, at)
	return hits
