class_name GelmarSiege
extends LandRule
## The siege of Gelmar (docs/GELMAR.md): four armies in the order the sea took them, and three great guns that
## break the ice before a gate. The host (or a phone alone) sends the armies, fires the guns and drowns whoever
## is on a field as it opens; `state` tells the other phones how the ice, the guns and the longships stand.

const ARMY_TIME := 150.0
const FIRST_AT := 7.0
const CAPTAIN_AT := 100.0 # into its army's time
const CRACK := 2.4 # seconds from the shot to the break
const OPEN := 40.0 # seconds of open water
const RELOAD := 75.0
const POWDER := 12.0 # seconds between one gun and the next
const GUN_REACH := 3.4
const PLUNGE := 34.0 # what falling in costs a player
const CAPTAIN_KEEPS := 0.72 # of its health, when the sea takes a captain or a beast and they climb out
const SHIP_EVERY := 17.0
const SHIPS_AT_ONCE := 3
const CREW := 7
const CREW_EVERY := 1.7
const CUT := 1.1 # seconds beside a rope to cut it
const CUT_REACH := 2.4
const BORER_EVERY := 21.0
const BLIZZARD_EVERY := 55.0
const BLIZZARD := 22.0
const SQUAD := 8
const STAY := 5 # of an army, when the next one comes

const ARMIES := [
	{"name": "The Bronze Legion", "word": "The Bronze Legion comes out of the ice", "horn": "horn_legion", "captain": "legate", "icon": "legionary", "colour": Color(0.95, 0.68, 0.36)},
	{"name": "The Horse Lords", "word": "The Horse Lords ride", "horn": "horn_steppe", "captain": "steppe_khan", "icon": "steppe_rider", "colour": Color(0.98, 0.5, 0.36)},
	{"name": "The Longships", "word": "The longships are coming over the ice", "horn": "horn_north", "captain": "jarl", "icon": "draugr", "colour": Color(0.72, 0.8, 0.95)},
	{"name": "The Winter King", "word": "The Winter King has woken", "horn": "horn_winter", "captain": "winter_king", "icon": "winter_king", "colour": Color(0.55, 0.92, 1.0)}]

var ice: GelmarIce
var army := -1
var open_left := PackedFloat32Array([0.0, 0.0, 0.0])
var crack_left := PackedFloat32Array([0.0, 0.0, 0.0])
var reload := PackedFloat32Array([0.0, 0.0, 0.0])
var powder := 0.0
var blizzard := 0.0
var ships := {} # berth -> GelmarShip
var drowned := 0 # by the ice, all told
var _shooter := [0, 0, 0]
var _captains := 0
var _send_in := FIRST_AT
var _ship_in := 6.0
var _borer_in := 9.0
var _blizzard_in := 20.0
var _look_in := 0.0
var _cutting := 0.0
var _cut_what := Vector2i(-1, -1)
var _white := 0.0


func _ready() -> void:
	ice = world.gelmar_ice
	ice.learn()


func _gun_ready(g: int) -> bool:
	return reload[g] <= 0.0 and powder <= 0.0 and open_left[g] <= 0.0 and crack_left[g] <= 0.0


func reload_time() -> float:
	return IslandAid.GUN_LOADED if world.aided(IslandAid.WATCH) else RELOAD


func open_time() -> float:
	return IslandAid.ICE_OPEN if world.aided(IslandAid.WATCH, 3) else OPEN


## The gun this player stands by, or -1.
static func gun_by(p: Target) -> int:
	for g in 3:
		var at := GelmarLand.gun(g)
		var d := p.global_position - at
		if Vector2(d.x, d.z).length() < GUN_REACH and absf(d.y) < 1.6:
			return g
	return -1


# --- On every phone ----------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	for g in 3:
		reload[g] = maxf(0.0, reload[g] - delta)
		open_left[g] = maxf(0.0, open_left[g] - delta)
		if crack_left[g] > 0.0:
			crack_left[g] = maxf(0.0, crack_left[g] - delta)
			ice.set_cracking(g, 1.0 - crack_left[g] / CRACK)
			if crack_left[g] <= 0.0:
				ice.set_cracking(g, 0.0)
	powder = maxf(0.0, powder - delta)
	blizzard = maxf(0.0, blizzard - delta)
	var white := 1.0 if blizzard > 0.0 else 0.0
	world.air.wild = blizzard > 0.0
	if _white != white:
		_white = move_toward(_white, white, delta / 3.0)
		world.night_fog = lerpf(0.0062 if Game.quality > 0 else 0.0085, 0.034, _white)
		world._sky_material.set_shader_parameter("aurora", lerpf(1.25, 0.2, _white))
		world._sky_value = -1.0
	for berth: int in ships.keys(): # (one that went down is gone)
		if not is_instance_valid(ships[berth]):
			ships.erase(berth)
	for p: Player in world.local_players():
		_plunge(p)
		if p == world.player:
			_cut(p, delta)
	for berth: int in ships.keys():
		var ship := _ship(berth)
		if ship and not rules() and ship.come < 1.0 and not ice.open[ship._place["gate"]]:
			ship.come = minf(1.0, ship.come + delta / GelmarShip.HAUL)


## Whoever stands on a field as it opens goes in, and comes out on the nearer shore, hurt and slowed.
func _plunge(p: Player) -> void:
	if p.dead or p.global_position.y > 0.6:
		return
	var g := GelmarLand.field_at(p.global_position, 0.8)
	if g < 0 or not ice.open[g] or ice.broken[g] < 0.35:
		return
	var far := Vector2(p.global_position.x, p.global_position.z).length()
	var out := GelmarLand.FIELD_NEAR - 2.5 if far < 80.0 else GelmarLand.FIELD_FAR + 2.5
	var at := GelmarLand.at(GelmarLand.bearing_of(p.global_position), out)
	world.fx_water(p.global_position, 1.8)
	p.global_position = Vector3(at.x, world.ground_at(at) + 0.1, at.z)
	p.velocity = Vector3.ZERO
	p.hurt(PLUNGE, at, null)
	p.apply_status(Net.Status.SLOW, 3.0)
	p.sfx("ice_break", -2.0)


## Standing by a rope's top cuts it.
func _cut(p: Player, delta: float) -> void:
	var by := Vector2i(-1, -1)
	if not p.dead:
		for berth: int in ships:
			var ship := _ship(berth)
			if ship and ship.at_wall():
				for n in 2:
					if ship.ropes & (1 << n) and p.global_position.distance_to(ship.rope(n)["top"]) < CUT_REACH:
						by = Vector2i(berth, n)
	if by != _cut_what:
		_cut_what = by
		_cutting = 0.0
	if by.x >= 0:
		_cutting += delta
		if _cutting >= CUT:
			_cutting = 0.0
			ask("cut", [by.x, by.y])


# --- The host ------------------------------------------------------------------------------------------------

func direct(delta: float) -> void:
	var t := elapsed()
	var now := clampi(int(t / ARMY_TIME), 0, 3)
	if now != army:
		army = now
		_captains = 0
		_send_in = FIRST_AT if t < FIRST_AT else 2.0
		say("army", [army])
		_call_back()
	var mine := t - army * ARMY_TIME
	for g in 3:
		if ice.open[g] and open_left[g] <= 0.0:
			say("knit", [g])
	if mine >= CAPTAIN_AT and _captains == 0:
		var id: String = ARMIES[army]["captain"]
		var g := _way_in()
		var at := _muster(g)
		if at != Vector3.INF and world.spawn_zombie(id, at):
			_captains = 1
			_last().fort_gate = g
			say("captain", [army])
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = 1.6
		if world.count_living() < world.director.target_population():
			_muster_army()
	match army:
		2: _tick_ships(delta)
		3:
			_borer_in -= delta
			if _borer_in <= 0.0:
				_borer_in = BORER_EVERY
				_send_borer()
			_blizzard_in -= delta
			if _blizzard_in <= 0.0:
				_blizzard_in = BLIZZARD_EVERY
				say("blizzard", [])
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.4
		_turn_aside()
		_swim()


## A new army finds room: of the one before, the ice takes back all but the STAY nearest a player (never a captain).
func _call_back() -> void:
	var old: Array[Zombie] = []
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.def.get("miniboss", false):
			old.append(z)
	var near := func(z: Zombie) -> float:
		var best := INF
		for p: Target in world.players:
			best = minf(best, p.global_position.distance_to(z.position))
		return best
	old.sort_custom(func(a: Zombie, b: Zombie) -> bool: return near.call(a) < near.call(b))
	for z in old.slice(STAY):
		world.fx_mist(z.position + Vector3.UP * 0.6, 1.5)
		z.next_hitter = 0
		z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())


func _last() -> Zombie:
	return world.zombies.back()


## The gate to send the next against: of those whose ice is whole, the one with the fewest.
func _way_in() -> int:
	var counts := [0, 0, 0]
	for z in world.zombies:
		if z.is_alive() and z.fort_gate >= 0 and z.fort_gate < 3:
			counts[z.fort_gate] += 1
	var best := -1
	for g in 3:
		if not ice.open[g] and crack_left[g] <= 0.0 and (best < 0 or counts[g] < counts[best] or (counts[g] == counts[best] and randf() < 0.5)):
			best = g
	return best if best >= 0 else randi() % 3


func _muster(g: int, spread := 0.62) -> Vector3:
	for n in 14:
		var at := GelmarLand.at(GelmarLand.GATES[g] + randf_range(-spread, spread), randf_range(GelmarLand.MUSTER.x, GelmarLand.MUSTER.y))
		if maxf(absf(at.x), absf(at.z)) < world.half_size - 8.0 and world.grid.is_free(world.grid.to_cell(at)):
			return at
	return Vector3.INF


func _send(id: String, g: int, at: Vector3) -> Zombie:
	if at == Vector3.INF or not world.spawn_zombie(id, at):
		return null
	var z := _last()
	z.fort_gate = g
	z.state = Zombie.State.INVESTIGATE
	return z


func _muster_army() -> void:
	var g := _way_in()
	match army:
		0: _square(g)
		1:
			if randf() < 0.24:
				_square(g, 4)
			else:
				for n in 3:
					_send("steppe_rider", g, _muster(g))
		2:
			if randf() < 0.55:
				_send("draugr", g, _muster(g))
				_send("draugr", g, _muster(g))
			elif randf() < 0.5:
				_square(g, 4)
			else:
				_send("steppe_rider", g, _muster(g))
		3:
			if world.count_type("mammoth") < 1 + (world.players.size() - 1) / 2 and randf() < 0.14:
				var beast := _send("mammoth", g, _muster(g, 0.2))
				if beast:
					say("beast", [])
			elif world.count_type("frost_giant") < 2 + world.players.size() / 3 and randf() < 0.22:
				_send("frost_giant", g, _muster(g, 0.4))
			else:
				for n in 3:
					_send("frost_thrall", g, _muster(g))


## A square of the Legion: ranks of four, one body of men.
func _square(g: int, many := SQUAD) -> void:
	var at := _muster(g, 0.35)
	if at == Vector3.INF:
		return
	var men: Array = []
	var side := GelmarLand.side(GelmarLand.bearing_of(at))
	var back := GelmarLand.way(GelmarLand.bearing_of(at))
	for n in many:
		var slot := at + side * ((n % GelmarMind.ROW) - 1.5) * GelmarMind.GAP.x + back * (n / GelmarMind.ROW) * GelmarMind.GAP.y
		if not world.grid.is_free(world.grid.to_cell(slot)):
			continue
		var z := _send("legionary", g, slot)
		if z:
			z.rotation.y = atan2(-back.x, -back.z)
			men.append(z)
	for z: Zombie in men:
		var mind := z.mesenlla_mind as GelmarMind
		mind.squad = {"men": men}
		mind.phase = "march"


## Those still out on the far side of open water go round to another gate.
func _turn_aside() -> void:
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.fort_gate < 0 or z.fort_gate > 2:
			continue
		var g := z.fort_gate
		if not ice.open[g] and crack_left[g] <= 0.0:
			continue
		if Vector2(z.position.x, z.position.z).length() < GelmarLand.FIELD_NEAR or GelmarLand.field_at(z.position) >= 0:
			continue
		var other := _way_in()
		if ice.open[other] or crack_left[other] > 0.0:
			continue
		z.fort_gate = other
		z._clear_goal()


## Whoever is on an open field goes under: the small for good, the great ones to climb out behind it, hurt.
func _swim() -> void:
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.flies or z.position.y > 0.7:
			continue
		var g := GelmarLand.field_at(z.position, 0.5)
		if g >= 0 and ice.open[g] and ice.broken[g] > 0.25:
			_sink(z, g)


func _sink(z: Zombie, g: int) -> void:
	world.fx_water(z.position, 2.4 if z.def.get("miniboss", false) or z._custom else 1.3)
	world.sfx_at("ice_splash", z.position, 0.0)
	if z.def.get("miniboss", false) or z.type_id in ["mammoth", "frost_giant"]:
		var at := GelmarLand.at(GelmarLand.bearing_of(z.position), GelmarLand.FIELD_FAR + 5.0)
		z.position = Vector3(at.x, world.ground_at(at), at.z)
		z._clear_goal()
		z.next_hitter = _shooter[g]
		z.take_damage(z.hp * (1.0 - CAPTAIN_KEEPS), Vector3.ZERO, 0.0, z.centre())
	else:
		drowned += 1
		z.next_hitter = _shooter[g]
		z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())


func _tick_ships(delta: float) -> void:
	_ship_in -= delta
	if _ship_in <= 0.0:
		_ship_in = SHIP_EVERY
		if ships.size() < SHIPS_AT_ONCE and elapsed() < 3.0 * ARMY_TIME - 25.0:
			var free: Array[int] = []
			for n in 6:
				if not ships.has(n) and not ice.open[n / 2]:
					free.append(n)
			if not free.is_empty():
				say("ship", [free.pick_random()])
	for berth: int in ships.keys():
		var ship := _ship(berth)
		if ship == null or ship.sinking > 0.0:
			continue
		if ship.come < 1.0:
			if not ice.open[ship._place["gate"]]:
				ship.come = minf(1.0, ship.come + delta / GelmarShip.HAUL)
				if ship.come >= 1.0:
					say("moored", [berth])
			continue
		if ship.ropes == 0:
			continue
		ship.next -= delta
		if ship.next <= 0.0 and ship.crew > 0:
			ship.next = CREW_EVERY
			var ends: Array[int] = []
			for n in 2:
				if ship.ropes & (1 << n):
					ends.append(n)
			var line := ship.rope(ends.pick_random())
			if world.spawn_zombie("draugr", line["foot"]):
				ship.crew -= 1
				var z := _last()
				z.fort_gate = int(ship._place["gate"])
				(z.mesenlla_mind as GelmarMind).take_rope(line)
		if ship.crew <= 0:
			say("founder", [berth])


func _send_borer() -> void:
	for n in 14:
		var at := GelmarLand.at(randf() * TAU, randf_range(9.0, 30.0), GelmarLand.FLOOR)
		if world.fort.inside(at) and world.grid.is_free(world.grid.to_cell(at)):
			at.y = world.ground_at(at)
			if world.spawn_zombie("ice_borer", at):
				say("borer", [at])
				MistSeal.cast(_last(), at, 2.8, 0.6, _last()._damage, 0.0, MistSeal.Style.FROST)
			return


# --- What happens once, on every phone --------------------------------------------------------------------------

func said(what: String, args: Array) -> void:
	match what:
		"army":
			army = clampi(int(args[0]), 0, 3)
			world.director.local_banner(ARMIES[army]["word"], 4.0)
			Sfx.play(ARMIES[army]["horn"], 0.0, 1.0, 1.0)
		"captain":
			var id: String = ARMIES[clampi(int(args[0]), 0, 3)]["captain"]
			world.director.local_banner("%s is on the ice" % ZombieDefs.ALL[id]["name"], 4.0)
			Sfx.play(ARMIES[clampi(int(args[0]), 0, 3)]["horn"], 0.0, 0.86, 1.0)
		"beast":
			world.director.local_banner("A mammoth is coming for a gate", 3.5)
			Sfx.play("mammoth_call", 0.0, 1.0, 1.0)
		"fire":
			var g := clampi(int(args[0]), 0, 2)
			crack_left[g] = CRACK
			reload[g] = reload_time()
			powder = POWDER
			_shot_seen(g)
		"break":
			var g := clampi(int(args[0]), 0, 2)
			crack_left[g] = 0.0
			open_left[g] = open_time()
			ice.set_cracking(g, 0.0)
			ice.set_open(g, true)
			var mid := GelmarLand.at(GelmarLand.GATES[g], 74.0)
			world.sfx_at("ice_break", mid, 8.0)
			for n in 7:
				world.fx_water(GelmarLand.at(GelmarLand.GATES[g] + (n - 3) * 0.24, 67.0 + (n * 5) % 16), 2.0 + (n % 3) * 0.6)
		"knit":
			var g := clampi(int(args[0]), 0, 2)
			open_left[g] = 0.0
			ice.set_open(g, false)
			world.sfx_at("ice_knit", GelmarLand.at(GelmarLand.GATES[g], 66.0), 4.0)
		"ship":
			_launch(clampi(int(args[0]), 0, 5))
			world.sfx_at("horn_north", GelmarLand.at(GelmarLand.GATES[int(args[0]) / 2], 96.0), 4.0)
		"moored":
			var ship := _ship(int(args[0]))
			if ship:
				ship.come = 1.0
				ship.ropes = 1 if world.aided(IslandAid.WATCH, 4) else 3
				ship.crew = CREW + 2 * (world.players.size() - 1)
				ship.next = 0.8
				world.sfx_at("rope_throw", ship.rope(0)["top"], 3.0)
				world.director.local_banner("Ropes on the wall by the %s gate" % GelmarLand.NAMES[int(ship._place["gate"])], 3.0)
		"cut":
			var ship := _ship(int(args[0]))
			if ship:
				ship.ropes &= ~(1 << clampi(int(args[1]), 0, 1))
				world.sfx_at("rope_cut", ship.rope(clampi(int(args[1]), 0, 1))["top"], 3.0)
		"founder":
			var ship := _ship(int(args[0]))
			if ship:
				ship.founder()
				ships.erase(int(args[0]))
		"borer":
			var at: Vector3 = args[0]
			world.fx_dust(at, 1.6)
			world.sfx_at("borer_rise", at, 4.0)
			if randf() < 0.5 or world.player.global_position.distance_to(at) < 30.0:
				world.director.local_banner("Something is coming up inside the walls", 3.0)
		"blizzard":
			blizzard = BLIZZARD
			Sfx.play("blizzard", 0.0, 1.0, 1.0)
			world.director.local_banner("A blizzard comes down", 3.0)


## The great gun over a gate goes off: fire at its mouth, the shell's fall, the crack running out from it.
func _shot_seen(g: int) -> void:
	var out := GelmarLand.way(GelmarLand.GATES[g])
	var mouth := GelmarLand.by_gate(g, GelmarLand.CURTAIN + 2.8, 0.0, GelmarLand.FLOOR + Fort.WALL_H + 1.6)
	world.fx_blast(mouth, 2.6, Color(1.0, 0.75, 0.4, 0.6))
	world.fx_mist(mouth + out, 2.2)
	world.sfx_at("great_gun", mouth, 8.0)
	var fall := GelmarLand.at(GelmarLand.GATES[g], 74.0)
	get_tree().create_timer(0.35).timeout.connect(func() -> void:
		if is_instance_valid(world):
			world.fx_blast(fall + Vector3.UP, 5.0, Color(0.7, 0.92, 1.0, 0.6))
			world.fx_ring(fall + Vector3.UP * 0.2, 14.0, Color(0.6, 0.92, 1.0))
			world.sfx_at("ice_crack", fall, 8.0))
	if world.player and world.player.global_position.distance_to(mouth) < 14.0:
		world.player.shake(0.5)


func _ship(berth: int) -> GelmarShip:
	return ships[berth] if ships.has(berth) and is_instance_valid(ships[berth]) else null


func _launch(berth: int) -> GelmarShip:
	if _ship(berth):
		return ships[berth]
	var ship := GelmarShip.new(world, berth)
	add_child(ship)
	ships[berth] = ship
	return ship


func asked(what: String, args: Array, peer: int) -> void:
	match what:
		"fire":
			var g := clampi(int(args[0]), 0, 2)
			if not _gun_ready(g):
				return
			_shooter[g] = peer
			say("fire", [g])
			get_tree().create_timer(CRACK).timeout.connect(func() -> void:
				if is_instance_valid(world) and not world._dawn_done:
					say("break", [g])
					_swim_all(g))
		"cut":
			var ship := _ship(int(args[0]))
			var n := clampi(int(args[1]), 0, 1)
			if ship and ship.ropes & (1 << n):
				say("cut", [int(args[0]), n])
				for z: Zombie in world.zombies.duplicate():
					if z.is_alive() and z.mesenlla_mind is GelmarMind:
						var mind := z.mesenlla_mind as GelmarMind
						if mind.phase == "climb" and mind.rope.get("ship") == ship and int(mind.rope["n"]) == n:
							z.next_hitter = peer
							z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())
				if ship.ropes == 0:
					say("founder", [int(args[0])])


func _swim_all(g: int) -> void:
	for wait: float in [0.45, 0.9, 1.5]:
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			if is_instance_valid(world) and ice.open[g]:
				_swim())


# --- For the phones that joined --------------------------------------------------------------------------------------

func state() -> Array:
	var fleet: Array = []
	for berth: int in ships:
		var ship := _ship(berth)
		if ship and ship.sinking <= 0.0:
			fleet.append([berth, snappedf(ship.come, 0.01), ship.ropes])
	return [army, open_left, crack_left, reload, powder, blizzard, fleet, drowned]


func follow(s: Array) -> void:
	if s.size() < 8:
		return
	army = clampi(int(s[0]), -1, 3)
	for g in 3:
		open_left[g] = float(s[1][g])
		reload[g] = float(s[3][g])
		var want: bool = open_left[g] > 0.0
		if want != ice.open[g]:
			ice.set_open(g, want)
	powder = float(s[4])
	blizzard = float(s[5])
	var here := []
	for one: Array in s[6]:
		var ship := _launch(clampi(int(one[0]), 0, 5))
		here.append(int(one[0]))
		ship.come = maxf(ship.come, float(one[1])) if float(one[1]) < 1.0 else 1.0
		ship.ropes = int(one[2])
	for berth: int in ships.keys():
		var ship := _ship(berth)
		if ship and not berth in here and ship.sinking <= 0.0 and ship.come > 0.05:
			ship.founder()
			ships.erase(berth)
	drowned = int(s[7])


# --- What the rest of the game asks --------------------------------------------------------------------------------------

func crowd() -> float:
	return 1.55


func opening_line() -> String:
	return "Keep the Star Splinter until the dawn"


func may_lie(at: Vector3) -> bool:
	return Vector2(at.x, at.z).length() < GelmarLand.ROCK + 2.0


func dawn() -> void:
	blizzard = 0.0
	for g in 3:
		ice.set_open(g, true)
	for berth: int in ships.keys():
		var ship := _ship(berth)
		if ship:
			ship.founder()


func button(p: Player) -> Array:
	var g := gun_by(p)
	if g < 0:
		return []
	return ["great_gun", "The ice is open" if open_left[g] > 0.0 or crack_left[g] > 0.0 else "Break the ice" if _gun_ready(g) else "Loading the gun"]


func button_wait(p: Player) -> Vector2:
	var g := gun_by(p)
	if g < 0 or open_left[g] > 0.0 or crack_left[g] > 0.0:
		return Vector2.ZERO
	return Vector2(maxf(reload[g], powder), reload_time())


func button_ready(p: Player) -> bool:
	var g := gun_by(p)
	return g >= 0 and _gun_ready(g)


func press(p: Player) -> void:
	var g := gun_by(p)
	if g >= 0 and _gun_ready(g):
		ask("fire", [g])


## Under the clock: the three fields of ice as they lie round the fort, each with its gun.
func draw_state(h: Hud, s: Vector2, top: float) -> float:
	const W := 236.0
	var x := s.x * 0.5 - W * 0.5
	Ink.style_box(h.pen, h._backing, Rect2(x, top, W, 48.0))
	for g in 3:
		var at := Vector2(x + W * (g + 0.5) / 3.0, top + 24.0)
		var whole := Color(0.72, 0.9, 1.0)
		var r := 15.0
		if crack_left[g] > 0.0:
			r += 2.0 * sin(Time.get_ticks_msec() * 0.03)
			whole = Color(1.0, 0.8, 0.45)
		Ink.circle(h.pen, at, r, Color(0.02, 0.05, 0.09, 0.95))
		if open_left[g] > 0.0:
			Ink.arc(h.pen, at, r - 2.0, -PI * 0.5, -PI * 0.5 + TAU * open_left[g] / open_time(), 24, Color(0.3, 0.62, 0.9), 4.0, true)
		else:
			Ink.circle(h.pen, at, r - 2.5, Color(whole, 0.85))
			for k in 3:
				var a := 0.6 + k * 2.1
				h.pen.draw_line(at, at + Vector2(cos(a), sin(a)) * (r - 3.0), Color(0.2, 0.42, 0.58, 0.8), 1.4, true)
		var name := Lingo.initial(["S", "E", "W"][g])
		h._text(name, at + Vector2(20.0, 1.0), h.HUD_SMALL, UiTheme.BONE)
		# Its gun: gold when it is loaded, filling while it is not.
		var gun := at + Vector2(27.0, 11.0)
		if _gun_ready(g) or (reload[g] <= 0.0 and open_left[g] <= 0.0):
			Ink.circle(h.pen, gun, 4.5, Color(1.0, 0.8, 0.36) if powder <= 0.0 else Color(0.62, 0.5, 0.28))
		else:
			Ink.circle(h.pen, gun, 4.5, Color(0.25, 0.22, 0.18))
			Ink.arc(h.pen, gun, 4.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - reload[g] / reload_time()), 12, Color(1.0, 0.8, 0.36), 2.0, true)
	return top + 52.0


func chips(p: Player) -> Array:
	var out: Array = []
	if army >= 0 and world.director.running:
		out.append([ARMIES[army]["name"], ARMIES[army]["icon"], ARMIES[army]["colour"]])
	if _cut_what.x >= 0:
		out.append(["Cutting the rope: %d%%" % floori(_cutting / CUT * 100.0), "rope_hook", UiTheme.EMBER])
	if blizzard > 0.0:
		out.append(["Blizzard", "snow", Color(0.7, 0.92, 1.0)])
	var g := gun_by(p)
	if g >= 0 and not _gun_ready(g):
		if open_left[g] > 0.0:
			out.append(["Open water: %d s" % ceili(open_left[g]), "broadside", Color(0.6, 0.85, 1.0)])
		elif crack_left[g] <= 0.0:
			out.append(["Loading: %d s" % ceili(maxf(reload[g], powder)), "broadside", UiTheme.BONE])
	return out


func draw_marks(h: Hud) -> void:
	var p := h.player
	if p.dead:
		return
	for berth: int in ships:
		var ship := _ship(berth)
		if ship and ship.at_wall():
			for n in 2:
				if ship.ropes & (1 << n):
					var top: Vector3 = ship.rope(n)["top"]
					if top.distance_to(p.global_position) > CUT_REACH:
						AstraHud._mark(h, top + Vector3.UP * 0.7, "rope_hook", Color(1.0, 0.6, 0.35), "CUT IT", n == 0)
	if gun_by(p) < 0 and world.fort.inside(p.global_position):
		for g in 3:
			if _gun_ready(g):
				AstraHud._mark(h, GelmarLand.gun(g) + Vector3.UP * 1.9, "broadside", Color(1.0, 0.82, 0.42), "", false)


## The three fields of ice, pale while they hold and black water while they do not, the ridges that part them,
## and the star of the fort.
func draw_land(panel: MapPanel) -> void:
	for g in 3:
		var field := PackedVector2Array()
		for k in 25:
			field.append(panel.spot(GelmarLand.at(GelmarLand.GATES[g] + (k - 12) / 12.0 * 0.97, GelmarLand.FIELD_NEAR)))
		for k in 25:
			field.append(panel.spot(GelmarLand.at(GelmarLand.GATES[g] - (k - 12) / 12.0 * 0.97, GelmarLand.FIELD_FAR)))
		var col := Color(0.02, 0.1, 0.2) if ice.open[g] else Color(0.46, 0.64, 0.78)
		if crack_left[g] > 0.0:
			col = col.lerp(Color(1.0, 0.72, 0.36), 0.35 + 0.3 * sin(Time.get_ticks_msec() * 0.02))
		Ink.colored_polygon(panel.pen, field, col)
		var ridge := GelmarLand.ridge(g)
		var line := PackedVector2Array()
		for k in 9:
			line.append(panel.spot(GelmarLand.at(ridge, lerpf(GelmarLand.RIDGE_NEAR, GelmarLand.RIDGE_FAR, k / 8.0)) + GelmarLand.side(ridge) * (2.2 if k % 2 else -2.2)))
		Ink.polyline(panel.pen, line, Color(0.9, 0.96, 1.0), maxf(2.0, 3.2 * panel._ppm), true)
	var wall := PackedVector2Array()
	for p in GelmarLand.outline():
		wall.append(panel.spot(Vector3(p.x, 0, p.y)))
	Ink.colored_polygon(panel.pen, wall, Color(0.4, 0.42, 0.52))
	for g in 3:
		var a := GelmarLand.ridge(g)
		var hall := PackedVector2Array()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			hall.append(panel.spot(GelmarLand.at(a, 33.5 + c.y * 3.6) + GelmarLand.side(a) * c.x * 6.0))
		Ink.colored_polygon(panel.pen, hall, Color(0.62, 0.5, 0.38))
	wall.append(wall[0])
	Ink.polyline(panel.pen, wall, Color(0.09, 0.1, 0.14), maxf(3.0, 3.4 * panel._ppm), true)
	Ink.polyline(panel.pen, wall, Color(0.78, 0.74, 0.68), maxf(1.4, 1.7 * panel._ppm), true)


func keys() -> Array[String]:
	return ["great_gun", "open_water", "longship"]


func map_moves() -> bool:
	return crack_left[0] > 0.0 or crack_left[1] > 0.0 or crack_left[2] > 0.0


func draw_map(panel: MapPanel) -> void:
	for g in 3:
		if _gun_ready(g):
			Ink.circle(panel.pen, panel.spot(GelmarLand.by_gate(g, GelmarLand.CURTAIN + (5.5 if panel.follow else 13.0), 0.0)), 3.5, Color(1.0, 0.8, 0.36))
	for berth: int in ships:
		var ship := _ship(berth)
		if ship:
			Ink.circle(panel.pen, panel.spot(ship._hull.position), 5.0, Color(1.0, 0.5, 0.3))


## A bot goes to a loaded gun when there are enough of them out on its ice, and to a rope that holds.
func errand(bot: Player) -> Vector3:
	for berth: int in ships:
		var ship := _ship(berth)
		if ship and ship.at_wall():
			for n in 2:
				if ship.ropes & (1 << n) and bot.global_position.distance_to(ship.rope(n)["top"]) < 24.0:
					if absf(bot.global_position.y - (ship.rope(n)["top"] as Vector3).y) < 2.0 and bot.global_position.distance_to(ship.rope(n)["top"]) < CUT_REACH + 0.6:
						asked("cut", [berth, n], 0)
					return Vector3.INF
	for g in 3:
		if _gun_ready(g) and _worth(g) >= 7 and bot.global_position.distance_to(GelmarLand.by_gate(g, 22.0, 0.0)) < 16.0:
			asked("fire", [g], 0)
	return Vector3.INF


## How many of them are out on a field now.
func _worth(g: int) -> int:
	var many := 0
	for z: Zombie in world.zombies:
		if z.is_alive() and GelmarLand.field_at(z.position) == g:
			many += 1
	return many
