class_name Magitech
## The Magitechian's workshop: what it can start with, the upgrades it builds its deck from, the feats
## that open the best of them, and the synergies between them (DEC-036). Every description is written
## from the same numbers the game plays by ("{key}" is read from `v`), so a text cannot say one thing
## while the game does another. What each piece does in a fight is in MagitechRig and MagitechianKit.

const ID := "magitechian"
const DECK_MIN := 16
const DECK_MAX := 20
const CHOICES := 3 # upgrades offered at each level
const ATTUNE := 4 # upgrades of one family that attune a machine to it
const EXTRA_LEVELS := 5 # upgrades still to be had after level 10
const EXTRA_XP := 380 # experience for each of those
const COST := {1: 15, 2: 25, 3: 40} # Class Points for an upgrade, by its tier
const KIT_COST := 50 # and for a weapon, an ability or a playstyle
const LEGACY_COST := {1: 40, 2: 60, 3: 75} # and for a class's own three, in the points earned playing that class (DEC-054, 075)
const PER_MINUTE := 1 # Class Points a match pays
const KILLS_PER_POINT := 10
const WIN_POINTS := 15
const BOSS_LESS := 50 # how much less damage it does to bosses and to other players, in % (Mario, 26 Dec), and
const MINIBOSS_LESS := 25 # to minibosses
const FIND := [35, 55, 100] # chance in % that a match won brings one of the upgrades nothing else gives: Easy, Normal, Hard
const FIND_POINTS := 10 # and the Class Points it brings once they have all been found
const DRY := 65 # of its damage, what a spark does without Mist, in %

const TAGS := {"shape": "Shape", "fire": "Fire", "frost": "Frost", "storm": "Storm", "rust": "Blight", "mist": "Mist", "machine": "Construct", "body": "Body", "curse": "Cursed", "legacy": "Legacy"}
const TAG_COLOURS := {"shape": Color(1.0, 0.84, 0.46), "fire": Color(1.0, 0.46, 0.16), "frost": Color(0.55, 0.88, 1.0), "storm": Color(0.72, 0.66, 1.0),
	"rust": Color(0.64, 0.9, 0.26), "mist": Color(0.36, 0.95, 0.86), "machine": Color(0.86, 0.6, 0.32), "body": Color(1.0, 0.5, 0.56), "curse": Color(0.86, 0.22, 0.62), "legacy": Color(0.93, 0.93, 1.0)}

## The weapons it can start with. `dmg` is each spark's; how often each attacks is in WeaponDefs. `mist` is what an
## attack draws: some 11 a second for all of them, where 8 come back (Player.MANA_REGEN).
const FRAMES := {
	"spark_pistol": {"name": "Spark Pistol", "say": "One quick, steady spark at a time. {dmg} damage, reaches {reach} m.",
		"v": {"dmg": 17.0, "reach": 30.0}, "mist": 4.5, "count": 1, "spread": 7.0, "speed": 40.0, "size": 0.16, "knock": 1.2, "kick": 0.7},
	"thunder_gauntlet": {"name": "Thunder Gauntlet", "say": "A punch that throws {count} short sparks through what is in front of you. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 11.0, "reach": 5.0, "count": 3}, "mist": 5.0, "count": 3, "spread": 17.0, "speed": 30.0, "size": 0.34, "knock": 3.2, "pierce": 1, "kick": 1.2},
	"coil_lance": {"name": "Coil Lance", "say": "Slow and heavy. One bolt through {pierce} enemies, {dmg} damage to each, reaches {reach} m.",
		"v": {"dmg": 43.0, "reach": 46.0, "pierce": 3}, "mist": 13.5, "count": 1, "spread": 6.0, "speed": 74.0, "size": 0.2, "knock": 3.0, "pierce": 2, "kick": 1.6},
	"scatter_horn": {"name": "Scatter Horn", "say": "{count} sparks at once, in a wide cone. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 10.0, "reach": 12.0, "count": 6}, "mist": 10.5, "count": 6, "spread": 5.0, "speed": 34.0, "size": 0.13, "knock": 1.4, "kick": 1.5},
	"disc_thrower": {"name": "Disc Thrower", "say": "A whirling disc that cuts through everything and comes back. {dmg} damage each way, reaches {reach} m.",
		"v": {"dmg": 13.0, "reach": 14.0}, "mist": 9.0, "count": 1, "spread": 14.0, "speed": 24.0, "size": 0.32, "knock": 0.8, "pierce": 99, "returning": true, "kick": 0.8},
	"burning_lens": {"name": "Burning Lens", "say": "A stream of tiny sparks, {rate} a second. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 6.5, "reach": 15.0, "rate": 6.0}, "mist": 1.8, "count": 1, "spread": 6.0, "speed": 46.0, "size": 0.1, "knock": 0.2, "kick": 0.15},
	"star_mortar": {"name": "Star Mortar", "say": "Lobs a heavy star in an arc. {dmg} damage to what it strikes, and {share}% of that to everything within {r} m of where it comes down. Reaches {reach} m.",
		"v": {"dmg": 29.0, "share": 60, "r": 3.0, "reach": 24.0}, "mist": 11.0, "count": 1, "spread": 9.0, "speed": 19.0, "size": 0.3, "knock": 2.6, "lob": 13.0, "kick": 1.7},
	"mist_pipe": {"name": "Mist Pipe", "say": "Blows {count} slow bubbles of light that drift after enemies. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 10.5, "reach": 18.0, "count": 3}, "mist": 8.0, "count": 3, "spread": 15.0, "speed": 8.0, "size": 0.3, "knock": 0.8, "homing": 3.2, "kick": 0.4},
	"storm_harp": {"name": "Storm Harp", "say": "A plucked string of lightning, almost at once where you aim, that leaps on to {n} more enemies. {dmg} damage, reaches {reach} m.",
		"v": {"dmg": 17.0, "reach": 18.0, "n": 2}, "mist": 5.5, "count": 1, "spread": 8.0, "speed": 110.0, "size": 0.12, "knock": 0.6, "chain": 2, "kick": 0.5},
}

## Each weapon's big shot, on the second button (DEC-065): a great part of the Mist at once, for one great thing. Its
## damage grows with everything that makes sparks hit harder, and it carries their fire, frost and blight (GreatShots).
## What makes sparks hit harder adds up, and so does what makes attacks faster: but past this much, in %, whatever is
## over counts half (DEC-075). With two hundred upgrades somebody always finds one stack more.
const HARD_PAST := 150
const FAST_PAST := 75
const GREAT_COST := 40.0
const GREAT_CD := 8.0
const GREATS := {
	"deadeye": {"name": "Deadeye", "of": "spark_pistol", "icon": "target+star", "say": "{n} sparks, one after another, that find the enemies in front of you by themselves. Each does {times} times its damage.", "v": {"n": 8, "times": 2.2}},
	"thunderclap": {"name": "Thunderclap", "of": "thunder_gauntlet", "icon": "quake+bolt", "say": "Leap {far} m ahead and strike the ground: {dmg} damage to everything within {r} m, stunned for {secs} s.", "v": {"far": 5.0, "dmg": 76.0, "r": 5.5, "secs": 1.2}},
	"horizon": {"name": "Horizon", "of": "coil_lance", "icon": "spear+star", "say": "A beam to the far end of the field, up to {far} m. {dmg} damage to everything it goes through.", "v": {"far": 60.0, "dmg": 190.0}},
	"fanfare": {"name": "Fanfare", "of": "scatter_horn", "icon": "song+up", "say": "One great note: {dmg} damage to everything up to {r} m in front of you, thrown back and slowed for {secs} s.", "v": {"dmg": 115.0, "r": 10.0, "secs": 3.0}},
	"great_saw": {"name": "Great Saw", "of": "disc_thrower", "icon": "chakram+up", "say": "A disc taller than you, that stays spinning up to {far} m ahead for {secs} s. {dmg} damage {n} times a second within {r} m.", "v": {"far": 12.0, "secs": 5.0, "dmg": 11.5, "n": 4, "r": 2.4}},
	"noon": {"name": "Noon", "of": "burning_lens", "icon": "sun+up", "say": "A pillar of sun comes down up to {far} m ahead and walks after your enemies for {secs} s. It burns, and does {dmg} damage {n} times a second within {r} m.", "v": {"far": 14.0, "secs": 4.0, "dmg": 13.0, "n": 4, "r": 2.4}},
	"meteor": {"name": "Meteor", "of": "star_mortar", "icon": "region_star+skull", "say": "Up to {far} m ahead, a whole star comes down: {dmg} damage within {r} m, and the ground burns.", "v": {"far": 22.0, "dmg": 144.0, "r": 5.5}},
	"great_bubble": {"name": "Great Bubble", "of": "mist_pipe", "icon": "orb+wind", "say": "A bubble rolls ahead for {secs} s and carries off everything within {r} m, unable to fight. Then it bursts: {dmg} damage.", "v": {"secs": 2.6, "r": 2.6, "dmg": 185.0}},
	"crescendo": {"name": "Crescendo", "of": "storm_harp", "icon": "storm+up", "say": "Lightning leaps {n} times from enemy to enemy. {dmg} damage at first, and {per}% more with each leap.", "v": {"n": 12, "dmg": 42.0, "per": 12}},
}

## What a weapon may become, once in a match: two ways for each, chosen at this level (DEC-065). `v` is what its text
## tells; `set` is how it is done (MagitechRig._evolve).
const EVOLVES := 5
const EVOLUTIONS := {
	"twin_sparks": {"name": "Twin Sparks", "of": "spark_pistol", "badge": "swap", "say": "A second barrel. Attacks {fast}% faster, and each spark does {less}% less damage.", "v": {"fast": 90, "less": 10}, "set": {"mist": 0.55}},
	"star_rifle": {"name": "Star Rifle", "of": "spark_pistol", "badge": "target", "say": "Slower by {slow}%, but each spark does {dmg}% more damage, goes through {n} enemies and reaches {reach} m.", "v": {"slow": 40, "dmg": 130, "n": 3, "reach": 50.0}, "set": {"mist": 1.6, "pierce": 2, "speed": 1.7, "size": 1.4, "spread": 0.7}},
	"titan_fist": {"name": "Titan Fist", "of": "thunder_gauntlet", "badge": "up", "say": "All your sparks become one great fist, however many you have: {share}% of their damage together, to everything in its way, thrown back and stunned for {secs} s.", "v": {"share": 80, "secs": 0.3}, "set": {"pierce": 99, "size": 2.0, "knock": 2.2}},
	"hundred_hands": {"name": "Hundred Hands", "of": "thunder_gauntlet", "badge": "flurry", "say": "Attacks {fast}% faster, and each attack that hits heals you {heal}.", "v": {"fast": 45, "heal": 1}, "set": {"mist": 0.75}},
	"skybreaker": {"name": "Skybreaker", "of": "coil_lance", "badge": "up", "say": "{dmg}% more damage. Its bolt goes through everything, and does {per}% more for each enemy it has been through, up to {most}%.", "v": {"dmg": 30, "per": 25, "most": 150}, "set": {"pierce": 99, "size": 1.5, "speed": 1.3}},
	"star_nail": {"name": "Star Nail", "of": "coil_lance", "badge": "anchor", "say": "What it hits is nailed to the spot for {secs} s, and takes {more}% more damage from everyone meanwhile.", "v": {"secs": 1.0, "more": 35}, "set": {}},
	"dragon_horn": {"name": "Dragon Horn", "of": "scatter_horn", "badge": "flame", "say": "{more} more sparks every attack, and all of them set fire to what they hit.", "v": {"more": 4}, "set": {}},
	"long_horn": {"name": "Long Horn", "of": "scatter_horn", "badge": "target", "say": "Half as wide a cone, that reaches {reach} m and does {dmg}% more damage.", "v": {"reach": 22.0, "dmg": 35}, "set": {"spread": 0.5, "speed": 1.4, "size": 1.25}},
	"twin_discs": {"name": "Twin Discs", "of": "disc_thrower", "badge": "swap", "say": "Two discs that cross on their way out and back. Each does {less}% less damage.", "v": {"less": 10}, "set": {"count": 2, "spread": 1.1}},
	"moon_disc": {"name": "Moon Disc", "of": "disc_thrower", "badge": "moon", "say": "The disc grows, stops over the first enemy it strikes and hangs there for {secs} s, cutting everything it touches {n} times a second with {share}% of its damage.", "v": {"secs": 1.0, "n": 3, "share": 19}, "set": {"size": 1.3}},
	"prism_lens": {"name": "Prism Lens", "of": "burning_lens", "badge": "swap", "say": "Its light parts in {n}, each with {share}% of the damage.", "v": {"n": 3, "share": 75}, "set": {"count": 3, "spread": 1.2}},
	"sun_glass": {"name": "Sun Glass", "of": "burning_lens", "badge": "sun", "say": "Every hit in a row on the same enemy does {per}% more damage, up to {most}%.", "v": {"per": 5, "most": 80}, "set": {}},
	"cluster_mortar": {"name": "Cluster Mortar", "of": "star_mortar", "badge": "star", "say": "Where a star comes down, {n} small ones burst around it, each with {share}% of its damage within {r} m.", "v": {"n": 4, "share": 15, "r": 2.2}, "set": {}},
	"comet": {"name": "Comet", "of": "star_mortar", "badge": "wind", "say": "Its star flies straight and fast. It bursts for {share}% of its damage within {r} m.", "v": {"share": 85, "r": 4.2}, "set": {"lob": 0.0, "speed": 2.2}},
	"swarm_pipe": {"name": "Swarm Pipe", "of": "mist_pipe", "badge": "flurry", "say": "{more} more bubbles, twice as fast and quick to turn. Each goes on after a second enemy.", "v": {"more": 2}, "set": {"pierce": 1, "speed": 2.0, "homing": 2.2, "size": 0.75}},
	"great_pipe": {"name": "Great Pipe", "of": "mist_pipe", "badge": "orb", "say": "All your bubbles become one, however many you have, with their damage together. It bursts for {share}% of that within {r} m.", "v": {"share": 60, "r": 2.6}, "set": {"size": 1.7}},
	"grand_harp": {"name": "Grand Harp", "of": "storm_harp", "badge": "link", "say": "Its lightning leaps to {n} more enemies, each time with {share}% of the damage. With nobody else in reach, it leaps back to the one it came from.", "v": {"n": 3, "share": 70}, "set": {}},
	"war_harp": {"name": "War Harp", "of": "storm_harp", "badge": "up", "say": "Plucks {n} strings at once, each with {share}% of the damage.", "v": {"n": 3, "share": 75}, "set": {"count": 3}},
}

## The one ability it brings. `cost` is Mist, `cd` seconds.
const CORES := {
	"discharge": {"name": "Discharge", "icon": "burst", "cost": 35.0, "cd": 10.0, "cast": 0.2, "say": "{n} sparks burst out of you in every direction, with all your upgrades.", "v": {"n": 12}},
	"relay": {"name": "Blink Relay", "icon": "blink", "cost": 25.0, "cd": 7.0, "cast": 0.05, "say": "Flash up to {far} m ahead. {n} sparks burst from where you stood.", "v": {"far": 8.0, "n": 6}},
	"overload": {"name": "Overload", "icon": "bolt", "cost": 40.0, "cd": 20.0, "cast": 0.2, "say": "For {secs} s you attack twice as fast.", "v": {"secs": 5.0}},
	"coil": {"name": "Sentry Coil", "icon": "turret", "cost": 40.0, "cd": 14.0, "cast": 0.3, "say": "Set down a coil that fires your sparks for {secs} s, at {share}% of their damage. {most} at most.", "v": {"secs": 14.0, "share": 60, "most": 2}},
	"well": {"name": "Magnet Well", "icon": "magnet", "cost": 35.0, "cd": 14.0, "cast": 0.25, "say": "Up to {far} m ahead, everything within {r} m is pulled together for {secs} s, then a burst does {dmg} damage.", "v": {"far": 14.0, "r": 5.5, "secs": 2.0, "dmg": 54.0}},
	"aegis": {"name": "Aegis Field", "icon": "shield_round", "cost": 35.0, "cd": 16.0, "cast": 0.05, "say": "For {secs} s nothing can hurt you, and every blow it stops throws {n} sparks back.", "v": {"secs": 2.5, "n": 3}},
	"rewind": {"name": "Rewind", "icon": "clock+swap", "cost": 40.0, "cd": 18.0, "cast": 0.05, "say": "Go back to where you were {secs} s ago, with the health you had then if it was more.", "v": {"secs": 4.0}},
	"star_rain": {"name": "Star Rain", "icon": "rain+star", "cost": 45.0, "cd": 18.0, "cast": 0.3, "say": "Up to {far} m ahead, {n} stars come down one after another: {dmg} damage within {r} m of each.", "v": {"far": 16.0, "n": 7, "dmg": 31.0, "r": 2.6}},
	"die": {"name": "Die of Fates", "icon": "mystery_flask", "cost": 30.0, "cd": 40.0, "cast": 0.2, "say": "Your newest upgrade goes back to your deck and another, at random, takes its place. {n} sparks burst out of you.", "v": {"n": 8}},
}

## How it wants to be played: one rule for the whole match.
const STYLES := {
	"steady": {"name": "Steady Hands", "icon": "hand", "say": "You choose from {n} upgrades each time instead of 3.", "v": {"n": 4}},
	"glass": {"name": "Glass Reactor", "icon": "flask", "say": "Half the health. {dmg}% more damage.", "v": {"dmg": 50, "hp": 50}},
	"motion": {"name": "Perpetual Motion", "icon": "wind", "say": "Moving winds you up: after {secs} s, {dmg}% more damage. Stand still for a second and it is gone.", "v": {"secs": 3.0, "dmg": 35}},
	"overseer": {"name": "Overseer", "icon": "crown", "say": "You begin with {n} Seekers, and Seekers fire twice as often. Your own weapon does {less}% less damage.", "v": {"n": 2, "less": 40}},
	"blood": {"name": "Blood Circuit", "icon": "drop", "say": "{dmg}% more damage. Each attack costs {cost} health, never your last, and each kill gives back {heal}.", "v": {"dmg": 30, "cost": 1, "heal": 4}},
	"wild": {"name": "Wild Current", "icon": "spiral", "say": "No choosing: every level fits {n} upgrades from your deck at random.", "v": {"n": 2}},
	"tinker": {"name": "Tinkerer", "icon": "gear+hand", "say": "You begin with {n} upgrades from your deck fitted already, at random. You choose from {fewer} each time instead of 3.", "v": {"n": 3, "fewer": 2}},
	"conduit": {"name": "Conduit", "icon": "burst+clock", "say": "Your ability costs no Mist and is ready {less}% sooner. Your weapon does {weak}% less damage.", "v": {"less": 50, "weak": 30}},
	"hexed": {"name": "Hexed", "icon": "daemon+heart", "say": "The price of cursed upgrades is not yours to pay. You have {hp}% less health.", "v": {"hp": 30}},
}

## The upgrades. `tag` is its family, `tier` its price. `feat`: opened by a feat instead of with points.
const CARDS := {
	# --- Shape: how the sparks fly
	"fork": {"name": "Fork", "icon": "arrows", "tag": "shape", "tier": 1, "say": "Fires {more} more spark at a time, with {share}% of the damage.", "v": {"more": 1, "share": 35}},
	"fan": {"name": "Fan Coil", "icon": "feather", "tag": "shape", "tier": 2, "say": "Fires {more} more sparks, one at each side, with {share}% of the damage. They close on whatever is ahead.", "v": {"more": 2, "share": 25}},
	"needle": {"name": "Needle Core", "icon": "spear", "tag": "shape", "tier": 1, "say": "Sparks pass through {n} more enemies.", "v": {"n": 2}},
	"ricochet": {"name": "Ricochet", "icon": "swap", "tag": "shape", "tier": 1, "say": "Sparks bounce off walls and the ground, {n} times.", "v": {"n": 3}},
	"boomerang": {"name": "Return Current", "icon": "chakram", "tag": "shape", "tier": 2, "say": "Sparks turn round at the end of their reach and come back, hitting again.", "v": {}},
	"splitter": {"name": "Splitter", "icon": "sprout", "tag": "shape", "tier": 2, "say": "A spark that hits splits into {n}, each with {share}% of its damage.", "v": {"n": 2, "share": 35}},
	"shatter": {"name": "Shatterglass", "icon": "star", "tag": "shape", "tier": 2, "say": "Where a spark ends it bursts into {n} shards, each with {share}% of its damage.", "v": {"n": 5, "share": 18}},
	"lodestone": {"name": "Lodestone", "icon": "compass", "tag": "shape", "tier": 2, "say": "Sparks bend toward the nearest enemy.", "v": {}},
	"snowball": {"name": "Rolling Charge", "icon": "boulder", "tag": "shape", "tier": 1, "say": "Sparks grow as they fly: {per}% more damage every metre, up to {most}%.", "v": {"per": 4, "most": 50}},
	"satellites": {"name": "Satellites", "icon": "moon", "tag": "shape", "tier": 3, "feat": "win_mists", "say": "Sparks that hit nothing circle you for {secs} s, cutting whatever comes close.", "v": {"secs": 3.0}},
	"sidewinder": {"name": "Sidewinder", "icon": "snake", "tag": "shape", "tier": 1, "say": "Sparks snake from side to side and are {size}% wider.", "v": {"size": 60}},
	"slug": {"name": "Heavy Slug", "icon": "hammer", "tag": "shape", "tier": 1, "say": "{dmg}% more damage and a harder knock, but you attack {slow}% slower.", "v": {"dmg": 45, "slow": 25}},
	"overclock": {"name": "Haste Rune", "icon": "clock", "tag": "shape", "tier": 1, "say": "Attack {fast}% faster.", "v": {"fast": 20}},
	"long_coil": {"name": "Long Coil", "icon": "target", "tag": "shape", "tier": 1, "say": "Sparks reach {far}% further and fly {fast}% faster.", "v": {"far": 50, "fast": 30}},
	"big_bore": {"name": "Big Bore", "icon": "orb", "tag": "shape", "tier": 2, "say": "Sparks are twice the size and do {dmg}% more damage.", "v": {"dmg": 15}},
	"backfire": {"name": "Backfire", "icon": "rope", "tag": "shape", "tier": 1, "say": "Every attack also fires a spark behind you, at full damage.", "v": {}},
	"echo": {"name": "Echo Chamber", "icon": "bell", "tag": "shape", "tier": 3, "feat": "win_campanara", "say": "Every attack sounds again {wait} s later, at {share}% of its damage.", "v": {"wait": 0.3, "share": 25}},
	"burst_cell": {"name": "Burst Cell", "icon": "bomb", "tag": "shape", "tier": 2, "say": "Sparks burst on what they hit: {share}% of their damage to everything within {r} m.", "v": {"share": 25, "r": 2.2}},
	"thirteenth": {"name": "Thirteenth Round", "icon": "skull", "tag": "shape", "tier": 2, "say": "Every {every}th attack is three times the size and does {times} times the damage.", "v": {"every": 13, "times": 3}},
	"metronome": {"name": "Metronome", "icon": "horseshoe", "tag": "shape", "tier": 2, "say": "Each attack that hits adds {per}% damage, up to {most}%. One that hits nothing starts it over.", "v": {"per": 4, "most": 32}},
	"hop": {"name": "Skipping Stone", "icon": "wave", "tag": "shape", "tier": 2, "say": "Sparks skip along the ground, and burst each time they touch it: {share}% of their damage within {r} m.", "v": {"share": 30, "r": 2.2}},
	"stutter": {"name": "Stutter Coil", "icon": "flurry", "tag": "shape", "tier": 2, "say": "Every attack comes {n} times over, very quickly. Each does {less}% less damage.", "v": {"n": 3, "less": 58}},
	"fuse": {"name": "Slow Fuse", "icon": "bomb+clock", "tag": "shape", "tier": 2, "say": "What a spark hits bursts {secs} s later: {share}% of its damage within {r} m.", "v": {"secs": 1.0, "share": 45, "r": 2.2}},
	"light_mine": {"name": "Light Mine", "icon": "trap+star", "tag": "shape", "tier": 2, "say": "A spark that hits nobody leaves a mine of light where it lands, for {secs} s: {dmg} damage within {r} m.", "v": {"secs": 12.0, "dmg": 30.0, "r": 2.5}},
	"firework": {"name": "Firework", "icon": "star+flame", "tag": "shape", "tier": 2, "say": "One attack in {every} goes off like a firework: {n} sparks in every direction.", "v": {"every": 8, "n": 10}},
	"far_sight": {"name": "Far Sight", "icon": "eye+target", "tag": "shape", "tier": 1, "say": "{dmg}% more damage to enemies more than {far} m away.", "v": {"dmg": 30, "far": 12}},
	"point_blank": {"name": "Point Blank", "icon": "hand+burst", "tag": "shape", "tier": 1, "say": "{dmg}% more damage to enemies within {near} m.", "v": {"dmg": 30, "near": 5}},
	"opening_note": {"name": "Opening Note", "icon": "song", "tag": "shape", "tier": 1, "say": "{dmg}% more damage to an enemy at full health.", "v": {"dmg": 60}},
	"dice": {"name": "Loaded Die", "icon": "swap+target", "tag": "shape", "tier": 1, "say": "Every attack does anything from {least}% to {most}% of its damage.", "v": {"least": 60, "most": 170}},
	"hook": {"name": "Hook Line", "icon": "boarding_hook", "tag": "shape", "tier": 1, "say": "Sparks pull enemies toward you instead of knocking them back, and do {dmg}% more damage.", "v": {"dmg": 15}},
	"prism": {"name": "Fickle Prism", "icon": "prism", "tag": "shape", "tier": 1, "say": "Every spark carries an element at random: it burns, slows, poisons, or leaps to another enemy.", "v": {}},
	# --- Fire
	"ember": {"name": "Ember Coil", "icon": "flame", "tag": "fire", "tier": 1, "say": "Sparks set enemies on fire.", "v": {}},
	"wildfire": {"name": "Wildfire", "icon": "torch", "tag": "fire", "tier": 2, "feat": "win_village", "say": "A burning enemy that dies sets fire to everything within {r} m.", "v": {"r": 4.0}},
	"scorch": {"name": "Scorched Earth", "icon": "steam", "tag": "fire", "tier": 2, "say": "Every {every}th attack leaves burning ground where its sparks end, for {secs} s.", "v": {"every": 4, "secs": 3.0}},
	"pyre": {"name": "Pyre", "icon": "sun", "tag": "fire", "tier": 1, "say": "{dmg}% more damage to burning enemies.", "v": {"dmg": 25}},
	"flare": {"name": "Flare", "icon": "flame+burst", "tag": "fire", "tier": 2, "say": "Hitting an enemy that is already burning makes it flare up: {dmg} damage within {r} m, once every {rest} s for each.", "v": {"dmg": 16.0, "r": 2.2, "rest": 1.0}},
	"kindling": {"name": "Kindling", "icon": "log", "tag": "fire", "tier": 2, "say": "{per}% more damage for every enemy you have burning, up to {most}%.", "v": {"per": 4, "most": 32}},
	"dragon_breath": {"name": "Dragon's Breath", "icon": "wyvern", "tag": "fire", "tier": 2, "say": "Every {every}th attack also breathes fire: {dmg} damage to everything up to {r} m in front of you, and it burns.", "v": {"every": 6, "dmg": 35.0, "r": 6.0}},
	"forge_heat": {"name": "Forge Heat", "icon": "region_forge", "tag": "fire", "tier": 2, "say": "Attacking without a pause heats you up: after {secs} s you attack {most}% faster. Pause and it cools.", "v": {"secs": 5.0, "most": 35}},
	"hot_soles": {"name": "Hot Soles", "icon": "boot+steam", "tag": "fire", "tier": 1, "say": "Moving leaves fire behind you for {secs} s.", "v": {"secs": 2.5}},
	# --- Frost
	"rime": {"name": "Rime Coil", "icon": "snow", "tag": "frost", "tier": 1, "say": "Sparks slow what they hit for {secs} s.", "v": {"secs": 2.5}},
	"deep_freeze": {"name": "Deep Freeze", "icon": "mirror", "tag": "frost", "tier": 2, "say": "Every {every}th attack freezes what it hits for {secs} s.", "v": {"every": 5, "secs": 1.2}},
	"icebreaker": {"name": "Icebreaker", "icon": "axe", "tag": "frost", "tier": 1, "say": "{dmg}% more damage to slowed and frozen enemies.", "v": {"dmg": 25}},
	"cold_snap": {"name": "Cold Snap", "icon": "status_frozen", "tag": "frost", "tier": 2, "feat": "win_fort", "say": "A slowed enemy that dies bursts into ice: {dmg} damage within {r} m, and it slows.", "v": {"dmg": 20.0, "r": 3.5}},
	"winter": {"name": "Winter's Breath", "icon": "snow+wind", "tag": "frost", "tier": 1, "say": "Every {every} s, cold spreads from you and slows everything within {r} m for {secs} s.", "v": {"every": 5.0, "r": 6.0, "secs": 2.5}},
	"brittle": {"name": "Brittle", "icon": "snow+axe", "tag": "frost", "tier": 2, "say": "Hitting a slowed or frozen enemy breaks {n} splinters off it, each with {share}% of the damage.", "v": {"n": 2, "share": 22}},
	"numb": {"name": "Numbing Cold", "icon": "snow+clock", "tag": "frost", "tier": 2, "say": "Hit a slowed enemy {n} times and it freezes for {secs} s.", "v": {"n": 4, "secs": 1.2}},
	"snow_globe": {"name": "Snow Globe", "icon": "orb+snow", "tag": "frost", "tier": 2, "say": "Stand still for {secs} s and a globe of cold closes round you: you take {less}% less damage, and everything within {r} m is slowed.", "v": {"secs": 1.0, "less": 35, "r": 4.0}},
	"thin_ice": {"name": "Thin Ice", "icon": "map_gelmar", "tag": "frost", "tier": 3, "feat": "win_gelmar", "say": "Every {every} s, the ground gives way under the thickest crowd within {reach} m: {dmg} damage and {secs} s frozen for everything within {r} m of its middle.", "v": {"every": 8.0, "reach": 18.0, "dmg": 45.0, "secs": 1.0, "r": 3.5}},
	# --- Storm
	"arc": {"name": "Arc Chain", "icon": "link", "tag": "storm", "tier": 1, "say": "Lightning leaps from what you hit to {n} enemies within {r} m, for {share}% of the damage.", "v": {"n": 2, "r": 6.0, "share": 30}},
	"conductor": {"name": "Conductor", "icon": "storm", "tag": "storm", "tier": 2, "say": "Lightning leaps to {n} more enemy, and {r} m further. On its own it makes your sparks leap.", "v": {"n": 1, "r": 2.0}},
	"static": {"name": "Static Charge", "icon": "status_stunned", "tag": "storm", "tier": 1, "say": "Every second without attacking adds {per}% to your next attack, up to {most}%.", "v": {"per": 25, "most": 125}},
	"storm_kill": {"name": "Overload Kill", "icon": "bolt+skull", "tag": "storm", "tier": 2, "say": "Every {every}th kill strikes everything within {r} m with lightning for {dmg}.", "v": {"every": 10, "r": 8.0, "dmg": 30.0}},
	"rod": {"name": "Lightning Rod", "icon": "trident", "tag": "storm", "tier": 1, "say": "What you hit takes {more}% more from everyone for {secs} s.", "v": {"more": 12, "secs": 4.0}},
	"ball_lightning": {"name": "Ball Lightning", "icon": "orb+bolt", "tag": "storm", "tier": 2, "say": "Every {every}th attack also sends out a slow ball of lightning. It strikes everything within {r} m for {dmg}, twice a second.", "v": {"every": 6, "r": 4.0, "dmg": 12.0}},
	"late_thunder": {"name": "Late Thunder", "icon": "storm+clock", "tag": "storm", "tier": 1, "say": "Lightning strikes what you hit again {secs} s later, for {share}% of the damage.", "v": {"secs": 0.8, "share": 25}},
	"thunder_boots": {"name": "Thunder Boots", "icon": "jump+bolt", "tag": "storm", "tier": 1, "say": "Landing from a jump does {dmg} damage to everything within {r} m and stuns it for {secs} s. Once every {rest} s.", "v": {"dmg": 25.0, "r": 4.0, "secs": 0.5, "rest": 2.0}},
	"short_circuit": {"name": "Short Circuit", "icon": "status_stunned+up", "tag": "storm", "tier": 1, "say": "{dmg}% more damage to enemies you have stunned or frozen.", "v": {"dmg": 40}},
	# --- Rust
	"venom": {"name": "Blight Shard", "icon": "poison", "tag": "rust", "tier": 1, "say": "Sparks poison: {dps} damage a second for {secs} s.", "v": {"dps": 6.0, "secs": 4.0}},
	"fumes": {"name": "Fumes", "icon": "status_poisoned", "tag": "rust", "tier": 2, "feat": "win_selvaria", "say": "A poisoned enemy that dies leaves a poison cloud behind.", "v": {}},
	"corrode": {"name": "Corrode", "icon": "acid", "tag": "rust", "tier": 2, "say": "Every spark that hits an enemy makes it take {per}% more from your sparks, up to {most}%.", "v": {"per": 3, "most": 24}},
	"contagion": {"name": "Contagion", "icon": "poison+link", "tag": "rust", "tier": 2, "say": "A poisoned enemy that dies passes your poison to everything within {r} m.", "v": {"r": 4.5}},
	"spores": {"name": "Spore Burst", "icon": "glowcap", "tag": "rust", "tier": 2, "say": "Hitting a poisoned enemy frees {n} spores that hunt for another, each with {share}% of the damage.", "v": {"n": 2, "share": 22}},
	"virulence": {"name": "Virulence", "icon": "poison+up", "tag": "rust", "tier": 1, "say": "Your poison does {more}% more damage and lasts {secs} s longer.", "v": {"more": 60, "secs": 2.0}},
	"leech": {"name": "Leech Bloom", "icon": "lotus", "tag": "rust", "tier": 2, "say": "A poisoned enemy that dies heals you {heal}.", "v": {"heal": 4}},
	# --- Mist
	"gravity": {"name": "Gravity Knot", "icon": "spiral", "tag": "mist", "tier": 3, "feat": "win_bastion", "say": "Every {every}th attack ties a knot where its first spark ends, pulling in everything within {r} m.", "v": {"every": 6, "r": 4.0}},
	"fallen_star": {"name": "Falling Star", "icon": "region_star", "tag": "mist", "tier": 3, "feat": "win_astravale", "say": "Every {every}th attack calls a star down where its first spark ends: {dmg} damage within {r} m.", "v": {"every": 5, "dmg": 55.0, "r": 3.0}},
	"stopped_clock": {"name": "Stopped Clock", "icon": "two_times", "tag": "mist", "tier": 3, "feat": "win_alhora", "say": "Every {every} s, time stops for {secs} s for every enemy within {r} m of you.", "v": {"every": 9.0, "secs": 1.5, "r": 8.0}},
	"reaper": {"name": "Reaper Circuit", "icon": "scythe", "tag": "mist", "tier": 3, "feat": "bosses", "say": "Sparks finish anything under {below}% health. Bosses and minibosses are too strong for it.", "v": {"below": 15}},
	"harvest": {"name": "Soul Harvest", "icon": "soul", "tag": "mist", "tier": 2, "say": "Each kill adds {per}% damage for the rest of the match, up to {most}%.", "v": {"per": 1, "most": 25}},
	"wake": {"name": "Wake the Dead", "icon": "bones", "tag": "mist", "tier": 3, "feat": "kills", "say": "One kill in {every} rises to fight for you for {secs} s.", "v": {"every": 7, "secs": 14.0}},
	"ghost": {"name": "Ghost Shells", "icon": "ghost", "tag": "mist", "tier": 3, "feat": "win_vael", "say": "Sparks pass through walls.", "v": {}},
	"siphon": {"name": "Mist Siphon", "icon": "drop", "tag": "mist", "tier": 1, "say": "Every {every}th spark that hits heals you {heal}.", "v": {"every": 12, "heal": 4}},
	"trapdoor": {"name": "Trapdoor", "icon": "rift", "tag": "mist", "tier": 3, "feat": "big_night", "say": "A spark that hits nothing comes out again above the nearest enemy within {r} m.", "v": {"r": 14.0}},
	"doom": {"name": "Doom Clock", "icon": "clock+skull", "tag": "mist", "tier": 3, "feat": "attune", "say": "What you hit is doomed: {secs} s later it takes {share}% of all the damage your sparks did to it meanwhile.", "v": {"secs": 3.0, "share": 30}},
	"soul_jar": {"name": "Soul Jar", "icon": "soul+flask", "tag": "mist", "tier": 2, "say": "Kills fill a jar, up to {n} souls. Using your ability lets them out, each to hunt an enemy for {dmg} damage.", "v": {"n": 10, "dmg": 28.0}},
	"stolen_second": {"name": "Stolen Second", "icon": "clock+snow", "tag": "mist", "tier": 2, "say": "Every {every}th kill stops time: everything within {r} m freezes for {secs} s.", "v": {"every": 12, "r": 10.0, "secs": 1.5}},
	"wisps": {"name": "Wisp Lantern", "icon": "lantern_wisp", "tag": "mist", "tier": 2, "say": "Each kill leaves a wisp circling you, up to {n}. Every attack sends one after an enemy for {dmg} damage.", "v": {"n": 8, "dmg": 22.0}},
	"half_here": {"name": "Half Here", "icon": "invisible", "tag": "mist", "tier": 2, "say": "One blow in {every} passes straight through you.", "v": {"every": 5}},
	# --- Machine
	"drone": {"name": "Seeker", "icon": "eye", "tag": "machine", "tier": 2, "say": "A Seeker circles you and fires your sparks at {share}% of their damage.", "v": {"share": 35}},
	"twin_drones": {"name": "Twin Seekers", "icon": "wings", "tag": "machine", "tier": 3, "feat": "win_thalys", "say": "{n} more Seekers, each firing your sparks at 35% of their damage.", "v": {"n": 2}},
	"scrap_coil": {"name": "Waking Coil", "icon": "turret", "tag": "machine", "tier": 2, "say": "Every {every} kills, a Sentry Coil sets itself down where you stand for {secs} s.", "v": {"every": 20, "secs": 12.0}},
	"saw_halo": {"name": "Blade Halo", "icon": "gear", "tag": "machine", "tier": 2, "say": "{n} blades of light circle you, doing {dmg} damage to what they touch.", "v": {"n": 2, "dmg": 14.0}},
	"kickback": {"name": "Recoil Rune", "icon": "noisebox", "tag": "machine", "tier": 1, "say": "When you are hurt, everything within {r} m takes {dmg}. Once every {rest} s.", "v": {"r": 4.0, "dmg": 45.0, "rest": 4.0}},
	"spare_fuse": {"name": "Quickened Rune", "icon": "clock+up", "tag": "machine", "tier": 1, "say": "Your ability is ready {less}% sooner.", "v": {"less": 30}},
	"capacitor": {"name": "Capacitor", "icon": "flask+bolt", "tag": "machine", "tier": 2, "say": "Using your ability makes your next {n} attacks do {dmg}% more damage.", "v": {"n": 5, "dmg": 50}},
	"recycler": {"name": "Recycler", "icon": "swap+clock", "tag": "machine", "tier": 1, "say": "Each kill makes your ability ready {secs} s sooner.", "v": {"secs": 0.5}},
	"bombardier": {"name": "Bombardier", "icon": "eye+bomb", "tag": "machine", "tier": 2, "say": "A Seeker that carries bombs: every {every} s it drops one on the nearest enemy, {dmg} damage within {r} m.", "v": {"every": 4.0, "dmg": 40.0, "r": 2.5}},
	"mender": {"name": "Mender Moth", "icon": "ember_moth", "tag": "machine", "tier": 2, "say": "A Seeker that only looks after you: it heals you {heal} every {every} s.", "v": {"heal": 4, "every": 7.0}},
	"guardian": {"name": "Guardian Disc", "icon": "shield_round+gear", "tag": "machine", "tier": 3, "feat": "collector", "say": "A disc watches over you and stops one blow completely, once every {rest} s.", "v": {"rest": 10.0}},
	"mines": {"name": "Clockwork Mines", "icon": "trap+clock", "tag": "machine", "tier": 1, "say": "Every {every} s you drop a mine where you stand: {dmg} damage within {r} m.", "v": {"every": 6.0, "dmg": 45.0, "r": 3.0}},
	"master_key": {"name": "Master Key", "icon": "gear+up", "tag": "machine", "tier": 2, "say": "Seekers, blades, coils and mines do {dmg}% more damage.", "v": {"dmg": 35}},
	"loose_blade": {"name": "Loose Blade", "icon": "chakram+gear", "tag": "machine", "tier": 2, "say": "Every {every}th attack also throws a blade that cuts through everything and comes back, with {share}% of the damage.", "v": {"every": 4, "share": 80}},
	# --- Body
	"plating": {"name": "Rune Plating", "icon": "shield", "tag": "body", "tier": 1, "say": "Take {less}% less damage.", "v": {"less": 15}},
	"second_heart": {"name": "Second Heart", "icon": "heart", "tag": "body", "tier": 1, "say": "{hp} more health.", "v": {"hp": 35}},
	"spring_heels": {"name": "Spring Heels", "icon": "boot", "tag": "body", "tier": 1, "say": "Move {fast}% faster.", "v": {"fast": 12}},
	"phoenix": {"name": "Phoenix Cell", "icon": "feather+flame", "tag": "body", "tier": 3, "feat": "win_fontanova", "say": "Once a match, the blow that would kill you leaves you with {hp}% health and burns everything within {r} m.", "v": {"hp": 40, "r": 6.0}},
	"live_casing": {"name": "Live Ward", "icon": "thornback", "tag": "body", "tier": 1, "say": "What strikes you takes {dmg} damage and is stunned for {secs} s.", "v": {"dmg": 15.0, "secs": 0.6}},
	"adrenal": {"name": "Adrenal Valve", "icon": "heart+up", "tag": "body", "tier": 2, "say": "Under {below}% health you attack {fast}% faster.", "v": {"below": 35, "fast": 30}},
	"glass_lens": {"name": "Glass Lens", "icon": "eye+up", "tag": "body", "tier": 2, "say": "{dmg}% more damage, and {hp} less health.", "v": {"dmg": 25, "hp": 25}},
	"precision": {"name": "Precision Lens", "icon": "target+up", "tag": "body", "tier": 2, "say": "{chance}% chance to do double damage.", "v": {"chance": 12}},
	"titan_drill": {"name": "Titan Drill", "icon": "mountain", "tag": "body", "tier": 2, "feat": "win_mesenlla", "say": "{dmg}% more damage to bosses and minibosses.", "v": {"dmg": 30}},
	"afterburner": {"name": "Slipstream", "icon": "boot+flame", "tag": "body", "tier": 1, "say": "Using your ability makes you {fast}% faster for {secs} s.", "v": {"fast": 40, "secs": 4.0}},
	"mist_cell": {"name": "Mist Cell", "icon": "mist", "tag": "body", "tier": 1, "say": "{mana} more Mist, and it comes back {fast}% faster.", "v": {"mana": 40, "fast": 40}},
	"red_mist": {"name": "Red Mist", "icon": "rage", "tag": "body", "tier": 2, "say": "Each blow that hurts you adds {per}% damage, up to {most}%. It is gone {secs} s after the last.", "v": {"per": 10, "most": 40, "secs": 8.0}},
	"short_count": {"name": "Short Count", "icon": "clock+target", "tag": "body", "tier": 2, "say": "Everything that comes every so many attacks comes {n} attack sooner.", "v": {"n": 1}},
	"full_heart": {"name": "Full Heart", "icon": "heart+star", "tag": "body", "tier": 1, "say": "{dmg}% more damage while you are at full health.", "v": {"dmg": 20}},
	"compound": {"name": "Compound Interest", "icon": "coin", "tag": "body", "tier": 2, "say": "{per}% more damage for every upgrade you have fitted.", "v": {"per": 2}},
	"jack": {"name": "Jack of All Trades", "icon": "star+swap", "tag": "body", "tier": 2, "say": "{per}% more damage for every different family among your upgrades.", "v": {"per": 4}},
	"red_thirst": {"name": "Red Thirst", "icon": "tooth", "tag": "body", "tier": 1, "say": "Killing something within {r} m heals you {heal}.", "v": {"r": 5.0, "heal": 3}},
	"eyelid": {"name": "Eyelid", "icon": "eyelid", "tag": "machine", "tier": 3, "feat": "win_endins", "say": "What you keep in your sights for {hold} s turns to stone for {secs} s and takes {dmg}% more damage. Rests {every} s. Not on bosses.", "v": {"hold": 1.2, "secs": 2.5, "dmg": 30, "every": 5.0}},
	"rodamon_tread": {"name": "Rodamón's Tread", "icon": "rodamon_tread", "tag": "body", "tier": 3, "feat": "win_rodamon", "say": "While you walk, every {every} s one of your steps shakes the ground: {dmg} damage within {r} m, and a stun of {secs} s.", "v": {"every": 3.0, "dmg": 34.0, "r": 5.0, "secs": 0.6}},
	"golden_scissors": {"name": "Golden Scissors", "icon": "scissors", "tag": "machine", "tier": 3, "feat": "win_titella", "say": "Every {every} s, your next spark that hits cuts away {share}% of the enemy's full health. {big}% from bosses and minibosses.", "v": {"every": 7.0, "share": 30, "big": 4}},
	"tangled_threads": {"name": "Tangled Threads", "icon": "puppet_threads", "tag": "mist", "tier": 3, "feat": "win_puppeteer", "say": "Every {every} s, threads tie together the {n} enemies nearest you within {r} m, for {secs} s. Of whatever your sparks do to one, the others take {share}%.", "v": {"every": 9.0, "n": 5, "secs": 5.0, "share": 35, "r": 15.0}},
	"black_powder": {"name": "Black Powder", "icon": "black_powder", "tag": "fire", "tier": 3, "feat": "win_tornada", "say": "Each spark that hits leaves powder on an enemy. Every {every} s it all goes off: {dmg} damage within {r} m for each, up to {most} an enemy.", "v": {"every": 4.0, "dmg": 6.0, "most": 8, "r": 2.4}},
	"damper_core": {"name": "Damper", "icon": "damper_core", "tag": "mist", "tier": 3, "feat": "win_tornada_free", "say": "Every {every} s, if anything within {r} m is about to strike, it is broken off: stunned for {secs} s, and you get {mist} Mist back. Not on bosses.", "v": {"every": 6.0, "r": 9.0, "secs": 1.0, "mist": 15}},
	# --- Cursed: more than they should give, and a price
	"cracked_core": {"name": "Cracked Core", "icon": "orb+skull", "tag": "curse", "tier": 1, "say": "{dmg}% more damage, but every blow that hurts you jams your weapon for {secs} s.", "v": {"dmg": 35, "secs": 1.0}},
	"bad_penny": {"name": "Bad Penny", "icon": "coin+skull", "tag": "curse", "tier": 1, "say": "One attack in two, at random, does {times} times the damage. The others fizzle out.", "v": {"times": 2.5}},
	"leaden": {"name": "Leaden Heart", "icon": "anchor+heart", "tag": "curse", "tier": 1, "say": "Take {less}% less damage, but move {slow}% slower.", "v": {"less": 35, "slow": 15}},
	"open_wound": {"name": "Open Wound", "icon": "status_bleeding", "tag": "curse", "tier": 1, "say": "Attack {fast}% faster, but take {hurt}% more damage.", "v": {"fast": 30, "hurt": 25}},
	"pact": {"name": "Black Pact", "icon": "daemon", "tag": "curse", "tier": 2, "say": "{more} more spark every attack, with {share}% of the damage, but {hp} less health.", "v": {"more": 1, "share": 60, "hp": 40}},
	"hungry": {"name": "Hungry Rune", "icon": "claw+clock", "tag": "curse", "tier": 2, "say": "{dmg}% more damage, but you lose {hp} health every {every} s without a kill, down to half.", "v": {"dmg": 35, "hp": 2, "every": 3.0}},
	"blindfold": {"name": "Blindfold", "icon": "eye_closed", "tag": "curse", "tier": 2, "say": "Sparks do {dmg}% more damage, but fly up to {off}° off your aim.", "v": {"dmg": 45, "off": 8}},
	# --- Legacy: one from each of the other classes, bought with the points earned playing that class
	"hold_the_line": {"name": "Hold the Line", "icon": "crest_infantry+sword", "tag": "legacy", "tier": 3, "class": "infantry", "say": "{per}% more damage for every enemy within {r} m of you, up to {most}%.", "v": {"per": 6, "r": 6.0, "most": 36}},
	"arrow_rain": {"name": "Arrows of the Wood", "icon": "crest_ranger+arrows", "tag": "legacy", "tier": 3, "class": "ranger", "say": "Every {every}th attack also looses {n} arrows of light that hunt enemies, {dmg} damage each.", "v": {"every": 5, "n": 4, "dmg": 18.0}},
	"shield_wall": {"name": "Wall of Iron", "icon": "crest_heavy+shield", "tag": "legacy", "tier": 3, "class": "heavy", "say": "Blows from in front of you do {less}% less damage. Whoever strikes you there takes {dmg} and is thrown back.", "v": {"less": 35, "dmg": 20.0}},
	"cavalry_charge": {"name": "Cavalry Charge", "icon": "crest_chivalry+lance", "tag": "legacy", "tier": 3, "class": "chivalry", "say": "Run {far} m without stopping and your next attack is a charge: {dmg}% more damage, and it throws enemies back.", "v": {"far": 8.0, "dmg": 90}},
	"spellbook": {"name": "Open Spellbook", "icon": "crest_magician+book", "tag": "legacy", "tier": 3, "class": "magician", "say": "Using your ability also strikes up to {n} enemies within {r} m with lightning, {dmg} damage each.", "v": {"n": 5, "r": 14.0, "dmg": 50.0}},
	"not_done": {"name": "Not Done Yet", "icon": "crest_revenant+skull", "tag": "legacy", "tier": 3, "class": "revenant", "say": "The blow that would kill you gives you {secs} s in which nothing can hurt you. Kill something in that time and you live, with {hp}% health. Once every {rest} s.", "v": {"secs": 4.0, "hp": 35, "rest": 90.0}},
	"open_palm": {"name": "Open Palm", "icon": "crest_monk+hand", "tag": "legacy", "tier": 3, "class": "monk", "say": "Every {every}th attack also strikes everything within {r} m of you: {dmg} damage, and it is thrown back.", "v": {"every": 6, "r": 4.5, "dmg": 35.0}},
	"three_stances": {"name": "Three Stances", "icon": "crest_adept+swap", "tag": "legacy", "tier": 3, "class": "adept", "say": "Every {every} attacks you change stance. Wind: attack {fast}% faster. Stone: take {less}% less damage. Flame: {dmg}% more damage.", "v": {"every": 8, "fast": 25, "less": 40, "dmg": 30}},
	"miasma": {"name": "Miasma", "icon": "crest_plague_doctor+poison", "tag": "legacy", "tier": 3, "class": "plague_doctor", "say": "Every {every} s you breathe out a plague that poisons everything within {r} m: {dps} damage a second for {secs} s.", "v": {"every": 4.0, "r": 5.5, "dps": 9.0, "secs": 4.0}},
	"powder_charge": {"name": "Powder Charge", "icon": "crest_artificer+bomb", "tag": "legacy", "tier": 3, "class": "artificer", "say": "Every {every}th enemy you kill goes off like a bomb: {dmg} damage within {r} m.", "v": {"every": 4, "dmg": 60.0, "r": 4.0}},
	"in_the_back": {"name": "Knife in the Dark", "icon": "crest_bandit+dagger", "tag": "legacy", "tier": 3, "class": "bandit", "say": "{dmg}% more damage to an enemy struck from behind.", "v": {"dmg": 50}},
	"marked_map": {"name": "X Marks the Spot", "icon": "crest_cartographer+target", "tag": "legacy", "tier": 3, "class": "cartographer", "say": "Every {every} s, the strongest enemy within {r} m is marked: it takes {more}% more damage from everyone for {secs} s.", "v": {"every": 8.0, "r": 20.0, "more": 30, "secs": 6.0}},
	"rising_tide": {"name": "Rising Tide", "icon": "crest_tidecaller+wave", "tag": "legacy", "tier": 3, "class": "tidecaller", "say": "Every {every} sparks that hit, a wave breaks ahead of you, up to {r} m: {dmg} damage, and it throws enemies back and slows them for {secs} s.", "v": {"every": 14, "r": 8.0, "dmg": 40.0, "secs": 3.0}},
	"ruin": {"name": "Ruin-Breaker", "icon": "crest_ascendant+axe", "tag": "legacy", "tier": 3, "class": "ascendant", "say": "Every {every}th spark to hit the same enemy breaks it open: {dmg} damage to everything within {r} m.", "v": {"every": 6, "dmg": 55.0, "r": 3.0}},
	"covering_fire": {"name": "Covering Fire", "icon": "crest_commander+standard", "tag": "legacy", "tier": 3, "class": "commander", "say": "Using your ability also calls {n} shells down up to {far} m ahead of you: {dmg} damage within {r} m of each.", "v": {"n": 3, "far": 14.0, "dmg": 45.0, "r": 3.0}},
	# --- The second hundred (DEC-075, MagitechDeeds). `found`: only by chance, winning matches with any class (MagitechBench.find)
	"second_try": {"name": "Second Try", "icon": "swap+arrow", "tag": "shape", "tier": 1, "say": "An attack that hits nothing makes the next one do {dmg}% more damage.", "v": {"dmg": 90}},
	"chord": {"name": "Chord", "icon": "song+link", "tag": "shape", "tier": 2, "say": "When {n} sparks of one attack hit the same enemy, a chord rings out, once an attack: {share}% of their damage to everything within {r} m.", "v": {"n": 2, "share": 50, "r": 2.8}},
	"held_breath": {"name": "Held Breath", "icon": "lotus+target", "tag": "shape", "tier": 1, "say": "Stand still for {secs} s: sparks fly twice as fast and do {dmg}% more damage.", "v": {"secs": 1.0, "dmg": 30}},
	"overflow": {"name": "Overflow", "icon": "wave+skull", "tag": "shape", "tier": 2, "found": true, "say": "Whatever a killing spark had to spare goes on to the nearest enemy within {r} m.", "v": {"r": 8.0}},
	"crank": {"name": "Crankshaft", "icon": "gear+arrows", "tag": "shape", "tier": 2, "say": "Attack {per}% faster for every spark an attack fires over the first, up to {most}%.", "v": {"per": 6, "most": 30}},
	"unison": {"name": "Unison", "icon": "arrows+link", "tag": "shape", "tier": 2, "found": true, "say": "All the sparks of an attack fly as one, which does {share}% of their damage together.", "v": {"share": 75}},
	"scales": {"name": "Rising Scale", "icon": "song+arrows", "tag": "shape", "tier": 2, "say": "Each attack does {per}% more damage than the one before. After {n} it begins again, and {k} sparks burst out of you.", "v": {"per": 5, "n": 8, "k": 10}},
	"ashes": {"name": "Ashes", "icon": "log+flame", "tag": "fire", "tier": 1, "say": "An enemy that dies burning within {r} m of you gives you {mist} Mist and heals you {heal}.", "v": {"r": 8.0, "mist": 6, "heal": 1}},
	"backdraft": {"name": "Backdraft", "icon": "flame+wind", "tag": "fire", "tier": 2, "found": true, "say": "When a fire of yours goes out on an enemy that is still alive, it flares up: {dmg} damage within {r} m.", "v": {"dmg": 42.0, "r": 3.0}},
	"slow_burn": {"name": "Slow Burn", "icon": "sun+clock", "tag": "fire", "tier": 2, "say": "{per}% more damage for every minute of the match, up to {most}%.", "v": {"per": 3, "most": 36}},
	"fire_ring": {"name": "Ring of Fire", "icon": "flame+orb", "tag": "fire", "tier": 1, "say": "Using your ability leaves a ring of fire round you for {secs} s.", "v": {"secs": 4.0}},
	"icicles": {"name": "Icicles", "icon": "spear+snow", "tag": "frost", "tier": 2, "say": "An icicle forms round you every {every} s. With {n}, your next attack sends them all: {dmg} damage each, and they slow.", "v": {"every": 1.5, "n": 5, "dmg": 20.0}},
	"frost_armour": {"name": "Rime Armour", "icon": "shield+snow", "tag": "frost", "tier": 2, "say": "Freezing an enemy covers you in ice: the next blow does {less}% less damage to you.", "v": {"less": 60}},
	"shatter_point": {"name": "Shatter Point", "icon": "snow+hammer", "tag": "frost", "tier": 2, "found": true, "say": "The first spark to hit a frozen enemy does {times} times its damage.", "v": {"times": 3}},
	"cold_feet": {"name": "Cold Feet", "icon": "boot+snow", "tag": "frost", "tier": 1, "say": "Move {per}% faster for every slowed enemy within {r} m, up to {most}%.", "v": {"per": 5, "r": 10.0, "most": 25}},
	"magnetised": {"name": "Magnetised", "icon": "magnet+bolt", "tag": "storm", "tier": 2, "say": "Lightning that leaps from one enemy to another drags the second toward the first.", "v": {}},
	"kite": {"name": "Kite", "icon": "wings+bolt", "tag": "storm", "tier": 1, "say": "{dmg}% more damage while you are off the ground, and for {secs} s after.", "v": {"dmg": 30, "secs": 1.5}},
	"battery": {"name": "Battery", "icon": "bolt+plus", "tag": "storm", "tier": 2, "say": "Each attack whose lightning leaps charges you. After {n} of them, the next does {times} times the damage.", "v": {"n": 6, "times": 2}},
	"cloud": {"name": "Pet Cloud", "icon": "storm+heart", "tag": "storm", "tier": 2, "found": true, "say": "A small cloud follows the last enemy you hit and strikes it every {every} s: {dmg} damage.", "v": {"every": 1.0, "dmg": 24.0}},
	"toadstools": {"name": "Toadstools", "icon": "glowcap+trap", "tag": "rust", "tier": 2, "say": "Where a poisoned enemy dies a toadstool grows. It bursts when another comes near: {dmg} damage within {r} m, and it poisons.", "v": {"dmg": 30.0, "r": 2.6}},
	"antidote": {"name": "Antidote", "icon": "elixir+poison", "tag": "rust", "tier": 2, "found": true, "say": "Every {every} s you are healed {heal} for each enemy you have poisoned, up to {most}.", "v": {"every": 3.0, "heal": 1, "most": 5}},
	"slow_poison": {"name": "Slow Poison", "icon": "poison+clock", "tag": "rust", "tier": 2, "say": "An enemy that has been poisoned for {secs} s loses {share}% of its full health at once. {big}% for bosses and minibosses.", "v": {"secs": 4.0, "share": 22, "big": 2}},
	"parasite": {"name": "Parasite", "icon": "bloodtick+heart", "tag": "rust", "tier": 2, "found": true, "say": "A parasite lives in the strongest enemy within {r} m. When that enemy dies you do {dmg}% more damage for {secs} s.", "v": {"r": 20.0, "dmg": 40, "secs": 10.0}},
	"brim": {"name": "Brimming", "icon": "mist+star", "tag": "mist", "tier": 1, "say": "{dmg}% more damage while you have more than {above}% of your Mist.", "v": {"dmg": 30, "above": 60}},
	"dregs": {"name": "Dregs", "icon": "mist+skull", "tag": "mist", "tier": 1, "say": "The less Mist you have, the harder you hit: up to {most}% more damage.", "v": {"most": 35}},
	"borrowed": {"name": "Borrowed Time", "icon": "clock+heart", "tag": "mist", "tier": 3, "found": true, "say": "{share}% of every blow is taken from you little by little instead, over {secs} s, and never your last health. Each kill strikes {off} off what you owe.", "v": {"share": 60, "secs": 6.0, "off": 8}},
	"second_bell": {"name": "Shadow Twin", "icon": "ghost+swap", "tag": "mist", "tier": 3, "found": true, "say": "Your big shot comes again {wait} s later, by itself, with {share}% of its damage.", "v": {"wait": 1.2, "share": 60}},
	"foreman": {"name": "Foreman", "icon": "eye+gear", "tag": "machine", "tier": 2, "found": true, "say": "{n} more Seeker. Every {every}th attack, all your Seekers fire at once.", "v": {"n": 1, "every": 4}},
	"wound_spring": {"name": "Wound Spring", "icon": "gear+boot", "tag": "machine", "tier": 1, "say": "Every {far} m you walk wind a spring: your next ability or big shot gives back all the Mist it cost.", "v": {"far": 40.0}},
	"cuckoo": {"name": "Cuckoo Clock", "icon": "clock+feather", "tag": "machine", "tier": 3, "found": true, "say": "Every {every} s the cuckoo calls: your next attack does {times} times the damage, and is every special attack your upgrades have at once.", "v": {"every": 10.0, "times": 2}},
	"reels": {"name": "One-Armed Bandit", "icon": "coin+swap", "tag": "machine", "tier": 2, "found": true, "say": "Every {every} kills the reels turn, and you win something: {heal} health, all your Mist, {k} falling stars of {dmg} damage, or everything within {r} m frozen for {secs} s.", "v": {"every": 12, "heal": 30, "k": 4, "dmg": 55.0, "r": 9.0, "secs": 2.0}},
	"tin_guard": {"name": "Clockwork Guard", "icon": "nutcracker+gear", "tag": "machine", "tier": 3, "say": "Every {every} s a Mist Soldier steps out beside you and fights for {secs} s.", "v": {"every": 24.0, "secs": 14.0}},
	"grudge": {"name": "Grudge", "icon": "claw+target", "tag": "body", "tier": 1, "say": "{dmg}% more damage to whoever hurt you last. Its death heals you {heal}.", "v": {"dmg": 45, "heal": 6}},
	"unread": {"name": "Unread Pages", "icon": "book+star", "tag": "body", "tier": 1, "say": "{per}% more damage for every upgrade still in your deck.", "v": {"per": 1.5}},
	"stubborn": {"name": "Stubborn", "icon": "mountain+heart", "tag": "body", "tier": 2, "found": true, "say": "No blow can take more than {most}% of your full health.", "v": {"most": 18}},
	"purist": {"name": "Purist", "icon": "lotus+star", "tag": "body", "tier": 2, "say": "{dmg}% more damage while your upgrades are of no more than {n} families.", "v": {"dmg": 35, "n": 3}},
	"odd": {"name": "Odd One Out", "icon": "star+plus", "tag": "body", "tier": 2, "found": true, "say": "{per}% more damage for every family you have a single upgrade of.", "v": {"per": 7}},
	"wild_card": {"name": "Wild Card", "icon": "mask+star", "tag": "body", "tier": 3, "found": true, "say": "Counts as an upgrade of every family at once.", "v": {}},
	"lucky": {"name": "Lucky Coin", "icon": "coin+star", "tag": "body", "tier": 3, "found": true, "say": "Each time you fit an upgrade, {chance}% chance that another from your deck fits itself too.", "v": {"chance": 35}},
	"candle": {"name": "Candle at Both Ends", "icon": "torch+skull", "tag": "curse", "tier": 1, "say": "{dmg}% more damage, but every attack draws twice the Mist.", "v": {"dmg": 38}},
	"overdraft": {"name": "Overdraft", "icon": "drop+skull", "tag": "curse", "tier": 1, "say": "Without Mist your sparks are as strong as ever, but each attack costs you {hp} health, never your last.", "v": {"hp": 1}},
	"house_of_cards": {"name": "House of Cards", "icon": "book+wind", "tag": "curse", "tier": 2, "found": true, "say": "{per}% more damage with every kill, up to {most}%. One blow that hurts you, and it all falls down.", "v": {"per": 3, "most": 75}},
	"vow": {"name": "Vow of Silence", "icon": "bell_silencer+heart", "tag": "curse", "tier": 2, "found": true, "say": "{dmg}% more damage and {fast}% faster attacks, but you cannot use your ability.", "v": {"dmg": 25, "fast": 15}},
	# Two more from each class, the first cheaper than the second
	"riposte": {"name": "Riposte", "icon": "crest_infantry+swap", "tag": "legacy", "tier": 1, "class": "infantry", "say": "After a blow hurts you, your next attack within {secs} s does {dmg}% more damage.", "v": {"secs": 3.0, "dmg": 130}},
	"shoulder": {"name": "Shoulder to Shoulder", "icon": "crest_infantry+plus", "tag": "legacy", "tier": 2, "class": "infantry", "say": "{per}% more damage for every Seeker, coil, ally or friend within {r} m of you, up to {most}%.", "v": {"per": 10, "r": 10.0, "most": 50}},
	"fletching": {"name": "Fletching", "icon": "crest_ranger+feather", "tag": "legacy", "tier": 1, "class": "ranger", "say": "Sparks that have flown {far} m go through {n} more enemies and do {dmg}% more damage.", "v": {"far": 8.0, "n": 2, "dmg": 25}},
	"snares": {"name": "Snares", "icon": "crest_ranger+trap", "tag": "legacy", "tier": 2, "class": "ranger", "say": "Every {every} s you leave a snare of light where you stand. It holds everything within {r} m of whoever treads on it for {secs} s.", "v": {"every": 5.0, "r": 2.5, "secs": 2.0}},
	"hammer_blow": {"name": "Hammer Blow", "icon": "crest_heavy+hammer", "tag": "legacy", "tier": 1, "class": "heavy", "say": "Every {every}th attack does {dmg}% more damage, throws enemies back and stuns them for {secs} s.", "v": {"every": 6, "dmg": 80, "secs": 0.8}},
	"juggernaut": {"name": "Juggernaut", "icon": "crest_heavy+boot", "tag": "legacy", "tier": 2, "class": "heavy", "say": "Walk into enemies and they are thrown aside: {dmg} damage, once every {rest} s for each.", "v": {"dmg": 32.0, "rest": 1.5}},
	"spurs": {"name": "Spurs", "icon": "crest_chivalry+boot", "tag": "legacy", "tier": 1, "class": "chivalry", "say": "A kill makes you move {move}% faster and attack {fast}% faster for {secs} s.", "v": {"move": 15, "fast": 20, "secs": 3.0}},
	"phantom": {"name": "Phantom Riders", "icon": "crest_chivalry+ghost", "tag": "legacy", "tier": 2, "class": "chivalry", "say": "Every {every} kills, {n} riders of light charge ahead of you, through everything: {dmg} damage each.", "v": {"every": 9, "n": 3, "dmg": 48.0}},
	"quick_study": {"name": "Quick Study", "icon": "crest_magician+clock", "tag": "legacy", "tier": 1, "class": "magician", "say": "{chance}% chance that your ability is ready again as soon as you use it.", "v": {"chance": 25}},
	"overbrim": {"name": "Spilt Mist", "icon": "crest_magician+mist", "tag": "legacy", "tier": 2, "class": "magician", "say": "With your Mist full, a wisp forms every {every} s, up to {n}. Every attack sends one after an enemy for {dmg} damage.", "v": {"every": 1.5, "n": 8, "dmg": 24.0}},
	"last_light": {"name": "Near Death", "icon": "crest_revenant+heart", "tag": "legacy", "tier": 1, "class": "revenant", "say": "The less health you have, the harder you hit: up to {most}% more damage.", "v": {"most": 60}},
	"vengeful": {"name": "Vengeful Spirits", "icon": "crest_revenant+ghost", "tag": "legacy", "tier": 2, "class": "revenant", "say": "Each blow that hurts you lets out {n} spirits, that hunt enemies for {dmg} damage each.", "v": {"n": 3, "dmg": 28.0}},
	"inner_peace": {"name": "Inner Peace", "icon": "crest_monk+lotus", "tag": "legacy", "tier": 1, "class": "monk", "say": "When nothing has hurt you for {secs} s, you heal {heal} a second.", "v": {"secs": 6.0, "heal": 2}},
	"pressure_points": {"name": "Pressure Points", "icon": "crest_monk+target", "tag": "legacy", "tier": 2, "class": "monk", "say": "Every {n}th spark to hit the same enemy stuns it for {secs} s, and it takes {more}% more damage from everyone for {long} s.", "v": {"n": 7, "secs": 0.8, "more": 20, "long": 4.0}},
	"footwork": {"name": "Footwork", "icon": "crest_adept+boot", "tag": "legacy", "tier": 1, "class": "adept", "say": "{dmg}% more damage to an enemy that is not the last one you hit.", "v": {"dmg": 28}},
	"reflection": {"name": "Reflection", "icon": "crest_adept+mirror", "tag": "legacy", "tier": 2, "class": "adept", "say": "Each blow that hurts you also strikes everything within {r} m, for {times} times what it did to you.", "v": {"r": 4.5, "times": 4}},
	"bad_medicine": {"name": "Bad Medicine", "icon": "crest_plague_doctor+flask", "tag": "legacy", "tier": 1, "class": "plague_doctor", "say": "Whenever you are healed, the nearest enemy within {r} m is poisoned, and takes {times} times what you were healed.", "v": {"r": 12.0, "times": 5}},
	"quarantine": {"name": "Quarantine", "icon": "crest_plague_doctor+lock", "tag": "legacy", "tier": 2, "class": "plague_doctor", "say": "Your poison slows whoever has it, and they do {less}% less damage to you.", "v": {"less": 30}},
	"blueprint": {"name": "Blueprint", "icon": "crest_artificer+turret", "tag": "legacy", "tier": 1, "class": "artificer", "say": "Your big shot also sets down a Sentry Coil for {secs} s, and you may have {n} coil more.", "v": {"secs": 10.0, "n": 1}},
	"master_blaster": {"name": "Master Blaster", "icon": "crest_artificer+burst", "tag": "legacy", "tier": 2, "class": "artificer", "say": "All your blasts reach {wide}% further and do {dmg}% more damage.", "v": {"wide": 25, "dmg": 25}},
	"pickpocket": {"name": "Pickpocket", "icon": "crest_bandit+coin", "tag": "legacy", "tier": 1, "class": "bandit", "say": "The first time you hit an enemy, you steal {mist} Mist from it.", "v": {"mist": 5}},
	"smoke": {"name": "Smoke Bomb", "icon": "crest_bandit+mist", "tag": "legacy", "tier": 2, "class": "bandit", "say": "When a blow leaves you under {below}% health, you vanish for {secs} s. Once every {rest} s.", "v": {"below": 40, "secs": 3.0, "rest": 25.0}},
	"shortcut": {"name": "Shortcut", "icon": "crest_cartographer+boot", "tag": "legacy", "tier": 1, "class": "cartographer", "say": "Every {far} m you walk make your ability and your big shot ready {secs} s sooner.", "v": {"far": 10.0, "secs": 1.0}},
	"known_ground": {"name": "Known Ground", "icon": "crest_cartographer+mountain", "tag": "legacy", "tier": 2, "class": "cartographer", "say": "Stay within {r} m of a place and you learn it: {per}% more damage every second, up to {most}%.", "v": {"r": 5.0, "per": 4, "most": 44}},
	"ebb_flow": {"name": "Ebb and Flow", "icon": "crest_tidecaller+swap", "tag": "legacy", "tier": 1, "class": "tidecaller", "say": "The tide turns every {secs} s: in, and you do {dmg}% more damage; out, and your Mist comes back {times} times as fast.", "v": {"secs": 6.0, "dmg": 35, "times": 3}},
	"sea_shell": {"name": "Sea Shell", "icon": "crest_tidecaller+shell", "tag": "legacy", "tier": 2, "class": "tidecaller", "say": "Every {every} s a shell of water closes round you, and stops {hp} damage.", "v": {"every": 12.0, "hp": 25}},
	"offering": {"name": "Offering", "icon": "crest_ascendant+star", "tag": "legacy", "tier": 1, "class": "ascendant", "say": "Your big shot does {dmg}% more damage, and heals you {heal}.", "v": {"dmg": 45, "heal": 10}},
	"small_god": {"name": "Small God", "icon": "crest_ascendant+sun", "tag": "legacy", "tier": 2, "class": "ascendant", "say": "Every {every} kills you are a god for {secs} s: {dmg}% more damage, and sparks twice the size.", "v": {"every": 25, "secs": 8.0, "dmg": 60}},
	"war_drums": {"name": "War Drums", "icon": "crest_commander+song", "tag": "legacy", "tier": 1, "class": "commander", "say": "For {secs} s out of every {every}, the drums beat and you attack {fast}% faster.", "v": {"secs": 5.0, "every": 10.0, "fast": 32}},
	"reserves": {"name": "Reserves", "icon": "crest_commander+plus", "tag": "legacy", "tier": 2, "class": "commander", "say": "When a blow leaves you under {below}% health, {n} Mist Soldiers come to fight for {secs} s. Once every {rest} s.", "v": {"below": 50, "n": 2, "secs": 15.0, "rest": 40.0}},
}

## Upgrades that change each other when they are on the same body: something neither says.
const SYNERGIES := {
	"steam_burst": {"name": "Steam Burst", "needs": ["ember", "rime"], "say": "Hitting an enemy that is both burning and slowed bursts it with steam: {dmg} damage within {r} m, once every {rest} s for each.", "v": {"dmg": 30.0, "r": 2.5, "rest": 1.5}},
	"napalm": {"name": "Napalm", "needs": ["ember", "burst_cell"], "say": "Bursts set fire to everything they reach, and reach {r} m further.", "v": {"r": 1.0}},
	"plague_fire": {"name": "Plague Fire", "needs": ["venom", "ember"], "say": "An enemy that dies burning and poisoned explodes: {dmg} damage within {r} m.", "v": {"dmg": 40.0, "r": 3.0}},
	"superconductor": {"name": "Superconductor", "needs": ["arc", "rime"], "say": "Lightning leaps with {share}% of the damage, and stuns slowed enemies for {secs} s.", "v": {"share": 55, "secs": 0.5}},
	"hornets": {"name": "Hornet Swarm", "needs": ["fan", "lodestone"], "say": "{more} more sparks every attack, with {share}% of the damage.", "v": {"more": 2, "share": 30}},
	"death_blossom": {"name": "Death Blossom", "needs": ["splitter", "shatter"], "say": "Split sparks shatter too.", "v": {}},
	"planets": {"name": "Planets", "needs": ["satellites", "big_bore"], "say": "Sparks that circle you last twice as long and do twice the damage.", "v": {}},
	"perpetual_saw": {"name": "Unending Arc", "needs": ["boomerang", "needle"], "say": "Sparks pass through everything, and do {dmg}% more on the way back.", "v": {"dmg": 35}},
	"pinball": {"name": "Pinball", "needs": ["ricochet", "snowball"], "say": "{n} more bounces, and each adds {dmg}% damage.", "v": {"n": 3, "dmg": 20}},
	"haunting": {"name": "Haunting", "needs": ["ghost", "lodestone"], "say": "Sparks hunt twice as hard and fly {far}% further.", "v": {"far": 50}},
	"black_hole": {"name": "Black Hole", "needs": ["gravity", "big_bore"], "say": "Knots pull from twice as far, and crush what they catch for {dmg}.", "v": {"dmg": 45.0}},
	"tesla_swarm": {"name": "Tesla Swarm", "needs": ["drone", "arc"], "say": "Your Seekers fire at {share}% of your damage instead of 35%.", "v": {"share": 50}},
	"assembly_line": {"name": "Waking Garden", "needs": ["drone", "scrap_coil"], "say": "A coil sets itself down every {every} kills instead of 20.", "v": {"every": 10}},
	"necromachine": {"name": "Long Vigil", "needs": ["wake", "venom"], "say": "One kill in {every} rises instead of 7, for twice as long.", "v": {"every": 4}},
	"grim_harvest": {"name": "Grim Harvest", "needs": ["reaper", "harvest"], "say": "The Reaper takes anything under {below}% health, and Soul Harvest goes up to {most}%.", "v": {"below": 20, "most": 45}},
	"meteorite": {"name": "Meteorite", "needs": ["thirteenth", "slug"], "say": "The great round comes every {every}th attack.", "v": {"every": 8}},
	"endless_echo": {"name": "Endless Echo", "needs": ["echo", "overclock"], "say": "Echoes sound {n} times instead of once.", "v": {"n": 2}},
	"last_stand": {"name": "Last Stand", "needs": ["adrenal", "glass_lens"], "say": "Under 35% health you also do {dmg}% more damage.", "v": {"dmg": 40}},
	"skyfall": {"name": "Skyfall", "needs": ["static", "arc"], "say": "A full charge calls down lightning where it hits: {dmg} damage within {r} m.", "v": {"dmg": 60.0, "r": 4.0}},
	"acid_rain": {"name": "Acid Rain", "needs": ["venom", "corrode"], "say": "Corrode goes up to {most}%.", "v": {"most": 48}},
	"permafrost": {"name": "Permafrost", "needs": ["deep_freeze", "icebreaker"], "say": "Every {every}rd attack freezes, and frozen enemies take {dmg}% more.", "v": {"every": 3, "dmg": 55}},
	"perfect_rhythm": {"name": "Perfect Rhythm", "needs": ["metronome", "precision"], "say": "With the Metronome at its highest, your chance of double damage is {chance}%.", "v": {"chance": 30}},
	"iron_maiden": {"name": "Iron Maiden", "needs": ["plating", "live_casing"], "say": "Live Ward strikes everything within {r} m, for {dmg}.", "v": {"r": 3.0, "dmg": 30.0}},
	"overdrive": {"name": "Overdrive", "needs": ["recycler", "capacitor"], "say": "Each kill also gives back one Capacitor attack, up to {n}.", "v": {"n": 10}},
	"blood_engine": {"name": "Blood Engine", "needs": ["siphon", "second_heart"], "say": "Mist Siphon heals twice as much.", "v": {}},
	"the_sun": {"name": "The Sun", "needs": ["ember", "big_bore", "satellites"], "say": "While sparks circle you, everything within {r} m of you burns.", "v": {"r": 4.0}},
	"broken_heavens": {"name": "Broken Heavens", "needs": ["satellites", "splitter", "needle"], "say": "Split sparks circle you too.", "v": {}},
	"maelstrom": {"name": "Eye of the Storm", "needs": ["gravity", "arc", "conductor"], "say": "Knots call lightning on everything they hold: {dmg} each.", "v": {"dmg": 35.0}},
	"volcano": {"name": "Volcano", "needs": ["hop", "ember"], "say": "Where sparks skip, the ground burns for {secs} s.", "v": {"secs": 2.0}},
	"minefield": {"name": "Minefield", "needs": ["light_mine", "ricochet"], "say": "Sparks leave a mine at every bounce too, and mines do {dmg}% more damage.", "v": {"dmg": 35}},
	"chain_reaction": {"name": "Chain Reaction", "needs": ["fuse", "burst_cell"], "say": "Slow Fuses do the spark's whole damage, and reach {r} m further.", "v": {"r": 1.2}},
	"choir": {"name": "Choir", "needs": ["stutter", "echo"], "say": "Every attack echoes {n} more time.", "v": {"n": 1}},
	"long_shot": {"name": "Long Shot", "needs": ["far_sight", "long_coil"], "say": "Far Sight does {dmg}% more damage.", "v": {"dmg": 65}},
	"knife_fight": {"name": "Knife Fight", "needs": ["point_blank", "hook"], "say": "Point Blank does {dmg}% more damage, and sparks pull twice as hard.", "v": {"dmg": 60}},
	"overture": {"name": "Overture", "needs": ["opening_note", "precision"], "say": "The first spark on an enemy at full health always does double damage.", "v": {}},
	"high_roller": {"name": "High Roller", "needs": ["dice", "bad_penny"], "say": "The Loaded Die never rolls under {least}%.", "v": {"least": 110}},
	"grand_finale": {"name": "Grand Finale", "needs": ["firework", "shatter"], "say": "Fireworks throw {n} sparks, and come one attack in {every}.", "v": {"n": 16, "every": 6}},
	"chameleon": {"name": "Chameleon", "needs": ["prism", "jack"], "say": "The Fickle Prism makes up its mind: every spark carries two elements.", "v": {}},
	"inferno": {"name": "Inferno", "needs": ["flare", "pyre"], "say": "Flares do {dmg} damage within {r} m.", "v": {"dmg": 34.0, "r": 3.2}},
	"dragon_heart": {"name": "Dragon Heart", "needs": ["dragon_breath", "forge_heat"], "say": "Dragon's Breath comes every {every}rd attack.", "v": {"every": 3}},
	"trailblazer": {"name": "Trailblazer", "needs": ["hot_soles", "spring_heels"], "say": "The fire behind you lasts {secs} s, and you do {dmg}% more damage while you move.", "v": {"secs": 5.0, "dmg": 20}},
	"blizzard": {"name": "Blizzard", "needs": ["winter", "snow_globe"], "say": "Winter's Breath comes every {every} s and reaches {r} m.", "v": {"every": 2.0, "r": 9.0}},
	"diamond_dust": {"name": "Diamond Dust", "needs": ["brittle", "shatter"], "say": "{n} splinters break off instead of 2.", "v": {"n": 5}},
	"absolute_zero": {"name": "Absolute Zero", "needs": ["numb", "deep_freeze"], "say": "Everything you freeze stays frozen {secs} s longer.", "v": {"secs": 1.0}},
	"thunderball": {"name": "Thunderball", "needs": ["ball_lightning", "big_bore"], "say": "Ball Lightning strikes everything within {r} m, for {dmg}.", "v": {"r": 6.5, "dmg": 18.0}},
	"storm_front": {"name": "Storm Front", "needs": ["late_thunder", "conductor"], "say": "Late Thunder strikes everything within {r} m of its mark.", "v": {"r": 3.0}},
	"meteor_heel": {"name": "Meteor Heel", "needs": ["thunder_boots", "slug"], "say": "Your landings do {dmg} damage within {r} m.", "v": {"dmg": 60.0, "r": 6.0}},
	"live_wire": {"name": "Live Wire", "needs": ["short_circuit", "live_casing"], "say": "Live Ward stuns for {secs} s.", "v": {"secs": 1.6}},
	"pandemic": {"name": "Pandemic", "needs": ["contagion", "virulence"], "say": "Contagion reaches {r} m.", "v": {"r": 9.0}},
	"fairy_ring": {"name": "Fairy Ring", "needs": ["spores", "splitter"], "say": "{n} spores fly out instead of 2.", "v": {"n": 4}},
	"blood_garden": {"name": "Blood Garden", "needs": ["leech", "siphon"], "say": "Leech Bloom heals you {heal}.", "v": {"heal": 9}},
	"wormhole": {"name": "Wormhole", "needs": ["trapdoor", "boomerang"], "say": "Sparks can come out of the Trapdoor {n} times.", "v": {"n": 3}},
	"midnight": {"name": "Midnight", "needs": ["doom", "harvest"], "say": "The Doom Clock takes {share}%.", "v": {"share": 50}},
	"full_moon": {"name": "Full Moon", "needs": ["soul_jar", "wisps"], "say": "The jar and the lantern hold {n} each.", "v": {"n": 16}},
	"time_thief": {"name": "Time Thief", "needs": ["stolen_second", "recycler"], "say": "Time stops every {every}th kill.", "v": {"every": 7}},
	"air_raid": {"name": "Air Raid", "needs": ["bombardier", "drone"], "say": "The Bombardier drops a bomb every {every} s.", "v": {"every": 1.8}},
	"nursery": {"name": "Nursery", "needs": ["mender", "second_heart"], "say": "The Mender Moth heals you {heal} each time.", "v": {"heal": 9}},
	"fortress": {"name": "Walking Fortress", "needs": ["guardian", "plating"], "say": "The Guardian Disc is ready every {rest} s.", "v": {"rest": 5.0}},
	"clockwork": {"name": "Clockwork Garden", "needs": ["mines", "scrap_coil"], "say": "You drop a mine every {every} s.", "v": {"every": 2.5}},
	"grand_design": {"name": "Grand Design", "needs": ["master_key", "saw_halo"], "say": "{n} more blades circle you.", "v": {"n": 2}},
	"blade_dance": {"name": "Blade Dance", "needs": ["loose_blade", "overclock"], "say": "You throw a blade every {every}nd attack.", "v": {"every": 2}},
	"berserk": {"name": "Berserk", "needs": ["red_mist", "adrenal"], "say": "Red Mist goes up to {most}%, and never fades.", "v": {"most": 70}},
	"drumroll": {"name": "Drumroll", "needs": ["short_count", "metronome"], "say": "The Metronome goes up to {most}%.", "v": {"most": 60}},
	"serenity": {"name": "Serenity", "needs": ["full_heart", "siphon"], "say": "Full Heart counts from {above}% health up.", "v": {"above": 70}},
	"old_money": {"name": "Old Money", "needs": ["compound", "harvest"], "say": "Compound Interest pays {per}% for each.", "v": {"per": 3}},
	"vampire": {"name": "Vampire", "needs": ["red_thirst", "point_blank"], "say": "Red Thirst heals you {heal}.", "v": {"heal": 7}},
	"devils_deal": {"name": "Devil's Deal", "needs": ["pact", "cracked_core"], "say": "Blows no longer jam your weapon.", "v": {}},
	"death_wish": {"name": "Death Wish", "needs": ["open_wound", "adrenal"], "say": "Under 35% health, blows do {less}% less damage to you.", "v": {"less": 40}},
	"endless_feast": {"name": "Endless Feast", "needs": ["hungry", "red_thirst"], "say": "The Hungry Rune no longer feeds on you.", "v": {}},
	"blind_seer": {"name": "Blind Seer", "needs": ["blindfold", "lodestone"], "say": "Sparks bend toward enemies three times as hard.", "v": {}},
	"horsemen": {"name": "Three Horsemen", "needs": ["ember", "rime", "venom"], "say": "An enemy that is burning, slowed and poisoned at once takes {dmg}% more damage.", "v": {"dmg": 35}},
	# (Where Mist comes from: every family has its own way to it, DEC-064.)
	"deep_well": {"name": "Deep Well", "needs": ["siphon", "spare_fuse"], "say": "Mist Siphon also gives back {mist} Mist each time.", "v": {"mist": 12}},
	"clean_through": {"name": "Clean Through", "needs": ["needle", "overclock"], "say": "An attack that hits {n} enemies gives back the Mist it drew.", "v": {"n": 3}},
	"boiler": {"name": "Boiler", "needs": ["ember", "mist_cell"], "say": "Your Mist comes back {per}% faster for every enemy you have burning, up to {most}%.", "v": {"per": 15, "most": 90}},
	"morning_fog": {"name": "Morning Fog", "needs": ["winter", "rime"], "say": "Winter's Breath gives back {mist} Mist for every enemy it reaches, up to {most}.", "v": {"mist": 3, "most": 18}},
	"dynamo": {"name": "Dynamo", "needs": ["static", "capacitor"], "say": "After {secs} s without attacking, your Mist comes back {times} times as fast.", "v": {"secs": 1.0, "times": 3}},
	"rich_soil": {"name": "Rich Soil", "needs": ["venom", "leech"], "say": "A poisoned enemy that dies gives back {mist} Mist.", "v": {"mist": 8}},
	"soul_tide": {"name": "Soul Tide", "needs": ["harvest", "recycler"], "say": "Each kill gives back {mist} Mist.", "v": {"mist": 6}},
	"water_carriers": {"name": "Water Carriers", "needs": ["drone", "mist_cell"], "say": "Every Seeker brings you {mist} Mist a second.", "v": {"mist": 1}},
	"windmill": {"name": "Windmill", "needs": ["spring_heels", "mist_cell"], "say": "Your Mist comes back {fast}% faster while you move.", "v": {"fast": 50}},
	"bitter_cup": {"name": "Bitter Cup", "needs": ["open_wound", "siphon"], "say": "Each blow that hurts you gives back {mist} Mist.", "v": {"mist": 15}},
	"machine_god": {"name": "Queen's Court", "needs": ["drone", "twin_drones", "master_key"], "say": "Your Seekers fire twice as fast.", "v": {}},
	# --- With a weapon, what it became, an ability or a playstyle as one of the parts (DEC-075). `over`: the piece whose
	# numbers these take the place of (MagitechRig.v), when that is all it does.
	"high_noon": {"name": "High Noon", "needs": ["spark_pistol", "metronome"], "say": "With the Metronome at its highest, every attack is fired twice, the second time at {share}% of its damage.", "v": {"share": 35}},
	"earthquake": {"name": "Earthquake", "needs": ["thunder_gauntlet", "thunder_boots"], "say": "Every {every}th punch shakes the ground as your landings do.", "v": {"every": 5}},
	"drawn_thunder": {"name": "Drawn Thunder", "needs": ["coil_lance", "static"], "say": "Static Charge builds up {per}% every second.", "over": "static", "v": {"per": 70}},
	"brass_band": {"name": "Brass Band", "needs": ["scatter_horn", "chord"], "say": "Chords do {share}% of the sparks' damage, and reach {r} m.", "over": "chord", "v": {"share": 85, "r": 4.0}},
	"juggler": {"name": "Juggler", "needs": ["disc_thrower", "overclock"], "say": "Each disc that comes back to your hand makes your next attack do {dmg}% more damage.", "v": {"dmg": 25}},
	"magnifier": {"name": "Magnifying Glass", "needs": ["burning_lens", "pyre"], "say": "Pyre does {dmg}% more damage.", "over": "pyre", "v": {"dmg": 45}},
	"supernova": {"name": "Supernova", "needs": ["star_mortar", "big_bore"], "say": "Stars burst {more} m further.", "v": {"more": 1.4}},
	"fizz": {"name": "Fizz", "needs": ["mist_pipe", "burst_cell"], "say": "Whatever the burst of a bubble reaches is pulled together, and slowed for {secs} s.", "v": {"secs": 2.0}},
	"power_chord": {"name": "Power Chord", "needs": ["storm_harp", "conductor"], "say": "With nobody else in reach, your lightning leaps back to the enemy it came from.", "v": {}},
	"gatling": {"name": "Gatling", "needs": ["twin_sparks", "forge_heat"], "say": "Forge Heat makes you attack {most}% faster.", "over": "forge_heat", "v": {"most": 70}},
	"deep_breath": {"name": "One Shot", "needs": ["star_rifle", "held_breath"], "say": "Held Breath does {dmg}% more damage.", "over": "held_breath", "v": {"dmg": 65}},
	"mountain_mover": {"name": "Mountain Mover", "needs": ["titan_fist", "slug"], "say": "The Titan Fist stuns for {secs} s.", "over": "titan_fist", "v": {"secs": 0.9}},
	"healing_hands": {"name": "Healing Hands", "needs": ["hundred_hands", "siphon"], "say": "Each attack of the Hundred Hands that hits heals you {heal}.", "over": "hundred_hands", "v": {"heal": 3}},
	"star_piercer": {"name": "Star Piercer", "needs": ["skybreaker", "needle"], "say": "Skybreaker does {per}% more for each enemy it has been through.", "over": "skybreaker", "v": {"per": 45}},
	"coffin_nail": {"name": "Coffin Nail", "needs": ["star_nail", "rod"], "say": "The Star Nail holds for {secs} s.", "over": "star_nail", "v": {"secs": 2.0}},
	"two_heads": {"name": "Two Heads", "needs": ["dragon_horn", "dragon_breath"], "say": "Dragon's Breath does {dmg} damage and reaches {r} m.", "over": "dragon_breath", "v": {"dmg": 65.0, "r": 9.0}},
	"long_roll": {"name": "Drum Major", "needs": ["long_horn", "snowball"], "say": "Rolling Charge goes up to {most}%.", "over": "snowball", "v": {"most": 100}},
	"knife_thrower": {"name": "Knife Thrower", "needs": ["twin_discs", "loose_blade"], "say": "You throw {n} loose blades at a time.", "v": {"n": 3}},
	"tidal_moon": {"name": "Tidal Moon", "needs": ["moon_disc", "gravity"], "say": "While the Moon Disc hangs, it draws in everything within {r} m.", "v": {"r": 4.5}},
	"rainbow": {"name": "Rainbow", "needs": ["prism_lens", "prism"], "say": "Every spark carries {n} elements.", "v": {"n": 3}},
	"solar_flare": {"name": "Solar Flare", "needs": ["sun_glass", "kindling"], "say": "Sun Glass goes up to {most}%.", "over": "sun_glass", "v": {"most": 170}},
	"star_festival": {"name": "Star Festival", "needs": ["cluster_mortar", "firework"], "say": "{n} small stars burst round each great one.", "over": "cluster_mortar", "v": {"n": 9}},
	"comet_tail": {"name": "Comet's Tail", "needs": ["comet", "scorch"], "say": "Every star leaves the ground burning where it bursts.", "v": {}},
	"beehive": {"name": "Beehive", "needs": ["swarm_pipe", "spores"], "say": "{more} more bubbles every attack, with {share}% of the damage.", "v": {"more": 2, "share": 60}},
	"ice_bubble": {"name": "Winter Bubble", "needs": ["great_pipe", "winter"], "say": "The Great Pipe's bubble freezes everything it bursts on for {secs} s.", "v": {"secs": 1.0}},
	"symphony": {"name": "Symphony", "needs": ["grand_harp", "late_thunder"], "say": "Late Thunder strikes for {share}% of the damage.", "over": "late_thunder", "v": {"share": 55}},
	"battle_hymn": {"name": "Battle Hymn", "needs": ["war_harp", "chord"], "say": "Chords also heal you {heal}.", "v": {"heal": 2}},
	"big_bang": {"name": "Big Bang", "needs": ["discharge", "shatter"], "say": "Discharge throws {n} sparks.", "over": "discharge", "v": {"n": 22}},
	"slip_away": {"name": "Slip Away", "needs": ["relay", "afterburner"], "say": "The Blink Relay is ready {less}% sooner.", "v": {"less": 40}},
	"meltdown": {"name": "Meltdown", "needs": ["overload", "adrenal"], "say": "Overload lasts {secs} s.", "over": "overload", "v": {"secs": 9.0}},
	"arsenal": {"name": "Arsenal", "needs": ["coil", "master_key"], "say": "You may have {most} coils at once.", "over": "coil", "v": {"most": 4}},
	"singularity": {"name": "Singularity", "needs": ["well", "gravity"], "say": "The Magnet Well reaches {r} m, and its burst does {dmg} damage.", "over": "well", "v": {"r": 8.0, "dmg": 120.0}},
	"unbroken": {"name": "Unbroken", "needs": ["aegis", "kickback"], "say": "The Aegis Field lasts {secs} s.", "over": "aegis", "v": {"secs": 4.5}},
	"yesterday": {"name": "Yesterday", "needs": ["rewind", "stolen_second"], "say": "Going back freezes everything within {r} m of where you arrive for {secs} s.", "v": {"r": 7.0, "secs": 2.0}},
	"shooting_season": {"name": "Shooting Season", "needs": ["star_rain", "long_coil"], "say": "{n} stars come down.", "over": "star_rain", "v": {"n": 13}},
	"double_or_nothing": {"name": "Double or Nothing", "needs": ["die", "dice"], "say": "The Die fits {n} upgrades in place of the one it takes.", "v": {"n": 2}},
	"surgeon": {"name": "Surgeon", "needs": ["steady", "precision"], "say": "Your chance of double damage is {chance}%.", "v": {"chance": 28}},
	"house_of_glass": {"name": "House of Glass", "needs": ["glass", "glass_lens"], "say": "{dmg}% more damage.", "v": {"dmg": 30}},
	"never_still": {"name": "Never Still", "needs": ["motion", "spring_heels"], "say": "Standing still no longer winds you down.", "v": {}},
	"long_shift": {"name": "Long Shift", "needs": ["overseer", "overclock"], "say": "Your Seekers fire {fast}% faster.", "v": {"fast": 50}},
	"open_vein": {"name": "Open Vein", "needs": ["blood", "red_thirst"], "say": "Your attacks no longer cost you health.", "v": {}},
	"chaos_theory": {"name": "Chaos Theory", "needs": ["wild", "jack"], "say": "Every level fits {n} upgrades.", "over": "wild", "v": {"n": 3}},
	"well_read": {"name": "Well Read", "needs": ["tinker", "unread"], "say": "Unread Pages gives {per}% for each.", "over": "unread", "v": {"per": 3}},
	"live_current": {"name": "Live Current", "needs": ["conduit", "capacitor"], "say": "The Capacitor charges {n} attacks.", "over": "capacitor", "v": {"n": 10}},
	"signed_in_blood": {"name": "Signed in Blood", "needs": ["hexed", "pact"], "say": "{more} more spark every attack, with {share}% of the damage.", "v": {"more": 1, "share": 60}},
	# --- Between the newer upgrades
	"unshaken": {"name": "Unshaken", "needs": ["second_try", "metronome"], "say": "A miss no longer starts the Metronome over.", "v": {}},
	"harmony": {"name": "Harmony", "needs": ["chord", "fork"], "say": "Every chord gives back {mist} Mist.", "v": {"mist": 5}},
	"patience": {"name": "Hunter's Patience", "needs": ["held_breath", "far_sight"], "say": "Held Breath is ready after {secs} s.", "over": "held_breath", "v": {"secs": 0.3}},
	"flood": {"name": "Flood", "needs": ["overflow", "slug"], "say": "What a killing spark had to spare goes on to {n} enemies.", "v": {"n": 3}},
	"engine_room": {"name": "Engine Room", "needs": ["crank", "stutter"], "say": "The Crankshaft gives {per}% for each spark, up to {most}%.", "over": "crank", "v": {"per": 9, "most": 45}},
	"one_voice": {"name": "One Voice", "needs": ["unison", "fan"], "say": "Unison does {share}% of the sparks' damage.", "over": "unison", "v": {"share": 90}},
	"virtuoso": {"name": "Virtuoso", "needs": ["scales", "overclock"], "say": "The Rising Scale climbs {per}% at a time.", "over": "scales", "v": {"per": 9}},
	"phoenix_nest": {"name": "Phoenix Nest", "needs": ["ashes", "ember"], "say": "Ashes heals you {heal}.", "over": "ashes", "v": {"heal": 3}},
	"flashover": {"name": "Flashover", "needs": ["backdraft", "burst_cell"], "say": "Backdraft does {dmg} damage within {r} m.", "over": "backdraft", "v": {"dmg": 75.0, "r": 4.2}},
	"long_night": {"name": "Long Night", "needs": ["slow_burn", "harvest"], "say": "Slow Burn gives {per}% for every minute, up to {most}%.", "over": "slow_burn", "v": {"per": 5, "most": 65}},
	"walking_fire": {"name": "Walking Fire", "needs": ["fire_ring", "hot_soles"], "say": "The Ring of Fire burns for {secs} s.", "over": "fire_ring", "v": {"secs": 9.0}},
	"frozen_rain": {"name": "Frozen Rain", "needs": ["icicles", "splitter"], "say": "An icicle forms every {every} s.", "over": "icicles", "v": {"every": 0.7}},
	"glacier": {"name": "Glacier", "needs": ["frost_armour", "plating"], "say": "Rime Armour takes {less}% off the blow.", "over": "frost_armour", "v": {"less": 90}},
	"broken_mirror": {"name": "Broken Mirror", "needs": ["shatter_point", "deep_freeze"], "say": "The first spark to hit a frozen enemy does {times} times its damage.", "over": "shatter_point", "v": {"times": 5}},
	"first_snow": {"name": "First Snow", "needs": ["cold_feet", "winter"], "say": "Cold Feet goes up to {most}%.", "over": "cold_feet", "v": {"most": 50}},
	"magnetar": {"name": "Magnetar", "needs": ["magnetised", "arc"], "say": "Whatever your lightning drags takes {dmg} damage.", "v": {"dmg": 12.0}},
	"storm_rider": {"name": "Storm Rider", "needs": ["kite", "thunder_boots"], "say": "Kite does {dmg}% more damage, for {secs} s after you land.", "over": "kite", "v": {"dmg": 60, "secs": 3.0}},
	"power_station": {"name": "Power Station", "needs": ["battery", "static"], "say": "The Battery is full after {n} attacks.", "over": "battery", "v": {"n": 4}},
	"cloudburst": {"name": "Cloudburst", "needs": ["cloud", "conductor"], "say": "The Pet Cloud strikes everything within {r} m of its mark.", "v": {"r": 3.0}},
	"enchanted_wood": {"name": "Enchanted Wood", "needs": ["toadstools", "spores"], "say": "{n} toadstools grow at a time.", "v": {"n": 2}},
	"vaccine": {"name": "Vaccine", "needs": ["antidote", "virulence"], "say": "The Antidote heals up to {most}.", "over": "antidote", "v": {"most": 14}},
	"dissolution": {"name": "Dissolution", "needs": ["slow_poison", "corrode"], "say": "Slow Poison takes only {secs} s.", "over": "slow_poison", "v": {"secs": 2.0}},
	"new_host": {"name": "New Host", "needs": ["parasite", "contagion"], "say": "What the Parasite gives you lasts {secs} s.", "over": "parasite", "v": {"secs": 25.0}},
	"high_tide": {"name": "High Water", "needs": ["brim", "mist_cell"], "say": "Brimming counts from {above}% of your Mist.", "over": "brim", "v": {"above": 30}},
	"fumes_run": {"name": "Running on Fumes", "needs": ["dregs", "overdraft"], "say": "Dregs goes up to {most}%.", "over": "dregs", "v": {"most": 80}},
	"half_full": {"name": "Half Full", "needs": ["brim", "dregs"], "say": "{dmg}% more damage, however much Mist you have.", "v": {"dmg": 25}},
	"debt_forgiven": {"name": "Debt Forgiven", "needs": ["borrowed", "recycler"], "say": "Each kill strikes {off} off what you owe.", "over": "borrowed", "v": {"off": 25}},
	"hall_of_echoes": {"name": "Hall of Echoes", "needs": ["second_bell", "echo"], "say": "The Shadow Twin does {share}% of the damage.", "over": "second_bell", "v": {"share": 110}},
	"night_shift": {"name": "Night Shift", "needs": ["foreman", "drone"], "say": "Your Seekers all fire every {every}nd attack.", "over": "foreman", "v": {"every": 2}},
	"never_ending": {"name": "Never-Ending Road", "needs": ["wound_spring", "spring_heels"], "say": "The spring is wound every {far} m.", "over": "wound_spring", "v": {"far": 18.0}},
	"grandfather": {"name": "Grandfather Clock", "needs": ["cuckoo", "short_count"], "say": "The cuckoo calls every {every} s.", "over": "cuckoo", "v": {"every": 5.0}},
	"jackpot": {"name": "Jackpot", "needs": ["reels", "lucky"], "say": "Each turn of the reels wins you {n} things.", "v": {"n": 2}},
	"toy_box": {"name": "Toy Box", "needs": ["tin_guard", "scrap_coil"], "say": "A Mist Soldier comes every {every} s.", "over": "tin_guard", "v": {"every": 13.0}},
	"vendetta": {"name": "Vendetta", "needs": ["grudge", "red_mist"], "say": "Grudge does {dmg}% more damage.", "over": "grudge", "v": {"dmg": 100}},
	"whole_library": {"name": "The Whole Library", "needs": ["unread", "compound"], "say": "Compound Interest pays {per}% for each.", "over": "compound", "v": {"per": 3.5}},
	"immovable": {"name": "Immovable", "needs": ["stubborn", "second_heart"], "say": "No blow can take more than {most}% of your full health.", "over": "stubborn", "v": {"most": 11}},
	"one_thing_well": {"name": "One Thing Well", "needs": ["purist", "full_heart"], "say": "Purist does {dmg}% more damage.", "over": "purist", "v": {"dmg": 60}},
	"motley": {"name": "Motley", "needs": ["odd", "jack"], "say": "Odd One Out gives {per}% for each family.", "over": "odd", "v": {"per": 13}},
	"masquerade": {"name": "Masquerade", "needs": ["wild_card", "jack"], "say": "{n} upgrades of one family attune you instead of 4.", "v": {"n": 3}},
	"eternal_flame": {"name": "Eternal Flame", "needs": ["candle", "mist_cell"], "say": "The Candle no longer costs you Mist.", "v": {}},
	"steady_table": {"name": "Steady Table", "needs": ["house_of_cards", "plating"], "say": "A blow knocks down only half of the House of Cards.", "v": {}},
	"silent_order": {"name": "Silent Order", "needs": ["vow", "held_breath"], "say": "The Vow gives {dmg}% more damage.", "over": "vow", "v": {"dmg": 45}},
	# --- Between what the classes give
	"veteran": {"name": "Veteran", "needs": ["riposte", "hold_the_line"], "say": "Riposte does {dmg}% more damage.", "over": "riposte", "v": {"dmg": 230}},
	"regiment": {"name": "Regiment", "needs": ["shoulder", "drone"], "say": "Shoulder to Shoulder goes up to {most}%.", "over": "shoulder", "v": {"most": 90}},
	"royal_archers": {"name": "Royal Archers", "needs": ["arrow_rain", "fletching"], "say": "Arrows of the Wood looses {n} arrows.", "over": "arrow_rain", "v": {"n": 7}},
	"poacher": {"name": "Poacher", "needs": ["snares", "mines"], "say": "Your snares also do {dmg} damage.", "v": {"dmg": 55.0}},
	"battering_ram": {"name": "Battering Ram", "needs": ["juggernaut", "shield_wall"], "say": "Juggernaut does {dmg} damage.", "over": "juggernaut", "v": {"dmg": 80.0}},
	"anvil": {"name": "Anvil", "needs": ["hammer_blow", "slug"], "say": "The Hammer Blow comes every {every}rd attack.", "over": "hammer_blow", "v": {"every": 3}},
	"full_gallop": {"name": "Full Gallop", "needs": ["cavalry_charge", "spurs"], "say": "A Cavalry Charge takes only {far} m of running.", "over": "cavalry_charge", "v": {"far": 4.0}},
	"wild_hunt": {"name": "The Wild Hunt", "needs": ["phantom", "cavalry_charge"], "say": "{n} Phantom Riders charge.", "over": "phantom", "v": {"n": 6}},
	"archmage": {"name": "Archmage", "needs": ["quick_study", "spellbook"], "say": "Quick Study has a {chance}% chance.", "over": "quick_study", "v": {"chance": 50}},
	"will_o_wisp": {"name": "Will-o'-the-Wisp", "needs": ["overbrim", "wisps"], "say": "The wisps of your Wisp Lantern do {dmg} damage.", "over": "wisps", "v": {"dmg": 40.0}},
	"undying": {"name": "Undying", "needs": ["not_done", "last_light"], "say": "Not Done Yet is ready again after {rest} s.", "over": "not_done", "v": {"rest": 40.0}},
	"restless_dead": {"name": "Restless Dead", "needs": ["vengeful", "soul_jar"], "say": "{n} Vengeful Spirits come out.", "over": "vengeful", "v": {"n": 6}},
	"five_fingers": {"name": "Five Fingers", "needs": ["pressure_points", "open_palm"], "say": "Pressure Points needs {n} sparks.", "over": "pressure_points", "v": {"n": 4}},
	"nirvana": {"name": "Nirvana", "needs": ["inner_peace", "full_heart"], "say": "Inner Peace comes after {secs} s.", "over": "inner_peace", "v": {"secs": 3.0}},
	"sword_saint": {"name": "Sword Saint", "needs": ["footwork", "three_stances"], "say": "Footwork does {dmg}% more damage.", "over": "footwork", "v": {"dmg": 55}},
	"house_of_mirrors": {"name": "House of Mirrors", "needs": ["reflection", "live_casing"], "say": "Reflection gives back {times} times the blow.", "over": "reflection", "v": {"times": 8}},
	"plague_city": {"name": "Plague City", "needs": ["quarantine", "miasma"], "say": "Quarantine takes off {less}%.", "over": "quarantine", "v": {"less": 55}},
	"malpractice": {"name": "Malpractice", "needs": ["bad_medicine", "mender"], "say": "Bad Medicine does {times} times what you were healed.", "over": "bad_medicine", "v": {"times": 11}},
	"demolition": {"name": "Demolition", "needs": ["master_blaster", "powder_charge"], "say": "Your blasts reach {wide}% further and do {dmg}% more damage.", "over": "master_blaster", "v": {"wide": 45, "dmg": 45}},
	"foundry": {"name": "Foundry", "needs": ["blueprint", "scrap_coil"], "say": "Your big shot's coil stands for {secs} s.", "over": "blueprint", "v": {"secs": 24.0}},
	"vanishing_act": {"name": "Vanishing Act", "needs": ["smoke", "in_the_back"], "say": "The Smoke Bomb hides you for {secs} s.", "over": "smoke", "v": {"secs": 6.0}},
	"light_fingers": {"name": "Light Fingers", "needs": ["pickpocket", "siphon"], "say": "You steal {mist} Mist at a time.", "over": "pickpocket", "v": {"mist": 11}},
	"home_ground": {"name": "Home Ground", "needs": ["known_ground", "marked_map"], "say": "Known Ground goes up to {most}%.", "over": "known_ground", "v": {"most": 80}},
	"old_roads": {"name": "Old Roads", "needs": ["shortcut", "spring_heels"], "say": "Shortcut counts every {far} m.", "over": "shortcut", "v": {"far": 5.0}},
	"spring_tide": {"name": "Spring Tide", "needs": ["ebb_flow", "rising_tide"], "say": "With the tide in, you do {dmg}% more damage.", "over": "ebb_flow", "v": {"dmg": 70}},
	"nautilus": {"name": "Nautilus", "needs": ["sea_shell", "plating"], "say": "The Sea Shell stops {hp} damage.", "over": "sea_shell", "v": {"hp": 50}},
	"titanomachy": {"name": "Titanomachy", "needs": ["small_god", "ruin"], "say": "You are a god every {every} kills.", "over": "small_god", "v": {"every": 14}},
	"twin_altars": {"name": "Twin Altars", "needs": ["offering", "second_bell"], "say": "Offering does {dmg}% more damage.", "over": "offering", "v": {"dmg": 95}},
	"grand_battery": {"name": "Grand Battery", "needs": ["covering_fire", "war_drums"], "say": "Covering Fire calls down {n} shells.", "over": "covering_fire", "v": {"n": 7}},
	"levy": {"name": "Levy", "needs": ["reserves", "wake"], "say": "{n} Mist Soldiers come from your Reserves.", "over": "reserves", "v": {"n": 4}},
}

## What a machine becomes with ATTUNE upgrades of one family on it, whichever they are.
const FORMS := {
	"form_shape": {"name": "Kaleidoscope", "tag": "shape", "say": "{more} more spark every attack, with {share}% of the damage.", "v": {"more": 1, "share": 35}},
	"form_fire": {"name": "Living Flame", "tag": "fire", "say": "Everything within {r} m of you catches fire.", "v": {"r": 3.5}},
	"form_frost": {"name": "Heart of Winter", "tag": "frost", "say": "Enemies you have slowed or frozen do {less}% less damage to you.", "v": {"less": 40}},
	"form_storm": {"name": "Thunderhead", "tag": "storm", "say": "Every {every} s, lightning strikes the nearest enemy within {r} m for {dmg}.", "v": {"every": 3.0, "r": 14.0, "dmg": 40.0}},
	"form_rust": {"name": "Plaguebearer", "tag": "rust", "say": "{dmg}% more damage to poisoned enemies.", "v": {"dmg": 25}},
	"form_mist": {"name": "Between Worlds", "tag": "mist", "say": "Using your ability makes you untouchable for {secs} s, and each kill gives back {mist} Mist.", "v": {"secs": 1.5, "mist": 4}},
	"form_machine": {"name": "Hive Mind", "tag": "machine", "say": "{n} more Seekers.", "v": {"n": 2}},
	"form_body": {"name": "Titan", "tag": "body", "say": "{hp} more health, and {less}% less damage taken.", "v": {"hp": 40, "less": 15}},
	"form_curse": {"name": "Beloved of the Dark", "tag": "curse", "say": "{per}% more damage for every cursed upgrade fitted.", "v": {"per": 7}},
	"form_legacy": {"name": "Every Road Walked", "tag": "legacy", "say": "{all}% more damage, {all}% faster attacks and {all}% less damage taken.", "v": {"all": 10}},
}

## What has to be done, once, playing as a Magitechian. `gives`: what it opens. Every place has one, with an upgrade of
## its own (DEC-068; test_game goes through them all). `as`: only for who played that part, whatever their class.
const FEATS := {
	"win_village": {"name": "Home Fires", "say": "Reach the dawn in The Village.", "map": "village"},
	"win_fort": {"name": "The Long Watch", "say": "Hold The Fort until dawn.", "map": "fort"},
	"win_mists": {"name": "Moonstruck", "say": "Survive The Mists until dawn.", "map": "mists"},
	"win_mesenlla": {"name": "Giant Steps", "say": "Win a match in the Valleys of Mesenlla.", "map": "mesenlla"},
	"win_bastion": {"name": "Event Horizon", "say": "Win a match in Mist Bastion.", "map": "bastion"},
	"win_vael": {"name": "Drowned Voices", "say": "Win a match in Port Vael.", "map": "vael"},
	"win_fontanova": {"name": "From the Ashes", "say": "Win a match on Fontanova.", "map": "fontanova"},
	"win_thalys": {"name": "Eyes in the Sky", "say": "Win a match on Thalys.", "map": "thalys"},
	"win_selvaria": {"name": "Rot and Root", "say": "Win a match on Selvaria.", "map": "selvaria"},
	"win_campanara": {"name": "Every Bell", "say": "Win a match in Campanara.", "map": "campanara"},
	"win_astravale": {"name": "Starfallen", "say": "Take Astravale.", "map": "astravale"},
	"win_gelmar": {"name": "Cold Welcome", "say": "Hold Gelmar until dawn.", "map": "gelmar"},
	"win_alhora": {"name": "High Time", "say": "Win a match in Alhora.", "map": "alhora"},
	"win_rodamon": {"name": "Free Range", "say": "Hold Rodamón until dawn.", "map": "rodamon"},
	"win_endins": {"name": "Lights Out", "say": "Take Endins.", "map": "endins"},
	"win_tornada": {"name": "Home Again", "say": "Win a battle for Tornada.", "map": "tornada"},
	"win_tornada_free": {"name": "Every Street", "say": "Win on Tornada with all six districts yours, whatever your class.", "map": "tornada", "as": "liberator"},
	"win_titella": {"name": "Cut Loose", "say": "Win on Titella against the Puppeteer.", "map": "titella"},
	"win_puppeteer": {"name": "Final Bow", "say": "Win on Titella as the Puppeteer, whatever your class.", "map": "titella", "as": "puppeteer"},
	"kills": {"name": "Gravedigger", "say": "Kill {goal} enemies.", "goal": 1000},
	"bosses": {"name": "Giant Killer", "say": "Kill {goal} bosses or minibosses.", "goal": 15},
	"synergies": {"name": "Eureka", "say": "Discover {goal} synergies.", "goal": 8},
	"mastermind": {"name": "Mastermind", "say": "Discover {goal} synergies.", "goal": 20},
	"polymath": {"name": "Polymath", "say": "Discover {goal} synergies.", "goal": 45},
	"attune": {"name": "In Tune", "say": "Reach an attunement: {n} upgrades of one family in the same match.", "goal": 1, "v": {"n": ATTUNE}},
	"attune_all": {"name": "Every Voice", "say": "Reach {goal} different attunements.", "goal": 9},
	"big_night": {"name": "Tidal Wave", "say": "Kill {goal} enemies in one match.", "goal": 150},
	"collector": {"name": "Collector", "say": "Own {goal} upgrades.", "goal": 60},
	"cursed": {"name": "Worth It", "say": "Win a match with {goal} cursed upgrades fitted.", "goal": 3},
}

const START_FRAMES := ["spark_pistol", "thunder_gauntlet"]
const START_CORES := ["discharge", "relay"]
const START_STYLES := ["steady", "glass"]
const FEAT_KITS := {"wild": "synergies", "aegis": "win_fort", "burning_lens": "win_village", "blood": "mastermind", "tinker": "polymath", "die": "attune_all", "hexed": "cursed"}
## The upgrades everyone begins with: enough for a first deck, and a synergy or two to find in it.
const START_CARDS := ["fork", "needle", "ricochet", "snowball", "sidewinder", "overclock", "long_coil", "backfire", "ember", "rime", "arc", "venom", "siphon",
	"plating", "second_heart", "spring_heels", "spare_fuse", "burst_cell", "drone"]
const START_DECK := ["fork", "needle", "ricochet", "snowball", "overclock", "backfire", "ember", "rime", "arc", "venom", "siphon", "second_heart", "spring_heels", "spare_fuse", "burst_cell", "drone"]


## A sum of so much more, with what is past the mark counted half.
static func eased(sum: float, past: int) -> float:
	var mark := past * 0.01
	return sum if sum <= mark else mark + (sum - mark) * 0.5


## What is left of the Magitechian's damage against this enemy. (World.damage_zombie, and what goes on burning or
## poisoning, ask it: nothing else has to.)
static func against(z: Zombie) -> float:
	return 1.0 - (BOSS_LESS if z.is_boss() else MINIBOSS_LESS if z.is_miniboss() else 0) * 0.01


static func is_kit(id: String) -> bool:
	return FRAMES.has(id) or CORES.has(id) or STYLES.has(id)


static func thing(id: String) -> Dictionary:
	for shelf: Dictionary in [CARDS, FRAMES, CORES, STYLES, SYNERGIES, FORMS, FEATS, EVOLUTIONS, GREATS]:
		if shelf.has(id):
			return shelf[id]
	return {}


static func title(id: String) -> String:
	return str(thing(id).get("name", id))


## A thing's description, its numbers filled in from the ones the game plays by.
static func says(id: String) -> String:
	var d := thing(id)
	var words := {}
	for k: String in d.get("v", {}):
		words[k] = number(d["v"][k])
	if d.has("goal"):
		words["goal"] = number(d["goal"])
	return str(d.get("say", "")).format(words)


static func number(x: Variant) -> String:
	return str(int(x)) if is_equal_approx(float(x), roundf(float(x))) else String.num(float(x), 2).trim_suffix("0")


static func icon(id: String) -> String:
	if EVOLUTIONS.has(id):
		return "%s+%s" % [EVOLUTIONS[id]["of"], EVOLUTIONS[id]["badge"]]
	return id if FRAMES.has(id) else str(thing(id).get("icon", "gear"))


## A weapon's big shot.
static func great_of(frame: String) -> String:
	for id: String in GREATS:
		if GREATS[id]["of"] == frame:
			return id
	return ""


## What a weapon may become.
static func evolutions_of(frame: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in EVOLUTIONS:
		if EVOLUTIONS[id]["of"] == frame:
			out.append(id)
	return out


static func colour(id: String) -> Color:
	if CARDS.has(id):
		return ClassDefs.color(class_of(id)) if class_of(id) != "" else TAG_COLOURS[CARDS[id]["tag"]]
	if FORMS.has(id):
		return TAG_COLOURS[FORMS[id]["tag"]]
	return ClassDefs.color(ID)


static func feat_of(id: String) -> String:
	return str(CARDS[id].get("feat", "")) if CARDS.has(id) else str(FEAT_KITS.get(id, ""))


## What a feat opens.
static func gives(feat: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in CARDS:
		if CARDS[id].get("feat", "") == feat:
			out.append(id)
	for id: String in FEAT_KITS:
		if FEAT_KITS[id] == feat:
			out.append(id)
	return out


## The class whose own upgrade this is, or "".
static func class_of(id: String) -> String:
	return str(CARDS[id].get("class", "")) if CARDS.has(id) else ""


## Whether to show it: the upgrade of a class that is not to be had is only shown to whoever has the class.
static func shown(id: String) -> bool:
	return class_of(id) == "" or not ClassDefs.ALL[class_of(id)].get("unavailable", false) or Game.owns_class(class_of(id))


## The upgrades a class has to give, the cheapest first.
static func legacies_of(cls: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in CARDS:
		if CARDS[id].get("class", "") == cls:
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return cost(a) < cost(b))
	return out


## The upgrades that only come by chance, winning matches (MagitechBench.find).
static func is_found(id: String) -> bool:
	return CARDS.has(id) and CARDS[id].get("found", false)


static func all_found() -> Array[String]:
	var out: Array[String] = []
	for id: String in CARDS:
		if CARDS[id].get("found", false):
			out.append(id)
	return out


static func cost(id: String) -> int:
	if class_of(id) != "":
		return LEGACY_COST[int(CARDS[id]["tier"])]
	return int(COST[int(CARDS[id]["tier"])]) if CARDS.has(id) else KIT_COST


## The synergies whole among these upgrades, with the weapon, the ability and the playstyle (MagitechRig.parts).
static func alive(cards: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in SYNERGIES:
		if (SYNERGIES[id]["needs"] as Array).all(func(c: String) -> bool: return cards.has(c)):
			out.append(id)
	return out


## How many of these are of a family. A Wild Card is of them all.
static func of_family(cards: Array, tag: String) -> int:
	return cards.filter(func(c: String) -> bool: return CARDS.has(c) and (CARDS[c]["tag"] == tag or c == "wild_card")).size()


## How many of one family it takes.
static func attune_at(cards: Array) -> int:
	return int(SYNERGIES["masquerade"]["v"]["n"]) if cards.has("wild_card") and cards.has("jack") else ATTUNE


## What these upgrades attune a machine to.
static func attuned(cards: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in FORMS:
		if of_family(cards, FORMS[id]["tag"]) >= attune_at(cards):
			out.append(id)
	return out


## The synergies a card is part of.
static func synergies_of(card: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in SYNERGIES:
		if (SYNERGIES[id]["needs"] as Array).has(card):
			out.append(id)
	return out
