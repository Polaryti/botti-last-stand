extends Node
## Same-Wi-Fi play. One phone is the host and runs the night: zombies, items, the clock.
## Everyone else plays their own character on their own phone, tells the host what it hit, and
## draws the zombies from the host's snapshots. Nothing here needs a server or the internet.

signal lobby_changed
signal rooms_changed
signal game_started
signal all_ready
signal left(reason: String)
signal game_over(title: String, line: String, reached_dawn: bool)
signal back_in_room
signal public_rooms_changed

enum Role { OFFLINE, HOST, CLIENT }
enum Rules { COOP, FFA, TEAMS, FORT, CONQUEST, PUPPETS } # new ones go at the end: they travel between phones
enum Way { LOCAL, ONLINE } # how the phones reach each other

const PORT := 27415
const DISCOVERY_PORT := 27416
const ASK_PORT := 27417
const ASK_EVERY := 2.5
const MAX_PLAYERS := 4
const MAX_SPECTATORS := 4 # watching a match: on top of the players
const PROTOCOL := 112 # (112: the endings' sounds) (111: the Ferrals sculpted, Tornada replanted) (108: 0.25.1) (109: Titella and the Puppeteer) (107: the Magitechian's big shots, and what its weapon becomes) (106: Endins) (105: a room says which land its Conquest is for; the Magitechian's Mist) (104: Rodamón) (103: the classes balanced: beacons strike, marks weaken) (102: Campanara's ramparts solid, its land mended) (101: each class's upgrade, a new sound) (100: Gelmar and Alhora) (99: Times of Conquest: map upgrades, own weapons, the war alone) (98: Astravale by day, new Magitechian weapons) (96: the Magitechian) (93: Campanara, its bells, ships, sounds and new fighters; 94: its elite assaults; 95: three ferries)
const POSE_BYTES := 42 # one player's pose on the wire: see pose_bytes
const CONNECT_WAIT := 25.0 # how long a relay gets to bring two phones together
const BOT_BASE := 2147483000 # peer ids this high are never given to real phones in practice
const BOT_NAMES := ["Aldric", "Mara", "Osric", "Ysolde", "Bram", "Wynn"]
enum Fx { FIRE_PATCH, SPARK, SENTRY, POISON_PATCH, MIST_PATCH, FLARE, HARPOON_LIE, HARPOON_GONE, QUAKE, CENSER, CHANGE_FIELD, BEES, HARRIED, QUARRY_MARK }
enum Support { ASSIST, INTERRUPT, SAVE }
enum Status { FREEZE, STUN, SLOW, BURN, POISON, BLEED, ROOT, REVEAL, BLIND } # new ones go at the end: the number travels
const LIVES := 3 # All vs All: how many times you can fall
const FOG_RESPAWN := 6.0
const SNAPSHOT_EVERY := 0.08
const POSE_EVERY := 0.066
## Zombies per snapshot packet. 12 bytes each, so a packet stays under Epic's 1170-byte limit with room
## for the RPC's own header.
const SNAPSHOT_CHUNK := 80
const BEACON_EVERY := 1.0
const RESPAWN_TIME := 20.0
# A phone's Wi-Fi can go quiet for seconds at a time, so give it longer than ENet's usual 5 seconds.
const TIMEOUT_FACTOR := 64
const TIMEOUT_MIN := 12000
const TIMEOUT_MAX := 45000
const PVP_DAMAGE := 0.55 # players hit each other less hard than they hit the undead
const KILL_POINTS := 5
const RULE_NAMES := ["Co-op Night", "All vs All", "Teams", "Defend the Fort", "Conquest", "The Puppeteer"]
const SOUNDS := ["groan", "attack", "zombie_hurt", "zombie_death", "block", "crow", "gargoyle", "leaper", "wraith", "banshee", "mimic", "creak",
	"blast", "gallop", "hammer", "fireball", "bow", "thunk", "howl", "rooster", "bell", "wolf", "chakram_hit", "cleave", "vanish", "steal", "nightfall", "dagger_fan",
	"beacon_plant", "waygate", "starlight", "falling_star", "unearth", "bolas_wrap",
	"bear_roar", "bear_maul", "eagle_cry", "shapeshift", "quake_warning", "earth_slam", "mist_blink", "storm_call", "fire_warning",
	"fire_breath", "wyvern_roar", "boulder_throw", "boulder_impact", "revenant_roar", "stone_grind", "woods_chatter", "mist_muster", "portal_wound",
	"bear_hurt", "bear_death", "claw_swipe", "eagle_hurt", "eagle_death", "wing_flap", "wyvern_hurt", "wyvern_death", "stag_call", "stag_hurt", "beast_growl", "shapeshifter_death", "stone_hit", "stone_crumble", "revenant_death", "mist_hurt", "mist_dissipate", "storm_hurt", "storm_burst", "woods_hurt", "woods_death", "dawn_mists", "dawn_valleys", "dawn_bastion",
	"boss_bells_revenant", "boss_bells_wyvern", "boss_bells_regent",
	"frost_warning", "frost_burst", "owl_screech", "boar_snort",
	"hook_catch", "harpoon_hit", "flare_burst", "anchor_slam",
	"dawn_vael", "drowned_moan", "drowned_hurt", "drowned_death", "brute_hurt", "brute_death", "hound_snarl", "hound_bite", "hound_death",
	"jelly_sting", "jelly_hum", "jelly_burst", "angler_rise", "angler_bite", "angler_death",
	# The drowned court (Stage 3 of The Sunken Crown).
	"siren_song", "siren_shriek", "siren_hum", "siren_death", "press_shout", "net_throw", "net_land", "witch_call", "witch_death",
	"chain_rattle", "hook_throw", "harbour_bell", "harbour_growl", "lamp_throw", "lamp_smash", "lamp_flare", "lamp_blaze", "keeper_laugh", "keeper_hurt",
	"kraken_rise", "kraken_slam", "kraken_hurt", "kraken_death", "wave_rise", "wave_crash", "crown_toll", "crown_fall", "crown_take",
	"kraken_emerge", "kraken_roar", "kraken_ink", "kraken_whirlpool", "kraken_end", "boss_bells_kraken",
	"sovereign_decree", "sovereign_voice", "sovereign_hurt", "sovereign_death", "boss_bells_sovereign",
	# Last Light
	"leviathan_rise", "leviathan_roar", "leviathan_bite", "leviathan_hurt", "leviathan_death", "waystation", "lighthouse_lit", "boss_bells_leviathan",
	"haul_throw", "blood_water", "rig_line", "line_trip", "great_harpoon",
	"call_tide", "tide_shell", "shell_burst", "stormspear", "chain_lightning", "maelstrom", "serpent_rise", "serpent_bite", "shell_hit",
	"crossing", "toll_bell", "obol", "souls_go",
	# Class Upgrades of the Adept, the Cartographer and the Bandit; the Trappers' Guild
	"mirror_shatter", "encore", "rift_open", "rift_collapse", "coin_flip", "contract_seal", "snare_snap", "trapper_horn", "cache_drop",
	"wreck_gull_call", "wreck_gull_release", "wreck_gull_hurt", "wreck_gull_death", "storm_ray_call", "storm_ray_release", "storm_ray_hurt", "storm_ray_death", "bell_wraith_call", "bell_wraith_release", "bell_wraith_hurt", "bell_wraith_death", "salt_splash", "brine_crack", "knell_strike", "dawn_fontanova",
	"bee_buzz", "bee_sting", "wasp_buzz", "wasp_shot", "wasp_bite", "hive_hum", "hive_hurt", "hive_swarm", "hive_break", "nest_shudder", "snail_squelch", "snail_hurt", "snail_death", "spider_hiss", "spider_pounce", "spider_bite", "spider_hurt", "spider_death", "ostrich_screech", "ostrich_hiss", "ostrich_kick", "ostrich_hurt", "ostrich_death", "moth_flutter", "moth_dust", "insect_hurt", "insect_death", "thornback_grunt", "thornback_death",
	"brazier_lit", "sanctum_open", "altar_wake", "altar_bless", "tide_rising",
	"cult_chant", "worshipper_hurt", "worshipper_death", "priest_intone", "priest_hurt", "priest_death", "elixir_throw", "elixir_shatter", "anoint_chime", "guardian_shout", "guardian_hurt", "guardian_death", "shield_rush", "shield_bash",
	"hierophant_voice", "hierophant_hurt", "hierophant_death", "transmute_rite", "polemarch_voice", "polemarch_hurt", "polemarch_death", "spear_sweep", "phalanx_call",
	"beater_rattle", "beater_clatter", "beater_drive", "beater_hurt", "beater_death", "springbough_creak", "springbough_snap", "springbough_lash", "springbough_hurt", "springbough_death", "glowcap_shuffle", "glowcap_swell", "glowcap_puff", "glowcap_burst", "glowcap_hurt", "glowcap_death", "pipburst_tell", "pipburst_pop", "pipburst_hurt", "ovenback_tell", "ovenback_crash", "ovenback_hurt", "pepperwing_tell", "pepperwing_blast", "pepperwing_hurt",
	"pelagros_arrive", "pelagros_charge", "pelagros_crash", "pelagros_fall", "feast_bless",
	"alq_voice", "alq_roar", "alq_hurt", "alq_death", "alq_shatter", "alq_gather", "alq_nova", "alq_change", "alq_shard", "alq_lance", "boss_bells_alquimelea", "boss_bells_pelagros",
	"censer_swing", "censer_ready", "censer_release", "repeater_shot", "greataxe_swing", "ascend_leap", "ascend_crash", "deicide_strike", "rite_break", "elixir_drink", "change_end", "honeycomb_hum", "honey_forage", "flask_drink", "flask_sour",
	# Selvaria's Hunted (added at the end: sounds travel by their place here).
	"hunted_rumble", "hunted_birds", "hunted_call", "hunted_gallop", "hunted_trample",
	"master_voice", "master_hurt", "master_death", "master_horn", "master_spear_draw", "master_spear_hit", "master_bolas_whirl", "master_bolas_wrap", "master_arrives",
	"venadora_voice", "venadora_hurt", "venadora_death", "venadora_draw", "venadora_arrows", "venadora_snort", "venadora_charge", "venadora_tree", "venadora_snare", "venadora_roots", "venadora_call_rise", "venadora_call", "venadora_sink", "venadora_pounce", "venadora_strike", "venadora_flee", "venadora_heal", "boss_bells_venadora",
	"thrall_inhale", "thrall_bugle", "thrall_voice", "thrall_hurt", "thrall_death",
	"sow_grunt", "sow_warn", "sow_charge", "sow_gore", "sow_tree", "sow_hurt", "sow_death",
	"tuskling_squeak", "tuskling_root", "tuskling_nip", "tuskling_hurt", "tuskling_death", "thicket_torn",
	"tick_quest", "tick_drop", "tick_latch", "tick_burn", "tick_hurt", "tick_death",
	"hart_alarm", "hart_flee", "hart_voice", "hart_hurt", "hart_death", "hart_slain",
	"pack_horn", "pack_brought_down", "turned_hunt", "trophy_take", "trophy_hang", "hall_open", "recurve_shot", "quarry_mark", "mantle_hide", "spear_braced", "dawn_selvaria",
	"vhound_bay", "vhound_snarl", "vhound_bite", "vhound_hurt", "vhound_death", "nightowl_hoot", "nightowl_screech", "nightowl_hurt", "nightowl_death",
	"sarcher_draw", "sarcher_loose", "sarcher_voice", "sarcher_hurt", "sarcher_death",
	# Campanara (DEC-030): its bells, the Armada's guns and ships, the tribes' new fighters.
	"campana_toll", "campana_peal", "campana_muffled", "campana_ring_rope", "great_peal", "dawn_campanara", "broadside_fire", "campana_shell", "airship_drone", "armada_volley", "armada_muster", "grenade_burst", "ship_crash", "flagship_horn", "swivel_shot", "canopy_open", "ladder_grab", "silencer_climb", "silencer_thud", "silencer_voice", "silencer_hurt", "silencer_death", "raider_glide", "raider_voice", "raider_hurt", "raider_death", "ram_roll", "ram_crash", "ram_hurt", "ram_death", "ram_voice", "blunderbuss_shot", "rocket_launch", "rocket_burst", "handbell_ring", "halberd_ring", "clockroom_open",
	# Astravale: its guardians, its star and its war.
	"beam_draw", "beam_burn", "astra_bridge", "astra_bridge_out", "porcelain_tick", "porcelain_hurt", "porcelain_break", "warden_voice", "guardian_wake", "ward_hit", "ward_break", "ward_wave", "wardstone_hurt", "wardstone_break", "ward_hum", "lumen_voice", "glasswing_call", "glasswing_break", "prism_split", "prism_voice", "cantor_song", "cantor_voice", "colossus_rise", "colossus_groan", "colossus_hurt", "colossus_break", "skyray_call", "skyray_hurt", "skyray_death", "rune_hammer", "crystal_burst", "war_horn", "region_taken", "region_lost", "astra_won", "astrarch_voice", "astrarch_hurt", "astrarch_dash", "astrarch_end", "stars_fall", "star_strike", "star_nova", "planet_fall", "sky_lean", "boss_bells_astrarch", "glaive_swing", "glaive_crescent", "hoop_shot",
	# Gelmar and Alhora.
	"great_gun", "ice_crack", "ice_break", "ice_knit", "ice_splash", "ice_hit", "ice_shatter", "frozen_voice", "frozen_hurt", "frozen_death", "steppe_voice", "draugr_voice", "horn_legion", "horn_steppe", "horn_north", "horn_winter", "rope_throw", "rope_cut", "blizzard", "mammoth_call", "mammoth_step", "mammoth_hurt", "mammoth_death", "giant_grunt", "giant_hurt", "giant_death", "borer_rise", "borer_drill", "borer_hurt", "borer_death", "winter_king_voice", "winter_king_call", "winter_king_hurt", "winter_king_death", "dawn_gelmar", "clock_turn", "clock_warning", "deed_done", "deed_work", "sluice_open", "crypt_bar", "mirror_burn", "sand_voice", "sand_hurt", "sand_fall", "sand_rise", "scorpion_click", "scorpion_strike", "scorpion_hurt", "scorpion_death", "mirage_voice", "mirage_split", "mirage_hurt", "mirage_death", "lampguard_voice", "lampguard_alarm", "lampguard_hurt", "lampguard_death", "astrologer_voice", "astrologer_ring", "astrologer_death", "hour_eater_voice", "hour_eater_bite", "hour_eater_hurt", "hour_eater_death", "queen_voice", "queen_hurt", "queen_dash", "queen_rise", "queen_slam", "queen_break", "queen_death", "dawn_alhora", "boss_bells_queen", "armada_land",
	# Rodamón: the beast, the Drovers and what lives along its roads (tools/make_rodamon_audio.py)
	"beast_step", "beast_call", "beast_pain", "beast_mourn", "beast_eats", "beast_stamp", "beast_horn", "beast_gong", "bale", "horn_drovers", "plank_drop", "plank_crash", "herd_run", "herd_crash", "chained_call", "chain_break", "beasts_free", "dawn_rodamon", "drover_voice", "drover_hurt", "drover_death", "raider_whoop", "baron_voice", "baron_hurt", "baron_death", "mistress_voice", "mistress_hurt", "mistress_death", "ram_bleat", "mram_hurt", "mram_death", "ram_charge", "ibex_voice", "ibex_hurt", "ibex_death", "mudback_growl", "mudback_spit", "mud_land", "mudback_hurt", "mudback_death", "marrow_snarl", "marrow_hurt", "marrow_death", "bull_voice", "bull_charge", "bull_hurt", "bull_death", "vulture_voice", "vulture_scream", "vulture_wings", "vulture_hurt", "vulture_death", "great_voice", "great_hurt", "great_death",
	"clay_tick", "clay_hurt", "clay_break", "sleeper_voice", "sleeper_wake", "sleeper_stone", "lamp_voice", "lamp_dark", "reaper_voice", "reaper_whirl", "runner_voice", "runner_hurt", "heron_call", "heron_break", "millstone_voice", "millstone_roll", "sunstone_hum", "sunstone_hurt", "sunstone_break", "eyelid_turn", "eyelid_shut", "day_beam", "endins_won", "lidkeeper_voice", "lidkeeper_hurt", "lidkeeper_stone", "lidkeeper_dash", "lidkeeper_plates", "lidkeeper_death", "boss_bells_lidkeeper",
	# Titella: the troupe, the threads and the stage (tools/make_titella_audio.py).
	"puppet_tick", "puppet_voice", "puppet_hurt", "puppet_break", "nut_crack", "harlequin_bells", "ballerina_key", "ballerina_turn", "troupe_raise", "thread_zip", "thread_swap", "thread_cut", "tangle_drop", "tangle_pull", "needle_throw", "puppeteer_laugh", "puppeteer_hurt", "knot_creak", "knot_hurt", "knot_snap", "cross_falls", "cross_crash", "limelight", "footlight_out", "footlight_on", "scissors_ring", "scissors_snip", "bag_lands", "scene_dark", "scene_bags", "scene_encore", "curtain",
	# Tornada: the Ferrals, their machines and the hole in the sky (tools/make_tornada_audio.py).
	"hyena_laugh", "hyena_hurt", "hyena_death", "boar_voice", "hare_voice", "hare_cock", "hare_shot", "badger_voice", "badger_build", "weasel_squeak", "weasel_fuse", "ox_bellow", "ox_charge", "rook_call", "gun_burst", "pylon_hum", "pylon_break", "iron_hurt", "machine_break", "ferral_clank", "ferral_hurt", "ferral_death", "steam_hiss", "steam_burst", "crawler_run", "crawler_shell", "mistress_voice", "mistress_cannon", "mistress_death", "karrag_voice", "karrag_hammer", "karrag_steam", "karrag_hurt", "karrag_death", "boss_bells_karrag", "bomb_lob", "bomb_blast", "shell_whistle", "shell_blast", "boiler_break", "horn_ferrals", "train_whistle", "portal_tear", "portal_shut", "tram_bell", "tornada_won",
	# How each night ends (tools/make_ending_audio.py).
	"won_village", "won_fort", "won_mists", "won_mesenlla", "won_bastion", "won_vael", "won_fontanova", "won_thalys", "won_selvaria", "won_gelmar", "won_alhora", "won_rodamon", "won_titella", "won_lantern_road"]
const ANIMS := ["", "Idle", "Walking_A", "Walking_C", "Running_A", "Hit_A", "1H_Melee_Attack_Chop", "Unarmed_Melee_Attack_Punch_A", "Spellcast_Shoot",
	"2H_Ranged_Shoot", "PickUp", "Death_A", "Death_B", "Thrust", "Overhead", "Sweep",
	# What the creatures of Mesenlla are doing (MesenllaModels.animate).
	"m_swipe", "m_rear", "m_charge", "m_slam", "m_cast", "m_breath", "m_throw", "m_blink", "m_stag", "m_beast", "m_shift",
	"m_paw", "m_wolf", "m_bite", "m_lunge", "m_howl", "m_owl", "m_dive", "m_boar", "m_gore",
	# A Woodland Cavalry rider astride its bear.
	"Ride", "RideCharge", "RideThrust", "RideBrandish",
	# Port Vael: a Lantern Jelly's sting, a Siren's song, a Kraken's Arm rising and sinking; and the drowned
	# court's throws and calls (BodyAnim). Never more than 63 of these: the top bits carry poison and bleeding.
	"m_sting", "m_song", "m_rise", "m_sink", "Throw", "WindUp", "Raise",
	# The Kraken: its sweep, its ink, its hook, its roar and its whirlpool (KrakenModels).
	"m_sweep", "m_ink", "m_grab", "m_roar", "m_pull",
	# Selvaria's Springbough springing up and bending itself back down (SelvaModels).
	"m_spring", "m_reset",
	# Selvaria's Glowcap swelling to burst (SelvaModels).
	"m_swell",
	# The Master of the Horn raising his horn to his lips (BodyAnim).
	"HornBlow",
	# A Trophy Thrall throwing its head back to bugle (BodyAnim).
	"Bugle",
	# An Archer of the Hunt drawing its longbow, and loosing (BodyAnim).
	"BowDraw", "BowLoose",
	# A Steppe Rider loosing from the saddle (BodyAnim).
	"HorseBow",
	# A Sandbound fallen to a heap (BodyAnim).
	"Heap"]

var role: int = Role.OFFLINE
var way: int = Way.LOCAL
var night_map := "village" # which map a co-op night is played on: the host's choice
var map_random := false # the host chose a random place: rolled each time a match starts
var fort_map := "fort" # which stronghold Defend the Fort is played on: the host's choice
var conquest_map := "astravale" # and which land Conquest is for
var online: EpicNet # stays once made, because its system can only start once
var room_code := ""
var room_problem := "" # why there is no short code
var room_listed := true # online: shown in the list of public games, or found only by its code
var public_rooms: Array[Dictionary] = [] # online games waiting for players, as last looked up
var looking_up := false
var lookup_problem := ""
var _room_dirty := false
var _room_wait := 0.0
var _connect_wait := 0.0
var rules: int = Rules.COOP
var difficulty := 1
var spectate_cam: Camera3D
## Spectator Mode. On a spectator's phone: it watches a match it is not in (not in the roster, no body
## in the world). On the host: who is watching, and whether anyone may.
var spectating := false
var spectators := {} # host: peer id -> {name}
var allow_spectators := true
var _watching := 0
var roster := {} # peer id -> {name, class, team, score, deaths}
var rooms := {} # address -> {name, players, rules, seen}
var weather := 0 # tonight's Weather.Kind, as the host rolled it
var fog_centre := Vector2.ZERO # where the fog closes in on, in All vs All
var last_winner := 0
var _started_with := 0
var in_game := false
var world: World
var started_loading := false

var _beacon: PacketPeerUDP
var _listener: PacketPeerUDP
var _searchers := 0 # how many screens are looking for games
var _addresses := PackedStringArray()
var _addresses_at := 0
var _beacon_timer := 0.0
var _answer: PacketPeerUDP
var _ask_timer := 0.0
var use_beacons := true # a test can switch these off to try the other way of finding a game
var _snap_timer := 0.0
var _pose_timer := 0.0
var _clock_timer := 0.0
var _respawn_left := -1.0
var _loaded := {}
var _avatars := {} # peer id -> Avatar
var _sound_ids := {}
var _anim_ids := {}
var _weapon_ids: Array = []
var _over := false
var _dawn_ending := false
var _ally_goodbyes := 0
var _ally_timer := 0.0
var _bots := {} # on the host: peer id -> BotPlayer
# Positions, poses and the clock go out unreliable and unordered: a late one is worth nothing, and
# Epic would turn "unreliable ordered" into reliable, queueing a slow phone further and further behind.
# Each stream carries a 16-bit count so a packet older than one already used is ignored.
var _out_seq := {} # stream -> last count sent
var _in_seq := {} # [stream, sender] -> newest count used


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SOUNDS.size():
		_sound_ids[SOUNDS[i]] = i
	for i in ANIMS.size():
		_anim_ids[ANIMS[i]] = i
	_weapon_ids = WeaponDefs.ALL.keys()
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	set_physics_process(false)
	set_process(false)


func active() -> bool:
	return role != Role.OFFLINE


## Development APKs use their own compatibility namespace for LAN and online rooms.
func protocol_version() -> int:
	return PROTOCOL + (100000 if Game.is_dev_build() else 0)


func is_host() -> bool:
	return role == Role.HOST


func is_client() -> bool:
	return role == Role.CLIENT


func my_id() -> int:
	return multiplayer.get_unique_id() if active() else 1


func pvp() -> bool:
	return active() and (rules == Rules.FFA or sided())


## Two sides, and nobody on one's own can be hurt: Teams, and the Puppeteer against the rest.
func sided() -> bool:
	return rules == Rules.TEAMS or rules == Rules.PUPPETS


## The Puppeteer against the rest. What strikes or hunts by itself takes them for one more enemy; between players it
## does not, or nobody would have to aim.
func puppets() -> bool:
	return active() and rules == Rules.PUPPETS


## All vs All: three lives, and the fog.
func fog_rules() -> bool:
	return active() and rules == Rules.FFA


func lives_of(peer: int) -> int:
	return int(roster.get(peer, {}).get("lives", 0))


## This player has used up all their lives, and only watches now.
func is_out() -> bool:
	return fog_rules() and lives_of(my_id()) <= 0


func is_bot(peer: int) -> bool:
	return peer >= BOT_BASE


func humans() -> int:
	var n := 0
	for p: int in roster:
		if not is_bot(p):
			n += 1
	return n


func bot_count() -> int:
	return roster.size() - humans()


## All vs All and Teams need someone to fight. Bots count.
func can_start() -> bool:
	if rules == Rules.FFA or rules == Rules.PUPPETS:
		return roster.size() >= 2
	if rules == Rules.TEAMS:
		var teams := {}
		for p: int in roster:
			teams[int(roster[p]["team"])] = true
		return teams.size() >= 2
	return true


## Whether two players are on opposite sides, whoever's phone is asking.
func bots_foes(a: int, b: int) -> bool:
	if a == b or not pvp():
		return false
	if sided():
		return roster.has(a) and roster.has(b) and roster[a]["team"] != roster[b]["team"]
	return true


func set_bots(count: int) -> void:
	if not is_host():
		return
	count = clampi(count, 0, MAX_PLAYERS - humans())
	var mine: Array = roster.keys().filter(is_bot)
	mine.sort()
	while mine.size() > count:
		roster.erase(mine.pop_back())
	var i := 0
	while mine.size() < count:
		var id := BOT_BASE + i
		i += 1
		if roster.has(id):
			continue
		mine.append(id)
		var offered: Array = ClassDefs.ALL.keys().filter(func(c: String) -> bool: return not ClassDefs.ALL[c].get("no_bots", false) and not ClassDefs.disabled(c) and (not ClassDefs.ALL[c].get("hidden", false) or ClassDefs.ALL[c].has("earned")))
		# Each bot something different, as long as there are enough to go round.
		for other: int in mine:
			if roster.has(other):
				offered.erase(roster[other]["class"])
		var name_for_bot: String = BOT_NAMES[i % BOT_NAMES.size()]
		roster[id] = {"name": "%s (bot)" % name_for_bot, "class": offered[randi() % offered.size()], "team": 0, "score": 0, "deaths": 0, "lives": LIVES}
	_share_lobby()


## Bots take whichever side leaves the teams even. People choose for themselves.
func _balance_bots() -> void:
	var count := [0, 0]
	for p: int in roster:
		if not is_bot(p):
			count[int(roster[p]["team"])] += 1
	var mine: Array = roster.keys().filter(is_bot)
	mine.sort()
	for p: int in mine:
		var team := 0 if count[0] <= count[1] else 1
		roster[p]["team"] = team
		count[team] += 1


func _share_lobby() -> void:
	_room_dirty = true
	_balance_bots()
	_lobby.rpc(roster, rules, difficulty, night_map, fort_map, conquest_map)
	lobby_changed.emit()


func game_mode() -> int:
	return Game.Mode.FORT if rules == Rules.FORT else Game.Mode.NIGHT


func avatar(peer: int) -> Avatar:
	return _avatars.get(peer)


func is_foe(peer: int) -> bool:
	if not pvp() or spectating:
		return false
	if sided():
		# Someone who has just left can still have a message on its way.
		if not roster.has(peer) or not roster.has(my_id()):
			return false
		return roster[peer]["team"] != roster[my_id()]["team"]
	return peer != my_id()


# --- Connecting --------------------------------------------------------------

func host_game() -> Error:
	leave()
	way = Way.LOCAL
	PhoneNet.use_default()
	PhoneNet.hold_wifi()
	var e := ENetMultiplayerPeer.new()
	var err := e.create_server(PORT, MAX_PLAYERS - 1 + MAX_SPECTATORS)
	if err != OK:
		# Right after moving from Wi-Fi to mobile data, the phone can still be tied to the old network.
		PhoneNet.use_active()
		e = ENetMultiplayerPeer.new()
		err = e.create_server(PORT, MAX_PLAYERS - 1 + MAX_SPECTATORS)
	if err != OK:
		PhoneNet.use_default()
		return err
	multiplayer.multiplayer_peer = e
	role = Role.HOST
	rules = Rules.COOP
	difficulty = Game.difficulty
	_over = false
	roster = {1: _my_entry(0)}
	_start_beacon()
	set_process(true)
	lobby_changed.emit()
	return OK


func join_game(address: String) -> Error:
	leave()
	way = Way.LOCAL
	# A game nearby needs the Wi-Fi even if it has no internet.
	PhoneNet.use_wifi()
	PhoneNet.hold_wifi()
	var e := ENetMultiplayerPeer.new()
	var err := e.create_client(address, PORT)
	if err != OK:
		return err
	e.get_peer(1).set_timeout(TIMEOUT_FACTOR, TIMEOUT_MIN, TIMEOUT_MAX)
	multiplayer.multiplayer_peer = e
	role = Role.CLIENT
	_over = false
	set_process(true)
	return OK


## Watching a match on the Wi-Fi: the same way in as a player, then asks to watch instead of to play.
func watch_game(address: String) -> Error:
	var err := join_game(address)
	if err == OK:
		spectating = true
	return err


## Watching an online match, found in the list or by its code.
func watch_online(code: String) -> String:
	var problem := await join_online(code)
	if problem == "":
		spectating = true
	return problem


## Online. These return why it failed, or "" if all is well. A listed game shows in everyone's list
## of public games; one that is not can only be joined with its code.
func host_online(listed := true) -> String:
	leave()
	var e := _online_node()
	if not await e.sign_in():
		return e.last_error
	room_listed = listed
	var code := await e.open_room(listed)
	if code == "":
		# Not fatal: the host's own ID works as a (long) code, because only the room lookup needs a room.
		room_problem = e.last_error
		code = e.own_id()
	var peer := e.make_peer()
	if peer == null:
		e.close_room()
		return e.last_error
	way = Way.ONLINE
	multiplayer.multiplayer_peer = peer
	role = Role.HOST
	rules = Rules.COOP
	difficulty = Game.difficulty
	_over = false
	roster = {1: _my_entry(0)}
	room_code = code
	_room_dirty = true
	set_process(true)
	lobby_changed.emit()
	return ""


## Public or private, from the room. The list hears about it a moment later.
func set_listed(listed: bool) -> void:
	if not is_host() or way != Way.ONLINE:
		return
	room_listed = listed
	_room_dirty = true
	lobby_changed.emit()


## Looks up the public games online. The list arrives through public_rooms_changed.
func look_for_rooms() -> void:
	if looking_up:
		return
	looking_up = true
	lookup_problem = ""
	var e := _online_node()
	if not await e.sign_in():
		lookup_problem = e.last_error
	else:
		public_rooms = await e.list_rooms()
		lookup_problem = e.last_error
	looking_up = false
	public_rooms_changed.emit()


## Tells the list what this room is like now, at most every couple of seconds.
func _tick_room(delta: float) -> void:
	_room_wait -= delta
	if not _room_dirty or _room_wait > 0.0 or online == null or not is_host() or way != Way.ONLINE:
		return
	_room_dirty = false
	_room_wait = 2.0
	if not await online.update_room(EpicNet.room_card(room_listed, not in_game)):
		_room_dirty = true


func join_online(code: String) -> String:
	leave()
	var e := _online_node()
	if not await e.sign_in():
		return e.last_error
	var host_user := await e.find_room(code)
	if host_user == "":
		return e.last_error
	var peer := e.make_peer(host_user)
	if peer == null:
		return e.last_error
	way = Way.ONLINE
	multiplayer.multiplayer_peer = peer
	role = Role.CLIENT
	_over = false
	_connect_wait = CONNECT_WAIT
	set_process(true)
	return ""


func _online_node() -> EpicNet:
	if online == null:
		online = EpicNet.new()
		add_child(online)
	return online


func leave(reason := "") -> void:
	_out_seq.clear()
	_in_seq.clear()
	var was_active := active()
	if online:
		online.close_room()
	room_code = ""
	room_problem = ""
	_connect_wait = 0.0
	PhoneNet.use_default()
	PhoneNet.release_wifi()
	stop_search_keep_rooms()
	if _beacon:
		_beacon.close()
		_beacon = null
	if _answer:
		_answer.close()
		_answer = null
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = Role.OFFLINE
	in_game = false
	world = null
	started_loading = false
	roster.clear()
	_loaded.clear()
	_avatars.clear()
	_bots.clear()
	_stop_watching()
	spectate_cam = null
	_respawn_left = -1.0
	_command_ready.clear()
	_paladin_ready.clear()
	_over = false
	spectating = false
	spectators.clear()
	set_physics_process(false)
	set_process(_listener != null)
	if was_active and reason != "":
		left.emit(reason)


func _my_entry(team: int) -> Dictionary:
	return {"name": Game.player_name, "class": Game.player_class, "team": team, "score": 0, "deaths": 0, "lives": LIVES, "maps": Game.map_upgrades_on()}


func _on_connected() -> void:
	_connect_wait = 0.0
	if spectating:
		_hello_spectator.rpc_id(1, protocol_version(), Game.player_name)
		return
	_hello.rpc_id(1, protocol_version(), Game.player_name, Game.player_class, Game.map_upgrades_on())


func _on_failed() -> void:
	if way == Way.LOCAL:
		leave("Could not reach that game. Are you both on the same Wi-Fi?\nIf this phone has mobile data on, try turning it off.")
	else:
		leave("Could not reach that game. Check that the host is still in the lobby, and try again.")


func _on_server_gone() -> void:
	if way == Way.LOCAL:
		leave("Lost touch with the host.\nThey may have left. If this keeps happening, turn off this phone's mobile data.")
	else:
		leave("Lost touch with the host. They may have left.")


func _on_peer_connected(id: int) -> void:
	if is_host() and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id).set_timeout(TIMEOUT_FACTOR, TIMEOUT_MIN, TIMEOUT_MAX)


func _on_peer_disconnected(id: int) -> void:
	if not is_host():
		_remove_peer(id)
		return
	if spectators.has(id):
		spectators.erase(id)
		_room_dirty = true
		lobby_changed.emit()
		return
	roster.erase(id)
	_loaded.erase(id)
	_remove_peer(id)
	if in_game:
		_lobby.rpc(roster, rules, difficulty, night_map, fort_map, conquest_map)
		lobby_changed.emit()
	else:
		_share_lobby()
	if in_game:
		_check_loaded()
		_check_everyone_down()
		_check_last_standing.call_deferred()


func _remove_peer(id: int) -> void:
	roster.erase(id)
	if _avatars.has(id):
		var a: Avatar = _avatars[id]
		_avatars.erase(id)
		if world:
			world.players.erase(a)
		a.queue_free()
	lobby_changed.emit()


@rpc("any_peer", "reliable")
func _hello(protocol: int, player_name: String, cls: String, maps: Array = []) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if protocol != protocol_version():
		_refused.rpc_id(id, "That phone has a different version of the game.")
		return
	if not ClassDefs.ALL.has(cls) or roster.has(id):
		return
	# A real person takes a bot's place.
	if not in_game and roster.size() >= MAX_PLAYERS and bot_count() > 0:
		set_bots(bot_count() - 1)
	if in_game or roster.size() >= MAX_PLAYERS:
		_refused.rpc_id(id, "That game has already started." if in_game else "That game is full.")
		return
	if not class_slot_available(cls, id):
		cls = "infantry"
	var team := _smaller_team()
	# Only Map Upgrades that exist, and each once.
	var known: Array[String] = []
	for m: Variant in maps:
		if m is String and ShopDefs.ITEMS.has(m) and ShopDefs.ITEMS[m]["section"] == "maps" and not known.has(m):
			known.append(m)
	roster[id] = {"name": player_name.substr(0, 16), "class": cls, "team": team, "score": 0, "deaths": 0, "lives": LIVES, "maps": known}
	_share_lobby()


## Someone asks to watch the match under way.
@rpc("any_peer", "reliable")
func _hello_spectator(protocol: int, watcher_name: String) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	if protocol != protocol_version():
		_refused.rpc_id(id, "That phone has a different version of the game.")
		return
	if not in_game or _over or started_loading:
		_refused.rpc_id(id, "That match is not being played right now. Try again in a moment.")
		return
	if not allow_spectators:
		_refused.rpc_id(id, "That host is not taking spectators.")
		return
	if spectators.size() >= MAX_SPECTATORS or roster.has(id) or spectators.has(id):
		_refused.rpc_id(id, "%d people are already watching that match." % MAX_SPECTATORS)
		return
	spectators[id] = {"name": watcher_name.substr(0, 16)}
	_room_dirty = true
	lobby_changed.emit()
	_spectate_begin.rpc_id(id, rules, Game.difficulty, roster, weather, fog_centre, night_map, fort_map, conquest_map)


## The host lets this phone watch: it builds the match's world as a player would, with nobody in it of
## its own.
@rpc("authority", "reliable")
func _spectate_begin(new_rules: int, new_difficulty: int, new_roster: Dictionary, tonight: int, fog_at: Vector2, new_map: String, new_fort_map: String, new_land: String) -> void:
	spectating = true
	rules = new_rules
	roster = new_roster
	weather = tonight
	fog_centre = fog_at
	night_map = new_map
	fort_map = new_fort_map if Game.FORT_MAPS.has(new_fort_map) else "fort"
	conquest_map = new_land if Game.CONQUEST_MAPS.has(new_land) else "astravale"
	Game.difficulty = new_difficulty
	last_winner = 0
	_started_with = roster.size()
	in_game = true
	started_loading = true
	_loaded.clear()
	_over = false
	game_started.emit()


## A spectator's world is built: what is already happening, then the match.
@rpc("any_peer", "reliable")
func _spectator_loaded() -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not spectators.has(id) or world == null or not is_instance_valid(world):
		return
	for z: Zombie in world.zombies:
		if not z.active or not z.is_alive() or z.net_id < 0:
			continue
		_z_spawn.rpc_id(id, z.net_id, z.type_id, z.position, z.hero_minute)
		if z.weapon_id != "" or z.def.has("weapons"):
			_z_weapon.rpc_id(id, z.net_id, z.weapon_id)
		if z.element != "":
			_z_element.rpc_id(id, z.net_id, z.element)
		if z.carrier and z.carrier.net_id >= 0:
			_z_mount.rpc_id(id, z.net_id, z.carrier.net_id, z.seat)
		if not z.dormant:
			_z_woke.rpc_id(id, z.net_id)
	for item: Pickup in world.pickups:
		if is_instance_valid(item) and item.net_id > 0:
			_item_spawn.rpc_id(id, item.net_id, item.kind, item.item_id, item.bonus_arrows, item.global_position)
	if world.fort:
		_fort_state.rpc_id(id, world.fort._state())
	if world.portals:
		_portals.rpc_id(id, world.portals.state_bits())
	_spectate_now.rpc_id(id, world.director.elapsed, world.director._mist_boss_spawned, world.director._mist_boss_defeated)
	if world.tide and world.tide.surge_from >= 0.0:
		_tide_surge.rpc_id(id, world.tide.surge_from, world.tide.surge_until)
	_go.rpc_id(id)


@rpc("authority", "reliable")
func _spectate_now(elapsed: float, boss_spawned: bool, boss_defeated: bool) -> void:
	if world and is_instance_valid(world):
		world.director.elapsed = elapsed
		world.director._mist_boss_spawned = boss_spawned
		world.director._mist_boss_defeated = boss_defeated


## The host's switch: whether the match can be watched.
func set_allow_spectators(on: bool) -> void:
	if not is_host():
		return
	allow_spectators = on
	if in_game:
		multiplayer.multiplayer_peer.refuse_new_connections = not on
	_room_dirty = true
	lobby_changed.emit()


## Whether this phone's match can be watched now (the host's answer).
func watchable_here() -> bool:
	return is_host() and in_game and allow_spectators and spectators.size() < MAX_SPECTATORS


func _smaller_team() -> int:
	var count := [0, 0]
	for p: int in roster:
		if not is_bot(p):
			count[int(roster[p]["team"])] += 1
	return 0 if count[0] <= count[1] else 1


@rpc("authority", "reliable")
func _refused(reason: String) -> void:
	leave(reason)


@rpc("authority", "reliable")
func _lobby(new_roster: Dictionary, new_rules: int, new_difficulty: int, new_map: String, new_fort_map: String, new_land: String) -> void:
	night_map = new_map
	fort_map = new_fort_map if Game.FORT_MAPS.has(new_fort_map) else "fort"
	conquest_map = new_land if Game.CONQUEST_MAPS.has(new_land) else "astravale"
	roster = new_roster
	if roster.has(my_id()):
		Game.player_class = str(roster[my_id()]["class"])
	rules = new_rules
	difficulty = new_difficulty
	lobby_changed.emit()


## Lobby choices: anyone can change their own class and team, only the host the rules.
func set_my_class(cls: String) -> void:
	if in_game or not ClassDefs.ALL.has(cls) or not class_slot_available(cls, my_id()):
		return
	Game.player_class = cls
	if is_host():
		roster[1]["class"] = cls
		_share_lobby()
	elif active():
		_choice.rpc_id(1, cls, -1)


func switch_team() -> void:
	if in_game or not roster.has(my_id()):
		return
	var team := 1 - int(roster[my_id()]["team"])
	if is_host():
		roster[1]["team"] = team
		_share_lobby()
	elif active():
		_choice.rpc_id(1, "", team)


func set_difficulty(d: int) -> void:
	if is_host() and not in_game and d >= 0 and d <= 2:
		difficulty = d
		Game.difficulty = d
		_share_lobby()


func set_rules(r: int) -> void:
	if is_host() and not in_game and r >= Rules.COOP and r <= Rules.PUPPETS:
		rules = r
		_share_lobby()


@rpc("any_peer", "reliable")
func _choice(cls: String, team: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or in_game or not roster.has(id):
		return
	if cls != "" and ClassDefs.ALL.has(cls) and class_slot_available(cls, id):
		roster[id]["class"] = cls
	if team == 0 or team == 1:
		roster[id]["team"] = team
	_share_lobby()


## This phone's addresses on a local network. Listing them can be slow on a phone, so the answer is
## kept for a few seconds.
func local_addresses() -> PackedStringArray:
	var now := Time.get_ticks_msec()
	if now - _addresses_at < 5000 and _addresses_at > 0:
		return _addresses
	_addresses_at = now
	_addresses = _list_addresses()
	return _addresses


func _list_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for a: String in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or (a.begins_with("172.") and a.get_slice(".", 1).to_int() >= 16 and a.get_slice(".", 1).to_int() < 32):
			out.append(a)
	return out


# --- Finding games on the Wi-Fi ----------------------------------------------

func _start_beacon() -> void:
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_beacon_timer = 0.0
	# Hotspots and some routers drop broadcasts, so a joining phone can also ask around directly.
	_answer = PacketPeerUDP.new()
	var answer_error := _answer.bind(ASK_PORT)
	if answer_error != OK:
		push_warning("Could not bind LAN discovery responder: %s" % error_string(answer_error))
		_answer = null


func _beacon_text() -> PackedByteArray:
	# "live": a match under way, which can be watched while "a" (spectators allowed) and "w" (how
	# many watch) leave room.
	return JSON.stringify({"g": "botti-last-stand", "v": protocol_version(), "n": Game.player_name, "p": roster.size(), "r": rules,
		"live": 1 if in_game else 0, "a": 1 if allow_spectators else 0, "w": spectators.size(), "m": listed_map()}).to_utf8_buffer()


func _answer_questions() -> void:
	while _answer and _answer.get_available_packet_count() > 0:
		var data := _answer.get_packet()
		if data.get_string_from_utf8() == "botti-last-stand?":
			_answer.set_dest_address(_answer.get_packet_ip(), DISCOVERY_PORT)
			_answer.put_packet(_beacon_text())


## Every address on this phone's own network gets one small question.
func _ask_around() -> void:
	var question := "botti-last-stand?".to_utf8_buffer()
	var targets := PackedStringArray(["127.0.0.1", "255.255.255.255"])
	for a in local_addresses():
		var base := "%s.%s.%s." % [a.get_slice(".", 0), a.get_slice(".", 1), a.get_slice(".", 2)]
		for i in range(1, 255):
			var other := base + str(i)
			if other != a:
				targets.append(other)
	for t in targets:
		_listener.set_dest_address(t, ASK_PORT)
		_listener.put_packet(question)


func _send_beacon() -> void:
	var text := _beacon_text()
	var targets := PackedStringArray(["255.255.255.255", "127.0.0.1"])
	for a in local_addresses():
		targets.append("%s.%s.%s.255" % [a.get_slice(".", 0), a.get_slice(".", 1), a.get_slice(".", 2)])
	for t in targets:
		_beacon.set_dest_address(t, DISCOVERY_PORT)
		_beacon.put_packet(text)


## Looking for games on the Wi-Fi. Each screen that looks starts it and stops it; the search stops
## only when no screen wants it any more, so going from one Play Together tab to the next (the new
## screen starts before the old one has gone) keeps it going.
func start_search() -> void:
	_searchers += 1
	if _listener:
		return
	PhoneNet.use_wifi()
	_listener = PacketPeerUDP.new()
	_listener.set_broadcast_enabled(true) # on Android this also lets broadcasts in
	var listen_error := _listener.bind(DISCOVERY_PORT)
	if listen_error != OK:
		push_warning("Could not bind LAN discovery listener: %s" % error_string(listen_error))
		_listener = null
		return
	rooms.clear()
	_ask_timer = 0.0
	set_process(true)


func stop_search() -> void:
	_searchers = maxi(0, _searchers - 1)
	if _searchers > 0:
		return
	stop_search_keep_rooms()
	rooms.clear()
	if not active():
		PhoneNet.use_default()
		set_process(false)


## Stops a search this caller started, keeping the games it found in the list (the menu's look).
func stop_search_keep_rooms_counted() -> void:
	_searchers = maxi(0, _searchers - 1)
	if _searchers > 0:
		return
	stop_search_keep_rooms()
	if not active():
		PhoneNet.use_default()
		set_process(false)


func stop_search_keep_rooms() -> void:
	if _listener:
		_listener.close()
		_listener = null


func _read_beacons(delta: float) -> void:
	var changed := false
	while _listener and _listener.get_available_packet_count() > 0:
		var data := _listener.get_packet()
		var from := _listener.get_packet_ip()
		var parsed: Variant = JSON.parse_string(data.get_string_from_utf8())
		if not parsed is Dictionary or (parsed as Dictionary).get("g", "") != "botti-last-stand":
			continue
		var d: Dictionary = parsed
		if not rooms.has(from):
			changed = true
		var live := int(d.get("live", 0)) == 1
		rooms[from] = {"name": str(d.get("n", "?")), "players": int(d.get("p", 1)), "rules": int(d.get("r", 0)), "version_ok": int(d.get("v", 0)) == protocol_version(), "seen": 0.0,
			"live": live, "watchable": live and int(d.get("a", 0)) == 1 and int(d.get("w", 0)) < MAX_SPECTATORS, "watchers": int(d.get("w", 0)), "map": str(d.get("m", ""))}
	for a: String in rooms.keys():
		rooms[a]["seen"] = float(rooms[a]["seen"]) + delta
		if float(rooms[a]["seen"]) > 4.0:
			rooms.erase(a)
			changed = true
	if changed:
		rooms_changed.emit()


func _process(delta: float) -> void:
	if _connect_wait > 0.0:
		_connect_wait -= delta
		if _connect_wait <= 0.0:
			_on_failed()
			return
	_read_beacons(delta)
	if _listener:
		_ask_timer -= delta
		if _ask_timer <= 0.0:
			_ask_timer = ASK_EVERY
			_ask_around()
	if is_host() and _beacon and (not in_game or allow_spectators):
		_answer_questions()
		_beacon_timer -= delta
		if _beacon_timer <= 0.0 and use_beacons:
			_beacon_timer = BEACON_EVERY
			_send_beacon()
	if in_game and world and is_instance_valid(world) and not spectating:
		_tick_respawn(delta)
	_tick_room(delta)


# --- Starting a game ---------------------------------------------------------

func start_match() -> void:
	if not is_host() or not can_start():
		return
	# Spectators may still come in once it has begun, if the host lets them; players never.
	multiplayer.multiplayer_peer.refuse_new_connections = not allow_spectators
	if roster.has(1):
		roster[1]["maps"] = Game.map_upgrades_on() # what the host has now, not when it opened the lobby
	if not allow_spectators:
		if _beacon:
			_beacon.close()
			_beacon = null
		if _answer:
			_answer.close()
			_answer = null
	if map_random and rules not in [Rules.CONQUEST, Rules.PUPPETS]:
		# Where tonight is, told to everyone before it begins (the same reliable channel, in order).
		if rules == Rules.FORT:
			fort_map = Game.roll_map(playable_maps(), fort_map)
		else:
			night_map = Game.roll_map(playable_maps(), night_map)
		_share_lobby()
	var tonight := Weather.roll(Game.current_map())
	var fog_at := Vector2(randf_range(-22.0, 22.0), randf_range(-22.0, 22.0))
	# Off the list of games waiting for players.
	_room_dirty = true
	for p: int in roster:
		roster[p]["lives"] = LIVES
		if rules == Rules.PUPPETS:
			roster[p]["team"] = 0 # friends all, until the light stops on one (PuppetNight)
	_begin.rpc(rules, Game.difficulty, roster, tonight, fog_at)
	_begin(rules, Game.difficulty, roster, tonight, fog_at)


## Everyone uses the host's numbers of zombies, because each zombie has the same id on every phone.
@rpc("authority", "reliable")
func _begin(new_rules: int, difficulty: int, new_roster: Dictionary, tonight: int, fog_at: Vector2) -> void:
	rules = new_rules
	roster = new_roster
	if roster.has(my_id()):
		Game.player_class = str(roster[my_id()]["class"])
	weather = tonight
	fog_centre = fog_at
	last_winner = 0
	_started_with = roster.size()
	Game.difficulty = difficulty
	Game.player_class = str(roster[my_id()]["class"])
	in_game = true
	started_loading = true
	_loaded.clear()
	_over = false
	game_started.emit()


func attach(w: World) -> void:
	_command_ready.clear()
	_paladin_ready.clear()
	world = w
	for peer: int in roster:
		if peer != my_id():
			var a := Avatar.new(w, peer, roster[peer])
			w.add_child(a)
			a.teleport(w.player_start(int(peer)))
			_avatars[peer] = a
			w.players.append(a)
			if is_host() and is_bot(peer):
				var bot := BotPlayer.new(w, a, roster[peer])
				w.add_child(bot)
				_bots[peer] = bot
	w.player.global_position = w.player_start(my_id())


## Called once the phone has built the map and loaded its shaders.
func report_loaded() -> void:
	if spectating:
		_spectator_loaded.rpc_id(1)
		return
	if is_host():
		_loaded[1] = true
		_check_loaded()
	else:
		_peer_loaded.rpc_id(1)


@rpc("any_peer", "reliable")
func _peer_loaded() -> void:
	_loaded[multiplayer.get_remote_sender_id()] = true
	_check_loaded()


func _check_loaded() -> void:
	if not is_host() or not in_game or not started_loading:
		return
	for p: int in roster:
		if not _loaded.has(p) and not is_bot(p):
			return
	started_loading = false
	_go.rpc()
	_go()
	world.director.begin(true)


@rpc("authority", "reliable")
func _go() -> void:
	started_loading = false
	_in_seq.clear() # a new night: whatever was counted before belongs to the last one
	set_physics_process(true)
	all_ready.emit()


# --- Every tick --------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if world == null or not is_instance_valid(world) or world.player == null or spectating:
		return
	_pose_timer -= delta
	if _pose_timer <= 0.0:
		_pose_timer = POSE_EVERY
		_send_pose()
	_ally_timer -= delta
	if _ally_timer <= 0.0:
		_ally_timer = 0.12
		_send_allies()
	if is_host():
		_snap_timer -= delta
		if _snap_timer <= 0.0:
			_snap_timer = SNAPSHOT_EVERY
			_send_snapshot()
		_clock_timer -= delta
		if _clock_timer <= 0.0:
			_clock_timer = 1.0
			_clock.rpc(next_seq("clock"), world.director.elapsed)
			_check_everyone_down()


## Summons belong to the phone that called them. The others see them, and the host's enemies fight them.
func _send_allies() -> void:
	var mine: Array[Ally] = []
	for a in world.allies:
		if a.remote_owner == 0 and not a.dead:
			mine.append(a)
	# Packets can get lost, so the word that a summon is gone goes out more than once.
	if mine.is_empty():
		if _ally_goodbyes <= 0:
			return
		_ally_goodbyes -= 1
	else:
		_ally_goodbyes = 5
	var b := PackedByteArray()
	b.resize(mine.size() * 9 + 1)
	var at := 0
	for a in mine:
		b.encode_u8(at, a.net_index)
		# Kind (up to 31), what a Mist Ranger holds (Ally.HANDS), and whether it is striking.
		b.encode_u8(at + 1, Ally.KINDS.find(a.kind) | (maxi(0, Ally.HANDS.find(a.hand)) << 5) | (128 if a._attack_left > 0.0 else 0))
		b.encode_s16(at + 2, int(a.position.x * 100.0))
		b.encode_s16(at + 4, int(a.position.y * 100.0))
		b.encode_s16(at + 6, int(a.position.z * 100.0))
		b.encode_u8(at + 8, int(wrapf(a.rotation.y, 0.0, TAU) / TAU * 255.0))
		at += 9
	_allies_pose.rpc(next_seq("allies"), b)


@rpc("any_peer", "unreliable", "call_remote", 4)
func _allies_pose(seq: int, b: PackedByteArray) -> void:
	if world and is_instance_valid(world) and fresh(["allies", multiplayer.get_remote_sender_id()], seq):
		world.net_remote_allies(multiplayer.get_remote_sender_id(), b)


func ally_hurt(owner_peer: int, index: int, amount: float) -> void:
	_ally_hurt.rpc_id(owner_peer, index, amount)


@rpc("any_peer", "reliable")
func _ally_hurt(index: int, amount: float) -> void:
	if world and is_instance_valid(world):
		for a in world.allies:
			if a.remote_owner == 0 and a.net_index == index:
				a.hurt(amount, a.global_position)
				return


## Things other players should see, but that only one phone works out.
## Sparks are many and a lost one doesn't matter; a sentry or a burning patch is placed once and
## lasts, so those go reliably and every phone gets them.
func world_fx(kind: int, a: Vector3, b := Vector3.ZERO, by := 0) -> void:
	if kind == Fx.SPARK:
		_world_fx.rpc(kind, a, b, by if by != 0 else my_id())
	else:
		_world_fx_sure.rpc(kind, a, b, by if by != 0 else my_id())


@rpc("any_peer", "reliable", "call_remote")
func _world_fx_sure(kind: int, a: Vector3, b: Vector3, by: int) -> void:
	_world_fx(kind, a, b, by)


@rpc("any_peer", "unreliable", "call_remote")
func _world_fx(kind: int, a: Vector3, b: Vector3, by: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	match kind:
		Fx.HARRIED: HarriedMarks.show_on(world.zombie_by_id(int(b.y)), int(b.x))
		Fx.QUARRY_MARK: QuarryMark.show_on(world.zombie_by_id(int(b.y)), clampf(b.x, 0.0, 30.0))
		Fx.FIRE_PATCH: world.drop_poison(a, true, b.x, b.y, true, by)
		Fx.POISON_PATCH: world.drop_poison(a, false, b.x, b.y, true, by)
		Fx.SPARK: world.fx_spark(a, b)
		Fx.SENTRY: world.place_sentry(null, a, b.x)
		Fx.MIST_PATCH: world.drop_mist_patch(a, b.x, true)
		Fx.FLARE:
			var attached := world.zombie_by_id(int(b.x) - 1) if b.x > 0.0 and is_finite(b.x) else null
			world.flare(a, null, true, attached)
		Fx.HARPOON_LIE: world.lay_harpoon(by, a, b, true)
		Fx.HARPOON_GONE: world.take_harpoon(by)
		Fx.QUAKE: world.anchor_quake_fx(a, b.x)
		Fx.CENSER: world.censer_fx(a, clampf(b.x, 0.5, 8.0))
		Fx.CHANGE_FIELD: world.change_field_fx(a, clampf(b.x, 0.5, 10.0), clampf(b.y, 0.1, 3.0))
		Fx.BEES:
			if a.distance_to(b) < 40.0:
				world.bee_swarm_fx(a, b)


func mastery_barrage(at: Vector3, sites: PackedVector3Array, style: int, radius: float, startup: float) -> void:
	_mastery_barrage.rpc(at, sites, style, radius, startup)


@rpc("any_peer", "reliable", "call_remote")
func _mastery_barrage(at: Vector3, sites: PackedVector3Array, style: int, radius: float, startup: float) -> void:
	if not is_instance_valid(world) or not at.is_finite() or sites.is_empty() or sites.size() > MasteryBarrage.MAX_POINTS:
		return
	if style < 0 or style >= MasteryBarrage.STYLES.size() or not is_finite(radius) or not is_finite(startup):
		return
	for site: Vector3 in sites:
		if not site.is_finite() or site.distance_squared_to(at) > 400.0:
			return
	if world.player and world.player.global_position.distance_to(at) <= MasteryBarrage.MAX_VIEW_DISTANCE:
		MasteryBarrage.play(world, at, sites, style, clampf(radius, 1.5, 3.0), clampf(startup, 0.0, 5.0))


func set_night_map(id: String) -> void:
	if is_host() and not in_game and Game.MAPS.has(id):
		night_map = id
		map_random = false
		_share_lobby()


## A random place, for the night or the siege, whatever the game: rolled as the match starts.
func set_map_random() -> void:
	if is_host() and not in_game:
		map_random = true
		_share_lobby()


## The place a room's listing names: "random" while it waits on a random place, else where it plays.
func listed_map() -> String:
	if map_random and not in_game and rules not in [Rules.CONQUEST, Rules.PUPPETS]:
		return "random"
	if rules == Rules.PUPPETS:
		return str(Game.PUPPET_MAPS.keys()[0])
	return fort_map if rules == Rules.FORT else conquest_map if rules == Rules.CONQUEST else night_map


## The places this room's game can be played on.
func playable_maps() -> Array:
	if rules == Rules.FORT:
		return Game.FORT_MAPS.keys()
	if rules == Rules.CONQUEST:
		return Game.CONQUEST_MAPS.keys()
	if rules == Rules.PUPPETS:
		return Game.PUPPET_MAPS.keys()
	return Game.VERSUS_MAPS.duplicate() if rules == Rules.FFA or rules == Rules.TEAMS else Game.MAPS.keys()


func set_fort_map(id: String) -> void:
	if is_host() and not in_game and Game.FORT_MAPS.has(id):
		fort_map = id
		map_random = false
		_share_lobby()


func set_conquest_map(id: String) -> void:
	if is_host() and not in_game and Game.CONQUEST_MAPS.has(id):
		conquest_map = id
		_share_lobby()


func send_portals(bits: PackedByteArray) -> void:
	_portals.rpc(bits)


@rpc("authority", "reliable", "call_remote")
func _portals(bits: PackedByteArray) -> void:
	if world and is_instance_valid(world) and world.portals:
		world.portals.apply_state(bits)


func ring_fx(at: Vector3, radius: float, col: Color) -> void:
	if active():
		_ring_fx.rpc(at, radius, col)


@rpc("any_peer", "unreliable", "call_remote")
func _ring_fx(at: Vector3, radius: float, col: Color) -> void:
	if world and is_instance_valid(world):
		world.show_ring(at, radius, col)


func cast_anim(anim_name := "") -> void:
	if active():
		_cast_anim.rpc(anim_name)


@rpc("any_peer", "unreliable", "call_remote")
func _cast_anim(anim_name: String) -> void:
	var a: Avatar = _avatars.get(multiplayer.get_remote_sender_id())
	if a and (anim_name == "" or BodyAnim.POSES.has(anim_name)):
		a.play_cast(anim_name)


func blast_fx(at: Vector3, radius: float, col: Color) -> void:
	_blast_fx.rpc(at, radius, col)


@rpc("any_peer", "unreliable", "call_remote")
func _blast_fx(at: Vector3, radius: float, col: Color) -> void:
	if world and is_instance_valid(world):
		world.fx_blast(at, radius, col)


func _send_pose() -> void:
	_pose.rpc(next_seq("pose"), pose_bytes(world.player))


@rpc("any_peer", "unreliable", "call_remote", 1)
func _pose(seq: int, b: PackedByteArray) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if not fresh(["pose", sender], seq):
		return
	var a: Avatar = _avatars.get(sender)
	if a:
		_apply_pose(a, b)


## The next count for one of this phone's streams.
func next_seq(stream: Variant) -> int:
	var n := (int(_out_seq.get(stream, -1)) + 1) & 0xFFFF
	_out_seq[stream] = n
	return n


## True when a packet is newer than the last one used from the same stream (or, with same_ok, part
## of that same one), and remembers it. Counts wrap at 65536.
func fresh(key: Array, seq: int, same_ok := false) -> bool:
	var last: int = _in_seq.get(key, -1)
	if last >= 0:
		var ahead := (seq - last) & 0xFFFF
		if ahead == 0:
			return same_ok
		if ahead >= 0x8000:
			return false
	_in_seq[key] = seq & 0xFFFF
	return true


## What every zombie looks like right now: 12 bytes each. Losing a packet does not matter.
func _send_snapshot() -> void:
	var live := world.zombies
	if live.is_empty():
		return
	var b := PackedByteArray()
	b.resize(live.size() * 12)
	var at := 0
	for z in live:
		if z.net_id < 0 or z._dying > 0.0:
			continue
		b.encode_u8(at, z.net_id)
		b.encode_s16(at + 1, clampi(int(z.position.x * 100.0), -32000, 32000))
		b.encode_s16(at + 3, clampi(int(z.position.y * 100.0), -32000, 32000))
		b.encode_s16(at + 5, clampi(int(z.position.z * 100.0), -32000, 32000))
		b.encode_u8(at + 7, int(wrapf(z.rotation.y, 0.0, TAU) / TAU * 255.0))
		var flags: int = z.state | (4 if z.dormant else 0) | (8 if z.burn_time > 0.0 else 0) | (16 if z._stun > 0.0 else 0) \
			| (32 if z._frozen > 0.0 else 0) | (64 if z.is_warning() else 0) | (128 if z._mounted else 0)
		b.encode_u8(at + 8, flags)
		b.encode_u8(at + 9, clampi(int(z.hp / maxf(z.max_hp, 1.0) * 255.0), 0, 255))
		b.encode_u8(at + 10, int(_anim_ids.get(z._current_anim, 0)) | (64 if z.poison_left > 0.0 else 0) | (128 if z.bleed_left > 0.0 else 0))
		b.encode_u8(at + 11, clampi(int(z.anim_speed() * 40.0), 0, 255))
		at += 12
	b.resize(at)
	if at == 0:
		return
	# A night with many zombies would not fit one packet: send it in parts that share one count.
	var seq := next_seq("snapshot")
	var step := SNAPSHOT_CHUNK * 12
	for from in range(0, at, step):
		_snapshot.rpc(seq, b.slice(from, mini(from + step, at)))


@rpc("authority", "unreliable", "call_remote", 2)
func _snapshot(seq: int, b: PackedByteArray) -> void:
	if world == null or not is_instance_valid(world):
		return
	if not fresh(["snapshot"], seq, true):
		return
	var at := 0
	while at + 12 <= b.size():
		var z: Zombie = world.zombie_by_id(b.decode_u8(at))
		if z and z.active:
			var anim_byte := b.decode_u8(at + 10)
			z.net_apply(Vector3(b.decode_s16(at + 1), b.decode_s16(at + 3), b.decode_s16(at + 5)) * 0.01,
				b.decode_u8(at + 7) / 255.0 * TAU, b.decode_u8(at + 8), b.decode_u8(at + 9) / 255.0,
				ANIMS[mini(anim_byte & 63, ANIMS.size() - 1)], b.decode_u8(at + 11) / 40.0)
			if anim_byte & 192 != z.shown_debuffs:
				z.shown_debuffs = anim_byte & 192
				z.show_debuffs(anim_byte & 64 != 0, anim_byte & 128 != 0)
		at += 12


@rpc("authority", "unreliable", "call_remote", 3)
func _clock(seq: int, elapsed: float) -> void:
	if world and is_instance_valid(world) and fresh(["clock"], seq):
		world.director.elapsed = elapsed


# --- Zombies: host to everyone ----------------------------------------------

func zombie_spawned(z: Zombie, id: String, at: Vector3, minute: int) -> void:
	_z_spawn.rpc(z.net_id, id, at, minute)


@rpc("authority", "reliable")
func _z_spawn(net_id: int, id: String, at: Vector3, minute: int) -> void:
	if world and is_instance_valid(world):
		world.net_spawn_zombie(net_id, id, at, minute)


func zombie_died(z: Zombie, killer: int) -> void:
	if killer > 0 and not pvp():
		for by: int in z.control_marks:
			if by != killer and float(z.control_marks[by]) >= world.now:
				credit_support(Support.ASSIST, by, killer)
	_z_died.rpc(z.net_id, killer, z.death_flags)
	if killer > 0 and roster.has(killer):
		roster[killer]["score"] = int(roster[killer]["score"]) + 1
		_score.rpc(killer, roster[killer]["score"], roster[killer]["deaths"], lives_of(killer))
	_credit(z, killer)


@rpc("authority", "reliable")
func _z_died(net_id: int, killer: int, death_flags: int) -> void:
	if world == null or not is_instance_valid(world):
		return
	var z: Zombie = world.zombie_by_id(net_id)
	if z == null or not z.active:
		return
	if z.is_boss(): world.director._mist_boss_defeated = true
	world.note_defeated(z)
	z.net_die()
	z.death_flags = death_flags
	_credit(z, killer)


## The killer gets the kill. In co-op the others learn something too.
func _credit(z: Zombie, killer: int) -> void:
	if killer < 0: return
	for p: Player in world.local_players():
		if p.dead:
			continue
		if killer == p.net_id():
			p.on_kill(z)
		elif not pvp():
			p.record_combat_xp(ClassDefs.SHARED_KILL_CREDIT, true)


func zombie_gone(z: Zombie) -> void:
	_z_gone.rpc(z.net_id)


@rpc("authority", "reliable")
func _z_gone(net_id: int) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			z.release()


func zombie_weapon(z: Zombie) -> void:
	_z_weapon.rpc(z.net_id, z.weapon_id)


@rpc("authority", "reliable")
func _z_weapon(net_id: int, weapon: String) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			z.net_weapon(weapon)


## A wyvern's element (Zombie.element), chosen on the host as it rose.
func zombie_element(z: Zombie) -> void:
	_z_element.rpc(z.net_id, z.element)


@rpc("authority", "reliable")
func _z_element(net_id: int, element: String) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active and WyvernRig.LOOKS.has(element):
			z.set_element(element)


## Caught by an Antler Charm: the vines show on every phone.
func zombie_rooted(z: Zombie, seconds: float) -> void:
	_z_rooted.rpc(z.net_id, seconds)


@rpc("authority", "reliable")
func _z_rooted(net_id: int, seconds: float) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			z.show_roots(seconds)


## A War Wyvern's rider, sat in its saddle.
func zombie_mount(rider: Zombie, wyvern: Zombie, seat: int) -> void:
	_z_mount.rpc(rider.net_id, wyvern.net_id, seat)


@rpc("authority", "reliable")
func _z_mount(rider_id: int, wyvern_id: int, seat: int) -> void:
	if world and is_instance_valid(world):
		var rider: Zombie = world.zombie_by_id(rider_id)
		var wyvern: Zombie = world.zombie_by_id(wyvern_id)
		if rider and rider.active and wyvern and wyvern.active and wyvern._visual.has_meta("rig"):
			rider.mount_on(wyvern, seat)


func zombie_woke(z: Zombie) -> void:
	_z_woke.rpc(z.net_id)


@rpc("authority", "reliable")
func _z_woke(net_id: int) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			z.net_wake()


# --- Zombies: everyone to host ----------------------------------------------

func hit_zombie(z: Zombie, amount: float, dir: Vector3, knock: float, at: Vector3, ally_strike: bool) -> void:
	_z_hit.rpc_id(1, z.net_id, amount, dir, knock, at, ally_strike)


@rpc("any_peer", "reliable")
func _z_hit(net_id: int, amount: float, dir: Vector3, knock: float, at: Vector3, ally_strike: bool) -> void:
	if not is_host() or world == null:
		return
	var z: Zombie = world.zombie_by_id(net_id)
	if z and z.is_alive():
		z.next_hitter = multiplayer.get_remote_sender_id()
		z.take_damage(amount, dir, knock, at, ally_strike)


func effect_zombie(z: Zombie, what: int, a := 0.0, b := 0.0) -> void:
	_z_effect.rpc_id(1, z.net_id, what, a, b)


@rpc("any_peer", "reliable")
func _z_effect(net_id: int, what: int, a: float, b: float) -> void:
	if not is_host() or world == null:
		return
	var z: Zombie = world.zombie_by_id(net_id)
	if z == null or not z.is_alive():
		return
	z.effect_owner = multiplayer.get_remote_sender_id()
	match what:
		Zombie.Effect.STUN: z.stun(a)
		Zombie.Effect.SLOW: z.slow(a)
		Zombie.Effect.IGNITE:
			# The host has no copy of a guest's chosen skills. Scorch is the strongest burn upgrade.
			z.ignite(a, clampf(b, 1.0, 2.0) if is_finite(b) else 1.0)
		Zombie.Effect.MARK: z.mark(a, b)
		Zombie.Effect.DOT: z.add_dot(a, b)
		Zombie.Effect.BLEED: z.add_dot(a, b, true)
		Zombie.Effect.FORGET: z.forget()
		Zombie.Effect.FREEZE: z.freeze(a)
		Zombie.Effect.TAUNT: z.taunted_by(Vector3(a, 0.0, b))
		Zombie.Effect.PULL: z.pull_to(Vector3(a, 0.0, b))
		Zombie.Effect.DISARM: z.disarm(a > 0.5)
		Zombie.Effect.FLINCH: z.flinch(a)
		Zombie.Effect.ROOT: z.root(a)
		Zombie.Effect.PIN: z.root(a, true)
		Zombie.Effect.REVEAL: z.reveal(a)
		Zombie.Effect.HAUL: z.haul_to(Vector3(a, 0.0, b))
		Zombie.Effect.DRIFT: z.drift_to(Vector3(a, 0.0, b), CrownUpgrades.HORIZON_PULL) # only Event Horizon draws them now
		Zombie.Effect.BLIND: z.blind_for(clampf(a, 0.0, 20.0))
		Zombie.Effect.UNGUARD: z.unguard()
		Zombie.Effect.BREAK: z.break_rite()
		Zombie.Effect.TOSS: z.toss_to(Vector3(a, 0.0, b))
	z.effect_owner = 0


func noise(at: Vector3, radius: float) -> void:
	_noise.rpc_id(1, at, radius)


@rpc("any_peer", "unreliable")
func _noise(at: Vector3, radius: float) -> void:
	if is_host() and world and is_instance_valid(world):
		world.make_noise(at, radius)


# --- Hurting a player --------------------------------------------------------

func hurt_peer(peer: int, amount: float, from: Vector3, attacker: Zombie) -> void:
	var zombie_id := attacker.net_id if attacker else -1
	if is_bot(peer):
		_hurt_bot(peer, amount, from, zombie_id, 0)
		return
	_hurt.rpc_id(peer, amount, from, zombie_id, 0)


## One player hitting another. The victim's own phone applies it, like any other damage. by is
## whoever struck: this phone's player, or one of the host's bots.
func hit_player(peer: int, amount: float, from: Vector3, by := 0) -> void:
	if by == 0:
		by = my_id()
	amount *= PVP_DAMAGE
	if is_bot(peer):
		_hurt_bot(peer, amount, from, -1, by)
	elif peer == my_id():
		_hurt(amount, from, -1, by)
	else:
		_hurt.rpc_id(peer, amount, from, -1, by)


# --- Bots: they live on the host, and the other phones only see their bodies ---

func _hurt_bot(peer: int, amount: float, from: Vector3, zombie_id: int, by_peer: int) -> void:
	if is_host():
		if _bots.has(peer):
			(_bots[peer] as BotPlayer).hurt_by(amount, from, zombie_id, by_peer)
	else:
		_bot_hurt.rpc_id(1, peer, amount, from, zombie_id, by_peer)


@rpc("any_peer", "reliable")
func _bot_hurt(peer: int, amount: float, from: Vector3, zombie_id: int, by_peer: int) -> void:
	_hurt_bot(peer, amount, from, zombie_id, by_peer)


func note_bot_fell(peer: int, by_peer: int) -> void:
	_note_death(peer, by_peer)


## What every phone needs to draw a player: where they are, how they look, what they hold and
## what is happening to them. The same for a person's phone and for a bot on the host.
func pose_bytes(p: Player) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(POSE_BYTES)
	# On a ship's deck (Campanara): where on the deck, in its own frame, so the rider is drawn steady on
	# every phone's ship rather than trailing behind it.
	var at := p.deck if p.aboard >= 0 else p.global_position
	b.encode_float(0, at.x)
	b.encode_float(4, at.y)
	b.encode_float(8, at.z)
	b.encode_float(12, p.yaw)
	b.encode_float(16, p.pitch)
	b.encode_float(20, p.velocity.x)
	b.encode_float(24, p.velocity.z)
	b.encode_float(28, p.sight_factor())
	var flags := (1 if p.dead else 0) | (2 if p.is_unseen() else 0) | (4 if p.is_riding() else 0) | (8 if p.ride_behind != 0 else 0) \
		| (16 if p.has_flag("rescuer") else 0) | (32 if p.passenger != 0 else 0) \
		| (64 if p.is_riding() and p.mount_kind() == "chariot" else 0) | (128 if p.has_turret() else 0)
	b[32] = flags
	b[33] = p.attack_count & 255
	b[34] = _weapon_ids.find(p.weapon_id()) + 1
	b[35] = clampi(int(p.hp / maxf(p.max_hp(), 1.0) * 255.0), 0, 255)
	b[36] = clampi(int(p.m("cover") * 100.0), 0, 90)
	b[37] = clampi(int(p.m("cover_radius")), 0, 255)
	b[38] = p.status_bits()
	b[39] = clampi(p.level, 1, 255)
	b[40] = p.skin_bits()
	# Hung from a Springbough's noose (Avatar.show_hoisted); glowing with a Glowcap's spores (Avatar.show_spores).
	b[41] = (1 if p.hoisted_left > 0.0 and not p.dead else 0) | (2 if p.spore_left > 0.0 and not p.dead else 0) \
		| ((clampi(p.aboard + 1, 0, 7)) << 2) | (32 if p.canopy else 0) # aboard ship (index + 1) and a drop-canopy (Campanara)
	return b


func _apply_pose(a: Avatar, b: PackedByteArray) -> void:
	if not valid_pose(b):
		return
	var weapon: int = b[34]
	var at := Vector3(b.decode_float(0), b.decode_float(4), b.decode_float(8))
	var ship := ((b[41] >> 2) & 7) - 1
	a.deck_ship = ship
	a.deck_local = at
	a.show_canopy(b[41] & 32 != 0)
	if ship >= 0 and world and is_instance_valid(world) and world.fleet():
		at = world.fleet().deck_point(ship, at)
	a.apply_pose(at, b.decode_float(12), b.decode_float(16),
		Vector3(b.decode_float(20), 0, b.decode_float(24)), b.decode_float(28), b[32], b[33], _weapon_ids[weapon - 1] if weapon > 0 else "", b[35] / 255.0)
	a.cover_pct = b[36] / 100.0
	a.cover_radius = float(b[37])
	a.show_statuses(b[38])
	a.level = maxi(1, b[39])
	a.set_skin(b[40])
	a.show_hoisted(b[41] & 1 != 0)
	a.show_spores(b[41] & 2 != 0)


## Validate before touching an avatar: truncated packets, unknown weapon indices and NaN/Inf
## transforms must never reach physics or the renderer. The wire format remains unchanged.
func valid_pose(b: PackedByteArray) -> bool:
	if b.size() != POSE_BYTES or b[34] > _weapon_ids.size():
		return false
	for offset in range(0, 32, 4):
		if not is_finite(b.decode_float(offset)):
			return false
	return true


func bot_pose(bot: BotPlayer) -> void:
	var b := pose_bytes(bot.pawn)
	_apply_pose(bot.body, b)
	_bot_pose.rpc(next_seq(["bot", bot.peer]), bot.peer, b)


@rpc("authority", "unreliable", "call_remote", 1)
func _bot_pose(seq: int, peer: int, b: PackedByteArray) -> void:
	if not fresh(["bot", peer], seq):
		return
	var a: Avatar = _avatars.get(peer)
	if a:
		_apply_pose(a, b)


## A bot raising its hand for an ability, on the host and on every other phone.
func bot_cast(peer: int, anim_name := "") -> void:
	var a: Avatar = _avatars.get(peer)
	if a:
		a.play_cast(anim_name)
	_bot_cast.rpc(peer, anim_name)


@rpc("authority", "unreliable", "call_remote")
func _bot_cast(peer: int, anim_name: String) -> void:
	var a: Avatar = _avatars.get(peer)
	if a and (anim_name == "" or BodyAnim.POSES.has(anim_name)):
		a.play_cast(anim_name)


func bot_players() -> Array:
	return _bots.values()


## The host's bots as players, for effects that look after everyone on this phone.
func bot_pawns() -> Array[Player]:
	var out: Array[Player] = []
	for bot: BotPlayer in _bots.values():
		if bot.pawn and is_instance_valid(bot.pawn):
			out.append(bot.pawn)
	return out


## A Thief's Steal: the robbed player or bot lets go of the weapon in hand, on whichever phone it lives.
## A Thief (by: a person, or one of the host's bots) knocks the weapon out of someone's hand.
func disarm(peer: int, by: int, stun := false) -> void:
	_disarm.rpc(peer, by, stun)
	_disarm(peer, by, stun)


@rpc("any_peer", "reliable", "call_remote")
func _disarm(peer: int, by: int, stun: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	# A phone speaks for its own person; only the host speaks for its bots.
	if sender != 0 and sender != by and not (sender == 1 and is_bot(by)):
		return
	if world == null or not is_instance_valid(world) or world.player == null or not bots_foes(by, peer):
		return
	if peer == my_id():
		BanditKit.be_robbed(world.player, stun)
	elif is_host() and _bots.has(peer) and (_bots[peer] as BotPlayer).pawn:
		BanditKit.be_robbed((_bots[peer] as BotPlayer).pawn, stun)


# --- The Harpooner -------------------------------------------------------------------------------

## Someone or something seen in a game together: a creature by its number, or a player by theirs.
func _body_of(kind: int, id: int) -> Node3D:
	if world == null or not is_instance_valid(world):
		return null
	if kind == 0:
		return world.zombie_by_id(id)
	var body: Node3D = avatar(id)
	return body if body else local_player(id)


## A Harpooner's Haul: every other phone sees the rope fly from their hand to what it caught.
func haul_rope(owner_peer: int, target: Node3D) -> void:
	if target is Zombie:
		_haul_rope.rpc(owner_peer, 0, (target as Zombie).net_id)
	elif target is Target and world:
		_haul_rope.rpc(owner_peer, 1, world.peer_of(target as Target))


@rpc("any_peer", "unreliable", "call_remote")
func _haul_rope(owner_peer: int, kind: int, id: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != owner_peer and not (sender == 1 and is_bot(owner_peer)):
		return
	var from := _body_of(1, owner_peer)
	var to := _body_of(kind, id)
	if from and to:
		HarpoonerKit.show_rope(world, from, to)


## A rival Harpooner's Haul caught a player: their own phone (or the host, for a bot) hauls them in.
func hauled(peer: int, at: Vector3, by: int) -> void:
	if peer == my_id() or (is_host() and is_bot(peer)):
		_hauled(peer, at, by)
	else:
		_hauled.rpc(peer, at, by)


@rpc("any_peer", "reliable", "call_remote")
func _hauled(peer: int, at: Vector3, by: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != by and not (sender == 1 and is_bot(by)):
		return
	if not is_finite(at.x) or not is_finite(at.z) or not bots_foes(by, peer):
		return
	var p := local_player(peer)
	if p and (peer == my_id() or (is_host() and is_bot(peer))):
		p.hauled_by_rival(at)


## A Rigger's line, so every phone has the same rope across the ground.
func rig_line(owner_peer: int, from: Vector3, to: Vector3, seconds: float, bits: int, keep: int, cradle: bool) -> void:
	_rig_line.rpc(owner_peer, from, to, seconds, bits, keep, cradle)


@rpc("any_peer", "reliable", "call_remote")
func _rig_line(owner_peer: int, from: Vector3, to: Vector3, seconds: float, bits: int, keep: int, cradle: bool) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != owner_peer and not (sender == 1 and is_bot(owner_peer)):
		return
	if world == null or not is_instance_valid(world) or not is_finite(from.x) or not is_finite(to.x) or from.distance_to(to) > HarpoonerKit.RIG_REACH + 12.0:
		return
	world.rig_line(owner_peer, from, to, clampf(seconds, 1.0, 30.0), bits, clampi(keep, 1, HarpoonerKit.RIG_LINES + 1), cradle)


# --- The Ferryman --------------------------------------------------------------------------------

func _from_owner(owner_peer: int) -> bool:
	var sender := multiplayer.get_remote_sender_id()
	return (sender == owner_peer or (sender == 1 and is_bot(owner_peer))) and world != null and is_instance_valid(world)


## A Ferryman's Crossing: every other phone sees the skiff glide.
func crossing(owner_peer: int, from: Vector3, to: Vector3) -> void:
	_crossing.rpc(owner_peer, from, to)


@rpc("any_peer", "unreliable", "call_remote")
func _crossing(owner_peer: int, from: Vector3, to: Vector3) -> void:
	if not _from_owner(owner_peer) or not is_finite(from.x) or not is_finite(to.x) or from.distance_to(to) > 30.0:
		return
	FerrySkiff.create(world, avatar(owner_peer), from, to, FerrymanKit.CROSS_TIME)


## A Boatman's skiff carries a friend: their own phone (or the host, for a bot) moves them with it.
func carried(peer: int, at: Vector3, by: int) -> void:
	if peer == my_id() or (is_host() and is_bot(peer)):
		_carried(peer, at, by)
	else:
		_carried.rpc(peer, at, by)


@rpc("any_peer", "reliable", "call_remote")
func _carried(peer: int, at: Vector3, by: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != 0 and sender != by and not (sender == 1 and is_bot(by)):
		return
	if not is_finite(at.x) or not is_finite(at.z) or bots_foes(by, peer):
		return
	var p := local_player(peer)
	if p and (peer == my_id() or (is_host() and is_bot(peer))):
		p.carried_to(at)


## A Boatman's wake of black water, on every phone.
func black_water(owner_peer: int, from: Vector3, to: Vector3, seconds: float) -> void:
	_black_water.rpc(owner_peer, from, to, seconds)


@rpc("any_peer", "reliable", "call_remote")
func _black_water(owner_peer: int, from: Vector3, to: Vector3, seconds: float) -> void:
	if not _from_owner(owner_peer) or not is_finite(from.x) or not is_finite(to.x) or from.distance_to(to) > 30.0:
		return
	world.black_water(owner_peer, from, to, clampf(seconds, 0.5, 10.0))


## A Psychopomp's soul flying out: every other phone sees it go.
func soul_bolt(owner_peer: int, target: Node3D, index: int) -> void:
	if target is Zombie:
		_soul_bolt.rpc(owner_peer, 0, (target as Zombie).net_id, index)
	elif target is Target and world:
		_soul_bolt.rpc(owner_peer, 1, world.peer_of(target as Target), index)


@rpc("any_peer", "unreliable", "call_remote")
func _soul_bolt(owner_peer: int, kind: int, id: int, index: int) -> void:
	if not _from_owner(owner_peer):
		return
	var from := _body_of(1, owner_peer)
	var to := _body_of(kind, id)
	if from and to:
		SoulBolt.create(world, from, to, clampi(index, 0, 12), false)


## How many souls circle a Psychopomp, so their avatar shows them.
func souls(owner_peer: int, count: int) -> void:
	_souls.rpc(owner_peer, count)


@rpc("any_peer", "reliable", "call_remote")
func _souls(owner_peer: int, count: int) -> void:
	if not _from_owner(owner_peer):
		return
	var a := avatar(owner_peer)
	if a:
		a.set_souls(clampi(count, 0, 12))


# --- The Magitechian ---------------------------------------------------------------------------------

## A volley of sparks, so every phone sees it fly. What it strikes is its owner's to say.
func magi_volley(owner_peer: int, from: Vector3, dirs: Array[Vector3], speed: float, reach: float, size: float, col: Color, through: bool, disc: bool) -> void:
	var ways := PackedVector3Array(dirs)
	_magi_volley.rpc(owner_peer, from, ways.slice(0, 16), speed, reach, size, col, through, disc)


@rpc("any_peer", "unreliable", "call_remote")
func _magi_volley(owner_peer: int, from: Vector3, dirs: PackedVector3Array, speed: float, reach: float, size: float, col: Color, through: bool, disc: bool) -> void:
	if not _from_tidecaller(owner_peer) or not from.is_finite() or dirs.size() > 16:
		return
	var good := []
	for d: Vector3 in dirs:
		if d.is_finite() and d.length() < 1.6:
			good.append(d)
	world.spark_field().show_volley(from, good, clampf(speed, 1.0, 160.0), clampf(reach, 0.5, 140.0), clampf(size, 0.03, 3.0), col, through, disc)


func magi_arc(owner_peer: int, a: Vector3, b: Vector3) -> void:
	_magi_arc.rpc(owner_peer, a, b)


@rpc("any_peer", "unreliable", "call_remote")
func _magi_arc(owner_peer: int, a: Vector3, b: Vector3) -> void:
	if _from_tidecaller(owner_peer) and a.is_finite() and b.is_finite() and a.distance_to(b) < 40.0:
		world.spark_field().arc(a, b, Magitech.TAG_COLOURS["storm"])


func magi_burst(owner_peer: int, at: Vector3, radius: float, col: Color) -> void:
	_magi_burst.rpc(owner_peer, at, radius, col)


@rpc("any_peer", "unreliable", "call_remote")
func _magi_burst(owner_peer: int, at: Vector3, radius: float, col: Color) -> void:
	if _from_tidecaller(owner_peer) and at.is_finite():
		world.spark_field().flash(at, clampf(radius, 0.2, 12.0), col)


func magi_coil(owner_peer: int, at: Vector3, seconds: float) -> void:
	_magi_coil.rpc(owner_peer, at, seconds)


@rpc("any_peer", "reliable", "call_remote")
func _magi_coil(owner_peer: int, at: Vector3, seconds: float) -> void:
	if _from_tidecaller(owner_peer) and at.is_finite():
		world.spark_field().set_coil(null, at, clampf(seconds, 0.5, 60.0), 0.0)


## A big shot, as every other phone sees it. What it strikes is its owner's to say.
func magi_great(owner_peer: int, what: String, at: Vector3, to: Vector3) -> void:
	_magi_great.rpc(owner_peer, what, at, to)


@rpc("any_peer", "reliable", "call_remote")
func _magi_great(owner_peer: int, what: String, at: Vector3, to: Vector3) -> void:
	if _from_tidecaller(owner_peer) and Magitech.GREATS.has(what) and at.is_finite() and to.is_finite() and at.distance_to(to) < 80.0:
		world.spark_field().greats.show_great(what, null, at, to)


## A machine as it is now: told each time something is fitted, and again now and then for whoever joined since.
func magi_look(owner_peer: int, frame: String, evo: String, cards: PackedStringArray, drones: int, saws: int) -> void:
	_magi_look.rpc(owner_peer, frame, evo, cards, drones, saws)


@rpc("any_peer", "reliable", "call_remote")
func _magi_look(owner_peer: int, frame: String, evo: String, cards: PackedStringArray, drones: int, saws: int) -> void:
	if not _from_tidecaller(owner_peer) or not Magitech.FRAMES.has(frame) or cards.size() > Magitech.DECK_MAX:
		return
	show_machine(owner_peer, frame, evo if Magitech.EVOLUTIONS.has(evo) else "", Array(cards), drones, saws)


## On the body others see: a friend's, or on the host a bot's.
func show_machine(owner_peer: int, frame: String, evo: String, cards: Array, drones: int, saws: int) -> void:
	var a: Avatar = _avatars.get(owner_peer)
	if a != null and is_instance_valid(a):
		a.set_machine(frame, evo, cards.filter(func(c: String) -> bool: return Magitech.CARDS.has(c)), clampi(drones, 0, 6), clampi(saws, 0, 4))


# --- The Tidecaller --------------------------------------------------------------------------------

func _from_tidecaller(owner_peer: int) -> bool:
	var sender := multiplayer.get_remote_sender_id()
	return (sender == owner_peer or (sender == 1 and is_bot(owner_peer))) and world != null and is_instance_valid(world)


## A Tidecaller's wave, so every phone sees it roll.
func tide_wave(owner_peer: int, from: Vector3, dir: Vector3, width: float, length: float) -> void:
	_tide_wave.rpc(owner_peer, from, dir, width, length)


@rpc("any_peer", "reliable", "call_remote")
func _tide_wave(owner_peer: int, from: Vector3, dir: Vector3, width: float, length: float) -> void:
	if not _from_tidecaller(owner_peer) or not is_finite(from.x) or not is_finite(dir.x):
		return
	world.tide_wave(owner_peer, from, dir, clampf(width, 1.0, 12.0), clampf(length, 1.0, 30.0), 0.0)


## A Tide Shell raised round someone (a Tidewarden, or a friend it lent one to), or given way. Every
## other phone shows the bubble on their body, and the burst where it broke.
func tide_shell(owner_peer: int, up: bool, at := Vector3.INF, reach := 0.0) -> void:
	_tide_shell.rpc(owner_peer, up, at, reach)


@rpc("any_peer", "reliable", "call_remote")
func _tide_shell(owner_peer: int, up: bool, at: Vector3, reach: float) -> void:
	if not _from_owner(owner_peer):
		return
	var a := avatar(owner_peer)
	if a:
		a.set_tide_shell(up)
		if up:
			world.sfx_here("tide_shell", a.global_position, -4.0)
	if not up and is_finite(at.x) and reach > 0.0:
		world.tide_burst(at, clampf(reach, 1.0, 8.0))


## A Tidewarden's Tidal Ward on a friend: a shell of their own.
func shell_peer(peer: int, amount: float, seconds: float) -> void:
	if is_bot(peer):
		if is_host():
			_lend_shell(local_player(peer), amount, seconds)
		else:
			_bot_shell.rpc_id(1, peer, amount, seconds)
		return
	if peer == my_id():
		_lend_shell(world.player, amount, seconds)
		return
	_shell.rpc_id(peer, amount, seconds)


@rpc("any_peer", "reliable")
func _bot_shell(peer: int, amount: float, seconds: float) -> void:
	shell_peer(peer, clampf(amount, 0.0, 200.0), clampf(seconds, 0.0, 20.0))


@rpc("any_peer", "reliable")
func _shell(amount: float, seconds: float) -> void:
	if world and is_instance_valid(world):
		_lend_shell(world.player, clampf(amount, 0.0, 200.0), clampf(seconds, 0.0, 20.0))


func _lend_shell(p: Player, amount: float, seconds: float) -> void:
	if p and not p.dead:
		TidecallerKit.lend_shell(p, amount, seconds)


## A Stormcaller's spear and the leaps of its lightning, on every phone.
func storm_arcs(owner_peer: int, points: PackedVector3Array) -> void:
	_storm_arcs.rpc(owner_peer, points)


@rpc("any_peer", "reliable", "call_remote")
func _storm_arcs(owner_peer: int, points: PackedVector3Array) -> void:
	if not _from_tidecaller(owner_peer) or points.size() < 2 or points.size() > 12:
		return
	for at: Vector3 in points:
		if not is_finite(at.x) or not is_finite(at.y) or not is_finite(at.z):
			return
	world.storm_arcs(points)
	world.sfx_here("stormspear", points[0], -4.0)
	if points.size() > 2:
		world.sfx_here("chain_lightning", points[points.size() - 1], -5.0)


## A Stormcaller's Maelstrom, a storm over the fight on every phone (its bolts are struck by the caster's).
func maelstrom(owner_peer: int, at: Vector3) -> void:
	_maelstrom.rpc(owner_peer, at)


@rpc("any_peer", "reliable", "call_remote")
func _maelstrom(owner_peer: int, at: Vector3) -> void:
	if not _from_tidecaller(owner_peer) or not is_finite(at.x):
		return
	world.maelstrom(owner_peer, at)


## A bolt from someone's Maelstrom, so every phone sees where it fell.
func maelstrom_bolt(owner_peer: int, at: Vector3) -> void:
	_maelstrom_bolt.rpc(owner_peer, at)


@rpc("any_peer", "unreliable", "call_remote")
func _maelstrom_bolt(owner_peer: int, at: Vector3) -> void:
	if not _from_tidecaller(owner_peer) or not is_finite(at.x):
		return
	for n: Node in world.get_children():
		if n is Maelstrom and (n as Maelstrom).owner_peer == owner_peer:
			(n as Maelstrom).show_bolt(at)


## A Cartographer's beacon, so every phone has the same markers and lines.
func beacon(owner_peer: int, at: Vector3, cfg: Dictionary, yaw: float) -> void:
	_survey_beacon.rpc(owner_peer, at, cfg, yaw)


@rpc("any_peer", "reliable", "call_remote")
func _survey_beacon(owner_peer: int, at: Vector3, cfg: Dictionary, yaw: float) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != owner_peer and not (sender == 1 and is_bot(owner_peer)):
		return
	if world and is_instance_valid(world):
		world.plant_beacon(owner_peer, at, SurveyNet.sane(cfg), yaw)


func survey_settings(owner_peer: int, cfg: Dictionary) -> void:
	_survey_settings.rpc(owner_peer, cfg)


@rpc("any_peer", "reliable", "call_remote")
func _survey_settings(owner_peer: int, cfg: Dictionary) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if sender != owner_peer and not (sender == 1 and is_bot(owner_peer)):
		return
	if world and is_instance_valid(world):
		world.refresh_survey(owner_peer, SurveyNet.sane(cfg))


## What other phones only see of a Cartographer's beacons: 0 a falling star, 1 a creature thrown through a Waygate.
func survey_fx(kind: int, at: Vector3) -> void:
	_survey_fx.rpc(kind, at)


@rpc("any_peer", "reliable", "call_remote")
func _survey_fx(kind: int, at: Vector3) -> void:
	if world == null or not is_instance_valid(world):
		return
	if kind == 0:
		SurveyNet.show_falling_star(world, at)
	else:
		world.fx_mist(at + Vector3.UP, 0.8)


## A Paladin's Consecration, made on every phone.
func consecrate(owner_peer: int, at: Vector3, radius: float, seconds: float) -> void:
	_consecrate.rpc(owner_peer, at, radius, seconds)


@rpc("any_peer", "reliable", "call_remote")
func _consecrate(owner_peer: int, at: Vector3, radius: float, seconds: float) -> void:
	if world and is_instance_valid(world):
		world.spawn_consecration(owner_peer, at, radius, seconds)


## A Class Upgrade's field (PathField), so every phone has one and looks after its own people in it.
func path_field(owner_peer: int, kind: String, at: Vector3) -> void:
	_path_field.rpc(owner_peer, kind, at)


@rpc("any_peer", "reliable", "call_remote")
func _path_field(owner_peer: int, kind: String, at: Vector3) -> void:
	if world and is_instance_valid(world) and PathField.KINDS.has(kind):
		world.spawn_path_field(owner_peer, kind, at)


## A snare of the Trappers' Guild sprung, told by the host to the other phones.
func snare(i: int) -> void:
	if is_host():
		_snare.rpc(i)


@rpc("authority", "call_remote", "reliable")
func _snare(i: int) -> void:
	if world and is_instance_valid(world) and world.guild:
		world.guild.spring_snare(i)


## A Mercenary's Contract, shown over its creature on every phone.
func contract(z: Zombie, secs: float) -> void:
	if z.net_id >= 0:
		_contract.rpc(z.net_id, clampf(secs, 0.0, 30.0))


@rpc("any_peer", "reliable", "call_remote")
func _contract(net_id: int, secs: float) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z:
			world.show_contract(z, clampf(secs, 0.0, 30.0))


func rat_tide(from: Vector3, dir: Vector3) -> void:
	_rat_tide.rpc(from, dir)


@rpc("any_peer", "reliable", "call_remote")
func _rat_tide(from: Vector3, dir: Vector3) -> void:
	if world and is_instance_valid(world):
		world.spawn_rat_tide(from, dir)


## A Vanguard's Shield Wall on a friend: the next `amount` of harm, within `seconds`, is taken off.
func ward_peer(peer: int, amount: float, seconds: float) -> void:
	if is_bot(peer):
		if is_host():
			_ward_player(local_player(peer), amount, seconds)
		else:
			_bot_ward.rpc_id(1, peer, amount, seconds)
		return
	if peer == my_id():
		_ward_player(world.player, amount, seconds)
		return
	_ward.rpc_id(peer, amount, seconds)


@rpc("any_peer", "reliable")
func _bot_ward(peer: int, amount: float, seconds: float) -> void:
	ward_peer(peer, amount, seconds)


@rpc("any_peer", "reliable")
func _ward(amount: float, seconds: float) -> void:
	if world and is_instance_valid(world):
		_ward_player(world.player, amount, seconds)


func _ward_player(p: Player, amount: float, seconds: float) -> void:
	if p and not p.dead:
		p.ward(amount, seconds)


## A Mercenary's Nightfall, so every phone can look after its own people inside it.
func nightfall(owner_peer: int, at: Vector3, radius: float, seconds: float, linger: float, bits: int) -> void:
	_nightfall.rpc(owner_peer, at, radius, seconds, linger, bits)


@rpc("any_peer", "reliable", "call_remote")
func _nightfall(owner_peer: int, at: Vector3, radius: float, seconds: float, linger: float, bits: int) -> void:
	if world and is_instance_valid(world):
		world.spawn_nightfall(owner_peer, at, radius, seconds, linger, bits)


## The host's player or one of its bots, by peer id. Null for anyone on another phone.
func local_player(peer: int) -> Player:
	if world == null or not is_instance_valid(world):
		return null
	if peer == my_id() or not active():
		return world.player
	for bot: BotPlayer in world.bots:
		if bot.peer == peer:
			return bot.pawn
	return null


@rpc("any_peer", "reliable")
func _hurt(amount: float, from: Vector3, zombie_id: int, by_peer: int) -> void:
	if world == null or not is_instance_valid(world) or world.player == null or _over:
		return
	var p := world.player
	if by_peer > 0:
		if not is_foe(by_peer):
			return
		p.last_foe = by_peer
		p.hit_by = str(roster.get(by_peer, {}).get("name", "another player"))
	else:
		p.last_foe = 0
		if p.strings:
			return # (nothing of the troupe's hurts the Puppeteer)
	var z: Zombie = world.zombie_by_id(zombie_id) if zombie_id >= 0 else null
	if p.strings:
		p.strings.struck(amount, from, by_peer)
		return
	p.hurt(amount, from, z)


## Frozen, stunned, slowed or set alight by another player. Everyone hears, so they can all see it.
func status_peer(peer: int, kind: int, seconds: float, by := 0) -> void:
	if by == 0:
		by = my_id()
	_status.rpc(peer, kind, seconds, by)
	_status(peer, kind, seconds, by)


@rpc("any_peer", "reliable", "call_remote")
func _status(peer: int, kind: int, seconds: float, by: int) -> void:
	if world == null or not is_instance_valid(world) or world.player == null:
		return
	if not bots_foes(by, peer):
		return
	if peer == my_id():
		world.player.apply_status(kind, seconds)
	elif _avatars.has(peer):
		(_avatars[peer] as Avatar).show_status(kind, seconds)
		if is_host() and _bots.has(peer):
			(_bots[peer] as BotPlayer).apply_status(kind, seconds)


func ignite_peer(peer: int, seconds: float) -> void:
	if is_bot(peer):
		if _bots.has(peer):
			(_bots[peer] as BotPlayer).ignite(seconds)
		return
	_ignite.rpc_id(peer, seconds)


@rpc("any_peer", "reliable")
func _ignite(seconds: float) -> void:
	if world and is_instance_valid(world) and world.player:
		world.player.ignite(seconds)


# --- Items -------------------------------------------------------------------

func pickup_spawned(p: Pickup, at: Vector3) -> void:
	_item_spawn.rpc(p.net_id, p.kind, p.item_id, p.bonus_arrows, at)


@rpc("authority", "reliable")
func _item_spawn(net_id: int, kind: int, item: String, bonus: int, at: Vector3) -> void:
	if world and is_instance_valid(world):
		world.net_spawn_pickup(net_id, kind, item, bonus, at)


func pickup_gone(net_id: int) -> void:
	_item_gone.rpc(net_id)


@rpc("any_peer", "reliable", "call_remote")
func _item_gone(net_id: int) -> void:
	if world and is_instance_valid(world):
		world.net_remove_pickup(net_id)


func request_drop(at: Vector3, kind: int, item: String, bonus: int) -> void:
	_item_drop.rpc_id(1, at, kind, item, bonus)


@rpc("any_peer", "reliable")
func _item_drop(at: Vector3, kind: int, item: String, bonus: int) -> void:
	if is_host() and world and is_instance_valid(world):
		world.spawn_pickup_at(at, kind, item, bonus)


## A familiar turned up near this person. A bot has no ears; it finds familiars by looking.
func familiar_near(peer: int) -> void:
	if is_bot(peer) or not multiplayer.get_peers().has(peer):
		return
	_chime.rpc_id(peer)


@rpc("authority", "reliable")
func _chime() -> void:
	Sfx.play("familiar", -4.0)


# --- Shots and shared effects ------------------------------------------------

func shot(mesh: int, at: Vector3, vel: Vector3, grav: float, reach: float, fire: bool, col: Color) -> void:
	_shot.rpc(mesh, at, vel, grav, reach, fire, col)


@rpc("any_peer", "unreliable", "call_remote")
func _shot(mesh: int, at: Vector3, vel: Vector3, grav: float, reach: float, fire: bool, col: Color) -> void:
	if world and is_instance_valid(world):
		world.net_visual_shot(mesh, at, vel, grav, reach, fire, col)


func enemy_shot(fireball: bool, at: Vector3, target: Vector3, damage: float, reach: float, burning: bool, source: String) -> void:
	_enemy_shot.rpc(fireball, at, target, damage, reach, burning, source)


@rpc("authority", "reliable")
func _enemy_shot(fireball: bool, at: Vector3, target: Vector3, damage: float, reach: float, burning: bool, source: String) -> void:
	if world == null or not is_instance_valid(world):
		return
	if fireball:
		world.spawn_fireball(at, target, damage, source)
	else:
		world.spawn_enemy_arrow(at, target, damage, reach, burning, source)


func sound_at(sound: String, at: Vector3, volume: float) -> void:
	var id: int = _sound_ids.get(sound, -1)
	if id >= 0:
		_sound.rpc(id, at, volume)


@rpc("authority", "unreliable")
func _sound(id: int, at: Vector3, volume: float) -> void:
	if world and is_instance_valid(world) and world.player:
		Sfx.play_at(SOUNDS[id], at, world.player.global_position, volume)


func sound_all(sound: String, volume: float, pitch := 1.0) -> void:
	_sound_all.rpc(sound, volume, pitch)


@rpc("authority", "reliable")
func _sound_all(sound: String, volume: float, pitch: float) -> void:
	Sfx.play(sound, volume, pitch, 0.1)


func gore(at: Vector3, col: Color) -> void:
	_gore.rpc(at, col)


@rpc("any_peer", "unreliable", "call_remote")
func _gore(at: Vector3, col: Color) -> void:
	if world and is_instance_valid(world):
		world.fx_gore(at, col)


func banner(text: String, seconds: float, peer := 0) -> void:
	if peer == 0:
		_banner.rpc(text, seconds)
	elif peer != my_id() and roster.has(peer) and not is_bot(peer):
		_banner.rpc_id(peer, text, seconds)


@rpc("authority", "reliable")
func _banner(text: String, seconds: float) -> void:
	if world and is_instance_valid(world):
		world.director.show_banner(text, seconds)


## A tick of damage over time, shown on the phone of whoever put it on (the host runs the ticks).
func dot_number(peer: int, zombie_net_id: int, amount: float, kind: String) -> void:
	_dot_number.rpc_id(peer, zombie_net_id, amount, DamageNumbers.KINDS.find(kind))


@rpc("authority", "unreliable")
func _dot_number(zombie_net_id: int, amount: float, kind: int) -> void:
	if world == null or not is_instance_valid(world) or kind < 1 or kind > 3:
		return
	var z: Zombie = world.zombie_by_id(zombie_net_id)
	if z and z.is_alive():
		world.damage_numbers.show_dot(z.get_instance_id(), z.centre() + Vector3.UP * 0.5, clampf(amount, 0.0, 999.0), DamageNumbers.KINDS[kind])


## Someone's mending field healed `healed` (a person or a bot) by `amount`: the healer sees it.
func healed_by(healer: int, healed: int, amount: float) -> void:
	if healer == my_id():
		if world: world.show_heal_on_peer(healed, amount)
		return
	if is_bot(healer):
		return
	_healed_by_you.rpc_id(healer, healed, amount)


@rpc("any_peer", "unreliable")
func _healed_by_you(healed: int, amount: float) -> void:
	if world and is_instance_valid(world):
		world.show_heal_on_peer(healed, clampf(amount, 0.0, 999.0))


## A boss of Beyond the Mists enters: every phone shows its card and rings its bells.
## Last Light: where the Lantern Barge is on its course, and how it stands (LastLight.state_bits),
## sent by the host every LastLight.SEND_EVERY.
## Fontanova's rites (FontaRites): the braziers lit, the sanctum's door, the altar awake and how far
## it is held, and how many altars have been held.
func fonta_rites(lit: int, door: bool, god: int, hold: float, claims: int) -> void:
	_fonta_rites.rpc(lit, door, god, hold, claims)


@rpc("authority", "unreliable_ordered")
func _fonta_rites(lit: int, door: bool, god: int, hold: float, claims: int) -> void:
	if world and is_instance_valid(world) and world.fonta_rites and is_finite(hold):
		world.fonta_rites.follow(lit & 7, door, clampi(god, 0, 4), clampf(hold, 0.0, 60.0), maxi(claims, 0))


## A Springbough's snare let go of this phone's player: cut down by someone, or the snare is gone (host).
func selva_unhoist(peer: int, why: String) -> void:
	if peer == my_id() or is_bot(peer):
		var p := local_player(peer) # (one of the host's bots is cut down here, LL-042)
		if p:
			p.unhoist(why)
	elif roster.has(peer):
		_selva_unhoist.rpc_id(peer, why)


@rpc("authority", "reliable")
func _selva_unhoist(why: String) -> void:
	if world and is_instance_valid(world) and world.player:
		world.player.unhoist(why.substr(0, 40))


## Selvaria's hunt: who its quarry is (SelvaHunt), from the host, whenever it changes and now and then
## for a phone that has just joined.
## Venadora's Horn Call blown: every phone's player is seen by the hunt for `seconds` (Player.hunted).
func selva_called(seconds: float) -> void:
	_selva_called.rpc(seconds)


@rpc("authority", "reliable")
func _selva_called(seconds: float) -> void:
	if world and is_instance_valid(world) and world.player and not world.player.dead:
		world.player.hunted_by_horn(seconds)


func selva_stampede(from: Vector3, to: Vector3) -> void:
	_selva_stampede.rpc(from, to)


@rpc("authority", "reliable")
func _selva_stampede(from: Vector3, to: Vector3) -> void:
	if world and is_instance_valid(world):
		world.selva_stampede(from, to)


## Venadora's Horn sounded (AscendantKit.horn), on whichever phone: the Pack on every other phone.
func pack_call(members: Array, seconds: float, rules: Dictionary) -> void:
	_pack_called.rpc(members, seconds, rules)


@rpc("any_peer", "reliable", "call_remote")
func _pack_called(members: Array, seconds: float, rules: Dictionary) -> void:
	if world and is_instance_valid(world) and not members.is_empty() and seconds > 0.0 and seconds < 60.0:
		world.join_pack(members, seconds, rules)


## `peer`'s player killed the White Hart: Venadora's hunt marks them (Player.hunted_by_horn) on their phone.
func selva_marked(peer: int, seconds: float) -> void:
	if is_bot(peer):
		var bot := local_player(peer) # (the host's own bot, LL-042)
		if bot and not bot.dead:
			bot.hunted_by_horn(seconds)
		return
	_selva_marked.rpc(peer, seconds)


@rpc("authority", "reliable")
func _selva_marked(peer: int, seconds: float) -> void:
	if world and is_instance_valid(world) and world.player and peer == my_id() and not world.player.dead:
		world.player.hunted_by_horn(seconds)


## A Bloodtick has latched onto `peer`'s player (its body's net id), or let go (0): that phone's player.
func selva_latched(peer: int, tick: int) -> void:
	if is_bot(peer):
		var bot := local_player(peer) # (the host's own bot, LL-042)
		if bot:
			bot.latch_tick(tick)
		return
	_selva_latched.rpc(peer, tick)


@rpc("authority", "reliable")
func _selva_latched(peer: int, tick: int) -> void:
	if world and is_instance_valid(world) and world.player and peer == my_id():
		world.player.latch_tick(tick)


## A thicket torn up by a Bristle Sow's litter, on the host: torn on every phone (SelvaHunt.tear).
## Astravale (AstraWar): everything the war is, and what happens in it.
func astra_state(s: Array, urgent: bool) -> void:
	if urgent:
		_astra_state_sure.rpc(next_seq("astra"), s)
	else:
		_astra_state.rpc(next_seq("astra"), s)


@rpc("authority", "unreliable")
func _astra_state(seq: int, s: Array) -> void:
	if world and is_instance_valid(world) and world.astra_war and fresh(["astra"], seq):
		world.astra_war.follow(s)


@rpc("authority", "reliable")
func _astra_state_sure(seq: int, s: Array) -> void:
	_astra_state(seq, s)


## A land's own rules (LandRule): how it stands, what happens in it, and what a phone asks of it.
func land_state(s: Array) -> void:
	_land_state.rpc(next_seq("land"), s)


@rpc("authority", "unreliable")
func _land_state(seq: int, s: Array) -> void:
	if world and is_instance_valid(world) and world.land and fresh(["land"], seq):
		world.land.follow(s)


func land_said(what: String, args: Array) -> void:
	_land_said.rpc(what, args)


@rpc("authority", "reliable")
func _land_said(what: String, args: Array) -> void:
	if world and is_instance_valid(world) and world.land:
		world.land.said(what, args)


func land_asked(what: String, args: Array) -> void:
	_land_asked.rpc_id(1, what, args)


@rpc("any_peer", "reliable")
func _land_asked(what: String, args: Array) -> void:
	if is_host() and world and is_instance_valid(world) and world.land and roster.has(multiplayer.get_remote_sender_id()):
		world.land.asked(what, args, multiplayer.get_remote_sender_id())


## A vote for where to land, to the host.
func astra_vote(region: int) -> void:
	_astra_vote.rpc_id(1, region)


@rpc("any_peer", "reliable")
func _astra_vote(region: int) -> void:
	if is_host() and world and is_instance_valid(world) and world.astra_war and roster.has(multiplayer.get_remote_sender_id()):
		world.astra_war.vote(region, multiplayer.get_remote_sender_id())


## The Observatory's broadside, asked for where someone looks.
func astra_call(at: Vector3) -> void:
	_astra_call.rpc_id(1, at)


@rpc("any_peer", "reliable")
func _astra_call(at: Vector3) -> void:
	if is_host() and at.is_finite() and world and is_instance_valid(world) and world.astra_war and roster.has(multiplayer.get_remote_sender_id()):
		world.astra_war.broadside(at)


## Endins's winch, asked for by whoever stands anywhere: the Eyelid held still.
func astra_winch() -> void:
	_astra_winch.rpc_id(1)


@rpc("any_peer", "reliable")
func _astra_winch() -> void:
	if is_host() and world and is_instance_valid(world) and world.astra_war is EndinsWar and roster.has(multiplayer.get_remote_sender_id()):
		(world.astra_war as EndinsWar).winch()


func astra_broadside(points: PackedVector3Array) -> void:
	_astra_broadside.rpc(points)


@rpc("authority", "reliable")
func _astra_broadside(points: PackedVector3Array) -> void:
	if world and is_instance_valid(world) and world.astra_war and points.size() <= 8:
		world.astra_war.show_broadside(points)


func astra_arrival(at: Vector3) -> void:
	_astra_arrival.rpc(at)


@rpc("authority", "unreliable")
func _astra_arrival(at: Vector3) -> void:
	if world and is_instance_valid(world) and world.astra_war:
		world.astra_war.arrival(at)


func astra_pay(doubloons: int, xp: int) -> void:
	_astra_pay.rpc(doubloons, xp)


@rpc("authority", "reliable")
func _astra_pay(doubloons: int, xp: int) -> void:
	if world and is_instance_valid(world) and world.astra_war:
		world.astra_war._pay(clampi(doubloons, 0, 200), clampi(xp, 0, 800))


func astra_tilt(way: Vector3) -> void:
	_astra_tilt.rpc(way)


@rpc("authority", "reliable")
func _astra_tilt(way: Vector3) -> void:
	if world and is_instance_valid(world) and world.astra_war and way.is_finite():
		world.astra_war.set_tilt(way.limit_length(4.0), 8.0)


## The Astrarch's planets called down (`far` over nothing), or sent home.
func astra_planets(home: Vector3, far: float, a: float) -> void:
	_astra_planets.rpc(home, far, a)


@rpc("authority", "reliable")
func _astra_planets(home: Vector3, far: float, a: float) -> void:
	if world and is_instance_valid(world) and world.astra_war and world.astra_sights:
		if far <= 0.0:
			world.astra_sights.planet_goals.clear()
		else:
			world.astra_war.set_planets(home, far, a)


func astra_nova(at: Vector3, reach: float, amount: float, source: int) -> void:
	_astra_nova.rpc(at, reach, amount, source)


@rpc("authority", "reliable")
func _astra_nova(at: Vector3, reach: float, amount: float, source: int) -> void:
	if world and is_instance_valid(world) and world.astra_war:
		world.astra_war.nova_shown(at, reach, amount, source)


## What a guardian's pose does not say of it (AstraMind.tell).
func astra_sign(net_id: int, what: String, at: Vector3) -> void:
	_astra_sign.rpc(net_id, what, at)


@rpc("authority", "reliable")
func _astra_sign(net_id: int, what: String, at: Vector3) -> void:
	if world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			AstraMind.sign_shown(z, what, at)


func astra_beam(from: Vector3, to: Vector3, wait: float, wide: float, amount: float, source: int) -> void:
	_astra_beam.rpc(from, to, wait, wide, amount, source)


@rpc("authority", "reliable")
func _astra_beam(from: Vector3, to: Vector3, wait: float, wide: float, amount: float, source: int) -> void:
	if world and is_instance_valid(world):
		AstraBeam.create(world, from, to, wait, wide, amount, source)


func astra_sweep(at: Vector3, far: float, start: float, speed: float, seconds: float, amount: float, source: int) -> void:
	_astra_sweep.rpc(at, far, start, speed, seconds, amount, source)


@rpc("authority", "reliable")
func _astra_sweep(at: Vector3, far: float, start: float, speed: float, seconds: float, amount: float, source: int) -> void:
	if world and is_instance_valid(world):
		AstraBeam.create_sweep(world, at, far, start, speed, seconds, amount, source)


## An Orchard tree struck on another phone: the host bursts it, and tells everyone.
func astra_tree(n: int) -> void:
	_astra_tree.rpc_id(1, n)


@rpc("any_peer", "reliable")
func _astra_tree(n: int) -> void:
	if is_host() and world and is_instance_valid(world) and world.astra_war:
		if world.astra_war.hazards:
			world.astra_war.hazards.burst(n)


func astra_burst(n: int) -> void:
	_astra_burst.rpc(n)


@rpc("authority", "reliable")
func _astra_burst(n: int) -> void:
	if world and is_instance_valid(world) and world.astra_war:
		if world.astra_war.hazards:
			world.astra_war.hazards.burst_shown(n)


## Campanara (CampanaWar): which towers ring, how far each silent one's rope has been rung, where the front is.
func campana_state(bits: int, ropes: PackedFloat32Array, front: float) -> void:
	_campana_state.rpc(next_seq("campana"), bits, ropes, front)


@rpc("authority", "unreliable")
func _campana_state(seq: int, bits: int, ropes: PackedFloat32Array, front: float) -> void:
	if world and is_instance_valid(world) and world.campana_war and fresh(["campana"], seq) and is_finite(front):
		world.campana_war.follow(bits, ropes, front)


## A tower's peal (its sound and its bell swinging; the stagger is the host's).
func campana_peal(tower: int) -> void:
	_campana_peal.rpc(tower)


@rpc("authority", "reliable")
func _campana_peal(tower: int) -> void:
	if world and is_instance_valid(world) and world.campana_war and tower >= 0 and tower < CampanaWar.TOWERS:
		world.campana_war._peal_fx(tower)


## A gunship's broadside: where its shells will land (marked first; the host hurts the tribes).
func campana_elite(z: Zombie) -> void:
	_campana_elite.rpc(z.net_id)


@rpc("authority", "reliable")
func _campana_elite(net_id: int) -> void:
	if world and is_instance_valid(world) and world.campana_war:
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.active:
			z.make_elite(CampanaWar.ELITE_HP, CampanaWar.ELITE_DAMAGE)


func campana_broadside(ship: int, points: PackedVector3Array) -> void:
	_campana_broadside.rpc(ship, points)


@rpc("authority", "reliable")
func _campana_broadside(ship: int, points: PackedVector3Array) -> void:
	if world and is_instance_valid(world) and world.campana_war and points.size() <= 8:
		world.campana_war.show_broadside(ship, points)


func selva_torn(thicket: int, seconds: float) -> void:
	_selva_torn.rpc(thicket, seconds)


@rpc("authority", "reliable")
func _selva_torn(thicket: int, seconds: float) -> void:
	if world and is_instance_valid(world) and world.selva_hunt:
		world.selva_hunt.tear(thicket, seconds)


func selva_hunt(quarry: int, master_alive: bool, kindle: float) -> void:
	_selva_hunt.rpc(quarry, master_alive, kindle)


@rpc("authority", "reliable")
func _selva_hunt(quarry: int, master_alive: bool, kindle: float) -> void:
	if world and is_instance_valid(world) and world.selva_hunt:
		var hunt := world.selva_hunt
		hunt.follow(maxi(quarry, 0))
		hunt.master_alive = master_alive
		var was := hunt.kindled()
		hunt.kindle = clampf(kindle, 0.0, 1.0)
		if hunt.kindled() and not was:
			hunt.tell_caught()


## Selvaria's Trophy Hall (SelvaHall): how many trophies hang on its gate, and whether it is open.
func selva_hall(hung: int, open: bool) -> void:
	_selva_hall.rpc(hung, open)


@rpc("authority", "reliable")
func _selva_hall(hung: int, open: bool) -> void:
	if world and is_instance_valid(world) and world.selva_hall:
		world.selva_hall.follow(clampi(hung, 0, SelvaHall.PEGS), open)


## A charge met on a guest's Boar Spear, or tangled in its bolas: the host stops it (BoarSpear.stop).
func charge_stopped(net_id: int, only_charging: bool) -> void:
	_charge_stopped.rpc_id(1, net_id, only_charging)


@rpc("any_peer", "reliable")
func _charge_stopped(net_id: int, only_charging: bool) -> void:
	if is_host() and world and is_instance_valid(world):
		var z: Zombie = world.zombie_by_id(net_id)
		if z and z.is_alive():
			BoarSpear.stop(z, only_charging)


## A guest's player hung a trophy it carried on the Trophy Hall's gate.
func selva_hang() -> void:
	_selva_hang.rpc_id(1)


@rpc("any_peer", "reliable")
func _selva_hang() -> void:
	if is_host() and world and is_instance_valid(world) and world.selva_hall:
		world.selva_hall.hang(multiplayer.get_remote_sender_id())


func last_light(progress: float, bits: int, dim: float) -> void:
	_last_light.rpc(progress, bits, dim)


@rpc("authority", "unreliable_ordered")
func _last_light(progress: float, bits: int, dim: float) -> void:
	if world and is_instance_valid(world) and world.last_light and is_finite(progress) and is_finite(dim):
		world.last_light.follow(progress, bits, clampf(dim, 0.0, 60.0))


## Last Light: this phone's player has chosen a boon at the waystation the barge waits at.
func boon_chosen() -> void:
	_boon_chosen.rpc_id(1)


@rpc("any_peer", "reliable")
func _boon_chosen() -> void:
	if is_host() and world and is_instance_valid(world) and world.last_light:
		world.last_light.peer_chose(multiplayer.get_remote_sender_id())


## The Hollow Sovereign has called the tide in: from `from` until `until` on the night's clock.
func tide_surge(from: float, until: float) -> void:
	_tide_surge.rpc(from, until)


@rpc("authority", "reliable")
func _tide_surge(from: float, until: float) -> void:
	if world and is_instance_valid(world) and world.tide and is_finite(from) and is_finite(until) and until > from and until - from < 600.0:
		world.tide.set_surge(from, until)


func boss_entrance(kind: String) -> void:
	_boss_entrance.rpc(kind)


@rpc("authority", "reliable")
func _boss_entrance(kind: String) -> void:
	if world and is_instance_valid(world) and Director.BOSS_CARDS.has(kind):
		world.director.show_boss_card(kind)


func send_fort(state: PackedByteArray) -> void:
	_fort_state.rpc(state)


@rpc("authority", "reliable", "call_remote", 5)
func _fort_state(state: PackedByteArray) -> void:
	if world and is_instance_valid(world) and world.fort:
		world.fort.apply_state(state)


func repair_gate(i: int, amount: float) -> void:
	_repair.rpc_id(1, i, amount)


@rpc("any_peer", "reliable")
func _repair(i: int, amount: float) -> void:
	if is_host() and world and is_instance_valid(world) and world.fort:
		world.fort.repair(i, amount)


func bell(minutes: int) -> void:
	_bell.rpc(minutes)


@rpc("authority", "reliable")
func _bell(minutes: int) -> void:
	if world and is_instance_valid(world):
		world.ring_bell(minutes)


func lightning(at: Vector3) -> void:
	_lightning.rpc(at)


@rpc("authority", "reliable")
func _lightning(at: Vector3) -> void:
	if world and is_instance_valid(world) and world.weather:
		world.weather.announce(at)


func dawn() -> void:
	_dawn.rpc()


@rpc("authority", "reliable")
func _dawn() -> void:
	if world and is_instance_valid(world):
		world.on_dawn()


# --- Falling, coming back, and the end of the game ---------------------------

func local_died(by_peer: int) -> void:
	var last_life := fog_rules() and lives_of(my_id()) <= 1
	if is_host():
		_note_death(1, by_peer)
	else:
		_died.rpc_id(1, by_peer)
	if last_life:
		_respawn_left = -1.0
		world.player.say("You are out")
	else:
		_respawn_left = comes_back_in(my_id())
		world.player.say("You fell")
	_watching = 0
	watch_next()


## Seconds until whoever fell gets up again; -1 if they do not.
func comes_back_in(peer: int) -> float:
	if world and is_instance_valid(world) and world.land:
		return world.land.comes_back_in(peer)
	return FOG_RESPAWN if fog_rules() else AstraWar.RESPAWN if world and is_instance_valid(world) and world.astra_war else RESPAWN_TIME


## Whoever was out for good is called back on (PuppetNight): this phone's player, or one of the host's bots.
func call_back(secs: float) -> void:
	_respawn_left = secs


func call_bot_back(peer: int, secs: float) -> void:
	if _bots.has(peer) and (_bots[peer] as BotPlayer).down:
		(_bots[peer] as BotPlayer)._respawn = secs


## The host has the last word on who gets up again.
func stay_down() -> void:
	if world and world.player and world.player.dead:
		_respawn_left = -1.0


## And where.
func comes_back_at(p: Player, peer: int) -> Vector3:
	var at := world.land.comes_back_at(p) if world.land else Vector3.INF
	return at if at != Vector3.INF else world.far_from_rivals_of(peer) if pvp() else world.near_friend()


@rpc("any_peer", "reliable")
func _died(by_peer: int) -> void:
	if is_host():
		_note_death(multiplayer.get_remote_sender_id(), by_peer)


func _note_death(peer: int, by_peer: int) -> void:
	if not roster.has(peer):
		return
	roster[peer]["deaths"] = int(roster[peer]["deaths"]) + 1
	if fog_rules():
		roster[peer]["lives"] = maxi(0, lives_of(peer) - 1)
		if lives_of(peer) == 0 and world:
			world.director.show_banner("%s is out" % roster[peer]["name"], 3.0)
	if _avatars.has(peer):
		(_avatars[peer] as Avatar).set_fallen(true)
	if world and world.astra_war:
		world.astra_war.on_fallen(null)
	if world and world.land and is_host():
		world.land.fell(peer, by_peer)
	_score.rpc(peer, roster[peer]["score"], roster[peer]["deaths"], lives_of(peer))
	if by_peer > 0 and roster.has(by_peer):
		roster[by_peer]["score"] = int(roster[by_peer]["score"]) + KILL_POINTS
		_score.rpc(by_peer, roster[by_peer]["score"], roster[by_peer]["deaths"], lives_of(by_peer))
		_note_pvp.rpc(by_peer, peer)
		_note_pvp(by_peer, peer)
	_check_everyone_down.call_deferred()
	_check_last_standing.call_deferred()


@rpc("authority", "reliable")
func _note_pvp(killer: int, victim: int) -> void:
	if world == null or not is_instance_valid(world) or world.player == null:
		return
	if is_host() and _bots.has(killer) and (_bots[killer] as BotPlayer).pawn:
		var pawn: Player = (_bots[killer] as BotPlayer).pawn
		pawn.record_combat_xp(ClassDefs.RIVAL_KILL_CREDIT)
		pawn.heal(25.0)
	if killer == my_id():
		world.player.record_combat_xp(ClassDefs.RIVAL_KILL_CREDIT)
		world.player.heal(25.0)
		world.player.say("You defeated %s" % roster[victim]["name"])
	elif victim != my_id():
		world.player.say("%s defeated %s" % [roster[killer]["name"], roster[victim]["name"]])


@rpc("authority", "reliable")
func _score(peer: int, score: int, deaths: int, lives: int) -> void:
	if roster.has(peer):
		roster[peer]["score"] = score
		roster[peer]["deaths"] = deaths
		roster[peer]["lives"] = lives


## In co-op, the game ends when nobody is left standing.
func _check_everyone_down() -> void:
	if not is_host() or pvp() or world == null or _over or world.astra_war: # (the Armada brings everyone back)
		return
	for p in world.players:
		if not p.dead:
			return
	finish("The night took you all", "Nobody was left standing after %s." % Game.clock(world.director.elapsed))


## All vs All ends the moment only one player has a life left.
func _check_last_standing() -> void:
	if not is_host() or not fog_rules() or not in_game or _over:
		return
	var alive: Array = roster.keys().filter(func(p: int) -> bool: return lives_of(p) > 0)
	# Alone from the start, the fog decides. If the others have left, whoever is still here has won.
	# With every person out, nobody needs to sit and watch bots finish it off.
	var people_left := alive.any(func(p: int) -> bool: return not is_bot(p))
	if (alive.size() > 1 and people_left) or (alive.size() == 1 and _started_with < 2):
		return
	var winner: int = _best_score(alive if not alive.is_empty() else roster.keys())
	last_winner = winner
	_winner.rpc(winner)
	finish("Last one standing", "%s wins.\n%s" % [roster[winner]["name"], score_lines()])


func _best_score(among: Array) -> int:
	var best := -1
	var who := 1
	for p: int in among:
		if int(roster[p]["score"]) > best:
			best = int(roster[p]["score"])
			who = p
	return who


@rpc("authority", "reliable")
func _winner(peer: int) -> void:
	last_winner = peer


func _tick_respawn(delta: float) -> void:
	_tick_watching(delta)
	if _respawn_left < 0.0:
		return
	# A Guardian with the Rescuer gift nearby gets you up twice as fast.
	var speed := 1.0
	for peer: int in _avatars:
		var a: Avatar = _avatars[peer]
		if a.rescues and not a.dead and not is_foe(peer) and a.global_position.distance_to(world.player.global_position) < 12.0:
			speed = 2.0
	_respawn_left -= delta * speed
	if _respawn_left <= 0.0 and world.player:
		_respawn_left = -1.0
		_stop_watching()
		world.player.respawn(comes_back_at(world.player, my_id()))
		if world.astra_war:
			if world.astra_war.phase == AstraWar.Phase.FLIGHT:
				world.astra_war.board(world.player, world.astra_war.flagship, Vector3(0, 0, 2))
			else:
				world.astra_war.drop(world.player)
		var lives := lives_of(my_id())
		world.player.say(("Your last life!" if lives == 1 else "Back on your feet. %d lives left" % lives) if fog_rules() else "Back on your feet")


# --- Watching someone else while you wait -------------------------------------

func watch_next() -> void:
	if world == null or not is_instance_valid(world) or world.player == null or not world.player.dead:
		return
	var ids: Array = _avatars.keys()
	ids.sort()
	# On a team you only see through your own side's eyes: no scouting the enemy from the grave.
	var alive: Array = ids.filter(func(p: int) -> bool:
		return not (_avatars[p] as Avatar).dead and not (sided() and is_foe(p)))
	if alive.is_empty():
		_stop_watching()
		return
	var next: int = alive[(alive.find(_watching) + 1) % alive.size()]
	_set_watching(next)


func _set_watching(peer: int) -> void:
	if _avatars.has(_watching):
		(_avatars[_watching] as Avatar).set_watched(false)
	_watching = peer
	if spectate_cam == null or not is_instance_valid(spectate_cam):
		spectate_cam = Camera3D.new()
		spectate_cam.fov = Player.BASE_FOV
		spectate_cam.near = 0.06
		spectate_cam.far = 460.0 if world.terrain.has_islands() else 100.0
		spectate_cam.set_cull_mask_value(2, false)
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.8, 0.55)
		glow.light_energy = 0.9
		glow.omni_range = 11.0
		spectate_cam.add_child(glow)
		world.add_child(spectate_cam)
	(_avatars[peer] as Avatar).set_watched(true)
	spectate_cam.current = true


func _stop_watching() -> void:
	if _avatars.has(_watching):
		(_avatars[_watching] as Avatar).set_watched(false)
	_watching = 0
	if spectate_cam and is_instance_valid(spectate_cam):
		spectate_cam.current = false
	if world and is_instance_valid(world) and world.player:
		world.player.camera.current = true


func _tick_watching(_delta: float) -> void:
	if world.player == null or not world.player.dead:
		return
	var a: Avatar = _avatars.get(_watching)
	if a == null or a.dead:
		watch_next()
		a = _avatars.get(_watching)
		if a == null:
			return
	spectate_cam.global_transform = a.view_transform()


func watching_name() -> String:
	if _avatars.has(_watching):
		return (_avatars[_watching] as Avatar).display
	return ""


# --- Guardians and passengers -------------------------------------------------

## The host awards support separately from kill score and match XP.
func credit_support(kind: int, by: int, for_peer: int) -> void:
	if not is_host() or pvp() or not in_game or by == for_peer or not roster.has(by) or not roster.has(for_peer):
		return
	if kind == Support.INTERRUPT:
		if by == my_id() or is_bot(by):
			_support_credit(kind, by, for_peer)
		else:
			_support_credit.rpc_id(by, kind, by, for_peer)
		return
	_support_credit.rpc(kind, by, for_peer)


@rpc("authority", "call_local", "reliable")
func _support_credit(kind: int, by: int, for_peer: int) -> void:
	if not is_instance_valid(world):
		return
	var helper := local_player(by)
	var other := local_player(for_peer)
	var helper_name := str(roster.get(by, {}).get("name", "Teammate"))
	var other_name := str(roster.get(for_peer, {}).get("name", "teammate"))
	if helper:
		helper.note_support(kind, other_name)
	if other and kind == Support.SAVE:
		other.show_support("Saved by %s" % helper_name)


func report_guardian_save(guardian: int, victim: int) -> void:
	if pvp():
		return
	if is_host():
		_accept_guardian_save(guardian, victim)
	elif is_client():
		_report_guardian_save.rpc_id(1, guardian)


@rpc("any_peer", "reliable")
func _report_guardian_save(guardian: int) -> void:
	if is_host():
		_accept_guardian_save(guardian, multiplayer.get_remote_sender_id())


func _accept_guardian_save(guardian: int, victim: int) -> void:
	if not in_game or pvp() or not is_instance_valid(world) or guardian == victim:
		return
	if world.now < float(world._support_save_windows.get(victim, 0.0)):
		return
	var protector: Target = local_player(guardian)
	if protector == null:
		protector = avatar(guardian)
	var protected: Target = local_player(victim)
	if protected == null:
		protected = avatar(victim)
	if not is_instance_valid(protector) or not is_instance_valid(protected) or protected.dead:
		return
	var radius: float = protector.m("cover_radius") if protector is Player else (protector as Avatar).cover_radius
	if world.cover_of(protector) > 0.0 and protector.global_position.distance_to(protected.global_position) <= radius + 1.5:
		world._support_save_windows[victim] = world.now + 2.0
		credit_support(Support.SAVE, guardian, victim)


func share_hit(peer: int, amount: float) -> void:
	if is_bot(peer):
		if is_host():
			var pawn := local_player(peer)
			if pawn:
				pawn.take_shared(amount)
		else:
			_bot_share.rpc_id(1, peer, amount)
		return
	_share.rpc_id(peer, amount)


@rpc("any_peer", "reliable")
func _bot_share(peer: int, amount: float) -> void:
	share_hit(peer, amount)


@rpc("any_peer", "reliable")
func _share(amount: float) -> void:
	if world and is_instance_valid(world) and world.player:
		world.player.take_shared(amount)


## A friend's Apothecary: a moment nobody can hurt you, and some health back.
func guard_peer(peer: int, seconds: float, healing: float) -> void:
	if healing > 0.0 and multiplayer.get_remote_sender_id() == 0 and world and is_instance_valid(world) and world.acting() == world.player:
		world.show_heal_on_peer(peer, healing) # the one who heals sees how much (a relay for a bot does not)
	if is_bot(peer):
		if is_host():
			_guard_player(local_player(peer), seconds, healing)
		else:
			_bot_guard.rpc_id(1, peer, seconds, healing)
		return
	if peer == my_id():
		_guard_player(world.player, seconds, healing)
		return
	_guard.rpc_id(peer, seconds, healing)


@rpc("any_peer", "reliable")
func _bot_guard(peer: int, seconds: float, healing: float) -> void:
	guard_peer(peer, seconds, healing)


@rpc("any_peer", "reliable")
func _guard(seconds: float, healing: float) -> void:
	if world and is_instance_valid(world):
		_guard_player(world.player, seconds, healing)


func _guard_player(p: Player, seconds: float, healing: float) -> void:
	if p == null or p.dead:
		return
	p.guard_left = maxf(p.guard_left, seconds)
	if healing > 0.0:
		p.heal(healing)


func dome(at: Vector3, radius: float, seconds: float) -> void:
	_dome_fx.rpc(at, radius, seconds)


@rpc("any_peer", "reliable", "call_remote")
func _dome_fx(at: Vector3, radius: float, seconds: float) -> void:
	if world and is_instance_valid(world):
		world.fx_dome(at, radius, seconds)
		for ally: Ally in world.allies:
			if ally.remote_owner == 0 and not ally.dead and ally.global_position.distance_to(at - Vector3.UP * 0.5) <= radius:
				ally.guarded = maxf(ally.guarded, clampf(seconds, 0.0, 6.0))


func mist(at: Vector3, size: float) -> void:
	_mist_fx.rpc(at, size)


@rpc("any_peer", "unreliable", "call_remote")
func _mist_fx(at: Vector3, size: float) -> void:
	if world and is_instance_valid(world):
		world.fx_mist(at, size)


## A friend's horse close enough to climb on, with the seat behind them free.
func nearby_horse(at: Vector3) -> int:
	for peer: int in _avatars:
		var a: Avatar = _avatars[peer]
		if a.is_mounted() and not a.has_passenger and not is_foe(peer) and at.distance_to(a.global_position) < 3.5:
			return peer
	return 0


func ask_to_ride(peer: int) -> void:
	if is_bot(peer):
		if is_host(): _accept_bot_ride(my_id(), peer)
		else: _bot_ride_ask.rpc_id(1, peer)
	else:
		_ride_ask.rpc_id(peer)


@rpc("any_peer", "reliable")
func _ride_ask() -> void:
	var who := multiplayer.get_remote_sender_id()
	var p := world.player if world and is_instance_valid(world) else null
	var yes := p != null and p.is_riding() and p.passenger == 0
	if yes:
		p.passenger = who
		p.say("%s climbs on behind you" % roster.get(who, {}).get("name", "A friend"))
	_ride_answer.rpc_id(who, yes)


@rpc("any_peer", "reliable")
func _ride_answer(yes: bool) -> void:
	if yes and world and is_instance_valid(world) and world.player:
		world.player.ride_behind = multiplayer.get_remote_sender_id()
		world.player.say("Riding behind %s" % roster.get(world.player.ride_behind, {}).get("name", "a friend"))


func stop_riding(peer: int) -> void:
	if is_bot(peer):
		if is_host(): _clear_bot_seat(my_id(), peer)
		else: _bot_ride_stop.rpc_id(1, peer)
		return
	if _avatars.has(peer):
		_ride_stop.rpc_id(peer)


@rpc("any_peer", "reliable")
func _ride_stop() -> void:
	if world and is_instance_valid(world) and world.player and world.player.passenger == multiplayer.get_remote_sender_id():
		world.player.passenger = 0


func drop_passenger(peer: int) -> void:
	if peer == my_id() and world and world.player:
		world.player.ride_behind = 0
		return
	if _avatars.has(peer):
		_ride_end.rpc_id(peer)


@rpc("any_peer", "reliable")
func _ride_end() -> void:
	if world and is_instance_valid(world) and world.player and (world.player.ride_behind == multiplayer.get_remote_sender_id() or (multiplayer.get_remote_sender_id() == 1 and is_bot(world.player.ride_behind))):
		world.player.ride_behind = 0


## After a match, the host takes everyone still here back to the room, ready for another night.
func return_to_room() -> void:
	if not is_host():
		return
	for watcher: int in spectators.keys():
		_refused.rpc_id(watcher, "The match is over. Thanks for watching!")
	spectators.clear()
	_back_to_room.rpc()
	_back_to_room()


@rpc("authority", "reliable")
func _back_to_room() -> void:
	if spectating:
		leave("The match is over. Thanks for watching!")
		return
	in_game = false
	started_loading = false
	_over = false
	_dawn_ending = false
	last_winner = 0
	world = null
	_loaded.clear()
	_avatars.clear()
	_bots.clear()
	_stop_watching()
	spectate_cam = null
	_respawn_left = -1.0
	set_physics_process(false)
	for p: int in roster:
		roster[p]["score"] = 0
		roster[p]["deaths"] = 0
		roster[p]["lives"] = LIVES
	if is_host():
		multiplayer.multiplayer_peer.refuse_new_connections = false
		if way == Way.LOCAL and _beacon == null:
			_start_beacon()
		_share_lobby()
	back_in_room.emit()


func respawn_seconds() -> float:
	return _respawn_left


## For the list of players: how one of them is doing. {hp (0..1), down, out, back_in (seconds,
## or -1 when unknown)}. Another phone's countdown is worked out from when its player fell here.
func player_state(peer: int) -> Dictionary:
	var out := fog_rules() and lives_of(peer) <= 0 or world != null and is_instance_valid(world) and world.land != null and world.land.is_out(peer)
	if peer == my_id():
		var me := world.player if world else null
		if me == null:
			return {"hp": 1.0, "down": false, "out": out, "back_in": -1.0, "level": 1}
		return {"hp": clampf(me.hp / me.max_hp(), 0.0, 1.0), "down": me.dead, "out": out, "back_in": _respawn_left, "level": me.level}
	var a: Avatar = _avatars.get(peer)
	if a == null:
		return {"hp": 1.0, "down": false, "out": out, "back_in": -1.0, "level": 1}
	var back := -1.0
	if a.dead and not out and a.world:
		back = maxf(0.0, comes_back_in(peer) - (a.world.now - a.down_since))
	return {"hp": a.hp_fraction, "down": a.dead, "out": out, "back_in": back, "level": a.level}


## The results, as the host sees them.
func on_dawn_reached() -> void:
	if not is_host():
		return
	_dawn_ending = true
	match rules:
		Rules.CONQUEST:
			finish(world.astra_war.land.taken if world and world.astra_war else "Astravale is taken", "You took it together in %s.\n%s" % [Game.clock(world.director.elapsed if world else 0.0), score_lines()])
		Rules.COOP, Rules.FORT:
			if world and world.last_light:
				finish("The lighthouse burns!", "You brought the Lantern Barge to the Isle of Lamps together.\n" + score_lines())
			else:
				finish("Dawn!", "You survived the night together.\n" + score_lines())
		Rules.TEAMS:
			var totals := [0, 0]
			for p: int in roster:
				totals[int(roster[p]["team"])] += int(roster[p]["score"])
			var winner := "It is a draw"
			if totals[0] != totals[1]:
				winner = "Team %s wins" % ("Gold" if totals[0] > totals[1] else "Blue")
			finish("Dawn!", "%s, %d to %d.\n%s" % [winner, totals[0], totals[1], score_lines()])


func finish(title: String, line: String) -> void:
	if _over:
		return
	_over = true
	_finish.rpc(title, line, _dawn_ending)
	game_over.emit(title, line, _dawn_ending)


@rpc("authority", "reliable")
func _finish(title: String, line: String, reached_dawn: bool) -> void:
	_over = true
	_dawn_ending = reached_dawn
	game_over.emit(title, line, _dawn_ending)


func score_lines() -> String:
	var rows: Array = roster.keys()
	rows.sort_custom(func(a: int, b: int) -> bool: return int(roster[a]["score"]) > int(roster[b]["score"]))
	var out := PackedStringArray()
	for p: int in rows:
		out.append("%s: %d points, fell %d times" % [roster[p]["name"], roster[p]["score"], roster[p]["deaths"]])
	return "\n".join(out)


func team_colour(team: int) -> Color:
	return Color(0.95, 0.72, 0.2) if team == 0 else Color(0.35, 0.6, 1.0)


## The host serializes reservations, including simultaneous join/choice requests.
func class_slot_available(cls: String, peer: int) -> bool:
	if not ClassDefs.ALL.has(cls) or ClassDefs.disabled(cls):
		return false
	if is_bot(peer) and ClassDefs.ALL[cls].get("no_bots", false):
		return false
	if ClassDefs.ALL[cls].get("unique", false):
		for other: int in roster:
			if other != peer and roster[other]["class"] == cls:
				return false
	return true


var _command_ready := {} # host-only cooldowns, in this world's clock
var _paladin_ready := {}


func _commander_source(peer: int) -> Target:
	if not world or not is_instance_valid(world) or not roster.has(peer) or roster[peer]["class"] != "commander" or is_bot(peer):
		return null
	for target: Target in world.players:
		if world.peer_of(target) == peer and not target.dead:
			return target
	return null


func command_field(kind: String, at: Vector3, local_world: World = null) -> void:
	if not active():
		if local_world:
			var field := CommandField.new()
			local_world.add_child(field)
			field.setup(local_world, 1, kind, at)
			if kind == "gunner":
				local_world.director.show_banner("The Commander has called in an artillery barrage", 5.0)
	elif is_host():
		_accept_command_field(my_id(), kind, at)
	else:
		_request_command_field.rpc_id(1, kind, at)


@rpc("any_peer", "reliable")
func _request_command_field(kind: String, at: Vector3) -> void:
	if is_host():
		_accept_command_field(multiplayer.get_remote_sender_id(), kind, at)


func _accept_command_field(peer: int, kind: String, at: Vector3) -> void:
	var source := _commander_source(peer)
	if source == null or not kind in ["warlock", "gunner"] or not at.is_finite():
		return
	if absf(at.x) > world.half_size or absf(at.z) > world.half_size or world.now < float(_command_ready.get(peer, -1.0)):
		return
	_command_ready[peer] = world.now + CommanderKit.LAST_CD
	if kind == "warlock":
		at = source.global_position
	else:
		at.y = world.ground_at(at)
	_spawn_command_field.rpc(peer, kind, at)


@rpc("authority", "call_local", "reliable")
func _spawn_command_field(peer: int, kind: String, at: Vector3) -> void:
	if world == null or not is_instance_valid(world):
		return
	var field := CommandField.new()
	world.add_child(field)
	field.setup(world, peer, kind, at)
	if kind == "gunner":
		world.director.show_banner("The Commander has called in an artillery barrage", 5.0)


func command_rally(peer: int, radius: float, last: bool, local_world: World = null) -> void:
	if not active():
		if local_world:
			_apply_rally_player(local_world.player, last)
			local_world.fx_ring(local_world.player.global_position, radius, ClassDefs.color("commander"))
	elif is_host():
		_accept_rally(peer, radius, last)
	else:
		_request_rally.rpc_id(1, radius, last)


@rpc("any_peer", "reliable")
func _request_rally(radius: float, last: bool) -> void:
	if is_host():
		_accept_rally(multiplayer.get_remote_sender_id(), radius, last)


func _accept_rally(peer: int, radius: float, last: bool) -> void:
	var source := _commander_source(peer)
	if source == null or not is_finite(radius) or world.now < float(_command_ready.get(peer, -1.0)):
		return
	radius = clampf(radius, 0.0, 16.0)
	# Remote talent selections are local to their player; enforce the shortest legal trained cooldown.
	_command_ready[peer] = world.now + (CommanderKit.LAST_CD if last else CommanderKit.TRAINED_COMMAND_CD)
	world.fx_ring(source.global_position, radius, ClassDefs.color("commander"))
	blast_fx(source.global_position, radius, Color(0.85, 0.65, 0.25, 0.25))
	for target: Target in world.players:
		var other := world.peer_of(target)
		if other <= 0 or bots_foes(peer, other) or target.global_position.distance_to(source.global_position) > radius:
			continue
		if target is Player:
			_apply_rally_player(target, last)
		elif is_bot(other): # (it has no phone to be told on: LL-155)
			if _bots.has(other):
				if last and (_bots[other] as BotPlayer).pawn.dead and not (fog_rules() and lives_of(other) <= 0):
					(_bots[other] as BotPlayer).raised()
				_apply_rally_player((_bots[other] as BotPlayer).pawn, last)
		else:
			_receive_rally.rpc_id(other, last)


@rpc("authority", "reliable")
func _receive_rally(last: bool) -> void:
	if world and is_instance_valid(world):
		_apply_rally_player(world.player, last)


func _apply_rally_player(p: Player, last: bool) -> void:
	if p == null:
		return
	if last and p.dead:
		if fog_rules() and lives_of(p.net_id()) <= 0:
			return
		p.respawn(p.global_position)
		if p == world.player:
			_respawn_left = -1.0
			_stop_watching()
	if p.dead:
		return
	var duration := CommanderKit.LAST_RALLY_TIME if last else CommanderKit.RALLY_TIME
	p._act({"do": "buff", "key": "command_speed", "stat": "speed", "val": CommanderKit.RALLY_SPEED, "secs": duration}, {})
	if last:
		p.heal(35.0)
		p.guard_left = maxf(p.guard_left, 2.0)
		p._act({"do": "buff", "key": "command_melee", "stat": "melee_damage", "val": CommanderKit.LAST_RALLY_DAMAGE, "secs": duration}, {})
		p._act({"do": "buff", "key": "command_ranged", "stat": "ranged_damage", "val": CommanderKit.LAST_RALLY_DAMAGE, "secs": duration}, {})
		p._act({"do": "buff", "key": "command_spell", "stat": "spell_damage", "val": 0.2, "secs": duration}, {})
	p.say("Last Command!" if last else "Forward!")


func command_impact_visual(at: Vector3, radius: float, storm: bool) -> void:
	if is_host():
		_command_impact_visual.rpc(at, radius, storm)


@rpc("authority", "call_remote", "reliable")
func _command_impact_visual(at: Vector3, radius: float, storm: bool) -> void:
	if world and is_instance_valid(world):
		CommandField.visual_impact(world, at, radius, storm)


func feast_pips(event: int, at: Vector3, direction := Vector3.ZERO) -> void:
	if is_host():
		_feast_pips.rpc(event, at, direction)


@rpc("authority", "call_local", "reliable")
func _feast_pips(event: int, at: Vector3, direction: Vector3) -> void:
	if is_instance_valid(world):
		FeastPips.change(world, event, at, direction)


func break_feast_pips(at: Vector3, ranged: bool) -> void:
	if is_client():
		_break_feast_pips.rpc_id(1, at, ranged)


@rpc("any_peer", "reliable")
func _break_feast_pips(at: Vector3, ranged: bool) -> void:
	if not is_host() or not is_instance_valid(world) or world.map_id != "thalys" or not at.is_finite():
		return
	var who := avatar(multiplayer.get_remote_sender_id())
	if not is_instance_valid(who) or who.dead:
		return
	var patch := FeastPips.find(world, at)
	if patch and patch.baked and who.eye_position().distance_to(at) <= (155.0 if ranged else 8.0) and world.has_line_of_sight(who.eye_position(), at + Vector3.UP * 0.35):
		patch.shatter(who)


## The authority starts each warning; every phone applies the eventual hit to its own player only.
func mist_seal(at: Vector3, radius: float, eye: float, delay: float, damage: float, source: int, style := 0, yaw := 0.0) -> void:
	if is_host():
		_spawn_mist_seal.rpc(at, radius, eye, delay, damage, source, style, yaw)


## Every ring of one caster that has not landed yet, gone: its attack was broken (Zombie.break_rite).
func seals_broken(source: int) -> void:
	if is_host():
		_seals_broken.rpc(source)


@rpc("authority", "call_remote", "reliable")
func _seals_broken(source: int) -> void:
	if world and is_instance_valid(world):
		MistSeal.break_from(world, source, true)


@rpc("authority", "call_local", "reliable")
func _spawn_mist_seal(at: Vector3, radius: float, eye: float, delay: float, damage: float, source: int, style: int, yaw: float) -> void:
	if world and is_instance_valid(world):
		MistSeal.create(world, at, radius, eye, delay, damage, source, style, yaw)


@rpc("any_peer", "reliable")
func _bot_ride_ask(carrier: int) -> void:
	if is_host(): _accept_bot_ride(multiplayer.get_remote_sender_id(), carrier)

func _accept_bot_ride(who: int, carrier: int) -> void:
	var bot := local_player(carrier)
	var rider: Target = world.player if who == my_id() else avatar(who)
	var yes := bot != null and rider != null and not rider.dead and bot.is_riding() and bot.passenger == 0 and not bots_foes(who, carrier) and rider.global_position.distance_to(bot.global_position) < 3.5
	if yes: bot.passenger = who
	if who == my_id(): _bot_ride_answer(yes, carrier)
	else: _bot_ride_answer.rpc_id(who, yes, carrier)

@rpc("authority", "reliable")
func _bot_ride_answer(yes: bool, carrier: int) -> void:
	if yes and world and world.player: world.player.ride_behind = carrier

@rpc("any_peer", "reliable")
func _bot_ride_stop(carrier: int) -> void:
	if is_host(): _clear_bot_seat(multiplayer.get_remote_sender_id(), carrier)

func _clear_bot_seat(who: int, carrier: int) -> void:
	var bot := local_player(carrier)
	if bot and bot.passenger == who: bot.passenger = 0

## The Valleys' camp falls to the mist on every phone at once.
func camp_falls(centre: Vector3, radius: float) -> void:
	if is_host(): _camp_falls.rpc(centre, radius)

@rpc("authority", "call_local", "reliable")
func _camp_falls(centre: Vector3, radius: float) -> void:
	if world and is_instance_valid(world) and radius > 0.0 and radius < 60.0:
		world.fall_camp(centre, radius)

func start_mist_storm(island: int) -> void:
	if is_host(): _mist_storm_start.rpc(island)

@rpc("authority", "call_local", "reliable")
func _mist_storm_start(island: int) -> void:
	if world and is_instance_valid(world) and island >= -1 and island < 9:
		MistStorm.create(world, maxi(0, island), island == -1)


var _last_command_voice := -10.0

func command_voice(peer: int) -> void:
	if not active(): return
	if is_host(): _relay_command_voice(peer)
	else: _ask_command_voice.rpc_id(1)

@rpc("any_peer", "reliable")
func _ask_command_voice() -> void:
	if is_host(): _relay_command_voice(multiplayer.get_remote_sender_id())

func _relay_command_voice(peer: int) -> void:
	var source := _commander_source(peer)
	var now := Time.get_ticks_msec() / 1000.0
	if source == null or now - _last_command_voice < 2.0: return
	_last_command_voice = now
	_command_voice.rpc(peer, source.global_position)

@rpc("authority", "call_remote", "reliable")
func _command_voice(peer: int, at: Vector3) -> void:
	if peer != my_id() and world and world.player:
		Sfx.play_at("command", at, world.player.global_position, -1.0, 0.1)


func protect_peer(peer: int, seconds: float, healing: float) -> void:
	if peer == my_id() or (is_host() and is_bot(peer)):
		_protect_player(local_player(peer), seconds, healing)
	elif is_bot(peer): _bot_protect.rpc_id(1, peer, seconds, healing)
	else: _protect.rpc_id(peer, seconds, healing)

@rpc("any_peer", "reliable")
func _bot_protect(peer: int, seconds: float, healing: float) -> void:
	if is_host() and is_bot(peer): _protect_player(local_player(peer), seconds, healing)

@rpc("any_peer", "reliable")
func _protect(seconds: float, healing: float) -> void:
	if world and is_instance_valid(world): _protect_player(world.player, seconds, healing)

func _protect_player(p: Player, seconds: float, healing: float) -> void:
	if p == null or p.dead: return
	p.dome_left = maxf(p.dome_left, clampf(seconds, 0, 6))
	if healing > 0: p.heal(minf(healing, 30))


func heavy_visual(kind: int, at: Vector3, direction: Vector3, radius: float) -> void:
	_heavy_visual.rpc(kind, at, direction, radius)

@rpc("any_peer", "unreliable", "call_remote")
func _heavy_visual(kind: int, at: Vector3, direction: Vector3, radius: float) -> void:
	if world and is_instance_valid(world) and kind >= 0 and kind <= 2 and at.is_finite() and direction.is_finite() and is_finite(radius):
		HeavyWave.spawn_visual(world, kind, at, direction, clampf(radius, 0.1, 12.0))

func heavy_mend(at: Vector3, radius: float, healing: float, owner: int) -> void:
	_heavy_mend.rpc(at, radius, healing, owner)

@rpc("any_peer", "reliable", "call_remote")
func _heavy_mend(at: Vector3, radius: float, healing: float, owner: int) -> void:
	var sender := multiplayer.get_remote_sender_id()
	if owner != sender and not (sender == 1 and is_bot(owner)): return
	if world and is_instance_valid(world) and at.is_finite() and is_finite(radius) and is_finite(healing):
		HeavyArts.mend_summons(world, owner, at, clampf(radius, 0.0, 10.0), clampf(healing, 0.0, 50.0))


func capstone_fx(kind: String, from: Vector3, to: Vector3) -> void:
	_capstone_fx.rpc(kind, from, to)


@rpc("any_peer", "unreliable_ordered", "call_remote")
func _capstone_fx(kind: String, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player) or not CapstoneLook.CUES.has(kind):
		return
	if not from.is_finite() or not to.is_finite() or from.distance_squared_to(to) > 160000.0:
		return
	if from.distance_squared_to(world.player.global_position) > 6400.0 and to.distance_squared_to(world.player.global_position) > 6400.0:
		return
	CapstoneLook.render(world, kind, from, to, true)


func adjust_command_field(w: World, at: Vector3) -> void:
	if not active():
		_adjust_artillery_here(w, 1, at)
	elif is_host():
		_accept_artillery_adjust(my_id(), at)
	else:
		_request_artillery_adjust.rpc_id(1, at)


@rpc("any_peer", "reliable", "call_remote")
func _request_artillery_adjust(at: Vector3) -> void:
	if is_host():
		_accept_artillery_adjust(multiplayer.get_remote_sender_id(), at)


func _accept_artillery_adjust(peer: int, at: Vector3) -> void:
	var source := _commander_source(peer)
	if source and at.is_finite() and absf(at.x) <= world.half_size and absf(at.z) <= world.half_size and at.distance_to(source.global_position) <= 56.0:
		_adjust_artillery.rpc(peer, at)


@rpc("authority", "reliable", "call_local")
func _adjust_artillery(peer: int, at: Vector3) -> void:
	if is_instance_valid(world):
		_adjust_artillery_here(world, peer, at)


func _adjust_artillery_here(w: World, peer: int, at: Vector3) -> void:
	for node: Node in w.get_children():
		if node is CommandField and node.peer == peer and node.kind == "gunner":
			node.correct(at)


func paladin_rescue(peer: int) -> void:
	if is_host():
		_accept_paladin_rescue(my_id(), peer)
	else:
		_request_paladin_rescue.rpc_id(1, peer)


@rpc("any_peer", "reliable", "call_remote")
func _request_paladin_rescue(peer: int) -> void:
	if is_host():
		_accept_paladin_rescue(multiplayer.get_remote_sender_id(), peer)


func _accept_paladin_rescue(by: int, peer: int) -> void:
	if pvp() or not is_instance_valid(world) or by == peer:
		return
	var mount: Target = local_player(by)
	if mount == null:
		mount = avatar(by)
	var fallen: Target = local_player(peer)
	if fallen == null:
		fallen = avatar(peer)
	if not mount or mount.dead or not fallen or not fallen.dead or mount.global_position.distance_to(fallen.global_position) > 4.0:
		return
	if str(roster.get(by, {}).get("class", "")) != "chivalry" or world.now < float(_paladin_ready.get(by, -1.0)):
		return
	if mount is Player and (not mount.is_riding() or not ProfessionCapstone.owns(mount, "paladin")):
		return
	if mount is Avatar and not mount.is_mounted():
		return
	_paladin_ready[by] = world.now + 12.0
	if peer == my_id():
		_receive_paladin_rescue()
	elif is_bot(peer):
		if _bots.has(peer):
			(_bots[peer] as BotPlayer).raised(float(ProfessionCapstone.TUNING["paladin"]["rescue_hp"]))
	else:
		_receive_paladin_rescue.rpc_id(peer)


@rpc("authority", "reliable", "call_remote")
func _receive_paladin_rescue() -> void:
	if is_instance_valid(world) and is_instance_valid(world.player) and world.player.dead:
		_respawn_left = -1.0
		_stop_watching()
		world.player.respawn(world.player.global_position)
		world.player.hp = minf(float(ProfessionCapstone.TUNING["paladin"]["rescue_hp"]), world.player.max_hp())
