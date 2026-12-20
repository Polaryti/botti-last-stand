class_name CampanaMind
extends MesenllaMind
## What the tribes' new fighters do on Campanara (docs/CAMPANARA.md), worked out on the host (or alone):
##   bell_silencer  makes for the nearest ringing tower, the way round what stands between kept by
##                  PathGrid.route (LL-033); at the foot of its ladder it climbs (CLIMB_TIME), and at the
##                  top it muffles the bell with tar and wool, hammering (MUFFLE_TIME): the tower falls
##                  silent (CampanaWar.silence). It stays up there, and while it lives the tower cannot be
##                  rung again (muffled_by_living): shoot it down. Someone in its way at the foot is fought.
##                  Struck down on the ladder or at the top, it falls to the foot.
##   kite_raider    launched high (Director._tick_campanara), it glides down under its kite (pose "Hang",
##                  GLIDE_SPEED, GLIDE_SINK) on whoever it marked: onto the ground near them, or onto
##                  Vespers' deck if they ride it, where it fights in the deck's own frame. A blow there
##                  may knock it over the side (OVERBOARD); a long fall kills it.
##   godsbreaker_ram rolls for the Carillon's door (World.carillon "rope_at"), its way kept by
##                  PathGrid.route; whatever of the Armada stands in front of it is crushed (CRUSH), a
##                  player run down is thrown aside and hurt. At the door it breaks it (CampanaWar.breach).
## The tower it goes for, and how far up it is, other phones see in its body's place and pose.

const KINDS := ["bell_silencer", "kite_raider", "godsbreaker_ram"]
const GLIDE_SPEED := 8.5
const GLIDE_SINK := 2.4
const LAND_REACH := 1.6
const OVERBOARD := 0.4 # the chance a blow on the deck knocks a Kite-Raider over the side
const FALL_KILLS := 6.0 # metres: a fall from higher than this kills
const DECK_SPEED := 3.0
const RAM_CRUSH_REACH := 3.4 # in front of the Ram
const RAM_CRUSH := 1.4 # of its damage, to the Armada; a player takes RAM_RUN of it and is thrown
const RAM_RUN := 0.6
const RAM_CRUSH_EVERY := 1.2
const DOOR_REACH := 4.0
## The Ram's road: up from the Harbour, round the south of the cathedral, to its door in the west.
## The Processional Way (tools/make_campanara_map.py PROC1-3): up round the Founders' Quarter, the
## Ringers' Walk and the Crown to the Carillon's door.
const RAM_PATH := [Vector3(79.8, 18.1, -24.1), Vector3(79.1, 20.2, -33.7), Vector3(76.3, 22.4, -43.0), Vector3(71.4, 24.5, -51.8),
	Vector3(64.6, 26.6, -59.9), Vector3(56.0, 28.8, -66.9), Vector3(46.0, 30.9, -72.6), Vector3(34.9, 33.0, -77.0), Vector3(28.5, 33.0, -61.2),
	Vector3(19.2, 33.0, -48.1), Vector3(9.9, 34.7, -49.0), Vector3(0.5, 36.4, -48.6), Vector3(-8.6, 38.1, -46.9), Vector3(-17.3, 39.8, -44.0),
	Vector3(-25.1, 41.5, -39.9), Vector3(-32.0, 43.2, -34.8), Vector3(-37.6, 44.9, -28.8), Vector3(-41.9, 46.6, -22.1), Vector3(-44.6, 48.3, -14.9),
	Vector3(-45.8, 50.0, -7.5), Vector3(-28.8, 50.0, -6.9), Vector3(-23.5, 50.0, -14.8), Vector3(-22.9, 51.2, -9.7), Vector3(-20.6, 52.3, -4.7),
	Vector3(-16.7, 53.5, -0.2), Vector3(-11.4, 54.7, 3.6), Vector3(-5.0, 55.8, 6.6), Vector3(2.2, 57.0, 8.6), Vector3(9.9, 58.2, 9.5),
	Vector3(17.8, 59.3, 9.2), Vector3(25.3, 60.5, 7.8), Vector3(32.2, 61.7, 5.3), Vector3(38.1, 62.8, 1.9), Vector3(42.7, 64.0, -2.2), Vector3(31.1, 64.0, -9.0)]
const RAM_STUCK := 3.0
const CLIMB_TIME := 9.0
const MUFFLE_TIME := 4.0
const STRIKE_EVERY := 0.8
const FIGHT_REACH := 2.4 # someone this near, on the ground, is fought before the climb
const REROUTE := 1.5

var tower := -1
var climb := 0.0
var muffling := 0.0
var _strike := 0.0
var _route := PackedVector3Array()
var _route_i := 0
var _route_left := 0.0
var deck_local := Vector3.ZERO # a Kite-Raider on Vespers' deck: where, in the deck's frame
var _fall_from := 0.0
var _fall_v := 0.0
var _crush := 0.0
var _rumble := 0.0
var _way := -1
var _stuck := 0.0
var _best_d := INF


static func handles(id: String) -> bool:
	return id in KINDS


func _init(id: String) -> void:
	super(id)
	phase = "glide" if id == "kite_raider" else "roll" if id == "godsbreaker_ram" else "seek"


## Whether a living Silencer holds this tower's bell muffled (at the top, or muffling it).
static func muffled_by_living(w: World, i: int) -> bool:
	for z: Zombie in w.zombies:
		if z.is_alive() and z.mesenlla_mind is CampanaMind:
			var mind := z.mesenlla_mind as CampanaMind
			if mind.tower == i and mind.phase in ["muffle", "hold"]:
				return true
	return false


## The tower a Silencer is climbing or holding, for the HUD and the bots (-1 if none).
static func climbing(z: Zombie) -> int:
	if z.mesenlla_mind is CampanaMind and (z.mesenlla_mind as CampanaMind).phase in ["climb", "muffle", "hold"]:
		return (z.mesenlla_mind as CampanaMind).tower
	return -1


func tick(z: Zombie, target: Target, _to: Vector3, dist: float, delta: float) -> bool:
	match kind:
		"bell_silencer": return _silencer(z, target, dist, delta)
		"kite_raider": return _raider(z, target, dist, delta)
		"godsbreaker_ram": return _ram(z, target, dist, delta)
	return false


# --- The Kite-Raider -----------------------------------------------------------------------------

## Whether someone rides Vespers, and who (or null).
static func _rider(w: World) -> Target:
	var war := w.campana_war
	if war == null or war.vespers == null:
		return null
	for p: Target in w.players:
		if p is Player and (p as Player).aboard == war.vespers.index and not (p as Player).dead:
			return p
		if p is Avatar and (p as Avatar).deck_ship == war.vespers.index and not (p as Avatar).dead:
			return p
	return null


func _raider(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var w := z.world
	var war := w.campana_war
	match phase:
		"glide":
			var rider := _rider(w)
			var aim: Vector3
			var onto_deck := rider != null and rider.global_position.distance_to(z.position) < 90.0
			if onto_deck:
				aim = rider.global_position + Vector3(0, 0.2, 0)
			elif target:
				aim = target.global_position
			else:
				aim = z.position + Vector3(-5, -10, 0)
			var flat := Vector3(aim.x - z.position.x, 0, aim.z - z.position.z)
			var step := flat.normalized() * minf(flat.length(), GLIDE_SPEED * delta)
			var sink := GLIDE_SINK * delta
			# Coming in over the target, it drops faster to meet it.
			if flat.length() < 12.0:
				sink = maxf(sink, (z.position.y - aim.y) * delta * 1.2)
			z.position += step
			z.position.y = maxf(z.position.y - sink, aim.y if onto_deck else -100.0)
			z.velocity = step / maxf(delta, 0.001)
			_face(z, aim, delta, 4.0)
			z._play("Hang")
			var ground := w.ground_at(z.position)
			if onto_deck and flat.length() < LAND_REACH and absf(z.position.y - aim.y) < 1.6:
				phase = "deck"
				deck_local = war.vespers.deck_clamp(war.vespers.deck_transform().affine_inverse() * z.position)
				w.sfx_at("raider_voice", z.position, 0.0)
				return true
			if z.position.y <= ground + 0.05:
				z.position.y = ground
				phase = "" # down: it fights like any other
				z._play("Idle")
				w.sfx_at("raider_voice", z.position, 0.0)
				return false
			return true
		"deck":
			if war == null or war.vespers == null:
				phase = "fall"
				return true
			var ship := war.vespers
			var xf := ship.deck_transform()
			var rider := _rider(w)
			if rider == null:
				phase = "fall" # nobody left to fight up here: over the side
				_fall_from = z.position.y
				_fall_v = 0.0
				return true
			var want := xf.affine_inverse() * rider.global_position
			var to := Vector3(want.x - deck_local.x, 0, want.z - deck_local.z)
			if to.length() > 1.4:
				deck_local = ship.deck_clamp(deck_local + to.normalized() * DECK_SPEED * delta)
				z._play("Walking_A")
			z.position = xf * deck_local
			z.velocity = ship.velocity
			_face(z, rider.global_position, delta, 8.0)
			var d := z.position.distance_to(rider.global_position)
			if d < 2.0:
				z._combat(rider, d, delta)
			return true
		"fall":
			_fall_v += 9.8 * delta
			z.position.y -= _fall_v * delta
			z._play("Hit_A")
			var ground := z.world.ground_at(z.position)
			if z.position.y <= ground:
				z.position.y = ground
				phase = ""
				if _fall_from - ground > FALL_KILLS:
					z.next_hitter = -1
					z.take_damage(9999.0, Vector3.UP, 0.0, z.centre())
				return false
			return true
	return false


# --- The Godsbreaker Ram -------------------------------------------------------------------------

func _ram(z: Zombie, target: Target, _dist: float, delta: float) -> bool:
	var w := z.world
	var war := w.campana_war
	if war == null or phase != "roll":
		return false
	var door: Vector3 = w.carillon.get("rope_at", Vector3(-10, 13, 4))
	var flat := Vector2(door.x - z.position.x, door.z - z.position.z).length()
	if flat < DOOR_REACH:
		phase = "broke"
		war.breach(z)
		return true
	# Along its road, from the nearest point ahead of it; a point it cannot reach in RAM_STUCK is passed by.
	if _way < 0:
		_way = 0
		var best := INF
		for i in RAM_PATH.size():
			var d := Vector2(RAM_PATH[i].x - z.position.x, RAM_PATH[i].z - z.position.z).length()
			if d < best:
				best = d
				_way = i
	var goal: Vector3 = door if _way >= RAM_PATH.size() else RAM_PATH[_way]
	var to := Vector3(goal.x - z.position.x, 0, goal.z - z.position.z)
	if to.length() < 2.5 and _way < RAM_PATH.size():
		_way += 1
		_stuck = 0.0
		_best_d = INF
	var dir := to.normalized() if to.length() > 0.05 else Vector3.ZERO
	if _stuck > 1.0:
		# Held up by a tree or a wall: it works round it, one way then the other.
		dir = dir.rotated(Vector3.UP, 1.1 if int(_stuck * 0.8) % 2 == 0 else -1.1)
	var speed := z._speed * (0.5 if z._slow > 0.0 else 1.0)
	var from := z.position
	z.velocity = dir * speed * z._tick_every
	z.move_and_slide()
	z.velocity /= maxf(1.0, z._tick_every)
	# Held up: no nearer its next point for a while. It works round, and in the end goes on to the next.
	var left := Vector2(goal.x - z.position.x, goal.z - z.position.z).length()
	if left < _best_d - 0.4:
		_best_d = left
		_stuck = 0.0
	else:
		_stuck += delta
		if _stuck > RAM_STUCK * 2.0 and _way < RAM_PATH.size():
			_way += 1
			_stuck = 0.0
			_best_d = INF
	z.position.y = w.ground_at(z.position)
	_face(z, z.position + dir, delta, 1.5)
	_rumble -= delta
	if _rumble <= 0.0:
		_rumble = 3.0
		w.sfx_at("ram_roll", z.position, 2.0)
	# Crushing what stands in front of it.
	_crush -= delta
	var ahead := z.position + Vector3(sin(z.rotation.y), 0, cos(z.rotation.y)) * 3.0
	if _crush <= 0.0:
		var hit := false
		for a: Ally in w.allies:
			if not a.dead and a.remote_owner == 0 and a.position.distance_to(ahead) < RAM_CRUSH_REACH:
				a.hurt(z._damage * RAM_CRUSH, z.position, z)
				hit = true
		for p: Target in w.players:
			if p.global_position.distance_to(ahead) < RAM_CRUSH_REACH * 0.7 and p is Player and not (p as Player).dead:
				(p as Player).hurt(z._damage * RAM_RUN, z.position, z)
				hit = true
		if hit:
			_crush = RAM_CRUSH_EVERY
			z._current_anim = "m_charge"
			w.sfx_at("ram_crash", ahead, 2.0)
		else:
			z._current_anim = ""
	return true


func _silencer(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var war := z.world.campana_war
	if war == null:
		phase = ""
		return false
	match phase:
		"seek":
			if tower < 0 or not war.ringing[tower]:
				tower = _nearest_ringing(z, war)
			if tower < 0:
				return false # nothing ringing: it fights like any other
			if target and dist < FIGHT_REACH and absf(target.global_position.y - z.position.y) < 2.0:
				return false # someone in its way: fought first
			var t := war.tower(tower)
			var foot: Vector3 = t["ladder_foot"]
			var flat := Vector2(foot.x - z.position.x, foot.z - z.position.z).length()
			if flat < 1.0:
				phase = "climb"
				climb = 0.0
				z.velocity = Vector3.ZERO
				z.world.sfx_at("silencer_climb", z.position, 2.0)
				return true
			var dir := _routed(z, foot, delta)
			var speed := z._speed * (0.5 if z._slow > 0.0 else 1.0)
			z.velocity = dir * speed * z._tick_every
			z.move_and_slide()
			z.velocity /= maxf(1.0, z._tick_every)
			z.position.y = z.world.ground_at(z.position)
			_face(z, z.position + dir, delta, 8.0)
			z._play("Walking_A" if speed < 3.0 else "Running_A")
			return true
		"climb":
			var t := war.tower(tower)
			if t.is_empty():
				phase = "seek"
				return false
			climb = minf(1.0, climb + delta / CLIMB_TIME)
			var foot: Vector3 = t["ladder_foot"]
			var top: Vector3 = t["ladder_top"]
			z.position = foot.lerp(top, climb)
			z.velocity = Vector3.ZERO
			_face(z, t["at"], delta, 10.0)
			z._play("Raise", 1.4)
			if climb >= 1.0:
				phase = "muffle"
				muffling = 0.0
				_strike = 0.0
			return true
		"muffle", "hold":
			var t := war.tower(tower)
			if t.is_empty():
				return true
			z.position = t["ladder_top"]
			z.velocity = Vector3.ZERO
			_face(z, t["at"], delta, 10.0)
			if phase == "muffle":
				muffling += delta
				_strike -= delta
				if _strike <= 0.0:
					_strike = STRIKE_EVERY
					z._current_anim = ""
					z._play("Overhead", 1.3)
					z.world.sfx_at("silencer_thud", t["bell_at"], 0.0)
				if muffling >= MUFFLE_TIME or not war.ringing[tower]:
					war.silence(tower)
					phase = "hold"
			else:
				z._play("Idle")
			return true
	return false


func _nearest_ringing(z: Zombie, war: CampanaWar) -> int:
	var best := -1
	var best_d := INF
	for t: Dictionary in z.world.campana_towers:
		var i := int(t["index"])
		if not war.ringing[i]:
			continue
		var d := z.position.distance_to(t["at"])
		if d < best_d:
			best_d = d
			best = i
	return best


## The way toward `goal` round whatever stands between (PathGrid.route, worked out every REROUTE).
func _routed(z: Zombie, goal: Vector3, delta: float) -> Vector3:
	_route_left -= delta
	if _route_left <= 0.0 or _route_i >= _route.size():
		_route_left = REROUTE
		_route = z.world.grid.route(z.position, goal)
		_route_i = 0
	while _route_i < _route.size() and Vector2(_route[_route_i].x - z.position.x, _route[_route_i].z - z.position.z).length() < 1.2:
		_route_i += 1
	var next := goal if _route_i >= _route.size() else _route[_route_i]
	var d := Vector3(next.x - z.position.x, 0, next.z - z.position.z)
	return d.normalized() if d.length() > 0.05 else Vector3.ZERO


## A stun (a tower's peal, a grenade) holds them a moment but never makes them forget where they were
## going: a Silencer keeps its tower, a raider its glide, the Ram its road.
func interrupt(_z: Zombie) -> void:
	pass


## A Kite-Raider struck on a ship's deck may go over the side.
func on_hurt(z: Zombie) -> void:
	if kind == "kite_raider" and phase == "deck" and randf() < OVERBOARD:
		phase = "fall"
		_fall_from = z.position.y
		_fall_v = 0.0
		var war := z.world.campana_war
		if war and war.vespers:
			z.position = war.vespers.deck_transform() * Vector3(signf(deck_local.x if deck_local.x != 0.0 else 1.0) * (Airship.BEAM[Airship.KIND_FERRY] * 0.5 + 1.0), 0.3, deck_local.z)
		z.world.sfx_at("raider_hurt", z.position, 2.0)


## Struck down on the ladder or at the top: it falls to the foot.
func on_death(z: Zombie) -> void:
	if phase in ["climb", "muffle", "hold", "deck", "glide"]:
		var ground := z.world.ground_at(z.position)
		if z.position.y > ground + 0.5:
			var t := z.create_tween()
			t.tween_property(z, "position:y", ground, sqrt(2.0 * (z.position.y - ground) / 9.8)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	phase = ""
