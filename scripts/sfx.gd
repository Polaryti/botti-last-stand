extends Node
## Small fixed pool of non-positional players. Distance is faked with volume,
## which is much cheaper on phones than many 3D audio sources.

const NAMES := [
	# The Magitechian (tools/make_magitech_audio.py)
	"spark_shot", "gauntlet", "coil_lance", "scatter_horn", "disc", "lens", "spark_bounce", "spark_burst", "saw_cut", "coil_set", "discharge", "relay", "overload", "well", "fit", "synergy",
	"feast_bake", "feast_shatter", "kraken_strain", "bell", "blast", "block", "bow", "burn", "chime", "creak", "crossbow", "crow", "eat", "empty",
	"familiar", "fireball", "gallop", "gargoyle", "hammer", "howl", "banshee", "jump_a", "land", "leaper", "level",
	"mimic", "pickup", "potion", "rooster", "spell", "thunder", "thunder_far", "thunk", "trap", "ui_choose", "ui_click",
	"weapon_change", "wolf", "wraith",
	# Beyond the Mists (tools/make_beyond_audio.py)
	"heavy_swing", "cleave", "chakram_throw", "chakram_hit", "vanish", "steal", "nightfall", "dagger_fan",
	"beacon_plant", "waygate", "starlight", "falling_star", "unearth", "bolas_throw", "bolas_wrap",
	"bear_roar", "bear_maul", "eagle_cry", "shapeshift", "quake_warning", "earth_slam", "mist_blink", "storm_call", "fire_warning",
	"fire_breath", "wyvern_roar", "boulder_throw", "boulder_impact", "revenant_roar", "stone_grind", "woods_chatter", "mist_muster", "portal_wound",
	# Their hurts, deaths and the rest of their voices
	"bear_hurt", "bear_death", "claw_swipe", "eagle_hurt", "eagle_death", "wing_flap", "wyvern_hurt", "wyvern_death", "stag_call", "stag_hurt", "beast_growl", "shapeshifter_death", "stone_hit", "stone_crumble", "revenant_death", "mist_hurt", "mist_dissipate", "storm_hurt", "storm_burst", "woods_hurt", "woods_death",
	# An Ice wyvern's breath
	"frost_warning", "frost_burst",
	# The Shapeshifter's owl and boar
	"owl_screech", "boar_snort",
	# Each land senses the dawn in its own voice (the last two minutes)
	"dawn_mists", "dawn_valleys", "dawn_bastion",
	# The Commander's battle cry
	"command",
	# The bosses of Beyond the Mists enter to the soundtrack's bells (tools/make_boss_bells.py)
	"boss_bells_revenant", "boss_bells_wyvern", "boss_bells_regent",
	# The Sunken Crown (tools/make_sunken_audio.py): the weapons of Vael
	"cutlass_swing", "hook_swing", "hook_catch", "harpoon_throw", "harpoon_hit", "harpoon_reel", "flare_shot", "flare_burst",
	"anchor_heave", "anchor_slam", "oar_sweep",
	# Port Vael: the Mist Tide and the drowned
	"tide_bell", "tide_in", "tide_out", "salvage", "dawn_vael", "drowned_moan", "drowned_hurt", "drowned_death", "brute_hurt", "brute_death",
	"hound_snarl", "hound_bite", "hound_death", "jelly_sting", "jelly_hum", "jelly_burst", "angler_rise", "angler_bite", "angler_death",
	# The drowned court: Sirens, the Press Gang, Tide Witches, the Harbourmaster, the Lighthouse Keeper, the
	# Kraken's arms, the Hollow Sovereign and his crown
	"siren_song", "siren_hum", "siren_shriek", "siren_death", "press_shout", "net_throw", "net_land", "witch_call", "witch_death",
	"chain_rattle", "hook_throw", "harbour_bell", "harbour_growl", "lamp_throw", "lamp_smash", "lamp_flare", "lamp_blaze", "keeper_laugh", "keeper_hurt",
	"kraken_rise", "kraken_slam", "kraken_hurt", "kraken_death", "wave_rise", "wave_crash", "crown_toll", "crown_fall", "crown_take",
	"kraken_emerge", "kraken_roar", "kraken_ink", "kraken_whirlpool", "kraken_end", "boss_bells_kraken",
	"sovereign_decree", "sovereign_voice", "sovereign_hurt", "sovereign_death", "boss_bells_sovereign",
	# Last Light: the Leviathan of the Mists, a waystation's brazier, the lighthouse lit again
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
	"boss_bells_pelagros", "beater_rattle", "beater_clatter", "beater_drive", "beater_hurt", "beater_death", "springbough_creak", "springbough_snap", "springbough_lash", "springbough_hurt", "springbough_death", "glowcap_shuffle", "glowcap_swell", "glowcap_puff", "glowcap_burst", "glowcap_hurt", "glowcap_death", "pipburst_tell", "pipburst_pop", "pipburst_hurt", "ovenback_tell", "ovenback_crash", "ovenback_hurt", "pepperwing_tell", "pepperwing_blast", "pepperwing_hurt",
	"pelagros_arrive", "pelagros_charge", "pelagros_crash", "pelagros_fall", "feast_bless",
	"alq_voice", "alq_roar", "alq_hurt", "alq_death", "alq_shatter", "alq_gather", "alq_nova", "alq_change", "alq_shard", "alq_lance", "boss_bells_alquimelea",
	"censer_swing", "censer_ready", "censer_release", "repeater_shot", "greataxe_swing", "ascend_leap", "ascend_crash", "deicide_strike", "rite_break", "elixir_drink", "change_end", "honeycomb_hum", "honey_forage", "flask_drink", "flask_sour",
	"hunted_rumble", "hunted_birds", "hunted_call", "hunted_gallop", "hunted_trample",
	"master_voice", "master_hurt", "master_death", "master_horn", "master_spear_draw", "master_spear_hit", "master_bolas_whirl", "master_bolas_wrap", "master_arrives",
	"venadora_voice", "venadora_hurt", "venadora_death", "venadora_draw", "venadora_arrows", "venadora_snort", "venadora_charge", "venadora_tree", "venadora_snare", "venadora_roots", "venadora_call_rise", "venadora_call", "venadora_sink", "venadora_pounce", "venadora_strike", "venadora_flee", "venadora_heal", "boss_bells_venadora",
	"thrall_inhale", "thrall_bugle", "thrall_voice", "thrall_hurt", "thrall_death",
	"sow_grunt", "sow_warn", "sow_charge", "sow_gore", "sow_tree", "sow_hurt", "sow_death",
	"tuskling_squeak", "tuskling_root", "tuskling_nip", "tuskling_hurt", "tuskling_death", "thicket_torn",
	"tick_quest", "tick_drop", "tick_latch", "tick_burn", "tick_hurt", "tick_death",
	"hart_alarm", "hart_flee", "hart_voice", "hart_hurt", "hart_death", "hart_slain",
	"pack_horn", "pack_brought_down", "turned_hunt", "trophy_take", "trophy_hang", "hall_open", "recurve_shot", "quarry_mark", "mantle_hide", "spear_braced", "dawn_selvaria", "wade_a", "wade_b",
	"vhound_bay", "vhound_snarl", "vhound_bite", "vhound_hurt", "vhound_death", "nightowl_hoot", "nightowl_screech", "nightowl_hurt", "nightowl_death",
	"sarcher_draw", "sarcher_loose", "sarcher_voice", "sarcher_hurt", "sarcher_death",
	"campana_toll", "beam_draw", "beam_burn", "astra_bridge", "astra_bridge_out", "porcelain_tick", "porcelain_hurt", "porcelain_break", "warden_voice", "guardian_wake", "ward_hit", "ward_break", "ward_wave", "wardstone_hurt", "wardstone_break", "ward_hum", "lumen_voice", "glasswing_call", "glasswing_break", "prism_split", "prism_voice", "cantor_song", "cantor_voice", "colossus_rise", "colossus_groan", "colossus_hurt", "colossus_break", "skyray_call", "skyray_hurt", "skyray_death", "rune_hammer", "crystal_burst", "war_horn", "region_taken", "region_lost", "astra_won", "astrarch_voice", "astrarch_hurt", "astrarch_dash", "astrarch_end", "stars_fall", "star_strike", "star_nova", "planet_fall", "sky_lean", "boss_bells_astrarch", "glaive_swing", "glaive_crescent", "hoop_shot", "campana_peal", "campana_muffled", "campana_ring_rope", "great_peal", "dawn_campanara", "broadside_fire", "campana_shell", "airship_drone", "armada_volley", "armada_muster", "grenade_burst", "ship_crash", "flagship_horn", "swivel_shot", "canopy_open", "ladder_grab", "silencer_climb", "silencer_thud", "silencer_voice", "silencer_hurt", "silencer_death", "raider_glide", "raider_voice", "raider_hurt", "raider_death", "ram_roll", "ram_crash", "ram_hurt", "ram_death", "ram_voice", "blunderbuss_shot", "rocket_launch", "rocket_burst", "handbell_ring", "halberd_ring", "clockroom_open", "star_mortar", "mist_pipe", "storm_harp",
	"great_gun", "ice_crack", "ice_break", "ice_knit", "ice_splash", "ice_hit", "ice_shatter", "frozen_voice", "frozen_hurt", "frozen_death", "steppe_voice", "draugr_voice", "horn_legion", "horn_steppe", "horn_north", "horn_winter", "rope_throw", "rope_cut", "blizzard", "mammoth_call", "mammoth_step", "mammoth_hurt", "mammoth_death", "giant_grunt", "giant_hurt", "giant_death", "borer_rise", "borer_drill", "borer_hurt", "borer_death", "winter_king_voice", "winter_king_call", "winter_king_hurt", "winter_king_death", "dawn_gelmar", "clock_turn", "clock_warning", "deed_done", "deed_work", "sluice_open", "crypt_bar", "mirror_burn", "sand_voice", "sand_hurt", "sand_fall", "sand_rise", "scorpion_click", "scorpion_strike", "scorpion_hurt", "scorpion_death", "mirage_voice", "mirage_split", "mirage_hurt", "mirage_death", "lampguard_voice", "lampguard_alarm", "lampguard_hurt", "lampguard_death", "astrologer_voice", "astrologer_ring", "astrologer_death", "hour_eater_voice", "hour_eater_bite", "hour_eater_hurt", "hour_eater_death", "queen_voice", "queen_hurt", "queen_dash", "queen_rise", "queen_slam", "queen_break", "queen_death", "dawn_alhora", "boss_bells_queen", "armada_land",
	# Rodamón: the beast, the Drovers and what lives along its roads (tools/make_rodamon_audio.py)
	"beast_step", "beast_call", "beast_pain", "beast_mourn", "beast_eats", "beast_stamp", "beast_horn", "beast_gong", "bale", "horn_drovers", "plank_drop", "plank_crash", "herd_run", "herd_crash", "chained_call", "chain_break", "beasts_free", "dawn_rodamon", "drover_voice", "drover_hurt", "drover_death", "raider_whoop", "baron_voice", "baron_hurt", "baron_death", "mistress_voice", "mistress_hurt", "mistress_death", "ram_bleat", "mram_hurt", "mram_death", "ram_charge", "ibex_voice", "ibex_hurt", "ibex_death", "mudback_growl", "mudback_spit", "mud_land", "mudback_hurt", "mudback_death", "marrow_snarl", "marrow_hurt", "marrow_death", "bull_voice", "bull_charge", "bull_hurt", "bull_death", "vulture_voice", "vulture_scream", "vulture_wings", "vulture_hurt", "vulture_death", "great_voice", "great_hurt", "great_death",
	# Endins: clay that wakes, the eyelid, the Lidkeeper (tools/make_endins_audio.py)
	"clay_tick", "clay_hurt", "clay_break", "sleeper_voice", "sleeper_wake", "sleeper_stone", "lamp_voice", "lamp_dark", "reaper_voice", "reaper_whirl", "runner_voice", "runner_hurt", "heron_call", "heron_break", "millstone_voice", "millstone_roll", "sunstone_hum", "sunstone_hurt", "sunstone_break", "eyelid_turn", "eyelid_shut", "day_beam", "endins_won", "lidkeeper_voice", "lidkeeper_hurt", "lidkeeper_stone", "lidkeeper_dash", "lidkeeper_plates", "lidkeeper_death", "boss_bells_lidkeeper",
	# Titella: the troupe, the threads and the stage (tools/make_titella_audio.py).
	"puppet_tick", "puppet_voice", "puppet_hurt", "puppet_break", "nut_crack", "harlequin_bells", "ballerina_key", "ballerina_turn", "troupe_raise", "thread_zip", "thread_swap", "thread_cut", "tangle_drop", "tangle_pull", "needle_throw", "puppeteer_laugh", "puppeteer_hurt", "knot_creak", "knot_hurt", "knot_snap", "cross_falls", "cross_crash", "limelight", "footlight_out", "footlight_on", "scissors_ring", "scissors_snip", "bag_lands", "scene_dark", "scene_bags", "scene_encore", "curtain",
	# Tornada: the Ferrals, their machines and the hole in the sky (tools/make_tornada_audio.py).
	"hyena_laugh", "hyena_hurt", "hyena_death", "boar_voice", "hare_voice", "hare_cock", "hare_shot", "badger_voice", "badger_build", "weasel_squeak", "weasel_fuse", "ox_bellow", "ox_charge", "rook_call", "gun_burst", "pylon_hum", "pylon_break", "iron_hurt", "machine_break", "ferral_clank", "ferral_hurt", "ferral_death", "steam_hiss", "steam_burst", "crawler_run", "crawler_shell", "mistress_voice", "mistress_cannon", "mistress_death", "karrag_voice", "karrag_hammer", "karrag_steam", "karrag_hurt", "karrag_death", "boss_bells_karrag", "bomb_lob", "bomb_blast", "shell_whistle", "shell_blast", "boiler_break", "horn_ferrals", "train_whistle", "portal_tear", "portal_shut", "tram_bell", "tornada_won",
	# How each night ends (tools/make_ending_audio.py).
	"won_village", "won_fort", "won_mists", "won_mesenlla", "won_bastion", "won_vael", "won_fontanova", "won_thalys", "won_selvaria", "won_gelmar", "won_alhora", "won_rodamon", "won_titella", "won_lantern_road"]
const VARIANTS := {"groan": ["groan_a", "groan_b", "groan_c", "groan_d"], "attack": ["attack_a", "attack_b"],
	"zombie_hurt": ["zombie_hurt_a", "zombie_hurt_b"], "zombie_death": ["zombie_death_a", "zombie_death_b"],
	"hurt": ["hurt_a", "hurt_b"], "swing": ["swing_a", "swing_b", "swing_c"], "hit": ["hit_a", "hit_b"],
	"clang": ["clang", "clang_b"], "step": ["step_a", "step_b", "step_c"], "wade": ["wade_a", "wade_b"]}
const POOL := 14
## Each place has its own music, in three stems that stay in step: calm, hunted and dawn.
## The menu has one theme of its own.
const MUSIC_SETS := {
	"village": ["night", "hunted", "dawn"],
	"mists": ["mists_night", "mists_hunted", "mists_dawn"],
	"fort": ["fort_night", "fort_hunted", "fort_dawn"],
	"mesenlla": ["mesenlla_night", "mesenlla_hunted", "mesenlla_dawn"],
	"bastion": ["bastion_night", "bastion_hunted", "bastion_dawn"],
	"vael": ["vael_night", "vael_hunted", "vael_dawn"],
	"fontanova": ["fonta_night", "fonta_hunted", "fonta_dawn"],
	"thalys": ["fonta_night", "fort_hunted", "fonta_dawn"],
	"selvaria": ["selva_night", "selva_hunted", "selva_dawn"],
	"astravale": ["astra_night", "astra_hunted", "astra_dawn"],
	"gelmar": ["gelmar_night", "gelmar_hunted", "gelmar_dawn"],
	"alhora": ["alhora_night", "alhora_hunted", "alhora_dawn"],
	"rodamon": ["rodamon_night", "rodamon_hunted", "rodamon_dawn"],
	"endins": ["endins_night", "endins_hunted", "endins_day"], # (its last stem is its day: World says whose half one is in)
	"titella": ["titella_night", "titella_hunted", "titella_dawn"], # a music box, and the waltz it remembers
	"tornada": ["tornada_night", "tornada_hunted", "tornada_dawn"], # an anthem and a tread, one against the other
	"campanara": ["campana_night", "campana_hunted", "campana_dawn"],
	"lantern": ["lantern_night", "lantern_hunted", "lantern_dawn"],
	"menu": ["conquest_title", "", ""],
}
const MUSIC_BUS := "Music"
const SOUND_BUS := "Sounds"
## What fades has a mixing channel of its own, and it is the channel that fades. A sound's own volume is never
## touched while it plays: Godot 4.7 then swaps a record that its sound thread may be reading, and frees it a
## frame or two later, which closes the game (LL-105).
const FADING := {"MusicCalm": MUSIC_BUS, "MusicHunted": MUSIC_BUS, "MusicDawn": MUSIC_BUS, "Ambient": SOUND_BUS, "Rain": SOUND_BUS,
	"Wind": SOUND_BUS, "Battle": SOUND_BUS, "Falls": SOUND_BUS}
const STEMS := ["MusicCalm", "MusicHunted", "MusicDawn"]
const HUSH := -60.0

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}
var _ambient: AudioStreamPlayer
var _entrance: AudioStreamPlayer
var _entrance_duck := 0.0
var _music: Array[AudioStreamPlayer] = []
var _targets := [-2.0, -60.0, -60.0] # calm, hunted, dawn
var _music_on := false
var music_set := "village"
var _music_cache := {} # set -> its three streams, loaded once
var _rain: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _wind_target := -60.0
var _rain_target := -60.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_buses()
	if ResourceLoader.exists(SoundPack.FILE):
		_streams = (load(SoundPack.FILE) as SoundPack).sounds.duplicate()
	for n in SoundPack.names():
		if not _streams.has(n): # made and not packed yet (the features suite asks for it)
			_streams[n] = load(SoundPack.ORIGINAL % n)
	for kind in ["warning", "burst", "regent"]:
		_streams["mist_" + kind] = _mist_sound(kind)
	for sound in ["warning", "fall", "impact"]:
		_streams["artillery_" + sound] = _artillery_sound(sound)
	for kind: String in ["metal", "spring", "blade", "bell", "wood", "impact", "glass", "storm", "cloth", "lance"]:
		_streams["capstone_" + kind] = _capstone_sound(kind)
	_music = [_stem("night", 0), _stem("hunted", 1), _stem("dawn", 2)]
	_music_cache["village"] = _music.map(func(p: AudioStreamPlayer) -> AudioStream: return p.stream)
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = SOUND_BUS
		add_child(p)
		_players.append(p)
	var loop: AudioStreamOggVorbis = load("res://assets/loops/night.ogg")
	loop.loop = true
	_entrance = AudioStreamPlayer.new()
	_entrance.bus = SOUND_BUS
	add_child(_entrance)
	_ambient = AudioStreamPlayer.new()
	_ambient.stream = loop
	level("Ambient", -14.0)
	_ambient.bus = "Ambient"
	add_child(_ambient)


## Separate volumes for music and sounds, and a limiter so a loud moment cannot clip the speaker.
func _build_buses() -> void:
	for bus: String in [MUSIC_BUS, SOUND_BUS] + FADING.keys():
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus)
		AudioServer.set_bus_send(i, FADING.get(bus, "Master"))
		if FADING.has(bus):
			AudioServer.set_bus_volume_db(i, HUSH)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	apply_volumes()


func apply_volumes() -> void:
	_set_bus(MUSIC_BUS, Game.music_volume)
	_set_bus(SOUND_BUS, Game.sound_volume)


## Stop playback before teardown, so audio-thread playback objects can release their streams.
func stop_all() -> void:
	_music_on = false
	_rain_target = -60.0
	for child in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()


func _exit_tree() -> void:
	stop_all()


func _set_bus(bus: String, linear: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, linear <= 0.01)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(linear, 0.01)))


## How loud a fading channel is (FADING).
func level(channel: String, db: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(channel), db)


func level_of(channel: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(channel))


func _stem(stem: String, i: int) -> AudioStreamPlayer:
	var loop: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % stem)
	loop.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = loop
	p.bus = STEMS[i]
	add_child(p)
	return p


func music_is_playing() -> bool:
	return _music_on and _music.all(func(p: AudioStreamPlayer) -> bool: return p.playing or p.stream == null)


## Changes to another place's music. Its stems start together, from the top.
func use_music(which: String) -> void:
	if which == music_set or not MUSIC_SETS.has(which):
		return
	if not _music_cache.has(which):
		var streams: Array = []
		for stem: String in MUSIC_SETS[which]:
			var path := "res://assets/music/%s.ogg" % stem
			if stem != "" and ResourceLoader.exists(path):
				var loop: AudioStreamOggVorbis = load(path)
				loop.loop = true
				streams.append(loop)
			else:
				streams.append(null)
		if streams[0] == null:
			return # not made yet: keep what is playing
		_music_cache[which] = streams
	music_set = which
	var streams: Array = _music_cache[which]
	for i in _music.size():
		_music[i].stop()
		_music[i].stream = streams[i]
		# Only the calm stem may start loud: the others fade in when the night asks for them.
		if i > 0:
			level(STEMS[i], HUSH)
	if _music_on:
		for p in _music:
			if p.stream:
				p.play()


func ambient(on: bool) -> void:
	if on and not _ambient.playing:
		_ambient.play()
	elif not on:
		_ambient.stop()
	if on and not _music_on:
		_music_on = true
		for p in _music:
			if p.stream:
				p.play()


## A steady loop while it rains. The volume changes smoothly, so walking indoors sounds right.
func rain(on: bool, volume_db: float) -> void:
	if on and _rain == null:
		var loop: AudioStreamOggVorbis = load("res://assets/loops/rain.ogg")
		loop.loop = true
		_rain = AudioStreamPlayer.new()
		_rain.stream = loop
		_rain.bus = "Rain"
		level("Rain", -40.0)
		add_child(_rain)
	if _rain == null:
		return
	_rain_target = volume_db if on else -60.0
	if on and not _rain.playing:
		_rain.play()


## A windy night's breeze, looping, faded in and out like the rain.
func wind(on: bool, volume_db: float) -> void:
	if on and _wind == null:
		var loop: AudioStreamOggVorbis = load("res://assets/loops/wind_breeze.ogg")
		loop.loop = true
		_wind = AudioStreamPlayer.new()
		_wind.stream = loop
		_wind.bus = "Wind"
		level("Wind", -40.0)
		add_child(_wind)
	if _wind == null:
		return
	_wind_target = volume_db if on else -60.0
	if on and not _wind.playing:
		_wind.play()


## Hunted fades in the drums, dawn fades in the warm stem. The world calls this a few times a second.
func set_mood(hunted: float, dawn: float) -> void:
	var calm := 1.0 - dawn
	_targets[0] = linear_to_db(maxf(0.001, 0.82 * calm * (1.0 - hunted * 0.85)))
	_targets[1] = linear_to_db(maxf(0.001, 0.8 * hunted * calm))
	_targets[2] = linear_to_db(maxf(0.001, 0.82 * dawn))
	level("Ambient", lerpf(-16.0, -30.0, dawn))


func _process(delta: float) -> void:
	SharedLook.pass_time(delta)
	var duck := 14.0 if _entrance.playing else 0.0
	_entrance_duck = move_toward(_entrance_duck, duck, delta * (85.0 if duck > 0.0 else 12.0))
	for i in _music.size():
		var want: float = _targets[i] - _entrance_duck
		var now := level_of(STEMS[i])
		if not is_equal_approx(now, want):
			level(STEMS[i], move_toward(now, want, delta * (65.0 if _entrance.playing else 14.0)))
	if _rain and _rain.playing:
		level("Rain", move_toward(level_of("Rain"), _rain_target, delta * 24.0))
		if level_of("Rain") <= -59.0 and _rain_target <= -59.0:
			_rain.stop()
	if _wind and _wind.playing:
		level("Wind", move_toward(level_of("Wind"), _wind_target, delta * 12.0))
		if level_of("Wind") <= -59.0 and _wind_target <= -59.0:
			_wind.stop()


## A musical cue uses its own voice so the siege noise cannot cut it off.
func play_entrance(sound: String) -> void:
	_entrance.stream = _streams[sound]
	_entrance.play()


## min_gap keeps a horde from machine-gunning the same sample.
func play(sound: String, volume_db := 0.0, pitch := 1.0, min_gap := 0.03) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(sound, -10.0)) < min_gap:
		return
	_last[sound] = now
	var name := sound
	if VARIANTS.has(sound):
		var list: Array = VARIANTS[sound]
		name = list[randi() % list.size()]
	# Prefer a silent voice, so a long sound like the bell is not cut off by footsteps.
	var p := _players[_next]
	for i in POOL:
		var candidate := _players[(_next + i) % POOL]
		if not candidate.playing:
			p = candidate
			_next = (_next + i) % POOL
			break
	_next = (_next + 1) % POOL
	p.stream = _streams[name] # (this silences whatever it was playing: only then may its volume change, LL-105)
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.play()


func play_at(sound: String, pos: Vector3, listener: Vector3, volume_db := 0.0, min_gap := 0.08) -> void:
	var d := pos.distance_to(listener)
	if d > 38.0:
		return
	play(sound, volume_db - d * 0.55, 1.0, min_gap)


func _artillery_sound(kind: String) -> AudioStreamWAV:
	const RATE := 16000
	var duration := 1.8 if kind == "impact" else (1.1 if kind == "warning" else 0.35)
	var count := int(RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 641
	var rumble := 0.0
	for i in count:
		var t := float(i) / RATE
		var x := t / duration
		var value := 0.0
		if kind == "impact":
			rumble = lerpf(rumble, rng.randf_range(-1, 1), 0.18)
			value = (rumble * 1.8 + sin(TAU * (70.0 * t - 12.0 * t * t)) * 0.4) * exp(-t * 3.0) * minf(t * 250, 1.0)
		elif kind == "fall":
			value = sin(TAU * (1500.0 * t - 1000.0 * t * t)) * sin(PI * x) * 0.22
		else:
			value = (sin(TAU * 195 * t) + 0.3 * sin(TAU * 390 * t)) * sin(PI * x) * (0.35 + 0.15 * sin(TAU * 5 * t))
		data.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream


## Original mist cues: a rising glass note, a hollow impact and the Regent's low chord.
func _mist_sound(kind: String) -> AudioStreamWAV:
	const RATE := 16000
	var duration := 1.8 if kind == "regent" else 1.2 if kind == "warning" else 0.65
	var count := int(duration * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8931
	var air := 0.0
	for i in count:
		var t := float(i) / RATE
		var x := t / duration
		var envelope := sin(PI * x) * minf(t * 25.0, 1.0)
		air = lerpf(air, rng.randf_range(-1.0, 1.0), 0.06)
		var phase := TAU * (420.0 * t + 90.0 * t * t)
		var tone := sin(phase) * 0.2 + sin(phase * 1.502) * 0.11
		if kind == "burst":
			tone = sin(TAU * (115.0 * t - 55.0 * t * t)) * 0.34 + air * 0.55
		elif kind == "regent":
			tone = sin(TAU * 73.4 * t) * 0.22 + sin(TAU * 110.0 * t) * 0.15 + sin(TAU * 155.6 * t) * 0.12 + air * 0.1
		data.encode_s16(i * 2, int(clampf(tone * envelope, -0.8, 0.8) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream



## Short, deterministic cues keyed to physical materials and movement.
func _capstone_sound(kind: String) -> AudioStreamWAV:
	const RATE := 16000
	var recipe: Array = {
		"metal": [0.36, 201.0, -180.0, 0.40, 2.74],
		"spring": [0.23, 164.0, 840.0, 0.32, 1.97],
		"blade": [0.18, 501.0, -1000.0, 0.69, 2.67],
		"bell": [0.38, 560.0, -30.0, 0.04, 2.39],
		"wood": [0.19, 129.0, -140.0, 0.32, 1.46],
		"impact": [0.34, 96.0, -100.0, 0.62, 1.63],
		"glass": [0.35, 1085.0, -240.0, 0.42, 2.10],
		"storm": [0.42, 93.0, 200.0, 0.68, 3.13],
		"cloth": [0.25, 115.0, 200.0, 0.78, 1.50],
		"lance": [0.23, 298.0, 610.0, 0.21, 2.42],
	}[kind]
	var count := int(RATE * float(recipe[0]))
	var data := PackedByteArray()
	data.resize(count * 2)
	var random := RandomNumberGenerator.new()
	random.seed = kind.hash()
	var hiss := 0.0
	for i in count:
		var t := float(i) / RATE
		var fraction := float(i) / count
		var phase := TAU * (float(recipe[1]) * t + float(recipe[2]) * t * t)
		hiss = lerpf(hiss, random.randf_range(-1, 1), 0.56)
		var sound := lerpf(sin(phase) * 0.7 + sin(phase * float(recipe[4])) * 0.3, hiss, float(recipe[3]))
		var envelope := minf(1.0, t * 280.0) * pow(1.0 - fraction, 2.6)
		data.encode_s16(i * 2, int(sound * envelope * 23000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
