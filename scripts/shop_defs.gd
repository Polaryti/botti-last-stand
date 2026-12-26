class_name ShopDefs
## Things to buy that stay yours, besides classes. A full night pays about 65 doubloons, so an upgrade
## is three or four good nights. An upgrade works only on its own path, and can be switched off in
## the Armory. Pets are for the Beastmaster, and one is chosen at a time.

const SECTIONS := {"classes": "Classes", "upgrades": "Class upgrades", "cosmetics": "Cosmetics", "maps": "Map Upgrades"}
const PETS := ["wolf", "raven", "snake", "fox"]
## A Map Upgrade grows a level for each player in the match who brings it, up to this.
const MAP_LEVELS := 4

const ITEMS := {
	"oathkeeper": {"name": "Oathkeeper", "section": "upgrades", "class": "heavy", "spec": "guardian", "price": 240, "icon": "shield", "model": "mace", "desc": "Blocked attacks store 4 healing, up to 20. Shield Dome spends it to mend nearby allies and summons."},
	"last_rites": {"name": "Last Rites", "section": "upgrades", "class": "heavy", "spec": "warpriest", "price": 260, "icon": "cross", "model": "bell_hammer", "desc": "Every third kill releases a funeral flame: heal allies within 6 m by 10 and ignite enemies within 4 m. 4 s cooldown.", "effect": {"when": "kill", "do": "last_rites", "nth": 3, "cd": 4.0}},
	"faultline": {"name": "Faultline", "section": "upgrades", "class": "heavy", "spec": "warlord", "price": 280, "icon": "quake", "model": "mace", "desc": "Every third connecting swing splits a 12 m fissure: 40 damage, knockback and 2 s slow. Walls stop it. 6 s cooldown.", "effect": {"when": "melee_swing", "do": "faultline", "nth": 3, "cd": 6.0}},

	"rain_of_arrows": {"name": "Rain of Arrows", "section": "upgrades", "class": "ranger", "spec": "sharpshooter", "price": 260, "icon": "rain", "model": "longbow",
		"desc": "Hold the ability button to place a circle on the ground. Let go, stand still for 2 s, and a volley of arrows falls on it. Costs 8 arrows.",
		"art": {"name": "Rain of Arrows", "cost": 0.0, "cast": 2.0, "cd": 18.0, "icon": "arrows", "hold": true}},
	"trap_satchel": {"name": "Trap Satchel", "section": "upgrades", "class": "ranger", "spec": "trapper", "price": 220, "icon": "satchel", "model": "trap",
		"desc": "Traps no longer drop by themselves. You carry up to 5, and set one with the ability button. It arms 3 s later.",
		"art": {"name": "Set Trap", "cost": 0.0, "cast": 0.0, "cd": 0.6, "icon": "trap"}},
	"blade_flurry": {"name": "Blade Flurry", "section": "upgrades", "class": "infantry", "spec": "duelist", "price": 240, "icon": "flurry", "model": "sword",
		"desc": "An ability: for 4 s you attack 60% faster, and every hit is a critical. Ready again after 25 s.",
		"art": {"name": "Blade Flurry", "cost": 0.0, "cast": 0.0, "cd": 25.0, "icon": "sword"}},
	"undying_rage": {"name": "Undying Rage", "section": "upgrades", "class": "infantry", "spec": "berserker", "price": 280, "icon": "rage", "model": "mace",
		"desc": "When you would die, you rise again in a rage for 5 s: 30% faster, attacks 30% faster, and your blows set enemies on fire. Once every 60 s."},
	"shadow_shroud": {"name": "Shadow Shroud", "section": "upgrades", "class": "infantry", "spec": "shadow", "price": 240, "icon": "shroud", "model": "dagger",
		"desc": "Every 8 kills, an ability makes you Invisible for 3 s. Nothing can see you, even right next to it.",
		"art": {"name": "Shadow Shroud", "cost": 0.0, "cast": 0.0, "cd": 0.0, "icon": "invisible"}},
	"lance_charge": {"name": "Lance Charge", "section": "upgrades", "class": "chivalry", "spec": "lancer", "price": 260, "icon": "lance", "model": "lance",
		"desc": "An ability: dash 10 m forward with your lance couched, on foot or riding. Everything in the way takes 55 damage and is thrown aside. Ready again after 16 s.",
		"art": {"name": "Lance Charge", "cost": 0.0, "cast": 0.0, "cd": 16.0, "icon": "lance"}},
	"consecration": {"name": "Consecration", "section": "upgrades", "class": "chivalry", "spec": "paladin", "price": 280, "icon": "sun", "model": "lance",
		"desc": "An ability: plant a holy standard for 8 s. Friends within 6 m heal 4 health a second; enemies inside burn and are slowed. Ready again after 30 s.",
		"art": {"name": "Consecration", "cost": 0.0, "cast": 0.3, "cd": 30.0, "icon": "banner", "anim": "Stance"}},
	"wild_hunt": {"name": "Wild Hunt", "section": "upgrades", "class": "chivalry", "spec": "horse_archer", "price": 320, "icon": "bow+horse", "model": "bow",
		"desc": "An ability: on foot, your horse comes at once. Then for 6 s you loose an arrow every 0.4 s at the nearest enemy within 22 m, without spending arrows, while you ride and shoot as ever. Ready again after 40 s.",
		"art": {"name": "Wild Hunt", "cost": 0.0, "cast": 0.1, "cd": 40.0, "icon": "bow"}},
	"grave_call": {"name": "Grave Call", "section": "upgrades", "class": "magician", "spec": "necromancer", "price": 260, "icon": "bones", "model": "staff",
		"desc": "An ability: up to 3 enemies that fell within 12 m in the last 10 s rise as skeletons and fight for you for 15 s. Costs 30 mana; ready again after 25 s.",
		"art": {"name": "Grave Call", "cost": 30.0, "cast": 0.4, "cd": 25.0, "icon": "skull", "anim": "Stance"}},
	"frost_nova": {"name": "Frost Nova", "section": "upgrades", "class": "magician", "spec": "elementalist", "price": 260, "icon": "snow", "model": "staff",
		"desc": "An ability: every enemy within 6 m takes 25 damage and is frozen for 2 s. Costs 35 mana; ready again after 20 s.",
		"art": {"name": "Frost Nova", "cost": 35.0, "cast": 0.2, "cd": 20.0, "icon": "snow"}},
	"hall_of_mirrors": {"name": "Hall of Mirrors", "section": "upgrades", "class": "magician", "spec": "illusionist", "price": 280, "icon": "mirror", "model": "staff",
		"desc": "A hit that would take a quarter of your health or more misses: you swap away as Mirror Swap does, and a decoy stays where you stood. Once every 30 s."},
	"mist_wake": {"name": "Mist Wake", "section": "upgrades", "class": "revenant", "spec": "leaper", "price": 260, "icon": "mist", "model": "claws",
		"desc": "Each Mist Leap landing leaves a pool of mist 3 m across for 4 s. Enemies in it are slowed and take 8 damage a second."},
	"torn_rifts": {"name": "Torn Rifts", "section": "upgrades", "class": "revenant", "spec": "rift", "price": 280, "icon": "rift", "model": "claws",
		"desc": "Every enemy a Rift Jump goes through is torn. When the jump ends, each tear bursts for 30 damage within 2.5 m."},
	"soul_link": {"name": "Soul Link", "section": "upgrades", "class": "revenant", "spec": "summoner", "price": 300, "icon": "link", "model": "claws",
		"desc": "A quarter of every hit you take goes to the nearest of your called Revenants instead. When one of them is struck down, you heal 20."},
	"dragon_spin": {"name": "Dragon Spin", "section": "upgrades", "class": "monk", "spec": "bo_master", "price": 260, "icon": "spiral", "model": "bo",
		"desc": "Pole Vault's landing goes on into a 1.5 s spin: everything within 3 m is struck 3 times for 15 damage and pulled in."},
	"fighting_body": {"name": "Fighting Body", "section": "upgrades", "class": "monk", "spec": "spirit_walker", "price": 280, "icon": "body_out", "model": "fists",
		"desc": "The body you leave behind fights: once a second it strikes every enemy within 2.5 m for 20 damage, and it takes 30% less damage."},
	"avalanche": {"name": "Avalanche", "section": "upgrades", "class": "monk", "spec": "iron_mountain", "price": 280, "icon": "mountain", "model": "fists",
		"desc": "0.6 s after Mountain Stomp, a second ring of stone breaks out to twice its reach: half its damage, and a 1.5 s stun."},
	"healing_mist": {"name": "Healing Mist", "section": "upgrades", "class": "plague_doctor", "spec": "apothecary", "price": 260, "icon": "mist+heart", "model": "blowgun",
		"desc": "Healing Tonic leaves a healing cloud within 4 m of you for 6 s. Friends in it heal 5 health a second, and stop burning, bleeding and being poisoned."},
	"plague_censer": {"name": "Plague Censer", "section": "upgrades", "class": "plague_doctor", "spec": "pestilence", "price": 280, "icon": "poison", "model": "blowgun",
		"desc": "An ability: for 6 s a plague cloud follows you, 5 m around. Enemies in it are slowed and poisoned for 10 damage a second. Ready again after 25 s.",
		"art": {"name": "Plague Censer", "cost": 0.0, "cast": 0.3, "cd": 25.0, "icon": "poison", "anim": "Stance"}},
	"rat_tide": {"name": "Rat Tide", "section": "upgrades", "class": "plague_doctor", "spec": "rat_king", "price": 280, "icon": "rat", "model": "blowgun",
		"desc": "An ability: 8 rats pour out ahead of you, 10 m. Every enemy in their way takes 30 damage, is knocked down for 0.6 s, and is poisoned for 8 damage a second for 5 s. Ready again after 20 s.",
		"art": {"name": "Rat Tide", "cost": 0.0, "cast": 0.2, "cd": 20.0, "icon": "rat"}},
	"great_keg": {"name": "Great Keg", "section": "upgrades", "class": "artificer", "spec": "pyromaniac", "price": 260, "icon": "bomb+up", "model": "torch",
		"desc": "Every fourth Incendiary Bomb is a great keg of powder: twice the blast's reach and damage, with a shock ring and the ground shaking. Marks over the ability button count the throws to it, and the button glows when the keg is next."},
	"field_turret": {"name": "Field Turret", "section": "upgrades", "class": "artificer", "spec": "mechanic", "price": 280, "icon": "turret", "model": "torch",
		"desc": "An ability: set down a Clockwork Sentry that shoots for 20 s. Ready again after 35 s.",
		"art": {"name": "Field Turret", "cost": 0.0, "cast": 0.3, "cd": 35.0, "icon": "turret"}},
	"tesla_coil": {"name": "Tesla Coil", "section": "upgrades", "class": "artificer", "spec": "inventor", "price": 280, "icon": "bolt", "model": "torch",
		"desc": "A new invention, and the first one the bag gives: a coil that zaps the 4 nearest enemies within 8 m every 0.5 s for 6 s, 12 damage each zap."},
	"arcane_surge": {"name": "Arcane Surge", "section": "upgrades", "class": "commander", "spec": "warlock", "price": 300, "icon": "staff+bolt", "model": "staff",
		"desc": "The War Staff's empowered bolt comes every third attack instead of every fifth."},
	"grapeshot": {"name": "Breach Round", "section": "upgrades", "class": "commander", "spec": "gunner", "price": 300, "icon": "burst", "model": "crossbow",
		"desc": "Every fourth musket shot deals +50% damage and pierces 2 extra enemies at full range. The musket, fire button and crosshair marks glow when it is ready."},
	"shield_wall": {"name": "Shield Wall", "section": "upgrades", "class": "commander", "spec": "vanguard", "price": 300, "icon": "shield_round", "model": "sword",
		"desc": "Command and Last Command also shield you and friends within 10 m: the next 40 damage each takes within 8 s is stopped."},
	"encore": {"name": "Encore", "section": "upgrades", "class": "adept", "spec": "blade_dancer", "price": 280, "icon": "spiral+star", "model": "sword",
		"desc": "Every third change of stance, the sweep is an Encore: it reaches 2 m further, strikes 50% harder, and knocks down everything in its reach for 0.8 s. Marks over the ability button count the changes to it, and the button glows when the Encore is next."},
	"shattered_mirror": {"name": "Shattered Mirror", "section": "upgrades", "class": "adept", "spec": "mirror_step", "price": 280, "icon": "mirror+burst", "model": "sword",
		"desc": "Each hit Mirror Step undoes shatters the mirror: 6 shards fly at the nearest enemies within 10 m, 25 damage each, and leave them bleeding for 8 damage a second for 3 s."},
	"event_horizon": {"name": "Event Horizon", "section": "upgrades", "class": "adept", "spec": "void_walker", "price": 300, "icon": "moon+spiral", "model": "sword",
		"desc": "Leaving Void stance tears a rift where you stand for 4 s. It draws in enemies within 7 m, all but the biggest, and hurts them 15 a second; then it falls in on itself for 60 damage within 4 m."},
	"star_shower": {"name": "Star Shower", "section": "upgrades", "class": "cartographer", "spec": "star_reader", "price": 280, "icon": "star+rain", "model": "spear",
		"desc": "Each time a Star Stone closes a constellation, 5 stars fall across it one after another, on the toughest enemies inside first: each strikes 40 damage within 2.5 m and stuns for 0.5 s."},
	"open_door": {"name": "Open Door", "section": "upgrades", "class": "cartographer", "spec": "worlds_traveler", "price": 300, "icon": "waygate+heart", "model": "spear",
		"desc": "A hit that would leave you under 30% health is never taken: you step out of your farthest Waygate instead, with 20 health back and 1 s where nothing can touch you. Once every 60 s, and only with a Waygate at least 8 m away."},
	"trailblazer": {"name": "Trailblazer", "section": "upgrades", "class": "cartographer", "spec": "pathfinder", "price": 260, "icon": "compass+boot", "model": "spear",
		"desc": "You blaze a trail as you go: a marked stake every 3 m, standing for 8 s. Friends on the trail move 20% faster, and enemies on it are slowed."},
	"lucky_fingers": {"name": "Lucky Fingers", "section": "upgrades", "class": "bandit", "spec": "thief", "price": 260, "icon": "hand+coin", "model": "dagger",
		"desc": "Every Steal also picks a pocket: food, arrows or a potion falls at your feet. Every fourth Steal is lucky and is ready again at once; marks over its button count the Steals to it."},
	"contract": {"name": "Contract", "section": "upgrades", "class": "bandit", "spec": "mercenary", "price": 280, "icon": "target+coin", "model": "dagger",
		"desc": "Nightfall puts a Contract on the toughest creature inside the dome: while the dome stands, it takes 50% more damage from everyone. If it dies before the dome is gone, you and friends inside heal 25, and Nightfall is ready 8 s sooner."},
	"toll_road": {"name": "Toll Road", "section": "upgrades", "class": "bandit", "spec": "highwayman", "price": 280, "icon": "dagger+chain", "model": "dagger",
		"desc": "Every third Dagger Fan is the Toll: its knives gleam gold and pin what they strike to the spot for 1.5 s, and a creature killed while pinned always leaves plunder. Marks over its button count the fans to it."},
	"mist_reinforcements": {"name": "Mist Reinforcements", "section": "maps", "class": "", "spec": "", "map": "bastion", "price": 2200, "icon": "mist_ranger",
		"desc": "On Mist Bastion, every Mist Soldier deals 15% more damage and has 15% more health, and a Mist Ranger holds the top of each gate with a Long Bow for whatever comes up the lane, 40 m out, and a Crossbow for whatever is at the foot of the gate, leaning out over the parapet to shoot down at it. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: two Mist Rangers on each gate. Level 3: one of the two shoots Fire Arrows, the other Poison Arrows. Level 4: three Mist Heavies guard the Great Portal in the courtyard.",
		"levels": ["A Mist Ranger on each gate; every Mist Soldier 15% stronger", "Two Mist Rangers on each gate", "One shoots Fire Arrows, the other Poison Arrows", "Three Mist Heavies guard the Great Portal"]},
	"trappers_guild": {"name": "Trappers' Guild", "section": "maps", "class": "", "spec": "", "map": "mesenlla", "price": 2200, "icon": "lodge_hunter",
		"desc": "In the Valleys of Mesenlla, the trappers of the Lodge work for you. Snare lines lie across every way into the camp and up the road to the Ring of Stones: a snare holds the first creature that steps in it for 2.5 s and cuts it for 15, and is set again 12 s later. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: two Lodge hunters keep watch from the camp's towers with Long Bows, and fall back to the Ring of Stones when the camp is lost. Level 3: the hunters leave a cache by the fire every 60 s: food, arrows or a potion. Level 4: a fallback camp at the Ring of Stones from the start, with a fire that heals friends within 6 m by 3 health a second, a ring of snares, and two more hunters.",
		"levels": ["Snare lines across the ways into the camp and up to the Ring of Stones", "Two Lodge hunters keep watch from the camp's towers", "A hunters' cache by the fire every 60 s", "A fallback camp at the Ring of Stones: a mending fire, snares and two more hunters"]},
	"altar_keepers": {"name": "Keepers of the Altars", "section": "maps", "class": "", "spec": "", "map": "fontanova", "price": 2200, "icon": "altar_keepers",
		"desc": "On Fontanova, those who still tend the old gods' altars stand with you. Three sacred springs run, at the Landing, the Olive Terraces and Ilyria's Grove: within 4 m of one you mend 3 health a second. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: altars stay awake 30 s longer, and are held twice as fast. Level 3: two archers go to every altar that wakes, and fight for it. Level 4: an altar held pays tribute: a potion, food and a weapon at its foot.",
		"levels": ["Three springs that mend whoever is within 4 m", "Altars stay awake 30 s longer, and are held twice as fast", "Two archers go to every altar that wakes", "An altar held leaves a potion, food and a weapon"],
		"words": ["The sacred springs of Fontanova run again.", "The Keepers hold the altars awake for you.", "The Keepers' archers will stand by every altar that wakes.", "Every altar you hold will pay you tribute."]},
	"harvest_militia": {"name": "Harvest Militia", "section": "maps", "class": "", "spec": "", "map": "thalys", "price": 2200, "icon": "harvest_militia",
		"desc": "On Thalys, the farmhands of the three harvest roads fight for their harvest. Every 10 s they mend each gate that still stands by 40. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: an archer stands on top of each gate with a Long Bow. Level 3: a basket is left by the cornucopia every 60 s: food or a potion. Level 4: the cornucopia mends friends within 8 m by 3 health a second, and three more archers stand round it.",
		"levels": ["Every gate that stands is mended by 40 every 10 s", "An archer with a Long Bow on each gate", "A basket by the cornucopia every 60 s", "The cornucopia mends friends within 8 m, and three archers guard it"],
		"words": ["The Harvest Militia will mend your gates.", "The Harvest Militia stands on your gates.", "The Harvest Militia will bring you baskets.", "The Harvest Militia guards the cornucopia."]},
	"lodge_wardens": {"name": "Lodge Wardens", "section": "maps", "class": "", "spec": "", "map": "selvaria", "price": 2200, "icon": "lodge_wardens",
		"desc": "On Selvaria, there are people who have lived through Venadora's hunts, and they keep her lodges for you. A lodge's fire catches twice as fast, and its hearth mends 2 health a second more. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: two hunters watch the lit lodge, and move with the light. Level 3: a fire that catches leaves a potion and more food beside its supplies. Level 4: for 20 s after every horn, enemies see all of you as poorly as if you stood in a thicket.",
		"levels": ["Lodge fires catch twice as fast and mend 2 more a second", "Two hunters watch the lit lodge", "A fire that catches leaves a potion and more food", "For 20 s after every horn you are all as hard to see as in a thicket"],
		"words": ["The Lodge Wardens have laid dry wood at every hearth.", "The Lodge Wardens watch the lit lodge.", "The Lodge Wardens have stocked the lodges.", "The Lodge Wardens will hide you when the horn sounds."]},
	"founders_guild": {"name": "Founders' Guild", "section": "maps", "class": "", "spec": "", "map": "campanara", "price": 2200, "icon": "founders_guild",
		"desc": "On Campanara, the bell-founders come down to the towers themselves. A silent bell is rung in 5 s, and a ringing one blesses you 8 m farther out. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: two more of the Navy's soldiers muster at every bell you ring. Level 3: the gunships fire every 15 s. Level 4: all five bells ring as the battle opens.",
		"levels": ["Bells are rung in 5 s and bless 8 m farther", "Two more soldiers muster at every bell you ring", "The gunships fire every 15 s", "All five bells ring as the battle opens"],
		"words": ["The Founders' Guild has greased every rope.", "The Founders' Guild musters more of the Navy.", "The Founders' Guild loads the gunships.", "The Founders' Guild has set every bell ringing."]},
	"harbour_watch": {"name": "Harbour Watch", "section": "maps", "class": "", "spec": "", "map": "gelmar", "price": 2200, "icon": "harbour_watch",
		"desc": "On Gelmar, the gun crews of the winter harbour stay at their posts. A great gun is loaded again in 50 s instead of 75. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: a musketeer of the Navy stands on the wall over each gate. Level 3: the ice you break stays open 55 s instead of 40. Level 4: a longship gets only one rope up the wall instead of two.",
		"levels": ["A great gun is loaded again in 50 s", "A musketeer on the wall over each gate", "Broken ice stays open 55 s", "A longship gets only one rope up the wall"],
		"words": ["The Harbour Watch is at the great guns.", "The Harbour Watch stands on the walls.", "The Harbour Watch has salted the ice.", "The Harbour Watch is cutting ropes for you."]},
	"keepers_of_hours": {"name": "Keepers of the Hours", "section": "maps", "class": "", "spec": "", "map": "alhora", "price": 2200, "icon": "keepers_of_hours",
		"desc": "On Alhora, the old clock's keepers wind it for you. The living city lasts 15 s longer each time. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: a deed is done twice as fast. Level 3: two musketeers of the Navy hold the square with you. Level 4: the sluices are open as the night begins.",
		"levels": ["The living city lasts 15 s longer", "Deeds are done twice as fast", "Two musketeers hold the square with you", "The sluices are open as the night begins"],
		"words": ["The Keepers of the Hours hold the clock back for you.", "The Keepers of the Hours show you how each deed is done.", "The Keepers of the Hours have brought two musketeers.", "The Keepers of the Hours have opened the sluices."]},
	"the_carriers": {"name": "The Carriers", "section": "maps", "class": "", "spec": "", "map": "rodamon", "price": 2200, "icon": "the_carriers",
		"desc": "On Rodamón, the families who have always lived on its back look after it with you. The gong is ready again in 45 s instead of 60. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: a musketeer of the Navy stands on the wall over each gate. Level 3: a bale of fodder mends 60 of each side's strength instead of 45. Level 4: brought to its knees, it is up again in 16 s instead of 25.",
		"levels": ["The gong is ready again in 45 s", "A musketeer on the wall over each gate", "A bale of fodder mends 60 of each side's strength", "Brought to its knees, it is up again in 16 s"],
		"words": ["The Carriers have tightened the gong.", "The Carriers have brought the Navy's musketeers aboard.", "The Carriers have cut the good fodder.", "The Carriers know how to get it on its feet."]},
	"the_lamplighters": {"name": "The Lamplighters", "section": "maps", "class": "", "spec": "", "map": "endins", "price": 2200, "icon": "the_lamplighters",
		"desc": "On Endins, whoever lit the streets every night goes ahead of you with a pole. A Lampbearer's lamp wakes only the statues within 6 m of it instead of 9. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: one more soldier of the Navy goes with you. Level 3: a beam of day lasts 16 s instead of 10. Level 4: sun-stones have 25% less health.",
		"levels": ["A Lampbearer's lamp wakes only within 6 m", "One more soldier goes with you", "A beam of day lasts 16 s", "Sun-stones have 25% less health"],
		"words": ["The Lamplighters have trimmed the dark lamps.", "The Lamplighters have brought another soldier.", "The Lamplighters hold the beam of day open.", "The Lamplighters have loosened the sun-stones."]},
	"the_tram_drivers": {"name": "The Tram Drivers", "section": "maps", "class": "", "spec": "", "map": "tornada", "price": 2200, "icon": "the_tram_drivers",
		"desc": "On Tornada, whoever drove the trams will not hear of stopping. They run from the start, whoever holds the Works, and are ready again in 12 s instead of 25. It works for the whole match, and it stacks: each player in the match who owns it and has it On adds a level, up to Level 4. Level 2: two more soldiers hold each standard the Ferrals march on. Level 3: a ride gives back 40% of your health. Level 4: the Overture comes in with one of its three boilers out already.",
		"levels": ["The trams run from the start, ready again in 12 s", "Two more soldiers hold each standard they march on", "A ride gives back 40% of your health", "The Overture comes in with a boiler out already"],
		"words": ["The Tram Drivers have their trams out.", "The Tram Drivers have brought soldiers down the line.", "The Tram Drivers carry a doctor aboard.", "The Tram Drivers have left something on the Overture's rails."]},
	"stag_steed": {"name": "White Stag", "section": "cosmetics", "class": "chivalry", "spec": "", "price": 400, "icon": "antlers", "skin": "stag",
		"desc": "Your horse comes as a white stag of the Valleys, the shape the Shapeshifter takes, antlers and all. It rides exactly as the horse does; only its look changes, for you and everyone you play with."},
	"raven": {"name": "Raven", "section": "upgrades", "class": "ranger", "spec": "beastmaster", "price": 150, "icon": "raven", "pet": true,
		"desc": "Attacks from the air, where few can reach it. It is frail, and bites a little softer than a wolf."},
	"snake": {"name": "Snake", "section": "upgrades", "class": "ranger", "spec": "beastmaster", "price": 180, "icon": "snake", "pet": true,
		"desc": "Slow and weak, but a third of its bites poison the enemy: damage over time, and 5% more from everything."},
	"fox": {"name": "Fox", "section": "upgrades", "class": "ranger", "spec": "beastmaster", "price": 150, "icon": "fox", "pet": true,
		"desc": "Quick, with a softer bite. Now and then it digs up some food for you."},
}


## The look a class has before any from the Store's Cosmetics, for the classes that have others.
const DEFAULT_LOOKS := {"chivalry": {"name": "Brown Horse", "desc": "The horse every Chivalry rider starts with."}}


## Whether a skin is on: bought, and not turned off in the Armory.
static func skin_on(id: String) -> bool:
	return ITEMS.has(id) and Game.item_active(id)


static var _art_items: Dictionary = {}


## The item that gives a path its ability button.
static func art_item(spec_id: String) -> String:
	if _art_items.is_empty():
		for id: String in ITEMS:
			var item: Dictionary = ITEMS[id]
			if item.has("art"):
				_art_items[item["spec"]] = id
	return _art_items.get(spec_id, "")


static func in_section(section: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id]["section"] == section:
			out.append(id)
	# Same class together, and within it the same path.
	out.sort_custom(func(a: String, b: String) -> bool:
		var ca: String = ITEMS[a]["class"] + ITEMS[a]["spec"]
		var cb: String = ITEMS[b]["class"] + ITEMS[b]["spec"]
		return ca < cb)
	return out


## "Sharpshooter", for showing whose an upgrade is.
static func spec_name(id: String) -> String:
	var d: Dictionary = ITEMS[id]
	for s: Dictionary in AbilityData.tree(d["class"])["specs"]:
		if s["id"] == d["spec"]:
			return s["name"]
	return ""


## "Ranger, Sharpshooter", or "Ranger, Beastmaster pet".
static func whose(id: String) -> String:
	var d: Dictionary = ITEMS[id]
	if d.has("map"):
		return "%s, for everyone in the match" % Places.ALL[d["map"]]["name"]
	if d["spec"] == "":
		return "%s, every path" % ClassDefs.ALL[d["class"]]["name"]
	return ("%s, %s pet" if d.get("pet", false) else "%s, %s") % [ClassDefs.ALL[d["class"]]["name"], spec_name(id)]


## The colour an item is shown in: its class's, or its place's for a Map Upgrade.
static func color_of(id: String) -> Color:
	var d: Dictionary = ITEMS[id]
	return Places.ALL[d["map"]]["color"] if d.has("map") else ClassDefs.color(str(d["class"]))


## Whether a Map Upgrade works in this match: on the phone alone, if it is bought and on; in a match
## together, if anyone in it (not a bot) has it. Never more than once, however many have it.
static func map_upgrade_on(id: String) -> bool:
	return map_upgrade_level(id) > 0


## A Map Upgrade stacks: one level for each player in the match who owns it and has it On, up to
## MAP_LEVELS. Alone, it is Level 1 when yours is On.
static func map_upgrade_level(id: String) -> int:
	if not Net.active():
		return 1 if Game.item_active(id) else 0
	return owners(Net.roster, id)


## How many people (not bots) in a match's roster brought this Map Upgrade, which is its level.
static func owners(roster: Dictionary, id: String) -> int:
	var n := 0
	for peer: int in roster:
		if not Net.is_bot(peer) and (roster[peer].get("maps", []) as Array).has(id):
			n += 1
	return mini(n, MAP_LEVELS)


static func anyone_has(roster: Dictionary, id: String) -> bool:
	return owners(roster, id) > 0


static func for_class(class_id: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in ITEMS:
		if ITEMS[id]["class"] == class_id:
			out.append(id)
	return out
