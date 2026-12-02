class_name VaelSites
extends RefCounted
## Port Vael's landings, lanes and supply spots. They use the same walkability as the AI and keep
## spawn decisions on the host. Height comes from the ground, including the authored ramps.

enum Shore { ANY, DRY, WATERLINE, EXPOSED, FLOODED }
const PLAYER_CLEARANCE := 3.5
const MOB_CLEARANCE := 1.4
const CACHE_CLEARANCE := 3.0
const QUIET_LIMIT := 10.0
const CONTACT_RANGE := 20.0
const ROUTE_TRIES := 12

var _quiet: Dictionary = {}

var world: World


func _init(on: World) -> void:
	world = on


func accessible(at: Vector3) -> bool:
	return world._inside_play(at, 2.0) and world.grid.is_free(world.grid.to_cell(at)) and world.in_reach(at)


func _shore_allows(at: Vector3, shore: Shore) -> bool:
	match shore:
		Shore.DRY: return not world.tide.flooded(at)
		Shore.WATERLINE: return at.y < MistTide.HIGH_Y + 0.4
		Shore.EXPOSED: return at.y < MistTide.HIGH_Y + 0.4 and not world.tide.flooded(at)
		Shore.FLOODED: return world.tide.flooded(at)
	return true


func _live_players() -> Array[Target]:
	var live: Array[Target] = []
	for p: Target in world.players:
		if is_instance_valid(p) and not p.dead:
			live.append(p)
	return live


## Each candidate is checked against every living player. A separated group can get enemies on both
## sides of the map, while a doorway occupied by a teammate cannot become a spawn point.
func enemy_site(lo := 16.0, hi := 38.0, shore := Shore.ANY, focus: Target = null, hidden_only := false) -> Vector3:
	var live := _live_players()
	if live.is_empty():
		return Vector3.INF
	if focus == null:
		focus = live.pick_random()
	var pool := world.vael_approaches.duplicate()
	# A player off the marked routes still gets pressure, including in the back streets.
	for i in 64:
		var angle := randf() * TAU
		pool.append(focus.global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(lo, hi))
	var ranked: Array = []
	var min_sq := lo * lo
	var max_sq := hi * hi
	for candidate: Vector3 in pool:
		var from_focus := _flat_delta(candidate, focus.global_position)
		var dist_sq := from_focus.length_squared()
		if dist_sq < min_sq or dist_sq > max_sq:
			continue
		var too_close := false
		for p: Target in live:
			if _flat_delta(candidate, p.global_position).length_squared() < min_sq:
				too_close = true
				break
		if too_close or not accessible(candidate):
			continue
		candidate.y = world.ground_at(candidate)
		if not _shore_allows(candidate, shore) or not _room_for_enemy(candidate):
			continue
		if world.fog and not world.fog.contains(candidate, -4.0):
			continue
		var behind := from_focus.normalized().dot(focus.look_direction()) < 0.25
		var value := randf_range(0.0, 13.0) - sqrt(dist_sq) * 0.23 + (8.0 if behind else 0.0)
		ranked.append([candidate, value])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	var fallback := Vector3.INF
	for i in mini(ROUTE_TRIES, ranked.size()):
		var candidate: Vector3 = ranked[i][0]
		if not _route_within(candidate, focus.global_position, hi * 1.8):
			continue
		if _hidden_from(candidate, live):
			return candidate
		if fallback == Vector3.INF:
			fallback = candidate
	return Vector3.INF if hidden_only else fallback


func _hidden_from(at: Vector3, live: Array[Target]) -> bool:
	for p: Target in live:
		var to := at - p.global_position
		var facing := _flat_delta(at, p.global_position).normalized()
		if to.length_squared() < 64.0 or (facing.dot(p.look_direction()) > 0.25 and world.has_line_of_sight(p.eye_position(), at + Vector3.UP * 1.35)):
			return false
	return true


func _route_within(from: Vector3, to: Vector3, limit: float) -> bool:
	if world.grid.line_is_open(from, to):
		return true
	var route := world.grid.path(from, to)
	if route.size() < 2:
		return false
	var distance := 0.0
	for i in range(1, route.size()):
		distance += route[i - 1].distance_to(route[i])
		if distance > limit:
			return false
	return true


## Keep a separate clock for each co-op player, including players who explore different streets.
func maintain_pressure(id: String, budget: int, step: float) -> void:
	var live := _live_players()
	if live.is_empty():
		_quiet.clear()
		return
	live.shuffle()
	var quiet := {}
	var focus: Target = live.front()
	for p: Target in live:
		quiet[p] = 0.0 if _has_contact(p) else minf(float(_quiet.get(p, 0.0)) + step, QUIET_LIMIT + 10.0)
		if float(quiet[p]) > float(quiet[focus]):
			focus = p
	_quiet = quiet
	var recovering := float(_quiet[focus]) >= QUIET_LIMIT
	var full := world.count_living() >= budget
	var stale: Zombie = null
	if full:
		if not recovering:
			return
		stale = _stale_roamer(live)
		if stale == null:
			return
	var at := enemy_site(13.0, 29.0, Shore.ANY, focus, true) if recovering else Vector3.INF
	if at == Vector3.INF:
		at = enemy_site(16.0, 38.0, Shore.ANY, focus, full)
	if at == Vector3.INF:
		return
	# A failed pool lookup leaves the old enemy in play.
	if world.spawn_zombie(id, at, focus):
		if stale:
			stale.release()
		_quiet[focus] = 0.0


func _has_contact(p: Target) -> bool:
	var walkers: Array[Zombie] = []
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.dormant or z.def.get("fixture", false):
			continue
		var d := _flat_delta(z.global_position, p.global_position).length_squared()
		if d >= CONTACT_RANGE * CONTACT_RANGE:
			continue
		if z._airborne:
			return true
		if z.flies or z.phases or z.is_boss() or d <= 16.0:
			if world.has_line_of_sight(z.centre(), p.eye_position()):
				return true
		if not z.flies and not z.def.get("rooted", false):
			walkers.append(z)
	var at := p.global_position
	walkers.sort_custom(func(a: Zombie, b: Zombie) -> bool:
		return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	for i in mini(3, walkers.size()):
		if _route_within(walkers[i].position, at, 24.0):
			return true
	return false

func _stale_roamer(live: Array[Target]) -> Zombie:
	var stale: Zombie = null
	var distance := 18.0 * 18.0
	for z: Zombie in world.zombies:
		if not z.vael_roamer or not z.is_alive() or z.dormant or z.is_boss() or z.is_miniboss() or z._airborne or z.is_warning():
			continue
		var near := INF
		for p: Target in live:
			near = minf(near, _flat_delta(z.position, p.global_position).length_squared())
		if near > distance and _hidden_from(z.position, live) and not live.any(func(p: Target) -> bool:
			return near < CONTACT_RANGE * CONTACT_RANGE and _route_within(z.position, p.global_position, 24.0)):
			distance = near
			stale = z
	return stale


func spawn_pack(id: String, count: int, shore: Shore) -> int:
	var centre := enemy_site(26.0, 45.0, shore)
	if centre == Vector3.INF:
		centre = enemy_site(26.0, 62.0)
	if centre == Vector3.INF:
		return 0
	var came := 1 if world.spawn_zombie(id, centre) else 0
	if came == 0:
		return 0
	var live := _live_players()
	var turn := randf() * TAU
	for i in 12:
		if came >= count:
			break
		var angle := turn + i * TAU / 12.0
		var at := centre + Vector3(cos(angle), 0, sin(angle)) * 2.5
		if not accessible(at) or not world.grid.line_is_open(centre, at) or not _room_for_enemy(at):
			continue
		if live.any(func(p: Target) -> bool: return _flat_delta(at, p.global_position).length_squared() < 22.0 * 22.0):
			continue
		if world.fog and not world.fog.contains(at, -4.0):
			continue
		at.y = world.ground_at(at)
		if absf(at.y - centre.y) <= 0.9 and world.spawn_zombie(id, at):
			came += 1
	return came


## Try different centres and rotations before placing any arms. A wreck or pier can cut off half
## of one ring, even if its centre is clear. Prefer a complete ring and keep it near the coast party.
func kraken_sites(radius: float, count: int) -> Array[Vector3]:
	var best: Array[Vector3] = []
	var live := _live_players()
	for reach: Vector2 in [Vector2(3, 15), Vector2(8, 30), Vector2(14, 62), Vector2(22, 110)]:
		for attempt in 4:
			var centre := enemy_site(reach.x, reach.y, Shore.FLOODED)
			if centre == Vector3.INF:
				break
			var turn := randf() * TAU
			for rotation in 3:
				var ring: Array[Vector3] = []
				for i in count:
					var angle := turn + (i + float(rotation) / 3.0) * TAU / count
					var at := centre + Vector3(cos(angle), 0, sin(angle)) * radius
					if not accessible(at) or not world.tide.flooded(at) or not _room_for_enemy(at):
						continue
					if live.any(func(p: Target) -> bool: return _flat_delta(at, p.global_position).length_squared() < PLAYER_CLEARANCE * PLAYER_CLEARANCE):
						continue
					at.y = world.ground_at(at)
					ring.append(at)
				if ring.size() == count:
					return ring
				if ring.size() > best.size():
					best = ring
	return best


func _room_for_enemy(at: Vector3) -> bool:
	for z: Zombie in world.zombies:
		if z.is_alive() and _flat_delta(z.global_position, at).length_squared() < MOB_CLEARANCE * MOB_CLEARANCE:
			return false
	return true


func pickup_site(kind: int) -> Vector3:
	var live := _live_players()
	if live.is_empty():
		return Vector3.INF
	var focus: Target = live.pick_random()
	var supplies := kind in [Pickup.Kind.FOOD, Pickup.Kind.ARROWS]
	var best := Vector3.INF
	var score := -INF
	for at: Vector3 in world.loot_spots:
		var dist := _flat_delta(at, focus.global_position).length()
		if dist > (76.0 if supplies else 102.0):
			continue
		if not can_stock(at, supplies) or live.any(func(p: Target) -> bool: return _flat_delta(at, p.global_position).length_squared() < PLAYER_CLEARANCE * PLAYER_CLEARANCE):
			continue
		# Food and arrows favour nearby routes. Weapons and potions have room to land farther out.
		var value := randf_range(0.0, 18.0) - absf(dist - (24.0 if supplies else 45.0)) * 0.38
		if value > score:
			best = at
			score = value
	if best != Vector3.INF:
		return best
	# When the versus fog closes over the marked sites, keep supplying the remaining ground.
	if world.fog:
		for i in 18:
			var angle := randf() * TAU
			var at := focus.global_position + Vector3(cos(angle), 0, sin(angle)) * randf_range(6.0, 18.0)
			if can_stock(at, supplies, 4.0) and not live.any(func(p: Target) -> bool: return _flat_delta(at, p.global_position).length_squared() < PLAYER_CLEARANCE * PLAYER_CLEARANCE):
				return at
	return Vector3.INF


func holds_supplies(at: Vector3) -> bool:
	if world.fog:
		return false
	return world.cache_spots.any(func(cache: Vector3) -> bool: return _flat_delta(at, cache).length_squared() < 0.01)


func can_stock(at: Vector3, supplies: bool, separate := World.PICKUP_APART, stocking_cache := false) -> bool:
	if not accessible(at) or (world.fog and not world.fog.contains(at, -3.0)):
		return false
	# Reserve the apron of each supply rack for its own stock. Ordinary loot can otherwise
	# land beside the rack and prevent the exploration reward from ever appearing.
	if not stocking_cache and not world.fog:
		for rack: Vector3 in world.cache_spots:
			if _flat_delta(at, rack).length_squared() < CACHE_CLEARANCE * CACHE_CLEARANCE:
				return false
	var y := world.ground_at(at)
	if y < (MistTide.HIGH_Y if supplies else world.tide.level) + 0.06:
		return false
	var gap_sq := separate * separate
	for p: Pickup in world.pickups:
		if _flat_delta(p.global_position, at).length_squared() < gap_sq:
			return false
	return true


func patrol(from: Vector3) -> Vector3:
	var points := world.pois
	if points.is_empty():
		return from
	for i in 8:
		var at: Vector3 = points.pick_random()
		var dist := _flat_delta(at, from).length_squared()
		if dist >= 8.0 * 8.0 and dist <= 40.0 * 40.0 and accessible(at):
			return at
	return from


static func _flat_delta(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(a.x - b.x, 0.0, a.z - b.z)
