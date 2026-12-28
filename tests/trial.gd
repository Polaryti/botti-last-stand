extends Node
## How strong a class and its profession are, measured: one of the game's own bots, playing its class with every
## button it has, goes through a whole night by itself, falls as often as it must and gets up again. Falls
## and kills in the same ten minutes tell professions apart with far fewer nights than the time of a first fall.
##
## godot --headless --fixed-fps 60 --path . res://tests/trial.tscn -- class=ranger spec=0 nights=3 [seed=1] [difficulty=1]
##     [map=village] [company=1] [from=0] [level=1] [secs=600] [items=rain_of_arrows]
## One "TRIAL {json}" line per night. docs/BALANCE_REVIEW.md says how it is read; tools/balance.py runs them all.

var cls := "infantry"
var spec := 0
var nights := 1
var first_seed := 1
var from := 0.0
var level := 1
var secs := 600.0
var map := "village"
var company := 1 # how many the night thinks there are (the phone's own player is out of it)

## Decks to hold a Magitechian to: what somebody who wants to win would pack, and what comes to hand.
const DECKS := {
	"bare": ["mist_cell", "spring_heels", "long_coil", "plating", "afterburner", "recycler", "spare_fuse", "leaden", "short_count", "titan_drill", "kickback", "second_heart", "hop", "sidewinder", "phoenix", "guardian"],
	"strong": ["slug", "overclock", "big_bore", "fan", "fork", "needle", "glass_lens", "compound", "full_heart", "metronome", "corrode", "ember", "pyre", "harvest", "burst_cell", "echo", "stutter", "precision", "blindfold", "cracked_core"],
	"plain": ["ricochet", "long_coil", "rime", "icebreaker", "arc", "venom", "drone", "plating", "second_heart", "spring_heels", "siphon", "ember", "kickback", "overclock", "needle", "mist_cell", "winter", "late_thunder", "saw_halo", "red_thirst"]}

var _m: Main
var _living := 0.0 # the crowd there was, against the crowd there should have been
var _wanted := 0.0
var _dry := 0.0 # seconds without Mist, of a Magitechian's
var _bot: BotPlayer
var _falls := 0
var _down := false
var _hp := 0.0
var _taken := 0.0
var _healed := 0.0
var _first := -1.0
var _minutes: Array = [] # each minute's [falls, damage taken, kills, living at its end]


func _ready() -> void:
	process_physics_priority = 1000 # after everyone has moved and struck, before the match counts who stands
	process_priority = 1000
	Game.difficulty = 1
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"class": cls = kv[1]
			"spec": spec = int(kv[1])
			"nights": nights = int(kv[1])
			"seed": first_seed = int(kv[1])
			"from": from = float(kv[1])
			"level": level = int(kv[1])
			"secs": secs = float(kv[1])
			"map": map = kv[1]
			"company": company = int(kv[1])
			"difficulty": Game.difficulty = int(kv[1])
			"frame", "core", "style": MagitechRig.bot_wants[kv[0]] = kv[1]
			"deck": # (a Magitechian's: strong, or strong-echo-stutter: all of it but those)
				var parts := kv[1].split("-")
				MagitechRig.bot_wants["deck"] = DECKS[parts[0]].filter(func(c: String) -> bool: return not c in parts.slice(1))
			"items":
				for id: String in kv[1].split(",", false):
					Game.owned_items[id] = true
	for one: Dictionary in AbilityData.tree(cls)["specs"]: # (a bot may not choose what has to be earned)
		one.erase("earned")
	Game.quality_auto = false
	Game.quality = 0
	Game.force_weather = 0
	for i in nights:
		await _night(first_seed + i)
	Sfx.stop_all()
	get_tree().quit()


func _night(number: int) -> void:
	seed(number * 7919)
	_falls = 0
	_down = false
	_taken = 0.0
	_healed = 0.0
	_first = -1.0
	_minutes = []
	_living = 0.0
	_wanted = 0.0
	_dry = 0.0
	_m = load("res://scripts/main.gd").new()
	add_child(_m)
	for i in 5:
		await get_tree().process_frame
	Net.host_game()
	Net.set_rules(Net.Rules.COOP)
	Net.set_bots(1)
	for peer: int in Net.roster:
		if Net.is_bot(peer):
			Net.roster[peer]["class"] = cls
	Net.night_map = map
	Net.map_random = false
	Net.start_match()
	for i in 6000:
		if _m._net_go and not Net.bot_players().is_empty():
			break
		await get_tree().process_frame
	seed(number * 104729)
	var w := _m.world
	_bot = Net.bot_players()[0]
	_bot._smart = BotPlayer.SMARTS[2]
	_bot.wants_spec = spec
	w.director.elapsed = from
	w.director.pressure.company = company
	w.player.set_physics_process(false)
	if _m.hud: # (nobody is looking)
		_m.hud.process_mode = Node.PROCESS_MODE_DISABLED
		_m.hud.visible = false
	if level > 1:
		_bot.pawn.level = level
		_bot.pawn.points = level - 1
	_hp = _bot.pawn.hp
	while w.director.elapsed < from + secs and not _m._run_over:
		await get_tree().physics_frame
		if OS.has_environment("SPY") and Engine.get_physics_frames() % 900 == 0:
			var pp := _bot.pawn.global_position
			var ds := []
			for z: Zombie in w.zombies:
				if z.is_alive():
					ds.append([snappedf(z.position.distance_to(pp), 0.1), z.type_id, "RICS"[z.state], w.grid.path(z.position, pp).size(), int(z.sought_left), z.position.round(), z._goal.round(), z._path.size(), snappedf(z.velocity.length(), 0.1) if "velocity" in z else 0])
			ds.sort_custom(func(a, b): return a[0] < b[0])
			var q = w.players.filter(func(o): return not o.dead)
			print("SPY %d at %s true %s free %s hp %d quiet %s near %s" % [w.director.elapsed, pp.snappedf(0.1), q.map(func(o): return o.global_position.snappedf(0.1)), w.grid.is_free(w.grid.to_cell(pp)), _bot.pawn.hp, w.director.pressure.quiet.values(), ds.slice(0, 6)])
		if w.director.elapsed >= from + 60.0 * (_minutes.size() + 1):
			var so := [_falls, int(_taken), _bot.pawn.kills, w.count_living()]
			_minutes.append(so)
	var p := _bot.pawn
	print("TRIAL ", JSON.stringify({"class": p.class_id, "spec": p.spec_id, "seed": number, "map": map, "difficulty": Game.difficulty, "falls": _falls,
		"first_fall": snappedf(_first, 1.0), "kills": p.kills, "level": p.level, "taken": int(_taken), "healed": int(_healed), "end": int(w.director.elapsed), "weapons": p.slots, "minutes": _minutes,
		"full": snappedf(_living / maxf(1.0, _wanted), 0.01), "dry": snappedf(_dry / secs, 0.01), "build": [p.rig.frame, p.rig.core, p.rig.style, p.rig.cards.size()] if p.rig else []}))
	_bot = null
	Net.leave()
	_m.queue_free()
	for i in 5:
		await get_tree().process_frame


func _physics_process(delta: float) -> void:
	_look()
	if _bot and is_instance_valid(_bot) and _bot.pawn and _m.world and Engine.get_physics_frames() % 30 == 0:
		_living += _m.world.count_living()
		_wanted += _m.world.director.target_population()
	if _bot and is_instance_valid(_bot) and _bot.pawn and _bot.pawn.rig and _bot.pawn.mana < 6.0:
		_dry += delta
	if _bot and is_instance_valid(_bot) and _bot.pawn and _m.world:
		# The class with its own weapons: what lies about would hide what it is worth.
		for q: Pickup in _m.world.pickups.duplicate():
			if is_instance_valid(q) and q.kind == Pickup.Kind.WEAPON and not (_bot.pawn.spec_id == "pathfinder" and q.item_id in CartographerKit.FINDS):
				_m.world.remove_pickup(q)


func _process(_delta: float) -> void:
	_look()


func _look() -> void:
	if _bot == null or not is_instance_valid(_bot) or _bot.pawn == null:
		return
	var p := _bot.pawn
	if p.dead and not _down:
		_falls += 1
		if _first < 0.0:
			_first = _m.world.director.elapsed
	_down = p.dead
	if not p.dead:
		if p.hp < _hp:
			_taken += _hp - p.hp
		else:
			_healed += p.hp - _hp
	_hp = p.hp
	# The phone's own player is out of it, so that nothing goes for them, and stands only while the bot is
	# down, so that the match goes on.
	_m.world.player.dead = not p.dead
	_m.world.player.guard_left = 9999.0
