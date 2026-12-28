class_name MagitechRig
extends RefCounted
## One Magitechian's machine in one match: what it started with, the deck it draws from, what has been
## fitted so far, and everything that adds up to, worked out once each time something is fitted
## (tune()) so that a spark in flight has only plain numbers to read.

var frame := "spark_pistol"
var evo := "" # what the weapon has become (Magitech.EVOLUTIONS)
var core := "discharge"
var style := "steady"
var deck: Array[String] = [] # still to be drawn from
var cards: Array[String] = [] # fitted, in the order they were
var offer: Array[String] = [] # what this level offers, until one is taken
var synergies: Array[String] = []
var forms: Array[String] = [] # what it is attuned to (Magitech.FORMS)
var extra := 0 # upgrades earned after level 10

# --- What each attack is (tune)
var dmg := 17.0
var count := 1
var weights: Array[float] = [1.0] # what each of them does of `dmg`: the weapon's own all of it, those an upgrade adds maybe less
var spread := 7.0
var reach := 30.0
var speed := 40.0
var size := 0.16
var knock := 1.2
var pierce := 0
var bounces := 0
var returning := false
var homing := 0.0
var snip := 0.0 # until the Golden Scissors cut again
var tied: Array[Zombie] = [] # by Tangled Threads, and for how long yet
var tied_left := 0.0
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
var helper_dmg := 1.0 # what its Seekers, blades, coils and mines do, over what they would
var lob := 0.0 # how hard its sparks are pulled down
var thirst := 1.0 # the Mist it draws, over what its first form did
var shell_r := 0.0 # its sparks burst where they end, this wide, and
var shell_share := 0.0 # for this much of their damage
var shell_size := 0.3 # (the size that goes with that)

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
var gain := 0.0 # how much harder its sparks are made to hit, and
var haste := 0.0 # how much faster it attacks: sums of what each upgrade says
var dry := false # the last attack had no Mist to draw on
var drew := {} # Clean Through: attack number -> [Mist it drew, the enemies it has hit]
var dry_told := 0
var healed := -1 # Hundred Hands: the attack that has healed already
var stare_id := 0 # Sun Glass: the enemy it is on, and how many hits in a row
var stare := 0
var dry_said := -99.0
var saw_left := 0.0
var sun_left := 0.0
var landed := {} # attack number -> true once one of its sparks has hit
var rival_attack := -1 # the attack being counted against other players, and what it may still do (rival_share)
var rival_left := 0.0
var burning := 0 # enemies it has burning (counted now and then)
var heat := 0.0 # Forge Heat, 0 to 1
var eye_on: Zombie = null # what the Eyelid is staring at, for how long, and how long it rests
var eye_held := 0.0
var eye_look := 0.0
var eye_rest := 0.0
var fury := 0.0 # Red Mist, in %, and how long it still lasts
var fury_left := 0.0
var souls_kept := 0 # Soul Jar
var blows := 0 # Half Here
var disc_rest := 0.0
var boots_rest := 0.0
var aloft := 0.0
var walked := 0.0
var hunger := 0.0
var jams := 0 # (for tests)
var crowd := 0 # Hold the Line: enemies close by, counted now and then
var ridden := 0.0 # Cavalry Charge: metres run without stopping
var charge_attack := -1 # the attack that is one
var tide := 0 # Rising Tide
var stance_said := -9.0
var last_breath := 0.0 # Not Done Yet: seconds left to kill something in
var breath_rest := 0.0
var clocks := {} # what comes round every so many seconds -> seconds left (see due)
var trail: Array = [] # Rewind: [when, where, health]
var globe := false # Snow Globe closed round it
# (The newer upgrades', in MagitechDeeds.)
var over := {} # a piece -> the numbers a synergy puts in place of its own
var all_now := false # this attack is every special attack at once (Cuckoo Clock), and
var cuckoo := false # the next one will be
var missed := false # Second Try
var caught := false # Juggler
var scale_step := 0
var leaps := 0 # Battery: attacks whose lightning leapt, and the last of them
var leapt_on := -1
var chord_of := -1
var chord_on := {}
var chord_rang := -1
var met := {} # Pickpocket: whom it has stolen from
var last_hit := 0 # Footwork: an enemy's id, and
var hated := 0 # Grudge's
var stung_left := 0.0 # Riposte
var gift_left := 0.0 # Parasite, and the enemy it lives in
var host: Zombie = null
var spurred_left := 0.0
var god_left := 0.0
var flown_left := 0.0
var smoke_rest := 0.0
var reserves_rest := 0.0
var iced := false # Rime Armour
var owed := 0.0 # Borrowed Time: health, and how much of it a second
var owed_pace := 0.0
var calm := 0.0
var dose := 0.0 # Bad Medicine
var tower := 0.0 # House of Cards, in %
var company := 0
var home := Vector3.INF # Known Ground: the place, and for how long
var known := 0.0
var sprung := false # Wound Spring, and the metres it has been wound
var wound := 0.0
var road := 0.0
var twin_left := 0.0
var tide_was := false
var cloud_on: Zombie = null
var told := 1.0 # seconds until the other phones hear of this machine again


## The person's own bench, from the Workshop (Game.workshop); a bot's is drawn at random.
static func from_bench(bench: Dictionary) -> MagitechRig:
	var r := MagitechRig.new()
	r.frame = bench["frame"]
	r.core = bench["core"]
	r.style = bench["style"]
	r.deck.assign(bench["deck"])
	r._add_up()
	return r


static var bot_wants := {} # (tests/trial.gd: "frame", "core", "style", "deck", to measure one thing at a time)

static func for_bot() -> MagitechRig:
	var r := MagitechRig.new()
	r.frame = bot_wants.get("frame", Magitech.FRAMES.keys().pick_random())
	r.core = bot_wants.get("core", Magitech.CORES.keys().pick_random())
	r.style = bot_wants.get("style", ["steady", "glass", "motion", "overseer", "tinker", "conduit", "hexed"].pick_random())
	var all: Array = Magitech.CARDS.keys()
	all.shuffle()
	r.deck.assign(bot_wants.get("deck", all.slice(0, Magitech.DECK_MAX)))
	r._add_up()
	return r


func has(card: String) -> bool:
	return cards.has(card)


func alive(synergy: String) -> bool:
	return synergies.has(synergy)


## A number of a piece's, or what a synergy has made of it.
func v(id: String, key: String) -> float:
	var better: Variant = over.get(id)
	if better != null and (better as Dictionary).has(key):
		return better[key]
	return float(Magitech.thing(id)["v"][key])


## Everything it is made of: a synergy may need any of it.
func parts() -> Array[String]:
	var out := cards.duplicate()
	out.append_array([frame, core, style])
	if evo != "":
		out.append(evo)
	return out


## What its parts have become together.
func _add_up() -> void:
	synergies = Magitech.alive(parts())
	forms = Magitech.attuned(cards)
	over.clear()
	for s: String in synergies:
		var d: Dictionary = Magitech.SYNERGIES[s]
		if d.has("over"):
			var to: Dictionary = over.get_or_add(d["over"], {})
			for k: String in d["v"]:
				to[k] = float(d["v"][k])
	tune()


func choices() -> int:
	return int(v("steady", "n")) if style == "steady" else int(v("tinker", "fewer")) if style == "tinker" else Magitech.CHOICES


## True once every so many seconds, for whatever comes round by the clock.
func due(what: String, every: float, delta: float) -> bool:
	var left := float(clocks.get(what, every)) - delta
	clocks[what] = every if left <= 0.0 else minf(left, every)
	return left <= 0.0


## Whether a cursed upgrade is fitted and its price is this player's to pay.
func pays(card: String) -> bool:
	return has(card) and style != "hexed"


## Every how many attacks something comes round.
func every(what: String, sooner := "") -> int:
	var n := int(v(sooner, "every") if sooner != "" and alive(sooner) else v(what, "every"))
	return maxi(2, n - (int(v("short_count", "n")) if has("short_count") else 0))


func comes(what: String, sooner := "") -> bool:
	return has(what) and (all_now or attacks % every(what, sooner) == 0)


func attuned(form: String) -> bool:
	return forms.has(form)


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
		return not synergies.has(s) and (Magitech.SYNERGIES[s]["needs"] as Array).any(func(c: String) -> bool: return cards.has(c) or c == evo or c == frame or c == core or c == style))


## Fits an upgrade, and says which synergies it completed.
func fit(card: String) -> Array[String]:
	deck.erase(card)
	offer.clear()
	if not cards.has(card):
		cards.append(card)
	var before := synergies.duplicate()
	var were := forms.duplicate()
	_add_up()
	return _since(before, were)


## The weapon becomes something else, and says which synergies that completed.
func change(to: String) -> Array[String]:
	var before := synergies.duplicate()
	evo = to
	_add_up()
	return _since(before, forms)


func _since(before: Array[String], were: Array[String]) -> Array[String]:
	var fresh: Array[String] = []
	for s: String in synergies:
		if not before.has(s):
			fresh.append(s)
	for f: String in forms:
		if not were.has(f):
			fresh.append(f)
	return fresh


## Takes an upgrade off again, back into the deck (the Die of Fates).
func unfit(card: String) -> void:
	cards.erase(card)
	deck.append(card)
	offer.clear()
	_add_up()


## The machine worked out anew. What makes sparks hit harder adds up, here and in `more_now` and `more_against`: 70% and
## 40% more are 110% more, not 138%. Multiplied through one another, eight good upgrades hit forty times as hard as the
## bare weapon (DEC-062). The same with how fast it attacks (`pace`). What makes a spark weaker still takes its share off.
func tune() -> void:
	gain = 0.0
	haste = 0.0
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
	homing = float(f.get("homing", 0.0))
	lob = float(f.get("lob", 0.0))
	rate = 1.0
	drones = 0
	thirst = 1.0
	shell_r = 0.0
	if frame == "star_mortar":
		shell_r = f["v"]["r"]
		shell_share = f["v"]["share"] * 0.01
		shell_size = size
		if alive("supernova"):
			shell_r += v("supernova", "more")
	if evo != "":
		_evolve()
	var own_arc := spread * (count - 1)
	weights.clear()
	for i in count:
		weights.append(1.0)
	if has("fork"):
		_more_sparks(v("fork", "more"), v("fork", "share") * 0.01)
	if has("fan"):
		_more_sparks(v("fan", "more"), v("fan", "share") * 0.01)
		spread *= 1.7
	if alive("hornets"):
		_more_sparks(v("hornets", "more"), v("hornets", "share") * 0.01)
	if has("needle"):
		pierce += int(v("needle", "n"))
	if alive("perpetual_saw"):
		pierce = 99
	if has("ricochet"):
		bounces += int(v("ricochet", "n"))
	if alive("pinball"):
		bounces += int(v("pinball", "n"))
	if has("lodestone"):
		homing += 5.5
	if alive("blind_seer"):
		homing *= 3.0
	if alive("haunting"):
		homing *= 2.0
		reach *= 1.0 + v("haunting", "far") * 0.01
	if has("sidewinder"):
		size *= 1.0 + v("sidewinder", "size") * 0.01
	if has("slug"):
		gain += v("slug", "dmg") * 0.01
		rate *= 1.0 - v("slug", "slow") * 0.01
		knock *= 1.8
	if has("overclock"):
		haste += v("overclock", "fast") * 0.01
	if has("long_coil"):
		reach *= 1.0 + v("long_coil", "far") * 0.01
		speed *= 1.0 + v("long_coil", "fast") * 0.01
	if has("big_bore"):
		size *= 2.0
		gain += v("big_bore", "dmg") * 0.01
	if has("glass_lens"):
		gain += v("glass_lens", "dmg") * 0.01
	if attuned("form_shape"):
		_more_sparks(v("form_shape", "more"), v("form_shape", "share") * 0.01)
	if has("pact"):
		_more_sparks(v("pact", "more"), v("pact", "share") * 0.01)
	if alive("signed_in_blood"):
		_more_sparks(v("signed_in_blood", "more"), v("signed_in_blood", "share") * 0.01)
	if alive("beehive"):
		_more_sparks(v("beehive", "more"), v("beehive", "share") * 0.01)
	if has("crank"):
		haste += minf(v("crank", "most"), (count - 1) * v("crank", "per")) * 0.01
	if has("hook"):
		gain += v("hook", "dmg") * 0.01
		knock = -maxf(2.0, knock * 1.5) * (2.0 if alive("knife_fight") else 1.0)
	if has("open_wound"):
		haste += v("open_wound", "fast") * 0.01
	if has("vow"):
		haste += v("vow", "fast") * 0.01
	if has("candle") and pays("candle") and not alive("eternal_flame"):
		thirst *= 2.0
	if alive("house_of_glass"):
		gain += v("house_of_glass", "dmg") * 0.01
	for c: String in ["cracked_core", "hungry", "blindfold", "candle", "vow"]:
		if has(c):
			gain += v(c, "dmg") * 0.01
	if style == "glass":
		gain += v("glass", "dmg") * 0.01
	if style == "blood":
		gain += v("blood", "dmg") * 0.01
	dmg *= 1.0 + Magitech.eased(gain, Magitech.HARD_PAST)
	if count > 1: # more sparks fly closer together, and not in a wider and wider fan
		spread = minf(spread, maxf(own_arc * 1.3, 13.0 if evo == "long_horn" else 26.0) / (count - 1))
	# Many sparks made one: none of them is lost, whatever gave it.
	var as_one := maxf(v("unison", "share") * 0.01 if has("unison") else 0.0, v("titan_fist", "share") * 0.01 if evo == "titan_fist" else 1.0 if evo == "great_pipe" else 0.0)
	weights.sort()
	weights.reverse()
	if as_one > 0.0 and count > 1:
		dmg *= weights.reduce(func(sum: float, x: float) -> float: return sum + x, 0.0) * as_one
		size *= minf(2.0, 1.0 + 0.12 * (count - 1))
		count = 1
		weights.assign([1.0])
	if style == "overseer":
		drones += int(v("overseer", "n"))
	if has("drone"):
		drones += 1
	if has("twin_drones"):
		drones += int(v("twin_drones", "n"))
	if has("foreman"):
		drones += int(v("foreman", "n"))
	if attuned("form_machine"):
		drones += int(v("form_machine", "n"))
	helper_dmg = 1.0 + v("master_key", "dmg") * 0.01 if has("master_key") else 1.0
	drone_share = v("tesla_swarm", "share") * 0.01 if alive("tesla_swarm") else v("drone", "share") * 0.01
	drone_every = 0.7 if style == "overseer" else 1.4
	if alive("machine_god"):
		drone_every *= 0.5
	if alive("long_shift"):
		drone_every /= 1.0 + v("long_shift", "fast") * 0.01
	saws = int(v("saw_halo", "n")) if has("saw_halo") else 0
	if alive("grand_design"):
		saws += int(v("grand_design", "n"))
	chain = int(f.get("chain", 0))
	chain_reach = v("arc", "r")
	if has("arc"):
		chain += int(v("arc", "n"))
	if has("conductor"):
		chain += int(v("conductor", "n"))
		chain_reach += v("conductor", "r")
	chain_share = v("superconductor" if alive("superconductor") else "arc", "share") * 0.01
	if evo == "grand_harp":
		chain += int(v("grand_harp", "n"))
		chain_share = maxf(chain_share, v("grand_harp", "share") * 0.01)
	colours = _palette()
	colour = colours[colours.size() - 1]


func _more_sparks(many: float, share := 1.0) -> void:
	count += int(many)
	for i in int(many):
		weights.append(share)


## What the spark at this place in a fan of so many does: those nearest the middle are the weapon's own.
func weight(i: int, of: int) -> float:
	var out := absf(i - (of - 1) * 0.5) * 2.0 # 0, 2, 4… or 1, 3, 5…: two at each, but for the one in the middle
	var rank := int(out) - (1 if i < (of - 1) * 0.5 else 0) if of % 2 == 1 else int(out) - (1 if i * 2 < of - 1 else 0)
	return weights[clampi(rank, 0, weights.size() - 1)]


## The colours of its sparks, one after another: one for each family of elements it has been given.
func _palette() -> Array[Color]:
	var out: Array[Color] = []
	for tag: String in ["fire", "frost", "storm", "rust", "mist", "curse"]:
		if cards.any(func(c: String) -> bool: return Magitech.CARDS[c]["tag"] == tag):
			out.append(Magitech.TAG_COLOURS[tag])
	if out.is_empty():
		out.append(Magitech.TAG_COLOURS["shape"])
	return out


func next_colour() -> Color:
	_turn += 1
	return colours[_turn % colours.size()]


## Whether its weapon may become something else now.
func may_evolve(p: Player) -> bool:
	return evo == "" and p.level >= Magitech.EVOLVES


## The weapon's own numbers, as what it has become. Upgrades come over these as they did over the first ones.
func _evolve() -> void:
	var d: Dictionary = Magitech.EVOLUTIONS[evo]
	var says: Dictionary = d["v"]
	var how: Dictionary = d["set"]
	count = int(how.get("count", count))
	pierce = int(how.get("pierce", pierce))
	lob = float(how.get("lob", lob))
	size *= float(how.get("size", 1.0))
	speed *= float(how.get("speed", 1.0))
	spread *= float(how.get("spread", 1.0))
	knock *= float(how.get("knock", 1.0))
	homing *= float(how.get("homing", 1.0))
	thirst = float(how.get("mist", 1.0))
	reach = float(says.get("reach", reach))
	rate *= (1.0 + float(says.get("fast", 0)) * 0.01) * (1.0 - float(says.get("slow", 0)) * 0.01)
	dmg *= 1.0 - float(says.get("less", 0)) * 0.01
	match evo:
		"star_rifle", "skybreaker", "long_horn": dmg *= 1.0 + float(says["dmg"]) * 0.01
		"prism_lens", "war_harp": dmg *= float(says["share"]) * 0.01
		"dragon_horn", "swarm_pipe": count += int(says["more"])
		"comet":
			shell_r = says["r"]
			shell_share = float(says["share"]) * 0.01
		"great_pipe":
			shell_r = says["r"]
			shell_share = float(says["share"]) * 0.01
			shell_size = size


## How hard a spark hits, over what it carries: all there is to add, with what it was made with.
func whole(p: Player, z: Zombie, besides := 0.0) -> float:
	return (1.0 + Magitech.eased(gain + besides + more_now(p) + (more_against(p, z) if z else 0.0), Magitech.HARD_PAST)) / (1.0 + Magitech.eased(gain, Magitech.HARD_PAST))


## Mist an attack draws, and whether there was enough. Without it the weapon still fires, but its sparks are weak
## (Magitech.DRY). It comes back as anyone's does, so whoever never stops firing runs dry in half a minute, sooner with
## faster attacks or the ability, and later with whatever brings Mist (DEC-062, DEC-064).
func draw_mist(p: Player) -> bool:
	var cost: float = Magitech.FRAMES[frame]["mist"] * thirst
	dry = p.mana < cost
	if dry and has("overdraft"): # it is paid in blood
		dry = false
		if pays("overdraft"):
			p.hp = maxf(minf(1.0, p.hp), p.hp - v("overdraft", "hp"))
		return true
	if not dry:
		p.mana -= cost
		if alive("clean_through"):
			if drew.size() > 30:
				drew.clear()
			drew[attacks] = [cost, {}]
	return not dry


## Mist given back all at once.
func sip(p: Player, mist: float) -> void:
	p.mana = minf(p.max_mana(), p.mana + mist)


## One more enemy hit by a spark of its own: with enough of them, what the attack drew comes back.
func through(p: Player, attack: int, id: int) -> void:
	if not drew.has(attack):
		return
	drew[attack][1][id] = true
	if (drew[attack][1] as Dictionary).size() >= int(v("clean_through", "n")):
		sip(p, drew[attack][0])
		drew.erase(attack)


## Mist that comes back each second over what anyone's does.
func spring(p: Player) -> float:
	var more := 0.0
	if alive("boiler"):
		more += minf(v("boiler", "most"), burning * v("boiler", "per")) * 0.01
	if alive("windmill") and Vector2(p.velocity.x, p.velocity.z).length() > 1.0:
		more += v("windmill", "fast") * 0.01
	if has("ebb_flow") and not MagitechDeeds.tide_in(self):
		more += v("ebb_flow", "times") - 1.0
	if alive("dynamo") and charge >= v("dynamo", "secs"):
		more += v("dynamo", "times") - 1.0
	var out := Player.MANA_REGEN * p.m("mana_regen") * more
	if alive("water_carriers"):
		out += MagitechianKit.seen_drones(self) * v("water_carriers", "mist")
	return out


## How hard it hits altogether just now, for what is not a spark of its own weapon.
func scale_now(p: Player) -> float:
	return 1.0 + Magitech.eased(more_now(p), Magitech.HARD_PAST)


## How much harder it hits this enemy just now.
func more_against(p: Player, z: Zombie) -> float:
	var k := 0.0
	var id := z.get_instance_id()
	var frozen := marked(id, "frozen")
	if has("pyre") and marked(id, "burn"):
		k += v("pyre", "dmg") * 0.01
	if has("icebreaker") and (frozen or marked(id, "slow")):
		k += (v("permafrost", "dmg") if frozen and alive("permafrost") else v("icebreaker", "dmg")) * 0.01
	if has("titan_drill") and (z.is_boss() or z.is_miniboss()):
		k += v("titan_drill", "dmg") * 0.01
	var off := p.global_position.distance_to(z.global_position)
	if has("far_sight") and off > v("far_sight", "far"):
		k += v("long_shot" if alive("long_shot") else "far_sight", "dmg") * 0.01
	if has("point_blank") and off < v("point_blank", "near") + z.body_radius():
		k += v("knife_fight" if alive("knife_fight") else "point_blank", "dmg") * 0.01
	if has("opening_note") and z.hp >= z.max_hp - 0.5:
		k += v("opening_note", "dmg") * 0.01
	if has("short_circuit") and (frozen or marked(id, "stunned")):
		k += v("short_circuit", "dmg") * 0.01
	if has("eyelid") and marked(id, "stone"):
		k += v("eyelid", "dmg") * 0.01
	if has("in_the_back") and behind(p, z):
		k += v("in_the_back", "dmg") * 0.01
	var sick := marked(id, "venom")
	if sick and attuned("form_rust"):
		k += v("form_rust", "dmg") * 0.01
	if sick and alive("horsemen") and marked(id, "burn") and marked(id, "slow"):
		k += v("horsemen", "dmg") * 0.01
	if has("corrode"):
		k += minf(corrode_most(), v("corrode", "per") * int((touched.get(id, {}) as Dictionary).get("rust", 0))) * 0.01
	return k + MagitechDeeds.more_against(p, z)


func corrode_most() -> float:
	return v("acid_rain", "most") if alive("acid_rain") else v("corrode", "most")


## And how much harder it hits anything: what winds up, runs down and piles up as the match goes on.
func more_now(p: Player) -> float:
	var k := 0.0
	if style == "motion":
		k += wind * v("motion", "dmg") * 0.01
	if has("metronome"):
		k += minf(metronome_most(), streak * v("metronome", "per")) * 0.01
	if has("harvest"):
		k += minf(v("grim_harvest", "most") if alive("grim_harvest") else v("harvest", "most"), souls * v("harvest", "per")) * 0.01
	if alive("last_stand") and p.hp < p.max_hp() * v("adrenal", "below") * 0.01:
		k += v("last_stand", "dmg") * 0.01
	if has("full_heart") and p.hp >= p.max_hp() * (v("serenity", "above") * 0.01 if alive("serenity") else 0.995):
		k += v("full_heart", "dmg") * 0.01
	if has("compound"):
		k += cards.size() * v("old_money" if alive("old_money") else "compound", "per") * 0.01
	if has("jack"):
		k += families() * v("jack", "per") * 0.01
	if has("kindling"):
		k += minf(v("kindling", "most"), burning * v("kindling", "per")) * 0.01
	if fury > 0.0:
		k += fury * 0.01
	if attuned("form_curse"):
		k += Magitech.of_family(cards, "curse") * v("form_curse", "per") * 0.01
	if attuned("form_legacy"):
		k += v("form_legacy", "all") * 0.01
	if has("hold_the_line"):
		k += minf(v("hold_the_line", "most"), crowd * v("hold_the_line", "per")) * 0.01
	if stance() == Stance.FLAME:
		k += v("three_stances", "dmg") * 0.01
	if alive("trailblazer") and Vector2(p.velocity.x, p.velocity.z).length() > 1.5:
		k += v("trailblazer", "dmg") * 0.01
	return k + MagitechDeeds.more_now(p)


## Three Stances: which it stands in now. It begins in Wind.
enum Stance {NONE = -1, WIND, STONE, FLAME}

func stance() -> int:
	return int(attacks / v("three_stances", "every")) % 3 if has("three_stances") else Stance.NONE


func families() -> int:
	var seen := {}
	for c: String in cards:
		seen[Magitech.CARDS[c]["tag"]] = true
	return Magitech.TAGS.size() if has("wild_card") and has("jack") else seen.size()


## Families there is only one upgrade of.
func lonely() -> int:
	var many := {}
	for c: String in cards:
		many[Magitech.CARDS[c]["tag"]] = int(many.get(Magitech.CARDS[c]["tag"], 0)) + 1
	return many.values().count(1)


func metronome_most() -> float:
	return v("drumroll" if alive("drumroll") else "metronome", "most")


func fury_most() -> float:
	return v("berserk" if alive("berserk") else "red_mist", "most")


## How much of a blow gets through, over what it would.
func hurt_scale(p: Player, attacker: Zombie) -> float:
	var k := 1.0
	if pays("open_wound"):
		k *= 1.0 + v("open_wound", "hurt") * 0.01
	if globe:
		k *= 1.0 - v("snow_globe", "less") * 0.01
	if attuned("form_body"):
		k *= 1.0 - v("form_body", "less") * 0.01
	if attuned("form_legacy"):
		k *= 1.0 - v("form_legacy", "all") * 0.01
	if stance() == Stance.STONE:
		k *= 1.0 - v("three_stances", "less") * 0.01
	if has("shield_wall") and attacker and in_front(p, attacker):
		k *= 1.0 - v("shield_wall", "less") * 0.01
	if alive("death_wish") and p.hp < p.max_hp() * v("adrenal", "below") * 0.01:
		k *= 1.0 - v("death_wish", "less") * 0.01
	if has("quarantine") and attacker and marked(attacker.get_instance_id(), "venom"):
		k *= 1.0 - v("quarantine", "less") * 0.01
	if attacker and attuned("form_frost") and (marked(attacker.get_instance_id(), "slow") or marked(attacker.get_instance_id(), "frozen")):
		k *= 1.0 - v("form_frost", "less") * 0.01
	return k


static func in_front(p: Player, z: Zombie) -> bool:
	var to := z.global_position - p.global_position
	return Vector2(to.x, to.z).normalized().dot(Vector2(-sin(p.yaw), -cos(p.yaw))) > 0.35


## Struck from behind: it is turned away from whoever fired.
static func behind(p: Player, z: Zombie) -> bool:
	var to := p.global_position - z.global_position
	return Vector2(to.x, to.z).normalized().dot(Vector2(sin(z.rotation.y), cos(z.rotation.y))) < -0.2


## How fast it attacks just now.
func pace(p: Player) -> float:
	var k := haste
	if has("adrenal") and p.hp < p.max_hp() * v("adrenal", "below") * 0.01:
		k += v("adrenal", "fast") * 0.01
	if has("forge_heat"):
		k += heat * v("forge_heat", "most") * 0.01
	if attuned("form_legacy"):
		k += v("form_legacy", "all") * 0.01
	if stance() == Stance.WIND:
		k += v("three_stances", "fast") * 0.01
	k += MagitechDeeds.faster(self)
	return (1.0 + Magitech.eased(k, Magitech.FAST_PAST)) * rate * (2.0 if overload_left > 0.0 else 1.0)


func crit_bonus() -> float:
	var chance := v("perfect_rhythm", "chance") if alive("perfect_rhythm") and in_time() else 0.0
	if alive("surgeon"):
		chance = maxf(chance, v("surgeon", "chance"))
	return maxf(0.0, chance - v("precision", "chance")) * 0.01


## The Metronome at its highest.
func in_time() -> bool:
	return has("metronome") and streak * v("metronome", "per") >= metronome_most()


func great_every() -> int:
	return every("thirteenth", "meteorite")


func freeze_every() -> int:
	return every("deep_freeze", "permafrost")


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
	count_on(id, "rust")


## One more of something on an enemy; how many that makes.
func count_on(id: int, what: String) -> int:
	if not touched.has(id):
		touched[id] = {}
	touched[id][what] = int(touched[id].get(what, 0)) + 1
	return touched[id][what]


func forget(id: int) -> void:
	touched.erase(id)


## The next drone fires at the nearest enemy it can see.
var _next_drone := 0


func kick_drone(p: Player) -> void:
	_next_drone = (_next_drone + 1) % drones
	var f := p.world.spark_field()
	var at := f.drone_at(p, _next_drone, drones)
	var was := p.world.begin_act(p)
	var prey := p.world.prey_point(at, MagitechianKit.DRONE_REACH, true)
	p.world.end_act(was)
	if prey == Vector3.INF:
		drone_left = 0.3
		return
	MagitechianKit.volley(f, p, at, (prey - at).normalized(), {"share": drone_share * helper_dmg, "helper": true})
	p.world.sfx_here("spark_shot", at, -17.0)
