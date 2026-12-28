class_name SelvaWildMind
extends VaelMind
## The creatures that roam Selvaria's night on their own (DEC-024), worked out on the host (or alone):
##   Trophy Thrall: hunters Venadora took as trophies, their heads a deer's skull nailed to a trophy board.
##     They come in bands (Director._thrall_band) and fight as any of the dead do, but one that sees you
##     from further than BUGLE_NEAR throws its head back and bugles (BUGLE_TELL, body pose "Bugle"):
##     every other Thrall within BUGLE_REACH comes running to the spot where it saw you. A blow in its
##     tell chokes the call. A Thrall bugles at most every BUGLE_EVERY, and none bugles within
##     BUGLE_HUSH of another's call nearby (they answer; they do not all call).
##   Bristle Sow and her Tusklings: a family (Director._sow_family), LITTER piglets at her heels. The
##     piglets wander within LEASH of her and root up thickets (ROOT_TIME): torn, a thicket hides nobody
##     for TORN_TIME (SelvaHunt.tear), and the family moves on to the next. A piglet nips (NIP_TELL) at
##     whoever corners it. The sow grazes; whoever comes within SOW_WARN of her family is warned off
##     (she bristles and paws, SOW_WARN_TIME), and charged if still within SOW_CLOSE after it. Whoever
##     hurts one of her litter, or her, she charges along a marked line (SOW_TELL; MistSeal.Style.TUSK
##     tosses whoever is in it), again and again for RAGE_TIME, and for good once her litter is gone.
##     A trunk in her line stops her, dazed (SOW_DAZE).
##   Bloodtick: set on tree trunks (Director.set_ticks), TICK_HIGH up, head down. Whoever comes within
##     QUEST_REACH sets it questing, forelegs waving; whoever passes within DROP_REACH under it has it drop
##     on them (DROP_TIME): caught, it clings to their back (Player.latch_tick), drinking DRAIN a second,
##     and every SCENT_EVERY the dead within SCENT_REACH come to where they are; no thicket hides them.
##     A friend's blow kills it; the lit lodge's fire burns it off. Gorged after GORGED_AFTER, it lets go.
##     Missed, or let go, it crawls after whoever is near and climbs back on (CLIMB_TELL).
##   White Hart: Venadora's sacred stag, one a night at most. It never harms anyone. It grazes; whoever it
##     sees within HART_ALERT (less in a thicket) startles it (HART_STARTLE), and it bolts away from
##     everyone near (HART_RUN) until nobody is within HART_SAFE; struck, it bolts at once. Killed, it leaves
##     its heart (PowerDefs.HART, a relic) where it fell, and whoever killed it is made the hunt's quarry
##     at once and marked by it (Player.hunted_by_horn, HART_MARK).
##   Hound of Venadora: packs of PACK (Director._hound_pack), the first its leader. The first of a pack to
##     see you from further than HOUND_CLOSE bays (BAY_TELL, "m_howl"), and every hound of its pack, and
##     any within BAY_REACH, comes running. A hound within HOUND_NOSE finds you by scent: a thicket does
##     not hide you from it (Zombie._can_see). Close, they circle you at CIRCLE_RANGE, each at its own
##     side, and lunge in turns: one at a time, each at most every LEAP_EVERY, it crouches (LEAP_TELL,
##     "m_rear"), a ring marked where you stand (MistSeal.Style.LUNGE), and leaps there (LEAP_TIME).
##   Night Owl: flies as the eagles do, circling, screeching and stooping (Zombie._fly), but first, when it
##     sees you and the hunt does not already, it hangs in the air and hoots (HOOT_TELL): you are revealed
##     to the hunt for OWL_REVEAL (Player.hunted_by_horn), wherever you hide. It hoots at most every
##     HOOT_EVERY.

const WILD := ["trophy_thrall", "bristle_sow", "tuskling", "bloodtick", "white_hart", "venadora_hound", "night_owl"]
const PACK := 3
const HOUND_MOST := 9 # hounds on the island at once
const HOUND_CLOSE := 7.0
const BAY_TELL := 1.0
const BAY_REACH := 40.0
const BAY_HUSH := 10.0
const HOUND_NOSE := 16.0 # (where a thicket would hide you from the dead at about half this)
const CIRCLE_RANGE := 4.5
const CIRCLE_NEAR := 9.0 # within this of whoever it hunts, a hound circles rather than runs straight in
const LEAP_EVERY := 3.0
const LEAP_TELL := 0.55
const LEAP_TIME := 0.35
const LEAP_REACH := 7.0
const LEAP_RADIUS := 1.3
const LEAP_SLOW := 1.0 # seconds a bite slows you
const FIRE_KEEP := SelvaHunt.LODGE_REACH + 3.0 # how near a kindled lodge's hearth a hound comes
const HOOT_TELL := 0.9
const HOOT_EVERY := 14.0
const OWL_REVEAL := 6.0
const BUGLE_TELL := 1.1
const BUGLE_REACH := 45.0
const BUGLE_NEAR := 6.0
const BUGLE_EVERY := 20.0
const BUGLE_HUSH := 8.0
const BAND := Vector2i(2, 3) # how many Thralls come together
const BAND_SPREAD := 3.0

const LITTER := Vector2i(3, 4)
const LEASH := 7.0 # how far a piglet strays from its mother
const PIGLET_WALK := 2.2
const ROOT_FIND := 14.0 # how far from its mother a piglet goes to root up a thicket
const ROOT_TIME := 4.0
const ROOT_EVERY := 20.0
const TORN_TIME := 45.0
const NIP_REACH := 1.6
const NIP_TELL := 0.35
const NIP_EVERY := 1.4
const SOW_WALK := 1.3
const SOW_WARN := 7.0
const SOW_WARN_TIME := 2.0
const SOW_CLOSE := 5.0
const SOW_TELL := 0.9
const SOW_REACH := 18.0
const SOW_PAST := 4.0
const SOW_STEP := 2.0
const SOW_WIDTH := 1.3
const SOW_SPEED := 11.0
const SOW_POWER := 1.2 # of her damage
const SOW_TOSS := 14.0 # how hard she throws you along her line (MistSeal)
const SOW_DAZE := 2.5
const SOW_CHARGE_EVERY := 3.0
const RAGE_TIME := 20.0
const SOW_MOST := 2 # families out at once
const TICK_HIGH := 2.1
const TICK_OUT := 0.4 # from a trunk's middle out to its bark, where its girth is not known
const QUEST_REACH := 6.0
const DROP_REACH := 1.5
const DROP_TIME := 0.45
const LATCH_REACH := 1.4
const DRAIN := 1.5 # health a second
const SCENT_EVERY := 4.0
const SCENT_REACH := 32.0
const TICK_CRAWL := 1.1
const CLIMB_TELL := 0.5
const GORGED_AFTER := 45.0
const TICK_SITES := 12
const TICK_REGROW := 90.0
const TICK_UNSEEN := 30.0
const HART_ALERT := 20.0
const HART_SAFE := 36.0
const HART_STARTLE := 0.7
const HART_RUN := 9.5
const HART_WALK := 1.0
const HART_MARK := 30.0

var _bugled_at := -99.0 # (world.now when this one last called)
var _seen := Vector3.INF # where it saw whoever it is calling the others to
var mother: Zombie # (a piglet's)
var litter: Array[Zombie] = [] # (the sow's)
var rage_at: Target # whoever the sow is charging, while she rages
var rage_left := 0.0
var _goal := Vector3.INF # where it is walking to
var _rooting := -1 # the thicket a piglet is rooting up
var _charge_to := Vector3.ZERO
var _charge_from := Vector3.ZERO
var _charge_tree := false
var _route := PackedVector3Array() # (_walk's way round the trees)
var _route_i := 0
var _route_to := Vector3.INF
var _stuck_for := 0.0
var perch := Vector3.INF # (a Bloodtick's place on its trunk)
var held: Target # whoever a Bloodtick clings to
var _drank := 0.0
var _scent := 0.0
var leader: Zombie # (a hound's pack leader; none for the leader itself)
var _bayed_at := -99.0
var _side := 0.0 # (where round whoever it hunts a hound keeps)
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
const STUCK_AFTER := 3.0


static func handles(id: String) -> bool:
	return id in WILD


func _init(id: String) -> void:
	super(id)
	cooldown = randf_range(2.0, 6.0) # (a fresh band does not all bugle at once)
	if id == "bristle_sow":
		phase = "graze" # (they think every frame: a family keeps to itself until it is crossed)
	elif id == "tuskling":
		phase = "follow"
		cooldown_b = randf_range(2.0, ROOT_EVERY * 0.5)
	elif id == "bloodtick":
		phase = "ground" # (until Director.set_ticks puts it on a trunk)
	elif id == "white_hart":
		phase = "graze"
	elif id == "venadora_hound":
		cooldown = randf_range(0.5, LEAP_EVERY)
	elif id == "night_owl":
		cooldown_b = randf_range(2.0, 5.0)


func tick(z: Zombie, target: Target, to: Vector3, dist: float, delta: float) -> bool:
	cooldown -= delta
	match kind:
		"trophy_thrall": return _thrall(z, target, to, dist, delta)
		"bristle_sow": return _sow(z, delta)
		"tuskling": return _piglet(z, delta)
		"bloodtick": return _tick(z, delta)
		"white_hart": return _hart(z, delta)
		"venadora_hound": return _hound(z, target, dist, delta)
		"night_owl": return _night_owl(z, target, delta)
	return false


func _thrall(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	if phase == "bugle":
		left -= delta
		z.velocity = Vector3.ZERO
		_face(z, _seen, delta, 4.0)
		if left <= 0.0:
			_bugle(z)
		return true
	if target == null or target.dead or z._stun > 0.0 or not z._sees:
		return false
	if cooldown <= 0.0 and dist > BUGLE_NEAR and not hushed(z):
		_raise(z, target)
		return true
	return false # (it fights as any of the dead do)


# --- Hounds of Venadora ---------------------------------------------------------------------------------

func _hound(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	if z._stun > 0.0 and phase in ["bay", "crouch"]:
		phase = "" # (struck off its feet: no bay, no leap)
		_show(z, "")
		return false
	match phase:
		"bay":
			left -= delta
			z.velocity = Vector3.ZERO
			_face(z, _seen, delta, 4.0)
			if left <= 0.0:
				_bay(z)
			return true
		"crouch":
			left -= delta
			z.velocity = Vector3.ZERO
			_face(z, _leap_to, delta, 12.0)
			if left <= 0.0:
				phase = "leap"
				left = LEAP_TIME
				_leap_from = z.position
				_show(z, "m_lunge", true)
			return true
		"leap":
			left -= delta
			var t := clampf(1.0 - left / LEAP_TIME, 0.0, 1.0)
			var at := _leap_from.lerp(_leap_to, t)
			z.position = Vector3(at.x, z.world.ground_at(at) + sin(t * PI) * 0.7, at.z)
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				z.position.y = z.world.ground_at(z.position)
				phase = "worry"
				left = 0.5
				_show(z, "m_bite")
			return true
		"worry":
			left -= delta
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				phase = ""
				_show(z, "")
			return true
	if target == null or target.dead or z._stun > 0.0 or not z._sees:
		return false
	# The first of its pack to see you from afar bays them all in.
	if dist > HOUND_CLOSE and z.world.now - _pack_bayed(z) > BAY_HUSH:
		phase = "bay"
		left = BAY_TELL
		_bayed_at = z.world.now
		_seen = target.global_position
		z.velocity = Vector3.ZERO
		_show(z, "m_howl")
		z.world.sfx_at("vhound_bay", z.position, 6.0)
		return true
	# A kindled lodge's fire: it will not come in, but waits at the edge of its light (DEC-027).
	var hunt := z.world.selva_hunt
	if hunt and hunt.in_lodge(target.global_position):
		var hearth: Vector3 = hunt.lit_lodge()["at"]
		var off := Vector3(z.position.x - hearth.x, 0, z.position.z - hearth.z)
		var edge := hearth + (off.normalized() if off.length() > 0.1 else Vector3.FORWARD) * FIRE_KEEP
		_walk(z, edge, z._speed * 0.6, delta, 0.8)
		_face(z, target.global_position, delta, 6.0)
		return true
	if dist > CIRCLE_NEAR:
		return false # (it runs in as any of the dead do)
	# Its turn: crouch, the ground marked where you stand, and leap there.
	if cooldown <= 0.0 and dist > 1.6 and dist < LEAP_REACH and not _pack_leaping(z) and z.world.has_line_of_sight(z.centre(), target.eye_position()):
		cooldown = LEAP_EVERY * randf_range(0.9, 1.2)
		phase = "crouch"
		left = LEAP_TELL
		var spot := target.global_position
		var short := Vector3(spot.x - z.position.x, 0, spot.z - z.position.z)
		var land := spot - short.normalized() * 0.8 # (it lands at you, not inside you)
		_leap_to = Vector3(land.x, z.world.ground_at(land), land.z)
		_show(z, "m_rear", true)
		z.world.sfx_at("vhound_snarl", z.position, 2.0)
		MistSeal.cast(z, _ground(z, spot), LEAP_RADIUS, LEAP_TELL + LEAP_TIME, z._damage, 0.0, MistSeal.Style.LUNGE)
		return true
	# Waiting its turn: round whoever it hunts, at its own side of them.
	if _side == 0.0:
		_side = randf_range(-PI, PI)
	_side += delta * 0.35
	var beside := target.global_position + Vector3(cos(_side), 0, sin(_side)) * CIRCLE_RANGE
	_walk(z, beside, z._speed * 0.8, delta, 0.6)
	_face(z, target.global_position, delta, 6.0)
	if stuck():
		_side += PI * 0.5
	return true


## The last time any hound of its pack bayed.
func _pack_bayed(z: Zombie) -> float:
	var last := _bayed_at
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "venadora_hound" and o.is_alive() and o.mesenlla_mind is SelvaWildMind:
			var m := o.mesenlla_mind as SelvaWildMind
			if _same_pack(z, o) or o.position.distance_to(z.position) < 15.0:
				last = maxf(last, m._bayed_at)
	return last


## Whether another hound of its pack is crouched or in the air: they go in turns.
func _pack_leaping(z: Zombie) -> bool:
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "venadora_hound" and o.is_alive() and o.mesenlla_mind is SelvaWildMind:
			if (o.mesenlla_mind as SelvaWildMind).phase in ["crouch", "leap"] and (_same_pack(z, o) or o.position.distance_to(z.position) < 12.0):
				return true
	return false


func _same_pack(a: Zombie, b: Zombie) -> bool:
	var la: Zombie = (a.mesenlla_mind as SelvaWildMind).leader if a.mesenlla_mind is SelvaWildMind else null
	var lb: Zombie = (b.mesenlla_mind as SelvaWildMind).leader if b.mesenlla_mind is SelvaWildMind else null
	return (la if _alive(la) else a) == (lb if _alive(lb) else b) or la == b or lb == a


## The bay: its pack, and any hound within BAY_REACH, come running to where it saw you.
func _bay(z: Zombie) -> void:
	phase = ""
	_show(z, "")
	for o: Zombie in z.world.zombies:
		if o.type_id == "venadora_hound" and o.is_alive() and (_same_pack(z, o) or o.position.distance_to(z.position) < BAY_REACH):
			o._start_chase(_seen)


# --- Night Owls ---------------------------------------------------------------------------------------

func _night_owl(z: Zombie, target: Target, delta: float) -> bool:
	cooldown_b -= delta
	if phase == "hoot":
		left -= delta
		z.velocity = Vector3.ZERO
		if target:
			_face(z, target.global_position, delta, 6.0)
		if left <= 0.0:
			phase = ""
			_show(z, "")
			if target and not target.dead and z._sees:
				_reveal(z, target)
		return true
	if target == null or target.dead or not z._sees or cooldown_b > 0.0 or z._dive > 0.0 or z._windup > 0.0:
		return false
	if target is Player and (target as Player).hunted_left > 0.0:
		return false
	cooldown_b = HOOT_EVERY * randf_range(0.9, 1.2)
	phase = "hoot"
	left = HOOT_TELL
	_show(z, "m_howl")
	z.world.sfx_at("nightowl_hoot", z.position, 6.0)
	return true


## What an owl sees, the hunt sees: whoever it hooted at is revealed for OWL_REVEAL, on their own phone.
func _reveal(z: Zombie, target: Target) -> void:
	var peer := z.world.peer_of(target)
	if not Net.active() or peer == Net.my_id():
		if z.world.player and not z.world.player.dead:
			z.world.player.hunted_by_horn(OWL_REVEAL)
	else:
		Net.selva_marked(peer, OWL_REVEAL) # (on its own phone, or the host's bot here: LL-042)


## Whether another Thrall nearby has just called: then this one answers by coming, and does not call.
static func hushed(z: Zombie) -> bool:
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "trophy_thrall" and o.is_alive() and o.mesenlla_mind is SelvaWildMind:
			var m := o.mesenlla_mind as SelvaWildMind
			if (m.phase == "bugle" or z.world.now - m._bugled_at < BUGLE_HUSH) and o.position.distance_to(z.position) < BUGLE_REACH:
				return true
	return false


## Its head thrown back to call: the tell, in which a blow chokes the call (on_hurt).
func _raise(z: Zombie, target: Target) -> void:
	phase = "bugle"
	left = BUGLE_TELL
	cooldown = BUGLE_EVERY + randf() * 4.0
	_seen = target.global_position
	z.velocity = Vector3.ZERO
	_pose(z, "Bugle", 1.0)
	z.world.sfx_at("thrall_inhale", z.position, 0.0)


## The call: every other Thrall within reach comes running to where it saw you.
func _bugle(z: Zombie) -> void:
	phase = ""
	_bugled_at = z.world.now
	z._current_anim = ""
	z.world.sfx_at("thrall_bugle", z.position, 4.0)
	for o: Zombie in z.world.zombies:
		if o != z and o.type_id == "trophy_thrall" and o.is_alive() and o.position.distance_to(z.position) < BUGLE_REACH:
			o._start_chase(_seen)
	z._start_chase(_seen)


func on_death(z: Zombie) -> void:
	if kind == "trophy_thrall":
		z.world.fx_gore(z.centre(), SelvaGear.MOSS) # moss torn from it as it falls
		_leave_trophy(z)
	elif kind == "tuskling" and _alive(mother):
		var mm := mother.mesenlla_mind as SelvaWildMind
		mm.litter.erase(z)
		var by := _hitter(z)
		if by:
			mm.enrage(mother, by)
		if mm.litter.is_empty():
			mm.rage_left = INF # her litter gone: she will not stop
	elif kind == "bristle_sow":
		for p: Zombie in litter:
			if _alive(p):
				(p.mesenlla_mind as SelvaWildMind).mother = null
	elif kind == "bloodtick":
		_let_go(z)
	elif kind == "white_hart":
		_hart_slain(z)


func on_hurt(z: Zombie) -> void:
	if phase == "bugle":
		_choke(z)
	elif kind == "bristle_sow":
		var by := _hitter(z)
		if by:
			enrage(z, by)
	elif kind == "white_hart":
		if phase != "bolt":
			_bolt(z)
	elif kind == "tuskling":
		var by := _hitter(z)
		if by and _alive(mother):
			(mother.mesenlla_mind as SelvaWildMind).enrage(mother, by)


func interrupt(z: Zombie) -> void:
	if phase == "bugle":
		_choke(z)
	elif kind == "bristle_sow" and phase in ["lower", "warn"]:
		phase = "graze" if rage_left <= 0.0 else "rage"
		left = 0.6
		_show(z, "m_stag")
		z.mesenlla_warning = false


## Struck in its tell: the call dies in its throat, and it does not try again for a while.
func _choke(z: Zombie) -> void:
	phase = ""
	z._current_anim = ""
	z.world.sfx_at("thrall_hurt", z.position, 2.0)
	cooldown = BUGLE_EVERY * 0.5



# --- The Bristle Sow and her Tusklings ---------------------------------------------------------------

static func _alive(z: Zombie) -> bool:
	return z != null and is_instance_valid(z) and z.is_alive()


## Whoever's blow it was (Zombie.last_hitter), as a body on this phone.
func _hitter(z: Zombie) -> Target:
	var by := z.last_hitter if Net.active() else Net.my_id()
	for p: Target in z.world.players:
		if not p.dead and z.world.peer_of(p) == by:
			return p
	return null


## Walk (or run) towards `at` along the path grid, round the trees; true once there. One that makes no
## headway for STUCK_AFTER gives up (`stuck`).
func _walk(z: Zombie, at: Vector3, speed: float, delta: float, near := 0.8) -> bool:
	var to := Vector3(at.x - z.position.x, 0, at.z - z.position.z)
	if to.length() <= near:
		z.velocity = Vector3.ZERO
		_stuck_for = 0.0
		return true
	if _route_to.distance_to(at) > 0.5:
		_route_to = at
		_route = PackedVector3Array()
		_route_i = 0
		z.world.grid.ask(z.world.footing(z.position), at, true, func(way: PackedVector3Array) -> void:
			if _route_to == at:
				_route = way
				_route_i = 0)
	var next := at
	while _route_i < _route.size() and Vector2(_route[_route_i].x - z.position.x, _route[_route_i].z - z.position.z).length() < 0.7:
		_route_i += 1
	if _route_i < _route.size():
		next = _route[_route_i]
	var step := Vector3(next.x - z.position.x, 0, next.z - z.position.z)
	if step.length() < 0.05:
		step = to
	var before := z.position
	var going := step.normalized() * speed * (0.5 if z._slow > 0.0 else 1.0)
	# move_and_slide takes one physics step; far off, a creature thinks less often and takes longer strides
	# (as Zombie._move does).
	z.velocity = going * float(maxi(1, z._tick_every))
	z.move_and_slide()
	z.velocity = going
	z.position.y = z.world.ground_at(z.position)
	_face(z, z.position + going, delta, 6.0)
	_stuck_for = _stuck_for + delta if before.distance_to(z.position) < speed * delta * 0.25 else 0.0
	return false


## Whether it has made no headway for a while (and so gives up on where it was going).
func stuck() -> bool:
	if _stuck_for < STUCK_AFTER:
		return false
	_stuck_for = 0.0
	_route_to = Vector3.INF
	return true


## The sow turns on whoever hurt her or hers.
func enrage(z: Zombie, at: Target) -> void:
	if not _alive(z):
		return
	var first := rage_left <= 0.0
	rage_at = at
	rage_left = maxf(rage_left, RAGE_TIME)
	if phase in ["graze", "warn"]:
		phase = "rage"
		cooldown = 0.3 if first else cooldown
	if first:
		z.world.sfx_at("sow_warn", z.position, 6.0)


func _sow(z: Zombie, delta: float) -> bool:
	litter = litter.filter(func(p: Zombie) -> bool: return _alive(p))
	rage_left -= delta
	match phase:
		"lower":
			left -= delta
			z.velocity = Vector3.ZERO
			_face(z, _charge_to, delta, 8.0)
			if left <= 0.0:
				phase = "charge"
				_show(z, "m_charge")
				z.world.sfx_at("sow_charge", z.position, 6.0)
			return true
		"charge":
			return _sow_charging(z, delta)
		"dazed", "after":
			left -= delta
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				phase = "rage" if rage_left > 0.0 else "graze"
				_show(z, "")
			return true
		"warn":
			left -= delta
			z.velocity = Vector3.ZERO
			var near := _nearest(z, SOW_WARN)
			if near:
				_face(z, near.global_position, delta, 4.0)
			if left <= 0.0:
				near = _nearest(z, SOW_CLOSE)
				if near:
					enrage(z, near) # you were warned
					_lower(z, near)
				else:
					phase = "graze"
					cooldown = 3.0
					_show(z, "")
			return true
		"rage":
			if rage_left <= 0.0 or rage_at == null or not is_instance_valid(rage_at) or rage_at.dead:
				rage_at = null
				rage_left = 0.0
				phase = "graze"
				_show(z, "")
				return true
			var to := rage_at.global_position - z.position
			var flat := Vector2(to.x, to.z).length()
			if cooldown <= 0.0 and flat < SOW_REACH - SOW_PAST and z._stun <= 0.0:
				_lower(z, rage_at)
				return true
			_show(z, "")
			_walk(z, rage_at.global_position, z._speed, delta, SOW_REACH * 0.5)
			return true
	# Grazing: she follows her litter, slowly, snout in the leaves; whoever comes near is warned off.
	var near := _nearest(z, SOW_WARN)
	if near and cooldown <= 0.0 and z._stun <= 0.0:
		phase = "warn"
		left = SOW_WARN_TIME
		_show(z, "m_paw")
		z.world.sfx_at("sow_warn", z.position, 4.0)
		return true
	var centre := z.position
	if not litter.is_empty():
		centre = Vector3.ZERO
		for p: Zombie in litter:
			centre += p.position
		centre /= litter.size()
	elif _goal == Vector3.INF or z.position.distance_to(_goal) < 1.0 or stuck():
		_goal = _wander(z, z.position, 10.0)
		centre = _goal
	else:
		centre = _goal
	if Vector2(centre.x - z.position.x, centre.z - z.position.z).length() > 3.0:
		_walk(z, centre, SOW_WALK, delta, 3.0)
	else:
		z.velocity = Vector3.ZERO
	return true


## The nearest living player within `reach` of her, or of any of her litter.
func _nearest(z: Zombie, reach: float) -> Target:
	var best: Target = null
	var best_d := INF
	for p: Target in z.world.players:
		if p.dead:
			continue
		var d := p.global_position.distance_to(z.position)
		for pig: Zombie in litter:
			d = minf(d, p.global_position.distance_to(pig.position))
		if d < reach and d < best_d:
			best = p
			best_d = d
	return best


## Head down, bristles up: her line marked from her, past whoever she means to run down; it ends at a
## trunk if one stands in it (VenaMind.tree_in_way).
func _lower(z: Zombie, at: Target) -> void:
	phase = "lower"
	left = SOW_TELL
	cooldown = SOW_CHARGE_EVERY + SOW_TELL
	var line := at.global_position - z.position
	line.y = 0.0
	var reach := minf(SOW_REACH, line.length() + SOW_PAST)
	line = line.normalized() if line.length() > 0.1 else Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	_charge_from = z.position
	var tree := VenaMind.tree_in_way(z.world, z.position, line, reach)
	_charge_tree = tree >= 0.0
	if _charge_tree:
		reach = tree
	_charge_to = z.position + line * reach
	_show(z, "m_paw", true)
	z.world.sfx_at("sow_warn", z.position, 6.0)
	var yaw := atan2(line.x, line.z)
	var rings := maxi(1, int(reach / SOW_STEP))
	for k in rings:
		var along := 1.2 + k * SOW_STEP
		if along > reach:
			break
		var passes := SOW_TELL + along / SOW_SPEED
		MistSeal.cast(z, _ground(z, z.position + line * along), SOW_WIDTH, passes, z._damage * SOW_POWER, 0.0, MistSeal.Style.TUSK, yaw)


func _sow_charging(z: Zombie, delta: float) -> bool:
	var to := Vector3(_charge_to.x - z.position.x, 0, _charge_to.z - z.position.z)
	var step := SOW_SPEED * delta
	if to.length() <= step:
		z.position = Vector3(_charge_to.x, z.world.ground_at(_charge_to), _charge_to.z)
		z.velocity = Vector3.ZERO
		if _charge_tree:
			phase = "dazed"
			left = SOW_DAZE
			_show(z, "m_stag")
			z.world.sfx_at("sow_tree", z.position, 6.0)
			z.world.fx_gore(z.centre() + Vector3.UP * 0.4, Color(0.4, 0.32, 0.22))
		else:
			phase = "after"
			left = 0.5
			_show(z, "")
		return true
	z.position += to.normalized() * step
	z.position.y = z.world.ground_at(z.position)
	z.velocity = to.normalized() * SOW_SPEED
	z.rotation.y = atan2(to.x, to.z)
	return true


## A charge stopped (BoarSpear): run onto a spear or tangled, she is dazed as by a trunk.
func braced(z: Zombie) -> bool:
	if kind != "bristle_sow" or not phase in ["lower", "charge"]:
		return false
	phase = "dazed"
	left = SOW_DAZE
	z.velocity = Vector3.ZERO
	z.mesenlla_warning = false
	_show(z, "m_stag")
	z.world.sfx_at("sow_hurt", z.position, 6.0)
	return true


## A spot to wander to near `around`, on open ground.
func _wander(z: Zombie, around: Vector3, spread: float) -> Vector3:
	for attempt in 8:
		var a := randf() * TAU
		var at := around + Vector3(sin(a), 0, cos(a)) * randf_range(spread * 0.3, spread)
		if z.world.grid.is_free(z.world.grid.to_cell(at)) and z.world.terrain.is_walkable(at.x, at.z):
			at.y = z.world.ground_at(at)
			return at
	return around


func _piglet(z: Zombie, delta: float) -> bool:
	cooldown_b -= delta
	var home := mother.position if _alive(mother) else z.position
	match phase:
		"nip":
			left -= delta
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				phase = "follow"
				_show(z, "")
			return true
		"root":
			left -= delta
			z.velocity = Vector3.ZERO
			var hunt := z.world.selva_hunt
			if hunt == null or _rooting < 0 or hunt.is_torn(_rooting):
				phase = "follow"
				_rooting = -1
				_show(z, "")
				return true
			if left <= 0.0:
				hunt.tear(_rooting, TORN_TIME)
				phase = "follow"
				_rooting = -1
				cooldown_b = ROOT_EVERY * randf_range(0.8, 1.2)
				_show(z, "")
			return true
		"to_root":
			var hunt := z.world.selva_hunt
			if hunt == null or _rooting < 0 or hunt.is_torn(_rooting):
				phase = "follow"
				_rooting = -1
				return true
			var t: Vector3 = z.world.thickets[_rooting]
			if stuck():
				phase = "follow"
				_rooting = -1
				_goal = Vector3.INF
				cooldown_b = 5.0
				return true
			if _walk(z, _goal, PIGLET_WALK * 1.3, delta, 0.8):
				phase = "root"
				left = ROOT_TIME
				_show(z, "m_boar")
				z.world.sfx_at("tuskling_root", z.position, 0.0)
				_face(z, Vector3(t.x, z.position.y, t.y), 1.0, 20.0)
			return true
	# Cornered: a quick nip at whoever is on top of it.
	for p: Target in z.world.players:
		if not p.dead and p.global_position.distance_to(z.position) < NIP_REACH and cooldown <= 0.0:
			phase = "nip"
			left = NIP_TELL + 0.25
			cooldown = NIP_EVERY
			_face(z, p.global_position, 1.0, 30.0)
			_show(z, "m_bite", true)
			MistSeal.cast(z, _ground(z, p.global_position), 0.8, NIP_TELL, z._damage, 0.0, MistSeal.Style.NIP)
			return true
	# A thicket near its mother to root up.
	var hunt := z.world.selva_hunt
	if hunt and cooldown_b <= 0.0:
		var best := -1
		var best_d := ROOT_FIND
		for i in z.world.thickets.size():
			var t: Vector3 = z.world.thickets[i]
			var d := Vector2(t.x - home.x, t.y - home.z).length()
			if d < best_d and not hunt.is_torn(i) and not _taken(z, i):
				best = i
				best_d = d
		cooldown_b = 2.0
		if best >= 0:
			var t: Vector3 = z.world.thickets[best]
			_rooting = best
			_goal = _wander(z, Vector3(t.x, 0, t.y), t.z * 0.5)
			phase = "to_root"
			return true
	# At its mother's heels.
	if _goal == Vector3.INF or z.position.distance_to(_goal) < 0.8 or _goal.distance_to(home) > LEASH or stuck():
		_goal = _wander(z, home, LEASH * 0.7)
	_walk(z, _goal, PIGLET_WALK, delta, 0.8)
	return true


## Whether another of the litter is already rooting up this thicket.
func _taken(z: Zombie, thicket: int) -> bool:
	if not _alive(mother):
		return false
	for p: Zombie in (mother.mesenlla_mind as SelvaWildMind).litter:
		if p != z and _alive(p) and (p.mesenlla_mind as SelvaWildMind)._rooting == thicket:
			return true
	return false



# --- The Bloodtick ------------------------------------------------------------------------------------

## Put on a trunk (its middle at `trunk`, `girth` its radius), facing out along `out`.
func set_on(z: Zombie, trunk: Vector3, out: Vector3, girth := TICK_OUT) -> void:
	var flat := Vector3(out.x, 0, out.z).normalized()
	perch = Vector3(trunk.x, z.world.ground_at(trunk) + TICK_HIGH, trunk.z) + flat * (girth + 0.02)
	z.position = perch
	z.rotation.y = atan2(flat.x, flat.z)
	z.velocity = Vector3.ZERO
	phase = "perched"
	_show(z, "m_rise")


func _tick(z: Zombie, delta: float) -> bool:
	z.velocity = Vector3.ZERO
	match phase:
		"perched", "quest":
			z.position = perch
			var near: Target = null
			var best := INF
			for p: Target in z.world.players:
				if p.dead:
					continue
				var d := Vector2(p.global_position.x - perch.x, p.global_position.z - perch.z).length()
				if d < best:
					near = p
					best = d
			if near and best < DROP_REACH:
				_drop(z, near)
			elif near and best < QUEST_REACH:
				if phase != "quest":
					phase = "quest"
					_show(z, "m_paw")
					z.world.sfx_at("tick_quest", z.position, -2.0)
			elif phase != "perched":
				phase = "perched"
				_show(z, "m_rise")
			return true
		"drop":
			left -= delta
			var onto := held.global_position + Vector3.UP * 1.3 if held and is_instance_valid(held) else Vector3(perch.x, z.world.ground_at(perch), perch.z)
			var k := clampf(1.0 - left / DROP_TIME, 0.0, 1.0)
			z.position = perch.lerp(onto, k * k)
			if left <= 0.0:
				var who := held
				held = null
				if who and is_instance_valid(who) and not who.dead and Vector2(who.global_position.x - z.position.x, who.global_position.z - z.position.z).length() < LATCH_REACH:
					_latch(z, who)
				else:
					_land(z)
			return true
		"latched":
			if held == null or not is_instance_valid(held) or held.dead:
				_let_go(z)
				return true
			var back := held.global_basis.z
			back.y = 0.0
			back = back.normalized() if back.length() > 0.01 else Vector3.BACK
			z.position = held.global_position + back * 0.3 + Vector3.UP * 1.25
			z.rotation.y = atan2(back.x, back.z)
			_drank += delta
			_scent -= delta
			if _scent <= 0.0:
				_scent = SCENT_EVERY
				# The dead smell it out: they come to where its host is.
				for o: Zombie in z.world.zombies:
					if o != z and o.is_alive() and o.type_id != "bloodtick" and o.position.distance_to(held.global_position) < SCENT_REACH and not o.is_boss():
						o._start_chase(held.global_position)
			var hunt := z.world.selva_hunt
			if hunt and hunt.in_lodge(held.global_position):
				# The lodge's fire: it lets go, shrivelling, and dies.
				z.world.fx_blast(z.position, 0.6, Color(1.0, 0.55, 0.2, 0.8))
				z.world.sfx_at("tick_burn", z.position, 2.0)
				_let_go(z)
				z.take_damage(z.hp + 1.0, Vector3.ZERO, 0.0, z.position)
				return true
			if _drank >= GORGED_AFTER:
				_let_go(z) # gorged, it drops off
			return true
		"climb":
			left -= delta
			if left <= 0.0:
				var who := _nearest_one(z, LATCH_REACH)
				if who:
					_latch(z, who)
				else:
					phase = "ground"
					_show(z, "")
			return true
	# On the ground: after whoever is near, to climb back on.
	var near := _nearest_one(z, 9.0)
	if near == null:
		return true
	if Vector2(near.global_position.x - z.position.x, near.global_position.z - z.position.z).length() < LATCH_REACH * 0.7:
		phase = "climb"
		left = CLIMB_TELL
		_show(z, "m_lunge", true)
		z.world.sfx_at("tick_quest", z.position, 0.0)
		return true
	_walk(z, near.global_position, TICK_CRAWL, delta, 0.3)
	return true


func _nearest_one(z: Zombie, reach: float) -> Target:
	var best: Target = null
	var best_d := reach
	for p: Target in z.world.players:
		if not p.dead and p.global_position.distance_to(z.position) < best_d:
			best = p
			best_d = p.global_position.distance_to(z.position)
	return best


func _drop(z: Zombie, onto: Target) -> void:
	phase = "drop"
	left = DROP_TIME
	held = onto
	_show(z, "m_dive")
	z.world.sfx_at("tick_drop", z.position, 0.0)


## It clamps on to someone's back: their phone is told (Player.latch_tick).
func _latch(z: Zombie, who: Target) -> void:
	held = who
	phase = "latched"
	_drank = 0.0
	_scent = 1.0
	z.collision_layer = 0 # (on their back, it must not shove them about; blows find it all the same)
	_show(z, "m_bite")
	z.world.sfx_at("tick_latch", z.position, 2.0)
	_tell_latched(z, who, z.net_id)


func _tell_latched(z: Zombie, who: Target, id: int) -> void:
	if who is Player:
		(who as Player).latch_tick(id)
	elif who is Avatar and Net.active():
		Net.selva_latched((who as Avatar).peer, id)


## It lets go of whoever it clung to (killed, burned, gorged, or they died), onto the ground.
func _let_go(z: Zombie) -> void:
	if held and is_instance_valid(held) and phase == "latched":
		_tell_latched(z, held, 0)
	held = null
	if phase in ["latched", "drop"]:
		_land(z)


func _land(z: Zombie) -> void:
	phase = "ground"
	z.position.y = z.world.ground_at(z.position)
	z.collision_layer = Zombie.LAYER if z.is_alive() else 0
	_show(z, "")



# --- The White Hart -----------------------------------------------------------------------------------

func _hart(z: Zombie, delta: float) -> bool:
	cooldown_b -= delta
	match phase:
		"startle":
			left -= delta
			z.velocity = Vector3.ZERO
			if left <= 0.0:
				_bolt(z)
			return true
		"bolt":
			if _walk(z, _goal, HART_RUN, delta, 1.5) or stuck():
				if _near_hart(z, HART_SAFE) == null:
					phase = "graze"
					_goal = Vector3.INF
					cooldown_b = randf_range(2.0, 5.0)
					_show(z, "")
				else:
					_bolt(z)
			return true
	# Grazing: it wanders a little, head down in the grass; whoever it sees close by startles it.
	var seen := _near_hart(z, HART_ALERT, true)
	if seen:
		phase = "startle"
		left = HART_STARTLE
		_face(z, seen.global_position, 1.0, 30.0)
		_show(z, "m_rear", false)
		z.world.sfx_at("hart_alarm", z.position, 4.0)
		return true
	if _goal == Vector3.INF:
		if cooldown_b <= 0.0:
			_goal = _wander(z, z.position, 8.0)
		z.velocity = Vector3.ZERO
		return true
	if _walk(z, _goal, HART_WALK, delta, 0.8) or stuck():
		_goal = Vector3.INF
		cooldown_b = randf_range(4.0, 9.0) # (and grazes there a while)
	return true


## The nearest living player within `reach`; `seeing`: only one it can see, and a hidden one only closer.
func _near_hart(z: Zombie, reach: float, seeing := false) -> Target:
	var best: Target = null
	var best_d := INF
	for p: Target in z.world.players:
		if p.dead:
			continue
		var d := p.global_position.distance_to(z.position)
		var r := reach * (p.sight_factor() if seeing else 1.0)
		if d >= r or d >= best_d:
			continue
		if seeing and not z.world.has_line_of_sight(z.position + Vector3.UP * 1.6, p.eye_position()):
			continue
		best = p
		best_d = d
	return best


## Away from everyone near it, flat out, somewhere open far enough off.
func _bolt(z: Zombie) -> void:
	var away := Vector3.ZERO
	for p: Target in z.world.players:
		if p.dead:
			continue
		var from := z.position - p.global_position
		from.y = 0.0
		if from.length() < HART_SAFE:
			away += from.normalized() / maxf(from.length(), 1.0)
	if away.length() < 0.001:
		away = Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	away = away.normalized()
	_goal = _wander(z, z.position + away * 28.0, 6.0)
	_route_to = Vector3.INF
	phase = "bolt"
	_show(z, "m_beast")
	z.world.sfx_at("hart_flee", z.position, 4.0)


## A Thrall's trophy, for the Trophy Hall's gate (SelvaHall), from TROPHY_SHARE of them: left where it fell, a moment after (as
## the one that fell from its head goes, SelvaGear.drop_on_death), while the gate is still shut.
func _leave_trophy(z: Zombie) -> void:
	var w := z.world
	if w.selva_hall == null or w.selva_hall.open:
		return
	# Not every one: a share of them, steadily, so a night's trophies come at an even pace.
	w.selva_hall.trophy_tally += SelvaHall.TROPHY_SHARE
	if w.selva_hall.trophy_tally < 1.0:
		return
	w.selva_hall.trophy_tally -= 1.0
	var spot := z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
	# (Bound to the Hall: if the world goes first, so does the call.)
	w.get_tree().create_timer(SelvaGear.TROPHY_RISE).timeout.connect(w.selva_hall.leave_trophy.bind(spot))


## Killed: its heart left where it fell; whoever killed it the hunt's quarry, and marked.
func _hart_slain(z: Zombie) -> void:
	var w := z.world
	w.spawn_pickup_at(z.position + Vector3(0, 0, 0.6), Pickup.Kind.POWER, PowerDefs.HART)
	w.sfx_at("hart_slain", z.position, 6.0)
	if w.director:
		w.director.hart_slain = true
	var by := _hitter(z)
	if by == null:
		return
	var peer := w.peer_of(by)
	var name_of := "Someone"
	if Net.active() and Net.roster.has(peer):
		name_of = str(Net.roster[peer]["name"])
	if w.director:
		w.director.enemy_banner("%s killed the White Hart\nThe hunt marks them" % name_of, 4.0)
		w.director.enemy_banner("You killed the White Hart\nTake its heart. The hunt marks you", 4.5, peer)
	if w.selva_hunt:
		w.selva_hunt.make_quarry(peer)
	if by is Player:
		(by as Player).hunted_by_horn(HART_MARK)
	elif by is Avatar and Net.active():
		Net.selva_marked(peer, HART_MARK)
