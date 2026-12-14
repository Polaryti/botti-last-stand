class_name PowerDefs
## Timed potions and familiars, plus food. Icons are built from simple shapes.

const POTION_TIME := 20.0
const FAMILIAR_TIME := 20.0
const SENSOR_RANGE := 20.0
## The Sunken Crown (Port Vael): dropped by the Hollow Sovereign, or washed up in a versus match. Worn
## until you fall (CROWN_TIME is "for good"), then it falls where you do.
const CROWN := "sunken_crown"
const CROWN_TIME := 99999.0


## What a relic tells you as you take it up.
static func relic_banner(id: String) -> String:
	match id:
		EYE: return "The Oracle's Eye: enemies within %d m are marked and your blows land %d%% harder, until you fall" % [int(EYE_RANGE), roundi((EYE_DAMAGE - 1.0) * 100.0)]
		HART: return "The Heart of the White Hart: you run %d%% faster and heal %d health a second, until you fall" % [roundi((HART_SPEED - 1.0) * 100.0), int(HART_REGEN)]
		MANTLE: return "The Mantle of Leaves: stand still for %d s and you are hidden as in a thicket, anywhere, until you fall" % int(MANTLE_STILL)
	return "You wear the Sunken Crown. Everyone can see where you are"
const CROWN_DAMAGE := 1.25
## Fontanova's relic, from the oracle's sanctum (FontaRites): it marks and it sharpens.
const EYE := "oracle_eye"
const EYE_RANGE := 36.0
const EYE_DAMAGE := 1.2
## Royal Jelly, from a broken Beehive (FontaMind): all your strength back at once, and quicker hands.
const JELLY_TIME := 45.0
const JELLY_RATE := 0.25
const CROWN_REGEN := 2.0 # health a second
## Selvaria's second relic, from the White Hart (SelvaWildMind): swifter, and healing, until you fall.
const HART := "white_hart_heart"
const HART_SPEED := 1.25
const HART_REGEN := 3.0 # health a second
## The Trophy Hall's relic (SelvaHall, DEC-025): stand still this long and you are hidden (SelvaHunt).
const MANTLE := "mantle_of_leaves"
const MANTLE_STILL := 1.0

const ALL := {
	"speed": {"name": "Speed", "desc": "Run 40% faster.", "time": POTION_TIME, "color": Color(1.0, 0.85, 0.25), "familiar": false, "weight": 3.0},
	"sensor": {"name": "Sensor", "desc": "Reveals the direction of enemies and weapons within 20 m.", "time": POTION_TIME, "color": Color(0.35, 0.9, 1.0), "familiar": false, "weight": 3.0},
	"fire_arrows": {"name": "Fire Arrows", "arrow_effect": true, "desc": "Arrows and musket balls burn targets for %s s and light up the dark." % ZombieDefs.BURN_SECONDS, "time": POTION_TIME, "color": Color(1.0, 0.45, 0.12), "familiar": false, "weight": 2.5},
	"bounce_arrows": {"name": "Bouncing Arrows", "arrow_effect": true, "desc": "Arrows and musket balls ricochet to up to %d more enemies." % BOUNCES, "time": POTION_TIME, "color": Color(0.74, 0.45, 1.0), "familiar": false, "weight": 2.5},
	"angel": {"name": "Angel", "desc": "Heals %d health every %s s." % [ANGEL_HEAL, ANGEL_INTERVAL], "time": FAMILIAR_TIME, "color": Color(0.96, 0.94, 0.78), "familiar": true, "weight": 1.0},
	"daemon": {"name": "Daemon", "desc": "+80% damage.", "time": FAMILIAR_TIME, "color": Color(0.95, 0.2, 0.16), "familiar": true, "weight": 1.0},
	"archer": {"name": "Archer", "desc": "Shoots a visible enemy within %s m every %s s." % [ARCHER_RANGE, ARCHER_INTERVAL], "time": FAMILIAR_TIME, "color": Color(0.4, 0.82, 0.35), "familiar": true, "weight": 1.0},
	"thunder": {"name": "Thunder", "desc": "Every %s s, strikes an enemy within %s m for %s lightning damage in a %s m radius." % [THUNDER_INTERVAL, THUNDER_RANGE, THUNDER_DAMAGE, THUNDER_RADIUS], "time": FAMILIAR_TIME, "color": Color(0.5, 0.7, 1.0), "familiar": true, "weight": 1.0},
	"raven": {"name": "Raven", "desc": "Reveals enemies within 32 m through walls.", "time": FAMILIAR_TIME, "color": Color(0.55, 0.45, 0.8), "familiar": true, "weight": 1.0},
	"ghost": {"name": "Ghost Knight", "desc": "Summons a knight to fight beside you and draw enemy attacks.", "time": FAMILIAR_TIME, "color": Color(0.55, 0.9, 1.0), "familiar": true, "weight": 1.0},
	"imp": {"name": "Thief Imp", "desc": "Fetches the nearest usable supply within %s m every %s s. Skips weapons." % [IMP_RANGE, IMP_INTERVAL], "time": FAMILIAR_TIME, "color": Color(0.9, 0.65, 0.2), "familiar": true, "weight": 1.0},
	"bell_spirit": {"maps": ["village", "fort"], "name": "Bell Spirit", "desc": "Every %s s, stuns enemies within %s m for %s s." % [BELL_INTERVAL, BELL_RADIUS, BELL_STUN], "time": FAMILIAR_TIME, "color": Color(1.0, 0.85, 0.45), "familiar": true, "weight": 1.0},
	# A Pathfinder find: never random loot, and only a Pathfinder can take it.
	"lantern": {"spec": "pathfinder", "name": "Wayfinder's Lantern", "desc": "Pathfinder only. Reveals enemies within 30 m, extends your light and makes you run 15% faster.", "time": POTION_TIME, "color": Color(1.0, 0.78, 0.36), "familiar": false, "weight": 0.0},
	"rat": {"maps": ["village", "fort"], "name": "Plague Rat", "desc": "Leaves poison puddles that deal %s damage per second for %s s." % [POISON_DPS, POISON_TIME], "time": FAMILIAR_TIME, "color": Color(0.5, 0.85, 0.3), "familiar": true, "weight": 1.0},
	# Beyond the Mists: found only in the Valleys of Mesenlla and at Mist Bastion.
	"stone_sprite": {"maps": SpawnRules.MESENLLA, "name": "Stone Sprite", "desc": "Blocks the next hit and knocks back the attacker. The ward recharges in %s s." % STONE_INTERVAL, "time": FAMILIAR_TIME, "color": Color(0.6, 0.66, 0.58), "familiar": true, "weight": 1.0},
	"mistberry_draught": {"maps": SpawnRules.MESENLLA, "named": true, "name": "Mistberry Draught", "desc": "Leave a mist trail. In the mist you are invisible and heal %s health per second." % MISTBERRY_HEAL, "time": POTION_TIME, "color": Color(0.62, 0.78, 0.95), "familiar": false, "weight": 2.0},
	# A relic: never random loot, never in the Sandbox's rows.
	"sunken_crown": {"maps": ["vael"], "relic": true, "named": true, "name": "Sunken Crown", "desc": "+25% damage and heal 2 health per second. Everyone sees your position. Dropped on death.", "time": CROWN_TIME, "color": Color(0.98, 0.78, 0.3), "familiar": false, "weight": 0.0},
	"white_hart_heart": {"maps": ["selvaria"], "relic": true, "named": true, "name": "Heart of the White Hart", "desc": "+25% movement speed and heal 3 health per second. Lost on death.", "time": CROWN_TIME, "color": Color(0.88, 1.0, 0.8), "familiar": false, "weight": 0.0},
	"mantle_of_leaves": {"maps": ["selvaria"], "relic": true, "named": true, "name": "Mantle of Leaves", "desc": "Stand still for 1 s and you are hidden as in a thicket, anywhere: enemies have to come much closer to see you. Firelight, burning or attacking gives you away. Lost on death.", "time": CROWN_TIME, "color": Color(0.55, 0.8, 0.4), "familiar": false, "weight": 0.0},
	"oracle_eye": {"maps": ["fontanova"], "relic": true, "named": true, "name": "Oracle's Eye", "desc": "+20% damage. Reveals enemies within 36 m through walls. Lost on death.", "time": CROWN_TIME, "color": Color(0.72, 0.5, 1.0), "familiar": false, "weight": 0.0},
	"honeycomb": {"maps": ["fontanova"], "name": "Honeycomb", "desc": "Every 2 s, stings your last target or the nearest enemy within 10 m for 10 damage and poisons them for 4 damage per second for 3 s. Drops Honey every 15 s.", "time": FAMILIAR_TIME, "color": Color(1.0, 0.74, 0.22), "familiar": true, "weight": 1.0},
	"mystery_flask": {"maps": ["fontanova"], "named": true, "name": "Mysterious Flask", "desc": "Grants 40% faster movement, +30% damage, 30% less damage taken or healing of 4 health per second. A 1 in 8 chance to poison you for 5 s instead.", "time": 10.0, "color": Color(0.7, 0.5, 1.0), "familiar": false, "weight": 2.0},
	"antler_charm": {"maps": SpawnRules.MESENLLA, "named": true, "name": "Antler Charm", "desc": "Hits root grounded enemies for %s s, at most once per enemy every %s s." % [ANTLER_ROOT, ANTLER_AGAIN], "time": POTION_TIME, "color": Color(0.55, 0.78, 0.32), "familiar": false, "weight": 2.0},
}

const FOODS := {
	"apple": {"name": "Apple", "heal": 12.0, "weight": 3.0},
	"bread": {"name": "Bread", "heal": 20.0, "weight": 3.0},
	"cheese": {"name": "Cheese", "heal": 25.0, "weight": 2.0},
	"meat": {"name": "Roast Meat", "heal": 40.0, "weight": 1.0},
	# Fontanova: never random food, only from its bees and its hives (FontaMind).
	"royal_jelly": {"name": "Royal Jelly", "heal": 999.0, "weight": 0.0, "maps": ["fontanova"], "jelly": true},
	"honey": {"name": "Honey", "heal": 25.0, "weight": 0.0, "maps": ["fontanova"], "haste": true},
}
## Honey runs through you: this much faster for this many seconds.
const HONEY_SPEED := 0.3
const HONEY_HASTE := 6.0

const ARCHER_INTERVAL := 1.0
const ARCHER_RANGE := 22.0
const ANGEL_INTERVAL := 3.0
const ANGEL_HEAL := 6.0
const THUNDER_INTERVAL := 5.0
const THUNDER_RANGE := 26.0
const THUNDER_RADIUS := 5.0
const THUNDER_DAMAGE := 50.0
const DAEMON_MULTIPLIER := 1.8
const RAVEN_RANGE := 32.0
const IMP_INTERVAL := 4.0
const IMP_RANGE := 28.0
const BELL_INTERVAL := 6.0
const BELL_RADIUS := 10.0
const BELL_STUN := 1.5
const RAT_INTERVAL := 1.1
const POISON_TIME := 6.0
const POISON_DPS := 10.0
const BOUNCES := 2
const LANTERN_RANGE := 30.0
const STONE_INTERVAL := 5.0 # the Stone Sprite raises a ward this long after the last one was spent
const STONE_KNOCK := 9.0
## The Honeycomb (Fontanova): its bees, and the Honey it brings.
const COMB_INTERVAL := 2.0
const COMB_REACH := 10.0
const COMB_STING := 10.0
const COMB_POISON := Vector2(4.0, 3.0) # a second, for this long
const COMB_FORAGE := 15.0
## The Mysterious Flask (Fontanova): what it might be.
const FLASK_BAD := 0.125 # one in 8
const FLASK_POISON := 5.0
const FLASK_GIFTS := [
	{"name": "Swiftness", "effect": "40% faster", "buffs": {"speed": 0.4}},
	{"name": "Fury", "effect": "+30% damage", "buffs": {"melee_damage": 0.3, "ranged_damage": 0.3, "spell_damage": 0.3}},
	{"name": "Iron Skin", "effect": "30% less damage taken", "buffs": {"damage_taken": -0.3}},
	{"name": "Vigour", "effect": "Heal 4 health per second", "buffs": {"regen": 4.0}},
]
const STONE_STAGGER := 0.5
const MIST_TRAIL_EVERY := 0.35 # the Mistberry Draught leaves a patch of mist this often
const MIST_TRAIL_LIFE := 5.0
const MIST_TRAIL_RADIUS := 1.6
const MISTBERRY_HEAL := 3.0 # a second, while you stand in your mist
const ANTLER_ROOT := 1.5
const ANTLER_AGAIN := 4.0 # from being caught until the same enemy can be caught again

static var _meshes := {}
static var _moving := {}


## One of the stones of a Stone Sprite's ward.
static func ward_stone_mesh() -> Mesh:
	if not _meshes.has("ward_stone"):
		var l := LowPoly.new()
		l.box(Vector3.ZERO, Vector3(0.16, 0.13, 0.14), Color(0.52, 0.5, 0.46), Vector3(15, 30, 10))
		l.box(Vector3(0, 0.07, 0), Vector3(0.1, 0.03, 0.08), Color(0.3, 0.48, 0.22))
		l.box(Vector3(0, 0.0, 0.075), Vector3(0.05, 0.02, 0.01), Color(0.55, 1.0, 0.9))
		_meshes["ward_stone"] = l.commit()
	return _meshes["ward_stone"]


static func pick_weighted(table: Dictionary) -> String:
	var total := 0.0
	for id: String in table:
		total += float(table[id]["weight"])
	var r := randf() * total
	for id: String in table:
		r -= float(table[id]["weight"])
		if r <= 0.0:
			return id
	return table.keys()[0]


static func pick_potion(map_id := "", allow_arrow_effects := true) -> String:
	var t := {}
	for id: String in ALL:
		if not allow_arrow_effects and ALL[id].get("arrow_effect", false):
			continue
		if not ALL[id]["familiar"] and not ALL[id].has("spec") and not ALL[id].get("relic", false) and SpawnRules.allows(ALL[id], map_id):
			t[id] = ALL[id]
	return pick_weighted(t)


## What the Codex, the HUD and the pickup call it: "Speed Potion", but "Mistberry Draught".
static func title(id: String) -> String:
	var d: Dictionary = ALL[id]
	return str(d["name"]) if d["familiar"] or d.has("spec") or d.get("named", false) else "%s Potion" % d["name"]


static func effect_description(id: String, seconds: float) -> String:
	var power: Dictionary = ALL[id]
	if power.get("relic", false):
		return power["desc"]
	var duration := "Buff duration" if id == "mystery_flask" else "Duration"
	return "%s %s: %s s." % [power["desc"], duration, snappedf(seconds, 0.1)]


static func food_description(id: String) -> String:
	var food: Dictionary = FOODS[id]
	if food.get("jelly", false):
		return "Fully heals you, refills mana and resets select cooldowns. +%d%% melee and spell attack speed for %s s." % [roundi(JELLY_RATE * 100.0), JELLY_TIME]
	var desc := "Heals %d health." % int(food["heal"])
	if food.get("haste", false):
		desc += " Run %d%% faster for %s s." % [roundi(HONEY_SPEED * 100.0), HONEY_HASTE]
	return desc


static func pick_familiar(map_id := "") -> String:
	var t := {}
	for id: String in ALL:
		if ALL[id]["familiar"] and SpawnRules.allows(ALL[id], map_id):
			t[id] = ALL[id]
	return pick_weighted(t)


## How a familiar moves at your shoulder: wings beat, and a rat scurries.
static func familiar_material(id: String) -> ShaderMaterial:
	if not _moving.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/familiar.gdshader")
		m.set_shader_parameter("flap", {"angel": 0.6, "daemon": 0.8, "raven": 1.0, "imp": 0.5}.get(id, 0.0))
		m.set_shader_parameter("scurry", 1.0 if id == "rat" else 0.0)
		_moving[id] = m
	return _moving[id]


static func mesh(id: String) -> Mesh:
	if _meshes.has(id):
		return _meshes[id]
	var l := LowPoly.new()
	match id:
		"apple":
			l.prism(Vector3(0, -0.14, 0), Vector3(0, 0.14, 0), 0.17, 0.15, 7, Color(0.8, 0.13, 0.12))
			l.prism(Vector3(0, 0.14, 0), Vector3(0, 0.26, 0), 0.015, 0.015, 4, Color(0.3, 0.2, 0.1))
			l.box(Vector3(0.05, 0.22, 0), Vector3(0.1, 0.02, 0.06), Color(0.3, 0.6, 0.2))
		"bread":
			l.box(Vector3.ZERO, Vector3(0.5, 0.2, 0.26), Color(0.76, 0.5, 0.24))
			l.box(Vector3(0, 0.11, 0), Vector3(0.42, 0.08, 0.2), Color(0.6, 0.36, 0.16))
		"cheese":
			l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), 0.24, 0.24, 3, Color(0.95, 0.78, 0.25))
		"meat":
			l.prism(Vector3(-0.3, 0, 0), Vector3(0.1, 0, 0), 0.05, 0.05, 5, Color(0.9, 0.88, 0.78))
			l.prism(Vector3(-0.08, 0, 0), Vector3(0.28, 0, 0), 0.13, 0.2, 7, Color(0.5, 0.22, 0.12))
		"royal_jelly":
			# A little glass jar of royal jelly, gold and glowing, sealed with dark wax, wrapped in comb.
			l.prism(Vector3(0, -0.14, 0), Vector3(0, 0.1, 0), 0.12, 0.12, 8, Color(1.0, 0.86, 0.35))
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.15, 0), 0.12, 0.08, 8, Color(0.98, 0.9, 0.6))
			l.prism(Vector3(0, 0.15, 0), Vector3(0, 0.21, 0), 0.085, 0.08, 8, Color(0.4, 0.22, 0.1))
			for k in 6:
				var a := TAU * k / 6.0
				l.prism(Vector3(cos(a) * 0.13, -0.12, sin(a) * 0.13), Vector3(cos(a) * 0.13, -0.04, sin(a) * 0.13), 0.035, 0.035, 6, Color(0.9, 0.62, 0.15))
		"honey":
			# A clay pot of honey, a waxed cloth tied over it, honey run down its side.
			l.prism(Vector3(0, -0.16, 0), Vector3(0, 0.08, 0), 0.13, 0.17, 8, Color(0.66, 0.36, 0.2))
			l.prism(Vector3(0, 0.08, 0), Vector3(0, 0.16, 0), 0.17, 0.1, 8, Color(0.6, 0.32, 0.18))
			l.prism(Vector3(0, 0.15, 0), Vector3(0, 0.2, 0), 0.13, 0.14, 8, Color(0.9, 0.84, 0.66))
			l.prism(Vector3(0, 0.2, 0), Vector3(0, 0.24, 0), 0.08, 0.02, 6, Color(0.9, 0.84, 0.66))
			l.prism(Vector3(0.16, 0.08, 0.02), Vector3(0.15, -0.06, 0.03), 0.03, 0.015, 5, Color(1.0, 0.72, 0.12))
			l.prism(Vector3(0.0, 0.17, 0.0), Vector3(0.0, 0.175, 0.0), 0.12, 0.12, 8, Color(1.0, 0.75, 0.16))
		"arrows":
			for i in 5:
				var x := -0.1 + i * 0.05
				l.prism(Vector3(x, -0.3, 0), Vector3(x, 0.26, 0), 0.012, 0.012, 4, WeaponDefs.LIGHT_WOOD)
				l.prism(Vector3(x, 0.26, 0), Vector3(x, 0.36, 0), 0.026, 0.0, 4, WeaponDefs.STEEL)
				l.box(Vector3(x, -0.3, 0), Vector3(0.012, 0.12, 0.05), Color(0.9, 0.9, 0.85))
			l.box(Vector3(0, -0.02, 0), Vector3(0.3, 0.05, 0.1), WeaponDefs.WOOD)
		"angel":
			var white := Color(0.97, 0.95, 0.88)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.1, 0), 0.12, 0.06, 6, white)
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.22, 0), 0.07, 0.07, 6, Color(1, 0.86, 0.7))
			l.box(Vector3(-0.16, 0.03, -0.03), Vector3(0.22, 0.14, 0.02), white, Vector3(0, 0, 20))
			l.box(Vector3(0.16, 0.03, -0.03), Vector3(0.22, 0.14, 0.02), white, Vector3(0, 0, -20))
			l.prism(Vector3(0, 0.29, 0), Vector3(0, 0.31, 0), 0.09, 0.09, 8, Color(1, 0.85, 0.25))
		"daemon":
			var red := Color(0.72, 0.1, 0.08)
			l.prism(Vector3(0, -0.18, 0), Vector3(0, 0.12, 0), 0.08, 0.12, 6, red)
			l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.24, 0), 0.09, 0.08, 6, red)
			l.prism(Vector3(-0.05, 0.22, 0), Vector3(-0.1, 0.36, 0), 0.025, 0.0, 4, Color(0.1, 0.08, 0.08))
			l.prism(Vector3(0.05, 0.22, 0), Vector3(0.1, 0.36, 0), 0.025, 0.0, 4, Color(0.1, 0.08, 0.08))
			l.box(Vector3(-0.17, 0.05, -0.02), Vector3(0.22, 0.12, 0.02), Color(0.25, 0.05, 0.05), Vector3(0, 0, -25))
			l.box(Vector3(0.17, 0.05, -0.02), Vector3(0.22, 0.12, 0.02), Color(0.25, 0.05, 0.05), Vector3(0, 0, 25))
			l.box(Vector3(-0.035, 0.19, 0.08), Vector3(0.03, 0.03, 0.02), Color(1, 0.9, 0.2))
			l.box(Vector3(0.035, 0.19, 0.08), Vector3(0.03, 0.03, 0.02), Color(1, 0.9, 0.2))
		"archer":
			var green := Color(0.22, 0.45, 0.2)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.14, 0), 0.13, 0.05, 6, green)
			l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.3, 0), 0.08, 0.0, 6, green)
			l.prism(Vector3(0, 0.08, 0.02), Vector3(0, 0.17, 0.02), 0.05, 0.05, 6, Color(0.95, 0.78, 0.62))
			l.prism(Vector3(0.15, -0.15, 0), Vector3(0.21, 0.02, 0), 0.01, 0.01, 4, WeaponDefs.WOOD)
			l.prism(Vector3(0.21, 0.02, 0), Vector3(0.15, 0.19, 0), 0.01, 0.01, 4, WeaponDefs.WOOD)
		"thunder":
			var cloud := Color(0.38, 0.45, 0.6)
			l.box(Vector3(0, 0.1, 0), Vector3(0.36, 0.14, 0.2), cloud)
			l.box(Vector3(-0.09, 0.2, 0), Vector3(0.16, 0.12, 0.14), cloud.lightened(0.2))
			l.box(Vector3(0.09, 0.18, 0), Vector3(0.16, 0.1, 0.14), cloud.lightened(0.1))
			var y := Color(1.0, 0.92, 0.3)
			l.box(Vector3(0.02, -0.03, 0), Vector3(0.05, 0.14, 0.04), y, Vector3(0, 0, 25))
			l.box(Vector3(-0.01, -0.15, 0), Vector3(0.05, 0.14, 0.04), y, Vector3(0, 0, -25))
		"raven":
			var black := Color(0.09, 0.08, 0.13)
			l.prism(Vector3(0, -0.02, -0.12), Vector3(0, 0.02, 0.15), 0.06, 0.09, 6, black)
			l.prism(Vector3(0, 0.05, 0.14), Vector3(0, 0.08, 0.26), 0.07, 0.06, 6, black)
			l.prism(Vector3(0, 0.07, 0.26), Vector3(0, 0.05, 0.38), 0.03, 0.0, 4, Color(0.7, 0.6, 0.2))
			l.box(Vector3(-0.2, 0.05, 0.03), Vector3(0.34, 0.015, 0.16), black.lightened(0.1), Vector3(0, 0, 22))
			l.box(Vector3(0.2, 0.05, 0.03), Vector3(0.34, 0.015, 0.16), black.lightened(0.1), Vector3(0, 0, -22))
			l.box(Vector3(0.035, 0.1, 0.27), Vector3(0.02, 0.02, 0.01), Color(1, 0.9, 0.3))
			l.box(Vector3(-0.035, 0.1, 0.27), Vector3(0.02, 0.02, 0.01), Color(1, 0.9, 0.3))
		"ghost":
			var g := Color(0.55, 0.9, 1.0)
			l.prism(Vector3(0, -0.26, 0), Vector3(0, 0.1, 0), 0.05, 0.14, 7, g.darkened(0.2))
			l.box(Vector3(0, 0.2, 0), Vector3(0.15, 0.17, 0.15), g)
			l.box(Vector3(0, 0.2, 0.078), Vector3(0.11, 0.025, 0.01), Color(0.03, 0.08, 0.14))
			l.box(Vector3(0.18, 0.1, 0.04), Vector3(0.03, 0.42, 0.02), WeaponDefs.STEEL)
			l.box(Vector3(0.18, 0.0, 0.04), Vector3(0.12, 0.03, 0.03), WeaponDefs.BRASS)
		"imp":
			var o := Color(0.72, 0.42, 0.14)
			l.prism(Vector3(0, -0.16, 0), Vector3(0, 0.07, 0), 0.09, 0.08, 6, o)
			l.prism(Vector3(0, 0.07, 0), Vector3(0, 0.22, 0), 0.1, 0.08, 6, o)
			l.prism(Vector3(-0.09, 0.16, 0), Vector3(-0.22, 0.24, 0), 0.04, 0.0, 4, o.darkened(0.2))
			l.prism(Vector3(0.09, 0.16, 0), Vector3(0.22, 0.24, 0), 0.04, 0.0, 4, o.darkened(0.2))
			l.prism(Vector3(0.16, -0.14, -0.04), Vector3(0.16, 0.03, -0.04), 0.09, 0.05, 6, Color(0.62, 0.5, 0.3))
			l.box(Vector3(0.035, 0.16, 0.085), Vector3(0.025, 0.02, 0.01), Color(1, 0.95, 0.3))
			l.box(Vector3(-0.035, 0.16, 0.085), Vector3(0.025, 0.02, 0.01), Color(1, 0.95, 0.3))
		"bell_spirit":
			var b := WeaponDefs.BRASS.lightened(0.15)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.05, 0), 0.2, 0.1, 9, b)
			l.prism(Vector3(0, 0.05, 0), Vector3(0, 0.19, 0), 0.1, 0.03, 9, b)
			l.prism(Vector3(0, 0.19, 0), Vector3(0, 0.25, 0), 0.03, 0.03, 5, b.darkened(0.3))
			l.prism(Vector3(0, -0.26, 0), Vector3(0, -0.2, 0), 0.03, 0.04, 5, Color(0.25, 0.2, 0.15))
			l.box(Vector3(0.05, -0.02, 0.15), Vector3(0.025, 0.04, 0.01), Color(0.1, 0.05, 0.03))
			l.box(Vector3(-0.05, -0.02, 0.15), Vector3(0.025, 0.04, 0.01), Color(0.1, 0.05, 0.03))
		"rat":
			var r := Color(0.33, 0.36, 0.28)
			l.prism(Vector3(0, -0.05, -0.2), Vector3(0, 0.0, 0.1), 0.06, 0.12, 7, r)
			l.prism(Vector3(0, 0.0, 0.1), Vector3(0, -0.02, 0.3), 0.09, 0.0, 6, r.lightened(0.1))
			l.prism(Vector3(0, -0.05, -0.2), Vector3(0, -0.08, -0.5), 0.016, 0.004, 4, Color(0.6, 0.45, 0.45))
			l.box(Vector3(0.06, 0.09, 0.1), Vector3(0.07, 0.09, 0.012), Color(0.6, 0.45, 0.45))
			l.box(Vector3(-0.06, 0.09, 0.1), Vector3(0.07, 0.09, 0.012), Color(0.6, 0.45, 0.45))
			l.box(Vector3(0.04, 0.03, 0.2), Vector3(0.02, 0.02, 0.01), Color(0.6, 1.0, 0.25))
			l.box(Vector3(-0.04, 0.03, 0.2), Vector3(0.02, 0.02, 0.01), Color(0.6, 1.0, 0.25))
		"lantern":
			# A brass lantern with a warm flame behind its panes.
			var brass := Color(0.78, 0.6, 0.24)
			l.prism(Vector3(0, -0.24, 0), Vector3(0, -0.18, 0), 0.15, 0.15, 6, brass.darkened(0.2))
			l.prism(Vector3(0, -0.18, 0), Vector3(0, 0.12, 0), 0.12, 0.12, 6, Color(1.0, 0.86, 0.5))
			l.prism(Vector3(0, -0.12, 0), Vector3(0, 0.04, 0), 0.05, 0.03, 5, Color(1.0, 0.55, 0.15))
			for i in 6:
				var a := TAU * i / 6.0
				l.box(Vector3(cos(a), 0, sin(a)) * 0.12 + Vector3(0, -0.03, 0), Vector3(0.02, 0.3, 0.02), brass)
			l.prism(Vector3(0, 0.12, 0), Vector3(0, 0.22, 0), 0.14, 0.04, 6, brass)
			l.prism(Vector3(-0.06, 0.22, 0), Vector3(0.06, 0.22, 0), 0.015, 0.015, 4, brass.darkened(0.3))
			l.box(Vector3(0, 0.29, 0), Vector3(0.14, 0.02, 0.02), brass.darkened(0.3))
		"stone_sprite":
			# A little spirit of the Ring of Stones: a rough stone with moss on its crown, glowing
			# rune-eyes, and pebbles that float about it.
			var stone := Color(0.52, 0.5, 0.46)
			l.box(Vector3(0, -0.02, 0), Vector3(0.26, 0.3, 0.24), stone, Vector3(8, 25, 6))
			l.box(Vector3(0.02, 0.12, 0.0), Vector3(0.2, 0.08, 0.2), stone.lightened(0.08), Vector3(-6, 10, 4))
			l.box(Vector3(0, 0.17, 0), Vector3(0.18, 0.04, 0.16), Color(0.3, 0.48, 0.22)) # moss
			l.box(Vector3(-0.05, 0.04, 0.12), Vector3(0.05, 0.03, 0.02), Color(0.55, 1.0, 0.9))
			l.box(Vector3(0.05, 0.04, 0.12), Vector3(0.05, 0.03, 0.02), Color(0.55, 1.0, 0.9))
			l.box(Vector3(0, -0.06, 0.125), Vector3(0.08, 0.015, 0.01), Color(0.55, 1.0, 0.9)) # a rune for a mouth
			for i in 3:
				var a := TAU * i / 3.0
				l.box(Vector3(cos(a) * 0.24, -0.12 + i * 0.06, sin(a) * 0.24), Vector3(0.07, 0.06, 0.07), stone.darkened(0.1), Vector3(20, 40 * i, 0))
		"mistberry_draught":
			# A round flask of pale mist, stoppered with bark, a sprig of dark berries tied at its neck.
			var glass := Color(0.62, 0.78, 0.95)
			l.prism(Vector3(0, -0.22, 0), Vector3(0, -0.02, 0), 0.12, 0.17, 8, glass.darkened(0.1))
			l.prism(Vector3(0, -0.02, 0), Vector3(0, 0.1, 0), 0.17, 0.07, 8, glass)
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.2, 0), 0.05, 0.05, 6, Color(0.85, 0.92, 1.0))
			l.prism(Vector3(0, 0.2, 0), Vector3(0, 0.26, 0), 0.06, 0.055, 6, Color(0.42, 0.3, 0.2))
			l.box(Vector3(0.07, 0.14, 0.04), Vector3(0.1, 0.02, 0.05), Color(0.25, 0.42, 0.2), Vector3(0, 0, 30))
			for i in 3:
				l.box(Vector3(0.1 + i * 0.03, 0.1 - i * 0.03, 0.06), Vector3(0.045, 0.045, 0.045), Color(0.3, 0.14, 0.42))
		"honeycomb":
			# A broken piece of wild comb: hexagonal wax cells, some capped, honey dripping from its foot,
			# and three of its bees clinging to it.
			var wax := Color(0.95, 0.72, 0.24)
			for i in 7:
				var c := Vector3.ZERO if i == 0 else Vector3(cos(TAU * i / 6.0) * 0.13, sin(TAU * i / 6.0) * 0.13, 0)
				l.prism(c + Vector3(0, 0, -0.06), c + Vector3(0, 0, 0.06), 0.072, 0.072, 6, wax.darkened(0.06 * (i % 3)))
				l.prism(c + Vector3(0, 0, 0.06), c + Vector3(0, 0, 0.065), 0.055, 0.055, 6, Color(1.0, 0.86, 0.4) if i % 2 == 0 else Color(0.7, 0.42, 0.12))
			l.prism(Vector3(0.0, -0.2, 0.0), Vector3(0.0, -0.3, 0.02), 0.03, 0.012, 5, Color(1.0, 0.7, 0.15)) # a drip
			l.prism(Vector3(0.1, -0.18, 0.0), Vector3(0.1, -0.24, 0.02), 0.022, 0.008, 5, Color(1.0, 0.7, 0.15))
			for k in 3:
				var at := Vector3([-0.16, 0.18, 0.04][k], [0.12, -0.04, 0.2][k], 0.1)
				l.prism(at + Vector3(-0.035, 0, 0), at + Vector3(0.035, 0, 0), 0.025, 0.02, 5, Color(0.95, 0.78, 0.2))
				l.box(at, Vector3(0.012, 0.05, 0.05), Color(0.12, 0.08, 0.05))
				l.box(at + Vector3(0, 0.03, 0), Vector3(0.05, 0.012, 0.04), Color(0.85, 0.95, 1.0))
		"mystery_flask":
			# A pear-shaped flask of shifting colours, violet below and green above, a gold-wired cork and
			# a cult seal of wax on a cord.
			l.prism(Vector3(0, -0.24, 0), Vector3(0, -0.04, 0), 0.1, 0.17, 9, Color(0.6, 0.38, 0.95))
			l.prism(Vector3(0, -0.04, 0), Vector3(0, 0.1, 0), 0.17, 0.07, 9, Color(0.48, 0.9, 0.5))
			l.prism(Vector3(0, 0.1, 0), Vector3(0, 0.2, 0), 0.05, 0.05, 7, Color(0.85, 0.95, 0.9))
			l.prism(Vector3(0, 0.2, 0), Vector3(0, 0.27, 0), 0.06, 0.055, 7, Color(0.5, 0.34, 0.2))
			l.prism(Vector3(0, 0.25, 0), Vector3(0, 0.26, 0), 0.065, 0.065, 7, Color(0.95, 0.78, 0.3))
			l.prism(Vector3(0.05, 0.12, 0.03), Vector3(0.12, -0.02, 0.1), 0.008, 0.008, 3, Color(0.3, 0.2, 0.14))
			l.prism(Vector3(0.12, -0.02, 0.1), Vector3(0.12, -0.02, 0.13), 0.045, 0.045, 8, Color(0.75, 0.15, 0.2))
			l.box(Vector3(-0.08, -0.1, 0.12), Vector3(0.03, 0.05, 0.02), Color(1.0, 1.0, 1.0)) # a glint
		"antler_charm":
			# A small antler bound with green twine on a cord, a leaf tied to it.
			var antler := Color(0.88, 0.84, 0.72)
			l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.05, 0), 0.04, 0.03, 5, antler)
			l.prism(Vector3(0, 0.05, 0), Vector3(-0.12, 0.24, 0), 0.03, 0.012, 4, antler)
			l.prism(Vector3(0, 0.05, 0), Vector3(0.1, 0.22, 0), 0.03, 0.012, 4, antler)
			l.prism(Vector3(0, -0.06, 0), Vector3(0.12, 0.04, 0), 0.025, 0.0, 4, antler)
			l.prism(Vector3(-0.06, 0.14, 0), Vector3(-0.17, 0.14, 0), 0.018, 0.0, 4, antler)
			l.box(Vector3(0, -0.1, 0), Vector3(0.1, 0.06, 0.1), Color(0.3, 0.55, 0.22)) # the twine
			l.prism(Vector3(0, 0.05, 0), Vector3(0, 0.34, -0.02), 0.008, 0.008, 3, Color(0.45, 0.32, 0.2)) # the cord
			l.box(Vector3(0.07, -0.16, 0.03), Vector3(0.1, 0.02, 0.06), Color(0.36, 0.6, 0.26), Vector3(0, 0, -30))
		"sunken_crown":
			# The Sunken Crown, tarnished and crusted from the sea (VaelModels.crown).
			VaelModels.crown(l, Vector3(0, -0.12, 0), 0.2)
		"mantle_of_leaves":
			# The Mantle of Leaves: a hooded cloak folded over itself, sewn all over with overlapping
			# leaves, a wooden toggle at its throat.
			var leaf := Color(0.36, 0.58, 0.26)
			var leaf_dark := Color(0.22, 0.4, 0.18)
			l.ovoid(Vector3(0, -0.04, 0), Vector3(0.22, 0.16, 0.13), leaf_dark, leaf_dark.darkened(0.3), 3, 10)
			l.ovoid(Vector3(0, 0.14, -0.02), Vector3(0.12, 0.12, 0.11), leaf_dark, leaf_dark.darkened(0.3), 3, 9) # the hood
			for k in 14:
				var a := k * 2.4
				var row := k % 3
				var at := Vector3(cos(a) * (0.17 - row * 0.03), -0.12 + row * 0.1, 0.06 + sin(a) * 0.07)
				l.turned_box(at, Vector3(0.08, 0.045, 0.012), leaf if k % 2 == 0 else leaf.lightened(0.15), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.4))
			l.prism(Vector3(-0.04, 0.05, 0.13), Vector3(0.04, 0.05, 0.13), 0.015, 0.015, 5, Color(0.5, 0.34, 0.2)) # the toggle
		"white_hart_heart":
			# The Heart of the White Hart: a pale heart, faintly green, two small silver antlers rising from it.
			var pale := Color(0.9, 1.0, 0.82)
			var shade := Color(0.6, 0.82, 0.5)
			for sx: float in [-1.0, 1.0]:
				l.ovoid(Vector3(sx * 0.08, 0.06, 0), Vector3(0.11, 0.11, 0.09), pale, shade, 4, 9)
				l.prism(Vector3(sx * 0.05, 0.14, 0), Vector3(sx * 0.12, 0.34, -0.02), 0.018, 0.008, 4, Color(0.86, 0.88, 0.92))
				l.prism(Vector3(sx * 0.09, 0.24, -0.01), Vector3(sx * 0.03, 0.32, 0.02), 0.012, 0.004, 4, Color(0.86, 0.88, 0.92))
			l.prism(Vector3(0, 0.02, 0), Vector3(0, -0.2, 0), 0.15, 0.0, 8, pale)
		_:
			# A potion bottle, tinted per potion.
			var col: Color = ALL[id]["color"]
			l.prism(Vector3(0, -0.22, 0), Vector3(0, 0.06, 0), 0.15, 0.15, 7, col)
			l.prism(Vector3(0, 0.06, 0), Vector3(0, 0.16, 0), 0.15, 0.05, 7, col.lightened(0.15))
			l.prism(Vector3(0, 0.16, 0), Vector3(0, 0.24, 0), 0.05, 0.05, 6, Color(0.85, 0.9, 0.95))
			l.prism(Vector3(0, 0.24, 0), Vector3(0, 0.3, 0), 0.055, 0.055, 6, Color(0.5, 0.33, 0.18))
	var m := l.commit()
	_meshes[id] = m
	return m
