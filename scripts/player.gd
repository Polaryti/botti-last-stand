class_name Player
extends Target
## First-person player. All input goes through plain variables, so touch, keyboard
## and (later) network input can drive the same code.

const WALK_SPEED := 5.6
const JUMP_SPEED := 7.0
const GRAVITY := 20.0
const BASE_FOV := 72.0
const BASE_ARROWS := 60
const BURN_DPS := 5.0
const BACK_SPEED := 0.8 # walking backwards, as a share of walking on
const BASE_MANA := 100.0
const MANA_REGEN := 8.0
const BRIDGE_KNOCK := 13.0
# The Monk.
const KI_PER_HIT := 5.0 # the first thing each blow lands on
const KI_PER_EXTRA := 1.0 # each other thing the same blow lands on
const KI_PER_SHOT := 2.5
const SWEEP_REACH := 3.4
const VAULT_REACH := 9.0
const VAULT_POWER := 1.4
const SPIRIT_TIME := 4.0
const SPIRIT_HEAL := 10.0
const SPIRIT_SPEED := 1.3
const SKIN_MAX := 0.6
const SKIN_UNMOVED := 0.8
const SKIN_GROWS := 0.1 # a second
const SKIN_WEARS := 0.12 # a second
const SKIN_BLOW := 0.05 # each blow that lands
const SKIN_STRONG := 0.3 # from here Recoil and Rooted Blows work
const SKIN_WAITS := 0.4 # standing still this long before it starts
# The Adept.
const STANCES: Array[String] = ["wind", "stone", "flame"]
const STANCE_ADDS := {"wind": {"speed": 0.25, "melee_damage": -0.3}, "stone": {"damage_taken": -0.3, "knock": 1.5}, "flame": {"damage_taken": 0.15}, "void": {}}
const STANCE_NAMES := {"wind": "Wind", "stone": "Stone", "flame": "Flame", "void": "Void"}
const STANCE_ICONS := {"wind": "wind", "stone": "mountain", "flame": "flame", "void": "moon"}
const STANCE_COLOURS := {"wind": Color(0.75, 0.95, 1.0), "stone": Color(0.72, 0.68, 0.6), "flame": Color(1.0, 0.55, 0.15), "void": Color(0.62, 0.36, 0.95)}
const ECHO_POWER := 0.5
const ECHO_AFTER := 0.13
const VOID_TIME := 6.0
const MIRROR_WINDOW := 1.0
const SHIELD_BASE := 0.3
const HORSE_KILLS := 10
const HORSE_TIME := 15.0
const HORSE_SPEED := 1.9
const CHARIOT_SPEED := 0.8 # slower than walking: you ride it to fight, not to get away
const CHARIOT_TIME := 30.0
const TRAMPLE_DAMAGE := 40.0
const CORE_STEPS := 3
const LEVEL_UP_GUARD := 3.0 # seconds nothing can hurt you after gaining a level
const PVP_STATUS := 0.6 # a freeze or a stun lasts this much as long on a player
const CONTROL_RECOVERY := 1.5
const WADE_SPEED := 0.7
const WADE_DEPTH := 0.1 # how far under a pool's or stream's water your feet must be to wade
const RAIN_REACH := 30.0
const RAIN_RADIUS := 5.0
const RAIN_ARROWS := 8
const RAIN_POWER := 0.8 # each of the eight strikes in the volley
const TRAPS_CARRIED := 5
const TRAP_ARMING := 3.0
const FLURRY_TIME := 4.0
const FLURRY_RATE := 1.6
const RAGE_TIME := 5.0
const RAGE_COOLDOWN := 60.0
const RAGE_SPEED := 1.3
const SHROUD_KILLS := 8
const SHROUD_TIME := 3.0
const POISON_HURT := 1.05 # poisoned: everything hurts this much more
const BLEED_SPEED := 0.9 # bleeding: this much of your speed is left
const DEBUFF_DPS := 3.0
const SWING_HIT := 0.3 # how far through a swing the blow lands
const BASH := {"kind": WeaponDefs.Kind.MELEE, "rate": 0.8, "range": 2.3, "cone": 110.0, "max_hits": 1, "knock": 3.5, "power": 0.6}

signal damaged(amount: float, source: String)
signal command_target_requested

var world: World
var class_id := "infantry"
## A bot on the host is a Player too, with a BotPlayer steering it. Then these are set.
var bot: BotPlayer
var bot_peer := 0
var bot_class := "infantry"
var bot_pet := "wolf"
var shun_weapon := "" # a weapon you just put down is not picked up again until you walk away
var shun_at := Vector3.INF
var _ki_swing := -1
var hp := 100.0
var kills := 0
var support_counts := [0, 0, 0]
var support_message := ""
var support_left := 0.0
var _support_saved_at := -5.0
var arrows := 0
var own_ammo := {} # throws left for each weapon with its own ammunition that you carry (the Rift Chakram)
var slots: Array = [null, null]
var current := 0
var yaw := 0.0
var pitch := 0.0
var powers := {} # power id -> seconds left

# Progress and abilities.
var level := 1
var xp := 0
var _survival_xp_paid := 0
var _combat_xp_paid := 0
var _combat_xp_waiting := 0.0
var _shared_xp_waiting := 0.0
var _shared_xp_paid := 0
var points := 0
var chosen := {} # step index -> ability id
var rig: MagitechRig # a Magitechian's machine; null for everyone else (DEC-036)
## Every modifier at its starting value; the tree, items and buffs move them from here.
const BASE_MODS := {"melee_damage": 1.0, "melee_rate": 1.0, "melee_reach": 0.0, "melee_cone": 0.0, "melee_hits": 0.0,
	"knock": 1.0, "ranged_damage": 1.0, "ranged_rate": 1.0, "ranged_power": 1.0, "speed": 1.0, "max_hp": 0.0,
	"damage_taken": 1.0, "ki_gain": 1.0, "noise": 1.0, "sight": 1.0, "arrow_save": 0.0, "max_arrows": 0.0, "pierce": 0.0, "bounces": 0.0,
	"shield": 0.0, "thorns": 0.0, "mana": 0.0, "mana_regen": 1.0, "spell_damage": 1.0, "spell_rate": 1.0, "spell_cost": 1.0,
	"horse_speed": 1.0, "horse_time": 0.0, "horse_kills": 0.0, "trample": 1.0, "riding_armor": 1.0, "riding_damage": 1.0,
	"riding_crit": 0.0, "riding_ranged": 1.0, "riding_regen": 0.0, "familiar_time": 1.0, "potion_time": 1.0,
	"crit_chance": 0.0, "crit_mult": 2.0, "backstab": 0.0, "dodge": 0.0, "regen": 0.0, "burn_damage": 1.0,
	"ally_damage": 1.0, "ally_hp": 1.0, "ally_time": 1.0, "ally_cap": 4.0, "summon_extra": 0.0, "wolves": 0.0,
	"trap_damage": 50.0, "trap_cd": 0.0, "trap_cap": 3.0, "trap_carry": 0.0, "trap_stun": 0.0,
	"burst_damage": 45.0, "burst_radius": 6.0, "burst_cost": 35.0, "burst_cd": 7.0, "art_cost": 1.0, "art_cd": 1.0,
	"leap_range": 9.0, "leap_damage": 0.0, "rift_hops": 3.0, "rift_damage": 40.0, "summon_n": 1.0, "summon_time": 14.0,
	"cover": 0.0, "cover_radius": 0.0, "dome_time": 3.0, "dome_radius": 6.0,
	"bomb_damage": 70.0, "bomb_radius": 4.5, "bomb_fire": 4.0, "bomb_count": 1.0, "bomb_throw": 1.0,
	"turret_rate": 1.0, "turret_damage": 1.0,
	"volley_darts": 7.0, "volley_jumps": 3.0, "flask_time": 3.0, "flask_radius": 6.0, "inv_damage": 1.0, "inv_heal": 0.0,
	"swap_range": 9.0, "swap_burst": 80.0, "swap_radius": 4.0, "swap_decoys": 1.0, "swap_decoy_time": 5.0,
	"shadow_time": 0.0, "steal_range": 0.0, "steal_damage": 1.0, "steal_hide": 0.0, "night_radius": 0.0, "night_time": 0.0, "night_linger": 0.0,
	"fan_knives": 0.0, "fan_damage": 1.0, "fan_bounces": 0.0, "plunder": 0.0,
	"beacons": 0.0, "link_range": 0.0, "beacon_radius": 0.0, "line_heal": 0.0, "mark_range": 0.0, "star_bonus": 0.0, "star_power": 0.0,
	"gate_speed": 0.0, "gate_rest": 0.0, "gate_heal": 0.0, "find_rest": 0.0, "find_gap": 0.0, "find_damage": 0.0, "lantern_time": 0.0,
	"haul_range": 0.0, "haul_cd": 1.0, "haul_stun": 0.0, "path_cd": 1.0, "blood_time": 0.0, "line_time": 0.0, "lines": 0.0, "line_reach": 0.0,
	"harpoon_back": 0.0, "mark_time": 0.0, "great_damage": 0.0,
	"trident_reach": 0.0, "trident_hits": 0.0, "trident_tide": 0.0, "shell_hp": 0.0, "spear_range": 0.0, "chains": 0.0, "serpent_time": 0.0,
	"cross_reach": 0.0, "ferry_cast_reach": 0.0, "cross_width": 0.0, "cross_damage": 0.0, "debt_time": 0.0, "obols": 0.0, "obol_heal": 0.0, "souls": 0.0, "soul_damage": 0.0,
	"divine_bane": 0.0, "deicide_reach": 0.0, "changed_time": 0.0, "field_reach": 0.0, "feast_radius": 0.0, "feast_heal": 0.0, "feast_damage": 0.0,
	"horn_reach": 0.0, "pack_speed": 0.0, "pack_time": 0.0}
var mods := BASE_MODS.duplicate()
var flags := {}
var spec_id := ""
var _buffs := {} # key -> {stat, val, left, stacks}
var _triggers := {} # event -> list of effect dictionaries with runtime counters
## Seconds of invisibility left. Coming out of it, for any reason, starts INVIS_LOCKOUT: until that
## runs out nothing can make you invisible again (an invisibility still running can be lengthened).
const INVIS_LOCKOUT := 3.0
var invis_lockout := 0.0
# Selvaria's hunt (SelvaHunt), set by it each tick: hidden in a thicket, sheltered in the lit lodge, the
# hunt's quarry; and how long attacking keeps you out of cover.
var hidden_left := 0.0
var sanctuary_left := 0.0
var quarry_left := 0.0
var cover_broken_left := 0.0
# Hung by an ankle from a Springbough's noose (SelvaMind): until cut down, freed or struggled loose.
var hoisted_left := 0.0
var _hoist_at := Vector3.ZERO
var spore_left := 0.0 # coated in a Glowcap's spores: glowing, and lit for it (is_lit)
var hunted_left := 0.0 # Venadora's Horn Call: the hunt sees you (is_lit), no thicket hides you
# A Bloodtick on your back (SelvaWildMind): it drinks (SelvaWildMind.DRAIN a second) and the dead smell
# you out (is_lit), until a friend's blow or the lit lodge's fire gets it off. Its body's net id, or 0.
var pack_left := 0.0 # in Venadora's Pack (AscendantKit.horn): quicker, and your blows Harry
var _pack_speed := 0.0
var tick_on := 0
var ticked_left := 0.0 # (1 while one is on you: the status bar's flag)
var _tick_sip := 0.0
var _spore_light: OmniLight3D
var charge_left := 0.0 # Lance Charge under way (UpgradeKit)
var charge_dir := Vector3.FORWARD
var charge_hit := {}
var mirror_hall_left := 0.0 # until Hall of Mirrors can swap a hit away again
var path_art_cd_left := 0.0 # the second ability button (has_path_art)
var friend_heal_left := 0.0 # a moment longer than a friend's mending has gone on: the status bar shows it
var mending_left := 0.0 # by a bell, a spring, a horn of plenty: a place that heals
var night_blind_left := 0.0 # standing in an enemy's Nightfall: the HUD darkens
var gate_rest_left := 0.0 # just came through a Worlds Traveler's Waygate: not again until this runs out
var find_rest_left := 0.0 # a Pathfinder's next find, in seconds
var last_find := Vector3.INF # where the Pathfinder last unearthed something
const PLACE_HOLDS := 0.5 # what a place gives is its own this long after it last said so
const MOMENT := 0.6
var _places := {} # effect: until when (world time) a place is giving it
var _seen := {} # effect: what the bar last saw of it (_held_up)
var invis_left := 0.0:
	set(value):
		if value > 0.0 and invis_left <= 0.0 and invis_lockout > 0.0:
			return
		if value <= 0.0 and invis_left > 0.0:
			invis_lockout = INVIS_LOCKOUT
		invis_left = maxf(0.0, value)
var guard_left := 0.0
var dome_left := 0.0
var oath_reserve := 0.0
var _riposte_cd := 0.0
var _kill_shot_cd := 0.0
var _sacred_cd := 0.0
var aiming_art := false
var _gate_wait := 0.0
var _safe_spot := Vector3.ZERO
var trap_charges := 0
var shadow_kills := 0
var flurry_left := 0.0
var rage_left := 0.0
var _rage_cd := 0.0
var _rain_spot := Vector3.ZERO
var _rain_wait := 0.0
var _wolf_timer := 0.0
var _low_armed := true
var _assassin_kill := false
var mana := 0.0
var spirit_left := 0.0
var _spirit_home := Vector3.ZERO
var _spirit_taken := 0.0
var _bo_hits := 0
var _sweep_now := false
var _vaulting := false
var ascending := "" # the Ascendant in the air: "ascend" or "deicide" (AscendantKit.land)
var deicide_on: Zombie # what Deicide leapt on
var changed_left := 0.0 # an Adorer of Al'quimelea, Changed by its elixir
var changed_glow := 0.0
var _next_hit_mult := 1.0
var stone_skin := 0.0
var _still_for := 0.0
var _skin_step := 0
var command_target := Vector3.ZERO
var command_target_ready := false
var _banner: MeshInstance3D
var _war_attacks := 0
# The Class Upgrades of PathUpgrades
var spin_left := 0.0 # Dragon Spin under way
var spin_hits := 0
var ward_hp := 0.0 # Shield Wall: harm still to be stopped
var ward_left := 0.0
var bombs_thrown := 0 # for the Great Keg
var musket_shots := 0 # for Breach Round
# The Class Upgrades of the Adept, the Cartographer and the Bandit (CrownUpgrades)
var encore_count := 0 # stance changes, for the Encore
var open_door_cd := 0.0
var blaze_from := Vector3.INF # where the last Trailblazer mark was left
var lucky_steals := 0
var contract_on: Variant = null # the Zombie a Mercenary's Contract is on
var contract_until := 0.0
var contract_at := Vector3.ZERO
var contract_radius := 0.0
var fans_thrown := 0 # for the Toll
var toll_fan := false # the fan just thrown was the Toll
var _mended_by := {} # friend's net id -> healing their fields gave since the last report
var _mended_wait := 0.0
var breach_flash := 0.0 # The brief HUD flash after firing a Breach Round.
var hunt_left := 0.0 # Wild Hunt under way
var hunt_timer := 0.0
var _rift_scarred: Array = [] # Torn Rifts: those this Rift Jump went through
var _bayonet_pending := false
var _stance_mastered := false
var stance_hits := 0
var _transition_power := 1.0
var mirror_guard_left := 0.0
var _void_extensions := 0
var stance := ""
var void_left := 0.0
var _void_hits := {}
var _echo_left := -1.0
var _second_sweep := -1.0
var _last_hit := 0.0
var _last_hit_from := Vector3.ZERO
var capstone: Dictionary = {} # transient state for this match’s learned Level 10 action
var _last_hit_left := 0.0
var shield_tier := 0
var horse_progress := 0
var riding_left := 0.0
var _shot_count := 0
var _flail_stacks := 0
var _flail_idle := 0.0
var _keg_blows := 0 # landed since its charge last went off
var _cleave_count := 0 # Battleaxe blows in a row
var _cleave_idle := 0.0
var _axe_out := false
var harpoon_out := false # your Whaler's Harpoon lies somewhere: walk over it to take it back
var _harpoon_back := 0.0 # seconds until it comes back to your hand by itself
var _harpoon_slot := -1 # the slot it was thrown from, left empty until it comes back
var _comb_timer := 0.0 # the Honeycomb's next sting
var _forage_timer := 0.0 # and the next Honey it brings
var _comb_mark: Zombie # the last enemy you struck, for its bees
var censer := 0 # Censer Flail: blows packed into the censer since its last release
var _censer_release := false # this swing is the release
var _fervour := 0 # Cutlass kills in a row
var _fervour_left := 0.0
var _trampled := {}

var input_move := Vector2.ZERO
var input_fire := false
var input_jump := false
var zoomed := false
var nearby_weapon: Pickup = null
var named_item: Pickup = null # the closest item, whose name the HUD shows
var hurt_flash := 0.0
var heal_flash := 0.0
var hit_by := "" # whoever hurt the player last, for the end screen
var last_foe := 0 # the other player who hurt this one last, if any
var attack_count := 0
var burst_cd_left := 0.0
var art_cd_left := 0.0
var _cast_kind := ""
var _cast_left := 0.0
var _leap_t := -1.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO
var _rift_targets: Array = [] # enemies and, in a fight, other players
var _rift_timer := 0.0
var _rift_hopped := false
var _lit := false
var _lit_timer := 0.0
var _warm := false
var _scorch := 0.0 # how long you have stood right at a bonfire's stones
var _vm_left: MeshInstance3D
var _mist_trail := 0.0
var fog_flash := 0.0
var passenger := 0 # who is riding behind you
var ride_behind := 0 # whose horse you are on
## Campanara (CampanaWar): the ship whose deck you are on (its index in CampanaWar.ships), or -1; where on
## it, in its own frame; how long is left of the climb up Vespers' ladder; a drop-canopy open over you.
var aboard := -1
var deck_walk := 0.0 # how fast this player walks the deck they are aboard (CampanaWar.tick_aboard)
var deck := Vector3.ZERO
var deck_climb := 0.0
var canopy := false
var climbing := -1 # Campanara: the ladder you are on (its index in World.campana_climbs), or -1
var climb_t := 0.0 # how far up it, 0 at its foot to 1 at its top
var climb_sway := 0.0 # the view's little sway, rung to rung
var _deck_yaw := INF
var wood := 0
var trophies := 0 # Selvaria: Thrall trophies carried to the Trophy Hall's gate (SelvaHall)
var hurt_from := Vector3.ZERO
var hurt_dir_time := 0.0
var level_flash := 0.0
const LEVEL_GOLD := Color(1.0, 0.8, 0.36)
var _shake := 0.0
var _buzz_at := -10.0
var _dawn_bright := 0.0
var hit_marker := 0.0
var hit_head := false
var burn_time := 0.0
var poison_left := 0.0
var bleed_left := 0.0
var _debuff_tick := 0.0
var frozen_left := 0.0 # frozen or stunned by another player: you can look around, and that is all
var is_iced := false
var _status_immune := 0.0 # just after a freeze or stun nobody can start another, or it never ends
var slowed_left := 0.0
var toast := ""
var toast_time := 0.0

var head: Node3D
var camera: Camera3D
var _vm_root: Node3D
var _vm_mesh: WeaponVisual
var _vm_fist: MeshInstance3D # the hand on the weapon, and the forearm behind it (HeldLook)
var _vm_forearm: MeshInstance3D
var _held := HeldLook.new()
var _shield_node: MeshInstance3D
var _horse: Node3D
var _horse_legs: Array[Node3D] = [] # the White Stag's
var _steed: MeshInstance3D # the horse, whose shader moves it
var _chariot: ChariotModel
var _turret_timer := 0.0
var _spike_timer := 0.0
var _next_invention := ""
var _last_invention := ""
var _volley_left := 0
var _volley_timer := 0.0
var _later: Array[Dictionary] = []
var _light: OmniLight3D
var _familiars := {} # id -> MeshInstance3D
var _cooldown := 0.0
var _kick := 0.0
var _swing := 1.0
var _melee_pending := -1.0
var _swing_time := 0.4
var _swing_keys := ""
var _swing_side := false
var _sway := Vector2.ZERO
var _bash_anim := 0.0
var _land_dip := 0.0
var _smear: MeshInstance3D
var _smear_left := 0.0
var _smear_roll := 0.0
var _vm_arrow: MeshInstance3D
var _vm_orb: MeshInstance3D
var _reload := 1.0
var _bashing := false
var _bob := 0.0
var _switch_anim := 0.0
var _step_timer := 0.0
var _noise_timer := 0.0
var _was_on_floor := true
var _keyboard_moving := false
var _auto_jump_cd := 0.0
var _angel_timer := 0.0
var _archer_timer := 0.0
var _thunder_timer := 0.0
var _imp_timer := 0.0
var _bell_timer := 0.0
var _rat_timer := 0.0
## The Stone Sprite's ward: up, waiting for the next hit; or down, and rising again in _stone_timer.
var stone_ward := false
var _stone_timer := 0.0
var _ward_stones: Node3D
var strings: Puppeteer # Titella: they are the Puppeteer, and this is what they can do instead of a class
## The Mistberry Draught's trail: where each patch of mist lies, and until when (x, y, z, until).
var _mistberry: Array[Vector4] = []
var _mist_timer := 0.0
var in_mist := false # standing in your own mist: unseen, and mending
## Rooted to the ground by another player's Antler Charm: you can fight, but not move.
var rooted_left := 0.0


func _init(owner_world: World, as_bot := 0) -> void:
	world = owner_world
	bot_peer = as_bot
	collision_layer = LAYER if as_bot == 0 else 0 # a bot is hit through the body everyone sees
	collision_mask = 1 | Terrain.LAYER | Terrain.BARRIER
	floor_snap_length = 0.55
	floor_constant_speed = true
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.75
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = 0.875
	add_child(shape)
	head = Node3D.new()
	head.position.y = 1.58
	add_child(head)
	camera = Camera3D.new()
	camera.fov = BASE_FOV
	camera.near = 0.06
	# The Mists and Mesenlla have islands far off in the sky; elsewhere the fog ends the view.
	camera.far = 620.0 if owner_world.map_id in ["endins", "tornada"] else 460.0 if owner_world.terrain.has_islands() else 240.0 if owner_world.map_id in SpawnRules.MESENLLA else 300.0 if owner_world.map_id in SpawnRules.VAEL or owner_world.map_id in SpawnRules.ARCHIPELAGO else 320.0 if owner_world.map_id in ["gelmar", "alhora"] else 250.0 if owner_world.map_id == "titella" else 480.0 if owner_world.map_id == "rodamon" else 100.0
	head.add_child(camera)
	_vm_root = Node3D.new()
	camera.add_child(_vm_root)
	_vm_mesh = WeaponVisual.new()
	_vm_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vm_mesh.layers = 2
	_vm_root.add_child(_vm_mesh)
	if as_bot == 0:
		_vm_fist = MeshInstance3D.new()
		_vm_forearm = MeshInstance3D.new()
		for part: MeshInstance3D in [_vm_fist, _vm_forearm]:
			part.layers = 2
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_vm_root.add_child(_vm_fist)
		camera.add_child(_vm_forearm)
	if as_bot != 0:
		set_process_unhandled_input(false)
		visible = false
	_add_lights(as_bot == 0)
	_smear = MeshInstance3D.new()
	_smear.mesh = WeaponAnim.smear_mesh()
	_smear.layers = 2
	_smear.visible = false
	_smear.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(_smear)
	_vm_arrow = MeshInstance3D.new()
	_vm_arrow.layers = 2
	_vm_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vm_arrow.visible = false
	_vm_root.add_child(_vm_arrow)
	_vm_left = MeshInstance3D.new()
	_vm_left.layers = 2
	_vm_left.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vm_left.visible = false
	camera.add_child(_vm_left)
	_vm_orb = MeshInstance3D.new()
	_vm_orb.mesh = WeaponAnim.orb_mesh()
	_vm_orb.layers = 2
	_vm_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vm_orb.visible = false
	_vm_root.add_child(_vm_orb)


func _ready() -> void:
	setup_class(bot_class if bot_peer != 0 else Game.player_class)


## A small warm glow so the night stays dark without hiding what is close. A bot carries none:
## lights cost a phone a lot, and nobody looks through a bot's eyes.
func _add_lights(on: bool) -> void:
	if not on:
		return
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.8, 0.55)
	_light.light_energy = 0.9
	_light.omni_range = 11.0
	_light.omni_attenuation = 1.2
	_light.position = Vector3(0.2, -0.1, 0.1)
	_light.light_cull_mask = 5 | StaticBatch.STILL # world and terrain; the held weapon would look burnt out this close
	head.add_child(_light)
	var hand_light := OmniLight3D.new()
	hand_light.light_color = Color(1.0, 0.82, 0.6)
	hand_light.light_energy = 0.12 # (the light of the place does the rest: HeldLook)
	hand_light.omni_range = 2.5
	hand_light.light_cull_mask = 2
	hand_light.position = Vector3(0.05, 0.1, 0.1)
	head.add_child(hand_light)



func setup_class(id: String) -> void:
	if bot_peer != 0 and ClassDefs.ALL.get(id, {}).get("no_bots", false):
		id = "infantry"
	class_id = id
	var c: Dictionary = ClassDefs.ALL[id]
	slots = [c["weapon"], c.get("second", null)]
	rig = null
	if id == Magitech.ID:
		MagitechianKit.begin(self)
		slots[0] = rig.frame
	current = 0
	arrows = int(c["arrows"])
	own_ammo.clear()
	mods["speed"] = float(c["speed"])
	mods["damage_taken"] = float(c.get("damage_taken", 1.0))
	mods["mana_regen"] = float(c.get("mana_regen", 1.0))
	hp = max_hp()
	mana = 0.0 if c.get("ki", false) else max_mana()
	if id == "adept":
		_enter_stance("wind")
	if c.get("shield", false):
		_refresh_shield()
	if c.get("horse", false):
		_build_horse() # ready now, not in the middle of the fight that earned it
		_horse.visible = false
	_equip()


## Titella: the threads take them out of their class, with nothing in their hands and nothing of what they had learned.
func leave_class() -> void:
	if not capstone.is_empty():
		ProfessionCapstone.cleanup(self)
	cancel_art_aim()
	if is_riding():
		dismount()
	rig = null
	class_id = "infantry"
	spec_id = ""
	mods = BASE_MODS.duplicate()
	flags.clear()
	_triggers.clear()
	_buffs.clear()
	powers.clear()
	chosen.clear()
	points = 0
	arrows = 0
	mana = 0.0
	ward_hp = 0.0
	slots = [null, null]
	current = 0
	nearby_weapon = null
	zoomed = false
	_melee_pending = -1.0
	_equip()
	_vm_root.visible = false
	if _vm_forearm:
		_vm_forearm.visible = false


## Titella's heroes begin some way along (PuppetNight.START_LEVEL).
func start_at_level(to: int) -> void:
	if level >= to:
		return
	points += to - level
	level = to
	xp = 0
	hp = max_hp()


## One of the Puppeteer's five buttons.
func pull(id: String) -> void:
	if strings and not dead:
		var was := world.begin_act(self)
		strings.press(id)
		world.end_act(was)


func class_def() -> Dictionary:
	return ClassDefs.ALL[class_id]


func is_bot() -> bool:
	return bot_peer != 0


## Who this is on the network: this phone's own id, or the bot's.
func net_id() -> int:
	return bot_peer if bot_peer != 0 else Net.my_id()


func is_foe_peer(peer: int) -> bool:
	return Net.bots_foes(net_id(), peer)


## A sound of this player's: in your ears if it is you, from where they stand if it is a bot.
func sfx(sound: String, volume_db := 0.0, pitch := 1.0, min_gap := 0.03) -> void:
	if bot_peer == 0:
		Sfx.play(sound, volume_db, pitch, min_gap)
	else:
		Sfx.play_at(sound, global_position, world._player_camera_position(), volume_db - 3.0)


## Another player's status, from one of this player's blows or abilities.
func status_on(peer: int, kind: int, seconds: float) -> void:
	Net.status_peer(peer, kind, seconds, net_id())


## What is happening to this player, for everyone else to see on their body.
func status_bits() -> int:
	return (1 if burn_time > 0.0 else 0) | (2 if poison_left > 0.0 else 0) | (4 if bleed_left > 0.0 else 0) \
		| (8 if slowed_left > 0.0 else 0) | (16 if frozen_left > 0.0 and not is_iced else 0) | (32 if frozen_left > 0.0 and is_iced else 0) \
		| (64 if guard_left > 0.0 and guard_left < 900.0 else 0) | (128 if spec_id == "vanguard" else 0)


func _cast_anim(anim_name := "") -> void:
	if bot_peer != 0:
		Net.bot_cast(bot_peer, anim_name)
	else:
		Net.cast_anim(anim_name)


func max_hp() -> float:
	if strings:
		return strings.max_hp()
	return float(class_def()["hp"]) + m("max_hp")


func max_mana() -> float:
	return BASE_MANA + m("mana") if class_def().get("mana", false) else 0.0


func max_arrows() -> int:
	return BASE_ARROWS + int(m("max_arrows"))


func eye_position() -> Vector3:
	return head.global_position


func weapon_id() -> String:
	var w: Variant = slots[current]
	return w if w else ""


func weapon_def() -> Dictionary:
	var w: Variant = slots[current]
	return WeaponDefs.ALL[w] if w else {}


func has_power(id: String) -> bool:
	return float(powers.get(id, 0.0)) > 0.0


func has_flag(f: String) -> bool:
	return flags.has(f)


## What helps you right now, for the HUD's row of effects, besides powers and familiars: timed buffs
## from your own skills or from someone else (a Commander's rally), a Shield Dome over you, and a
## Guardian's cover while you stand near one. Each is {icon, color, left (-1 if it has no end), stacks}.
## Each is {icon, color, left, stacks, here}. `left` is the seconds it has left, or -1 when it does not
## run out by itself (it lasts as long as what gives it); `here`: only while you stand in this place.
func status_effects() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if dead:
		return out
	var class_color := ClassDefs.color(class_id)
	for entry: Dictionary in StatusCatalog.TIMED:
		var field: String = entry["field"]
		var remaining := float(get(field))
		if remaining <= 0.0 or remaining >= 900.0 or entry.get("chip", false):
			continue
		var state := StatusCatalog.STUNNED if field == "frozen_left" and not is_iced else entry
		if field == "riding_left" and ride_behind != 0:
			continue
		var icon := mount_kind() if field == "riding_left" else str(state["icon"])
		var held := _held_up(field, remaining)
		if field == "guard_left" and held and remaining < 0.6:
			continue # a flicker of safety in the middle of a leap or a blow is no effect to read
		out.append({"icon": icon, "color": StatusCatalog.color(state, class_color),
			"left": -1.0 if held or state.get("no_timer", false) else remaining, "stacks": 1, "here": state.get("here", false) or _stood_in(field)})
	if ride_behind != 0:
		out.append({"icon": ride_kind(), "color": EffectText.COLORS["speed"], "left": -1.0, "stacks": 1, "here": false})
	for key: String in _buffs:
		var b: Dictionary = _buffs[key]
		var stat: String = b["stat"]
		# What raises all damage types together is one effect. Represent it once.
		if (stat in ["ranged_damage", "spell_damage"] and key.ends_with(stat) and _buffs.has(key.trim_suffix(stat) + "melee_damage")) or key in ["command_ranged", "command_spell", "night_damage_ranged", "blood_guard"]:
			continue
		var look: Array = StatusCatalog.STATS.get(stat, ["star+up", ""])
		var icon := str(look[0])
		var color: Color = EffectText.COLORS.get(look[1], class_color)
		if stat == "horse_speed":
			icon = mount_kind() + "+up"
		if (float(b["val"]) > 0.0 if stat == "damage_taken" else float(b["val"]) < 0.0):
			icon = "shield+skull" if stat == "damage_taken" else "status_slowed" if stat in ["speed", "horse_speed"] else icon.get_slice("+", 0)
			color = EffectText.COLORS["danger"]
		icon = {"blood_water": "drop+up", "lifeline": "boot+rope", "changed": "elixir"}.get(key, icon)
		out.append({"icon": icon, "color": color, "left": -1.0 if _held_up(key, float(b["left"])) else float(b["left"]), "stacks": int(b["stacks"]), "here": _stood_in(key)})
	var storm: MistStorm = world.storm_at(global_position) if world else null
	if storm:
		var remaining := storm.warning - storm.elapsed if storm.elapsed < storm.warning else (-1.0 if storm.finale else maxf(0, storm.warning + storm.duration - storm.elapsed))
		out.append({"icon": "storm", "color": EffectText.COLORS["danger"], "left": remaining, "stacks": 1, "here": true})
	if world and has_flag("falling_star"):
		# The Star Reader's Falling Star: when the next one comes down.
		var found: Variant = world.surveys.get(net_id())
		var fall := (found as SurveyNet).next_fall() if found != null and is_instance_valid(found) else -1.0
		if fall >= 0.0:
			out.append({"icon": "star+crown", "color": ClassDefs.color(class_id), "left": fall, "stacks": 1, "here": false})
	if world and BoarSpear.braced(self):
		out.append({"icon": "boar_spear+shield", "color": EffectText.COLORS["defence"], "left": -1.0, "stacks": 1, "here": false})
	if trophies > 0:
		out.append({"icon": "thrall_trophy", "color": Color(0.95, 0.75, 0.45), "left": -1.0, "stacks": trophies, "here": false})
	if world and not is_bot() and world.best_cover(global_position) != null:
		out.append({"icon": "shield_rect+heart", "color": EffectText.COLORS["defence"], "left": -1.0, "stacks": 1, "here": true})
	return out


## What gives an effect as long as you stand in it says so each step: the bar then marks it as the
## place's, and shows no seconds. The effect's name is its field, or its key among `_buffs`.
func stands_in(effect: String) -> void:
	_places[effect] = world.now + PLACE_HOLDS


func _stood_in(effect: String) -> bool:
	return world != null and float(_places.get(effect, -1.0)) > world.now


## Whether an effect is being given again and again, by a place or by something you carry, so that its
## seconds never run out: they would stand still on the bar ("1", for good). Told by its never having
## more than a moment left, or by its time not going down.
func _held_up(effect: String, left: float) -> bool:
	if _stood_in(effect):
		return true
	var now := Time.get_ticks_msec() * 0.001 if world == null else world.now
	var seen: Array = _seen.get(effect, []) # [left, when looked at, when it last went down, the most it had]
	if seen.is_empty() or now - float(seen[1]) > 0.5 or now < float(seen[1]):
		seen = [left, now, now, left]
	elif left < float(seen[0]) - 0.001:
		seen = [left, now, now, maxf(float(seen[3]), left)]
	else:
		seen = [left, now, seen[2], maxf(float(seen[3]), left)]
	_seen[effect] = seen
	return float(seen[3]) <= MOMENT or now - float(seen[2]) > MOMENT


## An effect kept up by something you have or hold: called each step while it lasts.
func keep_buff(key: String, stat: String, val: float, here := false) -> void:
	_buffs[key] = {"stat": stat, "val": val, "left": 0.4, "stacks": 1}
	if here:
		stands_in(key)


## What is building up to a special attack, or ready and waiting to make the next one special, for
## the HUD to show before it happens (a counter under the crosshair, a glow on the button and on the
## weapon). Each is {key, name, icon, color, button ("fire", "art" or "" for no button), need (how
## many to count to, 0 when it is not counted), have, primed (the next use is the special one, or it
## is armed and waiting), active (an empowered state in effect now)}.
func readiness() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var col := ClassDefs.color(class_id)
	var d := weapon_def()
	var kind: int = d.get("kind", -1) if not d.is_empty() else -1
	var wid := weapon_id()
	var every := func(key: String, look: Dictionary, button: String, need: int, have: int) -> void:
		out.append({"key": key, "name": look["name"], "icon": look["icon"], "color": look.get("color", col), "button": button,
			"need": need, "have": have, "primed": have == need - 1, "active": false})
	var armed := func(key: String, look: Dictionary, button: String, ready: bool, active := false) -> void:
		out.append({"key": key, "name": look["name"], "icon": look["icon"], "color": look.get("color", col), "button": button,
			"need": 0, "have": 0, "primed": ready, "active": active})
	# Counted to: the Nth use is the special one.
	if wid == "musket" and has_item("grapeshot"):
		every.call("grapeshot", _item_look("grapeshot", UiTheme.EMBER), "fire", PathUpgrades.BREACH_EVERY, musket_shots % PathUpgrades.BREACH_EVERY)
	if kind == WeaponDefs.Kind.RANGED and has_flag("overdraw"):
		every.call("overdraw", _ability_look("overdraw"), "fire", AbilityNumbers.OVERDRAW_EVERY, _shot_count % AbilityNumbers.OVERDRAW_EVERY)
	if kind == WeaponDefs.Kind.SPELL and has_flag("meteor"):
		every.call("meteor", _ability_look("meteor"), "fire", AbilityNumbers.METEOR_EVERY, _shot_count % AbilityNumbers.METEOR_EVERY)
	if wid == "war_staff":
		var surge := PathUpgrades.bolt_every(self)
		var look := _item_look("arcane_surge", ClassDefs.color("magician")) if has_item("arcane_surge") else {"name": "Staff Bolt", "icon": "staff+bolt"}
		every.call("war_staff", look, "fire", surge, _war_attacks % surge)
	if int(d.get("cleave", 0)) > 0:
		var n := int(d["cleave"])
		every.call("cleave", {"name": "Cleave", "icon": "axe+up", "color": Color(0.95, 0.75, 0.5)}, "fire", n, (_cleave_count % n) if _cleave_idle < 2.0 else 0)
	if d.has("crescent"):
		var n := int(d["crescent"])
		every.call("crescent", {"name": "Crescent", "icon": "warden_glaive+up", "color": Color(0.62, 0.92, 1.0)}, "fire", n, (_cleave_count % n) if _cleave_idle < 2.0 else 0)
	if d.has("keg"):
		every.call("keg", {"name": "Charge", "icon": "powder_maul+up", "color": Color(1.0, 0.62, 0.25)}, "fire", int((d["keg"] as Vector3).x), _keg_blows)
	if has_flag("bo_master") and d.get("swing", "") == "bo":
		var n := 2 if has_flag("hundred_hands") else 3
		every.call("bo_sweep", _ability_look("bo_master"), "fire", n, _bo_hits % n)
	for event: String in ["hit", "melee_swing", "shot"]:
		for e: Dictionary in _triggers.get(event, []):
			var matching := kind in [WeaponDefs.Kind.RANGED, WeaponDefs.Kind.SPELL] if event == "shot" else kind == WeaponDefs.Kind.MELEE
			if e.has("nth") and matching and e["do"] != "barrage" and (event != "shot" or e["do"] == "mastery") and float(e["cd_left"]) <= 0.0:
				every.call("nth_" + str(e.get("from", event)), {"name": e.get("from_name", ""), "icon": e.get("from_icon", "star+up")}, "fire", int(e["nth"]), int(e["count"]) % int(e["nth"]))
	if wid == "trident" and has_flag("skewer"):
		every.call("skewer", _ability_look("skewer"), "fire", TidecallerKit.SKEWER_EVERY, trident_thrusts % TidecallerKit.SKEWER_EVERY)
	if spec_id == "stormcaller" and has_flag("maelstrom"):
		every.call("maelstrom", _ability_look("maelstrom"), "art", TidecallerKit.MAELSTROM_EVERY, spears_thrown % TidecallerKit.MAELSTROM_EVERY)
	if spec_id == "pyromaniac" and has_item("great_keg"):
		every.call("great_keg", _item_look("great_keg", UiTheme.EMBER), "art", PathUpgrades.GREAT_KEG_EVERY, bombs_thrown % PathUpgrades.GREAT_KEG_EVERY)
	if spec_id == "blade_dancer" and has_item("encore"):
		every.call("encore", _item_look("encore", col), "art", CrownUpgrades.ENCORE_EVERY, CrownUpgrades.encore_have(self))
	if spec_id == "thief" and has_item("lucky_fingers"):
		every.call("lucky_fingers", _item_look("lucky_fingers", CrownUpgrades.COIN), "path_art", CrownUpgrades.LUCKY_ONE_IN, CrownUpgrades.lucky_have(self))
	if spec_id == "highwayman" and has_item("toll_road"):
		every.call("toll_road", _item_look("toll_road", col), "path_art", CrownUpgrades.TOLL_EVERY, CrownUpgrades.toll_have(self))
	# Armed and waiting for the next one.
	if spec_id == "worlds_traveler" and has_item("open_door"):
		armed.call("open_door", _item_look("open_door", col), "", CrownUpgrades.door_ready(self))
	if contract_on != null and is_instance_valid(contract_on):
		armed.call("contract", _item_look("contract", CrownUpgrades.COIN), "", false, true)
	if kind == WeaponDefs.Kind.RANGED and has_flag("killing_shot"):
		armed.call("killing_shot", _ability_look("killing_shot"), "fire", _kill_shot_cd <= 0.0)
	if _next_hit_mult > 1.0 and kind == WeaponDefs.Kind.MELEE:
		var source := "spirit_strike" if _next_hit_mult >= 3.0 else ("counterstep" if has_flag("counterstep") else "mirror_step")
		var look := _ability_look(source)
		look["name"] = "%s: next blow ×%s" % [look["name"], str(snappedf(_next_hit_mult, 0.1)).trim_suffix(".0")]
		armed.call("next_blow", look, "fire", true)
	if has_flag("assassin") and kind == WeaponDefs.Kind.MELEE and world:
		armed.call("assassin", _ability_look("death_dark"), "fire", _unaware_in_reach(float(d.get("range", 2.0)) + 0.5))
	if has_flag("unbroken_sea"):
		armed.call("unbroken_sea", _ability_look("unbroken_sea"), "", unbroken_cd <= 0.0)
	if shell_left > 0.0:
		armed.call("tide_shell", {"name": "Tide Shell: %d" % int(ceilf(shell_hp)), "icon": "shell", "color": TidecallerKit.TIDE}, "", false, true)
	if has_flag("perfect_riposte"):
		armed.call("riposte", _ability_look("perfect_riposte"), "", _riposte_cd <= 0.0)
	if has_power("stone_sprite"):
		armed.call("stone_ward", {"name": "Stone Ward", "icon": "boulder", "color": PowerDefs.ALL["stone_sprite"]["color"]}, "", stone_ward)
	if has_flag("elements") and kind == WeaponDefs.Kind.SPELL:
		var next: String = ["fire", "frost", "storm"][(_shot_count + 1) % 3]
		var look: Dictionary = {"fire": {"name": "Next bolt: fire", "icon": "flame", "color": Color(1.0, 0.5, 0.15)}, "frost": {"name": "Next bolt: frost", "icon": "snow", "color": Color(0.55, 0.85, 1.0)}, "storm": {"name": "Next bolt: lightning", "icon": "bolt", "color": Color(0.85, 0.8, 1.0)}}[next]
		armed.call("element", look, "", false)
	# Built up, and in effect while it lasts.
	if class_id == "adept" and STANCES.has(stance):
		out.append({"key": "stance_mastery", "name": "Stance Mastery", "icon": "lotus+up", "color": col, "button": "",
			"need": 3, "have": stance_hits, "primed": false, "active": _stance_mastered})
	if d.has("fervour") and _fervour > 0:
		out.append({"key": "fervour", "name": "Fervour", "icon": "cutlass+up", "color": Color(0.95, 0.75, 0.5), "button": "",
			"need": int(d["fervour"]), "have": _fervour, "primed": false, "active": true})
	if d.has("censer"):
		out.append({"key": "censer", "name": "Censer: release!" if censer >= int(d["censer"]) else "Censer", "icon": "censer_flail", "color": Color(0.95, 0.62, 0.16), "button": "fire",
			"need": int(d["censer"]), "have": censer, "primed": censer >= int(d["censer"]), "active": true})
	if harpoon_out:
		armed.call("harpoon", {"name": "Harpoon thrown: walk over it", "icon": "harpoon", "color": Color(0.85, 0.72, 0.45)}, "fire", false, true)
	if d.get("momentum", false) and _flail_stacks > 0:
		out.append({"key": "momentum", "name": "Momentum", "icon": "flail+up", "color": Color(0.95, 0.75, 0.5), "button": "",
			"need": 3, "have": _flail_stacks, "primed": false, "active": true})
	return out


## Spectator Mode: this phone's player is nobody. It stays out of the match (down, unseen, not
## touched by anything), keeps no hands in view, and its camera, freed from its body, is the broadcast
## camera (SpectatorView moves it, and the body with it so sound and detail follow the view).
func make_spectator() -> void:
	dead = true
	visible = false
	collision_layer = 0
	collision_mask = 0
	process_mode = Node.PROCESS_MODE_DISABLED
	if _vm_root:
		_vm_root.visible = false
	camera.top_level = true
	camera.current = true


## While the next attack is a special one, the weapon in your hands glows in its colour.
var _primed_color := Color.TRANSPARENT
var _primed_wait := 0.0
var _primed_glow: StandardMaterial3D

func _tick_primed_glow(delta: float) -> void:
	if is_bot() or _vm_mesh == null:
		return
	_primed_wait -= delta
	if _primed_wait <= 0.0:
		_primed_wait = 0.1
		_primed_color = Color.TRANSPARENT
		for r: Dictionary in readiness():
			if r["button"] == "fire" and r["primed"]:
				_primed_color = r["color"]
				break
	if _primed_color.a <= 0.0:
		_vm_mesh.material_overlay = null
		return
	if _primed_glow == null:
		_primed_glow = StandardMaterial3D.new()
		_primed_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_primed_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_primed_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_primed_glow.disable_fog = true
	_primed_glow.albedo_color = Color(_primed_color, 0.13 + sin(Time.get_ticks_msec() * 0.01) * 0.07)
	_vm_mesh.material_overlay = _primed_glow


## Whether the weapon in your hands glows now (the next attack is a special one).
func weapon_glows() -> bool:
	return _primed_color.a > 0.0


## Death from the Dark: an enemy that has not noticed you, close enough in front to strike.
func _unaware_in_reach(reach: float) -> bool:
	var forward := -global_basis.z
	forward.y = 0.0
	forward = forward.normalized()
	for z: Zombie in world.zombies_near(global_position, reach, 8):
		if z.is_unaware() and z.type_id != "beast" and not z.hero:
			var to := z.position - global_position
			to.y = 0.0
			if to.length() < 0.3 or forward.dot(to.normalized()) > 0.5:
				return true
	return false


## The name and icon of one of this class's abilities, as its skill tree shows them.
func _ability_look(id: String) -> Dictionary:
	var found := _find_ability(AbilityData.tree(class_id), id)
	return {"name": str(found.get("name", id.capitalize())), "icon": str(found.get("icon", "star+up")) if str(found.get("icon", "")) != "" else "star+up"}


static func _find_ability(node: Variant, id: String) -> Dictionary:
	if node is Dictionary:
		if (node as Dictionary).get("id", "") == id and (node as Dictionary).has("desc"):
			return node
		for v: Variant in (node as Dictionary).values():
			var found := _find_ability(v, id)
			if not found.is_empty():
				return found
	elif node is Array:
		for v: Variant in node:
			var found := _find_ability(v, id)
			if not found.is_empty():
				return found
	return {}


## A Class Upgrade's name and icon, as the Store shows them.
func _item_look(id: String, color: Color) -> Dictionary:
	return {"name": ShopDefs.ITEMS[id]["name"], "icon": ShopDefs.ITEMS[id]["icon"], "color": color}


## Whether something can make you invisible now: not within INVIS_LOCKOUT of the last time you were.
func can_vanish() -> bool:
	return invis_left > 0.0 or invis_lockout <= 0.0


## A stat including temporary buffs.
func m(stat: String) -> float:
	var v: float = mods[stat]
	if _buffs.is_empty():
		return v
	for b: Dictionary in _buffs.values():
		if b["stat"] == stat:
			v += float(b["val"]) * int(b["stacks"])
	return v


func is_riding() -> bool:
	return riding_left > 0.0


## Chivalry rides a horse. A Mechanic builds a war chariot, which works much the same.
func has_mount() -> bool:
	return class_def().get("horse", false) or spec_id == "mechanic"


func mount_kind() -> String:
	return "chariot" if spec_id == "mechanic" else "horse"


func mount_name() -> String:
	return "Chariot" if spec_id == "mechanic" else "Horse"


## What the ride button is about right now: "chariot" or "horse". Your own mount, or the one you
## sit behind, or the friend's you could climb onto.
func ride_kind() -> String:
	var peer := ride_behind
	if peer == 0 and not is_riding() and not horse_ready() and can_board():
		peer = Net.nearby_horse(global_position)
	if peer != 0:
		var a: Avatar = Net.avatar(peer)
		return "chariot" if a != null and a.in_chariot else "horse"
	return mount_kind()


func carries(id: String) -> bool:
	return slots.has(id)


## An empty hand is an empty slot, even when it is the Monk's and can punch.
func _slot_free(i: int) -> bool:
	return slots[i] == null or slots[i] == "fists"


func has_empty_slot() -> bool:
	if class_def().get("one_weapon", false):
		return _slot_free(0)
	return _slot_free(0) or _slot_free(1)


## Class rules: some classes cannot use ranged weapons unless unlocked, and only classes trained for
## them wield Two-Handed weapons (ClassDefs.weapon_categories).
func can_use(id: String) -> bool:
	if not WeaponDefs.ALL.has(id):
		return false
	var exclusive: String = WeaponDefs.ALL[id].get("only", "")
	if exclusive != "" and exclusive != class_id:
		return false
	var for_spec: String = WeaponDefs.ALL[id].get("spec", "")
	if for_spec != "" and for_spec != spec_id:
		return false
	if class_def().get("own_weapon", false):
		return rig != null and id == rig.frame # (a Magitechian's machine, and nothing it finds)
	if class_id == "magician":
		# The Staff, and any one-handed melee weapon; no bows, guns or thrown things.
		return id == "staff" or (WeaponDefs.ALL[id]["kind"] == WeaponDefs.Kind.MELEE and not WeaponDefs.is_two_handed(id) and id != "bo")
	if class_id == "commander" and spec_id in ["warlock", "gunner"]:
		return id == ("war_staff" if spec_id == "warlock" else "musket")
	if class_def().get("no_weapons", false):
		return false
	if has_flag("bo_master"):
		return id == "bo"
	if id == "bo":
		return class_id == "monk"
	if WeaponDefs.is_two_handed(id) and not class_def().get("two_handed", false):
		return false
	if WeaponDefs.is_ranged(id):
		return bool(class_def()["ranged"]) or has_flag("ranged_ok")
	return true


func can_use_arrows() -> bool:
	for id: String in WeaponDefs.ALL:
		if WeaponDefs.uses_arrows(WeaponDefs.ALL[id]) and can_use(id):
			return true
	return false


func can_use_power(id: String) -> bool:
	var power: Dictionary = PowerDefs.ALL[id]
	if str(power.get("spec", spec_id)) != spec_id:
		return false
	return not power.get("arrow_effect", false) or can_use("musket") or can_use_arrows()


## throws: for a weapon with its own ammunition, how many it brings; -1 for a fresh one's share.
func give_weapon(id: String, throws := -1) -> void:
	if rig and not can_use(id):
		return
	if WeaponDefs.own_ammo(id) > 0:
		add_own_ammo(id, throws if throws >= 0 else WeaponDefs.own_ammo(id))
	if class_def().get("one_weapon", false):
		current = 0
		slots[0] = id
		_equip()
		return
	if _slot_free(current):
		slots[current] = id
	elif _slot_free(1 - current):
		current = 1 - current
		slots[current] = id
	else:
		_swap_slot_index()
		slots[current] = id
	_equip()


## A class's own weapon is never given up for one that was found (a Magician's staff): it cannot lie on the ground, so it would be gone for good. What is swapped is the other slot.
func _swap_slot_index() -> void:
	if keeps(slots[current]) and not keeps(slots[1 - current]):
		current = 1 - current


func keeps(id: Variant) -> bool:
	return id != null and str(id) != "fists" and (str(id) == "staff" or not WeaponDefs.lies_around(str(id)))


func add_arrows(n: int) -> void:
	arrows = mini(max_arrows(), arrows + n)


func ammo_of(id: String) -> int:
	return int(own_ammo.get(id, 0))


## More throws for a weapon with its own ammunition, up to what it can hold. Says how many were added.
func add_own_ammo(id: String, n: int) -> int:
	var was := ammo_of(id)
	own_ammo[id] = clampi(was + n, 0, WeaponDefs.own_ammo_max(id))
	return int(own_ammo[id]) - was


## Nothing left to shoot from this weapon: no arrows for a bow, no throws for a Rift Chakram.
func out_of_ammo(id: String) -> bool:
	if id == "" or not WeaponDefs.ALL.has(id):
		return false
	var d: Dictionary = WeaponDefs.ALL[id]
	if WeaponDefs.own_ammo(id) > 0:
		return ammo_of(id) <= 0
	return WeaponDefs.uses_arrows(d) and arrows <= 0


func heal(amount: float) -> void:
	var was := hp
	hp = minf(max_hp(), hp + amount)
	if rig:
		MagitechDeeds.healed(self, maxf(0.0, hp - was))
	heal_flash = 1.0


## Mending that comes from someone on your side (a Cartographer's lines, a Mercenary's Night Watch, a
## Paladin's Consecration): it heals, and the status bar says someone is at it.
## Dragon Spin's look: the Bo goes round, once for each of its strikes.
func start_spin_swing() -> void:
	_swing_keys = "bo_spin"
	_swing_time = 0.45
	_swing = 0.0


## Shield Wall: the next `amount` of harm, for `seconds`, is stopped.
func ward(amount: float, seconds: float) -> void:
	ward_hp = maxf(ward_hp, amount)
	ward_left = maxf(ward_left, seconds)


## Healing Mist: no more burning, poison or bleeding.
func cure() -> void:
	poison_left = 0.0
	bleed_left = 0.0
	burn_time = 0.0


## `by`: the friend whose field it is (their net id), who sees what it gave as green numbers.
## A friend's field, line or mist mends whoever stands in it.
func mended_by_friend(amount: float, by := 0) -> void:
	stands_in("friend_heal_left")
	var gained := minf(amount, max_hp() - hp)
	if hp < max_hp():
		friend_heal_left = 0.6
	heal(amount)
	if by != 0 and by != net_id() and gained > 0.0:
		_mended_by[by] = float(_mended_by.get(by, 0.0)) + gained


## Every half second, the healing friends' fields gave goes to their phones to show.
func _report_mending(delta: float) -> void:
	if _mended_by.is_empty():
		return
	_mended_wait -= delta
	if _mended_wait > 0.0:
		return
	_mended_wait = 0.5
	for by: int in _mended_by:
		if float(_mended_by[by]) >= 0.5:
			Net.healed_by(by, net_id(), float(_mended_by[by]))
	_mended_by.clear()


func show_support(message: String) -> void:
	support_message = message
	support_left = 2.8


func note_support(kind: int, other: String) -> void:
	if kind < 0 or kind >= support_counts.size():
		return
	support_counts[kind] += 1
	if kind == Net.Support.SAVE: # (help with a kill and a blow cut short are only counted, for the summary: Mario, 24 Dec)
		show_support("Saved %s" % other)


func say(text: String) -> void:
	toast = text
	toast_time = 2.0


func take_nearby_weapon() -> void:
	var p := nearby_weapon
	if p == null or not is_instance_valid(p) or not can_use(p.weapon_id):
		return
	if not has_empty_slot():
		_swap_slot_index()
		var old: Variant = slots[current]
		if old and old != "fists":
			world.drop_weapon(global_position - camera.global_basis.z * 1.2, old, _part_with(old))
	world.collect_weapon(self, p)
	nearby_weapon = null


## You can put down what you hold, as long as it can lie on the ground and you are left with
## something to fight with. A class's own weapon stays with it.
func can_drop_weapon() -> bool:
	var id: Variant = slots[current]
	if id == null or dead or spirit_left > 0.0 or is_riding():
		return false
	if not WeaponDefs.lies_around(id):
		return false
	return class_id == "monk" or slots[1 - current] != null


func drop_current_weapon() -> void:
	if not can_drop_weapon():
		return
	var spot := global_position - camera.global_basis.z * 1.6
	world.drop_weapon(spot, slots[current], _part_with(slots[current]))
	# It lies where it fell until you have walked away from it, or it would be back in your hand.
	shun_weapon = slots[current]
	shun_at = spot
	sfx("weapon_change", -3.0, 0.8)
	if class_id == "monk":
		slots[current] = "fists"
	else:
		slots[current] = null
		current = 1 - current
	_equip()


## A weapon with throws of its own (a Rift Chakram) is gone once the last is thrown: its slot is
## left empty (a Monk's hand goes back to its fists), and you hold whatever is in the other.
func _spent_weapon() -> void:
	var id := weapon_id()
	if WeaponDefs.own_ammo(id) <= 0 or ammo_of(id) > 0:
		return
	own_ammo.erase(id)
	if class_id == "monk":
		slots[current] = "fists"
	else:
		slots[current] = null
		if slots[1 - current] != null:
			current = 1 - current
	say("%s spent" % WeaponDefs.ALL[id]["name"])
	sfx("weapon_change", -3.0, 0.8)
	_equip()


## A weapon leaves your hands: the throws it had go with it (-1 for a weapon without its own).
func _part_with(id: String) -> int:
	if WeaponDefs.own_ammo(id) <= 0:
		return -1
	var left := ammo_of(id)
	own_ammo.erase(id)
	return left


func switch_weapon() -> void:
	if slots[1 - current] == null:
		return
	current = 1 - current
	sfx("weapon_change")
	_equip()


func _equip() -> void:
	for i in slots.size():
		if slots[i] != null and not WeaponDefs.ALL.has(str(slots[i])):
			slots[i] = null
	if slots[current] == null and slots[1 - current] != null:
		current = 1 - current
	var d := weapon_def()
	_melee_pending = -1.0
	_bashing = false
	_swing = 1.0
	_swing_keys = ""
	_bash_anim = 0.0
	_smear_left = 0.0
	_smear.visible = false
	_reload = 1.0
	zoomed = false
	_switch_anim = 0.25
	_cooldown = 0.2
	_flail_stacks = 0
	_vm_arrow.visible = false
	_vm_orb.visible = false
	if d.is_empty():
		_vm_mesh.equip("", true)
		return
	_vm_mesh.equip(weapon_id(), true)
	_dress_hand(d)
	if rig:
		magitech_dress()
	_vm_mesh.rotation.y = float(d.get("mesh_yaw", 0.0))
	_vm_mesh.visible = not (d.get("returning", false) and _axe_out) and not (d.has("tethered") and harpoon_out)
	_vm_root.scale = Vector3.ONE * float(d["scale"])
	_vm_left.visible = WeaponAnim.both_hands(d)
	if _vm_left.visible:
		_vm_left.mesh = _vm_mesh.mesh
	if WeaponDefs.uses_arrows(d):
		_vm_arrow.mesh = WeaponAnim.nocked_arrow()
		_vm_arrow.scale = Vector3.ONE * (0.34 / float(d["scale"]))
		_vm_arrow.position = Vector3(d.get("nock", Vector3.ZERO)) / float(d["scale"])
		_vm_arrow.rotation.z = -float(d.get("tilt", 0.0))
	elif d["kind"] == WeaponDefs.Kind.SPELL:
		_vm_orb.position = Vector3(0, 0.86, 0)
		_vm_orb.visible = true
	_refresh_light()


## The held weapon in the light of its place, and a hand on its grip. Bare fists and claws are hands.
func _dress_hand(d: Dictionary) -> void:
	if _vm_fist == null:
		return
	HeldLook.dress(_vm_mesh)
	if _vm_mesh.chain:
		HeldLook.dress(_vm_mesh.chain)
	var grip: Variant = WeaponAnim.grip(weapon_id(), d)
	_vm_fist.visible = grip != null
	_vm_forearm.visible = grip != null
	if grip == null:
		return
	var hand := MagitechLook.hand() if class_id == Magitech.ID else HeldLook.hand(ClassDefs.color(class_id))
	_vm_fist.mesh = hand[0]
	_vm_forearm.mesh = hand[1]
	HeldLook.dress(_vm_fist)
	HeldLook.dress(_vm_forearm)
	_vm_fist.position = grip
	_vm_fist.scale = Vector3.ONE * (WeaponAnim.HAND / float(d["scale"]))


## The forearm runs from the wrist to an elbow below the view, wherever the swing takes the hand.
func _pose_forearm() -> void:
	if _vm_fist == null or not _vm_forearm.visible:
		return
	_vm_forearm.visible = _vm_root.visible and _vm_mesh.visible
	_vm_fist.visible = _vm_forearm.visible
	if weapon_id() in WeaponAnim.STOCKED or weapon_id() in WeaponAnim.SLUNG:
		_vm_fist.position = _vm_root.basis.inverse() * (WeaponAnim.UNDER if weapon_id() in WeaponAnim.STOCKED else WeaponAnim.SLUNG_UNDER)
	var wrist := _vm_root.transform * _vm_fist.position
	var elbow := Vector3(wrist.x * 0.45 + 0.2, minf(-0.62, wrist.y - 0.3), wrist.z * 0.35 + 0.12)
	var back := (elbow - wrist).normalized()
	var side := Vector3.UP.cross(back).normalized()
	_vm_forearm.transform = Transform3D(Basis(side, back.cross(side), back) * WeaponAnim.HAND, wrist)


## Under Selvaria's darkest trees your own glow reaches further, as eyes get used to the dark (SelvaNight,
## 0 to 1). Only drawn: it changes nothing about who sees you.
var night_eyes := 0.0


## The glow you carry: a burning weapon or a Wayfinder's Lantern throws it further.
func _refresh_light() -> void:
	if _light == null:
		return
	var burning: bool = weapon_def().get("burns", false)
	var lantern := has_power("lantern")
	_light.light_energy = lerpf(1.7 if burning else 1.5 if lantern else 0.9, 0.15, _dawn_bright) * (1.0 + SelvaNight.EYES_LIGHT * night_eyes)
	_light.omni_range = (16.0 if burning else 18.0 if lantern else 11.0) * (1.0 + SelvaNight.EYES_REACH * night_eyes)


func toggle_zoom() -> void:
	if weapon_def().has("zoom_fov"):
		zoomed = not zoomed


func apply_look(dx: float, dy: float) -> void:
	var fov_scale := camera.fov / BASE_FOV
	_sway += Vector2(dx, dy) * 0.0042 * Game.sensitivity * fov_scale
	yaw -= dx * 0.0042 * Game.sensitivity * fov_scale
	pitch = clampf(pitch - dy * 0.0042 * Game.sensitivity * fov_scale, deg_to_rad(-82), deg_to_rad(82))
	rotation.y = yaw
	head.rotation.x = pitch


# --- Taking damage -----------------------------------------------------------

## Whatever happens because of it, a riposte or a thorn, is this player's doing.
func hurt(amount: float, from: Vector3, attacker: Zombie = null) -> void:
	var was := world.begin_act(self)
	_take_hurt(amount, from, attacker)
	world.end_act(was)


func _take_hurt(amount: float, from: Vector3, attacker: Zombie = null) -> void:
	if dead or guard_left > 0.0 or (is_riding() and has_flag("unstoppable")):
		return
	if strings and not strings.open:
		return # (their own troupe's rings and blows: only the heroes hurt the Puppeteer)
	if m("dodge") > 0.0 and randf() < m("dodge"):
		say("DODGE")
		return
	if has_flag("perfect_riposte") and _riposte_cd <= 0.0:
		_riposte_cd = AbilityNumbers.RIPOSTE_EVERY
		world.stun_around(global_position, AbilityNumbers.RIPOSTE_REACH, AbilityNumbers.RIPOSTE_STUN)
		sfx("block", 0.0)
		say("Perfect Riposte!")
		fire("riposte", {"z": attacker})
		return
	if stone_ward:
		_ward_breaks(attacker)
		return
	if rig and MagitechianKit.stops(self, attacker):
		return
	var dmg := amount * (1.0 - WorldLight.DOME_REDUCTION if dome_left > 0.0 else 1.0) * m("damage_taken") * (0.3 if mirror_guard_left > 0.0 else 1.0) * (POISON_HURT if poison_left > 0.0 else 1.0) * FerrymanKit.ward(self) * AscendantKit.hurt_scale(self) * (rig.hurt_scale(self, attacker) if rig else 1.0)
	var guardian := 0
	var share := 0.0
	if Net.active():
		# A Guardian nearby takes part of it.
		var cover: Target = world.best_cover(global_position)
		if cover:
			var pct := world.cover_of(cover)
			guardian = world.peer_of(cover)
			share = pct
			if cover is Player:
				(cover as Player).take_shared(dmg * pct * 0.6)
			else:
				Net.share_hit(world.peer_of(cover), dmg * pct * 0.6)
			dmg *= 1.0 - pct
	if is_riding():
		dmg *= m("riding_armor")
	if _shield_blocks(from):
		dmg *= 1.0 - minf(0.88, SHIELD_BASE + m("shield"))
		sfx("block", -6.0, 1.0, 0.1)
		if has_item("oathkeeper") and amount > 0.0:
			oath_reserve = minf(20.0, oath_reserve + 4.0)
		fire("block", {"attacker": attacker})
	if UpgradeKit.mirror_dodges(self, dmg):
		return
	if CrownUpgrades.open_door(self, dmg):
		return
	if has_flag("mana_shield") and mana > 0.0:
		var drained := minf(mana, dmg * 0.5)
		mana -= drained
		dmg -= drained
	if spec_id == "deepcaller" and TidecallerKit.serpent_of(self) != null:
		dmg *= 1.0 - TidecallerKit.SERPENT_GUARD
	if stone_skin > 0.0:
		dmg *= 1.0 - stone_skin
		if attacker and has_flag("recoil") and stone_skin >= SKIN_STRONG:
			attacker.take_damage(AbilityNumbers.RECOIL_DAMAGE, attacker.position - global_position, 1.0, attacker.centre())
	if has_flag("mirror_step"):
		_last_hit = dmg
		_last_hit_from = from
		_last_hit_left = AbilityNumbers.LONG_MIRROR if has_flag("long_mirror") else MIRROR_WINDOW
	if attacker and m("thorns") > 0.0:
		attacker.take_damage(m("thorns"), attacker.position - global_position, 1.0, attacker.centre())
	dmg = PathUpgrades.soul_link(self, dmg)
	dmg = TidecallerKit.on_hurt(self, dmg, attacker)
	dmg = ProfessionCapstone.catch_hit(self, dmg, from, attacker, amount)
	if rig:
		dmg = MagitechDeeds.soften(self, dmg)
	if dmg <= 0.0:
		return
	if guardian > 0 and share > 0.0 and world.now - _support_saved_at >= 2.0:
		var possible := dmg / maxf(1.0 - share, 0.01) - ward_hp
		if possible >= hp and dmg - ward_hp < hp:
			_support_saved_at = world.now
			Net.report_guardian_save(guardian, net_id())
	if ward_hp > 0.0:
		var stopped := minf(ward_hp, dmg)
		ward_hp -= stopped
		dmg -= stopped
		if ward_hp <= 0.0:
			ward_left = 0.0
		sfx("block", -6.0, 1.2, 0.1)
		if dmg <= 0.0:
			return
	hp -= dmg
	hurt_flash = 1.0
	hurt_from = from
	hurt_dir_time = 1.0
	_shake = 1.0
	if attacker:
		hit_by = attacker.display_name()
	damaged.emit(dmg, hit_by)
	var push := global_position - from
	push.y = 0
	if push.length_squared() > 0.001 and not TidecallerKit.steady(self):
		# A bridge has no sides, and a good blow can put you over the edge.
		var on_bridge := world.terrain.has_islands() and world.terrain.on_deck(global_position.x, global_position.z)
		var thrown: bool = on_bridge or (attacker != null and attacker.def.get("shoves", false))
		velocity += push.normalized() * (BRIDGE_KNOCK if thrown else 2.5)
		if thrown:
			velocity.y = maxf(velocity.y, 3.5)
	sfx("hurt", -3.0, 1.0, 0.2)
	if bot_peer == 0 and Game.vibration and world.now - _buzz_at > 0.3:
		_buzz_at = world.now
		Input.vibrate_handheld(45)
	if hp <= 0.0:
		_on_fatal()
		if dead:
			return
	fire("hurt", {"attacker": attacker})
	if rig:
		MagitechianKit.on_hurt(self, attacker, dmg)
	_check_low()


func _shield_blocks(from: Vector3) -> bool:
	if not class_def().get("shield", false):
		return false
	var to := from - global_position
	to.y = 0.0
	if to.length_squared() < 0.001:
		return true
	var limit := -0.1 if shield_tier >= 3 else 0.3
	return to.normalized().dot(-global_basis.z) > limit


func ignite(seconds: float) -> void:
	if has_flag("fire_proof") or guard_left > 0.0:
		return
	burn_time = maxf(burn_time, seconds)


## A creature's sting or blow that stuns: for just as long as it says (not shortened, as another
## player's stun is), unless you are already stunned or just shook one off.
func stun_by_creature(seconds: float) -> void:
	if _hard_control_blocked() or TidecallerKit.steady(self):
		return
	frozen_left = seconds
	is_iced = false
	say("Stunned!")


## Last Light: the boons this player has chosen at the Lantern Road's waystations (Boons).
var boons: Array[String] = []


## Drowning: in the Mist Tide outside the Lantern Barge's light, or out of your depth off an island.
func drown(amount: float, by := "the Mist Tide") -> void:
	if dead or guard_left > 0.0:
		return
	hp -= amount
	damaged.emit(amount, "the tide" if by == "the Mist Tide" else by)
	hurt_flash = maxf(hurt_flash, 0.25)
	if hp <= 0.0:
		hit_by = by
		_on_fatal()


var _under_sea := 0.0 # seconds out of your depth in an island's sea


## Out of your depth in the sea round an island: a few seconds to turn back, then you drown until you
## reach water you can stand in. Riding does not save you.
func _tick_sea(delta: float) -> void:
	if dead:
		return
	# The Ravine: a long way down onto rocks and surf. Nobody climbs back out.
	var t := world.terrain
	if not t.chasms.is_empty():
		if is_on_floor() and not t.in_chasm(global_position.x, global_position.z):
			_safe_spot = global_position
		if global_position.y < Terrain.CHASM_DEATH and t.in_chasm(global_position.x, global_position.z):
			if spirit_left > 0.0:
				_come_back()
				return
			hit_by = "the fall"
			guard_left = 0.0
			_kill()
			if not dead:
				global_position = _safe_spot # Undying Rage brings you back up
				velocity = Vector3.ZERO
			return
	if not world.isle_sea.too_deep(global_position):
		_under_sea = 0.0
		return
	if _under_sea == 0.0:
		say("Too deep! Swim back to the shore.")
	_under_sea += delta
	if _under_sea > IsleSea.GRACE:
		drown(IsleSea.DROWN * delta, "the sea")


## Caught in a Press Gang's net: you can fight and turn, but not move, for as long as it says.
func _hard_control_blocked() -> bool:
	return dead or guard_left > 0.0 or frozen_left > 0.0 or rooted_left > 0.0 or _drag_left > 0.0 or _status_immune > 0.0 or hoisted_left > 0.0


## Snared by a Springbough: hung by an ankle at `at` for `seconds` (the time it takes to struggle loose
## alone), able to look and fight but not to walk. An ally's blow on the snare cuts you down (unhoist).
func hoist(at: Vector3, seconds: float) -> void:
	if _hard_control_blocked() or is_riding() or TidecallerKit.steady(self):
		return
	hoisted_left = seconds
	_hoist_at = at
	velocity = Vector3.ZERO
	say("Snared!")


## Cut down, or the snare that held you is gone: you drop to the ground.
func unhoist(why := "Cut down!") -> void:
	if hoisted_left <= 0.0:
		return
	hoisted_left = 0.0
	_status_immune = CONTROL_RECOVERY
	velocity = Vector3(0, -1.0, 0)
	say(why)


func root_by_creature(seconds: float) -> void:
	if _hard_control_blocked() or TidecallerKit.steady(self):
		return
	rooted_left = maxf(rooted_left, seconds)
	say("Caught in a net!")


## Slowed by a creature (a wave knocking you off your feet): for just as long as it says.
## Poisoned by a creature (a mutant's sting, a spider's web, a snail's trail): the poison runs its
## course as yours would on them, unless you carry an antidote.
func poison_by_creature(seconds: float) -> void:
	if dead or guard_left > 0.0 or has_flag("antidote"):
		return
	if poison_left <= 0.0:
		say("Poisoned")
	poison_left = maxf(poison_left, seconds)


func slow_by_creature(seconds: float) -> void:
	if dead or guard_left > 0.0:
		return
	slowed_left = maxf(slowed_left, seconds)


## Hooked by the Harbourmaster's chain: hauled across the ground to `at`, stopping `stop` metres short.
const DRAG_SPEED := 20.0
const DRAG_MAX := 1.4 # however far it is, the haul ends after this long
var _drag_to := Vector3.INF
var _drag_stop := 2.0
var _drag_left := 0.0
func drag_to(at: Vector3, stop: float, stun_on_catch := 0.0) -> void:
	if _hard_control_blocked() or is_riding() or TidecallerKit.steady(self):
		return
	_drag_to = at
	_drag_stop = stop
	_drag_left = DRAG_MAX
	if stun_on_catch > 0.0:
		frozen_left = stun_on_catch
		is_iced = false
	say("Hooked!")


func is_dragged() -> bool:
	return _drag_left > 0.0


## A Harpooner's Haul on something too big to move: the rope hauls the Harpooner to it instead.
func haul_self_to(at: Vector3, stop: float) -> void:
	if dead or is_riding():
		return
	_drag_to = at
	_drag_stop = stop
	_drag_left = DRAG_MAX


## Haul's rope, a Harpooner's own business: what it caught (No Quarter) and what its harpoons
## marked (Flensing), each until when it counts. And whether the haul ends in a Grapple Slam.
var hauled := {}
var hunted := {}
# The Tidecaller (TidecallerKit): the Trident's thrusts for Skewer, a Tidewarden's Tide Shell and
# Unbroken Sea, a Stormcaller's spears for Maelstrom and its Squall Step, and what the Trident last struck.
var trident_thrusts := 0
var trident_frame := -1
var skewering := false
var trident_prey: Zombie
var shell_hp := 0.0
var shell_max := 0.0
var shell_left := 0.0
var unbroken_cd := 0.0
var spears_thrown := 0
var _squall_t := -1.0
var _squall_from := Vector3.ZERO
var _squall_to := Vector3.ZERO
var _tide_shell: TideShell
# The Ferryman (FerrymanKit): the Crossing under way, a Tollkeeper's obols and debtors, a Psychopomp's
# souls, and the timers of the Last Ferry and the Gate of the Dead.
var obols := 0
var debtors := {}
var souls := 0
var oarlock := false
var second_trip_left := 0.0
var death_gate_left := 0.0
var _cross_t := -1.0
var _cross_from := Vector3.ZERO
var _cross_to := Vector3.ZERO
var _cross_struck := {}
var _soul_ring: SoulRing
var _aura_tick := 0.0


func start_cross(from: Vector3, to: Vector3) -> void:
	_cross_from = from
	_cross_to = to
	_cross_t = 0.0
	_cross_struck.clear()
	guard_left = maxf(guard_left, FerrymanKit.CROSS_TIME)


## The skiff glides over the ground, the Ferryman in it; whatever it passes is shoved aside.
func _tick_cross(delta: float) -> void:
	_cross_t += delta / FerrymanKit.CROSS_TIME
	var f := minf(_cross_t, 1.0)
	var at := _cross_from.lerp(_cross_to, f)
	at.y = world.ground_at(at) + 0.3 + sin(f * PI) * 0.15
	global_position = at
	velocity = Vector3.ZERO
	FerrymanKit.on_cross_step(self, _cross_from, at, _cross_struck)
	if _cross_t >= 1.0:
		_cross_t = -1.0
		global_position = _cross_to + Vector3.UP * 0.04
		_was_on_floor = true
		_land_dip = 0.6
		FerrymanKit.on_cross_end(self, _cross_from, _cross_to)


## A Stormcaller's Squall Step: thrown back on the wind as the spear leaves the hand.
const SQUALL_TIME := 0.22
func squall_step(offset: Vector3) -> void:
	var dir := Vector3(offset.x, 0, offset.z)
	if dir.length() < 0.1:
		return
	_squall_from = global_position
	_squall_to = leap_landing(global_position, dir.normalized(), dir.length())
	_squall_t = 0.0


func _tick_squall(delta: float) -> void:
	_squall_t += delta / SQUALL_TIME
	var f := minf(_squall_t, 1.0)
	var at := _squall_from.lerp(_squall_to, 1.0 - pow(1.0 - f, 2.0))
	at.y = world.ground_at(at) + sin(f * PI) * 0.35
	global_position = at
	velocity = Vector3.ZERO
	if _squall_t >= 1.0:
		_squall_t = -1.0
		global_position = _squall_to + Vector3.UP * 0.04
		_was_on_floor = true
		_land_dip = 0.4


func is_crossing() -> bool:
	return _cross_t >= 0.0


func set_souls(n: int) -> void:
	if n == souls and (_soul_ring == null or _soul_ring.count == n):
		return
	souls = n
	if _soul_ring == null and n > 0:
		_soul_ring = SoulRing.new()
		add_child(_soul_ring)
	if _soul_ring:
		_soul_ring.set_count(n)
	if Net.active():
		Net.souls(net_id(), n)


func _tick_ferryman(delta: float) -> void:
	second_trip_left = maxf(0.0, second_trip_left - delta)
	death_gate_left = maxf(0.0, death_gate_left - delta)
	if has_flag("obol_speed") and obols > 0:
		keep_buff("obol_speed", "speed", FerrymanKit.OBOL_SPEED * obols)
	_aura_tick -= delta
	if _aura_tick <= 0.0:
		_aura_tick = 1.0
		FerrymanKit.soul_aura(self)
var slam_on_arrival := false


## Carried by a friend's skiff, a Boatman's: moved with it to where it grounds.
func carried_to(at: Vector3) -> void:
	if dead or is_riding():
		return
	_drag_to = at
	_drag_stop = 0.3
	_drag_left = DRAG_MAX
	guard_left = maxf(guard_left, FerrymanKit.CROSS_TIME)
	say("Ferried!")


## Hauled in by a rival Harpooner's rope (from their phone).
func hauled_by_rival(at: Vector3) -> void:
	if dead or guard_left > 0.0 or is_riding():
		return
	_drag_to = at
	_drag_stop = 0.6
	_drag_left = DRAG_MAX
	say("Hauled in!")


## A Siren's song: drawn toward `at` at `speed` metres a second, on top of your own walking, for as long
## as it is sung (VaelMind.sing says so again every frame).
var _lure_at := Vector3.INF
var _lure_speed := 0.0
var _lure_left := 0.0
func lure(at: Vector3, speed: float, why := "The song draws you in...") -> void:
	if dead or guard_left > 0.0:
		return
	if _lure_left <= 0.0:
		say(why)
	_lure_at = at
	_lure_speed = speed
	_lure_left = 0.15


func is_lured() -> bool:
	return _lure_left > 0.0


## Another player's ability. It does not last as long on a person as on the undead.
func apply_status(kind: int, seconds: float) -> void:
	if dead or guard_left > 0.0:
		return
	var secs := seconds * PVP_STATUS
	if kind in [Net.Status.FREEZE, Net.Status.STUN, Net.Status.ROOT] and _hard_control_blocked():
		return
	match kind:
		Net.Status.FREEZE:
			frozen_left = secs
			is_iced = true
			say("Frozen!")
		Net.Status.STUN:
			frozen_left = secs
			is_iced = false
			say("Stunned!")
		Net.Status.SLOW:
			slowed_left = maxf(slowed_left, secs)
		Net.Status.POISON:
			if not has_flag("antidote"):
				poison_left = maxf(poison_left, seconds)
				say("Poisoned")
		Net.Status.BLEED:
			if not has_flag("antidote"):
				bleed_left = maxf(bleed_left, seconds)
				say("Bleeding")
		Net.Status.BURN:
			ignite(secs)
		Net.Status.ROOT:
			rooted_left = maxf(rooted_left, secs)
			say("Rooted!")
		Net.Status.REVEAL:
			# A flare's light: no hiding in it.
			if invis_left > 0.0:
				invis_left = 0.0
				say("Revealed!")
			invis_lockout = maxf(invis_lockout, seconds)
		Net.Status.BLIND:
			# Blinded (Net.Status.BLIND): the edges of sight close in, as in a Nightfall.
			night_blind_left = maxf(night_blind_left, secs)
			say("Lost in the fog!")


## The deadly fog: no armour or dodge helps against it, though a moment of invincibility does.
func fog_hurt(amount: float) -> void:
	if dead or guard_left > 0.0:
		return
	hp -= amount
	hurt_flash = maxf(hurt_flash, 0.35)
	hit_by = "the fog"
	last_foe = 0
	damaged.emit(amount, hit_by)
	if hp <= 0.0:
		_on_fatal()


func _on_fatal() -> void:
	if strings:
		if not strings.spared():
			_kill()
		return
	if ProfessionCapstone.lethal(self):
		return
	if class_id == "ferryman" and FerrymanKit.gate_of_the_dead(self):
		return
	if rig and MagitechianKit.phoenix(self):
		return
	_kill()


const LOW_HEALTH := 0.3 # "under 30% health": what the "low" triggers wait for


func _check_low() -> void:
	if hp < max_hp() * LOW_HEALTH:
		if _low_armed:
			_low_armed = false
			fire("low", {})
	elif hp > max_hp() * 0.45:
		_low_armed = true


## Standing up again, in a multiplayer game.
## A shrine's blessing (MesenllaBuilder.shrine): the stag's swiftness, the bear's strength in every
## kind of blow, or the spring's healing, for a while.
const BLESSING_TIME := {"stag": 30.0, "bear": 30.0, "spring": 15.0, "god_1": 60.0, "god_2": 60.0, "god_3": 60.0, "god_4": 60.0}
const BLESSING_WORDS := {"stag": "Shrine of the Stag: swifter for 30 seconds", "bear": "Shrine of the Bear: harder blows for 30 seconds",
	"spring": "Shrine of the Spring: healing for 15 seconds", "god_1": "Thaleon's blessing: healing for a minute",
	"god_2": "Ilyria's blessing: harder blows for a minute", "god_3": "Orvane's blessing: swifter and harder to hurt for a minute",
	"god_4": "Kerys' blessing: truer shots for a minute"}
## Royal Jelly (a broken Beehive's): all your strength back at once. Every ability's wait is over, a
## caster's mana is full, and for a while you strike and cast a quarter quicker.
func royal_jelly() -> void:
	heal(max_hp())
	mana = max_mana()
	_riposte_cd = 0.0
	_kill_shot_cd = 0.0
	_sacred_cd = 0.0
	_rage_cd = 0.0
	unbroken_cd = 0.0
	for stat: String in ["melee_rate", "spell_rate"]:
		_buffs["royal_jelly_" + stat] = {"stat": stat, "val": PowerDefs.JELLY_RATE, "left": PowerDefs.JELLY_TIME, "stacks": 1}
	say("Royal Jelly\n" + PowerDefs.food_description("royal_jelly"))
	sfx("level", -2.0)


## Fontanova's gods (FontaRites): what each one's blessing gives.
const GOD_REGEN := 5.0
const GOD_DAMAGE := 0.3
const GOD_SPEED := 0.25
const GOD_GUARD := -0.2
const GOD_AIM := 0.4
const GOD_HEAL := 30.0 # Thaleon's, at once


## What a lesser god of Fontanova gives, in so many words: the waking altar's banner says it, and so
## does the blessing when it comes.
static func god_gift(god: int) -> String:
	var secs := int(BLESSING_TIME["god_%d" % god])
	match god:
		1: return "healing: %d now, then %d health/s for %d s" % [int(GOD_HEAL), int(GOD_REGEN), secs]
		2: return "+%d%% damage for %d s" % [roundi(GOD_DAMAGE * 100.0), secs]
		3: return "+%d%% speed and %d%% less damage for %d s" % [roundi(GOD_SPEED * 100.0), roundi(-GOD_GUARD * 100.0), secs]
		4: return "+%d%% ranged damage for %d s" % [roundi(GOD_AIM * 100.0), secs]
	return ""
func bless(blessing: String) -> void:
	var secs: float = BLESSING_TIME.get(blessing, 20.0)
	match blessing:
		"stag":
			_buffs["shrine_stag"] = {"stat": "speed", "val": 0.25, "left": secs, "stacks": 1}
		"bear":
			for stat: String in ["melee_damage", "ranged_damage", "spell_damage"]:
				_buffs["shrine_bear_" + stat] = {"stat": stat, "val": 0.25, "left": secs, "stacks": 1}
		"god_1":
			_buffs["god_thaleon"] = {"stat": "regen", "val": GOD_REGEN, "left": secs, "stacks": 1}
			heal(GOD_HEAL)
		"god_2":
			for stat: String in ["melee_damage", "ranged_damage", "spell_damage"]:
				_buffs["god_ilyria_" + stat] = {"stat": stat, "val": GOD_DAMAGE, "left": secs, "stacks": 1}
		"god_3":
			_buffs["god_orvane"] = {"stat": "speed", "val": GOD_SPEED, "left": secs, "stacks": 1}
			_buffs["god_orvane_guard"] = {"stat": "damage_taken", "val": GOD_GUARD, "left": secs, "stacks": 1}
		"god_4":
			_buffs["god_kerys"] = {"stat": "ranged_damage", "val": GOD_AIM, "left": secs, "stacks": 1}
		_:
			_buffs["shrine_spring"] = {"stat": "regen", "val": 4.0, "left": secs, "stacks": 1}
			heal(20.0)
	if blessing.begins_with("god_"):
		# Given the moment the altar is held: said in full, so you know what you have and for how long.
		var god := int(blessing.substr(4))
		say(BLESSING_WORDS[blessing])
		if bot_peer == 0 and world and world.director:
			world.director.local_banner("%s's blessing is yours now: %s" % [FontaRites.GOD_NAMES[god], god_gift(god)], 4.0)
	sfx("level", -4.0)


func respawn(at: Vector3) -> void:
	# Never back on your feet inside a Mist Storm: just outside it instead.
	var storm: MistStorm = world.storm_at(at) if world else null
	if storm and storm.escape(at) != Vector3.INF:
		at = storm.escape(at)
	dead = false
	hp = max_hp()
	mana = 0.0 if class_def().get("ki", false) else max_mana()
	stone_skin = 0.0
	spirit_left = 0.0
	_vm_root.visible = true
	burn_time = 0.0
	poison_left = 0.0
	bleed_left = 0.0
	frozen_left = 0.0
	slowed_left = 0.0
	rooted_left = 0.0
	hoisted_left = 0.0
	spore_left = 0.0
	hunted_left = 0.0
	tick_on = 0
	ticked_left = 0.0
	pack_left = 0.0
	if _spore_light:
		_spore_light.visible = false
	_drag_left = 0.0
	slam_on_arrival = false
	_lure_left = 0.0
	_status_immune = 0.0
	guard_left = 2.5
	last_foe = 0
	velocity = Vector3.ZERO
	input_move = Vector2.ZERO
	input_fire = false
	input_jump = false
	_leap_t = -1.0
	ascending = ""
	deicide_on = null
	changed_left = 0.0
	_buffs.erase("changed")
	_rift_targets.clear()
	cancel_art_aim()
	_cast_kind = ""
	ride_behind = 0
	passenger = 0
	if at.distance_to(global_position) > 3.0: # back somewhere else: off the ladder or the deck you fell on (LL-155)
		aboard = -1
		_deck_yaw = INF
		deck_climb = 0.0
		canopy = false
		climbing = -1
		if has_meta("ladder_move"):
			remove_meta("ladder_move")
	if bot_peer == 0:
		camera.current = true
	global_position = Vector3(at.x, world.ground_at(at) + 0.05, at.z)
	head.position.y = 1.58
	_equip()


func is_unseen() -> bool:
	return invis_left > 0.0 or spirit_left > 0.0 or in_mist


## Firelight shows you to everything out in the dark, and so does a torch in your hand. On Selvaria a
## thicket hides you, and the hunt's quarry is seen from further (SelvaHunt.sight_for).
func sight_factor() -> float:
	var f := maxf(0.15, m("sight")) * (WorldLight.SEEN_IN_LIGHT if is_lit() else 1.0)
	if world and world.selva_hunt:
		f *= world.selva_hunt.sight_for(self)
	return f


## Burning counts: you are your own torch. So do a Glowcap's spores.
func is_lit() -> bool:
	return _lit or burn_time > 0.0 or spore_left > 0.0 or hunted_left > 0.0 or tick_on != 0


## Venadora's Horn has made you one of the Pack for `seconds`, this much quicker.
func join_pack(seconds: float, speed: float) -> void:
	pack_left = maxf(pack_left, seconds)
	_pack_speed = speed
	if bot_peer == 0 and world.player == self:
		say("You run with the Pack!")


## A Bloodtick has dropped onto you (its body's net id), or let go (0). Each phone keeps its own player's.
func latch_tick(id: int) -> void:
	if id != 0 and tick_on == 0:
		say("Bloodtick on your back!\nA friend's hit or the lit lodge removes it")
	tick_on = id
	ticked_left = 1.0 if id != 0 else 0.0
	_tick_sip = 0.0


## While a Bloodtick is on you, it drinks; once its body is gone (killed, burned off), so is it.
func _tick_drinks(delta: float) -> void:
	var tick := world.zombie_by_id(tick_on)
	if tick == null or not tick.is_alive() or tick.type_id != "bloodtick":
		latch_tick(0)
		return
	_tick_sip += delta
	if _tick_sip >= 1.0:
		_tick_sip -= 1.0
		hurt(SelvaWildMind.DRAIN, tick.position, tick)


## Venadora's Horn Call blown (VenaMind): the hunt sees you for `seconds`, wherever you are.
func hunted_by_horn(seconds: float) -> void:
	hunted_left = maxf(hunted_left, seconds)
	say("The hunt sees you!")


## Coated in a Glowcap's spores (MistSeal.Style.SPORE): you glow green for `seconds`, so no thicket hides
## you and the dead see you from further away. Each phone coats its own player.
func spore_coat(seconds: float) -> void:
	if spore_left <= 0.0:
		say("Glowing with spores!")
	spore_left = maxf(spore_left, seconds)
	if _spore_light == null:
		_spore_light = OmniLight3D.new()
		_spore_light.light_color = Color(0.55, 1.0, 0.72)
		_spore_light.omni_range = 6.0
		_spore_light.shadow_enabled = false
		_spore_light.position = Vector3.UP * 1.0
		add_child(_spore_light)
	_spore_light.visible = true


func look_direction() -> Vector3:
	return -camera.global_basis.z


## The seconds a Magitechian had left are over (Not Done Yet).
func fall_at_last() -> void:
	hp = 0.0
	_kill()


func _kill() -> void:
	if not capstone.is_empty():
		ProfessionCapstone.cleanup(self)
	if has_item("undying_rage") and _rage_cd <= 0.0:
		_rage_cd = RAGE_COOLDOWN
		rage_left = RAGE_TIME
		hp = max_hp() * 0.3
		burn_time = 0.0
		say("Undying Rage!")
		hurt_flash = 1.0
		world.fx_ring(global_position, 6.0, Color(1.0, 0.25, 0.1))
		sfx("blast", -2.0, 0.8)
		return
	hp = 0.0
	dead = true
	obols = 0
	set_souls(0)
	debtors.clear()
	oarlock = false
	input_fire = false
	if is_riding():
		dismount()
	_drag_left = 0.0
	slam_on_arrival = false
	_lure_left = 0.0
	if has_power(PowerDefs.CROWN):
		# The crown falls where you do, for someone else to take.
		powers.erase(PowerDefs.CROWN)
		world.spawn_pickup_at(global_position, Pickup.Kind.POWER, PowerDefs.CROWN)
		if bot_peer == 0 and world.director:
			world.director.local_banner("The Sunken Crown falls from your head", 3.0)
	if has_power(PowerDefs.EYE):
		# The oracle's sight does not outlive you: it is gone for good, not left for anyone.
		powers.erase(PowerDefs.EYE)
		if bot_peer == 0 and world.director:
			world.director.local_banner("The Oracle's Eye goes dark. Its sight is lost", 3.0)
	if trophies > 0:
		# What you carried for the Trophy Hall lies where you fell, for someone else to carry on (while
		# the Hall still wants trophies).
		if world.selva_hall and not world.selva_hall.open:
			for k in trophies:
				world.spawn_pickup_at(global_position + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * 0.7, Pickup.Kind.TROPHY, "trophy")
		trophies = 0
	if has_power(PowerDefs.MANTLE):
		powers.erase(PowerDefs.MANTLE)
		if bot_peer == 0 and world.director:
			world.director.local_banner("The Mantle of Leaves falls to dust", 3.0)
	if has_power(PowerDefs.HART):
		powers.erase(PowerDefs.HART)
		if bot_peer == 0 and world.director:
			world.director.local_banner("The Heart of the White Hart stops. Its strength is gone", 3.0)
	world.on_player_died(self)


# --- Levels and abilities ----------------------------------------------------

func xp_needed() -> int:
	return Magitech.EXTRA_XP if rig and level >= ClassDefs.MAX_LEVEL else ClassDefs.xp_for_level(level)


## Nothing more to gain: level 10, and for a Magitechian the upgrades it goes on fitting after that.
func at_top() -> bool:
	return level >= ClassDefs.MAX_LEVEL and (rig == null or rig.extra >= Magitech.EXTRA_LEVELS or rig.deck.is_empty())


func record_combat_xp(credit: float, shared := false) -> void:
	if dead or at_top() or world.director == null:
		return
	var elapsed := world.director.elapsed
	if shared:
		_shared_xp_waiting += ClassDefs.combat_xp(elapsed, credit)
	else:
		_combat_xp_waiting += ClassDefs.combat_xp(elapsed, credit)
	_award_match_xp(elapsed, false)


func _award_match_xp(elapsed: float, include_survival := true) -> void:
	var earned := 0
	if include_survival:
		var survival := maxi(_survival_xp_paid, ClassDefs.survival_xp(elapsed))
		earned = survival - _survival_xp_paid
		_survival_xp_paid = survival
	var room := maxi(0, ClassDefs.combat_allowance(elapsed) - _combat_xp_paid)
	var personal := mini(room, floori(_combat_xp_waiting))
	_combat_xp_waiting -= personal
	# Team credit can contribute at most one tenth of the combat budget, even in a full lobby.
	var shared_limit := ceili(ClassDefs.combat_allowance(elapsed) * ClassDefs.SHARED_COMBAT_LIMIT)
	var shared := mini(room - personal, mini(floori(_shared_xp_waiting), maxi(0, shared_limit - _shared_xp_paid)))
	_shared_xp_waiting -= shared
	_shared_xp_paid += shared
	_combat_xp_paid += personal + shared
	if earned + personal + shared > 0:
		add_xp(earned + personal + shared, not include_survival and personal > 0)


func add_xp(n: int, combat_guard := true) -> void:
	if at_top():
		return
	xp += n
	while xp >= xp_needed() and not at_top():
		xp -= xp_needed()
		if level >= ClassDefs.MAX_LEVEL:
			rig.extra += 1
		else:
			level += 1
		points += 1
		level_flash = 1.0
		# A kill can grant breathing room. A timer or a teammate's kill cannot interrupt incoming damage.
		if combat_guard:
			guard_left = maxf(guard_left, LEVEL_UP_GUARD)
		sfx("level", -2.0)
		# Everyone sees someone grow stronger: a golden ring, and motes rising around them.
		world.fx_ring(global_position, 3.4, LEVEL_GOLD)
		world.fx_rise(global_position, LEVEL_GOLD)
		say(_fit_call() if rig else "Level 10! Finish your skill tree" if level == ClassDefs.MAX_LEVEL else "Level %d! Choose an ability" % level)
	if rig and rig.style == "wild":
		fit_wild()
	if at_top():
		xp = 0


## In the Sandbox the whole tree is yours from the start.
func grant_all_points() -> void:
	level = ClassDefs.MAX_LEVEL
	xp = 0
	points = ClassDefs.MAX_LEVEL - 1 - chosen.size()
	if rig:
		points = maxi(0, mini(rig.deck.size(), ClassDefs.MAX_LEVEL - 1 + Magitech.EXTRA_LEVELS - chosen.size()))
		rig.extra = Magitech.EXTRA_LEVELS
		if rig.style == "wild":
			fit_wild()


func tree_data() -> Dictionary:
	return AbilityData.tree(class_id)


func next_step() -> int:
	return chosen.size()


## The options of each step of this character's path, in order. After the shared steps comes the
## choice of specialization, and its branch only appears here once one has been taken.
func steps() -> Array:
	if rig:
		return []
	var t := tree_data()
	var out: Array = (t["core"] as Array).duplicate()
	var entries: Array = []
	for spec: Dictionary in t["specs"]:
		entries.append(spec["entry"])
	out.append(entries)
	if spec_id != "":
		var spec := spec_def()
		out.append_array(spec["path"])
		out.append([spec["final"]])
	return out


# --- The Magitechian's machine (MagitechianKit) ------------------------------------------------------

## Fits one of the upgrades on offer. False if there is nothing to fit it with, or it is not on offer.
func choose_upgrade(card: String) -> bool:
	if rig == null or points <= 0 or not rig.deal().has(card):
		return false
	points -= 1
	chosen[chosen.size()] = card
	sfx("fit", -2.0)
	MagitechianKit.fit(self, card)
	return true


## What its weapon becomes. False if it may not, or not that.
func choose_evolution(evo: String) -> bool:
	if rig == null or not rig.may_evolve(self) or not Magitech.evolutions_of(rig.frame).has(evo):
		return false
	MagitechianKit.evolve(self, evo)
	return true


## Choices to be made on the upgrade screen: points, and a weapon that may become something else.
func waiting() -> int:
	return points + int(rig != null and rig.may_evolve(self))


func _fit_call() -> String:
	if level == Magitech.EVOLVES and rig.evo == "":
		return "Level %d! Your weapon is ready to change" % level
	return "Level %d! Fit an upgrade" % level if rig.extra == 0 else "Fit another upgrade"


## Wild Current: the deck fits itself.
func fit_wild() -> void:
	if rig.may_evolve(self):
		choose_evolution(Magitech.evolutions_of(rig.frame).pick_random())
	while points > 0:
		points -= 1
		chosen[chosen.size()] = "wild"
		var got: Array[String] = []
		for i in int(rig.v("wild", "n")):
			if rig.deck.is_empty():
				break
			var card: String = rig.deck.pick_random()
			MagitechianKit.fit(self, card)
			got.append(Magitech.title(card))
		if not got.is_empty():
			sfx("fit", -2.0)
			say(" and ".join(got))


func fit_ability(a: Dictionary) -> void:
	_apply_ability(a)


## The parts on the weapon in hand, and on the pack others see.
func magitech_dress() -> void:
	if _vm_mesh == null or bot_peer != 0:
		return
	if weapon_def().get("magitech", false):
		MagitechLook.arm(_vm_mesh, weapon_id(), rig.cards, 2, rig.evo)
		for part in _vm_mesh.get_children():
			if part is MeshInstance3D and str(part.name) in ["Fitted0", "Grown0"] and (part as MeshInstance3D).mesh:
				HeldLook.dress(part)
	else:
		MagitechLook.arm(_vm_mesh, "", [], 2)


func magitech_recoil(kick: float) -> void:
	_kick = kick
	invis_left = 0.0


func magitech_noise(radius: float) -> void:
	_noise(radius)


func magitech_jam(secs: float) -> void:
	_cooldown = maxf(_cooldown, secs)
	sfx("spark_bounce", -6.0, 0.5)


func note_magitech_poison(dps: float) -> void:
	_note_poison(dps)


func add_magitech_buff(stat: String, val: float, secs: float, from := "") -> void:
	_buffs["magitech_" + stat + from] = {"stat": stat, "val": val, "left": secs, "stacks": 1}


## Blink Relay: as far ahead as there is room, over low things but never through a wall.
func magitech_blink(far: float) -> void:
	var dir := -global_basis.z
	dir.y = 0.0
	dir = dir.normalized()
	for i in ceili(far / 0.5):
		if test_move(global_transform, dir * 0.5):
			if test_move(global_transform.translated(Vector3.UP * 0.7), dir * 0.5):
				break
			global_position += Vector3.UP * 0.7
		global_position += dir * 0.5
		if world.terrain.has_islands() and not world.terrain.is_walkable(global_position.x + dir.x * 0.6, global_position.z + dir.z * 0.6):
			break
	reset_physics_interpolation()


## Whether this character can take a profession: one that has to be earned is open only to a person
## whose phone has earned it, never to a bot.
func spec_open(spec: Dictionary) -> bool:
	return not spec.has("earned") or (bot_peer == 0 and Game.owns_spec(spec))


func spec_def() -> Dictionary:
	for spec: Dictionary in tree_data()["specs"]:
		if spec["id"] == spec_id:
			return spec
	return {}


## One step at a time. Taking an option locks the others, and picking a specialization
## locks the other two branches for this game.
func choose_ability(step: int, index: int) -> bool:
	var all := steps()
	if points <= 0 or step != next_step() or step >= all.size():
		return false
	var options: Array = all[step]
	if index < 0 or index >= options.size():
		return false
	if step == CORE_STEPS and not spec_open((tree_data()["specs"] as Array)[index]):
		return false
	var a: Dictionary = options[index]
	chosen[step] = a["id"]
	points -= 1
	if step == CORE_STEPS:
		spec_id = (tree_data()["specs"] as Array)[index]["id"]
	_apply_ability(a)
	if step == CORE_STEPS:
		spec_chosen()
		for item: String in ShopDefs.for_class(class_id):
			if has_item(item) and ShopDefs.ITEMS[item].has("effect"):
				_apply_ability({"id": item, "name": ShopDefs.ITEMS[item]["name"], "icon": ShopDefs.ITEMS[item]["icon"], "on": [ShopDefs.ITEMS[item]["effect"].duplicate(true)]})
	if class_id == "cartographer":
		CartographerKit.retune(self)
	sfx("ui_choose", -3.0)
	if a.get("final", false):
		say("%s unlocked" % a["name"])
	return true


func _apply_ability(a: Dictionary) -> void:
	if a.get("capstone", false):
		flags["profession_capstone"] = true
	var was_hp := max_hp()
	var add: Dictionary = a.get("add", {})
	for k: String in add:
		mods[k] = float(mods[k]) + float(add[k])
	if a.get("flag", "") != "":
		flags[a["flag"]] = true
		if a["flag"] == "art_summoner":
			world.prepare_allies("revenant", 3)
		elif a["flag"] == "art_swap":
			world.prepare_allies("decoy", 3)
		elif a["flag"] == "swap_legion":
			world.prepare_allies("mirror", 3)
		elif a["flag"] == "spirit_walker":
			world.prepare_allies("body", 1)
	if max_hp() > was_hp:
		hp += max_hp() - was_hp
	hp = minf(hp, max_hp())
	if add.has("mana"):
		mana += float(add["mana"])
	if add.has("wolves"):
		world.prepare_allies(pet_kind(), int(m("wolves")))
	for e: Dictionary in a.get("on", []):
		if e["do"] == "summon":
			world.prepare_allies(e["kind"], int(e["n"]) + int(m("summon_extra")))
		elif e["do"] == "raise":
			world.prepare_allies("skeleton", 3)
		var entry := e.duplicate()
		entry["cd_left"] = 0.0
		entry["count"] = 0
		entry["from"] = a["id"] # for the HUD's counters
		entry["from_name"] = a["name"]
		entry["from_icon"] = a["icon"] if str(a["icon"]) != "" else "star+up"
		entry["timer"] = 1.0 if e.get("soon", false) else float(e.get("secs_every", 0.0))
		if e["when"] == "take":
			_act(entry, {})
			continue
		if not _triggers.has(e["when"]):
			_triggers[e["when"]] = []
		_triggers[e["when"]].append(entry)


func fire(event: String, ctx: Dictionary) -> void:
	if not dead and ProfessionCapstone.learned(self):
		ProfessionCapstone.event(self, event, ctx)
	if dead or not _triggers.has(event):
		return
	for e: Dictionary in _triggers[event]:
		if float(e["cd_left"]) > 0.0:
			continue
		if e["do"] in ["mastery", "barrage"] and not ProfessionMastery.eligible(self, e, ctx):
			continue
		if e.has("nth"):
			e["count"] = int(e["count"]) + 1
			if int(e["count"]) % int(e["nth"]) != 0:
				continue
		if e.has("chance") and randf() >= float(e["chance"]):
			continue
		e["cd_left"] = float(e.get("cd", 0.0))
		_act(e, ctx)


func _tick_triggers(delta: float) -> void:
	for event: String in _triggers:
		for e: Dictionary in _triggers[event]:
			if float(e["cd_left"]) > 0.0:
				e["cd_left"] = float(e["cd_left"]) - delta
			if event == "every":
				e["timer"] = float(e["timer"]) - delta
				if float(e["timer"]) <= 0.0:
					if e.get("riding", false) and not is_riding():
						continue
					if _act(e, {}) == false:
						e["timer"] = 0.4 # nothing to act on yet, so look again soon
					elif e["do"] == "trap":
						e["timer"] = maxf(2.0, float(e["secs_every"]) + m("trap_cd"))
					else:
						e["timer"] = float(e["secs_every"])


## Runs one ability effect. Returns false when there was nothing to do, so timers retry soon.
func _act(e: Dictionary, ctx: Dictionary) -> Variant:
	var z: Zombie = ctx.get("z")
	var here := global_position
	match e["do"]:
		"barrage":
			MasteryBarrage.launch(self, e, ctx)
		"mastery":
			var was := world.begin_act(self)
			ProfessionMastery.apply(self, e, ctx)
			world.end_act(was)
		"heal":
			if hp < max_hp():
				heal(float(e["n"]))
		"mana":
			mana = minf(max_mana(), mana + float(e["n"]))
		"arrows":
			add_arrows(int(e["n"]))
		"buff":
			var key: String = e["key"]
			if not _buffs.has(key):
				_buffs[key] = {"stat": e["stat"], "val": e["val"], "left": 0.0, "stacks": 0}
			_buffs[key]["stacks"] = mini(int(e.get("max", 1)), int(_buffs[key]["stacks"]) + 1)
			_buffs[key]["left"] = e["secs"]
			if e.get("here", false):
				stands_in(key)
		"stun":
			if z:
				z.stun(float(e["secs"]))
			elif ctx.has("rival"):
				status_on(ctx["rival"], Net.Status.STUN, float(e["secs"]))
		"stun_attacker":
			var at: Zombie = ctx.get("attacker")
			if at:
				at.stun(float(e["secs"]))
		"mark":
			if z:
				z.mark(float(e["mult"]), float(e["secs"]))
		"reveal":
			if z:
				z.reveal_left = float(e["secs"])
		"dot":
			if z:
				z.add_dot(float(e["dps"]), float(e["secs"]), e.get("bleed", false))
				if not e.get("bleed", false):
					_note_poison(float(e["dps"]) * float(e["secs"]))
			elif ctx.has("rival"):
				status_on(ctx["rival"], Net.Status.BLEED if e.get("bleed", false) else Net.Status.POISON, float(e["secs"]))
		"ignite":
			if z:
				z.ignite(ZombieDefs.BURN_SECONDS)
			elif ctx.has("rival"):
				status_on(ctx["rival"], Net.Status.BURN, ZombieDefs.BURN_SECONDS)
		"extra":
			if z and z.is_alive():
				z.take_damage(WeaponDefs.DAMAGE * float(e["mult"]) * m("melee_damage"), Vector3.ZERO, 0.0, z.centre())
		"stun_around":
			var n := world.stun_around(here, float(e["r"]), float(e["secs"]))
			if e.has("secs_every") and n == 0:
				return false
			if e.has("sound"):
				sfx(e["sound"], -3.0, 1.0, 0.2)
		"slow_around":
			var n := world.slow_around(here, float(e["r"]), float(e["secs"]))
			if n == 0:
				return false
			world.fx_blast(here + Vector3.UP * 0.2, float(e["r"]) * 0.7, Color(0.6, 0.85, 1.0, 0.3))
		"burn_around":
			if world.burn_around(here, float(e["r"])) == 0:
				return false
			world.fx_blast(here + Vector3.UP * 0.3, float(e["r"]) * 0.7, Color(1.0, 0.7, 0.25, 0.3))
		"blast":
			var at: Vector3 = z.centre() if z else here
			world.blast(at, float(e["r"]), float(e["dmg"]))
		"last_rites":
			if z: HeavyArts.last_rites(self, z.position)
		"faultline":
			HeavyArts.faultline(self)
		"quake":
			world.blast(here + Vector3.UP * 0.2, float(e["r"]), float(e["dmg"]) * damage_multiplier())
			world.stun_around(here, float(e["r"]), 1.2)
		"thunder":
			var t := world.nearest_zombie(eye_position(), PowerDefs.THUNDER_RANGE, false)
			var foe := world.nearest_rival(eye_position(), PowerDefs.THUNDER_RANGE)
			if t == null and foe == null:
				return false
			world.thunder_strike(self, foe.global_position if foe else t.position)
		"thunder_all":
			var any := false
			for t: Zombie in world.zombies.duplicate():
				if t.is_alive() and t.position.distance_to(here) <= float(e["r"]):
					if e.get("ignite", false):
						t.ignite(3.0)
					t.take_damage(PowerDefs.THUNDER_DAMAGE, t.position - here, 3.0, t.centre())
					any = true
			for r: Target in world.rivals_near(here, float(e["r"])):
				world.hit_rival(r, PowerDefs.THUNDER_DAMAGE, here)
				any = true
			if not any:
				return false
			sfx("thunder", -3.0, 1.0, 0.2)
			world.flash_bolt(here + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)))
		"cataclysm":
			var any := false
			for t: Zombie in world.zombies.duplicate():
				if t.is_alive() and t.position.distance_to(here) <= float(e["r"]):
					t.take_damage(float(e["dmg"]), t.position - here, 3.0, t.centre())
					t.ignite(ZombieDefs.BURN_SECONDS)
					any = true
			for r: Target in world.rivals_near(here, float(e["r"])):
				world.hit_rival(r, float(e["dmg"]), here)
				world.status_rival(r, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
				any = true
			if not any:
				return false
			world.fx_blast(here + Vector3.UP, float(e["r"]) * 0.45, Color(1.0, 0.45, 0.1, 0.4))
			sfx("blast", 0.0, 1.0, 0.2)
		"summon":
			var count := int(e["n"]) + int(m("summon_extra"))
			for i in count:
				world.spawn_ally(e["kind"], here + Vector3(randf_range(-2.5, 2.5), 0, randf_range(-2.5, 2.5)), float(e["secs"]) * m("ally_time"))
		"raise":
			if z:
				world.spawn_ally("skeleton", z.position, float(e["secs"]) * m("ally_time"))
		"invis":
			if can_vanish():
				invis_left = maxf(invis_left, float(e["secs"]))
				say("Invisible")
		"guard":
			guard_left = maxf(guard_left, float(e["secs"]))
			sfx("block", -6.0, 1.3, 0.2)
		"forget":
			if world.forget_around(here, float(e["r"])) == 0:
				return false
		"give_weapon":
			slots[0] = e["id"]
			slots[1] = null
			current = 0
			_equip()
		"miasma":
			world.drop_poison(here)
		"trap":
			if has_item("trap_satchel"):
				trap_charges = mini(traps_carried(), trap_charges + 1)
			else:
				world.place_trap(self, here)
		"poison":
			world.drop_poison(here, true)
		"hawk":
			var t: Node3D = world.nearest_rival(eye_position(), 18.0)
			if t == null:
				t = world.nearest_zombie(eye_position(), 18.0, true)
			if t == null:
				return false
			world.familiar_arrow(self, t)
		"fetch":
			world.imp_steal(self)
		"pack_call":
			return _pack_call()
		"volley":
			var targets: Array[Node3D] = [] # (a list of enemies cannot hold a rival: LL-155)
			targets.append_array(world.zombies_near(here, 18.0, int(e["n"])))
			targets.append_array(world.rivals_near(here, 18.0))
			if targets.is_empty():
				return false
			for t: Node3D in targets:
				world.familiar_arrow(self, t)
		"power":
			activate_power(e["id"], float(e["time"]))
		"shield_up":
			shield_tier = mini(2, shield_tier + 1)
			_refresh_shield()
		"shield_max":
			shield_tier = 3
			_refresh_shield()
		"weapon":
			if not carries(e["id"]):
				if has_empty_slot():
					give_weapon(e["id"])
				else:
					world.drop_weapon(global_position - global_basis.z * 1.5, e["id"])
	return true


func set_dawn_light(bright: float) -> void:
	_dawn_bright = bright
	_refresh_light()


func _refresh_shield() -> void:
	if _shield_node == null:
		_shield_node = MeshInstance3D.new()
		_shield_node.layers = 2
		_shield_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shield_node.position = Vector3(-0.47, -0.36, -0.62)
		_shield_node.rotation = Vector3(0, 0.5, 0.05)
		_shield_node.scale = Vector3.ONE * 0.42
		camera.add_child(_shield_node)
	_shield_node.mesh = WeaponDefs.shield_mesh(shield_tier)


func on_kill(z: Zombie) -> void:
	var was := world.begin_act(self)
	_on_kill(z)
	world.end_act(was)


func _on_kill(z: Zombie) -> void:
	var held := weapon_def()
	if held.has("fervour"):
		_fervour = mini(int(held["fervour"]), _fervour + 1)
		_fervour_left = float(held["fervour_time"])
	kills += 1
	if held.has("sunset") and Vector2(z.position.x - global_position.x, z.position.z - global_position.z).length() < float(held["range"]) + 2.5 + z.body_radius():
		world.sunset(z, self, held["sunset"]) # (cut down with it, and not by something far off)
	if z.death_flags & Zombie.DEATH_ALLY:
		on_ally_kill(z)
	var poisoned := z.poison_left > 0.0 or (z.death_flags & Zombie.DEATH_POISON) != 0
	if poisoned and has_flag("plague_burst"):
		world.drop_poison(z.position)
	if poisoned and has_flag("black_death"):
		world.fx_ring(z.position, AbilityNumbers.BLACK_DEATH_REACH, Color(0.5, 0.95, 0.25))
		for near: Zombie in world.zombies_near(z.position, AbilityNumbers.BLACK_DEATH_REACH, 8):
			near.add_dot(14.0, 5.0)
			_note_poison(70.0)
	if has_item("shadow_shroud"):
		shadow_kills = mini(SHROUD_KILLS, shadow_kills + 1)
	if bot_peer == 0:
		Game.note_killed(z.type_id)
	if bot_peer == 0 and z.type_id == "rider" and not Game.unlocked.has("chivalry"):
		Game.note_rider_killed()
		if Game.unlocked.has("chivalry"):
			say("Chivalry unlocked!")
	record_combat_xp(2.0 if z.is_boss() else 1.5 if z.is_miniboss() else 1.0)
	mana = minf(max_mana(), mana + float(class_def().get("kill_mist", 0.0)))
	if class_def().has("kill_heal") and hp < max_hp():
		heal(float(class_def()["kill_heal"]))
	if void_left > 0.0:
		if has_flag("hungry_void"):
			heal(AbilityNumbers.HUNGRY_VOID)
		if has_flag("walker_between") and _void_extensions < AbilityNumbers.WALKER_BETWEEN_MAX:
			_void_extensions += 1
			void_left += AbilityNumbers.WALKER_BETWEEN
			invis_left = maxf(invis_left, void_left)
	add_arrows(int(class_def().get("kill_arrows", 0)))
	if m("plunder") > 0.0 or z.tolled():
		BanditKit.plunder(self, z.position, z.tolled())
	if class_id == "harpooner":
		HarpoonerKit.on_kill(self, z)
	if class_id == "ascendant":
		AscendantKit.on_kill(self, z)
	fire("kill", {"z": z})
	if rig:
		MagitechianKit.on_kill(self, z)
	if class_id == "ferryman":
		FerrymanKit.on_kill(self, z)
	if _assassin_kill:
		_assassin_kill = false
		invis_left = maxf(invis_left, AbilityNumbers.ASSASSIN_HIDE)
	if has_mount() and not is_riding():
		horse_progress = mini(horses_needed(), horse_progress + 1)
		if horse_progress == horses_needed():
			say("Your %s is ready!" % mount_name().to_lower())
	if has_flag("bomb_refund"):
		art_cd_left = maxf(0.0, art_cd_left - 0.5)
	if is_riding() and (has_flag("ride_on_kill") or has_flag("war_horse")):
		riding_left += AbilityNumbers.RUN_DOWN_TIME


func on_ally_kill(z: Zombie) -> void:
	if has_flag("bond"):
		heal(AbilityNumbers.BOND_HEAL)
	fire("ally_kill", {"z": z})


## Crits, backstabs and other per-target rules for anything the player deals.
func modify_damage(z: Zombie, base: float) -> float:
	var dmg := base
	var unaware := z.is_unaware()
	if has_flag("assassin") and unaware and z.type_id != "beast" and not z.hero and not z.is_boss() and not z.is_miniboss():
		_assassin_kill = true
		return 99999.0
	var crit := m("crit_chance") + (m("riding_crit") if is_riding() else 0.0)
	if flurry_left > 0.0:
		crit = 1.0
	if crit > 0.0 and randf() < crit:
		dmg *= m("crit_mult")
		fire("crit", {"z": z})
	if m("backstab") > 0.0 and (unaware or z.is_behind(global_position)):
		dmg *= 1.0 + m("backstab")
		fire("backstab", {"z": z})
		say("Backstab")
	if world.selva_hunt:
		dmg = SelvaStealth.ambush(self, z, dmg) # (DEC-027: any blow on an unaware enemy)
	if has_flag("pack_tactics") and world.ally_near(z.position, AbilityNumbers.PACK_REACH):
		dmg *= AbilityNumbers.PACK_TACTICS
	if class_id == "harpooner":
		dmg *= HarpoonerKit.damage_scale(self, z)
	if class_id == "ferryman":
		dmg *= FerrymanKit.blow_scale(self)
	if class_id == "ascendant":
		dmg *= AscendantKit.damage_scale(self, z)
	return dmg


func horses_needed() -> int:
	return HORSE_KILLS + int(m("horse_kills"))


func horse_ready() -> bool:
	if not has_mount() or is_riding():
		return false
	return horse_progress >= horses_needed() or (has_flag("sacred_steed") and _sacred_cd <= 0.0)


func mount() -> void:
	if not horse_ready():
		return
	horse_progress = 0
	_sacred_cd = AbilityNumbers.SACRED_STEED_REST
	_trampled.clear()
	if mount_kind() == "chariot":
		riding_left = CHARIOT_TIME + m("horse_time")
		if _chariot == null:
			_chariot = ChariotModel.new(2)
			add_child(_chariot)
		_chariot.show_upgrades(has_turret(), has_spikes())
		_chariot.visible = true
		sfx("creak", 0.0)
	else:
		riding_left = HORSE_TIME + m("horse_time")
		if _horse == null:
			_build_horse()
		_horse.visible = true
		sfx("gallop", 0.0)
	fire("mount", {})


func dismount() -> void:
	riding_left = 0.0
	_sacred_cd = 60.0
	if passenger != 0:
		Net.drop_passenger(passenger)
		passenger = 0
	if _horse:
		_horse.visible = false
	if _chariot:
		_chariot.visible = false
	if not dead:
		fire("dismount", {})


## What a rider's look adds to its pose: bit 0, the White Stag in place of the horse.
## What others see of you beyond your class: the White Stag (1), and the Sunken Crown on your head (2).
func skin_bits() -> int:
	return (1 if bot_peer == 0 and ShopDefs.skin_on("stag_steed") else 0) | (2 if has_power(PowerDefs.CROWN) else 0)


func _build_horse() -> void:
	_horse = Node3D.new()
	add_child(_horse)
	if skin_bits() & 1:
		# The White Stag: the Shapeshifter's stag where the horse would be. Its legs swing as the horse's do.
		var stag := MesenllaModels.stag_steed()
		_horse.add_child(stag)
		for mi: MeshInstance3D in stag.find_children("*", "MeshInstance3D", true, false):
			mi.layers = 2
		for leg: Node3D in stag.get_meta("legs"):
			_horse_legs.append(leg)
		return
	var body := HorseModel.make()
	body.layers = 2
	_horse.add_child(body)
	_steed = body


func _tick_riding(delta: float) -> void:
	var target_y := 1.58
	if is_riding():
		target_y = 2.0 if mount_kind() == "chariot" else 2.35
	elif ride_behind != 0:
		var carrier: Avatar = Net.avatar(ride_behind)
		target_y = 2.0 if carrier and carrier.in_chariot else 2.35
	head.position.y = lerpf(head.position.y, target_y, min(1.0, delta * 7.0))
	if not is_riding():
		return
	riding_left -= delta
	var horiz := Vector2(velocity.x, velocity.z).length()
	if mount_kind() == "chariot":
		_chariot.roll(horiz * delta)
		_tick_chariot(delta)
		if horiz > 3.0:
			_trample(horiz)
			sfx("creak", -14.0, 1.0, 0.9)
	else:
		var t := Time.get_ticks_msec() * 0.016
		for i in _horse_legs.size():
			var swing := sin(t + (0.0 if i % 3 == 0 else PI)) * 0.7 * clampf(horiz / 6.0, 0.05, 1.0)
			_horse_legs[i].rotation.x = swing
		if _steed:
			HorseModel.set_gait(_steed, clampf(horiz / 7.0, 0.0, 1.0))
		if horiz > 3.0:
			_trample(horiz)
			sfx("gallop", -9.0, 1.0, 0.32)
	if riding_left <= 0.0:
		dismount()
		say("Your %s is gone" % mount_name().to_lower())


## What a Mechanic's upgrades do while the chariot is out.
func has_turret() -> bool:
	return has_flag("chariot_turret") or has_flag("war_machine")


func has_spikes() -> bool:
	return has_flag("chariot_spikes") or has_flag("war_machine")


func _tick_chariot(delta: float) -> void:
	if has_turret():
		_turret_timer -= delta
		if _turret_timer <= 0.0:
			var from := global_position + global_basis * Vector3(0.6, 1.6, -1.0)
			var aim_at := world.aim_point(from, WorldLight.TURRET_REACH)
			if aim_at == Vector3.INF:
				_turret_timer = 0.25
			else:
				_turret_timer = WorldLight.TURRET_EVERY / m("turret_rate")
				_chariot.aim_turret(aim_at)
				var dir := (aim_at - from).normalized()
				world.spawn_player_arrow(self, from, dir * 45.0, 0.0, WorldLight.TURRET_REACH + 6.0, 1.5, WeaponDefs.DAMAGE * 1.2 * m("turret_damage") * damage_multiplier(), false)
				sfx("crossbow", -8.0, 1.1, 0.1)
	if has_spikes():
		_spike_timer -= delta
		if _spike_timer <= 0.0:
			_spike_timer = 0.45 / m("turret_rate")
			var enemies := world.zombies_near(global_position, 2.5, 8)
			var rivals := world.rivals_near(global_position, 2.5)
			for z: Zombie in enemies:
				z.take_damage(26.0 * m("turret_damage") * damage_multiplier(), z.position - global_position, 2.0, z.centre())
				on_hit(false)
			for r: Target in rivals:
				world.hit_rival(r, 26.0 * m("turret_damage") * damage_multiplier(), global_position)
			if not enemies.is_empty() or not rivals.is_empty():
				fire("chariot_hit", {})


func _trample(horiz: float) -> void:
	var now := world.now
	var ahead := Vector3(velocity.x, 0, velocity.z) / maxf(horiz, 0.01)
	for r: Target in world.rivals_near(global_position, 2.3):
		if now - float(_trampled.get(r.get_instance_id(), -10.0)) >= 0.8:
			_trampled[r.get_instance_id()] = now
			world.hit_rival(r, TRAMPLE_DAMAGE * m("trample") * damage_multiplier(), global_position)
			world.status_rival(r, Net.Status.STUN, 0.8)
	for z: Zombie in world.zombies:
		if not z.is_alive():
			continue
		var to := z.position - global_position
		to.y = 0.0
		if to.length() > 2.3 or (to.length() > 0.5 and to.normalized().dot(ahead) < 0.1):
			continue
		if now - float(_trampled.get(z.get_instance_id(), -10.0)) < 0.8:
			continue
		_trampled[z.get_instance_id()] = now
		var dmg := TRAMPLE_DAMAGE * m("trample") * damage_multiplier()
		if has_flag("war_horse") and z.type_id == "normal":
			dmg = 9999.0
		if has_flag("unstoppable") and z.type_id != "beast" and not z.is_boss() and not z.is_miniboss():
			dmg = 9999.0
		z.take_damage(dmg, ahead, 9.0, z.centre())
		fire("trample", {"z": z})
		on_hit(false)
		sfx("clang", -9.0, 0.6, 0.15)


# --- Powers ------------------------------------------------------------------

func power_duration(id: String) -> float:
	var d: Dictionary = PowerDefs.ALL[id]
	if d.get("relic", false):
		return d["time"]
	var time: float = d["time"] * (m("familiar_time") if d["familiar"] else m("potion_time"))
	return time + m("lantern_time") if id == "lantern" else time


func activate_power(id: String, forced_time := 0.0) -> void:
	var d: Dictionary = PowerDefs.ALL[id]
	var time := power_duration(id)
	if d.get("relic", false):
		if bot_peer == 0 and world.director:
			world.director.local_banner(PowerDefs.relic_banner(id), 3.5)
		sfx("crown_take", 0.0)
	if forced_time > 0.0:
		time = forced_time
	powers[id] = maxf(time, float(powers.get(id, 0.0)))
	if id == "lantern":
		_refresh_light()
	if d["familiar"]:
		sfx("chime", -2.0)
		match id:
			"angel": _angel_timer = PowerDefs.ANGEL_INTERVAL
			"archer": _archer_timer = 0.3
			"thunder": _thunder_timer = 1.0
			"imp": _imp_timer = 0.3
			"bell_spirit": _bell_timer = 1.0
			"rat": _rat_timer = 0.0
			"stone_sprite": _raise_ward()
			"honeycomb":
				_comb_timer = 0.5
				_forage_timer = PowerDefs.COMB_FORAGE
			"ghost":
				var previous := world.begin_act(self)
				world.spawn_ally("ghost", global_position - global_basis.z * 1.5, time)
				world.end_act(previous)
		if not _familiars.has(id):
			var shown: Node3D
			if id == "raven":
				# The Raven is a bird of the shared rig, hovering in view on its wingbeats.
				shown = Node3D.new()
				var bird := BirdRig.new("crow")
				bird.rotation.y = PI * 0.8
				bird.scale = Vector3.ONE * RAVEN_FAMILIAR_SCALE
				shown.add_child(bird)
				bird.set_layers(2)
			else:
				var mi := MeshInstance3D.new()
				mi.mesh = PowerDefs.mesh(id)
				mi.material_override = PowerDefs.familiar_material(id)
				mi.scale = Vector3.ONE * 0.22
				mi.layers = 2
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				shown = mi
			camera.add_child(shown)
			_familiars[id] = shown
			_arrange_familiars()
	else:
		sfx("potion", -2.0)
		if id == "mistberry_draught":
			_mist_timer = 0.0
		if id == "mystery_flask":
			_open_flask(time)
			return
	say("%s\n%s" % [PowerDefs.title(id), PowerDefs.effect_description(id, time)])


## The Raven familiar's size in view: its wings spread about 14 cm, like the other familiars beside it.
const RAVEN_FAMILIAR_SCALE := 0.15


func _arrange_familiars() -> void:
	var i := 0
	for id: String in _familiars:
		(_familiars[id] as Node3D).position = Vector3(-0.56 + i * 0.12, 0.3, -0.72)
		i += 1


func _tick_powers(delta: float) -> void:
	if powers.is_empty() and _familiars.is_empty() and not stone_ward:
		_tick_mistberry(delta) # (what it left behind goes on without it)
		_tick_ability_timers(delta)
		return
	if has_power(PowerDefs.CROWN) and not dead:
		hp = minf(max_hp(), hp + PowerDefs.CROWN_REGEN * delta)
	if has_power(PowerDefs.HART) and not dead:
		hp = minf(max_hp(), hp + PowerDefs.HART_REGEN * delta)
	for id: String in powers.keys():
		powers[id] = float(powers[id]) - delta
		if float(powers[id]) <= 0.0:
			powers.erase(id)
			if _familiars.has(id):
				(_familiars[id] as Node).queue_free()
				_familiars.erase(id)
				_arrange_familiars()
	var t := Time.get_ticks_msec() * 0.003
	for id: String in _familiars:
		var f := _familiars[id] as Node3D
		f.rotation.y = sin(t) * 0.5
		f.position.y = 0.3 + sin(t * 1.4) * 0.012
	if has_power("angel"):
		_angel_timer -= delta
		if _angel_timer <= 0.0:
			_angel_timer = PowerDefs.ANGEL_INTERVAL
			if hp < max_hp():
				heal(PowerDefs.ANGEL_HEAL)
				sfx("chime", -10.0, 1.3)
	if has_power("archer"):
		_archer_timer -= delta
		if _archer_timer <= 0.0:
			var shot_at := _familiar_mark(PowerDefs.ARCHER_RANGE, true)
			if shot_at:
				_archer_timer = PowerDefs.ARCHER_INTERVAL
				world.familiar_arrow(self, shot_at)
	if has_power("thunder"):
		_thunder_timer -= delta
		if _thunder_timer <= 0.0:
			var struck := _familiar_mark(PowerDefs.THUNDER_RANGE, false)
			if struck:
				_thunder_timer = PowerDefs.THUNDER_INTERVAL
				world.thunder_strike(self, struck.global_position)
	if has_power("imp"):
		_imp_timer -= delta
		if _imp_timer <= 0.0:
			_imp_timer = PowerDefs.IMP_INTERVAL
			world.imp_steal(self)
	if has_power("bell_spirit"):
		_bell_timer -= delta
		if _bell_timer <= 0.0:
			_bell_timer = PowerDefs.BELL_INTERVAL
			if world.stun_around(global_position, PowerDefs.BELL_RADIUS, PowerDefs.BELL_STUN) > 0:
				sfx("hammer", -4.0, 1.3, 0.2)
	if has_power("rat"):
		_rat_timer -= delta
		if _rat_timer <= 0.0:
			_rat_timer = PowerDefs.RAT_INTERVAL
			world.drop_poison(global_position)
	_tick_stone_sprite(delta)
	_tick_honeycomb(delta)
	_tick_mistberry(delta)
	_tick_ability_timers(delta)


## The Honeycomb: its bees go out to sting what you fight, and now and then it brings Honey.
func _tick_honeycomb(delta: float) -> void:
	if not has_power("honeycomb"):
		return
	_comb_timer -= delta
	if _comb_timer <= 0.0:
		_comb_timer = PowerDefs.COMB_INTERVAL
		var prey := comb_prey()
		if prey:
			# Out from where the comb hangs, ahead of the face: not from inside your own head.
			var from := global_position + Vector3.UP * 1.5 - global_basis.z * 1.4 - global_basis.x * 0.5
			world.bee_swarm_fx(from, prey.centre())
			if Net.active():
				Net.world_fx(Net.Fx.BEES, from, prey.centre())
			var was := world.begin_act(self)
			# A familiar's sting: yours, but not a blow of your own (nothing that feeds on your hits).
			prey.take_damage(PowerDefs.COMB_STING * damage_multiplier(), (prey.position - global_position).normalized(), 0.5, prey.centre())
			prey.add_dot(PowerDefs.COMB_POISON.x, PowerDefs.COMB_POISON.y)
			world.end_act(was)
	_forage_timer -= delta
	if _forage_timer <= 0.0:
		_forage_timer = PowerDefs.COMB_FORAGE
		var at := global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 1.2
		at.y = world.ground_at(at)
		world.spawn_pickup_at(at, Pickup.Kind.FOOD, "honey")
		sfx("honey_forage", -3.0)
		if bot_peer == 0:
			say("Honey!")


## What the Honeycomb's bees go for: the last enemy you struck, if it is still near, or else the nearest.
func comb_prey() -> Zombie:
	if is_instance_valid(_comb_mark) and _comb_mark.is_alive() and _comb_mark.position.distance_to(global_position) <= PowerDefs.COMB_REACH:
		return _comb_mark
	var best: Zombie = null
	var near := PowerDefs.COMB_REACH
	for z: Zombie in world.zombies_near(global_position, PowerDefs.COMB_REACH, 16):
		var d := z.position.distance_to(global_position)
		if z.is_alive() and d <= near:
			near = d
			best = z
	return best


## The Mysterious Flask: one gift for its time, or one in 8 has turned.
func _open_flask(time: float) -> void:
	if randf() < PowerDefs.FLASK_BAD:
		powers.erase("mystery_flask")
		poison_by_creature(PowerDefs.FLASK_POISON)
		sfx("flask_sour", -1.0)
		say("Sour Flask\nPoisons you for %s s." % PowerDefs.FLASK_POISON)
		return
	var gift: Dictionary = PowerDefs.FLASK_GIFTS.pick_random()
	take_flask_gift(gift, time)


func take_flask_gift(gift: Dictionary, time: float) -> void:
	for key: String in _buffs.keys():
		if key.begins_with("flask_"):
			_buffs.erase(key)
	for stat: String in gift["buffs"]:
		_buffs["flask_" + stat] = {"stat": stat, "val": float(gift["buffs"][stat]), "left": time, "stacks": 1}
	sfx("flask_drink", -1.0)
	say("Flask of %s\n%s for %s s." % [gift["name"], gift["effect"], time])


## The Stone Sprite: a ward of stones circles you until something hits you; then it rises again
## PowerDefs.STONE_INTERVAL seconds later.
func _tick_stone_sprite(delta: float) -> void:
	if not has_power("stone_sprite"):
		if stone_ward:
			stone_ward = false
			_show_ward(false)
		return
	if not stone_ward:
		_stone_timer -= delta
		if _stone_timer <= 0.0:
			_raise_ward()
	elif _ward_stones:
		_ward_stones.rotation.y += delta * 2.2


func _raise_ward() -> void:
	stone_ward = true
	_show_ward(true)
	sfx("stone_grind", -8.0, 1.3)


## Stones circling you at the waist while the ward is up.
func _show_ward(on: bool) -> void:
	if _ward_stones == null:
		_ward_stones = Node3D.new()
		_ward_stones.name = "StoneWard"
		add_child(_ward_stones)
		_ward_stones.position.y = 0.9
		for i in 5:
			var mi := MeshInstance3D.new()
			mi.mesh = PowerDefs.ward_stone_mesh()
			var a := TAU * i / 5.0
			mi.position = Vector3(cos(a) * 0.75, sin(a * 2.0) * 0.12, sin(a) * 0.75)
			mi.rotation = Vector3(a, a * 2.0, 0.0)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_ward_stones.add_child(mi)
	_ward_stones.visible = on


## The ward takes the blow. Whoever struck is thrown back and staggers.
func _ward_breaks(attacker: Zombie) -> void:
	stone_ward = false
	_stone_timer = PowerDefs.STONE_INTERVAL
	_show_ward(false)
	sfx("stone_hit", 0.0)
	say("Stone Ward!")
	var at := global_position + Vector3.UP
	world.fx_blast(at, 1.6, Color(0.6, 0.62, 0.55, 0.6))
	if Net.active():
		Net.blast_fx(at, 1.6, Color(0.6, 0.62, 0.55, 0.6))
	if attacker and attacker.is_alive():
		var away := attacker.position - global_position
		away.y = 0.0
		attacker.take_damage(0.0, away.normalized(), PowerDefs.STONE_KNOCK, attacker.centre())
		attacker.stun(PowerDefs.STONE_STAGGER)


## The Mistberry Draught: a patch of mist where you walk every PowerDefs.MIST_TRAIL_EVERY seconds;
## standing in one, you are hidden and you mend.
func _tick_mistberry(delta: float) -> void:
	var now := world.now
	while not _mistberry.is_empty() and _mistberry[0].w <= now:
		_mistberry.pop_front()
	if has_power("mistberry_draught"):
		_mist_timer -= delta
		if _mist_timer <= 0.0:
			_mist_timer = PowerDefs.MIST_TRAIL_EVERY
			var here := global_position
			_mistberry.append(Vector4(here.x, here.y, here.z, now + PowerDefs.MIST_TRAIL_LIFE))
			world.drop_mist_patch(here, PowerDefs.MIST_TRAIL_LIFE)
	var was := in_mist
	in_mist = false
	for patch: Vector4 in _mistberry:
		var at := Vector3(patch.x, patch.y, patch.z)
		if Vector2(at.x - global_position.x, at.z - global_position.z).length() <= PowerDefs.MIST_TRAIL_RADIUS and absf(at.y - global_position.y) < 2.0:
			in_mist = true
			break
	if in_mist and not dead and hp < max_hp():
		hp = minf(max_hp(), hp + PowerDefs.MISTBERRY_HEAL * delta)
	if in_mist and not was:
		# Whatever was hunting you loses you in the mist.
		for z: Zombie in world.zombies_near(global_position, 30.0, 32):
			if z.state == Zombie.State.CHASE and world.nearest_target(z.position) == self:
				z.forget()


## The Antler Charm: what you hit is rooted to the ground (Zombie.root), and so is another player.
func _antler_root(z: Zombie) -> void:
	if has_power("antler_charm") and z.is_alive():
		z.root(PowerDefs.ANTLER_ROOT)


## The Pack's call, every 20 s. What it does depends on the beast: a wolf's howl stuns all around,
## ravens mark every enemy near you, snakes poison them, and a fox brings you food or arrows.
func _pack_call() -> bool:
	var here := global_position
	match pet_kind():
		"raven":
			var marked := world.zombies_near(here, 15.0, 24)
			for z: Zombie in marked:
				z.mark(1.35, 6.0)
				z.reveal_left = maxf(z.reveal_left, 6.0)
			if marked.is_empty():
				return false
			world.fx_ring(here, 15.0, Color(0.45, 0.4, 0.75))
			sfx("crow", -2.0)
			for a: Ally in world.allies:
				if a._raven and a.master == self and not a.dead:
					a._raven.strike() # it dives at the nearest of them
		"snake":
			var bitten := world.zombies_near(here, 9.0, 24)
			for z: Zombie in bitten:
				z.add_dot(12.0, 5.0)
				_note_poison(60.0)
			var rivals := world.rivals_near(here, 9.0)
			for r: Target in rivals:
				world.status_rival(r, Net.Status.POISON, 5.0)
			if bitten.is_empty() and rivals.is_empty():
				return false
			world.fx_ring(here, 9.0, Color(0.4, 0.9, 0.3))
			sfx("thunk", -4.0, 0.7)
		"fox":
			var spot := here - global_basis.z * 1.5
			var wants_food: bool = hp < max_hp() * 0.7 or not (class_def().get("ranged", false) or WeaponDefs.uses_arrows(weapon_def()))
			if wants_food:
				world.spawn_pickup_at(spot, Pickup.Kind.FOOD, PowerDefs.pick_weighted(PowerDefs.FOODS))
			else:
				world.spawn_pickup_at(spot, Pickup.Kind.ARROWS, "arrows")
			sfx("wolf", -6.0, 1.3)
		_:
			if world.stun_around(here, 9.0, 1.2) == 0:
				return false
			sfx("howl", -3.0, 1.0, 0.2)
	return true


## What a familiar goes for: the nearest enemy, or the nearest player or bot on the other side.
func _familiar_mark(reach: float, need_sight: bool) -> Node3D:
	var z := world.nearest_zombie(eye_position(), reach, need_sight)
	var r := world.nearest_rival(eye_position(), reach)
	if r and (z == null or r.global_position.distance_to(global_position) < z.position.distance_to(global_position)):
		return r
	return z


func _tick_ability_timers(delta: float) -> void:
	if class_id == "ferryman":
		_tick_ferryman(delta)
	if _banner != null:
		_banner.rotation.z = sin(world.now * (12.0 if _cast_kind == "command" else 2.0)) * (0.18 if _cast_kind == "command" else 0.025)
	for key: String in _buffs.keys():
		_buffs[key]["left"] = float(_buffs[key]["left"]) - delta
		if float(_buffs[key]["left"]) <= 0.0:
			_buffs.erase(key)
	_tick_triggers(delta)
	invis_left = maxf(0.0, invis_left - delta)
	invis_lockout = maxf(0.0, invis_lockout - delta)
	friend_heal_left = maxf(0.0, friend_heal_left - delta)
	mending_left = maxf(0.0, mending_left - delta)
	night_blind_left = maxf(0.0, night_blind_left - delta)
	gate_rest_left = maxf(0.0, gate_rest_left - delta)
	open_door_cd = maxf(0.0, open_door_cd - delta)
	find_rest_left = maxf(0.0, find_rest_left - delta)
	guard_left = maxf(0.0, guard_left - delta)
	dome_left = maxf(0.0, dome_left - delta)
	_riposte_cd -= delta
	_kill_shot_cd -= delta
	flurry_left -= delta
	rage_left -= delta
	_rage_cd -= delta
	_tick_monk(delta)
	_tick_adept(delta)
	_tick_art_aim()
	if not is_riding():
		_sacred_cd -= delta
	var regen := m("regen") + (m("riding_regen") if is_riding() else 0.0)
	if world.director and world.director.running and not world.director._won and not world.director.sandbox:
		regen += Game.health_regeneration()
	if regen > 0.0 and hp < max_hp():
		hp = minf(max_hp(), hp + regen * delta)
	if class_def().get("mana", false):
		mana = minf(max_mana(), mana + MANA_REGEN * m("mana_regen") * delta)
	if m("wolves") > 0.0:
		_wolf_timer -= delta
		if _wolf_timer <= 0.0:
			# The pack comes back at the same pace however large it is.
			_wolf_timer = 15.0 / maxf(1.0, m("wolves"))
			if world.count_allies(pet_kind()) < int(m("wolves")):
				world.spawn_ally(pet_kind(), global_position + Vector3(1.5, 0, 1.5), INF)
				sfx("wolf" if pet_kind() in ["wolf", "fox"] else "thunk", -5.0)
	_check_low()


# --- The Revenant ------------------------------------------------------------

## The main ability button, including an equipped Class Upgrade.
func has_art() -> bool:
	return not art_def().is_empty()


## The second button holds an innate path ability or a finale beside an equipped upgrade.
func has_path_art() -> bool:
	return not path_art_def().is_empty()


func path_art_def() -> Dictionary:
	if class_id == "bandit":
		return BanditKit.path_art(self)
	if class_id == "harpooner":
		return HarpoonerKit.path_art(self)
	if rig:
		return MagitechianKit.great_def(self)
	if ProfessionCapstone.on_extra_button(self):
		return ProfessionCapstone.added_art(self)
	return {}


## How much the tree shortens the ability button's wait. The Bandit's tree sharpens its path's
## ability instead, and the Harpooner's has its own for Haul.
func art_cd_scale() -> float:
	if class_id == "bandit":
		return 1.0
	if class_id == "harpooner":
		return m("haul_cd")
	return m("art_cd")


## ...and the second button's.
func path_cd_scale() -> float:
	if rig:
		return 1.0
	return m("path_cd") if class_id == "harpooner" else m("art_cd")


func ability_input_allowed() -> bool:
	return not dead and frozen_left <= 0.0 and _cast_kind.is_empty()


## Whether a press goes through: not while it waits, and saying what is missing.
func _may_use(id: String) -> bool:
	if AbilityGate.wait(self, id).x > 0.0:
		return false
	var missing := AbilityGate.need(self, id)
	if not missing.is_empty():
		say(missing)
	return missing.is_empty()


func use_path_art() -> void:
	var d := path_art_def()
	if d.is_empty() or not ability_input_allowed() or not _may_use("path_art"):
		return
	if ProfessionCapstone.press(self, true) or d.get("finale_action", false) or _is_moved_by_mist():
		return
	mana -= path_art_cost(d)
	path_art_cd_left = art_cooldown(d, true)
	_cast_kind = class_id + "_path"
	_cast_left = float(d["cast"])
	_cast_anim(str(d.get("anim", "")))
	sfx("spell", -5.0, 1.3)
	world.fx_ring(global_position, 2.2, ClassDefs.color(class_id).lightened(0.4))


func has_burst() -> bool:
	return class_def().get("mist", false)


func art_def() -> Dictionary:
	if class_id == "commander":
		return CommanderKit.art(self)
	if class_id == "bandit":
		return BanditKit.art(self)
	if class_id == "cartographer":
		return CartographerKit.art(self)
	if class_id == "harpooner":
		return HarpoonerKit.art(self)
	if class_id == "tidecaller":
		return TidecallerKit.art(self)
	if class_id == "ferryman":
		return FerrymanKit.art(self)
	if class_id == "ascendant":
		return AscendantKit.art(self)
	if rig:
		return MagitechianKit.art(self)
	if class_id == "adept":
		return WorldLight.ARTS["stance"]
	if class_id == "monk" and spec_id == "":
		return WorldLight.ARTS["ki_blast"]
	var item := active_art_item()
	if item != "":
		return ShopDefs.ITEMS[item]["art"]
	if WorldLight.ARTS.has(spec_id):
		return WorldLight.ARTS[spec_id]
	return ProfessionCapstone.added_art(self)


func active_art_item() -> String:
	var item := ShopDefs.art_item(spec_id)
	return item if item != "" and _item_on(item) else ""


func has_item(id: String) -> bool:
	return _item_on(id) and spec_id == str(ShopDefs.ITEMS[id]["spec"])


## A bot has everything in the Store, like a player who bought it all.
func _item_on(id: String) -> bool:
	return true if bot_peer != 0 else Game.item_active(id)


func _note_poison(amount: float) -> void:
	if bot_peer == 0:
		Game.note_poison(amount)


## How many traps the Trap Satchel holds.
func traps_carried() -> int:
	return TRAPS_CARRIED + int(m("trap_carry"))


func pet_kind() -> String:
	return bot_pet if bot_peer != 0 else Game.pet


## Some abilities are aimed first: the button goes down, a circle shows where, and letting go does it.
func art_is_held() -> bool:
	return ProfessionCapstone.follow_up(self).is_empty() and art_def().get("hold", false)


func press_art_button() -> bool:
	if art_is_held():
		return art_aim()
	use_art()
	return false


func art_aim() -> bool:
	if aiming_art or not ability_input_allowed() or _is_moved_by_mist() or not _may_use("art"):
		return false
	aiming_art = true
	_update_rain_aim()
	return true


func art_release() -> void:
	if not aiming_art:
		return
	var target := _rain_spot
	cancel_art_aim()
	use_art(target)


func cancel_art_aim() -> void:
	if aiming_art:
		aiming_art = false
		if bot_peer == 0:
			world.show_aim(Vector3.ZERO, 0.0)


func _tick_art_aim() -> void:
	if not aiming_art:
		return
	if not ability_input_allowed() or _is_moved_by_mist():
		cancel_art_aim()
		return
	_update_rain_aim()


func _update_rain_aim() -> void:
	_rain_spot = _rain_aim_point()
	if bot_peer == 0:
		world.show_aim(_rain_spot, RAIN_RADIUS)


func _rain_aim_point() -> Vector3:
	var from := camera.global_position
	var dir := -camera.global_basis.z
	var reach := RAIN_REACH
	if dir.y < -0.02:
		reach = minf(RAIN_REACH, (from.y - world.ground_at(from)) / -dir.y)
	var spot := from + dir * reach
	spot.y = world.ground_at(spot)
	return spot


func _rain_tick(delta: float) -> void:
	_rain_wait -= delta
	if _rain_wait > 0.0:
		return
	_rain_wait = 0.25
	for i in 3:
		var a := randf() * TAU
		var fall := _rain_spot + Vector3(cos(a), 0.0, sin(a)) * randf() * RAIN_RADIUS
		var from := fall + Vector3(0.0, 16.0, 0.0)
		world.net_visual_shot(0, from, Vector3.DOWN * 45.0, 0.0, 16.0, false, Color.WHITE)
		Net.shot(0, from, Vector3.DOWN * 45.0, 0.0, 16.0, false, Color.WHITE)
	var dmg := WeaponDefs.DAMAGE * RAIN_POWER * _ranged_mult()
	for z: Zombie in world.zombies_near(_rain_spot, RAIN_RADIUS, 14):
		z.take_damage(dmg, Vector3.ZERO, 0.5, z.centre())
		on_hit(false)
	for r: Target in world.rivals_near(_rain_spot, RAIN_RADIUS):
		world.hit_rival(r, dmg, _rain_spot)
	sfx("bow", -8.0, 1.2, 0.2)


## The picture on the ability's button. For an Inventor, that is what will come out next.
func art_glyph(definition: Dictionary = {}) -> String:
	if definition.is_empty():
		definition = art_def()
	if class_id == "adept":
		return "moon" if _void_is_ready() else str(STANCE_ICONS.get(stance, "wind"))
	if spec_id == "inventor" and _next_invention != "":
		return WorldLight.INVENTIONS[_next_invention]["icon"]
	return str(definition.get("icon", "mist"))


func art_label(definition: Dictionary = {}, follow := "") -> String:
	if definition.is_empty():
		definition = art_def()
		follow = ProfessionCapstone.follow_up(self)
	if not follow.is_empty():
		return follow
	if spec_id == "guardian" and has_item("oathkeeper"):
		return "Oath %d / 20" % int(oath_reserve)
	if class_id == "commander":
		return "Last Command" if has_flag("last_command") else "Command"
	if class_id == "adept":
		return "Void is open" if _void_is_ready() else "%s stance" % STANCE_NAMES.get(stance, "")
	if spirit_left > 0.0:
		return "Come back"
	if spec_id == "inventor" and _next_invention != "":
		return WorldLight.INVENTIONS[_next_invention]["name"]
	if has_item("trap_satchel"):
		return "%d of %d" % [trap_charges, traps_carried()]
	if has_item("shadow_shroud"):
		return "%d of %d" % [shadow_kills, SHROUD_KILLS]
	return definition.get("name", "")


func burst_cost() -> float:
	return m("burst_cost")


func art_cost(definition: Dictionary = {}) -> float:
	if spirit_left > 0.0 or (has_flag("unmoved") and stone_skin >= SKIN_UNMOVED - 0.001):
		return 0.0
	if definition.is_empty():
		definition = art_def()
	return float(definition.get("cost", 0.0)) * m("art_cost")


## The second button costs only a Magitechian anything.
func path_art_cost(definition: Dictionary) -> float:
	return float(definition.get("cost", 0.0)) if rig else 0.0


func art_cooldown(definition: Dictionary, path := false) -> float:
	var seconds := float(definition.get("cd", 0.0))
	if definition.get("finale_action", false):
		return seconds
	var scale := path_cd_scale() if path else art_cd_scale()
	return maxf(3.5 if class_id == "adept" else 0.5, seconds * scale)


## What the bar is full of, for "Not enough...".
func art_fuel() -> String:
	if class_def().get("ki", false):
		return "Ki"
	if class_id == "tidecaller":
		return "tide"
	return "mist" if has_burst() else "Mist" if rig else "mana"


## Mist Burst: gather the mist for a moment, then let it go.
func use_burst() -> void:
	if not has_burst() or not ability_input_allowed() or aiming_art or _is_moved_by_mist():
		return
	if not _may_use("burst"):
		return
	mana -= burst_cost()
	burst_cd_left = m("burst_cd")
	_cast_kind = "burst"
	_cast_left = 0.45
	_cast_anim()
	sfx("spell", -3.0, 0.55)


const CLASS_ART_CAST := {
	"commander": "command", "bandit": "bandit", "cartographer": "cartographer", "harpooner": "harpooner",
	"tidecaller": "tidecaller", "ferryman": "ferryman", "ascendant": "ascendant", "adept": "stance", "magitechian": "magitechian",
}


## Start the main ability or use its active follow-up.
func use_art(held_target := Vector3.INF) -> void:
	var d := art_def()
	if d.is_empty() or not ability_input_allowed() or aiming_art or not _may_use("art"):
		return
	if ProfessionCapstone.press(self):
		return
	if spirit_left > 0.0:
		_come_back()
		return
	if d.get("finale_action", false) or _is_moved_by_mist():
		return
	var cost := art_cost(d)
	if has_item("rain_of_arrows"):
		arrows -= RAIN_ARROWS
		_rain_spot = _rain_aim_point() if held_target == Vector3.INF else held_target
		_rain_wait = 0.0
	if class_id == "commander" and spec_id == "gunner" and has_flag("last_command") and not command_target_ready:
		command_target_requested.emit()
		return
	mana -= cost
	art_cd_left = art_cooldown(d)
	_cast_kind = "ki_blast" if class_id == "monk" and spec_id.is_empty() else CLASS_ART_CAST.get(class_id, spec_id)
	_cast_left = float(d["cast"])
	_cast_anim(str(d.get("anim", "")))
	sfx("spell", -5.0, 1.3)
	# The class's colour flares at the caster's feet, so friends and foes can read what happened.
	world.fx_ring(global_position, 2.2, ClassDefs.color(class_id).lightened(0.4))


# --- The Monk ----------------------------------------------------------------

## A blow that lands gives Ki once, and a little more for each other enemy it catches.
func _ki_from_blow() -> void:
	if _ki_swing == attack_count:
		gain_ki(KI_PER_EXTRA)
	else:
		_ki_swing = attack_count
		gain_ki(KI_PER_HIT)


func gain_ki(amount: float) -> void:
	if class_def().get("ki", false):
		mana = minf(max_mana(), mana + amount * m("ki_gain"))


func _tick_monk(delta: float) -> void:
	if spirit_left > 0.0:
		spirit_left -= delta
		guard_left = maxf(guard_left, 0.15)
		if has_flag("haunting"):
			for z: Zombie in world.zombies_near(global_position, 2.0, 8):
				z.slow(AbilityNumbers.HAUNTING_SLOW)
		if spirit_left <= 0.0:
			_come_back()
	if has_flag("iron_mountain"):
		_tick_stone_skin(delta)


## Stand still and it grows. Walk and it wears away.
func _tick_stone_skin(delta: float) -> void:
	if Vector2(velocity.x, velocity.z).length() < 0.5 and is_on_floor():
		_still_for += delta
		if _still_for >= SKIN_WAITS:
			var top := SKIN_UNMOVED if has_flag("unmoved") else SKIN_MAX
			stone_skin = minf(top, stone_skin + SKIN_GROWS * (2.0 if has_flag("deep_roots") else 1.0) * delta)
			var step := int(stone_skin / 0.2 + 0.001)
			if step > _skin_step:
				_skin_step = step
				world.fx_ring(global_position, 1.4 + step * 0.4, STANCE_COLOURS["stone"])
				sfx("thunk", -8.0, 0.7)
	else:
		_still_for = 0.0
		stone_skin = maxf(0.0, stone_skin - SKIN_WEARS * (0.5 if has_flag("walking_mountain") else 1.0) * delta)
		_skin_step = int(stone_skin / 0.2 + 0.001)


## A blow landed hardens too.
func _harden() -> void:
	if has_flag("iron_mountain"):
		stone_skin = minf(SKIN_UNMOVED if has_flag("unmoved") else SKIN_MAX, stone_skin + SKIN_BLOW * (2.0 if has_flag("deep_roots") else 1.0))


## All around at once: the Bo's third hit, a change of stance, a landing.
func _sweep(radius: float, power: float, stun_secs := 0.0, col := Color(0.95, 0.85, 0.6)) -> int:
	var d := weapon_def()
	var stats := melee_stats(d) if not d.is_empty() and d["kind"] == WeaponDefs.Kind.MELEE else {"damage": WeaponDefs.DAMAGE * m("melee_damage") * damage_multiplier(), "knock": 3.0}
	var dmg: float = float(stats["damage"]) * power
	world.fx_ring(global_position, radius, col)
	if Net.active():
		Net.blast_fx(global_position + Vector3.UP * 0.8, radius * 0.5, Color(col, 0.3))
	var hits := 0
	for z: Zombie in world.zombies_near(global_position, radius, 16):
		z.take_damage(dmg, z.position - global_position, float(stats["knock"]), z.centre())
		if stun_secs > 0.0:
			z.stun(stun_secs)
		if not d.is_empty() and d["kind"] == WeaponDefs.Kind.MELEE:
			on_melee_connect(z, d)
		on_hit(false)
		hits += 1
	for r: Target in world.rivals_near(global_position, radius):
		world.hit_rival(r, dmg, global_position)
		if stun_secs > 0.0:
			world.status_rival(r, Net.Status.STUN, stun_secs)
		hits += 1
	sfx("swing", -2.0, 0.7)
	if hits > 0:
		shake(0.3)
		sfx("hit", -3.0)
	return hits


func _bo_sweep() -> void:
	_sweep(SWEEP_REACH + (AbilityNumbers.WIDE_SWEEP if has_flag("wide_sweep") else 0.0), 1.0, AbilityNumbers.STUN_SWEEP if has_flag("stun_sweep") else 0.0)


func _ki_blast() -> void:
	const REACH := 4.5
	heal(10.0)
	var col := Color(1.0, 0.8, 0.3)
	world.fx_blast(global_position + Vector3.UP * 0.8, REACH * 0.7, Color(col, 0.45))
	world.fx_ring(global_position, REACH, col)
	if Net.active():
		Net.blast_fx(global_position + Vector3.UP * 0.8, REACH * 0.7, Color(col, 0.45))
	var dmg := 30.0 * m("melee_damage") * damage_multiplier()
	for z: Zombie in world.zombies_near(global_position, REACH, 16):
		z.take_damage(dmg, z.position - global_position, 6.0, z.centre())
		on_hit(false)
	for r: Target in world.rivals_near(global_position, REACH):
		world.hit_rival(r, dmg, global_position)
	sfx("blast", -6.0, 1.4)
	shake(0.4)


func _pole_vault() -> void:
	_vaulting = true
	_start_leap(VAULT_REACH * (AbilityNumbers.HIGH_VAULT if has_flag("high_vault") else 1.0))


func _vault_landing() -> void:
	_vaulting = false
	if has_item("dragon_spin"):
		PathUpgrades.dragon_spin(self)
	var crushing := has_flag("crushing")
	var hits := _sweep(SWEEP_REACH + (AbilityNumbers.WIDE_SWEEP if has_flag("wide_sweep") else 0.0) + (1.4 if int(ProfessionCapstone.number(self, "bounces")) > 0 else 0.0), VAULT_POWER * (AbilityNumbers.CRUSHING_POWER if crushing else 1.0), AbilityNumbers.CRUSHING_STUN if crushing else (AbilityNumbers.STUN_SWEEP if has_flag("stun_sweep") else 0.0))
	fire("vault_land", {"hits": hits})


## The body stays and draws everything. The spirit walks away from it.
func _leave_body() -> void:
	spirit_left = SPIRIT_TIME + (AbilityNumbers.LONGER_JOURNEY if has_flag("longer_journey") else 0.0)
	_spirit_home = global_position
	_spirit_taken = 0.0
	world.spawn_ally("body", global_position, spirit_left + 1.0)
	for z: Zombie in world.zombies_near(global_position, 14.0, 16):
		z.taunted_by(_spirit_home)
	_fog_at(global_position + Vector3.UP, 1.4)
	fog_flash = 1.0
	_vm_root.visible = false
	_vm_left.visible = false
	sfx("wraith", -6.0, 1.3)


func body_hit(amount: float) -> void:
	_spirit_taken += amount


## Called when the body falls before the spirit is back: it returns at once, to what is left.
func body_lost() -> void:
	if capstone.has("possession"):
		ProfessionCapstone.end_possession(self)
	elif spirit_left > 0.0:
		_come_back()


func _come_back() -> void:
	spirit_left = 0.0
	world.dismiss_ally("body")
	global_position = _spirit_home + Vector3.UP * 0.04
	velocity = Vector3.ZERO
	_vm_root.visible = true
	_equip()
	heal(SPIRIT_HEAL + _spirit_taken + (AbilityNumbers.MENDED_HEAL if has_flag("mended") else 0.0))
	_fog_at(global_position + Vector3.UP, 1.4)
	fog_flash = 0.6
	guard_left = maxf(guard_left, 0.3)
	sfx("bell", -6.0, 1.3)
	if has_flag("spirit_strike"):
		_next_hit_mult = 3.0
	if has_flag("enlightened"):
		const REACH := AbilityNumbers.ENLIGHTENED_REACH
		var dmg := AbilityNumbers.ENLIGHTENED_DAMAGE * damage_multiplier()
		world.fx_blast(global_position + Vector3.UP, REACH * 0.7, Color(0.7, 0.95, 1.0, 0.45))
		world.fx_ring(global_position, REACH, Color(0.7, 0.95, 1.0))
		if Net.active():
			Net.blast_fx(global_position + Vector3.UP, REACH * 0.7, Color(0.7, 0.95, 1.0, 0.45))
		for z: Zombie in world.zombies_near(global_position, REACH, 16):
			z.take_damage(dmg, z.position - global_position, 3.0, z.centre())
			z.stun(AbilityNumbers.ENLIGHTENED_STUN)
			on_hit(false)
		for r: Target in world.rivals_near(global_position, REACH):
			world.hit_rival(r, dmg, global_position)
			world.status_rival(r, Net.Status.STUN, AbilityNumbers.ENLIGHTENED_STUN)

	fire("spirit_return", {})


func _mountain_stomp() -> void:
	var top := SKIN_UNMOVED if has_flag("unmoved") else SKIN_MAX
	var built := clampf(stone_skin / top, 0.0, 1.0)
	var radius := 4.0 + 5.0 * built
	var dmg := (25.0 + 75.0 * built) * m("melee_damage") * damage_multiplier()
	var throw_power := (6.0 + 6.0 * built) * (2.0 if has_flag("landslide") else 1.0)
	var col := Color(0.8, 0.72, 0.55)
	world.fx_blast(global_position + Vector3.UP * 0.2, radius * 0.6, Color(col, 0.45))
	world.fx_ring(global_position, radius, col)
	if Net.active():
		Net.blast_fx(global_position + Vector3.UP * 0.2, radius * 0.6, Color(col, 0.45))
	for z: Zombie in world.zombies_near(global_position, radius, 18):
		z.take_damage(dmg, z.position - global_position, throw_power, z.centre())
		if built >= 0.5:
			z.stun(0.8)
		if has_flag("aftershock"):
			z.slow(AbilityNumbers.AFTERSHOCK_SLOW)
		on_hit(false)
	for r: Target in world.rivals_near(global_position, radius):
		world.hit_rival(r, dmg, global_position)
		if has_flag("aftershock"):
			world.status_rival(r, Net.Status.SLOW, AbilityNumbers.AFTERSHOCK_SLOW)
	if has_item("avalanche"):
		var at := global_position
		var second := dmg * PathUpgrades.AVALANCHE_POWER
		_later.append({"left": PathUpgrades.AVALANCHE_DELAY, "do": func() -> void: PathUpgrades.avalanche(self, at, radius * PathUpgrades.AVALANCHE_REACH, second)})
	stone_skin = 0.0
	_skin_step = 0
	_still_for = 0.0
	ProfessionCapstone.finish_charged_stomp(self)
	fire("mountain_stomp", {"skin": built})
	_land_dip = 1.0
	shake(1.0)
	sfx("blast", -2.0, 0.7)
	_noise(12.0)


# --- The Adept ---------------------------------------------------------------

func _enter_stance(next: String) -> void:
	if _stance_mastered:
		mods["melee_damage"] -= AbilityNumbers.STANCE_MASTERY
		_stance_mastered = false
	stance_hits = 0
	if stance != "":
		var leaving: Dictionary = STANCE_ADDS[stance]
		for k: String in leaving:
			mods[k] = float(mods[k]) - float(leaving[k])
	stance = next
	var coming: Dictionary = STANCE_ADDS[next]
	for k: String in coming:
		mods[k] = float(mods[k]) + float(coming[k])


func _void_is_ready() -> bool:
	return has_flag("void_walker") and void_left <= 0.0 and _void_hits.size() >= (2 if has_flag("quick_emptiness") else 3)


func _change_stance() -> void:
	_transition_power = AbilityNumbers.DANCE_POWER if stance_hits >= 3 else 1.0
	stance_hits = 0
	var next: String = STANCES[(STANCES.find(stance) + 1) % STANCES.size()]
	if _void_is_ready():
		next = "void"
		_void_hits = {}
		_void_extensions = 0
		void_left = VOID_TIME + (AbilityNumbers.DEEPER_VOID if has_flag("deeper_void") else 0.0)
		invis_left = maxf(invis_left, void_left)
		heal(AbilityNumbers.VOID_HEAL)
		_fog_at(global_position + Vector3.UP, 1.5)
		sfx("wraith", -4.0, 0.8)
	elif void_left > 0.0:
		void_left = 0.0
		_left_void()
	_enter_stance(next)
	var col: Color = STANCE_COLOURS[next]
	world.fx_ring(global_position, 2.2, col)
	sfx("weapon_change", -3.0, 0.8)
	say("%s stance" % STANCE_NAMES[next])
	if has_flag("mirror_step"):
		mirror_guard_left = AbilityNumbers.MIRROR_GUARD_LONG if _transition_power > 1.0 else AbilityNumbers.MIRROR_GUARD_TIME
		heal(AbilityNumbers.MIRROR_HEAL)
		_next_hit_mult = maxf(_next_hit_mult, AbilityNumbers.MIRROR_NEXT_BLOW)
		_undo_hit()
	if has_flag("blade_dancer"):
		var encore := CrownUpgrades.next_is_encore(self)
		_dance_sweep(CrownUpgrades.ENCORE_POWER if encore else 1.0)
		if encore:
			CrownUpgrades.encore(self, STANCE_COLOURS[stance])
		if has_flag("storm_of_steel"):
			_second_sweep = 0.25
		fire("stance_cast", {"mastered": _transition_power > 1.0})


## How far a Blade Dancer's sweep reaches.
func sweep_reach() -> float:
	return SWEEP_REACH + (AbilityNumbers.WIDE_SWEEP if has_flag("wide_sweep") else 0.0)


func _dance_sweep(power := 1.0) -> void:
	var reach := sweep_reach() + (CrownUpgrades.ENCORE_REACH if power > 1.0 else 0.0)
	var hits := _sweep(reach, (AbilityNumbers.WHIRL if has_flag("whirl") else 1.0) * _transition_power * power, 1.0 if has_flag("stance_echo") and stance == "stone" else 0.0, STANCE_COLOURS[stance])
	if hits <= 0:
		return
	if hp < max_hp():
		heal(minf(AbilityNumbers.DANCE_HEAL_MAX, AbilityNumbers.DANCE_HEAL_EACH * hits))
	if has_flag("stance_echo"):
		for z: Zombie in world.zombies_near(global_position, SWEEP_REACH + 1.5, 16):
			if stance == "wind":
				z.slow(3.0)
			elif stance == "flame":
				z.ignite(ZombieDefs.BURN_SECONDS)
	if has_flag("flowing_health"):
		heal(AbilityNumbers.FLOWING_HEAL)
	if has_flag("dance_on"):
		_act({"do": "buff", "key": "dance_on", "stat": "melee_rate", "val": AbilityNumbers.DANCE_ON, "secs": AbilityNumbers.DANCE_ON_TIME, "max": AbilityNumbers.DANCE_ON_STACKS}, {})


## Mirror Step: the hit that just landed never happened.
func _undo_hit() -> void:
	if _last_hit_left <= 0.0 or dead:
		return
	var taken := _last_hit
	_last_hit_left = 0.0
	heal(taken + AbilityNumbers.UNDO_HEAL + (AbilityNumbers.STILL_REFLECTION if has_flag("still_reflection") else 0.0))
	hurt_flash = 0.0
	_fog_at(global_position + Vector3.UP, 1.1)
	say("Stepped aside")
	sfx("wraith", -7.0, 1.8)
	if has_flag("counterstep"):
		_next_hit_mult = 2.0
	if has_flag("blinding_step"):
		world.stun_around(global_position, AbilityNumbers.BLINDING_STEP_REACH, AbilityNumbers.BLINDING_STEP_STUN)
	if has_flag("patient_blade"):
		_act({"do": "buff", "key": "patient_blade", "stat": "melee_damage", "val": AbilityNumbers.PATIENT_BLADE, "secs": AbilityNumbers.PATIENT_BLADE_TIME}, {})
	CrownUpgrades.shatter(self)
	if has_flag("perfect_reflection"):
		const REACH := AbilityNumbers.PERFECT_REFLECTION_REACH
		world.fx_ring(global_position, REACH, Color(0.7, 0.85, 1.0))
		for z: Zombie in world.zombies_near(global_position, REACH, 16):
			z.take_damage(taken * 3.0, z.position - global_position, 3.0, z.centre())
			on_hit(false)
		for r: Target in world.rivals_near(global_position, REACH):
			world.hit_rival(r, taken * 3.0, global_position)

	fire("undo_hit", {"from": _last_hit_from})


func _left_void() -> void:
	if capstone.get("void_extended", false):
		capstone.erase("void_extended")
		invis_left = 0.0
		return
	if has_flag("aftermath"):
		world.stun_around(global_position, AbilityNumbers.AFTERMATH_REACH, AbilityNumbers.AFTERMATH_STUN)
	CrownUpgrades.event_horizon(self)
	invis_left = 0.0
	fire("void_exit", {})


func _tick_adept(delta: float) -> void:
	if class_id != "adept":
		return
	_last_hit_left = maxf(0.0, _last_hit_left - delta)
	mirror_guard_left = maxf(0.0, mirror_guard_left - delta)
	if void_left > 0.0:
		void_left -= delta
		if void_left <= 0.0:
			_left_void()
			_enter_stance("wind")
			say("Wind stance")
	if _echo_left >= 0.0:
		_echo_left -= delta
		if _echo_left < 0.0:
			_echo_blow()
	if _second_sweep >= 0.0:
		_second_sweep -= delta
		if _second_sweep < 0.0:
			_dance_sweep()


## In Wind stance each blow strikes twice, the second a moment later and weaker.
func _echo_blow() -> void:
	var d := weapon_def()
	if d.is_empty() or d["kind"] != WeaponDefs.Kind.MELEE or dead:
		return
	var stats := melee_stats(d)
	stats["damage"] = float(stats["damage"]) * ECHO_POWER
	var hits := world.melee_hit(self, d, stats)
	_show_smear(d)
	if hits > 0:
		sfx("hit", -7.0, 1.3)


func _healing_tonic() -> void:
	const FRIEND_REACH := 8.0
	var strong := AbilityNumbers.STRONG_TONIC if has_flag("strong_tonic") else 0.0
	var untouchable := AbilityNumbers.MIRACLE_CURE if has_flag("miracle_cure") else 0.0
	heal(AbilityNumbers.TONIC_HEAL + strong)
	guard_left = maxf(guard_left, untouchable)
	poison_left = 0.0
	bleed_left = 0.0
	world.fx_ring(global_position, FRIEND_REACH, Color(0.4, 0.95, 0.5))
	sfx("eat", -2.0, 0.8)
	for t: Target in world.friends_near(global_position, FRIEND_REACH):
		Net.guard_peer(world.peer_of(t), untouchable, AbilityNumbers.TONIC_FRIEND_HEAL + strong)
	if has_item("healing_mist"):
		PathUpgrades.healing_mist(self)


func cast_progress() -> float:
	return _cast_left if _cast_kind != "" else 0.0


func _is_moved_by_mist() -> bool:
	return _leap_t >= 0.0 or not _rift_targets.is_empty() or charge_left > 0.0


func _tick_mist(delta: float) -> void:
	ProfessionCapstone.tick(self, delta)
	burst_cd_left = maxf(0.0, burst_cd_left - delta)
	art_cd_left = maxf(0.0, art_cd_left - delta)
	path_art_cd_left = maxf(0.0, path_art_cd_left - delta)
	mirror_hall_left = maxf(0.0, mirror_hall_left - delta)
	PathUpgrades.tick(self, delta)
	CrownUpgrades.tick(self, delta)
	TidecallerKit.tick(self, delta)
	AscendantKit.tick(self, delta)
	if rig:
		MagitechianKit.tick(self, delta)
	if _cast_kind == "":
		return
	if _cast_kind == "sharpshooter":
		_rain_tick(delta)
	_cast_left -= delta
	if _cast_left > 0.0:
		return
	var what := _cast_kind
	_cast_kind = ""
	# The Class Upgrades of the Cavalry and the Magician have abilities of their own.
	var from := global_position
	var item := ShopDefs.art_item(what)
	if item != "" and has_item(item) and (UpgradeKit.cast(self, what) or PathUpgrades.cast(self, what)):
		ProfessionCapstone.cast(self, what, from)
		fire("art_cast", {"at": from, "success": art_cd_left > 0.5})
		return
	match what:
		"burst": mist_burst_at(global_position + Vector3.UP, 1.0)
		"leaper": _start_leap()
		"rift": _start_rift()
		"summoner": _summon_revenants()
		"guardian": raise_dome()
		"pyromaniac": _throw_bombs()
		"inventor": _invent()
		"illusionist": _mirror_swap()
		"ki_blast": _ki_blast()
		"bo_master": _pole_vault()
		"spirit_walker": _leave_body()
		"iron_mountain": _mountain_stomp()
		"stance": _change_stance()
		"command": CommanderKit.cast(self)
		"bandit": BanditKit.cast(self)
		"bandit_path": BanditKit.cast_path(self)
		"cartographer": CartographerKit.cast(self)
		"harpooner": HarpoonerKit.cast(self)
		"harpooner_path": HarpoonerKit.cast_path(self)
		"tidecaller": TidecallerKit.cast(self)
		"ferryman": FerrymanKit.cast(self)
		"ascendant": AscendantKit.cast(self)
		"magitechian": MagitechianKit.cast(self)
		"magitechian_path": MagitechianKit.cast_great(self)
		"apothecary": _healing_tonic()
		"trapper":
			trap_charges -= 1
			world.place_trap(self, global_position, TRAP_ARMING)
		"duelist":
			flurry_left = FLURRY_TIME
			say("Blade Flurry!")
			world.fx_blast(global_position + Vector3.UP, 1.6, Color(0.5, 0.75, 1.0, 0.4))
		"shadow":
			shadow_kills = 0
			if can_vanish():
				invis_left = maxf(invis_left, SHROUD_TIME)
				say("Invisible")
			else:
				say("Can't vanish for %d s" % ceili(invis_lockout))
			world.fx_mist(global_position + Vector3.UP, 1.0)
	if what != "guardian":
		ProfessionCapstone.cast(self, what, from)
	if what.ends_with("_path"):
		fire("path_cast", {"at": from, "from": from, "success": path_art_cd_left > 0.5})
	elif what != "burst":
		fire("art_cast", {"at": from, "success": art_cd_left > 0.5})


func mist_burst_at(at: Vector3, power: float) -> void:
	var radius := m("burst_radius") * (0.8 if power < 1.0 else 1.0)
	var dmg := m("burst_damage") * power * damage_multiplier()
	var col := Color(0.62, 0.92, 0.95, 0.5)
	world.fx_blast(at, radius * 0.7, col)
	if Net.active():
		Net.blast_fx(at, radius * 0.7, col)
	sfx("blast", -4.0, 1.5, 0.1)
	_noise(10.0)
	for z: Zombie in world.zombies.duplicate():
		if z.is_alive() and z.position.distance_to(at) <= radius:
			z.take_damage(dmg, z.position - at, 2.0, z.centre())
			z.freeze(WorldLight.BURST_FREEZE)
			on_hit(false)
	for r: Target in world.rivals_near(at, radius):
		world.hit_rival(r, dmg, at)
		world.status_rival(r, Net.Status.FREEZE, WorldLight.BURST_FREEZE)


## A timed damage reduction for the Guardian and nearby allies, including summons.
func raise_dome() -> void:
	var r := m("dome_radius")
	var secs := m("dome_time")
	world.fx_dome(global_position + Vector3.UP * 0.5, r, secs)
	sfx("block", 0.0, 0.7, 0.1)
	dome_left = maxf(dome_left, secs)
	var healing := (AbilityNumbers.AEGIS_HEAL if has_flag("aegis") else 0.0) + oath_reserve
	oath_reserve = 0.0
	if healing > 0.0:
		HeavyArts.heal_party(self, global_position, r, healing)
	for a in world.allies:
		if a.remote_owner == 0 and not a.dead and a.global_position.distance_to(global_position) <= r:
			a.guarded = maxf(a.guarded, secs)
	if Net.active():
		Net.dome(global_position + Vector3.UP * 0.5, r, secs)
		for t: Target in world.friends_near(global_position, r):
			Net.protect_peer(world.peer_of(t), secs, 0.0)
	if has_flag("dome_taunt"):
		for z: Zombie in world.zombies:
			if z.is_alive() and z.position.distance_to(global_position) < 22.0:
				z.taunted_by(global_position)
	ProfessionCapstone.cast(self, "guardian", global_position)
	fire("dome_raised", {})


# --- The Artificer -----------------------------------------------------------

## Where something leaves the hand, and which way it goes: up a little, to carry it.
func _throw_start() -> Vector3:
	return camera.global_position + camera.global_basis.x * 0.2 + Vector3.DOWN * 0.1 - camera.global_basis.z * 0.5


func _throw_velocity(speed: float, spread := 0.0) -> Vector3:
	var dir := (-camera.global_basis.z + Vector3.UP * 0.2).normalized()
	if spread != 0.0:
		dir = dir.rotated(Vector3.UP, spread)
	return dir * speed


func _throw_anim() -> void:
	_swing_time = 0.3
	_swing = 0.0
	_swing_keys = "throw"
	sfx("swing", -3.0, 0.8)


func _throw_bombs() -> void:
	var n := int(m("bomb_count"))
	if PathUpgrades.next_is_keg(self):
		# Great Keg: one great keg instead, twice the reach and damage.
		# No word after the throw: the HUD showed it was coming (the counter over the button, its glow).
		world.spawn_thrown(_throw_start(), _throw_velocity(15.0 * m("bomb_throw")), Color(0.42, 0.26, 0.12), func(at: Vector3) -> void: bomb_burst(at, PathUpgrades.GREAT_KEG_POWER), true, 2.4, "keg")
		n = 0
	for i in n:
		var spread := 0.0 if n == 1 else (float(i) / (n - 1) - 0.5) * 0.3
		world.spawn_thrown(_throw_start(), _throw_velocity(17.0 * m("bomb_throw"), spread), Color(0.1, 0.1, 0.12), bomb_burst, true, 1.3)
	_throw_anim()
	fire("throw", {})


func bomb_burst(at: Vector3, power := 1.0) -> void:
	var radius := m("bomb_radius") * power
	var dmg := m("bomb_damage") * damage_multiplier() * power
	var col := Color(1.0, 0.55, 0.15, 0.55)
	world.fx_blast(at, radius * 0.8, col)
	sfx("blast", -2.0, 1.0, 0.1)
	if power > 1.0:
		# The Great Keg: a shock ring as wide as its reach, burning powder thrown all round, the ground
		# shaking and a deeper boom under the blast.
		world.fx_ring(at, radius, Color(1.0, 0.42, 0.1))
		for i in 10:
			var ray := Vector3(sin(TAU * i / 10.0), 0.35, cos(TAU * i / 10.0)).normalized()
			world.fx_spark(at + Vector3.UP * 0.3, at + Vector3.UP * 0.3 + ray * radius * randf_range(0.7, 1.0), true)
		sfx("boulder_impact", -1.0, 0.7)
		if global_position.distance_to(at) < radius * 3.0:
			_shake = maxf(_shake, 0.45)
	world.make_noise(at, 16.0)
	for z: Zombie in world.zombies.duplicate():
		if z.is_alive() and z.centre().distance_to(at) <= radius:
			z.take_damage(dmg, z.position - at, 5.0, z.centre())
			z.ignite(ZombieDefs.BURN_SECONDS)
			if has_flag("bomb_stun"):
				z.stun(AbilityNumbers.BOMB_STUN)
			on_hit(false)
	for r: Target in world.rivals_near(at, radius):
		world.hit_rival(r, dmg, at)
		world.status_rival(r, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
		if has_flag("bomb_stun"):
			world.status_rival(r, Net.Status.STUN, AbilityNumbers.BOMB_STUN)
	var patch := minf(radius * 0.6, 3.6)
	world.drop_poison(at, true, m("bomb_fire"), patch)
	if Net.active():
		Net.blast_fx(at, radius * 0.8, col)
		Net.world_fx(Net.Fx.FIRE_PATCH, at, Vector3(m("bomb_fire"), patch, 0))
	if has_flag("chaotic"):
		_scatter_bomblets(at)


## The Pyromaniac's last step: every bomb throws off bomblets, and nobody knows what each will do.
func _scatter_bomblets(at: Vector3) -> void:
	var kinds: Array = WorldLight.BOMBLET_COLOURS.keys()
	for i in AbilityNumbers.BOMBLETS:
		var kind: String = kinds[randi() % kinds.size()]
		var a := randf() * TAU
		var vel := Vector3(cos(a), randf_range(0.9, 1.4), sin(a)).normalized() * randf_range(8.0, 12.0)
		var shot := world.spawn_thrown(at + Vector3.UP * 0.5, vel, WorldLight.BOMBLET_COLOURS[kind], func(p: Vector3) -> void: _bomblet_burst(p, kind), kind == "fire", 0.7)
		if shot:
			shot.chaos_left = 2


func _bomblet_burst(at: Vector3, kind: String) -> void:
	const REACH := 3.2
	var col: Color = WorldLight.BOMBLET_COLOURS[kind]
	world.fx_blast(at, REACH * 0.6, Color(col, 0.45))
	if Net.active():
		Net.blast_fx(at, REACH * 0.6, Color(col, 0.45))
	sfx("blast", -9.0, 1.4, 0.08)
	var dmg := m("bomb_damage") * 0.3 * damage_multiplier()
	for z: Zombie in world.zombies_near(at, REACH, 8):
		z.take_damage(dmg, z.position - at, 2.0, z.centre())
		on_hit(false)
		match kind:
			"fire": z.ignite(ZombieDefs.BURN_SECONDS)
			"frost": z.freeze(1.5)
			"thunder": z.stun(0.8)
			"poison":
				z.add_dot(10.0, 4.0)
				_note_poison(40.0)
	for r: Target in world.rivals_near(at, REACH):
		world.hit_rival(r, dmg, at)
		match kind:
			"fire": world.status_rival(r, Net.Status.BURN, 2.0)
			"poison": world.status_rival(r, Net.Status.POISON, 4.0)
			"frost": world.status_rival(r, Net.Status.FREEZE, 1.5)
			"thunder": world.status_rival(r, Net.Status.STUN, 0.8)
	match kind:
		"fire": world.drop_poison(at, true, 2.5, 1.6)
		"poison": world.drop_poison(at)
		"thunder": world.flash_bolt(at)


func spec_chosen() -> void:
	if class_id == "commander":
		CommanderKit.equip(self)
	if spec_id == "inventor":
		_roll_invention()
		if has_item("tesla_coil"):
			_next_invention = "tesla" # the Tesla Coil is the first thing the bag gives


## What is in the Inventor's bag right now.
func _inventions() -> Array[String]:
	var bag: Array[String] = ["volley", "flask"]
	if has_flag("inv_sentry"):
		bag.append("sentry")
	if has_flag("inv_boots"):
		bag.append("boots")
	if has_flag("inv_noise"):
		bag.append("noise")
	if has_flag("inv_magnet"):
		bag.append("magnet")
	if has_item("tesla_coil"):
		bag.append("tesla")
	return bag


func _roll_invention() -> void:
	var bag := _inventions()
	if bag.size() > 1:
		bag.erase(_last_invention)
	_next_invention = bag[randi() % bag.size()]


func _invent() -> void:
	var what := _next_invention
	if what == "":
		_roll_invention()
		what = _next_invention
	_run_invention(what)
	if ProfessionCapstone.owns(self, "inventor") and not _last_invention.is_empty() and _last_invention != what:
		_run_invention(_last_invention)
		CapstoneLook.emit(self, "wheel", eye_position(), eye_position() - global_basis.z * 1.1)
	if has_flag("eureka"):
		_later.append({"left": 0.5, "do": func() -> void: _run_invention(what)})
	if m("inv_heal") > 0.0:
		heal(m("inv_heal"))
	_last_invention = what
	_roll_invention()


func _run_invention(what: String) -> void:
	match what:
		"volley":
			_volley_left += int(m("volley_darts"))
			_volley_timer = 0.0
			sfx("spell", -3.0, 1.6)
		"flask":
			world.spawn_thrown(_throw_start(), _throw_velocity(17.0), Color(0.65, 0.95, 1.0), _flask_burst, false, 1.2)
			_throw_anim()
		"sentry":
			var at := global_position - global_basis.z * 2.0
			var cell := world.grid.to_cell(at)
			if not world.grid.is_free(cell):
				at = world.grid.to_world(world.grid.nearest_free(cell))
			world.place_sentry(self, at, WorldLight.SENTRY_TIME)
			sfx("creak", -2.0, 1.2)
		"boots":
			_act({"do": "buff", "key": "steam_boots", "stat": "speed", "val": 0.8, "secs": 4.0}, {})
			guard_left = maxf(guard_left, 2.0)
			_fog_at(global_position + Vector3.UP * 0.5, 1.2)
			sfx("wraith", -9.0, 1.6, 0.2)
		"noise":
			world.spawn_thrown(_throw_start(), _throw_velocity(17.0), Color(0.78, 0.6, 0.24), _noise_burst, false, 1.3)
			_throw_anim()
		"magnet":
			world.spawn_thrown(_throw_start(), _throw_velocity(17.0), Color(0.75, 0.2, 0.2), _magnet_burst, false, 1.3)
			_throw_anim()
		"tesla":
			PathUpgrades.tesla_coil(self)


func _tick_artificer(delta: float) -> void:
	if _volley_left > 0:
		_volley_timer -= delta
		if _volley_timer <= 0.0:
			_volley_timer = 0.09
			_volley_left -= 1
			var dir := world.assist_aim(camera.global_position, -camera.global_basis.z, 40.0)
			dir = dir.rotated(Vector3.UP, randf_range(-0.03, 0.03))
			world.spawn_dart(_throw_start(), dir * 55.0, WeaponDefs.DAMAGE * m("inv_damage") * damage_multiplier(), int(m("volley_jumps")))
			sfx("crossbow", -7.0, 1.5, 0.04)
	for i in range(_later.size() - 1, -1, -1):
		_later[i]["left"] = float(_later[i]["left"]) - delta
		if float(_later[i]["left"]) <= 0.0:
			var job: Callable = _later[i]["do"]
			_later.remove_at(i)
			job.call()


## The spark from a dart: on to whatever is close, and from there to the next.
func spark_from(first: Zombie, jumps: int, damage: float) -> void:
	var hit: Array[RID] = [first.get_rid()]
	var from := first.centre()
	first.stun(0.25)
	for i in jumps:
		var next := world.nearest_zombie_excluding(from, WorldLight.SPARK_REACH, hit)
		if next == null:
			return
		hit.append(next.get_rid())
		var to := next.centre()
		world.fx_spark(from, to)
		if Net.active():
			Net.world_fx(Net.Fx.SPARK, from, to)
		next.take_damage(damage * 0.7, to - from, 1.0, to)
		next.stun(0.25)
		on_hit(false)
		sfx("thunder", -16.0, 1.8, 0.08)
		from = to


func _flask_burst(at: Vector3) -> void:
	var radius := m("flask_radius")
	var col := Color(0.65, 0.95, 1.0, 0.5)
	world.fx_blast(at, radius * 0.8, col)
	if Net.active():
		Net.blast_fx(at, radius * 0.8, col)
	sfx("blast", -4.0, 1.6, 0.1)
	for z: Zombie in world.zombies_near(at, radius, 14):
		z.take_damage(40.0 * m("inv_damage") * damage_multiplier(), z.position - at, 0.5, z.centre())
		z.freeze(m("flask_time"))
		on_hit(false)
	for r: Target in world.rivals_near(at, radius):
		world.hit_rival(r, 40.0 * m("inv_damage") * damage_multiplier(), at)
		world.status_rival(r, Net.Status.FREEZE, m("flask_time"))


## Everything close comes to see, and then it goes off.
func _noise_burst(at: Vector3) -> void:
	world.sfx_at("bell", at, -4.0)
	world.fx_blast(at + Vector3.UP * 0.5, 1.2, Color(0.9, 0.75, 0.3, 0.4))
	for z: Zombie in world.zombies_near(at, 24.0, 16):
		z.taunted_by(at)
	_later.append({"left": 3.0, "do": func() -> void:
		var col := Color(1.0, 0.75, 0.3, 0.55)
		world.fx_blast(at, 4.5, col)
		if Net.active():
			Net.blast_fx(at, 4.5, col)
		sfx("blast", -2.0, 0.9, 0.1)
		for z: Zombie in world.zombies_near(at, 6.0, 16):
			z.take_damage(130.0 * m("inv_damage") * damage_multiplier(), z.position - at, 6.0, z.centre())
			on_hit(false)
		for r: Target in world.rivals_near(at, 6.0):
			world.hit_rival(r, 130.0 * m("inv_damage") * damage_multiplier(), at)})


func _magnet_burst(at: Vector3) -> void:
	var col := Color(0.85, 0.3, 0.3, 0.4)
	world.fx_blast(at, 3.0, col)
	if Net.active():
		Net.blast_fx(at, 3.0, col)
	sfx("blast", -6.0, 0.6, 0.1)
	for z: Zombie in world.zombies_near(at, 10.0, 16):
		z.pull_to(at)
		z.stun(3.0)
		z.take_damage(30.0 * m("inv_damage") * damage_multiplier(), Vector3.ZERO, 0.0, z.centre())
		on_hit(false)
	for r: Target in world.rivals_near(at, 10.0):
		world.hit_rival(r, 30.0 * m("inv_damage") * damage_multiplier(), at)
		world.status_rival(r, Net.Status.STUN, 3.0)


## The Illusionist's trick: gone from here and there already, with something left behind to look at.
func _mirror_swap() -> void:
	var dir := global_basis * Vector3(input_move.x, 0, input_move.y)
	if dir.length_squared() < 0.04:
		dir = -global_basis.z
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var from := global_position
	var to := leap_landing(from, dir, m("swap_range"))
	var side := Vector3(-dir.z, 0, dir.x)
	for i in int(m("swap_decoys")):
		world.spawn_ally("decoy", from + side * (i * 1.6), m("swap_decoy_time") * m("ally_time"))
		if i == 0 and ProfessionCapstone.owns(self, "illusionist"):
			var copies := ProfessionCapstone.owned_allies(self, "decoy")
			if not copies.is_empty():
				copies[-1].replay = (capstone.get("history", []) as Array).duplicate()
				copies[-1].replay_clock = 0.0
	# Everything close turns to look at what is still standing there.
	for z: Zombie in world.zombies_near(from, 14.0, 16):
		z.taunted_by(from)
	_fog_at(from + Vector3.UP, 1.2)
	global_position = to + Vector3.UP * 0.04
	velocity = Vector3.ZERO
	_fog_at(to + Vector3.UP, 0.9)
	fog_flash = 0.6
	guard_left = maxf(guard_left, 0.3)
	sfx("wraith", -8.0, 1.7, 0.2)
	if has_flag("swap_fade"):
		invis_left = maxf(invis_left, AbilityNumbers.FADE_TIME)
	if has_flag("swap_forget"):
		world.forget_around(to, AbilityNumbers.DAZZLE_REACH)
	if has_flag("swap_legion"):
		for i in AbilityNumbers.LEGION_IMAGES:
			var a := TAU * i / float(AbilityNumbers.LEGION_IMAGES) + rotation.y
			world.spawn_ally("mirror", to + Vector3(sin(a), 0, cos(a)) * 1.8, AbilityNumbers.LEGION_TIME * m("ally_time"))
	_noise(4.0)


## What a decoy does when it ends, whether it was broken or simply ran out.
func decoy_burst(at: Vector3) -> void:
	var radius := m("swap_radius")
	var dmg := m("swap_burst") * damage_multiplier()
	var col := Color(0.72, 0.4, 0.95, 0.5)
	world.fx_blast(at, radius * 0.8, col)
	if Net.active():
		Net.blast_fx(at, radius * 0.8, col)
	world.sfx_at("blast", at, -5.0)
	for z: Zombie in world.zombies_near(at, radius, 16):
		z.take_damage(dmg, z.position - at, 3.0, z.centre())
		if has_flag("swap_stun"):
			z.stun(AbilityNumbers.BURST_STUN)
		on_hit(false)
	for r: Target in world.rivals_near(at, radius):
		world.hit_rival(r, dmg, at)
		if has_flag("swap_stun"):
			world.status_rival(r, Net.Status.STUN, AbilityNumbers.BURST_STUN)


## A hit a friend's Guardian took for them.
func take_shared(amount: float) -> void:
	if dead or guard_left > 0.0:
		return
	var dmg := amount * (1.0 - WorldLight.DOME_REDUCTION if dome_left > 0.0 else 1.0) * m("damage_taken") * (1.0 - minf(0.6, m("shield"))) * FerrymanKit.ward(self) * AscendantKit.hurt_scale(self)
	hp -= dmg
	hurt_flash = maxf(hurt_flash, 0.4)
	sfx("block", -8.0, 1.0, 0.15)
	if hp <= 0.0:
		_on_fatal()


## Forward, or the way the stick points. Over low things and water, up or down the land, and never
## through a wall or further uphill than a leap can carry you.
func _start_leap(reach := -1.0) -> void:
	var dir := global_basis * Vector3(input_move.x, 0, input_move.y)
	if dir.length_squared() < 0.04:
		dir = -global_basis.z
	dir = Vector3(dir.x, 0, dir.z).normalized()
	_leap_from = global_position
	_leap_to = leap_landing(global_position, dir, m("leap_range") if reach < 0.0 else reach)
	_leap_t = 0.0
	guard_left = maxf(guard_left, 0.55)
	sfx("jump_a", -2.0, 0.8)
	_mist_trail = 0.0
	if _vaulting or ascending != "":
		return
	sfx("wraith", -9.0, 1.4, 0.3)
	fog_flash = 1.0
	_fog_at(global_position + Vector3.UP * 0.5, 1.5)


func leap_landing(from: Vector3, dir: Vector3, reach: float) -> Vector3:
	var best := from
	var space := get_world_3d().direct_space_state
	var prev := from
	var d := 0.5
	while d <= reach:
		var p := from + dir * d
		p.y = world.ground_at(p)
		if p.y - from.y > WorldLight.LEAP_CLIMB:
			break
		var q := PhysicsRayQueryParameters3D.create(prev + Vector3.UP * 1.25, p + Vector3.UP * 1.25, 1 | Terrain.LAYER)
		if not space.intersect_ray(q).is_empty():
			break
		if world.grid.is_free(world.grid.to_cell(p)):
			best = p
		prev = p
		d += 0.5
	return best


func _fog_at(at: Vector3, size: float) -> void:
	world.fx_mist(at, size)
	if Net.active():
		Net.mist(at, size)


func _tick_leap(delta: float) -> void:
	_leap_t += delta / 0.42
	_mist_trail -= delta
	if _mist_trail <= 0.0 and not _vaulting and ascending == "":
		_mist_trail = 0.07
		_fog_at(global_position + Vector3.UP * 0.7, 0.8)
	var f := minf(_leap_t, 1.0)
	var pos := _leap_from.lerp(_leap_to, f)
	pos.y += sin(f * PI) * (1.6 + _leap_from.distance_to(_leap_to) * 0.12)
	global_position = pos
	velocity = Vector3.ZERO
	if _leap_t >= 1.0:
		_leap_t = -1.0
		global_position = _leap_to + Vector3.UP * 0.04
		if capstone.has("vault_face"):
			ProfessionCapstone.face(self, capstone["vault_face"])
			capstone.erase("vault_face")
		_was_on_floor = true
		_land_dip = 1.0
		sfx("land", -3.0, 0.8)
		_noise(8.0)
		if _vaulting:
			_vault_landing()
			return
		if ascending != "":
			AscendantKit.land(self)
			return
		_fog_at(global_position + Vector3.UP * 0.4, 1.9)
		fog_flash = 1.0
		if has_item("mist_wake"):
			PathUpgrades.mist_wake(self)
		if has_flag("art_leaper") and hp < max_hp():
			heal(AbilityNumbers.LEAP_MEND_HEAL if has_flag("leap_mend") else AbilityNumbers.LEAP_HEAL)
		if has_flag("leap_mend"):
			mana = minf(max_mana(), mana + AbilityNumbers.LEAP_MEND_MIST)
		for patch: FeastPips in world.feast_pips.duplicate():
			if patch.baked and global_position.distance_to(patch.position) < 3.2 and world.has_line_of_sight(global_position + Vector3.UP * 0.45, patch.position + Vector3.UP * 0.3):
				patch.request_shatter(self)
		var hit := m("leap_damage")
		var stuns := has_flag("leap_stun")
		var freezes := has_flag("leap_freeze")
		var bounce_targets := world.zombies_near(global_position, 3.2, 8).size() if ProfessionCapstone.owns(self, "leaper") else 0
		if hit > 0.0 or stuns or freezes:
			var col := Color(0.62, 0.92, 0.95, 0.4)
			world.fx_blast(global_position + Vector3.UP * 0.2, 2.6, col)
			for z: Zombie in world.zombies_near(global_position, 4.0, 12):
				if hit > 0.0:
					z.take_damage(hit * damage_multiplier(), z.position - global_position, 2.0, z.centre())
					on_hit(false)
				if freezes:
					z.freeze(WorldLight.BURST_FREEZE)
				elif stuns:
					z.stun(1.0)
			for r: Target in world.rivals_near(global_position, 4.0):
				if hit > 0.0:
					world.hit_rival(r, hit * damage_multiplier(), global_position)
				if freezes:
					world.status_rival(r, Net.Status.FREEZE, WorldLight.BURST_FREEZE)
				elif stuns:
					world.status_rival(r, Net.Status.STUN, 1.0)

		fire("mist_land", {"hits": bounce_targets})


func nothing_to_rift() -> bool:
	return _rift_candidates().is_empty()


func _rift_candidates() -> Array:
	var out: Array = []
	var eye := eye_position()
	for z in world.zombies:
		if z.is_alive() and not z.dormant and z.position.distance_to(global_position) <= WorldLight.RIFT_REACH and world.has_line_of_sight(eye, z.centre()):
			out.append(z)
	for r: Target in world.rivals_near(global_position, WorldLight.RIFT_REACH):
		if world.has_line_of_sight(eye, r.eye_position()):
			out.append(r)
	var here := global_position
	out.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(here) < b.global_position.distance_squared_to(here))
	return out


func _start_rift() -> void:
	var all := _rift_candidates()
	_rift_targets.clear()
	for i in mini(int(m("rift_hops")), all.size()):
		_rift_targets.append(all[i])
	_rift_scarred.clear()
	_rift_timer = 0.0
	_rift_hopped = false
	if _rift_targets.is_empty():
		mana = minf(max_mana(), mana + art_cost())
		art_cd_left = 0.0


## From one to the next, untouchable, cutting each on the way through.
func _tick_rift(delta: float) -> void:
	velocity = Vector3.ZERO
	guard_left = maxf(guard_left, 0.35)
	_rift_timer -= delta
	if _rift_timer > 0.0:
		return
	_rift_timer = 0.17
	var z: Variant = null
	while z == null and not _rift_targets.is_empty():
		var next: Variant = _rift_targets.pop_front()
		if is_instance_valid(next) and ((next is Zombie and next.is_alive()) or (next is Target and not (next as Target).dead)):
			z = next
	if z == null:
		if _rift_hopped:
			_rift_hopped = false
			fire("rift_exit", {})
		return
	_rift_hopped = true
	var last_step := global_position
	var there: Vector3 = (z as Node3D).global_position
	var away := global_position - there
	away.y = 0.0
	var spot := there + (away.normalized() if away.length_squared() > 0.01 else Vector3.FORWARD) * 1.1
	var cell := world.grid.to_cell(spot)
	if not world.grid.is_free(cell):
		spot = world.grid.to_world(world.grid.nearest_free(cell))
	spot.y = world.ground_at(spot) + 0.05
	world.fx_blast(global_position + Vector3.UP, 0.8, Color(0.62, 0.92, 0.95, 0.35))
	global_position = spot
	if capstone.has("route"):
		var travelled: PackedVector3Array = capstone["route"]
		travelled.append(spot)
		capstone["route"] = travelled
	if z is Target:
		world.hit_rival(z, m("rift_damage") * damage_multiplier(), spot)
		if has_flag("rift_freeze"):
			world.status_rival(z, Net.Status.FREEZE, 0.8)
	else:
		z.take_damage(m("rift_damage") * damage_multiplier(), there - spot, 1.5, z.centre())
		if has_flag("rift_freeze") and z.is_alive():
			z.freeze(0.8)
	on_hit(false)
	if has_item("torn_rifts"):
		_rift_scarred.append(z)
		if _rift_targets.is_empty():
			# The last hop: a moment later every rift it tore opens.
			var scarred := _rift_scarred.duplicate()
			_rift_scarred.clear()
			_later.append({"left": 0.25, "do": func() -> void: PathUpgrades.torn_rifts(self, scarred)})
	if has_flag("rift_mist"):
		mana = minf(max_mana(), mana + AbilityNumbers.RIFT_MIST)
	if has_flag("rift_feast") and hp < max_hp():
		heal(AbilityNumbers.RIFT_FEAST_HEAL)
	if _rift_targets.is_empty():
		_rift_hopped = false
		fire("rift_exit", {"from": last_step})
	_swing_side = not _swing_side
	_swing_keys = WeaponAnim.keys_for("claw", _swing_side)
	_swing_time = 0.2
	_swing = WeaponAnim.HIT_MOMENT_START
	sfx("hit", -4.0, 1.3, 0.05)


func _summon_revenants() -> void:
	for i in int(m("summon_n")):
		var a := TAU * float(i) / maxf(m("summon_n"), 1.0) + rotation.y
		world.spawn_ally("revenant", global_position + Vector3(sin(a), 0, cos(a)) * 1.8, m("summon_time") * m("ally_time"))
	world.fx_blast(global_position + Vector3.UP, 2.0, Color(0.62, 0.92, 0.95, 0.35))


func damage_multiplier() -> float:
	var mult := PowerDefs.DAEMON_MULTIPLIER if has_power("daemon") else 1.0
	if has_power(PowerDefs.CROWN):
		mult *= PowerDefs.CROWN_DAMAGE
	if has_power(PowerDefs.EYE):
		mult *= PowerDefs.EYE_DAMAGE
	if void_left > 0.0:
		mult *= 2.0
	if has_flag("rage"):
		mult *= 1.0 + AbilityNumbers.RAGE_MAX * (1.0 - clampf(hp / max_hp(), 0.0, 1.0))
	return mult


# --- Movement ----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	var was := world.begin_act(self)
	_physics_step(delta)
	world.end_act(was)


func _physics_step(delta: float) -> void:
	if dead:
		head.position.y = lerp(head.position.y, 0.3, delta * 4.0)
		return
	slowed_left = maxf(0.0, slowed_left - delta)
	_status_immune = maxf(0.0, _status_immune - delta)
	hunted_left = maxf(0.0, hunted_left - delta)
	pack_left = maxf(0.0, pack_left - delta)
	if tick_on != 0:
		_tick_drinks(delta)
	if spore_left > 0.0:
		spore_left = maxf(0.0, spore_left - delta)
		_spore_light.light_energy = (1.3 + 0.25 * sin(world.now * 3.0)) * minf(1.0, spore_left)
		_spore_light.visible = spore_left > 0.0
	if rooted_left > 0.0:
		rooted_left = maxf(0.0, rooted_left - delta)
		if rooted_left == 0.0:
			_status_immune = CONTROL_RECOVERY
	if _drag_left > 0.0:
		# Hauled in on the chain, whatever else is happening; a stun waits until it is over.
		_drag_left -= delta
		var haul := Vector3(_drag_to.x - global_position.x, 0, _drag_to.z - global_position.z)
		if haul.length() <= _drag_stop or _drag_left <= 0.0:
			_drag_left = 0.0
			velocity = Vector3(0, minf(velocity.y, 0.0), 0)
			if slam_on_arrival:
				slam_on_arrival = false
				HarpoonerKit.land_slam(self)
			else:
				_status_immune = CONTROL_RECOVERY
		else:
			velocity.x = haul.normalized().x * DRAG_SPEED
			velocity.z = haul.normalized().z * DRAG_SPEED
			velocity.y = velocity.y - GRAVITY * delta if not is_on_floor() else 0.0
			move_and_slide()
			return
	if aboard >= 0:
		CampanaWar.tick_aboard(self, delta)
		if aboard >= 0:
			return
	elif world.campana_war and self == world.player:
		world.campana_war.try_board(self)
		if aboard >= 0:
			return
	if climbing >= 0:
		CampanaWar.tick_climb(self, delta)
		if climbing >= 0:
			return
	elif world.campana_war and self == world.player:
		world.campana_war.try_climb(self)
		if climbing >= 0:
			return
	if hoisted_left > 0.0:
		# Hanging from the noose: swaying a little, looking and fighting, going nowhere.
		global_position = _hoist_at + Vector3(sin(world.now * 1.7) * 0.16, 0.0, cos(world.now * 1.3) * 0.1)
		velocity = Vector3.ZERO
		input_jump = false
		if hoisted_left <= delta:
			unhoist("You struggle free!")
		else:
			hoisted_left -= delta
		return
	if frozen_left > 0.0:
		frozen_left -= delta
		if frozen_left <= 0.0:
			_status_immune = CONTROL_RECOVERY
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		input_jump = false
		move_and_slide()
		_tick_riding(delta)
		return
	if strings:
		strings.step(delta)
		return
	if capstone.has("riding_serpent"):
		return
	if ride_behind != 0:
		_tick_seat(delta)
		return
	if _cross_t >= 0.0:
		_tick_cross(delta)
		return
	if _squall_t >= 0.0:
		_tick_squall(delta)
		return
	if _leap_t >= 0.0:
		_tick_leap(delta)
		return
	if charge_left > 0.0:
		UpgradeKit.tick_charge(self, delta)
		_tick_riding(delta)
		return
	if not _rift_targets.is_empty():
		_tick_rift(delta)
		return
	var dir := global_basis * Vector3(input_move.x, 0, input_move.y)
	if _cast_kind == "sharpshooter":
		dir = Vector3.ZERO
	var speed := WALK_SPEED * m("speed") * float(weapon_def().get("burden", 1.0)) * (1.4 if has_power("speed") else 1.0) * (PowerDefs.HART_SPEED if has_power(PowerDefs.HART) else 1.0) * (1.0 + _pack_speed if pack_left > 0.0 else 1.0) * (CartographerKit.LANTERN_SPEED if has_power("lantern") else 1.0) * (0.5 if zoomed else 1.0) * (RAGE_SPEED if rage_left > 0.0 else 1.0)
	if is_riding():
		speed = WALK_SPEED * (CHARIOT_SPEED if mount_kind() == "chariot" else HORSE_SPEED) * m("horse_speed")
	elif input_move.y > 0.0:
		# Backing away is slower than walking on: straight back at BACK_SPEED, less so on a slant.
		speed *= lerpf(1.0, BACK_SPEED, input_move.normalized().y)
	if spirit_left > 0.0:
		speed *= SPIRIT_SPEED * (SPIRIT_SPEED if has_flag("swift_spirit") else 1.0)
	if slowed_left > 0.0:
		speed *= 0.6
	if rooted_left > 0.0:
		speed = 0.0
	if bleed_left > 0.0:
		speed *= BLEED_SPEED
	# In the river, not over it on a bridge.
	var wading := is_wading()
	if wading and not has_flag("sea_legs"):
		speed *= WADE_SPEED
	if world.tide and not has_flag("sea_legs"):
		speed *= world.tide.slow_at(global_position) # wading in the Mist Tide, on foot or mounted
	if world.isle_sea and not has_flag("sea_legs"):
		speed *= world.isle_sea.slow_at(global_position) # wading out from an island's shore
	var accel := 14.0 if is_on_floor() else 5.0
	velocity.x = move_toward(velocity.x, dir.x * speed, accel * speed * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, accel * speed * delta)
	_auto_jump_cd -= delta
	if (Game.auto_jump or bot_peer != 0) and is_on_floor() and _auto_jump_cd <= 0.0 and input_move.length() > 0.25 and _should_auto_jump(dir):
		input_jump = true
		_auto_jump_cd = 0.4
	if is_on_floor():
		if input_jump:
			velocity.y = JUMP_SPEED * (1.2 if is_riding() else 1.0) * (world.astra_war.spring(global_position) if world.astra_war else 1.0)
			sfx("jump_a", -6.0)
	else:
		velocity.y -= GRAVITY * delta
		if canopy:
			velocity.y = maxf(velocity.y, -(AstraWar.canopy_fall(global_position.y - world.ground_at(global_position)) if world.astra_war else CampanaWar.CANOPY_FALL)) # under a drop-canopy (Campanara)
	input_jump = false
	if world.astra_war:
		if world.astra_war.hazards:
			world.astra_war.hazards.move(self, delta)
	floor_snap_length = _snap_reach()
	_keep_off_perches(delta)
	move_and_slide()
	if canopy and is_on_floor():
		canopy = false # down (Campanara)
	if world.portals:
		_tick_islands(delta)
	elif world.astra_war:
		_tick_astra()
	if wading and global_position.y < Terrain.WATER_Y + 0.6 and world.terrain.in_water(global_position.x, global_position.z):
		var flow := world.terrain.river_flow(global_position.x, global_position.z)
		move_and_collide(Vector3(flow.x, 0, flow.y) * Terrain.CURRENT * delta)
	elif wading:
		var along := world.terrain.water_flow(global_position.x, global_position.z) # a stream's current
		move_and_collide(Vector3(along.x, 0, along.y) * Terrain.STREAM_CURRENT * delta)
	if _lure_left > 0.0:
		# A Siren's song, drawing you in over the ground whatever way you walk.
		_lure_left -= delta
		var pull := Vector3(_lure_at.x - global_position.x, 0, _lure_at.z - global_position.z)
		if pull.length() > VaelMind.SONG_CLOSE:
			move_and_collide(pull.normalized() * _lure_speed * delta)
	# However it happened, nobody stays under the ground.
	var floor_y := world.terrain.ground_height(global_position.x, global_position.z) if world.terrain.has_islands() else world.terrain.height(global_position.x, global_position.z)
	if global_position.y < floor_y - 1.0:
		global_position.y = floor_y + 0.1
		velocity.y = 0.0
	if is_on_floor() and not _was_on_floor:
		sfx("land", -8.0)
		_noise(5.0)
		_land_dip = 1.0
	_was_on_floor = is_on_floor()
	_footsteps(delta)
	_tick_riding(delta)


## How far down to reach for the floor after a step. Keeping feet on a slope or a stair needs a long
## reach, and that reach is a sweep of the whole body against the land, which is the most costly
## thing a player does each step. Standing or walking on level land it finds nothing a short reach
## would not, so there it is short.
const SNAP_FULL := 0.55
const SNAP_LEVEL := 0.06
## In water over its feet: the Village's river, or a pool or stream (Terrain.water_top).
func is_wading() -> bool:
	var at := global_position
	if world.terrain.in_water(at.x, at.z) and at.y < Terrain.WATER_Y + 0.6:
		return true
	return at.y < world.terrain.water_top(at.x, at.z) - WADE_DEPTH


func _snap_reach() -> float:
	var t := world.terrain
	var here := global_position
	var h := t.height(here.x, here.z)
	if absf(here.y - h) > 0.04:
		return SNAP_FULL # on a floor, a stair or a bridge, or in the air
	var ahead := Vector2(velocity.x, velocity.z)
	if ahead.length_squared() > 0.01:
		ahead = ahead.normalized() * 0.5
		if absf(t.height(here.x + ahead.x, here.z + ahead.y) - h) > 0.02:
			return SNAP_FULL
	elif absf(t.height(here.x + 0.5, here.z) - h) > 0.02 or absf(t.height(here.x, here.z + 0.5) - h) > 0.02:
		return SNAP_FULL
	return SNAP_LEVEL


## On the floating islands: gates to step through, and a long way down.
## Nobody stays on top of what is out of every blow's reach (World.out_of_reach; Mario, 27 Dec): a moment to catch their
## breath, and they slide off it, towards where the enemy walks. Leaping over a roof is still leaping over it.
const PERCH_TIME := 0.7 # seconds of grace
const PERCH_LOOK := 0.2
const SLIDE_PACE := 5.5
var _perch_wait := 0.0
var _perched := 0.0
var _slide := Vector3.ZERO
var _slid_from := Vector3.ZERO
func _keep_off_perches(delta: float) -> void:
	if not is_on_floor():
		return
	_perch_wait -= delta
	if _perch_wait <= 0.0:
		_perch_wait = PERCH_LOOK
		var out := not _carried_by_floor() and not world.may_perch(global_position) and world.out_of_reach(global_position)
		_perched = _perched + PERCH_LOOK if out else 0.0
		if _perched < PERCH_TIME:
			_slide = Vector3.ZERO
		elif _slide == Vector3.ZERO:
			_slide = world.way_down(global_position)
			if _slide != Vector3.ZERO and bot_peer == 0 and world.player == self:
				say("You cannot stay up here")
		elif global_position.distance_to(_slid_from) < SLIDE_PACE * PERCH_LOOK * 0.3: # held by something: round it
			_slide = world.way_down(global_position).rotated(Vector3.UP, randf_range(-1.6, 1.6))
		_slid_from = global_position
	if _slide != Vector3.ZERO:
		velocity.x = _slide.x * SLIDE_PACE
		velocity.z = _slide.z * SLIDE_PACE
		velocity.y = minf(velocity.y, 0.0)


## On something that moves: a lift, a barge, a ship's deck.
func _carried_by_floor() -> bool:
	if get_platform_velocity().length_squared() > 0.01:
		return true
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if hit.get_normal().y > 0.6 and hit.get_collider() is AnimatableBody3D:
			return true
	return false


func _tick_islands(delta: float) -> void:
	_gate_wait -= delta
	if is_on_floor() and world.terrain.height(global_position.x, global_position.z) > 0.0:
		_safe_spot = global_position
	if global_position.y < World.FALL_DEATH and spirit_left > 0.0:
		_come_back()
		return
	if global_position.y < World.FALL_DEATH:
		hit_by = "the fall"
		guard_left = 0.0
		_kill()
		if not dead:
			# Undying Rage brings you back up.
			global_position = _safe_spot
			velocity = Vector3.ZERO
		return
	if _gate_wait > 0.0:
		return
	var out := world.portals.exit_from(global_position)
	if out != Vector3.INF:
		global_position = out
		velocity = Vector3.ZERO
		_gate_wait = 1.5
		sfx("spell", -4.0, 1.5)
		hurt_flash = 0.0
		world.fx_ring(out, 3.0, Color(0.45, 0.98, 0.92))


## Astravale: off the edge of a region, an Armada canopy catches you (AstraWar.catch).
func _tick_astra() -> void:
	if dead or aboard >= 0 or world.astra_war.land.walked:
		return
	var i := world.astra_war.land.nearest_region(global_position)
	if global_position.y < world.astra_war.land.regions[i].w - AstraWar.FALL_DEPTH:
		if spirit_left > 0.0:
			_come_back()
			return
		world.astra_war.catch(self)


## Everything waited for comes back this much sooner (the Singing Orchard, AstraWar).
func quicken(delta: float) -> void:
	burst_cd_left = maxf(0.0, burst_cd_left - delta)
	art_cd_left = maxf(0.0, art_cd_left - delta)
	path_art_cd_left = maxf(0.0, path_art_cd_left - delta)
	if class_def().get("mana", false):
		mana = minf(max_mana(), mana + MANA_REGEN * m("mana_regen") * delta)


## And later: what is on its way back comes slower, and so does the Mist (a Ferral damper, TornadaWar).
func dampen(delta: float) -> void:
	for clock: StringName in [&"burst_cd_left", &"art_cd_left", &"path_art_cd_left"]:
		if float(get(clock)) > 0.0:
			set(clock, float(get(clock)) + delta)
	if class_def().get("mana", false):
		mana = maxf(0.0, mana - MANA_REGEN * m("mana_regen") * delta)


## Riding behind a friend: their horse goes where they go. You can look around and fight.
func _tick_seat(delta: float) -> void:
	var a: Avatar = Net.avatar(ride_behind)
	if a == null or a.dead or not a.is_mounted():
		leave_horse()
		return
	var behind := Vector3(sin(a.rotation.y), 0, cos(a.rotation.y)) * 0.85
	global_position = a.global_position + behind
	velocity = a.velocity
	_tick_riding(delta)


func can_board() -> bool:
	return Net.active() and not dead and ride_behind == 0 and not is_riding() and Net.nearby_horse(global_position) != 0


func board() -> void:
	var peer: int = Net.nearby_horse(global_position)
	if peer != 0:
		Net.ask_to_ride(peer)


func leave_horse() -> void:
	if ride_behind != 0:
		Net.stop_riding(ride_behind)
	ride_behind = 0
	velocity = Vector3.ZERO
	global_position.y = maxf(global_position.y, world.ground_at(global_position) + 0.05)
	say("You climb down")


func _noise(radius: float) -> void:
	world.make_noise(global_position, radius * maxf(0.15, m("noise")))


## Something low ahead with free space above it, like a fence or a crate.
func _should_auto_jump(dir: Vector3) -> bool:
	if world.vael_sites and not is_riding():
		return rooted_left <= 0.0 and VaelVault.landing(self, world, dir) != Vector3.INF
	var flat := Vector3(dir.x, 0, dir.z)
	if flat.length_squared() < 0.01:
		return false
	flat = flat.normalized()
	var space := get_world_3d().direct_space_state
	var from := global_position
	var reach := 1.5 if is_riding() else 0.95
	# Barriers count: a window's opening is not a gap to jump through.
	var low := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.35, from + Vector3.UP * 0.35 + flat * reach, 1)
	var ahead := space.intersect_ray(low)
	if ahead.is_empty():
		return false
	# A bell-lift's cage, or riding one: nothing to hop at (Mario, 21 Dec: "when you go into a lift,
	# you auto-jump"). Its floor is walked onto, and you jump yourself if it is above you.
	if (ahead["collider"] as Object).has_meta("lift") or _on_lift():
		return false
	# Stairs and slopes are walked up, not jumped at.
	if (ahead["normal"] as Vector3).y > 0.5:
		return false
	# What bodies cannot pass counts as much as what can be seen: the unseen column over a bonfire, the
	# river's edge and the edge of the map are nothing to jump at, however low the thing in front is.
	var high := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.25, from + Vector3.UP * 1.25 + flat * (reach + 0.35), 1 | Terrain.WINDOW | Terrain.BARRIER)
	if not space.intersect_ray(high).is_empty():
		return false
	var overhead := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 1.7, from + Vector3.UP * 2.9, 1 | Terrain.BARRIER)
	return space.intersect_ray(overhead).is_empty()


func _on_lift() -> bool:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i).get_collider()
		if hit and hit.has_meta("lift"):
			return true
	return false


## Walking with the stick pushed halfway is quiet. Running is heard from further away.
func _footsteps(delta: float) -> void:
	var horiz := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or horiz < 1.0:
		return
	_step_timer -= delta * horiz
	if _step_timer <= 0.0:
		_step_timer = 2.3
		if not is_riding():
			if is_wading():
				sfx("wade", -11.0, 1.0, 0.1)
			else:
				sfx("step", -15.0, 1.0, 0.1)
	_noise_timer -= delta
	if _noise_timer <= 0.0:
		_noise_timer = 0.5
		var loud := 11.0 if horiz > WALK_SPEED * 0.65 else 3.0
		_noise(16.0 if is_riding() else loud)


func _process(delta: float) -> void:
	var was := world.begin_act(self)
	_process_step(delta)
	world.end_act(was)


func _process_step(delta: float) -> void:
	hurt_flash = maxf(0.0, hurt_flash - delta * 2.2)
	heal_flash = maxf(0.0, heal_flash - delta * 2.2)
	hurt_dir_time = maxf(0.0, hurt_dir_time - delta * 1.4)
	level_flash = maxf(0.0, level_flash - delta * 1.2)
	breach_flash = maxf(0.0, breach_flash - delta * 2.0)
	_report_mending(delta)
	_tick_primed_glow(delta)
	hit_marker = maxf(0.0, hit_marker - delta * 4.0)
	toast_time = maxf(0.0, toast_time - delta)
	support_left = maxf(0.0, support_left - delta)
	_cooldown -= delta
	if dead:
		return
	if not at_top() and world.director and world.director.is_processing() and world.director.running and not world.director._won:
		_award_match_xp(world.director.elapsed)
	if poison_left > 0.0 or bleed_left > 0.0:
		poison_left -= delta
		bleed_left -= delta
		_debuff_tick -= delta
		if _debuff_tick <= 0.0:
			_debuff_tick = 1.0
			hit_by = "poison" if poison_left > 0.0 else "bleeding"
			hurt(DEBUFF_DPS, global_position)
			if dead:
				return
	if burn_time > 0.0:
		burn_time -= delta
		if guard_left <= 0.0:
			hp -= BURN_DPS * delta
			damaged.emit(BURN_DPS * delta, "flames")
			hurt_flash = maxf(hurt_flash, 0.3)
			sfx("burn", -14.0, 1.0, 0.5)
			if hp <= 0.0:
				hit_by = "flames"
				_on_fatal()
				if dead:
					return
	_tick_powers(delta)
	_tick_mist(delta)
	_tick_artificer(delta)
	_lit_timer -= delta
	if _lit_timer <= 0.0:
		_lit_timer = 0.25
		_lit = weapon_def().get("burns", false) or has_power("lantern") or world.in_firelight(global_position)
		_refresh_light()
		_warm = world.beside_bonfire(global_position)
		# Stand at the stones too long and you catch fire, and keep burning while you stay.
		if not dead and world.at_bonfire(global_position):
			_scorch += 0.25
			if _scorch >= WorldLight.SCORCH_AFTER:
				if burn_time <= 0.0:
					sfx("burn", -6.0)
				ignite(ZombieDefs.BURN_SECONDS)
		else:
			_scorch = 0.0
	fog_flash = maxf(0.0, fog_flash - delta * 2.6)
	if _warm and hp < max_hp():
		hp = minf(max_hp(), hp + WorldLight.WARMTH * delta)
	if _melee_pending >= 0.0:
		_melee_pending -= delta
		if _melee_pending < 0.0:
			_do_melee_hit()
	_flail_idle += delta
	_cleave_idle += delta
	if _fervour > 0:
		_fervour_left -= delta
		if _fervour_left <= 0.0:
			_fervour = 0
	if harpoon_out:
		_tick_harpoon(delta)
	if world.isle_sea:
		_tick_sea(delta)
	if _flail_idle > 1.4:
		_flail_stacks = 0
	if strings:
		strings.tick(delta)
		strings.fire()
		if bot_peer == 0:
			_animate_view(delta)
		return
	_handle_fire()
	if bot_peer == 0:
		_animate_view(delta)
		if _vm_fist:
			_held.tick(delta, world, camera.global_position)
			_pose_forearm()
	else:
		# Nobody sees a bot's hands, but its swings still need their timing.
		if _swing < 1.0:
			_swing = minf(1.0, _swing + delta / _swing_time)


func attack_interval(d: Dictionary) -> float:
	var rate: float = d["rate"]
	if rage_left > 0.0:
		rate /= RAGE_SPEED
	if flurry_left > 0.0:
		rate /= FLURRY_RATE
	if pack_left > 0.0:
		rate /= 1.0 + AscendantKit.PACK_RATE
	if d["kind"] == WeaponDefs.Kind.MELEE:
		rate /= m("melee_rate")
		if d.get("momentum", false):
			rate /= 1.0 + _flail_stacks * 0.35
		if d.has("fervour") and _fervour > 0:
			rate /= 1.0 + _fervour * float(d["fervour_rate"])
		if has_flag("blood_frenzy") and hp < max_hp() * AbilityNumbers.FRENZY_BELOW:
			rate /= AbilityNumbers.FRENZY_RATE
	elif d["kind"] == WeaponDefs.Kind.SPELL:
		rate /= m("spell_rate")
	else:
		rate /= m("ranged_rate")
	if rig and d.get("magitech", false):
		rate /= rig.pace(self)
	return rate


func _handle_fire() -> void:
	if aboard >= 0 and world.astra_war and world.astra_war.fire_gun(self):
		return # at one of the flagship's deck guns
	if ProfessionCapstone.owns(self, "adorer_pelagros") and ProfessionCapstone.armed(self, "platter") and input_fire and _cooldown <= 0.0 and frozen_left <= 0.0:
		ProfessionCapstone.swing_platter(self)
		return
	if capstone.has("possession"):
		if input_fire and _cooldown <= 0.0 and frozen_left <= 0.0:
			ProfessionCapstone.weapon_started(self)
		return
	if capstone.get("left_trident", false) and weapon_id() == "trident":
		return
	var d := weapon_def()
	if d.is_empty() or not input_fire or _cooldown > 0.0 or _is_moved_by_mist() or frozen_left > 0.0 or spirit_left > 0.0:
		return
	if WeaponDefs.uses_arrows(d) and arrows <= 0:
		_bash("No arrows")
		return
	if WeaponDefs.own_ammo(weapon_id()) > 0 and ammo_of(weapon_id()) <= 0:
		_bash("No throws left")
		return
	if d["kind"] == WeaponDefs.Kind.SPELL and mana < float(d["cost"]) * m("spell_cost"):
		_bash("No mana")
		return
	if d["kind"] == WeaponDefs.Kind.MELEE and d.has("cost"):
		if mana < float(d["cost"]):
			_bash("No mist")
			return
		mana -= float(d["cost"])
	if d.get("returning", false) and _axe_out:
		return
	if d.has("tethered") and harpoon_out:
		return
	invis_left = 0.0
	_cooldown = attack_interval(d)
	attack_count += 1
	_vm_mesh.attack()
	if d.get("magitech", false) and rig:
		MagitechianKit.attack(self, d)
		return
	match d["kind"]:
		WeaponDefs.Kind.MELEE:
			if weapon_id() == "war_staff":
				_war_attacks += 1
				if _war_attacks % PathUpgrades.bolt_every(self) == 0:
					_cast_bolt(CommanderKit.STAFF_BOLT)
					return
			_start_swing(d)
			_flail_idle = 0.0
			if d.get("momentum", false):
				_flail_stacks = mini(3, _flail_stacks + 1)
			if d.has("swing_sound"):
				sfx(str(d["swing_sound"]), -3.0, randf_range(0.94, 1.06))
			elif WeaponDefs.is_two_handed(weapon_id()):
				sfx("heavy_swing", -3.0, randf_range(0.92, 1.05))
			else:
				sfx("swing", -3.0, 1.15 if weapon_id() == "dagger" else 1.0)
		WeaponDefs.Kind.RANGED:
			if d.get("returning", false):
				_throw_axe(d)
			else:
				if WeaponDefs.uses_arrows(d) and randf() >= m("arrow_save"):
					arrows -= 1
				elif WeaponDefs.own_ammo(weapon_id()) > 0:
					own_ammo[weapon_id()] = ammo_of(weapon_id()) - 1
				_fire_arrow(d)
				_spent_weapon()
				if d.has("tethered"):
					harpoon_out = true
					_harpoon_back = HarpoonerKit.harpoon_return(self, float(d["tethered"]))
					_let_go_of_harpoon()
		WeaponDefs.Kind.SPELL:
			mana -= float(d["cost"]) * m("spell_cost")
			_cast_bolt(d)


## With nothing left to shoot you can still hit with what you hold: weak, but never helpless.
func _bash(reason: String) -> void:
	invis_left = 0.0
	say(reason)
	sfx("empty", -6.0, 1.0, 0.3)
	sfx("swing", -5.0, 0.8)
	_cooldown = BASH["rate"]
	_bash_anim = 1.0
	_bashing = true
	_melee_pending = 0.14


## Each blow starts where the last one ended, so a run of attacks reads as a real combination.
func _start_swing(d: Dictionary) -> void:
	_swing_time = clampf(_cooldown * 0.85, 0.2, 0.85)
	_swing = 0.0
	_swing_side = not _swing_side
	_swing_keys = WeaponAnim.keys_for(str(d.get("swing", "")), _swing_side)
	if has_flag("bo_master") and d.get("swing", "") == "bo":
		_bo_hits += 1
		if _bo_hits % (2 if has_flag("hundred_hands") else 3) == 0:
			_sweep_now = true
			_swing_keys = "bo_spin"
			_swing_time = maxf(_swing_time, 0.5)
	_melee_pending = minf(_swing_time * SWING_HIT, 0.24)
	_smear_left = 0.0


func _ranged_mult() -> float:
	var mult := m("ranged_damage") * damage_multiplier()
	if class_id == "harpooner" and HarpoonerKit.by_own_line(self):
		mult *= 1.0 + HarpoonerKit.CROWS_NEST
	if weapon_def().get("spec", "") == "pathfinder":
		mult *= 1.0 + m("find_damage")
	if is_riding():
		mult *= m("riding_ranged")
	if has_flag("still_aim") and Vector2(velocity.x, velocity.z).length() < 0.5:
		mult *= AbilityNumbers.STILL_AIM
	return mult


func _show_smear(d: Dictionary) -> void:
	var roll := WeaponAnim.smear_roll(_swing_keys)
	if is_nan(roll):
		return
	_smear_left = WeaponAnim.SMEAR_TIME
	_smear_roll = roll
	_smear.scale = Vector3.ONE * clampf(float(d.get("range", 2.5)) / 2.6, 0.75, 1.3)
	_smear.material_override = WeaponAnim.mist_smear() if d.get("swing", "") == "claw" else null
	_smear.visible = true


func _fire_arrow(d: Dictionary) -> void:
	var dir := world.assist_aim(camera.global_position, -camera.global_basis.z, float(d["range"]))
	var start := camera.global_position + dir * 0.5 + camera.global_basis.x * 0.08 + Vector3.DOWN * 0.06
	var power := m("ranged_power")
	var speed: float = float(d["speed"]) * power
	var max_range: float = float(d["range"]) * power
	var dmg := WeaponDefs.DAMAGE * float(d.get("power", 1.0)) * _ranged_mult()
	_shot_count += 1
	if has_flag("overdraw") and _shot_count % AbilityNumbers.OVERDRAW_EVERY == 0:
		dmg *= AbilityNumbers.OVERDRAW_POWER
	if has_flag("killing_shot") and _kill_shot_cd <= 0.0:
		_kill_shot_cd = AbilityNumbers.KILLING_SHOT_EVERY
		dmg = AbilityNumbers.KILLING_SHOT_DAMAGE # the HUD showed it armed before the shot
	var musket := weapon_id() == "musket"
	var breach := musket and PathUpgrades.load_breach_round(self)
	if breach:
		dmg *= PathUpgrades.BREACH_DAMAGE
		breach_flash = 1.0
	var shot := world.spawn_player_arrow(self, start, dir * speed + Vector3.UP * 0.5, float(d["gravity"]), max_range, float(d["knock"]), dmg, true, "musket_ball" if musket else "")
	if shot and breach:
		shot.pierce += PathUpgrades.BREACH_PIERCE
	ProfessionCapstone.mounted_shot(self)
	if has_flag("twin_shot"):
		var side := dir.rotated(Vector3.UP, deg_to_rad(4.0))
		world.spawn_player_arrow(self, start, side * speed + Vector3.UP * 0.5, float(d["gravity"]), max_range, float(d["knock"]), dmg)
	_kick = 1.0
	if d.get("silent", false):
		sfx("bow", -16.0, 1.6)
		return
	if breach:
		sfx("blast", -5.0, 1.5, 0.05)
		_noise(10.0)
		return
	if d.get("gun", false):
		sfx("flare_shot", -2.0, randf_range(0.96, 1.04))
		_noise(10.0)
		return
	if d.get("shot", "") == "light":
		sfx("hoop_shot", -2.0, randf_range(0.97, 1.03))
		_noise(4.0)
		return
	if d.has("shot"):
		_swing_time = 0.3
		_swing = 0.0
		_swing_keys = "throw"
		if d["shot"] == "harpoon":
			sfx("harpoon_throw", -2.0, randf_range(0.95, 1.05))
		elif d["shot"] == "chakram":
			sfx("chakram_throw", -3.0, randf_range(0.95, 1.05))
		elif d["shot"] == "bolas":
			sfx("bolas_throw", -3.0, randf_range(0.95, 1.05))
		else:
			sfx("swing", -3.0, 0.75)
	elif d.has("swing_sound"):
		sfx(str(d["swing_sound"]), -3.0, randf_range(0.95, 1.05))
	else:
		sfx("crossbow" if weapon_id() == "crossbow" else "bow", -2.0, 0.85 if weapon_id() == "longbow" else 1.0)
	_noise(4.0)


func _throw_axe(d: Dictionary) -> void:
	var dir := world.assist_aim(camera.global_position, -camera.global_basis.z, float(d["range"]))
	var start := camera.global_position + dir * 0.5 + camera.global_basis.x * 0.08
	_axe_out = true
	_swing_time = 0.3
	_swing = 0.0
	_swing_keys = "throw"
	var dmg := WeaponDefs.DAMAGE * float(d.get("power", 1.0)) * _ranged_mult()
	world.spawn_axe(self, start, dir * float(d["speed"]) * m("ranged_power"), float(d["range"]) * m("ranged_power"), float(d["knock"]), dmg)
	sfx("swing", -3.0, 0.8)
	_noise(3.0)


func axe_returned() -> void:
	_axe_out = false
	_vm_mesh.visible = true
	_switch_anim = 0.18
	sfx("weapon_change", -8.0, 1.2)


func _cast_bolt(d: Dictionary) -> void:
	var dir := world.assist_aim(camera.global_position, -camera.global_basis.z, float(d["range"]))
	var start := camera.global_position + dir * 0.6 + camera.global_basis.x * 0.12 + Vector3.DOWN * 0.02
	_shot_count += 1
	var meteor := has_flag("meteor") and _shot_count % AbilityNumbers.METEOR_EVERY == 0
	var dmg := WeaponDefs.DAMAGE * m("spell_damage") * damage_multiplier() * (1.8 if weapon_id() == "war_staff" else 1.0)
	var element := ""
	if has_flag("elements"):
		element = ["fire", "frost", "storm"][_shot_count % 3]
	world.spawn_bolt(self, start, dir * float(d["speed"]), float(d["range"]), float(d["knock"]), dmg, meteor, element, weapon_id() == "war_staff", ProfessionCapstone.loaded_element(self))
	_swing_time = clampf(_cooldown * 0.85, 0.2, 0.6)
	_swing = 0.0
	_swing_keys = "cast"
	sfx("spell", -3.0, 0.7 if meteor else 1.0)
	_noise(4.0)


func melee_stats(d: Dictionary) -> Dictionary:
	var mult := m("melee_damage") * damage_multiplier() * _next_hit_mult
	if d.get("spec", "") == "pathfinder":
		mult *= 1.0 + m("find_damage")
	if has_flag("rooted") and stone_skin >= SKIN_STRONG:
		mult *= AbilityNumbers.ROOTED
	if is_riding():
		mult *= m("riding_damage") * (2.0 if has_flag("couched") else 1.0)
	if d.get("charge", false) and (is_riding() or Vector2(velocity.x, velocity.z).length() > WALK_SPEED * 0.8):
		mult *= 1.5
	return {
		"damage": WeaponDefs.DAMAGE * mult * float(d.get("power", 1.0)),
		"range": float(d["range"]) + m("melee_reach") + (m("trident_reach") if d.has("tide") else 0.0),
		"cone": float(d["cone"]) + m("melee_cone"),
		"hits": int(d["max_hits"]) + int(m("melee_hits")) + (int(m("trident_hits")) if d.has("tide") else 0),
		"knock": float(d["knock"]) * m("knock"),
	}


func _do_melee_hit() -> void:
	var d := weapon_def()
	if _bayonet_pending:
		d = musket_bayonet()
		_bayonet_pending = false
	if _bashing:
		d = BASH
		_bashing = false
	if d.is_empty() or d["kind"] != WeaponDefs.Kind.MELEE:
		return
	var stats := melee_stats(d)
	# Battleaxe: every third blow in a row is a cleaving chop.
	if int(d.get("cleave", 0)) > 0:
		_cleave_count = _cleave_count + 1 if _cleave_idle < 2.0 else 1
		_cleave_idle = 0.0
		if _cleave_count % int(d["cleave"]) == 0:
			stats["damage"] *= 2.0
			stats["knock"] *= 1.8
			world.fx_blast(global_position + Vector3.UP * 0.3 - global_basis.z * 1.6, 1.4, Color(0.95, 0.75, 0.5, 0.45))
			sfx("cleave", -1.0, randf_range(0.95, 1.05))
	# The Warden's Glaive: every third blow in a row lets a crescent of light go.
	if d.has("crescent"):
		_cleave_count = _cleave_count + 1 if _cleave_idle < 2.0 else 1
		_cleave_idle = 0.0
		if _cleave_count % int(d["crescent"]) == 0:
			world.spawn_crescent(self, eye_position() - camera.global_basis.z * 0.9 + Vector3.DOWN * 0.45, -camera.global_basis.z, float(d["crescent_reach"]), float(stats["damage"]) * float(d["crescent_power"]))
			sfx("glaive_crescent", -1.0, randf_range(0.96, 1.04))
	if d.has("censer") and censer >= int(d["censer"]):
		# The Censer Flail's release: one sweep all round, further and harder, trailing smoke.
		_censer_release = true
		stats["damage"] *= float(d["censer_power"])
		stats["range"] = float(d["censer_reach"])
		stats["cone"] = 360.0
		stats["hits"] = int(stats["hits"]) * 3
		censer = 0
	var hits := world.melee_hit(self, d, stats)
	if _censer_release:
		_censer_release = false
		world.censer_fx(global_position, float(d["censer_reach"]))
		if Net.active():
			Net.world_fx(Net.Fx.CENSER, global_position, Vector3(float(d["censer_reach"]), 0, 0))
	elif d.has("censer") and hits > 0:
		censer = mini(int(d["censer"]), censer + 1)
		if censer == int(d["censer"]):
			sfx("censer_ready", -4.0)
	if d.has("quake") and d != BASH:
		hits += _anchor_quake(d, stats)
	if d.has("keg") and hits > 0: # the Powder Maul: every so many that land
		_keg_blows += 1
		if _keg_blows >= int((d["keg"] as Vector3).x):
			_keg_blows = 0
			world.keg_off(self, world.last_melee[0].centre() if not world.last_melee.is_empty() else eye_position() - camera.global_basis.z * 1.8, d["keg"])
	if hits > 0 and d != BASH:
		fire("melee_swing", {})
	_next_hit_mult = 1.0
	if d != BASH:
		_show_smear(d)
	if _sweep_now:
		_sweep_now = false
		_bo_sweep()
	if class_id == "adept" and hits > 0 and d != BASH and STANCES.has(stance):
		stance_hits = mini(3, stance_hits + 1)
		if stance_hits == 3 and not _stance_mastered:
			mods["melee_damage"] += AbilityNumbers.STANCE_MASTERY
			_stance_mastered = true
	if stance == "wind" and hits > 0 and d != BASH:
		_echo_left = ECHO_AFTER
	if hits > 0:
		_shake = maxf(_shake, 0.1 + float(d.get("knock", 1.0)) * 0.05)
		sfx("hammer" if d.has("stun") else "hit", -3.0 if not d.has("stun") else -1.0)
		sfx("clang", -14.0, 1.0, 0.1)
		_noise(float(d.get("loud", 9.0)))


## A Ship's Anchor meeting the ground: everything within its reach that the blow itself missed takes
## a share of it and staggers. Returns how many it caught.
func _anchor_quake(d: Dictionary, stats: Dictionary) -> int:
	# Project the anchor's crown at the authored contact frame onto the actual floor.
	var strike := WeaponAnim.sample(WeaponAnim.keys_for("slam", true), SWING_HIT, float(d.get("arc", 1.0)))
	var crown: Vector3 = d["pos"] + strike[0] + (strike[1] as Quaternion) * Vector3(0, 0.9 * float(d["scale"]), 0)
	var eye := eye_position()
	var view := camera.global_basis if camera else global_basis
	var tip := view * crown
	var at := eye + Vector3(tip.x, 0.0, tip.z)
	var wall := get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(eye, at, 1 | Terrain.LAYER))
	if not wall.is_empty():
		at = Vector3(wall["position"]) + Vector3(wall["normal"]) * 0.06
	at = world.floor_contact(at)
	var reach := float(d["quake"])
	var caught := 0
	var was := world.begin_act(self)
	for z: Zombie in world.zombies_near(at, reach, 24):
		if not z.is_alive() or z.flies or world.last_melee.has(z):
			continue
		var flat := Vector3(z.position.x - at.x, 0, z.position.z - at.z)
		if flat.length() > reach + z.body_radius():
			continue
		world.damage_zombie(z, modify_damage(z, float(stats["damage"]) * float(d["quake_share"])), flat.normalized(), 1.5, z.centre(), false)
		z.stun(float(d["quake_stagger"]))
		caught += 1
	if Net.pvp():
		for t: Target in world.rivals_near(at, reach):
			if t.global_position.distance_to(at) <= reach:
				world.hit_rival(t, float(stats["damage"]) * float(d["quake_share"]), at)
				status_on(world.peer_of(t), Net.Status.STUN, float(d["quake_stagger"]))
				caught += 1
	world.end_act(was)
	world.anchor_quake_fx(at, reach)
	if Net.active():
		Net.world_fx(Net.Fx.QUAKE, at, Vector3(reach, 0, 0))
	shake(0.55)
	_noise(18.0)
	return caught


## Thrown, the harpoon is no longer in your hands: its slot stays empty until it comes back, and you
## turn to your other weapon if you carry one.
func _let_go_of_harpoon() -> void:
	_harpoon_slot = current
	slots[current] = "fists" if class_id == "monk" else null
	if not class_def().get("one_weapon", false) and not _slot_free(1 - current):
		current = 1 - current
	_equip()


## Your Whaler's Harpoon, out in the world: taken back when you walk over it, or back by itself once
## its time is up. If you picked up another meanwhile, the thrown one is simply gone.
func _tick_harpoon(delta: float) -> void:
	var lying: Node3D = world.harpoons.get(net_id(), null)
	if slots.has("harpoon"):
		_harpoon_home(false)
		return
	_harpoon_back -= delta
	if lying and is_instance_valid(lying) and lying.global_position.distance_to(global_position) < HARPOON_REACH:
		_harpoon_home(true)
	elif _harpoon_back <= 0.0:
		_harpoon_home(true)


const HARPOON_REACH := 1.8 # metres from your thrown harpoon at which you take it back


func _harpoon_home(in_hand: bool) -> void:
	harpoon_out = false
	world.take_harpoon(net_id())
	if Net.active():
		Net.world_fx(Net.Fx.HARPOON_GONE, Vector3.ZERO, Vector3.ZERO, net_id())
	if in_hand:
		sfx("harpoon_reel", -4.0)
		_harpoon_to_hand()
	_harpoon_slot = -1


## Back from the throw: into empty hands if you have them, else the slot it left, else the other.
## With both hands full it drops at your feet, to be picked up like any weapon.
func _harpoon_to_hand() -> void:
	var one: bool = class_def().get("one_weapon", false)
	var slot := -1
	if _slot_free(current):
		slot = current
	elif _harpoon_slot >= 0 and _harpoon_slot < slots.size() and _slot_free(_harpoon_slot) and not (one and _harpoon_slot != 0):
		slot = _harpoon_slot
	elif not one and _slot_free(1 - current):
		slot = 1 - current
	if slot < 0:
		world.drop_weapon(global_position, "harpoon")
		say("Both hands full: your harpoon lies at your feet")
		return
	slots[slot] = "harpoon"
	if slot == current:
		_equip()
		_switch_anim = 0.18


## Rules applied to every zombie a melee swing connects with.
func on_melee_connect(z: Zombie, d: Dictionary) -> void:
	var was_soaked := z.soaked_left > 0.0
	_ki_from_blow()
	_comb_mark = z
	if d.has("tide") and class_id == "tidecaller":
		TidecallerKit.on_trident_hit(self, z)
	if class_id == "ferryman":
		FerrymanKit.on_blow(self, z)
	if class_id == "ascendant":
		AscendantKit.on_blow(self, z)
	if stance == "flame":
		z.ignite(ZombieDefs.BURN_SECONDS)
	if has_flag("void_walker") and STANCES.has(stance):
		_void_hits[stance] = true
	if has_flag("execution") and z.is_alive() and not z.is_boss() and not z.is_miniboss() and z.hp < z.max_hp * AbilityNumbers.EXECUTE_BELOW:
		z.take_damage(9999.0, Vector3.FORWARD, 0.0, z.centre())
		return
	if has_flag("blood_frenzy") and hp < max_hp() * AbilityNumbers.FRENZY_BELOW:
		hp = minf(max_hp(), hp + AbilityNumbers.FRENZY_HEAL)
	if weapon_id() == "musket" and has_flag("bayonet_stagger"):
		z.stun(AbilityNumbers.BAYONET_STAGGER)
	if d.get("burns", false):
		z.ignite(ZombieDefs.BURN_SECONDS)
	if d.has("stun"):
		z.stun(float(d["stun"]))
	if d.get("bleed", false):
		z.add_dot(8.0, 3.0, true)
	if d.has("drags"):
		# Caught on the hook: dragged in (world.melee_hit pulls it), or, too big for that, only staggered.
		z.stun(float(d["drag_stagger"]))
		world.sfx_at("hook_catch", z.centre(), -3.0)
	if d.has("slows"):
		z.slow(float(d["slows"]))
	if _censer_release:
		var smoke: Vector2 = d["censer_smoke"]
		z.add_dot(smoke.x, smoke.y)
	if rage_left > 0.0:
		z.ignite(ZombieDefs.BURN_SECONDS)
	if d.get("backstab", false) and z.is_alive():
		var facing := Vector3(sin(z.rotation.y), 0, cos(z.rotation.y))
		if facing.dot(global_position - z.position) < 0.0:
			z.take_damage(melee_stats(d)["damage"], Vector3.ZERO, 0.0, z.centre())
			say("Backstab!")
	_antler_root(z)
	if class_id == "harpooner":
		HarpoonerKit.on_blow(self)
	fire("hit", {"z": z, "was_soaked": was_soaked})
	_harden()


## A melee blow that lands on another player brings its rules along.
func on_melee_rival(peer: int, d: Dictionary) -> void:
	_ki_from_blow()
	if stance == "flame":
		status_on(peer, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
	if has_flag("void_walker") and STANCES.has(stance):
		_void_hits[stance] = true
	if d.get("burns", false):
		status_on(peer, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
	if d.has("stun"):
		status_on(peer, Net.Status.STUN, float(d["stun"]))
	if d.get("bleed", false):
		status_on(peer, Net.Status.BLEED, 3.0)
	if d.has("drags"):
		status_on(peer, Net.Status.STUN, float(d["drag_stagger"]))
	if d.has("slows"):
		status_on(peer, Net.Status.SLOW, float(d["slows"]))
	if has_power("antler_charm"):
		status_on(peer, Net.Status.ROOT, PowerDefs.ANTLER_ROOT)
	if class_id == "harpooner":
		HarpoonerKit.on_blow(self)
	fire("hit", {"rival": peer})
	_harden()


## Arrows and bolts likewise.
func on_shot_rival(peer: int, fire_shot: bool, frost_shot: bool) -> void:
	gain_ki(KI_PER_SHOT)
	if fire_shot:
		status_on(peer, Net.Status.BURN, ZombieDefs.BURN_SECONDS)
	if frost_shot:
		status_on(peer, Net.Status.SLOW, ZombieDefs.BURN_SECONDS)
	if has_power("antler_charm"):
		status_on(peer, Net.Status.ROOT, PowerDefs.ANTLER_ROOT)
	fire("shot", {"rival": peer})


## Rules for arrows and bolts that reach a zombie.
func on_shot_connect(z: Zombie) -> void:
	gain_ki(KI_PER_SHOT)
	_comb_mark = z
	if class_id == "harpooner":
		HarpoonerKit.on_blow(self)
	_antler_root(z)
	fire("shot", {"z": z})


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func on_hit(head_shot: bool) -> void:
	hit_marker = 1.0
	hit_head = head_shot


func _animate_view(delta: float) -> void:
	var d := weapon_def()
	var target_fov := BASE_FOV
	if zoomed and d.has("zoom_fov"):
		target_fov = float(d["zoom_fov"])
	camera.fov = lerpf(camera.fov, target_fov, min(1.0, delta * 12.0))
	_shake = maxf(0.0, _shake - delta * 3.5)
	camera.rotation.z = sin(Time.get_ticks_msec() * 0.045) * _shake * 0.03
	if hoisted_left > 0.0:
		camera.rotation.z += sin(world.now * 1.7) * 0.06 # swinging on the cord
	if climbing >= 0:
		camera.rotation.z += climb_sway * 0.02 # hand over hand up a ladder
	if world.astra_war and world.astra_war.slide() != Vector3.ZERO and world.astra_war.land.region_at(global_position, 0.0) == world.astra_war.land.capital:
		camera.rotation.z += world.astra_war.slide().dot(global_basis.x) * 0.045 # the heavens lean, and the eye with them
	if d.is_empty():
		return
	# Carried on a deck, only walking it sways the view: the ship's own way is not a stride.
	var horiz := deck_walk if aboard >= 0 or climbing >= 0 else Vector2(velocity.x, velocity.z).length()
	_bob += delta * horiz * 1.7
	_kick = lerpf(_kick, 0.0, min(1.0, delta * 11.0))
	if _swing < 1.0:
		_swing = minf(1.0, _swing + delta / _swing_time)
	_switch_anim = maxf(0.0, _switch_anim - delta)
	_bash_anim = maxf(0.0, _bash_anim - delta * 2.6)
	_land_dip = maxf(0.0, _land_dip - delta * 5.0)
	_sway = _sway.lerp(Vector2.ZERO, min(1.0, delta * 9.0))
	if _cooldown > 0.0:
		_reload = 1.0 - _cooldown / maxf(attack_interval(d), 0.01)
	else:
		_reload = 1.0
	if _smear_left > 0.0:
		_smear_left -= delta
		var fade := clampf(_smear_left / WeaponAnim.SMEAR_TIME, 0.0, 1.0)
		_smear.visible = _smear_left > 0.0
		_smear.position = Vector3(0, -0.12, -0.25)
		_smear.rotation = Vector3(0.5, (0.5 - fade) * WeaponAnim.smear_turn(_swing_keys), _smear_roll)
	pose_weapon(d, _swing)


## Places the held weapon for a moment of its attack. Split out so a test can draw any moment.
func pose_weapon(d: Dictionary, t: float) -> void:
	var pos: Vector3 = d["pos"]
	# Walking, looking around and landing all move the hands a little, and a beat behind the head.
	pos += Vector3(sin(_bob) * 0.008, absf(cos(_bob)) * 0.01 - _land_dip * 0.05, 0.0)
	pos.y -= _switch_anim * 0.6
	pos.x -= clampf(_sway.x * 0.35, -0.05, 0.05)
	pos.y += clampf(_sway.y * 0.35, -0.05, 0.05)
	var rest := WeaponAnim.rest_rotation(str(d.get("swing", "")), float(d.get("tilt", 0.0)))
	var pose := WeaponAnim.sample(_swing_keys, t, float(d.get("arc", 1.0)))
	pos += pose[0]
	var q: Quaternion = rest if pose[1] == null else pose[1]
	if _bash_anim > 0.0:
		var s := sin(_bash_anim * PI)
		pos += Vector3(-0.1 * s, 0.02 * s, -0.3 * s)
		q = q * Quaternion(Vector3(0, 0, 1), s * 0.7) * Quaternion(Vector3(1, 0, 0), -s * 0.35)
	if d["kind"] == WeaponDefs.Kind.RANGED and not d.get("returning", false):
		_pose_shot(d, pos, q)
		return
	if d["kind"] == WeaponDefs.Kind.SPELL:
		var pulse := 0.85 + sin(Time.get_ticks_msec() * 0.006) * 0.12
		var charge := 1.0 - clampf(_reload * 2.5, 0.0, 1.0)
		_vm_orb.scale = Vector3.ONE * (pulse + charge * 0.5)
	if WeaponAnim.both_hands(d):
		_pose_claws(d, pos, q, rest)
		return
	if d.get("returning", false) and _axe_out:
		# The throw leaves the hand at the moment the arm comes through.
		_vm_mesh.visible = t < SWING_HIT + 0.08
	_vm_root.position = pos
	_vm_root.basis = Basis(q).scaled(Vector3.ONE * float(d["scale"]))


## Two hands of mist, one striking at a time. While gathering mist, both come up.
func _pose_claws(d: Dictionary, pos: Vector3, q: Quaternion, rest: Quaternion) -> void:
	var base: Vector3 = d["pos"]
	var scale_basis := Vector3.ONE * float(d["scale"])
	var cast := 0.12 if _cast_kind != "" else 0.0
	var idle := base + Vector3(0, absf(cos(_bob)) * 0.01 + cast, 0)
	if _swing_side or _swing >= 1.0:
		_vm_root.position = pos + Vector3.UP * cast
		_vm_root.basis = Basis(q).scaled(scale_basis)
		_vm_left.position = Vector3(-idle.x, idle.y, idle.z)
		_vm_left.basis = Basis(_mirror(rest)).scaled(scale_basis)
	else:
		_vm_root.position = idle
		_vm_root.basis = Basis(rest).scaled(scale_basis)
		_vm_left.position = Vector3(-pos.x, pos.y + cast, pos.z)
		_vm_left.basis = Basis(_mirror(q)).scaled(scale_basis)


func _mirror(q: Quaternion) -> Quaternion:
	return Quaternion(q.x, -q.y, -q.z, q.w)


## Bows jump forward when they loose and come back as the next arrow is drawn. A crossbow
## kicks up and dips to be spanned. The arrow on the string shows when you can shoot again.
func _pose_shot(d: Dictionary, pos: Vector3, q: Quaternion) -> void:
	var r := clampf(_reload, 0.0, 1.0)
	var loosed := 1.0 - smoothstep(0.0, 0.32, r)
	var drawing := smoothstep(0.3, 0.72, r) * (1.0 - smoothstep(0.8, 1.0, r))
	var aim := Quaternion.IDENTITY
	if d.get("punch", false):
		# Straight out from the shoulder, and back.
		var out := sin(clampf(r * 2.6, 0.0, 1.0) * PI)
		_vm_root.position = pos + Vector3(-0.09 * out, 0.06 * out, -0.24 * out)
		_vm_root.basis = Basis(q * Quaternion(Vector3(0, 0, 1), -0.5 * out) * Quaternion(Vector3(1, 0, 0), 0.12)).scaled(Vector3.ONE * float(d["scale"]))
		_vm_arrow.visible = false
		return
	if d.get("magitech", false):
		var buck := loosed * clampf(_kick, 0.15, 1.8)
		_vm_root.position = pos + Vector3(0, buck * 0.02, buck * 0.05)
		_vm_root.basis = Basis(q * Quaternion(Vector3(0, 1, 0), -0.17) * Quaternion(Vector3(1, 0, 0), buck * 0.24 - 0.03)).scaled(Vector3.ONE * float(d["scale"]))
		_vm_arrow.visible = false
		return
	if d.get("gun", false):
		# A pistol bucks up when it fires, then dips as the next cartridge goes in.
		pos += Vector3(0, loosed * 0.03 - drawing * 0.08, loosed * 0.025)
		aim = Quaternion(Vector3(0, 1, 0), -0.22) * Quaternion(Vector3(1, 0, 0), loosed * 0.45 - drawing * 0.4 - 0.04)
	elif weapon_id() in ["crossbow", "musket"]:
		pos += Vector3(0, loosed * 0.03 - drawing * 0.14, loosed * 0.09 + drawing * 0.06)
		aim = Quaternion(Vector3(1, 0, 0), loosed * 0.32 - drawing * 0.55)
	else:
		pos += Vector3(0, loosed * 0.01, -loosed * 0.07 + drawing * 0.05)
		aim = Quaternion(Vector3(0, 0, 1), -loosed * 0.14) * Quaternion(Vector3(1, 0, 0), loosed * 0.1)
	_vm_root.position = pos
	_vm_root.basis = Basis(q * aim).scaled(Vector3.ONE * float(d["scale"]))
	_vm_arrow.visible = weapon_id() in ["bow", "longbow", "crossbow", WeaponDefs.RECURVE] and r >= 0.55 and arrows > 0
	if _vm_arrow.visible:
		var nock: Vector3 = d.get("nock", Vector3.ZERO)
		var slide := 1.0 - smoothstep(0.55, 0.85, r)
		_vm_arrow.position = (nock + Vector3(0, -slide * 0.14, slide * 0.1)) / float(d["scale"])


func _unhandled_input(event: InputEvent) -> void:
	# Desktop controls, handy for testing without a phone.
	if dead or DisplayServer.is_touchscreen_available():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		apply_look(motion.relative.x * 0.45, motion.relative.y * 0.45)
	elif event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			input_fire = b.pressed
		elif b.button_index == MOUSE_BUTTON_RIGHT and b.pressed:
			toggle_zoom()
	elif event is InputEventKey:
		var key := event as InputEventKey
		if not key.pressed:
			if key.keycode == KEY_T:
				art_release()
			return
		if key.echo:
			return
		match key.keycode:
			KEY_Q when strings: pull("pull_zip")
			KEY_E when strings: pull("pull_troupe")
			KEY_R when strings: pull("pull_tangle")
			KEY_F when strings: pull("pull_swap")
			KEY_G when strings: pull("pull_scene")
			KEY_Q: switch_weapon()
			KEY_E: take_nearby_weapon()
			KEY_F: mount()
			KEY_R: use_burst()
			KEY_T: press_art_button()
			KEY_G: use_path_art()
			KEY_V: use_bayonet()
			KEY_SPACE: input_jump = true


func poll_keyboard() -> void:
	if DisplayServer.is_touchscreen_available():
		return
	var kb := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length(1.0)
	# Only take over while keys are in use, so touch input still works on a laptop.
	if kb != Vector2.ZERO or _keyboard_moving:
		input_move = kb
	_keyboard_moving = kb != Vector2.ZERO


static func musket_bayonet() -> Dictionary:
	var d: Dictionary = WeaponDefs.ALL["spear"].duplicate()
	d["power"] = 0.95
	d["range"] = 3.8
	d["rate"] = 0.65
	return d


func use_bayonet() -> void:
	if weapon_id() != "musket" or dead or _cooldown > 0.0 or _cast_kind != "" or frozen_left > 0.0:
		return
	var d := musket_bayonet()
	invis_left = 0.0
	_cooldown = attack_interval(d)
	_bayonet_pending = true
	attack_count += 1
	_start_swing(d)
	sfx("swing", -4.0)


func _refresh_banner() -> void:
	if _banner != null:
		return
	_banner = MeshInstance3D.new()
	_banner.mesh = WeaponDefs.banner_mesh()
	_banner.layers = 2
	_banner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_banner.position = Vector3(-0.52, -0.68, -0.72)
	_banner.rotation.y = PI - 0.2
	_banner.scale = Vector3.ONE * 0.4
	camera.add_child(_banner)
