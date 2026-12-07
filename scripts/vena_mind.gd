class_name VenaMind
extends VaelMind
## What Venadora, the Huntress, does, worked out on the host (or alone). Everything she does is told before
## it lands (her pose, sent to every phone as Zombie._current_anim; a MistSeal's ring), and every phone
## hurts its own player when a ring lands. Her look and moves are VenaModels'.
##   She comes out of the forest at ARRIVAL (Director), near the hunt's quarry, and dawn waits for her fall.
##   She keeps RANGE from whoever she hunts, running on her deer legs round the trees.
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
const RANGE := Vector2(9.0, 20.0)
const QUICK := [1.0, 0.8, 0.65] # her cooldowns: before two thirds of her health, after, after her flight
const VOLLEY_EVERY := 7.0
const VOLLEY_TELL := 1.2
const VOLLEY_PER := 3
const VOLLEY_RADIUS := 2.4
const VOLLEY_SCATTER := 3.2
const VOLLEY_POWER := 0.7
const VOLLEY_REACH := 40.0
const ANTLER_EVERY := 11.0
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
const SNARE_EVERY := 12.0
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
const GREEN_EVERY := 24.0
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
	if _stage == 0 and z.hp <= z.max_hp * 0.66:
		_stage = 1
	match phase:
		"rise", "volley", "snare", "pounce", "stunned", "recover":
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
	if target == null:
		return true
	if not _fled and z.hp <= z.max_hp * FLEE_AT and z.world.heart_oak_at != Vector3.INF:
		_flee(z)
		return true
	var to := target.global_position - z.position
	var flat := Vector2(to.x, to.z).length()
	if z._stun > 0.0:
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
	_keep(z, to, flat, RANGE, delta, target)
	_face(z, target.global_position, delta, 4.0)
	return true


func _done(z: Zombie) -> void:
	phase = ""
	z.mesenlla_warning = false
	_show(z, "")


# --- Her attacks -----------------------------------------------------------------------------------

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
		for i in VOLLEY_PER:
			var spot := heading if i == 0 else heading + Vector3(cos(TAU * i / float(VOLLEY_PER - 1) + randf()), 0, sin(TAU * i / float(VOLLEY_PER - 1) + randf())) * randf_range(VOLLEY_RADIUS, VOLLEY_SCATTER)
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
			z.world.director.show_banner("Venadora runs into a tree: she is stunned!", 2.5)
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
	z.world.director.show_banner("Venadora runs onto a boar spear: she is stunned!", 2.5)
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
	z.world.director.show_banner("Venadora raises her horn: strike her to break the call!", CALL_TELL)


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
	z.world.director.show_banner("Venadora's call is broken!", 2.5)
	if by > 0:
		z.world.director.show_banner("You broke Venadora's Horn Call.", 2.8, by) # (after the shared one, so it stays)
	z.world.sfx_at("venadora_hurt", z.position, 4.0)
	phase = "recover"
	left = 0.9
	_show(z, "m_stag")
	z.mesenlla_warning = false


func _blow(z: Zombie) -> void:
	z.world.sfx_at("venadora_call", z.position, 10.0)
	z.world.director.show_banner("Venadora's horn: the hunt sees every one of you!", 4.0)
	if Net.active():
		Net.selva_called(CALL_REVEAL)
	for p: Target in z.world.players:
		if p is Player and not p.dead and ((p as Player) == z.world.player or (p as Player).is_bot()):
			(p as Player).hunted_by_horn(CALL_REVEAL)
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
	var step := to.normalized() * GREEN_SPEED * delta
	var next := z.position + step
	if z.world.grid.is_free(z.world.grid.to_cell(next)):
		z.position = Vector3(next.x, z.world.ground_at(next), next.z)
	z.rotation.y = atan2(to.x, to.z)
	return true


func _pounce(z: Zombie, who: Target, flushed: bool) -> void:
	phase = "pounce"
	left = POUNCE_TELL + 0.6
	_show(z, "m_lunge", true)
	if flushed:
		z.world.director.show_banner("The light finds Venadora in the green!", 2.5)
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
	z.world.director.show_banner("Venadora flees for the Heart Oak! Catch her before she reaches it!", 5.0)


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
			z.world.director.show_banner("Venadora reaches the Heart Oak and heals!", 4.0)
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
	z.world.director.show_banner("Caught! Venadora turns at bay.", 4.0)


func on_death(z: Zombie) -> void:
	MistSeal.break_from(z.world, z.net_id)
