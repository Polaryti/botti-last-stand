class_name PuppetNight
extends LandRule
## Titella (docs/TITELLA.md): the Puppeteer, one of the players against the rest. Everyone walks on as friends; a
## light goes from one to another and stops, and whoever it stopped on is hauled up by the threads (Puppeteer). The
## rest cut the three knots that hold the great cross over the house, and with the last it comes down: no more
## threads to be saved by. They share the footlights, one for each time any of them may fall. Whoever falls is stood
## in for by an Understudy, and breaking it lights that lamp again. The host decides; PuppetStage draws.

enum Phase { PROLOGUE, PLAY, FINALE, OVER }
enum Scene { BLACKOUT, SANDBAGS, ENCORE }

const CHOOSES_AT := 9.0 # seconds in, the light stops
const HOPS_FROM := 2.6
const START_LEVEL := 4
const PLAY_TIME := 480.0
const FINALE_TIME := 90.0 # at least this is left once the cross is down
const FOOTLIGHTS := {1: 3, 2: 5, 3: 7} # by how many heroes there are
const BACK_IN := 8.0
const KNOT_HP := 800.0
const KNOT_EACH := 800.0 # and this for each hero
const TROUPE_CAP := 6
const TROUPE_EACH := 3 # more, for each hero
const SHOW_EVERY := 15.0 # the show goes on by itself, too
const BLACKOUT_TIME := 11.0
const BAGS := 9
const BAG_EVERY := 0.75
const BAG_TELL := 1.35
const BAG_REACH := 2.4
const BAG_DAMAGE := 30.0
const ENCORE_TIME := 10.0
const ENCORE_MENDS := 0.4
const SCISSORS_FIRST := 75.0
const SCISSORS_EVERY := 80.0
const SCISSORS_TIME := 25.0
const SCISSORS_POWER := 0.5
const LIGHT_TIME := 7.0
const LIGHT_REST := 35.0
const LIGHT_HURTS := 1.35 # how much more a blow does to the Puppeteer in the limelight
const TANGLE_TELL := 0.9
const TANGLE_REACH := 1.9
const TANGLE_TIME := 5.0
const TANGLE_ALONE := 2.5
const CUT_REACH := 3.2
const LAMPS: Array[Vector3] = [Vector3(-19.6, TitellaLand.GALLERY, 8.7), Vector3(19.6, TitellaLand.GALLERY, 8.7)]
const LAMP_REACH := 2.8
const CAST := {"nutcracker": ["nutcracker", "nutcracker"], "harlequin": ["harlequin", "harlequin", "harlequin"], "ballerina": ["ballerina", "ballerina"]}
const BILL := ["harlequin", "nutcracker", "ballerina"] # in what order they are called
const SCENE_ICONS := ["scene_blackout", "scene_sandbags", "scene_encore"]
const SCENE_WORDS := ["Blackout", "Sandbags", "Encore"]

static var last_boss := 0 # nobody is it twice running, while there is anybody else

var phase := Phase.PROLOGUE
var boss := 0 # whose hands the threads are in
var spot := 0 # who the light is on, while it chooses
var clock := PLAY_TIME
var lights := 0
var lights_most := 0
var knot_left: Array[float] = [1.0, 1.0, 1.0] # of each knot; 0 once cut
var scene := -1
var scene_left := 0.0
var armed := 0 # who has the scissors
var armed_left := 0.0
var scissors := -1 # where they lie (TitellaLand.SCISSORS)
var lit_left := 0.0
var lit_by := 0 # which lamp
var rest: Array[float] = [0.0, 0.0]
var hung := {} # who hangs -> seconds left
var gone: Array = [] # who fell with no light left
var stage: PuppetStage
var heroes_won := false
var _roles := {} # an Understudy's net_id -> [whose class, whose place]
var _hop := HOPS_FROM
var _knots: Array = [null, null, null]
var _show_left := 8.0
var _bill := 0
var _bags := 0
var _bag_left := 0.0
var _scissors_left := SCISSORS_FIRST
var _tangles: Array[Dictionary] = []
var _understudies: Array[Dictionary] = [] # to come on: {"peer", "at", "left"}
var _bot_left := 0.0
var _dark := 0.0
var _warned := {} # when each knot was last touched
var _called := -99.0 # when this phone's player was last called back on (an older word of the host's may still come)
var away := 0.0 # until the Puppeteer is back, once beaten back
var brief_left := 0.0
var _taken := -1.0 # how long the end has been coming


func _init(w: World) -> void:
	super(w)
	stage = PuppetStage.new(self)
	add_child(stage)


# --- Who is who ---------------------------------------------------------------------------------------------

func is_boss(peer: int) -> bool:
	return boss != 0 and peer == boss


func body_of(peer: int) -> Target:
	for t: Target in world.players:
		if world.peer_of(t) == peer:
			return t
	return null


func heroes() -> Array[Target]:
	var out: Array[Target] = []
	for t: Target in world.players:
		if world.peer_of(t) != boss:
			out.append(t)
	return out


func hero_count() -> int:
	return maxi(1, (Net.roster.size() if Net.active() else world.players.size()) - 1)


func knots_left() -> int:
	return knot_left.reduce(func(sum: int, k: float) -> int: return sum + (1 if k > 0.0 else 0), 0)


## Which act it is: how many knots are cut.
func act() -> int:
	return 3 - knots_left()


func encore() -> bool:
	return scene == Scene.ENCORE and scene_left > 0.0


## Whether the cross still hangs, and holds the Puppeteer up with it.
func strung() -> bool:
	return phase == Phase.PLAY


func stands_in(net_id: int) -> String:
	return str((_roles.get(net_id, ["infantry"]) as Array)[0])


func cap() -> int:
	return TROUPE_CAP + TROUPE_EACH * hero_count() + 2 * act()


func troupe() -> int:
	var n := 0
	for z: Zombie in world.zombies:
		if z.is_alive() and z.type_id != "string_knot":
			n += 1
	return n


func opening_line() -> String:
	return ""


func over() -> bool:
	return false # (it ends the match itself)


func keeps_time() -> bool:
	return true


func first_light() -> float:
	return 0.0


func clock_words() -> String:
	return "Prologue" if phase == Phase.PROLOGUE else Game.clock(maxf(0.0, clock))


func won_by_me() -> bool:
	return phase == Phase.OVER and (Net.my_id() != boss) == heroes_won


func may_lie(at: Vector3) -> bool:
	return absf(at.x) < TitellaLand.HALF.x and at.z > TitellaLand.BACK and at.z < TitellaLand.HALF.y


# --- Falling, and coming back -------------------------------------------------------------------------------

func comes_back_in(peer: int) -> float:
	if is_boss(peer) or phase == Phase.OVER or gone.has(peer):
		return -1.0
	return BACK_IN if rules() or lights > 0 else -1.0


func is_out(peer: int) -> bool:
	return gone.has(peer)


## Away from the Puppeteer: the wings, the foyer, or the stalls.
func comes_back_at(_p: Player) -> Vector3:
	var from := body_of(boss)
	var best := Vector3.INF
	var far := -1.0
	for at: Vector3 in [Vector3(-20, 0, -13), Vector3(20, 0, -13), Vector3(-9, 0, 28), Vector3(9, 0, 28), Vector3(0, 0, 12), Vector3(-23, 0, 14), Vector3(23, 0, 14)]:
		var d := (at.distance_to(from.global_position) if from else 0.0) + randf() * 12.0
		if d > far:
			far = d
			best = Vector3(at.x, world.ground_at(at) + 0.05, at.z)
	return best


func fell(peer: int, _by: int) -> void:
	if phase == Phase.OVER:
		return
	if is_boss(peer):
		_end(true, "The Puppeteer is dead.")
		return
	hung.erase(peer)
	if armed == peer:
		say("disarmed")
	if boss == 0:
		return
	if lights > 0:
		lights -= 1
		say("out", [peer, lights])
	else:
		gone.append(peer)
		say("last", [peer])
	var t := body_of(peer)
	if t:
		_understudies.append({"peer": peer, "at": t.global_position, "left": 1.6})


## One of the troupe broken (PuppetMind.on_death, on the host).
func broken(z: Zombie) -> void:
	if z.type_id == "understudy" and _roles.has(z.net_id):
		say("relit", [z.position])
		_relight()


## A footlight lit again: whoever is out comes back on with it, else it burns for the next.
func _relight() -> void:
	if not gone.is_empty():
		var peer: int = gone.pop_front()
		say("back", [peer])
	elif lights < lights_most:
		lights += 1


# --- The host's part ----------------------------------------------------------------------------------------

func direct(delta: float) -> void:
	if not Net.active():
		return # (opened alone, by a test or a tool: an empty house)
	match phase:
		Phase.PROLOGUE: _prologue(delta)
		Phase.PLAY, Phase.FINALE: _play(delta)


func _prologue(_delta: float) -> void:
	var t := elapsed()
	var peers: Array = Net.roster.keys()
	peers.sort()
	if t >= CHOOSES_AT:
		var from := peers.filter(func(p: int) -> bool: return p != last_boss or peers.size() < 2)
		_choose(int(Net.roster.keys().filter(func(p: int) -> bool: return p in from).pick_random()) if _wanted == 0 else _wanted)
	elif t >= _hop:
		_hop = t + lerpf(0.28, 0.85, clampf((t - HOPS_FROM) / (CHOOSES_AT - HOPS_FROM), 0.0, 1.0))
		var others := peers.filter(func(p: int) -> bool: return p != spot)
		if not others.is_empty():
			say("spot", [others.pick_random()])


var _wanted := 0 # who it is to be (tests)


func _choose(peer: int) -> void:
	last_boss = peer
	say("chosen", [peer])
	lights_most = int(FOOTLIGHTS.get(hero_count(), 8))
	lights = lights_most
	clock = PLAY_TIME
	phase = Phase.PLAY
	for i in 3:
		_tie(i)


## A knot set in its place.
func _tie(i: int) -> void:
	var at: Vector3 = TitellaLand.KNOTS[i]
	at.y = world.ground_at(at)
	if not world.spawn_zombie("string_knot", at):
		return
	var z: Zombie = world.zombies.back()
	z.position = at
	z.max_hp = (KNOT_HP + KNOT_EACH * hero_count()) * Game.enemy_health()
	z.hp = z.max_hp
	_knots[i] = z


func _play(delta: float) -> void:
	clock -= delta
	scene_left = maxf(0.0, scene_left - delta)
	armed_left = maxf(0.0, armed_left - delta)
	lit_left = maxf(0.0, lit_left - delta)
	for i in 2:
		rest[i] = maxf(0.0, rest[i] - delta)
	if armed != 0 and armed_left <= 0.0:
		say("disarmed")
	for peer: int in hung.keys():
		hung[peer] = float(hung[peer]) - delta
		if float(hung[peer]) <= 0.0:
			hung.erase(peer)
	_watch_knots()
	_run_scene(delta)
	_run_tangles(delta)
	_run_scissors(delta)
	_bring_understudies(delta)
	_show_left -= delta
	if _show_left <= 0.0:
		_show_left = SHOW_EVERY / (0.7 + 0.3 * hero_count())
		if troupe() < cap() - 3:
			_send_on(_quiet_place())
	_bot_left -= delta
	if _bot_left <= 0.0:
		_bot_left = 0.4
		_bots_lend_a_hand()
	_see_if_over(delta)


func _watch_knots() -> void:
	for i in 3:
		if knot_left[i] <= 0.0:
			continue
		var z: Zombie = _knots[i]
		if z == null or not is_instance_valid(z):
			_tie(i)
		elif z.is_alive() and z.type_id == "string_knot":
			var now_left := clampf(z.hp / maxf(1.0, z.max_hp), 0.01, 1.0)
			if now_left < knot_left[i] - 0.004:
				if world.now - float(_warned.get(i, -99.0)) > 9.0:
					say("pulled", [i])
				_warned[i] = world.now
			knot_left[i] = now_left
		else:
			knot_left[i] = 0.0
			_knots[i] = null
			say("cut_knot", [i])
			if knots_left() == 0:
				phase = Phase.FINALE
				clock = maxf(clock, FINALE_TIME)
				say("falls")
			else:
				for k in 3: # the rest take the strain, and draw tight again
					if knot_left[k] > 0.0 and _knots[k] != null:
						(_knots[k] as Zombie).hp = (_knots[k] as Zombie).max_hp
						knot_left[k] = 1.0


func _run_scene(delta: float) -> void:
	if scene != Scene.SANDBAGS or _bags <= 0:
		return
	_bag_left -= delta
	if _bag_left > 0.0:
		return
	_bag_left = BAG_EVERY
	_bags -= 1
	var up := heroes().filter(func(t: Target) -> bool: return not t.dead)
	if up.is_empty():
		return
	var who: Target = up.pick_random()
	var at: Vector3 = who.global_position + who.velocity * Vector3(0.7, 0, 0.7)
	at = TitellaLand.keep_in(at)
	at.y = world.ground_at(at)
	say("bag", [at])
	Net.mist_seal(at, BAG_REACH, 0.0, BAG_TELL, BAG_DAMAGE * Game.enemy_damage(), -1, MistSeal.Style.QUAKE, 0.0)


func _run_tangles(delta: float) -> void:
	for n: Dictionary in _tangles.duplicate():
		n["left"] = float(n["left"]) - delta
		if float(n["left"]) > 0.0:
			continue
		_tangles.erase(n)
		var who := body_of(int(n["peer"]))
		if who == null or who.dead or hung.has(int(n["peer"])):
			continue
		var at: Vector3 = n["at"]
		if Vector2(who.global_position.x - at.x, who.global_position.z - at.z).length() > TANGLE_REACH or who.global_position.y > at.y + 2.4:
			continue
		var secs := TANGLE_TIME if hero_count() > 1 else TANGLE_ALONE
		hung[int(n["peer"])] = secs
		say("hung", [int(n["peer"]), who.global_position + Vector3.UP * 1.7, secs])


func _run_scissors(delta: float) -> void:
	if scissors >= 0:
		var at: Vector3 = TitellaLand.SCISSORS[scissors]
		for t: Target in heroes():
			if not t.dead and t.global_position.distance_to(at) < 1.9:
				say("armed", [world.peer_of(t)])
				armed_left = SCISSORS_TIME
				return
		return
	if armed != 0 or phase == Phase.FINALE:
		return
	_scissors_left -= delta
	if _scissors_left <= 0.0:
		_scissors_left = SCISSORS_EVERY
		say("scissors", [randi() % TitellaLand.SCISSORS.size()])


func _bring_understudies(delta: float) -> void:
	for u: Dictionary in _understudies.duplicate():
		u["left"] = float(u["left"]) - delta
		if float(u["left"]) > 0.0:
			continue
		_understudies.erase(u)
		var at := _free(u["at"])
		if world.spawn_zombie("understudy", at):
			var z: Zombie = world.zombies.back()
			say("stands_in", [z.net_id, str(Net.roster.get(u["peer"], {}).get("class", "infantry")), int(u["peer"])])


## Somewhere to stand near a place.
func _free(at: Vector3) -> Vector3:
	at = TitellaLand.keep_in(at)
	var to := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(at)))
	return Vector3(to.x, world.ground_at(to), to.z)


## Where the show itself sends somebody on: near a hero, and not on top of one.
func _quiet_place() -> Vector3:
	var up := heroes().filter(func(t: Target) -> bool: return not t.dead)
	if up.is_empty():
		return Vector3.INF
	var by: Vector3 = (up.pick_random() as Target).global_position
	for tries in 14:
		var a := randf() * TAU
		var at := TitellaLand.keep_in(by + Vector3(sin(a), 0, cos(a)) * randf_range(9.0, 16.0), 2.0)
		if world.grid.is_free(world.grid.to_cell(at)) and up.all(func(t: Target) -> bool: return t.global_position.distance_to(at) > 7.0):
			return Vector3(at.x, world.ground_at(at), at.z)
	return Vector3.INF


## The next on the bill, let down round a place.
func _send_on(at: Vector3) -> int:
	if at == Vector3.INF:
		return 0
	var kinds: Array = CAST[BILL[_bill % BILL.size()]]
	_bill += 1
	var sent := 0
	for k in kinds.size():
		if troupe() >= cap():
			break
		var a := TAU * k / kinds.size() + 0.5
		if world.spawn_zombie(str(kinds[k]), _free(at + Vector3(sin(a), 0, cos(a)) * 1.7)):
			sent += 1
	return sent


## What a bot would do with the button beside the minimap.
func _bots_lend_a_hand() -> void:
	for p: Player in Net.bot_pawns():
		if p.dead or p.strings or p.hoisted_left > 0.0:
			continue
		var caught := _hung_near(p)
		if caught != 0:
			asked("cut", [caught], p.net_id())
		elif boss != 0 and _lamp_near(p) >= 0 and rest[_lamp_near(p)] <= 0.0 and lit_left <= 0.0:
			asked("light", [_lamp_near(p)], p.net_id())


func _see_if_over(delta: float) -> void:
	if not Net.roster.has(boss):
		_end(true, "The Puppeteer has left the match.")
		return
	var left := heroes()
	if left.is_empty():
		_end(false, "There is nobody left to play with.")
	elif left.all(func(t: Target) -> bool: return gone.has(world.peer_of(t))):
		_taken = maxf(0.0, _taken) + delta
		if _taken > 1.2:
			_end(false, "The players have no lives left.")
	elif clock <= 0.0:
		_end(false, "The time ran out before the Puppeteer was killed.")
	else:
		_taken = -1.0


func _end(heroes_win: bool, why: String) -> void:
	if phase == Phase.OVER:
		return
	var who := str(Net.roster.get(boss, {}).get("name", "The Puppeteer"))
	say("over", [heroes_win])
	Net.finish("The players win" if heroes_win else "The Puppeteer wins", "%s\nThe Puppeteer was %s.\n%s" % [why, who, Net.score_lines()])


# --- What they ask for --------------------------------------------------------------------------------------

func asked(what: String, args: Array, peer: int) -> void:
	if phase != Phase.PLAY and phase != Phase.FINALE:
		return
	var who := body_of(peer)
	if who == null or who.dead:
		return
	if is_boss(peer):
		_boss_asked(what, args, who)
		return
	match what:
		"cut":
			var other := int(args[0])
			var t := body_of(other)
			if hung.has(other) and t and other != peer and t.global_position.distance_to(who.global_position) < CUT_REACH + 1.5:
				hung.erase(other)
				say("cut_down", [other, peer])
		"light":
			var i := clampi(int(args[0]), 0, 1)
			if rest[i] <= 0.0 and who.global_position.distance_to(LAMPS[i]) < LAMP_REACH + 1.5:
				rest[i] = LIGHT_REST
				lit_left = LIGHT_TIME
				say("lit", [i])


func _boss_asked(what: String, args: Array, who: Target) -> void:
	match what:
		"needle":
			say("needle", args)
		"raise":
			var at: Vector3 = args[0]
			if at.is_finite():
				_send_on(_free(at))
				say("raised", [_free(at)])
		"swap":
			var z := world.zombie_by_id(int(args[0]))
			if z and z.is_alive() and z.type_id in PuppetMind.KINDS and z.type_id != "string_knot":
				var was := z.position
				z.position = _free(args[1])
				say("swapped", [was, z.position])
		"tangle":
			var peer := int(args[0])
			var t := body_of(peer)
			if t and not t.dead and peer != boss and not hung.has(peer) and _tangles.size() < 3:
				var at := Vector3(t.global_position.x, world.ground_at(t.global_position), t.global_position.z)
				_tangles.append({"peer": peer, "at": at, "left": TANGLE_TELL})
				say("tangle", [at])
		"scene":
			if scene_left <= 0.0 and phase == Phase.PLAY or phase == Phase.FINALE and scene_left <= 0.0:
				_change(clampi(int(args[0]), 0, 2))
		"hauled":
			say("hauled", [float(args[0]), who.global_position])
			_relight()
			say("relit", [Vector3.INF])
		"snipped":
			say("snipped", [who.global_position])


func _change(to: int) -> void:
	say("scene", [to])
	match to:
		Scene.SANDBAGS:
			_bags = BAGS
			_bag_left = 0.6
		Scene.ENCORE:
			for z: Zombie in world.zombies:
				if z.is_alive() and z.type_id != "string_knot":
					z.hp = minf(z.max_hp, z.hp + z.max_hp * ENCORE_MENDS)
	if to != Scene.BLACKOUT:
		_send_on(_quiet_place())


# --- What everyone sees -------------------------------------------------------------------------------------

func said(what: String, args: Array) -> void:
	var me := world.player
	var i_am := me != null and me.strings != null
	match what:
		"spot":
			spot = int(args[0])
			AstraBeam.hear(world, "limelight", stage.over(spot), 0.0)
		"chosen": _crown(int(args[0]))
		"out":
			lights = int(args[1])
			AstraBeam.hear(world, "footlight_out", TitellaLand.footlight(lights, maxi(lights_most, 1)), 4.0)
			_tell("%s fell. Lives left: %d" % [_name(args[0]), lights], 2.6)
		"last":
			_tell("%s is out: there are no lives left" % _name(args[0]), 3.2)
		"relit":
			var at: Vector3 = args[0]
			if at.is_finite():
				world.fx_blast(at + Vector3.UP, 2.4, Color(1.0, 0.8, 0.4, 0.4))
				_tell("The Double is broken: you win a life back" if not i_am else "They broke the Double: they win a life back", 3.0)
			Sfx.play("footlight_on", 0.0)
		"back":
			gone.erase(int(args[0]))
			if int(args[0]) == Net.my_id() and me and me.dead:
				_called = world.now
				Net.call_back(1.2)
			elif rules():
				Net.call_bot_back(int(args[0]), 1.2)
		"stands_in":
			_roles[int(args[0])] = [str(args[1]), int(args[2])]
			if int(args[2]) == Net.my_id():
				_tell("A wooden Double of you fights for the Puppeteer.\nIf it is broken in time, you win a life back.", 4.5)
		"pulled":
			if i_am:
				_tell("They are cutting one of your knots!", 2.0)
		"cut_knot":
			var i := int(args[0])
			knot_left[i] = 0.0
			stage.knot_cut(i)
			AstraBeam.hear(world, "knot_snap", TitellaLand.KNOTS[i], 8.0)
			if knots_left() > 0:
				_tell("Knot cut! Knots left: %d" % knots_left(), 3.2)
		"falls":
			phase = Phase.FINALE
			stage.fall()
			_tell("All the knots are cut! Now kill the Puppeteer" if not i_am else "Your knots are cut: now you can die.\nStay alive until the time is up.", 5.0)
			if me and me.strings:
				me.strings.cut_loose()
			for p: Player in Net.bot_pawns():
				if p.strings:
					p.strings.cut_loose()
		"scissors":
			scissors = int(args[0])
			AstraBeam.hear(world, "scissors_ring", TitellaLand.SCISSORS[scissors], 4.0)
			if not i_am:
				_tell("Golden scissors have appeared: follow the golden mark", 3.0)
		"armed":
			scissors = -1
			armed = int(args[0])
			armed_left = SCISSORS_TIME
			var p := _mine(armed)
			if p:
				p._act({"do": "buff", "key": "scissors", "stat": "damage", "val": SCISSORS_POWER, "secs": SCISSORS_TIME}, {})
			AstraBeam.hear(world, "scissors_snip", stage.over(armed), 2.0)
			_tell("Golden scissors: %d%% more damage for %d s.\nHit the Puppeteer in the air to bring them down." % [int(SCISSORS_POWER * 100.0), int(SCISSORS_TIME)] if armed == Net.my_id() else "%s has the golden scissors: they can bring you down" % _name(armed) if i_am else "%s has the golden scissors" % _name(armed), 3.2)
		"disarmed":
			armed = 0
			armed_left = 0.0
		"lit":
			lit_by = int(args[0])
			lit_left = LIGHT_TIME
			rest[lit_by] = LIGHT_REST
			AstraBeam.hear(world, "limelight", LAMPS[lit_by], 6.0)
			_tell("A spotlight is on you: you take %d%% more damage" % roundi((LIGHT_HURTS - 1.0) * 100.0) if i_am else "Spotlight on the Puppeteer: %d%% more damage" % roundi((LIGHT_HURTS - 1.0) * 100.0), 2.6)
		"tangle":
			stage.tangle(args[0])
			AstraBeam.hear(world, "tangle_drop", args[0], 2.0)
		"hung":
			var peer := int(args[0])
			hung[peer] = float(args[2])
			var p := _mine(peer)
			if p:
				p.hoist(args[1], float(args[2]))
			AstraBeam.hear(world, "tangle_pull", args[1], 4.0)
			if peer != Net.my_id() and not i_am:
				_tell("%s is tied up by the threads. Go and cut them loose!" % _name(peer), 2.6)
		"cut_down":
			var peer := int(args[0])
			hung.erase(peer)
			var p := _mine(peer)
			if p:
				p.unhoist("Cut loose!")
			var at := stage.over(peer)
			AstraBeam.hear(world, "scissors_snip", at, 2.0)
		"needle": stage.needle(args[0], args[1], int(args[2]))
		"raised":
			AstraBeam.hear(world, "troupe_raise", args[0], 4.0)
		"swapped":
			for at: Vector3 in args:
				world.fx_mist(at + Vector3.UP, 1.3)
			AstraBeam.hear(world, "thread_swap", args[1], 2.0)
		"scene": _open(int(args[0]))
		"bag": stage.bag(args[0], BAG_TELL)
		"hauled":
			away = float(args[0])
			stage.hauled(float(args[0]))
			AstraBeam.hear(world, "puppeteer_hurt", args[1], 8.0)
			_tell("Puppeteer beaten back for %d s: you win a life back" % int(args[0]) if not i_am else "Beaten back: they win a life back", 3.2)
		"snipped":
			world.fx_blast((args[0] as Vector3) + Vector3.UP * 2.0, 2.0, Color(1.0, 0.85, 0.4, 0.4))
			AstraBeam.hear(world, "thread_cut", args[0], 6.0)
		"over":
			phase = Phase.OVER
			heroes_won = bool(args[0])
			stage.close(heroes_won)


## A light falls on one, and the threads take them.
func _crown(peer: int) -> void:
	if boss == peer:
		return
	boss = peer
	spot = 0
	phase = Phase.PLAY
	if lights_most == 0:
		lights_most = int(FOOTLIGHTS.get(hero_count(), 8))
		lights = lights_most
	for other: int in Net.roster:
		Net.roster[other]["team"] = 1 if other == peer else 0
	for t: Target in world.players:
		t.puppeteer = world.peer_of(t) == peer
		if t is Avatar:
			(t as Avatar).wear_mask(t.puppeteer)
	for p: Player in world.local_players():
		if p.net_id() == peer:
			p.strings = Puppeteer.new(p, self)
			p.strings.begin()
			stage.hauled(Puppeteer.ENTRANCE)
	Sfx.play("puppeteer_laugh", 2.0)
	brief_left = BRIEF_TIME


func _open(to: int) -> void:
	scene = to
	scene_left = [BLACKOUT_TIME, BAGS * BAG_EVERY + BAG_TELL, ENCORE_TIME][to]
	Sfx.play(["scene_dark", "scene_bags", "scene_encore"][to], 2.0)
	_tell(["Blackout: only the Puppeteer can see well", "Sandbags are falling: keep moving", "Encore: the puppets are healed, and faster"][to], 2.8)


func _name(peer: Variant) -> String:
	return str(Net.roster.get(int(peer), {}).get("name", "Someone"))


func _tell(text: String, secs: float) -> void:
	if world.director:
		world.director.local_banner(text, secs)


## This phone's own body for that player: its player, or one of the host's bots.
func _mine(peer: int) -> Player:
	for p: Player in world.local_players():
		if p.net_id() == peer:
			return p
	return null


# --- Every phone, every frame -------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if phase == Phase.PROLOGUE and rules() and Net.active():
		for p: Player in world.local_players():
			_warm_up(p)
	elif phase == Phase.PROLOGUE:
		_warm_up(world.player)
	if not rules():
		clock -= delta if phase != Phase.PROLOGUE else 0.0
		scene_left = maxf(0.0, scene_left - delta)
		armed_left = maxf(0.0, armed_left - delta)
		lit_left = maxf(0.0, lit_left - delta)
		for i in 2:
			rest[i] = maxf(0.0, rest[i] - delta)
		for peer: int in hung.keys():
			hung[peer] = float(hung[peer]) - delta
			if float(hung[peer]) <= 0.0:
				hung.erase(peer)
	away = maxf(0.0, away - delta)
	brief_left = maxf(0.0, brief_left - delta)
	note_knots()
	_shade(delta)


## They all come on knowing something of their trade: a few points to spend while the light goes round.
func _warm_up(p: Player) -> void:
	if p and Net.active() and p.level < START_LEVEL and not p.has_meta("warmed"):
		p.set_meta("warmed", true)
		p.start_at_level(START_LEVEL)


## The blackout: the moon and the lamps go. Whoever ordered it sees through it.
func _shade(delta: float) -> void:
	var dark := 1.0 if scene == Scene.BLACKOUT and scene_left > 0.0 and phase != Phase.OVER else 0.0
	if world.player and world.player.strings:
		dark *= 0.35
	var was := _dark
	_dark = move_toward(_dark, dark, delta * 2.2)
	if was == _dark:
		return
	world.shade_ambient = lerpf(1.0, 0.16, _dark)
	world.shade_moon = lerpf(1.0, 0.05, _dark)
	world.shade_fog = lerpf(1.0, 9.0, _dark)
	world.shade_fog_colour = Color(0.012, 0.01, 0.022, _dark)
	world.apply_shade()


## How bright the lamps of the house are (PuppetStage).
func lamplight() -> float:
	return 1.0 - 0.9 * _dark


func state() -> Array:
	return [phase, boss, clock, lights, lights_most, knot_left, scene, scene_left, armed, armed_left, scissors, lit_by, lit_left, rest, hung, gone]


func follow(s: Array) -> void:
	if int(s[1]) != 0 and boss == 0:
		_crown(int(s[1])) # (whoever came in late, to watch)
	if phase != Phase.OVER:
		phase = int(s[0]) as Phase
	clock = s[2]
	lights = s[3]
	lights_most = s[4]
	knot_left.assign(s[5])
	scene = s[6]
	scene_left = s[7]
	armed = s[8]
	armed_left = s[9]
	scissors = s[10]
	lit_by = s[11]
	lit_left = s[12]
	rest.assign(s[13])
	hung = s[14]
	gone = s[15]
	if gone.has(Net.my_id()) and world.now - _called > 2.0:
		Net.stay_down()


# --- The button beside the minimap --------------------------------------------------------------------------

func _hung_near(p: Player) -> int:
	for peer: int in hung:
		var t := body_of(peer)
		if t and t != p and peer != p.net_id() and Vector2(t.global_position.x - p.global_position.x, t.global_position.z - p.global_position.z).length() < CUT_REACH:
			return peer
	return 0


func _lamp_near(p: Player) -> int:
	for i in 2:
		if p.global_position.distance_to(LAMPS[i]) < LAMP_REACH:
			return i
	return -1


func button(p: Player) -> Array:
	if p.strings or p.dead or boss == 0:
		return []
	if _hung_near(p) != 0:
		return ["scissors", "Cut them loose"]
	if _lamp_near(p) >= 0 and phase == Phase.PLAY:
		return ["limelight", "Spotlight on the Puppeteer"]
	return []


func button_ready(p: Player) -> bool:
	return _hung_near(p) != 0 or _lamp_near(p) >= 0 and rest[_lamp_near(p)] <= 0.0


func button_wait(p: Player) -> Vector2:
	var i := _lamp_near(p)
	return Vector2(rest[i], LIGHT_REST) if i >= 0 and _hung_near(p) == 0 else Vector2.ZERO


func press(p: Player) -> void:
	if not button_ready(p):
		return
	if _hung_near(p) != 0:
		ask("cut", [_hung_near(p)])
	elif _lamp_near(p) >= 0:
		ask("light", [_lamp_near(p)])


# --- What is drawn over it ----------------------------------------------------------------------------------

const LAMP_TONE := Color(1.0, 0.76, 0.36)
const THREAD_TONE := Color(1.0, 0.4, 0.34)


func draw_state(h: Hud, s: Vector2, top: float) -> float:
	if phase == Phase.PROLOGUE:
		h._centered("The light is choosing who will be the Puppeteer", Vector2(s.x * 0.5, top + 14.0), h.HUD_TEXT, LAMP_TONE)
		return top + 30.0
	var mine := h.player.strings
	const W := 340.0
	var x := s.x * 0.5 - W * 0.5
	Ink.style_box(h.pen, h._backing, Rect2(x, top, W, 92.0))
	# The lives they share, and the three knots.
	h._sign(Icons.glyph("heart"), Rect2(x + 10.0, top + 7.0, 28.0, 28.0), Color.WHITE if lights > 0 else Color(1, 1, 1, 0.4))
	h._text("Lives: %d" % lights, Vector2(x + 44.0, top + 28.0), h.HUD_TEXT, UiTheme.BONE if lights > 1 else THREAD_TONE)
	for i in 3:
		var at := Vector2(x + W - 104.0 + i * 38.0, top + 21.0)
		var left := knot_left[i]
		Ink.circle(h.pen, at, 15.0, Color(0.05, 0.04, 0.06, 0.95) if left > 0.0 else Color(0.16, 0.4, 0.3, 0.9))
		h._sign(Icons.glyph("string_knot"), Rect2(at - Vector2.ONE * 10.5, Vector2.ONE * 21.0), Color.WHITE if left > 0.0 else Color(1, 1, 1, 0.35))
		if left > 0.0:
			Ink.arc(h.pen, at, 13.8, -PI * 0.5, -PI * 0.5 + TAU * left, 24, THREAD_TONE, 3.0, true)
		else: # cut: a tick
			h.pen.draw_polyline(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(-1.5, 5), at + Vector2(7, -6)]), Color(0.7, 1.0, 0.8), 3.0, true)
	_fitted(h, goal_now(mine != null), Vector2(s.x * 0.5, top + 48.0), W - 16.0, LAMP_TONE)
	var bar := Rect2(x + 10.0, top + 64.0, W - 20.0, 20.0)
	if mine:
		mine.draw_thread(h, bar)
	else:
		h._bar(bar, health_of(body_of(boss)), Color(0.72, 0.16, 0.2) if away <= 0.0 else Color(0.36, 0.32, 0.36))
		h._text("The Puppeteer" if away <= 0.0 else "Beaten back: here again in %d s" % ceili(away), bar.position + Vector2(8, 15), h.HUD_SMALL - 1, Color.WHITE)
	_draw_brief(h, s, top + 100.0)
	return top + (322.0 if brief_left > 0.4 and phase == Phase.PLAY else 96.0) # (what is said in the middle stays clear of it)


## What there is to do now, for whoever holds the threads or for the rest.
func goal_now(for_boss: bool) -> String:
	if phase == Phase.FINALE:
		return "Your knots are cut: stay alive" if for_boss else "Now kill the Puppeteer"
	if for_boss:
		return "Kill them until no lives are left"
	return "Cut the knots: %d left" % knots_left() if knots_left() > 1 else "Cut the last knot"


func _fitted(h: Hud, words: String, centre: Vector2, room: float, col: Color, most := 20) -> void:
	var fs := most
	while fs > 13 and h.font.get_string_size(Lingo.say(words), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	h._centered(words, centre, fs, col)


func health_of(t: Target) -> float:
	if t == null or t.dead:
		return 0.0
	return (t as Avatar).hp_fraction if t is Avatar else (t as Player).hp / maxf(1.0, (t as Player).max_hp()) if t is Player else 0.0


## Who is who and how each side wins, in three lines, as the match begins: it stays long enough to be read, and goes.
const BRIEF_TIME := 13.0
func brief(for_boss: bool) -> Array:
	if for_boss:
		return ["You are the Puppeteer", [
			["skull", "Kill the others until they have no lives left", "They share %d lives. Each death takes one." % lights_most],
			["clock", "Or hold out until the time is up", "At the end of the clock, you win."],
			["string_knot", "Protect your three knots", "While one of them holds, you cannot die."]]]
	return ["%s is the Puppeteer" % _name(boss), [
		["string_knot", "1. Cut the three knots", "Follow the red marks. Until then the Puppeteer cannot die."],
		["puppeteer", "2. Then kill the Puppeteer", "Before the time is up."],
		["heart", "You share %d lives" % lights_most, "Run out of them and the Puppeteer wins."]]]


func _draw_brief(h: Hud, s: Vector2, top: float) -> void:
	if brief_left <= 0.0 or phase != Phase.PLAY:
		return
	var said_now := brief(h.player.strings != null)
	var fade := clampf(brief_left * 1.6, 0.0, 1.0) * clampf((BRIEF_TIME - brief_left) * 3.0, 0.0, 1.0)
	# The Puppeteer has a button more, high on the right: the card keeps to its left.
	var wide := 500.0 if h.player.strings else 560.0
	var r := Rect2(minf(s.x * 0.5 - wide * 0.5, s.x - 410.0 - wide) if h.player.strings else s.x * 0.5 - wide * 0.5, top, wide, 218.0)
	var room := wide - 86.0
	h.pen.draw_set_transform(Vector2(0, (1.0 - fade) * -14.0))
	h.pen.draw_rect(r, Color(0.05, 0.035, 0.06, 0.88 * fade))
	h.pen.draw_rect(Rect2(r.position, Vector2(wide, 4.0)), Color(LAMP_TONE, fade))
	_fitted(h, said_now[0], Vector2(r.get_center().x, top + 26.0), wide - 30.0, Color(LAMP_TONE, fade), 28)
	for i in 3:
		var line: Array = (said_now[1] as Array)[i]
		var y := top + 50.0 + i * 55.0
		h._sign(Icons.glyph(line[0]), Rect2(r.position.x + 16.0, y, 42.0, 42.0), Color(1, 1, 1, fade))
		_line_in(h, line[1], Vector2(r.position.x + 72.0, y + 18.0), room, h.HUD_TEXT, Color(UiTheme.BONE, fade))
		_line_in(h, line[2], Vector2(r.position.x + 72.0, y + 39.0), room, h.HUD_SMALL, Color(UiTheme.ASH, fade))
	h.pen.draw_set_transform(Vector2.ZERO)


## A line that starts at the left and never leaves its card, in either language.
func _line_in(h: Hud, words: String, at: Vector2, room: float, fs: int, col: Color) -> void:
	words = Lingo.say(words)
	var w := h.font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	h._text(words, at, fs if w <= room else int(fs * room / w), col)


## Over their heads, always: the health of the players for the Puppeteer, and the Puppeteer's for whoever can see them.
func _draw_healths(h: Hud) -> void:
	var p := h.player
	var cam := p.camera
	var scale := h.size / Vector2(h.get_viewport().get_visible_rect().size)
	for t: Target in world.players:
		if t.dead or not shows_health_of(t) or t is Avatar and (t as Avatar).is_unseen():
			continue
		if not p.strings and not _in_sight(p, t):
			continue
		var over := t.global_position + Vector3.UP * (2.35 if p.strings else 2.75)
		if cam.is_position_behind(over):
			continue
		var at := cam.unproject_position(over) * scale
		if p.strings: # one plate each: the class, the health, the name
			at = h.clear(at, 62.0)
			var cls := str(Net.roster.get(world.peer_of(t), {}).get("class", "infantry"))
			var r := Rect2(at + Vector2(-28.0, -5.0), Vector2(76.0, 10.0))
			_health(h, r, t, false)
			h._medal(at + Vector2(-42.0, 0.0), 14.0, ClassDefs.icon(cls), Color(1.0, 0.7, 0.5))
			_fitted(h, _name(world.peer_of(t)), at + Vector2(10.0, 21.0), 116.0, Color(1.0, 0.86, 0.76), h.HUD_SMALL)
		else: # (clear of the mark on the Puppeteer)
			_health(h, Rect2(at + Vector2(-58.0, -36.0), Vector2(116.0, 11.0)), t, away > 0.0)
			h._centered(_name(world.peer_of(t)), at + Vector2(0, -47.0), h.HUD_SMALL, Color(1.0, 0.86, 0.76))


func _health(h: Hud, r: Rect2, t: Target, gone_now: bool) -> void:
	h.pen.draw_rect(r.grow(2.0), Color(0, 0, 0, 0.75))
	h.pen.draw_rect(Rect2(r.position, Vector2(r.size.x * health_of(t), r.size.y)), Color(0.45, 0.42, 0.45) if gone_now else Color(0.85, 0.2, 0.16))


## Whoever stands on the other side from this phone.
func shows_health_of(t: Target) -> bool:
	return boss != 0 and t != world.player and (world.player.strings != null) != (world.peer_of(t) == boss)


var _sight_at := -9.0
var _sight := false
func _in_sight(p: Player, t: Target) -> bool:
	if lit_left > 0.0:
		return true
	if world.now - _sight_at > 0.2:
		_sight_at = world.now
		_sight = world.has_line_of_sight(p.camera.global_position, t.global_position + Vector3.UP)
	return _sight


func chips(p: Player) -> Array:
	var out: Array = []
	if scene_left > 0.0 and scene >= 0:
		out.append([SCENE_WORDS[scene], SCENE_ICONS[scene], THREAD_TONE])
	if armed != 0 and armed == p.net_id():
		out.append(["Golden scissors: %d s" % ceili(armed_left), "scissors", LAMP_TONE])
	if p.strings:
		if lit_left > 0.0:
			out.append(["In the spotlight", "limelight", LAMP_TONE])
		if phase == Phase.FINALE:
			out.append(["You cannot fly", "thread_zip", THREAD_TONE])
	return out


func draw_marks(h: Hud) -> void:
	var p := h.player
	if p.dead or boss == 0 or phase == Phase.OVER:
		return
	_draw_healths(h)
	if p.strings:
		for i in 3:
			if knot_left[i] > 0.0 and world.now - _seen_pulled[i] < 5.0:
				AstraHud._mark(h, _above_knot(i), "string_knot", THREAD_TONE, "", true)
		return
	for i in 3:
		if knot_left[i] > 0.0 and _above_knot(i).distance_to(p.global_position) > 6.0:
			AstraHud._mark(h, _above_knot(i), "string_knot", THREAD_TONE, "CUT THE KNOT", true)
	for z: Zombie in world.zombies:
		if z.type_id == "understudy" and z.is_alive():
			AstraHud._mark(h, z.position + Vector3.UP * 2.7, "understudy", LAMP_TONE, "BREAK IT", true)
	if scissors >= 0:
		AstraHud._mark(h, (TitellaLand.SCISSORS[scissors] as Vector3) + Vector3.UP * 1.6, "scissors", LAMP_TONE, "SCISSORS", true)
	for peer: int in hung:
		var t := body_of(peer)
		if t and t != p:
			AstraHud._mark(h, t.global_position + Vector3.UP * 2.4, "tangle", THREAD_TONE, "CUT THEM LOOSE", true)
	var him := body_of(boss)
	if him and not him.dead:
		var sure := lit_left > 0.0 or phase == Phase.FINALE
		if sure or _dark < 0.5 and world.has_line_of_sight(p.eye_position(), him.eye_position()):
			AstraHud._mark(h, him.global_position + Vector3.UP * 2.9, "puppeteer", LAMP_TONE if lit_left > 0.0 else THREAD_TONE, "", sure)


var _seen_pulled: Array[float] = [-99.0, -99.0, -99.0]
var _seen_left: Array[float] = [1.0, 1.0, 1.0]


func _above_knot(i: int) -> Vector3:
	return (TitellaLand.KNOTS[i] as Vector3) + Vector3.UP * 3.6


func note_knots() -> void:
	for i in 3:
		if knot_left[i] < _seen_left[i] - 0.004:
			_seen_pulled[i] = world.now
		_seen_left[i] = knot_left[i]


# --- The chart ----------------------------------------------------------------------------------------------

func draw_land(panel: MapPanel) -> void:
	AlhoraNight._block(panel, Rect2(-30, -32, 60, 72), Color(0.2, 0.15, 0.15))
	AlhoraNight._block(panel, Rect2(-14, -30, 28, 24), Color(0.5, 0.34, 0.2)) # the stage
	AlhoraNight._block(panel, TitellaLand.PIT, Color(0.1, 0.08, 0.09))
	AlhoraNight._block(panel, Rect2(-13.4, 3.6, 26.8, 18.0), Color(0.42, 0.1, 0.12)) # the stalls
	for side: float in [-1.0, 1.0]:
		AlhoraNight._block(panel, Rect2(18.0 if side > 0.0 else -30.0, -4.5, 12.0, 34.5), Color(0.34, 0.2, 0.2))
	AlhoraNight._block(panel, Rect2(-30, 24.9, 60, 15.0), Color(0.36, 0.33, 0.31))
	for r: Rect2 in [Rect2(-30.5, -32.5, 61, 73), Rect2(-30, -6.4, 15.4, 0.8), Rect2(14.6, -6.4, 15.4, 0.8), Rect2(-18.4, 24.2, 16.0, 0.8), Rect2(2.4, 24.2, 16.0, 0.8)]:
		AlhoraNight._edge(panel, r, Color(0.8, 0.66, 0.42), 1.6)


func draw_map(panel: MapPanel) -> void:
	for i in 3:
		if knot_left[i] > 0.0:
			_pin(panel, TitellaLand.KNOTS[i], "string_knot", THREAD_TONE)
	var me := world.player
	if scissors >= 0 and me and not me.strings:
		_pin(panel, TitellaLand.SCISSORS[scissors], "scissors", LAMP_TONE)
	var him := body_of(boss)
	if him and me and not me.strings and not him.dead and (lit_left > 0.0 or phase == Phase.FINALE):
		_pin(panel, him.global_position, "puppeteer", THREAD_TONE)


static func _pin(panel: MapPanel, at: Vector3, icon: String, col: Color) -> void:
	var p := panel.spot(at)
	var r := 9.0 if panel.follow else 13.0
	Ink.circle(panel.pen, p, r, Color(0.06, 0.04, 0.06, 0.95))
	Ink.arc(panel.pen, p, r, 0.0, TAU, 20, col, 1.6, true)
	panel.pen.draw_texture_rect(Icons.glyph(icon), Rect2(p - Vector2.ONE * r * 0.75, Vector2.ONE * r * 1.5), false)


# --- Bots ---------------------------------------------------------------------------------------------------

## The knot they go for together: the nearest to where they are.
func _knot_for(p: Player) -> int:
	var best := -1
	var near := INF
	var middle := Vector3.ZERO
	var n := 0
	for t: Target in heroes():
		if not t.dead:
			middle += t.global_position
			n += 1
	middle = middle / n if n > 0 else p.global_position
	for i in 3:
		if knot_left[i] > 0.0:
			var d := middle.distance_to(TitellaLand.KNOTS[i]) - (6.0 if knot_left[i] < 0.98 else 0.0)
			if d < near:
				near = d
				best = i
	return best


func errand(p: Player) -> Vector3:
	if phase == Phase.PROLOGUE or p.strings:
		return Vector3.INF
	for peer: int in hung:
		var t := body_of(peer)
		if t and t != p and t.global_position.distance_to(p.global_position) < 24.0:
			return Vector3(t.global_position.x, world.ground_at(t.global_position), t.global_position.z)
	if scissors >= 0 and (TitellaLand.SCISSORS[scissors] as Vector3).distance_to(p.global_position) < 22.0:
		return TitellaLand.SCISSORS[scissors]
	if phase == Phase.FINALE:
		var him := body_of(boss)
		return him.global_position if him else Vector3.INF
	var i := _knot_for(p)
	if i < 0:
		return Vector3.INF
	var at: Vector3 = TitellaLand.KNOTS[i]
	var a := p.net_id() * 1.9
	return at + Vector3(sin(a), 0, cos(a)) * 2.4


func urgent(p: Player) -> bool:
	if p.strings:
		return false
	if phase == Phase.PLAY and p.hp > p.max_hp() * 0.5:
		return true # (the knots before whatever lies about)
	return hung.keys().any(func(peer: int) -> bool:
		var t := body_of(peer)
		return peer != p.net_id() and t != null and t.global_position.distance_to(p.global_position) < 24.0)
