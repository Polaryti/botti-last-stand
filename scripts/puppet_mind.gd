class_name PuppetMind
extends LandMind
## What the troupe of Titella does (docs/TITELLA.md), worked out on the host. They are let down on their threads
## (DROP_TIME), and never go for the Puppeteer (World.nearest_player). While an Encore lasts they are faster.
##   nutcracker   walks up and strikes; brings the sabre down with both hands on whoever is near; spits nuts from afar.
##   harlequin    leaps on you head over heels, strikes, and skips away again.
##   ballerina    turns towards you in a curve with both fans out, and is giddy after it.
##   understudy   comes at you with a sword. It lasts STANDS_IN seconds; broken before that, it gives back a footlight.
##   string_knot  holds up the cross.

const KINDS := ["nutcracker", "harlequin", "ballerina", "understudy", "string_knot"]
const DROP_TIME := 0.9
const DROP_FROM := 11.0
const ENCORE := 1.4 # how much faster
const STANDS_IN := 22.0

const CLEAVE_EVERY := 6.0
const CLEAVE_TELL := 0.95
const CLEAVE_REACH := 2.7
const NUT_EVERY := 6.5
const NUT_TELL := 1.2
const NUT_REACH := 2.2
const NUT := Vector2(6.0, 22.0)
const LEAP_EVERY := 4.2
const LEAP := Vector2(2.6, 11.0)
const LEAP_TELL := 0.5
const LEAP_TIME := 0.62
const SKIP_TIME := 0.8
const TURN_EVERY := 6.0
const TURN_TELL := 0.75
const TURN_TIME := 2.2
const TURN_SPEED := 7.6
const TURN_REACH := 2.1
const TURN_AGAIN := 0.55
const GIDDY := 1.2

var _pace := 0.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _cut := {}
var _bend := 1.0
var _stood := 0.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(1.0, 3.0)
	cooldown_b = randf_range(1.5, 4.0)


func start(z: Zombie) -> void:
	_pace = z._speed
	if kind == "string_knot":
		return
	phase = "drop"
	left = DROP_TIME
	_show(z, "m_rise")


func interrupt(z: Zombie) -> void:
	if kind == "string_knot" or phase in ["", "leap", "drop"]:
		return
	phase = ""
	z.mesenlla_warning = false
	_show(z, "")
	MistSeal.break_from(z.world, z.net_id)


func after(z: Zombie) -> void:
	if phase == "" and kind != "string_knot":
		_show(z, "m_swipe" if z._attack_left > 0.0 else "", z.mesenlla_warning)


func on_death(z: Zombie) -> void:
	var night := z.world.land as PuppetNight
	if night:
		night.broken(z)


func tick(z: Zombie, target: Target, _toward: Vector3, dist: float, delta: float) -> bool:
	if kind == "string_knot":
		_still(z)
		return true
	cooldown -= delta
	cooldown_b -= delta
	var night := z.world.land as PuppetNight
	z._speed = _pace * (ENCORE if night and night.encore() else 1.0)
	if kind == "understudy":
		_stood += delta
		if _stood > STANDS_IN and phase != "drop":
			z.release() # its scene is over; nothing is given back
			return true
	if phase == "drop":
		left -= delta
		_still(z)
		if left <= 0.0:
			phase = ""
			_show(z, "")
			z.world.fx_dust(z.position, 0.7)
			z.world.sfx_at("puppet_voice", z.position, -2.0)
		return true
	match kind:
		"nutcracker": return _nutcracker(z, target, dist, delta)
		"harlequin": return _harlequin(z, target, dist, delta)
		"ballerina": return _ballerina(z, target, dist, delta)
	return false


func _nutcracker(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 6.0, 0.6):
		return true
	if cooldown <= 0.0 and dist < 3.4 and _level(z, target):
		cooldown = CLEAVE_EVERY * randf_range(0.8, 1.3)
		_tell(z, target.global_position, CLEAVE_TELL, "m_slam")
		MistSeal.cast(z, _ground(z, z.position + (target.global_position - z.position).limit_length(2.0)), CLEAVE_REACH, CLEAVE_TELL + 0.12, z._damage * 1.4, 0.0, MistSeal.Style.QUAKE)
		return true
	if cooldown_b <= 0.0 and dist > NUT.x:
		var who := _mark(z, NUT.y, 2.0)
		if who:
			cooldown_b = NUT_EVERY * randf_range(0.85, 1.3)
			_tell(z, who.global_position, NUT_TELL - 0.3, "m_throw")
			z.world.sfx_at("nut_crack", z.position, 0.0)
			MistSeal.cast(z, _ground(z, who.global_position + who.velocity * Vector3(0.35, 0, 0.35)), NUT_REACH, NUT_TELL, z._damage, 0.0, MistSeal.Style.BOULDER)
			return true
	return false


func _harlequin(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 12.0)
			if left <= 0.0:
				phase = "leap"
				left = LEAP_TIME
				_from = z.position
				_show(z, "m_lunge", false)
			return true
		"leap":
			left -= delta
			var k := clampf(1.0 - left / LEAP_TIME, 0.0, 1.0)
			z.position = _from.lerp(_to, k)
			z.position.y = maxf(z.world.ground_at(z.position), lerpf(_from.y, _to.y, k)) + sin(k * PI) * 2.4
			_still(z)
			if k >= 1.0:
				z.position.y = z.world.ground_at(z.position)
				phase = "skip"
				left = SKIP_TIME
				_bend = 1.0 if randf() < 0.5 else -1.0
				_show(z, "", false)
			return true
		"skip": # away, and round, before anybody can answer it
			left -= delta
			var off := (z.position - target.global_position) * Vector3(1, 0, 1)
			var way := (off.normalized() if off.length() > 0.2 else Vector3.BACK).rotated(Vector3.UP, 0.9 * _bend)
			if z.world.grid.is_free(z.world.grid.to_cell(z.position + way * 1.6)):
				_step(z, z.position + way * 2.0, z._speed * 1.25, delta, 14.0)
			else:
				_still(z)
			if left <= 0.0:
				phase = ""
			return true
	if _busy(z, delta):
		return true
	if cooldown > 0.0 or dist < LEAP.x or dist > LEAP.y or absf(target.global_position.y - z.position.y) > 4.6:
		return false
	var way := (target.global_position - z.position) * Vector3(1, 0, 1)
	var to := _ground(z, z.position + way.normalized() * (way.length() - 0.4))
	if not z.world.grid.is_free(z.world.grid.to_cell(to)) or not z.world.has_line_of_sight(z.position + Vector3.UP * 1.6, target.eye_position()):
		return false
	cooldown = LEAP_EVERY * randf_range(0.8, 1.3)
	_to = to
	phase = "tell"
	left = LEAP_TELL
	aim = to
	_show(z, "m_slam", true)
	z.world.sfx_at("harlequin_bells", z.position, 0.0)
	MistSeal.cast(z, _to, 1.7, LEAP_TELL + LEAP_TIME, z._damage, 0.0, MistSeal.Style.LUNGE)
	return true


func _ballerina(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 7.0)
			if left <= 0.0:
				phase = "turn"
				left = TURN_TIME
				var way := (target.global_position - z.position) * Vector3(1, 0, 1)
				heading = way.normalized().rotated(Vector3.UP, 0.7 * _bend)
				_cut.clear()
				_show(z, "m_charge", false)
				z.world.sfx_at("ballerina_turn", z.position, 2.0)
			return true
		"turn":
			left -= delta
			heading = heading.rotated(Vector3.UP, -_bend * delta * 0.75) # the curve she comes in on
			var pace := TURN_SPEED * (ENCORE if z._speed > _pace * 1.01 else 1.0)
			z.velocity = heading * pace * z._tick_every
			z.move_and_slide()
			z.velocity = heading * pace
			z.position.y = z.world.ground_at(z.position)
			if z.is_on_wall():
				var off := z.get_wall_normal() * Vector3(1, 0, 1)
				heading = (heading.bounce(off.normalized()) if off.length() > 0.1 else -heading).normalized()
			for p: Target in z.world.players + z.world.allies:
				if p.dead or p.puppeteer or p.global_position.distance_to(z.position) > TURN_REACH or not _level(z, p, 1.8):
					continue
				if z.world.now - float(_cut.get(p.get_instance_id(), -9.0)) > TURN_AGAIN:
					_cut[p.get_instance_id()] = z.world.now
					p.hurt(z._damage * 0.75, z.position, z)
			if left <= 0.0:
				phase = "after"
				left = GIDDY
				_still(z)
				_show(z, "m_stag", false)
			return true
	if _busy(z, delta):
		return true
	if cooldown > 0.0 or dist > 11.0 or dist < 1.6 or not z._sees or not _level(z, target):
		return false
	cooldown = TURN_EVERY * randf_range(0.85, 1.25)
	_bend = 1.0 if randf() < 0.5 else -1.0
	phase = "tell"
	left = TURN_TELL
	_show(z, "m_swipe", true)
	z.world.sfx_at("ballerina_key", z.position, 1.0)
	return true
