class_name NightPressure
extends RefCounted
## How hard the night presses, and that it always finds you (DEC-071). Three things, the same on every map:
##   the climb    the crowd grows in a straight line from the first minute to the last: how many, and how strong they
##                are, by the hour, the difficulty and how many of you play. No rush at the end, and room for a boss.
##   the drift    whoever has nothing better to do makes for one of you, a stretch at a time, and not round and round
##                the spot where it rose. Light draws them from further off.
##   the watch    a clock for each of you: left alone for too long, and a party comes, from wherever it is.
## It never finds who cannot be found: the unseen, and who sits by Selvaria's lit lodge.

const START := [0.35, 0.36, 0.38] # of the whole crowd, as the night begins: easy, normal, hard
const EACH_MORE := 0.4 # the crowd, for each other player
const MOST := 42 # at once, however many play: what a phone can carry
const BOSS_ROOM := 0.6 # of the crowd, while a boss lives
const KEEN := [-0.15, 0.0, 0.2] # how far on the night feels, in the kinds that come
const HOUR := [0.85, 1.0, 1.25] # how soon each kind begins to come, and how often the special ones
const DRIFTS := [0.6, 0.75, 0.9] # of all who roam, how many make for you
const SETTLING := 40.0 # seconds before they make for you: you are looking for a weapon
const STRIDE := 24.0 # metres of the way at a time
const LURED := [30.0, 40.0, 50.0] # metres from which light draws them
const LURE_EVERY := 2.5
const PATIENCE := [40.0, 28.0, 20.0] # seconds anybody is left alone
const CONTACT := 14.0 # metres: this near, or hunting you from HUNTS, you are not alone
const HUNTS := 30.0
const LONG_ALONE := 2.0 # times as long, and whoever is hunting you without ever arriving counts for nothing
const REACH := 70.0 # metres from which a party is called; further, others rise nearer
const RISE := Vector2(24.0, 40.0) # where they rise, out of sight
const SPARE := 2 # over the crowd, so that a party can always come

var world: World
var company := 0 # how many play, where a trial says otherwise
var quiet := {} # Target -> seconds alone
var unmet := {} # Target -> seconds since anything of theirs was near
var _lure := 0.0
var _look := 0.0


func _init(w: World) -> void:
	world = w


static func level() -> int:
	return clampi(Game.difficulty, 0, 2)


func others() -> int:
	return maxi(0, (company if company > 0 else world.players.size()) - 1)


## How many of you there are, in what comes against you.
func party() -> float:
	return 1.0 + EACH_MORE * others()


## 0 as the night begins, 1 at its end.
func hour() -> float:
	return clampf(world.director.elapsed / maxf(1.0, world.director.match_length()), 0.0, 1.0)


## How strong are the kinds that come: the hour, and how hard the game is, and how many play it.
func heat() -> float:
	return clampf(hour() + float(KEEN[level()]) + 0.05 * others(), 0.0, 1.2)


## The clock the kinds go by.
func kinds_hour() -> float:
	return world.director.elapsed * float(HOUR[level()])


## Between one special visitor and the next, of what is written for it.
func wait_share() -> float:
	return 1.0 / (float(HOUR[level()]) * (1.0 + 0.12 * others()))


func boss_here() -> bool:
	return world.zombies.any(func(z: Zombie) -> bool: return z.is_boss() and z.is_alive())


## How many there should be now, of a crowd this size for one.
func crowd(whole: float) -> int:
	var many := whole * lerpf(float(START[level()]), 1.0, hour()) * party()
	if boss_here():
		many *= BOSS_ROOM
	return mini(MOST, roundi(many))


# --- Who can be found ------------------------------------------------------------------------------------

func findable(p: Target) -> bool:
	if p.dead or p.puppeteer or p.is_unseen():
		return false
	if world.selva_hunt and (world.selva_hunt.calm_at(p.global_position) or p.sight_factor() < 0.5):
		return false # (by the lit lodge, or in a thicket: Selvaria's own rules)
	return true


## Where one that roams goes next: some of the way to the nearest of you; INF if it has no one to go to.
func drift(z: Zombie) -> Vector3:
	if world.director.elapsed < SETTLING or not z.drifts or z.def.get("fixture", false) or z.def.get("rooted", false):
		return Vector3.INF
	var p := world.nearest_player(z.position)
	if p == null or not findable(p) or world.astra_war and z.position.distance_to(p.global_position) > 45.0:
		return Vector3.INF # (in a war for regions each keeps to its own)
	if world.portals and world.portals.island_of(z.position) != world.portals.island_of(p.global_position):
		return Vector3.INF # (another island: whoever is alone there has a party sent, _watch)
	var to := p.global_position - z.position
	to.y = 0.0
	var far := to.length()
	if far < 10.0:
		return Vector3.INF # (here: it looks about)
	var ahead := to / far
	for tries in 5:
		var at := z.position + ahead.rotated(Vector3.UP, randf_range(-0.35, 0.35) * (1 + tries)) * minf(far - 4.0, STRIDE)
		if absf(at.x) > world.half_size - 1.0 or absf(at.z) > world.half_size - 1.0 or not world.grid.is_free(world.grid.to_cell(at)):
			continue
		return at # (the way there is asked for in its turn, like any other: never here, for a whole crowd at once)
	return p.global_position


func reaches(z: Zombie, at: Vector3) -> bool:
	return z.flies or z.phases or world.grid.line_is_open(z.position, at) or world.grid.path(world.footing(z.position), world.footing(at)).size() >= 2


# --- Every moment, on the deciding phone -------------------------------------------------------------------

func tick(delta: float) -> void:
	if world.fort:
		return # (there they come for the gates)
	_lure -= delta
	if _lure <= 0.0:
		_lure = LURE_EVERY
		_draw_by_light()
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		if not Net.fog_rules():
			_watch(0.5)


func lit(p: Target) -> bool:
	return (p as Player).is_lit() if p is Player else world.in_firelight(p.global_position)


func _draw_by_light() -> void:
	for p: Target in world.players:
		if not findable(p) or not lit(p):
			continue
		var reach := float(LURED[level()])
		for z: Zombie in world.zombies:
			if z.is_alive() and not z.dormant and z.state == Zombie.State.ROAM and z.position.distance_squared_to(p.global_position) < reach * reach:
				z.hear(p.global_position + Vector3(randf_range(-4.0, 4.0), 0, randf_range(-4.0, 4.0)))


func alone(p: Target, met := false) -> bool:
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.dormant or z.stone or z.def.get("fixture", false):
			continue
		var far := z.position.distance_to(p.global_position)
		if far < CONTACT or not met and far < HUNTS and z.is_hunting():
			return false
	return true


func _watch(delta: float) -> void:
	for p: Target in world.players:
		if not findable(p):
			quiet[p] = 0.0
			unmet[p] = 0.0
			continue
		quiet[p] = float(quiet.get(p, 0.0)) + delta if alone(p) else 0.0
		unmet[p] = float(unmet.get(p, 0.0)) + delta if alone(p, true) else 0.0
		if float(quiet[p]) >= float(PATIENCE[level()]) or float(unmet[p]) >= float(PATIENCE[level()]) * LONG_ALONE:
			var came := send(p) > 0
			quiet[p] = 0.0 if came else float(PATIENCE[level()]) - 4.0
			unmet[p] = 0.0 if came else float(unmet[p]) - 4.0


## Between two and five of them, the later the more.
func party_size() -> int:
	return clampi(roundi(lerpf(1.6, 4.4, heat())), 1, 5)


## A party for somebody left alone: those who are near enough and have a way there, and then others who rise nearer, in
## place of the ones furthest from everybody. How many are on their way.
func send(p: Target) -> int:
	if world.astra_war:
		return world.astra_war.patrol(p, party_size())
	var want := party_size()
	var near: Array = world.zombies.filter(func(z: Zombie) -> bool:
		return free_to_go(z) and z.position.distance_to(p.global_position) < REACH)
	near.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.position.distance_squared_to(p.global_position) < b.position.distance_squared_to(p.global_position))
	var gone := 0
	for i in mini(near.size(), want + 2):
		if gone < want and reaches(near[i], p.global_position):
			(near[i] as Zombie).go_for(p)
			gone += 1
	while gone < want:
		if not _raise(p):
			break
		gone += 1
	return gone


func free_to_go(z: Zombie) -> bool:
	return z.is_alive() and not z.dormant and not z.stone and not z.is_boss() and not z.is_hunting() and z.campana_rope < 0 and z.carrier == null \
			and not z.def.get("fixture", false) and not z.def.get("rooted", false) and not (world.campana_war and world.campana_war.fighting_armada(z))


func _raise(p: Target) -> bool:
	var kind := world.director.common_roamer()
	if kind == "":
		return false
	var at := Vector3.INF
	for tries in 4:
		var spot := world.spawn_point_near(p.global_position, RISE.x, RISE.y, func(a: Vector3) -> bool:
			return not world.players.any(func(o: Target) -> bool: return not o.dead and (o.global_position.distance_to(a) < 18.0 or world.has_line_of_sight(o.eye_position(), a + Vector3.UP))) \
					and world.storm_at(a) == null and (world.selva_hunt == null or not world.selva_hunt.calm_at(a)))
		if spot != Vector3.INF and world.grid.path(spot, p.global_position).size() >= 2:
			at = spot
			break
	if at == Vector3.INF: # nowhere hidden: somewhere far enough, then
		at = world.spawn_point_near(p.global_position, RISE.y - 8.0, RISE.y + 14.0)
		if at == Vector3.INF or world.grid.path(at, p.global_position).size() < 2:
			return false
	if world.count_living() >= world.director.target_population() + SPARE:
		var idle := _furthest()
		if idle == null:
			return false
		idle.release()
	if not world.spawn_zombie(kind, at):
		return false
	(world.zombies.back() as Zombie).go_for(p)
	return true


func _furthest() -> Zombie:
	var best: Zombie = null
	var best_d := 40.0
	for z: Zombie in world.zombies:
		if not free_to_go(z) or z.hero or z.is_miniboss() or z.named_bar():
			continue
		var near := INF
		for p: Target in world.players:
			near = minf(near, z.position.distance_to(p.global_position))
		if near > best_d:
			best_d = near
			best = z
	return best
