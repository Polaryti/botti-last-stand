class_name MatchStyle
extends RefCounted
## Once per run, at level five. These techniques use actions the class already has.

const LEVEL := 5
const CHOICES := {
	"shield": [
		{"id": "advance", "name": "Advancing Guard", "icon": "shield", "desc": "Moving forward adds 15 percentage points to your shield block, up to 95%. A block while advancing grants 18% move speed for 2 s (5 s cooldown)."},
		{"id": "brace", "name": "Set the Shield", "icon": "hammer", "desc": "Stand still for 0.8 s to brace. Your next block primes a melee swing for 50% more damage. Use it within 6 s."}],
	"ranged": [
		{"id": "strafe", "name": "Run and Volley", "icon": "bow", "desc": "Fire a ranged weapon while moving to gain 20% move speed for 2 s (5 s cooldown)."},
		{"id": "steady", "name": "Steady Aim", "icon": "eye", "desc": "Stand still for 0.8 s. Your next ranged shot deals 30% more damage (4 s cooldown)."}],
	"cast": [
		{"id": "weave", "name": "Battle Weave", "icon": "wind", "desc": "Start a class ability while moving to gain 25% move speed for 2 s (5 s cooldown)."},
		{"id": "focus", "name": "Hold the Channel", "icon": "burst", "desc": "Stand still for 0.8 s before starting a class ability. Recover 25% of its resource cost and gain a 10 HP ward for 3 s (5 s cooldown)."}],
	"melee": [
		{"id": "skirmish", "name": "Hit and Run", "icon": "sword", "desc": "Land a melee hit while moving to gain 20% move speed for 2 s (5 s cooldown)."},
		{"id": "hold", "name": "Hold Your Ground", "icon": "boulder", "desc": "Stand still for 0.8 s. Your next connecting melee swing slows enemies within 3 m for 2 s (5 s cooldown)."}],
}

static func choices(class_id: String) -> Array:
	if ClassDefs.disabled(class_id):
		return []
	if class_id == "heavy":
		return CHOICES.shield
	if class_id in ["ranger", "plague_doctor"]:
		return CHOICES.ranged
	if class_id in ["magician", "revenant", "cartographer", "tidecaller", "ascendant", "commander"]:
		return CHOICES.cast
	return CHOICES.melee
