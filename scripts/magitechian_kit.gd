class_name MagitechianKit
## The Magitechian in a fight (DEC-036). It has no profession: what it is, is what has been fitted to it
## (MagitechRig). Everything it does comes out as sparks, and every spark carries the whole machine, so
## upgrades meet each other in the air: a spark that splits, leaps and burns does all three at once.
##
## Any other weapon it picks up works too: each blow or shot of it that lands throws off one spark.
## Against other players only a spark somebody fired counts, not what splits, leaps or bursts from it.

const FOUND_WEAPON := 0.5 # the share of a spark thrown off by a weapon that is not its own
const RIVAL_MOST := 1.3 # the most one attack can do to another player, over what the bare weapon would
const HELPER_KNOCK := 0.4
const DRONE_REACH := 16.0


static func is_one(p: Player) -> bool:
	return p.rig != null


static func field(p: Player) -> SparkField:
	return p.world.spark_field()


static func art(p: Player) -> Dictionary:
	var d: Dictionary = Magitech.CORES[p.rig.core]
	return {"name": d["name"], "cost": d["cost"], "cast": d["cast"], "cd": d["cd"], "icon": d["icon"], "anim": "Spellcast_Shoot"}


# --- Attacking

## One attack with one of its own weapons. The player's cooldown is already set.
static func attack(p: Player, _d: Dictionary) -> void:
	var r := p.rig
	if r.style == "blood":
		p.hp = maxf(1.0, p.hp - r.v("blood", "cost"))
	r.attacks += 1
	_judge(r, r.attacks - 1)
	var opts := {"attack": r.attacks, "share": 1.0}
	if r.style == "overseer":
		opts["share"] *= 1.0 - r.v("overseer", "less") * 0.01
	if r.has("static"):
		var most := r.v("static", "most")
		var got := minf(most, r.charge * r.v("static", "per"))
		opts["share"] *= 1.0 + got * 0.01
		opts["full"] = got >= most - 0.5
	r.charge = 0.0
	if r.capacitor > 0:
		r.capacitor -= 1
		opts["share"] *= 1.0 + r.v("capacitor", "dmg") * 0.01
	if r.has("thirteenth") and r.attacks % r.great_every() == 0:
		opts["share"] *= r.v("thirteenth", "times")
		opts["great"] = true
		p.shake(0.5)
	opts["freeze"] = r.has("deep_freeze") and r.attacks % r.freeze_every() == 0
	opts["knot"] = r.has("gravity") and r.attacks % int(r.v("gravity", "every")) == 0
	opts["scorch"] = r.has("scorch") and r.attacks % int(r.v("scorch", "every")) == 0
	opts["star"] = r.has("fallen_star") and r.attacks % int(r.v("fallen_star", "every")) == 0
	var dir := p.world.assist_aim(p.camera.global_position, -p.camera.global_basis.z, r.reach)
	var from := p.camera.global_position + dir * 0.55 + p.camera.global_basis.x * 0.13 + Vector3.DOWN * 0.07
	volley(field(p), p, from, dir, opts)
	if r.has("echo"):
		r.echoes.append([r.v("echo", "wait"), opts["share"] * r.v("echo", "share") * 0.01, int(r.v("endless_echo", "n")) if r.alive("endless_echo") else 1])
	p.magitech_recoil(float(Magitech.FRAMES[r.frame]["kick"]) * (1.8 if opts.get("great", false) else 1.0))
	var sound: String = {"spark_pistol": "spark_shot", "thunder_gauntlet": "gauntlet", "coil_lance": "coil_lance", "scatter_horn": "scatter_horn", "disc_thrower": "disc", "burning_lens": "lens"}[r.frame]
	p.sfx(sound, -9.0 if r.frame == "burning_lens" else -5.0, 0.62 if opts.get("great", false) else randf_range(0.95, 1.06))
	p.magitech_noise(4.0 if r.frame == "burning_lens" else 9.0)


## The Metronome: an attack all of whose sparks came to nothing starts the count again.
static func _judge(r: MagitechRig, last: int) -> void:
	if last <= 0 or not r.has("metronome"):
		return
	r.streak = r.streak + 1 if r.landed.has(last) else 0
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
		dirs.append(way)
	if r.has("backfire") and not opts.get("helper", false) and not ring:
		dirs.append(Vector3(-dir.x, dir.y * 0.3, -dir.z).normalized())
	var big := r.size * (3.0 if opts.get("great", false) else 1.0)
	for i in dirs.size():
		var s := spark(p, from, dirs[i] * r.speed, r.reach, r.dmg * share, big)
		s.attack = opts.get("attack", 0)
		s.freeze = opts.get("freeze", false)
		s.knot = opts.get("knot", false) and i == 0
		s.scorch = opts.get("scorch", false)
		s.star = opts.get("star", false) and i == 0
		s.full = opts.get("full", false)
		s.foes = not opts.get("helper", false) or ring
		if opts.has("colour"):
			s.colour = opts["colour"]
		f.add(s)
	if Net.active():
		Net.magi_volley(p.net_id(), from, dirs, r.speed, r.reach, big, r.colour, r.pierce > 0, r.frame == "disc_thrower")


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
	c.foes = false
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
	var dmg := s.dmg * p.damage_multiplier() * p.m("spell_damage") * r.scale_now(p) * r.scale_against(p, z)
	if r.has("snowball"):
		dmg *= 1.0 + minf(r.v("snowball", "most"), s.flown * r.v("snowball", "per")) * 0.01
	if s.orbit > 0.0:
		dmg *= 1.2 if r.alive("planets") else 0.6
	var luck := r.crit_bonus()
	if luck > 0.0 and randf() < luck:
		dmg *= 2.0
	if s.attack > 0:
		r.landed[s.attack] = true
		if r.landed.size() > 60:
			r.landed.clear()
	var dir := s.vel.normalized()
	# What it does to whatever it touches, before the blow: a dying enemy keeps it.
	if r.has("ember"):
		z.ignite(ZombieDefs.BURN_SECONDS)
		r.touch(id, "burn", r.now + ZombieDefs.BURN_SECONDS)
	if r.has("rime"):
		z.slow(r.v("rime", "secs"))
		r.touch(id, "slow", r.now + r.v("rime", "secs"))
	if r.has("venom"):
		z.add_dot(r.v("venom", "dps"), r.v("venom", "secs"))
		p.note_magitech_poison(r.v("venom", "dps"))
		r.touch(id, "venom", r.now + r.v("venom", "secs"))
	if s.freeze:
		z.freeze(r.v("deep_freeze", "secs"))
		r.touch(id, "frozen", r.now + r.v("deep_freeze", "secs"))
		r.touch(id, "slow", r.now + r.v("deep_freeze", "secs"))
	if r.has("rod"):
		z.mark(1.0 + r.v("rod", "more") * 0.01, r.v("rod", "secs"))
	if r.has("corrode"):
		r.rust(id)
	var big := z.is_boss() or z.is_miniboss()
	if r.has("reaper") and not big and z.hp - dmg < z.max_hp * r.reaper_below():
		dmg = maxf(dmg, z.hp + 1.0)
	var steam := r.alive("steam_burst") and r.marked(id, "burn") and r.marked(id, "slow") and not r.marked(id, "steamed")
	var spot := z.centre()
	w.damage_zombie(z, p.modify_damage(z, dmg), dir, r.knock * (1.0 if s.gen == 0 else HELPER_KNOCK), at, false)
	r.hits += 1
	if r.has("siphon") and r.hits % int(r.v("siphon", "every")) == 0 and p.hp < p.max_hp():
		p.heal(r.v("siphon", "heal") * (2.0 if r.alive("blood_engine") else 1.0))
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
	if r.chain > 0 and s.gen < 2 and s.chains and f.allow():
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


## Lightning from one enemy to the next.
static func _leap(f: SparkField, s: SparkField.Spark, first: Zombie, dmg: float) -> void:
	var p := s.p
	var r := s.rig
	var from := first.centre()
	var struck := {first.get_instance_id(): true}
	var share := r.chain_share
	for i in r.chain:
		var next: Zombie = null
		var near := r.chain_reach
		for z: Zombie in p.world.zombies_near(from - Vector3.UP, r.chain_reach + 1.0, 24):
			var d := z.centre().distance_to(from)
			if not struck.has(z.get_instance_id()) and d < near:
				near = d
				next = z
		if next == null:
			return
		var id := next.get_instance_id()
		struck[id] = true
		var to := next.centre()
		f.arc(from, to, Magitech.TAG_COLOURS["storm"])
		if Net.active() and i == 0:
			Net.magi_arc(p.net_id(), from, to)
		if r.alive("superconductor") and r.marked(id, "slow"):
			next.stun(r.v("superconductor", "secs"))
		# The lightning carries what the spark does.
		if r.has("ember"):
			next.ignite(ZombieDefs.BURN_SECONDS)
			r.touch(id, "burn", r.now + ZombieDefs.BURN_SECONDS)
		if r.has("rime"):
			next.slow(r.v("rime", "secs"))
			r.touch(id, "slow", r.now + r.v("rime", "secs"))
		if r.has("venom"):
			next.add_dot(r.v("venom", "dps"), r.v("venom", "secs"))
			r.touch(id, "venom", r.now + r.v("venom", "secs"))
		p.world.damage_zombie(next, dmg * share, to - from, 0.4, to, false)
		from = to
	if r.hits % 3 == 0:
		p.world.sfx_here("chain_lightning", from, -13.0)


## A blast of the machine's own. `sure`: also strikes the enemy it began on; `lights`: sets fire.
## Falling Star: a splinter of Astravale's star, down on this place after a moment.
const STAR_FALLS := 0.45
static func _star(f: SparkField, p: Player, at: Vector3) -> void:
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
			burst(f, p, ground + Vector3.UP * 0.9, p.rig.v("fallen_star", "r"), p.rig.v("fallen_star", "dmg") * p.damage_multiplier(), Color(1.0, 0.82, 0.52))
			w.sfx_here("star_strike", ground, -10.0)
		star.queue_free())


static func burst(f: SparkField, p: Player, at: Vector3, radius: float, dmg: float, col: Color, loud := false, but: Zombie = null, lights := false) -> void:
	var w := p.world
	var was := w.begin_act(p)
	for z: Zombie in w.zombies_near(at - Vector3.UP * 0.9, radius + 0.6, 20):
		if z == but:
			continue
		if lights:
			z.ignite(ZombieDefs.BURN_SECONDS)
			p.rig.touch(z.get_instance_id(), "burn", p.rig.now + ZombieDefs.BURN_SECONDS)
		w.damage_zombie(z, dmg, z.position - at, 2.0, z.centre(), false)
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
	var dmg := minf(s.dmg * r.scale_now(p), r.rival_left)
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
	var may_circle := r.has("satellites") and s.orbit <= 0.0 and not s.homeward and s.hit.is_empty() and s.gen == 0
	if r.alive("broken_heavens") and s.gen == 1 and s.orbit <= 0.0:
		may_circle = true
	if may_circle:
		var circling := 0
		for o in f.sparks:
			if o.p == p and o.orbit > 0.0:
				circling += 1
		if circling < 14:
			s.orbit = r.v("satellites", "secs") * (2.0 if r.alive("planets") else 1.0)
			s.orbit_r = randf_range(1.5, 2.6)
			s.angle = randf() * TAU
			s.pierce = 99
			s.foes = false
			s.at = p.global_position + Vector3(cos(s.angle) * s.orbit_r, 1.1, sin(s.angle) * s.orbit_r)
			s.from = s.at
			s.hit.clear()
			return true
	if not spent or s.orbit < 0.0:
		return false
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


## A blow or a shot of some other weapon landed: one spark flies on from there.
static func on_found_weapon(p: Player, at: Vector3, struck: Zombie) -> void:
	var r := p.rig
	if WeaponDefs.ALL[p.weapon_id()].get("magitech", false):
		return
	r.attacks += 1
	var but: Array[RID] = []
	if struck:
		but.append(struck.get_rid())
	var next := p.world.nearest_zombie_excluding(at, 9.0, but)
	var dir := (next.centre() - at).normalized() if next else -p.camera.global_basis.z
	var s := spark(p, at, dir * r.speed, minf(r.reach, 12.0), r.dmg * FOUND_WEAPON, r.size)
	s.foes = false
	if struck:
		s.hit[struck.get_instance_id()] = INF
	field(p).add(s)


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
			field(p).crew(p, r.drones, r.saws)
		tell(p)
	r.overload_left = maxf(0.0, r.overload_left - delta)
	r.aegis_left = maxf(0.0, r.aegis_left - delta)
	r.kick_rest = maxf(0.0, r.kick_rest - delta)
	if r.style == "motion":
		if Vector2(p.velocity.x, p.velocity.z).length() > 1.5:
			r.wind = minf(1.0, r.wind + delta / r.v("motion", "secs"))
			r.still = 0.0
		else:
			r.still += delta
			if r.still > 1.0:
				r.wind = 0.0
	if not r.echoes.is_empty():
		for e: Array in r.echoes.duplicate():
			e[0] -= delta
			if e[0] <= 0.0:
				var dir := -p.camera.global_basis.z
				volley(field(p), p, p.camera.global_position + dir * 0.6 + p.camera.global_basis.x * randf_range(-0.4, 0.4), dir, {"share": e[1], "helper": true, "colour": r.colour.lerp(Color(0.5, 0.6, 1.0), 0.4)})
				p.sfx("spark_shot", -14.0, 1.4)
				e[2] -= 1
				e[0] = r.v("echo", "wait")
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
			if field(p).sparks.any(func(s: SparkField.Spark) -> bool: return s.p == p and s.orbit > 0.0):
				var was := p.world.begin_act(p)
				for z: Zombie in p.world.zombies_near(p.global_position, r.v("the_sun", "r"), 16):
					z.ignite(ZombieDefs.BURN_SECONDS)
					r.touch(z.get_instance_id(), "burn", r.now + ZombieDefs.BURN_SECONDS)
				p.world.end_act(was)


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
				p.world.damage_zombie(z, r.v("saw_halo", "dmg") * p.damage_multiplier() * r.scale_now(p), z.position - p.global_position, 1.5, z.centre(), false)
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
	r.forget(id)
	if p.bot_peer == 0:
		Game.magitech_killed(z.is_boss() or z.is_miniboss())


## A blow is about to land. True if the Aegis Field stopped it.
static func stops(p: Player, attacker: Zombie) -> bool:
	var r := p.rig
	if r.aegis_left <= 0.0:
		return false
	p.sfx("block", -5.0, 1.5, 0.1)
	var n := int(Magitech.CORES["aegis"]["v"]["n"])
	var dir := (attacker.centre() - p.eye_position()).normalized() if attacker else -p.camera.global_basis.z
	volley(field(p), p, p.eye_position() + dir * 0.7, dir, {"share": 1.0, "helper": true, "count": n})
	return true


static func on_hurt(p: Player, attacker: Zombie) -> void:
	var r := p.rig
	if r.has("kickback") and r.kick_rest <= 0.0:
		r.kick_rest = r.v("kickback", "rest")
		burst(field(p), p, p.global_position + Vector3.UP * 0.9, r.v("kickback", "r"), r.v("kickback", "dmg") * p.damage_multiplier(), Color(1.0, 0.75, 0.35), true)
	if r.has("live_casing"):
		var was := p.world.begin_act(p)
		if r.alive("iron_maiden"):
			p.world.fx_ring(p.global_position, r.v("iron_maiden", "r"), Magitech.TAG_COLOURS["storm"])
			for z: Zombie in p.world.zombies_near(p.global_position, r.v("iron_maiden", "r"), 12):
				z.stun(r.v("live_casing", "secs"))
				p.world.damage_zombie(z, r.v("iron_maiden", "dmg"), z.position - p.global_position, 2.0, z.centre(), false)
		elif attacker:
			attacker.stun(r.v("live_casing", "secs"))
			p.world.damage_zombie(attacker, r.v("live_casing", "dmg"), attacker.position - p.global_position, 1.0, attacker.centre(), false)
		p.world.end_act(was)


## Would have died. True if the Phoenix Cell brought it back.
static func phoenix(p: Player) -> bool:
	var r := p.rig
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
	var d: Dictionary = Magitech.CORES[r.core]["v"]
	if r.has("capacitor"):
		r.capacitor = maxi(r.capacitor, int(r.v("capacitor", "n")))
	if r.has("afterburner"):
		p.add_magitech_buff("speed", r.v("afterburner", "fast") * 0.01, r.v("afterburner", "secs"))
	var chest := p.global_position + Vector3.UP * 1.1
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


static func _coil(p: Player, secs: float, share := -1.0) -> void:
	var at := p.global_position - p.global_basis.z * 0.9
	at.y = p.global_position.y
	if share < 0.0:
		share = float(Magitech.CORES["coil"]["v"]["share"]) * 0.01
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


static func has_use(p: Player) -> bool:
	return true if p.rig.core != "aegis" else p.rig.aegis_left <= 0.0


# --- Fitting

## Fits an upgrade to a player: the numbers of their body, the look of them, and any synergy it completes.
static func fit(p: Player, card: String) -> void:
	var r := p.rig
	var fresh := r.fit(card)
	var c: Dictionary = Magitech.CARDS[card]
	var add := {}
	match card:
		"plating": add["damage_taken"] = -r.v(card, "less") * 0.01
		"second_heart": add["max_hp"] = r.v(card, "hp")
		"spring_heels": add["speed"] = r.v(card, "fast") * 0.01
		"glass_lens": add["max_hp"] = -r.v(card, "hp")
		"precision": add["crit_chance"] = r.v(card, "chance") * 0.01
		"spare_fuse": add["art_cd"] = -r.v(card, "less") * 0.01
		"mist_cell":
			add["mana"] = r.v(card, "mana")
			add["mana_regen"] = r.v(card, "fast") * 0.01
		"wake": p.world.prepare_allies("skeleton", 3)
	p.fit_ability({"id": card, "name": c["name"], "icon": c["icon"], "add": add})
	dress(p)
	for s: String in fresh:
		var title: String = Magitech.SYNERGIES[s]["name"]
		if p.bot_peer == 0:
			var new := Game.magitech_discover(s)
			p.say(("Synergy discovered: %s!" if new else "Synergy: %s!") % title)
			p.sfx("synergy", 0.0)
			p.world.fx_rise(p.global_position, r.colour)
			p.world.fx_ring(p.global_position, 3.0, r.colour)
	tell(p)


## Every other phone draws the same machine. Said again every so often, for whoever joined since.
static func tell(p: Player) -> void:
	p.rig.told = 9.0
	if Net.active():
		Net.magi_look(p.net_id(), p.rig.frame, PackedStringArray(p.rig.cards), p.rig.drones, p.rig.saws)
		if p.bot_peer != 0:
			Net.show_machine(p.net_id(), p.rig.frame, p.rig.cards, p.rig.drones, p.rig.saws)


## The parts on the weapon and the drones about it.
static func dress(p: Player) -> void:
	if p.bot_peer == 0:
		field(p).crew(p, p.rig.drones, p.rig.saws) # (a bot's circle the body others see)
	p.magitech_dress()


## The class set up: the bench's weapon in hand, its playstyle's body.
static func begin(p: Player) -> void:
	p.rig = MagitechRig.for_bot() if p.bot_peer != 0 else MagitechRig.from_bench(Game.workshop.bench())
	if p.rig.style == "glass":
		p.mods["max_hp"] = float(p.mods["max_hp"]) - float(ClassDefs.ALL[Magitech.ID]["hp"]) * p.rig.v("glass", "hp") * 0.01
	# Built now, while the map loads, and not in the middle of the fight that first needs them.
	field(p)
	MagitechLook.coil_mesh()
	if p.rig.deck.has("wake"):
		p.world.prepare_allies("skeleton", 3)
