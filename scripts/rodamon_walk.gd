class_name RodamonWalk
extends LandRule
## The night on Rodamón (docs/RODAMON.md). The beast walks a road of five stretches, told by the metres it has gone
## (RodamonRoad.STRETCHES): what comes, and how it gets up, is each stretch's own. At a fork whoever stands on the
## prow's stage chooses, by the side they stand on. Its two sides have strength: Hookclimbers hack at the leg by each
## gallery, and a side with none left brings it to its knees. The gong shakes its legs clear, and fodder mends them.
## At the end the Chained One comes alongside, and must be freed. The host (or a phone alone) decides; `state` tells
## the others how far it has gone and how it stands, and each phone walks its own beast.

const LEG := 100.0 # each side's strength
const HACK := 2.0 # what a Hookclimber takes from it in a second
const HACK_MORE := 1.0 # and each beside it, up to HACKERS on one leg
const HACKERS := 3
const KNEEL := 25.0 # seconds on its knees when a side gives out
const RISES := 55.0 # and the strength that side gets up with
const MOURN := 16.0 # seconds it kneels by its own dead
const GONG := 60.0 # seconds between two strokes
const FEED := 45.0 # what a bale gives to both sides
const HERD_EVERY := 38.0
const HERD_WARN := 9.0 # seconds from the thunder of hooves to the blow
const HERD_HURT := 34.0
const BOLT := 26.0 # what lightning does to whoever stands in its ring
const BOLT_REACH := 3.0
const BOLT_TELL := 1.5
const FALL := 24.0 # what going over the edge costs a player
const FALLS := -11.0 # below this one is caught
const SLIDES := 9.0 # how fast one goes off an edge
const WAGON_EVERY := 19.0
const WAGONS := 3
const CREW := 6
const CREW_EVERY := 1.6
const SHOVE := 1.2 # seconds beside a boarding bridge to throw it off
const SHOVE_REACH := 2.8
const CHAIN := 6.0 # seconds of work on a chain
const CHAIN_REACH := 3.2
const COMES := 24.0 # seconds the Chained One takes to come alongside
const CAPTAIN_AT := 0.42 # of its stretch
const LIGHT_MENDS := 600.0 # what the first light gives back to the Star Splinter
const LONG_ROADS := ["salt", "storm"] # what they are worth taking for: supplies, as they begin and half way
const STORES := 6 # and one more for each of you past the first
const STAGE_NEAR := 1.0 # from the middle of the stage, to count for a side

enum Stretch { PINES, FIRST, FORD, SECOND, LAST }

const ROADS := {
	"forest": {"name": "The Pine Sea", "word": "The Pine Sea: they drop from the trees", "icon": "bough_raider", "colour": Color(0.5, 0.8, 0.5)},
	"gorge": {"name": "The Gorge", "word": "The Gorge: they leap from the ledges", "icon": "ram_rider", "colour": Color(0.98, 0.64, 0.4), "captain": "ibex_king"},
	"salt": {"name": "The Salt Road", "word": "The Salt Road: throw their bridges off", "icon": "sail_wagon", "colour": Color(0.86, 0.88, 0.95), "captain": "salt_baron"},
	"ford": {"name": "The Ford", "word": "The Ford: they climb out of the water", "icon": "mudback", "colour": Color(0.5, 0.78, 0.85)},
	"bones": {"name": "The Boneyard", "word": "The Boneyard: here lie all its kind", "icon": "marrow_hound", "colour": Color(0.86, 0.82, 0.72), "captain": "bonepicker"},
	"storm": {"name": "The Storm Steppe", "word": "The Storm Steppe: mind the lightning", "icon": "thunder_bull", "colour": Color(0.68, 0.76, 1.0), "captain": "herdmistress"},
	"field": {"name": "The Chained One", "word": "First light. Another beast is coming", "icon": "great_drover", "colour": Color(1.0, 0.56, 0.36), "captain": "great_drover"}}

var beast: RodamonBeast
var other: RodamonBeast
var road: RodamonRoad
var stretch := -1
var legs := Vector2(LEG, LEG)
var kneel := 0.0 # seconds left on its knees
var gong := 0.0
var carriers: Array = [] # who has a bale
var other_at := 0.0 # how far alongside the Chained One is: 0 not yet, 1 there
var chains := [0.0, 0.0, 0.0] # how far each is broken: 1 is off
var freed := false
var herd := Vector2(-1, 0) # which side it is coming at, and seconds left
var wagons := {} # berth -> RodamonWagon
var kneeling := 0 # which side gave out: 0 left, 1 right, 2 it mourns
var _sides := Vector2i.ZERO # how many stand on each side of the stage
var _captain := false
var _mourned := false
var _drover := false # the Great Drover is on his deck
var hacking := Vector2i.ZERO # how many are at each side now (RodamonMind)
var _stores := 0
var _pace := 1.0
var _down := 0.0
var _send_in := 6.0
var _edge_in := 0.0
var _wagon_in := 5.0
var _herd_in := 16.0
var _bolt_in := 9.0
var _shove := 0.0
var _shove_what := -1
var _heard := 0.0
var _step_was := 0.0
var _striker := 0
var _deck: StaticBody3D
var _planks: Array[Node3D] = []
var _bales := {} # peer -> the bale on their back
var _far_gone := 0.0
var _light := 0.0 # how much of the dawn is in the sky
var _loose := 0.0


func _ready() -> void:
	road = RodamonRoad.new()
	world.add_child(road)
	beast = RodamonBeast.new()
	world.add_child(beast)
	_shut_edges()
	for x in range(-RodamonLand.HALF, RodamonLand.HALF):
		for p in RodamonLand.PLANKS:
			for z in range(int(p) - 3, int(p) + 4):
				if x > 20:
					var at := Vector3(x + 0.5, 0, z + 0.5)
					if not RodamonLand.out_in(Vector2(at.x, at.z), RodamonLand.RIM) < 1.0 and not RodamonLand.on_other(at.x, at.z):
						world.grid.shut(world.grid.to_cell(at), true)
	world.grid.astar.update()


## Nobody plans a way over an edge, or straight down from the ledge to a gallery.
func _shut_edges() -> void:
	world.grid.block_steep(world.terrain, 1.3)
	for j in range(-RodamonLand.HALF + 1, RodamonLand.HALF - 1):
		for i in range(-RodamonLand.HALF + 1, RodamonLand.HALF - 1):
			var at := Vector3(i + 0.5, 0, j + 0.5)
			if world.terrain.height(at.x, at.z) < -12.0 or RodamonLand.past_rail(at):
				world.grid.shut(world.grid.to_cell(at), true)


# --- On every phone ----------------------------------------------------------------------------------------

func walking() -> bool:
	return kneel <= 0.0 and not world._dawn_done


func tick(delta: float) -> void:
	gong = maxf(0.0, gong - delta)
	kneel = maxf(0.0, kneel - delta)
	if herd.x >= 0.0:
		herd.y = maxf(0.0, herd.y - delta)
	_pace = move_toward(_pace, (0.78 if other_at > 0.0 else 1.0) if walking() else 0.0, delta * 0.4)
	_down = move_toward(_down, 0.0 if walking() else 1.0, delta / 3.2)
	beast.pace = _pace
	beast.down = smoothstep(0.0, 1.0, _down)
	beast.hurt = Vector2(clampf(1.0 - legs.x / 60.0, 0.0, 1.0), clampf(1.0 - legs.y / 60.0, 0.0, 1.0))
	var ahead := road.track(road.gone + 40.0) - road.track(road.gone)
	beast.look = clampf(ahead / 26.0, -1.0, 1.0) if stretch < Stretch.LAST or other_at <= 0.0 else 0.5
	beast.walk(delta)
	if world.director and (world.director.running or world._dawn_done):
		road.walk(delta, RodamonBeast.speed() * _pace)
	if not rules():
		road.gone = lerpf(road.gone, _far_gone + RodamonBeast.speed() * _pace * 0.1, minf(1.0, delta * 1.5)) if absf(road.gone - _far_gone) < 30.0 else _far_gone
	road.rise = beast.down * RodamonRoad.KNEEL
	road.place(beast.bob, sin(beast.phase * TAU) * 0.0055 * _pace)
	_light = move_toward(_light, 0.9 if freed else 0.6 if stretch == Stretch.LAST else 0.08 + 0.17 * along() if stretch == Stretch.SECOND else 0.0, delta * (0.12 if freed else 0.012))
	_hear_steps()
	if other:
		_move_other(delta)
	for berth: int in wagons.keys():
		if not is_instance_valid(wagons[berth]):
			wagons.erase(berth)
	for p: Player in world.local_players():
		_catch(p, delta)
		if p == world.player:
			_throw_off(p, delta)
	_show_bales()


## Its footfalls, heavier the nearer you are to that leg: two to each stride.
func _hear_steps() -> void:
	var was := _step_was
	_step_was = beast.phase
	if _pace < 0.3 or world.player == null:
		return
	for k in 2:
		var at := 0.02 + 0.5 * k
		if (was < at and beast.phase >= at) or (was > 0.9 and beast.phase < 0.1 and k == 0 and beast.phase >= at):
			world.sfx_at("beast_step", Vector3(-22.0 if k == 0 else 22.0, -8.0, -6.0), 5.0)


## Over the edge: a rope of the harness catches you and swings you back, hurt.
func _catch(p: Player, delta: float) -> void:
	if p.aboard < 0 and p.is_on_floor() and not RodamonLand.holds(p.global_position):
		p.global_position += RodamonLand.outward(p.global_position) * SLIDES * delta # (nothing there to stand on)
	var lost := p.global_position.y < FALLS or (RodamonLand.on_plank(p.global_position.x, p.global_position.z) and other_at < 1.0 and p.global_position.x > 28.5 and p.is_on_floor())
	if not lost or p.aboard >= 0:
		return
	var back := RodamonLand.back_on(p.global_position)
	p.global_position = Vector3(back.x, world.ground_at(back) + 0.15, back.z)
	p.velocity = Vector3.ZERO
	if p.dead:
		return
	p.hurt(FALL, back, null)
	p.sfx("rope_throw", 0.0)
	world.fx_dust(p.global_position, 0.8)


## Standing by a wagon's bridge throws it off.
func _throw_off(p: Player, delta: float) -> void:
	var by := -1
	if not p.dead:
		for berth: int in wagons:
			var wagon := _wagon(berth)
			if wagon and wagon.boarding() and p.global_position.distance_to(wagon.bridge_end()) < SHOVE_REACH:
				by = berth
	if by != _shove_what:
		_shove_what = by
		_shove = 0.0
	if by >= 0:
		_shove += delta
		if _shove >= SHOVE:
			_shove = 0.0
			ask("shove", [by])


# --- The host ------------------------------------------------------------------------------------------------

func kind() -> String:
	return road.kind_of(maxi(stretch, 0))


## How far through its stretch it is, 0 to 1.
func along() -> float:
	var b := road.begins()
	if stretch < 0 or stretch + 1 >= b.size():
		return 0.0
	return clampf((road.gone / RodamonRoad.LONG - b[stretch]) / float(b[stretch + 1] - b[stretch]), 0.0, 1.0)


func direct(delta: float) -> void:
	var b := road.begins()
	var now := 0
	for i in b.size():
		if i < RodamonRoad.STRETCHES.size() and road.gone / RodamonRoad.LONG >= b[i]:
			now = i
	if now != stretch:
		say("stretch", [now])
		_stores = 2 if kind() in LONG_ROADS else 0
	if _stores > 0 and along() > (0.02 if _stores == 2 else 0.5):
		_stores -= 1
		_leave_stores()
	_count_sides()
	for side in 2:
		if hacking[side] > 0:
			legs[side] = maxf(0.0, legs[side] - (HACK + HACK_MORE * (mini(hacking[side], HACKERS) - 1)) * delta)
	hacking = Vector2i.ZERO
	for k in 2:
		if road.picks[k] < 0 and stretch == (0 if k == 0 else 2):
			var f := (road.begins()[-1] - 0.5) * RodamonRoad.LONG
			if road.gone > f + RodamonRoad.VOTE.y:
				var which := 0 if _sides.x > _sides.y else 1 if _sides.y > _sides.x else randi() % 2
				say("fork", [k, which, _sides.x != _sides.y])
	if kneel <= 0.0:
		for side in 2:
			if legs[side] <= 0.0:
				legs[side] = RISES
				say("down", [side])
				break
	if not _captain and along() >= CAPTAIN_AT and stretch in [1, 3]:
		_captain = _bring_captain()
	var crowded := world.count_living() >= world.director.target_population()
	_send_in -= delta
	if _send_in <= 0.0 and not freed:
		_send_in = 1.5
		if not crowded:
			_send_some()
	if kneel > 0.0 and _down > 0.8:
		_edge_in -= delta
		if _edge_in <= 0.0 and world.count_living() < world.director.target_population() * 1.25:
			_edge_in = 0.75 if kneeling < 2 else 1.1
			_over_the_edge()
	match kind():
		"salt": _tick_wagons(delta)
		"storm": _tick_storm(delta)
		"bones":
			if not _mourned and along() > 0.62:
				_mourned = true
				say("mourn", [])
		"field": _tick_last(delta)
	if herd.x >= 0.0 and herd.y <= 0.0:
		var side := int(herd.x)
		legs[side] = maxf(0.0, legs[side] - HERD_HURT)
		say("herd_hit", [side])
	if not carriers.is_empty():
		for peer: int in carriers.duplicate():
			var who := _whoever(peer)
			if who == null or who.dead:
				carriers.erase(peer)
	_look_over()


func _whoever(peer: int) -> Target:
	for p: Target in world.players:
		if world.peer_of(p) == peer:
			return p
	return null


## What a long road has along it, brought aboard: food, arrows or an arm, wood for the gates and something to drink.
func _leave_stores() -> void:
	var spots: Array = world.loot_spots.duplicate()
	spots.shuffle()
	for n in mini(STORES + world.players.size() - 1, spots.size()):
		var at: Vector3 = spots[n]
		match n % 5:
			0: world.spawn_pickup_at(at, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
			1, 3: world.spawn_pickup_at(at, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
			2:
				if world.arms_wanted():
					world.spawn_pickup_at(at, Pickup.Kind.WEAPON, WeaponDefs.pick_rare(world.spawn_map()))
				else:
					world.spawn_pickup_at(at, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
			4: world.spawn_pickup_at(at, Pickup.Kind.ARROWS, "arrows")
	world.sfx_at("cache_drop", RodamonLand.HEART, 0.0)
	if Net.is_host():
		Net.sound_at("cache_drop", RodamonLand.HEART, 0.0)


## Whether it is time to choose at a fork.
func voting() -> bool:
	if stretch != 0 and stretch != 2:
		return false
	if road.picks[0 if stretch == 0 else 1] >= 0:
		return false
	var f := (road.begins()[-1] - 0.5) * RodamonRoad.LONG
	return road.gone > f + RodamonRoad.VOTE.x


func vote_left() -> float:
	var f := (road.begins()[-1] - 0.5) * RodamonRoad.LONG
	return maxf(0.0, (f + RodamonRoad.VOTE.y - road.gone) / RodamonBeast.speed())


static func stage_side(p: Vector3) -> int: # -1 off it or in the middle, 0 left, 1 right
	if p.y < RodamonLand.TOP - 1.0 or not RodamonLand.STAGE.grow(0.6).has_point(Vector2(p.x, p.z)) or absf(p.x) < STAGE_NEAR:
		return -1
	return 0 if p.x < 0.0 else 1


func _count_sides() -> void:
	_sides = Vector2i.ZERO
	if not voting():
		return
	for p: Target in world.players:
		if not p.dead:
			var s := stage_side(p.global_position)
			if s == 0:
				_sides.x += 1
			elif s == 1:
				_sides.y += 1


func _last() -> Zombie:
	return world.zombies.back()


## One of them, on its way up by `line` (RodamonMind.take_way).
func _bring(id: String, line: Dictionary, gate: int) -> Zombie:
	if not world.spawn_zombie(id, line_at(line, 0.0)):
		return null
	var z := _last()
	z.fort_gate = gate
	z.state = Zombie.State.INVESTIGATE
	(z.mesenlla_mind as RodamonMind).take_way(z, line)
	return z


## The ways up. Up the leg by a gallery; up the long ladder at the tail; down a rope from a treetop or a cliff on to
## the wall and in; in one leap from a ledge; over the edge when it is on its knees; over a wagon's bridge.
func by_leg(side: int, place := 0.0) -> Dictionary:
	return {"on": "leg", "side": side, "along": place, "secs": 7.0, "anim": "Raise", "in": Vector3((-1.0 if side == 0 else 1.0) * 31.0, RodamonLand.LOW, 1.0 + place * 4.6)}


func by_ladder() -> Dictionary:
	var x := randf_range(-0.4, 0.4)
	return {"on": "way", "p": [Vector3(x, -15.0, 42.1), Vector3(x, RodamonLand.FLOOR - 0.4, 41.8), Vector3(x, RodamonLand.FLOOR, 38.4)], "secs": 5.6, "anim": "Raise"}


func by_rope(side: int, z: float, high: float, from_far: float) -> Dictionary:
	var s := -1.0 if side == 0 else 1.0
	var wall := _wall_at(side, z)
	var land := _clear_by(Vector3(wall.x - s * 3.6, RodamonLand.FLOOR, wall.z))
	return {"on": "way", "p": [Vector3(s * from_far, high, z - 5.0), wall + Vector3(s * 0.5, 0.9, 0), land], "secs": 2.9, "anim": "Overhead", "arc": 1.6}


func by_leap(side: int, z: float, high: float, inside: bool) -> Dictionary:
	var s := -1.0 if side == 0 else 1.0
	var land := _clear_by(Vector3(s * (11.5 if inside else 22.6), RodamonLand.FLOOR, clampf(z, -12.0, 15.0) if inside else z))
	return {"on": "way", "p": [Vector3(s * 43.0, high, z - 3.0), land], "secs": 1.7, "anim": "", "arc": 9.0 if inside else 4.6}


func by_edge(bearing: float) -> Dictionary:
	var at := RodamonLand.rim(bearing, 1.4)
	var land := RodamonLand.rim(bearing, -2.2)
	return {"on": "way", "p": [at + Vector3.UP * (RodamonLand.FLOOR - 9.0), at + Vector3.UP * (RodamonLand.FLOOR + 0.2), land + Vector3.UP * RodamonLand.FLOOR], "secs": 2.4, "anim": "Raise"}


## Ground with nothing on it, nearest this place: nobody comes down in a house.
func _clear_by(at: Vector3) -> Vector3:
	var free := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(at)))
	return Vector3(free.x, at.y, free.z)


## The top of the wall nearest this place on one side.
static func _wall_at(side: int, z: float) -> Vector3:
	var s := -1.0 if side == 0 else 1.0
	var out := absf(z)
	var x := 18.0 if out < 14.0 else lerpf(18.0, 14.0, (out - 14.0) / 12.0) if out < 26.0 else lerpf(14.0, 6.0, (out - 26.0) / 7.0)
	return Vector3(s * x, RodamonLand.TOP, clampf(z, -31.0, 31.0))


## Where along a way one is, `k` of it done.
func line_at(line: Dictionary, k: float) -> Vector3:
	if line["on"] == "leg":
		var side: int = line["side"]
		if k < 0.84:
			return beast.on_leg(side, lerpf(16.4, 0.4, k / 0.84), line["along"])
		var t := (k - 0.84) / 0.16
		return beast.on_leg(side, 0.4, line["along"]).lerp(line["in"], t) + Vector3.UP * sin(t * PI) * 1.2
	var p: Array = line["p"]
	var legs_of := p.size() - 1
	var at := clampf(k, 0.0, 1.0) * legs_of
	var i := mini(int(at), legs_of - 1)
	var t := at - i
	var arc: float = line.get("arc", 0.0)
	return (p[i] as Vector3).lerp(p[i + 1], t) + Vector3.UP * sin(t * PI) * arc


func _send_some() -> void:
	var side := randi() % 2
	var r := randf()
	var hooks := world.count_type("hookclimber")
	var may_hook := hooks < 2 + world.players.size() / 2 and legs[side] > 0.0 and kneel <= 0.0
	match kind():
		"forest":
			if r < (0.3 if along() > 0.3 else 0.1): # (few of them until everyone has found a weapon)
				var z := randf_range(-20.0, 20.0)
				for n in _raiders():
					_bring("bough_raider", by_rope(side, z + n * 2.6, RodamonLand.FLOOR + randf_range(12.0, 17.0), 40.0), 1 + side)
				world.sfx_at("raider_whoop", Vector3(30.0 * (side * 2 - 1), 12.0, z), 3.0)
			elif r < 0.52 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			else:
				_drovers(side)
		"gorge":
			if r < 0.34:
				var z := randf_range(-22.0, 20.0)
				_bring("ram_rider", by_leap(side, z, RodamonLand.FLOOR + 2.0, randf() < 0.35), 1 + side)
			elif r < 0.5 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			elif r < 0.75:
				var z := randf_range(-20.0, 20.0)
				for n in mini(2, _raiders()):
					_bring("bough_raider", by_rope(side, z + n * 2.6, RodamonLand.FLOOR + 9.0, 44.0), 1 + side)
			else:
				_drovers(side)
		"salt":
			if r < 0.34 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			elif r < 0.75:
				_drovers(side)
		"ford":
			if r < 0.3 and world.count_type("mudback") < 2 + world.players.size():
				_bring("mudback", by_leg(side), 1 + side)
			elif r < 0.52 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			else:
				_drovers(side)
		"bones":
			if r < 0.36:
				var a := randf() * TAU
				for n in 3:
					_bring("marrow_hound", by_edge(a + n * 0.07), 1 + side)
			elif r < 0.55 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			else:
				_drovers(side)
		"storm":
			if r < 0.3 and may_hook:
				_bring("hookclimber", by_leg(side, 1.0 if randf() < 0.5 else -1.0), 1 + side)
			else:
				_drovers(side)
		"field":
			if other_at >= 1.0:
				_from_the_other(2 + randi() % 2)
			else:
				_drovers(side)


## They come down inside the walls, and throw: one or two at whoever is alone, up to three at a company.
func _raiders() -> int:
	return randi_range(1, 2) if world.players.size() < 2 else randi_range(2, 3)


## The common sort: two or three by a leg, or by the long ladder at the tail.
func _drovers(side: int) -> void:
	var tail := randf() < 0.4
	for n in 2 + randi() % 2:
		var way := by_ladder() if tail else by_leg(side, randf_range(-0.8, 0.8))
		way["secs"] = float(way["secs"]) + n * 0.9
		_bring("drover", way, 0 if tail else 1 + side)


func _over_the_edge() -> void:
	var a := randf() * TAU
	if kneeling < 2 and randf() < 0.7:
		a = (-1.0 if kneeling == 0 else 1.0) * randf_range(0.6, 2.4)
	var id: String = {"gorge": "bough_raider", "ford": "mudback", "bones": "marrow_hound", "forest": "bough_raider"}.get(kind(), "drover") if randf() < 0.35 else "drover"
	if id == "mudback" and world.count_type("mudback") > 3:
		id = "drover"
	var land := RodamonLand.rim(a)
	_bring(id, by_edge(a), 0 if land.z > 26.0 else 1 if land.x < 0.0 else 2)


func _bring_captain() -> bool:
	var id: String = ROADS[kind()]["captain"]
	var side := randi() % 2
	var z: Zombie = null
	match id:
		"ibex_king": z = _bring(id, by_leap(side, -4.0, RodamonLand.FLOOR + 3.0, false), 1 + side)
		"salt_baron":
			for berth: int in wagons:
				var wagon := _wagon(berth)
				if wagon and wagon.boarding():
					z = _bring(id, wagon.way_over(), 1 + berth / 2)
					break
		"bonepicker": z = _bring(id, {"on": "way", "p": [Vector3(60, 46, -70), Vector3(20, 24, -10), Vector3(0, 17.0, 10)], "secs": 5.0, "anim": "", "arc": 0.0}, 0)
		"herdmistress": z = _bring(id, by_ladder(), 0)
	if z == null:
		return false
	say("captain", [id])
	return true


## Whoever has gone over an edge falls, and does not come back.
func _look_over() -> void:
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.flies:
			continue
		var mind := z.mesenlla_mind as RodamonMind
		if mind and mind.held():
			continue
		if RodamonLand.void_at(z.position) or not RodamonLand.holds(z.position) or z.position.y < FALLS or (RodamonLand.on_plank(z.position.x, z.position.z) and other_at < 1.0 and z.position.x > 29.0):
			if z.def.get("miniboss", false) or z._custom and z.max_hp > 700.0:
				var back := RodamonLand.back_on(z.position)
				z.position = Vector3(back.x, world.ground_at(back), back.z)
				z._clear_goal()
			else:
				z.next_hitter = z.last_hitter # (thrown over, it is whoever threw it that killed it)
				z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())


# --- The wagons of the Salt Road -------------------------------------------------------------------------------

func _wagon(berth: int) -> RodamonWagon:
	return wagons[berth] if wagons.has(berth) and is_instance_valid(wagons[berth]) else null


func _tick_wagons(delta: float) -> void:
	_wagon_in -= delta
	if _wagon_in <= 0.0:
		_wagon_in = WAGON_EVERY
		if wagons.size() < WAGONS and along() < 0.88:
			var free: Array[int] = []
			for n in 4:
				if not wagons.has(n):
					free.append(n)
			if not free.is_empty():
				say("wagon", [free.pick_random()])
	for berth: int in wagons.keys():
		var wagon := _wagon(berth)
		if wagon == null or wagon.leaving > 0.0:
			continue
		if along() > 0.97:
			say("away", [berth])
			continue
		if wagon.come < 1.0:
			wagon.come = minf(1.0, wagon.come + delta / RodamonWagon.HAUL)
			if wagon.come >= 1.0:
				say("board", [berth])
			continue
		wagon.next -= delta
		if wagon.next <= 0.0 and wagon.crew > 0:
			wagon.next = CREW_EVERY
			wagon.crew -= 1
			_bring("drover" if randf() < 0.75 else "bough_raider", wagon.way_over(), 1 + berth / 2)
		if wagon.crew <= 0:
			say("away", [berth])


# --- The Storm Steppe ---------------------------------------------------------------------------------------------

func _tick_storm(delta: float) -> void:
	_herd_in -= delta
	if _herd_in <= 0.0 and kneel <= 0.0 and along() < 0.9:
		_herd_in = HERD_EVERY
		say("herd", [randi() % 2])
	_bolt_in -= delta
	if _bolt_in <= 0.0:
		_bolt_in = randf_range(7.0, 11.0)
		var at := Vector3.INF
		for n in 12:
			var p := RodamonLand.rim(randf() * TAU, -3.0) * (1.0 if randf() < 0.6 else randf_range(0.3, 0.55)) + Vector3.UP * RodamonLand.FLOOR
			if world.grid.is_free(world.grid.to_cell(p)):
				at = p
				break
		if at != Vector3.INF:
			say("bolt", [at, world.count_type("thunder_bull") < 1 + world.players.size()])


## A bolt has fallen, and what it leaves behind gets up.
func _bolt_lands(at: Vector3, bull: bool) -> void:
	if world._dawn_done:
		return
	for z: Zombie in world.zombies_near(at, BOLT_REACH, 12):
		if z.is_alive() and z.type_id != "thunder_bull" and z.type_id != "herdmistress":
			z.next_hitter = -1
			z.take_damage(90.0, z.position - at, 6.0, z.centre())
	if bull and world.spawn_zombie("thunder_bull", at):
		_last().fort_gate = 0 if at.z > 26.0 else 1 if at.x < 0.0 else 2


# --- The Chained One ------------------------------------------------------------------------------------------------

func _tick_last(delta: float) -> void:
	if other == null:
		if along() >= 0.0 and road.gone / RodamonRoad.LONG > road.begins()[4] + 0.9:
			say("other", [])
		return
	if other_at < 1.0:
		return
	if not _drover:
		if world.spawn_zombie("great_drover", RodamonLand.OTHER + Vector3(-6, RodamonLand.FLOOR, -8)):
			_drover = true
			_last().fort_gate = 2
			say("captain", ["great_drover"])
	for k in 3:
		if chains[k] >= 1.0:
			continue
		var at := 0
		for p: Target in world.players:
			if not p.dead and p.global_position.distance_to(RodamonLand.CHAINS[k]) < CHAIN_REACH:
				at += 1
		if at > 0:
			chains[k] = minf(1.0, chains[k] + delta / CHAIN * (1.0 + 0.6 * (at - 1)))
			if chains[k] >= 1.0:
				say("chain", [k])
	if not freed and chains[0] >= 1.0 and chains[1] >= 1.0 and chains[2] >= 1.0 and world.count_type("great_drover") == 0:
		say("free", [])
	if freed:
		_loose += delta


## Its garrison, over the planks.
func _from_the_other(many: int) -> void:
	for n in many:
		var at := RodamonLand.OTHER + RodamonLand.rim(randf_range(3.6, 5.4), -7.5, RodamonLand.OTHER_RIM) + Vector3.UP * RodamonLand.FLOOR
		if world.grid.is_free(world.grid.to_cell(at)):
			var r := randf()
			if world.spawn_zombie("drover" if r < 0.62 else "bough_raider" if r < 0.86 else "marrow_hound", at):
				_last().fort_gate = 2


func _move_other(delta: float) -> void:
	if other_at < 1.0:
		other_at = minf(1.0, other_at + delta / COMES)
		if other_at >= 1.0 and rules():
			say("alongside", [])
	var k := other_at
	var e := 1.0 - pow(1.0 - k, 2.4)
	other.position = Vector3(lerpf(104.0, RodamonLand.OTHER.x, smoothstep(0.55, 1.0, k)), other.bob - beast.bob, lerpf(190.0, RodamonLand.OTHER.z, e))
	other.pace = lerpf(1.25, _pace, smoothstep(0.7, 1.0, k))
	other.look = -0.6 if not freed else -1.0
	other.walk(delta)


func _make_other() -> void:
	other = RodamonBeast.new(true)
	world.add_child(other)
	other.phase = 0.37
	other.add_child(RodamonFort.build())
	other.position = Vector3(104, 0, 190)


## Its planks fall across and its deck can be walked.
func _planks_down(at_once := false) -> void:
	if _deck:
		return
	_deck = RodamonFort.solids()
	RodamonFort.settle(other)
	world.add_child(_deck)
	for z in RodamonLand.PLANKS:
		var plank := RodamonFort.plank()
		plank.position = Vector3(RodamonLand.OTHER.x + RodamonLand.rim(atan2(-1.0, 0.0), 0.0, RodamonLand.OTHER_RIM).x, RodamonLand.FLOOR, z)
		plank.position.x = _other_edge(z)
		world.add_child(plank)
		RodamonFort.settle(plank)
		_planks.append(plank)
		plank.rotation.z = -1.35
		if at_once:
			plank.rotation.z = 0.0
		else:
			var t := plank.create_tween()
			t.tween_property(plank, "rotation:z", 0.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	world.grid.hold()
	for x in range(20, 54):
		for z in RodamonLand.PLANKS:
			for off: float in [-1.5, -0.5, 0.5, 1.5]:
				world.grid.shut(world.grid.to_cell(Vector3(x + 0.5, 0, z + off)), false)
	for hut: Vector3 in RodamonFort.STANDS:
		world.grid.block_box(Vector3(hut.x, RodamonLand.FLOOR + 1.0, hut.y), Vector3(hut.z, 2.0, hut.z))
	for post in RodamonLand.CHAINS:
		world.grid.block_box(post, Vector3(1.0, 2.0, 1.0))
	world.grid.let_go()


static func _other_edge(z: float) -> float:
	var off := z - RodamonLand.OTHER.z
	var k := pow(1.0 - pow(absf(off) / RodamonLand.OTHER_RIM.y, 2.6), 1.0 / 2.6)
	return RodamonLand.OTHER.x - RodamonLand.OTHER_RIM.x * k


# --- What happens once, on every phone --------------------------------------------------------------------------

func said(what: String, args: Array) -> void:
	match what:
		"stretch":
			stretch = clampi(int(args[0]), 0, 4)
			_captain = false
			_send_in = 7.0 if stretch == 0 else 2.0
			if stretch == Stretch.LAST and world.fort:
				world.fx_ring(RodamonLand.HEART + Vector3.UP * 0.1, 5.0, Color(1.0, 0.86, 0.6))
				if rules():
					world.fort.heart_hp = minf(Fort.HEART_HP, world.fort.heart_hp + LIGHT_MENDS)
			var here: Dictionary = ROADS[kind()]
			world.director.local_banner(here["word"], 4.0)
			Sfx.play("beast_call" if stretch in [0, 4] else "beast_horn", 0.0, 1.0, 1.0)
			beast.call_out()
			_weather()
		"fork":
			road.picks[clampi(int(args[0]), 0, 1)] = clampi(int(args[1]), 0, 1)
			var i := 1 if int(args[0]) == 0 else 3
			var name: String = ROADS[road.kind_of(i)]["name"]
			world.director.local_banner(("You turn it towards %s" if bool(args[2]) else "It chooses for itself: %s") % Lingo.say(name), 4.0)
			Sfx.play("beast_horn", 2.0, 0.92, 1.0)
			beast.call_out()
		"gong":
			gong = gong_time()
			beast.stamping = RodamonBeast.STAMP
			world.sfx_at("beast_gong", RodamonLand.GONG, 9.0)
			for side in 2:
				get_tree().create_timer(0.95 + 0.62 * side).timeout.connect(func() -> void:
					if is_instance_valid(world):
						_stamp_lands(side))
		"feed":
			carriers.erase(int(args[0]))
			legs = Vector2(minf(LEG, legs.x + feeds()), minf(LEG, legs.y + feeds()))
			world.sfx_at("beast_eats", RodamonLand.TROUGH, 5.0)
			beast.call_out()
			world.fx_ring(RodamonLand.TROUGH, 3.0, Color(0.7, 1.0, 0.5))
			world.director.local_banner("It eats, and walks easier", 2.5)
		"bale":
			carriers.append(int(args[0]))
			world.sfx_at("bale", RodamonLand.STACKS[0], 0.0)
		"down":
			kneeling = clampi(int(args[0]), 0, 1)
			kneel = kneels()
			legs[kneeling] = RISES
			world.director.local_banner(["Its left legs give way. They are coming over the edge", "Its right legs give way. They are coming over the edge"][kneeling], 4.5)
			Sfx.play("beast_pain", 3.0, 1.0, 1.0)
			_shake_all(0.9)
		"mourn":
			kneeling = 2
			kneel = MOURN
			world.director.local_banner("It kneels by its dead. Guard it", 4.0)
			Sfx.play("beast_mourn", 2.0, 1.0, 1.0)
		"captain":
			var id := str(args[0])
			if ZombieDefs.ALL.has(id):
				world.director.local_banner("%s is aboard" % ZombieDefs.ALL[id]["name"] if id != "great_drover" else "The Great Drover waits on his deck", 4.0)
				Sfx.play("horn_drovers", 0.0, 0.9, 1.0)
		"wagon":
			_roll_up(clampi(int(args[0]), 0, 3))
		"board":
			var wagon := _wagon(int(args[0]))
			if wagon:
				wagon.come = 1.0
				wagon.crew = CREW + 2 * (world.players.size() - 1)
				wagon.next = 1.0
				wagon.drop()
				world.sfx_at("plank_drop", wagon.bridge_end(), 5.0)
				world.director.local_banner("A bridge is down on the left" if int(args[0]) < 2 else "A bridge is down on the right", 2.6)
		"shove":
			var wagon := _wagon(int(args[0]))
			if wagon:
				world.sfx_at("plank_crash", wagon.bridge_end(), 6.0)
				wagon.topple()
				wagons.erase(int(args[0]))
		"away":
			var wagon := _wagon(int(args[0]))
			if wagon:
				wagon.go()
				wagons.erase(int(args[0]))
		"herd":
			herd = Vector2(clampi(int(args[0]), 0, 1), HERD_WARN)
			world.director.local_banner(["A herd charges its left legs. Strike the gong", "A herd charges its right legs. Strike the gong"][int(herd.x)], 4.0)
			Sfx.play("herd_run", 2.0, 1.0, 1.0)
			_run_herd(int(herd.x))
		"herd_hit":
			herd = Vector2(-1, 0)
			world.sfx_at("herd_crash", Vector3(24.0 * (int(args[0]) * 2 - 1), -6.0, 0), 8.0)
			_shake_all(0.8)
			beast.call_out()
		"herd_off":
			herd = Vector2(-1, 0)
			world.director.local_banner("The herd breaks and runs", 2.5)
		"bolt":
			var at: Vector3 = args[0]
			_mark_bolt(at, bool(args[1]))
		"other":
			_make_other()
			world.director.local_banner(ROADS["field"]["word"], 4.0)
			Sfx.play("chained_call", 3.0, 1.0, 1.0)
		"alongside":
			other_at = 1.0
			_shake_all(1.0)
			Sfx.play("plank_crash", 4.0, 0.8, 1.0)
			_planks_down()
			world.director.local_banner("Cross over. Break its three chains", 5.0)
		"chain":
			var k := clampi(int(args[0]), 0, 2)
			chains[k] = 1.0
			world.sfx_at("chain_break", RodamonLand.CHAINS[k], 8.0)
			world.fx_blast(RodamonLand.CHAINS[k] + Vector3.UP * 1.6, 2.4, Color(1.0, 0.7, 0.35, 0.6))
			_show_chains()
			var left := chains.filter(func(c: float) -> bool: return c < 1.0).size()
			world.director.local_banner("%d chains left" % left if left > 1 else "One chain left" if left == 1 else "Its chains are off" if world.count_type("great_drover") == 0 else "Its chains are off. Now the Great Drover", 3.5)
		"free":
			freed = true
			_show_chains()
			if other:
				other.set_free()
				other.call_out()
			beast.call_out()
			Sfx.play("beasts_free", 4.0, 1.0, 1.0)
			world.director.local_banner("The Chained One is free", 6.0)
			if rules():
				for z: Zombie in world.zombies.duplicate():
					if z.is_alive():
						z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())


func gong_time() -> float:
	return IslandAid.GONG_READY if world.aided(IslandAid.CARRIERS) else GONG


func kneels() -> float:
	return IslandAid.KNEELS if world.aided(IslandAid.CARRIERS, 4) else KNEEL


func feeds() -> float:
	return IslandAid.BALE if world.aided(IslandAid.CARRIERS, 3) else FEED


func _shake_all(amount: float) -> void:
	if world.player:
		world.player.shake(amount)


## A foot comes down: who was on that leg is thrown off it, and a herd on that side turns.
func _stamp_lands(side: int) -> void:
	var at := Vector3(24.0 * (side * 2 - 1), RodamonLand.LOW, 1.0)
	world.sfx_at("beast_stamp", at, 9.0)
	world.fx_dust(beast.foot_at(2 + side), 7.0)
	_shake_all(0.55)
	if not rules():
		return
	for z: Zombie in world.zombies.duplicate():
		var mind := z.mesenlla_mind as RodamonMind
		if z.is_alive() and mind and mind.on_leg() == side:
			z.next_hitter = _striker
			mind.fall_off(z)
	if int(herd.x) == side and herd.y > 0.0:
		say("herd_off", [])


func _weather() -> void:
	match kind():
		"storm":
			world.night_fog_colour = Color(0.13, 0.15, 0.22)
			world.night_fog = 0.0062
		"bones":
			world.night_fog_colour = Color(0.24, 0.25, 0.32)
			world.night_fog = 0.0058
		"field":
			world.night_fog_colour = Color(0.3, 0.27, 0.32)
			world.night_fog = 0.0034
		_:
			world.night_fog_colour = Color(0.14, 0.19, 0.29)
			world.night_fog = 0.0042
	if world.air:
		world.air.wild = kind() == "storm"
	world._sky_value = -1.0


func _roll_up(berth: int) -> RodamonWagon:
	if _wagon(berth):
		return wagons[berth]
	var wagon := RodamonWagon.new(berth)
	add_child(wagon)
	wagons[berth] = wagon
	world.sfx_at("horn_drovers", wagon.position, 5.0)
	return wagon


func _mark_bolt(at: Vector3, bull: bool) -> void:
	MistSeal.create(world, at, BOLT_REACH, 0.0, BOLT_TELL, BOLT, 0, MistSeal.Style.STORM)
	if rules():
		get_tree().create_timer(BOLT_TELL).timeout.connect(func() -> void:
			if is_instance_valid(world):
				_bolt_lands(at, bull))


func _run_herd(side: int) -> void:
	add_child(RodamonHerd.new(side, HERD_WARN))


func _show_chains() -> void:
	if other:
		for k in 3:
			var chain := other.find_child("Chain%d" % k, true, false) as Node3D
			if chain:
				chain.visible = chains[k] < 1.0


## A bale on the back of whoever carries one.
func _show_bales() -> void:
	for peer: int in _bales.keys():
		if not peer in carriers or _whoever(peer) == null:
			if is_instance_valid(_bales[peer]):
				(_bales[peer] as Node).queue_free()
			_bales.erase(peer)
	for peer: int in carriers:
		var who := _whoever(peer)
		if who == null:
			continue
		if not _bales.has(peer):
			var mi := MeshInstance3D.new()
			mi.mesh = RodamonFort.bale()
			world.add_child(mi)
			_bales[peer] = mi
		var bale: MeshInstance3D = _bales[peer]
		var own := who == world.player
		var back := Vector3(sin(who.rotation.y), 0, cos(who.rotation.y))
		bale.global_position = who.global_position + (back * -0.75 + Vector3.UP * 0.62 if own else back * 0.5 + Vector3.UP * 1.25)
		bale.rotation.y = who.rotation.y


func asked(what: String, args: Array, peer: int) -> void:
	var who := _whoever(peer)
	match what:
		"gong":
			if gong <= 0.0 and who and by_gong(who) and not world._dawn_done:
				_striker = peer
				say("gong", [])
		"bale":
			if who and not peer in carriers and by_stack(who):
				say("bale", [peer])
		"feed":
			if who and peer in carriers and by_trough(who):
				say("feed", [peer])
		"shove":
			var berth := clampi(int(args[0]), 0, 3)
			var wagon := _wagon(berth)
			if wagon and wagon.boarding():
				for z: Zombie in world.zombies.duplicate():
					var mind := z.mesenlla_mind as RodamonMind
					if z.is_alive() and mind and mind.phase == "come" and int(mind.line.get("berth", -1)) == berth:
						z.next_hitter = peer
						mind.fall_off(z)
				say("shove", [berth])


# --- For the phones that joined --------------------------------------------------------------------------------------

func state() -> Array:
	var fleet: Array = []
	for berth: int in wagons:
		var wagon := _wagon(berth)
		if wagon and wagon.leaving <= 0.0:
			fleet.append([berth, snappedf(wagon.come, 0.01)])
	return [snappedf(road.gone, 0.1), road.picks, legs, kneel, kneeling, gong, carriers, other_at if other else -1.0, chains, freed, herd, _sides, fleet, stretch]


func follow(s: Array) -> void:
	if s.size() < 14:
		return
	_far_gone = float(s[0])
	for k in 2:
		road.picks[k] = clampi(int(s[1][k]), -1, 1)
	legs = s[2]
	kneel = float(s[3])
	kneeling = clampi(int(s[4]), 0, 2)
	gong = float(s[5])
	carriers = s[6]
	if float(s[7]) >= 0.0:
		if other == null:
			_make_other()
		if absf(other_at - float(s[7])) > 0.1:
			other_at = float(s[7])
		if float(s[7]) >= 1.0:
			_planks_down(true)
	for k in 3:
		chains[k] = float(s[8][k])
	if bool(s[9]) and not freed:
		freed = true
		if other:
			other.set_free()
	_show_chains()
	herd = s[10]
	_sides = s[11]
	var here := []
	for one: Array in s[12]:
		var berth := clampi(int(one[0]), 0, 3)
		var wagon := _roll_up(berth)
		here.append(berth)
		if float(one[1]) >= 1.0 and wagon.come < 1.0:
			wagon.come = 1.0
			wagon.drop()
		wagon.come = maxf(wagon.come, float(one[1]))
	for berth: int in wagons.keys():
		var wagon := _wagon(berth)
		if wagon and not berth in here and wagon.leaving <= 0.0 and wagon.come > 0.05:
			wagon.go()
			wagons.erase(berth)
	if int(s[13]) != stretch:
		stretch = clampi(int(s[13]), -1, 4)
		_weather()


# --- What the rest of the game asks --------------------------------------------------------------------------------------

func crowd() -> float:
	return 1.25


func opening_line() -> String:
	return "Keep the Star Splinter until it is safe"


func over() -> bool:
	return freed and _loose > 5.0


func keeps_time() -> bool:
	return true


## The road goes east: the sky pales over its last roads, and the sun is up when both of them are free.
func first_light() -> float:
	return _light


func clock_words() -> String:
	var left := road.to_last()
	return "First light: %d m" % (ceili(left / 10.0) * 10) if left > 0.0 else "First light"


func may_lie(at: Vector3) -> bool:
	return at.x < 40.0 and not RodamonLand.void_at(at)


func _beside(p: Target, at: Vector3, reach: float) -> bool:
	return _flat(p.global_position, at) < reach if Net.is_bot(world.peer_of(p)) else p.global_position.distance_to(at) < reach


func by_gong(p: Target) -> bool:
	return _beside(p, RodamonLand.GONG, 2.9)


func by_trough(p: Target) -> bool:
	return _beside(p, RodamonLand.TROUGH, 3.0)


static func by_stack(p: Target) -> bool:
	for at in RodamonLand.STACKS:
		if p.global_position.distance_to(at) < 4.2:
			return true
	return false


func button(p: Player) -> Array:
	var mine := p.net_id() in carriers
	if mine and by_trough(p):
		return ["fodder", "Feed it"]
	if by_gong(p):
		return ["beast_gong", "Strike the gong"]
	if by_stack(p) and not mine:
		return ["fodder", "Take a bale"]
	return []


func button_ready(p: Player) -> bool:
	return not by_gong(p) or gong <= 0.0 or (p.net_id() in carriers and by_trough(p))


func button_wait(p: Player) -> Vector2:
	if by_gong(p) and not (p.net_id() in carriers and by_trough(p)):
		return Vector2(gong, gong_time())
	return Vector2.ZERO


func press(p: Player) -> void:
	if p.net_id() in carriers and by_trough(p):
		ask("feed")
	elif by_gong(p):
		if gong <= 0.0:
			ask("gong")
	elif by_stack(p) and not p.net_id() in carriers:
		ask("bale")


func aboard_legs(side: int) -> int: # how many are on this side's leg
	var many := 0
	for z: Zombie in world.zombies:
		if z.is_alive() and RodamonLand.side_of(z.position) == side and absf(z.position.x) < 30.0 and z.position.y < RodamonLand.LOW + 1.6 and absf(z.position.x) > 22.0 and absf(z.position.z - 1.0) < 6.5:
			many += 1
	return many


## Under the clock: the road, with where the beast is on it, and the strength of its two sides.
func draw_state(h: Hud, s: Vector2, top: float) -> float:
	const W := 252.0
	var x := s.x * 0.5 - W * 0.5
	Ink.style_box(h.pen, h._backing, Rect2(x, top, W, 50.0))
	var y := top + 13.0
	var from := x + 22.0
	var each := (W - 44.0) / 4.0
	for i in 4:
		h.pen.draw_line(Vector2(from + each * i, y), Vector2(from + each * (i + 1), y), Color(UiTheme.BONE, 0.32), 3.0)
	var at := from + each * (maxi(stretch, 0) + (along() if stretch < 4 else 0.0))
	h.pen.draw_line(Vector2(from, y), Vector2(at, y), Color(1.0, 0.8, 0.4), 3.0)
	for i in 5:
		var kind_here := road.kind_of(i)
		var seen := kind_here != ""
		var c: Color = ROADS[kind_here]["colour"] if seen else Color(0.45, 0.45, 0.5)
		var spot := Vector2(from + each * i, y)
		Ink.circle(h.pen, spot, 8.5 if i == stretch else 6.5, Color(0.03, 0.04, 0.07, 0.95))
		Ink.circle(h.pen, spot, 6.0 if i == stretch else 4.2, c if i <= stretch or seen else Color(c, 0.6))
		if not seen:
			h._text("?", spot + Vector2(-3.5, 5.0), 11, UiTheme.BONE)
	Ink.circle(h.pen, Vector2(at, y), 3.2, Color(1, 1, 1))
	for side in 2:
		var bar := Rect2(x + 24.0 if side == 0 else x + W * 0.5 + 12.0, top + 30.0, W * 0.5 - 36.0, 9.0)
		var k := clampf(legs[side] / LEG, 0.0, 1.0)
		h.pen.draw_rect(bar, Color(0.03, 0.04, 0.07, 0.9))
		var col := Color(0.55, 0.86, 0.5).lerp(Color(1.0, 0.36, 0.24), 1.0 - smoothstep(0.25, 0.7, k))
		var beset := aboard_legs(side) > 0 or int(herd.x) == side
		if beset:
			col = col.lerp(Color(1, 1, 1), 0.3 + 0.3 * sin(Time.get_ticks_msec() * 0.012))
		var fill := Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2.0) * k, bar.size.y - 2.0))
		if side == 0:
			fill.position.x = bar.end.x - 1.0 - fill.size.x
		h.pen.draw_rect(fill, col)
		h._text(Lingo.initial(["L", "R"][side]), Vector2(x + 9.0 if side == 0 else x + W - 18.0, top + 39.0), 11, Color(1.0, 0.6, 0.45) if beset else UiTheme.BONE)
	h._sign(Icons.glyph("beast_kneel" if kneel > 0.0 else "beast_leg"), Rect2(Vector2(x + W * 0.5 - 9.0, top + 25.0), Vector2.ONE * 18.0), Color(1.0, 0.5, 0.36) if kneel > 0.0 else Color.WHITE)
	return top + 54.0


func chips(p: Player) -> Array:
	var out: Array = []
	if stretch >= 0 and world.director.running and not freed:
		out.append([ROADS[kind()]["name"], ROADS[kind()]["icon"], ROADS[kind()]["colour"]])
	if voting():
		var on := stage_side(p.global_position)
		out.append([("Choose the road on the prow: %d s" if on < 0 else "You choose left: %d s" if on == 0 else "You choose right: %d s") % ceili(vote_left()), "beast_horn", UiTheme.EMBER])
	if kneel > 0.0:
		out.append(["On its knees: %d s" % ceili(kneel), "beast_kneel", Color(1.0, 0.5, 0.36)])
	if herd.x >= 0.0:
		out.append([["Herd on the left: %d s", "Herd on the right: %d s"][int(herd.x)] % ceili(herd.y), "thunder_bull", Color(0.72, 0.8, 1.0)])
	if p.net_id() in carriers:
		out.append(["Take the bale to the prow", "fodder", Color(0.95, 0.82, 0.45)])
	if _shove_what >= 0:
		out.append(["Throwing the bridge off: %d%%" % floori(_shove / SHOVE * 100.0), "plank", UiTheme.EMBER])
	if other_at >= 1.0:
		for k in 3:
			if chains[k] < 1.0 and p.global_position.distance_to(RodamonLand.CHAINS[k]) < CHAIN_REACH:
				out.append(["Breaking the chain: %d%%" % floori(chains[k] * 100.0), "chain_link", UiTheme.EMBER])
	return out


func draw_marks(h: Hud) -> void:
	var p := h.player
	if p.dead:
		return
	if voting():
		var i := 1 if stretch == 0 else 3
		var kinds: Array = RodamonRoad.STRETCHES[i]["kinds"]
		for side in 2:
			AstraHud._mark(h, Vector3(4.4 * (side * 2 - 1), RodamonLand.TOP + 3.6, -28.5), "beast_horn", ROADS[kinds[side]]["colour"], str(ROADS[kinds[side]]["name"]).to_upper(), true)
	for berth: int in wagons:
		var wagon := _wagon(berth)
		if wagon and wagon.boarding() and wagon.bridge_end().distance_to(p.global_position) > SHOVE_REACH:
			AstraHud._mark(h, wagon.bridge_end() + Vector3.UP * 1.4, "plank", Color(1.0, 0.6, 0.35), "THROW IT OFF", true)
	if gong <= 0.0 and not by_gong(p) and (herd.x >= 0.0 or aboard_legs(0) + aboard_legs(1) >= 3):
		AstraHud._mark(h, RodamonLand.GONG + Vector3.UP * 2.2, "beast_gong", Color(1.0, 0.82, 0.42), "STRIKE THE GONG", false)
	for side in 2:
		if aboard_legs(side) > 0 and legs[side] < LEG:
			AstraHud._mark(h, Vector3(29.0 * (side * 2 - 1), RodamonLand.LOW + 2.0, 1.0), "hookclimber", Color(1.0, 0.5, 0.36), "", false)
	if p.net_id() in carriers:
		AstraHud._mark(h, RodamonLand.TROUGH + Vector3.UP * 1.6, "fodder", Color(0.95, 0.82, 0.45), "FEED IT", true)
	elif minf(legs.x, legs.y) < 45.0:
		for at in RodamonLand.STACKS:
			AstraHud._mark(h, at + Vector3.UP * 4.4, "fodder", Color(0.95, 0.82, 0.45), "", false)
	if other_at >= 1.0 and not freed:
		for k in 3:
			if chains[k] < 1.0 and p.global_position.distance_to(RodamonLand.CHAINS[k]) > CHAIN_REACH:
				AstraHud._mark(h, RodamonLand.CHAINS[k] + Vector3.UP * 3.0, "chain_link", Color(1.0, 0.6, 0.35), "", true)


## The chart: the shell, its galleries, the walls, and the Chained One when it is there.
func draw_land(panel: MapPanel) -> void:
	var oval := func(size: Vector2, centre: Vector3) -> PackedVector2Array:
		var out := PackedVector2Array()
		for k in 40:
			out.append(panel.spot(centre + RodamonLand.rim(TAU * k / 40.0, 0.0, size)))
		return out
	var under := PackedVector2Array()
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		under.append(panel.spot(Vector3(c.x * RodamonLand.HALF, 0, c.y * RodamonLand.HALF)))
	Ink.colored_polygon(panel.pen, under, Color(0.07, 0.1, 0.09))
	for side: float in [-1.0, 1.0]: # legs, and the gallery
		for at in RodamonLand.LEGS:
			if signf(at.x) == side:
				Ink.circle(panel.pen, panel.spot(Vector3(at.x * 1.1, 0, at.y)), maxf(3.0, 5.0 * panel._ppm), Color(0.24, 0.26, 0.22))
		var hall := PackedVector2Array()
		for c: Vector2 in [Vector2(RodamonLand.HALL.x, -RodamonLand.HALL_HALF), Vector2(RodamonLand.HALL.y, -RodamonLand.HALL_HALF), Vector2(RodamonLand.HALL.y, RodamonLand.LANDING), Vector2(21.0, RodamonLand.LANDING), Vector2(21.0, RodamonLand.HALL_UP), Vector2(RodamonLand.HALL.x, RodamonLand.HALL_UP)]:
			hall.append(panel.spot(Vector3(side * c.x, 0, c.y)))
		Ink.colored_polygon(panel.pen, hall, Color(0.5, 0.36, 0.22))
	Ink.colored_polygon(panel.pen, oval.call(Vector2(7.0, 12.0), Vector3(0, 0, -52)), Color(0.3, 0.32, 0.26))
	Ink.colored_polygon(panel.pen, oval.call(RodamonLand.RIM, Vector3.ZERO), Color(0.36, 0.33, 0.2))
	if other_at >= 1.0:
		Ink.colored_polygon(panel.pen, oval.call(RodamonLand.OTHER_RIM, RodamonLand.OTHER), Color(0.33, 0.2, 0.18))
		for z in RodamonLand.PLANKS:
			Ink.polyline(panel.pen, PackedVector2Array([panel.spot(Vector3(20, 0, z)), panel.spot(Vector3(50, 0, z))]), Color(0.66, 0.5, 0.32), maxf(3.0, 4.0 * panel._ppm), true)
	var wall := PackedVector2Array()
	for p in RodamonLand.outline():
		wall.append(panel.spot(Vector3(p.x, 0, p.y)))
	Ink.colored_polygon(panel.pen, wall, Color(0.42, 0.44, 0.24))
	var stage := PackedVector2Array()
	var r := RodamonLand.STAGE
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		stage.append(panel.spot(Vector3(c.x, 0, c.y)))
	Ink.colored_polygon(panel.pen, stage, Color(0.62, 0.46, 0.28))
	wall.append(wall[0])
	Ink.polyline(panel.pen, wall, Color(0.12, 0.08, 0.05), maxf(3.0, 3.0 * panel._ppm), true)
	Ink.polyline(panel.pen, wall, Color(0.66, 0.47, 0.28), maxf(1.4, 1.6 * panel._ppm), true)


func keys() -> Array[String]:
	return ["beast_gong", "fodder", "sail_wagon"]


func map_moves() -> bool:
	return other != null and other_at < 1.0


func draw_map(panel: MapPanel) -> void:
	Ink.circle(panel.pen, panel.spot(RodamonLand.GONG), 3.6, Color(1.0, 0.8, 0.36) if gong <= 0.0 else Color(0.5, 0.42, 0.26))
	for at in RodamonLand.STACKS:
		Ink.circle(panel.pen, panel.spot(at), 3.2, Color(0.95, 0.82, 0.45))
	for berth: int in wagons:
		var wagon := _wagon(berth)
		if wagon and wagon.come > 0.6:
			Ink.circle(panel.pen, panel.spot(wagon.position), 5.0, Color(1.0, 0.5, 0.3))
	if other_at >= 1.0:
		for k in 3:
			if chains[k] < 1.0:
				Ink.circle(panel.pen, panel.spot(RodamonLand.CHAINS[k]), 4.2, Color(1.0, 0.6, 0.35))


# --- Bots -----------------------------------------------------------------------------------------------------------

## A bot sees to what no other bot is nearer to: a bridge, the gong, a bale, and at the end the chains. The prow's
## stage is over ground it can walk under, and its ways are told flat: near it, it is taken to be up there.
func errand(bot: Player) -> Vector3:
	var at := bot.global_position
	for berth: int in wagons:
		var wagon := _wagon(berth)
		if wagon and wagon.boarding() and at.distance_to(wagon.bridge_end()) < 30.0 and _nearest(bot, wagon.bridge_end()):
			if at.distance_to(wagon.bridge_end()) < SHOVE_REACH:
				asked("shove", [berth], bot.net_id())
			return wagon.bridge_end() + Vector3(-1.6 * signf(wagon.bridge_end().x), 0, 0)
	if other_at >= 1.0 and not freed:
		var best := Vector3.INF
		for k in 3:
			if chains[k] < 1.0 and (best == Vector3.INF or RodamonLand.CHAINS[k].distance_to(at) < best.distance_to(at)):
				best = RodamonLand.CHAINS[k]
		return best + Vector3(-1.8, 0, 0) if best != Vector3.INF else Vector3.INF
	if bot.net_id() in carriers:
		if by_trough(bot):
			asked("feed", [], bot.net_id())
		return RodamonLand.TROUGH + Vector3(0, 0, 1.9)
	if _gong_wanted() and _nearest(bot, RodamonLand.GONG):
		if by_gong(bot):
			asked("gong", [], bot.net_id())
		return RodamonLand.GONG + Vector3(0.4, 0, 1.6)
	if minf(legs.x, legs.y) < 40.0 and carriers.is_empty() and _nearest(bot, RodamonLand.STACKS[0]):
		if by_stack(bot):
			asked("bale", [], bot.net_id())
		return RodamonLand.STACKS[0] + Vector3(-2.9, 0, -1.0)
	return Vector3.INF


func urgent(bot: Player) -> bool:
	return errand(bot) != Vector3.INF


func _gong_wanted() -> bool:
	return gong <= 0.0 and kneel <= 0.0 and (herd.x >= 0.0 or aboard_legs(0) + aboard_legs(1) >= 2 or (aboard_legs(0) > 0 and legs.x < 45.0) or (aboard_legs(1) > 0 and legs.y < 45.0))


func _nearest(bot: Player, to: Vector3) -> bool:
	var here := _flat(bot.global_position, to)
	for p: Target in world.players:
		var who := world.peer_of(p)
		if Net.is_bot(who) and who != bot.net_id() and not p.dead and _flat(p.global_position, to) < here:
			return false
	return true


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
