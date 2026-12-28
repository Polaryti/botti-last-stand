class_name AstraWar
extends Node
## The conquest of Astravale (docs/ASTRAVALE.md), on the host or a phone alone; the others follow the state
## it sends (Net.astra_state) and work out from it what to show.
##   The flight     everyone starts aboard the flagship, which comes in along the land while Glasswings go for
##                  it. Whoever is aboard votes at once for one of three regions to land on (land.landfall);
##                  it turns in over the one chosen, and they leap: ashore within 20 s.
##   A region       is held by three ward-stones and its guardians. With the stones broken, its standard can
##                  be raised: stand by it HOLD_TIME in all, while they come for it (PUSHES). Then it is yours, with what it gives (GIFTS),
##                  and its bridges light.
##   They strike    in company only (struck_back): alone, what is taken stays taken. From the second region on, every
##                  STRIKE_EVERY or so, a party goes for one of yours. If it holds the standard LOSE_TIME with nobody by,
##                  the region is lost.
##   Resolve        the Armada's will to go on: a fallen player and a lost region cost it, a region taken
##                  mends it. At nothing it goes home, and so do you.
##   The Orrery     its bridges light once OPEN_AT of the six are yours. The Astrarch is inside.

enum Phase { FLIGHT, WAR, WON, LOST }

const RESOLVE_FULL := 100.0
const DEATH_COST: Array[float] = [7.0, 8.0, 7.0, 6.0] # by how many are playing, 1 to 4
const LOST_COST := 20.0
const TAKEN_MENDS := 15.0
const OPEN_AT := 4
const HOLD_TIME := 40.0
const PUSHES: Array[float] = [0.05, 0.4, 0.75] # how far up a standard is as they come for it, all at once
const HOLD_MORE := 0.15 # faster, for each player by the standard besides the first
const HOLD_FADE := 0.012 # of it a second, with nobody there
const HOLD_REACH := 6.5
const CONTEST_REACH := 6.0
const CONTEST_SLOW := 0.4 # of the pace, with a guardian by the standard too
const LOSE_TIME := 40.0
const RETAKE_WARDS := 2 # ward-stones that stand again in a region lost
const STRIKE_EVERY := 120.0
const STRIKE_FIRST := 30.0 # after the second region is taken
const STRIKE_WARN := 20.0
const STRIKE_STRAY := 20.0 # seconds before one of them that is nowhere near is let go
const STRIKE_LASTS := 150.0 # and before they all are
const LAKE_WARN := 20.0 # sooner, with the Mirror Lake
const LAKE_SPARES := 0.5 # alone, with the Mirror Lake: of what a fall costs
const FOUNDRY_MORE := 0.15
const ORCHARD_FASTER := 0.25
const COURT_WAKES := 2
const COURT_AGAIN := 40.0
const QUAY_SUPPLY := 60.0
## How much stronger its guardians are for each region you hold: the land wakes as it is taken.
const MIGHT_HP := 0.05
const MIGHT_DAMAGE := 0.03
## Alone there is nobody to draw their eyes or to pick you up: they hit softer, last less, and fewer hold each region.
const ALONE_HP := 0.85
const ALONE_DAMAGE := 0.7
const ALONE_FEWER := 0.65 # (0.75 when four of the Navy went with you, and four of the Court)
const CROWD_MORE := 3 # guardians at once, over what a night holds
const MOST_HERE := 36 # and never more, however many play
const BROADSIDE_EVERY := 60.0
const BROADSIDE_REACH := 110.0
const TAKEN_XP := 120
const TAKEN_DOUBLOONS := 10
const HELD_DOUBLOONS := 5
const RESPAWN := 8.0
const DROP_HIGH := 28.0
const FALL_DEPTH := 15.0 # this far under a region's ground, a canopy catches whoever fell
const FALL_HURT := 25.0
## The flight.
const CHOOSE_FROM := 2.0
const CHOOSE_SOON := 3.0 # no landing before this, even with every vote in
const CHOOSE_BY := 15.0
const TURN_IN := 8.0 # seconds from the choice to being over it
const LEAP_WAIT := 3.0
const CANOPY_FALL := 11.0 # a canopy's pace, high up
const CANOPY_BRAKE := 7.0 # and from this far over the ground it slows to CampanaWar's
const DECK_HIGH := 26.0 # over the region it lets them down on
const GUN_EVERY := 0.42
const GUN_SHOT := 2.4 # of a weapon blow
const GUN_REACH := 1.9
const DECK_GUNS: Array[Vector3] = [Vector3(3.3, 0, 9.5), Vector3(-3.3, 0, 9.5), Vector3(3.6, 0, -4.0), Vector3(-3.6, 0, -4.0)]
## Who stands on its deck: kind, where, facing.
const CREW := [["armada_bellringer", Vector3(1.6, 0, 15.5), 0.5], ["steam_grenadier", Vector3(-0.6, 0, 16.5), 0.0],
	["armada_musketeer", Vector3(3.5, 0, 3.0), PI * 0.5], ["armada_musketeer", Vector3(-3.5, 0, 5.5), -PI * 0.5], ["armada_halberdier", Vector3(-2.6, 0, -8.0), -0.6]]
const SKY_WAVES := [[1.0, 4], [6.0, 4], [11.0, 5]]
const SKYRAY_AT := 8.0
const SKYRAY_FROM := 3 # with this many regions yours, one comes with every other strike

const GIFTS := ["You come back here, and supplies land every %d s" % int(QUAY_SUPPLY), "Mist and abilities come back %d%% faster" % int(ORCHARD_FASTER * 100.0),
	"Their strikes are seen %d s sooner" % int(LAKE_WARN), "Call a broadside where you look, every %d s" % int(BROADSIDE_EVERY), "%d of its guardians wake and fight for you" % COURT_WAKES,
	"Everyone hits %d%% harder" % int(FOUNDRY_MORE * 100.0), "Astravale is taken"]
const LAKE_ALONE := "A fall costs the Navy %d%% less heart" % int(100.0 - LAKE_SPARES * 100.0)
const SUNG_BACK := ["warden", "lumen", "prism"]
## Who holds each region as you come to it: [kind, how many alone].
const GARRISONS := [
	[["warden", 6], ["lumen", 2], ["glasswing", 5]],
	[["warden", 5], ["lumen", 3], ["cantor", 1], ["prism", 1]],
	[["lumen", 4], ["prism", 3], ["glasswing", 5]],
	[["lumen", 4], ["warden", 4], ["prism", 1], ["glasswing", 5]],
	[["warden", 8], ["cantor", 1], ["lumen", 3]],
	[["warden", 7], ["prism", 2], ["lumen", 2]],
	[],
]
const ARMADA_SQUAD: Array[String] = ["armada_musketeer", "armada_halberdier", "armada_musketeer", "steam_grenadier", "armada_halberdier"]
const SQUAD := 2 # with you, however many you are (Mario: "less allies at Astravale")
const GUARDS := 1 # dropped on a region of yours as a strike lands
const SEND_EVERY := 0.4
const FLAG_BLUE := Color(0.42, 0.62, 1.0)

var world: World
var land: ConquestLand # which land this is, and all there is to ask of it
var phase: int = Phase.FLIGHT
var owned: Array[bool] = [false, false, false, false, false, false, false]
var broken := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) # which of each region's ward-stones are gone (bits)
var hold := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0]) # how far its standard is raised, 0 to 1; once it is yours, how firmly
var resolve := RESOLVE_FULL
var strike := -1 # the region they are coming for, or at, or -1
var strike_lands := 0.0
var strike_on := false
var chosen := -1 # where the landing is made
var chosen_at := 0.0
var votes := {} # peer -> region
var broadside_ready := 0.0
var ships: Array[Airship] = []
var flagship: Airship
var gunship: Airship
var escort: Airship
var merchant: Airship # (none here: CampanaWar's deck rules ask for one)
var ferries: Array[Airship] = []
var _crew: Array[Ally] = []
var fallen: Array[Dictionary] = [] # guardians broken lately, whom a Cantor may sing back
var tilt := Vector3.ZERO # which way is down, in the Astrarch's second act: a push along the ground
var respawn_left := -1.0 # alone: until you are back
var boss: Zombie
var stirred: Array[bool] = [false, false, false, false, false, false, false]
var standards: Array[Node3D] = []
var hazards: AstraHazards
var _wards_up: Array[bool] = [false, false, false, false, false, false, false]

var _sent := ""
var _next_strike := INF
var _wave := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _quiet := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _champions := 0
var _pushes := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) # how many of PUSHES each region has made
var _strikes := 0
var _muster := 4.0
var _muster_turn := 0
var _woken_at := 0.0
var _supply := QUAY_SUPPLY
var _placed := {} # players put aboard already
var _sky_wave := 0
var _skyray_sent := false
var _left_at := -1.0 # when the flagship was done with, to fly off
var _gun_wait := {} # player -> when it may fire again
var _my_canopy: MeshInstance3D
var _ship_clock := -1.0
var _tilt_until := 0.0
var _told := {}
var _mark: MeshInstance3D
var _boss_called := false
var _was_owned: Array[bool] = [false, false, false, false, false, false, false]
var _was_broken := PackedInt32Array([0, 0, 0, 0, 0, 0, 0])
var _was_strike := -1
var _end_wait := -1.0


## The war for whichever land this is, or null where there is none to conquer.
static func make(w: World) -> AstraWar:
	match w.map_id:
		"astravale": return AstraWar.new(w)
		"endins": return EndinsWar.new(w)
		"tornada": return TornadaWar.new(w)
	return null


func _init(owner_world: World) -> void:
	world = owner_world
	land = ConquestLand.of(world.map_id)
	name = "AstraWar"


func _ready() -> void:
	flagship = Airship.new(Airship.KIND_FLAG, "Lauds", 0)
	flagship.route = flagship_at
	gunship = Airship.new(Airship.KIND_GUN, "Matins", 1)
	gunship.route = gunship_at
	escort = Airship.new(Airship.KIND_GUN, "Compline", 2)
	escort.route = _abeam
	ships = [flagship, gunship, escort]
	for ship in ships:
		world.add_child(ship)
	_man_the_deck()
	for i in land.count:
		standards.append(_build_standard(i))
	_raise_hazards()
	world.grid.sealed = apart
	for bridge in world.light_bridges:
		bridge.set_lit(false, true)
	if Game.mode == Game.Mode.SANDBOX or world.director.sandbox:
		phase = Phase.WAR
	_relight(true)


## What the land itself does to whoever is on it.
func _raise_hazards() -> void:
	hazards = AstraHazards.new(world, self)
	add_child(hazards)


## How much higher one jumps from here.
func spring(at: Vector3) -> float:
	return hazards.spring(at) if hazards else 1.0


## Whether the region that gives this is yours.
func has(gives: String) -> bool:
	var i := land.region_with(gives)
	return i >= 0 and owned[i]


## Who holds a region as you come to it: [kind, how many alone].
func garrison(i: int) -> Array:
	return GARRISONS[i]


func deciding() -> bool:
	return not Net.is_client()


func elapsed() -> float:
	return world.director.elapsed


func owned_count() -> int:
	var n := 0
	for i in land.ring:
		if owned[i]:
			n += 1
	return n


## How strong its guardians are by now, in health and in blows (Zombie, as it comes).
func might() -> Vector2:
	var woken := Vector2(1.0 + MIGHT_HP * owned_count(), 1.0 + MIGHT_DAMAGE * owned_count())
	return woken if struck_back() else woken * Vector2(ALONE_HP, ALONE_DAMAGE)


## How many of them there may be at once.
func crowd() -> int:
	return mini(MOST_HERE, roundi((Game.max_live_zombies() + CROWD_MORE) * world.director.pressure.party()))


## How fast a canopy comes down from a height over the ground.
static func canopy_fall(high: float) -> float:
	return lerpf(CampanaWar.CANOPY_FALL, CANOPY_FALL, smoothstep(1.5, CANOPY_BRAKE, high))


func open() -> bool:
	return owned_count() >= land.open_at


func wards_left(i: int) -> int:
	var n := 0
	for k in 3:
		if broken[i] & (1 << k) == 0:
			n += 1
	return n


## A region that can be gone for now: joined to one of yours, or the one you came down on.
func reachable(i: int) -> bool:
	if owned[i]:
		return true
	if i == land.capital:
		return open()
	if land.walked:
		return true
	if owned_count() == 0:
		return i == chosen
	return land.neighbours(i).any(func(n: int) -> bool: return owned[n] and n != land.capital)


## The nearest thing that brings the next region closer, from here: a ward-stone still standing where you are,
## its standard, else the nearest region that can be gone for, or the Orrery once it is open. (The map's arrow.)
func next_step(from: Vector3) -> Vector3:
	var here := land.region_at(from, 4.0)
	if here >= 0 and here != land.capital and not owned[here]:
		if wards_left(here) == 0:
			return standard_at(here)
		var best := Vector3.INF
		for k in 3:
			if broken[here] & (1 << k) == 0 and ward_at(here, k).distance_to(from) < best.distance_to(from):
				best = ward_at(here, k)
		return best
	if open():
		return standard_at(land.capital)
	var near := Vector3.INF
	for i in land.ring:
		if not owned[i] and reachable(i) and standard_at(i).distance_to(from) < near.distance_to(from):
			near = standard_at(i)
	return near


# --- The way from one region to another ----------------------------------------------------------------

func bridge_lit(b: LightBridge) -> bool:
	if b.ends.y == land.capital:
		return owned[b.ends.x] and open()
	return owned[b.ends.x] or owned[b.ends.y]


func _relight(at_once := false) -> void:
	for b in world.light_bridges:
		b.set_lit(bridge_lit(b), at_once)


## The regions in order from one to another over lit bridges, or empty.
func _regions_between(a: int, b: int) -> Array[int]:
	var from := {a: -1}
	var line: Array[int] = [a]
	while not line.is_empty():
		var at: int = line.pop_front()
		if at == b:
			break
		for bridge in world.light_bridges:
			if not bridge.lit:
				continue
			var other := bridge.ends.y if bridge.ends.x == at else bridge.ends.x if bridge.ends.y == at else -1
			if other >= 0 and not from.has(other):
				from[other] = at
				line.append(other)
	var out: Array[int] = []
	if not from.has(b):
		return out
	var n := b
	while n >= 0:
		out.push_front(n)
		n = from[n]
	return out


## Whether no lit bridge leads from one place to the other (PathGrid.sealed). Where everything can be walked, never.
func apart(from: Vector3, to: Vector3) -> bool:
	if land.walked:
		return false
	var a := land.nearest_region(from)
	var b := land.nearest_region(to)
	return a != b and _regions_between(a, b).is_empty()


## Where to walk to next, to get from one place to another: the place itself on the same region, else the far
## end of the next bridge.
func waypoint(from: Vector3, to: Vector3) -> Vector3:
	if land.walked:
		return to
	var a := land.nearest_region(from)
	var b := land.nearest_region(to)
	if a == b:
		return to
	var way := _regions_between(a, b)
	if way.size() < 2:
		return from
	var bridge := world.light_bridges[land.bridge_between(way[0], way[1])]
	var end: Vector2 = bridge.deck["b"] if bridge.ends.y == way[1] else bridge.deck["a"]
	var into := (land.centre(way[1]) - end).normalized() * 3.5
	var at := Vector3(end.x + into.x, 0, end.y + into.y)
	if Vector2(from.x - at.x, from.z - at.z).length() < 4.0:
		return to
	return at


# --- The ships -------------------------------------------------------------------------------------------

func ship_clock() -> float:
	return _ship_clock if _ship_clock >= 0.0 else elapsed()


## The flagship's way: round the land from the north to the south, the whole of it to port; then in over the
## region chosen, where it waits; then up and off, to circle high.
func flagship_at(t: float) -> Transform3D:
	var tour := func(s: float) -> Vector3:
		var a := -PI * 0.62 + s * 0.06
		return Vector3(cos(a) * 214.0, 62.0 + sin(s * 0.09) * 5.0, sin(a) * 214.0)
	var at: Vector3 = tour.call(minf(t, 90.0))
	var ahead: Vector3 = tour.call(minf(t, 90.0) + 1.0)
	if chosen >= 0:
		var k := smoothstep(0.0, 1.0, (t - chosen_at) / TURN_IN)
		var o := land.outward(chosen)
		var g := land.regions[chosen]
		var over := Vector3(g.x + o.x * 16.0, g.w + DECK_HIGH, g.y + o.y * 16.0)
		var tail := over - Vector3(o.y, 0, -o.x) * 30.0
		var here: Vector3 = tour.call(chosen_at + (t - chosen_at) * (1.0 - k * 0.5))
		at = here.lerp(tail, k).lerp(over, k)
		var k2 := smoothstep(0.0, 1.0, (t + 1.0 - chosen_at) / TURN_IN)
		var here2: Vector3 = tour.call(chosen_at + (t + 1.0 - chosen_at) * (1.0 - k2 * 0.5))
		ahead = here2.lerp(tail, k2).lerp(over, k2)
		if ahead.distance_to(at) < 0.4:
			ahead = at + Vector3(o.y, 0, -o.x)
	if _left_at >= 0.0:
		var k := smoothstep(0.0, 1.0, (t - _left_at) / 34.0)
		var orbit := CampanaWar.orbit(t, Vector3(0, 118, 0), 190.0, 190.0, 0.022, 0.4)
		var orbit2 := CampanaWar.orbit(t + 1.0, Vector3(0, 118, 0), 190.0, 190.0, 0.022, 0.4)
		ahead = ahead.lerp(orbit2.origin, smoothstep(0.0, 1.0, (t + 1.0 - _left_at) / 34.0))
		at = at.lerp(orbit.origin, k)
	var way := ahead - at
	way.y *= 0.3
	return Transform3D(Basis.looking_at(-(way.normalized() if way.length() > 0.01 else Vector3.FORWARD), Vector3.UP), at)


func gunship_at(t: float) -> Transform3D:
	return CampanaWar.orbit(t, Vector3(0, 96, 0), 128.0, 118.0, 0.03, 1.2)


## The escort keeps station off the flagship's port side, a little under it, and rides the air its own way.
func _abeam(t: float) -> Transform3D:
	var lead := flagship_at(maxf(t - 1.6, 0.0))
	var off := Vector3(46.0 + sin(t * 0.11) * 5.0, -7.0 + sin(t * 0.23) * 2.5, -12.0)
	return Transform3D(lead.basis, lead * off)


## The flagship's crew, for the flight: its captain by the bow with the bell-ringer, and hands along the rails.
## They are only to be seen: nothing hurts them and they hurt nothing.
func _man_the_deck() -> void:
	for spot: Array in CREW:
		var a := Ally.new(world, spot[0])
		flagship.add_child(a)
		a.set_physics_process(false) # (after it is in the tree: entering it turns these on)
		a.set_process(false)
		a.collision_layer = 0
		a.collision_mask = 0
		a.position = spot[1]
		a.rotation.y = spot[2]
		a.dead = false
		a.visible = true
		a._play("Idle")
		if a._anim:
			a._anim.seek(randf() * 1.5, true)
		_crew.append(a)


func deck_point(ship_index: int, local: Vector3) -> Vector3:
	if ship_index < 0 or ship_index >= ships.size():
		return local
	return ships[ship_index].deck_transform() * local


func board(p: Player, ship: Airship, local: Vector3) -> void:
	p.aboard = ship.index
	p.deck = ship.deck_clamp(local)
	p.deck_climb = 0.0
	p.canopy = false
	p._deck_yaw = INF
	p.velocity = Vector3.ZERO
	p.global_position = ship.deck_transform() * p.deck


## Whether someone aboard may leap: only once the ship is over where they are to land.
func may_leap(p: Player) -> bool:
	return phase == Phase.FLIGHT and p.aboard == 0 and chosen >= 0 and ship_clock() >= chosen_at + TURN_IN - 0.5


func leave(p: Player, _jumped: bool) -> void:
	if p.aboard < 0:
		return
	if phase == Phase.FLIGHT and not may_leap(p):
		return
	var xf := flagship.deck_transform()
	var side := 1.0 if p.deck.x >= 0.0 else -1.0
	var out := xf.basis * Vector3(side, 0, 0)
	out.y = 0.0
	p.aboard = -1
	p.global_position = xf * Vector3(side * (Airship.BEAM[Airship.KIND_FLAG] * 0.5 + 1.2), 0.4, p.deck.z)
	p.velocity = out.normalized() * 3.0 + Vector3.UP * 2.0
	p.canopy = true
	p.guard_left = maxf(p.guard_left, 5.0) # (down, and a breath to look round)
	if p == world.player:
		p.sfx("canopy_open", 0.0)
		p.say("Your canopy opens")


## The deck gun someone stands at, or -1.
func gun_by(p: Player) -> int:
	if phase != Phase.FLIGHT or p.aboard != 0 or p.dead:
		return -1
	for i in DECK_GUNS.size():
		if Vector2(p.deck.x - DECK_GUNS[i].x, p.deck.z - DECK_GUNS[i].z).length() < GUN_REACH:
			return i
	return -1


## Fires the deck gun someone stands at, where they look. Returns whether there is one (and their own weapon
## waits).
func fire_gun(p: Player) -> bool:
	var g := gun_by(p)
	if g < 0:
		return false
	if not p.input_fire or world.now < float(_gun_wait.get(p, 0.0)):
		return true
	_gun_wait[p] = world.now + GUN_EVERY
	var at := flagship.deck_transform() * (DECK_GUNS[g] + Vector3(signf(DECK_GUNS[g].x) * 1.3, 1.25, 0))
	var look := -p.camera.global_basis.z if p.camera else -p.global_basis.z
	var far := p.eye_position() + look * 70.0
	var dir := (far - at).normalized()
	var shot := world._launch(Projectile.Kind.ARROW, world._shot_mesh("musket_ball"), at, dir * 95.0 + flagship.velocity, 0.0, 95.0, WeaponDefs.DAMAGE * GUN_SHOT, 3.0)
	if shot and Net.active():
		Net.shot(6, at, dir * 95.0 + flagship.velocity, 0.0, 95.0, false, Color.WHITE)
	world.sfx_at("swivel_shot", at, 0.0)
	world.fx_impact(at + dir * 0.6)
	return true


## A vote for where to land.
func vote(region: int, peer := 0) -> void:
	if not region in land.landfall or phase != Phase.FLIGHT or chosen >= 0:
		return
	if Net.is_client():
		Net.astra_vote(region)
		votes[Net.my_id()] = region
		return
	votes[peer if peer != 0 else (Net.my_id() if Net.active() else 1)] = region


func votes_for(region: int) -> int:
	var n := 0
	for v: int in votes.values():
		if v == region:
			n += 1
	return n


func _tick_flight(delta: float) -> void:
	var t := elapsed()
	for p: Player in world.local_players():
		if not _placed.has(p) and not p.dead:
			_placed[p] = true
			var k := _placed.size() - 1 if p != world.player else _my_place()
			board(p, flagship, Vector3([-1.2, 1.2, -1.2, 1.2][k % 4], 0, [4.0, 4.0, 1.5, 1.5][k % 4]))
			p.yaw = flagship.deck_transform().basis.get_euler().y + PI
			p.rotation.y = p.yaw
	if chosen >= 0 and t > chosen_at + TURN_IN + LEAP_WAIT:
		for p: Player in world.local_players():
			if p.aboard == 0:
				leave(p, true)
	_say_once("sail", t > 1.0, land.sail_words)
	_say_once("choose", t > CHOOSE_FROM and chosen < 0, "[objective]Choose where to land[/objective]\nEach region taken is worth something of its own")
	if not deciding():
		return
	# What comes at the ship.
	while _sky_wave < SKY_WAVES.size() and t >= float(SKY_WAVES[_sky_wave][0]) and chosen < 0:
		for k in int(SKY_WAVES[_sky_wave][1]) + (world.players.size() - 1):
			_send_flyer(land.flock, k)
		_sky_wave += 1
	if land.hunter != "" and not _skyray_sent and t >= SKYRAY_AT and chosen < 0:
		_skyray_sent = true
		_send_flyer("skyray", 0)
		world.director.show_banner("[danger]A Skyray[/danger]\nStep off the line it draws, then bring it down", 3.5)
	# The choice.
	if chosen < 0:
		var voters := 0
		for p: Target in world.players:
			voters += 1
		var people := (Net.humans() if Net.active() else 1)
		if t >= CHOOSE_BY or (t >= CHOOSE_SOON and votes.size() >= people and voters > 0):
			var best := -1
			for region: int in land.landfall:
				if best < 0 or votes_for(region) > votes_for(best):
					best = region
			choose(best if votes_for(best) > 0 else int(land.landfall[randi() % 3]))
		return
	var over := t >= chosen_at + TURN_IN
	_say_once("leap", over, "[objective]%s below: leap![/objective]" % land.names[chosen])
	if over and world.players.all(func(p: Target) -> bool: return p.dead or (p is Player and (p as Player).aboard < 0) or (p is Avatar and (p as Avatar).deck_ship < 0)):
		_begin_war()


func _my_place() -> int:
	if not Net.active():
		return 0
	var peers := Net.roster.keys()
	peers.sort()
	return maxi(0, peers.find(Net.my_id()))


func choose(region: int) -> void:
	chosen = region
	chosen_at = maxf(elapsed(), 0.0)
	world.director.show_banner("[objective]The Lauds turns in over %s[/objective]" % land.names[region].replace("The ", "the "), 3.5)


func _send_flyer(kind: String, k: int) -> void:
	var ship := flagship.deck_transform()
	var a := randf() * TAU
	var at := ship.origin + Vector3(cos(a), 0, sin(a)) * (30.0 + k * 1.5) + Vector3.UP * randf_range(4.0, 14.0)
	at += flagship.velocity * 1.5
	if world.spawn_zombie(kind, Vector3(clampf(at.x, -300, 300), at.y, clampf(at.z, -300, 300))):
		var z: Zombie = world.zombies.back()
		z.position = at


func _begin_war() -> void:
	phase = Phase.WAR
	_left_at = elapsed()
	_muster = 0.0 # your squad leaps with you
	world.director.show_banner(land.break_words, 4.0)
	# And a weapon comes down where you do: nobody takes a region with what they boarded with.
	var ashore := land.spot(chosen, land.landings[chosen].x, land.landings[chosen].y)
	for k in world.players.size():
		var at := ashore + Vector3(cos(k * 1.6), 0, sin(k * 1.6)) * 2.2
		at.y = world.ground_at(at)
		if world.arms_wanted():
			world.spawn_pickup_at(at, Pickup.Kind.WEAPON, WeaponDefs.pick_random(world.spawn_map()))
		else:
			world.spawn_pickup_at(at, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
	for z: Zombie in world.zombies.duplicate():
		if z.is_alive() and z.type_id in [land.flock, land.hunter]:
			z.release()


# --- The regions ----------------------------------------------------------------------------------------

func standard_at(i: int) -> Vector3:
	var at := land.spot(i, land.standards[i].x, land.standards[i].y)
	at.y = world.terrain.ground_height(at.x, at.z)
	return at


func ward_at(i: int, k: int) -> Vector3:
	var w: Vector3 = land.wards[i][k]
	var at := land.spot(i, w.x, w.y)
	var on := land.ward_floor(world, i, k)
	at.y = on if on != INF else world.terrain.ground_height(at.x, at.z)
	return at


func _near(i: int, margin: float) -> int:
	var n := 0
	var g := land.regions[i]
	for p: Target in world.players:
		if not p.dead and land.past_rim(i, p.global_position.x, p.global_position.z) < margin and p.global_position.y > g.w - 12.0:
			n += 1
	return n


func living_in(i: int) -> int:
	var n := 0
	for z: Zombie in world.zombies:
		if z.is_alive() and z.type_id != land.ward and land.past_rim(i, z.position.x, z.position.z) < 4.0:
			n += 1
	return n


func _tick_regions(delta: float) -> void:
	for i in land.ring:
		if owned[i]:
			continue
		if reachable(i) and not _wards_up[i] and _near(i, 45.0) > 0:
			_wards_up[i] = _raise_wards(i)
		if not stirred[i]:
			if reachable(i) and _near(i, 2.0) > 0:
				_stir(i)
			continue
		if _near(i, 14.0) == 0:
			_quiet[i] += delta
			if _quiet[i] > 20.0: # nobody left there: its guardians go back to their places
				stirred[i] = false
				_quiet[i] = 0.0
				_pushes[i] = 0
				for z: Zombie in world.zombies.duplicate():
					if z.is_alive() and z.type_id != land.ward and z.astra_march < 0 and land.region_at(z.position, 6.0) == i:
						z.release()
			continue
		_quiet[i] = 0.0
		_wave[i] -= delta
		if _wave[i] <= 0.0:
			_wave[i] = maxf(6.0, 11.0 - owned_count() * 0.6 - world.players.size() * 0.5)
			var short := 3 + owned_count() + world.players.size() * 3 + (2 if wards_left(i) == 0 else 0) - living_in(i)
			if short > 0:
				_arrive(i, clampi(short, 1, 3))
		_tick_standard(i, delta)


## The first of you sets foot there: whoever holds it comes out.
func _stir(i: int) -> void:
	stirred[i] = true
	_wave[i] = 10.0
	_quiet[i] = 0.0
	var more := (1.0 if struck_back() else ALONE_FEWER) * (1.0 + 0.32 * (world.players.size() - 1) + 0.08 * owned_count())
	for entry: Array in garrison(i):
		for k in roundi(float(entry[1]) * more * (0.6 if owned_count() == 0 else 0.8 if owned_count() == 1 else 1.0)):
			if world.count_living() >= crowd():
				break
			_send(str(entry[0]), i)


## One more guardian at a place of its own in a region, seen to come (a pillar of light).
func _arrive(i: int, many: int) -> void:
	var kinds: Array = garrison(i)
	for k in many:
		if world.count_living() >= crowd() or kinds.is_empty():
			return
		var kind := str(kinds[randi() % kinds.size()][0])
		if kind == "cantor" and world.count_type("cantor") > 0:
			kind = "warden"
		_send(kind, i)


func _send(kind: String, i: int, march := -1) -> Zombie:
	var g := land.regions[i]
	for tries in 30:
		var a := randf() * TAU
		var d := randf_range(0.26, 0.86) * minf(land.rim(i, a), 46.0)
		var at := Vector3(g.x + cos(a) * d, g.w, g.y + sin(a) * d)
		if not world.grid.is_free(world.grid.to_cell(at)) or not world.terrain.is_walkable(at.x, at.z):
			continue
		var crowded := false
		for p: Target in world.players:
			if not p.dead and p.global_position.distance_to(at) < 9.0:
				crowded = true
		if crowded:
			continue
		if march < 0 and kind == "warden" and i == land.region_with("woken"):
			at = _sleeper() # (not every one of them is a statue)
		at.y = world.ground_at(at)
		if not world.spawn_zombie(kind, at):
			return null
		var z: Zombie = world.zombies.back()
		z.astra_march = march
		if z.flies:
			z.position.y += 7.0
		arrival(at)
		if Net.is_host():
			Net.astra_arrival(at)
		return z
	return null


## For somebody left alone in the war (NightPressure): some of theirs step out of the light not far off and come. Not aboard,
## nor before the war, nor while the Astrarch is there. How many.
func patrol(p: Target, many: int) -> int:
	if phase != Phase.WAR:
		return 0
	var i := land.region_at(p.global_position, 6.0)
	if i < 0 or not patrols(i, p):
		return 0
	var came := 0
	for z: Zombie in world.zombies: # (those who are there already go first)
		if came < many and world.director.pressure.free_to_go(z) and z.astra_march < 0 and z.type_id != land.ward and land.region_at(z.position, 6.0) == i:
			z.go_for(p)
			came += 1
	var kinds: Array = garrison(i).filter(func(entry: Array) -> bool: return str(entry[0]) != "cantor")
	while came < many and not kinds.is_empty() and world.count_living() < crowd() + 2:
		var z := _send(str(kinds[randi() % kinds.size()][0]), i)
		if z == null:
			break
		z.go_for(p)
		came += 1
	return came


## Whether they can come at somebody there.
func patrols(_i: int, _p: Target) -> bool:
	return true


## Someone of theirs steps out of the light, on every phone.
func arrival(at: Vector3) -> void:
	for k in world.astra_statues.size():
		var s := world.astra_statues[k]
		if s["stands"] and Vector2(s["step"].x - at.x, s["step"].z - at.z).length_squared() < 0.6:
			s["stands"] = false # its plinth stands empty from now on
			world.astra_guard.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			AstraBeam.hear(world, "guardian_wake", at, 6.0)
			break
	world.fx_ring(at + Vector3.UP * 0.15, 2.0, AstraModels.HEAT.lightened(0.35))
	world.fx_mist(at + Vector3.UP * 1.0, 0.8)
	AstraBeam.hear(world, "guardian_wake", at, -2.0)


## False when there was no body for one of them: asked again, or that region could never be taken.
func _raise_wards(i: int) -> bool:
	var all := true
	for k in 3:
		if broken[i] & (1 << k) or world.zombies.any(func(o: Zombie) -> bool: return o.get_meta("ward", Vector2i(-1, -1)) == Vector2i(i, k) and o.is_alive()):
			continue
		var at := ward_at(i, k)
		if world.spawn_zombie(land.ward, at):
			var z: Zombie = world.zombies.back()
			z.position = at
			z.set_meta("ward", Vector2i(i, k))
			z.rotation.y = randf() * TAU
			_set_ward(z)
		else:
			all = false
	return all


## What else there is to do to one that has just been set down.
func _set_ward(_z: Zombie) -> void:
	pass


## A ward-stone gone to pieces (AstraMind.on_death).
func ward_broken(z: Zombie) -> void:
	var w: Vector2i = z.get_meta("ward", Vector2i(-1, -1))
	z.remove_meta("ward")
	if w.x < 0 or owned[w.x] or not deciding():
		return
	broken[w.x] |= 1 << w.y
	var left := wards_left(w.x)
	if left > 0:
		world.director.show_banner(land.broke_words % left, 2.5)
		if left == 1 and owned_count() >= 2 and owned_count() > _champions: # from the third region on, each has its champion
			_champions = owned_count()
			_send_champion(w.x)
		else:
			_arrive(w.x, 2)
	else:
		world.director.show_banner(land.bare_words % int(HOLD_TIME), 4.0)
		_arrive(w.x, 3)


## A region's champion, as the last of its ward-stones is all that is left.
func _send_champion(i: int) -> void:
	if struck_back() or _champions % 2 == 0:
		_send_colossus(i, -1)
	elif _send("skyray", i): # (alone no strike brings one)
		world.director.show_banner("[danger]A Skyray comes[/danger]\nStep off the line it draws", 4.0)


func _send_colossus(i: int, march: int) -> void:
	var z := _send("colossus", i, march)
	if z:
		world.director.show_banner("[danger]The ground gets up: a Colossus[/danger]\nStrike its joints, where the light is", 4.0)


## Who stands by a standard: [players, guardians, soldiers of the Armada].
func by_standard(i: int) -> Vector3i:
	var at := standard_at(i)
	var out := Vector3i.ZERO
	for p: Target in world.players:
		if not p.dead and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < HOLD_REACH and absf(p.global_position.y - at.y) < 5.0:
			out.x += 1
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.flies and not z.stone and z.type_id != land.ward and Vector2(z.position.x - at.x, z.position.z - at.z).length() < CONTEST_REACH:
			out.y += 1
	for a: Ally in world.allies:
		if not a.dead and a.remote_owner == 0 and Vector2(a.position.x - at.x, a.position.z - at.z).length() < HOLD_REACH + 2.0:
			out.z += 1
	return out


func _tick_standard(i: int, delta: float) -> void:
	if wards_left(i) > 0:
		return
	var there := by_standard(i)
	if there.x > 0:
		hold[i] += delta / HOLD_TIME * (1.0 + HOLD_MORE * (there.x - 1)) * (CONTEST_SLOW if there.y > 0 else 1.0)
		if _pushes[i] < PUSHES.size() and hold[i] >= PUSHES[_pushes[i]]:
			_pushes[i] += 1
			_push(i)
	else:
		hold[i] = maxf(0.0, hold[i] - HOLD_FADE * delta)
	if hold[i] >= 1.0:
		take(i)


## They come for a standard going up, several at once and straight at it.
func _push(i: int) -> void:
	var kinds: Array = garrison(i)
	if kinds.is_empty():
		return
	for k in (1 if struck_back() else 0) + owned_count() / 2 + world.players.size():
		if world.count_living() >= crowd() + 2:
			break
		var kind := str(kinds[randi() % kinds.size()][0])
		var z := _send("warden" if kind == "cantor" else kind, i)
		if z:
			z._set_goal(standard_at(i))
	world.sfx_at("war_horn", standard_at(i), 3.0)


## A region won.
func take(i: int) -> void:
	owned[i] = true
	hold[i] = 1.0
	broken[i] = 7
	resolve = minf(RESOLVE_FULL, resolve + TAKEN_MENDS)
	stirred[i] = false
	for z: Zombie in world.zombies.duplicate():
		if z.is_alive() and z.astra_march < 0 and not z.is_boss() and land.region_at(z.position, 8.0) == i:
			z.next_hitter = -1
			z.take_damage(99999.0, Vector3.UP, 0.0, z.centre()) # its light goes out, and they with it
	if i == land.capital:
		return
	if i == land.region_with("woken"):
		_muster = minf(_muster, 0.5)
		_woken_at = 0.0
	var n := owned_count()
	world.director.show_banner("[objective]%s is yours[/objective]\n%s" % [land.names[i], gift(i)], 5.0)
	if n == 2:
		_next_strike = elapsed() + STRIKE_FIRST
	if n == land.open_at:
		get_tree().create_timer(5.5).timeout.connect(func() -> void:
			if is_instance_valid(self) and open():
				world.director.show_banner(land.open_words, 5.5))
	for k in 3:
		_supply_at(i)
	_changed()


## A region taken back.
func lose(i: int) -> void:
	owned[i] = false
	hold[i] = 0.0
	broken[i] = 7 & ~((1 << RETAKE_WARDS) - 1)
	_pushes[i] = 0
	_wards_up[i] = false
	stirred[i] = false
	resolve -= LOST_COST
	strike = -1
	strike_on = false
	_next_strike = elapsed() + STRIKE_EVERY
	for z: Zombie in world.zombies:
		if z.astra_march == i:
			z.astra_march = -1
	world.director.show_banner("[danger]%s is lost[/danger]\nResolve %d" % [land.names[i], maxi(0, roundi(resolve))], 4.0)
	_changed()
	_check_resolve()


func _supply_at(i: int) -> void:
	var spots := world.loot_spots.filter(func(p: Vector3) -> bool: return land.region_at(p) == i)
	if spots.is_empty():
		return
	var at: Vector3 = spots[randi() % spots.size()]
	var what := randi() % 4
	if what < 2 and not world.arms_wanted():
		what += 2 # (nobody here takes up what they find: a Magitechian alone)
	match what:
		0: world.spawn_pickup_at(at, Pickup.Kind.WEAPON, WeaponDefs.pick_random(world.spawn_map()))
		1: world.spawn_pickup_at(at, Pickup.Kind.ARROWS, "arrows")
		2: world.spawn_pickup_at(at, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
		_: world.spawn_pickup_at(at, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))


# --- They strike back -----------------------------------------------------------------------------------

## Whether they come for what has been taken. One person cannot be in two places: alone, a region taken stays taken.
func struck_back() -> bool:
	return Net.active() or world.players.size() > 1


## What a region gives. The Mirror Lake's warning is worth nothing to somebody nobody strikes back at.
func gift(i: int) -> String:
	return LAKE_ALONE if i == land.region_with("spare") and not struck_back() else str(GIFTS[i])


func strike_warning() -> float:
	return STRIKE_WARN + (LAKE_WARN if has("spare") else 0.0)


func _tick_strikes(delta: float) -> void:
	if boss != null or _boss_called:
		if strike >= 0 and not strike_on:
			strike = -1
		if strike < 0:
			return
	var t := elapsed()
	if strike < 0:
		if struck_back() and owned_count() >= 2 and t >= _next_strike:
			var choices := _strike_choices()
			if choices.is_empty():
				return
			strike = choices[randi() % choices.size()]
			strike_lands = t + strike_warning()
			strike_on = false
			world.director.show_banner("[danger]They are coming for %s[/danger]\n%d s" % [land.names[strike].replace("The ", "the "), roundi(strike_warning())], 4.5)
			world.sfx_at("war_horn", standard_at(strike), 6.0)
		return
	if not strike_on:
		if t >= strike_lands:
			strike_on = true
			_land_strike()
		return
	var i := strike
	var alive := 0
	var g := land.regions[i]
	var since := t - strike_lands
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.astra_march != i:
			continue
		# One that has lost its way (knocked off the land, or after somebody over a bridge) must not keep the
		# strike going for ever: its light goes out. So does everyone's, in the end.
		var astray := z.type_id != land.hunter and (land.past_rim(i, z.position.x, z.position.z) > 3.0 or absf(z.position.y - g.w) > 18.0)
		if since > STRIKE_LASTS or (astray and since > STRIKE_STRAY):
			z.next_hitter = -1
			z.take_damage(99999.0, Vector3.UP, 0.0, z.centre())
			continue
		alive += 1
	if alive == 0:
		strike = -1
		strike_on = false
		_next_strike = t + STRIKE_EVERY * randf_range(0.85, 1.1)
		hold[i] = 1.0
		world.director.show_banner("[objective]%s holds[/objective]" % land.names[i], 3.0)
		_pay(HELD_DOUBLOONS, 60)
		if Net.is_host():
			Net.astra_pay(HELD_DOUBLOONS, 60)
		return
	var there := by_standard(i)
	if there.y > 0 and there.x == 0 and there.z == 0:
		hold[i] -= delta / LOSE_TIME
		if hold[i] <= 0.0:
			lose(i)
	elif there.y == 0 or there.x > 0:
		hold[i] = minf(1.0, hold[i] + delta / HOLD_TIME)


## Where they may come: a region of yours, rather one where nobody is.
func _strike_choices() -> Array[int]:
	var choices: Array[int] = []
	for i in land.ring:
		if owned[i]:
			choices.append(i)
			if _near(i, 4.0) == 0:
				choices.append(i)
	return choices


## Who comes, one after another.
func _striker(k: int) -> String:
	if k == 3 and owned_count() >= 3:
		return "cantor"
	return ["warden", "warden", "lumen", "prism", "warden", "lumen", "glasswing"][randi() % 7]


## And who comes with them, once enough is yours. How many of those.
func _strike_champion(i: int) -> int:
	if owned_count() >= SKYRAY_FROM and _strikes % 2 == 0 and world.count_type("skyray") == 0:
		if _send("skyray", i, i):
			world.director.show_banner("[danger]A Skyray comes with them[/danger]\nStep off the line it draws", 3.5)
			return 1
	elif owned_count() >= 4:
		_send_colossus(i, i)
	return 0


func _land_strike() -> void:
	var i := strike
	var many := mini(2 + owned_count() + int(elapsed() / 240.0) + (world.players.size() - 1) * 2, 14)
	var landed := 0
	for k in many:
		if _send(_striker(k), i, i):
			landed += 1
	_strikes += 1
	landed += _strike_champion(i)
	for k in GUARDS:
		_drop_soldier(i, ARMADA_SQUAD[k], true)
	if landed == 0:
		strike = -1
		_next_strike = elapsed() + 30.0
		return
	world.director.show_banner("[danger]%s is under attack[/danger]" % land.names[i], 3.5)


## One of a striking party: to the standard, fighting whatever is in its way (Zombie, before its own walk).
## True while the march has all of it.
func tick_march(z: Zombie, target: Target, dist: float, _delta: float) -> bool:
	var i := z.astra_march
	if i < 0 or not owned[i]:
		z.astra_march = -1
		return false
	if target and dist < 11.0 and z._sees:
		return false
	var at := standard_at(i)
	var away := Vector2(z.position.x - at.x, z.position.z - at.z).length()
	z.state = Zombie.State.INVESTIGATE
	if away > 4.0:
		if not z._has_goal or z._goal.distance_to(at) > 3.0:
			z._set_goal(at)
		return false
	return false


# --- Resolve, falling and coming back --------------------------------------------------------------------

## One of you has fallen (World.on_player_died, on the deciding phone).
func on_fallen(_p: Target) -> void:
	if not deciding() or phase in [Phase.WON, Phase.LOST]:
		return
	resolve -= DEATH_COST[clampi(world.players.size() - 1, 0, 3)] * (LAKE_SPARES if has("spare") and not struck_back() else 1.0)
	_check_resolve()


func _check_resolve() -> void:
	if resolve > 0.0:
		if resolve <= 30.0:
			_say_once("low", true, "[danger]The Navy is losing heart[/danger]\nTake a region to mend it")
		return
	resolve = 0.0
	if phase != Phase.WAR and phase != Phase.FLIGHT:
		return
	phase = Phase.LOST
	_changed()
	_end_wait = 1.6
	world.director.show_banner("[danger]The Navy turns for home[/danger]", 4.0)


## Where you come down as you come back: the Quay if it is yours, else the region of yours nearest where you
## fell, else where the landing was made.
func home_region(from: Vector3) -> int:
	if has("home"):
		return land.region_with("home")
	var best := -1
	var least := INF
	for i in land.ring:
		if owned[i]:
			var d := Vector2(from.x - land.regions[i].x, from.z - land.regions[i].y).length()
			if d < least:
				least = d
				best = i
	return best if best >= 0 else maxi(chosen, 0)


func drop_point(from: Vector3, place := 0, region := -1) -> Vector3:
	var i := region if region >= 0 else home_region(from)
	var l := land.landings[i]
	var at := land.spot(i, l.x + (place % 2) * 2.0, l.y + (place / 2) * 2.0 - 1.0)
	return Vector3(at.x, world.terrain.ground_height(at.x, at.z) + DROP_HIGH, at.z)


## Down out of the sky under a canopy, at a place of yours.
func drop(p: Player, region := -1) -> void:
	p.aboard = -1
	p.global_position = drop_point(p.global_position, _my_place() if p == world.player else p.get_instance_id() % 4, region)
	p.velocity = Vector3.DOWN * 2.0
	p.canopy = true
	p.guard_left = maxf(p.guard_left, 3.0)
	p.reset_physics_interpolation()
	p.sfx("canopy_open", 0.0)


## Off the edge of the land: an Armada canopy catches whoever fell, for a price (Player._tick_astra).
func catch(p: Player) -> void:
	p.hit_by = "the fall"
	p.hurt(FALL_HURT, p.global_position + Vector3.DOWN, null)
	if p.dead:
		return
	var here := land.nearest_region(p.global_position)
	drop(p, -1 if owned_count() > 0 or here == land.capital else here)
	p.say("The Navy's canopy catches you")


func _tick_respawn(delta: float) -> void:
	var me := world.player
	if Net.active() or me == null or not me.dead or phase in [Phase.WON, Phase.LOST]:
		respawn_left = -1.0
		return
	if respawn_left < 0.0:
		respawn_left = RESPAWN
	respawn_left -= delta
	if respawn_left <= 0.0:
		respawn_left = -1.0
		var from := me.global_position
		me.respawn(from)
		if phase == Phase.FLIGHT:
			board(me, flagship, Vector3(0, 0, 2))
		else:
			drop(me)


# --- What the regions give -------------------------------------------------------------------------------

func _tick_gifts(delta: float) -> void:
	for p: Player in world.local_players():
		if p.dead:
			continue
		if has("harder"):
			for stat: String in ["melee_damage", "ranged_damage", "spell_damage"]:
				p.keep_buff("astra_" + stat, stat, FOUNDRY_MORE)
		if has("haste"):
			p.quicken(delta * ORCHARD_FASTER)
	if not deciding():
		return
	if has("home"):
		_supply -= delta
		if _supply <= 0.0:
			_supply = QUAY_SUPPLY
			_supply_at(land.region_with("home"))
			_supply_at(land.region_with("home"))


## The button for what a region's guns do, where one looks: its picture, and what it says over it.
func guns_button() -> Array:
	return ["broadside", "Broadside where you look"]


func guns_every() -> float:
	return BROADSIDE_EVERY


## What else to say beside the clock: [words, picture, colour] each (AstraHud).
func chips(_p: Player) -> Array:
	return []


## The hour a region has, in words, or nothing where there is only day.
func hour_words(_i: int) -> String:
	return ""


## Another button, beside the minimap, as a LandRule has: [icon, words], or empty.
func button(_p: Player) -> Array:
	return []


func button_ready(_p: Player) -> bool:
	return true


func button_wait(_p: Player) -> Vector2:
	return Vector2.ZERO


func press(_p: Player) -> void:
	pass


func can_broadside() -> bool:
	return has("guns") and phase == Phase.WAR and elapsed() >= broadside_ready


## Seconds until the next, and between two.
func broadside_wait() -> Vector2:
	return Vector2(maxf(0.0, broadside_ready - elapsed()), guns_every())


## A broadside where this phone's player looks.
func call_broadside(p: Player) -> void:
	if not can_broadside() or p.dead:
		return
	var from := p.eye_position()
	var look := -p.camera.global_basis.z if p.camera else -p.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + look * BROADSIDE_REACH, 1 | Terrain.LAYER)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or not world.terrain.is_walkable(hit["position"].x, hit["position"].z):
		p.say("Look at the ground where it should fall")
		return
	if Net.is_client():
		Net.astra_call(hit["position"])
	else:
		broadside(hit["position"])


func broadside(at: Vector3) -> void:
	if not can_broadside():
		return
	broadside_ready = elapsed() + guns_every()
	var points := PackedVector3Array([Vector3(at.x, world.ground_at(at), at.z)])
	show_broadside(points)
	if Net.is_host():
		Net.astra_broadside(points)
	_changed()


func show_broadside(points: PackedVector3Array) -> void:
	if points.is_empty():
		return
	gunship.fire_broadside(points[0])
	gunship.spot(points[0], CommanderKit.BARRAGE_DELAY + CommanderKit.BARRAGE_TIME)
	AstraBeam.hear(world, "broadside_fire", gunship.global_position, 8.0)
	var field := CommandField.new()
	field.from_ship = gunship
	world.add_child(field)
	field.setup(world, -1, "gunship", points[0])


# --- Who fights beside you -------------------------------------------------------------------------------

## Soldiers of the Navy that go with you.
func squad_size() -> int:
	return SQUAD


func _tick_muster(delta: float) -> void:
	_muster -= delta
	if _muster > 0.0:
		return
	_muster = 0.6 if elapsed() < _left_at + 6.0 else 6.0
	var squad := 0
	var woken := 0
	for a: Ally in world.allies:
		if a.dead or a.remote_owner != 0:
			continue
		if a.kind == "woken_warden":
			woken += 1
		elif a.kind in Ally.ARMADA and not a.has_meta("guards"):
			squad += 1
	var lead := world.nearest_player(Vector3.ZERO)
	if lead == null:
		return
	var here := land.region_at(lead.global_position)
	if squad < squad_size() and here >= 0:
		_drop_soldier(here, ARMADA_SQUAD[_muster_turn % ARMADA_SQUAD.size()], false, lead)
		_muster_turn += 1
	if has("woken") and woken < COURT_WAKES and elapsed() >= _woken_at:
		_woken_at = elapsed() + (1.0 if woken + 1 < COURT_WAKES else COURT_AGAIN)
		_muster = 0.5
		var step := _sleeper()
		var a := world.spawn_garrison(Ally.WOKEN, -1, step, Vector3.INF)
		if a:
			a.set_meta("lead", lead)
			arrival(step)
			if Net.is_host():
				Net.astra_arrival(step)


## Where one of the Court's statues steps down to: one that still stands, if any does.
func _sleeper() -> Vector3:
	var stand := world.astra_statues.filter(func(s: Dictionary) -> bool: return s["stands"])
	if stand.is_empty():
		return standard_at(land.region_with("woken")) + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	return stand[randi() % stand.size()]["step"]


func _drop_soldier(i: int, kind: String, guards: bool, lead: Target = null) -> void:
	var at := standard_at(i) if guards or lead == null else lead.global_position
	at = world.spawn_point_near(at, 1.5, 6.0)
	if at == Vector3.INF or land.region_at(at) < 0:
		return
	var a := world.spawn_garrison(kind, -1, at, Vector3.INF)
	if a == null:
		return
	for key: String in ["guards", "lead", "way", "home", "tower", "spot"]:
		if a.has_meta(key):
			a.remove_meta(key)
	if guards:
		a.set_meta("guards", i)
	else:
		a.set_meta("lead", lead)
	var ship := flagship.global_position if flagship.global_position.distance_to(at) < 150.0 else gunship.global_position
	var high := Vector3(lerpf(at.x, ship.x, 0.12), at.y + 32.0, lerpf(at.z, ship.z, 0.12))
	a.global_position = high
	a.set_meta("drop_to", at)


## Where a soldier goes (Ally, each think): a guard to its standard, the squad beside whoever leads it.
func armada_home(a: Ally) -> Vector3:
	var k := a.net_index
	if a.has_meta("guards"):
		var i := int(a.get_meta("guards"))
		if owned[i]:
			return standard_at(i) + Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * 2.6
		a.remove_meta("guards")
	var lead: Variant = a.get_meta("lead") if a.has_meta("lead") else null
	if not is_instance_valid(lead) or (lead as Target).dead:
		lead = world.nearest_player(a.global_position)
		if lead == null:
			return Vector3.INF
		a.set_meta("lead", lead)
	var at := (lead as Target).global_position
	if land.region_at(at, 1.0) < 0 and not world.terrain.on_deck(at.x, at.z):
		return Vector3.INF
	if Vector2(at.x - a.global_position.x, at.z - a.global_position.z).length() > 55.0 and not a.has_meta("drop_to"):
		# Left behind: the ship brings it.
		var to := world.spawn_point_near(at, 2.0, 7.0)
		if to != Vector3.INF:
			a.global_position = to + Vector3.UP * 26.0
			a.set_meta("drop_to", to)
			return to
	var back := Vector3(sin(k * 2.1), 0, cos(k * 2.1)) * (2.4 + (k % 3) * 0.8)
	return at + back


func rally_at(_at: Vector3) -> float:
	return 1.0 + (FOUNDRY_MORE if has("harder") else 0.0)


# --- Those a Cantor sings back ---------------------------------------------------------------------------

func broken_near(at: Vector3, reach: float) -> int:
	fallen = fallen.filter(func(f: Dictionary) -> bool: return world.now - float(f["when"]) < 14.0)
	var n := 0
	for f in fallen:
		if (f["at"] as Vector3).distance_to(at) < reach and world.now - float(f["when"]) > 2.0:
			n += 1
	return n


func sing_back(z: Zombie, reach: float, most: int) -> void:
	broken_near(z.position, reach)
	var n := 0
	for f: Dictionary in fallen.duplicate():
		if n >= most or (f["at"] as Vector3).distance_to(z.position) > reach:
			continue
		if world.spawn_zombie(str(f["kind"]), f["at"]):
			var up: Zombie = world.zombies.back()
			up.hp *= AstraMind.SONG_HP
			(up.mesenlla_mind as AstraMind).raised = true
			up.astra_march = z.astra_march
			arrival(f["at"])
			if Net.is_host():
				Net.astra_arrival(f["at"])
			fallen.erase(f)
			n += 1


# --- The Orrery ------------------------------------------------------------------------------------------

func _tick_orrery(_delta: float) -> void:
	if phase != Phase.WAR or not open():
		return
	if boss == null and not _boss_called:
		var inside := 0
		for p: Target in world.players:
			if not p.dead and Vector2(p.global_position.x, p.global_position.z).length() < 31.0 and p.global_position.y < 40.0:
				inside += 1
		if inside > 0:
			_boss_called = true
			world.sfx_at("astrarch_voice", Vector3(0, 30, 0), 8.0)
			if world.spawn_zombie("astrarch", Vector3(0, world.ground_at(Vector3(0, 25, 0)), 0)):
				boss = world.zombies.back()
		return
	if boss != null and (not is_instance_valid(boss) or not boss.is_alive() or boss.type_id != "astrarch"):
		boss = null
		if not owned[land.capital]:
			win()


## A new act (AstraMind, on the deciding phone).
func boss_act(act: int, z: Zombie) -> void:
	planets_home()
	match act:
		1:
			world.director.show_banner("[danger]The heavens lean[/danger]\nHold your ground: down is not where it was", 4.5)
			for k in 2 + world.players.size():
				_send("warden", land.capital)
		2:
			set_tilt(Vector3.ZERO, 0.0)
			world.director.show_banner("[danger]There is only the star left[/danger]\nFinish it", 4.5)
			for k in 1 + world.players.size():
				_send("lumen" if k % 2 == 0 else "prism", land.capital)
	if z:
		world.sfx_at("astrarch_voice", z.position, 8.0)


func _tick_tilt(delta: float) -> void:
	if boss and is_instance_valid(boss) and boss.is_alive() and deciding():
		var mind := boss.mesenlla_mind as AstraMind
		if mind and mind._act == 1 and mind.phase != "change":
			if world.now >= _tilt_until:
				var a := randf() * TAU
				if tilt != Vector3.ZERO:
					a = atan2(tilt.z, tilt.x) + randf_range(1.6, 3.6)
				set_tilt(Vector3(cos(a), 0, sin(a)) * 2.6, 8.0)
				if Net.is_host():
					Net.astra_tilt(tilt)
	elif tilt != Vector3.ZERO and deciding():
		set_tilt(Vector3.ZERO, 0.0)
		if Net.is_host():
			Net.astra_tilt(tilt)
	_lean = _lean.lerp(tilt, minf(1.0, delta * 1.4))


var _lean := Vector3.ZERO # the tilt as it is felt: it comes on over a second


## How fast the ground slides from under anyone in the Orrery just now.
func slide() -> Vector3:
	return _lean


func set_tilt(way: Vector3, seconds: float) -> void:
	tilt = way
	_tilt_until = world.now + seconds
	if way != Vector3.ZERO:
		AstraBeam.hear(world, "sky_lean", Vector3(0, 30, 0), 4.0)


## Three planets down out of the orbits, to stand where they can be hidden behind.
func call_planets(home: Vector3, far: float) -> void:
	var a := randf() * TAU
	set_planets(home, far, a)
	if Net.is_host():
		Net.astra_planets(home, far, a)
	world.director.show_banner("[danger]The star is gathered in[/danger]\nGet behind a planet", 4.0)


func set_planets(home: Vector3, far: float, a: float) -> void:
	for k in 3:
		var at := home + Vector3(cos(a + TAU * k / 3.0), 0, sin(a + TAU * k / 3.0)) * far
		var size: float = AstraSights.PLANETS[2 + k]["size"]
		world.astra_sights.planet_goals[2 + k] = Vector3(at.x, world.ground_at(at) + size * 0.85, at.z)
	AstraBeam.hear(world, "planet_fall", home, 6.0)


func planets_home() -> void:
	world.astra_sights.planet_goals.clear()
	if Net.is_host():
		Net.astra_planets(Vector3.ZERO, 0.0, 0.0)


## Whether a planet stands between a place and the Astrarch.
func sheltered(from: Vector3, at: Vector3) -> bool:
	for k: int in world.astra_sights.planet_goals:
		var c := world.astra_sights.planets_at[k]
		var size: float = AstraSights.PLANETS[k]["size"]
		var near := Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), Vector2(from.x, from.z), Vector2(at.x, at.z))
		if near.distance_to(Vector2(c.x, c.z)) < size * 0.95 and Vector2(at.x - from.x, at.z - from.z).length() > Vector2(c.x - from.x, c.z - from.z).length():
			return true
	return false


## The star let go. Each phone hurts its own.
func nova(z: Zombie, reach: float, amount: float) -> void:
	if Net.is_host():
		Net.astra_nova(z.position, reach, amount, z.net_id)
	nova_shown(z.position, reach, amount, z.net_id)


func nova_shown(at: Vector3, reach: float, amount: float, source: int) -> void:
	for k in 3:
		world.fx_ring(at + Vector3.UP * (0.3 + k * 0.7), reach * (0.5 + 0.25 * k), Color(1.0, 0.88, 0.66))
	world.fx_blast(at + Vector3.UP * 3.0, reach * 0.6, Color(1.0, 0.92, 0.78, 0.7))
	AstraBeam.hear(world, "star_nova", at, 10.0)
	var z := world.zombie_by_id(source)
	var targets: Array = []
	targets.append_array(world.local_players())
	if deciding():
		targets.append_array(world.allies)
	for t: Target in targets:
		if t.dead or t is Avatar or t.global_position.distance_to(at) > reach:
			continue
		if sheltered(at, t.global_position):
			if t is Player:
				(t as Player).say("Sheltered")
			continue
		t.hurt(amount, at, z)
		if t is Player:
			var away := t.global_position - at
			away.y = 0.0
			(t as Player).velocity += away.normalized() * 9.0 + Vector3.UP * 5.0


func _won_words() -> String:
	return "[objective]Astravale is taken[/objective]\nThe star is still at last"


func win() -> void:
	if phase == Phase.WON:
		return
	phase = Phase.WON
	owned[land.capital] = true
	set_tilt(Vector3.ZERO, 0.0)
	if Net.is_host():
		Net.astra_tilt(Vector3.ZERO)
	world.director.show_banner(_won_words(), 6.0)
	_changed()


## Everything standing goes still as the star does (World.on_dawn).
func dawn() -> void:
	AstraBeam.hear(world, "astra_won", world._player_camera_position(), 0.0)


# --- Every step ------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var target := elapsed()
	if _ship_clock < 0.0 or absf(target - _ship_clock) > 0.6:
		_ship_clock = target
	elif world.director.running:
		_ship_clock = lerpf(_ship_clock + delta, target, 0.03)
	for ship in ships:
		ship.place_at(_ship_clock, delta)
	if not _crew.is_empty() and _left_at >= 0.0 and _ship_clock > _left_at + 25.0:
		for hand in _crew: # (too far off to be seen from the land)
			hand.queue_free()
		_crew.clear()
	if phase == Phase.FLIGHT and world.director.running:
		_tick_flight(delta)
	_tick_tilt(delta)
	if not world.director.running and not world.director.sandbox:
		return
	_tick_respawn(delta)
	_tick_gifts(delta)
	if deciding():
		if phase == Phase.WAR:
			_tick_regions(delta)
			_tick_strikes(delta)
			_tick_muster(delta)
			_tick_orrery(delta)
		if _end_wait > 0.0:
			_end_wait -= delta
			if _end_wait <= 0.0:
				world.astra_ended()
		_tell_others(delta)
	_show_changes()


func _process(delta: float) -> void:
	_tick_own_canopy()
	_tick_standards(delta)


func _tick_own_canopy() -> void:
	var me := world.player
	if me == null:
		return
	if me.canopy and _my_canopy == null:
		_my_canopy = MeshInstance3D.new()
		_my_canopy.mesh = CampanaWar.canopy_mesh()
		_my_canopy.position = Vector3.UP * 3.4
		_my_canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		me.add_child(_my_canopy)
	if _my_canopy:
		_my_canopy.visible = me.canopy


func _say_once(key: String, when: bool, words: String) -> void:
	if when and not _told.has(key):
		_told[key] = true
		world.director.local_banner(words, 5.0)


# --- What every phone shows of it ------------------------------------------------------------------------

func _changed() -> void:
	_sent = ""


func _bits(list: Array[bool]) -> int:
	var out := 0
	for i in list.size():
		if list[i]:
			out |= 1 << i
	return out


func _tell_others(delta: float) -> void:
	if not Net.is_host():
		return
	_send_wait -= delta
	var key := "%d|%s|%d|%d|%d|%s|%d" % [_bits(owned), broken, strike, phase, chosen, votes, int(broadside_ready)]
	if _send_wait > 0.0 and key == _sent:
		return
	var urgent := key != _sent
	_send_wait = SEND_EVERY
	_sent = key
	Net.astra_state(state(), urgent)


var _send_wait := 0.0


func state() -> Array:
	return [phase, _bits(owned), broken, hold, resolve, strike, strike_lands, strike_on, chosen, chosen_at, broadside_ready, _left_at, votes]


## What the host says.
func follow(s: Array) -> void:
	if s.size() != 13:
		return
	phase = clampi(int(s[0]), 0, 3)
	for i in land.count:
		owned[i] = int(s[1]) & (1 << i) != 0
	if s[2] is PackedInt32Array and (s[2] as PackedInt32Array).size() == land.count:
		broken = s[2]
	if s[3] is PackedFloat32Array and (s[3] as PackedFloat32Array).size() == land.count:
		hold = s[3]
	resolve = clampf(float(s[4]), 0.0, RESOLVE_FULL)
	strike = clampi(int(s[5]), -1, land.count - 1)
	strike_lands = float(s[6])
	strike_on = bool(s[7])
	chosen = clampi(int(s[8]), -1, land.count - 1)
	chosen_at = float(s[9])
	broadside_ready = float(s[10])
	_left_at = float(s[11])
	if s[12] is Dictionary:
		votes = s[12]


## What has changed since the last step, shown and paid on this phone.
func _show_changes() -> void:
	var relight := false
	for i in land.count:
		if owned[i] != _was_owned[i]:
			_was_owned[i] = owned[i]
			relight = true
			if owned[i]:
				_taken_here(i)
			else:
				AstraBeam.hear(world, "region_lost", standard_at(i), 8.0)
		if broken[i] != _was_broken[i]:
			_was_broken[i] = broken[i]
	if relight:
		_relight()
	if strike != _was_strike:
		_was_strike = strike


func _taken_here(i: int) -> void:
	var at := standard_at(i)
	AstraBeam.hear(world, "region_taken", at, 10.0)
	world.show_ring(at + Vector3.UP * 0.2, HOLD_REACH * 2.5, FLAG_BLUE)
	if world.player and land.region_at(world.player.global_position, 12.0) == i or world.players.size() == 1:
		_pay(TAKEN_DOUBLOONS, TAKEN_XP)


func _pay(doubloons: int, xp: int) -> void:
	var me := world.player
	if me == null or me.dead:
		return
	if Game.mode != Game.Mode.SANDBOX:
		Game.doubloons += doubloons
		Game.save_soon()
	me.add_xp(xp)
	me.say("[objective]+%d doubloons, +%d XP[/objective]" % [doubloons, xp])


# --- The standards ---------------------------------------------------------------------------------------

## The Navy's standard (Mario, 23 Dec: "more unique"). No flag on a pole: a gold mast out of a claw, a yard bent like
## a new moon across it, and from the yard two sails that let themselves down as it is raised. Before the mast hangs a
## disc of light with the sign of the region it is flown over, and over it a crystal in two turning hoops that
## nothing holds. How far it has got is read from anywhere: sails, disc and crystal all say so.
const SAIL_LONG := 5.4 # by the mast; a sail is shorter toward the yard's end
const MAST_HIGH := 8.4

func _build_standard(i: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Standard%d" % i
	root.position = standard_at(i)
	world.add_child(root)
	var hue: Color = land.lights[i]
	var l := MagitechLook.fine()
	l.prism(Vector3(0, -0.3, 0), Vector3(0, 0.26, 0), 1.15, 0.95, 8, MapAstra.SHADE)
	l.prism(Vector3(0, 0.26, 0), Vector3(0, 0.36, 0), 1.0, 1.0, 8, MapAstra.GOLD)
	for k in 6: # the claw it is planted in
		var a := TAU * k / 6.0
		var out := Vector3(cos(a), 0, sin(a))
		MagitechLook.vane(l, [out * 0.95 + Vector3(0, 0.3, 0), out * 1.12 + Vector3(0, 0.75, 0), out * 0.8 + Vector3(0, 1.25, 0), out * 0.38 + Vector3(0, 1.6, 0)], 0.13, MagitechLook.GOLD if k % 2 == 0 else MagitechLook.IVORY)
	root.add_child(_bright(l.commit(), "Foot"))
	var pole := Node3D.new()
	pole.name = "Pole"
	pole.position.y = -9.0
	pole.visible = false
	root.add_child(pole)
	var p := MagitechLook.fine()
	p.prism(Vector3.ZERO, Vector3(0, MAST_HIGH, 0), 0.11, 0.045, 7, MagitechLook.GOLD)
	for y: float in [1.4, 2.9, 4.4]:
		p.prism(Vector3(0, y, 0), Vector3(0, y + 0.5, 0), 0.135, 0.125, 7, MagitechLook.IVORY)
		p.prism(Vector3(0, y + 0.5, 0), Vector3(0, y + 0.58, 0), 0.16, 0.16, 7, MagitechLook.PALE)
	for s: float in [-1.0, 1.0]:
		var yard: Array = []
		for k in 8:
			var u := k / 7.0
			yard.append(Vector3(s * (0.1 + u * SAIL_WIDE), _yard(u), 0).rotated(Vector3.UP, s * SAIL_BACK))
		for k in 7:
			p.prism(yard[k], yard[k + 1], 0.085 - k * 0.006, 0.079 - k * 0.006, 5, MagitechLook.GOLD.lightened(0.05 * (k % 2)))
		var tip: Vector3 = yard[7]
		MagitechLook.vane(p, [tip, tip + Vector3(s * 0.22, 0.3, 0), tip + Vector3(s * 0.16, 0.72, 0)], 0.05, MagitechLook.PALE)
		MagitechLook.vane(p, [Vector3(s * 0.05, 5.2, 0), Vector3(s * 0.52, 5.9, -0.2), yard[3]], 0.05, MagitechLook.DEEP_GOLD) # what braces it
	pole.add_child(_bright(p.commit(), "Mast"))
	for s: float in [-1.0, 1.0]:
		var sail := MeshInstance3D.new()
		sail.name = "SailL" if s < 0.0 else "SailR"
		sail.rotation.y = s * SAIL_BACK
		sail.mesh = _sail_mesh(s)
		sail.custom_aabb = AABB(Vector3(-4, 0, -2), Vector3(8, 10, 4))
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/standard.gdshader")
		sail.material_override = look
		sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pole.add_child(sail)
	# The disc, before and behind the mast at once: it turns to whoever looks (sigil.gdshader).
	var disc := MeshInstance3D.new()
	disc.name = "Disc"
	var face := QuadMesh.new()
	face.size = Vector2(2.0, 2.0)
	disc.mesh = face
	disc.position = Vector3(0, 5.3, 0)
	disc.custom_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	disc.sorting_offset = 1.0
	var emblem := ShaderMaterial.new()
	emblem.shader = load("res://assets/shaders/sigil.gdshader")
	emblem.set_shader_parameter("sign_", Icons.glyph(land.icons[i]))
	emblem.set_shader_parameter("hue", Vector3(hue.r, hue.g, hue.b))
	disc.material_override = emblem
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(disc)
	# The crystal over the mast, and its hoops.
	var crown := Node3D.new()
	crown.name = "Crown"
	crown.position.y = MAST_HIGH + 0.85
	pole.add_child(crown)
	var c := MagitechLook.fine()
	MagitechLook.gem(c, Vector3(0, 0.1, 0), Vector3.UP, 1.3, 0.24, hue)
	for k in 3:
		var a := TAU * k / 3.0
		MagitechLook.gem(c, Vector3(cos(a) * 0.4, -0.1, sin(a) * 0.4), Vector3(cos(a) * 0.3, 1, sin(a) * 0.3), 0.4, 0.07, hue.lightened(0.35), 4)
	var gem := _bright(c.commit(), "Gem")
	gem.material_override = MagitechLook.crystal_material()
	crown.add_child(gem)
	for k in 2:
		var h := MagitechLook.fine()
		MagitechLook.ring(h, Vector3.ZERO, Vector3.BACK, 0.78 + k * 0.22, 0.032, MagitechLook.GOLD if k == 0 else MagitechLook.PALE, 22, 0.0, 0.92 if k == 1 else 1.0)
		var hoop := _bright(h.commit(), "Hoop%d" % k)
		hoop.rotation = Vector3(0.5 - k * 0.9, 0, 0.3 * k)
		crown.add_child(hoop)
	# The light it stands in, seen from every other region.
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var tube := CylinderMesh.new()
	tube.top_radius = 0.35
	tube.bottom_radius = 0.8
	tube.height = 90.0
	tube.radial_segments = 10
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	beam.mesh = tube
	beam.position.y = 45.0
	var glow := ShaderMaterial.new()
	glow.shader = load("res://assets/shaders/astra_beacon.gdshader")
	beam.material_override = glow
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	# And the ring to hold.
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var floor_ := PlaneMesh.new()
	floor_.size = Vector2.ONE * HOLD_REACH * 2.0
	ring.mesh = floor_
	ring.position.y = 0.16
	var mark := ShaderMaterial.new()
	mark.shader = load("res://assets/shaders/hold_ring.gdshader")
	ring.material_override = mark
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	return root


static func _bright(mesh: Mesh, called: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


const SAIL_WIDE := 2.7
const SAIL_BACK := 0.5 # radians each is swept back, so that a standard is never seen edge on

## How high the yard is, this far out along it (0 at the mast, 1 at its end): a new moon, lying on its back.
static func _yard(u: float) -> float:
	return 6.9 + 1.55 * pow(u, 1.8) - 0.25 * sin(u * PI)


## A sail on one side of the mast. UV2.y: how long it is at that point of the yard (standard.gdshader).
static func _sail_mesh(s: float) -> Mesh:
	const COLS := 9
	const ROWS := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in ROWS:
		for c in COLS:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := float(c + k.x) / COLS
				var v := float(r + k.y) / ROWS
				var long := lerpf(SAIL_LONG, 3.5, pow(u, 1.3))
				var x := 0.14 + u * SAIL_WIDE * (1.0 - 0.36 * v) # it narrows toward the foot
				st.set_normal(Vector3(s * -0.18, 0.1, 1.0).normalized())
				st.set_uv(Vector2(u, v))
				st.set_uv2(Vector2(0, long))
				st.add_vertex(Vector3(s * x, _yard(u) - 0.05 - v * long, 0.0))
	return st.commit()


## Whose region it is, seen from anywhere: the light at its standard in their red, in gold while it can be
## raised, in the Armada's blue once it flies.
func beacon_colour(i: int) -> Color:
	if owned[i]:
		return Color(1.0, 0.55, 0.3) if strike == i else FLAG_BLUE
	return Color(1.0, 0.85, 0.45) if wards_left(i) == 0 else AstraModels.HEAT


func _tick_standards(delta: float) -> void:
	for i in standards.size():
		var root := standards[i]
		if i == land.capital:
			(root.get_node("Foot") as Node3D).visible = owned[i] # (until it is taken, somebody else stands there)
		var up := hold[i] if not owned[i] else maxf(hold[i], 0.35)
		var pole := root.get_node("Pole") as Node3D
		# The mast is up within the first third; from there it is the sails that come down.
		var want := lerpf(-7.4, 0.3, minf(1.0, up * 3.0)) if (wards_left(i) == 0 and i != land.capital) or owned[i] else -10.6
		pole.position.y = move_toward(pole.position.y, want, delta * 6.0)
		pole.visible = pole.position.y > -10.4
		if pole.visible and pole.is_visible_in_tree():
			_dress_standard(i, pole, up, delta)
		var beam := root.get_node("Beam") as MeshInstance3D
		var col := beacon_colour(i)
		(beam.material_override as ShaderMaterial).set_shader_parameter("hue", Vector3(col.r, col.g, col.b))
		(beam.material_override as ShaderMaterial).set_shader_parameter("strong", 1.0 if reachable(i) or owned[i] else 0.35)
		var ring := root.get_node("Ring") as MeshInstance3D
		ring.visible = i != land.capital and ((wards_left(i) == 0 and not owned[i]) or strike == i)
		if ring.visible:
			(ring.material_override as ShaderMaterial).set_shader_parameter("hue", Vector3(col.r, col.g, col.b))
			(ring.material_override as ShaderMaterial).set_shader_parameter("done", hold[i])


func _dress_standard(i: int, pole: Node3D, up: float, delta: float) -> void:
	var let_down := clampf((up - 0.12) / 0.88, 0.0, 1.0)
	var struck := strike == i and strike_on
	var hue: Color = land.lights[i] if not struck else Color(1.0, 0.45, 0.2).lerp(land.lights[i], 0.5 + 0.5 * sin(world.now * 7.0))
	for side: String in ["SailL", "SailR"]:
		var look := (pole.get_node(side) as MeshInstance3D).material_override as ShaderMaterial
		look.set_shader_parameter("out_", let_down)
		look.set_shader_parameter("hue", Vector3(hue.r, hue.g, hue.b))
	var emblem := (pole.get_node("Disc") as MeshInstance3D).material_override as ShaderMaterial
	emblem.set_shader_parameter("done", up)
	emblem.set_shader_parameter("hue", Vector3(hue.r, hue.g, hue.b))
	var crown := pole.get_node("Crown") as Node3D
	var pace := 0.5 if owned[i] and not struck else 1.2 + up * 3.0
	crown.rotation.y += delta * pace * 0.7
	(crown.get_node("Hoop0") as Node3D).rotate_object_local(Vector3.UP, delta * pace)
	(crown.get_node("Hoop1") as Node3D).rotate_object_local(Vector3.RIGHT, -delta * pace * 0.8)
	(crown.get_node("Gem") as Node3D).scale = Vector3.ONE * (0.45 + 0.55 * up)
