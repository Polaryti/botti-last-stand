class_name MagitechianKit
## The Magitechian in a fight (DEC-036). It has no profession: what it is, is what has been fitted to it
## (MagitechRig). Everything it does comes out as sparks, and every spark carries the whole machine, so
## upgrades meet each other in the air: a spark that splits, leaps and burns does all three at once.
##
## It fights with its own weapon and picks up no other (ClassDefs "own_weapon").
## Against other players only a spark somebody fired counts, not what splits, leaps or bursts from it.

const RIVAL_MOST := 1.3 # the most one attack can do to another player, over what the bare weapon would
const HELPER_KNOCK := 0.4
const DRONE_REACH := 16.0


static func is_one(p: Player) -> bool:
	return p.rig != null


static func field(p: Player) -> SparkField:
	return p.world.spark_field()


static func art(p: Player) -> Dictionary:
	var d: Dictionary = Magitech.CORES[p.rig.core]
	var free := p.rig.style == "conduit"
	var cd := float(d["cd"]) * (1.0 - p.rig.v("conduit", "less") * 0.01 if free else 1.0)
	if p.rig.alive("slip_away"):
		cd *= 1.0 - p.rig.v("slip_away", "less") * 0.01
	return {"name": d["name"], "cost": 0.0 if free else d["cost"], "cast": d["cast"], "cd": cd, "icon": d["icon"], "anim": "Spellcast_Shoot"}


# --- Attacking

## One attack with one of its own weapons. The player's cooldown is already set.
static func attack(p: Player, _d: Dictionary) -> void:
	var r := p.rig
	if r.style == "blood" and not r.alive("open_vein"):
		p.hp = maxf(1.0, p.hp - r.v("blood", "cost"))
	r.attacks += 1
	_judge(r, r.attacks - 1)
	var opts := {"attack": r.attacks, "share": 1.0}
	# What this one attack has saved up: added together, as everything that adds is (MagitechRig.tune).
	var more := MagitechDeeds.ready(p, opts)
	if not r.draw_mist(p):
		opts["share"] *= Magitech.DRY * 0.01
		opts["weak"] = true
		if r.dry_told < 2 and p.world.now > r.dry_said + 20.0:
			r.dry_told += 1
			r.dry_said = p.world.now
			p.say("Out of Mist: your sparks are weak")
	if r.style == "overseer":
		opts["share"] *= 1.0 - r.v("overseer", "less") * 0.01
	if r.style == "conduit":
		opts["share"] *= 1.0 - r.v("conduit", "weak") * 0.01
	if r.has("bad_penny"):
		if randf() < 0.5:
			# Nothing comes out. It does not count as a miss, nor spend what was saved up.
			r.landed[r.attacks] = true
			r.all_now = false
			p.sfx("spark_bounce", -9.0, 0.6)
			p.magitech_recoil(0.2)
			return
		opts["share"] *= r.v("bad_penny", "times")
	if r.has("dice"):
		var least := r.v("high_roller" if r.alive("high_roller") else "dice", "least")
		opts["share"] *= randf_range(least, r.v("dice", "most")) * 0.01
	if r.has("stutter"):
		opts["share"] *= 1.0 - r.v("stutter", "less") * 0.01
	if r.has("static"):
		var most := r.v("static", "most")
		var got := minf(most, r.charge * r.v("static", "per"))
		more += got * 0.01
		opts["full"] = got >= most - 0.5
	r.charge = 0.0
	if r.capacitor > 0:
		r.capacitor -= 1
		more += r.v("capacitor", "dmg") * 0.01
	if r.comes("thirteenth", "meteorite"):
		opts["share"] *= r.v("thirteenth", "times")
		opts["great"] = true
		p.shake(0.5)
	if r.has("cavalry_charge") and r.ridden >= r.v("cavalry_charge", "far"):
		r.ridden = 0.0
		r.charge_attack = r.attacks
		more += r.v("cavalry_charge", "dmg") * 0.01
		p.sfx("gallop", -6.0, 1.1)
		p.shake(0.35)
	if r.has("three_stances") and r.attacks % int(r.v("three_stances", "every")) == 0:
		if p.world.now - r.stance_said > 3.0: # (a quick weapon changes too often to be told each time)
			r.stance_said = p.world.now
			p.say(STANCES[r.stance()])
		p.sfx("relay", -14.0, 1.0 + 0.2 * r.stance())
	opts["share"] *= 1.0 + more
	opts["freeze"] = r.comes("deep_freeze", "permafrost")
	opts["knot"] = r.comes("gravity")
	opts["scorch"] = r.comes("scorch") or r.alive("comet_tail")
	opts["star"] = r.comes("fallen_star")
	var dir := p.world.assist_aim(p.camera.global_position, -p.camera.global_basis.z, r.reach)
	var from := muzzle(p, dir)
	if r.evo == "twin_sparks": # one barrel, and then the other
		from += p.camera.global_basis.x * (0.07 if r.attacks % 2 == 0 else -0.07) + Vector3.UP * 0.02
	volley(field(p), p, from, dir, opts)
	if r.has("echo"):
		r.echoes.append([r.v("echo", "wait"), opts["share"] * r.v("echo", "share") * 0.01, (int(r.v("endless_echo", "n")) if r.alive("endless_echo") else 1) + (int(r.v("choir", "n")) if r.alive("choir") else 0), r.v("echo", "wait")])
	if r.has("stutter"):
		r.echoes.append([STUTTER, opts["share"], int(r.v("stutter", "n")) - 1, STUTTER])
	if r.alive("high_noon") and r.in_time():
		r.echoes.append([STUTTER, opts["share"] * r.v("high_noon", "share") * 0.01, 1, STUTTER])
	_besides(p, from, dir, opts["share"])
	MagitechDeeds.besides(p, from, dir, opts["share"])
	p.magitech_recoil(float(Magitech.FRAMES[r.frame]["kick"]) * (1.8 if opts.get("great", false) else 1.0))
	var sound: String = {"spark_pistol": "spark_shot", "thunder_gauntlet": "gauntlet", "coil_lance": "coil_lance", "scatter_horn": "scatter_horn", "disc_thrower": "disc", "burning_lens": "lens", "star_mortar": "star_mortar", "mist_pipe": "mist_pipe", "storm_harp": "storm_harp"}[r.frame]
	p.sfx(sound, -9.0 if r.frame == "burning_lens" else -5.0, 0.62 if opts.get("great", false) else 0.78 if r.dry else randf_range(0.95, 1.06))
	p.magitech_noise(4.0 if r.frame == "burning_lens" else 9.0)


## Where what it fires leaves from.
static func muzzle(p: Player, dir: Vector3) -> Vector3:
	return p.camera.global_position + dir * 0.55 + p.camera.global_basis.x * 0.13 + Vector3.DOWN * 0.07


## What some attacks send out besides the weapon's own sparks.
static func _besides(p: Player, from: Vector3, dir: Vector3, share: float) -> void:
	var r := p.rig
	var f := field(p)
	if r.comes("firework", "grand_finale"):
		var n := int(r.v("grand_finale" if r.alive("grand_finale") else "firework", "n"))
		volley(f, p, p.global_position + Vector3.UP * 1.1, Vector3.FORWARD, {"count": n, "ring": true, "helper": true, "share": share})
		f.flash(p.global_position + Vector3.UP * 1.1, 1.8, r.colour)
		p.sfx("spark_burst", -5.0, 1.3)
	if r.comes("ball_lightning"):
		var b := spark(p, from, dir * 7.5, 20.0, 1.0, 0.42)
		b.ball = 0.1
		b.pierce = 99
		b.bounces = 0
		b.back = false
		b.gen = 2
		b.chains = false
		b.foes = Net.puppets()
		b.colour = Magitech.TAG_COLOURS["storm"]
		f.add(b)
		p.sfx("relay", -9.0, 0.7)
	if r.comes("loose_blade", "blade_dance"):
		var blades := int(r.v("knife_thrower", "n")) if r.alive("knife_thrower") else 1
		for i in blades:
			var c := spark(p, from, dir.rotated(Vector3.UP, randf_range(-0.15, 0.15) + (i - (blades - 1) * 0.5) * 0.3) * 22.0, 13.0, r.dmg * share * r.v("loose_blade", "share") * 0.01 * r.helper_dmg, 0.3)
			c.pierce = 99
			c.back = true
			c.disc = true
			c.gen = 1
			c.foes = Net.puppets()
			f.add(c)
		p.sfx("disc", -9.0, 1.15)
	if r.comes("dragon_breath", "dragon_heart"):
		_breathe(p, dir)
	if r.comes("arrow_rain"):
		for i in int(r.v("arrow_rain", "n")):
			var a := spark(p, from, (dir.rotated(Vector3.UP, (i - 1.5) * 0.35) + Vector3.UP * 0.55).normalized() * 22.0, 60.0, r.v("arrow_rain", "dmg"), 0.12)
			a.gen = 1
			a.foes = Net.puppets()
			a.hunts = true
			a.homing = 9.0
			a.pierce = 0
			a.back = false
			a.lob = 0.0
			a.hop = false
			a.colour = Magitech.colour("arrow_rain").lightened(0.3)
			f.add(a)
		p.sfx("bow", -7.0, 1.2)
	if r.comes("open_palm"):
		_shove(p, p.global_position, r.v("open_palm", "r"), r.v("open_palm", "dmg"))
		p.world.fx_ring(p.global_position, r.v("open_palm", "r"), Magitech.colour("open_palm"))
		p.sfx("gauntlet", -5.0, 0.75)
	for w in f.wisps_of(p):
		if _send(p, w, dir):
			break


## Everything within `r` of a place struck and thrown away from the player.
static func _shove(p: Player, at: Vector3, r: float, dmg: float, slow := 0.0) -> void:
	var was := p.world.begin_act(p)
	for z: Zombie in p.world.zombies_near(at, r, 16):
		if slow > 0.0:
			chill(p, z, slow)
		p.world.damage_zombie(z, dmg * p.damage_multiplier() * p.rig.scale_now(p), z.position - p.global_position, 9.0, z.centre(), false)
	on_master(p, at, r, dmg * p.damage_multiplier())
	p.world.end_act(was)


## What strikes everything round a place strikes the Puppeteer too (Titella), who is no enemy like the rest but a
## player: as much of it as a big shot does to one. Between players (All vs All, Teams) only sparks do harm.
static func on_master(p: Player, at: Vector3, r: float, dmg: float) -> void:
	if not Net.puppets():
		return
	for t: Target in p.world.rivals_near(at - Vector3.UP * 0.9, r + 0.6):
		if t.puppeteer:
			p.world.hit_rival(t, minf(GreatShots.RIVAL_MOST, dmg * GreatShots.RIVAL), p.global_position)


const STANCES := ["Wind", "Stone", "Flame"]


## The nearest thing for a wisp to hunt; without one it stays where it is.
static func _send(p: Player, w: SparkField.Spark, dir: Vector3) -> bool:
	var was := p.world.begin_act(p)
	var prey := p.world.prey_point(p.global_position, 24.0, false)
	p.world.end_act(was)
	if prey == Vector3.INF:
		return false
	w.wisp = false
	w.orbit = 0.0
	w.pierce = 0
	w.vel = (dir + Vector3.UP * 0.3).normalized() * 24.0
	w.left = 60.0
	w.homing = 12.0
	w.hunts = true
	w.foes = Net.puppets()
	w.ghost = true
	w.hit.clear()
	return true


## Fire out of the air ahead.
static func _breathe(p: Player, dir: Vector3) -> void:
	var r := p.rig
	var far := r.v("dragon_breath", "r")
	var ahead := Vector3(dir.x, 0, dir.z).normalized()
	var was := p.world.begin_act(p)
	for z: Zombie in p.world.zombies_near(p.global_position, far + 0.5, 16):
		var to := z.global_position - p.global_position
		to.y = 0.0
		if to.length() > 1.0 and to.normalized().dot(ahead) < 0.6:
			continue
		light(p, z)
		p.world.damage_zombie(z, r.v("dragon_breath", "dmg") * p.damage_multiplier() * r.scale_now(p), ahead, 1.5, z.centre(), false)
	p.world.end_act(was)
	var dirs: Array[Vector3] = []
	for i in 14:
		dirs.append(dir.rotated(Vector3.UP, randf_range(-0.6, 0.6)).rotated(p.camera.global_basis.x, randf_range(-0.15, 0.2)))
	var from := p.eye_position() + Vector3.DOWN * 0.3
	field(p).show_volley(from, dirs, 15.0, far, 0.34, Magitech.TAG_COLOURS["fire"], true)
	if Net.active():
		Net.magi_volley(p.net_id(), from, dirs, 15.0, far, 0.34, Magitech.TAG_COLOURS["fire"], true, false)
	p.sfx("blast", -7.0, 1.4)


## Sets an enemy on fire, and remembers that it did.
static func light(p: Player, z: Zombie) -> void:
	z.ignite(ZombieDefs.BURN_SECONDS)
	p.rig.touch(z.get_instance_id(), "burn", p.rig.now + ZombieDefs.BURN_SECONDS)


static func chill(p: Player, z: Zombie, secs: float) -> void:
	z.slow(secs)
	p.rig.touch(z.get_instance_id(), "slow", p.rig.now + secs)


static func freeze(p: Player, z: Zombie, secs: float) -> void:
	var r := p.rig
	if r.alive("absolute_zero"):
		secs += r.v("absolute_zero", "secs")
	z.freeze(secs)
	r.touch(z.get_instance_id(), "frozen", r.now + secs)
	r.touch(z.get_instance_id(), "slow", r.now + secs)
	if r.has("frost_armour") and not z.control_immune():
		r.iced = true


static func daze(p: Player, z: Zombie, secs: float) -> void:
	z.stun(secs)
	p.rig.touch(z.get_instance_id(), "stunned", p.rig.now + secs)


static func poison(p: Player, z: Zombie) -> void:
	var r := p.rig
	var dps := r.v("venom", "dps")
	var secs := r.v("venom", "secs")
	if r.has("virulence"):
		dps *= 1.0 + r.v("virulence", "more") * 0.01
		secs += r.v("virulence", "secs")
	z.add_dot(dps, secs)
	p.note_magitech_poison(dps)
	_sicken(p, z, secs)


## It is poisoned from now on, or still.
static func _sicken(p: Player, z: Zombie, secs: float) -> void:
	var r := p.rig
	var id := z.get_instance_id()
	var fresh := not r.marked(id, "venom")
	r.touch(id, "venom", r.now + secs)
	if fresh:
		r.touched[id]["sick_since"] = r.now
	if r.has("quarantine"):
		chill(p, z, secs)


## What a weapon that has become something else does to what it hits, and how much harder it hits it.
static func _evolved_hit(p: Player, s: SparkField.Spark, z: Zombie) -> float:
	var r := p.rig
	match r.evo:
		"titan_fist": daze(p, z, r.v("titan_fist", "secs"))
		"star_nail":
			daze(p, z, r.v("star_nail", "secs"))
			z.mark(1.0 + r.v("star_nail", "more") * 0.01, r.v("star_nail", "secs"))
		"hundred_hands":
			if s.attack > 0 and s.attack != r.healed and p.hp < p.max_hp():
				r.healed = s.attack
				p.heal(r.v("hundred_hands", "heal"))
		"skybreaker":
			return 1.0 + minf(r.v("skybreaker", "most"), maxi(0, s.hit.size() - 1) * r.v("skybreaker", "per")) * 0.01
		"sun_glass":
			r.stare = r.stare + 1 if r.stare_id == z.get_instance_id() else 0
			r.stare_id = z.get_instance_id()
			return 1.0 + minf(r.v("sun_glass", "most"), r.stare * r.v("sun_glass", "per")) * 0.01
	return 1.0


## A blow of its big shot: as hard as whatever makes its sparks hit harder makes it, with their fire, frost and blight.
static func smite(p: Player, z: Zombie, base: float, dir: Vector3, knock: float) -> void:
	var r := p.rig
	var was := p.world.begin_act(p)
	if r.has("ember"):
		light(p, z)
	if r.has("rime"):
		chill(p, z, r.v("rime", "secs"))
	if r.has("venom"):
		poison(p, z)
	var dmg := base * (1.0 + Magitech.eased(r.gain, Magitech.HARD_PAST)) * p.damage_multiplier() * p.m("spell_damage") * r.whole(p, z)
	p.world.damage_zombie(z, p.modify_damage(z, dmg), dir, knock, z.centre(), false)
	p.world.end_act(was)


## The big shot of its weapon (Magitech.GREATS).
static func great_def(p: Player) -> Dictionary:
	if p.rig == null or not p.weapon_def().get("magitech", false):
		return {}
	var g: Dictionary = Magitech.GREATS[Magitech.great_of(p.rig.frame)]
	return {"name": g["name"], "cost": Magitech.GREAT_COST, "cd": Magitech.GREAT_CD, "cast": 0.12, "icon": g["icon"], "anim": "Spellcast_Shoot"}


static func great_need(p: Player) -> String:
	if p.rig.frame == "storm_harp" and GreatShots.first_struck(p) == null and GreatShots.rival_ahead(p, 22.0) == null:
		return "Nothing in reach"
	return ""


static func cast_great(p: Player) -> void:
	var r := p.rig
	r.charge = 0.0
	field(p).greats.fire(p, Magitech.great_of(r.frame), MagitechDeeds.offering(r))
	MagitechDeeds.big_shot(p)
	p.magitech_recoil(3.0)
	p.shake(0.45)
	p.magitech_noise(16.0)


## The weapon becomes one of the two things it may.
static func evolve(p: Player, evo: String) -> void:
	var fresh := p.rig.change(evo)
	dress(p)
	tell(p)
	p.sfx("synergy", 0.0, 0.85)
	p.world.fx_rise(p.global_position, p.rig.colour)
	p.world.fx_ring(p.global_position, 3.5, p.rig.colour)
	if p.bot_peer == 0:
		p.say("Your %s is now %s" % [Magitech.title(p.rig.frame), Magitech.title(evo)])
	_announce(p, fresh)


## The Metronome: an attack all of whose sparks came to nothing starts the count again.
static func _judge(r: MagitechRig, last: int) -> void:
	if last <= 0 or not r.has("metronome"):
		return
	r.streak = r.streak + 1 if r.landed.has(last) else r.streak if r.alive("unshaken") else 0
	r.landed.erase(last)


## A volley from a place, in a direction. Opts: share (of the damage), attack, great, freeze, knot,
## scorch, full, helper (a drone's, a coil's, the ability's: no backfire, no Metronome), count, ring.
static func volley(f: SparkField, p: Player, from: Vector3, dir: Vector3, opts := {}) -> void:
	var r := p.rig
	var n: int = opts.get("count", r.count)
	if opts.get("helper", false) and not opts.has("count"):
		n = mini(n, 3)
	var share: float = opts.get("share", 1.0)
	var dirs: Array[Vector3] = []
	var ring: bool = opts.get("ring", false)
	for i in n:
		if ring:
			dirs.append(Vector3(cos(TAU * i / n), 0.03, sin(TAU * i / n)))
			continue
		var turn := (i - (n - 1) * 0.5) * r.spread
		var way := dir.rotated(Vector3.UP, deg_to_rad(turn))
		if r.frame == "scatter_horn":
			way = way.rotated(way.cross(Vector3.UP).normalized(), deg_to_rad(randf_range(-4.0, 4.0)))
		if r.has("blindfold"):
			var off := deg_to_rad(r.v("blindfold", "off"))
			way = way.rotated(Vector3.UP, randf_range(-off, off))
		if r.lob > 0.0:
			way += Vector3.UP * 0.16
		dirs.append(way)
	if r.has("backfire") and not opts.get("helper", false) and not ring:
		dirs.append(Vector3(-dir.x, dir.y * 0.3, -dir.z).normalized())
	var big := r.size * (3.0 if opts.get("great", false) else 1.5 if opts.get("bright", false) else 1.0) * (0.7 if opts.get("weak", false) else 1.0) * (2.0 if r.god_left > 0.0 else 1.0)
	var quick := r.speed * (2.0 if MagitechDeeds.breath_held(r) else 1.0)
	# The sparks at the sides close on whatever is ahead: they flew past it, and an upgrade that gave more of them did
	# less harm than none at all (DEC-075, LL-175).
	var fanned := n > 1 and not ring and (n > int(Magitech.FRAMES[r.frame]["count"]) or r.evo in ["twin_discs", "prism_lens", "war_harp"])
	for i in dirs.size():
		var s := spark(p, from, dirs[i] * quick, r.reach, r.dmg * share * (r.weight(i, n) if not opts.has("count") and i < n else 1.0), big)
		if fanned and i < n and absf(i - (n - 1) * 0.5) > 0.1:
			s.homing = maxf(s.homing, MagitechDeeds.BEND * maxf(1.0, quick / 40.0))
		s.hammer = opts.get("hammer", false)
		s.attack = opts.get("attack", 0)
		s.freeze = opts.get("freeze", false)
		s.knot = opts.get("knot", false) and i == 0
		s.scorch = opts.get("scorch", false)
		s.star = opts.get("star", false) and i == 0
		s.full = opts.get("full", false)
		s.foes = not opts.get("helper", false) or ring or Net.puppets()
		if r.has("prism"):
			var kinds := ["fire", "frost", "rust", "storm"]
			kinds.shuffle()
			s.whim.assign(kinds.slice(0, int(r.v("rainbow", "n")) if r.alive("rainbow") else 2 if r.alive("chameleon") else 1))
			s.colour = Magitech.TAG_COLOURS[s.whim[0]]
		if opts.has("colour"):
			s.colour = opts["colour"]
		if opts.get("weak", false):
			s.colour = s.colour.darkened(0.45)
		f.add(s)
	if Net.active():
		Net.magi_volley(p.net_id(), from, dirs, quick, r.reach, big, r.colour, r.pierce > 0, r.frame == "disc_thrower")


static func spark(p: Player, at: Vector3, vel: Vector3, reach: float, dmg: float, size: float) -> SparkField.Spark:
	var r := p.rig
	var s := SparkField.Spark.new()
	s.p = p
	s.rig = r
	s.at = at
	s.vel = vel
	s.left = reach
	s.dmg = dmg
	s.size = size
	s.pierce = r.pierce
	s.bounces = r.bounces
	s.back = r.returning
	s.homing = r.homing
	s.ghost = r.has("ghost")
	s.weave = 1.1 if r.has("sidewinder") else 0.0
	s.colour = r.next_colour()
	s.disc = r.frame == "disc_thrower"
	s.lob = r.lob
	s.shell = r.shell_r > 0.0
	if r.has("hop"):
		s.hop = true
		s.lob = maxf(s.lob, 11.0)
	return s


## One thrown off by another: smaller, weaker, and it does not come back or tie knots.
static func shard(s: SparkField.Spark, at: Vector3, dir: Vector3, share: float, reach: float) -> SparkField.Spark:
	var c := spark(s.p, at, dir * minf(s.rig.speed, 34.0), reach, s.dmg * share, maxf(0.07, s.size * 0.7))
	c.gen = s.gen + 1
	c.attack = s.attack
	c.pierce = mini(s.rig.pierce, 1)
	c.bounces = mini(s.rig.bounces, 1)
	c.back = false
	c.weave = 0.0
	c.disc = false
	c.shell = false
	c.hop = false
	c.lob = 0.0
	c.whim = s.whim
	c.foes = Net.puppets()
	c.colour = s.colour
	c.hit = s.hit.duplicate()
	return c


# --- Landing

static func land(f: SparkField, s: SparkField.Spark, z: Zombie, at: Vector3) -> void:
	var p := s.p
	var r := s.rig
	var w := p.world
	var id := z.get_instance_id()
	var was := w.begin_act(p)
	var rolled := minf(r.v("snowball", "most"), s.flown * r.v("snowball", "per")) * 0.01 if r.has("snowball") else 0.0
	var dmg := s.dmg * p.damage_multiplier() * p.m("spell_damage") * r.whole(p, z, rolled + MagitechDeeds.spark_more(s)) * MagitechDeeds.times(p, s, z)
	if s.orbit > 0.0:
		dmg *= 1.2 if r.alive("planets") else 0.6
	if s.hang > 0.0:
		dmg *= r.v("moon_disc", "share") * 0.01
	if s.gen == 0 and r.evo != "":
		dmg *= _evolved_hit(p, s, z)
	var luck := r.crit_bonus()
	if (luck > 0.0 and randf() < luck) or (r.alive("overture") and z.hp >= z.max_hp - 0.5 and s.gen == 0):
		dmg *= 2.0
	if s.attack > 0:
		r.landed[s.attack] = true
		if r.landed.size() > 60:
			r.landed.clear()
	var dir := s.vel.normalized()
	# What it does to whatever it touches, before the blow: a dying enemy keeps it.
	var was_burning := r.marked(id, "burn")
	var was_cold := r.marked(id, "slow")
	var was_sick := r.marked(id, "venom")
	if r.has("ember") or s.whim.has("fire") or r.evo == "dragon_horn":
		light(p, z)
	if r.has("rime") or s.whim.has("frost"):
		chill(p, z, r.v("rime", "secs"))
	if r.has("venom") or s.whim.has("rust"):
		poison(p, z)
	if s.freeze:
		freeze(p, z, r.v("deep_freeze", "secs"))
	if r.has("numb") and was_cold and r.count_on(id, "numb") >= int(r.v("numb", "n")):
		r.touched[id]["numb"] = 0
		freeze(p, z, r.v("numb", "secs"))
	if r.has("rod"):
		z.mark(1.0 + r.v("rod", "more") * 0.01, r.v("rod", "secs"))
	if r.has("corrode"):
		r.rust(id)
	var big := z.is_boss() or z.is_miniboss()
	var splits := r.has("ruin") and s.gen == 0 and r.count_on(id, "ruin") >= int(r.v("ruin", "every"))
	if splits:
		r.touched[id]["ruin"] = 0
	if r.has("reaper") and not big and z.hp - dmg < z.max_hp * r.reaper_below():
		dmg = maxf(dmg, z.hp + 1.0)
	var steam := r.alive("steam_burst") and r.marked(id, "burn") and r.marked(id, "slow") and not r.marked(id, "steamed")
	var spot := z.centre()
	if r.has("golden_scissors") and r.snip <= 0.0:
		r.snip = r.v("golden_scissors", "every")
		dmg += z.max_hp * r.v("golden_scissors", "big" if big else "share") * 0.01 / Magitech.against(z)
		w.fx_blast(spot, 0.9, Color(1.0, 0.85, 0.4, 0.5))
		w.sfx_here("scissors_snip", spot, -6.0)
	if r.has("tangled_threads"):
		_tugs(f, p, z, dmg)
	if r.has("black_powder") and s.gen < 2:
		r.touch(id, "powdered", r.now + r.v("black_powder", "every") * 2.0)
		r.touched[id]["powder"] = mini(int(r.v("black_powder", "most")), int(r.touched[id].get("powder", 0)) + 1)
	var blow := p.modify_damage(z, dmg)
	var spare := blow * Magitech.against(z) - z.hp
	w.damage_zombie(z, blow, dir, 11.0 if (s.attack == r.charge_attack or s.hammer) and s.gen == 0 else r.knock * (1.0 if s.gen == 0 else HELPER_KNOCK), at, false)
	r.hits += 1
	MagitechDeeds.landed(f, s, z, at, dmg, spare)
	if s.gen == 0 and s.attack > 0:
		r.through(p, s.attack, id)
	if splits:
		burst(f, p, spot, r.v("ruin", "r"), r.v("ruin", "dmg") * p.damage_multiplier(), Magitech.colour("ruin"), true)
	if r.has("rising_tide") and s.gen == 0:
		r.tide += 1
		if r.tide >= int(r.v("rising_tide", "every")):
			r.tide = 0
			_wave(p)
	if r.has("fuse") and s.gen < 2:
		f.after(z, r.v("fuse", "secs"), dmg if r.alive("chain_reaction") else dmg * r.v("fuse", "share") * 0.01, r.v("fuse", "r") + (r.v("chain_reaction", "r") if r.alive("chain_reaction") else 0.0), "fuse", p)
	if r.has("late_thunder") and s.gen < 2:
		f.after(z, r.v("late_thunder", "secs"), dmg * r.v("late_thunder", "share") * 0.01, r.v("storm_front", "r") if r.alive("storm_front") else 0.0, "thunder", p)
	if r.has("doom"):
		if not r.marked(id, "doom"):
			r.touch(id, "doom", r.now + r.v("doom", "secs"))
			r.touched[id]["owed"] = 0.0
			f.after(z, r.v("doom", "secs"), 0.0, 0.0, "doom", p)
		r.touched[id]["owed"] = float(r.touched[id].get("owed", 0.0)) + dmg
	if r.has("flare") and was_burning and not r.marked(id, "flared") and f.allow():
		var how := "inferno" if r.alive("inferno") else "flare"
		r.touch(id, "flared", r.now + r.v("flare", "rest"))
		burst(f, p, spot, r.v(how, "r"), r.v(how, "dmg") * p.damage_multiplier(), Magitech.TAG_COLOURS["fire"])
	if r.has("brittle") and was_cold and s.gen < 2:
		_scatter(f, s, at, int(r.v("diamond_dust" if r.alive("diamond_dust") else "brittle", "n")), r.v("brittle", "share") * 0.01, Magitech.TAG_COLOURS["frost"], false)
	if r.has("spores") and was_sick and s.gen < 2:
		_scatter(f, s, at, int(r.v("fairy_ring" if r.alive("fairy_ring") else "spores", "n")), r.v("spores", "share") * 0.01, Magitech.TAG_COLOURS["rust"], true)
	if r.has("siphon") and r.hits % int(r.v("siphon", "every")) == 0:
		if p.hp < p.max_hp():
			p.heal(r.v("siphon", "heal") * (2.0 if r.alive("blood_engine") else 1.0))
		if r.alive("deep_well"):
			r.sip(p, r.v("deep_well", "mist"))
	if steam and f.allow():
		r.touch(id, "steamed", r.now + r.v("steam_burst", "rest"))
		burst(f, p, spot, r.v("steam_burst", "r"), r.v("steam_burst", "dmg") * p.damage_multiplier(), Color(0.85, 0.95, 1.0))
	if s.full and r.alive("skyfall") and f.allow():
		s.full = false
		w.flash_bolt(spot)
		w.sfx_here("thunder", spot, -8.0)
		burst(f, p, spot, r.v("skyfall", "r"), r.v("skyfall", "dmg") * p.damage_multiplier(), Magitech.TAG_COLOURS["storm"])
	if r.has("burst_cell") and s.gen < 2 and f.allow():
		var reach := r.v("burst_cell", "r") + (r.v("napalm", "r") if r.alive("napalm") else 0.0)
		burst(f, p, at, reach, s.dmg * r.v("burst_cell", "share") * 0.01 * p.damage_multiplier(), s.colour, false, z, r.alive("napalm"))
	if (r.chain > 0 or s.whim.has("storm")) and s.gen < 2 and s.chains and f.allow():
		_leap(f, s, z, dmg)
	if r.has("splitter") and s.gen < 2:
		var n := int(r.v("splitter", "n"))
		for i in n:
			var way := dir.rotated(Vector3.UP, deg_to_rad(lerpf(-48.0, 48.0, i / maxf(1.0, n - 1.0))))
			var c := shard(s, at, Vector3(way.x, 0.0, way.z).normalized(), r.v("splitter", "share") * 0.01, 9.0)
			if c.gen > 1:
				break
			f.add(c)
	w.end_act(was)


## Tangled Threads: they tie up whoever is nearest.
static func _tie_up(f: SparkField, p: Player) -> bool:
	var r := p.rig
	var w := p.world
	var near := w.zombies_near(p.global_position, r.v("tangled_threads", "r"), 40)
	if near.size() < 2:
		return false
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.position.distance_squared_to(p.global_position) < b.position.distance_squared_to(p.global_position))
	r.tied.clear()
	for z: Zombie in near.slice(0, int(r.v("tangled_threads", "n"))):
		r.tied.append(z)
	r.tied_left = r.v("tangled_threads", "secs")
	_show_threads(f, p)
	w.sfx_here("tangle_drop", r.tied[0].centre(), -8.0)
	return true


static func _tied_now(r: MagitechRig) -> Array[Zombie]:
	r.tied = r.tied.filter(func(z: Variant) -> bool: return is_instance_valid(z) and (z as Zombie).is_alive())
	return r.tied


const THREAD := Color(1.0, 0.42, 0.36)
static func _show_threads(f: SparkField, p: Player) -> void:
	var tied := _tied_now(p.rig)
	for i in tied.size() - 1:
		f.arc(tied[i].centre(), tied[i + 1].centre(), THREAD, 0.35)
		if Net.active() and i == 0:
			Net.magi_arc(p.net_id(), tied[i].centre(), tied[i + 1].centre())


## A blow to one that is tied, felt by the others.
static func _tugs(f: SparkField, p: Player, z: Zombie, dmg: float) -> void:
	var r := p.rig
	if r.tied_left <= 0.0 or not r.tied.has(z) or not f.allow():
		return
	for other: Zombie in _tied_now(r).duplicate():
		if other != z:
			f.arc(z.centre(), other.centre(), THREAD)
			p.world.damage_zombie(other, dmg * r.v("tangled_threads", "share") * 0.01, Vector3.ZERO, 0.0, other.centre(), false)


## Rising Tide: a wave from the player's feet, ahead.
static func _wave(p: Player) -> void:
	var r := p.rig
	var w := p.world
	var far := r.v("rising_tide", "r")
	var ahead := Vector3(-sin(p.yaw), 0, -cos(p.yaw))
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(p.global_position, far, 20):
		var to := z.position - p.global_position
		to.y = 0.0
		if to.length() > 1.2 and to.normalized().dot(ahead) < 0.35:
			continue
		chill(p, z, r.v("rising_tide", "secs"))
		w.damage_zombie(z, r.v("rising_tide", "dmg") * p.damage_multiplier() * r.scale_now(p), ahead, 9.0, z.centre(), false)
	w.end_act(was)
	for k: float in [0.3, 0.65, 1.0]:
		var at := p.global_position + ahead * far * k
		w.fx_water(Vector3(at.x, w.ground_at(at + Vector3.UP), at.z), 1.2 + k)
	p.sfx("tide_shell", -4.0, 0.9)


## Pieces that fly off what was hit, every way; `hunting`: each after another enemy.
static func _scatter(f: SparkField, s: SparkField.Spark, at: Vector3, n: int, share: float, col: Color, hunting: bool) -> void:
	var turn := randf() * TAU
	for i in n:
		var c := shard(s, at, Vector3(cos(turn + TAU * i / n), 0.12, sin(turn + TAU * i / n)).normalized(), share, 30.0 if hunting else 6.0)
		c.gen = 2
		c.chains = false
		c.colour = col
		if hunting:
			c.vel = c.vel.normalized() * 13.0
			c.homing = 7.0
			c.hunts = true
			c.pierce = 0
		f.add(c)


## What was due to an enemy (SparkField.after) comes. `z` is null when it is already dead.
static func comes_due(f: SparkField, l: Dictionary, z: Zombie) -> void:
	var p: Player = l["p"]
	var r := p.rig
	var at: Vector3 = l["at"]
	match str(l["kind"]):
		"fuse":
			burst(f, p, at, l["r"], l["dmg"], Color(1.0, 0.72, 0.3))
		"thunder":
			f.arc(at + Vector3.UP * 7.0, at, Magitech.TAG_COLOURS["storm"])
			if Net.active():
				Net.magi_arc(p.net_id(), at + Vector3.UP * 7.0, at)
			p.world.sfx_here("chain_lightning", at, -12.0)
			if l["r"] > 0.0:
				burst(f, p, at, l["r"], l["dmg"], Magitech.TAG_COLOURS["storm"])
			elif z != null:
				_strike(p, z, l["dmg"])
		"doom":
			if z != null:
				var id := z.get_instance_id()
				var owed := float((r.touched.get(id, {}) as Dictionary).get("owed", 0.0)) * r.v("midnight" if r.alive("midnight") else "doom", "share") * 0.01
				f.flash(at, 1.3, Magitech.TAG_COLOURS["mist"])
				p.world.sfx_here("synergy", at, -16.0)
				_strike(p, z, owed)
		"star":
			_star(f, p, at, "star_rain")
		"reel_star":
			_star(f, p, at, "reels")
		"shell":
			burst(f, p, at, l["r"], l["dmg"], Color(1.0, 0.72, 0.3), true)
		"star_bit":
			burst(f, p, at, l["r"], l["dmg"], Color(1.0, 0.86, 0.5))


static func _strike(p: Player, z: Zombie, dmg: float) -> void:
	var was := p.world.begin_act(p)
	p.world.damage_zombie(z, dmg, Vector3.ZERO, 0.0, z.centre(), false)
	p.world.end_act(was)


## A ball of lightning, twice a second.
static func ball_strikes(f: SparkField, s: SparkField.Spark) -> void:
	var p := s.p
	var r := s.rig
	var how := "thunderball" if r.alive("thunderball") else "ball_lightning"
	var was := p.world.begin_act(p)
	for z: Zombie in p.world.zombies_near(s.at - Vector3.UP, r.v(how, "r"), 8):
		f.arc(s.at, z.centre(), Magitech.TAG_COLOURS["storm"])
		p.world.damage_zombie(z, r.v(how, "dmg") * p.damage_multiplier() * r.scale_now(p), Vector3.ZERO, 0.0, z.centre(), false)
	on_master(p, s.at, r.v(how, "r"), r.v(how, "dmg") * p.damage_multiplier())
	p.world.end_act(was)


## A spark touched the ground, and goes on.
static func skips(f: SparkField, s: SparkField.Spark) -> void:
	var p := s.p
	var r := s.rig
	if p == null or not f.allow():
		return
	burst(f, p, s.at + Vector3.UP * 0.4, r.v("hop", "r"), s.dmg * r.v("hop", "share") * 0.01 * p.damage_multiplier() * r.whole(p, null), s.colour)
	if r.alive("volcano") and s.gen == 0:
		_fire_at(p, s.at, r.v("volcano", "secs"))


## Hot Soles: how far apart its embers lie, and how wide each is. (They were whole fires as tall as a man, 1.6 m each
## way: "a very large trail of fire, which is visually distracting", Mario.)
const EMBER_EVERY := 1.5
const EMBER_SIZE := 0.85

static func _fire_at(p: Player, at: Vector3, secs: float, size := 1.6) -> void:
	var was := p.world.begin_act(p)
	p.world.drop_poison(at, true, secs, size)
	p.world.end_act(was)


## Lightning from one enemy to the next.
static func _leap(f: SparkField, s: SparkField.Spark, first: Zombie, dmg: float) -> void:
	var p := s.p
	var r := s.rig
	var from := first.centre()
	var last := first
	var before := first # and whom it struck before that
	var back := 1 if r.evo == "grand_harp" or r.alive("power_chord") else 0 # times it may leap back to whoever it came from
	var struck := {first.get_instance_id(): true}
	var share := r.chain_share
	for i in maxi(r.chain, 1 if s.whim.has("storm") else 0):
		var next: Zombie = null
		var near := r.chain_reach
		for z: Zombie in p.world.zombies_near(from - Vector3.UP, r.chain_reach + 1.0, 24):
			var d := z.centre().distance_to(from)
			if not struck.has(z.get_instance_id()) and d < near:
				near = d
				next = z
		if next == null and back > 0:
			back -= 1
			next = before if is_instance_valid(before) and before.is_alive() else last if is_instance_valid(last) and last.is_alive() else null
		if next == null:
			return
		var id := next.get_instance_id()
		struck[id] = true
		var to := next.centre()
		f.arc(from, to, Magitech.TAG_COLOURS["storm"])
		if Net.active() and i == 0:
			Net.magi_arc(p.net_id(), from, to)
		if r.alive("superconductor") and r.marked(id, "slow"):
			daze(p, next, r.v("superconductor", "secs"))
		# The lightning carries what the spark does.
		if r.has("ember"):
			light(p, next)
		if r.has("rime"):
			chill(p, next, r.v("rime", "secs"))
		if r.has("venom"):
			poison(p, next)
		p.world.damage_zombie(next, dmg * share, to - from, 0.4, to, false)
		MagitechDeeds.leapt(p, last, next, s.attack)
		before = last
		last = next
		from = to + (Vector3.UP * 1.6 if back > 0 and from.is_equal_approx(to) else Vector3.ZERO)
	if r.hits % 3 == 0:
		p.world.sfx_here("chain_lightning", from, -13.0)


## The Eyelid: what stays under the sight long enough is stone. It looks ten times a second, and forgives an enemy as
## wide as itself and a hand more, as a thumb is not a mouse.
const STARE_FAR := 26.0

static func _stare(p: Player, r: MagitechRig, delta: float) -> void:
	r.eye_rest = maxf(0.0, r.eye_rest - delta)
	r.eye_look -= delta
	if r.eye_rest > 0.0 or r.eye_look > 0.0:
		return
	r.eye_look = 0.1
	var w := p.world
	var eye := p.eye_position()
	var ahead := -p.camera.global_basis.z if p.camera else -p.head.global_basis.z
	var seen: Zombie = null
	var nearest := STARE_FAR
	for z: Zombie in w.zombies_near(p.global_position, STARE_FAR, 40):
		if z.control_immune():
			continue
		var to := z.centre() - eye
		var along := to.dot(ahead)
		if along > 0.5 and along < nearest and (to - ahead * along).length() < z.body_radius() + 0.35 + along * 0.02 and w.has_line_of_sight(eye, z.centre()):
			nearest = along
			seen = z
	if seen == null or seen != r.eye_on:
		r.eye_on = seen
		r.eye_held = 0.0
		return
	r.eye_held += 0.1
	if r.eye_held < r.v("eyelid", "hold"):
		return
	r.eye_held = 0.0
	r.eye_on = null
	r.eye_rest = r.v("eyelid", "every")
	var was := w.begin_act(p)
	seen.petrify(r.v("eyelid", "secs"))
	w.end_act(was)
	for mark: String in ["stone", "stunned"]:
		r.touch(seen.get_instance_id(), mark, r.now + r.v("eyelid", "secs"))
	w.fx_ring(seen.position + Vector3.UP * 0.1, seen.body_radius() + 0.9, Color(1.0, 0.8, 0.42))
	w.fx_dust(seen.position, 0.8)
	w.sfx_here("sleeper_stone", seen.centre(), -4.0)


## Black Powder: what its sparks have left on whoever they hit, all at once.
static func _powder(f: SparkField, p: Player) -> void:
	var r := p.rig
	var w := p.world
	var shown := 0
	for z: Zombie in w.zombies.duplicate():
		var id := z.get_instance_id()
		if not z.is_alive() or not r.marked(id, "powdered"):
			continue
		var many := int(r.touched[id].get("powder", 0))
		r.touched[id]["powder"] = 0
		if many > 0:
			burst(f, p, z.centre(), r.v("black_powder", "r"), many * r.v("black_powder", "dmg") * p.damage_multiplier(), Magitech.TAG_COLOURS["fire"], shown < 2)
			shown += 1


## Damper: the nearest thing about to strike is made not to. False if nothing is.
static func _damp(p: Player, r: MagitechRig) -> bool:
	var w := p.world
	var it: Zombie = null
	for z: Zombie in w.zombies_near(p.global_position, r.v("damper_core", "r"), 24):
		if not z.control_immune() and (z.mesenlla_warning or z._windup > 0.0) and (it == null or z.position.distance_squared_to(p.global_position) < it.position.distance_squared_to(p.global_position)):
			it = z
	if it == null:
		return false
	var was := w.begin_act(p)
	it.stun(r.v("damper_core", "secs"))
	w.end_act(was)
	r.touch(it.get_instance_id(), "stunned", r.now + r.v("damper_core", "secs"))
	r.sip(p, r.v("damper_core", "mist"))
	w.fx_ring(it.position + Vector3.UP * 0.1, it.body_radius() + 0.9, Color(0.54, 0.85, 1.0))
	w.sfx_here("pylon_hum", it.centre(), -8.0)
	return true


## Rodamón's Tread: one of its bearer's steps lands as the beast's do.
static func _tread(p: Player, r: MagitechRig) -> void:
	var w := p.world
	var at := p.global_position
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(at, r.v("rodamon_tread", "r"), 24):
		w.damage_zombie(z, r.v("rodamon_tread", "dmg") * p.damage_multiplier(), (z.position - at).normalized(), 3.0, z.centre(), false)
		z.stun(r.v("rodamon_tread", "secs"))
	on_master(p, at, r.v("rodamon_tread", "r"), r.v("rodamon_tread", "dmg") * p.damage_multiplier())
	w.end_act(was)
	w.fx_ring(at, r.v("rodamon_tread", "r"), Color(0.95, 0.78, 0.45))
	w.fx_dust(at, 1.4)
	w.sfx_here("beast_step", at, -6.0)


## A blast of the machine's own. `sure`: also strikes the enemy it began on; `lights`: sets fire.
## Thin Ice: it breaks under whoever has the most company round it.
static func _thin_ice(p: Player, r: MagitechRig) -> void:
	var w := p.world
	var best: Zombie = null
	var most := 0
	for z: Zombie in w.zombies_near(p.global_position, r.v("thin_ice", "reach"), 24):
		var here := w.zombies_near(z.position, r.v("thin_ice", "r"), 24).size()
		if here > most:
			most = here
			best = z
	if best == null:
		return
	var at := best.position
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(at, r.v("thin_ice", "r"), 24):
		w.damage_zombie(z, r.v("thin_ice", "dmg") * p.damage_multiplier(), Vector3.ZERO, 0.0, z.centre(), false)
		if z.is_alive():
			freeze(p, z, r.v("thin_ice", "secs"))
	w.end_act(was)
	w.fx_ring(at, r.v("thin_ice", "r"), Magitech.TAG_COLOURS["frost"])
	w.fx_water(at, 1.6)
	w.sfx_here("ice_break", at, -10.0)


## Falling Star: a splinter of Astravale's star, down on this place after a moment.
const STAR_FALLS := 0.45
static func _star(f: SparkField, p: Player, at: Vector3, card := "fallen_star") -> void:
	var w := p.world
	var ground := Vector3(at.x, w.ground_at(at + Vector3.UP * 0.5), at.z)
	if ground.y < -20.0 or absf(ground.y - at.y) > 6.0:
		ground = at
	var star := MeshInstance3D.new()
	star.mesh = WeaponDefs.light_mesh()
	star.scale = Vector3(5.0, 5.0, 1.6)
	star.rotation.x = -PI * 0.5
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(star)
	star.global_position = ground + Vector3.UP * 16.0
	w.sfx_here("stars_fall", ground, -14.0)
	var fall := star.create_tween()
	fall.tween_property(star, "global_position", ground + Vector3.UP * 0.6, STAR_FALLS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(func() -> void:
		if is_instance_valid(p) and p.rig:
			burst(f, p, ground + Vector3.UP * 0.9, p.rig.v("fallen_star" if card == "reels" else card, "r"), p.rig.v(card, "dmg") * p.damage_multiplier(), Color(1.0, 0.82, 0.52))
			w.sfx_here("star_strike", ground, -10.0)
		star.queue_free())


static func burst(f: SparkField, p: Player, at: Vector3, radius: float, dmg: float, col: Color, loud := false, but: Zombie = null, lights := false) -> void:
	var w := p.world
	if p.rig and p.rig.has("master_blaster"):
		radius *= 1.0 + p.rig.v("master_blaster", "wide") * 0.01
		dmg *= 1.0 + p.rig.v("master_blaster", "dmg") * 0.01
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(at - Vector3.UP * 0.9, radius + 0.6, 20):
		if z == but:
			continue
		if lights:
			light(p, z)
		w.damage_zombie(z, dmg, z.position - at, 2.0, z.centre(), false)
	on_master(p, at, radius, dmg)
	w.end_act(was)
	f.flash(at, radius, col)
	if Net.active():
		Net.magi_burst(p.net_id(), at, radius, col)
	if loud:
		w.sfx_here("blast", at, -4.0)
	else:
		w.sfx_here("spark_burst", at, -11.0)


## What a spark does to another player. However many an attack fires, all of them together do no more than
## RIVAL_MOST times what the bare weapon would.
static func rival_share(p: Player, s: SparkField.Spark) -> float:
	var r := p.rig
	var f: Dictionary = Magitech.FRAMES[r.frame]
	if r.rival_attack != s.attack:
		r.rival_attack = s.attack
		r.rival_left = float(f["v"]["dmg"]) * int(f["count"]) * RIVAL_MOST
	var dmg := minf(s.dmg * r.whole(p, null), r.rival_left)
	r.rival_left -= dmg
	return dmg


static func land_on_rival(s: SparkField.Spark, t: Target) -> void:
	var p := s.p
	var r := s.rig
	var was := p.world.begin_act(p)
	var dmg := rival_share(p, s)
	if dmg > 0.0:
		p.world.hit_rival(t, dmg * p.damage_multiplier(), p.global_position)
	if r.has("ember"):
		p.world.status_rival(t, Net.Status.BURN, 1.5)
	if r.has("rime"):
		p.world.status_rival(t, Net.Status.SLOW, 1.0)
	if r.has("venom"):
		p.world.status_rival(t, Net.Status.POISON, 1.5)
	if s.attack > 0:
		r.landed[s.attack] = true
	p.world.end_act(was)


## A spark is spent, or came to the end of its reach. True if it goes on (circling its owner).
static func spark_ends(f: SparkField, s: SparkField.Spark, spent: bool) -> bool:
	var r := s.rig
	var p := s.p
	if s.hit.is_empty() and not s.homeward:
		MagitechDeeds.went_wide(s)
	var may_circle := r.has("satellites") and s.orbit <= 0.0 and not s.homeward and s.hit.is_empty() and s.gen == 0
	if r.alive("broken_heavens") and s.gen == 1 and s.orbit <= 0.0:
		may_circle = true
	if may_circle:
		var circling := 0
		for o in f.sparks:
			if o.p == p and o.orbit > 0.0 and not o.wisp:
				circling += 1
		if circling < 14:
			s.orbit = r.v("satellites", "secs") * (2.0 if r.alive("planets") else 1.0)
			s.orbit_r = randf_range(1.5, 2.6)
			s.angle = randf() * TAU
			s.pierce = 99
			s.foes = Net.puppets()
			s.lob = 0.0
			s.at = p.global_position + Vector3(cos(s.angle) * s.orbit_r, 1.1, sin(s.angle) * s.orbit_r)
			s.from = s.at
			s.hit.clear()
			return true
	if r.has("trapdoor") and s.gen == 0 and s.hit.is_empty() and s.traps < (int(r.v("wormhole", "n")) if r.alive("wormhole") else 1) and s.ball <= 0.0:
		var was := p.world.begin_act(p)
		var prey := p.world.prey_point(s.at, r.v("trapdoor", "r"), false)
		p.world.end_act(was)
		if prey != Vector3.INF:
			f.flash(s.at, 0.8, Magitech.TAG_COLOURS["mist"])
			s.traps += 1
			s.at = prey + Vector3(randf_range(-0.5, 0.5), 2.6, randf_range(-0.5, 0.5))
			s.from = s.at
			s.vel = (prey - s.at).normalized() * minf(r.speed, 30.0)
			s.left = 5.0
			s.lob = 0.0
			s.homeward = false
			f.flash(s.at, 0.8, Magitech.TAG_COLOURS["mist"])
			return true
	if not spent or s.orbit < 0.0:
		return false
	if s.shell:
		burst(f, p, s.at, r.shell_r * maxf(1.0, r.size / r.shell_size * 0.7), s.dmg * r.shell_share * p.damage_multiplier() * r.whole(p, null), s.colour)
		if r.alive("ice_bubble") and s.gen == 0:
			var was := p.world.begin_act(p)
			for z: Zombie in p.world.zombies_near(s.at - Vector3.UP * 0.9, r.shell_r + 0.6, 16):
				freeze(p, z, r.v("ice_bubble", "secs"))
			p.world.end_act(was)
		if r.evo == "cluster_mortar" and s.gen == 0:
			var n := int(r.v("cluster_mortar", "n"))
			var turn := randf() * TAU
			for i in n:
				var a := turn + TAU * i / n
				f.later.append({"z": null, "left": 0.16 + i * 0.07, "dmg": s.dmg * r.v("cluster_mortar", "share") * 0.01 * p.damage_multiplier() * r.whole(p, null), "r": r.v("cluster_mortar", "r"), "kind": "star_bit", "p": p, "at": s.at + Vector3(cos(a), 0.0, sin(a)) * 1.9})
	if r.has("light_mine") and s.gen == 0 and s.hit.is_empty() and s.ball <= 0.0:
		f.lay_mine(p, s.at, r.v("light_mine", "r"), r.v("light_mine", "dmg") * (1.0 + r.v("minefield", "dmg") * 0.01 if r.alive("minefield") else 1.0), r.v("light_mine", "secs"))
	if s.knot:
		var far := r.v("gravity", "r") * (2.0 if r.alive("black_hole") else 1.0)
		f.tie_knot(s.at, p, far, 1.0, r.v("black_hole", "dmg") if r.alive("black_hole") else 0.0, r.v("maelstrom", "dmg") if r.alive("maelstrom") else 0.0)
	if s.star:
		s.star = false
		_star(f, p, s.at)
	if s.scorch:
		s.scorch = false
		var was := p.world.begin_act(p)
		p.world.drop_poison(s.at, true, r.v("scorch", "secs"))
		p.world.end_act(was)
	if r.has("shatter") and (s.gen == 0 or (s.gen == 1 and r.alive("death_blossom") and f.allow())):
		var n := int(r.v("shatter", "n"))
		var turn := randf() * TAU
		for i in n:
			var c := shard(s, s.at, Vector3(cos(turn + TAU * i / n), 0.1, sin(turn + TAU * i / n)).normalized(), r.v("shatter", "share") * 0.01, 5.0)
			c.gen = 2
			c.chains = false
			f.add(c)
	f.flash(s.at, s.size * 2.4, s.colour)
	return false


# --- As it goes

static func tick(p: Player, delta: float) -> void:
	var r := p.rig
	r.now = p.world.now
	if p.dead:
		return
	r.charge += delta
	r.told -= delta
	if r.told <= 0.0:
		if r.drones + r.saws > 0 and p.bot_peer == 0:
			field(p).crew(p, seen_drones(r), r.saws)
		tell(p)
	r.overload_left = maxf(0.0, r.overload_left - delta)
	r.aegis_left = maxf(0.0, r.aegis_left - delta)
	r.kick_rest = maxf(0.0, r.kick_rest - delta)
	_tick_parts(p, r, delta)
	if r.style == "motion":
		if Vector2(p.velocity.x, p.velocity.z).length() > 1.5:
			r.wind = minf(1.0, r.wind + delta / r.v("motion", "secs"))
			r.still = 0.0
		else:
			r.still += delta
			if r.still > 1.0 and not r.alive("never_still"):
				r.wind = 0.0
	if not r.echoes.is_empty():
		for e: Array in r.echoes.duplicate():
			e[0] -= delta
			if e[0] <= 0.0:
				var dir := -p.camera.global_basis.z
				volley(field(p), p, p.camera.global_position + dir * 0.6 + p.camera.global_basis.x * randf_range(-0.4, 0.4), dir, {"share": e[1], "helper": true, "colour": r.colour.lerp(Color(0.5, 0.6, 1.0), 0.4)})
				p.sfx("spark_shot", -14.0, 1.4)
				e[2] -= 1
				e[0] = e[3]
				if e[2] <= 0:
					r.echoes.erase(e)
	if r.drones > 0:
		r.drone_left -= delta
		if r.drone_left <= 0.0:
			r.drone_left = r.drone_every / r.drones
			r.kick_drone(p)
	if r.saws > 0:
		r.saw_left -= delta
		if r.saw_left <= 0.0:
			r.saw_left = 0.2
			_saws_cut(p)
	if r.alive("the_sun"):
		r.sun_left -= delta
		if r.sun_left <= 0.0:
			r.sun_left = 1.0
			if field(p).sparks.any(func(s: SparkField.Spark) -> bool: return s.p == p and s.orbit > 0.0 and not s.wisp):
				var was := p.world.begin_act(p)
				for z: Zombie in p.world.zombies_near(p.global_position, r.v("the_sun", "r"), 16):
					z.ignite(ZombieDefs.BURN_SECONDS)
					r.touch(z.get_instance_id(), "burn", r.now + ZombieDefs.BURN_SECONDS)
				p.world.end_act(was)


## Thunder Boots' landing, and Earthquake's punch.
static func quake(p: Player) -> void:
	var r := p.rig
	var w := p.world
	var how := "meteor_heel" if r.alive("meteor_heel") else "thunder_boots"
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(p.global_position, r.v(how, "r"), 16):
		daze(p, z, r.v("thunder_boots", "secs"))
		w.damage_zombie(z, r.v(how, "dmg") * p.damage_multiplier(), z.position - p.global_position, 2.5, z.centre(), false)
	on_master(p, p.global_position, r.v(how, "r"), r.v(how, "dmg") * p.damage_multiplier())
	w.end_act(was)
	w.fx_ring(p.global_position, r.v(how, "r"), Magitech.TAG_COLOURS["storm"])
	p.sfx("gauntlet", -3.0, 0.8)
	p.shake(0.3)


const STUTTER := 0.08 # seconds between the sounds of a stuttering attack

## The drones others see: the ones that fire, and the ones with something else to do.
static func seen_drones(r: MagitechRig) -> int:
	return r.drones + int(r.has("bombardier")) + int(r.has("mender"))


## What goes on by itself, by the clock or by where its owner is.
static func _tick_parts(p: Player, r: MagitechRig, delta: float) -> void:
	var w := p.world
	var f := field(p)
	r.disc_rest = maxf(0.0, r.disc_rest - delta)
	r.boots_rest = maxf(0.0, r.boots_rest - delta)
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	if (r.has("snow_globe") or r.has("held_breath")) and r.style != "motion": # (which counts it already)
		r.still = 0.0 if pace > 1.0 else r.still + delta
	if r.has("snow_globe"):
		var closed := r.still >= r.v("snow_globe", "secs") and p.is_on_floor()
		if closed and not r.globe:
			p.sfx("tide_shell", -10.0, 1.5)
		r.globe = closed
		if closed and r.due("globe", 0.6, delta):
			w.show_ring(p.global_position, r.v("snow_globe", "r"), Magitech.TAG_COLOURS["frost"])
			var was := w.begin_act(p)
			for z: Zombie in w.zombies_near(p.global_position, r.v("snow_globe", "r"), 12):
				chill(p, z, 1.2)
			w.end_act(was)
	_tick_legacy(p, r, delta, pace)
	MagitechDeeds.tick(p, delta, pace)
	var more_mist := r.spring(p)
	if more_mist > 0.0:
		r.sip(p, more_mist * delta)
	if r.has("winter") and r.due("winter", r.v("blizzard" if r.alive("blizzard") else "winter", "every"), delta):
		var reach := r.v("blizzard" if r.alive("blizzard") else "winter", "r")
		var was := w.begin_act(p)
		var cold := w.zombies_near(p.global_position, reach, 16)
		for z: Zombie in cold:
			chill(p, z, r.v("winter", "secs"))
		w.end_act(was)
		if r.alive("morning_fog"):
			r.sip(p, minf(r.v("morning_fog", "most"), cold.size() * r.v("morning_fog", "mist")))
		w.fx_ring(p.global_position, reach, Magitech.TAG_COLOURS["frost"])
	r.snip = maxf(0.0, r.snip - delta)
	if r.has("tangled_threads"):
		r.tied_left = maxf(0.0, r.tied_left - delta)
		if r.due("threads", r.v("tangled_threads", "every"), delta) and not _tie_up(f, p):
			r.clocks["threads"] = 0.5
		if r.tied_left > 0.0 and r.due("threads_seen", 0.3, delta):
			_show_threads(f, p)
	if r.has("thin_ice") and r.due("thin_ice", r.v("thin_ice", "every"), delta):
		_thin_ice(p, r)
	if r.has("stopped_clock") and r.due("stopped_clock", r.v("stopped_clock", "every"), delta):
		var was := w.begin_act(p)
		for z: Zombie in w.zombies_near(p.global_position, r.v("stopped_clock", "r"), 24):
			z.stun(r.v("stopped_clock", "secs"))
		w.end_act(was)
		w.fx_ring(p.global_position, r.v("stopped_clock", "r"), Color(1.0, 0.86, 0.5))
		w.sfx_here("clock_turn", p.global_position, -16.0)
	if r.has("eyelid"):
		_stare(p, r, delta)
	if r.has("black_powder") and r.due("black_powder", r.v("black_powder", "every"), delta):
		_powder(f, p)
	if r.has("damper_core") and r.due("damper_core", r.v("damper_core", "every"), delta) and not _damp(p, r):
		r.clocks["damper_core"] = 0.15 # (nothing to break off yet: it goes on listening)
	if r.has("rodamon_tread") and pace > 1.0 and p.is_on_floor() and r.due("rodamon_tread", r.v("rodamon_tread", "every"), delta):
		_tread(p, r)
	if r.attuned("form_fire") and r.due("flame", 1.0, delta):
		var was := w.begin_act(p)
		for z: Zombie in w.zombies_near(p.global_position, r.v("form_fire", "r"), 12):
			light(p, z)
		w.end_act(was)
	if r.attuned("form_storm") and r.due("thunder", r.v("form_storm", "every"), delta):
		var was := w.begin_act(p)
		var prey := w.prey_point(p.eye_position(), r.v("form_storm", "r"), true)
		if prey != Vector3.INF:
			f.arc(prey + Vector3.UP * 8.0, prey, Magitech.TAG_COLOURS["storm"])
			if Net.active():
				Net.magi_arc(p.net_id(), prey + Vector3.UP * 8.0, prey)
			w.sfx_here("chain_lightning", prey, -6.0)
			var z := w.nearest_zombie(p.eye_position(), r.v("form_storm", "r"), true)
			if z and z.centre().is_equal_approx(prey):
				_strike(p, z, r.v("form_storm", "dmg") * p.damage_multiplier())
			else:
				on_master(p, prey, 0.6, r.v("form_storm", "dmg") * p.damage_multiplier())
		w.end_act(was)
	if (r.has("kindling") or r.alive("boiler")) and r.due("count", 0.3, delta):
		r.burning = 0
		for id: int in r.touched:
			if r.marked(id, "burn"):
				r.burning += 1
	if r.has("forge_heat"):
		if r.charge < maxf(0.7, p.attack_interval(p.weapon_def()) * 1.4):
			r.heat = minf(1.0, r.heat + delta / r.v("forge_heat", "secs"))
		else:
			r.heat = maxf(0.0, r.heat - delta * 2.0)
	if r.has("hot_soles") and p.is_on_floor():
		r.walked += pace * delta
		if r.walked >= EMBER_EVERY:
			r.walked = 0.0
			_fire_at(p, p.global_position, r.v("trailblazer" if r.alive("trailblazer") else "hot_soles", "secs"), EMBER_SIZE)
	if r.has("thunder_boots"):
		if not p.is_on_floor():
			r.aloft += delta
		elif r.aloft > 0.0:
			if r.aloft > 0.3 and r.boots_rest <= 0.0:
				r.boots_rest = r.v("thunder_boots", "rest")
				quake(p)
			r.aloft = 0.0
	if r.has("bombardier") and r.due("bomb", r.v("air_raid" if r.alive("air_raid") else "bombardier", "every"), delta):
		var was := w.begin_act(p)
		var prey := w.prey_point(p.eye_position(), DRONE_REACH, true)
		w.end_act(was)
		if prey == Vector3.INF:
			r.clocks["bomb"] = 0.4
		else:
			f.arc(f.drone_at(p, 0, maxi(1, seen_drones(r))), prey, Color(1.0, 0.7, 0.3))
			burst(f, p, prey, r.v("bombardier", "r"), r.v("bombardier", "dmg") * r.helper_dmg * p.damage_multiplier(), Color(1.0, 0.7, 0.3), true)
	if r.has("mender") and p.hp < p.max_hp() and r.due("mend", r.v("mender", "every"), delta):
		p.heal(r.v("nursery" if r.alive("nursery") else "mender", "heal"))
		f.flash(p.global_position + Vector3.UP * 1.3, 0.8, Color(1.0, 0.6, 0.7))
	if r.has("mines") and r.due("mine", r.v("clockwork" if r.alive("clockwork") else "mines", "every"), delta) and p.is_on_floor():
		f.lay_mine(p, p.global_position, r.v("mines", "r"), r.v("mines", "dmg"), 30.0)
	if r.fury > 0.0 and not r.alive("berserk"):
		r.fury_left -= delta
		if r.fury_left <= 0.0:
			r.fury = 0.0
	if r.pays("hungry") and not r.alive("endless_feast"):
		r.hunger += delta
		if r.hunger >= r.v("hungry", "every"):
			r.hunger = 0.0
			if p.hp > p.max_hp() * 0.5:
				p.hp = maxf(p.max_hp() * 0.5, p.hp - r.v("hungry", "hp"))
	if r.core == "rewind" and r.due("trail", 0.25, delta) and p.is_on_floor():
		r.trail.append([r.now, p.global_position, p.hp])
		while r.trail.size() > 1 and float(r.trail[1][0]) <= r.now - r.v("rewind", "secs"):
			r.trail.pop_front()


## The upgrades the other classes gave, as far as they go by themselves.
static func _tick_legacy(p: Player, r: MagitechRig, delta: float, pace: float) -> void:
	var w := p.world
	if r.has("hold_the_line") and r.due("crowd", 0.25, delta):
		r.crowd = w.zombies_near(p.global_position, r.v("hold_the_line", "r"), 12).size()
	if r.has("cavalry_charge"):
		var ready := r.ridden >= r.v("cavalry_charge", "far")
		r.ridden = 0.0 if pace < 1.5 and not ready else r.ridden + pace * delta
		if not ready and r.ridden >= r.v("cavalry_charge", "far"):
			p.sfx("relay", -16.0, 0.8)
	if r.has("miasma") and r.due("miasma", r.v("miasma", "every"), delta):
		var was := w.begin_act(p)
		for z: Zombie in w.zombies_near(p.global_position, r.v("miasma", "r"), 16):
			z.add_dot(r.v("miasma", "dps"), r.v("miasma", "secs"))
			p.note_magitech_poison(r.v("miasma", "dps"))
			_sicken(p, z, r.v("miasma", "secs"))
		w.end_act(was)
		w.fx_ring(p.global_position, r.v("miasma", "r"), Magitech.TAG_COLOURS["rust"])
	if r.has("marked_map") and r.due("map", r.v("marked_map", "every"), delta):
		var best: Zombie = null
		for z: Zombie in w.zombies_near(p.global_position, r.v("marked_map", "r"), 40):
			if best == null or z.max_hp > best.max_hp:
				best = z
		if best == null:
			r.clocks["map"] = 0.5
		else:
			var was := w.begin_act(p)
			best.mark(1.0 + r.v("marked_map", "more") * 0.01, r.v("marked_map", "secs"))
			w.end_act(was)
			w.fx_ring(best.position, best.body_radius() + 1.2, Magitech.colour("marked_map"))
			w.sfx_here("beacon_plant", best.position, -12.0)
	if r.last_breath > 0.0:
		r.last_breath -= delta
		p.guard_left = maxf(p.guard_left, 0.2)
		if r.last_breath <= 0.0:
			r.last_breath = 0.0
			p.guard_left = 0.0
			p.fall_at_last()
	elif r.breath_rest > 0.0:
		r.breath_rest -= delta


static func _saws_cut(p: Player) -> void:
	var r := p.rig
	var f := field(p)
	var was := p.world.begin_act(p)
	for z: Zombie in p.world.zombies_near(p.global_position, 3.4, 12):
		var id := z.get_instance_id()
		if r.marked(id, "sawn"):
			continue
		for i in r.saws:
			var off := f.saw_at(p, i, r.saws) - z.position
			if Vector2(off.x, off.z).length() < z.body_radius() + 0.55:
				r.touch(id, "sawn", r.now + 0.6)
				p.world.damage_zombie(z, r.v("saw_halo", "dmg") * r.helper_dmg * p.damage_multiplier() * r.scale_now(p), z.position - p.global_position, 1.5, z.centre(), false)
				p.world.sfx_here("saw_cut", z.centre(), -13.0)
				break
	p.world.end_act(was)


static func on_kill(p: Player, z: Zombie) -> void:
	var r := p.rig
	var id := z.get_instance_id()
	var at := z.centre()
	var f := field(p)
	r.kills += 1
	r.souls += 1
	r.hunger = 0.0
	if r.last_breath > 0.0:
		r.last_breath = 0.0
		p.hp = maxf(p.hp, p.max_hp() * r.v("not_done", "hp") * 0.01)
		p.guard_left = maxf(p.guard_left, 1.0)
		f.flash(p.global_position + Vector3.UP, 2.4, Magitech.colour("not_done"))
		p.sfx("synergy", -4.0, 0.7)
		p.say("Still not done")
	if r.has("powder_charge") and r.kills % int(r.v("powder_charge", "every")) == 0 and f.allow():
		burst(f, p, at, r.v("powder_charge", "r"), r.v("powder_charge", "dmg") * p.damage_multiplier(), Color(1.0, 0.7, 0.3), true, z)
	if r.has("red_thirst") and p.global_position.distance_to(z.global_position) <= r.v("red_thirst", "r"):
		p.heal(r.v("vampire" if r.alive("vampire") else "red_thirst", "heal"))
	if r.has("soul_jar"):
		r.souls_kept = mini(int(r.v("full_moon" if r.alive("full_moon") else "soul_jar", "n")), r.souls_kept + 1)
	if r.has("wisps") and f.wisps_of(p).size() < int(r.v("full_moon" if r.alive("full_moon") else "wisps", "n")):
		f.add(wisp(p, at, r.v("wisps", "dmg")))
	if r.style == "blood":
		p.heal(r.v("blood", "heal"))
	if r.has("recycler"):
		p.art_cd_left = maxf(0.0, p.art_cd_left - r.v("recycler", "secs"))
		if r.alive("overdrive"):
			r.capacitor = mini(int(r.v("overdrive", "n")), r.capacitor + 1)
	var burning := r.marked(id, "burn") or z.burn_time > 0.0
	var poisoned := r.marked(id, "venom") or z.poison_left > 0.0
	if r.has("wildfire") and burning and f.allow():
		p.world.fx_ring(z.position, r.v("wildfire", "r"), Magitech.TAG_COLOURS["fire"])
		for near: Zombie in p.world.zombies_near(z.position, r.v("wildfire", "r"), 10):
			near.ignite(ZombieDefs.BURN_SECONDS)
			r.touch(near.get_instance_id(), "burn", r.now + ZombieDefs.BURN_SECONDS)
	if r.alive("plague_fire") and burning and poisoned and f.allow():
		burst(f, p, at, r.v("plague_fire", "r"), r.v("plague_fire", "dmg") * p.damage_multiplier(), Color(0.8, 0.95, 0.25), true, z)
	if r.has("cold_snap") and r.marked(id, "slow") and f.allow():
		for near: Zombie in p.world.zombies_near(z.position, r.v("cold_snap", "r"), 10):
			near.slow(r.v("rime", "secs"))
			r.touch(near.get_instance_id(), "slow", r.now + r.v("rime", "secs"))
		burst(f, p, at, r.v("cold_snap", "r"), r.v("cold_snap", "dmg") * p.damage_multiplier(), Magitech.TAG_COLOURS["frost"], false, z)
	var mist := r.v("form_mist", "mist") if r.attuned("form_mist") else 0.0
	if r.alive("soul_tide"):
		mist += r.v("soul_tide", "mist")
	if r.alive("rich_soil") and poisoned:
		mist += r.v("rich_soil", "mist")
	if mist > 0.0:
		r.sip(p, mist)
	if r.has("leech") and poisoned:
		p.heal(r.v("blood_garden" if r.alive("blood_garden") else "leech", "heal"))
	if r.has("contagion") and poisoned and f.allow():
		var far := r.v("pandemic" if r.alive("pandemic") else "contagion", "r")
		p.world.fx_ring(z.position, far, Magitech.TAG_COLOURS["rust"])
		for near: Zombie in p.world.zombies_near(z.position, far, 10):
			poison(p, near)
	if r.has("stolen_second") and r.kills % int(r.v("time_thief" if r.alive("time_thief") else "stolen_second", "every")) == 0:
		p.world.fx_ring(p.global_position, r.v("stolen_second", "r"), Color(0.8, 0.9, 1.0))
		p.sfx("overload", -8.0, 0.5)
		for near: Zombie in p.world.zombies_near(p.global_position, r.v("stolen_second", "r"), 20):
			freeze(p, near, r.v("stolen_second", "secs"))
	if r.has("fumes") and poisoned:
		p.world.drop_poison(z.position)
	if r.has("storm_kill") and r.kills % int(r.v("storm_kill", "every")) == 0:
		p.sfx("thunder", -6.0, 1.2)
		for near: Zombie in p.world.zombies_near(p.global_position, r.v("storm_kill", "r"), 14):
			f.arc(near.centre() + Vector3.UP * 6.0, near.centre(), Magitech.TAG_COLOURS["storm"])
			p.world.damage_zombie(near, r.v("storm_kill", "dmg") * p.damage_multiplier(), Vector3.ZERO, 0.0, near.centre(), false)
	if r.has("wake"):
		var every := int(r.v("necromachine", "every") if r.alive("necromachine") else r.v("wake", "every"))
		if r.kills % every == 0:
			p.world.spawn_ally("skeleton", z.position, r.v("wake", "secs") * (2.0 if r.alive("necromachine") else 1.0) * p.m("ally_time"))
	if r.has("scrap_coil"):
		var every := int(r.v("assembly_line", "every") if r.alive("assembly_line") else r.v("scrap_coil", "every"))
		if r.kills % every == 0:
			_coil(p, r.v("scrap_coil", "secs"))
	MagitechDeeds.killed(p, z, burning, poisoned)
	r.forget(id)
	if p.bot_peer == 0:
		Game.magitech_killed(z.is_boss() or z.is_miniboss(), r.kills)


## A light that circles its owner until it is sent after somebody.
static func wisp(p: Player, at: Vector3, dmg: float, kind := "wisp") -> SparkField.Spark:
	var s := spark(p, at, Vector3.ZERO, 60.0, dmg, 0.13)
	s.wisp = true
	s.kind = kind
	s.orbit = 9999.0
	s.orbit_r = randf_range(0.9, 1.4)
	s.angle = randf() * TAU
	s.gen = 1
	s.foes = Net.puppets()
	s.colour = Magitech.TAG_COLOURS["mist"]
	return s


## A blow is about to land. True if the Aegis Field stopped it.
static func stops(p: Player, attacker: Zombie) -> bool:
	var r := p.rig
	if r.aegis_left <= 0.0:
		if r.has("guardian") and r.disc_rest <= 0.0:
			r.disc_rest = r.v("fortress" if r.alive("fortress") else "guardian", "rest")
			field(p).flash(p.eye_position() - p.camera.global_basis.z * 0.8, 0.9, r.colour)
			p.sfx("block", -3.0, 1.3, 0.1)
			return true
		if r.has("half_here"):
			r.blows += 1
			if r.blows % int(r.v("half_here", "every")) == 0:
				p.sfx("relay", -12.0, 1.6)
				p.say("Half here")
				return true
		return false
	p.sfx("block", -5.0, 1.5, 0.1)
	var n := int(r.v("aegis", "n"))
	var dir := (attacker.centre() - p.eye_position()).normalized() if attacker else -p.camera.global_basis.z
	volley(field(p), p, p.eye_position() + dir * 0.7, dir, {"share": 1.0, "helper": true, "count": n})
	return true


static func on_hurt(p: Player, attacker: Zombie, dmg := 0.0) -> void:
	var r := p.rig
	MagitechDeeds.hurt(p, attacker, dmg)
	if r.alive("bitter_cup"):
		r.sip(p, r.v("bitter_cup", "mist"))
	if r.has("shield_wall") and attacker and MagitechRig.in_front(p, attacker):
		var was := p.world.begin_act(p)
		p.world.damage_zombie(attacker, r.v("shield_wall", "dmg") * p.damage_multiplier(), attacker.position - p.global_position, 8.0, attacker.centre(), false)
		p.world.end_act(was)
		p.sfx("block", -6.0, 0.9, 0.1)
	if r.has("red_mist"):
		r.fury = minf(r.fury_most(), r.fury + r.v("red_mist", "per"))
		r.fury_left = r.v("red_mist", "secs")
	if r.pays("cracked_core") and not r.alive("devils_deal"):
		r.jams += 1
		p.magitech_jam(r.v("cracked_core", "secs"))
	if r.has("kickback") and r.kick_rest <= 0.0:
		r.kick_rest = r.v("kickback", "rest")
		burst(field(p), p, p.global_position + Vector3.UP * 0.9, r.v("kickback", "r"), r.v("kickback", "dmg") * p.damage_multiplier(), Color(1.0, 0.75, 0.35), true)
	var stung := r.v("live_wire" if r.alive("live_wire") else "live_casing", "secs")
	if r.has("live_casing"):
		var was := p.world.begin_act(p)
		if r.alive("iron_maiden"):
			p.world.fx_ring(p.global_position, r.v("iron_maiden", "r"), Magitech.TAG_COLOURS["storm"])
			for z: Zombie in p.world.zombies_near(p.global_position, r.v("iron_maiden", "r"), 12):
				daze(p, z, stung)
				p.world.damage_zombie(z, r.v("iron_maiden", "dmg"), z.position - p.global_position, 2.0, z.centre(), false)
		elif attacker:
			daze(p, attacker, stung)
			p.world.damage_zombie(attacker, r.v("live_casing", "dmg"), attacker.position - p.global_position, 1.0, attacker.centre(), false)
		p.world.end_act(was)


## Not Done Yet: the blow that would have killed gives a few seconds to kill something in.
static func _last_breath(p: Player) -> bool:
	var r := p.rig
	if r.last_breath > 0.0: # (what no guard stops, the fog say, does not cut it short either)
		p.hp = 1.0
		return true
	if not r.has("not_done") or r.breath_rest > 0.0:
		return false
	r.breath_rest = r.v("not_done", "rest")
	r.last_breath = r.v("not_done", "secs")
	p.hp = 1.0
	p.guard_left = maxf(p.guard_left, 0.2)
	p.hurt_flash = 1.0
	p.sfx("wraith", -4.0, 0.8)
	p.say("Kill something, or die")
	return true


## Would have died. True if the Phoenix Cell brought it back.
static func phoenix(p: Player) -> bool:
	var r := p.rig
	if _last_breath(p):
		return true
	if not r.has("phoenix") or r.phoenix_spent:
		return false
	r.phoenix_spent = true
	p.hp = p.max_hp() * r.v("phoenix", "hp") * 0.01
	p.guard_left = maxf(p.guard_left, 1.5)
	p.world.burn_around(p.global_position, r.v("phoenix", "r"))
	field(p).flash(p.global_position + Vector3.UP, r.v("phoenix", "r"), Magitech.TAG_COLOURS["fire"])
	p.sfx("blast", 0.0, 0.8)
	p.say("The Phoenix Cell burns!")
	return true


# --- The ability

static func cast(p: Player) -> void:
	var r := p.rig
	var f := field(p)
	var d := {}
	for k: String in Magitech.CORES[r.core]["v"]:
		d[k] = r.v(r.core, k)
	MagitechDeeds.cast(p)
	if r.has("capacitor"):
		r.capacitor = maxi(r.capacitor, int(r.v("capacitor", "n")))
	if r.has("afterburner"):
		p.add_magitech_buff("speed", r.v("afterburner", "fast") * 0.01, r.v("afterburner", "secs"))
	var chest := p.global_position + Vector3.UP * 1.1
	if r.has("spellbook"):
		var was := p.world.begin_act(p)
		for z: Zombie in p.world.zombies_near(p.global_position, r.v("spellbook", "r"), int(r.v("spellbook", "n"))):
			f.arc(z.centre() + Vector3.UP * 7.0, z.centre(), Magitech.TAG_COLOURS["storm"])
			if Net.active():
				Net.magi_arc(p.net_id(), z.centre() + Vector3.UP * 7.0, z.centre())
			p.world.damage_zombie(z, r.v("spellbook", "dmg") * p.damage_multiplier() * r.scale_now(p), Vector3.ZERO, 0.0, z.centre(), false)
		p.world.end_act(was)
		p.sfx("thunder", -9.0, 1.3)
	if r.has("covering_fire"):
		var spot := _ahead(p, r.v("covering_fire", "far"))
		for i in int(r.v("covering_fire", "n")):
			var turn := TAU * i / r.v("covering_fire", "n")
			f.later.append({"z": null, "left": 0.7 + i * 0.22, "dmg": r.v("covering_fire", "dmg") * p.damage_multiplier(), "r": r.v("covering_fire", "r"), "kind": "shell", "p": p, "at": spot + Vector3(cos(turn), 0.05, sin(turn)) * 2.0 + Vector3.UP * 0.5})
		p.world.fx_ring(spot, 2.0 + r.v("covering_fire", "r"), Color(1.0, 0.72, 0.3))
		p.sfx("broadside_fire", -8.0, 1.2)
	if r.attuned("form_mist"):
		p.guard_left = maxf(p.guard_left, r.v("form_mist", "secs"))
	if r.souls_kept > 0:
		for i in r.souls_kept:
			var a := TAU * i / r.souls_kept
			var soul := spark(p, chest, Vector3(cos(a), 0.5, sin(a)) * 14.0, 60.0, r.v("soul_jar", "dmg"), 0.15)
			soul.gen = 1
			soul.foes = Net.puppets()
			soul.hunts = true
			soul.ghost = true
			soul.homing = 9.0
			soul.pierce = 0
			soul.back = false
			soul.lob = 0.0
			soul.hop = false
			soul.colour = Magitech.TAG_COLOURS["mist"]
			f.add(soul)
		r.souls_kept = 0
		p.sfx("well", -8.0, 1.5)
	match r.core:
		"discharge":
			volley(f, p, chest, Vector3.FORWARD, {"count": int(d["n"]), "ring": true, "helper": true})
			f.flash(chest, 2.4, r.colour)
			p.sfx("discharge", -2.0)
			p.shake(0.4)
		"relay":
			volley(f, p, chest, Vector3.FORWARD, {"count": int(d["n"]), "ring": true, "helper": true})
			f.flash(chest, 1.6, r.colour)
			p.sfx("relay", -3.0)
			p.magitech_blink(float(d["far"]))
			f.flash(p.global_position + Vector3.UP * 1.1, 1.6, r.colour)
		"overload":
			r.overload_left = d["secs"]
			p.sfx("overload", -3.0)
		"coil":
			_coil(p, d["secs"], float(d["share"]) * 0.01)
		"well":
			var at := _ahead(p, d["far"])
			f.tie_knot(at, p, d["r"], d["secs"], d["dmg"], r.v("maelstrom", "dmg") if r.alive("maelstrom") else 0.0)
			p.sfx("well", -3.0)
		"aegis":
			r.aegis_left = d["secs"]
			p.world.fx_dome(p.global_position, 1.7, d["secs"])
			p.sfx("tide_shell", -4.0, 1.3)
		"rewind":
			if not r.trail.is_empty():
				var then: Array = r.trail[0]
				f.flash(chest, 1.6, r.colour)
				p.global_position = then[1]
				p.velocity = Vector3.ZERO
				p.reset_physics_interpolation()
				p.hp = minf(p.max_hp(), maxf(p.hp, then[2]))
				r.trail.clear()
				f.flash(p.global_position + Vector3.UP * 1.1, 1.6, r.colour)
				p.world.fx_ring(p.global_position, 2.0, r.colour)
				if r.alive("yesterday"):
					var was := p.world.begin_act(p)
					for z: Zombie in p.world.zombies_near(p.global_position, r.v("yesterday", "r"), 24):
						freeze(p, z, r.v("yesterday", "secs"))
					p.world.end_act(was)
					p.world.fx_ring(p.global_position, r.v("yesterday", "r"), Magitech.TAG_COLOURS["frost"])
			p.sfx("relay", -2.0, 0.7)
		"star_rain":
			var spot := _ahead(p, d["far"])
			for i in int(d["n"]):
				var a := TAU * i * 0.382
				var out := Vector3(cos(a), 0, sin(a)) * sqrt(float(i) / float(d["n"])) * 4.0
				f.later.append({"z": null, "left": 0.05 + i * 0.16, "dmg": 0.0, "r": 0.0, "kind": "star", "p": p, "at": spot + out + Vector3.UP * 0.5})
			p.world.fx_ring(spot, 4.0, r.colour)
			p.sfx("stars_fall", -5.0)
		"die":
			volley(f, p, chest, Vector3.FORWARD, {"count": int(d["n"]), "ring": true, "helper": true})
			f.flash(chest, 2.0, r.colour)
			_turn_the_die(p)


## The Die of Fates: the newest upgrade out, another in.
static func _turn_the_die(p: Player) -> void:
	var r := p.rig
	if r.cards.is_empty() or r.deck.is_empty():
		p.say("Nothing to change yet")
		return
	var out: String = r.cards.back()
	var others := r.deck.duplicate()
	unfit(p, out)
	others.shuffle()
	var got: Array = others.slice(0, int(r.v("double_or_nothing", "n")) if r.alive("double_or_nothing") else 1)
	for card: String in got:
		fit(p, card, false)
	p.sfx("fit", -2.0)
	p.say("%s became %s" % [Magitech.title(out), " and ".join(got.map(func(c: String) -> String: return Magitech.title(c)))])


static func _coil(p: Player, secs: float, share := -1.0) -> void:
	var at := p.global_position - p.global_basis.z * 0.9
	at.y = p.global_position.y
	if share < 0.0:
		share = p.rig.v("coil", "share") * 0.01
	field(p).set_coil(p, at, secs, share)
	if Net.active():
		Net.magi_coil(p.net_id(), at, secs)


static func _ahead(p: Player, far: float) -> Vector3:
	var from := p.camera.global_position
	var to := from - p.camera.global_basis.z * far
	var q := PhysicsRayQueryParameters3D.create(from, to, 1 | Terrain.LAYER)
	var met := p.get_world_3d().direct_space_state.intersect_ray(q)
	var at: Vector3 = met["position"] if not met.is_empty() else to
	at.y = p.world.ground_at(at)
	return at


# --- Fitting

## What an upgrade changes in its owner's body.
static func body_of(r: MagitechRig, card: String) -> Dictionary:
	match card:
		"plating": return {"damage_taken": -r.v(card, "less") * 0.01}
		"second_heart": return {"max_hp": r.v(card, "hp")}
		"spring_heels": return {"speed": r.v(card, "fast") * 0.01}
		"glass_lens": return {"max_hp": -r.v(card, "hp")}
		"precision": return {"crit_chance": r.v(card, "chance") * 0.01}
		"spare_fuse": return {"art_cd": -r.v(card, "less") * 0.01}
		"mist_cell": return {"mana": r.v(card, "mana"), "mana_regen": r.v(card, "fast") * 0.01}
		"leaden":
			var add := {"damage_taken": -r.v(card, "less") * 0.01}
			if r.pays(card):
				add["speed"] = -r.v(card, "slow") * 0.01
			return add
		"pact": return {"max_hp": -r.v(card, "hp")} if r.pays(card) else {}
	return {}


## Takes an upgrade off a player again, with all it gave.
static func unfit(p: Player, card: String) -> void:
	var r := p.rig
	var titan := r.attuned("form_body")
	var back := {}
	var gave := body_of(r, card)
	for k: String in gave:
		back[k] = -float(gave[k])
	r.unfit(card)
	if titan and not r.attuned("form_body"):
		back["max_hp"] = float(back.get("max_hp", 0.0)) - r.v("form_body", "hp")
	p.fit_ability({"id": card, "add": back})
	dress(p)


## Fits an upgrade to a player: the numbers of their body, the look of them, and any synergy it completes.
static func fit(p: Player, card: String, brings := true) -> void:
	var r := p.rig
	var fresh := r.fit(card)
	var c: Dictionary = Magitech.CARDS[card]
	if card == "wake":
		p.world.prepare_allies("skeleton", 3)
	if card in ["tin_guard", "reserves"]:
		p.world.prepare_allies(MagitechDeeds.SOLDIER, 2)
	if p.bot_peer == 0:
		Game.workshop.curses = Magitech.of_family(r.cards, "curse")
	p.fit_ability({"id": card, "name": c["name"], "icon": c["icon"], "add": body_of(r, card)})
	if fresh.has("form_body"):
		p.fit_ability({"id": "form_body", "add": {"max_hp": r.v("form_body", "hp")}})
	dress(p)
	_announce(p, fresh)
	tell(p)
	if brings:
		MagitechDeeds.fitted(p)


## What its parts have just become together.
static func _announce(p: Player, fresh: Array[String]) -> void:
	var r := p.rig
	for s: String in fresh:
		var title := Magitech.title(s)
		if p.bot_peer == 0:
			if Magitech.FORMS.has(s):
				Game.magitech_attuned(s)
				p.say("Attuned: %s!\n%s" % [title, Magitech.says(s)])
			else:
				var new := Game.magitech_discover(s)
				p.say(("Synergy discovered: %s!" if new else "Synergy: %s!") % title)
			p.sfx("synergy", 0.0)
			p.world.fx_rise(p.global_position, r.colour)
			p.world.fx_ring(p.global_position, 3.0, r.colour)


## Every other phone draws the same machine. Said again every so often, for whoever joined since.
static func tell(p: Player) -> void:
	p.rig.told = 9.0
	if Net.active():
		Net.magi_look(p.net_id(), p.rig.frame, p.rig.evo, PackedStringArray(p.rig.cards), seen_drones(p.rig), p.rig.saws)
		if p.bot_peer != 0:
			Net.show_machine(p.net_id(), p.rig.frame, p.rig.evo, p.rig.cards, seen_drones(p.rig), p.rig.saws)


## The parts on the weapon and the drones about it.
static func dress(p: Player) -> void:
	if p.bot_peer == 0:
		field(p).crew(p, seen_drones(p.rig), p.rig.saws) # (a bot's circle the body others see)
	p.magitech_dress()


## The class set up: the bench's weapon in hand, its playstyle's body.
static func begin(p: Player) -> void:
	p.rig = MagitechRig.for_bot() if p.bot_peer != 0 else MagitechRig.from_bench(Game.workshop.bench())
	if p.bot_peer == 0:
		Game.workshop.curses = 0
	if p.rig.style == "glass":
		p.mods["max_hp"] = float(p.mods["max_hp"]) - float(ClassDefs.ALL[Magitech.ID]["hp"]) * p.rig.v("glass", "hp") * 0.01
	if p.rig.style == "hexed":
		p.mods["max_hp"] = float(p.mods["max_hp"]) - float(ClassDefs.ALL[Magitech.ID]["hp"]) * p.rig.v("hexed", "hp") * 0.01
	if p.rig.style == "tinker":
		var got := p.rig.deck.duplicate()
		got.shuffle()
		for card: String in got.slice(0, int(p.rig.v("tinker", "n"))):
			fit(p, card, false)
	# Built now, while the map loads, and not in the middle of the fight that first needs them.
	field(p)
	MagitechLook.coil_mesh()
	MagitechLook.mine_mesh()
	field(p).greats.build_ahead(Magitech.great_of(p.rig.frame))
	if p.bot_peer == 0:
		for evo: String in Magitech.evolutions_of(p.rig.frame):
			MagitechForms.meshes(evo)
	if p.rig.deck.has("wake"):
		p.world.prepare_allies("skeleton", 3)
	if p.rig.deck.has("tin_guard") or p.rig.deck.has("reserves"):
		p.world.prepare_allies(MagitechDeeds.SOLDIER, 2)
