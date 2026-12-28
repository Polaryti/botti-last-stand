class_name World
extends Node3D
## Owns the map, active entities and every combat rule that touches several objects.
## Spawning and damage live here so a multiplayer host can run them alone later.

signal player_died
signal dawn_reached
signal fort_lost
signal astra_lost # the Armada has gone home (AstraWar), on a phone alone

static var HALF_SIZE := 110.0 # default for legacy callers; each world keeps its own extent
var half_size := 110.0
var _falls: Array[Dictionary] = [] # see note_fall
const LANE_SPAWN_BACK := 4.5 # metres behind a lane's foot, towards its rift, where its enemies step out
const LANE_SPAWN_SPREAD := 4.0
const REACH_EDGE := 5 # metres from the edge of the map that count as out of reach: the forest wall stands there
var _reach := PackedByteArray() # see in_reach
var _feast_spawn_bands: Array[Array] = []
var _feast_spawn_count: Array[PackedInt32Array] = []
const SHUN_WEIGHT := 12.0 # how much longer a way through shunned ground counts than one round it
var shunned: Array[Vector3] = [] # circles to keep off: x, z, radius (see shun_ground)
const PATHS_PER_FRAME := 1
const SKY_EVERY := 0.15
const BELL_GAP := 0.5
const NIGHT_BG := Color(0.035, 0.055, 0.1)
const DAWN_BG := Color(0.78, 0.6, 0.46)
const NIGHT_AMBIENT := Color(0.43, 0.51, 0.72)
const DAWN_AMBIENT := Color(0.74, 0.66, 0.68)
const NIGHT_FOG := Color(0.05, 0.08, 0.13)
const DAWN_FOG := Color(0.92, 0.66, 0.46)

static var _shadow_mesh: QuadMesh
static var _arrow_mesh: Mesh
static var _stone_mesh: Mesh
static var _musket_ball_mesh: Mesh
var _bee_mesh: Mesh # the Honeycomb's bees (bee_swarm_fx)
static var _keg_mesh: Mesh
static var _shard_mesh: Mesh
var _ember_spark_mat: StandardMaterial3D
static var _fireball_mesh: Mesh
static var _bolt_mesh: ArrayMesh
static var _axe_proj: Mesh
static var _orb_meshes := {}
static var _glow_material_cache := {}
static var _flame_mesh: BoxMesh
static var _mist_warmed_quality := -1
static var _warmed_quality := -1
static var _lands := {} # the land takes a moment to work out, and it never changes

var mist_storms: Array[MistStorm] = [] # every Mist Storm raging or gathering now
## The newest Mist Storm, if there is one.
var mist_storm: MistStorm:
	get: return mist_storms.back() if not mist_storms.is_empty() else null
var damage_numbers: DamageNumbers
var _glows_open := true # halos are gathered until the map is built
var _glow_batches := {}
var _scenery: Array[Array] = [] # [node, where, reach squared]: see add_scenery
var _storm_inside := false # whether whoever is looking stood in a storm last frame
var mist_seals: Array[MistSeal] = []
var _support_save_windows := {} # victim -> next co-op save credit
var _attack_windows := {} # target -> next opening; host-owned, independent for separated teammates
var _heavy_attacks := {} # target -> enemy whose special warning is already in progress
const ATTACK_GAP := 0.48
const SPECIAL_GAP := 1.12
const CROWD_CELL := 4.0
const CROWD_INDEX_MIN := 64
var _crowd_cells: Dictionary[Vector2i, Array] = {}
var _crowd_index_dirty := true
var feast_pips: Array[FeastPips] = []
var stone_chains: Array = [] # each line of stones in the Mists, in order, by the middle of each top
var mode: int = Game.Mode.MENU
var grid: PathGrid
var terrain: Terrain
var fort: Fort
var wood_spots: Array[Vector3] = []
var yard_wood_spots: Array[Vector3] = []
var map_roads: Array = []
## Landmarks the Map screen draws beyond the land and roads: {kind, at, dir, size}, from the map's builders.
var map_features: Array[Dictionary] = []
var weather: Weather
var fog: ClosingFog
var play_half := 110.0
var start_spots: Array[Vector3] = []
var dummy_spots: Array[Vector3] = []
var rival_spots: Array[Vector3] = []
## On a stronghold with lanes: {kind: lane, muster or post, gate, at} (see MapSpot).
var lane_marks: Array[Dictionary] = []
var guild_marks: Array[Dictionary] = [] # the Trappers' Guild's places on the Valleys (MapSpot)
var guild: TrappersGuild
## Mist Bastion's Mist Soldiers (null on every other map).
var garrison: Garrison
var stands: Array[Dictionary] = [] # the Sandbox's rows of things to try
var _enemy_blocks: StaticBody3D
var _windows: StaticBody3D
var portals: MistPortals
## Astravale (AstraWar, MapAstra): the war for it, or null; what moves there by itself; its bridges of light;
## the Orchard's trees ({"at", "high", "hue", "seed"}), the Court's plinths ({"at", "yaw"}), the middle of the
## Mirror Lake's water and the foot of the Observatory's well.
var astra_war: AstraWar
var land: LandRule # what makes Gelmar or Alhora its own (LandRule), or null
var gelmar_ice: GelmarIce
var times: AlhoraTimes # Alhora's two times
var faces: TornadaFaces # and the two faces of each of Tornada's districts
var air: Ambience # Gelmar's and Alhora's: their storms
var astra_sights: AstraSights
var light_bridges: Array[LightBridge] = []
var astra_trees: Array[Dictionary] = []
var astra_statues: Array[Dictionary] = [] # the Sleeping Court's: where each stands, where it steps down to, whether it still stands
var astra_guard: MultiMeshInstance3D # and all of them drawn
var astra_lake := Vector3.INF
var astra_well := Vector3.INF
var caches: MistCaches
var _ledge_body: StaticBody3D
var night_bg := NIGHT_BG
var night_ambient := NIGHT_AMBIENT
var night_fog_colour := NIGHT_FOG
var night_fog := 0.03
var day_fog := 0.006
var night_sky_shows := true
var daylight := false # a land where it is never night (Astravale)
var inner_sun: InnerSun # Endins: the sun in the middle of it, and whose half of it is in the light
var endins_life: EndinsLife # what moves on it by itself (EndinsWorks)
var endins_statues: EndinsStatues # and its guardians as they stand by day (MapEndins, EndinsWar)
var day_here := 1.0 # there: how much of its day there is where whoever plays here stands
var night_moon_colour := Color(0.6, 0.7, 1.0)
var night_moon := 0.5
var hollow_mist := 0.55 # how thick the mist lies in the hollows at night, for each land
var _wet := -1.0 # (WETNESS in the shaders: not known yet)
var _beams: Array = [] # lanterns' cones of light, gathered while the map is built (add_beam)
static var _beam_look: ShaderMaterial
var baked_dark := LightBake.DARK
const FALL_DEATH := -12.0 # below this on the islands, you have fallen off the world
var director: Director
var player: Player
## Whose doing it is, while a bot acts on the host. Kills, hits and rivals are counted for them.
var actor: Player
var bots: Array[BotPlayer] = [] # the host's bots in this world
var players: Array[Target] = []
var allies: Array[Ally] = []
var _spare_allies := {} # kind -> resting bodies, ready to be used again
var bell: Node3D
var church_door := Vector3(0, 0, -36)
var zombies: Array[Zombie] = []
var pickups: Array[Pickup] = []
var loot_spots: Array[Vector3] = []
var cache_spots: Array[Vector3] = [] # where the ruins keep better things than lie about elsewhere
var salvage_spots: Array[Transform3D] = [] # Port Vael: the wrecks' sea chests (MistTide)
var vael_approaches: Array[Vector3] = []
var vael_sites: VaelSites
# The Lantern Road (Last Light): its road lanterns (where each flame hangs), its waystations, the top
# of its lighthouse, and the run itself.
var road_lanterns: Array[Vector3] = []
var waystations: Array[Transform3D] = []
var lighthouse_top := Vector3.INF
var last_light: LastLight
var tide: MistTide # Port Vael's Mist Tide, or null
var isle_sea: IsleSea # the sea round an island of the archipelago, or null
var fonta_rites: FontaRites # Fontanova's braziers, altars, tides and blooms, or null
var selva_hunt: SelvaHunt # Selvaria's lodges, horn, quarry and thickets, or null
var fonta_trails: FontaTrails # the trails Fontanova's snails leave, made when the first one crawls
var _tide_fog := 1.0 # how much thicker the tide makes the fog
var shrines: Array[Dictionary] = [] # {at, blessing, glow: Array[Node3D]}: see MesenllaBuilder.shrine
var watchtowers: Array[Dictionary] = [] # {at, basis, high, parts: Array[Node3D]}: towers that can be brought down
var camp_fallen := false # the Valleys' camp, shelled and lost to the mist
var fallen_camp := Vector3.INF # where it was, and how far it reached (w: radius)
var fallen_radius := 0.0
const PICKUP_APART := 6.0
const WOOD_GATE_CLEARANCE := 18.0 # forest wood: out of the gates' approaches
const STEEP_RISE := 0.9 # metres a metre: steeper than this, mobs cannot walk up it (they slide at 45°)
const WOOD_NEAR_GATE_CLEARANCE := 9.0 # wood by the walls: off the gateway itself
## Where new Fort wood lies: by the walls (6 to 15 m out), in the field (15 to 30 m) or in the woods.
const WOOD_BANDS := {"near": 0.45, "field": 0.3, "forest": 0.25}
var tree_spots: Array[Vector3] = []
var pack_until := {} # Venadora's Pack: each member's peer -> until when (AscendantKit.horn)
var pack_rules := {} # what a Brought Down does: the horn's sounder's (AscendantKit.horn)
var tree_girth: Array[float] = [] # each tree's trunk radius a man's height up, where known (Selvaria), else 0
var hive_spots: Array[Vector3] = [] # Where the map grows its beehives (MapSpot "hive")
var grotto_rites := {} # Fontanova: the Oracle's Grotto's braziers, sealed door and relic (FontaRites)
var altar_spots: Array[Dictionary] = [] # Fontanova: the lesser gods' altars, {god, at} (FontaRites)
var spider_trunks: Array[Dictionary] = [] # Fontanova: tree trunks a spider can cling to, {at, girth, high}
var thickets: Array[Vector3] = [] # Selvaria: undergrowth deep enough to hide in, (x, z, radius) (MapSelva)
var smoke_cover: Array[Vector3] = [] # Selvaria: the charcoal clamp's smoke, which hides as a thicket does (x, z, radius)
var sanctuary_spots: Array[Dictionary] = [] # Selvaria: the hunting lodges, {lodge, name, at} (MapSelva)
var springbough_spots: Array[Transform3D] = [] # Selvaria: where Springboughs are set, facing the trail (MapSelva)
var heart_oak_at := Vector3.INF # Selvaria: the Heart Oak's foot, where Venadora flees to (MapSelva, VenaMind)
var trophy_hall_gate: Variant = null # Selvaria: the Trophy Hall's gate, a Transform3D on the ground, +Z out (MapSelva)
var campana_towers: Array[Dictionary] = [] # Campanara: the five bell towers (CampanaBuilder.bell_tower)
var campana_lifts: Array[Dictionary] = [] # Campanara's bell-lifts (CampanaCity.bell_lift): foot, rise, basis, landing
var campana_sanctuary: Dictionary = {} # Campanara: the Temple Beneath's hall, where players heal (CampanaWar)
var campana_climbs: Array[Dictionary] = [] # Campanara's ladders players climb (CampanaWar.try_climb): foot, top, off, tower
var carillon := {} # Campanara: the Carillon's clock tower, its faces, bells and jacquemarts (CampanaBuilder.carillon)
var campana_stage := Transform3D() # Campanara: the ferry's boarding stage, at its deck's height (CampanaBuilder.boarding_stage)
var campana_chimneys: Array[Vector3] = [] # Campanara: the foundry chimneys' mouths, for their smoke
var campana_war: CampanaWar # Campanara: the battle for the bells, or null
var selva_hall: SelvaHall # Selvaria: the Trophy Hall's gate, its pegs and its reward, or null
var stampedes: Array[SelvaStampede] = [] # Selvaria: the Hunted running now, or about to (each leaves it as it ends)
var forest_wood_spots: Array[Vector3] = []
var near_wood_spots: Array[Vector3] = []
var field_wood_spots: Array[Vector3] = []
var perches: Array[Vector3] = []
var crop_spots: Array[Vector3] = []
var pois: Array[Vector3] = []
var menu_camera: Camera3D

var _body: StaticBody3D
var _barriers: StaticBody3D
var _spinners: Array[Dictionary] = []
var _water_material: ShaderMaterial
var voiced := {} # when each creature's voice was last raised (Zombie._say)
var lit_waters: Array[ShaderMaterial] = [] # other water that follows the dawn (MapSelva.water_material)
var _pools := {}
var _by_id: Array[Zombie] = []
var _pickup_ids := {}
var _next_pickup_id := 1
var _warming := false
var _next_crow_dive := 0.0
var fires: Array[Dictionary] = [] # {at, radius, heals, light}
var lamps: Array = [] # every fire and lamp of the map, for the light bake: [where, colour, energy, reach, fall] (add_lamp)
var _fire_timer := 0.0
var _mist_pool: Array[CPUParticles3D] = []
var _next_mist := 0
var _dome: MeshInstance3D
var _dome_left := 0.0
var _ally_seq := 0
var _remote_allies := {} # "peer:index" -> Ally
var map_marks: Array[Dictionary] = []
var indoors: Array[Rect2] = []
var _projectiles: Array[Projectile] = []
var _impacts: Array[Sprite3D] = []
var _impact_life: Array[float] = []
var _gore: Array[CPUParticles3D] = []
var _bolt: MeshInstance3D
var _bolt_life := 0.0
var _next_impact := 0
const IMPACT_TIME := 0.13 # seconds a blow's star shows
var _next_gore := 0
var _rests: Array[CPUParticles3D] = []
var _next_rest := 0
var _dusts: Array[CPUParticles3D] = []
var _next_dust := 0
var _mote_mesh: SphereMesh
var _scan_timer := 0.0
var _orbit := 0.0
var _path_budget := 0
var _env: Environment
var _moon: DirectionalLight3D
const CLOUDS := preload("res://assets/sprites/clouds.png") # clouds.gdshaderinc: the sky, the stars and every water
const MOON_TURN := Vector3(-48.0, -32.0, 0.0) # degrees: the way the moonlight falls
const MOON_DIR := Vector3(-0.3546, 0.7431, 0.5675) # and where it comes from: there the moon hangs, and shadows are baked by it
var _sky_root: Node3D
var _night_dome: MeshInstance3D
var _star_material: ShaderMaterial
var _burn_lights: Array[OmniLight3D] = []
var _burning: Array[Zombie] = []
var _lit_burning: Array[Zombie] = []
var _lit_burning_distances := PackedFloat64Array()
var _bell_swing := 0.0
var _bell_strokes := 0
var _bell_wait := 0.0
var _blast: MeshInstance3D
var ground_marks: GroundMarks
var _ray := PhysicsRayQueryParameters3D.new()
var _ray_met := PhysicsIntersectRayResult3D.new()
var _blast_mat: StandardMaterial3D
var _blast_life := 0.0
var _puddles: Array[MeshInstance3D] = []
var _puddle_life: Array[float] = []
var _puddle_fire: Array[bool] = []
var _puddle_size: Array[float] = []
var _puddle_shown_only: Array[bool] = []
var _puddle_owner: Array[int] = [] # who made it, by peer id: whoever they fight is hurt by it
var _sparks: Array[MeshInstance3D] = []
var _spark_life: Array[float] = []
var _next_spark := 0
var _sentries: Array[Dictionary] = []
var _sentry_look: Mesh
var _stand_items: Array[Dictionary] = []
var _fire_puddle: StandardMaterial3D
const PATCHES := 20 # of fire and poison on the ground at once (a Magitechian's Hot Soles leave some sixteen)
var _rings: Array[Dictionary] = []
var _aim_ring: MeshInstance3D
var _next_ring := 0
const RING_TIME := 0.55
var _next_puddle := 0
var _poison_tick := 0.0
var _traps: Array[Dictionary] = []
static var _trap_mesh: Mesh
var _lanterns: Array[OmniLight3D] = []
var _sky_material: ShaderMaterial
var no_perches := false # (the search for them: tests/perches.gd)
var _dawn_done := false
var _sky_timer := 0.0
var _sky_value := -1.0
var _last_dawn := 0.0
var _ambient_now := 0.5
var _moon_now := 0.5
var _moon_colour := Color(0.6, 0.7, 1.0)
var _fog_now := 0.03
var _fog_thick := 1.0
## The dark under the trees where whoever is looking stands (SelvaNight, DEC-027): how much of the
## night's ambient light, moonlight and fog clarity is left, and the colour the fog darkens to. 1, 1, 1
## and no darkening everywhere else.
var shade_ambient := 1.0
var shade_moon := 1.0
var shade_fog := 1.0
var shade_fog_colour := Color(0, 0, 0, 0) # (its alpha: how far the fog's colour goes to it)
var _fog_colour_now := Color.BLACK
var selva_night: SelvaNight
var view_at := Vector3.ZERO
var view_forward := Vector3.ZERO
var surveys := {} # Cartographer's peer -> SurveyNet
var map_id := "village" # which map: village, mists, fort, mesenlla
var aid_level := 0 # the level of an Archipelago island's Map Upgrade in this match (IslandAid), or 0
var aid: IslandAid
var now := 0.0 # game seconds: unlike the system clock, these stop during a pause


static func make_blob_shadow(size: float) -> MeshInstance3D:
	if _shadow_mesh == null:
		_shadow_mesh = QuadMesh.new()
		_shadow_mesh.size = Vector2(1.4, 1.4)
		_shadow_mesh.orientation = PlaneMesh.FACE_Y
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = load("res://assets/sprites/blob_shadow.png")
		m.albedo_color = Color(0, 0, 0, 0.55)
		_shadow_mesh.material = m
	var s := MeshInstance3D.new()
	s.mesh = _shadow_mesh
	s.scale = Vector3(size, 1, size)
	s.position.y = 0.06
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


static func make_flames() -> CPUParticles3D:
	if _flame_mesh == null:
		_flame_mesh = BoxMesh.new()
		_flame_mesh.size = Vector3.ONE * 0.13
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flame_mesh.material = m
	var p := CPUParticles3D.new()
	p.mesh = _flame_mesh
	p.amount = 14
	p.lifetime = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.22, 0.65, 0.22)
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0, 2.0, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.25))
	ramp.set_color(1, Color(0.85, 0.15, 0.03))
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	return p


func setup(game_mode: int) -> void:
	mode = game_mode
	var file := _map_file()
	Sfx.use_music("menu" if mode == Game.Mode.MENU else "thalys" if file.contains("thalys") else "bastion" if file.contains("bastion") else "gelmar" if file.contains("gelmar") else "rodamon" if file.contains("rodamon") else "fort" if mode == Game.Mode.FORT else "mists" if file.contains("mists") else "mesenlla" if file.contains("mesenlla") else "vael" if file.contains("vael") else "fontanova" if file.contains("fontanova") else "selvaria" if file.contains("selvaria") else "campanara" if file.contains("campanara") else "alhora" if file.contains("alhora") else "astravale" if file.contains("astravale") else "endins" if file.contains("endins") else "tornada" if file.contains("tornada") else "titella" if file.contains("titella") else "lantern" if file.contains("lantern") else "village")
	var map: MapRoot = (load(file) as PackedScene).instantiate()
	map_id = map.look if map.look != "village" else ("mists" if file.contains("mists") else "fort" if file.contains("fort") else "village")
	aid_level = IslandAid.level_for(map_id, mode)
	Terrain.use_half(map.land_half)
	half_size = float(map.land_half)
	HALF_SIZE = half_size
	grid = PathGrid.new(int(half_size * 2.0))
	var kept := MapStore.open(file, Game.quality)
	if not _lands.has(file):
		var t := Terrain.new()
		if kept:
			t.known_shape = kept.heights
			t.known_cut = kept.cut
		map.plan_land(t)
		_lands[file] = t
	terrain = _lands[file]
	# The map's solid things go onto these while they are out of the scene, and the bodies go in once it
	# is built: a body in the scene takes each new shape more slowly the more it has (a forest of trunks
	# took longer to give its colliders than to plant), out of it all at once costs next to nothing.
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	_barriers = StaticBody3D.new()
	_barriers.collision_layer = Terrain.BARRIER
	_barriers.collision_mask = 0
	_windows = StaticBody3D.new()
	_windows.collision_layer = Terrain.BARRIER | Terrain.WINDOW
	_windows.collision_mask = 0
	_enemy_blocks = StaticBody3D.new()
	_enemy_blocks.collision_layer = Terrain.ENEMY_ONLY
	_enemy_blocks.collision_mask = 0
	var ground := StaticBody3D.new()
	ground.collision_layer = Terrain.LAYER
	ground.collision_mask = 0
	var ground_shape := CollisionShape3D.new()
	ground_shape.shape = terrain.collision_shape()
	ground.add_child(ground_shape)
	add_child(ground)
	if terrain.tier.is_valid(): # its walls stop those who walk by the height of the ground, too
		var walls := ConcavePolygonShape3D.new()
		walls.backface_collision = true
		walls.set_faces(LandCut.wall_faces(terrain, LandCut.STEP))
		var stands := CollisionShape3D.new()
		stands.shape = walls
		_body.add_child(stands)
	_build_environment()
	var builder := MapBuilder.new(self, terrain)
	builder.quality = Game.quality
	builder.grass_tufts = int(Game.grass_count() * map.grass)
	builder.skip_beyond = mode == Game.Mode.MENU
	builder.walkless = mode == Game.Mode.MENU
	# The title screen's camera flies high over the valley, so its grass and flowers are drawn much
	# further off than a player on foot would need.
	builder.sight = 3.0 if mode == Game.Mode.MENU else 1.0
	if mode == Game.Mode.MENU:
		builder.grass_tufts *= 2 # and seen from up there, thin grass looks like none
	var built_from := get_child_count()
	if kept:
		FontaFlora.remember(builder, map.look, kept)
	builder.build(map)
	MapStore.close()
	for solid: StaticBody3D in [_body, _barriers, _windows, _enemy_blocks]:
		add_child(solid)
	flush_glows()
	flush_beams()
	LightBake.use(file, terrain, builder.ground_tint(), baked_dark)
	_part_lamplight()
	StaticBatch.run(self, built_from)
	_stand_in_baked_light(built_from)
	if times:
		times.settle(file, builder.ground_tint())
	if faces:
		faces.settle()
	damage_numbers = DamageNumbers.new()
	add_child(damage_numbers)
	map.free()
	if fort:
		for mark: Dictionary in lane_marks:
			if mark["kind"] == "lane":
				fort.add_lane(int(mark["gate"]), mark["at"])
			elif mark["kind"] == "lane_way":
				fort.add_lane_way(int(mark["gate"]), mark["at"])
		fort.lay_ways()
	# The title screen's paths are never walked: no need to work them out each time it comes back.
	if mode != Game.Mode.MENU:
		if terrain.seaside():
			grid.block_steep(terrain, STEEP_RISE)
			grid.block_chasms(terrain)
			grid.block_off_decks(terrain)
			grid.fine_only = true
		if map_id in ["gelmar", "alhora", "rodamon", "titella"]:
			grid.fine_only = true # (its ways open and shut)
		if map_id == "astravale":
			grid.fine_only = true # its regions are small, and AstraWar.waypoint leads from one to the next
		if map_id in ["endins", "tornada"]:
			grid.fine_only = true # a terrace's wall is a line between two levels, and the stairs are few
		grid.astar.update()
		grid.build_far_grid()
		if map_id in ["selvaria", "campanara", "endins", "tornada"]:
			grid.build_mid_grid(terrain.bridges())
		if map_id == "thalys" and not Net.is_client():
			_prepare_feast_spawns()
	prepare_forest_wood()
	if map_id == "astravale":
		_astra_look()
	elif map_id == "endins":
		_endins_look()
	elif map_id == "tornada":
		_tornada_look()
	elif map_id == "gelmar":
		_gelmar_look()
	elif map_id == "alhora":
		_alhora_look()
	elif map_id == "rodamon":
		_rodamon_look()
	elif map_id == "titella":
		_titella_look()
	elif terrain.has_islands():
		_mists_look()
	elif map_id in SpawnRules.MESENLLA:
		_mesenlla_look()
	elif map_id in SpawnRules.ARCHIPELAGO:
		_archipelago_look()
	elif map_id in SpawnRules.VAEL:
		_vael_look()
		if map_id == "vael" and mode != Game.Mode.MENU:
			vael_sites = VaelSites.new(self)
	elif mode in [Game.Mode.NIGHT, Game.Mode.FORT]:
		var atmosphere := MistAtmosphere.new()
		atmosphere.name = "VillageAura" if fort == null else "FortAura"
		atmosphere.world = self
		atmosphere.place = MistAtmosphere.Place.VILLAGE if fort == null else MistAtmosphere.Place.FORT
		add_child(atmosphere)
	_build_fx()
	director = Director.new(self)
	add_child(director)
	if map_id == "fontanova" and mode != Game.Mode.MENU:
		fonta_rites = FontaRites.new(self)
		add_child(fonta_rites)
	if map_id == "campanara" and mode != Game.Mode.MENU:
		campana_war = CampanaWar.new(self)
		add_child(campana_war)
		for kind: String in Ally.ARMADA: # (built now: built as they first dropped in, each stopped the picture, LL-124)
			prepare_allies(kind, 3 if kind == "armada_bellringer" or kind == "steam_grenadier" else 4)
	if mode != Game.Mode.MENU:
		astra_war = AstraWar.make(self)
	if astra_war:
		add_child(astra_war)
		for kind: String in ["armada_musketeer", "armada_halberdier", "steam_grenadier"]:
			prepare_allies(kind, 1 if kind == "steam_grenadier" else 2)
	if mode != Game.Mode.MENU:
		land = LandRule.make(self)
		if land:
			add_child(land)
	if map_id == "selvaria" and mode != Game.Mode.MENU:
		selva_hunt = SelvaHunt.new(self)
		add_child(selva_hunt)
		if trophy_hall_gate is Transform3D:
			selva_hall = SelvaHall.build(self, trophy_hall_gate)
	if map_id in SpawnRules.MESENLLA:
		add_child(Ambience.new(self)) # wisps, motes and falling leaves or mist round the camera
	if mode == Game.Mode.MENU:
		menu_camera = Camera3D.new()
		menu_camera.far = 340.0
		menu_camera.fov = 58.0
		add_child(menu_camera)
		if map_id == "astravale":
			menu_camera.far = 1500.0
			title_fleet = TitleFleet.new(self)
			add_child(title_fleet)
		_menu_view()
		director.set_process(false)
		_apply_sky(0.0)
		return
	weather = Weather.new(self)
	add_child(weather)
	if Net.fog_rules():
		fog = ClosingFog.new(self, Net.fog_centre)
		add_child(fog)
	_build_zombie_pools()
	_prepare_mounts()
	prepare_allies("ghost", 1)
	if map_id == "bastion" and fort:
		garrison = Garrison.new(self)
		for kind: String in Garrison.ORDER:
			prepare_allies(kind, 3)
	if aid_level > 0:
		aid = IslandAid.new(self)
		add_child(aid)
		if map_id not in ["campanara", "endins", "tornada"] and aid_level >= 2:
			prepare_allies(IslandAid.kind_for(map_id), 3)
	if TrappersGuild.wanted(self):
		guild = TrappersGuild.new(self, ShopDefs.map_upgrade_level(TrappersGuild.ID))
		add_child(guild)
		if guild.level >= 2:
			prepare_allies("lodge_hunter", 4 if guild.level >= 4 else 2)
	player = Player.new(self)
	add_child(player)
	var start: Vector3 = start_spots[0] if not start_spots.is_empty() else Vector3.ZERO
	player.position = Vector3(start.x, ground_at(start) + 0.05, start.z)
	if fort:
		fort.fallen.connect(_on_fort_fallen)
	players.append(player)
	if Net.active():
		Net.attach(self)
		director.join_game(Net.is_client())
	elif mode == Game.Mode.SANDBOX:
		director.begin_sandbox()
	else:
		director.begin(true)
	_scan_pickups()
	_apply_sky(0.0)
	_start_weather()
	grid.know_parts()


## The host picked tonight's weather for everyone. The Sandbox stays dry until you ask for rain.
func _start_weather() -> void:
	var kind: int = Weather.Kind.CLEAR
	if mode != Game.Mode.SANDBOX:
		kind = Game.force_weather if Game.force_weather >= 0 else (Net.weather if Net.active() else Weather.roll(map_id))
		kind = Weather.allowed(kind, map_id)
	weather.set_kind(kind)
	if not Net.is_client() and kind != Weather.Kind.CLEAR:
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_instance_valid(self) and director:
				director.show_banner(weather.opening_words(), 3.5))


## Clouds hide the stars and thicken the air. Called when the weather changes, and by the sky itself.
func weather_changed() -> void:
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## The shrines bless whoever touches them on this phone, then rest a while, dark, before they will again.
const SHRINE_REACH := 2.6
const SHRINE_REST := 120.0
func _tick_shrines() -> void:
	for shrine: Dictionary in shrines:
		var ready := now >= float(shrine["ready_at"])
		for part: Variant in shrine["glow"]:
			if part is Node3D and is_instance_valid(part):
				(part as Node3D).visible = ready
		if not ready or player == null or player.dead:
			continue
		var at: Vector3 = shrine["at"]
		if Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < SHRINE_REACH and absf(player.global_position.y - at.y) < 2.5:
			shrine["ready_at"] = now + SHRINE_REST
			for part: Variant in shrine["glow"]:
				if part is Node3D and is_instance_valid(part):
					(part as Node3D).visible = false
			player.bless(shrine["blessing"])
			director.local_banner(Player.BLESSING_WORDS.get(shrine["blessing"], "Blessed"), 3.5)
			fx_mist(at + Vector3.UP * 1.2, 1.4)


func _ruin_of(tower: Dictionary) -> Mesh:
	if not tower.has("wreck"): # (made as the map loads, _load_ahead)
		var at: Vector3 = tower["at"]
		tower["wreck"] = MesenllaBuilder.tower_ruin(float(tower["high"]), int(at.x * 31.0 + at.z * 7.0))
	return tower["wreck"]


## A watchtower brought down: its body and lamp gone, its stumps and wreckage left where it stood.
func ruin_tower(tower: Dictionary) -> void:
	for part: Variant in tower["parts"]:
		if part is Node3D and is_instance_valid(part):
			(part as Node3D).visible = false
	var at: Vector3 = tower["at"]
	var wreck := MeshInstance3D.new()
	wreck.mesh = _ruin_of(tower)
	wreck.transform = Transform3D(tower["basis"], at)
	add_child(wreck)
	fx_blast(at + Vector3.UP * 2.0, 4.0, Color(0.85, 0.5, 1.0, 0.7))
	fx_gore(at + Vector3.UP * 1.0, Color(0.36, 0.26, 0.18))
	fx_mist(at + Vector3.UP * 2.0, 3.0)
	sfx_at("boulder_impact", at, 2.0)
	tower["ruined"] = true


## The Valleys' camp is lost: its towers come down, and a Mist Storm settles over it for the rest of
## the night. Nothing rises or is found there any more (see storm_at in the spawning).
func fall_camp(centre: Vector3, radius: float) -> void:
	if camp_fallen:
		return
	camp_fallen = true
	fallen_camp = centre
	fallen_radius = radius
	for tower: Dictionary in watchtowers:
		var at: Vector3 = tower["at"]
		if not tower.get("ruined", false) and Vector2(at.x - centre.x, at.z - centre.z).length() <= radius + 4.0:
			ruin_tower(tower)
	MistStorm.create_zone(self, centre, radius, "THE CAMP", 4.0)
	shun_ground(centre, radius + 2.0)


## Whether this spot can be walked to from where the players are: not beyond the edge of the map or
## what closes it, not up a cliff, not sealed in. Things to find are only left in reach, and bots only
## go for what is. Worked out once, the first time it is asked. The islands of the Mists are joined
## by their gates rather than by ground, and keep to their own marked spots instead.
func in_reach(at: Vector3) -> bool:
	if terrain.has_islands():
		return true
	if _reach.is_empty():
		var starts: Array[Vector3] = []
		for t: Target in players:
			if is_instance_valid(t):
				starts.append(t.global_position)
		if fort:
			starts.append(fort.outside_point()) # the gates are shut, but both sides are in the night
		if starts.is_empty():
			return true # nobody is here yet to walk from
		var edge := REACH_EDGE
		var side := grid.size
		var half := grid.half
		var walk_on := terrain.open_cells()
		var land := terrain.half_extent * 2
		var off := int(terrain.half_extent - half) # (the land may be bigger than the map laid on it)
		_reach = grid.reach_from(starts, func(c: Vector2i) -> bool:
			return c.x >= edge and c.y >= edge and c.x < side - edge and c.y < side - edge and walk_on[(c.y + off) * land + c.x + off] == 1)
		if _reach.count(1) < 400 and map_id != "vael":
			_reach.fill(1) # the start itself was on a ledge: better everything than nothing
	var cell := grid.to_cell(at)
	return _reach[cell.y * grid.size + cell.x] == 1


## Ground nobody should cross from now on (a Mist Storm that never lifts): ways are planned round it.
func shun_ground(centre: Vector3, radius: float) -> void:
	if shunned.any(func(z: Vector3) -> bool: return Vector2(z.x - centre.x, z.y - centre.z).length() < 1.0):
		return
	shunned.append(Vector3(centre.x, centre.z, radius))
	grid.weigh_disc(centre, radius, SHUN_WEIGHT)


## Whether this spot is on ground to keep off: under a Mist Storm, or where one is about to settle.
func ground_shunned(p: Vector3) -> bool:
	for z: Vector3 in shunned:
		if Vector2(p.x - z.x, p.z - z.y).length() <= z.z:
			return true
	if _stampede_at(p) != null:
		return true
	if selva_hunt and SelvaBot.sow_berth(self, p) != Vector3.INF:
		return true # a calm Bristle Sow's family (SelvaBot)
	return storm_at(p) != null


## The stampede whose lane `p` is in, while it is to be run or being run, or null.
func _stampede_at(p: Vector3) -> SelvaStampede:
	for s: SelvaStampede in stampedes:
		if s.shuns(p):
			return s
	return null


## Selvaria: a mark of Venadora's trail as she flees for the Heart Oak (VenaModels.trail_mark), made on
## each phone as it sees her run; it lasts TRAIL_LIFE, so the party can follow it.
const TRAIL_LIFE := 30.0
func selva_trail(at: Vector3) -> void:
	VenaModels.trail_mark(self, at, TRAIL_LIFE)


## A stampede of the Hunted along a -> b, on this phone, and from the host on every phone.
func selva_stampede(a: Vector3, b: Vector3) -> SelvaStampede:
	var s := SelvaStampede.run(self, a, b)
	stampedes.append(s)
	if Net.active() and Net.is_host():
		Net.selva_stampede(a, b)
	return s


## The nearest spot off shunned ground, going straight out from the middle of it.
func off_shunned(p: Vector3) -> Vector3:
	var lane := _stampede_at(p)
	if lane:
		return lane.out_of(p)
	var circles := shunned.duplicate()
	if selva_hunt:
		var sow := SelvaBot.sow_berth(self, p)
		if sow != Vector3.INF:
			circles.push_front(sow)
	for z: Vector3 in circles:
		var out := Vector2(p.x - z.x, p.z - z.y)
		if out.length() <= z.z:
			if out.length() < 0.1:
				out = Vector2(0, 1)
			var to := Vector2(z.x, z.y) + out.normalized() * (z.z + 4.0)
			return Vector3(to.x, ground_at(Vector3(to.x, 0, to.y)), to.y)
	var storm := storm_at(p)
	return storm.escape(p) if storm else p


## The Mist Storm over this spot, if any.
func storm_at(p: Vector3) -> MistStorm:
	for storm: MistStorm in mist_storms:
		if storm.contains(p):
			return storm
	return null


## Whether the Regent's storm is over every outer island.
func storm_finale() -> bool:
	return mist_storms.any(func(storm: MistStorm) -> bool: return storm.finale)


## Thick, violet air for whoever is looking from inside a storm, and the night's own air again
## when they step out of it or the last storm ends.
func storm_air() -> void:
	if player == null:
		return
	var here := storm_at(player.global_position)
	set_fog_thickness((4.0 if here.burning() else 1.5) if here else 1.0)
	if here:
		_env.fog_light_color = Color(0.16, 0.1, 0.25)
		_show_haze()
	elif _storm_inside:
		_sky_value = -1.0
		_apply_sky(_last_dawn)
	_storm_inside = here != null


## Standing out in the deadly fog, you cannot see far.
func set_fog_thickness(amount: float) -> void:
	if not is_equal_approx(amount, _fog_thick):
		_fog_thick = amount
		_env.fog_density = _fog_now * _fog_thick * _tide_fog * shade_fog
		_show_haze()


## The Mist Tide rolling in thickens the fog over all of Port Vael.
func set_tide_fog(amount: float) -> void:
	if not is_equal_approx(amount, _tide_fog):
		_tide_fog = amount
		_env.fog_density = _fog_now * _fog_thick * _tide_fog * shade_fog
		_show_haze()


## The night's light and fog as the sky has them, darkened by the shade where whoever is looking stands.
func apply_shade() -> void:
	_env.ambient_light_energy = _ambient_now * shade_ambient
	_moon.light_energy = _moon_now * shade_moon
	_env.fog_density = _fog_now * _fog_thick * _tide_fog * shade_fog
	if not _storm_inside:
		_env.fog_light_color = _fog_colour_now.lerp(Color(shade_fog_colour, 1.0), shade_fog_colour.a)
	_show_haze()


## What no fog hides by night (still_clear: castles, forts, towers) goes into the haze of morning with the rest, in the
## very colour and thickness of the fog itself, or a castle stands dark in front of a pale dawn (LL-160).
func _show_haze() -> void:
	var air_ := _env.fog_light_color
	SharedLook.put("dawn_air", Vector4(air_.r, air_.g, air_.b, _env.fog_density * smoothstep(0.1, 0.8, _last_dawn) * HAZE_SCALE))


const HAZE_SCALE := 20.0 # (it travels larger than it is: so small a number would pass for no change, SharedLook.SEEN)


## Lightning lights up the whole world for a moment.
func show_lightning(amount: float) -> void:
	_sky_material.set_shader_parameter("flash", amount)
	_env.ambient_light_energy = _ambient_now * shade_ambient + amount * 1.5
	_moon.light_energy = _moon_now * shade_moon + amount * 1.6
	if amount > 0.0:
		_moon.light_color = Color(0.8, 0.88, 1.0)
	else:
		_moon.light_color = _moon_colour


## A clear view of the arena sword, its moonlit terraces and the distant islands.
## The main menu's slow tour of the Valleys of Mesenlla: up the river from the south past the arch,
## along the outpost, to the great falls, high over the outpost towards the Ring of Stones, back over
## the woodcutters' camp and down to the river by the bridge. Low only over water and clearings, high
## over the forest, whose oldest firs stand over thirty metres. Where the camera is and what it looks at
## both follow smooth curves through these, so it never stops or jerks.
const MENU_TOUR := [
	[Vector3(4, 12, 62), Vector3(12, 12, -70)],
	[Vector3(2, 32, 54), Vector3(22, 8, 14)],
	[Vector3(34, 30, -4), Vector3(2, 8, -30)],
	[Vector3(14, 20, -42), Vector3(12, 10, -78)],
	[Vector3(-14, 44, -22), Vector3(-54, 14, -64)],
	[Vector3(-34, 34, 28), Vector3(-8, 2, 58)],
	[Vector3(-14, 13, 60), Vector3(20, 8, 30)],
]
## The title screen of The Sunken Crown flies over Port Vael: in from the open sea toward the Tide
## King's statue, over the whale bones on the flats, up over the roofs to look out at the drowned
## city's spires under the aurora, round by the Sea Gate in the west and low over the fallen king.
const MENU_TOUR_VAEL := [
	[Vector3(0, 9, 104), Vector3(0, 6, -24)],
	[Vector3(46, 13, 64), Vector3(6, 4, 12)],
	[Vector3(42, 22, -18), Vector3(-8, 4, 70)],
	[Vector3(-6, 30, -82), Vector3(0, 10, 60)],
	[Vector3(-62, 18, -22), Vector3(-48, 2, 48)],
	[Vector3(-58, 10, 66), Vector3(14, 10, 170)],
	[Vector3(-24, 9, 98), Vector3(4, 6, -10)],
]
## Fontanova by night, for the Archipelagos of the Forgotten Gods: in from the sea over the beached
## sailboat, up the olive terraces, along the Ravine and its bridges, round the Temple of Al'quimelea,
## and out over the Holm Wood to the other islands on the horizon.
const MENU_TOUR_FONTANOVA := [
	[Vector3(14, 9, 118), Vector3(6, 6, 40)],
	[Vector3(44, 20, 62), Vector3(-6, 8, 4)],
	[Vector3(-30, 26, 26), Vector3(-68, 6, -22)],
	[Vector3(-48, 32, -48), Vector3(0, 22, -86)],
	[Vector3(22, 34, -110), Vector3(0, 20, -82)],
	[Vector3(92, 28, -40), Vector3(150, 14, 200)],
	[Vector3(70, 18, 70), Vector3(10, 6, 80)],
]
## Selvaria by night: in from the sea over the Landing, along Crag Heath to the Hermit's Cave, up the
## Gorge to its falls, over the Beech Height to the Ruined Tower, round the Trophy Hall on its terrace,
## down over the lake and the Boathouse, across the Yew Dark and back to the Heart Oak over the old oaks.
## High over the forest, whose crowns stand twenty metres and more.
const MENU_TOUR_SELVARIA := [
	[Vector3(10, 16, 156), Vector3(2, 14, 20)],
	[Vector3(78, 46, 126), Vector3(54, 8, 70)],
	[Vector3(118, 32, 34), Vector3(82, 8, -6)],
	[Vector3(96, 44, -58), Vector3(46, 12, -92)],
	[Vector3(14, 40, -148), Vector3(-28, 18, -104)],
	[Vector3(-96, 36, -104), Vector3(-62, 4, -54)],
	[Vector3(-100, 44, 40), Vector3(-40, 14, 18)],
	[Vector3(-36, 36, 50), Vector3(0, 24, -2)],
]
const MENU_LEG := 22.0 # seconds from one point of the tour to the next
var title_fleet: TitleFleet


func _menu_view(delta := 0.0) -> void:
	if title_fleet:
		title_fleet.fly(delta, menu_camera)
		return
	var tour := _menu_tour()
	if tour.is_empty():
		menu_camera.position = Vector3(cos(_orbit) * 38.0, 24.0, sin(_orbit) * 38.0)
		menu_camera.look_at(Vector3(0, 18.0, 0))
		return
	var n := tour.size()
	var t := fmod(_orbit / 0.05 / MENU_LEG, float(n))
	var i := int(t)
	var f := t - i
	var at := _tour_point(i, f, 0)
	var look := _tour_point(i, f, 1)
	at.y = maxf(at.y, ground_at(at) + 6.0)
	menu_camera.position = at
	menu_camera.look_at(look)


func _menu_tour() -> Array:
	match map_id:
		"mesenlla": return MENU_TOUR
		"vael": return MENU_TOUR_VAEL
		"fontanova": return MENU_TOUR_FONTANOVA
		"selvaria": return MENU_TOUR_SELVARIA
	return []


## A Catmull-Rom curve through the tour, so it passes through every point smoothly.
func _tour_point(i: int, f: float, which: int) -> Vector3:
	var tour := _menu_tour()
	var n := tour.size()
	var p0: Vector3 = tour[posmod(i - 1, n)][which]
	var p1: Vector3 = tour[i % n][which]
	var p2: Vector3 = tour[(i + 1) % n][which]
	var p3: Vector3 = tour[(i + 2) % n][which]
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * f + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * f * f + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * f * f * f)


## Which map scene this game is on. Pressing F6 on a map in the editor overrides it.
func _map_file() -> String:
	if Game.test_map != "":
		return Game.test_map
	match mode:
		Game.Mode.MENU: return "res://maps/astravale.tscn" # the title screen: the Navy's fleet over Astravale (TitleFleet)
		Game.Mode.FORT:
			var stronghold := Net.fort_map if Net.active() else Game.fort_map
			return "res://maps/%s.tscn" % (stronghold if Game.FORT_MAPS.has(stronghold) else "fort")
		Game.Mode.SANDBOX: return "res://maps/sandbox.tscn"
		Game.Mode.NIGHT:
			if Game.current_map() == "mists":
				return "res://maps/mists.tscn"
			if Game.current_map() == "mesenlla":
				return "res://maps/mesenlla.tscn"
			if Game.current_map() == "vael":
				return "res://maps/vael.tscn"
			if Game.current_map() == "lantern_road":
				return "res://maps/lantern_road.tscn"
			if Game.current_map() == "fontanova":
				return "res://maps/fontanova.tscn"
			if Game.current_map() == "selvaria":
				return "res://maps/selvaria.tscn"
			if Game.current_map() == "campanara":
				return "res://maps/campanara.tscn"
			if Game.CONQUEST_MAPS.has(Game.current_map()) or Game.PUPPET_MAPS.has(Game.current_map()):
				return "res://maps/%s.tscn" % Game.current_map()
			if Game.current_map() == "alhora":
				return "res://maps/alhora.tscn"
	return "res://maps/village.tscn"


# --- Map helpers used by MapBuilder ------------------------------------------

func start_fort() -> void:
	fort = Fort.new(self)
	grid.sealed = fort.sealed
	add_child(fort)
	church_door = Vector3(0, 0, 8)


## True when a transform is turned by some number of quarter turns, so a plain box will do.
func _square_on(t: Transform3D) -> int:
	if not t.basis.y.normalized().is_equal_approx(Vector3.UP): return -1
	var yaw := t.basis.get_euler().y
	var quarter := yaw / (PI * 0.5)
	if absf(quarter - round(quarter)) < 0.01:
		return posmod(int(round(quarter)), 2)
	return -1


func add_solid_xf(t: Transform3D, size: Vector3) -> void:
	var turns := _square_on(t)
	if turns >= 0:
		add_solid(t.origin, size if turns == 0 else Vector3(size.z, size.y, size.x))
		return
	add_rotated_collider(t, size)
	if t.origin.y - size.y * 0.5 - ground_at(t.origin) < 1.8:
		grid.block_turned(t, size)


func add_collider_xf(t: Transform3D, size: Vector3) -> void:
	var turns := _square_on(t)
	if turns >= 0:
		add_collider(t.origin, size if turns == 0 else Vector3(size.z, size.y, size.x))
	else:
		add_rotated_collider(t, size)


func add_barrier_xf(t: Transform3D, size: Vector3) -> void:
	var turns := _square_on(t)
	if turns >= 0:
		add_barrier(t.origin, size if turns == 0 else Vector3(size.z, size.y, size.x))
		return
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = t
	_barriers.add_child(cs)
	grid.block_turned(t, size)


## A solid with any shape, given by the corners of its hull.
func add_wedge(t: Transform3D, points: PackedVector3Array) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = t
	_body.add_child(cs)


func grid_block_turned(t: Transform3D, size: Vector3) -> void:
	grid.block_turned(t, size)


func grid_mark_crops(t: Transform3D, size: Vector2) -> void:
	grid.mark_crops_turned(t, size)



func ground_at(at: Vector3) -> float:
	var mists := map_id == "mists"
	if mists:
		var radius := Vector2(at.x, at.z).length()
		if maxf(absf(at.x), absf(at.z)) < 6.0:
			return MapIslands.plinth_height(at, Vector3(0, 10, 0), 6.0, 1.8, 2.7) + 0.08
		if maxf(absf(at.x - 8), absf(at.z - 124)) < 8.5:
			var base := Vector3(8, terrain.ground_height(8, 124), 124)
			return MapIslands.plinth_height(at, base, 8.5, 3.0, 2.4) + 0.08
		if radius >= 54.0 and radius <= 57.0: return 18.1
		if radius >= 13.0 and radius < 30.0: return 10.06
		if radius >= 30.0 and radius < 54.0:
			return lerpf(10.06, 18.1, (radius - 30.0) / 24.0)
	if mists:
		for shrine: Array in MapIslands.ROTUNDAS:
			if Vector2(at.x, at.z).distance_to(shrine[0]) < float(shrine[1]) + 6.5:
				return terrain.ground_height(at.x, at.z) + 0.1
	var h := terrain.height(at.x, at.z)
	var deck := terrain.suspended_deck_y(at.x, at.z)
	if not is_nan(deck) and at.y > deck - 1.5:
		return deck # on a hung bridge's deck, not the land under it
	if h < FALL_DEATH and terrain.has_islands():
		return terrain.island_floor(at.x, at.z) # over the void, what flies stays level with the islands
	return h


## A window's opening: it stops bodies like a barrier, and blades (see _reachable), not sight or shots.
func add_window_xf(t: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = t
	_windows.add_child(cs)


## An unseen wall that stops bodies. With closes_paths, nothing paths through it either (pass false for
## one high off the ground, over ground that stays open below, such as over a gateway).
func add_barrier(at: Vector3, size: Vector3, closes_paths := true) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	_barriers.add_child(cs)
	if closes_paths:
		grid.block_box(at, size)


## A flock takes turns, so there is always time to deal with the crow that is coming.
func take_dive_turn() -> bool:
	if now < _next_crow_dive:
		return false
	_next_crow_dive = now + 1.5
	return true


## The live light of a lamp whose light is baked leaves alone what the bake lights already.
func _part_lamplight() -> void:
	if not LightBake.lamplit: # (mask 3)
		for l: OmniLight3D in find_children("*", "OmniLight3D", true, false):
			if l.light_cull_mask == 3:
				l.light_cull_mask = 3 | StaticBatch.STILL
		return
	var spots := {}
	for lamp: Array in lamps:
		spots[(lamp[0] as Vector3).snappedf(0.05)] = true
	for l: OmniLight3D in find_children("*", "OmniLight3D", true, false):
		if spots.has(l.position.snappedf(0.05)):
			l.light_cull_mask = 1 # (and what the player holds, which reads the bake too: HeldLook)


## Buildings and plants stand on the layer that baked lamps do not light live (StaticBatch.STILL).
func _stand_in_baked_light(from: int, under: Node3D = self) -> void:
	for i in range(from, under.get_child_count()):
		var g := under.get_child(i) as GeometryInstance3D
		if g == null or g.layers != 1 or g.get_script() != null:
			continue
		var mat := g.material_override
		var mesh: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else (g as MultiMeshInstance3D).multimesh.mesh if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh else null
		if mat == null and mesh and mesh.get_surface_count() > 0:
			mat = (g as MeshInstance3D).get_active_material(0) if g is MeshInstance3D else mesh.surface_get_material(0)
		if mat is ShaderMaterial and (mat as ShaderMaterial).shader.resource_path.get_file().get_basename() in ["still", "still_clear", "sway", "flora_sway"]:
			g.layers = StaticBatch.STILL | (32 if (mat as ShaderMaterial).shader.resource_path.contains("/still") else 0) # (32: GroundMarks)


## Firelight: you can see in it, and you can be seen in it.
func add_fire(at: Vector3, radius: float, light: OmniLight3D = null, heals := false) -> void:
	fires.append({"at": at, "radius": radius, "light": light, "heals": heals, "phase": randf() * 6.0})


## A lamp or a fire that never goes out: its light on the ground, the buildings and the plants is baked
## (LightBake), at every graphics level. The live light a map may set beside it only reaches what moves.
func add_lamp(at: Vector3, col: Color, energy: float, reach: float, fall: float) -> void:
	lamps.append([at, col, energy, reach, fall])


## The sky's own light just now, as a colour.
func ambient_now() -> Color:
	return _env.ambient_light_color * _env.ambient_light_energy if _env else Color(0.2, 0.25, 0.35)


func in_firelight(p: Vector3) -> bool:
	for f: Dictionary in fires:
		if p.distance_squared_to(f["at"]) < float(f["radius"]) * float(f["radius"]):
			return true
	return false


## Right at the stones of a bonfire, close enough to be scorched.
func at_bonfire(p: Vector3) -> bool:
	for f: Dictionary in fires:
		if f["heals"] and Vector2(p.x - f["at"].x, p.z - f["at"].z).length_squared() < WorldLight.SCORCH_REACH * WorldLight.SCORCH_REACH \
				and absf(p.y - f["at"].y) < 3.0:
			return true
	return false


func beside_bonfire(p: Vector3) -> bool:
	for f: Dictionary in fires:
		if f["heals"] and p.distance_squared_to(f["at"]) < 18.0:
			return true
	return false


## A light or a drift of particles that is part of the scenery: only switched on while whoever is
## looking is within reach of it. A light costs every surface it touches and particles are moved one
## by one each frame, seen or not, so the far ones are put out.
func add_scenery(node: Node3D, reach: float) -> void:
	_scenery.append([node, node.global_position if node.is_inside_tree() else node.position, reach * reach])


## Everything soaks in a quarter of a minute of rain and dries in a minute.
func _tick_wet() -> void:
	var to := 1.0 if weather != null and weather.is_wet() else 0.0
	if _wet == to:
		return
	_wet = move_toward(_wet, to, 0.1 / (15.0 if to > 0.0 else 60.0)) if now > 3.0 else to
	SharedLook.put("wetness", _wet)
	HeldLook.set_wet(snappedf(_wet, 0.1))


## Only fires near the player cast light, because a phone can only afford a few.
func _tick_fires(delta: float) -> void:
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	_fire_timer = 0.1
	var cam := _player_camera_position()
	var t := Time.get_ticks_msec() * 0.001
	var bright := smoothstep(0.25, 1.0, _sky_value) if _sky_value > 0.0 else 0.0
	_tick_wet()
	SharedLook.tick()
	for item: Array in _scenery:
		var node: Node3D = item[0]
		var show: bool = cam.distance_squared_to(item[1]) < float(item[2])
		if node.visible != show:
			node.visible = show
			if node is CPUParticles3D:
				(node as CPUParticles3D).emitting = show
	for f: Dictionary in fires:
		var l: OmniLight3D = f["light"]
		if l == null:
			continue
		var near := cam.distance_squared_to(f["at"]) < 3600.0
		l.visible = near
		if near:
			var ph: float = f["phase"]
			l.light_energy = lerpf(2.5, 0.3, bright) * (0.86 + 0.14 * sin(t * 9.0 + ph) * sin(t * 5.3 + ph * 2.0))


## Something only enemies bump into, like the small doors of the fort.
func add_enemy_block(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	_enemy_blocks.add_child(cs)
	grid.block_box(at, size)


func add_enemy_block_xf(xf: Transform3D, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.transform = xf
	_enemy_blocks.add_child(shape)
	grid.block_turned(xf, size)


func add_rotated_collider(xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	_body.add_child(cs)


## A solid of any convex shape (points in xf's space): a tent's roof, sloping to a ridge with no
## flat top. Mobs walk by the grid, which is blocked under the shape's footprint (`footprint`, a box
## centred on xf).
func add_convex_solid(xf: Transform3D, points: PackedVector3Array, footprint: Vector3) -> void:
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	_body.add_child(cs)
	grid.block_turned(xf.translated_local(Vector3.UP * footprint.y * 0.5), footprint)


func _on_fort_fallen() -> void:
	director.running = false
	if Net.is_host():
		Net.finish("The %s has fallen" % fort.heart_name.to_lower(), "The fort lasted until %s.\n%s" % [Game.clock(director.night_left()), Net.score_lines()])
	elif not Net.active():
		fort_lost.emit()


func add_spinner(node: Node3D, axis: Vector3, speed: float) -> void:
	_spinners.append({"node": node, "axis": axis, "speed": speed})


func set_water(m: ShaderMaterial) -> void:
	_water_material = m


## Solid for players and nothing else, for what hangs in the air: mobs walk by the map's grid.
func add_ledge(xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = xf
	_ledges().add_child(cs)


## A round stone to land on. at is the middle of its top.
## The line of stones nearest someone standing on one, and which stone: x is -1 if they are on none.
func stone_near(p: Vector3) -> Vector2i:
	for line in stone_chains.size():
		var chain: Array = stone_chains[line]
		for i in chain.size():
			var top: Vector3 = chain[i]
			if absf(top.y - p.y) < 3.0 and Vector2(top.x - p.x, top.z - p.z).length() < 2.8:
				return Vector2i(line, i)
	return Vector2i(-1, -1)


func add_stone(at: Vector3, radius: float, depth := 0.5) -> void:
	var shape: Shape3D
	if depth > 0.5:
		var hull := PackedVector3Array()
		for n in 8:
			var angle := TAU * n / 8.0
			var edge := Vector3(cos(angle), 0, sin(angle))
			hull.append(edge * radius)
			hull.append(edge * radius * 1.05 + Vector3.DOWN * 0.26)
		hull.append(Vector3(0.1, -depth, -0.1))
		var convex := ConvexPolygonShape3D.new()
		convex.points = hull
		shape = convex
	else:
		var cylinder := CylinderShape3D.new()
		cylinder.radius = radius
		cylinder.height = 0.5
		shape = cylinder
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at if depth > 0.5 else at + Vector3.DOWN * 0.25
	_ledges().add_child(cs)
	# Low floating stones occupy headroom too. Ground-level AI must go around their footprint.
	var floor_y := terrain.ground_height(at.x, at.z)
	if terrain.has_islands() and floor_y > 0.0 and at.y - depth < floor_y + 1.9:
		grid.block_box(at, Vector3(radius * 2.0, 1, radius * 2.0))


func _ledges() -> StaticBody3D:
	if _ledge_body == null:
		_ledge_body = StaticBody3D.new()
		_ledge_body.collision_layer = Terrain.LAYER
		_ledge_body.collision_mask = 0
		add_child(_ledge_body)
	return _ledge_body


func add_collider(at: Vector3, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = at
	_body.add_child(cs)


func add_round_solid(at: Vector3, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = at
	_body.add_child(collider)
	if at.y - height * 0.5 - ground_at(at) < 1.8:
		grid.block_box(at, Vector3(radius * 2.0, height, radius * 2.0))


func add_solid(at: Vector3, size: Vector3) -> void:
	add_collider(at, size)
	if at.y - size.y * 0.5 - ground_at(at) < 1.8:
		grid.block_box(at, size)


func add_lantern_light(l: OmniLight3D) -> void:
	_lanterns.append(l)
	add_scenery(l, 55.0)


## A soft halo of light in the air. While the map is being built, halos of one colour that fade at
## the same distance are gathered by 48 m square and drawn together (flush_glows); one asked for
## with `own`, or made later, is a node of its own, which is returned.
func add_glow(at: Vector3, col: Color, size: float, fade_at := 0.0, own := false) -> MeshInstance3D:
	if not _glow_material_cache.has(col):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = load("res://assets/sprites/glow.png")
		m.albedo_color = Color(col, 0.75)
		m.disable_fog = true
		_glow_material_cache[col] = m
	if _glows_open and not own:
		var key := [col, fade_at, int(floor(at.x / 48.0)), int(floor(at.z / 48.0))]
		if not _glow_batches.has(key):
			_glow_batches[key] = []
		(_glow_batches[key] as Array).append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at))
		return null
	var q := QuadMesh.new()
	q.material = _glow_material_cache[col]
	var g := MeshInstance3D.new()
	g.mesh = q
	g.position = at
	g.scale = Vector3.ONE * size
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.visibility_range_end = fade_at
	add_child(g)
	return g


## A cone of light in the air under a lantern (beam.gdshader). Not on Low.
func add_beam(at: Vector3, col: Color, long := 2.4, wide := 1.5) -> void:
	if Game.quality > 0:
		_beams.append([at, col, long, wide])


func flush_beams() -> void:
	var squares := {}
	for b: Array in _beams:
		var key := Vector2i(floori(b[0].x / 48.0), floori(b[0].z / 48.0))
		if not squares.has(key):
			squares[key] = []
		(squares[key] as Array).append(b)
	_beams.clear()
	for key: Vector2i in squares:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b: Array in squares[key]:
			var top: Vector3 = b[0]
			var long: float = b[2]
			var wide: float = b[3]
			st.set_color(b[1])
			for k in 14:
				for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var a := TAU * (k + corner.x) / 14.0
					var out := Vector3(cos(a), 0, sin(a))
					st.set_uv(Vector2(corner.x, corner.y))
					st.set_normal((out + Vector3.UP * wide / long).normalized())
					st.add_vertex(top + out * lerpf(0.1, wide, corner.y) + Vector3.DOWN * long * corner.y)
		var mi := MeshInstance3D.new()
		mi.name = "Beams"
		mi.mesh = st.commit()
		if _beam_look == null:
			_beam_look = ShaderMaterial.new()
			_beam_look.shader = load("res://assets/shaders/beam.gdshader")
		mi.material_override = _beam_look
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 75.0 + mi.mesh.get_aabb().size.length() * 0.5
		add_child(mi)


## The halos gathered while the map was built, drawn a batch at a time.
func flush_glows() -> void:
	_glows_open = false
	for key: Array in _glow_batches:
		var list: Array = _glow_batches[key]
		var q := QuadMesh.new()
		q.material = _glow_material_cache[key[0]]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = q
		mm.instance_count = list.size()
		var middle := Vector3.ZERO
		for t: Transform3D in list:
			middle += t.origin / list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			mm.set_instance_transform(i, Transform3D(t.basis, t.origin - middle))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = middle
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if float(key[1]) > 0.0: # from the middle of them all: and half of what they spread over, or those near by go too (LL-157)
			mmi.visibility_range_end = float(key[1]) + mm.get_aabb().size.length() * 0.5
		add_child(mmi)
	_glow_batches.clear()


# --- Night, fog and sky ------------------------------------------------------

func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.fog_enabled = true
	_env.fog_sky_affect = 0.0
	_env.fog_density = 0.03
	_grade()
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	_moon = DirectionalLight3D.new()
	_moon.light_cull_mask = 7 | StaticBatch.STILL
	_moon.rotation_degrees = MOON_TURN
	_moon.shadow_enabled = Game.quality == 2
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_moon.directional_shadow_max_distance = 45.0
	add_child(_moon)
	_build_sky()


## How the picture is finished. A filmic curve keeps fires, portals and the dawn sky from burning out
## to flat white and gives the dark its depth; a little more contrast and colour; and on Medium and
## High, light blooms softly from whatever glows (cheaper on Medium: fewer, coarser layers).
func _grade() -> void:
	if _moon:
		_moon.shadow_enabled = Game.quality == 2
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.tonemap_exposure = 1.18
	_env.tonemap_white = 3.2
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.07
	_env.adjustment_saturation = 1.12
	_env.glow_enabled = Game.quality > 0
	if _env.glow_enabled:
		_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		_env.glow_intensity = 0.85
		_env.glow_strength = 0.9
		_env.glow_bloom = 0.06
		_env.glow_hdr_threshold = 0.6
		_env.glow_hdr_scale = 1.6
		for level in 7:
			_env.set_glow_level(level, 0.0)
		_env.set_glow_level(1, 0.7)
		_env.set_glow_level(2, 1.0)
		if Game.quality == 2:
			_env.set_glow_level(3, 0.8)
			_env.set_glow_level(4, 0.45)


## Mesenlla: a luminous twilight that never quite becomes night. The sky still glows rose and amber
## in the west, the light is violet and soft, and mist drifts lilac over the meadows.
func _mesenlla_look() -> void:
	night_bg = Color(0.1, 0.07, 0.17)
	night_fog_colour = Color(0.26, 0.19, 0.31)
	night_fog = 0.011 if Game.quality > 0 else 0.014
	day_fog = 0.004 if Game.quality > 0 else 0.008
	night_ambient = Color(0.6, 0.54, 0.76)
	baked_dark = 0.42 # deep woods: their own shadows are enough
	night_sky_shows = true
	night_moon_colour = Color(1.0, 0.72, 0.6)
	night_moon = 0.55
	if map_id == "bastion":
		# Up on the peaks the twilight is colder, and the Great Portal's mist is everywhere.
		night_fog_colour = Color(0.2, 0.2, 0.32)
		night_ambient = Color(0.46, 0.48, 0.68)
		night_moon_colour = Color(0.9, 0.78, 0.86)
	var atmosphere := MistAtmosphere.new()
	atmosphere.name = "MesenllaAura"
	atmosphere.world = self
	atmosphere.place = MistAtmosphere.Place.MESENLLA
	add_child(atmosphere)
	# Islands hang high and far off: the sky has to be further away than they are.
	_sky_root.scale = Vector3.ONE * 2.3
	_sky_material.set_shader_parameter("dusk", 1.0)
	_sky_material.set_shader_parameter("tint", Vector3(1.0, 0.95, 1.25) if map_id == "bastion" else Vector3(1.1, 0.95, 1.2))
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Port Vael: a cold grey-green night over the sea, a low white moon, sea-mist on the ground, and the
## Mist Tide coming in and going out over the flats (MistTide), the wrecks' sea chests on them.
func _vael_look() -> void:
	night_bg = Color(0.03, 0.07, 0.1)
	night_fog_colour = Color(0.13, 0.21, 0.23)
	night_fog = 0.012 if Game.quality > 0 else 0.015
	day_fog = 0.005 if Game.quality > 0 else 0.008
	night_ambient = Color(0.4, 0.5, 0.56)
	night_sky_shows = true
	night_moon_colour = Color(0.8, 0.9, 1.0)
	night_moon = 0.6
	if map_id == "vael":
		night_fog_colour = Color(0.19, 0.20, 0.28)
		night_ambient = Color(0.47, 0.47, 0.61)
		night_moon_colour = Color(0.91, 0.84, 1.0)
		_sky_material.set_shader_parameter("highland_dusk", 0.92)
	var atmosphere := MistAtmosphere.new()
	atmosphere.name = "VaelAura"
	atmosphere.world = self
	atmosphere.place = MistAtmosphere.Place.VAEL_COAST if map_id == "vael" else MistAtmosphere.Place.VAEL
	add_child(atmosphere)
	# The Mists glow green over the drowned kingdom: out to sea (south) at Port Vael, all round on
	# the Lantern Road.
	_sky_material.set_shader_parameter("sea", 1.0)
	_sky_material.set_shader_parameter("aurora", 1.0 if map_id == "vael" else 0.0)
	# The drowned city stands far out at sea: the sky has to be further away than its spires.
	_sky_root.scale = Vector3.ONE * 2.85 # 274 m: inside the camera's 300
	_sky_material.set_shader_parameter("sea_dir", Vector3(0, 0, 1) if map_id == "vael" else Vector3(0, 0, -1))
	if Ambience.wanted(self):
		add_child(Ambience.new(self))
	tide = MistTide.new(self, map_id == "lantern_road") # on the Lantern Road the tide never goes out
	add_child(tide)
	if map_id == "lantern_road" and mode == Game.Mode.NIGHT:
		last_light = LastLight.new(self)
		add_child(last_light)
	for spot: Transform3D in salvage_spots:
		tide.add_salvage(Vector3(spot.origin.x, ground_at(spot.origin), spot.origin.z), spot.basis.get_euler().y)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Fontanova: a warm, still Mediterranean night under a great golden moon, the sea all round, and
## something wrong with it: a violet haze in the air and the god's lights in its ruins.
func _archipelago_look() -> void:
	night_bg = Color(0.025, 0.04, 0.11)
	night_fog_colour = Color(0.15, 0.14, 0.24)
	night_fog = 0.0085 if Game.quality > 0 else 0.012
	day_fog = 0.0035 if Game.quality > 0 else 0.007
	night_ambient = Color(0.5, 0.48, 0.64)
	night_sky_shows = true
	night_moon_colour = Color(1.0, 0.88, 0.66)
	night_moon = 0.75
	if map_id == "thalys":
		# Luminous turquoise water and peach light over the Feast Court.
		night_bg = Color("233b46")
		night_fog_colour = Color("63747a")
		night_fog = 0.0055 if Game.quality > 0 else 0.008
		night_ambient = Color("a6adb9")
		night_moon_colour = Color("ffe6bf")
		night_moon = 1.0
	if map_id == "selvaria":
		# Old forest under a pale moon: blue-green haze between the trunks, silver light on the leaves.
		# Darker since the rebuild (DEC-027), and darker still under the trees (SelvaNight).
		night_bg = Color(0.015, 0.03, 0.045)
		night_fog_colour = Color(0.09, 0.13, 0.14)
		night_fog = 0.0105 if Game.quality > 0 else 0.014
		night_ambient = Color(0.86, 1.0, 1.0)
		baked_dark = 0.28 # the forest is dark enough without it
		night_moon_colour = Color(0.8, 0.88, 1.0)
		night_moon = 0.95
		selva_night = SelvaNight.new(self)
		add_child(selva_night)
	if map_id == "campanara":
		# A battle under a smoky moon: the haze lit amber by the fires and the foundry, the gunships' lights
		# moving in it, the sea dark beyond (docs/CAMPANARA.md).
		night_bg = Color(0.035, 0.04, 0.08)
		night_fog_colour = Color(0.2, 0.15, 0.14)
		night_fog = 0.0072 if Game.quality > 0 else 0.0105
		night_ambient = Color(0.52, 0.47, 0.52)
		night_moon_colour = Color(1.0, 0.82, 0.62)
		night_moon = 0.8
	if map_id == "fontanova":
		var atmosphere := MistAtmosphere.new()
		atmosphere.name = "FontaAura"
		atmosphere.world = self
		atmosphere.place = MistAtmosphere.Place.FONTANOVA
		add_child(atmosphere)
	_sky_material.set_shader_parameter("sea", 1.0)
	_sky_material.set_shader_parameter("aurora", 0.0)
	_sky_material.set_shader_parameter("sea_dir", Vector3(0, 0, 1))
	# The other islands of the archipelago stand far out at sea: the sky has to be further off.
	_sky_root.scale = Vector3.ONE * 2.85
	if Ambience.wanted(self):
		add_child(Ambience.new(self))
	isle_sea = IsleSea.new(self)
	add_child(isle_sea)

	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Astravale: noon, the one day in the game (DEC-040). Blue overhead, a warm haze where the cloud meets it, all
## of it lit by the broken star over the middle; no lamp or searchlight is lit.
func _astra_look() -> void:
	night_bg = Color(0.45, 0.62, 0.8)
	night_fog_colour = Color(0.66, 0.79, 0.88)
	night_fog = 0.0011 if Game.quality > 0 else 0.0015
	day_fog = 0.0011
	night_ambient = Color(0.72, 0.8, 0.92)
	night_sky_shows = false # (there are no stars by day but the one)
	night_moon_colour = Color(1.0, 0.93, 0.76)
	night_moon = 1.25
	daylight = true
	baked_dark = 0.55
	_sky_root.scale = Vector3.ONE * 4.6
	_sky_material.set_shader_parameter("astra", 1.0)
	if mode == Game.Mode.MENU: # first light, for the title: the same sky, with the sun just up
		night_fog_colour = Color(0.93, 0.72, 0.56)
		night_fog = 0.0009
		night_ambient = Color(0.62, 0.6, 0.78)
		night_moon_colour = Color(1.0, 0.74, 0.48)
		night_moon = 1.7
		_sky_material.set_shader_parameter("first_light", 1.0)
		for sea in find_children("CloudSea", "MeshInstance3D", true, false):
			((sea as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("first_light", 1.0)
	add_child(Ambience.new(self))
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Endins: no sky at all, only the rest of the land overhead, and its sun in the middle (InnerSun). The light is that of
## its day everywhere; what lies in its night the shaders darken for themselves (day_at).
func _endins_look() -> void:
	night_bg = InnerSun.DAY_AIR
	night_fog_colour = InnerSun.DAY_AIR
	night_fog = 0.0 # (its air is in the shaders, by place: mist_tone. One fog for all would grey the dark half)
	day_fog = 0.0
	night_ambient = Color(0.66, 0.7, 0.8)
	night_sky_shows = false
	night_moon_colour = Color(1.0, 0.9, 0.7)
	night_moon = 1.3
	daylight = true
	baked_dark = 0.55
	_sky_root.visible = false
	_sky_value = -1.0
	_apply_sky(_last_dawn)
	inner_sun = InnerSun.new(self)
	add_child(inner_sun)


## By day or by night there, for who has no shader to work it out: 1 where there is no such sun.
func day_at(at: Vector3) -> float:
	return inner_sun.day_at(at) if inner_sun else 1.0


## Endins: the way its sun is seen from here, and how much of its day there is.
func light_from(way: Vector3) -> void:
	_moon.look_at_from_position(_moon.position, _moon.position - way, Vector3.UP if absf(way.y) < 0.99 else Vector3.FORWARD)


func inner_light(day: float) -> void:
	day_here = day
	night_fog_colour = Color(0.05, 0.075, 0.16).lerp(InnerSun.DAY_AIR, day)
	_fog_colour_now = night_fog_colour
	_env.background_color = night_fog_colour
	apply_shade()
	for l in _lanterns:
		l.light_energy = lerpf(2.0, 0.25, day)
	if player:
		player.set_dawn_light(day)


## Gelmar: a clear night of frost, bright with snow under a high small moon; the fog white and far.
func _gelmar_look() -> void:
	night_bg = Color(0.045, 0.075, 0.14)
	night_fog_colour = Color(0.2, 0.27, 0.37)
	night_fog = 0.0062 if Game.quality > 0 else 0.0085
	day_fog = 0.003
	night_ambient = Color(0.5, 0.57, 0.72)
	night_sky_shows = true
	night_moon_colour = Color(0.78, 0.88, 1.0)
	night_moon = 1.0
	baked_dark = 0.5
	_sky_root.scale = Vector3.ONE * 3.0
	_sky_material.set_shader_parameter("aurora", 1.25)
	_sky_material.set_shader_parameter("aurora_round", 1.0)
	_sky_material.set_shader_parameter("tint", Vector3(0.85, 1.05, 1.25))
	air = Ambience.new(self)
	add_child(air)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Alhora: a warm night on the desert's edge, the sand pale under a gold moon (and then, the city's lamps:
## AlhoraNight changes the light with the time).
func _alhora_look() -> void:
	night_bg = Color(0.04, 0.05, 0.11)
	night_fog_colour = Color(0.27, 0.21, 0.2)
	night_fog = 0.0072 if Game.quality > 0 else 0.0098
	day_fog = 0.0035
	night_ambient = Color(0.62, 0.55, 0.62)
	night_sky_shows = true
	night_moon_colour = Color(1.0, 0.87, 0.66)
	night_moon = 0.95
	baked_dark = 0.5
	_sky_root.scale = Vector3.ONE * 3.0
	_sky_material.set_shader_parameter("tint", Vector3(1.12, 0.96, 1.05))
	air = Ambience.new(self)
	add_child(air)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Tornada: a clear night over a city with every lamp lit, and to one side of it the red of the hole in the sky.
func _tornada_look() -> void:
	night_bg = Color(0.04, 0.055, 0.12)
	night_fog_colour = Color(0.15, 0.14, 0.22)
	night_fog = 0.0036 if Game.quality > 0 else 0.0052
	day_fog = 0.002
	night_ambient = Color(0.58, 0.58, 0.72)
	night_sky_shows = true
	night_moon_colour = Color(0.84, 0.88, 1.0)
	night_moon = 1.05
	baked_dark = 0.55
	_sky_root.scale = Vector3.ONE * 3.4
	_sky_material.set_shader_parameter("tint", Vector3(1.02, 0.96, 1.12))
	air = Ambience.new(self)
	add_child(air)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Titella: a violet night over a house without a roof, warm where its lamps burn; the scenes change it (PuppetNight).
func _titella_look() -> void:
	night_bg = Color(0.045, 0.045, 0.11)
	night_fog_colour = Color(0.13, 0.12, 0.2)
	night_fog = 0.0085 if Game.quality > 0 else 0.011
	day_fog = 0.0035
	night_ambient = Color(0.56, 0.5, 0.68)
	night_sky_shows = true
	night_moon_colour = Color(0.8, 0.84, 1.0)
	night_moon = 1.0
	baked_dark = 0.55
	_sky_root.scale = Vector3.ONE * 2.4
	_sky_material.set_shader_parameter("tint", Vector3(1.06, 0.92, 1.22))
	air = Ambience.new(self)
	add_child(air)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## Rodamón: a warm, clear night, high up, with the land going past below it (RodamonWalk changes its air road by road).
func _rodamon_look() -> void:
	night_bg = Color(0.05, 0.08, 0.15)
	night_fog_colour = Color(0.14, 0.19, 0.29)
	night_fog = 0.0042 if Game.quality > 0 else 0.0052
	day_fog = 0.0024
	night_ambient = Color(0.52, 0.58, 0.74)
	night_sky_shows = true
	night_moon_colour = Color(0.9, 0.92, 1.0)
	night_moon = 1.15
	baked_dark = 0.5
	_sky_root.scale = Vector3.ONE * 4.6
	_sky_material.set_shader_parameter("tint", Vector3(1.04, 1.0, 1.08))
	air = Ambience.new(self)
	add_child(air)
	_sky_value = -1.0
	_apply_sky(_last_dawn)


## A violet night with nothing under it.
func _mists_look() -> void:
	night_bg = Color(0.012, 0.025, 0.055)
	night_fog_colour = Color(0.055, 0.115, 0.16)
	night_fog = 0.009 if Game.quality > 0 else 0.012
	day_fog = 0.0035 if Game.quality > 0 else 0.008
	night_ambient = Color(0.28, 0.39, 0.56)
	night_sky_shows = true
	var atmosphere := MistAtmosphere.new()
	atmosphere.world = self
	add_child(atmosphere)
	# The sky has to be further off than the furthest island, or it paints over them.
	_sky_root.scale = Vector3.ONE * 4.6
	night_moon_colour = Color(0.53, 0.73, 1.0)
	night_moon = 0.3
	_sky_material.set_shader_parameter("tint", Vector3(0.8, 1.05, 1.3))
	_sky_value = -1.0
	_apply_sky(_last_dawn)


func _build_sky() -> void:
	_sky_root = Node3D.new()
	add_child(_sky_root)
	var dome := SphereMesh.new()
	dome.radius = 96.0
	dome.height = 192.0
	dome.radial_segments = 24
	dome.rings = 12
	_sky_material = ShaderMaterial.new()
	_sky_material.shader = load("res://assets/shaders/sky.gdshader")
	# The sky goes first, or it paints over see-through things like names and glows.
	_sky_material.render_priority = -100
	dome.material = _sky_material
	var dome_node := MeshInstance3D.new()
	dome_node.mesh = dome
	dome_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome_node.extra_cull_margin = 400.0
	_sky_root.add_child(dome_node)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var l := LowPoly.new()
	# Stars. The moon and the clouds are the dome's own (sky.gdshader).
	for i in 150:
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.08, 1), rng.randf_range(-1, 1)).normalized()
		var s := rng.randf_range(0.14, 0.36)
		l.box(d * 90.0, Vector3(s, s, s), Color(0.8, 0.85, 1.0) * rng.randf_range(0.55, 1.0))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/stars.gdshader")
	mat.render_priority = -99
	for m: ShaderMaterial in [mat, _sky_material]:
		m.set_shader_parameter("clouds", load("res://assets/sprites/clouds.png"))
	_sky_material.set_shader_parameter("moon_dir", MOON_DIR)
	_sky_material.set_shader_parameter("streaks", Game.quality > 0)
	_star_material = mat
	var stars := l.commit()
	stars.surface_set_material(0, mat)
	_night_dome = MeshInstance3D.new()
	_night_dome.mesh = stars
	_night_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_night_dome.extra_cull_margin = 200.0
	_sky_root.add_child(_night_dome)


## How much of the dawn there is in the sky now. The night says how much there should be; the sky only ever goes there little
## by little. A boss holds the dawn back while it lives, and when it fell the day used to jump out (Mario, 27 Dec): now what
## is left of the dawn takes what is left of the night.
const SUNRISE := 7.0 # seconds the sky takes to finish once the match is won
var _dawn_seen := 0.0
var _dawn_clock := -1.0
func _dawn_now(step: float) -> float:
	var want := 1.0 if _dawn_done else director.dawn_amount()
	var clock := director.elapsed
	if _dawn_clock < 0.0 or absf(clock - _dawn_clock) > step + 2.0:
		_dawn_seen = want # (just come in, or the clock was set)
	elif want > _dawn_seen:
		var rest := SUNRISE if _dawn_done else maxf(SUNRISE, director.night_left())
		_dawn_seen = minf(want, _dawn_seen + maxf(1.0 - _dawn_seen, 0.05) * step / rest)
	else:
		_dawn_seen = want
	_dawn_clock = clock
	return _dawn_seen


## 0 is deep night and 1 is sunrise. Colours, light angle, shadows and fog all move together.
func _apply_sky(dawn: float) -> void:
	if is_equal_approx(dawn, _sky_value):
		return
	_sky_value = dawn
	_last_dawn = dawn
	var wet := weather != null and weather.is_wet()
	_sky_material.set_shader_parameter("cloud", 1.0 if wet else 0.0)
	# Little by little (Mario, 26 Dec): the moon goes down, there is an hour of blue without either, and then the sun comes
	# up where it is seen. One light does for both, and it is turned while it gives next to nothing.
	var warm := smoothstep(0.12, 0.95, dawn)
	var bright := smoothstep(0.2, 1.0, dawn)
	var moon_left := 1.0 - smoothstep(0.08, 0.56, dawn)
	var sun_up := smoothstep(0.44, 1.0, dawn)
	_sky_material.set_shader_parameter("dawn", dawn)
	if _water_material:
		_water_material.set_shader_parameter("dawn", bright)
	for m: ShaderMaterial in lit_waters:
		m.set_shader_parameter("dawn", bright)
	if tide:
		tide.set_dawn(bright)
	if isle_sea:
		isle_sea.set_dawn(bright)
	_sky_material.set_shader_parameter("sun_dir", _sun_direction(dawn))
	_star_material.set_shader_parameter("shown", clampf(1.0 - dawn * 1.8, 0.0, 1.0))
	_night_dome.visible = dawn < 0.56 and not wet and night_sky_shows
	_env.background_color = night_bg.lerp(DAWN_BG, bright)
	_env.ambient_light_color = night_ambient.lerp(DAWN_AMBIENT, warm)
	_ambient_now = lerpf(0.58, 0.82, smoothstep(0.1, 0.85, dawn)) * (1.15 if wet else 1.0) # (cloud spreads what light there is)
	_fog_colour_now = night_fog_colour.lerp(DAWN_FOG, warm)
	_fog_now = lerpf(night_fog, day_fog, bright) * (1.35 if wet else 1.0)
	if map_id != "endins": # (its sun hangs in the middle of it: InnerSun)
		_moon.rotation_degrees = MOON_TURN if dawn < 0.5 else Vector3(lerpf(-5.0, -16.0, sun_up), -150.0, 0.0)
	_moon_colour = night_moon_colour if dawn < 0.5 else Color(1.0, 0.5, 0.3).lerp(Color(1.0, 0.76, 0.52), sun_up)
	_moon.light_color = _moon_colour
	_moon_now = (night_moon * moon_left if dawn < 0.5 else 1.4 * sun_up) * (0.65 if wet else 1.0)
	# The rim of light on bodies: the moon's by night, much fainter by day.
	var rim := _moon_colour * lerpf(0.7, 0.2, bright) * (0.7 if wet else 1.0)
	SharedLook.put("rim_light", Vector3(rim.r, rim.g, rim.b))
	LightBake.set_moon(LightBake.SHADOW * moon_left if dawn < 0.5 else 0.0)
	# And the bright land and sky give light back to every wall, or the stone that looks away from the sun stays as blue
	# as it was at midnight.
	var back := Vector3(0.3, 0.27, 0.27).lerp(Vector3(0.44, 0.36, 0.29), sun_up) * smoothstep(0.08, 0.75, dawn) * (0.7 if wet else 1.0)
	SharedLook.put("dawn_back", Vector4(back.x, back.y, back.z, 0.0))
	LightBake.set_lamps(lerpf(1.0, 0.14, bright))
	var haze := _env.fog_light_color.lerp(Color(0.62, 0.7, 0.85) * lerpf(0.2, 0.9, bright), 0.55)
	var thick := hollow_mist * (0.6 if wet else 1.0) * lerpf(1.0, 1.35, sin(bright * PI)) * (1.0 - smoothstep(0.8, 1.0, bright) * 0.6)
	SharedLook.put("mist_colour", Vector4(haze.r, haze.g, haze.b, clampf(thick, 0.0, 0.9)))
	if map_id == "endins": # its air, by day (mist_tone, in the shaders), and lamps that burn where it is night
		SharedLook.put("mist_colour", Vector4(InnerSun.DAY_AIR.r, InnerSun.DAY_AIR.g, InnerSun.DAY_AIR.b, 0.0016))
		LightBake.set_lamps(1.0)
	elif daylight: # (Astravale: lamps are only for show, and nobody needs a light of their own)
		LightBake.set_lamps(0.12)
	apply_shade()
	for l in _lanterns:
		l.light_energy = lerpf(2.0, 0.25, 1.0 if daylight else bright)
	if player:
		player.set_dawn_light(1.0 if daylight else bright)


func _sun_direction(dawn: float) -> Vector3:
	var elevation := deg_to_rad(lerpf(-14.0, 13.0, smoothstep(0.1, 1.0, dawn)))
	var azimuth := deg_to_rad(-150.0)
	return Vector3(sin(azimuth) * cos(elevation), sin(elevation), cos(azimuth) * cos(elevation)).normalized()


func _player_camera_position() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	if camera:
		return camera.global_position
	if player:
		return player.camera.global_position
	return menu_camera.global_position if menu_camera else Vector3.ZERO


func _exit_tree() -> void:
	if grid:
		grid.close()


# --- Frame update ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_path_budget = PATHS_PER_FRAME
	grid.deliver()
	_crowd_index_dirty = true
	now += delta


func attack_open(source: Zombie, target: Target) -> bool:
	if source.is_boss() or (not target is Player and not target is Avatar):
		return true
	var id := target.get_instance_id()
	var heavy: Zombie = _heavy_attacks.get(id)
	if is_instance_valid(heavy) and heavy != source and heavy.attack_target == target and heavy.is_alive() and heavy.is_warning():
		return false
	return now >= float(_attack_windows.get(id, 0.0))


func start_attack(source: Zombie, target: Target, heavy: bool) -> void:
	source.attack_target = target
	source._interrupt_credited = false
	if target is Player or target is Avatar:
		var id := target.get_instance_id()
		_attack_windows[id] = now + (SPECIAL_GAP if heavy else ATTACK_GAP)
		if heavy:
			_heavy_attacks[id] = source


func threatened_near(at: Vector3) -> bool:
	for seal: MistSeal in mist_seals:
		if not seal.struck and seal.position.distance_squared_to(at) <= (seal.radius + 3.0) ** 2.0:
			return true
	for z: Zombie in zombies:
		if z.is_warning() and z.position.distance_squared_to(at) < 64.0:
			return true
	return false


func take_path_budget() -> bool:
	if _path_budget <= 0:
		return false
	_path_budget -= 1
	return true


func _process(delta: float) -> void:
	# All enemies use the same local view for animation detail, including while spectating.
	var camera := get_viewport().get_camera_3d()
	if camera:
		var view := camera.global_transform
		view_at = view.origin
		view_forward = -view.basis.z
	else:
		view_at = _player_camera_position()
		view_forward = Vector3.ZERO
	_tick_fx(delta)
	VaelMind.sing(self) # any Siren singing draws this phone's players in (at Port Vael, or in the Sandbox)
	VaelMind.whirl(self) # and so does the Kraken's whirlpool
	for s: Dictionary in _spinners:
		(s["node"] as Node3D).rotate_object_local(s["axis"], float(s["speed"]) * delta)
	_tick_fires(delta)
	if not mist_storms.is_empty() or _storm_inside:
		storm_air()
	if not shrines.is_empty():
		_tick_shrines()
	_sky_root.position = view_at
	if astra_sights:
		_sky_material.set_shader_parameter("star_dir", (AstraLand.STAR - view_at).normalized())
	if mode == Game.Mode.MENU:
		_orbit += delta * 0.05
		_menu_view(delta)
		return
	if player and not player.dead:
		player.poll_keyboard()
	_tick_bell(delta)
	_tick_poison(delta)
	_tick_rings(delta)
	_tick_traps(delta)
	_tick_sentries(delta)
	# The light changes slowly, so a few updates a second look the same and cost less.
	_sky_timer -= delta
	if _sky_timer <= 0.0:
		_sky_timer = SKY_EVERY
		if director.running or _dawn_done:
			var d := _dawn_now(SKY_EVERY)
			_apply_sky(d)
			# The drums keep going through the last stand. The warm music waits for the very end.
			Sfx.set_mood(1.0 if count_hunting() > 0 else 0.0, smoothstep(0.5, 1.0, d) if inner_sun == null else day_here if count_hunting() == 0 else day_here * 0.25)
		else:
			Sfx.set_mood(0.0, 0.0)
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.12
		_scan_pickups()
	_tick_burn_lights()


func _tick_fx(delta: float) -> void:
	for i in _impacts.size():
		if _impact_life[i] > 0.0:
			_impact_life[i] -= delta
			# It bursts open, whitest at the first, and is gone.
			var k := 1.0 - clampf(_impact_life[i] / IMPACT_TIME, 0.0, 1.0)
			_impacts[i].pixel_size = lerpf(0.0036, 0.0068, sqrt(k))
			_impacts[i].modulate = Color(1.0, lerpf(1.0, 0.72, k), lerpf(1.0, 0.4, k), 1.0 - k * k)
			if _impact_life[i] <= 0.0:
				_impacts[i].visible = false
	if _bolt_life > 0.0:
		_bolt_life -= delta
		_bolt.visible = _bolt_life > 0.0 and fmod(_bolt_life, 0.08) > 0.03
	if _dome_left > 0.0:
		_dome_left -= delta
		if _dome_left <= 0.0:
			_dome.visible = false
	if _blast_life > 0.0:
		_blast_life -= delta
		_blast.scale *= 1.0 + delta * 2.0
		if _blast_life <= 0.0:
			_blast.visible = false
	for i in _sparks.size():
		if _spark_life[i] > 0.0:
			_spark_life[i] -= delta
			if _spark_life[i] <= 0.0:
				_sparks[i].visible = false


# --- Who is acting --------------------------------------------------------------

## The person or bot whose turn this is. Outside a bot's turn, the player on this phone.
func acting() -> Player:
	return actor if actor != null and is_instance_valid(actor) else player


func begin_act(p: Player) -> Player:
	var was := actor
	actor = p
	return was


func end_act(was: Player) -> void:
	actor = was


## Everyone this phone moves: its own player, and on the host the bots too.
## Venadora's Horn has sounded: these players are the Pack for `seconds` (on every phone: each its own
## players quicker, the host counting their blows).
func join_pack(members: Array, seconds: float, rules: Dictionary) -> void:
	pack_rules = rules
	for peer: int in members:
		pack_until[peer] = now + seconds
	for p: Player in local_players():
		if members.has(peer_of(p)):
			p.join_pack(seconds, float(rules.get("speed", AscendantKit.PACK_SPEED)))


func local_players() -> Array[Player]:
	var out: Array[Player] = []
	if player:
		out.append(player)
	for bot: BotPlayer in bots:
		if bot.pawn and bot.pawn.is_inside_tree():
			out.append(bot.pawn)
	return out


## Healing this phone's player gave to `peer` (a friend, or a bot): a green number over them. Not
## for the player themselves: they see their own bar fill.
func show_heal_on_peer(peer: int, amount: float) -> void:
	if player == null or peer == player.net_id():
		return
	var body: Node3D = Net.avatar(peer)
	if body == null:
		body = Net.local_player(peer)
	if body == null or not is_instance_valid(body) or body == player:
		return
	damage_numbers.show_heal(body.get_instance_id(), body.global_position + Vector3.UP * 2.1, amount)


## Healing for one of the player's own summons.
func show_heal_on(body: Node3D, amount: float) -> void:
	if body and is_instance_valid(body):
		damage_numbers.show_heal(body.get_instance_id(), body.global_position + Vector3.UP * 1.6, amount)


func peer_of(t: Target) -> int:
	if t is Avatar:
		return (t as Avatar).peer
	if t is Player:
		return (t as Player).net_id()
	return 0


# --- Queries -----------------------------------------------------------------

## Use nearby cells for enemy spacing. Rebuild once per physics tick when it is needed.
func crowd_separation(z: Zombie) -> Vector3:
	if zombies.size() < CROWD_INDEX_MIN:
		return _spacing_push(z, zombies) * 0.25
	if _crowd_index_dirty:
		_crowd_cells.clear()
		for other: Zombie in zombies:
			if not other.is_alive():
				continue
			var cell := Vector2i((Vector2(other.position.x, other.position.z) / CROWD_CELL).floor())
			if not _crowd_cells.has(cell):
				_crowd_cells[cell] = []
			_crowd_cells[cell].append(other)
		_crowd_index_dirty = false
	var origin := Vector2i((Vector2(z.position.x, z.position.z) / CROWD_CELL).floor())
	var spacing := Vector3.ZERO
	for row in range(origin.y - 1, origin.y + 2):
		for column in range(origin.x - 1, origin.x + 2):
			var cell := Vector2i(column, row)
			if _crowd_cells.has(cell):
				spacing += _spacing_push(z, _crowd_cells[cell])
	return spacing * 0.25


func _spacing_push(z: Zombie, neighbours: Array) -> Vector3:
	var at := z.position
	var spacing := Vector3.ZERO
	for other: Zombie in neighbours:
		if other == z or not other.is_alive():
			continue
		var away := at - other.position
		var gap := away.length_squared()
		if gap < 1.3 and gap > 0.0001:
			spacing += away / gap
	return spacing


func nearest_player(from: Vector3) -> Target:
	var best: Target = null
	var best_d := INF
	for p in players:
		if p.dead or p.puppeteer:
			continue
		var d := from.distance_squared_to(p.global_position)
		if selva_hunt and selva_hunt.quarry != 0 and players.size() > 1:
			var pull := selva_hunt.pull(p) # Selvaria's hunt goes for its quarry first
			d *= pull * pull
		if d < best_d:
			best_d = d
			best = p
	return best


## Zombies go for whoever is closest, so summons draw attacks away from the player.
func nearest_target(from: Vector3) -> Target:
	var best: Target = nearest_player(from)
	var best_d := INF
	if best:
		best_d = from.distance_squared_to(best.global_position)
	for a in allies:
		if a.dead:
			continue
		var d := from.distance_squared_to(a.global_position)
		if d < best_d:
			best_d = d
			best = a
	return best


func nearest_zombie(from: Vector3, radius: float, need_sight: bool) -> Zombie:
	var best: Zombie = null
	var best_d := radius * radius
	for z in zombies:
		if not z.is_alive() or z.dormant:
			continue
		var d := z.centre().distance_squared_to(from)
		if d < best_d and (not need_sight or has_line_of_sight(from, z.centre())):
			best_d = d
			best = z
	return best


func nearest_zombie_excluding(from: Vector3, radius: float, excluded: Array[RID]) -> Zombie:
	var best: Zombie = null
	var best_d := radius * radius
	for z in zombies:
		if not z.is_alive() or z.dormant or excluded.has(z.get_rid()):
			continue
		var d := z.centre().distance_squared_to(from)
		if d < best_d and has_line_of_sight(from, z.centre()):
			best_d = d
			best = z
	return best


var _weapon_regions: Array[int] = []


func nearest_weapon_pickup(from: Vector3, radius: float) -> Pickup:
	if portals and _weapon_regions.is_empty(): _weapon_regions = MapIslands.regions()
	var source_island := portals.island_of(from) if portals else -1
	var best: Pickup = null
	var best_d := radius * radius
	for p in pickups:
		if p.kind != Pickup.Kind.WEAPON or WeaponDefs.ALL.get(p.weapon_id, {}).get("hidden", false):
			continue
		var d := p.global_position.distance_squared_to(from)
		if d >= best_d: continue
		if not grid.is_free(grid.to_cell(p.global_position)) or absf(p.global_position.y - ground_at(p.global_position)) > 2.5:
			continue
		if portals:
			var target_island := portals.island_of(p.global_position)
			if source_island < 0 or target_island < 0 or _weapon_regions[source_island] != _weapon_regions[target_island]: continue
		best_d = d
		best = p
	return best


## Whether a blow can reach from a to b: nothing solid between, and no window either.
func _reachable(a: Vector3, b: Vector3) -> bool:
	return not walled(a, b, 1 | Terrain.LAYER | Terrain.WINDOW)


# --- Out of reach (DEC-074) ---------------------------------------------------------------------------------

const ARM_ALONG := 1.85 # an enemy's blow, along the ground
const ARM_UP := 2.35 # and up

## Whether somebody standing here is on top of something, where nothing on foot can strike them: the awning of a stall, a
## stack of crates too wide to reach across, a roof. The land itself never is, nor a floor that enemies walk too.
func out_of_reach(at: Vector3) -> bool:
	if terrain.height(at.x, at.z) > at.y - 0.5:
		return false
	var cell := grid.to_cell(at)
	if grid.is_free(cell) and absf(ground_at(at) - at.y) < 0.7:
		return false
	for x in range(-2, 3):
		for z in range(-2, 3):
			var there := cell + Vector2i(x, z)
			if not walkers_reach(there):
				continue
			var mid := grid.to_world(there) # the point of that cell nearest to you
			var stand := Vector3(clampf(at.x, mid.x - 0.4, mid.x + 0.4), at.y, clampf(at.z, mid.z - 0.4, mid.z + 0.4))
			if Vector2(stand.x - at.x, stand.z - at.z).length() > ARM_ALONG or not terrain.is_walkable(stand.x, stand.z):
				continue
			stand.y = ground_at(stand)
			if absf(stand.y - at.y) <= ARM_UP and not walled(stand + Vector3.UP, at + Vector3.UP * 1.6, 1 | Terrain.LAYER):
				return false
	return true


## Which way is down from there, to where they walk: along the ground, or nothing if there is no such place near.
func way_down(at: Vector3) -> Vector3:
	for r in range(1, 19):
		for k in 16:
			var way := Vector3(cos(k * TAU / 16.0), 0, sin(k * TAU / 16.0))
			var there := at + way * r
			if grid.is_free(grid.to_cell(there)) and terrain.is_walkable(there.x, there.z) and not terrain.in_water(there.x, there.z):
				var low := ground_at(there)
				# (open to the sky from here: not the room under this roof)
				if low < at.y + 0.5 and not walled(Vector3(there.x, at.y + 0.6, there.z), Vector3(there.x, low + 0.3, there.z), 1 | Terrain.LAYER):
					return way
	return Vector3.ZERO


## Places made to be stood on out of reach: a siege's walls, and what a map has for it.
func may_perch(at: Vector3) -> bool:
	if no_perches or fort != null:
		return true
	for line: Array in stone_chains: # (the Mists' stepping stones: they come over them too)
		for top: Vector3 in line:
			if absf(top.y - at.y) < 1.5 and Vector2(top.x - at.x, top.z - at.z).length() < 2.5:
				return true
	for c: Dictionary in campana_climbs: # (up Campanara's ladders: a bell is rung or freed there)
		var top: Vector3 = c["top"]
		if absf(top.y - at.y) < 4.0 and Vector2(top.x - at.x, top.z - at.z).length() < 9.0:
			return true
	return false


## Where to walk to reach somebody at a place. The grid shuts the ground right beside a wall, and the nearest open ground can
## lie on the wall's other side: a crowd went there and stood, and whoever leant on a wall indoors was safe (LL-172). So:
## the nearest open ground with nothing between. The same for whoever sets out from beside a wall.
var _footings := {}
func footing(at: Vector3) -> Vector3:
	var cell := grid.to_cell(at)
	if walkers_reach(cell):
		return at
	var key := Vector3i(roundi(at.x * 2.0), roundi(at.y), roundi(at.z * 2.0))
	if _footings.has(key):
		return _footings[key]
	var best := at
	var best_d := INF
	for x in range(-4, 5):
		for z in range(-4, 5):
			var there := cell + Vector2i(x, z)
			if not walkers_reach(there):
				continue
			var spot := grid.to_world(there)
			var d := Vector2(spot.x - at.x, spot.z - at.z).length()
			if d < best_d and not walled(at + Vector3.UP * 1.0, Vector3(spot.x, at.y + 1.0, spot.z), 1 | Terrain.LAYER):
				best_d = d
				best = Vector3(spot.x, at.y, spot.z)
	if _footings.size() > 256:
		_footings.clear() # (gates break, walls rise: nothing here is for ever)
		_pockets.clear()
	_footings[key] = best
	return best


## Whether a cell is open, and not one of a few shut in behind furniture, in a corner of a room, that no way leads into.
const POCKET := 40 # cells: fewer than these together, and it is one
var _pockets := {} # cell -> whether it is in one, as each is asked for
func walkers_reach(cell: Vector2i) -> bool:
	if not grid.is_free(cell):
		return false
	if _pockets.has(cell):
		return not _pockets[cell]
	var seen := {cell: true}
	var open: Array[Vector2i] = [cell]
	while not open.is_empty() and seen.size() < POCKET:
		var c: Vector2i = open.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(c + way) and grid.is_free(c + way):
				seen[c + way] = true
				open.append(c + way)
	var shut := seen.size() < POCKET
	for c: Vector2i in seen:
		_pockets[c] = shut
	return not shut


func has_line_of_sight(a: Vector3, b: Vector3) -> bool:
	return not walled(a, b, 1 | Terrain.LAYER)


## Whether anything on these layers stands between two points. Asked hundreds of times a second: one question and one
## answer are kept and written over (Godot 4.8, half the time of `intersect_ray` and nothing made for each: DEC-053).
func walled(a: Vector3, b: Vector3, mask: int) -> bool:
	_ray.from = a
	_ray.to = b
	_ray.collision_mask = mask
	return get_world_3d().direct_space_state.intersect_ray_into(_ray, _ray_met)


## The living that count toward the night's numbers: a fixture (a Beehive, grown where the map says)
## is part of the place, not one of the hunters.
func count_living() -> int:
	var n := 0
	for z in zombies:
		if z.is_alive() and not z.def.get("fixture", false):
			n += 1
	return n


func count_type(id: String) -> int:
	var n := 0
	for z in zombies:
		if z.is_alive() and z.type_id == id:
			n += 1
	return n


const HUNT_NEAR := 50.0 # metres: hunting somebody at the other end of the map is not hunting you
func count_hunting(near: Target = null) -> int:
	var n := 0
	for z in zombies:
		if z.is_hunting() and not z.stone and (near == null or z.position.distance_squared_to(near.global_position) < HUNT_NEAR * HUNT_NEAR):
			n += 1
	return n


## One zombie that spots you alerts the others around it, and they know where you are.
func call_horde(caller: Zombie, at: Vector3, radius: float) -> void:
	var r2 := radius * radius
	for z in zombies:
		if z != caller and z.is_alive() and z.position.distance_squared_to(caller.position) < r2:
			z._start_chase(at)


## Every zombie learns where its nearest player is.
func call_all_to_players(reach := INF) -> void:
	for z in zombies:
		if z.is_alive():
			var p := nearest_player(z.position)
			if p and p.global_position.distance_to(z.position) < reach:
				z._start_chase(p.global_position)


func call_all(at: Vector3) -> void:
	for z in zombies:
		if z.is_alive():
			z._start_chase(at)


## What area abilities do to other players in a fight. Returns how many there were.
func status_rivals(at: Vector3, radius: float, kind: int, seconds: float) -> int:
	var near := rivals_near(at, radius)
	for r: Target in near:
		status_rival(r, kind, seconds)
	return near.size()


func nearest_rival(from: Vector3, radius: float) -> Target:
	var best: Target = null
	var best_d := radius * radius
	for r: Target in rivals_near(from, radius):
		var d := r.global_position.distance_squared_to(from)
		if d < best_d and has_line_of_sight(from, r.eye_position()):
			best_d = d
			best = r
	return best


## The nearest thing to `from` that what hunts by itself may go for: an enemy, or the Puppeteer, who is a player and in no
## list of enemies (LL-159). Where to aim, or INF.
func prey_point(from: Vector3, reach: float, need_sight: bool) -> Vector3:
	var z := nearest_zombie(from, reach, need_sight)
	var best := z.centre() if z else Vector3.INF
	for r: Target in rivals_near(from, reach) if Net.puppets() else [] as Array[Target]:
		var at := r.global_position + Vector3.UP
		if r is Avatar and (r as Avatar).is_unseen() or best != Vector3.INF and at.distance_squared_to(from) >= best.distance_squared_to(from):
			continue
		if not need_sight or has_line_of_sight(from, r.eye_position()):
			best = at
	return best


func slow_around(at: Vector3, radius: float, seconds: float) -> int:
	fx_ring(at, radius, Color(0.55, 0.85, 1.0))
	var n := status_rivals(at, radius, Net.Status.SLOW, seconds)
	for z in zombies:
		if z.is_alive() and z.position.distance_to(at) <= radius:
			z.slow(seconds)
			n += 1
	return n


func burn_around(at: Vector3, radius: float) -> int:
	fx_ring(at, radius, Color(1.0, 0.55, 0.15))
	var n := status_rivals(at, radius, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
	for z in zombies:
		if z.is_alive() and z.position.distance_to(at) <= radius:
			z.ignite(ZombieDefs.BURN_SECONDS)
			n += 1
	return n


func forget_around(at: Vector3, radius: float) -> int:
	var n := 0
	for z in zombies:
		if z.is_alive() and z.position.distance_to(at) <= radius:
			z.forget()
			n += 1
	return n


func zombies_near(at: Vector3, radius: float, limit: int) -> Array[Zombie]:
	var out: Array[Zombie] = []
	if radius < 0.0: return out
	var radius_squared := radius * radius
	for z in zombies:
		if z.is_alive() and not z.dormant and z.position.distance_squared_to(at) <= radius_squared:
			out.append(z)
			if out.size() >= limit:
				break
	return out


func ally_near(at: Vector3, radius: float) -> bool:
	if radius < 0.0: return false
	var radius_squared := radius * radius
	var owner_player := acting()
	for a in allies:
		if not a.dead and a.remote_owner == 0 and a.master == owner_player and a.position.distance_squared_to(at) <= radius_squared:
			return true
	return false


## The acting player's own summons of one kind.
func count_allies(kind: String) -> int:
	var owner_player := acting()
	var n := 0
	for a in allies:
		if a.kind == kind and not a.dead and a.remote_owner == 0 and a.master == owner_player:
			n += 1
	return n


func stun_around(at: Vector3, radius: float, seconds: float) -> int:
	fx_ring(at, radius, Color(1.0, 0.85, 0.35))
	var n := status_rivals(at, radius, Net.Status.STUN, seconds)
	for z in zombies:
		if z.is_alive() and z.position.distance_to(at) <= radius:
			z.stun(seconds)
			n += 1
	return n


func make_noise(at: Vector3, radius: float) -> void:
	if Net.is_client():
		Net.noise(at, radius)
		return
	var r2 := radius * radius
	for z in zombies:
		if z.position.distance_squared_to(at) < r2:
			z.hear(at)


## Gentle touch-screen aim help: bends a shot that barely misses onto the target.
func assist_aim(origin: Vector3, dir: Vector3, max_range: float) -> Vector3:
	const CONE := 0.9984 # about 3.2 degrees
	var best: Zombie = null
	var best_dot := CONE
	var aim := dir
	for z in zombies:
		if not z.is_alive() or z.dormant:
			continue
		var to := z.centre() - origin
		var d := to.length()
		if d > max_range or d < 0.01:
			continue
		var dot := (to / d).dot(dir)
		if dot > best_dot:
			best_dot = dot
			best = z
			aim = to / d
	if best and has_line_of_sight(origin, best.centre()):
		return aim
	return dir


# --- Combat ------------------------------------------------------------------

func melee_hit(attacker: Player, d: Dictionary, stats: Dictionary) -> int:
	var origin := attacker.eye_position()
	var forward := -attacker.camera.global_basis.z
	var range_m: float = stats["range"]
	var flat_forward := Vector3(forward.x, 0, forward.z).normalized()
	var half_cone := deg_to_rad(minf(float(stats["cone"]), 359.0) * 0.5)
	var cos_limit := cos(half_cone)
	var left: int = stats["hits"]
	var hits := 0
	last_melee.clear()
	for z: Zombie in zombies.duplicate():
		if left <= 0:
			break
		if not z.is_alive():
			continue
		var centre := z.centre()
		var to := centre - origin
		var flat := Vector3(to.x, 0, to.z)
		var dist := flat.length()
		# What counts is the edge of the body, not its middle.
		var body := z.body_radius()
		# A tall body (the Leviathan, the Kraken) can be struck anywhere up its height.
		if dist > range_m + body or absf(to.y) > maxf(3.0, z.height * 0.55):
			continue
		if dist > 0.7 and (flat / dist).dot(flat_forward) < cos(minf(half_cone + atan2(body, dist), PI)):
			continue
		# A blade cannot reach through a wall, nor through a window.
		if not _reachable(origin, centre):
			continue
		var push := forward
		var knock := float(stats["knock"])
		if d.has("drags"):
			# A Boarding Hook pulls what it catches towards you: about drags metres, if it can be dragged.
			push = Vector3(origin.x - centre.x, 0, origin.z - centre.z).normalized()
			knock = float(d["drags"]) * 8.0 * z._scale if z.draggable() else 0.0
		var blow := attacker.modify_damage(z, float(stats["damage"]))
		if d.has("breaker"):
			# The Ruin-Breaker: through a shield, and harder into stone.
			if z.def.get("shielded", false):
				z.unguard()
			if z.def.get("stone", false):
				blow *= float(d["breaker"])
		if d.has("tide") and attacker.class_id == "tidecaller":
			blow *= TidecallerKit.trident_scale(attacker, z) # the Trident's own tree: Skewer, Brine, Charged Tines
		if d.has("shatter") and z._slow > 0.0:
			blow *= float(d["shatter"]) # the Frost Axe, on what is already slowed
		damage_zombie(z, blow, push, knock, centre, false)
		if d.has("chill"):
			z.slow(float(d["chill"]))
			fx_mist(centre, 0.7)
		if d.has("over_shoulder") and z.is_alive():
			var over := attacker.global_position - forward.slide(Vector3.UP).normalized() * float(d["over_shoulder"])
			if not grid.line_is_open(attacker.global_position, over) and ground_at(over) > Terrain.VOID_Y + 1.0:
				over = attacker.global_position - forward.slide(Vector3.UP).normalized() * 1.6 # (a wall behind you: at its foot)
			z.toss_to(over)
		if d.has("again"):
			_cut_again(attacker, z, blow, d["again"])
		last_melee.append(z)
		attacker.on_melee_connect(z, d)
		ProfessionCapstone.melee(attacker, z, true)
		hits += 1
		left -= 1
	if not feast_pips.is_empty():
		for patch: FeastPips in feast_pips.duplicate():
			var centre := patch.position + Vector3.UP * 0.3
			var to := centre - origin
			var flat := Vector3(to.x, 0, to.z)
			var dist := flat.length()
			if patch.baked and dist <= range_m + FeastPips.RADIUS and absf(to.y) < 3.0 and (dist <= 0.7 or flat.normalized().dot(flat_forward) >= cos(minf(half_cone + atan2(FeastPips.RADIUS, dist), PI))) and _reachable(origin, centre):
				patch.request_shatter(attacker)
	if Net.pvp():
		hits += _melee_rivals(attacker, origin, flat_forward, range_m, cos_limit, float(stats["damage"]))
	return hits


## The Sun Sickle: whoever falls to it is stone before it reaches the ground, and goes to pieces over the rest. (What
## the pieces kill is not cut, and does not burst.)
var _sunset_at := -1.0

func sunset(z: Zombie, by: Player, burst: Vector2) -> void:
	if z.is_boss() or now < _sunset_at + 0.12:
		return
	_sunset_at = now
	z.be_stone(true)
	var at := z.centre()
	fx_ring(z.position + Vector3.UP * 0.15, burst.x, Color(1.0, 0.8, 0.42))
	sfx_here("sleeper_stone", at, -3.0)
	z.crumble(0.3) # a beat as a statue, and it is in pieces
	var tall := z.height
	get_tree().create_timer(0.28, false).timeout.connect(func() -> void:
		for k in 4:
			fx_gore(at + Vector3.UP * tall * (0.2 * k - 0.3), Color(0.72, 0.68, 0.62).darkened(0.12 * (k % 2)))
		fx_dust(at - Vector3.UP * tall * 0.4, 1.6)
		sfx_here("clay_break", at, -4.0))
	for near: Zombie in zombies_near(z.position, burst.x, 12):
		if near != z:
			damage_zombie(near, burst.y * by.damage_multiplier(), (near.position - z.position).normalized(), 2.0, near.centre(), false)


## The Powder Maul's charge, where the blow landed: x of `keg` is how many blows, y its reach, z its damage.
func keg_off(by: Player, at: Vector3, keg: Vector3) -> void:
	var was := begin_act(by)
	for z: Zombie in zombies_near(at - Vector3.UP, keg.y, 16):
		damage_zombie(z, keg.z * by.damage_multiplier(), (z.position - at) * Vector3(1, 0, 1), 3.0, z.centre(), false)
	end_act(was)
	fx_blast(at, keg.y * 0.8, Color(1.0, 0.62, 0.25, 0.75))
	fx_dust(Vector3(at.x, ground_at(at), at.z), 1.4)
	sfx_here("bomb_blast", at, -2.0)


## The Queen's Scimitar: the same cut, from the other time, a moment later.
func _cut_again(attacker: Player, z: Zombie, blow: float, again: Vector2) -> void:
	var life := z.spawn_generation
	get_tree().create_timer(again.x).timeout.connect(func() -> void:
		if not is_instance_valid(z) or not z.is_alive() or z.spawn_generation != life or not is_instance_valid(attacker):
			return
		var was := begin_act(attacker)
		var at := z.centre()
		fx_ring(at, 0.9, Color(0.4, 0.88, 1.0))
		damage_zombie(z, blow * again.y, (at - attacker.global_position).normalized(), 0.6, at, false)
		end_act(was))


func _melee_rivals(attacker: Player, origin: Vector3, flat_forward: Vector3, range_m: float, cos_limit: float, damage: float) -> int:
	var hits := 0
	var was := begin_act(attacker)
	for t: Target in rivals_near(origin, range_m + 2.0):
		var centre: Vector3 = t.global_position + Vector3.UP * 1.0
		var to := centre - origin
		var flat := Vector3(to.x, 0, to.z)
		var dist := flat.length()
		if dist > range_m + 0.35 or absf(to.y) > 3.0:
			continue
		if dist > 0.7 and (flat / dist).dot(flat_forward) < cos_limit:
			continue
		if _reachable(origin, centre):
			hit_rival(t, damage, attacker.global_position)
			fx_gore(centre, Color(0.6, 0.1, 0.08))
			attacker.on_hit(false)
			attacker.on_melee_rival(peer_of(t), attacker.weapon_def())
			hits += 1
	end_act(was)
	return hits


func damage_zombie(z: Zombie, amount: float, dir: Vector3, knock: float, at: Vector3, head_shot: bool) -> void:
	if acting() and acting().rig:
		amount *= Magitech.against(z)
	z.take_damage(amount, dir, knock, at)
	if acting():
		acting().on_hit(head_shot)


## from_hand is false for familiars and hawks, whose arrows do not count as the player's own shots.
func _shot_mesh(id: String) -> Mesh:
	match id:
		"javelin":
			return WeaponDefs.mesh("javelins")
		"chakram":
			return WeaponDefs.chakram_mesh()
		"bolas":
			return WeaponDefs.bolas_mesh()
		"harpoon":
			return WeaponDefs.harpoon_mesh()
		"flare":
			return WeaponDefs.flare_mesh()
		"light":
			return WeaponDefs.light_mesh()
		"crescent":
			return WeaponDefs.crescent_mesh()
		"stone":
			if _stone_mesh == null:
				var l := LowPoly.new()
				l.box(Vector3.ZERO, Vector3(0.09, 0.09, 0.09), Color(0.5, 0.5, 0.48))
				_stone_mesh = l.commit()
			return _stone_mesh
		"keg":
			# The Great Keg: a powder keg, staves, iron hoops, and its burning fuse on top.
			if _keg_mesh == null:
				var l := LowPoly.new()
				l.prism(Vector3(0, -0.13, 0), Vector3(0, 0.13, 0), 0.1, 0.1, 8, Color(0.46, 0.28, 0.13))
				l.prism(Vector3(0, -0.06, 0), Vector3(0, 0.06, 0), 0.12, 0.12, 8, Color(0.5, 0.31, 0.15))
				for y: float in [-0.1, 0.1]:
					l.prism(Vector3(0, y - 0.012, 0), Vector3(0, y + 0.012, 0), 0.115, 0.115, 8, Color(0.22, 0.2, 0.2))
				l.prism(Vector3(0, 0.13, 0), Vector3(0.03, 0.22, 0), 0.012, 0.01, 4, Color(0.3, 0.25, 0.18))
				l.box(Vector3(0.035, 0.235, 0), Vector3(0.035, 0.035, 0.035), Color(1.0, 0.75, 0.25))
				_keg_mesh = l.commit()
			return _keg_mesh
		"shard":
			# Shattered Mirror: a long sliver of silvered glass, pale blue at its bright edge.
			if _shard_mesh == null:
				var l := LowPoly.new()
				l.prism(Vector3(0, 0, 0.16), Vector3(0, 0, -0.2), 0.045, 0.0, 3, Color(0.78, 0.92, 1.0))
				l.prism(Vector3(0, 0, 0.16), Vector3(0, 0, 0.22), 0.045, 0.02, 3, Color(0.55, 0.7, 0.85))
				_shard_mesh = l.commit()
			return _shard_mesh
		"musket_ball":
			if _musket_ball_mesh == null:
				var ball := SphereMesh.new()
				ball.radius = 0.055
				ball.height = 0.11
				ball.radial_segments = 8
				ball.rings = 4
				var iron := StandardMaterial3D.new()
				iron.albedo_color = Color("7a7f86")
				ball.material = iron
				_musket_ball_mesh = ball
			return _musket_ball_mesh
	return _arrow_mesh


## `look` overrides the weapon's default projectile mesh.
func spawn_player_arrow(p: Player, at: Vector3, vel: Vector3, grav: float, max_range: float, knock: float, dmg: float, from_hand := true, look := "") -> Projectile:
	var bounce := int(p.m("bounces")) + (PowerDefs.BOUNCES if p.has_power("bounce_arrows") else 0)
	var burning := p.has_power("fire_arrows") or (p.is_riding() and (p.has_flag("riding_fire") or p.has_flag("war_machine")))
	var d := p.weapon_def() if from_hand else {}
	bounce += int(d.get("bounces", 0))
	var shot := _launch(Projectile.Kind.ARROW, _shot_mesh(look if look != "" else str(d.get("shot", ""))), at, vel, grav, max_range, dmg, knock, burning, bounce)
	if shot:
		var kind := str(d.get("shot", ""))
		shot.spins = kind == "chakram" or kind == "bolas"
		if kind == "chakram":
			shot.hit_sound = "chakram_hit"
		elif kind == "bolas":
			shot.hit_sound = "bolas_wrap"
		elif kind == "harpoon":
			shot.hit_sound = "harpoon_hit"
			shot.pins = float(d.get("pins", 0.0))
			shot.tether = true
			shot.harpoon_mark = p.class_id == "harpooner"
		elif kind == "flare":
			shot.is_flare = true
			shot.blast_radius = 0.01
			shot.glow = Flare.COLOR
			var by := p
			shot.on_burst = func(at: Vector3) -> void: flare(at, by)
		shot.slow_secs = float(d.get("slows", 0.0))
		shot.vs_flyers = float(d.get("flyers", 1.0))
		shot.marks = d.get("marks", Vector2.ZERO)
		shot.roots = float(d.get("roots", 0.0))
		shot.set_owner_player(p)
		shot.pierce = int(p.m("pierce")) + int(d.get("pierce", 0))
		shot.poison = d.get("poison", Vector2.ZERO)
		for effect: Dictionary in p._triggers.get("shot", []):
			if effect.get("do", "") == "dot" and not effect.get("bleed", false): shot.poison_trail = true
		shot.stagger = float(d.get("stagger", 0.0))
		shot.sharp = p.has_flag("sharpshooter")
		shot.from_player = from_hand
		if Net.active():
			Net.shot(12 if kind == "light" else 6 if look == "musket_ball" else 11 if look == "shard" else 8 if kind == "harpoon" else 9 if kind == "flare" else 5 if kind == "bolas" else 3 if shot.spins else 0, at, vel, grav, max_range, burning, Color(0.2, 0.9, 0.1) if shot.poison.y > 0 or shot.poison_trail else Color.WHITE)
	return shot


func familiar_arrow(p: Player, target: Node3D) -> void:
	var from := p.eye_position() + p.camera.global_basis.x * -0.4 + Vector3.UP * 0.25
	var aim: Vector3 = (target as Zombie).centre() if target is Zombie else target.global_position + Vector3.UP
	var dir := (aim - from).normalized()
	spawn_player_arrow(p, from, dir * 40.0, 0.0, PowerDefs.ARCHER_RANGE + 5.0, 1.0, WeaponDefs.DAMAGE * p.damage_multiplier(), false)
	sfx_at("bow", from, -9.0)


## A Leviathan Hunter's Great Harpoon: a heavy iron that flies through everything in its way, pinning
## and marking all it strikes.
func spawn_great_harpoon(p: Player, at: Vector3, vel: Vector3, max_range: float, dmg: float) -> void:
	var shot := _launch(Projectile.Kind.ARROW, great_harpoon_mesh(), at, vel, 2.0, max_range, dmg, 3.0, false, 0)
	if shot == null:
		return
	shot.set_owner_player(p)
	shot.from_player = true
	shot.hit_sound = "harpoon_hit"
	shot.pins = HarpoonerKit.GREAT_PIN
	shot.pierce = 99
	shot.harpoon_mark = true
	if Net.active():
		Net.shot(10, at, vel, 2.0, max_range, false, Color.WHITE)


## The Great Harpoon: the whaler's iron, half as big again, with a broad flued head.
var _great_harpoon: Mesh
func great_harpoon_mesh() -> Mesh:
	if _great_harpoon == null:
		var l := LowPoly.new()
		var wood := Color(0.42, 0.3, 0.18)
		var iron := Color(0.32, 0.34, 0.36)
		l.prism(Vector3(0, 0, 0.9), Vector3(0, 0, -1.5), 0.04, 0.036, 6, wood)
		for z: float in [-1.35, -1.25, 0.6, 0.7]:
			l.prism(Vector3(0, 0, z), Vector3(0, 0, z - 0.05), 0.045, 0.045, 6, Color(0.12, 0.1, 0.09))
		l.prism(Vector3(0, 0, -1.5), Vector3(0, 0, -1.85), 0.022, 0.02, 5, iron)
		l.prism(Vector3(0, 0, -1.85), Vector3(0, 0, -2.2), 0.08, 0.0, 4, Color(0.72, 0.75, 0.8))
		for side: float in [-1.0, 1.0]:
			l.prism(Vector3(side * 0.05, 0, -1.92), Vector3(side * 0.13, 0, -1.8), 0.02, 0.0, 3, Color(0.62, 0.65, 0.7))
		_great_harpoon = l.commit()
	return _great_harpoon


## A Tidecaller's wave, a Stormcaller's lightning and Maelstrom, a Tidewarden's burst: each phone has
## its own copy, and the caster's phone (or the host, for a bot) does the sums.
func tide_wave(owner_peer: int, from: Vector3, dir: Vector3, width: float, length: float, damage: float) -> TideWave:
	var wave := TideWave.new(self, owner_peer, from, dir, width, length, damage)
	add_child(wave)
	return wave


## The Stormspear's flight and every leap of its lightning, through these points in turn.
var _spark_field: SparkField


## Where the Magitechians' sparks fly, made when the first one needs it.
func spark_field() -> SparkField:
	if _spark_field == null:
		_spark_field = SparkField.new(self)
		add_child(_spark_field)
	return _spark_field


func storm_arcs(points: PackedVector3Array) -> void:
	if points.size() < 2:
		return
	var arcs := StormArc.new(points)
	add_child(arcs)


func maelstrom(owner_peer: int, at: Vector3) -> Maelstrom:
	var cell := Maelstrom.new(self, owner_peer, at)
	add_child(cell)
	return cell


## A Tide Shell gives way: a ring of seawater thrown out over the ground.
func tide_burst(at: Vector3, reach: float) -> void:
	var ground := Vector3(at.x, ground_at(at), at.z)
	fx_ring(ground, reach, Color(0.55, 0.95, 0.95))
	fx_ring(ground, reach * 0.6, Color(0.8, 1.0, 0.98))
	fx_mist(ground + Vector3.UP * 0.5, reach * 0.22)
	for i in 10:
		var a := TAU * i / 10.0
		fx_gore(ground + Vector3(cos(a) * reach * 0.7, 0.5, sin(a) * reach * 0.7), Color(0.82, 0.98, 1.0))
	sfx_here("shell_burst", ground, -1.0)


func black_water(owner_peer: int, from: Vector3, to: Vector3, seconds: float) -> BlackWater:
	var wake := BlackWater.new(self, owner_peer, from, to, seconds)
	add_child(wake)
	return wake


## A Rigger's lines on this phone, everyone's.
var rig_lines: Array[RigLine] = []


## A Rigger stakes a line. The oldest of theirs comes up when they have more than they may keep, and with
## Cat's Cradle the new line also ties itself to the far ends of the others.
func rig_line(owner_peer: int, from: Vector3, to: Vector3, seconds: float, bits: int, keep: int, cradle: bool) -> RigLine:
	var line := RigLine.new(self, owner_peer, from, to, seconds, bits)
	add_child(line)
	var own: Array[RigLine] = []
	for l: RigLine in rig_lines:
		if is_instance_valid(l) and l.owner_peer == owner_peer and not l.cradle:
			own.append(l)
	while own.size() >= keep:
		remove_rig_line(own.pop_front())
	rig_lines.append(line)
	if cradle:
		for other: RigLine in own:
			if Vector2(other.b.x - to.x, other.b.z - to.z).length() <= HarpoonerKit.RIG_REACH * 1.5:
				var tie := RigLine.new(self, owner_peer, to, other.b, minf(seconds, other.left), bits)
				tie.cradle = true
				tie.tied_to = line
				tie.tied_also = other
				add_child(tie)
				rig_lines.append(tie)
	return line


func remove_rig_line(line: RigLine) -> void:
	rig_lines.erase(line)
	if is_instance_valid(line):
		line.queue_free()


## A Highwayman's thrown knife.
func spawn_knife(p: Player, at: Vector3, vel: Vector3, max_range: float, dmg: float, bounce: int, bleed: bool, slows: bool, close: bool, toll := false) -> void:
	var shot := _launch(Projectile.Kind.ARROW, WeaponDefs.mesh("dagger"), at, vel, 0.0, max_range, dmg, 1.0, false, bounce)
	if shot == null:
		return
	shot.set_owner_player(p)
	shot.from_player = true
	shot.spins = true
	shot.spin_axis = Vector3.RIGHT
	if bleed:
		shot.bleed = Vector2(8.0, 4.0)
	if slows:
		shot.slow_secs = AbilityNumbers.FAN_SLOW
	if close:
		shot.close_from = at
	if toll:
		# The Toll: the knife pins what it strikes, and gleams gold as it flies.
		shot.pins = CrownUpgrades.TOLL_PIN
		shot.toll = true
	if Net.active():
		Net.shot(4, at, vel, 0.0, max_range, false, CrownUpgrades.COIN if toll else Color.WHITE)


## A Mercenary's Nightfall, on this phone.
## A Cartographer's beacon: added to that Cartographer's own set of markers, made on first use.
func plant_beacon(owner_peer: int, at: Vector3, cfg: Dictionary, yaw: float) -> SurveyNet:
	var found: Variant = surveys.get(owner_peer)
	var survey: SurveyNet = found if found != null and is_instance_valid(found) else null
	if survey == null:
		survey = SurveyNet.new(self, owner_peer)
		add_child(survey)
		surveys[owner_peer] = survey
	at.y = ground_at(at)
	survey.add(at, cfg, yaw)
	return survey


## A Cartographer's beacons, if it has any standing, else null.
func survey_of(owner_peer: int) -> SurveyNet:
	var found: Variant = surveys.get(owner_peer)
	return found if found != null and is_instance_valid(found) else null


## A Mercenary's Contract on a creature, as this phone shows it: a gold seal turning over its head.
func show_contract(z: Zombie, secs: float) -> void:
	if z == null or not z.is_alive():
		return
	var old := z.get_node_or_null("ContractSeal")
	if old:
		old.queue_free()
	var seal := ContractSeal.new(z, secs)
	seal.name = "ContractSeal"
	z.add_child(seal)
	sfx_at("contract_seal", z.position, -3.0)


## A Cartographer's beacons take up its new settings.
func refresh_survey(owner_peer: int, cfg: Dictionary) -> void:
	var found: Variant = surveys.get(owner_peer)
	if found != null and is_instance_valid(found):
		(found as SurveyNet).refresh(cfg)


## A Paladin's Consecration. Every phone makes its own and looks after its own people inside it.
func spawn_consecration(owner_peer: int, at: Vector3, radius: float, seconds: float) -> Consecration:
	at.y = ground_at(at)
	var c := Consecration.new(self, owner_peer, at, radius, seconds)
	add_child(c)
	sfx_at("chime", at, -2.0)
	return c


## A Class Upgrade's field (PathField), on this phone. Its owner's phone does what it does to enemies.
func spawn_path_field(owner_peer: int, kind: String, at: Vector3) -> PathField:
	at.y = ground_at(at)
	var f := PathField.new(self, owner_peer, kind, at)
	add_child(f)
	if kind == "blaze":
		# A trail mark points on from the one before it, on every phone alike.
		var last: Variant = _last_blaze.get(owner_peer)
		if last != null and (last as Vector3).distance_to(at) < CrownUpgrades.BLAZE_GAP * 2.5:
			f.turn_to(at - (last as Vector3))
		_last_blaze[owner_peer] = at
	return f
var _last_blaze := {} # peer -> where that Pathfinder's last trail mark went down


## A Rat King's Rat Tide, as seen on this phone.
func spawn_rat_tide(from: Vector3, dir: Vector3) -> void:
	add_child(RatTide.new(from, dir))


## Where enemies fell lately (for a Necromancer's Grave Call), on every phone.
func note_fall(at: Vector3) -> void:
	_falls.append({"at": at, "t": now})
	if _falls.size() > 40:
		_falls.pop_front()


func recent_falls(seconds: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Dictionary in _falls:
		if now - float(f["t"]) <= seconds:
			out.append(f)
	return out


## A grave once raised is not raised again.
func forget_fall(at: Vector3) -> void:
	for i in range(_falls.size() - 1, -1, -1):
		if (_falls[i]["at"] as Vector3).distance_to(at) < 0.05:
			_falls.remove_at(i)


func spawn_nightfall(owner_peer: int, at: Vector3, radius: float, seconds: float, linger: float, bits: int) -> NightfallDome:
	at.y = ground_at(at)
	var dome := NightfallDome.new(self, owner_peer, at, radius, seconds, linger, bits)
	add_child(dome)
	sfx_at("nightfall", at, -2.0)
	return dome


func spawn_axe(p: Player, at: Vector3, vel: Vector3, max_range: float, knock: float, dmg: float) -> void:
	var shot := _launch(Projectile.Kind.AXE, _axe_proj, at, vel, 0.0, max_range, dmg, knock)
	if shot == null:
		p.axe_returned()
	else:
		shot.set_owner_player(p)
		shot.from_player = true
		if Net.active():
			Net.shot(1, at, vel, 0.0, max_range, false, Color.WHITE)


## The Warden's Glaive's third blow: a crescent of light through everything in its line.
func spawn_crescent(p: Player, at: Vector3, dir: Vector3, reach: float, dmg: float) -> void:
	var shot := _launch(Projectile.Kind.ARROW, WeaponDefs.crescent_mesh(), at, dir * 26.0, 0.0, reach, dmg, 1.5, false, 0)
	if Net.active():
		Net.shot(13, at, dir * 26.0, 0.0, reach, false, Color.WHITE)
	if shot:
		shot.set_owner_player(p)
		shot.pierce = 99
		shot.hit_sound = "ward_hit"


func spawn_bolt(p: Player, at: Vector3, vel: Vector3, max_range: float, knock: float, dmg: float, meteor: bool, element := "", empowered := false, loaded := -1) -> void:
	var col := Color(0.7, 0.35, 1.0) if empowered else Color(0.55, 0.75, 1.0)
	match element:
		"fire": col = Color(1.0, 0.5, 0.12)
		"frost": col = Color(0.65, 0.95, 1.0)
		"storm": col = Color(0.95, 0.9, 0.4)
	var bounce := int(p.m("bounces")) + (2 if element == "storm" else 0)
	var shot := _launch(Projectile.Kind.BOLT, _orb_mesh(col), at, vel, 0.0, max_range, dmg, knock, element == "fire", bounce)
	if Net.active():
		Net.shot(2, at, vel, 0.0, max_range, element == "fire", col)
	if shot:
		shot.set_owner_player(p)
		shot.from_player = true
		shot.frost = element == "frost"
		shot.loaded_element = loaded
		if empowered:
			shot.pierce = 2 if p.has_flag("war_shatter") else 1
			shot.stagger = 0.8
			shot.sparks = 2 if p.has_flag("war_echo") else 0
		if meteor:
			shot.blast_radius = 5.0
			shot.scale = Vector3.ONE * 2.0
		else:
			shot.scale = Vector3.ONE


## A Mist Ranger's arrow: it belongs to nobody, so nobody is credited with what it kills.
## `kind`: "fire" sets what it hits burning, "poison" poisons it (Mist Reinforcements, Level 3).
const GARRISON_POISON := Vector2(6.0, 5.0) # damage per second, and seconds

## A Mist Soldier's arrow, from its bow ("bow", "longbow" or "crossbow": its speed and reach are that
## weapon's; a Crossbow bolt flies faster and flatter than a player's, down from the walls).
func garrison_arrow(from: Vector3, target: Vector3, dmg: float, kind := "", weapon := "bow") -> void:
	var speed := 40.0
	var reach := 30.0
	if weapon == "longbow":
		speed = float(WeaponDefs.ALL["longbow"]["speed"])
		reach = Ally.PERCH_REACH + 6.0
	elif weapon == "crossbow":
		speed = 34.0
		reach = Ally.PERCH_CLOSE + 8.0
	var vel := (target - from).normalized() * speed
	var shot := _launch(Projectile.Kind.ARROW, _shot_mesh(""), from, vel, 0.0, reach, dmg, 1.0, kind == "fire")
	if shot:
		shot.garrison = true
		if kind == "poison":
			shot.poison = GARRISON_POISON
		if Net.active():
			Net.shot(0, from, vel, 0.0, reach, kind == "fire", Color(0.2, 0.9, 0.1) if kind == "poison" else Color.WHITE)
	sfx_at("crossbow" if weapon == "crossbow" else "bow", from, -9.0)


func mirror_bolt(from: Vector3, target: Vector3) -> void:
	var shot := _launch(Projectile.Kind.BOLT, _orb_mesh(Color(0.75, 0.55, 1.0)), from, (target - from).normalized() * 26.0, 0.0, 26.0, WeaponDefs.DAMAGE, 1.0)
	if shot:
		shot.set_owner_player(acting())
	sfx_at("spell", from, -8.0)


func _orb_mesh(col: Color) -> Mesh:
	if _orb_meshes.has(col):
		return _orb_meshes[col]
	var sphere := SphereMesh.new()
	sphere.radius = 0.14
	sphere.height = 0.28
	sphere.radial_segments = 8
	sphere.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	sphere.material = m
	_orb_meshes[col] = sphere
	return sphere


## Area damage from a meteor or an explosive arrow.
func blast(at: Vector3, radius: float, damage: float) -> void:
	fx_blast(at, radius, Color(1.0, 0.55, 0.15, 0.55))
	Sfx.play("blast", -2.0, 1.0, 0.1)
	make_noise(at, 16.0)
	for z: Zombie in zombies.duplicate():
		if z.is_alive() and z.centre().distance_to(at) <= radius:
			z.take_damage(damage, z.position - at, 5.0, z.centre())
			if acting():
				acting().on_hit(false)
	for r: Target in rivals_near(at, radius):
		hit_rival(r, damage, at)


func flash_bolt(at: Vector3) -> void:
	_bolt.global_position = Vector3(at.x, ground_at(at), at.z)
	_bolt.rotation.y = randf() * TAU
	_bolt.visible = true
	_bolt_life = 0.22


func thunder_strike(p: Player, at: Vector3) -> void:
	var was := begin_act(p)
	flash_bolt(at)
	sfx_at("thunder", at, -3.0)
	for z: Zombie in zombies.duplicate():
		if z.is_alive() and z.position.distance_to(at) <= PowerDefs.THUNDER_RADIUS:
			z.take_damage(PowerDefs.THUNDER_DAMAGE * p.damage_multiplier(), z.position - at, 4.0, z.centre())
			p.on_hit(false)
	for r: Target in rivals_near(at, PowerDefs.THUNDER_RADIUS):
		hit_rival(r, PowerDefs.THUNDER_DAMAGE * p.damage_multiplier(), at)
	fx_gore(at + Vector3.UP * 0.5, Color(0.7, 0.85, 1.0))
	end_act(was)


func spawn_fireball(at: Vector3, target: Vector3, damage: float, source := "") -> void:
	if Net.is_host():
		Net.enemy_shot(true, at, target, damage, 32.0, true, source)
	var shot := _launch(Projectile.Kind.FIREBALL, _fireball_mesh, at, (target - at).normalized() * 15.0, 0.0, 32.0, damage)
	if shot:
		shot.source = source
	sfx_at("fireball", at, -6.0)


func spawn_enemy_arrow(at: Vector3, target: Vector3, damage: float, max_range: float, burning := false, source := "") -> void:
	if Net.is_host():
		Net.enemy_shot(false, at, target, damage, max_range, burning, source)
	var stinger := source == "mutant_wasp"
	var hunt := source == "selva_archer"
	var star := source == "astrologer"
	var shot := _launch(Projectile.Kind.ENEMY_ARROW, _stinger_mesh() if stinger else _hunt_arrow_mesh() if hunt else WeaponDefs.light_mesh() if star else _arrow_mesh, at, (target - at).normalized() * (22.0 if stinger else 15.0 if star else 26.0), 0.0, max_range + 4.0, damage, 0.0, burning)
	if shot:
		shot.source = source
		if stinger:
			# A Mutant Wasp's stinger: it corkscrews as it flies, venom glistening along it.
			shot.spins = true
			shot.spin_axis = Vector3.BACK
			shot.poison_trail = true
	if star:
		sfx_at("spell", at, -8.0)
	elif not stinger and not hunt:
		sfx_at("bow", at, -6.0) # (an Archer of the Hunt's has its own, SelvaMind)


## An Archer of the Hunt's arrow (SelvaGear): a long dark shaft of yew, grey goose fletchings and one
## red, and a broad leaf-shaped head of dark iron, its edges bright.
static var _hunt_arrow: Mesh
func _hunt_arrow_mesh() -> Mesh:
	if _hunt_arrow == null:
		var l := LowPoly.new()
		l.prism(Vector3(0, 0, 0.42), Vector3(0, 0, -0.42), 0.014, 0.014, 5, SelvaGear.YEW.darkened(0.3))
		l.ovoid(Vector3(0, 0, -0.5), Vector3(0.045, 0.012, 0.1), SelvaGear.IRON.lightened(0.35), SelvaGear.IRON.darkened(0.3), 2, 6)
		l.prism(Vector3(0, 0, -0.58), Vector3(0, 0, -0.64), 0.02, 0.0, 4, SelvaGear.IRON.lightened(0.4))
		for k in 3:
			var a := TAU * k / 3.0
			var fin := Vector3(cos(a), sin(a), 0) * 0.04
			l.prism(Vector3(0, 0, 0.26) + fin * 0.3, Vector3(0, 0, 0.4) + fin, 0.006, 0.022, 3, SelvaGear.FLETCH if k else SelvaGear.OCHRE_RED)
		_hunt_arrow = l.commit()
	return _hunt_arrow


## A Mutant Wasp's shot stinger: a long black barbed dart, red and yellow bands at its root where it
## tore free, and a bead of the god's green venom at the base, nothing like an arrow.
static var _stinger: Mesh
func _stinger_mesh() -> Mesh:
	if _stinger == null:
		var l := LowPoly.new()
		l.prism(Vector3(0, 0, 0.22), Vector3(0, 0, -0.42), 0.035, 0.004, 6, FontaModels.BLACK)
		for k in 4:
			var z := -0.05 - k * 0.08
			for side: float in [-1.0, 1.0]:
				# Barbs, swept back.
				l.prism(Vector3(0, 0, z), Vector3(side * 0.035, 0, z + 0.06), 0.008, 0.0, 3, FontaModels.BLACK.lightened(0.15))
		l.prism(Vector3(0, 0, 0.32), Vector3(0, 0, 0.22), 0.06, 0.045, 7, FontaModels.WASP_RED)
		l.prism(Vector3(0, 0, 0.38), Vector3(0, 0, 0.32), 0.055, 0.06, 7, FontaModels.YELLOW)
		l.ovoid(Vector3(0, 0, 0.44), Vector3(0.05, 0.05, 0.07), FontaModels.GOD_GREEN, FontaModels.GOD_GREEN.darkened(0.3), 3, 6)
		_stinger = l.commit()
	return _stinger


# --- The Sandbox ----------------------------------------------------------------

const STAND_GAP := 3.6 # metres between things on a stand
const STAND_MARGIN := 3.0 # how far in from the edge of the play area a stand row stops


func _inside_play(at: Vector3, margin: float) -> bool:
	return absf(at.x) <= play_half - margin and absf(at.z) <= play_half - margin


## Lays out one of everything along the rows the map marks, each taken thing coming back soon after.
## A row that would run past the edge of the play area wraps into further rows, in towards the middle.
func set_up_stands() -> void:
	_stand_items.clear()
	for row: Dictionary in stands:
		var along := Basis(Vector3.UP, float(row["yaw"])) * Vector3.RIGHT
		var entries: Array = []
		match str(row["kind"]):
			"weapon":
				for id: String in WeaponDefs.ALL:
					if WeaponDefs.lies_around(id):
						entries.append([Pickup.Kind.WEAPON, id])
			"item":
				for id: String in PowerDefs.ALL:
					if not PowerDefs.ALL[id]["familiar"] and not PowerDefs.ALL[id].has("spec") and not PowerDefs.ALL[id].get("relic", false):
						entries.append([Pickup.Kind.POWER, id])
				for id: String in PowerDefs.FOODS:
					entries.append([Pickup.Kind.FOOD, id])
				entries.append([Pickup.Kind.ARROWS, "arrows"])
			"familiar":
				for id: String in PowerDefs.ALL:
					if PowerDefs.ALL[id]["familiar"]:
						entries.append([Pickup.Kind.POWER, id])
		# As many to a row as fit inside the play area; the rest in rows further in towards the middle.
		var start: Vector3 = row["at"]
		var inward := along.cross(Vector3.UP)
		if inward.dot(-start) < 0.0:
			inward = -inward
		var per_row := 1
		while per_row < entries.size() and _inside_play(start + along * (per_row * STAND_GAP), STAND_MARGIN):
			per_row += 1
		for i in entries.size():
			var at: Vector3 = start + along * ((i % per_row) * STAND_GAP) + inward * ((i / per_row) * STAND_GAP)
			_stand_items.append({"kind": entries[i][0], "id": entries[i][1], "at": at, "item": null, "wait": 0.0})
		var first_row := mini(per_row, entries.size())
		var sign_post := Label3D.new()
		sign_post.text = {"weapon": "Weapons", "item": "Potions and food", "familiar": "Familiars"}[str(row["kind"])]
		sign_post.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_post.font = UiTheme.title_font()
		sign_post.font_size = 64
		sign_post.pixel_size = 0.012
		sign_post.modulate = UiTheme.BONE
		sign_post.outline_size = 12
		sign_post.position = start + along * (first_row - 1) * STAND_GAP * 0.5 - inward * 1.2 + Vector3.UP * 3.2
		add_child(sign_post)


func tick_stands(delta: float) -> void:
	for s: Dictionary in _stand_items:
		if is_instance_valid(s["item"]):
			(s["item"] as Pickup).life = 999.0
			continue
		s["wait"] = float(s["wait"]) - delta
		if float(s["wait"]) <= 0.0:
			s["wait"] = 2.0
			s["item"] = spawn_pickup_at(s["at"], s["kind"], s["id"])


## An enemy of your choice, a little way in front of you.
func sandbox_spawn(id: String) -> bool:
	var ahead := -player.global_basis.z
	if ZombieDefs.ALL[id].get("hazard", false):
		# The Hunted are no body to bring in: a stampede runs across in front of you.
		var across := ahead.cross(Vector3.UP).normalized()
		var mid := player.global_position + ahead * 9.0
		selva_stampede(mid - across * SelvaStampede.LENGTH * 0.4, mid + across * SelvaStampede.LENGTH * 0.4)
		return true
	var at := player.global_position + ahead * 9.0
	var cell := grid.to_cell(at)
	if not grid.is_free(cell):
		at = grid.to_world(grid.nearest_free(cell))
	at.y = 0.0
	return spawn_zombie(id, at)


func sandbox_clear() -> void:
	for z: Zombie in zombies.duplicate():
		if z.type_id != "dummy":
			z.release()


## Something thrown by hand, that does its work where it lands.
## `look`: "keg" throws the Great Keg's keg instead of a ball.
func spawn_thrown(at: Vector3, vel: Vector3, col: Color, burst: Callable, burning := false, size := 1.0, look := "") -> Projectile:
	var shot := _launch(Projectile.Kind.BOLT, _shot_mesh("keg") if look == "keg" else _orb_mesh(col), at, vel, 14.0, 70.0, 0.0, 0.0, burning)
	if shot == null:
		burst.call(at + vel * 0.5)
		return null
	shot.set_owner_player(acting())
	shot.from_player = true
	shot.blast_radius = 0.01
	shot.on_burst = burst
	shot.scale = Vector3.ONE * size
	if look == "keg":
		shot.spins = true
	if Net.active():
		Net.shot(7 if look == "keg" else 2, at, vel, 14.0, 70.0, burning, col)
	return shot


## A dart that carries a spark. It jumps to whatever is near when it hits.
func spawn_dart(at: Vector3, vel: Vector3, dmg: float, jumps: int) -> void:
	var col := Color(0.6, 0.92, 1.0)
	var shot := _launch(Projectile.Kind.BOLT, _orb_mesh(col), at, vel, 0.0, 40.0, dmg, 1.0)
	if shot:
		shot.set_owner_player(acting())
		shot.from_player = true
		shot.sparks = jumps
		shot.scale = Vector3.ONE * 0.5
		if Net.active():
			Net.shot(2, at, vel, 0.0, 40.0, false, col)


## A line of light between two points, for a moment. `ember`: orange, a spray of burning powder,
## rather than lightning's blue-white.
func fx_spark(a: Vector3, b: Vector3, ember := false) -> void:
	var m := _sparks[_next_spark]
	_next_spark = (_next_spark + 1) % _sparks.size()
	var length := a.distance_to(b)
	if length < 0.05:
		return
	if ember and _ember_spark_mat == null:
		_ember_spark_mat = StandardMaterial3D.new()
		_ember_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ember_spark_mat.albedo_color = Color(1.0, 0.62, 0.22)
		_ember_spark_mat.disable_fog = true
	m.material_override = _ember_spark_mat if ember else null
	m.look_at_from_position((a + b) * 0.5, b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	m.scale = Vector3(1, 1, length)
	m.visible = true
	_spark_life[_sparks.find(m)] = 0.14


func place_sentry(p: Player, at: Vector3, seconds: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _sentry_mesh()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = Vector3(at.x, ground_at(at), at.z)
	_sentries.append({"node": node, "left": seconds, "timer": 0.4, "owner": p})
	if p and Net.active():
		Net.world_fx(Net.Fx.SENTRY, at, Vector3(seconds, 0, 0), p.net_id())


func _sentry_mesh() -> Mesh:
	if _sentry_look == null:
		_sentry_look = sentry_model()
	return _sentry_look


## The Clockwork Sentry: a tripod, an iron box and a brass barrel pointing -Z. The Store's stage shows
## the same one.
static func sentry_model() -> Mesh:
	var iron := Color(0.27, 0.29, 0.32)
	var brass := Color(0.72, 0.56, 0.22)
	var l := LowPoly.new()
	for a: float in [0.0, TAU / 3.0, TAU * 2.0 / 3.0]:
		l.prism(Vector3(0, 0.95, 0), Vector3(cos(a) * 0.55, 0.0, sin(a) * 0.55), 0.05, 0.04, 5, Color(0.36, 0.24, 0.14))
	l.box(Vector3(0, 1.08, 0), Vector3(0.36, 0.3, 0.56), iron)
	l.prism(Vector3(0, 1.12, -0.2), Vector3(0, 1.12, -1.0), 0.06, 0.05, 6, brass)
	l.box(Vector3(0, 1.12, -0.32), Vector3(1.0, 0.06, 0.06), Color(0.36, 0.24, 0.14))
	return l.commit()


func _tick_sentries(delta: float) -> void:
	for i in range(_sentries.size() - 1, -1, -1):
		var s: Dictionary = _sentries[i]
		s["left"] = float(s["left"]) - delta
		var node: MeshInstance3D = s["node"]
		if float(s["left"]) <= 0.0:
			fx_blast(node.global_position + Vector3.UP * 0.8, 0.8, Color(1.0, 0.8, 0.4, 0.4))
			node.queue_free()
			_sentries.remove_at(i)
			continue
		if not is_instance_valid(s["owner"]):
			continue
		var owner_player: Player = s["owner"]
		s["timer"] = float(s["timer"]) - delta
		if float(s["timer"]) > 0.0:
			continue
		var from := node.global_position + Vector3.UP * 1.12
		var was := begin_act(owner_player)
		var aim_at := aim_point(from, WorldLight.SENTRY_REACH)
		end_act(was)
		if aim_at == Vector3.INF:
			s["timer"] = 0.3
			continue
		s["timer"] = 0.55
		node.rotation.y = atan2(-(aim_at.x - from.x), -(aim_at.z - from.z))
		var dir := (aim_at - from).normalized()
		var shooting := begin_act(owner_player)
		spawn_player_arrow(owner_player, from + dir * 0.9, dir * 45.0, 0.0, WorldLight.SENTRY_REACH + 6.0, 1.0, WeaponDefs.DAMAGE * owner_player.m("inv_damage") * owner_player.damage_multiplier(), false)
		end_act(shooting)
		sfx_at("crossbow", from, -6.0)


## What a turret should shoot at: the closest enemy, or the closest rival player.
func aim_point(from: Vector3, reach: float) -> Vector3:
	var z := nearest_zombie(from, reach, true)
	var r := nearest_rival(from, reach)
	if r and (z == null or r.global_position.distance_squared_to(from) < z.centre().distance_squared_to(from)):
		return r.global_position + Vector3.UP
	return z.centre() if z else Vector3.INF


func _launch(kind: int, m: Mesh, at: Vector3, vel: Vector3, grav: float, max_range: float, dmg: float, knock := 0.0, fire := false, bounces := 0) -> Projectile:
	for p in _projectiles:
		if not p.active:
			p.launch(kind, m, at, vel, grav, max_range, dmg, knock, fire, bounces)
			return p
	return null


## Whether whoever left a burn or a poison is a Magitechian, on this phone or another.
func is_magitechian(peer: int) -> bool:
	if Net.active():
		return str(Net.roster.get(peer, {}).get("class", "")) == Magitech.ID
	return player != null and player.rig != null


func burn_tick(z: Zombie) -> void:
	var who := Net.local_player(z.burn_owner) if Net.active() else player
	var mult := who.m("burn_damage") if who else z.burn_remote_multiplier
	if z.phases:
		mult *= 2.0
	if is_magitechian(z.burn_owner):
		mult *= Magitech.against(z)
	z.next_hitter = z.burn_owner
	z.dot_kind = "fire"
	z.take_damage(6.0 * mult, Vector3.ZERO, 0.0, z.centre())
	if who and who == player:
		player.hit_marker = maxf(player.hit_marker, 0.35)


func register_burning(z: Zombie) -> void:
	if not _burning.has(z):
		_burning.append(z)


## Burning zombies light the night. Only the closest few get a real light.
func _tick_burn_lights() -> void:
	for i in range(_burning.size() - 1, -1, -1):
		if _burning[i].burn_time <= 0.0 or not _burning[i].is_alive():
			_burning.remove_at(i)
	var count := _burn_lights.size()
	if count == 0: return
	if _lit_burning.size() != count:
		_lit_burning.resize(count)
		_lit_burning_distances.resize(count)
	for i in count:
		_lit_burning[i] = null
		_lit_burning_distances[i] = INF
	var camera_at := _player_camera_position()
	# Only the small fixed light budget is ranked; no sorting or per-frame candidate arrays.
	for z in _burning:
		var distance_squared := camera_at.distance_squared_to(z.centre())
		for slot in count:
			if distance_squared < _lit_burning_distances[slot]:
				for shift in range(count - 1, slot, -1):
					_lit_burning[shift] = _lit_burning[shift - 1]
					_lit_burning_distances[shift] = _lit_burning_distances[shift - 1]
				_lit_burning[slot] = z
				_lit_burning_distances[slot] = distance_squared
				break
	var now := Time.get_ticks_msec() * 0.02
	for i in count:
		var light := _burn_lights[i]
		var z := _lit_burning[i]
		light.visible = z != null
		if z:
			light.global_position = z.centre() + Vector3.UP * 0.3
			light.light_energy = 2.2 + sin(now + i) * 0.5


# --- Spawning ----------------------------------------------------------------

func _build_zombie_pools() -> void:
	var plan := Game.zombie_pool_plan()
	for model: String in plan:
		_pools[model] = []
		for i in int(plan[model]):
			var z := Zombie.new(self, model)
			z.net_id = _by_id.size()
			_by_id.append(z)
			add_child(z)
			(_pools[model] as Array).append(z)


const MOUNTS_READY := 3 # bodies with a mount already, of a kind that also walks

## Riders come mounted: their mounts used to be put together the first time each body rode, twelve milliseconds
## apiece, and Gelmar's Horse Lords ride in by the dozen (LL-130). The bodies that have one wait at the front of their
## pool, where whoever needs none does not take them.
func _prepare_mounts() -> void:
	for id: String in ZombieDefs.ALL:
		var d: Dictionary = ZombieDefs.ALL[id]
		if not d.get("mount", "") in Zombie.RIGGED_MOUNTS or not (d.get("maps", []) as Array).has(map_id):
			continue
		var model: String = d["models"][0]
		var pool: Array = _pools.get(model, [])
		var others := ZombieDefs.ALL.values().any(func(o: Dictionary) -> bool: return o != d and (o["models"] as Array).has(model))
		for i in mini(pool.size(), MOUNTS_READY if others else pool.size()):
			if not (pool[i] as Zombie).has_mount():
				(pool[i] as Zombie).give_mount(d["mount"])


func _take_body(pool: Array, id: String) -> Zombie:
	if ZombieDefs.def_of(id).get("mount", "") in Zombie.RIGGED_MOUNTS:
		for i in pool.size():
			if (pool[i] as Zombie).has_mount():
				return pool.pop_at(i)
	return pool.pop_back()


func spawn_map() -> String:
	if mode == Game.Mode.SANDBOX: return ""
	return map_id


func spawn_zombie(id: String, at := Vector3.INF, chase: Target = null) -> bool:
	var models: Array = ZombieDefs.def_of(id)["models"].duplicate()
	models.shuffle()
	var pool: Array = []
	for m: String in models:
		if _pools.has(m) and (_pools[m] as Array).size() > _kept_back(m, id):
			pool = _pools[m]
			break
	if pool.is_empty():
		return false
	# Defend the Fort: each new zombie goes against the gate with the fewest, and rises on its side.
	var roaming := at == Vector3.INF
	var feast := map_id == "thalys" and fort != null
	var gate := fort.least_pressed_gate(zombies) if fort and not fort.gates.is_empty() and (roaming or not feast) else -1
	if roaming:
		if feast and gate >= 0:
			at = _pick_feast_spawn(gate)
		else:
			at = _pick_spawn_point(gate)
			if at == Vector3.INF and gate >= 0:
				at = _pick_spawn_point() # nowhere free on that side right now: rise anywhere, and keep the gate
	if at == Vector3.INF:
		return false
	var z := _take_body(pool, id)
	zombies.append(z)
	_crowd_index_dirty = true
	var minute := director.minute() if director else 0
	z.spawn(id, at, minute)
	if vael_sites and not _warming and not Net.is_client() and not players.is_empty() and not z.dormant and not z.def.get("rooted", false):
		z._start_chase(chase.global_position if chase else random_player_position())
	if z.is_boss() and director and not _warming and not Net.is_client():
		director.boss_entrance(id) # every boss enters with its card (Director.BOSS_CARDS)
	z.vael_roamer = vael_sites != null and (roaming or chase != null)
	z.fort_gate = gate
	if feast and roaming and z.flies:
		z.fort_air_goal = fort.gate_front(fort.gates[gate], at)
	if fort and fort.has_lanes():
		z.fort_gate = fort.lane_at(at) # wherever it rose, that lane is its own from now on
	z.fort_shortcut = randf() < 0.25
	if z.def.has("elements") and not _warming:
		# Fire, Ice or Storm, a third each.
		var elements: Array = z.def["elements"]
		z.set_element(str(elements[randi() % elements.size()]))
	if Net.is_host() and not _warming:
		Net.zombie_spawned(z, id, z.position, minute)
		if z.def.has("weapons"):
			# It picked its weapon at random here; every phone shows the same one.
			Net.zombie_weapon(z)
		if z.element != "":
			Net.zombie_element(z)
	if z.def.has("riders") and not _warming:
		_seat_riders(z)
	return true


## The War Wyvern's riders, each a creature of its own (wyvern_rider), in its saddle.
func _seat_riders(wyvern: Zombie) -> void:
	for i in int(wyvern.def["riders"]):
		if not spawn_zombie("wyvern_rider", wyvern.position):
			return
		var rider: Zombie = zombies.back()
		rider.mount_on(wyvern, i)
		if Net.is_host():
			Net.zombie_mount(rider, wyvern, i)


## Bodies of a kind held back for something still to come: on a map the War Wyvern can still attack,
## two Children of the Woods for its riders.
func _kept_back(model: String, id: String) -> int:
	if model == "woods_child" and id != "wyvern_rider" and map_id == "bastion" and director and not director._mist_boss_spawned:
		return int(ZombieDefs.ALL["war_wyvern"]["riders"])
	return 0


func zombie_by_id(id: int) -> Zombie:
	return _by_id[id] if id >= 0 and id < _by_id.size() else null


## The host raised this one. Each body has the same number on every phone.
func net_spawn_zombie(net_id: int, id: String, at: Vector3, minute: int) -> void:
	var z := zombie_by_id(net_id)
	if z == null:
		return
	if z.active:
		z.release()
	(_pools[z.model_id] as Array).erase(z)
	zombies.append(z)
	z.spawn(id, at, minute)
	z.position = at
	z._net_pos = at


func net_zombie_released(z: Zombie) -> void:
	if not _warming:
		Net.zombie_gone(z)


func net_spawn_pickup(net_id: int, kind: int, item: String, bonus: int, at: Vector3) -> void:
	var p := Pickup.new()
	p.setup(kind, item, bonus)
	add_child(p)
	p.global_position = at
	if vael_sites and vael_sites.holds_supplies(at):
		p.life = INF
	p.net_id = net_id
	_pickup_ids[net_id] = p
	pickups.append(p)


func net_remove_pickup(net_id: int) -> void:
	var p: Pickup = _pickup_ids.get(net_id)
	if p and is_instance_valid(p):
		_remove_pickup_here(p)


func net_visual_shot(mesh: int, at: Vector3, vel: Vector3, grav: float, reach: float, fire: bool, col: Color) -> void:
	var m: Mesh = _arrow_mesh
	if mesh == 1:
		m = _axe_proj
	elif mesh == 2:
		m = _orb_mesh(col)
	elif mesh == 3:
		m = WeaponDefs.chakram_mesh()
	elif mesh == 4:
		m = WeaponDefs.mesh("dagger")
	elif mesh == 5:
		m = WeaponDefs.bolas_mesh()
	elif mesh == 6:
		m = _shot_mesh("musket_ball")
	elif mesh == 7:
		m = _shot_mesh("keg")
	elif mesh == 8:
		m = WeaponDefs.harpoon_mesh()
	elif mesh == 9:
		m = WeaponDefs.flare_mesh()
	elif mesh == 10:
		m = great_harpoon_mesh()
	elif mesh == 11:
		m = _shot_mesh("shard")
	elif mesh == 12:
		m = WeaponDefs.light_mesh()
	elif mesh == 13:
		m = WeaponDefs.crescent_mesh()
	var shot := _launch(Projectile.Kind.ARROW, m, at, vel, grav, reach, 0.0, 0.0, fire)
	if shot:
		shot.visual = true
		if mesh == 9:
			shot.glow = Flare.COLOR
		shot.spins = mesh == 3 or mesh == 4 or mesh == 5 or mesh == 7
		if mesh == 4:
			shot.spin_axis = Vector3.RIGHT
			shot.toll = col.is_equal_approx(CrownUpgrades.COIN)
		if mesh in [0, 6] and col.g > col.r + 0.3:
			shot.poison_trail = true


## Where each player starts. In a fight they start apart.
func player_start(peer: int) -> Vector3:
	var order: Array = Net.roster.keys()
	order.sort()
	var i := maxi(order.find(peer), 0)
	var spots := start_spots
	if Net.pvp() and not rival_spots.is_empty():
		spots = rival_spots
	var s: Vector3 = spots[i % spots.size()] if not spots.is_empty() else Vector3.ZERO
	return Vector3(s.x, ground_at(s) + 0.05, s.z)


## Gather wood in the forest, never beside a gate or inside its approach.
func wood_site_clear(at: Vector3, gate_clearance := WOOD_GATE_CLEARANCE) -> bool:
	if fort == null or fort.inside(at) or not grid.is_free(grid.to_cell(at)) or not terrain.is_walkable(at.x, at.z): return false
	for gate: Dictionary in fort.gates:
		if Vector2(at.x - gate["at"].x, at.z - gate["at"].z).length() < gate_clearance: return false
	for item: Pickup in pickups:
		if item.position.distance_to(at) < 2.5: return false
	return true

func prepare_forest_wood() -> void:
	forest_wood_spots.clear()
	near_wood_spots.clear()
	field_wood_spots.clear()
	if fort == null: return
	var reachable := grid.flood(fort.outside_point())
	# The open ground round the walls, every 3 m: how far out decides near or field.
	var reach := Fort.HALF + 30.0 if fort.region.is_empty() else half_size
	var x := -reach
	while x <= reach:
		var z := -reach
		while z <= reach:
			var out := fort.outside_by(Vector3(x, 0, z))
			if out >= 6.0 and out <= 30.0:
				var at := Vector3(x, 0, z)
				at.y = ground_at(at)
				if absf(x) < half_size - 3.0 and absf(z) < half_size - 3.0 and wood_site_clear(at, WOOD_NEAR_GATE_CLEARANCE) and reachable.has(grid.to_cell(at)):
					(near_wood_spots if out <= 15.0 else field_wood_spots).append(at)
			z += 3.0
		x += 3.0
	for anchor: Vector3 in wood_spots:
		for offset: Vector3 in [Vector3.ZERO, Vector3(2, 0, 1), Vector3(-2, 0, -1), Vector3(0, 0, 3)]:
			var at := anchor + offset
			at.y = ground_at(at)
			if wood_site_clear(at) and reachable.has(grid.to_cell(at)): forest_wood_spots.append(at)
	# Use the tree line too, so one side of the fort cannot exhaust all reachable supplies.
	for tree: Vector3 in tree_spots:
		for angle: float in [0.6, 2.7, 4.8]:
			var at := tree + Vector3(cos(angle), 0, sin(angle)) * 2.4
			at.y = ground_at(at)
			if wood_site_clear(at) and reachable.has(grid.to_cell(at)): forest_wood_spots.append(at)

## How much wood the Fort keeps lying about: 5, and 2 more for each other player.
func wood_target() -> int:
	return 5 + 2 * maxi(0, (Net.roster.size() if Net.active() else 1) - 1)


## One more piece of Fort wood, by the walls, out in the field or in the woods (see WOOD_BANDS).
## Wherever there is room, never two pieces close together.
func stock_wood() -> void:
	if fort == null: return
	var roll := randf()
	var order: Array[String] = []
	for band: String in WOOD_BANDS:
		roll -= float(WOOD_BANDS[band])
		if roll < 0.0 and order.is_empty():
			order.append(band)
	for band: String in WOOD_BANDS:
		if not order.has(band): order.append(band)
	for band in order:
		var spots: Array[Vector3] = {"near": near_wood_spots, "field": field_wood_spots, "forest": forest_wood_spots}[band]
		if spots.is_empty(): continue
		var clearance := WOOD_GATE_CLEARANCE if band == "forest" else WOOD_NEAR_GATE_CLEARANCE
		var start := randi() % spots.size()
		for offset in mini(spots.size(), 40):
			var at := spots[(start + offset * 7) % spots.size()]
			if wood_site_clear(at, clearance) and _wood_apart(at):
				spawn_pickup_at(at, Pickup.Kind.WOOD, "wood")
				return


func _wood_apart(at: Vector3) -> bool:
	for item: Pickup in pickups:
		if item.kind == Pickup.Kind.WOOD and item.position.distance_to(at) < 7.0: return false
	return true


## Somewhere to come back: as far as can be managed from everyone else. A bot asks from its own side.
func far_from_rivals_of(peer: int) -> Vector3:
	var best := Vector3(fog.centre.x, 0, fog.centre.y) if fog else Vector3(0, 0, 4.5)
	var best_d := -1.0
	for i in 12:
		var spot := loot_spots[randi() % loot_spots.size()]
		if fog and not fog.contains(spot, -5.0):
			continue
		var near := INF
		for t: Target in players:
			var other: int = (t as Avatar).peer if t is Avatar else Net.my_id()
			if not t.dead and Net.bots_foes(peer, other):
				near = minf(near, t.global_position.distance_to(spot))
		if near > best_d:
			best_d = near
			best = spot
	return best


func far_from_rivals() -> Vector3:
	var best := Vector3(fog.centre.x, 0, fog.centre.y) if fog else Vector3(0, 0, 4.5)
	var best_d := -1.0
	for i in 12:
		var spot := loot_spots[randi() % loot_spots.size()]
		if fog and not fog.contains(spot, -5.0):
			continue
		var near := INF
		for t in players:
			if t != player and not t.dead:
				near = minf(near, spot.distance_to(t.global_position))
		if near > best_d and near < 90.0:
			best_d = near
			best = spot
	return best


func spawn_gargoyle() -> bool:
	if perches.is_empty() or count_type("gargoyle") >= 2:
		return false
	var best := Vector3.INF
	for i in 8:
		var p: Vector3 = _nearby_perch()
		if player == null or Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length() > 16.0:
			best = p
			break
	return best != Vector3.INF and spawn_zombie("gargoyle", best)


func _nearby_perch() -> Vector3:
	var p: Vector3 = perches[randi() % perches.size()]
	for i in 6:
		if p.distance_to(random_player_position()) < 70.0:
			break
		p = perches[randi() % perches.size()]
	return p


func random_player_position() -> Vector3:
	if players.is_empty():
		return Vector3.ZERO
	return players[randi() % players.size()].global_position


## Somewhere open between lo and hi metres from `near`, or Vector3.INF if no try found one.
func spawn_point_near(near: Vector3, lo: float, hi: float, test := Callable()) -> Vector3:
	for i in 14:
		var a := randf() * TAU
		var at := near + Vector3(cos(a), 0, sin(a)) * randf_range(lo, hi)
		if absf(at.x) > play_half - 3.0 or absf(at.z) > play_half - 3.0:
			continue
		if not terrain.is_walkable(at.x, at.z) or not grid.is_free(grid.to_cell(at)):
			continue
		if test.is_valid() and not test.call(at):
			continue
		at.y = ground_at(at)
		return at
	return Vector3.INF


## Port Vael: something the high tide carries in, out over the flooded flats near someone.
func spawn_on_tide(id: String) -> bool:
	if vael_sites:
		var shore := vael_sites.enemy_site(14.0, 80.0, VaelSites.Shore.FLOODED)
		return shore != Vector3.INF and spawn_zombie(id, shore)
	if tide == null:
		return false
	var at := spawn_point_near(random_player_position(), 14.0, 36.0, func(p: Vector3) -> bool: return tide.flooded(p))
	return at != Vector3.INF and spawn_zombie(id, at)


## Port Vael: an Angler buried on the shore or the seabed, its lure showing, a little way from anyone.
func spawn_angler() -> bool:
	if vael_sites:
		var shore := vael_sites.enemy_site(12.0, 75.0, VaelSites.Shore.EXPOSED)
		return shore != Vector3.INF and spawn_zombie("angler", shore)
	var at := spawn_point_near(random_player_position(), 12.0, 40.0, func(p: Vector3) -> bool:
		return terrain.height(p.x, p.z) < MistTide.HIGH_Y + 0.4 and (tide == null or not tide.flooded(p)))
	return at != Vector3.INF and spawn_zombie("angler", at)


## Fontanova: a Mutant Spider clinging head down to a tree trunk, a way off from someone, to drop on
## whoever comes near (FontaMind). Returns whether one found a tree.
func spawn_spider() -> bool:
	var near := random_player_position()
	var trees := spider_trunks.filter(func(p: Dictionary) -> bool:
		var t: Vector3 = p["at"]
		var d := Vector2(t.x - near.x, t.z - near.z).length()
		return d > 16.0 and d < 42.0)
	if trees.is_empty():
		return false
	var perch: Dictionary = trees.pick_random()
	var tree: Vector3 = perch["at"]
	var out := Vector3(near.x - tree.x, 0, near.z - tree.z).normalized()
	var at := Vector3(tree.x, ground_at(tree), tree.z) + out * (float(perch["girth"]) + FontaMind.CLING)
	if not spawn_zombie("mutant_spider", at):
		return false
	var spider: Zombie = zombies.back()
	spider.position = FontaMind.perch_at(perch, out, ground_at(tree))
	spider.rotation.y = atan2(out.x, out.z) # facing out from the trunk; perched, it tips head down
	spider.reset_physics_interpolation()
	(spider.mesenlla_mind as FontaMind).perched = true
	return true


## Beehives grow where the map says, once each night.
func grow_hives() -> int:
	var grown := 0
	for at: Vector3 in hive_spots:
		if spawn_zombie("beehive", Vector3(at.x, ground_at(at), at.z)):
			grown += 1
	return grown


## Port Vael: a Siren at the water's edge, down on the flats a way off from someone.
func spawn_siren() -> bool:
	if vael_sites:
		var shore := vael_sites.enemy_site(18.0, 85.0, VaelSites.Shore.WATERLINE)
		return shore != Vector3.INF and spawn_zombie("siren", shore)
	var at := spawn_point_near(random_player_position(), 18.0, 34.0, func(p: Vector3) -> bool:
		return terrain.height(p.x, p.z) < MistTide.HIGH_Y + 0.4 and not terrain.open_sea(p.x, p.z))
	return at != Vector3.INF and spawn_zombie("siren", at)


## Port Vael: the Kraken rises in a ring around a flooded approach.
const KRAKEN_RING := 5.5
func raise_kraken() -> int:
	if not vael_sites:
		return 0
	var risen := 0
	for at: Vector3 in vael_sites.kraken_sites(KRAKEN_RING, VaelMind.ARMS):
		if spawn_zombie("kraken_arm", at):
			risen += 1
			fx_water(at, 2.4, Color(0.72, 0.9, 0.92), true)
	return risen


func spawn_mimic() -> bool:
	for i in 8:
		var at: Vector3 = _loot_near_players()
		if grid.is_free(grid.to_cell(at)) and (player == null or at.distance_to(player.global_position) > 10.0):
			return spawn_zombie("mimic", at)
	return false


func spawn_scarecrow() -> bool:
	if crop_spots.is_empty():
		return false
	for i in 6:
		var at: Vector3 = crop_spots[randi() % crop_spots.size()]
		if at.distance_to(random_player_position()) > 90.0:
			continue
		if player == null or at.distance_to(player.global_position) > 14.0:
			return spawn_zombie("scarecrow", at)
	return false


## Fallen Mage's late trick: two zombies claw up beside it.
func raise_for(z: Zombie) -> void:
	for i in 2:
		spawn_zombie("normal", z.position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	fx_blast(z.position + Vector3.UP * 0.3, 2.5, Color(0.5, 0.25, 0.6, 0.4))
	sfx_at("wraith", z.position, -2.0)


func banner(text: String, seconds: float) -> void:
	if director:
		director.show_banner(text, seconds)


## Build a connected exterior spawn table. Each gate has three distance bands so its entire
## approach gets used over a siege, from the foothills to the outer coast.
func _prepare_feast_spawns() -> void:
	var fronts: Array[Vector3] = []
	for gate: Dictionary in fort.gates:
		var anchor: Vector3 = gate["at"]
		var front := fort.gate_front(gate, anchor + (gate["dir"] as Vector3))
		fronts.append(front)
		_feast_spawn_bands.append([PackedVector3Array(), PackedVector3Array(), PackedVector3Array()])
		_feast_spawn_count.append(PackedInt32Array([0, 0, 0]))
	var exterior := grid.reach_from(fronts, func(cell: Vector2i) -> bool:
		var at := grid.to_world(cell)
		return not fort.inside(at) and terrain.is_walkable(at.x, at.z))
	for row in range(2, grid.size - 2, 3):
		for column in range(2, grid.size - 2, 3):
			var cell := Vector2i(column, row)
			if exterior[row * grid.size + column] == 0:
				continue
			var at := grid.to_world(cell)
			var ground := ground_at(at)
			if ground < 0.65 or terrain.in_water(at.x, at.z) or fort.outside_by(at) < 9.0:
				continue
			var gate := -1
			var gap := INF
			for i in fronts.size():
				var offset := at - Vector3(fronts[i].x, 0, fronts[i].z)
				if offset.dot(fort.gates[i]["dir"]) >= 0.0 and offset.length() < gap:
					gate = i
					gap = offset.length()
			if gate < 0 or gap < 15.0:
				continue
			var band := 0 if gap < 33.0 else 1 if gap < 52.0 else 2
			_feast_spawn_bands[gate][band].append(at)


func _pick_feast_spawn(gate: int) -> Vector3:
	var counts := _feast_spawn_count[gate]
	var order := [0, 1, 2]
	order.sort_custom(func(a: int, b: int) -> bool: return counts[a] < counts[b])
	for band: int in order:
		var sites: PackedVector3Array = _feast_spawn_bands[gate][band]
		if sites.is_empty():
			continue
		var best := Vector3.INF
		var best_score := -INF
		for i in mini(sites.size(), 36):
			var at: Vector3 = sites[randi() % sites.size()]
			if not grid.is_free(grid.to_cell(at)) or storm_at(at) != null:
				continue
			var score := 0.0
			var player_gap := INF
			for pl: Target in players:
				if not pl.dead:
					var offset := at - pl.global_position
					offset.y = 0.0
					player_gap = minf(player_gap, offset.length())
					if offset.length_squared() < 36.0 * 36.0 and offset.normalized().dot(pl.look_direction()) > 0.4:
						score -= 20.0
			if player_gap < 15.0:
				continue
			var crowd_gap := 24.0
			for z: Zombie in zombies:
				if z.is_alive():
					crowd_gap = minf(crowd_gap, Vector2(at.x - z.position.x, at.z - z.position.z).length())
			score += crowd_gap + randf_range(0.0, 6.0)
			if crowd_gap > 3.0 and score > best_score:
				best = at
				best_score = score
		if best != Vector3.INF:
			counts[band] += 1
			_feast_spawn_count[gate] = counts
			return best
	return Vector3.INF


## Out of sight and far from every player, at the edge of what they can hear. The map is big,
## so the search stays around the players: a zombie across the river would never find them.
func _pick_spawn_point(fort_gate := -1) -> Vector3:
	if vael_sites and not _warming:
		return vael_sites.enemy_site()
	var best := Vector3.INF
	var best_score := -INF
	for i in 16:
		var p: Vector3
		var lane_spawn := false
		if players.is_empty():
			p = Vector3(randf_range(-half_size + 2, half_size - 2), 0, randf_range(-half_size + 2, half_size - 2))
		else:
			var a := randf() * TAU
			p = random_player_position() + Vector3(cos(a), 0, sin(a)) * randf_range(28.0, 62.0)
			if fort and not fort.region.is_empty() and not fort.gates.is_empty():
				# A stronghold with lanes: up from the foot of the lane to its gate (any lane, if it has none).
				# They step out at the very end of it, between its foot and the rift behind, wherever
				# the players are: there is nowhere else on a lane to come from.
				var lane_gate := fort_gate if fort_gate >= 0 else randi() % fort.gates.size()
				var lane: Array = fort.gates[lane_gate]["lane"]
				if lane.is_empty():
					continue
				var foot: Vector3 = lane.pick_random()
				var b := randf() * TAU
				p = foot + fort.lane_back(lane_gate) * LANE_SPAWN_BACK + Vector3(cos(b), 0, sin(b)) * randf_range(0.0, LANE_SPAWN_SPREAD)
				lane_spawn = true
			elif fort:
				if fort_gate >= 0:
					var d: Vector3 = fort.gates[fort_gate]["dir"]
					a = atan2(d.z, d.x) + randf_range(-0.7, 0.7)
				p = Vector3(cos(a), 0, sin(a)) * randf_range(44.0, 72.0)
			if absf(p.x) > half_size - 2.0 or absf(p.z) > half_size - 2.0:
				continue
		p.y = 0.0
		if fog and not fog.contains(p, -4.0):
			continue
		if storm_at(p) != null:
			continue # nothing rises inside a Mist Storm
		var c := grid.to_cell(p)
		if not grid.is_free(c) or storm_at(grid.to_world(c)) != null:
			continue # (the middle of its cell, where it really rises, can be over a storm's edge)
		if selva_hunt and selva_hunt.calm_at(grid.to_world(c)):
			continue # nor near Selvaria's lit lodge
		var near := INF
		var seen := false
		for pl in players:
			if pl.dead:
				continue
			var to := p - pl.global_position
			to.y = 0.0
			near = minf(near, to.length())
			if to.normalized().dot(pl.look_direction()) > 0.4:
				seen = true
		if near < 26.0 and not lane_spawn:
			continue
		var score := -near * 0.2 + (0.0 if seen else 20.0)
		if score > best_score:
			best_score = score
			best = grid.to_world(c)
	return best


func recycle_zombie(z: Zombie) -> void:
	zombies.erase(z)
	if z.has_mount():
		(_pools[z.model_id] as Array).push_front(z)
	else:
		(_pools[z.model_id] as Array).append(z)


func on_zombie_killed(z: Zombie) -> void:
	if z.is_boss():
		director.boss_fallen(z)
	note_defeated(z)
	make_noise(z.position, 6.0)
	if Net.is_host():
		Net.zombie_died(z, z.last_hitter)
	elif player and z.last_hitter >= 0:
		player.on_kill(z)


## A foe whose fall earns something for everyone in the match (on every phone, once), and whose soul a
## Psychopomp nearby gathers.
func note_defeated(z: Zombie) -> void:
	for p: Player in local_players():
		if p.class_id == "ferryman":
			FerrymanKit.gather(p, z.position, z.last_hitter == p.net_id())
	if player == null or Net.spectating or director.sandbox:
		return
	if z.type_id == "harbourmaster":
		Game.note_harbourmaster()
	if z.type_id == FeastMind.ID and map_id == "thalys" and not _dawn_done and fort and fort.heart_hp > 0.0:
		Game.earn_spec("adorer_pelagros")


## Whose ships fly here, if any (CampanaWar or AstraWar: each has `ships` and `deck_point`).
func fleet() -> Node:
	return campana_war if campana_war else astra_war


## The conquest of Astravale is over and lost: the Armada has no more heart for it (AstraWar).
func astra_ended() -> void:
	director.running = false
	if Net.is_host():
		Net.finish("The Navy withdraws", "%d regions were yours after %s.\n%s" % [astra_war.owned_count(), Game.clock(director.elapsed), Net.score_lines()])
	elif not Net.active():
		astra_lost.emit()


func on_player_died(p: Player) -> void:
	if astra_war and not Net.active():
		astra_war.on_fallen(p) # it costs the Armada heart, and brings you back
		return
	if p.is_bot():
		p.bot.on_fell()
		return
	if Net.active():
		Net.local_died(p.last_foe)
	else:
		player_died.emit()


## Sunrise burns away everything still standing.
## What is heard as a match is won, on every phone: of its own place (DEC-073). The wars have theirs (AstraWar.dawn, and
## Campanara's Great Peal).
const ENDINGS := {"village": "won_village", "fort": "won_fort", "mists": "won_mists", "mesenlla": "won_mesenlla", "bastion": "won_bastion", "vael": "won_vael", "fontanova": "won_fontanova",
	"thalys": "won_thalys", "selvaria": "won_selvaria", "gelmar": "won_gelmar", "alhora": "won_alhora", "rodamon": "won_rodamon", "titella": "won_titella", "lantern_road": "won_lantern_road"}
func on_dawn() -> void:
	var ending := str(ENDINGS.get("lantern_road" if last_light else map_id, ""))
	if ending != "":
		Sfx.play(ending, 2.0)
	for storm: MistStorm in mist_storms.duplicate():
		storm.end_now()
	_dawn_done = true # (and the sun comes up the rest of the way: _dawn_now)
	if campana_war:
		campana_war.dawn() # the Great Peal (Campanara)
	if astra_war:
		astra_war.dawn()
	if land:
		land.dawn()
	for p: Player in local_players():
		p.guard_left = 999.0
		p.burn_time = 0.0
	for z: Zombie in zombies:
		if z.is_alive():
			z.ignite(ZombieDefs.BURN_SECONDS)
			z.burn_owner = z.last_hitter
	get_tree().create_timer(1.2).timeout.connect(_burn_all)
	dawn_reached.emit()


func _burn_all() -> void:
	if Net.is_client():
		return
	for z: Zombie in zombies.duplicate():
		if z.is_alive():
			z.next_hitter = -1
			z.take_damage(99999.0, Vector3.UP, 0.0, z.centre())


## Whether an island's Map Upgrade is in this match, at this level at least (IslandAid).
func aided(id: String, level := 1) -> bool:
	return aid_level >= level and IslandAid.BY_MAP.get(map_id, "") == id


## Whether anybody here takes up the weapons that lie about: not a Magitechian or a Revenant alone.
func arms_wanted() -> bool:
	return Net.active() or player == null or not (player.class_def().get("own_weapon", false) or player.class_def().get("no_weapons", false))


func spawn_pickup_near_player(kind: int, id: String, near: float, far: float, around: Target = null) -> Pickup:
	var centre_at := Vector3.ZERO
	if around:
		centre_at = around.global_position
	elif player:
		centre_at = player.global_position
	for i in 14:
		var a := randf() * TAU
		var at := centre_at + Vector3(cos(a), 0, sin(a)) * randf_range(near, far)
		if vael_sites:
			if vael_sites.can_stock(at, false, 3.0):
				return spawn_pickup_at(at, kind, id)
		elif absf(at.x) < half_size - 2.0 and absf(at.z) < half_size - 2.0 and grid.is_free(grid.to_cell(at)) and not terrain.in_water(at.x, at.z) and storm_at(at) == null and in_reach(at):
			return spawn_pickup_at(at, kind, id)
	return spawn_pickup_random(kind, id)


func spawn_pickup_at(at: Vector3, kind: int, id: String, bonus := 0) -> Pickup:
	if Net.is_client():
		Net.request_drop(at, kind, id, bonus)
		return null
	var p := Pickup.new()
	p.setup(kind, id, bonus)
	add_child(p)
	p.global_position = Vector3(at.x, ground_at(at), at.z)
	if vael_sites and vael_sites.holds_supplies(at):
		p.life = INF
	pickups.append(p)
	if Net.is_host():
		p.net_id = _next_pickup_id
		_next_pickup_id += 1
		_pickup_ids[p.net_id] = p
		Net.pickup_spawned(p, p.global_position)
	return p


## Half of all supplies land in buildings and yards, so exploring pays off.
func spawn_pickup_random(kind: int, id: String) -> Pickup:
	if vael_sites:
		var site := vael_sites.pickup_site(kind)
		if site == Vector3.INF:
			return null
		var arrows := 8 if kind == Pickup.Kind.WEAPON and WeaponDefs.is_ranged(id) else 0
		return spawn_pickup_at(site, kind, id, arrows)
	for i in 14:
		var at: Vector3
		if portals and not loot_spots.is_empty():
			at = loot_spots[randi() % loot_spots.size()]
			if portals and portals.island_of(at) == 0 and (kind in [Pickup.Kind.FOOD, Pickup.Kind.ARROWS] or randf() < 0.85): continue
		elif i < 6 and not loot_spots.is_empty():
			at = _loot_near_players()
		else:
			at = _open_ground_near_players()
		var c := grid.to_cell(at)
		if not grid.is_free(c) or terrain.in_water(at.x, at.z):
			continue
		if storm_at(at) != null:
			continue # nothing is left lying inside a Mist Storm
		if player and at.distance_to(player.global_position) < 4.0:
			continue
		if fog and not fog.contains(at, -3.0):
			continue
		if land and not land.may_lie(at):
			continue
		# Things to find lie apart, not in heaps.
		at += Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5))
		if not grid.is_free(grid.to_cell(at)) or terrain.in_pool(at.x, at.z) or storm_at(at) != null or not in_reach(at):
			continue # nor where nobody could walk to it
		var clash := false
		for other in pickups:
			if Vector2(other.global_position.x - at.x, other.global_position.z - at.z).length() < PICKUP_APART:
				clash = true
				break
		if not clash:
			var bonus := 8 if kind == Pickup.Kind.WEAPON and WeaponDefs.is_ranged(id) else 0
			return spawn_pickup_at(at, kind, id, bonus)
	return null


## Supplies vanish after a while, so they land where someone can reach them in time.
func _loot_near_players() -> Vector3:
	var spot := loot_spots[randi() % loot_spots.size()]
	if players.is_empty():
		return spot
	var near := players[randi() % players.size()].global_position
	for i in 6:
		if spot.distance_to(near) < 70.0:
			break
		spot = loot_spots[randi() % loot_spots.size()]
	return spot


func _open_ground_near_players() -> Vector3:
	if players.is_empty():
		return Vector3(randf_range(-half_size + 3, half_size - 3), 0, randf_range(-half_size + 3, half_size - 3))
	var a := randf() * TAU
	var at := players[randi() % players.size()].global_position + Vector3(cos(a), 0, sin(a)) * randf_range(8.0, 55.0)
	return Vector3(clampf(at.x, -half_size + 3, half_size - 3), 0, clampf(at.z, -half_size + 3, half_size - 3))


## throws: for a weapon with its own ammunition, what it still has; -1 for a fresh one.
func drop_weapon(at: Vector3, id: String, throws := -1) -> void:
	# A class's own weapon never ends up on the ground for someone else to find.
	if not WeaponDefs.lies_around(id):
		return
	var c := grid.nearest_free(grid.to_cell(at))
	var target := at if grid.is_free(grid.to_cell(at)) else grid.to_world(c)
	spawn_pickup_at(target, Pickup.Kind.WEAPON, id, throws + 1 if throws >= 0 and WeaponDefs.own_ammo(id) > 0 else 0)


func remove_pickup(p: Pickup) -> void:
	if Net.active() and p.net_id > 0:
		Net.pickup_gone(p.net_id)
	_remove_pickup_here(p)


func _remove_pickup_here(p: Pickup) -> void:
	pickups.erase(p)
	_pickup_ids.erase(p.net_id)
	p.queue_free()


func count_pickups(kind: int) -> int:
	var n := 0
	for p in pickups:
		if p.kind == kind:
			n += 1
	return n


func collect_weapon(who: Player, p: Pickup) -> void:
	if not who.can_use(p.weapon_id):
		return
	if WeaponDefs.own_ammo(p.weapon_id) > 0:
		who.give_weapon(p.weapon_id, p.throws())
	else:
		who.give_weapon(p.weapon_id)
		who.add_arrows(p.bonus_arrows)
	who.sfx("weapon_change")
	remove_pickup(p)


func _scan_pickups() -> void:
	for p: Player in local_players():
		_scan_pickups_for(p)


func _wants_food(who: Player, food: Dictionary) -> bool:
	return who.hp < who.max_hp() or food.get("jelly", false)


## Food and ammo have the same rules whether found on foot or delivered by a rat.
func wants_supply(who: Player, item: Pickup) -> bool:
	match item.kind:
		Pickup.Kind.FOOD:
			return _wants_food(who, PowerDefs.FOODS[item.item_id])
		Pickup.Kind.ARROWS:
			return who.arrows < who.max_arrows() and who.can_use_arrows()
	return false


func collect_supply(who: Player, item: Pickup) -> bool:
	if not wants_supply(who, item):
		return false
	if item.kind == Pickup.Kind.FOOD:
		var food: Dictionary = PowerDefs.FOODS[item.item_id]
		if food.get("jelly", false):
			who.royal_jelly()
		else:
			who.heal(float(food["heal"]))
			if food.get("haste", false):
				who._buffs["honey"] = {"stat": "speed", "val": PowerDefs.HONEY_SPEED, "left": PowerDefs.HONEY_HASTE, "stacks": 1}
			who.say("%s\n%s" % [item.display_name(), PowerDefs.food_description(item.item_id)])
		who.sfx("eat", -2.0)
	else:
		var before := who.arrows
		who.add_arrows(Pickup.ARROW_BUNDLE)
		who.say("+%d Arrows" % (who.arrows - before))
		who.sfx("pickup", -5.0)
	remove_pickup(item)
	return true


## What lies within reach of one player or bot: taken at once if it is wanted, or offered.
func _scan_pickups_for(who: Player) -> void:
	if who.strings:
		return # (the Puppeteer has no use for any of it)
	if who.dead:
		return
	var near: Pickup = null
	var near_distance_squared := 4.0
	var here := who.global_position
	var named: Pickup = null
	var named_distance_squared := 12.25
	# A weapon just put down stays down until you have walked away from where it fell.
	if who.shun_weapon != "" and Vector2(here.x - who.shun_at.x, here.z - who.shun_at.z).length_squared() > Pickup.SHUN_REACH * Pickup.SHUN_REACH:
		who.shun_weapon = ""
	# One freed out from under the list (its tween, an expiry) is let go of here first: a typed loop
	# over it would stop the whole scan, and nothing nearby could be taken.
	for i in range(pickups.size() - 1, -1, -1):
		if not is_instance_valid(pickups[i]):
			pickups.remove_at(i)
	for p: Pickup in pickups.duplicate():
		if p.in_delivery():
			continue
		var distance_squared := p.global_position.distance_squared_to(here)
		if distance_squared >= 12.25: continue
		if p.kind == Pickup.Kind.WEAPON and p.weapon_id == who.shun_weapon and p.global_position.distance_squared_to(who.shun_at) < 6.25:
			continue
		if distance_squared < named_distance_squared:
			named = p
			named_distance_squared = distance_squared
		if distance_squared > 4.0:
			continue
		match p.kind:
			Pickup.Kind.WEAPON:
				if not who.can_use(p.weapon_id):
					pass
				elif who.carries(p.weapon_id):
					# Spare copy: a Rift Chakram gives its throws, bows give their arrows, the rest stay on the ground.
					if WeaponDefs.own_ammo(p.weapon_id) > 0:
						if who.ammo_of(p.weapon_id) < WeaponDefs.own_ammo_max(p.weapon_id) and p.throws() > 0:
							var got := who.add_own_ammo(p.weapon_id, p.throws())
							who.say("+%d throws" % got)
							who.sfx("pickup", -5.0)
							remove_pickup(p)
					elif p.bonus_arrows > 0:
						who.add_arrows(p.bonus_arrows)
						who.sfx("pickup", -5.0)
						remove_pickup(p)
				elif who.has_empty_slot():
					collect_weapon(who, p)
				elif distance_squared < near_distance_squared:
					near = p
					near_distance_squared = distance_squared
			Pickup.Kind.FOOD, Pickup.Kind.ARROWS:
				if distance_squared < 1.6 * 1.6:
					collect_supply(who, p)
			Pickup.Kind.POWER:
				if distance_squared < 1.6 * 1.6 and who.can_use_power(p.item_id):
					who.activate_power(p.item_id)
					remove_pickup(p)
			Pickup.Kind.TROPHY:
				if distance_squared < 1.8 * 1.8 and who.trophies < SelvaHall.TROPHY_MAX and selva_hall and not selva_hall.open:
					who.trophies += 1
					who.say("Thrall Trophy (%d carried)\nHang %d on the Trophy Hall gate" % [who.trophies, SelvaHall.PEGS])
					who.sfx("trophy_take", -3.0)
					remove_pickup(p)
			Pickup.Kind.WOOD:
				if distance_squared < 1.8 * 1.8 and who.wood < Fort.WOOD_MAX:
					who.wood = mini(Fort.WOOD_MAX, who.wood + Fort.WOOD_PER_PICKUP)
					who.say("Wood: %d" % who.wood)
					who.sfx("pickup", -5.0, 0.7)
					remove_pickup(p)
	who.nearby_weapon = near
	who.named_item = named


# --- Allies, familiars and the church ----------------------------------------

func spawn_ally(kind: String, at: Vector3, seconds: float) -> void:
	var master := acting()
	var cap := int(master.m("ally_cap")) if master else 4
	if Ally.BEASTS.has(kind):
		cap += 4
	var mine := 0
	for other in allies:
		if other.remote_owner == 0 and other.master == master and not other.dead:
			mine += 1
	if mine >= cap and kind != "body":
		return
	var spare: Array = _spare_allies.get(kind, [])
	var a: Ally
	if spare.is_empty():
		a = Ally.new(self, kind)
		add_child(a)
	else:
		a = spare.pop_back()
	a.activate(seconds)
	a.master = master
	_ally_seq = (_ally_seq + 1) % 250
	a.net_index = _ally_seq
	if master:
		a.hp *= master.m("ally_hp")
	var placed := grid.to_world(grid.nearest_free(grid.to_cell(at)))
	placed.y = ground_at(placed) + (Ally.RAVEN_HEIGHT if kind == "raven" else 0.0)
	a.global_position = placed
	allies.append(a)


## A Mist Soldier steps out of the mist at its lane's waystone, to hold the post on that lane.
func spawn_garrison(kind: String, gate: int, at: Vector3, post: Vector3) -> Ally:
	var spare: Array = _spare_allies.get(kind, [])
	var a: Ally
	if spare.is_empty():
		a = Ally.new(self, kind)
		add_child(a)
	else:
		a = spare.pop_back()
	a.activate(INF)
	a.lane = gate
	a.post = post
	if garrison:
		a.hp *= garrison.power
	_ally_seq = (_ally_seq + 1) % 250
	a.net_index = _ally_seq
	var placed := grid.to_world(grid.nearest_free(grid.to_cell(at)))
	placed.y = ground_at(placed)
	a.global_position = placed
	allies.append(a)
	return a


## Someone else's summons, as they are right now.
func net_remote_allies(peer: int, b: PackedByteArray) -> void:
	var seen := {}
	var at := 0
	while at + 9 <= b.size():
		var key := "%d:%d" % [peer, b.decode_u8(at)]
		seen[key] = true
		var a: Ally = _remote_allies.get(key)
		var pos := Vector3(b.decode_s16(at + 2), b.decode_s16(at + 4), b.decode_s16(at + 6)) * 0.01
		if a == null:
			var kind: String = Ally.KINDS[clampi(b.decode_u8(at + 1) & 31, 0, Ally.KINDS.size() - 1)]
			var spare: Array = _spare_allies.get(kind, [])
			if spare.is_empty():
				a = Ally.new(self, kind)
				add_child(a)
			else:
				a = spare.pop_back()
			a.activate(INF)
			a.remote_owner = peer
			a.net_index = b.decode_u8(at)
			a.global_position = pos
			allies.append(a)
			_remote_allies[key] = a
		a.net_biting = (b.decode_u8(at + 1) & 128) != 0
		a.net_hand = clampi((b.decode_u8(at + 1) >> 5) & 3, 0, Ally.HANDS.size() - 1)
		a.net_target = pos
		a.net_yaw = b.decode_u8(at + 8) / 255.0 * TAU
		at += 9
	for key: String in _remote_allies.keys():
		if key.begins_with("%d:" % peer) and not seen.has(key):
			var gone: Ally = _remote_allies[key]
			_remote_allies.erase(key)
			remove_ally(gone)


func forget_peer_allies(peer: int) -> void:
	net_remote_allies(peer, PackedByteArray())


func remove_ally(a: Ally) -> void:
	allies.erase(a)
	a.deactivate()
	if not _spare_allies.has(a.kind):
		_spare_allies[a.kind] = []
	_spare_allies[a.kind].append(a)


## Bodies are built when an ability is chosen, so summoning them later does not stutter.
## Gone at once, with no falling down.
func dismiss_ally(kind: String) -> void:
	var master := acting()
	for a in allies:
		if a.kind == kind and a.remote_owner == 0 and a.master == master and not a.dead:
			a.dead = true
			a.collision_layer = 0
			a.set_dying(0.01)


func prepare_allies(kind: String, count: int) -> void:
	if not _spare_allies.has(kind):
		_spare_allies[kind] = []
	var spare: Array = _spare_allies[kind]
	var in_use := 0
	for a in allies:
		if a.kind == kind and not a.dead:
			in_use += 1
	while spare.size() + in_use < count:
		var a := Ally.new(self, kind)
		add_child(a)
		a.deactivate()
		spare.append(a)


func _imp_wants(p: Player, item: Pickup) -> bool:
	match item.kind:
		Pickup.Kind.FOOD, Pickup.Kind.ARROWS:
			return wants_supply(p, item)
		Pickup.Kind.POWER:
			if not p.can_use_power(item.item_id):
				return false
			if PowerDefs.ALL[item.item_id].get("relic", false):
				return not p.has_power(item.item_id)
			return float(p.powers.get(item.item_id, 0.0)) < p.power_duration(item.item_id) * 0.5
		Pickup.Kind.WOOD:
			return fort != null and p.wood < Fort.WOOD_MAX
	return false


## The imp brings the nearest usable supply within range, leaving weapons where they are.
func imp_steal(p: Player) -> void:
	var best: Pickup = null
	var best_d := PowerDefs.IMP_RANGE * PowerDefs.IMP_RANGE
	for it: Pickup in pickups:
		if not is_instance_valid(it) or it.is_queued_for_deletion() or it.in_delivery():
			continue
		var d := it.global_position.distance_squared_to(p.global_position)
		if d < best_d and d > 4.0 and _imp_wants(p, it):
			best_d = d
			best = it
	if best == null:
		return
	best.set_meta("imp_fetch", true)
	var origin := best.global_position
	var t := best.create_tween() # dies with the item, if the item expires on the way
	var target := Vector3(p.global_position.x, ground_at(p.global_position), p.global_position.z)
	t.tween_property(best, "global_position", target, 0.6)
	t.tween_callback(func() -> void:
		if not is_instance_valid(p) or p.dead or not _imp_wants(p, best):
			best.global_position = origin
		best.remove_meta("imp_fetch")
	)
	p.sfx("pickup", -9.0, 0.8, 0.5)


## Real flames for fire, and rising bubbles for poison, on top of the glow on the ground.
func _dress_puddle(pd: MeshInstance3D, seed_from: int) -> void:
	var flames := Node3D.new()
	flames.visible = false
	pd.add_child(flames)
	for i in 5:
		var a := TAU * (float(i) / 5.0 + seed_from * 0.13)
		var flame := MeshInstance3D.new()
		flame.mesh = WorldLight.flame_mesh()
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(cos(a), 0.0, sin(a)) * (0.0 if i == 0 else 0.75)
		flame.scale = Vector3.ONE * (0.8 if i == 0 else 0.5 + 0.1 * i)
		flames.add_child(flame)
	var bubbles := CPUParticles3D.new()
	bubbles.visible = false
	bubbles.emitting = false
	bubbles.amount = 16
	bubbles.lifetime = 1.1
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	bubbles.emission_box_extents = Vector3(1.0, 0.05, 1.0)
	bubbles.direction = Vector3.UP
	bubbles.spread = 12.0
	bubbles.gravity = Vector3.UP * 0.6
	bubbles.initial_velocity_min = 0.3
	bubbles.initial_velocity_max = 0.8
	bubbles.scale_amount_min = 0.5
	bubbles.scale_amount_max = 1.3
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.14
	ball.radial_segments = 6
	ball.rings = 3
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.5, 1.0, 0.25, 0.8)
	ball.material = look
	bubbles.mesh = ball
	pd.add_child(bubbles)


## shown_only: another player's patch, sent over. It looks the same here, and hurts whoever on this
## phone is on the other side from by. Your own patches go out to the others the same way.
## A patch of the Mistberry Draught's mist (PowerDefs.MIST_TRAIL_RADIUS across, for `life` seconds):
## pale mist welling up off the ground. Only a look: what it does is the drinker's (Player._tick_mistberry).
var _mist_patches: Array[CPUParticles3D] = []
var harpoons := {} # thrown Whaler's Harpoons lying in the world, by their owner's peer (0 alone)
var last_melee: Array[Zombie] = [] # what the last melee swing struck
var _next_mist_patch := 0
const MIST_PATCHES := 16


## Resolve the surface directly below an impact, including walkable props and structures.
func floor_contact(at: Vector3) -> Vector3:
	var floor := ground_at(at)
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.15, Vector3(at.x, minf(floor, at.y) - 2.0, at.z), 1 | Terrain.LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return Vector3(hit.get("position", Vector3(at.x, floor, at.z)))


## Only the firing peer applies the flare's effects.
func flare(at: Vector3, by: Player, shown_only := false, attached: Zombie = null) -> void:
	var f := Flare.new(self, by, shown_only)
	f.position = at
	if is_instance_valid(attached) and attached.is_alive():
		f.attach_to(attached, at)
	else:
		f.position = floor_contact(at)
	add_child(f)
	sfx_at("flare_burst", at, -2.0)
	if not shown_only and Net.active():
		Net.world_fx(Net.Fx.FLARE, at, Vector3(attached.net_id + 1 if is_instance_valid(attached) else 0, 0, 0))


## A thrown Whaler's Harpoon, stuck where it landed (`dir` the way it flew), with a little lamp of
## light round it so its owner can find it again.
func lay_harpoon(peer: int, at: Vector3, dir: Vector3, shown_only := false) -> void:
	take_harpoon(peer)
	var root := Node3D.new()
	root.name = "ThrownHarpoon"
	var mi := MeshInstance3D.new()
	mi.mesh = WeaponDefs.harpoon_mesh()
	mi.position = Vector3(0, 0, 1.22) # the head 0.3 m in; the shaft standing out behind it
	root.add_child(mi)
	add_child(root)
	var fly := dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
	# Stuck in at a slant, its head a little way into the ground or the wall.
	if at.y <= ground_at(at) + 0.25:
		# In the ground it stands up steeply, shaft high, so it can be seen from any side.
		var flat := Vector2(fly.x, fly.z).normalized() if Vector2(fly.x, fly.z).length() > 0.01 else Vector2(0, -1)
		fly = Vector3(flat.x * 0.5, -0.87, flat.y * 0.5)
	if absf(fly.y) > 0.98:
		fly = Vector3(0.2, fly.y, 0).normalized()
	root.global_position = at
	root.look_at(root.global_position + fly, Vector3.UP if absf(fly.y) < 0.98 else Vector3.RIGHT)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.95, 0.8, 0.5)
	glow.light_energy = 0.6
	glow.omni_range = 2.2
	glow.position = Vector3(0, 0, 0.9)
	root.add_child(glow)
	harpoons[peer] = root
	if not shown_only and Net.active():
		Net.world_fx(Net.Fx.HARPOON_LIE, at, dir, peer)


func take_harpoon(peer: int) -> void:
	var lying: Node3D = harpoons.get(peer, null)
	harpoons.erase(peer)
	if lying and is_instance_valid(lying):
		lying.queue_free()


## A Ship's Anchor's slam, seen: a ring of dust running out over the ground, cracks under it, a blast.
## The Honeycomb's bees going out to sting: a little swarm flying in arcs from `from` to `to`, gone as it lands.
func bee_swarm_fx(from: Vector3, to: Vector3) -> void:
	if _bee_mesh == null:
		var l := LowPoly.new()
		l.prism(Vector3(-0.045, 0, 0), Vector3(0.045, 0, 0), 0.03, 0.022, 5, Color(0.98, 0.78, 0.18))
		l.box(Vector3(0.0, 0, 0), Vector3(0.014, 0.06, 0.062), Color(0.1, 0.07, 0.04))
		l.box(Vector3(0.01, 0.04, 0), Vector3(0.06, 0.012, 0.05), Color(0.88, 0.95, 1.0))
		_bee_mesh = l.commit()
	sfx_at("honeycomb_hum", from, -6.0)
	for i in 6:
		var bee := MeshInstance3D.new()
		bee.mesh = _bee_mesh
		bee.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bee)
		bee.global_position = from + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
		var side := Vector3(randf_range(-1, 1), randf_range(0.3, 1.0), randf_range(-1, 1)).normalized() * randf_range(0.6, 1.4)
		var mid := (from + to) * 0.5 + side
		var end := to + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.3), randf_range(-0.25, 0.25))
		var start := bee.global_position
		var flight := randf_range(0.32, 0.45)
		var tw := create_tween()
		tw.tween_method(func(t: float) -> void:
			if not is_instance_valid(bee):
				return
			var a := start.lerp(mid, t)
			var b := mid.lerp(end, t)
			var at := a.lerp(b, t)
			if (b - a).length() > 0.01 and absf((b - a).normalized().y) < 0.98:
				bee.look_at_from_position(at, at + (b - a), Vector3.UP)
			else:
				bee.global_position = at, 0.0, 1.0, flight).set_delay(i * 0.04)
		tw.tween_callback(bee.queue_free)


## A field of change opening (an Adorer's Elixir of Change): a violet ring told first, then green light
## welling up as it opens.
func change_field_fx(at: Vector3, radius: float, tell: float) -> void:
	show_ring(at + Vector3.UP * 0.05, radius, Color(0.82, 0.5, 1.0))
	fx_mist(at + Vector3.UP * 0.3, radius * 0.3)
	get_tree().create_timer(tell).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		show_ring(at + Vector3.UP * 0.05, radius, Color(0.55, 1.0, 0.45))
		fx_blast(at + Vector3.UP * 0.4, radius * 0.7, Color(0.55, 1.0, 0.45, 0.45))
		sfx_at("alq_change", at, -3.0))


## The Censer Flail's release: a ring of embers round the swinger and a cloud of resin smoke rolling out.
func censer_fx(at: Vector3, reach: float) -> void:
	fx_ring(at + Vector3.UP * 0.15, reach, Color(1.0, 0.62, 0.18))
	fx_blast(at + Vector3.UP * 0.8, reach * 0.55, Color(0.95, 0.7, 0.3, 0.35))
	sfx_at("censer_release", at, -1.0)
	var smoke := CPUParticles3D.new()
	smoke.mesh = WyvernRig.puff_mesh()
	smoke.one_shot = true
	smoke.explosiveness = 0.85
	smoke.amount = 22
	smoke.lifetime = 1.6
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	smoke.emission_ring_axis = Vector3.UP
	smoke.emission_ring_radius = 0.5
	smoke.emission_ring_inner_radius = 0.2
	smoke.emission_ring_height = 0.4
	smoke.direction = Vector3(1, 0.4, 0)
	smoke.spread = 180.0
	smoke.flatness = 0.7
	smoke.gravity = Vector3(0, 0.5, 0)
	smoke.initial_velocity_min = reach * 0.8
	smoke.initial_velocity_max = reach * 1.2
	smoke.damping_min = reach * 1.1
	smoke.damping_max = reach * 1.5
	smoke.scale_amount_min = 1.3
	smoke.scale_amount_max = 2.4
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.7, 0.3, 0.75), Color(0.72, 0.64, 0.52, 0.5), Color(0.6, 0.58, 0.55, 0.0)])
	smoke.color_ramp = ramp
	smoke.position = at + Vector3.UP * 0.7
	add_child(smoke)
	smoke.emitting = true
	get_tree().create_timer(smoke.lifetime + 0.3).timeout.connect(smoke.queue_free)


func anchor_quake_fx(at: Vector3, reach: float) -> void:
	fx_blast(at + Vector3.UP * 0.3, reach * 0.6, Color(0.7, 0.62, 0.5, 0.4))
	sfx_at("anchor_slam", at, 0.0)
	var dust := CPUParticles3D.new()
	dust.mesh = WyvernRig.puff_mesh()
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.amount = 26
	dust.lifetime = 1.1
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	dust.emission_ring_axis = Vector3.UP
	dust.emission_ring_radius = 0.34
	dust.emission_ring_inner_radius = 0.12
	dust.emission_ring_height = 0.1
	dust.direction = Vector3(1, 0.25, 0)
	dust.spread = 180.0
	dust.flatness = 0.85
	dust.gravity = Vector3(0, -0.6, 0)
	dust.initial_velocity_min = reach * 0.85
	dust.initial_velocity_max = reach * 1.3
	dust.damping_min = reach * 1.2
	dust.damping_max = reach * 1.6
	dust.scale_amount_min = 1.2
	dust.scale_amount_max = 2.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	ramp.colors = PackedColorArray([Color(0.7, 0.62, 0.5, 0.0), Color(0.62, 0.56, 0.46, 0.6), Color(0.5, 0.46, 0.4, 0.0)])
	dust.color_ramp = ramp
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	dust.global_position = at + Vector3.UP * 0.15
	dust.emitting = true
	# Stones and clods thrown up where it struck.
	var clods := CPUParticles3D.new()
	var clod := BoxMesh.new()
	clod.size = Vector3(0.09, 0.07, 0.08)
	var clod_mat := StandardMaterial3D.new()
	clod_mat.vertex_color_use_as_albedo = true
	clod.material = clod_mat
	clods.mesh = clod
	clods.one_shot = true
	clods.explosiveness = 1.0
	clods.amount = 14
	clods.lifetime = 0.9
	clods.direction = Vector3.UP
	clods.spread = 23.0
	clods.gravity = Vector3(0, -14.0, 0)
	clods.initial_velocity_min = 3.0
	clods.initial_velocity_max = 5.5
	clods.angular_velocity_min = -400.0
	clods.angular_velocity_max = 400.0
	clods.scale_amount_min = 0.6
	clods.scale_amount_max = 1.4
	var clod_ramp := Gradient.new()
	clod_ramp.set_color(0, Color(0.42, 0.34, 0.26))
	clod_ramp.set_color(1, Color(0.3, 0.26, 0.22))
	clods.color_ramp = clod_ramp
	add_child(clods)
	clods.global_position = at + Vector3.UP * 0.1
	clods.emitting = true
	# Cracks: dark jagged lines out from where it struck, widest at the middle, fading away.
	var l := LowPoly.new()
	var crack_col := Color(0.2, 0.15, 0.11, 0.85)
	for i in 9:
		var a := TAU * i / 9.0 + randf() * 0.35
		var p0 := Vector3(cos(a), 0, sin(a)) * 0.3
		var turn := a
		for j in 4:
			turn += randf_range(-0.5, 0.5)
			var p1 := p0 + Vector3(cos(turn), 0, sin(turn)) * randf_range(0.12, 0.34)
			var wide := 0.045 - j * 0.009
			l.box((p0 + p1) * 0.5, Vector3(p0.distance_to(p1) + wide, 0.02, wide), crack_col, Vector3(0, -rad_to_deg(turn), 0))
			if j == 1 and randf() < 0.6:
				# A side crack splitting off.
				var fork := turn + (0.7 if randf() < 0.5 else -0.7)
				var p2 := p1 + Vector3(cos(fork), 0, sin(fork)) * randf_range(0.15, 0.25)
				l.box((p1 + p2) * 0.5, Vector3(p1.distance_to(p2), 0.02, 0.018), crack_col, Vector3(0, -rad_to_deg(fork), 0))
			p0 = p1
	# The dent the crown of the anchor left.
	l.prism(Vector3(0, -0.005, 0), Vector3(0, 0.01, 0), 0.42, 0.36, 10, crack_col.lightened(0.08))
	var cracks := MeshInstance3D.new()
	cracks.mesh = l.commit()
	var crack_mat := StandardMaterial3D.new()
	crack_mat.vertex_color_use_as_albedo = true
	crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cracks.material_override = crack_mat
	cracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cracks)
	cracks.global_position = Vector3(at.x, ground_at(at) + 0.03, at.z)
	cracks.rotation.y = randf() * TAU
	var gone := create_tween()
	gone.tween_interval(1.4)
	gone.tween_property(crack_mat, "albedo_color:a", 0.0, 0.9)
	gone.tween_callback(cracks.queue_free)
	get_tree().create_timer(1.4).timeout.connect(clods.queue_free)
	get_tree().create_timer(1.4).timeout.connect(dust.queue_free)


func drop_mist_patch(at: Vector3, life: float, shown_only := false) -> void:
	if _mist_patches.is_empty():
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		ramp.colors = PackedColorArray([Color(0.75, 0.88, 1.0, 0.0), Color(0.78, 0.9, 1.0, 0.55), Color(0.8, 0.92, 1.0, 0.0)])
		for i in MIST_PATCHES:
			var p := CPUParticles3D.new()
			p.mesh = WyvernRig.puff_mesh()
			p.amount = 8
			p.lifetime = 1.6
			p.local_coords = false
			p.emitting = false
			p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			p.emission_sphere_radius = PowerDefs.MIST_TRAIL_RADIUS * 0.6
			p.direction = Vector3.UP
			p.spread = 40.0
			p.gravity = Vector3(0, 0.25, 0)
			p.initial_velocity_min = 0.1
			p.initial_velocity_max = 0.35
			p.scale_amount_min = 2.2
			p.scale_amount_max = 3.2
			p.color_ramp = ramp
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(p)
			p.set_meta("until", -1.0)
			_mist_patches.append(p)
	var patch := _mist_patches[_next_mist_patch]
	_next_mist_patch = (_next_mist_patch + 1) % MIST_PATCHES
	patch.global_position = Vector3(at.x, ground_at(at) + 0.3, at.z)
	patch.emitting = true
	patch.set_meta("until", now + life)
	if not shown_only and not _warming and Net.active():
		Net.world_fx(Net.Fx.MIST_PATCH, at, Vector3(life, PowerDefs.MIST_TRAIL_RADIUS, 0))


func _tick_mist_patches() -> void:
	for p: CPUParticles3D in _mist_patches:
		if p.emitting and now >= float(p.get_meta("until", -1.0)):
			p.emitting = false


func drop_poison(at: Vector3, burning := false, seconds := 0.0, size := 1.6, shown_only := false, by := 0) -> void:
	var m := _puddles[_next_puddle]
	var life := seconds if seconds > 0.0 else PowerDefs.POISON_TIME
	var owner_peer := by
	if not shown_only and acting():
		owner_peer = acting().net_id()
	_puddle_life[_next_puddle] = life
	_puddle_fire[_next_puddle] = burning
	_puddle_size[_next_puddle] = size
	_puddle_shown_only[_next_puddle] = shown_only
	_puddle_owner[_next_puddle] = owner_peer
	m.scale = Vector3(size / 1.6, 1.0, size / 1.6)
	m.material_override = _fire_puddle if burning else null
	(m.get_child(0) as Node3D).visible = burning
	# A small patch smoulders, ankle high: its flames never stand between its maker and what is behind them.
	(m.get_child(0) as Node3D).scale = Vector3(1.0, 0.16 if size < 1.2 else 1.0, 1.0)
	var bubbles := m.get_child(1) as CPUParticles3D
	bubbles.visible = not burning
	bubbles.emitting = not burning
	_next_puddle = (_next_puddle + 1) % _puddles.size()
	m.global_position = Vector3(at.x, ground_at(at) + 0.07, at.z)
	m.visible = true
	if not shown_only and not _warming and Net.active():
		Net.world_fx(Net.Fx.FIRE_PATCH if burning else Net.Fx.POISON_PATCH, at, Vector3(life, size, 0), owner_peer)


func _tick_poison(delta: float) -> void:
	_tick_mist_patches()
	_poison_tick -= delta
	var tick := _poison_tick <= 0.0
	if tick:
		_poison_tick = 0.5
	for i in _puddles.size():
		if _puddle_life[i] <= 0.0:
			continue
		_puddle_life[i] -= delta
		if _puddle_life[i] <= 0.0:
			_puddles[i].visible = false
			continue
		if not tick:
			continue
		var at := _puddles[i].global_position
		var size := _puddle_size[i]
		# Whoever fights its maker and stands in it here: this phone's player, and the host's bots.
		if Net.pvp():
			for p: Player in local_players():
				if not p.dead and Net.bots_foes(_puddle_owner[i], p.net_id()) and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() < size:
					p.stands_in("burn_time" if _puddle_fire[i] else "poison_left")
					if _puddle_fire[i]:
						p.ignite(2.0)
					else:
						p.apply_status(Net.Status.POISON, 1.5)
		if _puddle_shown_only[i]:
			continue
		var maker := Net.local_player(_puddle_owner[i]) if Net.active() else player
		var was := begin_act(maker)
		for z: Zombie in zombies.duplicate():
			if z.is_alive() and Vector2(z.position.x - at.x, z.position.z - at.z).length() < size:
				if _puddle_fire[i]:
					z.ignite(ZombieDefs.BURN_SECONDS)
				else:
					z.take_damage(PowerDefs.POISON_DPS * 0.5, Vector3.ZERO, 0.0, z.centre())
					if maker == player:
						Game.note_poison(PowerDefs.POISON_DPS * 0.5)
		end_act(was)


## The bell can be heard across the village. Roaming zombies walk over to see why.
## One stroke for each minute gone, half a second apart, and the whole map can hear them.
func ring_bell(minutes: int) -> void:
	_bell_strokes = maxi(_bell_strokes, minutes)
	_bell_wait = 0.0
	for z in zombies:
		if z.position.distance_to(church_door) < 50.0:
			z.hear_bell(church_door)


func bell_strokes_left() -> int:
	return _bell_strokes


func _tick_bell(delta: float) -> void:
	if _bell_strokes > 0:
		_bell_wait -= delta
		if _bell_wait <= 0.0:
			_bell_wait = BELL_GAP
			_bell_strokes -= 1
			_bell_swing = 1.0
			Sfx.play("bell", -2.0, 1.0, 0.2)
	if bell == null or _bell_swing <= 0.0:
		return
	_bell_swing = maxf(0.0, _bell_swing - delta * 0.28)
	bell.rotation.x = sin(Time.get_ticks_msec() * 0.006) * 0.55 * _bell_swing


# --- Traps --------------------------------------------------------------------

static func trap_mesh() -> Mesh:
	if _trap_mesh == null:
		var l := LowPoly.new()
		l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.06, 0), 0.5, 0.5, 8, Color(0.3, 0.3, 0.33))
		l.prism(Vector3(0, 0.0, 0), Vector3(0, 0.1, 0), 0.14, 0.14, 6, Color(0.5, 0.2, 0.15))
		for i in 8:
			var a := TAU * i / 8.0
			l.prism(Vector3(cos(a) * 0.4, 0.05, sin(a) * 0.4), Vector3(cos(a) * 0.32, 0.26, sin(a) * 0.32), 0.05, 0.0, 3, Color(0.78, 0.8, 0.84))
		_trap_mesh = l.commit()
	return _trap_mesh


func place_trap(p: Player, at: Vector3, arming := 0.0) -> void:
	var limit := int(p.m("trap_cap"))
	var theirs: Array[Dictionary] = []
	for t: Dictionary in _traps:
		if t["owner"] == p:
			theirs.append(t)
	while theirs.size() >= limit:
		var old: Dictionary = theirs.pop_front()
		_traps.erase(old)
		(old["node"] as Node).queue_free()
	var mi := MeshInstance3D.new()
	mi.mesh = trap_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(at.x, ground_at(at) + 0.03, at.z)
	if arming > 0.0:
		mi.scale = Vector3.ONE * 0.6
	_traps.append({"node": mi, "at": mi.global_position, "armed_at": now + arming, "owner": p})
	sfx_at("trap", mi.global_position, -8.0)
	if p.has_flag("trap_lure"):
		for z in zombies:
			if z.position.distance_to(at) < 22.0:
				z.hear_bell(at)


func spring_own_trap(p: Player) -> bool:
	var i := _trap_beside(p)
	if i < 0:
		return false
	(_traps[i]["node"] as Node3D).queue_free()
	_traps.remove_at(i)
	return true


func can_spring_trap(p: Player) -> bool:
	return _trap_beside(p) >= 0


func _trap_beside(p: Player) -> int:
	for i in _traps.size():
		var entry: Dictionary = _traps[i]
		var at: Vector3 = entry["at"]
		if entry["owner"] == p and now >= float(entry["armed_at"]) and at.distance_to(p.global_position) <= 2.0 and zombies_near(at, 1.2, 1).is_empty():
			return i
	return -1


func traps_of(p: Player) -> int:
	var n := 0
	for t: Dictionary in _traps:
		if t["owner"] == p:
			n += 1
	return n


func _tick_traps(_delta: float) -> void:
	for i in range(_traps.size() - 1, -1, -1):
		if i >= _traps.size():
			continue
		if not is_instance_valid(_traps[i]["owner"]):
			(_traps[i]["node"] as Node).queue_free()
			_traps.remove_at(i)
			continue
		var owner_player: Player = _traps[i]["owner"]
		var at: Vector3 = _traps[i]["at"]
		if now < float(_traps[i]["armed_at"]):
			continue
		var trap_node := _traps[i]["node"] as Node3D
		if trap_node.scale.x < 1.0:
			trap_node.scale = Vector3.ONE
			sfx_at("trap", at, -6.0)
		var was := begin_act(owner_player)
		var caught := rivals_near(at, 1.1)
		if not caught.is_empty():
			(_traps[i]["node"] as Node).queue_free()
			_traps.remove_at(i)
			sfx_at("trap", at, 0.0)
			hit_rival(caught[0], owner_player.m("trap_damage"), at)
			status_rival(caught[0], Net.Status.STUN, 2.0 + owner_player.m("trap_stun"))
			owner_player.fire("trap_sprung", {"at": at})
			end_act(was)
			continue
		for z: Zombie in zombies:
			if not z.is_alive() or z.flies or z.dormant:
				continue
			if Vector2(z.position.x - at.x, z.position.z - at.z).length() < 1.05:
				_spring_trap(i, z, at)
				break
		end_act(was)


func _spring_trap(i: int, z: Zombie, at: Vector3) -> void:
	var p: Player = _traps[i]["owner"]
	(_traps[i]["node"] as Node).queue_free()
	_traps.remove_at(i)
	sfx_at("trap", at, 0.0)
	z.stun(2.0 + p.m("trap_stun"))
	z.take_damage(p.m("trap_damage"), Vector3.UP, 0.0, z.centre())
	if p.spec_id == "trapper" and z.is_alive():
		z.mark(1.0 + AbilityNumbers.SNARED, AbilityNumbers.SNARED_TIME)
	if p.has_flag("trap_bleed"):
		z.add_dot(AbilityNumbers.TRAP_BLEED, AbilityNumbers.TRAP_BLEED_TIME, true)
	if p.has_flag("trap_fire"):
		z.ignite(ZombieDefs.BURN_SECONDS)
	if p.has_flag("trap_blast"):
		blast(at + Vector3.UP * 0.4, 3.8, 60.0)
	p.fire("trap_sprung", {"z": z, "at": at})
	if p.has_flag("field_snares") and not z.is_alive():
		place_trap(p, at)


# --- Warm-up -----------------------------------------------------------------

## Phones compile a shader the first time something uses it, which shows up as a stutter in
## the middle of a fight. So every enemy and effect is drawn once now, behind the loading screen.
func warm_up() -> void:
	if player == null:
		await get_tree().process_frame
		return
	_load_ahead()
	if _warmed_quality == Game.quality and (map_id != "mists" or _mist_warmed_quality == Game.quality):
		await _warm_own()
		return
	_warmed_quality = Game.quality
	if map_id == "mists":
		_mist_warmed_quality = Game.quality
	_warming = true
	var cam := Camera3D.new()
	cam.far = 400.0
	cam.fov = 100.0
	add_child(cam)
	cam.global_position = Vector3(0, 3.0, 12.0)
	cam.current = true
	var spot := Vector3(0, 0, 6.0)
	var added: Array[Zombie] = []
	var running_effects: Array[Node] = [_gore[_next_gore]]
	for node: Node in get_children():
		if node is MistAtmosphere:
			running_effects.append(node)
	var kinds := ["normal", "clever", "magic", "rider", "wraith", "banshee", "crow", "gargoyle", "mimic", "scarecrow", "hero_infantry", "hero_ranger"]
	var mist_preview: MistSeal
	if map_id == "mists":
		kinds.append_array(MistModels.BORN)
		mist_preview = MistSeal.create(self, Vector3(0, ground_at(spot), 6), 3.0, 0.0, 1.5, 0.0, -1)
		mist_preview.set_physics_process(false)
		cam.position.y += ground_at(spot)
	for i in kinds.size():
		var before := zombies.size()
		if spawn_zombie(kinds[i], spot + Vector3(-5.5 + i, 0, 0)):
			var z := zombies[before]
			added.append(z)
			z.position.y = ground_at(spot) + 0.1 if terrain.has_islands() else 0.1
			z.dormant = false
			if z._lure:
				z._visual.visible = true
			if i % 3 == 0:
				z._show_burning(1.0)
				running_effects.append(z._flames)
			elif i % 3 == 1:
				z._flash_on()
	var allies_from := allies.size()
	for kind: String in ["skeleton", "wolf", "raven", "snake", "fox", "ghost"]:
		spawn_ally(kind, spot + Vector3(allies.size() * 1.5 - 2.0, 0, -2.0), 1.0)
	fx_gore(spot + Vector3(-1, 1, 1), Color(0.5, 0.2, 0.2))
	fx_blast(spot + Vector3(1, 1, 1), 1.5, Color(1.0, 0.55, 0.15, 0.55))
	flash_bolt(spot + Vector3(2, 0, 2))
	fx_impact(spot + Vector3(0, 1.5, 1))
	fx_mist(spot + Vector3(0, 1, 2), 1.0)
	running_effects.append(_mist_pool[0])
	drop_poison(spot + Vector3(-2, 0, 1), true)
	drop_poison(spot + Vector3(2, 0, 1), false)
	var shots: Array[Projectile] = []
	for s: Projectile in [_launch(Projectile.Kind.ARROW, _arrow_mesh, spot + Vector3(-1, 1.6, 2), Vector3.FORWARD, 0.0, 9.0, 0.0),
			_launch(Projectile.Kind.FIREBALL, _fireball_mesh, spot + Vector3(0, 1.6, 2), Vector3.FORWARD, 0.0, 9.0, 0.0),
			_launch(Projectile.Kind.BOLT, _orb_mesh(Color(0.55, 0.75, 1.0)), spot + Vector3(1, 1.6, 2), Vector3.FORWARD, 0.0, 9.0, 0.0)]:
		if s:
			shots.append(s)
	var heavy_preview := HeavyWave.spawn_visual(self, 0, spot, Vector3.FORWARD, 3.0)
	running_effects.append(heavy_preview)
	# The world is frozen during this, but particles only appear when they run.
	for n in running_effects:
		n.process_mode = Node.PROCESS_MODE_ALWAYS
	if ground_marks:
		ground_marks.warm(Vector3(0, ground_at(spot), 0))
	# Enemies and effects, then the village from above and from the fields, then the player's own view.
	await _warm_frame()
	cam.global_position = Vector3(0, 95.0, 0.5)
	cam.look_at(Vector3.ZERO)
	await _warm_frame()
	cam.global_position = Vector3(-35.0, 16.0, 30.0)
	cam.look_at(Vector3(-35.0, 0.0, 36.0))
	await _warm_frame()
	for n in running_effects:
		n.process_mode = Node.PROCESS_MODE_INHERIT
	_mist_pool[0].visible = false
	for z in added:
		z.burn_time = 0.0
		z._stop_flames()
		z.release()
	_burning.clear()
	for gore: CPUParticles3D in _gore:
		gore.emitting = false
		gore.visible = false
	for s in shots:
		s.stop()
	while allies.size() > allies_from:
		remove_ally(allies[-1])
	_bolt.visible = false
	_bolt_life = 0.0
	_blast.visible = false
	_blast_life = 0.0
	for i in _impacts.size():
		_impacts[i].visible = false
		_impact_life[i] = 0.0
	for i in _puddles.size():
		_puddles[i].visible = false
		_puddle_life[i] = 0.0
		for effect: Node3D in _puddles[i].get_children():
			effect.visible = false
			if effect is CPUParticles3D: effect.emitting = false
	if ground_marks:
		ground_marks.clear()
	heavy_preview.queue_free()
	if mist_preview:
		mist_preview.free()
	cam.queue_free()
	player.camera.current = true
	await _warm_own()
	_warming = false


static var _warmed_maps := {} # map -> the quality its own bodies have been drawn at

## Every kind of body this map can send, drawn once where the player stands: Gelmar's legionaries and
## Selvaria's beasts used to build their drawing the first time each came into sight, and only the first
## map of a session had a warm-up at all (LL-124). They are the bodies that wait in the pools, shown for a moment and
## hidden again, so nothing spawns, sounds or counts.
func _warm_own() -> void:
	if _warmed_maps.get(map_id, -1) == Game.quality or mode == Game.Mode.MENU:
		await get_tree().process_frame
		return
	_warmed_maps[map_id] = Game.quality
	var shown: Array[Node3D] = []
	for model: String in _pools:
		if not (_pools[model] as Array).is_empty():
			shown.append((_pools[model] as Array).back())
	for kind: String in _spare_allies:
		if not (_spare_allies[kind] as Array).is_empty():
			shown.append((_spare_allies[kind] as Array).back())
	var was: Array = []
	var cam := player.camera.global_transform
	var across := 9
	for i in shown.size():
		was.append([shown[i].visible, shown[i].position])
		if shown[i] is Zombie:
			(shown[i] as Zombie).dress_as_first(map_id)
		shown[i].visible = true
		var row := i / across
		shown[i].global_position = cam * Vector3((i % across - across / 2) * 1.6, -1.2 - row * 0.4 + 0.4, -7.0 - row * 3.0)
		shown[i].reset_physics_interpolation()
	await _warm_frame()
	for i in shown.size():
		if is_instance_valid(shown[i]):
			shown[i].visible = was[i][0]
			shown[i].position = was[i][1]


## Things that would otherwise be loaded or built at the moment they are first needed.
func _load_ahead() -> void:
	for id: String in WeaponDefs.ALL:
		WeaponDefs.mesh(id)
	for id: String in PowerDefs.ALL:
		PowerDefs.mesh(id)
	for id: String in PowerDefs.FOODS:
		PowerDefs.mesh(id)
	PowerDefs.mesh("arrows")
	for tower: Dictionary in watchtowers:
		_ruin_of(tower)
	if selva_hunt:
		for kind: String in SelvaModels.BEASTS:
			SelvaModels.beast(kind, null).free()
	var t := player.tree_data()
	var groups: Array = (t["core"] as Array).duplicate()
	for spec: Dictionary in t["specs"]:
		groups.append([spec["entry"], spec["final"]])
		groups.append_array(spec["path"])
	for options: Array in groups:
		for a: Dictionary in options:
			for part: String in String(a["icon"]).split("+"):
				Icons.glyph(part)


func _warm_frame() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


# --- Effects -----------------------------------------------------------------

func _build_sparks() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.05, 0.05, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.7, 0.95, 1.0)
	m.disable_fog = true
	box.material = m
	for i in 8:
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_sparks.append(mi)
		_spark_life.append(0.0)


func _build_fx() -> void:
	_build_sparks()
	if _arrow_mesh == null:
		_arrow_mesh = LowPoly.new() \
			.prism(Vector3(0, 0, 0.32), Vector3(0, 0, -0.32), 0.012, 0.012, 4, WeaponDefs.LIGHT_WOOD) \
			.prism(Vector3(0, 0, -0.32), Vector3(0, 0, -0.42), 0.026, 0.0, 4, WeaponDefs.STEEL) \
			.box(Vector3(0, 0, 0.3), Vector3(0.008, 0.07, 0.1), Color(0.9, 0.9, 0.85)) \
			.commit()
		_fireball_mesh = SphereMesh.new()
		_fireball_mesh.radius = 0.22
		_fireball_mesh.height = 0.44
		_fireball_mesh.radial_segments = 8
		_fireball_mesh.rings = 4
		var fm := StandardMaterial3D.new()
		fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fm.albedo_color = Color(1.0, 0.8, 0.42) # (white-hot in its glow: Projectile.halo)
		_fireball_mesh.material = fm
		_bolt_mesh = _make_bolt()
	if _axe_proj == null:
		_axe_proj = WeaponDefs.axe_mesh()
	for i in 24:
		var p := Projectile.new(self)
		add_child(p)
		_projectiles.append(p)
	var hit_tex: Texture2D = load("res://assets/sprites/hit.png")
	for i in 8:
		var s := Sprite3D.new()
		s.texture = hit_tex
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.pixel_size = 0.005
		s.visible = false
		add_child(s)
		_impacts.append(s)
		_impact_life.append(0.0)
	var gore_mesh := BoxMesh.new()
	gore_mesh.size = Vector3.ONE * 0.08
	var gm := StandardMaterial3D.new()
	gm.vertex_color_use_as_albedo = true
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gore_mesh.material = gm
	var shades := Gradient.new()
	shades.set_color(0, Color(1.35, 1.3, 1.25))
	shades.set_color(1, Color(0.62, 0.6, 0.62))
	for i in 6:
		var g := CPUParticles3D.new()
		g.mesh = gore_mesh
		g.amount = 8 if Game.quality == 0 else 14
		# Chips of every size and shade, tumbling as they fly and gone before they land.
		g.scale_amount_min = 0.45
		g.scale_amount_max = 1.25
		g.scale_amount_curve = _shrinking()
		g.color_initial_ramp = shades
		g.particle_flag_rotate_y = true
		g.angle_max = 180.0
		g.one_shot = true
		g.emitting = false
		g.explosiveness = 1.0
		g.lifetime = 0.5
		g.direction = Vector3.UP
		g.spread = 75.0
		g.initial_velocity_min = 2.0
		g.initial_velocity_max = 5.0
		g.gravity = Vector3(0, -14, 0)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
		_gore.append(g)
	_bolt = MeshInstance3D.new()
	_bolt.mesh = _bolt_mesh
	_bolt.visible = false
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bolt)
	ground_marks = GroundMarks.new(self)
	add_child(ground_marks)
	_blast = MeshInstance3D.new()
	var bs := SphereMesh.new()
	bs.radius = 1.0
	bs.height = 2.0
	bs.radial_segments = 10
	bs.rings = 5
	_blast_mat = StandardMaterial3D.new()
	_blast_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blast_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bs.material = _blast_mat
	_blast.mesh = bs
	_blast.visible = false
	_blast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_blast)
	_fire_puddle = StandardMaterial3D.new()
	_fire_puddle.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fire_puddle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fire_puddle.albedo_texture = load("res://assets/sprites/glow.png")
	_fire_puddle.albedo_color = Color(1.0, 0.45, 0.1, 0.85)
	var puddle := PlaneMesh.new()
	puddle.size = Vector2(3.0, 3.0)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.albedo_texture = load("res://assets/sprites/glow.png")
	pm.albedo_color = Color(0.45, 0.95, 0.2, 0.7)
	puddle.material = pm
	for i in PATCHES:
		var pd := MeshInstance3D.new()
		pd.mesh = puddle
		pd.visible = false
		pd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pd)
		_dress_puddle(pd, i)
		_puddles.append(pd)
		_puddle_life.append(0.0)
		_puddle_fire.append(false)
		_puddle_size.append(1.6)
		_puddle_shown_only.append(false)
		_puddle_owner.append(0)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.2)
		l.omni_range = 7.0
		l.visible = false
		add_child(l)
		_burn_lights.append(l)


static func _make_bolt() -> ArrayMesh:
	var l := LowPoly.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var col := Color(0.8, 0.9, 1.0)
	var p := Vector3.ZERO
	var y := 0.0
	while y < 34.0:
		var step := rng.randf_range(2.0, 4.0)
		var q := Vector3(rng.randf_range(-1.1, 1.1), y + step, rng.randf_range(-1.1, 1.1))
		l.prism(p, q, 0.14, 0.09, 4, col)
		p = q
		y += step
	var m := l.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	m.surface_set_material(0, mat)
	return m


## A sound only this phone hears: for what every phone makes its own copy of anyway.
func sfx_here(sound: String, at: Vector3, volume := 0.0) -> void:
	if player:
		Sfx.play_at(sound, at, _player_camera_position(), volume)


func sfx_at(sound: String, at: Vector3, volume := 0.0) -> void:
	if player:
		Sfx.play_at(sound, at, _player_camera_position(), volume)
	if Net.is_host():
		Net.sound_at(sound, at, volume)


## Other players in a circle, if this is a game where you can hurt them: whoever is on the other
## side from the acting player, on another phone or a bot, or this phone's own player when a bot acts.
func rivals_near(at: Vector3, radius: float) -> Array[Target]:
	var out: Array[Target] = []
	if not Net.pvp():
		return out
	var by := acting()
	if by == null:
		return out
	var me := by.net_id()
	for t in players:
		if t.dead:
			continue
		var peer := peer_of(t)
		if peer == 0 or peer == me or not Net.bots_foes(me, peer):
			continue
		if t.global_position.distance_to(at) <= radius:
			out.append(t)
	return out


## The acting player's friends in a circle, not counting themselves.
func friends_near(at: Vector3, radius: float) -> Array[Target]:
	var out: Array[Target] = []
	if not Net.active():
		return out
	var by := acting()
	if by == null:
		return out
	var me := by.net_id()
	for t in players:
		if t.dead:
			continue
		var peer := peer_of(t)
		if peer == 0 or peer == me or Net.bots_foes(me, peer):
			continue
		if t.global_position.distance_to(at) <= radius:
			out.append(t)
	return out


## A blow from the acting player on someone they fight. Their own phone applies it, and here the
## body flashes and shows its health, so the one who struck can see it land.
func hit_rival(t: Target, amount: float, from: Vector3) -> void:
	var by := acting()
	if by and by.rig:
		amount *= 1.0 - Magitech.BOSS_LESS * 0.01
	Net.hit_player(peer_of(t), amount, from, by.net_id() if by else 0)
	if t is Avatar:
		(t as Avatar).show_hit(amount * Net.PVP_DAMAGE)


func status_rival(t: Target, kind: int, seconds: float) -> void:
	var by := acting()
	Net.status_peer(peer_of(t), kind, seconds, by.net_id() if by else 0)


## Puffs of fog that roll out and fade. Mist Leap leaves these behind it.
func fx_mist(at: Vector3, size: float) -> void:
	if _mist_pool.is_empty():
		_build_mist()
	var p := _mist_pool[_next_mist]
	_next_mist = (_next_mist + 1) % _mist_pool.size()
	p.global_position = at
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size * 1.3
	p.initial_velocity_min = size * 0.5
	p.initial_velocity_max = size * 1.5
	p.visible = true
	p.restart()


func _build_mist() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.2, 2.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = load("res://assets/sprites/glow.png")
	m.disable_fog = true
	quad.material = m
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.78, 0.97, 0.98, 0.62))
	ramp.set_color(1, Color(0.55, 0.85, 0.9, 0.0))
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.45))
	grow.add_point(Vector2(1.0, 1.0))
	for i in 10:
		var p := CPUParticles3D.new()
		p.mesh = quad
		p.amount = 14
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.92
		p.lifetime = 1.15
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.5
		p.direction = Vector3(0, 0.25, 0)
		p.spread = 180.0
		p.gravity = Vector3(0, 0.45, 0)
		p.damping_min = 1.2
		p.damping_max = 2.4
		p.color_ramp = ramp
		p.scale_amount_curve = grow
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		_mist_pool.append(p)


## A Guardian's dome marks its timed damage reduction.
func fx_dome(at: Vector3, radius: float, seconds: float) -> void:
	if _dome == null:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 16
		s.rings = 8
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.albedo_color = Color(1.0, 0.82, 0.36, 0.2)
		m.disable_fog = true
		s.material = m
		_dome = MeshInstance3D.new()
		_dome.mesh = s
		_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_dome)
	_dome.global_position = at
	_dome.scale = Vector3.ONE * radius
	_dome.visible = true
	_dome_left = seconds


## The friendly Guardian whose shield reaches you, if any: another phone's, a bot's, or when a bot
## asks, this phone's own player.
func best_cover(at: Vector3) -> Target:
	var best: Target = null
	var best_pct := 0.0
	for t: Target in friends_near(at, 255.0):
		var pct := 0.0
		var reach := 0.0
		if t is Avatar:
			pct = (t as Avatar).cover_pct
			reach = (t as Avatar).cover_radius
		elif t is Player:
			pct = (t as Player).m("cover")
			reach = (t as Player).m("cover_radius")
		if pct > best_pct and at.distance_to(t.global_position) <= reach:
			best = t
			best_pct = pct
	return best


func cover_of(t: Target) -> float:
	if t is Avatar:
		return (t as Avatar).cover_pct
	return (t as Player).m("cover") if t is Player else 0.0


func near_friend() -> Vector3:
	if astra_war and player:
		return astra_war.drop_point(player.global_position)
	for t: Target in friends_near(Vector3.ZERO, INF):
		var c := grid.nearest_free(grid.to_cell(t.global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))))
		return grid.to_world(c)
	return far_from_rivals()


## Where an aimed ability will land. A radius of zero takes it away.
func show_aim(at: Vector3, radius: float) -> void:
	if _aim_ring == null:
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.0, 2.0)
		_aim_ring = MeshInstance3D.new()
		_aim_ring.mesh = plane
		_aim_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var look := ShaderMaterial.new()
		look.shader = load("res://assets/shaders/strike_ring.gdshader")
		_aim_ring.material_override = look
		add_child(_aim_ring)
	_aim_ring.visible = radius > 0.0
	if radius > 0.0:
		_aim_ring.global_position = at + Vector3.UP * 0.15
		_aim_ring.scale = Vector3(radius, 1.0, radius)


## A wave along the ground, shown on every phone.
func fx_ring(at: Vector3, radius: float, col: Color) -> void:
	show_ring(at, radius, col)
	Net.ring_fx(at, radius, col)


func show_ring(at: Vector3, radius: float, col: Color) -> void:
	if _rings.is_empty():
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.0, 2.0)
		for i in 4:
			var mi := MeshInstance3D.new()
			mi.mesh = plane
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var look := ShaderMaterial.new()
			look.shader = load("res://assets/shaders/shock_ring.gdshader")
			mi.material_override = look
			mi.visible = false
			add_child(mi)
			_rings.append({"node": mi, "left": 0.0})
	var ring: Dictionary = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _rings.size()
	var node := ring["node"] as MeshInstance3D
	node.global_position = Vector3(at.x, ground_at(at) + 0.12, at.z)
	node.scale = Vector3(radius, 1.0, radius)
	(node.material_override as ShaderMaterial).set_shader_parameter("tint", Vector3(col.r, col.g, col.b))
	node.visible = true
	ring["left"] = RING_TIME


func _tick_rings(delta: float) -> void:
	for ring: Dictionary in _rings:
		if float(ring["left"]) <= 0.0:
			continue
		ring["left"] = float(ring["left"]) - delta
		var node := ring["node"] as MeshInstance3D
		if float(ring["left"]) <= 0.0:
			node.visible = false
		else:
			(node.material_override as ShaderMaterial).set_shader_parameter("progress", 1.0 - float(ring["left"]) / RING_TIME)


var _rise: CPUParticles3D


## Motes rising around someone, for a level gained. One burst at a time is plenty, so it is reused.
func fx_rise(at: Vector3, col: Color) -> void:
	if _rise == null:
		_rise = CPUParticles3D.new()
		_rise.one_shot = true
		_rise.emitting = false
		_rise.amount = 28
		_rise.lifetime = 1.4
		_rise.explosiveness = 0.7
		_rise.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_rise.emission_ring_axis = Vector3.UP
		_rise.emission_ring_radius = 1.4
		_rise.emission_ring_inner_radius = 0.9
		_rise.emission_ring_height = 0.1
		_rise.direction = Vector3.UP
		_rise.spread = 10.0
		_rise.initial_velocity_min = 1.4
		_rise.initial_velocity_max = 3.0
		_rise.gravity = Vector3(0, 0.5, 0)
		_rise.scale_amount_min = 0.07
		_rise.scale_amount_max = 0.13
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 1))
		fade.set_color(1, Color(1, 1, 1, 0))
		_rise.color_ramp = fade
		_rise.mesh = _mote()
		_rise.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_rise)
	_rise.global_position = at + Vector3.UP * 0.15
	_rise.color = col
	_rise.restart()


## A body dropping to the ground after a hard blow: a low puff of dust round it, bigger the harder.
func fx_dust(at: Vector3, size: float) -> void:
	if _dusts.size() < 3:
		var made := CPUParticles3D.new()
		made.mesh = WyvernRig.puff_mesh()
		made.one_shot = true
		made.emitting = false
		made.explosiveness = 0.95
		made.amount = 6 if Game.quality == 0 else 11
		made.lifetime = 0.8
		made.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		made.emission_ring_axis = Vector3.UP
		made.emission_ring_radius = 0.35
		made.emission_ring_inner_radius = 0.1
		made.emission_ring_height = 0.1
		made.direction = Vector3.UP
		made.spread = 80.0
		made.initial_velocity_min = 0.5
		made.initial_velocity_max = 1.6
		made.gravity = Vector3(0, -0.8, 0)
		made.scale_amount_min = 0.35
		made.scale_amount_max = 0.8
		made.scale_amount_curve = _shrinking()
		made.color = Color(0.42, 0.38, 0.33)
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
		_dusts.append(made)
		_next_dust = _dusts.size() - 1
	var p := _dusts[_next_dust]
	_next_dust = (_next_dust + 1) % _dusts.size()
	p.global_position = at + Vector3.UP * 0.1
	p.scale = Vector3.ONE * clampf(size, 0.5, 1.3)
	p.restart()


## A fallen body going: a few motes in its own colour, drifting up from where it lies.
func fx_rest(at: Vector3, col: Color) -> void:
	if Game.quality == 0 and _rests.size() > 0 and _rests[_next_rest].emitting:
		return
	if _rests.size() < 4:
		var made := CPUParticles3D.new()
		made.one_shot = true
		made.emitting = false
		made.amount = 7 if Game.quality == 0 else 12
		made.lifetime = 1.3
		made.explosiveness = 0.55
		made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		made.emission_box_extents = Vector3(0.55, 0.1, 0.55)
		made.direction = Vector3.UP
		made.spread = 24.0
		made.initial_velocity_min = 0.5
		made.initial_velocity_max = 1.5
		made.gravity = Vector3(0, 0.6, 0)
		made.scale_amount_min = 0.05
		made.scale_amount_max = 0.11
		made.scale_amount_curve = _shrinking()
		made.mesh = _mote()
		made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(made)
		_rests.append(made)
		_next_rest = _rests.size() - 1
	var p := _rests[_next_rest]
	_next_rest = (_next_rest + 1) % _rests.size()
	p.global_position = at + Vector3.UP * 0.25
	p.color = Color(col.r, col.g, col.b, 0.8)
	p.restart()


## From full size to nothing, slowly and then quickly.
func _shrinking() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 1.0), 0.0, 0.0)
	c.add_point(Vector2(0.45, 0.85))
	c.add_point(Vector2(1.0, 0.0), -2.4, 0.0)
	return c


## A small round mote of light: a low sphere looks round from every side, with no billboard to set up.
func _mote() -> SphereMesh:
	if _mote_mesh == null:
		_mote_mesh = SphereMesh.new()
		_mote_mesh.radius = 0.5
		_mote_mesh.height = 1.0
		_mote_mesh.radial_segments = 6
		_mote_mesh.rings = 3
		var look := StandardMaterial3D.new()
		look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		look.vertex_color_use_as_albedo = true
		_mote_mesh.material = look
	return _mote_mesh


## A burst: a ball of light, or, to whoever it goes off around, a wave along the ground (the ball would paint
## the whole screen).
func fx_blast(at: Vector3, radius: float, col: Color) -> void:
	if not _warming and _player_camera_position().distance_to(at) < radius:
		show_ring(at, radius, col)
	else:
		_blast_mat.albedo_color = col
		_blast.global_position = at
		_blast.scale = Vector3.ONE * radius * 0.7
		_blast.visible = true
		_blast_life = 0.18
	if ground_marks and not _warming and GroundMarks.burns(col):
		ground_marks.lay(at, radius)


func fx_impact(at: Vector3) -> void:
	var s := _impacts[_next_impact]
	_impact_life[_next_impact] = IMPACT_TIME
	_next_impact = (_next_impact + 1) % _impacts.size()
	s.global_position = at
	s.pixel_size = 0.0036
	s.modulate = Color.WHITE
	s.offset = Vector2.ZERO
	s.flip_h = randf() < 0.5
	s.flip_v = randf() < 0.5
	s.visible = true


## Sea water thrown up and falling back: something rising out of the tide, a wave breaking. On the
## host, `share` shows the spray on every phone too.
func fx_water(at: Vector3, size: float, col := Color(0.72, 0.9, 0.92), share := false) -> void:
	fx_gore(at + Vector3.UP * 0.3, col.lightened(0.35))
	fx_mist(at + Vector3.UP * 0.4, size * 0.6)
	if share and Net.is_host():
		Net.gore(at + Vector3.UP * 0.3, col.lightened(0.35))


## Burning oil spread over the ground for a moment (a Lighthouse Keeper's lamp breaking).
func fx_fire_patch(at: Vector3, radius: float) -> void:
	var fire := make_flames()
	fire.amount = 26
	fire.emission_box_extents = Vector3(radius * 0.7, 0.15, radius * 0.7)
	fire.lifetime = 0.7
	add_child(fire)
	fire.global_position = Vector3(at.x, ground_at(at) + 0.2, at.z)
	fire.emitting = true
	get_tree().create_timer(1.4).timeout.connect(func() -> void:
		if is_instance_valid(fire):
			fire.emitting = false
			get_tree().create_timer(0.8).timeout.connect(fire.queue_free))


func fx_gore(at: Vector3, col: Color) -> void:
	var g := _gore[_next_gore]
	_next_gore = (_next_gore + 1) % _gore.size()
	g.visible = true
	g.global_position = at
	g.color = col.darkened(0.25)
	g.restart()
