class_name ClassDefs
## Classes, their prices and how fast they level. Their abilities are in AbilityData.

const MAX_LEVEL := 10
## Experience from each level to the next.
const XP_TO_NEXT := [45, 65, 80, 110, 160, 220, 270, 330, 420]
const EARLY_XP_END := 180.0
const ENDGAME_XP_CATCHUP := 480.0
const EARLY_KILL_XP := 7.4
const LATE_KILL_XP := 18.0
const SHARED_KILL_CREDIT := 0.15
const SHARED_COMBAT_LIMIT := 0.1
const RIVAL_KILL_CREDIT := 2.0

const ALL := {
	"infantry": {"two_handed": true, "name": "Infantry", "weapon": "dagger", "arrows": 0, "hp": 110.0, "speed": 1.0, "ranged": true, "kill_heal": 2.0,
		"desc": "Fast close fighter. Starts with a Dagger, and heals 2 from each kill. Uses melee and ranged weapons."},
	"ranger": {"name": "Ranger", "weapon": "bow", "arrows": 30, "hp": 90.0, "speed": 1.05, "ranged": true, "kill_arrows": 2,
		"desc": "Precise archer. Starts with a Short Bow and 30 arrows, and takes 2 back from each kill. Uses melee and ranged weapons."},
	"heavy": {"name": "Heavy Infantry", "weapon": "flail", "arrows": 0, "hp": 130.0, "speed": 0.9, "ranged": false, "shield": true,
		"desc": "Slow wall of iron. Starts with a Flail and a shield that blocks from the front. No ranged weapons."},
	"chivalry": {"two_handed": true, "name": "Chivalry", "weapon": "lance", "arrows": 0, "hp": 110.0, "speed": 1.0, "ranged": false, "horse": true, "hidden": true, "earned": "rider",
		"desc": "Mounted charger. Starts with a Lance. Kills call a horse to ride. No ranged weapons, unless unlocked."},
	"magician": {"name": "Magician", "weapon": "staff", "arrows": 0, "hp": 70.0, "speed": 1.0, "ranged": true, "mana": true, "hidden": true, "earned": "games",
		"desc": "Fragile caster. Starts with a Staff powered by refilling mana, and can pick up one-handed melee weapons. Elements and summoned allies."},
	"revenant": {"name": "Revenant", "weapon": "claws", "arrows": 0, "hp": 100.0, "speed": 1.05, "ranged": false, "mana": true, "mist": true, "mana_regen": 0.75, "kill_mist": 7.0,
		"no_weapons": true, "hidden": true, "earned": "mists",
		"desc": "Dead, and not done. No weapons, only claws of Mist, which it spends with every blow."},
	"monk": {"two_handed": true, "name": "Monk", "weapon": "fists", "arrows": 0, "hp": 95.0, "speed": 1.1, "ranged": true, "mana": true, "ki": true, "mana_regen": 0.0, "hidden": true, "price": 920, "one_weapon": true,
		"desc": "Master of Ki. Every hit fills the Ki bar, and Ki pays for the Monk's ability. Carries one weapon at a time and punches when it has none. Only a Monk can use the Bo."},
	"adept": {"two_handed": true, "name": "Adept", "weapon": "sword", "arrows": 0, "hp": 115.0, "kill_heal": 2.0, "speed": 1.0, "ranged": false, "hidden": true, "price": 1150,
		"desc": "Master of stances. Commit to each stance for 6 seconds; changing takes a moment. Land three blows for +20% melee damage until you switch, and an empowered transition. Wind: 25% faster, and each blow strikes twice for less. Stone: 30% less damage, and blows throw enemies back. Flame: blows burn, and you take 15% more. Heals 2 from each kill. Starts with a Sword. No ranged weapons."},
	"plague_doctor": {"name": "Plague Doctor", "weapon": "blowgun", "arrows": 32, "hp": 100.0, "speed": 1.0, "damage_taken": 0.9, "ranged": true, "kill_arrows": 2, "hidden": true, "earned": "poison",
		"desc": "The beaked mask has seen it all. Starts with a Blowgun and 32 darts. Takes 10% less damage. Cures friends, spreads sickness, or commands the rats."},
	"artificer": {"two_handed": true, "name": "Artificer", "weapon": "torch", "arrows": 0, "hp": 100.0, "speed": 1.0, "ranged": true, "one_weapon": true, "hidden": true, "price": 598,
		"desc": "Builds what the night calls for. Carries one weapon at a time, and starts with a Torch. Bombs, a war chariot, or a bag of inventions."},
	"bandit": {"name": "Bandit", "weapon": "dagger", "second": "longbow", "arrows": 20, "hp": 110.0, "speed": 1.1, "ranged": true, "hidden": true, "price": 860,
		"desc": "Lives off the road and the dark. Starts with a Dagger, a Long Bow and 20 arrows, and Into the Shadows turns it invisible. Uses melee and ranged weapons."},
	"cartographer": {"name": "Cartographer", "weapon": "spear", "arrows": 0, "hp": 115.0, "kill_heal": 2.0, "speed": 1.05, "ranged": true, "hidden": true, "earned": "beyond",
		"desc": "Maps the way through. Starts with a Spear and plants up to three linked beacons, each in a burst of light that strikes for 35 within 4 m: friends near one run faster, friends on the lines between them mend, and enemies near one are marked and take 15% more damage. Heals 2 from each kill. Uses melee and ranged weapons."},
	"harpooner": {"disabled": true, "two_handed": true, "name": "Harpooner", "weapon": "harpoon", "second": "boarding_hook", "arrows": 0, "hp": 115.0, "speed": 1.0, "ranged": true, "hidden": true, "earned": "harbourmaster",
		"desc": "Hunts what climbs out of the sea. Starts with a Whaler's Harpoon, which comes back to hand by itself after 4 s, and a Boarding Hook. Haul drags an enemy to you, or you to anything too big to move. Uses melee and ranged weapons."},
	"tidecaller": {"name": "Tidecaller", "weapon": "trident", "arrows": 0, "hp": 110.0, "speed": 1.0, "ranged": true, "mana": true, "mana_regen": 0.5, "hidden": true, "earned": "vael_win",
		"desc": "Speaks for the sea, through its Trident: every blow it lands draws 6 tide, and the tide also rises slowly by itself. Call the Tide spends it on a wave that throws enemies back and slows them. A Tidewarden turns it into a shell of seawater, a Stormcaller into lightning, a Deepcaller into a sea serpent. Uses melee and ranged weapons."},
	"ferryman": {"disabled": true, "two_handed": true, "name": "Ferryman", "weapon": "oar", "arrows": 0, "hp": 120.0, "speed": 0.95, "ranged": false, "hidden": true, "earned": "vael_nights",
		"desc": "Rows the dead across the Sound. Starts with a Ferryman's Oar. Crossing glides you 9 m ahead in a ghostly skiff, through enemies: they are shoved aside, struck and slowed, and friends it passes are healed 15. Uses melee and two-handed weapons."},
	"ascendant": {"two_handed": true, "name": "Ascendant", "weapon": "ruin_greataxe", "arrows": 0, "hp": 125.0, "kill_heal": 4.0, "damage_taken": 0.85, "speed": 1.0, "ranged": true, "hidden": true, "earned": "archipelago",
		"desc": "Climbs toward what the gods were, to bring them down. Starts with a Ruin-Breaker Greataxe, and strikes bosses, minibosses and mutants 15% harder. Takes 15% less damage, and heals 4 from each kill. Ascend leaps up to 8 m and comes down on everything within 3 m for 45, stunning it for 1 s. A Godslayer leaps on what it hunts; an Adorer of Al'quimelea drinks its god's elixir. Uses melee, two-handed and ranged weapons."},
	"magitechian": {"name": "Magitechian", "weapon": "spark_pistol", "arrows": 0, "hp": 100.0, "speed": 1.0, "ranged": true, "own_weapon": true, "one_weapon": true, "mana": true, "hidden": true, "earned": "conquest",
		"desc": "Builds itself. No professions: you choose its weapon, its ability, its playstyle and a deck of upgrades in the Workshop, and each level fits one of three drawn from it. Upgrades change how your sparks fly and what they do, and some change each other. It fights with its own weapon and no other."},
	"commander": {"two_handed": true, "name": "Commander", "weapon": "sword", "arrows": 0, "hp": 110.0, "speed": 1.05, "ranged": true, "hidden": true, "unavailable": true, "unique": true, "no_bots": true,
		"desc": "First prize in VRAIN tournaments. Only one Commander per match; never a bot. Command rallies allies, then becomes Last Command at level 10."},
}

static func icon(id: String) -> String:
	return "crest_%s" % id


static func color(id: String) -> Color:
	return {"commander": Color(0.78, 0.59, 0.2), "infantry": Color(0.62, 0.2, 0.14), "ranger": Color(0.22, 0.46, 0.26), "heavy": Color(0.36, 0.4, 0.48),
		"adept": Color(0.3, 0.36, 0.72), "chivalry": Color(0.68, 0.48, 0.16), "magician": Color(0.36, 0.26, 0.66), "revenant": Color(0.16, 0.48, 0.5), "artificer": Color(0.52, 0.37, 0.22), "monk": Color(0.76, 0.46, 0.14), "plague_doctor": Color(0.26, 0.32, 0.24),
		"bandit": Color(0.48, 0.23, 0.36), "cartographer": Color(0.25, 0.56, 0.82), "harpooner": Color(0.14, 0.3, 0.46), "tidecaller": Color(0.18, 0.66, 0.62), "ferryman": Color(0.72, 0.68, 0.56),
		"ascendant": Color(0.62, 0.66, 0.24), "magitechian": Color(0.24, 0.5, 0.86)}[id]


## Some classes share a body with another, but not its clothes or its gear.
static func dress(body: Node3D, id: String) -> void:
	ClassGear.wear(body, id)


## The weapon groups a class can wield, in the order the screens show them: Melee, Two-Handed,
## Ranged, and Exclusive Weapon when it has one of its own. Codex, Armory and class screens all ask here.
static func weapon_categories(id: String) -> Array[String]:
	var d: Dictionary = ALL[id]
	var out: Array[String] = []
	var own := WeaponDefs.ALL.keys().any(func(w: String) -> bool: return WeaponDefs.ALL[w].get("only", "") == id) or id == "monk"
	if not d.get("no_weapons", false) and not d.get("own_weapon", false):
		out.append("melee")
		if d.get("two_handed", false):
			out.append("two_handed")
		# The Magician's only ranged weapon is its own Staff.
		if d.get("ranged", false) and id != "magician":
			out.append("ranged")
	if own:
		out.append("exclusive")
	return out


## Switched off for now: nobody can play, buy or be given it. Phones that own it keep it, so it
## comes back to them when the flag goes.
static func disabled(id: String) -> bool:
	return bool(ALL.get(id, {}).get("disabled", false))


## The classes this phone can play. Some have to be bought or earned first.
static func available() -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		if Game.owns_class(id) and not disabled(id):
			out.append(id)
	return out


static func for_sale() -> Array[String]:
	var out: Array[String] = []
	for id: String in ALL:
		if price(id) > 0 and not disabled(id):
			out.append(id)
	return out


static func price(id: String) -> int:
	return int(ALL[id].get("price", 0))


static func xp_for_level(level: int) -> int:
	return XP_TO_NEXT[clampi(level - 1, 0, XP_TO_NEXT.size() - 1)]


## All maps share the same clock. Combat fills the remaining gap, with stronger rewards once
## professions are online. The allowance caps the lead even if an encounter spawns many targets.
static func survival_xp(seconds: float) -> int:
	var opening := minf(seconds, EARLY_XP_END) * 1.3
	var middle := clampf(seconds - EARLY_XP_END, 0.0, ENDGAME_XP_CATCHUP - EARLY_XP_END) * 3.77
	var catchup := maxf(0.0, seconds - ENDGAME_XP_CATCHUP) * 11.2
	return floori(opening + middle + catchup + 0.0001)


static func combat_xp(seconds: float, credit: float) -> float:
	return credit * (EARLY_KILL_XP if seconds < EARLY_XP_END else LATE_KILL_XP)


static func combat_allowance(seconds: float) -> int:
	return floori(EARLY_KILL_XP + minf(seconds, EARLY_XP_END) * 0.74 + maxf(0.0, seconds - EARLY_XP_END) * 1.8)
