class_name AlhoraMind
extends LandMind
## What those of Alhora do (docs/ALHORA.md), worked out on the host or alone:
##   sandbound      struck down, falls to a heap and gathers itself up once more, unless the heap is struck or its
##                  mask was shot off (absorb)
##   tile_scorpion  hunts under the sand, stands up beside its prey and strikes with the sting; goes under again
##   mirage         fights like any other, but is not seen where it is (AlhoraNight.tick); hurt, it slips aside
##   lamp_guard     walks its round; sees only what stands in the light of its lantern, and shouts for the rest
##   astrologer     keeps off; closes an hour round whoever it sees, and sends stars after it
##   hour_eater     charges in a line, bites, coughs up hours; it is in both times
##   last_queen     three acts, by AlhoraNight.act: the sword, the colossus, and both times at once

const KINDS := ["sandbound", "tile_scorpion", "mirage", "lamp_guard", "astrologer", "hour_eater", "last_queen"]
const HEAP_TIME := 5.0
const HEAP_KEEPS := 0.6 # of its health, when it gathers itself up
const MASK_HIGH := 1.28 # up its body: a blow over this is on the mask
const UNDER_SPEED := 1.35 # of a scorpion's pace, under the sand
const UNDER_KEEPS := 0.2 # of a blow, on one under the sand
const STING_NEAR := 3.2
const STING_RADIUS := 2.6
const STING_DELAY := 0.85
const OUT_TIME := 5.5
const SLIP_EVERY := 4.5
const SLIP_FAR := 4.2
const LAMP_AHEAD := 4.0
const LAMP_REACH := 4.6
const SHOUT_REACH := 24.0
const HOUR_EVERY := 6.4
const HOUR_RADIUS := 3.8
const HOUR_TELL := 1.35
const HOUR_SLOW := 4.0
const STAR_EVERY := 2.4
const KEEP_OFF := Vector2(9.0, 17.0)
const RUSH_EVERY := 7.0
const RUSH_TELL := 0.95
const RUSH_SPEED := 15.0
const RUSH_FAR := 17.0
const BITE_NEAR := 3.6
const COUGH_EVERY := 11.0
const ACT_TWO := 0.66
const ACT_THREE := 0.33
const CHANGE_TIME := 2.6
const CUT_FAR := 11.0
const CUT_WIDE := 1.7
const CUT_DELAY := 0.8
const CUT_SPEED := 26.0
const ECHO := 1.25 # seconds after a cut, the same one from the other time (act three)
const SHIELD_KEEPS := 0.5 # of a blow, while she has her shield
const CALL_EVERY := 24.0
const CALLS := 3
const FIST_RADIUS := 5.4
const TILE_RADIUS := 3.2
const DUNE_STEP := 2.6
const LEASH := 7.0 # out past the palace's walls, and she goes no further

var home := Vector3.ZERO
var gathered := false
var _line := Vector3.ZERO
var _to := Vector3.ZERO
var _cuts := 0
var _call_in := 9.0
var _ran := 0.0
var _struck_t := 0.0


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	match id:
		"tile_scorpion": phase = "under"
		"astrologer":
			cooldown = randf_range(1.0, 3.0)
			cooldown_b = randf_range(0.5, 2.0)
		"hour_eater":
			cooldown = 2.5
			cooldown_b = 6.0
		"last_queen":
			cooldown = 2.0
			cooldown_b = 5.0


func start(z: Zombie) -> void:
	home = z.position
	if kind == "tile_scorpion":
		_show(z, "m_sink")


func _night(z: Zombie) -> AlhoraNight:
	return z.world.land as AlhoraNight


## Before a blow lands: what it is worth, and whether it is the last. `at` is where it struck.
func absorb(z: Zombie, amount: float, at: Vector3) -> float:
	match kind:
		"sandbound":
			if phase == "heap":
				phase = "done" # struck while it lay there: that is the end of it
				gathered = true
				return maxf(amount, z.hp + 1.0)
			if amount >= z.hp and not gathered and at.y - z.position.y < MASK_HIGH * z._scale and amount < 5000.0:
				phase = "heap"
				left = HEAP_TIME
				_still(z)
				z._clear_goal()
				z._cancel_windup()
				z._current_anim = ""
				z._play("Heap", 1.0, 0.25)
				z.world.sfx_at("sand_fall", z.position, 0.0)
				return maxf(0.0, z.hp - 1.0)
		"tile_scorpion":
			if phase == "under":
				return amount * UNDER_KEEPS
		"last_queen":
			var night := _night(z)
			if night == null or amount > 90000.0:
				return amount
			if phase == "change":
				return 0.0
			if night.act == 1 and not night.done(AlhoraNight.Deed.CHEST):
				amount *= SHIELD_KEEPS
			var floor_at := z.max_hp * (ACT_TWO if night.act == 1 else ACT_THREE if night.act == 2 else 0.0)
			if night.act < 3 and z.hp - amount <= floor_at:
				return maxf(0.0, z.hp - floor_at)
	return amount


func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	match kind:
		"sandbound": return _sandbound(z, delta)
		"tile_scorpion": return _scorpion(z, target, dist, delta)
		"mirage":
			cooldown -= delta
			return false
		"lamp_guard": return _guard(z, delta)
		"astrologer": return _astrologer(z, target, to, dist, delta)
		"hour_eater": return _eater(z, target, dist, delta)
		"last_queen": return _queen(z, target, dist, delta)
	return false


# --- The city now -------------------------------------------------------------------------------------------

func _sandbound(z: Zombie, delta: float) -> bool:
	if phase != "heap":
		return false
	left -= delta
	_still(z)
	if left <= 0.0:
		phase = ""
		gathered = true
		z.hp = z.max_hp * HEAP_KEEPS
		z._current_anim = ""
		z._play("Idle", 1.0, 0.5)
		z.world.fx_dust(z.position, 1.3)
		z.world.sfx_at("sand_rise", z.position, 0.0)
		if Net.is_host():
			Net.sound_at("sand_rise", z.position, 0.0)
		return false
	return true


func _scorpion(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	cooldown -= delta
	match phase:
		"under":
			_ran -= delta
			if target == null or z.state != Zombie.State.CHASE:
				return false # (it roams under the sand as others do over it)
			if dist > STING_NEAR:
				_walk(z, target.global_position, z._speed * UNDER_SPEED, delta, 9.0)
				return true
			phase = "rise"
			left = 0.75
			_show(z, "m_rise")
			z.world.fx_dust(z.position, 1.5)
			z.world.sfx_at("scorpion_click", z.position, 3.0)
			return true
		"rise":
			left -= delta
			_still(z)
			if target:
				_face(z, target.global_position, delta, 9.0)
			if left <= 0.0:
				phase = ""
				_ran = OUT_TIME
				cooldown = 0.0
				_show(z, "")
			return true
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 6.0)
			if left <= 0.0:
				_show(z, z._current_anim, false)
				phase = "after"
				left = 0.7
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	_ran -= delta
	if target and cooldown <= 0.0 and dist < STING_NEAR + 1.4:
		cooldown = 2.5
		phase = "tell"
		left = STING_DELAY
		aim = target.global_position
		_show(z, "m_slam", true)
		z.world.sfx_at("scorpion_strike", z.position, 1.0)
		MistSeal.cast(z, _ground(z, target.global_position), STING_RADIUS, STING_DELAY + 0.1, z._damage, 0.0, MistSeal.Style.QUAKE)
		return true
	if _ran <= 0.0:
		phase = "under"
		_show(z, "m_sink")
		z.world.fx_dust(z.position, 1.5)
		return true
	return false


# --- The city then --------------------------------------------------------------------------------------------

## Where a guard's lantern lights the ground.
static func lit_by(z: Zombie) -> Vector3:
	return z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * LAMP_AHEAD


func _guard(z: Zombie, delta: float) -> bool:
	if z.state == Zombie.State.CHASE:
		z._sight = 22.0 # woken, it does not lose you so easily
		return false
	z._sight = float(z.def["sight"])
	_struck_t -= delta
	if _struck_t > 0.0:
		return false
	_struck_t = 0.12
	var spot := lit_by(z)
	for p: Target in z.world.players:
		if p.dead or p.is_unseen() or absf(p.global_position.y - z.position.y) > 3.0:
			continue
		if Vector2(p.global_position.x - spot.x, p.global_position.z - spot.z).length() < LAMP_REACH and z.world.has_line_of_sight(z.position + Vector3.UP * 1.6, p.eye_position()):
			_shout(z, p.global_position)
			break
	return false


func _shout(z: Zombie, at: Vector3) -> void:
	z.world.sfx_at("lampguard_alarm", z.position, 3.0)
	if Net.is_host():
		Net.sound_at("lampguard_alarm", z.position, 3.0)
	for other: Zombie in z.world.zombies:
		if other.is_alive() and other.type_id == "lamp_guard" and other.state != Zombie.State.CHASE and other.position.distance_to(z.position) < SHOUT_REACH:
			other._start_chase(at)
			z.world.fx_ring(other.position, 1.6, Color(1.0, 0.35, 0.2))


func _astrologer(z: Zombie, target: Target, _to_target: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	if phase == "tell":
		left -= delta
		_still(z)
		_face(z, aim, delta, 6.0)
		if left <= 0.0:
			phase = ""
			z.mesenlla_warning = false
		return true
	if target == null or z.state != Zombie.State.CHASE:
		return false
	var seen := z.world.has_line_of_sight(z.position + Vector3.UP * 1.7, target.eye_position())
	if seen and cooldown <= 0.0 and dist < KEEP_OFF.y + 5.0:
		cooldown = HOUR_EVERY * randf_range(0.85, 1.2)
		phase = "tell"
		left = 0.9
		aim = target.global_position
		z.mesenlla_warning = true
		z._current_anim = ""
		z._play("Raise", 1.1, 0.12)
		MistSeal.cast(z, _ground(z, target.global_position), HOUR_RADIUS, HOUR_TELL, z._damage, 0.0, MistSeal.Style.HOUR)
		return true
	if seen and cooldown_b <= 0.0 and dist < KEEP_OFF.y + 8.0:
		cooldown_b = STAR_EVERY * randf_range(0.85, 1.25)
		z._current_anim = ""
		z._play("Throw", 1.5, 0.1)
		var from := z.position + Vector3.UP * 2.1
		z.world.spawn_enemy_arrow(from, target.eye_position() + Vector3.DOWN * 0.4, z._damage * 0.8, 30.0, false, z.type_id)
		left = 0.4
		phase = "tell"
		aim = target.global_position
		return true
	if dist < KEEP_OFF.x and seen:
		var away := z.position + (z.position - target.global_position).normalized() * 6.0
		if z.world.grid.is_free(z.world.grid.to_cell(away)):
			_walk(z, away, z._speed, delta)
			z._play("Walking_A", 1.2)
			return true
	if dist < KEEP_OFF.y and seen:
		_still(z)
		_face(z, target.global_position, delta, 5.0)
		if z._current_anim in ["Walking_A", "Running_A"]:
			z._play("Idle", 1.0, 0.2)
		return true
	return false


# --- In both times ----------------------------------------------------------------------------------------------

func _eater(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	cooldown -= delta
	cooldown_b -= delta
	match phase:
		"rush_tell":
			left -= delta
			_still(z)
			_face(z, z.position + _line * 4.0, delta, 10.0)
			if left <= 0.0:
				phase = "rush"
				left = z.position.distance_to(_to) / RUSH_SPEED + 0.05
				_show(z, "m_charge", false)
			return true
		"rush":
			left -= delta
			var was := z.position
			z.velocity = _line * RUSH_SPEED * z._tick_every
			z.move_and_slide()
			z.velocity = _line * RUSH_SPEED
			z.position.y = z.world.ground_at(z.position)
			if left <= 0.0 or was.distance_to(z.position) < RUSH_SPEED * delta * 0.2:
				phase = "after"
				left = 1.1
				_still(z)
				_show(z, "", false)
				z.world.fx_dust(z.position + _line, 1.8)
			return true
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 7.0)
			if left <= 0.0:
				_show(z, z._current_anim, false)
				if z._current_anim == "m_swipe":
					z.world.sfx_at("hour_eater_bite", z.position, 2.0)
				phase = "after"
				left = 0.6
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if target == null:
		return false
	if dist < BITE_NEAR and _struck_t <= z.world.now:
		_struck_t = z.world.now + 2.2
		phase = "tell"
		left = 0.6
		aim = target.global_position
		_show(z, "m_swipe", true)
		MistSeal.cast(z, _ground(z, z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 2.3), 2.3, 0.65, z._damage, 0.0, MistSeal.Style.BITE)
		return true
	if cooldown <= 0.0 and dist > 5.0 and dist < 24.0:
		var way := target.global_position - z.position
		way.y = 0.0
		way = way.normalized()
		var far := 0.0
		while far < RUSH_FAR and z.world.grid.line_is_open(z.position, z.position + way * (far + 1.0)):
			far += 1.0
		if far > 5.0:
			cooldown = RUSH_EVERY * randf_range(0.85, 1.2)
			_line = way
			_to = z.position + way * far
			phase = "rush_tell"
			left = RUSH_TELL
			_show(z, "m_charge", true)
			z.world.sfx_at("hour_eater_voice", z.position, 4.0)
			for k in int(far / 2.4) + 1:
				MistSeal.cast(z, _ground(z, z.position + way * (2.4 * k + 1.2)), 1.75, RUSH_TELL + 2.4 * k / RUSH_SPEED, z._damage * 1.15, 0.0, MistSeal.Style.CHARGE, atan2(way.x, way.z))
			return true
	if cooldown_b <= 0.0 and dist > 6.0:
		cooldown_b = COUGH_EVERY * randf_range(0.85, 1.2)
		phase = "tell"
		left = 1.0
		aim = target.global_position
		_show(z, "m_throw", true)
		z.world.sfx_at("hour_eater_voice", z.position, 2.0)
		for k in 5:
			var a := TAU * k / 5.0 + randf()
			var at := target.global_position + (Vector3(sin(a), 0, cos(a)) * randf_range(3.0, 5.0) if k > 0 else Vector3.ZERO)
			MistSeal.cast(z, _ground(z, at), 2.0, 1.25 + k * 0.16, z._damage * 0.75, 0.0, MistSeal.Style.STARFALL)
		return true
	return false


# --- The Last Queen ------------------------------------------------------------------------------------------------

func _in_palace(p: Vector3, margin := LEASH) -> bool:
	return AlhoraLand.in_rect(AlhoraLand.HALL, p, margin)


## Whoever she fights: the nearest of them in her palace.
func _foe(z: Zombie) -> Target:
	var best: Target = null
	var near := INF
	for p: Target in z.world.players:
		if p.dead or p.is_unseen() or not _in_palace(p.global_position):
			continue
		var d := p.global_position.distance_to(z.position)
		if d < near:
			near = d
			best = p
	return best


## How somebody is moving, as far as this phone knows.
static func _pace(p: Target) -> Vector3:
	return (p as Player).velocity * Vector3(1, 0, 1) if p is Player else Vector3.ZERO


func _queen(z: Zombie, _target: Target, _dist: float, delta: float) -> bool:
	var night := _night(z)
	if night == null:
		return false
	cooldown -= delta
	cooldown_b -= delta
	_call_in -= delta
	match phase:
		"change":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
		"cut_tell":
			left -= delta
			_still(z)
			_face(z, z.position + _line * 4.0, delta, 14.0)
			if left <= 0.0:
				phase = "cut"
				left = z.position.distance_to(_to) / CUT_SPEED
				_show(z, "m_swipe", false)
				z.world.sfx_at("queen_dash", z.position, 3.0)
			return true
		"cut":
			left -= delta
			var next := z.position.move_toward(_to, CUT_SPEED * delta)
			z.position = Vector3(next.x, z.world.ground_at(next), next.z)
			_still(z)
			if left <= 0.0 or z.position.distance_to(_to) < 0.1:
				_cuts -= 1
				phase = "after"
				left = 0.28 if _cuts > 0 else 1.0
			return true
		"tell":
			left -= delta
			_still(z)
			_face(z, aim, delta, 5.0)
			if left <= 0.0:
				_show(z, z._current_anim, false)
				phase = "after"
				left = 0.75
			return true
		"call":
			left -= delta
			_still(z)
			if left <= 0.0:
				_raise(z)
				phase = "after"
				left = 0.5
			return true
		"after":
			left -= delta
			_still(z)
			if left <= 0.0:
				phase = ""
				_show(z, "")
				if _cuts > 0:
					var next := _foe(z)
					if next:
						_cut(z, next)
			return true
	# What an act has worn down to its end: the next.
	if night.act == 1 and z.hp <= z.max_hp * ACT_TWO + 1.0 or night.act == 2 and z.hp <= z.max_hp * ACT_THREE + 1.0:
		phase = "change"
		left = CHANGE_TIME
		_show(z, "m_roar", true)
		MistSeal.break_from(z.world, z.net_id)
		z.position = AlhoraLand.HALL_MID if night.act == 2 else z.position
		night.next_act()
		_cuts = 0
		_call_in = 12.0
		return true
	var foe := _foe(z)
	if foe == null: # nobody in her hall: she waits by her throne, and mends
		var seat := AlhoraLand.HALL_MID + Vector3(0, 0, -6.0)
		if z.position.distance_to(seat) > 1.0:
			_walk(z, seat, z._speed, delta)
		else:
			_still(z)
		var least := z.max_hp * (1.0 if night.act == 1 else ACT_TWO if night.act == 2 else ACT_THREE)
		z.hp = minf(least, z.hp + z.max_hp * 0.004 * delta)
		return true
	var dist := Vector2(foe.global_position.x - z.position.x, foe.global_position.z - z.position.z).length()
	if _call_in <= 0.0 and night.act < 3 and not night.done(AlhoraNight.Deed.CRYPTS):
		_call_in = CALL_EVERY
		phase = "call"
		left = 1.3
		_show(z, "m_roar", true)
		z.world.sfx_at("queen_voice", z.position, 4.0)
		return true
	return _colossus(z, foe, dist, delta) if night.act == 2 else _sword(z, foe, dist, delta, night.act == 3)


## By herself: her cuts, two or three in a row, each along its line; and close to, a blow all round.
func _sword(z: Zombie, foe: Target, dist: float, delta: float, both: bool) -> bool:
	if dist < 3.0 and _struck_t <= z.world.now:
		_struck_t = z.world.now + (2.6 if both else 3.2)
		phase = "tell"
		left = 0.7
		aim = foe.global_position
		_show(z, "m_swipe", true)
		MistSeal.cast(z, _ground(z, z.position), 3.6, 0.75, z._damage, 0.0, MistSeal.Style.STARFALL)
		return true
	if cooldown <= 0.0:
		cooldown = (4.0 if both else 5.2) * randf_range(0.85, 1.15)
		_cuts = 3 if both else 2
		_cut(z, foe)
		return true
	if cooldown_b <= 0.0 and dist > 5.0:
		cooldown_b = 8.5 if both else 10.0
		phase = "tell"
		left = 1.0
		aim = foe.global_position
		_show(z, "m_slam", true)
		z.world.sfx_at("queen_voice", z.position, 2.0)
		for p: Target in z.world.players:
			if not p.dead and _in_palace(p.global_position):
				for k in 4:
					var a := TAU * k / 4.0 + randf()
					MistSeal.cast(z, _ground(z, p.global_position + (Vector3(sin(a), 0, cos(a)) * 3.4 if k > 0 else Vector3.ZERO)), 2.1, 1.15 + k * 0.2, z._damage * 0.7, 0.0, MistSeal.Style.HOUR if k == 0 else MistSeal.Style.STARFALL)
		return true
	_walk(z, foe.global_position, z._speed, delta, 8.0)
	return true


func _cut(z: Zombie, foe: Target) -> void:
	var way := foe.global_position + _pace(foe) * 0.35 - z.position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.2 else Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	var far := CUT_FAR
	while far > 3.0 and not (_in_palace(z.position + way * far, 1.0) and z.world.grid.line_is_open(z.position, z.position + way * far)):
		far -= 1.0
	_line = way
	_to = z.position + way * far
	phase = "cut_tell"
	left = CUT_DELAY
	_show(z, "m_swipe", true)
	var night := _night(z)
	for k in int(far / 2.2) + 1:
		var at := _ground(z, z.position + way * (2.2 * k + 0.8))
		var when := CUT_DELAY + 2.2 * k / CUT_SPEED
		MistSeal.cast(z, at, CUT_WIDE, when, z._damage * 1.1, 0.0, MistSeal.Style.CUT, atan2(way.x, way.z))
		if night.act == 3: # and the same cut, from the other time
			MistSeal.cast(z, at, CUT_WIDE, when + ECHO, z._damage * 0.8, 0.0, MistSeal.Style.CUT, atan2(-way.x, -way.z))


## As the sand has made her: fists that shake the hall, walls thrown, dunes that run along the floor.
func _colossus(z: Zombie, foe: Target, dist: float, delta: float) -> bool:
	if dist < 6.5 and _struck_t <= z.world.now:
		_struck_t = z.world.now + 3.6
		phase = "tell"
		left = 1.05
		aim = foe.global_position
		_show(z, "m_slam", true)
		z.world.sfx_at("queen_slam", z.position, 3.0)
		MistSeal.cast(z, _ground(z, z.position + (foe.global_position - z.position).normalized() * minf(dist, 3.6)), FIST_RADIUS, 1.15, z._damage * 1.35, 0.0, MistSeal.Style.QUAKE)
		return true
	if cooldown <= 0.0:
		cooldown = 5.0 * randf_range(0.85, 1.15)
		phase = "tell"
		left = 1.1
		aim = foe.global_position
		_show(z, "m_throw", true)
		for p: Target in z.world.players:
			if not p.dead and _in_palace(p.global_position):
				for k in 3:
					MistSeal.cast(z, _ground(z, p.global_position + _pace(p) * (0.5 * k)), TILE_RADIUS, 1.35 + k * 0.4, z._damage, 0.0, MistSeal.Style.BOULDER)
		return true
	if cooldown_b <= 0.0:
		cooldown_b = 9.0
		phase = "tell"
		left = 1.0
		aim = foe.global_position
		_show(z, "m_swipe", true)
		z.world.sfx_at("queen_rise", z.position, 2.0)
		var base := atan2(foe.global_position.x - z.position.x, foe.global_position.z - z.position.z)
		for ray in 3:
			var way := Vector3(sin(base + (ray - 1) * 0.5), 0, cos(base + (ray - 1) * 0.5))
			for k in 6:
				var at := z.position + way * (3.0 + k * DUNE_STEP)
				if _in_palace(at, 1.0):
					MistSeal.cast(z, _ground(z, at), 1.7, 1.0 + k * 0.2, z._damage * 0.9, 0.0, MistSeal.Style.WARDWAVE, atan2(way.x, way.z))
		return true
	_walk(z, foe.global_position, z._speed * 0.62, delta, 3.0)
	return true


## Her guard, up out of the crypts: of whichever time it is.
func _raise(z: Zombie) -> void:
	var night := _night(z)
	for n in CALLS + (z.world.players.size() - 1) / 2:
		var a := TAU * n / CALLS + randf()
		var at := AlhoraLand.HALL_MID + Vector3(sin(a), 0, cos(a)) * 13.0
		if z.world.grid.is_free(z.world.grid.to_cell(at)):
			z.world.spawn_zombie("sandbound" if night.act == 2 else "lamp_guard", _ground(z, at))
			var made: Zombie = z.world.zombies.back()
			var foe := _foe(z)
			if foe:
				made._start_chase(foe.global_position)
			z.world.fx_dust(at, 1.4)


# --- When it is struck ------------------------------------------------------------------------------------------------

func on_hurt(z: Zombie) -> void:
	match kind:
		"mirage":
			if cooldown <= 0.0 and z.hp > 0.0:
				cooldown = SLIP_EVERY
				for n in 8:
					var a := randf() * TAU
					var at := z.position + Vector3(sin(a), 0, cos(a)) * SLIP_FAR
					if z.world.grid.is_free(z.world.grid.to_cell(at)) and z.world.grid.line_is_open(z.position, at):
						z.world.fx_dust(z.position, 0.9)
						z.world.sfx_at("mirage_split", z.position, 0.0)
						z.position = _ground(z, at)
						z._clear_goal()
						break
		"lamp_guard":
			if z.state != Zombie.State.CHASE:
				var p := z.world.nearest_player(z.position)
				if p:
					_shout(z, p.global_position)


func interrupt(z: Zombie) -> void:
	if kind == "last_queen":
		return
	if phase in ["tell", "rush_tell"]:
		phase = ""
		_show(z, "")
		MistSeal.break_from(z.world, z.net_id)


func on_death(z: Zombie) -> void:
	if kind == "sandbound":
		z.world.fx_dust(z.position, 1.1)
	phase = ""
