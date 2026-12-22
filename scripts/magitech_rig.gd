class_name MagitechRig
extends RefCounted
## One Magitechian's machine in one match: what it started with, the deck it draws from, what has been
## fitted so far, and everything that adds up to, worked out once each time something is fitted
## (tune()) so that a spark in flight has only plain numbers to read.

var frame := "spark_pistol"
var core := "discharge"
var style := "steady"
var deck: Array[String] = [] # still to be drawn from
var cards: Array[String] = [] # fitted, in the order they were
var offer: Array[String] = [] # what this level offers, until one is taken
var synergies: Array[String] = []
var extra := 0 # upgrades earned after level 10

# --- What each attack is (tune)
var dmg := 17.0
var count := 1
var spread := 7.0
var reach := 30.0
var speed := 40.0
var size := 0.16
var knock := 1.2
var pierce := 0
var bounces := 0
var returning := false
var homing := 0.0
var rate := 1.0 # attacks this many times as fast
var colour := Color(1.0, 0.84, 0.46)
var colours: Array[Color] = [Color(1.0, 0.84, 0.46)]
var _turn := 0
var drones := 0
var drone_share := 0.35
var drone_every := 1.4
var saws := 0
var chain := 0 # enemies lightning leaps to
var chain_reach := 6.0
var chain_share := 0.45

# --- What goes on as it fights
var attacks := 0
var wind := 0.0 # Perpetual Motion, 0 to 1
var still := 0.0
var charge := 0.0 # Static Charge, seconds since the last attack
var streak := 0 # Metronome
var souls := 0
var kills := 0
var hits := 0
var overload_left := 0.0
var aegis_left := 0.0
var capacitor := 0
var kick_rest := 0.0
var phoenix_spent := false
var echoes: Array = [] # [seconds left, share, sounds still to come]
var touched := {} # an enemy's id -> what this rig has put on it, and until when (see mark/has_mark)
var drone_left := 0.0
var saw_left := 0.0
var sun_left := 0.0
var landed := {} # attack number -> true once one of its sparks has hit
var rival_attack := -1 # the attack being counted against other players, and what it may still do (rival_share)
var rival_left := 0.0
var told := 1.0 # seconds until the other phones hear of this machine again


## The person's own bench, from the Workshop (Game.workshop); a bot's is drawn at random.
static func from_bench(bench: Dictionary) -> MagitechRig:
	var r := MagitechRig.new()
	r.frame = bench["frame"]
	r.core = bench["core"]
	r.style = bench["style"]
	r.deck.assign(bench["deck"])
	r.tune()
	return r


static func for_bot() -> MagitechRig:
	var r := MagitechRig.new()
	r.frame = Magitech.FRAMES.keys().pick_random()
	r.core = Magitech.CORES.keys().pick_random()
	r.style = ["steady", "glass", "motion", "overseer"].pick_random()
	var all: Array = Magitech.CARDS.keys()
	all.shuffle()
	r.deck.assign(all.slice(0, Magitech.DECK_MAX))
	r.tune()
	return r


func has(card: String) -> bool:
	return cards.has(card)


func alive(synergy: String) -> bool:
	return synergies.has(synergy)


func v(id: String, key: String) -> float:
	return float(Magitech.thing(id)["v"][key])


func choices() -> int:
	return int(v("steady", "n")) if style == "steady" else Magitech.CHOICES


## Draws what the next level offers, unless it is on the table already.
func deal() -> Array[String]:
	offer.assign(offer.filter(func(c: String) -> bool: return deck.has(c)))
	if offer.is_empty():
		var pool := deck.duplicate()
		pool.shuffle()
		# One of them goes with something already fitted, while the deck has such a thing: a machine
		# grows toward its synergies instead of past them.
		var kin := pool.filter(goes_with)
		if not kin.is_empty():
			pool.erase(kin[0])
			pool.push_front(kin[0])
		offer.assign(pool.slice(0, choices()))
		offer.shuffle()
	return offer


## Part of a synergy not made yet, some of which is already fitted.
func goes_with(card: String) -> bool:
	return Magitech.synergies_of(card).any(func(s: String) -> bool:
		return not synergies.has(s) and (Magitech.SYNERGIES[s]["needs"] as Array).any(func(c: String) -> bool: return cards.has(c)))


## Fits an upgrade, and says which synergies it completed.
func fit(card: String) -> Array[String]:
	deck.erase(card)
	offer.clear()
	if not cards.has(card):
		cards.append(card)
	var before := synergies.duplicate()
	synergies = Magitech.alive(cards)
	tune()
	var fresh: Array[String] = []
	for s: String in synergies:
		if not before.has(s):
			fresh.append(s)
	return fresh


func tune() -> void:
	var f: Dictionary = Magitech.FRAMES[frame]
	dmg = f["v"]["dmg"]
	count = f["count"]
	spread = f["spread"]
	reach = f["v"]["reach"]
	speed = f["speed"]
	size = f["size"]
	knock = f["knock"]
	pierce = int(f.get("pierce", 0))
	bounces = 0
	returning = f.get("returning", false) or has("boomerang")
	homing = 0.0
	rate = 1.0
	drones = 0
	if has("fork"):
		count += int(v("fork", "more"))
		dmg *= 1.0 - v("fork", "less") * 0.01
	if has("fan"):
		count += int(v("fan", "more"))
		dmg *= 1.0 - v("fan", "less") * 0.01
		spread *= 1.7
	if alive("hornets"):
		count += int(v("hornets", "more"))
	if has("needle"):
		pierce += int(v("needle", "n"))
	if alive("perpetual_saw"):
		pierce = 99
	if has("ricochet"):
		bounces += int(v("ricochet", "n"))
	if alive("pinball"):
		bounces += int(v("pinball", "n"))
	if has("lodestone"):
		homing = 5.5
	if alive("haunting"):
		homing *= 2.0
		reach *= 1.0 + v("haunting", "far") * 0.01
	if has("sidewinder"):
		size *= 1.0 + v("sidewinder", "size") * 0.01
	if has("slug"):
		dmg *= 1.0 + v("slug", "dmg") * 0.01
		rate *= 1.0 - v("slug", "slow") * 0.01
		knock *= 1.8
	if has("overclock"):
		rate *= 1.0 + v("overclock", "fast") * 0.01
	if has("long_coil"):
		reach *= 1.0 + v("long_coil", "far") * 0.01
		speed *= 1.0 + v("long_coil", "fast") * 0.01
	if has("big_bore"):
		size *= 2.0
		dmg *= 1.0 + v("big_bore", "dmg") * 0.01
	if has("glass_lens"):
		dmg *= 1.0 + v("glass_lens", "dmg") * 0.01
	if style == "glass":
		dmg *= 1.0 + v("glass", "dmg") * 0.01
	if style == "blood":
		dmg *= 1.0 + v("blood", "dmg") * 0.01
	if style == "overseer":
		drones += int(v("overseer", "n"))
	if has("drone"):
		drones += 1
	if has("twin_drones"):
		drones += int(v("twin_drones", "n"))
	drone_share = v("tesla_swarm", "share") * 0.01 if alive("tesla_swarm") else v("drone", "share") * 0.01
	drone_every = 0.7 if style == "overseer" else 1.4
	saws = int(v("saw_halo", "n")) if has("saw_halo") else 0
	chain = 0
	chain_reach = v("arc", "r")
	if has("arc"):
		chain += int(v("arc", "n"))
	if has("conductor"):
		chain += int(v("conductor", "n"))
		chain_reach += v("conductor", "r")
	chain_share = 1.0 if alive("superconductor") else v("arc", "share") * 0.01
	colours = _palette()
	colour = colours[colours.size() - 1]


## The colours of its sparks, one after another: one for each family of elements it has been given.
func _palette() -> Array[Color]:
	var out: Array[Color] = []
	for tag: String in ["fire", "frost", "storm", "rust", "mist"]:
		if cards.any(func(c: String) -> bool: return Magitech.CARDS[c]["tag"] == tag):
			out.append(Magitech.TAG_COLOURS[tag])
	if out.is_empty():
		out.append(Magitech.TAG_COLOURS["shape"])
	return out


func next_colour() -> Color:
	_turn += 1
	return colours[_turn % colours.size()]


## How hard it hits an enemy just now, over what a spark carries.
func scale_against(p: Player, z: Zombie) -> float:
	var k := 1.0
	var id := z.get_instance_id()
	var frozen := marked(id, "frozen")
	if has("pyre") and marked(id, "burn"):
		k *= 1.0 + v("pyre", "dmg") * 0.01
	if has("icebreaker") and (frozen or marked(id, "slow")):
		k *= 1.0 + (v("permafrost", "dmg") if frozen and alive("permafrost") else v("icebreaker", "dmg")) * 0.01
	if has("titan_drill") and (z.is_boss() or z.is_miniboss()):
		k *= 1.0 + v("titan_drill", "dmg") * 0.01
	if has("corrode"):
		k *= 1.0 + minf(corrode_most(), v("corrode", "per") * int((touched.get(id, {}) as Dictionary).get("rust", 0))) * 0.01
	return k


func corrode_most() -> float:
	return v("acid_rain", "most") if alive("acid_rain") else v("corrode", "most")


## How hard it hits altogether just now: what winds up, runs down and piles up as the match goes on.
func scale_now(p: Player) -> float:
	var k := 1.0
	if style == "motion":
		k *= 1.0 + wind * v("motion", "dmg") * 0.01
	if has("metronome"):
		k *= 1.0 + minf(v("metronome", "most"), streak * v("metronome", "per")) * 0.01
	if has("harvest"):
		k *= 1.0 + minf(v("grim_harvest", "most") if alive("grim_harvest") else v("harvest", "most"), souls * v("harvest", "per")) * 0.01
	if alive("last_stand") and p.hp < p.max_hp() * v("adrenal", "below") * 0.01:
		k *= 1.0 + v("last_stand", "dmg") * 0.01
	return k


## How fast it attacks just now.
func pace(p: Player) -> float:
	var k := rate
	if overload_left > 0.0:
		k *= 2.0
	if has("adrenal") and p.hp < p.max_hp() * v("adrenal", "below") * 0.01:
		k *= 1.0 + v("adrenal", "fast") * 0.01
	return k


func crit_bonus() -> float:
	return (v("perfect_rhythm", "chance") - v("precision", "chance")) * 0.01 if alive("perfect_rhythm") and streak * v("metronome", "per") >= v("metronome", "most") else 0.0


func great_every() -> int:
	return int(v("meteorite", "every") if alive("meteorite") else v("thirteenth", "every"))


func freeze_every() -> int:
	return int(v("permafrost", "every") if alive("permafrost") else v("deep_freeze", "every"))


func reaper_below() -> float:
	return (v("grim_harvest", "below") if alive("grim_harvest") else v("reaper", "below")) * 0.01


# --- What it has put on whom. The enemies' own state lives on the host's phone; this is what this
# phone's sparks did, so the pairs work the same for a guest.

func touch(id: int, what: String, until: float) -> void:
	if not touched.has(id):
		touched[id] = {}
	touched[id][what] = maxf(until, float(touched[id].get(what, 0.0)))


func marked(id: int, what: String) -> bool:
	return touched.has(id) and float(touched[id].get(what, 0.0)) > now


var now := 0.0 # the world's clock, set each tick


func rust(id: int) -> void:
	if not touched.has(id):
		touched[id] = {}
	touched[id]["rust"] = int(touched[id].get("rust", 0)) + 1


func forget(id: int) -> void:
	touched.erase(id)


## The next drone fires at the nearest enemy it can see.
var _next_drone := 0


func kick_drone(p: Player) -> void:
	_next_drone = (_next_drone + 1) % drones
	var f := p.world.spark_field()
	var at := f.drone_at(p, _next_drone, drones)
	var z := p.world.nearest_zombie(at, MagitechianKit.DRONE_REACH, true)
	if z == null:
		drone_left = 0.3
		return
	MagitechianKit.volley(f, p, at, (z.centre() - at).normalized(), {"share": drone_share, "helper": true})
	p.world.sfx_here("spark_shot", at, -17.0)
