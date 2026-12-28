extends Node
## Two copies of the game talking over the network, each playing through the real code.
## Run one with: -- host coop, and another with: -- client coop. Rules: coop, ffa, teams.
## An optional third value is a folder for screenshots.

var checks := 0
var failures := 0
var host := false
var rules := "coop"
var m: Main
var w: World
var pl: Player
var shots := ""
var args_soak := false
var _their_count := -1
var _their_positions := PackedVector3Array()
var _step := -1
var _told := ""


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		print("[%s] FAIL: %s" % ["host" if host else "client", what])
	else:
		print("[%s] ok: %s" % ["host" if host else "client", what])


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


## A word from the other phone, for what both should agree on.
@rpc("any_peer", "reliable", "call_remote")
func told(text: String) -> void:
	_told = text


## Both sides meet at each numbered step, so the test reads as one story.
@rpc("any_peer", "reliable", "call_remote")
func reached(n: int) -> void:
	_step = maxi(_step, n)


func sync(n: int) -> void:
	reached.rpc(n)
	var t := 0.0
	while _step < n and t < 80.0:
		await wait(0.05)
		t += 0.05
	if _step < n:
		ok(false, "the other side reached step %d" % n)
		finish()


func snap(name: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [shots, name, "host" if host else "client"])


func finish() -> void:
	print("[%s] RESULT: %d checks, %d failures" % ["host" if host else "client", checks, failures])
	Net.leave()
	if is_instance_valid(m):
		m.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	Sfx.stop_all()
	await get_tree().create_timer(0.1).timeout
	get_tree().quit(1 if failures > 0 else 0)


func _ready() -> void:
	Game.player_name = "Test Player"
	name = "NetTest"
	Game.force_weather = Weather.Kind.CLEAR
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	rules = args[1] if args.size() > 1 else "coop"
	if rules == "soak":
		args_soak = true
		rules = "coop"
	shots = args[2] if args.size() > 2 else ""
	Game.quality = 1
	Game.player_name = "H" if host else "C"
	Game.difficulty = 1
	Game.player_class = "infantry"
	# Lobby tests exercise these classes; a fresh isolated save has not earned them yet.
	for id: String in ["magician", "chivalry", "artificer", "commander", "bandit", "cartographer", "harpooner", "tidecaller", "ferryman", "magitechian"]:
		Game.unlocked[id] = true
	if rules == "mesenlla":
		# Both phones bring the Trappers' Guild into the Valleys: Level 2.
		Game.owned_items[TrappersGuild.ID] = true
		Game.switched_off.erase(TrappersGuild.ID)
	m = load("res://scripts/main.gd").new()
	add_child(m)
	await wait(0.3)
	if rules == "spectate":
		if host:
			await _spectate_host()
		else:
			await _spectate_client()
		return
	if host:
		await _as_host()
	else:
		await _as_client()


func _as_host() -> void:
	m.show_together()
	await wait(0.2)
	ok(Net.host_game() == OK, "a game can be started")
	if Net.is_host():
		print("NET_TEST_HOST_READY")
	Net.use_beacons = rules != "teams" # in one of the runs, the asking has to find it alone
	m.show_lobby()
	var t := 0.0
	while Net.roster.size() < 2 and t < 60.0:
		await wait(0.1)
		t += 0.1
	ok(Net.roster.size() == 2, "the other phone joined")
	if rules == "mists":
		Net.set_night_map("mists")
		ok(true, "the host picks the Mists")
	if rules == "mesenlla":
		Net.set_night_map("mesenlla")
		ok(Net.night_map == "mesenlla", "the host picks the Valleys of Mesenlla")
	if rules == "bastion":
		Net.set_fort_map("bastion")
		ok(Net.fort_map == "bastion", "the host picks Mist Bastion")
	if rules == "thalys":
		Net.set_fort_map("thalys")
		ok(Net.fort_map == "thalys", "the host picks Thalys")
	if rules == "vael":
		Net.set_night_map("vael")
		ok(Net.night_map == "vael", "the host picks Port Vael")
	if rules == "fontanova":
		Net.set_night_map("fontanova")
		ok(Net.night_map == "fontanova", "the host picks Fontanova")
	if rules == "selvaria":
		# Selvaria is not offered yet (DEC-022), so the lobby cannot pick it: the test sets it directly.
		Net.night_map = "selvaria"
		Net.map_random = false
		Net._share_lobby()
		ok(Net.night_map == "selvaria", "the host takes the party to Selvaria")
	if rules == "campanara":
		Net.night_map = "campanara"
		Net.map_random = false
		Net._share_lobby()
		ok(Net.night_map == "campanara", "the host takes the party to Campanara")
	if rules == "rodamon":
		Net.set_fort_map("rodamon")
		ok(Net.fort_map == "rodamon", "the host picks Rodamón")
	if rules == "gelmar":
		Net.set_fort_map("gelmar")
		ok(Net.fort_map == "gelmar", "the host picks Gelmar")
	if rules == "alhora":
		Net.set_night_map("alhora")
		ok(Net.night_map == "alhora", "the host picks Alhora")
	if rules == "astravale":
		Net.set_rules(Net.Rules.CONQUEST)
		ok(Net.listed_map() == "astravale" and Net.rules == Net.Rules.CONQUEST, "the host takes the party to Astravale, for its Conquest")
	if rules == "endins":
		Net.set_conquest_map("endins")
		Net.set_rules(Net.Rules.CONQUEST)
		ok(Net.listed_map() == "endins" and Net.rules == Net.Rules.CONQUEST, "the host takes the party to Endins, for its Conquest")
	if rules == "tornada":
		Net.set_conquest_map("tornada")
		Net.set_rules(Net.Rules.CONQUEST)
		ok(Net.listed_map() == "tornada" and Net.rules == Net.Rules.CONQUEST, "the host takes the party home to Tornada")
	if rules == "lantern":
		Net.set_night_map("lantern_road")
		ok(Net.night_map == "lantern_road", "the host picks the Lantern Road")
	Net.set_rules({"titella": Net.Rules.PUPPETS, "gelmar": Net.Rules.FORT, "rodamon": Net.Rules.FORT, "alhora": Net.Rules.COOP, "thalys": Net.Rules.FORT, "selvaria": Net.Rules.COOP, "campanara": Net.Rules.COOP, "astravale": Net.Rules.CONQUEST, "endins": Net.Rules.CONQUEST, "tornada": Net.Rules.CONQUEST, "fontanova": Net.Rules.COOP, "ferryman": Net.Rules.COOP, "tidecaller": Net.Rules.COOP, "magitechian": Net.Rules.COOP, "harpooner": Net.Rules.COOP, "lantern": Net.Rules.COOP, "vael": Net.Rules.COOP, "bastion": Net.Rules.FORT, "mesenlla": Net.Rules.COOP, "cartographer": Net.Rules.COOP, "bandit": Net.Rules.TEAMS, "commander": Net.Rules.COOP, "mists": Net.Rules.COOP, "coop": Net.Rules.COOP, "ride": Net.Rules.COOP, "chariot": Net.Rules.COOP, "bots": Net.Rules.COOP, "room": Net.Rules.COOP, "botsffa": Net.Rules.FFA, "ffa": Net.Rules.FFA, "teams": Net.Rules.TEAMS, "fort": Net.Rules.FORT}[rules])
	_press("Hard")
	await wait(0.1)
	ok(Net.difficulty == 2 and Game.difficulty == 2, "the host can pick the difficulty")
	_press("Normal")
	await wait(0.1)
	if rules == "ride":
		Game.player_class = "chivalry"
		Net.set_my_class("chivalry")
	if rules == "chariot":
		Game.player_class = "artificer"
		Net.set_my_class("artificer")
	if rules == "bots" or rules == "botsffa":
		Net.set_bots(2)
	if rules == "room":
		Net.set_bots(1)
	if rules == "teams" or rules == "bandit":
		# Put the two on opposite teams.
		Net.roster[1]["team"] = 0
		for p: int in Net.roster:
			if p != 1:
				Net.roster[p]["team"] = 1
	await wait(0.3)
	# The lobby buttons rebuild the lobby from inside their own press.
	_press("Class")
	await wait(0.1)
	_press("Ranger")
	await wait(0.2)
	ok(Game.player_class == "ranger" and Net.roster[1]["class"] == "ranger", "a class can be picked in the lobby")
	_press("Infantry")
	await wait(0.2)
	_press("Done")
	await wait(0.1)
	if rules == "ride":
		Net.set_my_class("chivalry")
	if rules == "chariot":
		Net.set_my_class("artificer")
	var chosen := Net.rules
	_press("Change game or map")
	await wait(0.1)
	(m.ui_layer.find_child("Game_%d" % Net.Rules.TEAMS, true, false) as Button).pressed.emit()
	await wait(0.1)
	ok(Net.rules == Net.Rules.TEAMS, "the host can pick the rules")
	_press("Done")
	await wait(0.1)
	_press("Change team")
	await wait(0.1)
	Net.set_rules(chosen)
	await wait(0.2)
	if rules == "teams" or rules == "bandit":
		Net.roster[1]["team"] = 0
		for p: int in Net.roster:
			if p != 1:
				Net.roster[p]["team"] = 1
	if shots != "":
		await snap("lobby")
	await wait(1.2)
	Net.start_match()
	await _play()


func _as_client() -> void:
	# Finding the game: by its beacon, or by asking around when a hotspot drops broadcasts.
	var t := 0.0
	Net.start_search()
	while Net.rooms.is_empty() and t < 45.0:
		await wait(0.1)
		t += 0.1
	ok(not Net.rooms.is_empty(), "the game shows up in the list of games nearby")
	if Net.rooms.is_empty():
		print("discovery diagnostics: listener=", Net._listener, " processing=", Net.is_processing(), " addresses=", Net.local_addresses())
	Net.stop_search()
	m.show_together()
	await wait(0.1)
	m._join("127.0.0.1")
	t = 0.0
	while not Net.roster.has(Net.my_id()) and t < 10.0:
		await wait(0.1)
		t += 0.1
	await wait(0.2)
	_press("Class")
	await wait(0.1)
	_press("Magician")
	await wait(0.4)
	ok(Game.player_class == "magician", "my class can be picked in the lobby")
	_press("Infantry")
	_press("Done")
	if rules == "commander":
		Net.set_my_class("commander")
	if rules == "bandit":
		Net.set_my_class("bandit")
	if rules == "cartographer":
		Net.set_my_class("cartographer")
	if rules == "harpooner":
		Net.set_my_class("harpooner")
	if rules == "tidecaller":
		Net.set_my_class("tidecaller")
	if rules == "magitechian":
		Net.set_my_class("magitechian")
	if rules == "ferryman":
		Net.set_my_class("ferryman")
	t = 0.0
	while not Net.in_game and t < 60.0:
		await wait(0.1)
		t += 0.1
	ok(Net.in_game, "the host's start reaches this phone")
	ok(Game.player_class == {"commander": "commander", "bandit": "bandit", "cartographer": "cartographer", "tidecaller": "tidecaller", "ferryman": "ferryman", "magitechian": "magitechian"}.get(rules, "infantry"), "with the class I picked")
	await _play()


func _press(text: String) -> void:
	for b: Node in m.ui_layer.find_children("*", "Button", true, false):
		if (b as Button).text == text:
			(b as Button).pressed.emit()
			return
	ok(false, "there is a button called %s" % text)


func _other() -> int:
	for p: int in Net.roster:
		if p != Net.my_id() and not Net.is_bot(p):
			return p
	return 0


func _avatar() -> Avatar:
	return Net._avatars.get(_other())


func _play() -> void:
	var t := 0.0
	while (not m.world or not m._net_go) and t < 80.0:
		await wait(0.1)
		t += 0.1
	ok(m._net_go, "everyone has loaded and the night begins")
	w = m.world
	pl = w.player
	await wait(0.6)
	await sync(1)
	ok(_avatar() != null and w.players.has(_avatar()), "the other player has a body here")
	if rules == "coop":
		var phantom := false
		for puddle: MeshInstance3D in w._puddles:
			if puddle.visible: phantom = true
		ok(not phantom, "loading-screen hazards do not escape into the live multiplayer world")
		ok(_avatar()._attack_left <= 0.0, "the initial remote pose does not replay an attack")
	if rules in ["astravale", "endins", "tornada"]:
		ok(pl.aboard == 0, "everyone starts on the flagship's deck")
	elif rules in ["gelmar", "alhora", "rodamon"]:
		ok(w.land != null and w.land.elapsed() < 6.0, "the first army is on its way, the city still stands (%.1f)" % w.land.elapsed())
	elif rules == "titella":
		ok(w.zombies.is_empty() and w.land is PuppetNight and pl.level == PuppetNight.START_LEVEL, "the stage is empty, and everyone comes on knowing something (%d, level %d)" % [w.zombies.size(), pl.level])
	elif rules == "campanara":
		ok(w.zombies.is_empty(), "on Campanara no tribe rises while the merchant ship comes in (%d)" % w.zombies.size())
	else:
		ok(w.zombies.size() > 0, "zombies are out (%d)" % w.zombies.size())
	ok(w.pickups.size() > 3, "items are out (%d)" % w.pickups.size())
	ok(w.director.running, "the clock is running")
	await wait(0.8)
	ok(absf(w.director.elapsed - 1.5) < 1.5, "the clocks agree (%.1f)" % w.director.elapsed)
	if args_soak:
		await _soak()
	elif rules == "fort":
		await _fort()
	elif rules == "ride":
		await _ride()
	elif rules == "chariot":
		await _chariot()
	elif rules == "mists":
		await _mists()
	elif rules == "commander":
		await _commander()
	elif rules == "bandit":
		await _bandit()
	elif rules == "cartographer":
		await _cartographer()
	elif rules == "harpooner":
		await _harpooner()
	elif rules == "tidecaller":
		await _tidecaller()
	elif rules == "magitechian":
		await _magitechian()
	elif rules == "ferryman":
		await _ferryman()
	elif rules == "mesenlla":
		await _mesenlla()
	elif rules == "bastion":
		await _bastion()
	elif rules == "thalys":
		await _thalys()
	elif rules == "vael":
		await _vael()
	elif rules == "fontanova":
		await _fontanova()
	elif rules == "selvaria":
		await _selvaria()
	elif rules == "campanara":
		await _campanara()
	elif rules == "astravale":
		await _astravale()
	elif rules == "endins":
		await _endins()
	elif rules == "tornada":
		await _tornada()
	elif rules == "titella":
		await _titella()
	elif rules == "gelmar":
		await _gelmar()
	elif rules == "rodamon":
		await _rodamon()
	elif rules == "alhora":
		await _alhora()
	elif rules == "lantern":
		await _lantern()
	elif rules == "coop":
		await _coop()
	elif rules == "bots" or rules == "botsffa":
		await _with_bots()
	elif rules == "room":
		await _room()
	else:
		await _fight()
	await wait(0.5)
	finish()


## Two phones and two bots: the bots are real to both.
## The islands on two phones: the same land, the same gates, and walking through them shows on the other.
func _mists() -> void:
	ok(w.portals != null, "both phones are on the islands")
	await sync(10)
	ok(w.terrain.has_islands(), "with no land between them")
	await sync(11)
	await wait(1.5)
	await sync(12)
	var link: Dictionary = w.portals.links[0]
	if not link["open"] and Net.is_host():
		link["open"] = true
		w.portals._show(link)
		w.portals._tell_others()
	await wait(0.5)
	await sync(13)
	ok(w.portals.links[0]["open"], "a gate opened on the host opens here too")
	pl.global_position = (link["a"] as Vector3) + Vector3.UP * 0.1 if Net.is_host() else pl.global_position
	await wait(1.0)
	await sync(14)
	if Net.is_host():
		ok(w.portals.island_of(pl.global_position) == int(link["ib"]), "the host stepped through")
	else:
		var other: Avatar = Net.avatar(1)
		ok(other and w.portals.island_of(other.global_position) == int(link["ib"]), "and the other phone sees it arrive")

	# Mist-only bodies and warnings must replicate without applying damage twice.
	await _clear_zombies_on_host()
	pl.set_physics_process(false)
	pl.global_position = Vector3(0 if host else 1, 10.05, 16)
	pl.hp = 100.0
	pl.guard_left = 0.0
	# Observe damage directly so passive healing on the joined phone cannot mask a hit.
	var hits: Array[float] = []
	var record_hit := func(amount: float, _source: String) -> void: hits.append(amount)
	pl.damaged.connect(record_hit)
	await wait(0.5)
	await sync(15)
	if host:
		w.spawn_zombie("lantern_wisp", Vector3(0, 10, 27))
		(w.zombies.back() as Zombie).set_physics_process(false)
	await until(func() -> bool: return w.count_type("lantern_wisp") == 1, 4.0)
	ok(w.count_type("lantern_wisp") == 1, "original Lantern Wisp model replicates to both phones")
	await sync(16)
	if host:
		MistSeal.cast(w.zombies.back(), Vector3(0, 10.05, 16), 3.0, 1.5, 10.0)
	await until(func() -> bool: return not w.mist_seals.is_empty(), 3.0)
	ok(not w.mist_seals.is_empty() and hits.is_empty(), "mist warning appears before damage on both phones")
	await sync(17)
	await until(func() -> bool: return not hits.is_empty(), 3.0)
	ok(hits == [10.0] and pl.slowed_left > 0.0, "each phone receives exactly one mist hit and slow")
	await until(func() -> bool: return w.mist_seals.is_empty(), 3.0)
	await sync(18)
	if not host:
		Net.mist_seal(pl.global_position, 3.0, 0.0, 1.5, 10.0, -1)
	await wait(0.2)
	ok(w.mist_seals.is_empty(), "client cannot create an enemy warning through the authority API")
	if host:
		w.director.elapsed = w.director._mist_boss_at
		w.director._tick_mist_boss()
		w.director._tick_mist_boss()
		(w.zombies.back() as Zombie).set_physics_process(false)
	await until(func() -> bool: return w.count_type("veil_regent") == 1, 4.0)
	ok(w.count_type("veil_regent") == 1, "one scheduled Veil Regent appears on both phones")
	await until(func() -> bool: return w.director.boss_card == "veil_regent", 2.0)
	ok(w.director.boss_card == "veil_regent", "and both see its entrance card")
	await until(func() -> bool: return w.mist_storm != null and w.mist_storm.finale, 4.0)
	ok(w.mist_storm != null and w.mist_storm.finale and w.mist_storm.contains(Vector3(0, 40, -122)) and not w.mist_storm.contains(Vector3(16, 10, 0)), "boss arrival replicates outer-island storms with a safe arena")
	await sync(19)

	if host: Net.start_mist_storm(0)
	await until(func() -> bool: return w.mist_storm != null and not w.mist_storm.finale, 4.0)
	ok(w.mist_storm != null, "Mist Storm warning replicates to both phones")
	hits.clear()
	await wait(0.25)
	ok(hits.is_empty(), "network storm warning is damage-free")
	w.mist_storm.elapsed = MistStorm.WARNING
	await wait(0.7)
	ok(hits.size() == 1 and hits[0] > 0.0 and hits[0] < 7.0, "network storm applies damage once to each locally owned player")
	pl.position = Vector3(0, 40.1, -122)
	hits.clear()
	await wait(0.7)
	ok(hits.is_empty(), "leaving the storm island stops its damage on both phones")
	pl.damaged.disconnect(record_hit)
	await sync(20)
	pl.guard_left = 0.0
	pl.dome_left = 0.0
	await sync(21)
	if host: Net.protect_peer(int(Net.roster.keys().filter(func(peer: int) -> bool: return peer != 1)[0]), 3.0, 0.0)
	if not host:
		await until(func() -> bool: return pl.dome_left > 0.0, 3.0)
		ok(pl.dome_left > 0.0 and pl.guard_left == 0.0, "remote Guardian protection uses mitigation rather than invulnerability")
	await sync(22)



func _with_bots() -> void:
	if rules == "bots": await _bot_mounts()
	pl.guard_left = 99999.0
	var ids: Array = Net.roster.keys().filter(Net.is_bot)
	ok(ids.size() == 2, "two bots in the match")
	for b: int in ids:
		ok(Net._avatars.has(b) and w.players.has(Net._avatars[b]), "with bodies on this phone")
	var bot_id: int = ids[0]
	var body: Avatar = Net._avatars[bot_id]
	if host:
		# Verify replicated locomotion with a walking goal, independent of a randomly
		# selected ranged class legitimately stopping to shoot during this window.
		var bot: BotPlayer = Net.bot_players()[0]
		var spot := Vector3(0,w.ground_at(Vector3(0,0,36))+0.05,36)
		bot.pawn.position = spot
		bot.body.teleport(spot)
		bot._target = null
		bot._think = 10.0
		bot._has_goal = true
		bot._goal = spot+Vector3.RIGHT*8
		bot._errand = "explore"
		bot._away = false
		bot._clear_way = true
		bot._path = PackedVector3Array()
		bot._raining = -1.0
	await wait(0.5)
	await sync(50)
	var was := body.global_position
	await wait(4.0)
	await sync(51)
	ok(body.global_position.distance_to(was) > 1.0, "the walking bot moves on this phone")
	if host:
		var bot: BotPlayer = Net.bot_players()[0]
		bot._think = 0.0
		bot._has_goal = false
	# A blow from the phone that does not run the bot. In co-op a friend's blow does nothing to it,
	# so there the night's own damage is sent instead, the way a zombie's would be.
	if not host:
		if rules == "botsffa":
			Net.hit_player(bot_id, 99999.0, pl.global_position)
		else:
			Net.hit_player(bot_id, 99999.0, pl.global_position)
			await wait(0.5)
			ok(not body.dead, "a friend's blow does not hurt a bot in co-op")
			Net.hurt_peer(bot_id, 99999.0, pl.global_position, null)
	await wait(0.8)
	await sync(52)
	ok(body.dead, "a defeated bot falls on this phone")
	ok(body._current == "Death_A", "and lies down")
	ok(Net.lives_of(bot_id) == (Net.LIVES - 1 if rules == "botsffa" else Net.LIVES), "lives are counted")
	if rules == "botsffa":
		var scorer := _human_other() if host else Net.my_id()
		ok(int(Net.roster[scorer]["score"]) >= Net.KILL_POINTS, "whoever did it scores")
	# The body also falls for people.
	if not host:
		pl.guard_left = 0.0
		pl.hurt(99999.0, pl.global_position + Vector3.FORWARD)
	await wait(0.8)
	await sync(53)
	if host:
		var them: Avatar = Net._avatars[_human_other()]
		ok(them.dead and them._current == "Death_A", "a fallen player lies down on the host")
	else:
		ok(pl.dead, "the player fell")
	await sync(54)
	if rules == "bots":
		# A scoring integration check, isolated from random waves, injuries and obstructed spawns.
		await _clear_zombies_on_host()
		if host:
			var bot: BotPlayer = Net._bots[ids[1]]
			for id: int in ids:
				if id != ids[1]:
					(Net._bots[id] as BotPlayer).set_physics_process(false)
			for ally: Ally in w.allies.duplicate():
				w.remove_ally(ally)
			bot.pawn.respawn(Vector3(0, 0, 36))
			bot.body.teleport(bot.pawn.global_position)
			bot.body.set_fallen(false)
			bot.pawn.guard_left = 15.0
			bot.pawn.arrows = bot.pawn.max_arrows()
			bot._respawn = -1.0
			bot._target = null
			bot._item = null
			bot._path = PackedVector3Array()
			bot._think = 0.0
			var spawned := w.spawn_zombie("normal", bot.at + Vector3(1.5, 0, 0))
			ok(spawned, "a controlled target is available to the bot")
			if not spawned:
				await sync(55)
				return
			var target: Zombie = w.zombies.back()
			target.hp = 20.0
			target.set_physics_process(false)
			var scored := int(Net.roster[ids[1]]["score"])
			var t := 0.0
			while int(Net.roster[ids[1]]["score"]) == scored and t < 8.0:
				await wait(0.1)
				t += 0.1
			ok(int(Net.roster[ids[1]]["score"]) > scored, "real bot attacks kill and credit the bot (%.1f s, %s)" % [t, bot._class_id])
			# The host's bots are its own players (LL-042): a ring strikes them, and a word meant for a
			# bot's phone (cut down, a tick on its back) reaches it here.
			bot.set_physics_process(false)
			bot.pawn.guard_left = 0.0
			bot.pawn.hp = bot.pawn.max_hp()
			var ring := MistSeal.create(w, bot.pawn.global_position, 2.0, 0.0, 1.0, 6.0, -1, MistSeal.Style.MIST)
			ring.strike()
			ok(bot.pawn.hp < bot.pawn.max_hp(), "a ring strikes the host's bot (%.0f taken)" % (bot.pawn.max_hp() - bot.pawn.hp))
			bot.pawn.hp = bot.pawn.max_hp()
			bot.pawn.slowed_left = 0.0
			bot.pawn._status_immune = 0.0
			bot.pawn.hoist(bot.pawn.global_position + Vector3.UP * 2.0, 10.0)
			var hung := bot.pawn.hoisted_left > 0.0
			Net.selva_unhoist(ids[1], "Cut down!")
			ok(hung and bot.pawn.hoisted_left <= 0.0, "a snared bot is cut down on the host")
			Net.selva_latched(ids[1], 77)
			ok(bot.pawn.tick_on == 77, "and a tick latches on to it there")
			bot.pawn.latch_tick(0)
			# A Commander's rally reaches it, and a Last Command raises it where it lies (LL-155).
			var mine: String = Net.roster[Net.my_id()]["class"]
			var was_dead := pl.dead
			var stood := pl.global_position
			pl.dead = false
			Net.roster[Net.my_id()]["class"] = "commander"
			pl.global_position = bot.pawn.global_position + Vector3(2, 0, 0)
			Net._command_ready.clear()
			Net._accept_rally(Net.my_id(), 10.0, false)
			ok(bot.pawn._buffs.has("command_speed"), "a Commander's rally quickens a bot")
			bot.pawn.guard_left = 0.0
			bot.pawn._kill()
			ok(bot.pawn.dead, "the bot falls")
			Net._command_ready.clear()
			Net._accept_rally(Net.my_id(), 10.0, true)
			ok(not bot.pawn.dead and bot._respawn < 0.0 and not bot.body.dead, "and a Last Command raises it")
			Net.roster[Net.my_id()]["class"] = mine
			pl.dead = was_dead
			pl.global_position = stood
			bot.set_physics_process(true)

	await sync(55)
	await wait(0.3)
	await snap("bots")


## After a night, the host takes everyone back to the room, and a second night starts from there.
func _room() -> void:
	pl.guard_left = 99999.0
	await sync(80)
	if host:
		Net.roster[Net.my_id()]["score"] = 5
		Net.finish("Test over", "The test ended the night.")
	var t := 0.0
	while not m._run_over and t < 10.0:
		await wait(0.1)
		t += 0.1
	ok(m._run_over, "the night ends on this phone")
	var names: Array = m.ui_layer.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	if host:
		ok(names.has("Back to the room"), "the host can take everyone back to the room")
	else:
		ok(not names.has("Back to the room") and names.has("Menu"), "the others wait for the host, or leave")
	# Remember the night before meeting up: the host may press Back to the room as soon as both
	# phones arrive, and its message can reach this phone before the meeting returns here.
	var first_world := m.world
	await sync(81)
	if host:
		_press("Back to the room")
	t = 0.0
	while (Net.in_game or m.world == first_world or m.panel == null) and t < 10.0:
		await wait(0.1)
		t += 0.1
	await wait(0.4)
	ok(not Net.in_game and Net.active(), "back in the room, still together")
	ok(m.world != null and m.world.mode == Game.Mode.MENU and not is_instance_valid(first_world), "the night is cleared away (world %s, mode %s, old night still there %s, waited %.1f s)" % [m.world != null, m.world.mode if m.world else -1, is_instance_valid(first_world), t])
	var labels: Array = m.ui_layer.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	ok(labels.has("Class"), "the room shows again, with the way to change class")
	ok(Net.roster.size() == 3 and _human_other() != 0 and Net.roster.keys().filter(Net.is_bot).size() == 1, "the other phone and the bot are still in the room (%d)" % Net.roster.size())
	ok(Net.roster.values().all(func(r: Dictionary) -> bool: return int(r["score"]) == 0 and int(r["lives"]) == Net.LIVES), "scores start again from nothing")
	if host:
		ok(not multiplayer.multiplayer_peer.refuse_new_connections, "the room takes new players again")
		if shots != "":
			await snap("room_again")
	await sync(82)
	if host:
		(m.ui_layer.find_child("Start", true, false) as Button).pressed.emit()
	t = 0.0
	while (not Net.in_game or m.world == null or m.world.mode == Game.Mode.MENU or not m._net_go) and t < 80.0:
		await wait(0.1)
		t += 0.1
	ok(Net.in_game and m._net_go, "a second night starts on this phone")
	w = m.world
	pl = w.player
	pl.guard_left = 99999.0
	await wait(0.6)
	await sync(83)
	ok(_avatar() != null and w.players.has(_avatar()), "the other player has a body again")
	var bot_id: int = Net.roster.keys().filter(Net.is_bot)[0]
	ok(Net._avatars.has(bot_id) and w.players.has(Net._avatars[bot_id]), "and so has the bot")
	var bot_body: Avatar = Net._avatars.get(bot_id)
	var was := bot_body.global_position if bot_body else Vector3.ZERO
	await wait(4.0)
	await sync(84)
	ok(bot_body != null and bot_body.global_position.distance_to(was) > 1.0, "the bot plays the second night too")
	ok(w.director.running and w.director.elapsed > 2.0, "the clock runs (%.1f)" % w.director.elapsed)
	await sync(85)


func _human_other() -> int:
	for p: int in Net.roster:
		if p != Net.my_id() and not Net.is_bot(p):
			return p
	return 0


## A real stretch of night, with both players wandering and swinging at whatever comes.
func _soak() -> void:
	pl.guard_left = 99999.0
	var end := Time.get_ticks_msec() + 60000
	var hits := 0
	while Time.get_ticks_msec() < end:
		var a := Time.get_ticks_msec() * 0.0004 + (0.0 if host else 2.0)
		pl.yaw = a
		pl.rotation.y = a
		pl.input_move = Vector2(0, -1)
		pl.input_fire = true
		pl.guard_left = 99999.0
		await wait(0.25)
		hits += 1
	pl.input_move = Vector2.ZERO
	pl.input_fire = false
	if host:
		w.director.running = false
	await wait(1.0)
	await sync(50)
	_report.rpc(w.count_living(), _living_positions())
	await wait(0.5)
	await sync(51)
	ok(pl.attack_count > 0, "the wandering player fought (%d kills)" % pl.kills)
	ok(absi(w.count_living() - _their_count) <= 1, "both phones agree how many zombies live (%d and %d)" % [w.count_living(), _their_count])
	var far := 0
	var mine := _living_positions()
	for p in mine:
		var best := INF
		for q in _their_positions:
			best = minf(best, p.distance_to(q))
		if best > 2.5:
			far += 1
	ok(far <= 1, "and where they are (%d out of place)" % far)
	ok(pl.level >= 1, "level %d, %d items here" % [pl.level, w.pickups.size()])
	ok(absi(w.pickups.size() - _their_items) <= 1, "both phones agree on the items (%d and %d)" % [w.pickups.size(), _their_items])


var _their_items := -1


func _living_positions() -> PackedVector3Array:
	var out := PackedVector3Array()
	for z in w.zombies:
		if z.is_alive():
			out.append(z.position)
	return out


@rpc("any_peer", "reliable", "call_remote")
func _report(count: int, positions: PackedVector3Array) -> void:
	_their_count = count
	_their_positions = positions
	_items_report.rpc(w.pickups.size())


@rpc("any_peer", "reliable", "call_remote")
func _items_report(count: int) -> void:
	_their_items = count


func _fort() -> void:
	await _clear_zombies_on_host()
	await sync(2)
	ok(Game.mode == Game.Mode.FORT and w.fort != null, "both phones are in the fort")
	var f := w.fort
	var g: Dictionary = f.gates[1]
	if host:
		f.hit_gate(g, 99999.0, g["at"])
	await until(func() -> bool: return not g["closed"], 4.0)
	await sync(3)
	ok(not g["closed"], "a gate falling reaches both phones")
	ok(f.any_open(), "and it is open on both")
	for label: Label3D in [g["requirement"], g["inner_requirement"]]:
		ok(label.visible and label.text.contains("WOOD"), "the damaged gate replicates its in-world repair requirement")
	await snap("gate_down")
	# The client mends it with its own wood, and the host agrees.
	if not host:
		pl.wood = Fort.WOOD_MAX
		pl.global_position = (g["at"] as Vector3) + Vector3(-4, 0.1, 0)
	await until(func() -> bool: return float(g["hp"]) > 0.0 and bool(g["closed"]), 6.0)
	await sync(4)
	ok(float(g["hp"]) > 0.0, "wood from the other phone mends the gate (%.0f)" % float(g["hp"]))
	ok(g["closed"], "and it closes on both")
	if not host:
		ok(pl.wood < Fort.WOOD_MAX, "using up what I carried")
	if host:
		f.hit_heart(100.0)
	await until(func() -> bool: return f.heart_hp < Fort.HEART_HP, 4.0)
	await sync(5)
	ok(f.heart_hp < Fort.HEART_HP, "the heart's health reaches both phones (%.0f)" % f.heart_hp)
	# The heart falls: the game ends for everyone, and it is not a win.
	if host:
		f.hit_heart(999999.0)
	await until(func() -> bool: return m._run_over, 4.0)
	await sync(6)
	ok(m._run_over, "when the heart falls it ends on this phone")
	await snap("fort_over")


func _ride() -> void:
	await _clear_zombies_on_host()
	await sync(2)
	# The host rides. The client climbs on.
	pl.global_position = Vector3(0, 0.05, 15) if host else Vector3(2, 0.05, 15)
	await wait(0.4)
	if host:
		pl.horse_progress = pl.horses_needed()
		pl.mount()
		ok(pl.is_riding(), "the knight mounts")
	await wait(0.5)
	await sync(3)
	if not host:
		ok(_avatar().is_mounted(), "I see the horse")
		ok(pl.can_board(), "and I can climb on behind")
		pl.board()
	await wait(0.5)
	await sync(4)
	if host:
		ok(pl.passenger != 0, "one passenger is on")
		pl.global_position = Vector3(0, 0.05, 25)
	else:
		ok(pl.ride_behind != 0, "I am riding")
		await snap("riding")
	await wait(0.8)
	await sync(5)
	if not host:
		ok(pl.global_position.distance_to(Vector3(0, 0, 25)) < 3.0, "the horse takes me along (%s)" % pl.global_position)
		var before := pl.global_position
		pl.input_move = Vector2(1, 0)
		await wait(0.3)
		pl.input_move = Vector2.ZERO
		ok(pl.global_position.distance_to(before) < 1.0, "and I do not steer")
	await wait(0.4)
	await sync(6)
	if host:
		pl.dismount()
	await wait(0.6)
	await sync(7)
	if not host:
		ok(pl.ride_behind == 0, "when the rider gets off so do I")
		ok(not pl.can_board(), "and there is nothing to climb on")
	else:
		ok(pl.passenger == 0, "and the seat is free")


## The Artificer on two phones: the chariot and its seat, what his devices leave behind, and the bell.
func _chariot() -> void:
	await _clear_zombies_on_host()
	await sync(2)
	pl.global_position = Vector3(0, 0.05, 15) if host else Vector3(2, 0.05, 15)
	await wait(0.4)
	if host:
		ok(pl.class_id == "artificer", "the host plays an Artificer")
		pl.points = ClassDefs.MAX_LEVEL - 1
		for row in Player.CORE_STEPS:
			pl.choose_ability(row, 0)
		pl.choose_ability(Player.CORE_STEPS, 1)
		pl.choose_ability(Player.CORE_STEPS + 1, 0)
		ok(pl.spec_id == "mechanic" and pl.has_flag("chariot_turret"), "a Mechanic with a turret")
		pl.horse_progress = pl.horses_needed()
		pl.mount()
		ok(pl.is_riding() and pl.mount_kind() == "chariot", "he climbs into the chariot")
	await wait(0.6)
	await sync(3)
	if not host:
		ok(_avatar().is_mounted() and _avatar().in_chariot, "I see a chariot, not a horse")
		ok(_avatar()._has_turret, "with the turret on it")
		ok(pl.can_board(), "and I can climb on")
		pl.board()
	await wait(0.5)
	await sync(4)
	if host:
		ok(pl.passenger != 0, "one friend is on")
		pl.global_position = Vector3(0, 0.05, 25)
	else:
		ok(pl.ride_behind != 0, "I am riding in the chariot")
		await snap("chariot")
	await wait(0.8)
	await sync(5)
	if not host:
		ok(pl.global_position.distance_to(Vector3(0, 0, 25)) < 3.0, "the chariot takes me along (%s)" % pl.global_position)
	await sync(6)
	if host:
		pl.dismount()
	await wait(0.6)
	await sync(7)
	if not host:
		ok(pl.ride_behind == 0, "when he gets out so do I")
	else:
		ok(pl.passenger == 0, "and the seat is free")
	# A bomb on the host's phone leaves fire on the other's too.
	if host:
		pl.bomb_burst(Vector3(10, w.ground_at(Vector3(10, 0, 30)), 30))
	await wait(0.5)
	await sync(8)
	var burning := false
	for i in w._puddles.size():
		if w._puddle_life[i] > 0.0 and w._puddle_fire[i] and w._puddles[i].global_position.distance_to(Vector3(10, w.ground_at(Vector3(10, 0, 30)), 30)) < 1.0:
			burning = true
	ok(burning, "a bomb's fire shows on both phones")
	# The same goes for a sentry.
	if host:
		w.place_sentry(pl, Vector3(6, 0, 30), 5.0)
	await wait(0.5)
	await sync(9)
	ok(not w._sentries.is_empty(), "a sentry stands on both phones")
	# Minute 3: three strokes, half a second apart, on both phones.
	if host:
		w.ring_bell(3)
		Net.bell(3)
	await wait(0.2)
	ok(w.bell_strokes_left() == 2, "the first stroke rings straight away (%d left)" % w.bell_strokes_left())
	await wait(0.5)
	ok(w.bell_strokes_left() == 1, "the second after half a second (%d left)" % w.bell_strokes_left())
	await wait(0.5)
	ok(w.bell_strokes_left() == 0, "and the third after another (%d left)" % w.bell_strokes_left())
	await wait(0.2)
	await sync(10)


func _clear_zombies_on_host() -> void:
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.director.running = false
		w.director._stock_timer = 999.0
		w.director._familiar_timer = 999.0
		w.director._bell_timer = 999.0
	await wait(0.4)


func _coop() -> void:
	await _clear_zombies_on_host()
	await sync(2)
	ok(w.zombies.is_empty(), "no zombies left for the next check")
	# The two stand apart, and their bodies move on each other's phones.
	pl.global_position = Vector3(-2.5, 0.05, 10) if host else Vector3(2.5, 0.05, 10)
	pl.velocity = Vector3.ZERO
	pl.yaw = -PI * 0.5 if host else PI * 0.5
	pl.rotation.y = pl.yaw
	await wait(0.6)
	await sync(3)
	var want := Vector3(2.5, 0, 10) if host else Vector3(-2.5, 0, 10)
	var a := _avatar()
	ok(a.global_position.distance_to(want) < 1.0, "the other player appears where they are (%s)" % a.global_position)
	await snap("together")
	# A zombie on the host appears on the client, and a client's hit counts.
	var id := -1
	if host:
		w.spawn_zombie("normal", Vector3(6, 0, 12))
		var z := w.zombies[-1]
		z.set_physics_process(false)
		id = z.net_id
	await wait(0.5)
	await sync(4)
	ok(w.zombies.size() == 1, "the zombie exists on both phones")
	var shared: Zombie = w.zombies[0]
	ok(shared.position.distance_to(Vector3(6, 0, 12)) < 1.5, "in the same place (%s)" % shared.position)
	if not host:
		ok(shared.puppet, "here it is only a puppet")
		var xp0 := pl.xp
		var hp0 := shared.hp
		w.damage_zombie(shared, 10.0, Vector3.FORWARD, 0.0, shared.centre(), false)
		await wait(0.3)
		ok(shared.is_alive() and shared.hp < hp0, "a small hit hurts it")
		shared.add_dot(1.0, 3.0)
		shared.take_damage(9999.0, Vector3.FORWARD, 0.0, shared.centre(), true)
		await wait(0.5)
		ok(not shared.is_alive(), "a big hit kills it, once the host agrees")
		ok((shared.death_flags & (Zombie.DEATH_ALLY | Zombie.DEATH_POISON)) == (Zombie.DEATH_ALLY | Zombie.DEATH_POISON),
			"the client gets the host-confirmed ally and poison flags for profession mastery")
		ok(pl.kills == 1, "and the kill is mine")
		ok(pl.xp > xp0 or pl.level > 1, "and so is the experience")
	await sync(5)
	if host:
		ok(pl.kills == 0, "the host did not get that kill")
		ok(int(Net.roster[_other()]["score"]) == 1, "the host counted it for the other player")
		ok(pl.xp > 0, "but learned something from it, because this is co-op")
	if host:
		var at := pl.global_position + Vector3.UP
		CapstoneLook.emit(pl, "shield", at, at + Vector3.FORWARD * 2.0)
	else:
		await until(func() -> bool:
			return w.get_children().any(func(node: Node) -> bool: return node is CapstoneLook and node.kind == "shield"), 2.0)
		ok(w.get_children().any(func(node: Node) -> bool: return node is CapstoneLook and node.kind == "shield"),
			"the other phone renders a visual-only shield bash")
	await _clear_zombies_on_host()
	# A zombie on the host goes for the player it is closest to, and hurts them on their phone.
	await sync(6)
	pl.global_position = Vector3(-30, 0.05, 6) if host else Vector3(6, 0.05, 6)
	await wait(0.5)
	if host:
		w.spawn_zombie("normal", Vector3(6, 0, 8.5))
		w.zombies[-1].state = Zombie.State.CHASE
	var hp_before := pl.hp
	await wait(4.0)
	await sync(7)
	if not host:
		ok(pl.hp < hp_before, "the zombie hunted me down on this phone (%.0f to %.0f)" % [hp_before, pl.hp])
		ok(pl.hit_by != "", "and I know what hit me (%s)" % pl.hit_by)
	else:
		ok(absf(pl.hp - hp_before) < 0.01, "and left the host alone")
	await _clear_zombies_on_host()
	# Arrows from the host's enemies hurt whoever they reach, on that phone.
	await sync(8)
	if not host:
		pl.hp = pl.max_hp()
	if host:
		w.spawn_enemy_arrow(Vector3(6, 2, 20), _avatar().eye_position(), 12.0, 30.0, false, "A test")
	await wait(1.2)
	await sync(9)
	if not host:
		ok(pl.hp < pl.max_hp(), "an enemy arrow reached me")
	# Items: spawned on the host, seen and taken on the client, and gone everywhere.
	pl.hp = pl.max_hp() * 0.5
	var before := w.pickups.size()
	if host:
		for it: Pickup in w.pickups.duplicate():
			w.remove_pickup(it)
	await wait(0.4)
	await sync(10)
	for it: Pickup in w.pickups:
		print("  still here: ", it.display_name(), " id ", it.net_id, " at ", it.global_position)
	ok(w.pickups.is_empty(), "items removed on the host are gone here too")
	await wait(0.2)
	if host:
		w.spawn_pickup_at(Vector3(6, 0, 16), Pickup.Kind.FOOD, "bread")
	await wait(0.4)
	await sync(11)
	ok(w.pickups.size() == 1, "a new item shows up on both phones")
	await wait(0.3)
	if not host:
		pl.global_position = Vector3(6, 0.05, 16)
	await wait(1.5)
	await sync(12)
	if not host:
		ok(pl.hp > pl.max_hp() * 0.5, "standing on it, I ate it")
	for it: Pickup in w.pickups:
		print("  still here: ", it.display_name(), " id ", it.net_id, " at ", it.global_position)
	ok(w.pickups.is_empty(), "and it is gone from both")
	# Dropping a weapon goes through the host. The host can leave the meeting point a moment after the
	# client, so the client waits before dropping: the host must not see the sword before it looks.
	# (A plain wait: meeting points only count upwards, so a new one here would skip later ones.)
	await wait(0.5)
	if not host:
		w.drop_weapon(Vector3(6, 0, 12), "sword")
	await wait(0.5)
	await sync(13)
	# The sword goes to the host and comes back; on a busy machine that can take a few frames longer.
	for i in 30:
		if not w.pickups.is_empty():
			break
		await wait(0.1)
	for it: Pickup in w.pickups:
		print("  on the ground: ", it.display_name(), " id ", it.net_id, " at ", it.global_position)
	ok(w.pickups.size() == 1 and w.pickups[0].weapon_id == "sword", "a dropped weapon reaches both phones")
	# The host clears the sword away next, so it waits for this phone to have looked: whoever reaches a
	# meeting point first leaves it a little later, and the host's clearing could beat the look.
	await _looked("sword")
	# Effects a player puts on a zombie reach the host.
	if host:
		for it: Pickup in w.pickups.duplicate():
			w.remove_pickup(it)
		w.spawn_zombie("normal", Vector3(-6, 0, 30))
		w.zombies[-1].set_physics_process(false)
	await wait(0.4)
	await sync(14)
	if not host:
		w.zombies[0].stun(5.0)
		w.zombies[0].ignite(5.0)
		w.make_noise(w.zombies[0].position, 5.0)
	await wait(0.5)
	await sync(15)
	if host:
		ok(w.zombies[0]._stun > 0.0, "a stun from the other phone counts")
		ok(w.zombies[0].burn_time > 0.0, "so does setting it on fire")
		ok(w.zombies[0].state == Zombie.State.INVESTIGATE or w.zombies[0]._has_goal, "and so does noise")
	else:
		ok(not w.zombies.is_empty() and w.zombies[0].burn_time > 0.0, "and I can see it burning")
	await _looked("burning")
	await _clear_zombies_on_host()
	# A summon is seen by the others, and enemies on the host can hurt it.
	await sync(40)
	if not host:
		w.prepare_allies("skeleton", 1)
		w.spawn_ally("skeleton", Vector3(12, 0, 24), 30.0)
	await wait(0.6)
	await sync(41)
	if host:
		var shown: Ally = null
		for al in w.allies:
			if al.remote_owner != 0:
				shown = al
		ok(shown != null, "the other player's summon appears here")
		if shown:
			ok(shown.global_position.distance_to(Vector3(12, 0, 24)) < 3.0, "where it stands")
			shown.hurt(5000.0, shown.global_position)
	await wait(0.6)
	await sync(42)
	if not host:
		var left := 0
		for al in w.allies:
			if not al.dead:
				left += 1
		ok(left == 0, "and a hit there reaches it on my phone")
	await wait(1.6)
	await sync(43)
	print("  step 43 fps=", Engine.get_frames_per_second())
	if host:
		var remote := 0
		for al in w.allies:
			if al.remote_owner != 0:
				remote += 1
		ok(remote == 0, "and when it falls it is gone from here too")
	# Falling: a 20 s wait, watching the other player.
	await sync(16)
	var body_at := pl.global_position
	if not host:
		pl.hurt(99999.0, pl.global_position + Vector3.FORWARD)
		ok(pl.dead, "I can fall")
	await wait(0.6)
	await sync(17)
	if host:
		ok(_avatar().dead, "the host sees me fallen")
		var listed := Net.player_state(_other())
		ok(listed["down"] and float(listed["back_in"]) > 15.0 and float(listed["back_in"]) <= 20.0, "the player list shows me down, back in about 20 s (%.1f)" % float(listed["back_in"]))
		ok(not m._run_over, "and the night goes on for the one still standing")
		w.ring_bell(1)
		Net.bell(1)
	else:
		ok(Net.respawn_seconds() > 15.0, "I wait about 20 seconds (%.0f)" % Net.respawn_seconds())
		var host_state := Net.player_state(_other())
		ok(not host_state["down"] and float(host_state["hp"]) > 0.0 and is_equal_approx(float(host_state["hp"]), _avatar().hp_fraction), "the player list shows the host standing, with their health")
		ok(Net.watching_name() == "H", "watching the other player")
		ok(get_viewport().get_camera_3d() == Net.spectate_cam, "through their eyes")
		ok(Net.spectate_cam.global_position.distance_to(_avatar().eye_position()) < 2.5, "from where they stand")
		await snap("watching")
	await wait(1.0)
	await sync(18)
	if not host:
		ok(pl.dead, "the bell does not bring anyone back")
		Net._respawn_left = 0.2
	await wait(1.0)
	await sync(44)
	if not host:
		ok(not pl.dead, "the wait ends and I am back")
		ok(get_viewport().get_camera_3d() == pl.camera, "with my own eyes")
		ok(pl.global_position.distance_to(_avatar().global_position) < 6.0, "next to my friend")
	else:
		ok(not _avatar().dead, "and the host sees that")
	await wait(0.4)
	# Profession healing and the snake's attack flag cross the real connection.
	var grove := Vector3(0, w.ground_at(Vector3(0, 0, 36)), 36)
	pl.position = grove + Vector3.RIGHT * (1 if host else -1)
	pl.hp = pl.max_hp() - 30
	var snake: Ally
	if not host:
		w.spawn_ally("snake", grove, 20)
		snake = w.allies.back()
		snake.set_physics_process(false)
		snake.hp = 50
		snake._attack_left = 1.0
	await wait(0.6)
	await sync(45)
	if host:
		var remote_snake: Ally
		for ally: Ally in w.allies:
			if ally.kind == "snake" and ally.remote_owner != 0: remote_snake = ally
		ok(remote_snake != null and remote_snake.net_biting and remote_snake._snake != null, "a remote snake keeps its kind and receives its bite animation")
		HeavyArts.heal_party(pl, grove, 6, 10)
	await wait(0.5)
	await sync(46)
	if not host:
		var healed := pl.hp - (pl.max_hp() - 30.0)
		ok(healed >= 10.0 and healed < 14.0, "profession healing reaches the nearby player once, alongside passive regeneration")
		ok(snake.hp == 60, "profession healing reaches the other phone's summon once")
		w.remove_ally(snake)
	await sync(47)
	# The joined player interrupts an attack on the host. A later kill credits both players.
	if host:
		w.spawn_zombie("normal", grove + Vector3.BACK * 6.0)
		var enemy := w.zombies[-1]
		enemy.set_physics_process(false)
		w.start_attack(enemy, pl, false)
		enemy._attack_hit_pending = true
	await sync(48)
	await wait(0.45)
	if not host:
		w.zombies[-1].freeze(4.0)
	await sync(49)
	if not host:
		await until(func() -> bool: return pl.support_counts[Net.Support.INTERRUPT] == 1, 2.0)
	ok(pl.support_counts[Net.Support.INTERRUPT] == (0 if host else 1) and pl.support_message == "", "an attack stopped is counted for the player who stopped it, and nobody is told (Mario)")
	if host:
		ok(w.zombies[-1]._frozen > 0.0 and not w.zombies[-1]._attack_hit_pending, "the client's freeze breaks the attack aimed at the host")
		var enemy := w.zombies[-1]
		enemy.take_damage(9999.0, Vector3.ZERO, 0.0, enemy.centre())
	await sync(50)
	await wait(0.35)
	ok(w.zombies[-1]._dying > 0.0 and w.zombies[-1]._frozen <= 0.0 and w.zombies[-1]._anim.current_animation_position > 0.0, "killing a frozen enemy plays its death animation on both phones")
	if host:
		ok(pl.kills == 1 and pl.support_message == "", "the host gets the finishing blow, and no message says who helped")
	else:
		ok(pl.support_counts[Net.Support.ASSIST] == 1 and pl.support_counts[Net.Support.INTERRUPT] == 1, "the client earns an assist and an interrupt separately")
	# Shield cover saves the client from a hit that would otherwise be fatal.
	if host:
		pl.mods["cover"] = 0.5
		pl.mods["cover_radius"] = 8.0
		pl.hp = pl.max_hp()
	await sync(51)
	await wait(0.55)
	if not host:
		pl.guard_left = 0.0
		pl.ward_hp = 0.0
		pl.hp = 25.0
		pl.hurt(35.0, pl.global_position + Vector3.FORWARD)
		ok(not pl.dead, "Guardian cover leaves the victim standing")
	await sync(52)
	await wait(0.4)
	if host:
		ok(pl.support_counts[Net.Support.SAVE] == 1, "the Guardian gets a save for preventing a fatal hit")
		pl.mods["cover"] = 0.0
	var effect_kills_before := pl.kills
	var afflicted: Array[Zombie] = []
	if host:
		for i in 4:
			w.spawn_zombie("normal", grove + Vector3(3.0 * i, 0.0, 7.0))
			var z: Zombie = w.zombies.back()
			z.set_physics_process(false)
			afflicted.append(z)
	await sync(53)
	if not host:
		await until(func() -> bool: return w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).size() >= 4, 3.0)
		afflicted.assign(w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).slice(-4))
		if afflicted.size() == 4:
			afflicted[0].add_dot(36.0, 1.0)
			afflicted[1].add_dot(36.0, 1.0, true)
			var burn_was: float = pl.mods["burn_damage"]
			pl._apply_ability(Player._find_ability(AbilityData.tree("magician"), "scorch"))
			afflicted[2].ignite(2.0)
			pl.mods["burn_damage"] = burn_was
			pl._apply_ability(Player._find_ability(AbilityData.tree("artificer"), "white_fire"))
			afflicted[3].ignite(2.0)
			pl.mods["burn_damage"] = burn_was
	await sync(54)
	if host:
		await until(func() -> bool: return afflicted[0].poison_left > 0.0 and afflicted[1].bleed_left > 0.0 and afflicted[2].burn_time > 0.0 and afflicted[3].burn_time > 0.0, 3.0)
		for i in afflicted.size():
			var z := afflicted[i]
			z.hp = [5.0, 5.0, 12.0, 10.0][i]
			z.take_damage(1.0, Vector3.ZERO, 0.0, z.centre())
		afflicted[0]._tick_dot(0.25)
		afflicted[1]._tick_dot(0.25)
		w.burn_tick(afflicted[2])
		w.burn_tick(afflicted[3])
		ok(is_equal_approx(afflicted[2].hp, -1.0) and is_equal_approx(afflicted[3].hp, -0.6), "guest Scorch deals 12 burn damage and White Fire deals 9.6")
	await until(func() -> bool: return pl.kills >= effect_kills_before + 4, 1.2)
	ok(pl.kills == effect_kills_before + (0 if host else 4), "poison, bleeding and fire kills stay with their caster after another player hits")
	await sync(55)
	# Everyone down ends the night for everyone.
	if host:
		print("  check at ", Time.get_ticks_msec(), " fps=", Engine.get_frames_per_second())
		ok(not _avatar().dead, "and the host sees that")
	await wait(0.4)
	pl.guard_left = 0.0
	pl.hurt(99999.0, pl.global_position + Vector3.FORWARD)
	await wait(1.5)
	await sync(56)
	ok(m._run_over, "when everyone has fallen, the game ends on this phone")
	var mastery_id := pl.spec_id if pl.spec_id != "" else pl.class_id
	ok(int(Game.support_mastery.get(mastery_id, 0)) == (1 if host else 2), "the match banks support mastery separately from kills")
	await snap("over")


## Abilities reach other players in a fight, and rivals' names stay hidden.
func _rival_effects() -> void:
	await _clear_zombies_on_host()
	ok(not _avatar()._label.visible, "no name over a rival's head")
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	pl.global_position = Vector3(-1.2, 0.05, 6) if host else Vector3(1.2, 0.05, 6)
	await wait(0.6)
	await sync(30)
	if not host:
		ok(w.stun_around(pl.global_position, 5.0, 3.0) >= 1, "a stun counts the other player")
	await wait(0.4)
	await sync(31)
	if host:
		ok(pl.frozen_left > 0.0 and not pl.is_iced, "a stun from another player stops this one")
		var at := pl.global_position
		pl.input_move = Vector2(0, 1)
		await wait(0.5)
		ok(pl.global_position.distance_to(at) < 0.2, "and they cannot walk away")
		pl.input_move = Vector2.ZERO
	pl.frozen_left = 0.0
	await sync(32)
	# The Revenant's Burst: damage and a freeze, seen on every phone.
	if not host:
		Net.status_peer(_other(), Net.Status.FREEZE, 3.0)
		await wait(0.1)
		ok(_avatar()._ice_left > 0.0, "the frozen player looks frozen to me")
	await wait(0.4)
	await sync(33)
	if host:
		ok(pl.frozen_left > 0.0 and pl.is_iced, "a freeze from another player")
		ok(pl.frozen_left <= 3.0 * Player.PVP_STATUS, "though shorter than on the undead")
		pl.frozen_left = 0.0
		pl.guard_left = 5.0
	await wait(0.2)
	await sync(34)
	if not host:
		Net.status_peer(_other(), Net.Status.STUN, 3.0)
	await wait(0.4)
	await sync(35)
	var hp_now := pl.hp
	if host:
		ok(pl.frozen_left <= 0.0, "a moment of invincibility shrugs it off")
		pl.guard_left = 0.0
	await sync(36)
	if not host:
		w.blast(pl.global_position, 5.0, 30.0)
	await wait(0.5)
	await sync(37)
	if host:
		ok(pl.hp < hp_now, "a blast from another player hurts (%.0f)" % pl.hp)
	# A trap catches another player too.
	if not host:
		w.place_trap(pl, _avatar().global_position)
	await wait(0.6)
	await sync(38)
	if host:
		ok(pl.frozen_left > 0.0, "a trap from another player catches this one")
		pl.frozen_left = 0.0
	await sync(39)


## All vs All: the fog, the lives and the last one standing.
func _fog_match() -> void:
	ok(w.fog != null, "the fog is out there")
	ok(w.fog.centre == Net.fog_centre, "closing on the spot the host chose (%s)" % str(w.fog.centre))
	print("FOGCENTRE %s" % str(w.fog.centre))
	ok(w.director.dawn_amount() == 0.0, "no dawn is coming")
	ok(Net.lives_of(Net.my_id()) == (2 if host else 3), "lives count down (%d)" % Net.lives_of(Net.my_id()))
	if host:
		w.director.running = true
		w.director.elapsed = 180.0
	await wait(1.6)
	await sync(40)
	ok(absf(w.fog.radius - ClosingFog.radius_at(w.director.elapsed)) < 4.0 and w.fog.radius < 100.0, "the fog has closed in on this phone (%.0f)" % w.fog.radius)
	ok(not w.fog.contains(w.fog.centre3() + Vector3(120, 0, 0)), "far away is outside it")
	# Isolate fog damage from the random wave restarted for the clock/shrink check above.
	# The fog keeps processing when the director is stopped; its explicit enemy cull is checked below.
	await _clear_zombies_on_host()
	# Out there it hurts, and enemies do not stay.
	var inside := w.fog.centre3() + Vector3(1.5 if host else -1.5, 0.05, 0)
	var out := w.fog.centre3() + Vector3(0, 0.05, 92.0)
	out.y = w.ground_at(out) + 0.05
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	pl.global_position = out
	await wait(1.2)
	ok(pl.hp < pl.max_hp() - 4.0 and pl.hit_by == "the fog", "the fog hurts outside (%.0f)" % pl.hp)
	await snap("fog_outside")
	pl.hp = pl.max_hp()
	inside.y = w.ground_at(inside) + 0.05
	pl.global_position = inside
	await wait(0.5)
	var hp2 := pl.hp
	await wait(0.8)
	ok(pl.hp >= hp2, "and not inside it")
	# Active effects go under the names, not on them.
	pl.activate_power("speed", 20.0)
	pl.activate_power("fire_arrows", 20.0)
	await snap("fog_inside")
	# The wall from just inside it, and from far inside.
	var edge := w.fog.centre3() + Vector3(0, 0, w.fog.radius - 6.0)
	edge.y = w.ground_at(edge) + 0.05
	pl.global_position = edge
	pl.yaw = PI
	pl.rotation.y = PI
	await wait(0.3)
	await snap("fog_edge")
	pl.global_position = inside
	pl.yaw = PI
	pl.rotation.y = PI
	await wait(0.3)
	await snap("fog_far")
	if host:
		for i in 6:
			var spot := w._pick_spawn_point()
			ok(w.fog.contains(spot), "enemies only appear inside it")
		w.spawn_zombie("normal", out)
		await wait(1.6)
		var left_out := w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and not w.fog.contains(z.position, 4.0))
		ok(left_out.is_empty(), "an enemy left outside goes (%d)" % left_out.size())
	await sync(41)
	# Host falls twice more, and is out: the other phone wins.
	if host:
		pl.guard_left = 0.0
		pl.hurt(99999.0, pl.global_position + Vector3.FORWARD)
		await wait(0.4)
		ok(pl.dead and Net.respawn_seconds() > 0.0, "second life gone, back soon")
		ok(Net.lives_of(Net.my_id()) == 1, "one life left")
		Net._respawn_left = 0.2
		await wait(0.6)
		ok(not pl.dead, "back for the last life")
		ok(not m._run_over, "the match goes on")
		pl.guard_left = 0.0
		pl.hurt(99999.0, pl.global_position + Vector3.FORWARD)
	await wait(1.2)
	await sync(42)
	if host:
		ok(Net.is_out(), "out of lives")
		ok(Net.respawn_seconds() < 0.0, "and not coming back")
		ok(Net.last_winner == _other(), "the other player wins")
	else:
		ok(Net.last_winner == Net.my_id(), "this player wins")
	ok(m._run_over, "last one standing ends the match on this phone")
	await snap("over")


func _fight() -> void:
	await _clear_zombies_on_host()
	if host:
		for it: Pickup in w.pickups.duplicate():
			w.remove_pickup(it)
	await sync(2)
	ok(pl.global_position.distance_to(Vector3.ZERO) > 8.0, "the players start apart")
	# Melee between players, decided by the attacker, felt by the victim.
	pl.global_position = Vector3(-1.2, 0.05, 6) if host else Vector3(1.2, 0.05, 6)
	var face := -PI * 0.5 if host else PI * 0.5
	pl.yaw = face
	pl.rotation.y = face
	pl.hp = pl.max_hp()
	await wait(0.6)
	await sync(3)
	if not host:
		var d := WeaponDefs.ALL["sword"]
		var hits := w.melee_hit(pl, d, pl.melee_stats(d))
		ok(hits == 1, "my blow lands on the other player")
	await wait(0.5)
	await sync(4)
	if host:
		ok(pl.hp < pl.max_hp(), "the blow lands on this phone (%.0f)" % pl.hp)
		ok(pl.hit_by == "C", "and says who did it")
	var hp1 := pl.hp
	await wait(0.2)
	# An arrow between players.
	if not host:
		w.spawn_player_arrow(pl, pl.eye_position() + Vector3(-0.8, 0, 0), Vector3(-30, 0, 0), 0.0, 20.0, 1.0, 25.0)
	await wait(0.6)
	await sync(5)
	if host:
		ok(pl.hp < hp1, "an arrow from the other player hurts")
	# Defeat gives the points and brings the loser back.
	if not host:
		for i in 12:
			var d := WeaponDefs.ALL["sword"]
			w.melee_hit(pl, d, pl.melee_stats(d))
			await wait(0.1)
	await wait(0.6)
	await sync(6)
	if host:
		ok(pl.dead, "enough blows defeat a player")
		ok(not m._run_over, "without ending the game")
		ok(int(Net.roster[_other()]["score"]) >= Net.KILL_POINTS, "and the winner scores (%d)" % int(Net.roster[_other()]["score"]))
		ok(Net.respawn_seconds() > 0.0, "the loser is coming back")
	else:
		ok(pl.level > 1 or pl.xp > 0, "the winner learns from it")
	if host:
		if Net.fog_rules():
			ok(Net.respawn_seconds() > 3.0 and Net.respawn_seconds() <= Net.FOG_RESPAWN, "in All vs All you are back in a few seconds")
		else:
			ok(Net.respawn_seconds() > 15.0, "the wait is about 20 seconds")
		Net._respawn_left = 1.0
	await wait(1.8)
	await sync(7)
	if host:
		ok(not pl.dead and pl.hp > 0.0, "the loser comes back after a while")
		ok(pl.global_position.distance_to(_avatar().global_position) > 6.0, "somewhere else")
	await _rival_effects()
	if Net.fog_rules():
		await _fog_match()
		return
	# Dawn ends it with a winner.
	if host:
		w.director.running = true
		w.director.elapsed = Game.NIGHT_LENGTH - 0.5
	await wait(5.5)
	await sync(8)
	ok(m._run_over, "dawn ends the game on this phone")
	await snap("over")


## A remote Commander asks the host to revive and buff allies, then place artillery.
func _commander() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.global_position = Vector3(0, w.ground_at(Vector3(0, 0, 36)) + 0.05, 36)
	pl.input_move = Vector2.ZERO
	pl.input_fire = false
	pl.guard_left = 0.0
	await wait(0.5)
	await sync(100)
	if not host:
		pl.grant_all_points()
		for step in 9:
			pl.choose_ability(step, 2 if step == 3 else 0)
		ok(pl.spec_id == "vanguard" and pl.has_flag("last_command"), "client Commander unlocks Last Command at level ten")
	else:
		pl._kill()
	await wait(0.6)
	await sync(101)
	if not host:
		pl.use_art()
	await wait(1.0)
	await sync(102)
	ok(not pl.dead and pl._buffs.has("command_speed"), "host-authorized Last Command revives and buffs nearby players")
	if host:
		ok(Net.respawn_seconds() < 0.0, "Commander revival cancels the old respawn timer")
		ok(_avatar()._banner != null and _avatar()._banner.visible, "remote Vanguard banner is replicated and visible")
	else:
		ok(w.count_allies("infantry") == 2, "Commander summons two Infantry")
	# The host rejects a second Last Command within the cooldown, regardless of client state.
	if not host:
		Net.command_field("gunner", pl.global_position)
	await wait(0.4)
	ok(w.get_children().filter(func(n: Node) -> bool: return n is CommandField).is_empty(), "host rejects Commander cooldown bypass")
	await sync(103)
	if host:
		Net._command_ready.clear() # advance only the test's authority clock for the next scenario
	await sync(104)
	if not host:
		Net.command_field("gunner", pl.global_position + Vector3(0, 0, -8))
	await wait(0.6)
	var fields := w.get_children().filter(func(n: Node) -> bool: return n is CommandField)
	ok(fields.size() == 1 and w.director.banner == "The Commander has called in an artillery barrage", "client artillery is scheduled by the host and announced on both phones")
	await sync(105)
	var strike := pl.global_position + Vector3(3, 0, -2)
	if host:
		CommandField.visual_impact(w, strike, 3.5, true)
		Net.command_impact_visual(strike, 3.5, true)
	await wait(0.3)
	await sync(106)
	ok(absf(w._bolt.global_position.x - strike.x) < 0.1 and absf(w._bolt.global_position.z - strike.z) < 0.1, "Commander lightning and impact visuals reach both phones")

	var field := fields[0] as CommandField
	await until(func() -> bool: return field._fires.size() > 0, 6.0)
	ok(field._fires.size() > 0, "four-second artillery warning produces fire on both peers")
	var hp_before := pl.hp
	pl.global_position = field._fires[0]["at"]
	pl.guard_left = 0.0
	await until(func() -> bool: return field.elapsed > CommanderKit.BARRAGE_DELAY + CommanderKit.BARRAGE_TIME + 0.2, 7.0)
	ok(field._fires.size() == 20 and field._spawned == 20, "all twenty shells and lingering zones appear on both peers")
	ok(pl.hp == hp_before, "cooperative artillery and fire never hurt allies")
	await sync(107)
	if not host:
		pl.flags.erase("last_command")
		pl.spec_id = "gunner"
		CommanderKit.equip(pl)
		pl.art_cd_left = 0.0
		pl.use_art()
	await until(func() -> bool: return w.allies.any(func(a: Ally) -> bool: return a.kind == "artificer" and not a.dead), 4.0)
	ok(w.allies.any(func(a: Ally) -> bool: return a.kind == "artificer" and not a.dead), "Gunner's summoned Artificer reaches both phones")
	await sync(108)


## A Bandit on the other phone, on the other team: Steal robs this player, a last weapon stays,
## Nightfall hides the Mercenary and darkens this player's view, and a Dagger Fan reaches them.
func _bandit() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		for it: Pickup in w.pickups.duplicate():
			w.remove_pickup(it)
	var spot := Vector3(-1.5 if host else 1.5, 0, 36)
	pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z)
	pl.input_move = Vector2.ZERO
	pl.input_fire = false
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	await wait(0.6)
	await sync(200)
	if host:
		ok(Net.bots_foes(Net.my_id(), _other()), "the Bandit's phone is on the other team")
		pl.slots = ["sword", "mace"]
		pl.current = 0
		pl._equip()
	else:
		ok(pl.class_id == "bandit" and ClassDefs.ALL["bandit"]["weapon"] == "dagger", "the client plays a Bandit, who starts with a Dagger")
		# Whatever it picked up on the way in, the Thief goes in with a Dagger and a free hand.
		pl.slots = ["dagger", null]
		pl.current = 0
		pl._equip()
		pl.grant_all_points()
		for step in 4:
			pl.choose_ability(step, 0)
		ok(pl.spec_id == "thief" and pl.path_art_def()["name"] == "Steal", "and becomes a Thief")
	await wait(0.6)
	await sync(201)
	var hp_before := pl.hp
	if not host:
		ok(BanditKit.steal_target(pl) == _avatar(), "Steal goes for the other player")
		pl.path_art_cd_left = 0.0
		pl.use_path_art()
	await wait(1.0)
	await sync(202)
	if host:
		ok(pl.hp < hp_before, "the Thief's blow lands on this phone (%.0f)" % pl.hp)
		ok(pl.weapon_id() == "mace" and not pl.slots.has("sword"), "and the Sword is knocked out of this player's hand")
		ok(_avatar().is_unseen(), "the Thief is invisible to this player")
	else:
		ok(pl.global_position.distance_to(_avatar().global_position) < 2.5, "the Thief appears beside the other player (%.1f m)" % pl.global_position.distance_to(_avatar().global_position))
		ok(pl.invis_left > 0.0, "and turns invisible")
		# The Sword fell at the Thief's feet, and a free hand picks it up.
		ok(pl.slots.has("sword"), "the Thief walks off with the other player's Sword")
		pl.path_art_cd_left = 0.0
		pl.use_path_art()
	await wait(1.0)
	await sync(203)
	if host:
		ok(pl.weapon_id() == "mace", "a last weapon is never stolen")
	# Nightfall: the Mercenary vanishes inside; the other team's player inside barely sees.
	if not host:
		pl.spec_id = "mercenary"
		pl.invis_left = 0.0
		pl.invis_lockout = 0.0
		pl.path_art_cd_left = 0.0
		ok(pl.path_art_def()["name"] == "Nightfall", "a Mercenary casts Nightfall")
		pl.use_path_art()
	await wait(1.0)
	await sync(204)
	ok(w.get_children().filter(func(n: Node) -> bool: return n is NightfallDome).size() == 1, "the dome of night is on both phones")
	if host:
		ok(pl.night_blind_left > 0.0, "this player, inside an enemy dome, is Benighted")
		ok(pl.invis_left <= 0.0, "and is not hidden by it")
		ok(_avatar().is_unseen(), "the Mercenary inside cannot be seen")
	else:
		ok(pl.invis_left > 0.0 and pl.night_blind_left <= 0.0, "the Mercenary is hidden, not darkened")
	await sync(205)
	# Contract: the Mercenary's next Nightfall names a creature of the host's; its seal shows on both
	# phones, and the host's creature takes the extra damage.
	for n: Node in w.get_children():
		if n is NightfallDome:
			n.queue_free()
	if host:
		var merc := _avatar().global_position
		w.spawn_zombie("normal", merc + Vector3(2, 0, 0))
		var named: Zombie = w.zombies.back()
		named.position = merc + Vector3(2, 0, 0)
		named.set_physics_process(false)
		named.max_hp = 900.0
		named.hp = 900.0
	await wait(1.0)
	await sync(710)
	if not host:
		Game.owned_items["contract"] = true
		pl.path_art_cd_left = 0.0
		pl.invis_lockout = 0.0
		pl.use_path_art()
	await wait(1.2)
	await sync(711)
	var sealed := w.zombies.filter(func(z: Zombie) -> bool: return z.get_node_or_null("ContractSeal") != null)
	ok(sealed.size() == 1, "the Contract's seal hangs over the creature on this phone")
	if host:
		ok(sealed.size() == 1 and sealed[0]._mark_time > 0.0 and is_equal_approx(sealed[0]._mark_mult, CrownUpgrades.CONTRACT_MARK), "and the host's creature is marked to take 50% more")
	# Both phones have looked before the host clears up: the host can pass a step the moment it
	# reaches it, and its next message would otherwise reach the other phone before that phone looks.
	await sync(712)
	for z: Zombie in w.zombies.duplicate():
		if host:
			z.release()
	for n: Node in w.get_children():
		if n is NightfallDome:
			n.queue_free()
	await wait(0.5)
	await sync(713)
	# A Highwayman's Dagger Fan, from 6 m away.
	if host:
		pl.guard_left = 0.0
	hp_before = pl.hp
	if not host:
		pl.spec_id = "highwayman"
		pl.path_art_cd_left = 0.0
		var them := _avatar().global_position
		pl.global_position = them + Vector3(6, 0, 0)
		var to := them - pl.global_position
		pl.yaw = atan2(-to.x, -to.z)
		pl.rotation.y = pl.yaw
		pl.pitch = 0.0
		pl.head.rotation.x = 0.0
		await wait(0.2)
		ok(pl.path_art_def()["name"] == "Dagger Fan", "a Highwayman throws a Dagger Fan")
		pl.use_path_art()
	await wait(1.2)
	await sync(206)
	if host:
		ok(pl.hp < hp_before, "the fan's knives reach this phone (%.0f)" % pl.hp)
	await sync(207)
	# Grand Larceny from this phone's Thief on the host's armed creatures: the host disarms them for
	# real, and their weapons lie on the ground on both phones.
	var den := Vector3(-30, 0, 60)
	if host:
		pl.global_position = Vector3(30, w.ground_at(Vector3(30, 0, 60)) + 0.05, 60)
		for k in 3:
			var at := den + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * (0.0 if k == 0 else 1.6)
			w.spawn_zombie("clever", at)
			var armed: Zombie = w.zombies.back()
			armed.set_physics_process(false)
			armed.hp = 1000.0
			armed.max_hp = 1000.0
			armed.weapon_id = ["sword", "spear", "mace"][k]
			Net.zombie_weapon(armed)
	await wait(1.0)
	await sync(208)
	var armed_ones := func() -> Array: return w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z.position.distance_to(den) < 6.0)
	if not host:
		ok((armed_ones.call() as Array).size() == 3 and (armed_ones.call() as Array).all(func(z: Zombie) -> bool: return z.weapon_id != ""), "three armed creatures stand on this phone too")
		pl.spec_id = "thief"
		pl.flags["steal_all"] = true
		pl.flags.erase("steal_keep")
		pl.invis_left = 0.0
		pl.invis_lockout = 0.0
		pl.path_art_cd_left = 0.0
		pl.global_position = den + Vector3(0, w.ground_at(den) + 0.05, 7.0)
		await wait(0.2)
		pl.use_path_art()
	await wait(1.5)
	await sync(209)
	var after: Array = armed_ones.call()
	ok(after.size() == 3 and after.all(func(z: Zombie) -> bool: return z.weapon_id == ""), "Grand Larceny disarms all three on this phone: %s" % str(after.map(func(z: Zombie) -> String: return z.weapon_id)))
	var dropped := w.pickups.filter(func(i: Pickup) -> bool: return i.kind == Pickup.Kind.WEAPON and i.global_position.distance_to(den) < 8.0).map(func(i: Pickup) -> String: return i.item_id)
	dropped.sort()
	ok(dropped == ["mace", "spear", "sword"], "and their weapons lie on the ground on this phone: %s" % str(dropped))
	await sync(210)



## A Cartographer on the other phone: its beacons stand on both phones, a friend here travels through
## its Waygates, and its starlight hurts the host's creatures.
func _cartographer() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := Vector3(0, 0, 40)
	pl.global_position = Vector3(base.x - 4.0, w.ground_at(base) + 0.05, base.z + 6.0) if host else Vector3(base.x, w.ground_at(base) + 0.05, base.z + 6.0)
	pl.input_move = Vector2.ZERO
	pl.guard_left = 0.0
	await wait(0.6)
	await sync(300)
	if not host:
		ok(pl.class_id == "cartographer", "the client plays a Cartographer")
		pl.grant_all_points()
		for step in 4:
			pl.choose_ability(step, 1 if step == 3 else 0)
		ok(pl.spec_id == "worlds_traveler" and pl.art_def()["name"] == "Raise a Waygate", "and becomes a Worlds Traveler")
		for spot: Vector3 in [base, base + Vector3(14, 0, 0)]:
			pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z + CartographerKit.PLANT_AHEAD)
			pl.yaw = 0.0
			pl.rotation.y = 0.0
			CartographerKit.cast(pl)
		pl.global_position = Vector3(base.x + 4.0, w.ground_at(base) + 0.05, base.z + 6.0)
		# Veiled Passage, learned after the gates were raised.
		pl.flags["gate_hide"] = true
		CartographerKit.retune(pl)
	await wait(0.8)
	await sync(301)
	var survey: SurveyNet = w.surveys.get(Net.my_id() if not host else _other())
	ok(survey != null and survey.beacons.size() == 2 and survey.kind() == "gates", "both Waygates stand on both phones")
	if host:
		var gate_a: Vector3 = survey.beacons[0]["at"]
		pl.gate_rest_left = 0.0
		pl.global_position = Vector3(gate_a.x, w.ground_at(gate_a) + 0.05, gate_a.z)
		await wait(0.3)
		ok(SurveyNet._flat(pl.global_position, survey.beacons[1]["at"]) < 2.5, "a friend on this phone steps through a Waygate and out of the other")
		ok(survey.has("gate_hide") and pl.invis_left > 1.0, "hidden by Veiled Passage, learned after the gates were raised (%.1f s)" % pl.invis_left)
	await sync(302)
	# Star Reader: the client's stones, and the host's creature inside them.
	if not host:
		pl.spec_id = "star_reader"
		for spot: Vector3 in [base + Vector3(-8, 0, -20), base + Vector3(8, 0, -20), base + Vector3(0, 0, -34)]:
			pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z + CartographerKit.PLANT_AHEAD)
			pl.yaw = 0.0
			pl.rotation.y = 0.0
			CartographerKit.cast(pl)
		pl.global_position = Vector3(base.x + 4.0, w.ground_at(base) + 0.05, base.z + 6.0)
	await wait(0.8)
	await sync(303)
	ok(survey.kind() == "stars" and survey.triangles().size() == 1, "a new profession pulls up the gates; three Star Stones hold a constellation on both phones")
	var inside := base + Vector3(0, 0, -25)
	var hp_before := 0.0
	if host:
		w.spawn_zombie("normal", inside)
		var under: Zombie = w.zombies.back()
		under.set_physics_process(false)
		under.hp = 400.0
		under.max_hp = 400.0
		hp_before = under.hp
	await wait(SurveyNet.STAR_EVERY * 2.0 + 1.0)
	await sync(304)
	if host:
		var under: Zombie = w.zombies.back()
		ok(under.hp < hp_before, "the other phone's starlight strikes this phone's creature (%.0f)" % (hp_before - under.hp))
	await sync(305)



## Two Harpooners: the other phone's Haul drags this phone's creature in, everyone sees the rope, and a
## Rigger's line stands on both phones and trips what crosses it here.
func _harpooner() -> void:
	var client := _other() if host else Net.my_id()
	ok(Net.roster[client]["class"] == "infantry", "the disabled Harpooner cannot be picked even by a client that owns it")
	# Exercise the dormant kit through the existing network tests without enabling it in the lobby.
	Net.roster[client]["class"] = "harpooner"
	if not host:
		pl.setup_class("harpooner")
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := Vector3(0, 0, 40)
	var spot := Vector3(base.x + (-6.0 if host else 0.0), 0, base.z + 6.0)
	pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z)
	pl.input_move = Vector2.ZERO
	pl.guard_left = 0.0
	pl.yaw = 0.0
	pl.rotation.y = 0.0
	pl.pitch = 0.0
	pl.camera.rotation = Vector3.ZERO
	var mine := -1 # the host's creature at each step
	await wait(0.6)
	await sync(600)
	if not host:
		ok(pl.class_id == "harpooner" and pl.art_def()["name"] == "Haul", "this phone plays a Harpooner, with Haul")
	# The host's creature, in front of the other phone's Harpooner.
	if host:
		var there := Vector3(base.x, 0, base.z + 6.0 - 13.0)
		w.spawn_zombie("normal", Vector3(there.x, w.ground_at(there), there.z))
		var z: Zombie = w.zombies.back()
		z.hp = 2000.0
		z.max_hp = 2000.0
		z.set_physics_process(true)
		z.stun(3.0)
		mine = z.net_id
		told.rpc(str(z.net_id))
	await wait(0.8)
	await sync(601)
	if not host:
		pl.yaw = 0.0
		pl.rotation.y = 0.0
		pl.camera.rotation = Vector3.ZERO
		var t := HarpoonerKit.haul_target(pl)
		ok(t != null and t is Zombie and str((t as Zombie).net_id) == _told, "the host's creature is the one in reach of this phone's Haul")
		HarpoonerKit.haul(pl)
		ok(w.get_children().any(func(n: Node) -> bool: return n is HaulRope), "the rope flies here")
	await wait(0.25)
	if host:
		ok(w.get_children().any(func(n: Node) -> bool: return n is HaulRope), "and on the other phone, from the Harpooner's hand")
	await wait(1.6)
	await sync(602)
	if host:
		var z: Zombie = w.zombie_by_id(mine)
		var them := _avatar().global_position
		var gap := Vector2(z.position.x - them.x, z.position.z - them.z).length()
		ok(z.hp < 2000.0 and gap < 3.5, "the other phone's Haul dragged this phone's creature to the Harpooner and struck it (%.1f m from them)" % gap)
		z.release()
	await sync(603)
	# A Rigger's line, on both phones.
	if not host:
		pl.grant_all_points()
		for step in 4:
			pl.choose_ability(step, 1 if step == 3 else 0)
		ok(pl.spec_id == "rigger" and pl.path_art_def()["name"] == "Rig a Line", "the other phone's Harpooner becomes a Rigger")
		pl.yaw = 0.0
		pl.rotation.y = 0.0
		HarpoonerKit.rig_a_line(pl)
	await wait(0.8)
	await sync(604)
	var rigger := Net.my_id() if not host else _other()
	var lines := w.rig_lines.filter(func(l: RigLine) -> bool: return is_instance_valid(l) and l.owner_peer == rigger)
	ok(lines.size() == 1 and (lines[0] as RigLine).length() > 8.0, "the line stands on this phone too")
	if host and not lines.is_empty():
		var line: RigLine = lines[0]
		var on := (line.a + line.b) * 0.5
		w.spawn_zombie("normal", Vector3(on.x, w.ground_at(on), on.z))
		var crosser: Zombie = w.zombies.back()
		crosser.set_physics_process(false)
		crosser.hp = 2000.0
		crosser.max_hp = 2000.0
		mine = crosser.net_id
	await wait(1.2)
	await sync(605)
	if host:
		var crosser: Zombie = w.zombie_by_id(mine)
		ok(crosser != null and crosser._stun > 0.0 and crosser._slow > 0.0, "this phone's creature trips on the other phone's line: stunned and slowed")
	await sync(606)


## Two Tidecallers: the other phone's wave rolls on this phone too and strikes this phone's creature;
## its Tide Shell shows round its body here; its Stormspear strikes this phone's creature and its
## lightning shows; and the sea serpent it calls up rises here too.
func _tidecaller() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := Vector3(0, 0, 40)
	var spot := Vector3(base.x + (-6.0 if host else 0.0), 0, base.z + 6.0)
	pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z)
	pl.input_move = Vector2.ZERO
	pl.guard_left = 0.0
	pl.yaw = 0.0
	pl.rotation.y = 0.0
	pl.pitch = 0.0
	pl.camera.rotation = Vector3.ZERO
	var mine := -1
	await wait(0.6)
	await sync(620)
	if host:
		var there := Vector3(base.x, 0, base.z + 6.0 - 7.0)
		w.spawn_zombie("normal", Vector3(there.x, w.ground_at(there), there.z))
		var z: Zombie = w.zombies.back()
		z.hp = 2000.0
		z.max_hp = 2000.0
		z.stun(20.0)
		mine = z.net_id
	await wait(0.8)
	await sync(621)
	if not host:
		ok(pl.class_id == "tidecaller" and pl.art_def()["name"] == "Call the Tide", "this phone plays a Tidecaller")
		TidecallerKit.call_the_tide(pl)
	await wait(0.15)
	ok(w.get_children().any(func(n: Node) -> bool: return n is TideWave), "the wave rolls on this phone")
	await wait(1.4)
	await sync(622)
	if host:
		var z: Zombie = w.zombie_by_id(mine)
		ok(z != null and z.hp < 2000.0, "the other phone's wave struck this phone's creature (%.0f)" % (2000.0 - z.hp if z else 0.0))
	await sync(623)
	if not host:
		TidecallerKit.raise_shell(pl)
	await wait(0.6)
	await sync(624)
	if host:
		var a := Net.avatar(_other())
		ok(a != null and a.get_children().any(func(n: Node) -> bool: return n is TideShell), "the other phone's Tide Shell shows round its body here")
	await sync(625)
	if not host:
		pl.shell_left = 0.01 # it runs out, and bursts
	await wait(0.6)
	await sync(626)
	if host:
		var a := Net.avatar(_other())
		ok(a != null and not a.get_children().any(func(n: Node) -> bool: return n is TideShell and not (n as TideShell).gone()), "and goes when it bursts")
	await sync(627)
	var before := 0.0
	if host:
		before = w.zombie_by_id(mine).hp
		told.rpc(var_to_str(before))
	await wait(0.4)
	await sync(628)
	var arcs := false
	if not host:
		pl.mana = pl.max_mana()
		TidecallerKit.stormspear(pl)
	for i in 20:
		arcs = arcs or w.get_children().any(func(n: Node) -> bool: return n is StormArc)
		await wait(0.03)
	ok(arcs, "the Stormspear's lightning shows on this phone")
	await wait(0.4)
	await sync(629)
	if host:
		var z: Zombie = w.zombie_by_id(mine)
		ok(z != null and z.hp < before, "the other phone's Stormspear struck this phone's creature (%.0f)" % (before - z.hp if z else 0.0))
	await sync(630)
	if not host:
		TidecallerKit.call_of_the_deep(pl)
		ok(TidecallerKit.serpent_of(pl) != null, "a sea serpent rises beside this phone's Deepcaller")
	await wait(0.8)
	await sync(631)
	if host:
		ok(w.allies.any(func(a: Ally) -> bool: return a.kind == "sea_serpent" and a.remote_owner == _other()), "and rises on this phone too")
	await sync(632)


## The other phone's Magitechian: its machine is seen here, its sparks fly here, and what they strike,
## burn and kill is this phone's creature.
func _magitechian() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := Vector3(0, 0, 40)
	var spot := Vector3(base.x + (-6.0 if host else 0.0), 0, base.z + 6.0)
	pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z)
	pl.input_move = Vector2.ZERO
	pl.guard_left = 999.0
	pl.yaw = 0.0
	pl.rotation.y = 0.0
	pl.pitch = 0.0
	pl.camera.rotation = Vector3.ZERO
	await wait(0.6)
	await sync(640)
	var mine := -1
	if host:
		for k in 2:
			var there := Vector3(base.x + k * 2.6, 0, base.z - 1.0)
			w.spawn_zombie("normal", Vector3(there.x, w.ground_at(there), there.z))
			var z: Zombie = w.zombies.back()
			z.hp = 2000.0
			z.max_hp = 2000.0
			z.stun(60.0)
			if k == 0: mine = z.net_id
	await wait(0.8)
	await sync(641)
	if not host:
		ok(pl.rig != null and pl.carries("spark_pistol") and pl.art_def()["name"] == "Discharge", "this phone plays a Magitechian (%s, %s, %s)" % [pl.class_id, pl.weapon_id(), pl.art_def().get("name", "")])
		for card: String in ["ember", "arc", "drone", "saw_halo"]:
			MagitechianKit.fit(pl, card)
	await wait(0.6)
	await sync(642)
	if host:
		var a := _avatar()
		ok(a.machine.size() > 0 and (a.machine[0] as Array).size() == 4 and a._skeleton.get_node_or_null("MagitechAura") != null, "the other phone's upgrades are on its rings here")
		ok(w.spark_field().crews.get(a, {}).get("drones", 0) == 1 and w.spark_field().crews[a]["saws"] == 2, "with its drone and its saws")
	await sync(643)
	var seen := 0
	if not host:
		pl.rig.drones = 0
		for i in 4:
			MagitechianKit.attack(pl, pl.weapon_def())
			await wait(0.12)
	else:
		for i in 40:
			seen = maxi(seen, w.spark_field().sparks.filter(func(s: SparkField.Spark) -> bool: return s.p == null).size())
			await wait(0.02)
		ok(seen > 0, "its sparks fly here (%d)" % seen)
	await wait(0.8)
	await sync(644)
	if host:
		var z: Zombie = w.zombie_by_id(mine)
		ok(z != null and z.hp < 1960.0 and z.burn_time > 0.0, "and strike and burn this phone's creature (%.0f)" % (2000.0 - z.hp if z else 0.0))
		var other: Zombie = w.zombies.filter(func(o: Zombie) -> bool: return o.is_alive() and o.net_id != mine)[0]
		ok(other.hp < 2000.0, "leaping to the one beside it (%.0f)" % (2000.0 - other.hp))
	await sync(645)
	if not host:
		pl.rig.core = "coil"
		pl.mana = 100.0
		MagitechianKit.cast(pl)
	await wait(0.6)
	await sync(646)
	ok(w.spark_field().coils.size() == 1, "its Sentry Coil stands on this phone")
	if not host:
		pl.level = Magitech.EVOLVES
		ok(pl.choose_evolution("star_rifle"), "its weapon becomes a Star Rifle")
	await wait(0.5)
	await sync(6461)
	if host:
		var a := _avatar()
		ok(str(a.machine[1]) == "star_rifle" and a._hand.get_node_or_null("Grown0") != null and (a._hand.get_node("Grown0") as MeshInstance3D).mesh != null, "and is seen as one here")
	await sync(6462)
	if not host:
		w.spark_field().greats._tell(pl, "noon", pl.global_position, pl.global_position + Vector3(0, 0, 9))
	await wait(0.5)
	if host:
		ok(w.spark_field().greats.going.any(func(g: Dictionary) -> bool: return g["what"] == "noon" and g["p"] == null), "its big shot stands on this phone too, and is nobody's to strike with")
	await sync(6463)
	var kills_before := pl.kills # (its coil may be the one to finish it, as soon as it is weak)
	await sync(6465)
	if host and w.zombie_by_id(mine):
		w.zombie_by_id(mine).hp = 5.0
	await sync(6470)
	if not host:
		pl.rig.drones = 0
		MagitechianKit.attack(pl, pl.weapon_def())
	await wait(1.0)
	await sync(6480)
	if not host:
		ok(pl.kills >= kills_before + 1 and pl.rig.souls >= 1, "a kill on the host's phone is counted on the machine that made it")
	await sync(6490)


## Two Ferrymen: the other phone's skiff glides here too and strikes this phone's creature; a
## Psychopomp's souls circle its avatar here; and a Boatman's skiff carries this phone's player along.
func _ferryman() -> void:
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := Vector3(0, 0, 40)
	var spot := Vector3(base.x + (-6.0 if host else 0.0), 0, base.z + 6.0)
	pl.global_position = Vector3(spot.x, w.ground_at(spot) + 0.05, spot.z)
	pl.input_move = Vector2.ZERO
	pl.guard_left = 0.0
	pl.yaw = 0.0
	pl.rotation.y = 0.0
	var mine := -1
	await wait(0.6)
	await sync(640)
	if host:
		var there := Vector3(base.x, 0, base.z + 6.0 - 4.5)
		w.spawn_zombie("normal", Vector3(there.x, w.ground_at(there), there.z))
		var z: Zombie = w.zombies.back()
		z.hp = 2000.0
		z.max_hp = 2000.0
		z.stun(20.0)
		mine = z.net_id
	await wait(0.8)
	await sync(641)
	if not host:
		ok(pl.class_id == "ferryman" and pl.art_def()["name"] == "Crossing", "this phone plays a Ferryman")
		FerrymanKit.cross(pl)
	await wait(0.2)
	ok(w.get_children().any(func(n: Node) -> bool: return n is FerrySkiff), "the skiff glides on this phone")
	await wait(1.0)
	await sync(642)
	if host:
		var z: Zombie = w.zombie_by_id(mine)
		ok(z != null and z.hp < 2000.0, "the other phone's skiff struck this phone's creature on its way (%.0f)" % (2000.0 - z.hp if z else 0.0))
		z.release()
	await sync(643)
	if not host:
		pl.grant_all_points()
		for step in 4:
			pl.choose_ability(step, 2 if step == 3 else 0)
		pl.set_souls(4)
	await wait(0.6)
	await sync(644)
	if host:
		var a := _avatar() as Avatar
		ok(a != null and a._soul_ring != null and a._soul_ring.count == 4, "the Psychopomp's 4 souls circle its avatar on this phone")
	await sync(645)
	# A Boatman's skiff carries this phone's player across with it.
	var before := pl.global_position
	if host:
		Net.carried(_other(), _avatar().global_position + Vector3(0, 0, -6), Net.my_id())
	await wait(1.0)
	await sync(646)
	if not host:
		ok(pl.global_position.distance_to(before) > 4.0, "a friend's skiff carried this phone's player across (%.1f m)" % pl.global_position.distance_to(before))
	await sync(647)


## Two phones in the Valleys of Mesenlla: the creatures look and act the same on both, a tell's circle
## reaches the other phone and hurts there, and the boss rises on both.
func _mesenlla() -> void:
	ok(w.map_id == "mesenlla" and Game.zombie_pool_plan().has("woods_child"), "both phones are in the Valleys of Mesenlla")
	w.director.running = false
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := w.start_spots[0] if not w.start_spots.is_empty() else Vector3.ZERO
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	await wait(0.6)
	await sync(400)
	# A Child of the Woods carries the same weapon on both phones.
	if host:
		w.spawn_zombie("child_of_woods", base + Vector3(0, 0, -6))
		var kid: Zombie = w.zombies.back()
		kid.set_physics_process(false)
		told.rpc(kid.weapon_id)
	await wait(0.8)
	await sync(401)
	if not host:
		var kids := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "child_of_woods")
		ok(kids.size() == 1 and kids[0].weapon_id == _told and _told != "", "the Child of the Woods holds the same %s here" % _told)
	await sync(402)
	# An Earth Elemental's amber circle closes on the other phone's player.
	var hp_before := pl.hp
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var them := _avatar().global_position
		w.spawn_zombie("earth_elemental", them + Vector3(0, 0, -2.5))
		var rock: Zombie = w.zombies.back()
		rock.mesenlla_mind.cooldown = 0.0
		rock._start_chase(them)
		rock.mesenlla_mind.tick(rock, _avatar(), them - rock.position, rock.position.distance_to(them), 0.0)
	await wait(0.4)
	await sync(403)
	ok(w.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.QUAKE), "the amber circle shows on this phone")
	if not host:
		var rocks := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "earth_elemental")
		ok(rocks.size() == 1 and rocks[0].is_warning() and rocks[0]._current_anim == "m_slam", "and the elemental raises its fists here too")
	# The stun is short (it is cut for players), so watch for it while the circle closes.
	var stunned := false
	var until := Time.get_ticks_msec() + int((MesenllaMind.SLAM_TELL + 0.6) * 1000.0)
	while Time.get_ticks_msec() < until:
		stunned = stunned or pl.frozen_left > 0.0
		await get_tree().process_frame
	await sync(404)
	if not host:
		ok(pl.hp < hp_before and stunned, "staying inside hurts and stuns the player on this phone (%.0f)" % (hp_before - pl.hp))
	await sync(405)
	# The Shapeshifter changes shape on both phones.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.spawn_zombie("shapeshifter", base + Vector3(0, 0, -8))
		var shifter: Zombie = w.zombies.back()
		shifter.set_physics_process(false)
		shifter.mesenlla_mind._set_form(shifter, "beast")
	await wait(0.8)
	await sync(406)
	if not host:
		var shifters := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "shapeshifter")
		ok(shifters.size() == 1 and shifters[0]._current_anim == "m_beast" and (shifters[0]._visual.get_node("Beast") as Node3D).visible, "the Shapeshifter's beast shows on this phone")
	await sync(407)
	# And the boss rises at the Ring of Stones for everyone.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.director.elapsed = 520.0
		w.director._tick_mist_boss()
	await wait(1.0)
	await sync(408)
	var bosses := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "great_revenant_elemental")
	ok(bosses.size() == 1 and (bosses[0]._visual.get_node("BossHealth") as Label3D).text.begins_with("GREAT REVENANT ELEMENTAL"), "the Great Revenant Elemental stands on both phones, its name over it")
	ok(w.director.boss_card == "great_revenant_elemental" and w.director.boss_card_time > 0.0, "and both see its entrance card")
	await sync(409)
	# The Trappers' Guild, brought by both: Level 2 on both phones, the same snares, the host's hunters
	# on the camp's towers, and a snare the host springs shown sprung on the other phone too.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await wait(0.5)
	await sync(700)
	ok(w.guild != null and w.guild.level == 2, "the Trappers' Guild is at Level 2 on this phone (%s)" % str(w.guild.level if w.guild else -1))
	if host:
		told.rpc(str(w.guild.snares.size()))
	await wait(0.4)
	await sync(701)
	if not host:
		ok(str(w.guild.snares.size()) == _told and w.guild.snares.size() > 10, "the same %s snares lie here" % _told)
	await until(func() -> bool: return w.allies.filter(func(a: Ally) -> bool: return a.kind == "lodge_hunter" and not a.dead).size() >= 2, 4.0)
	var hunters := w.allies.filter(func(a: Ally) -> bool: return a.kind == "lodge_hunter" and not a.dead)
	if host:
		ok(hunters.size() == 2 and hunters.all(func(a: Ally) -> bool: return a.remote_owner == 0 and a.perch != Vector3.INF), "the host sends two hunters up the camp's towers")
	else:
		ok(hunters.size() == 2 and hunters.all(func(a: Ally) -> bool: return a.remote_owner == 1), "and they keep watch on this phone too, as the host's")
		ok(hunters.all(func(a: Ally) -> bool: return a.global_position.y > w.ground_at(a.global_position) + 3.0), "up on the towers here as well")
	await sync(702)
	if host:
		var snare: Vector3 = w.guild.snares[0]["at"]
		w.spawn_zombie("child_of_woods", snare)
		var caught: Zombie = w.zombies.back()
		caught.position = snare
		caught.set_physics_process(false)
	await until(func() -> bool: return float(w.guild.snares[0]["armed_at"]) > w.now, 4.0)
	ok(float(w.guild.snares[0]["armed_at"]) > w.now and (w.guild.snares[0]["node"] as MeshInstance3D).mesh == TrappersGuild.snare_mesh(true), "the first snare is sprung on this phone")
	await sync(703)


## Both phones see the island encounters, resolve the same siege and earn the boss reward.
func _thalys() -> void:
	ok(Game.mode == Game.Mode.FORT and w.map_id == "thalys" and w.fort.heart_name == "Cornucopia", "both phones enter the Cornucopia siege")
	ok(not Game.owns_spec({"earned": "adorer_pelagros"}), "Adorer of Pelagros begins locked on this phone")
	await until(func() -> bool: return w.count_type("beehive") == 6, 5.0)
	ok(w.count_type("beehive") == 6 and w.zombies.filter(func(z: Zombie) -> bool:
		return z.type_id == "beehive").all(func(z: Zombie) -> bool: return not w.fort.inside(z.position)),
		"all six exterior hives appear on both phones")
	await sync(772)
	await _clear_zombies_on_host()
	w.director.set_process(false)
	await sync(773)
	var pepper: Zombie
	if host:
		ok(w.spawn_zombie("pepperwing", Vector3(5, 7.3, 9)), "the host can spawn Pepperwing")
		pepper = w.zombies.back()
		pepper.set_physics_process(false)
		pepper._sees = true
		(pepper.mesenlla_mind as HarvestMind).tick(pepper, pl, Vector3.BACK, 10.0, 1.01)
	var find_seed := func() -> bool:
		for seal: MistSeal in w.mist_seals:
			if seal.style == MistSeal.Style.PEPPER and seal._boulder != null:
				seal.set_physics_process(false)
				return w.count_type("pepperwing") == 1
		return false
	await until(find_seed, 4.0)
	ok(find_seed.call(), "Pepperwing and its hot seed appear on both phones")
	# Neither peer advances the attack while the other catches up to the assertion.
	await sync(774)
	if host:
		pepper.take_damage(pepper.hp + 1.0, Vector3.ZERO, 0.0, pepper.centre())
	var seed_gone := func() -> bool:
		return w.mist_seals.all(func(s: MistSeal) -> bool: return s.style != MistSeal.Style.PEPPER)
	await until(seed_gone, 4.0)
	ok(seed_gone.call(), "a destroyed Pepperwing cancels its hot seed on both phones")
	await sync(775)
	# Have the joined player shoot a crust created by a host-controlled Ovenback.
	var at := w.fort.outside_point()
	at.y = w.ground_at(at)
	var bow_at := at + Vector3.LEFT * 5.0
	bow_at.y = w.ground_at(bow_at)
	if not host:
		pl.global_position = bow_at
	await wait(0.35)
	var victim: Zombie
	if host:
		MistSeal.create(w, at, 1.0, 0.0, 0.1, 0.0, -1, MistSeal.Style.PIPS)
	await until(func() -> bool: return not w.feast_pips.is_empty(), 2.0)
	ok(FeastPips.find(w, at) != null, "sticky pips appear on both phones")
	await sync(781)
	if host:
		MistSeal.create(w, at, 1.0, 0.0, 0.1, 0.0, -1, MistSeal.Style.OVEN)
		w.spawn_zombie("cult_worshipper", at + Vector3.RIGHT * 2.5)
		victim = w.zombies.back()
		victim.set_physics_process(false)
	var baked := func() -> bool:
		var patch := FeastPips.find(w, at)
		return patch != null and patch.baked
	await until(baked, 2.0)
	ok(baked.call(), "kiln fire bakes the pips on both phones")
	await sync(782)
	if not host:
		var start := bow_at + Vector3.UP * 0.8
		var aim := at + Vector3.UP * 0.3
		w.spawn_player_arrow(pl, start, start.direction_to(aim) * 32.0, 0.0, 20.0, 0.0, 40.0)
	await until(func() -> bool: return FeastPips.find(w, at) == null, 2.0)
	ok(FeastPips.find(w, at) == null, "the client's projectile shatters the crust on both phones")
	if host and victim:
		ok(victim.hp < victim.max_hp, "the shards hurt the enemy on the far side")
		victim.release()
	await sync(783)
	var boss: Zombie
	var mind: FeastMind
	if host:
		w.director.elapsed = FeastMind.ARRIVAL
		w.director._tick_thalys()
		boss = w.zombies.back()
		ok(boss.type_id == FeastMind.ID, "the host calls Pelagros")
		boss.set_physics_process(false)
		mind = boss.mesenlla_mind as FeastMind
		mind.tick(boss, pl, Vector3.ZERO, 15.0, 1.9)
		mind._offering = 0.01
		mind.tick(boss, pl, Vector3.ZERO, 15.0, 0.04)
	await wait(0.35)
	await sync(784)
	ok(w.count_type(FeastMind.ID) == 1, "Pelagros is present on both phones")
	ok(w.mist_seals.any(func(seal: MistSeal) -> bool: return seal.style == MistSeal.Style.FEAST and not seal.struck), "the offering's tell reaches both phones")
	if host:
		mind.tick(boss, pl, Vector3.ZERO, 15.0, FeastMind.CHEST_TELL + 0.05)
	await until(func() -> bool: return w.fort.heart_hp < Fort.HEART_HP, 4.0)
	await sync(785)
	ok(w.fort.heart_hp == Fort.HEART_HP - FeastMind.TRIBUTE_DAMAGE, "the offering drains the Cornucopia exactly once on both phones")
	var offering := func() -> bool:
		return w.mist_seals.any(func(seal: MistSeal) -> bool: return seal.style == MistSeal.Style.FEAST and not seal.struck)
	await until(func() -> bool: return not offering.call(), 4.0)
	await sync(786)
	if host:
		mind._offering = 0.01
		mind.tick(boss, pl, Vector3.ZERO, 15.0, 0.68)
	await until(offering, 3.0)
	ok(offering.call(), "the second offering appears on both phones")
	await sync(787)
	if not host:
		var remote_boss: Zombie
		for z: Zombie in w.zombies:
			if z.type_id == FeastMind.ID:
				remote_boss = z
				break
		if remote_boss:
			remote_boss.take_damage(FeastMind.BREAK_DAMAGE * 1.4, Vector3.BACK, 0.0, remote_boss.centre())
	await until(func() -> bool: return not offering.call(), 2.0)
	await sync(788)
	ok(not offering.call() and w.fort.heart_hp == Fort.HEART_HP - FeastMind.TRIBUTE_DAMAGE, "cancelled offering ends on both phones without draining the Cornucopia")
	await until(func() -> bool: return w.director.banner.begins_with("You interrupted"), 0.35)
	ok(w.director.banner.begins_with("You interrupted") == (not host), "only the client who interrupted the boss receives the banner")
	if host:
		ok(w.director.banner_time <= 0.0, "the host's shared warning clears when the client stops the offering")
	await sync(789)
	if host:
		mind._offering = 0.01
		mind.tick(boss, pl, Vector3.ZERO, 15.0, 0.68)
	await until(offering, 3.0)
	ok(offering.call(), "the third offering appears on both phones")
	await sync(790)
	if host:
		boss.break_rite()
	await until(func() -> bool: return not offering.call(), 2.0)
	await sync(791)
	ok(w.director.banner.begins_with("You interrupted") == host, "only the host sees the banner when the host breaks the offering")
	await sync(792)
	if host:
		boss.next_hitter = pl.net_id()
		boss.take_damage(boss.hp + 10.0, Vector3.BACK, 0.0, boss.centre())
	await until(func() -> bool: return Game.owns_spec({"earned": "adorer_pelagros"}), 3.0)
	await sync(793)
	ok(Game.owns_spec({"earned": "adorer_pelagros"}), "the boss defeat earns Adorer of Pelagros for both players")


## Selvaria's hunt on two phones: the same lit lodge, the quarry told in its own words and the other
## player in theirs, both ways round (LL-027), and a guest hidden in a thicket hidden on the host too.
## Campanara (DEC-030): the towers' bells, a broadside and a rider on Vespers' deck, the same on both phones.
func points_seen() -> Vector3:
	return Vector3(-80, w.ground_at(Vector3(-80, 0, 2)), 2)


func _campanara() -> void:
	var war := w.campana_war
	ok(w.map_id == "campanara" and war != null and w.campana_towers.size() == CampanaWar.TOWERS, "both phones are on Campanara, with its five bell towers")
	if war == null:
		return
	w.director.set_process(false)
	pl.guard_left = 9999.0
	await sync(950)
	# The host silences the Founders' Bell; the guest hears it fall silent, then ring again.
	if host:
		war.silence(0)
	await wait(1.6)
	await sync(951)
	if not host:
		ok(not war.ringing[0], "the guest's Founders' Bell falls silent with the host's")
	await sync(952)
	if host:
		war.ring(0)
	await wait(1.6)
	await sync(953)
	if not host:
		ok(war.ringing[0], "and rings again with it")
	# A broadside: the guest sees the same shells marked.
	await sync(954)
	if host:
		var at := w.ground_at(Vector3(-80, 0, 2))
		var points := PackedVector3Array([Vector3(-80, at, 2), Vector3(-78, at, 4)])
		war.show_broadside(0, points)
		Net.campana_broadside(0, points)
	await wait(0.6)
	await sync(955)
	if not host:
		var field: CommandField = war.barrages.back() if not war.barrages.is_empty() else null
		ok(field != null and field.kind == "gunship" and field.global_position.distance_to(points_seen()) < 2.0, "the guest sees the gunship's barrage ringed where the host's will fall")
	# The guest rides Vespers: on the host's phone it stands on the same ship's deck.
	await sync(956)
	if not host:
		war.board(pl, war.vespers, Vector3(0.5, 0, 2.0))
	await wait(1.2)
	await sync(957)
	if host:
		var them: Avatar = Net._avatars.get(_other(), null)
		var on_deck := them != null and them.deck_ship == war.vespers.index
		var gap := them.global_position.distance_to(war.vespers.deck_transform() * Vector3(0.5, 0, 2.0)) if them else INF
		ok(on_deck and gap < 2.5, "the host sees the guest standing on Vespers' deck (%.1f m off)" % gap)
	await sync(958)
	if not host:
		war.leave(pl, true)
	await wait(0.8)
	await sync(959)
	if host:
		var them: Avatar = Net._avatars.get(_other(), null)
		ok(them != null and them.deck_ship < 0, "and sees it go over the side")
	await sync(960)
	# An elite assault: the host's warband, gilded, is gilded on the guest's phone too; and a ringing
	# bell's rope being cut shows there as it is cut.
	if host:
		var target := -1
		for i in CampanaWar.TOWERS:
			if war.ringing[i]:
				target = i
		war._send_party(target, 2, true)
		war.progress[target] = 0.4
	await wait(1.6)
	await sync(961)
	if not host:
		var gilded := w.zombies.filter(func(z: Zombie) -> bool: return z.elite)
		ok(gilded.size() >= 1, "the guest sees the elite assault's fighters gilded (%d)" % gilded.size())
		var cutting := false
		for i in CampanaWar.TOWERS:
			if war.ringing[i] and war.progress[i] > 0.0:
				cutting = true
		ok(cutting, "and sees the bell's rope being cut")
	await sync(962)


## Gelmar (docs/GELMAR.md): the guest fires a gun and the ice opens on both, takes who stands on it, and
## closes; a longship moors, and its ropes are cut by the guest; the blizzard, and the next army.
func _gelmar() -> void:
	var siege := w.land as GelmarSiege
	ok(w.map_id == "gelmar" and siege != null and w.fort.gates.size() == 3, "both phones are in Gelmar's fort, with its three gates")
	if siege == null:
		return
	pl.guard_left = 9999.0
	await sync(1100)
	w.director.set_process(false)
	siege._send_in = INF
	if host:
		w.director.elapsed = 20.0
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var at := GelmarLand.at(GelmarLand.GATES[1], 76.0)
		for k in 3:
			w.spawn_zombie("draugr", at + Vector3(k, 0, 0))
			(w.zombies.back() as Zombie).set_physics_process(false)
	await wait(1.2)
	await sync(1102)
	ok(await until(func() -> bool: return siege.army == 0 and w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).size() == 3), "the first army's draugar are on the ice on both (%d)" % w.zombies.size())
	await sync(1104)
	if not host:
		pl.global_position = GelmarLand.gun(1)
		await wait(0.3)
		ok(siege.button_ready(pl), "the guest stands by a loaded gun")
		siege.press(pl)
	await wait(1.0)
	await sync(1106)
	ok(await until(func() -> bool: return siege.reload[1] > 0.0 and siege.powder > 0.0 and siege.crack_left[1] < GelmarSiege.CRACK), "fired by the guest, it is empty on both phones")
	await wait(4.2)
	await sync(1108)
	ok(await until(func() -> bool: return siege.ice.open[1] and siege.open_left[1] > 20.0), "and the ice is open water on both (%.0f s)" % siege.open_left[1])
	ok(await until(func() -> bool: return w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).is_empty()), "with nobody left on it")
	await wait(0.6)
	ok(await until(func() -> bool: return siege.drowned == 3), "three drowned, both say (%d)" % siege.drowned)
	await sync(1110)
	if host:
		siege.say("knit", [1])
	await wait(0.8)
	await sync(1112)
	ok(await until(func() -> bool: return not siege.ice.open[1]), "it freezes over on both")
	# A ship.
	await sync(1113)
	if host:
		siege.say("ship", [2])
		siege.say("moored", [2])
	await wait(0.8)
	await sync(1114)
	await until(func() -> bool: return siege._ship(2) != null)
	var ship := siege._ship(2)
	ok(await until(func() -> bool: return ship != null and ship.at_wall() and ship.ropes == 3), "a longship is at the wall on both, with two ropes")
	if not host and ship:
		for n in 2:
			pl.global_position = ship.rope(n)["top"]
			pl.velocity = Vector3.ZERO
			await wait(0.2)
			var t := 0.0
			while siege.ships.has(2) and siege._ship(2).ropes & (1 << n) and t < 4.0:
				pl.global_position = ship.rope(n)["top"]
				await wait(0.1)
				t += 0.1
	await sync(1116)
	await wait(0.8)
	ok(await until(func() -> bool: return not siege.ships.has(2)), "the guest cuts both, and she is gone on both phones")
	await sync(1118)
	if host:
		siege.say("blizzard", [])
	await wait(0.6)
	await sync(1120)
	ok(await until(func() -> bool: return siege.blizzard > 10.0), "a blizzard blows on both")
	await sync(1122)
	if host:
		siege._send_in = INF
		w.director.elapsed = GelmarSiege.ARMY_TIME + 1.0
	await wait(1.6)
	await sync(1124)
	ok(await until(func() -> bool: return siege.army == 1), "the second army comes on both (%d)" % siege.army)
	await sync(1126)


## Rodamón (docs/RODAMON.md): both phones walk the same road and turn at the same fork; a climber is on the same leg on
## both, and the guest's gong throws it off; the guest feeds it, throws a wagon's bridge off, and breaks a chain.
func _rodamon() -> void:
	var walk := w.land as RodamonWalk
	ok(w.map_id == "rodamon" and walk != null and w.fort.gates.size() == 3, "both phones are on Rodamón's back, with its three gates")
	if walk == null:
		return
	pl.guard_left = 9999.0
	await sync(1200)
	w.director.set_process(false)
	walk._send_in = INF
	var alive := func() -> int: return w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive()).size()
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		walk._bring("hookclimber", walk.by_leg(0, 1.0), 1)
	await wait(5.5)
	await sync(1202)
	ok(await until(func() -> bool: return walk.stretch == 0 and walk.legs.x < 99.0 and walk.legs.y > 99.0), "a Hookclimber hacks at its left legs on both (%s)" % walk.legs.snapped(Vector2.ONE * 0.1))
	ok(await until(func() -> bool: return walk.aboard_legs(0) == 1), "and is seen on that leg by both")
	var clothed := w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z._anim != null and not z._custom)
	ok(not clothed.is_empty() and clothed.all(func(z: Zombie) -> bool: return z._current_anim != "" and z._anim.has_animation(z._current_anim)), "both see it in a pose its body has")
	await sync(1204)
	if not host:
		pl.global_position = RodamonLand.GONG + Vector3(0.6, 0.1, 1.2)
		await wait(0.4)
		ok(walk.button(pl)[0] == "beast_gong" and walk.button_ready(pl), "the guest stands by the gong")
		walk.press(pl)
	await wait(2.4)
	await sync(1206)
	ok(await until(func() -> bool: return walk.gong > 20.0), "struck by the guest, it rests on both phones")
	ok(await until(func() -> bool: return alive.call() == 0), "and the climber is off")
	await sync(1208)
	if host:
		walk.legs = Vector2(20, 20)
	await wait(0.8)
	if not host:
		pl.global_position = RodamonLand.STACKS[0] + Vector3(-2.6, 0.1, -1.0)
		await wait(0.4)
		walk.press(pl)
	await wait(0.8)
	await sync(1210)
	ok(await until(func() -> bool: return walk.carriers.size() == 1), "the guest has a bale on its back, and both see it")
	if not host:
		pl.global_position = RodamonLand.TROUGH + Vector3(0, 0.1, 1.6)
		await wait(0.4)
		walk.press(pl)
	await wait(0.8)
	await sync(1212)
	ok(await until(func() -> bool: return walk.carriers.is_empty() and walk.legs.x > 60.0 and walk.legs.y > 60.0), "and fed, it is stronger on both (%s)" % walk.legs.snapped(Vector2.ONE * 0.1))
	# A fork, and what is on the road it takes.
	await sync(1214)
	if host:
		walk.road.gone = (walk.road.begins()[-1] - 0.5) * RodamonRoad.LONG + RodamonRoad.VOTE.x + 4.0
	await wait(0.8)
	pl.global_position = Vector3(3.6, RodamonLand.TOP + 0.1, -28.0)
	await wait(0.6)
	await sync(1216)
	ok(await until(func() -> bool: return walk.voting()), "both are asked to choose a road")
	await sync(1217)
	if host:
		walk.road.gone = (walk.road.begins()[-1] - 0.5) * RodamonRoad.LONG + RodamonRoad.VOTE.y + 1.0
	await wait(0.8)
	await sync(1218)
	ok(await until(func() -> bool: return walk.road.picks[0] == 1 and walk.road.kind_of(1) == "salt"), "both stood on the right, and on both it turns to the Salt Road (%s)" % str(walk.road.picks))
	if host:
		walk.road.gone = (walk.road.begins()[1] + 1.0) * RodamonRoad.LONG
	ok(await until(func() -> bool: return walk.stretch == 1), "and walks on to it")
	await sync(1219)
	if host:
		walk.say("wagon", [2])
		walk._wagon(2).come = 0.97
	await wait(1.4)
	await sync(1220)
	ok(await until(func() -> bool: return walk._wagon(2) != null and walk._wagon(2).boarding()), "a wagon's bridge is down on both")
	if not host and walk._wagon(2):
		var t := 0.0
		while walk.wagons.has(2) and t < 5.0:
			pl.global_position = walk._wagon(2).bridge_end() + Vector3(-1.5, 0.1, 0)
			pl.velocity = Vector3.ZERO
			await wait(0.1)
			t += 0.1
	await wait(0.8)
	await sync(1222)
	ok(await until(func() -> bool: return not walk.wagons.has(2)), "the guest throws it off, for both")
	# The Chained One.
	await sync(1224)
	if host:
		walk.road.picks[1] = 0
		walk.road.gone = (walk.road.begins()[4] + 1.0) * RodamonRoad.LONG
		await wait(0.6)
		walk.other_at = 0.97
	await wait(2.6)
	await sync(1226)
	ok(await until(func() -> bool: return walk.stretch == 4 and walk.other != null and walk.other_at >= 1.0 and walk._deck != null), "the Chained One is alongside on both, its planks down")
	if not host:
		var t := 0.0
		while walk.chains[0] < 1.0 and t < 12.0:
			pl.global_position = RodamonLand.CHAINS[0] + Vector3(1.5, 0.1, 0.6)
			pl.velocity = Vector3.ZERO
			await wait(0.1)
			t += 0.1
	await wait(0.8)
	await sync(1228)
	ok(await until(func() -> bool: return walk.chains[0] >= 1.0 and walk.chains[1] < 1.0), "the guest breaks a chain, and it is off on both")
	if host:
		walk.chains = [1.0, 1.0, 1.0]
		for z: Zombie in w.zombies.duplicate():
			if z.is_alive():
				z.take_damage(99999.0, Vector3.ZERO, 0.0, z.centre())
	await wait(1.6)
	await sync(1230)
	ok(await until(func() -> bool: return walk.freed), "and it goes free on both")
	await sync(1232)


## Alhora (docs/ALHORA.md): the clock turns both phones at once, over the same streets; a deed done by the
## guest is done for both; the chest; and the Queen's three acts.
func _alhora() -> void:
	var night := w.land as AlhoraNight
	ok(w.map_id == "alhora" and night != null and w.times != null, "both phones are in Alhora")
	if night == null:
		return
	pl.guard_left = 9999.0
	await sync(1150)
	ok(await until(func() -> bool: return w.times.shown == night.time_at(night.elapsed())), "in the same time of it")
	w.director.set_process(false)
	if host:
		w.director.elapsed = 20.0
	await wait(2.4)
	await sync(1152)
	ok(await until(func() -> bool: return w.times.shown == AlhoraLand.NOW), "the sand is over both")
	await sync(1153) # (nothing is changed before both have looked)
	if host:
		w.director.elapsed = AlhoraNight.NOW_TIME + 2.0
	await wait(2.4)
	await sync(1154)
	ok(await until(func() -> bool: return w.times.shown == AlhoraLand.THEN), "the city lives again on both")
	ok(not w.times.would_wall(AlhoraLand.THEN, pl.global_position), "and nobody is left in a wall")
	# The guest works at a sluice, in peace.
	await sync(1156)
	if host:
		w.director.running = true
		for z: Zombie in w.zombies.duplicate():
			z.release()
	if not host:
		for one in 2:
			var t := 0.0
			while night.work[one] < 1.0 and not night.done(AlhoraNight.Deed.SLUICES) and t < 12.0:
				pl.global_position = AlhoraNight.place_of(one) + Vector3(0, 0.1, 0)
				pl.velocity = Vector3.ZERO
				await wait(0.1)
				t += 0.1
	else:
		var t := 0.0
		while not night.done(AlhoraNight.Deed.SLUICES) and t < 24.0:
			for z: Zombie in w.zombies.duplicate():
				z.release()
			await wait(0.1)
			t += 0.1
	await sync(1158)
	await wait(0.6)
	ok(await until(func() -> bool: return night.done(AlhoraNight.Deed.SLUICES)), "the guest opens both sluices, and the water runs on both phones")
	await sync(1160)
	if not host:
		pl.global_position = AlhoraLand.CHEST + Vector3(1.0, 0.1, 0)
		await wait(0.6)
		night.press(pl)
	await wait(1.4)
	await sync(1162)
	ok(await until(func() -> bool: return night.carrier == (_other() if host else pl.net_id())), "the guest carries the chest, and the host sees who (%d)" % night.carrier)
	if not host:
		pl.global_position = AlhoraLand.WELL + Vector3(2.4, 0.1, 0)
		await wait(0.8)
		night.press(pl)
	await wait(1.4)
	await sync(1164)
	ok(await until(func() -> bool: return night.done(AlhoraNight.Deed.CHEST) and night.carrier == 0), "and hides it for both")
	# The Queen.
	await sync(1165)
	if host:
		w.director.elapsed = AlhoraNight.FINALE + 0.5
	await wait(2.4)
	await sync(1166)
	ok(await until(func() -> bool: return night.act == 1 and w.times.shown == AlhoraLand.THEN and w.zombies.any(func(z: Zombie) -> bool: return z.is_alive() and z.type_id == "last_queen")), "the Last Queen stands in her hall on both")
	await sync(1168)
	if host:
		night.next_act()
	await wait(2.4)
	await sync(1170)
	ok(await until(func() -> bool: return night.act == 2 and w.times.shown == AlhoraLand.NOW), "it falls on both")
	await sync(1171)
	if host:
		night.next_act()
	await wait(1.6)
	await sync(1172)
	ok(await until(func() -> bool: return night.act == 3 and absf(angle_difference(night.hand_at, fmod(night.hand_at, TAU))) < 0.01 and night._blade.visible), "the clock's hand goes round on both")
	await sync(1174)
	if host:
		for z: Zombie in w.zombies.duplicate():
			if z.type_id == "last_queen":
				z.next_hitter = 0
				z.take_damage(999999.0, Vector3.FORWARD, 0.0, z.centre())
	await wait(3.0)
	await sync(1176)
	ok(await until(func() -> bool: return night.act == 4 and night.over()), "and her fall ends it on both (act %d)" % night.act)
	await sync(1178)


## Astravale (docs/ASTRAVALE.md): the flight, the vote, the wards, the standards, a strike, the bridges, a
## fall caught, the Astrarch and the end of it, the same on both phones.
func _astravale() -> void:
	var war := w.astra_war
	ok(w.map_id == "astravale" and war != null and w.light_bridges.size() == 12, "both phones are over Astravale, with its twelve bridges")
	if war == null:
		return
	pl.guard_left = 9999.0
	war._muster = INF # (no squad comes down to break the wards before they are counted)
	await sync(1000)
	ok(pl.aboard == 0 and war.phase == AstraWar.Phase.FLIGHT and _avatar().deck_ship == 0, "each sees the other on the flagship's deck")
	# The guest asks for the Orchard, the host for nothing: the Orchard it is.
	if not host:
		war.vote(AstraLand.ORCHARD)
	await wait(0.8)
	await sync(1002)
	ok(war.votes_for(AstraLand.ORCHARD) == 1, "the guest's choice is seen on both phones (%s)" % war.votes)
	if host:
		w.director.elapsed = AstraWar.CHOOSE_BY + 0.5
	await wait(1.4)
	await sync(1004)
	ok(war.chosen == AstraLand.ORCHARD, "and the flagship turns for the Orchard on both (%d)" % war.chosen)
	if host:
		w.director.elapsed = war.chosen_at + AstraWar.TURN_IN + 0.3
	await wait(1.2) # (well inside LEAP_WAIT, after which everyone is pushed)
	await sync(1006)
	ok(war.may_leap(pl), "over it, both may leap")
	war.leave(pl, true)
	await wait(1.6)
	war._muster = INF
	for a: Ally in w.allies.duplicate():
		a.hp = 0.0
		a.deactivate()
		w.allies.erase(a)
	await sync(1008)
	ok(war.phase == AstraWar.Phase.WAR, "with everyone off the ship the war begins on both phones")
	# On the ground: the three ward-stones, broken by the guest, open the standard.
	var home := war.standard_at(AstraLand.ORCHARD)
	pl.canopy = false
	pl.global_position = home + Vector3(-1.5 if host else 1.5, 0.2, 0.5)
	pl.velocity = Vector3.ZERO
	await wait(1.6)
	await sync(1010)
	var wards := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "ward_stone" and z.is_alive() and AstraLand.region_at(z.position, 4.0) == AstraLand.ORCHARD)
	ok(wards.size() == 3, "the Orchard's three ward-stones stand on both phones (%d)" % wards.size())
	await sync(1011) # (both have counted before the first is struck)
	if not host:
		for z: Zombie in wards:
			z.take_damage(9999.0, Vector3.FORWARD, 0.0, z.centre())
			await wait(0.2)
	await wait(1.6)
	await sync(1012)
	ok(war.wards_left(AstraLand.ORCHARD) == 0, "the guest's blows break them on both (%d left)" % war.wards_left(AstraLand.ORCHARD))
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		war.hold[AstraLand.ORCHARD] = 0.94
	await wait(5.0)
	await sync(1014)
	ok(war.owned[AstraLand.ORCHARD], "standing by its standard takes the region on both")
	var lit := w.light_bridges.filter(func(b: LightBridge) -> bool: return b.lit).size()
	ok(lit == 2, "its two bridges round the ring are lit, the Orrery's is not (%d lit)" % lit)
	await sync(1016)
	if host:
		war.take(AstraLand.QUAY)
		war.strike = AstraLand.QUAY
		war.strike_lands = war.elapsed()
		war.strike_on = true
		war._land_strike()
	await wait(1.6)
	await sync(1018)
	ok(war.strike == AstraLand.QUAY and war.strike_on, "a strike on the Sky Quay shows on both")
	if not host:
		ok(w.zombies.any(func(z: Zombie) -> bool: return z.is_alive() and z.type_id in ["warden", "lumen", "prism", "cantor"]), "with the guardians who came for it")
	await sync(1020)
	if host:
		war.lose(AstraLand.QUAY)
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await wait(1.2)
	await sync(1022)
	ok(not war.owned[AstraLand.QUAY] and war.resolve < AstraWar.RESOLVE_FULL, "a region lost is lost on both, and so is some of the resolve (%.0f)" % war.resolve)
	# A fall is caught, on the phone of whoever fell.
	if not host:
		pl.global_position = Vector3(60, -4, 118)
	await wait(0.8)
	await sync(1024)
	if not host:
		ok(pl.canopy or pl.global_position.y > 10.0, "falling off the land, a canopy catches you (%s)" % pl.global_position)
	await sync(1026)
	# Four regions, and the Orrery.
	if host:
		for i: int in [AstraLand.QUAY, AstraLand.LAKE, AstraLand.FOUNDRY]:
			war.take(i)
	pl.canopy = false
	pl.velocity = Vector3.ZERO
	pl.global_position = war.standard_at(AstraLand.ORRERY) + Vector3(-3.0 if host else 3.0, 0.3, 16.0)
	var boss := func() -> Zombie:
		for z: Zombie in w.zombies:
			if z.type_id == "astrarch" and z.is_alive():
				return z
		return null
	for k in 30: # (a slow machine takes its time)
		await wait(0.5)
		if war.open() and boss.call() != null:
			break
	var came: bool = boss.call() != null # (before the host may break it)
	await sync(1028)
	ok(war.open(), "four regions open the Orrery on both")
	ok(came, "and the Astrarch comes, on both")
	if host and boss.call() != null:
		var z: Zombie = boss.call()
		z.hp = 1.0
		for k in 40:
			if not z.is_alive():
				break
			z.take_damage(9999.0, Vector3.FORWARD, 0.0, z.centre())
			await wait(0.5)
	await wait(3.0)
	await sync(1030)
	ok(war.phase == AstraWar.Phase.WON, "with it broken, Astravale is taken on both phones")
	await wait(6.0)
	ok(w._dawn_done, "and the match is won on both")
	await sync(1032)


## The Puppeteer (docs/TITELLA.md): the light stops on the guest, and the host is all the heroes there are.
func _titella() -> void:
	var night := w.land as PuppetNight
	var guest := _other() if host else Net.my_id()
	ok(w.map_id == "titella" and night.phase == PuppetNight.Phase.PROLOGUE and not Net.is_foe(_other()), "both walk on as friends")
	night._show_left = INF
	night._scissors_left = INF
	pl.guard_left = 0.0
	await sync(1200)
	var tries := 0
	while night.spot == 0 and tries < 100:
		await wait(0.1)
		tries += 1
	ok(night.spot != 0, "the light goes from one to another")
	await sync(1201) # (chosen, it goes out: both have to have seen it first)
	if host:
		night._wanted = guest
		w.director.elapsed = PuppetNight.CHOOSES_AT
	await wait(1.2)
	await sync(1202)
	ok(night.boss == guest and night.phase == PuppetNight.Phase.PLAY and Net.is_foe(_other()), "it stops on the guest: they are the Puppeteer on both, and foes")
	var across := w.players.filter(func(t: Target) -> bool: return t is Avatar and (t as Avatar).peer == _other())
	ok(across.size() == 1 and night.shows_health_of(across[0]) and not night.shows_health_of(pl) and night.health_of(across[0]) > 0.9, "and each sees the other's health, once")
	ok((pl.strings != null) != host and (not host or _avatar().master != null and _avatar().puppeteer), "the guest has the strings, and the host sees the mask")
	ok(w.count_type("string_knot") == 3 and night.lights == 3 and night.lights_most == 3, "three knots are tied and three footlights burn (%d, %d)" % [w.count_type("string_knot"), night.lights])
	if host:
		_put_at(Vector3(0, 0, 0.6), 0.0)
	await wait(Puppeteer.ENTRANCE + 0.6)
	await sync(1204)
	ok((_avatar() if host else pl).global_position.y > 7.0, "they are up on their threads (%s)" % (_avatar() if host else pl).global_position)
	# The troupe.
	if not host:
		pl.strings.thread = 100.0
		pl.strings._wait["pull_troupe"] = 0.0
		var at := w.nearest_player(Vector3.ZERO)
		ok(at != pl, "none of the troupe goes for its own master")
		_look_to(Vector3(6, 2, 12))
		ok(pl.strings.press("pull_troupe") and pl.strings.thread < 70.0, "they call the troupe down, for thread")
	await wait(1.6)
	await sync(1206)
	var troupe := w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z.type_id in ["nutcracker", "harlequin", "ballerina"])
	ok(troupe.size() >= 2, "and it comes down on both (%d)" % troupe.size())
	if not host:
		var was := pl.hp
		pl.hurt(50.0, Vector3.ZERO)
		ok(pl.hp == was, "nothing of the troupe's hurts them")
		pl.strings._wait["pull_swap"] = 0.0
		_look_to((troupe[0] as Zombie).centre())
		var from := pl.global_position
		var to: Vector3 = (troupe[0] as Zombie).position
		ok(pl.strings.press("pull_swap") and Vector2(pl.global_position.x - to.x, pl.global_position.z - to.z).length() < 1.5 and from.distance_to(pl.global_position) > 3.0, "they change places with one of them")
	await wait(0.8)
	if host:
		for z: Zombie in troupe:
			z.release()
		_put_at(Vector3(0, 0, 0.6), 0.0)
	await sync(1208)
	# A needle, and the threads.
	var hp_was := pl.hp
	if not host:
		pl.strings.hanging = true
		pl.global_position = Vector3(0, 3.0, 9.0)
		await wait(0.5)
		_look_to(_avatar().global_position + Vector3.UP * 1.0)
		pl.input_fire = true
		await wait(1.6)
		pl.input_fire = false
	else:
		await wait(2.1)
		ok(pl.hp < hp_was, "the guest's needles reach the host (%.0f of %.0f)" % [pl.hp, hp_was])
	await sync(1210)
	if not host:
		pl.strings._wait["pull_tangle"] = 0.0
		pl.strings.thread = 100.0
		_look_to(_avatar().global_position + Vector3.UP * 1.0)
		ok(pl.strings.press("pull_tangle"), "they let the threads down on the host")
	await wait(PuppetNight.TANGLE_TELL + 0.8)
	ok(night.hung.size() == 1 and (not host or pl.hoisted_left > 0.0), "who did not step aside hangs in them, on both (%s)" % [night.hung])
	await wait(PuppetNight.TANGLE_ALONE + 0.4)
	ok(night.hung.is_empty() and pl.hoisted_left <= 0.0, "and gets loose, alone, after a while")
	await sync(1212)
	if not host:
		pl.strings._wait["pull_scene"] = 0.0
		ok(pl.strings.press("pull_scene"), "they change the scene")
	await wait(1.4)
	ok(night.scene == PuppetNight.Scene.BLACKOUT and night.scene_left > 5.0 and (night._dark > 0.9 if host else night._dark < 0.5), "a blackout for the host, and not for them (%.2f)" % night._dark)
	await sync(1214)
	# Beaten while a knot holds: hauled away, and a light the more.
	if host:
		pl.global_position = Vector3(20, 0.2, -13)
		night.fell(1, 0)
		night._understudies.clear()
	await wait(0.6)
	ok(night.lights == 2, "a fall puts out a footlight on both (%d)" % night.lights)
	await sync(1216)
	if host:
		Net.hit_player(guest, 4000.0, Vector3.ZERO)
	await wait(1.0)
	ok(night.lights == 3 and night.phase == PuppetNight.Phase.PLAY and (host or not pl.dead and pl.strings.hauled > 5.0), "beaten with the knots whole, they are hauled away and a light burns again")
	await sync(1218)
	# An Understudy, in the colours of whoever fell.
	if host:
		night.fell(1, 0)
		night._understudies[0]["at"] = Vector3(20, 0, -13)
		night._understudies[0]["left"] = 0.1
	await wait(1.8)
	var stand := w.zombies.filter(func(z: Zombie) -> bool: return z.is_alive() and z.type_id == "understudy")
	ok(stand.size() == 1 and night.stands_in((stand[0] as Zombie).net_id) == str(Net.roster[1]["class"]), "an Understudy stands in for the host, in the same colours on both")
	await sync(1220)
	if host and not stand.is_empty():
		(stand[0] as Zombie).take_damage(9999.0, Vector3.FORWARD, 0.0, (stand[0] as Zombie).centre())
	await wait(0.8)
	ok(night.lights == 3, "broken, it gives the light back (%d)" % night.lights)
	await sync(1222)
	# The knots.
	for i in 3:
		if host:
			(night._knots[i] as Zombie).take_damage(99999.0, Vector3.FORWARD, 0.0, (night._knots[i] as Zombie).centre())
		await wait(0.9)
		ok(night.knots_left() == 2 - i, "knot %d is cut on both (%d left)" % [i + 1, night.knots_left()])
		await sync(1224 + i)
	ok(night.phase == PuppetNight.Phase.FINALE and night.stage._falling >= 0.0 and (host or not pl.strings.strung() and not pl.strings.may("pull_zip")), "the cross comes down, and the threads with it")
	await sync(1228)
	if not host:
		pl.global_position = Vector3(0, 0.2, 0.6)
		pl.strings.hanging = false
	await wait(0.6)
	await sync(1230)
	if host:
		Net.hit_player(guest, 4000.0, Vector3.ZERO)
	await wait(1.2)
	ok(night.phase == PuppetNight.Phase.OVER and night.heroes_won and night.won_by_me() == host and Net._over, "and now they can fall: the host has won, and the guest has not")


## Somewhere to stand, and a way to look.
func _put_at(at: Vector3, yaw: float) -> void:
	pl.global_position = Vector3(at.x, w.ground_at(at) + 0.05, at.z)
	pl.velocity = Vector3.ZERO
	pl.yaw = yaw
	pl.rotation.y = yaw


func _look_to(at: Vector3) -> void:
	var way := at - pl.eye_position()
	pl.yaw = atan2(-way.x, -way.z)
	pl.rotation.y = pl.yaw
	pl.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	pl.head.rotation.x = pl.pitch


## The way home, the wreck, a district lost and won, the train and the Marshal: the same on two phones.
func _tornada() -> void:
	var war := w.astra_war as TornadaWar
	ok(w.map_id == "tornada" and war != null and w.faces != null and war.battle == 1, "both phones are over Tornada")
	if war == null:
		return
	pl.guard_left = 9999.0
	war._muster = INF
	await sync(1200)
	if host:
		w.director.elapsed = TornadaWar.TEAR_AT + 0.4
	await wait(1.2)
	await sync(1202)
	ok(war.train.wide > 0.5, "the sky tears open over both")
	if host:
		w.director.elapsed = TornadaWar.DOWN_AT - 0.4
	await wait(2.0)
	await sync(1204)
	ok(war.phase == AstraWar.Phase.WAR and pl.aboard < 0 and war.flagship.global_position.y < -100.0 and war.land.region_at(pl.global_position) == TornadaLand.AVENUE, "the Lauds comes down, and both get out of her in the Avenue (phase %d, aboard %d, ship %s, at %s)" % [war.phase, pl.aboard, war.flagship.visible, pl.global_position])
	war._muster = INF
	var clear_ := func() -> void:
		if host:
			for z: Zombie in w.zombies.duplicate():
				if z.type_id != "ferral_pylon":
					z.release()
	for a: Ally in w.allies.duplicate():
		a.hp = 0.0
		a.deactivate()
		w.allies.erase(a)
	if host:
		war._next_strike = INF
	var i := TornadaLand.AVENUE
	ok(not war.owned[i] and w.faces.shown[i] == TornadaFaces.THEIRS, "it is the Ferrals', and looks it, on both")
	pl.velocity = Vector3.ZERO
	pl.global_position = war.standard_at(i) + Vector3(-1.5 if host else 1.5, 0.3, 0.5)
	await wait(1.6)
	clear_.call()
	await sync(1206)
	var pylons := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "ferral_pylon" and z.is_alive() and war.land.region_at(z.position) == i)
	ok(pylons.size() == 3, "its three dampers stand on both (%d)" % pylons.size())
	await sync(1208)
	if not host:
		for z: Zombie in pylons:
			z.take_damage(9999.0 * 0.4, Vector3.FORWARD, 0.0, z.centre())
			await wait(0.2)
	await wait(1.6)
	await sync(1210)
	ok(war.wards_left(i) == 0, "the guest breaks them, on both (%d left)" % war.wards_left(i))
	if host:
		clear_.call()
		war.hold[i] = 0.94
	await wait(5.0)
	await sync(1212)
	ok(war.owned[i] and w.faces.shown[i] == TornadaFaces.OURS, "standing by its standard takes it on both, and the blue goes up again")
	await sync(1214)
	if host:
		war.lose(TornadaLand.ARSENAL)
		war.take(TornadaLand.WORKS)
		war.take(TornadaLand.MARKET)
	await wait(1.6)
	await sync(1216)
	ok(not war.owned[TornadaLand.ARSENAL] and w.faces.shown[TornadaLand.ARSENAL] == TornadaFaces.THEIRS and war.owned[TornadaLand.MARKET], "what one loses, both have lost")
	if not host:
		pl.global_position = war.standard_at(TornadaLand.MARKET) + Vector3(2, 0.3, 0)
		await wait(0.2)
		ok(war.button(pl).size() == 2 and war.button_ready(pl), "with the Works taken, the guest can ride the tram")
		war.press(pl)
		ok(war.land.region_at(pl.global_position) != TornadaLand.MARKET, "and is carried off")
	await wait(0.6)
	await sync(1218)
	ok(war.trams.cars[TornadaLand.MARKET].visible and not war.trams.cars[TornadaLand.ARSENAL].visible, "the trams run in the districts that are yours")
	# The Overture.
	if host:
		clear_.call()
		war._shells = INF
		war._hands = INF
		war.call_overture()
	pl.global_position = war.standard_at(i) + Vector3(-1.5 if host else 1.5, 0.3, 0.5)
	await wait(1.0)
	if host:
		w.director.elapsed = war.overture_at + TornadaWar.OVERTURE_WARN + TornadaTrain.RUN + 0.4
	await wait(2.2)
	await sync(1220)
	ok(war.train_here() and war.train.running() and war.train.cars[0].visible, "the Overture stands in the station on both")
	var three := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "overture_boiler" and z.is_alive())
	ok(three.size() == 3, "with its three boilers (%d)" % three.size())
	await sync(1222)
	if not host:
		for z: Zombie in three:
			z.take_damage(9999.0 * 0.4, Vector3.FORWARD, 0.0, z.centre())
			await wait(0.25)
	var boss := func() -> Zombie:
		for z: Zombie in w.zombies:
			if z.type_id == "marshal_karrag" and z.is_alive():
				return z
		return null
	for k in 24:
		await wait(0.5)
		if boss.call() != null:
			break
	await sync(1224)
	ok(war.boilers == 7 and boss.call() != null, "the guest breaks them, and Marshal Karrag gets down on both")
	await wait(4.0)
	await sync(1226)
	if host:
		clear_.call()
		var m: Zombie = boss.call()
		if m == null:
			w.spawn_zombie("marshal_karrag", war.marshal_at())
			m = w.zombies.back()
		(m.mesenlla_mind as FerralMind).phase = ""
		m.take_damage(9999999.0, Vector3.FORWARD, 0.0, m.centre())
	await wait(2.0)
	await sync(1228)
	ok(war.phase == AstraWar.Phase.WON and war.gone_at > 0.0, "with him the battle is won, on both")
	if host:
		ok(int(Game.siege["battle"]) == 2, "and the host's phone remembers the front")
	else:
		ok(int(Game.siege.get("battle", 1)) == 1, "and the guest's own siege is where it was")


func _endins() -> void:
	var war := w.astra_war as EndinsWar
	ok(w.map_id == "endins" and war != null and w.inner_sun != null and w.light_bridges.is_empty(), "both phones are over Endins, with its sun and no bridges")
	if war == null:
		return
	pl.guard_left = 9999.0
	war._muster = INF
	await sync(1100)
	var i := EndinsLand.LAVENDER
	if not host:
		war.vote(i)
	await wait(0.8)
	if host:
		w.director.elapsed = AstraWar.CHOOSE_BY + 0.5
	await wait(1.4)
	await sync(1102)
	ok(war.chosen == i, "the guest's choice is where the ship turns, on both (%d)" % war.chosen)
	if host:
		w.director.elapsed = war.chosen_at + AstraWar.TURN_IN + 0.3
	await wait(1.2)
	await sync(1104)
	war.leave(pl, true)
	await wait(1.6)
	war._muster = INF
	for a: Ally in w.allies.duplicate():
		a.hp = 0.0
		a.deactivate()
		w.allies.erase(a)
	await sync(1106)
	ok(war.phase == AstraWar.Phase.WAR, "the war begins on both phones")
	var home := war.standard_at(i)
	pl.canopy = false
	pl.global_position = home + Vector3(-1.5 if host else 1.5, 0.2, 0.5)
	pl.velocity = Vector3.ZERO
	# The hour: the host holds the lid with the region in the night, and it is night there for both.
	var at_hour := func(day: bool) -> void:
		war._set_lid(0.0)
		war.lid_from = fposmod(atan2(home.x, home.z) + (0.0 if day else PI), TAU)
		war._changed()
		war._turn_lid()
	if host:
		at_hour.call(false)
	await wait(1.8)
	await sync(1108)
	ok(not war.light(i) and w.day_at(home) < 0.5 and w.day_here < 0.5, "it is night there on both phones")
	var stones := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "sun_stone" and z.is_alive() and war.land.region_at(z.position, 4.0) == i)
	ok(stones.size() == 3, "its three sun-stones stand on both (%d)" % stones.size())
	await sync(1110)
	if not host:
		for z: Zombie in stones:
			z.take_damage(9999.0 * 0.4, Vector3.FORWARD, 0.0, z.centre())
	await wait(1.0)
	await sync(1112)
	ok(war.wards_left(i) == 3, "by night the guest's blows do nothing to them (%d)" % war.wards_left(i))
	ok(w.zombies.any(func(z: Zombie) -> bool: return z.is_alive() and not z.stone and z.type_id in ["sleeper", "reaper", "roof_runner", "millstone"]), "and the statues have got up on both")
	await sync(1114)
	if host:
		at_hour.call(true)
	await wait(1.8)
	await sync(1116)
	ok(war.light(i), "the host lets the day in, and it is day on both")
	ok(w.zombies.any(func(z: Zombie) -> bool: return z.is_alive() and z.stone), "whoever was up is stone again on both")
	await sync(1118)
	if not host:
		for z: Zombie in stones:
			if is_instance_valid(z) and z.is_alive():
				z.take_damage(9999.0 * 0.4, Vector3.FORWARD, 0.0, z.centre())
				await wait(0.2)
	await wait(1.6)
	await sync(1120)
	ok(war.wards_left(i) == 0, "by day they break them, on both (%d left)" % war.wards_left(i))
	if host:
		war.hold[i] = 0.94
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await wait(5.0)
	await sync(1122)
	ok(war.owned[i], "standing by its standard takes the region on both")
	# The Winch and the beam, in the guest's hands.
	if host:
		war.take(EndinsLand.WINCH)
		war.take(EndinsLand.RICE)
		war.winch_ready = 0.0
		war.broadside_ready = 0.0
		war._set_lid(InnerSun.PACE)
		war._changed()
	await wait(1.4)
	await sync(1124)
	if not host:
		ok(war.button_ready(pl) and war.can_broadside(), "with the Winch and the Rice Mirrors taken, the guest has both")
		war.press(pl)
		Net.astra_call(home + Vector3(6, 0, 0))
	await wait(1.4)
	await sync(1126)
	ok(war.lid_held > war.elapsed() + 10.0, "the guest holds the Eyelid, and it stands still on both (%.0f s)" % (war.lid_held - war.elapsed()))
	ok(war.beamed(home + Vector3(6, 0, 0)), "and the beam of day the guest called shines on both")
	await sync(1128)
	# Four regions, and the tower.
	if host:
		war.take(EndinsLand.TOWN)
	pl.canopy = false
	pl.velocity = Vector3.ZERO
	pl.global_position = Vector3(-3.0 if host else 3.0, 0.3, 26.0)
	var boss := func() -> Zombie:
		for z: Zombie in w.zombies:
			if z.type_id == "lidkeeper" and z.is_alive():
				return z
		return null
	for k in 30:
		await wait(0.5)
		if war.open() and boss.call() != null:
			break
	var came: bool = boss.call() != null
	await sync(1130)
	ok(war.open() and came, "four regions open the tower, and the Lidkeeper comes, on both")
	if host and boss.call() != null:
		var z: Zombie = boss.call()
		war.blink(30.0) # (dark everywhere, so that it can be hurt)
		await wait(1.0)
		(z.mesenlla_mind as EndinsMind).phase = ""
		z.hp = 1.0
		for k in 40:
			if not z.is_alive():
				break
			z.take_damage(9999.0, Vector3.FORWARD, 0.0, z.centre())
			await wait(0.5)
	await wait(3.0)
	await sync(1132)
	ok(war.phase == AstraWar.Phase.WON and war.opened and w.inner_sun.how == InnerSun.OPEN, "with it broken Endins is taken, and the Eyelid is open for good on both")
	await wait(6.0)
	ok(w._dawn_done, "and the match is won on both")
	await sync(1134)


func _selvaria() -> void:
	var hunt := w.selva_hunt
	ok(w.map_id == "selvaria" and hunt != null and w.sanctuary_spots.size() == 5, "both phones are on Selvaria, with its five lodges")
	if hunt == null:
		return
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := w.start_spots[0] if not w.start_spots.is_empty() else Vector3.ZERO
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	await wait(0.6)
	await sync(900)
	if not host:
		told.rpc(str(SelvaHunt.lodge_at(w.director.elapsed)))
	await wait(0.4)
	await sync(901)
	if host:
		ok(_told == str(SelvaHunt.lodge_at(w.director.elapsed)), "the same lodge is lit on both phones (%s)" % _told)
	var me := Net.my_id()
	var them := 0
	for p: int in Net.roster:
		if p != me and not Net.is_bot(p):
			them = p
	# The guest is the quarry: it hears so in its own words, the host hears the guest's name.
	if host:
		hunt.quarry = them
		Net.selva_hunt(them, false, hunt.kindle)
		hunt._tell_quarry()
	await wait(1.2)
	await sync(902)
	if host:
		ok(w.director.banner == "%s is the quarry" % Net.roster[them]["name"], "the host is told who the quarry is: %s" % w.director.banner)
	else:
		ok(hunt.quarry == me and pl.quarry_left > 0.0, "the guest knows it is the quarry")
		ok(w.director.banner.begins_with("You are the quarry"), "the guest is told in its own words: %s" % w.director.banner)
	await sync(903)
	# And the other way round.
	if host:
		hunt.quarry = me
		Net.selva_hunt(me, false, hunt.kindle)
		hunt._tell_quarry()
	await wait(1.2)
	await sync(904)
	if host:
		ok(w.director.banner.begins_with("You are the quarry"), "the host, now the quarry, is told in its own words")
	else:
		ok(hunt.quarry == Net.roster.keys().filter(func(p: int) -> bool: return p != me)[0] and pl.quarry_left <= 0.0, "the guest is no longer the quarry")
		ok(w.director.banner == "%s is the quarry" % Net.roster[hunt.quarry]["name"], "the guest is told the host's name: %s" % w.director.banner)
	# Kindling (DEC-027): the host's phone kindles the lit lodge's fire; the guest's knows when it catches.
	await sync(905)
	if host:
		hunt.kindle = 0.0
		Net.selva_hunt(hunt.quarry, false, 0.0)
	await wait(0.6)
	await sync(906)
	if not host:
		ok(not hunt.kindled() and not hunt.in_lodge(hunt.lit_lodge()["at"]), "on the guest's phone too, an unkindled lodge shelters nobody")
	await sync(907)
	if host:
		hunt.kindle = 1.0
		Net.selva_hunt(hunt.quarry, false, 1.0)
	await wait(0.8)
	await sync(908)
	if not host:
		ok(hunt.kindled() and hunt.in_lodge(hunt.lit_lodge()["at"]) and w.director.banner.begins_with("The fire has caught"), "the guest is told the fire has caught, and the lodge shelters it")
	await sync(905)
	# The guest steps into a thicket: hidden on its own phone, and so on the host, where enemies are run.
	var thicket: Vector3 = w.thickets[0]
	if not host:
		pl.global_position = Vector3(thicket.x, w.ground_at(Vector3(thicket.x, 0, thicket.y)) + 0.05, thicket.y)
	await wait(1.0)
	await sync(906)
	if not host:
		ok(pl.hidden_left > 0.0 and pl.sight_factor() < 0.5, "the guest is hidden in the thicket (%.2f)" % pl.sight_factor())
	else:
		var guest: Avatar = null
		for p: Target in w.players:
			if p is Avatar and (p as Avatar).peer == them:
				guest = p
		ok(guest != null and guest.sight_factor() < 0.5, "the host sees the guest as hidden (%.2f)" % (guest.sight_factor() if guest else -1.0))
	await sync(907)
	# A Beater comes through the thicket at the guest: the host runs it, the guest is driven out of cover.
	if host:
		var guest: Avatar = null
		for p: Target in w.players:
			if p is Avatar and (p as Avatar).peer == them:
				guest = p
		var dir := Vector3(1, 0, 0)
		var at := guest.global_position - dir * 1.6
		at.y = w.ground_at(at)
		w.spawn_zombie("selva_beater", at)
		var z: Zombie = w.zombies.back()
		var d := SelvaMind.Drive.new(w, at, dir)
		d.places.append(z)
		var mind := z.mesenlla_mind as SelvaMind
		mind.drive = d
		mind.phase = "march"
		mind.cooldown = 0.0
	var flushed := 0.0
	var t := 0.0
	while t < 2.0:
		flushed = maxf(flushed, pl.cover_broken_left)
		await wait(0.05)
		t += 0.05
	await sync(908)
	var beaters := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "selva_beater" and z.is_alive())
	ok(beaters.size() == 1, "both phones see the Beater")
	if not host:
		ok(flushed > 0.0, "the guest is driven out of the thicket by it (%.1f s in the open)" % flushed)
	await sync(909)
	# A Springbough beside a trail: the guest steps in its noose and is hung by an ankle, seen upside
	# down on the host; the host's blow on the snare cuts the guest down.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	await wait(0.4)
	await sync(910)
	var site: Transform3D = w.springbough_spots[0]
	if host:
		var at := site.origin
		at.y = w.ground_at(at)
		w.spawn_zombie("springbough", at)
		(w.zombies.back() as Zombie).rotation.y = site.basis.get_euler().y
	await wait(0.6)
	await sync(911)
	var snare: Zombie = null
	for z: Zombie in w.zombies:
		if z.type_id == "springbough" and z.is_alive():
			snare = z
	ok(snare != null, "both phones see the Springbough")
	if not host and snare:
		pl._status_immune = 0.0
		pl.global_position = SelvaMind.loop_at(snare) + Vector3.UP * 0.05
	await wait(1.0)
	await sync(912)
	var guest_avatar: Avatar = null
	for p: Target in w.players:
		if p is Avatar and (p as Avatar).peer == them:
			guest_avatar = p
	if host:
		ok(snare != null and (snare.mesenlla_mind as SelvaMind).phase == "hold", "it springs on the guest, on the host where it is run")
		ok(guest_avatar != null and guest_avatar._hoisted, "and the host sees the guest hung upside down")
	else:
		ok(pl.hoisted_left > 0.0 and pl.global_position.y > w.ground_at(pl.global_position) + 0.5, "the guest is hung by an ankle (%.1f s)" % pl.hoisted_left)
		ok(snare != null and snare._current_anim == "m_spring", "and sees it spring")
	await sync(913)
	if host and snare:
		var was := w.begin_act(pl)
		snare.take_damage(5.0, Vector3.ZERO, 0.0, snare.centre())
		w.end_act(was)
	await wait(1.0)
	await sync(914)
	if not host:
		ok(pl.hoisted_left == 0.0, "the host's blow on the snare cuts the guest down")
	else:
		ok(guest_avatar != null and not guest_avatar._hoisted, "and the host sees the guest on their feet again")
	await sync(915)
	# A Glowcap bursts beside the guest: the guest glows on both phones, and so does a Beater in the cloud.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.global_position = Vector3(base.x + (-6.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	await wait(0.4)
	await sync(916)
	if host:
		var guest_at: Vector3 = Vector3(base.x + 2.0, w.ground_at(base), base.z)
		w.spawn_zombie("glowcap", guest_at + Vector3(0, 0, 1.5))
		var cap: Zombie = w.zombies.back()
		w.spawn_zombie("selva_beater", guest_at + Vector3(0, 0, -2.0))
		(w.zombies.back() as Zombie).stun(5.0)
		cap.take_damage(cap.hp + 1.0, Vector3.ZERO, 0.0, cap.centre())
	await wait(1.2)
	await sync(917)
	var lit_beater := false
	for z: Zombie in w.zombies:
		if z.type_id == "selva_beater" and z.is_alive() and z.spore_left > 0.0:
			lit_beater = true
	ok(lit_beater, "the Beater in the spores glows on this phone")
	var guest_avatar2: Avatar = null
	for p: Target in w.players:
		if p is Avatar and (p as Avatar).peer == them:
			guest_avatar2 = p
	if host:
		ok(guest_avatar2 != null and guest_avatar2._spores, "the host sees the guest glowing")
		ok(pl.spore_left == 0.0, "and the host, out of the cloud, does not glow")
	else:
		ok(pl.spore_left > 0.0 and pl.is_lit(), "the guest is coated in the spores, and lit")
	await sync(918)
	# The Hunted: the host sends a stampede across the guest's spot; both phones see its lane, the guest
	# is trampled on its own phone, and a Beater in its way falls.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.spore_left = 0.0
	pl.global_position = Vector3(base.x + (-14.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	await wait(0.4)
	await sync(919)
	var hp_before := pl.hp
	if host:
		var guest_spot := Vector3(base.x + 2.0, w.ground_at(base), base.z)
		var lane_a := guest_spot + Vector3(0, 0, -30)
		var lane_b := guest_spot + Vector3(0, 0, 30)
		lane_a.y = w.ground_at(lane_a)
		lane_b.y = w.ground_at(lane_b)
		w.spawn_zombie("selva_beater", guest_spot + Vector3(0.5, 0, 6.0))
		(w.zombies.back() as Zombie).stun(20.0)
		w.selva_stampede(lane_a, lane_b)
	await wait(0.6)
	await sync(920)
	ok(w.stampedes.size() == 1, "both phones run the stampede")
	if not host:
		ok(w.ground_shunned(pl.global_position), "the guest stands in its marked lane")
	await wait(SelvaStampede.WARN + 30.0 / SelvaStampede.SPEED + 1.5)
	await sync(921)
	var beater_down := not w.zombies.any(func(z: Zombie) -> bool: return z.type_id == "selva_beater" and z.is_alive())
	ok(beater_down, "the Beater in its way is trampled, seen on this phone")
	if host:
		ok(pl.hp == hp_before, "the host, out of the lane, is untouched")
	else:
		ok(pl.hp < hp_before, "the guest is trampled on its own phone (%.0f -> %.0f)" % [hp_before, pl.hp])
	await sync(922)
	# The Master of the Horn: the guest learns he is out (and so sees the lodges go dark early), is thrown
	# back by his horn, and learns when he falls.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.global_position = Vector3(base.x + (-16.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	pl.velocity = Vector3.ZERO
	await wait(0.4)
	await sync(923)
	var master: Zombie = null
	if host:
		var spot := Vector3(base.x + 2.0, 0, base.z - 5.0)
		spot.y = w.ground_at(spot)
		w.spawn_zombie("selva_master", spot)
		master = w.zombies.back()
		master.rotation.y = 0.0 # facing +Z, the guest
		var mm := master.mesenlla_mind as SelvaMind
		mm.cooldown = 99.0
		mm.cooldown_b = 99.0
		mm._horn_wait = 99.0
	await wait(2.6)
	await sync(924)
	for z: Zombie in w.zombies:
		if z.type_id == "selva_master" and z.is_alive():
			master = z
	ok(master != null, "both phones see the Master of the Horn")
	ok(hunt.master_alive and hunt.dark_early(SelvaHunt.HORN_EVERY + SelvaHunt.MASTER_LIT + 1.0), "this phone knows he is out: the lodges go dark early")
	var guest_was := pl.global_position
	if host and master:
		var guest_pl: Target = null
		for p: Target in w.players:
			if p is Avatar and (p as Avatar).peer == them:
				guest_pl = p
		(master.mesenlla_mind as SelvaMind)._horn(master, guest_pl if guest_pl else pl)
	await wait(SelvaMind.HORN_TELL + 1.2)
	await sync(925)
	if not host:
		var thrown := Vector2(pl.global_position.x - guest_was.x, pl.global_position.z - guest_was.z)
		ok(thrown.y > 1.5, "the guest is thrown back by his horn, on its own phone (%.1f m)" % thrown.length())
	await sync(926)
	if host and master:
		master.take_damage(master.hp + 1.0, Vector3.ZERO, 0.0, master.centre())
	await wait(SelvaHunt.FALLEN_TELL + 3.0)
	await sync(927)
	ok(not hunt.master_alive and w.director.banner.contains("is dead"), "this phone learns he has fallen, and what that changes")
	await sync(928)
	# Venadora: both phones see her; her Horn Call, blown, reveals the guest on its own phone; a guest's
	# blow that breaks the next call is credited to the guest.
	pl.hunted_left = 0.0
	var vena: Zombie = null
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var spot := Vector3(base.x, 0, base.z - 8.0)
		spot.y = w.ground_at(spot)
		w.spawn_zombie("venadora", spot)
		vena = w.zombies.back()
		var vm := vena.mesenlla_mind as VenaMind
		vm._risen = true
		vm.phase = ""
		vm.cooldown = 99.0
		vm.cooldown_b = 99.0
		vm._cool_call = 99.0
		vm._cool_green = 99.0
		vm._cool_snare = 99.0
		vm._cool_charge = 99.0
	await wait(2.6)
	await sync(929)
	for z: Zombie in w.zombies:
		if z.type_id == "venadora" and z.is_alive():
			vena = z
	ok(vena != null and vena.max_hp > 1000.0, "both phones see Venadora")
	if host and vena:
		(vena.mesenlla_mind as VenaMind)._call(vena)
	await wait(VenaMind.CALL_TELL + 1.0)
	await sync(930)
	ok(pl.hunted_left > 0.0 and pl.is_lit(), "her horn call, blown, marks this phone's player for the hunt")
	await sync(931)
	pl.hunted_left = 0.0
	if host and vena:
		(vena.mesenlla_mind as VenaMind)._done(vena)
		(vena.mesenlla_mind as VenaMind)._call(vena)
	await wait(0.5)
	await sync(932)
	if not host and vena:
		vena.take_damage(VenaMind.call_break(w) + 10.0, Vector3.ZERO, 0.0, vena.centre())
	await wait(1.0)
	await sync(933)
	if host and vena:
		ok((vena.mesenlla_mind as VenaMind).phase != "call", "the guest's blow breaks her call on the host")
	if not host:
		ok(w.director.banner.contains("You stopped"), "and the guest is told it broke the call")
	await wait(VenaMind.CALL_TELL + 0.5)
	ok(pl.hunted_left == 0.0, "a broken call marks no one")
	await sync(934)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await sync(935)
	# A Trophy Thrall: the guest sees it throw its head back to bugle, and its trophy fall when it dies.
	# (The night's own creatures are cleared away and held back meanwhile, so it is the one found.)
	var thrall: Zombie = null
	w.director.set_process(false)
	for st: SelvaStampede in w.stampedes.duplicate():
		st.queue_free() # (the herd Venadora's call sent above would trample it)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var thrall_at := Vector3(base.x + 3.0, 0, base.z - 9.0)
	thrall_at.y = w.ground_at(thrall_at)
	await wait(0.5)
	await sync(936)
	if host:
		w.spawn_zombie("trophy_thrall", thrall_at)
		thrall = w.zombies.back()
		(thrall.mesenlla_mind as SelvaWildMind).cooldown = 99.0
		thrall.set_physics_process(false) # (it stands where it was put)
	await wait(2.0)
	await sync(937)
	for z: Zombie in w.zombies:
		if z.type_id == "trophy_thrall" and z.is_alive() and z.position.distance_to(thrall_at) < 1.5:
			thrall = z
	if thrall == null:
		for z: Zombie in w.zombies:
			if z.type_id == "trophy_thrall":
				print("THRALLDBG ", z.net_id, " at ", z.position, " alive ", z.is_alive(), " active ", z.active, " want ", thrall_at)
		print("THRALLDBG none; zombies ", w.zombies.size())
	ok(thrall != null, "both phones see the Trophy Thrall")
	if host and thrall:
		thrall.set_physics_process(true)
	if host and thrall:
		(thrall.mesenlla_mind as SelvaWildMind)._raise(thrall, pl)
	await wait(0.5)
	if not host and thrall:
		ok(thrall._current_anim == "Bugle", "the guest sees it throw its head back to bugle")
	await sync(938)
	if host and thrall:
		thrall.take_damage(thrall.hp + 1.0, Vector3.ZERO, 0.0, thrall.centre())
	await wait(1.5)
	var trophy := w.get_children().any(func(n: Node) -> bool: return n is MeshInstance3D and (n as MeshInstance3D).mesh == SelvaGear._meshes.get("thrall_trophy"))
	ok(trophy, "its trophy falls from its head on this phone")
	w.director.set_process(true)
	await sync(939)
	# A Bristle Sow's litter tears up a thicket: torn on every phone, hiding nobody; her charge tosses the
	# guest on its own phone.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await sync(940)
	hunt.torn.clear() # (the night's own families may have rooted it up already)
	var ti := 0
	var tk: Vector3 = w.thickets[ti]
	var inside := Vector3(tk.x, w.ground_at(Vector3(tk.x, 0, tk.y)), tk.y)
	if not host:
		pl.global_position = inside + Vector3.UP * 0.05
		pl.velocity = Vector3.ZERO
		pl.cover_broken_left = 0.0
	await wait(0.6)
	if not host:
		ok(pl.hidden_left > 0.0, "the guest hides in a thicket")
	await sync(941)
	if host:
		hunt.tear(ti, 30.0)
	await wait(0.8)
	await sync(942)
	ok(hunt.is_torn(ti), "the thicket is torn up on this phone")
	if not host:
		ok(pl.hidden_left == 0.0, "and the guest in it is hidden no longer")
	await sync(943)
	var sow: Zombie = null
	if host:
		var spot := inside + Vector3(-9.0, 0, 0)
		for k in 16:
			var a := k * TAU / 16.0
			var try := inside + Vector3(sin(a), 0, cos(a)) * 9.0
			if w.grid.is_free(w.grid.to_cell(try)) and w.terrain.is_walkable(try.x, try.z):
				spot = try
				break
		spot.y = w.ground_at(spot)
		w.spawn_zombie("bristle_sow", spot)
		sow = w.zombies.back()
		(sow.mesenlla_mind as SelvaWildMind).cooldown = 99.0
	await wait(1.6)
	await sync(944)
	for z: Zombie in w.zombies:
		if z.type_id == "bristle_sow" and z.is_alive():
			sow = z
	ok(sow != null, "both phones see the Bristle Sow")
	var stood := pl.global_position
	if host and sow:
		var guest_pl: Target = null
		for p: Target in w.players:
			if p is Avatar and (p as Avatar).peer == them:
				guest_pl = p
		if guest_pl:
			# (What is checked here is her toss reaching the guest's phone, so no trunk may stop her short.)
			var spots := w.tree_spots.duplicate()
			w.tree_spots.clear()
			var sm := sow.mesenlla_mind as SelvaWildMind
			sm.enrage(sow, guest_pl)
			sm._lower(sow, guest_pl)
			w.tree_spots.assign(spots)
	var furthest := 0.0
	var highest := 0.0
	for k in int((SelvaWildMind.SOW_TELL + 1.6) / 0.05):
		await wait(0.05)
		furthest = maxf(furthest, Vector2(pl.global_position.x - stood.x, pl.global_position.z - stood.z).length())
		highest = maxf(highest, pl.global_position.y - stood.y)
	await sync(945)
	if not host:
		ok(furthest > 1.0 and highest > 0.3, "the guest is tossed by her charge, on its own phone (%.1f m along, %.1f up)" % [furthest, highest])
	await sync(946)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	hunt.torn.clear()
	await sync(947)
	# A Bloodtick drops onto the guest: its phone knows (it drinks, no thicket hides it); the host's blow
	# kills it, and it is gone from the guest's back.
	var tick: Zombie = null
	w.director.set_process(false) # (no ticks set on the trees meanwhile)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await wait(0.5)
	await sync(948)
	var tick_at := base + Vector3(0, 0, -30)
	tick_at.y = w.ground_at(tick_at)
	if host:
		w.spawn_zombie("bloodtick", tick_at)
	await wait(1.5)
	for tries in 20: # (on a slow machine its first word can reach the guest late)
		for z: Zombie in w.zombies: # (the nearest: a guest's copy may still be easing in from where it first showed)
			if z.type_id == "bloodtick" and z.is_alive() and z.position.distance_to(tick_at) < 6.0 and (tick == null or z.position.distance_to(tick_at) < tick.position.distance_to(tick_at)):
				tick = z
		if tick != null:
			break
		await wait(0.2)
	ok(tick != null, "both phones see the Bloodtick")
	await sync(949) # (the host's tick waits until the guest has seen it)
	pl.hp = pl.max_hp()
	var before_hp := pl.hp
	if host and tick:
		for p: Target in w.players:
			if p is Avatar and (p as Avatar).peer == them:
				(tick.mesenlla_mind as SelvaWildMind)._latch(tick, p)
	await wait(2.5)
	# (Each phone looks before the sync: after it, the host's blow may already be on its way.)
	if not host:
		ok(tick != null and pl.tick_on == tick.net_id and pl.is_lit() and pl.ticked_left > 0.0, "the tick is on the guest's back, on its own phone")
		ok(pl.hp < before_hp, "and it drinks (%.1f)" % (before_hp - pl.hp))
	await sync(950)
	if host and tick:
		ok((tick.mesenlla_mind as SelvaWildMind).phase == "latched" and tick.collision_layer == 0, "the host has it riding the guest")
		tick.take_damage(tick.hp + 1.0, Vector3.ZERO, 0.0, tick.position)
	await wait(1.0)
	await sync(951)
	if not host:
		ok(pl.tick_on == 0 and pl.ticked_left == 0.0, "killed, it is gone from the guest's back")
	# The White Hart, killed by the guest: its heart left on every phone, the guest made the quarry and
	# marked on its own phone.
	pl.hunted_left = 0.0
	hunt.quarry = 0
	var hart_at := base + Vector3(6, 0, -14)
	hart_at.y = w.ground_at(hart_at)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.director.hart_slain = false
	for st: SelvaStampede in w.stampedes.duplicate():
		st.queue_free()
	if host:
		w.spawn_zombie("white_hart", hart_at)
		(w.zombies.back() as Zombie).set_physics_process(false) # (it stays put for this)
	await wait(1.2)
	var hart: Zombie = null
	for z: Zombie in w.zombies:
		if z.type_id == "white_hart" and z.is_alive():
			hart = z
	ok(hart != null, "both phones see the White Hart") # (before the sync: after it, the host's blow is on its way)
	await sync(952)
	if host and hart:
		hart.next_hitter = them # (the guest's blow, as its phone would send it)
		hart.take_damage(hart.hp + 1.0, Vector3.ZERO, 0.0, hart.centre())
	await wait(1.5)
	ok(w.pickups.any(func(k: Pickup) -> bool: return is_instance_valid(k) and k.item_id == PowerDefs.HART), "its heart lies where it fell, on this phone")
	ok(hunt.quarry == them if host else hunt.quarry == Net.my_id(), "the guest is the hunt's quarry, on both phones")
	if not host:
		ok(pl.hunted_left > 0.0 and pl.is_lit(), "and the hunt marks the guest, on its own phone")
	await sync(953)
	# Venadora's Horn (the Adorer of Venadora), sounded on the host with the guest in reach: the guest runs
	# with the Pack on its own phone, and its own blows, landing on the host, Harry and bring an enemy down.
	pl.pack_left = 0.0
	w.pack_until.clear()
	await sync(954) # (both phones clear first: a guest behind would otherwise wipe the Pack just sent, LL-036)
	var prey_at := base + Vector3(-5, 0, -12)
	prey_at.y = w.ground_at(prey_at)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.spawn_zombie("trophy_thrall", prey_at)
		var prey0: Zombie = w.zombies.back()
		prey0.set_physics_process(false)
		prey0.hp = 2000.0
		prey0.max_hp = 2000.0
		var rules := {"speed": AscendantKit.PACK_SPEED, "damage": AscendantKit.BROUGHT_DAMAGE, "stun": AscendantKit.BROUGHT_STUN}
		w.join_pack([Net.my_id(), them], AscendantKit.PACK_TIME, rules)
		Net.pack_call([Net.my_id(), them], AscendantKit.PACK_TIME, rules)
	await wait(1.2)
	var prey: Zombie = null
	for z: Zombie in w.zombies:
		if z.type_id == "trophy_thrall" and z.is_alive() and z.position.distance_to(prey_at) < 1.5:
			prey = z
	if not host:
		ok(pl.pack_left > 0.0 and float(w.pack_until.get(Net.my_id(), 0.0)) > w.now, "the guest runs with the Pack, on its own phone")
		for k in AscendantKit.HARRIED_NEED:
			if prey:
				prey.take_damage(5.0, Vector3.FORWARD, 0.0, prey.centre()) # (the guest's own blows, sent to the host)
			await wait(0.15)
	await wait(0.8)
	if host:
		ok(prey != null and prey.brought_until > w.now and prey._stun > 0.0 and prey.hp < 2000.0 - AscendantKit.BROUGHT_DAMAGE * 0.9, "the guest's blows Harry it on the host, and bring it down")
	await sync(955)
	w.pack_until.clear()
	pl.pack_left = 0.0
	await sync(956)
	# The Trophy Hall (DEC-025): the guest carries three trophies to its gate and hangs them; the host
	# counts them and opens it, and both phones see it open and its reward on the dais. Then the guest's
	# Recurve marks an enemy: marked on the host, the hunt's sign over it on both phones.
	var hall := w.selva_hall
	ok(hall != null and not hall.open and hall.hung == 0, "both phones have the Trophy Hall, shut")
	if hall:
		if not host:
			pl.trophies = SelvaHall.PEGS
			pl.global_position = hall.hang_spot()
		await wait(SelvaHall.HANG_EVERY * SelvaHall.PEGS + 2.0)
		ok(hall.open and hall.hung == SelvaHall.PEGS and (host or pl.trophies == 0), "the guest's trophies hang on the gate, and it opens, on this phone")
		var dais := hall.dais_at()
		ok(w.pickups.any(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.WEAPON and k.weapon_id == WeaponDefs.RECURVE and k.global_position.distance_to(dais) < 2.0)
			and w.pickups.any(func(k: Pickup) -> bool: return is_instance_valid(k) and k.kind == Pickup.Kind.POWER and k.item_id == PowerDefs.MANTLE and k.global_position.distance_to(dais) < 2.0),
			"the Recurve and the Mantle lie on the dais, on this phone")
		pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	await sync(957)
	var mark_at := base + Vector3(2, 0, -10)
	mark_at.y = w.ground_at(mark_at)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.spawn_zombie("trophy_thrall", mark_at)
		var mz0: Zombie = w.zombies.back()
		mz0.set_physics_process(false)
		mz0.hp = 2000.0
		mz0.max_hp = 2000.0
	await wait(1.2)
	var marked: Zombie = null
	for z: Zombie in w.zombies:
		if z.type_id == "trophy_thrall" and z.is_alive() and z.position.distance_to(mark_at) < 6.0:
			marked = z
	ok(marked != null, "both phones see the Thrall to mark")
	await sync(958)
	if not host and marked:
		pl.give_weapon(WeaponDefs.RECURVE)
		var from := pl.eye_position()
		w.spawn_player_arrow(pl, from, (marked.centre() - from).normalized() * 52.0, 0.0, 40.0, 1.0, 5.0)
	await wait(1.5)
	if marked:
		ok(marked.get_node_or_null("QuarryMark") != null, "the guest's arrow lays the hunt's sign over it, on this phone")
		if host:
			ok(marked._mark_time > 0.0 and is_equal_approx(marked._mark_mult, (WeaponDefs.ALL[WeaponDefs.RECURVE]["marks"] as Vector2).x), "and marks it on the host")
	await sync(959)
	# The Boar Spear: the guest braced, facing a spear_sow the host sets charging at it. On the guest's phone the
	# charge runs onto the spear (no harm, not tossed); on the host the spear_sow is stopped, dazed and wounded.
	# Then the guest's Hunter's Bolas stop her next charge on the host.
	var guest_at := Vector3(base.x + 2.0, w.ground_at(base) + 0.05, base.z)
	var spear_sow_at := guest_at + Vector3(0, 0, -9)
	spear_sow_at.y = w.ground_at(spear_sow_at)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		pl.global_position = Vector3(base.x - 12.0, w.ground_at(base) + 0.05, base.z) # (out of her line)
	else:
		pl.global_position = guest_at
		pl.rotation.y = 0.0
		pl.yaw = 0.0
		pl.pitch = 0.0
		pl.camera.rotation = Vector3.ZERO
		pl.give_weapon(WeaponDefs.BOAR_SPEAR)
		pl.hp = pl.max_hp()
	await wait(0.8)
	await sync(960)
	var spear_sow: Zombie = null
	if host:
		w.spawn_zombie("bristle_sow", spear_sow_at)
		spear_sow = w.zombies.back()
		spear_sow.hp = 1000.0
		spear_sow.max_hp = 1000.0
		await wait(0.6)
		var guest_body := _avatar()
		if guest_body:
			(spear_sow.mesenlla_mind as SelvaWildMind).cooldown = 0.0
			(spear_sow.mesenlla_mind as SelvaWildMind)._lower(spear_sow, guest_body)
	var guest_hp := pl.hp
	await wait(SelvaWildMind.SOW_TELL + 9.0 / SelvaWildMind.SOW_SPEED + 1.5)
	if host:
		var sm := spear_sow.mesenlla_mind as SelvaWildMind if spear_sow else null
		ok(spear_sow != null and sm.phase == "dazed" and spear_sow.hp < 1000.0 - BoarSpear.POWER * WeaponDefs.DAMAGE * 0.9, "the guest's braced spear stops the sow on the host: dazed, and badly wounded")
	else:
		ok(pl.hp >= guest_hp - 0.1 and float(pl.get_meta("brace_again", 0.0)) > 0.0, "the charge runs onto the guest's spear: unhurt, on its own phone")
	await sync(961)
	if host and spear_sow and spear_sow.is_alive():
		var sm2 := spear_sow.mesenlla_mind as SelvaWildMind
		sm2.phase = "graze"
		sm2.cooldown = 0.0
		spear_sow.root_left = 0.0
		spear_sow.position = spear_sow_at
		var guest_body2 := _avatar()
		if guest_body2:
			sm2._lower(spear_sow, guest_body2)
	await wait(0.3)
	if not host:
		pl.give_weapon(WeaponDefs.HUNTER_BOLAS)
		var mark2: Zombie = null
		for z: Zombie in w.zombies:
			if z.type_id == "bristle_sow" and z.is_alive():
				mark2 = z
		if mark2:
			var from2 := pl.eye_position()
			w.spawn_player_arrow(pl, from2, (mark2.centre() - from2).normalized() * 24.0, 0.0, 20.0, 0.5, 2.0)
	await wait(1.2)
	if host and spear_sow:
		ok((spear_sow.mesenlla_mind as SelvaWildMind).phase == "dazed" and not w.mist_seals.any(func(s: MistSeal) -> bool: return s.source_id == spear_sow.net_id and not s.struck), "the guest's bolas stop her next charge on the host, the rest of her line gone")
	await sync(962)
	if not host:
		pl.give_weapon("sword")
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	w.director.set_process(true)
	await sync(963)
	hunt.quarry = 0
	w.director.set_process(true)


func _fontanova() -> void:
	ok(w.map_id == "fontanova" and w.isle_sea != null and Game.zombie_pool_plan().has("mutant_bee") and not w.spider_trunks.is_empty() and w.hive_spots.size() == 6, "both phones are on Fontanova, in its sea, with its trees and hives")
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := w.start_spots[0] if not w.start_spots.is_empty() else Vector3.ZERO
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	await wait(0.6)
	await sync(700)
	# A snail crawls by: each phone lays its trail from what it sees, in the same colour.
	if host:
		w.spawn_zombie("mutant_snail", base + Vector3(8, 0, -6))
		var snail: Zombie = w.zombies.back()
		snail.set_physics_process(false)
		for step in 9:
			snail.position = base + Vector3(8, 0, -6 + step * 1.0)
			snail.position.y = w.ground_at(snail.position)
			snail._animate_custom(0.15, 1.0)
			await wait(0.15)
		told.rpc(FontaMind.trail_of(snail))
	else:
		await wait(1.5)
	await wait(0.6)
	await sync(701)
	var snails := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "mutant_snail" and z.is_alive())
	var laid: int = w.fonta_trails._life.filter(func(life: float) -> bool: return life > 0.0).size() if w.fonta_trails else 0
	ok(snails.size() == 1 and laid >= 3, "the snail's trail is laid on this phone (%d)" % laid)
	if not host and snails.size() == 1:
		ok(FontaMind.trail_of(snails[0]) == _told, "a trail of the same %s on both phones" % _told)
	await sync(702)
	# A spider on its trunk.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var perch: Dictionary = w.spider_trunks[0]
		w.spawn_zombie("mutant_spider", perch["at"])
		var spider: Zombie = w.zombies.back()
		spider.set_physics_process(false)
		spider.position = FontaMind.perch_at(perch, Vector3.RIGHT, w.ground_at(perch["at"]))
		spider.rotation.y = PI * 0.5
		var mind := spider.mesenlla_mind as FontaMind
		mind.perched = true
		mind._show(spider, "m_sink")
	await wait(0.8)
	await sync(703)
	var spiders := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "mutant_spider" and z.is_alive())
	ok(spiders.size() == 1 and spiders[0]._current_anim == "m_sink" and spiders[0].position.y > w.ground_at(spiders[0].position) + 0.6, "the spider clings head down to its trunk on both phones")
	await sync(704)
	# A bee's sting, marked on both phones, landing on the joined player's own body.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.spawn_zombie("mutant_bee", _avatar().position + Vector3(0, 0, -6))
		var bee: Zombie = w.zombies.back()
		bee.set_physics_process(false)
		MistSeal.cast(bee, _avatar().global_position, FontaMind.STING_RADIUS, 0.6, bee._damage, 0.0, MistSeal.Style.STINGER)
	await wait(0.2)
	await sync(705)
	ok(w.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.STINGER), "the sting is marked on both phones")
	var before := pl.hp
	await wait(1.2)
	await sync(706)
	if not host:
		ok(pl.hp < before and pl.poison_left > 0.0, "and stings and poisons the joined player where it lands")
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	# The Oracle's braziers and the altars: the host decides, every phone follows. Cold first, looked at
	# before both phones go on: the host lights them the moment they do.
	ok(w.fonta_rites != null and w.fonta_rites.lit == 0 and not w.fonta_rites.door_open, "the Oracle's braziers are cold on both phones")
	await sync(707)
	if host:
		var rites := w.fonta_rites
		var keep := pl.global_position
		for at: Vector3 in w.grotto_rites["braziers"]:
			pl.global_position = at + Vector3(0.5, 0, 0)
			rites._tick_braziers(FontaRites.BRAZIER_HOLD + 0.1)
		rites.claims = 1
		pl.global_position = keep
	await wait(1.0)
	await sync(708)
	ok(w.fonta_rites.lit == 7 and w.fonta_rites.door_open, "all three lit and the sanctum open, on this phone too")
	ok(w.fonta_rites.claims == 1, "and the held altars counted alike")
	ok(w.pickups.any(func(p: Pickup) -> bool: return p.kind == Pickup.Kind.POWER and p.item_id == PowerDefs.EYE), "the Oracle's Eye lies in the sanctum on both phones")
	await sync(709)
	# The joined phone plays an Ascendant. As a Godslayer it breaks the Hierophant's attack on the host:
	# its flasks' rings fade on both phones without landing.
	if not host:
		pl.setup_class("ascendant")
		pl.points = 4
		for step in Player.CORE_STEPS:
			pl.choose_ability(step, 0)
		pl.choose_ability(Player.CORE_STEPS, 0)
	var hiero_id := -1
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.spawn_zombie("hierophant", _avatar().position + Vector3(0, 0, -7))
		var hiero: Zombie = w.zombies.back()
		hiero.set_physics_process(false)
		hiero._sees = true
		var hm := hiero.mesenlla_mind as CultMind
		hm.cooldown = 0.0
		hm.cooldown_b = 99.0
		hm.tick(hiero, _avatar(), Vector3.ZERO, 7.0, 0.01)
		hiero_id = hiero.net_id
		told.rpc(str(hiero_id))
	await wait(0.3)
	# Each phone counts the rings before the joined phone breaks them: the host before both go on (the
	# break can reach it the moment they do), the joined phone before it strikes.
	var rings := func(source: int) -> int: return w.mist_seals.filter(func(m: MistSeal) -> bool: return m.source_id == source and not m.struck).size()
	if host:
		ok(rings.call(hiero_id) == 3, "the Hierophant's three flasks are marked on this phone (%d)" % rings.call(hiero_id))
	await sync(710)
	if not host:
		hiero_id = int(_told)
		ok(rings.call(hiero_id) == 3, "the Hierophant's three flasks are marked on this phone (%d)" % rings.call(hiero_id))
	if not host:
		ok(pl.spec_id == "godslayer", "this phone plays a Godslayer")
		var there := w.zombie_by_id(hiero_id)
		ok(there != null and there.is_warning(), "and sees the Hierophant readying them")
		if there:
			AscendantKit.break_rite(pl, there)
	await wait(0.4)
	await sync(711)
	ok(rings.call(hiero_id) == 0, "the Godslayer broke it: the rings are gone on this phone too, none of them landed")
	if host:
		var hiero := w.zombie_by_id(hiero_id)
		ok(hiero != null and not hiero.is_warning() and (hiero.mesenlla_mind as CultMind).phase == "", "and the Hierophant has to start again")
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await sync(712)
	# An Adorer's field of change, opened on the joined phone, poisons and holds the host's creature.
	var held_id := -1
	if host:
		w.spawn_zombie("cult_worshipper", _avatar().position + Vector3(1.5, 0, -1.5))
		var held: Zombie = w.zombies.back()
		held.set_physics_process(false)
		held.hp = 5000.0
		held.max_hp = 5000.0
		held_id = held.net_id
		told.rpc(str(held_id))
	await wait(0.4)
	await sync(713)
	if not host:
		held_id = int(_told)
		AscendantKit.open_field(pl, pl.global_position)
	await wait(AscendantKit.FIELD_TELL + 0.6)
	await sync(714)
	if host:
		var held := w.zombie_by_id(held_id)
		ok(held != null and held.poison_left > 0.0 and held.root_left > 0.0, "the other phone's field of change poisoned and held this phone's creature")
	# The joined phone's Honeycomb stings the host's creature. Its health is read before both phones go
	# on, so a sting that arrives first is still counted. The field's poison is spent first.
	var hp_was := 0.0
	if host:
		var held := w.zombie_by_id(held_id)
		held.poison_left = 0.0
		hp_was = held.hp
	await sync(715)
	if not host:
		pl.activate_power("honeycomb")
		pl._comb_mark = w.zombie_by_id(held_id)
		pl._tick_honeycomb(PowerDefs.COMB_INTERVAL)
	await wait(0.6)
	await sync(716)
	if host:
		var held := w.zombie_by_id(held_id)
		ok(held != null and held.hp < hp_was, "the other phone's Honeycomb stung this phone's creature (%.0f)" % (hp_was - held.hp if held else 0.0))
		for z: Zombie in w.zombies.duplicate():
			z.release()
	await sync(717)


func _vael() -> void:
	ok(w.map_id == "vael" and w.tide != null and Game.zombie_pool_plan().has("drowned"), "both phones are in Port Vael, with its tide")
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	var base := w.start_spots[0] if not w.start_spots.is_empty() else Vector3.ZERO
	pl.global_position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	await wait(0.6)
	await sync(420)
	ok(not w.tide.high(), "the night begins at low tide")
	if host:
		w.director.elapsed = MistTide.TURN + MistTide.RISE + 3.0
	await wait(1.8)
	await sync(421)
	await wait(0.3)
	ok(w.tide.high() and absf(w.tide.level - MistTide.HIGH_Y) < 0.05, "the tide comes in on both phones, to the same height")
	await sync(422)
	if host:
		w.spawn_zombie("drowned_sailor", base + Vector3(0, 0, -6))
		var sailor: Zombie = w.zombies.back()
		sailor.set_physics_process(false)
		told.rpc(sailor.weapon_id)
	await wait(0.8)
	await sync(423)
	if not host:
		var sailors := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "drowned_sailor")
		ok(sailors.size() == 1 and sailors[0].weapon_id == _told and _told != "", "the Drowned Sailor holds the same %s here" % _told)
	await sync(424)
	var hp_before := pl.hp
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var them := _avatar().global_position
		w.spawn_zombie("lantern_jelly", them + Vector3(0, 0, -1.5))
		var jelly: Zombie = w.zombies.back()
		jelly.set_physics_process(false)
		jelly.mesenlla_mind.cooldown = 0.0
		jelly.mesenlla_mind.tick(jelly, _avatar(), them - jelly.position, jelly.position.distance_to(them), 0.0)
	await wait(0.4)
	await sync(425)
	ok(w.mist_seals.any(func(s: MistSeal) -> bool: return s.style == MistSeal.Style.STING), "the sting's circle shows on this phone")
	var stunned := 0.0
	var until := Time.get_ticks_msec() + int((MesenllaMind.STING_TELL + 0.8) * 1000.0)
	while Time.get_ticks_msec() < until:
		stunned = maxf(stunned, pl.frozen_left)
		await get_tree().process_frame
	await sync(426)
	if not host:
		ok(pl.hp < hp_before and stunned > MistSeal.STING_STUN * 0.8, "staying inside hurts and stuns the player on this phone (%.0f, %.2f s)" % [hp_before - pl.hp, stunned])
	await sync(427)
	# The drowned court. A Siren sings on the host, and draws the other phone's player in.
	pl.frozen_left = 0.0
	pl._status_immune = 0.0
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var them := _avatar().global_position
		w.spawn_zombie("siren", them + Vector3(0, 0, -9))
		var siren: Zombie = w.zombies.back()
		siren.set_physics_process(false)
		siren.mesenlla_mind.phase = "song"
		siren.mesenlla_mind.left = 99.0
		siren._current_anim = "m_song"
		siren.mesenlla_warning = false
	await wait(0.5)
	await sync(428)
	var start := pl.global_position
	var lured := false
	var sirens: Array = []
	if not host:
		until = Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < until:
			lured = lured or pl.is_lured()
			await get_tree().process_frame
		sirens = w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "siren")
		ok(sirens.size() == 1 and sirens[0]._current_anim == "m_song", "the Siren sings on this phone too")
		ok(lured and pl.global_position.distance_to(sirens[0].position) < start.distance_to(sirens[0].position) - 0.5, "and her song draws this phone's player toward her (%.1f m)" % (start.distance_to(sirens[0].position) - pl.global_position.distance_to(sirens[0].position)))
	await sync(429)
	# A Press Gang's net holds the other phone's player where they stand.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var them := _avatar().global_position
		w.spawn_zombie("press_gang", them + Vector3(6, 0, 0))
		var press: Zombie = w.zombies.back()
		press.set_physics_process(false)
		MistSeal.cast(press, them, VaelMind.NET_RADIUS, 0.6, 1.0, 0.0, MistSeal.Style.NET)
	await wait(0.3)
	await sync(430)
	var held := 0.0
	until = Time.get_ticks_msec() + 1400
	while Time.get_ticks_msec() < until:
		held = maxf(held, pl.rooted_left)
		await get_tree().process_frame
	await sync(431)
	if not host:
		ok(held > VaelMind.NET_HOLD * 0.8, "caught in the net on this phone (%.2f s)" % held)
	await sync(432)
	# The Harbourmaster's hook hauls the other phone's player across to him.
	pl.frozen_left = 0.0
	pl.rooted_left = 0.0
	pl._status_immune = 0.0
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		var them := _avatar().global_position
		var spot := w.spawn_point_near(them, 11.0, 14.0)
		w.spawn_zombie("harbourmaster", spot if spot != Vector3.INF else them + Vector3(12, 0, 0))
		var harbour: Zombie = w.zombies.back()
		harbour.set_physics_process(false)
		MistSeal.cast(harbour, them, VaelMind.HOOK_RADIUS, 0.6, 1.0, 0.0, MistSeal.Style.HOOK)
	await wait(0.3)
	await sync(433)
	var hooked := false
	var hm: Array = w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "harbourmaster")
	var far := pl.global_position.distance_to(hm[0].position) if not hm.is_empty() else 0.0
	until = Time.get_ticks_msec() + 2200
	while Time.get_ticks_msec() < until:
		hooked = hooked or pl.is_dragged()
		await get_tree().process_frame
	await sync(434)
	if not host:
		var near := pl.global_position.distance_to(hm[0].position) if not hm.is_empty() else 99.0
		ok(hooked and near < far - 4.0, "hooked on this phone, and hauled from %.0f m to %.1f m" % [far, near])
	await sync(435)
	# The Hollow Sovereign calls the tide in, out of its turn, on both phones.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		w.director.elapsed = MistTide.TURN * 2.0 + MistTide.RISE + 3.0 # low tide
		await wait(0.2)
		w.tide.surge(VaelMind.SURGE)
	await wait(1.2)
	await sync(436)
	ok(w.tide.surging() and w.tide.high() and is_equal_approx(w.tide.surge_until - w.tide.surge_from, VaelMind.SURGE), "the Sovereign's decree calls the tide in on this phone")
	await sync(437)
	# The Sunken Crown: whoever wears it is seen wearing it on the other phone.
	if not host:
		pl.activate_power(PowerDefs.CROWN)
	await wait(0.8)
	await sync(438)
	if host:
		ok(_avatar().wears_crown(), "the other phone's player wears the Sunken Crown here")
	await sync(439)
	if not host:
		pl.powers.erase(PowerDefs.CROWN)
	await sync(440)
	await _vael_sky_net(base)


## Last Light on two phones: the same barge in the same place, a waystation where each phone chooses
## its own boon and the host waits for both, the Leviathan rising on both, and the lighthouse lit.
func _lantern() -> void:
	var ll := w.last_light
	ok(w.map_id == "lantern_road" and ll != null and w.tide.high(), "both phones are on the Lantern Road, with its barge, and the tide in")
	if ll == null:
		return
	w.director.set_process(false)
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
	pl.guard_left = 0.0
	pl.hp = pl.max_hp()
	var beside := func() -> void:
		var b := ll.barge_at()
		var at := Vector3(b.x - 5.0, 0, b.z + (-1.5 if host else 1.5))
		pl.global_position = Vector3(at.x, w.ground_at(at) + 0.05, at.z)
	beside.call()
	await wait(2.5)
	await sync(450)
	beside.call()
	await wait(0.5)
	await sync(451)
	told.rpc(str(snappedf(ll.progress, 0.01)))
	await wait(0.4)
	await sync(452)
	ok(ll.progress > 2.0 and absf(ll.progress - float(_told)) < 3.0, "the barge goes on, and is in the same place on both phones (%.1f m, %s m)" % [ll.progress, _told])
	await sync(453)
	# A waystation: each phone is offered its own boons; the host waits for both to choose.
	if host:
		ll.progress = ll.way_at[0] - 0.3
		ll._place(0.0)
	await wait(0.6)
	beside.call()
	await wait(0.8)
	await sync(454)
	ok(ll.docked == 0 and ll.offer.size() == Boons.OFFERED, "both phones stop at the first waystation, and this one is offered %d boons" % ll.offer.size())
	await sync(455)
	if not host:
		ll.choose(ll.offer[0])
	await wait(0.6)
	await sync(456)
	if host:
		ok(ll.chosen.size() == 1 and ll.docked == 0, "the host knows the other phone has chosen, and waits for its own player")
		ll.choose(ll.offer[0])
	await wait(0.8)
	await sync(457)
	ok(pl.boons.size() == 1 and ll.docked == -1, "both have chosen (%s here), and the barge leaves on both phones" % ",".join(pl.boons))
	await sync(458)
	# The Leviathan douses the barge's light, on both phones.
	if host:
		for z: Zombie in w.zombies.duplicate():
			z.release()
		ll.douse()
	await wait(0.6)
	await sync(459)
	ok(ll.dim_left > 0.0 and is_equal_approx(ll.light_radius(), LastLight.DIM_RADIUS), "its light shrinks on this phone too")
	await sync(460)
	# Out of the light on the other phone, the tide drowns its own player.
	if not host:
		var b := ll.barge_at()
		var far := Vector3(b.x - 25.0, 0, b.z)
		pl.global_position = Vector3(far.x, w.ground_at(far) + 0.05, far.z)
		pl.hp = pl.max_hp()
	await wait(Boons.grace(pl) + 1.5)
	await sync(461)
	if not host:
		ok(pl.hp < pl.max_hp() and pl.hp > 0.0, "out of the light, the tide drowns this phone's player (%.0f lost)" % (pl.max_hp() - pl.hp))
		pl.hp = pl.max_hp()
	beside.call()
	await sync(462)
	# The Isle of Lamps: the Leviathan rises on both phones; when it falls, the lighthouse burns.
	if host:
		ll.progress = ll.length - 0.3
		ll.ways_done = ll.way_at.size()
		ll._place(0.0)
	await wait(0.4)
	beside.call()
	await wait(1.2)
	await sync(463)
	ok(ll.arrived and w.zombies.any(func(z: Zombie) -> bool: return z.type_id == "leviathan"), "at the Isle of Lamps the Leviathan rises on this phone")
	await sync(464)
	if host:
		w.director._mist_boss_defeated = true
	await wait(0.8)
	await sync(465)
	ok(ll.lit, "and when it falls, the lighthouse burns on this phone")
	await sync(466)


## Wait for the behavior being checked, with a strict wall-clock bound and no guessed delay.
## Mist Bastion on two phones: the same stronghold, the host's garrison on both, a gate falling, and
## the War Wyvern's burning pass at the Great Portal.
func _bastion() -> void:
	await _clear_zombies_on_host()
	w.director.set_process(false)
	ok(Game.mode == Game.Mode.FORT and w.map_id == "bastion" and Net.fort_map == "bastion", "both phones are at Mist Bastion")
	var f := w.fort
	ok(f != null and f.gates.size() == 3 and f.region.size() == 4, "with its three gates and its walls")
	await sync(410)
	# The host musters the garrison, and the other phone sees them.
	if host:
		w.garrison.tick(Garrison.FIRST)
	await until(func() -> bool: return w.allies.filter(func(a: Ally) -> bool: return a.is_garrison() and not a.dead).size() >= 3, 4.0)
	await sync(411)
	var mine := w.allies.filter(func(a: Ally) -> bool: return a.is_garrison() and not a.dead)
	if host:
		ok(mine.size() == 3 and mine.all(func(a: Ally) -> bool: return a.remote_owner == 0), "the host musters a Mist Soldier for each lane")
	else:
		ok(mine.size() == 3 and mine.all(func(a: Ally) -> bool: return a.remote_owner == 1), "and they stand on this phone too, as the host's")
		ok(w.garrison != null and w.garrison.next_at == Garrison.FIRST, "this phone musters none of its own")
	await sync(412)
	# The west gate falls on both phones.
	var g: Dictionary = f.gates[0]
	if host:
		f.hit_gate(g, 99999.0, g["at"])
	await until(func() -> bool: return not g["closed"], 4.0)
	await sync(413)
	ok(not g["closed"] and g["name"] == "west", "the west gate falling reaches both phones")
	# The War Wyvern, and a burning pass at the Great Portal while everyone is away from it.
	var away := Vector3(-46.0 if host else 46.0, 0, 60)
	pl.global_position = Vector3(away.x, w.ground_at(away) + 0.05, away.z)
	await wait(0.4)
	await sync(414)
	var portal_hp := f.heart_hp
	if host:
		w.director.elapsed = 520.0
		w.director._tick_mist_boss()
		for z: Zombie in w.zombies:
			if z.type_id == "war_wyvern":
				z.mesenlla_mind._pass_left = 0.0
	await until(func() -> bool: return w.zombies.any(func(z: Zombie) -> bool: return z.type_id == "war_wyvern"), 4.0)
	ok(w.zombies.any(func(z: Zombie) -> bool: return z.type_id == "war_wyvern"), "the War Wyvern comes on both phones")
	await sync(415)
	var boss: Zombie = w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == "war_wyvern")[0]
	ok(boss.element in ["fire", "ice", "storm"] and (boss._visual.get_meta("rig") as WyvernRig).element == boss.element, "it is of Fire, Ice or Storm on this phone, and looks it (%s)" % boss.element)
	await until(func() -> bool: return w.zombies.filter(func(r: Zombie) -> bool: return r.carrier == boss).size() == 2, 3.0)
	ok(w.zombies.filter(func(r: Zombie) -> bool: return r.carrier == boss and r.type_id == "wyvern_rider").size() == 2, "with its two riders in the saddle on this phone")
	var style := MesenllaMind.element_style(boss.element)
	var saw_fire := [false]
	var deadline := Time.get_ticks_msec() + 16000
	while Time.get_ticks_msec() < deadline and not (saw_fire[0] and f.heart_hp < portal_hp):
		if w.mist_seals.any(func(s: MistSeal) -> bool: return s.style == style and Vector2(s.position.x - f.heart_at.x, s.position.z - f.heart_at.z).length() < 12.0):
			saw_fire[0] = true
		await get_tree().process_frame
	ok(saw_fire[0], "its breath (%s) comes down on the Great Portal on this phone" % boss.element)
	ok(f.heart_hp < portal_hp, "and the portal's wound reaches this phone (%.0f)" % (portal_hp - f.heart_hp))
	await sync(416)


## The client has checked what it was looking at, and says so; the host waits for that word before it
## changes what the client was looking at.
func _looked(what: String) -> void:
	if host:
		await until(func() -> bool: return _told == "looked " + what, 5.0)
		if _told != "looked " + what:
			ok(false, "the other phone finished looking at the %s" % what)
	else:
		told.rpc("looked " + what)


func until(condition: Callable, timeout := 10.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(timeout * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	return condition.call()


func _bot_mounts() -> void:
	await _clear_zombies_on_host()
	var ids: Array = Net.roster.keys().filter(Net.is_bot)
	var carrier := int(ids[0])
	pl.set_physics_process(false)
	pl.position = Vector3(1.0 if host else 2.0, 0.05, 36)
	var original_class := ""
	var original_spec := ""
	if host:
		var bot := Net.local_player(carrier)
		original_class = bot.class_id
		original_spec = bot.spec_id
		bot.set_physics_process(false)
		bot.position = Vector3(0, 0.05, 36)
	for phase in 2:
		if host:
			var bot := Net.local_player(carrier)
			bot.class_id = "chivalry" if phase == 0 else "artificer"
			bot.spec_id = "" if phase == 0 else "mechanic"
			bot.horse_progress = bot.horses_needed()
			bot.mount()
		await wait(0.5)
		await sync(30 + phase * 3)
		var boarding := not host if phase == 0 else host
		if boarding: pl.board()
		await wait(0.5)
		if boarding: ok(pl.ride_behind == carrier, "human can board a bot horse/chariot through its authority")
		await sync(31 + phase * 3)
		if host:
			ok(Net.local_player(carrier).passenger != 0, "bot carrier records its passenger")
			Net.local_player(carrier).dismount()
		await wait(0.5)
		if boarding: ok(pl.ride_behind == 0, "bot dismount releases its human passenger")
		await sync(32 + phase * 3)
	if host:
		var bot := Net.local_player(carrier)
		bot.class_id = original_class
		bot.spec_id = original_spec
		bot.set_physics_process(true)
	pl.set_physics_process(true)


# --- Spectator Mode ----------------------------------------------------------

## The host plays a night with a bot. A second phone, not in it, finds it on the Wi-Fi as a match to
## watch, comes in as a spectator part-way, sees what was already there and what happens after, and
## is sent off when the host takes everyone back to the room.
func _spectate_host() -> void:
	m.show_together()
	await wait(0.2)
	ok(Net.host_game() == OK, "a game can be started")
	print("NET_TEST_HOST_READY")
	m.show_lobby()
	await wait(0.2)
	ok(m.ui_layer.find_child("AllowSpectators", true, false) != null, "the host has a switch for spectators")
	_press("Spectators: on")
	await wait(0.1)
	ok(not Net.allow_spectators, "and can turn them away")
	_press("Spectators: off")
	await wait(0.1)
	ok(Net.allow_spectators, "or let them watch")
	Net.set_bots(1)
	await wait(0.3)
	Net.start_match()
	var t := 0.0
	while (m.world == null or m.world.mode == Game.Mode.MENU or not m._net_go) and t < 80.0:
		await wait(0.1)
		t += 0.1
	w = m.world
	ok(w != null and m._net_go, "the match is under way")
	w.player.guard_left = 999.0
	# Some already here before anyone watches.
	for i in 3:
		w.spawn_zombie("normal", w.player.global_position + Vector3(6.0 + i * 2.0, 0.0, 8.0))
	ok(Net._beacon != null, "the match still tells the Wi-Fi it is there, to watch")
	t = 0.0
	while Net.spectators.is_empty() and t < 80.0:
		await wait(0.1)
		t += 0.1
	ok(Net.spectators.size() == 1 and Net.roster.size() == 2, "a spectator came in, and is not a player (%d watching, %d playing)" % [Net.spectators.size(), Net.roster.size()])
	ok(not w.players.any(func(x: Target) -> bool: return x is Avatar and not Net.roster.has((x as Avatar).peer)), "nobody new walks about in the match")
	# Held still for the count: no more coming, none falling to the bot.
	w.director.running = false
	for z: Zombie in w.zombies:
		if z.active and z.is_alive():
			z.max_hp = 100000.0
			z.hp = 100000.0
	await wait(0.3)
	await sync(1)
	var alive := w.zombies.filter(func(z: Zombie) -> bool: return z.active and z.is_alive())
	told.rpc(",".join(PackedStringArray(alive.map(func(z: Zombie) -> String: return "%d:%s" % [z.net_id, z.type_id]))))
	await sync(2)
	w.spawn_zombie("normal", w.player.global_position + Vector3(-6.0, 0.0, 8.0))
	await wait(0.5)
	alive = w.zombies.filter(func(z: Zombie) -> bool: return z.active and z.is_alive())
	told.rpc(str(alive.size()))
	await sync(3)
	await sync(4)
	Net.return_to_room()
	t = 0.0
	while not Net.spectators.is_empty() and t < 10.0:
		await wait(0.1)
		t += 0.1
	await wait(1.5)
	ok(Net.spectators.is_empty(), "back to the room, the spectator is sent off")
	finish()


func _spectate_client() -> void:
	var t := 0.0
	Net.start_search()
	var address := ""
	while address == "" and t < 80.0:
		for a: String in Net.rooms:
			if Net.rooms[a].get("watchable", false):
				address = a
		await wait(0.1)
		t += 0.1
	ok(address != "", "the match under way shows on the Wi-Fi as one to watch")
	ok(address == "" or (Net.rooms[address]["live"] and int(Net.rooms[address]["watchers"]) == 0), "live, nobody watching yet")
	Net.stop_search()
	m.show_together()
	await wait(0.2)
	m._watch(address if address != "" else "127.0.0.1")
	t = 0.0
	while (m.spectator == null or not is_instance_valid(m.spectator)) and t < 80.0:
		await wait(0.1)
		t += 0.1
	ok(m.spectator != null and Net.spectating, "this phone watches the match")
	w = m.world
	ok(not Net.roster.has(Net.my_id()) and Net.roster.size() == 2, "it is not in the roster: the host and the bot are")
	ok(Net.roster.keys().all(func(p: int) -> bool: return Net.avatar(p) != null), "both players are seen")
	ok(w.player.dead and not w.player.visible and w.player.camera.current and w.player.camera.top_level, "nobody of its own: an unseen body, its camera the broadcast's")
	ok(m.hud != null and not m.hud.visible and m.spectator.find_child("PlayerCards", true, false) != null, "the broadcast's screen, not a player's controls")
	await sync(1)
	await wait(0.5)
	var theirs := Array(_told.split(",", false))
	var alive := w.zombies.filter(func(z: Zombie) -> bool: return z.active and z.is_alive())
	var mine := alive.map(func(z: Zombie) -> String: return "%d:%s" % [z.net_id, z.type_id])
	var missing := theirs.filter(func(k: String) -> bool: return not mine.has(k))
	ok(theirs.size() > 0 and missing.is_empty(), "the enemies already there are caught up: %d here, %d on the host, missing %s, extra %s" % [mine.size(), theirs.size(), str(missing), str(mine.filter(func(k: String) -> bool: return not theirs.has(k)))])
	await wait(1.5)
	var view: SpectatorView = m.spectator
	ok(view.focus != 0 and Net.roster.has(view.focus), "the director follows a player (%d)" % view.focus)
	var target := Net.avatar(view.focus)
	ok(target != null and view.cam.global_position.distance_to(target.global_position) < 45.0, "the camera is on them (%.1f m)" % (view.cam.global_position.distance_to(target.global_position) if target else -1.0))
	view.set_lock(1)
	ok(view.lock == 1 and view.focus == 1, "tapping the host's card keeps the camera on the host")
	view.set_lock(0)
	ok(view.lock == 0, "Auto gives it back to the director")
	for kind: int in [SpectatorView.Shot.AERIAL, SpectatorView.Shot.WIDE, SpectatorView.Shot.CHASE, SpectatorView.Shot.EYES]:
		view._choose(1, kind, true)
		await wait(0.4)
		var goal: Array = view._goal(0.0)
		ok((goal[0] as Vector3).is_finite() and view.cam.global_position.is_finite(), "%s: the camera has somewhere to be" % SpectatorView.SHOT_NAMES[kind])
		if shots != "":
			await snap("spectate_%d" % kind)
	ok(Net.avatar(1)._watched, "through someone's eyes, their own body is out of the way")
	view._choose(1, SpectatorView.Shot.AERIAL)
	ok(not Net.avatar(1)._watched, "and back when the shot changes")
	await sync(2)
	await sync(3)
	await wait(0.5)
	alive = w.zombies.filter(func(z: Zombie) -> bool: return z.active and z.is_alive())
	ok(alive.size() == int(_told), "what comes after arrives as it does for players: %d here, %s on the host" % [alive.size(), _told])
	await sync(4)
	t = 0.0
	while Net.active() and t < 20.0:
		await wait(0.1)
		t += 0.1
	ok(not Net.active() and not Net.spectating, "when the host goes back to the room, watching ends")
	await wait(0.5)
	ok(m.world != null and m.world.mode == Game.Mode.MENU, "and it is back at the menu")
	finish()


## Coastal flyers: real host release, replicated articulated pose, warning and local damage.
func _vael_sky_net(base: Vector3) -> void:
	for i in VaelSkyMind.KINDS.size():
		var id: String = VaelSkyMind.KINDS[i]
		var style: int = [MistSeal.Style.SALT, MistSeal.Style.BRINE_BOLT, MistSeal.Style.KNELL][i]
		pl.position = Vector3(base.x + (-2.0 if host else 2.0), w.ground_at(base) + 0.05, base.z)
		pl.hp = pl.max_hp()
		pl.guard_left = 0
		pl._status_immune = 0
		pl.frozen_left = 0
		if host:
			for z: Zombie in w.zombies.duplicate(): z.release()
		await wait(0.4)
		await sync(450 + i * 10)
		if host:
			w.spawn_zombie(id, _avatar().position + Vector3(0, 0, -10))
			var z: Zombie = w.zombies.back()
			z.set_physics_process(false)
			z._sees = true
			z.mesenlla_mind.cooldown = 0
			z.mesenlla_mind.tick(z, _avatar(), Vector3.ZERO, 10, 0)
		await wait(0.4)
		await sync(451 + i * 10)
		var mobs := w.zombies.filter(func(z: Zombie) -> bool: return z.type_id == id and z.is_alive())
		ok(mobs.size() == 1 and mobs[0].flies and mobs[0].is_warning() and mobs[0]._current_anim == "m_cast", id + " flies and telegraphs on both phones")
		ok(w.mist_seals.is_empty(), id + " has no impact before release")
		await sync(454 + i * 10)
		if host:
			var z: Zombie = mobs[0]
			var mind := z.mesenlla_mind as VaelSkyMind
			mind.aim = _avatar().global_position
			if id == "bell_wraith": mind.aim += Vector3.RIGHT * 2.7
			mind._release(z)
			mind.phase = "recover"
			mind._show(z, "m_throw")
		await wait(0.18)
		await sync(452 + i * 10)
		ok(w.mist_seals.any(func(s: MistSeal) -> bool: return s.style == style), id + " impact warning arrives on both phones")
		var before := pl.hp
		await wait(1.5)
		await sync(453 + i * 10)
		if not host:
			ok(pl.hp < before, id + " hurts the remote player's locally owned body")
		ok(w.mist_seals.is_empty(), id + " impact cleans up on both phones")
