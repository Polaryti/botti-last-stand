class_name StatusCatalog
extends RefCounted
## Timed player states shared by the status bar and Codex.

const STUNNED := {"field": "frozen_left", "name": "Stunned", "icon": "status_stunned", "effect": "control",
	"desc": "You can look around, but cannot move or attack."}

const TIMED := [
	{"field": "rooted_left", "name": "Rooted", "icon": "antlers", "effect": "control",
		"desc": "Nets or roots hold you in place. You can still aim and attack."},
	{"field": "hoisted_left", "name": "Hoisted", "icon": "rope+boot", "effect": "control",
		"desc": "A snare hangs you by an ankle. You can still aim and attack. An ally's blow on the snare cuts you down; alone, you struggle free when the time runs out."},
	{"field": "spore_left", "name": "Spore-lit", "icon": "glowcap+eye", "effect": "danger",
		"desc": "A Glowcap's spores make you glow. No thicket hides you, and enemies see you from further away."},
	{"field": "_drag_left", "name": "Pulled", "icon": "rope+grab", "effect": "control", "no_timer": true,
		"desc": "A rope or chain pulls you toward its source."},
	{"field": "_lure_left", "name": "Lured", "icon": "eye+wave", "effect": "control", "no_timer": true,
		"desc": "A lure draws you toward its source while it lasts."},
	{"field": "_status_immune", "name": "Control Immunity", "icon": "shield+star", "effect": "defence",
		"desc": "Brief protection from roots, stuns, freezes and pulls after you break free."},
	{"field": "ward_left", "name": "Shield Wall", "icon": "shield_round+up", "effect": "defence",
		"desc": "Absorbs damage until the shield breaks or expires."},
	{"field": "shell_left", "name": "Tide Shell", "icon": "shell", "effect": "defence",
		"desc": "Absorbs damage until it breaks or expires. The Tidewarden's own shell refills with Trident hits and bursts when it ends."},
	{"field": "dome_left", "name": "Shield Dome", "icon": "shield_rect+up", "effect": "defence",
		"desc": "Reduces incoming damage while the dome protects you."},
	{"field": "_cast_left", "name": "Channeling", "icon": "staff+clock", "effect": "",
		"desc": "You are preparing an ability."},
	{"field": "invis_left", "name": "Invisible", "icon": "invisible", "effect": "stealth",
		"desc": "Hides you from most enemies until the effect ends or you attack."},
	{"field": "friend_heal_left", "name": "Mended", "icon": "heart+hand", "effect": "heal", "no_timer": true,
		"desc": "An ally's ability is healing you."},
	{"field": "hidden_left", "name": "Hidden", "icon": "tree+eye_closed", "effect": "stealth", "no_timer": true,
		"desc": "Undergrowth hides you: enemies have to come much closer to see you. Firelight, burning or attacking gives you away."},
	{"field": "sanctuary_left", "name": "Sanctuary", "icon": "lantern+heart", "effect": "heal", "no_timer": true,
		"desc": "The lit hunting lodge mends you, and no enemy rises near it."},
	{"field": "quarry_left", "name": "Quarry", "icon": "antlers+target", "effect": "danger", "no_timer": true,
		"desc": "The hunt has chosen you: enemies come for you first and see you from further away."},
	{"field": "invis_lockout", "name": "Revealed", "icon": "eye+clock", "effect": "stealth",
		"desc": "You cannot turn invisible until the effect ends."},
	{"field": "night_blind_left", "name": "Blinded", "icon": "eye+moon", "effect": "control",
		"desc": "Your view darkens. Enemy Nightfall also hides the allies inside it."},
	{"field": "void_left", "name": "Void Stance", "icon": "eye_closed+star", "effect": "stealth",
		"desc": "You turn invisible and your attacks deal more damage."},
	{"field": "guard_left", "name": "Protected", "icon": "shield", "effect": "defence",
		"desc": "Temporary invulnerability to attacks."},
	{"field": "flurry_left", "name": "Blade Flurry", "icon": "sword+wind", "effect": "speed",
		"desc": "Attack faster and land critical strikes."},
	{"field": "spin_left", "name": "Dragon Spin", "icon": "spiral", "effect": "damage",
		"desc": "Your Bo keeps striking nearby enemies."},
	{"field": "hunt_left", "name": "Wild Hunt", "icon": "bow+horse", "effect": "damage",
		"desc": "Automatically shoot nearby enemies from the saddle."},
	{"field": "rage_left", "name": "Undying Rage", "icon": "flame", "effect": "burn",
		"desc": "Move faster and ignite enemies with your attacks."},
	{"field": "spirit_left", "name": "Spirit Walk", "icon": "ghost", "effect": "stealth",
		"desc": "Walk unseen while your body stays behind."},
	{"field": "mirror_guard_left", "name": "Mirror Guard", "icon": "mirror+shield", "effect": "defence",
		"desc": "You take less damage after changing stance."},
	{"field": "riding_left", "name": "Mounted", "icon": "horse", "effect": "speed",
		"desc": "You are riding a horse or chariot."},
	{"field": "burn_time", "name": "Burning", "icon": "status_burning", "effect": "burn",
		"desc": "Fire damages you over time."},
	{"field": "poison_left", "name": "Poisoned", "icon": "status_poisoned", "effect": "poison",
		"desc": "Poison damages you over time and makes you take more damage."},
	{"field": "bleed_left", "name": "Bleeding", "icon": "status_bleeding", "effect": "bleed",
		"desc": "Bleeding damages you over time and slows you down."},
	{"field": "frozen_left", "name": "Frozen", "icon": "status_frozen", "effect": "freeze",
		"desc": "Ice locks you in place. You can look around, but cannot move or attack."},
	{"field": "slowed_left", "name": "Slowed", "icon": "status_slowed", "effect": "control",
		"desc": "Your movement speed is reduced."},
]

## Stat changes in timed buffs. The sign of damage_taken has the opposite meaning to the other stats.
const STATS := {
	"speed": ["boot+up", "speed"], "melee_damage": ["sword+up", "damage"], "ranged_damage": ["arrow+up", "damage"],
	"spell_damage": ["staff+up", "damage"], "melee_rate": ["hand+clock", "speed"],
	"ranged_rate": ["arrow+clock", "speed"], "spell_rate": ["staff+clock", "speed"],
	"damage_taken": ["shield+up", "defence"], "horse_speed": ["horse+up", "speed"], "regen": ["heart+clock", "heal"],
}


static func color(entry: Dictionary, fallback: Color) -> Color:
	return EffectText.COLORS.get(entry["effect"], fallback)
