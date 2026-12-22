class_name Magitech
## The Magitechian's workshop: what it can start with, the upgrades it builds its deck from, the feats
## that open the best of them, and the synergies between them (DEC-036). Every description is written
## from the same numbers the game plays by ("{key}" is read from `v`), so a text cannot say one thing
## while the game does another. What each piece does in a fight is in MagitechRig and MagitechianKit.

const ID := "magitechian"
const DECK_MIN := 16
const DECK_MAX := 24
const CHOICES := 3 # upgrades offered at each level
const EXTRA_LEVELS := 5 # upgrades still to be had after level 10
const EXTRA_XP := 380 # experience for each of those
const COST := {1: 15, 2: 25, 3: 40} # Class Points for an upgrade, by its tier
const KIT_COST := 50 # and for a weapon, an ability or a playstyle
const PER_MINUTE := 1 # Class Points a match pays
const KILLS_PER_POINT := 10
const WIN_POINTS := 15

const TAGS := {"shape": "Shape", "fire": "Fire", "frost": "Frost", "storm": "Storm", "rust": "Blight", "mist": "Mist", "machine": "Construct", "body": "Body"}
const TAG_COLOURS := {"shape": Color(1.0, 0.84, 0.46), "fire": Color(1.0, 0.46, 0.16), "frost": Color(0.55, 0.88, 1.0), "storm": Color(0.72, 0.66, 1.0),
	"rust": Color(0.64, 0.9, 0.26), "mist": Color(0.36, 0.95, 0.86), "machine": Color(0.86, 0.6, 0.32), "body": Color(1.0, 0.5, 0.56)}

## The weapons it can start with. `dmg` is each spark's; how often each attacks is in WeaponDefs.
const FRAMES := {
	"spark_pistol": {"name": "Spark Pistol", "say": "One quick, steady spark at a time. {dmg} damage, reaches {reach} m.",
		"v": {"dmg": 17.0, "reach": 30.0}, "count": 1, "spread": 7.0, "speed": 40.0, "size": 0.16, "knock": 1.2, "kick": 0.7},
	"thunder_gauntlet": {"name": "Thunder Gauntlet", "say": "A punch that throws {count} short sparks through what is in front of you. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 13.0, "reach": 5.0, "count": 3}, "count": 3, "spread": 17.0, "speed": 30.0, "size": 0.34, "knock": 3.2, "pierce": 1, "kick": 1.2},
	"coil_lance": {"name": "Coil Lance", "say": "Slow and heavy. One bolt through {pierce} enemies, {dmg} damage to each, reaches {reach} m.",
		"v": {"dmg": 52.0, "reach": 46.0, "pierce": 3}, "count": 1, "spread": 6.0, "speed": 74.0, "size": 0.2, "knock": 3.0, "pierce": 2, "kick": 1.6},
	"scatter_horn": {"name": "Scatter Horn", "say": "{count} sparks at once, in a wide cone. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 9.0, "reach": 12.0, "count": 6}, "count": 6, "spread": 5.0, "speed": 34.0, "size": 0.13, "knock": 1.4, "kick": 1.5},
	"disc_thrower": {"name": "Disc Thrower", "say": "A whirling disc that cuts through everything and comes back. {dmg} damage each way, reaches {reach} m.",
		"v": {"dmg": 19.0, "reach": 14.0}, "count": 1, "spread": 14.0, "speed": 24.0, "size": 0.32, "knock": 0.8, "pierce": 99, "returning": true, "kick": 0.8},
	"burning_lens": {"name": "Burning Lens", "say": "A stream of tiny sparks, {rate} a second. {dmg} damage each, reaches {reach} m.",
		"v": {"dmg": 7.0, "reach": 15.0, "rate": 6.0}, "count": 1, "spread": 6.0, "speed": 46.0, "size": 0.1, "knock": 0.2, "kick": 0.15},
}

## The one ability it brings. `cost` is Mist, `cd` seconds.
const CORES := {
	"discharge": {"name": "Discharge", "icon": "burst", "cost": 35.0, "cd": 10.0, "cast": 0.2, "say": "{n} sparks burst out of you in every direction, with all your upgrades.", "v": {"n": 12}},
	"relay": {"name": "Blink Relay", "icon": "blink", "cost": 25.0, "cd": 7.0, "cast": 0.05, "say": "Flash up to {far} m ahead. {n} sparks burst from where you stood.", "v": {"far": 8.0, "n": 6}},
	"overload": {"name": "Overload", "icon": "bolt", "cost": 40.0, "cd": 20.0, "cast": 0.2, "say": "For {secs} s you attack twice as fast.", "v": {"secs": 5.0}},
	"coil": {"name": "Sentry Coil", "icon": "turret", "cost": 40.0, "cd": 14.0, "cast": 0.3, "say": "Set down a coil that fires your sparks for {secs} s, at {share}% of their damage. {most} at most.", "v": {"secs": 14.0, "share": 60, "most": 2}},
	"well": {"name": "Magnet Well", "icon": "magnet", "cost": 35.0, "cd": 14.0, "cast": 0.25, "say": "Up to {far} m ahead, everything within {r} m is pulled together for {secs} s, then a burst does {dmg} damage.", "v": {"far": 14.0, "r": 5.5, "secs": 2.0, "dmg": 60.0}},
	"aegis": {"name": "Aegis Field", "icon": "shield_round", "cost": 35.0, "cd": 16.0, "cast": 0.05, "say": "For {secs} s nothing can hurt you, and every blow it stops throws {n} sparks back.", "v": {"secs": 2.5, "n": 3}},
}

## How it wants to be played: one rule for the whole match.
const STYLES := {
	"steady": {"name": "Steady Hands", "icon": "hand", "say": "You choose from {n} upgrades each time instead of 3.", "v": {"n": 4}},
	"glass": {"name": "Glass Reactor", "icon": "flask", "say": "Half the health. {dmg}% more damage.", "v": {"dmg": 70, "hp": 50}},
	"motion": {"name": "Perpetual Motion", "icon": "wind", "say": "Moving winds you up: after {secs} s, {dmg}% more damage. Stand still for a second and it is gone.", "v": {"secs": 3.0, "dmg": 50}},
	"overseer": {"name": "Overseer", "icon": "crown", "say": "You begin with {n} Seekers, and Seekers fire twice as often. Your own weapon does {less}% less damage.", "v": {"n": 2, "less": 40}},
	"blood": {"name": "Blood Circuit", "icon": "drop", "say": "{dmg}% more damage. Each attack costs {cost} health, never your last, and each kill gives back {heal}.", "v": {"dmg": 45, "cost": 1, "heal": 4}},
	"wild": {"name": "Wild Current", "icon": "spiral", "say": "No choosing: every level fits {n} upgrades from your deck at random.", "v": {"n": 2}},
}

## The upgrades. `tag` is its family, `tier` its price. `feat`: opened by a feat instead of with points.
const CARDS := {
	# --- Shape: how the sparks fly
	"fork": {"name": "Fork", "icon": "arrows", "tag": "shape", "tier": 1, "say": "Fires {more} more spark at a time. Each does {less}% less damage.", "v": {"more": 1, "less": 30}},
	"fan": {"name": "Fan Coil", "icon": "feather", "tag": "shape", "tier": 2, "say": "Fires {more} more sparks in a wide fan. Each does {less}% less damage.", "v": {"more": 2, "less": 40}},
	"needle": {"name": "Needle Core", "icon": "spear", "tag": "shape", "tier": 1, "say": "Sparks pass through {n} more enemies.", "v": {"n": 2}},
	"ricochet": {"name": "Ricochet", "icon": "swap", "tag": "shape", "tier": 1, "say": "Sparks bounce off walls and the ground, {n} times.", "v": {"n": 3}},
	"boomerang": {"name": "Return Current", "icon": "chakram", "tag": "shape", "tier": 2, "say": "Sparks turn round at the end of their reach and come back, hitting again.", "v": {}},
	"splitter": {"name": "Splitter", "icon": "sprout", "tag": "shape", "tier": 2, "say": "A spark that hits splits into {n}, each with {share}% of its damage.", "v": {"n": 2, "share": 45}},
	"shatter": {"name": "Shatterglass", "icon": "star", "tag": "shape", "tier": 2, "say": "Where a spark ends it bursts into {n} shards, each with {share}% of its damage.", "v": {"n": 5, "share": 25}},
	"lodestone": {"name": "Lodestone", "icon": "compass", "tag": "shape", "tier": 2, "say": "Sparks bend toward the nearest enemy.", "v": {}},
	"snowball": {"name": "Rolling Charge", "icon": "boulder", "tag": "shape", "tier": 1, "say": "Sparks grow as they fly: {per}% more damage every metre, up to {most}%.", "v": {"per": 5, "most": 80}},
	"satellites": {"name": "Satellites", "icon": "moon", "tag": "shape", "tier": 3, "feat": "win_mists", "say": "Sparks that hit nothing circle you for {secs} s, cutting whatever comes close.", "v": {"secs": 3.0}},
	"sidewinder": {"name": "Sidewinder", "icon": "snake", "tag": "shape", "tier": 1, "say": "Sparks snake from side to side and are {size}% wider.", "v": {"size": 60}},
	"slug": {"name": "Heavy Slug", "icon": "hammer", "tag": "shape", "tier": 1, "say": "{dmg}% more damage and a harder knock, but you attack {slow}% slower.", "v": {"dmg": 70, "slow": 25}},
	"overclock": {"name": "Haste Rune", "icon": "clock", "tag": "shape", "tier": 1, "say": "Attack {fast}% faster.", "v": {"fast": 25}},
	"long_coil": {"name": "Long Coil", "icon": "target", "tag": "shape", "tier": 1, "say": "Sparks reach {far}% further and fly {fast}% faster.", "v": {"far": 50, "fast": 30}},
	"big_bore": {"name": "Big Bore", "icon": "orb", "tag": "shape", "tier": 2, "say": "Sparks are twice the size and do {dmg}% more damage.", "v": {"dmg": 20}},
	"backfire": {"name": "Backfire", "icon": "rope", "tag": "shape", "tier": 1, "say": "Every attack also fires a spark behind you, at full damage.", "v": {}},
	"echo": {"name": "Echo Chamber", "icon": "bell", "tag": "shape", "tier": 3, "feat": "win_campanara", "say": "Every attack sounds again {wait} s later, at {share}% of its damage.", "v": {"wait": 0.3, "share": 45}},
	"burst_cell": {"name": "Burst Cell", "icon": "bomb", "tag": "shape", "tier": 2, "say": "Sparks burst on what they hit: {share}% of their damage to everything within {r} m.", "v": {"share": 45, "r": 2.2}},
	"thirteenth": {"name": "Thirteenth Round", "icon": "skull", "tag": "shape", "tier": 2, "say": "Every {every}th attack is three times the size and does {times} times the damage.", "v": {"every": 13, "times": 4}},
	"metronome": {"name": "Metronome", "icon": "horseshoe", "tag": "shape", "tier": 2, "say": "Each attack that hits adds {per}% damage, up to {most}%. One that hits nothing starts it over.", "v": {"per": 5, "most": 50}},
	# --- Fire
	"ember": {"name": "Ember Coil", "icon": "flame", "tag": "fire", "tier": 1, "say": "Sparks set enemies on fire.", "v": {}},
	"wildfire": {"name": "Wildfire", "icon": "torch", "tag": "fire", "tier": 2, "feat": "win_village", "say": "A burning enemy that dies sets fire to everything within {r} m.", "v": {"r": 4.0}},
	"scorch": {"name": "Scorched Earth", "icon": "steam", "tag": "fire", "tier": 2, "say": "Every {every}th attack leaves burning ground where its sparks end, for {secs} s.", "v": {"every": 4, "secs": 3.0}},
	"pyre": {"name": "Pyre", "icon": "sun", "tag": "fire", "tier": 1, "say": "{dmg}% more damage to burning enemies.", "v": {"dmg": 35}},
	# --- Frost
	"rime": {"name": "Rime Coil", "icon": "snow", "tag": "frost", "tier": 1, "say": "Sparks slow what they hit for {secs} s.", "v": {"secs": 2.5}},
	"deep_freeze": {"name": "Deep Freeze", "icon": "mirror", "tag": "frost", "tier": 2, "say": "Every {every}th attack freezes what it hits for {secs} s.", "v": {"every": 5, "secs": 1.2}},
	"icebreaker": {"name": "Icebreaker", "icon": "axe", "tag": "frost", "tier": 1, "say": "{dmg}% more damage to slowed and frozen enemies.", "v": {"dmg": 40}},
	"cold_snap": {"name": "Cold Snap", "icon": "status_frozen", "tag": "frost", "tier": 2, "feat": "win_fort", "say": "A slowed enemy that dies bursts into ice: {dmg} damage within {r} m, and it slows.", "v": {"dmg": 20.0, "r": 3.5}},
	# --- Storm
	"arc": {"name": "Arc Chain", "icon": "link", "tag": "storm", "tier": 1, "say": "Lightning leaps from what you hit to {n} enemies within {r} m, for {share}% of the damage.", "v": {"n": 2, "r": 6.0, "share": 45}},
	"conductor": {"name": "Conductor", "icon": "storm", "tag": "storm", "tier": 2, "say": "Lightning leaps to {n} more enemies, and {r} m further. On its own it makes your sparks leap.", "v": {"n": 2, "r": 2.0}},
	"static": {"name": "Static Charge", "icon": "status_stunned", "tag": "storm", "tier": 1, "say": "Every second without attacking adds {per}% to your next attack, up to {most}%.", "v": {"per": 30, "most": 150}},
	"storm_kill": {"name": "Overload Kill", "icon": "bolt+skull", "tag": "storm", "tier": 2, "say": "Every {every}th kill strikes everything within {r} m with lightning for {dmg}.", "v": {"every": 10, "r": 8.0, "dmg": 30.0}},
	"rod": {"name": "Lightning Rod", "icon": "trident", "tag": "storm", "tier": 1, "say": "What you hit takes {more}% more from everyone for {secs} s.", "v": {"more": 15, "secs": 4.0}},
	# --- Rust
	"venom": {"name": "Blight Shard", "icon": "poison", "tag": "rust", "tier": 1, "say": "Sparks poison: {dps} damage a second for {secs} s.", "v": {"dps": 6.0, "secs": 4.0}},
	"fumes": {"name": "Fumes", "icon": "status_poisoned", "tag": "rust", "tier": 2, "feat": "win_selvaria", "say": "A poisoned enemy that dies leaves a poison cloud behind.", "v": {}},
	"corrode": {"name": "Corrode", "icon": "acid", "tag": "rust", "tier": 2, "say": "Every spark that hits an enemy makes it take {per}% more from your sparks, up to {most}%.", "v": {"per": 4, "most": 40}},
	# --- Mist
	"gravity": {"name": "Gravity Knot", "icon": "spiral", "tag": "mist", "tier": 3, "feat": "win_bastion", "say": "Every {every}th attack ties a knot where its first spark ends, pulling in everything within {r} m.", "v": {"every": 6, "r": 4.0}},
	"fallen_star": {"name": "Falling Star", "icon": "region_star", "tag": "mist", "tier": 3, "feat": "win_astravale", "say": "Every {every}th attack calls a star down where its first spark ends: {dmg} damage within {r} m.", "v": {"every": 5, "dmg": 55.0, "r": 3.0}},
	"reaper": {"name": "Reaper Circuit", "icon": "scythe", "tag": "mist", "tier": 3, "feat": "bosses", "say": "Sparks finish anything under {below}% health. Bosses and minibosses are too strong for it.", "v": {"below": 15}},
	"harvest": {"name": "Soul Harvest", "icon": "soul", "tag": "mist", "tier": 2, "say": "Each kill adds {per}% damage for the rest of the match, up to {most}%.", "v": {"per": 1, "most": 40}},
	"wake": {"name": "Wake the Dead", "icon": "bones", "tag": "mist", "tier": 3, "feat": "kills", "say": "One kill in {every} rises to fight for you for {secs} s.", "v": {"every": 7, "secs": 14.0}},
	"ghost": {"name": "Ghost Shells", "icon": "ghost", "tag": "mist", "tier": 3, "feat": "win_vael", "say": "Sparks pass through walls.", "v": {}},
	"siphon": {"name": "Mist Siphon", "icon": "drop", "tag": "mist", "tier": 1, "say": "Every {every}th spark that hits heals you {heal}.", "v": {"every": 8, "heal": 4}},
	# --- Machine
	"drone": {"name": "Seeker", "icon": "eye", "tag": "machine", "tier": 2, "say": "A Seeker circles you and fires your sparks at {share}% of their damage.", "v": {"share": 35}},
	"twin_drones": {"name": "Twin Seekers", "icon": "wings", "tag": "machine", "tier": 3, "feat": "win_thalys", "say": "{n} more Seekers, each firing your sparks at 35% of their damage.", "v": {"n": 2}},
	"scrap_coil": {"name": "Waking Coil", "icon": "turret", "tag": "machine", "tier": 2, "say": "Every {every} kills, a Sentry Coil sets itself down where you stand for {secs} s.", "v": {"every": 20, "secs": 12.0}},
	"saw_halo": {"name": "Blade Halo", "icon": "gear", "tag": "machine", "tier": 2, "say": "{n} blades of light circle you, doing {dmg} damage to what they touch.", "v": {"n": 2, "dmg": 14.0}},
	"kickback": {"name": "Recoil Rune", "icon": "noisebox", "tag": "machine", "tier": 1, "say": "When you are hurt, everything within {r} m takes {dmg}. Once every {rest} s.", "v": {"r": 4.0, "dmg": 45.0, "rest": 4.0}},
	"spare_fuse": {"name": "Quickened Rune", "icon": "clock+up", "tag": "machine", "tier": 1, "say": "Your ability is ready {less}% sooner.", "v": {"less": 30}},
	"capacitor": {"name": "Capacitor", "icon": "flask+bolt", "tag": "machine", "tier": 2, "say": "Using your ability makes your next {n} attacks do {dmg}% more damage.", "v": {"n": 5, "dmg": 60}},
	"recycler": {"name": "Recycler", "icon": "swap+clock", "tag": "machine", "tier": 1, "say": "Each kill makes your ability ready {secs} s sooner.", "v": {"secs": 0.5}},
	# --- Body
	"plating": {"name": "Rune Plating", "icon": "shield", "tag": "body", "tier": 1, "say": "Take {less}% less damage.", "v": {"less": 15}},
	"second_heart": {"name": "Second Heart", "icon": "heart", "tag": "body", "tier": 1, "say": "{hp} more health.", "v": {"hp": 35}},
	"spring_heels": {"name": "Spring Heels", "icon": "boot", "tag": "body", "tier": 1, "say": "Move {fast}% faster.", "v": {"fast": 12}},
	"phoenix": {"name": "Phoenix Cell", "icon": "feather+flame", "tag": "body", "tier": 3, "feat": "win_fontanova", "say": "Once a match, the blow that would kill you leaves you with {hp}% health and burns everything within {r} m.", "v": {"hp": 40, "r": 6.0}},
	"live_casing": {"name": "Live Ward", "icon": "thornback", "tag": "body", "tier": 1, "say": "What strikes you takes {dmg} damage and is stunned for {secs} s.", "v": {"dmg": 15.0, "secs": 0.6}},
	"adrenal": {"name": "Adrenal Valve", "icon": "heart+up", "tag": "body", "tier": 2, "say": "Under {below}% health you attack {fast}% faster.", "v": {"below": 35, "fast": 40}},
	"glass_lens": {"name": "Glass Lens", "icon": "eye+up", "tag": "body", "tier": 2, "say": "{dmg}% more damage, and {hp} less health.", "v": {"dmg": 40, "hp": 25}},
	"precision": {"name": "Precision Lens", "icon": "target+up", "tag": "body", "tier": 2, "say": "{chance}% chance to do double damage.", "v": {"chance": 15}},
	"titan_drill": {"name": "Titan Drill", "icon": "mountain", "tag": "body", "tier": 2, "feat": "win_mesenlla", "say": "{dmg}% more damage to bosses and minibosses.", "v": {"dmg": 35}},
	"afterburner": {"name": "Slipstream", "icon": "boot+flame", "tag": "body", "tier": 1, "say": "Using your ability makes you {fast}% faster for {secs} s.", "v": {"fast": 40, "secs": 4.0}},
	"mist_cell": {"name": "Mist Cell", "icon": "mist", "tag": "body", "tier": 1, "say": "{mana} more Mist, and it comes back {fast}% faster.", "v": {"mana": 40, "fast": 40}},
}

## Upgrades that change each other when they are on the same body: something neither says.
const SYNERGIES := {
	"steam_burst": {"name": "Steam Burst", "needs": ["ember", "rime"], "say": "Hitting an enemy that is both burning and slowed bursts it with steam: {dmg} damage within {r} m, once every {rest} s for each.", "v": {"dmg": 30.0, "r": 2.5, "rest": 1.5}},
	"napalm": {"name": "Napalm", "needs": ["ember", "burst_cell"], "say": "Bursts set fire to everything they reach, and reach {r} m further.", "v": {"r": 1.0}},
	"plague_fire": {"name": "Plague Fire", "needs": ["venom", "ember"], "say": "An enemy that dies burning and poisoned explodes: {dmg} damage within {r} m.", "v": {"dmg": 40.0, "r": 3.0}},
	"superconductor": {"name": "Superconductor", "needs": ["arc", "rime"], "say": "Lightning loses nothing as it leaps, and stuns slowed enemies for {secs} s.", "v": {"secs": 0.5}},
	"hornets": {"name": "Hornet Swarm", "needs": ["fan", "lodestone"], "say": "{more} more sparks every attack.", "v": {"more": 2}},
	"death_blossom": {"name": "Death Blossom", "needs": ["splitter", "shatter"], "say": "Split sparks shatter too.", "v": {}},
	"planets": {"name": "Planets", "needs": ["satellites", "big_bore"], "say": "Sparks that circle you last twice as long and do twice the damage.", "v": {}},
	"perpetual_saw": {"name": "Unending Arc", "needs": ["boomerang", "needle"], "say": "Sparks pass through everything, and do {dmg}% more on the way back.", "v": {"dmg": 50}},
	"pinball": {"name": "Pinball", "needs": ["ricochet", "snowball"], "say": "{n} more bounces, and each adds {dmg}% damage.", "v": {"n": 3, "dmg": 30}},
	"haunting": {"name": "Haunting", "needs": ["ghost", "lodestone"], "say": "Sparks hunt twice as hard and fly {far}% further.", "v": {"far": 50}},
	"black_hole": {"name": "Black Hole", "needs": ["gravity", "big_bore"], "say": "Knots pull from twice as far, and crush what they catch for {dmg}.", "v": {"dmg": 45.0}},
	"tesla_swarm": {"name": "Tesla Swarm", "needs": ["drone", "arc"], "say": "Your Seekers fire at {share}% of your damage instead of 35%.", "v": {"share": 60}},
	"assembly_line": {"name": "Waking Garden", "needs": ["drone", "scrap_coil"], "say": "A coil sets itself down every {every} kills instead of 20.", "v": {"every": 10}},
	"necromachine": {"name": "Long Vigil", "needs": ["wake", "venom"], "say": "One kill in {every} rises instead of 7, for twice as long.", "v": {"every": 4}},
	"grim_harvest": {"name": "Grim Harvest", "needs": ["reaper", "harvest"], "say": "The Reaper takes anything under {below}% health, and Soul Harvest goes up to {most}%.", "v": {"below": 25, "most": 70}},
	"meteorite": {"name": "Meteorite", "needs": ["thirteenth", "slug"], "say": "The great round comes every {every}th attack.", "v": {"every": 7}},
	"endless_echo": {"name": "Endless Echo", "needs": ["echo", "overclock"], "say": "Echoes sound {n} times instead of once.", "v": {"n": 3}},
	"last_stand": {"name": "Last Stand", "needs": ["adrenal", "glass_lens"], "say": "Under 35% health you also do {dmg}% more damage.", "v": {"dmg": 60}},
	"skyfall": {"name": "Skyfall", "needs": ["static", "arc"], "say": "A full charge calls down lightning where it hits: {dmg} damage within {r} m.", "v": {"dmg": 60.0, "r": 4.0}},
	"acid_rain": {"name": "Acid Rain", "needs": ["venom", "corrode"], "say": "Corrode goes up to {most}%.", "v": {"most": 80}},
	"permafrost": {"name": "Permafrost", "needs": ["deep_freeze", "icebreaker"], "say": "Every {every}rd attack freezes, and frozen enemies take {dmg}% more.", "v": {"every": 3, "dmg": 80}},
	"perfect_rhythm": {"name": "Perfect Rhythm", "needs": ["metronome", "precision"], "say": "With the Metronome at its highest, your chance of double damage is {chance}%.", "v": {"chance": 50}},
	"iron_maiden": {"name": "Iron Maiden", "needs": ["plating", "live_casing"], "say": "Live Ward strikes everything within {r} m, for {dmg}.", "v": {"r": 3.0, "dmg": 30.0}},
	"overdrive": {"name": "Overdrive", "needs": ["recycler", "capacitor"], "say": "Each kill also gives back one Capacitor attack, up to {n}.", "v": {"n": 10}},
	"blood_engine": {"name": "Blood Engine", "needs": ["siphon", "second_heart"], "say": "Mist Siphon heals twice as much.", "v": {}},
	"the_sun": {"name": "The Sun", "needs": ["ember", "big_bore", "satellites"], "say": "While sparks circle you, everything within {r} m of you burns.", "v": {"r": 4.0}},
	"broken_heavens": {"name": "Broken Heavens", "needs": ["satellites", "splitter", "needle"], "say": "Split sparks circle you too.", "v": {}},
	"maelstrom": {"name": "Eye of the Storm", "needs": ["gravity", "arc", "conductor"], "say": "Knots call lightning on everything they hold: {dmg} each.", "v": {"dmg": 35.0}},
}

## What has to be done, once, playing as a Magitechian. `gives`: what it opens.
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
	"kills": {"name": "Gravedigger", "say": "Kill {goal} enemies.", "goal": 1000},
	"bosses": {"name": "Giant Killer", "say": "Kill {goal} bosses or minibosses.", "goal": 15},
	"synergies": {"name": "Eureka", "say": "Discover {goal} synergies.", "goal": 8},
	"mastermind": {"name": "Mastermind", "say": "Discover {goal} synergies.", "goal": 20},
}

const START_FRAMES := ["spark_pistol", "thunder_gauntlet"]
const START_CORES := ["discharge", "relay"]
const START_STYLES := ["steady", "glass"]
const FEAT_KITS := {"wild": "synergies", "aegis": "win_fort", "burning_lens": "win_village", "blood": "mastermind"}
## The upgrades everyone begins with: enough for a first deck, and a synergy or two to find in it.
const START_CARDS := ["fork", "needle", "ricochet", "snowball", "sidewinder", "overclock", "long_coil", "backfire", "ember", "rime", "arc", "venom", "siphon",
	"plating", "second_heart", "spring_heels", "spare_fuse", "burst_cell", "drone"]
const START_DECK := ["fork", "needle", "ricochet", "snowball", "overclock", "backfire", "ember", "rime", "arc", "venom", "siphon", "second_heart", "spring_heels", "spare_fuse", "burst_cell", "drone"]


static func is_kit(id: String) -> bool:
	return FRAMES.has(id) or CORES.has(id) or STYLES.has(id)


static func thing(id: String) -> Dictionary:
	for shelf: Dictionary in [CARDS, FRAMES, CORES, STYLES, SYNERGIES, FEATS]:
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
	return id if FRAMES.has(id) else str(thing(id).get("icon", "gear"))


static func colour(id: String) -> Color:
	if CARDS.has(id):
		return TAG_COLOURS[CARDS[id]["tag"]]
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


static func cost(id: String) -> int:
	return int(COST[int(CARDS[id]["tier"])]) if CARDS.has(id) else KIT_COST


## The synergies whole among these upgrades.
static func alive(cards: Array) -> Array[String]:
	var out: Array[String] = []
	for id: String in SYNERGIES:
		if (SYNERGIES[id]["needs"] as Array).all(func(c: String) -> bool: return cards.has(c)):
			out.append(id)
	return out


## The synergies a card is part of.
static func synergies_of(card: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in SYNERGIES:
		if (SYNERGIES[id]["needs"] as Array).has(card):
			out.append(id)
	return out
