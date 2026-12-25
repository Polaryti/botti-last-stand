class_name EndinsWar
extends AstraWar
## The conquest of Endins (docs/ENDINS.md), on the host or a phone alone; the others follow what it sends. All of it is
## Astravale's war (AstraWar) but for the light:
##   The eyelid   goes round once in InnerSun.ROUND seconds, so that every region has two minutes of day and two of
##                night. Where it is open is worked out from the clock of the match alone (lid_at), so that every phone has
##                it in the same place.
##   The line of the day goes through a region, and takes most of a minute over it: whatever stands in it keeps the hour
##   of its own place (InnerSun.day_at), which is the hour that is seen there. What a region does as one goes by where
##   you are in it (light).
##   By day       a guardian is stone, but for the Lampbearers, and a sun-stone can be broken.
##   By night     a sun-stone is shut, and every guardian still standing gets up.
##   Statues      each region has so many, and what is smashed stays smashed. One nobody is near is only a drawing
##                (EndinsStatues); near you it is a body, that can be struck, and that wakes.
##   They strike  in company only, and only in the dark: the day ends it.
## Nothing is ever shut off from anything else here (ConquestLand.walked).

const SET_OUT := -0.62 # the way the eyelid is open as the match begins, so that each landing has another hour
const WINCH_TIME := 30.0
const WINCH_EVERY := 120.0
const MEND := 0.015 # of one's health, each second in the light, with the Sunflowers
const BEAM_EVERY := 50.0
const BEAM_TIME := 10.0
const BEAM_REACH := 7.5
const BOSS_ROUND := 84.0 # seconds the eyelid takes for a turn while the Lidkeeper is up
const RAISE_NEAR := 17.0 # a statue has a body from here
const RAISE_FAR := 30.0 # and none past here
const MOST_STONE := 9 # statues with a body at once, by day
const LAMPS := 2 # Lampbearers a region sends out as you come to it, by day
const LAMP_AGAIN := 22.0 # seconds before another comes, by day
const WAKE_EVERY := 0.35 # seconds between two that get up
const STAY_FOR := 25.0 # seconds of night left that are better waited out where one is
const INSIDE := 38.0 # from the tower: near enough to wake the Lidkeeper
const GIFTS_HERE := ["You heal %s%% of your health a second in daylight" % "1.5", "You come back here, and supplies land every %d s" % int(QUAY_SUPPLY), "Call a beam of day where you look, every %d s" % int(BEAM_EVERY),
	"Everyone hits %d%% harder" % int(FOUNDRY_MORE * 100.0), "Mist and abilities come back %d%% faster" % int(ORCHARD_FASTER * 100.0),
	"Hold the Eyelid still for %d s, every %d s" % [int(WINCH_TIME), int(WINCH_EVERY)], "Endins is taken"]
## Who gets up, or comes, in each region by night: [kind, how many alone].
const HOSTS := [
	[["sleeper", 4], ["reaper", 4], ["rice_heron", 3]],
	[["sleeper", 4], ["roof_runner", 5], ["rice_heron", 2]],
	[["sleeper", 4], ["rice_heron", 5], ["reaper", 2]],
	[["sleeper", 5], ["reaper", 4], ["roof_runner", 2]],
	[["sleeper", 4], ["roof_runner", 3], ["rice_heron", 4]],
	[["sleeper", 6], ["reaper", 2], ["roof_runner", 3]],
	[["sleeper", 4], ["reaper", 3]],
]

var sun: InnerSun
var statues: EndinsStatues
var stands := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) # of each region's statues, which still stand (bits)
var up := PackedInt32Array([0, 0, 0, 0, 0, 0, 0]) # and which have a body just now
var bodies := {} # Zombie -> its number among the statues
var lid_from := SET_OUT # where the eyelid was open at `lid_since`
var lid_since := 0.0
var lid_held := 0.0 # it does not turn before then
var lid_pace := InnerSun.PACE
var blink_until := 0.0 # it is shut whole until then
var winch_ready := 0.0
var beams: Array = [] # [where, until], of day called down in the dark
var opened := false # for good
var _lamps: Array[Zombie] = []
var _lamp_wait := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0])
var _wake_wait := 0.0
var _look_wait := 0.0
var _hour_was := -1 # what whoever plays here was told of the hour last: 1 day, 0 night, -1 nothing yet
var _hour_in := -1 # and in which region
var _shown := PackedInt32Array([-1, -1, -1, -1, -1, -1, -1])
var _beam_nodes := {}
var _mend := 0.0
var _blinked := false


func _ready() -> void:
	sun = world.inner_sun
	statues = world.endins_statues
	for i in land.count:
		stands[i] = (1 << (statues.by_region[i] as PackedInt32Array).size()) - 1
	super()


func _raise_hazards() -> void:
	pass


func garrison(i: int) -> Array:
	return HOSTS[i] if not light(i) else [["lampbearer", 1]]


func gift(i: int) -> String:
	return str(GIFTS_HERE[i])


# --- The eyelid ------------------------------------------------------------------------------------------------------

## The way it is open at a moment of the match.
func lid_at(t: float) -> float:
	return fposmod(lid_from + lid_pace * maxf(0.0, t - maxf(lid_since, lid_held)), TAU)


## From now on it turns at this pace, once it is let go.
func _set_lid(pace: float, held_until := 0.0) -> void:
	var t := elapsed()
	lid_from = lid_at(t)
	lid_since = t
	lid_pace = pace
	lid_held = held_until
	_changed()


## Whether it is day in a region, for what it does as one: where the player in it nearest its standard is, or at the
## standard while nobody is. (A beam of day is one place's, not a region's.)
func light(i: int) -> bool:
	return i >= 0 and day_there(hour_place(i))


func hour_place(i: int) -> Vector3:
	var at := standard_at(i)
	var best := at
	var least := INF
	for p: Target in world.players:
		if not p.dead and land.region_at(p.global_position) == i:
			var d := p.global_position.distance_squared_to(at)
			if d < least:
				least = d
				best = p.global_position
	return best


## The same for a place, beams aside.
func day_there(at: Vector3) -> bool:
	return opened or elapsed() >= blink_until and InnerSun.day_for(at, lid_at(elapsed())) > 0.5


## Seconds until day comes there, or until it goes: x is above 0 at night, y by day.
func hours(at: Vector3) -> Vector2:
	if opened:
		return Vector2(-1.0, 999.0)
	var when := sun.until(at)
	var wait := maxf(0.0, lid_held - elapsed())
	return Vector2(when.x + wait if when.x >= 0.0 else -1.0, when.y + wait if when.y >= 0.0 else -1.0)


func _turn_lid() -> void:
	if sun == null:
		return
	var t := elapsed()
	var held := t < lid_held or not world.director.running and not world.director.sandbox
	sun.turn_to(lid_at(t), 0.0 if held else lid_pace)
	sun.be(InnerSun.OPEN if opened else InnerSun.SHUT if t < blink_until else InnerSun.HALF)
	var shut := t < blink_until
	if shut != _blinked:
		_blinked = shut
		AstraBeam.hear(world, "eyelid_shut" if shut else "eyelid_turn", EndinsLand.SUN * Vector3(1, 0.4, 1), 8.0)
	sun.beams.clear()
	for b: Array in beams:
		if t < float(b[1]):
			sun.beams.append({"at": b[0], "reach": BEAM_REACH})
	_show_beams(t)


## Whether a place lies in a day of its own.
func beamed(at: Vector3) -> bool:
	return sun != null and sun.beams.any(func(b: Dictionary) -> bool: return Vector2(at.x - (b["at"] as Vector3).x, at.z - (b["at"] as Vector3).z).length() < float(b["reach"]))


## What the Lamplighters do for you here (IslandAid).
func lamp_reach() -> float:
	return IslandAid.LAMP_WAKES if world.aided(IslandAid.LAMPS) else EndinsMind.LAMP_REACH


func beam_time() -> float:
	return IslandAid.BEAM_LASTS if world.aided(IslandAid.LAMPS, 3) else BEAM_TIME


func squad_size() -> int:
	return SQUAD + (1 if world.aided(IslandAid.LAMPS, 2) else 0)


func _set_ward(z: Zombie) -> void:
	if world.aided(IslandAid.LAMPS, 4):
		z.max_hp *= 1.0 - IslandAid.STONE_LESS
		z.hp = z.max_hp


func lamp_near(at: Vector3, reach: float) -> bool:
	for z in _lamps:
		if is_instance_valid(z) and z.is_alive() and z.global_position.distance_to(at) < reach and not beamed(z.global_position):
			return true
	return false


## Whether the day is about to come over a place of the square.
func day_soon(at: Vector3) -> bool:
	return not opened and elapsed() >= blink_until and maxf(sun.day_for(at, lid_at(elapsed())), sun.day_for(at, lid_at(elapsed() + 2.2))) > 0.08


## For the Lidkeeper: where to go so as to stay in the dark, as near as may be to somewhere.
func dark_side(from: Vector3, to: Vector3) -> Vector3:
	var a := atan2(to.x, to.z)
	var dark := lid_at(elapsed() + 1.5) + PI # the middle of the night
	var off := angle_difference(dark, a)
	const HALF := 1.18 # of the round either side of it that is dark enough
	if absf(off) > HALF:
		a = dark + signf(off) * HALF
	# Round the tower, not through it.
	var mine := atan2(from.x, from.z)
	var step := clampf(angle_difference(mine, a), -0.5, 0.5)
	var r := clampf(Vector2(to.x, to.z).length() - 2.5, 20.0, 33.0)
	var at := Vector3(sin(mine + step), 0, cos(mine + step)) * r
	return Vector3(at.x, world.ground_at(at), at.z)


## How long the hour lasts where you are.
func chips(p: Player) -> Array:
	var i := land.region_at(p.global_position)
	if opened or i < 0:
		return []
	if elapsed() < blink_until:
		return [["The Eyelid is shut", "night_here", Color(0.62, 0.7, 1.0)]]
	var at := p.global_position
	return [[_hour(at), "day_here" if world.day_at(at) > 0.5 else "night_here", Color(1.0, 0.84, 0.46) if world.day_at(at) > 0.5 else Color(0.62, 0.7, 1.0)]]


func hour_words(i: int) -> String:
	return "" if opened else _hour(hour_place(i))


func _hour(at: Vector3) -> String:
	var when := hours(at)
	return "Day for %d s more" % ceili(when.y) if when.y >= 0.0 else "Night for %d s more" % ceili(when.x)


# --- The statues -----------------------------------------------------------------------------------------------------

func standing(i: int) -> int:
	var n := 0
	for k in (statues.by_region[i] as PackedInt32Array).size():
		if stands[i] & (1 << k):
			n += 1
	return n


## A body for one of them: asleep where it stands, or getting up.
func _raise(k: int) -> Zombie:
	var s := statues.places[k]
	var i: int = s["region"]
	if not world.spawn_zombie(str(s["kind"]), s["at"]):
		return null
	var z: Zombie = world.zombies.back()
	z.position = s["at"]
	z.rotation.y = s["yaw"]
	z.reset_physics_interpolation()
	bodies[z] = k
	up[i] |= 1 << int(s["n"])
	return z


## One of theirs is broken (EndinsMind.on_death): a statue that stood is gone for good.
func guard_broken(z: Zombie) -> void:
	if not bodies.has(z):
		return
	var s := statues.places[bodies[z]]
	bodies.erase(z)
	var bit := 1 << int(s["n"])
	stands[s["region"]] &= ~bit
	up[s["region"]] &= ~bit


## Turned to stone, or got up, on every phone (Zombie.be_stone).
func turned(z: Zombie, to_stone: bool) -> void:
	if z.model_id == "lidkeeper":
		AstraBeam.hear(world, "lidkeeper_stone" if to_stone else "lidkeeper_voice", z.position, 6.0)
	elif not to_stone:
		world.fx_mist(z.centre(), 0.5)
		AstraBeam.hear(world, "sleeper_wake", z.position, -3.0)
	elif z._visual and z._visual.has_meta("awake"):
		AstraBeam.hear(world, "sleeper_stone", z.position, -5.0)


func _tick_statues(delta: float) -> void:
	for z: Zombie in bodies.keys():
		if not is_instance_valid(z) or not z.is_alive(): # let go, not broken: it is back on its plinth
			var s := statues.places[bodies[z]]
			up[s["region"]] &= ~(1 << int(s["n"]))
			bodies.erase(z)
	_look_wait -= delta
	_wake_wait -= delta
	if _look_wait <= 0.0:
		_look_wait = 0.25
		_lamps.assign(world.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z.type_id == "lampbearer"))
		_give_bodies()


## By day a statue near one of you has a body, to be struck. By night all that stand in the dark of a region somebody is
## in get up, the nearest first.
func _give_bodies() -> void:
	var stone := 0
	for z: Zombie in bodies:
		if z.stone:
			stone += 1
			var near := world.nearest_player(z.position)
			if (near == null or near.global_position.distance_to(z.position) > RAISE_FAR) and z.astra_march < 0:
				z.release()
	var best := -1
	var least := INF
	for i in land.ring:
		if owned[i] or _near(i, 14.0) == 0:
			continue
		for k: int in statues.by_region[i]:
			var bit := 1 << int(statues.places[k]["n"])
			if stands[i] & bit == 0 or up[i] & bit:
				continue
			var at: Vector3 = statues.places[k]["at"]
			var who := world.nearest_player(at)
			var d := who.global_position.distance_to(at) if who else INF
			if d < least and (stirred[i] and not day_there(at) and _wake_wait <= 0.0 and world.count_living() < crowd() or d < RAISE_NEAR and (stone < MOST_STONE or lamp_near(at, lamp_reach()))):
				least = d
				best = k
	if best >= 0:
		_wake_wait = WAKE_EVERY
		_raise(best)


## The line of the day goes over whoever plays here: said as it does, on their own phone, and by what is seen there. Not
## as they walk into another hour's region (the chip says that), nor each time they step over the line and back.
func _tell_hour() -> void:
	var me := world.player
	if phase != Phase.WAR or opened or me == null or me.dead:
		_hour_was = -1
		return
	var i := land.region_at(me.global_position)
	var day := world.day_at(me.global_position)
	if i != _hour_in or i < 0 or i == land.capital or owned[i] or elapsed() < blink_until or beamed(me.global_position):
		_hour_in = i
		_hour_was = -1
		return
	if _hour_was < 0:
		_hour_was = 1 if day > 0.5 else 0
	elif _hour_was == 0 and day > 0.8:
		_hour_was = 1
		world.director.local_banner("[objective]Day[/objective]\nHere they are stone, and the sun-stones are open", 3.2)
	elif _hour_was == 1 and day < 0.2:
		_hour_was = 0
		world.director.local_banner("[danger]Night[/danger]\nWhatever still stands here is getting up", 3.2)


# --- The regions -----------------------------------------------------------------------------------------------------

func _stir(i: int) -> void:
	stirred[i] = true
	_wave[i] = 9.0
	_quiet[i] = 0.0
	_lamp_wait[i] = LAMP_AGAIN
	for k in (LAMPS + (world.players.size() - 1)) if light(i) else 1:
		_send("lampbearer", i)


func _tick_regions(delta: float) -> void:
	for i in land.ring:
		_lamp_wait[i] -= delta
	super(delta)


## By night they come from all over the region; by day only a lamp comes, and not often.
func _arrive(i: int, many: int) -> void:
	if light(i):
		if _lamp_wait[i] <= 0.0 and _lamps_in(i) < 1 + world.players.size() / 2:
			_lamp_wait[i] = LAMP_AGAIN
			_send("lampbearer", i)
		return
	super(i, many)


func _lamps_in(i: int) -> int:
	var n := 0
	for z in _lamps:
		if is_instance_valid(z) and z.is_alive() and land.region_at(z.position) == i:
			n += 1
	return n


## They come for a standard going up: by day the lamps, straight at it, and whatever stands about it wakes.
func _push(i: int) -> void:
	if not light(i):
		super(i)
		return
	for k in 1 + (world.players.size() - 1) / 2:
		var z := _send("lampbearer", i)
		if z:
			z._set_goal(standard_at(i))
	world.sfx_at("war_horn", standard_at(i), 3.0)


func _send_champion(i: int) -> void:
	if light(i):
		for k in 2:
			_send("lampbearer", i)
		world.director.show_banner("[danger]Two Lampbearers come[/danger]\nWhatever stands near them wakes: break them first", 4.0)
	elif _send("millstone", i):
		world.director.show_banner("[danger]A Millstone gets up[/danger]\nStep off the line it draws", 4.0)


func take(i: int) -> void:
	super(i)
	for z: Zombie in bodies.keys(): # its statues are yours to walk among
		if is_instance_valid(z) and z.is_alive() and int(statues.places[bodies[z]]["region"]) == i:
			z.release()


## All of it can be walked: no bridge opens anything, and nobody is ever cut off.
func apart(_from: Vector3, _to: Vector3) -> bool:
	return false


func waypoint(_from: Vector3, to: Vector3) -> Vector3:
	return to


## Where to go next: as in Astravale, but the nearest sun-stone that is open, or soon will be; and a region with none is only
## worth it for its standard. (The map's arrow, and the bots.)
func next_step(from: Vector3) -> Vector3:
	var here := land.region_at(from)
	if here >= 0 and here != land.capital and not owned[here]:
		if wards_left(here) == 0:
			return standard_at(here)
		var next := Vector3.INF
		var cost_of := INF
		for k in 3:
			if broken[here] & (1 << k) == 0:
				var stone := ward_at(here, k)
				var wait := maxf(0.0, hours(stone).x)
				if wait < STAY_FOR and stone.distance_to(from) + wait * 5.0 < cost_of:
					cost_of = stone.distance_to(from) + wait * 5.0
					next = stone
		if next != Vector3.INF:
			return next
	if open():
		return standard_at(land.capital)
	var best := Vector3.INF
	var least := INF
	for i in land.ring:
		if owned[i]:
			continue
		var at := standard_at(i)
		var cost := at.distance_to(from) - (3 - wards_left(i)) * 45.0 # what is begun comes first
		if wards_left(i) > 0: # is there day enough left by the time one is there, or soon after?
			var when := hours(at)
			var there := cost / 5.0
			cost += maxf(0.0, when.x - there) * 5.0 if when.x >= 0.0 else 0.0 if when.y > there + 25.0 else 500.0
		if cost < least:
			least = cost
			best = at
	return best


# --- They strike back ------------------------------------------------------------------------------------------------

## In the dark, and with some of it left.
func _strike_choices() -> Array[int]:
	return super().filter(func(i: int) -> bool:
		var when := hours(standard_at(i))
		return when.x > strike_warning() + 35.0 or when.y >= 0.0 and when.y < strike_warning())


func _striker(k: int) -> String:
	return ["sleeper", "sleeper", "reaper", "roof_runner", "sleeper", "rice_heron", "lampbearer"][k % 7]


func _strike_champion(i: int) -> int:
	if owned_count() >= 4 and _strikes % 2 == 0 and world.count_type("millstone") == 0 and _send("millstone", i, i):
		world.director.show_banner("[danger]A Millstone comes with them[/danger]\nStep off the line it draws", 3.5)
		return 1
	return 0


# --- What the regions give -------------------------------------------------------------------------------------------

func _tick_gifts(delta: float) -> void:
	super(delta)
	if has("mends"):
		_mend += delta
		if _mend >= 0.5:
			for p: Player in world.local_players():
				if not p.dead and p.hp < p.max_hp() and world.day_at(p.global_position) > 0.5:
					p.hp = minf(p.max_hp(), p.hp + p.max_hp() * MEND * _mend)
			_mend = 0.0


func guns_button() -> Array:
	return ["day_beam", "Beam of day"]


func guns_every() -> float:
	return BEAM_EVERY


## A beam of day, turned down on a place from the mirrors of the rice fields: whoever stands in it is stone.
func show_broadside(points: PackedVector3Array) -> void:
	if points.is_empty():
		return
	beams = beams.filter(func(b: Array) -> bool: return elapsed() < float(b[1]))
	beams.append([points[0], elapsed() + beam_time()])
	AstraBeam.hear(world, "day_beam", points[0], 6.0)
	world.fx_ring(points[0] + Vector3.UP * 0.2, BEAM_REACH, Color(1.0, 0.86, 0.5))
	_turn_lid()


func _show_beams(t: float) -> void:
	for b: Array in beams:
		var key: float = b[1]
		if not _beam_nodes.has(key) and t < key:
			var node := MeshInstance3D.new()
			var tube := CylinderMesh.new()
			tube.top_radius = 2.2
			tube.bottom_radius = BEAM_REACH
			tube.height = 90.0
			tube.radial_segments = 24
			tube.rings = 4
			tube.cap_top = false
			tube.cap_bottom = false
			node.mesh = tube
			node.position = (b[0] as Vector3) + Vector3.UP * 45.0
			var look := ShaderMaterial.new()
			look.shader = load("res://assets/shaders/day_beam.gdshader")
			node.material_override = look
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(node)
			var pool := MeshInstance3D.new()
			var floor_ := PlaneMesh.new()
			floor_.size = Vector2.ONE * BEAM_REACH * 2.0
			pool.mesh = floor_
			pool.position = Vector3(0, -44.85, 0)
			var lit := ShaderMaterial.new()
			lit.shader = load("res://assets/shaders/day_pool.gdshader")
			pool.material_override = lit
			pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.add_child(pool)
			_beam_nodes[key] = node
	for key: float in _beam_nodes.keys():
		var node: MeshInstance3D = _beam_nodes[key]
		var shown := clampf((key - t) / 0.8, 0.0, 1.0) * clampf((beam_time() - (key - t)) / 0.35, 0.0, 1.0)
		(node.material_override as ShaderMaterial).set_shader_parameter("shown", shown)
		((node.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("shown", shown)
		if t >= key:
			node.queue_free()
			_beam_nodes.erase(key)


## The winch, for whoever has it: the eyelid stops where it is.
func button(p: Player) -> Array:
	return ["region_winch", "Hold the Eyelid"] if has("winch") and phase == Phase.WAR and not p.dead and not opened else []


func button_ready(_p: Player) -> bool:
	return elapsed() >= winch_ready


func button_wait(_p: Player) -> Vector2:
	return Vector2(maxf(0.0, winch_ready - elapsed()), WINCH_EVERY)


func press(p: Player) -> void:
	if button(p).is_empty() or not button_ready(p):
		return
	if Net.is_client():
		Net.astra_winch()
	else:
		winch()


func winch() -> void:
	if not has("winch") or elapsed() < winch_ready or phase != Phase.WAR or opened:
		return
	winch_ready = elapsed() + WINCH_EVERY
	_set_lid(lid_pace, elapsed() + WINCH_TIME)
	world.director.show_banner("[objective]The Eyelid stands still[/objective]\nDay stays day, and night stays night, for %d s" % int(WINCH_TIME), 3.5)


# --- The Lidkeeper ---------------------------------------------------------------------------------------------------

func _tick_orrery(_delta: float) -> void:
	if phase != Phase.WAR or not open():
		return
	if boss == null and not _boss_called:
		var inside: Target = null
		for p: Target in world.players:
			if not p.dead and Vector2(p.global_position.x, p.global_position.z).length() < INSIDE and p.global_position.y < 14.0:
				inside = p
		if inside:
			_boss_called = true
			_set_lid(TAU / BOSS_ROUND)
			var a := lid_at(elapsed()) + PI # out of the middle of the dark
			var at := Vector3(sin(a), 0, cos(a)) * 25.0
			at.y = world.ground_at(at)
			world.sfx_at("lidkeeper_voice", at + Vector3.UP * 6.0, 10.0)
			if world.spawn_zombie("lidkeeper", at):
				boss = world.zombies.back()
				boss.position = at
				world.fx_dust(at, 5.0)
				world.director.show_banner("[danger]The Lidkeeper[/danger]\nIn the light nothing hurts it. Fight it in the dark", 5.0)
		return
	if boss != null and (not is_instance_valid(boss) or not boss.is_alive() or boss.type_id != "lidkeeper"):
		boss = null
		if not owned[land.capital]:
			win()


func boss_act(act: int, z: Zombie) -> void:
	match act:
		1: world.director.show_banner("[danger]It calls the square awake[/danger]\nWhat stands in the dark gets up", 4.5)
		2: world.director.show_banner("[danger]It shuts the Eyelid[/danger]\nWatch for its eye, and leave the line it draws", 4.5)
	if z:
		world.fx_ring(z.position + Vector3.UP * 0.3, 12.0, Color(1.0, 0.7, 0.3))


## The statues of the square get up, those in the dark, as many as it calls.
func wake_square(many: int) -> void:
	var i := land.capital
	for k: int in statues.by_region[i]:
		var bit := 1 << int(statues.places[k]["n"])
		if many <= 0:
			return
		if stands[i] & bit == 0 or up[i] & bit or world.day_at(statues.places[k]["at"]) > 0.4:
			continue
		if _raise(k):
			many -= 1
	for k in many: # and when none are left, others come down from the terraces
		_send("sleeper" if k % 2 == 0 else "reaper", i)


## The eyelid shuts whole.
func blink(seconds: float) -> void:
	blink_until = elapsed() + seconds
	_changed()
	_turn_lid()


func _won_words() -> String:
	return "[objective]Endins is taken[/objective]\nThe Eyelid is open for good"


func win() -> void:
	if phase == Phase.WON:
		return
	opened = true
	blink_until = 0.0
	super()
	_turn_lid()


func dawn() -> void:
	AstraBeam.hear(world, "endins_won", world._player_camera_position(), 0.0)


# --- The ships -------------------------------------------------------------------------------------------------------

## The flagship comes out of the ceiling, down in a ring past the sun, and in over the region chosen; then up and away the
## way it came.
func flagship_at(t: float) -> Transform3D:
	var tour := func(s: float) -> Vector3:
		var k := clampf(s / 30.0, 0.0, 1.0)
		var a := -1.1 + s * 0.085
		var r := lerpf(60.0, 118.0, smoothstep(0.0, 0.5, k))
		return Vector3(cos(a) * r, lerpf(236.0, 66.0, smoothstep(0.0, 0.8, k)) + sin(s * 0.4) * 1.5, sin(a) * r)
	var at: Vector3 = tour.call(minf(t, 90.0))
	var ahead: Vector3 = tour.call(minf(t, 90.0) + 1.0)
	if chosen >= 0:
		var o := land.outward(chosen)
		var g := land.regions[chosen]
		var over := Vector3(g.x + o.x * 4.0, g.w + DECK_HIGH, g.y + o.y * 4.0)
		var tail := over - Vector3(o.y, 0, -o.x) * 30.0 + Vector3.UP * 6.0
		var path := func(s: float) -> Vector3:
			var k := smoothstep(0.0, 1.0, (s - chosen_at) / TURN_IN)
			var here: Vector3 = tour.call(chosen_at + (s - chosen_at) * (1.0 - k * 0.5))
			return here.lerp(tail, k).lerp(over, k)
		at = path.call(t)
		ahead = path.call(t + 1.0)
		if ahead.distance_to(at) < 0.4:
			ahead = at + Vector3(o.y, 0, -o.x)
	if _left_at >= 0.0:
		var orbit := CampanaWar.orbit(t, Vector3(0, 150, 0), 150.0, 150.0, 0.028, 0.4)
		var orbit2 := CampanaWar.orbit(t + 1.0, Vector3(0, 150, 0), 150.0, 150.0, 0.028, 0.4)
		at = at.lerp(orbit.origin, smoothstep(0.0, 1.0, (t - _left_at) / 34.0))
		ahead = ahead.lerp(orbit2.origin, smoothstep(0.0, 1.0, (t + 1.0 - _left_at) / 34.0))
	var way := ahead - at
	way.y *= 0.5
	return Transform3D(Basis.looking_at(-(way.normalized() if way.length() > 0.01 else Vector3.FORWARD), Vector3.UP), at)


func gunship_at(t: float) -> Transform3D:
	return CampanaWar.orbit(t, Vector3(0, 104, 0), 138.0, 128.0, 0.03, 1.2)


# --- Every step, and what is sent --------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	super(delta)
	_turn_lid()
	if deciding() and (world.director.running or world.director.sandbox) and phase == Phase.WAR:
		_tick_statues(delta)
	_tell_hour()
	_show_statues()


func _show_statues() -> void:
	for i in land.count:
		var drawn := stands[i] & ~up[i]
		if owned[i]: # taken, they stay as they are: nobody will wake them
			drawn = stands[i]
		if drawn == _shown[i]:
			continue
		_shown[i] = drawn
		for k: int in statues.by_region[i]:
			statues.show_up(k, drawn & (1 << int(statues.places[k]["n"])) != 0)


func state() -> Array:
	return super() + [stands, up, lid_from, lid_since, lid_held, lid_pace, blink_until, opened, winch_ready]


func follow(s: Array) -> void:
	if s.size() != 22:
		return
	super(s.slice(0, 13))
	if s[13] is PackedInt32Array and (s[13] as PackedInt32Array).size() == land.count:
		stands = s[13]
	if s[14] is PackedInt32Array and (s[14] as PackedInt32Array).size() == land.count:
		up = s[14]
	lid_from = float(s[15])
	lid_since = float(s[16])
	lid_held = float(s[17])
	lid_pace = clampf(float(s[18]), -1.0, 1.0)
	blink_until = float(s[19])
	opened = bool(s[20])
	winch_ready = float(s[21])
