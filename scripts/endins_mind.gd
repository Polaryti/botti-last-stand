class_name EndinsMind
extends LandMind
## What those who keep Endins do (docs/ENDINS.md), worked out on the host or alone. Where it is day they are stone
## (`rest`); where it is night, or where a Lampbearer's lamp hangs near them, they are awake.
##   sleeper      walks up and strikes; now and then the bar comes down with both hands.
##   lampbearer   never sleeps. Keeps its distance, throws its dark, and wakes whoever stands within LAMP_REACH of it.
##   reaper       fast. Spins with both sickles out, and does not stop where you were.
##   roof_runner  leaps on you, down from a roof if there is one.
##   rice_heron   stoops as every bird does. Day finds it in the air: it falls, and breaks.
##   millstone    pushes its stone over you in a straight line.
##   sun_stone    holds a region. It is shut by night, and nothing gets through its lids.
##   lidkeeper    the boss. In the light it is stone, and nothing hurts it nor does it hurt; it is fought in the dark.

const KINDS := ["sleeper", "lampbearer", "reaper", "roof_runner", "rice_heron", "millstone", "sun_stone", "lidkeeper"]
const STONE_TAKES := 0.7 # of any blow, to one that is stone: it stands still for it, and that is enough
const LAMP_REACH := 9.0
const LOOK_EVERY := 0.3
const BAR_EVERY := 7.5
const BAR_TELL := 1.0
const BAR_REACH := 2.6
const DARK_EVERY := 5.2
const DARK_TELL := 1.25
const DARK_REACH := 2.7
const DARK_FAR := 24.0
const LAMP_KEEP := Vector2(8.0, 17.0)
const WHIRL_EVERY := 6.5
const WHIRL_TELL := 0.8
const WHIRL_TIME := 1.7
const WHIRL_SPEED := 7.4
const WHIRL_REACH := 2.3
const WHIRL_AGAIN := 0.5 # seconds between two cuts of the same one
const GIDDY := 1.1 # after it: now is the time
const LEAP_EVERY := 4.4
const LEAP := Vector2(3.0, 11.0)
const LEAP_TELL := 0.55
const LEAP_TIME := 0.6
const PUSH_EVERY := 7.0
const PUSH := Vector2(6.0, 26.0)
const PUSH_TELL := 1.15
const PUSH_SPEED := 11.0
const PUSH_WIDE := 1.6
const DROP_EVERY := 6.0 # its stone, lifted and let fall on whoever is near
const DROP_REACH := 4.2
## The Lidkeeper.
const ACT_TWO := 0.66
const ACT_THREE := 0.33
const SWEEP_EVERY := 3.4
const SWEEP_FAR := 6.4
const SWEEP_REACH := 5.4
const STAMP_EVERY := 12.0
const STAMP_REACH := 7.0
const PLATES_EVERY := 9.0
const PLATES := 5
const PLATE_REACH := 2.5
const CALL_EVERY := 24.0
const SHUT_EVERY := 21.0
const SHUT_TIME := 7.0
const CAUGHT_FOR := 5.0 # seconds of stone, if the day catches it, before it shuts the lid to get out of it
const DASHES := 3
const DASH_SPEED := 24.0
const DASH_TELL := 0.9
const DASH_FAR := 21.0
const CHANGE_TIME := 2.6

var act := 0
var sleeps := false
var _look := randf() * LOOK_EVERY
var _cut := {} # who was cut last, and when
var _rush_from := Vector3.ZERO
var _rush_to := Vector3.ZERO
var _dashes := 0
var _c := PackedFloat32Array([4.0, 7.0, 12.0, 9.0]) # plates, stamp, call, blink
var _woke := -9.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(1.5, 4.0)
	cooldown_b = randf_range(1.0, 2.5)


var _caught := 0.0


## As it takes the field: by day it is set down in stone, and nobody sees it come.
func start(z: Zombie) -> void:
	_look = 0.0
	sleeps = false
	if kind == "lidkeeper":
		phase = "enter"
		left = 3.2
		_show(z, "m_roar", true)


# --- Day and night ------------------------------------------------------------------------------------------

## Whether it is day for it: its place is in the light, and no dark lamp hangs near.
func in_day(z: Zombie) -> bool:
	var w := z.world
	var war := w.astra_war as EndinsWar
	if war and war.phase == AstraWar.Phase.FLIGHT or w.inner_sun == null:
		return false
	var at := z.global_position
	if w.day_at(at) < 0.5:
		return false
	if kind in ["sun_stone", "lidkeeper"] or (war and war.beamed(at)):
		return true
	return not (war and war.lamp_near(at, war.lamp_reach()))


## True while it stands in stone (Zombie, before anything else it does).
func rest(z: Zombie, delta: float) -> bool:
	if kind == "lampbearer":
		var war := z.world.astra_war as EndinsWar
		if war == null or not war.beamed(z.global_position):
			sleeps = false
			return false
	_look -= delta
	if _look <= 0.0:
		_look = LOOK_EVERY
		var day := in_day(z)
		if kind == "sun_stone":
			day = not day # it is shut by night
		if day != sleeps:
			if day:
				_fall_asleep(z)
			else:
				_wake(z)
	if kind == "sun_stone":
		_show(z, "m_sink" if sleeps else "")
		return true
	if kind == "lidkeeper":
		_caught = _caught + delta if sleeps else 0.0
		if _caught > CAUGHT_FOR and z.world.astra_war is EndinsWar: # it does not wait for the night: it shuts the lid
			_caught = 0.0
			(z.world.astra_war as EndinsWar).blink(SHUT_TIME)
	return sleeps


func _fall_asleep(z: Zombie) -> void:
	if kind == "rice_heron": # it was in the air
		z.next_hitter = -1
		z.take_damage(99999.0, Vector3.DOWN, 0.0, z.centre())
		return
	if phase in ["leap", "change"]:
		return # (it lands first)
	sleeps = true
	phase = ""
	z._cancel_windup()
	MistSeal.break_from(z.world, z.net_id)
	z.mesenlla_warning = false
	if not kind == "sun_stone":
		_show(z, "m_sink")


func _wake(z: Zombie) -> void:
	sleeps = false
	if kind == "sun_stone":
		return
	_woke = z.world.now
	cooldown = maxf(cooldown, randf_range(0.6, 2.0))
	phase = "wake"
	left = 0.7
	_show(z, "m_roar" if kind != "roof_runner" else "m_slam")


## How much of a blow lands (Zombie.take_damage).
func absorb(z: Zombie, amount: float) -> float:
	if amount > 5000.0:
		return amount
	if kind == "sun_stone":
		if sleeps:
			var me := z.world.player
			if me and me.global_position.distance_to(z.position) < 30.0 and z.world.now > _woke:
				_woke = z.world.now + 6.0
				me.say("[danger]Shut until day[/danger]")
			z.world.sfx_at("block", z.position, -3.0)
			return 0.0
		return amount
	if kind == "lidkeeper":
		if sleeps or phase in ["enter", "change"]:
			z.world.sfx_at("block", z.position, -3.0)
			return 0.0
		return amount
	return amount * STONE_TAKES if sleeps else amount


func interrupt(z: Zombie) -> void:
	if kind in ["lidkeeper", "sun_stone"] or phase in ["", "leap"]:
		return
	phase = ""
	z.mesenlla_warning = false
	_show(z, "")
	MistSeal.break_from(z.world, z.net_id)


func after(z: Zombie) -> void:
	if phase == "" and not sleeps and kind in ["sleeper", "reaper", "lampbearer", "roof_runner", "millstone"]:
		_show(z, "m_swipe" if z._attack_left > 0.0 else "", z.mesenlla_warning)


func on_death(z: Zombie) -> void:
	var war := z.world.astra_war as EndinsWar
	if war:
		if kind == "sun_stone":
			war.ward_broken(z)
		else:
			war.guard_broken(z)


# --- Each of them -------------------------------------------------------------------------------------------

func tick(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	if phase == "wake":
		left -= delta
		_still(z)
		if left <= 0.0:
			phase = ""
			_show(z, "")
		return true
	match kind:
		"sun_stone":
			_still(z)
			return true
		"sleeper": return _sleeper(z, target, dist, delta)
		"lampbearer": return _bearer(z, target, dist, delta)
		"reaper": return _reaper(z, target, dist, delta)
		"roof_runner": return _runner(z, target, dist, delta)
		"millstone": return _millstone(z, target, dist, delta)
		"lidkeeper": return _keeper(z, target, dist, delta)
	return false


func _sleeper(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 6.0, 0.6):
		return true
	if cooldown > 0.0 or dist > 3.4 or not _level(z, target):
		return false
	cooldown = BAR_EVERY * randf_range(0.8, 1.3)
	_tell(z, target.global_position, BAR_TELL, "m_slam")
	MistSeal.cast(z, _ground(z, z.position + (target.global_position - z.position).limit_length(2.0)), BAR_REACH, BAR_TELL + 0.12, z._damage * 1.4, 0.0, MistSeal.Style.QUAKE)
	return true


func _bearer(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if _busy(z, delta, 6.0, 0.5):
		return true
	if cooldown <= 0.0 and dist > 3.0:
		var who := _mark(z, DARK_FAR, 1.9)
		if who:
			cooldown = DARK_EVERY * randf_range(0.85, 1.25)
			_tell(z, who.global_position, DARK_TELL - 0.25, "m_throw")
			z.world.sfx_at("lamp_dark", z.position, 0.0)
			MistSeal.cast(z, _ground(z, who.global_position + who.velocity * Vector3(0.35, 0, 0.35)), DARK_REACH, DARK_TELL, z._damage, 0.0, MistSeal.Style.DUSK)
			return true
	if dist < LAMP_KEEP.x:
		var way := _back_way(z, z.position - target.global_position)
		if way != Vector3.ZERO:
			var was := z.position
			_step(z, z.position + way * 2.0, z._speed * 0.9, delta)
			_backed(z, was, z._speed * 0.9 * delta)
			_face(z, target.global_position, delta, 9.0)
			return true
	if dist < LAMP_KEEP.y and z._sees:
		_still(z)
		_face(z, target.global_position, delta, 5.0)
		return true
	return false


func _reaper(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 7.0)
			if left <= 0.0:
				phase = "whirl"
				left = WHIRL_TIME
				heading = (target.global_position - z.position) * Vector3(1, 0, 1)
				heading = heading.normalized()
				_cut.clear()
				_show(z, "m_charge", false)
				z.world.sfx_at("reaper_whirl", z.position, 2.0)
			return true
		"whirl":
			left -= delta
			var want := (target.global_position - z.position) * Vector3(1, 0, 1)
			heading = heading.slerp(want.normalized(), minf(1.0, delta * 1.3)) if want.length() > 0.3 and heading.dot(want.normalized()) > -0.95 else heading
			z.velocity = heading * WHIRL_SPEED * z._tick_every
			z.move_and_slide()
			z.velocity = heading * WHIRL_SPEED
			z.position.y = z.world.ground_at(z.position)
			for p: Target in z.world.players + z.world.allies:
				if p.dead or p.global_position.distance_to(z.position) > WHIRL_REACH or not _level(z, p, 1.8):
					continue
				if z.world.now - float(_cut.get(p.get_instance_id(), -9.0)) > WHIRL_AGAIN:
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
	if cooldown > 0.0 or dist > 9.0 or dist < 2.0 or not z._sees or not _level(z, target):
		return false
	cooldown = WHIRL_EVERY * randf_range(0.85, 1.25)
	phase = "tell"
	left = WHIRL_TELL
	_show(z, "m_swipe", true)
	z.world.sfx_at(z._voice(), z.position, 2.0)
	return true


func _runner(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 12.0)
			if left <= 0.0:
				phase = "leap"
				left = LEAP_TIME
				_rush_from = z.position
				_show(z, "m_lunge", false)
			return true
		"leap":
			left -= delta
			var k := clampf(1.0 - left / LEAP_TIME, 0.0, 1.0)
			z.position = _rush_from.lerp(_rush_to, k)
			z.position.y = maxf(z.world.ground_at(z.position), lerpf(_rush_from.y, _rush_to.y, k)) + sin(k * PI) * 2.1
			_still(z)
			if k >= 1.0:
				z.position.y = z.world.ground_at(z.position)
				phase = "after"
				left = 0.6
				_show(z, "", false)
			return true
	if _busy(z, delta):
		return true
	if z.position.y > z.world.ground_at(z.position) + 1.2: # up on a roof: it waits there for somebody to come by
		_still(z)
		_face(z, target.global_position, delta, 4.0)
		if cooldown <= 0.0 and dist < LEAP.y + 5.0:
			var near := target.global_position if dist < LEAP.y else z.position + (target.global_position - z.position).limit_length(LEAP.y)
			var cell := z.world.grid.nearest_free(z.world.grid.to_cell(near))
			_spring(z, _ground(z, z.world.grid.to_world(cell)))
		return true
	if cooldown > 0.0 or dist < LEAP.x or dist > LEAP.y or absf(target.global_position.y - z.position.y) > 4.4:
		return false
	var way := (target.global_position - z.position) * Vector3(1, 0, 1)
	var to := _ground(z, z.position + way.normalized() * (way.length() - 0.4))
	if not z.world.grid.is_free(z.world.grid.to_cell(to)) or not z.world.has_line_of_sight(z.position + Vector3.UP * 1.6, target.eye_position()):
		return false
	_spring(z, to)
	return true


func _spring(z: Zombie, to: Vector3) -> void:
	cooldown = LEAP_EVERY * randf_range(0.8, 1.3)
	_rush_to = to
	phase = "tell"
	left = LEAP_TELL
	aim = to
	_show(z, "m_slam", true)
	z.world.sfx_at(z._voice(), z.position, 0.0)
	MistSeal.cast(z, _rush_to, 1.7, left + LEAP_TIME, z._damage, 0.0, MistSeal.Style.LUNGE)


func _millstone(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	match phase:
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 10.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / PUSH_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("millstone_roll", z.position, 4.0)
			return true
		"charge":
			left -= delta
			var way := (_rush_to - _rush_from).normalized()
			var was := z.position
			z.velocity = way * PUSH_SPEED * z._tick_every
			z.move_and_slide()
			z.velocity = way * PUSH_SPEED
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0 or was.distance_to(z.position) < PUSH_SPEED * delta * 0.2:
				phase = "after"
				left = 1.2
				_still(z)
				_show(z, "", false)
				z.world.fx_dust(z.position + way * 1.6, 1.8)
			return true
	if _busy(z, delta, 4.0, 0.9):
		return true
	if cooldown <= 0.0 and dist > PUSH.x and dist < PUSH.y and _level(z, target, 1.6) and _line(z, target, PUSH_SPEED, PUSH_WIDE, PUSH_TELL, 4.0, 1.25):
		cooldown = PUSH_EVERY * randf_range(0.85, 1.2)
		phase = "lower"
		left = PUSH_TELL
		_show(z, "m_charge", true)
		z.world.sfx_at(z._voice(), z.position, 4.0)
		return true
	if cooldown_b <= 0.0 and dist < DROP_REACH + 1.0 and _level(z, target):
		cooldown_b = DROP_EVERY
		_tell(z, target.global_position, 1.1, "m_slam")
		MistSeal.cast(z, _ground(z, _ahead(z, 1.8)), DROP_REACH, 1.22, z._damage * 1.1, 0.0, MistSeal.Style.QUAKE)
		return true
	return false


## Marks the line it will take, past whoever it is at. False if something stands on it.
func _line(z: Zombie, target: Target, speed: float, wide: float, tell_: float, past: float, power: float) -> bool:
	var way := Vector3(target.global_position.x - z.position.x, 0, target.global_position.z - z.position.z)
	var far := way.length() + past
	if not z.world.grid.line_is_open(z.position, target.global_position):
		return false
	way = way.normalized()
	while far > 5.0 and not z.world.grid.line_is_open(z.position, z.position + way * far):
		far -= 1.0
	_rush_from = z.position
	_rush_to = z.position + way * far
	var yaw := atan2(way.x, way.z)
	var step := wide * 1.35
	var n := 0
	while n * step < far:
		var at := z.position + way * (1.0 + n * step)
		MistSeal.cast(z, _ground(z, at), wide, tell_ + (1.0 + n * step) / speed, z._damage * power, 0.0, MistSeal.Style.CHARGE, yaw)
		n += 1
	return true


# --- The Lidkeeper ------------------------------------------------------------------------------------------

## It goes round the tower with the dark, and strikes at whoever is in it. In its second act it wakes the statues of
## the square; in its third it shuts the great eyelid whole, and comes for you by the light of its own eye.
func _keeper(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var war := z.world.astra_war as EndinsWar
	for k in _c.size():
		_c[k] -= delta
	match phase:
		"enter":
			left -= delta
			_still(z)
			_face(z, target.global_position, delta, 2.0)
			if left <= 0.0:
				phase = ""
				_show(z, "", false)
			return true
		"change":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "", false)
			return true
		"lower":
			left -= delta
			_still(z)
			_face(z, _rush_to, delta, 14.0)
			if left <= 0.0:
				phase = "charge"
				left = _rush_from.distance_to(_rush_to) / DASH_SPEED + 0.05
				_show(z, "m_charge", false)
				z.world.sfx_at("lidkeeper_dash", z.position, 6.0)
			return true
		"charge":
			left -= delta
			var way := (_rush_to - _rush_from).normalized()
			var was := z.position
			z.velocity = way * DASH_SPEED * z._tick_every
			z.move_and_slide()
			z.velocity = way * DASH_SPEED
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0 or was.distance_to(z.position) < DASH_SPEED * delta * 0.2:
				_dashes -= 1
				phase = ""
				_still(z)
				_show(z, "", false)
				if _dashes <= 0:
					phase = "after"
					left = 1.6
					_show(z, "m_kneel")
			return true
	var part := z.hp / maxf(1.0, z.max_hp)
	var now_act := 2 if part < ACT_THREE else 1 if part < ACT_TWO else 0
	if now_act > act:
		act = now_act
		phase = "change"
		left = CHANGE_TIME
		MistSeal.break_from(z.world, z.net_id)
		_show(z, "m_roar", true)
		z.world.sfx_at("lidkeeper_voice", z.position, 9.0)
		_c[2] = 1.0
		_c[3] = 2.0
		if war:
			war.boss_act(act, z)
		return true
	if _busy(z, delta, 5.0, 0.7):
		return true
	if war and _dashes == 0 and war.day_soon(z.position): # it goes with the dark, whatever it was about
		_walk(z, war.dark_side(z.position, target.global_position), z._speed * 1.5, delta)
		return true
	if _dashes > 0:
		if _line(z, target, DASH_SPEED, 2.3, DASH_TELL, 6.0, 1.05):
			phase = "lower"
			left = DASH_TELL
			_show(z, "m_charge", true)
			return true
		_dashes = 0
	if act == 2 and _c[3] <= 0.0 and war:
		_c[3] = SHUT_EVERY
		war.blink(SHUT_TIME)
		_dashes = DASHES
		_tell(z, target.global_position, 1.0, "m_roar")
		return true
	if act >= 1 and _c[2] <= 0.0 and war:
		_c[2] = CALL_EVERY
		_tell(z, target.global_position, 1.3, "m_roar")
		z.world.sfx_at("lidkeeper_voice", z.position, 7.0)
		war.wake_square(1 + z.world.players.size() + act)
		return true
	if dist < SWEEP_FAR and cooldown_b <= 0.0 and _level(z, target, 4.0):
		cooldown_b = SWEEP_EVERY * (0.85 if act == 2 else 1.0)
		_tell(z, target.global_position, 0.95, "m_swipe")
		z.world.sfx_at(z._voice(), z.position, 3.0)
		MistSeal.cast(z, _ground(z, _ahead(z, 2.6)), SWEEP_REACH, 1.0, z._damage, 0.0, MistSeal.Style.SWEEP)
		return true
	if _c[1] <= 0.0 and dist < STAMP_REACH + 1.5:
		_c[1] = STAMP_EVERY
		_tell(z, target.global_position, 1.25, "m_slam")
		MistSeal.cast(z, _ground(z, z.position), STAMP_REACH, 1.35, z._damage * 1.15, 0.0, MistSeal.Style.QUAKE)
		return true
	if _c[0] <= 0.0 and dist > 5.0:
		_c[0] = PLATES_EVERY * (0.8 if act > 0 else 1.0)
		_tell(z, target.global_position, 0.9, "m_throw")
		z.world.sfx_at("lidkeeper_plates", z.position, 5.0)
		for p: Target in z.world.players:
			if p.dead or p.global_position.distance_to(z.position) > 40.0:
				continue
			for k in PLATES: # where you are, and all round where you would go
				var a := TAU * k / (PLATES - 1.0) + randf() * 0.5
				var at := p.global_position + (Vector3.ZERO if k == 0 else Vector3(sin(a), 0, cos(a)) * randf_range(3.4, 5.0))
				MistSeal.cast(z, _ground(z, at), PLATE_REACH, 1.35 + 0.22 * k, z._damage * 0.8, 0.0, MistSeal.Style.DUSK)
		return true
	# Where it is dark, and near whoever it is after.
	if war and dist > 6.0:
		var to := war.dark_side(z.position, target.global_position)
		if to.distance_to(z.position) > 1.5:
			_walk(z, to, z._speed * (1.25 if dist > 16.0 else 1.0), delta)
			return true
	return false
