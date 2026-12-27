class_name MagitechDeeds
## What the Magitechian's newer upgrades do (DEC-075): the second hundred, two more from every class, and those that
## only come by winning. The first hundred are in MagitechianKit, which calls these at the same moments: an attack, a
## spark that lands, a blow, a kill, the ability, the big shot, and as time goes by. Their numbers are read with
## MagitechRig.v, so a synergy that betters one is told in Magitech.SYNERGIES ("over") and nowhere else.

const BEND := 4.5 # how hard the sparks at the sides of an attack turn toward whatever is ahead


# --- Attacking

## Before an attack: what it has saved up, added to the rest of what makes it stronger.
static func ready(p: Player, opts: Dictionary) -> float:
	var r := p.rig
	var more := 0.0
	r.all_now = r.cuckoo
	if r.cuckoo:
		r.cuckoo = false
		opts["share"] *= r.v("cuckoo", "times")
	if r.missed:
		r.missed = false
		if r.has("second_try"):
			more += r.v("second_try", "dmg") * 0.01
	if r.stung_left > 0.0:
		r.stung_left = 0.0
		more += r.v("riposte", "dmg") * 0.01
		p.sfx("block", -10.0, 1.4)
	if r.caught:
		r.caught = false
		more += r.v("juggler", "dmg") * 0.01
	if r.has("scales"):
		more += r.scale_step * r.v("scales", "per") * 0.01
		r.scale_step += 1
		if r.scale_step >= int(r.v("scales", "n")):
			r.scale_step = 0
			MagitechianKit.volley(MagitechianKit.field(p), p, p.global_position + Vector3.UP * 1.1, Vector3.FORWARD, {"count": int(r.v("scales", "k")), "ring": true, "helper": true, "share": opts["share"]})
			p.sfx("spark_burst", -8.0, 1.5)
	if r.has("battery") and r.leaps >= int(r.v("battery", "n")):
		r.leaps = 0
		opts["share"] *= r.v("battery", "times")
		opts["bright"] = true
		p.sfx("thunder", -12.0, 1.6)
	if r.comes("hammer_blow"):
		more += r.v("hammer_blow", "dmg") * 0.01
		opts["hammer"] = true
		p.shake(0.3)
	return more


## What some attacks send out besides the weapon's own sparks.
static func besides(p: Player, _from: Vector3, dir: Vector3, _share: float) -> void:
	var r := p.rig
	var f := MagitechianKit.field(p)
	if r.has("icicles"):
		var held := f.wisps_of(p, "icicle")
		if held.size() >= int(r.v("icicles", "n")):
			for w in held:
				MagitechianKit._send(p, w, dir)
			p.sfx("ice_break", -12.0, 1.4)
	if r.comes("foreman"):
		for i in r.drones:
			r.kick_drone(p)
	if r.alive("earthquake") and r.attacks % int(r.v("earthquake", "every")) == 0:
		MagitechianKit.quake(p)
	r.all_now = false


# --- Landing

## How much harder one spark strikes one enemy, for what is only true of this spark.
static func spark_more(s: SparkField.Spark) -> float:
	return s.rig.v("fletching", "dmg") * 0.01 if s.fledged else 0.0


## And how many times as hard, for what is only true of this enemy now.
static func times(p: Player, s: SparkField.Spark, z: Zombie) -> float:
	var r := p.rig
	var id := z.get_instance_id()
	if r.has("shatter_point") and s.gen == 0 and r.marked(id, "frozen") and not r.marked(id, "cracked"):
		r.touch(id, "cracked", float(r.touched[id]["frozen"]))
		MagitechianKit.field(p).flash(z.centre(), 1.0, Magitech.TAG_COLOURS["frost"])
		p.world.sfx_here("ice_break", z.centre(), -8.0)
		return r.v("shatter_point", "times")
	return 1.0


## A spark struck. `spare`: what the blow had left over, if it killed.
static func landed(f: SparkField, s: SparkField.Spark, z: Zombie, at: Vector3, dmg: float, spare: float) -> void:
	var p := s.p
	var r := s.rig
	var id := z.get_instance_id()
	if spare > 0.0 and r.has("overflow"):
		_overflow(f, p, z, spare)
	if s.hammer and s.gen == 0:
		MagitechianKit.daze(p, z, r.v("hammer_blow", "secs"))
	if r.has("chord") and s.gen == 0 and s.attack > 0:
		_chord(f, s, z, dmg)
	if r.has("pickpocket") and not r.met.has(id):
		if r.met.size() > 300:
			r.met.clear()
		r.met[id] = true
		r.sip(p, r.v("pickpocket", "mist"))
	if r.has("pressure_points") and r.count_on(id, "points") >= int(r.v("pressure_points", "n")):
		r.touched[id]["points"] = 0
		MagitechianKit.daze(p, z, r.v("pressure_points", "secs"))
		z.mark(1.0 + r.v("pressure_points", "more") * 0.01, r.v("pressure_points", "long"))
		f.flash(z.centre(), 0.9, Magitech.colour("pressure_points"))
	if r.has("cloud"):
		r.cloud_on = z
	if r.alive("fizz") and s.gen == 0 and r.has("burst_cell"):
		for near: Zombie in p.world.zombies_near(at - Vector3.UP * 0.9, r.v("burst_cell", "r") + 0.6, 12):
			MagitechianKit.chill(p, near, r.v("fizz", "secs"))
			if not near.is_boss() and not near.is_miniboss():
				near.pull_to(Vector3(at.x, near.position.y, at.z))
	r.last_hit = id


## The chord of an attack: enough of its sparks in the same enemy.
static func _chord(f: SparkField, s: SparkField.Spark, z: Zombie, dmg: float) -> void:
	var r := s.rig
	var p := s.p
	if r.chord_of != s.attack:
		r.chord_of = s.attack
		r.chord_on.clear()
	var id := z.get_instance_id()
	var n := int(r.chord_on.get(id, 0)) + 1
	r.chord_on[id] = n
	if n != int(r.v("chord", "n")) or r.chord_rang == s.attack or not f.allow():
		return
	r.chord_rang = s.attack
	MagitechianKit.burst(f, p, z.centre(), r.v("chord", "r"), dmg * n * r.v("chord", "share") * 0.01, Color(1.0, 0.9, 0.55))
	p.world.sfx_here("storm_harp", z.centre(), -10.0)
	if r.alive("harmony"):
		r.sip(p, r.v("harmony", "mist"))
	if r.alive("battle_hymn"):
		p.heal(r.v("battle_hymn", "heal"))


static func _overflow(f: SparkField, p: Player, z: Zombie, spare: float) -> void:
	var r := p.rig
	var at := z.centre()
	var near := p.world.zombies_near(z.position, r.v("overflow", "r"), 30)
	near.erase(z)
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	for other: Zombie in near.slice(0, int(r.v("flood", "n")) if r.alive("flood") else 1):
		f.arc(at, other.centre(), Color(1.0, 0.86, 0.5))
		p.world.damage_zombie(other, spare, other.position - z.position, 1.5, other.centre(), false)


## Lightning leapt from one enemy to the next.
static func leapt(p: Player, from: Zombie, to: Zombie, attack: int) -> void:
	var r := p.rig
	if attack > 0 and r.leapt_on != attack:
		r.leapt_on = attack
		r.leaps += 1
	if r.has("magnetised") and is_instance_valid(from) and from != to and not to.is_boss() and not to.is_miniboss():
		to.pull_to(from.position)
		if r.alive("magnetar"):
			p.world.damage_zombie(to, r.v("magnetar", "dmg") * p.damage_multiplier(), Vector3.ZERO, 0.0, to.centre(), false)


## A spark the player fired came to its end without having hit anybody.
static func went_wide(s: SparkField.Spark) -> void:
	if s.attack > 0 and s.gen == 0 and not s.rig.landed.has(s.attack):
		s.rig.missed = true


# --- How hard, how fast

static func breath_held(r: MagitechRig) -> bool:
	return r.has("held_breath") and r.still >= r.v("held_breath", "secs")


static func more_now(p: Player) -> float:
	var r := p.rig
	var k := 0.0
	var full := p.mana / maxf(1.0, p.max_mana())
	if breath_held(r):
		k += r.v("held_breath", "dmg")
	if r.has("slow_burn"):
		k += minf(r.v("slow_burn", "most"), floorf(p.world.director.elapsed / 60.0) * r.v("slow_burn", "per"))
	if r.has("kite") and (not p.is_on_floor() or r.flown_left > 0.0):
		k += r.v("kite", "dmg")
	if r.gift_left > 0.0:
		k += r.v("parasite", "dmg")
	if r.has("brim") and full * 100.0 > r.v("brim", "above"):
		k += r.v("brim", "dmg")
	if r.has("dregs"):
		k += (1.0 - full) * r.v("dregs", "most")
	if r.alive("half_full"):
		k += r.v("half_full", "dmg")
	if r.has("unread"):
		k += r.deck.size() * r.v("unread", "per")
	if r.has("purist") and r.families() <= int(r.v("purist", "n")):
		k += r.v("purist", "dmg")
	if r.has("odd"):
		k += r.lonely() * r.v("odd", "per")
	k += r.tower
	if r.has("shoulder"):
		k += minf(r.v("shoulder", "most"), r.company * r.v("shoulder", "per"))
	if r.has("last_light"):
		k += (1.0 - p.hp / maxf(1.0, p.max_hp())) * r.v("last_light", "most")
	if r.has("known_ground"):
		k += minf(r.v("known_ground", "most"), floorf(r.known) * r.v("known_ground", "per"))
	if r.has("ebb_flow") and tide_in(r):
		k += r.v("ebb_flow", "dmg")
	if r.god_left > 0.0:
		k += r.v("small_god", "dmg")
	return k * 0.01


static func more_against(p: Player, z: Zombie) -> float:
	var r := p.rig
	var id := z.get_instance_id()
	var k := 0.0
	if r.has("footwork") and r.last_hit != 0 and r.last_hit != id:
		k += r.v("footwork", "dmg")
	if r.has("grudge") and r.hated == id:
		k += r.v("grudge", "dmg")
	return k * 0.01


## What it adds to how fast its owner attacks.
static func faster(r: MagitechRig) -> float:
	var k := 0.0
	if r.spurred_left > 0.0:
		k += r.v("spurs", "fast")
	if r.has("war_drums") and fmod(r.now, r.v("war_drums", "every")) < r.v("war_drums", "secs"):
		k += r.v("war_drums", "fast")
	return k * 0.01


static func tide_in(r: MagitechRig) -> bool:
	return fmod(r.now, r.v("ebb_flow", "secs") * 2.0) < r.v("ebb_flow", "secs")


# --- Being hurt

## A blow on its way in, after everything that wards it off: what is left of it.
static func soften(p: Player, dmg: float) -> float:
	var r := p.rig
	if r.iced:
		r.iced = false
		dmg *= 1.0 - r.v("frost_armour", "less") * 0.01
		p.sfx("ice_break", -6.0, 1.2)
	if r.has("stubborn"):
		dmg = minf(dmg, p.max_hp() * r.v("stubborn", "most") * 0.01)
	if r.has("borrowed"):
		var later := dmg * r.v("borrowed", "share") * 0.01
		r.owed += later
		r.owed_pace = r.owed / r.v("borrowed", "secs")
		dmg -= later
	return dmg


static func hurt(p: Player, attacker: Zombie, dmg: float) -> void:
	var r := p.rig
	var w := p.world
	var f := MagitechianKit.field(p)
	r.calm = 0.0
	if attacker:
		r.hated = attacker.get_instance_id()
	if r.has("riposte"):
		r.stung_left = r.v("riposte", "secs")
	if r.tower > 0.0 and r.pays("house_of_cards"):
		r.tower *= 0.5 if r.alive("steady_table") else 0.0
		p.sfx("spark_bounce", -4.0, 0.6)
	if r.has("reflection"):
		var was := w.begin_act(p)
		for z: Zombie in w.zombies_near(p.global_position, r.v("reflection", "r"), 16):
			w.damage_zombie(z, dmg * r.v("reflection", "times"), z.position - p.global_position, 3.0, z.centre(), false)
		w.end_act(was)
		w.fx_ring(p.global_position, r.v("reflection", "r"), Magitech.colour("reflection"))
	if r.has("vengeful"):
		_spirits(p, int(r.v("vengeful", "n")), r.v("vengeful", "dmg"), Magitech.colour("vengeful"))
	var left := p.hp / maxf(1.0, p.max_hp()) * 100.0
	if r.has("smoke") and left < r.v("smoke", "below") and r.smoke_rest <= 0.0:
		r.smoke_rest = r.v("smoke", "rest")
		p.invis_lockout = 0.0
		p.invis_left = maxf(p.invis_left, r.v("smoke", "secs"))
		w.fx_mist(p.global_position + Vector3.UP, 1.6)
		p.sfx("wraith", -6.0, 1.3)
	if r.has("reserves") and left < r.v("reserves", "below") and r.reserves_rest <= 0.0:
		r.reserves_rest = r.v("reserves", "rest")
		for i in int(r.v("reserves", "n")):
			_soldier(p, r.v("reserves", "secs"), TAU * i / r.v("reserves", "n"))
		p.sfx("war_horn", -8.0, 1.1)
		f.flash(p.global_position + Vector3.UP, 2.0, Magitech.colour("reserves"))


## Sparks out of the player that each hunt an enemy of their own.
static func _spirits(p: Player, n: int, dmg: float, col: Color) -> void:
	var f := MagitechianKit.field(p)
	for i in n:
		var a := TAU * i / n + randf()
		var s := MagitechianKit.spark(p, p.global_position + Vector3.UP * 1.2, Vector3(cos(a), 0.6, sin(a)) * 15.0, 60.0, dmg, 0.15)
		s.gen = 1
		s.foes = Net.puppets()
		s.hunts = true
		s.ghost = true
		s.homing = 9.0
		s.pierce = 0
		s.back = false
		s.lob = 0.0
		s.hop = false
		s.colour = col.lightened(0.25)
		f.add(s)


const SOLDIER := "mist_infantry"
static func _soldier(p: Player, secs: float, turn: float) -> void:
	var was := p.world.begin_act(p)
	p.world.spawn_ally(SOLDIER, p.global_position + Vector3(cos(turn), 0, sin(turn)) * 1.8, secs * p.m("ally_time"))
	p.world.end_act(was)
	p.world.fx_mist(p.global_position + Vector3(cos(turn), 0.8, sin(turn)) * 1.8, 1.0)


## It was healed.
static func healed(p: Player, amount: float) -> void:
	if p.rig.has("bad_medicine"):
		p.rig.dose += amount


# --- Killing

static func killed(p: Player, z: Zombie, burning: bool, poisoned: bool) -> void:
	var r := p.rig
	var w := p.world
	var f := MagitechianKit.field(p)
	var id := z.get_instance_id()
	r.met.erase(id)
	if r.has("ashes") and burning and z.position.distance_to(p.global_position) <= r.v("ashes", "r"):
		r.sip(p, r.v("ashes", "mist"))
		p.heal(r.v("ashes", "heal"))
	if r.has("toadstools") and poisoned:
		for i in int(r.v("enchanted_wood", "n")) if r.alive("enchanted_wood") else 1:
			var a := randf() * TAU
			var m := f.lay_mine(p, z.position + Vector3(cos(a), 0.0, sin(a)) * 0.8 * i, r.v("toadstools", "r"), r.v("toadstools", "dmg"), 20.0)
			if not m.is_empty():
				m["toxic"] = true
	if r.host == z:
		r.host = null
		r.gift_left = r.v("parasite", "secs")
		p.sfx("synergy", -10.0, 0.8)
		p.say("The Parasite has fed")
	if r.has("spurs"):
		r.spurred_left = r.v("spurs", "secs")
		p.add_magitech_buff("speed", r.v("spurs", "move") * 0.01, r.v("spurs", "secs"), "spurs")
	if r.has("phantom") and r.kills % int(r.v("phantom", "every")) == 0:
		_ride(p)
	if r.has("small_god") and r.kills % int(r.v("small_god", "every")) == 0:
		r.god_left = r.v("small_god", "secs")
		p.sfx("synergy", 0.0, 0.6)
		p.say("For a moment, a god")
		w.fx_rise(p.global_position, Magitech.colour("small_god"))
	if r.has("house_of_cards"):
		r.tower = minf(r.v("house_of_cards", "most"), r.tower + r.v("house_of_cards", "per"))
	if r.has("borrowed"):
		r.owed = maxf(0.0, r.owed - r.v("borrowed", "off"))
	if r.hated == id:
		r.hated = 0
		if r.has("grudge"):
			p.heal(r.v("grudge", "heal"))
	if r.has("reels") and r.kills % int(r.v("reels", "every")) == 0:
		_reels(p)


## Riders of light, side by side, through whoever is ahead.
static func _ride(p: Player) -> void:
	var r := p.rig
	var f := MagitechianKit.field(p)
	var ahead := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var side := ahead.cross(Vector3.UP)
	var n := int(r.v("phantom", "n"))
	for i in n:
		var s := MagitechianKit.spark(p, p.global_position + Vector3.UP * 0.9 + side * (i - (n - 1) * 0.5) * 1.5 - ahead * absf(i - (n - 1) * 0.5), ahead * 17.0, 24.0, r.v("phantom", "dmg"), 0.6)
		s.gen = 2
		s.chains = false
		s.pierce = 99
		s.bounces = 0
		s.back = false
		s.homing = 0.0
		s.weave = 0.0
		s.lob = 0.0
		s.hop = false
		s.foes = Net.puppets()
		s.colour = Magitech.colour("phantom").lightened(0.3)
		f.add(s)
	p.sfx("gallop", -2.0, 1.0)


static func _reels(p: Player) -> void:
	var r := p.rig
	var w := p.world
	var won := ["heal", "mist", "stars", "freeze"]
	won.shuffle()
	p.sfx("fit", -4.0, 1.3)
	for what: String in won.slice(0, int(r.v("jackpot", "n")) if r.alive("jackpot") else 1):
		match what:
			"heal":
				p.heal(r.v("reels", "heal"))
				p.say("The reels: health")
			"mist":
				r.sip(p, p.max_mana())
				p.say("The reels: Mist")
			"stars":
				p.say("The reels: falling stars")
				var near := w.zombies_near(p.global_position, 18.0, 40)
				near.shuffle()
				for i in int(r.v("reels", "k")):
					var at: Vector3 = near[i % near.size()].position if not near.is_empty() else p.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
					MagitechianKit.field(p).later.append({"z": null, "left": 0.1 + i * 0.2, "dmg": 0.0, "r": 0.0, "kind": "reel_star", "p": p, "at": at + Vector3.UP * 0.5})
			"freeze":
				p.say("The reels: frozen")
				var was := w.begin_act(p)
				for z: Zombie in w.zombies_near(p.global_position, r.v("reels", "r"), 24):
					MagitechianKit.freeze(p, z, r.v("reels", "secs"))
				w.end_act(was)
				w.fx_ring(p.global_position, r.v("reels", "r"), Magitech.TAG_COLOURS["frost"])


# --- The ability and the big shot

static func cast(p: Player) -> void:
	var r := p.rig
	_unwind(p, float(p.art_def()["cost"]))
	if r.has("fire_ring"):
		var secs := r.v("fire_ring", "secs")
		for i in 9:
			var a := TAU * i / 9.0
			var at := p.global_position + Vector3(cos(a), 0, sin(a)) * 2.7
			at.y = p.world.ground_at(at + Vector3.UP * 0.6)
			if absf(at.y - p.global_position.y) < 1.5:
				MagitechianKit._fire_at(p, at, secs, 1.1)
	if r.has("quick_study") and randf() * 100.0 < r.v("quick_study", "chance"):
		p.art_cd_left = 0.0
		p.sfx("fit", -6.0, 1.4)
		p.say("Ready again")


static func big_shot(p: Player) -> void:
	var r := p.rig
	_unwind(p, Magitech.GREAT_COST)
	if r.has("offering"):
		p.heal(r.v("offering", "heal"))
	if r.has("blueprint"):
		MagitechianKit._coil(p, r.v("blueprint", "secs"))
	if r.has("second_bell"):
		r.twin_left = r.v("second_bell", "wait")


## A wound spring pays for what was just used.
static func _unwind(p: Player, cost: float) -> void:
	if p.rig.sprung and cost > 0.0:
		p.rig.sprung = false
		p.rig.wound = 0.0
		p.rig.sip(p, cost)
		p.sfx("coil_set", -8.0, 1.4)


## How much harder its big shot hits.
static func offering(r: MagitechRig) -> float:
	return 1.0 + r.v("offering", "dmg") * 0.01 if r.has("offering") else 1.0


# --- As it goes

static func tick(p: Player, delta: float, pace: float) -> void:
	var r := p.rig
	var w := p.world
	var f := MagitechianKit.field(p)
	for clock: String in ["stung_left", "gift_left", "spurred_left", "god_left", "smoke_rest", "reserves_rest"]:
		var left: float = r.get(clock)
		if left > 0.0:
			r.set(clock, maxf(0.0, left - delta))
	if r.has("kite"):
		r.flown_left = r.v("kite", "secs") if not p.is_on_floor() else maxf(0.0, r.flown_left - delta)
	_walk(p, r, delta, pace)
	if r.owed > 0.0:
		var pay := minf(r.owed, r.owed_pace * delta)
		r.owed -= pay
		if p.guard_left <= 0.0:
			p.hp = maxf(minf(1.0, p.hp), p.hp - pay)
	if r.has("inner_peace"):
		r.calm += delta
		if r.calm >= r.v("inner_peace", "secs") and p.hp < p.max_hp() and r.due("peace", 1.0, delta):
			p.heal(r.v("inner_peace", "heal"))
	if r.dose >= 1.0:
		_medicine(p, r)
	if r.has("icicles") and r.due("icicle", r.v("icicles", "every"), delta) and f.wisps_of(p, "icicle").size() < int(r.v("icicles", "n")):
		var s := MagitechianKit.wisp(p, p.global_position + Vector3.UP * 2.0, r.v("icicles", "dmg"), "icicle")
		s.whim.assign(["frost"])
		s.colour = Magitech.TAG_COLOURS["frost"].lightened(0.2)
		f.add(s)
	if r.has("overbrim") and p.mana >= p.max_mana() - 0.5 and r.due("brim", r.v("overbrim", "every"), delta) and f.wisps_of(p).size() < int(r.v("overbrim", "n")):
		f.add(MagitechianKit.wisp(p, p.global_position + Vector3.UP * 1.4, r.v("overbrim", "dmg")))
	if r.has("cold_feet") and r.due("cold_feet", 0.3, delta):
		var cold := w.zombies_near(p.global_position, r.v("cold_feet", "r"), 24).filter(func(z: Zombie) -> bool: return r.marked(z.get_instance_id(), "slow")).size()
		if cold > 0:
			p.add_magitech_buff("speed", minf(r.v("cold_feet", "most"), cold * r.v("cold_feet", "per")) * 0.01, 0.5, "cold")
	if r.has("cloud"):
		_cloud(f, p, r, delta)
	if r.has("antidote") and r.due("antidote", r.v("antidote", "every"), delta):
		var sick := 0
		for id: int in r.touched:
			sick += int(r.marked(id, "venom"))
		if sick > 0 and p.hp < p.max_hp():
			p.heal(minf(r.v("antidote", "most"), sick * r.v("antidote", "heal")))
	if r.has("slow_poison") and r.due("slow_poison", 0.25, delta):
		_slow_poison(f, p, r)
	if r.has("backdraft") and r.due("backdraft", 0.2, delta):
		_backdrafts(f, p, r)
	if r.has("parasite") and r.due("parasite", 0.5, delta):
		_find_host(p, r)
	if r.has("cuckoo") and not r.cuckoo and r.due("cuckoo", r.v("cuckoo", "every"), delta):
		r.cuckoo = true
		p.sfx("clock_turn", -8.0, 1.5)
		f.flash(p.global_position + Vector3.UP * 1.9, 0.6, Color(1.0, 0.86, 0.5))
	if r.has("tin_guard") and r.due("tin_guard", r.v("tin_guard", "every"), delta):
		_soldier(p, r.v("tin_guard", "secs"), randf() * TAU)
		p.sfx("coil_set", -8.0, 0.8)
	if r.has("shoulder") and r.due("company", 0.3, delta):
		r.company = _company(f, p, r)
	if r.has("snares") and p.is_on_floor() and r.due("snare", r.v("snares", "every"), delta):
		var m := f.lay_mine(p, p.global_position, r.v("snares", "r"), r.v("poacher", "dmg") if r.alive("poacher") else 0.0, 30.0)
		if not m.is_empty():
			m["snare"] = r.v("snares", "secs")
	if r.has("juggernaut") and pace > 1.5 and r.due("bump", 0.1, delta):
		_bump(p, r)
	if r.has("sea_shell") and r.due("sea_shell", r.v("sea_shell", "every"), delta):
		p.ward(r.v("sea_shell", "hp"), r.v("sea_shell", "every"))
		p.sfx("tide_shell", -10.0, 1.1)
		w.fx_ring(p.global_position, 1.3, Magitech.colour("sea_shell"))
	if r.has("ebb_flow"):
		var here := tide_in(r)
		if here != r.tide_was:
			r.tide_was = here
			p.sfx("tide_shell", -14.0, 1.3 if here else 0.8)
	if r.twin_left > 0.0:
		r.twin_left -= delta
		if r.twin_left <= 0.0:
			f.greats.fire(p, Magitech.great_of(r.frame), r.v("second_bell", "share") * 0.01 * offering(r))
			p.sfx("wraith", -10.0, 1.6)


## What comes of walking, and of staying.
static func _walk(p: Player, r: MagitechRig, delta: float, pace: float) -> void:
	if r.has("wound_spring") and not r.sprung:
		r.wound += pace * delta
		if r.wound >= r.v("wound_spring", "far"):
			r.sprung = true
			p.sfx("coil_set", -14.0, 1.8)
	if r.has("shortcut"):
		r.road += pace * delta
		if r.road >= r.v("shortcut", "far"):
			r.road = 0.0
			p.art_cd_left = maxf(0.0, p.art_cd_left - r.v("shortcut", "secs"))
			p.path_art_cd_left = maxf(0.0, p.path_art_cd_left - r.v("shortcut", "secs"))
	if r.has("known_ground"):
		if r.home == Vector3.INF or r.home.distance_to(p.global_position) > r.v("known_ground", "r"):
			r.home = p.global_position
			r.known = 0.0
		r.known += delta


static func _medicine(p: Player, r: MagitechRig) -> void:
	var was := p.world.begin_act(p)
	var z := p.world.nearest_zombie(p.eye_position(), r.v("bad_medicine", "r"), false)
	if z:
		MagitechianKit.poison(p, z)
		MagitechianKit.field(p).arc(p.global_position + Vector3.UP * 1.2, z.centre(), Magitech.TAG_COLOURS["rust"])
		p.world.damage_zombie(z, r.dose * r.v("bad_medicine", "times"), Vector3.ZERO, 0.0, z.centre(), false)
	r.dose = 0.0
	p.world.end_act(was)


static func _cloud(f: SparkField, p: Player, r: MagitechRig, delta: float) -> void:
	var z: Zombie = r.cloud_on if is_instance_valid(r.cloud_on) else null
	if z == null or not z.is_alive():
		r.cloud_on = null
		return
	var over := z.centre() + Vector3.UP * 2.3
	if r.due("cloud_seen", 0.12, delta):
		f.flash(over + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 0.55, Color(0.5, 0.5, 0.7))
	if not r.due("cloud", r.v("cloud", "every"), delta):
		return
	f.arc(over, z.centre(), Magitech.TAG_COLOURS["storm"])
	if Net.active():
		Net.magi_arc(p.net_id(), over, z.centre())
	p.world.sfx_here("chain_lightning", z.centre(), -14.0)
	var dmg := r.v("cloud", "dmg") * p.damage_multiplier() * r.scale_now(p)
	if r.alive("cloudburst"):
		MagitechianKit.burst(f, p, z.centre(), r.v("cloudburst", "r"), dmg, Magitech.TAG_COLOURS["storm"])
	else:
		MagitechianKit._strike(p, z, dmg)


static func _slow_poison(f: SparkField, p: Player, r: MagitechRig) -> void:
	for id: int in r.touched.keys():
		if not r.touched.has(id) or not r.marked(id, "venom") or r.touched[id].has("wasted") or r.now - float(r.touched[id].get("sick_since", r.now)) < r.v("slow_poison", "secs"):
			continue
		var z := instance_from_id(id) as Zombie
		if z == null or not z.is_alive():
			continue
		r.touched[id]["wasted"] = true
		var big := z.is_boss() or z.is_miniboss()
		f.flash(z.centre(), 1.0, Magitech.TAG_COLOURS["rust"])
		MagitechianKit._strike(p, z, z.max_hp * r.v("slow_poison", "big" if big else "share") * 0.01 / Magitech.against(z))


static func _backdrafts(f: SparkField, p: Player, r: MagitechRig) -> void:
	for id: int in r.touched.keys():
		if not r.touched.has(id):
			continue
		var until := float(r.touched[id].get("burn", 0.0))
		if until <= 0.0 or until > r.now:
			continue
		r.touched[id]["burn"] = 0.0
		var z := instance_from_id(id) as Zombie
		if z != null and z.is_alive() and f.allow():
			MagitechianKit.burst(f, p, z.centre(), r.v("backdraft", "r"), r.v("backdraft", "dmg") * p.damage_multiplier() * r.scale_now(p), Magitech.TAG_COLOURS["fire"])


static func _find_host(p: Player, r: MagitechRig) -> void:
	if is_instance_valid(r.host) and r.host.is_alive():
		return
	r.host = null
	for z: Zombie in p.world.zombies_near(p.global_position, r.v("parasite", "r"), 60):
		if r.host == null or z.max_hp > r.host.max_hp:
			r.host = z
	if r.host:
		p.world.fx_ring(r.host.position, r.host.body_radius() + 0.7, Magitech.TAG_COLOURS["rust"])


## Whoever stands by its owner: Seekers, coils, those that fight for them, and other players.
static func _company(f: SparkField, p: Player, r: MagitechRig) -> int:
	var far := r.v("shoulder", "r")
	var n := MagitechianKit.seen_drones(r)
	for c: Dictionary in f.coils:
		n += int(c["p"] == p and (c["at"] as Vector3).distance_to(p.global_position) <= far + 1.5)
	for a in p.world.allies:
		n += int(not a.dead and a.global_position.distance_to(p.global_position) <= far)
	if not Net.pvp():
		for t: Target in p.world.players:
			n += int(t != p and not t.dead and t.global_position.distance_to(p.global_position) <= far)
	return n


static func _bump(p: Player, r: MagitechRig) -> void:
	var w := p.world
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(p.global_position, 2.6, 12):
		var id := z.get_instance_id()
		if r.marked(id, "bumped") or z.position.distance_to(p.global_position) > 1.25 + z.body_radius():
			continue
		r.touch(id, "bumped", r.now + r.v("juggernaut", "rest"))
		w.damage_zombie(z, r.v("juggernaut", "dmg") * p.damage_multiplier() * r.scale_now(p), z.position - p.global_position, 10.0, z.centre(), false)
		w.sfx_here("gauntlet", z.centre(), -10.0)
	w.end_act(was)


## Fitting one may bring another with it.
static func fitted(p: Player) -> void:
	var r := p.rig
	if r.has("lucky") and not r.deck.is_empty() and randf() * 100.0 < r.v("lucky", "chance"):
		var card: String = r.deck.pick_random()
		MagitechianKit.fit(p, card, false)
		if p.bot_peer == 0:
			p.say("Lucky: %s too" % Magitech.title(card))
			p.sfx("synergy", -6.0, 1.3)
