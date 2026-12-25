extends RefCounted
## Rodamón (docs/RODAMON.md): its rules, asked of the land itself. Run by tests/two_lands_checks.gd, whose land(), foe(),
## stand() and gone() it uses. The land is stepped by hand, so that a night takes no time.

var two: RefCounted
var t: Node
var w: World
var walk: RodamonWalk


func _init(lands: RefCounted) -> void:
	two = lands
	t = lands.t


func check(yes: bool, what: String) -> void:
	t.check(yes, what)


## The land's own time, stepped: `with` runs after each step.
func pass_time(seconds: float, with := Callable(), step := 0.1) -> void:
	for n in int(seconds / step):
		walk.tick(step)
		walk.direct(step)
		if with.is_valid():
			with.call(step)


func to(stretch: int, share := 0.0, a := -1, b := -1) -> void:
	walk.road.picks.assign([a, b])
	var begins := walk.road.begins()
	walk.road.gone = lerpf(begins[stretch], begins[mini(stretch + 1, begins.size() - 1)], share) * RodamonRoad.LONG + 0.5
	walk.stretch = stretch
	walk._captain = true
	walk._stores = 0


func clear() -> void:
	for z: Zombie in w.zombies.duplicate():
		z.release()


func run() -> void:
	w = two.land("rodamon", Game.Mode.FORT)
	walk = w.land as RodamonWalk
	check(walk != null and w.map_id == "rodamon" and w.fort != null and w.fort.gates.size() == 3 and w.fort.doors.size() == 2, "Rodamón is a fort of three gates and two small doors, on a road of its own")
	walk.set_process(false)
	w.director.set_process(false)
	w.director.running = true
	w.players.assign([w.player])
	_ground()
	await _edges()
	_ways()
	_forks()
	_legs()
	_wagons()
	_storm()
	_mourning()
	await _crook()
	await _last()
	await two.gone(w)


# --- What one stands on --------------------------------------------------------------------------------------

func _ground() -> void:
	var F := RodamonLand.FLOOR
	check(absf(w.ground_at(Vector3(0, 0, 9)) - F) < 0.12 and absf(w.ground_at(Vector3(-31, 0, 0)) - RodamonLand.LOW) < 0.12, "the town is on its back, and the galleries low on its sides")
	for side: float in [-1.0, 1.0]:
		var worst := 0.0
		for k in 60:
			var z := -12.0 + k * 0.7
			worst = maxf(worst, absf(w.ground_at(Vector3(side * 30.5, 0, z + 0.7)) - w.ground_at(Vector3(side * 30.5, 0, z))))
		check(worst < 0.62, "a gallery climbs to the ledge without a step (%.2f m at most)" % worst)
	check(RodamonLand.void_at(Vector3(-40, 0, 0)) and RodamonLand.void_at(Vector3(0, 0, 48)), "past its edges there is nothing")
	var town := w.grid.to_cell(Vector3(0, 0, 9))
	var reached := w.grid.flood(Vector3(-21.5, 0, 14))
	for side: float in [-1.0, 1.0]:
		check(reached.has(w.grid.to_cell(Vector3(side * 31, 0, 0))), "a gallery is reached from the ledge")
	check(w.grid.is_free(town), "and the town can be walked")
	for g in 3:
		check(w.fort.inside(RodamonLand.GATES[g] - RodamonLand.OUTS[g] * 3.0) and not w.fort.inside(RodamonLand.GATES[g] + RodamonLand.OUTS[g] * 3.0), "the %s gate has the town on one side of it" % RodamonLand.NAMES[g])
	# Over the edge: caught, hurt, and back on the ledge.
	w.player.guard_left = 0.0
	w.player.hp = w.player.max_hp()
	w.player.global_position = Vector3(-38, -13, 4)
	walk.tick(0.02)
	var at := w.player.global_position
	check(not RodamonLand.void_at(at) and at.y > F and w.player.hp < w.player.max_hp(), "whoever falls off is swung back on to the ledge, hurt (%s)" % at.snapped(Vector3.ONE * 0.1))
	w.player.guard_left = 99999.0
	w.player.hp = w.player.max_hp()


## The land is level a little further out than the shell one sees: nobody stands there, on either side of the rail.
func _edges() -> void:
	w.player.set_physics_process(true)
	for a: float in [PI, PI * 0.5, -PI * 0.5]:
		var out := RodamonLand.rim(a, 1.5) + Vector3.UP * (RodamonLand.FLOOR + 0.1)
		check(not RodamonLand.holds(out) and RodamonLand.holds(RodamonLand.rim(a, -0.8)), "past the shell there is nothing under one")
		two.stand(w, out)
		w.player.velocity = Vector3.ZERO
		var low := w.player.global_position.y
		var t0 := 0.0
		while t0 < 3.0:
			await t.get_tree().physics_frame
			walk._catch(w.player, 1.0 / 60.0)
			low = minf(low, w.player.global_position.y)
			t0 += 1.0 / 60.0
		var at := w.player.global_position
		check(low < RodamonLand.FLOOR - 5.0 and RodamonLand.holds(at), "and whoever steps out there goes over, and is safe again (down to %.1f m, then at %s)" % [low, at.snapped(Vector3.ONE * 0.1)])
	w.player.set_physics_process(false)


# --- How they get up ------------------------------------------------------------------------------------------

func _ways() -> void:
	to(0, 0.5)
	var good := 0
	var bad: Array = []
	var lost: Array = []
	for n in 24:
		var side := n % 2
		var ways := {"leg": walk.by_leg(side, 1.0 if n % 4 < 2 else -1.0), "ladder": walk.by_ladder(), "rope": walk.by_rope(side, -20.0 + n * 1.7, 18.0, 40.0), "leap": walk.by_leap(side, -20.0 + n * 1.7, 5.0, n % 3 == 0), "edge": walk.by_edge(TAU * n / 24.0)}
		for name: String in ways:
			var line: Dictionary = ways[name]
			var from := walk.line_at(line, 0.0)
			var end := walk.line_at(line, 1.0)
			var ground := w.ground_at(end)
			if (absf(from.x) > 36.0 or RodamonLand.void_at(from) or from.y < w.ground_at(from) - 6.0 or from.y > RodamonLand.TOP) and not RodamonLand.void_at(end) and absf(end.y - ground) < 0.4 and w.grid.is_free(w.grid.nearest_free(w.grid.to_cell(end))) and w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(end))).distance_to(end * Vector3(1, 0, 1)) < 2.6:
				good += 1
			else:
				bad.append("%s %s" % [name, end.snapped(Vector3.ONE * 0.1)])
			# And from there on: to every gate, by ground a body fits on, never on the wrong side of the ledge's rail.
			if w.fort.inside(end):
				continue
			for g in 3:
				var gate := RodamonLand.GATES[g] + RodamonLand.OUTS[g] * 2.6
				var route := w.grid.path(end, gate)
				if route.is_empty() or Vector2(route[-1].x - gate.x, route[-1].z - gate.z).length() > 2.0 or Array(route).any(func(p: Vector3) -> bool: return RodamonLand.past_rail(p)):
					lost.append("%s %s to the %s" % [name, end.snapped(Vector3.ONE * 0.1), RodamonLand.NAMES[g]])
	check(bad.is_empty(), "every way up begins off its back and ends on ground one can walk (%d)%s" % [good, "" if bad.is_empty() else ": " + ", ".join(bad.slice(0, 5))])
	check(lost.is_empty(), "and from where it ends they can walk to every gate%s" % ("" if lost.is_empty() else ": %d cannot, %s" % [lost.size(), ", ".join(lost.slice(0, 4))]))
	var z: Zombie = walk._bring("drover", walk.by_ladder(), 0)
	z.set_physics_process(false)
	var mind := z.mesenlla_mind as RodamonMind
	check(mind.held() and z.control_immune() and not z.draggable(), "on its way up it cannot be stunned or dragged off")
	for n in 80:
		mind.tick(z, w.player, Vector3.ZERO, 9.0, 0.1)
	check(mind.phase == "" and not z.control_immune() and absf(z.position.y - RodamonLand.FLOOR) < 0.2 and z.position.z > 36.0, "the ladder brings a Drover to the tail")
	clear()


# --- The forks ----------------------------------------------------------------------------------------------------

func _forks() -> void:
	to(0, 0.3)
	check(not walk.voting() and walk.clock_words().begins_with("First light: "), "early in the Pine Sea there is nothing to choose, and the clock tells the way to go")
	for which in 2:
		to(0, 0.9)
		two.stand(w, Vector3(3.4 * (which * 2 - 1), RodamonLand.TOP, -28.0))
		check(walk.voting() and RodamonWalk.stage_side(w.player.global_position) == which, "near a fork, the prow's stage is where one chooses")
		w.player.dead = false
		for n in 400:
			walk.direct(0.05)
			walk.road.gone += RodamonBeast.speed() * 0.05
			if walk.road.picks[0] >= 0:
				break
		check(walk.road.picks[0] == which and walk.road.kind_of(1) == ["gorge", "salt"][which], "standing on the %s turns it to %s" % [["left", "right"][which], ["the Gorge", "the Salt Road"][which]])
	var before := w.pickups.size()
	to(1, 0.0, 1, -1)
	walk.stretch = 0
	walk.direct(0.05)
	walk.road.gone += RodamonRoad.LONG * 0.5
	walk.direct(0.05)
	check(walk.stretch == 1 and walk.kind() == "salt" and w.pickups.size() - before == RodamonWalk.STORES, "a long road brings supplies aboard (%d)" % (w.pickups.size() - before))
	before = w.pickups.size()
	to(1, 0.0, 0, -1)
	walk.stretch = 0
	walk.direct(0.05)
	walk.road.gone += RodamonRoad.LONG * 0.5
	walk.direct(0.05)
	check(walk.kind() == "gorge" and w.pickups.size() == before, "and a short one does not")
	for k in 2:
		var long := 0.0
		to(1, 0.0, k, k)
		for i in 4:
			long = walk.road.begins()[4] * RodamonRoad.LONG / RodamonBeast.speed()
		check(long > 400.0 and long < 580.0, "the %s roads take %d s to first light" % [["short", "long"][k], int(long)])
	clear()


# --- Its legs ---------------------------------------------------------------------------------------------------------

func _climber(side: int) -> Zombie:
	var z: Zombie = walk._bring("hookclimber", walk.by_leg(side, 1.0), 1 + side)
	z.set_physics_process(false)
	return z


func _legs() -> void:
	to(0, 0.4)
	two.stand(w, Vector3(0, 0, 9))
	walk.legs = Vector2(100, 100)
	walk._send_in = 9999.0
	var z := _climber(0)
	var mind := z.mesenlla_mind as RodamonMind
	var step := func(d: float) -> void: mind.tick(z, w.player, Vector3.ZERO, 30.0, d)
	pass_time(5.0, step)
	var high := z.position.y
	var had := walk.legs.x
	pass_time(4.0, step)
	check(mind.on_leg() == 0 and high < RodamonLand.LOW and absf(z.position.y - high) < 1.0 and absf((had - walk.legs.x) - RodamonWalk.HACK * 4.0) < 1.2 and walk.legs.y == 100.0, "a Hookclimber stops below the gallery and hacks that side only (%.1f in 4 s)" % (had - walk.legs.x))
	check(walk.aboard_legs(0) == 1 and walk.aboard_legs(1) == 0, "and is counted on that side")
	# The gong.
	two.stand(w, RodamonLand.GONG + Vector3(0.6, 0, 1.2))
	check(walk.button(w.player)[0] == "beast_gong" and walk.button_ready(w.player), "beside the gong there is a button for it")
	walk.press(w.player)
	check(walk.gong > RodamonWalk.GONG - 1.0 and not walk.button_ready(w.player) and walk.button_wait(w.player).y == RodamonWalk.GONG, "struck, it has to rest %d s" % int(RodamonWalk.GONG))
	walk._stamp_lands(1)
	check(z.is_alive(), "a stamp on the other side leaves it there")
	walk._stamp_lands(0)
	check(not z.is_alive(), "and one on its own throws it off")
	clear()
	# Down on its knees.
	walk.legs = Vector2(100, 0.4)
	z = _climber(1)
	mind = z.mesenlla_mind as RodamonMind
	pass_time(6.0, func(d: float) -> void: mind.tick(z, w.player, Vector3.ZERO, 30.0, d))
	check(walk.kneel > 0.0 and walk.kneeling == 1 and walk.legs.y >= RodamonWalk.RISES - 3.0 and not walk.walking(), "a side with none left brings it to its knees")
	var gone := walk.road.gone
	pass_time(5.0)
	check(walk.road.gone - gone < 12.0 and walk.beast.down > 0.9, "and it goes nowhere meanwhile")
	pass_time(RodamonWalk.KNEEL)
	check(walk.walking() and walk.beast.down < 0.9, "after %d s it gets up again" % int(RodamonWalk.KNEEL))
	clear()
	# Fodder.
	walk.legs = Vector2(20, 30)
	two.stand(w, RodamonLand.STACKS[0] + Vector3(-2.6, 0, -1.0))
	check(walk.button(w.player) == ["fodder", "Take a bale"], "by the stacks one takes a bale")
	walk.press(w.player)
	check(w.player.net_id() in walk.carriers and walk.button(w.player) == [], "one, and no more")
	two.stand(w, RodamonLand.TROUGH + Vector3(0, 0, 1.6))
	check(walk.button(w.player) == ["fodder", "Feed it"], "and gives it at the trough")
	walk.press(w.player)
	check(walk.carriers.is_empty() and walk.legs == Vector2(20 + RodamonWalk.FEED, 30 + RodamonWalk.FEED), "which mends both sides by %d" % int(RodamonWalk.FEED))
	# The Carriers.
	var was := w.aid_level
	w.aid_level = 4
	check(w.aided(IslandAid.CARRIERS, 4) and walk.gong_time() == IslandAid.GONG_READY and walk.feeds() == IslandAid.BALE and walk.kneels() == IslandAid.KNEELS, "the Carriers better the gong, the fodder and its getting up")
	w.aid_level = was
	walk.legs = Vector2(100, 100)


# --- The wagons of the Salt Road ------------------------------------------------------------------------------------------

func _wagons() -> void:
	clear()
	to(1, 0.3, 1, -1)
	two.stand(w, Vector3(0, 0, 9))
	walk._wagon_in = 0.0
	walk._send_in = 9999.0
	pass_time(0.2)
	check(walk.wagons.size() == 1, "on the Salt Road a wagon comes alongside")
	var berth: int = walk.wagons.keys()[0]
	walk._wagon_in = 9999.0
	pass_time(RodamonWagon.HAUL + 3.0)
	var wagon: RodamonWagon = walk._wagon(berth)
	check(wagon != null and wagon.come >= 1.0 and wagon.boarding() and w.count_living() >= 1, "lets its bridge down, and its crew comes over it")
	var end := wagon.bridge_end()
	check(not RodamonLand.void_at(end) and absf(w.ground_at(end) - end.y) < 0.2, "on to the ledge")
	two.stand(w, end + Vector3(-1.4 * signf(end.x), 0, 0))
	pass_time(RodamonWalk.SHOVE + 0.4)
	check(not walk.wagons.has(berth), "whoever stands by the bridge for %.1f s throws it off" % RodamonWalk.SHOVE)
	clear()


# --- The Storm Steppe --------------------------------------------------------------------------------------------------------

func _storm() -> void:
	to(3, 0.3, 1, 1)
	two.stand(w, Vector3(0, 0, 9))
	walk.legs = Vector2(100, 100)
	walk.gong = 0.0
	walk._send_in = 9999.0
	walk._bolt_in = 9999.0
	walk._herd_in = 0.0
	pass_time(0.2)
	var side := int(walk.herd.x)
	check(side >= 0 and walk.herd.y > RodamonWalk.HERD_WARN - 0.5, "on the steppe a herd comes at one side, and it is said %d s before" % int(RodamonWalk.HERD_WARN))
	walk._stamp_lands(side)
	check(walk.herd.x < 0.0 and walk.legs == Vector2(100, 100), "a stamp there turns it")
	walk._herd_in = 0.0
	pass_time(0.2)
	side = int(walk.herd.x)
	walk._herd_in = 9999.0
	pass_time(RodamonWalk.HERD_WARN + 0.5)
	check(absf(walk.legs[side] - (100.0 - RodamonWalk.HERD_HURT)) < 0.1 and walk.legs[1 - side] == 100.0, "and one nobody turns takes %d of that side's strength" % int(RodamonWalk.HERD_HURT))
	walk._bolt_lands(Vector3(-21.5, RodamonLand.FLOOR, -8), true)
	check(w.count_type("thunder_bull") == 1, "what lightning leaves gets up as a bull")
	clear()


func _mourning() -> void:
	to(3, 0.6, 1, 0)
	walk._mourned = false
	walk._send_in = 9999.0
	pass_time(6.0)
	check(walk._mourned and walk.kneeling == 2 and walk.kneel > 0.0, "in the Boneyard it kneels by its own dead")
	walk.kneel = 0.0
	pass_time(4.0)
	clear()


# --- The Drover's Crook --------------------------------------------------------------------------------------------------------

func _crook() -> void:
	to(0, 0.4)
	var p := w.player
	var ledge := Vector3(-21.6, 0, 6)
	two.stand(w, ledge)
	p.yaw = 0.0
	var z: Zombie = two.foe(w, "drover", ledge + Vector3(0, 0, -2.4))
	var over := ledge + Vector3(0, 0, 6)
	z.toss_to(over)
	z.set_physics_process(true)
	await t.frames(36)
	z.set_physics_process(false)
	check(z.is_alive() and Vector2(z.position.x - over.x, z.position.z - over.z).length() < 1.6, "the Drover's Crook throws an enemy over one's shoulder (%s)" % z.position.snapped(Vector3.ONE * 0.1))
	z.toss_to(Vector3(-41, 0, 6))
	z.set_physics_process(true)
	await t.frames(36)
	z.set_physics_process(false)
	walk._look_over()
	check(not z.is_alive(), "and over the edge, if that is what is behind")
	var king: Zombie = two.foe(w, "ibex_king", ledge + Vector3(0, 0, -5))
	var stood := king.position
	king.toss_to(over)
	king.set_physics_process(true)
	await t.frames(6)
	king.set_physics_process(false)
	check(king.position.distance_to(stood) < 2.0, "a captain stays where it is")
	var found := {}
	for k in 600:
		found[WeaponDefs.pick_random("rodamon")] = true
	check(found.has("drovers_crook") and not found.has("frost_axe"), "it lies about on Rodamón")
	clear()


# --- The Chained One -----------------------------------------------------------------------------------------------------------------

func _last() -> void:
	to(4, 0.0, 1, 1)
	two.stand(w, Vector3(0, 0, 9))
	walk._send_in = 9999.0
	w.fort.heart_hp = 1000.0
	walk.say("stretch", [4])
	check(is_equal_approx(w.fort.heart_hp, 1000.0 + RodamonWalk.LIGHT_MENDS), "the first light mends the Star Splinter")
	walk._send_in = 9999.0
	check(walk.keeps_time() and not walk.over() and walk.clock_words() == "First light", "at first light there is no clock: the night ends when its story does")
	walk.road.gone = (walk.road.begins()[4] + 1.0) * RodamonRoad.LONG
	pass_time(0.3)
	check(walk.other != null and walk.other.rival, "another of its kind comes")
	var deck := w.grid.to_cell(Vector3(60, 0, -5))
	var plank := w.grid.to_cell(Vector3(34.5, 0, RodamonLand.PLANKS[0]))
	check(not w.grid.is_free(plank), "and until it is alongside there is no way across")
	pass_time(RodamonWalk.COMES + 1.0)
	await t.frames(3)
	check(walk.other_at >= 1.0 and w.grid.is_free(plank) and w.grid.is_free(deck) and w.count_type("great_drover") == 1, "alongside, its planks are down and the Great Drover is on his deck")
	var way: PackedVector3Array = w.grid.path(Vector3(21, 0, -16), Vector3(60, 0, -5))
	check(way.size() > 1 and Vector2(way[-1].x - 60.0, way[-1].z + 5.0).length() < 2.0, "one can walk from the ledge to the other deck")
	var master: Zombie = w.zombies.filter(func(q: Zombie) -> bool: return q.type_id == "great_drover")[0]
	master.set_physics_process(false)
	var hp := master.hp
	master.take_damage(100.0, Vector3.FORWARD, 0.0, master.centre())
	var held := hp - master.hp
	for k in 3:
		var at := RodamonLand.CHAINS[k]
		check(not RodamonLand.void_at(at) and w.grid.to_world(w.grid.nearest_free(w.grid.to_cell(at))).distance_to(at * Vector3(1, 0, 1)) < RodamonWalk.CHAIN_REACH - 0.6, "chain %d can be stood beside" % k)
		two.stand(w, at + Vector3(1.5, 0, 0.6))
		pass_time(RodamonWalk.CHAIN + 0.3)
		check(walk.chains[k] >= 1.0, "%d s beside it breaks chain %d" % [int(RodamonWalk.CHAIN), k])
	hp = master.hp
	master.take_damage(100.0, Vector3.FORWARD, 0.0, master.centre())
	check(absf(held - 100.0 * (1.0 - 3.0 * RodamonMind.CHAIN_HOLDS)) < 0.5 and absf(hp - master.hp - 100.0) < 0.5, "each chain whole holds the Great Drover up (%d of 100, then %d)" % [int(held), int(hp - master.hp)])
	check(not walk.freed, "with him standing it is not free yet")
	# What a phone that joined is told.
	var told: Array = bytes_to_var(var_to_bytes(walk.state()))
	master.take_damage(99999.0, Vector3.ZERO, 0.0, master.centre())
	pass_time(0.3)
	check(walk.freed and w.count_living() == 0 and not walk.over(), "he falls, and it is free")
	pass_time(6.0)
	check(walk.over() and walk.first_light() > 0.8, "and the sun comes up on both")
	walk.follow(told)
	check(told.size() == 14 and walk.stretch == 4 and walk.chains.min() >= 1.0, "a phone that joins is told where it is on its road, and how it stands")
