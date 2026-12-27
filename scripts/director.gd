class_name Director
extends Node
## Runs the night: roaming population, Beast howls, supplies, and dawn.

const BASTION_CROWD := 1.4 # how many more come up the lanes of Mist Bastion than roam other maps
const FIRST_BEAST := 170.0
const BEAST_EVERY := 85.0
const MAX_BEASTS := 2
const FAMILIAR_EVERY := 30.0
const FIRST_HERO := 210.0
const HERO_EVERY := 70.0
const FIRST_CROWS := 120.0
const CROWS_EVERY := 55.0
const FIRST_GARGOYLE := 240.0
const GARGOYLE_EVERY := 70.0
const FIRST_HARRIER := 150.0
const HARRIER_EVERY := 60.0
const MAX_HARRIERS := 3
const FIRST_AMBUSH := 90.0
const AMBUSH_EVERY := 35.0
const DAWN_GLOW := 180.0 # seconds before dawn when the sky starts to change
## What each land sounds like when the dead sense the dawn. The Village and the Fort keep the wolf.
const DAWN_SOUNDS := {"mists": "dawn_mists", "mesenlla": "dawn_valleys", "bastion": "dawn_bastion", "vael": "dawn_vael", "fontanova": "dawn_fontanova", "thalys": "dawn_fontanova", "selvaria": "dawn_selvaria", "campanara": "dawn_campanara", "gelmar": "dawn_gelmar", "alhora": "dawn_alhora", "rodamon": "dawn_rodamon"}
const LAST_STAND := 480.0 # the undead sense the dawn, and know where you are
const LAST_STAND_CALL := 18.0
const LAST_STAND_REACH := 60.0 # metres from which they come then
const FAR_AWAY := 92.0
const CAMPANA_CROWD := 1.5 # Campanara's crowd, of the usual budget
const WOOD_EVERY := 4.0 # Defend the Fort: seconds between new pieces of wood, while short of World.wood_target()
const FIRST_RIDER := 300.0
const RIDER_EVERY := 75.0
const MAX_RIDERS := 2
## Beyond the Mists: eagles circle in from the peaks, wyverns come down late, and the Woodland
## Cavalry ride through the valley.
const FIRST_WYVERN := 300.0
const WYVERN_EVERY := 95.0
const MAX_WYVERNS := 1
# Port Vael (_tick_vael)
const HOUND_PACK_EVERY := 80.0
const MAX_HOUNDS := 6
const JELLIES_EVERY := 30.0 # while the tide is high
const JELLIES_AT_ONCE := 2
const MAX_JELLIES := 6
const MAX_ANGLERS := 3
# Port Vael, the drowned court (_tick_court): Sirens at the water's edge and Press Gangs through the
# night, and three who come once each, at their hour: the Harbourmaster up the quay stairs, the
# Kraken's four arms out of the flooded flats at the high tide after it, the Lighthouse Keeper down the
# East Mole. The Hollow Sovereign rises from the flats around 8:30 (_tick_mist_boss), and the night
# ends only when he falls (in Teams too, where his crown is a prize for either side). In All vs All
# there is no court: the Sunken Crown washes up at the Drowned Bell instead.
const SIREN_EVERY := 60.0
const MAX_SIRENS := 2
const PRESS_EVERY := 95.0
const MAX_PRESS := 6
const HARBOURMASTER_AT := 180.0
const KRAKEN_AT := 280.0 # the high tide after 4:30
const KEEPER_AT := 360.0
const QUAY_STAIRS := [Vector3(-30, 0, 10), Vector3(30, 0, 10)] # the foot of each, on the flats
const KEEPER_FROM := Vector3(84, 2.0, 62) # on the East Mole, under the lighthouse
const SOVEREIGN_FROM := Vector3(0, 0, 44) # the middle of the flats
# The end of it all: once the Hollow Sovereign and the Leviathan have both fallen, the harbour goes
# still, and after a little while the Kraken rises in front of the quay, under the Tide King's gaze.
# Dawn will not come until it sinks.
const KRAKEN := "kraken"
const ALQUIMELEA := "alquimelea"
const ALQ_AT := 540.0 # 9:00: the god comes down from its temple (the night there is 12 minutes)
const ALQ_FROM := Vector3(0, 0, -86) # the temple's court on the Acropolis
const KRAKEN_AFTER := 14.0 # seconds of stillness before it rises
const KRAKEN_FROM := Vector3(0, 0, 24)
const KRAKEN_HOLDS_TIDE := 900.0 # it holds the tide in while it lives
const CROWN_AT := 120.0 # All vs All: when the Sunken Crown washes up at the Drowned Bell
const CROWN_SPOT := Vector3(8, 0, 34)
const VAEL_BOSS := "hollow_sovereign"
const MESENLLA_BOSS := "great_revenant_elemental"
const BASTION_BOSS := "war_wyvern"

var world: World
var pressure: NightPressure # how hard the night presses, and that it finds you
var running := false
var elapsed := 0.0
var banner := ""
var banner_time := 0.0
var _spawn_timer := 0.0
var _stock_timer := 0.0
var _wood_timer := 0.0
var _familiar_timer := FAMILIAR_EVERY
var _next_hero := FIRST_HERO
var _next_crows := FIRST_CROWS
var _next_gargoyle := FIRST_GARGOYLE
var _next_harrier := FIRST_HARRIER
var _next_ambush := FIRST_AMBUSH
var _hero_index := 0
var _next_beast := FIRST_BEAST
var _won := false
var _waiting := false # a multiplayer game has not started yet
var _follows_host := false
var _bell_timer := 60.0
var _bell_minute := 0
var sandbox := false
var _last_stand := false
var _call_timer := 0.0
var _far_timer := 4.0
var _next_rider := FIRST_RIDER
var _next_storm := MistStorm.FIRST
var _storm_index := 0
var _storms_last := 0 # island storms raging at the last look, to notice when one ends
var camp: CampSiege # the shelling of the Valleys' camp, on that map
var _cache_due := {} # cache spot index -> when it may be filled again
var _cache_look := 0.0
var _mist_boss_at := 510.0
var _mist_boss_spawned := false
var _coastal_leviathan := false
var _kraken_at := -1.0
var _kraken_risen := false
var _kraken_fallen := false
var _mist_boss_defeated := false
var _next_wyvern := FIRST_WYVERN
var _next_siren := 150.0
var _next_press := 200.0
var _court_came := {} # which of the court has come tonight
var _crown_washed := false


func _init(owner_world: World) -> void:
	world = owner_world
	pressure = NightPressure.new(world)
	_mist_boss_at = randf_range(505.0, 515.0)


## In a multiplayer game this waits for all phones to load. A joined phone only keeps the clock.
func join_game(follow: bool) -> void:
	_follows_host = follow
	_waiting = not follow
	running = follow


## No night and no zombies unless you ask for them: only rows of things to try.
func begin_sandbox() -> void:
	_waiting = false
	running = false
	sandbox = true
	world.set_up_stands()
	for at: Vector3 in world.dummy_spots:
		world.spawn_zombie("dummy", at)


## One shared supply pool, with two extra bundles for each starting archer or dart user.
func _extra_arrow_bundles() -> int:
	const ARROW_CLASSES := ["ranger", "bandit", "plague_doctor"]
	if not Net.active():
		return 2 if world.player.class_id in ARROW_CLASSES else 0
	var extra := 0
	for entry: Dictionary in Net.roster.values():
		if entry["class"] in ARROW_CLASSES:
			extra += 2
	return extra


func begin(with_zombies: bool) -> void:
	_waiting = false
	running = with_zombies
	for i in (10 if world.map_id == "mists" else 6):
		stock(Pickup.Kind.WEAPON)
	for i in (9 if world.map_id == "mists" else 4):
		stock(Pickup.Kind.FOOD)
	for i in (7 if world.map_id == "mists" else 3) + _extra_arrow_bundles():
		stock(Pickup.Kind.ARROWS)
	for i in (4 if world.map_id == "mists" else 2):
		stock(Pickup.Kind.POWER)
	_spawn_familiar()
	if world.fort:
		for i in world.wood_target():
			world.stock_wood()
	if running:
		if world.map_id == "thalys":
			_grow_map_hives()
		_spawn_timer = 0.0
		# Filled by bodies, not by calls: a roamer may bring others (a Thrall its band, a sow her
		# litter), and one that finds no room is tried again.
		var want := target_population()
		for i in want * 2:
			if world.count_living() >= want:
				break
			_spawn_roamer()
		if opening_line() != "" and MapBrief.of(world).is_empty(): # (the card says it: MapBrief)
			show_banner(opening_line(), 4.0)


## What the night asks of you, as it begins: to live until the dawn, or to keep something standing
## until then. Whatever else the night holds (a boss, a barrage) is not given away here.
func opening_line() -> String:
	var opening := "Survive until the dawn"
	if world.astra_war:
		opening = "" # (the captain has the word: AstraWar)
	elif world.last_light:
		opening = "Walk with the Lantern Barge to the Isle of Lamps"
	elif world.map_id == "thalys":
		opening = "Defend the Golden Cornucopia. Stop Pelagros."
	elif world.land:
		opening = world.land.opening_line()
	elif world.map_id == "bastion":
		opening = "Defend the Great Portal until the dawn"
	elif world.fort:
		opening = "Defend the fort until the dawn"
	elif Net.fog_rules():
		opening = "Three lives. Last one standing"
	return opening


## Every boss enters with a card of its own instead of an ordinary banner: its name large in its
## colour, where it comes, what it says as it comes (its "first_words"), and the soundtrack's bells
## (tools/make_boss_bells.py). As it falls it says its "last_words". World.spawn_zombie shows the card
## for any boss, so a boss added later only needs its card here and its words in ZombieDefs.
const BOSS_CARDS := {
	"veil_regent": {"name": "Veil Regent", "line": "wakes on its throne in the Mists", "color": Color(0.78, 0.62, 1.0), "glow": Color(0.36, 0.16, 0.62), "bells": "boss_bells_regent", "strikes": [0.0, 0.7, 1.4, 2.2, 2.6]},
	MESENLLA_BOSS: {"name": "Great Revenant Elemental", "line": "rises at the Ring of Stones", "color": Color(0.45, 0.95, 0.88), "glow": Color(0.15, 0.55, 0.62), "bells": "boss_bells_revenant", "strikes": [0.0, 0.55, 1.1, 1.75]},
	BASTION_BOSS: {"name": "War Wyvern", "line": "comes for the Great Portal", "color": Color(1.0, 0.56, 0.2), "glow": Color(0.72, 0.12, 0.06), "bells": "boss_bells_wyvern", "strikes": [0.0, 0.24, 0.48, 0.8, 1.25]},
	LastLight.LEVIATHAN: {"name": "Leviathan of the Mists", "line": "the drowned harbour belongs to the deep", "color": Color(0.5, 0.95, 0.85), "glow": Color(0.05, 0.3, 0.35), "bells": "boss_bells_leviathan", "strikes": [0.0, 1.1, 2.2, 2.6, 3.0]},
	VAEL_BOSS: {"name": "Hollow Sovereign", "line": "rises from the drowned harbour", "color": Color(0.98, 0.8, 0.36), "glow": Color(0.1, 0.42, 0.4), "bells": "boss_bells_sovereign", "strikes": [0.0, 0.9, 1.8, 2.25, 2.7]},
	FeastMind.ID: {"name": "Pelagros", "line": "the god of food and feasts has come to collect", "color": Color("ffd075"), "glow": Color("b4482e"), "bells": "boss_bells_pelagros", "strikes": [0.0, 0.42, 0.75, 1.18, 1.75, 2.20, 2.85, 3.69]},
	VenaMind.ID: {"name": "Venadora", "line": "the Huntress comes out of the forest", "color": Color(0.78, 1.0, 0.55), "glow": Color(0.25, 0.4, 0.12), "bells": "boss_bells_venadora", "strikes": [0.0, 0.5, 1.0, 1.25, 1.5, 2.4]},
	ALQUIMELEA: {"name": "Al'quimelea", "line": "the god of change comes down from its temple", "color": Color(0.86, 0.6, 1.0), "glow": Color(0.2, 0.5, 0.18), "bells": "boss_bells_alquimelea", "strikes": [0.0, 0.4, 0.8, 1.4, 2.06, 2.6]},
	"astrarch": {"name": "Astrarch", "line": "the order still stands", "color": Color(1.0, 0.88, 0.62), "glow": Color(0.42, 0.22, 0.7), "bells": "boss_bells_astrarch", "strikes": [0.0, 0.9, 1.8, 2.4, 3.0, 3.6]},
	"marshal_karrag": {"name": "Marshal Karrag", "line": "you opened the sky over his house", "color": Color(1.0, 0.66, 0.36), "glow": Color(0.42, 0.08, 0.05), "bells": "boss_bells_karrag", "strikes": [0.0, 0.55, 1.1, 1.65, 2.2, 3.1]},
	"lidkeeper": {"name": "Lidkeeper", "line": "it is long past everyone's bedtime", "color": Color(1.0, 0.78, 0.38), "glow": Color(0.12, 0.16, 0.5), "bells": "boss_bells_lidkeeper", "strikes": [0.0, 0.7, 1.4, 2.1, 2.8, 3.5]},
	"last_queen": {"name": "The Last Queen", "line": "the night she would not let end", "color": Color(1.0, 0.8, 0.46), "glow": Color(0.05, 0.36, 0.52), "bells": "boss_bells_queen", "strikes": [0.0, 0.6, 1.2, 1.8, 2.4, 3.2]},
	KRAKEN: {"name": "The Kraken", "line": "the last of Vael rises from the deep", "color": Color(0.45, 1.0, 0.8), "glow": Color(0.32, 0.06, 0.2), "bells": "boss_bells_kraken", "strikes": [0.0, 0.32, 1.2, 1.86, 2.3, 3.3]},
}
const BOSS_CARD_TIME := 7.0 # long enough to read what it says
var boss_card := "" # the boss whose card shows, while boss_card_time lasts
var boss_card_time := 0.0


func boss_entrance(kind: String) -> void:
	if world and world.campana_war and not kind in CampanaWar.NATIVE:
		return # (another island's: not told on Campanara, see enemy_banner)
	show_boss_card(kind)
	if Net.is_host():
		Net.boss_entrance(kind)


## Shows the card and rings the bells on this phone (each phone rings its own: they carry no position).
func show_boss_card(kind: String) -> void:
	boss_card = kind
	boss_card_time = BOSS_CARD_TIME
	banner_time = 0.0
	if kind == FeastMind.ID:
		Sfx.play_entrance(BOSS_CARDS[kind]["bells"])
	else:
		Sfx.play(str(BOSS_CARDS[kind]["bells"]), 0.0, 1.0, 1.0)


## What an enemy says or does, told on screen, except on Campanara, where the tribes are other islands'
## followers (Mario, 21 Dec: "the minibosses and enemies' messages from other maps shouldn't be
## displayed"). Campanara's own fighters (CampanaWar.NATIVE) are still told.
func enemy_banner(text: String, seconds: float, peer := 0, type_id := "") -> void:
	if world and world.campana_war and not type_id in CampanaWar.NATIVE:
		return
	show_banner(text, seconds, peer)


func show_banner(text: String, seconds: float, peer := 0) -> void:
	if peer == 0 or peer == Net.my_id():
		# Over a boss's card it waits its turn, and then shows for as long as it would have.
		local_banner(text, seconds + boss_card_time)
	if Net.is_host():
		Net.banner(text, seconds, peer)


## The Mists' storms: one gathers a little after the last one ends, and from TWO_FROM on two can
## rage at once, on different islands, the second gathering a while after the first.
func _tick_storms() -> void:
	var raging := world.mist_storms.filter(func(storm: MistStorm) -> bool: return not storm.finale and storm.island >= 0)
	if raging.size() < _storms_last:
		_next_storm = maxf(_next_storm, elapsed + MistStorm.GAP)
	var room := (2 if elapsed >= MistStorm.TWO_FROM else 1) - raging.size()
	if room > 0 and elapsed >= _next_storm:
		var taken := raging.map(func(storm: MistStorm) -> int: return storm.island)
		var free: Array[int] = []
		for n in range(1, 9):
			if n not in taken:
				free.append(n)
		var island: int = 0 if _storm_index == 0 else free.pick_random()
		_storm_index += 1
		if Net.active(): Net.start_mist_storm(island)
		else: MistStorm.create(world, island)
		_next_storm = elapsed + MistStorm.STAGGER
	_storms_last = world.mist_storms.filter(func(storm: MistStorm) -> bool: return not storm.finale and storm.island >= 0).size()


## The ruins' caches: each holds one of the rarer weapons or a potion, and is filled again
## CACHE_REFILL seconds after what it held was taken. Not inside a Mist Storm.
const CACHE_REFILL := 100.0
func _tick_caches() -> void:
	if elapsed < _cache_look:
		return
	_cache_look = elapsed + 2.0
	for i in world.cache_spots.size():
		var at: Vector3 = world.cache_spots[i]
		var held := world.pickups.any(func(p: Pickup) -> bool: return is_instance_valid(p) and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < 2.0)
		if held:
			_cache_due[i] = elapsed + CACHE_REFILL
			continue
		if elapsed < float(_cache_due.get(i, 0.0)) or world.storm_at(at) != null:
			continue
		if world.vael_sites and not world.vael_sites.can_stock(at, false, VaelSites.CACHE_CLEARANCE, true):
			continue
		_cache_due[i] = elapsed + CACHE_REFILL
		if randf() < 0.65:
			var id := WeaponDefs.pick_rare(world.spawn_map())
			world.spawn_pickup_at(at, Pickup.Kind.WEAPON, id, 12 if WeaponDefs.is_ranged(id) else 0)
		else:
			world.spawn_pickup_at(at, Pickup.Kind.POWER, PowerDefs.pick_potion(world.spawn_map()))


## Words for this phone's player alone.
func local_banner(text: String, seconds: float) -> void:
	banner = text
	banner_time = seconds


## How long this match runs. In All vs All the clock counts down to the fog closing, not to dawn.
func match_length() -> float:
	return ClosingFog.TOTAL if Net.fog_rules() else Game.night_length()


func night_left() -> float:
	return maxf(0.0, match_length() - elapsed)


## 0 at night, 1 at dawn.
func dawn_amount() -> float:
	if not running or Net.fog_rules():
		return 0.0
	if world.astra_war:
		return 1.0 if world.astra_war.phase == AstraWar.Phase.WON else 0.0
	if world.last_light:
		# No clock on the Lantern Road: the sky pales a little as the Isle of Lamps comes near.
		return 1.0 if world.last_light.lit else clampf(world.last_light.progress / world.last_light.length, 0.0, 1.0) * 0.3
	if world.land and world.land.keeps_time():
		return world.land.first_light()
	var dawn := clampf(1.0 - night_left() / DAWN_GLOW, 0.0, 1.0)
	if world.land and not world.land.over():
		return minf(dawn, world.land.first_light())
	return minf(dawn, 0.45) if requires_regent() and not _mist_boss_defeated else dawn


## How long until the next one comes. One every GAP seconds was all there ever was, however many players were killing and
## however fast: a strong class, or a company, emptied the map and it never filled again (LL-140). Now the ranks close
## quicker the more of you there are, and twice as quickly while a third of them are missing.
const GAP := 2.5
const THIN := 0.7 # of the crowd there should be
const EASY_START := 25.0 # seconds in which nobody hurries: you are looking for a weapon

func spawn_gap(living: int, budget: int) -> float:
	var gap := GAP * pressure.wait_share() / (1.0 + 0.3 * (world.players.size() - 1))
	gap *= lerpf(1.2, 0.7, pressure.hour())
	if living < budget * THIN and elapsed > EASY_START:
		gap *= 0.5
	return gap


## How many there should be by now (NightPressure.crowd): the map says how big a crowd its night is, for one player, and
## the hour, the difficulty and how many play do the rest. It climbs in a straight line, and gives way to a boss.
func target_population() -> int:
	var cap := float(Game.max_live_zombies())
	if world.map_id == "mists" and not Net.fog_rules():
		cap += 4
	if world.map_id == "bastion":
		cap *= BASTION_CROWD # three lanes to fill: Mist Bastion is fought against far bigger numbers
	if world.land:
		cap *= world.land.crowd()
	if world.campana_war:
		cap *= CAMPANA_CROWD # Campanara is a war: the island full of the tribes, at the bells as well as round you
	if Net.fog_rules():
		cap *= 0.6 # enough to keep you busy, but the others are the danger here
	return pressure.crowd(cap)


## Whoever comes most on this map by now, for a party (NightPressure); "" if nobody may.
func common_roamer() -> String:
	if world.campana_war:
		return world.campana_war.pick_roamer()
	if world.land:
		return world.land.roamer()
	return _pick_roamer()


## The next special visitor of a kind, `every` seconds from now for one player on Normal; and none while a boss is there.
func _next_after(every: float) -> float:
	return elapsed + every * pressure.wait_share()


func stock(kind: int) -> void:
	if kind in [Pickup.Kind.WEAPON, Pickup.Kind.ARROWS] and not world.arms_wanted():
		kind = Pickup.Kind.POWER if randf() < 0.5 else Pickup.Kind.FOOD # (what they can use)
	match kind:
		Pickup.Kind.WEAPON: world.spawn_pickup_random(kind, WeaponDefs.pick_random(world.spawn_map()))
		Pickup.Kind.FOOD: world.spawn_pickup_random(kind, PowerDefs.pick_weighted(PowerDefs.FOODS))
		Pickup.Kind.ARROWS: world.spawn_pickup_random(kind, "arrows")
		Pickup.Kind.POWER: world.spawn_pickup_random(kind, PowerDefs.pick_potion(world.spawn_map()))


func _process(delta: float) -> void:
	banner_time = maxf(0.0, banner_time - delta)
	boss_card_time = maxf(0.0, boss_card_time - delta)
	if sandbox:
		world.tick_stands(delta)
		return
	if _follows_host:
		if running:
			elapsed += delta
		return
	if _waiting or _won or (_everyone_down() and world.astra_war == null): # (the Armada brings you back)
		return
	# The church bell tolls the minutes, and there is a church only in The Village.
	_bell_timer -= delta
	if _bell_timer <= 0.0 and world.map_id == "village":
		_bell_timer = 60.0
		_bell_minute += 1
		world.ring_bell(_bell_minute)
		if Net.is_host():
			Net.bell(_bell_minute)
	_stock_timer -= delta
	if _stock_timer <= 0.0:
		_stock_timer = 6.0 if world.map_id == "mists" else 8.0
		_restock()
	_wood_timer -= delta
	if _wood_timer <= 0.0:
		_wood_timer = WOOD_EVERY
		if world.fort and world.count_pickups(Pickup.Kind.WOOD) < world.wood_target():
			world.stock_wood()
	_familiar_timer -= delta
	if _familiar_timer <= 0.0:
		_familiar_timer = FAMILIAR_EVERY
		_spawn_familiar()
	if not running:
		return
	elapsed += delta
	if world.map_id == "mists" and not Net.fog_rules() and not _mist_boss_spawned:
		_tick_storms()
	if not _follows_host and not sandbox and not world.cache_spots.is_empty():
		_tick_caches()
	if not _follows_host and not sandbox:
		if camp == null and CampSiege.wanted(world):
			camp = CampSiege.new(world)
		if camp:
			camp.tick(elapsed)
	_tick_specials()
	_tick_last_stand(delta)
	pressure.tick(delta)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		var budget := target_population()
		var living := world.count_living()
		_spawn_timer = spawn_gap(living, budget)
		if world.vael_sites and not Net.fog_rules():
			world.vael_sites.maintain_pressure(_pick_roamer(), budget, _spawn_timer)
		elif living < budget:
			for again in 3: # (whoever was picked may have no body left, or nowhere to rise: then somebody else)
				var were := world.zombies.size()
				_spawn_roamer()
				if world.zombies.size() > were or world.land or world.astra_war:
					break
	if world.map_id not in ["thalys", "astravale", "endins", "tornada"] and world.land == null and elapsed >= _next_beast:
		_next_beast = _next_after(BEAST_EVERY)
		if world.count_type("beast") < MAX_BEASTS and not pressure.boss_here() and world.spawn_zombie("beast"):
			_sound("howl", 0.0)
			show_banner("A howl in the dark...", 3.0)
	_far_timer -= delta
	if _far_timer <= 0.0:
		_far_timer = 4.0
		if world.fort == null:
			_clear_far_zombies()
	var dawned := world.astra_war.phase == AstraWar.Phase.WON if world.astra_war else world.last_light.lit if world.last_light else world.land.over() if world.land and world.land.keeps_time() else elapsed >= match_length() and not Net.fog_rules() and (world.land == null or world.land.over()) and (not requires_regent() or (_mist_boss_defeated and (world.map_id != "vael" or _kraken_fallen)))
	if dawned:
		_won = true
		if Net.is_host():
			Net.dawn()
		world.on_dawn()


func _everyone_down() -> bool:
	for p in world.players:
		if not p.dead:
			return false
	return not world.players.is_empty()


func _sound(sound: String, volume: float, pitch := 1.0) -> void:
	Sfx.play(sound, volume, pitch, 1.0)
	if Net.is_host():
		Net.sound_all(sound, volume, pitch)


## The map is big, and a zombie that wandered off into the distance is a zombie nobody will meet.
## It comes back around where the players are instead.
func _clear_far_zombies() -> void:
	if world.terrain.has_islands(): return # Keep the island garrisons rather than recycling them around the centre.
	for z: Zombie in world.zombies.duplicate():
		if not z.is_alive() or z.flies or z.dormant or z.hero or z.is_boss() or z.is_hunting() or z.campana_rope >= 0:
			continue # (a Campanara warband marching on a bell is somewhere to be, however far from anyone)
		if world.campana_war and world.campana_war.fighting_armada(z):
			continue # (nor one at grips with the Armada)
		if z.def.get("fixture", false):
			continue # (what holds a place stays in it: a sun-stone let go could never be broken, and its region never taken)
		var near := INF
		for p in world.players:
			near = minf(near, z.position.distance_to(p.global_position))
		if near > FAR_AWAY:
			z.release()


## A familiar always appears within reach. The sound says one is out there; finding it is up to you.
func _spawn_familiar() -> void:
	var who: Target = world.players[randi() % world.players.size()] if not world.players.is_empty() else null
	var p := world.spawn_pickup_near_player(Pickup.Kind.POWER, PowerDefs.pick_familiar(world.spawn_map()), 10.0, 26.0, who)
	if p and who:
		if who is Avatar:
			Net.familiar_near((who as Avatar).peer)
		else:
			Sfx.play("familiar", -4.0)


## The last two minutes: the sky starts to change, and they know where you are. There are no more of them for it.
func _tick_last_stand(delta: float) -> void:
	if Net.fog_rules() or world.last_light or world.astra_war:
		return # (no dawn to sense on the Lantern Road, only the lighthouse)
	if not _last_stand:
		if elapsed >= match_length() - 120.0:
			_last_stand = true
			_call_timer = 2.0
			show_banner("They sense the dawn...", 4.0)
			_sound(DAWN_SOUNDS.get(world.map_id, "howl"), -1.0, 0.8 if not DAWN_SOUNDS.has(world.map_id) else 1.0)
		return
	_call_timer -= delta
	if _call_timer <= 0.0 and world.player:
		_call_timer = LAST_STAND_CALL
		if not pressure.boss_here():
			world.call_all_to_players(LAST_STAND_REACH)


func minute() -> int:
	return int(elapsed / 60.0)


const OWLS_MOST := 3 # Night Owls over Selvaria at once
const ARCHERS_MOST := 4 # Archers of the Hunt out at once (Game.SELVA_POOLS keeps one body spare)

func _pick_roamer() -> String:
	if world.map_id == "thalys":
		return _thalys_roamer()
	var kind := ZombieDefs.pick_roamer(pressure.kinds_hour(), world.spawn_map(), pressure.heat())
	if kind == "bristle_sow" and world.count_type("bristle_sow") >= SelvaWildMind.SOW_MOST:
		return "trophy_thrall"
	if kind == "white_hart" and (hart_slain or world.count_type("white_hart") > 0):
		return "trophy_thrall" # (one a night, and only one at a time)
	if kind == "night_owl" and world.count_type("night_owl") >= OWLS_MOST:
		return "trophy_thrall"
	if kind == "selva_archer" and world.count_type("selva_archer") >= ARCHERS_MOST:
		return "trophy_thrall"
	if kind == "venadora_hound" and world.count_type(kind) > SelvaWildMind.HOUND_MOST - SelvaWildMind.PACK:
		return "trophy_thrall" # (enough packs out: another would make more than HOUND_MOST)
	# Coastal flyers share three ranged slots, leaving room for the drowned on phones.
	if kind in VaelSkyMind.KINDS:
		var flyers := 0
		for id: String in VaelSkyMind.KINDS: flyers += world.count_type(id)
		if flyers >= 3: return "drowned_sailor"
	# Leave two pooled bodies available for the Regent's second phase.
	return "rift_stalker" if kind == "lantern_wisp" and world.count_type(kind) >= 3 else kind


## A ground siege first, then long-range priests and flyers as the feast draws near.
func _thalys_roamer() -> String:
	var roll := randf()
	var by := pressure.kinds_hour()
	if by >= float(ZombieDefs.ALL["pepperwing"]["from"]) and roll < 0.13 and world.count_type("pepperwing") < 3:
		return "pepperwing"
	if by >= float(ZombieDefs.ALL["ovenback"]["from"]) and roll < 0.27 and world.count_type("ovenback") < 5:
		return "ovenback"
	if by >= float(ZombieDefs.ALL["pipburst"]["from"]) and roll < 0.48 and world.count_type("pipburst") < 8:
		return "pipburst"
	if by >= 280.0 and roll < 0.56 and world.count_type("ember_moth") < 3:
		return "ember_moth"
	if by >= 160.0 and roll < 0.64 and world.count_type("cult_priest") < 4:
		return "cult_priest"
	if by >= 105.0 and roll < 0.72 and world.count_type("cult_guardian") < 9:
		return "cult_guardian"
	if by >= 72.0 and roll < 0.78 and world.count_type("battle_ostrich") < 5:
		return "battle_ostrich"
	if by >= 42.0 and roll < 0.85 and world.count_type("mutant_snail") < 6:
		return "mutant_snail"
	if world.count_type("cult_worshipper") < 16:
		return "cult_worshipper"
	return "thornback"


func _tick_thalys() -> void:
	# Send each monster's first wave at its hour, even if the opening siege already filled the cap.
	for id: String in HarvestMind.KINDS:
		if elapsed >= float(ZombieDefs.ALL[id]["from"]) and not _court_came.has(id):
			if world.spawn_zombie(id):
				_court_came[id] = true
				if id == "pipburst":
					world.spawn_zombie(id)
	if elapsed >= 240.0 and not _court_came.has("polemarch"):
		if world.spawn_zombie("polemarch"):
			_court_came["polemarch"] = true
			show_banner("The Polemarch is attacking the Feast Court.", 4.0)
			_sound("polemarch_voice", 1.0)
	if elapsed >= FeastMind.ARRIVAL and not _mist_boss_spawned:
		if world.spawn_zombie(FeastMind.ID, MapFeast.BOSS_FROM):
			_mist_boss_spawned = true


func _tick_mist_boss() -> void:
	if not _follows_host and not sandbox and world.map_id in SpawnRules.MESENLLA and not Net.fog_rules() and not _mist_boss_spawned and elapsed >= _mist_boss_at:
		_raise_mesenlla_boss()
		return
	if not _follows_host and not sandbox and world.map_id == "vael" and not Net.fog_rules() and not _mist_boss_spawned and elapsed >= _mist_boss_at:
		_raise_sovereign()
		return
	if not _follows_host and not sandbox and world.map_id == "selvaria" and not Net.fog_rules() and not _mist_boss_spawned and elapsed >= VenaMind.ARRIVAL:
		_raise_venadora()
		return
	if not _follows_host and not sandbox and world.map_id == "fontanova" and not Net.fog_rules() and not _mist_boss_spawned and elapsed >= ALQ_AT:
		_raise_alquimelea()
		return
	if not _follows_host and not sandbox and world.map_id == "mists" and not Net.fog_rules() and not _mist_boss_spawned and elapsed >= _mist_boss_at:
		var throne := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(Vector3.ZERO)))
		throne.y = world.ground_at(throne)
		if world.spawn_zombie("veil_regent", throne):
			_mist_boss_spawned = true
			CommandField.visual_impact(world, throne, 12.0, true)
			if Net.is_host(): Net.command_impact_visual(throne, 12.0, true)
			if Net.active(): Net.start_mist_storm(-1)
			else: MistStorm.create(world, 0, true)
			_sound("mist_regent", 0.0)


## The Great Revenant Elemental rises from the Ring of Stones, the boulders of the meadow drawing together.
## Over Mist Bastion the War Wyvern comes up from the valley instead, for the Great Portal.
func _raise_mesenlla_boss() -> void:
	var at := Vector3.ZERO
	for mark: Dictionary in world.map_marks:
		if mark["name"] == "boss":
			at = Vector3(mark["at"].x, 0, mark["at"].y)
	var spot := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(at)))
	spot.y = world.ground_at(spot)
	if world.map_id == "bastion":
		if world.spawn_zombie(BASTION_BOSS, spot):
			_mist_boss_spawned = true
			_sound("wyvern_roar", 4.0)
		return
	if world.spawn_zombie(MESENLLA_BOSS, spot):
		_mist_boss_spawned = true
		CommandField.visual_impact(world, spot, 10.0, true)
		if Net.is_host(): Net.command_impact_visual(spot, 10.0, true)
		_sound("revenant_roar", 2.0)


## Venadora comes out of the forest 30 to 45 m from the hunt's quarry, out of sight, never by the lit lodge.
func _raise_venadora() -> void:
	var living := world.players.filter(func(p: Target) -> bool: return not p.dead)
	var near := Vector3.ZERO if living.is_empty() else (living[0] as Target).global_position
	if world.selva_hunt and living.size() > 1:
		living.sort_custom(func(a: Target, b: Target) -> bool: return world.selva_hunt.pull(a) < world.selva_hunt.pull(b))
		near = (living[0] as Target).global_position
	var at := world.spawn_point_near(near, MASTER_FROM, MASTER_UNTIL, func(p: Vector3) -> bool: return world.selva_hunt == null or not world.selva_hunt.calm_at(p))
	if at == Vector3.INF:
		at = world.spawn_point_near(near, MASTER_FROM, MASTER_UNTIL + 25.0)
	if at != Vector3.INF and world.spawn_zombie(VenaMind.ID, at):
		_mist_boss_spawned = true
		world.fx_ring(at + Vector3.UP * 0.2, 10.0, VenaModels.HEAL_GLOW)


## Al'quimelea comes down from its temple on the Acropolis, and the island goes quiet for it.
func _raise_alquimelea() -> void:
	var spot := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(ALQ_FROM)))
	spot.y = world.ground_at(spot)
	if world.spawn_zombie(ALQUIMELEA, spot):
		_mist_boss_spawned = true
		world.fx_ring(spot + Vector3.UP * 0.2, 16.0, Color(0.8, 0.5, 1.0))
		CommandField.visual_impact(world, spot, 12.0, true)
		if Net.is_host(): Net.command_impact_visual(spot, 12.0, true)


## The Hollow Sovereign rises out of the middle of the flats, the tide pouring off him.
func _raise_sovereign() -> void:
	var spot := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(SOVEREIGN_FROM)))
	spot.y = world.ground_at(spot)
	if world.spawn_zombie(VAEL_BOSS, spot):
		_mist_boss_spawned = true
		world.fx_water(spot, 3.0, Color(0.72, 0.9, 0.92), true)
		CommandField.visual_impact(world, spot, 10.0, true)
		if Net.is_host(): Net.command_impact_visual(spot, 10.0, true)
		_sound("sovereign_voice", 4.0)


## A boss has fallen: the Veil Regent, the Great Revenant Elemental, the War Wyvern or the Hollow
## Sovereign. Dawn can come now.
func boss_fallen(_z: Zombie) -> void:
	if _z.type_id in ["astrarch", "lidkeeper", "marshal_karrag"]:
		MistSeal.break_from(world, _z.net_id)
		if world.astra_war and _z.type_id == "astrarch":
			world.astra_war.planets_home()
	elif _z.type_id == "last_queen":
		_mist_boss_defeated = true
		MistSeal.break_from(world, _z.net_id)
		if world.land:
			world.land.asked("fallen", [], 0)
	elif _z.type_id == KRAKEN:
		_kraken_fallen = true
		show_banner("The Kraken is down. Port Vael is clear.", 6.0)
	elif _z.type_id == FeastMind.ID:
		_mist_boss_defeated = true
		MistSeal.break_from(world, _z.net_id)
	elif _z.type_id == ALQUIMELEA:
		_mist_boss_defeated = true
		show_banner("Al'quimelea is defeated.", 6.0)
	elif _z.type_id == VenaMind.ID:
		_mist_boss_defeated = true
		MistSeal.break_from(world, _z.net_id)
	elif _z.type_id != "leviathan":
		_mist_boss_defeated = true


## What only happens beyond the Mists.
func _tick_mesenlla() -> void:
	if elapsed >= _next_crows:
		_next_crows = _next_after(CROWS_EVERY)
		# A pair of eagles, and a Mist Eagle with them once the night is old.
		for i in 2:
			world.spawn_zombie("eagle")
		if elapsed >= ZombieDefs.ALL["mist_eagle"]["from"]:
			world.spawn_zombie("mist_eagle")
		world.sfx_at("eagle_cry", world.player.global_position + Vector3(18, 6, 0), -2.0)
	if elapsed >= _next_rider and elapsed >= ZombieDefs.ALL["woodland_cavalry"]["from"]:
		_next_rider = _next_after(RIDER_EVERY)
		if world.count_type("woodland_cavalry") < MAX_RIDERS and not pressure.boss_here() and world.spawn_zombie("woodland_cavalry"):
			_sound("bear_roar", 0.0)
			show_banner("Riders of the woods...", 3.0)
	if elapsed >= _next_wyvern:
		_next_wyvern = _next_after(WYVERN_EVERY)
		if world.count_type("wyvern") < MAX_WYVERNS and not pressure.boss_here() and world.spawn_zombie("wyvern"):
			_sound("wyvern_roar", 2.0)
			show_banner("A wyvern over the valley!", 3.0)


## Port Vael: Brine Hounds come up out of the sea in packs; the high tide carries Lantern Jellies in
## over the flats; and Anglers lie buried on the shore with their lures showing.
## Fontanova: its hives grow at the start of the night, and from SPIDERS_FROM its spiders wait in the
## trees, a new one every SPIDER_EVERY seconds while fewer than MAX_SPIDERS are about.
const SPIDERS_FROM := 160.0
const SPIDER_EVERY := 50.0
const MAX_SPIDERS := 3
var _hives_grown := false
var _next_spider := SPIDERS_FROM
func _tick_fontanova() -> void:
	if _follows_host:
		return
	_grow_map_hives()
	if elapsed >= _next_spider:
		_next_spider = _next_after(SPIDER_EVERY)
		if world.count_type("mutant_spider") < MAX_SPIDERS:
			world.spawn_spider()
	_tick_cult()


func _grow_map_hives() -> void:
	if not _hives_grown:
		_hives_grown = true
		world.grow_hives()


## The cult of Fontanova by place and time: processions of three Worshippers down from their village
## or the Sacred Way from PROCESSION_FROM, every PROCESSION_EVERY seconds while there are not too many
## about; Guardians on their ostriches along the Sacred Way or the Ravine from RIDERS_FROM.
const PROCESSION_FROM := 100.0
const PROCESSION_EVERY := 65.0
const MAX_WORSHIPPERS := 9
const RIDERS_FROM := 360.0
const RIDER_EVERY_ISLAND := 100.0
const MAX_OSTRICH_RIDERS := 2
const PROCESSION_SITES := ["Worshippers' Village", "Sacred Way"]
const RIDER_SITES := ["Sacred Way", "Worshippers' Village"] # (never the Ravine: its floor is a fall)
const HIEROPHANT_AT := 180.0
const POLEMARCH_AT := 330.0
var _next_procession := PROCESSION_FROM
var _next_ostrich_rider := RIDERS_FROM
func _tick_cult() -> void:
	if Net.fog_rules():
		return
	if elapsed >= _next_procession:
		_next_procession = _next_after(PROCESSION_EVERY)
		var pack := int(ZombieDefs.ALL["cult_worshipper"]["pack"])
		var site := cult_site(PROCESSION_SITES)
		if site != Vector3.INF and world.count_type("cult_worshipper") <= MAX_WORSHIPPERS - pack:
			var came := 0
			for i in pack:
				var at := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(site + Vector3(i * 1.6 - 1.6, 0, i % 2 * 1.2))))
				at.y = world.ground_at(at)
				if world.spawn_zombie("cult_worshipper", at):
					came += 1
			if came > 0:
				_sound("cult_chant", 2.0)
				show_banner("Cultists are approaching from %s." % _site_name(site), 3.5)
	# The cult's great ones, once each: the Hierophant down the Sacred Way, the Polemarch out of the village.
	if not _court_came.has("hierophant") and elapsed >= HIEROPHANT_AT:
		if _summon("hierophant", _cult_mark("Sacred Way"), "hierophant_voice"):
			show_banner("The Hierophant comes down the Sacred Way: \u201c%s\u201d" % ZombieDefs.ALL["hierophant"]["first_words"], 4.5)
	if not _court_came.has("polemarch") and elapsed >= POLEMARCH_AT:
		if _summon("polemarch", _cult_mark("Worshippers' Village"), "phalanx_call"):
			show_banner("The Polemarch marches out of the village: \u201c%s\u201d" % ZombieDefs.ALL["polemarch"]["first_words"], 4.5)
	if elapsed >= _next_ostrich_rider:
		_next_ostrich_rider = _next_after(RIDER_EVERY_ISLAND)
		var site := cult_site(RIDER_SITES)
		if site != Vector3.INF and world.count_type("ostrich_rider") < MAX_OSTRICH_RIDERS:
			var at := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(site)))
			at.y = world.ground_at(at)
			if world.spawn_zombie("ostrich_rider", at):
				_sound("ostrich_screech", 2.0)
				show_banner("A mounted Temple Guardian is approaching.", 3.5)


## Where a named place of the island is (the Landing if it has none).
func _cult_mark(name: String) -> Vector3:
	for mark: Dictionary in world.map_marks:
		if mark["name"] == name:
			return Vector3(mark["at"].x, 0, mark["at"].y)
	return Vector3(10, 0, 84)


## Of these named places, the one farthest from anyone still standing, if it is out of their sight
## (more than CULT_HIDDEN metres off); INF if none is.
const CULT_HIDDEN := 22.0
func cult_site(names: Array) -> Vector3:
	var best := Vector3.INF
	var best_d := CULT_HIDDEN
	for mark: Dictionary in world.map_marks:
		if not names.has(mark["name"]):
			continue
		var at := Vector3(mark["at"].x, 0, mark["at"].y)
		var near := INF
		for p: Target in world.players:
			if not p.dead:
				near = minf(near, Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length())
		if near > best_d:
			best = at
			best_d = near
	return best


func _site_name(at: Vector3) -> String:
	for mark: Dictionary in world.map_marks:
		if Vector2(mark["at"]).distance_to(Vector2(at.x, at.z)) < 0.5:
			return "the " + str(mark["name"]) if str(mark["name"]) == "Sacred Way" else str(mark["name"])
	return "the hills"


func _tick_vael() -> void:
	if elapsed >= _next_rider and elapsed >= ZombieDefs.ALL["brine_hound"]["from"]:
		_next_rider = _next_after(HOUND_PACK_EVERY)
		if world.count_type("brine_hound") <= MAX_HOUNDS - int(ZombieDefs.ALL["brine_hound"]["pack"]):
			var pack := int(ZombieDefs.ALL["brine_hound"]["pack"])
			var came := world.vael_sites.spawn_pack("brine_hound", pack, VaelSites.Shore.WATERLINE) if world.vael_sites else _lantern_pack("brine_hound", pack, 26.0, 40.0)
			if came > 0:
				_sound("hound_snarl", 0.0)
				show_banner("Drowned hounds are coming ashore.", 3.0)
	if elapsed >= _next_wyvern and world.tide and world.tide.high() and elapsed >= ZombieDefs.ALL["lantern_jelly"]["from"]:
		_next_wyvern = _next_after(JELLIES_EVERY)
		for i in JELLIES_AT_ONCE:
			if world.count_type("lantern_jelly") >= MAX_JELLIES:
				break
			world.spawn_on_tide("lantern_jelly")
	if elapsed >= _next_ambush and elapsed >= ZombieDefs.ALL["angler"]["from"]:
		_next_ambush = _next_after(AMBUSH_EVERY)
		if world.count_type("angler") < MAX_ANGLERS:
			world.spawn_angler()
	_tick_court()
	if world.map_id == "vael" and not Net.fog_rules() and elapsed >= 690.0 and not _coastal_leviathan:
		var at := world.vael_sites.enemy_site(20.0, 65.0, VaelSites.Shore.WATERLINE)
		if at == Vector3.INF: at = world.vael_sites.enemy_site(15.0, 190.0, VaelSites.Shore.WATERLINE)
		if at != Vector3.INF and world.spawn_zombie("leviathan", at):
			_coastal_leviathan = true
			show_banner("The Leviathan rises from the drowned harbour", 5.0)
	_tick_kraken()


## The end of Port Vael's night: the Kraken, once both its royals have fallen.
func _tick_kraken() -> void:
	if world.map_id != "vael" or Net.fog_rules() or _follows_host or _kraken_risen:
		return
	if _kraken_at < 0.0:
		if _mist_boss_defeated and _coastal_leviathan and world.count_type("leviathan") == 0:
			_kraken_at = elapsed + KRAKEN_AFTER
			show_banner("Something large is moving under the harbour.", 5.0)
			_sound("kraken_whirlpool", 2.0)
		return
	if elapsed >= _kraken_at:
		_raise_kraken()


func _raise_kraken() -> void:
	var spot := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(KRAKEN_FROM)))
	spot.y = world.ground_at(spot)
	if not world.spawn_zombie(KRAKEN, spot):
		_kraken_at = elapsed + 2.0 # nowhere to rise just now: a moment later
		return
	_kraken_risen = true
	if world.tide:
		world.tide.surge(KRAKEN_HOLDS_TIDE)
	world.fx_water(spot + Vector3.UP, 8.0, Color(0.72, 0.9, 0.92), true)
	world.fx_ring(spot, 14.0, Color(0.55, 0.95, 0.9))



## The drowned court of Port Vael (see SIREN_EVERY and what follows it).
func _tick_court() -> void:
	if elapsed >= _next_siren and elapsed >= ZombieDefs.ALL["siren"]["from"]:
		_next_siren = _next_after(SIREN_EVERY)
		if world.count_type("siren") < MAX_SIRENS and world.spawn_siren():
			_sound("siren_hum", 0.0)
	if elapsed >= _next_press and elapsed >= ZombieDefs.ALL["press_gang"]["from"]:
		_next_press = _next_after(PRESS_EVERY)
		var gang := int(ZombieDefs.ALL["press_gang"]["pack"])
		if world.count_type("press_gang") <= MAX_PRESS - gang:
			var came := world.vael_sites.spawn_pack("press_gang", gang, VaelSites.Shore.DRY) if world.vael_sites else _lantern_pack("press_gang", gang, 24.0, 38.0)
			if came > 0:
				_sound("press_shout", 2.0)
				show_banner("A Press Gang is approaching. Watch for nets.", 3.0)
	if world.map_id != "vael":
		return # on the Lantern Road the court waits at the waystations instead (LastLight)
	if Net.fog_rules():
		# All vs All: no court, but the Sunken Crown washes up for whoever can take it and keep it.
		if not _crown_washed and elapsed >= CROWN_AT and world.map_id == "vael":
			_crown_washed = true
			world.spawn_pickup_at(CROWN_SPOT, Pickup.Kind.POWER, PowerDefs.CROWN)
			world.fx_water(CROWN_SPOT, 2.0, Color(0.95, 0.82, 0.4), true)
			show_banner("Sunken Crown available at the Drowned Bell.", 4.0)
			_sound("crown_toll", 4.0)
		return
	if not _court_came.has("harbourmaster") and elapsed >= HARBOURMASTER_AT:
		var stairs: Vector3 = QUAY_STAIRS[0] if world.random_player_position().x < 0.0 else QUAY_STAIRS[1]
		if _summon("harbourmaster", stairs, "harbour_bell"):
			show_banner("The Harbourmaster climbs the quay stairs: \u201c%s\u201d" % ZombieDefs.ALL["harbourmaster"]["first_words"], 4.5)
	if not _court_came.has("kraken_arm") and elapsed >= KRAKEN_AT and world.tide and world.tide.high() and world.tide.level > MistTide.HIGH_Y - 0.3:
		_court_came["kraken_arm"] = true
		if world.raise_kraken() > 0:
			show_banner("The Kraken is awake. Watch its arms.", 4.0)
	if not _court_came.has("lighthouse_keeper") and elapsed >= KEEPER_AT:
		if _summon("lighthouse_keeper", KEEPER_FROM, "keeper_laugh"):
			show_banner("The Mad Lighthouse Keeper comes down the East Mole: \u201c%s\u201d" % ZombieDefs.ALL["lighthouse_keeper"]["first_words"], 4.5)


## The Lantern Road shares these encounters. Check each pack member in its own cell there as well.
func _lantern_pack(id: String, count: int, near: float, far: float) -> int:
	var at := world.spawn_point_near(world.random_player_position(), near, far)
	if at == Vector3.INF:
		return 0
	var came := 1 if world.spawn_zombie(id, at) else 0
	for i in count - 1:
		var next := world.spawn_point_near(at, 1.6, 3.0)
		if next != Vector3.INF and world.spawn_zombie(id, next):
			came += 1
	return came


## One of the court, come at its hour where it comes from; once, whether or not it could.
func _summon(id: String, near: Vector3, sound: String) -> bool:
	_court_came[id] = true
	var spot := world.grid.to_world(world.grid.nearest_free(world.grid.to_cell(near)))
	spot.y = world.ground_at(spot)
	if not world.spawn_zombie(id, spot):
		return false
	_sound(sound, 4.0)
	return true


## Selvaria: lines of Beaters drive the forest towards the hunt's quarry (SelvaMind.Drive), the first as
## the night begins and then every DRIVE_EVERY seconds while fewer than MAX_DRIVES are out, each LINE Beaters
## long (one more on Hard), raised DRIVE_FROM_QUARRY metres from it, none of them nearer anyone than
## DRIVE_UNSEEN (out of sight in the night forest), never by the lit lodge.
const DRIVE_FROM := 0.0 # the night opens with the hunt already in the woods
const DRIVE_EVERY := 80.0
const MAX_DRIVES := 2
const LINE := 4
const DRIVE_FROM_QUARRY := 46.0
const DRIVE_UNSEEN := 36.0
var drives: Array = [] # SelvaMind.Drive
var _next_drive := DRIVE_FROM
## Springboughs are set at the map's snare sites (World.springbough_spots) as the night begins; one
## that falls grows back after SNARE_REGROW seconds, if nobody is within SNARE_UNSEEN of its site.
const SNARE_REGROW := 120.0
const SNARE_UNSEEN := 25.0
var _snares := {} # site index -> its Springbough, or the elapsed time it fell
func set_snares() -> void:
	for i in world.springbough_spots.size():
		var z = _snares.get(i)
		if z is Zombie and is_instance_valid(z) and (z as Zombie).is_alive() and (z as Zombie).get_meta("snare_site", -1) == i:
			continue # (a pooled body taken up again elsewhere is no longer this site's)
		if z is float and elapsed < float(z) + SNARE_REGROW:
			continue
		if z is Zombie:
			_snares[i] = elapsed # it has just fallen: count from now
			continue
		var site: Transform3D = world.springbough_spots[i]
		var at := site.origin
		at.y = world.ground_at(at)
		if elapsed > 0.0 and world.players.any(func(p: Target) -> bool: return not p.dead and p.global_position.distance_to(at) < SNARE_UNSEEN):
			continue
		if world.spawn_zombie("springbough", at):
			var snare: Zombie = world.zombies.back()
			snare.rotation.y = site.basis.get_euler().y
			snare.set_meta("snare_site", i)
			_snares[i] = snare


## Bloodticks on the trunks: one on each of TICK_SITES trees picked once a night, away from the lodges,
## the Landing and the Heart Oak; one that falls is replaced after TICK_REGROW, on a site nobody is near.
var hart_slain := false # the White Hart has been killed this night: no other comes
var _tick_sites: Array[Vector4] = [] # (x, y, z of the trunk, its girth)
var _ticks := {} # site -> its Bloodtick, or when it fell
func set_ticks() -> void:
	if _tick_sites.is_empty():
		var r := RandomNumberGenerator.new()
		r.seed = 90210
		var trunks: Array[Vector4] = []
		for i in world.tree_spots.size():
			var at: Vector3 = world.tree_spots[i]
			trunks.append(Vector4(at.x, at.y, at.z, world.tree_girth[i] if i < world.tree_girth.size() else 0.0))
		for i in range(trunks.size() - 1, 0, -1):
			var j := r.randi_range(0, i)
			var keep: Vector4 = trunks[i]
			trunks[i] = trunks[j]
			trunks[j] = keep
		for t: Vector4 in trunks:
			if t.w <= 0.0 or t.w > 0.8:
				continue # (not a tree it can cling to: of unknown girth, or the Heart Oak)
			if _tick_sites.size() >= SelvaWildMind.TICK_SITES:
				break
			if world.sanctuary_spots.any(func(s: Dictionary) -> bool: return Vector2(s["at"].x - t.x, s["at"].z - t.z).length() < 20.0):
				continue
			if world.heart_oak_at != Vector3.INF and Vector2(world.heart_oak_at.x - t.x, world.heart_oak_at.z - t.z).length() < 15.0:
				continue
			if not world.start_spots.is_empty() and Vector2(world.start_spots[0].x - t.x, world.start_spots[0].z - t.z).length() < 30.0:
				continue
			if _tick_sites.any(func(o: Vector4) -> bool: return Vector2(o.x - t.x, o.z - t.z).length() < 12.0):
				continue
			_tick_sites.append(t)
	for i in _tick_sites.size():
		var z = _ticks.get(i)
		if z is Zombie and is_instance_valid(z) and (z as Zombie).is_alive() and (z as Zombie).get_meta("tick_site", -1) == i:
			continue
		if z is float and elapsed < float(z) + SelvaWildMind.TICK_REGROW:
			continue
		if z is Zombie:
			_ticks[i] = elapsed # it has just fallen (or left its trunk for good): count from now
			continue
		var site: Vector4 = _tick_sites[i]
		var trunk := Vector3(site.x, site.y, site.z)
		if elapsed > 0.0 and world.players.any(func(p: Target) -> bool: return not p.dead and p.global_position.distance_to(trunk) < SelvaWildMind.TICK_UNSEEN):
			continue
		if world.spawn_zombie("bloodtick", Vector3(trunk.x, world.ground_at(trunk), trunk.z)):
			var tick: Zombie = world.zombies.back()
			var a := float(i) * 2.399 # (each faces its own way round its trunk)
			(tick.mesenlla_mind as SelvaWildMind).set_on(tick, trunk, Vector3(sin(a), 0, cos(a)), site.w)
			tick.set_meta("tick_site", i)
			_ticks[i] = tick


## The Hunted: a stampede runs across the forest near one of the party (the quarry first) every
## STAMPEDE_EVERY seconds from STAMPEDE_FROM.
const STAMPEDE_FROM := 150.0
const STAMPEDE_EVERY := 150.0
var _next_stampede := STAMPEDE_FROM
func raise_stampede() -> SelvaStampede:
	var living := world.players.filter(func(p: Target) -> bool: return not p.dead)
	if living.is_empty():
		return null
	living.sort_custom(func(a: Target, b: Target) -> bool: return world.selva_hunt.pull(a) < world.selva_hunt.pull(b))
	var lane := SelvaStampede.pick_lane(world, (living[0] as Target).global_position)
	if lane.is_empty():
		return null
	return world.selva_stampede(lane[0], lane[1])


## The Master of the Horn comes with the hunt's MASTER_HORN horn, MASTER_FROM to MASTER_UNTIL metres from
## its quarry (out of sight in the night forest), never by the lit lodge. Once a night.
const MASTER_HORN := 2
const MASTER_FROM := 30.0
const MASTER_UNTIL := 45.0
func bring_master() -> Zombie:
	_court_came["selva_master"] = true
	var living := world.players.filter(func(p: Target) -> bool: return not p.dead)
	if living.is_empty():
		return null
	living.sort_custom(func(a: Target, b: Target) -> bool: return world.selva_hunt.pull(a) < world.selva_hunt.pull(b)) # (the quarry's pull is the least)
	var near: Vector3 = (living[0] as Target).global_position
	var at := world.spawn_point_near(near, MASTER_FROM, MASTER_UNTIL, func(p: Vector3) -> bool: return not world.selva_hunt.calm_at(p))
	if at == Vector3.INF:
		at = world.spawn_point_near(near, MASTER_FROM, MASTER_UNTIL + 25.0)
	if at == Vector3.INF or not world.spawn_zombie("selva_master", at):
		_court_came.erase("selva_master") # (tried again next tick)
		return null
	_sound("master_arrives", 6.0)
	show_banner("The Master of the Horn joins the hunt", 4.5)
	return world.zombies.back()


## Campanara (DEC-030): the warbands and their champions (CampanaWar.direct), and the Bell-Silencers sent
## for the ringing towers: the first at SILENCER_FROM, then one every SILENCER_EVERY, SILENCERS_MOST at once.
const SILENCER_FROM := 40.0
const SILENCER_EVERY := 45.0
const SILENCERS_MOST := 2
var _next_silencer := SILENCER_FROM
## The Kite-Raiders take to the sky from KITES_FROM (5:00), one every KITE_EVERY, KITES_MOST at once,
## launched high (KITE_HIGH) over the city, or near Vespers if someone rides it. The Godsbreaker Ram is
## hauled onto the Lower Ring's east at RAM_AT (7:30) and climbs the Processional Way for the Carillon.
const KITES_FROM := 300.0
const KITE_EVERY := 22.0
const KITES_MOST := 3
const KITE_HIGH := 26.0
const RAM_AT := 450.0
const RAM_FROM := Vector3(78, 0, -14.6)
var _next_kite := KITES_FROM
var _ram_sent := false
var _silencer_told := false
func _tick_campanara() -> void:
	var war := world.campana_war
	war.direct(elapsed)
	if elapsed >= _next_kite:
		_next_kite = _next_after(KITE_EVERY)
		if world.count_type("kite_raider") < KITES_MOST:
			var rider: Target = CampanaMind._rider(world)[0]
			var at := Vector3.INF
			if rider:
				at = rider.global_position + Vector3(randf_range(30.0, 45.0), 10.0, randf_range(-20.0, 20.0))
			else:
				at = war.spawn_point("kite_raider")
				if at != Vector3.INF:
					at += Vector3(10.0, KITE_HIGH, 0)
			if at != Vector3.INF and world.spawn_zombie("kite_raider", Vector3(at.x, world.ground_at(at), at.z)):
				world.zombies.back().position = at
				if elapsed < KITES_FROM + 1.0:
					show_banner("[danger]Kite-Raiders in the sky[/danger]", 3.0)
	if elapsed >= RAM_AT and not _ram_sent:
		_ram_sent = true
		var from := world.spawn_point_near(RAM_FROM, 0.0, 6.0)
		if from != Vector3.INF and world.spawn_zombie("godsbreaker_ram", from):
			show_banner("[danger]The Godsbreaker Ram[/danger]\nIt climbs the Processional Way for the Carillon", 4.5)
	if elapsed >= _next_silencer:
		_next_silencer = elapsed + SILENCER_EVERY * (0.8 if elapsed > 360.0 else 1.0)
		if world.count_type("bell_silencer") < SILENCERS_MOST and war.ringing_count() > 0:
			var at := war.spawn_point("bell_silencer")
			if at != Vector3.INF and world.spawn_zombie("bell_silencer", at) and not _silencer_told:
				_silencer_told = true # (the first: after it, its red mark on the tower says enough)
				show_banner("[danger]A Bell-Silencer[/danger]\nIt climbs a tower to muffle its bell", 3.5)


func _tick_selvaria() -> void:
	if _follows_host:
		return
	set_snares()
	set_ticks()
	if not _court_came.has("selva_master") and SelvaHunt.horn_at(elapsed) >= MASTER_HORN:
		bring_master()
	if elapsed >= _next_stampede:
		_next_stampede = _next_after(STAMPEDE_EVERY)
		raise_stampede()
	drives = drives.filter(func(d: SelvaMind.Drive) -> bool: return not d.done)
	if elapsed >= _next_drive:
		_next_drive = _next_after(DRIVE_EVERY)
		if drives.size() < MAX_DRIVES:
			var d := raise_drive()
			if d:
				_sound("beater_rattle", 1.0, 0.85)
				show_banner("Beaters %s\nThey drive you out of cover" % FontaRites._bearing(d.centre), 3.5)


## A line of Beaters, set out to drive the forest at the hunt's quarry (or the nearest player): somewhere
## round it that every one of them can stand, out of its sight, not by the lit lodge. Null if nowhere is.
func raise_drive() -> SelvaMind.Drive:
	var size := LINE + (1 if Game.difficulty >= 2 else 0)
	var probe := SelvaMind.Drive.new(world, Vector3.ZERO, Vector3.FORWARD)
	var quarry := probe.quarry()
	if quarry == null:
		return null
	var from := quarry.global_position
	for attempt in 12:
		var a := randf() * TAU
		var centre := from + Vector3(cos(a), 0, sin(a)) * DRIVE_FROM_QUARRY
		var d := SelvaMind.Drive.new(world, centre, from - centre)
		var spots: Array[Vector3] = []
		for i in size:
			var at := centre + d.side() * (i - (size - 1) * 0.5) * SelvaMind.SPACING
			var cell := world.grid.to_cell(at)
			if not world.grid.is_free(cell) or not world.terrain.is_walkable(at.x, at.z) or world.terrain.in_pool(at.x, at.z):
				break
			if world.selva_hunt and world.selva_hunt.calm_at(at):
				break
			at = world.grid.to_world(cell)
			at.y = world.ground_at(at)
			if world.players.any(func(p: Target) -> bool: return not p.dead and p.global_position.distance_to(at) < DRIVE_UNSEEN):
				break
			spots.append(at)
		if spots.size() < size:
			continue
		for at: Vector3 in spots:
			if world.spawn_zombie("selva_beater", at):
				var z: Zombie = world.zombies.back()
				(z.mesenlla_mind as SelvaMind).drive = d
				d.places.append(z)
		if d.places.is_empty():
			return null
		drives.append(d)
		return d
	return null


func _tick_specials() -> void:
	_tick_mist_boss()
	if world.garrison:
		world.garrison.tick(elapsed)
	if world.map_id in SpawnRules.MESENLLA:
		_tick_mesenlla()
		return
	if world.map_id in SpawnRules.VAEL:
		_tick_vael()
		return
	if world.map_id == "thalys":
		_tick_thalys()
		return
	if world.map_id == "fontanova":
		_tick_fontanova()
		return
	if world.map_id == "selvaria":
		_tick_selvaria()
	if world.campana_war:
		_tick_campanara()
		return
	if world.astra_war or world.land:
		return # (its guardians come when the war sends them)
	if elapsed >= _next_rider and SpawnRules.allows(ZombieDefs.ALL["rider"], world.spawn_map()):
		_next_rider = _next_after(RIDER_EVERY)
		if world.count_type("rider") < MAX_RIDERS and not pressure.boss_here() and world.spawn_zombie("rider"):
			_sound("gallop", 2.0)
			show_banner("Hooves in the dark...", 3.0)
	if elapsed >= _next_crows and SpawnRules.allows(ZombieDefs.ALL["crow"], world.spawn_map()):
		_next_crows = _next_after(CROWS_EVERY)
		for i in 3:
			world.spawn_zombie("crow")
		world.sfx_at("crow", world.player.global_position + Vector3(20, 0, 0), -4.0)
	if elapsed >= _next_gargoyle:
		_next_gargoyle = _next_after(GARGOYLE_EVERY)
		world.spawn_gargoyle()
	if elapsed >= _next_harrier:
		_next_harrier = _next_after(HARRIER_EVERY)
		if world.map_id == "mists" and world.count_type("mist_harrier") < MAX_HARRIERS:
			world.spawn_zombie("mist_harrier")
	if elapsed >= _next_ambush:
		_next_ambush = _next_after(AMBUSH_EVERY)
		if world.fort:
			pass
		elif randf() < 0.5:
			world.spawn_mimic()
		else:
			world.spawn_scarecrow()
	if elapsed >= _next_hero:
		_next_hero = _next_after(HERO_EVERY)
		if pressure.boss_here():
			return
		# If every body of this hero's kind is out there already, the next hero takes its turn.
		for i in ZombieDefs.HEROES.size():
			var id: String = ZombieDefs.HEROES[_hero_index % ZombieDefs.HEROES.size()]
			_hero_index += 1
			if world.spawn_zombie(id):
				show_banner("%s rises" % ZombieDefs.ALL[id]["name"], 3.0)
				_sound("wraith", -4.0, 0.8)
				break


func _restock() -> void:
	if world.count_pickups(Pickup.Kind.WEAPON) < (10 if world.terrain.has_islands() else 7):
		stock(Pickup.Kind.WEAPON)
	if world.count_pickups(Pickup.Kind.FOOD) < (10 if world.terrain.has_islands() else 6):
		stock(Pickup.Kind.FOOD)
	var extra := _extra_arrow_bundles()
	var arrow_target := (8 if world.terrain.has_islands() else 4) + extra
	var missing := arrow_target - world.count_pickups(Pickup.Kind.ARROWS)
	for i in mini(missing, 2 if extra > 0 else 1):
		stock(Pickup.Kind.ARROWS)
	var potions := 0
	for p in world.pickups:
		if p.kind == Pickup.Kind.POWER and not PowerDefs.ALL[p.item_id]["familiar"]:
			potions += 1
	if potions < (5 if world.terrain.has_islands() else 3):
		stock(Pickup.Kind.POWER)


func _spawn_roamer() -> void:
	if world.campana_war:
		var war := world.campana_war
		var kind := war.pick_roamer()
		if randf() < CampanaWar.RAID_SHARE and not kind in CampanaMind.KINDS:
			var raid := war.raid_spot()
			if raid[0] != Vector3.INF and world.spawn_zombie(kind, raid[0]):
				(world.zombies.back() as Zombie).campana_rope = int(raid[1])
				return
		var at := war.spawn_point(kind)
		if at != Vector3.INF:
			world.spawn_zombie(kind, at)
		return
	if world.land:
		var kind := world.land.roamer()
		if kind != "":
			var at := world.land.spawn_point(kind)
			if at != Vector3.INF:
				world.spawn_zombie(kind, at)
		return
	if world.astra_war:
		return # Astravale's guardians come when the war sends them (AstraWar)
	if world.vael_sites and not Net.fog_rules():
		world.vael_sites.maintain_pressure(_pick_roamer(), target_population(), 0.0)
		return
	if not world.terrain.has_islands():
		var kind := _pick_roamer()
		if world.spawn_zombie(kind):
			if kind == "trophy_thrall":
				_thrall_band(world.zombies.back())
			elif kind == "venadora_hound":
				_hound_pack(world.zombies.back())
			elif kind == "bristle_sow":
				_sow_family(world.zombies.back())
		return
	# Keep pressure near explorers and replenish the least populated outer island.
	if world.storm_finale() or (world.count_living() >= 8 and randf() < 0.5):
		world.spawn_zombie(_pick_roamer())
		return
	var counts := PackedInt32Array()
	counts.resize(9)
	for mob: Zombie in world.zombies:
		if mob.is_alive():
			var index := world.portals.island_of(mob.position)
			if index >= 0 and index < 9: counts[index] += 1
	var chosen := randi_range(1, 8)
	for index in range(1, 9):
		if counts[index] < counts[chosen]: chosen = index
	var land := MapIslands.ISLANDS[chosen]
	for attempt in 16:
		var angle := randf() * TAU
		var radius := randf_range(0.25, 0.7) * land.z
		var at := Vector3(land.x + cos(angle) * radius, land.w, land.y + sin(angle) * radius)
		if world.grid.is_free(world.grid.to_cell(at)) and world.terrain.is_walkable(at.x, at.z) and not world.terrain.in_pool(at.x, at.z):
			world.spawn_zombie(_pick_roamer(), at)
			return


## Trophy Thralls come in bands: one or two more beside the first.
func _thrall_band(lead: Zombie) -> void:
	var more := randi_range(SelvaWildMind.BAND.x, SelvaWildMind.BAND.y) - 1
	for k in more:
		for attempt in 8:
			var a := randf() * TAU
			var at := lead.position + Vector3(sin(a), 0, cos(a)) * randf_range(1.5, SelvaWildMind.BAND_SPREAD)
			at.y = world.ground_at(at)
			if world.grid.is_free(world.grid.to_cell(at)):
				world.spawn_zombie("trophy_thrall", at)
				break


## Venadora's pack loosed on the quarry (SelvaHunt's second act, DEC-027): a pack of hounds out of sight
## LOOSE_FROM to LOOSE_UNTIL metres from them, on their trail at once.
const LOOSE_FROM := 28.0
const LOOSE_UNTIL := 38.0

func loose_hounds() -> void:
	var hunt := world.selva_hunt
	var prey: Target = null
	for p: Target in world.players + world.local_players():
		if not p.dead and (prey == null or world.peer_of(p) == hunt.quarry):
			prey = p
	if prey == null:
		return
	for attempt in 16:
		var a := randf() * TAU
		var at := prey.global_position + Vector3(sin(a), 0, cos(a)) * randf_range(LOOSE_FROM, LOOSE_UNTIL)
		at.y = world.ground_at(at)
		if world.terrain and world.terrain.isle_depth(at.x, at.z) > 0.0:
			continue
		if not world.grid.is_free(world.grid.to_cell(at)) or hunt.calm_at(at):
			continue
		if world.has_line_of_sight(at + Vector3.UP * 1.0, prey.eye_position()) and attempt < 12:
			continue # (out of their sight, if it can)
		if not world.spawn_zombie("venadora_hound", at):
			return
		var lead: Zombie = world.zombies.back()
		_hound_pack(lead)
		for z: Zombie in world.zombies:
			if z.type_id == "venadora_hound" and z.is_alive() and (z == lead or (z.mesenlla_mind is SelvaWildMind and (z.mesenlla_mind as SelvaWildMind).leader == lead)):
				z._start_chase(prey.global_position)
		return


## A Hound of Venadora comes with its pack, the first their leader (SelvaWildMind).
func _hound_pack(lead: Zombie) -> void:
	for k in SelvaWildMind.PACK - 1:
		for attempt in 8:
			var a := randf() * TAU
			var at := lead.position + Vector3(sin(a), 0, cos(a)) * randf_range(1.5, 3.5)
			at.y = world.ground_at(at)
			if world.grid.is_free(world.grid.to_cell(at)) and world.spawn_zombie("venadora_hound", at):
				(world.zombies.back().mesenlla_mind as SelvaWildMind).leader = lead
				break


## A Bristle Sow comes with her litter at her heels.
func _sow_family(sow: Zombie) -> void:
	var mind := sow.mesenlla_mind as SelvaWildMind
	for k in randi_range(SelvaWildMind.LITTER.x, SelvaWildMind.LITTER.y):
		for attempt in 8:
			var a := randf() * TAU
			var at := sow.position + Vector3(sin(a), 0, cos(a)) * randf_range(1.2, 3.0)
			at.y = world.ground_at(at)
			if world.grid.is_free(world.grid.to_cell(at)) and world.spawn_zombie("tuskling", at):
				var pig: Zombie = world.zombies.back()
				(pig.mesenlla_mind as SelvaWildMind).mother = sow
				mind.litter.append(pig)
				break


## The Mists end only when the Veil Regent falls, and Mesenlla only when the Great Revenant Elemental does.
func requires_regent() -> bool:
	# Campanara has no god: its dawn comes on the clock (DEC-030).
	return (world.map_id == "mists" or world.map_id in SpawnRules.MESENLLA or world.map_id == "vael" or (world.map_id in SpawnRules.ARCHIPELAGO and world.map_id != "campanara")) and not sandbox and not Net.fog_rules()
