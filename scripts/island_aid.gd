class_name IslandAid
extends Node3D
## The Map Upgrades of the Archipelagos, one for each of its islands (ShopDefs, section "maps"). As with the others,
## there is a level for each player in the match who brings one (ShopDefs.MAP_LEVELS), and each level keeps those
## before it. What a level changes in an island's own rules is asked for there (World.aided); what it adds is here.
##   Fontanova, Keepers of the Altars   1 three springs that mend, at SPRINGS; 2 altars wake longer and are held
##       faster (FontaRites); 3 two archers go to every altar that wakes; 4 an altar held pays a tribute.
##   Thalys, the Harvest Militia        1 the farmhands mend every gate that stands; 2 an archer on each gate;
##       3 a harvest basket by the cornucopia; 4 the cornucopia mends who is near, three archers round it.
##   Selvaria, the Lodge Wardens        1 a lodge's fire catches sooner and mends more (SelvaHunt); 2 two hunters
##       watch the lit lodge; 3 a fire that catches leaves twice as much; 4 nobody is seen for a while after a horn.
##   Campanara, the Founders' Guild     1 bells are rung sooner and bless farther; 2 more muster at a bell rung; 3 the
##       gunships fire oftener; 4 all five bells ring as the battle opens (all of it in CampanaWar).
##   Gelmar, the Harbour Watch          1 the great guns load faster; 2 a musketeer on the wall over each gate; 3 broken
##       ice stays open longer; 4 a longship gets one rope up instead of two (GelmarSiege).
##   Alhora, the Keepers of the Hours   1 the living city lasts longer; 2 deeds are done faster; 3 two musketeers hold
##       the square; 4 the sluices are open from the start (AlhoraNight).
##   Rodamón, the Carriers              1 the gong is ready sooner (RodamonWalk); 2 a musketeer on the wall over each gate;
##       3 a bale mends more; 4 it is back on its feet sooner.
##   Endins, the Lamplighters           1 a dark lamp wakes fewer; 2 one more soldier in the squad; 3 the beam of day
##       lasts longer; 4 sun-stones break sooner (all of it in EndinsWar).
##   Tornada, the Tram Drivers          1 the trams run from the start, and oftener; 2 more soldiers at a standard they come
##       for; 3 a ride mends; 4 the Overture comes in with a boiler out already (all of it in TornadaWar).
## The host (or a phone alone) sends the archers and leaves the supplies; every phone mends its own players.

const KEEPERS := "altar_keepers"
const MILITIA := "harvest_militia"
const WARDENS := "lodge_wardens"
const GUILD := "founders_guild"
const WATCH := "harbour_watch"
const HOURS := "keepers_of_hours"
const CARRIERS := "the_carriers"
const LAMPS := "the_lamplighters"
const TRAMS := "the_tram_drivers"
const BY_MAP := {"fontanova": KEEPERS, "thalys": MILITIA, "selvaria": WARDENS, "campanara": GUILD, "gelmar": WATCH, "alhora": HOURS, "rodamon": CARRIERS, "endins": LAMPS, "tornada": TRAMS}

const SPRINGS := ["The Landing", "Olive Terraces", "Ilyria's Grove"]
const DRY := 1.6 # a spring stands at least this far over the sea
const SPRING_REACH := 4.0
const SPRING_HEAL := 3.0 # a second
const ALTAR_LONGER := 30.0
const ALTAR_FASTER := 2.0
const ALTAR_ARCHERS := 2

const MEND_EVERY := 10.0
const MEND := 40.0
const BASKET_EVERY := 60.0
const HORN_REACH := 8.0
const HORN_HEAL := 3.0
const HORN_ARCHERS := 3

const KINDLE_FASTER := 2.0
const HEARTH_MORE := 2.0 # health a second, over what a lit lodge mends
const LODGE_HUNTERS := 2
const HIDE := 20.0

const GUN_LOADED := 50.0
const ICE_OPEN := 55.0
const CITY_LONGER := 15.0
const DEED_FASTER := 2.0

const GONG_READY := 45.0
const BALE := 60.0
const KNEELS := 16.0

const LAMP_WAKES := 6.0
const BEAM_LASTS := 16.0
const STONE_LESS := 0.25

const TRAM_READY := 12.0
const TRAM_HOLDERS := 2
const TRAM_MENDS := 0.4 # of one's health

const RING_SECONDS := 5.0
const BLESS_FARTHER := 8.0
const MORE_MUSTER := 2
const BROADSIDE := 15.0

const BACK_IN := 40.0 # seconds before an archer struck down is replaced
const COLOUR := Color(1.0, 0.86, 0.5)
const ARCHER := "lodge_hunter"
const MUSKETEER := "armada_musketeer" # on the maps the Navy holds

var world: World
var level := 0
var springs: Array[Vector3] = []
var archers: Array[Dictionary] = [] # {post, perch, out, ally, back_at}
var _water: Array[Node3D] = []
var _announced := false
var _mend_in := MEND_EVERY
var _basket_in := BASKET_EVERY * 0.5
var _basket: Pickup
var _baskets := 0
var _heal_in := 0.0
var _altar := 0
var _claims := 0
var _lodge := -2


static var tried := 0 # a level to play at whatever is owned (for tests)

static func level_for(map: String, mode: int) -> int:
	return maxi(tried, ShopDefs.map_upgrade_level(BY_MAP[map])) if BY_MAP.has(map) and mode != Game.Mode.MENU else 0


func _init(owner_world: World) -> void:
	world = owner_world
	level = world.aid_level
	name = "IslandAid"


func id() -> String:
	return BY_MAP.get(world.map_id, "")


func _deciding() -> bool:
	return not Net.is_client()


func _ready() -> void:
	if world.map_id != "fontanova":
		return
	for place: String in SPRINGS:
		for mark: Dictionary in world.map_marks:
			if mark["name"] == place:
				_dig_spring(_dry_spot(Vector3((mark["at"] as Vector2).x, 0, (mark["at"] as Vector2).y)))


## Open, level ground near a place, the same on every phone.
func _dry_spot(near: Vector3) -> Vector3:
	var inland := atan2(-near.z, -near.x)
	for r: float in [4.0, 7.0, 10.0, 14.0, 19.0, 25.0, 32.0]:
		for k in 12:
			var a := inland + (k + 1) / 2 * TAU / 12.0 * (1.0 if k % 2 == 0 else -1.0)
			var at := near + Vector3(cos(a), 0, sin(a)) * r
			at.y = world.terrain.ground_height(at.x, at.z)
			if at.y < DRY or world.terrain.in_water(at.x, at.z) or not world.grid.is_free(world.grid.to_cell(at)):
				continue
			var level_here := true
			for q in 4:
				var edge := at + Vector3(cos(q * PI * 0.5), 0, sin(q * PI * 0.5)) * 1.6
				if absf(world.terrain.ground_height(edge.x, edge.z) - at.y) > 0.45 or not world.grid.is_free(world.grid.to_cell(edge)):
					level_here = false
			if level_here:
				return at
	near.y = world.terrain.ground_height(near.x, near.z)
	return near


static func spring_mesh() -> Mesh:
	var l := LowPoly.new()
	var stone := Color(0.86, 0.84, 0.78)
	for k in 10: # a broken kerb of old marble round it
		var a := TAU * k / 10.0
		if k == 7:
			continue
		l.box(Vector3(cos(a) * 1.25, 0.16 + 0.05 * (k % 3), sin(a) * 1.25), Vector3(0.34, 0.42 + 0.1 * (k % 3), 0.74), stone.darkened(0.06 * (k % 3)), Vector3(0, -rad_to_deg(a), 3.0 * (k % 2)))
	l.prism(Vector3(0, -0.2, 0), Vector3(0, 0.34, 0), 0.3, 0.24, 8, stone.darkened(0.08))
	l.prism(Vector3(0, 0.34, 0), Vector3(0, 0.5, 0), 0.26, 0.55, 8, stone)
	for s: float in [-1.0, 1.0]: # two dolphins, as Thaleon liked them
		l.prism(Vector3(s * 0.3, 0.5, 0), Vector3(s * 0.42, 0.92, 0), 0.1, 0.08, 5, Color(0.5, 0.66, 0.68))
		l.prism(Vector3(s * 0.42, 0.92, 0), Vector3(s * 0.2, 1.12, 0), 0.08, 0.02, 5, Color(0.5, 0.66, 0.68))
	return l.commit()


func _dig_spring(at: Vector3) -> void:
	springs.append(at)
	var node := Node3D.new()
	node.position = at
	add_child(node)
	var bowl := MeshInstance3D.new()
	bowl.mesh = spring_mesh()
	bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(bowl)
	var w := LowPoly.new()
	var blue := Color(0.45, 0.95, 1.0)
	w.prism(Vector3(0, 0.1, 0), Vector3(0, 0.12, 0), 1.12, 1.12, 12, blue.darkened(0.25))
	w.prism(Vector3(0, 0.5, 0), Vector3(0, 0.52, 0), 0.5, 0.5, 8, blue)
	w.prism(Vector3(0, 0.5, 0), Vector3(0, 1.5, 0), 0.07, 0.03, 5, Color(0.85, 1.0, 1.0))
	for k in 6:
		var a := TAU * k / 6.0
		w.prism(Vector3(0, 1.45, 0), Vector3(cos(a) * 0.4, 0.55, sin(a) * 0.4), 0.03, 0.045, 4, blue.lightened(0.3))
	var water := MeshInstance3D.new()
	water.mesh = w.commit()
	water.material_override = MesenllaBuilder.glow_material()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(water)
	_water.append(water)
	world.add_glow(at + Vector3.UP * 0.8, blue, 1.8, 90.0, true)


func _physics_process(delta: float) -> void:
	for i in _water.size():
		_water[i].scale = Vector3(1.0, 1.0 + 0.06 * sin(world.now * 5.0 + i * 2.0), 1.0)
		_water[i].rotation.y = world.now * 0.7
	_heal_in -= delta
	if _heal_in <= 0.0:
		_heal_in = 0.25
		for p: Player in world.local_players():
			_mend(p, 0.25)
	if not _deciding() or world.director == null or world._dawn_done:
		return
	if not _announced:
		_announced = true
		if world.map_id == "thalys" and level >= 2 or world.map_id in ["gelmar", "rodamon"] and level >= 2:
			_man_the_gates()
		if world.map_id == "alhora" and level >= 3:
			for side: float in [-1.0, 1.0]:
				_post(AlhoraLand.SQUARE + Vector3(side * 6.0, 0, 3.0))
		if world.map_id == "thalys" and level >= 4:
			for k in HORN_ARCHERS:
				var a := TAU * k / HORN_ARCHERS + 0.5
				_post(world.fort.heart_at + Vector3(cos(a), 0, sin(a)) * 5.0)
		world.director.show_banner(banner(), 3.5)
	match world.map_id:
		"fontanova": _keepers()
		"thalys": _militia(delta)
		"selvaria": _wardens()
	_tend()


## Whoever stands by a spring, or by the cornucopia, mends.
func _mend(p: Player, secs: float) -> void:
	if p == null or p.dead:
		return
	var at := p.global_position
	for s in springs:
		if Vector2(at.x - s.x, at.z - s.z).length() < SPRING_REACH and absf(at.y - s.y) < 4.0:
			p.mending_left = maxf(p.mending_left, secs + 0.2)
			p.heal(SPRING_HEAL * secs)
			return
	if world.map_id == "thalys" and level >= 4 and world.fort and world.fort.heart_hp > 0.0:
		var h := world.fort.heart_at
		if Vector2(at.x - h.x, at.z - h.z).length() < HORN_REACH and absf(at.y - h.y) < 5.0:
			p.mending_left = maxf(p.mending_left, secs + 0.2)
			p.heal(HORN_HEAL * secs)


# --- Fontanova --------------------------------------------------------------------------------------------

func _keepers() -> void:
	var rites := world.fonta_rites
	if rites == null:
		return
	if rites.altar_god != 0:
		if rites.altar_god != _altar and level >= 3:
			var at := rites._altar_at(rites.altar_god)
			if at != Vector3.INF:
				for k in ALTAR_ARCHERS:
					var side := Vector3(3.2 * (1.0 if k == 0 else -1.0), 0, 1.0)
					if archers.size() <= k:
						_post(at + side)
					else:
						_move(archers[k], at + side)
		_altar = rites.altar_god
	if rites.claims != _claims:
		_claims = rites.claims
		if level >= 4:
			_tribute(rites._altar_at(_altar))


## What an altar pays whoever held it.
func _tribute(at: Vector3) -> void:
	if at == Vector3.INF:
		return
	for k in 3:
		var spot := at + Vector3(cos(k * TAU / 3.0), 0, sin(k * TAU / 3.0)) * 3.2
		match k:
			0: world.spawn_pickup_at(spot, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
			1: world.spawn_pickup_at(spot, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
			2:
				if world.arms_wanted():
					world.spawn_pickup_at(spot, Pickup.Kind.WEAPON, WeaponDefs.pick_random(world.spawn_map()))
				else:
					world.spawn_pickup_at(spot, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))
	world.sfx_at("cache_drop", at, -2.0)


# --- Thalys -----------------------------------------------------------------------------------------------

func _militia(delta: float) -> void:
	var fort := world.fort
	if fort == null or fort.heart_hp <= 0.0:
		return
	_mend_in -= delta
	if _mend_in <= 0.0:
		_mend_in = MEND_EVERY
		for g: Dictionary in fort.gates:
			if g["closed"] and float(g["hp"]) < Fort.GATE_HP:
				fort.repair(int(g["i"]), MEND)
				world.sfx_at("hammer", g["at"], -9.0)
	if level < 3:
		return
	_basket_in -= delta
	if _basket_in > 0.0:
		return
	_basket_in = BASKET_EVERY
	if _basket != null and is_instance_valid(_basket) and world.pickups.has(_basket):
		return
	var at := fort.heart_at + Vector3(cos(_baskets * 2.1), 0, sin(_baskets * 2.1)) * 6.0
	_basket = world.spawn_pickup_at(at, Pickup.Kind.FOOD if _baskets % 2 == 0 else Pickup.Kind.POWER,
		PowerDefs.pick_weighted(PowerDefs.FOODS) if _baskets % 2 == 0 else PowerDefs.pick_potion(world.spawn_map()))
	_baskets += 1
	world.sfx_at("cache_drop", at, -2.0)


func _man_the_gates() -> void:
	for g: Dictionary in world.fort.gates:
		var out: Vector3 = g["dir"]
		var along := out.cross(Vector3.UP).normalized()
		var top: Vector3 = (g["at"] as Vector3) + Vector3.UP * Fort.WALL_H - out * 0.2
		_post((g["at"] as Vector3) - out * 5.0, world.fort.crenel_near(top, along), out)


# --- Selvaria ---------------------------------------------------------------------------------------------

## Two hunters by the lit lodge, wherever it is now.
func _wardens() -> void:
	var hunt := world.selva_hunt
	if hunt == null or level < 2:
		return
	var s := hunt.lit_lodge()
	var here := int(s.get("lodge", -1))
	if here == _lodge or here < 0:
		return
	_lodge = here
	for k in LODGE_HUNTERS:
		var a := PI * k + 0.6
		var spot := (s["at"] as Vector3) + Vector3(cos(a), 0, sin(a)) * 5.5
		if archers.size() <= k:
			_post(spot)
		else:
			_move(archers[k], spot)


## Selvaria, Level 4: for a while after each horn the whole party is as hard to see as in a thicket.
func hides(horn: int, elapsed: float) -> bool:
	return level >= 4 and horn >= 1 and elapsed - horn * SelvaHunt.HORN_EVERY < HIDE


static func kind_for(map: String) -> String:
	return MUSKETEER if map in ["gelmar", "alhora", "rodamon", "endins", "tornada"] else ARCHER


# --- Who comes to help ------------------------------------------------------------------------------------

func _post(post: Vector3, perch := Vector3.INF, out := Vector3.ZERO) -> void:
	var a := {"post": world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(post))), "perch": perch, "out": out, "ally": null, "back_at": 0.0}
	archers.append(a)
	_send(a)


func _send(a: Dictionary) -> void:
	var perched: bool = a["perch"] != Vector3.INF
	var at: Vector3 = a["perch"] if perched else a["post"]
	var ally := world.spawn_garrison(kind_for(world.map_id), -1, at, at)
	ally.post = at if perched else ally.global_position
	if perched:
		ally.perch = at
		ally.perch_out = a["out"]
		ally.global_position = at
	if ally.kind == ARCHER:
		ally.arm("longbow" if perched else "bow")
	a["ally"] = ally
	world.fx_blast(ally.global_position + Vector3.UP, 1.0, Color(COLOUR, 0.5))


## Off to another place.
func _move(a: Dictionary, post: Vector3) -> void:
	a["post"] = world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(post)))
	var ally: Variant = a["ally"]
	if ally != null and is_instance_valid(ally) and not (ally as Ally).dead:
		(ally as Ally).post = a["post"]


func _tend() -> void:
	for a: Dictionary in archers:
		var ally: Variant = a["ally"]
		if ally != null and is_instance_valid(ally) and not (ally as Ally).dead and (ally as Ally).kind == kind_for(world.map_id):
			continue
		if float(a["back_at"]) <= 0.0:
			a["back_at"] = world.now + BACK_IN
		elif world.now >= float(a["back_at"]):
			a["back_at"] = 0.0
			_send(a)


## What the night says as it opens, by level.
func banner() -> String:
	return str(ShopDefs.ITEMS[id()]["words"][clampi(level, 1, 4) - 1])
