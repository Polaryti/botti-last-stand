class_name CampanaWar
extends Node
## The battle for the bells on Campanara (docs/CAMPANARA.md, DEC-030): a ten-minute Survive the Night with
## no god, fought across the whole island between the tribes of the Archipelago and the Brass Armada.
##   The bell towers (World.campana_towers): each rings or is silent. Someone (or two, twice as fast)
##     standing at a silent tower's rope (within RING_REACH) with no enemy within RING_CLEAR rings it in
##     RING_TIME. A ringing tower peals every PEAL_EVERY: everything of the tribes within PEAL_REACH of
##     its foot is staggered for PEAL_STUN, the Armada near it strikes RALLY harder, and the gunships
##     favour it. Bell-Silencers (CampanaMind) climb a ringing tower and muffle its bell.
##   The front (front_x): where the battle stands from west (the Armada) to east (the tribes). It drifts
##     east while more than half the towers ring and west while fewer do, and with every act of the night.
##     The tribes come at the front from the east; the Armada musters behind it (Ally ARMADA kinds).
##   The night in acts: the Carillon's jacquemarts strike every minute, and each toll moves the battle on
##     (ACTS). A tribe's warband lands at its minute (WARBANDS), its champion a minute after.
##   The airships (Airship): the gunships Matins and Compline circle over the battle on the clock and
##     fire barrages at the thickest knot of the tribes in reach, every BROADSIDE_EVERY, as the Gunner's
##     Last Command (CommandField "gunship": ringed and counted down, then shells from the ship's guns
##     and fires); they hurt only the tribes.
## The host (or a phone alone) decides; the other phones are told (Net.campana_state, campana_broadside,
## campana_peal). The clock, the ships' routes and the Carillon's hands are the same on every phone.

const TOWERS := 5
const TOWER_NAMES := ["Founders' Bell", "Bell of Thaleon", "Bell of Venadora", "Bell of Pelagros", "Bell of Al'quimelea"]
const RINGING_AT_START := [true, false, false, true, true] # Thaleon's and Venadora's, nearest the tribes' beaches, are theirs at first
const RING_TIME := 8.0
const RING_REACH := 3.0
const RING_CLEAR := 6.0
const RING_MOST := 2
const RING_FADE := 0.08 # of the way, a second, that a half-rung tower loses with nobody at its rope
const PEAL_EVERY := 20.0
const PEAL_REACH := 12.0
const PEAL_STUN := 1.5
const RALLY := 1.3
const RALLY_REACH := 30.0
const SEND_EVERY := 1.0
## What a ringing bell is worth (docs/CAMPANARA.md, "What the bells give"): whoever rings it is paid, the
## Armada musters a squad at its foot and the nearest gunship shells the tribes round it; anyone near it
## heals and strikes harder. Every silent bell makes the tribes stronger.
const RING_DOUBLOONS := 10
const RING_XP := 60
const MUSTER_ON_RING := 2
const BLESS_REACH := 24.0 # from a ringing tower's foot
const BLESS_HEAL := 2.0 # health a second
const BLESS_DAMAGE := 0.2 # more damage, of your own
const SILENT_MIGHT := 0.1 # the tribes' health and blows, more for each silent bell
## The tribes take towers back: a warband marches on a ringing tower and cuts its rope if nobody stops
## it (RETAKE_TIME at the rope with none of the Armada or the players by it). Elite assaults come at
## set times, warned of, led by champions (ELITE_HP, ELITE_DAMAGE).
const RETAKE_FROM := 150.0
const RETAKE_EVERY := 80.0
const RETAKE_PARTY := 4
const RETAKE_TIME := 12.0
const RETAKE_FAR := 34.0 # how far from the tower a warband rises
const ELITE_AT := [270.0, 420.0, 570.0, 660.0]
const ELITE_WARN := 20.0
const ELITE_PARTY := 4
const ELITE_HP := 2.5
const ELITE_DAMAGE := 1.5
## The Temple Beneath's hall is a sanctuary: players in it heal.
const SANCTUARY_HEAL := 5.0
## The front: where it stands at the start, how far it may go, and how fast it drifts for each tower
## ringing above or below half of them (metres a second).
const FRONT_START := -18.0
const FRONT_WEST := -80.0
const FRONT_EAST := 105.0
const FRONT_DRIFT := 0.35
## Where on the front the tribes come at the players: this far beyond it, near someone.
const TRIBE_NEAR := 22.0
const TRIBE_FAR := 46.0
## The tribes' warbands, by the minute they land; their champions come CHAMPION_AFTER later.
const WARBANDS := [{"at": 60.0, "tribe": "vael", "champion": "harbourmaster"}, {"at": 120.0, "tribe": "selva", "champion": "selva_master"},
	{"at": 180.0, "tribe": "thalys", "champion": "polemarch"}, {"at": 240.0, "tribe": "fonta", "champion": "hierophant"}]
const CHAMPION_AFTER := 60.0
const TRIBE_NAMES := {"vael": "The drowned of Port Vael", "selva": "Selvaria's Hunt", "thalys": "The feast-folk of Thalys", "fonta": "Fontanova's cult"}
const TRIBE_SHORE := {"vael": Vector3(150, 0, 24), "selva": Vector3(136, 0, -56), "thalys": Vector3(64, 0, -118), "fonta": Vector3(118, 0, 88)}
## Who each tribe sends, and how often (weights). The vanguard is there from the start.
const TRIBE_KINDS := {
	"vanguard": {"drowned_sailor": 3.0, "cult_worshipper": 3.0, "mutant_bee": 1.5},
	"vael": {"drowned_sailor": 5.0, "press_gang": 1.5, "barnacle_brute": 1.0, "brine_hound": 2.0},
	"selva": {"trophy_thrall": 4.0, "selva_archer": 1.5, "selva_beater": 1.5, "bloodtick": 0.0},
	"thalys": {"pipburst": 3.5, "ovenback": 1.6, "pepperwing": 1.2},
	"fonta": {"cult_worshipper": 3.0, "cult_guardian": 2.0, "cult_priest": 1.2, "mutant_wasp": 1.2, "battle_ostrich": 0.6},
}
## What the night says at each toll of the Carillon (the minute it strikes).
const ACTS := {1: "[objective]The Carillon strikes one[/objective]\nPort Vael's drowned come up from the harbour",
	2: "[objective]The Carillon strikes two[/objective]\nSelvaria's Hunt lands in the north-east",
	3: "[objective]The Carillon strikes three[/objective]\nThalys' feast-folk land in the north",
	4: "[objective]The Carillon strikes four[/objective]\nFontanova's cult climbs from the south",
	10: "[objective]The Carillon strikes ten[/objective]\nThe Armada falls back to the Crown",
	11: "[objective]The Carillon strikes eleven[/objective]\nRing every bell until dawn"}
const FALL_BACK_AT := 600.0 # 10:00: the front is drawn back to the Crown, before the Carillon's door (east)
const FALL_BACK_TO := 44.0
## The Brass Armada's soldiers near the players: how many at once by difficulty, one more for each other
## player, and how often one musters while there are fewer.
const ARMADA_NEAR := [4, 5, 6] # (Mario, 21 Dec: "less allies")
const ARMADA_MOST := 8
const ARMADA_EVERY := 3.5
const GUARDS := 1 # of the Armada posted at each ringing tower; the rest roam (Mario: "allies must roam")
const ARMADA_HUNT := 60.0 # how far a roaming soldier goes after the tribes it hears of
const DROP_FALL := 4.5 # m/s: a soldier coming down under a canopy from an airship
const DROP_GLIDE := 7.0 # m/s across, as it steers for its landing
const ARMADA_ORDER := ["armada_musketeer", "armada_halberdier", "armada_musketeer", "steam_grenadier", "armada_halberdier", "armada_bellringer"]
const ARMADA_BEHIND := 5.0 # how far behind the front (west) they hold their line
## The gunships: how often each fires, how long its target is marked first, its shells.
const BROADSIDE_EVERY := 22.0
const BROADSIDE_REACH := 75.0 # how far from under it a gunship looks for a target
const BRASS := Color(0.95, 0.66, 0.25)
## The Arrival (Mario: by merchant ship): every phone's player starts on the merchant ship's deck, out
## at sea; it sails into Founders' Cove and runs aground at ARRIVAL_GROUND. Anyone still aboard at
## ARRIVAL_ASHORE is set down on the cove's beach (its start spots). No tribe rises before the ship grounds.
const ARRIVAL_GROUND := 15.0
const ARRIVAL_ASHORE := 19.0
const MERCHANT_FROM := Vector3(-224, 2.0, 252)
const MERCHANT_TURN := Vector3(-132, 2.0, 214)
const MERCHANT_AGROUND := Vector3(-110, 1.6, 112)
const KINGS_STAIR_FOOT := Vector3(-88, 4, 46) # where the way up from the cove begins (CampanaRoads)
## The ferries (Mario, 21 Dec: "an airship to jump in every 30 s, and one some 15 s after the ship
## reaches the beach"): FERRIES, airships of the Armada that carry the players, each on the same loop
## FERRY_LOOP long, one FERRY_GAP behind another, kept by the clock (ferry_at). Each loop: it hangs low
## over Founders' Cove's beach with its rope ladder down (phase 0 to FERRY_HOVER: walk into the ladder to
## climb aboard), climbs over the Temple Court, round the Crown east and north past the Carillon's
## belfry and west to the Mooring Fields, moors at the Boarding Stage (FERRY_STAGE_AT, FERRY_MOORED: walk
## on), and comes back by the Fountain of Bells and the west of the Lower Ring to the cove. So at each of
## the two stops a ferry waits every FERRY_GAP. The first, Vespers, hangs over the cove from FERRY_START.
## Anyone aboard can leap off anywhere: a canopy opens.
const FERRIES := ["Vespers", "Nones", "Terce"]
## Campanara's own fighters: what they say and do is told on screen (Director.enemy_banner); the
## other islands' are not.
const NATIVE := ["kite_raider", "bell_silencer", "godsbreaker_ram"]
const FERRY_LOOP := 90.0
const FERRY_GAP := 30.0
const FERRY_START := 31.0
const FERRY_HOVER := 10.0
const FERRY_STAGE_AT := 55.0
const FERRY_MOORED := 10.0
const COVE_HOVER := Vector3(-86, 0, 76) # over the beach (its height: the ground's there and LOW_HOVER)
const FERRY_KEYS := [[0.0, "cove"], [10.0, "cove"], [15.0, "cove+"], [23.0, Vector3(-10, 52, 46)], [30.0, Vector3(40, 82, 4)],
	[36.0, Vector3(44, 100, -40)], [42.0, Vector3(-20, 96, -70)], [48.0, Vector3(-80, 70, -50)], [53.0, "stage+"], [55.0, "stage"],
	[65.0, "stage"], [70.0, "stage++"], [77.0, Vector3(-60, 50, 10)], [84.0, Vector3(-60, 30, 70)], [88.0, "cove+"], [90.0, "cove"]]
const LOW_HOVER := 7.6 # how high its deck is over the ground when it comes low: the ladder's foot just over a head
const CLIMB_TIME := 2.5
## The Fall of Compline (6:00): it trails smoke from SMOKE_AT, and at FALL_AT comes down in flames on
## the Founders' Quarter's east (CRASH_SITE) over FALL_TIME; its wreck lies burning there from then on, a place to
## hold, the tribes near it shattered (CRASH_REACH, CRASH_DAMAGE). The same on every phone, by the clock.
const SMOKE_AT := 330.0
const FALL_AT := 360.0
const FALL_TIME := 7.0
const CRASH_SITE := Vector3(64, 0, -40)
const CRASH_REACH := 14.0
## The gunships' circles: Matins over the west, Compline over the east, both clear of the Carillon.
const MATINS_ORBIT := Vector3(-80, 92, 14)
const COMPLINE_ORBIT := Vector3(96, 82, -6)
const CRASH_DAMAGE := 400.0
## Lauds, the flagship, comes out of the west at LAUDS_AT (10:30) and holds over the Carillon; its
## broadsides clear the cathedral's square (LAUDS_EVERY).
const LAUDS_AT := 630.0
const LAUDS_IN := 22.0
const LAUDS_EVERY := 9.0
const CANOPY_HIGH := 4.0 # someone leaving a deck higher than this over the ground has a canopy open
const CANOPY_FALL := 3.2 # how fast a canopy comes down
const DECK_WALK := 4.0

var world: World
var ringing: Array[bool] = []
var progress := PackedFloat32Array() # a silent tower's rope: how far it has been rung, 0 to 1
var front_x := FRONT_START
var ships: Array[Airship] = []
var _send := 0.0
var _sent := ""
var _bells: Array[Node3D] = []
var _swing: Array[float] = []
var _peal_due := PackedFloat32Array()
var _hands: Array[Dictionary] = [] # per clock face: {"hour": Node3D, "minute": Node3D}
var _jacks: Array[Node3D] = []
var _great_bell: Node3D
var _minute_bell: Node3D
var _jack_strike := 0.0
var _toll := -1 # the last minute the Carillon struck
var _arrived := {}
var _champions := {}
var _muster := 2.0
var _muster_turn := 0
var _next_broadside := PackedFloat32Array()
var barrages: Array[CommandField] = [] # the gunships' barrages under way
var _mark_mesh: Mesh
var _bursts: Array[Dictionary] = [] # shell bursts fading: {"node", "left"}
var _burst_material: StandardMaterial3D
var ringing_here := -1 # the tower this phone's player is ringing, or -1
var vespers: Airship # the first ferry (FERRIES), also in `ferries`
var ferries: Array[Airship] = []
var merchant: Airship
var _ferry_points: Array[Vector3] = []
var _ferry_times := PackedFloat32Array()
var lauds: Airship
var _placed_aboard := false
var _smoke: Array[MeshInstance3D] = []
var _smoke_i := 0
var _smoke_t := 0.0
var _smoke_material: StandardMaterial3D
var _crashed := false
var _wreck: Node3D
var _horn_blown := false
var _pealed := false
var _next_lauds := LAUDS_AT + 4.0
var far: FarBattle
var _set_ashore := false
var _ship_clock := -1.0
var _beacons: Array[MeshInstance3D] = []
var _lifts: Array[Dictionary] = [] # {"body", "weight", "gates", "foot", "basis", "rise", "phase", "at_rest"}
var _zones: Array[MeshInstance3D] = [] # the glowing ring at each tower's rope: where to stand to ring it
var _flash := PackedFloat32Array() # a beacon flaring, the moment its tower rings
var _next_retake := RETAKE_FROM
var _elite_next := 0
var _elite_tower := -1
var _stage_zone: MeshInstance3D
var _cove_zone: MeshInstance3D
var blessed := false # this phone's player stands by a ringing bell
var in_sanctuary := false


func _init(owner_world: World) -> void:
	world = owner_world
	name = "CampanaWar"
	process_physics_priority = -10
	for i in TOWERS:
		ringing.append(RINGING_AT_START[i] or world.aided(IslandAid.GUILD, 4))
		_swing.append(0.0)
	progress.resize(TOWERS)
	_peal_due.resize(TOWERS)
	for i in TOWERS:
		_peal_due[i] = PEAL_EVERY * (0.4 + 0.15 * i)
	_flash.resize(TOWERS)
	_next_broadside.resize(2)
	_next_broadside[0] = 9.0
	_next_broadside[1] = 9.0 + BROADSIDE_EVERY * 0.5


func _ready() -> void:
	_build_bells()
	_build_zones()
	_build_clock()
	_build_ships()
	_build_lifts()


func _elapsed() -> float:
	return world.director.elapsed if world.director else 0.0


func _deciding() -> bool:
	return not Net.active() or Net.is_host()


func _running() -> bool:
	return world.director != null and world.director.running


## A tower by its number ({} if the map has none).
func tower(i: int) -> Dictionary:
	for t: Dictionary in world.campana_towers:
		if int(t["index"]) == i:
			return t
	return {}


func ringing_count() -> int:
	var n := 0
	for r in ringing:
		if r:
			n += 1
	return n


# --- The bells, the clock and the jacquemarts -------------------------------------------------------

func _build_bells() -> void:
	for i in TOWERS:
		var t := tower(i)
		var bell := MeshInstance3D.new()
		bell.mesh = CampanaCity.god_bell_mesh(str(t.get("god", "founders")), 1.3)
		bell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bell.position = t.get("bell_at", Vector3(0, -100, 0))
		bell.rotation.y = float(t.get("yaw", 0.0))
		world.add_child(bell)
		_bells.append(bell)
		# Its beacon: a column of light standing over the belfry, seen from anywhere on the island:
		# red while the tower is silent (go and ring it), gold while it rings.
		var beacon := MeshInstance3D.new()
		var column := CylinderMesh.new()
		column.top_radius = 0.15
		column.bottom_radius = 0.9
		column.height = BEACON_HIGH
		column.radial_segments = 8
		column.rings = 1
		column.cap_top = false
		column.cap_bottom = false
		beacon.mesh = column
		beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beacon.position = t.get("bell_at", Vector3(0, -100, 0)) + Vector3.UP * (7.0 + BEACON_HIGH * 0.5)
		world.add_child(beacon)
		_beacons.append(beacon)
	if world.carillon.is_empty():
		return
	_great_bell = MeshInstance3D.new()
	(_great_bell as MeshInstance3D).mesh = CampanaBuilder.bell_mesh(2.6, CampanaBuilder.BRONZE.lightened(0.05))
	_great_bell.position = world.carillon["great_bell"]
	_great_bell.rotation.y = float(world.carillon["yaw"])
	world.add_child(_great_bell)
	_minute_bell = MeshInstance3D.new()
	(_minute_bell as MeshInstance3D).mesh = CampanaBuilder.bell_mesh(0.7, CampanaBuilder.BRASS)
	_minute_bell.position = world.carillon["minute_bell"]
	_minute_bell.rotation.y = float(world.carillon["yaw"])
	world.add_child(_minute_bell)


## The four dials' hands and the two jacquemarts: bronze figures, one each side of the minute bell, a
## hammer in their hands, that turn and strike it at every minute.
func _build_clock() -> void:
	if world.carillon.is_empty():
		return
	var hour := LowPoly.new()
	hour.box(Vector3(0, 0.55, 0), Vector3(0.18, 1.1, 0.06), CampanaBuilder.IRON)
	hour.prism(Vector3(0, 1.1, 0), Vector3(0, 1.35, 0), 0.14, 0.0, 4, CampanaBuilder.IRON)
	var hour_mesh := hour.commit()
	var minute := LowPoly.new()
	minute.box(Vector3(0, 0.8, 0), Vector3(0.1, 1.6, 0.05), CampanaBuilder.IRON)
	minute.prism(Vector3(0, 1.6, 0), Vector3(0, 1.85, 0), 0.1, 0.0, 4, CampanaBuilder.IRON)
	minute.prism(Vector3(0, 0, -0.05), Vector3(0, 0, 0.08), 0.12, 0.12, 8, CampanaBuilder.BRASS)
	var minute_mesh := minute.commit()
	for face: Dictionary in world.carillon["faces"]:
		var out: Vector3 = face["out"]
		var frame := Node3D.new()
		frame.position = face["at"]
		frame.basis = Basis.looking_at(-out, Vector3.UP)
		world.add_child(frame)
		var h := MeshInstance3D.new()
		h.mesh = hour_mesh
		h.position.z = 0.02
		frame.add_child(h)
		var m := MeshInstance3D.new()
		m.mesh = minute_mesh
		m.position.z = 0.06
		frame.add_child(m)
		_hands.append({"hour": h, "minute": m})
	var jack_mesh := _jack_mesh()
	var jacks: Array = world.carillon["jacks"]
	for k in jacks.size():
		var j := MeshInstance3D.new()
		j.mesh = jack_mesh
		j.position = jacks[k]
		j.rotation.y = float(world.carillon["yaw"]) + (0.35 if k == 0 else -0.35)
		world.add_child(j)
		_jacks.append(j)


## A jacquemart: a bronze man-at-arms in a morion, a hammer raised in his hands.
static func _jack_mesh() -> Mesh:
	var l := LowPoly.new()
	var bronze := CampanaBuilder.BRONZE.lightened(0.1)
	l.prism(Vector3(0, 0, 0), Vector3(0, 0.9, 0), 0.22, 0.26, 8, bronze.darkened(0.1))
	l.prism(Vector3(0, 0.9, 0), Vector3(0, 1.5, 0), 0.3, 0.24, 8, bronze)
	l.ovoid(Vector3(0, 1.72, 0), Vector3(0.18, 0.2, 0.18), bronze, bronze.darkened(0.2), 4, 8)
	l.prism(Vector3(0, 1.82, 0), Vector3(0, 1.9, 0), 0.3, 0.3, 10, CampanaBuilder.BRASS)
	l.prism(Vector3(0, 1.9, 0), Vector3(0, 2.05, 0), 0.16, 0.04, 8, CampanaBuilder.BRASS)
	l.prism(Vector3(0, 1.35, 0.1), Vector3(0, 1.75, 0.55), 0.05, 0.05, 4, CampanaBuilder.OAK_DARK)
	l.box(Vector3(0, 1.8, 0.6), Vector3(0.28, 0.16, 0.16), CampanaBuilder.IRON)
	return l.commit()


func _tick_clock(delta: float) -> void:
	var elapsed := _elapsed()
	# The hands keep the night: the night is twelve hours on the dial, from midnight at the start to
	# dawn at its end (the hour hand goes once round, the minute hand twelve times).
	var length := maxf(1.0, world.director.match_length() if world.director else 600.0)
	var f := clampf(elapsed / length, 0.0, 1.0)
	for h: Dictionary in _hands:
		(h["hour"] as Node3D).rotation.z = -f * TAU
		(h["minute"] as Node3D).rotation.z = -f * TAU * 12.0
	# The jacquemarts strike at every minute; between, they stand still.
	var minute := int(elapsed / 60.0)
	if _running() and minute != _toll and minute > 0:
		_toll = minute
		_jack_strike = 1.6
		if _minute_bell:
			if world.player:
				Sfx.play_at("campana_toll", _minute_bell.global_position, world._player_camera_position(), 8.0)
			_swing_bell(_minute_bell, 1.0)
			if _great_bell:
				_swing_bell(_great_bell, 0.7)
		if _deciding() and ACTS.has(minute):
			world.director.show_banner(ACTS[minute], 5.0)
	if _jack_strike > 0.0:
		_jack_strike -= delta
		for k in _jacks.size():
			var phase := clampf((1.6 - _jack_strike) / 1.6, 0.0, 1.0)
			var swing := sin(phase * PI * 2.0) * 0.55 * (1.0 if k == 0 else -1.0)
			_jacks[k].rotation.x = -absf(swing)


func _swing_bell(bell: Node3D, strength: float) -> void:
	bell.set_meta("swing", strength)
	bell.set_meta("swing_t", 0.0)


const BEACON_HIGH := 46.0
static var _beacon_mats := {}


static func beacon_material(silent: bool) -> StandardMaterial3D:
	if not _beacon_mats.has(silent):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = Color(1.0, 0.22, 0.14, 0.32) if silent else Color(1.0, 0.72, 0.3, 0.16)
		_beacon_mats[silent] = m
	return _beacon_mats[silent]


func _tick_bells(delta: float) -> void:
	for i in _beacons.size():
		_beacons[i].material_override = beacon_material(not ringing[i])
		if _flash[i] > 0.0:
			_flash[i] = maxf(0.0, _flash[i] - delta)
		_beacons[i].scale = Vector3(1.0 + _flash[i] * 2.5, 1.0, 1.0 + _flash[i] * 2.5)
	_tick_zones()
	var all: Array[Node3D] = []
	all.append_array(_bells)
	if _great_bell: all.append(_great_bell)
	if _minute_bell: all.append(_minute_bell)
	for i in all.size():
		var bell := all[i]
		if i < _bells.size():
			# A ringing tower's bell keeps swinging; a silent one hangs still, muffled.
			if ringing[i] and not bell.has_meta("swing"):
				_swing_bell(bell, 0.55)
		if not bell.has_meta("swing"):
			continue
		var t: float = float(bell.get_meta("swing_t")) + delta
		bell.set_meta("swing_t", t)
		var strength: float = bell.get_meta("swing")
		var decay := exp(-t * 0.35)
		bell.rotation.x = sin(t * 2.4) * 0.9 * strength * decay
		if decay < 0.08:
			bell.remove_meta("swing")
			bell.rotation.x = 0.0


# --- Each frame -----------------------------------------------------------------------------------

## The ships and the lifts move in the physics step, before anyone standing on them (process_physics
## priority), by a clock that runs smoothly with it: the night's clock goes on in frames, which would
## make a deck jerk under its riders whenever frames and steps fall out of time (Mario: "the boat's
## movement is odd"). It follows the night's clock, and jumps with it only when that jumps.
func _physics_process(delta: float) -> void:
	var target := _elapsed()
	if _ship_clock < 0.0 or absf(target - _ship_clock) > 0.6:
		_ship_clock = target
	elif world.director and world.director.running:
		_ship_clock += delta
		_ship_clock = lerpf(_ship_clock, target, 0.03)
	else:
		_ship_clock = target
	for f in ferries.size():
		ferries[f].ladder_down = ladder_down_at(ferry_phase(f, _ship_clock))
	for ship in ships:
		ship.place_at(_ship_clock, delta)
	_tick_lifts(_ship_clock)


## The clock the ships and lifts keep (the night's, smoothed into the physics step).
func ship_clock() -> float:
	return _ship_clock if _ship_clock >= 0.0 else _elapsed()


func _process(delta: float) -> void:
	_tick_clock(delta)
	_tick_bells(delta)
	var elapsed := _elapsed()
	_tick_arrival(elapsed)
	_tick_own_canopy()
	_tick_compline(elapsed, delta)
	_tick_lauds(elapsed)
	_tick_kites()
	_tick_bursts(delta)
	if not _running():
		return
	ringing_here = _ringing_by(world.player) if world.player else -1
	_tick_blessing(delta)
	if _deciding():
		_tick_retakes(elapsed)
		_tick_ropes(delta)
		_tick_peals(delta)
		_tick_front(delta, elapsed)
		_tick_broadsides(elapsed)
		_tick_swivels(delta)
		_tick_muster(delta)
		_send -= delta
		var state := _state_key()
		if _send <= 0.0 or state != _sent:
			_send = SEND_EVERY
			_sent = state
			if Net.is_host():
				Net.campana_state(_ring_bits(), progress, front_x)


func _state_key() -> String:
	return "%d" % _ring_bits()


func _ring_bits() -> int:
	var bits := 0
	for i in TOWERS:
		if ringing[i]:
			bits |= 1 << i
	return bits


## What the host says: which towers ring, how far each rope has been rung, and where the front is.
func follow(bits: int, ropes: PackedFloat32Array, front: float) -> void:
	for i in TOWERS:
		var now := bits & (1 << i) != 0
		if now != ringing[i]:
			ringing[i] = now
			if now:
				_peal_fx(i)
				_rung(i)
	if ropes.size() == TOWERS:
		progress = ropes
	front_x = front


# --- Ringing and silencing --------------------------------------------------------------------------

## The tower whose rope this player stands at, or -1.
func _ringing_by(p: Target) -> int:
	if p == null or (p is Player and (p as Player).dead):
		return -1
	for t: Dictionary in world.campana_towers:
		var rope: Vector3 = t["rope_at"]
		if Vector2(p.global_position.x - rope.x, p.global_position.z - rope.z).length() <= RING_REACH and absf(p.global_position.y - rope.y) < 3.0:
			return int(t["index"])
	return -1


## Whether one of the tribes stands within RING_CLEAR of a tower's rope.
func threatened(i: int) -> bool:
	var t := tower(i)
	if t.is_empty():
		return true
	var rope: Vector3 = t["rope_at"]
	for z: Zombie in world.zombies:
		if z.is_alive() and not z.flies and Vector2(z.position.x - rope.x, z.position.z - rope.z).length() < RING_CLEAR:
			return true
	return false


func _tick_ropes(delta: float) -> void:
	var ringers := PackedInt32Array()
	ringers.resize(TOWERS)
	for p: Target in world.players:
		var i := _ringing_by(p)
		if i >= 0 and not (p is Avatar and (p as Avatar).dead):
			ringers[i] += 1
	for a: Ally in world.allies:
		if a.kind == "armada_bellringer" and not a.dead:
			var i := _ringing_by(a)
			if i >= 0:
				ringers[i] += 1
	for i in TOWERS:
		if ringing[i]:
			# A ringing tower: its rope being cut by a warband at it, if nobody stands by it to stop them.
			var cutters := cutters_at(i)
			if cutters > 0 and not defended(i):
				progress[i] = minf(1.0, progress[i] + delta * mini(cutters, RING_MOST) / RETAKE_TIME)
				if progress[i] >= 1.0:
					silence(i, true)
			elif progress[i] > 0.0:
				progress[i] = maxf(0.0, progress[i] - delta * RING_FADE * 2.0)
			continue
		if ringers[i] > 0 and not threatened(i) and not CampanaMind.muffled_by_living(world, i):
			progress[i] = minf(1.0, progress[i] + delta * mini(ringers[i], RING_MOST) / (IslandAid.RING_SECONDS if world.aided(IslandAid.GUILD) else RING_TIME))
			if progress[i] >= 1.0:
				ring(i)
		elif progress[i] > 0.0:
			progress[i] = maxf(0.0, progress[i] - delta * RING_FADE)


## A tower rings again: its first peal at once, and every phone told.
func ring(i: int) -> void:
	if ringing[i]:
		return
	ringing[i] = true
	progress[i] = 0.0
	_peal_due[i] = PEAL_EVERY
	_peal(i)
	_rung(i)
	world.director.show_banner("[objective]%s rings![/objective]\nThe Armada musters there, the gunships fire" % short_name(i), 3.5)
	# What it is worth, decided here: a squad of the Armada at its foot, a barrage on the tribes round it.
	for k in MUSTER_ON_RING + (IslandAid.MORE_MUSTER if world.aided(IslandAid.GUILD, 2) else 0):
		_muster_at(i, ARMADA_ORDER[(_muster_turn + k) % 3])
	_barrage(i)


## A tower falls silent: its bell muffled by a Bell-Silencer.
func silence(i: int, cut := false) -> void:
	if not ringing[i]:
		return
	ringing[i] = false
	progress[i] = 0.0
	for z: Zombie in world.zombies:
		if z.campana_rope == i:
			z.campana_rope = -1 # done: back to the fight
	if _bells.size() > i:
		_bells[i].remove_meta("swing")
		_bells[i].rotation.x = 0.0
	var t := tower(i)
	if not t.is_empty():
		world.sfx_at("campana_muffled", t["bell_at"], 2.0)
	if cut:
		world.director.show_banner("[danger]The tribes cut %s's rope![/danger]\nRing it again to take it back" % short_name(i), 3.5)
	else:
		world.director.show_banner("[danger]%s falls silent[/danger]\nKill its Silencer, then ring it" % short_name(i), 3.5)


func _tick_peals(delta: float) -> void:
	for i in TOWERS:
		if not ringing[i]:
			continue
		_peal_due[i] -= delta
		if _peal_due[i] <= 0.0:
			_peal_due[i] = PEAL_EVERY
			_peal(i)


## A peal: the tribes round the tower's foot staggered, the bell swung, its sound across the island.
func _peal(i: int) -> void:
	var t := tower(i)
	if t.is_empty():
		return
	var foot: Vector3 = t["at"]
	world.stun_around(foot + Vector3.UP * 0.5, PEAL_REACH, PEAL_STUN)
	_peal_fx(i)
	if Net.is_host():
		Net.campana_peal(i)


## What a peal looks and sounds like, on every phone.
func _peal_fx(i: int) -> void:
	var t := tower(i)
	if t.is_empty():
		return
	if _bells.size() > i:
		_swing_bell(_bells[i], 1.0)
	if world.player:
		Sfx.play_at("campana_peal", t["bell_at"], world._player_camera_position(), 6.0)


## A tower's short name, for banners and chips: "Thaleon", "the Founders' Bell".
static func short_name(i: int) -> String:
	var name: String = TOWER_NAMES[i]
	return name.trim_prefix("Bell of ") if name.begins_with("Bell of ") else "the " + name


## A tower rung, on every phone: its beacon flares, its bell swings hard, a peal over the island; whoever
## rang it (this phone's player, at its rope) is paid.
func _rung(i: int) -> void:
	_flash[i] = 1.2
	if _bells.size() > i:
		_swing_bell(_bells[i], 1.6)
	var t := tower(i)
	if t.is_empty():
		return
	var me := world.player
	if me == null:
		return
	Sfx.play_at("campana_peal", t["bell_at"], world._player_camera_position(), 10.0)
	world.show_ring(t["rope_at"] + Vector3.UP * 0.2, RING_REACH * 3.0, BRASS)
	var rope: Vector3 = t["rope_at"]
	if not me.dead and Vector2(me.global_position.x - rope.x, me.global_position.z - rope.z).length() <= RING_REACH + 1.5:
		if Game.mode != Game.Mode.SANDBOX:
			Game.doubloons += RING_DOUBLOONS
			Game.save_soon()
		me.add_xp(RING_XP)
		me.say("You rang %s!\n[objective]+%d doubloons, +%d XP[/objective]" % [short_name(i), RING_DOUBLOONS, RING_XP])


## The gunship nearest a tower just rung shells the tribes round its foot (on the deciding phone).
func _barrage(i: int) -> void:
	var t := tower(i)
	if t.is_empty():
		return
	var foot: Vector3 = t["at"]
	var best := -1
	for s in ships.size():
		var ship := ships[s]
		if ship in ferries or ship == merchant or ship.fallen or not ship.visible:
			continue
		if best < 0 or ship.global_position.distance_to(foot) < ships[best].global_position.distance_to(foot):
			best = s
	if best < 0:
		return
	# Its barrage on the thickest knot of the tribes round the tower (or on its foot, if none yet).
	var target := Vector3.INF
	var best_n := 0
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.flies or Vector2(z.position.x - foot.x, z.position.z - foot.z).length() > RALLY_REACH:
			continue
		var n := 0
		for other: Zombie in world.zombies:
			if other.is_alive() and not other.flies and other.position.distance_to(z.position) < CommanderKit.BARRAGE_RADIUS * 0.6:
				n += 1
		if n > best_n:
			best_n = n
			target = z.position
	if target == Vector3.INF:
		return
	_next_broadside[mini(best, _next_broadside.size() - 1)] = _elapsed() + _broadside_every()
	_fire_barrage(best, target)


## How many of a warband stand at a ringing tower's rope, cutting it.
func cutters_at(i: int) -> int:
	var t := tower(i)
	if t.is_empty():
		return 0
	var rope: Vector3 = t["rope_at"]
	var n := 0
	for z: Zombie in world.zombies:
		if z.campana_rope == i and z.campana_cut and z.is_alive() and Vector2(z.position.x - rope.x, z.position.z - rope.z).length() <= RING_REACH + 0.8:
			n += 1
	return n


## Whether anyone of ours stands by a tower's rope: a player, or a soldier of the Armada.
func defended(i: int) -> bool:
	var t := tower(i)
	if t.is_empty():
		return false
	var rope: Vector3 = t["rope_at"]
	for p: Target in world.players:
		if not (p is Player and (p as Player).dead) and not (p is Avatar and (p as Avatar).dead) and p.global_position.distance_to(rope) < RING_CLEAR:
			return true
	for a: Ally in world.allies:
		if a.kind in Ally.ARMADA and not a.dead and a.global_position.distance_to(rope) < RING_CLEAR:
			return true
	return false


## How much stronger the tribes are, for every silent bell (Zombie.spawn).
func tribe_might() -> float:
	return 1.0 + SILENT_MIGHT * (TOWERS - ringing_count())


## Warbands sent to take ringing towers back, and the elite assaults (on the deciding phone).
func _tick_retakes(elapsed: float) -> void:
	if not tribes_landed():
		return
	if _elite_next < ELITE_AT.size():
		var at: float = ELITE_AT[_elite_next]
		if _elite_tower < 0 and elapsed >= at - ELITE_WARN:
			_elite_tower = _retake_choice(true)
			if _elite_tower >= 0:
				world.director.show_banner("[danger]Elite assault in %d s![/danger]\nChampions march on %s" % [roundi(ELITE_WARN), short_name(_elite_tower)], 4.0)
			else:
				_elite_next += 1 # nothing rings to take: no assault
		elif _elite_tower >= 0 and elapsed >= at:
			var i := _elite_tower if ringing[_elite_tower] else _retake_choice(true)
			if i >= 0:
				_send_party(i, ELITE_PARTY + world.players.size() - 1, true)
				world.director.show_banner("[danger]The elite assault on %s![/danger]\nHold its rope" % short_name(i), 3.5)
			_elite_tower = -1
			_elite_next += 1
			_next_retake = maxf(_next_retake, elapsed + RETAKE_EVERY * 0.5)
			return
	if elapsed >= _next_retake:
		_next_retake = elapsed + RETAKE_EVERY
		var i := _retake_choice(false)
		if i >= 0:
			_send_party(i, RETAKE_PARTY + world.players.size() - 1, false)
			world.director.show_banner("[danger]A warband marches on %s[/danger]\nStand at its rope to stop them" % short_name(i), 3.5)


## Which ringing tower the tribes go for: one no warband is already at, the furthest from the players.
func _retake_choice(any: bool) -> int:
	var best := -1
	var best_d := -1.0
	for i in TOWERS:
		if not ringing[i]:
			continue
		if not any and world.zombies.any(func(z: Zombie) -> bool: return z.campana_rope == i and z.campana_cut and z.is_alive()):
			continue
		var foot: Vector3 = tower(i).get("at", Vector3.ZERO)
		var near := INF
		for p: Target in world.players:
			near = minf(near, p.global_position.distance_to(foot))
		if near > best_d:
			best_d = near
			best = i
	return best


## A warband rising RETAKE_FAR from a tower, on the tribes' side of it, sent for its rope.
func _send_party(i: int, n: int, elite: bool) -> void:
	var t := tower(i)
	if t.is_empty():
		return
	var rope: Vector3 = t["rope_at"]
	var from := Vector3(1, 0, 0).rotated(Vector3.UP, randf_range(-1.0, 1.0))
	for k in n:
		var kind := pick_roamer()
		if kind in CampanaMind.KINDS:
			kind = "drowned_sailor"
		# On the tower's own tier, so the march is a march and not a climb round half the mountain.
		var level := func(p: Vector3) -> bool: return absf(world.terrain.height(p.x, p.z) - rope.y) < 3.0
		var at := world.spawn_point_near(rope + from * RETAKE_FAR, 0.0, 8.0, level)
		if at == Vector3.INF:
			at = world.spawn_point_near(rope, RETAKE_FAR * 0.5, RETAKE_FAR * 1.2, level)
		if at == Vector3.INF:
			at = world.spawn_point_near(rope, RETAKE_FAR * 0.6, RETAKE_FAR * 1.2, func(p: Vector3) -> bool: return world.terrain.height(p.x, p.z) > 0.6)
		if at == Vector3.INF or not world.spawn_zombie(kind, at):
			continue
		var z: Zombie = world.zombies.back()
		z.campana_rope = i
		z.campana_cut = true
		if elite and k < ELITE_PARTY:
			z.make_elite(ELITE_HP, ELITE_DAMAGE)
			if Net.is_host():
				Net.campana_elite(z)


## Raids: of the tribes that rise, RAID_SHARE are sent against a ringing bell, where the Armada holds it,
## rather than at the players: the war is fought all over the island, not only round you.
const RAID_SHARE := 0.45
const RAID_FIGHT := 9.0 # a raider fights what comes this near on its way
const RAID_ARRIVED := 8.0


## Whether one of the tribes is in a fight with the Armada (a soldier within ARMADA_SIGHT of it): kept on
## the island however far from the players (Director._clear_far_zombies).
func fighting_armada(z: Zombie) -> bool:
	for a: Ally in world.allies:
		if a.kind in Ally.ARMADA and not a.dead and a.global_position.distance_to(z.position) < ARMADA_SIGHT:
			return true
	return false


## Where a raid rises (RETAKE_FAR from a ringing bell, on its tier), and the bell; [INF, -1] if none.
func raid_spot() -> Array:
	var bells: Array[int] = []
	for i in TOWERS:
		if ringing[i]:
			bells.append(i)
	if bells.is_empty() or not tribes_landed():
		return [Vector3.INF, -1]
	var i: int = bells[randi() % bells.size()]
	var rope: Vector3 = tower(i)["rope_at"]
	var level := func(p: Vector3) -> bool: return absf(world.terrain.height(p.x, p.z) - rope.y) < 3.0
	var from := Vector3(1, 0, 0).rotated(Vector3.UP, randf_range(-1.4, 1.4))
	var at := world.spawn_point_near(rope + from * RETAKE_FAR, 0.0, 10.0, level)
	if at == Vector3.INF:
		at = world.spawn_point_near(rope, RETAKE_FAR * 0.5, RETAKE_FAR * 1.3, level)
	# Never in sight of a player close by: the tribes come over the walls, they do not appear.
	for p: Target in world.players:
		if at != Vector3.INF and p.global_position.distance_to(at) < TRIBE_NEAR:
			return [Vector3.INF, -1]
	return [at, i]


## A warband's fighter on its way to a ringing tower's rope (Zombie, on the deciding phone): it walks
## there by the paths, fights only what stands right in its way, and at the rope stands cutting it
## (CampanaWar._tick_ropes). False when it should fight as usual instead.
func tick_retaker(z: Zombie, target: Target, dist: float, delta: float) -> bool:
	var i := z.campana_rope
	if i < 0 or i >= TOWERS or not ringing[i]:
		z.campana_rope = -1
		return false
	if target and dist < (3.0 if z.campana_cut else RAID_FIGHT) and absf(target.global_position.y - z.position.y) < 2.0:
		return false
	var rope: Vector3 = tower(i)["rope_at"]
	var to := rope - z.position
	to.y = 0.0
	if not z.campana_cut and to.length() < RAID_ARRIVED:
		z.campana_rope = -1 # a raid at the bell: it fights whoever is there, as anywhere
		return false
	if to.length() > RING_REACH * 0.7:
		z._hold = false
		z._marching = true # (at a run, not a wander)
		if not z._has_goal or z._goal.distance_to(rope) > 1.0:
			z._set_goal(rope)
		z.state = Zombie.State.INVESTIGATE
		z._move(target, to, to.length(), delta)
	else:
		z._hold = true
		z._marching = false
		z.state = Zombie.State.INVESTIGATE
		z._move(target, to, to.length(), delta)
	return true


## This phone's own player: blessed by a ringing bell near them (healing, harder blows), or resting in the
## Temple Beneath's sanctuary.
func _tick_blessing(delta: float) -> void:
	var me := world.player
	blessed = false
	in_sanctuary = false
	if me == null or me.dead:
		return
	var at := me.global_position
	for t: Dictionary in world.campana_towers:
		var foot: Vector3 = t["at"]
		if ringing[int(t["index"])] and Vector2(at.x - foot.x, at.z - foot.z).length() < BLESS_REACH + (IslandAid.BLESS_FARTHER if world.aided(IslandAid.GUILD) else 0.0):
			blessed = true
			break
	if not world.campana_sanctuary.is_empty():
		var local: Vector3 = (world.campana_sanctuary["inverse"] as Transform3D) * at
		var half: Vector2 = world.campana_sanctuary["half"]
		in_sanctuary = absf(local.x) < half.x and absf(local.z) < half.y and absf(local.y) < 4.0
	var mend := (BLESS_HEAL if blessed else 0.0) + (SANCTUARY_HEAL if in_sanctuary else 0.0)
	if mend > 0.0:
		me.mending_left = 0.5
	if mend > 0.0 and me.hp < me.max_hp():
		me.hp = minf(me.max_hp(), me.hp + mend * delta)
	if blessed:
		for stat: String in ["melee_damage", "ranged_damage", "spell_damage"]:
			me.keep_buff("campana_bell_" + stat, stat, BLESS_DAMAGE, true)


# --- Where to stand: the rope's ring, and the Boarding Stage's --------------------------------------

func _zone_material() -> StandardMaterial3D:
	var m := _ring_material()
	m.albedo_color = Color(1.0, 0.3, 0.2, 0.6)
	return m


func _build_zones() -> void:
	for i in TOWERS:
		var t := tower(i)
		var ring := MeshInstance3D.new()
		ring.mesh = _ring_mesh()
		ring.material_override = _zone_material()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.position = t.get("rope_at", Vector3(0, -100, 0)) + Vector3.UP * 0.15
		ring.scale = Vector3.ONE * RING_REACH
		world.add_child(ring)
		_zones.append(ring)
	var stage := world.campana_stage
	_cove_zone = MeshInstance3D.new()
	_cove_zone.mesh = _ring_mesh()
	_cove_zone.material_override = _zone_material()
	_cove_zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cove_zone.position = Vector3(COVE_HOVER.x, world.ground_at(COVE_HOVER) + 0.12, COVE_HOVER.z)
	_cove_zone.scale = Vector3.ONE * 2.6
	world.add_child(_cove_zone)
	if stage.origin != Vector3.ZERO:
		_stage_zone = MeshInstance3D.new()
		_stage_zone.mesh = _ring_mesh()
		_stage_zone.material_override = _zone_material()
		_stage_zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stage_zone.position = stage.origin + Vector3.UP * 0.12
		_stage_zone.scale = Vector3.ONE * 2.6
		world.add_child(_stage_zone)


## Each rope's ring: red and pulsing while its tower is silent (stand in it to ring the bell), brighter
## gold as it is rung, a quiet gold while it rings, flashing red while a warband cuts it. The Boarding
## Stage's ring is gold while Vespers is moored there.
func _tick_zones() -> void:
	var pulse := 0.5 + 0.5 * sin(world.now * 4.0)
	for i in _zones.size():
		var m := _zones[i].material_override as StandardMaterial3D
		var p := progress[i] if i < progress.size() else 0.0
		if ringing[i] and p > 0.0:
			m.albedo_color = Color(1.0, 0.2, 0.12, 0.45 + 0.5 * pulse)
		elif ringing[i]:
			m.albedo_color = Color(BRASS, 0.22)
		elif p > 0.0:
			m.albedo_color = Color(BRASS.lerp(Color(1, 0.95, 0.7), p), 0.55 + 0.4 * p)
		else:
			m.albedo_color = Color(1.0, 0.3, 0.2, 0.35 + 0.45 * pulse)
		_zones[i].scale = Vector3.ONE * RING_REACH * (1.0 + (0.06 * pulse if not ringing[i] else 0.0))
	var t := ship_clock()
	if _stage_zone:
		_stage_zone.visible = float(next_boarding("stage", t)[0]) <= 0.0
		(_stage_zone.material_override as StandardMaterial3D).albedo_color = Color(BRASS, 0.3 + 0.4 * pulse)
	if _cove_zone:
		# Under the ladder while a ferry hangs over the beach: where to walk.
		var hanging := -1
		for f in ferries.size():
			if ferries[f].ladder_down:
				hanging = f
		_cove_zone.visible = hanging >= 0
		if hanging >= 0:
			var foot := ferries[hanging].deck_transform() * ferries[hanging].ladder_foot()
			_cove_zone.position = Vector3(foot.x, world.ground_at(foot) + 0.12, foot.z)
		(_cove_zone.material_override as StandardMaterial3D).albedo_color = Color(BRASS, 0.3 + 0.4 * pulse)


## How much harder the Armada strikes here: RALLY within RALLY_REACH of a ringing tower.
func rally_at(at: Vector3) -> float:
	for t: Dictionary in world.campana_towers:
		var i := int(t["index"])
		var foot: Vector3 = t["at"]
		if ringing[i] and Vector2(at.x - foot.x, at.z - foot.z).length() < RALLY_REACH:
			return RALLY
	return 1.0


# --- The front ---------------------------------------------------------------------------------------

func _tick_front(delta: float, elapsed: float) -> void:
	var drift := FRONT_DRIFT * (ringing_count() - TOWERS * 0.5)
	front_x = clampf(front_x + drift * delta, FRONT_WEST, FRONT_EAST)
	if elapsed >= FALL_BACK_AT and elapsed < FALL_BACK_AT + 60.0:
		front_x = lerpf(front_x, minf(front_x, FALL_BACK_TO), minf(1.0, delta * 0.2))


## Who of the tribes comes next: from the warbands that have landed.
func pick_roamer() -> String:
	var elapsed := _elapsed()
	var tribes: Array[String] = ["vanguard"]
	for band: Dictionary in WARBANDS:
		if elapsed >= float(band["at"]):
			tribes.append(str(band["tribe"]))
	# The newest warband comes most, while it is landing.
	var newest := tribes[tribes.size() - 1]
	var tribe := newest if randf() < 0.45 else tribes[randi() % tribes.size()]
	var kinds: Dictionary = TRIBE_KINDS[tribe]
	var total := 0.0
	for k: String in kinds:
		total += float(kinds[k])
	var r := randf() * total
	for k: String in kinds:
		r -= float(kinds[k])
		if r <= 0.0 and float(kinds[k]) > 0.0:
			return k
	return "drowned_sailor"


## Where one of the tribes rises: near someone (TRIBE_NEAR to TRIBE_FAR off), on the side of the shore its
## tribe landed on and of the front, so the tribes always come at the players from the battle's side.
func spawn_point(kind: String) -> Vector3:
	if not tribes_landed():
		return Vector3.INF
	var who := world.random_player_position()
	var tribe := tribe_of(kind)
	var shore: Vector3 = TRIBE_SHORE.get(tribe, Vector3(130, 0, 0))
	var toward := Vector3(shore.x - who.x, 0, shore.z - who.z).normalized()
	# Behind the Armada's line, the tribes come from the front's way rather than straight from their shore.
	if who.x < front_x - 10.0:
		toward = (toward + Vector3(1.5, 0, 0)).normalized()
	for attempt in 12:
		var a := atan2(toward.z, toward.x) + randf_range(-1.0, 1.0)
		var at := who + Vector3(cos(a), 0, sin(a)) * randf_range(TRIBE_NEAR, TRIBE_FAR)
		var found := world.spawn_point_near(at, 0.0, 5.0)
		if found != Vector3.INF and world.terrain.height(found.x, found.z) > 0.6 and found.distance_to(who) > TRIBE_NEAR * 0.8:
			return found
	return Vector3.INF


static func tribe_of(kind: String) -> String:
	for tribe: String in TRIBE_KINDS:
		if (TRIBE_KINDS[tribe] as Dictionary).has(kind) and tribe != "vanguard":
			return tribe
	return "vael"


## The warbands landing and their champions coming, on the deciding phone (Director._tick_campanara).
func direct(elapsed: float) -> void:
	if not tribes_landed():
		return
	for band: Dictionary in WARBANDS:
		var tribe := str(band["tribe"])
		if elapsed >= float(band["at"]) and not _arrived.has(tribe):
			_arrived[tribe] = true
			# The warband lands together: a handful at once, beyond the front.
			for k in 3 + world.players.size():
				var kind := _band_kind(tribe)
				var at := spawn_point(kind)
				if at != Vector3.INF:
					world.spawn_zombie(kind, at)
		var champion := str(band["champion"])
		if elapsed >= float(band["at"]) + CHAMPION_AFTER and not _champions.has(champion):
			_champions[champion] = true
			var at := spawn_point(champion)
			if at != Vector3.INF:
				world.spawn_zombie(champion, at)
				world.director.show_banner("[danger]%s's champion[/danger]\nIt comes for the bells" % TRIBE_NAMES[tribe], 4.0)


func _band_kind(tribe: String) -> String:
	var kinds: Dictionary = TRIBE_KINDS[tribe]
	var best := ""
	var r := randf() * 3.0
	for k: String in kinds:
		if float(kinds[k]) <= 0.0:
			continue
		if best == "" or r < 1.0:
			best = k
		r -= 1.0
	return best


# --- The Brass Armada -----------------------------------------------------------------------------

func _armada_wanted() -> int:
	return mini(ARMADA_MOST, int(ARMADA_NEAR[clampi(Game.difficulty, 0, 2)]) + maxi(0, world.players.size() - 1))


func armada_alive() -> int:
	var n := 0
	for a: Ally in world.allies:
		if a.kind in Ally.ARMADA and not a.dead and a.remote_owner == 0:
			n += 1
	return n


func _tick_muster(delta: float) -> void:
	_muster -= delta
	if _muster > 0.0:
		return
	_muster = ARMADA_EVERY
	if armada_alive() >= _armada_wanted():
		return
	var kind: String = ARMADA_ORDER[_muster_turn % ARMADA_ORDER.size()]
	_muster_turn += 1
	if kind == "armada_bellringer" and ringing_count() == TOWERS:
		kind = "armada_musketeer"
	# They muster at a ringing tower's foot: the one a warband is at, else the one with fewest of them.
	var best := -1
	var best_n := INF
	for i in TOWERS:
		if not ringing[i]:
			continue
		var n := float(_posted(i)) - (10.0 if cutters_at(i) > 0 or threatened(i) else 0.0)
		if n < best_n:
			best_n = n
			best = i
	if best >= 0:
		_muster_at(best, kind)


## How many of the Armada are posted at a tower.
func _posted(i: int) -> int:
	var n := 0
	for a: Ally in world.allies:
		if a.kind in Ally.ARMADA and not a.dead and a.remote_owner == 0 and int(a.get_meta("tower", -1)) == i:
			n += 1
	return n


## The call to arms is heard once for all who come together, not once for each (it was a bugle for every
## soldier that leapt and another as it landed: Mario, "ridiculous").
const CALL_EVERY := 45.0
var _call_at := 0.0


## A soldier of the Armada mustering at a tower's foot, posted there.
func _muster_at(i: int, kind: String) -> void:
	if armada_alive() >= ARMADA_MOST + MUSTER_ON_RING + (IslandAid.MORE_MUSTER if world.aided(IslandAid.GUILD, 2) else 0):
		return
	var t := tower(i)
	if t.is_empty():
		return
	var facing: Vector3 = t["facing"]
	var rope: Vector3 = t["rope_at"]
	var at := world.spawn_point_near(rope + facing * 4.0, 0.0, 6.0, func(p: Vector3) -> bool: return absf(world.terrain.height(p.x, p.z) - rope.y) < 1.5)
	if at == Vector3.INF:
		return
	var a := world.spawn_garrison(kind, -1, at, Vector3.INF)
	if a:
		a.set_meta("tower", i if _posted(i) < GUARDS else -1)
		a.set_meta("spot", Vector3.INF)
		a.set_meta("way", PackedVector3Array())
		# Down from the nearest airship under a canopy (Mario: "allies also can jump from airships with
		# parachute"), else from high over the tower.
		a.global_position = drop_from(at)
		a.set_meta("drop_to", at)
		if world.now >= _call_at:
			_call_at = world.now + CALL_EVERY
			world.sfx_at("armada_muster", at, -8.0)


## Where a soldier coming to `at` leaps from: under the nearest airship flying within DROP_SHIP of it
## (not the merchant ship), else DROP_HIGH over the spot.
const DROP_SHIP := 140.0
const DROP_HIGH := 45.0
func drop_from(at: Vector3) -> Vector3:
	var best := at + Vector3(randf_range(-6.0, 6.0), DROP_HIGH, randf_range(-6.0, 6.0))
	var best_d := DROP_SHIP
	for ship: Airship in ships:
		if ship == merchant or ship.fallen or not ship.visible:
			continue
		var d := Vector2(ship.global_position.x - at.x, ship.global_position.z - at.z).length()
		if d < best_d and ship.global_position.y > at.y + 12.0:
			best_d = d
			best = ship.global_position + Vector3(randf_range(-2.0, 2.0), -2.0, randf_range(-2.0, 2.0))
	return best


## Where a soldier of the Armada goes (Ally, each think): not after the players, but where the war is.
##   A Bellringer makes for the nearest silent tower's rope.
##   Up to GUARDS posted at a ringing tower guard it: each at its own spot round the rope (found once, on
##   the tower's own ground), at the rope itself while a warband comes.
##   The rest roam (Mario, 21 Dec: "allies must roam and not spend all the time defending the
##   position"): on the tribes at a ringing tower (a raid, a warband) if near, else on any of the tribes
##   within ARMADA_HUNT, else on patrol from one tower to another, the front and the silent towers among
##   them, a new one each time they reach one.
func armada_home(a: Ally) -> Vector3:
	var k := a.net_index
	if a.kind == "armada_bellringer":
		var rope := _nearest_silent_rope(a.position)
		if rope != Vector3.INF:
			return rope
	var post := int(a.get_meta("tower", -1))
	if post >= 0 and post < TOWERS and ringing[post]:
		var t := tower(post)
		var rope: Vector3 = t["rope_at"]
		if cutters_at(post) > 0 or threatened(post):
			var side := (t["facing"] as Vector3).cross(Vector3.UP)
			return rope + side * (float(k % 3) - 1.0) * 1.4
		var spot: Vector3 = a.get_meta("spot", Vector3.INF)
		if spot == Vector3.INF:
			var facing: Vector3 = t["facing"]
			var want := rope + facing * (3.0 + float(k % 3) * 1.8) + facing.cross(Vector3.UP) * (float((k / 3) % 3) - 1.0) * 3.0
			spot = world.spawn_point_near(want, 0.0, 4.0, func(p: Vector3) -> bool: return absf(world.terrain.height(p.x, p.z) - rope.y) < 1.5)
			if spot == Vector3.INF:
				spot = rope
			a.set_meta("spot", spot)
		return spot
	if post >= 0:
		a.set_meta("tower", -1)
	# Roaming: a raid at a ringing bell first, then any tribe it hears of, then on patrol.
	var fight := _raid_near_bells(a.position)
	if fight != Vector3.INF and a.position.distance_to(fight) < ARMADA_HUNT * 1.5:
		return fight
	var prey := world.nearest_zombie(a.position + Vector3.UP, ARMADA_HUNT, false)
	if prey and not prey.flies:
		return prey.position
	var patrol: Vector3 = a.get_meta("patrol", Vector3.INF)
	if patrol == Vector3.INF or Vector2(patrol.x - a.position.x, patrol.z - a.position.z).length() < 4.0:
		patrol = _patrol_point(a)
		a.set_meta("patrol", patrol)
	return patrol


## A new place on a soldier's patrol: a tower's foot (not the one it is at), the silent rope nearest the
## front, or the front itself, spread so they do not walk in a file.
func _patrol_point(a: Ally) -> Vector3:
	var k := a.net_index
	var choices: Array[Vector3] = []
	for t: Dictionary in world.campana_towers:
		var foot: Vector3 = t["at"]
		if Vector2(foot.x - a.position.x, foot.z - a.position.z).length() > 12.0:
			choices.append(foot + (t["facing"] as Vector3) * 6.0)
	var silent := _nearest_silent_rope(Vector3(front_x, 0, 0))
	if silent != Vector3.INF:
		choices.append(silent)
	choices.append(Vector3(front_x - ARMADA_BEHIND, 0, (float(k % 9) - 4.0) * 9.0))
	var at := choices[randi() % choices.size()]
	at += Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (2.0 + float(k % 4))
	at.y = world.ground_at(at)
	return at


## The tribes threatening a ringing bell (within RALLY_REACH of its foot) nearest `from`, or INF.
func _raid_near_bells(from: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.flies:
			continue
		var near_bell := z.campana_rope >= 0
		if not near_bell:
			for t: Dictionary in world.campana_towers:
				var foot: Vector3 = t["at"]
				if ringing[int(t["index"])] and Vector2(z.position.x - foot.x, z.position.z - foot.z).length() < RALLY_REACH:
					near_bell = true
					break
		if not near_bell:
			continue
		var d := from.distance_to(z.position)
		if d < best_d:
			best_d = d
			best = z.position
	return best


func _nearest_silent_rope(from: Vector3) -> Vector3:
	var best := Vector3.INF
	for t: Dictionary in world.campana_towers:
		if not ringing[int(t["index"])]:
			var rope: Vector3 = t["rope_at"]
			if best == Vector3.INF or Vector2(from.x - rope.x, from.z - rope.z).length() < Vector2(from.x - best.x, from.z - best.z).length():
				best = rope
	return best


# --- The bell-lifts -----------------------------------------------------------------------------------

## The steam lifts up the tiers' walls (World.campana_lifts, CampanaCity.bell_lift): each cage waits
## LIFT_WAIT at the foot, climbs at LIFT_SPEED, waits at the top and comes down, for ever, by the
## clock (the same on every phone, nothing sent). A bell is its counterweight, going down as it goes
## up, and a handbell rings when it arrives. Its ends are open: in and out at any time.
const LIFT_SPEED := 2.6
const LIFT_WAIT := 5.0
const LIFT_BARS := 2.5 # how high a cage's barred sides stand


func _build_lifts() -> void:
	var cage_mesh := CampanaCity.lift_cage_mesh()
	var weight_mesh := CampanaCity.god_bell_mesh("founders", 1.0)
	for i in world.campana_lifts.size():
		var d: Dictionary = world.campana_lifts[i]
		var body := AnimatableBody3D.new()
		body.name = "BellLift%d" % i
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 0
		var half := CampanaCity.LIFT_HALF
		# Its floor, and its barred sides up to the roof (LIFT_BARS: too high to be taken for a step, so
		# nobody hops onto them). Its ends stay open, even while it moves (Mario, 21 Dec: "you can't jump
		# into it while it moves"): you can walk or jump in and out at any time.
		body.set_meta("lift", true)
		var parts := [[Vector3(0, -0.15, 0), Vector3(half * 2.0, 0.3, half * 2.0)],
			[Vector3(-half, LIFT_BARS * 0.5, 0), Vector3(0.12, LIFT_BARS, half * 2.0)], [Vector3(half, LIFT_BARS * 0.5, 0), Vector3(0.12, LIFT_BARS, half * 2.0)]]
		for k in parts.size():
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = parts[k][1]
			shape.shape = box
			shape.position = parts[k][0]
			body.add_child(shape)
		var mi := MeshInstance3D.new()
		mi.mesh = cage_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mi)
		world.add_child(body)
		var weight := MeshInstance3D.new()
		weight.mesh = weight_mesh
		weight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(weight)
		var lift := {"body": body, "weight": weight, "foot": d["foot"], "basis": d["basis"], "rise": float(d["rise"]),
			"phase": i * 7.0, "at_rest": true}
		_lifts.append(lift)
		_place_lift(lift, ship_clock())


## How high a lift's cage stands over its foot at this time, and whether it is at rest.
static func lift_height(rise: float, phase: float, t: float) -> Vector2:
	var travel := rise / LIFT_SPEED
	var period := 2.0 * (LIFT_WAIT + travel)
	var p := fposmod(t + phase, period)
	if p < LIFT_WAIT:
		return Vector2(0.0, 1.0)
	p -= LIFT_WAIT
	if p < travel:
		return Vector2(rise * smoothstep(0.0, 1.0, p / travel), 0.0)
	p -= travel
	if p < LIFT_WAIT:
		return Vector2(rise, 1.0)
	p -= LIFT_WAIT
	return Vector2(rise * (1.0 - smoothstep(0.0, 1.0, p / travel)), 0.0)


func _place_lift(lift: Dictionary, t: float) -> void:
	var rise: float = lift["rise"]
	var h := lift_height(rise, float(lift["phase"]), t)
	var basis: Basis = lift["basis"]
	var foot: Vector3 = lift["foot"]
	(lift["body"] as AnimatableBody3D).global_transform = Transform3D(basis, foot + Vector3(0, h.x, 0))
	(lift["weight"] as Node3D).global_transform = Transform3D(basis, foot + basis * Vector3(-CampanaCity.LIFT_POST - 0.7, rise + 2.4 - h.x, 0))
	var resting := h.y > 0.5
	if resting and not bool(lift["at_rest"]):
		world.sfx_at("handbell_ring", foot + Vector3(0, h.x + 2.0, 0), -6.0)
	lift["at_rest"] = resting


func _tick_lifts(t: float) -> void:
	for lift: Dictionary in _lifts:
		_place_lift(lift, t)


# --- The gunships --------------------------------------------------------------------------------

func _build_ships() -> void:
	var matins := Airship.new(Airship.KIND_GUN, "Matins", 0)
	matins.route = func(t: float) -> Transform3D: return orbit(t, MATINS_ORBIT, 56.0, 64.0, 0.03, 0.0)
	var compline := Airship.new(Airship.KIND_GUN, "Compline", 1)
	compline.route = compline_at
	for ship in [matins, compline]:
		world.add_child(ship)
		ships.append(ship)
		ship.place_at(_elapsed(), 0.0)
	_plan_ferry()
	for f in FERRIES.size():
		var ferry := Airship.new(Airship.KIND_FERRY, FERRIES[f], ships.size())
		ferry.route = ferry_at.bind(f)
		world.add_child(ferry)
		ships.append(ferry)
		ferries.append(ferry)
	vespers = ferries[0]
	merchant = Airship.new(Airship.KIND_MERCHANT, "Merchant", ships.size())
	merchant.route = merchant_at
	world.add_child(merchant)
	ships.append(merchant)
	lauds = Airship.new(Airship.KIND_FLAG, "Lauds", ships.size())
	lauds.route = lauds_at
	lauds.hidden_until = LAUDS_AT
	world.add_child(lauds)
	ships.append(lauds)
	for ship in ferries + [merchant, lauds]:
		ship.place_at(_elapsed(), 0.0)
	far = FarBattle.new(world, self)
	world.add_child(far)


## Compline: circling over the east of the battle, then, at FALL_AT, down into the Foundry yard: its
## nose dropping, rolling over as it goes.
func compline_at(t: float) -> Transform3D:
	if t < FALL_AT:
		return orbit(t, COMPLINE_ORBIT, 52.0, 62.0, 0.028, 2.4)
	var from := orbit(FALL_AT, COMPLINE_ORBIT, 52.0, 62.0, 0.028, 2.4)
	var crash := CRASH_SITE + Vector3(0, world.ground_at(CRASH_SITE) + 1.2, 0)
	var f := clampf((t - FALL_AT) / FALL_TIME, 0.0, 1.0)
	var at := from.origin.lerp(crash, f * f)
	at.y = lerpf(from.origin.y, crash.y, f * f * f * 0.6 + f * 0.4) if f < 1.0 else crash.y
	var heading := Vector3(crash.x - from.origin.x, 0, crash.z - from.origin.z).normalized()
	var basis := Basis.looking_at(-heading, Vector3.UP) * Basis(Vector3(1, 0, 0), -0.45 * f) * Basis(Vector3(0, 0, 1), 0.7 * f)
	return Transform3D(basis, at)


## Lauds: far out at sea in the west until LAUDS_AT, then in over the island to hold over the Carillon,
## turning slowly round it.
func lauds_at(t: float) -> Transform3D:
	var over := (world.carillon.get("at", Vector3(-4, 13, 4)) as Vector3) + Vector3(0, 0, 0)
	var hold_y := over.y + 66.0
	var start := Vector3(-430, hold_y + 10.0, over.z + 30.0)
	if t < LAUDS_AT:
		return Transform3D(Basis.looking_at(Vector3(-1, 0, 0), Vector3.UP), start)
	var f := clampf((t - LAUDS_AT) / LAUDS_IN, 0.0, 1.0)
	var ease := 1.0 - pow(1.0 - f, 2.0)
	var circle := t - LAUDS_AT - LAUDS_IN
	var ring := Vector3(over.x, hold_y, over.z) + Vector3(cos(circle * 0.05) * 26.0, 0, sin(circle * 0.05) * 26.0)
	if f < 1.0:
		var arrive := Vector3(over.x + 26.0, hold_y, over.z)
		var at := start.lerp(arrive, ease)
		return Transform3D(Basis.looking_at(-(arrive - start).normalized(), Vector3.UP), at)
	var along := Vector3(-sin(circle * 0.05), 0, cos(circle * 0.05))
	return Transform3D(Basis.looking_at(-along, Vector3.UP), ring)


## Vespers' keys in the world: the stage's berth, the Harbour and the Terraces at their heights.
func _plan_ferry() -> void:
	var stage := world.campana_stage
	var berth := stage.origin + Vector3(0, 0, 2.0 + Airship.BEAM[Airship.KIND_FERRY] * 0.5 + 0.15)
	if stage.origin == Vector3.ZERO:
		berth = Vector3(-104, 6, -13)
	for key: Array in FERRY_KEYS:
		var at: Variant = key[1]
		var p := Vector3.ZERO
		var cove := COVE_HOVER + Vector3(0, world.ground_at(COVE_HOVER) + LOW_HOVER, 0)
		match str(at) if at is String else "":
			"stage": p = berth
			"stage+": p = berth + Vector3(10, 14, 0)
			"stage++": p = berth + Vector3(-6, 12, 22)
			"cove": p = cove
			"cove+": p = cove + Vector3(12, 14, -6)
			_: p = at
		_ferry_points.append(p)
		_ferry_times.append(float(key[0]))


## How far into its loop ferry `f` is at this time.
static func ferry_phase(f: int, t: float) -> float:
	return fposmod(t - FERRY_START - f * FERRY_GAP, FERRY_LOOP)


## Where ferry `f` is at this time: a smooth curve through its keys, facing the way it goes (or, while it
## waits, the way it will go).
func ferry_at(t: float, f := 0) -> Transform3D:
	var phase := ferry_phase(f, t)
	var at := _ferry_pos(phase)
	var ahead := Vector3.ZERO
	var look := 0.6
	while look < 30.0:
		ahead = _ferry_pos(fposmod(phase + look, FERRY_LOOP)) - at
		ahead.y = 0.0
		if ahead.length() > 0.3:
			break
		look += 1.5
	if ahead.length() < 0.3:
		ahead = Vector3.RIGHT
	return Transform3D(Basis.looking_at(-ahead.normalized(), Vector3.UP), at)


func _ferry_pos(t: float) -> Vector3:
	var n := _ferry_times.size()
	var i := 0
	while i < n - 2 and t >= _ferry_times[i + 1]:
		i += 1
	var t0 := _ferry_times[i]
	var t1 := _ferry_times[i + 1]
	var f := clampf((t - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
	var p1 := _ferry_points[i]
	var p2 := _ferry_points[i + 1]
	if p1.is_equal_approx(p2):
		return p1
	var p0 := _ferry_points[maxi(0, i - 1)]
	var p3 := _ferry_points[mini(n - 1, i + 2)]
	# Coming out of a wait or into one, it eases; between, a Catmull-Rom curve through the keys.
	if p0.is_equal_approx(p1):
		f = f * f
		p0 = p1 - (p2 - p1)
	if p3.is_equal_approx(p2):
		f = 1.0 - (1.0 - f) * (1.0 - f)
		p3 = p2 + (p2 - p1)
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)


## Whether a ferry's ladder is down at this point of its loop: while it hangs over the cove.
static func ladder_down_at(phase: float) -> bool:
	return phase <= FERRY_HOVER


## Whether a ferry is moored at the Boarding Stage at this point of its loop.
static func moored_at(phase: float) -> bool:
	return phase >= FERRY_STAGE_AT and phase <= FERRY_STAGE_AT + FERRY_MOORED


## The ferries' stop nearest a point: {"name": "cove" or "stage", "at"}.
func nearest_stop(from: Vector3) -> Dictionary:
	var cove := Vector3(COVE_HOVER.x, world.ground_at(COVE_HOVER), COVE_HOVER.z)
	var stage := world.campana_stage.origin
	if stage == Vector3.ZERO or from.distance_to(cove) < from.distance_to(stage):
		return {"name": "cove", "at": cove}
	return {"name": "stage", "at": stage}


## The next boarding at a stop ("cove" or "stage"), from this time: [seconds until it starts (0 while one
## waits), seconds it has left if one waits now, the ferry].
func next_boarding(stop: String, t: float) -> Array:
	var start := 0.0 if stop == "cove" else FERRY_STAGE_AT
	var span := FERRY_HOVER if stop == "cove" else FERRY_MOORED
	var best := [INF, 0.0, -1]
	for f in ferries.size():
		var into := fposmod(ferry_phase(f, t) - start, FERRY_LOOP)
		if into <= span:
			return [0.0, span - into, f]
		var until := FERRY_LOOP - into
		if until < float(best[0]):
			best = [until, 0.0, f]
	return best


## The merchant ship from Selvaria: in from the open sea along the south-west coast on a curve
## (MERCHANT_FROM, round MERCHANT_TURN, to MERCHANT_AGROUND), heeling a little into its turn and
## riding a low swell, slowing as it comes in, then run aground in Founders' Cove.
func merchant_at(t: float) -> Transform3D:
	if t >= ARRIVAL_GROUND:
		# Aground: listing a little, her bow up on the sand.
		var last := _merchant_heading(1.0)
		return Transform3D(Basis.looking_at(-last, Vector3.UP) * Basis(Vector3(1, 0, 0), -0.05) * Basis(Vector3(0, 0, 1), 0.07), MERCHANT_AGROUND)
	var f := clampf(t / ARRIVAL_GROUND, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - f, 1.6)
	var at := merchant_point(eased)
	var heading := _merchant_heading(eased)
	# Heel into the turn: how fast the heading swings, a little ahead.
	var ahead := _merchant_heading(minf(1.0, eased + 0.04))
	var turn := heading.signed_angle_to(ahead, Vector3.UP)
	var heel := clampf(-turn * 1.4, -0.06, 0.06)
	var swell := Basis(Vector3(0, 0, 1), heel + sin(t * 0.9) * 0.022) * Basis(Vector3(1, 0, 0), sin(t * 0.7 + 1.0) * 0.012)
	return Transform3D(Basis.looking_at(-heading, Vector3.UP) * swell, at + Vector3(0, sin(t * 0.8) * 0.12, 0))


## The merchant's course at f (0 out at sea, 1 aground): a quadratic curve.
static func merchant_point(f: float) -> Vector3:
	var a := MERCHANT_FROM.lerp(MERCHANT_TURN, f)
	var b := MERCHANT_TURN.lerp(MERCHANT_AGROUND, f)
	return a.lerp(b, f)


static func _merchant_heading(f: float) -> Vector3:
	var d := (MERCHANT_TURN - MERCHANT_FROM) * (1.0 - f) + (MERCHANT_AGROUND - MERCHANT_TURN) * f
	d.y = 0.0
	return d.normalized()


## An orbit round `centre` (its height the ship's), `rx` by `rz` across, `speed` turns a second, from `phase`:
## the ship faces the way it goes.
static func orbit(t: float, centre: Vector3, rx: float, rz: float, speed: float, phase: float) -> Transform3D:
	var a := t * speed * TAU + phase
	var at := centre + Vector3(cos(a) * rx, sin(t * 0.21 + phase) * 1.5, sin(a) * rz)
	var along := Vector3(-sin(a) * rx, 0, cos(a) * rz).normalized()
	return Transform3D(Basis.looking_at(-along, Vector3.UP), at)


func _broadside_every() -> float:
	return IslandAid.BROADSIDE if world.aided(IslandAid.GUILD, 3) else BROADSIDE_EVERY


func _tick_broadsides(elapsed: float) -> void:
	for s in 2:
		if elapsed < _next_broadside[s]:
			continue
		var ship := ships[s]
		if ship.fallen or not ship.visible:
			continue
		var target := _broadside_target(ship.global_position)
		if target == Vector3.INF:
			_next_broadside[s] = elapsed + 3.0 # nothing in reach yet: look again soon
			continue
		_next_broadside[s] = elapsed + _broadside_every()
		_fire_barrage(s, target)


## A gunship's barrage at `at`, on every phone (the deciding phone sends it).
func _fire_barrage(ship: int, at: Vector3) -> void:
	var points := PackedVector3Array([Vector3(at.x, world.ground_at(at), at.z)])
	show_broadside(ship, points)
	if Net.is_host():
		Net.campana_broadside(ship, points)


## Vespers' two swivel guns at its bow fire on the nearest of the tribes within SWIVEL_REACH (Kite-Raiders
## first), one gun then the other, while it flies: a cannon shot you see go.
const SWIVEL_REACH := 40.0
const SWIVEL_EVERY := 1.6
const SWIVEL_SHOT := 1.2 # of a weapon blow
var _swivel := 0.0
var _swivel_side := 1.0
var _swivel_ferry := 0


func _tick_swivels(delta: float) -> void:
	_swivel -= delta
	if _swivel > 0.0 or ferries.is_empty():
		return
	_swivel = SWIVEL_EVERY / ferries.size()
	_swivel_ferry = (_swivel_ferry + 1) % ferries.size()
	var ferry := ferries[_swivel_ferry]
	if not ferry.visible:
		return
	var half: float = Airship.BEAM[Airship.KIND_FERRY] * 0.5
	var length: float = Airship.LENGTH[Airship.KIND_FERRY]
	_swivel_side = -_swivel_side
	var muzzle := ferry.to_global(Vector3(_swivel_side * half * 0.62, 1.2, length * 0.3 + 0.9))
	var best: Zombie = null
	var best_d := SWIVEL_REACH
	for z: Zombie in world.zombies:
		if not z.is_alive():
			continue
		var d := z.position.distance_to(muzzle) * (0.6 if z.flies else 1.0)
		if d < best_d:
			best_d = d
			best = z
	if best:
		musket_shot(world, muzzle, best.centre(), WeaponDefs.DAMAGE * SWIVEL_SHOT)


## The thickest knot of the tribes within reach of a gunship, favouring a ringing tower's ground. Its
## barrage hurts only the tribes, so it may fall near the players and the Armada.
func _broadside_target(over: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_score := 0.0
	for z: Zombie in world.zombies:
		if not z.is_alive() or z.flies or z.is_boss():
			continue
		if Vector2(z.position.x - over.x, z.position.z - over.z).length() > BROADSIDE_REACH:
			continue
		var score := 0.0
		for other: Zombie in world.zombies:
			if other.is_alive() and not other.flies and other.position.distance_to(z.position) < CommanderKit.BARRAGE_RADIUS * 0.6:
				score += 1.0
		score *= rally_at(z.position) # a ringing tower's ground is the gunships' first care
		if score > best_score:
			best_score = score
			best = z.position
	return best


## A gunship's barrage, on every phone, as the Gunner's Last Command (CommandField, kind "gunship"):
## the ground ringed and counted down for BARRAGE_DELAY, then its shells fly from the ship's guns,
## burst along the ring and leave fires burning. Only the tribes are hurt (on the deciding phone).
func show_broadside(ship: int, points: PackedVector3Array) -> void:
	if ship < 0 or ship >= ships.size() or points.is_empty():
		return
	var s := ships[ship]
	s.fire_broadside(points[0])
	s.spot(points[0], CommanderKit.BARRAGE_DELAY + CommanderKit.BARRAGE_TIME)
	if world.player:
		Sfx.play_at("broadside_fire", s.global_position, world._player_camera_position(), 8.0)
	var field := CommandField.new()
	field.from_ship = s
	world.add_child(field)
	field.setup(world, -1, "gunship", points[0])
	for k in range(barrages.size() - 1, -1, -1):
		if not is_instance_valid(barrages[k]):
			barrages.remove_at(k)
	barrages.append(field)


func _ring_mesh() -> Mesh:
	if _mark_mesh == null:
		var l := LowPoly.new()
		var n := 24
		for k in n:
			var a0 := TAU * k / n
			var a1 := TAU * (k + 1) / n
			l.gable(Vector3(cos(a0), 0, sin(a0)), Vector3(cos(a1), 0, sin(a1)), Vector3(cos(a0) * 0.82, 0, sin(a0) * 0.82), Color.WHITE)
			l.gable(Vector3(cos(a1), 0, sin(a1)), Vector3(cos(a1) * 0.82, 0, sin(a1) * 0.82), Vector3(cos(a0) * 0.82, 0, sin(a0) * 0.82), Color.WHITE)
		_mark_mesh = l.commit()
	return _mark_mesh


func _ring_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(BRASS, 0.4)
	m.disable_fog = true
	return m


func _glow_material() -> StandardMaterial3D:
	if _burst_material == null:
		_burst_material = StandardMaterial3D.new()
		_burst_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_burst_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_burst_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_burst_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_burst_material.billboard_keep_scale = true
		_burst_material.albedo_texture = load("res://assets/sprites/glow.png")
		_burst_material.disable_fog = true
	return _burst_material


## A shell bursting: a flash of fire, a blast ring, and dust and smoke rising.
func _burst(at: Vector3) -> void:
	_glow_material()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	var flash := MeshInstance3D.new()
	flash.mesh = q
	flash.material_override = _burst_material.duplicate()
	(flash.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.65, 0.25, 1.0)
	flash.position = at + Vector3.UP * 1.2
	flash.scale = Vector3.ONE * 6.0
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(flash)
	_bursts.append({"node": flash, "left": 0.5, "life": 0.5, "grow": 2.0})
	world.show_ring(at + Vector3.UP * 0.2, 5.0, Color(1.0, 0.6, 0.25))
	world.fx_impact(at + Vector3.UP * 0.5)


func _tick_bursts(delta: float) -> void:
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Dictionary = _bursts[i]
		var left: float = float(b["left"]) - delta
		b["left"] = left
		var n: MeshInstance3D = b["node"]
		var f := clampf(left / float(b["life"]), 0.0, 1.0)
		n.scale = Vector3.ONE * (6.0 + (1.0 - f) * float(b["grow"]) * 4.0)
		(n.material_override as StandardMaterial3D).albedo_color.a = f
		if left <= 0.0:
			n.queue_free()
			_bursts.remove_at(i)


# --- The set pieces: Compline's fall, Lauds, the Great Peal -------------------------------------------

func _tick_compline(elapsed: float, delta: float) -> void:
	var compline := ships[1]
	if elapsed >= SMOKE_AT and not _crashed:
		# Burning, trailing smoke and sparks.
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = 0.12
			_puff(compline.global_position + compline.global_basis * Vector3(randf_range(-2.0, 2.0), 7.0, randf_range(-6.0, 4.0)))
		if elapsed - SMOKE_AT < delta * 2.0 + 0.05 and _deciding():
			world.director.show_banner("[danger]Compline is hit![/danger]", 3.0)
	for s in _smoke:
		if s.visible:
			s.position += Vector3(0.6, 1.4, 0.2) * delta
			s.scale *= 1.0 + delta * 0.6
			var m := s.material_override as StandardMaterial3D
			m.albedo_color.a = maxf(0.0, m.albedo_color.a - delta * 0.12)
			if m.albedo_color.a <= 0.0:
				s.visible = false
	if not _crashed and elapsed >= FALL_AT + FALL_TIME:
		_crashed = true
		compline.fallen = true
		compline.visible = false
		_crash(elapsed - (FALL_AT + FALL_TIME) < 3.0)
	elif not _crashed and elapsed >= FALL_AT and elapsed < FALL_AT + 0.2 and world.player:
		Sfx.play_at("ship_crash", compline.global_position, world._player_camera_position(), 10.0)


## A puff of black smoke (a small pool of billboards, reused).
func _puff(at: Vector3) -> void:
	if _smoke_material == null:
		_smoke_material = StandardMaterial3D.new()
		_smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_smoke_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_smoke_material.billboard_keep_scale = true
		_smoke_material.albedo_texture = load("res://assets/sprites/glow.png")
	if _smoke.size() < 36:
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = _smoke_material.duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(mi)
		_smoke.append(mi)
	var s := _smoke[_smoke_i % _smoke.size()]
	_smoke_i += 1
	s.position = at
	s.scale = Vector3.ONE * randf_range(4.0, 6.0)
	s.visible = true
	var fire := randf() < 0.3
	(s.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.5, 0.2, 0.8) if fire else Color(0.08, 0.07, 0.07, 0.75)


## Compline in the Foundry yard: the blast (when it has just happened), and its burning wreck.
func _crash(now: bool) -> void:
	var site := CRASH_SITE + Vector3(0, world.ground_at(CRASH_SITE), 0)
	if now:
		for k in 5:
			_burst(site + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)))
		world.show_ring(site + Vector3.UP * 0.3, CRASH_REACH, Color(1.0, 0.55, 0.2))
		if _deciding():
			world.director.show_banner("[danger]Compline is down[/danger]\nIn the Founders' Quarter", 4.0)
			for z: Zombie in world.zombies:
				if z.is_alive() and not z.is_boss() and z.position.distance_to(site) < CRASH_REACH:
					z.next_hitter = -1
					var away := z.position - site
					away.y = 0.0
					z.take_damage(CRASH_DAMAGE, away.normalized() if away.length() > 0.1 else Vector3.FORWARD, 9.0, z.centre())
			if WeaponDefs.ALL.has("bellmouth_blunderbuss"):
				world.spawn_pickup_at(site + Vector3(6, 0.6, 4), Pickup.Kind.WEAPON, "bellmouth_blunderbuss")
	_wreck = Node3D.new()
	_wreck.position = site
	_wreck.rotation.y = 0.6
	world.add_child(_wreck)
	var hull := MeshInstance3D.new()
	hull.mesh = wreck_mesh()
	hull.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wreck.add_child(hull)
	# Its timbers are cover: solid where they lie.
	for part: Array in [[Vector3(0, 1.2, 4), Vector3(6, 2.4, 11)], [Vector3(2, 1.0, -8), Vector3(6, 2.0, 9)]]:
		world.add_solid_xf(_wreck.transform * Transform3D(Basis.IDENTITY, part[0]), part[1])
	for k in 5:
		var flame := MeshInstance3D.new()
		flame.mesh = WorldLight.flame_mesh()
		flame.position = Vector3(randf_range(-3, 3), 1.6 + randf_range(0, 1.5), randf_range(-10, 8))
		flame.scale = Vector3.ONE * randf_range(1.0, 1.8)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wreck.add_child(flame)
	world.add_glow(site + Vector3(0, 3, 0), Color(1.0, 0.5, 0.2), 9.0, 300.0, true)


## Compline's wreck: its hull broken in two, its envelope fallen over the yard, its gas cells burnt to
## the frames, a gun thrown clear.
static func wreck_mesh() -> Mesh:
	var l := LowPoly.new()
	var oak := Airship.OAK.darkened(0.25)
	var turn := Basis(Vector3(0, 0, 1), 0.45)
	for k in 5:
		l.turned_box(turn * Vector3(0, 0.9, 2.0 + k * 1.8), Vector3(5.6 - k * 0.5, 2.2, 1.9), oak if k % 2 == 0 else oak.darkened(0.15), turn)
	var turn2 := Basis(Vector3(0, 0, 1), -0.3) * Basis(Vector3(0, 1, 0), 0.4)
	for k in 4:
		l.turned_box(turn2 * Vector3(1.5, 0.8, -4.0 - k * 1.8), Vector3(5.0 - k * 0.6, 2.0, 1.9), oak, turn2)
	# The envelope's frames, bare and black, the last of its canvas hanging off them.
	for k in 7:
		var z := -10.0 + k * 3.2
		var r := 3.5 + sin(k * 0.6) * 0.6
		for i in 8:
			var a0 := PI * i / 8.0
			var a1 := PI * (i + 1) / 8.0
			l.prism(Vector3(cos(a0) * r + 6.0, sin(a0) * r * 0.7, z), Vector3(cos(a1) * r + 6.0, sin(a1) * r * 0.7, z), 0.08, 0.08, 4, Color(0.12, 0.1, 0.09))
		if k % 2 == 0:
			l.gable(Vector3(6.0 - r, 0.0, z), Vector3(6.0, r * 0.7, z), Vector3(6.0 - r * 0.6, 0.2, z + 3.0), Airship.CANVAS_B.darkened(0.45))
	l.prism(Vector3(6.0, 0.6, -11.0), Vector3(6.0, 0.6, 11.0), 0.12, 0.12, 6, Airship.BRASS_DARK)
	# A gun thrown clear.
	l.prism(Vector3(-4.0, 0.3, 6.0), Vector3(-5.5, 0.5, 7.5), 0.22, 0.16, 8, Airship.BRONZE)
	return l.commit()


func _tick_lauds(elapsed: float) -> void:
	if lauds == null:
		return
	if elapsed >= LAUDS_AT and not _horn_blown:
		_horn_blown = true
		if world.player and elapsed - LAUDS_AT < 3.0:
			Sfx.play("flagship_horn", 2.0)
		if _deciding():
			world.director.show_banner("[objective]Lauds, the flagship, comes[/objective]\nOut of the west", 4.0)
	if _deciding() and elapsed >= _next_lauds and lauds.visible:
		_next_lauds = elapsed + LAUDS_EVERY
		var square: Vector3 = world.carillon.get("rope_at", Vector3(-8, 13, 4))
		var target := Vector3.INF
		var best := INF
		for z: Zombie in world.zombies:
			if z.is_alive() and not z.flies and not z.is_boss():
				var d := Vector2(z.position.x - square.x, z.position.z - square.z).length()
				if d < 60.0 and d < best:
					best = d
					target = z.position
		if target != Vector3.INF:
			_fire_barrage(lauds.index, target)


## The Godsbreaker Ram at the Carillon's door (CampanaMind, host): the door broken, the square shaken,
## the Armada's line thrown back; and the Ram breaks apart.
const BREACH_REACH := 8.0
const BREACH_DAMAGE := 30.0
const BREACH_PUSH := 30.0 # metres the front falls back
func breach(ram: Zombie) -> void:
	var at := ram.position
	world.director.show_banner("[danger]The Ram breaks the Carillon's door![/danger]\nThe Armada falls back", 4.5)
	world.sfx_at("ram_crash", at, 6.0)
	world.fx_ring(at + Vector3.UP * 0.4, BREACH_REACH, Color(1.0, 0.6, 0.3))
	for p: Target in world.players:
		if p is Player and p.global_position.distance_to(at) < BREACH_REACH:
			(p as Player).hurt(BREACH_DAMAGE, at, ram)
	front_x = maxf(FRONT_WEST, front_x - BREACH_PUSH)
	ram.next_hitter = -1
	ram.take_damage(99999.0, Vector3.UP, 0.0, ram.centre())


## Dawn on Campanara (World.on_dawn): the Great Peal: every bell on the island rings at once, the airships
## fire their salute.
func dawn() -> void:
	if _pealed:
		return
	_pealed = true
	for bell in _bells:
		_swing_bell(bell, 1.2)
	if _great_bell:
		_swing_bell(_great_bell, 1.4)
	if _minute_bell:
		_swing_bell(_minute_bell, 1.4)
	Sfx.play("great_peal", 4.0)
	for ship in ships:
		if ship.visible and not ship.fallen and ship.kind != Airship.KIND_MERCHANT:
			ship.fire_broadside(ship.global_position + ship.global_basis.x * 10.0)
	world.director.local_banner("Dawn! Every bell on Campanara rings, and the tribes break for their ships.", 6.0)


## The Kite-Raiders' kites: open over them while they glide (their pose "Hang", seen the same on every
## phone), folded on their backs once they land.
func _tick_kites() -> void:
	for z: Zombie in world.zombies:
		# (a pooled body comes back as another kind: its old kite stays folded away)
		var kite: Node3D = z.get_meta("kite") if z.has_meta("kite") else null
		if z.type_id != "kite_raider":
			if kite:
				kite.visible = false
			continue
		var gliding := z.is_alive() and z._current_anim == "Hang"
		if kite == null:
			if not gliding:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = CampanaGear.open_kite_mesh()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			z.add_child(mi)
			z.set_meta("kite", mi)
			kite = mi
		kite.visible = gliding


# --- Riding a deck: the Arrival and Vespers ----------------------------------------------------------

## The Arrival: this phone's player is put on the merchant ship's deck at the start, and set down in the
## shallows if still aboard after it grounds.
func _tick_arrival(elapsed: float) -> void:
	var me := world.player
	if me == null or merchant == null:
		return
	if not _placed_aboard and elapsed < ARRIVAL_GROUND - 6.0 and not me.dead:
		_placed_aboard = true
		var spots := [Vector3(-0.9, 0, 7.4), Vector3(0.9, 0, 7.4), Vector3(-0.6, 0, 8.6), Vector3(0.6, 0, 8.6)]
		var k := 0
		if Net.active():
			var peers := Net.roster.keys()
			peers.sort()
			k = maxi(0, peers.find(multiplayer.get_unique_id()))
		board(me, merchant, spots[k % spots.size()])
		# Facing the bow: the island ahead.
		me.yaw = merchant.deck_transform().basis.get_euler().y + PI
		me.rotation.y = me.yaw
	elif not _placed_aboard and elapsed >= ARRIVAL_GROUND - 6.0:
		_placed_aboard = true
	if not _set_ashore and elapsed >= ARRIVAL_ASHORE:
		_set_ashore = true
		if me.aboard == merchant.index:
			# Over the side, and waded ashore: set down at the cove's own landing places in the shallows,
			# clear of the hull and of the deep water round it (its barrier would hold you in the sea).
			leave(me, false)
			var spots := world.start_spots
			if not spots.is_empty():
				var k := 0
				if Net.active():
					var peers := Net.roster.keys()
					peers.sort()
					k = maxi(0, peers.find(multiplayer.get_unique_id()))
				var at: Vector3 = spots[k % spots.size()]
				me.global_position = Vector3(at.x, world.ground_at(at) + 0.2, at.z)
				me.velocity = Vector3.ZERO
				me.canopy = false
				var inland := Vector3(KINGS_STAIR_FOOT.x - at.x, 0, KINGS_STAIR_FOOT.z - at.z)
				me.yaw = atan2(-inland.x, -inland.z)
				me.rotation.y = me.yaw
			me.say("Ashore! Up the Kings' Stair to the city")
	if elapsed < 1.0 and _placed_aboard and me.aboard == merchant.index and not _told_arrival:
		_told_arrival = true
		world.director.local_banner("[danger]Campanara, under fire![/danger]\nHold on until the ship runs aground", 5.0)
	if not _told_bells and elapsed >= ARRIVAL_GROUND - 6.0:
		_told_bells = true
		world.director.local_banner("[objective]Ring the gods' bells[/objective]\nRed beacons mark the silent ones", 6.0)
	if not _told_map and elapsed >= ARRIVAL_ASHORE + 4.0:
		_told_map = true
		world.director.local_banner("Stand in a bell's [danger]red ring[/danger] to ring it\nA ringing bell heals you and calls the Armada", 5.0)
	if not _told_ferry and elapsed >= FERRY_START:
		_told_ferry = true
		world.director.local_banner("[objective]An airship hangs over the beach: climb its rope ladder[/objective]\nOne boards here and at the Boarding Stage every %d s" % roundi(FERRY_GAP), 5.0)


var _told_arrival := false
var _told_bells := false
var _told_map := false
var _told_ferry := false
var _my_canopy: MeshInstance3D


## This phone's own player under a canopy: it shows over their head (look up to see it).
func _tick_own_canopy() -> void:
	var me := world.player
	if me == null:
		return
	if me.canopy and _my_canopy == null:
		_my_canopy = MeshInstance3D.new()
		_my_canopy.mesh = canopy_mesh()
		_my_canopy.position = Vector3.UP * 3.4
		_my_canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		me.add_child(_my_canopy)
	if _my_canopy:
		_my_canopy.visible = me.canopy


## Whether the tribes may rise yet: not while the merchant ship is still coming in.
func tribes_landed() -> bool:
	return _elapsed() >= ARRIVAL_GROUND


## Puts someone on a deck, at a place in the deck's frame.
func board(p: Player, ship: Airship, local: Vector3) -> void:
	p.aboard = ship.index
	p.deck = ship.deck_clamp(local)
	p.deck_climb = 0.0
	p.canopy = false
	p._deck_yaw = INF
	p.velocity = Vector3.ZERO
	p.global_position = ship.deck_transform() * p.deck


## Steps someone off a deck over its nearest rail. `jumped`: over the side on purpose (a canopy opens
## if it is high); otherwise set down beside it.
func leave(p: Player, jumped: bool) -> void:
	if p.aboard < 0 or p.aboard >= ships.size():
		p.aboard = -1
		return
	var ship := ships[p.aboard]
	var xf := ship.deck_transform()
	var side := 1.0 if p.deck.x >= 0.0 else -1.0
	var half: float = Airship.BEAM[ship.kind] * 0.5
	var out := xf.basis * Vector3(side, 0, 0)
	out.y = 0.0
	out = out.normalized()
	p.aboard = -1
	p.deck_climb = 0.0
	p.global_position = xf * Vector3(side * (half + 1.0), 0.4, p.deck.z)
	p.velocity = ship.velocity * 0.6 + out * 3.5 + Vector3.UP * (2.5 if jumped else 0.0)
	var high := p.global_position.y - world.ground_at(p.global_position)
	if high > CANOPY_HIGH:
		p.canopy = true
		p.sfx("canopy_open", 0.0)
		p.say("Your canopy opens")


## Each frame on the deck (Player._physics_step): climbing the ladder, walking the deck in its own frame,
## turning as it turns, and over the side with a jump.
static func tick_aboard(p: Player, delta: float) -> void:
	var war: Node = p.world.fleet()
	if war == null or p.aboard < 0 or p.aboard >= war.ships.size() or p.dead:
		p.aboard = -1
		return
	var ship: Airship = war.ships[p.aboard]
	var xf := ship.deck_transform()
	var ship_yaw := xf.basis.get_euler().y
	if p._deck_yaw != INF:
		var turn := wrapf(ship_yaw - p._deck_yaw, -PI, PI)
		p.yaw += turn
		p.rotation.y = p.yaw
	p._deck_yaw = ship_yaw
	if p.deck_climb > 0.0:
		# Up the rope ladder, hand over hand, to the rail.
		p.deck_climb = maxf(0.0, p.deck_climb - delta)
		var f := 1.0 - p.deck_climb / CLIMB_TIME
		p.global_position = xf * ship.ladder_foot().lerp(ship.ladder_top() + Vector3(0, 0.1, 0), f)
		p.velocity = ship.velocity
		p.input_jump = false
		p.deck_walk = 0.0
		if p.deck_climb <= 0.0:
			p.deck = ship.deck_clamp(ship.ladder_top() - Vector3(1.2, 0.2, 0))
			p.say("Aboard %s! Leap off anywhere" % ship.title)
		return
	var dir := p.global_basis * Vector3(p.input_move.x, 0, p.input_move.y)
	var local := xf.basis.inverse() * dir
	local.y = 0.0
	if local.length() > 1.0:
		local = local.normalized()
	var speed := Player.WALK_SPEED * p.m("speed") * DECK_WALK / 4.0
	p.deck = ship.deck_clamp(p.deck + local * speed * delta)
	p.deck_walk = local.length() * speed # (the view's bob goes by walking the deck, not by the ship's way)
	var was := p.global_position
	p.global_position = xf * p.deck
	p.velocity = (p.global_position - was) / maxf(delta, 0.001)
	if p.velocity.length() > Airship.MAX_SPEED:
		p.velocity = ship.velocity
	if p.input_jump:
		p.input_jump = false
		if ship != war.merchant: # (the merchant ship sets you ashore itself, in the shallows)
			war.leave(p, true)
			if p.aboard < 0:
				return
	# Moored at the stage: walking off its side onto the stage steps ashore.
	if ship in war.ferries and moored_at(ferry_phase(war.ferries.find(ship), war.ship_clock())) and p.input_move.length() > 0.2:
		var at_rail := absf(p.deck.x) >= ship.deck_clamp(Vector3(99, 0, p.deck.z)).x - 0.05
		var wants_out := (local.x > 0.3 and p.deck.x > 0.0)
		if at_rail and wants_out:
			p.aboard = -1
			p.global_position = xf * Vector3(Airship.BEAM[ship.kind] * 0.5 + 1.0, 0.3, p.deck.z)
			p.velocity = Vector3.ZERO


## This phone's player stepping aboard: onto Vespers' deck from the stage (or anywhere its deck is under
## their feet), or grabbing its ladder while it hangs down.
func try_board(p: Player) -> void:
	if p.dead or p.aboard >= 0 or ferries.is_empty() or not _running():
		return
	for ferry in ferries:
		var xf := ferry.deck_transform()
		var local := xf.affine_inverse() * p.global_position
		if ferry.on_deck(local):
			board(p, ferry, local)
			p.say("Aboard %s! Leap off anywhere" % ferry.title)
			return
		if ferry.ladder_down:
			var foot := ferry.ladder_foot()
			var top := ferry.ladder_top()
			if absf(local.z - foot.z) < 1.3 and absf(local.x - foot.x) < 1.5 and local.y > foot.y - 2.0 and local.y < top.y - 1.0:
				p.aboard = ferry.index
				p.deck = ferry.deck_clamp(top)
				p.deck_climb = CLIMB_TIME
				p.canopy = false
				p._deck_yaw = INF
				p.sfx("ladder_grab", 0.0)
				p.say("You grab %s's ladder!" % ferry.title)
				return


## A drop-canopy: a dome of Armada-blue silk in panels, its lines down to the harness.
static func canopy_mesh() -> Mesh:
	var l := LowPoly.new()
	var panels := 10
	for k in panels:
		var a0 := TAU * k / panels
		var a1 := TAU * (k + 1) / panels
		var col := CampanaBuilder.ARMADA_BLUE if k % 2 == 0 else CampanaBuilder.CANVAS
		var top := Vector3(0, 0.9, 0)
		var r0 := Vector3(cos(a0) * 1.7, 0.2, sin(a0) * 1.7)
		var r1 := Vector3(cos(a1) * 1.7, 0.2, sin(a1) * 1.7)
		var m0 := Vector3(cos(a0) * 1.2, 0.72, sin(a0) * 1.2)
		var m1 := Vector3(cos(a1) * 1.2, 0.72, sin(a1) * 1.2)
		l.gable(top, m0, m1, col)
		l.gable(m0, r0, r1, col.darkened(0.1))
		l.gable(m0, r1, m1, col.darkened(0.1))
		if k % 2 == 0:
			l.prism(r0, Vector3(0, -1.6, 0), 0.01, 0.01, 3, CampanaBuilder.OAK_DARK)
	return l.commit()


# --- The ladders: up the bell towers and the Carillon's belfry ------------------------------------------

const LADDER_SPEED := 3.2 # metres a second, up or down a ladder
const LADDER_REACH := 1.1 # how near its foot (or its top, from inside) you must be to take a ladder
const LADDER_OFF := 0.45 # how far off the wall you hang

## This phone's player taking a ladder (World.campana_climbs): walking into one at its foot climbs it,
## walking out of the belfry towards it climbs down.
func try_climb(p: Player) -> void:
	if p.dead or p.aboard >= 0 or p.climbing >= 0 or world.now < float(p.get_meta("ladder_free_at", 0.0)):
		return
	var move := p.global_basis * Vector3(p.input_move.x, 0, p.input_move.y)
	move.y = 0.0
	var at := p.global_position
	for i in world.campana_climbs.size():
		var c: Dictionary = world.campana_climbs[i]
		var foot: Vector3 = c["foot"]
		var off: Vector3 = c["off"]
		var out: Vector3 = c["out"]
		var near_foot := Vector2(at.x - foot.x, at.z - foot.z).length() < LADDER_REACH and absf(at.y - foot.y) < 1.5
		var near_top := Vector2(at.x - off.x, at.z - off.z).length() < LADDER_REACH * 1.2 and absf(at.y - off.y) < 1.2
		if near_foot and not p.has_meta("ladder_told"):
			p.set_meta("ladder_told", true)
			p.say("Walk into the ladder to climb")
		if move.length() < 0.3:
			continue
		var toward := move.normalized().dot(-out) > 0.5
		if near_foot and toward:
			_take_ladder(p, i, 0.0)
			return
		if near_top and move.normalized().dot(c["down"]) > 0.5:
			_take_ladder(p, i, 1.0)
			return


func _take_ladder(p: Player, i: int, t: float) -> void:
	p.climbing = i
	p.climb_t = t
	p.canopy = false
	p.sfx("ladder_grab", 0.0)
	# Onto it smoothly, from where you stand (no snap), and from the top with a step back over the edge.
	var c: Dictionary = world.campana_climbs[i]
	var on: Vector3 = (c["foot"] as Vector3).lerp(c["top"], t) + (c["out"] as Vector3) * LADDER_OFF
	p.set_meta("ladder_move", [p.global_position, on, 0.0, LADDER_MOUNT if t <= 0.0 else LADDER_DISMOUNT, "on"])
	p.velocity = Vector3.ZERO


## Climbing (Mario, 21 Dec: "the tower climbing must be more natural"): hand over hand, a pull for each
## rung (LADDER_RUNG apart: quicker mid-pull, a beat at each grip, a creak and a little sway of the
## view), onto the ladder and off it with a short move rather than a jump of place, over the top into
## the belfry with a step up and in, and at the foot a step back off the bottom rung.
const LADDER_RUNG := 0.4
const LADDER_MOUNT := 0.25
const LADDER_DISMOUNT := 0.45


## Each frame on a ladder (Player._physics_step): forward climbs, back climbs down, a jump lets go; at the
## top you step into the belfry, at the foot onto the ground. You can look and fight while you hang.
static func tick_climb(p: Player, delta: float) -> void:
	var climbs := p.world.campana_climbs
	if p.dead or p.climbing < 0 or p.climbing >= climbs.size():
		p.climbing = -1
		p.remove_meta("ladder_move")
		return
	var c: Dictionary = climbs[p.climbing]
	var foot: Vector3 = c["foot"]
	var top: Vector3 = c["top"]
	var out: Vector3 = c["out"]
	# A move on or off it, under way: nothing else until it is done.
	var moving: Array = p.get_meta("ladder_move", [])
	if not moving.is_empty():
		var from: Vector3 = moving[0]
		var to: Vector3 = moving[1]
		var f := minf(1.0, float(moving[2]) + delta / float(moving[3]))
		moving[2] = f
		var e := smoothstep(0.0, 1.0, f)
		var was := p.global_position
		var lift := 0.0
		match str(moving[4]):
			"top": lift = sin(f * PI) * 0.45 # up over the edge and down into the belfry
			"foot": lift = sin(f * PI) * 0.12
		p.global_position = from.lerp(to, e) + Vector3.UP * lift
		p.velocity = (p.global_position - was) / maxf(delta, 0.001)
		p.deck_walk = LADDER_SPEED * 0.6
		if f >= 1.0:
			p.remove_meta("ladder_move")
			if str(moving[4]) != "on":
				p.climbing = -1
				p.velocity = Vector3.ZERO
				p.deck_walk = 0.0
				p.set_meta("ladder_free_at", p.world.now + 0.6)
				p.sfx("step", -10.0, 1.0, 0.1)
		return
	if p.input_jump:
		p.input_jump = false
		p.climbing = -1
		p.velocity = out * 3.0 + Vector3.UP * 2.0
		return
	var length := maxf(1.0, top.y - foot.y)
	var push := -p.input_move.y
	var rung_was := p.climb_t * length / LADDER_RUNG
	if absf(push) > 0.25:
		# A pull is quickest mid-reach and slow at each grip.
		var reach := fposmod(rung_was, 1.0)
		var pace := 0.45 + 1.1 * sin(reach * PI) ** 2
		p.climb_t = clampf(p.climb_t + signf(push) * LADDER_SPEED * pace * delta / length, 0.0, 1.0)
		p.deck_walk = LADDER_SPEED
	else:
		p.deck_walk = 0.0
	var rung_now := p.climb_t * length / LADDER_RUNG
	if floori(rung_now) != floori(rung_was):
		p.sfx("ladder_grab", -14.0, randf_range(0.9, 1.15), 0.0)
	p.climb_sway = sin(rung_now * PI)
	var was := p.global_position
	p.global_position = foot.lerp(top, p.climb_t) + out * LADDER_OFF
	p.velocity = (p.global_position - was) / maxf(delta, 0.001)
	if p.climb_t >= 1.0 and push > 0.25:
		# Over the top, facing into the belfry, away from the ladder, so walking on does not take it down
		# again.
		var into: Vector3 = -(c["down"] as Vector3)
		p.yaw = atan2(-into.x, -into.z)
		p.rotation.y = p.yaw
		p.set_meta("ladder_move", [p.global_position, c["off"], 0.0, LADDER_DISMOUNT, "top"])
		if int(c["tower"]) >= 0:
			p.say("Up the tower! Cut down its Silencers")
		else:
			p.say("The Carillon's belfry")
	elif p.climb_t <= 0.0 and push < -0.25:
		p.set_meta("ladder_move", [p.global_position, foot + out * (LADDER_OFF + 0.6), 0.0, LADDER_MOUNT, "foot"])


## The place someone aboard is drawn at, from their deck position (Avatar, for the other phones).
func deck_point(ship_index: int, local: Vector3) -> Vector3:
	if ship_index < 0 or ship_index >= ships.size():
		return local
	return ships[ship_index].deck_transform() * local


# --- What the HUD says ------------------------------------------------------------------------------

## Under the clock: how many bells ring, and the rope this player is ringing.
func hud_chips(p: Player) -> Array:
	var out: Array = []
	var red := Color(1.0, 0.5, 0.4)
	out.append(["Bells %d/%d" % [ringing_count(), TOWERS], "bell", BRASS if ringing_count() * 2 > TOWERS else red])
	# The one thing that matters most to you now.
	var i := _ringing_by(p)
	var cut := -1
	for k in TOWERS:
		if ringing[k] and progress[k] > 0.0 and (cut < 0 or progress[k] > progress[cut]):
			cut = k
	if i >= 0 and not ringing[i]:
		if threatened(i):
			out.append(["Clear the tribes off the rope", "bell", red])
		elif CampanaMind.muffled_by_living(world, i):
			out.append(["Kill the Silencer up the ladder", "bell", red])
		else:
			out.append(["Ringing: %d%%" % floori(progress[i] * 100.0), "bell", BRASS])
	elif cut >= 0:
		out.append(["Rope being cut at %s: %d%%" % [short_name(cut), floori(progress[cut] * 100.0)], "bell", red])
	elif in_sanctuary:
		out.append(["Sanctuary: healing", "heart", EffectText.COLORS["heal"]])
	elif blessed:
		out.append(["Bell's blessing: +%d%% damage, healing" % roundi(BLESS_DAMAGE * 100.0), "bell", BRASS])
	else:
		var near := -1
		var best := INF
		for k in TOWERS:
			if not ringing[k]:
				var d := p.global_position.distance_to(tower(k)["rope_at"])
				if d < best:
					best = d
					near = k
		if near >= 0:
			out.append(["Silent: %s, %d m" % [short_name(near), roundi(best)], "bell", red])
	# The ferries: at the stop nearest you (the cove's beach or the Boarding Stage), when one boards.
	if p.aboard < 0 and not ferries.is_empty():
		var stop := nearest_stop(p.global_position)
		if not stop.is_empty() and p.global_position.distance_to(stop["at"]) < 70.0:
			var next := next_boarding(stop["name"], ship_clock())
			var ferry: Airship = ferries[int(next[2])]
			if float(next[0]) <= 0.0:
				out.append(["%s boards: %d s left" % [ferry.title, ceili(float(next[1]))], "anchor", BRASS])
			else:
				out.append(["Airship in %d s" % ceili(float(next[0])), "anchor", Color(0.85, 0.8, 0.7)])
	return out


# --- The Armada's soldiers at work (Ally._tick_own) ---------------------------------------------------

const ARMADA_SIGHT := 28.0
const ARMADA_LEASH := 18.0 # how far from its post a guard goes after something (a marching soldier: any)
const ARMADA_SPEED := {"armada_musketeer": 5.0, "armada_halberdier": 5.2, "steam_grenadier": 4.2, "armada_bellringer": 5.6, "woken_warden": 4.6}
const ARMADA_BLOW := {"armada_halberdier": 0.75, "steam_grenadier": 1.1, "armada_bellringer": 0.35, "armada_musketeer": 0.45, "woken_warden": 1.0}
const MUSKET_SHOT := 0.8 # of a weapon blow
const MUSKET_EVERY := 2.4
const MUSKET_REACH := 30.0
const GRENADE_EVERY := 7.0
const GRENADE_REACH := 3.0
const GRENADE_POWER := 1.2 # of a weapon blow
const GRENADE_STUN := 1.0


static func tick_armada(a: Ally, delta: float) -> void:
	var w := a.world
	var war: Node = w.campana_war if w.campana_war else w.astra_war
	if war == null:
		return
	if a._foe and not a._foe.is_alive():
		a._foe = null
	# Coming down under a canopy: steering for its landing, falling slowly, then on its feet.
	if a.has_meta("drop_to"):
		var to: Vector3 = a.get_meta("drop_to")
		var across := Vector3(to.x - a.position.x, 0, to.z - a.position.z)
		var step := across.limit_length(DROP_GLIDE * delta)
		a.position += step + Vector3.DOWN * DROP_FALL * delta
		if across.length() > 0.5:
			a.rotation.y = lerp_angle(a.rotation.y, atan2(across.x, across.z), minf(1.0, delta * 4.0))
		a._play("Jump_Idle" if a._anim and a._anim.has_animation("Jump_Idle") else "Idle")
		var ground := w.ground_at(a.position)
		if a.position.y <= ground + 0.05:
			a.position.y = ground
			a.remove_meta("drop_to")
			a._current = ""
			w.sfx_at("armada_land", a.position, -5.0)
		return
	# Where it is going, worked out with its thinking (a few times a second), not every step.
	var home: Vector3 = a.get_meta("home", Vector3.INF)
	if a._think <= 0.0 or not a.has_meta("home"):
		home = war.armada_home(a)
		a.set_meta("home", home)
	if a._think <= 0.0:
		a._think = 0.3
		a._foe = w.nearest_zombie(a.global_position + Vector3.UP, ARMADA_SIGHT, true)
		if a._foe and home != Vector3.INF and int(a.get_meta("tower", -1)) >= 0 and Vector2(a._foe.position.x - home.x, a._foe.position.z - home.z).length() > ARMADA_LEASH + ARMADA_SIGHT * 0.5:
			a._foe = null # (a guard keeps near its bell)
		if a.kind == "armada_bellringer" and a._foe and a._foe.position.distance_to(a.position) > 4.0:
			a._foe = null # a bellringer goes for its rope, and fights only what is on top of it
	var rally: float = war.rally_at(a.position)
	var dir := Vector3.ZERO
	var speed: float = ARMADA_SPEED.get(a.kind, 5.0)
	if a._foe:
		var to := a._foe.position - a.position
		to.y = 0.0
		if a.kind == "armada_musketeer":
			if a._cooldown <= 0.0 and to.length() < MUSKET_REACH:
				a._cooldown = MUSKET_EVERY * randf_range(0.85, 1.15)
				musket_shot(w, a.position + Vector3.UP * 1.45 + to.normalized() * 0.6, a._foe.centre(), WeaponDefs.DAMAGE * MUSKET_SHOT * rally)
				a._attack_left = 0.4
				a._current = ""
				a._play("2H_Ranged_Shoot", 1.6)
			if to.length() < 4.0:
				dir = -to.normalized() # a musketeer keeps out of reach of blades
		else:
			var reach := Ally.ATTACK_RANGE + (0.6 if a.kind in ["armada_halberdier", "woken_warden"] else 0.3 if a.kind == "steam_grenadier" else 0.0)
			if to.length() > reach * 0.8:
				dir = to.normalized()
			if a.kind == "steam_grenadier" and a._strike_left <= 0.0 and to.length() > 4.0 and to.length() < 16.0:
				a._strike_left = GRENADE_EVERY
				_grenade(w, a, a._foe.position, rally)
			if to.length() < reach and a._cooldown <= 0.0:
				a._cooldown = Ally.ATTACK_EVERY * (1.4 if a.kind == "steam_grenadier" else 1.0)
				a._attack_left = 0.5
				a._current = ""
				a._play("2H_Melee_Attack_Chop" if a.kind == "steam_grenadier" and a._anim and a._anim.has_animation("2H_Melee_Attack_Chop") else "1H_Melee_Attack_Chop", 1.5)
				a._foe.next_hitter = -1 # nobody's kill
				a._foe.take_damage(WeaponDefs.DAMAGE * float(ARMADA_BLOW.get(a.kind, 0.6)) * rally, to.normalized(), 4.0 if a.kind == "steam_grenadier" else 2.0, a._foe.centre())
				w.sfx_at("clang", a.position, -9.0)
		if to.length() > 0.01:
			a.rotation.y = lerp_angle(a.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 9.0))
	elif home != Vector3.INF:
		var to := home - a.position
		to.y = 0.0
		if to.length() > (0.8 if a.kind == "armada_bellringer" else 1.6):
			# The way there by the paths, planned again now and then (it is a long march, up the tiers).
			dir = to.normalized()
			if to.length() > 6.0:
				var way: PackedVector3Array = a.get_meta("way", PackedVector3Array())
				var aim: Vector3 = a.get_meta("way_to", Vector3.INF)
				if w.now >= float(a.get_meta("way_at", 0.0)) or aim.distance_to(home) > 4.0:
					a.set_meta("way_to", home)
					a.set_meta("way_at", w.now + (2.0 if to.length() < 40.0 else 4.0) + randf() * 1.5)
					w.grid.ask(a.position, w.astra_war.waypoint(a.position, home) if w.astra_war else home, false, func(found: PackedVector3Array) -> void:
						if is_instance_valid(a):
							a.set_meta("way", found))
					way = a.get_meta("way", PackedVector3Array())
				while way.size() > 1 and Vector2(way[0].x - a.position.x, way[0].z - a.position.z).length() < 1.2:
					way.remove_at(0)
				if way.size() > 0:
					var d := Vector3(way[0].x - a.position.x, 0, way[0].z - a.position.z)
					if d.length() > 0.3:
						dir = d.normalized()
					a.set_meta("way", way)
			a.rotation.y = lerp_angle(a.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 7.0))
		elif a.kind == "armada_bellringer":
			a._current = ""
			a._play("PickUp" if a._anim and a._anim.has_animation("PickUp") else "Idle", 0.8)
	a._strike_left -= delta
	if a._attack_left > 0.0:
		dir = Vector3.ZERO
	a.velocity = dir * speed
	a.move_and_slide()
	a.position.y = w.ground_at(a.position)
	if a._attack_left <= 0.0 and (dir != Vector3.ZERO or a.kind != "armada_bellringer"):
		a._play("Running_A" if dir != Vector3.ZERO else "Idle")


## A musket ball from a soldier of the Armada: flat and fast, and nobody's kill.
static func musket_shot(w: World, from: Vector3, target: Vector3, dmg: float) -> void:
	var speed := 70.0
	var vel := (target - from).normalized() * speed
	var shot := w._launch(Projectile.Kind.ARROW, w._shot_mesh("musket_ball"), from, vel, 0.0, MUSKET_REACH + 4.0, dmg, 1.0)
	if shot:
		shot.garrison = true
		if Net.active():
			Net.shot(6, from, vel, 0.0, MUSKET_REACH + 4.0, false, Color.WHITE)
	w.sfx_at("swivel_shot", from, -10.0)


## A Steam Grenadier's bell-grenade: lobbed, it bursts where it lands, hurting and staggering the tribes.
static func _grenade(w: World, a: Ally, at: Vector3, rally: float) -> void:
	var land := at + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0))
	land.y = w.ground_at(land)
	var t := a.create_tween()
	t.tween_interval(0.7)
	t.tween_callback(func() -> void:
		if not is_instance_valid(w):
			return
		w.fx_ring(land + Vector3.UP * 0.2, GRENADE_REACH, Color(1.0, 0.7, 0.3))
		w.sfx_at("grenade_burst", land, 0.0)
		for z: Zombie in w.zombies:
			if z.is_alive() and not z.flies and z.position.distance_to(land) < GRENADE_REACH:
				z.next_hitter = -1
				var away := z.position - land
				away.y = 0.0
				z.take_damage(WeaponDefs.DAMAGE * GRENADE_POWER * rally, away.normalized() if away.length() > 0.1 else Vector3.FORWARD, 5.0, z.centre())
				z.stun(GRENADE_STUN))
