class_name VenaMind
extends VaelMind
## What Venadora, the Huntress, does, worked out on the host (or alone). Everything she does is told before
## it lands (her pose, sent to every phone as Zombie._current_anim; a MistSeal's ring), and every phone
## hurts its own player when a ring lands. Her look and moves are VenaModels'.
##   She comes out of the forest at ARRIVAL (Director), near the hunt's quarry, and dawn waits for her fall.
##   She stalks whoever she hunts: from afar she runs in along a way round the lodges and trees
##     (PathGrid.route, REROUTE); within RANGE she circles them, turning one way then the other, never
##     backing straight off. Held up by something in her way (STUCK_TIME), she turns; held up again,
##     she bounds clear over it (m_lunge, BOUND_REACH).
##   Hoof Stamp (m_slam): anyone within STAMP_REACH, she rears and stamps, a ring round her marked first
##     (STAMP_TELL), and whoever is still in it is thrown back.
##   Volley (m_cast): her bow raised to the sky; arrows fall in rings round each of you.
##   Antler Charge (m_rear, then m_charge): a line marked from her past whoever she charges; she runs it
##     with her head down, and whoever is in her way is thrown aside. Run into a trunk (World.tree_spots),
##     she is stunned (m_stag) for TREE_STUN: dodge in front of a tree.
##   Snare Ring (m_slam): a ring of roots marked under the quarry; whoever is still inside when it closes
##     is rooted.
##   Horn Call (m_howl): she raises her horn for CALL_TELL. Damage past CALL_BREAK breaks it (credit and a
##     notice to whoever broke it, LL-027). Blown, every player is revealed for CALL_REVEAL (Player
##     hunted_left: lit, no thicket hides them) and the herd is sent through (Director.raise_stampede).
##   Into the Green (m_sink): she sinks into the undergrowth and is gone but for her eyes and the ferns
##     moving, and comes on under it toward the quarry; then she rises in a pounce (m_lunge) on them, a
##     ring marked first. A light (a flare's reveal, Glowcap spores) drives her out early.
##   Flight (m_beast): at FLEE_AT of her health she runs for the Heart Oak, leaving a trail of light.
##     Damage past CATCH of her health on the way catches her: stunned, and she fights on where she stands.
##     If she reaches the oak she kneels there and heals HEAL of her health (m_rise), once, and fights on
##     there, quicker.

const ID := "venadora"
const ARRIVAL := 480.0
const RANGE := Vector2(7.0, 15.0)
const CIRCLE_TURN := Vector2(2.5, 5.0) # seconds she circles one way before turning
const REROUTE := 0.8
const STUCK_TIME := 1.0
const BOUND_REACH := 7.0
const BOUND_TIME := 0.6
const BOUND_HIGH := 4.0
const STAMP_REACH := 4.5
const STAMP_EVERY := 4.0
const STAMP_TELL := 0.6
const STAMP_POWER := 1.0
const QUICK := [1.0, 0.8, 0.65] # her cooldowns: before two thirds of her health, after, after her flight
const VOLLEY_EVERY := 5.5
const VOLLEY_TELL := 1.2
const VOLLEY_PER := 3 # and one more from two thirds of her health
const VOLLEY_RADIUS := 2.4
const VOLLEY_SCATTER := 3.2
const VOLLEY_POWER := 0.7
const VOLLEY_REACH := 40.0
const ANTLER_EVERY := 8.5
const ANTLER_TELL := 1.1
const ANTLER_REACH := 26.0
const ANTLER_PAST := 6.0 # how far past whoever she charges she means to run
const ANTLER_STEP := 2.4
const ANTLER_WIDTH := 1.6
const ANTLER_SPEED := 20.0
const ANTLER_POWER := 1.3
const ANTLER_KNOCK := 10.0
const TREE_STUN := 3.0
const TREE_NEAR := 0.9 # a trunk this close to her line stops her
const SNARE_EVERY := 9.5
const SNARE_TELL := 1.4
const SNARE_RADIUS := 3.2
const SNARE_ROOT := 2.5
const SNARE_POWER := 0.5
const CALL_FIRST := 15.0 # after she comes
const CALL_EVERY := 45.0
const CALL_TELL := 4.0
const CALL_BREAK := 260.0 # of damage in her tell, more for each further player
const CALL_REVEAL := 15.0
const GREEN_FIRST := 25.0
const GREEN_EVERY := 20.0
const GREEN_TIME := 5.0
const GREEN_SPEED := 7.0
const POUNCE_TELL := 0.7
const POUNCE_RADIUS := 2.6
const POUNCE_POWER := 1.6
const POUNCE_STUN := 0.8
const FLEE_AT := 0.33
const FLEE_SPEED := 8.5
const CATCH := 0.08
const CAUGHT_STUN := 3.0
const OAK_REACH := 7.0
const HEAL := 0.2
const HEAL_TIME := 2.6

var _risen := false
var _stage := 0 # 0, 1 below two thirds, 2 after her flight
var _cool_charge := 6.0
var _cool_snare := 4.0
var _cool_call := CALL_FIRST
var _cool_green := GREEN_FIRST
var _hp_at_tell := 0.0
var _charge_to := Vector3.ZERO
var _charge_tree := false
var _fled := false # her flight has begun (once)
var _way := PackedVector3Array() # her flight's route to the Heart Oak (PathGrid.route)
var _way_i := 0
var _healed := false
var _cool_stamp := 2.0
var _circle := 1.0 # which way round she circles
var _circle_left := 3.0
var _route := PackedVector3Array()
var _route_i := 0
var _route_next := 0.0 # before when it does not ask again: with no way there, it used to ask every step
var _route_left := 0.0
var _stuck_left := 0.0
var _stuck_times := 0
var _bound_from := Vector3.ZERO
var _bound_to := Vector3.ZERO


static func handles(id: String) -> bool:
	return id == ID


func _init(id: String) -> void:
	super(id)
	cooldown = 4.0


func tick(z: Zombie, target: Target, _to: Vector3, _dist: float, delta: float) -> bool:
	if not _risen:
		_risen = true
		phase = "rise"
		left = VenaModels.RISE_TIME
		_show(z, "m_rise")
		z.world.sfx_at("venadora_voice", z.position, 8.0)
	var quick: float = QUICK[_stage]
	cooldown -= delta
	_cool_charge -= delta
	_cool_snare -= delta
	_cool_call -= delta
	_cool_green -= delta
	_cool_stamp -= delta
	if _stage == 0 and z.hp <= z.max_hp * 0.66:
		_stage = 1
	match phase:
		"rise", "volley", "snare", "pounce", "stunned", "recover", "stamp":
			z.velocity = Vector3.ZERO
			left -= delta
			if target and phase in ["volley", "snare"]:
				_face(z, target.global_position, delta, 3.0)
			if left <= 0.0:
				_done(z)
			return true
		"lower":
			z.velocity = Vector3.ZERO
			_face(z, _charge_to, delta, 6.0)
			left -= delta
			if left <= 0.0:
				phase = "charge"
				_show(z, "m_charge")
				z.world.sfx_at("venadora_charge", z.position, 4.0)
			return true
		"charge":
			return _charging(z, delta)
		"call":
			z.velocity = Vector3.ZERO
			left -= delta
			if left <= 0.0:
				_blow(z)
			return true
		"green":
			return _in_green(z, target, delta)
		"flee":
			return _fleeing(z, delta)
		"bound":
			return _bounding(z, delta)
	if target == null:
		return true
	if not _fled and z.hp <= z.max_hp * FLEE_AT and z.world.heart_oak_at != Vector3.INF:
		_flee(z)
		return true
	var to := target.global_position - z.position
	var flat := Vector2(to.x, to.z).length()
	if z._stun > 0.0:
		return true
	if _cool_stamp <= 0.0 and flat < STAMP_REACH:
		_stamp(z)
		return true
	if _cool_call <= 0.0:
		_call(z)
		return true
	if _cool_green <= 0.0 and flat > 6.0:
		_sink(z)
		return true
	if _cool_charge <= 0.0 and flat > 5.0 and flat < ANTLER_REACH - ANTLER_PAST and _clear(z, target):
		_cool_charge = ANTLER_EVERY * quick
		_lower(z, target)
		return true
	if _cool_snare <= 0.0 and flat < 30.0:
		_cool_snare = SNARE_EVERY * quick
		_snare(z)
		return true
	if cooldown <= 0.0 and flat < VOLLEY_REACH and z._sees:
		cooldown = VOLLEY_EVERY * quick
		_volley(z)
		return true
	_stalk(z, target, to, flat, delta)
	return true


func _done(z: Zombie) -> void:
	phase = ""
	z.mesenlla_warning = false
	_show(z, "")


# --- How she moves -----------------------------------------------------------------------------------

## Stalking whoever she hunts: in along a route from afar, round them within RANGE.
func _stalk(z: Zombie, target: Target, to: Vector3, flat: float, delta: float) -> void:
	_circle_left -= delta
	if _circle_left <= 0.0:
		_circle_left = randf_range(CIRCLE_TURN.x, CIRCLE_TURN.y)
		_circle = -_circle
	var speed := z._speed * (0.5 if z._slow > 0.0 else 1.0)
	var toward := Vector3(to.x, 0, to.z).normalized() if flat > 0.1 else -z.global_basis.z
	var aside := toward.cross(Vector3.UP) * _circle
	var dir: Vector3
	if flat > RANGE.y or not _clear(z, target):
		dir = _routed(z, target.global_position, delta)
	elif flat < RANGE.x:
		dir = (aside * 0.85 - toward * 0.5).normalized() # round you, a little away: never straight back
		speed *= 0.9
	else:
		dir = (aside + toward * 0.25).normalized() # circling, drawing in
		speed *= 0.75
	z.velocity = dir * speed
	var from := z.position
	z.move_and_slide()
	z.position.y = z.world.ground_at(z.position)
	_unstick(z, target, from, speed * delta, delta)
	_face(z, target.global_position, delta, 6.0)


## The way toward `goal` round whatever stands between (PathGrid.route, worked out every REROUTE).
func _routed(z: Zombie, goal: Vector3, delta: float) -> Vector3:
	_route_left -= delta
	if (_route_left <= 0.0 or _route_i >= _route.size()) and z.world.now >= _route_next:
		_route_left = REROUTE
		_route_next = z.world.now + PathGrid.ASK_EVERY
		z.world.grid.ask(z.world.footing(z.position), goal, false, func(way: PackedVector3Array) -> void:
			_route = way
			_route_i = 0)
	while _route_i < _route.size() and Vector2(_route[_route_i].x - z.position.x, _route[_route_i].z - z.position.z).length() < 1.2:
		_route_i += 1
	var next := goal if _route_i >= _route.size() else _route[_route_i]
	var d := Vector3(next.x - z.position.x, 0, next.z - z.position.z)
	return d.normalized() if d.length() > 0.05 else Vector3.ZERO


## Held up (moving less than a quarter of what she meant for STUCK_TIME): she turns and finds a new
## way; held up again, she bounds clear.
func _unstick(z: Zombie, target: Target, from: Vector3, meant: float, delta: float) -> void:
	if meant <= 0.001:
		return
	if Vector2(z.position.x - from.x, z.position.z - from.z).length() < meant * 0.25:
		_stuck_left += delta
	else:
		_stuck_left = maxf(0.0, _stuck_left - delta)
	if _stuck_left < STUCK_TIME:
		return
	_stuck_left = 0.0
	_circle = -_circle
	_route_left = 0.0
	_stuck_times += 1
	if _stuck_times >= 2:
		_stuck_times = 0
		_bound(z, target.global_position)


## A great leap toward `toward`, over whatever is in her way, to free ground BOUND_REACH on.
func _bound(z: Zombie, toward: Vector3) -> bool:
	var line := Vector3(toward.x - z.position.x, 0, toward.z - z.position.z)
	line = line.normalized() if line.length() > 0.1 else -z.global_basis.z
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var spot := z.position + line.rotated(Vector3.UP, turn) * BOUND_REACH
		spot.y = z.world.ground_at(spot)
		if z.world.grid.is_free(z.world.grid.to_cell(spot)) and z.world.terrain.is_walkable(spot.x, spot.z):
			phase = "bound"
			left = BOUND_TIME
			_bound_from = z.position
			_bound_to = spot
			_show(z, "m_lunge")
			z.world.sfx_at("venadora_snort", z.position, 3.0)
			return true
	return false


func _bounding(z: Zombie, delta: float) -> bool:
	left -= delta
	var t := clampf(1.0 - left / BOUND_TIME, 0.0, 1.0)
	var at := _bound_from.lerp(_bound_to, t)
	z.position = Vector3(at.x, z.world.ground_at(at) + sin(t * PI) * BOUND_HIGH, at.z)
	z.velocity = Vector3.ZERO
	var line := _bound_to - _bound_from
	z.rotation.y = atan2(line.x, line.z)
	if left <= 0.0:
		z.position = Vector3(_bound_to.x, z.world.ground_at(_bound_to), _bound_to.z)
		_done(z)
	return true


# --- Her attacks -----------------------------------------------------------------------------------

## Too near her: she rears and stamps, and whoever is still in the ring round her is thrown back.
func _stamp(z: Zombie) -> void:
	_cool_stamp = STAMP_EVERY * QUICK[_stage]
	phase = "stamp"
	left = STAMP_TELL + 0.35
	_show(z, "m_slam", true)
	z.world.sfx_at("venadora_snort", z.position, 4.0)
	MistSeal.cast(z, _ground(z, z.position), STAMP_REACH, STAMP_TELL, z._damage * STAMP_POWER, 0.0, MistSeal.Style.HORN)

## Arrows into the sky, falling round each of you where you are going: the first on it, the others
## closing the ways out.
func _volley(z: Zombie) -> void:
	phase = "volley"
	left = VOLLEY_TELL + 0.5
	_show(z, "m_cast", true)
	z.world.sfx_at("venadora_draw", z.position, 4.0)
	for t: Target in z.world.players:
		if t.dead or t.is_unseen() or t.global_position.distance_to(z.position) > VOLLEY_REACH:
			continue
		var heading := _lead(z, t, VOLLEY_TELL * 0.7)
		var per := VOLLEY_PER + (1 if _stage >= 1 else 0)
		for i in per:
			var spot := heading if i == 0 else heading + Vector3(cos(TAU * i / float(per - 1) + randf()), 0, sin(TAU * i / float(per - 1) + randf())) * randf_range(VOLLEY_RADIUS, VOLLEY_SCATTER)
			MistSeal.cast(z, _ground(z, spot), VOLLEY_RADIUS, VOLLEY_TELL + i * 0.15, z._damage * VOLLEY_POWER, 0.0, MistSeal.Style.VOLLEY)


## Head down, a line marked from her past whoever she charges, or to the first trunk in its way.
func _lower(z: Zombie, target: Target) -> void:
	var aim := _lead(z, target, ANTLER_TELL * 0.5)
	var line := (aim - z.position) * Vector3(1, 0, 1)
	line = line.normalized() if line.length() > 0.1 else -z.global_basis.z
	var reach := minf(ANTLER_REACH, Vector2(aim.x - z.position.x, aim.z - z.position.z).length() + ANTLER_PAST)
	var trunk := tree_in_way(z.world, z.position, line, reach)
	_charge_tree = trunk >= 0.0
	if _charge_tree:
		reach = trunk
	_charge_to = z.position + line * reach
	_charge_to.y = z.world.ground_at(_charge_to)
	phase = "lower"
	left = ANTLER_TELL
	_show(z, "m_rear", true)
	z.world.sfx_at("venadora_snort", z.position, 3.0)
	var rings := maxi(1, int(reach / ANTLER_STEP))
	for k in rings:
		var along := ANTLER_STEP * (k + 0.5)
		MistSeal.cast(z, _ground(z, z.position + line * along), ANTLER_WIDTH, ANTLER_TELL + along / ANTLER_SPEED, z._damage * ANTLER_POWER, 0.0, MistSeal.Style.CHARGE, atan2(line.x, line.z))


## How far along `line` from `from` the first trunk stands that she would run into, or -1.
static func tree_in_way(w: World, from: Vector3, line: Vector3, reach: float) -> float:
	var best := -1.0
	for spot: Vector3 in w.tree_spots:
		var rel := spot - from
		var along := rel.x * line.x + rel.z * line.z
		if along < 1.5 or along > reach:
			continue
		var aside := absf(rel.x * line.z - rel.z * line.x)
		if aside < TREE_NEAR and (best < 0.0 or along < best):
			best = along
	return best


func _charging(z: Zombie, delta: float) -> bool:
	var to := _charge_to - z.position
	to.y = 0.0
	var step := ANTLER_SPEED * delta
	if to.length() <= step:
		z.position = Vector3(_charge_to.x, z.world.ground_at(_charge_to), _charge_to.z)
		z.velocity = Vector3.ZERO
		if _charge_tree:
			# Into the trunk: the tree shakes, she reels.
			phase = "stunned"
			left = TREE_STUN
			_show(z, "m_stag")
			z.mesenlla_warning = false
			z.world.sfx_at("venadora_tree", z.position, 6.0)
			z.world.fx_gore(z.position + to.normalized() * 1.2 + Vector3.UP * 3.0, VenaModels.LEAF)
			z.world.director.enemy_banner("Venadora hit a tree: stunned!", 2.5)
		else:
			phase = "recover"
			left = 0.6
			_show(z, "")
		return true
	z.velocity = to.normalized() * ANTLER_SPEED
	z.position += z.velocity * delta
	z.position.y = z.world.ground_at(z.position)
	z.rotation.y = atan2(to.x, to.z)
	return true


## A charge stopped (BoarSpear): run onto a braced Boar Spear, she reels as from a trunk.
func braced(z: Zombie) -> bool:
	if not phase in ["lower", "charge"]:
		return false
	phase = "stunned"
	left = TREE_STUN
	z.velocity = Vector3.ZERO
	z.mesenlla_warning = false
	_show(z, "m_stag")
	z.world.sfx_at("venadora_hurt", z.position, 6.0)
	z.world.director.enemy_banner("Venadora hit a spear: stunned!", 2.5)
	return true


func _snare(z: Zombie) -> void:
	var who := _quarry(z)
	if who == null:
		return
	phase = "snare"
	left = SNARE_TELL + 0.4
	_show(z, "m_slam", true)
	z.world.sfx_at("venadora_snare", who.global_position, 3.0)
	MistSeal.cast(z, _ground(z, who.global_position), SNARE_RADIUS, SNARE_TELL, z._damage * SNARE_POWER, 0.0, MistSeal.Style.SNARE)


## The hunt's quarry if it can be found, or whoever she hunts nearest.
func _quarry(z: Zombie) -> Target:
	var best: Target = null
	for t: Target in z.world.players:
		if t.dead:
			continue
		if z.world.selva_hunt and z.world.peer_of(t) == z.world.selva_hunt.quarry:
			return t
		if best == null or t.global_position.distance_to(z.position) < best.global_position.distance_to(z.position):
			best = t
	return best


# --- The Horn Call ------------------------------------------------------------------------------------

func _call(z: Zombie) -> void:
	_cool_call = CALL_EVERY * QUICK[_stage]
	phase = "call"
	left = CALL_TELL
	_hp_at_tell = z.hp
	_show(z, "m_howl", true)
	z.world.sfx_at("venadora_call_rise", z.position, 8.0)
	z.world.director.enemy_banner("Venadora raises her horn\nHit her hard to stop it", CALL_TELL)


func on_hurt(z: Zombie) -> void:
	super(z)
	if phase == "call" and _hp_at_tell - z.hp >= call_break(z.world):
		_broken_by(z, z.last_hitter)
	if phase == "flee" and _hp_at_tell - z.hp >= z.max_hp * CATCH:
		_caught(z)


## How much damage in her tell breaks the Horn Call: more with every player after the first.
static func call_break(w: World) -> float:
	return CALL_BREAK * (1.0 + 0.35 * maxi(0, w.players.size() - 1))


func interrupt(z: Zombie) -> void:
	if phase == "call":
		_broken_by(z, z._controller())
		return
	if phase in ["flee", "rise", "stunned"]:
		return # (she does not stop running for a stun; caught she is, by damage)
	super(z)


func _broken_by(z: Zombie, by: int) -> void:
	if not Net.active():
		by = Net.my_id()
	z.world.director.enemy_banner("Her horn call is stopped!", 2.5)
	if by > 0:
		z.world.director.enemy_banner("You stopped her horn call", 2.8, by) # (after the shared one, so it stays)
	z.world.sfx_at("venadora_hurt", z.position, 4.0)
	phase = "recover"
	left = 0.9
	_show(z, "m_stag")
	z.mesenlla_warning = false


func _blow(z: Zombie) -> void:
	z.world.sfx_at("venadora_call", z.position, 10.0)
	z.world.director.enemy_banner("Venadora's horn sounds\nEveryone is revealed", 4.0)
	if Net.active():
		Net.selva_called(CALL_REVEAL)
	for p: Player in z.world.local_players(): # this phone's player and its bots (LL-042)
		if not p.dead:
			p.hunted_by_horn(CALL_REVEAL)
	z.world.director.raise_stampede()
	phase = "recover"
	left = 0.8
	_show(z, "")
	z.mesenlla_warning = false


# --- Into the Green ---------------------------------------------------------------------------------

func _sink(z: Zombie) -> void:
	_cool_green = GREEN_EVERY * QUICK[_stage]
	phase = "green"
	left = GREEN_TIME
	_show(z, "m_sink")
	z.world.sfx_at("venadora_sink", z.position, 2.0)


func _in_green(z: Zombie, target: Target, delta: float) -> bool:
	left -= delta
	var who := _quarry(z)
	if who == null:
		who = target
	# A light drives her out: a flare's reveal, or spores on her.
	var found := z.revealed_left > 0.0 or z.spore_left > 0.0
	if who == null:
		_done(z)
		return true
	var to := who.global_position - z.position
	to.y = 0.0
	if found or left <= 0.0 or to.length() < 3.0:
		_pounce(z, who, found)
		return true
	# Under the ferns, toward them, round what is in the way like any of the dead.
	z.velocity = Vector3.ZERO
	var way := _routed(z, who.global_position, delta)
	var next := z.position + way * GREEN_SPEED * delta
	if z.world.grid.is_free(z.world.grid.to_cell(next)):
		z.position = Vector3(next.x, z.world.ground_at(next), next.z)
	if way.length() > 0.1:
		z.rotation.y = atan2(way.x, way.z)
	return true


func _pounce(z: Zombie, who: Target, flushed: bool) -> void:
	phase = "pounce"
	left = POUNCE_TELL + 0.6
	_show(z, "m_lunge", true)
	if flushed:
		z.world.director.enemy_banner("Light drives Venadora out!", 2.5)
	z.world.sfx_at("venadora_pounce", z.position, 6.0)
	MistSeal.cast(z, _ground(z, who.global_position), POUNCE_RADIUS, POUNCE_TELL, z._damage * POUNCE_POWER, 0.0, MistSeal.Style.POUNCE)


# --- Her flight ---------------------------------------------------------------------------------------

func _flee(z: Zombie) -> void:
	_fled = true
	phase = "flee"
	_hp_at_tell = z.hp
	_way = z.world.grid.route(z.position, z.world.heart_oak_at)
	_way_i = 0
	MistSeal.break_from(z.world, z.net_id)
	_show(z, "m_beast")
	z.mesenlla_warning = false
	z.world.sfx_at("venadora_flee", z.position, 8.0)
	z.world.director.enemy_banner("Venadora flees to the Heart Oak\nCatch her before she heals", 5.0)


func _fleeing(z: Zombie, delta: float) -> bool:
	var oak := z.world.heart_oak_at
	var to := oak - z.position
	to.y = 0.0
	if to.length() <= OAK_REACH:
		z.velocity = Vector3.ZERO
		if not _healed:
			_healed = true
			_stage = 2
			phase = "rise"
			left = HEAL_TIME
			_show(z, "m_rise", true)
			z.hp = minf(z.max_hp, z.hp + z.max_hp * HEAL)
			z.world.sfx_at("venadora_heal", z.position, 8.0)
			z.world.fx_ring(z.position + Vector3.UP * 0.2, 10.0, VenaModels.HEAL_GLOW)
			z.world.director.enemy_banner("Venadora heals at the Heart Oak", 4.0)
		else:
			_done(z)
		return true
	# Flat out along her route round the trees (worked out once, as she broke off), then straight in.
	var next := oak
	while _way_i < _way.size() and Vector2(_way[_way_i].x - z.position.x, _way[_way_i].z - z.position.z).length() < 1.2:
		_way_i += 1
	if _way_i >= _way.size() and to.length() > OAK_REACH + 4.0 and not _way.is_empty():
		# A long run is routed a leg at a time (PathGrid.route): the next leg.
		_way = z.world.grid.route(z.position, oak)
		_way_i = 0
	if _way_i < _way.size():
		next = _way[_way_i]
	var step := Vector3(next.x - z.position.x, 0, next.z - z.position.z)
	var go := minf(step.length(), FLEE_SPEED * delta)
	if step.length() > 0.01:
		z.position += step.normalized() * go
		z.position.y = z.world.ground_at(z.position)
		z.rotation.y = lerp_angle(z.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 10.0))
	z.velocity = Vector3.ZERO
	return true


func _caught(z: Zombie) -> void:
	_stage = 2
	phase = "stunned"
	left = CAUGHT_STUN
	_show(z, "m_stag")
	z.velocity = Vector3.ZERO
	z.world.sfx_at("venadora_hurt", z.position, 6.0)
	z.world.director.enemy_banner("Caught! Venadora fights on", 4.0)


func on_death(z: Zombie) -> void:
	MistSeal.break_from(z.world, z.net_id)
