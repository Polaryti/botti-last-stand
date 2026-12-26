class_name TornadaWar
extends AstraWar
## The fight for Tornada (docs/TORNADA.md), on the host or a phone alone; the others follow what it sends. It is a
## conquest (AstraWar) turned about: some of it is still yours, and they come for that.
##   Coming home    the first battle of a siege begins aboard the Lauds, over the city with every lamp lit. The sky
##                  opens; she is hit; she comes down through the station's roof, and you with her.
##   The front      six districts, each the Empire's or theirs (owned). Theirs is taken as any region is: three dampers,
##                  and its standard. They march on yours from the district beside it, and it is lost if nobody holds it.
##   The faces      a district shows who holds it (TornadaFaces).
##   Crown Hill     is yours from the first. They go for it once hardly anything else is, and with it the match is lost.
##   The Overture   comes out of the hole once OPEN_AT of the six are yours, or at OVERTURE_BY whatever is: a train that
##                  shells the city. Break its three boilers, and Marshal Karrag gets down to see to you himself.
##   The siege      (Game.siege) the front is remembered: a battle won leaves it where it stood, and the next begins from
##                  there. Won with all six yours, the city is free, and the next siege is harder. One lost changes
##                  nothing of it.

const OVERTURE_BY := 600.0 # seconds of the war itself, however it goes
const OVERTURE_SOONEST := 150.0 # and not before, where a battle begins with five of the six: time to go for the last
const OVERTURE_WARN := 12.0 # from the whistle to its setting out
const MARCH_EVERY := 105.0
const MARCH_ALONE := 150.0
const MARCH_FIRST := 75.0
const MARCH_LOSE := 45.0 # seconds they need at a standard with nobody by
const MARCH_LOSE_ALONE := 80.0
const MARCH_STRAY := 60.0
const HILL_AT := 1 # they go for Crown Hill once no more than this many of the six are yours
const HOLDERS := 1 # soldiers of the Navy at a standard they come for
const HOLDERS_ALONE := 2
const SQUAD_HERE := 1 # and with you, however many you are (Mario: "Fewer allies and more enemies")
const CROWD_HERE := 6 # more of theirs at once than in other lands
const MARKET_MENDS := 0.012 # of one's health a second, in any district of yours
const ARSENAL_MORE := 2 # soldiers
const DAMPED := 16.0 # metres round a damper
const DAMP_SLOW := 0.5
const TRAM_NEAR := 9.0 # of a standard: the stop
const TRAM_EVERY := 25.0
const SIEGE_HARDER := 0.14 # health and blows of theirs, for each city freed before
const BATTLE_HARDER := 0.05
const TRAIN_SHELLS := 8.5 # seconds between two salvos
const TRAIN_HANDS := 17.0
const FREED_DOUBLOONS := 150
const FREED_XP := 600
## The way home, in seconds.
const TEAR_AT := 9.0
const HIT_AT := 13.0
const FALL_AT := 25.0
const DOWN_AT := 31.0
const FLOCKS := [[12.0, 4], [16.0, 4], [20.5, 4]]

const GIFTS_HERE := ["You come back here, and supplies land every %d s" % int(QUAY_SUPPLY), "You heal %s%% of your health a second in any district of yours" % "1.2",
	"Everyone hits %d%% harder, and the tram runs" % int(FOUNDRY_MORE * 100.0), "Call a broadside where you look, every %d s" % int(BROADSIDE_EVERY),
	"%d more soldiers go with you" % ARSENAL_MORE, "Mist and abilities come back %d%% faster" % int(ORCHARD_FASTER * 100.0), "Tornada holds"]
## Who holds each district while it is theirs: [kind, how many alone].
const FERRALS := [
	[["hyena_grenadier", 4], ["boar_bulwark", 3], ["wolf_reaver", 4], ["weasel_sapper", 3]],
	[["hyena_grenadier", 5], ["weasel_sapper", 5], ["boar_bulwark", 2], ["badger_engineer", 1], ["wolf_reaver", 1]],
	[["badger_engineer", 2], ["ox_breacher", 2], ["boar_bulwark", 4], ["hyena_grenadier", 4], ["weasel_sapper", 2]],
	[["hare_marksman", 4], ["iron_rook", 6], ["hyena_grenadier", 4], ["badger_engineer", 1]],
	[["boar_bulwark", 4], ["ox_breacher", 3], ["hyena_grenadier", 4], ["badger_engineer", 1], ["wolf_reaver", 2]],
	[["hare_marksman", 4], ["wolf_reaver", 4], ["weasel_sapper", 4], ["hyena_grenadier", 2]],
	[["ox_breacher", 2], ["boar_bulwark", 3], ["hyena_grenadier", 4], ["wolf_reaver", 2]],
]
const MARCHERS: Array[String] = ["hyena_grenadier", "boar_bulwark", "weasel_sapper", "hyena_grenadier", "hare_marksman", "ox_breacher", "boar_bulwark", "wolf_reaver", "badger_engineer", "wolf_reaver"]
const CAPTAINS: Array[String] = ["land_crawler", "quartermistress"]
const BOILERS: Array[float] = [15.2, 4.0, -7.2] # where each stands along the Avenue: before its wagon

var train: TornadaTrain
var trams: TornadaTram
var overture_at := -1.0 # when the whistle went, or below 0
var gone_at := -1.0 # and when it was sent back
var boilers := 0 # which of them are out (bits)
var down_at := DOWN_AT # when the Lauds is on the ground
var war_from := 0.0
var battle := 1
var round_ := 1 # how many times the city has been fought for, this one included
var marshal_out := false
var tram_ready := 0.0
var _landed := {} # players set down out of the wreck
var _flock_n := 0
var _raised := 0 # which boilers have a body (bits)
var _shells := 6.0
var _hands := 8.0
var _captain := 0
var _blared := false
var _torn := false
var _damped := false
var _hit_n := 0
var _shut_told := false


func _ready() -> void:
	var front: Dictionary = Game.siege
	battle = clampi(int(front.get("battle", 1)), 1, 99)
	round_ = clampi(int(front.get("round", 1)), 1, 99)
	super()
	train = TornadaTrain.new(world)
	world.add_child(train)
	trams = TornadaTram.new(world)
	world.add_child(trams)
	chosen = TornadaLand.AVENUE
	chosen_at = 0.0
	if deciding():
		_lay_front(int(front.get("held", 0)))
		if battle > 1: # the city is as it was left: nobody comes home twice
			down_at = 0.0
	else:
		_lay_front(0)
	_was_owned.assign(owned)
	for i in land.count:
		world.faces.stand(i, TornadaFaces.OURS if owned[i] else TornadaFaces.THEIRS)
	if phase == Phase.WAR: # (the Sandbox)
		_wreck()


func _lay_front(held: int) -> void:
	for i in land.count:
		owned[i] = i == land.capital or held & (1 << i) != 0
		hold[i] = 1.0 if owned[i] else 0.0
		broken[i] = 7 if owned[i] else 0


func _raise_hazards() -> void:
	pass


func garrison(i: int) -> Array:
	return FERRALS[i]


func gift(i: int) -> String:
	return str(GIFTS_HERE[i])


## Nobody goes for the capital here: it is theirs that comes to the city.
func open() -> bool:
	return false


func might() -> Vector2:
	var more := 1.0 + SIEGE_HARDER * (round_ - 1) + BATTLE_HARDER * mini(battle - 1, 5)
	var by := Vector2(more, 1.0 + (more - 1.0) * 0.6)
	return by if struck_back() else by * Vector2(ALONE_HP, ALONE_DAMAGE)


func crowd() -> int:
	return super() + CROWD_HERE


func squad_size() -> int:
	return SQUAD_HERE + (ARSENAL_MORE if has("squad") else 0)


func home_region(from: Vector3) -> int:
	return super(from) if owned_count() > 0 else land.capital


## What there is to go for from here: the Marshal, a boiler, a district they are in, else the nearest of theirs.
func next_step(from: Vector3) -> Vector3:
	if boss and is_instance_valid(boss) and boss.is_alive():
		return boss.position
	if train_here():
		for k in 3:
			if boilers & (1 << k) == 0:
				return boiler_at(k)
	if strike >= 0 and strike_on:
		return standard_at(strike)
	var here := land.region_at(from, 4.0)
	if here >= 0 and here != land.capital and not owned[here]:
		return super(from)
	var near := Vector3.INF
	for i in land.ring:
		if not owned[i] and standard_at(i).distance_to(from) < near.distance_to(from):
			near = standard_at(i)
	return near


# --- Coming home ------------------------------------------------------------------------------------------------------------

func may_leap(_p: Player) -> bool:
	return false


## In from the sea over the lit roofs; then hit, nose down, and across the square on her side.
func flagship_at(t: float) -> Transform3D:
	var o := TornadaLand.outward(TornadaLand.AVENUE)
	var out := Vector3(o.x, 0, o.y)
	var side := Vector3(o.y, 0, -o.x)
	var wreck2 := TornadaLand.place(TornadaLand.AVENUE, TornadaLand.WRECK.x, TornadaLand.WRECK.z)
	var wreck := Vector3(wreck2.x, 4.0, wreck2.y)
	if t >= down_at:
		return Transform3D(Basis.IDENTITY, Vector3(0, -320, 0))
	var glide := func(s: float) -> Vector3:
		var k := s / FALL_AT
		return out * lerpf(-150.0, 62.0, k) + side * (lerpf(70.0, -78.0, k) + 26.0 * sin(k * PI)) + Vector3.UP * (64.0 - 14.0 * k + sin(s * 0.5) * 1.2)
	var at: Vector3 = glide.call(minf(t, FALL_AT))
	var ahead: Vector3 = glide.call(minf(t, FALL_AT) + 0.5)
	var nose := 0.0
	var roll := 0.0
	if t > FALL_AT:
		var k := clampf((t - FALL_AT) / (DOWN_AT - FALL_AT), 0.0, 1.0)
		var from: Vector3 = glide.call(FALL_AT)
		at = from.bezier_interpolate(from + side * -34.0, wreck + Vector3.UP * 30.0 - side * 40.0, wreck, k * k * (1.6 - 0.6 * k))
		ahead = at + (wreck - from).normalized().lerp(side, 0.3)
		nose = 0.42 * smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.85, 1.0, k))
		roll = -0.34 * smoothstep(0.1, 0.8, k)
	elif t > HIT_AT:
		roll = sin((t - HIT_AT) * 2.1) * 0.05 * exp(-(fposmod(t - HIT_AT, 4.0)))
	var way := (ahead - at) * Vector3(1, 0.2, 1)
	return Transform3D(Basis.looking_at(-(way.normalized() if way.length() > 0.01 else Vector3.FORWARD), Vector3.UP) * Basis(Vector3.RIGHT, nose) * Basis(Vector3.BACK, roll), at)


func gunship_at(t: float) -> Transform3D:
	return CampanaWar.orbit(t, Vector3(0, 74, 0), 92.0, 92.0, 0.035, 1.2)


func _tick_flight(delta: float) -> void:
	var t := elapsed()
	if t < down_at:
		for p: Player in world.local_players():
			if not _placed.has(p) and not p.dead:
				_placed[p] = true
				var k := _placed.size() - 1 if p != world.player else _my_place()
				board(p, flagship, Vector3([-1.2, 1.2, -1.2, 1.2][k % 4], 0, [6.0, 6.0, 3.0, 3.0][k % 4]))
				p.yaw = flagship.deck_transform().basis.get_euler().y + PI
				p.rotation.y = p.yaw
		_say_once("sail", t > 1.0, land.sail_words)
		_say_once("tear", t > TEAR_AT + 0.4, "[danger]The sky is tearing open[/danger]")
		_say_once("guns", t > HIT_AT, "[danger]They have hit the Lauds[/danger]\nMan the deck guns")
		_say_once("fall", t > FALL_AT, "[danger]She is going down: hold on![/danger]")
		if t > HIT_AT + _hit_n * 3.1 and t < DOWN_AT:
			_hit_n += 1
			var at := flagship.deck_transform() * Vector3([4.0, -4.0, 3.0, -3.0][_hit_n % 4], 1.0, [8.0, -6.0, -2.0, 11.0][_hit_n % 4])
			world.fx_blast(at, 4.0, Color(1.0, 0.6, 0.25, 0.8))
			world.sfx_at("shell_blast", at, 4.0)
			if world.player and world.player.aboard >= 0:
				world.player.shake(0.5)
		if t > FALL_AT and world.player and world.player.aboard >= 0:
			world.player.shake(0.12)
		if deciding():
			var people := Net.humans() if Net.active() else 1
			if votes.size() >= people and t > 1.0 and t < FALL_AT: # everybody has seen it: straight to the ground
				down_at = t
				_changed()
			while _flock_n < FLOCKS.size() and t >= float(FLOCKS[_flock_n][0]):
				for k in int(FLOCKS[_flock_n][1]) + (world.players.size() - 1):
					_send_flyer(land.flock, k)
				_flock_n += 1
		return
	for p: Player in world.local_players():
		if not _landed.has(p):
			_landed[p] = true
			_set_down(p)
	if deciding():
		_begin_war()


## Out of the wreck, or, in a later battle, from wherever the front begins.
func _set_down(p: Player) -> void:
	var k := _my_place() if p == world.player else p.get_instance_id() % 4
	var i := TornadaLand.AVENUE if battle == 1 else home_region(standard_at(TornadaLand.AVENUE))
	var l := land.landings[i]
	var at := land.spot(i, l.x + (k % 2) * 2.0, l.y + (k / 2) * 2.0 - 1.0)
	at.y = world.terrain.ground_height(at.x, at.z)
	p.aboard = -1
	p.canopy = false
	p.velocity = Vector3.ZERO
	p.global_position = at
	p.guard_left = maxf(p.guard_left, 5.0)
	var look := standard_at(i) - at
	p.yaw = atan2(-look.x, -look.z)
	p.rotation.y = p.yaw
	p.reset_physics_interpolation()
	if battle == 1 and p == world.player:
		p.shake(1.2)
		world.sfx_at("ship_crash", at, 8.0)
		world.fx_dust(at + Vector3(2, 0, 2), 5.0)


func _begin_war() -> void:
	super()
	war_from = elapsed()
	_wreck()
	_next_strike = war_from + MARCH_FIRST
	if battle > 1 or round_ > 1:
		world.director.show_banner("[objective]Battle %d for Tornada[/objective]\n%d of its six districts are yours" % [battle, owned_count()], 5.0)
	_changed()


## The Lauds lies where she fell; what is left of her is not a ship.
func _wreck() -> void:
	flagship.visible = false
	for hand in _crew:
		if is_instance_valid(hand):
			hand.queue_free()
	_crew.clear()


## One button more than elsewhere: not to see it all again; and later, the tram.
func button(p: Player) -> Array:
	if phase == Phase.FLIGHT and elapsed() > 1.0 and elapsed() < FALL_AT and Game.siege.get("seen", false):
		return ["skip_on", "Skip"]
	if tram_stop(p) >= 0:
		return ["tram", "Ride the tram"]
	return []


func button_ready(p: Player) -> bool:
	if phase == Phase.FLIGHT:
		return not votes.has(Net.my_id() if Net.active() else 1)
	return elapsed() >= tram_ready and tram_goes(p) >= 0


func button_wait(_p: Player) -> Vector2:
	return Vector2(maxf(0.0, tram_ready - elapsed()), tram_every()) if phase == Phase.WAR else Vector2.ZERO


func press(p: Player) -> void:
	if phase == Phase.FLIGHT:
		vote(TornadaLand.AVENUE)
	elif button_ready(p):
		_ride(p)


func vote(region: int, peer := 0) -> void:
	if region != TornadaLand.AVENUE or phase != Phase.FLIGHT:
		return
	if Net.is_client():
		Net.astra_vote(region)
		votes[Net.my_id()] = region
		return
	votes[peer if peer != 0 else (Net.my_id() if Net.active() else 1)] = region


# --- The tram ---------------------------------------------------------------------------------------------------------------

func trams_run() -> bool:
	return has("harder") or world.aided(IslandAid.TRAMS)


## The district whose stop someone stands at while the tram runs, or -1.
func tram_stop(p: Player) -> int:
	if phase != Phase.WAR or p.dead or not trams_run():
		return -1
	var i := land.region_at(p.global_position)
	return i if i >= 0 and i != land.capital and owned[i] and standard_at(i).distance_to(p.global_position) < TRAM_NEAR else -1


## Where it goes from there: where they are, else to the front; never where one already is.
func tram_goes(p: Player) -> int:
	var here := tram_stop(p)
	if here < 0:
		return -1
	if strike >= 0 and strike != here and strike != land.capital and owned[strike]:
		return strike
	var best := -1
	for i in land.ring:
		if i != here and owned[i] and TornadaLand.beside(i).any(func(n: int) -> bool: return not owned[n]) and (best < 0 or randi() % 2 == 0):
			best = i
	return best


func tram_every() -> float:
	return IslandAid.TRAM_READY if world.aided(IslandAid.TRAMS) else TRAM_EVERY


func _ride(p: Player) -> void:
	var to := tram_goes(p)
	if to < 0:
		return
	tram_ready = elapsed() + tram_every()
	if world.aided(IslandAid.TRAMS, 3):
		p.heal(p.max_hp() * IslandAid.TRAM_MENDS)
	world.sfx_at("tram_bell", p.global_position, 4.0)
	var at := standard_at(to) + (land.frame(to).basis.x * 3.4)
	at.y = world.ground_at(at)
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.guard_left = maxf(p.guard_left, 1.5)
	p.reset_physics_interpolation()
	world.sfx_at("tram_bell", at, 4.0)
	p.say("[objective]%s[/objective]" % land.names[to])


# --- The front --------------------------------------------------------------------------------------------------------------

func _stir(i: int) -> void:
	super(i)
	for z: Zombie in world.zombies: # who builds goes to work at once
		if z.is_alive() and z.type_id == "badger_engineer" and z.mesenlla_mind:
			z.mesenlla_mind.cooldown_b = randf_range(0.5, 3.0)


func _send_champion(i: int) -> void:
	_send_captain(i, -1)


func _send_captain(i: int, march: int, from := -1) -> Zombie:
	var kind := CAPTAINS[_captain % CAPTAINS.size()]
	_captain += 1
	var z := _send_from(kind, from, march) if from >= 0 else _send(kind, i, march)
	if z:
		world.director.show_banner("[danger]A Land-Crawler[/danger]\nStep out of its line, and strike it while it stands" if kind == "land_crawler" else "[danger]The Quartermistress[/danger]\nHer shells walk up to you: go sideways", 4.0)
	return z


func take(i: int) -> void:
	super(i)
	if owned_count() == land.ring:
		world.director.show_banner("[objective]All six districts are yours[/objective]\nSend the Overture back, and the city is free", 5.5)


func lose(i: int) -> void:
	if i != land.capital:
		super(i)
		return
	owned[i] = false
	strike = -1
	strike_on = false
	world.director.show_banner("[danger]Crown Hill has fallen[/danger]", 4.0)
	resolve = 0.0
	_changed()
	_check_resolve()


## Where they may march: a district of yours beside one of theirs; Crown Hill, once hardly anything else is.
func _strike_choices() -> Array[int]:
	var choices: Array[int] = []
	if owned_count() <= HILL_AT:
		return [land.capital]
	for i in land.ring:
		if owned[i] and TornadaLand.beside(i).any(func(n: int) -> bool: return not owned[n]):
			choices.append(i)
			if _near(i, 4.0) == 0:
				choices.append(i)
	return choices


func march_every() -> float:
	return (MARCH_EVERY if struck_back() else MARCH_ALONE) * randf_range(0.9, 1.1)


func _tick_strikes(delta: float) -> void:
	if overture_at >= 0.0 and strike < 0:
		return # (all of them are at the station by now)
	var t := elapsed()
	if strike < 0:
		if t < _next_strike:
			return
		var choices := _strike_choices()
		if choices.is_empty():
			_next_strike = t + 20.0
			return
		strike = choices[randi() % choices.size()]
		strike_lands = t + STRIKE_WARN
		strike_on = false
		world.director.show_banner("[danger]They are marching on %s[/danger]\n%d s" % [land.names[strike].replace("The ", "the "), roundi(STRIKE_WARN)], 4.5)
		world.sfx_at("horn_ferrals", standard_at(strike), 6.0)
		return
	if not strike_on:
		if t >= strike_lands:
			strike_on = true
			_land_strike()
		return
	var i := strike
	var since := t - strike_lands
	var alive := 0
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.astra_march != i:
			continue
		if since > STRIKE_LASTS or since > MARCH_STRAY and land.region_at(z.position) != i:
			z.next_hitter = -1
			z.take_damage(99999.0, Vector3.UP, 0.0, z.centre())
			continue
		alive += 1
	if alive == 0:
		strike = -1
		strike_on = false
		_next_strike = t + march_every()
		hold[i] = 1.0
		world.director.show_banner("[objective]%s holds[/objective]" % land.names[i], 3.0)
		_pay(HELD_DOUBLOONS, 60)
		if Net.is_host():
			Net.astra_pay(HELD_DOUBLOONS, 60)
		return
	var there := by_standard(i)
	if there.y > 0 and there.x == 0 and there.z == 0:
		hold[i] -= delta / (MARCH_LOSE if struck_back() else MARCH_LOSE_ALONE)
		if hold[i] <= 0.0:
			lose(i)
			_next_strike = t + march_every()
	elif there.y == 0 or there.x > 0:
		hold[i] = minf(1.0, hold[i] + delta / HOLD_TIME)


func _land_strike() -> void:
	var i := strike
	var from := -1
	if i == land.capital:
		from = randi() % land.ring
	else:
		for n in TornadaLand.beside(i):
			if not owned[n] and (from < 0 or randi() % 2 == 0):
				from = n
	var many := mini((5 if struck_back() else 4) + int((elapsed() - war_from) / 170.0) + (world.players.size() - 1) * 2 + round_ - 1, 18)
	var landed := 0
	for k in many:
		if _send_from(MARCHERS[(k + _strikes * 2) % MARCHERS.size()], from, i):
			landed += 1
	_strikes += 1
	if _strikes % 3 == 0 and _send_captain(i, i, from):
		landed += 1
	for k in (HOLDERS if struck_back() else HOLDERS_ALONE) + (IslandAid.TRAM_HOLDERS if world.aided(IslandAid.TRAMS, 2) else 0):
		_drop_soldier(i, ARMADA_SQUAD[k % ARMADA_SQUAD.size()], true)
	if landed == 0:
		strike = -1
		_next_strike = elapsed() + 30.0
		return
	world.director.show_banner("[danger]They are at %s[/danger]" % land.names[i].replace("The ", "the "), 3.5)


## One of a march, set down in the district it comes from, on the side of the one it is for.
func _send_from(kind: String, from: int, to: int) -> Zombie:
	if from < 0:
		return _send(kind, to, to)
	var goal := standard_at(to)
	for tries in 40:
		var a := randf() * TAU
		var g := land.regions[from]
		var d := randf_range(0.1, 0.9) * minf(land.rim(from, a), 40.0)
		var at := Vector3(g.x + cos(a) * d, g.w, g.y + sin(a) * d)
		if at.distance_to(goal) > lerpf(58.0, 110.0, tries / 40.0) or not world.grid.is_free(world.grid.to_cell(at)) or not world.terrain.is_walkable(at.x, at.z):
			continue
		if world.players.any(func(p: Target) -> bool: return not p.dead and p.global_position.distance_to(at) < 14.0):
			continue
		at.y = world.ground_at(at)
		if not world.spawn_zombie(kind, at):
			return null
		var z: Zombie = world.zombies.back()
		z.astra_march = to
		if z.flies:
			z.position.y += 7.0
		arrival(at)
		if Net.is_host():
			Net.astra_arrival(at)
		return z
	return null


## One of theirs comes up out of a cellar, over a wall, off the back of something: dust, and a bang of iron.
func arrival(at: Vector3) -> void:
	world.fx_dust(at, 1.5)
	AstraBeam.hear(world, "ferral_clank", at, 0.0)


# --- What the districts give, and what a damper takes -------------------------------------------------------------------------

func _tick_gifts(delta: float) -> void:
	super(delta)
	_damped = false
	for p: Player in world.local_players():
		if p.dead:
			continue
		if has("mends"):
			var i := land.region_at(p.global_position)
			if i >= 0 and owned[i] and p.hp < p.max_hp():
				p.hp = minf(p.max_hp(), p.hp + p.max_hp() * MARKET_MENDS * delta)
		if near_damper(p.global_position):
			p.dampen(delta * DAMP_SLOW)
			if p == world.player:
				_damped = true


func near_damper(at: Vector3) -> bool:
	for z: Zombie in world.zombies:
		if z.type_id == "ferral_pylon" and z.is_alive() and z.position.distance_to(at) < DAMPED:
			return true
	return false


func chips(_p: Player) -> Array:
	var out: Array = []
	if _damped:
		out.append(["A damper near: abilities come back slower", "ferral_pylon", Color(1.0, 0.6, 0.4)])
	if phase == Phase.WAR and overture_at < 0.0:
		var left := war_from + OVERTURE_BY - elapsed()
		if left < 120.0:
			out.append(["The Overture in %s" % Game.clock(left), "overture", Color(1.0, 0.55, 0.3)])
	elif train_here() and boilers != 7:
		out.append(["Boilers left: %d" % boilers_left(), "overture", Color(1.0, 0.55, 0.3)])
	return out


# --- The Overture -----------------------------------------------------------------------------------------------------------

func boilers_left() -> int:
	return 3 - (boilers & 1) - (boilers >> 1 & 1) - (boilers >> 2 & 1)


func boiler_at(k: int) -> Vector3:
	var p := TornadaLand.place(TornadaLand.AVENUE, TornadaLand.TRACK_U - 3.5, BOILERS[k])
	return Vector3(p.x, TornadaLand.LOW, p.y)


func train_here() -> bool:
	return overture_at >= 0.0 and gone_at < 0.0 and elapsed() >= overture_at + OVERTURE_WARN + TornadaTrain.RUN


func call_overture() -> void:
	if overture_at >= 0.0 or phase != Phase.WAR:
		return
	overture_at = elapsed()
	if world.aided(IslandAid.TRAMS, 4):
		boilers = 1
	world.director.show_banner("[danger]A whistle, out of the hole in the sky[/danger]\nThe Overture is coming into the station", 5.0)
	_changed()


## Instead of a tower to go into: a train that comes.
func _tick_orrery(delta: float) -> void:
	var t := elapsed()
	if overture_at < 0.0:
		if t >= war_from + OVERTURE_BY or owned_count() >= land.open_at and t >= war_from + OVERTURE_SOONEST:
			call_overture()
		return
	if not train_here():
		return
	for k in 3: # (asked again until each has a body, or the train could never be stopped)
		if (boilers | _raised) & (1 << k) == 0 and world.spawn_zombie("overture_boiler", boiler_at(k)):
			_raised |= 1 << k
			var z: Zombie = world.zombies.back()
			z.position = boiler_at(k)
			var o := TornadaLand.outward(TornadaLand.AVENUE)
			z.rotation.y = atan2(o.y, -o.x)
			z.set_meta("boiler", k)
			if k == 2:
				world.director.show_banner("[objective]Break the Overture's three boilers[/objective]\nIts guns can reach the whole city", 5.0)
	_shells -= delta
	_hands -= delta
	if boilers != 7:
		if _shells <= 0.0:
			_shells = TRAIN_SHELLS * randf_range(0.85, 1.2) * (1.0 - 0.1 * (3 - boilers_left()))
			_salvo()
		if _hands <= 0.0:
			_hands = TRAIN_HANDS
			train_sends(3 + world.players.size())
	elif not marshal_out:
		if world.spawn_zombie("marshal_karrag", marshal_at()):
			marshal_out = true
			_boss_called = true
			boss = world.zombies.back()
			boss.position = marshal_at()
			_changed()


func marshal_at() -> Vector3:
	var p := TornadaLand.place(TornadaLand.AVENUE, 6.5, -13.0)
	return Vector3(p.x, TornadaLand.LOW, p.y)


## Its two guns, at whoever they can see: which is everyone.
func _salvo() -> void:
	var gunner: Zombie = null
	for z: Zombie in world.zombies:
		if z.is_alive() and z.type_id == "overture_boiler":
			gunner = z
	if gunner == null:
		return
	AstraBeam.hear(world, "crawler_shell", standard_at(TornadaLand.AVENUE), 4.0)
	for p: Target in world.players:
		if p.dead:
			continue
		for k in 2:
			var at := p.global_position + p.velocity * Vector3(0.7, 0, 0.7) * k + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 2.4 * k
			at.y = world.ground_at(at)
			MistSeal.cast(gunner, at, 3.0, 1.7 + 0.3 * k, 24.0 * might().y, 0.0, MistSeal.Style.SHELL)


## Out of its last wagon.
func train_sends(many: int) -> void:
	for k in many:
		if world.count_living() >= crowd():
			return
		var v := TornadaTrain.standing_v(6) + randf_range(-4.0, 3.0)
		var p := TornadaLand.place(TornadaLand.AVENUE, TornadaLand.TRACK_U - 5.4, v)
		var at := world.spawn_point_near(Vector3(p.x, 0, p.y), 0.5, 5.0)
		if at != Vector3.INF and world.spawn_zombie(MARCHERS[randi() % MARCHERS.size()], at):
			arrival(at)


func boiler_broken(z: Zombie) -> void:
	if not z.has_meta("boiler") or not deciding():
		return
	var k := int(z.get_meta("boiler"))
	z.remove_meta("boiler")
	boilers |= 1 << k
	_changed()
	if boilers == 7:
		world.director.show_banner("[danger]The Overture is out of steam[/danger]\nSomebody is getting down from the engine", 4.5)
	else:
		world.director.show_banner("[objective]A boiler bursts[/objective]\n%d left" % boilers_left(), 3.0)


func ward_broken(z: Zombie) -> void:
	if phase == Phase.WAR: # (they all go down with the Marshal, and nobody is sent for that)
		super(z)


func boss_act(act: int, z: Zombie) -> void:
	world.director.show_banner("[danger]He opens the valves of his suit[/danger]\nStep between the rings of steam, and strike while it is open" if act == 1 else "[danger]His suit is burning[/danger]\nWhat he runs over burns too", 4.5)
	train_sends(3 + world.players.size() + act)
	if z:
		world.sfx_at("karrag_voice", z.position, 8.0)


func marshal_fell() -> void:
	if not deciding() or phase != Phase.WAR:
		return
	gone_at = elapsed()
	boss = null
	win()


func _won_words() -> String:
	return "[objective]Tornada is free[/objective]\nAll of it" if owned_count() == land.ring else "[objective]The Overture goes back where it came from[/objective]\n%d of six districts are yours: the front holds here" % owned_count()


## Won with all six yours (every phone asks: Main).
func freed() -> bool:
	return phase == Phase.WON and owned_count() == land.ring


func dawn() -> void:
	AstraBeam.hear(world, "tornada_won", world._player_camera_position(), 0.0)


## What this battle has left behind it, on the phone whose siege it is (the host's, or yours alone).
func _remember() -> void:
	if not deciding() or Game.mode == Game.Mode.SANDBOX or world.director.sandbox:
		return
	if owned_count() == land.ring:
		Game.siege = {"held": Game.siege_begins(), "battle": 1, "round": round_ + 1, "seen": true}
	else:
		Game.siege = {"held": _bits(owned) & ((1 << land.ring) - 1), "battle": battle + 1, "round": round_, "seen": true}
	Game.save_soon()


## The city freed is paid to the fallen too: it took more than this battle.
func _pay(doubloons: int, xp: int) -> void:
	if doubloons >= FREED_DOUBLOONS and world.player and world.player.dead and Game.mode != Game.Mode.SANDBOX:
		Game.doubloons += doubloons
		Game.save_soon()
		return
	super(doubloons, xp)


func win() -> void:
	if phase == Phase.WON:
		return
	super()
	if freed():
		_pay(FREED_DOUBLOONS, FREED_XP)
		if Net.is_host():
			Net.astra_pay(FREED_DOUBLOONS, FREED_XP)
	_remember()


# --- Every step, and what is sent -------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super(delta)
	var t := elapsed()
	if phase == Phase.FLIGHT:
		if t > TEAR_AT and battle == 1:
			train.wide = 1.0
	else:
		train.wide = 0.0 if gone_at >= 0.0 and t > gone_at + TornadaTrain.RUN * 0.8 else 1.0
	if train.wide > 0.5 and not _torn:
		_torn = true
		AstraBeam.hear(world, "portal_tear", train.hole.global_position if phase != Phase.FLIGHT else world._player_camera_position(), 6.0)
	if _torn and train.wide < 0.5 and not _shut_told:
		_shut_told = true
		AstraBeam.hear(world, "portal_shut", world._player_camera_position(), 4.0)
	var run := phase != Phase.FLIGHT and trams_run()
	trams.tick(t, func(i: int) -> bool: return run and owned[i])
	var since := t - overture_at - OVERTURE_WARN if overture_at >= 0.0 else -1.0
	if overture_at >= 0.0 and not _blared:
		_blared = true
		AstraBeam.hear(world, "train_whistle", world._player_camera_position(), 4.0)
	train.place(since, t - gone_at if gone_at >= 0.0 else -1.0, delta)
	if since >= 0.0 and since < TornadaTrain.RUN + 1.0:
		_run_over()
	if phase == Phase.WAR or phase == Phase.WON:
		for i in land.count:
			var face := TornadaFaces.OURS if owned[i] else TornadaFaces.THEIRS
			if world.faces.shown[i] != face:
				world.faces.turn(i, face, standard_at(i))
				_free_the_stuck()
		if _landed.is_empty() and not deciding():
			for p: Player in world.local_players():
				_landed[p] = true
				_set_down(p)
			_wreck()


## Nobody stands where a barricade has just gone up.
func _free_the_stuck() -> void:
	for p: Player in world.local_players():
		var cell := world.grid.to_cell(p.global_position)
		if not p.dead and p.aboard < 0 and not world.grid.is_free(cell):
			var at := world.grid.to_world(world.grid.nearest_free(cell))
			p.global_position = Vector3(at.x, world.ground_at(at) + 0.1, at.z)
			p.reset_physics_interpolation()


## Whoever is on the rails as it comes in. Each phone sees to its own; the host, to its enemies too.
func _run_over() -> void:
	for p: Player in world.local_players():
		if not p.dead and p.guard_left <= 0.0 and train.over(p.global_position):
			p.hit_by = "the Overture"
			p.hurt(60.0, p.global_position + Vector3.UP, null)
			var in_ := -TornadaLand.outward(TornadaLand.AVENUE)
			p.velocity += Vector3(in_.x, 0, in_.y) * 14.0 + Vector3.UP * 5.0
			p.guard_left = maxf(p.guard_left, 1.2)
	if deciding():
		for z: Zombie in world.zombies.duplicate():
			if z.is_alive() and not z.is_boss() and train.over(z.position):
				z.next_hitter = -1
				z.take_damage(99999.0, Vector3.UP, 4.0, z.centre())


func state() -> Array:
	return super() + [overture_at, gone_at, boilers, down_at, war_from, battle, round_]


func follow(s: Array) -> void:
	if s.size() != 20:
		return
	super(s.slice(0, 13))
	overture_at = float(s[13])
	gone_at = float(s[14])
	boilers = clampi(int(s[15]), 0, 7)
	down_at = float(s[16])
	war_from = float(s[17])
	battle = clampi(int(s[18]), 1, 99)
	round_ = clampi(int(s[19]), 1, 99)
